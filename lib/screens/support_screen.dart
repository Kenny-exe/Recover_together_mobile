import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/dto.dart';
import '../api/support_api.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

/// Calm crisis & support hub: immediate SOS (works paired or unpaired),
/// partner support requests + acknowledgments, personal recovery plan, and
/// verified crisis resources.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  RecoveryPlan? _plan;
  List<SupportRequestItem> _partnerRequests = const [];
  List<RecoveryResourceItem> _resources = const [];
  SosResponse? _activeSos;
  bool _loading = true;
  bool _triggeringSos = false;
  bool _sendingSupport = false;
  String? _error;
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<SupportApi>();
      final results = await Future.wait<dynamic>([
        api.recoveryPlan(),
        api.partnerRequests(),
        api.resources(),
      ]);
      if (!mounted) return;
      setState(() {
        _plan = results[0] as RecoveryPlan?;
        _partnerRequests = results[1] as List<SupportRequestItem>;
        _resources = results[2] as List<RecoveryResourceItem>;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _triggerSos() async {
    if (_triggeringSos) return;
    setState(() => _triggeringSos = true);
    try {
      final res = await context.read<SupportApi>().triggerSos();
      if (!mounted) return;
      setState(() {
        _activeSos = res;
        _triggeringSos = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _triggeringSos = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _sendSupportRequest() async {
    if (_sendingSupport) return;
    setState(() => _sendingSupport = true);
    try {
      final res = await context
          .read<SupportApi>()
          .sendSupportRequest(note: _note.text);
      if (!mounted) return;
      _note.clear();
      setState(() => _sendingSupport = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.message)));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _sendingSupport = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _acknowledge(SupportRequestItem item) async {
    try {
      await context.read<SupportApi>().acknowledge(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Let ${item.requesterName} know you are here.')),
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _editPlan() async {
    final saved = await showModalBottomSheet<RecoveryPlan>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RecoveryPlanSheet(existing: _plan),
    );
    if (saved != null && mounted) {
      setState(() => _plan = saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Support & SOS')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  if (_error != null) ...[
                    ErrorRetryCard(message: _error!, onRetry: _load),
                    const SizedBox(height: 16),
                  ],
                  // Immediate SOS Sanctuary Card
                  Container(
                    decoration: BoxDecoration(
                      color: colors.sosSurface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: colors.sosAccent.withValues(alpha: 0.3),
                      ),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colors.sosAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.health_and_safety_rounded,
                                color: colors.sosAccent,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Need immediate grounding?',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: colors.sosAccent,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Alerts your partner immediately and surfaces your coping plan & crisis lines.',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.sosAccent,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _triggeringSos ? null : _triggerSos,
                          icon: _triggeringSos
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.sos_rounded),
                          label: const Text('Trigger SOS & open coping plan'),
                        ),
                        if (_activeSos != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surfaceCard,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: colors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      _activeSos!.partnerNotified
                                          ? Icons.check_circle_rounded
                                          : Icons.info_outline_rounded,
                                      size: 18,
                                      color: _activeSos!.partnerNotified
                                          ? colors.successAccent
                                          : colors.supportAccent,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _activeSos!.message,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                                fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                                if ((_activeSos!.goal ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Your why: ${_activeSos!.goal!}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                                if (_activeSos!.copingStrategies.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Try right now:',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                  const SizedBox(height: 6),
                                  for (final step
                                      in _activeSos!.copingStrategies)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.arrow_right_rounded,
                                            size: 18,
                                            color: theme.colorScheme.primary,
                                          ),
                                          Expanded(child: Text(step)),
                                        ],
                                      ),
                                    ),
                                ],
                                if (_activeSos!
                                    .fallbackResources.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Crisis support lines:',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                  const SizedBox(height: 4),
                                  for (final line
                                      in _activeSos!.fallbackResources)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 3),
                                      child: Text(
                                        '• $line',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_partnerRequests.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const SectionHeader(
                      title: 'Partner needs support',
                      subtitle: 'Acknowledge so they know you received it',
                    ),
                    const SizedBox(height: 10),
                    for (final item in _partnerRequests.take(3)) ...[
                      SurfaceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                UserAvatar(name: item.requesterName, radius: 18),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    item.requesterName,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                ),
                                StatusPill(
                                  label: item.acknowledged
                                      ? 'Acknowledged'
                                      : 'Waiting',
                                  foreground: item.acknowledged
                                      ? colors.successAccent
                                      : colors.supportAccent,
                                  background: item.acknowledged
                                      ? colors.successSurface
                                      : colors.supportSurface,
                                ),
                              ],
                            ),
                            if ((item.note ?? '').isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(item.note!),
                            ],
                            if (!item.acknowledged) ...[
                              const SizedBox(height: 12),
                              FilledButton.tonalIcon(
                                onPressed: () => _acknowledge(item),
                                icon: const Icon(Icons.favorite_rounded,
                                    size: 18),
                                label: const Text("I'm here — Acknowledge"),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'Reach out to your partner',
                    subtitle: 'Send a quick note asking for encouragement',
                  ),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _note,
                          maxLines: 2,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            labelText: 'What would help right now? (optional)',
                            hintText: 'e.g. Having a tough evening, can we talk?',
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          onPressed:
                              _sendingSupport ? null : _sendSupportRequest,
                          icon: _sendingSupport
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.volunteer_activism_rounded,
                                  size: 18),
                          label: const Text('Request support'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: 'My recovery plan',
                    subtitle: 'Surfaced automatically if you hit SOS',
                    trailing: TextButton.icon(
                      onPressed: _editPlan,
                      icon: Icon(
                        _plan == null ? Icons.add_rounded : Icons.edit_outlined,
                        size: 18,
                      ),
                      label: Text(_plan == null ? 'Create' : 'Edit'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    child: _plan == null
                        ? Column(
                            children: [
                              Icon(
                                Icons.menu_book_outlined,
                                size: 36,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No recovery plan yet',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Write down your core goal, coping strategies, and trusted contacts while you feel calm so they are ready during tough moments.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                onPressed: _editPlan,
                                icon: const Icon(Icons.edit_note_rounded),
                                label: const Text('Build my plan'),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MY WHY',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _plan!.goal,
                                style: theme.textTheme.titleMedium,
                              ),
                              if (_plan!.copingStrategies.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Text('Coping strategies',
                                    style: theme.textTheme.labelLarge),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final s in _plan!.copingStrategies)
                                      Chip(label: Text(s)),
                                  ],
                                ),
                              ],
                              if (_plan!.contacts.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Text('Trusted contacts',
                                    style: theme.textTheme.labelLarge),
                                const SizedBox(height: 6),
                                for (final c in _plan!.contacts)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      children: [
                                        Icon(Icons.phone_outlined,
                                            size: 16,
                                            color: colors.textSecondary),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(c)),
                                      ],
                                    ),
                                  ),
                              ],
                            ],
                          ),
                  ),
                  if (_resources.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    const SectionHeader(
                      title: 'Crisis & professional resources',
                      subtitle: 'Free, confidential support anytime',
                    ),
                    const SizedBox(height: 10),
                    for (final r in _resources) ...[
                      SurfaceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    r.name,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                ),
                                if ((r.category ?? '').isNotEmpty)
                                  StatusPill(
                                    label: r.category!,
                                    foreground: theme.colorScheme.primary,
                                    background:
                                        theme.colorScheme.primaryContainer,
                                  ),
                              ],
                            ),
                            if ((r.description ?? '').isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(r.description!,
                                  style: theme.textTheme.bodySmall),
                            ],
                            if ((r.phone ?? '').isNotEmpty ||
                                (r.website ?? '').isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 12,
                                runSpacing: 6,
                                children: [
                                  if ((r.phone ?? '').isNotEmpty)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.call_outlined,
                                            size: 15,
                                            color: theme.colorScheme.primary),
                                        const SizedBox(width: 5),
                                        Text(
                                          r.phone!,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: theme.colorScheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  if ((r.website ?? '').isNotEmpty)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.language_outlined,
                                            size: 15,
                                            color: colors.textSecondary),
                                        const SizedBox(width: 5),
                                        Text(
                                          r.website!,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ],
              ),
            ),
    );
  }
}

class _RecoveryPlanSheet extends StatefulWidget {
  const _RecoveryPlanSheet({this.existing});

  final RecoveryPlan? existing;

  @override
  State<_RecoveryPlanSheet> createState() => _RecoveryPlanSheetState();
}

class _RecoveryPlanSheetState extends State<_RecoveryPlanSheet> {
  late final TextEditingController _goal;
  late final TextEditingController _coping;
  late final TextEditingController _triggers;
  late final TextEditingController _contacts;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _goal = TextEditingController(text: widget.existing?.goal ?? '');
    _coping = TextEditingController(
      text: (widget.existing?.copingStrategies ?? const []).join(', '),
    );
    _triggers = TextEditingController(
      text: (widget.existing?.triggers ?? const []).join(', '),
    );
    _contacts = TextEditingController(
      text: (widget.existing?.contacts ?? const []).join(', '),
    );
  }

  @override
  void dispose() {
    _goal.dispose();
    _coping.dispose();
    _triggers.dispose();
    _contacts.dispose();
    super.dispose();
  }

  List<String> _split(String raw) => raw
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> _save() async {
    if (_goal.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your core recovery goal');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await context.read<SupportApi>().saveRecoveryPlan(
            goal: _goal.text.trim(),
            copingStrategies: _split(_coping.text),
            triggers: _split(_triggers.text),
            contacts: _split(_contacts.text),
          );
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 4,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Personal recovery plan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Separate multiple items with commas.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _goal,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'My goal / why',
                hintText: 'e.g. Stay clear-headed for myself and my family',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _coping,
              decoration: const InputDecoration(
                labelText: 'Coping strategies',
                hintText: '10-minute walk, cold water, box breathing',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _triggers,
              decoration: const InputDecoration(
                labelText: 'Known triggers',
                hintText: 'Late nights alone, work stress',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _contacts,
              decoration: const InputDecoration(
                labelText: 'Trusted contacts',
                hintText: 'Sponsor, Sister, Counselor',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              InlineErrorBanner(message: _error!),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save recovery plan'),
            ),
          ],
        ),
      ),
    );
  }
}
