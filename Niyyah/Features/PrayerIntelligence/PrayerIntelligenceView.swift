import SwiftUI

/// Prayer Intelligence, Milestone 3: the prayer context, read-only.
///
/// Everything on this screen comes from `PrayerTimesProvider.snapshot(at:)` — the same call the
/// Today screen's dial and prayer band make, from the same provider, on the same settings. Prayer
/// Assistant runs no calculation of its own and holds no calculation setting of its own, so it cannot
/// drift from Today: if the user changes method, madhhab or an offset, both screens move together
/// because there is only one thing to move.
///
/// Milestone 4 adds where Rahmah thinks the user is — read from the same settings the prayer times
/// were computed from, never from a second lookup. Opening this screen asks iOS for nothing: the
/// permission prompt appears only if someone presses the button for it.
///
/// Deliberately still not here: prayer spaces, recommendations, notifications. Knowing *when* and
/// *where the user is* is still not enough to advise anyone about *where to pray*.
///
/// The wording is deliberately flat. It names the next marker and the time until it, and stops there
/// — "Maghrib · 6:02 PM", never "Asr ends at 6:02 PM". Those are not the same claim: the second one
/// asserts a boundary of the prayer's validity, which depends on madhhab and on distinctions Rahmah's
/// timetable does not currently encode. Saying only what the data says is the honest option while the
/// app has no religious reasoning behind it.
struct PrayerIntelligenceView: View {
    @Environment(AppModel.self) private var model

    /// Space kept clear below the scroll content so the last result — and its Directions button,
    /// which sits at the very bottom of that row — can be scrolled fully clear of the floating tab
    /// bar.
    ///
    /// Matches the clearance `TodayView` already reserves at the end of its own scroll content. Kept
    /// as a named constant here rather than lifted into a shared token so that this fix stays local
    /// to Prayer Assistant; if the two ever need to move together, that is the moment to share it.
    private static let tabBarClearance: CGFloat = 100

    /// The app-wide instance, not a private one. Arriving here after searching on Today shows what
    /// was already found instead of searching again.
    private var nearby: NearbyPrayerSpacesModel { model.nearbyPrayerSpaces }

    /// Where Rahmah currently thinks the user is, and how it came to think so. Assembled from state
    /// the app already holds — no fix is requested to build it, so reading this costs nothing and
    /// prompts nobody.
    private var locationContext: PrayerAssistantLocationContext {
        PrayerAssistantLocationContext(
            effectiveLocation: model.settings.effectiveLocation,
            hasHome: model.settings.home != nil,
            isTravelling: model.settings.isTravelling,
            authorization: model.location.authorizationStatus
        )
    }

    /// The timetable's own zone, not the location service's. Prayer times are already computed for a
    /// place, and the timetable records which one, so formatting them needs nothing from
    /// `LocationService` or `effectiveLocation` — neither of which this milestone may touch. It also
    /// happens to be the more correct source: the timetable on screen and the zone it is rendered in
    /// can never disagree, because they arrive together.
    private var displayTimeZone: TimeZone {
        TimeZone(identifier: model.prayerTimes.todayTimetable.timeZoneIdentifier) ?? .current
    }

    var body: some View {
        ScrollView {
            // The same minute-level cadence Today uses. A prayer boundary is a minute-scale event,
            // so a faster timer would cost battery to display nothing new.
            TimelineView(.everyMinute) { context in
                let summary = PrayerAssistantSummary(
                    snapshot: model.prayerTimes.snapshot(at: context.date)
                )
                content(for: summary, now: context.date)
            }
            .padding(Spacing.screenMargin)
        }
        // Reserves room below the scroll content for the floating tab bar.
        //
        // Third attempt, and the reasoning for this one is different from the first two. Bottom
        // padding inside the content sat *within* the scroll view and the bar still covered it.
        // `contentMargins` was the right family of API but still insufficient on the device.
        // `safeAreaInset` is the mechanism that actually answers this: the spacer becomes part of the
        // scroll view's safe area, so the content region genuinely ends above it — scroll position,
        // bounce and indicators all account for it — and it stacks with whatever inset the system is
        // already applying rather than competing with it.
        //
        // The height is not a new guess. `TodayView` has shipped `Color.clear.frame(height: 100)` at
        // the end of its scroll content since before this feature existed, for exactly this reason,
        // and Today does not have the overlap problem on this device. Matching the one clearance
        // already proven here is better evidence than anything that could be derived from the source.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: Self.tabBarClearance)
        }
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Prayer Assistant")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { model.prayerTimes.refresh() }
        // Checks, now and then every thirty seconds, that results found earlier are still about where
        // the person is — for as long as this screen is open and has results. Only reads the
        // isolated device position. Restarts for each new search, and ends when the results do.
        .task(id: nearby.provenance) {
            await nearby.monitorMovement(position: { try await model.location.currentFix() })
        }
    }

    @ViewBuilder
    private func content(for summary: PrayerAssistantSummary, now: Date) -> some View {
        // Assessed once per render, from state the nearby model already holds. The engine is pure, so
        // this is arithmetic on values rather than anything that could start work or drift.
        let opportunity = nearby.opportunity(for: summary, now: now)

        VStack(alignment: .leading, spacing: Spacing.lg) {
            // `currentSalah`, not `current`: between sunrise and Dhuhr the most recent marker is
            // Sunrise, which is a boundary rather than a prayer. No heading at all is truthful there
            // — the "Next" block below still says what is coming and when.
            if let current = summary.currentSalah {
                VStack(alignment: .leading, spacing: 2) {
                    Text(current.prayer.displayNameKey(on: current.time))
                        .font(NiyyahFont.heroTitle)
                        .foregroundStyle(NiyyahColor.textPrimary)
                    Text(timeText(current.time))
                        .font(NiyyahFont.callout)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Next")
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textTertiary)
                Text("\(Text(summary.next.prayer.displayNameKey(on: summary.next.time))) · \(timeText(summary.next.time))")
                    .font(NiyyahFont.sectionTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                if summary.nextIsTomorrow {
                    Text("Tomorrow")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textTertiary)
                }
            }

            Text("\(PrayerTimeFormatter.unitCountdown(summary.timeUntilNext)) until \(Text(summary.next.prayer.displayNameKey(on: summary.next.time)))")
                .font(NiyyahFont.body)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            locationSection

            // Above the list on purpose: the conclusion first, the places it was drawn from below.
            // Renders nothing at all until a search has produced routed results.
            opportunitySection(opportunity)

            nearbySection

            // Was a development note saying the feature was unfinished. What remains is the part
            // that was always worth telling a user: where the data comes from, and that the times
            // here are the same ones Today shows rather than a second opinion.
            Text("Prayer times come from Rahmah's own engine — the same ones shown on Today. Nearby places come from OpenStreetMap, so coverage varies. Walking times and route distances come from Apple Maps.")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One line about whether the nearest verified walk fits before the next marker.
    ///
    /// Every case renders only what the engine actually produced. Where there are no facts there is
    /// no walking time on screen, because there is none in the value to read — the `.nearbySpaceWithoutRoute`
    /// case carries no duration at all, so a fabricated ETA is not something this view could print
    /// even by mistake.
    ///
    /// Nothing here re-decides anything. The wording maps one-to-one onto the engine's cases and adds
    /// no threshold, no comparison and no judgement of its own.
    @ViewBuilder
    private func opportunitySection(_ opportunity: PrayerOpportunity) -> some View {
        switch opportunity {
        case .noPrayerContext, .noNearbySpaces:
            // Nothing to say. Not a warning, not an empty state — the screen simply does not raise
            // the subject until it has something true to report.
            EmptyView()

        case .nearbySpaceWithoutRoute(let nearest, _):
            opportunityBlock(
                message: "This prayer space is nearby, but a walking route isn't available.",
                name: nearest.name,
                detail: nil
            )

        case .comfortableMargin(let facts):
            opportunityBlock(
                message: "You have enough time to reach a nearby prayer space.",
                name: facts.space.name,
                detail: facts.walkingMinutes
            )

        case .limitedMargin(let facts):
            opportunityBlock(
                message: "You can still make it, but the timing is a little tight.",
                name: facts.space.name,
                detail: facts.walkingMinutes
            )

        case .walkExceedsRemainingTime(let facts):
            // The walk and the prayer both come from the engine's own facts. Stated as a comparison
            // of two durations, which is all the data supports — not as a claim that a prayer will
            // be missed, which depends on when the prayer's validity actually ends.
            let marker = facts.context.nextMarker
            opportunityBlock(
                message: "This is a \(facts.walkingMinutes) min walk, which is longer than the time remaining before \(Text(marker.prayer.displayNameKey(on: marker.time))).",
                name: facts.space.name,
                detail: nil
            )
        }
    }

    private func opportunityBlock(
        message: LocalizedStringKey,
        name: String,
        detail minutes: Int?
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(message)
                .font(NiyyahFont.cardTitle)
                .foregroundStyle(NiyyahColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            if let minutes {
                Text("\(name) · \(minutes) min walk")
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
            } else {
                Text(name)
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var locationSection: some View {
        let context = locationContext

        VStack(alignment: .leading, spacing: 2) {
            Text("Location")
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textTertiary)

            if context.isPlaceholder {
                Text("Not set")
                    .font(NiyyahFont.sectionTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
            } else {
                Text(context.placeName)
                    .font(NiyyahFont.sectionTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
            }

            Text(locationDetail(for: context))
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            // The only thing on this screen that can produce a system prompt, and only when pressed.
            // Absent once granted (nothing to gain) and once denied (iOS will not ask again, so the
            // button would do nothing) — the denied case is told where to go instead.
            if context.canRequestPermission {
                // The nearby-search prompt, not the ordinary one: answering it must not take a fix
                // and adopt it as Home, replacing a chosen city or ending a trip.
                Button("Allow location") {
                    model.location.requestPermissionForNearbySearch()
                }
                .buttonStyle(SecondaryButtonStyle())
                .padding(.top, Spacing.xs)
            }
        }
    }

    // MARK: - Nearby prayer spaces

    @ViewBuilder
    private var nearbySection: some View {
        let context = locationContext

        VStack(alignment: .leading, spacing: Spacing.sm) {
            switch nearby.displayState {
            case .idle:
                // Nothing is searched on open. This button is the only thing that starts one.
                Button("Find places to pray nearby") { startSearch() }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(context.permission == .denied || context.permission == .unavailable)

                if context.permission == .denied {
                    Text("Nearby search needs your current location. Turn location on for Rahmah in Settings.")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let expiry = nearby.expiryNotice {
                    Text(Self.expiryText(expiry))
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(NearbySearchDisclosure.beforeSearching)
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)

            case .searching:
                HStack(spacing: Spacing.xs) {
                    ProgressView()
                    Text("Looking around you…")
                        .font(NiyyahFont.callout)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }

            case .results(let spaces):
                Text("Nearby places to pray")
                    .font(NiyyahFont.sectionTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)

                // Ordered by walking time once routes are in, nearest-first until then. Presentation
                // only: the shortlist that got routed was still chosen by straight-line distance.
                ForEach(PrayerSpaceRouting.displayOrder(spaces, routes: nearby.routes)) { space in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(space.name)
                            .font(NiyyahFont.cardTitle)
                            .foregroundStyle(NiyyahColor.textPrimary)

                        // Only when the name is the place's own. Under "Masjid Aysha" the word
                        // "Mosque" adds something; under "Mosque on Al Wasl Road" or a bare "Mosque"
                        // it repeats what the line above already said.
                        if space.hasProviderName && !space.hasGenericName {
                            Text(kindText(space.kind))
                                .font(NiyyahFont.caption)
                                .foregroundStyle(NiyyahColor.textTertiary)
                        }

                        // Walking time carries the weight, distance trails it. The list is ordered by
                        // walking time, so the number a reader scans first should be the one the
                        // order is actually built on — otherwise the sequence looks arbitrary.
                        //
                        // The distance that trails a walking time is the route's own. The
                        // straight-line figure is only ever shown on its own, and says so.
                        if let route = nearby.route(for: space) {
                            Text("\(route.walkingMinutes) min walk")
                                .font(NiyyahFont.captionStrong)
                                .foregroundStyle(NiyyahColor.textPrimary)
                            + Text(" · \(PrayerSpaceDistanceDescription.routed(route))")
                                .font(NiyyahFont.caption)
                                .foregroundStyle(NiyyahColor.textSecondary)
                        } else {
                            // No route came back, so there is no walking time to lead with and none
                            // is estimated.
                            Text("\(PrayerSpaceDistanceDescription.straightLine(space)) · no walking route")
                                .font(NiyyahFont.caption)
                                .foregroundStyle(NiyyahColor.textSecondary)
                        }

                        Button("Directions") { PrayerSpaceDirections.openInAppleMaps(space) }
                            .font(NiyyahFont.caption)
                            .foregroundStyle(NiyyahColor.accent)
                            .padding(.top, 2)
                            .accessibilityLabel("Directions to \(space.name)")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Spacing.xxs)
                }

                searchAgainButton
                OpenStreetMapAttribution()

            case .foundNothingMapped:
                // A successful search, not a failure. The wording matters: Rahmah did not find a
                // mapped prayer space, which is a statement about the map, not about the street.
                Text("No mapped prayer spaces found nearby.")
                    .font(NiyyahFont.cardTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                Text("There may still be places to pray nearby that aren't in our current map data.")
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                searchAgainButton
                OpenStreetMapAttribution()

            case .failed(let failure):
                Text(failureText(failure))
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if failure == .permissionNotGranted, context.canRequestPermission {
                    Button("Allow location") { model.location.requestPermissionForNearbySearch() }
                        .buttonStyle(SecondaryButtonStyle())
                } else {
                    searchAgainButton
                }
            }
        }
    }

    private var searchAgainButton: some View {
        Button("Search again") { startSearch() }
            .buttonStyle(SecondaryButtonStyle())
            .padding(.top, Spacing.xxs)
    }

    /// The single entry point into a search. The origin is the phone's own coordinate and there is
    /// no fallback: if it cannot be obtained the search reports why rather than quietly using the
    /// prayer-time city, which would list London's mosques to someone standing in Dubai.
    private func startSearch() {
        Task {
            await nearby.search(
                fix: { try await model.location.nearbySearchFix() },
                service: MusallaPrayerSpaceProvider(),
                routing: MapKitWalkingRouteProvider()
            )
        }
    }

    private static func expiryText(_ expiry: ResultExpiry) -> LocalizedStringKey {
        switch expiry {
        case .elapsedTime:
            "Your earlier results are out of date. Search again to see what is near you now."
        case .movement:
            "You've moved since the last search, so those results no longer apply. Search again to see what is near you now."
        }
    }

    private func kindText(_ kind: PrayerSpace.Kind) -> LocalizedStringKey {
        switch kind {
        case .mosque: "Mosque"
        case .musalla: "Musalla"
        // Unreachable in this milestone — no wired provider returns `.prayerRoom` yet. Present
        // because the switch is exhaustive, so the case that will matter most is already worded.
        case .prayerRoom: "Prayer room"
        case .unknown: "Prayer space"
        }
    }

    /// The wording now lives on `NearbyPrayerSpacesModel.Failure` so Today's card says the same thing
    /// for the same failure. Kept as a method here only because the call sites read better for it.
    private func failureText(_ failure: NearbyPrayerSpacesModel.Failure) -> LocalizedStringKey {
        failure.message
    }

    private func locationDetail(for context: PrayerAssistantLocationContext) -> LocalizedStringKey {
        switch context.source {
        case .live:
            return "From your device. Prayer times are calculated here."
        case .manual:
            return "Using the location you chose. Prayer times follow it wherever you are."
        case .travelling:
            return "A travel location is in use. Prayer times follow it until you return home."
        case .notSet:
            switch context.permission {
            case .notAsked:
                return "Rahmah is showing default times. Location lets it find nearby places to pray."
            case .denied:
                return "Location is off for Rahmah. Prayer times still work — turn location on in Settings if you would like nearby places to pray."
            case .unavailable:
                return "Location services are unavailable on this device. Prayer times still work."
            case .granted:
                return "Rahmah is showing default times until your location is set."
            }
        }
    }

    private func timeText(_ date: Date) -> String {
        PrayerTimeFormatter.time(date, timeZone: displayTimeZone, locale: model.settings.locale)
    }
}

#Preview {
    NavigationStack { PrayerIntelligenceView() }
        .environment(AppModel.preview)
}
