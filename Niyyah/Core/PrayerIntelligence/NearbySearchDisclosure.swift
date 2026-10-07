import Foundation

/// What Rahmah says about where nearby-search data goes.
///
/// One place for the wording so the Today card, Prayer Assistant, the Your Data screen and tests all
/// read the same sentences. Each sentence is limited to what the code does: which service receives
/// what. None of them says anything about how long a service keeps a request or whether it can link
/// one to a person, because Rahmah does not know that and cannot honestly say it.
enum NearbySearchDisclosure {

    /// Shown where a search is offered, before it happens.
    static let beforeSearching = String(
        localized: "Searching sends your current coordinates to the OpenStreetMap Overpass service, to find mapped places, and to Apple Maps, to work out walking routes."
    )

    /// The full account, for the Your Data screen.
    static let yourData = String(
        localized: "Searching for places to pray sends your phone's current coordinates to the OpenStreetMap Overpass service, which finds the mosques and prayer rooms mapped nearby. To work out walking times, your coordinates and the coordinates of up to five of those places are sent to Apple Maps. Rahmah has no server and does not receive them. Like any internet request, these reveal your device's network address to the service. Rahmah does not control what those services keep; see their own privacy policies. Nothing is sent until you press a search button."
    )

    /// For the iOS location permission prompt. Covers every use, not only nearby search.
    static let permissionPrompt = "Rahmah uses your location to calculate prayer times and the Qibla direction on your device. To show your city's name, iOS sends your coordinates to Apple's geocoding service. If you search for places to pray nearby, your coordinates are also sent to the OpenStreetMap Overpass service and to Apple Maps."
}
