import SwiftUI

/// A small, original, respectful content set for reflections and Ramadan. Wording is intentionally
/// gentle and avoids theological claims that require scholarly interpretation (see README §Islamic
/// content). This is sample content shipped with v1 — the production checklist flags it for review by
/// a qualified reviewer before release.
///
/// Uses `LocalizedStringResource` (not `LocalizedStringKey`) because these values live in `Sendable`
/// types and `static let`s: `LocalizedStringResource` is `Sendable` and still localizes, whereas
/// `LocalizedStringKey` is not `Sendable` under Swift 6. `Text(_:)` renders both.
enum SampleContent {

    /// Rotating prompts for the weekly reflection. Open questions, never judgments.
    static let reflectionPrompts: [LocalizedStringResource] = [
        "When did prayer feel like a pause rather than a task this week?",
        "Which prayer felt easiest to reach? Which asked more of you?",
        "Was there a moment you felt genuinely present?",
        "What small change might make tomorrow's Fajr a little gentler?",
        "What are you grateful for as this week closes?"
    ]

    /// Short daily cards for Ramadan mode. Themes of mercy, patience, gratitude, community.
    ///
    /// `photoAssetName` — an optional photo behind the card text. Recorded as Unsplash License in
    /// `docs/family-content-credits.md`. It is `nil` for "Small acts": that card's photograph showed
    /// two pairs of clasped human hands, and the Unsplash License does not grant rights to
    /// identifiable people, so it was removed rather than shipped on an assumption. `PhotoBackedCard`
    /// renders a deliberate photoless treatment for it.
    struct RamadanCard: Identifiable, Sendable {
        let id: Int
        let title: LocalizedStringResource
        let body: LocalizedStringResource
        let photoAssetName: String?
    }

    static let ramadanCards: [RamadanCard] = [
        RamadanCard(id: 0, title: "A softer pace",
                    body: "Fasting slows the day. Let the hunger be a small reminder to be gentle — with yourself and with others.",
                    photoAssetName: "ramadan_softer_pace"),
        RamadanCard(id: 1, title: "The quiet before Fajr",
                    body: "Suhoor is a calm, unhurried moment. A little water, a little food, and a clear intention for the day.",
                    photoAssetName: "ramadan_quiet_before_fajr"),
        RamadanCard(id: 2, title: "Breaking the fast",
                    body: "Iftar is arrival, not a race. Pause at Maghrib, be thankful, and ease into the evening.",
                    photoAssetName: "ramadan_breaking_fast"),
        RamadanCard(id: 3, title: "Small acts",
                    body: "A kind word, a shared meal, a little patience in traffic. The month is built from small, steady acts.",
                    photoAssetName: nil),
        RamadanCard(id: 4, title: "The last ten nights",
                    body: "As the month deepens, so can stillness. Even a few extra minutes of quiet is a gift you give yourself.",
                    photoAssetName: "ramadan_last_ten_nights")
    ]

    /// Deterministic pick for a given day so the card is stable across a day's redraws.
    static func ramadanCard(for date: Date, calendar: Calendar = .current) -> RamadanCard {
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return ramadanCards[day % ramadanCards.count]
    }

    static func reflectionPrompt(for date: Date, calendar: Calendar = .current) -> LocalizedStringResource {
        let week = calendar.component(.weekOfYear, from: date)
        return reflectionPrompts[week % reflectionPrompts.count]
    }
}
