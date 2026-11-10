# Rahmah — Islamic Content Review Pack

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
# 1. Adhkar — 50 entries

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

## 1.1 Morning adhkar — 26 entries

### M1. `morning.1`

**Arabic**

> الْحَمْدُ لِلَّهِ وَحْدَهُ، وَالصَّلاَةُ وَالسَّلاَمُ عَلَى مَنْ لاَ نَبِيَّ بَعْدَهُ

**Transliteration** — Alḥamdulillahi waḥdah waṣ-ṣalatu was-salam `alā man lā nabiyya ba`dah.

**Translation** — All praise is due to Allah alone, and peace and blessings be upon him after whom there is no other Prophet.

**Citation** — Anas (RA) said that he heard the Prophet (ﷺ) say: "That I sit with people remembering Almighty Allah from the morning (Fajr) prayer until sunrise is more beloved to me than freeing four slaves from among the Children of Isma'il. That I sit with people remembering Allah from the afternoon ('Asr) prayer, until the sun sets, is more beloved to me than freeing four slaves from among the Children of Isma'il."This was reported by Abu Dawud (No. 3667). Al-Albani graded it good in Sahih Abu Dawud 2/698.

**Reported virtue** — The recommendation to begin supplication with praise to Allah the Exalted and extolling Him, followed by prayers upon the Messenger of Allah ﷺ.

*Verdict:* ________________

### M2. `morning.2`

**Arabic**

> أَعُوذُ بِاللَّهِ مِنَ الشَّيطَانِ الرَّجِيمِ ﴿اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ الْحَيُّ الْقَيُّومُ لاَ تَأْخُذُهُ سِنَةٌ وَلاَ نَوْمٌ لَّهُ مَا فِي السَّمَوَاتِ وَمَا فِي الأَرْضِ مَن ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلاَّ بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلاَ يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلاَّ بِمَا شَاء وَسِعَ كُرْسِيُّهُ السَّمَوَاتِ وَالْأَرْضَ وَلاَ يَؤُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ﴾

**Transliteration** — (A`ūdhu billāhi min ash-shaytāni 'r-rajīm) Allāhu lā ilāha illā huwa ‘l-Ḥayyul-Qayyūm, lā ta'khudhuhu sinatun wa lā nawm, lahu mā fis-samāwāti wa māfil-arḍ, man dhal-ladhī yashfa`u `indahu illā bi'idhnih, ya`lamu mā bayna aydīhim wa mā khalfahum, wa lā yuḥīṭūna bishay'im-min `ilmihi illā bimā shā', wasi`a kursiyyuhus-samāwāti wal-arḍ, wa lā ya'ūduhu hifẓuhumā, wa huwal-`Aliyyu‘l-`Aẓīm.

**Translation** — Allah! There is none worthy of worship but He, the Ever-Living, the One Who sustains and protects all that exists. Neither slumber nor sleep overtakes Him. To Him belongs whatever is in the heavens and whatever is on the earth. Who is he that can intercede with Him except with His Permission? He knows what happens to them in this world, and what will happen to them in the Hereafter. And they will never encompass anything of His Knowledge except that which He wills. His Throne extends over the heavens and the earth, and He feels no fatigue in guarding and preserving them. And He is the Most High, the Most Great.

**Citation** — It was reported by Al-Hakim 1 / 562, Al-Albani graded it as authentic in Sahihut-Targhib wat-Tarhib 1/273, and traces it to An-Nasa'i and At-Tabarani. He says that At-Tabarani's chain of transmission is reliable (Jayyid).

**Reported virtue** — (Ayat al-Kursi; Al-Qur'an 2:255) Whoever says this when he rises in the morning will be protected from jinns until he retires in the evening, and whoever says it when retiring in the evening will be protected from them until he rises in the morning.

*Verdict:* ________________

### M3. `morning.4`
**Recited 3 times.**

**Arabic**

> قُلْ هُوَ ٱللَّهُ أَحَدٌ، ٱللَّهُ ٱلصَّمَدُ، لَمْ يَلِدْ وَلَمْ يُولَدْ، وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ

**Transliteration** — Bismillaahir Rahmaanir Raheem "Qul huwal laahu ahad (1) Allah hus-samad (2) Lam yalid wa lam yoolad (3) Wa lam yakul-lahoo kufuwan ahad (4)

**Translation** — (1) Say, He is Allah, [who is] One, (2) Allah, the Eternal Refuge.(3) He neither begets nor is born,(4) Nor is there to Him any equivalent.

**Citation** — The Hadith was reported by Abu Dawud 4/322, and At-Tirmidhi 5/567. See Al-Albani's Sahih At-Tirmidhi 3/182.

**Reported virtue** — Al-Ikhlas 112:1-4, Al-Falaq 113:1-5, An-Nas 114:1-6. Whoever recites these three times in the morning and in the evening, they will suffice him (as a protection) against everything.

*Verdict:* ________________

### M4. `morning.5`
**Recited 3 times.**

**Arabic**

> قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ، مِن شَرِّ مَا خَلَقَ، وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ، وَمِن شَرِّ ٱلنَّفَّٰثَٰتِ فِى ٱلْعُقَدِ، وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ

**Transliteration** — Bismillaahir Rahmaanir Raheem "Qul a'oozu bi rabbil-falaq (1) Min sharri maa khalaq (2) Wa min sharri ghaasiqin izaa waqab (3) Wa min sharrin-naffaa-taati fil 'uqad (4) Wa min sharri haasidin izaa hasad (5)

**Translation** — (1) Say, I seek refuge in the Lord of daybreak (2) From the evil of that which He created (3) And from the evil of darkness when it settles (4) And from the evil of the blowers in knots (5) And from the evil of an envier when he envies.

**Citation** — The Hadith was reported by Abu Dawud 4/322, and At-Tirmidhi 5/567. See Al-Albani's Sahih At-Tirmidhi 3/182.

**Reported virtue** — Al-Ikhlas 112:1-4, Al-Falaq 113:1-5, An-Nas 114:1-6. Whoever recites these three times in the morning and in the evening, they will suffice him (as a protection) against everything.

*Verdict:* ________________

### M5. `morning.6`
**Recited 3 times.**

**Arabic**

> قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ، مَلِكِ ٱلنَّاسِ، إِلَٰهِ ٱلنَّاسِ، مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ، ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ، مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ

**Transliteration** — Bismillaahir Rahmaanir Raheem "Qul a'oozu birabbin naas (1) Malikin naas (2) Ilaahin naas (3) Min sharril waswaasil khannaas (4) Allazee yuwaswisu fee sudoorin naas (5) Minal jinnati wannaas (6)

**Translation** — (1) Say, I seek refuge in the Lord of mankind (2) The Sovereign of mankind (3) The God of mankind (4) From the evil of the retreating whisperer (5) Who whispers [evil] into the breasts of mankind (6) From among the jinn and mankind.

**Citation** — The Hadith was reported by Abu Dawud 4/322, and At-Tirmidhi 5/567. See Al-Albani's Sahih At-Tirmidhi 3/182.

**Reported virtue** — Al-Ikhlas 112:1-4, Al-Falaq 113:1-5, An-Nas 114:1-6. Whoever recites these three times in the morning and in the evening, they will suffice him (as a protection) against everything.

*Verdict:* ________________

### M6. `morning.7`

**Arabic**

> أَصْبَحْنَا وَأَصْبَحَ الْملْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْملْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيرَ مَا بَعْدَهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ

**Transliteration** — Asbahna wa-asbahal-mulku lillah, walhamdu lillah, la ilaha illal-lah, wahdahu la shareeka lah, lahul-mulku walahul-hamd, wahuwa AAala kulli shayin qadeer, rabbi as-aluka khayra ma fee hathal-yawm, wakhayra ma baAAdahu, wa-aAAoothu bika min sharri hathal-yawm, washarri ma baAAdahu, rabbi aAAoothu bika minal-kasal, wasoo-il kibar, rabbi aAAoothu bika min AAathabin fin-nar, waAAathabin fil-qabr.

**Translation** — We have reached the morning and at this very time unto Allah belongs all sovereignty, and all praise is for Allah. None has the right to be worshipped except Allah, alone, without partner, to Him belongs all sovereignty and praise, and He is over all things omnipotent. My Lord, I ask You for the good of this day and the good of what follows it and I take refuge in You from the evil of this day and the evil of what follows it. My Lord, I take refuge in You from laziness and senility. My Lord, I take refuge in You from torment in the Fire and punishment in the grave.

**Citation** — Muslim, 4/2088, No. 2723.

*Verdict:* ________________

### M7. `morning.9`

**Arabic**

> اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ

**Transliteration** — Allahumma bika asbahna, wabika amsayna, wabika nahya, wabika namootu wa-ilaykan-nushoor.

**Translation** — O Allah, by Your leave we have reached the morning and by Your leave we have reached the evening, by Your leave we live and die and unto You is our resurrection

**Citation** — Al-Tirmidhi, 5/466, No. 3391, and see: Sahih Al-Tirmidhi 3/142.

*Verdict:* ________________

### M8. `morning.11`

**Arabic**

> اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لاَ يَغْفِرُ الذُّنوبَ إِلاَّ أَنْتَ

**Transliteration** — Allahumma anta rabbee la ilaha illa ant, khalaqtanee wa-ana AAabduk, wa-ana AAala AAahdika wawaAAdika mas-tataAAt, aAAoothu bika min sharri ma sanaAAt, aboo-o laka biniAAmatika AAalay, wa-aboo-o bithanbee, faghfir lee fa-innahu la yaghfiruth-thunooba illa ant.

**Translation** — O Allah, You are my Lord, none has the right to be worshipped except You, You created me and I am Your servant and I abide to Your covenant and promise as best I can, I take refuge in You from the evil of which I have committed. I acknowledge Your favour upon me and I acknowledge my sin, so forgive me, for verily none can forgive sin except You.

**Citation** — Narrated by Al-Bukhari, 7/150, No. 6306.

**Reported virtue** — Whoever recites this with conviction in the evening and dies during that night shall enter Paradise, and whoever recites it with conviction in the morning and dies during that day shall enter Paradise

*Verdict:* ________________

### M9. `morning.12`
**Recited 4 times.**

**Arabic**

> اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلاَئِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلاَّ أَنْتَ وَحْدَكَ لاَ شَرِيكَ لَكَ، وَأَنَّ مُحَمَّداً عَبْدُكَ وَرَسُولُكَ

**Transliteration** — Allahumma innee asbahtu oshhiduka, wa-osshidu hamalata AAarshika, wamala-ikatika, wajameeAAa khalqika, annaka antal-lahu la ilaha illa ant, wahdaka la shareeka lak, wa-anna Muhammadan AAabduka warasooluka.

**Translation** — O Allah, verily I have reached the morning and call on You, the bearers of Your throne, Your angels, and all of Your creation to witness that You are Allah, none has the right to be worshipped except You, alone, without partner, and that Muhammad is Your Servant and Messenger.

**Citation** — It was narrated by Abu Dawood, 4/317, No. 5069, and by Al-Bukhari in Al-Adab Al-Mufrad, No. 1201, and by Al-Nasa'i in 'Amal Al-Yawm wal-Laylah, No. 9, and by Ibn Al-Sunni, No. 70. Sheikh Ibn Baz classified the isnad of Al-Nasa'i and Abu Dawood as hasan in Tuhfat Al-Akhyar, p. 23.

**Reported virtue** — Allah will spare whoever says this four times in the morning or evening from the fire of Hell.

*Verdict:* ________________

### M10. `morning.14`

**Arabic**

> اللَّهُمَّ مَا أَصْبَحَ بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لاَ شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ

**Transliteration** — Allahumma ma asbaha bee min niAAmatin, aw bi-ahadin min khalqika, faminka wahdaka la shareeka lak, falakal-hamdu walakash-shukr.

**Translation** — O Allah, what blessing I or any of Your creation have risen upon is from You alone, without partner. So for You is all praise and unto You all thanks.

**Citation** — It was narrated by Abu Dawood, 4/318, No. 5073, and by Al-Nasa'i in 'Amal Al-Yawm wal-Laylah, No. 7, and by Ibn Al-Sunni, No. 41, and by Ibn Hibban in Mawarid, No. 2361. Sheikh Ibn Baz classified the isnad as hasan in Tuhfat Al-Akhyar, p. 24.

**Reported virtue** — Whoever recites this in the morning, has completed his obligation to thank Allah for that day; and whoever says it in the evening, has completed his obligation for that night.

*Verdict:* ________________

### M11. `morning.16`
**Recited 3 times.**

**Arabic**

> اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لاَ إِلَهَ إِلاَّ أَنْتَ. اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ، وَالفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ القَبْرِ، لاَ إِلَهَ إِلاَّ أَنْتَ

**Transliteration** — (Allahumma AAafinee fee badanee, allahumma AAafinee fee samAAee, allahumma AAafinee fee basaree, la ilaha illa ant.) (Allahumma innee aAAoothu bika minal-kufr, walfaqr, wa-aAAoothu bika min AAathabil-qabr, la ilaha illa ant.)

**Translation** — (O Allah, grant my body health, O Allah, grant my hearing health, O Allah, grant my sight health. None has the right to be worshipped except You.) (O Allah, I take refuge with You from disbelief and poverty, and I take refuge with You from the punishment of the grave. None has the right to be worshipped except You.)

**Citation** — Abu Dawud 4/324, Ahmad 5/42, An-Nasa'i, 'Amalul-Yawm wal-Laylah (No. 22), Ibn As-Sunni (No. 69), Al-Bukhari Al-'Adab Al-Mufrad. Its chain of transmission is good (Hasan), Ibn Baz, p. 26.

*Verdict:* ________________

### M12. `morning.17`
**Recited 7 times.**

**Arabic**

> حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيهِ تَوَكَّلتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ

**Transliteration** — Hasbiyal-lahu la ilaha illa huwa, AAalayhi tawakkalt, wahuwa rabbul-AAarshil-AAatheem

**Translation** — Allah is Sufficient for me, none has the right to be worshipped except Him, upon Him I rely and He is Lord of the exalted throne.

**Citation** — It was narrated by Ibn As-Sunni, No. 71, attributed directly to the Prophet (Marfu'), and by Abu Dawud as a statement of a Companion (Mawquf), 4/321, No. 5081. The chain of transmission was authenticated by Shu'ayb and 'Abd al-Qadir al-Arna'ut. See: Zad Al-Ma'ad 2/376.

**Reported virtue** — Allah will grant whoever recites this seven times in the morning or evening whatever he desires from this world or the next

*Verdict:* ________________

### M13. `morning.18`

**Arabic**

> اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالآخِرَةِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ: فِي دِينِي وَدُنْيَايَ وَأَهْلِي، وَمَالِي، اللَّهُمَّ اسْتُرْ عَوْرَاتِي، وَآمِنْ رَوْعَاتِي، اللَّهُمَّ احْفَظْنِي مِنْ بَينِ يَدَيَّ، وَمِنْ خَلْفِي، وَعَنْ يَمِينِي، وَعَنْ شِمَالِي، وَمِنْ فَوْقِي، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِي

**Transliteration** — Allahumma innee as-alukal-AAafwa walAAafiyah, fid-dunya wal-akhirah, allahumma innee as-alukal-AAafwa walAAafiyah fee deenee, wadunyaya wa-ahlee, wamalee, allahummas-tur AAawratee, wa-amin rawAAatee, allahummah-fathnee min bayni yaday, wamin khalfee, waAAan yameenee, waAAan shimalee, wamin fawqee, wa-aAAoothu biAAathamatika an oghtala min tahtee.

**Translation** — O Allah, I ask You for pardon and well-being in this life and the next. O Allah, I ask You for pardon and well-being in my religious and worldly affairs, and my family and my wealth. O Allah, veil my weaknesses and set at ease my dismay. O Allah, preserve me from the front and from behind and on my right and on my left and from above, and I take refuge with You lest I be swallowed up by the earth.

**Citation** — Abu Dawood, No. 5074, and Ibn Majah, No. 3871. See: Sahih Ibn Majah, 2/332.

*Verdict:* ________________

### M14. `morning.19`

**Arabic**

> اللَّهُمَّ عَالِمَ الغَيْبِ وَالشَّهَادَةِ فَاطِرَ السَّمَوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لاَ إِلَهَ إِلاَّ أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي، وَمِنْ شَرِّ الشَّيْطانِ وَشَرَكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءاً، أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ

**Transliteration** — Allahumma AAalimal-ghaybi washshahadah, fatiras-samawati wal-ard, rabba kulli shayin wamaleekah, ashhadu an la ilaha illa ant, aAAoothu bika min sharri nafsee wamin sharrish-shaytani washirkih, waan aqtarifa AAala nafsee soo-an aw ajurrahu ila muslim.

**Translation** — (O Allah, Knower of the unseen and the seen, Creator of the heavens and the Earth, Lord and Sovereign of all things, I bear witness that none has the right to be worshipped except You. I take refuge in You from the evil of my soul and from the evil and shirk of the devil, and from committing wrong against my soul or bringing such upon another Muslim.)(shirk: to associate others with Allah in those things which are specific to Him. This can occur in (1) belief, e.g. to believe that other than Allah has the power to benefit or harm, (2) speech, e.g. to swear by other than Allah and (3) action, e.g. to bow or prostrate to other than Allah.)

**Citation** — Al-Tirmidhi, No. 3392, and Abu Dawood, No. 5067. See: Sahih Al-Tirmidhi, 3/142.

*Verdict:* ________________

### M15. `morning.20`
**Recited 3 times.**

**Arabic**

> بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلاَ فِي السّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ

**Transliteration** — Bismil-lahil-lathee la yadurru maAAas-mihi shay-on fil-ardi wala fis-sama-i wahuwas-sameeAAul-AAaleem.

**Translation** — In the name of Allah with whose name nothing is harmed on earth nor in the heavens and He is The All-Seeing, The All-Knowing.

**Citation** — It was narrated by Abu Dawood, 4/323, No. 5088, Al-Tirmidhi, 5/465, No. 3388, Ibn Majah, No. 3869, and Ahmad, No. 446. See: Sahih Ibn Majah, 2/332. Sheikh Ibn Baz classified the isnad as hasan in Tuhfat Al-Akhyar, p. 39.

**Reported virtue** — Whoever recites it three times in the morning will not be afflicted by any calamity before evening, and whoever recites it three times in the evening will not be overtaken by any calamity before morning.

*Verdict:* ________________

### M16. `morning.21`
**Recited 3 times.**

**Arabic**

> رَضِيتُ بِاللَّهِ رَبَّاً، وَبِالْإِسْلاَمِ دِيناً، وَبِمُحَمَّدٍ ﷺ نَبِيًّا

**Transliteration** — Radeetu billahi rabban wabil-islami deenan wabiMuhammadin nabiyya.

**Translation** — I am pleased with Allah as a Lord, and Islam as a religion and Muhammad as a Prophet.

**Citation** — Ahmad, 4/337, No. 18967, Al-Nasa'i in 'Amal Al-Yawm wal-Laylah, No. 4, Ibn Al-Sunni, No. 68, Abu Dawood, 4/318, No. 1531, and Al-Tirmidhi, 5/465, No. 3389. Sheikh Ibn Baz classified it as hasan in Tuhfat Al-Akhyar, p. 39.

**Reported virtue** — Allah has promised that anyone who says this three times every morning or evening will be pleased on the Day of Resurrection.

*Verdict:* ________________

### M17. `morning.22`

**Arabic**

> يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغيثُ أَصْلِحْ لِي شَأْنِيَ كُلَّهُ وَلاَ تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ

**Transliteration** — Ya hayyu ya qayyoom, birahmatika astagheeth, aslih lee sha/nee kullah, wala takilnee ila nafsee tarfata AAayn.

**Translation** — O Ever Living, O Self-Subsisting and Supporter of all, by Your mercy I seek assistance, rectify for me all of my affairs and do not leave me to myself, even for the blink of an eye.

**Citation** — Its chain of transmission is sound (Sahih), Al-Hakim 1/545, see Albani, Sahihut-Targhib wat-Tarhib, 1/273.

*Verdict:* ________________

### M18. `morning.23`

**Arabic**

> أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ، اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ هَذَا الْيَوْمِ: فَتْحَهُ، وَنَصْرَهُ، وَنورَهُ، وَبَرَكَتَهُ، وَهُدَاهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِيهِ وَشَرِّ مَا بَعْدَهُ

**Transliteration** — Asbahna wa-asbahal-mulku lillahi rabbil-AAalameen, allahumma innee as-aluka khayra hathal-yawm, fat-hahu, wanasrahu, wanoorahu, wabarakatahu, wahudahu, wa-aAAoothu bika min sharri ma feehi, washarri ma baAAdah.

**Translation** — We have reached the morning and at this very time all sovereignty belongs to Allah, Lord of the worlds. O Allah, I ask You for the good of this day, its triumphs and its victories, its light and its blessings and its guidance, and I take refuge in You from the evil of this day and the evil that follows it.

**Citation** — Abu Dawud 4/322. Its transmission chain is good (Hasan). See also Ibn Al-Qayyim, Zadul- Ma'ad 2/273.

*Verdict:* ________________

### M19. `morning.25`

**Arabic**

> أَصْبَحْنا عَلَى فِطْرَةِ الْإِسْلاَمِ، وَعَلَى كَلِمَةِ الْإِخْلاَصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ ﷺ، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ، حَنِيفاً مُسْلِماً وَمَا كَانَ مِنَ الْمُشرِكِينَ

**Transliteration** — Asbahna AAala fitratil-islam, waAAala kalimatil-ikhlas, waAAala deeni nabiyyina Muhammad ﷺ, waAAala millati abeena Ibraheem, haneefan musliman wama kana minal-mushrikeen.

**Translation** — We rise upon the fitrah of Islam, and the word of pure faith, and upon the religion of our Prophet Muhammad ﷺ, and the religion of our forefather Ibraheem, who was a Muslim and of true faith and was not of those who associate others with Allah.

**Citation** — Ahmad, 3/406 and 407, nos. 15360 and 15563, and Ibn Al-Sunni in 'Amal Al-Yawm wal-Laylah, No. 34. See: Sahih Al-Jami', 4/209.

*Verdict:* ________________

### M20. `morning.27`

**Arabic**

> اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْماً نَافِعاً، وَرِزْقاً طَيِّباً، وَعَمَلاً مُتَقَبَّلاً

**Transliteration** — Allahumma innee as-aluka AAilman nafiAAan, warizqan tayyiban, waAAamalan mutaqabbalan.

**Translation** — O Allah, I ask You for knowledge which is beneficial and sustenance which is good, and deeds which are acceptable.

**Citation** — It was narrated by Ibn Al-Sunni in 'Amal Al-Yawm wal-Laylah, No. 54, and by Ibn Majah, No. 925. The chain of transmission was classified as hasan by 'Abd al-Qadir and Shu'ayb al-Arna'ut in their verification of Zad Al-Ma'ad, 2/375.

*Verdict:* ________________

### M21. `morning.28`
**Recited 10 times.**

**Arabic**

> لاَ إِلَهَ إِلاَّ اللَّهُ، وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ

**Transliteration** — La ilaha illal-lah, wahdahu la shareeka lah, lahul-mulku walahul-hamd, wahuwa AAala kulli shay-in qadeer.

**Translation** — None has the right to be worshipped except Allah, alone, without partner, to Him belongs all sovereignty and praise, and He is over all things omnipotent.

**Citation** — Sahih Al-Bukhari: 6404, Sahih Muslim: 2693, Al-Nasa'i in 'Amal Al-Yawm wal-Laylah, No. 24. See: Sahih Al-Targhib wal-Tarhib, 1/272, Tuhfat Al-Akhyar by Ibn Baz, p. 44, and its virtue in: p. 146, hadith No. 255. Once when feeling lazy: Abu Dawood, No. 5077, Ibn Majah, No. 3798, Ahmad, No. 8719. See: Sahih Al-Targhib wal-Tarhib, 1/270, Sahih Abi Dawood, 3/957, Sahih Ibn Majah, 2/331, and Zad Al-Ma'ad, 2/377.

**Reported virtue** — Ten times or once when feeling lazy, and whoever says it ten times, it is as if he has freed four souls from the descendants of Isma'il.

*Verdict:* ________________

### M22. `morning.29`
**Recited 10 times.**

**Arabic**

> اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبَيِّنَا مُحَمَّدٍ

**Transliteration** — Allaahumma salli wa sallim 'alaa Nabiyyinaa Muhammadin

**Translation** — O Allaah, send prayers and peace upon our Prophet Muhammad.

**Citation** — It was narrated by Al-Tabarani with two isnads, one of which is good. See: Majma' Al-Zawa'id, 10/120, and Sahih Al-Targhib wal-Tarhib, 1/273 [No. 656], and Da'if Al-Targhib wal-Tarhib, No. 396, and in Al-Silsilah Al-Da'ifah, No. 5788.

**Reported virtue** — The Prophet (ﷺ) said: "Who recites blessings upon me ten times in the morning and ten times in the evening will obtain my intercession on the Day of Resurrection.

*Verdict:* ________________

### M23. `morning.31`
**Recited 3 times.**

**Arabic**

> سُبْحَانَ اللَّهِ وَبِحَمْدِهِ: عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ

**Transliteration** — Subhanal-lahi wabihamdih, AAadada khalqihi warida nafsih, wazinata AAarshih, wamidada kalimatih.

**Translation** — How perfect Allah is and I praise Him by the number of His creation and His pleasure, and by the weight of His throne, and the ink of His words.

**Citation** — Muslim 4/2090, No. 2726.

*Verdict:* ________________

### M24. `morning.32`
**Recited 100 times.**

**Arabic**

> لاَ إِلَهَ إِلاَّ اللَّهُ، وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ

**Transliteration** — La ilaha illal-lah, wahdahu la shareeka lah, lahul-mulku walahul-hamd, wahuwa AAala kulli shay-in qadeer.

**Translation** — None has the right to be worshipped except Allah, alone, without partner, to Him belongs all sovereignty and praise, and He is over all things omnipotent.

**Citation** — Al-Bukhari, 4/95, No. 3293, and Muslim, 4/2071, No. 2691. Ten times: Al-Nasa'i in 'Amal Al-Yawm wal-Laylah, No. 24. See: Sahih Al-Targhib wal-Tarhib, 1/272, and Tuhfat Al-Akhyar by Ibn Baz, p. 44, and its virtue in: p. 146, hadith No. 255. Once when feeling lazy: Abu Dawood, No. 5077, Ibn Majah, No. 3798, Ahmad, No. 8719. See: Sahih Al-Targhib wal-Tarhib, 1/270, Sahih Abi Dawood, 3/957, Sahih Ibn Majah, 2/331, and Zad Al-Ma'ad, 2/377.

**Reported virtue** — Whoever recites this one hundred times a day will have the reward of freeing ten slaves. One hundred Hasanaat (rewards) will be written for him and one hundred misdeeds will be washed away. He will be shielded from Satan until the evening. No one will be able to present anything better than this except for someone who has recited more than this.

*Verdict:* ________________

### M25. `morning.33`
**Recited 100 times.**

**Arabic**

> أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ

**Transliteration** — Astaghfirullaaha wa 'atoobu 'ilayhi

**Translation** — I seek Allaah’s forgiveness and I turn to Him in repentance.

**Citation** — Al-Bukhari with Al-Fath, 11/101 [No. 6307], and Muslim, 4/2075 [No. 2702].

*Verdict:* ________________

### M26. `morning.34`
**Recited 100 times.**

**Arabic**

> سُبْحَانَ اللَّهِ وَبِحَمْدِهِ

**Transliteration** — Subhanal-lahi wabihamdih.

**Translation** — How perfect Allah is and I praise Him.

**Citation** — Muslim 2692.

**Reported virtue** — Whoever recites this one hundred times in the morning and in the evening will not be surpassed on the Day of Resurrection by anyone having done better than this except for someone who had recited it more.

*Verdict:* ________________

---

## 1.2 Evening adhkar — 24 entries

### E1. `evening.1`

**Arabic**

> الْحَمْدُ لِلَّهِ وَحْدَهُ، وَالصَّلاَةُ وَالسَّلاَمُ عَلَى مَنْ لاَ نَبِيَّ بَعْدَهُ

**Transliteration** — Alḥamdulillahi waḥdah waṣ-ṣalatu was-salam `alā man lā nabiyya ba`dah.

**Translation** — All praise is due to Allah alone, and peace and blessings be upon him after whom there is no other Prophet.

**Citation** — Anas (RA) said that he heard the Prophet (ﷺ) say: "That I sit with people remembering Almighty Allah from the morning (Fajr) prayer until sunrise is more beloved to me than freeing four slaves from among the Children of Isma'il. That I sit with people remembering Allah from the afternoon ('Asr) prayer, until the sun sets, is more beloved to me than freeing four slaves from among the Children of Isma'il."This was reported by Abu Dawud (No. 3667). Al-Albani graded it good in Sahih Abu Dawud 2/698.

**Reported virtue** — The recommendation to begin supplication with praise to Allah the Exalted and extolling Him, followed by prayers upon the Messenger of Allah ﷺ.

*Verdict:* ________________

### E2. `evening.2`

**Arabic**

> أَعُوذُ بِاللَّهِ مِنَ الشَّيطَانِ الرَّجِيمِ ﴿اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ الْحَيُّ الْقَيُّومُ لاَ تَأْخُذُهُ سِنَةٌ وَلاَ نَوْمٌ لَّهُ مَا فِي السَّمَوَاتِ وَمَا فِي الأَرْضِ مَن ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلاَّ بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلاَ يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلاَّ بِمَا شَاء وَسِعَ كُرْسِيُّهُ السَّمَوَاتِ وَالْأَرْضَ وَلاَ يَؤُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ﴾

**Transliteration** — (A`ūdhu billāhi min ash-shaytāni 'r-rajīm) Allāhu lā ilāha illā huwa ‘l-Ḥayyul-Qayyūm, lā ta'khudhuhu sinatun wa lā nawm, lahu mā fis-samāwāti wa māfil-arḍ, man dhal-ladhī yashfa`u `indahu illā bi'idhnih, ya`lamu mā bayna aydīhim wa mā khalfahum, wa lā yuḥīṭūna bishay'im-min `ilmihi illā bimā shā', wasi`a kursiyyuhus-samāwāti wal-arḍ, wa lā ya'ūduhu hifẓuhumā, wa huwal-`Aliyyu‘l-`Aẓīm.

**Translation** — Allah! There is none worthy of worship but He, the Ever-Living, the One Who sustains and protects all that exists. Neither slumber nor sleep overtakes Him. To Him belongs whatever is in the heavens and whatever is on the earth. Who is he that can intercede with Him except with His Permission? He knows what happens to them in this world, and what will happen to them in the Hereafter. And they will never encompass anything of His Knowledge except that which He wills. His Throne extends over the heavens and the earth, and He feels no fatigue in guarding and preserving them. And He is the Most High, the Most Great.

**Citation** — It was reported by Al-Hakim 1 / 562, Al-Albani graded it as authentic in Sahihut-Targhib wat-Tarhib 1/273, and traces it to An-Nasa'i and At-Tabarani. He says that At-Tabarani's chain of transmission is reliable (Jayyid).

**Reported virtue** — (Ayat al-Kursi; Al-Qur'an 2:255) Whoever says this when he rises in the morning will be protected from jinns until he retires in the evening, and whoever says it when retiring in the evening will be protected from them until he rises in the morning.

*Verdict:* ________________

### E3. `evening.3`

**Arabic**

> أَعُوذُ بِاللَّهِ مِنَ الشَّيطَانِ الرَّجِيمِ ﴿آمَنَ الرَّسُولُ بِمَا أُنزِلَ إِلَيْهِ مِن رَّبِّهِ وَالْمُؤْمِنُونَ كُلٌّ آمَنَ بِاللَّهِ وَمَلآئِكَتِهِ وَكُتُبِهِ وَرُسُلِهِ لاَ نُفَرِّقُ بَيْنَ أَحَدٍ مِّن رُّسُلِهِ وَقَالُواْ سَمِعْنَا وَأَطَعْنَا غُفْرَانَكَ رَبَّنَا وَإِلَيْكَ الْمَصِيرُ* لاَ يُكَلِّفُ اللَّهُ نَفْساً إِلاَّ وُسْعَهَا لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا اكْتَسَبَتْ رَبَّنَا لاَ تُؤَاخِذْنَا إِن نَّسِينَا أَوْ أَخْطَأْنَا رَبَّنَا وَلاَ تَحْمِلْ عَلَيْنَا إِصْراً كَمَا حَمَلْتَهُ عَلَى الَّذِينَ مِن قَبْلِنَا رَبَّنَا وَلاَ تُحَمِّلْنَا مَا لاَ طَاقَةَ لَنَا بِهِ وَاعْفُ عَنَّا وَاغْفِرْ لَنَا وَارْحَمْنَآ أَنتَ مَوْلاَنَا فَانصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ﴾. [البقرة 285 - 286]

**Transliteration** — Aamanar-Rasoolu bimaaa unzila ilaihi mir-Rabbihee walmu'minoon; kullun aamana billaahi wa Malaaa'ikathihee wa Kutubhihee wa Rusulihee laa nufarriqu baina ahadim-mir-Rusulih wa qaaloo sami'naa wa ata'naa ghufraanaka Rabbanaa wa ilaikal-maseer (285) Laa yukalliful-laahu nafsan illaa wus'ahaa; lahaa maa kasabat wa 'alaihaa maktasabat; Rabbanaa laa tu'aakhiznaaa in naseenaaa aw akhtaanaa; Rabbanaa wa laa tahmil-'alainaaa isran kamaa hamaltahoo 'alal-lazeena min qablinaa; Rabbanaa wa laa tuhammilnaa maa laa taaqata lanaa bih; wa'fu 'annaa waghfir lanaa warhamnaa; Anta mawlaanaa fansurnaa 'alal qawmil kaafireen (286)

**Translation** — (285) The Messenger has believed in what was revealed to him from his Lord, and [so have] the believers. All of them have believed in Allah and His angels and His books and His messengers, [saying], We make no distinction between any of His messengers. And they say, We hear and we obey. [We seek] Your forgiveness, our Lord, and to You is the [final] destination. (286) Allah does not charge a soul except [with that within] its capacity. It will have [the consequence of] what [good] it has gained, and it will bear [the consequence of] what [evil] it has earned. Our Lord, do not impose blame upon us if we have forgotten or erred. Our Lord, and lay not upon us a burden like that which You laid upon those before us. Our Lord, and burden us not with that which we have no ability to bear. And pardon us; and forgive us; and have mercy upon us. You are our protector, so give us victory over the disbelieving people.

**Citation** — It was narrated by Al-Bukhari, No. 4008, and Muslim, No. 807.

**Reported virtue** — Al-Baqarah 2:285-6. These two Verses will be sufficient for anyone who recites them at night before sleeping.

*Verdict:* ________________

### E4. `evening.4`
**Recited 3 times.**

**Arabic**

> قُلْ هُوَ ٱللَّهُ أَحَدٌ، ٱللَّهُ ٱلصَّمَدُ، لَمْ يَلِدْ وَلَمْ يُولَدْ، وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ

**Transliteration** — Bismillaahir Rahmaanir Raheem "Qul huwal laahu ahad (1) Allah hus-samad (2) Lam yalid wa lam yoolad (3) Wa lam yakul-lahoo kufuwan ahad (4)

**Translation** — (1) Say, He is Allah, [who is] One, (2) Allah, the Eternal Refuge.(3) He neither begets nor is born,(4) Nor is there to Him any equivalent.

**Citation** — The Hadith was reported by Abu Dawud 4/322, and At-Tirmidhi 5/567. See Al-Albani's Sahih At-Tirmidhi 3/182.

**Reported virtue** — Al-Ikhlas 112:1-4, Al-Falaq 113:1-5, An-Nas 114:1-6. Whoever recites these three times in the morning and in the evening, they will suffice him (as a protection) against everything.

*Verdict:* ________________

### E5. `evening.5`
**Recited 3 times.**

**Arabic**

> قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ، مِن شَرِّ مَا خَلَقَ، وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ، وَمِن شَرِّ ٱلنَّفَّٰثَٰتِ فِى ٱلْعُقَدِ، وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ

**Transliteration** — Bismillaahir Rahmaanir Raheem "Qul a'oozu bi rabbil-falaq (1) Min sharri maa khalaq (2) Wa min sharri ghaasiqin izaa waqab (3) Wa min sharrin-naffaa-taati fil 'uqad (4) Wa min sharri haasidin izaa hasad (5)

**Translation** — (1) Say, I seek refuge in the Lord of daybreak (2) From the evil of that which He created (3) And from the evil of darkness when it settles (4) And from the evil of the blowers in knots (5) And from the evil of an envier when he envies.

**Citation** — The Hadith was reported by Abu Dawud 4/322, and At-Tirmidhi 5/567. See Al-Albani's Sahih At-Tirmidhi 3/182.

**Reported virtue** — Al-Ikhlas 112:1-4, Al-Falaq 113:1-5, An-Nas 114:1-6. Whoever recites these three times in the morning and in the evening, they will suffice him (as a protection) against everything.

*Verdict:* ________________

### E6. `evening.6`
**Recited 3 times.**

**Arabic**

> قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ، مَلِكِ ٱلنَّاسِ، إِلَٰهِ ٱلنَّاسِ، مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ، ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ، مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ

**Transliteration** — Bismillaahir Rahmaanir Raheem "Qul a'oozu birabbin naas (1) Malikin naas (2) Ilaahin naas (3) Min sharril waswaasil khannaas (4) Allazee yuwaswisu fee sudoorin naas (5) Minal jinnati wannaas (6)

**Translation** — (1) Say, I seek refuge in the Lord of mankind (2) The Sovereign of mankind (3) The God of mankind (4) From the evil of the retreating whisperer (5) Who whispers [evil] into the breasts of mankind (6) From among the jinn and mankind.

**Citation** — The Hadith was reported by Abu Dawud 4/322, and At-Tirmidhi 5/567. See Al-Albani's Sahih At-Tirmidhi 3/182.

**Reported virtue** — Al-Ikhlas 112:1-4, Al-Falaq 113:1-5, An-Nas 114:1-6. Whoever recites these three times in the morning and in the evening, they will suffice him (as a protection) against everything.

*Verdict:* ________________

### E7. `evening.8`

**Arabic**

> أمسينا وأمسى الملك للَّه، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رب أسألك خير ما في هذه الليلة، وخير ما بعدها، وأعوذ بك من شر ما في هذه الليلة، وشر ما بعدها، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ

**Transliteration** — Amsayna wa-amsal-mulku lillah, walhamdu lillah, la ilaha illal-lah, wahdahu la shareeka lah, lahul-mulku walahul-hamd, wahuwa AAala kulli shayin qadeer, rabbi as-aluka khayra ma fee hathihil-laylah, wakhayra ma baAAdaha, wa-aAAoothu bika min sharri hathihil-laylah, washarri ma baAAdaha, rabbi aAAoothu bika minal-kasal, wasoo-il kibar, rabbi aAAoothu bika min AAathabin fin-nar, waAAathabin fil-qabr.

**Translation** — We have reached the evening and at this very time unto Allah belongs all sovereignty, and all praise is for Allah. None has the right to be worshipped except Allah, alone, without partner, to Him belongs all sovereignty and praise, and He is over all things omnipotent. My Lord, I ask You for the good of this night and the good of what follows it and I take refuge in You from the evil of this night and the evil of what follows it. My Lord, I take refuge in You from laziness and senility. My Lord, I take refuge in You from torment in the Fire and punishment in the grave.

**Citation** — Muslim, 4/2088, No. 2723.

*Verdict:* ________________

### E8. `evening.10`

**Arabic**

> اللَّهمَّ بِكَ أمسَينا وبِكَ أصبَحنا وبِكَ نَحيا وبِكَ نموتُ، وإليكَ المصيرُ

**Transliteration** — Allahumma bika amsayna, wabika asbahna, wabika nahya, wabika namootu wa-ilaykal-maseer.

**Translation** — O Allah, by Your leave we have reached the evening and by Your leave we have reached the morning, by Your leave we live and die and unto You is our return.

**Citation** — Al-Tirmidhi, 5/466, No. 3391, and see: Sahih Al-Tirmidhi 3/142.

*Verdict:* ________________

### E9. `evening.11`

**Arabic**

> اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لاَ يَغْفِرُ الذُّنوبَ إِلاَّ أَنْتَ

**Transliteration** — Allahumma anta rabbee la ilaha illa ant, khalaqtanee wa-ana AAabduk, wa-ana AAala AAahdika wawaAAdika mas-tataAAt, aAAoothu bika min sharri ma sanaAAt, aboo-o laka biniAAmatika AAalay, wa-aboo-o bithanbee, faghfir lee fa-innahu la yaghfiruth-thunooba illa ant.

**Translation** — O Allah, You are my Lord, none has the right to be worshipped except You, You created me and I am Your servant and I abide to Your covenant and promise as best I can, I take refuge in You from the evil of which I have committed. I acknowledge Your favour upon me and I acknowledge my sin, so forgive me, for verily none can forgive sin except You.

**Citation** — Narrated by Al-Bukhari, 7/150, No. 6306.

**Reported virtue** — Whoever recites this with conviction in the evening and dies during that night shall enter Paradise, and whoever recites it with conviction in the morning and dies during that day shall enter Paradise

*Verdict:* ________________

### E10. `evening.13`
**Recited 4 times.**

**Arabic**

> اللَّهم إني أمسيت أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلاَئِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلاَّ أَنْتَ وَحْدَكَ لاَ شَرِيكَ لَكَ، وَأَنَّ مُحَمَّداً عَبْدُكَ وَرَسُولُكَ

**Transliteration** — Allahumma innee amsaytu oshhiduka, wa-osshidu hamalata AAarshika, wamala-ikatika, wajameeAAa khalqika, annaka antal-lahu la ilaha illa ant, wahdaka la shareeka lak, wa-anna Muhammadan AAabduka warasooluka.

**Translation** — O Allah, verily I have reached the evening and call on You, the bearers of Your throne, Your angels, and all of Your creation to witness that You are Allah, none has the right to be worshipped except You, alone, without partner, and that Muhammad is Your Servant and Messenger.

**Citation** — It was narrated by Abu Dawood, 4/317, No. 5069, and by Al-Bukhari in Al-Adab Al-Mufrad, No. 1201, and by Al-Nasa'i in 'Amal Al-Yawm wal-Laylah, No. 9, and by Ibn Al-Sunni, No. 70. Sheikh Ibn Baz classified the isnad of Al-Nasa'i and Abu Dawood as hasan in Tuhfat Al-Akhyar, p. 23.

**Reported virtue** — Allah will spare whoever says this four times in the morning or evening from the fire of Hell.

*Verdict:* ________________

### E11. `evening.15`

**Arabic**

> اللَّهم ما أمسى بي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لاَ شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ

**Transliteration** — Allahumma ma amsa bee min niAAmatin, aw bi-ahadin min khalqika, faminka wahdaka la shareeka lak, falakal-hamdu walakash-shukr.

**Translation** — O Allah, what blessing I or any of Your creation have reached the evening upon is from You alone, without partner. So for You is all praise and unto You all thanks

**Citation** — It was narrated by Abu Dawood, 4/318, No. 5073, and by Al-Nasa'i in 'Amal Al-Yawm wal-Laylah, No. 7, and by Ibn Al-Sunni, No. 41, and by Ibn Hibban in Mawarid, No. 2361. Sheikh Ibn Baz classified the isnad as hasan in Tuhfat Al-Akhyar, p. 24.

**Reported virtue** — Whoever recites this in the morning, has completed his obligation to thank Allah for that day; and whoever says it in the evening, has completed his obligation for that night.

*Verdict:* ________________

### E12. `evening.16`
**Recited 3 times.**

**Arabic**

> اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لاَ إِلَهَ إِلاَّ أَنْتَ. اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ، وَالفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ القَبْرِ، لاَ إِلَهَ إِلاَّ أَنْتَ

**Transliteration** — (Allahumma AAafinee fee badanee, allahumma AAafinee fee samAAee, allahumma AAafinee fee basaree, la ilaha illa ant.) (Allahumma innee aAAoothu bika minal-kufr, walfaqr, wa-aAAoothu bika min AAathabil-qabr, la ilaha illa ant.)

**Translation** — (O Allah, grant my body health, O Allah, grant my hearing health, O Allah, grant my sight health. None has the right to be worshipped except You.) (O Allah, I take refuge with You from disbelief and poverty, and I take refuge with You from the punishment of the grave. None has the right to be worshipped except You.)

**Citation** — Abu Dawud 4/324, Ahmad 5/42, An-Nasa'i, 'Amalul-Yawm wal-Laylah (No. 22), Ibn As-Sunni (No. 69), Al-Bukhari Al-'Adab Al-Mufrad. Its chain of transmission is good (Hasan), Ibn Baz, p. 26.

*Verdict:* ________________

### E13. `evening.17`
**Recited 7 times.**

**Arabic**

> حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيهِ تَوَكَّلتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ

**Transliteration** — Hasbiyal-lahu la ilaha illa huwa, AAalayhi tawakkalt, wahuwa rabbul-AAarshil-AAatheem

**Translation** — Allah is Sufficient for me, none has the right to be worshipped except Him, upon Him I rely and He is Lord of the exalted throne.

**Citation** — It was narrated by Ibn As-Sunni, No. 71, attributed directly to the Prophet (Marfu'), and by Abu Dawud as a statement of a Companion (Mawquf), 4/321, No. 5081. The chain of transmission was authenticated by Shu'ayb and 'Abd al-Qadir al-Arna'ut. See: Zad Al-Ma'ad 2/376.

**Reported virtue** — Allah will grant whoever recites this seven times in the morning or evening whatever he desires from this world or the next

*Verdict:* ________________

### E14. `evening.18`

**Arabic**

> اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالآخِرَةِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ: فِي دِينِي وَدُنْيَايَ وَأَهْلِي، وَمَالِي، اللَّهُمَّ اسْتُرْ عَوْرَاتِي، وَآمِنْ رَوْعَاتِي، اللَّهُمَّ احْفَظْنِي مِنْ بَينِ يَدَيَّ، وَمِنْ خَلْفِي، وَعَنْ يَمِينِي، وَعَنْ شِمَالِي، وَمِنْ فَوْقِي، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِي

**Transliteration** — Allahumma innee as-alukal-AAafwa walAAafiyah, fid-dunya wal-akhirah, allahumma innee as-alukal-AAafwa walAAafiyah fee deenee, wadunyaya wa-ahlee, wamalee, allahummas-tur AAawratee, wa-amin rawAAatee, allahummah-fathnee min bayni yaday, wamin khalfee, waAAan yameenee, waAAan shimalee, wamin fawqee, wa-aAAoothu biAAathamatika an oghtala min tahtee.

**Translation** — O Allah, I ask You for pardon and well-being in this life and the next. O Allah, I ask You for pardon and well-being in my religious and worldly affairs, and my family and my wealth. O Allah, veil my weaknesses and set at ease my dismay. O Allah, preserve me from the front and from behind and on my right and on my left and from above, and I take refuge with You lest I be swallowed up by the earth.

**Citation** — Abu Dawood, No. 5074, and Ibn Majah, No. 3871. See: Sahih Ibn Majah, 2/332.

*Verdict:* ________________

### E15. `evening.19`

**Arabic**

> اللَّهُمَّ عَالِمَ الغَيْبِ وَالشَّهَادَةِ فَاطِرَ السَّمَوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لاَ إِلَهَ إِلاَّ أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي، وَمِنْ شَرِّ الشَّيْطانِ وَشَرَكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءاً، أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ

**Transliteration** — Allahumma AAalimal-ghaybi washshahadah, fatiras-samawati wal-ard, rabba kulli shayin wamaleekah, ashhadu an la ilaha illa ant, aAAoothu bika min sharri nafsee wamin sharrish-shaytani washirkih, waan aqtarifa AAala nafsee soo-an aw ajurrahu ila muslim.

**Translation** — (O Allah, Knower of the unseen and the seen, Creator of the heavens and the Earth, Lord and Sovereign of all things, I bear witness that none has the right to be worshipped except You. I take refuge in You from the evil of my soul and from the evil and shirk of the devil, and from committing wrong against my soul or bringing such upon another Muslim.)(shirk: to associate others with Allah in those things which are specific to Him. This can occur in (1) belief, e.g. to believe that other than Allah has the power to benefit or harm, (2) speech, e.g. to swear by other than Allah and (3) action, e.g. to bow or prostrate to other than Allah.)

**Citation** — Al-Tirmidhi, No. 3392, and Abu Dawood, No. 5067. See: Sahih Al-Tirmidhi, 3/142.

*Verdict:* ________________

### E16. `evening.20`
**Recited 3 times.**

**Arabic**

> بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلاَ فِي السّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ

**Transliteration** — Bismil-lahil-lathee la yadurru maAAas-mihi shay-on fil-ardi wala fis-sama-i wahuwas-sameeAAul-AAaleem.

**Translation** — In the name of Allah with whose name nothing is harmed on earth nor in the heavens and He is The All-Seeing, The All-Knowing.

**Citation** — It was narrated by Abu Dawood, 4/323, No. 5088, Al-Tirmidhi, 5/465, No. 3388, Ibn Majah, No. 3869, and Ahmad, No. 446. See: Sahih Ibn Majah, 2/332. Sheikh Ibn Baz classified the isnad as hasan in Tuhfat Al-Akhyar, p. 39.

**Reported virtue** — Whoever recites it three times in the morning will not be afflicted by any calamity before evening, and whoever recites it three times in the evening will not be overtaken by any calamity before morning.

*Verdict:* ________________

### E17. `evening.21`
**Recited 3 times.**

**Arabic**

> رَضِيتُ بِاللَّهِ رَبَّاً، وَبِالْإِسْلاَمِ دِيناً، وَبِمُحَمَّدٍ ﷺ نَبِيًّا

**Transliteration** — Radeetu billahi rabban wabil-islami deenan wabiMuhammadin nabiyya.

**Translation** — I am pleased with Allah as a Lord, and Islam as a religion and Muhammad as a Prophet.

**Citation** — Ahmad, 4/337, No. 18967, Al-Nasa'i in 'Amal Al-Yawm wal-Laylah, No. 4, Ibn Al-Sunni, No. 68, Abu Dawood, 4/318, No. 1531, and Al-Tirmidhi, 5/465, No. 3389. Sheikh Ibn Baz classified it as hasan in Tuhfat Al-Akhyar, p. 39.

**Reported virtue** — Allah has promised that anyone who says this three times every morning or evening will be pleased on the Day of Resurrection.

*Verdict:* ________________

### E18. `evening.22`

**Arabic**

> يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغيثُ أَصْلِحْ لِي شَأْنِيَ كُلَّهُ وَلاَ تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ

**Transliteration** — Ya hayyu ya qayyoom, birahmatika astagheeth, aslih lee sha/nee kullah, wala takilnee ila nafsee tarfata AAayn.

**Translation** — O Ever Living, O Self-Subsisting and Supporter of all, by Your mercy I seek assistance, rectify for me all of my affairs and do not leave me to myself, even for the blink of an eye.

**Citation** — Its chain of transmission is sound (Sahih), Al-Hakim 1/545, see Albani, Sahihut-Targhib wat-Tarhib, 1/273.

*Verdict:* ________________

### E19. `evening.24`

**Arabic**

> أَمْسَيْنا وَأَمْسَى الْمُلْكُ للهِ رَبِّ الْعَالَمَيْنِ، اللَّهُمَّ إِنَّي أسْأَلُكَ خَيْرَ هَذَه اللَّيْلَةِ فَتْحَهَا ونَصْرَهَا، ونُوْرَهَا وبَرَكَتهَا، وَهُدَاهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فيهِا وَشَرَّ مَا بَعْدَهَا

**Transliteration** — Amsayna wa-amsal-mulku lillahi rabbil-AAalameen, allahumma innee as-aluka khayra hathihil-laylah, fat-haha, wanasraha, wanooraha, wabarakataha, wahudaha, wa-aAAoothu bika min sharri ma feeha, washarri ma baAAdaha.

**Translation** — We have reached the evening and at this very time all sovereignty belongs to Allah, Lord of the worlds. O Allah, I ask You for the good of tonight, its triumphs and its victories, its light and its blessings and its guidance, and I take refuge in You from the evil of tonight and the evil that follows it.

**Citation** — Abu Dawud 4/322. Its transmission chain is good (Hasan). See also Ibn Al-Qayyim, Zadul- Ma'ad 2/273.

*Verdict:* ________________

### E20. `evening.26`

**Arabic**

> أمسينا على فطرة الإسلام، وَعَلَى كَلِمَةِ الْإِخْلاَصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ ﷺ، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ، حَنِيفاً مُسْلِماً وَمَا كَانَ مِنَ الْمُشرِكِينَ

**Transliteration** — Amsayna AAala fitratil-islam, waAAala kalimatil-ikhlas, waAAala deeni nabiyyina Muhammad ﷺ, waAAala millati abeena Ibraheem, haneefan musliman wama kana minal-mushrikeen.

**Translation** — We have entered the evening upon the fitrah of Islam, and the word of pure faith, and upon the religion of our Prophet Muhammad ﷺ, and the religion of our forefather Ibraheem, who was a Muslim and of true faith and was not of those who associate others with Allah.

**Citation** — Ahmad, 3/406 and 407, nos. 15360 and 15563, and Ibn Al-Sunni in 'Amal Al-Yawm wal-Laylah, No. 34. See: Sahih Al-Jami', 4/209.

*Verdict:* ________________

### E21. `evening.28`
**Recited 10 times.**

**Arabic**

> لاَ إِلَهَ إِلاَّ اللَّهُ، وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ

**Transliteration** — La ilaha illal-lah, wahdahu la shareeka lah, lahul-mulku walahul-hamd, wahuwa AAala kulli shay-in qadeer.

**Translation** — None has the right to be worshipped except Allah, alone, without partner, to Him belongs all sovereignty and praise, and He is over all things omnipotent.

**Citation** — Sahih Al-Bukhari: 6404, Sahih Muslim: 2693, Al-Nasa'i in 'Amal Al-Yawm wal-Laylah, No. 24. See: Sahih Al-Targhib wal-Tarhib, 1/272, Tuhfat Al-Akhyar by Ibn Baz, p. 44, and its virtue in: p. 146, hadith No. 255. Once when feeling lazy: Abu Dawood, No. 5077, Ibn Majah, No. 3798, Ahmad, No. 8719. See: Sahih Al-Targhib wal-Tarhib, 1/270, Sahih Abi Dawood, 3/957, Sahih Ibn Majah, 2/331, and Zad Al-Ma'ad, 2/377.

**Reported virtue** — Ten times or once when feeling lazy, and whoever says it ten times, it is as if he has freed four souls from the descendants of Isma'il.

*Verdict:* ________________

### E22. `evening.29`
**Recited 10 times.**

**Arabic**

> اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبَيِّنَا مُحَمَّدٍ

**Transliteration** — Allaahumma salli wa sallim 'alaa Nabiyyinaa Muhammadin

**Translation** — O Allaah, send prayers and peace upon our Prophet Muhammad.

**Citation** — It was narrated by Al-Tabarani with two isnads, one of which is good. See: Majma' Al-Zawa'id, 10/120, and Sahih Al-Targhib wal-Tarhib, 1/273 [No. 656], and Da'if Al-Targhib wal-Tarhib, No. 396, and in Al-Silsilah Al-Da'ifah, No. 5788.

**Reported virtue** — The Prophet (ﷺ) said: "Who recites blessings upon me ten times in the morning and ten times in the evening will obtain my intercession on the Day of Resurrection.

*Verdict:* ________________

### E23. `evening.30`
**Recited 3 times.**

**Arabic**

> أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ

**Transliteration** — aAAoothu bikalimatil-lahit-tammati min sharri ma khalaq.

**Translation** — I take refuge in Allah’s perfect words from the evil He has created.

**Citation** — Ahmad 2/ 290, An-Nasa'i, 'Amalul-Yawm wal-Laylah No. 590, At-Tirmidhi 3/187, Ibn As-Sunni No. 68. According to Al-Albani, Ibn Majah's (2/266) chain of transmission is sound (Sahih), and following Ibn Baz 45, At-Tirmidhi's report is good (Hasan).

**Reported virtue** — Whoever recites this three times in the evening will be protected from insect stings

*Verdict:* ________________

### E24. `evening.34`
**Recited 100 times.**

**Arabic**

> سُبْحَانَ اللَّهِ وَبِحَمْدِهِ

**Transliteration** — Subhanal-lahi wabihamdih.

**Translation** — How perfect Allah is and I praise Him.

**Citation** — Muslim 2692.

**Reported virtue** — Whoever recites this one hundred times in the morning and in the evening will not be surpassed on the Day of Resurrection by anyone having done better than this except for someone who had recited it more.

*Verdict:* ________________

---

# 2. Hadith — 5 entries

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

### H1. `intention`

**Arabic**

> إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى

**Translation** — Actions are but by intentions, and every person will have only what they intended.

**Citation** — Ṣaḥīḥ al-Bukhārī 1; Ṣaḥīḥ Muslim 1907 — narrated by ʿUmar ibn al-Khaṭṭāb (raḍiya Allāhu ʿanh)

*Verdict:* ________________

### H2. `hasteningToPrayer`

**Arabic**

> كَانَ الْمُؤَذِّنُ إِذَا أَذَّنَ قَامَ نَاسٌ مِنْ أَصْحَابِ النَّبِيِّ صلى الله عليه وسلم يَبْتَدِرُونَ السَّوَارِيَ

**Translation** — When the Mu'adhin pronounced the Adhan, some of the companions of the Prophet ﷺ would proceed to the pillars of the mosque, hastening.

**Citation** — Ṣaḥīḥ al-Bukhārī 625 — narrated by Anas ibn Mālik

*Verdict:* ________________

### H3. `comfortUsWithPrayer`

**Arabic**

> قُمْ يَا بِلَالُ فَأَرِحْنَا بِالصَّلَاةِ

**Translation** — Stand, O Bilal, and comfort us with the prayer.

**Citation** — Sunan Abī Dāwūd 4986 — graded ṣaḥīḥ by Shuʿayb al-Arnaʾūṭ

*Verdict:* ________________

### H4. `loveForYourBrother`

**Arabic**

> لَا يُؤْمِنُ أَحَدُكُمْ حَتَّى يُحِبَّ لِأَخِيهِ مَا يُحِبُّ لِنَفْسِهِ

**Translation** — None of you truly believes until he wishes for his brother what he wishes for himself.

**Citation** — Ṣaḥīḥ al-Bukhārī 13 — narrated by Anas ibn Mālik

*Verdict:* ________________

### H5. `speakGoodOrBeSilent`

**Arabic**

> مَنْ كَانَ يُؤْمِنُ بِاللَّهِ وَالْيَوْمِ الْآخِرِ فَلْيَقُلْ خَيْرًا أَوْ لِيَصْمُتْ

**Translation** — Whoever believes in Allah and the Last Day should speak good or remain silent.

**Citation** — Ṣaḥīḥ al-Bukhārī 6018 — narrated by Abū Hurayrah

*Verdict:* ________________

---

# 3. The 99 Divine Names — 99 entries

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
| 1 | اللَّه | Allah | The One True God — the name traditionally counted first among the 99 | |
| 2 | الرَّحْمَنُ | Ar-Raḥmān | The Most Merciful (to all creation) | |
| 3 | الرَّحِيمُ | Ar-Raḥīm | The Most Beneficent (to the believers) | |
| 4 | الْمَلِكُ | Al-Malik | The King | |
| 5 | الْقُدُّوسُ | Al-Quddūs | The Free of Deficiencies, the Most Holy | |
| 6 | السَّلاَمُ | As-Salām | The Granter of Safety | |
| 7 | الْمُؤْمِنُ | Al-Mu'min | The Granter of Security | |
| 8 | الْمُهَيْمِنُ | Al-Muhaymin | The Watcher, the Guardian | |
| 9 | الْعَزِيزُ | Al-ʿAzīz | The Mighty | |
| 10 | الْجَبَّارُ | Al-Jabbār | The Compeller | |
| 11 | الْمُتَكَبِّرُ | Al-Mutakabbir | The Supreme | |
| 12 | الْخَالِقُ | Al-Khāliq | The Creator | |
| 13 | الْبَارِئُ | Al-Bāri' | The Originator | |
| 14 | الْمُصَوِّرُ | Al-Muṣawwir | The Fashioner | |
| 15 | الْغَفَّارُ | Al-Ghaffār | The Pardoner | |
| 16 | الْقَهَّارُ | Al-Qahhār | The Overwhelming | |
| 17 | الْوَهَّابُ | Al-Wahhāb | The Giving | |
| 18 | الرَّزَّاقُ | Ar-Razzāq | The Provider | |
| 19 | الْفَتَّاحُ | Al-Fattāḥ | The Opener | |
| 20 | الْعَلِيمُ | Al-ʿAlīm | The Knowing | |
| 21 | الْقَابِضُ | Al-Qābiḍ | The Taker | |
| 22 | الْبَاسِطُ | Al-Bāsiṭ | The Giver, the Extender | |
| 23 | الْخَافِضُ | Al-Khāfiḍ | The Abaser | |
| 24 | الرَّافِعُ | Ar-Rāfiʿ | The Exalter | |
| 25 | الْمُعِزُّ | Al-Muʿizz | The One Who Grants Honor | |
| 26 | الْمُذِلُّ | Al-Mudhil | The One Who Humbles | |
| 27 | السَّمِيعُ | As-Samīʿ | The All-Hearing | |
| 28 | الْبَصِيرُ | Al-Baṣīr | The All-Seeing | |
| 29 | الْحَكَمُ | Al-Ḥakam | The Judge | |
| 30 | الْعَدْلُ | Al-ʿAdl | The Utterly Just | |
| 31 | اللَّطِيفُ | Al-Laṭīf | The Subtle, The Kind | |
| 32 | الْخَبِيرُ | Al-Khabīr | The All-Aware | |
| 33 | الْحَلِيمُ | Al-Ḥalīm | The Forbearing | |
| 34 | الْعَظِيمُ | Al-ʿAẓīm | The Magnificent | |
| 35 | الْغَفُورُ | Al-Ghafūr | The Oft-Forgiving | |
| 36 | الشَّكُورُ | Ash-Shakūr | The Grateful | |
| 37 | الْعَلِيُّ | Al-ʿAliyy | The Most High | |
| 38 | الْكَبِيرُ | Al-Kabīr | The Great | |
| 39 | الْحَفِيظُ | Al-Ḥafīẓ | The Guardian, The Preserver | |
| 40 | الْمُقِيتُ | Al-Muqīt | The Sustainer, The Powerful | |
| 41 | الْحَسِيبُ | Al-Ḥasīb | The Reckoner | |
| 42 | الْجَلِيلُ | Al-Jalīl | The Glorious | |
| 43 | الْكَرِيمُ | Al-Karīm | The Generous | |
| 44 | الرَّقِيبُ | Ar-Raqīb | The Watchful | |
| 45 | الْمُجِيبُ | Al-Mujīb | The Responder | |
| 46 | الْوَاسِعُ | Al-Wāsiʿ | The All-Encompassing, The Liberal Giver | |
| 47 | الْحَكِيمُ | Al-Ḥakīm | The All-Wise | |
| 48 | الْوَدُودُ | Al-Wadūd | The Most Loving | |
| 49 | الْمَجِيدُ | Al-Majīd | The Glorious | |
| 50 | الْبَاعِثُ | Al-Bāʿith | The Reviver | |
| 51 | الشَّهِيدُ | Ash-Shahīd | The Witness | |
| 52 | الْحَقُّ | Al-Ḥaqq | The Absolute Truth | |
| 53 | الْوَكِيلُ | Al-Wakīl | The Guarantor, The Trustee | |
| 54 | الْقَوِيُّ | Al-Qawiyy | The Strong | |
| 55 | الْمَتِينُ | Al-Matīn | The Firm | |
| 56 | الْوَلِيُّ | Al-Waliyy | The Protecting Friend | |
| 57 | الْحَمِيدُ | Al-Ḥamīd | The Praiseworthy | |
| 58 | الْمُحْصِي | Al-Muḥṣī | The Encompasser, The Reckoner of All Things | |
| 59 | الْمُبْدِئُ | Al-Mubdi' | The Originator, The One Who Begins Things | |
| 60 | الْمُعِيدُ | Al-Muʿīd | The Restorer, The One Who Brings Back | |
| 61 | الْمُحْيِي | Al-Muḥyī | The Giver of Life | |
| 62 | الْمُمِيتُ | Al-Mumīt | The Bringer of Death | |
| 63 | الْحَىُّ | Al-Ḥayy | The Ever-Living | |
| 64 | الْقَيُّومُ | Al-Qayyūm | The Self-Sustaining, Sustainer of All | |
| 65 | الْوَاجِدُ | Al-Wājid | The Finder, The One Who Brings Into Existence | |
| 66 | الْمَاجِدُ | Al-Mājid | The Illustrious, The Noble | |
| 67 | الْوَاحِدُ | Al-Wāḥid | The One | |
| 68 | الصَّمَدُ | Aṣ-Ṣamad | The Eternal Refuge, The Master Whom All Depend On | |
| 69 | الْقَادِرُ | Al-Qādir | The Able | |
| 70 | الْمُقْتَدِرُ | Al-Muqtadir | The Powerful | |
| 71 | الْمُقَدِّمُ | Al-Muqaddim | The Expediter, The One Who Brings Forward | |
| 72 | الْمُؤَخِّرُ | Al-Mu'akhkhir | The Delayer | |
| 73 | الأَوَّلُ | Al-Awwal | The First | |
| 74 | الآخِرُ | Al-Ākhir | The Last | |
| 75 | الظَّاهِرُ | Aẓ-Ẓāhir | The Apparent, The Manifest | |
| 76 | الْبَاطِنُ | Al-Bāṭin | The Hidden, The Inner | |
| 77 | الْوَالِي | Al-Wāli | The Governor, The Owner of All Affairs | |
| 78 | الْمُتَعَالِي | Al-Mutaʿāli | The Self-Exalted | |
| 79 | الْبَرُّ | Al-Barr | The Doer of Good, The Source of All Goodness | |
| 80 | التَّوَّابُ | At-Tawwāb | The Ever-Accepting of Repentance | |
| 81 | الْمُنْتَقِمُ | Al-Muntaqim | The Avenger (of the oppressed) | |
| 82 | الْعَفُوُّ | Al-ʿAfuww | The Pardoning | |
| 83 | الرَّءُوفُ | Ar-Ra'ūf | The Compassionate, The Kind | |
| 84 | مَالِكُ الْمُلْكِ | Mālik al-Mulk | The Owner of All Dominion | |
| 85 | ذُو الْجَلاَلِ وَالإِكْرَامِ | Dhū al-Jalāli wal-Ikrām | The Possessor of Glory and Generosity | |
| 86 | الْمُقْسِطُ | Al-Muqsiṭ | The Equitable, The One Who Does Justice | |
| 87 | الْجَامِعُ | Al-Jāmiʿ | The Gatherer | |
| 88 | الْغَنِيُّ | Al-Ghaniyy | The Self-Sufficient, The Rich | |
| 89 | الْمُغْنِي | Al-Mughnī | The Enricher | |
| 90 | الْمَانِعُ | Al-Māniʿ | The Preventer, The Withholder | |
| 91 | الضَّارُّ | Aḍ-Ḍārr | The One Who Ordains Harm (always in relation to His justice/wisdom) | |
| 92 | النَّافِعُ | An-Nāfiʿ | The One Who Benefits | |
| 93 | النُّورُ | An-Nūr | The Light | |
| 94 | الْهَادِي | Al-Hādi | The Guide | |
| 95 | الْبَدِيعُ | Al-Badīʿ | The Incomparable Originator | |
| 96 | الْبَاقِي | Al-Bāqi | The Everlasting | |
| 97 | الْوَارِثُ | Al-Wārith | The Inheritor of All | |
| 98 | الرَّشِيدُ | Ar-Rashīd | The Guide to the Right Path | |
| 99 | الصَّبُورُ | Aṣ-Ṣabūr | The Most Patient | |

---

# 4. Family clips — 35 clips, 161 screens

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

### C1. Why we wash before we pray

*`ready.why-we-wash` — series: gettingReady — age band: young*

1. Before we pray, we wash. This washing is called wudu.
2. It cleans our hands, our face and our feet.
3. It also helps us slow down and get ready inside.
4. By the time we finish, we are calm and ready to stand and pray.

*Verdict:* ________________

### C2. Wudu, step by step

*`ready.wudu-steps` — series: gettingReady — age band: young*

1. First, we decide in our heart that we are making wudu, and we say Bismillah.  
    **Arabic shown:** بِسْمِ اللَّٰهِ
2. Wash both hands up to the wrists, three times.
3. Rinse the mouth three times.
4. Rinse the nose three times.
5. Wash the whole face three times.
6. Wash each arm up to the elbow, three times. Right arm first.
7. With wet hands, wipe over the head.
8. Wipe the ears.
9. Wash each foot up to the ankle, three times. Right foot first.
10. That's wudu. Now we are ready to pray.

*Verdict:* ________________

### C3. What breaks wudu

*`ready.what-breaks-wudu` — series: gettingReady — age band: older*

1. Once you have made wudu, it stays with you. You can pray more than once with it.
2. Going to the bathroom breaks it.
3. So does passing wind.
4. And falling deeply asleep.
5. If that happens, you simply make wudu again. It is not a big deal — it happens to everyone.

*Verdict:* ________________

### C4. Facing the Qibla

*`ready.qibla` — series: gettingReady — age band: young*

1. When we pray, we all face the same direction. It's called the Qibla.
2. It points to the Kaaba, in Makkah.
3. Wherever you are in the world, the Qibla points there.
4. So Muslims everywhere are facing one place at the same time.
5. You can find it on the Qibla screen in this app.

*Verdict:* ________________

### C5. Finding a clean place to pray

*`ready.clean-place` — series: gettingReady — age band: young*

1. You don't need a special room to pray. You just need a clean spot.
2. A prayer mat is nice, but a clean floor or a towel works too.
3. Somewhere quiet helps, so you can think about what you're saying.
4. Clean clothes, a clean place, facing the Qibla. That's all you need.

*Verdict:* ________________

### C6. Standing: the takbir

*`ready.takbir` — series: gettingReady — age band: young*

1. Prayer begins standing up, facing the Qibla.
2. You raise your hands and say Allahu Akbar — Allah is the Greatest.  
    **Arabic shown:** اللَّٰهُ أَكْبَر
3. From that moment, you are in prayer.
4. Then you read from the Quran, starting with Surah Al-Fatiha.

*Verdict:* ________________

### C7. Ruku — bowing

*`ready.ruku` — series: gettingReady — age band: young*

1. After reading, you bow. This is called ruku.
2. Your back is flat and your hands rest on your knees.
3. While bowing, you say words praising Allah.
4. Then you stand back up straight again.

*Verdict:* ________________

### C8. Sujud — going down

*`ready.sujud` — series: gettingReady — age band: young*

1. From standing, you go all the way down. This is sujud.
2. Seven parts touch the ground: your forehead, your nose, both hands, both knees and your toes.
3. Here you praise Allah again, quietly.
4. You sit up, then go down a second time.
5. That whole set — standing, bowing, and down twice — is one rakah.

*Verdict:* ________________

### C9. Sitting, and the salaam

*`ready.tashahhud` — series: gettingReady — age band: older*

1. At the end, you sit.
2. You say the tashahhud — words of greeting and testimony.
3. Then you turn your head to the right and say As-salamu alaykum wa rahmatullah.  
    **Arabic shown:** السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّٰه
4. And to the left, and say it again.
5. The prayer is finished.

*Verdict:* ________________

### C10. If you lose count

*`ready.lose-count` — series: gettingReady — age band: older*

1. Sometimes you're praying and you forget which rakah you're on.
2. That's normal. It happens to grown-ups too.
3. You don't start again from the beginning.
4. There is a way to fix it, with two extra sujud at the end. An adult can show you how.
5. Forgetting doesn't ruin your prayer.

*Verdict:* ________________

### C11. Why we pray five times

*`times.why-five` — series: fiveTimes — age band: young*

1. Muslims pray five times every day.
2. The five times are spread right across the day, from before sunrise until night.
3. So no matter how busy the day gets, we keep coming back.
4. Each prayer is a small pause. A moment to stop and remember Allah.

*Verdict:* ________________

### C12. The adhan

*`times.the-adhan` — series: fiveTimes — age band: young*

1. When a prayer time begins, the adhan is called.
2. You might hear it from a mosque, or from an app like this one.
3. It's a call — a way of telling everyone that it's time.
4. When we hear it, we finish what we're doing and get ready to pray.

*Verdict:* ________________

### C13. Fajr, before the sun

*`times.fajr` — series: fiveTimes — age band: young*

1. Fajr is the first prayer of the day.
2. It comes when the sky first starts to lighten, before the sun rises.
3. It's the hardest one for most people, because we're asleep.
4. Fajr is two rakʿahs — the shortest of the five.
5. Waking up for it is how the day starts quietly, before anything else.

*Verdict:* ________________

### C14. Dhuhr, in the middle of the day

*`times.dhuhr` — series: fiveTimes — age band: young*

1. Dhuhr comes after the sun has passed the very top of the sky.
2. It lands in the middle of school, or work, or play.
3. So we stop, right in the middle of a busy day.
4. Dhuhr is four rakʿahs.

*Verdict:* ________________

### C15. Asr, in the afternoon

*`times.asr` — series: fiveTimes — age band: young*

1. Asr comes later in the afternoon, when shadows are getting long.
2. It's often the middle of playing, or homework.
3. Asr is four rakʿahs.
4. It's easy to let this one slip past, so it helps to watch the time.

*Verdict:* ________________

### C16. Maghrib, at sunset

*`times.maghrib` — series: fiveTimes — age band: young*

1. Maghrib comes just after the sun has set.
2. Its time is shorter than the others, so we pray it soon after it begins.
3. Maghrib is three rakʿahs.
4. In Ramadan, this is also when the fast is broken.

*Verdict:* ________________

### C17. Isha, at night

*`times.isha` — series: fiveTimes — age band: young*

1. Isha is the last prayer of the day, once night has properly fallen.
2. The day is finished. Everything is quieter.
3. Isha is four rakʿahs.
4. Then the day is complete, and it's time to rest.

*Verdict:* ________________

### C18. What if I miss one?

*`times.missed-one` — series: fiveTimes — age band: older*

1. Sometimes a prayer gets missed. You fall asleep, or you forget.
2. It isn't a disaster, and you aren't in trouble.
3. You pray it when you remember, and then carry on with the day.
4. What matters is coming back to it, not being perfect.

*Verdict:* ________________

### C19. Bismillah

*`words.bismillah` — series: smallWords — age band: young*

1. Bismillah means: in the name of Allah.  
    **Arabic shown:** بِسْمِ اللَّٰهِ
2. We say it before we eat.
3. Before we go out.
4. Before we start almost anything.
5. It's a small way of remembering who gave us the thing we're about to do.

*Verdict:* ________________

### C20. Alhamdulillah

*`words.alhamdulillah` — series: smallWords — age band: young*

1. Alhamdulillah means: all praise belongs to Allah.  
    **Arabic shown:** الْحَمْدُ لِلَّٰه
2. We say it after we eat.
3. When something good happens.
4. And when we're just feeling well and safe.
5. It's how we say thank you for things we didn't make ourselves.

*Verdict:* ________________

### C21. SubhanAllah

*`words.subhanallah` — series: smallWords — age band: young*

1. SubhanAllah means: how perfect Allah is.  
    **Arabic shown:** سُبْحَانَ اللَّٰه
2. We say it when we see something amazing.
3. A sky full of stars.
4. Or something very small and very clever, like a leaf.
5. It's the word for when you notice how remarkable something is.

*Verdict:* ________________

### C22. Astaghfirullah

*`words.astaghfirullah` — series: smallWords — age band: older*

1. Astaghfirullah means: I ask Allah to forgive me.  
    **Arabic shown:** أَسْتَغْفِرُ اللَّٰه
2. We say it when we've done something wrong.
3. Everyone makes mistakes. Everyone says it.
4. Saying it means you noticed, and you want to do better.
5. It isn't a punishment. It's a way back.

*Verdict:* ________________

### C23. Assalamu alaykum

*`words.salam` — series: smallWords — age band: young*

1. Assalamu alaykum means: peace be upon you.  
    **Arabic shown:** السَّلَامُ عَلَيْكُمْ
2. It's how Muslims greet each other.
3. The reply is wa alaykumu s-salam — and peace be upon you too.  
    **Arabic shown:** وَعَلَيْكُمُ السَّلَامُ
4. So the very first thing you say to someone is a wish for their peace.

*Verdict:* ________________

### C24. In sha Allah

*`words.inshallah` — series: smallWords — age band: young*

1. In sha Allah means: if Allah wills.  
    **Arabic shown:** إِنْ شَاءَ اللَّٰهُ
2. We say it about things we plan to do later.
3. Because nobody knows for certain what tomorrow will bring.
4. It doesn't mean maybe. It means we intend to — and Allah decides.

*Verdict:* ________________

### C25. Masha Allah

*`words.mashallah` — series: smallWords — age band: young*

1. Masha Allah means: what Allah has willed.  
    **Arabic shown:** مَا شَاءَ اللَّٰهُ
2. We say it when we see something good.
3. Someone did well, or something is beautiful.
4. It's a way of admiring something without envying it.

*Verdict:* ________________

### C26. Jazak Allahu khayran

*`words.jazakallah` — series: smallWords — age band: older*

1. Jazak Allahu khayran means: may Allah reward you with good.  
    **Arabic shown:** جَزَاكَ اللَّٰهُ خَيْرًا
2. It's what we say instead of just thank you.
3. You're not only thanking them — you're asking for good for them.
4. It's a bigger thank you than it looks.

*Verdict:* ________________

### C27. The moon tells the months

*`year.the-moon` — series: theYear — age band: older*

1. The Islamic year has twelve months, just like the one at school.
2. But these months follow the moon, not the sun.
3. A new month begins when the new crescent moon is seen.
4. That makes the Islamic year a little shorter, so Ramadan moves earlier each year.

*Verdict:* ________________

### C28. Ramadan

*`year.ramadan` — series: theYear — age band: young*

1. Ramadan is the ninth month of the Islamic year.
2. Grown-ups fast — no food or drink from dawn until sunset.
3. Before dawn there's suhoor, and at sunset the fast is broken at iftar.
4. Families eat together, and the whole month feels different.
5. Children aren't required to fast. Many try a little, and that's lovely too.

*Verdict:* ________________

### C29. Why we fast

*`year.why-we-fast` — series: theYear — age band: older*

1. Fasting means going without food and drink for the day.
2. Feeling hungry reminds us of people who feel that way often.
3. It also teaches patience — you want something, and you wait.
4. And it isn't only the stomach. We try to be kinder with our words too.

*Verdict:* ________________

### C30. Eid al-Fitr

*`year.eid-al-fitr` — series: theYear — age band: young*

1. When Ramadan ends, it's Eid al-Fitr.
2. It begins on the first day of the next month, Shawwal.
3. There's a special prayer in the morning, and everyone dresses up.
4. Families visit each other. Children are given gifts.
5. It's a thank-you at the end of a whole month of trying.

*Verdict:* ________________

### C31. Hajj

*`year.hajj` — series: theYear — age band: older*

1. Hajj is the journey to Makkah.
2. It happens in Dhul Hijjah, the last month of the Islamic year.
3. Millions of people go, from everywhere in the world, all at once.
4. They wear simple white clothes, so nobody can tell who is rich or poor.
5. Every Muslim who is able tries to go once in their life.

*Verdict:* ________________

### C32. Laylat al-Qadr

*`year.laylat-al-qadr` — series: theYear — age band: older*

1. In the last ten nights of Ramadan there is one very special night: Laylat al-Qadr, the Night of Decree.
2. It's the night the Quran first began to be revealed.
3. The Quran itself says this night is better than a thousand months.
4. Nobody knows exactly which night it is — so people stay up praying on several of them.
5. A quiet night, when something enormous happened.

*Verdict:* ________________

### C33. Jumu'ah — Friday

*`year.jumuah` — series: theYear — age band: young*

1. Friday is the special day of the week for Muslims.
2. In the middle of the day, people gather at the mosque.
3. The imam gives a talk, called the khutbah. Everyone listens quietly.
4. Then everyone prays together, side by side, in rows.
5. For many families it's the one prayer of the week everyone goes to together.

*Verdict:* ________________

### C34. Zakat — sharing what we have

*`year.zakat` — series: theYear — age band: young*

1. Once a year, Muslims who have savings give a part of them away.
2. This giving is called zakat. It goes to people who need it.
3. The idea is simple: what we have isn't only for us.
4. Giving some away is part of keeping the rest.

*Verdict:* ________________

### C35. Eid al-Adha

*`year.eid-al-adha` — series: theYear — age band: young*

1. Eid al-Adha comes during the days of Hajj.
2. Like the other Eid, it starts with a prayer in the morning.
3. Families share meat with neighbours and with people in need.
4. The sharing is the point — it's a festival about giving away, not keeping.

*Verdict:* ________________

---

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
