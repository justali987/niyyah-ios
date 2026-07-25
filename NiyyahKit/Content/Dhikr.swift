import Foundation

/// Which moment of the day a remembrance (dhikr) belongs to — drives when the widget and app surface
/// it. Matches categories from *Ḥiṣn al-Muslim* (Fortress of the Muslim), the standard reference this
/// content is drawn from.
public enum DhikrCategory: String, Sendable {
    case morning, evening, beforeSleep, wakingUp, leavingHome, enteringHome
}

/// A single authentic remembrance: Arabic, transliteration, translation, and its exact hadith/Quran
/// reference. Every entry here is drawn from *Ḥiṣn al-Muslim* as hosted on sunnah.com, itself sourced
/// from Bukhari/Muslim/Abu Dawud/Tirmidhi/Nasa'i — never app-authored wording.
public struct Dhikr: Identifiable, Sendable {
    public let id: String
    public let category: DhikrCategory
    public let arabic: String
    public let transliteration: String
    public let translation: LocalizedStringResource
    public let citation: LocalizedStringResource
    /// How many times it's traditionally recited (1 when not repeated).
    public let repeatCount: Int

    public init(
        id: String, category: DhikrCategory, arabic: String, transliteration: String,
        translation: LocalizedStringResource, citation: LocalizedStringResource, repeatCount: Int = 1
    ) {
        self.id = id
        self.category = category
        self.arabic = arabic
        self.transliteration = transliteration
        self.translation = translation
        self.citation = citation
        self.repeatCount = repeatCount
    }
}

/// A small, curated selection from *Ḥiṣn al-Muslim* — not the full ~267-item book, which would
/// overwhelm a "calm, not exhaustive" app (see Niyyah's founding principle in the README). Chosen for
/// being both short enough to read on a Home Screen widget and among the best-known/most-cited in the
/// collection. Extendable later; keep each new addition sourced the same way (Hisn al-Muslim number
/// cross-checked against sunnah.com).
public enum AdhkarLibrary {

    public static let morning: [Dhikr] = [
        Dhikr(
            id: "morning.ayatKursi",
            category: .morning,
            arabic: "اللّهُ لاَ إِلَـهَ إِلاَّ هُوَ الْحَيُّ الْقَيُّومُ لاَ تَأْخُذُهُ سِنَةٌ وَلاَ نَوْمٌ",
            transliteration: "Allāhu lā ilāha illā huwal-Ḥayyul-Qayyūm, lā ta'khudhuhu sinatun wa lā nawm...",
            translation: "Allah! There is none worthy of worship but He, the Ever-Living, the Sustainer. Neither slumber nor sleep overtakes Him... (Ayat al-Kursi)",
            citation: "Al-Qur'an 2:255 — Hisn al-Muslim 75"
        ),
        Dhikr(
            id: "morning.newDay",
            category: .morning,
            arabic: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ",
            transliteration: "Aṣbaḥnā wa aṣbaḥal-mulku lillāh, walḥamdu lillāh, lā ilāha illallāhu waḥdahu lā sharīka lah...",
            translation: "We have entered a new day and with it all dominion is Allah's. Praise is to Allah. None has the right to be worshipped but Allah alone.",
            citation: "Ṣaḥīḥ Muslim 4/2088 — Hisn al-Muslim 77"
        ),
        Dhikr(
            id: "morning.byYouWeLive",
            category: .morning,
            arabic: "اللّهُـمَّ بِكَ أَصْـبَحْنا وَبِكَ أَمْسَـينا، وَبِكَ نَحْـيا وَبِكَ نَمـوتُ وَإِلَـيْكَ النِّـشور",
            transliteration: "Allāhumma bika aṣbaḥnā, wa bika amsaynā, wa bika naḥyā, wa bika namūt, wa ilaykan-nushūr.",
            translation: "O Allah, by You we enter the morning, by You we live and by You we die, and to You is the Final Return.",
            citation: "Sahih At-Tirmidhi 3/142 — Hisn al-Muslim 78"
        ),
        Dhikr(
            id: "morning.sayyidulIstighfar",
            category: .morning,
            arabic: "اللّهـمَّ أَنْتَ رَبِّـي لا إلهَ إلاّ أَنْتَ، خَلَقْتَنـي وَأَنا عَبْـدُك",
            transliteration: "Allāhumma anta Rabbī lā ilāha illā ant, khalaqtanī wa anā ʿabduk...",
            translation: "O Allah, You are my Lord, there is none worthy of worship but You. You created me and I am Your slave. (Sayyid al-Istighfar — the best form of seeking forgiveness)",
            citation: "Ṣaḥīḥ al-Bukhārī 7/150 — Hisn al-Muslim 79"
        ),
        Dhikr(
            id: "morning.subhanallah",
            category: .morning,
            arabic: "سُبْحـانَ اللهِ وَبِحَمْـدِهِ",
            transliteration: "Subḥānallāhi wa biḥamdih.",
            translation: "Glory is to Allah and praise is to Him.",
            citation: "Ṣaḥīḥ al-Bukhārī 4/2071 — Hisn al-Muslim 91",
            repeatCount: 100
        )
    ]

    /// The same five moments, in their evening wording (Hisn al-Muslim gives most morning duas a
    /// paired evening form — swapping "aṣbaḥnā" for "amsaynā" and similar).
    public static let evening: [Dhikr] = [
        Dhikr(
            id: "evening.ayatKursi",
            category: .evening,
            arabic: "اللّهُ لاَ إِلَـهَ إِلاَّ هُوَ الْحَيُّ الْقَيُّومُ لاَ تَأْخُذُهُ سِنَةٌ وَلاَ نَوْمٌ",
            transliteration: "Allāhu lā ilāha illā huwal-Ḥayyul-Qayyūm, lā ta'khudhuhu sinatun wa lā nawm...",
            translation: "Allah! There is none worthy of worship but He, the Ever-Living, the Sustainer. Neither slumber nor sleep overtakes Him... (Ayat al-Kursi — recited morning and evening alike)",
            citation: "Al-Qur'an 2:255 — Hisn al-Muslim 75"
        ),
        Dhikr(
            id: "evening.newNight",
            category: .evening,
            arabic: "أَمْسَيْـنا وَأَمْسـى المُـلكُ للهِ رَبِّ العـالَمـين، لاَ إِلَهَ إلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ",
            transliteration: "Amsaynā wa amsal-mulku lillāhi Rabbil-ʿālamīn, lā ilāha illallāhu waḥdahu lā sharīka lah...",
            translation: "We have entered the evening and with it all dominion belongs to Allah, Lord of all that exists. None has the right to be worshipped but Allah alone.",
            citation: "Ṣaḥīḥ Muslim 4/2088 — Hisn al-Muslim 77"
        ),
        Dhikr(
            id: "evening.byYouWeLive",
            category: .evening,
            arabic: "اللهم بك أمسينا وبك أصبحنا وبك نحيا وبك نموت وإليك المصير",
            transliteration: "Allāhumma bika amsaynā wa bika aṣbaḥnā, wa bika naḥyā, wa bika namūt, wa ilaykal-maṣīr.",
            translation: "O Allah, by You we enter the evening, by You we live and by You we die, and to You is our fate.",
            citation: "Sahih At-Tirmidhi 3/142 — Hisn al-Muslim 78"
        ),
        Dhikr(
            id: "evening.sayyidulIstighfar",
            category: .evening,
            arabic: "اللّهـمَّ أَنْتَ رَبِّـي لا إلهَ إلاّ أَنْتَ، خَلَقْتَنـي وَأَنا عَبْـدُك",
            transliteration: "Allāhumma anta Rabbī lā ilāha illā ant, khalaqtanī wa anā ʿabduk...",
            translation: "O Allah, You are my Lord, there is none worthy of worship but You. You created me and I am Your slave. (Sayyid al-Istighfar, recited with conviction in the evening)",
            citation: "Ṣaḥīḥ al-Bukhārī 7/150 — Hisn al-Muslim 79"
        ),
        Dhikr(
            id: "evening.subhanallah",
            category: .evening,
            arabic: "سُبْحـانَ اللهِ وَبِحَمْـدِهِ",
            transliteration: "Subḥānallāhi wa biḥamdih.",
            translation: "Glory is to Allah and praise is to Him.",
            citation: "Ṣaḥīḥ al-Bukhārī 4/2071 — Hisn al-Muslim 91",
            repeatCount: 100
        )
    ]

    public static let beforeSleep: [Dhikr] = [
        Dhikr(
            id: "sleep.byYourName",
            category: .beforeSleep,
            arabic: "بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي، وَبِكَ أَرْفَعُهُ",
            transliteration: "Bismika Rabbī waḍaʿtu janbī, wa bika arfaʿuh.",
            translation: "With Your Name, my Lord, I lay myself down, and with Your Name I rise.",
            citation: "Ṣaḥīḥ al-Bukhārī 11/126; Ṣaḥīḥ Muslim 4/2084 — Hisn al-Muslim 102"
        ),
        Dhikr(
            id: "sleep.ayatKursi",
            category: .beforeSleep,
            arabic: "اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ الْحَيُّ الْقَيُّومُ",
            transliteration: "Allāhu lā ilāha illā huwal-Ḥayyul-Qayyūm...",
            translation: "Allah! There is none worthy of worship but He, the Ever-Living, the Sustainer... Whoever reads this before sleep will have a guardian from Allah, and Satan will not come near until morning.",
            citation: "Al-Qur'an 2:255 — Hisn al-Muslim 100"
        ),
        Dhikr(
            id: "sleep.myLordYouCreatedMySoul",
            category: .beforeSleep,
            arabic: "اللَّهُمَّ إِنَّكَ خَلَقْتَ نَفْسِي وَأَنْتَ تَوَفَّاهَا، لَكَ مَمَاتُهَا وَمَحْياهَا",
            transliteration: "Allāhumma innaka khalaqta nafsī wa anta tawaffāhā, laka mamātuhā wa maḥyāhā.",
            translation: "O Allah, You have created my soul and You take it back. Unto You is its death and its life.",
            citation: "Ṣaḥīḥ Muslim 4/2083 — Hisn al-Muslim 101"
        )
    ]

    public static let wakingUp: [Dhikr] = [
        Dhikr(
            id: "wake.praise",
            category: .wakingUp,
            arabic: "الحَمْـدُ لِلّهِ الّذي أَحْـيانا بَعْـدَ ما أَماتَـنا وَإليه النُّـشور",
            transliteration: "Alḥamdu lillāhil-ladhī 'aḥyānā baʿda mā 'amātanā wa ilayhin-nushūr.",
            translation: "Praise is to Allah Who gives us life after He has caused us to die, and to Him is the return.",
            citation: "Ṣaḥīḥ al-Bukhārī, Ṣaḥīḥ Muslim 4/2083 — Hisn al-Muslim 1"
        )
    ]

    public static let leavingHome: [Dhikr] = [
        Dhikr(
            id: "leaving.trust",
            category: .leavingHome,
            arabic: "بِسْمِ اللهِ، تَوَكَّلْـتُ عَلى اللهِ، وَلا حَوْلَ وَلا قُـوَّةَ إِلاّ بِالله",
            transliteration: "Bismillāhi, tawakkaltu ʿalallāhi, wa lā ḥawla wa lā quwwata illā billāh.",
            translation: "In the Name of Allah, I have placed my trust in Allah, there is no might and no power except by Allah.",
            citation: "Sunan Abī Dāwūd 4/325; Sahih At-Tirmidhi 3/151 — Hisn al-Muslim 16"
        )
    ]

    public static let enteringHome: [Dhikr] = [
        Dhikr(
            id: "entering.trust",
            category: .enteringHome,
            arabic: "بِسْـمِ اللهِ وَلَجْنـا، وَبِسْـمِ اللهِ خَـرَجْنـا، وَعَلـى رَبِّنـا تَوَكّلْـنا",
            transliteration: "Bismillāhi walajnā, wa bismillāhi kharajnā, wa ʿala Rabbinā tawakkalnā.",
            translation: "In the Name of Allah we enter, in the Name of Allah we leave, and upon our Lord we depend.",
            citation: "Sunan Abī Dāwūd 4/325 — Hisn al-Muslim 18"
        )
    ]

    public static func dhikr(for category: DhikrCategory) -> [Dhikr] {
        switch category {
        case .morning: morning
        case .evening: evening
        case .beforeSleep: beforeSleep
        case .wakingUp: wakingUp
        case .leavingHome: leavingHome
        case .enteringHome: enteringHome
        }
    }

    /// Deterministic pick within a category so it's stable across a day's redraws, varied by day so
    /// consecutive days don't repeat the same one.
    public static func ofTheDay(in category: DhikrCategory, for date: Date, calendar: Calendar = .current) -> Dhikr {
        let pool = dhikr(for: category)
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return pool[day % pool.count]
    }
}
