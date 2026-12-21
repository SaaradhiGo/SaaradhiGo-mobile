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

  @override
  Future<Map<String, dynamic>?> getProfile() async => null;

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
    return proofLogin[intent];
  }

  Map<String, dynamic>? registerResponse;
  Map<String, String>? registered;

  @override
  Future<Map<String, dynamic>?> registerWithEmail({
    required String fullName,
    required String phoneNumber,
    required String phoneProof,
    required String email,
    required String password,
    String? country,
  }) async {
    registered = {
      'full_name': fullName,
      'phone_number': phoneNumber,
      'phone_proof': phoneProof,
      'email': email,
    };
    return registerResponse;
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
    Map<String, dynamic> session({String name = ''}) => {
      'status': 'success',
      'data': {
        'token': 'access-1',
        'refresh_token': 'refresh-1',
        'user': {'full_name': name},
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

    test('phone-only sign-up: login intent sign_up with the proof, then the '
        'name is saved', () async {
      final api = _FakeAuthApiClient()..proofLogin['sign_up'] = session();
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha',
      );
      expect(r, SignUpResult.signedIn);
      expect(api.proofCalls, ['sign_up:proof-1']);
      expect(api.updatedNames, ['Asha']);
      expect(api.registered, isNull);
    });

    test('phone-only sign-up on a number with an account signs in and keeps '
        'its name', () async {
      final api = _FakeAuthApiClient()
        ..proofLogin['sign_up'] = {
          '_error': {'code': 'AUTH_ACCOUNT_EXISTS'},
        }
        ..proofLogin['sign_in'] = session(name: 'Ravi');
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Someone else',
      );
      expect(r, SignUpResult.signedIn);
      expect(api.proofCalls, ['sign_up:proof-1', 'sign_in:proof-1']);
      expect(api.updatedNames, isEmpty);
      expect(auth.fullName, 'Ravi');
    });

    test('sign-up with email: email/register with name, number and proof; '
        'a session in the answer signs in', () async {
      final api = _FakeAuthApiClient()
        ..registerResponse = {...session(name: 'Asha'), '_status': 201};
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
      expect(api.registered, {
        'full_name': 'Asha',
        'phone_number': '+19865550100',
        'phone_proof': 'proof-1',
        'email': 'asha@example.com',
      });
      expect(api.proofCalls, isEmpty);
    });

    test('sign-up with email, created without a session: the password signs '
        'in', () async {
      final api = _FakeAuthApiClient()
        ..registerResponse = {
          'status': 'success',
          'data': {'verification_required': false},
          '_status': 201,
        }
        ..emailLoginResponse = session(name: 'Asha');
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha',
        email: 'asha@example.com',
        password: 'long-enough-pass',
      );
      expect(r, SignUpResult.signedIn);
      expect(api.emailLoginEmail, 'asha@example.com');
    });

    test('sign-up with email that must be confirmed first says so', () async {
      final api = _FakeAuthApiClient()
        ..registerResponse = {
          'status': 'success',
          'data': {'verification_required': true},
          '_status': 201,
        };
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha',
        email: 'asha@example.com',
        password: 'long-enough-pass',
      );
      expect(r, SignUpResult.confirmEmail);
      expect(api.emailLoginEmail, isNull);
    });

    test('sign-up with email on a number that has an account signs in with '
        'the proof', () async {
      final api = _FakeAuthApiClient()
        ..registerResponse = {
          'status': 'error',
          'error': {'code': 'AUTH_PHONE_TAKEN'},
          '_status': 409,
        }
        ..proofLogin['sign_in'] = session(name: 'Ravi');
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Ravi',
        email: 'ravi@example.com',
        password: 'long-enough-pass',
      );
      expect(r, SignUpResult.signedIn);
      expect(api.proofCalls, ['sign_in:proof-1']);
    });

    test('sign-up with an email someone else has: emailInUse, stays on the '
        'step', () async {
      final api = _FakeAuthApiClient()
        ..registerResponse = {
          'status': 'error',
          'error': {'code': 'AUTH_EMAIL_IN_USE'},
          '_status': 409,
        };
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      final r = await auth.completeSignUp(
        phone: '+919000000001',
        phoneProof: 'proof-1',
        fullName: 'Asha',
        email: 'taken@example.com',
        password: 'long-enough-pass',
      );
      expect(r, SignUpResult.emailInUse);
      expect(auth.error, isNotNull);
    });
  });
}
