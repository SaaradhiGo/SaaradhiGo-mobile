import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../ui/cancel_confirm.dart';
import '../../ui/sg_text.dart';
import '../../ui/sg_layout.dart';
import 'package:latlong2/latlong.dart';
import '../../core/maps/sg_map.dart';
import '../../core/pricing/quote_lock.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/map_provider.dart';
import '../../services/fare_service.dart' show outsideAreaName;
import '../../core/vehicle_classes.dart';
import '../../ui/appearance_settings.dart' show sgStrings;
import '../../ui/booking_widgets.dart';
import '../../ui/choose_ride_sheet.dart';
import '../../widgets/fare_breakdown.dart';
import '../../ui/sg_tokens.dart';
import '../../ui/sg_widgets.dart';
import '../../ui/trip_widgets.dart';
import '../../core/market/market_config_store.dart';
import '../../core/passenger.dart';
import '../../ui/whos_riding_sheet.dart';
import '../../ui/sg_banner.dart';

/// The points the ticket's map is fitted to. The pickup pin is fixed at the
/// centre of the map, so the drop's mirror image through the pickup is added:
/// fitting those keeps the pickup centred and the drop in view.
@visibleForTesting
List<LatLng> ticketFitPoints(LatLng pickup, LatLng drop) => [
  pickup,
  drop,
  LatLng(
    2 * pickup.latitude - drop.latitude,
    2 * pickup.longitude - drop.longitude,
  ),
];

/// The inset the ticket's map is fitted with. The map is only the strip above
/// the ticket, which is short on a small phone or with a long US footnote; a
/// fixed inset of the status bar + 56 on every side (the SDK takes one inset)
/// left no room there and the map came out blank. The inset now grows with
/// the strip, never past a fifth of its height.
@visibleForTesting
EdgeInsets ticketFitPadding(Size map, double topInset) {
  final vertical = math.max(8.0, math.min(topInset + 56, map.height * 0.2));
  final horizontal = math.max(8.0, math.min(40.0, map.width * 0.1));
  return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
}

class PrecisePickupScreen extends StatefulWidget {
  const PrecisePickupScreen({super.key});

  @override
  State<PrecisePickupScreen> createState() => _PrecisePickupScreenState();
}

class _PrecisePickupScreenState extends State<PrecisePickupScreen> {
  /// The point under the pin: wherever the rider has dragged the map to.
  LatLng? _pin;
  bool _asking = false;
  MapProvider? _mapProvider;
  bool _isNavigated = false;

  /// Where the pin is now, once the map has stopped after a drag.
  String? _address;
  int _lookup = 0;

  /// The rider has moved the pin. From then on the ticket's fare is the one
  /// quoted for the pin, re-quoted each time the map stops.
  bool _dragged = false;
  SgMapController? _map;
  Size _mapSize = Size.zero;
  double _fittedHeight = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mapProvider = context.read<MapProvider>();
      _mapProvider?.addListener(_handleStateChange);

      _movePin(_mapProvider?.pickupLocation?.latLng);

      _handleStateChange(); // Initial check
    });
  }

  @override
  void dispose() {
    _mapProvider?.removeListener(_handleStateChange);
    super.dispose();
  }

  void _handleStateChange() {
    if (!mounted || _isNavigated || _mapProvider == null) return;

    final status = _mapProvider?.rideRequestResponse?['status'];

    if (status == 'start' || status == 'accept' || status == 'active') {
      _isNavigated = true;
      String target = (status == 'start') ? '/tracking' : '/driver-found';

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && context.mounted) {
          context.pushReplacement(target);
        }
      });
    }
  }

  void _movePin(LatLng? center) {
    if (center == null) return;
    setState(() => _pin = center);
  }

  Future<void> _book(MapProvider mapProvider) async {
    final pin = _pin;
    if (pin == null || _asking) return;
    _asking = true;
    try {
      // Somewhere other than where the rider is: who is the ride for? Not
      // asked again once the rider has chosen on the ticket.
      if (!mapProvider.ridingChosen) {
        // A phone that never answers must not stop the booking.
        final me = await mapProvider.riderPosition().timeout(
          const Duration(seconds: 6),
          onTimeout: () => null,
        );
        if (!mounted) return;
        if (pickupIsAway(pin, me)) {
          final answer = await _askWhosRiding();
          if (answer == null || !mounted) return;
          mapProvider.chooseRider(answer.passenger);
        } else {
          mapProvider.passenger = null;
        }
      }
      // USA: the locked fare is held on the card before anything is booked.
      final problem = await mapProvider.holdCardIfNeeded();
      if (!mounted) return;
      if (problem == null) {
        unawaited(context.push('/searching-driver'));
      } else if (problem.isNotEmpty) {
        showSgBanner(context, problem);
      }
    } finally {
      _asking = false;
    }
  }

  Future<RidingAnswer?> _askWhosRiding() {
    final auth = Provider.of<AuthProvider?>(context, listen: false);
    final own = auth?.phoneNumber;
    return showWhosRidingSheet(
      context,
      countryCode: MarketConfigStore.instance.current.countryCode,
      ownPhone: own == null ? null : '${auth?.countryCode ?? ''}$own',
    );
  }

  /// "Riding: Me" on the ticket: choose before booking.
  Future<void> _chooseRider(MapProvider mapProvider) async {
    if (_asking) return;
    _asking = true;
    try {
      final answer = await _askWhosRiding();
      if (answer != null && mounted) mapProvider.chooseRider(answer.passenger);
    } finally {
      _asking = false;
    }
  }

  /// Zooms out once so the pickup and the drop are both on the map.
  void _fitToDrop(SgMapController c, MapProvider mapProvider) {
    _map = c;
    final pickup = mapProvider.pickupLocation?.latLng;
    final drop = mapProvider.dropLocation?.latLng;
    if (pickup == null || drop == null || _mapSize.isEmpty) return;
    _fittedHeight = _mapSize.height;
    c.fitPoints(
      ticketFitPoints(pickup, drop),
      padding: ticketFitPadding(_mapSize, MediaQuery.of(context).padding.top),
    );
  }

  /// The strip changes height when the ticket below it grows (a notice, the
  /// fare arriving): fit again, unless the rider has moved the pin.
  void _noteMapSize(Size size, MapProvider mapProvider) {
    _mapSize = size;
    final c = _map;
    if (c == null || _dragged || (size.height - _fittedHeight).abs() < 24) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_dragged) _fitToDrop(c, mapProvider);
    });
  }

  /// The new spot's address, if the geocoder answers; else the old one stays.
  ///
  /// A moved pin is re-quoted at once, before the rider can book: the quote
  /// the booking carries is for exactly this pickup, so the ticket always
  /// shows the fare that will be booked.
  Future<void> _onIdle() async {
    final at = _pin;
    final provider = _mapProvider;
    if (at == null || provider == null) return;
    if (_dragged) provider.setPrecisePickupLocation(at, address: _address);
    final ticket = ++_lookup;
    final found = await provider.addressFor(at);
    if (mounted && ticket == _lookup && found != null) {
      setState(() => _address = found);
      // Same spot, so no new quote: only the booking's address text.
      if (_dragged) provider.setPrecisePickupLocation(at, address: found);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SgColors.bg000,
      body: Consumer<MapProvider>(
        builder: (context, mapProvider, child) => ListenableBuilder(
          listenable: QuoteLockState.instance,
          builder: (context, _) => _body(context, mapProvider),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, MapProvider mapProvider) {
    final options = RideOption.fromEstimates(mapProvider.fareEstimates);
    RideOption? chosen;
    for (final o in options) {
      if (o.type == mapProvider.selectedVehicleType) chosen = o;
    }
    final l = sgStrings(context);
    final address =
        _address ??
        mapProvider.pickupAddress ??
        mapProvider.pickupLocation?.name ??
        l.pickupLabel;
    final type = mapProvider.selectedVehicleType;
    final estimate = type == null ? null : mapProvider.fareEstimates[type];
    final requoting =
        mapProvider.isLoadingRoute ||
        mapProvider.isLoadingFares ||
        (_dragged && _pin != mapProvider.precisePickupLocation);
    final refresh = QuoteLockState.instance.pending;
    final String? notice;
    if (requoting) {
      notice = l.fareUpdating;
    } else if (refresh != null &&
        chosen != null &&
        (refresh.vehicleType == null || refresh.vehicleType == type)) {
      notice = refresh.reason == QuoteChangeReason.moved
          ? l.fareUpdatedPickupChanged(chosen.fareText)
          : l.fareUpdatedTimePassed(chosen.fareText);
    } else if (options.isEmpty && mapProvider.pickupLocation != null) {
      // No fare to show: say why, never a blank ticket (round 21).
      final outside = mapProvider.outsideArea;
      final area = outsideAreaName(outside);
      notice = outside == null
          ? l.faresUnavailable
          : area == null
          ? l.pickupOutsideArea
          : '${l.pickupOutsideArea} ($area)';
    } else {
      notice = null;
    }
    final mapStack = LayoutBuilder(
      builder: (context, box) {
        _noteMapSize(box.biggest, mapProvider);
        return Stack(
          children: [
            Positioned.fill(
              child: SgMap(
                initialCenter:
                    mapProvider.pickupLocation?.latLng ??
                    const LatLng(17.385044, 78.4867),
                initialZoom: 17,
                fitPadding: ticketFitPadding(
                  box.biggest,
                  MediaQuery.of(context).padding.top,
                ),
                onMapCreated: (c) => _fitToDrop(c, mapProvider),
                markers: [
                  if (mapProvider.dropLocation != null)
                    SgMarker(
                      id: 'drop',
                      point: mapProvider.dropLocation!.latLng,
                      icon: sgDropIcon,
                      anchor: sgJourneyAnchor,
                      label: l.dropLabel,
                    ),
                ],
                onCameraMove: (camera) {
                  if (!camera.byGesture) return;
                  _dragged = true;
                  _movePin(camera.center);
                },
                onCameraIdle: _onIdle,
                polylines: [
                  SgPolyline(
                    id: 'route',
                    points: mapProvider.polylineCoordinates,
                    width: SgColors.routeWidth,
                    color: SgColors.route.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
            // The pin never moves; the map slides under it.
            Align(
              alignment: Alignment.center,
              child: Transform.translate(
                offset: const Offset(0, -44),
                child: const FixedPickupPin(),
              ),
            ),
            // The pickup point's name, over the pin.
            Align(
              alignment: Alignment.center,
              child: Transform.translate(
                offset: const Offset(0, -112),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: MapChip(address.split(',').first.trim()),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + SgSpace.s2,
              left: SgSpace.s4,
              child: SgMapButton(
                icon: SgIcons.back,
                label: l.back,
                onTap: () => context.pop(),
              ),
            ),
          ],
        );
      },
    );
    final sheet = FareTicketSheet(
      buttonLabel: l.confirmAndBook,
      notice: notice,
      // USA: Stripe's sheet saves the card next (18 Dec, owner).
      footnote: switch ([
        ?cancellationDueLine(estimate, l),
        if (mapProvider.needsCardHold)
          '${l.cardSetupNotCharged} ${l.savedCardMayBeCharged}',
      ]) {
        [] => null,
        final lines => lines.join('\n'),
      },
      ticket: FareTicket(
        eyebrow: l.fareTicket,
        vehicleType: mapProvider.selectedVehicleType,
        className: vehicleClassName(mapProvider.selectedVehicleType),
        fareText: chosen?.fareText ?? '',
        lockText: l.fareLocked,
        pickupLabel: l.pickupLabel,
        pickup: address,
        dropLabel: l.dropLabel,
        drop: mapProvider.destinationAddress,
        editLabel: l.edit,
        ridingLabel: l.ridingName(mapProvider.passenger?.name ?? l.ridingMe),
        onRiding: () => _chooseRider(mapProvider),
        // The pin is already draggable: Edit says so.
        onEditPickup: () => showSgBanner(context, l.dragToMove),
        breakdownLabel: (chosen == null || estimate == null)
            ? null
            : l.seeHowWorkedOut(chosen.fareText),
        onBreakdown: estimate == null
            ? null
            : () => showFareBreakdownSheet(context, estimate),
      ),
      // Only the fare on the ticket can be booked: nothing while
      // it is being re-quoted, or when there is no fare to show.
      onConfirm: (_pin == null || requoting || chosen == null)
          ? null
          : () => _book(mapProvider),
    );
    // Tablet: the map on the left, the ticket as a 440 panel on the right.
    if (sgIsTablet(context)) {
      return SgMapSplit(map: mapStack, sheet: sheet);
    }
    // Phone: the ticket under the map; it scrolls rather than overflow
    // (landscape, a large text size), and the map keeps at least a strip.
    return LayoutBuilder(
      builder: (context, box) => Column(
        children: [
          Expanded(child: mapStack),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: box.maxHeight * 0.8),
            child: SingleChildScrollView(child: sheet),
          ),
        ],
      ),
    );
  }
}
