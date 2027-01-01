/// The notification permission is asked once, on home, after sign-in: never
/// at launch, on the sign-in screen, or while verifying the code.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/market/market_config_store.dart';
import 'package:saaradhigo_rider/core/market/sign_in_country.dart';
import 'package:saaradhigo_rider/core/notifications/notification_permission.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/providers/history_provider.dart';
import 'package:saaradhigo_rider/providers/remote_config_provider.dart';
import 'package:saaradhigo_rider/providers/wallet_provider.dart';
import 'package:saaradhigo_rider/screens/auth/login_screen.dart';
import 'package:saaradhigo_rider/screens/auth/otp_verification_screen.dart';
import 'package:saaradhigo_rider/screens/home/home_screen.dart';
import 'package:saaradhigo_rider/screens/splash/splash_screen.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/screen_test_harness.dart';
import 'support/auth_fakes.dart';

class _Api with NoSignUpApi implements AuthApiClient {
  @override
  Future<Map<String, dynamic>?> requestOtp(String phone, String role) async => {
    'status': 'success',
    'data': {},
  };

  @override
  Future<Map<String, dynamic>?> verifyOtpAndLogin(
    String phoneNumber,
    String otp,
    String? deviceToken, {
    String? intent,
  }) async => null;

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late int asked;
  late int registered;
  late int refreshed;

  setUp(() {
    stubStartupPluginChannels();
    SharedPreferences.setMockInitialValues({});
    asked = 0;
    registered = 0;
    refreshed = 0;
    NotificationPermissionPrompt.onReturn = () async => refreshed++;
    NotificationPermissionPrompt.requester = () async {
      asked++;
      return true;
    };
    NotificationPermissionPrompt.onGranted = () async => registered++;
  });

  Future<void> pumpApp(WidgetTester tester, Widget screen) async {
    final api = _Api();
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => screen),
        GoRoute(path: '/login', builder: (_, _) => const Text('LOGIN')),
        GoRoute(path: '/otp', builder: (_, _) => const Text('OTP')),
        GoRoute(path: '/home', builder: (_, _) => const Text('HOME')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      wrapWithRiderProviders(
        auth: AuthProvider(apiService: api),
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider<MarketConfigStore>.value(
              value: MarketConfigStore.instance,
            ),
            ChangeNotifierProvider(create: (_) => HistoryProvider()),
            ChangeNotifierProvider(create: (_) => WalletProvider()),
            ChangeNotifierProvider(create: (_) => RemoteConfigProvider()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
  }

  testWidgets('splash, sign-in and code verification never ask; home asks '
      'exactly once, also after a second visit', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    // Launch.
    await pumpApp(tester, const SplashScreen());
    await tester.pump(const Duration(seconds: 2));
    expect(asked, 0, reason: 'splash');

    // Sign-in: enter a number and continue.
    await pumpApp(
      tester,
      LoginScreen(countryResolver: () async => SignInCountry.india),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9876543210');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(asked, 0, reason: 'sign-in');

    // Code verification.
    await pumpApp(
      tester,
      const OtpVerificationScreen(phoneNumber: '+919876543210'),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('otp_field')), '123456');
    await tester.tap(find.byKey(const Key('otp_verify')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(asked, 0, reason: 'code verification');

    // Home, after authentication: one request, then the token is registered.
    await pumpApp(tester, const HomeScreen());
    await tester.pump(const Duration(seconds: 1));
    expect(asked, 1, reason: 'home');
    expect(registered, 1, reason: 'token registered after the grant');

    await pumpApp(tester, const HomeScreen());
    await tester.pump(const Duration(seconds: 1));
    expect(asked, 1, reason: 'home again');
    expect(refreshed, 1, reason: 'the token is registered again on return');
  });

  testWidgets('a denied prompt registers no token and is not repeated', (
    tester,
  ) async {
    NotificationPermissionPrompt.requester = () async {
      asked++;
      return false;
    };
    expect(await NotificationPermissionPrompt.askOnce(), isTrue);
    expect(await NotificationPermissionPrompt.askOnce(), isFalse);
    expect(asked, 1);
    expect(registered, 0);
  });

  test('a failing request is swallowed and still counts as asked', () async {
    NotificationPermissionPrompt.requester = () async => throw StateError('x');
    expect(await NotificationPermissionPrompt.askOnce(), isTrue);
    expect(await NotificationPermissionPrompt.askOnce(), isFalse);
  });
}
