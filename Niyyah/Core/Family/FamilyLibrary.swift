import Foundation

/// The Family catalog.
///
/// ## Scope of this first batch
/// Fourteen clips: all ten of *Getting Ready* plus the first four of *Small Words*. That's the
/// highest-intent content — "how do I teach my child wudu" is what a parent actually goes looking
/// for — and it maps directly onto what the app already does. The remaining twenty-six clips of
/// *The Five Times*, *Small Words* and *The Year* are deliberately not stubbed out here: an empty
/// shelf reads as broken, so a series appears only once it has clips.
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

    static let clips: [FamilyClip] = gettingReady + smallWords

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
                ClipStep(0, symbol: "figure.stand", caption: "Prayer begins standing up, facing the Qibla."),
                ClipStep(1, symbol: "hands.sparkles", caption: "You raise your hands and say Allahu Akbar — Allah is the Greatest.", arabic: "اللَّٰهُ أَكْبَر", seconds: 6),
                ClipStep(2, symbol: "moon", caption: "From that moment, you are in prayer."),
                ClipStep(3, symbol: "book.closed", caption: "Then you read from the Quran, starting with Surah Al-Fatiha.", seconds: 6)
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
                ClipStep(3, symbol: "arrow.down", caption: "There is a way to fix it, with two extra sujud at the end. An adult can show you how.", seconds: 7),
                ClipStep(4, symbol: "sparkles", caption: "Forgetting doesn't ruin your prayer.")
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
        )
    ]
}
