import Foundation

/// 法定节假日所依据的地区。`none` 只按普通周末分色。
public enum HolidayRegion: String, Equatable, CaseIterable, Identifiable {
    case mainland
    case hongKong
    case taiwan
    case unitedStates
    case singapore
    case none

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .mainland: return "中国大陆"
        case .hongKong: return "中国香港"
        case .taiwan: return "中国台湾"
        case .unitedStates: return "美国"
        case .singapore: return "新加坡"
        case .none: return "不显示法定节假日"
        }
    }

    /// 月历顶部按钮用的短名。关掉法定节假日时写成「不显示假日」。
    public var compactTitle: String {
        switch self {
        case .none: return "不显示假日"
        default: return title
        }
    }
}

/// 「关于」页里保存的选择。默认跟随系统地区。
public enum HolidayRegionPreference: String, Equatable, CaseIterable, Identifiable {
    case automatic
    case mainland
    case hongKong
    case taiwan
    case unitedStates
    case singapore
    case hidden

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .automatic: return "自动（跟随系统）"
        case .mainland: return "中国大陆"
        case .hongKong: return "中国香港"
        case .taiwan: return "中国台湾"
        case .unitedStates: return "美国"
        case .singapore: return "新加坡"
        case .hidden: return "不显示法定节假日"
        }
    }

    public static let storageKey = "suishi.holidayRegionPreference"
}

/// 纯本地判断地区。不读定位，也不访问网络。
public enum HolidayRegionResolver {
    /// 优先 `Locale.region.identifier`，旧系统再回退到 `regionCode`。
    public static func systemRegionIdentifier(locale: Locale = .current) -> String? {
        if #available(iOS 16.0, macOS 13.0, *) {
            if let identifier = locale.region?.identifier, !identifier.isEmpty {
                return identifier.uppercased()
            }
        }
        if let identifier = locale.regionCode, !identifier.isEmpty {
            return identifier.uppercased()
        }
        return nil
    }

    public static func region(forSystemIdentifier identifier: String?) -> HolidayRegion {
        switch identifier?.uppercased() {
        case "CN": return .mainland
        case "HK": return .hongKong
        case "TW": return .taiwan
        case "US": return .unitedStates
        case "SG": return .singapore
        default: return .none
        }
    }

    public static func resolve(
        preference: HolidayRegionPreference,
        systemIdentifier: String?
    ) -> HolidayRegion {
        switch preference {
        case .automatic:
            return region(forSystemIdentifier: systemIdentifier)
        case .mainland:
            return .mainland
        case .hongKong:
            return .hongKong
        case .taiwan:
            return .taiwan
        case .unitedStates:
            return .unitedStates
        case .singapore:
            return .singapore
        case .hidden:
            return .none
        }
    }

    public static func resolve(
        preference: HolidayRegionPreference,
        locale: Locale = .current
    ) -> HolidayRegion {
        resolve(preference: preference, systemIdentifier: systemRegionIdentifier(locale: locale))
    }
}
