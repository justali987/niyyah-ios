# Rahmah — Location Data Flow Audit and App Store Privacy Assessment

**Audited at:** `05dddfe` (main, PR #3 merged)
**Method:** source enumeration of every network egress point and every Core Location use. Nothing
below is inferred from documentation or intent; each row names the file and line that produces it.

---

## 1. Every flow that can carry location off the device

| # | Flow | What leaves the device | Recipient | Trigger | Source |
|---|---|---|---|---|---|
| **A** | Nearby prayer-space search | Phone's coordinates + radius | **OpenStreetMap Overpass** (`overpass-api.de`) | Explicit button press only | `MusallaService.swift:51,82` |
| **B** | Walking routes | Phone's coordinates + up to 5 destination coordinates | **Apple MapKit** | Automatically, immediately after A succeeds | `MapKitWalkingRouteProvider.swift` |
| **C** | Reverse geocoding (city name) | Phone's coordinates | **Apple CLGeocoder** | After a location fix resolves | `LocationService.swift:214` |
| **D** | City search | The **typed city name** (not the phone's location) | **Apple CLGeocoder** | User types a city | `CitySearchService.swift:19` |
| **E** | Directions handoff | Destination coordinates | **Apple Maps app** | "Directions" tapped | `MapKitWalkingRouteProvider.swift` |
| **F** | Quran text/audio | **Surah number only — no location** | `api.alquran.cloud`, `api.quran.com` | Opening a surah | `QuranService.swift:20,21` |

### Confirmed absences

- **No Rahmah server exists.** No endpoint anywhere receives user data.
- **No third-party analytics or tracking SDK.** Searched for Firebase, Amplitude, Mixpanel, Sentry,
  Crashlytics, Adjust, AppsFlyer — none present. `JourneyAnalytics.swift` is local pure arithmetic
  over prayer logs and performs no I/O.
- **No account, no identifier** is attached to any request.
- **Prayer logs, reflections and settings never leave the device** (SwiftData + App Group defaults).
- **Nothing is sent before a search button is pressed** — flows A and B cannot fire on launch, on
  appear, on foreground, from pull-to-refresh, or on a timer.

### Incidental disclosure present in every flow

Each HTTPS request necessarily reveals the device's **network (IP) address** to the recipient. This
is inherent to any internet request and is already disclosed in-app
(`NearbySearchDisclosure.yourData`).

Overpass additionally receives a static `User-Agent` identifying the app build
(`MusallaService.swift:78`). It identifies the **application**, not the user, and carries no
device, account or install identifier.

---

## 2. Apple's requirement, stated precisely

Apple's App Privacy label defines **"collect"** as:

> transmitting data off the device in a way that allows you and/or your third-party partners to
> access it **for a period longer than necessary to service the transmitted request in real time**.

The second half is the operative clause, and it is why this is not a simple yes.

### What this settles

| Question | Answer | Basis |
|---|---|---|
| Is precise location **transmitted off-device**? | **Yes** — flows A, B, C | Source-verified |
| Is it transmitted to **third parties**? | **Yes** — Overpass (A); Apple is a provider, not a partner (B, C) | Source-verified |
| Is it **linked to a user identity**? | **No** — no account, no identifier, no device ID | Source-verified |
| Is it used for **tracking** (Apple's definition: linking to third-party data for advertising or data brokerage)? | **No** | `NSPrivacyTracking` is `false`; no ad SDKs, no tracking domains |
| Does Rahmah itself **retain** any of it? | **No** — Rahmah has no server and no persistence of search coordinates | `TransientCoordinateRequest` persists nothing |

### What it does not settle — and why

Whether flow **A** counts as "collection" depends on **what Overpass retains**, which Rahmah
neither controls nor can observe. The public `overpass-api.de` instance is volunteer-operated
infrastructure; its retention and logging policy is not a contractual term Rahmah has agreed.

- If Overpass retains request coordinates only long enough to answer → **not collection** under
  Apple's definition, and the label may remain empty for this flow.
- If Overpass retains them in server logs beyond that → arguably **collection of Precise Location**,
  disclosed as not linked to identity and not used for tracking.

Flows **B**, **C** and **D** go to Apple's own services under the Apple Developer Program
Agreement. The common reading is that Apple's own platform services are not third-party
collection by the developer. That reading is standard but is still a judgement, not a fact the
repository can establish.

---

## 3. Recommendation

This splits cleanly into what engineering has settled and what a human must decide.

### Settled by the repository — no decision needed

| App Privacy answer | Value | Confidence |
|---|---|---|
| Used for **tracking** | **No** | Certain — no ad/tracking SDK exists |
| **Linked to the user's identity** | **No** | Certain — no account or identifier exists |
| Data types other than location (contacts, health, financial, browsing, identifiers, usage, diagnostics) | **None collected** | Certain — no such flows exist |
| `NSPrivacyTracking` | `false` | Certain |

### Requires a human decision

**D-1. Does Rahmah declare "Precise Location" as collected?**

The conservative answer is **yes, declared as: not linked to identity, not used for tracking, used
for App Functionality**. This is defensible regardless of what Overpass retains, costs nothing in
review, and cannot be wrong in the direction that causes rejection or an inaccurate-label
complaint.

The alternative — declaring nothing — relies on an assumption about a third party's retention that
Rahmah cannot verify.

**This is a disclosure-risk judgement, not an engineering one.** It is the only privacy question
blocking submission.

**D-2. Is a legal review wanted before launch?**

A UAE/EU-facing consumer app sending coordinates to a volunteer-run third-party service may warrant
one. The in-app disclosures are already explicit about it, which is the substantive protection; the
question is whether the published privacy policy should name Overpass's operator and retention
position directly.

---

## 4. Verified state of in-app disclosure

The hardening work in PR #3 already put the disclosure in the places that matter, and a test holds
the shipped permission string identical to the constant
(`PrayerIntelligenceFoundationTests.swift:928`):

| Surface | Mentions Overpass? | Mentions Apple Maps? | Mentions geocoding? |
|---|---|---|---|
| iOS location permission prompt (`project.yml:80`) | ✅ | ✅ | ✅ |
| Before searching (`NearbySearchDisclosure.beforeSearching`) | ✅ | ✅ | — |
| Your Data screen (`NearbySearchDisclosure.yourData`) | ✅ | ✅ | ✅ |
| Privacy screen (`PrivacyCopy.location`) | ✅ (cross-ref) | — | ✅ |
| Onboarding (`PrivacyCopy.onboardingLocation`) | — | — | ✅ |

The disclosures deliberately make **no claim about what recipients retain**, because Rahmah cannot
know it. That restraint is correct and should not be "improved" into a reassurance.

**Assessment: the in-app disclosure is adequate and honest.** The outstanding work is the App Store
Connect label answer (D-1), not the app.

---

## 5. OpenStreetMap attribution — licence obligation, verified met

ODbL requires credit wherever the data is shown. `OpenStreetMapAttribution.swift` renders
"Map data © OpenStreetMap contributors" linking to the copyright page, and it appears with results
on both Prayer Assistant and Today.

**Rahmah stores no OSM data**, so no share-alike obligation arises — results are fetched, displayed
and discarded. This is the reason the dormant CloudKit seed store deliberately never ingests OSM
rows.
