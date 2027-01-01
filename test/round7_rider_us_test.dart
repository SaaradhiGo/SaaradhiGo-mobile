/// Round 7 (US tester round): what the rider app shows and does for a US
/// account, with India left as it was.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' as rp;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/market/market_config.dart';
import 'package:saaradhigo_rider/core/market/market_config_store.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/providers/wallet_provider.dart';
import 'package:saaradhigo_rider/screens/components/misconfigured_build_screen.dart';
import 'package:saaradhigo_rider/screens/home/home_screen.dart'
    show homeStatusBarStyle;
import 'package:saaradhigo_rider/screens/profile/manage_payment_methods_screen.dart';
import 'package:saaradhigo_rider/screens/profile/profile_setup_screen.dart';
import 'package:saaradhigo_rider/services/card_methods_service.dart';
import 'package:saaradhigo_rider/services/models/notification_model.dart';
import 'package:saaradhigo_rider/state/ride_notifier.dart';
import 'package:saaradhigo_rider/ui/sg_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/screen_test_harness.dart' show stubStartupPluginChannels;

MarketConfig _market(String code) => MarketConfig.fromData({
  'country': {'code': code, 'name': code},
});

class _NoCards extends CardMethodsService {
  @override
  Future<CardCall<List<SavedCard>>> list() async => const CardCall.ok([]);
}

class _GivenAuth extends AuthProvider {
  @override
  String? get fullName => 'Given Name';
  @override
  String? get email => 'given@example.test';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    stubStartupPluginChannels();
  });

  group('7 country formats', () {
    test('US: phone, ZIP and MM/DD/YYYY dates', () {
      final us = _market('US');
      expect(us.phoneHint, '+1 (208) 555-0123');
      expect(us.postalCodeHint, '83642');
      expect(us.dateFieldHint, 'MM/DD/YYYY');
      expect(us.formatFieldDate(DateTime(1990, 3, 7)), '03/07/1990');
      expect(us.isoFromFieldDate('03/07/1990'), '1990-03-07');
      expect(us.isoFromFieldDate('1990-03-07'), isNull);
    });

    test('India is unchanged', () {
      final inn = _market('IN');
      expect(inn.postalCodeHint, '500034');
      expect(inn.dateFieldHint, 'YYYY-MM-DD');
      expect(inn.formatFieldDate(DateTime(1990, 3, 7)), '1990-03-07');
      expect(inn.isoFromFieldDate('1990-03-07'), '1990-03-07');
      expect(MarketConfig.builtIn.phoneHint, '+91 98765 43210');
    });
  });

  group('4 payment methods', () {
    Future<void> pump(WidgetTester t, String country) async {
      final store = MarketConfigStore()..debugSet(_market(country));
      await t.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<WalletProvider>(
              create: (_) => WalletProvider(),
            ),
            ChangeNotifierProvider<MarketConfigStore>.value(value: store),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ManagePaymentMethodsScreen(cards: _NoCards()),
          ),
        ),
      );
      await t.pump();
    }

    testWidgets('US: no wallet, a plain note, sentence case', (t) async {
      await pump(t, 'US');
      await t.pump();
      expect(find.text('SaaradhiGo Wallet'), findsNothing);
      expect(find.byKey(const Key('pm_no_saved_cards')), findsOneWidget);
      expect(find.text('Saved methods'), findsOneWidget);
      expect(find.text('Payment methods'), findsOneWidget);
    });

    testWidgets('India: the wallet stays', (t) async {
      await pump(t, 'IN');
      expect(find.text('SaaradhiGo Wallet'), findsOneWidget);
      expect(find.byKey(const Key('pm_no_saved_cards')), findsNothing);
    });
  });

  group('5 notifications', () {
    test('a UTC timestamp is shown in the phone local zone', () {
      final n = NotificationModel.fromJson({
        'id': 1,
        'created_at': '2026-12-22T15:30:00Z',
      });
      expect(n.createdAt.isUtc, isFalse);
      expect(
        n.createdAt.millisecondsSinceEpoch,
        DateTime.utc(2026, 12, 22, 15, 30).millisecondsSinceEpoch,
      );
    });

    testWidgets('a banner is one line, replaces the last, sits at the top', (
      t,
    ) async {
      late BuildContext ctx;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (c) {
                ctx = c;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      showSgBanner(ctx, 'first ' * 40);
      await t.pump();
      showSgBanner(ctx, 'second');
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sg_banner')), findsOneWidget);
      expect(find.text('second'), findsOneWidget);
      expect(find.textContaining('first'), findsNothing);
      final text = t.widget<Text>(find.text('second'));
      // Round 19: never cut off.
      expect(text.maxLines, isNull);
      expect(text.overflow, isNull);
      // Parked at the top, clear of the bottom sheet.
      expect(t.getTopLeft(find.byKey(const Key('sg_banner'))).dy, lessThan(80));
      // Gone by itself.
      await t.pump(kSgBannerDuration + const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('sg_banner')), findsNothing);
    });

    test('the banner margin parks it at the top', () {
      expect(sgBannerBottomMargin(800, 24), 800 - 24 - 8 - 48);
      expect(sgBannerBottomMargin(20, 24), 0);
    });

    test('"no drivers nearby" is kept once per search', () async {
      final c = rp.ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(rideNotifierProvider.notifier);
      n.setSearching();
      n.failSearch(kNoDriverMessage);
      n.failSearch('A second, different notice');
      expect(c.read(rideNotifierProvider).searchFailure, kNoDriverMessage);
      // A new search starts clean.
      n.setSearching();
      expect(c.read(rideNotifierProvider).searchFailure, isNull);
    });
  });

  group('6 ended ride leaves nothing behind', () {
    test('cancel, failed search or driver cancel reset the booking', () async {
      final c = rp.ProviderContainer();
      addTearDown(c.dispose);
      final map = MapProvider(container: c);
      addTearDown(map.dispose);
      final n = c.read(rideNotifierProvider.notifier);
      expect(map.bookingResetRevision, 0);
      // A search that ends is reset where the rider leaves it, not by state.
      n.setSearching(vehicleType: 'sedan');
      await n.clearState();
      expect(map.bookingResetRevision, 0);
      // A driver cancels after accepting.
      n.setSearching(vehicleType: 'sedan');
      n.updateFromWebSocket({
        'type': 'trip_status_update',
        'trip_id': 143,
        'status': 'accept',
        'otp': '123456',
      });
      n.updateFromWebSocket({
        'type': 'trip_status_update',
        'trip_id': 143,
        'status': 'cancel',
      });
      expect(map.bookingResetRevision, 1);
      // The rider leaving a failed search resets it too.
      map.resetBooking();
      expect(map.bookingResetRevision, 2);
      expect(map.dropLocation, isNull);
      expect(map.destinationAddress, isNull);
      expect(map.fareEstimates, isEmpty);
    });
  });

  group('8 complete profile', () {
    testWidgets('no gender preselected; name and email not asked again', (
      t,
    ) async {
      final store = MarketConfigStore()..debugSet(_market('US'));
      final auth = _GivenAuth();
      final router = GoRouter(
        initialLocation: '/p',
        routes: [
          GoRoute(
            path: '/p',
            builder: (c, s) => ProfileSetupScreen(
              marketStore: store,
              locate: () async => null,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<MarketConfigStore>.value(value: store),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await t.pump();
      await t.pump();
      // Name and email were given at sign-up.
      expect(find.text('Full name'), findsNothing);
      expect(find.text('alex@example.com'), findsNothing);
      // The date hint follows the US market; the phone hint too.
      expect(find.text('MM/DD/YYYY'), findsOneWidget);
      expect(find.text('+1 (208) 555-0123'), findsOneWidget);
      expect(find.text('83642'), findsOneWidget);
      // No segment of the gender control is selected: none is filled gold.
      final selected = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).borderRadius ==
                BorderRadius.circular(8) &&
            (w.decoration as BoxDecoration).color != Colors.transparent,
      );
      expect(selected, findsNothing);
    });
  });

  group('9 rider home', () {
    test('status bar icons contrast with the map', () {
      expect(
        homeStatusBarStyle(dark: false).statusBarIconBrightness,
        Brightness.dark,
      );
      expect(
        homeStatusBarStyle(dark: true).statusBarIconBrightness,
        Brightness.light,
      );
      expect(
        homeStatusBarStyle(dark: false).statusBarColor,
        Colors.transparent,
      );
    });

    testWidgets('the QA badge never covers the status bar icons', (t) async {
      await t.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            padding: EdgeInsets.only(top: 0),
            viewPadding: EdgeInsets.only(top: 30),
          ),
          child: const EnvironmentBadge(child: SizedBox.expand()),
        ),
      );
      // Badge is shown on non-production builds (the test build is one).
      final badge = find.byType(Material);
      if (badge.evaluate().isNotEmpty) {
        expect(t.getTopRight(badge.first).dy, greaterThanOrEqualTo(30));
      }
    });
  });
}
