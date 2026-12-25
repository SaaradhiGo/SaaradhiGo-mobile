// Rider UI group A: the "Where to?" sheet, "Choose a ride", and the map seam.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/core/maps/maps_availability.dart';
import 'package:saaradhigo_rider/core/maps/placeholder_maps_provider.dart';
import 'package:saaradhigo_rider/core/maps/sg_map.dart';
import 'package:saaradhigo_rider/ui/choose_ride_sheet.dart';
import 'package:saaradhigo_rider/core/vehicle_classes.dart';
import 'package:saaradhigo_rider/services/models/trip_model.dart';
import 'package:saaradhigo_rider/ui/home_sheet.dart';
import 'package:saaradhigo_rider/ui/sg_widgets.dart';
import 'package:saaradhigo_rider/utils/recent_places.dart';

import 'support/rider_ui_fixtures.dart';

void main() {
  setUpAll(loadSgFonts);
  group('home sheet', () {
    testWidgets('asks Where to? over a plain destination field', (
      tester,
    ) async {
      setPhoneSurface(tester);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgApp(homeFrame(chips: const [], recents: const [])),
      );
      await tester.pump();
      expect(
        find.text('Where to?'),
        findsOneWidget,
      ); // the empty field's own hint
      // The design has no "Now" chip and no greeting.
      expect(find.text('Now'), findsNothing);
      expect(find.text('Good evening'), findsNothing);
      expect(greetingFor(DateTime(2026, 1, 1, 8)), 'Good morning');
      expect(greetingFor(DateTime(2026, 1, 1, 14)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 1, 1, 19)), 'Good evening');
    });

    testWidgets('no saved place means no chip; no recents means a calm line', (
      tester,
    ) async {
      setPhoneSurface(tester);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgApp(homeFrame(chips: const [], recents: const [])),
      );
      await tester.pump();
      expect(find.text('Home'), findsNothing);
      expect(find.text('Work'), findsNothing);
      expect(find.text('Places you ride to will appear here.'), findsOneWidget);
    });

    testWidgets(
      'saved chips and recents show what the app has, and are tappable',
      (tester) async {
        setPhoneSurface(tester);
        addTearDown(tester.view.reset);
        var tapped = '';
        await tester.pumpWidget(
          sgApp(
            homeFrame(
              chips: [
                SavedChipData(label: 'Home', onTap: () => tapped = 'home'),
              ],
              recents: [
                RecentPlaceData(
                  name: 'Inorbit Mall',
                  address: 'Madhapur, Hyderabad',
                  distance: '4.2 km',
                  onTap: () => tapped = 'inorbit',
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Work'), findsNothing);
        expect(find.text('Inorbit Mall'), findsOneWidget);
        expect(find.text('4.2 km'), findsOneWidget);
        expect(find.text('Places you ride to will appear here.'), findsNothing);
        await tester.tap(find.text('Inorbit Mall'));
        expect(tapped, 'inorbit');
        await tester.tap(find.text('Home'));
        expect(tapped, 'home');
      },
    );

    test('a full address splits into name and area', () {
      final p = splitPlace('Inorbit Mall, Madhapur, Hyderabad');
      expect(p.name, 'Inorbit Mall');
      expect(p.address, 'Madhapur, Hyderabad');
    });
  });

  group('choose a ride', () {
    RideOption opt(String type, double fare, {bool nearby = true}) =>
        RideOption.fromEstimate(type, {
          'estimated_fare': '$fare',
          'currency': 'INR',
          'drivers_nearby': nearby,
        })!;

    test('preselects the cheapest class with a driver nearby', () {
      expect(
        preselectVehicle([opt('bike', 40), opt('auto', 60), opt('mini', 90)]),
        'bike',
      );
      // Never a class showing "No drivers nearby", however cheap.
      expect(
        preselectVehicle([
          opt('bike', 40, nearby: false),
          opt('auto', 60),
          opt('mini', 90),
        ]),
        'auto',
      );
      expect(
        preselectVehicle([
          opt('bike', 40, nearby: false),
          opt('auto', 60, nearby: false),
          opt('mini', 90),
        ]),
        'mini',
      );
      expect(
        preselectVehicle([
          opt('bike', 40, nearby: false),
          opt('auto', 60, nearby: false),
        ]),
        isNull,
      );
      expect(preselectVehicle([]), isNull);
    });

    testWidgets('no class with drivers: none selected, button disabled', (
      tester,
    ) async {
      setPhoneSurface(tester);
      addTearDown(tester.view.reset);
      final options = [
        opt('bike', 40, nearby: false),
        opt('auto', 60, nearby: false),
      ];
      String? picked;
      await tester.pumpWidget(
        sgApp(
          ChooseRideSheet(
            options: options,
            selectedType: preselectVehicle(options),
            onSelect: (t) => picked = t,
            onConfirm: () {},
            paymentLabel: 'Cash',
          ),
        ),
      );
      expect(find.text('No drivers nearby right now'), findsOneWidget);
      final book = tester.widget<SgPrimaryButton>(
        find.byKey(const Key('choose_book')),
      );
      expect(book.onPressed, isNull);
      await tester.tap(find.byKey(const Key('ride_row_bike')));
      expect(picked, isNull, reason: 'a class with no driver is not bookable');
    });

    testWidgets('a stale selection with no drivers is never booked', (
      tester,
    ) async {
      setPhoneSurface(tester);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgApp(
          ChooseRideSheet(
            options: [opt('bike', 40, nearby: false), opt('auto', 60)],
            selectedType: 'bike',
            onSelect: (_) {},
            onConfirm: () {},
            paymentLabel: 'Cash',
          ),
        ),
      );
      final book = tester.widget<SgPrimaryButton>(
        find.byKey(const Key('choose_book')),
      );
      expect(book.onPressed, isNull);
      expect(find.text('Select a ride'), findsOneWidget);
    });

    test('options are cheapest first, whole rupees, with ETA and seats', () {
      final o = RideOption.fromEstimates(fourClasses());
      expect(o.map((e) => e.type), ['auto', 'hatchback', 'sedan', 'suv']);
      expect(o[2].name, 'Saaradhi Sedan');
      expect(o[2].fareText, '₹248');
      expect(o[2].meta, '4 seats · 5 min');
      expect(o[1].fareText, '₹196');
    });

    testWidgets('the button names the selection and follows it', (
      tester,
    ) async {
      setPhoneSurface(tester);
      addTearDown(tester.view.reset);
      final options = RideOption.fromEstimates(fourClasses());
      await tester.pumpWidget(sgApp(_Host(options: options)));
      await tester.pump();
      // The cheapest class with a driver nearby is preselected.
      expect(find.text('Book Auto · ₹142'), findsOneWidget);
      await tester.tap(find.byKey(const Key('ride_row_sedan')));
      await tester.pump();
      expect(find.text('Book Sedan · ₹248'), findsOneWidget);
      expect(find.text('Book Auto · ₹142'), findsNothing);
      // The design shows no distance summary.
      expect(find.text('12.4 km · 24 min'), findsNothing);
      expect(find.text('Cash'), findsOneWidget);
      // The payment label itself opens the methods (no Change link).
      expect(find.byKey(const Key('choose_payment')), findsOneWidget);
    });

    testWidgets('a higher price is explained calmly and never says surge', (
      tester,
    ) async {
      setPhoneSurface(tester);
      addTearDown(tester.view.reset);
      final options = RideOption.fromEstimates(fourClasses(higher: true));
      await tester.pumpWidget(sgApp(_Host(options: options)));
      await tester.pump();
      // The reason is on Sedan; Auto (cheapest) starts selected.
      await tester.tap(find.byKey(const Key('ride_row_sedan')));
      await tester.pump();
      expect(find.text('Higher demand right now'), findsOneWidget);
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => (t.data ?? '').toLowerCase());
      expect(texts.where((t) => t.contains('surge')), isEmpty);
    });
  });

  group('group A fixes', () {
    Trip trip(int id, String dest, [double? lat, double? lng]) => Trip(
      id: id,
      pickupAddress: 'A',
      destinationAddress: dest,
      status: 'completed',
      destinationLat: lat,
      destinationLng: lng,
    );

    test('the same place is listed once', () {
      final out = distinctRecentTrips([
        trip(1, 'Inorbit Mall', 17.4335, 78.3860),
        trip(2, 'Inorbit Mall, Madhapur, Hyderabad', 17.4336, 78.3861),
        trip(3, 'Charminar, Old City', 17.3616, 78.4747),
        // The same mall geocoded ~1 km away (another gate) is still one place.
        trip(4, 'Inorbit Mall, Madhapur', 17.4400, 78.3920),
      ]);
      expect(out.map((t) => t.id), [1, 3]);
    });

    test(
      'same name far apart is two places; no coordinates counts as the same',
      () {
        expect(
          distinctRecentTrips([
            trip(1, 'Home', 17.4, 78.4),
            trip(2, 'Home', 17.6, 78.6),
          ]).length,
          2,
        );
        expect(
          distinctRecentTrips([
            trip(1, 'Inorbit Mall'),
            trip(2, 'inorbit mall, x'),
          ]).length,
          1,
        );
      },
    );

    test('rows show class seats and only an API ETA; min, never mins', () {
      final o = RideOption.fromEstimates({
        'sedan': {'estimated_fare': '248', 'time_to_drop': 30},
        'bike': {'estimated_fare': '90', 'pickup_eta_min': 2},
      });
      expect(o.firstWhere((e) => e.type == 'sedan').meta, '4 seats');
      expect(o.firstWhere((e) => e.type == 'bike').meta, '1 seat · 2 min');
      expect(o.map((e) => e.meta).join(), isNot(contains('Drop in')));
      expect(minLabel('92 mins'), '92 min');
      expect(vehicleClassSeats('suv'), 6);
      expect(vehicleClassSeats('mini'), 4);
    });

    test('Mini and Sedan have different icons', () {
      expect(vehicleClassAsset('hatchback'), isNot(vehicleClassAsset('sedan')));
      final a = File('assets/vehicles/hatchback.svg').readAsStringSync();
      final b = File('assets/vehicles/sedan.svg').readAsStringSync();
      expect(a, isNot(b));
    });
  });

  group('map provider choice', () {
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MapsAvailability.channel, null);
      MapsAvailability.resetForTest();
    });

    Future<void> answer(WidgetTester tester, bool value) async {
      MapsAvailability.resetForTest();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MapsAvailability.channel,
        (call) async => call.method == 'hasKey' ? value : null,
      );
      await MapsAvailability.ensureResolved();
    }

    testWidgets('the placeholder is chosen when hasKey is false', (
      tester,
    ) async {
      await answer(tester, false);
      expect(
        mapsProviderFor(hasKey: MapsAvailability.hasKey.value),
        isA<PlaceholderMapsProvider>(),
      );
      expect(find.text('API KEY REQUIRED'), findsNothing);
    });

    testWidgets(
      'the placeholder is also the default before the platform answers',
      (tester) async {
        MapsAvailability.resetForTest();
        expect(
          mapsProviderFor(hasKey: MapsAvailability.hasKey.value),
          isA<PlaceholderMapsProvider>(),
        );
      },
    );

    testWidgets('Google is chosen only once hasKey answers true', (
      tester,
    ) async {
      await answer(tester, true);
      expect(MapsAvailability.hasKey.value, isTrue);
      expect(mapsProviderFor(hasKey: true), same(kMapsProvider));
    });
  });
}

class _Host extends StatefulWidget {
  const _Host({required this.options});
  final List<RideOption> options;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late String? _selected = preselectVehicle(widget.options);

  @override
  Widget build(BuildContext context) => chooseFrame(
    options: widget.options,
    selected: _selected,
    onSelect: (t) => setState(() => _selected = t),
  );
}
