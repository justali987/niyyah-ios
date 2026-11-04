# Rahmah — App Store copy

**Drafted 4 November 2026.** Closes blocker A8, which recorded that no description, subtitle or
keywords existed anywhere in the repository, in either locale.

**Two things to check before this is submitted:**

1. **The Arabic needs a native reader.** It is written as Arabic, not translated from the English —
   the two say the same things in different orders because they read better that way. But I am not
   a native speaker and marketing copy is exactly where that shows.
2. **Everything here must be checked against the final build.** Screenshots and copy should describe
   the build you actually submit, not this one.

### Claims deliberately avoided

`docs/PRODUCTION-CHECKLIST.md` records that neither "prayer times" nor "prayer-space finder" is an
unclaimed wedge — Muslim Pro, Athan Pro and IslamicFinder already advertise both. **Nothing below
says first, only, or best.** Where the copy is confident, it is about things that are verifiable:
the calculation method is stated openly in-app, and the absence of a server is a fact about the
binary rather than a promise.

No competitor name appears in the keywords. Apple rejects trademarked terms.

---

## 1. App name — 30 characters — **DECIDED**

> ### `Rahmah: Prayer Times & Qibla`
>
> **28 characters.** Chosen 5 November 2026.

The App Store Connect record currently reads **"Niyyah : Prayer Times & Qibla"**, which no longer
matches an app that installs as **Rahmah**. Apple's Guideline 2.3.7 requires the two to correspond,
so this was a rejection risk independent of taste. Renaming the record is the remaining action, and
it is yours — see blocker A6.

**"Rahmah" appears to be available.** Checked against Apple's own search API in the UAE, US and GB
stores: **zero exact matches** for "Rahmah". Nearby but distinct are `ArRahmah`, `ArRahmah Dua`,
`ArRahmah Duaa` (one Islamic institute) and `Rahma - رحمة`. Two caveats: App Store names are unique
globally and that API ranks rather than enumerates, so **App Store Connect refusing the name as you
type it is the only definitive check**; and availability is not findability.

### Why this one

- It is closest to the existing record, so the change reads as a rename rather than a new app.
- It keeps the two highest-volume search terms in the most heavily weighted field.
- **Qibla is under-served relative to demand** — competitors tend to lead with prayer times.

Rejected: *Rahmah: Muslim Prayer Times* (drops Qibla, a real feature with real volume);
*Rahmah — Prayer Times, Quran* (leads with the most competed-on part of the app); and bare *Rahmah*
(cleanest and apparently available, but the name field is weighted heavily in search, and
surrendering every term in it is a steep cost for a first release with no installed base).

## 2. Subtitle — 30 characters

Appears under the name in search results. It should add something the name does not.

| Option | Chars |
|---|---|
| `No account. No tracking. Calm.` | 30 |
| `Prayer times you can check` | 26 |
| `Private by design. No server.` | 29 |

**Recommended: `No account. No tracking. Calm.`** It states the differentiator that is actually
defensible, and "calm" sets the tone before anyone opens the app.

## 3. Keywords — 100 characters

Comma-separated, **no spaces after commas** (they count). Assumes the name contains "Prayer Times"
and "Qibla", so neither appears here.

```
azan,adhan,athan,salah,namaz,namaaz,quran,adhkar,dua,dhikr,hijri,ramadan,masjid,musalla,tasbih,fajr
```

**99 characters**, one spare.

**Checked against the chosen name and subtitle: no word appears in both.** Apple already indexes
"Rahmah", "Prayer", "Times" and "Qibla" from the name, so repeating any of them here would waste
characters — which is why `qibla` is deliberately absent.

`fajr` was added with the spare characters rather than `sunnah`, which would have run to 101. It
earns its place twice over: high search volume, and Fajr now has its own recitation in the app.

Transliteration variants are deliberate: people search *azan*, *adhan* and *athan* for the same
thing, and *namaz* and *namaaz* both appear. `musalla` is included because the prayer-space feature
is genuinely about finding one, and almost nobody competes on that word.

## 4. Promotional text — 170 characters

Editable **without a new app review**, so this is where seasonal messaging goes.

> Rahmah is quiet by design: no account, no tracking, nothing sent to a server we own. Prayer times
> you can check, and help finding somewhere to pray nearby.

**165 characters.**

**For Ramadan**, swap to:

> Ramadan in Rahmah: a daily card, a gentler pace, and prayer times you can check. No account, no
> tracking, nothing sent to a server we own.

**141 characters.**

## 5. Description — English

```
Rahmah is a prayer companion that tries to be calm.

No account. No sign-in. No analytics, no tracking, and no server of ours that your day is sent to. Your prayer log, your reflections and your settings stay on your phone.

PRAYER TIMES YOU CAN CHECK

Most apps ask you to trust their numbers. Rahmah shows its working: the calculation screen names the method, its angles, and every adjustment applied, so you can compare it against your local mosque rather than take it on faith.

The default for the UAE was fitted against a full month of published Dubai timings and matches the Islamic Affairs authority's own page to within a minute. Fourteen other methods are available, with the parameters of each stated plainly.

SOMEWHERE TO PRAY, WHEN YOU ARE OUT

Search for mosques and prayer rooms near you. Rahmah ranks them by real walking time rather than straight-line distance, then tells you whether there is time to get there before the prayer window closes.

It only ever shows what the map actually says. Where a place has no recorded name, you see "Mosque on" its street — never an invented one.

THE CALL TO PRAYER

A full adhan, recorded for Rahmah by Sayed Walid Rahimi. Fajr has its own recitation, as it should.

THE QURAN

The full mushaf with Saheeh International's translation and recited audio. Uthmani or IndoPak script, and a reader you can size to your eyes.

REMEMBRANCE

Morning and evening adhkar from Hisn al-Muslim, each with its Arabic, transliteration, translation and exact source. The ninety-nine Names. Hadith that always carry their citation — never a paraphrase passed off as scripture.

YOUR DAY, WITHOUT THE GUILT

Log prayers if it helps you. There are no streaks to break and no notifications that scold. Reflections are private and stay on the device.

FOR FAMILIES

Thirty-five short, narrated clips for children on wudu, prayer, Ramadan and Eid — in plain language, with a parental gate.

ON YOUR HOME SCREEN

Widgets, a Live Activity, and reminders before each prayer as well as at its time.

HONEST ABOUT WHAT IT CANNOT DO

Because there is no server, the Live Activity refreshes when you open the app, and the full adhan plays while Rahmah is open — otherwise you hear a short one through the notification. We would rather say so here than have you find out and think it broken.

Arabic and English. iPhone.
```

**Roughly 2,100 characters** — well inside the 4,000 limit, and short enough to be read.

### Why it is written this way

- **The privacy claim comes first and is concrete.** "No server of ours that your day is sent to" is
  checkable; "we respect your privacy" is not.
- **"Shows its working" is the honest version of an accuracy claim.** Rahmah cannot claim to be the
  most accurate. It can claim to be the one that tells you how it got the number, which is true and
  rarer.
- **The named reciter matters.** It signals a commissioned recording rather than a clip of unknown
  origin, which is now genuinely true of this app and was not six weeks ago.
- **The "honest about what it cannot do" section is unusual and should stay.** Those limitations are
  already stated inside the app for the same reason: a user who hits them without warning files a
  one-star review about a bug.

## 6. Description — Arabic

```
رحمة تطبيقٌ للصلاة يسعى أن يكون هادئًا.

بلا حساب، وبلا تسجيل دخول، وبلا تتبّع أو تحليلات، وبلا خادمٍ لنا تُرسَل إليه تفاصيل يومك. سجلّ صلواتك وخواطرك وإعداداتك تبقى على هاتفك وحده.

مواقيت يمكنك التحقق منها

أكثر التطبيقات تطلب منك الثقة بأرقامها. رحمة تعرض طريقة الحساب: الأسلوب المعتمد وزواياه وكل تعديل مُطبَّق، حتى تقارنها بمسجدك بدل أن تأخذها تسليمًا.

الإعداد الافتراضي لدولة الإمارات مبنيٌّ على شهر كامل من المواقيت المنشورة في دبي، ويطابق صفحة دائرة الشؤون الإسلامية في حدود دقيقة واحدة. وتتوفر أربع عشرة طريقة أخرى، مع بيان معايير كلٍّ منها بوضوح.

مكانٌ للصلاة حين تكون خارج البيت

ابحث عن المساجد ومصليات القريبة منك. ترتّبها رحمة بزمن المشي الفعلي لا بالمسافة المستقيمة، ثم تخبرك إن كان الوقت يكفي للوصول قبل خروج وقت الصلاة.

ولا تعرض إلا ما تذكره الخريطة فعلًا. فإن لم يكن للمكان اسمٌ مسجَّل، رأيت «مسجد في» شارعه، لا اسمًا مُختلَقًا.

الأذان

أذانٌ كامل، سجّله لرحمة السيد وليد رحيمي. ولفجرٍ أذانه الخاص، كما ينبغي.

القرآن الكريم

المصحف كاملًا مع ترجمة صحيح إنترناشونال وتلاوة مسموعة. رسم عثماني أو هندي، وقارئ تضبط حجم خطه كما يريحك.

الأذكار

أذكار الصباح والمساء من حصن المسلم، كلٌّ بنصه العربي ونطقه وترجمته ومصدره الدقيق. والأسماء الحسنى. وأحاديث لا تُذكر إلا بتخريجها — لا صياغة مُقاربة تُقدَّم على أنها نص.

يومك بلا تأنيب

سجّل صلواتك إن كان ذلك يعينك. لا سلاسل تنكسر، ولا تنبيهات تلوم. وخواطرك خاصة لا تغادر الجهاز.

للعائلة

خمسة وثلاثون مقطعًا قصيرًا مروياً للأطفال عن الوضوء والصلاة ورمضان والعيد — بلغة بسيطة، وخلف بوابة للوالدين.

على شاشتك

عناصر واجهة، ونشاط مباشر، وتذكير قبل كل صلاة وعند دخول وقتها.

صريحون فيما لا يستطيعه

لأنه بلا خادم، يتحدّث النشاط المباشر عند فتح التطبيق، ويُسمع الأذان كاملًا ما دام التطبيق مفتوحًا — وإلا سمعت أذانًا قصيرًا عبر الإشعار. نفضّل أن نقولها هنا على أن تكتشفها فتظنها عطلًا.

بالعربية والإنجليزية. للآيفون.
```

### Notes on the Arabic

- It is **written**, not translated. Sentence order differs from the English where Arabic reads
  better that way, and a few English turns of phrase were dropped rather than forced.
- **"رحمة"** is used as the app's name throughout. If the App Store listing name stays Latin-script
  "Rahmah", consider whether the Arabic description should introduce it once as
  *رحمة (Rahmah)* and then use the Arabic.
- **The reciter's name** is given as السيد وليد رحيمي. Confirm the spelling he prefers — the
  agreement signs him as "Sayed Walid Rahimi", and transliteration back into Arabic is a guess.
- **"مصليات"** in the prayer-space section should probably be **"المصليات"**. Flagged rather than
  silently corrected, because this is the kind of thing the native read should catch and I would
  rather not hide a known doubt inside a block of text.

## 7. What's New — first release

```
First release.
```

Apple accepts this for a 1.0 and it is more honest than inventing a changelog.

---

## Submission checklist for these fields

- [x] App name decided — `Rahmah: Prayer Times & Qibla`
- [ ] ASC record renamed to match (blocker A6)
- [x] Keyword list checked against the name — no collisions
- [ ] Arabic read by a native speaker, including the two flagged items above
- [ ] Reciter's name confirmed in Arabic script
- [ ] Copy checked against the build actually being submitted
- [ ] Promotional text set (swap to the Ramadan variant when the month approaches)
