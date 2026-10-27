# Store kits

Everything needed to list Salpakan Tactics! on each store, one folder per platform: the images at
the exact sizes, the trailer, the listing text within each field's limit, the product and price
files, and the answers to each store's questionnaires, read from what the code actually does.
Each folder's README is an upload checklist: every file, the console field it goes in, the spec
it meets and where that spec comes from (checked 2026-10-27).

`.gdignore` keeps Godot from importing anything here, so none of it reaches the game's builds.

| Folder | For |
|---|---|
| [`google_play/`](google_play/README.md) | Play Console: icon, feature graphic, phone and tablet screenshots, listing text, Data safety, IARC, ads, the six one-time products |
| [`steam/`](steam/README.md) | Steamworks: store and library capsules, hero, logo, icons, ten screenshots, the page text, tags, system requirements, content survey, cosmetic prices for Steam's in-game purchases |
| [`app_store/`](app_store/README.md) | App Store Connect (the iOS app comes later): icon, iPhone 6.9"/6.5"/6.3" and iPad 13" screenshots, app previews, metadata, privacy labels, age rating, in-app purchases |
| [`web/`](web/README.md) | The game's own site and link previews (Open Graph), itch.io-style portals, a press kit |
| [`consoles/`](consoles/README.md) | Nintendo, PlayStation, Xbox: how to apply; their specs are under NDA, so nothing is generated yet |
| `shared/` | What several stores reuse: key art (clean and with the logo), the logo and icon masters, the trailer, screenshot captions, every cosmetic's price, and the facts behind every privacy and rating form (`data_and_content_facts.md`) |

## What still needs the owner

Nothing here invents an email address, a URL or an answer only the owner can give. Placeholders
look like `[OWNER: ...]`. Before any store review:

1. **Privacy policy URL**: every store requires one; the website has none yet.
2. **Account deletion** in the game and on the web (Google Play and Apple require it).
3. **Support email / support URL**, developer and publisher names, the website address.
4. **Store accounts**: Google Play Console ($25), Steamworks ($100 per app, 30-day wait), Apple
   Developer Program ($99/year); console programs for consoles.
5. Reviewer test logins (Play "App access", App Review notes).
6. Answers only the owner can give: Steam's AI-content disclosure; whether app events go to Meta
   (changes Data safety and Apple's tracking label); whether the email list is used for marketing.
7. Builds: the Play Billing and AdMob plugins (Android), GodotSteam and a Windows export (Steam),
   the iOS export (App Store).

## Rebuilding everything

One command remakes every render, the videos, the art, the price files and the check:

```sh
python tools/store/build.py --godot <path to Godot 4.7.2 console exe> [--wrap "bash <render lock script>"]
```

It runs Godot offline (no login, no server), writes the renders to `build/store_renders/`
(git-ignored) and then fills these folders. Partial runs: `--steps compose,check` (art only, from
the existing renders), `--steps pricing` (after the catalog's prices change), `--steps trailer`.
Details: [`tools/store/README.md`](../tools/store/README.md).

What to edit, then rebuild:

| To change | Edit |
|---|---|
| Screenshot captions (and Play alt text) | `shared/screenshot_captions.json` |
| Which looks the shots wear, the staging | `tests/StoreShots.gd` (`SHOT_LOOKS`, `LOOK_SHOTS`) |
| Layout, colours, fonts of the art | `tools/store/compose.py` |
| The trailer's script and captions | `tests/TrailerScene.gd`, `tools/store/make_trailer.py` |
| Prices | the game's catalog (`core/cosmetics/CosmeticCatalog.gd`), exported with `tests/ShopShots.tscn -- --catalog` to the web repo's `docs/cosmetics_catalog.json`, then `--steps pricing` |
| Listing text | the `.txt` files (then `--steps check` for the limits) |

`python tools/store/check_kits.py` alone re-checks sizes, formats, alpha, text limits, banned
words and the videos.

## Not in git

`app_store/previews/*.mp4` (about 19 MB each) are ignored: `python tools/store/make_trailer.py
--only=iphone,ipad` remakes them. The trailer (`shared/video/trailer_1920x1080.mp4`, about 33 MB)
is committed.
