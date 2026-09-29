import Foundation
import CoreLocation

/// Which place Prayer Assistant is talking about, and how Rahmah came to be using it.
///
/// The distinction this exists to keep is between the **prayer-time location** — whatever
/// `effectiveLocation` currently resolves to, which is what every prayer time in the app is computed
/// from — and the **device's physical location**, which may be somewhere else entirely. Rahmah
/// normally collapses the two: a resolved GPS fix is adopted as home. They come apart in three real
/// situations, and each needs saying differently rather than all being shown as a bare place name:
///
/// - a city chosen by hand, which stays chosen wherever the phone goes;
/// - a travel override, deliberately temporary;
/// - no location ever set, where the app is quietly on its Dubai default and the name on screen is
///   not a claim about where anyone is.
///
/// Built from plain values rather than from `LocationService`, so every state can be constructed in a
/// test without a `CLLocationManager` or a real fix.
struct PrayerAssistantLocationContext: Equatable {

    enum Source: Equatable {
        /// A live fix, adopted as home. Device and prayer location agree.
        case live
        /// A city the user picked. Prayer times follow the choice, not the phone.
        case manual
        /// A temporary travel override is in force.
        case travelling
        /// Nothing has been set; times are on the app's default and the place name means nothing
        /// about where the user is.
        case notSet
    }

    enum Permission: Equatable {
        /// Never asked. Offering is worthwhile, because it can still change something.
        case notAsked
        case granted
        /// Declined or restricted. iOS will not prompt again, so offering a button that silently
        /// does nothing would be a small lie; the UI points at Settings instead.
        case denied
        /// No location services on this device at all.
        case unavailable
    }

    let source: Source
    let placeName: String
    let permission: Permission

    init(
        effectiveLocation: LocationSnapshot,
        hasHome: Bool,
        isTravelling: Bool,
        authorization: CLAuthorizationStatus,
        locationServicesEnabled: Bool = true
    ) {
        placeName = effectiveLocation.placeName

        if isTravelling {
            source = .travelling
        } else if !hasHome {
            // No home set: `effectiveLocation` has fallen through to the placeholder. The name is a
            // default, not an answer.
            source = .notSet
        } else {
            source = effectiveLocation.isManual ? .manual : .live
        }

        if !locationServicesEnabled {
            permission = .unavailable
        } else {
            switch authorization {
            case .authorizedWhenInUse, .authorizedAlways: permission = .granted
            case .denied, .restricted: permission = .denied
            default: permission = .notAsked
            }
        }
    }

    /// Whether asking is still capable of changing anything. False once granted (nothing to gain)
    /// and false once denied (iOS will not ask again) — the two cases that would otherwise put a
    /// button on screen that does nothing when pressed.
    var canRequestPermission: Bool { permission == .notAsked }

    /// True when the place shown is the app's default rather than a place anyone chose or was found
    /// at. The screen says so rather than presenting "Dubai" as though it meant something.
    var isPlaceholder: Bool { source == .notSet }
}
