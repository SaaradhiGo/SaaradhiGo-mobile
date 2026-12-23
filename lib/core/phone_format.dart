/// Display formatting for an E.164 phone number. Display only: never send the
/// result to the server.
///
/// +12085550171 -> +1 (208) 555-0171, +919704464007 -> +91 97044 64007.
/// Anything else (other country, wrong length, no plus) comes back unchanged.
String formatPhoneForDisplay(String e164) {
  final raw = e164.trim();
  final us = RegExp(r'^\+1(\d{3})(\d{3})(\d{4})$').firstMatch(raw);
  if (us != null) return '+1 (${us[1]}) ${us[2]}-${us[3]}';
  final inn = RegExp(r'^\+91(\d{5})(\d{5})$').firstMatch(raw);
  if (inn != null) return '+91 ${inn[1]} ${inn[2]}';
  return e164;
}
