import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api/dto.dart';
import '../api/partner_api.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

/// Connect with a recovery partner: search by exact email, share/redeem
/// privacy-friendly single-use invite codes, manage requests, and unpair.
class PartnerScreen extends StatefulWidget {
  const PartnerScreen({super.key});

  @override
  State<PartnerScreen> createState() => _PartnerScreenState();
}

class _PartnerScreenState extends State<PartnerScreen> {
  Partner? _partner;
  List<PartnerRequest> _incoming = const [];
  List<SentRequest> _sent = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final api = context.read<PartnerApi>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        api.current(),
        api.incomingRequests(),
        api.sentRequests(),
      ]);
      if (!mounted) return;
      setState(() {
        _partner = results[0] as Partner?;
        _incoming = results[1] as List<PartnerRequest>;
        _sent = results[2] as List<SentRequest>;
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

  Future<void> _unpair() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unpair from partner?'),
        content: const Text(
          'You will no longer see each other\'s check-ins or receive each '
          'other\'s notifications. You can always connect with a new partner '
          'afterwards.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Unpair'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<PartnerApi>().unpair();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
    _refresh();
  }

  Future<void> _answer(PartnerRequest request, {required bool accept}) async {
    final api = context.read<PartnerApi>();
    try {
      if (accept) {
        await api.accept(request.id!);
      } else {
        await api.reject(request.id!);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
    _refresh();
  }

  Future<void> _cancelSent(SentRequest request) async {
    final id = request.requestId;
    if (id == null) return;
    try {
      await context.read<PartnerApi>().cancelRequest(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Partner request cancelled')),
      );
      _refresh();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openInviteCodeSheet() async {
    final paired = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _InviteCodeSheet(),
    );
    if (paired == true && mounted) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Partner')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  if (_error != null)
                    ErrorRetryCard(message: _error!, onRetry: _refresh)
                  else ...[
                    if (_partner != null) ...[
                      SurfaceCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                UserAvatar(
                                  name: _partner!.name,
                                  radius: 28,
                                  showOnlineDot: true,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _partner!.name,
                                        style: theme.textTheme.titleLarge,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _partner!.email,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      const SizedBox(height: 8),
                                      StatusPill(
                                        label: 'Connected partner',
                                        icon: Icons.verified_user_outlined,
                                        foreground: colors.successAccent,
                                        background: colors.successSurface,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Unpair',
                                  style: IconButton.styleFrom(
                                    foregroundColor: theme.colorScheme.error,
                                    backgroundColor:
                                        theme.colorScheme.errorContainer,
                                  ),
                                  icon: const Icon(Icons.link_off_rounded),
                                  onPressed: _unpair,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colors.surfaceSubtle,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.shield_outlined,
                                    size: 16,
                                    color: colors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Only check-in status & milestones are shared. Private journal notes stay hidden.',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      _SearchCard(onSent: _refresh),
                      const SizedBox(height: 14),
                      SurfaceCard(
                        color: colors.surfaceSubtle,
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.qr_code_2_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Prefer not to share email?',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    'Pair privately with a single-use 24h invite code.',
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonal(
                              onPressed: _openInviteCodeSheet,
                              child: const Text('Invite code'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_incoming.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      SectionHeader(
                        title: 'Incoming requests',
                        trailing: StatusPill(
                          label: '${_incoming.length}',
                          foreground: theme.colorScheme.primary,
                          background: theme.colorScheme.primaryContainer,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final request in _incoming) ...[
                        SurfaceCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  UserAvatar(
                                      name: request.senderName, radius: 22),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          request.senderName,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        Text(
                                          'Wants to be your recovery partner',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          _answer(request, accept: false),
                                      child: const Text('Reject'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton(
                                      onPressed: () =>
                                          _answer(request, accept: true),
                                      child: const Text('Accept'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                    if (_sent.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      SectionHeader(
                        title: 'Sent requests',
                        trailing: StatusPill(
                          label: '${_sent.length}',
                          foreground: colors.streakAccent,
                          background: colors.streakSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SurfaceCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < _sent.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 6,
                                ),
                                leading: UserAvatar(
                                  name: _sent[i].receiverName,
                                  radius: 20,
                                ),
                                title: Text(
                                  _sent[i].receiverName,
                                  style: theme.textTheme.titleSmall,
                                ),
                                subtitle: const Text('Awaiting response'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    StatusPill(
                                      label: 'Pending',
                                      foreground: colors.streakAccent,
                                      background: colors.streakSurface,
                                    ),
                                    if (_sent[i].requestId != null)
                                      IconButton(
                                        tooltip: 'Cancel request',
                                        icon: const Icon(Icons.close_rounded,
                                            size: 18),
                                        onPressed: () => _cancelSent(_sent[i]),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
    );
  }
}

/// The no-partner state: search by exact email and invite the match.
class _SearchCard extends StatefulWidget {
  const _SearchCard({required this.onSent});

  final VoidCallback onSent;

  @override
  State<_SearchCard> createState() => _SearchCardState();
}

class _SearchCardState extends State<_SearchCard> {
  final _email = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  UserResponse? _found;
  bool _searching = false;
  bool _sending = false;
  String? _searchError;
  String? _sendError;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (!_formKey.currentState!.validate() || _searching) return;
    setState(() {
      _searching = true;
      _searchError = null;
      _sendError = null;
      _found = null;
    });
    try {
      final user =
          await context.read<PartnerApi>().searchByEmail(_email.text.trim());
      if (!mounted) return;
      setState(() {
        _found = user;
        _searchError = user == null ? 'No account found for that email.' : null;
        _searching = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _searchError = e.message;
        _searching = false;
      });
    }
  }

  Future<void> _send() async {
    final found = _found;
    if (found == null || _sending) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await context.read<PartnerApi>().sendRequest(receiverId: found.id);
      if (!mounted) return;
      setState(() {
        _found = null;
        _sending = false;
      });
      _email.clear();
      widget.onSent();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _sendError = e.message;
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.diversity_1_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Connect with a partner',
                          style: theme.textTheme.titleMedium),
                      Text(
                        'Exact-email lookup keeps every user private.',
                        style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Recovery partners see each other\'s check-ins and get '
              'notified about relapses, milestones and missed check-ins.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              decoration: InputDecoration(
                labelText: 'Partner\'s email',
                prefixIcon: const Icon(Icons.email_outlined),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  icon: _searching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  onPressed: _search,
                ),
              ),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              onFieldSubmitted: (_) => _search(),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return 'Email is required';
                final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
                return ok ? null : 'Enter a valid email';
              },
            ),
            if (_searchError != null) ...[
              const SizedBox(height: 12),
              InlineErrorBanner(message: _searchError!),
            ],
            if (_found != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        UserAvatar(name: _found!.name, radius: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_found!.name,
                                  style: theme.textTheme.titleMedium),
                              Text(_found!.email,
                                  style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.person_add_alt_1_rounded,
                              size: 18),
                      label: const Text('Send partner request'),
                    ),
                  ],
                ),
              ),
              if (_sendError != null) ...[
                const SizedBox(height: 10),
                InlineErrorBanner(message: _sendError!),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _InviteCodeSheet extends StatefulWidget {
  const _InviteCodeSheet();

  @override
  State<_InviteCodeSheet> createState() => _InviteCodeSheetState();
}

class _InviteCodeSheetState extends State<_InviteCodeSheet> {
  final _codeInput = TextEditingController();
  PartnerInvite? _generated;
  bool _generating = false;
  bool _accepting = false;
  String? _error;

  @override
  void dispose() {
    _codeInput.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_generating) return;
    setState(() {
      _generating = true;
      _error = null;
    });
    try {
      final invite = await context.read<PartnerApi>().createInvite();
      if (!mounted) return;
      setState(() {
        _generated = invite;
        _generating = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _generating = false;
      });
    }
  }

  Future<void> _accept() async {
    final code = _codeInput.text.trim();
    if (code.isEmpty || _accepting) return;
    setState(() {
      _accepting = true;
      _error = null;
    });
    try {
      final partner = await context.read<PartnerApi>().acceptInvite(code);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Paired with ${partner.name}!')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _accepting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 4,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Private invite code', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Pair without exchanging email addresses. Codes expire in 24 hours and work once.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            Text('Share your code', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            if (_generated != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.primary),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _generated!.code,
                        style: theme.textTheme.titleLarge?.copyWith(
                          letterSpacing: 3,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy code',
                      icon: const Icon(Icons.copy_rounded),
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: _generated!.code));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Invite code copied')),
                        );
                      },
                    ),
                  ],
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: _generating ? null : _generate,
                icon: _generating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.key_rounded, size: 18),
                label: const Text('Generate invite code'),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Divider(height: 1),
            ),
            Text('Have a partner\'s code?', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            TextField(
              controller: _codeInput,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Invite code',
                hintText: 'Paste 8-character code',
                prefixIcon: Icon(Icons.vpn_key_outlined),
              ),
              onSubmitted: (_) => _accept(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              InlineErrorBanner(message: _error!),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _accepting ? null : _accept,
              child: _accepting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Connect with code'),
            ),
          ],
        ),
      ),
    );
  }
}
