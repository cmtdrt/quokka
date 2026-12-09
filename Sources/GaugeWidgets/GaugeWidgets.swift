import Shared
import SwiftUI
import WidgetKit

@main
struct GaugeWidgets: WidgetBundle {
    var body: some Widget {
        BarsWidget()
        RingsWidget()
    }
}

struct GaugeEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?

    var state: DisplayState {
        guard let snapshot else { return .fresh }
        if snapshot.isRefreshing(at: date) { return .refreshing }
        return date >= snapshot.staleDate ? .stale : .fresh
    }
}

/// The app reloads the widgets when the quotas change. The timeline only adds entries for
/// the moments the state changes on its own: a refresh that never ended, outdated data.
struct GaugeProvider: TimelineProvider {
    func placeholder(in context: Context) -> GaugeEntry {
        GaugeEntry(date: Date(), snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (GaugeEntry) -> Void) {
        let snapshot = WidgetSnapshot.load()
        completion(GaugeEntry(date: Date(), snapshot: snapshot ?? (context.isPreview ? .sample : nil)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GaugeEntry>) -> Void) {
        let now = Date()
        let snapshot = WidgetSnapshot.load()
        let changes = [snapshot?.refreshEndDate, snapshot?.staleDate].compactMap { $0 }.filter { $0 > now }.sorted()
        let entries = ([now] + changes).map { GaugeEntry(date: $0, snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .never))
    }
}

/// Gallery texts follow the language chosen in the app.
private var galleryLanguage: Language { WidgetSnapshot.load()?.language ?? .fr }

struct BarsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "GaugeBars", provider: GaugeProvider()) { entry in
            WidgetContainer(entry: entry) { BarsView(snapshot: $0, state: entry.state) }
        }
        .configurationDisplayName(galleryLanguage.t("Jauges", "Gauges"))
        .description(galleryLanguage.t("Session et semaine en barres. Clique pour rafraîchir.",
                                       "Session and week as bars. Click to refresh."))
        .supportedFamilies([.systemSmall])
        .systemTranslucentBackground()
    }
}

struct RingsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "GaugeRings", provider: GaugeProvider()) { entry in
            WidgetContainer(entry: entry) { RingsView(snapshot: $0, state: entry.state) }
        }
        .configurationDisplayName(galleryLanguage.t("Anneaux", "Rings"))
        .description(galleryLanguage.t("Session à l'intérieur, semaine à l'extérieur. Clique pour rafraîchir.",
                                       "Session inside, week outside. Click to refresh."))
        .supportedFamilies([.systemSmall])
        .systemTranslucentBackground()
    }
}

/// Common frame: background, click to refresh, and the empty state.
private struct WidgetContainer<Content: View>: View {
    let entry: GaugeEntry
    @ViewBuilder let content: (WidgetSnapshot) -> Content

    var body: some View {
        Group {
            if let snapshot = entry.snapshot {
                content(snapshot)
            } else {
                NoDataView(language: galleryLanguage)
            }
        }
        .widgetURL(WidgetLink.refresh)
        // Empty: with systemTranslucentBackground() the system draws the background, like Apple's widgets.
        .containerBackground(for: .widget) { Color.clear }
    }
}

extension WidgetConfiguration {
    /// The translucent background of Apple's own widgets on the desktop (Batteries, Clock…),
    /// instead of an opaque one. Uses private WidgetKit API, only available in builds made by
    /// scripts/build.sh (see scripts/WidgetKit-SPI.swiftinterface).
    @MainActor
    func systemTranslucentBackground() -> some WidgetConfiguration {
        #if QUOKKA_WIDGETKIT_SPI
        // 2 is the value Apple's widgets declare (preferredBackgroundStyle in chronod's widget descriptors).
        preferredBackgroundStyle(WidgetBackgroundStyle(rawValue: 2) ?? .transparent)
        #else
        self
        #endif
    }
}
