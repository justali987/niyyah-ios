# Niyyah — Production Readiness Checklist

What's ready in this v1 foundation, and what must be validated by a human (or completed for release) before Niyyah ships. Ordered roughly by importance.

Legend: ✅ ready · 🟡 needs completion/wiring · 🔴 needs external validation before release

---

## 1. Prayer-time accuracy — 🟡 **default empirically spot-checked against real Dubai timings; extend to more dates before release**

- ✅ Reference-grade astronomical engine (PrayTimes-equivalent), abstracted behind a protocol.
- ✅ Property-based tests: ordering, madhhab/method effects, offsets, determinism, DST, high-latitude finiteness.
- ✅ **Empirical verification performed 2026-07-20**, after two rounds of research on "what method Awqaf uses": secondary sources first pointed to a preset called "Gulf Region" (Fajr 19.5°, Isha 90 min after Maghrib), so the app briefly defaulted to that. It was then directly checked against real published Dubai timings from two independent sources (Khaleej Times; GoDubai, which explicitly claims to match Awqaf's official schedule). Result: the **original "Dubai" preset (18.2°/18.2° + Sunrise −3/Dhuhr+3/Asr+3/Maghrib+3)** matched exactly on Fajr, Dhuhr, Maghrib and Isha, and within 3 minutes on Asr and Sunrise — while "Gulf Region" was consistently several minutes off (Fajr 7 min early, Isha 3 min late). **`.dubai` was restored as the default** on the strength of this direct comparison, which outweighs the secondary-source description. See `CalculationMethod.dubai`'s parameters()-case comment, `testDubaiMethodMatchesPublishedTimingsOnVerificationDate`, and README §"Prayer time assumptions" (includes the full comparison table and both research rounds).
- 🔴 **Still a single-date check, and still no primary-source read.** Both `iacad.gov.ae` and `awqaf.gov.ae` blocked automated fetching (HTTP 403) throughout — the verification rests on two converging secondary sources (one of which explicitly self-identifies as Awqaf-sourced), not a document read on Awqaf's own site. Before release: check at least one winter date and one Ramadan date the same way (angle-based deltas can vary by season), ideally by a human directly comparing against IACAD's live app/site.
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
- 🟡 Set a real `DEVELOPMENT_TEAM` and bundle IDs (`app.niyyah.*` are placeholders), register the App Group and App IDs in the developer portal, and enable the App Group capability on both the app and widget App IDs.
- 🟡 Add a **Privacy Manifest** (`PrivacyInfo.xcprivacy`) — Niyyah collects no data, but the manifest and any "required reason" API declarations (e.g. `UserDefaults`) should be present for App Review.
- 🟡 Provide a cloud-Mac release path (the developer has no local Xcode). The Relay project uses Codemagic → TestFlight with an App Store Connect API key; mirror that here.
- 🟡 App Store metadata: screenshots (light/dark, en/ar), description, keywords, privacy "nutrition label" (No Data Collected), age rating.

## 6. Notifications — 🟡

- ✅ Pure planner (tested) + scheduler, 7-day horizon, 64-limit aware, per-prayer + pre-reminder.
- 🟡 Notifications are scheduled on foreground/settings-change. Consider a **BGAppRefresh** task to keep the 7-day window topped up if the app isn't opened for a while.
- 🟡 Localize notification bodies at delivery time (currently localized at scheduling time).

## 7. Widgets & App Intents — 🟡

- ✅ Next-prayer (live `.timer`), timetable, Qibla shortcut; Show-next-prayer / Focus / Log intents.
- 🟡 Verify on a **signed device build** that the App Group actually shares the context (simulator uses per-process suites).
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

## 10. Nice-to-have, deliberately out of MVP scope

- Quran / adhkar module (kept out to avoid a bloated "everything Islamic" app).
- iCloud sync of logs/reflections (currently local-only by design; would need a privacy decision).
- iPad layouts (project is iPhone-only for launch; layouts are adaptive, so it's a small step).
- Apple Watch companion.

---

### Summary

**Ship-ready as an engineering foundation:** architecture, design system, Today/Qibla/Journey/More, onboarding, widgets, intents, tests, and CI. **Blocking for public release:** independent verification of prayer-time accuracy (§1) and a qualified Islamic-content review (§2), plus signing/store setup (§5).
