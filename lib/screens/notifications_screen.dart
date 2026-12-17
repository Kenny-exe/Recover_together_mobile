import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/dto.dart';
import '../api/notification_api.dart';
import '../realtime/realtime_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'notification_prefs_screen.dart';

IconData _iconForType(String? type) => switch (type) {
      'NEW_MESSAGE' => Icons.chat_bubble_outline_rounded,
      'SOS_ALERT' => Icons.sos_rounded,
      'PARTNER_RELAPSE' => Icons.restart_alt_rounded,
      'MISSED_CHECKIN' => Icons.event_busy_outlined,
      'ACHIEVEMENT_UNLOCKED' => Icons.emoji_events_outlined,
      'PARTNER_ACHIEVEMENT' => Icons.workspace_premium_outlined,
      'DAILY_CHECKIN_REMINDER' => Icons.notifications_active_outlined,
      'SUPPORT_REQUEST' => Icons.volunteer_activism_outlined,
      'SUPPORT_ACKNOWLEDGED' => Icons.favorite_outline_rounded,
      'PARTNER_REQUEST_RECEIVED' => Icons.person_add_alt_1_outlined,
      'PARTNER_REQUEST_ACCEPTED' => Icons.diversity_1_rounded,
      'PARTNER_UNPAIRED' => Icons.link_off_rounded,
      _ => Icons.notifications_outlined,
    };

(Color accent, Color surface) _colorsForType(
    String? type, AppColors colors, ColorScheme scheme) {
  return switch (type) {
    'SOS_ALERT' || 'PARTNER_RELAPSE' => (colors.sosAccent, colors.sosSurface),
    'ACHIEVEMENT_UNLOCKED' || 'PARTNER_ACHIEVEMENT' => (
        colors.streakAccent,
        colors.streakSurface,
      ),
    'SUPPORT_REQUEST' || 'SUPPORT_ACKNOWLEDGED' => (
        colors.supportAccent,
        colors.supportSurface,
      ),
    'MISSED_CHECKIN' => (colors.warningAccent, colors.warningSurface),
    'PARTNER_REQUEST_ACCEPTED' => (colors.successAccent, colors.successSurface),
    _ => (scheme.primary, scheme.primaryContainer),
  };
}

/// The notification inbox: history from GET /notifications (newest-first
/// cursor pages), live arrivals via the SSE `notification` event, and the
/// contract's read/delete actions.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = const [];
  int _unread = 0;
  bool _loading = true;
  String? _error;
  bool _loadingMore = false;
  bool _hasMore = false;

  RealtimeService? _realtime;
  void Function(AppNotification)? _previousOnNotification;

  @override
  void initState() {
    super.initState();
    _load();
    _subscribe();
  }

  @override
  void dispose() {
    final realtime = _realtime;
    if (realtime != null && realtime.onNotification == _onSseNotification) {
      realtime.onNotification = _previousOnNotification;
    }
    super.dispose();
  }

  void _subscribe() {
    final realtime = context.read<RealtimeService>();
    _realtime = realtime;
    _previousOnNotification = realtime.onNotification;
    realtime.onNotification = _onSseNotification;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<NotificationApi>();
      final itemsFuture = api.list(limit: 20);
      final unreadFuture = api.unreadCount();
      final items = await itemsFuture;
      final unread = await unreadFuture;
      if (!mounted) return;
      setState(() {
        _items = items;
        _unread = unread;
        _hasMore = items.length == 20;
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

  void _onSseNotification(AppNotification notification) {
    if (_items.any((n) => n.id != null && n.id == notification.id)) return;
    if (!mounted) return;
    setState(() {
      _items = [notification, ..._items];
      if (notification.read != true) _unread++;
    });
  }

  Future<void> _markRead(AppNotification notification) async {
    if (notification.read == true || notification.id == null) return;
    try {
      await context.read<NotificationApi>().markRead(notification.id!);
      if (!mounted) return;
      setState(() {
        _items = [
          for (final n in _items)
            if (n.id == notification.id)
              AppNotification(
                id: n.id,
                type: n.type,
                message: n.message,
                read: true,
                createdAt: n.createdAt,
              )
            else
              n,
        ];
        _unread = (_unread - 1).clamp(0, _unread);
      });
    } on ApiException catch (e) {
      _showError(e.message);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await context.read<NotificationApi>().markAllRead();
      if (!mounted) return;
      setState(() {
        _items = [
          for (final n in _items)
            AppNotification(
              id: n.id,
              type: n.type,
              message: n.message,
              read: true,
              createdAt: n.createdAt,
            ),
        ];
        _unread = 0;
      });
    } on ApiException catch (e) {
      _showError(e.message);
    }
  }

  Future<void> _remove(AppNotification notification) async {
    if (notification.id == null) {
      setState(() => _items = _items.where((n) => n != notification).toList());
      return;
    }
    try {
      await context.read<NotificationApi>().remove(notification.id!);
      if (!mounted) return;
      setState(() {
        _items = _items.where((n) => n.id != notification.id).toList();
        if (notification.read != true) {
          _unread = (_unread - 1).clamp(0, _unread);
        }
      });
    } on ApiException catch (e) {
      _showError(e.message);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _items.isEmpty) return;
    final oldestId = _items.last.id;
    if (oldestId == null) return;
    setState(() => _loadingMore = true);
    try {
      final older = await context
          .read<NotificationApi>()
          .list(limit: 20, beforeId: oldestId);
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...older];
        _hasMore = older.length == 20;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      _showError(e.message);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          HeaderIconAction(
            tooltip: 'Notification settings',
            icon: Icons.tune_rounded,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const NotificationPrefsScreen(),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                children: [
                  Row(
                    children: [
                      StatusPill(
                        label:
                            _unread == 0 ? 'All caught up' : '$_unread unread',
                        icon: _unread == 0
                            ? Icons.check_circle_outline_rounded
                            : Icons.mark_chat_unread_outlined,
                        foreground: _unread == 0
                            ? colors.successAccent
                            : theme.colorScheme.primary,
                        background: _unread == 0
                            ? colors.successSurface
                            : theme.colorScheme.primaryContainer,
                      ),
                      const Spacer(),
                      if (_unread > 0)
                        TextButton.icon(
                          onPressed: _markAllRead,
                          icon: const Icon(Icons.done_all_rounded, size: 18),
                          label: const Text('Mark all read'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_error != null)
                    ErrorRetryCard(message: _error!, onRetry: _load)
                  else if (_items.isEmpty)
                    SurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 36,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: colors.surfaceSubtle,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.notifications_none_rounded,
                              size: 30,
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'No notifications yet.',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Check-ins, partner activity and achievements will '
                            'appear here.',
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else ...[
                    for (final notification in _items) ...[
                      _NotificationCard(
                        notification: notification,
                        onTap: () => _markRead(notification),
                        onDismissed: () => _remove(notification),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (_hasMore)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: _loadingMore
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : OutlinedButton(
                                  onPressed: _loadMore,
                                  child: const Text('Load more'),
                                ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.onTap,
    required this.onDismissed,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final unread = notification.read != true;
    final (accent, surface) =
        _colorsForType(notification.type, colors, theme.colorScheme);

    return Dismissible(
      key: ValueKey('notification-${notification.id ?? notification.message}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) => onDismissed(),
      child: Material(
        color: unread
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.25)
            : colors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: unread
                    ? theme.colorScheme.primary.withValues(alpha: 0.35)
                    : colors.border,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _iconForType(notification.type),
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.message,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight:
                              unread ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      if (notification.timestampLabel.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          notification.timestampLabel,
                          style:
                              theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                if (unread)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 6),
                    child: Container(
                      key: ValueKey('dot-${notification.id}'),
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
