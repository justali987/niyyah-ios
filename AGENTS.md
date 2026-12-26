# AGENTS.md — Rahmah engineering rules

These rules apply to every AI agent and automated tool working in this repository. When a rule conflicts with a task prompt, stop and ask a human.

## Release and repository safety

- No agent may merge into `main`, push directly to `main`, or push to or modify `release` / `release-*` branches without explicit human approval.
- No agent may create, move or delete release tags (including `build-*`, which starts a Codemagic build, and any other release or milestone tag). No agent may trigger Codemagic, TestFlight or an App Store release. Each of these needs explicit human authorization naming the exact commit and the exact action. Approval for one commit or action does not carry over to another.
- **One standing exception, authorized by the owner on 28 November 2026: the `tag-for-testflight` job in `.github/workflows/ios-ci.yml`.** Asked how they wanted TestFlight kept current, the owner said *"from now if it doesnt cost money i want to see updates in my testflight after every one hour if there are changes"*, chose `main` as the branch to watch, and then chose to tag from the green CI run rather than from an hourly poll. That job may cut a `build-*` tag on `main` without anyone asking, once `build-and-test` has passed on that exact commit and the monthly cap is not reached.

  The approval gate is not removed by this, it moves: **nothing reaches `main` without human approval** under the rule above, so approving a merge is now also approving the build that follows it. Agents gain no new latitude — an agent still may not cut a tag, and still may not merge to `main` to make this job tag on its behalf. Doing it indirectly is the same forbidden action.

  Why it hangs off `build-and-test` rather than a schedule, since both conditions in that sentence are load-bearing. *"If it doesn't cost money"*: an hourly cron is **not** free, because GitHub bills per job rounded up to a whole minute — 24 x 30 wake-ups come to roughly 720 minutes a month against a $12 included allowance, about half of it spent finding out that nothing changed. A job that runs on merge costs one short ubuntu run per merge. Moving the schedule into Codemagic is worse still: a macOS machine every hour, and those are the metered 500 shared with Relay. Do not do either. *"If there are changes"*: a push to `main` is the change, so no polling is needed to notice one.

  `MONTHLY_TAG_CAP` keeps automatic builds inside Codemagic's free 500 macOS minutes and must not be raised without the owner saying so.

  This arrangement also makes a rule below literally true rather than merely intended: because the job `needs: build-and-test`, **only a commit with a green macOS run can reach a tester.** A commit whose tests fail is never tagged, and a documentation-only push skips `build-and-test` and so skips tagging too.

  The owner's standing instruction not to touch workflow triggers is unchanged — this job adds no trigger. `ios-ci.yml`'s `on:` block stays off limits.
- **Distribution is internal only.** Set by the owner on 10 November 2026 and in force until the owner lifts it in so many words. No agent may file a Beta App Review submission, add a build to an external TestFlight group, or submit to the App Store. In practice that means `submit_to_testflight` stays `false` and `beta_groups` stays commented out in `codemagic.yaml`; changing either is a release action under the rule above, not a configuration tidy-up. Uploading a build to App Store Connect, where it reaches internal testers only, is unaffected.
- The hold above is load-bearing for a reason that is easy to lose: blocker A3, the Islamic content review, is **waived rather than satisfied** (`docs/RELEASE-BLOCKERS.md`). While distribution is internal the waiver reaches nobody outside the App Store Connect team. The first external build is the moment it starts to matter, so treat lifting the hold as reopening A3, not as a step that has already been cleared.
- Never expose or commit credentials, tokens or keys, including ones embedded in git remote URLs. Do not print them in logs, PR text or comments.
- Only a green GitHub macOS CI run (`.github/workflows/ios-ci.yml`) on the exact reviewed commit is build and test evidence. Missing, skipped, failed or older-commit CI means the change is unverified. A Windows machine, a local check or a CI run on a different commit is not proof of an iOS build.

## Code changes

- Behavioral changes require tests (`NiyyahTests`).
- Prefer focused changes. Avoid broad refactors.
- Respect the existing architecture and provider abstractions (for example `PrayerSpaceService` and `PrayerSpaceRoutingService`).
- Dormant provider infrastructure (CloudKit, Foursquare) stays dormant without explicit approval. Activation includes any of: constructing or wiring it into the app, adding entitlements, creating containers or schema, importing seed data, enabling runtime flags, or issuing production queries.

## Prayer and Islamic data integrity

- A calculated prayer start time is not a jama'ah/iqamah time. Never infer jama'ah.
- Never fabricate mosque, facility, Islamic or prayer-space information. Unknown remains Unknown.
- Preserve data provenance. Keep these categories distinct: provider facts, Rahmah-composed or inferred information, community submissions, and verified facts.
- Verified requires recorded human evidence: who verified it, how, and when. Agents and provider imports must never mark a community submission verified. A submission stays unverified until that evidence exists.

## Athan playback

Set by the owner on 25 November 2026, after hearing the athan stop after about seven seconds on a device while an established adhan app played it whole.

- **The athan plays in full, once, beginning to end.** When a prayer time arrives the recitation runs to its own ending. It is not faded out, not cut at a time limit, and not stopped by whatever the system decides to do with a banner or an alert.
- **It is not looped.** Repeating the call to prayer, or repeating a fragment of it, is not an acceptable way to make it last longer. Where an alerting facility sounds its audio on a loop, the file handed to that facility must be the complete recitation, so that the loop point falls after the recitation has already finished.
- **The state of the phone does not change any of this.** Locked or unlocked, silent switch on or off, Do Not Disturb or a Focus engaged, app in the foreground, backgrounded or not running at all — the athan sounds, and sounds in full.
- Shortening the clip is not a fix for a delivery problem. Only the person's own athan setting and their choice of voice may change what is played.
- **Chaining consecutive notification segments is permitted, under conditions.** This reverses the previous sentence of this rule, which read *"Neither is chaining several sounds together to approximate one"* — set by the owner on 14 December 2026, after the `AlarmKit` route was withdrawn for delivering the full recitation as a repeating full-screen alarm (see `FeatureFlags.prayerTimeAlarm`). Chaining is now how the complete Fajr adhan is delivered, and it is the only remaining way to deliver it inside a notification. The conditions are what keep it from becoming the approximation the old rule rejected:
  - The segments must be **consecutive cuts of one recitation**, together covering it from beginning to end with nothing dropped and nothing repeated. Seven 29-second cuts of a 193.85-second take is a chain; the same clip queued seven times is a loop, and remains forbidden.
  - A chain is **all or nothing**. If any segment is missing from the bundle, or the pending-notification budget cannot fit the whole chain, no segment of it is scheduled and the prayer falls back to the single trimmed clip. A recitation that stops partway is worse than a short one, because what breaks mid-phrase is scripture.
  - Segments must **share a thread identifier** so they arrive as one grouped notification rather than a column of banners.
  - The 29-second segment length is a hard constraint, not a tuning choice: iOS silently substitutes the default chime for any notification sound of 30 seconds or more.
- This requirement does not authorize background audio (`UIBackgroundModes: audio` held open with silence). That stays rejected on battery and on App Store guideline 2.5.4 — see `docs/ATHAN-AUDIO-AUDIT.md`. Where iOS genuinely cannot deliver the above, report that it cannot and leave it undelivered rather than reaching for a mode that risks the submission.

## Location

- Physical nearby search and its permission flow must never mutate Home, the manual city, travel state or the prayer-calculation location.
- Never substitute Home, manual or travel coordinates when a physical location is required. Fail with a distinct, visible state instead.
- The initial physical-location fix must enforce a maximum age and a maximum horizontal accuracy, and reject invalid coordinates (negative accuracy). A stale or imprecise fix is rejected, not used.
- In addition, search results, routes and recommendations must retain the origin coordinate and the time they were computed for. They must expire, and not be shown as current, after the user has moved beyond a set distance from that origin or a set time has elapsed. Validating the initial fix alone is not enough.

## Roles

- Builder: implements approved work on feature branches and opens PRs. A Builder must not approve or merge their own work.
- Reviewer: strictly read-only for the duration of a review. A Reviewer must not edit any file, commit, push, change PR state (ready, draft, close, merge, labels), create or move tags, release, or implement fixes. A Reviewer reports findings and the Builder fixes them.
