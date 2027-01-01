import '../../ui/appearance_settings.dart' show sgStrings;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../navigation/chat_presence.dart';
import '../../services/chat_log.dart';
import '../../services/chat_service.dart';

import '../../ui/sg_tokens.dart';
import '../../ui/sg_text.dart';
import '../../l10n/current_strings.dart';

/// In-trip chat screen.
///
/// Connects to /ws/ride/trip/<id>/chat/ for live messages and falls
/// back to the REST history endpoint for backfill on screen-open.
/// Both rider and driver use the same screen; the backend stamps
/// `sender_role` so the UI can lane the bubbles correctly.
class TripChatScreen extends StatefulWidget {
  final int tripId;
  final String myRole;

  /// A finished trip's chat: the history, with no box to type in.
  final bool readOnly;

  /// The socket and history client; tests pass their own.
  final ChatService Function() service;

  const TripChatScreen({
    super.key,
    required this.tripId,
    required this.myRole,
    this.readOnly = false,
    this.service = ChatService.new,
  });

  @override
  State<TripChatScreen> createState() => _TripChatScreenState();
}

class _TripChatScreenState extends State<TripChatScreen>
    with WidgetsBindingObserver {
  /// Inside the 30-60 s the server asks for.
  static const _pingEvery = Duration(seconds: 45);

  late final ChatService _svc = widget.service();
  Timer? _ping;
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  late final ChatLog _log = ChatLog(myRole: widget.myRole);
  List<Map<String, dynamic>> get _messages => _log.messages;
  StreamSubscription? _sub;
  Timer? _expiry;
  String? _token;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ChatPresence.open(widget.tripId);
    // Round 21: a "New message" banner shown just before this chat opened
    // (a push tap) must not stay over it.
    if (ChatPresence.recentlyAnnounced(widget.tripId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      });
    }
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
  }

  void _startPinging() {
    _ping?.cancel();
    _svc.ping();
    _ping = Timer.periodic(_pingEvery, (_) => _svc.ping());
  }

  void _stopPinging() {
    _ping?.cancel();
    _ping = null;
    _svc.away();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.readOnly) return;
    if (state == AppLifecycleState.resumed) {
      _startPinging();
    } else if (state == AppLifecycleState.paused) {
      _stopPinging();
    }
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('access_token');
    if (_token == null) {
      setState(() => _loading = false);
      return;
    }
    var history = const <Map<String, dynamic>>[];
    try {
      history = await _svc.fetchHistory(tripId: widget.tripId, token: _token!);
    } catch (e) {
      debugPrint('chat history failed: $e');
    }
    if (!mounted) return;
    setState(() {
      _log.loadHistory(history);
      _loading = false;
    });
    if (widget.readOnly) {
      _scrollToBottom();
      return;
    }
    _sub = _svc.events.listen(_onEvent);
    _svc.connect(tripId: widget.tripId, token: _token!);
    _scrollToBottom();
    _expiry = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted && _log.expirePending(const Duration(seconds: 10))) {
        setState(() {});
      }
    });
  }

  void _onEvent(Map<String, dynamic> event) {
    // The socket is up: say the history we showed is read.
    if (event['type'] == 'connected') {
      // A reconnect behind the lock screen must not claim the rider is reading.
      final life = WidgetsBinding.instance.lifecycleState;
      if (life == null || life == AppLifecycleState.resumed) _startPinging();
      _svc.markRead();
      return;
    }
    var changed = false;
    setState(() => changed = _log.applyEvent(event));
    if (changed) {
      _scrollToBottom();
      // A peer message that arrives while the chat is open is read at once.
      if (event['type'] == 'message' &&
          event['sender_role'] != widget.myRole &&
          event['is_system'] != true) {
        _svc.markRead();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send([String? retryBody]) {
    final body = retryBody ?? _ctrl.text.trim();
    if (body.isEmpty) return;
    final clientId = _log.newClientId();
    // Shown at once as pending; the server's broadcast carries the same
    // client_id and replaces this bubble (never adds a second one).
    setState(() {
      _log.addPending(clientId: clientId, body: body, role: widget.myRole);
    });
    if (retryBody == null) _ctrl.clear();
    if (!_svc.send(body, clientId: clientId)) {
      setState(() => _log.markFailed(clientId));
    }
    _scrollToBottom();
  }

  String? _noteFor(BuildContext context, Map<String, dynamic> m) {
    final l = sgStrings(context);
    switch (m['_state']) {
      case 'pending':
        return l.chatSending;
      case 'failed':
        return m['_reason'] == 'CHAT_CLOSED'
            ? l.chatClosedNote
            : l.chatNotSentNote;
    }
    return null;
  }

  @override
  void dispose() {
    ChatPresence.close(widget.tripId);
    WidgetsBinding.instance.removeObserver(this);
    if (!widget.readOnly) _stopPinging();
    _expiry?.cancel();
    _sub?.cancel();
    _svc.dispose();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SgColors.bg000,
      appBar: AppBar(
        backgroundColor: SgColors.bg000,
        title: Text(
          sgStringsNow().ltTripChat,
          style: TextStyle(color: SgColors.ink, fontWeight: FontWeight.w600),
        ),
        iconTheme: IconThemeData(color: SgColors.ink),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? Center(
                    child: CircularProgressIndicator(color: SgColors.gold500),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = _messages[i];
                      final isMine = m['sender_role'] == widget.myRole;
                      final isSystem =
                          m['is_system'] == true ||
                          m['sender_role'] == 'system';
                      return _Bubble(
                        body: (m['body'] ?? '').toString(),
                        isMine: isMine,
                        isSystem: isSystem,
                        createdAt: m['created_at']?.toString(),
                        note: _noteFor(context, m),
                        onRetry:
                            m['_state'] == 'failed' &&
                                m['_reason'] != 'CHAT_CLOSED'
                            ? () {
                                final body = _log.remove(
                                  m['client_id'].toString(),
                                );
                                if (body != null) _send(body);
                              }
                            : null,
                      );
                    },
                  ),
          ),
          if (widget.readOnly)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  sgStrings(context).chatReadOnlyNote,
                  key: const Key('chat_read_only'),
                  textAlign: TextAlign.center,
                  style: SgText.caption,
                ),
              ),
            )
          else
            SafeArea(
              top: false,
              child: Container(
                color: SgColors.bg200,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        style: TextStyle(color: SgColors.ink),
                        maxLines: 4,
                        minLines: 1,
                        decoration: InputDecoration(
                          hintText: sgStrings(context).messageDriverHint,
                          hintStyle: TextStyle(color: SgColors.inkMuted),
                          filled: true,
                          fillColor: SgColors.bg300,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(Icons.send, color: SgColors.goldText),
                      onPressed: _send,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.body,
    required this.isMine,
    required this.isSystem,
    this.createdAt,
    this.note,
    this.onRetry,
  });
  final String? note;
  final VoidCallback? onRetry;
  final String body;
  final bool isMine;
  final bool isSystem;
  final String? createdAt;

  @override
  Widget build(BuildContext context) {
    if (isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Text(
            body,
            style: TextStyle(
              color: SgColors.inkMuted,
              fontStyle: FontStyle.italic,
              fontSize: SgText.sizeSmall,
            ),
          ),
        ),
      );
    }
    final align = isMine ? Alignment.centerRight : Alignment.centerLeft;
    final bg = isMine ? SgColors.gold500 : SgColors.bg300;
    final fg = isMine ? SgColors.onGold : SgColors.ink;
    return Align(
      alignment: align,
      child: GestureDetector(
        key: onRetry == null ? null : const ValueKey('chat_retry'),
        onTap: onRetry,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                body,
                style: TextStyle(color: fg, fontSize: SgText.sizeSmall),
              ),
              if (note != null) ...[
                const SizedBox(height: 4),
                Text(
                  note!,
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.7),
                    fontSize: SgText.sizeSmall,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ] else if (createdAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  _formatTime(createdAt!),
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.6),
                    fontSize: SgText.sizeSmall,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat('HH:mm').format(dt);
    } catch (_) {
      return '';
    }
  }
}
