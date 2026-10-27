# Steam kit

Everything the Steamworks store page and library ask for. The build, GodotSteam and the launch
steps are in `docs/steam.md`; the money side in the web repo's `docs/monetization.md` → Steam.
Specs checked on 2026-10-27 against <https://partner.steamgames.com/doc/store/assets/standard>,
<https://partner.steamgames.com/doc/store/assets/libraryassets>,
<https://partner.steamgames.com/doc/store/assets/community>,
<https://partner.steamgames.com/doc/store/assets/rules>,
<https://partner.steamgames.com/doc/store/trailer> and
<https://partner.steamgames.com/doc/store/page/description>; `tools/store/check_kits.py` enforces
them.

Valve's rules followed: capsules show only the art and the game's name (no quotes, awards,
discount or other text); the library hero has no text or logo; the library logo is the logotype
alone on transparency; screenshots show only gameplay, with no marketing text; no links in the
description.

## Upload checklist (Steamworks → app → Store presence → Edit store page / Graphical assets)

### Store assets

| Steamworks field | File | Spec |
|---|---|---|
| Header capsule | `store_capsules/header_capsule_920x430.jpg` | 920 x 430 |
| Small capsule | `store_capsules/small_capsule_462x174.jpg` | 462 x 174; the logo nearly fills it (row layout of the logo) |
| Main capsule | `store_capsules/main_capsule_1232x706.jpg` | 1232 x 706 |
| Vertical capsule | `store_capsules/vertical_capsule_748x896.jpg` | 748 x 896 |
| Page background (optional) | `store_capsules/page_background_1438x810.jpg` | 1438 x 810, ambient (blurred arena) |
| Screenshots | `screenshots/01..10_*_1920x1080.jpg` | at least 5; 1920 x 1080, 16:9; gameplay only; mark at least 4 "suitable for all ages" (all are) |
| Trailer | `../shared/video/trailer_1920x1080.mp4` | 1920 x 1080, 30 fps, H.264 High at about 5.5 Mbps (Valve: 5,000+ kbps), AAC stereo 48 kHz, 16:9; starts with gameplay after a 3 s title card |

Screenshot order: battle, the VS clash, the Spy's win, aiming a powerup, a neon arena with a tilted
view, a powerup card up close, Boot Camp, My Board, victory with rewards, the controller pointer.

### Library assets

| Steamworks field | File | Spec |
|---|---|---|
| Library capsule | `library/library_capsule_600x900.jpg` | 600 x 900 |
| Library header | `library/library_header_920x430.jpg` | 920 x 430 (same art as the store header) |
| Library hero | `library/library_hero_3840x1240.jpg` | 3840 x 1240, no text or logo; the board in the centre safe area |
| Library logo | `library/library_logo_973x720.png` | PNG with transparency, 720 tall ("1280 wide and/or 720 tall"); place it "centered bottom" or "left bottom" |

### Community / client icons

| Steamworks field | File | Spec |
|---|---|---|
| App icon | `icons/app_icon_184x184.jpg` | 184 x 184 JPG |
| Shortcut icon | `icons/shortcut_icon_512x512.png` (or `icons/shortcut_icon.ico`, 16–256 px) | 256 or 512 square, ICO or PNG (Steam makes the .ico from a PNG) |

### Store page text and settings

| Field | File |
|---|---|
| Game name | `store_page/game_name.txt` |
| Short description (top of the page, plain text) | `store_page/short_description.txt` (300 characters max in the editor) |
| About this game (BBCode: `[h2]`, `[b]`, `[list]`) | `store_page/about_this_game.txt` |
| Tags, genre, languages, controller support, system requirements, links | `store_page/tags_and_settings.md` |
| Content survey, AI-content disclosure, in-game purchases | `questionnaires/content_survey.md` |

### Prices

| What | File |
|---|---|
| Every paid cosmetic as the server sells it through Steam (USD cents, the tier's `itemid`) | `pricing/cosmetics_usd.json` |
| The same with the Google Play tiers, as a table | `../shared/pricing/cosmetic_prices.csv` |

Nothing is created per item in Steamworks: the server opens each order with Steam's in-game
purchase API (`ISteamMicroTxn/InitTxn`) using the tier's item id 1–5, the item's name and its USD
price; **Steam converts USD to the player's wallet currency**. The game itself is free (a "Free"
app in Steam Direct). No Ads is never sold on Steam.

## Blockers (owner)

- Steamworks account, the $100 app fee and Valve's 30-day wait; the app id into the server
  (`STEAM_APP_ID`, `STEAM_PUBLISHER_KEY`) and the game (`core/SteamApp.gd`).
- **Privacy policy URL** and **support email/URL** (`store_page/tags_and_settings.md`).
- The AI-content disclosure answer (`questionnaires/content_survey.md`).
- Measure the Windows export and correct the system requirements.
- The store page must be visible as Coming Soon for at least two weeks before release.
