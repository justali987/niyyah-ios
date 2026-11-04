import io, json, sys

data = json.load(io.open(sys.argv[1], encoding='utf-8'))
out = []
w = out.append

def esc(t):
    return (t or '').replace('|', '\\|').strip()

w("""# Rahmah — Islamic Content Review Pack

**For a qualified reviewer.** An imam, a student of knowledge, or someone with recognised training
in ʿaqīdah and ḥadīth sciences.

**Prepared 4 November 2026.** Every word below is reproduced automatically from the app's source
code, not retyped — so what you read here is exactly what a user sees, character for character.

---

## What is being asked

Rahmah is an iPhone prayer companion preparing for its first public release. It ships a **fixed,
finite** body of religious content: no AI generates anything at runtime, no user can add content,
and there is no remote feed that could change after you review it.

**So everything a user can ever see is in this document.** Nothing is sampled or summarised.

| Section | Items |
|---|---|
| 1. Adhkar | 50 |
| 2. Hadith | 5 |
| 3. The 99 Divine Names | 99 |
| 4. Family clips for children | 35 clips, 161 screens |
| 5. Prayer times and calculation | 5 questions |
| 6. Wording and framing | 5 questions |

## How to mark it up

Against any item, write one of:

- **OK** — approved as it stands
- **FIX** — approved with a correction, and write the correction
- **REMOVE** — must not ship

**Anything marked REMOVE can be deleted without breaking the app.** Every content pool degrades to
a shorter pool, so there is no pressure to approve something marginal to keep a feature working.
Please say remove when you mean remove.

## What has already been checked, so you need not

These are engineering facts, verified in the code. They are not religious judgements.

| | |
|---|---|
| No AI generates religious content | Verified — no generation anywhere in the app |
| No user-generated religious content | Verified — no such feature exists |
| Religious text is never machine-translated | Verified — the adhkar are stored as plain strings specifically so they cannot be routed through the app's translation system |
| Every hadith carries a citation | Verified structurally — the field cannot be empty |
| Quran text is never modified | Verified — fetched and displayed, never transformed |
| Content can be removed without code changes | Verified |

**The one thing engineering cannot check is whether any of it is correct.** That is this review.

---
""")

# ---------------- 1. ADHKAR ----------------
w("""# 1. Adhkar — 50 entries

**Source as recorded in the app:** *Ḥiṣn al-Muslim* (Fortress of the Muslim) by Saʿīd bin ʿAlī bin
Wahf al-Qaḥṭānī, taken from the `Morning-And-Evening-Adhkar-DB` dataset (MIT licence). The Arabic,
transliteration and English are reproduced **verbatim** from that dataset. Nobody on this project
wrote or edited them.

**What that means for you:** the dataset is third-party and was never verified character-by-character
by anyone here. Where the Arabic matters, please check it against a printed *Ḥiṣn al-Muslim*.

The dataset marks each dhikr morning, evening, or both. The **16 said at both times appear in both
lists**, so each list reads straight through as one complete sitting. That is why 26 + 24 is 50
entries but not 50 distinct supplications.

### Questions for this section

- [ ] Is *Ḥiṣn al-Muslim* an acceptable source for this audience?
- [ ] Spot-check 8–10 entries' Arabic against a printed copy
- [ ] Are the English translations acceptable, or do any mislead?
- [ ] Is the transliteration scheme consistent and usable?
- [ ] Is each entry correctly placed in morning vs evening?
- [ ] Does any entry state a repetition count wrongly, or omit one?
- [ ] Does anything read as an obligation where it is in fact recommended?

---
""")

for label, key in (("Morning", "morning"), ("Evening", "evening")):
    w(f"\n## 1.{1 if key=='morning' else 2} {label} adhkar — {len(data['adhkar'][key])} entries\n")
    for n, d in enumerate(data['adhkar'][key], 1):
        w(f"\n### {label[0]}{n}. `{d.get('id','')}`\n")
        rc = d.get('repeatCount')
        if rc and rc.strip() not in ('1', ''):
            w(f"**Recited {rc.strip()} times.**\n")
        w(f"\n**Arabic**\n\n> {esc(d.get('arabic'))}\n")
        w(f"\n**Transliteration** — {esc(d.get('transliteration'))}\n")
        w(f"\n**Translation** — {esc(d.get('translation'))}\n")
        w(f"\n**Citation** — {esc(d.get('citation'))}\n")
        v = d.get('virtue')
        if v and v.strip() not in ('nil', ''):
            w(f"\n**Reported virtue** — {esc(v)}\n")
        w("\n*Verdict:* ________________\n")
    w("\n---\n")

# ---------------- 2. HADITH ----------------
w(f"""
# 2. Hadith — {len(data['hadith'])} entries

**This is the highest-risk section in the app.** A misattributed hadith is a serious error, and five
is few enough to verify completely.

The code states every entry was checked against sunnah.com before being added, and instructs that a
citation must never be invented or paraphrased. Please verify that independently.

These appear as cards in the app and as plain text in the home-screen widget.

### Questions for this section

- [ ] Verify all 5 citations — collection, number and narrator — against a printed collection
- [ ] Is each Arabic text complete and correctly vocalised, with no truncation that changes meaning?
- [ ] Is each English translation faithful?
- [ ] Is each hadith's grading correctly implied by its citation?
- [ ] Is each appropriate to where it appears? Two are shown specifically when a prayer is approaching
- [ ] **Engineering question for you:** the translations and citations are currently stored in a form
      that *could* be machine-translated by a future change, unlike the adhkar which are deliberately
      protected from that. They are not translated today. Should they be given the same protection?

---
""")
for n, h in enumerate(data['hadith'], 1):
    w(f"\n### H{n}. `{h.get('id','')}`\n")
    w(f"\n**Arabic**\n\n> {esc(h.get('arabic'))}\n")
    w(f"\n**Translation** — {esc(h.get('translation'))}\n")
    w(f"\n**Citation** — {esc(h.get('citation'))}\n")
    w("\n*Verdict:* ________________\n")
w("\n---\n")

# ---------------- 3. DIVINE NAMES ----------------
w(f"""
# 3. The 99 Divine Names — {len(data['names'])} entries

**The app already records an honest caveat about this list, reproduced here so you can judge it:**

> The *general* hadith — "Allah has ninety-nine names, one hundred minus one; whoever enumerates them
> will enter Paradise" — is authentic and agreed upon (Ṣaḥīḥ al-Bukhārī 2736, Ṣaḥīḥ Muslim 2677). The
> specific *enumerated list* of which 99 names comes from a separate narration (Jāmiʿ at-Tirmidhī
> 3507) that Tirmidhī himself, and Dār al-Salām's grading on sunnah.com, mark as **ḍaʿīf (weak)** for
> the naming portion specifically — even though it is the list traditionally recited and printed
> across the Muslim world. "Allah" is counted as the first of the 99, which is why the list starts
> there rather than at Ar-Raḥmān.

### Questions for this section

- [ ] Is that caveat accurate, and is shipping the Tirmidhī enumeration acceptable on that basis?
- [ ] **Are the English meanings theologically sound?** This is the second-highest-risk item in the
      app — a careless rendering of a Divine Name is an ʿaqīdah problem, not a translation problem
- [ ] Is each Arabic form correct and correctly vocalised?
- [ ] Is there any adab concern with how the Names are displayed?

| # | Arabic | Transliteration | Meaning as shipped | Verdict |
|---|---|---|---|---|
""")
for nm in data['names']:
    w(f"| {esc(nm.get('id'))} | {esc(nm.get('arabic'))} | {esc(nm.get('transliteration'))} | {esc(nm.get('meaning'))} | |\n")
w("\n---\n")

# ---------------- 4. FAMILY ----------------
total_steps = sum(len(c['_steps']) for c in data['clips'])
w(f"""
# 4. Family clips — {len(data['clips'])} clips, {total_steps} screens

**This is the highest-consequence section.** It teaches children, **in Rahmah's own words**, without
a scholarly source behind each sentence. Everything in Sections 1–3 is quoted from a source; this is
not.

Each clip is a short sequence of screens. A child sees one line at a time with a simple illustration.

### Questions for this section

- [ ] **Read all 35 clips in full.** Is every statement about Islam correct?
- [ ] Does anything state a disputed position as settled?
- [ ] Does anything oversimplify to the point of being wrong?
- [ ] Is the tone right for children without being doctrinally loose?
- [ ] Any depiction concern — the Prophet ﷺ, companions and angels must not be depicted
- [ ] Does anything imply a child must do something not in fact obligatory for them?
- [ ] **Are the duʿāʾ and dhikr quoted inside clips sourced, or are they Rahmah's paraphrase?** If any
      are paraphrased, that is a finding — please flag it

---
""")
for n, c in enumerate(data['clips'], 1):
    band = esc(c.get('ageBand', '')).lstrip('.')
    series = esc(c.get('series', '')).lstrip('.')
    w(f"\n### C{n}. {esc(c.get('title'))}\n")
    w(f"\n*`{esc(c.get('id'))}` — series: {series} — age band: {band}*\n\n")
    for s in c['_steps']:
        cap = esc(s.get('caption'))
        ar = s.get('arabic')
        line = f"{int(s.get('_index', 0)) + 1}. {cap}"
        if ar and ar.strip() not in ('nil', ''):
            line += f"  \n    **Arabic shown:** {esc(ar)}"
        w(line + "\n")
    w("\n*Verdict:* ________________\n")
w("\n---\n")

# ---------------- 5 & 6 ----------------
w("""
# 5. Prayer times and calculation

The religious questions only. Accuracy evidence is a separate engineering document.

The app's default method for the UAE is Fajr 18.2°, Isha 18.2°, with per-prayer adjustments
(Sunrise −3, Dhuhr +3, Asr +1, Maghrib +3, Isha −1 minutes). It was fitted against a full month of
real Dubai timings and matches the Dubai Islamic Affairs authority's own published page to within a
minute. Other methods are offered as options, never as defaults.

- [ ] **5.1** Is 18.2°/18.2° with those adjustments the right default for the UAE?
- [ ] **5.2** Is offering a madhhab choice for Asr (standard vs Hanafi) presented correctly, without
      implying one is more correct?
- [ ] **5.3** Is "middle of the night" the right high-latitude rule default?
- [ ] **5.4** Is the Calculation screen's explanation of each method accurate and non-ranking?
- [ ] **5.5** Sunrise is treated as a **time marker, not a prayer** — it is excluded from the athan,
      from prayer logging, and from "which prayer is next". Is that right?

*Notes:* ________________

---

# 6. Wording and framing

- [ ] **6.1** Does any screen imply Rahmah has religious authority it does not have?
- [ ] **6.2** Does any reminder or streak create guilt about missed prayers? The stated design intent
      is calm, not pressure — does it read that way?
- [ ] **6.3** Is "Rahmah" an appropriate name for this app?
- [ ] **6.4** Are Arabic terms (musalla, jamāʿah, adhān) used correctly and consistently?
- [ ] **6.5** The app suggests *where* to pray nearby and *whether there is time* to reach it before
      the window closes. Is that framing appropriate, given it is a practical and not a religious
      judgement?

*Notes:* ________________

---

# Sign-off

| | |
|---|---|
| Reviewer name | |
| Qualifications | |
| Date | |
| Sections approved | |
| Items marked FIX | |
| Items marked REMOVE | |
| **Approved for public release?** | |

**No engineering approval substitutes for this signature.** Until it exists, the project treats
Islamic content review as an open release blocker.

If anything here is wrong, please say so plainly. Nothing in this app is more important than being
correct, and there is no deadline worth shipping an error for.
""")

io.open(sys.argv[2], 'w', encoding='utf-8').write(''.join(out))
print("written:", sys.argv[2])
