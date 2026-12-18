/// A vehicle colour as people read it: stored lower-case ("silver"), shown
/// "Silver"; each word of "dark grey" is capitalised. Empty stays empty.
String capitaliseColour(String? raw) => (raw ?? '')
    .trim()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
    .join(' ');
