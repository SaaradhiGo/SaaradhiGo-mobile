// Strings that used to be hard-coded English: they follow the chosen language.
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/core/market/market_config.dart';
import 'package:saaradhigo_rider/core/market/market_config_store.dart';
import 'package:saaradhigo_rider/core/vehicle_classes.dart';
import 'package:saaradhigo_rider/l10n/current_strings.dart';
import 'package:saaradhigo_rider/ui/home_widgets.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() async {
    await SgAppearance.instance.setLanguage('en');
  });

  Future<void> use(String lang) async {
    SharedPreferences.setMockInitialValues({SgAppearance.localeKey: lang});
    await SgAppearance.instance.restore();
  }

  test('English is unchanged', () async {
    await use('en');
    expect(vehicleClassName('sedan'), 'Sedan');
    expect(vehicleClassName('hatchback'), 'Mini');
    expect(durationLabel(24), '24 min');
    expect(durationLabel(65), '1 h 05 min');
    expect(
      MarketConfigStore.instance.current.displayDistance('12.3 km'),
      '12.3 km',
    );
    expect(
      const EmergencyConfig(
        number: '112',
        label: 'Emergency services',
      ).displayLabel,
      'Emergency services',
    );
  });

  test(
    'Telugu: class names, units, durations and the emergency label',
    () async {
      await use('te');
      expect(vehicleClassName('sedan'), 'సెడాన్');
      expect(vehicleClassName('auto'), 'ఆటో');
      expect(durationLabel(24), '24 నిమి');
      expect(
        MarketConfigStore.instance.current.displayDistance('12.3 km'),
        '12.3 కి.మీ',
      );
      expect(
        const EmergencyConfig(
          number: '112',
          label: 'Emergency services',
        ).displayLabel,
        'అత్యవసర సేవలు',
      );
      // A label the backend sent for this market is shown as sent.
      expect(
        const EmergencyConfig(number: '911', label: 'Police').displayLabel,
        'Police',
      );
      // An unknown class falls back to the server's own name.
      expect(vehicleClassName('car_xl'), 'Car XL');
      expect(genderLabel('Female'), 'స్త్రీ');
    },
  );
}
