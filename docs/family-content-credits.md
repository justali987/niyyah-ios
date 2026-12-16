# Family section — third-party content credits

> This file is the project's asset-provenance register. Anything bundled that Rahmah did not author
> is recorded here, with its source and its terms, so the question "may we ship this?" has one
> answer in one place.

## Adhan audio — commissioned, rights assigned

**Status: cleared for commercial release.** This replaced two undocumented placeholder clips that
had shipped since July 2026 with no recorded source (see `docs/ATHAN-AUDIO-AUDIT.md`).

| | |
|---|---|
| Reciter | Sayed Walid Rahimi |
| Commissioned via | Upwork, job #1027185225, "Professional Arabic Adhan (Azaan) Voice Recording" |
| Agreement | Voice Recording Rights Assignment and Consent Agreement, signed by both parties 2 November 2026 |
| Fee | One-time USD $50, paid. Rights assign on payment (clause 5.1) — confirmed paid |
| Rights | All rights assigned: worldwide, exclusive, perpetual, irrevocable, royalty-free, transferable, sublicensable (clause 5) |
| Mobile apps | Named explicitly as a permitted use (clause 6.1) |
| Moral rights | Waived, including objection to edits — which is what permits the trimmed notification clips (clause 7) |
| Warranties | Original, performed solely by the artist, no third-party audio, samples or music, no AI (clause 12), with indemnity (clause 13) |
| Credit | Optional under clause 8.2. Rahmah credits him anyway, in the Credits screen |

**The signed agreement is held by the owner and is deliberately not committed to this repository.**
It carries the reciter's personal email address and signature, and this repository may not stay
private.

### What is bundled

| File | Source | Treatment |
|---|---|---|
| `athan.mp3` | Regular adhan, processed (mosque ambience) | As delivered — MP3 320 kbps, 2m48s |
| `athan_fajr.mp3` | Fajr adhan, processed (mosque ambience) | As delivered — MP3 320 kbps, 3m14s |
| `athan_notification.wav` | Regular adhan, original clean | Trimmed to 18.2s — the clip's own second natural pause — with a 0.3s fade across the silence after it; mono 44.1 kHz 16-bit linear PCM |
| `athan_notification_fajr.wav` | Fajr adhan, original clean | Same treatment |
| `athan_alarm.caf` | Regular adhan, processed (mosque ambience) | Whole take, uncut — 2m48s. Downmixed to mono and encoded IMA4 at 44.1 kHz; 3.9 MB |
| `athan_alarm_fajr.caf` | Fajr adhan, processed (mosque ambience) | Same treatment — 3m14s, 4.5 MB |

The notification clips are cut from the **clean** versions rather than the processed ones: a cut
through a 2–3 second reverb tail sounds truncated, and a notification has to read clearly at low
volume. They must stay under 30 seconds and in linear PCM — iOS does not error on a longer or
wrongly-encoded sound, it silently substitutes the default chime.

The cut point is a phrase boundary, not a duration. An earlier 25-second version ended mid-decay
at about −25 dB, still clearly audible, which is the truncation this paragraph warns about; the
present 18.2-second cut lands in the recitation's own second pause and decays to −60 dB.

**The two files are not currently different recordings.** Subtracting one from the other leaves
silence to within a single bit. `athan_notification_fajr.wav` is a second copy of the regular
adhan, so the notification at Fajr does *not* contain *aṣ-ṣalātu khayrun min an-nawm*. The
in-app `athan_fajr.mp3` is a genuinely different recitation; only the notification clip is a
duplicate. A real Fajr notification cut is still needed.

### The alarm pair, and why the same recitation ships twice

Added 25 November 2026, for the AlarmKit prayer-time alarm. The alarm facility does not read mp3, so
the takes already bundled as `athan.mp3` and `athan_fajr.mp3` cannot be reused as they are. These
are the same two processed masters, converted rather than re-edited:

```
ffmpeg -i "proccessed azan.wav" -ar 44100 -ac 1 -c:a adpcm_ima_qt athan_alarm.caf
```

Converted from the delivered 24-bit WAV masters, not from the bundled mp3s, so nothing is transcoded
twice. Mono and IMA4 because the pair is bundled *in addition to* the mp3s: 8.4 MB for both, against
roughly 32 MB had they been linear PCM.

**Nothing is cut.** That is the point of them rather than an accident of conversion. An alarm holds
until a person stops it and sounds its audio while it holds, so a clip here would repeat; the whole
recitation means any repeat falls after the adhan has finished. The requirement is recorded in
`AGENTS.md` under Athan playback, and `NiyyahTests/AlarmSoundAssetTests.swift` fails if either file
is ever replaced with something clip-length.

**These two are genuinely different recordings**, unlike the notification pair above — the first
twenty seconds and the 60–90 second window both differ, and the lengths differ by 25 seconds. So the
*alarm* at Fajr does carry *aṣ-ṣalātu khayrun min an-nawm*. The missing Fajr notification cut is
still missing, and still wanted for the iOS 17–25 path, but it is no longer the only way anyone
hears Fajr.

The masters (all eight delivered files, raw and processed) are **not** in this repository. They are
roughly 230 MB and belong in the owner's own archive, not in git history.

---

## Photographs — nine bundled, one removed

**Status: recorded, with a caveat worth reading.** An earlier audit in this project stated the
photographs had no recorded provenance at all. That was **wrong**, and the correction matters: two
code comments do name a licence.

> `Niyyah/Resources/SampleContent.swift` and `Niyyah/DesignSystem/Components/PhotoBackedCard.swift`
> both recorded the images as **Unsplash License** — free for commercial use, no attribution
> required — one describing them as "sourced and verified by hand".

### The caveat

**That is a claim, not a verified source list.** There are no photo IDs, no photographer names, no
URLs and no download records. The Unsplash License does genuinely permit commercial use without
attribution, so if the claim holds there is no infringement — but it cannot be substantiated from
anything in this repository.

The licence note also sits only on the Ramadan path. The five `hadith_*` images carry no licence
comment anywhere; they are assumed to come from the same sourcing session, which is inference.

When affirming content rights in App Store Connect, this is the evidence available. Nobody should
later read this register as proof of a verified chain.

### Bundled

| File | Used by | Subject |
|---|---|---|
| `ramadan_softer_pace.jpg` | Ramadan card 0 | Desert dunes at dusk |
| `ramadan_quiet_before_fajr.jpg` | Ramadan card 1 | Night sky over a lake |
| `ramadan_breaking_fast.jpg` | Ramadan card 2 | White dunes at golden hour |
| `ramadan_last_ten_nights.jpg` | Ramadan card 4 | Milky Way over a horizon |
| `hadith_intention.jpg` | Hadith on intention | Misty forest avenue |
| `hadith_hastening.jpg` | Hadith on hastening to prayer | Mosque interior |
| `hadith_comfort.jpg` | Hadith on comfort in prayer | Sunlit tree tunnel |
| `hadith_brother.jpg` | Hadith on loving for your brother | Forest path |
| `hadith_speak.jpg` | Hadith on speaking good | Path at sunset |

Every one is landscape or architecture. **No identifiable person appears in any bundled
photograph**, which is what keeps the Unsplash License sufficient — it grants no rights over
identifiable people, so an image containing one would need a model release this project does not
have.

### Removed

`ramadan_small_acts.jpg` — two pairs of clasped human hands, behind the Ramadan "Small acts" card.

Deleted on 4 November 2026. Hands alone are unlikely to identify anyone, so this is caution rather
than a known problem: it was the single bundled image containing a person, and the recorded licence
is precisely the one that does not cover that. Shipping it would have rested on an assumption nobody
had checked.

Its card still exists and still reads well. `RamadanCard.photoAssetName` became optional and
`PhotoBackedCard` now draws a deliberate photoless treatment — a fixed navy-into-ink gradient, fixed
rather than adaptive because the caller's text is hard-coded white. `NiyyahTests/BundledPhotoTests`
pins that the file stays gone, that nothing references a missing asset, and that no bundled
photograph is left unreferenced.

**If photography is ever added again**, record the photographer, the source URL and the photo ID
here at the time of adding. That is the gap this whole episode exposed.

---


All clips' words, structure and scene design are Niyyah's own. The animated illustrations inside
some steps are free assets from LottieFiles, each published under the **Lottie Simple License
(FL 9.13.21)** — free for commercial use, no attribution required. Credited here anyway, both as a
courtesy and so there is exactly one place recording where every bundled asset came from and under
what terms, checkable before any release.

Downloaded 2026-08-03 from lottiefiles.com (each file below links its source page). Bundled in
`Niyyah/Resources/Lottie/` as dotLottie files, ~465 KB in total.

| Bundled file | Creator | Source page |
|---|---|---|
| `family-praying.lottie` | Abdul Latif | [Muslim man praying at the mosque](https://lottiefiles.com/free-animation/muslim-man-praying-at-the-mosque-kVyTZHUuhY) |
| `family-mosque.lottie` | — | [Faisal Mosque](https://lottiefiles.com/free-animation/faisal-mosque-9tRlJCX1th) |
| `family-quran-reading.lottie` | — | [Reading Quran in Ramadan](https://lottiefiles.com/free-animation/koran-im-ramadan-lesen-XBd3V9yHvH) |
| `family-boy-quran.lottie` | — | [Boy reading al-Qur'an](https://lottiefiles.com/free-animation/boy-reading-al-qur-an-TYnBP3FS4t) |
| `family-zakat.lottie` | — | [Muslim gives alms of zakat](https://lottiefiles.com/free-animation/muslim-gives-alms-of-zakat-in-ramadan-2021-SG8XAIcd73) |
| `family-ramadan-dua.lottie` | — | [Pray in the month of Ramadan](https://lottiefiles.com/free-animation/pray-in-the-month-of-ramadan-VkHQWyv6Tw) |
| `family-eid-lanterns.lottie` | — | [Eid Mubarak background with blue lanterns](https://lottiefiles.com/free-animation/eid-mubarak-background-with-blue-lanterns-5mZuwzbfcJ) |
| `family-father-teaching.lottie` | — | [Muslim father teaching his son to read Koran](https://lottiefiles.com/free-animation/muslim-father-teaching-his-son-to-read-koran-0tpbbOikXH) |
| `family-going-to-mosque.lottie` | — | [Man goes to the mosque on Ramadan](https://lottiefiles.com/free-animation/man-goes-to-the-mosque-on-ramadan-mokQFETrCp) |

(Creator names not filled for every row — the source pages carry them; fill in before any public
credits screen ships.)

## Review status

**Not yet visually reviewed.** These files were selected by title and downloaded on a machine that
cannot render them; the first proper look is the next TestFlight build. Before any App Store
release, open every clip that carries an animation and check:

1. The animation matches its step's caption (a mosque where a mosque is described, etc.).
2. Nothing in it conflicts with the app's content rules (no depictions of the Prophet ﷺ,
   companions, or angels; nothing that plays music — Lottie files are silent by design, so this
   should be moot).
3. It reads clearly inside a 200 pt circle in both light and dark mode.

If any file fails review, delete it from `Resources/Lottie/` and remove its `lottie:` reference in
`FamilyLibrary.swift` — the step falls back to its SF Symbol automatically.

## Video (future)

`.remote` clips (licensed cartoons — One4Kids, IQRA Cartoon, Digital Durian; see
`cartoon-outreach-emails.md`) must each carry a `credit` line, shown under the video as it plays,
and their written permission should be recorded in this file when it exists.

Pixabay (Content License — free for commercial use, no attribution) is approved as a source for
future decorative/static art and pre-vetted video; nothing from it is bundled yet. Any video
considered for the app must be watched in full before it's added — stock video is not curated for
children.

## Quranic typefaces

| File | Source | Licence | Used for |
|---|---|---|---|
| `AmiriQuran.ttf` | Amiri Project, release 1.003 (github.com/aliftype/amiri) | SIL Open Font License 1.1 (`OFL-AmiriQuran.txt`, bundled) | Uthmani script in the Quran reader |
| `ScheherazadeNew-Regular.ttf` | SIL Global, release 4.500 (github.com/silnrsi/font-scheherazade) | SIL Open Font License 1.1 (`OFL-ScheherazadeNew.txt`, bundled) | IndoPak script in the Quran reader |
| `DigitalKhattNewMadina.otf` | DigitalKhatt, release v1.0.0 (github.com/DigitalKhatt/madinafont) | SIL Open Font License 1.1 (`OFL-DigitalKhattNewMadina.txt`, bundled) — © 2020–2025 Amine Anane; © 2024–2025 Tarteel Inc. | mushaf reading mode |

**On `DigitalKhattNewMadina.otf`, added 28 November 2026.** 2,592,120 bytes, sfnt tag `OTTO`, family
name `DigitalKhatt New Madina`. Amine Anane's Metafont-derived variable font, cut to match the 1420H
Madani Mushaf.

It was chosen over the obvious alternative for one reason: **the alternative's rights are not
stated.** A page-accurate mushaf is normally built from the King Fahd Complex page fonts — 604 fonts,
one per printed page, each glyph a whole pre-shaped word — and those give exact print fidelity with
no justification work at all. But every source for them is silent on copyright. The Quranic Universal
Library's licence tab for QPC V2 reads, in those words, *"We don't have copyright information for
this resource"*; the official KFGQPC mirror carries `NOASSERTION`; the community archive carries no
licence at all. That is the position the athan audio was in before the commission was signed
(§1), and it was not shipped from there either. The same applies to the page **layout** data, which
QUL describes as an *"exact copy of KFGQPC V2 (1421H print) layout"* and also publishes without
copyright information — so page-and-line fidelity stays blocked until someone asks KFGQPC directly.

Two costs of that choice, both accepted knowingly. It is **2.5 MB** against Amiri Quran's 134 KB,
because it carries a mushaf's calligraphy rather than a letterform set — still a fiftieth of the
56–199 MB the page fonts measure. And DigitalKhatt's real contribution, stretching letters to justify
a line the way a calligrapher does, lives in a **HarfBuzz fork** that CoreText cannot run, so the
first pass justifies by whitespace and reads looser than print. The documented route to fixing that
is to precompute the stretches at build time, as `quran-madina-html` does; the fork would then be a
build tool, the way ffmpeg was for the athan.

Verified before committing, the same way the other two were. The file's sfnt tag, size and `name`
table were read directly, and its `cmap` was checked against **every scalar in the whole Uthmani
edition** rather than against a sample: of the 70 distinct scalars the text uses, it covers all but
three. `U+FEFF` opens Al-Fatiha 1:1 in the API payload and is already removed by
`QuranService.cleaned`, so it never reaches a font. The other two are real gaps, each occurring
exactly once in the Quran and both inside a word:

| Scalar | Name | Ayah |
|---|---|---|
| `U+06EA` | ARABIC EMPTY CENTRE LOW STOP | Hud 11:41 |
| `U+06EB` | ARABIC EMPTY CENTRE HIGH STOP | Yusuf 12:11 |

Amiri Quran has both, so those two ayahs are set in Amiri Quran **in their entirety** rather than
falling back per character — see `MushafFont` for why a mark from one face in the middle of another
face's word was rejected. `MushafFontTests` re-derives this from the shipped font at runtime, so if
DigitalKhatt adds the glyphs the test fails and says to delete the exception.

Its copyright line declares **no Reserved Font Name**, unlike a typical OFL release. Worth recording:
it means the build-time justification route, which necessarily produces a modified font, would not
require renaming it.

**The mushaf page and the IndoPak script, 1 December 2026.** Reported from a device with
screenshots: in mushaf reading mode some marks overlapped, and words came apart mid-word — بِمَآ and
وَبِالْاٰخِرَةِ visibly split in Al-Baqara. The reader was on the IndoPak script.

Surveyed both editions in full against the shipped fonts rather than reasoning from the screenshots:

| Text | DigitalKhatt lacks | Amiri Quran lacks | Scheherazade lacks | Waqf marks stacked on one base |
|---|---|---|---|---|
| Uthmani (69 scalars) | 2 scalars, 2 uses | none | — | 0 |
| IndoPak (80 scalars) | **18 scalars, 15,140 uses** | 8 scalars, 195 uses | 1 scalar, 1 use | **108 places** |

`U+0615` accounts for 3,542 of those uses and `U+06E4` for 2,723. A scalar the face lacks makes iOS
fall back for that one character, and a fallback ends the shaping run — which is why whole words
split rather than one mark looking wrong.

The stacking is a second, independent gap. Checked the GPOS `mkmk` coverage of all seven waqf marks:
Scheherazade New can place every one of them on top of another mark, DigitalKhatt can place only
`U+06D7` on `U+06DC`, and Amiri Quran none at all. Amiri never needs to, because the Uthmani edition
has **zero** stacked runs; IndoPak has 108, including the only three-mark stack in the Quran, at
Al-Baqara 2:2 — the second ayah anyone opens.

So the mushaf page now always renders the Uthmani text (`QuranScript.rendered`). DigitalKhatt is cut
to the 1420H Madani Mushaf and that mushaf is Uthmani; asking it to set IndoPak was a category
error, not a near miss. Ordinary reading is untouched — Scheherazade New covers IndoPak — and the
toggle's footer tells an IndoPak reader that the page is Uthmani, because a script that changed
silently would be indistinguishable from a bug.

**The waqf marks, 30 November 2026.** A second positional defect in the same family as the one below,
reported the same way — from a device, by someone reading: the pause marks *"aren't appearing centred
in the line, instead they appear below the lines."*

Two measurements explain it, and neither is a guess. The edition hands these marks over as **their
own space-separated token** — Al-Baqara 2:2 arrives as nine tokens and two of them are nothing but a
mark, a space on each side. Across the whole edition that happens **4,364 times in 2,640 of 6,236
ayahs**, 42% of the Quran. And the fonts give those glyphs **no width at all**: read from `hmtx`,
every one of `U+06D6`–`U+06DC` has an advance of zero in Amiri Quran, exactly like a fatha. Their
height comes not from the outline but from GPOS mark-to-base anchoring, which lifts the mark onto the
letter beneath it. With a space on each side there is no letter beneath, no anchor applies, and the
glyph is drawn at the pen origin — on the baseline.

The fix is to delete the space *before* the mark so it attaches to the preceding word
(`WaqfMarks.joined`, applied in `QuranService` and `AyahWidgetContent`). Verified over all 6,236
ayahs before shipping: 2,640 ayahs change, exactly 4,364 spaces are removed, and with every space
stripped from both versions the scalar sequences are **identical in all of them**. No letter, vowel
or pause sign is added, removed, reordered or respelled — only a word boundary moves.

What is deliberately **not** joined, because the same measurement says so: `U+06DD` end of ayah
(1279 units, 127.9% em), `U+06DE` start of rub el hizb (652), and `U+06E9` place of sajdah (671) are
**spacing** glyphs. They are drawn to stand between words and render correctly where they are;
attaching them would push a decorative symbol onto the text. The rule is not "join anything that
looks like a mark" but "join the marks the font cannot place on their own". One wrinkle recorded for
whoever reads this next: `U+06D9` is zero-width in Amiri Quran but a 291-unit spacing glyph in
DigitalKhatt New Madina, so the correct set is font-dependent while the fix is text-level. It is
joined anyway — a mark on the baseline is a content error, a mark set slightly close to its word is
not.

Added 14 November 2026, and **not** a styling choice. The reader previously used `Font.system`, so
Quranic text was set in SF Arabic, Apple's UI typeface. Reported from a device: *"instead of zair it
has zabar in some places, that totally changes the meaning."*

The text was never wrong. The API payload was checked codepoint by codepoint: every kasra is U+0650
and every fatha U+064E, correctly placed. The fault was positional. Uthmani orthography stacks marks,
and where `SHADDA` is followed by `KASRA` the kasra belongs *below* the letter while the shadda sits
above it. A typeface with no positioning rule for that pair collapses the kasra into the default slot
above the letter, where it reads as a fatha. Hence "in some places" — precisely the places a shadda
appears. In Arabic a vowel is the grammar, so this was a change of meaning in scripture rather than a
cosmetic flaw.

**The scale, measured over all 6,236 ayahs.** An earlier draft of this note quoted counts from two
sampled surahs, which understated the defect by two orders of magnitude and wrongly implied it was
localised. The full Uthmani text contains **27 distinct combining marks** and **58 distinct mark
sequences**, of which **37 are stacks of two or more marks** — 37,321 occurrences in total. Every one
of those stacks depends on mark-to-mark positioning. The largest groups:

| Stack | Occurrences |
|---|---|
| `SHADDA` + `FATHA` | 15,792 |
| `FATHA` + `SUPERSCRIPT ALEF` | 6,283 |
| `SHADDA` + `KASRA` — the reported defect | **4,196** |
| `FATHATAN` + `SMALL LOW MEEM` | 2,614 |
| `SHADDA` + `DAMMA` | 2,034 |
| `KASRATAN` + `SMALL HIGH MEEM` | 1,863 |
| `DAMMATAN` + `SMALL LOW MEEM` | 1,708 |
| 30 further stacks | 2,831 |

So this was never confined to one surah: it was every page of the mushaf.

Both fonts were verified before being committed, by parsing the TTF tables directly. `GPOS`, `GSUB`
and `GDEF` all present; the `arab` script registered; and critically both the `mark` (mark-to-base)
and **`mkmk` (mark-to-mark)** features present, the latter being what positions a kasra beneath a
shadda rather than on top of it. Amiri Quran carries 10 mark-to-base and 4 mark-to-mark lookups;
Scheherazade New carries 2 and 2 alongside 109 single-adjustment lookups. Both cover **all 27** marks
the Quran uses in their cmap, not merely the common ones.

This establishes that the positioning machinery exists for every stack in the text. It does not
establish that each resulting position is correct — no desktop check can, since the shaping that
matters is CoreText's on the device. The Scheherazade archive was checked against SIL's published SHA512. Both are OFL 1.1, so they
redistribute inside a commercial app without permission, and the licences ship beside them in
`NiyyahKit/Resources/Fonts/`, which compiles into both the app and the widget. Neither font is modified or renamed, which is what OFL's Reserved Font
Name clause requires.

Two things this does not settle. **Scheherazade New is not a South Asian mushaf face** — it is a
correct rendering of the IndoPak text in the wrong hand, which is an improvement on an incorrect
rendering but not the finish; a true IndoPak face needs licence clearance first. And the IndoPak
waqf marks are still dropped upstream, for the reasons given in `QuranService.cleaned`.

### A second report, and which of two correct positions

**19 November 2026, after the typefaces had shipped:** *"الدِّينِ this is still wrong — it should be
zair not zabar."* Correct, and the first fix had answered a different question than the one asked.

Bundling a Quranic face stopped the kasra being *lost*. It did not settle **which of two legitimate
positions** the kasra is drawn in, and that is a convention rather than a rule, on which the two
mushaf traditions disagree. The Madani convention tucks a kasra beneath the shadda, above the
letter. The South Asian convention puts it below the letter, where a zair always goes. Both are
correct typography. Only one is correct *for the reader* — a kasra drawn above the letter is read as
a zabar by someone who learned from an IndoPak mushaf, which is the original complaint arriving a
second time, unchanged.

The screenshot was magnified eightfold to confirm it: the kasra on the shadda'd lām sat above the
letter, while the plain kasra on the following nūn sat correctly below. Both faces' `GSUB` and `GPOS`
feature tags were then dumped, and they default opposite ways:

| Script | Typeface | Default kasra-under-shadda | Change |
|---|---|---|---|
| Uthmani | Amiri Quran | below the letter — already right | none |
| IndoPak | Scheherazade New | tucked under the shadda — reads as a zabar | `cv62` |

`cv62` is SIL's "Shadda+kasra placement" for U+064D and U+0650 combined with U+0651. Amiri is
deliberately left on its defaults: its `ss05` does the *opposite* of what is wanted — it is the
optional feature that moves the kasra under the shadda — so enabling it would introduce on the
Uthmani side the very defect being fixed on the IndoPak side.

`Font.custom` cannot carry an OpenType feature, so the font is built through CoreText
(`kCTFontOpenTypeFeatureTag`) in `QuranFont.ctFont`.

**Confirmed on a device, build 48, 19 November 2026.** The kasra now sits below the letter in the
IndoPak script, and Uthmani is unchanged and correct.

It took two builds, and the second one is the part worth recording, because the first failed for a
reason that looked exactly like the value being wrong.

Build 47 carried `cv62 = 1` and changed nothing on screen. The obvious reading was a bad setting —
one published source numbers `cv62`'s settings differently from SIL's, and a feature value a font
does not recognise is ignored in silence, so a wrong value and a dropped value look identical. They
are not. Reading the font binary settled the value: `cv62` is a GSUB Type 3 alternate substitution
whose set for `uni0650` is [`uni0650.lowered`, `uni0650`], so 1 selects the lowered form and 2 maps
the glyph back to itself. 1 was right all along, and 2 would have been a wasted build.

What was actually wrong sat one layer further out. **SwiftUI's `Font(_: CTFont)` does not carry a
descriptor's feature settings.** The font was correct, CoreText applied the feature correctly, and
the setting was discarded when the font was handed to `Text`. `QuranFont.arabic` now builds the
font through `UIFontDescriptor` and wraps it with `Font(_: UIFont)`, which does keep it.

Three tests hold the ground this cost. Two shape the string through CoreText and assert the glyph
CoreText chose is named `uni0650.lowered`, with a control proving the font does not already lower
it by default — otherwise the first could pass while proving nothing. The third renders the text
through SwiftUI twice, with the feature and without, and asserts the pixels differ: the only thing
that can catch the font being right and the drawing being wrong, which is precisely what happened
here. A fourth guards a malformed descriptor resolving silently to Helvetica, which would look like
a deliberate change of face.


The fix reaches past the reader, because the defect did. `AdhkarLibrary` carries 316 `shadda`+vowel
pairs across 8,100 Arabic characters and includes Quran outright — Ayat al-Kursi, Al-Ikhlas,
Al-Falaq, An-Nas — and it is rendered by `DhikrCard` on the Today screen and by `NextPrayerWidget`.
Both now use Amiri Quran. The widget is a separate binary and registers fonts through its own
Info.plist, so a font registered by the host app does not reach it; without its own entry the widget
would have kept drawing a kasra where a fatha belongs, on the one surface a person sees without
opening anything.

**Still outstanding.** Arabic elsewhere in the app is still set in the system font: the Divine Names
and basics in `LearnView`, the tasbih phrases, the hadith cards and the family clip captions. None of
those texts contain a `shadda`+vowel pair, so none carries the meaning-changing risk that drove this
change, and they were left alone rather than swept in — but they are inconsistent with the reader and
the adhkar now, which is a typography question for the redesign rather than a correctness one.
