import SwiftUI

/// Original, lightweight geometric motifs — the app's visual signature. Deliberately abstract
/// (an eight-point star built from geometry; concentric dawn arcs) rather than literal mosque
/// silhouettes or gold filigree. Used at low opacity as quiet background texture, never as loud
/// decoration.

/// An eight-point star drawn as a 16-vertex polygon (outer points + inner notches). Rooted in
/// Islamic geometric tradition but reduced to pure geometry, so it reads as calm structure.
struct EightPointStar: Shape {
    /// Ratio of the inner (notch) radius to the outer (point) radius.
    var innerRatio: CGFloat = 0.62

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerRadius = min(rect.width, rect.height) / 2
        let innerRadius = outerRadius * innerRatio
        let points = 8

        var path = Path()
        for i in 0..<(points * 2) {
            let radius = i.isMultiple(of: 2) ? outerRadius : innerRadius
            // Start from the top; each step is half of a full point-to-point angle.
            let angle = (CGFloat(i) * .pi / CGFloat(points)) - .pi / 2
            let point = CGPoint(
                x: center.x + radius * cos(angle),
                y: center.y + radius * sin(angle)
            )
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

/// Three concentric arcs suggesting the arc of the day / the approaching dawn. Drawn as strokes.
struct DawnArcs: Shape {
    var count: Int = 3

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let base = min(rect.width, rect.height)
        let center = CGPoint(x: rect.midX, y: rect.maxY)
        for i in 0..<count {
            let radius = base * (0.4 + 0.28 * CGFloat(i))
            path.addArc(
                center: center,
                radius: radius,
                startAngle: .degrees(180),
                endAngle: .degrees(360),
                clockwise: false
            )
        }
        return path
    }
}

/// A very subtle corner motif used behind hero content. Respects Reduce Motion by simply being
/// static (it never animates), and stays under ~8% opacity so it never competes with text.
struct QuietMotif: View {
    var body: some View {
        EightPointStar()
            .stroke(NiyyahColor.accent.opacity(0.10), lineWidth: 1.2)
            .frame(width: 140, height: 140)
            .accessibilityHidden(true)
    }
}

#Preview("Motifs") {
    VStack(spacing: 40) {
        EightPointStar().stroke(NiyyahColor.accent, lineWidth: 1.5).frame(width: 120, height: 120)
        DawnArcs().stroke(NiyyahColor.brass, lineWidth: 1.5).frame(width: 160, height: 90)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(NiyyahColor.canvas)
}
