# Privacy Policy — Rahmah

**Last updated: 7 October 2026**

Rahmah is a prayer companion for iPhone: prayer times, Qibla direction, Quran,
supplications, and a section of narrated clips for children.

**Rahmah has no account and no server of its own, and does not itself receive
personal data.** This policy explains that in detail, including the few cases —
location among them — where the app talks to someone else's service on your
behalf.

---

## What Rahmah receives, and what your phone sends elsewhere

Rahmah itself receives nothing from you. There is no sign-up, no login, no email
address, no analytics, no advertising, and no third-party tracking of any kind.
We operate no server that receives your information, so there is no database of
users to leak, sell, or hand over.

Some features do send information from your phone directly to other companies'
services: your coordinates (to Apple, and, if you search for places to pray
nearby, to OpenStreetMap's Overpass service and to Apple Maps), a typed city name
(to Apple), and the number of a Quran surah you open. They are all listed below.
Those services' own privacy policies govern what they do with it; Rahmah does not
receive it and does not control it.

## What stays on your device

All of the following is stored only on your iPhone, and is deleted when you
delete the app:

- **Prayer logs** — which prayers you marked as prayed, and when
- **Reflections** — anything you write in the Journey tab
- **Settings** — calculation method, madhhab, location, reminders, language
- **Family section usage** — the daily viewing minutes counter, kept so the limit
  you set can be enforced

Your prayer logs and reflections are stored using Apple's on-device database
(SwiftData). Settings are stored in a private container shared between the app
and its Home Screen widgets, so the widgets can show the same times. Rahmah does
not upload any of this stored data. Your location is also used live for the
lookups described under Location below.

You can delete your prayer history at any time from **More → Privacy → Delete
prayer history**, and you can turn prayer logging off entirely — times, Qibla
and reminders keep working without it.

## Location

Rahmah asks for your location to calculate accurate prayer times and the
direction of the Qibla. Both calculations happen on your device.

Two honest details:

1. **Showing your city's name uses Apple.** To turn coordinates into a place
   name, the app uses Apple's geocoding service, which means iOS sends those
   coordinates to Apple. That request is between your iPhone and Apple, governed
   by [Apple's Privacy Policy](https://www.apple.com/legal/privacy/). Rahmah
   never receives or stores the result beyond the city name shown on screen.
2. **You can avoid the location lookup for prayer times.** Search for your city
   by name instead of using GPS. Your phone's location is then not used for that
   purpose, though Apple's geocoding service receives the city name you type.
   This applies only to setting up prayer times; nearby search, below, is
   separate.

Searching for places to pray nearby is a third case, and only happens when you
press a search button:

3. **Nearby search sends your coordinates to two services.** Your phone's current
   coordinates go to the OpenStreetMap Overpass API to find mapped mosques and
   prayer rooms. To work out walking times, your coordinates and the coordinates
   of up to five of those places go to Apple Maps. Like any internet request,
   these reveal your device's network address to the service. Rahmah does not
   receive them and does not control what those services keep; see their own
   privacy policies. Results show "Map data © OpenStreetMap contributors".

We never transmit your location to any server of ours, because we do not have
one.

## When the app contacts other services

Rahmah works offline apart from a few optional features. None of them sends a
Rahmah account or identifier — there is none — but nearby search does send your
coordinates, as described above.

| Feature | Service | What is sent |
|---|---|---|
| Quran reading and recitation | [alquran.cloud](https://alquran.cloud) | The surah number you opened |
| Quran in the IndoPak script | [quran.com](https://quran.com) | The surah number you opened, only while that script is selected |
| Nearby prayer spaces | [OpenStreetMap Overpass API](https://overpass-api.de) | Your current coordinates, to find mosques nearby |
| Walking times to nearby prayer spaces | Apple Maps (MapKit) | Your current coordinates and those of up to five nearby places |

If you never open the Quran tab or search for nearby prayer spaces, the app makes
no network requests beyond the lookups described above.

## Children

Rahmah includes a Family section with short narrated clips for children. It is
built to be safe by construction rather than by policy:

- No advertising, ever
- No autoplay into recommended content, and no algorithmic feed
- Rahmah receives no data about the child, and there is no account
- No web browsing, links out, or user-generated content
- Access is behind a grown-up question, with a daily time limit a parent sets

The clips are rendered on the device from text and illustrations shipped inside
the app. Nothing is streamed, and nothing about a child's viewing is transmitted.

## Notifications

Prayer reminders are scheduled locally by your iPhone. There is no push server,
and no notification passes through us.

## Your rights

Rahmah operates no server and holds no data about you, so there is nothing on our
side to disclose, correct, export, or erase on request. Deleting the app removes
everything Rahmah stored on your phone.

Information your phone sends to Apple, OpenStreetMap or alquran.cloud, as listed
above, is held by them and not by Rahmah. If you are covered by the GDPR, UK GDPR,
CCPA, or the UAE's data protection law and want to exercise rights over that
information, contact those services.

## Third-party components

Rahmah uses the open-source Lottie library to display animations. It is bundled
into the app and the animations ship inside it; Rahmah does not load them over the
network.

## Changes

If this policy changes, the date at the top changes with it, and the updated
version appears at this address.

## Contact

Questions about privacy in Rahmah: **justali987@gmail.com**
