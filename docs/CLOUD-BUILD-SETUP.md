# Cloud-Mac build setup (Codemagic → TestFlight)

> **Naming note:** this doc predates the app's rename to **Rahmah** (display name only). Every identifier below — App IDs, the App Group, the repo and workflow names — correctly keeps the Niyyah name and must not change. The one thing the rename *does* affect is the App Store Connect app **name** (see step 2 and production checklist §5).

The decision: same shape as the Relay project's — **native Swift app, built on a cloud Mac, no local
Mac purchase.** `codemagic.yaml` (repo root) is the pipeline; this is the one-time account/config work
only you can do (payment, Apple identity, secrets). Do them in order — each unblocks the next.

If you already did steps 1, 3 and 4 for Relay under the same Apple Developer account / Codemagic team,
you can skip straight to step 2 for Niyyah — the account, API key and Codemagic connection are
reusable across apps on the same team.

## 1. Buy the Apple Developer Program membership — **[you]**
- Skip this if you already have one (e.g. from setting up Relay).
- Otherwise: <https://developer.apple.com/programs/enroll/>, sign in with the Apple ID you want to own
  the app, and enrol (~$99/year). Individual is fine to start. Enrolment can take a few hours to a day
  to activate.

## 2. Register the identifiers and create the app record — **[you]**
Niyyah needs **two** App IDs (unlike Relay, which only had one) — the app and its widget extension —
plus an App Group so they can share data.
- **Certificates, Identifiers & Profiles → Identifiers → +** register:
  - `app.niyyah.Niyyah` (the app) — enable the **App Groups** capability.
  - `app.niyyah.Niyyah.Widgets` (the widget extension) — enable the **App Groups** capability too.
- **Certificates, Identifiers & Profiles → App Groups → +** register `group.app.niyyah.shared`, then
  go back to *both* App IDs above and assign this App Group to each. Without this step the archive
  still builds, but the app and widget won't actually share data on a real device — the App Group
  entitlement will fail to resolve at runtime the same way it does in the unsigned CI build (see the
  `SwiftData` crash fix in `NiyyahApp.swift` — that fallback exists for exactly this kind of gap).
- **App Store Connect → Apps → +** → New App. Platform **iOS**, bundle ID **`app.niyyah.Niyyah`**
  (must match `project.yml` and the identifier above). App name had to be something other than plain
  "Niyyah" (already taken on the Store) — went with **"Niyyah : Prayer Times & Qibla"**.
  **Still pending after the Rahmah rename:** update this store name to Rahmah (it's editable
  metadata, unlike the bundle id) — check availability first; a qualifier may again be needed.

✅ **Done** (2026-07-24) — both App IDs registered, App Group assigned to each, app record created.

## 3. Create an App Store Connect API key — **[you]**
✅ **Done** — reusing Relay's existing key (App Manager role, active), already added to Codemagic
under the name **`RelayASCKey`**. `codemagic.yaml`'s `integrations.app_store_connect` points at it
directly — no separate Niyyah-specific key needed.
- If you ever need to create a fresh one instead: App Store Connect → **Users and Access →
  Integrations → App Store Connect API** → generate a **Team Key** with the **App Manager** role.
- Download the `.p8` file (you can only download it once), and note the **Issuer ID** and **Key ID**.

## 4. Connect Codemagic — **[you]**
The `RelayASCKey` integration and its `signing` environment variable group already exist on the
Codemagic team from Relay's setup — nothing new to add there. What's left:
- Add the **`niyyah-ios`** repo to the same Codemagic team (Relay's account is already connected, so
  this is just "add another app," not a new signup). Codemagic auto-detects `codemagic.yaml`.
- Confirm the `signing` environment variable group (holding `CERTIFICATE_PRIVATE_KEY`) is available to
  the new Niyyah app in Codemagic — group-level variables sometimes need to be explicitly shared with
  a newly-added app depending on how Codemagic scopes them per-app vs. per-team.

## 5. App icon — already done ✅
Unlike Relay at this stage, Niyyah's 1024×1024 App Store icon (the original eight-point-star mark) is
already in `Niyyah/Resources/Assets.xcassets/AppIcon.appiconset/` — nothing to do here.

## 6. Run the first build — **[you, one click]**
- In Codemagic, open the **`Niyyah iOS · TestFlight`** workflow → **Start new build** → branch `main`.
- It will: generate the project → bump the build number → sign both the app and widget extension →
  build a signed IPA → upload to TestFlight.
- First build with automatic signing can take a few minutes longer while Codemagic creates the
  cert/profiles for both bundle ids.

## 7. TestFlight — **[you]**
- The build appears in App Store Connect → TestFlight after processing (a few minutes).
- **Internal testers** (you + team) get it immediately, no review — use this to sanity-check the
  upload, the onboarding flow, and that the widget actually shares state with the app now that it's a
  signed build (the one thing the simulator/CI build could never verify — see production checklist §7).
- For an **external public-link beta**, submit the build for **Beta App Review** first.

---

### What's automated vs. manual
- **In the pipeline already** (`codemagic.yaml`): project generation, unique build numbers, signing
  for both the app and the widget extension, IPA build, TestFlight upload, dSYM artifacts.
- **Still yours** (this doc): the account, the two identifiers + App Group, the app record, the API
  key, the Codemagic connection, and clicking Start — none of which can be scripted from here because
  they're payment/identity/secrets.

### Cost summary
- Apple Developer Program: **~$99/year**, shared across every app on the account (Relay + Niyyah).
- Codemagic: **free tier** (500 macOS build-minutes/month) is plenty for a beta cadence, shared across
  every app connected to the same team.
