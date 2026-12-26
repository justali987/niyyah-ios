# Rahmah — Bundled Athan Audio Audit

**Audited at:** `05dddfe` (main, PR #3 merged)
**Question asked:** what are these files, where did they come from, and may Rahmah distribute them
commercially on the App Store?

> **RESOLVED, 2 November 2026.** Both placeholder files have been replaced by a commissioned
> recording with full rights assigned in writing, and the fee is paid. Option A below is what
> happened. The audit is kept as written because the reasoning still applies to the photographs
> (§6), which remain open — and because a resolved finding is worth being able to re-read.
>
> See `docs/family-content-credits.md` for the agreement's terms and what is now bundled.

**Answer, as audited: provenance was unrecorded for both files, so commercial distribution rights
could not be established. Both were release blockers.**

---

## 1. What is bundled

| File | Size | Added in | Commit message says | Purpose |
|---|---|---|---|---|
| `Niyyah/Resources/Audio/athan.mp3` | 331 KB | `b184e2e` (2026-07-24) | *"Bundled a 30s trimmed clip for now"* | Full recitation, played in-app while foregrounded |
| `Niyyah/Resources/Audio/athan_notification.wav` | 2.5 MB | `85abadb` (2026-07-25) | *"Fix: at-time prayer notifications now actually play the athan"* | Short clip attached to the at-time notification |

They are two separate assets by necessity, not duplication: `UNNotificationSound` accepts only Linear
PCM in WAV/AIFF/CAF and silently falls back to the default chime at 30 seconds or more, so the
notification clip cannot be the mp3.

## 2. Provenance: what the repository records

**Nothing.** This was searched exhaustively:

| Where provenance would be recorded | Result |
|---|---|
| Commit messages for both files | No source named. `athan.mp3`'s says *"for now"* |
| `docs/family-content-credits.md` (the project's asset-provenance register) | Audio not mentioned at all |
| `CreditsView.swift` (the in-app credits screen) | **No athan credit entry.** Credits Quran text, translation, recitation, IndoPak script, adhkar, hadith, OSM, Apple Maps, Lottie, and the family animations — the athan is absent |
| Embedded file metadata | No reciter, author, copyright or source string in either file |
| `README.md`, any `LICENSE`, any per-asset note | Nothing |

`docs/PRODUCTION-CHECKLIST.md:159` already states the position plainly: *"still using unlicensed test
clips."*

### What this means

The adhan as a **recitation** is not copyrightable — it is a fixed liturgical formula in the public
domain. What is copyrightable is the **specific recording**: the muadhin's performance and whoever
made and fixed that recording hold rights in it. A recording obtained from an unknown source is not
licensed by default, and "it is religious content" is not a licence. Several widely-circulated adhan
recordings are commercial masters belonging to broadcasters or publishers.

**No conclusion about these particular files can be drawn without knowing where they came from — and
the repository does not know.** That is the finding. It is not a claim that they infringe, and not a
claim that they are safe.

## 3. Risk if shipped as-is

Rahmah would be distributing two unlicensed audio recordings commercially, worldwide, under the
user's own developer account. The practical exposure is a takedown or a rights claim after launch,
which is materially worse than resolving it now — an App Store removal is public and affects an app
whose entire proposition is trustworthiness.

## 4. Resolutions, in order of preference

### Option A — Record a muadhin (clean, already prepared)

`docs/athan-recording-permission.md` is a complete, signable release form, with recording guidance
(record the full adhan even though the notification clip is short; the Fajr adhan includes *aṣ-ṣalātu
khayrun min an-nawm*). This yields an unambiguous, exclusive, free-of-royalty asset and a recording
Rahmah genuinely owns the right to use.

**Cost:** one signature and one recording session. **Blocks release until done.**

### Option B — Ship v1 with no athan audio (code-safe today)

Delete both files. **Verified safe:** both consumers already handle absence.

- `AthanPlayer` finds no playback asset → `checkAndPlay` returns early, nothing plays
- `NotificationScheduler` finds no notification asset → `content.sound` falls back to `.default`
- As of this branch, More hides the athan toggles entirely in that state (§5)

The at-time notification still fires, with the system chime. The user still gets every prayer
reminder; they just do not hear a recitation.

**Cost:** v1 ships without an athan. **Unblocks the release gate immediately**, and Option A can land
in v1.1 without any other code change.

### Option C — Licence a recording explicitly

Buy or obtain written permission for a specific recording. Workable, but slower than A and costs
money for an asset A produces free.

### Not an option

Keeping the files while "assuming" they are fine, or crediting them to an unnamed source. A credit
line is not a licence, and inventing a source would be worse than the current silence.

## 5. Engineering fix made on this branch

The audit surfaced a real defect, independent of the licensing question.

**`AthanPlayer.hasBundledAudio` existed from day one and was never called.** It was written precisely
for the missing-file case, correctly, and nothing consumed it. `MoreView` showed "Play the athan" and
its "Play during Prayer Focus" sub-toggle unconditionally. So Option B — the most likely resolution —
would have shipped two switches that governed nothing, plus a footer sentence promising an athan the
build could not play.

Fixed in this branch:

- **New `Niyyah/Core/Audio/AthanAudio.swift`** — one source of truth for athan asset availability.
  Both lookups previously lived privately beside their own consumers, so nothing could ask the
  combined question "is there any athan at all?"
- **`MoreView`** now hides both athan toggles, and drops the athan sentence from the section footer,
  when neither asset is bundled. The stored preference is deliberately left untouched, so it survives
  a build shipped without audio and applies again the moment a licensed recording lands.
- **`AthanPlayer` and `NotificationScheduler`** now read from `AthanAudio` instead of duplicating the
  extension lists.
- **`NiyyahTests/AthanAudioAvailabilityTests.swift`** — 11 tests on the pure availability decision,
  asserted through an injected resource-existence check rather than `Bundle.main`, so they hold both
  before and after the audio files are removed. Includes a guard that mp3 can never be accepted as a
  notification sound — that silent failure is exactly what commit `85abadb` had to fix.

`TodayView`'s "Playing the athan" banner needs no gate: it is bound to `model.athan.isPlaying`, which
cannot become true without a playback asset.

## 6. The same gap exists for the bundled photos — out of scope here, but flagged

While tracing the audio register, the same check was run on everything else bundled. One other gap of
exactly this class turned up:

**Ten JPEG photographs** (~1.1 MB) in `Niyyah/Resources/Photos/` — five `hadith_*.jpg` shown as
header strips above hadith cards, five `ramadan_*.jpg` behind Ramadan's daily cards. Added in
`4b6cbc1` and `cf8f63d` (both 2026-07-26).

- No source named in either commit message
- Not listed in `docs/family-content-credits.md` *(since corrected — it is now)*
- No credit entry in `CreditsView.swift` — correct, and no obligation to have one
- No embedded EXIF author, copyright or source string in any of the ten files

> **Correction, 4 November 2026.** The claim above that provenance was unrecorded was **wrong**, and
> the error was mine: I searched commit messages, the asset register, the credits screen and EXIF,
> but not **code comments**. Two of them — in `SampleContent.swift` and `PhotoBackedCard.swift` —
> record the images as **Unsplash License**, free for commercial use with no attribution required.
>
> That is a claim rather than a verified source list, and it covers only the Ramadan path; the five
> `hadith_*` images carry no licence comment. But "a recorded claim naming a permissive licence" is a
> materially different position from "nothing at all", and the difference changed the decision.
>
> Resolved by removing `ramadan_small_acts.jpg` — the single bundled image containing a person,
> which is precisely what the Unsplash License does not cover — and recording the rest honestly,
> caveat included, in `docs/family-content-credits.md`. The lesson worth keeping: an audit that
> searches four places and finds nothing has established something about those four places, not
> about the world.

This is the same unresolved question as the athan: stock photography is licensed per-image, and
several common sources require attribution or forbid commercial redistribution. `family-content-credits.md`
notes Pixabay as an approved future source but records nothing as having been taken from it.

**This needs the same answer as the athan before release.** It is listed in
`docs/RELEASE-BLOCKERS.md` as its own blocker rather than folded into this one, because the
resolutions differ — photos can be replaced individually, and unlike the athan their absence has no
graceful-degradation path verified yet.

## 7. Verified state after this branch

| Check | Result |
|---|---|
| Does the app still build and run with both audio files absent? | Yes — both consumers guard for it, and now so does the UI |
| Would a user see a control that does nothing? | No — gated, with tests |
| Is the athan credited anywhere in-app? | Yes — the reciter is named beside the control that plays him (`AthanVoice.reciterName`) |
| Is the licensing question resolved? | **Yes, as of 2 November 2026.** See the correction below |

### Correction, 25 November 2026 — §4 was answered three weeks ago

The two rows above read **No** for most of this document's life, and sections 3 and 4 are written on
that footing. They are out of date, and the staleness was doing real harm: it was the stated reason
for not bundling the full recitation, twenty-three days after the question had been settled.

The adhan was **commissioned**, and the rights were **assigned in writing** — Voice Recording Rights
Assignment and Consent Agreement, signed by both parties 2 November 2026, fee paid, rights assigning
on payment. Worldwide, exclusive, perpetual, irrevocable, royalty-free, transferable, sublicensable.
Moral rights waived, including objection to edits, which is what permits the trimmed clips. The
reciter is Sayed Walid Rahimi, commissioned via Upwork job #1027185225.

The record is `docs/family-content-credits.md`, and `AthanVoice` has carried the same statement in a
doc comment since the voice picker was built. Read that file, not sections 3 and 4 of this one, for
the rights position. Those sections are kept because they are the audit that caused the commission;
they describe a problem that has since been solved, not a problem that exists.

---

## 8. The full-athan question, and why v1 ships a short clip

> **Superseded on 25 November 2026 by section 9.** What follows is accurate as the
> record of a decision taken on 4 and 13 November, and the constraints it describes still
> hold. The conclusion does not: AlarmKit is no longer a v1.1 deferral, and "keeps sounding
> until dismissed" is no longer the goal. Read section 9 first.

Raised on 4 November 2026: other athan apps play the full adhan without the app being open. If they
can, why can't Rahmah?

### The cap is real

Apple's `UNNotificationSound` documentation is explicit: *"Sound files must be less than 30 seconds
in length. If the sound file is longer than 30 seconds, the system plays the default sound
instead."* Muslim Pro's own support pages give the same reason for their truncated adhan.

So no notification, from any app, plays a three-minute adhan. That part is settled.

### But "no workaround exists" was wrong

Three approaches do exist, and apps that appear to play the full athan are using one of them.

**AlarmKit (iOS 26+) — the sanctioned route.** Apple's documentation states an AlarmKit alarm
*"overrides both a device's focus and silent mode."* It presents like a Clock alarm, with a Stop
button, so it **keeps sounding until dismissed** — which is what people experience as "the full
athan". It needs `NSAlarmKitUsageDescription` and a runtime authorization prompt, but **no special
entitlement**. Third-party sources suggest alarm sounds carry the same `.caf`/`.aiff`/`.wav` and
30-second constraints; Apple's documentation does not say, and the looping behaviour may make it
moot. Unverified — check before building.

**Background audio mode — how it was done before iOS 26.** Declare `UIBackgroundModes: audio`, keep
a near-silent audio session alive continuously so the app is never suspended, then play the full
recitation at prayer time. Muslim Pro's "Sleep Mode" is this.

**Chained 30-second notifications.** Audible gaps, a cluttered lock screen. Not seriously
considered.

### The decision, and why

**v1 ships the short notification clip. AlarmKit is a v1.1 feature.**

Updated 13 November 2026: the clip was 25 seconds and is now 18.2, cut at the recitation's own
second pause. The length was never the real constraint. Tested on a device, iOS retracts the
notification banner after about seven seconds on an *unlocked* phone and stops the sound with
it, wherever it has got to — the 25-second version was cut 1.6 seconds into a 12-second phrase,
mid-word, which reads as broken rather than as brief. No app controls banner duration. The cut
point therefore has to be a phrase boundary, so that what is heard is whole whenever it stops.
A locked phone still hears the clip through to its end.

Background audio is rejected outright, on two grounds. It drains battery around the clock, which is
incompatible with an app whose whole proposition is being calm and light. And App Store guideline
2.5.4 restricts background modes to their intended purpose — playing silence to stay resident is a
known rejection risk, and this is a first submission.

AlarmKit is the right answer, but not now. Rahmah's deployment target is iOS 17 and AlarmKit needs
iOS 26, so it would be availability-gated to current devices only. It also brings its own permission
prompt, a widget extension requirement for countdown presentations, and a different alerting UI —
real feature work, outside the v1 scope freeze, days before a first submission.

It makes a clear v1.1 headline: the athan sounds through silent mode and keeps going until you stop
it.

---

## 9. The requirement, as the owner stated it on 25 November 2026

> *"I want the athan to be continuously played but not looped. Instead of the position of the
> phone, standby or silent, app open or app closed, the athan should always play when its time for
> the athan to play."*

Recorded as a rule in `AGENTS.md` under **Athan playback**. Three things it asks for, and they are
not the same thing:

1. **In full.** The recitation reaches its own ending rather than being cut at a time limit.
2. **Once.** Not looped. A fragment of the call to prayer repeating is explicitly not the answer --
   it is a worse outcome than a short clip, not a better one.
3. **Regardless of device state.** Locked, silent, Focus on, app closed. No exceptions.

### What (1) and (3) cost, and what (2) now rules out

Section 8 established that no notification sound delivers (1) or (3): the documented cap is *"less
than 30 seconds"*, and a banner retracting on an unlocked phone stops the sound wherever it has got
to. That is settled and unchanged.

AlarmKit, built on branch `claude/full-adhan-alarm` (commit `0102827`), delivers (3). Apple's own
words are that an alarm *"overrides both a device's focus and silent mode, if necessary"*, and the
system schedules it, so it fires with the app not running.

Requirement (2) is what is newly at risk, and it points straight at the open question rather than
away from it. An AlarmKit alarm presents like a Clock alarm and holds until someone taps Stop. If it
sounds its audio on a **loop** while it holds -- which is what a Clock alarm does -- then the build
currently in CI hands it the 18.2-second clip and a person hears the opening of the adhan over and
over. That satisfies (3) while violating (2) more offensively than today's behaviour does, because
what repeats is scripture cut mid-phrase.

So the device test has two questions, not one, and the second now matters more than the first:

- **Does `AlertSound.named(_:)` accept a file longer than 30 seconds?** Apple documents no limit
  here, unlike `UNNotificationSound`, but documents no absence of one either.
- **Does the alarm loop its sound while the alert holds?**

### The resolution each answer implies

| Longer file accepted | Loops | What it means |
|---|---|---|
| Yes | Yes | The loop point falls after the adhan has finished, so it is heard once, whole. The requirement is met. |
| Yes | No | Met, and more cleanly. |
| No | Yes | **Blocked.** A 30-second ceiling plus a loop cannot produce (1) and (2) together. Say so; do not reach for background audio. |
| No | No | Partial: silent mode and a closed app are solved, the full length is not. |

The top two rows are the ones the build now aims at, and the file it carries is the whole recitation
either way.

### The format job is already solved, and it did not need a Mac

The full take exists as mp3 (`Niyyah/Resources/Audio/athan.mp3`, `athan_fajr.mp3`) and as a 48 MB
raw WAV under `Original Raw/`. The system sound facilities read Linear PCM, IMA4, uLaw and aLaw in
`.caf`, `.aiff` or `.wav` -- not mp3. An earlier draft of this section said that meant `afconvert`
on a Mac. It does not: ffmpeg writes the same IMA4-in-CAF container, and the conversion was verified
on the Windows development machine.

```
ffmpeg -i "Original Raw/Azan Edited by Syed/Regular_Adhan_1_Original_Clean.wav"        -ar 22050 -ac 1 -c:a adpcm_ima_qt athan_full.caf
```

The result is **1.9 MB for the complete 2 minutes 48 seconds** -- `adpcm_ima_qt`, 22.05 kHz, mono,
confirmed by ffprobe. Against the 1.6 MB the 18.2-second clip already occupies as a 44.1 kHz WAV,
the whole adhan costs roughly 300 KB more. Bundle size is not the obstacle and never was.

### Done, on 25 November 2026

Both files are bundled and the alarm sounds them:

| File | Length | Size |
|---|---|---|
| `athan_alarm.caf` | 2m48s | 3.9 MB |
| `athan_alarm_fajr.caf` | 3m14s | 4.5 MB |

Converted from the delivered 24-bit WAV masters rather than from the bundled mp3s, so nothing is
transcoded twice. Mono IMA4 at 44.1 kHz, which is why both fit in 8.4 MB where linear PCM would have
cost roughly 32 MB. `AthanAudio.alarmSoundFilename` resolves them and **has no fallback to the
notification clip**, deliberately: a prayer with no full-length sound gets no alarm and keeps its
ordinary notification, because today's seven-second cut is a better outcome than a fragment on a
loop.

I had recorded provenance as the blocker here, on the strength of section 7's "No. This is a human
decision." That was wrong and the correction is above — the rights were assigned on 2 November. The
owner's answer when asked was simply *"the athan was already given before, just use it."*

**A side-effect worth naming.** The Fajr *notification* clip is a known byte-identical copy of the
regular one, so for its whole life the notification at Fajr has not contained *aṣ-ṣalātu khayrun min
an-nawm*. The two full takes are genuinely different recordings — verified by comparing the first
twenty seconds and the 60-90 second window, and they differ in length by 25 seconds — so the Fajr
**alarm** does carry it. On iOS 26 and later, Fajr finally sounds like Fajr. The missing Fajr
notification cut is still wanted for older devices.

### What is left to find out

Only the device behaviour, and the stakes are now lower than they were. If an undocumented length
cap exists in `AlertSound.named(_:)`, `schedule` throws, `replaceAll` reports that prayer as not
accepted, and it keeps its notification -- the same degradation as a missing file, and no worse than
the build before this one. What to check:

- Does the alarm accept a 2m48s sound at all?
- Does it play the recitation through, or loop it? Either satisfies the requirement now that the
  file is the whole adhan, but which one it does should be written down here.
- Does the alert's Stop button cut the audio immediately?

### What stays rejected

Background audio is unchanged from section 8: a battery cost incompatible with the app's whole
proposition, and App Store guideline 2.5.4 exposure on a first submission. This requirement does not
reopen it. Chained notifications are likewise still out -- audible gaps between segments are a loop
by another name.

### iOS 17 to 25

AlarmKit is iOS 26 and later. On an older iPhone the notification path is all there is, so (1) and
(3) are not deliverable there and the clip behaves as section 8 describes. The toggle in More is
hidden rather than shown-and-broken on those devices. This is a gap in the requirement, stated
rather than papered over.
