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

- **No account, ever.** Nothing is uploaded. There is no server.
- **On-device storage.** Prayer logs and reflections use **SwiftData**, stored in the App Group container (so the store *could* be shared with extensions on a signed build). Settings are JSON in App Group `UserDefaults`.
- **Location** is used on-device for times and Qibla and is never persisted off-device. A searched city can replace GPS entirely.
- **Tracking is optional.** A single Privacy switch disables all logging and pattern analytics; times, Qibla and reminders keep working. Prayer history can be permanently deleted from Settings.
- **No "missed" state is ever stored or shown.** A prayer simply has a log or it doesn't. The product never shames.

---

## Prayer-time assumptions

Times are computed **on-device** from the sun's position, using a faithful Swift port of the widely-used *PrayTimes* algorithm (also the basis of the Aladhan API). See [`NiyyahKit/PrayerEngine/Astronomy.swift`](NiyyahKit/PrayerEngine/Astronomy.swift) and [`PrayerTimeCalculating.swift`](NiyyahKit/PrayerEngine/PrayerTimeCalculating.swift).

- **Method** (Fajr/Isha angles or intervals): **UAE / Gulf Region (Awqaf)** *(default)*, MWL, Umm al-Qura, Egyptian, Karachi, Dubai (18.2°, unofficial), Qatar, Kuwait, Singapore, ISNA, Diyanet, Tehran, Moonsighting Committee, and Custom. Angles are the widely-published values; each is explained in-app.
- **UAE / Gulf Region method, specifically (the app's default):** Fajr 19.5°, Isha a fixed 90 minutes after Maghrib — see `CalculationMethod.gulfRegion` in [`CalculationMethod.swift`](NiyyahKit/PrayerEngine/CalculationMethod.swift). Sourcing (July 2026 research, since the user specifically asked for "the same method Awqaf uses"):
  - The UAE's Islamic Affairs & Charitable Activities Department (**IACAD**, Dubai's own authority) and the federal **General Authority of Islamic Affairs & Endowments (Awqaf)** are reported, across several independent secondary sources, to publish timings based on this Fajr-19.5°/Isha-90-min convention — commonly labelled "Gulf Region" in developer references — attributed to criteria from the **International Astronomical Center**. The same base method is used across Kuwait, Qatar and Bahrain.
  - This is **not confirmed against IACAD's or Awqaf's own site directly** — both `iacad.gov.ae` and `awqaf.gov.ae` block automated fetching (HTTP 403), so this rests on convergent secondary sourcing, not a primary document.
  - Multiple sources further note that IACAD/Awqaf's own actually-published table still differs from the raw Gulf Region calculation by roughly **1–5 minutes**, due to additional local tuning that isn't publicly documented — so this method is the closest available *starting point*, not a guaranteed exact match. Use the manual per-prayer offset to close that gap once you've compared against a real IACAD-published date.
  - A separate, distinctly-labelled **"Dubai (18.2°, unofficial)"** method remains available: Fajr/Isha both 18.2°, plus fixed adjustments (Sunrise −3, Dhuhr/Asr/Maghrib +3). Aladhan's own documentation states this is *"not an official calculation but based on the research done by the Batoul Apps team"* — kept as an option since some apps do use it, but it is intentionally no longer the default.
- **Madhhab** decides Asr (Standard = shadow factor 1; Hanafi = 2). It is the only fiqh choice that changes a time, so it's a first-class setting.
- **High-latitude rule** (middle-of-night / seventh-of-night / angle-based) rescues Fajr/Isha in the abnormal region; it's a no-op at normal latitudes.
- **Manual per-prayer offsets** let a user match a trusted local timetable exactly, on top of any method-level adjustment.
- **Default:** UAE / Gulf Region (Awqaf), Standard madhhab — the primary launch market. Times before location is known use a **Dubai placeholder**, clearly flagged on Today.
- **DST** is handled by reading the zone's actual UTC offset for each date. Times round to the whole minute (matching printed timetables).

**Accuracy caveat (important):** calculated times can still differ from an authority's published timetable due to the residual local tuning described above, plus rounding or elevation. The default method now matches a well-corroborated convention specifically tied to IACAD/Awqaf, rather than a bare angle guess or an explicitly-unofficial third-party preset — this meaningfully de-risks it — but "matches the reported convention" is not the same as "verified against the primary authority," since their own site could not be fetched directly. Spot-check a handful of dates (including a Ramadan date) against IACAD's actually-published calendar before release; see the production checklist. The property-based unit tests verify *ordering, method/madhhab effects, the Gulf Region and Dubai parameter values, and determinism* — they intentionally don't assert every method's exact minute.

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
