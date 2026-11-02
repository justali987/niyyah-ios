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
| `athan_notification.wav` | Regular adhan, original clean | Trimmed to 25s with a 2s fade, converted to mono 44.1 kHz 16-bit linear PCM |
| `athan_notification_fajr.wav` | Fajr adhan, original clean | Same treatment |

The notification clips are cut from the **clean** versions rather than the processed ones: a
25-second cut through a 2–3 second reverb tail sounds truncated, and a notification has to read
clearly at low volume. They must stay under 30 seconds and in linear PCM — iOS does not error on a
longer or wrongly-encoded sound, it silently substitutes the default chime.

The masters (all eight delivered files, raw and processed) are **not** in this repository. They are
roughly 230 MB and belong in the owner's own archive, not in git history.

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
