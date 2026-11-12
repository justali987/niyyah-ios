import SwiftUI

/// The Family shelf: a few short clips, grouped into series.
///
/// Presented as a sheet from the Today card rather than as a sixth tab — the tab bar is already at
/// five, and this is a section a parent opens deliberately, not one of the app's primary
/// destinations.
///
/// Two things can close the shelf, and both are shown plainly rather than as a locked padlock with
/// no explanation: the daily limit being used up, and (if the parent turned it on) today's prayer not
/// being logged yet.
struct FamilyShelfView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var playingClip: FamilyClip?
    @State private var showParentGate = false

    /// Set when a clip is tapped while the call to prayer is sounding. Shown rather than silently
    /// ignored: a tile that does nothing when pressed is indistinguishable from a broken one.
    @State private var athanIsCalling = false

    private var settings: SettingsStore { model.settings }
    private var preferences: FamilyPreferences { settings.familyPreferences }
    private var timeZone: TimeZone { settings.effectiveLocation.timeZone }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    if let message = blockingMessage {
                        blockedCard(message)
                    }

                    ForEach(FamilyLibrary.populatedSeries(matching: preferences.ageFilter)) { series in
                        seriesShelf(series)
                    }

                    footnote

                    Color.clear.frame(height: Spacing.xl)
                }
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.top, Spacing.md)
            }
            .background(NiyyahColor.canvas.ignoresSafeArea())
            .navigationTitle("Family")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showParentGate = true
                    } label: {
                        Image(systemName: "person.badge.key")
                    }
                    .accessibilityLabel("Parent settings")
                }
            }
            .fullScreenCover(item: $playingClip) { clip in
                ClipPlayerView(clip: clip)
            }
            .sheet(isPresented: $showParentGate) {
                ParentGateView { FamilySettingsView() }
            }
            .alert("It’s athan time", isPresented: $athanIsCalling) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The call to prayer is sounding. The clip will be here when it finishes.")
            }
        }
    }

    // MARK: - Availability

    /// Whether at least one prayer has been logged today. Tracking being off means there are no logs
    /// to read, so the prayer-linked unlock can't apply — it reports "satisfied" rather than locking
    /// the shelf forever. Family settings disables that toggle in the same case, so the two agree.
    private var hasLoggedPrayerToday: Bool {
        guard settings.trackingEnabled else { return true }
        guard let journal = model.journal else { return true }
        return !journal.loggedPrayers(forDay: Date()).isEmpty
    }

    private var remainingSeconds: Double {
        model.familyWatch.remainingSeconds(
            limitMinutes: preferences.dailyLimitMinutes,
            timeZone: timeZone
        )
    }

    private var blockingMessage: LocalizedStringKey? {
        if preferences.requirePrayerLogged && !hasLoggedPrayerToday {
            return "Clips open once today's prayer is logged."
        }
        if remainingSeconds <= 0 {
            return "That's screen time for today. More tomorrow."
        }
        return nil
    }

    private var isPlayable: Bool { blockingMessage == nil }

    // MARK: - Pieces

    private func blockedCard(_ message: LocalizedStringKey) -> some View {
        NiyyahCard {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "moon.zzz")
                    .foregroundStyle(NiyyahColor.accent)
                Text(message)
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func seriesShelf(_ series: ClipSeries) -> some View {
        NiyyahSection(title: LocalizedStringKey(String(localized: series.title)),
                      subtitle: LocalizedStringKey(String(localized: series.blurb))) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(FamilyLibrary.clips(in: series, matching: preferences.ageFilter)) { clip in
                        tile(clip)
                    }
                }
                .padding(.vertical, Spacing.xxs)
                // Content keeps the screen margin…
                .padding(.horizontal, Spacing.screenMargin)
            }
            // …while the scroll area bleeds to the screen edge, so tiles slide under the margin
            // instead of clipping at it.
            .padding(.horizontal, -Spacing.screenMargin)
        }
    }

    private func tile(_ clip: FamilyClip) -> some View {
        Button {
            Haptics.light()
            // A clip must not start over the athan. Checked here as well as inside the player,
            // because these are two different moments: starting one during the call, and the call
            // arriving during one.
            guard !model.athan.isSoundingAthan else {
                athanIsCalling = true
                return
            }
            playingClip = clip
        } label: {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                ZStack {
                    RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        .fill(NiyyahColor.emeraldSoft)
                    Image(systemName: clip.posterSymbol)
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(NiyyahColor.emerald)
                        .symbolRenderingMode(.hierarchical)
                }
                .frame(width: 148, height: 100)

                Text(clip.title)
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2, reservesSpace: true)

                Text(durationLabel(clip.duration))
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textTertiary)
            }
            .frame(width: 148, alignment: .leading)
            .opacity(isPlayable ? 1 : 0.4)
        }
        .buttonStyle(.plain)
        .disabled(!isPlayable)
        .accessibilityElement(children: .combine)
    }

    private func durationLabel(_ duration: TimeInterval) -> String {
        let seconds = Int(duration.rounded())
        return seconds < 60
            ? String(localized: "\(seconds) sec")
            : String(localized: "\(seconds / 60) min \(seconds % 60) sec")
    }

    private var footnote: some View {
        Text("No ads, no autoplay, nothing tracked. Clips play from the app itself, so they work with no signal.")
            .font(NiyyahFont.caption)
            .foregroundStyle(NiyyahColor.textTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    FamilyShelfView()
        .environment(AppModel.preview)
}
