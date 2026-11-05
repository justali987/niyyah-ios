# Niyyah — Production Readiness Checklist

What's ready in this v1 foundation, and what must be validated by a human (or completed for release) before Niyyah ships. Ordered roughly by importance.

Legend: ✅ ready · 🟡 needs completion/wiring · 🔴 needs external validation before release

---

## 1. Prayer-time accuracy — 🟡 **default calibrated against a full month of real data + IACAD's own page; winter still open (confirmed unreachable, not just blocked)**

- ✅ Reference-grade astronomical engine (PrayTimes-equivalent), abstracted behind a protocol.
- ✅ Property-based tests: ordering, madhhab/method effects, offsets, determinism, DST, high-latitude finiteness.
- ✅ **Two-date empirical verification** (2026-07-20 summer; 2026-03-01, Ramadan day 12), after research first suggested a different preset ("Gulf Region," Fajr 19.5°/Isha 90 min after Maghrib) was Awqaf's method. Directly checked both candidates against real published Dubai timings from two independently-converging third-party sources per date (Khaleej Times + GoDubai for summer; Sajda + Gulf News's Ramadan calendars, tied to the UAE's official moon-sighting announcement). Result: the **`.dubai` preset (18.2°/18.2° + adjustments)** matched much better than "Gulf Region," which was ruled out as the default.
- ✅ **Definitive calibration: a full month (31 days) of real Dubai timings from Athan Pro (Quanticapps)** — an app the user's family uses and trusts, screenshotted directly from its July 2026 monthly calendar. This superseded the 2-date fit: computed `.dubai`'s raw output for all 31 days, found tight, consistent residuals (range under 1.2 min per prayer for the whole month), and derived the best-fit integer adjustment per prayer. **Result: `.dubai` is now Sunrise −3 / Dhuhr +3 / Asr +1 (was +2) / Maghrib +3 / Isha −1 (was 0)** — max |error| under 1.1 min for every prayer across the whole month. Verified against the independent March 1 Ramadan date (not in the July calibration set): equal or strictly better fit there too, confirming this isn't overfit to July. See `CalculationMethod.dubai`'s parameters()-case comment and the pinned regression test `testDubaiMethodFitsRealAthanProCalendarAcrossJuly2026` (encodes all 31 real days, asserts within a 2-minute tolerance).
- ✅ **Primary-source confirmation, 2026-07-21**: `iacad.gov.ae` blocks the `WebFetch` tool via a Cloudflare bot challenge, but a real browser session (`mcp__Claude_Browser__*`) gets through cleanly. Read **IACAD's own prayer-times page directly** — Fajr 4:14 AM, Sunrise 5:37 AM, Dhuhr 12:28 PM, Asr 3:51 PM, Maghrib 7:13 PM, Isha 8:36 PM — identical, digit for digit, to Athan Pro's calendar entry for the same date. With the Athan Pro-refined adjustments, `.dubai` now computes within **1 minute** of every value, **three** exact matches (Dhuhr, Maghrib, Isha) — up from two before the refinement. **This is the strongest evidence in the project: not a third party's claim to mirror Awqaf, but IACAD's own number, and it improved when tightened against a larger real dataset.** See `testDubaiMethodMatchesIACADPrimarySource` and README §"Prayer time assumptions" for the full tables and all five research rounds.
- ✅ **Winter (2026-12-21, solstice) fully investigated, including with the working browser access** — result: IACAD's prayer-times page is a same-day-only widget with no date picker and no URL parameter or API for other dates (confirmed directly, not assumed); their full site map and open-data catalog were also checked (Fatwa archive, mosque list, eclipses, Hijri month starts — no prayer-time calendar or dataset exists there either). **There is no self-service way to look up a non-today date on any IACAD/Awqaf property, for anyone, automated or human** — this is a genuine absence of the feature, not a bot-blocking problem. Fell back to cross-validating the astronomy against the public Aladhan API (identical custom 18.2°/18.2° angles): exact match on all six prayers, confirming no seasonal/implementation bug at the year's most extreme sun declination. **This is weaker, different evidence than the real-data checks above — it confirms the engine's math, not that it matches Awqaf's actual winter table.**
- 🔴 **If winter accuracy must be pinned down before release, the same technique used for July would work**: get a screenshot of a trusted app's (Athan Pro, Dulook DXB) monthly calendar for a December date, and compare the same way. No automated avenue exists for pulling that data directly — a human needs to supply it, exactly as happened for July.
- 🔴 `.gulfRegion` (19.5°/90 min) is kept as a non-default option — it may still be the better match for other Gulf states (Kuwait, Qatar, Bahrain), which were not empirically checked here. Other methods (MWL, ISNA, Karachi, etc.) remain bare angle-based presets with no method-level adjustments and no empirical check — validate those per region if you ship them as defaults elsewhere.
- 🔴 Pay special attention to:
  - Umm al-Qura Ramadan Isha (120 min vs 90 min) — currently 90 min year-round. (Still out of scope — every pass so far was specifically about the UAE default.)
  - Any per-method Dhuhr rounding conventions.
  - Moonsighting Committee seasonal *shafaq* adjustments (approximated by a fixed angle here).
- 🟡 Consider validating high-latitude output with a scholar/community for the chosen default rule.

## 2. Islamic content review — 🔴 **must validate**

- ✅ Reflection prompts and Ramadan cards are original, gentle, and avoid interpretive claims.
- ✅ Fasting-intention wording is presented as an optional aid ("the intention is of the heart").
- 🔴 Have a **qualified reviewer** confirm all Arabic text, the fasting-intention wording, Hijri month names/transliterations, and the tone of every religious string before release.
- 🔴 Confirm Qibla coordinates and bearing/distance presentation are acceptable to your audience.

## 3. Hijri / Ramadan dates — 🟡

- ✅ Umm al-Qura calculated dates, always labelled `AH` / "calculated", with a moon-sighting caveat.
- 🟡 Optionally allow the user to nudge the Hijri date ±1 day to match a local announcement.

## 4. Localization — 🟡

- ✅ English + Arabic, in-app language switch, RTL-safe layout.
- 🟡 Arabic covers high-frequency strings; **complete coverage** for interpolated/long-form strings (onboarding body copy, About, Privacy, insight sentences) with a native reviewer.
- 🟡 Add `InfoPlist.strings` if you want a localized display name / permission strings.

## 5. Signing, capabilities & distribution — 🟡

- ✅ 1024 App Icon (original eight-point-star mark) in the asset catalog.
- ✅ App Group declared in entitlements (`group.app.niyyah.shared`) for app ↔ widget.
- ✅ **Cloud-Mac release pipeline written and run successfully.** One-time account setup done (2026-07-24): both App IDs + `group.app.niyyah.shared` registered and assigned in the Developer Portal, app record created in App Store Connect as **"Niyyah : Prayer Times & Qibla"** (plain "Niyyah" was already taken), repo connected to Codemagic reusing Relay's existing `RelayASCKey` integration. Two real bugs found and fixed via actual CI failures, not guessed in advance:
  - `fetch-signing-files` only accepts one bundle id per call, not both at once (`codemagic.yaml`).
  - App Store Connect rejected the upload with error 90474 ("must support all orientations for iPad multitasking") even though Niyyah is iPhone-only — caused by the widget extension being iPad-Home-Screen-eligible regardless of `TARGETED_DEVICE_FAMILY`. Fixed with an iPad-only `UISupportedInterfaceOrientations~ipad` key (all 4 orientations) that doesn't touch the iPhone runtime's portrait lock.
  - **First signed build uploaded to TestFlight successfully.** This is the first time Niyyah has run as a real compiled app anywhere, on any hardware.
- ✅ **Privacy Manifest** (`PrivacyInfo.xcprivacy`) — present, with the `UserDefaults` "required reason" declarations (1C8F.1, CA92.1). As of 5 November 2026 it also declares **Precise Location**, not linked to identity and never used for tracking, purpose App Functionality (§10b). The widget's own manifest declares nothing, correctly: everything it renders is computed on-device from the shared App Group context, so it has no lookups of its own to declare.
- 🟡 App Store metadata: screenshots (light/dark, en/ar), description, keywords, age rating. The privacy "nutrition label" must now be answered to **match the manifest** — Precise Location, App Functionality, not linked, not used for tracking (§10b). Answering "No Data Collected" would contradict the shipped manifest.

## 6. Notifications — 🟡

- ✅ Pure planner (tested) + scheduler, 7-day horizon, 64-limit aware, per-prayer + pre-reminder.
- 🟡 Notifications are scheduled on foreground/settings-change. Consider a **BGAppRefresh** task to keep the 7-day window topped up if the app isn't opened for a while.
- 🟡 Localize notification bodies at delivery time (currently localized at scheduling time).

## 7. Widgets & App Intents — 🟡

- ✅ Next-prayer (live `.timer`), timetable, Qibla shortcut; Show-next-prayer / Focus / Log intents.
- 🟡 **A signed build now exists on TestFlight (first one, 2026-07-24) — this is checkable for real now.** Install it and confirm the App Group actually shares context between the app and widget (simulator/CI could only ever use per-process suites, never the real shared container). Same for the Live Activity.
- 🟡 Consider a `LogPrayerIntent` that writes directly to a shared SwiftData store (currently opens the app via a pending command) if silent logging is desired.

## 8. Accessibility & polish — 🟡

- ✅ Dynamic Type (relative fonts), VoiceOver labels on hero/compass/timeline, Reduce Motion honoured, dark mode, high-contrast palette.
- 🟡 Full VoiceOver pass on device; verify focus order in RTL; test largest accessibility text sizes on small devices.
- 🟡 Localize the few remaining `Text` interpolations for VoiceOver in Arabic.

## 9. Edge cases to exercise on device — 🟡

- 🟡 Polar day/night (sunrise/sunset undefined) — engine degrades but confirm UI copes.
- 🟡 Crossing DST and international date line while travelling.
- 🟡 First launch with location denied → manual city → later granted.
- 🟡 Compass calibration flow and interference messaging in a real magnetic environment.

## 10. Monetization — ✅ **decided: free at launch, no ads, no subscription**

- ✅ No ads, no in-app purchases, no subscriptions exist in the codebase today — nothing to remove.
- ✅ Zakat calculator is a deliberate zero-margin trust instrument, not a revenue feature (matches
  the same reasoning documented for the calculator itself).
- 🟡 A B2B2C model (mall/property operators, employers, Islamic banks paying for placement/
  sponsorship — not consumer ads) was scoped from business-development notes but explicitly deferred:
  paying sponsors want evidence of real usage first, which a pre-launch app doesn't have yet. Revisit
  after there's a real user base to make that pitch credible, not before. Outreach relationship-
  building (mosque networks, one mall contact, one bank contact) can start in parallel at any time —
  it costs nothing and takes months regardless of app maturity.
- 🟡 Competitive note worth remembering when this is revisited: neither "ad-free/no data selling"
  nor "prayer-space finder" is a unique wedge — a teardown of Muslim Pro, Athan Pro, and IslamicFinder's
  Athan app found competitors already claim or ship both. Execution quality and content-sourcing rigor
  (every hadith/dhikr cited, authenticity grading disclosed) are the more defensible differentiators.

## 10b. Deferred, known, and deliberately not fixed for v1

**JRN-LOC-01 — Journey's nearby search uses the configured prayer location, not the device's.**

The Journey tab's prayer-space finder (`MusallaFinderView`) takes its search origin from the location
prayer times are calculated for, which may be a city chosen by hand or a travel location. Prayer
Assistant does not have this problem: it was built around a transient physical-device coordinate
(`TransientCoordinateRequest`) specifically to avoid it, and will not fall back to the configured
place under any circumstance.

Deferred rather than fixed because the fix belongs with Journey, and changing it during unrelated
consolidation is how a working screen breaks quietly. The user-visible consequence is bounded: someone
who has set a city by hand and is standing somewhere else sees that city's mosques under Journey.
Prayer Assistant and Today are unaffected.

**Post-launch.** Revisit by pointing Journey at `LocationService.currentCoordinate()`, the same
transient path Prayer Assistant already uses.

**Prayer Space Network — Foursquare seed and CloudKit store.**

The Milestone 6A architecture ships dormant and is intended to stay that way for v1: the schema,
repository, provider and seed normaliser all exist and are tested, and nothing constructs any of them.
There is no iCloud entitlement, no CloudKit container, no production seed and no Foursquare runtime
dependency. Activating it is a post-launch project requiring Apple-portal setup and current Foursquare
dataset access, both of which are outside this release.

**DECIDED 5 November 2026 — Precise Location is declared.** (Was a release blocker.)

Nearby search sends the phone's coordinates to the OpenStreetMap Overpass service and, for walking
routes, to Apple Maps; showing a city name sends coordinates (or a typed city name) to Apple's
geocoder. The in-app and published privacy text says so.

Apple defines "collect" as transmitting data off the device where it stays accessible longer than is
needed to service the request in real time. Two of those three endpoints are Apple's own; the third,
Overpass, is volunteer-run infrastructure whose log retention is not a term Rahmah agreed and cannot
observe — so whether that flow is collection turns on a fact about someone else's server that
nobody here can establish.

**Declaring is correct under either answer, which is why it was chosen.** Over-declaring is not a
violation; an inaccurate label is grounds for rejection and, after release, removal. The declaration
still says the part users read: not linked to identity, never used for tracking, App Functionality
only. Full reasoning in `docs/PRIVACY-LABEL-DECISION.md`.

`Niyyah/PrivacyInfo.xcprivacy` now carries that declaration. `NiyyahWidgets/PrivacyInfo.xcprivacy`
is unchanged and still declares nothing, correctly — the extension makes no network requests.
`testTheAppStorePrivacyDeclarationAndTheDocumentsAgree` parses both manifests and fails if the
declaration is emptied, widened to linked or tracking, or left disagreeing with this checklist.

**Still to do:** the App Store Connect privacy answers must be set to match, and
`docs/rahmah-privacy.html` redeployed (blocker A4) — the live copy is two versions stale.

Separately, and independent of Prayer Intelligence: once location is authorised for prayer times,
every launch and foreground takes a fix and adopts it as Home, which replaces a manually chosen city
(travel is respected). Prayer Assistant no longer triggers or enables that flow, but the flow itself
is unchanged and needs a product decision about whether a chosen city should survive it.

## 11. Nice-to-have, deliberately out of MVP scope

- iCloud sync of logs/reflections (currently local-only by design; would need a privacy decision).
- iPad layouts (project is iPhone-only for launch; layouts are adaptive, so it's a small step).
- Apple Watch companion.
- Guided post-prayer dhikr counter tied to logging a prayer (the standalone Tasbih counter shipped
  instead); a compassionate missed-prayer/qada tracker.

---

### Summary

**Ship-ready as an engineering foundation:** architecture, design system, Today/Qibla/Journey/More,
onboarding, widgets, intents, tests, CI, plus a companion layer (Quran reader, Zakat calculator, Tasbih
counter, 99 Names/foundations primer, nearby mosque/musalla finder) and a sourced hadith/adhkar library.
**Blocking for public release:** the App Store privacy answers and the published policy must be
brought into line with the manifest's Precise Location declaration (§10b, decided 5 November 2026),
independent verification of prayer-time accuracy (§1), a qualified
Islamic-content review (§2) — now covering the expanded content too — proper licensing for the bundled
athan audio clips (still using unlicensed test clips), and signing/store setup (§5).
