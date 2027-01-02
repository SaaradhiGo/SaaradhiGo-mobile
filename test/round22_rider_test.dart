/// Round 22: the ride list with a cancellation fee at phone widths, and the
/// rating and tip words in Spanish.
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/unpaid_trips_provider.dart';
import 'package:saaradhigo_rider/screens/home/history_screen.dart';
import 'package:saaradhigo_rider/services/models/trip_model.dart';
import 'package:saaradhigo_rider/ui/ride_rating_panel.dart';
import 'package:saaradhigo_rider/widgets/card_paid_panel.dart';

Widget _host(Widget child, String lang) => Provider<UnpaidTripsProvider?>.value(
  value: null,
  child: MaterialApp(
    locale: Locale(lang),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  final trip = Trip.fromJson({
    'id': 5,
    'status': 'cancelled',
    'currency': 'USD',
    'estimated_fare': '28.98',
    'cancellation_fee': '4.75',
    'vehicle_type': 'standard',
  });

  for (final width in [360.0, 411.0]) {
    for (final lang in ['en', 'es']) {
      testWidgets('ride list with a fee fits at $width ($lang)', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = Size(width, 900);
        addTearDown(t.view.reset);
        await t.pumpWidget(
          _host(
            Padding(
              padding: const EdgeInsets.all(20),
              child: HistoryRideCard(
                trip: trip,
                rideService: null,
                accessToken: () async => 'tok',
              ),
            ),
            lang,
          ),
        );
        await t.pump();
        expect(t.takeException(), isNull);
        // The class name keeps one line; the fee sentence sits under it.
        final name = find.text('Standard');
        expect(t.getSize(name).height, lessThan(40));
        expect(
          t.getTopLeft(find.byKey(const Key('history_amount'))).dy,
          greaterThan(t.getBottomLeft(name).dy),
        );
      });
    }
  }

  testWidgets('rating and tip words are Spanish', (t) async {
    await t.pumpWidget(
      _host(
        Column(
          children: [
            RideRatingPanel(
              tripId: '1',
              driverName: 'Daniel Cruz',
              onDone: (_) {},
            ),
            CardPaidPanel(
              tripId: '1',
              amountText: r'$28.98',
              driverFirst: 'Daniel',
              tipPresets: const [10, 15],
              onTipped: () {},
              onDone: () {},
            ),
          ],
        ),
        'es',
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('How was your ride'), findsNothing);
    expect(find.textContaining('Add a tip'), findsNothing);
    expect(find.text('¿Qué tal tu viaje con Daniel?'), findsOneWidget);
    expect(find.textContaining('dejar propina a Daniel'), findsOneWidget);
    expect(lookupAppLocalizations(const Locale('es')).mapClose, 'Cerrar');
  });
}
