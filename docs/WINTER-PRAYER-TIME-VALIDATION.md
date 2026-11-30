# Rahmah — Winter Prayer-Time Accuracy Validation

**Prepared at:** `05dddfe` (main, PR #3 merged)

> **Status changed 30 November 2026: VERIFIED, and the method was wrong.**
>
> The owner reported that Athan Pro's timings were more accurate than Rahmah's. They were. This
> document's stated risk — that offsets fitted in July might not hold in winter — turned out to be
> real, and three of the six were a minute out.
>
> What settled it was §3's own procedure, run on a winter day. **IACAD's page, read on 2026-11-30**,
> for Dubai: Fajr 5:24, Sunrise 6:42, Dhuhr 12:10, Asr 3:09, Maghrib 5:32, Isha 6:50. Athan Pro's
> published November table agrees with it digit for digit, exactly as July 21 did — so that table is
> now a second month of trustworthy ground truth, and it is pinned as
> `testDubaiMethodFitsRealNovember2026Calendar`.
>
> Scoring every integer offset against **both** months (61 days) instead of one:
>
> | Prayer | July mean | Nov mean | was | now | exact days of 61 |
> |---|---|---|---|---|---|
> | Fajr | +0.29 | −0.27 | 0 | 0 | 44 → 44 |
> | Sunrise | −3.52 | −3.90 | −3 | **−4** | 18 → **43** |
> | Dhuhr | +2.84 | +2.77 | +3 | +3 | 49 → 49 |
> | Asr | +0.35 | +0.53 | +1 | **0** | 27 → **34** |
> | Maghrib | +3.19 | +3.50 | +3 | +3 | 40 → 40 |
> | Isha | −0.61 | −0.03 | −1 | **0** | 20 → **41** |
>
> Exact agreement with the authority goes from 198 to 251 of 366 prayer-days: **54% → 69%**.
>
> **The remaining 1 minute is a floor, not a to-do.** No integer offset reaches zero worst-error in
> either month, because the authority's table is not pure astronomy plus a constant — the residual
> drifts within each month (Sunrise needs between −4 and −3; Maghrib between +3 and +4). Athan Pro
> matches exactly because it reproduces the authority's own method. Closing the last minute means
> reproducing IACAD's algorithm — their page credits the International Astronomical Center — or
> shipping their table. Neither is done.
>
> **One limitation of the refit, stated because it is real.** The raw astronomy used for scoring came
> from the Aladhan API at the same 18.2°/18.2° angles, not from this engine, because the work ran on
> a Windows machine with no Swift toolchain. The two agree to within seconds and matched this engine
> on all six prayers for 2026-07-21 — but **not always to the same minute**: on 2026-07-20 the
> engine's Isha was 20:36 where Aladhan plus the old offsets gives 20:37. Rounding flips on some
> days. That is why the three primary-source tests were rewritten to assert *within one minute of the
> published source* rather than to hold the engine's own output, and why the refit's exact per-day
> effect is confirmed only once macOS CI runs.

**Original status (superseded): NOT VERIFIED.** Winter accuracy against an authoritative UAE source
has not been established, and nothing in this document or in the test suite claims otherwise. This is
the procedure for establishing it, plus the automated checks that can be made without it — which have
been added and do pass.

---

## 1. Why this is open

Rahmah's default method, `.dubai` (Fajr 18.2°, Isha 18.2°, with per-prayer adjustments Sunrise −3 /
Dhuhr +3 / Asr +1 / Maghrib +3 / Isha −1), is **well verified for summer**:

| Evidence | Strength |
|---|---|
| Fitted against all 31 days of a real July 2026 Dubai calendar from Athan Pro; max error under 1.1 min on every prayer | Strong — real published data, full month |
| 2026-07-21 confirmed **digit for digit against IACAD's own prayer-times page** (Fajr 4:14, Sunrise 5:37, Dhuhr 12:28, Asr 3:51, Maghrib 7:13, Isha 8:36) | Strongest in the project — primary source |
| 2026-03-01 (Ramadan day 12) cross-checked against two independent calendars, not in the fitting set | Strong — independent date |
| Pinned by `testDubaiMethodFitsRealAthanProCalendarAcrossJuly2026` and `testDubaiMethodMatchesIACADPrimarySource` | Regression-guarded |

**No equivalent winter check exists**, for a concrete and confirmed reason:

> IACAD's prayer-times page is a **same-day-only widget** — no date picker, no URL parameter, no API,
> and no prayer-time calendar or dataset anywhere else on their properties (their site map, Fatwa
> archive, mosque list and open-data catalog were all checked). There is no self-service way to look
> up a non-today date on any IACAD/Awqaf property, for anyone, automated or human.

That was established directly with working browser access, not inferred from a failed fetch.

The existing fallback — cross-validating 2026-12-21 against the public Aladhan API using identical
18.2°/18.2° angles, which matched on all six prayers — confirms **the engine's astronomy**, not that
Rahmah matches Awqaf's actual winter table. Those are different claims, and only the first is
supported.

### The specific risk

The per-prayer adjustments were fitted on July data. If Awqaf's published winter times diverge from
pure astronomy differently than they do in summer — which is plausible, since the largest adjustments
(+3 on Dhuhr and Maghrib) look like rounding conventions rather than astronomy — then a fixed integer
offset fitted in July may not hold in December. **This cannot be settled without the real winter
numbers.**

---

## 2. What has been automated on this branch

`NiyyahTests/WinterPrayerTimeValidationTests.swift` — nine tests. None of them asserts winter
accuracy. Each asserts something establishable without an authoritative table:

| Test | What it would catch |
|---|---|
| `testPrayersStayInOrderEveryDayOfDecember` | Sign error or mishandled negative declination, on the days the sun is lowest |
| `testTheShortestDayOfDecemberFallsAtTheSolstice` | Daylight must bottom out at the solstice (asserted as a 19–24 Dec window, since minute-rounding lets neighbouring days tie) |
| `testDecemberDaysAreShorterThanJulyDays` | Hemisphere/declination sign error that ordering alone would not reveal |
| `testTimesMoveSmoothlyFromDayToDay` | Any day-to-day jump over 5 min — a DST artefact, rounding cliff or midnight-crossing bug. Invisible in a single-date check |
| `testTheUAEHasNoDaylightSavingToTripOver` | A zone shifting underneath the engine (Asia/Dubai must be a flat +4 all month) |
| `testEveryDecemberTimeLandsInItsPlausibleBand` | Gross errors only — timezone slip, swapped prayer, angle on the wrong horizon. **Deliberately wide bands; explicitly not an accuracy check** |
| `testIshaStaysAnAngleAndDoesNotCollapseToAFixedInterval` | The 18.2° Isha angle silently degrading into a fixed 90-minute interval (which is what `.gulfRegion` and `.ummAlQura` use) |
| `testDecemberOutputIsDeterministic` | Non-reproducible output, which would make the worksheet below worthless |
| `testPrintDecemberWorksheetForHumanComparison` | **Generates the worksheet** (§3) |

**What these establish:** the engine behaves correctly through the year's most extreme sun
declination, and no seasonal discontinuity exists.
**What they do not establish:** that the numbers match Awqaf. That still needs §3.

---

## 3. The verification procedure

This is the exact technique that worked for July. It needs a human for one step, because no
automated avenue exists.

### Step 1 — Get Rahmah's December numbers (automated, no human needed)

`testPrintDecemberWorksheetForHumanComparison` prints the full month to the test log on every CI run:

```
=== RAHMAH COMPUTED PRAYER TIMES - DUBAI, DECEMBER 2026 ===
Day    Fajr    Sunrise  Dhuhr    Asr      Maghrib  Isha
 1     ...
```

It lives in the test suite rather than in this document on purpose: the numbers are then always the
live engine's own output at the commit being checked, and nobody has to trust a table that a person
or a model typed by hand.

To read it, open the CI job log for `NiyyahTests` and search for `RAHMAH COMPUTED`.

### Step 2 — Get an authoritative December calendar (**needs a human**)

One of, in descending order of strength:

| Source | How | Strength |
|---|---|---|
| **IACAD's own widget, read on a December day** | Open `iacad.gov.ae` prayer times on that date and screenshot it. Only works for "today", so it gives one date per day of waiting | **Primary source** — the strongest possible |
| **Athan Pro (Quanticapps) monthly calendar** | Screenshot its December 2026 month view. This is the exact source that produced the July calibration, and its July day 21 matched IACAD digit for digit | Strong — a full month, already shown to track IACAD |
| **Dulook DXB** | Screenshot its December calendar | Moderate — independent, but not previously cross-checked |

Athan Pro is the practical choice: one screenshot gives all 31 days, and it has already been
validated against IACAD on an overlapping date.

### Step 3 — Compare

Put the two columns side by side. For each prayer, record the signed difference in minutes
(Rahmah − authority).

### Step 4 — Judge

| Result | Meaning | Action |
|---|---|---|
| Max \|error\| ≤ 1 min on every prayer | Winter holds as well as summer | Record it; ship |
| Max \|error\| ≤ 2 min | Acceptable | Record it; ship, and note the residual |
| A consistent systematic offset on one or more prayers (e.g. Isha always −4) | The July-fitted adjustments do not generalise to winter | **Human decision required** — see §5 |
| Errors scattered and large | A real bug, not a calibration issue | Engineering; stop and diagnose |

### Step 5 — Pin it

Whatever the outcome, add a December test mirroring
`testDubaiMethodFitsRealAthanProCalendarAcrossJuly2026` exactly — same `RealDay` struct, same
minutes-since-midnight encoding, same 2-minute tolerance — so winter is regression-guarded the same
way summer is. The July test is the template; it already encodes a full month and needs only the
numbers swapped.

---

## 4. Worksheet

### Rahmah's December 2026 output — generated, not typed

Produced by `testPrintDecemberWorksheetForHumanComparison` in CI run
[38582587874](https://github.com/justali987/niyyah-ios/actions/runs/38582587874) at commit
`22941ae`. Dubai (25.2048, 55.2708), method `.dubai`, Asia/Dubai. Reproduce it on any run by
searching the `build-and-test` job log for `RAHMAH COMPUTED`.

| Day | Fajr | Sunrise | Dhuhr | Asr | Maghrib | Isha |
|---|---|---|---|---|---|---|
| 1 | 05:25 | 06:44 | 12:11 | 15:09 | 17:31 | 18:49 |
| 2 | 05:26 | 06:45 | 12:11 | 15:09 | 17:32 | 18:49 |
| 3 | 05:27 | 06:46 | 12:12 | 15:10 | 17:32 | 18:49 |
| 4 | 05:27 | 06:46 | 12:12 | 15:10 | 17:32 | 18:50 |
| 5 | 05:28 | 06:47 | 12:12 | 15:10 | 17:32 | 18:50 |
| 6 | 05:29 | 06:48 | 12:13 | 15:10 | 17:32 | 18:50 |
| 7 | 05:29 | 06:48 | 12:13 | 15:10 | 17:32 | 18:50 |
| 8 | 05:30 | 06:49 | 12:14 | 15:11 | 17:32 | 18:51 |
| 9 | 05:30 | 06:50 | 12:14 | 15:11 | 17:33 | 18:51 |
| 10 | 05:31 | 06:50 | 12:15 | 15:11 | 17:33 | 18:51 |
| 11 | 05:32 | 06:51 | 12:15 | 15:11 | 17:33 | 18:52 |
| 12 | 05:32 | 06:52 | 12:16 | 15:12 | 17:33 | 18:52 |
| 13 | 05:33 | 06:52 | 12:16 | 15:12 | 17:34 | 18:52 |
| 14 | 05:33 | 06:53 | 12:16 | 15:12 | 17:34 | 18:53 |
| 15 | 05:34 | 06:53 | 12:17 | 15:13 | 17:34 | 18:53 |
| 16 | 05:34 | 06:54 | 12:17 | 15:13 | 17:35 | 18:53 |
| 17 | 05:35 | 06:55 | 12:18 | 15:14 | 17:35 | 18:54 |
| 18 | 05:36 | 06:55 | 12:18 | 15:14 | 17:36 | 18:54 |
| 19 | 05:36 | 06:56 | 12:19 | 15:15 | 17:36 | 18:55 |
| 20 | 05:37 | 06:56 | 12:19 | 15:15 | 17:37 | 18:55 |
| **21** | **05:37** | **06:57** | **12:20** | **15:15** | **17:37** | **18:56** |
| 22 | 05:38 | 06:57 | 12:20 | 15:16 | 17:38 | 18:56 |
| 23 | 05:38 | 06:58 | 12:21 | 15:16 | 17:38 | 18:57 |
| 24 | 05:39 | 06:58 | 12:21 | 15:17 | 17:39 | 18:57 |
| 25 | 05:39 | 06:59 | 12:22 | 15:18 | 17:39 | 18:58 |
| 26 | 05:39 | 06:59 | 12:22 | 15:18 | 17:40 | 18:58 |
| 27 | 05:40 | 07:00 | 12:23 | 15:19 | 17:40 | 18:59 |
| 28 | 05:40 | 07:00 | 12:23 | 15:19 | 17:41 | 18:59 |
| 29 | 05:41 | 07:00 | 12:24 | 15:20 | 17:41 | 19:00 |
| 30 | 05:41 | 07:01 | 12:24 | 15:20 | 17:42 | 19:01 |
| 31 | 05:41 | 07:01 | 12:25 | 15:21 | 17:43 | 19:01 |

**What this column already shows, without any authority to compare against:** the shape is correct.
Fajr and Sunrise drift later all month, Maghrib and Isha turn and begin lengthening after the
solstice, daylight bottoms out at 10h34m across the solstice week, and Isha stays 78–79 minutes after
Maghrib rather than a fixed 90 — confirming the 18.2° angle is live, not a stand-in interval.

**What it does not show:** whether any of these match Awqaf. That is Step 2.

### Comparison

Fill the authority column from Step 2. Leave it empty rather than guessing.

| Date | Prayer | Rahmah | Authority (source: ________) | Diff (min) |
|---|---|---|---|---|
| 2026-12-01 | Fajr / Sunrise / Dhuhr / Asr / Maghrib / Isha | 05:25 / 06:44 / 12:11 / 15:09 / 17:31 / 18:49 | | |
| 2026-12-07 | " | 05:29 / 06:48 / 12:13 / 15:10 / 17:32 / 18:50 | | |
| 2026-12-14 | " | 05:33 / 06:53 / 12:16 / 15:12 / 17:34 / 18:53 | | |
| **2026-12-21** (solstice) | " | 05:37 / 06:57 / 12:20 / 15:15 / 17:37 / 18:56 | | |
| 2026-12-28 | " | 05:40 / 07:00 / 12:23 / 15:19 / 17:41 / 18:59 | | |
| 2026-12-31 | " | 05:41 / 07:01 / 12:25 / 15:21 / 17:43 / 19:01 | | |

Five or six spread dates are enough to detect a systematic offset. If any shows an error over
2 minutes, do the full month before concluding anything.

---

## 5. What is a human decision

**D-1. Does winter verification block the v1 release?**

The honest position: `.dubai` is verified for summer and early spring, its astronomy is sound
year-round, and winter is unverified against the authority. A reasonable release could go either way.

- **Block on it** — defensible for an app whose users will pray by these times, and it costs one
  screenshot.
- **Ship and verify after** — also defensible, given the engine-math cross-check already passed at
  the solstice and the error, if any, is most likely a minute or two.

**This is a religious-responsibility judgement, not an engineering one.** Engineering's input: the
cost of blocking is one screenshot and roughly an hour; the cost of being wrong is prayers offered a
few minutes early or late.

**D-2. If a systematic winter offset is found, what then?**

Two approaches, and the choice is not purely technical:

- **Seasonal adjustments** — make the per-prayer offsets vary by month. More accurate, and a real
  change to a calibrated engine that is currently verified against a full month of real data.
- **Leave it and document** — keep one year-round fit, state the winter residual honestly in the
  Calculation screen.

Rahmah already shows its method and adjustments openly in the Calculation screen, so option two is
not a cover-up. **Do not make this decision pre-emptively** — it only arises if Step 4 finds an
offset, and the actual numbers should drive it.

---

## 6. Scope note

Everything here concerns the **UAE/Dubai default only**. Per
`docs/PRODUCTION-CHECKLIST.md`, `.gulfRegion` and every other preset (MWL, ISNA, Karachi, Umm al-Qura
and the rest) are bare angle-based methods with no method-level adjustments and **no empirical check
of any kind, in any season**. They are offered as options, not defaults, and the Calculation screen
states each one's parameters plainly. Validating those is a separate exercise and is not part of
UAE-first v1.
