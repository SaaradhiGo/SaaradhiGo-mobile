import '../core/api_image.dart';
import '../core/guest_session.dart';
import '../services/session_events.dart';
import 'dart:async';
import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../ui/sg_appearance.dart';
import '../core/market/market_config_store.dart';
import '../core/market/market_hosts.dart';
import '../l10n/current_strings.dart';

/// How a sign-in with a code ended. [roleMismatch]: the number belongs to
/// a driver account (HTTP 409 AUTH_ROLE_MISMATCH).
enum SignInResult { signedIn, noAccount, roleMismatch, failed }

/// How finishing sign-up ended.
///
/// [emailInUse] / [emailInvalid]: the account exists and has its name, but
/// the email was refused; the rider fixes it and retries without the phone
/// step again.
///
/// [signInWithEmail]: the account and its password exist, but the fresh
/// email sign-in after the password change failed; the session is cleared
/// (the change revoked its refresh token) and the rider signs in by email.
enum SignUpResult {
  signedIn,
  emailInUse,
  emailInvalid,
  verifyAgain,
  roleMismatch,
  signInWithEmail,
  failed,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthApiClient? apiService,
    Future<SharedPreferences> Function()? prefsFactory,

    /// When given, the market config is refreshed after every sign-in (for the
    /// signed-in user's country). Null in tests: no network.
    MarketConfigStore? market,
  }) : _apiService = apiService ?? ApiService(),
       _market = market,
       _prefsFactory = prefsFactory ?? SharedPreferences.getInstance {
    _initializationFuture = _hydrateProfileFromPrefs();
  }

  final MarketConfigStore? _market;

  /// The dialling code to assume when the user has none yet: the market's own
  /// (built-in is +91, so unchanged for India).
  String get _fallbackDial => MarketConfigStore.instance.current.dialPrefix;

  static const String _fullNameKey = 'profile_full_name';
  static const String _avatarUrlKey = 'profile_avatar_url';
  static const String _ratingKey = 'profile_rating';
  static const String _emailKey = 'profile_email';
  static const String _genderKey = 'profile_gender';
  static const String _phoneNumberKey = 'profile_phone_number';
  static const String _countryCodeKey = 'profile_country_code';
  static const String _localAvatarPathKey = 'profile_local_avatar_path';
  static const String _twoFactorEnabledKey = 'privacy_two_factor_enabled';
  static const String _marketingOptInKey = 'privacy_marketing_opt_in';
  static const String _isUpdatedKey = 'profile_is_updated';
  static const String _dobKey = 'profile_dob';
  static const String _emergencyContactKey = 'profile_emergency_contact';
  static const String _houseNoKey = 'profile_house_no';
  static const String _streetKey = 'profile_street';
  static const String _cityKey = 'profile_city';
  static const String _zipCodeKey = 'profile_zip_code';

  final AuthApiClient _apiService;
  final Future<SharedPreferences> Function() _prefsFactory;

  late final Future<void> _initializationFuture;
  Future<void> get initializationFuture => _initializationFuture;

  bool _isLoading = false;
  String? _error;
  String? _fullName;
  String? _avatarUrl;
  String? _rating;
  String? _email;
  String? _gender;
  String? _phoneNumber;
  String? _countryCode;
  String? _localAvatarPath;
  bool _twoFactorEnabled = true;
  bool _marketingOptIn = false;
  bool _isUpdated = false;
  String? _dob;
  String? _emergencyContact;
  String? _houseNo;
  String? _street;
  String? _city;
  String? _zipCode;

  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get fullName => _fullName;
  String? get avatarUrl => _avatarUrl;
  String? get rating => _rating;
  String? get email => _email;
  String? get gender => _gender;
  String? get phoneNumber => _phoneNumber;
  String? get countryCode => _countryCode;
  String? get localAvatarPath => _localAvatarPath;
  bool get twoFactorEnabled => _twoFactorEnabled;
  bool get marketingOptIn => _marketingOptIn;
  bool get isUpdated => _isUpdated;

  String? get dob => _dob;
  String? get emergencyContact => _emergencyContact;
  String? get houseNo => _houseNo;
  String? get street => _street;
  String? get city => _city;
  String? get zipCode => _zipCode;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _error = message;
    notifyListeners();
  }

  String? _normalizedString(dynamic rawValue) {
    if (rawValue == null) return null;
    final value = rawValue.toString().trim();
    return value.isEmpty ? null : value;
  }

  String? _normalizedRating(dynamic rawValue) {
    final text = _normalizedString(rawValue);
    if (text == null) return null;
    final parsed = double.tryParse(text);
    if (parsed == null) return text;
    return parsed.toStringAsFixed(2);
  }

  String? _normalizedCountryCode(dynamic rawValue) {
    final text = _normalizedString(rawValue);
    if (text == null) return null;
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty || digits.length > 3) return null;
    return '+$digits';
  }

  String? _normalizedPhoneNumber(dynamic rawValue) {
    final text = _normalizedString(rawValue);
    if (text == null) return null;
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : digits;
  }

  bool _setPhoneFields({String? countryCode, String? phoneNumber}) {
    String? normalizedCountryCode = _normalizedCountryCode(countryCode);
    String? normalizedPhoneNumber = _normalizedPhoneNumber(phoneNumber);

    final rawCountryDigits = _normalizedString(
      countryCode,
    )?.replaceAll(RegExp(r'[^0-9]'), '');
    if (rawCountryDigits != null &&
        rawCountryDigits.length > 3 &&
        normalizedPhoneNumber != null) {
      final assumedCountryDigits = rawCountryDigits.startsWith('91')
          ? '91'
          : rawCountryDigits.substring(0, 3);
      final spillDigits = rawCountryDigits.substring(
        assumedCountryDigits.length,
      );
      normalizedCountryCode = _normalizedCountryCode(assumedCountryDigits);
      normalizedPhoneNumber = _normalizedPhoneNumber(
        '$spillDigits$normalizedPhoneNumber',
      );
    }

    if (_countryCode == normalizedCountryCode &&
        _phoneNumber == normalizedPhoneNumber) {
      return false;
    }

    _countryCode = normalizedCountryCode;
    _phoneNumber = normalizedPhoneNumber;
    return true;
  }

  bool _capturePhoneFromRawValue(
    String? rawPhone, {
    String? explicitCountryCode,
    String? fallbackCountryCode,
  }) {
    final phoneText = _normalizedString(rawPhone);
    final payloadCountryCode = _normalizedCountryCode(explicitCountryCode);
    final fallbackCode = _normalizedCountryCode(fallbackCountryCode);

    if (phoneText == null && payloadCountryCode == null) {
      return false;
    }

    if (phoneText != null) {
      final compactPhone = phoneText.replaceAll(RegExp(r'[\s\-\(\)]'), '');
      final preferredCountryCodes = <String>[];
      if (payloadCountryCode != null) {
        preferredCountryCodes.add(payloadCountryCode);
      }
      if (fallbackCode != null &&
          !preferredCountryCodes.contains(fallbackCode)) {
        preferredCountryCodes.add(fallbackCode);
      }
      if (_countryCode != null &&
          !preferredCountryCodes.contains(_countryCode)) {
        preferredCountryCodes.add(_countryCode!);
      }

      for (final code in preferredCountryCodes) {
        if (!compactPhone.startsWith(code)) continue;
        final numberWithoutCode = _normalizedPhoneNumber(
          compactPhone.substring(code.length),
        );
        if (numberWithoutCode == null) continue;
        return _setPhoneFields(
          countryCode: code,
          phoneNumber: numberWithoutCode,
        );
      }

      if (compactPhone.startsWith('+')) {
        final digitsAfterPlus = _normalizedPhoneNumber(compactPhone);
        if (digitsAfterPlus != null && digitsAfterPlus.length > 10) {
          final splitIndex = digitsAfterPlus.length - 10;
          final codeDigits = digitsAfterPlus.substring(0, splitIndex);
          final localDigits = digitsAfterPlus.substring(splitIndex);
          if (codeDigits.isNotEmpty && codeDigits.length <= 3) {
            return _setPhoneFields(
              countryCode: '+$codeDigits',
              phoneNumber: localDigits,
            );
          }
        }
      }

      final digitsOnly = _normalizedPhoneNumber(compactPhone);
      if (digitsOnly != null) {
        final localNumber = digitsOnly.length > 10
            ? digitsOnly.substring(digitsOnly.length - 10)
            : digitsOnly;
        return _setPhoneFields(
          countryCode: payloadCountryCode ?? fallbackCode ?? _countryCode,
          phoneNumber: localNumber,
        );
      }
    }

    if (payloadCountryCode != null) {
      return _setPhoneFields(
        countryCode: payloadCountryCode,
        phoneNumber: _phoneNumber,
      );
    }

    return false;
  }

  String? _pickFirstString(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = _normalizedString(source[key]);
      if (value != null) return value;
    }
    return null;
  }

  String? _pickFirstRating(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = _normalizedRating(source[key]);
      if (value != null) return value;
    }
    return null;
  }

  Future<void> _hydrateProfileFromPrefs() async {
    final prefs = await _prefsFactory();
    _fullName = _normalizedString(prefs.getString(_fullNameKey));
    _avatarUrl = _normalizedString(prefs.getString(_avatarUrlKey));
    _rating = _normalizedRating(prefs.getString(_ratingKey));
    _email = _normalizedString(prefs.getString(_emailKey));
    _gender = _normalizedString(prefs.getString(_genderKey));
    final persistedPhoneRaw = prefs.getString(_phoneNumberKey);
    final persistedCountryRaw = prefs.getString(_countryCodeKey);
    final persistedPhone = _normalizedPhoneNumber(persistedPhoneRaw);
    final persistedCountry = _normalizedCountryCode(persistedCountryRaw);
    _setPhoneFields(
      countryCode: persistedCountryRaw,
      phoneNumber: persistedPhoneRaw,
    );
    _localAvatarPath = _normalizedString(prefs.getString(_localAvatarPathKey));
    _twoFactorEnabled = prefs.getBool(_twoFactorEnabledKey) ?? true;
    _marketingOptIn = prefs.getBool(_marketingOptInKey) ?? false;
    _isUpdated = prefs.getBool(_isUpdatedKey) ?? false;
    _dob = _normalizedString(prefs.getString(_dobKey));
    _emergencyContact = _normalizedString(
      prefs.getString(_emergencyContactKey),
    );
    _houseNo = _normalizedString(prefs.getString(_houseNoKey));
    _street = _normalizedString(prefs.getString(_streetKey));
    _city = _normalizedString(prefs.getString(_cityKey));
    _zipCode = _normalizedString(prefs.getString(_zipCodeKey));
    if (_phoneNumber != persistedPhone || _countryCode != persistedCountry) {
      await _persistProfileToPrefs();
    }
    notifyListeners();
  }

  Future<void> _persistProfileToPrefs() async {
    final prefs = await _prefsFactory();

    if (_fullName == null) {
      await prefs.remove(_fullNameKey);
    } else {
      await prefs.setString(_fullNameKey, _fullName!);
    }

    if (_avatarUrl == null) {
      await prefs.remove(_avatarUrlKey);
    } else {
      await prefs.setString(_avatarUrlKey, _avatarUrl!);
    }

    if (_rating == null) {
      await prefs.remove(_ratingKey);
    } else {
      await prefs.setString(_ratingKey, _rating!);
    }

    if (_email == null) {
      await prefs.remove(_emailKey);
    } else {
      await prefs.setString(_emailKey, _email!);
    }

    if (_gender == null) {
      await prefs.remove(_genderKey);
    } else {
      await prefs.setString(_genderKey, _gender!);
    }

    if (_phoneNumber == null) {
      await prefs.remove(_phoneNumberKey);
    } else {
      await prefs.setString(_phoneNumberKey, _phoneNumber!);
    }

    if (_countryCode == null) {
      await prefs.remove(_countryCodeKey);
    } else {
      await prefs.setString(_countryCodeKey, _countryCode!);
    }

    if (_localAvatarPath == null) {
      await prefs.remove(_localAvatarPathKey);
    } else {
      await prefs.setString(_localAvatarPathKey, _localAvatarPath!);
    }

    await prefs.setBool(_twoFactorEnabledKey, _twoFactorEnabled);
    await prefs.setBool(_marketingOptInKey, _marketingOptIn);
    await prefs.setBool(_isUpdatedKey, _isUpdated);

    if (_dob == null) {
      await prefs.remove(_dobKey);
    } else {
      await prefs.setString(_dobKey, _dob!);
    }
    if (_emergencyContact == null) {
      await prefs.remove(_emergencyContactKey);
    } else {
      await prefs.setString(_emergencyContactKey, _emergencyContact!);
    }
    if (_houseNo == null) {
      await prefs.remove(_houseNoKey);
    } else {
      await prefs.setString(_houseNoKey, _houseNo!);
    }
    if (_street == null) {
      await prefs.remove(_streetKey);
    } else {
      await prefs.setString(_streetKey, _street!);
    }
    if (_city == null) {
      await prefs.remove(_cityKey);
    } else {
      await prefs.setString(_cityKey, _city!);
    }
    if (_zipCode == null) {
      await prefs.remove(_zipCodeKey);
    } else {
      await prefs.setString(_zipCodeKey, _zipCode!);
    }
  }

  Future<void> _clearProfilePrefs() async {
    final prefs = await _prefsFactory();
    await prefs.remove(_fullNameKey);
    await prefs.remove(_avatarUrlKey);
    await prefs.remove(_ratingKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_genderKey);
    await prefs.remove(_phoneNumberKey);
    await prefs.remove(_countryCodeKey);
    await prefs.remove(_localAvatarPathKey);
    await prefs.remove(_twoFactorEnabledKey);
    await prefs.remove(_marketingOptInKey);
    await prefs.remove(_isUpdatedKey);
    await prefs.remove(_dobKey);
    await prefs.remove(_emergencyContactKey);
    await prefs.remove(_houseNoKey);
    await prefs.remove(_streetKey);
    await prefs.remove(_cityKey);
    await prefs.remove(_zipCodeKey);
  }

  Map<String, dynamic>? _extractUserPayload(Map<String, dynamic>? payload) {
    if (payload == null) return null;

    final data = payload['data'];
    if (data is Map<String, dynamic>) {
      final user = data['user'];
      if (user is Map<String, dynamic>) {
        return user;
      }
      return data;
    }

    final user = payload['user'];
    if (user is Map<String, dynamic>) {
      return user;
    }

    return null;
  }

  bool _applyProfileFromUserPayload(Map<String, dynamic>? userPayload) {
    if (userPayload == null) return false;

    final previousFullName = _fullName;
    final previousAvatarUrl = _avatarUrl;
    final previousRating = _rating;
    final previousEmail = _email;
    final previousGender = _gender;
    final previousPhoneNumber = _phoneNumber;
    final previousCountryCode = _countryCode;
    final previousIsUpdated = _isUpdated;
    final previousDob = _dob;
    final previousEmergencyContact = _emergencyContact;
    final previousHouseNo = _houseNo;
    final previousStreet = _street;
    final previousCity = _city;
    final previousZipCode = _zipCode;

    _fullName =
        _pickFirstString(userPayload, ['full_name', 'fullName', 'name']) ??
        _fullName;

    // Night 2: the account's language, used only when this device has none.
    final serverLanguage = userPayload['preferred_language'];
    if (serverLanguage is String) {
      unawaited(SgAppearance.instance.adoptServerLanguage(serverLanguage));
    }
    // The account's theme, likewise only when this device has none.
    unawaited(
      SgAppearance.instance.adoptServerTheme(userPayload['preferred_theme']),
    );

    _avatarUrl =
        _pickFirstString(userPayload, [
          'avatar_url',
          'avatar',
          'profile_picture',
          'profile_image',
          'image',
          'photo_url',
        ]) ??
        _avatarUrl;

    _rating =
        _pickFirstRating(userPayload, [
          'rating',
          'avg_rating',
          'average_rating',
          'rider_rating',
        ]) ??
        _rating;

    _email =
        _pickFirstString(userPayload, ['email', 'email_address']) ?? _email;

    _gender = _pickFirstString(userPayload, ['gender', 'sex']) ?? _gender;

    final payloadCountryCode = _pickFirstString(userPayload, [
      'country_code',
      'countryCode',
      'dial_code',
    ]);
    final payloadPhone = _pickFirstString(userPayload, [
      'phone_number',
      'phone',
      'mobile',
      'mobile_number',
      'contact_number',
    ]);
    if (payloadCountryCode != null || payloadPhone != null) {
      _capturePhoneFromRawValue(
        payloadPhone,
        explicitCountryCode: payloadCountryCode,
        fallbackCountryCode: _countryCode ?? _fallbackDial,
      );
    }

    _isUpdated =
        userPayload['is_updated'] ?? userPayload['isUpdated'] ?? _isUpdated;

    _dob =
        _pickFirstString(userPayload, ['dob', 'date_of_birth', 'birth_date']) ??
        _dob;
    _emergencyContact =
        _pickFirstString(userPayload, [
          'emergency_contact',
          'emergency_phone',
        ]) ??
        _emergencyContact;
    _houseNo =
        _pickFirstString(userPayload, [
          'house_no',
          'house_number',
          'apartment',
        ]) ??
        _houseNo;
    _street =
        _pickFirstString(userPayload, [
          'street',
          'street_name',
          'address_line1',
        ]) ??
        _street;
    _city = _pickFirstString(userPayload, ['city', 'town']) ?? _city;
    _zipCode =
        _pickFirstString(userPayload, [
          'zip_code',
          'zipcode',
          'postcode',
          'postal_code',
        ]) ??
        _zipCode;

    if (previousAvatarUrl != null && previousAvatarUrl != _avatarUrl) {
      Future.microtask(
        () => CachedNetworkImageProvider(
          apiImageUrl(previousAvatarUrl) ?? previousAvatarUrl,
        ).evict(),
      );
    }

    return previousFullName != _fullName ||
        previousAvatarUrl != _avatarUrl ||
        previousRating != _rating ||
        previousEmail != _email ||
        previousGender != _gender ||
        previousPhoneNumber != _phoneNumber ||
        previousCountryCode != _countryCode ||
        previousIsUpdated != _isUpdated ||
        previousDob != _dob ||
        previousEmergencyContact != _emergencyContact ||
        previousHouseNo != _houseNo ||
        previousStreet != _street ||
        previousCity != _city ||
        previousZipCode != _zipCode;
  }

  Future<void> savePersonalInformation({
    String? fullName,
    String? email,
    String? gender,
    String? phoneNumber,
    String? countryCode,
    String? localAvatarPath,
    String? dob,
    String? emergencyContact,
    String? houseNo,
    String? street,
    String? city,
    String? zipCode,
  }) async {
    final previousFullName = _fullName;
    final previousEmail = _email;
    final previousGender = _gender;
    final previousPhoneNumber = _phoneNumber;
    final previousCountryCode = _countryCode;
    final previousLocalAvatarPath = _localAvatarPath;
    final previousDob = _dob;
    final previousEmergencyContact = _emergencyContact;
    final previousHouseNo = _houseNo;
    final previousStreet = _street;
    final previousCity = _city;
    final previousZipCode = _zipCode;

    _fullName = _normalizedString(fullName);
    _email = _normalizedString(email);
    _gender = _normalizedString(gender);
    if (countryCode != null && phoneNumber != null) {
      _setPhoneFields(countryCode: countryCode, phoneNumber: phoneNumber);
    }
    _localAvatarPath = _normalizedString(localAvatarPath);
    _dob = _normalizedString(dob);
    _emergencyContact = _normalizedString(emergencyContact);
    _houseNo = _normalizedString(houseNo);
    _street = _normalizedString(street);
    _city = _normalizedString(city);
    _zipCode = _normalizedString(zipCode);

    final hasChanged =
        previousFullName != _fullName ||
        previousEmail != _email ||
        previousGender != _gender ||
        previousPhoneNumber != _phoneNumber ||
        previousCountryCode != _countryCode ||
        previousLocalAvatarPath != _localAvatarPath ||
        previousDob != _dob ||
        previousEmergencyContact != _emergencyContact ||
        previousHouseNo != _houseNo ||
        previousStreet != _street ||
        previousCity != _city ||
        previousZipCode != _zipCode;

    if (!hasChanged) return;
    await _persistProfileToPrefs();
    notifyListeners();
  }

  Future<void> setLocalAvatarPath(String? localPath) async {
    final normalizedLocalPath = _normalizedString(localPath);
    if (_localAvatarPath == normalizedLocalPath) return;
    _localAvatarPath = normalizedLocalPath;
    await _persistProfileToPrefs();
    notifyListeners();
  }

  Future<void> savePrivacySettings({
    required bool twoFactorEnabled,
    required bool marketingOptIn,
  }) async {
    final hasChanged =
        _twoFactorEnabled != twoFactorEnabled ||
        _marketingOptIn != marketingOptIn;
    if (!hasChanged) return;

    _twoFactorEnabled = twoFactorEnabled;
    _marketingOptIn = marketingOptIn;
    await _persistProfileToPrefs();
    notifyListeners();
  }

  Future<void> setTwoFactorEnabled(bool value) async {
    await savePrivacySettings(
      twoFactorEnabled: value,
      marketingOptIn: _marketingOptIn,
    );
  }

  Future<void> setMarketingOptIn(bool value) async {
    await savePrivacySettings(
      twoFactorEnabled: _twoFactorEnabled,
      marketingOptIn: value,
    );
  }

  bool _applyRequestProfileFallback(Map<String, dynamic> profileData) {
    final previousFullName = _fullName;
    final previousEmail = _email;
    final previousGender = _gender;

    final requestFullName = _normalizedString(profileData['full_name']);
    final requestEmail = _normalizedString(profileData['email']);
    final requestGender = _normalizedString(profileData['gender']);

    if (requestFullName != null) _fullName = requestFullName;
    if (requestEmail != null) _email = requestEmail;
    if (requestGender != null) _gender = requestGender;

    return previousFullName != _fullName ||
        previousEmail != _email ||
        previousGender != _gender;
  }

  bool _capturePhoneFromProfileRequest(Map<String, dynamic> profileData) {
    final hasPhoneData =
        profileData.containsKey('phone_number') ||
        profileData.containsKey('country_code');
    if (!hasPhoneData) return false;

    return _capturePhoneFromRawValue(
      profileData['phone_number']?.toString(),
      explicitCountryCode: profileData['country_code']?.toString(),
      fallbackCountryCode: _countryCode ?? _fallbackDial,
    );
  }

  Future<void> _persistIfNeeded(List<bool> changedFlags) async {
    if (changedFlags.any((flag) => flag)) {
      await _persistProfileToPrefs();
    }
  }

  Future<void> _handleSuccessfulProfileSync({
    required Map<String, dynamic>? response,
    required Map<String, dynamic> requestData,
  }) async {
    final profileUpdated = _applyProfileFromUserPayload(
      _extractUserPayload(response),
    );
    final requestFallbackUpdated = _applyRequestProfileFallback(requestData);
    final requestPhoneUpdated = _capturePhoneFromProfileRequest(requestData);
    await _persistIfNeeded([
      profileUpdated,
      requestFallbackUpdated,
      requestPhoneUpdated,
    ]);
  }

  Future<void> _handleSuccessfulOtpSync({
    required Map<String, dynamic>? response,
    required String phone,
  }) async {
    final profileUpdated = _applyProfileFromUserPayload(
      _extractUserPayload(response),
    );
    final phoneUpdated = _capturePhoneFromRawValue(
      phone,
      fallbackCountryCode: _fallbackDial,
    );
    await _persistIfNeeded([profileUpdated, phoneUpdated]);
    _market?.refreshForPhone(phone);
  }

  /// Sign in with email + password.
  ///
  /// Returns null on success, or an error CODE for the caller to render:
  ///   AUTH_MFA_REQUIRED  an operator must add a second factor
  ///   AUTH_MFA_INVALID   the code was wrong
  ///   anything else      one generic credential message
  Future<String?> loginWithEmail({
    required String email,
    required String password,
    String? mfaCode,
  }) async {
    _setLoading(true);
    _setError(null);

    final response = await _apiService.emailLogin(
      email: email.trim(),
      password: password,
      mfaCode: mfaCode,
    );

    if (response == null) {
      _setError(sgStringsNow().errNoConnection);
      _setLoading(false);
      return 'NETWORK';
    }

    final error = response['_error'];
    if (error is Map) {
      final code = (error['code'] ?? 'AUTH_FAILED').toString();
      final served = (error['message'] ?? '').toString().trim();
      _setError(switch (code) {
        'AUTH_MFA_REQUIRED' || 'AUTH_MFA_INVALID' =>
          served.isEmpty ? sgStringsNow().errCodeNotAccepted : served,
        'AUTH_INVALID_CREDENTIALS' => sgStringsNow().errInvalidLogin,
        'AUTH_EMAIL_UNVERIFIED' => sgStringsNow().errEmailUnverified,
        _ => served.isEmpty ? sgStringsNow().signInFailed : served,
      });
      _setLoading(false);
      return code;
    }

    // Same session handling as the OTP path, minus the phone capture: an
    // email login does not tell us a phone number, and inventing one would
    // overwrite whatever the profile already holds.
    GuestSession.instance.leave();
    final user = _extractUserPayload(response);
    final profileUpdated = _applyProfileFromUserPayload(user);
    await _persistIfNeeded([profileUpdated]);
    // 16 Nov: the account's own country, not this device's last one. A US
    // rider signing in by email was kept on the India config and told
    // "coming soon" in Boise. The phone path does the same via the number.
    final country = user?['market_country'];
    if (country is String && RegExp(r'^[A-Za-z]{2}$').hasMatch(country)) {
      _market?.refresh(country: country);
    } else {
      _market?.refreshForPhone(
        user == null ? null : _pickFirstString(user, ['phone_number', 'phone']),
      );
    }

    _setLoading(false);
    return null;
  }

  /// Ask for a reset link. Always reports success -- see the API comment.
  Future<bool> requestPasswordReset(String email) async {
    _setLoading(true);
    _setError(null);
    final ok = await _apiService.requestPasswordReset(email.trim());
    if (!ok) {
      _setError(sgStringsNow().errNoConnection);
    }
    _setLoading(false);
    return ok;
  }

  Future<Map<String, dynamic>?> requestOtp(String phone) async {
    _setLoading(true);
    _setError(null);
    final response = await _apiService.requestOtp(phone, 'rider');
    if (response == null) {
      _setError(sgStringsNow().errOtpRequest);
    }
    _setLoading(false);
    return response;
  }

  Future<bool> verifyOtp(String phone, String otp, String? deviceToken) async =>
      await signInWithCode(phone, otp, deviceToken) == SignInResult.signedIn;

  /// The proof the server gave for a number with no account (sign-in of an
  /// unknown number): the name step finishes sign-up with it, no second code.
  String? _signUpProof;
  String? get signUpProof => _signUpProof;

  /// `data.created` of the last successful /auth/login/: true when that
  /// request made the account (profile setup next), false for an existing
  /// one (home, or back to the kept booking). Null from a server that does
  /// not say.
  bool? _accountCreated;
  bool? get accountCreated => _accountCreated;

  /// The number sign-up already holds a session for. A retry of the details
  /// step (email in use, a refused password) must not log in again: the
  /// proof is spent by then.
  String? _signUpSessionPhone;

  /// Sign-up holds a session but the details step has not finished: the
  /// rider may not leave it without a name.
  bool get signUpSessionHeld => _signUpSessionPhone != null;

  /// Signs in with the SMS code. Never creates an account: an unknown number
  /// comes back as [SignInResult.noAccount] with [signUpProof] set (the
  /// server answers 404 AUTH_ACCOUNT_NOT_FOUND with a phone_proof).
  Future<SignInResult> signInWithCode(
    String phone,
    String otp,
    String? deviceToken,
  ) async {
    _setLoading(true);
    _setError(null);
    _signUpProof = null;
    _signUpSessionPhone = null;
    final response = await _apiService.verifyOtpAndLogin(
      phone,
      otp,
      deviceToken,
      intent: 'sign_in',
    );

    final result = await _sessionFrom(response, phone);
    if (result == SignInResult.failed) {
      _setError(sgStringsNow().errOtpInvalid);
    }
    _setLoading(false);
    return result;
  }

  /// Reads a /auth/login/ answer: a session, no account (keeps the proof),
  /// a driver's number, or a failure.
  Future<SignInResult> _sessionFrom(
    Map<String, dynamic>? response,
    String phone,
  ) async {
    if (response == null) return SignInResult.failed;
    final error = response['_error'];
    if (error is Map) {
      final code = error['code'];
      if (code == 'AUTH_ROLE_MISMATCH') {
        _setError(sgStringsNow().roleMismatchDriver);
        return SignInResult.roleMismatch;
      }
      if (code == 'AUTH_ACCOUNT_NOT_FOUND') {
        final data = response['data'];
        final proof = data is Map ? data['phone_proof'] : null;
        if (proof is String && proof.isNotEmpty) _signUpProof = proof;
        // Sign-in with a proof answers without data and leaves that proof
        // unspent: keep using the one already held.
        if (_signUpProof != null) return SignInResult.noAccount;
      }
      return SignInResult.failed;
    }
    final data = response['data'];
    final created = data is Map ? data['created'] : null;
    _accountCreated = created is bool ? created : null;
    // Signed in: no longer a guest, so profile setup and the rest may call
    // the signed-in endpoints.
    GuestSession.instance.leave();
    await _handleSuccessfulOtpSync(response: response, phone: phone);
    return SignInResult.signedIn;
  }

  /// Whether the last [completeSignUp] sent a verification link (false when
  /// the address was linked but the mail could not go out).
  bool _signUpVerificationSent = false;
  bool get signUpVerificationSent => _signUpVerificationSent;

  /// Finishes sign-up on a proved number: [fullName] and [email] (both
  /// required), and optionally a [password] to sign in with email later.
  ///
  /// `/auth/login/` intent sign_up with the proof. When that made the
  /// account (`created`): the name through PATCH /auth/update/, then the
  /// email through POST /auth/email/verify/request/ (links it and sends the
  /// verification link), then the password through POST
  /// /auth/password/change/ (no current password on a phone-only account)
  /// and a fresh email sign-in replacing the session the change revoked. An
  /// account that already existed keeps its own details.
  Future<SignUpResult> completeSignUp({
    required String phone,
    required String phoneProof,
    required String fullName,
    required String email,
    String? password,
    String? deviceToken,
  }) async {
    _setLoading(true);
    _setError(null);
    _signUpVerificationSent = false;
    try {
      if (_signUpSessionPhone != phone) {
        final response = await _apiService.loginWithProof(
          phoneNumber: phone,
          phoneProof: phoneProof,
          intent: 'sign_up',
          deviceToken: deviceToken,
        );
        final result = await _sessionFrom(response, phone);
        if (result == SignInResult.roleMismatch) {
          return SignUpResult.roleMismatch;
        }
        if (result != SignInResult.signedIn) return _signUpFailed(response);
        _signUpSessionPhone = phone;
        if (_accountCreated == false) {
          // The number had an account after all: signed in, details kept.
          _signUpSessionPhone = null;
          return SignUpResult.signedIn;
        }
      }

      final saved = await _apiService.saveSignUpDetails(fullName: fullName);
      if (!_ok(saved)) return _signUpFailed(saved);
      _fullName = fullName;
      _isUpdated = true;
      await _persistProfileToPrefs();
      notifyListeners();

      final mail = email.trim();
      final linked = await _apiService.requestEmailVerification(mail);
      final linkedCode = _codeOf(linked);
      // 503 EMAIL_NOT_SENT: the address is linked, only the mail failed.
      final mailFailed = linkedCode == 'EMAIL_NOT_SENT';
      if (!_ok(linked) && !mailFailed) {
        if (linkedCode == 'AUTH_EMAIL_IN_USE') {
          _setError(sgStringsNow().signUpEmailInUse);
          return SignUpResult.emailInUse;
        }
        if (linkedCode == 'AUTH_EMAIL_INVALID') {
          _setError(sgStringsNow().signUpEmailInvalid);
          return SignUpResult.emailInvalid;
        }
        return _signUpFailed(linked);
      }
      _signUpVerificationSent = !mailFailed;
      _email = mail;
      await _persistProfileToPrefs();
      notifyListeners();

      final pass = password ?? '';
      if (pass.isNotEmpty) {
        final set = await _apiService.setFirstPassword(pass);
        if (!_ok(set)) return _signUpFailed(set);
        // The password change revoked every refresh token, this one too.
        _setLoading(false);
        final failed = await loginWithEmail(email: mail, password: pass);
        _setLoading(true);
        if (failed != null) {
          // Never carry on with a revoked refresh token.
          await _apiService.clearSession();
          _signUpSessionPhone = null;
          _setError(sgStringsNow().passwordSetSignIn);
          return SignUpResult.signInWithEmail;
        }
        _setError(null);
      }
      _signUpSessionPhone = null;
      return SignUpResult.signedIn;
    } finally {
      _setLoading(false);
    }
  }

  static bool _ok(Map<String, dynamic>? r) {
    final status = r?['_status'];
    return status is int && status >= 200 && status < 300;
  }

  static String? _codeOf(Map<String, dynamic>? r) {
    final error = r?['_error'] ?? r?['error'];
    return error is Map ? error['code']?.toString() : null;
  }

  SignUpResult _signUpFailed(Map<String, dynamic>? response) {
    if (response == null) {
      _setError(sgStringsNow().errNoConnection);
      return SignUpResult.failed;
    }
    final error = response['_error'] ?? response['error'];
    final code = error is Map ? error['code']?.toString() ?? '' : '';
    if (code.startsWith('AUTH_PHONE_PROOF')) {
      _setError(sgStringsNow().signUpVerifyAgain);
      return SignUpResult.verifyAgain;
    }
    final message = error is Map ? error['message']?.toString() : null;
    _setError(
      (message != null && message.isNotEmpty)
          ? message
          : sgStringsNow().signUpFailed,
    );
    return SignUpResult.failed;
  }

  Future<bool> updateProfile(Map<String, dynamic> profileData) async {
    _setLoading(true);
    _setError(null);
    final response = await _apiService.updateProfile(
      profilePicPath: _localAvatarPath,
      fullName: profileData['full_name'] ?? '',
      email: profileData['email'] ?? '',
      gender: profileData['gender'] ?? '',
      dob: profileData['dob'] ?? '',
      emergencyContact: profileData['emergency_contact'] ?? '',
      houseNo: profileData['house_no'] ?? '',
      street: profileData['street'] ?? '',
      city: profileData['city'] ?? '',
      zipCode: profileData['zip_code'] ?? '',
      homeCity: profileData['home_city'] as String?,
    );

    if (response == null) {
      _setError(sgStringsNow().pfUpdateFailed);
      _setLoading(false);
      return false;
    }

    await _handleSuccessfulProfileSync(
      response: response,
      requestData: profileData,
    );

    _setLoading(false);
    return true;
  }

  /// The profile as the server has it now, with no spinner and no error on
  /// screen: home calls this on arrival, so a photo or name changed elsewhere
  /// shows without signing in again. A failure keeps what is stored.
  Future<void> refreshProfileQuietly() async {
    try {
      final response = await _apiService.getProfile();
      if (response == null) return;
      if (_applyProfileFromUserPayload(_extractUserPayload(response))) {
        await _persistProfileToPrefs();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Quiet profile refresh failed: $e');
    }
  }

  Future<bool> fetchProfile() async {
    _setLoading(true);
    _setError(null);
    final response = await _apiService.getProfile();

    if (response == null) {
      _setError(sgStringsNow().errProfileFetch);
      _setLoading(false);
      return false;
    }

    final profileUpdated = _applyProfileFromUserPayload(
      _extractUserPayload(response),
    );
    if (profileUpdated) {
      await _persistProfileToPrefs();
    }

    _setLoading(false);
    return true;
  }

  Future<void> logout() async {
    _setLoading(true);
    _setError(null);
    GuestSession.instance.leave();
    SessionEvents.emitSignedOut();
    _signUpSessionPhone = null;
    _signUpProof = null;
    _accountCreated = null;
    try {
      await _apiService.clearSession();
      await MarketHosts.instance.clear();
      _fullName = null;
      _avatarUrl = null;
      _rating = null;
      _email = null;
      _gender = null;
      _phoneNumber = null;
      _countryCode = null;
      _localAvatarPath = null;
      _dob = null;
      _emergencyContact = null;
      _houseNo = null;
      _street = null;
      _city = null;
      _zipCode = null;
      _twoFactorEnabled = true;
      _marketingOptIn = false;
      await _clearProfilePrefs();
    } catch (_) {
      _setError(sgStringsNow().errSessionClear);
    }

    _setLoading(false);
  }
}
