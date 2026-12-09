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

    var isStale: Bool { snapshot.map { date >= $0.staleDate } ?? false }
}

/// The app reloads the widgets when the quotas change. The timeline only adds an entry
/// for the moment the data becomes outdated, in case the app is no longer running.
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
        var entries = [GaugeEntry(date: now, snapshot: snapshot)]
        if let snapshot, snapshot.staleDate > now {
            entries.append(GaugeEntry(date: snapshot.staleDate, snapshot: snapshot))
        }
        completion(Timeline(entries: entries, policy: .never))
    }
}

/// Gallery texts follow the language chosen in the app.
private var galleryLanguage: Language { WidgetSnapshot.load()?.language ?? .fr }

struct BarsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "GaugeBars", provider: GaugeProvider()) { entry in
            WidgetContainer(entry: entry) { BarsView(snapshot: $0, isStale: entry.isStale) }
        }
        .configurationDisplayName(galleryLanguage.t("Jauges", "Gauges"))
        .description(galleryLanguage.t("Session et semaine en barres. Clique pour rafraîchir.",
                                       "Session and week as bars. Click to refresh."))
        .supportedFamilies([.systemSmall])
    }
}

struct RingsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "GaugeRings", provider: GaugeProvider()) { entry in
            WidgetContainer(entry: entry) { RingsView(snapshot: $0, isStale: entry.isStale) }
        }
        .configurationDisplayName(galleryLanguage.t("Anneaux", "Rings"))
        .description(galleryLanguage.t("Session à l'intérieur, semaine à l'extérieur. Clique pour rafraîchir.",
                                       "Session inside, week outside. Click to refresh."))
        .supportedFamilies([.systemSmall])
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
        .containerBackground(.background, for: .widget)
    }
}
