// "Your rides": a cancelled ride shows "Cancelled" ("Canceled" in the US) and
// no fare, unless a cancellation fee was charged; then that fee, labelled.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/unpaid_trips_provider.dart';
import 'package:saaradhigo_rider/screens/home/history_screen.dart';
import 'package:saaradhigo_rider/services/models/trip_model.dart';

Trip _trip({
  String status = 'cancelled',
  String currency = 'INR',
  String? fee,
  String fare = '83.00',
}) => Trip.fromJson({
  'id': 5,
  'status': status,
  'currency': currency,
  'estimated_fare': fare,
  'cancellation_fee': fee,
  'vehicle_type': 'hatchback',
});

Widget _host(Trip t, {Locale locale = const Locale('en')}) =>
    Provider<UnpaidTripsProvider?>.value(
      value: null,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: HistoryRideCard(
            trip: t,
            rideService: null,
            accessToken: () async => 'tok',
          ),
        ),
      ),
    );

String _amount(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('history_amount'))).data!;

void main() {
  testWidgets('India cancelled, no fee: "Cancelled", no amount', (t) async {
    await t.pumpWidget(_host(_trip()));
    expect(_amount(t), 'Cancelled');
    expect(find.textContaining('83'), findsNothing);
  });

  testWidgets('a zero fee is no fee', (t) async {
    await t.pumpWidget(_host(_trip(fee: '0.00')));
    expect(_amount(t), 'Cancelled');
  });

  testWidgets('US cancelled, no fee: "Canceled", no amount', (t) async {
    await t.pumpWidget(
      _host(
        _trip(currency: 'USD', fare: '9.50'),
        locale: const Locale('en', 'US'),
      ),
    );
    expect(_amount(t), 'Canceled');
    expect(find.textContaining('9.50'), findsNothing);
  });

  testWidgets('with a fee: labelled fee, not the fare', (t) async {
    await t.pumpWidget(_host(_trip(fee: '50.00')));
    expect(_amount(t), contains('Cancellation fee'));
    expect(_amount(t), contains('50'));
    expect(find.textContaining('83'), findsNothing);
  });

  testWidgets('a completed trip still shows its fare', (t) async {
    await t.pumpWidget(_host(_trip(status: 'completed')));
    expect(_amount(t), contains('83'));
  });

  test('other languages have their own word', () {
    expect(
      lookupAppLocalizations(const Locale('es')).tripCancelled,
      'Cancelado',
    );
    expect(
      lookupAppLocalizations(const Locale('en', 'US')).tripCancelled,
      'Canceled',
    );
    expect(
      lookupAppLocalizations(const Locale('hi')).tripCancelled,
      isNot('Cancelled'),
    );
  });

  test('wire field parses', () {
    expect(_trip(fee: '50.00').chargedCancellationFee, 50.0);
    expect(_trip().chargedCancellationFee, isNull);
  });
}
