import '../services/api_service.dart';
import 'app_config.dart';

/// Profile photos come through the signed-in API, never a storage link
/// (24 Dec 2026, owner). The server hands out `/api/v1/auth/users/<id>/avatar/?v=…`
/// (or the same path on its own host); the image is loaded with the session's
/// bearer token, and the token is only ever sent to the API host.

/// The full URL to load for [raw]: a relative API path gets the API host;
/// anything else is returned as it is. Null for nothing.
String? apiImageUrl(String? raw, {String? baseUrl}) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return null;
  if (value.startsWith('/')) {
    final base = Uri.tryParse(baseUrl ?? AppConfig.baseUrl);
    if (base == null || !base.hasScheme || base.host.isEmpty) return null;
    return '${base.origin}$value';
  }
  return value;
}

/// The headers for loading [url]: the bearer token when [url] is on the API
/// host, otherwise none (a token never goes to another host).
Map<String, String>? apiImageHeaders(
  String? url, {
  String? baseUrl,
  String? token,
}) {
  if (url == null) return null;
  final target = Uri.tryParse(url);
  final base = Uri.tryParse(baseUrl ?? AppConfig.baseUrl);
  if (target == null || base == null || base.host.isEmpty) return null;
  if (target.scheme != base.scheme ||
      target.host != base.host ||
      target.port != base.port) {
    return null;
  }
  final bearer = token ?? ApiService().accessToken;
  if (bearer == null || bearer.isEmpty) return null;
  // The same map while the token is the same, so a rebuild does not reload the image.
  if (bearer != _lastToken) {
    _lastToken = bearer;
    _lastHeaders = {'Authorization': 'Bearer $bearer'};
  }
  return _lastHeaders;
}

String? _lastToken;
Map<String, String>? _lastHeaders;
