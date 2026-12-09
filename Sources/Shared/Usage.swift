import Foundation

public struct Usage: Codable, Equatable {
    public struct Window: Codable, Equatable {
        public var percent: Int
        public var resetsAt: Date?

        public init(percent: Int, resetsAt: Date?) {
            self.percent = percent
            self.resetsAt = resetsAt
        }
    }

    public var session: Window
    public var week: Window

    public init(session: Window, week: Window) {
        self.session = session
        self.week = week
    }
}

/// Gauge color rule shared by the menu bar icon, the popup and the widgets.
public enum Level {
    case normal, warning, critical

    public init(percent: Int) {
        switch percent {
        case 90...: self = .critical
        case 70...: self = .warning
        default: self = .normal
        }
    }
}

/// When a quota resets, in the chosen language.
public enum ResetText {
    /// "Remise à zéro aujourd'hui à 14:30" / "Resets Fri, Dec 12 at 12:59 PM".
    public static func full(_ date: Date, language: Language) -> String {
        let time = date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: language.locale))
        if Calendar.current.isDateInToday(date) {
            return language.t("Remise à zéro aujourd'hui à \(time)", "Resets today at \(time)")
        }
        let day = date.formatted(Date.FormatStyle(locale: language.locale).weekday(.abbreviated).day().month(.abbreviated))
        return language.t("Remise à zéro \(day) à \(time)", "Resets \(day) at \(time)")
    }

    /// "Remise à zéro à 14:30" today, "Remise à zéro sam. 10:25" another day: fits a small widget.
    public static func compact(_ date: Date, language: Language) -> String {
        let time = date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: language.locale))
        if Calendar.current.isDateInToday(date) {
            return language.t("Remise à zéro à \(time)", "Resets at \(time)")
        }
        let day = date.formatted(Date.FormatStyle(locale: language.locale).weekday(.abbreviated))
        return language.t("Remise à zéro \(day) \(time)", "Resets \(day) \(time)")
    }
}
