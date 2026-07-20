import SwiftUI

/// A thin circular progress ring used behind the hero countdown to show how far the current prayer
/// window has elapsed. Restrained: a faint track plus an accent arc, rounded caps. It renders the
/// same whether or not Reduce Motion is on (the value change is animated by the caller, not here).
struct ProgressArc: View {
    /// 0…1.
    var progress: Double
    var lineWidth: CGFloat = 6
    var tint: Color = NiyyahColor.accent

    var body: some View {
        ZStack {
            Circle()
                .stroke(NiyyahColor.hairline, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(progress, 1)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90)) // start at 12 o'clock
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    ProgressArc(progress: 0.4)
        .frame(width: 200, height: 200)
        .padding()
        .background(NiyyahColor.canvas)
}
