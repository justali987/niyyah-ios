# Rahmah v1 — Release Blocker Checklist

**Maintained at:** branch `claude/release-readiness`, from `main` at `05dddfe`
**Last updated:** 2026-11-06

Every row has evidence, an owner, and a condition that closes it. **Owner "you"** means it needs a
decision or an action in a console/room engineering cannot reach. **Owner "engineering"** means it
can be closed with code.

Status: 🔴 blocking · 🟡 needs a decision, may not block · ✅ closed

---

## A. Blocking — must close before App Store submission

| # | Blocker | Evidence | Owner | Closes when |
|---|---|---|---|---|
| **A1** | ✅ **CLOSED 2 Nov 2026 — athan audio commissioned and rights assigned.** Two placeholders replaced by a recording from Sayed Walid Rahimi (Upwork job #1027185225). Signed Voice Recording Rights Assignment, 2 Nov 2026: all rights worldwide, exclusive, perpetual, irrevocable, royalty-free (clause 5); mobile apps named explicitly (6.1); moral rights waived (7); warranted original with no third-party audio or AI (12) plus indemnity (13). Fee paid, which is the condition rights assign on (5.1). Provenance recorded in `docs/family-content-credits.md`; credited in-app. | done | **Closed.** |
| **A2** | ✅ **CLOSED 4 Nov 2026 — provenance recorded, the one risky image removed.** The original finding was partly wrong: two code comments (`SampleContent.swift`, `PhotoBackedCard.swift`) do record these as **Unsplash License**, free for commercial use, no attribution. That is a claim without photo IDs or URLs, and the register says so rather than overstating it. `ramadan_small_acts.jpg` was deleted — the only bundled image containing a person, and the Unsplash License grants no rights over identifiable people. The remaining nine are landscape or architecture. Recorded in `docs/family-content-credits.md`; pinned by `NiyyahTests/BundledPhotoTests`. | done | **Closed.** |
| **A3** | ⚪ **WAIVED 10 Nov 2026 — the owner chose to proceed without the review. Not closed by one.** This row is off the critical path by decision, not by evidence, and the distinction is the whole reason it is still here. §10 of the review document remains **blank**: no reviewer has been named, nothing has been read by a qualified person, and filling that table in to tidy this up would be inventing a record. What was waived is specific — 50 adhkar, 5 hadith, the 99 Divine Names, 35 family clips, 9 animations and 10 photographs go to real users unexamined by anyone qualified in the subject. What engineering can vouch for is narrower and is set out in §9 of that document: every phrase carries a source reference, the Divine Names list states its own grading, and the Quran text is fetched rather than bundled. None of that is a judgement about whether the content is sound. The two gates this previously held — external TestFlight and App Store submission — did **not** open with it: on 10 Nov 2026 the owner held all distribution internal (see AGENTS.md, Release and repository safety). So the waiver reaches exactly as far as the 6 Nov build did — the App Store Connect team and nobody else — and is **inert for now**. It starts to matter on the first external build, which is the moment to reopen this row rather than treat it as already settled. If a reviewer is ever found, §10 is still there to sign, and signing it would close this properly. | `docs/ISLAMIC-CONTENT-REVIEW.md`, §10 still unsigned | **you** (accepted the risk) | **Waived.** A signed §10 would still upgrade this from accepted to reviewed |
| **A4** | ✅ **CLOSED 5 Nov 2026 — both pages deployed and verified live.** Fetched `abualigroup.ae/rahmah/rahmah-privacy.html` and `…/rahmah-support.html` and diffed each against its repository copy: **byte-identical**, so this is verification rather than a spot-check. The privacy policy now reads "Last updated: 7 October 2026" and names Apple Maps three times and MapKit once, which was the substance of the gap. The support page carries every B4 correction, confirmed by the three strings that only the new copy contains: "No mapped prayer spaces found nearby", "Reading options" and "Musalla on". One thing to carry into App Store Connect: the host 301-redirects the apex to `www`, so give Apple `https://www.abualigroup.ae/rahmah/rahmah-privacy.html` and skip the hop. | done | **Closed.** |
| **A5** | ✅ **CLOSED 5 Nov 2026 — Precise Location is declared.** Not linked to identity, never used for tracking, purpose App Functionality. The question turned on whether the OpenStreetMap Overpass endpoint retains request coordinates — a fact about someone else's server that nobody here can establish — so the answer was chosen because it is **correct either way**: over-declaring is not a violation, while an inaccurate label is grounds for rejection and post-release removal. `Niyyah/PrivacyInfo.xcprivacy` carries the declaration and the reasoning; the widget manifest is unchanged and still declares nothing, correctly, since it makes no network requests. The guard test was rewritten rather than left to pass vacuously: it now parses both manifests and fails if the declaration is emptied, widened to linked or tracking, or left disagreeing with the checklist. | done | **Closed.** The App Store Connect answers were entered and published on 5 Nov 2026 and now agree with the manifest: one data type, Precise Location, used for App Functionality, not linked to identity, not used for tracking. The record had been published three months earlier as **"Data Not Collected"**, which would have contradicted the binary on submission; the product page preview now reads "Data Not Linked to You — Location". Apple's own wording in that dialog settles the question more firmly than the reasoning this was decided on: the Optional Disclosure exemption requires *all* its criteria to be met, and states that data collected on an ongoing basis after an initial permission request must be disclosed |
| **A6** | ✅ **CLOSED 5 Nov 2026 — record renamed to `Rahmah: Salah & Life` (20 chars).** Guideline 2.3.7 is satisfied: the store record and the installed app both read Rahmah, which was the rejection risk. App Store Connect accepting the name on save is also the only definitive proof it was available, which no API check could give. It is **not** the name recorded as decided (`Rahmah: Prayer Times & Qibla`); the shorter one was chosen at the console. The consequence is discoverability, not compliance — the name field is the most heavily weighted thing Apple indexes, and this one spends it on "Salah", already a keyword, and "Life", which nobody searches. So `qibla`, `prayer` and `times` were bought back out of the keyword budget and `salah` removed from it; `hijri` was the casualty that made room for `compass`. Rebuilt list and reasoning in `docs/APP-STORE-COPY.md` §1 and §3. | done | **Closed.** |
| **A7** | 🔴 **Screenshots wrong size and stale.** Five at 1284×2778 (6.5"), captured 2026-08-10 — before all Prayer Intelligence work | `docs/APP-STORE-READINESS.md` §3.3. `screenshots/raw/` dated 2026-08-10; PR #3 merged 2026-10-11, so none show nearby prayer spaces, the Prayer Assistant or walking times | **you** | A 6.9-inch set (size confirmed against App Store Connect's live spec, not a third-party guide) is captured from the final build |
| **A8** | 🟡 **Drafted 4 Nov 2026 — needs a native Arabic read and a final-build check.** Description, subtitle, keywords, promotional text and What's New, in English and Arabic, in `docs/APP-STORE-COPY.md`. No first-or-only claim and no competitor trademarks in the keywords. Two flagged doubts in the Arabic are named in the document rather than hidden. The app name itself is still A6's decision. | **you** to review | A native speaker has read the Arabic, the name is chosen and the keyword list adjusted not to repeat it, and the copy is checked against the submitted build |
| **A9** | ✅ **ANSWERED 5 Nov 2026 — both questionnaires settled.** `docs/APP-STORE-QUESTIONNAIRES.md` carries every answer with the file and line it came from. Expected rating **4+**. Content rights affirmable in full (A1 closed the athan, A2 the photographs). The three open calls were decided: prayer logging is **not** a health or wellness topic; Quran scripture does **not** trigger the violence descriptors; and Rahmah stays **out** of the Kids Category, which keeps the ODbL-required OpenStreetMap link compliant without a parental gate. A9 no longer depends on A3. Two further questions are expected 16 Nov 2026 on location sharing and dating — both No — though that date comes from press coverage rather than an Apple primary source. | **you** | The answers are entered in App Store Connect |
| **A10** | ✅ **CLOSED 9 Nov 2026 — the pipeline was never broken; Apple was refusing the API.** The 5 Nov build failed at step 4 in **1m17s**, long before compiling: every App Store Connect call returned **403 — "PLA Update available … your team's Account Holder must agree to the latest Program License Agreement"**. Agreed 9 Nov 2026, which unblocks it. **Two wrong accounts of this preceded the right one, recorded so the reasoning error is visible and not repeated.** First, `707ebdd` claimed the tag "produced TestFlight build #42 end to end"; that was never checked and was then copied into a `codemagic.yaml` comment and into section D. Second, correcting it, a month-long delivery outage was inferred from seven Codemagic builds that reported success while TestFlight showed nothing newer — also wrong. The build **index** disproves it: 5 Nov was index 42, Codemagic sets the build number from that index, so **1.0 (41) is the 4 October build**, uploaded normally. The "56 days" read off TestFlight is its 90-day expiry countdown, not an age: 4 Oct + 90 days and 9 Nov + 54 days both land on 2 Jan 2027. The lesson is the cheap one — a number already in hand (the build index) settled in seconds what two rounds of inference got wrong. | Codemagic build `6aec9b8bd1384e635f159120`, step 4; build index 42 vs TestFlight 1.0 (41) | done | **Closed.** Remaining: a tag must be seen to produce a dated build in App Store Connect |

### Decisions taken 2 December 2026, before the first public release

Asked as four separate questions while preparing v1 for a public launch. Recorded here so none of
them is rediscovered as an open question.

| Question | Decision |
|---|---|
| **A3** — the Islamic content review is waived, and a public launch is the event it was deferred past | **Deferred again.** To be decided after the other blockers, not now. The row below is unchanged and still open |
| **Distribution hold** (AGENTS.md) | **Not lifted.** Stays internal until submission. `submit_to_testflight` stays `false` and `beta_groups` stays commented out |
| **Report a Problem address** | **Keep `justali987@gmail.com`.** A dedicated `support@` mailbox was offered and declined. The address is already published in the privacy policy and on the support page, so shipping it in the binary exposes nothing new; what changes at launch is who writes to it. The "replace before public" instruction in `ReportDestination.swift` was withdrawn rather than left contradicting this |
| **Pushing the v1 review fixes** | **Held local.** Six commits, including the waqf repair, stay on the machine until the owner asks for them |

### Decisions taken 14 December 2026, on device reports from the internal build

| Question | Decision |
|---|---|
| **Mushaf page** — the rendering errors reported on 2 December | **Withheld from 1.0, not removed.** `FeatureFlags.mushafPage` is `false`, which drops the "Mushaf page" toggle from the Quran display sheet. Nothing else in the Quran tab changes: reader, search, bookmarks, translation and recitation all ship. The owner's words were *"we keep it for new version"* and *"remove in a way that only the \[toggle] isn't visible without removing the code"*. The measured cause is unchanged and recorded in `docs/family-content-credits.md` — the IndoPak text needs 18 scalars DigitalKhatt has no glyph for, used 15,140 times |
| **Prayer-time alarm** (`AlarmKit`) | **Withdrawn, kept dormant.** `FeatureFlags.prayerTimeAlarm` is `false`. The owner's verdict: *"the alarm system just loops everything"*, and earlier *"it should come out as an app notification"*. Not a defect Rahmah can fix — the alarm UI is the facility and `AlarmConfiguration` carries no repetition control. Code and tests stay, because iOS 26.0 played a custom sound once and 26.1 repeats it, so the behaviour may change again |
| **How the full adhan is delivered instead** | **Chained notification segments, Fajr only.** Seven 29-second cuts of the 193.85-second Fajr recitation, fired 29 seconds apart, sharing a thread identifier so they arrive as one grouped banner. Dhuhr through Isha keep the single trimmed clip. Chosen over chaining all five because the pending-notification ceiling is 64: all five would cover a day and a half, Fajr-only covers about five days. **This reverses the AGENTS.md rule against chaining**, which was amended in the same commit rather than left contradicting the code |
| **Repository visibility** | **Public.** `niyyah-ios` was made public on 14 December 2026, which also makes GitHub Actions free. No keys, certificates or provisioning profiles were ever committed; the support address was already published. Note that `docs/athan-recording-permission.md` is still a blank unsigned template, and the adhan audio is now publicly downloadable |

### Decisions taken 16 December 2026

| Question | Decision |
|---|---|
| **Nearby prayer spaces** — the mosque and musalla finder | **Withheld from 1.0, not removed.** `FeatureFlags.nearbyPrayerSpaces` is `false`. The owner's report: *"the pray area and mosque finder mostly doesn't work"*. The Overpass/Foursquare lookup often returns nothing useful, leaving a card that does nothing — a worse first impression than not offering it. Three surfaces go dark (the Today card, the Journey row, the More toggle); the model, providers, CloudKit repository and the stored preference all stay, so the flag flips back cleanly. Shipped on `a31f32c`, tag `build-20261216-2001`, CI green (616 tests) |

**B3 is stale and should be read as closed.** It records the parent gate's Arabic strings as
missing. Checked on 2 December 2026: all fourteen are present in `ar.lproj/Localizable.strings` —
"For a grown-up", "Not now", "Delete", the `"What is %@ times %@?"` format and all ten number
words. A native read is still wanted, but that belongs to A8, not here.

## B. Needs a decision — may or may not block

| # | Item | Evidence | Owner | Closes when |
|---|---|---|---|---|
| **B1** | ✅ **DECIDED 5 Nov 2026 — does not block release.** Shipping on the evidence that exists: summer times verified to the minute against IACAD, the engine's astronomy cross-checked at the December solstice, and nine regression tests pinning winter behaviour. The reasoning is that prayer times run through the same code year-round — only the sun's position changes — so a summer match to the minute is evidence about the implementation, not merely about summer. IACAD publishes no date other than today, confirmed directly, so no winter comparison was available at any price. `docs/WINTER-PRAYER-TIME-VALIDATION.md` holds the procedure if you ever want to close it properly. | done | **Closed as accepted risk.** |
| **B2** | 🟡 **Lottie animations never visually reviewed.** Licensing is settled; content is not | `docs/family-content-credits.md`: *"Not yet visually reviewed"* — chosen by title, downloaded on a machine that cannot render them | **you** (reviewer) | Items 6.1–6.4 of `ISLAMIC-CONTENT-REVIEW.md` are done. Folds into A3 |
| **B3** | 🟡 **ASSESSED 6 Nov 2026 — no Apple requirement applies, but the gate is not translated.** The parental-gate rule is Guideline 1.3, which governs the **Kids Category**; A9 kept Rahmah out of it at 4+, so nothing in App Review obliges this gate to exist. It is voluntary product design, and as design it is sound: spelled-out words rather than numerals (`ParentGateChallenge.spelled`), factor pairs chosen so every answer has two digits, a fresh question on each wrong answer, and **both** routes in are gated — `MoreView.swift:207` and `FamilyShelfView.swift:62`, with no ungated path to `FamilySettingsView`. Nothing behind it raises the stakes: `grep` across `Niyyah/Features/Family/` finds no `Link`, no `openURL` and no StoreKit, and the settings themselves are a daily limit, an age filter and two toggles. **The defect is Arabic.** `ar.lproj/Localizable.strings` has "For a grown-up" and "Not now", but **not** the question format `"What is %@ times %@?"`, **not** the ten number words, and **not** the keypad's "Delete" accessibility label. On an Arabic device the gate therefore shows an Arabic heading above an English question, and a parent who does not read English cannot pass their own gate — which locks them out of the only place the daily limit can be set or the Family section switched off. That is a usability bug rather than a compliance one, and the fix is twelve strings. `FamilyTests.testParentGateQuestionSpellsNumbersAsWords` cannot catch it: it resolves strings in the test bundle's locale, so it only ever sees English. | `Niyyah/Features/Family/ParentGateView.swift`, `Niyyah/Resources/ar.lproj/Localizable.strings` | engineering | The twelve Arabic strings are added and read by a native speaker with A8, or Arabic is dropped from v1 |
| **B4** | ✅ **CLOSED 4 Nov 2026, re-audited in full 5 Nov 2026.** Every claim on the page that names a screen, a control or a number was checked back against source. Four were wrong: the page called the Quran *"the one part of Rahmah that needs the internet"* (nearby prayer spaces and place-name lookup need it too — and the page's own prayer-spaces section describes those network calls two screens earlier); it quoted an empty-state message, *"Nothing mapped nearby"*, that the app never shows (it says **"No mapped prayer spaces found nearby."**); it told users to tap **Aa**, when the control is a text-size glyph opening a sheet called **Reading options**; and it implied **Delete prayer history** clears reflections — see B6. Six omissions were filled, the largest being that the athan troubleshooting listed *"Play the athan"* first while the sound actually depends on three earlier settings (`isEnabled` → `enabledPrayers` → `notifyAtTime`, `NotificationScheduler.swift:30,35,38`); with reminders off the athan toggle governs nothing, so anyone following the old page would have found it already on and concluded the app was broken. Everything else verified correct, including all three prayer-space numbers (30 s fix age, five routed candidates, 10-minute arrival buffer). | done | **Closed** — deployed and verified live 5 Nov 2026, see A4 |
| **B5** | ✅ **DECIDED 5 Nov 2026 — accepted as a known v1 limitation.** MWL, ISNA, Karachi, Umm al-Qura and the rest ship unvalidated against any real timetable. They are options a user deliberately selects rather than defaults, each states its own parameters on screen, and the angles are published conventions rather than Rahmah's invention. The UAE default is the one that was validated. Revisit per region if the user base moves outside the Gulf. | done | **Closed as accepted risk.** |
| **B6** | ✅ **DECIDED 5 Nov 2026 — accepted as a documented v1 limitation.** Reflections still cannot be deleted in-app: `JournalStore.deleteAllLogs()` removes `PrayerLog` only, and no delete path exists for `ReflectionEntry`. No code change, on the grounds that nothing overclaims — `docs/rahmah-privacy.html` only ever promised deletion of *prayer history* and lists reflections under "deleted when you delete the app", and the support page now states the limitation plainly. Apple's deletion requirement applies to accounts, which Rahmah does not have, so there is no compliance exposure. The alternatives were rejected as too invasive this close to a build: widening the existing destructive button would silently change what it does for existing users, and a new action means new UI and new Arabic strings. | `Niyyah/Core/Persistence/JournalStore.swift:100-104` | **Closed as accepted limitation.** |

**One residual risk, recorded so it is not rediscovered.** The gate assessment assumes Rahmah stays outside the Kids Category. If a reviewer judged the app child-directed and required that category, Guideline 1.3 would then demand a parental gate in front of the OpenStreetMap attribution link (`OpenStreetMapAttribution.swift:14`) — and ODbL requires that attribution be reasonably visible, so the two would pull against each other. The defence is that Family is one section of a prayer app rather than its purpose, which means the store description and screenshots should not lead with children.

## C. Closed on this branch

| # | Item | What was done | Evidence |
|---|---|---|---|
| **C1** | ✅ **Athan toggles were ungated.** `AthanPlayer.hasBundledAudio` was written for the missing-file case and never called, so More showed "Play the athan" and its Focus sub-toggle unconditionally — and the section footer promised an athan the build might not have | New `AthanAudio` as one source of truth for both assets; `MoreView` hides both toggles and drops the athan sentence when neither is bundled; `AthanPlayer` and `NotificationScheduler` now read from it instead of duplicating extension lists | `Niyyah/Core/Audio/AthanAudio.swift`, `NiyyahTests/AthanAudioAvailabilityTests.swift` (11 tests, bundle-independent) |
| **C2** | ✅ **No seasonal regression guard existed** for prayer times | Nine winter tests: December ordering, solstice daylight minimum, winter-vs-summer daylight, day-to-day smoothness, no-DST, plausibility bands, Isha-stays-an-angle, determinism | `NiyyahTests/WinterPrayerTimeValidationTests.swift` |
| **C3** | ✅ **No way to get Rahmah's own winter numbers** without a Mac | A worksheet generator prints the full December 2026 Dubai table to the CI log, so the comparison uses the live engine's output at the commit being checked rather than a hand-typed table | `testPrintDecemberWorksheetForHumanComparison` |
| **C4** | ✅ **Location-data flows were never enumerated** against Apple's definition of "collect" | Every network egress point and Core Location use audited to file and line; Apple's requirement separated from the unresolved legal judgement | `docs/PRIVACY-DISCLOSURE-ASSESSMENT.md` |
| **C5** | ✅ **Photograph provenance gap was unknown** | Found while tracing the audio register; now tracked as A2 | `docs/ATHAN-AUDIO-AUDIT.md` §6 |
| **C6** | ✅ **Stale live privacy policy was unknown** | Found by fetching the live page and diffing against the repo copy; now tracked as A4 | `docs/APP-STORE-READINESS.md` §3.1 |

---

## D. Explicitly not blockers

Recorded so they do not get re-litigated.

| Item | Why not |
|---|---|
| In-app privacy policy link | Apple requires one only for apps with accounts or subscriptions. Rahmah has neither; the in-app Privacy screen covers the substance |
| App preview video | Optional |
| `DEVELOPMENT_TEAM` empty in `project.yml` | Correct — Codemagic's `fetch-signing-files --create` resolves it at build time. Proven by successful TestFlight uploads |
| `screenshots/` gitignored | Deliberate; they are not build inputs. Worth a backup, not a fix |
| Export compliance | `ITSAppUsesNonExemptEncryption: false` avoids the questionnaire |
| iPad screenshots | `TARGETED_DEVICE_FAMILY: 1` — iPhone only |
| Dormant CloudKit / Foursquare code | Performs zero runtime operations. Out of scope by standing instruction |
| Prayer Intelligence feature work | Frozen for v1 by standing instruction. Belongs to v1.1 |
| Codemagic workflow title and its stale webhook comment | ✅ **Both fixed 6 Nov 2026**, folded into the parent-gate commit exactly as planned, so they cost no build of their own. The label now reads "Rahmah iOS · TestFlight" and the comment records what is actually true: an active webhook delivering `create` and `push` at 202, and tag `build-20261105-1906` starting a Codemagic build with nobody touching the web UI. The comment deliberately stops there: that build **failed**, and the claim in 707ebdd that it produced TestFlight build #42 turned out to be false — see the new row in section A. The workflow **key** `ios-testflight`, the `events:` list and the `tag_patterns:` block were left untouched — Codemagic identifies the workflow by its key, and build triggers are off limits by standing instruction. |

---

## E. Critical path

The shortest route to submission, respecting the gate order:

Rewritten 10 Nov 2026. Everything upstream of the final build is now closed or waived, so the
diagram below is what is actually left rather than the original ten-item gate order.

```
A7 screenshots ──┐   (needs a build on a 6.9" device, in hand)
A8 Arabic read ──┼──→ ✅ merged to main ──→ ✅ build-20261110-1836 ──→ ⛔ submit
Arabic keywords ─┘   (App Store Connect field still empty)        (held: internal only)
```

**The last step is held, deliberately.** On 10 Nov 2026 the owner put distribution on internal
only. Everything up to and including the build still proceeds — a build uploaded to App Store
Connect reaches internal testers and no one else — but no Beta App Review submission is filed, no
external tester group is used, and nothing is submitted. The remaining three items are worth
finishing anyway: they are what the hold is waiting on, not work the hold makes pointless.

**What is left is no longer a question of judgement — it is three pieces of work and a build.** A7
needs a phone and twenty minutes. A8 needs one person who reads Arabic natively, covering both the
store copy and the 302 in-app strings, which were machine-drafted. The Arabic keyword field in App
Store Connect is still empty and cannot reuse the English list, so it is its own small task.

The earlier note here said A3 was the only remaining item that could not be done in a console. That
is still true of it — it was waived rather than done (see section A), and waiving it is what moved
the critical path, not any work on the content.
