import SwiftUI

/// The compass dial. A north-aligned rose (rotates opposite to the device heading so N always points
/// to true north) carries a prominent Qibla pointer; a fixed marker at the top is the target the user
/// turns the phone to meet. When the pointer meets the top, the ring turns emerald.
///
/// Purely presentational — it takes the current heading, the Qibla bearing and an `isAligned` flag,
/// so it previews without sensors.
struct CompassView: View {
    /// Device heading, degrees from true north (0…360).
    let heading: Double
    /// Qibla bearing, degrees from true north (0…360).
    let qiblaBearing: Double
    let isAligned: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var pointerColor: Color { isAligned ? NiyyahColor.emerald : NiyyahColor.accent }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                // Base ring
                Circle()
                    .stroke(NiyyahColor.hairline, lineWidth: 2)

                Circle()
                    .stroke(isAligned ? NiyyahColor.emerald : NiyyahColor.hairline, lineWidth: isAligned ? 3 : 2)
                    .padding(6)

                ticks(size: size)

                cardinals(size: size)
                    .rotationEffect(.degrees(-heading))

                qiblaPointer(size: size)
                    .rotationEffect(.degrees(qiblaBearing - heading))

                center

                // Fixed top target the user aligns the pointer with.
                VStack {
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(pointerColor)
                    Spacer()
                }
                .padding(.top, -2)
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: heading)
            .animation(.easeInOut, value: isAligned)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(isAligned ? "Facing the Qibla" : "Turn to reach the Qibla")
    }

    private func ticks(size: CGFloat) -> some View {
        ForEach(0..<72) { i in
            Rectangle()
                .fill(NiyyahColor.hairline)
                .frame(width: i % 9 == 0 ? 2 : 1, height: i % 9 == 0 ? 12 : 6)
                .offset(y: -size / 2 + 12)
                .rotationEffect(.degrees(Double(i) / 72 * 360))
        }
    }

    private func cardinals(size: CGFloat) -> some View {
        ZStack {
            cardinal("N", angle: 0, size: size, emphasized: true)
            cardinal("E", angle: 90, size: size)
            cardinal("S", angle: 180, size: size)
            cardinal("W", angle: 270, size: size)
        }
    }

    private func cardinal(_ label: String, angle: Double, size: CGFloat, emphasized: Bool = false) -> some View {
        Text(label)
            .font(.system(size: 15, weight: emphasized ? .bold : .medium, design: .rounded))
            .foregroundStyle(emphasized ? NiyyahColor.attention : NiyyahColor.textSecondary)
            .offset(y: -size / 2 + 30)
            .rotationEffect(.degrees(angle))
    }

    private func qiblaPointer(size: CGFloat) -> some View {
        VStack(spacing: 0) {
            EightPointStar()
                .fill(pointerColor)
                .frame(width: 22, height: 22)
            Rectangle()
                .fill(pointerColor.opacity(0.5))
                .frame(width: 3, height: size / 2 - 46)
            Spacer(minLength: 0)
        }
        .frame(height: size)
    }

    private var center: some View {
        VStack(spacing: 2) {
            Image(systemName: "location.north.fill")
                .font(.system(size: 20))
                .foregroundStyle(pointerColor)
            Text("Qibla")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(NiyyahColor.textSecondary)
        }
    }
}

#Preview {
    VStack(spacing: 40) {
        CompassView(heading: 100, qiblaBearing: 258, isAligned: false)
        CompassView(heading: 258, qiblaBearing: 258, isAligned: true)
    }
    .padding()
    .background(NiyyahColor.canvas)
}
