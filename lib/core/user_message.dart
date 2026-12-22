/// What a person is shown when a request fails. Never raw exception text.
///
/// The server's error envelope is
/// `{"status":"error","error":{"code","message","details":{"field","issue"}}}`.
/// A field error goes to the form field when the screen has that field;
/// otherwise the server's own (user-facing) `message`; otherwise the plain
/// translated [fallback] the caller passes in.
class UserMessage {
  const UserMessage({this.field, required this.text});

  /// The form field the message belongs to, or null for a general message.
  final String? field;
  final String text;

  /// Builds the message from a decoded response body (or a bare `error` map).
  /// [fields] are the names of the fields the screen can show errors on.
  factory UserMessage.fromBody(
    Object? body, {
    required String fallback,
    Set<String> fields = const {},
  }) {
    Object? err = body;
    if (err is Map && err['error'] != null) err = err['error'];
    if (err is! Map) return UserMessage(text: fallback);
    final message = _clean(err['message']);
    final details = err['details'];
    if (details is Map) {
      final field = _clean(details['field']);
      final issue = _clean(details['issue']);
      if (field != null && fields.contains(field)) {
        return UserMessage(field: field, text: issue ?? message ?? fallback);
      }
    }
    return UserMessage(text: message ?? fallback);
  }

  /// For a caught exception: its text is never shown.
  factory UserMessage.fromException(
    Object? error, {
    required String fallback,
  }) => UserMessage(text: fallback);

  /// Text that looks like an exception dump or a code, not a sentence.
  static String? _clean(Object? v) {
    if (v == null) return null;
    final s = v.toString().trim();
    if (s.isEmpty) return null;
    if (looksRaw(s)) return null;
    return s;
  }

  /// True for text a person should never read: exception class names,
  /// stack-ish dumps, Dart/HTTP library errors.
  static bool looksRaw(String s) {
    return RegExp(
      r'(Exception|DioException|SocketException|TimeoutException|FormatException|'
      r'Instance of|StatusCode|XMLHttpRequest|ClientException|HandshakeException|'
      r'type .* is not a subtype|NoSuchMethod|Null check)',
    ).hasMatch(s);
  }
}
