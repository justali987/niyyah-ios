import XCTest
@testable import Niyyah

/// Tests for the hourly-ayah Lock Screen widget: which ayah belongs to which hour, what the curated
/// selection may contain, and the App Group cache the widget reads.
///
/// Nothing here touches `WidgetKit` or the network. The rotation is pure arithmetic and the cache
/// takes an injected `UserDefaults`, which is the whole reason both were written as separate types
/// from the widget that uses them.
final class AyahWidgetTests: XCTestCase {

    private func store() -> AyahCache {
        AyahCache(defaults: UserDefaults(suiteName: "test.ayah.\(UUID().uuidString)")!)
    }

    private func sample(_ surah: Int, _ ayah: Int) -> CachedAyah {
        CachedAyah(
            surah: surah,
            ayah: ayah,
            surahEnglishName: "Surah\(surah)",
            arabic: "عربي",
            translation: "translation \(surah):\(ayah)"
        )
    }

    private func cached(_ count: Int) -> [CachedAyah] {
        AyahSelection.unique.prefix(count).map { sample($0.surah, $0.ayah) }
    }

    private func hour(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: Double(offset) * 3600)
    }

    // MARK: - The rotation visits everything before repeating

    /// The property the whole scheme exists for. A plain `hour % count` would read the selection
    /// top to bottom like a table of contents; a step coprime with the count still lands on every
    /// ayah exactly once per cycle, but scatters them.
    func testEveryAyahIsShownExactlyOncePerCycle() {
        for count in [3, 7, 12, 60, 97, 100, AyahSelection.unique.count] {
            let positions = (0..<count).compactMap { AyahRotation.position(at: hour($0), count: count) }
            XCTAssertEqual(
                Set(positions).count, count,
                "count \(count): \(count - Set(positions).count) ayahs never appear, or appear twice"
            )
            XCTAssertTrue(positions.allSatisfy { (0..<count).contains($0) }, "count \(count): out of range")
        }
    }

    func testConsecutiveHoursAreNotNeighboursInTheList() {
        let count = AyahSelection.unique.count
        let first = AyahRotation.position(at: hour(1_000), count: count)
        let second = AyahRotation.position(at: hour(1_001), count: count)
        XCTAssertNotNil(first)
        XCTAssertNotNil(second)
        // Not merely different — far apart, which is what makes the rotation feel unordered.
        XCTAssertGreaterThan(abs(first! - second!), 1)
    }

    func testTheStepIsCoprimeWithTheCount() {
        for count in 3...200 {
            let step = AyahRotation.step(for: count)
            XCTAssertEqual(
                AyahRotation.greatestCommonDivisor(step, count), 1,
                "step \(step) shares a factor with count \(count), so the cycle would be short"
            )
        }
    }

    // MARK: - The same answer everywhere

    /// The app and the widget extension cannot see each other's memory, and timeline entries are
    /// built for hours that have not happened. Both have to derive the same ayah from the clock
    /// alone.
    func testTheSameInstantAlwaysGivesTheSameAyah() {
        let ayahs = cached(40)
        let instant = Date(timeIntervalSince1970: 1_800_000_000)
        let first = AyahRotation.ayah(at: instant, from: ayahs)
        let second = AyahRotation.ayah(at: instant, from: ayahs)
        XCTAssertNotNil(first)
        XCTAssertEqual(first, second)
    }

    /// Hours are counted from the epoch rather than from a calendar, so flying between time zones
    /// must not re-show the ayah just read.
    func testTheAyahDoesNotDependOnTheTimeZone() {
        // Pinned to the arithmetic rather than to a `Calendar`. If `hourIndex` ever started asking a
        // calendar for the hour, this would fail — and crossing a time zone would re-show the ayah
        // just read, or skip one, depending on which way the plane was going.
        let instant = Date(timeIntervalSince1970: 1_800_000_123)
        XCTAssertEqual(AyahRotation.hourIndex(instant), 500_000)

        let ayahs = cached(40)
        XCTAssertEqual(
            AyahRotation.ayah(at: instant, from: ayahs),
            AyahRotation.ayah(at: Date(timeIntervalSince1970: instant.timeIntervalSince1970), from: ayahs)
        )
    }

    func testTheAyahHoldsForAnHourAndThenChanges() {
        let ayahs = cached(50)
        let start = hour(500_000)
        let justBefore = start.addingTimeInterval(3_599)
        let justAfter = start.addingTimeInterval(3_600)
        XCTAssertEqual(AyahRotation.ayah(at: start, from: ayahs), AyahRotation.ayah(at: justBefore, from: ayahs))
        XCTAssertNotEqual(AyahRotation.ayah(at: start, from: ayahs), AyahRotation.ayah(at: justAfter, from: ayahs))
    }

    // MARK: - Degenerate inputs

    func testAnEmptyCacheYieldsNoAyahRatherThanCrashing() {
        XCTAssertNil(AyahRotation.position(at: Date(), count: 0))
        XCTAssertNil(AyahRotation.ayah(at: Date(), from: []))
    }

    func testASingleCachedAyahIsAlwaysTheAnswer() {
        let one = cached(1)
        XCTAssertEqual(AyahRotation.ayah(at: hour(1), from: one), one.first)
        XCTAssertEqual(AyahRotation.ayah(at: hour(999), from: one), one.first)
    }

    /// `%` in Swift keeps the sign of the dividend, so a date before 1970 would index backwards out
    /// of the array without the correction in `position`.
    func testDatesBeforeTheEpochStayInRange() {
        let count = 37
        for offset in [-1, -25, -100_000] {
            let position = AyahRotation.position(at: hour(offset), count: count)
            XCTAssertNotNil(position)
            XCTAssertTrue((0..<count).contains(position!), "offset \(offset) gave \(position!)")
        }
    }

    // MARK: - Timeline marks

    func testHourMarksStartOnTheHourAndAscend() {
        let marks = AyahRotation.hourMarks(from: hour(1_000).addingTimeInterval(1_234), count: 24)
        XCTAssertEqual(marks.count, 24)
        XCTAssertEqual(marks.first, hour(1_000), "the first mark is the hour we are currently in")
        XCTAssertEqual(marks, marks.sorted())
        for mark in marks {
            XCTAssertEqual(mark.timeIntervalSince1970.truncatingRemainder(dividingBy: 3_600), 0, accuracy: 0.001)
        }
    }

    func testNextChangeIsTheTopOfTheFollowingHour() {
        let inside = hour(900).addingTimeInterval(59 * 60)
        XCTAssertEqual(AyahRotation.nextChange(after: inside), hour(901))
        XCTAssertGreaterThan(AyahRotation.nextChange(after: inside), inside)
    }

    // MARK: - The curated selection

    func testTheSelectionHasNoDuplicates() {
        let unique = AyahSelection.unique
        XCTAssertEqual(Set(unique).count, unique.count)
        XCTAssertEqual(Set(unique), Set(AyahSelection.all), "deduplicating must not drop an ayah")
    }

    /// Every reference has to be somewhere a Quran actually is. A surah of 0 or 115 is a typo, and
    /// the fetch would just fail quietly, leaving a gap nobody would notice.
    func testEveryReferenceIsPlausible() {
        for reference in AyahSelection.unique {
            XCTAssertTrue((1...114).contains(reference.surah), "surah \(reference.surah) does not exist")
            XCTAssertGreaterThanOrEqual(reference.ayah, 1, "ayah 0 in surah \(reference.surah)")
            XCTAssertLessThanOrEqual(reference.ayah, 286, "no surah has more than 286 ayahs (\(reference.id))")
        }
    }

    func testTheSelectionIsBigEnoughToNotRepeatWithinADay() {
        // 24 entries would cycle exactly daily, so every ayah would land on the same hour forever.
        XCTAssertGreaterThan(AyahSelection.unique.count, 48)
    }

    // MARK: - The cache

    func testWritingAndReadingRoundTrips() {
        let cache = store()
        let written = cached(5)
        cache.write(written)
        XCTAssertEqual(cache.read(), written)
    }

    func testAnEmptyCacheReadsAsEmptyRatherThanThrowing() {
        XCTAssertEqual(store().read(), [])
    }

    /// The top-up runs again on every foreground. If merging appended, a retried fetch would file
    /// the same ayah twice and the rotation would show it twice as often as the rest.
    func testMergingTheSameAyahTwiceDoesNotDuplicateIt() {
        let cache = store()
        let reference = AyahSelection.unique[0]
        cache.merge([sample(reference.surah, reference.ayah)])
        cache.merge([sample(reference.surah, reference.ayah)])
        XCTAssertEqual(cache.read().count, 1)
    }

    func testMergingReplacesTheTextHeldForAReference() {
        let cache = store()
        let reference = AyahSelection.unique[0]
        cache.merge([sample(reference.surah, reference.ayah)])
        let corrected = CachedAyah(
            surah: reference.surah,
            ayah: reference.ayah,
            surahEnglishName: "Corrected",
            arabic: "جديد",
            translation: "the corrected text"
        )
        cache.merge([corrected])
        XCTAssertEqual(cache.read(), [corrected])
    }

    /// Stored order follows the selection, not the order things happened to be fetched in, so the
    /// rotation does not reshuffle itself because the network was slow on one launch.
    func testStoredOrderFollowsTheSelectionNotTheFetchOrder() {
        let cache = store()
        let first = AyahSelection.unique[0]
        let third = AyahSelection.unique[2]
        cache.merge([sample(third.surah, third.ayah), sample(first.surah, first.ayah)])
        XCTAssertEqual(cache.read().map(\.reference), [first, third])
    }

    func testMissingShrinksAsAyahsArrive() {
        let cache = store()
        XCTAssertEqual(cache.missing().count, AyahSelection.unique.count)
        let reference = AyahSelection.unique[0]
        cache.merge([sample(reference.surah, reference.ayah)])
        XCTAssertEqual(cache.missing().count, AyahSelection.unique.count - 1)
        XCTAssertFalse(cache.missing().contains(reference))
    }

    func testAnAyahLeftOverFromAnOlderSelectionSatisfiesNothing() {
        let cache = store()
        let stale = AyahReference(114, 6)
        XCTAssertFalse(AyahSelection.unique.contains(stale), "pick a reference the selection does not use")
        cache.write([sample(stale.surah, stale.ayah)])
        XCTAssertEqual(cache.missing().count, AyahSelection.unique.count)
    }

    func testRemoveAllEmptiesTheCache() {
        let cache = store()
        cache.write(cached(3))
        cache.removeAll()
        XCTAssertEqual(cache.read(), [])
    }

    // MARK: - What the Lock Screen prints

    func testTheCitationReadsTheWayTheLockScreenShowsIt() {
        let ayah = CachedAyah(
            surah: 7,
            ayah: 56,
            surahEnglishName: "Al-A'raf",
            arabic: "عربي",
            translation: "Indeed, the mercy of Allah is near to the doers of good."
        )
        XCTAssertEqual(ayah.citation, "Surah Al-A'raf, 7:56")
    }

    /// The app reloads the widget by name. A mismatch between this constant and the `kind` string
    /// the widget registers would mean a freshly filled cache never reaches the Lock Screen, and
    /// nothing anywhere would report an error.
    func testTheWidgetKindMatchesWhatTheWidgetRegisters() {
        XCTAssertEqual(AyahWidgetContent.widgetKind, "AyahWidget")
    }
}
