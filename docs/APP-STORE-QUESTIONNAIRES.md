# A9 — Age rating and content rights, answered

**Drafted 5 November 2026.** Every answer below is derived from the app's actual content, with the
file and line it comes from. Two answers were genuine judgement calls rather than mechanical reads. **Both were decided
on 5 November 2026** and are marked ✅ below, with the reasoning kept so the choice stays
auditable rather than just recorded.

Nothing in this document has been entered into App Store Connect. It exists so that when you open
the questionnaire you are confirming findings rather than researching them.

---

## 0. Where the question list came from, and what I could not verify

The category definitions quoted in §2 are Apple's own, from
[Age ratings values and definitions](https://developer.apple.com/help/app-store-connect/reference/age-ratings-values-and-definitions).
Apple does **not** publish the literal questionnaire wording anywhere I could reach, so the questions
below are phrased from those definitions. Expect the on-screen wording to differ; the substance
should not.

Three things you should confirm on screen rather than take from me:

| Claim | Source | Confidence |
|---|---|---|
| Tiers are now 4+, 9+, 13+, 16+, 18+; four new categories (In-app controls, Capabilities, Medical or wellness, Violence); deadline was 31 Jan 2026 | [Apple Developer News, 24 Jul 2025](https://developer.apple.com/news/?id=ks775ehf) | **High** — Apple primary source |
| Category definitions in §2 | Apple help page above | **High** — quoted verbatim |
| Two further questions arriving **16 November 2026** — real-world location sharing, and dating/romantic chat — with all apps required to answer by **12 January 2027** | Press only ([PPC Land](https://ppc.land/apple-forces-18-rating-on-dating-and-virtual-companion-apps-by-january-12/), [Digital Trends](https://www.digitaltrends.com/phones/apple-is-adding-new-app-store-age-ratings-for-dating-and-location-sharing-apps/)) | 🟡 **Medium — no Apple primary source found.** Treat the dates as indicative |

That last row matters for timing: if the new questions land on 16 November, a submission after that
date will ask them. Both answers for Rahmah are **No** (see §2.5), so it changes nothing substantive
— but it may re-open the questionnaire and require a re-save.

---

## 1. Recommendation up front

**Answer the questionnaire so Rahmah rates 4+, and do _not_ opt into the Kids Category.**
✅ **Confirmed 5 November 2026.**

The Kids Category is opt-in, and opting in would be a mistake here. Rahmah is a prayer companion for
adults that happens to contain a children's section — not a children's app. Opting in would impose
Kids Category rules on the **whole** app, including the rule that external links sit behind a
parental gate. Rahmah has one external link, the OpenStreetMap attribution required by ODbL
([OpenStreetMapAttribution.swift:14](Niyyah/Features/PrayerIntelligence/OpenStreetMapAttribution.swift:14)),
and it appears beside nearby-mosque results where a gate would be absurd. Staying out of the Kids
Category keeps that link compliant and costs nothing — the Family section's own gate is unaffected.

---

## 2. Age rating questionnaire

### 2.1 In-app controls

| Question | Answer | Evidence |
|---|---|---|
| **Parental Controls** — settings letting a parent monitor, manage or restrict a child's access, including content filtering, usage limits, or restrictions on purchases or communication | ✅ **Yes** | The Family section is off until a parent enables it; behind the gate are a daily limit (10/15/20/30/45 min or none, default 15), an age filter, a narration switch, and an optional rule that the shelf stays closed until a prayer is logged. [FamilyPreferences.swift](Niyyah/Core/Family/FamilyPreferences.swift) |
| **Age Assurance** — declared age range API, age estimation, or government-ID verification | ❌ **No** | `ParentGateView` is a spelled-out multiplication challenge — deliberate friction, not age verification, and the code says so. No age API is called. [ParentGateView.swift:1-15](Niyyah/Features/Family/ParentGateView.swift) |

Answering **Yes** to Parental Controls is accurate and is not a rating penalty — it describes a
protective feature.

### 2.2 Capabilities

| Question | Answer | Evidence |
|---|---|---|
| **Unrestricted Web Access** | ❌ **No** | No `WKWebView`, no `SFSafariViewController`. Exactly two outward navigations exist: `UIApplication.openSettingsURLString`, which opens iOS Settings rather than the web ([NotificationSettingsView.swift:96](Niyyah/Features/More/NotificationSettingsView.swift:96)), and one fixed `Link` to `openstreetmap.org/copyright` for required ODbL attribution. One fixed attribution link is not free browsing |
| **User-Generated Content** — *broad distribution* of user content | ❌ **No** | Prayer logs and reflections are written by the user but never leave the device. There is no account, no server and no sync. `JournalStore` persists to local SwiftData only |
| **Social Media** | ❌ **No** | No feed, no following, no discovery, no redistribution of anyone's content |
| **Social Media Disabled for Users Under 13** | *n/a* | Only applies if Social Media is Yes |
| **Messaging and Chat** | ❌ **No** | No user-to-user communication of any kind. `ShareLink` ("Share Rahmah", [MoreView.swift](Niyyah/Features/More/MoreView.swift)) hands a string to the iOS share sheet; that is the system's messaging, not the app's |
| **Advertising** | ❌ **No** | No ad SDK anywhere. The in-app Privacy screen states it, and the dependency list is empty of ad frameworks |

### 2.3 Medical or wellness

| Question | Answer | Evidence |
|---|---|---|
| **Medical or Treatment Information** — diagnoses, managing conditions, medication, emergency or treatment guidance | ❌ **No** | None present |
| **Health or Wellness Topics** — self-care or lifestyle recommendations such as calorie tracking, dieting advice or exercise recommendations | ✅ **No** — decided 5 Nov 2026 | See below |

✅ **Decided: No.** The reasoning, kept because the call was not obvious: Rahmah's Journey tab logs prayers and surfaces gentle observations
about patterns, and the More screen calls the setting "Prayer logging & patterns". Structurally that
is habit tracking. But Apple's definition is explicitly about *health and lifestyle* — calories,
dieting, exercise — and Rahmah offers no advice in any of those domains. Prayer is religious
practice, not self-care guidance, and the app is careful never to frame it as self-improvement: the
analytics are documented as *"Never a score to beat"*
([JourneyAnalytics.swift:14](Niyyah/Core/Journey/JourneyAnalytics.swift:14)), with no streaks and no
targets.

**Answered No.** The conservative alternative was available and nearly free — "Infrequent"
would not have pushed Rahmah above 4+ — so this was decided on accuracy rather than on
avoiding risk. Worth noting that this is the opposite reasoning to A5, where declaring was
chosen *because* it was correct either way. The difference: over-declaring a privacy label
still describes a data flow that genuinely happens, whereas declaring a wellness topic Rahmah
does not offer would simply be untrue.

### 2.4 Violence

| Question | Answer |
|---|---|
| **Cartoon or Fantasy Violence** | ❌ **No** |
| **Realistic Violence** | ✅ **No** — decided 5 Nov 2026 |
| **Prolonged Graphic or Sadistic Realistic Violence** | ❌ **No** |
| **Guns or Other Weapons** | ✅ **No** — decided 5 Nov 2026 |

**Bundled content is clean.** All five hadith concern intention, prayer, kindness and speech
(`NiyyahKit/Content/`). The 35 family clips cover prayer, Ramadan, Hajj and the Islamic calendar.
The nine Lottie animations are decorative — though note they are still **visually unreviewed**
(blocker B2), so this answer rests on their titles for those nine items.

✅ **Decided: No.** The judgement call was scripture, and the reasoning is kept here: Rahmah fetches the full Quran text and a Saheeh International
translation from `alquran.cloud` on demand ([QuranService.swift](Niyyah/Core/Quran/QuranService.swift)).
The Quran contains passages describing historical warfare. Two honest readings:

- **No** (recommended): Apple's descriptors target depictions — visual or interactive violence — not
  a sacred text presented for reading and recitation. Mainstream Quran readers on the App Store are
  rated 4+. The app depicts nothing; it renders typeset scripture.
- **Yes, infrequent**: the text is accessible in the app and does reference armed conflict.

**Answered No**, on the first reading: the app depicts nothing, it renders typeset scripture
fetched on demand. This also removes A9's dependency on A3, which was the only thing linking
them. The questionnaire stays editable until the build is submitted for review, so if the
content reviewer raises it unprompted the answer can still be revised.

### 2.5 The questions expected 16 November 2026

| Question | Answer | Evidence |
|---|---|---|
| Does the app let people **share their real-world location with others**? | ❌ **No** | Location never leaves the device except as a coordinate in a lookup to Overpass, Apple geocoding and MapKit routing. It is never shared with another *person* — there are no other people in Rahmah. Enumerated in `docs/PRIVACY-DISCLOSURE-ASSESSMENT.md` |
| Does the app offer **dating or romantic chat**, including with a virtual companion? | ❌ **No** | — |

Answering Yes to the first would force a higher minimum rating, so the distinction between *using*
location and *sharing* it matters. Rahmah only uses it.

### 2.6 Expected result

Every content descriptor is None, so **4+** is the expected rating in all regions. Parental Controls
is a capability declaration, not a content descriptor, and does not raise it.

---

## 3. Content rights declaration

App Store Connect asks whether the app contains, displays or accesses third-party content and
whether you hold the rights. **Rahmah's answer is yes, it contains third-party content**, and as of
4 November 2026 every item can be affirmed. This was not true a week ago — A1 and A2 were the two
that blocked it.

| Content | Rights basis | State |
|---|---|---|
| Quran text (Uthmani mushaf) — `alquran.cloud` | Free to use including commercially, with the source acknowledged; credited in-app | ✅ |
| Quran translation — Saheeh International via `alquran.cloud` | Attributed by translator name, as their terms require; credited in-app | ✅ |
| Recitation — Mishary Rashid Alafasy via `alquran.cloud` | Copyright remains with the reciter; credited in-app | ✅ |
| IndoPak script — `quran.com` | Used for the IndoPak reading option only; credited | ✅ |
| Adhkar — *Ḥiṣn al-Muslim* via an MIT-licensed dataset | MIT; each dua carries its Hisn al-Muslim number and hadith reference | ✅ |
| Hadith (5) | Each quoted with its exact source and grading, never paraphrased | ✅ |
| OpenStreetMap data | ODbL, attributed in-app. Nothing is stored or ingested, so share-alike is not triggered | ✅ |
| Lottie animations (9) | Lottie Simple License, recorded in `docs/family-content-credits.md` | ✅ |
| **Athan audio (2 recordings)** | **Signed Voice Recording Rights Assignment, 2 Nov 2026** — worldwide, exclusive, perpetual, irrevocable, royalty-free; mobile apps named explicitly; moral rights waived; warranted original with no third-party or AI audio, plus indemnity. Fee paid, which is the condition rights assign on | ✅ **A1 closed** |
| **Photographs (9 bundled)** | Unsplash License (free for commercial use, no attribution), recorded in two code comments. `ramadan_small_acts.jpg` — the only image containing a person — was **deleted**, because the Unsplash License grants no rights over identifiable people | ✅ **A2 closed** |

**One honesty note before you tick the box.** The photographs' Unsplash License claim rests on two
source-code comments, not on saved photo IDs, URLs or download receipts. That is a real provenance
record and `docs/family-content-credits.md` describes it in exactly those terms rather than
overstating it. Removing the one image with a person in it was what took the residual risk from
material to negligible. You are affirming a licence you believe applies, which is the normal
position — just know what it rests on.

---

## 4. What this leaves open

| | |
|---|---|
| **B2** | The nine Lottie animations are still visually unreviewed, and §2.4's "No" partly rests on their titles. Folds into A3 |
| **B3** | Now largely answered: the gate is the spelled-out-arithmetic pattern Apple's guidance expects, and nothing behind it is dangerous — no purchases, no links, no data sharing. Since §1 recommends staying out of the Kids Category, Apple's strict gate rule does not bind anyway |
| **A3** | No longer blocks A9 — the §2.4 scripture question was answered on 5 Nov 2026. Worth mentioning to the reviewer only if they raise it themselves |

---

## 5. Order to do this in

1. ~~Finish A3 first~~ — no longer a dependency; §2.4 was answered on 5 Nov 2026. A9 can be completed now.
2. Answer the age rating questions above in **App Information**. Expect **4+**.
3. Do **not** opt into the Kids Category.
4. Affirm content rights per §3.
5. If you submit on or after **16 November 2026**, expect the two extra questions in §2.5 — both No.
