import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../navigation/notification_routes.dart';
import '../services/chat_service.dart';
import 'sg_widgets.dart' show SgIcons;
import 'trip_t2_widgets.dart';

/// The Message button on the trip panels, with the unread count on it.
///
/// The count is read from `GET ride/trip/<id>/chat/unread/` when the button
/// appears and every [pollEvery] while it is on screen (simpler and sturdier
/// than holding a second socket open under the trip screen). It is cleared
/// the moment the chat opens (opening the chat marks the history read) and
/// read again when the chat closes.
class ChatMessageButton extends StatefulWidget {
  const ChatMessageButton({
    super.key,
    required this.tripId,
    required this.label,
    required this.onOpen,
    this.fetchUnread,
    this.pollEvery = const Duration(seconds: 15),
  });

  final int tripId;
  final String label;

  /// Opens the chat; completes when it is closed.
  final Future<void> Function() onOpen;

  /// Test seam; production reads the unread endpoint.
  final Future<int> Function(int tripId)? fetchUnread;
  final Duration pollEvery;

  @override
  State<ChatMessageButton> createState() => _ChatMessageButtonState();
}

class _ChatMessageButtonState extends State<ChatMessageButton> {
  int _unread = 0;
  Timer? _timer;
  bool _chatOpen = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(widget.pollEvery, (_) => _refresh());
  }

  Future<int> _read() async {
    final custom = widget.fetchUnread;
    if (custom != null) return custom(widget.tripId);
    final token = (await SharedPreferences.getInstance()).getString(
      'access_token',
    );
    if (token == null || token.isEmpty) return 0;
    return ChatService().fetchUnread(tripId: widget.tripId, token: token);
  }

  Future<void> _refresh() async {
    if (_chatOpen || widget.tripId <= 0) return;
    final n = await _read();
    if (mounted && !_chatOpen && n != _unread) {
      // A new message while the chat is closed is also said on screen.
      if (n > _unread) announceChatMessage(widget.tripId, context: context);
      setState(() => _unread = n);
    }
  }

  Future<void> _open() async {
    setState(() {
      _unread = 0;
      _chatOpen = true;
    });
    await widget.onOpen();
    _chatOpen = false;
    if (mounted) _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SgIconButtonWide(
    icon: SgIcons.message,
    label: widget.label,
    badge: _unread,
    onTap: _open,
  );
}
