import SwiftUI

/// The compass face from design 1c: a white dial with a dashed inner ring, a navy needle running from
/// the hub out to an eight-point star mark, and the bearing plus a plain-language nudge read out at
/// the bottom of the stage.
///
/// One deliberate interpretation of the spec: it draws the cardinal letters at fixed positions, which
/// would only be truthful while facing north. They rotate with the device heading here so N genuinely
/// points at true north, and the needle carries `bearing − heading` so it still points at the qibla.
/// The fixed triangle at the top is the device's own forward marker — line the needle up with it and
/// you're facing the qibla.
///
/// Purely presentational: it takes heading, bearing and an availability flag, so it previews without
/// sensors.
struct QiblaCompass: View {
    /// Smoothed device heading in degrees from true north.
    let heading: Double
    /// Qibla bearing in degrees from true north.
    let qiblaBearing: Double
    /// False when the heading is unusable — the needle is then visibly disabled rather than pointing
    /// somewhere confidently wrong, which the handoff calls for explicitly.
    let isHeadingAvailable: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let stage: CGFloat = 300
    private let face: CGFloat = 276
    private let innerRing: CGFloat = 208
    private let needleLength: CGFloat = 112

    /// Where the qibla sits relative to where the phone is pointing.
    private var relativeBearing: Double { qiblaBearing - heading }

    var body: some View {
        ZStack {
            faceCircle
            dashedRing
            cardinals.rotationEffect(.degrees(-heading))
            northMarker
            needle
            hub
            readout
        }
        .frame(width: stage, height: stage)
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: heading)
        .accessibilityElement()
        .accessibilityLabel(Text("Qibla \(Int(qiblaBearing.rounded())) degrees from north"))
        .accessibilityValue(Text(nudgeText))
    }

    private var faceCircle: some View {
        Circle()
            .fill(NiyyahColor.surface)
            .frame(width: face, height: face)
            .overlay(Circle().strokeBorder(NiyyahColor.textPrimary.opacity(0.1), lineWidth: 1))
            .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 1)
    }

    private var dashedRing: some View {
        Circle()
            .strokeBorder(
                NiyyahColor.textPrimary.opacity(0.13),
                style: StrokeStyle(lineWidth: 1, dash: [4, 5])
            )
            .frame(width: innerRing, height: innerRing)
    }

    private var cardinals: some View {
        ZStack {
            cardinal("N", angle: 0)
            cardinal("E", angle: 90)
            cardinal("S", angle: 180)
            cardinal("W", angle: 270)
        }
    }

    private func cardinal(_ label: String, angle: Double) -> some View {
        Text(label)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(NiyyahColor.textPrimary.opacity(0.4))
            .offset(y: -stage / 2 + 34)
            .rotationEffect(.degrees(angle))
    }

    /// The fixed forward marker at the top of the stage — the point the needle should meet.
    private var northMarker: some View {
        VStack {
            Triangle()
                .fill(NiyyahColor.accent)
                .frame(width: 12, height: 9)
            Spacer()
        }
        .frame(height: stage)
    }

    /// A bar running from the hub outward, with the brand star at its far end.
    ///
    /// The container is forced to the full stage size so its centre coincides with the hub, and the
    /// rotation then uses the default centre anchor. An earlier version rotated about `.leading`
    /// instead: because a ZStack sizes itself to its children (offsets don't affect layout), that
    /// container was only `needleLength` wide, so its leading edge sat ~56pt to the *left* of the hub
    /// and the needle visibly swung off-centre as it turned rather than pivoting on the hub.
    private var needle: some View {
        ZStack {
            Capsule()
                .fill(NiyyahColor.accent)
                .frame(width: needleLength, height: 5)
                .offset(x: needleLength / 2)

            EightPointStarOutline(lineWidth: 2, cornerRadius: 6, tint: NiyyahColor.accent)
                .frame(width: 34, height: 34)
                .offset(x: needleLength)
        }
        .frame(width: stage, height: stage)
        // Content points along +x at 0°, so −90° puts the needle at the top of the dial when the
        // qibla is straight ahead.
        .rotationEffect(.degrees(relativeBearing - 90))
        .opacity(isHeadingAvailable ? 1 : 0.25)
        .saturation(isHeadingAvailable ? 1 : 0)
    }

    private var hub: some View {
        Circle()
            .fill(NiyyahColor.accent)
            .frame(width: 16, height: 16)
            .overlay(Circle().strokeBorder(NiyyahColor.surface, lineWidth: 4))
    }

    private var readout: some View {
        VStack {
            Spacer()
            VStack(spacing: 4) {
                Text("\(Int(qiblaBearing.rounded()))°")
                    .font(.system(size: 30, weight: .bold).monospacedDigit())
                    .tracking(-0.6)
                    .foregroundStyle(NiyyahColor.accent)
                Text(nudgeText)
                    .font(.system(size: 13))
                    .foregroundStyle(NiyyahColor.textTertiary)
            }
            .padding(.bottom, 44)
        }
        .frame(height: stage)
    }

    /// Plain-language guidance derived from how far off the qibla the phone is pointing.
    private var nudgeText: LocalizedStringKey {
        guard isHeadingAvailable else { return "Heading unavailable" }
        let delta = Self.signedDelta(from: heading, to: qiblaBearing)
        let magnitude = abs(delta)
        if magnitude <= 5 { return "You're facing the Qibla" }
        if magnitude < 30 { return delta > 0 ? "turn slightly right" : "turn slightly left" }
        return delta > 0 ? "turn right" : "turn left"
    }

    /// Smallest signed rotation (−180…180) from `from` to `to`. Positive means turn clockwise/right.
    static func signedDelta(from: Double, to: Double) -> Double {
        var diff = (to - from).truncatingRemainder(dividingBy: 360)
        if diff > 180 { diff -= 360 }
        if diff < -180 { diff += 360 }
        return diff
    }
}

/// A simple downward-pointing triangle for the compass's forward marker.
private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

#Preview {
    VStack(spacing: 30) {
        QiblaCompass(heading: 0, qiblaBearing: 258, isHeadingAvailable: true)
        QiblaCompass(heading: 258, qiblaBearing: 258, isHeadingAvailable: true)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(NiyyahColor.canvas)
}
