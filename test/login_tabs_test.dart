/// The rider login screen's Mobile | Email tabs.
///
/// Two properties matter more than the layout:
///
///   1. **Mobile stays the default.** It is what a pilot rider has, it needs
///      no password, and it is the only route that can create an account. A
///      change that quietly made Email the landing tab would strand every
///      rider who has never set a password.
///   2. **The refusal is generic.** The server answers every credential
///      failure with one message by design; the screen must not add a more
///      specific one of its own on top.
library;

import 'package:flutter/material.dart';
import 'package:saaradhigo_rider/core/market/sign_in_country.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/market/market_config.dart';
import 'package:saaradhigo_rider/core/market/market_config_store.dart';
import 'package:saaradhigo_rider/navigation/auth_gate.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/screens/auth/login_screen.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/auth_fakes.dart';

class _FakeAuthApiClient with NoSignUpApi implements AuthApiClient {
  String? emailLoginEmail;
  String? emailLoginPassword;
  String? emailLoginMfaCode;
  Map<String, dynamic>? emailLoginResponse;
  String? passwordResetEmail;
  bool passwordResetResult = true;
  String? requestedOtpPhone;

  @override
  Future<Map<String, dynamic>?> emailLogin({
    required String email,
    required String password,
    String? mfaCode,
  }) async {
    emailLoginEmail = email;
    emailLoginPassword = password;
    emailLoginMfaCode = mfaCode;
    return emailLoginResponse;
  }

  @override
  Future<bool> requestPasswordReset(String email) async {
    passwordResetEmail = email;
    return passwordResetResult;
  }

  @override
  Future<Map<String, dynamic>?> requestOtp(
    String phoneNumber,
    String role,
  ) async {
    requestedOtpPhone = phoneNumber;
    return {'status': 'success', 'data': {}};
  }

  @override
  Future<Map<String, dynamic>?> verifyOtpAndLogin(
    String phoneNumber,
    String otp,
    String? deviceToken, {
    String? intent,
  }) async => null;

  @override
  Future<bool> registerPushToken(String token) async {
    registeredPushTokens.add(token);
    return true;
  }

  /// Tokens the app asked the server to store after an FCM rotation.
  final List<String> registeredPushTokens = <String>[];

  @override
  Future<Map<String, dynamic>?> updateProfile({
    String? profilePicPath,
    String? fullName,
    String? email,
    String? gender,
    String? dob,
    String? emergencyContact,
    String? houseNo,
    String? street,
    String? city,
    String? zipCode,
    String? homeCity,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> getProfile() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late _FakeAuthApiClient api;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    // No language saved on this device: a first launch.
    await SgAppearance.instance.restore();
    api = _FakeAuthApiClient();
  });

  Future<void> pump(WidgetTester tester, {bool withMarket = false}) async {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1200, 3000);
    view.devicePixelRatio = 1.0;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
    });

    // A real GoRouter, because a successful sign-in calls context.go('/home')
    // and `GoRouter.of` throws without one -- which reads as a login failure
    // rather than as a missing test harness.
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              LoginScreen(countryResolver: () async => SignInCountry.india),
        ),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
        GoRoute(
          path: '/otp',
          builder: (_, _) => const Scaffold(body: Text('OTP')),
        ),
      ],
    );
    addTearDown(router.dispose);

    final app = ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(apiService: api),
      child: MaterialApp.router(routerConfig: router),
    );
    await tester.pumpWidget(
      // The app provides the market store above everything (main.dart).
      withMarket
          ? ChangeNotifierProvider<MarketConfigStore>.value(
              value: MarketConfigStore.instance,
              child: app,
            )
          : app,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Mobile is the default tab and the phone field is shown', (
    tester,
  ) async {
    await pump(tester);

    // One switch: to email. Mobile is already chosen.
    expect(find.byKey(const Key('login_tab_mobile')), findsNothing);
    expect(find.byKey(const Key('login_tab_email')), findsOneWidget);
    // The email form is not built until the tab is chosen.
    expect(find.byKey(const Key('login_email_field')), findsNothing);
    expect(find.text('Enter your mobile number'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets(
    'Send code with a phone number asks for an OTP (market store present)',
    (tester) async {
      // With the market store provided, as in the app, "Continue" threw a
      // Provider assertion in debug builds (marketOf listened inside an event
      // handler), so a QA build could not sign in by phone at all.
      await pump(tester, withMarket: true);

      await tester.enterText(find.byType(TextField).first, '9876543210');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(api.requestedOtpPhone, '+919876543210');
    },
  );

  testWidgets('choosing Email shows the email and password fields', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('login_tab_email')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_email_field')), findsOneWidget);
    expect(find.byKey(const Key('login_password_field')), findsOneWidget);
    expect(find.byKey(const Key('login_forgot_password')), findsOneWidget);
    expect(find.text('Your email'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    // And the phone field is gone, so there is no ambiguity about which
    // credential the button will use.
    expect(find.text('PHONE NUMBER'), findsNothing);
  });

  testWidgets('the password is obscured until the eye is tapped', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('login_tab_email')));
    await tester.pumpAndSettle();

    TextField field() => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('login_password_field')),
        matching: find.byType(TextField),
      ),
    );

    expect(field().obscureText, isTrue);

    await tester.tap(find.byKey(const Key('login_password_visibility')));
    await tester.pumpAndSettle();

    expect(field().obscureText, isFalse);
  });

  testWidgets('signing in sends the email and password to the API', (
    tester,
  ) async {
    api.emailLoginResponse = {
      'status': 'success',
      'data': {'token': 't', 'refresh_token': 'r', 'user': {}},
    };
    await pump(tester);
    await tester.tap(find.byKey(const Key('login_tab_email')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      '  Rider@Example.test ',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Cadence-Harbour-74',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pump();

    // Trimmed before sending. The server lower-cases too, but sending
    // leading whitespace would make a mistyped address fail for a reason the
    // rider cannot see.
    expect(api.emailLoginEmail, 'Rider@Example.test');
    expect(api.emailLoginPassword, 'Cadence-Harbour-74');
    // No MFA code for a rider: the field is not even shown.
    expect(api.emailLoginMfaCode, isNull);
  });

  testWidgets('an operator is asked for a second factor only after the '
      'password is accepted', (tester) async {
    api.emailLoginResponse = {
      '_error': {'code': 'AUTH_MFA_REQUIRED', 'message': 'Enter the code.'},
    };
    await pump(tester);
    await tester.tap(find.byKey(const Key('login_tab_email')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_mfa_field')), findsNothing);

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'ops@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Cadence-Harbour-74',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_mfa_field')), findsOneWidget);
  });

  testWidgets('a driver account refused by the server says why', (
    tester,
  ) async {
    api.emailLoginResponse = {
      '_error': {
        'code': 'AUTH_EMAIL_UNVERIFIED',
        'message': 'Confirm your email address before signing in.',
      },
    };
    await pump(tester);
    await tester.tap(find.byKey(const Key('login_tab_email')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'driver@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'whatever',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Confirm your email address'), findsOneWidget);
    expect(find.byKey(const Key('login_error')), findsOneWidget);
    expect(find.text('HOME'), findsNothing);
  });

  testWidgets('a credential failure shows one generic message', (tester) async {
    api.emailLoginResponse = {
      '_error': {
        'code': 'AUTH_INVALID_CREDENTIALS',
        'message': 'Invalid email or password.',
      },
    };
    await pump(tester);
    await tester.tap(find.byKey(const Key('login_tab_email')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'nobody@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'whatever',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
    // Round 22: it stays on the screen (a banner could go unseen).
    expect(
      find.descendant(
        of: find.byType(LoginScreen),
        matching: find.text('Invalid email or password.'),
      ),
      findsOneWidget,
    );
    // The screen must not help an attacker by saying which part was wrong.
    expect(find.textContaining('No account'), findsNothing);
    expect(find.textContaining('not found'), findsNothing);
  });

  testWidgets('forgot password with no address asks for one', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('login_tab_email')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_forgot_password')));
    await tester.pump();

    expect(
      find.textContaining('Enter your email address first'),
      findsOneWidget,
    );
    // Nothing was sent, so this cannot be used to probe addresses by
    // leaving the field blank.
    expect(api.passwordResetEmail, isNull);
  });

  testWidgets('forgot password says the same thing whatever the server found', (
    tester,
  ) async {
    // Its own test rather than a second tap in the one above: SnackBars
    // queue, so the second message is not on screen until the first has
    // timed out, and asserting on it immediately fails for the wrong reason.
    await pump(tester);
    await tester.tap(find.byKey(const Key('login_tab_email')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'rider@example.test',
    );
    await tester.tap(find.byKey(const Key('login_forgot_password')));
    await tester.pump();

    expect(api.passwordResetEmail, 'rider@example.test');
    expect(
      find.textContaining('If that address belongs to an account'),
      findsOneWidget,
    );
  });

  testWidgets('switching back to Mobile restores the OTP flow', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('login_tab_email')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login_tab_mobile')));
    await tester.pumpAndSettle();

    expect(find.text('Enter your mobile number'), findsOneWidget);
    expect(find.byKey(const Key('login_email_field')), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('no language chips on sign-in; the globe opens the sheet and a '
      'tap switches and keeps the language', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('lang_tile_te')), findsNothing);
    await tester.tap(find.byKey(const Key('login_language_button')));
    await tester.pumpAndSettle();
    for (final code in ['te', 'hi', 'en']) {
      expect(find.byKey(Key('choice_$code')), findsOneWidget);
    }
    // Order: Telugu, Hindi, English.
    expect(
      tester.getTopLeft(find.byKey(const Key('choice_te'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('choice_hi'))).dy),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('choice_hi'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('choice_en'))).dy),
    );
    expect(find.text('తెలుగు'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
    await tester.tap(find.byKey(const Key('choice_te')));
    await tester.pumpAndSettle();
    expect(SgAppearance.instance.language, 'te');
    expect(SgAppearance.instance.hasSavedLanguage, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(SgAppearance.localeKey), 'te');
    await SgAppearance.instance.setLanguage('en');
  });

  testWidgets('picking a language does not bring the keyboard back', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    expect(FocusManager.instance.primaryFocus?.hasFocus, isTrue);
    await tester.tap(find.byKey(const Key('login_language_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('choice_hi')));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    await SgAppearance.instance.setLanguage('en');
  });

  testWidgets('picking a country does not bring the keyboard back', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    await tester.tap(find.byKey(const Key('login_country_prefix')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login_country_us')));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('layout order: field, Continue directly under it, the consent '
      'line, the email link, then the terms at the bottom', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('login_country_prefix')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login_country_us')));
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byType(TextField).first);
    final button = tester.getRect(find.byKey(const Key('login_submit')));
    final consent = tester.getRect(find.byKey(const Key('login_sms_consent')));
    final email = tester.getRect(find.byKey(const Key('login_tab_email')));
    final terms = tester.getRect(
      find.text(
        'By continuing you agree to the Terms of Service and Privacy Policy.',
      ),
    );
    expect(button.top - field.bottom, lessThan(40));
    expect(consent.top, greaterThanOrEqualTo(button.bottom));
    expect(email.top, greaterThanOrEqualTo(consent.bottom));
    expect(terms.top, greaterThanOrEqualTo(email.bottom));
  });

  testWidgets('a saved language is kept on a later launch', (tester) async {
    SharedPreferences.setMockInitialValues({SgAppearance.localeKey: 'hi'});
    await SgAppearance.instance.restore();
    await pump(tester);
    expect(SgAppearance.instance.language, 'hi');
    SharedPreferences.setMockInitialValues({});
    await SgAppearance.instance.restore();
  });

  group('language default from the phone', () {
    Future<String> restored(Map<String, Object> saved, String? system) async {
      SharedPreferences.setMockInitialValues(saved);
      await SgAppearance.instance.restore(null, system);
      return SgAppearance.instance.language;
    }

    tearDown(() async {
      SharedPreferences.setMockInitialValues({});
      await SgAppearance.instance.restore();
    });

    test('te, hi and en on the phone are used', () async {
      expect(await restored({}, 'te'), 'te');
      expect(await restored({}, 'hi'), 'hi');
      expect(await restored({}, 'en'), 'en');
    });

    test('any other phone language is English', () async {
      expect(await restored({}, 'fr'), 'en');
      expect(await restored({}, 'ta'), 'en');
      expect(await restored({}, null), 'en');
    });

    test('a saved choice wins over the phone', () async {
      expect(await restored({SgAppearance.localeKey: 'en'}, 'te'), 'en');
      expect(await restored({SgAppearance.localeKey: 'hi'}, 'fr'), 'hi');
    });

    test('the default is not a saved choice', () async {
      await restored({}, 'te');
      expect(SgAppearance.instance.hasSavedLanguage, isFalse);
    });
  });

  testWidgets('sign-in opened from inside the app keeps the current market '
      'and language, whatever the SIM says', (tester) async {
    const us = MarketConfig(
      countryCode: 'US',
      countryName: 'United States',
      callingCode: '1',
      currency: CurrencyConfig(code: 'USD', symbol: r'$'),
      distanceUnit: 'mi',
      emergency: EmergencyConfig(number: '911', label: 'Emergency services'),
      nationalNumberLengths: [10],
      cities: [],
    );
    final store = MarketConfigStore.instance;
    final before = store.current;
    store.debugSet(us);
    addTearDown(() => store.debugSet(before));
    SgAppearance.instance.setMarket('US');
    await SgAppearance.instance.setLanguage('es');
    addTearDown(() => SgAppearance.instance.setMarket('IN'));

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => LoginScreen(
            returnReason: SignInReason.book,
            // The SIM says India: must not win over the rider's market.
            countryResolver: () async => SignInCountry.india,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<MarketConfigStore>.value(
        value: store,
        child: ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(apiService: api),
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('+1'), findsWidgets);
    expect(find.text('+91'), findsNothing);
    expect(store.current.countryCode, 'US');
    expect(SgAppearance.instance.language, 'es');
  });
}
