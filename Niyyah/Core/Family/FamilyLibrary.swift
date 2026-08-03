import Foundation

/// The Family catalog.
///
/// ## Scope
/// Thirty-five clips across all four series. *Getting Ready* is the highest-intent content — "how
/// do I teach my child wudu" is what a parent actually goes looking for — and every series maps
/// onto something the app already does. A handful of steps carry bundled Lottie animations
/// (see `ClipStep.lottie`); the rest render their symbol, and more animations can be added
/// step-by-step without touching any code but this file.
///
/// ## Islamic content
/// Same principle the rest of the app follows (see README §Islamic content): describe what is taught
/// essentially identically across the mainstream Sunni community, and stop there. The wudu and salah
/// sequences below are the common core — the details that genuinely differ between madhāhib (the
/// exact extent of wiping the head, hand position while standing, and so on) are described in
/// general terms rather than drawn as one school's position presented as *the* position.
///
/// Captions state what happens. They do not paraphrase hadith or make claims that would need a
/// citation to stand up — anything of that sort belongs in `HadithReference`-backed content, not in
/// a caption a five-year-old hears without context.
enum FamilyLibrary {

    static let clips: [FamilyClip] = gettingReady + fiveTimes + smallWords + theYear

    static func clips(in series: ClipSeries, matching filter: ClipAgeFilter = .all) -> [FamilyClip] {
        clips.filter { $0.series == series && $0.ageBand.matches(filter) }
    }

    /// Series that actually have clips under the current filter — the shelf renders from this, so an
    /// empty series never shows as an empty row.
    static func populatedSeries(matching filter: ClipAgeFilter = .all) -> [ClipSeries] {
        ClipSeries.allCases.filter { !clips(in: $0, matching: filter).isEmpty }
    }

    static func clip(id: String) -> FamilyClip? {
        clips.first { $0.id == id }
    }

    // MARK: - Getting Ready

    private static let gettingReady: [FamilyClip] = [
        FamilyClip(
            id: "ready.why-we-wash",
            series: .gettingReady,
            title: "Why we wash before we pray",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "drop", caption: "Before we pray, we wash. This washing is called wudu."),
                ClipStep(1, symbol: "hands.sparkles", caption: "It cleans our hands, our face and our feet."),
                ClipStep(2, symbol: "heart", caption: "It also helps us slow down and get ready inside."),
                ClipStep(3, symbol: "moon", caption: "By the time we finish, we are calm and ready to stand and pray.")
            ]
        ),
        FamilyClip(
            id: "ready.wudu-steps",
            series: .gettingReady,
            title: "Wudu, step by step",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "heart", caption: "First, we decide in our heart that we are making wudu, and we say Bismillah.", arabic: "بِسْمِ اللَّٰهِ", seconds: 6),
                ClipStep(1, symbol: "hand.raised", caption: "Wash both hands up to the wrists, three times."),
                ClipStep(2, symbol: "mouth", caption: "Rinse the mouth three times."),
                ClipStep(3, symbol: "nose", caption: "Rinse the nose three times."),
                ClipStep(4, symbol: "face.smiling", caption: "Wash the whole face three times."),
                ClipStep(5, symbol: "figure.arms.open", caption: "Wash each arm up to the elbow, three times. Right arm first.", seconds: 6),
                ClipStep(6, symbol: "drop.circle", caption: "With wet hands, wipe over the head."),
                ClipStep(7, symbol: "ear", caption: "Wipe the ears."),
                ClipStep(8, symbol: "shoeprints.fill", caption: "Wash each foot up to the ankle, three times. Right foot first.", seconds: 6),
                ClipStep(9, symbol: "checkmark.seal", caption: "That's wudu. Now we are ready to pray.")
            ]
        ),
        FamilyClip(
            id: "ready.what-breaks-wudu",
            series: .gettingReady,
            title: "What breaks wudu",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "checkmark.seal", caption: "Once you have made wudu, it stays with you. You can pray more than once with it."),
                ClipStep(1, symbol: "house", caption: "Going to the bathroom breaks it."),
                ClipStep(2, symbol: "wind", caption: "So does passing wind."),
                ClipStep(3, symbol: "bed.double", caption: "And falling deeply asleep."),
                ClipStep(4, symbol: "drop", caption: "If that happens, you simply make wudu again. It is not a big deal — it happens to everyone.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "ready.qibla",
            series: .gettingReady,
            title: "Facing the Qibla",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "safari", caption: "When we pray, we all face the same direction. It's called the Qibla."),
                ClipStep(1, symbol: "cube", caption: "It points to the Kaaba, in Makkah."),
                ClipStep(2, symbol: "globe", caption: "Wherever you are in the world, the Qibla points there."),
                ClipStep(3, symbol: "person.3", caption: "So Muslims everywhere are facing one place at the same time.", seconds: 6),
                ClipStep(4, symbol: "location.north.line", caption: "You can find it on the Qibla screen in this app.")
            ]
        ),
        FamilyClip(
            id: "ready.clean-place",
            series: .gettingReady,
            title: "Finding a clean place to pray",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "square.dashed", caption: "You don't need a special room to pray. You just need a clean spot."),
                ClipStep(1, symbol: "rectangle.portrait", caption: "A prayer mat is nice, but a clean floor or a towel works too."),
                ClipStep(2, symbol: "speaker.slash", caption: "Somewhere quiet helps, so you can think about what you're saying."),
                ClipStep(3, symbol: "checkmark.circle", caption: "Clean clothes, a clean place, facing the Qibla. That's all you need.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "ready.takbir",
            series: .gettingReady,
            title: "Standing: the takbir",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "figure.stand", lottie: "family-praying", caption: "Prayer begins standing up, facing the Qibla."),
                ClipStep(1, symbol: "hands.sparkles", caption: "You raise your hands and say Allahu Akbar — Allah is the Greatest.", arabic: "اللَّٰهُ أَكْبَر", seconds: 6),
                ClipStep(2, symbol: "moon", caption: "From that moment, you are in prayer."),
                ClipStep(3, symbol: "book.closed", lottie: "family-boy-quran", caption: "Then you read from the Quran, starting with Surah Al-Fatiha.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "ready.ruku",
            series: .gettingReady,
            title: "Ruku — bowing",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "figure.bowling", caption: "After reading, you bow. This is called ruku."),
                ClipStep(1, symbol: "hand.raised.fingers.spread", caption: "Your back is flat and your hands rest on your knees."),
                ClipStep(2, symbol: "quote.bubble", caption: "While bowing, you say words praising Allah."),
                ClipStep(3, symbol: "figure.stand", caption: "Then you stand back up straight again.")
            ]
        ),
        FamilyClip(
            id: "ready.sujud",
            series: .gettingReady,
            title: "Sujud — going down",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "arrow.down", caption: "From standing, you go all the way down. This is sujud."),
                ClipStep(1, symbol: "circle.grid.cross", caption: "Seven parts touch the ground: your forehead, your nose, both hands, both knees and your toes.", seconds: 7),
                ClipStep(2, symbol: "quote.bubble", caption: "Here you praise Allah again, quietly."),
                ClipStep(3, symbol: "arrow.up", caption: "You sit up, then go down a second time."),
                ClipStep(4, symbol: "repeat", caption: "That whole set — standing, bowing, and down twice — is one rakah.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "ready.tashahhud",
            series: .gettingReady,
            title: "Sitting, and the salaam",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "figure.seated.side", caption: "At the end, you sit."),
                ClipStep(1, symbol: "hand.point.up", caption: "You say the tashahhud — words of greeting and testimony."),
                ClipStep(2, symbol: "arrow.turn.up.right", caption: "Then you turn your head to the right and say As-salamu alaykum wa rahmatullah.", arabic: "السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّٰه", seconds: 7),
                ClipStep(3, symbol: "arrow.turn.up.left", caption: "And to the left, and say it again."),
                ClipStep(4, symbol: "checkmark.seal", caption: "The prayer is finished.")
            ]
        ),
        FamilyClip(
            id: "ready.lose-count",
            series: .gettingReady,
            title: "If you lose count",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "questionmark.circle", caption: "Sometimes you're praying and you forget which rakah you're on."),
                ClipStep(1, symbol: "heart", caption: "That's normal. It happens to grown-ups too."),
                ClipStep(2, symbol: "arrow.counterclockwise", caption: "You don't start again from the beginning."),
                ClipStep(3, symbol: "arrow.down", lottie: "family-father-teaching", caption: "There is a way to fix it, with two extra sujud at the end. An adult can show you how.", seconds: 7),
                ClipStep(4, symbol: "sparkles", caption: "Forgetting doesn't ruin your prayer.")
            ]
        )
    ]

    // MARK: - The Five Times
    //
    // Rakʿah counts are the obligatory (farḍ) ones, which are agreed across the mainstream schools —
    // safe to state plainly to a child. The optional sunnah prayers around them are not counted here,
    // because how many are prayed and when does vary, and a clip that flattened that into one number
    // would be teaching one position as though it were the only one.

    private static let fiveTimes: [FamilyClip] = [
        FamilyClip(
            id: "times.why-five",
            series: .fiveTimes,
            title: "Why we pray five times",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "sun.horizon", lottie: "family-praying", caption: "Muslims pray five times every day."),
                ClipStep(1, symbol: "clock", caption: "The five times are spread right across the day, from before sunrise until night."),
                ClipStep(2, symbol: "heart", caption: "So no matter how busy the day gets, we keep coming back."),
                ClipStep(3, symbol: "sparkles", caption: "Each prayer is a small pause. A moment to stop and remember Allah.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "times.the-adhan",
            series: .fiveTimes,
            title: "The adhan",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "bell", caption: "When a prayer time begins, the adhan is called."),
                ClipStep(1, symbol: "building.columns", lottie: "family-mosque", caption: "You might hear it from a mosque, or from an app like this one."),
                ClipStep(2, symbol: "ear", caption: "It's a call — a way of telling everyone that it's time."),
                ClipStep(3, symbol: "figure.walk", caption: "When we hear it, we finish what we're doing and get ready to pray.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "times.fajr",
            series: .fiveTimes,
            title: "Fajr, before the sun",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "sunrise", caption: "Fajr is the first prayer of the day."),
                ClipStep(1, symbol: "moon", caption: "It comes when the sky first starts to lighten, before the sun rises."),
                ClipStep(2, symbol: "bed.double", caption: "It's the hardest one for most people, because we're asleep."),
                ClipStep(3, symbol: "sun.horizon", caption: "Fajr is two rakʿahs — the shortest of the five."),
                ClipStep(4, symbol: "heart", caption: "Waking up for it is how the day starts quietly, before anything else.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "times.dhuhr",
            series: .fiveTimes,
            title: "Dhuhr, in the middle of the day",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "sun.max", caption: "Dhuhr comes after the sun has passed the very top of the sky."),
                ClipStep(1, symbol: "backpack", caption: "It lands in the middle of school, or work, or play."),
                ClipStep(2, symbol: "pause.circle", caption: "So we stop, right in the middle of a busy day."),
                ClipStep(3, symbol: "sun.horizon", caption: "Dhuhr is four rakʿahs.")
            ]
        ),
        FamilyClip(
            id: "times.asr",
            series: .fiveTimes,
            title: "Asr, in the afternoon",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "sun.min", caption: "Asr comes later in the afternoon, when shadows are getting long."),
                ClipStep(1, symbol: "figure.play", caption: "It's often the middle of playing, or homework."),
                ClipStep(2, symbol: "sun.horizon", caption: "Asr is four rakʿahs."),
                ClipStep(3, symbol: "clock", caption: "It's easy to let this one slip past, so it helps to watch the time.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "times.maghrib",
            series: .fiveTimes,
            title: "Maghrib, at sunset",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "sunset", caption: "Maghrib comes just after the sun has set."),
                ClipStep(1, symbol: "clock.badge.exclamationmark", caption: "Its time is shorter than the others, so we pray it soon after it begins."),
                ClipStep(2, symbol: "sun.horizon", caption: "Maghrib is three rakʿahs."),
                ClipStep(3, symbol: "fork.knife", caption: "In Ramadan, this is also when the fast is broken.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "times.isha",
            series: .fiveTimes,
            title: "Isha, at night",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "moon.stars", caption: "Isha is the last prayer of the day, once night has properly fallen."),
                ClipStep(1, symbol: "house", caption: "The day is finished. Everything is quieter."),
                ClipStep(2, symbol: "sun.horizon", caption: "Isha is four rakʿahs."),
                ClipStep(3, symbol: "bed.double", caption: "Then the day is complete, and it's time to rest.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "times.missed-one",
            series: .fiveTimes,
            title: "What if I miss one?",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "clock.badge.questionmark", caption: "Sometimes a prayer gets missed. You fall asleep, or you forget."),
                ClipStep(1, symbol: "heart", caption: "It isn't a disaster, and you aren't in trouble."),
                ClipStep(2, symbol: "arrow.counterclockwise", caption: "You pray it when you remember, and then carry on with the day."),
                ClipStep(3, symbol: "sparkles", caption: "What matters is coming back to it, not being perfect.", seconds: 6)
            ]
        )
    ]

    // MARK: - Small Words, Big Meaning

    private static let smallWords: [FamilyClip] = [
        FamilyClip(
            id: "words.bismillah",
            series: .smallWords,
            title: "Bismillah",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "quote.bubble", caption: "Bismillah means: in the name of Allah.", arabic: "بِسْمِ اللَّٰهِ", seconds: 6),
                ClipStep(1, symbol: "fork.knife", caption: "We say it before we eat."),
                ClipStep(2, symbol: "door.left.hand.open", caption: "Before we go out."),
                ClipStep(3, symbol: "pencil", caption: "Before we start almost anything."),
                ClipStep(4, symbol: "sparkles", caption: "It's a small way of remembering who gave us the thing we're about to do.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "words.alhamdulillah",
            series: .smallWords,
            title: "Alhamdulillah",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "quote.bubble", caption: "Alhamdulillah means: all praise belongs to Allah.", arabic: "الْحَمْدُ لِلَّٰه", seconds: 6),
                ClipStep(1, symbol: "fork.knife", caption: "We say it after we eat."),
                ClipStep(2, symbol: "sun.max", caption: "When something good happens."),
                ClipStep(3, symbol: "heart", caption: "And when we're just feeling well and safe."),
                ClipStep(4, symbol: "sparkles", caption: "It's how we say thank you for things we didn't make ourselves.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "words.subhanallah",
            series: .smallWords,
            title: "SubhanAllah",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "quote.bubble", caption: "SubhanAllah means: how perfect Allah is.", arabic: "سُبْحَانَ اللَّٰه", seconds: 6),
                ClipStep(1, symbol: "mountain.2", caption: "We say it when we see something amazing."),
                ClipStep(2, symbol: "moon.stars", caption: "A sky full of stars."),
                ClipStep(3, symbol: "leaf", caption: "Or something very small and very clever, like a leaf."),
                ClipStep(4, symbol: "sparkles", caption: "It's the word for when you notice how remarkable something is.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "words.astaghfirullah",
            series: .smallWords,
            title: "Astaghfirullah",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "quote.bubble", caption: "Astaghfirullah means: I ask Allah to forgive me.", arabic: "أَسْتَغْفِرُ اللَّٰه", seconds: 6),
                ClipStep(1, symbol: "exclamationmark.bubble", caption: "We say it when we've done something wrong."),
                ClipStep(2, symbol: "heart", caption: "Everyone makes mistakes. Everyone says it."),
                ClipStep(3, symbol: "arrow.counterclockwise", caption: "Saying it means you noticed, and you want to do better."),
                ClipStep(4, symbol: "sparkles", caption: "It isn't a punishment. It's a way back.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "words.salam",
            series: .smallWords,
            title: "Assalamu alaykum",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "hand.wave", caption: "Assalamu alaykum means: peace be upon you.", arabic: "السَّلَامُ عَلَيْكُمْ", seconds: 6),
                ClipStep(1, symbol: "person.2", caption: "It's how Muslims greet each other."),
                ClipStep(2, symbol: "quote.bubble", caption: "The reply is wa alaykumu s-salam — and peace be upon you too.", arabic: "وَعَلَيْكُمُ السَّلَامُ", seconds: 7),
                ClipStep(3, symbol: "sparkles", caption: "So the very first thing you say to someone is a wish for their peace.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "words.inshallah",
            series: .smallWords,
            title: "In sha Allah",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "quote.bubble", caption: "In sha Allah means: if Allah wills.", arabic: "إِنْ شَاءَ اللَّٰهُ", seconds: 6),
                ClipStep(1, symbol: "calendar", caption: "We say it about things we plan to do later."),
                ClipStep(2, symbol: "cloud.sun", caption: "Because nobody knows for certain what tomorrow will bring."),
                ClipStep(3, symbol: "sparkles", caption: "It doesn't mean maybe. It means we intend to — and Allah decides.", seconds: 7)
            ]
        ),
        FamilyClip(
            id: "words.mashallah",
            series: .smallWords,
            title: "Masha Allah",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "quote.bubble", caption: "Masha Allah means: what Allah has willed.", arabic: "مَا شَاءَ اللَّٰهُ", seconds: 6),
                ClipStep(1, symbol: "star", caption: "We say it when we see something good."),
                ClipStep(2, symbol: "figure.2.and.child.holdinghands", caption: "Someone did well, or something is beautiful."),
                ClipStep(3, symbol: "heart", caption: "It's a way of admiring something without envying it.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "words.jazakallah",
            series: .smallWords,
            title: "Jazak Allahu khayran",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "quote.bubble", caption: "Jazak Allahu khayran means: may Allah reward you with good.", arabic: "جَزَاكَ اللَّٰهُ خَيْرًا", seconds: 7),
                ClipStep(1, symbol: "gift", caption: "It's what we say instead of just thank you."),
                ClipStep(2, symbol: "hands.sparkles", caption: "You're not only thanking them — you're asking for good for them."),
                ClipStep(3, symbol: "sparkles", caption: "It's a bigger thank you than it looks.", seconds: 6)
            ]
        )
    ]

    // MARK: - The Year
    //
    // Dates are given as Hijri months rather than as fixed days on the Gregorian calendar, because the
    // Hijri year is shorter and these move. The moon-sighting caveat the rest of the app carries
    // (README §Hijri dates) applies here too — hence "around" rather than exact days.

    private static let theYear: [FamilyClip] = [
        FamilyClip(
            id: "year.the-moon",
            series: .theYear,
            title: "The moon tells the months",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "moon", caption: "The Islamic year has twelve months, just like the one at school."),
                ClipStep(1, symbol: "moon.circle", caption: "But these months follow the moon, not the sun."),
                ClipStep(2, symbol: "calendar", caption: "A new month begins when the new crescent moon is seen."),
                ClipStep(3, symbol: "arrow.clockwise", caption: "That makes the Islamic year a little shorter, so Ramadan moves earlier each year.", seconds: 7)
            ]
        ),
        FamilyClip(
            id: "year.ramadan",
            series: .theYear,
            title: "Ramadan",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "moon.stars", lottie: "family-ramadan-dua", caption: "Ramadan is the ninth month of the Islamic year."),
                ClipStep(1, symbol: "sunrise", caption: "Grown-ups fast — no food or drink from dawn until sunset."),
                ClipStep(2, symbol: "fork.knife", caption: "Before dawn there's suhoor, and at sunset the fast is broken at iftar."),
                ClipStep(3, symbol: "house", caption: "Families eat together, and the whole month feels different."),
                ClipStep(4, symbol: "heart", caption: "Children aren't required to fast. Many try a little, and that's lovely too.", seconds: 7)
            ]
        ),
        FamilyClip(
            id: "year.why-we-fast",
            series: .theYear,
            title: "Why we fast",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "hourglass", caption: "Fasting means going without food and drink for the day."),
                ClipStep(1, symbol: "person.fill.questionmark", caption: "Feeling hungry reminds us of people who feel that way often."),
                ClipStep(2, symbol: "hand.raised", caption: "It also teaches patience — you want something, and you wait."),
                ClipStep(3, symbol: "sparkles", caption: "And it isn't only the stomach. We try to be kinder with our words too.", seconds: 7)
            ]
        ),
        FamilyClip(
            id: "year.eid-al-fitr",
            series: .theYear,
            title: "Eid al-Fitr",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "party.popper", lottie: "family-eid-lanterns", caption: "When Ramadan ends, it's Eid al-Fitr."),
                ClipStep(1, symbol: "moon", caption: "It begins on the first day of the next month, Shawwal."),
                ClipStep(2, symbol: "figure.2.and.child.holdinghands", caption: "There's a special prayer in the morning, and everyone dresses up."),
                ClipStep(3, symbol: "gift", caption: "Families visit each other. Children are given gifts."),
                ClipStep(4, symbol: "heart", caption: "It's a thank-you at the end of a whole month of trying.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "year.hajj",
            series: .theYear,
            title: "Hajj",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "building.columns", caption: "Hajj is the journey to Makkah."),
                ClipStep(1, symbol: "calendar", caption: "It happens in Dhul Hijjah, the last month of the Islamic year."),
                ClipStep(2, symbol: "person.3", caption: "Millions of people go, from everywhere in the world, all at once."),
                ClipStep(3, symbol: "tshirt", caption: "They wear simple white clothes, so nobody can tell who is rich or poor."),
                ClipStep(4, symbol: "sparkles", caption: "Every Muslim who is able tries to go once in their life.", seconds: 7)
            ]
        ),
        FamilyClip(
            id: "year.laylat-al-qadr",
            series: .theYear,
            title: "Laylat al-Qadr",
            ageBand: .older,
            steps: [
                ClipStep(0, symbol: "moon.stars", caption: "In the last ten nights of Ramadan there is one very special night: Laylat al-Qadr, the Night of Decree.", seconds: 8),
                ClipStep(1, symbol: "book.closed", lottie: "family-quran-reading", caption: "It's the night the Quran first began to be revealed."),
                ClipStep(2, symbol: "sparkles", caption: "The Quran itself says this night is better than a thousand months.", seconds: 6),
                ClipStep(3, symbol: "questionmark.circle", caption: "Nobody knows exactly which night it is — so people stay up praying on several of them."),
                ClipStep(4, symbol: "moon", caption: "A quiet night, when something enormous happened.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "year.jumuah",
            series: .theYear,
            title: "Jumu'ah — Friday",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "calendar", caption: "Friday is the special day of the week for Muslims."),
                ClipStep(1, symbol: "building.columns", lottie: "family-going-to-mosque", caption: "In the middle of the day, people gather at the mosque."),
                ClipStep(2, symbol: "person.wave.2", caption: "The imam gives a talk, called the khutbah. Everyone listens quietly."),
                ClipStep(3, symbol: "person.3", caption: "Then everyone prays together, side by side, in rows."),
                ClipStep(4, symbol: "heart", caption: "For many families it's the one prayer of the week everyone goes to together.", seconds: 7)
            ]
        ),
        FamilyClip(
            id: "year.zakat",
            series: .theYear,
            title: "Zakat — sharing what we have",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "hands.sparkles", caption: "Once a year, Muslims who have savings give a part of them away."),
                ClipStep(1, symbol: "gift", lottie: "family-zakat", caption: "This giving is called zakat. It goes to people who need it."),
                ClipStep(2, symbol: "heart", caption: "The idea is simple: what we have isn't only for us."),
                ClipStep(3, symbol: "sparkles", caption: "Giving some away is part of keeping the rest.", seconds: 6)
            ]
        ),
        FamilyClip(
            id: "year.eid-al-adha",
            series: .theYear,
            title: "Eid al-Adha",
            ageBand: .young,
            steps: [
                ClipStep(0, symbol: "party.popper", caption: "Eid al-Adha comes during the days of Hajj."),
                ClipStep(1, symbol: "figure.2.and.child.holdinghands", caption: "Like the other Eid, it starts with a prayer in the morning."),
                ClipStep(2, symbol: "takeoutbag.and.cup.and.straw", caption: "Families share meat with neighbours and with people in need."),
                ClipStep(3, symbol: "heart", caption: "The sharing is the point — it's a festival about giving away, not keeping.", seconds: 7)
            ]
        )
    ]
}
