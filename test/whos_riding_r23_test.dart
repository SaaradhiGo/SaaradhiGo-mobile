// QA round 23, rider: "Riding: Me" on the fare ticket, and recent contacts.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/passenger.dart';
import 'package:saaradhigo_rider/core/recent_passengers.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/screens/home/precise_pickup_screen.dart';
import 'package:saaradhigo_rider/services/models/location_model.dart';
import 'package:saaradhigo_rider/ui/whos_riding_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/rider_ui_fixtures.dart';

class _Map extends MapProvider {
  _Map(this.me) {
    riderPosition = () async => me;
  }
  final LatLng? me;

  @override
  PlaceDetails? get pickupLocation => PlaceDetails(
    placeId: 'p',
    name: 'Hitech City Metro',
    formattedAddress: '',
    latitude: 17.4435,
    longitude: 78.3772,
  );

  @override
  Map<String, Map<String, dynamic>> get fareEstimates => {
    'sedan': {'estimated_fare': '248.00', 'currency': 'INR'},
  };

  @override
  String? get selectedVehicleType => 'sedan';

  @override
  Future<String?> addressFor(LatLng point) async => null;
}

const _near = LatLng(17.4435, 78.3772);
const _far = LatLng(17.5000, 78.3772);

Future<void> _ticket(WidgetTester tester, _Map map) async {
  setPhoneSurface(tester);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const PrecisePickupScreen()),
      GoRoute(
        path: '/searching-driver',
        builder: (_, _) => const Scaffold(body: Text('searching')),
      ),
    ],
  );
  await tester.pumpWidget(
    ChangeNotifierProvider<MapProvider>.value(
      value: map,
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String name, String phone) async {
  await tester.enterText(find.byKey(const Key('passenger_name')), name);
  await tester.enterText(find.byKey(const Key('passenger_phone')), phone);
  await _tap(tester, 'riding_continue');
}

Future<void> _openSheet(
  WidgetTester tester, {
  String country = 'IN',
  String? own,
  void Function(RidingAnswer?)? done,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => done?.call(
              await showWhosRidingSheet(
                context,
                countryCode: country,
                ownPhone: own,
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
}

Passenger _p(int i) => Passenger(name: 'P$i', phone: '+91987654000$i');

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('the ticket shows Me, then the chosen name, kept on booking '
      'at a near pickup', (tester) async {
    final map = _Map(_near);
    await _ticket(tester, map);
    expect(find.text('Riding: Me'), findsOneWidget);
    await _tap(tester, 'riding_chip');
    await _tap(tester, 'riding_other');
    await _enter(tester, 'Asha', '9876543210');
    expect(find.text('Riding: Asha'), findsOneWidget);
    await _tap(tester, 'confirm_and_book');
    expect(find.text('searching'), findsOneWidget);
    expect(map.passenger?.phone, '+919876543210');
  });

  testWidgets('an away pickup with no choice still asks', (tester) async {
    final map = _Map(_far);
    await _ticket(tester, map);
    await _tap(tester, 'confirm_and_book');
    expect(find.byKey(const Key('riding_me')), findsOneWidget);
  });

  testWidgets('an away pickup with Me chosen on the ticket does not ask', (
    tester,
  ) async {
    final map = _Map(_far);
    await _ticket(tester, map);
    await _tap(tester, 'riding_chip');
    await _tap(tester, 'riding_me');
    await _tap(tester, 'confirm_and_book');
    expect(find.text('searching'), findsOneWidget);
    expect(map.passenger, isNull);
  });

  test('a new booking starts at Me, unchosen', () {
    final map = MapProvider()..chooseRider(_p(1));
    map.resetBooking();
    expect(map.passenger, isNull);
    expect(map.ridingChosen, isFalse);
  });

  testWidgets('9 digits and the rider own number are refused', (tester) async {
    RidingAnswer? answer;
    await _openSheet(tester, own: '+919876500000', done: (a) => answer = a);
    await _tap(tester, 'riding_other');
    await _enter(tester, 'Asha', '987654321');
    expect(find.text('Enter a 10-digit mobile number.'), findsOneWidget);
    await _enter(tester, 'Asha', '98765 00000');
    expect(find.text('That is your own number. Choose Me.'), findsOneWidget);
    expect(answer, isNull);
    expect(await RecentPassengers.load('IN'), isEmpty);
  });

  testWidgets('a US ten-digit number is accepted and saved for US only', (
    tester,
  ) async {
    RidingAnswer? answer;
    await _openSheet(tester, country: 'US', done: (a) => answer = a);
    await _tap(tester, 'riding_other');
    await _enter(tester, 'Sam', '4155550123');
    expect(answer?.passenger?.phone, '+14155550123');
    expect((await RecentPassengers.load('US')).single.name, 'Sam');
    expect(await RecentPassengers.load('IN'), isEmpty);
  });

  test(
    'recent contacts: newest first, de-duplicated, five, removable',
    () async {
      for (var i = 1; i <= 6; i++) {
        await RecentPassengers.save('IN', _p(i));
      }
      await RecentPassengers.save('IN', _p(3));
      Future<List<String>> names() async => [
        for (final p in await RecentPassengers.load('IN')) p.name,
      ];
      expect(await names(), ['P3', 'P6', 'P5', 'P4', 'P2']);
      await RecentPassengers.remove('IN', _p(6).phone);
      expect(await names(), ['P3', 'P5', 'P4', 'P2']);
      await RecentPassengers.clear();
      expect(await names(), isEmpty);
    },
  );

  testWidgets('a recent contact is masked, one tap, and removable', (
    tester,
  ) async {
    await RecentPassengers.save('IN', _p(1));
    await RecentPassengers.save('IN', _p(2));
    RidingAnswer? answer;
    await _openSheet(tester, done: (a) => answer = a);
    expect(
      find.text('P2 \u00b7 \u2022\u2022\u2022\u2022 0002'),
      findsOneWidget,
    );
    expect(find.textContaining('98765'), findsNothing);
    await _tap(tester, 'recent_passenger_remove_0');
    expect(find.textContaining('P2'), findsNothing);
    await _tap(tester, 'recent_passenger_0');
    expect(answer?.passenger?.name, 'P1');
  });
}
