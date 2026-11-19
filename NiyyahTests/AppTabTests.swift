import SwiftUI
import UIKit
import XCTest
@testable import Niyyah

/// Tests for the tab bar's labels and glyphs.
///
/// **The defect.** Quran and Journey shipped with the same `book.pages` symbol. Two tabs, one
/// picture, no way to tell them apart — and in a tab bar the glyph does nearly all the work, because
/// the label beneath it is a few points tall and is the first thing to be truncated or dropped at
/// large Dynamic Type sizes.
///
/// **Why it survived.** A duplicated `systemImage` is valid SwiftUI. It does not warn, does not
/// crash, and renders perfectly — just identically. Written inline in `MainTabView`, the two strings
/// were forty lines apart and never compared by anything. It took someone looking at a device, after
/// the build had shipped, which is the most expensive place to find it.
///
/// So the icons moved onto `AppTab`, where they form one list, and these tests read that list.
final class AppTabTests: XCTestCase {

    func testNoTwoTabsShareAGlyph() {
        // The test the original defect needed. Reported as a dictionary of glyph to tabs so a
        // failure names both culprits rather than just saying a count was wrong.
        var byImage: [String: [AppTab]] = [:]
        for tab in AppTab.allCases {
            byImage[tab.systemImage, default: []].append(tab)
        }
        let shared = byImage.filter { $0.value.count > 1 }
        XCTAssertTrue(
            shared.isEmpty,
            "tabs sharing a glyph: "
            + shared.map { "\($0.key) → \($0.value.map(\.rawValue).joined(separator: ", "))" }
                .joined(separator: "; ")
        )
    }

    func testNoTwoTabsShareATitle() {
        XCTAssertEqual(Set(AppTab.allCases.map(\.title)).count, AppTab.allCases.count)
    }

    func testEveryTabsGlyphActuallyExists() {
        // A misspelled symbol name is the same class of silent failure: SwiftUI renders nothing at
        // all and the tab keeps its space in the bar, so the tab bar comes up with a hole in it.
        for tab in AppTab.allCases {
            XCTAssertNotNil(
                UIImage(systemName: tab.systemImage),
                "\(tab.rawValue) asks for \"\(tab.systemImage)\", which is not an SF Symbol — "
                + "the tab would render with no icon at all"
            )
        }
    }

    func testEveryTabHasANonEmptyTitle() {
        for tab in AppTab.allCases {
            XCTAssertFalse(tab.title.isEmpty, "\(tab.rawValue) has no title")
        }
    }

    func testJourneyDoesNotBorrowTheMushafGlyph() {
        // Named rather than left to the collision test alone, so the specific regression is legible
        // in a failure report: Quran is the one that owns `book.pages`.
        XCTAssertEqual(AppTab.quran.systemImage, "book.pages")
        XCTAssertNotEqual(AppTab.journey.systemImage, "book.pages")
    }
}
