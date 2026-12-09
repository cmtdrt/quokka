import Shared
import SwiftUI

/// What the widget is showing, besides the quotas themselves.
enum DisplayState {
    case fresh
    /// A refresh asked by the user is running.
    case refreshing
    /// The data is older than `WidgetSnapshot.maxAge`.
    case stale
}

private let changeAnimation = Animation.smooth(duration: 0.6)

/// "Gauges" widget: session and week as two bars, like the menu bar icon.
struct BarsView: View {
    let snapshot: WidgetSnapshot
    let state: DisplayState

    private var language: Language { snapshot.language }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                row(language.t("Session", "Session"), window: snapshot.usage.session)
                Spacer(minLength: 6)
                row(language.t("Semaine", "Week"), window: snapshot.usage.week)
            }
            .opacity(state == .refreshing ? 0.35 : 1)
            switch state {
            case .fresh:
                EmptyView()
            case .refreshing:
                Spacer(minLength: 6)
                RefreshingLabel(language: language)
                    .transition(.opacity)
            case .stale:
                Spacer(minLength: 6)
                StaleLabel(snapshot: snapshot)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .animation(changeAnimation, value: state)
    }

    private func row(_ title: String, window: Usage.Window) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                PercentText(percent: window.percent, language: language)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(Level(percent: window.percent).color)
            }
            GaugeBar(percent: window.percent)
                .frame(height: 8)
                .opacity(state == .stale ? 0.4 : 1)
                .animation(changeAnimation, value: window.percent)
            if let reset = window.resetsAt {
                Text(ResetText.compact(reset, language: language))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }
}

/// "Rings" widget: the week around the session, like activity rings.
struct RingsView: View {
    let snapshot: WidgetSnapshot
    let state: DisplayState

    private var language: Language { snapshot.language }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let line = size * 0.11
            let gap = size * 0.03
            ZStack {
                Group {
                    Ring(percent: snapshot.usage.week.percent, lineWidth: line)
                        .frame(width: size, height: size)
                    Ring(percent: snapshot.usage.session.percent, lineWidth: line)
                        .frame(width: size - 2 * (line + gap), height: size - 2 * (line + gap))
                }
                .opacity(state == .fresh ? 1 : 0.35)
                if state == .refreshing {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: size * 0.16, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .transition(.opacity.combined(with: .scale(scale: 0.6)))
                } else {
                    VStack(spacing: 1) {
                        centerRow("clock", percent: snapshot.usage.session.percent)
                        centerRow("calendar", percent: snapshot.usage.week.percent)
                    }
                    .font(.system(size: size * 0.09, weight: .semibold, design: .rounded))
                    .opacity(state == .stale ? 0.4 : 1)
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .overlay(alignment: .bottomTrailing) {
            if state == .stale {
                Image(systemName: "clock.badge.exclamationmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .animation(changeAnimation, value: state)
        .animation(changeAnimation, value: snapshot.usage)
    }

    private func centerRow(_ symbol: String, percent: Int) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
            PercentText(percent: percent, language: language)
                .foregroundStyle(Level(percent: percent).color)
        }
    }
}

struct Ring: View {
    let percent: Int
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.12), lineWidth: lineWidth)
            if percent > 0 {
                Circle()
                    .trim(from: 0, to: CGFloat(min(percent, 100)) / 100)
                    .stroke(Level(percent: percent).color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .padding(lineWidth / 2)
    }
}

/// Shown when the app hasn't written anything yet.
struct NoDataView: View {
    let language: Language

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "gauge.with.dots.needle.33percent")
                .font(.system(size: 26))
                .foregroundStyle(.secondary)
            Text(language.t("Ouvre Quokka pour afficher tes quotas Claude Code.",
                            "Open Quokka to show your Claude Code quotas."))
                .font(.system(size: 11))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// "Mis à jour à 14:05": the data is older than `WidgetSnapshot.maxAge`.
struct StaleLabel: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        let language = snapshot.language
        let date = snapshot.updatedAt
        let text: String
        if Calendar.current.isDateInToday(date) {
            let time = date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: language.locale))
            text = language.t("Mis à jour à \(time)", "Updated at \(time)")
        } else {
            let day = date.formatted(Date.FormatStyle(locale: language.locale).day().month(.abbreviated))
            text = language.t("Mis à jour le \(day)", "Updated \(day)")
        }
        return Label(text, systemImage: "clock.badge.exclamationmark")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.secondary)
            .labelStyle(CompactLabelStyle())
    }
}

struct RefreshingLabel: View {
    let language: Language

    var body: some View {
        Label(language.t("Actualisation…", "Refreshing…"), systemImage: "arrow.clockwise")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.secondary)
            .labelStyle(CompactLabelStyle())
    }
}

struct PercentText: View {
    let percent: Int
    let language: Language

    var body: some View {
        Text(language.t("\(percent) %", "\(percent)%"))
            .monospacedDigit()
            .contentTransition(.numericText(value: Double(percent)))
            .lineLimit(1)
    }
}

private struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) {
            configuration.icon
            configuration.title
        }
        .lineLimit(1)
    }
}

extension WidgetSnapshot {
    /// Shown in the widget gallery before the app has written real data.
    static var sample: WidgetSnapshot {
        let now = Date()
        return WidgetSnapshot(
            usage: Usage(
                session: .init(percent: 42, resetsAt: now.addingTimeInterval(2 * 3600)),
                week: .init(percent: 76, resetsAt: now.addingTimeInterval(3 * 86_400))
            ),
            updatedAt: now,
            language: .fr
        )
    }
}
