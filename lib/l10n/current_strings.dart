import 'package:flutter/widgets.dart';

import '../ui/sg_appearance.dart';
import 'app_localizations.dart';

/// The strings in the rider's chosen language, for code that has no
/// BuildContext (service messages, notification text, static labels). Screens
/// that have a context should prefer `sgStrings(context)`.
AppLocalizations sgStringsNow() =>
    lookupAppLocalizations(Locale(SgAppearance.instance.language));

/// A stored gender value ("Male", "Female", "Other", "Prefer not to say") in the
/// rider's language. The stored value itself never changes.
String genderLabel(String value) {
  final l = sgStringsNow();
  switch (value.trim().toLowerCase()) {
    case 'male':
      return l.pfGenderMale;
    case 'female':
      return l.pfGenderFemale;
    case 'other':
      return l.pfGenderOther;
    case 'prefer not to say':
      return l.pfGenderNoSay;
  }
  return value;
}
