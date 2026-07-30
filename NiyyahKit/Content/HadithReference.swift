import Foundation

/// An authentic hadith citation: Arabic text, English translation, and the exact source reference
/// (collection + number). Lives in NiyyahKit (not the app target) so both the app UI and the widget
/// extension can show the same verified content — every instance here has been checked against
/// sunnah.com before being added; never invent or paraphrase a citation.
public struct HadithReference: Identifiable, Sendable {
    public let id: String
    public let arabic: String
    public let translation: LocalizedStringResource
    public let citation: LocalizedStringResource
    /// Optional bundled photo shown as a header strip above the text in the app (see
    /// `PhotoHeaderCard`). Optional and defaulted because the widget renders these same references
    /// as plain text — it has neither the room nor the rendering modes for photography.
    public let photoAssetName: String?

    public init(
        id: String,
        arabic: String,
        translation: LocalizedStringResource,
        citation: LocalizedStringResource,
        photoAssetName: String? = nil
    ) {
        self.id = id
        self.arabic = arabic
        self.translation = translation
        self.citation = citation
        self.photoAssetName = photoAssetName
    }
}

/// A small, curated, verified pool — every entry checked against sunnah.com. Kept intentionally short
/// rather than exhaustive: quality and accuracy over breadth. Extend carefully, verifying each new
/// entry the same way (see README §Islamic content).
public enum HadithLibrary {

    /// The hadith on intention — agreed upon by al-Bukhārī and Muslim, traditionally placed first in
    /// hadith collections since every act of worship depends on it.
    public static let intention = HadithReference(
        id: "intention",
        arabic: "إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى",
        translation: "Actions are but by intentions, and every person will have only what they intended.",
        citation: "Ṣaḥīḥ al-Bukhārī 1; Ṣaḥīḥ Muslim 1907 — narrated by ʿUmar ibn al-Khaṭṭāb (raḍiya Allāhu ʿanh)",
        photoAssetName: "hadith_intention"
    )

    /// The companions hastening to the mosque the moment the adhan was called — directly on-theme for
    /// "prayer time is approaching."
    public static let hasteningToPrayer = HadithReference(
        id: "hasteningToPrayer",
        arabic: "كَانَ الْمُؤَذِّنُ إِذَا أَذَّنَ قَامَ نَاسٌ مِنْ أَصْحَابِ النَّبِيِّ صلى الله عليه وسلم يَبْتَدِرُونَ السَّوَارِيَ",
        translation: "When the Mu'adhin pronounced the Adhan, some of the companions of the Prophet ﷺ would proceed to the pillars of the mosque, hastening.",
        citation: "Ṣaḥīḥ al-Bukhārī 625 — narrated by Anas ibn Mālik",
        photoAssetName: "hadith_hastening"
    )

    /// The Prophet ﷺ's own words as a prayer time neared — his eagerness for the relief of prayer.
    public static let comfortUsWithPrayer = HadithReference(
        id: "comfortUsWithPrayer",
        arabic: "قُمْ يَا بِلَالُ فَأَرِحْنَا بِالصَّلَاةِ",
        translation: "Stand, O Bilal, and comfort us with the prayer.",
        citation: "Sunan Abī Dāwūd 4986 — graded ṣaḥīḥ by Shuʿayb al-Arnaʾūṭ",
        photoAssetName: "hadith_comfort"
    )

    /// Faith and brotherhood — one of Islam's most widely known hadiths.
    public static let loveForYourBrother = HadithReference(
        id: "loveForYourBrother",
        arabic: "لَا يُؤْمِنُ أَحَدُكُمْ حَتَّى يُحِبَّ لِأَخِيهِ مَا يُحِبُّ لِنَفْسِهِ",
        translation: "None of you truly believes until he wishes for his brother what he wishes for himself.",
        citation: "Ṣaḥīḥ al-Bukhārī 13 — narrated by Anas ibn Mālik",
        photoAssetName: "hadith_brother"
    )

    /// Speech and silence — a concise, practical daily reminder.
    public static let speakGoodOrBeSilent = HadithReference(
        id: "speakGoodOrBeSilent",
        arabic: "مَنْ كَانَ يُؤْمِنُ بِاللَّهِ وَالْيَوْمِ الْآخِرِ فَلْيَقُلْ خَيْرًا أَوْ لِيَصْمُتْ",
        translation: "Whoever believes in Allah and the Last Day should speak good or remain silent.",
        citation: "Ṣaḥīḥ al-Bukhārī 6018 — narrated by Abū Hurayrah",
        photoAssetName: "hadith_speak"
    )

    /// The two verified candidates for "prayer time approaching" — rotated rather than picking one.
    public static let prayerApproachingPool: [HadithReference] = [hasteningToPrayer, comfortUsWithPrayer]

    /// The rotation shown on the in-app hadith card.
    public static let rotationPool: [HadithReference] = [
        intention, hasteningToPrayer, comfortUsWithPrayer, loveForYourBrother, speakGoodOrBeSilent
    ]

    /// Deterministic pick that advances every hour, and is stable within that hour so the card doesn't
    /// change while it's being read.
    ///
    /// Derived from the local hour rather than `Date.timeIntervalSince1970 / 3600`, so the change lands
    /// on the clock hour the user actually sees (some zones are offset by :30 or :45, where a UTC-based
    /// bucket would flip mid-hour).
    ///
    /// Note the pool currently holds five entries, so the cycle repeats every five hours and each
    /// hadith recurs several times a day. That's a content question rather than a code one: widen
    /// `rotationPool` to lengthen the cycle, verifying each addition against sunnah.com first.
    public static func current(for date: Date, calendar: Calendar = .current) -> HadithReference {
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        let hour = calendar.component(.hour, from: date)
        return rotationPool[(day * 24 + hour) % rotationPool.count]
    }

    /// Deterministic pick between the prayer-approaching candidates, varied by which prayer it is so
    /// the same one doesn't always show for the same prayer two days running.
    public static func prayerApproaching(for date: Date, calendar: Calendar = .current) -> HadithReference {
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return prayerApproachingPool[day % prayerApproachingPool.count]
    }
}
