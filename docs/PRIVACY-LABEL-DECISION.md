# Rahmah — App Store privacy label: the decision, prepared

**Blocker A5.** Everything here is settled except one question. This document exists so that
question takes a minute rather than an afternoon.

> ## The only thing you have to decide
>
> **Does Rahmah declare "Precise Location" as collected?**
>
> **Recommended: yes** — not linked to identity, not used for tracking, purpose App Functionality.
>
> Everything else on the questionnaire is answered below from the source code, with no judgement
> involved.

---

## 1. Why this is a judgement and not a fact

Apple defines "collect" as:

> transmitting data off the device in a way that allows you and/or your third-party partners to
> access it **for a period longer than necessary to service the transmitted request in real time**.

Rahmah sends the phone's coordinates to three places. Two are Apple's own services. The third is
**the public OpenStreetMap Overpass endpoint — volunteer-run infrastructure whose log retention is
not a contractual term Rahmah has agreed, and cannot observe.**

So whether that flow is "collection" depends on a fact about somebody else's server.

- If Overpass keeps request coordinates only long enough to answer → **not collection**, and an
  empty label is correct.
- If it writes them to a log that outlives the request → **collection of Precise Location**.

Nobody here can establish which. That is the whole of the difficulty.

### Why "yes" is the recommendation

Declaring it is **correct under either answer**. Over-declaring is not a violation; Apple's guidance
is to describe collection as the user would understand it, and a user told "this app sends my
location to a mapping service" would not call that nothing.

Under-declaring is the asymmetric risk. An inaccurate privacy label is grounds for rejection and, if
noticed after release, for removal — against an app whose entire proposition is trustworthiness.

The cost of declaring is one line on a label that still says **not linked to you, never used for
tracking**, which is the part users actually read.

**If you disagree, that is a legitimate position** — the flow is arguably real-time servicing and
nothing is retained by Rahmah. Record the reasoning and declare nothing. What must not happen is
answering "No data collected" without having thought about it, which is what the guard test in the
repository exists to prevent.

## 2. The questionnaire, answered

App Store Connect asks: *"Do you or your third-party partners collect data from this app?"*

### If you declare (recommended)

| Question | Answer |
|---|---|
| Data collected? | **Yes** |
| Data type | **Location → Precise Location** |
| Purpose | **App Functionality** — and nothing else |
| Linked to the user's identity? | **No** |
| Used for tracking? | **No** |

Then every other category: **not collected**.

### If you decline to declare

Answer **"No data collected"** — and record why in `docs/PRIVACY-DISCLOSURE-ASSESSMENT.md`, so the
decision is auditable rather than an omission.

## 3. Everything settled by the code

No judgement in any of these. Each is verifiable by reading the source.

| Category | Answer | Why |
|---|---|---|
| **Contact info** | Not collected | No name, email, phone or address field exists anywhere |
| **Health & fitness** | Not collected | No HealthKit, no motion data retained |
| **Financial info** | Not collected | No purchases, no payment code |
| **Coarse location** | Not collected | Only precise coordinates are ever sent — nothing is deliberately coarsened |
| **Sensitive info** | Not collected | Religious affiliation is **never transmitted**. The app is for Muslims and that is obvious from the Store listing, but no request carries it |
| **Contacts** | Not collected | No Contacts access |
| **User content** | Not collected | Prayer logs and reflections are SwiftData on-device and never leave |
| **Browsing history** | Not collected | None exists |
| **Search history** | Not collected | City and prayer-space searches are not stored or sent as history |
| **Identifiers** | Not collected | **No account, no user ID, no device ID, no IDFA, no install ID** anywhere in the code |
| **Purchases** | Not collected | No IAP |
| **Usage data** | Not collected | No analytics SDK. `JourneyAnalytics` is local arithmetic over the user's own logs and performs no I/O |
| **Diagnostics** | Not collected | No crash reporter |
| **Other data** | Not collected | — |
| **Tracking** | **No** | No ad SDK, no attribution SDK, no tracking domains. `NSPrivacyTracking` is already `false` |

### The flows that carry location, for the record

| What is sent | To whom | When |
|---|---|---|
| Coordinates + radius | OpenStreetMap Overpass | **Only on an explicit button press** |
| Coordinates + up to 5 destinations | Apple Maps (MapKit) | Immediately after a search succeeds |
| Coordinates | Apple geocoding | After a fix resolves, to name the city |
| A typed city name | Apple geocoding | When the user searches a city — **not device location** |
| A surah number | alquran.cloud, quran.com | Opening a surah — **no location** |

Nothing is sent on launch, on appear, on foreground, on refresh or on a timer. **Location leaves
the device only after a deliberate press.**

## 4. The manifest change, ready to apply

`Niyyah/PrivacyInfo.xcprivacy` currently ships an **empty** collected-data list with a comment
marking it `PENDING HUMAN DETERMINATION`. A label that declares location while the manifest declares
nothing is itself a review problem, so the two must move together.

**If you declare**, replace:

```xml
    <key>NSPrivacyCollectedDataTypes</key>
    <array/>
```

with:

```xml
    <key>NSPrivacyCollectedDataTypes</key>
    <array>
        <dict>
            <key>NSPrivacyCollectedDataType</key>
            <string>NSPrivacyCollectedDataTypePreciseLocation</string>
            <key>NSPrivacyCollectedDataTypeLinked</key>
            <false/>
            <key>NSPrivacyCollectedDataTypeTracking</key>
            <false/>
            <key>NSPrivacyCollectedDataTypePurposes</key>
            <array>
                <string>NSPrivacyCollectedDataTypePurposeAppFunctionality</string>
            </array>
        </dict>
    </array>
```

…and replace the `PENDING HUMAN DETERMINATION` block in the file's header comment with the decision,
its date and its reasoning.

**The widget extension needs no change either way.** `NiyyahWidgets/PrivacyInfo.xcprivacy` is
correct as it stands: the extension makes **no network requests at all** — everything it renders is
computed on-device from the shared App Group context — so it collects nothing under any reading.

### What happens to the guard test

`testWhileTheAppStoreDeclarationIsUndecidedEveryArtefactSaysSo` enforces that an empty collected-data
list may only ship **alongside** the words `PENDING HUMAN DETERMINATION` in the manifest and three
matching phrases in `docs/PRODUCTION-CHECKLIST.md`.

It opens with `guard emptyCollectedList else { return }`, so:

- **Declare** → the array is no longer empty → the guard releases, and the pending-state wording can
  be removed from both files.
- **Decline** → the array stays empty → the guard still applies, and those phrases **must stay**
  until the reasoning is recorded. Deleting them without filling the array fails the test, which is
  the intended behaviour.

## 5. One thing worth doing either way

The **published** privacy policy at `abualigroup.ae` is still two versions behind the repository and
**omits the Apple Maps walking-route flow entirely** (blocker A4). Whatever you answer here, the
policy App Review reads should describe the same flows the label does. Deploying
`docs/rahmah-privacy.html` is a prerequisite for this answer being consistent with your own
published position.

---

## Checklist

- [ ] Decision made: declare Precise Location, or decline with recorded reasoning
- [ ] `Niyyah/PrivacyInfo.xcprivacy` updated to match, header comment rewritten
- [ ] `docs/PRODUCTION-CHECKLIST.md` pending-state wording resolved
- [ ] `docs/PRIVACY-DISCLOSURE-ASSESSMENT.md` records the decision and its date
- [ ] Privacy policy redeployed (A4) so the published page matches the label
- [ ] App Store Connect questionnaire answered to match the manifest
