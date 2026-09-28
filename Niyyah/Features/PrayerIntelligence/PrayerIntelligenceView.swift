import SwiftUI

/// Prayer Intelligence, Milestone 2: the shell.
///
/// This screen exists to prove one thing — that the feature can be reached, drawn and left again
/// without touching anything else in Rahmah. It reads no prayer times, asks for no location, calls no
/// service and stores nothing. Every one of those arrives in a later milestone, behind the same flag
/// that already hides this.
///
/// Deliberately built from the existing design language rather than a new one: `ScrollView` over a
/// `NiyyahColor.canvas` background with an inline title, the same shape as `AboutView` and
/// `PrivacyView`. Because every colour here is one of the app's semantic tokens, light and dark are
/// correct by construction — there is no literal colour in this file to get wrong.
struct PrayerIntelligenceView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Rahmah will help you find the best opportunity to perform your next prayer.")
                    .font(NiyyahFont.body)
                    .foregroundStyle(NiyyahColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Prayer Intelligence is under development.")
                    .font(NiyyahFont.callout)
                    .foregroundStyle(NiyyahColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.screenMargin)
        }
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Prayer Assistant")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { PrayerIntelligenceView() }
}
