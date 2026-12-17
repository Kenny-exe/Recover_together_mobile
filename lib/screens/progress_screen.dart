import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/checkin_api.dart';
import '../api/dto.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

/// Weekly check-in breakdown, unlocked milestones, and recent check-in log.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  WeeklyReport? _report;
  List<AchievementItem> _achievements = const [];
  List<CheckIn> _history = const [];
  bool _loading = true;
  String? _error;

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
      final api = context.read<CheckInApi>();
      final results = await Future.wait<dynamic>([
        api.weeklyReport(),
        api.achievements(),
        api.history(limit: 14),
      ]);
      if (!mounted) return;
      setState(() {
        _report = results[0] as WeeklyReport;
        _achievements = results[1] as List<AchievementItem>;
        _history = results[2] as List<CheckIn>;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final report = _report;

    return Scaffold(
      appBar: AppBar(title: const Text('Progress & Insights')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  if (_error != null)
                    ErrorRetryCard(message: _error!, onRetry: _load)
                  else if (report != null) ...[
                    // Summary metric cards
                    Row(
                      children: [
                        Expanded(
                          child: _MetricTile(
                            icon: Icons.spa_rounded,
                            accent: colors.successAccent,
                            surface: colors.successSurface,
                            label: 'Clean days',
                            value: '${report.cleanDays}',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MetricTile(
                            icon: Icons.local_fire_department_rounded,
                            accent: colors.streakAccent,
                            surface: colors.streakSurface,
                            label: 'Best streak',
                            value: '${report.bestStreak}',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // 7-day breakdown card
                    SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Last 7 days',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              StatusPill(
                                label:
                                    '${report.successRate.toStringAsFixed(0)}% steady',
                                foreground: colors.successAccent,
                                background: colors.successSurface,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${report.totalCheckIns} check-in${report.totalCheckIns == 1 ? '' : 's'} logged this week',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 16),
                          _BreakdownBar(
                            status: CheckInStatus.success,
                            count: report.successDays,
                            total: report.totalCheckIns,
                          ),
                          const SizedBox(height: 10),
                          _BreakdownBar(
                            status: CheckInStatus.struggling,
                            count: report.strugglingDays,
                            total: report.totalCheckIns,
                          ),
                          const SizedBox(height: 10),
                          _BreakdownBar(
                            status: CheckInStatus.strongUrge,
                            count: report.strongUrgeDays,
                            total: report.totalCheckIns,
                          ),
                          const SizedBox(height: 10),
                          _BreakdownBar(
                            status: CheckInStatus.needSupport,
                            count: report.needSupportDays,
                            total: report.totalCheckIns,
                          ),
                          const SizedBox(height: 10),
                          _BreakdownBar(
                            status: CheckInStatus.relapse,
                            count: report.relapseDays,
                            total: report.totalCheckIns,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SectionHeader(
                      title: 'Achievements',
                      subtitle: '${_achievements.length} unlocked',
                    ),
                    const SizedBox(height: 10),
                    if (_achievements.isEmpty)
                      SurfaceCard(
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colors.streakSurface,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.emoji_events_outlined,
                                color: colors.streakAccent,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Keep checking in daily — milestones unlock automatically at 3, 7, 14, and 30 days.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final badge in _achievements) ...[
                        SurfaceCard(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: colors.streakSurface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.emoji_events_rounded,
                                  color: colors.streakAccent,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      badge.title,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      badge.description,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    const SizedBox(height: 22),
                    const SectionHeader(
                      title: 'Recent check-ins',
                      subtitle: 'Your notes stay private to you',
                    ),
                    const SizedBox(height: 10),
                    if (_history.isEmpty)
                      SurfaceCard(
                        child: Center(
                          child: Text(
                            'Your check-in journal will appear here.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      )
                    else
                      for (final item in _history) ...[
                        _HistoryRow(checkIn: item),
                        const SizedBox(height: 10),
                      ],
                  ],
                ],
              ),
            ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.accent,
    required this.surface,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color accent;
  final Color surface;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _BreakdownBar extends StatelessWidget {
  const _BreakdownBar({
    required this.status,
    required this.count,
    required this.total,
  });

  final CheckInStatus status;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final (accent, surface) = colors.colorsForStatus(status);
    final fraction = total > 0 ? (count / total).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(iconForCheckInStatus(status), size: 16, color: accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                status.label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
            Text(
              '$count',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: count > 0 ? accent : colors.textSecondary,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 7,
            backgroundColor: surface,
            valueColor: AlwaysStoppedAnimation(accent),
          ),
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.checkIn});

  final CheckIn checkIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final status = checkIn.status;
    final (accent, surface) = status != null
        ? colors.colorsForStatus(status)
        : (theme.colorScheme.primary, colors.surfaceSubtle);

    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                checkIn.date,
                style: theme.textTheme.titleSmall,
              ),
              const Spacer(),
              if (status != null)
                StatusPill(
                  label: status.label,
                  icon: iconForCheckInStatus(status),
                  foreground: accent,
                  background: surface,
                ),
            ],
          ),
          if ((checkIn.note ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(checkIn.note!, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
