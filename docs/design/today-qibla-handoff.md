# Handoff: Niyyah — Today & Qibla redesign

## Overview
Two redesigns of the Niyyah **Today** screen and one tightened **Qibla** screen, for an existing iOS prayer & Quran companion app. The goal of the redesign is *calm and uncluttered* for a whole-family audience that includes elders: the Today screen answers exactly one question — what is the next prayer and how long do I have — and everything else is one tap away.

There are three deliverables, referenced throughout by id:

- **1a — Today, corrected.** The shipping layout with five specific defects fixed. Lowest-risk change.
- **1b — Today, one glance.** A restructure: the brand's eight-point star becomes the countdown dial, the five prayers collapse into a single band, one card remains.
- **1c — Qibla, tightened.** Layout and hierarchy corrections to the existing Qibla screen.

1a and 1b are alternatives — ship one, not both.

## About the Design Files
The files in this bundle are **design references created in HTML**. They are prototypes showing intended look and behaviour — they are **not production code to copy**. The task is to **recreate these designs in the target codebase's existing environment** (this is an iOS app, so most likely SwiftUI or UIKit) using its established patterns, components and libraries. Do not embed the HTML in a web view.

The HTML is a flat, static canvas: three phone-sized frames (390 × 844) sitting side by side on a review board, with annotation text around them. Only the content inside each `.ph` element is the design; the surrounding `.dv-*` chrome is review scaffolding and must not be implemented.

## Fidelity
**High-fidelity.** Colors, type sizes, weights, spacing, radii and copy are final and exact — the values in the Design Tokens section below are the specification. Recreate pixel-accurately using the app's existing components. Iconography is drawn as inline SVG in the prototype purely as a stand-in; use SF Symbols (or the app's existing icon set) at equivalent optical sizes.

The prototype is **light mode only**. Dark mode has not been designed yet; do not invent it — flag it back to design.

---

## Problems this redesign fixes

These are the defects in the current Today screen that motivated the work. Each is addressed in both 1a and 1b.

1. **The countdown read as a clock.** The current screen shows `13:04` directly above `at 8:33 PM`. Two colon-separated numbers stacked together are genuinely ambiguous — one is a duration, one is a wall-clock time. **Fix:** the countdown is always rendered with unit labels (`1 h 04 m`) and never in `HH:MM` form.
2. **The prayer list was clipped.** Maghrib and its "Now" label sat underneath the floating tab bar, and Isha never appeared at all. The one screen whose job is to show five prayers did not show five prayers. **Fix:** the scroll content reserves 100px of bottom padding so the last row always clears the tab bar, and the list is sized so all five rows fit within the first viewport.
3. **Two cards competed for "next prayer".** The countdown card and the "Prepare" card both claimed the top of the screen with equal visual weight. **Fix:** in 1a Prepare is demoted from a surface card to a single inline row; in 1b it is the only card on the screen.
4. **Log targets were too small.** The per-prayer log circles were roughly 24px. **Fix:** every log control has a 44 × 44pt hit area (the glyph inside stays 22px).
5. **Two prayers claimed the present.** Isha was badged "next" while Maghrib was simultaneously labelled "Now". **Fix:** exactly one prayer carries the NEXT badge. See State Management — the state machine needs one unambiguous present.

---

## Screens / Views

### 1a — Today, corrected

**Purpose:** the app's home. Tells the user the next prayer and the time remaining, lets them log each of the five daily prayers, and offers one gentle preparation prompt.

**Layout:** single vertical scroll. Screen ground `#f2efe9`. Content inset 20px left/right; several elements add 4px of extra inset to align optically with card padding. Order top to bottom:

1. **Status bar** — 14px top padding, 24px sides, time at 14px/600 left, indicators right. (System status bar in the real app.)
2. **Header row** — 20px below status bar. Left: date "Sunday, 26 July" at 24px/700, letter-spacing −0.02em; below it "12 Safar 1448 AH" at 14px/400 in `rgba(18,21,26,.5)`, 3px gap. Right: a location pill — white `#fdfcfa`, fully rounded, 8px × 13px padding, shadow `0 1px 2px rgba(18,21,26,.06)`, containing a 14px navigation glyph in navy and the city name at 14px/600, 5px gap.
3. **Countdown card** — 16px below header. Background `linear-gradient(160deg,#e9ebf0,#e3e6ee)`, radius 22px, padding 18px 20px 16px, `overflow: hidden`. A decorative eight-point star (two 116px rounded squares, one rotated 45°, fill `#d3d8e3`, opacity 0.34) bleeds off the top-right corner at `right: −24px; top: −18px`.
   - Kicker row: 15px moon glyph in navy + "NEXT PRAYER" at 12px/700, letter-spacing 0.09em, `rgba(18,21,26,.55)`, 7px gap.
   - Main row, 10px below, baseline-aligned ends: left is the prayer name at 30px/700 (letter-spacing −0.02em) with its time "8:33 PM" at 15px/400 `rgba(18,21,26,.55)` 6px below. Right is the countdown at 38px/700 in navy `#24457a`, letter-spacing −0.03em, with the unit letters ("h", "m") set at 21px/600 inline; "from now" sits 5px below at 13px/400 `rgba(18,21,26,.45)`.
   - Progress bar 15px below: 5px tall, fully rounded, track `rgba(18,21,26,.12)`, fill navy. Represents elapsed time between the previous and next prayer.
   - Below it, 7px gap, the two bounding prayers at 12px/400 `rgba(18,21,26,.45)`, space-between: "Maghrib 7:11" / "Isha 8:33".
4. **Prepare line** — 16px below the card, 4px side inset, three items in a row with 11px gaps: a 28px sage circle `#e3ede7` holding a 15px four-point-star glyph in `#2e7d5b`; the prompt copy at 15px/400 `rgba(18,21,26,.7)` taking remaining width; the action "Begin" at 14px/600 in `#2e7d5b`. **This is a row, not a card** — that is the point of the fix.
5. **Prayer list** — 18px below. Section label "Today's prayers" at 15px/600 `rgba(18,21,26,.45)`, 4px inset, 8px below it the list surface: white `#fdfcfa`, radius 18px, shadow `0 1px 2px rgba(18,21,26,.05)`, 2px vertical padding. Five rows, each 56px tall with 14px side padding and 12px internal gaps:
   - 32px circular badge, fill `#eceef3` (navy tint `#dde3ef` for the next prayer), holding a 16px navy glyph specific to that prayer.
   - Prayer name at 17px/400, filling remaining width. Past prayers drop to `rgba(18,21,26,.5)`; upcoming are full `#12151a`; the next prayer is 17px/600 and carries a NEXT badge — 11px/600, letter-spacing 0.05em, navy on `#dde3ef`, fully rounded, 3px × 8px padding, 8px after the name.
   - Time at 17px, matching the name's color and weight.
   - Log control: 44 × 44 hit area with −8px right margin so the 22px glyph sits optically at the edge. Logged = filled check-in-circle in sage `#2e7d5b`; unlogged = empty circle stroked `rgba(18,21,26,.3)`. Stroke width 2.4.
   - Rows are separated by a 1px `rgba(18,21,26,.07)` rule inset 58px from the left so it starts at the text, not under the badge.
6. **Bottom spacer** — 100px, so the last row clears the floating tab bar.

**Sample content used:** Fajr 4:17 AM (logged), Dhuhr 12:29 PM (logged), Asr 3:53 PM (logged), Maghrib 7:11 PM (unlogged), Isha 8:33 PM (unlogged, NEXT). Location Dubai. Prepare copy: "Wind down. A calm close to the day."

### 1b — Today, one glance

**Purpose:** same as 1a; a more opinionated restructure that trades the list for a single dial and a compact band.

**Layout:**

1. **Status bar** as above.
2. **Meta row** — 24px below, center-aligned baseline: left "Sunday, 26 July · 12 Safar 1448" at 14px/400 `rgba(18,21,26,.5)`; right the city at 14px/600 navy with a 13px navigation glyph, 5px gap, no pill.
3. **Dial** — a 290px-tall centred stage, 20px below the meta row.
   - The brand's eight-point star, 238px, drawn as two 2px-stroked rounded squares (radius 36px) in `#d5dae4`, one rotated 45°, whole group at 0.55 opacity.
   - Inside it a 188px white circle `#fdfcfa` with shadow `0 2px 12px rgba(18,21,26,.07)`.
   - A 14px navy dot with a 6px `rgba(36,69,122,.14)` halo rides the star's perimeter to indicate progress through the current interval — at rest for this mock it sits at `top: 40px; right: 62px`. In implementation it should travel the perimeter as the interval elapses.
   - Centred stack: "NEXT PRAYER" 11px/700 letter-spacing 0.11em `rgba(18,21,26,.45)`; prayer name 34px/700 letter-spacing −0.02em, 7px below; countdown "1 h 04 m" 24px/700 navy, 11px below; "at 8:33 PM" 13px/400 `rgba(18,21,26,.45)`, 6px below.
4. **Prayer band** — five equal 66px columns, space-between, directly below the dial. Each column: name 13px, time 15px/600, then an 8px status dot — solid sage for logged, 2px-stroked `rgba(18,21,26,.28)` outline for upcoming, 2px navy outline for the next prayer. Past prayers use `rgba(18,21,26,.45)` throughout. The **next** prayer's column gets a white `#fdfcfa` card behind it: radius 16px, 8px vertical padding, shadow `0 1px 2px rgba(18,21,26,.05)`, and its text turns navy.
5. **Prepare card** — the only card on the screen. 26px below the band, white surface, radius 18px, padding 16px 18px, 13px internal gap:
   - Row: 32px sage circle with star glyph; a two-line block ("Prepare for Isha" 16px/600, subcopy 14px/400 `rgba(18,21,26,.5)` 2px below); duration "13m" at 13px/600 sage.
   - Below it a 50px fully-rounded sage button `#e3ede7`, centred, with an 18px moon glyph and "Begin a quiet moment" at 16px/600 in `#2e7d5b`, 9px gap.
6. **Bottom spacer** — 100px.

### 1c — Qibla, tightened

**Purpose:** show the direction of prayer, with enough confidence signals that the user trusts the reading.

**Layout:**

1. **Status bar** as above.
2. **Title row** — 24px below, 4px inset, space-between: "Qibla" at 34px/700 letter-spacing −0.03em; and the accuracy state as a **pill, not a full-width banner** — sage `#e3ede7` background, fully rounded, 7px × 13px padding, 14px check glyph + "Good accuracy" at 13px/600 in `#2e7d5b`, 6px gap.
3. **Compass** — 300px centred stage, 12px below.
   - 276px white circle `#fdfcfa`, shadow `0 1px 3px rgba(18,21,26,.06)`, ringed with a 1px `rgba(18,21,26,.1)` border; inside it a 208px 1px-dashed `rgba(18,21,26,.13)` ring.
   - A navy triangular north pointer (6px half-width, 9px tall) at the top of the stage; cardinal letters N/E/S/W at 13px/600 `rgba(18,21,26,.4)`, inset 34px from each edge of the stage.
   - The qibla needle: a 112px × 5px fully-rounded navy bar rotated to the bearing about its left end (origin `0 50%`), with the eight-point star mark (34px, two navy rounded squares, one rotated 45°) at its far end.
   - Centre hub: 16px navy circle with a 4px `#fdfcfa` ring.
   - Readout at the bottom of the stage (44px up): bearing "258°" at 30px/700 navy letter-spacing −0.02em, and beneath it a plain-language nudge — "turn slightly left" — at 13px/400 `rgba(18,21,26,.45)`, 4px gap.
4. **Stat pair** — 8px below, two equal white surfaces with 10px gap, each radius 18px, padding 14px 16px: label 13px/400 `rgba(18,21,26,.5)`, value 20px/700 3px below. "From north / 258°" and "To Makkah / 1,627 km".
5. **Map** — 10px below, 124px tall, radius 18px. In the prototype this is a hatched placeholder; implement as a real map snapshot (MKMapView / MapKit) showing the user's position and the great-circle qibla line, corners clipped to the same radius.
6. **Hint line** — 12px below, 4px inset, 8px gap: 14px info glyph in `rgba(18,21,26,.4)` and "Lay the phone flat for a steadier reading." at 13px/400 `rgba(18,21,26,.45)`.
7. **Bottom spacer** — 100px.

### Tab bar (all three screens)

A floating pill, not a system tab bar. Positioned `left: 16, right: 16, bottom: 14`, 66px tall, background `rgba(250,248,244,.96)`, fully rounded, shadow `0 6px 22px rgba(18,21,26,.14)`, items distributed space-around with 8px horizontal padding.

Each item is a vertical stack, 4px gap, 7px × 14px padding, minimum width 66px, fully rounded: a 26px circle containing a 15px white glyph, then the label at 11px/600 `#12151a`.

- **Inactive:** circle `#12151a`, no background behind the item.
- **Active:** circle `#24457a` (navy), and the item itself gets a `#ece8e1` fully-rounded background.

Four destinations: Today, Qibla, Journey, More.

---

## Interactions & Behavior

- **Countdown** ticks once per minute (not per second — this is a calm app; a seconds counter creates urgency). Format `H h MM m` above an hour, `MM m` below it, and `less than a minute` in the final minute. Never `HH:MM`.
- **Progress bar / dial dot** interpolate linearly between the previous prayer's time and the next prayer's time. In 1b the dot travels the star's perimeter over the same interval.
- **Log control** toggles on tap: empty circle → sage check. Should animate in ~200ms with a spring and fire a light haptic. Tapping again un-logs. This is the only destructive-ish action on the screen; no confirmation, but it must be reversible.
- **Prayer row tap** (outside the log control) opens that prayer's detail. **Prepare / Begin** opens the preparation flow. **Location pill** opens location settings. All navigation is a standard push.
- **Rollover:** when a prayer's time passes, the NEXT badge and the countdown move to the following prayer, and the elapsed prayer's name drops to the muted color. Crossing Isha rolls over to tomorrow's Fajr and the date header advances.
- **Qibla needle** follows the device heading continuously with smoothing — damp the raw compass signal, don't render it raw. The nudge copy derives from the delta between device heading and qibla bearing: within ~5° "you're facing the qibla", otherwise "turn slightly left/right" (under ~30°) or "turn left/right" (beyond).
- **Accuracy pill** has three states: sage "Good accuracy"; a warning tint for "Calibrate — move your phone in a figure of eight"; and a muted state when heading is unavailable, where the needle should be visibly disabled rather than pointing somewhere wrong.
- **Reduce Motion:** the dial dot and needle should snap rather than animate.
- **Dynamic Type:** the design is drawn at the default size. Rows must grow vertically rather than truncate; the 44pt log target is a floor, not a fixed size.

## State Management

- `prayerTimes: [Prayer]` for the current day — name, time, logged flag — recomputed on date rollover, location change, or calculation-method change.
- `nextPrayerIndex` — derived, never stored independently. **There must be exactly one present prayer.** The current build badges Isha as next while labelling Maghrib "Now"; pick one rule (recommended: the next prayer is the first whose time is in the future; the *current* prayer window is a separate concept and should not also be labelled on this screen) and derive both the badge and the countdown from it.
- `timeRemaining` — derived from `nextPrayer.time − now`, refreshed on a minute timer that is invalidated on background and recomputed on foreground.
- `intervalProgress` — `(now − previousPrayer.time) / (nextPrayer.time − previousPrayer.time)`, clamped 0–1.
- `logState: [PrayerID: Bool]` — persisted, and the source for the Journey tab's history.
- `location` (city name + coordinates) and `calculationMethod` — both affect `prayerTimes`.
- Qibla: `deviceHeading` (smoothed), `qiblaBearing` (computed great-circle bearing from coordinates to Makkah), `headingAccuracy` driving the pill's three states.

## Design Tokens

**Color**

| Token | Hex | Use |
| --- | --- | --- |
| Ground | `#f2efe9` | screen background |
| Surface | `#fdfcfa` | cards, list surfaces, pills |
| Tab bar | `rgba(250,248,244,.96)` | floating bar |
| Tab active bg | `#ece8e1` | active tab item |
| Text | `#12151a` | primary text, inactive tab icon circles |
| Text secondary | `rgba(18,21,26,.5)` | past prayers, sublabels |
| Text tertiary | `rgba(18,21,26,.45)` | captions, section labels |
| Divider | `rgba(18,21,26,.07)` | row rules |
| Navy | `#24457a` | countdown, values, active tab, needle |
| Navy tint | `#dde3ef` | next-prayer badge + badge circle |
| Navy tint (subtle) | `#eceef3` | prayer row badge circles |
| Countdown card | `linear-gradient(160deg,#e9ebf0,#e3e6ee)` | 1a hero |
| Star decoration | `#d3d8e3` @ 34% / `#d5dae4` stroke | brand mark |
| Sage | `#2e7d5b` | encouraging states, logged, accuracy |
| Sage tint | `#e3ede7` | sage fills and buttons |

**Type** — SF Pro throughout. 34/700 large title · 30/700 hero · 24/700 date · 20/700 stat value · 17/400 and 17/600 list rows · 16/600 card title · 15/400 body · 15/600 section label · 14/400 and 14/600 meta · 13/400 caption · 13/600 small label · 12/700 kicker (0.09em) · 11/700 micro kicker (0.11em) · 11/600 tab label and badge. Negative tracking (−0.02em to −0.03em) on everything 24px and up.

**Spacing** — 4 / 6 / 8 / 10 / 12 / 14 / 16 / 18 / 20 / 22 / 24 / 26px, plus the 100px bottom reserve for the tab bar. Screen inset 20px, with 4px extra optical inset on headers and non-card rows.

**Radius** — 16px (band card) · 18px (surfaces, map) · 22px (countdown card) · 36px (star squares in 1b) · 999px (pills, buttons, tab bar, dots).

**Shadow** — `0 1px 2px rgba(18,21,26,.05)` surfaces · `0 1px 2px rgba(18,21,26,.06)` location pill · `0 1px 3px rgba(18,21,26,.06)` compass face · `0 2px 12px rgba(18,21,26,.07)` dial face · `0 6px 22px rgba(18,21,26,.14)` tab bar.

**Hit targets** — 44 × 44 minimum for every control; tab items 66px wide minimum.

## Assets

- **The eight-point star** is the existing Niyyah brand mark and should come from the app's asset catalogue, not be redrawn. It appears three times: as a decorative bleed in 1a's countdown card, as the countdown dial in 1b, and as the needle tip in 1c.
- **All other icons** are inline SVG stand-ins in the prototype. Replace with SF Symbols or the app's existing icon set: sunrise (Fajr), sun (Dhuhr), sun-dim (Asr), sunset (Maghrib), moon (Isha and the "next prayer" kicker), navigation arrow (location), sparkle/star (Prepare), check-in-circle and empty circle (log states), compass (Qibla tab), book (Journey tab), ellipsis (More tab), info (Qibla hint).
- **No photography** is used.
- **The map** in 1c is a placeholder; source it from MapKit at runtime.

## Files

- `Niyyah Redesign.dc.html` — the design reference. Open it in a browser; the three frames sit side by side, each 390 × 844. Anchors `#1a`, `#1b`, `#1c` jump to each option. Ignore all `.dv-*` classes (review-board chrome) and the annotation text — only the content inside each `.ph` element is the design.
- `support.js` — the runtime that renders the HTML file. Not part of the design; not to be ported.
- `screens/1a-today-corrected.png`, `screens/1b-today-one-glance.png`, `screens/1c-qibla-tightened.png` — each frame captured at 2× (780 × 1688). Use them for quick reference; the HTML is authoritative for exact values.

## Open questions for design

1. **Dark mode has not been designed.** The app is used before dawn and at night, so this matters — do not improvise it.
2. **1a vs 1b is undecided.** 1a is the low-risk correction; 1b is the restructure. Build one.
3. **The "Now" vs "next" state rule** needs a product decision before implementation — see State Management.
4. Only Today and Qibla are covered here. Journey, More, and the remaining screens have not been redesigned.
