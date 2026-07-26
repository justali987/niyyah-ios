import SwiftUI
import MapKit
import CoreLocation

/// Nearby mosques and musallas (dedicated prayer rooms — the mall/office/airport spaces the BD notes
/// flagged as under-mapped), from free OpenStreetMap data. A companion feature, not a claim of
/// complete coverage — see the empty state and the required OSM attribution below the list.
struct MusallaFinderView: View {
    @Environment(AppModel.self) private var model
    @State private var places: [MusallaPlace] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var position: MapCameraPosition = .automatic

    private var center: Coordinates { model.settings.effectiveLocation.coordinates }

    private var sortedPlaces: [MusallaPlace] {
        let origin = CLLocation(latitude: center.latitude, longitude: center.longitude)
        return places
            .map { place in
                var copy = place
                let placeLocation = CLLocation(latitude: place.coordinates.latitude, longitude: place.coordinates.longitude)
                copy.distanceMeters = placeLocation.distance(from: origin)
                return copy
            }
            .sorted { $0.distanceMeters < $1.distanceMeters }
    }

    var body: some View {
        VStack(spacing: 0) {
            if !places.isEmpty {
                mapPreview
            }
            content
        }
        .navigationTitle("Nearby prayer spaces")
        .navigationBarTitleDisplayMode(.inline)
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .task { await load() }
    }

    private var mapPreview: some View {
        Map(position: $position) {
            ForEach(sortedPlaces) { place in
                Marker(
                    place.name,
                    systemImage: place.isDedicatedMusalla ? "figure.wave" : "building.columns",
                    coordinate: place.coordinates.clCoordinate
                )
                .tint(place.isDedicatedMusalla ? NiyyahColor.emerald : NiyyahColor.accent)
            }
        }
        .frame(height: 190)
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && places.isEmpty {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage, places.isEmpty {
            retryState(errorMessage)
        } else if places.isEmpty {
            emptyState
        } else {
            list
        }
    }

    private var list: some View {
        List(sortedPlaces) { place in
            Button {
                openInMaps(place)
            } label: {
                HStack(spacing: Spacing.sm) {
                    Image(systemName: place.isDedicatedMusalla ? "figure.wave" : "building.columns")
                        .foregroundStyle(place.isDedicatedMusalla ? NiyyahColor.emerald : NiyyahColor.accent)
                        .frame(width: 22)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(place.name)
                            .font(NiyyahFont.cardTitle)
                            .foregroundStyle(NiyyahColor.textPrimary)
                        Text(place.isDedicatedMusalla ? "Musalla" : "Mosque")
                            .font(NiyyahFont.caption)
                            .foregroundStyle(NiyyahColor.textSecondary)
                    }
                    Spacer()
                    Text(distanceString(place.distanceMeters))
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                        .monospacedDigit()
                }
            }
            .listRowBackground(NiyyahColor.surface)
        }
        .scrollContentBackground(.hidden)
        .refreshable { await load(force: true) }
        .safeAreaInset(edge: .bottom) {
            Text("Map data © OpenStreetMap contributors")
                .font(.system(size: 10))
                .foregroundStyle(NiyyahColor.textTertiary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.xs)
                .background(NiyyahColor.canvas)
        }
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "mappin.slash").font(.system(size: 32)).foregroundStyle(NiyyahColor.textTertiary)
            Text("No mapped mosques or musallas within 3km.")
                .font(NiyyahFont.cardTitle)
                .foregroundStyle(NiyyahColor.textPrimary)
            Text("This uses OpenStreetMap, a volunteer-mapped dataset — coverage depends on someone having mapped your area. If you know a nearby prayer space that's missing, you can add it yourself at openstreetmap.org.")
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(Spacing.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func retryState(_ message: String) -> some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "wifi.slash").font(.system(size: 32)).foregroundStyle(NiyyahColor.textTertiary)
            Text(message).font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textSecondary).multilineTextAlignment(.center)
            Button("Try again") { Task { await load(force: true) } }
                .buttonStyle(SecondaryButtonStyle())
        }
        .padding(Spacing.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func load(force: Bool = false) async {
        guard places.isEmpty || force else { return }
        isLoading = true
        errorMessage = nil
        do {
            places = try await MusallaService.shared.nearby(coordinates: center)
            position = .region(MKCoordinateRegion(center: center.clCoordinate, latitudinalMeters: 4000, longitudinalMeters: 4000))
        } catch {
            errorMessage = String(localized: "Couldn't load nearby prayer spaces. Check your connection and try again.")
        }
        isLoading = false
    }

    private func distanceString(_ meters: Double) -> String {
        if meters < 1000 { return "\(Int(meters))m" }
        return String(format: "%.1fkm", meters / 1000)
    }

    private func openInMaps(_ place: MusallaPlace) {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinates.clCoordinate))
        item.name = place.name
        item.openInMaps()
    }
}

#Preview {
    NavigationStack { MusallaFinderView() }
        .environment(AppModel.preview)
}
