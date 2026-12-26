import Foundation

/// One ayah, named only by where it is. Nothing about its wording lives here.
///
/// That separation is the point. The Arabic and the English are fetched by this reference and
/// cached (`AyahCache`), and the citation line the widget prints is built from the *same* reference
/// and the surah name that came back with the text. So a mistake in the list below can show an ayah
/// nobody meant to include — a curation error, visible and fixable — but it cannot attribute one
/// ayah's words to another's reference, which is the error that would actually matter.
public struct AyahReference: Codable, Sendable, Hashable, Identifiable {
    public let surah: Int
    public let ayah: Int

    public var id: String { "\(surah):\(ayah)" }

    public init(_ surah: Int, _ ayah: Int) {
        self.surah = surah
        self.ayah = ayah
    }
}

/// The ayahs the Lock Screen widget rotates through.
///
/// **Why a curated list rather than the whole Quran.** A lock screen shows two lines to someone
/// glancing at their phone, with no surrounding ayahs and no occasion of revelation. Most of the
/// Quran does not survive that: verses mid-sentence, verses carrying legal rulings, verses that are
/// one half of a contrast and read as their own opposite alone. Drawing at random would eventually
/// put one of those on a stranger's lock screen, stripped of everything that makes it legible.
///
/// So this is a deliberate selection — short, self-contained ayahs on mercy, nearness, patience,
/// gratitude and relief. It is the same editorial judgement the adhkar library already makes by
/// shipping *Hisn al-Muslim* in its own order rather than a random hadith.
///
/// **This is new Islamic content and has not been reviewed.** Blocker A3 in the production checklist
/// (Islamic content review) was waived, not satisfied, and this list enlarges what that review has
/// to cover. A scholar should read it before Rahmah is public. Nothing here is translated, written
/// or paraphrased by the app — only *chosen* — but choosing is itself an editorial act on scripture.
public enum AyahSelection {

    /// Every reference, in no particular order — `AyahRotation` decides what is seen when.
    ///
    /// Surah names in the comments are for whoever reads this file. They are not used at runtime;
    /// the name printed beside an ayah comes back from the same request as its text.
    public static let all: [AyahReference] = [
        // Nearness, and being answered
        AyahReference(2, 152),   // Al-Baqarah — remember Me, I will remember you
        AyahReference(2, 186),   // Al-Baqarah — I am near
        AyahReference(40, 60),   // Ghafir — call upon Me, I will respond
        AyahReference(50, 16),   // Qaf — nearer than the jugular vein
        AyahReference(57, 4),    // Al-Hadid — He is with you wherever you are
        AyahReference(58, 7),    // Al-Mujadila
        AyahReference(11, 61),   // Hud
        AyahReference(2, 115),   // Al-Baqarah

        // Mercy and forgiveness
        AyahReference(7, 56),    // Al-A'raf — the mercy of Allah is near to the doers of good
        AyahReference(39, 53),   // Az-Zumar — do not despair of the mercy of Allah
        AyahReference(12, 87),   // Yusuf — none despairs of relief from Allah except the disbelieving
        AyahReference(15, 49),   // Al-Hijr — I am the Forgiving, the Merciful
        AyahReference(6, 54),    // Al-An'am
        AyahReference(7, 156),   // Al-A'raf — My mercy encompasses all things
        AyahReference(42, 19),   // Ash-Shura — Allah is Subtle with His servants
        AyahReference(24, 22),   // An-Nur — let them pardon and overlook
        AyahReference(4, 110),   // An-Nisa
        AyahReference(36, 58),   // Ya-Sin — Peace, a word from a Merciful Lord

        // Patience, and hardship passing
        AyahReference(2, 153),   // Al-Baqarah — Allah is with the patient
        AyahReference(2, 45),    // Al-Baqarah — seek help through patience and prayer
        AyahReference(94, 5),    // Ash-Sharh — with hardship comes ease
        AyahReference(94, 6),    // Ash-Sharh — indeed, with hardship comes ease
        AyahReference(65, 2),    // At-Talaq — whoever fears Allah, He makes a way out
        AyahReference(65, 3),    // At-Talaq — and provides from where he does not expect
        AyahReference(65, 7),    // At-Talaq — Allah will bring about ease after hardship
        AyahReference(8, 46),    // Al-Anfal — be patient; Allah is with the patient
        AyahReference(3, 200),   // Al-Imran
        AyahReference(39, 10),   // Az-Zumar — the patient will be given their reward without account
        AyahReference(103, 3),   // Al-Asr — and advised one another to patience
        AyahReference(2, 155),   // Al-Baqarah — give good tidings to the patient

        // Not being burdened beyond capacity
        AyahReference(2, 286),   // Al-Baqarah — Allah does not burden a soul beyond its capacity
        AyahReference(6, 152),   // Al-An'am
        AyahReference(7, 42),    // Al-A'raf
        AyahReference(23, 62),   // Al-Mu'minun
        AyahReference(65, 7),    // At-Talaq

        // Do not fear, do not grieve
        AyahReference(9, 40),    // At-Tawbah — do not grieve; indeed Allah is with us
        AyahReference(20, 46),   // Ta-Ha — do not fear; I am with you both
        AyahReference(3, 139),   // Al-Imran — do not weaken and do not grieve
        AyahReference(10, 62),   // Yunus — no fear will there be concerning them
        AyahReference(41, 30),   // Fussilat — do not fear and do not grieve
        AyahReference(2, 112),   // Al-Baqarah
        AyahReference(46, 13),   // Al-Ahqaf

        // Reliance, and sufficiency
        AyahReference(3, 173),   // Al-Imran — sufficient for us is Allah
        AyahReference(65, 3),    // At-Talaq — whoever relies upon Allah, He is sufficient for him
        AyahReference(9, 51),    // At-Tawbah — upon Allah let the believers rely
        AyahReference(11, 88),   // Hud — my success is not but through Allah
        AyahReference(12, 64),   // Yusuf — Allah is the best guardian
        AyahReference(33, 3),    // Al-Ahzab — sufficient is Allah as Disposer of affairs
        AyahReference(3, 159),   // Al-Imran — when you have decided, rely upon Allah
        AyahReference(14, 12),   // Ibrahim

        // Gratitude, and provision
        AyahReference(14, 7),    // Ibrahim — if you are grateful, I will surely increase you
        AyahReference(14, 34),   // Ibrahim — if you counted the favour of Allah, you could not number it
        AyahReference(16, 18),   // An-Nahl — if you counted the favours of Allah
        AyahReference(16, 53),   // An-Nahl — whatever you have of favour is from Allah
        AyahReference(55, 13),   // Ar-Rahman — which of the favours of your Lord would you deny
        AyahReference(2, 172),   // Al-Baqarah
        AyahReference(51, 58),   // Adh-Dhariyat
        AyahReference(29, 60),   // Al-Ankabut

        // Guidance, and striving
        AyahReference(29, 69),   // Al-Ankabut — those who strive for Us, We will guide them
        AyahReference(53, 39),   // An-Najm — there is not for man except that for which he strives
        AyahReference(13, 11),   // Ar-Ra'd — Allah does not change a people until they change themselves
        AyahReference(47, 7),    // Muhammad — if you support Allah, He will support you
        AyahReference(20, 114),  // Ta-Ha — My Lord, increase me in knowledge
        AyahReference(18, 10),   // Al-Kahf
        AyahReference(1, 6),     // Al-Fatihah — guide us to the straight path

        // The heart at rest
        AyahReference(13, 28),   // Ar-Ra'd — in the remembrance of Allah hearts find rest
        AyahReference(33, 41),   // Al-Ahzab — remember Allah with much remembrance
        AyahReference(3, 191),   // Al-Imran
        AyahReference(62, 10),   // Al-Jumu'ah
        AyahReference(87, 14),   // Al-A'la — successful is the one who purifies himself
        AyahReference(87, 15),   // Al-A'la — and remembers the name of his Lord and prays

        // Good, returned
        AyahReference(55, 60),   // Ar-Rahman — is the reward for good anything but good
        AyahReference(99, 7),    // Az-Zalzalah — whoever does an atom's weight of good will see it
        AyahReference(2, 195),   // Al-Baqarah — Allah loves the doers of good
        AyahReference(16, 90),   // An-Nahl — Allah orders justice and good conduct
        AyahReference(16, 97),   // An-Nahl — whoever does righteousness, We will give a good life
        AyahReference(4, 40),    // An-Nisa
        AyahReference(18, 30),   // Al-Kahf
        AyahReference(28, 77),   // Al-Qasas — do good as Allah has done good to you

        // One another
        AyahReference(49, 10),   // Al-Hujurat — the believers are but brothers
        AyahReference(49, 13),   // Al-Hujurat — the most noble of you is the most righteous
        AyahReference(30, 21),   // Ar-Rum — He placed between you affection and mercy
        AyahReference(17, 23),   // Al-Isra — be good to parents
        AyahReference(17, 24),   // Al-Isra — my Lord, have mercy upon them
        AyahReference(31, 17),   // Luqman — be patient over what befalls you
        AyahReference(41, 34),   // Fussilat — repel evil with what is better
        AyahReference(3, 134),   // Al-Imran — those who restrain anger and pardon people

        // Prayers from the Quran
        AyahReference(21, 87),   // Al-Anbiya — there is no deity except You; exalted are You
        AyahReference(23, 118),  // Al-Mu'minun — my Lord, forgive and have mercy
        AyahReference(26, 80),   // Ash-Shu'ara — when I am ill, it is He who cures me
        AyahReference(28, 24),   // Al-Qasas — my Lord, I am in need of whatever good You send me
        AyahReference(3, 8),     // Al-Imran — do not let our hearts deviate
        AyahReference(3, 26),    // Al-Imran — owner of sovereignty
        AyahReference(25, 74),   // Al-Furqan — grant us comfort in our spouses and offspring
        AyahReference(7, 23),    // Al-A'raf — our Lord, we have wronged ourselves
        AyahReference(2, 201),   // Al-Baqarah — good in this world and good in the hereafter
        AyahReference(14, 40),   // Ibrahim — my Lord, make me an establisher of prayer
        AyahReference(66, 8),    // At-Tahrim — perfect for us our light
        AyahReference(71, 28),   // Nuh

        // What this is all for
        AyahReference(51, 56),   // Adh-Dhariyat — I did not create jinn and mankind except to worship Me
        AyahReference(6, 162),   // Al-An'am — my prayer, my rites, my living and my dying
        AyahReference(2, 21),    // Al-Baqarah
        AyahReference(67, 2),    // Al-Mulk — which of you is best in deed
        AyahReference(18, 46),   // Al-Kahf — enduring good deeds are better in reward
        AyahReference(93, 4),    // Ad-Duha — the hereafter is better for you than the first life
        AyahReference(93, 5),    // Ad-Duha — your Lord is going to give you, and you will be satisfied
        AyahReference(94, 7),    // Ash-Sharh — when you have finished, stand up for worship
        AyahReference(102, 8),   // At-Takathur
        AyahReference(112, 1),   // Al-Ikhlas — say, He is Allah, One
        AyahReference(110, 3)    // An-Nasr
    ]

    /// The same list with duplicates removed, in first-seen order.
    ///
    /// The literal above is grouped by theme for whoever edits it, and a few ayahs genuinely belong
    /// to two themes — 65:3 and 65:7 each appear twice. Deduplicating here rather than policing the
    /// literal keeps the grouping readable and keeps the rotation from showing one ayah twice as
    /// often as the rest.
    public static let unique: [AyahReference] = {
        var seen = Set<AyahReference>()
        return all.filter { seen.insert($0).inserted }
    }()
}
