import Foundation

/// UI language, stored in UserDefaults (French by default).
public enum Language: String, CaseIterable, Identifiable, Codable {
    case fr, en

    public static let storageKey = "language"

    /// The language chosen in the app. Widgets get it from `WidgetSnapshot` instead.
    public static var current: Language {
        Language(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .fr
    }

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .fr: return "Français"
        case .en: return "English"
        }
    }

    public var locale: Locale {
        Locale(identifier: self == .fr ? "fr_FR" : "en_US")
    }

    public func t(_ fr: String, _ en: String) -> String {
        self == .en ? en : fr
    }
}

/// Shortcut for use outside views: `tr("Bonjour", "Hello")`.
public func tr(_ fr: String, _ en: String) -> String {
    Language.current.t(fr, en)
}
