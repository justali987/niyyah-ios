# Rahmah — App Store Connect Readiness Audit

**Audited at:** `05dddfe` (main, PR #3 merged)
**Scope:** everything App Store Connect will ask for, checked against the repository and the live web
pages. Items marked **[you]** need an action in a web console Rahmah's engineering cannot reach.

---

## 1. Summary

| Area | State |
|---|---|
| Build, signing, upload pipeline | ✅ **Proven working** — real builds have reached TestFlight |
| Info.plist declarations and permissions | ✅ Complete and verified |
| App icon, privacy manifests | ✅ Present |
| Support URL | ✅ Live |
| Privacy policy URL | 🔴 **Live page is two versions stale** |
| App Store listing name | 🔴 **Does not match the app's name** |
| Screenshots | 🔴 Wrong size for the current requirement, and they predate the app's headline feature |
| Marketing copy (description, subtitle, keywords) | 🔴 **Does not exist anywhere** |
| App Privacy label, age rating, content-rights answers | 🔴 Unanswered — some depend on human decisions |

**Nothing in the build blocks submission. Everything blocking is metadata, copy, or a decision.**

---

## 2. Verified ready — no action needed

### Build configuration (`project.yml`)

| Key | Value | Why it matters |
|---|---|---|
| `MARKETING_VERSION` | `1.0` | Correct for a first release |
| `CURRENT_PROJECT_VERSION` | `1` | Must increase per upload; Codemagic handles it |
| `TARGETED_DEVICE_FAMILY` | `1` | iPhone only — **so no iPad screenshots are required** |
| `CFBundleDisplayName` | `Rahmah` (all three targets) | The name under the icon |
| `CFBundleLocalizations` | `[en, ar]` | Declares both languages |
| `ITSAppUsesNonExemptEncryption` | `false` | **Avoids the export-compliance questionnaire entirely** |
| `NSSupportsLiveActivities` | `true` | Required for the Live Activity |
| `NSLocationWhenInUseUsageDescription` | Full disclosure naming Overpass, Apple Maps and geocoding | Verified **identical** to `NearbySearchDisclosure.permissionPrompt`, pinned by a test (`PrayerIntelligenceFoundationTests.swift:928`) |
| `NSMotionUsageDescription` | Present | Needed for the Qibla compass |
| `CODE_SIGN_STYLE` | `Automatic`, `DEVELOPMENT_TEAM` empty | Resolved at build time by Codemagic's `fetch-signing-files --create`. Empty is correct here, not a gap — proven by successful TestFlight uploads |

### Assets and manifests

- ✅ `Niyyah/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png` — 1024 icon present
- ✅ `Niyyah/PrivacyInfo.xcprivacy` and `NiyyahWidgets/PrivacyInfo.xcprivacy` — both present. App manifest declares `NSPrivacyAccessedAPICategoryUserDefaults` (reasons `1C8F.1`, `CA92.1`) and `NSPrivacyTracking` false
- ✅ App Group `group.app.niyyah.shared` declared, registered in the portal, assigned to both IDs

### Pipeline (already exercised, not theoretical)

- ✅ Both App IDs and the App Group registered in the Developer Portal (2026-07-24)
- ✅ App record created in App Store Connect
- ✅ Codemagic connected, reusing the existing `RelayASCKey` App Store Connect API key
- ✅ Two real upload bugs already found and fixed through actual CI failures — `fetch-signing-files`
  accepting one bundle id per call, and error 90474 (iPad multitasking orientations, caused by the
  widget extension being iPad-eligible regardless of `TARGETED_DEVICE_FAMILY`)
- ✅ Signed builds have uploaded to TestFlight successfully and run on a real device
- ✅ The Apple agreement that blocked an earlier upload (`403: A required agreement is missing`) has
  been accepted

### Support URL — live and correct

`https://abualigroup.ae/rahmah/` — verified live. Covers prayer times, athan and reminders, Qibla,
Quran, the Family section and data deletion, with a contact address.

---

## 3. Blockers

### 3.1 🔴 The live privacy policy is two versions behind the repository **[you]**

This is the most consequential finding in this audit, because the stale page is what App Review
reads.

| | Live at `abualigroup.ae/rahmah/rahmah-privacy.html` | Repository `docs/rahmah-privacy.html` |
|---|---|---|
| Last updated | **11 August 2026** | **7 October 2026** |
| Mentions Apple Maps / MapKit walking routes | **No — absent entirely** | Yes, named explicitly as "Apple Maps (MapKit)" |
| Overpass wording | "Your **approximate** coordinates" | The phone's current coordinates |

The repository copy is correct and complete — the hardening work in PR #3 updated it, and a test
(`testThePublishedPolicyStatesWhatItDoesRatherThanWhatItDoesNot`) requires it to name Overpass, Apple
Maps, geocoding and `alquran.cloud`. **It was never redeployed.**

So the published policy omits a location flow the app genuinely performs, and describes another one
more softly than the app actually behaves. "Approximate" implies deliberate coarsening; Rahmah sends
the device's actual fix.

**Resolution:** deploy `docs/rahmah-privacy.html` (and `docs/rahmah-support.html`, for consistency) to
`abualigroup.ae/rahmah/`. No code change needed — the correct file already exists.

**Then verify** the deployed page shows "Last updated: 7 October 2026" and contains "Apple Maps".

### 3.2 🔴 The App Store listing name does not match the app **[you]**

The App Store Connect record was created on 2026-07-24 as **"Niyyah : Prayer Times & Qibla"**,
because plain "Niyyah" was already taken. The app has since been renamed — `CFBundleDisplayName` is
**Rahmah** across all three targets.

So the Store would list an app called "Niyyah : Prayer Times & Qibla" that installs with "Rahmah"
under its icon. That is a metadata inconsistency App Review can reject on, and it is confusing
regardless of whether they do.

**Resolution:** rename the App Store Connect record to something led by "Rahmah". The name must be
unique on the Store, so a qualifier is likely still needed — e.g. *Rahmah: Prayer Times & Qibla*.

**This is a naming decision, which the standing scope freeze put off-limits for engineering.** It is
listed here because the mismatch is a submission blocker, not to reopen the naming question.

### 3.3 🔴 Screenshots: wrong size, and stale **[you]**

Five screenshots exist at `screenshots/appstore/` (`01-today` … `05-more`), all **1284 × 2778** —
the 6.5-inch iPhone size. They are gitignored by design (`\.gitignore:34`, "not build inputs"), so
they exist only on your machine.

**Two separate problems:**

**a) Size.** App Store Connect's primary iPhone slot is now the **6.9-inch** display, which accepts
1320 × 2868, 1290 × 2796, or 1260 × 2736. 6.5-inch (1284 × 2778) is a fallback that applies only if
the 6.9-inch set is skipped, and third-party guides disagree on whether 6.5-inch alone is still
accepted. **Verify against the live specification in App Store Connect before regenerating** — this
requirement has changed more than once and no third-party source should be trusted for it.

**b) Content.** `screenshots/raw/` is dated 2026-08-10, so the App Store set predates all of the
Prayer Intelligence work merged in PR #3 (2026-10-11). They therefore show **none** of: nearby
prayer spaces on Today, the Prayer Assistant, walking times, or the prayer-opportunity wording. The
app's headline new capability is absent from its own listing, and some of the captured UI has since
changed.

**Resolution:** retake on a 6.9-inch device (or the matching simulator) after the final build. Also
unresolved from `PRODUCTION-CHECKLIST.md:52`: whether to ship light **and** dark, and **en** and
**ar** sets. Arabic screenshots are optional but expected for an Arabic-localised listing in this
market.

### 3.4 🔴 No marketing copy exists **[you]**

Searched the whole repository: there is **no** app description, subtitle, keyword list, promotional
text or "what's new" text anywhere. App Store Connect requires:

| Field | Limit | State |
|---|---|---|
| App name | 30 chars | Exists but wrong (§3.2) |
| Subtitle | 30 chars | **Missing** |
| Description | 4000 chars | **Missing** |
| Keywords | 100 chars | **Missing** |
| Promotional text | 170 chars | Missing (optional, editable without review) |
| Support URL | — | ✅ Live |
| Privacy policy URL | — | Live but stale (§3.1) |
| Marketing URL | — | Optional |

Both locales (en, ar) need their own copy, since the app declares both.

**Engineering can draft this on request** — it is writing, not a decision, and the app's own
feature set and in-app wording are the source material. It was not drafted here because it was not
in the assignment's scope. One caution for whoever writes it: `PRODUCTION-CHECKLIST.md:91` records
that neither "prayer times" nor "prayer-space finder" is a unique wedge — Muslim Pro, Athan Pro and
IslamicFinder already claim both — so the copy should not make a first-or-only claim.

### 3.5 🔴 App Privacy label — unanswered, and partly a decision **[you]**

Covered in full in `docs/PRIVACY-DISCLOSURE-ASSESSMENT.md`. In short:

**Settled by the repository — answer these with confidence:**

| Question | Answer |
|---|---|
| Used for tracking? | **No** — no ad or tracking SDK exists |
| Linked to the user's identity? | **No** — no account, no identifier |
| Any data type other than location? | **None** — no such flow exists |

**The one open question:** whether to declare **Precise Location** as collected. It turns on what the
volunteer-run Overpass service retains, which Rahmah cannot observe. The assessment recommends
declaring it (not linked to identity, not used for tracking, used for App Functionality) as the
answer that cannot be wrong in the direction that causes trouble.

⚠️ **`PrivacyInfo.xcprivacy` currently ships `NSPrivacyCollectedDataTypes` empty**, with a comment
marking it `PENDING HUMAN DETERMINATION`. A test
(`testWhileTheAppStoreDeclarationIsUndecidedEveryArtefactSaysSo`) enforces that the empty list may
only ship while the manifest, `PRODUCTION-CHECKLIST.md` and its release summary all say the question
is open. **If you decide to declare Precise Location, the manifest must be updated to match the
App Store answer** — a mismatch between the manifest and the label is itself a review problem.

### 3.6 🔴 Age rating — unanswered **[you]**

Not recorded anywhere. Rahmah's Family section targets children, which makes this more than a
formality: answering it brings the **Kids Category** rules into view, and those carry extra
obligations (no third-party analytics, no behavioural advertising, parental gate for external links).

Rahmah has no analytics and no advertising, so it is well placed. But note: the Family section does
have a gate (`showFamilyGate` in `MoreView`), and whether it satisfies Apple's parental-gate
requirement has not been assessed. **Only answer the questionnaire from the app's actual content.**

### 3.7 🔴 Content rights declaration — depends on unresolved provenance **[you]**

App Store Connect asks whether the app contains, displays or accesses third-party content, and
whether you have the rights to use it. Rahmah's answer is **yes, it contains third-party content**:

| Content | Rights state |
|---|---|
| Quran text, translation, recitation (`alquran.cloud`, `quran.com`) | ✅ Credited in-app with terms |
| Adhkar — *Ḥiṣn al-Muslim* via an MIT-licensed dataset | ✅ Credited, licence recorded |
| OpenStreetMap data | ✅ ODbL, attributed in-app; nothing stored, so no share-alike |
| Lottie animations (9) | ✅ Lottie Simple License, recorded in `family-content-credits.md` |
| **Athan audio (2 files)** | 🔴 **Provenance unrecorded** — see `docs/ATHAN-AUDIO-AUDIT.md` |
| **Photographs (10 files)** | 🔴 **Provenance unrecorded** — same audit, §6 |

**You cannot truthfully affirm rights to the athan audio or the photographs today.** Both are
tracked as blockers in `docs/RELEASE-BLOCKERS.md`. Removing them resolves the declaration
immediately; the athan's removal is already verified code-safe on this branch.

---

## 4. Not blockers, but worth knowing

- **No in-app link to the privacy policy.** Apple requires an in-app link only for apps with
  accounts or subscriptions; Rahmah has neither, so the App Store Connect metadata URL suffices. The
  in-app Privacy screen covers the substance. Adding a link is a small, optional improvement.
- **App preview video** — optional, not planned, and not needed.
- **`screenshots/` is gitignored.** Correct (they are not build inputs), but it means the App Store
  set lives only on your machine. Worth a backup before the submission.
- **The support page describes athan settings.** If the athan is removed (`ATHAN-AUDIO-AUDIT.md`
  Option B), that section becomes wrong and the page needs a matching edit before redeploying.

---

## 5. Submission order

Metadata depends on the final build, so do these in sequence:

1. Resolve the athan and photograph provenance (decision + any deletions)
2. Resolve the App Privacy label question, and update `PrivacyInfo.xcprivacy` to match
3. Complete the Islamic content review (`docs/ISLAMIC-CONTENT-REVIEW.md`) and remove anything it rejects
4. Decide whether winter prayer-time verification blocks release (`docs/WINTER-PRAYER-TIME-VALIDATION.md`)
5. Merge to `main`, cut the final `build-*` tag, confirm the TestFlight build
6. **Then**, against that exact build: rename the App Store Connect record, retake screenshots at
   6.9-inch, write the description and keywords for both locales
7. Redeploy the privacy policy and support page; verify the live dates
8. Answer the age rating and content rights questionnaires
9. Submit
