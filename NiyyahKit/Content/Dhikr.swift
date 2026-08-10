import Foundation

/// Which moment of the day a remembrance (dhikr) belongs to — drives when the widget and app surface
/// it. Matches categories from *Ḥiṣn al-Muslim* (Fortress of the Muslim), the standard reference this
/// content is drawn from.
public enum DhikrCategory: String, Sendable {
    case morning, evening, beforeSleep, wakingUp, leavingHome, enteringHome
}

/// A single authentic remembrance: Arabic, transliteration, translation, and its exact hadith/Quran
/// reference. Every entry is drawn from *Ḥiṣn al-Muslim*, itself sourced from
/// Bukhari/Muslim/Abu Dawud/Tirmidhi/Nasa'i — never app-authored wording.
///
/// `translation` and `citation` are plain `String`, not `LocalizedStringResource`, and that is
/// deliberate: these are *published* translations of scripture and hadith. Routing them through the
/// app's string catalogue would invite them to be re-translated per language by whoever edits it
/// next, which is exactly what must never happen to religious text. When Rahmah gains a second
/// language, these fields need a published translation in that language — not a translated key.
public struct Dhikr: Identifiable, Sendable, Hashable {
    public let id: String
    public let category: DhikrCategory
    public let arabic: String
    public let transliteration: String
    public let translation: String
    /// The hadith/Quran reference. Never empty — a dhikr without its source doesn't ship.
    public let citation: String
    /// The narrated virtue (*faḍl*) of saying it, where the source reports one.
    public let virtue: String?
    /// How many times it's traditionally recited (1 when not repeated).
    public let repeatCount: Int

    public init(
        id: String, category: DhikrCategory, arabic: String, transliteration: String,
        translation: String, citation: String, virtue: String? = nil, repeatCount: Int = 1
    ) {
        self.id = id
        self.category = category
        self.arabic = arabic
        self.transliteration = transliteration
        self.translation = translation
        self.citation = citation
        self.virtue = virtue
        self.repeatCount = repeatCount
    }
}

extension DhikrCategory {
    /// Keeps the rotation of one category from moving in lockstep with another's. Without it, morning
    /// and evening would advance on the same index and you'd see the paired "aṣbaḥnā"/"amsaynā" forms
    /// of the same dua on the same day, every day.
    var rotationOffset: Int {
        switch self {
        case .morning: 0
        case .evening: 11
        case .beforeSleep: 5
        case .wakingUp: 2
        case .leavingHome: 7
        case .enteringHome: 3
        }
    }
}

/// The adhkar Rahmah ships.
///
/// `morning` and `evening` are the **complete** Hisn al-Muslim sittings — 26 and 24 respectively —
/// generated from the dataset named in AdhkarLibrary+Generated.swift. That is a deliberate exception
/// to the app's "calm, not exhaustive" principle: the morning and evening adhkar are recited as a set,
/// in order, and an app that shows five of the twenty-six isn't being calm, it's being incomplete.
///
/// The remaining categories below are still a small curated selection, and are the ones to extend
/// next. Keep every addition sourced the same way: exact wording and an exact reference, verified
/// against sunnah.com, never paraphrased.
public enum AdhkarLibrary {

    // `morning` and `evening` live in AdhkarLibrary+Generated.swift — 26 and 24 entries taken
    // verbatim from the Hisn al-Muslim dataset, replacing the five hand-typed excerpts that used to
    // sit here with their Arabic truncated mid-verse (Ayat al-Kursi stopped after two clauses, which
    // is no use to anyone actually reciting from it).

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
            // Previously cut off after "al-Ḥayyul-Qayyūm", which is unusable if you're reciting from
            // it. Full verse, matching the text used for the morning/evening entries.
            arabic: "اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ الْحَيُّ الْقَيُّومُ لاَ تَأْخُذُهُ سِنَةٌ وَلاَ نَوْمٌ لَّهُ مَا فِي السَّمَوَاتِ وَمَا فِي الأَرْضِ مَن ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلاَّ بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلاَ يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلاَّ بِمَا شَاء وَسِعَ كُرْسِيُّهُ السَّمَوَاتِ وَالْأَرْضَ وَلاَ يَؤُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ",
            transliteration: "Allāhu lā ilāha illā huwa 'l-Ḥayyul-Qayyūm, lā ta'khudhuhu sinatun wa lā nawm, lahu mā fis-samāwāti wa mā fil-arḍ, man dhal-ladhī yashfaʿu ʿindahu illā bi'idhnih, yaʿlamu mā bayna aydīhim wa mā khalfahum, wa lā yuḥīṭūna bishay'im-min ʿilmihi illā bimā shā', wasiʿa kursiyyuhus-samāwāti wal-arḍ, wa lā ya'ūduhu ḥifẓuhumā, wa huwal-ʿAliyyul-ʿAẓīm.",
            // The "guardian until morning" promise was previously appended to the *translation*, which
            // presented a hadith as though it were part of the Qur'anic verse. It belongs in `virtue`.
            translation: "Allah! There is none worthy of worship but He, the Ever-Living, the One Who sustains and protects all that exists. Neither slumber nor sleep overtakes Him. To Him belongs whatever is in the heavens and whatever is on the earth. Who is he that can intercede with Him except with His Permission? He knows what happens to them in this world, and what will happen to them in the Hereafter. And they will never encompass anything of His Knowledge except that which He wills. His Throne extends over the heavens and the earth, and He feels no fatigue in guarding and preserving them. And He is the Most High, the Most Great.",
            citation: "Al-Qur'an 2:255; the virtue below is narrated in Ṣaḥīḥ al-Bukhārī 2311 — Hisn al-Muslim 100",
            virtue: "Whoever reads this when he goes to bed will have a guardian from Allah, and no devil will come near him until morning."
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

    /// The dhikr to show at `date`, rotating **hourly**.
    ///
    /// It used to advance once per day (`pool[day % count]`) over a pool of five, so a whole morning
    /// showed one dua and the same five came round every working week. With 26 morning and 24 evening
    /// entries, an hourly step walks the full collection instead: a Fajr-to-Dhuhr morning surfaces
    /// seven or eight different adhkar, and the cycle doesn't repeat for just over a day.
    ///
    /// Deterministic, so every redraw inside the same hour agrees — the widget, the Today card and the
    /// reader can't disagree about what "now" is showing.
    public static func current(in category: DhikrCategory, for date: Date, calendar: Calendar = .current) -> Dhikr {
        let pool = dhikr(for: category)
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        let hour = calendar.component(.hour, from: date)
        let slot = day * 24 + hour + category.rotationOffset
        return pool[((slot % pool.count) + pool.count) % pool.count]
    }
}
