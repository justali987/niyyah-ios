import SwiftUI
import MapKit

/// Tab 2, built to design **1c — "Qibla, tightened"**: a large title with the accuracy state as a
/// compact pill (rather than the full-width banner it used to be, which shouted a reassurance nobody
/// needed to read twice), the compass, a stat pair, a map showing the qibla line, and a single hint.
struct QiblaView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var wasAligned = false
    @State private var isRecalibrating = false

    private var coordinates: Coordinates { model.settings.effectiveLocation.coordinates }
    private var bearing: Double { QiblaCalculator.bearing(from: coordinates) }
    private var distanceKm: Double { QiblaCalculator.distanceMeters(from: coordinates) / 1000 }

    private var isAligned: Bool {
        guard let heading = model.heading.heading else { return false }
        return abs(QiblaCompass.signedDelta(from: heading, to: bearing)) <= 4
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    titleRow

                    QiblaCompass(
                        heading: model.heading.heading ?? 0,
                        qiblaBearing: bearing,
                        isHeadingAvailable: confidence != .calibrate && confidence != .unsupported
                    )
                    .padding(.top, 12)

                    statPair.padding(.top, 8)

                    QiblaMapCard(coordinate: coordinates, bearing: bearing)
                        .padding(.top, 10)

                    hintLine.padding(.top, 12)

                    Color.clear.frame(height: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }
            .background(NiyyahColor.canvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear { model.heading.start() }
        .onDisappear { model.heading.stop() }
        // iOS suspends sensor updates in the background, and returning to the foreground does not
        // resume them — `onAppear` never fires again because this view never left the hierarchy, and
        // `start()` would no-op anyway since it still believes it is running. Without this the
        // needle is simply frozen after every trip to the Home Screen.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, model.heading.isRunning { model.heading.restart() }
        }
        .onChange(of: model.heading.heading) { _, _ in evaluateAlignment() }
        .task { await watchForStuckCalibration() }
    }

    // MARK: - Title + accuracy

    private var titleRow: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Qibla")
                .font(.system(size: 34, weight: .bold))
                .tracking(-1)
                .foregroundStyle(NiyyahColor.textPrimary)

            Spacer(minLength: Spacing.xs)

            // The pill is the control, not just a readout. When a compass is wrong this is exactly
            // where you look, so recalibrating is one tap on the thing you are already staring at
            // rather than a setting somewhere else.
            Button {
                recalibrate()
            } label: {
                HStack(spacing: 6) {
                    if isRecalibrating {
                        ProgressView().controlSize(.mini)
                    } else {
                        Image(systemName: confidence.symbol)
                            .font(.system(size: 14))
                    }
                    Text(isRecalibrating ? "Recalibrating…" : confidence.title)
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(confidence.tint)
                .padding(.vertical, 7)
                .padding(.horizontal, 13)
                .background(confidence.tint.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isRecalibrating)
            // Label and hint kept separate: `confidence.title` is a LocalizedStringKey and cannot
            // be interpolated into another one.
            .accessibilityLabel(confidence.title)
            .accessibilityHint(Text("Tap to recalibrate the compass"))
            .accessibilityAddTraits(.isButton)
        }
        .padding(.horizontal, 4)
    }

    /// Rebuilds the sensor session and tells the user something happened. Without the brief
    /// "Recalibrating…" state a tap looks like it did nothing, because a healthy compass recovers
    /// faster than the eye registers.
    private func recalibrate() {
        guard !isRecalibrating else { return }
        isRecalibrating = true
        Haptics.align()
        model.heading.restart()
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            isRecalibrating = false
        }
    }

    private enum Confidence {
        case good, magneticOnly, interference, calibrate, unsupported

        var title: LocalizedStringKey {
            switch self {
            case .good: "Good accuracy"
            case .magneticOnly: "Approximate — magnetic north"
            case .interference: "Move away from metal"
            case .calibrate: "Calibrate — move in a figure of eight"
            case .unsupported: "Compass unavailable"
            }
        }
        var symbol: String {
            switch self {
            case .good: "checkmark"
            case .magneticOnly: "location.slash"
            case .interference: "exclamationmark.triangle.fill"
            case .calibrate: "gauge.with.dots.needle.bottom.50percent"
            case .unsupported: "location.slash"
            }
        }
        var tint: Color {
            switch self {
            case .good: NiyyahColor.emerald
            case .magneticOnly, .interference, .calibrate: NiyyahColor.warning
            case .unsupported: NiyyahColor.attention
            }
        }
    }

    /// Order matters: an unusable reading outranks a merely-approximate one, so a phone that is both
    /// uncalibrated *and* on magnetic north is told to calibrate first.
    private var confidence: Confidence {
        if !model.heading.isSupported { return .unsupported }
        let accuracy = model.heading.headingAccuracy
        if model.heading.heading == nil || accuracy < 0 { return .calibrate }
        if accuracy > 20 { return .interference }
        // The Qibla bearing is measured from true north. If CoreLocation could only give magnetic,
        // the needle is off by the local declination, and saying "Good accuracy" would be a lie.
        if !model.heading.isTrueNorth { return .magneticOnly }
        return .good
    }

    private var needsCalibration: Bool { confidence == .calibrate }

    // MARK: - Stats, map, hint

    private var statPair: some View {
        HStack(spacing: 10) {
            stat(label: "From north", value: "\(Int(bearing.rounded()))°")
            stat(label: "To Makkah", value: distanceString)
        }
    }

    private func stat(label: LocalizedStringKey, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(NiyyahColor.textSecondary)
            Text(value)
                .font(.system(size: 20, weight: .bold).monospacedDigit())
                .foregroundStyle(NiyyahColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(NiyyahColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    /// Says the one thing that would most improve the current reading. It used to show the same
    /// "lay the phone flat" line permanently — including when the phone was already flat — which
    /// trained people to ignore it.
    private var hintLine: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: hintSymbol)
                .font(.system(size: 14))
                .foregroundStyle(NiyyahColor.textPrimary.opacity(0.4))
            Text(hintText)
                .font(.system(size: 13))
                .foregroundStyle(NiyyahColor.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    private var hintSymbol: String {
        if confidence == .magneticOnly { return "location.slash" }
        return model.heading.deviceTilt > 35 ? "gyroscope" : "info.circle"
    }

    private var hintText: LocalizedStringKey {
        if confidence == .magneticOnly {
            return "Allow location for a true-north reading. Without it the compass uses magnetic north, which is a few degrees off."
        }
        if model.heading.deviceTilt > 35 {
            return "Lay the phone flat for a steadier reading."
        }
        return "Line the needle up with the marker at the top."
    }

    private var distanceString: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        let number = formatter.string(from: NSNumber(value: distanceKm)) ?? "\(Int(distanceKm))"
        return "\(number) km"
    }

    // MARK: - Behaviour

    private func evaluateAlignment() {
        let aligned = isAligned
        if aligned && !wasAligned {
            Haptics.align()
        }
        wasAligned = aligned
    }

    /// If accuracy stays invalid for several seconds, nudge CoreLocation with a fresh heading session
    /// rather than leaving the user staring at a disabled needle — see `HeadingService.restart()`.
    private func watchForStuckCalibration() async {
        var stuckSeconds = 0
        var attempts = 0
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            guard needsCalibration else {
                stuckSeconds = 0
                attempts = 0
                continue
            }
            stuckSeconds += 1
            // Was `== 6`, which fired exactly once and then never again: `restart()` nils the
            // heading, so the condition stays true while the counter climbs past 6 forever. One
            // failed retry left the needle dead with no further attempt.
            //
            // Capped at three tries. Past that it isn't a transient glitch — it's interference or a
            // denied permission, and hammering the sensors won't fix either. The pill is a button
            // by then, so the user has the manual route.
            if stuckSeconds % 8 == 0, attempts < 3 {
                attempts += 1
                model.heading.restart()
            }
        }
    }
}

/// North-up map with the qibla drawn as an actual line from the user's position, replacing the
/// free-floating arrow that used to sit over the map without being anchored to anything.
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
        Map(position: $position, interactionModes: []) {
            Marker("You", systemImage: "location.fill", coordinate: coordinate.clCoordinate)
                .tint(NiyyahColor.accent)
            MapPolyline(coordinates: [coordinate.clCoordinate, qiblaLineEnd])
                .stroke(NiyyahColor.emerald, lineWidth: 3)
        }
        .frame(height: 124)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    /// A point a few kilometres along the great circle toward Makkah — far enough to read as a
    /// direction at this zoom, short enough to stay on screen.
    private var qiblaLineEnd: CLLocationCoordinate2D {
        let earthRadius = 6_371_000.0
        let distance = 4_000.0
        let angular = distance / earthRadius
        let bearingRad = bearing * .pi / 180
        let lat1 = coordinate.latitude * .pi / 180
        let lon1 = coordinate.longitude * .pi / 180

        let lat2 = asin(sin(lat1) * cos(angular) + cos(lat1) * sin(angular) * cos(bearingRad))
        let lon2 = lon1 + atan2(
            sin(bearingRad) * sin(angular) * cos(lat1),
            cos(angular) - sin(lat1) * sin(lat2)
        )
        return CLLocationCoordinate2D(latitude: lat2 * 180 / .pi, longitude: lon2 * 180 / .pi)
    }
}

#Preview {
    QiblaView()
        .environment(AppModel.preview)
}
