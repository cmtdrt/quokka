import Foundation

/// What the app hands over to the widgets.
///
/// The widget extension is sandboxed and can't run `claude`, so the app writes the last quotas
/// to a JSON file that the extension may read (see Resources/Widgets/GaugeWidgets.entitlements).
public struct WidgetSnapshot: Codable, Equatable {
    public var usage: Usage
    public var updatedAt: Date
    public var language: Language

    /// Past this age the widgets show the data as outdated (app quit, network down…).
    public static let maxAge: TimeInterval = 60 * 60

    public init(usage: Usage, updatedAt: Date, language: Language) {
        self.usage = usage
        self.updatedAt = updatedAt
        self.language = language
    }

    public var staleDate: Date { updatedAt.addingTimeInterval(Self.maxAge) }

    /// Must match the path allowed in Resources/Widgets/GaugeWidgets.entitlements.
    public static var fileURL: URL {
        // In the sandbox, NSHomeDirectory() is the extension's container: use the real home.
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home)
            .appendingPathComponent("Library/Application Support/io.github.cmtdrt.claude-code-gauge/widget.json")
    }

    public static func load() -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    public func save() throws {
        let url = Self.fileURL
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}

public enum WidgetLink {
    public static let scheme = "claudecodegauge"
    /// Opened when a widget is clicked: the app refreshes the quotas.
    public static let refresh = URL(string: "\(scheme)://refresh")!
}
