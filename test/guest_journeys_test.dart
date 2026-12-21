// Rider journeys J1, J2, J3 and J5 (owner, 20 Dec), walked end to end through
// the real sign-in, code, name, home and choose-a-ride screens.
//
// Every request goes through the app's own AppHttpClient (as main() installs
// it) over a fake server. While the rider is a guest, any request that carries
// a token or is not a public endpoint fails the test, and so does anything the
// guest guard had to refuse.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:saaradhigo_rider/core/guest_session.dart';
import 'package:saaradhigo_rider/core/market/app_http_client.dart';
import 'package:saaradhigo_rider/core/market/sign_in_country.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/navigation/auth_gate.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/screens/auth/login_screen.dart';
import 'package:saaradhigo_rider/screens/auth/otp_verification_screen.dart';
import 'package:saaradhigo_rider/screens/auth/sign_up_details_screen.dart';
import 'package:saaradhigo_rider/screens/home/home_screen.dart';
import 'package:saaradhigo_rider/screens/home/route_map_screen.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:saaradhigo_rider/services/session_events.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:saaradhigo_rider/ui/sg_widgets.dart';

import 'support/screen_test_harness.dart';

const _known = '+919000000001';
const _unknown = '+919000000002';
const _driver = '+919000000003';

Map<String, dynamic> _session(String name, {bool? created}) => {
  'status': 'success',
  'data': {
    'token': 'access-1',
    'refresh_token': 'refresh-1',
    'user': {'full_name': name, 'is_updated': name.isNotEmpty},
    'created': ?created,
  },
};

/// The auth server, faked: a known number signs in, an unknown one gets
/// AUTH_ACCOUNT_NOT_FOUND with a proof (and nothing is created).
class _FakeAuth implements AuthApiClient {
  final calls = <String>[];

  @override
  Future<Map<String, dynamic>?> requestOtp(String phone, String role) async {
    calls.add('otp:$phone');
    return {'status': 'success'};
  }

  @override
  Future<Map<String, dynamic>?> verifyOtpAndLogin(
    String phone,
    String otp,
    String? deviceToken, {
    String? intent,
  }) async {
    calls.add('login:$phone:$intent');
    if (phone == _known) return _session('Ravi', created: false);
    if (phone == _driver) {
      return {
        '_error': {'code': 'AUTH_ROLE_MISMATCH'},
        'data': null,
      };
    }
    return {
      '_error': {'code': 'AUTH_ACCOUNT_NOT_FOUND'},
      'data': {'phone_proof': 'proof-1', 'expires_in': 600},
    };
  }

  @override
  Future<Map<String, dynamic>?> loginWithProof({
    required String phoneNumber,
    required String phoneProof,
    required String intent,
    String? deviceToken,
  }) async {
    calls.add('proof:$intent:$phoneProof');
    if (phoneNumber == _known) return _session('Ravi', created: false);
    return _session('', created: true);
  }

  @override
  Future<Map<String, dynamic>?> saveSignUpDetails({
    required String fullName,
    String? email,
  }) async {
    calls.add('name:$fullName');
    return {'status': 'success', '_status': 200};
  }

  @override
  Future<Map<String, dynamic>?> requestEmailVerification(String email) async {
    calls.add('verify:$email');
    if (email == 'taken@example.com') {
      return {
        'status': 'error',
        'error': {
          'code': 'AUTH_EMAIL_IN_USE',
          'details': {'field': 'email'},
        },
        '_status': 409,
      };
    }
    return {
      'status': 'success',
      'data': {'sent': true},
      '_status': 200,
    };
  }

  @override
  Future<Map<String, dynamic>?> setFirstPassword(String newPassword) async {
    calls.add('password');
    return {'status': 'success', '_status': 200};
  }

  @override
  Future<Map<String, dynamic>?> updateProfile({
    String? profilePicPath,
    required String fullName,
    required String email,
    required String gender,
    required String dob,
    required String emergencyContact,
    required String houseNo,
    required String street,
    required String city,
    required String zipCode,
    String? homeCity,
  }) async {
    calls.add('name:$fullName');
    return {
      'status': 'success',
      'data': {
        'user': {'full_name': fullName, 'is_updated': true},
      },
    };
  }

  @override
  Future<Map<String, dynamic>?> emailLogin({
    required String email,
    required String password,
    String? mfaCode,
  }) async {
    calls.add('email-login');
    return _session('Asha Rao');
  }

  @override
  Future<bool> requestPasswordReset(String email) async => true;

  @override
  Future<bool> registerPushToken(String token) async => true;

  @override
  Future<Map<String, dynamic>?> getProfile() async => null;

  @override
  Future<void> clearSession() async {}
}

/// The public endpoints a guest uses, answered like the real server.
http.Response _public(http.Request r) {
  final p = r.url.path;
  http.Response ok(Object body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
  if (p.endsWith('/ride/maps/geocode')) {
    return ok({
      'status': 'success',
      'data': {
        'status': 'OK',
        'predictions': [
          {
            'place_id': 'p-charminar',
            'description': 'Charminar, Hyderabad',
            'structured_formatting': {
              'main_text': 'Charminar',
              'secondary_text': 'Hyderabad',
            },
          },
        ],
      },
    });
  }
  if (p.endsWith('/ride/maps/place-details')) {
    return ok({
      'status': 'success',
      'data': {
        'status': 'OK',
        'result': {
          'place_id': 'p-charminar',
          'name': 'Charminar',
          'formatted_address': 'Charminar, Hyderabad',
          'geometry': {
            'location': {'lat': 17.3616, 'lng': 78.4747},
          },
        },
      },
    });
  }
  if (p.endsWith('/ride/maps/directions')) {
    return ok({
      'status': 'success',
      'data': {
        'status': 'OK',
        'routes': [
          {
            'legs': [
              {
                'distance': {'value': 12000, 'text': '12 km'},
                'duration': {'value': 1800, 'text': '30 mins'},
              },
            ],
            'overview_polyline': {'points': '_p~iF~ps|U_ulLnnqC'},
          },
        ],
      },
    });
  }
  if (p.contains('/pricing/vehicle-types/')) {
    return ok({
      'status': 'success',
      'data': {
        'vehicle_types': [
          {'type': 'auto'},
          {'type': 'sedan'},
        ],
      },
    });
  }
  if (p.endsWith('/ride/estimate-fare/')) {
    final type = (jsonDecode(r.body) as Map)['vehicle_type'];
    return ok({
      'status': 'success',
      'data': {
        'estimated_fare': type == 'auto' ? '150.00' : '320.00',
        'currency': 'INR',
        'drivers_nearby': true,
        'quote_id': 'q-$type',
      },
    });
  }
  return http.Response('{}', 404);
}

class _World {
  final auth = _FakeAuth();

  /// Requests made while a guest that were not public (or carried a token).
  final guestViolations = <String>[];
  final guestRequests = <String>[];

  late final GoRouter router;

  http.Client client() => AppHttpClient(
    MockClient((r) async {
      if (GuestSession.instance.isGuest) {
        final authed = (r.headers['Authorization'] ?? '').isNotEmpty;
        guestRequests.add(r.url.path);
        if (authed || !GuestSession.isPublic(r.url)) {
          guestViolations.add('${r.method} ${r.url.path}');
        }
      }
      return _public(r);
    }),
  );
}

/// Pumps frames, letting real I/O finish between them: the token store's
/// platform reads complete outside the fake clock.
Future<void> _settle(WidgetTester tester, [int frames = 20]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }
}

/// Pumps the app over [_World]'s fake server and runs [body] inside it.
Future<void> _run(
  WidgetTester tester,
  Future<void> Function(_World w) body, {
  String initial = '/login',
  bool guest = false,
}) async {
  final w = _World();
  await http.runWithClient(() async {
    await _pumpApp(tester, w, initial: initial, guest: guest);
    await body(w);
  }, w.client);
}

Future<void> _pumpApp(
  WidgetTester tester,
  _World w, {
  required String initial,
  required bool guest,
}) async {
  usePhoneSurface(tester);
  // A phone to MediaQuery as well, so choose-a-ride lays out as on a phone.
  tester.view.physicalSize = const Size(412, 915);
  addTearDown(tester.view.resetPhysicalSize);
  SharedPreferences.setMockInitialValues({});
  GuestSession.instance.reset();
  if (guest) GuestSession.instance.enter();
  AppIdentity.debugSetVersion('1.0.0');
  await SgAppearance.instance.restore(null, 'en', 'IN');
  final auth = AuthProvider(apiService: w.auth);
  await auth.initializationFuture;
  final map = MapProvider();
  Widget stub(String text) => Scaffold(body: Center(child: Text(text)));
  w.router = GoRouter(
    initialLocation: initial,
    redirect: (_, state) => guestRedirect(state.uri),
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, state) => LoginScreen(
          countryResolver: () async => SignInCountry.india,
          returnReason: SignInReason.values
              .where((r) => r.name == state.uri.queryParameters['return'])
              .firstOrNull,
          next: state.uri.queryParameters['next'],
        ),
      ),
      GoRoute(
        path: '/otp',
        builder: (_, state) {
          final a = OtpArgs.from(state.extra);
          return OtpVerificationScreen(phoneNumber: a.phone, signUp: a.signUp);
        },
      ),
      GoRoute(
        path: '/sign-up-details',
        builder: (_, state) {
          final a = state.extra as SignUpArgs;
          return SignUpDetailsScreen(
            phone: a.phone,
            phoneProof: a.phoneProof,
            noAccountUnderSignIn: a.noAccountUnderSignIn,
            deviceToken: () async => null,
          );
        },
      ),
      GoRoute(path: '/profile-setup', builder: (_, _) => stub('Profile setup')),
      GoRoute(path: '/home', builder: (_, state) => buildHomeRoute(state)),
      GoRoute(path: '/route-map', builder: (_, _) => const RouteMapScreen()),
      GoRoute(path: '/precise-pickup', builder: (_, _) => stub('Pickup pin')),
      GoRoute(
        path: '/payment-methods',
        builder: (_, _) => stub('Payment methods page'),
      ),
      GoRoute(path: '/wallet', builder: (_, _) => stub('Wallet page')),
    ],
  );
  await tester.pumpWidget(
    wrapWithRiderProviders(
      auth: auth,
      map: map,
      child: MaterialApp.router(
        routerConfig: w.router,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
      ),
    ),
  );
  await _settle(tester, 5);
}

List<String> _stack(_World w) => [
  for (final m in w.router.routerDelegate.currentConfiguration.matches)
    m.matchedLocation,
];

/// J1: home as a guest, search a destination, see ride options with fares.
Future<void> _exploreToFares(WidgetTester tester, _World w) async {
  await tester.tap(find.byKey(const Key('login_skip')));
  await _settle(tester);
  expect(GuestSession.instance.isGuest, isTrue);
  expect(_stack(w), ['/home']);
  expect(find.text('Where to?'), findsOneWidget);
  // Reverse-geocode needs an account: the guest's pickup is "Current location".
  final pickup = Provider.of<MapProvider>(
    tester.element(find.byType(HomeScreen)),
    listen: false,
  ).pickupLocation;
  expect(pickup?.placeId, 'current');
  expect(pickup?.name, 'Current Location');

  final to = find.widgetWithText(TextField, 'Search a destination');
  await tester.tap(to, warnIfMissed: false);
  await tester.pump();
  await tester.enterText(to, 'Charminar');
  await _settle(tester, 12);
  // ignore: avoid_print
  await tester.tap(find.text('Charminar').last);
  await _settle(tester, 30);
  expect(_stack(w), ['/home', '/route-map']);
  expect(find.byKey(const Key('ride_row_auto')), findsOneWidget);
  expect(find.byKey(const Key('ride_row_sedan')), findsOneWidget);
  expect(find.textContaining('150'), findsWidgets);
}

Future<void> _enterNumberAndCode(WidgetTester tester, String phone) async {
  await tester.enterText(
    find.descendant(
      of: find.byType(LoginScreen),
      matching: find.byType(TextField),
    ),
    phone.substring(3),
  );
  await tester.tap(find.byKey(const Key('login_submit')));
  await _settle(tester, 6);
  expect(find.byType(OtpVerificationScreen), findsOneWidget);
  await tester.enterText(find.byKey(const Key('otp_field')), '123456');
  await tester.tap(find.byKey(const Key('otp_verify')));
  await _settle(tester, 10);
}

/// Fills the sign-up details step; empty strings leave a field empty.
Future<void> _fillDetails(
  WidgetTester tester, {
  String first = 'Asha',
  String last = 'Rao',
  String email = 'asha@example.com',
  String password = '',
}) async {
  Finder field(String key) => find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(TextField),
  );
  await tester.enterText(field('signup_first_name'), first);
  await tester.enterText(field('signup_last_name'), last);
  await tester.enterText(field('signup_email'), email);
  await tester.enterText(field('signup_password'), password);
  await tester.pump();
}

/// "Create account", a new number and its code: on the details step.
Future<void> _toDetails(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('login_sign_up')));
  await _settle(tester, 3);
  await _enterNumberAndCode(tester, _unknown);
  expect(find.byType(SignUpDetailsScreen), findsOneWidget);
}

/// "Skip for now" is a full-width outlined button right under Continue, and
/// the header holds only the logo, wordmark and globe.
void _expectSkipUnderContinue(WidgetTester tester) {
  expect(find.text('Skip for now'), findsOneWidget);
  expect(find.text('Explore first'), findsNothing);
  expect(find.text('Not now'), findsNothing);
  final skip = find.byKey(const Key('login_skip'));
  expect(tester.widget(skip), isA<SgOutlineButton>());
  final cont = tester.getRect(find.byKey(const Key('login_submit')));
  final rect = tester.getRect(skip);
  expect(rect.width, cont.width);
  expect(rect.height, cont.height);
  expect(rect.left, cont.left);
  expect(rect.top, greaterThan(cont.bottom));
  expect(rect.top - cont.bottom, lessThanOrEqualTo(16));
  final header = find
      .ancestor(
        of: find.byKey(const Key('login_language_button')),
        matching: find.byType(Row),
      )
      .first;
  expect(
    find.descendant(of: header, matching: find.byType(TextButton)),
    findsNothing,
  );
  expect(
    find.descendant(of: header, matching: find.text('Skip for now')),
    findsNothing,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(stubStartupPluginChannels);
  tearDown(GuestSession.instance.reset);

  testWidgets('J1: sign-in shows Skip for now and Create account; a guest '
      'sees fares and never makes an authenticated request', (tester) async {
    final expired = <void>[];
    final sub = SessionEvents.expired.listen(expired.add);
    addTearDown(sub.cancel);
    await _run(tester, (w) async {
      _expectSkipUnderContinue(tester);
      expect(find.text('New to SaaradhiGo?'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);

      await _exploreToFares(tester, w);

      expect(w.guestRequests, isNotEmpty);
      expect(w.guestViolations, isEmpty);
      expect(GuestSession.instance.blocked, isEmpty);
      expect(expired, isEmpty);
      expect(tester.takeException(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('access_token'), isNull);
    });
  });

  testWidgets('J1: the guard refuses a signed-in endpoint for a guest '
      'locally, with no 401 and no session-expired sign-out', (tester) async {
    GuestSession.instance.reset();
    GuestSession.instance.enter();
    final expired = <void>[];
    final sub = SessionEvents.expired.listen(expired.add);
    addTearDown(sub.cancel);
    var reachedServer = 0;
    final r = await http.runWithClient(
      () => http.get(
        Uri.parse('https://qa.example/api/v1/rider/notifications/'),
        headers: {'Authorization': 'Bearer x'},
      ),
      () => AppHttpClient(
        MockClient((_) async {
          reachedServer++;
          return http.Response('{}', 200);
        }),
      ),
    );
    expect(reachedServer, 0);
    expect(r.statusCode, 403);
    expect(GuestSession.instance.blocked, ['GET /api/v1/rider/notifications/']);
    expect(await ApiService().refreshAccessToken(), isNull);
    expect(expired, isEmpty);
    expect(
      GuestSession.isPublic(
        Uri.parse('https://qa.example/api/v1/ride/estimate-fare/'),
      ),
      isTrue,
    );
    expect(
      GuestSession.isPublic(
        Uri.parse('https://qa.example/api/v1/ride/maps/reverse-geocode'),
      ),
      isFalse,
    );
  });

  testWidgets('J2: a guest taps Book, signs in with an existing number and '
      'is back on the same booking, ready to confirm', (tester) async {
    await _run(tester, (w) async {
      await _exploreToFares(tester, w);
      await tester.tap(find.byKey(const Key('ride_row_sedan')));
      await _settle(tester, 3);
      final map = Provider.of<MapProvider>(
        tester.element(find.byType(RouteMapScreen)),
        listen: false,
      );
      final drop = map.dropLocation?.name;
      expect(map.selectedVehicleType, 'sedan');

      await tester.tap(find.byKey(const Key('choose_book')));
      await _settle(tester, 6);
      expect(_stack(w), ['/home', '/route-map', '/login']);
      expect(find.byKey(const Key('login_return_reason')), findsOneWidget);
      _expectSkipUnderContinue(tester);
      expect(w.guestViolations, isEmpty);

      await _enterNumberAndCode(tester, _known);

      expect(GuestSession.instance.isGuest, isFalse);
      expect(w.auth.calls, contains('login:$_known:sign_in'));
      // An existing account skips setup and the name step.
      expect(w.auth.calls.where((c) => c.startsWith('name:')), isEmpty);
      expect(_stack(w), ['/home', '/route-map']);
      expect(map.dropLocation?.name, drop);
      expect(map.selectedVehicleType, 'sedan');
      expect(find.byKey(const Key('choose_book')), findsOneWidget);
      expect(find.text('Pickup pin'), findsNothing);
      expect(tester.takeException(), isNull);

      // Now signed in, Book goes on to confirm the pickup (J5's path).
      await tester.tap(find.byKey(const Key('choose_book')));
      await _settle(tester, 6);
      expect(find.text('Pickup pin'), findsOneWidget);
    });
  });

  testWidgets('J2 + J3: a guest books with a NEW number: "no account yet", '
      'the name step, and back on the same booking', (tester) async {
    await _run(tester, (w) async {
      await _exploreToFares(tester, w);
      await tester.tap(find.byKey(const Key('choose_book')));
      await _settle(tester, 6);

      await _enterNumberAndCode(tester, _unknown);

      // Nothing was created by the code: sign-up continues with the proof.
      expect(
        find.text("No account for this number yet. Let's create one."),
        findsOneWidget,
      );
      expect(_stack(w).last, '/sign-up-details');
      expect(GuestSession.instance.isGuest, isTrue);
      expect(w.auth.calls.where((c) => c.startsWith('proof:')), isEmpty);
      // On the page itself, not a snackbar that is gone in seconds.
      await tester.pump(const Duration(seconds: 10));
      expect(find.byKey(const Key('signup_no_account_notice')), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await _fillDetails(tester);
      await tester.tap(find.byKey(const Key('signup_create')));
      await _settle(tester, 10);

      expect(
        w.auth.calls,
        containsAllInOrder([
          'proof:sign_up:proof-1',
          'name:Asha Rao',
          'verify:asha@example.com',
        ]),
      );
      expect(w.auth.calls, isNot(contains('password')));
      expect(GuestSession.instance.isGuest, isFalse);
      expect(_stack(w), ['/home', '/route-map']);
      expect(find.byKey(const Key('choose_book')), findsOneWidget);
      expect(w.guestViolations, isEmpty);
    });
  });

  testWidgets('a driver number under sign in: "registered for a driver '
      'account", back on sign-in, still a guest', (tester) async {
    await _run(tester, (w) async {
      await _exploreToFares(tester, w);
      await tester.tap(find.byKey(const Key('choose_book')));
      await _settle(tester, 6);

      await _enterNumberAndCode(tester, _driver);

      expect(
        find.text('This number is registered for a driver account.'),
        findsOneWidget,
      );
      expect(_stack(w), ['/home', '/route-map', '/login']);
      expect(GuestSession.instance.isGuest, isTrue);
      expect(w.auth.calls.where((c) => c.startsWith('proof:')), isEmpty);
      expect(w.guestViolations, isEmpty);
    });
  });

  testWidgets('J3: "Create account" opens "Create your account", then the '
      'code, then the name step, then home', (tester) async {
    await _run(tester, (w) async {
      await tester.tap(find.byKey(const Key('login_sign_up')));
      await _settle(tester, 3);
      expect(find.text('Create your account'), findsOneWidget);
      // Email sign-in is for signing in only.
      expect(find.byKey(const Key('login_tab_email')), findsNothing);
      expect(find.text('Already have an account?'), findsOneWidget);

      await _enterNumberAndCode(tester, _unknown);
      // Chosen "Create account": no "no account yet" note, straight on.
      expect(
        find.text("No account for this number yet. Let's create one."),
        findsNothing,
      );
      expect(find.text('Your details'), findsOneWidget);
      expect(
        find.text('Create a password to also sign in with email (optional)'),
        findsOneWidget,
      );
      await _fillDetails(tester);
      await tester.tap(find.byKey(const Key('signup_create')));
      await _settle(tester, 10);
      expect(_stack(w), ['/home']);
      expect(
        find.text('We sent a link to verify your email. Check your inbox.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('J3: an existing number under "Create account" simply signs '
      'in', (tester) async {
    await _run(tester, (w) async {
      await tester.tap(find.byKey(const Key('login_sign_up')));
      await _settle(tester, 3);
      await _enterNumberAndCode(tester, _known);
      expect(find.byType(SignUpDetailsScreen), findsNothing);
      expect(_stack(w), ['/home']);
    });
  });

  testWidgets('J2: a menu item that needs an account opens sign-in and goes '
      'on to it afterwards', (tester) async {
    await _run(tester, (w) async {
      await tester.tap(find.byKey(const Key('login_skip')));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('home_menu')));
      await _settle(tester, 5);
      expect(find.byKey(const Key('menu_guest_sign_in')), findsOneWidget);
      await tester.tap(find.text('Payment methods'));
      await _settle(tester, 8);
      expect(_stack(w), ['/home', '/login']);
      expect(
        find.text('Sign in or create an account to continue.'),
        findsOneWidget,
      );

      await _enterNumberAndCode(tester, _known);
      expect(_stack(w), ['/home', '/payment-methods']);
      expect(find.text('Payment methods page'), findsOneWidget);
      expect(w.guestViolations, isEmpty);
    });
  });

  testWidgets('J2: "Skip for now" on the Book sign-in returns the guest to '
      'the booking, still a guest', (tester) async {
    await _run(tester, (w) async {
      await _exploreToFares(tester, w);
      await tester.tap(find.byKey(const Key('choose_book')));
      await _settle(tester, 6);
      await tester.tap(find.byKey(const Key('login_skip')));
      await _settle(tester, 6);
      expect(_stack(w), ['/home', '/route-map']);
      expect(GuestSession.instance.isGuest, isTrue);
    });
  });

  testWidgets('a deep link to a signed-in screen while a guest goes to '
      'sign-in, and on to that screen afterwards', (tester) async {
    await _run(tester, initial: '/home', guest: true, (w) async {
      w.router.go('/wallet');
      await _settle(tester, 6);
      expect(_stack(w), ['/login']);
      expect(find.text('Wallet page'), findsNothing);
      await _enterNumberAndCode(tester, _known);
      expect(_stack(w), ['/home', '/wallet']);
    });
  });

  testWidgets('a Wallet deep link left with Back is forgotten: Book, sign '
      'in, and only the booking shows', (tester) async {
    await _run(tester, (w) async {
      await _exploreToFares(tester, w);
      w.router.push('/wallet');
      await _settle(tester, 6);
      expect(_stack(w), ['/home', '/route-map', '/login']);
      expect(pendingNext, '/wallet');

      // System Back, not "Skip for now".
      await tester.binding.handlePopRoute();
      await _settle(tester, 6);
      expect(_stack(w), ['/home', '/route-map']);
      expect(pendingNext, isNull);

      await tester.tap(find.byKey(const Key('choose_book')));
      await _settle(tester, 6);
      await _enterNumberAndCode(tester, _known);
      expect(_stack(w), ['/home', '/route-map']);
      expect(find.text('Wallet page'), findsNothing);
      expect(find.byKey(const Key('choose_book')), findsOneWidget);
    });
  });

  testWidgets('once sign-up holds a session the name step cannot be left '
      'with Back', (tester) async {
    await _run(tester, (w) async {
      await _exploreToFares(tester, w);
      await tester.tap(find.byKey(const Key('choose_book')));
      await _settle(tester, 6);
      await _enterNumberAndCode(tester, _unknown);
      expect(_stack(w).last, '/sign-up-details');

      await _fillDetails(
        tester,
        email: 'taken@example.com',
        password: 'long-enough-pass',
      );
      await tester.tap(find.byKey(const Key('signup_create')));
      await _settle(tester, 10);
      // The account exists now (the email was refused afterwards), and the
      // refusal shows on the email field.
      expect(_stack(w).last, '/sign-up-details');
      expect(
        find.descendant(
          of: find.byKey(const Key('signup_email_error')),
          matchRoot: true,
          matching: find.text(
            'That email already has an account. Use another.',
          ),
        ),
        findsOneWidget,
      );
      expect(w.auth.calls, isNot(contains('password')));

      await tester.binding.handlePopRoute();
      await _settle(tester, 4);
      expect(_stack(w).last, '/sign-up-details');
      final back = tester.widget<IconButton>(
        find.byKey(const Key('signup_back')),
      );
      expect(back.onPressed, isNull);

      // Another address finishes, and back to the same booking.
      await _fillDetails(tester, password: 'long-enough-pass');
      expect(find.byKey(const Key('signup_email_error')), findsNothing);
      await tester.tap(find.byKey(const Key('signup_create')));
      await _settle(tester, 10);
      expect(_stack(w), ['/home', '/route-map']);
      expect(w.auth.calls.where((c) => c.startsWith('proof:')), [
        'proof:sign_up:proof-1',
      ]);
      expect(w.auth.calls.where((c) => c.startsWith('verify:')), [
        'verify:taken@example.com',
        'verify:asha@example.com',
      ]);
      // The password is set and email sign-in with it works.
      expect(w.auth.calls.sublist(w.auth.calls.length - 2), [
        'password',
        'email-login',
      ]);
    });
  });

  testWidgets('sign-up details: an empty email shows its error under the '
      'field and nothing is sent', (tester) async {
    await _run(tester, (w) async {
      await _toDetails(tester);
      final before = List.of(w.auth.calls);
      await _fillDetails(tester, email: '');
      await tester.tap(find.byKey(const Key('signup_create')));
      await _settle(tester, 4);
      expect(
        find.descendant(
          of: find.byKey(const Key('signup_email_error')),
          matchRoot: true,
          matching: find.text('Enter your email address.'),
        ),
        findsOneWidget,
      );
      // Under the email field.
      expect(
        tester.getTopLeft(find.byKey(const Key('signup_email_error'))).dy,
        greaterThan(tester.getBottomLeft(find.byType(TextField).at(2)).dy),
      );
      expect(w.auth.calls, before);
      expect(find.byType(SignUpDetailsScreen), findsOneWidget);

      // Typing clears it.
      await tester.enterText(find.byType(TextField).at(2), 'a');
      await tester.pump();
      expect(find.byKey(const Key('signup_email_error')), findsNothing);
    });
  });

  testWidgets('sign-up details: an invalid email is refused before any '
      'request', (tester) async {
    await _run(tester, (w) async {
      await _toDetails(tester);
      final before = List.of(w.auth.calls);
      for (final bad in ['asha', 'asha@', 'asha@example', 'a b@example.com']) {
        await _fillDetails(tester, email: bad);
        await tester.tap(find.byKey(const Key('signup_create')));
        await _settle(tester, 2);
        expect(
          find.descendant(
            of: find.byKey(const Key('signup_email_error')),
            matchRoot: true,
            matching: find.text('Enter a valid email address.'),
          ),
          findsOneWidget,
          reason: bad,
        );
      }
      expect(w.auth.calls, before);
    });
  });

  testWidgets('sign-up details: first and last name are required too; a '
      'short password is refused, an empty one is fine', (tester) async {
    await _run(tester, (w) async {
      await _toDetails(tester);
      final before = List.of(w.auth.calls);
      await _fillDetails(tester, first: '', last: '', email: '');
      await tester.tap(find.byKey(const Key('signup_create')));
      await _settle(tester, 2);
      expect(find.text('Enter your first name.'), findsOneWidget);
      expect(find.text('Enter your last name.'), findsOneWidget);
      expect(find.text('Enter your email address.'), findsOneWidget);
      expect(find.byKey(const Key('signup_first_name_error')), findsOneWidget);
      expect(find.byKey(const Key('signup_last_name_error')), findsOneWidget);

      await _fillDetails(tester, last: '');
      await tester.tap(find.byKey(const Key('signup_create')));
      await _settle(tester, 2);
      expect(find.byKey(const Key('signup_first_name_error')), findsNothing);
      expect(find.byKey(const Key('signup_last_name_error')), findsOneWidget);

      await _fillDetails(tester, password: 'short');
      await tester.tap(find.byKey(const Key('signup_create')));
      await _settle(tester, 2);
      expect(find.byKey(const Key('signup_password_error')), findsOneWidget);
      expect(w.auth.calls, before);

      // No password: the account is made, no password call.
      await _fillDetails(tester);
      await tester.tap(find.byKey(const Key('signup_create')));
      await _settle(tester, 10);
      expect(w.auth.calls.sublist(before.length), [
        'proof:sign_up:proof-1',
        'name:Asha Rao',
        'verify:asha@example.com',
      ]);
      expect(_stack(w), ['/home']);
    });
  });

  test('guestRedirect: only the guest screens are open to a guest', () {
    GuestSession.instance.reset();
    expect(guestRedirect(Uri.parse('/wallet')), isNull);
    GuestSession.instance.enter();
    for (final open in ['/home', '/route-map', '/login', '/otp', '/about']) {
      expect(guestRedirect(Uri.parse(open)), isNull, reason: open);
    }
    for (final closed in [
      '/wallet',
      '/payment-methods',
      '/saved-places',
      '/precise-pickup',
      '/searching-driver',
      '/home?tab=1',
    ]) {
      expect(
        guestRedirect(Uri.parse(closed)),
        startsWith('/login?'),
        reason: closed,
      );
    }
  });

  testWidgets('sign-out ends guest mode and the guest session never stores '
      'a token', (tester) async {
    SharedPreferences.setMockInitialValues({});
    GuestSession.instance.enter();
    final auth = AuthProvider(apiService: _FakeAuth());
    await auth.initializationFuture;
    await auth.logout();
    expect(GuestSession.instance.isGuest, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.contains('token')), isEmpty);
  });
}
