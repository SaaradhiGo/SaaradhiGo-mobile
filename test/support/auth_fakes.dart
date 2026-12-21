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
  Future<Map<String, dynamic>?> registerWithEmail({
    required String fullName,
    required String phoneNumber,
    required String phoneProof,
    required String email,
    required String password,
    String? country,
  }) async => null;
}
