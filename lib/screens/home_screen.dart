import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/checkin_api.dart';
import '../api/dto.dart';
import '../api/support_api.dart';
import '../auth/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'chat_screen.dart';
import 'notifications_screen.dart';
import 'partner_screen.dart';
import 'progress_screen.dart';
import 'settings_screen.dart';
import 'support_screen.dart';

T? _maybeRead<T>(BuildContext context) {
  try {
    return Provider.of<T>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

/// The user's daily sanctuary: clean-day & streak hero, today's check-in (with
/// same-day editing), quick SOS/insights access, and partner accountability.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Dashboard? _dashboard;
  CheckIn? _latest;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final api = context.read<CheckInApi>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results =
          await Future.wait<dynamic>([api.dashboard(), api.latest()]);
      if (!mounted) return;
      setState(() {
        _dashboard = results[0] as Dashboard;
        _latest = results[1] as CheckIn?;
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

  Future<void> _openCheckInSheet({CheckIn? existingToday}) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CheckInSheet(existing: existingToday),
    );
    if (submitted == true) {
      _refresh();
    }
  }

  String _greetingCaption() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning — take today gently';
    if (hour < 17) return 'Good afternoon — stay grounded';
    return 'Good evening — reflect on your day';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthController>();
    final user = auth.user;
    final dashboard = _dashboard;
    final hasSupportApi = _maybeRead<SupportApi>(context) != null;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 18,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user == null || user.name.isEmpty
                  ? 'RecoverTogether'
                  : 'Hi, ${user.name}',
              style: theme.textTheme.titleLarge,
            ),
            Text(
              _greetingCaption(),
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
            ),
          ],
        ),
        actions: [
          HeaderIconAction(
            tooltip: 'Notifications',
            icon: Icons.notifications_outlined,
            badgeCount: dashboard?.unreadNotifications ?? 0,
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
              if (mounted) _refresh();
            },
          ),
          HeaderIconAction(
            tooltip: 'Settings',
            icon: Icons.settings_outlined,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          HeaderIconAction(
            tooltip: 'Log out',
            icon: Icons.logout_rounded,
            onPressed: () => context.read<AuthController>().logout(),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                children: [
                  if (_error != null)
                    ErrorRetryCard(message: _error!, onRetry: _refresh)
                  else if (dashboard != null) ...[
                    _StreakHeroCard(dashboard: dashboard),
                    const SizedBox(height: 14),
                    _TodayCard(
                      latest: _latest,
                      onCheckIn: () => _openCheckInSheet(),
                      onUpdate: _latest != null && _latest!.isToday
                          ? () => _openCheckInSheet(existingToday: _latest)
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _QuickActionsRow(
                      dashboard: dashboard,
                      showSupport: hasSupportApi,
                      onOpenSupport: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const SupportScreen()),
                      ),
                      onOpenInsights: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const ProgressScreen()),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _PartnerCard(
                      dashboard: dashboard,
                      onReturned: _refresh,
                    ),
                    const SizedBox(height: 14),
                    _ActivitySummaryRow(
                      dashboard: dashboard,
                      onOpenChat: dashboard.hasPartner
                          ? () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => const ChatScreen()),
                              )
                          : null,
                      onOpenProgress: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const ProgressScreen()),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _StreakHeroCard extends StatelessWidget {
  const _StreakHeroCard({required this.dashboard});

  final Dashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final rateFraction = (dashboard.successRate / 100).clamp(0.0, 1.0);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroStart, colors.heroEnd],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.heroStart.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Soft ambient light orbs
          Positioned(
            top: -36,
            right: -24,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            bottom: -44,
            left: -20,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.local_fire_department_rounded,
                        color: Color(0xFFF9C97C),
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${dashboard.currentStreak}',
                                style: theme.textTheme.displaySmall?.copyWith(
                                  color: colors.heroOnPrimary,
                                  height: 1.0,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'day streak',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: colors.heroOnPrimary
                                      .withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                          if (dashboard.cleanDays != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.spa_rounded,
                                    size: 13,
                                    color: Color(0xFFA7F3D0),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${dashboard.cleanDays} clean ${dashboard.cleanDays == 1 ? 'day' : 'days'}',
                                    style: TextStyle(
                                      color: colors.heroOnPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _HeroStat(
                          label: 'Best',
                          value: '${dashboard.bestStreak}',
                          onHero: colors.heroOnPrimary,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                      Expanded(
                        child: _HeroStat(
                          label: 'Success rate',
                          value: '${dashboard.successRate.toStringAsFixed(0)}%',
                          onHero: colors.heroOnPrimary,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                      Expanded(
                        child: _HeroStat(
                          label: 'Total check-ins',
                          value: '${dashboard.totalCheckIns}',
                          onHero: colors.heroOnPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: rateFraction,
                    minHeight: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFA7F3D0)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.value,
    required this.onHero,
  });

  final String label;
  final String value;
  final Color onHero;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: onHero,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: onHero.withValues(alpha: 0.78),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.latest,
    required this.onCheckIn,
    this.onUpdate,
  });

  final CheckIn? latest;
  final VoidCallback onCheckIn;
  final VoidCallback? onUpdate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final checkIn = latest;
    final checkedIn = checkIn != null && checkIn.isToday;
    final status = checkIn?.status;
    final (accent, surface) = status != null
        ? colors.colorsForStatus(status)
        : (colors.successAccent, colors.successSurface);

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: checkedIn
                      ? surface
                      : theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  checkedIn
                      ? (status != null
                          ? iconForCheckInStatus(status)
                          : Icons.check_circle_rounded)
                      : Icons.wb_sunny_outlined,
                  size: 20,
                  color: checkedIn ? accent : theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Today', style: theme.textTheme.titleMedium),
                    Text(
                      checkedIn
                          ? 'Checked in today'
                          : 'Take 10 seconds to check in',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (checkedIn && status != null)
                StatusPill(
                  label: status.label,
                  foreground: accent,
                  background: surface,
                ),
            ],
          ),
          if (checkedIn) ...[
            if ((checkIn.note ?? '').isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 15,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        checkIn.note!,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (onUpdate != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onUpdate,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Update today'),
                ),
              ),
            ],
          ] else ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCheckIn,
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Check in for today'),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.dashboard,
    required this.showSupport,
    required this.onOpenSupport,
    required this.onOpenInsights,
  });

  final Dashboard dashboard;
  final bool showSupport;
  final VoidCallback onOpenSupport;
  final VoidCallback onOpenInsights;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        if (showSupport) ...[
          Expanded(
            child: _QuickActionTile(
              icon: Icons.health_and_safety_rounded,
              accent: colors.sosAccent,
              surface: colors.sosSurface,
              title: 'Support & SOS',
              subtitle: 'Plan & crisis help',
              onTap: onOpenSupport,
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: _QuickActionTile(
            icon: Icons.insights_rounded,
            accent: colors.streakAccent,
            surface: colors.streakSurface,
            title: 'Weekly insights',
            subtitle: 'Report & history',
            onTap: onOpenInsights,
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.accent,
    required this.surface,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final Color surface;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    return Material(
      color: colors.surfaceCard,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({
    required this.dashboard,
    required this.onReturned,
  });

  final Dashboard dashboard;
  final VoidCallback onReturned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final pending = dashboard.pendingPartnerRequests ?? 0;

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.diversity_1_rounded,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text('Partner', style: theme.textTheme.titleMedium),
              const Spacer(),
              if (!dashboard.hasPartner && pending > 0)
                StatusPill(
                  label: '$pending pending',
                  foreground: colors.streakAccent,
                  background: colors.streakSurface,
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (dashboard.hasPartner) ...[
            Row(
              children: [
                UserAvatar(
                  name: dashboard.partnerName!,
                  radius: 24,
                  showOnlineDot: dashboard.partnerCheckedInToday == true,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dashboard.partnerName!,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusPill(
                            label:
                                'Streak: ${dashboard.partnerCurrentStreak ?? 0}',
                            icon: Icons.local_fire_department_rounded,
                            foreground: colors.streakAccent,
                            background: colors.streakSurface,
                          ),
                          if (dashboard.partnerCheckedInToday == true)
                            StatusPill(
                              label: 'Checked in today',
                              icon: Icons.check_rounded,
                              foreground: colors.successAccent,
                              background: colors.successSurface,
                            )
                          else if ((dashboard.daysSinceLastCheckIn ?? -1) >= 0)
                            Text(
                              '${dashboard.daysSinceLastCheckIn} day(s) since their last check-in',
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                    ),
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ChatScreen()),
                      );
                      onReturned();
                    },
                    icon: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 18),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Message partner'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                    ),
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const PartnerScreen()),
                      );
                      onReturned();
                    },
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Manage partner'),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            Text(
              'No partner connected yet. Invite someone you trust by email or a private invite code — you will see their check-ins here.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            FilledButton.tonalIcon(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PartnerScreen()),
                );
                onReturned();
              },
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('Find a partner'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActivitySummaryRow extends StatelessWidget {
  const _ActivitySummaryRow({
    required this.dashboard,
    this.onOpenChat,
    required this.onOpenProgress,
  });

  final Dashboard dashboard;
  final VoidCallback? onOpenChat;
  final VoidCallback onOpenProgress;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ActionChip(
          avatar: const Icon(Icons.forum_outlined, size: 17),
          label: Text('${dashboard.unreadMessages} unread'),
          onPressed: onOpenChat,
        ),
        ActionChip(
          avatar: const Icon(Icons.emoji_events_outlined, size: 17),
          label: Text('${dashboard.achievementCount} achievements'),
          onPressed: onOpenProgress,
        ),
      ],
    );
  }
}

/// Bottom sheet for submitting or updating today's check-in. Pops with `true`
/// when saved successfully.
class _CheckInSheet extends StatefulWidget {
  const _CheckInSheet({this.existing});

  final CheckIn? existing;

  @override
  State<_CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends State<_CheckInSheet> {
  CheckInStatus? _status;
  late final TextEditingController _note;
  bool _busy = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _status = widget.existing?.status;
    _note = TextEditingController(text: widget.existing?.note ?? '');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final status = _status;
    if (status == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = context.read<CheckInApi>();
      if (_isEdit) {
        await api.updateToday(status: status, note: _note.text);
      } else {
        await api.submit(status: status, note: _note.text);
      }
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
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 18,
          right: 18,
          top: 0,
          bottom: MediaQuery.of(context).viewInsets.bottom + 14,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? 'Update today\'s check-in' : 'How was today?',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 2),
            Text(
              'Your private note is never shared with your partner.',
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 10),
            for (final status in CheckInStatus.values) ...[
              _buildStatusOption(status),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 4),
            TextFormField(
              controller: _note,
              minLines: 1,
              maxLines: 2,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Anything you want to remember about today',
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              InlineErrorBanner(message: _error!),
            ],
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _status == null || _busy ? null : _submit,
              child: _busy
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.onPrimary,
                      ),
                    )
                  : Text(_isEdit ? 'Save check-in' : 'Submit check-in'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusOption(CheckInStatus status) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final selected = _status == status;
    final (accent, surface) = colors.colorsForStatus(status);

    return Material(
      color: selected ? surface : colors.surfaceCard,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => setState(() => _status = status),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : colors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: selected ? accent.withValues(alpha: 0.16) : surface,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  iconForCheckInStatus(status),
                  color: accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: selected ? accent : theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      descriptionForCheckInStatus(status),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? accent : colors.border,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
