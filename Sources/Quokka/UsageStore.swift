import AppKit
import os
import Shared
import WidgetKit

extension Notification.Name {
    /// Posted when a widget is clicked (see `WidgetLink.refresh`).
    static let widgetRefreshRequested = Notification.Name("widgetRefreshRequested")
}

@MainActor
final class UsageStore: ObservableObject {
    @Published private(set) var usage: Usage?
    @Published private(set) var isRefreshing = false
    @Published private(set) var error: UsageError?

    @Published var intervalMinutes: Int {
        didSet {
            let clamped = min(max(intervalMinutes, Self.intervalRange.lowerBound), Self.intervalRange.upperBound)
            if clamped != intervalMinutes { intervalMinutes = clamped; return }
            defaults.set(intervalMinutes, forKey: Key.interval)
            schedule()
        }
    }

    @Published var autoRefreshDisabled: Bool {
        didSet {
            defaults.set(autoRefreshDisabled, forKey: Key.autoRefreshDisabled)
            schedule()
        }
    }

    static let intervalRange = 1...60

    private enum Key {
        static let interval = "intervalMinutes"
        static let autoRefreshDisabled = "autoRefreshDisabled"
        static let lastUsage = "lastUsage"
    }

    private let defaults = UserDefaults.standard
    private var timer: Timer?
    /// A refresh asked by the user: the widgets reload even if nothing changed.
    private var forceWidgetReload = false
    private var lastWidgetReload: Date?
    /// Widget reloads count against a daily budget, so reload only on change or every so often,
    /// well within `WidgetSnapshot.maxAge` so a running app never looks outdated.
    private static let widgetKeepAlive: TimeInterval = 30 * 60

    init() {
        intervalMinutes = defaults.object(forKey: Key.interval) as? Int ?? 5
        autoRefreshDisabled = defaults.bool(forKey: Key.autoRefreshDisabled)
        // Show the last known values right away, even with automatic refresh turned off.
        if let data = defaults.data(forKey: Key.lastUsage) {
            usage = try? JSONDecoder().decode(Usage.self, from: data)
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.autoRefreshDisabled else { return }
                self.refresh()
            }
        }

        NotificationCenter.default.addObserver(forName: .widgetRefreshRequested, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh(manual: true) }
        }

        schedule()
        if !autoRefreshDisabled { refresh() }
    }

    /// `manual`: asked by the user (popup button, widget click) rather than by the timer.
    func refresh(manual: Bool = false) {
        if manual {
            forceWidgetReload = true
            showRefreshingInWidgets()
        }
        guard !isRefreshing else { return }
        isRefreshing = true
        UsageFetcher.fetch { [weak self] result in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.isRefreshing = false
                switch result {
                case .success(let usage):
                    self.usage = usage
                    self.error = nil
                    if let data = try? JSONEncoder().encode(usage) {
                        self.defaults.set(data, forKey: Key.lastUsage)
                    }
                    self.publishToWidgets(force: self.forceWidgetReload)
                case .failure(let error):
                    self.error = error
                    if self.forceWidgetReload { self.clearRefreshingInWidgets() }
                }
                self.forceWidgetReload = false
            }
        }
    }

    /// The widgets show texts in the app's language: hand them the new one.
    func languageDidChange() {
        publishToWidgets(force: true)
    }

    private func publishToWidgets(force: Bool) {
        guard let usage else { return }
        let previous = WidgetSnapshot.load()
        let snapshot = WidgetSnapshot(usage: usage, updatedAt: Date(), language: Language.current)
        let changed = previous?.usage != snapshot.usage || previous?.language != snapshot.language
            || previous?.refreshingSince != nil
        let due = lastWidgetReload.map { Date().timeIntervalSince($0) >= Self.widgetKeepAlive } ?? true
        saveForWidgets(snapshot, reload: force || changed || due)
    }

    /// The widgets dim and say "Actualisation…" until the new quotas arrive.
    private func showRefreshingInWidgets() {
        guard var snapshot = WidgetSnapshot.load()
            ?? usage.map({ WidgetSnapshot(usage: $0, updatedAt: Date(), language: Language.current) })
        else { return }
        snapshot.refreshingSince = Date()
        saveForWidgets(snapshot, reload: true)
    }

    private func clearRefreshingInWidgets() {
        guard var snapshot = WidgetSnapshot.load(), snapshot.refreshingSince != nil else { return }
        snapshot.refreshingSince = nil
        saveForWidgets(snapshot, reload: true)
    }

    private func saveForWidgets(_ snapshot: WidgetSnapshot, reload: Bool) {
        do {
            try snapshot.save()
        } catch {
            Logger(subsystem: "io.github.cmtdrt.quokka", category: "widgets")
                .error("Couldn't save the widget data: \(error.localizedDescription, privacy: .public)")
            return
        }
        guard reload else { return }
        WidgetCenter.shared.reloadAllTimelines()
        lastWidgetReload = Date()
    }

    private func schedule() {
        timer?.invalidate()
        timer = nil
        guard !autoRefreshDisabled else { return }
        timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(intervalMinutes * 60), repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }
}

