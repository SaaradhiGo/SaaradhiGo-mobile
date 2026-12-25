import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saaradhigo_rider/navigation/auth_gate.dart';
import 'package:saaradhigo_rider/services/token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:saaradhigo_rider/core/guest_session.dart';

class _FakeAuthApiClient implements AuthApiClient {
  // Email auth. Recorded so a test can assert what the provider sent, and
  // scripted so a test can drive the error branches.
  String? emailLoginEmail;
  String? emailLoginPassword;
  String? emailLoginMfaCode;
  Map<String, dynamic>? emailLoginResponse;
  String? passwordResetEmail;
  bool passwordResetResult = true;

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

  Map<String, dynamic>? verifyOtpResponse;
  Map<String, dynamic>? updateProfileResponse;
  final List<String> updatedNames = [];
  bool clearSessionCalled = false;

  @override
  Future<void> clearSession() async {
    clearSessionCalled = true;
  }

  @override
  Future<Map<String, dynamic>?> requestOtp(
    String phoneNumber,
    String role,
  ) async => {'status': 'success'};

  Map<String, dynamic>? profileResponse;

  @override
  Future<Map<String, dynamic>?> getProfile() async => profileResponse;

  @override
  Future<Map<String, dynamic>?> updateProfile({
    required String fullName,
    required String email,
    required String gender,
    required String dob,
    required String emergencyContact,
    required String houseNo,
    String? profilePicPath,
    required String street,
    required String city,
    required String zipCode,
    String? homeCity,
  }) async {
    updatedNames.add(fullName);
    return updateProfileResponse;
  }

  String? lastIntent;

  @override
  Future<Map<String, dynamic>?> verifyOtpAndLogin(
    String phoneNumber,
    String otp,
    String? deviceToken, {
    String? intent,
  }) async {
    lastIntent = intent;
    return verifyOtpResponse;
  }

  /// Answers to POST /auth/login/ with a proof, by intent.
  final Map<String, Map<String, dynamic>?> proofLogin = {};
  final List<String> proofCalls = [];

  @override
  Future<Map<String, dynamic>?> loginWithProof({
    required String phoneNumber,
    required String phoneProof,
    required String intent,
    String? deviceToken,
  }) async {
    proofCalls.add('$intent:$phoneProof');
    order.add('proof:$intent');
    return proofLogin[intent];
  }

  /// PATCH /auth/update/ and POST /auth/password/change/ after sign-up.
  final List<Map<String, String?>> savedDetails = [];
  Map<String, dynamic>? saveDetailsResponse = {
    'status': 'success',
    '_status': 200,
  };
  final List<String> passwordsSet = [];
  Map<String, dynamic>? setPasswordResponse = {
    'status': 'success',
    '_status': 200,
  };

  @override
  Future<Map<String, dynamic>?> saveSignUpDetails({
    required String fullName,
    String? email,
  }) async {
    order.add('name:$fullName');
    savedDetails.add({'full_name': fullName, 'email': email});
    return saveDetailsResponse;
  }

  @override
  Future<Map<String, dynamic>?> setFirstPassword(String newPassword) async {
    order.add('password');
    passwordsSet.add(newPassword);
    return setPasswordResponse;
  }

  /// POST /auth/email/verify/request/ after the name.
  final List<String> verifyRequests = [];
  Map<String, dynamic>? verifyResponse = {
    'status': 'success',
    'data': {'sent': true},
    '_status': 200,
  };

  /// The sign-up calls in the order they were made.
  final List<String> order = [];

  @override
  Future<Map<String, dynamic>?> requestEmailVerification(String email) async {
    order.add('verify:$email');
    verifyRequests.add(email);
    return verifyResponse;
  }

  @override
  Future<bool> registerPushToken(String token) async {
    registeredPushTokens.add(token);
    return true;
  }

  /// Tokens the app asked the server to store after an FCM rotation.
  final List<String> registeredPushTokens = <String>[];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthProvider profile state', () {
    test('verifyOtp payload hydrates profile and persists values', () async {
      SharedPreferences.setMockInitialValues({});
      final fakeApi = _FakeAuthApiClient()
        ..verifyOtpResponse = {
          'status': 'success',
          'data': {
            'token': 'token-1',
            'refresh_token': 'refresh-1',
            'user': {
              'full_name': 'Alice Rider',
              'email': 'alice@example.com',
              'gender': 'female',
              'profile_picture': 'https://example.com/alice.png',
              'rating': 4.72,
            },
          },
        };

      final provider = AuthProvider(apiService: fakeApi);
      await provider.initializationFuture;

      final success = await provider.verifyOtp(
        '+911234567890',
        '123456',
        'dummy-token',
      );

      expect(success, isTrue);
      expect(provider.fullName, 'Alice Rider');
      expect(provider.email, 'alice@example.com');
      expect(provider.gender, 'female');
      expect(provider.avatarUrl, 'https://example.com/alice.png');
      expect(provider.rating, '4.72');
      expect(provider.countryCode, '+91');
      expect(provider.phoneNumber, '1234567890');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('profile_full_name'), 'Alice Rider');
      expect(prefs.getString('profile_email'), 'alice@example.com');
      expect(prefs.getString('profile_gender'), 'female');
      expect(
        prefs.getString('profile_avatar_url'),
        'https://example.com/alice.png',
      );
      expect(prefs.getString('profile_rating'), '4.72');
      expect(prefs.getString('profile_country_code'), '+91');
      expect(prefs.getString('profile_phone_number'), '1234567890');
    });

    test(
      'updateProfile payload hydrates profile and normalizes rating',
      () async {
        SharedPreferences.setMockInitialValues({});
        final fakeApi = _FakeAuthApiClient()
          ..updateProfileResponse = {
            'status': 'success',
            'data': {
              'full_name': 'Bob Rider',
              'avatar_url': 'https://example.com/bob.png',
              'avg_rating': '4.5',
            },
          };

        final provider = AuthProvider(apiService: fakeApi);
        await provider.initializationFuture;

        final success = await provider.updateProfile({
          'full_name': 'Bob Rider',
          'email': 'bob@example.com',
          'gender': 'male',
          'dob': '',
          'emergency_contact': '',
          'house_no': '',
          'street': '',
          'city': '',
          'zip_code': '',
        });

        expect(success, isTrue);
        expect(provider.fullName, 'Bob Rider');
        expect(provider.email, 'bob@example.com');
        expect(provider.gender, 'male');
        expect(provider.avatarUrl, 'https://example.com/bob.png');
        expect(provider.rating, '4.50');
      },
    );

    test(
      'savePersonalInformation persists personal fields and local avatar path',
      () async {
        SharedPreferences.setMockInitialValues({});
        final provider = AuthProvider(apiService: _FakeAuthApiClient());
        await provider.initializationFuture;

        await provider.savePersonalInformation(
          fullName: 'Saved Name',
          email: 'saved@example.com',
          gender: 'Male',
          phoneNumber: '9876543210',
          countryCode: '+91',
          localAvatarPath: 'C:/temp/avatar.png',
        );

        expect(provider.fullName, 'Saved Name');
        expect(provider.email, 'saved@example.com');
        expect(provider.gender, 'Male');
        expect(provider.phoneNumber, '9876543210');
        expect(provider.countryCode, '+91');
        expect(provider.localAvatarPath, 'C:/temp/avatar.png');

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('profile_full_name'), 'Saved Name');
        expect(prefs.getString('profile_email'), 'saved@example.com');
        expect(prefs.getString('profile_gender'), 'Male');
        expect(prefs.getString('profile_phone_number'), '9876543210');
        expect(prefs.getString('profile_country_code'), '+91');
        expect(
          prefs.getString('profile_local_avatar_path'),
          'C:/temp/avatar.png',
        );
        expect(prefs.getBool('privacy_two_factor_enabled'), isTrue);
        expect(prefs.getBool('privacy_marketing_opt_in'), isFalse);
      },
    );

    test('savePrivacySettings persists privacy toggles', () async {
      SharedPreferences.setMockInitialValues({});
      final provider = AuthProvider(apiService: _FakeAuthApiClient());
      await provider.initializationFuture;

      await provider.savePrivacySettings(
        twoFactorEnabled: false,
        marketingOptIn: true,
      );

      expect(provider.twoFactorEnabled, isFalse);
      expect(provider.marketingOptIn, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('privacy_two_factor_enabled'), isFalse);
      expect(prefs.getBool('privacy_marketing_opt_in'), isTrue);
    });

    test('cached profile values are hydrated from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        'profile_full_name': 'Cached User',
        'profile_email': 'cached@example.com',
        'profile_gender': 'Other',
        'profile_phone_number': '9876501234',
        'profile_country_code': '+91',
        'profile_avatar_url': 'https://example.com/cached.png',
        'profile_local_avatar_path': 'C:/cached/avatar.jpg',
        'profile_rating': '4.20',
        'privacy_two_factor_enabled': false,
        'privacy_marketing_opt_in': true,
      });

      final provider = AuthProvider(apiService: _FakeAuthApiClient());
      await provider.initializationFuture;

      expect(provider.fullName, 'Cached User');
      expect(provider.email, 'cached@example.com');
      expect(provider.gender, 'Other');
      expect(provider.phoneNumber, '9876501234');
      expect(provider.countryCode, '+91');
      expect(provider.avatarUrl, 'https://example.com/cached.png');
      expect(provider.localAvatarPath, 'C:/cached/avatar.jpg');
      expect(provider.rating, '4.20');
      expect(provider.twoFactorEnabled, isFalse);
      expect(provider.marketingOptIn, isTrue);
    });

    test('privacy settings use expected defaults when not cached', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = AuthProvider(apiService: _FakeAuthApiClient());
      await provider.initializationFuture;

      expect(provider.twoFactorEnabled, isTrue);
      expect(provider.marketingOptIn, isFalse);
    });

    test('logout clears cached profile values and auth session', () async {
      SharedPreferences.setMockInitialValues({
        'access_token': 'abc',
        'refresh_token': 'xyz',
        'profile_full_name': 'To Be Cleared',
        'profile_email': 'clear@example.com',
        'profile_gender': 'Female',
        'profile_phone_number': '9999999999',
        'profile_country_code': '+91',
        'profile_avatar_url': 'https://example.com/clear.png',
        'profile_local_avatar_path': 'C:/clear/avatar.jpg',
        'profile_rating': '4.33',
        'privacy_two_factor_enabled': false,
        'privacy_marketing_opt_in': true,
      });
      final fakeApi = _FakeAuthApiClient();

      final provider = AuthProvider(apiService: fakeApi);
      await provider.initializationFuture;
      await provider.logout();

      expect(fakeApi.clearSessionCalled, isTrue);
      expect(provider.fullName, isNull);
      expect(provider.email, isNull);
      expect(provider.gender, isNull);
      expect(provider.phoneNumber, isNull);
      expect(provider.countryCode, isNull);
      expect(provider.avatarUrl, isNull);
      expect(provider.localAvatarPath, isNull);
      expect(provider.rating, isNull);
      expect(provider.twoFactorEnabled, isTrue);
      expect(provider.marketingOptIn, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('profile_full_name'), isNull);
      expect(prefs.getString('profile_email'), isNull);
      expect(prefs.getString('profile_gender'), isNull);
      expect(prefs.getString('profile_phone_number'), isNull);
      expect(prefs.getString('profile_country_code'), isNull);
      expect(prefs.getString('profile_avatar_url'), isNull);
      expect(prefs.getString('profile_local_avatar_path'), isNull);
      expect(prefs.getString('profile_rating'), isNull);
      expect(prefs.getBool('privacy_two_factor_enabled'), isNull);
      expect(prefs.getBool('privacy_marketing_opt_in'), isNull);
    });
  });

  // J3: sign-up on the sign-in screen, and no silent account for an unknown
  // number under Sign in (owner, 20 Dec). The server contract is faked here.
  group('J3 sign-up', () {
    Map<String, dynamic> session({String name = '', bool? created}) => {
      'status': 'success',
      'data': {
        'token': 'access-1',
        'refresh_token': 'refresh-1',
        'user': {'full_name': name},
        'created': ?created,
      },
    };
    final notFound = {
      '_error': {'code': 'AUTH_ACCOUNT_NOT_FOUND'},
      'data': {'phone_proof': 'proof-1', 'expires_in': 600},
    };

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      GuestSession.instance.reset();
    });

    test('unknown number under sign in: intent sign_in, nothing created, '
        'the proof is kept for the name step', () async {
      final api = _FakeAuthApiClient()..verifyOtpResponse = notFound;
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      GuestSession.instance.enter();

      final r = await auth.signInWithCode('+919000000001', '123456', null);

      expect(api.lastIntent, 'sign_in');
      expect(r, SignInResult.noAccount);
      expect(auth.signUpProof, 'proof-1');
      // Not signed in: still a guest, no session stored.
      expect(GuestSession.instance.isGuest, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('access_token'), isNull);
    });

    test('a known number signs in and leaves guest mode', () async {
      final api = _FakeAuthApiClient()
        ..verifyOtpResponse = session(name: 'Ravi');
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      GuestSession.instance.enter();
      final r = await auth.signInWithCode('+919000000001', '123456', null);
      expect(r, SignInResult.signedIn);
      expect(GuestSession.instance.isGuest, isFalse);
    });

    test('a driver number under sign in: 409 AUTH_ROLE_MISMATCH, no '
        'session, stays a guest', () async {
      final api = _FakeAuthApiClient()
        ..verifyOtpResponse = {
          '_error': {'code': 'AUTH_ROLE_MISMATCH'},
          'data': null,
        };
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      GuestSession.instance.enter();
      final r = await auth.signInWithCode('+919000000001', '123456', null);
      expect(r, SignInResult.roleMismatch);
      expect(auth.error, 'This number is registered for a driver account.');
      expect(GuestSession.instance.isGuest, isTrue);
    });

    test('sign-up without a password: proof login, then the full name, then '
        'the email verification request (links it, sends the link)', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = session(created: true);
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha Rao',
        email: 'asha@example.com',
      );
      expect(r, SignUpResult.signedIn);
      expect(api.order, [
        'proof:sign_up',
        'name:Asha Rao',
        'verify:asha@example.com',
      ]);
      expect(api.savedDetails, [
        {'full_name': 'Asha Rao', 'email': null},
      ]);
      expect(api.passwordsSet, isEmpty);
      expect(api.emailLoginEmail, isNull);
      expect(auth.fullName, 'Asha Rao');
      expect(auth.email, 'asha@example.com');
      expect(auth.signUpVerificationSent, isTrue);
      expect(auth.signUpSessionHeld, isFalse);
      expect(auth.accountCreated, isTrue);
    });

    test('the mail could not go out (503 EMAIL_NOT_SENT): the address is '
        'linked, sign-up still finishes', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = session(created: true)
        ..verifyResponse = {
          'status': 'error',
          'error': {'code': 'EMAIL_NOT_SENT'},
          '_status': 503,
        };
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha Rao',
        email: 'asha@example.com',
      );
      expect(r, SignUpResult.signedIn);
      expect(auth.email, 'asha@example.com');
      expect(auth.signUpVerificationSent, isFalse);
    });

    test('400 AUTH_EMAIL_INVALID: emailInvalid, no password set', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = session(created: true)
        ..verifyResponse = {
          'status': 'error',
          'error': {
            'code': 'AUTH_EMAIL_INVALID',
            'details': {'field': 'email'},
          },
          '_status': 400,
        };
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha Rao',
        email: 'asha@example',
        password: 'long-enough-pass',
      );
      expect(r, SignUpResult.emailInvalid);
      expect(api.passwordsSet, isEmpty);
      expect(auth.signUpSessionHeld, isTrue);
    });

    test('sign-up on a number that already has an account (created false) '
        'signs in and keeps its details', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = session(name: 'Ravi', created: false);
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Someone else',
        email: 'other@example.com',
        password: 'long-enough-pass',
      );
      expect(r, SignUpResult.signedIn);
      expect(api.savedDetails, isEmpty);
      expect(api.passwordsSet, isEmpty);
      expect(auth.fullName, 'Ravi');
      expect(auth.accountCreated, isFalse);
    });

    test('sign-up of a driver number: roleMismatch, nothing saved', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = {
          '_error': {'code': 'AUTH_ROLE_MISMATCH'},
          'data': null,
        };
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha Rao',
        email: 'asha@example.com',
      );
      expect(r, SignUpResult.roleMismatch);
      expect(api.savedDetails, isEmpty);
    });

    test('sign-up with a password: name, email verification, then the first '
        'password (no current one), then a fresh email sign-in', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = session(created: true)
        ..emailLoginResponse = session(name: 'Asha');
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+19865550100',
        phoneProof: 'proof-1',
        fullName: 'Asha',
        email: 'asha@example.com',
        password: 'long-enough-pass',
      );
      expect(r, SignUpResult.signedIn);
      expect(api.order, [
        'proof:sign_up',
        'name:Asha',
        'verify:asha@example.com',
        'password',
      ]);
      expect(api.passwordsSet, ['long-enough-pass']);
      // The password change revoked the session; the email sign-in renews it.
      expect(api.emailLoginEmail, 'asha@example.com');
      expect(auth.email, 'asha@example.com');
    });

    test('sign-up with an email someone else has (409 AUTH_EMAIL_IN_USE): '
        'emailInUse; the retry with another address does not log in again '
        'with the spent proof', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = session(created: true)
        ..verifyResponse = {
          'status': 'error',
          'error': {
            'code': 'AUTH_EMAIL_IN_USE',
            'details': {'field': 'email'},
          },
          '_status': 409,
        };
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha Rao',
        email: 'taken@example.com',
        password: 'long-enough-pass',
      );
      expect(r, SignUpResult.emailInUse);
      expect(auth.error, 'That email already has an account. Use another.');
      expect(api.passwordsSet, isEmpty);

      api.verifyResponse = {'status': 'success', '_status': 200};
      final again = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha Rao',
        email: 'asha@example.com',
      );
      expect(again, SignUpResult.signedIn);
      expect(api.proofCalls, ['sign_up:proof-1']);
      expect(api.verifyRequests, ['taken@example.com', 'asha@example.com']);
      expect(auth.email, 'asha@example.com');
    });

    test('sign-in with a proof on an unknown number: 404 without data keeps '
        'the proof already held', () async {
      final api = _FakeAuthApiClient()..verifyOtpResponse = notFound;
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      await auth.signInWithCode('+919000000001', '123456', null);
      expect(auth.signUpProof, 'proof-1');
      // The server answers a proof sign-in on an unknown number like this:
      api.proofLogin['sign_up'] = {
        '_error': {'code': 'AUTH_ACCOUNT_NOT_FOUND'},
        'data': null,
      };
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: auth.signUpProof!,
        fullName: 'Asha Rao',
        email: 'asha@example.com',
      );
      expect(r, SignUpResult.failed);
      expect(auth.signUpProof, 'proof-1');
    });
    test('password set but the email sign-in fails: the revoked session is '
        'cleared and the rider is sent to email sign-in', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = session(created: true)
        ..emailLoginResponse = {
          '_error': {'code': 'AUTH_INVALID_CREDENTIALS'},
        };
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+19865550100',
        phoneProof: 'proof-1',
        fullName: 'Asha',
        email: 'asha@example.com',
        password: 'long-enough-pass',
      );
      expect(r, SignUpResult.signInWithEmail);
      expect(api.passwordsSet, ['long-enough-pass']);
      expect(api.clearSessionCalled, isTrue);
      expect(auth.signUpSessionHeld, isFalse);
      expect(
        auth.error,
        'Your password is set. Sign in with your email and new password.',
      );
    });

    test('the details step is locked once sign-up holds a session', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = session(created: true)
        ..verifyResponse = {
          'status': 'error',
          'error': {'code': 'AUTH_EMAIL_IN_USE'},
          '_status': 409,
        };
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      expect(auth.signUpSessionHeld, isFalse);
      await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha',
        email: 'taken@example.com',
        password: 'long-enough-pass',
      );
      expect(auth.signUpSessionHeld, isTrue);
      await auth.logout();
      expect(auth.signUpSessionHeld, isFalse);
    });

    test('unknown number through the real ApiService: the 404 body reaches '
        'the provider and no session is stored', () async {
      final requests = <http.Request>[];
      final client = MockClient((r) async {
        requests.add(r);
        return http.Response(
          jsonEncode({
            'status': 'error',
            'error': {
              'code': 'AUTH_ACCOUNT_NOT_FOUND',
              'message': 'There is no account for this number yet.',
            },
            'data': {'phone_proof': 'proof-real', 'expires_in': 600},
          }),
          404,
          headers: {'content-type': 'application/json'},
        );
      });
      final auth = AuthProvider(apiService: ApiService(client: client));
      await auth.initializationFuture;
      GuestSession.instance.enter();

      final r = await auth.signInWithCode('+919000000001', '123456', null);

      expect(r, SignInResult.noAccount);
      expect(auth.signUpProof, 'proof-real');
      expect(requests.single.url.path, endsWith('/auth/login/'));
      expect(jsonDecode(requests.single.body)['intent'], 'sign_in');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('access_token'), isNull);
      expect(await TokenStore.readAccessToken(), isNull);
      expect(GuestSession.instance.isGuest, isTrue);
    });
  });

  group('launchLocation', () {
    test('first launch, signed out, signed in, and a token without a name', () {
      expect(launchLocation(firstLaunch: true), '/splash');
      expect(launchLocation(firstLaunch: false), '/login');
      expect(
        launchLocation(firstLaunch: false, token: 't', fullName: 'Ravi'),
        '/home',
      );
      // Sign-up left before the name step: profile setup, not home.
      expect(launchLocation(firstLaunch: false, token: 't'), '/profile-setup');
      expect(
        launchLocation(firstLaunch: false, token: 't', fullName: '  '),
        '/profile-setup',
      );
    });
  });

  test(
    'home refresh shows a photo changed on another device (round 16)',
    () async {
      SharedPreferences.setMockInitialValues({
        'profile_avatar_url': '/api/v1/auth/users/7/avatar/?v=old',
      });
      final api = _FakeAuthApiClient()
        ..profileResponse = {
          'data': {
            'user': {
              'full_name': 'Ananya Reddy',
              'avatar': '/api/v1/auth/users/7/avatar/?v=new',
            },
          },
        };
      final provider = AuthProvider(apiService: api);
      await provider.initializationFuture;
      var notified = 0;
      provider.addListener(() => notified++);
      await provider.refreshProfileQuietly();
      expect(provider.avatarUrl, '/api/v1/auth/users/7/avatar/?v=new');
      expect(notified, greaterThan(0));
      expect(provider.isLoading, isFalse);

      api.profileResponse = null; // offline: keep what is stored, no error
      await provider.refreshProfileQuietly();
      expect(provider.avatarUrl, '/api/v1/auth/users/7/avatar/?v=new');
      expect(provider.error, isNull);
    },
  );
}
