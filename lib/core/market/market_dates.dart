/// The one place trip dates are worded. US trips read month-first with a
/// 12-hour clock ("Sat, Nov 14", "Nov 14, 2026", "7:30 PM"); India keeps its
/// day-first wording ("Sat, 14 Nov", "14 Nov 2026"). Do not scatter
/// `DateFormat` patterns for trips: add a method here.
library;

import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

bool _tzReady = false;

/// [instant] as the wall clock read where the trip happened ([zone], an IANA
/// name such as America/Boise), not on the phone. Unknown zone: the phone's.
DateTime inTripZone(DateTime instant, String? zone) {
  if (zone == null || zone.isEmpty) return instant.toLocal();
  if (!_tzReady) {
    tzdata.initializeTimeZones();
    _tzReady = true;
  }
  try {
    final t = tz.TZDateTime.from(instant, tz.getLocation(zone));
    return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
  } catch (_) {
    return instant.toLocal();
  }
}

/// The zone to read a trip in: its own IANA name, else Asia/Kolkata for an
/// INR trip, else null (the phone's).
String? tripZoneFor({String? timezone, String? currency}) {
  if (timezone != null && timezone.isNotEmpty) return timezone;
  return (currency ?? '').toUpperCase() == 'INR' ? 'Asia/Kolkata' : null;
}

/// "IST", "MST": the zone's abbreviation at [instant]. Unknown zone: the
/// phone's own abbreviation.
String zoneLabel(DateTime instant, String? zone) {
  if (zone != null && zone.isNotEmpty) {
    if (!_tzReady) {
      tzdata.initializeTimeZones();
      _tzReady = true;
    }
    try {
      return tz.TZDateTime.from(instant, tz.getLocation(zone)).timeZoneName;
    } catch (_) {}
  }
  return instant.toLocal().timeZoneName;
}

class MarketDates {
  const MarketDates({required this.isUs, this.language});

  final bool isUs;

  /// The app language for month and weekday names; null means the app's
  /// current one ([appLanguage]). Spanish reads day-first with Spanish names
  /// ("sáb, 14 nov", "14 nov 2026", "7:30 p. m."); the other languages keep
  /// the market wording above.
  final String? language;

  /// The app's language, kept in step by SgAppearance.
  static String appLanguage = 'en';

  bool get _es => (language ?? appLanguage) == 'es';

  DateFormat _f(String pattern, String esPattern) {
    if (!_es) return DateFormat(pattern);
    try {
      return DateFormat(esPattern, 'es');
    } catch (_) {
      // Spanish date names not loaded (main loads them before the first
      // frame): the market wording rather than a crash.
      return DateFormat(pattern);
    }
  }

  /// A trip is US when its currency is USD or its timezone is `America/...`.
  factory MarketDates.forTrip({String? currency, String? timezone}) =>
      MarketDates(
        isUs:
            (currency ?? '').toUpperCase() == 'USD' ||
            (timezone ?? '').startsWith('America/'),
      );

  /// "Sat, Nov 14" / "Sat, 14 Nov".
  String weekdayDay(DateTime d) =>
      _f(isUs ? 'EEE, MMM d' : 'EEE, d MMM', 'EEE, d MMM').format(d);

  /// "Nov 14, 2026" / "14 Nov 2026".
  String date(DateTime d) =>
      _f(isUs ? 'MMM d, yyyy' : 'd MMM yyyy', 'd MMM yyyy').format(d);

  /// "7:30 PM" in both markets (India's existing `h:mm a`).
  String time(DateTime d) => _f('h:mm a', 'h:mm a').format(d);

  /// A history row's date line: "Nov 14, 7:30 PM" / "14 Nov, 7:30 PM".
  String shortDateTime(DateTime d) =>
      _f(isUs ? 'MMM d, h:mm a' : 'd MMM, h:mm a', 'd MMM, h:mm a').format(d);

  /// The website's full stamp, in the trip's own zone and never the phone's:
  /// "16 Nov 2026, 9:37 PM IST" / "Nov 16, 2026, 9:37 PM MST".
  String stamp(DateTime instant, String? zone) {
    final z = inTripZone(instant, zone);
    return '${date(z)}, ${time(z)} ${zoneLabel(instant, zone)}';
  }

  /// "9:37 PM IST": the clock with its zone, in the trip's zone.
  String clockStamp(DateTime instant, String? zone) =>
      '${time(inTripZone(instant, zone))} ${zoneLabel(instant, zone)}';

  /// The history list's month heading: "November 2026".
  String monthYear(DateTime d) => _f('MMMM yyyy', "MMMM 'de' yyyy").format(d);
}
