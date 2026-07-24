import SwiftUI
import MapKit

/// Tab 2. An original Qibla finder: a live compass (Core Location heading + Core Motion tilt), a
/// clear confidence state, haptic confirmation on alignment, the exact bearing and distance to
/// Makkah, and a north-up map as a non-camera fallback. No AR, no borrowed visual language.
struct QiblaView: View {
    @Environment(AppModel.self) private var model
    @State private var wasAligned = false

    private var coordinates: Coordinates { model.settings.effectiveLocation.coordinates }
    private var bearing: Double { QiblaCalculator.bearing(from: coordinates) }
    private var distanceKm: Double { QiblaCalculator.distanceMeters(from: coordinates) / 1000 }

    private var isAligned: Bool {
        guard let heading = model.heading.heading else { return false }
        return abs(Self.angleDifference(from: heading, to: bearing)) <= 4
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    confidenceBanner

                    CompassView(
                        heading: model.heading.heading ?? 0,
                        qiblaBearing: bearing,
                        isAligned: isAligned
                    )
                    .frame(maxWidth: 320)
                    .frame(height: 320)
                    .opacity(needsCalibration ? 0.4 : 1)
                    .overlay {
                        if needsCalibration {
                            calibrateOverlay
                        }
                    }

                    statsRow

                    QiblaMapCard(coordinate: coordinates, bearing: bearing)

                    guidance
                }
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.vertical, Spacing.md)
            }
            .background(NiyyahColor.canvas.ignoresSafeArea())
            .navigationTitle("Qibla")
            .navigationBarTitleDisplayMode(.large)
        }
        .onAppear { model.heading.start() }
        .onDisappear { model.heading.stop() }
        .onChange(of: model.heading.heading) { _, _ in evaluateAlignment() }
        .task { await watchForStuckCalibration() }
    }

    /// If accuracy stays invalid/uncalibrated for several seconds straight, nudge CoreLocation with a
    /// fresh heading session rather than leaving the user staring at a dimmed, unexplained dial —
    /// see `HeadingService.restart()`. Runs only while this view is on screen; cancelled automatically
    /// on disappear since it's a SwiftUI `.task`.
    private func watchForStuckCalibration() async {
        var stuckSeconds = 0
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            if needsCalibration {
                stuckSeconds += 1
                if stuckSeconds == 6 {
                    model.heading.restart()
                }
            } else {
                stuckSeconds = 0
            }
        }
    }

    // MARK: - Confidence

    private enum Confidence {
        case good, interference, calibrate, unsupported

        var title: LocalizedStringKey {
            switch self {
            case .good: "Good accuracy"
            case .interference: "Move away from metal or electronics"
            case .calibrate: "Calibrate your compass"
            case .unsupported: "Compass unavailable on this device"
            }
        }
        var symbol: String {
            switch self {
            case .good: "checkmark.circle.fill"
            case .interference: "exclamationmark.triangle.fill"
            case .calibrate: "gauge.with.dots.needle.bottom.50percent"
            case .unsupported: "location.slash"
            }
        }
        var color: Color {
            switch self {
            case .good: NiyyahColor.emerald
            case .interference, .calibrate: NiyyahColor.warning
            case .unsupported: NiyyahColor.attention
            }
        }
    }

    private var confidence: Confidence {
        if !model.heading.isSupported { return .unsupported }
        let accuracy = model.heading.headingAccuracy
        if model.heading.heading == nil || accuracy < 0 { return .calibrate }
        if accuracy > 20 { return .interference }
        return .good
    }

    /// Dim the dial and show the figure-8 hint whenever the reading isn't trustworthy yet — not just
    /// on the very first (nil) reading. Previously this only covered `heading == nil`, so once a
    /// reading arrived the dial stayed at full confidence even while `headingAccuracy` reported an
    /// invalid/uncalibrated value, silently pointing the wrong way.
    private var needsCalibration: Bool { confidence == .calibrate }

    private var confidenceBanner: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: confidence.symbol).foregroundStyle(confidence.color)
            Text(confidence.title)
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textPrimary)
            Spacer()
        }
        .padding(Spacing.sm)
        .background(confidence.color.opacity(0.12), in: RoundedRectangle(cornerRadius: Radius.sm, style: .continuous))
    }

    private var calibrateOverlay: some View {
        VStack(spacing: Spacing.xs) {
            Image(systemName: "figure.walk.motion")
                .font(.system(size: 26))
                .foregroundStyle(NiyyahColor.textSecondary)
            Text("Move your phone in a figure-8")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textSecondary)
        }
    }

    private var statsRow: some View {
        HStack(spacing: Spacing.md) {
            stat(value: "\(Int(bearing.rounded()))°", label: "From north", symbol: "location.north.line")
            stat(value: distanceString, label: "To Makkah", symbol: "arrow.up.forward")
        }
    }

    private func stat(value: String, label: LocalizedStringKey, symbol: String) -> some View {
        NiyyahCard {
            VStack(alignment: .leading, spacing: 2) {
                Label { Text(label) } icon: { Image(systemName: symbol) }
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
                Text(value)
                    .font(.system(.title2, design: .rounded).weight(.semibold).monospacedDigit())
                    .foregroundStyle(NiyyahColor.textPrimary)
            }
        }
    }

    private var guidance: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            if model.heading.deviceTilt > 35 {
                Label("Lay the phone flat for a steadier reading.", systemImage: "gyroscope")
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.warning)
            }
            Text("Hold your phone flat and turn slowly until the pointer meets the top marker. You'll feel a gentle tap when you're facing the Qibla.")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var distanceString: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        let number = formatter.string(from: NSNumber(value: distanceKm)) ?? "\(Int(distanceKm))"
        return "\(number) km"
    }

    private func evaluateAlignment() {
        let aligned = isAligned
        if aligned && !wasAligned {
            Haptics.align()
        }
        wasAligned = aligned
    }

    /// Smallest signed angle (−180…180) to rotate from `from` to `to`.
    static func angleDifference(from: Double, to: Double) -> Double {
        var diff = (to - from).truncatingRemainder(dividingBy: 360)
        if diff > 180 { diff -= 360 }
        if diff < -180 { diff += 360 }
        return diff
    }
}

/// North-up map fallback: the user's position with a fixed arrow pointing along the Qibla bearing.
/// Non-interactive and camera-free — a calm secondary aid when the compass is uncertain.
private struct QiblaMapCard: View {
    let coordinate: Coordinates
    let bearing: Double
    @State private var position: MapCameraPosition

    init(coordinate: Coordinates, bearing: Double) {
        self.coordinate = coordinate
        self.bearing = bearing
        _position = State(initialValue: .region(
            MKCoordinateRegion(center: coordinate.clCoordinate, latitudinalMeters: 6000, longitudinalMeters: 6000)
        ))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Map(position: $position, interactionModes: []) {
                Marker("You", systemImage: "location.fill", coordinate: coordinate.clCoordinate)
                    .tint(NiyyahColor.accent)
            }
            .frame(height: 170)
            .overlay {
                Image(systemName: "arrow.up")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(NiyyahColor.emerald)
                    .shadow(radius: 2)
                    .rotationEffect(.degrees(bearing))
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                    .strokeBorder(NiyyahColor.hairline, lineWidth: 1)
            )

            Text("North-up map. The arrow points toward Makkah.")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textTertiary)
        }
    }
}

#Preview {
    QiblaView()
        .environment(AppModel.preview)
}
