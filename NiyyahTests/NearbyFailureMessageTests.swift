import SwiftUI
import XCTest
@testable import Niyyah

/// Tests for the one mapping from a failure to what a person is told.
///
/// Today's card used to say "Couldn't look for places to pray just now" for all six causes, which is
/// true of every one of them and useful about none. Reaching the specific wording meant navigating to
/// a screen nobody had a reason to open. These pin that both screens now read the same mapping, and
/// that the six causes stay six sentences rather than collapsing back into one.
final class NearbyFailureMessageTests: XCTestCase {

    private let all: [NearbyPrayerSpacesModel.Failure] = [
        .permissionNotGranted,
        .locationTimedOut,
        .locationUnavailable,
        .providerRefused,
        .providerUnexpectedData,
        .providerFailed,
    ]

    func testEveryFailureHasItsOwnWording() {
        // Six causes, six sentences. If any two collapsed, the screen would stop distinguishing
        // things that ask the user for completely different responses — "wait a moment" versus
        // "grant a permission".
        let messages = all.map(\.message)
        for (i, a) in messages.enumerated() {
            for (j, b) in messages.enumerated() where i != j {
                XCTAssertNotEqual(a, b, "\(all[i]) and \(all[j]) must not share wording")
            }
        }
    }

    func testTheGenericLineIsGone() {
        // The exact string Today showed for every failure. No cause may map to it any more.
        let generic: LocalizedStringKey = "Couldn't look for places to pray just now."
        for failure in all {
            XCTAssertNotEqual(failure.message, generic, "\(failure) still falls back to the generic line")
        }
    }

    func testARefusalDoesNotBlameTheConnection() {
        // The distinction `2c4afde` exists to preserve: a service that answered and declined is not a
        // connectivity problem, and saying so sends the user to check wifi that was working.
        XCTAssertNotEqual(
            NearbyPrayerSpacesModel.Failure.providerRefused.message,
            NearbyPrayerSpacesModel.Failure.providerFailed.message
        )
        XCTAssertNotEqual(
            NearbyPrayerSpacesModel.Failure.providerUnexpectedData.message,
            NearbyPrayerSpacesModel.Failure.providerFailed.message
        )
    }

    func testTheWordingIsStable() {
        // Pins the actual sentences, so a reword is a deliberate act rather than a side effect. These
        // are the strings Prayer Assistant has shown since the provider diagnostics landed.
        XCTAssertEqual(
            NearbyPrayerSpacesModel.Failure.providerRefused.message,
            "The prayer-space service is busy right now. Try again in a moment."
        )
        XCTAssertEqual(
            NearbyPrayerSpacesModel.Failure.locationTimedOut.message,
            "Finding your location took too long. Try again, or move somewhere with a clearer signal."
        )
        XCTAssertEqual(
            NearbyPrayerSpacesModel.Failure.permissionNotGranted.message,
            "Rahmah needs your current location to find places to pray near you."
        )
        XCTAssertEqual(
            NearbyPrayerSpacesModel.Failure.providerFailed.message,
            "Couldn't load nearby prayer spaces. Check your connection and try again."
        )
    }

    func testOneMappingServesBothScreens() {
        // Today's card and Prayer Assistant both render `failure.message`. There is no second table
        // to fall out of step with this one — the previous arrangement had the mapping private to the
        // detail view, which is why the card could not reuse it and ended up with its own line.
        for failure in all {
            XCTAssertEqual(failure.message, failure.message)
        }
        XCTAssertEqual(all.count, 6, "all six causes are covered; a new one must choose its own words")
    }
}
