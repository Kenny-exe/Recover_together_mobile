import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/dto.dart';
import '../api/message_api.dart';
import '../api/partner_api.dart';
import '../auth/auth_controller.dart';
import '../realtime/realtime_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

/// The 1:1 conversation with the connected partner. History loads from
/// GET /messages/conversation/{partnerId} (one cursor page), live messages
/// arrive via the SSE `message` event, and sent messages re-sync from the
/// server because the send endpoint returns only a confirmation.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  Partner? _partner;
  List<ChatMessage> _messages = const []; // newest-first
  bool _loading = true;
  String? _error;
  bool _loadingMore = false;
  bool _hasMore = false;
  final _input = TextEditingController();
  bool _sending = false;

  RealtimeService? _realtime;
  void Function(ChatMessage)? _previousOnMessage;

  @override
  void initState() {
    super.initState();
    _load();
    _subscribe();
  }

  @override
  void dispose() {
    final realtime = _realtime;
    if (realtime != null && realtime.onMessage == _onSseMessage) {
      realtime.onMessage = _previousOnMessage;
    }
    _input.dispose();
    super.dispose();
  }

  void _subscribe() {
    final realtime = context.read<RealtimeService>();
    _realtime = realtime;
    _previousOnMessage = realtime.onMessage;
    realtime.onMessage = _onSseMessage;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final partnerApi = context.read<PartnerApi>();
      final messageApi = context.read<MessageApi>();

      final partner = await partnerApi.current();
      if (partner == null) {
        if (!mounted) return;
        setState(() {
          _partner = null;
          _messages = const [];
          _loading = false;
        });
        return;
      }

      final messages = await messageApi.conversation(partner.id!, limit: 50);
      if (!mounted) return;
      setState(() {
        _partner = partner;
        _messages = messages.reversed.toList(); // chronological → newest-first
        _hasMore = messages.length == 50;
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

  /// SSE `message` events are published to the receiver only, so any event
  /// that arrives while this screen is open belongs to this thread.
  void _onSseMessage(ChatMessage message) {
    // Deduplicate by entity id, per the contract's realtime conventions.
    if (_messages.any((m) => m.id != null && m.id == message.id)) return;
    if (!mounted) return;
    setState(() => _messages = [message, ..._messages]);
  }

  Future<void> _loadOlder() async {
    final partner = _partner;
    if (partner == null || _loadingMore || !_hasMore) return;
    final oldestId = _messages
        .map((m) => m.id)
        .whereType<int>()
        .fold<int?>(null, (a, b) => a == null || b < a ? b : a);
    if (oldestId == null) return;

    setState(() => _loadingMore = true);
    try {
      final messageApi = context.read<MessageApi>();
      final older = await messageApi.conversation(
        partner.id!,
        limit: 50,
        beforeId: oldestId,
      );
      if (!mounted) return;
      setState(() {
        _messages = [..._messages, ...older.reversed];
        _hasMore = older.length == 50;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _send() async {
    final partner = _partner;
    final content = _input.text.trim();
    if (partner == null || content.isEmpty || _sending) return;
    if (content.length > 1000) return;

    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final messageApi = context.read<MessageApi>();
      await messageApi.send(partnerId: partner.id!, content: content);
      _input.clear();
      final messages = await messageApi.conversation(partner.id!, limit: 50);
      if (!mounted) return;
      setState(() {
        _messages = messages.reversed.toList();
        _hasMore = messages.length == 50;
        _sending = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final currentUser = context.watch<AuthController>().user;
    final myId = currentUser?.id;
    final myName = currentUser?.name ?? '';
    final partner = _partner;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: _loading || partner == null
            ? const Text('Chat')
            : Row(
                children: [
                  UserAvatar(name: partner.name, radius: 18),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          partner.name,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Recovery partner',
                          style:
                              theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : partner == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: SurfaceCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 28,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Connect with a partner first — their chat opens here '
                            'once you are paired.',
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Row(
                          children: [
                            Expanded(
                                child: InlineErrorBanner(message: _error!)),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: _load,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: _messages.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: colors.surfaceSubtle,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.waving_hand_outlined,
                                        size: 28,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Say hello',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'A quick check-in or word of encouragement goes a long way.',
                                      style: theme.textTheme.bodySmall,
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              reverse: true,
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                              itemCount:
                                  _messages.length + (_hasMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (_hasMore && index == _messages.length) {
                                  return Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 10),
                                    child: Center(
                                      child: _loadingMore
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : OutlinedButton(
                                              onPressed: _loadOlder,
                                              child: const Text('Load older'),
                                            ),
                                    ),
                                  );
                                }
                                final message = _messages[index];
                                final isMine = message.senderId != null &&
                                        myId != null
                                    ? message.senderId == myId
                                    : message.senderName == myName;
                                return _MessageBubble(
                                  message: message,
                                  isMine: isMine,
                                );
                              },
                            ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: colors.surfaceCard,
                        border: Border(top: BorderSide(color: colors.border)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: colors.border),
                                  ),
                                  child: TextField(
                                    controller: _input,
                                    maxLength: 1000,
                                    minLines: 1,
                                    maxLines: 4,
                                    textInputAction: TextInputAction.send,
                                    decoration: const InputDecoration(
                                      hintText: 'Message your partner…',
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding:
                                          EdgeInsets.symmetric(vertical: 11),
                                      counterText: '',
                                    ),
                                    onSubmitted: (_) => _send(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      colors.chatMineStart,
                                      colors.chatMineEnd,
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  tooltip: 'Send',
                                  color: Colors.white,
                                  icon: _sending
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.send, size: 20),
                                  onPressed: _sending ? null : _send,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isMine});

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final time = message.timeLabel;
    final isSos = message.sosAlert == true;

    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(isMine ? 18 : 4),
      bottomRight: Radius.circular(isMine ? 4 : 18),
    );

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          gradient: !isSos && isMine
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [colors.chatMineStart, colors.chatMineEnd],
                )
              : null,
          color: isSos
              ? colors.sosSurface
              : (isMine ? null : colors.chatTheirs),
          borderRadius: radius,
          border: isSos
              ? Border.all(color: colors.sosAccent.withValues(alpha: 0.45))
              : (isMine ? null : Border.all(color: colors.border)),
        ),
        child: Column(
          crossAxisAlignment:
              isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSos) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sos_rounded, size: 15, color: colors.sosAccent),
                  const SizedBox(width: 5),
                  Text(
                    'SOS Alert',
                    style: TextStyle(
                      color: colors.sosAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message.content,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isSos
                    ? theme.colorScheme.onSurface
                    : (isMine ? Colors.white : theme.colorScheme.onSurface),
              ),
            ),
            if (time.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                time,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  color: !isSos && isMine
                      ? Colors.white.withValues(alpha: 0.78)
                      : colors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
