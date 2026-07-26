import Foundation

/// One of the 99 Names/Attributes of Allah (Al-Asma al-Husna).
public struct DivineName: Identifiable, Sendable {
    public let id: Int
    public let arabic: String
    public let transliteration: String
    public let meaning: LocalizedStringResource

    public init(id: Int, arabic: String, transliteration: String, meaning: LocalizedStringResource) {
        self.id = id
        self.arabic = arabic
        self.transliteration = transliteration
        self.meaning = meaning
    }
}

/// The traditional 99 Names of Allah.
///
/// **Sourcing note, kept deliberately honest rather than presenting this as ironclad prophetic
/// dictation**: the *general* hadith — "Allah has ninety-nine names, one hundred minus one; whoever
/// enumerates them will enter Paradise" — is authentic and agreed upon (Ṣaḥīḥ al-Bukhārī 2736, Ṣaḥīḥ
/// Muslim 2677). The specific *enumerated list* of which 99 names, reproduced here, comes from a
/// separate narration (Jamiʿ at-Tirmidhī 3507) that Tirmidhī himself, and Dār al-Salām's editorial
/// grading on sunnah.com, mark as *ḍaʿīf* (weak) for the naming portion specifically — even though it
/// is the list traditionally recited and printed across the Muslim world. "Allah" itself is
/// traditionally counted as the first of the 99 (the hadith's own opening clause identifies Him before
/// listing the rest), which is why this array starts there rather than at "Ar-Rahman."
public enum DivineNames {
    public static let all: [DivineName] = [
        DivineName(id: 1, arabic: "اللَّه", transliteration: "Allah", meaning: "The One True God — the name traditionally counted first among the 99"),
        DivineName(id: 2, arabic: "الرَّحْمَنُ", transliteration: "Ar-Raḥmān", meaning: "The Most Merciful (to all creation)"),
        DivineName(id: 3, arabic: "الرَّحِيمُ", transliteration: "Ar-Raḥīm", meaning: "The Most Beneficent (to the believers)"),
        DivineName(id: 4, arabic: "الْمَلِكُ", transliteration: "Al-Malik", meaning: "The King"),
        DivineName(id: 5, arabic: "الْقُدُّوسُ", transliteration: "Al-Quddūs", meaning: "The Free of Deficiencies, the Most Holy"),
        DivineName(id: 6, arabic: "السَّلاَمُ", transliteration: "As-Salām", meaning: "The Granter of Safety"),
        DivineName(id: 7, arabic: "الْمُؤْمِنُ", transliteration: "Al-Mu'min", meaning: "The Granter of Security"),
        DivineName(id: 8, arabic: "الْمُهَيْمِنُ", transliteration: "Al-Muhaymin", meaning: "The Watcher, the Guardian"),
        DivineName(id: 9, arabic: "الْعَزِيزُ", transliteration: "Al-ʿAzīz", meaning: "The Mighty"),
        DivineName(id: 10, arabic: "الْجَبَّارُ", transliteration: "Al-Jabbār", meaning: "The Compeller"),
        DivineName(id: 11, arabic: "الْمُتَكَبِّرُ", transliteration: "Al-Mutakabbir", meaning: "The Supreme"),
        DivineName(id: 12, arabic: "الْخَالِقُ", transliteration: "Al-Khāliq", meaning: "The Creator"),
        DivineName(id: 13, arabic: "الْبَارِئُ", transliteration: "Al-Bāri'", meaning: "The Originator"),
        DivineName(id: 14, arabic: "الْمُصَوِّرُ", transliteration: "Al-Muṣawwir", meaning: "The Fashioner"),
        DivineName(id: 15, arabic: "الْغَفَّارُ", transliteration: "Al-Ghaffār", meaning: "The Pardoner"),
        DivineName(id: 16, arabic: "الْقَهَّارُ", transliteration: "Al-Qahhār", meaning: "The Overwhelming"),
        DivineName(id: 17, arabic: "الْوَهَّابُ", transliteration: "Al-Wahhāb", meaning: "The Giving"),
        DivineName(id: 18, arabic: "الرَّزَّاقُ", transliteration: "Ar-Razzāq", meaning: "The Provider"),
        DivineName(id: 19, arabic: "الْفَتَّاحُ", transliteration: "Al-Fattāḥ", meaning: "The Opener"),
        DivineName(id: 20, arabic: "الْعَلِيمُ", transliteration: "Al-ʿAlīm", meaning: "The Knowing"),
        DivineName(id: 21, arabic: "الْقَابِضُ", transliteration: "Al-Qābiḍ", meaning: "The Taker"),
        DivineName(id: 22, arabic: "الْبَاسِطُ", transliteration: "Al-Bāsiṭ", meaning: "The Giver, the Extender"),
        DivineName(id: 23, arabic: "الْخَافِضُ", transliteration: "Al-Khāfiḍ", meaning: "The Abaser"),
        DivineName(id: 24, arabic: "الرَّافِعُ", transliteration: "Ar-Rāfiʿ", meaning: "The Exalter"),
        DivineName(id: 25, arabic: "الْمُعِزُّ", transliteration: "Al-Muʿizz", meaning: "The One Who Grants Honor"),
        DivineName(id: 26, arabic: "الْمُذِلُّ", transliteration: "Al-Mudhil", meaning: "The One Who Humbles"),
        DivineName(id: 27, arabic: "السَّمِيعُ", transliteration: "As-Samīʿ", meaning: "The All-Hearing"),
        DivineName(id: 28, arabic: "الْبَصِيرُ", transliteration: "Al-Baṣīr", meaning: "The All-Seeing"),
        DivineName(id: 29, arabic: "الْحَكَمُ", transliteration: "Al-Ḥakam", meaning: "The Judge"),
        DivineName(id: 30, arabic: "الْعَدْلُ", transliteration: "Al-ʿAdl", meaning: "The Utterly Just"),
        DivineName(id: 31, arabic: "اللَّطِيفُ", transliteration: "Al-Laṭīf", meaning: "The Subtle, The Kind"),
        DivineName(id: 32, arabic: "الْخَبِيرُ", transliteration: "Al-Khabīr", meaning: "The All-Aware"),
        DivineName(id: 33, arabic: "الْحَلِيمُ", transliteration: "Al-Ḥalīm", meaning: "The Forbearing"),
        DivineName(id: 34, arabic: "الْعَظِيمُ", transliteration: "Al-ʿAẓīm", meaning: "The Magnificent"),
        DivineName(id: 35, arabic: "الْغَفُورُ", transliteration: "Al-Ghafūr", meaning: "The Oft-Forgiving"),
        DivineName(id: 36, arabic: "الشَّكُورُ", transliteration: "Ash-Shakūr", meaning: "The Grateful"),
        DivineName(id: 37, arabic: "الْعَلِيُّ", transliteration: "Al-ʿAliyy", meaning: "The Most High"),
        DivineName(id: 38, arabic: "الْكَبِيرُ", transliteration: "Al-Kabīr", meaning: "The Great"),
        DivineName(id: 39, arabic: "الْحَفِيظُ", transliteration: "Al-Ḥafīẓ", meaning: "The Guardian, The Preserver"),
        DivineName(id: 40, arabic: "الْمُقِيتُ", transliteration: "Al-Muqīt", meaning: "The Sustainer, The Powerful"),
        DivineName(id: 41, arabic: "الْحَسِيبُ", transliteration: "Al-Ḥasīb", meaning: "The Reckoner"),
        DivineName(id: 42, arabic: "الْجَلِيلُ", transliteration: "Al-Jalīl", meaning: "The Glorious"),
        DivineName(id: 43, arabic: "الْكَرِيمُ", transliteration: "Al-Karīm", meaning: "The Generous"),
        DivineName(id: 44, arabic: "الرَّقِيبُ", transliteration: "Ar-Raqīb", meaning: "The Watchful"),
        DivineName(id: 45, arabic: "الْمُجِيبُ", transliteration: "Al-Mujīb", meaning: "The Responder"),
        DivineName(id: 46, arabic: "الْوَاسِعُ", transliteration: "Al-Wāsiʿ", meaning: "The All-Encompassing, The Liberal Giver"),
        DivineName(id: 47, arabic: "الْحَكِيمُ", transliteration: "Al-Ḥakīm", meaning: "The All-Wise"),
        DivineName(id: 48, arabic: "الْوَدُودُ", transliteration: "Al-Wadūd", meaning: "The Most Loving"),
        DivineName(id: 49, arabic: "الْمَجِيدُ", transliteration: "Al-Majīd", meaning: "The Glorious"),
        DivineName(id: 50, arabic: "الْبَاعِثُ", transliteration: "Al-Bāʿith", meaning: "The Reviver"),
        DivineName(id: 51, arabic: "الشَّهِيدُ", transliteration: "Ash-Shahīd", meaning: "The Witness"),
        DivineName(id: 52, arabic: "الْحَقُّ", transliteration: "Al-Ḥaqq", meaning: "The Absolute Truth"),
        DivineName(id: 53, arabic: "الْوَكِيلُ", transliteration: "Al-Wakīl", meaning: "The Guarantor, The Trustee"),
        DivineName(id: 54, arabic: "الْقَوِيُّ", transliteration: "Al-Qawiyy", meaning: "The Strong"),
        DivineName(id: 55, arabic: "الْمَتِينُ", transliteration: "Al-Matīn", meaning: "The Firm"),
        DivineName(id: 56, arabic: "الْوَلِيُّ", transliteration: "Al-Waliyy", meaning: "The Protecting Friend"),
        DivineName(id: 57, arabic: "الْحَمِيدُ", transliteration: "Al-Ḥamīd", meaning: "The Praiseworthy"),
        DivineName(id: 58, arabic: "الْمُحْصِي", transliteration: "Al-Muḥṣī", meaning: "The Encompasser, The Reckoner of All Things"),
        DivineName(id: 59, arabic: "الْمُبْدِئُ", transliteration: "Al-Mubdi'", meaning: "The Originator, The One Who Begins Things"),
        DivineName(id: 60, arabic: "الْمُعِيدُ", transliteration: "Al-Muʿīd", meaning: "The Restorer, The One Who Brings Back"),
        DivineName(id: 61, arabic: "الْمُحْيِي", transliteration: "Al-Muḥyī", meaning: "The Giver of Life"),
        DivineName(id: 62, arabic: "الْمُمِيتُ", transliteration: "Al-Mumīt", meaning: "The Bringer of Death"),
        DivineName(id: 63, arabic: "الْحَىُّ", transliteration: "Al-Ḥayy", meaning: "The Ever-Living"),
        DivineName(id: 64, arabic: "الْقَيُّومُ", transliteration: "Al-Qayyūm", meaning: "The Self-Sustaining, Sustainer of All"),
        DivineName(id: 65, arabic: "الْوَاجِدُ", transliteration: "Al-Wājid", meaning: "The Finder, The One Who Brings Into Existence"),
        DivineName(id: 66, arabic: "الْمَاجِدُ", transliteration: "Al-Mājid", meaning: "The Illustrious, The Noble"),
        DivineName(id: 67, arabic: "الْوَاحِدُ", transliteration: "Al-Wāḥid", meaning: "The One"),
        DivineName(id: 68, arabic: "الصَّمَدُ", transliteration: "Aṣ-Ṣamad", meaning: "The Eternal Refuge, The Master Whom All Depend On"),
        DivineName(id: 69, arabic: "الْقَادِرُ", transliteration: "Al-Qādir", meaning: "The Able"),
        DivineName(id: 70, arabic: "الْمُقْتَدِرُ", transliteration: "Al-Muqtadir", meaning: "The Powerful"),
        DivineName(id: 71, arabic: "الْمُقَدِّمُ", transliteration: "Al-Muqaddim", meaning: "The Expediter, The One Who Brings Forward"),
        DivineName(id: 72, arabic: "الْمُؤَخِّرُ", transliteration: "Al-Mu'akhkhir", meaning: "The Delayer"),
        DivineName(id: 73, arabic: "الأَوَّلُ", transliteration: "Al-Awwal", meaning: "The First"),
        DivineName(id: 74, arabic: "الآخِرُ", transliteration: "Al-Ākhir", meaning: "The Last"),
        DivineName(id: 75, arabic: "الظَّاهِرُ", transliteration: "Aẓ-Ẓāhir", meaning: "The Apparent, The Manifest"),
        DivineName(id: 76, arabic: "الْبَاطِنُ", transliteration: "Al-Bāṭin", meaning: "The Hidden, The Inner"),
        DivineName(id: 77, arabic: "الْوَالِي", transliteration: "Al-Wāli", meaning: "The Governor, The Owner of All Affairs"),
        DivineName(id: 78, arabic: "الْمُتَعَالِي", transliteration: "Al-Mutaʿāli", meaning: "The Self-Exalted"),
        DivineName(id: 79, arabic: "الْبَرُّ", transliteration: "Al-Barr", meaning: "The Doer of Good, The Source of All Goodness"),
        DivineName(id: 80, arabic: "التَّوَّابُ", transliteration: "At-Tawwāb", meaning: "The Ever-Accepting of Repentance"),
        DivineName(id: 81, arabic: "الْمُنْتَقِمُ", transliteration: "Al-Muntaqim", meaning: "The Avenger (of the oppressed)"),
        DivineName(id: 82, arabic: "الْعَفُوُّ", transliteration: "Al-ʿAfuww", meaning: "The Pardoning"),
        DivineName(id: 83, arabic: "الرَّءُوفُ", transliteration: "Ar-Ra'ūf", meaning: "The Compassionate, The Kind"),
        DivineName(id: 84, arabic: "مَالِكُ الْمُلْكِ", transliteration: "Mālik al-Mulk", meaning: "The Owner of All Dominion"),
        DivineName(id: 85, arabic: "ذُو الْجَلاَلِ وَالإِكْرَامِ", transliteration: "Dhū al-Jalāli wal-Ikrām", meaning: "The Possessor of Glory and Generosity"),
        DivineName(id: 86, arabic: "الْمُقْسِطُ", transliteration: "Al-Muqsiṭ", meaning: "The Equitable, The One Who Does Justice"),
        DivineName(id: 87, arabic: "الْجَامِعُ", transliteration: "Al-Jāmiʿ", meaning: "The Gatherer"),
        DivineName(id: 88, arabic: "الْغَنِيُّ", transliteration: "Al-Ghaniyy", meaning: "The Self-Sufficient, The Rich"),
        DivineName(id: 89, arabic: "الْمُغْنِي", transliteration: "Al-Mughnī", meaning: "The Enricher"),
        DivineName(id: 90, arabic: "الْمَانِعُ", transliteration: "Al-Māniʿ", meaning: "The Preventer, The Withholder"),
        DivineName(id: 91, arabic: "الضَّارُّ", transliteration: "Aḍ-Ḍārr", meaning: "The One Who Ordains Harm (always in relation to His justice/wisdom)"),
        DivineName(id: 92, arabic: "النَّافِعُ", transliteration: "An-Nāfiʿ", meaning: "The One Who Benefits"),
        DivineName(id: 93, arabic: "النُّورُ", transliteration: "An-Nūr", meaning: "The Light"),
        DivineName(id: 94, arabic: "الْهَادِي", transliteration: "Al-Hādi", meaning: "The Guide"),
        DivineName(id: 95, arabic: "الْبَدِيعُ", transliteration: "Al-Badīʿ", meaning: "The Incomparable Originator"),
        DivineName(id: 96, arabic: "الْبَاقِي", transliteration: "Al-Bāqi", meaning: "The Everlasting"),
        DivineName(id: 97, arabic: "الْوَارِثُ", transliteration: "Al-Wārith", meaning: "The Inheritor of All"),
        DivineName(id: 98, arabic: "الرَّشِيدُ", transliteration: "Ar-Rashīd", meaning: "The Guide to the Right Path"),
        DivineName(id: 99, arabic: "الصَّبُورُ", transliteration: "Aṣ-Ṣabūr", meaning: "The Most Patient")
    ]
}
