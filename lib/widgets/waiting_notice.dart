/// Pickup waiting on the "driver arriving" sheet: the free-time countdown, then
/// a clear notice (and one banner) once the charge has started.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../ui/appearance_settings.dart' show sgStrings;
import '../services/models/waiting_charge.dart';
import '../ui/sg_banner.dart';
import '../ui/sg_text.dart';
import '../ui/sg_tokens.dart';
import '../ui/trip_widgets.dart' show receiptMoney;

/// Trips whose "charge has started" banner was already shown, so the timer and
/// the push never both announce it.
final _announced = <String>{};

@visibleForTesting
void resetWaitingAnnouncements() => _announced.clear();

String _startedText(BuildContext context, WaitingCharge w) =>
    sgStrings(context).waitingChargeStarted(
      w.perMinuteWords ?? receiptMoney(w.perMinute, w.currency),
    );

/// The one banner per trip saying the waiting charge is running.
void announceWaitingStarted(
  BuildContext context,
  String tripId,
  WaitingCharge waiting,
) {
  if (!_announced.add(tripId)) return;
  showSgBanner(context, _startedText(context, waiting));
}

class WaitingNotice extends StatefulWidget {
  const WaitingNotice({
    super.key,
    required this.tripId,
    required this.loadTrip,
    this.now = DateTime.now,
    this.retryEvery = const Duration(seconds: 10),
  });

  final String tripId;

  /// The trip detail's `data`, or null when it cannot be read.
  final Future<Map<dynamic, dynamic>?> Function() loadTrip;
  final DateTime Function() now;

  /// Asked again until the server has the arrival time.
  final Duration retryEvery;

  @override
  State<WaitingNotice> createState() => _WaitingNoticeState();
}

class _WaitingNoticeState extends State<WaitingNotice> {
  WaitingCharge? _waiting;
  Timer? _retry;
  Timer? _tick;

  /// The countdown was on screen, so the start is worth announcing; a trip
  /// opened after the start only shows the started state.
  bool _sawFreeTime = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(WaitingNotice old) {
    super.didUpdateWidget(old);
    if (old.tripId != widget.tripId) {
      _retry?.cancel();
      _tick?.cancel();
      _waiting = null;
      _sawFreeTime = false;
      _load();
    }
  }

  Future<void> _load() async {
    final id = widget.tripId;
    Map<dynamic, dynamic>? trip;
    try {
      trip = await widget.loadTrip();
    } catch (e) {
      debugPrint('Waiting terms not read: $e');
    }
    if (!mounted || id != widget.tripId) return;
    final waiting = WaitingCharge.fromTrip(trip);
    // Read fine and no waiting charge on this trip: nothing more to ask.
    if (waiting == null && trip != null) return;
    final from = waiting?.chargingFrom;
    if (from == null) {
      _retry = Timer(widget.retryEvery, _load);
      return;
    }
    setState(() {
      _waiting = waiting;
      _sawFreeTime = widget.now().isBefore(from);
    });
    if (_sawFreeTime) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    }
  }

  void _onTick() {
    if (!mounted) return;
    setState(() {});
    final waiting = _waiting!;
    if (widget.now().isBefore(waiting.chargingFrom!)) return;
    _tick?.cancel();
    announceWaitingStarted(context, widget.tripId, waiting);
  }

  @override
  void dispose() {
    _retry?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = _waiting;
    if (w == null) return const SizedBox.shrink();
    final left = w.chargingFrom!.difference(widget.now());
    final started = left <= Duration.zero;
    final seconds = (left.inMilliseconds / 1000).ceil();
    final time =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Padding(
      padding: EdgeInsets.only(top: SgSpace.s3),
      child: Text(
        started
            ? _startedText(context, w)
            : sgStrings(context).waitingFreeLeft(time),
        key: Key(started ? 'waiting_started' : 'waiting_free'),
        textAlign: TextAlign.center,
        style: SgText.body.copyWith(
          color: started ? SgColors.goldText : SgColors.inkMuted,
          fontWeight: started ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}
