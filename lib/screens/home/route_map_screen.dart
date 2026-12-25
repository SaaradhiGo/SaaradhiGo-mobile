import 'dart:async';

import '../../core/guest_session.dart';
import '../../navigation/auth_gate.dart';

import 'package:flutter/material.dart';

import '../../ui/sg_layout.dart';

import 'package:latlong2/latlong.dart';

import '../../core/maps/sg_map.dart';

import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/map_provider.dart';
import '../components/coming_soon_overlay.dart';
import '../components/market_overlays.dart';
import '../../widgets/fare_breakdown.dart';
import '../../widgets/promo_entry_section.dart';
import '../../ui/appearance_settings.dart' show sgStrings;
import '../../core/market/booking_refusal.dart';
import '../../ui/payment_picker.dart';
import '../../ui/choose_ride_sheet.dart';
import '../../ui/trip_widgets.dart' show routeLine;
import '../../ui/sg_text.dart';
import '../../ui/sg_tokens.dart';
import '../../ui/sg_widgets.dart';
import '../../services/fare_service.dart' show outsideAreaName;
import '../../l10n/current_strings.dart';

class RouteMapScreen extends StatefulWidget {
  const RouteMapScreen({super.key});

  @override
  State<RouteMapScreen> createState() => _RouteMapScreenState();
}

class _RouteMapScreenState extends State<RouteMapScreen> {
  SgMapController? _mapController;
  MapProvider? _mapProvider;
  bool _isNavigated = false;
  bool _showTiles = false; // New flag to delay tile loading

  /// Validates if a LatLng coordinate is within reasonable bounds
  bool _isValidCoordinate(LatLng? coordinate) {
    if (coordinate == null) return false;
    // Explicitly check for NaN or infinite values which cause FlutterMap crashes
    if (coordinate.latitude.isNaN || coordinate.latitude.isInfinite) {
      return false;
    }
    if (coordinate.longitude.isNaN || coordinate.longitude.isInfinite) {
      return false;
    }

    // Check for valid latitude (-90 to 90) and longitude (-180 to 180)
    if (coordinate.latitude < -90 || coordinate.latitude > 90) return false;
    if (coordinate.longitude < -180 || coordinate.longitude > 180) return false;

    // Check for obviously invalid coordinates (0,0 might be valid but often indicates no location)
    if (coordinate.latitude == 0 && coordinate.longitude == 0) return false;
    return true;
  }

  /// A marker, or null for a coordinate that is not a real place.
  SgMarker? _buildSafeMarker({
    required String id,
    required LatLng? point,
    required SgMarkerIcon icon,
    Offset anchor = const Offset(0.5, 1.0),
    String? label,
  }) {
    if (point == null || !_isValidCoordinate(point)) return null;
    return SgMarker(
      id: id,
      point: point,
      icon: icon,
      anchor: anchor,
      label: label,
    );
  }

  /// The route, without any invalid coordinate, or null if too little is left.
  SgPolyline? _buildSafePolyline({
    required List<LatLng> points,
    required Color color,
    double strokeWidth = 4,
  }) {
    final validPoints = points.where(_isValidCoordinate).toList();
    if (validPoints.length < 2) return null;
    return SgPolyline(
      id: 'route',
      points: validPoints,
      color: color,
      width: strokeWidth,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mapProvider = Provider.of<MapProvider>(context, listen: false);
      _mapProvider?.addListener(_handleStateChange);

      // A guest sees routes and fares only: nearby drivers and payment
      // options need an account.
      if (_mapProvider?.pickupLocation != null &&
          !GuestSession.instance.isGuest) {
        _mapProvider?.fetchNearbyDrivers(_mapProvider!.pickupLocation!.latLng);
        // How the rider can pay here, before they choose a ride.
        _mapProvider?.loadPaymentOptions(_mapProvider!.pickupLocation!.latLng);
      }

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

    if (_mapProvider!.showComingSoonOverlay) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => const ComingSoonOverlay(),
          ).then((_) {
            _mapProvider?.dismissComingSoonOverlay();
            context.pop();
          });
        }
      });
      return;
    }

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

  /// The route revision the camera was last fitted to.
  int _fittedRevision = -1;

  void _fitBoundsIfNeeded(MapProvider mapProvider) {
    if (!mounted) return;
    _fittedRevision = mapProvider.routeRevision;

    try {
      LatLng? pickup;
      LatLng? dropoff;

      if (mapProvider.pickupLocation != null) {
        pickup =
            mapProvider.precisePickupLocation ??
            mapProvider.pickupLocation!.latLng;
        if (pickup.latitude.isNaN || pickup.longitude.isNaN) {
          pickup = null;
        }
      }
      if (mapProvider.dropLocation != null) {
        dropoff = mapProvider.dropLocation!.latLng;
        if (dropoff.latitude.isNaN || dropoff.longitude.isNaN) {
          dropoff = null;
        }
      }

      if (pickup == null || !_isValidCoordinate(pickup)) return;

      // Don't try to fit camera if we are showing the coming soon overlay (outside service area)
      if (mapProvider.showComingSoonOverlay) return;

      final validPolyline = mapProvider.polylineCoordinates
          .where((point) => _isValidCoordinate(point))
          .toList();

      final points =
          (dropoff != null &&
              _isValidCoordinate(dropoff) &&
              validPolyline.isNotEmpty)
          ? validPolyline
          : (dropoff != null && _isValidCoordinate(dropoff))
          ? [pickup, dropoff]
          : [pickup];
      // 17 Nov: the Google SDK pads every side by the largest inset. A 96dp top
      // inset on the short route strip left the route ~80dp and the pickup and
      // drop pins nearly touching, so the insets stay small (as fitPadding).
      _mapController?.fitPoints(
        points,
        padding: EdgeInsets.fromLTRB(
          24,
          MediaQuery.of(context).padding.top + 16,
          24,
          24,
        ),
      );

      // Delay tile rendering until the camera has fitted its target bounds
      if (!_showTiles && mounted) {
        setState(() {
          _showTiles = true;
        });
      }
    } catch (e) {
      debugPrint('Fit bounds error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SgColors.bg000,
      body: Consumer<MapProvider>(
        builder: (context, mapProvider, child) {
          final markers = <SgMarker>[];

          // Pickup Marker with safe coordinate validation
          if (mapProvider.pickupLocation != null) {
            final pickupPoint =
                mapProvider.precisePickupLocation ??
                mapProvider.pickupLocation!.latLng;

            final pickupMarker = _buildSafeMarker(
              id: 'pickup',
              point: pickupPoint,
              icon: sgPickupIcon,
              anchor: sgJourneyAnchor,
              label: sgStrings(context).pickupLabel,
            );

            if (pickupMarker != null) {
              markers.add(pickupMarker);
            } else {
              debugPrint('Invalid pickup coordinate: $pickupPoint');
            }
          }

          // Dropoff Marker with safe coordinate validation
          if (mapProvider.dropLocation != null) {
            final dropoffMarker = _buildSafeMarker(
              id: 'drop',
              point: mapProvider.dropLocation!.latLng,
              icon: sgDropIcon,
              anchor: sgJourneyAnchor,
              label: sgStrings(context).dropLabel,
            );

            if (dropoffMarker != null) {
              markers.add(dropoffMarker);
            } else {
              debugPrint(
                'Invalid dropoff coordinate: ${mapProvider.dropLocation!.latLng}',
              );
            }
          }

          // Nearby Driver Markers with safe coordinate validation
          var nearby = 0;
          for (var driver in mapProvider.nearbyDrivers) {
            final lat = driver['latitude'] ?? driver['lat'];
            final lng = driver['longitude'] ?? driver['lng'];
            if (lat != null && lng != null) {
              try {
                final point = LatLng(lat.toDouble(), lng.toDouble());
                final driverMarker = _buildSafeMarker(
                  id: 'nearby-${nearby++}',
                  point: point,
                  icon: SgIconMarker(
                    Icons.directions_car,
                    SgColors.goldText,
                    size: 24,
                  ),
                  anchor: const Offset(0.5, 0.5),
                );

                if (driverMarker != null) {
                  markers.add(driverMarker);
                } else {
                  debugPrint('Invalid driver coordinate: lat=$lat, lng=$lng');
                }
              } catch (e) {
                debugPrint('Error creating driver marker: $e');
              }
            }
          }

          final polylines = <SgPolyline>[];
          // Use safe polyline creation with coordinate validation
          final safePolyline = _buildSafePolyline(
            points: mapProvider.polylineCoordinates,
            color: SgColors.route,
            strokeWidth: SgColors.routeWidth,
          );
          if (safePolyline != null) {
            polylines.add(safePolyline);
          } else if (mapProvider.polylineCoordinates.isNotEmpty) {
            debugPrint('Polyline coordinates invalid or insufficient');
          }

          final LatLng? tempCenter =
              _isValidCoordinate(mapProvider.dropLocation?.latLng)
              ? mapProvider.dropLocation?.latLng
              : _isValidCoordinate(mapProvider.pickupLocation?.latLng)
              ? mapProvider.pickupLocation?.latLng
              : null;

          final initialCenter = tempCenter ?? const LatLng(17.385044, 78.4867);
          final initialZoom = (tempCenter != null) ? 14.0 : 2.0;

          final bool hasTripDetails =
              mapProvider.distance != null && mapProvider.duration != null;

          if (mapProvider.isLoadingRoute) {
            return Scaffold(
              backgroundColor: SgColors.bg000,
              body: Center(
                child: CircularProgressIndicator(color: SgColors.gold500),
              ),
            );
          }

          // Every drop change (closer or farther) replaces the route; the line
          // is redrawn by the rebuild and the camera refitted to it here. It
          // used to be fitted once, when the map was first created.
          if (_mapController != null &&
              _fittedRevision != mapProvider.routeRevision) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _fitBoundsIfNeeded(mapProvider),
            );
          }

          return PopScope(
            canPop: true,
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop) return;
              if (hasTripDetails) {
                final shouldPop = await _showCancelConfirmation(context);
                if (!shouldPop && context.mounted) {
                  // User cancelled, prevent navigation
                  return;
                }
              }
              // Allow navigation to proceed
              if (context.mounted) {
                context.pop();
              }
            },
            child: _splitOrColumn(
              context,
              strip: (tablet) => SizedBox(
                // A short route strip; the fares are the screen.
                height: tablet
                    ? null
                    : MediaQuery.of(context).size.height * 0.32,
                child: Stack(
                  children: [
                    // Ensure FlutterMap has explicit constraints to prevent "render box with no size" errors
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          // Provide fallback if constraints are zero (shouldn't happen but defensive)
                          if (constraints.maxWidth <= 0 ||
                              constraints.maxHeight <= 0) {
                            return Container(
                              color: SgColors.bg000,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: SgColors.gold500,
                                ),
                              ),
                            );
                          }

                          try {
                            return SgMap(
                              initialCenter: initialCenter,
                              initialZoom: initialZoom,
                              markers: markers,
                              polylines: polylines,
                              // 17 Nov: the SDK pads every side by the largest inset, so a
                              // 96dp top inset left the short strip ~27dp for the route and
                              // the pins nearly touched. Keep the insets small.
                              fitPadding: EdgeInsets.fromLTRB(
                                24,
                                MediaQuery.of(context).padding.top + 16,
                                24,
                                24,
                              ),
                              onMapCreated: (c) {
                                _mapController = c;
                                _fitBoundsIfNeeded(mapProvider);
                              },
                            );
                          } catch (e, stackTrace) {
                            debugPrint('FlutterMap rendering error: $e');
                            debugPrint('Stack trace: $stackTrace');
                            // Fallback UI when map fails to render
                            return Container(
                              color: SgColors.bg000,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      color: SgColors.goldText,
                                      size: 64,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      sgStrings(context).mapUnavailable,
                                      style: TextStyle(
                                        color: SgColors.ink,
                                        fontSize: SgText.sizeTitle,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      sgStrings(context).checkConnection,
                                      style: TextStyle(
                                        color: SgColors.inkMuted,
                                        fontSize: SgText.sizeSmall,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    ElevatedButton(
                                      onPressed: () {
                                        // Try to reload the map
                                        if (mounted) {
                                          setState(() {});
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: SgColors.gold500,
                                        foregroundColor: SgColors.onGold,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 12,
                                        ),
                                      ),
                                      child: Text(sgStrings(context).retry),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + SgSpace.s2,
                      left: SgSpace.s4,
                      child: SgMapButton(
                        icon: SgIcons.back,
                        label: sgStrings(context).back,
                        onTap: () async {
                          if (hasTripDetails) {
                            final shouldPop = await _showCancelConfirmation(
                              context,
                            );
                            if (shouldPop && context.mounted) context.pop();
                          } else {
                            context.pop();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              sheet: _buildSheet(mapProvider),
            ),
          );
        },
      ),
    );
  }

  /// Phone: the route strip over the fares. Tablet: the map on the left and
  /// the fares as a 440 panel on the right.
  Widget _splitOrColumn(
    BuildContext context, {
    required Widget Function(bool tablet) strip,
    required Widget sheet,
  }) {
    if (sgIsTablet(context)) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: strip(true)),
          SizedBox(
            width: kSgTabletPanel,
            child: SafeArea(left: false, child: sheet),
          ),
        ],
      );
    }
    return Column(
      children: [
        strip(false),
        Expanded(child: sheet),
      ],
    );
  }

  Widget _buildSheet(MapProvider provider) {
    if (provider.isLoadingFares) {
      return SgSheetSurface(
        child: Padding(
          padding: EdgeInsets.all(SgSpace.s5),
          child: Center(
            child: CircularProgressIndicator(color: SgColors.gold500),
          ),
        ),
      );
    }
    final options = RideOption.fromEstimates(provider.fareEstimates);
    final outside = provider.outsideArea;
    if (options.isEmpty && outside != null) {
      final area = outsideAreaName(outside);
      return SgSheetSurface(
        child: Column(
          key: const Key('outside_service_area'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              area == null
                  ? sgStrings(context).placeOutsideServiceArea
                  : sgStrings(context).placeOutsideServiceAreaNamed(area),
              style: SgText.title,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: SgSpace.s2),
            Text(
              sgStrings(context).chooseAnotherDrop,
              style: SgText.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    if (options.isEmpty) {
      return SgSheetSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(sgStrings(context).faresUnavailable, style: SgText.title),
            SizedBox(height: SgSpace.s2),
            Text(
              sgStrings(context).checkConnectionRetry,
              style: SgText.caption,
            ),
            SizedBox(height: SgSpace.s4),
            SgPrimaryButton(
              label: sgStrings(context).retry,
              onPressed: () {
                if (provider.pickupLocation != null &&
                    provider.dropLocation != null) {
                  provider.fetchFareEstimates();
                }
              },
            ),
          ],
        ),
      );
    }

    final types = [for (final o in options) o.type];
    final chosen = provider.selectedVehicleType;
    final bookable = {
      for (final o in options)
        if (o.driversNearby) o.type,
    };
    // Keep the rider's choice while it can be booked; otherwise the cheapest
    // class with a driver nearby, or none ("No drivers nearby right now").
    if (chosen == null || !bookable.contains(chosen)) {
      final pick = preselectVehicle(options);
      if (pick != chosen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) provider.selectVehicleType(pick);
        });
      }
    }
    final payment = provider.selectedPaymentMethod;
    final distance = marketOf(context).displayDistance(provider.distance);
    return ChooseRideSheet(
      options: options,
      selectedType: types.contains(chosen) ? chosen : null,
      onSelect: provider.selectVehicleType,
      summary: (distance == null && provider.duration == null)
          ? null
          : '${distance ?? '--'} · ${minLabel(provider.duration ?? '--')}',
      route: routeLine(
        provider.pickupAddress ?? provider.pickupLocation?.name,
        provider.destinationAddress,
      ),
      paymentLabel: bookingPaymentLabel(sgStrings(context), payment),
      onChangePayment: () => showPaymentPicker(context, provider),
      onPriceDetails: () =>
          showFareBreakdownSheet(context, provider.fareEstimates[chosen]),
      onConfirm: () async {
        // A guest books by signing in or creating an account first, then
        // comes back to this same trip (pickup, drop and ride kept) to
        // confirm it.
        if (GuestSession.instance.isGuest) {
          final ok = await requireAccount(context, reason: SignInReason.book);
          final pickup = provider.pickupLocation?.latLng;
          if (ok && pickup != null) {
            unawaited(provider.loadPaymentOptions(pickup));
          }
          return;
        }
        // The city has not launched: fares stay on screen, booking says so
        // and offers to tell the rider when we do.
        final launching = provider.launchingMessage;
        if (launching != null) {
          BookingRefusalState.instance.reportLaunching(
            launching,
            pickup:
                provider.precisePickupLocation ??
                provider.pickupLocation?.latLng,
          );
          return;
        }
        context.push('/precise-pickup');
      },
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The breakdown link moved to the fare ticket ("See how ₹X is
          // worked out"). Here, clipped at the bottom of the scrolling list,
          // it showed as a stray gold dash above the payment row.
          // Hidden unless app-config says a promo is available (promos_available).
          PromoEntrySection(
            market: marketOf(context),
            fareData: provider.fareEstimates[chosen],
            vehicleType: chosen,
            pickupLat:
                (provider.precisePickupLocation ??
                        provider.pickupLocation?.latLng)
                    ?.latitude,
            pickupLong:
                (provider.precisePickupLocation ??
                        provider.pickupLocation?.latLng)
                    ?.longitude,
          ),
        ],
      ),
    );
  }

  Future<bool> _showCancelConfirmation(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: SgColors.bg200,
            title: Text(
              sgStringsNow().ltCancelTripQ,
              style: TextStyle(
                fontSize: SgText.sizeTitle,
                color: SgColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: Text(
              sgStrings(context).cancelGoBack,
              style: TextStyle(color: SgColors.inkMuted),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  sgStringsNow().ltKeepGoing,
                  style: TextStyle(color: SgColors.goldText),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  sgStrings(context).cancel,
                  style: TextStyle(color: SgColors.danger),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }
}
