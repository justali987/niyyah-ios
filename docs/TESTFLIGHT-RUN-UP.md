# Rahmah — from PR #4 to a verified TestFlight build

**Written 4 November 2026.** Every step here is yours to run. `AGENTS.md` reserves merging to
`main`, creating `build-*` tags and triggering Codemagic to explicit human action, naming the exact
commit — so nothing in this document is something an agent may do on your behalf.

The point of writing it down is that the sequence has an order that matters, and one step in it can
only be verified on real hardware.

---

## Before you start

| Check | Why |
|---|---|
| PR #4 CI is green on its **current head** | `AGENTS.md`: only a green macOS run **on the exact commit** is build evidence. An older green run is not |
| You have decided A5 (the privacy label) | If you declare Precise Location, `PrivacyInfo.xcprivacy` changes — and a manifest change must be **in the build**, not added afterwards |
| You have decided A6 (the app name) | Renaming the App Store Connect record is independent of the build, but do it before you look at the build in TestFlight so the two agree |

A5 is the one that genuinely gates this. A manifest edit after the build means rebuilding.

## 1. Merge PR #4

Squash-merge, as PR #3 and PR #5 were. The branch is `claude/release-readiness`.

After merging, **note the merge commit SHA on `main`**. That is the commit everything below refers
to, and the one to name if anything needs discussing later.

Then confirm CI goes green on `main` itself. A push to `main` triggers the workflow, and `main` is
not a pilot branch so the budget gate waves it straight through.

## 2. Cut the tag

```bash
git checkout main
git pull
git tag build-$(date +%Y%m%d-%H%M)
git push origin --tags
```

The tag pattern Codemagic watches is `build-*` (`codemagic.yaml`, `tag_patterns`), and
`cancel_previous_builds: true` means a second tag supersedes a running build rather than queueing
beside it.

**This starts a paid macOS build.** One tag, one build.

## 3. While it runs

Codemagic's workflow is `ios-testflight` ("Rahmah iOS · TestFlight"). It generates the project from
`project.yml`, sets the build number from its own counter, fetches or creates signing files for
**both** bundle IDs, builds a signed IPA and uploads.

Note that `submit_to_testflight: false` in the publishing block — the build is uploaded to
TestFlight but **not** submitted for Beta App Review. That is the right setting for internal
testing; it means testers on your internal group get it, external groups would not.

Codemagic reports back to GitHub under a single check-run name that it **updates in place**. Reading
a stale copy of that check once produced a confidently wrong conclusion in this project — if you are
unsure whether a build ran, look at Codemagic's own build list rather than the GitHub check.

## 4. On the device — what actually needs testing

Most of this release is covered by 388 automated tests. Three things are not, because they cannot be.

### 4a. The Fajr athan — the only genuinely new runtime path

**This has never run on hardware.** The tests prove the right *file is chosen*; they cannot prove iOS
*plays* it.

| Check | How | What failure looks like |
|---|---|---|
| **Fajr notification sound** | Set a reminder to fire at a time you can wait for, or temporarily shift the device clock | **iOS substitutes the default chime silently** if the clip is too long or wrongly encoded. A default chime where you expected an adhan is the failure — there is no error |
| **Fajr in-app athan** | Have the app open at Fajr | Should be the longer recitation containing *aṣ-ṣalātu khayrun min an-nawm* |
| **The other four** | Open at any other prayer | Should be the ordinary adhan, **not** the Fajr one |
| **Both notification clips** | Listen to the end on a **locked** phone | 18.2 seconds, ending on a phrase and fading to silence. An abrupt cut means the fade did not survive encoding. Unlocked, iOS retracts the banner after a few seconds and cuts the sound — that is iOS, not a defect |

The first row is the one to care about. The clips were verified as 18.2 s, 16-bit mono linear PCM —
inside every documented constraint — but Apple's fallback is silent by design, and a `caf`/`wav`
quirk on a real device would look identical to everything working until you notice it is the wrong
sound.

### 4b. Arabic — the interpolated strings

**Switch the device to Arabic for this.** Arabic coverage went from 31% to 85%, and the interpolated
strings are the part that cannot be verified any other way: SwiftUI builds their keys by substituting
format specifiers, so a wrong specifier **binds to nothing and fails silently** — you see English
where Arabic should be, with no error anywhere.

| Where | Expect | Failure looks like |
|---|---|---|
| Prayer Assistant, a routed result | `١٢ دقيقة مشيًا` | "12 min walk" in English |
| Quran surah list | `… · ٧ آيات` | "· 7 ayahs" |
| Prayer Focus duration picker | `٥ دقائق` **and** `١٥ دقيقة` | Either the English, or `٥ دقيقة` — see below |
| A pre-prayer reminder notification | Arabic throughout | English fragment mid-sentence |
| More, at the very bottom | `رحمة ١٫٠ · صُنع بعناية` | English version string |

**The Prayer Focus picker is the one to look at closely.** Arabic agrees nouns with the count across
six categories, and 5 and 15 fall in different ones: `٥ دقائق` but `١٥ دقيقة`. If both read `دقيقة`
the `.stringsdict` is not binding and only the singular form is coming through — which looks almost
right, and is wrong half the time.

Also worth a glance while you are in Arabic: the layout mirrors to right-to-left, so check nothing
is clipped or overlapping on Today and in the Prayer Assistant.

### 4c. The photoless Ramadan card

`ramadan_small_acts.jpg` was removed and the "Small acts" card now draws a navy-into-ink gradient
instead. **Nobody has seen it rendered.** The gradient is fixed rather than adaptive because the
card's text is hard-coded white — check it reads properly in **both** light and dark mode.

Ramadan cards rotate by day, so you may need to wait for card 3 or change the device date.

### 4d. Everything the smoke test already covers

Prayer times against a local source, the Qibla, a surah loading, and a nearby prayer-space search
from a real location where the results make geographic sense. The last one is a judgement about
whether results make sense from where the phone actually is — **not** whether anything is within a
particular distance, since there may genuinely be nothing mapped nearby.

## 5. If something is wrong

Fix it on a branch, get CI green, merge, and cut a **new** tag. Do not retag.

Resist the temptation to retry the same tag: approval for one commit does not carry to another, and
`AGENTS.md` requires each build to be authorised against an exact commit.

## 6. What this build is not

It is **not** an App Store submission. Still outstanding before that:

| | |
|---|---|
| **A3** | Islamic content review — the pack is written and with you, waiting on a reviewer |
| **A4** | Redeploy `rahmah-privacy.html` **and** `rahmah-support.html` together; both are stale on the live site |
| **A6** | Rename the App Store Connect record |
| **A7** | 6.9-inch screenshots, taken **from this build** — the current set is from 10 August and predates every Prayer Intelligence feature |
| **A9** | Age rating and content-rights questionnaires — answerable now that A1 and A2 are closed |

**A7 is the reason this build matters beyond testing.** Screenshots have to come from the build you
submit, so this is the one that generates them.

---

## The short version

1. Decide A5 → merge PR #4 → confirm `main` is green
2. `git tag build-$(date +%Y%m%d-%H%M)` → push the tag → one Codemagic build
3. On device: **Fajr notification sound first**, then the Fajr in-app athan, then the photoless card
   in both appearances
4. Take the 6.9-inch screenshots from this build
5. Then the submission work, which needs no further builds
