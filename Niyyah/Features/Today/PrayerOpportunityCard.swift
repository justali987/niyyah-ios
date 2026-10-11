import SwiftUI
import CoreLocation

/// Today's summary of whether there is somewhere to pray within reach.
///
/// A summary, not the feature. The full list, the walking times, the per-row Directions buttons and
/// the location-failure explanations all stay on Prayer Assistant; this card carries one sentence,
/// one place, and a way through to the rest.
///
/// ## It never searches by itself
///
/// There is no `onAppear`, no timer, no refresh hook and no polling anywhere in this file. The only
/// thing that reaches Overpass is `onSearch`, wired to a button a person has to press. Today is the
/// first screen the app opens on, several times a day, and a screen that quietly called a free public
/// API every time it appeared would be both rude to that API and a battery cost paid for a question
/// nobody asked.
///
/// The results it shows belong to `AppModel.nearbyPrayerSpaces`, so a search made here is still there
/// when Prayer Assistant opens, and the reverse.
struct PrayerOpportunityCard: View {

    let state: NearbyPrayerSpacesModel.State
    /// Set when results that were here have been dropped for being out of date, so the prompt can say
    /// why it is back.
    var expiry: ResultExpiry? = nil
    /// Location authorisation, which decides what a "needs your location" failure offers: asking,
    /// or somewhere to go when asking is no longer possible.
    var authorization: CLAuthorizationStatus = .notDetermined
    let opportunity: PrayerOpportunity
    /// Walking time for the place the opportunity chose, when there is one.
    let walkingMinutes: Int?
    let onSearch: () -> Void
    let onOpenDetail: () -> Void
    /// Asks for location permission for nearby search only. Must not be the ordinary permission
    /// request, whose answer would also set Home.
    var onRequestPermission: () -> Void = {}

    var body: some View {
        NiyyahCard {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                switch state {
                case .idle:
                    prompt

                case .searching:
                    HStack(spacing: Spacing.xs) {
                        ProgressView()
                        Text("Looking around you…")
                            .font(NiyyahFont.callout)
                            .foregroundStyle(NiyyahColor.textSecondary)
                    }

                case .results:
                    found

                case .foundNothingMapped:
                    // A successful search that found nothing mapped. Stated as a fact about the map
                    // rather than as a failure, and without the longer explanation the detail screen
                    // gives — this is a summary.
                    Text("No mapped prayer spaces found nearby.")
                        .font(NiyyahFont.cardTitle)
                        .foregroundStyle(NiyyahColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    searchAgain
                    OpenStreetMapAttribution()

                case .failed(let failure):
                    // The same sentence Prayer Assistant shows for the same failure, from the same
                    // mapping on `NearbyPrayerSpacesModel.Failure`.
                    //
                    // This card used to say "Couldn't look for places to pray just now" for all six
                    // causes, on the reasoning that the detail screen owned the explanation. That was
                    // wrong in practice: Today is where people are, the generic line told them nothing
                    // they could act on, and reaching the specific one meant knowing to navigate to a
                    // screen they had no reason to open. "The service is busy, try in a moment" and
                    // "Rahmah needs your location" ask for completely different things.
                    Text(failure.message)
                        .font(NiyyahFont.cardTitle)
                        .foregroundStyle(NiyyahColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    switch failure.action(authorization: authorization) {
                    case .requestPermission:
                        Button("Allow location", action: onRequestPermission)
                            .buttonStyle(SecondaryButtonStyle())
                            .padding(.top, Spacing.xxs)
                    case .openPrayerAssistant:
                        Button("Open Prayer Assistant", action: onOpenDetail)
                            .buttonStyle(SecondaryButtonStyle())
                            .padding(.top, Spacing.xxs)
                    case .searchAgain:
                        searchAgain
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Pieces

    private var prompt: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Somewhere to pray nearby?")
                .font(NiyyahFont.cardTitle)
                .foregroundStyle(NiyyahColor.textPrimary)
            Text("Rahmah can look for mosques and prayer rooms around you, and how long they take to walk to.")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if expiry != nil {
                Text("Your earlier results are out of date.")
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(NearbySearchDisclosure.beforeSearching)
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Find places nearby", action: onSearch)
                .buttonStyle(SecondaryButtonStyle())
                .padding(.top, Spacing.xxs)
        }
    }

    @ViewBuilder
    private var found: some View {
        // The engine's sentence, unchanged and unrepeated. Where it produced no facts — no route
        // could be calculated — there is no walking time to show and none is invented.
        if let headline = opportunityHeadline {
            Text(headline)
                .font(NiyyahFont.cardTitle)
                .foregroundStyle(NiyyahColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }

        if let space = opportunity.facts?.space, let walkingMinutes {
            Text("\(space.name) · \(walkingMinutes) min walk")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }

        Button("See nearby places", action: onOpenDetail)
            .buttonStyle(SecondaryButtonStyle())
            .padding(.top, Spacing.xxs)

        OpenStreetMapAttribution()
    }

    private var searchAgain: some View {
        Button("Try again", action: onSearch)
            .buttonStyle(SecondaryButtonStyle())
            .padding(.top, Spacing.xxs)
    }

    /// One sentence per opportunity state, matching Prayer Assistant's wording exactly so the two
    /// screens never describe the same situation differently.
    ///
    /// Nil for the states that have nothing true to say, which keeps the card quiet rather than
    /// filling it with an empty-state message.
    private var opportunityHeadline: LocalizedStringKey? {
        switch opportunity {
        case .comfortableMargin:
            "You have enough time to reach a nearby prayer space."
        case .limitedMargin:
            "You can still make it, but the timing is a little tight."
        case .walkExceedsRemainingTime(let facts):
            "This is a \(facts.walkingMinutes) min walk, which is longer than the time remaining before \(Text(facts.context.nextMarker.prayer.displayNameKey(on: facts.context.nextMarker.time)))."
        case .nearbySpaceWithoutRoute:
            "This prayer space is nearby, but a walking route isn't available."
        case .noPrayerContext, .noNearbySpaces:
            nil
        }
    }
}
