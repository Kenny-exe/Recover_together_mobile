import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/dto.dart';
import '../api/notification_api.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

/// The NotificationType wire names, in display order. SOS_ALERT is always on
/// per the contract (disabling it is a 400).
const _notificationTypes = <(String, String)>[
  ('NEW_MESSAGE', 'New messages'),
  ('SOS_ALERT', 'SOS alerts'),
  ('PARTNER_RELAPSE', 'Partner relapse'),
  ('MISSED_CHECKIN', 'Missed check-in alerts'),
  ('ACHIEVEMENT_UNLOCKED', 'My achievements'),
  ('PARTNER_ACHIEVEMENT', 'Partner achievements'),
  ('DAILY_CHECKIN_REMINDER', 'Daily check-in reminders'),
  ('SUPPORT_REQUEST', 'Support requests'),
  ('SUPPORT_ACKNOWLEDGED', 'Support acknowledged'),
  ('PARTNER_REQUEST_RECEIVED', 'Partner requests'),
  ('PARTNER_REQUEST_ACCEPTED', 'Partner accepted'),
  ('PARTNER_UNPAIRED', 'Partner unpaired'),
];

TimeOfDay? _parseHm(String? value) {
  if (value == null || value.length < 4) return null;
  final parts = value.split(':');
  final h = int.tryParse(parts[0]);
  final m = parts.length > 1 ? int.tryParse(parts[1]) : null;
  if (h == null || m == null) return null;
  return TimeOfDay(hour: h, minute: m);
}

String _formatHm(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// Delivery preferences (GET/PUT /notifications/preferences): global push
/// switch, discreet lock-screen mode, optional quiet hours on the user's local
/// clock, and per-type push toggles.
class NotificationPrefsScreen extends StatefulWidget {
  const NotificationPrefsScreen({super.key});

  @override
  State<NotificationPrefsScreen> createState() =>
      _NotificationPrefsScreenState();
}

class _NotificationPrefsScreenState extends State<NotificationPrefsScreen> {
  bool _loading = true;
  String? _error;

  bool _pushEnabled = true;
  bool? _discreetEnabled;
  bool _quietEnabled = false;
  TimeOfDay? _quietStart;
  TimeOfDay? _quietEnd;
  Map<String, bool> _typePrefs = {};

  bool _saving = false;
  bool _dirty = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await context.read<NotificationApi>().preferences();
      if (!mounted) return;
      setState(() {
        _pushEnabled = prefs.pushNotificationsEnabled ?? true;
        _discreetEnabled = prefs.discreetNotifications;
        _quietEnabled = prefs.quietHoursEnabled ?? false;
        _quietStart = _parseHm(prefs.quietHoursStart);
        _quietEnd = _parseHm(prefs.quietHoursEnd);
        _typePrefs = {...?prefs.typePreferences};
        _loading = false;
        _dirty = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final initial = isStart ? _quietStart : _quietEnd;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial ?? const TimeOfDay(hour: 22, minute: 0),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _quietStart = picked;
      } else {
        _quietEnd = picked;
      }
      _dirty = true;
      _saveError = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_quietEnabled && (_quietStart == null || _quietEnd == null)) {
      setState(() => _saveError = 'Set both quiet-hours times first');
      return;
    }
    if (_quietEnabled && _quietStart == _quietEnd) {
      setState(() =>
          _saveError = 'Quiet-hours start and end cannot be the same time');
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final saved = await context.read<NotificationApi>().updatePreferences(
            NotificationPreferences(
              pushNotificationsEnabled: _pushEnabled,
              discreetNotifications: _discreetEnabled,
              quietHoursEnabled: _quietEnabled,
              quietHoursStart: _quietEnabled && _quietStart != null
                  ? _formatHm(_quietStart!)
                  : null,
              quietHoursEnd: _quietEnabled && _quietEnd != null
                  ? _formatHm(_quietEnd!)
                  : null,
              typePreferences: _typePrefs,
            ),
          );
      if (!mounted) return;
      setState(() {
        _pushEnabled = saved.pushNotificationsEnabled ?? true;
        _discreetEnabled = saved.discreetNotifications ?? _discreetEnabled;
        _quietEnabled = saved.quietHoursEnabled ?? false;
        _quietStart = _parseHm(saved.quietHoursStart);
        _quietEnd = _parseHm(saved.quietHoursEnd);
        _typePrefs = {...?saved.typePreferences};
        _saving = false;
        _dirty = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preferences saved')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Notification settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (_error != null)
                  ErrorRetryCard(message: _error!, onRetry: _load)
                else ...[
                  const SectionHeader(
                    title: 'Delivery & privacy',
                    subtitle: 'Control how alerts appear on your device',
                  ),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Push notifications'),
                          subtitle: const Text(
                            'Deliver notifications to this device while the '
                            'app is in the background',
                          ),
                          value: _pushEnabled,
                          onChanged: (v) => setState(() {
                            _pushEnabled = v;
                            _dirty = true;
                          }),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text('Discreet lock-screen mode'),
                          subtitle: const Text(
                            'Hide sensitive recovery text on your lock screen '
                            'while keeping full details inside the app',
                          ),
                          value: _discreetEnabled ?? false,
                          onChanged: (v) => setState(() {
                            _discreetEnabled = v;
                            _dirty = true;
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'Quiet hours',
                    subtitle: 'Evaluated on your profile timezone',
                  ),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Quiet hours'),
                          subtitle: const Text(
                            'Mute pushes during these hours (your local clock). '
                            'SOS alerts always come through.',
                          ),
                          value: _quietEnabled,
                          onChanged: (v) => setState(() {
                            _quietEnabled = v;
                            _dirty = true;
                            _saveError = null;
                          }),
                        ),
                        if (_quietEnabled) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: Icon(
                              Icons.bedtime_outlined,
                              color: theme.colorScheme.primary,
                            ),
                            title: const Text('Start'),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceSubtle,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: colors.border),
                              ),
                              child: Text(
                                _quietStart != null
                                    ? _quietStart!.format(context)
                                    : 'Not set',
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            onTap: () => _pickTime(true),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: Icon(
                              Icons.wb_sunny_outlined,
                              color: colors.streakAccent,
                            ),
                            title: const Text('End'),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceSubtle,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: colors.border),
                              ),
                              child: Text(
                                _quietEnd != null
                                    ? _quietEnd!.format(context)
                                    : 'Not set',
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            onTap: () => _pickTime(false),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'Notification types',
                    subtitle: 'Choose which push categories reach your device',
                  ),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < _notificationTypes.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          if (_notificationTypes[i].$1 == 'SOS_ALERT')
                            const SwitchListTile(
                              title: Text('SOS alerts'),
                              subtitle: Text('Always on — cannot be disabled'),
                              value: true,
                              onChanged: null,
                            )
                          else
                            SwitchListTile(
                              title: Text(_notificationTypes[i].$2),
                              value: _typePrefs[_notificationTypes[i].$1] ??
                                  true,
                              onChanged: (v) => setState(() {
                                _typePrefs[_notificationTypes[i].$1] = v;
                                _dirty = true;
                              }),
                            ),
                        ],
                      ],
                    ),
                  ),
                  if (_saveError != null) ...[
                    const SizedBox(height: 14),
                    InlineErrorBanner(message: _saveError!),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: (_saving || !_dirty) ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: const Text('Save preferences'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'In-app notifications and the live feed always arrive — '
                    'these settings only control pushes to this device.',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
    );
  }
}
