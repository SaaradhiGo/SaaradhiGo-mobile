/// Sign-up calls for AuthApiClient fakes that never sign anyone up.
library;

import 'package:saaradhigo_rider/services/api_service.dart';

mixin NoSignUpApi implements AuthApiClient {
  @override
  Future<Map<String, dynamic>?> loginWithProof({
    required String phoneNumber,
    required String phoneProof,
    required String intent,
    String? deviceToken,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> saveSignUpDetails({
    required String fullName,
    String? email,
  }) async => null;

  @override
  Future<Map<String, dynamic>?> setFirstPassword(String newPassword) async =>
      null;

  @override
  Future<Map<String, dynamic>?> requestEmailVerification(String email) async =>
      null;
}
