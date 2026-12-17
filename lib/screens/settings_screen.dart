import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/dto.dart';
import '../api/user_api.dart';
import '../auth/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'devices_screen.dart';
import 'notification_prefs_screen.dart';

/// Profile management: edit name/email/timezone/sobriety start date, change
/// password (which signs the user out everywhere), manage push devices, and
/// irreversible account deletion.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _emailChangePassword = TextEditingController();
  final _timezone = TextEditingController();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  String _initialEmail = '';
  String? _sobrietyStartDate;
  bool _savingProfile = false;
  bool _savingSobrietyDate = false;
  bool _changingPassword = false;
  String? _profileError;
  String? _passwordError;

  bool get _emailChanged =>
      _email.text.trim().toLowerCase() != _initialEmail.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthController>().user;
    _name.text = user?.name ?? '';
    _email.text = user?.email ?? '';
    _initialEmail = user?.email ?? '';
    _timezone.text = user?.timezone ?? 'UTC';
    _sobrietyStartDate = user?.sobrietyStartDate;
    _email.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _emailChangePassword.dispose();
    _timezone.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _updateSobrietyDate({String? date, bool clear = false}) async {
    if (_savingSobrietyDate) return;
    setState(() => _savingSobrietyDate = true);
    try {
      final updated = await context.read<UserApi>().updateProfile(
            name: _name.text.trim().isEmpty
                ? (context.read<AuthController>().user?.name ?? 'User')
                : _name.text.trim(),
            email: _initialEmail,
            timezone: _timezone.text.trim(),
            sobrietyStartDate: clear ? null : date,
            clearSobrietyStartDate: clear ? true : null,
          );
      if (!mounted) return;
      context.read<AuthController>().updateUser(updated);
      setState(() {
        _sobrietyStartDate = updated.sobrietyStartDate;
        _savingSobrietyDate = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            clear ? 'Sobriety start date cleared' : 'Sobriety start date saved',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _savingSobrietyDate = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _pickSobrietyDate() async {
    final now = DateTime.now();
    final initial = _sobrietyStartDate != null
        ? DateTime.tryParse(_sobrietyStartDate!) ?? now
        : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    final y = picked.year.toString().padLeft(4, '0');
    final m = picked.month.toString().padLeft(2, '0');
    final d = picked.day.toString().padLeft(2, '0');
    await _updateSobrietyDate(date: '$y-$m-$d');
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate() || _savingProfile) return;
    setState(() {
      _savingProfile = true;
      _profileError = null;
    });
    try {
      final updated = await context.read<UserApi>().updateProfile(
            name: _name.text.trim(),
            email: _email.text.trim(),
            timezone: _timezone.text.trim(),
            currentPassword: _emailChanged ? _emailChangePassword.text : null,
          );
      if (!mounted) return;
      context.read<AuthController>().updateUser(updated);
      _initialEmail = updated.email;
      _emailChangePassword.clear();
      setState(() => _savingProfile = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _savingProfile = false;
        _profileError = e.message;
      });
    }
  }

  Future<void> _useDeviceTimezone() async {
    final zone = DateTime.now().timeZoneName;
    if (!zone.contains('/')) return;
    setState(() => _timezone.text = zone);
  }

  Future<void> _changePassword() async {
    if (_changingPassword) return;
    final current = _currentPassword.text;
    final next = _newPassword.text;
    if (current.isEmpty || next.length < 8) return;
    if (next != _confirmPassword.text) {
      setState(() => _passwordError = 'Passwords do not match');
      return;
    }
    setState(() {
      _changingPassword = true;
      _passwordError = null;
    });
    final auth = context.read<AuthController>();
    final userApi = context.read<UserApi>();
    try {
      await userApi.changePassword(
        currentPassword: current,
        newPassword: next,
      );
      if (!mounted) return;
      await auth.logout();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Password changed. Please log in again.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _changingPassword = false;
        _passwordError = e.message;
      });
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final auth = context.read<AuthController>();
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (deleted == true) {
      await auth.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final user = context.watch<AuthController>().user;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SurfaceCard(
              padding: const EdgeInsets.all(18),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        UserAvatar(name: user?.name ?? 'User', radius: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Profile',
                                  style: theme.textTheme.titleMedium),
                              Text(
                                'Personal details & local-day timezone',
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      textCapitalization: TextCapitalization.words,
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.length < 2) {
                          return 'Name must be at least 2 characters';
                        }
                        if (t.length > 100) {
                          return 'Name must be at most 100 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return 'Email is required';
                        final ok =
                            RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
                        return ok ? null : 'Enter a valid email';
                      },
                    ),
                    if (_emailChanged) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailChangePassword,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Confirm password to change email',
                          prefixIcon: Icon(Icons.verified_user_outlined),
                        ),
                        validator: (v) =>
                            _emailChanged && (v == null || v.isEmpty)
                                ? 'Enter your current password to change email'
                                : null,
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _timezone,
                      decoration: InputDecoration(
                        labelText: 'Timezone (IANA id)',
                        helperText:
                            'Used for local-day check-ins, e.g. Europe/Berlin',
                        prefixIcon: const Icon(Icons.schedule_outlined),
                        suffixIcon: IconButton(
                          tooltip: 'Use device timezone',
                          icon: const Icon(Icons.my_location),
                          onPressed: _useDeviceTimezone,
                        ),
                      ),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.length > 64) {
                          return 'Timezone must be at most 64 characters';
                        }
                        return null;
                      },
                    ),
                    if (_profileError != null) ...[
                      const SizedBox(height: 12),
                      InlineErrorBanner(message: _profileError!),
                    ],
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _savingProfile ? null : _saveProfile,
                      icon: _savingProfile
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: const Text('Save profile'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(
              title: 'Recovery & preferences',
              subtitle: 'Clean-day baseline, notifications, and push devices',
            ),
            const SizedBox(height: 10),
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.spa_outlined,
                      color: colors.successAccent,
                    ),
                    title: const Text('Sobriety start date'),
                    subtitle: Text(_sobrietyStartDate ?? 'Not set (optional)'),
                    trailing: _savingSobrietyDate
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_sobrietyStartDate != null)
                                IconButton(
                                  tooltip: 'Clear date',
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18),
                                  onPressed: () =>
                                      _updateSobrietyDate(clear: true),
                                ),
                              TextButton(
                                onPressed: _pickSobrietyDate,
                                child: Text(
                                  _sobrietyStartDate == null ? 'Set' : 'Change',
                                ),
                              ),
                            ],
                          ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.notifications_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: const Text('Notification settings'),
                    subtitle: const Text('Quiet hours, discreet mode & alerts'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NotificationPrefsScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.devices_other_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: const Text('Push devices'),
                    subtitle: const Text(
                      'Phones that receive push notifications for your account',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const DevicesScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(
              title: 'Change password',
              subtitle:
                  'Changing your password signs you out everywhere; you will need to log in again.',
            ),
            const SizedBox(height: 10),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _currentPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Current password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _newPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                      helperText: 'At least 8 characters',
                      prefixIcon: Icon(Icons.lock_reset_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                      prefixIcon: Icon(Icons.lock_reset_outlined),
                    ),
                    onFieldSubmitted: (_) => _changePassword(),
                  ),
                  if (_passwordError != null) ...[
                    const SizedBox(height: 12),
                    InlineErrorBanner(message: _passwordError!),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.tonalIcon(
                    onPressed: _changingPassword ? null : _changePassword,
                    icon: _changingPassword
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.password_outlined),
                    label: const Text('Change password'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Danger zone'),
            const SizedBox(height: 10),
            SurfaceCard(
              color: colors.sosSurface.withValues(alpha: 0.65),
              borderColor: theme.colorScheme.error.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Deletion is irreversible. All your data — check-ins, '
                    'messages, devices — is removed.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(color: theme.colorScheme.error),
                    ),
                    onPressed: _confirmDeleteAccount,
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: const Text('Delete account'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirmation dialog for account deletion: requires the current password
/// (a bare token is not enough, per the contract) and surfaces server errors
/// inline (wrong password → 400, locked account → 429).
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy || _password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<UserApi>().deleteAccount(password: _password.text);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete account?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This is irreversible. Confirm with your password:',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _password,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Current password',
              prefixIcon: Icon(Icons.lock_outline),
            ),
            onSubmitted: (_) => _delete(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            InlineErrorBanner(message: _error!),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: _busy ? null : _delete,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Delete forever'),
        ),
      ],
    );
  }
}
