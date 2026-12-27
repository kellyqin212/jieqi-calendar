import Foundation
import JieqiCore

/// 法定节假日地区。选择写在本机 UserDefaults，默认跟随系统地区。
@MainActor
final class HolidaySettings: ObservableObject {
    @Published var preference: HolidayRegionPreference {
        didSet {
            defaults.set(preference.rawValue, forKey: HolidayRegionPreference.storageKey)
        }
    }

    private let defaults: UserDefaults
    private let locale: Locale

    init(defaults: UserDefaults = .standard, locale: Locale = .current) {
        self.defaults = defaults
        self.locale = locale
        if let raw = defaults.string(forKey: HolidayRegionPreference.storageKey),
           let stored = HolidayRegionPreference(rawValue: raw) {
            preference = stored
        } else {
            preference = .automatic
        }
    }

    var resolvedRegion: HolidayRegion {
        HolidayRegionResolver.resolve(preference: preference, locale: locale)
    }

    var systemRegionTitle: String {
        HolidayRegionResolver.region(
            forSystemIdentifier: HolidayRegionResolver.systemRegionIdentifier(locale: locale)
        ).title
    }
}
