import SwiftUI

/// The full morning or evening sitting, read straight through in the order Hisn al-Muslim gives them
/// — 26 adhkar in the morning, 24 in the evening.
///
/// This is the screen the Today card links into. The card rotates one dhikr an hour so the tab stays
/// calm; this is where someone actually sits down and reads the set, which is how the morning and
/// evening adhkar are meant to be said.
struct AdhkarListView: View {
    let category: DhikrCategory

    private var items: [Dhikr] { AdhkarLibrary.dhikr(for: category) }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.lg) {
                header

                ForEach(Array(items.enumerated()), id: \.element.id) { index, dhikr in
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(verbatim: "\(index + 1)")
                            .font(NiyyahFont.captionStrong)
                            .foregroundStyle(NiyyahColor.textTertiary)
                        DhikrCard(dhikr: dhikr, style: .full)
                    }
                }

                attribution
            }
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.bottom, Spacing.xxl)
        }
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var title: LocalizedStringKey {
        category == .evening ? "Evening adhkar" : "Morning adhkar"
    }

    private var header: some View {
        Text(
            category == .evening
                ? "The evening remembrance, in order. Said between ʿAsr and sunset."
                : "The morning remembrance, in order. Said between Fajr and sunrise."
        )
        .font(NiyyahFont.callout)
        .foregroundStyle(NiyyahColor.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, Spacing.xs)
    }

    /// Shown, not buried in a settings screen: the text isn't ours and the licence asks for credit.
    private var attribution: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text("Text from Ḥiṣn al-Muslim (Fortress of the Muslim) by Saʿīd ibn ʿAlī ibn Wahf al-Qaḥṭānī.")
            Text("Every dua above carries its own reference. Where scholars have graded the chain, the grading is quoted with it.")
        }
        .font(NiyyahFont.caption)
        .foregroundStyle(NiyyahColor.textTertiary)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, Spacing.md)
    }
}

#Preview {
    NavigationStack { AdhkarListView(category: .morning) }
}
