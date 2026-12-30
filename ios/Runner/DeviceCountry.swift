import CoreTelephony
import Foundation

/// Sign-in country hints (+91 or +1; the user can change it). iOS cannot read the SIM, so the
/// device's Region setting answers first; the carrier country is "--" (unknown) on iOS 16.4+.
enum DeviceCountry {
  static func region() -> String? {
    let code: String?
    if #available(iOS 16, *) {
      code = Locale.current.region?.identifier
    } else {
      code = Locale.current.regionCode
    }
    guard let c = code, c.count == 2 else { return nil }
    return c.lowercased()
  }

  static func network() -> String? {
    let providers = CTTelephonyNetworkInfo().serviceSubscriberCellularProviders ?? [:]
    let codes = providers.values.compactMap { $0.isoCountryCode }
    return codes.first { $0.count == 2 && $0 != "--" }?.lowercased()
  }
}
