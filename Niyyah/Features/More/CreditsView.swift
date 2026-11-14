import SwiftUI

/// Where every piece of content Rahmah didn't write itself is named, with its source and its terms.
///
/// Partly an obligation and partly a principle. alquran.cloud's terms ask that a republished
/// translation attribute the translator by name, and OpenStreetMap's ODbL requires its attribution
/// outright (that one is also shown in place, under the prayer-space list, where the data is used).
/// Beyond the requirements: an app that quotes scripture, hadith and a published translation should
/// be able to say exactly where each came from. A reader who wants to check a rendering against the
/// printed original needs to know which rendering it is.
struct CreditsView: View {
    var body: some View {
        List {
            Section {
                credit(
                    "Quran text",
                    detail: "The Uthmani mushaf, via alquran.cloud.",
                    terms: "Free to use, including commercially, with the source acknowledged."
                )
                credit(
                    "Quran translation",
                    detail: "Saheeh International, via alquran.cloud.",
                    terms: "Attributed by translator name, as their terms ask."
                )
                credit(
                    "Recitation",
                    detail: "Mishary Rashid Alafasy, via alquran.cloud.",
                    terms: "Copyright remains with the reciter."
                )
                credit(
                    "IndoPak script",
                    detail: "quran.com.",
                    terms: "Used for the IndoPak reading option only."
                )
                credit(
                    "Amiri Quran",
                    detail: "The Quranic typeface, by the Amiri Project. Used for the Uthmani script.",
                    terms: "SIL Open Font License 1.1."
                )
                credit(
                    "Scheherazade New",
                    detail: "By SIL Global. Used for the IndoPak script.",
                    terms: "SIL Open Font License 1.1."
                )
            } header: {
                Text("Quran")
            } footer: {
                Text("The Quran section is the one part of Rahmah that needs the internet. Nothing about you is sent with the request — only the surah number.")
            }

            Section("Remembrance and hadith") {
                credit(
                    "Adhkar",
                    detail: "Ḥiṣn al-Muslim (Fortress of the Muslim), by Saʿīd bin ʿAlī bin Wahf al-Qaḥṭānī.",
                    terms: "Each dua carries its own Hisn al-Muslim number and hadith reference."
                )
                credit(
                    "Hadith",
                    detail: "Ṣaḥīḥ al-Bukhārī, Ṣaḥīḥ Muslim, Sunan Abī Dāwūd and others, cross-checked against sunnah.com.",
                    terms: "Always quoted with its exact source — never paraphrased as scripture."
                )
            }

            Section("The call to prayer") {
                credit(
                    "Adhan",
                    detail: "Recited by Sayed Walid Rahimi, commissioned for Rahmah.",
                    terms: "Recorded for this app, with full rights assigned in writing. Fajr has its own recitation."
                )
            }

            Section("Maps and places") {
                credit(
                    "Prayer spaces",
                    detail: "Map data © OpenStreetMap contributors.",
                    terms: "Open Database Licence (ODbL)."
                )
                credit(
                    "Maps",
                    detail: "Apple Maps.",
                    terms: "Used for the Qibla map, and for walking times and route distances to nearby prayer spaces."
                )
            }

            Section("Software and artwork") {
                credit(
                    "Lottie",
                    detail: "Airbnb's animation library.",
                    terms: "Apache License 2.0."
                )
                credit(
                    "Family animations",
                    detail: "Free animations from LottieFiles, by their individual creators.",
                    terms: "Lottie Simple License — free for commercial use."
                )
            }

            Section {
                Text("If you believe something here is credited wrongly, or should not be here at all, please write to us and we will put it right.")
                    .font(NiyyahFont.caption)
                    .foregroundStyle(NiyyahColor.textSecondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Credits")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func credit(_ title: LocalizedStringKey, detail: LocalizedStringKey, terms: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(NiyyahFont.cardTitle)
                .foregroundStyle(NiyyahColor.textPrimary)
            Text(detail)
                .font(NiyyahFont.callout)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(terms)
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack { CreditsView() }
}
