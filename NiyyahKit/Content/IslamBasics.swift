import Foundation

/// A single foundational point — a pillar of practice or an article of belief.
public struct FoundationPoint: Identifiable, Sendable {
    public let id: String
    public let title: LocalizedStringResource
    public let arabic: String
    public let summary: LocalizedStringResource

    public init(id: String, title: LocalizedStringResource, arabic: String, summary: LocalizedStringResource) {
        self.id = id
        self.title = title
        self.arabic = arabic
        self.summary = summary
    }
}

/// The Five Pillars (Arkān al-Islām) and Six Articles of Faith (Arkān al-Īmān) — the mainstream Sunni
/// articulation of Islam's foundations, taught essentially identically across the overwhelming
/// majority of the global Muslim community. Kept intentionally brief and factual — a primer, not a
/// theology course — matching Niyyah's existing "avoid claims that require scholarly interpretation"
/// principle (see README §Islamic content).
public enum IslamBasics {
    public static let fivePillars: [FoundationPoint] = [
        FoundationPoint(
            id: "shahada",
            title: "Shahada — the testimony of faith",
            arabic: "أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا اللَّٰهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّٰهِ",
            summary: "Bearing witness that there is no god but Allah, and that Muhammad ﷺ is His messenger — the foundation everything else rests on."
        ),
        FoundationPoint(
            id: "salah",
            title: "Salah — the five daily prayers",
            arabic: "الصَّلَاة",
            summary: "Fajr, Dhuhr, Asr, Maghrib and Isha, at their appointed times — what the rest of this app is built around."
        ),
        FoundationPoint(
            id: "zakat",
            title: "Zakat — almsgiving",
            arabic: "الزَّكَاة",
            summary: "A portion of savable wealth given to those in need each year, once it exceeds a threshold (nisab) — see the Zakat calculator."
        ),
        FoundationPoint(
            id: "sawm",
            title: "Sawm — fasting in Ramadan",
            arabic: "صَوْمُ رَمَضَان",
            summary: "Abstaining from food, drink and other things from dawn to sunset throughout the month of Ramadan."
        ),
        FoundationPoint(
            id: "hajj",
            title: "Hajj — pilgrimage to Makkah",
            arabic: "الْحَجّ",
            summary: "A pilgrimage to Makkah once in a lifetime, for those who are physically and financially able."
        )
    ]

    public static let sixArticles: [FoundationPoint] = [
        FoundationPoint(id: "belief.allah", title: "Belief in Allah", arabic: "الإيمان بالله", summary: "The One God, without partner or equal."),
        FoundationPoint(id: "belief.angels", title: "Belief in the Angels", arabic: "الإيمان بالملائكة", summary: "Beings created by Allah who carry out His commands."),
        FoundationPoint(id: "belief.books", title: "Belief in the Revealed Books", arabic: "الإيمان بالكتب", summary: "Including the Quran as the final, preserved revelation."),
        FoundationPoint(id: "belief.messengers", title: "Belief in the Messengers", arabic: "الإيمان بالرسل", summary: "From Adam to Muhammad ﷺ, the final prophet."),
        FoundationPoint(id: "belief.lastDay", title: "Belief in the Last Day", arabic: "الإيمان باليوم الآخر", summary: "Resurrection and accountability for one's deeds."),
        FoundationPoint(id: "belief.qadar", title: "Belief in Divine Decree", arabic: "الإيمان بالقدر", summary: "That Allah's knowledge and will encompass all that happens, alongside human free will and responsibility.")
    ]
}
