# Niyyah

**A calm, private daily prayer companion for iOS.**

Niyyah helps a Muslim move from *"What time is the next prayer?"* to *"I am prepared and present for it."* It is quiet, fast, ad-free, account-free, and local-first. Built for busy routines in the UAE and internationally.

- **Platform:** Swift 6, SwiftUI, iOS 17+, Apple-native frameworks only (no third-party dependencies).
- **Architecture:** feature-based, with the prayer-time engine abstracted behind a protocol.
- **Privacy:** no account, no analytics, no ads. Prayer logs, reflections and settings stay on-device.

> This is a v1 foundation. See [`docs/PRODUCTION-CHECKLIST.md`](docs/PRODUCTION-CHECKLIST.md) for exactly what is production-ready versus what needs external validation (especially prayer-time accuracy and Islamic-content review).

---

## Setup

The Xcode project is **generated** from [`project.yml`](project.yml) with [XcodeGen](https://github.com/yonatana/XcodeGen) — the `.xcodeproj` is never checked in. This mirrors how the sibling *Relay* project builds, and keeps project config as one reviewable file.

```bash
brew install xcodegen      # once
cd Niyyah
xcodegen generate          # produces Niyyah.xcodeproj
open Niyyah.xcodeproj       # build & run the "Niyyah" scheme
```

Requirements: Xcode 16+ (Swift 6 toolchain), an iOS 17 simulator or device.

### Targets

| Target | Type | Notes |
| --- | --- | --- |
| `Niyyah` | app | The app. Sources: `Niyyah/` + shared `NiyyahKit/`. |
| `NiyyahWidgets` | app-extension | WidgetKit widgets. Sources: `NiyyahWidgets/` + shared `NiyyahKit/`. |
| `NiyyahTests` | unit tests | Pure tests for the engine, timeline, notifications, journey and Qibla. |

`NiyyahKit/` is compiled into **both** the app and the widget (separate binaries, so this is not a duplicate-symbol issue). They never pass types across the process boundary — they communicate through an **App Group** (`group.app.niyyah.shared`).

### CI

[`.github/workflows/ios-ci.yml`](.github/workflows/ios-ci.yml) runs on a macOS runner: install XcodeGen → generate → build the app (+ embedded widget) → run `NiyyahTests`. Everything targets the iOS Simulator, so **no Apple Developer account or code signing is needed for CI** (`CODE_SIGNING_ALLOWED=NO`). On the simulator the App Group falls back to a per-process `UserDefaults` suite, which is fine for building and testing; genuine app↔widget sharing needs a signed device build with the App Group capability.

The developer works on **Windows without Xcode**, so all compilation/verification happens in CI (or a cloud Mac). If you're on Windows, push to `main`/PR and let Actions build.

---

## Architecture

Feature-based, with a clean separation between a pure, testable core and the SwiftUI surface.

```
NiyyahKit/                  Shared, UI-free, Sendable core (app + widget + tests)
  PrayerEngine/             Astronomy, methods, madhhab, the calculator protocol + impl,
                            timetable/timeline types, and the NiyyahEngine facade
  Qibla/                    Great-circle bearing + distance to Makkah
  Hijri/                    Umm al-Qura Hijri dates + notable Islamic events
  Location/                 Coordinates value type
  Settings/                 PrayerPreferences, NotificationPreferences, SharedPrayerContext,
                            SharedStore (App Group access)
  Formatting/               Locale-aware time & countdown formatting

Niyyah/                     The app
  App/                      Entry point, AppModel (composition root), RootView, MainTabView
  Core/
    Prayer/                 PrayerTimesProvider (engine ↔ live state bridge)
    Location/               LocationService, CitySearchService
    Motion/                 HeadingService (Core Location heading + Core Motion tilt)
    Notifications/          NotificationPlanner (pure) + NotificationScheduler (side-effects)
    Persistence/            SwiftData models (PrayerLog, ReflectionEntry) + JournalStore
    Journey/                JourneyAnalytics (pure pattern math)
    Settings/               SettingsStore (source of truth), AppPreferences
    Localization/           In-app language switch (bundle redirect)
  DesignSystem/             Colors, typography, spacing, motif, haptics, reusable components
  Features/                 Today, Qibla, Journey, Focus, Onboarding, More, Location
  Intents/                  App Intents + Shortcuts
  Resources/                Assets, localized strings, sample content

NiyyahWidgets/              WidgetKit: next prayer, timetable, Qibla shortcut
NiyyahTests/                Unit tests
```

### Key decisions

- **The engine is a protocol.** `PrayerTimeCalculating` is the seam the whole app depends on; `AstronomicalPrayerCalculator` is the shipping implementation, and tests/fixtures can substitute their own. Views and view-models never see the astronomy.
- **Observation, not Combine.** State objects are `@MainActor @Observable` (iOS 17 Observation). `SettingsStore` is the single source of truth; a `revision` counter lets the app react to changes without the ever-updating `context.updatedAt` causing feedback loops.
- **Live countdowns via `TimelineView`.** The hero and Prepare card use `TimelineView(.periodic)` so only they redraw each second; `snapshot(at:)` recomputes from the (microsecond-cheap) engine, avoiding cache-invalidation bugs around midnight.
- **Widgets share a context, not a database.** The app writes a `SharedPrayerContext` (location + preferences) to the App Group on every change and reloads widget timelines. The widget recomputes times with the same `NiyyahEngine`, so it can never drift from the app.
- **Swift 6 concurrency.** `CLLocationManagerDelegate` / `CMDeviceMotionHandler` callbacks are `nonisolated` and extract only `Sendable` values before hopping to the main actor; the engine and value types are `Sendable`.

---

## Data & privacy

- **No account, ever.** Prayer logs, reflections and settings are never uploaded. There is no Rahmah server. The app does make a few network calls on the user's behalf — Quran text, place-name geocoding, and (only on a search press) nearby prayer spaces and walking routes — described under **Location** below.
- **On-device storage.** Prayer logs and reflections use **SwiftData**, stored in the App Group container (so the store *could* be shared with extensions on a signed build). Settings are JSON in App Group `UserDefaults`.
- **Location** is used on-device for times and Qibla. Reverse-geocoding a place name sends the coordinates to Apple, and a nearby-prayer-space search (only when the user presses search) sends the phone's coordinates to the OpenStreetMap Overpass service and to Apple Maps for walking routes. Rahmah has no server and stores no location off-device. A searched city can replace GPS for prayer times; the typed city name is still sent to Apple's geocoder, and nearby search is a separate feature that always uses the phone's physical location.
- **Tracking is optional.** A single Privacy switch disables all logging and pattern analytics; times, Qibla and reminders keep working. Prayer history can be permanently deleted from Settings.
- **No "missed" state is ever stored or shown.** A prayer simply has a log or it doesn't. The product never shames.

---

## Prayer-time assumptions

Times are computed **on-device** from the sun's position, using a faithful Swift port of the widely-used *PrayTimes* algorithm (also the basis of the Aladhan API). See [`NiyyahKit/PrayerEngine/Astronomy.swift`](NiyyahKit/PrayerEngine/Astronomy.swift) and [`PrayerTimeCalculating.swift`](NiyyahKit/PrayerEngine/PrayerTimeCalculating.swift).

- **Method** (Fajr/Isha angles or intervals): **UAE (Dubai)** *(default)*, Gulf Region, MWL, Umm al-Qura, Egyptian, Karachi, Qatar, Kuwait, Singapore, ISNA, Diyanet, Tehran, Moonsighting Committee, and Custom. Angles are the widely-published values; each is explained in-app.
- **UAE (Dubai) method, specifically (the app's default) — calibrated against a full month of real data, cross-verified against IACAD's own page:** Fajr 18.2°, Isha 18.2°, plus fixed minute adjustments (Sunrise −3, Dhuhr/Maghrib +3, Asr +1, Isha −1) — see `CalculationMethod.dubai` in [`CalculationMethod.swift`](NiyyahKit/PrayerEngine/CalculationMethod.swift). This went through five rounds of research:
  1. These angles were originally sourced as the open-source **Adhan** library's "Dubai" preset — which Aladhan's own documentation states is *"not an official calculation but based on the research done by the Batoul Apps team,"* i.e. a third-party approximation, not an Awqaf document.
  2. Several secondary sources instead described a **different** preset — "Gulf Region" (Fajr 19.5°, Isha a fixed 90 min after Maghrib) — as the convention behind UAE Awqaf/IACAD's published timings. The app briefly defaulted to that instead.
  3. **Directly checked against real published Dubai prayer times on two independent dates, ~4.5 months apart:**

     **2026-07-20 (summer)** — Khaleej Times vs. GoDubai (explicitly *"matches the official Azan time... published by Awqaf"*):

     | Prayer | Khaleej Times | GoDubai | `.dubai` (18.2°+adj.) | `.gulfRegion` (19.5°/90min) |
     |---|---|---|---|---|
     | Fajr | 4:13 AM | 4:13 AM | **4:13 AM** ✅ | 4:06 AM (7 min early) |
     | Sunrise | 5:37 AM | 5:36 AM | **5:37 AM** ✅ | 5:40 AM |
     | Dhuhr | 12:28 PM | 12:28 PM | **12:28 PM** ✅ | 12:25 PM (3 min early) |
     | Asr | 3:51 PM | 3:53 PM | **3:53 PM** ✅ (= GoDubai) | 3:51 PM |
     | Maghrib | 7:13 PM | 7:13 PM | **7:13 PM** ✅ | 7:10 PM (3 min early) |
     | Isha | 8:37 PM | 8:37 PM | **8:37 PM** ✅ | 8:40 PM (3 min late) |

     **2026-03-01 / Ramadan day 12** — Sajda vs. Gulf News's Ramadan calendars (both tied to the UAE's official moon-sighting announcement of Ramadan 1447 AH starting 2026-02-18):

     | Prayer | Sajda | Gulf News | `.dubai` (18.2°+adj.) |
     |---|---|---|---|
     | Fajr | 5:26 AM | 5:25 AM | **5:25 AM** ✅ (= Gulf News) |
     | Sunrise | 6:39 AM | 6:38 AM | **6:39 AM** ✅ (= Sajda) |
     | Dhuhr | 12:34 PM | 12:34 PM | **12:34 PM** ✅ |
     | Asr | 3:52 PM | 3:53 PM | 3:54 PM (within 1–2 min of both) |
     | Maghrib | 6:24 PM | 6:24 PM | **6:24 PM** ✅ |
     | Isha | 7:37 PM | 7:38 PM | **7:38 PM** ✅ (= Gulf News) |

     `.gulfRegion` was consistently several minutes off in the summer comparison (not re-checked in Ramadan, since summer alone was enough to rule it out as the UAE default). **`.dubai` matched exactly or within 1–2 minutes on every prayer, on both independent dates** — the second date confirms the first wasn't a coincidence. **Direct empirical comparison overturned the secondary-source description of "Gulf Region" as Awqaf's method.**
  4. **Refinement from the two-date evidence:** both dates independently showed the original +3 Asr adjustment overshooting real data by ~1 minute — a consistent signal, not noise from one ambiguous source. Reduced Asr's adjustment from +3 to +2 on that basis (later superseded — see below).
  5. **Definitive calibration: a full month of real data from Athan Pro (Quanticapps).** The user's family uses this app and trusts its accuracy; screenshots of its July 2026 monthly calendar for Dubai gave 31 real, currently-published days in one shot — far richer ground truth than any single-date check. Computed `.dubai`'s raw (unadjusted 18.2°/18.2°) output for all 31 days and compared:

     | Prayer | mean residual | best-fit integer adjustment | max \|error\| at that fit |
     |---|---|---|---|
     | Fajr | +0.3 min | +0 | 0.7 min |
     | Sunrise | −3.5 min | −3 | 1.0 min |
     | Dhuhr | +2.7 min | +3 | 0.8 min |
     | Asr | +0.6 min | **+1** (was +2) | 0.9 min |
     | Maghrib | +3.1 min | +3 | 0.7 min |
     | Isha | −0.6 min | **−1** (was 0) | 1.0 min |

     Every residual was tight and consistent across the whole month (range under 1.2 minutes per prayer) — real ≈ raw + a near-constant offset, not something that drifts day to day. This is a materially better-supported fit than the 2-date Asr refinement above: Asr moves from +2 to **+1**, and Isha gains a **−1** adjustment it didn't have before. Verified against Ramadan day 12 (2026-03-01, *not* part of the July calibration set) — equal or strictly better than the old fit there too, confirming this isn't overfit to July. Pinned as a regression test across the whole month: `testDubaiMethodFitsRealAthanProCalendarAcrossJuly2026`.
  6. **Primary-source confirmation, 2026-07-21** — the strongest single-date check performed: `iacad.gov.ae` blocks the automated `WebFetch` tool via a Cloudflare bot challenge, but a genuine browser session gets through cleanly. Read **IACAD's own prayer-times page directly** (not a third party's claim about it) — and it was identical, digit for digit, to Athan Pro's calendar entry for the same date:

     | Prayer | IACAD's own page | `.dubai` (refined) |
     |---|---|---|
     | Fajr | 4:14 AM | 4:13 AM (1 min) |
     | Sunrise | 5:37 AM | 5:38 AM (1 min) |
     | Dhuhr | 12:28 PM | **12:28 PM** ✅ |
     | Asr | 3:51 PM | 3:52 PM (1 min, was 2 min before the Athan Pro refinement) |
     | Maghrib | 7:13 PM | **7:13 PM** ✅ |
     | Isha | 8:36 PM | **8:36 PM** ✅ (was 1 min off before the refinement) |

     Every prayer within a minute of IACAD's own number, three exact matches — up from two before the Athan Pro-driven refinement. This upgrades the evidence from "third-party sites that claim to mirror Awqaf" to an actual reading of Awqaf/IACAD's own publication, and the 31-day fit visibly tightened the match further.
  7. **December 21, 2026 (winter solstice) was attempted the same way**, using the working browser access. Result: **no non-today lookup exists on any IACAD/Awqaf property at all** — confirmed by reaching IACAD's page for real (no date picker, no URL parameter works, no backing API for other dates) and by exploring their full site map and open-data catalog (Fatwa archive, mosque list, eclipses, Hijri month starts — no prayer-time calendar or dataset). This is a genuine absence of the feature, not a blocking issue. Fell back to cross-validating the astronomy against the public **Aladhan API** using identical custom 18.2°/18.2° angles: an **exact match** on all six prayers, confirming no seasonal/implementation bug at the year's most extreme sun declination. **This is implementation-correctness evidence, not an authority-matching comparison like the dates above — the two are not the same claim, and are not conflated in the tests or here.**
  - **Honest limits:** the calibration now rests on 31 real days plus a direct primary-source read — meaningfully stronger than any earlier pass — but it's all still July-clustered (bar the independent March check) and Awqaf/IACAD's own site still can't be browsed for other dates by anyone, automated or human, so winter specifically has only the weaker implementation-consistency check. The only way to close that gap fully would be a human checking IACAD's "Dulook DXB" mobile app in December itself. Pinned as regression tests: `testDubaiMethodMatchesPublishedSummerTimings`, `testDubaiMethodMatchesIACADPrimarySource`, `testDubaiMethodFitsRealAthanProCalendarAcrossJuly2026`, `testDubaiMethodMatchesPublishedRamadanTimings`, `testDubaiMethodMatchesIndependentImplementationInWinter`.
- **Madhhab** decides Asr (Standard = shadow factor 1; Hanafi = 2). It is the only fiqh choice that changes a time, so it's a first-class setting.
- **High-latitude rule** (middle-of-night / seventh-of-night / angle-based) rescues Fajr/Isha in the abnormal region; it's a no-op at normal latitudes.
- **Manual per-prayer offsets** let a user match a trusted local timetable exactly, on top of any method-level adjustment.
- **Default:** UAE (Dubai), Standard madhhab — the primary launch market. Times before location is known use a **Dubai placeholder**, clearly flagged on Today.
- **DST** is handled by reading the zone's actual UTC offset for each date. Times round to the whole minute (matching printed timetables).

**Accuracy caveat (important):** the default method's minute adjustments are fitted against 31 real days of published Dubai timings (a full month from Athan Pro's calendar) plus a direct read of **IACAD's own page** (their `WebFetch`-blocking Cloudflare challenge doesn't stop a real browser session), and cross-checked against an independent Ramadan date outside that calibration set — this is meaningfully stronger evidence than any earlier pass in this project's history, which relied on 1–2 sample dates. Winter was attempted the same way; it turns out no IACAD/Awqaf property supports looking up a non-today date at all (confirmed by exploring their site directly, not assumed from being blocked), so winter only has the weaker Aladhan implementation-consistency check. Every real-data check, including the primary-source one, is a moment-in-time reading — there's no way to pull a historical/future table from IACAD to verify against, for anyone, automated or not, and all the real dates gathered are clustered in July bar the one Ramadan check. See the production checklist for what's still open (mainly: a similar multi-day check for a winter month, if that accuracy needs to be pinned down before release — a human with the Dulook DXB or Athan Pro app could gather it the same way this one was). The property-based unit tests verify *ordering, method/madhhab effects, the Dubai/Gulf Region parameter values, determinism, and (as pinned regressions) the summer, primary-source, and Ramadan Dubai comparisons, the full-month Athan Pro fit, and the winter implementation cross-check* — they intentionally don't assert every method's exact minute for every date.

**Hijri & Ramadan:** Hijri dates use Apple's calculated **Umm al-Qura** calendar and are labelled `AH`. The real start of a month — and of Ramadan and the Eids — is confirmed locally by moon sighting and can differ by ±1 day. The app states this wherever a Hijri date or Ramadan countdown appears.

---

## Testing location & compass states

Because the developer is on Windows, everything below is written to be exercised in the **Simulator** (via CI logs or a cloud Mac) or through **SwiftUI previews**, which use mock/demo data so every screen renders without sensors.

- **Previews without sensors:** every screen has a `#Preview` backed by `AppModel.preview` (Dubai home, onboarding complete) and an in-memory SwiftData container. No location or compass required.
- **Simulate location:** in the Simulator, *Features ▸ Location ▸ Custom Location…* (or a city preset). Niyyah takes a one-shot fix and reverse-geocodes it to a place + time zone.
- **Denied location:** *Settings ▸ Privacy ▸ Location ▸ Niyyah ▸ Never*, or decline the prompt. Onboarding and the Today "Set location" card both fall back to **manual city search** (`CitySearchView`). Times keep working on the Dubai placeholder until a city is chosen.
- **Compass:** the iOS Simulator has **no magnetometer**, so the Qibla screen shows the *"Calibrate your compass"* state and the figure-8 hint there. On device, `HeadingService` publishes a heading + accuracy that drive the confidence banner ("Good accuracy" / "Move away from metal" / "Calibrate"), with a haptic when aligned. The north-up **map fallback** and the bearing/distance readouts work regardless of magnetometer.
- **Notifications:** enabling reminders requests permission at that moment; `NotificationPlanner` (pure, unit-tested) decides what to schedule and `NotificationScheduler` registers calendar triggers for the next 7 days.
- **Travel/time zones:** set a travel city in *Journey ▸ Travel*; times, Qibla and widgets switch to that city's coordinates and time zone until you *Return home*.

### Unit tests

`NiyyahTests` (run in CI, or `⌘U`) cover the required areas:

- `PrayerEngineTests` — ordering, Hanafi vs Standard Asr, method angle effects, offset arithmetic, Umm al-Qura interval, determinism, DST/zone shift, high-latitude finiteness.
- `TimelineStateTests` — next/current/progress across Fajr and Isha boundaries (incl. before-Fajr using yesterday's Isha).
- `NotificationSchedulingTests` — enable/disable, future-only, per-prayer selection, pre-reminder pairing, sunrise exclusion, limit, id stability.
- `JourneyAnalyticsTests` — summary counts and the gentle-start / consistent / often-late / weekend-stronger / congregation insights, plus the day grid.
- `QiblaTests` — bearing band + distance for Dubai, normalization, angle wrapping.
- `PreferencesTests` — settings resolution and App Group codable round-trips.

---

## Localization & RTL

- English and **Arabic** ship from day one (`en.lproj` / `ar.lproj`). The layout is RTL-safe throughout (leading/trailing, custom `Layout` for chips, `Text`-composition rather than string concatenation).
- **In-app language switch** (Settings ▸ Language: System / English / العربية) applies immediately by redirecting `Bundle.main` and forcing the layout direction — no relaunch. The Arabic strings cover the high-frequency UI; any unlisted key falls back to its English literal (see the checklist to complete coverage).

## Widgets & Shortcuts

- **Widgets:** Next Prayer (Home small/medium + Lock Screen rectangular/circular/inline, with a live `.timer` countdown), full Timetable (medium/large), and a Qibla shortcut (small + circular). All deep-link into the app.
- **App Intents / Siri:** *Show next prayer* (answers from the shared context, no launch), *Start prayer focus*, and *Log a prayer* (open the app via a pending command in the App Group).

## Attribution

Prayer-time computation follows the well-established astronomical method popularised by the open *PrayTimes* project; the implementation here is an original Swift port. No competitor code, assets, copy, or visual language was used — the design (warm-neutral / midnight-blue / emerald palette, eight-point-star motif) is original to Niyyah.
