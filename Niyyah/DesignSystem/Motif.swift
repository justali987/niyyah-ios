import SwiftUI

/// Original, lightweight geometric motifs — the app's visual signature. Deliberately abstract (an
/// eight-point star built from geometry; concentric dawn arcs; a crescent as two subtracted circles;
/// a single-line pointed-arch silhouette) rather than literal mosque illustrations or gold filigree.
/// Used at low opacity as quiet texture — often paired with `GlowBehind`'s soft radial wash for a
/// touch of warmth — never as loud decoration.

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

/// The eight-point star as the Today/Qibla design handoff draws it: two rounded squares, one rotated
/// 45°, stroked rather than filled. Softer and airier than `EightPointStar`'s sharp 16-vertex polygon,
/// which is why the handoff uses this form at large sizes (the countdown dial, the qibla needle tip)
/// while the polygon still suits small solid marks.
struct EightPointStarOutline: View {
    var lineWidth: CGFloat = 2
    var cornerRadius: CGFloat = 36
    var tint: Color = NiyyahColor.starOutline

    var body: some View {
        ZStack {
            square
            square.rotationEffect(.degrees(45))
        }
        .accessibilityHidden(true)
    }

    private var square: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .strokeBorder(tint, lineWidth: lineWidth)
    }
}

/// A crescent moon — drawn as one circle minus an offset second circle, not a literal illustration.
/// The lunar crescent is one of Islam's most immediate visual associations (the Hijri calendar,
/// Ramadan's start/end by moon sighting), so it's used where that association is actually relevant
/// rather than as generic decoration.
struct Crescent: Shape {
    /// How far the subtracted circle is offset, as a fraction of the outer radius — controls how
    /// "thick" the crescent reads. Larger = thinner crescent.
    var offsetRatio: CGFloat = 0.34
    /// The subtracted circle's radius as a fraction of the outer radius.
    var innerRatio: CGFloat = 0.86

    func path(in rect: CGRect) -> Path {
        let outerRadius = min(rect.width, rect.height) / 2
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = Path(ellipseIn: CGRect(
            x: center.x - outerRadius, y: center.y - outerRadius,
            width: outerRadius * 2, height: outerRadius * 2
        ))
        let innerRadius = outerRadius * innerRatio
        let innerCenter = CGPoint(x: center.x + outerRadius * offsetRatio, y: center.y)
        let inner = Path(ellipseIn: CGRect(
            x: innerCenter.x - innerRadius, y: innerCenter.y - innerRadius,
            width: innerRadius * 2, height: innerRadius * 2
        ))
        return outer.subtracting(inner)
    }
}

/// A pointed (two-centered) arch outline — the silhouette at the heart of mihrab and mosque-doorway
/// architecture, reduced to a single quiet line rather than an ornamented illustration. Open at the
/// bottom, meant to be stroked as a faint background line, not filled.
struct ArchMotif: Shape {
    func path(in rect: CGRect) -> Path {
        let archHeight = rect.height * 0.62
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + archHeight))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + archHeight), control: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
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

/// A soft radial wash behind a symbol — reads as gentle warmth/light rather than a flat icon
/// background. Reused wherever a hero symbol (the star, a crescent) needs a touch more presence
/// without introducing a new colour: it's built entirely from the given `tint` at low opacity.
struct GlowBehind<Symbol: View>: View {
    var tint: Color = NiyyahColor.accent
    var diameter: CGFloat = 160
    @ViewBuilder var symbol: Symbol

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(
                    colors: [tint.opacity(0.16), tint.opacity(0)],
                    center: .center, startRadius: 0, endRadius: diameter / 2
                ))
                .frame(width: diameter, height: diameter)
            symbol
        }
        .accessibilityHidden(true)
    }
}

#Preview("Motifs") {
    VStack(spacing: 40) {
        EightPointStar().stroke(NiyyahColor.accent, lineWidth: 1.5).frame(width: 120, height: 120)
        DawnArcs().stroke(NiyyahColor.brass, lineWidth: 1.5).frame(width: 160, height: 90)
        Crescent().fill(NiyyahColor.brass).frame(width: 80, height: 80)
        ArchMotif().stroke(NiyyahColor.accent, lineWidth: 1.5).frame(width: 100, height: 120)
        GlowBehind(tint: NiyyahColor.accent, diameter: 160) {
            EightPointStar().stroke(NiyyahColor.accent, lineWidth: 1.5).frame(width: 84, height: 84)
        }
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(NiyyahColor.canvas)
}
