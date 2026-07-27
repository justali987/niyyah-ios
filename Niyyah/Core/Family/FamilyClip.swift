import Foundation

/// The Family section's content model.
///
/// Lives app-side (not in NiyyahKit) on purpose: NiyyahKit is the UI-free core compiled into *both*
/// the app and the widget extension, and the widget never shows clips. Keeping this out of it means
/// the extension binary doesn't carry the catalog.
///
/// ## Why a "clip" is not a video file (yet)
/// A `FamilyClip` is deliberately abstracted over its `ClipSource`. Today every clip is a `.scene` —
/// an ordered set of illustrated, captioned steps rendered natively by `ClipPlayerView`. That costs
/// nothing to host, adds nothing to the app download, works with no network, and keeps the section
/// consistent with Niyyah's local-first stance.
///
/// When commissioned animation arrives, a clip's source becomes `.remote` and *only*
/// `ClipPlayerView` changes — the shelf, the daily limit, the parental gate, the prayer-linked
/// unlock and the catalog all keep working untouched. That's the whole point of the enum.

// MARK: - Steps

/// One beat of a scene-rendered clip: a symbol, a line of narration, an optional Arabic phrase, and
/// how long it stays on screen.
struct ClipStep: Identifiable, Sendable {
    let id: Int
    /// SF Symbol name. Chosen for legibility at large sizes — these are drawn ~120pt.
    let symbol: String
    /// The line shown as a caption and, when narration is on, spoken aloud.
    let caption: LocalizedStringResource
    /// An Arabic phrase shown alongside the caption. **Never** passed to speech synthesis — see
    /// `ClipNarrator`'s doc comment for why.
    let arabic: String?
    let seconds: Double

    init(_ id: Int, symbol: String, caption: LocalizedStringResource, arabic: String? = nil, seconds: Double = 5) {
        self.id = id
        self.symbol = symbol
        self.caption = caption
        self.arabic = arabic
        self.seconds = seconds
    }
}

// MARK: - Source

/// Where a clip's content comes from. See the file header for why this is an enum from day one.
enum ClipSource: Sendable {
    /// Rendered on-device from an ordered set of steps. No network, no hosting, no download.
    case scene([ClipStep])
    /// A hosted video file, for when real animation is commissioned. `poster` is an SF Symbol used
    /// on the shelf tile until artwork exists.
    case remote(url: URL, poster: String)
}

// MARK: - Grouping

/// The four shelves. Each maps onto something the app already computes, so the section reinforces
/// Niyyah rather than sitting beside it.
enum ClipSeries: String, CaseIterable, Identifiable, Sendable {
    case gettingReady
    case fiveTimes
    case smallWords
    case theYear

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .gettingReady: "Getting Ready"
        case .fiveTimes: "The Five Times"
        case .smallWords: "Small Words, Big Meaning"
        case .theYear: "The Year"
        }
    }

    var blurb: LocalizedStringResource {
        switch self {
        case .gettingReady: "Wudu and prayer, step by step."
        case .fiveTimes: "Why we pray, and when."
        case .smallWords: "Everyday phrases and what they mean."
        case .theYear: "Ramadan, Eid, Hajj and the Hijri months."
        }
    }

    var symbol: String {
        switch self {
        case .gettingReady: "drop"
        case .fiveTimes: "sun.horizon"
        case .smallWords: "quote.bubble"
        case .theYear: "moon.stars"
        }
    }
}

/// Rough reading/attention band. A filter, not a gate — a parent picks it in Family settings.
enum ClipAgeFilter: String, CaseIterable, Codable, Sendable, Identifiable {
    case all, young, older

    var id: String { rawValue }

    var displayName: LocalizedStringResource {
        switch self {
        case .all: "All ages"
        case .young: "3–6"
        case .older: "7–11"
        }
    }
}

enum AgeBand: String, Codable, Sendable {
    case young, older

    func matches(_ filter: ClipAgeFilter) -> Bool {
        switch filter {
        case .all: true
        case .young: self == .young
        case .older: self == .older
        }
    }
}

// MARK: - Clip

struct FamilyClip: Identifiable, Sendable {
    let id: String
    let series: ClipSeries
    let title: LocalizedStringResource
    let ageBand: AgeBand
    let source: ClipSource

    /// Runtime. Derived from the steps for a `.scene` so a shelf tile can show a duration without
    /// the player having been opened; carried explicitly for a `.remote` clip.
    let duration: TimeInterval

    init(id: String, series: ClipSeries, title: LocalizedStringResource, ageBand: AgeBand, steps: [ClipStep]) {
        self.id = id
        self.series = series
        self.title = title
        self.ageBand = ageBand
        self.source = .scene(steps)
        self.duration = steps.reduce(0) { $0 + $1.seconds }
    }

    init(id: String, series: ClipSeries, title: LocalizedStringResource, ageBand: AgeBand, url: URL, poster: String, duration: TimeInterval) {
        self.id = id
        self.series = series
        self.title = title
        self.ageBand = ageBand
        self.source = .remote(url: url, poster: poster)
        self.duration = duration
    }

    var steps: [ClipStep] {
        if case .scene(let steps) = source { return steps }
        return []
    }

    /// The tile image: the first step's symbol for a scene, the declared poster for a remote clip.
    var posterSymbol: String {
        switch source {
        case .scene(let steps): steps.first?.symbol ?? series.symbol
        case .remote(_, let poster): poster
        }
    }
}
