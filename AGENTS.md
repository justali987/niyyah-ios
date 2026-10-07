# AGENTS.md — Rahmah engineering rules

These rules apply to every AI agent and automated tool working in this repository. When a rule conflicts with a task prompt, stop and ask a human.

## Release and repository safety

- No agent may merge into `main`, push directly to `main`, create `build-*` tags, or trigger Codemagic, TestFlight or App Store release without explicit human approval. Pushing a `build-*` tag starts a Codemagic build (see `codemagic.yaml`).
- Never expose or commit credentials, tokens or keys, including ones embedded in git remote URLs. Do not print them in logs, PR text or comments.
- GitHub macOS CI (`.github/workflows/ios-ci.yml`) is the authoritative result for iOS compile and test. A Windows machine is not proof of an iOS build.

## Code changes

- Behavioral changes require tests (`NiyyahTests`).
- Prefer focused changes. Avoid broad refactors.
- Respect the existing architecture and provider abstractions (for example `PrayerSpaceService` and `PrayerSpaceRoutingService`).
- Do not activate dormant CloudKit or Foursquare infrastructure without explicit approval.

## Prayer and Islamic data integrity

- A calculated prayer start time is not a jama'ah/iqamah time. Never infer jama'ah.
- Never fabricate mosque, facility, Islamic or prayer-space information. Unknown remains Unknown.
- Preserve data provenance. Keep these categories distinct: provider facts, Rahmah-composed or inferred information, community submissions, and verified facts.
- Community submissions never become verified automatically.

## Location

- Physical nearby search and its permission flow must never mutate Home, the manual city, travel state or the prayer-calculation location.
- Location-dependent search, routes and recommendations need freshness semantics (maximum fix age and accuracy, and staleness handling).
- Never substitute Home, manual or travel coordinates when a physical location is required. Fail with a distinct, visible state instead.

## Roles

- Builder: implements approved work on feature branches and opens PRs.
- Reviewer: reviews independently and does not modify production code unless explicitly assigned.
