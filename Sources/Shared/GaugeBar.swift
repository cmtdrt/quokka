import SwiftUI

extension Level {
    public var color: Color {
        switch self {
        case .normal: return .primary
        case .warning: return .orange
        case .critical: return .red
        }
    }
}

/// Horizontal gauge used by the popup and the "Gauges" widget.
public struct GaugeBar: View {
    let percent: Int?

    public init(percent: Int?) {
        self.percent = percent
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Color.primary.opacity(0.12))
                if let percent, percent > 0 {
                    Rectangle()
                        .fill(Level(percent: percent).color)
                        .frame(width: geo.size.width * CGFloat(min(percent, 100)) / 100)
                }
            }
            .clipShape(Capsule())
        }
    }
}
