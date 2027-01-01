/// One trip: where from and to, who drove, what it cost, its receipt and its
/// chat (round 19: where a notification about a trip goes).
library;

import '../../core/passenger.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/ride_service.dart';
import '../../ui/appearance_settings.dart' show sgStrings;
import '../../ui/sg_banner.dart';
import '../../ui/sg_text.dart';
import '../../ui/sg_tokens.dart';
import '../../ui/sg_widgets.dart';
import '../../services/models/waiting_charge.dart';
import '../../ui/trip_widgets.dart' show receiptMoney;
import '../receipt/receipt_viewer_screen.dart';
import 'trip_chat_screen.dart';

/// A trip that is over: its chat is read only.
bool tripIsOver(String? status) =>
    status == 'completed' || status == 'cancelled';

Future<Map<String, dynamic>?> _loadTrip(RideService service, int tripId) async {
  final token = (await SharedPreferences.getInstance()).getString(
    'access_token',
  );
  if (token == null) return null;
  final answer = await service.getTripDetails(token, '$tripId');
  final data = answer?['data'];
  return data is Map ? Map<String, dynamic>.from(data) : null;
}

/// [_loadTrip], with the charged total and the billed waiting from the trip
/// record laid over a completed trip (the details answer has only the quote's
/// side of it). Shown as before when that cannot be read.
Future<Map<String, dynamic>?> _loadTripWithCharges(
  RideService service,
  int tripId,
) async {
  final trip = await _loadTrip(service, tripId);
  if (trip == null || trip['status']?.toString() != 'completed') return trip;
  final token = (await SharedPreferences.getInstance()).getString(
    'access_token',
  );
  if (token == null) return trip;
  final record = (await service.getTripStatus(token, '$tripId'))?['data'];
  if (record is! Map) return trip;
  return {
    ...trip,
    for (final k in const [
      'total_charged',
      'final_fare',
      'currency',
      'waiting',
    ])
      if (record[k] != null) k: record[k],
  };
}

/// `/chat/<id>`: the trip's chat, read only once the trip is over (also when
/// the trip cannot be read: typing into an unknown chat helps nobody).
class TripChatRoute extends StatefulWidget {
  const TripChatRoute({super.key, required this.tripId, this.rideService});
  final int tripId;
  final RideService? rideService;

  @override
  State<TripChatRoute> createState() => _TripChatRouteState();
}

class _TripChatRouteState extends State<TripChatRoute> {
  late final Future<Map<String, dynamic>?> _trip = _loadTrip(
    widget.rideService ?? RideService(),
    widget.tripId,
  );

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _trip,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return Scaffold(
          backgroundColor: SgColors.bg000,
          body: Center(
            child: CircularProgressIndicator(color: SgColors.gold500),
          ),
        );
      }
      final status = snapshot.data?['status']?.toString();
      return TripChatScreen(
        tripId: widget.tripId,
        myRole: 'rider',
        readOnly: status == null || tripIsOver(status),
      );
    },
  );
}

class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({super.key, required this.tripId, this.rideService});
  final int tripId;
  final RideService? rideService;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  late final RideService _service = widget.rideService ?? RideService();
  late Future<Map<String, dynamic>?> _trip = _loadTripWithCharges(
    _service,
    widget.tripId,
  );

  Future<void> _receipt() async {
    final token = (await SharedPreferences.getInstance()).getString(
      'access_token',
    );
    if (token == null) return;
    try {
      final file = await _service.getReceiptFile(token, '${widget.tripId}');
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ReceiptViewerScreen(bytes: file.bytes, fileName: file.fileName),
        ),
      );
    } on ReceiptException catch (e) {
      if (mounted)
        showSgBanner(
          context,
          e.message ?? sgStrings(context).receiptNotReady,
          error: true,
        );
    } catch (_) {
      if (mounted) showSgBanner(context, sgStrings(context).receiptNotReady);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = sgStrings(context);
    return Scaffold(
      backgroundColor: SgColors.bg000,
      appBar: AppBar(
        backgroundColor: SgColors.bg000,
        iconTheme: IconThemeData(color: SgColors.ink),
        title: Text(
          l.tripDetailsTitle,
          style: SgText.title.copyWith(color: SgColors.ink),
        ),
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: FutureBuilder(
        future: _trip,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: CircularProgressIndicator(color: SgColors.gold500),
            );
          }
          final trip = snapshot.data;
          if (trip == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.loadErrTrips, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => setState(
                        () => _trip = _loadTripWithCharges(
                          _service,
                          widget.tripId,
                        ),
                      ),
                      child: Text(l.tryAgain),
                    ),
                  ],
                ),
              ),
            );
          }
          return _body(context, trip);
        },
      ),
    );
  }

  Widget _body(BuildContext context, Map<String, dynamic> trip) {
    final l = sgStrings(context);
    String text(String key) => trip[key]?.toString().trim() ?? '';
    final status = text('status');
    final amount = double.tryParse(
      (trip['total_charged'] ?? trip['final_fare'] ?? trip['estimated_fare'])
              ?.toString() ??
          '',
    );
    final fare = status == 'cancelled' || amount == null
        ? null
        : receiptMoney(amount, text('currency'));
    final driver = [
      text('driver_name'),
      text('vehicle_line'),
    ].where((s) => s.isNotEmpty).join(' \u00b7 ');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (text('public_ref').isNotEmpty)
          Text(text('public_ref'), style: SgText.caption),
        if (status == 'cancelled') Text(l.tripCancelled, style: SgText.title),
        if (fare != null) Text(fare, style: SgText.fare),
        if (status == 'completed')
          if (WaitingCharge.fromTrip(trip) case final w? when w.billed != null)
            Padding(
              key: const Key('trip_waiting_line'),
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Expanded(child: Text(l.waitingLine, style: SgText.body)),
                  Text(
                    w.amountWords ?? receiptMoney(w.billed!, text('currency')),
                    style: SgText.body,
                  ),
                ],
              ),
            ),
        const SizedBox(height: 16),
        Text(l.pickupLabel, style: SgText.eyebrow),
        Text(text('pickup_address'), style: SgText.body),
        const SizedBox(height: 12),
        Text(l.dropLabel, style: SgText.eyebrow),
        Text(text('destination_address'), style: SgText.body),
        const SizedBox(height: 16),
        if (driver.isNotEmpty) Text(driver, style: SgText.body),
        if (ridingNameOf(trip) case final name?)
          Text(l.ridingName(name), style: SgText.body),
        const SizedBox(height: 24),
        if (status == 'completed') ...[
          SgPrimaryButton(
            key: const Key('trip_receipt'),
            label: l.receiptTitle,
            onPressed: _receipt,
          ),
          const SizedBox(height: 12),
        ],
        // A chat needs a driver.
        if (driver.isNotEmpty)
          OutlinedButton(
            key: const Key('trip_chat'),
            onPressed: () => context.push('/chat/${widget.tripId}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(l.tripChatHistory),
            ),
          ),
      ],
    );
  }
}
