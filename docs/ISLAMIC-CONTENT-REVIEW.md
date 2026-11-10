# Rahmah — Islamic Content Review Checklist

**For:** a qualified human reviewer (an imam, a student of knowledge, or someone with recognised
training in ʿaqīdah and ḥadīth sciences).
**Prepared at:** `05dddfe`. Inventory counts below are measured from the source, not estimated.

**This document asks questions. It does not answer them.** Nothing in Rahmah's engineering has made
or should make a religious ruling. Where a judgement is needed, the item says so and leaves it blank.

---

## 0. How to use this

Rahmah ships a fixed, finite body of religious content — no user-generated text, no AI generation at
runtime, no remote content feed that could change after review. **Everything a user can ever see is
reviewable now, and this list is the complete set.**

Review in the order given; §1 is the largest body of text and the most mechanical, §5 is the
highest-consequence.

Mark each item ✅ (approved), ✏️ (approved with a correction — write the correction in), or ❌
(remove). Anything marked ❌ can be deleted without touching code: every content pool degrades to a
shorter pool.

---

## 1. Adhkar — 50 entries

**Location:** `NiyyahKit/Content/AdhkarLibrary+Generated.swift`
**Count:** 26 morning, 24 evening (16 are said at both times and appear in both arrays, so each array
reads straight through as a complete sitting).

**Source as recorded in the file header:** *Ḥiṣn al-Muslim* (Fortress of the Muslim) by Saʿīd bin
ʿAlī bin Wahf al-Qaḥṭānī, via the `Morning-And-Evening-Adhkar-DB` dataset (MIT licence).
Arabic, transliteration and English translation are reproduced **verbatim** from that dataset.

**Already handled in engineering, and worth the reviewer knowing:** these three fields are plain
`String` rather than `LocalizedStringResource` *specifically* so they can never be routed through the
app's string catalogue and re-translated. That is deliberate and should not be "fixed."

### To check

- [ ] **1.1** Is *Ḥiṣn al-Muslim* an acceptable source for this app's audience? (Widely used; the
      reviewer's call.)
- [ ] **1.2** Spot-check 8–10 entries' Arabic against a printed *Ḥiṣn al-Muslim* — the dataset is
      third-party and was not verified character-by-character by anyone on this project.
- [ ] **1.3** Are the English translations acceptable, or do any mislead?
- [ ] **1.4** Is the transliteration scheme consistent and usable?
- [ ] **1.5** Is each entry correctly placed in morning vs evening vs both? (The dataset's
      classification was taken as given.)
- [ ] **1.6** Does any entry carry a repetition count that is stated wrongly or omitted?
- [ ] **1.7** Does anything here read as an obligation where it is in fact recommended?

## 2. Hadith — 5 entries

**Location:** `NiyyahKit/Content/HadithReference.swift`
**Shown:** as photo-header cards in the app and as plain text in the widget.

| id | Citation as shipped |
|---|---|
| `intention` | Ṣaḥīḥ al-Bukhārī 1; Ṣaḥīḥ Muslim 1907 — ʿUmar ibn al-Khaṭṭāb (raḍiya Allāhu ʿanh) |
| `hasteningToPrayer` | *(read from source)* |
| `comfortUsWithPrayer` | *(read from source)* |
| `loveForYourBrother` | *(read from source)* |
| `speakGoodOrBeSilent` | *(read from source)* |

The file states every entry was checked against sunnah.com before being added, and instructs:
*"never invent or paraphrase a citation."*

### To check

- [ ] **2.1** Verify all 5 citations (collection + number + narrator) against a printed collection or
      sunnah.com. **This is the single highest-risk content item in the app** — a misattributed
      hadith is a serious error, and five is few enough to check completely.
- [ ] **2.2** Is each Arabic text complete and correctly vocalised, with no truncation that changes
      the meaning?
- [ ] **2.3** Is each English translation faithful? Does any read as the reviewer's own wording rather
      than a translation?
- [ ] **2.4** Is each hadith's grading (ṣaḥīḥ etc.) correctly implied by its citation?
- [ ] **2.5** Is each hadith appropriate in the context it appears in? `hasteningToPrayer` and
      `comfortUsWithPrayer` are shown specifically when a prayer is approaching.
- [ ] **2.6** **Structural risk, flagged by engineering:** `translation` and `citation` are
      `LocalizedStringResource`, so they route through the string catalogue. They are **not** in
      `ar.lproj` today — verified — so they fall through to English and nothing is machine-translated.
      But the structure permits a future translator pass to translate them. Should these be converted
      to plain `String`, as the adhkar already are? *(Engineering recommends yes; it is a one-line
      change per field and removes the risk permanently. Confirm.)*

## 3. The 99 Divine Names — 99 entries

**Location:** `NiyyahKit/Content/DivineNames.swift` (Arabic, transliteration, meaning)

### To check

- [ ] **3.1** Is the list itself acceptable? (The specific enumeration of 99 differs between
      traditions — the Tirmidhī list is the most common but is not the only one.)
- [ ] **3.2** Are the English meanings theologically sound? **This is the second-highest-risk item:**
      a careless rendering of a Divine Name is an ʿaqīdah problem, not a translation problem.
- [ ] **3.3** Is each Arabic form correct and correctly vocalised?
- [ ] **3.4** Is the presentation appropriate — any adab concern with how the Names are displayed?

## 4. Quran — fetched at runtime, not bundled

**Location:** `Niyyah/Core/Quran/QuranService.swift`. Only the surah number is sent; no text is
bundled or cached as a Rahmah-owned copy.

**Sources, as credited in `CreditsView`:** Uthmani mushaf and Saheeh International translation via
`alquran.cloud`; recitation by Mishary Rashid Alafasy; IndoPak script via `quran.com`.

### To check

- [ ] **4.1** Are these acceptable sources for mushaf text, translation and recitation?
- [ ] **4.2** Is Saheeh International the right default translation for this audience?
- [ ] **4.3** Is the Arabic rendered correctly on device — script, vowel marks, line breaking? (Needs
      a device, not a code read.)
- [ ] **4.4** Is there any adab concern with how Quran text is displayed, scrolled, or interrupted?
- [ ] **4.5** Confirm no Quran text is ever paraphrased, shortened, or passed through the app's
      translation catalogue. *(Engineering has verified it is fetched and displayed, never
      transformed — but confirm the intent is right.)*

## 5. Family section — 35 clips

**Location:** `Niyyah/Core/Family/FamilyLibrary.swift`. Words, structure and scene design are all
Rahmah's own; the animations are third-party (§6).

**This is the highest-consequence section** — it teaches children, in Rahmah's own voice, without a
scholarly source behind each sentence.

### To check

- [ ] **5.1** Read **all 35 clips in full.** Is every statement about Islam correct?
- [ ] **5.2** Does anything state a disputed position as settled?
- [ ] **5.3** Does anything oversimplify to the point of being wrong?
- [ ] **5.4** Is the tone right for children without being doctrinally loose?
- [ ] **5.5** Any depiction concern — the Prophet ﷺ, companions, or angels must not be depicted
      (applies to §6's animations too).
- [ ] **5.6** Does anything imply a child must do something that is not in fact obligatory for them?
- [ ] **5.7** Are the duʿāʾ and dhikr quoted inside clips sourced, or are they Rahmah's paraphrase?
      *(If any are paraphrased, that is a finding — flag it.)*

## 6. Animations and photographs

### 6a. Lottie animations — 9 files

**Location:** `Niyyah/Resources/Lottie/`. Licensing is settled (Lottie Simple License, free for
commercial use) and recorded in `docs/family-content-credits.md`.

**That document states plainly: "Not yet visually reviewed."** They were chosen by title and
downloaded on a machine that cannot render them.

- [ ] **6.1** Open every animation on a device. Does each match its step's caption?
- [ ] **6.2** Does any depict the Prophet ﷺ, companions, or angels?
- [ ] **6.3** Is any figure drawn immodestly, or anything else inappropriate for children?
- [ ] **6.4** Does each read clearly inside a 200 pt circle, in light and dark mode?

Any file failing review: delete it from `Resources/Lottie/` and remove its `lottie:` reference in
`FamilyLibrary.swift` — the step falls back to its SF Symbol automatically.

### 6b. Photographs — 10 files

**Location:** `Niyyah/Resources/Photos/` — five `hadith_*.jpg` as header strips above hadith cards,
five `ramadan_*.jpg` behind Ramadan's daily cards.

**⚠️ Their provenance is unrecorded** — no source in any commit message, not in
`family-content-credits.md`, no credit entry in `CreditsView`, and no embedded EXIF author or
copyright in any of the ten. This is a **licensing** blocker tracked in `docs/RELEASE-BLOCKERS.md`,
separate from this content review. Listed here because it also needs a content judgement:

- [ ] **6.5** Is each photograph appropriate above the specific hadith it accompanies?
- [ ] **6.6** Any modesty or depiction concern in any image?
- [ ] **6.7** Is using photography behind religious text appropriate at all? *(A reasonable reviewer
      could say no. If so, deleting all ten resolves both this and the licensing blocker at once —
      `photoAssetName` is already optional and the cards render without it.)*

## 7. Prayer times, Qibla and calculation

Covered in detail by `docs/WINTER-PRAYER-TIME-VALIDATION.md`. The religious questions only:

- [ ] **7.1** Is 18.2°/18.2° with the stated adjustments the right default for the UAE?
- [ ] **7.2** Is offering a madhhab choice for Asr (standard vs Hanafi) presented correctly and
      without implying one is more correct?
- [ ] **7.3** Is `.middleOfNight` the right high-latitude rule default?
- [ ] **7.4** Is the Calculation screen's explanation of each method accurate and non-ranking?
- [ ] **7.5** Is Sunrise correctly presented as a time marker and **not** as a prayer? *(Engineering
      note: the app uses `Prayer.isSalah` — `self != .sunrise` — as the single classification, so
      Sunrise is excluded from athan, logging and the opportunity engine. Confirm that is right.)*

## 8. Wording and framing throughout

- [ ] **8.1** Does any screen imply Rahmah has religious authority it does not have?
- [ ] **8.2** Does any reminder or streak create guilt about missed prayers? *(The app's stated
      design intent is calm, not pressure — confirm it reads that way.)*
- [ ] **8.3** Is "Rahmah" itself an appropriate name for this app?
- [ ] **8.4** Are Arabic terms (musalla, jamāʿah, adhān, athan) used correctly and consistently?
- [ ] **8.5** Is the Prayer Assistant's framing — suggesting *where* to pray and *whether there is
      time* — appropriate, given it is making a practical and not a religious judgement?

---

## 9. What engineering has already settled

So the reviewer does not re-derive it:

| Claim | Status |
|---|---|
| No AI generates religious content at runtime | Verified — no generation anywhere |
| No user-generated religious content | Verified — no such feature exists |
| Religious text is never machine-translated | Verified — adhkar are plain `String` by design; hadith are `LocalizedStringResource` but absent from `ar.lproj`, so they fall through to English. §2.6 proposes closing the structural gap |
| Every hadith carries an exact citation | Verified structurally — `citation` is non-optional. **Correctness of the five citations is §2.1** |
| Quran text is never modified | Verified — fetched and displayed, never transformed |
| Content can be removed without code changes | Verified — every pool degrades |
| Content is fixed at build time and fully reviewable | Verified — no remote content feed |

## 10. Sign-off

| Field | |
|---|---|
| Reviewer name | |
| Qualifications | |
| Date | |
| Commit reviewed | |
| Sections approved | |
| Items requiring change | |
| Approved for public release? | |

**No engineering sign-off substitutes for this.** The release-blocker checklist treats an unsigned
§10 as an open blocker.

---

### Waived, 10 November 2026

The table above is **still blank, deliberately**. On 10 November 2026 the owner decided to proceed
to release without this review, and `docs/RELEASE-BLOCKERS.md` records A3 as *waived* rather than
closed.

Nothing here has been read by a qualified person. This note is not a sign-off and must never be
cited as one — it is the opposite, a record that the sign-off did not happen. The table is left
empty rather than filled with an engineering name, because a waiver and a review are
indistinguishable six months later unless the document says which one occurred.

If a reviewer is found at any point, before or after release, the table above is still the thing to
sign, and signing it would upgrade A3 from accepted to reviewed.
