# Google Play kit

Everything the Play Console asks for to list Salpak Generals! (`com.dragonscalegames.salpakan`).
`python tools/store/play_upload.py` gathers it with the app bundle into one folder to upload from,
`play_store_upload/` (git-ignored). Build, signing and the release tracks are in `docs/android.md`;
the money side in the web repo's `docs/monetization.md`. Specs checked on 2026-10-27 against
<https://support.google.com/googleplay/android-developer/answer/9866151> (graphics, screenshots,
preview video), <https://support.google.com/googleplay/android-developer/answer/1153481> and
<https://support.google.com/googleplay/android-developer/answer/16430488> (one-time products);
`tools/store/check_kits.py` enforces them.

## Upload checklist

### Grow users → Store presence → Store listings → Default store listing

| Console field | File | Spec it meets |
|---|---|---|
| App name | `listing/title.txt` | 30 characters max; no "free", "best", "#1" and the like (metadata policy) |
| Short description | `listing/short_description.txt` | 80 characters max; the same banned words |
| Full description | `listing/full_description.txt` | 4,000 characters max (3,000+ recommended); sections with bullets |
| Translations (Manage translations → Add your own translations) | `listing/translations/<code>/` (`fil`, `es-419`, `pt-BR`, `id`): title, short and full description | The same limits; each lists the five languages the game plays in |
| App icon | `graphics/icon_512.png` | 512 x 512, 32-bit PNG with alpha, under 1 MB; square (Play masks the corners) |
| Feature graphic | `graphics/feature_graphic_1024x500.png` | 1024 x 500, 24-bit PNG, no alpha; logo left of centre (a play button covers the middle when there is a video) |
| Video (YouTube URL) | `../shared/video/trailer_1920x1080.mp4` uploaded to YouTube | Public or unlisted, not monetized, not age-restricted, embeddable; real gameplay in the first 10 seconds (it starts at 3 s); no price or "free" (the end card carries none since 2026-12-02) |
| Phone screenshots | `screenshots/phone/01..08_*_1920x1080.jpg` | 2–8; JPEG, no alpha; 16:9; sides 320–3,840 px; game screenshots 1920 x 1080 landscape (promotion-eligible); captions under 20 % of the image |
| 7-inch tablet screenshots | `screenshots/tablet_7in/*.jpg` | up to 8; 16:9; 1920 x 1080 |
| 10-inch tablet screenshots | `screenshots/tablet_10in/*.jpg` | up to 8; 16:9; 2560 x 1440 (sides 1,080–7,680 px) |
| Foldable screenshots, inner 1:1 | `screenshots/foldable_1x1/*.jpg` | exactly 1:1, 2106 x 2106 (Google's suggested size); optional until April 2027, then at least one |
| Foldable screenshots, inner 4:3 | `screenshots/foldable_4x3/*.jpg` | exactly 4:3 landscape, 2688 x 2016; optional until April 2027, then at least one. Games need no outer-screen set (the phone set covers it) |
| Alt text for each image | `screenshots/alt_text.txt` | 140 characters max each |
| App category | **Game → Board** | |
| Tags | Abstract strategy, Board, Strategy, Tactics, and Multiplayer if offered (Play's list, 5 at most; no "Chess": tags must describe the game) | |
| Contact email | `[OWNER: support email]` (required, shown publicly) | |
| Website | <https://dragonscalegames.digital> | |
| Privacy policy | <https://dragonscalegames.digital/privacy> (App content → Privacy policy) | required; covers the Android app, AdMob and account deletion |

**Keywords (2026-12-15, from the owner's research in `docs/aso/`, not in git).** The title carries
"Generals"; the short description "strategy board game", "hidden ranks" and "3D"; the full
description says "strategy board game" 2–3 times. The board game's other, better-known name appears
only in the full descriptions, descriptively ("known as …", a Q&A), at most 4 times, and never in
the title, short description, icon, screenshots or captions; trademarked game names never appear
(the list is in `tools/store/check_kits.py`, which enforces both). Refresh the listing every 6–8 weeks with the game's
updates.

The phone set shows the phone layout (rendered as a 932 x 430 dp phone at 2.5x); the tablet sets
show the layout a 1280 x 800 dp Android tablet gets. Captions: `../shared/screenshot_captions.json`.

### Policy and programs → App content

| Form | File |
|---|---|
| Data safety | `questionnaires/data_safety.md` |
| Content rating (IARC), target audience, ads, app access | `questionnaires/content_rating_and_audience.md` |
| Facts behind the answers | `../shared/data_and_content_facts.md` |

### Monetize with Play → Products → One-time products

| What | File |
|---|---|
| The six products (ids, titles, descriptions, USD prices, kind) | `in_app_products/products.csv` (a checklist: Play Console stopped importing CSV on 19 May 2025) |
| The same as API resources, for `monetization.onetimeproducts.batchUpdate` (Google Play Developer API v3) | `in_app_products/one_time_products.json` |
| Which product pays for each of the 1,540 paid cosmetics | `in_app_products/item_tier_map.json` (and `../shared/pricing/cosmetic_prices.csv`) |

Create each product in the console: product id, name (55 max, 25 shows everywhere), description
(200 max), then a purchase option (id `buy`, type **Buy**, backwards compatible), then the US
price and **Bulk edit pricing** to fill the other countries. Play has no consumable switch: the
app consumes the five tiers and acknowledges `remove_ads` (`core/Store.gd`). Products can only be
created once a build with the billing plugin is on a testing track.

### Test and release

Release notes: `listing/release_notes_1.0.0.txt`, in Play's format: one `<en-US>`, `<fil>`, `<es-419>`, `<pt-BR>`, `<id>` block per language, 500 characters each. Paste the whole file into the release's notes box.
Rewrite them for each new bundle (versionCode 8: the game in five languages).

## Blockers before Google reviews the app (owner)

- **Support email**: a real address for the listing and the IARC form (none is invented here).
- **Reviewer login** for App access (`questionnaires/content_rating_and_audience.md`).
- **AdMob**: the studio's app ID is in the bundle and its two ad units are the server's defaults
  (since 2026-12-02). Add your phones as test devices in AdMob, and make sure
  <https://dragonscalegames.digital/app-ads.txt> is live.
- The promo video's end card says "Free to play". Play's metadata policy bans words like "free" in
  the icon, title, feature graphic and screenshots; it doesn't list videos, but if a reviewer
  objects, cut the end card off the YouTube upload (`tools/store/make_trailer.py`, `cards=False`).
- New personal accounts: a closed test with 12 testers for 14 days before production.
