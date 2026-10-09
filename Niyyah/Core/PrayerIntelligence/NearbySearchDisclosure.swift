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

/// The in-app privacy statements that mention where data goes, kept as values so a test can hold
/// them to the same rule as the published policy: no absolute claim that a flow the app actually
/// has does not exist. Anything about "your data staying put" says which data.
enum PrivacyCopy {

    static let storedData = "Your prayer logs, reflections and settings are stored locally with SwiftData and are never uploaded. There is no Rahmah account and no Rahmah server. The few network features are listed below, including the ones that send your location."

    static let location = "Your location powers prayer times and the Qibla, and the calculations happen on your device. To show your city's name, iOS asks Apple's geocoding service to turn the coordinates into a place — that request goes to Apple, not to us, and Rahmah keeps no copy. If you search for a city instead of using GPS, your phone's location isn't used for that, though Apple's geocoding service receives the city name you type. Nearby search is separate, and is described below."

    static let onboardingLocation = "Rahmah uses your location to calculate accurate prayer times and the Qibla direction on your device. To show your city's name, iOS sends your coordinates to Apple's geocoding service. Rahmah has no server."
}
