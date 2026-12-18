# Store kit tools

Make `store_kits/` (see its README for what each store gets). Python 3 with Pillow, ffmpeg (for
the videos) and Godot 4.7.2 with a real renderer.

```sh
python tools/store/build.py --godot <godot console exe> [--wrap "bash <render_lock.sh>"] [--steps renders,trailer,compose,pricing,check]
```

| File | What it does |
|---|---|
| `build.py` | Runs the steps below in order |
| `render_svg.gd` | Headless Godot: the logo, its layers and the icons from the brand SVGs at any width (ThorVG) |
| `../../tests/StoreShots.gd` (`.tscn`) | The game's screens with fake players and no server, at desktop, phone and tablet layouts (`--set`, `--css`; the window is the device's size times a scale), plus the 3D board alone at any size off screen (`--set=looks --size=WxH`) for the key art |
| `../../tests/TrailerScene.gd` (`.tscn`) | A scripted 50-second game for the trailer, at a fixed 30 fps: it saves every frame and prints markers |
| `make_trailer.py` | Records TrailerScene (three layouts), cuts it at the markers, adds captions, title and end cards and the game's CC0 music, encodes H.264 + AAC |
| `../../tests/SiteMediaShots.gd` (`.tscn`) | The 3D board alone for the studio website: a still per arena (`--set=arenas`) and frames of a slow tour over a few arenas (`--set=tour`, with `--fixed-fps 30`) |
| `site_media.py` | The website's pictures and videos (`website/public/`): screenshots at 1920 and 960, the arena strip, the hero's tour loop, short clips from the trailer's take, the trailer for the web |
| `compose.py` | Draws every store image in the brand's look from the renders |
| `google_ads.py` | Google Ads App campaign images (1200x628, 1200x1200, 1200x1500), the trailer framed square and portrait, and the ad texts, into `google_ads_upload/` |
| `build_pricing.py` | Product and price files from `docs/cosmetics_catalog.json` (web repo) |
| `check_kits.py` | Checks every image's size, format and alpha, every text's limit, banned words and the videos |
| `play_upload.py` | Gathers the Google Play kit and the signed app bundle into `play_store_upload/` (git-ignored), numbered in the Play Console's order, the answers and the in-app products as plain text |

Renders go to `build/store_renders/` (git-ignored): `svg/`, `desktop/`, `phone/`, `tablet43/`,
`tablet1610/`, `key/`, `video/`, `site/`.

## Rules the renders keep

- **Offline.** Every Godot run passes `--api-url=http://127.0.0.1:9`: this PC's saved login isn't
  loaded and nothing reaches the live server. `StoreShots` and `TrailerScene` refuse to run
  without it. Fake players and chat use made-up names.
- **Nothing saved.** Looks, graphics quality and text size are set in memory; a full build leaves
  the game's `user://` files (settings, loadout, login) as they were.
- **One Godot at a time**, with sound off: on the dev PC pass the shared render lock as `--wrap`.
- **Real gameplay.** Every screenshot and video frame is the game drawing itself; the shots stage
  a mid-game position through the practice arbiter, and the AI's replies in the trailer are its own.
- **Evergreen.** No seasonal offers (they expire) and no prices on screen in store screenshots.
- **High graphics** in every layout: players can pick High on phones in Settings.

## Notes

- Godot's Movie Maker records at the project's window size (1152x648) whatever `--resolution`
  says, so TrailerScene saves its own full-size frames and the Movie Maker AVI is used only for
  the sound (it stays in step with the frames).
- The phone and tablet layouts at high resolution: StoreShots sets `UiScale.kind` and the content
  scale a real device of that size would get, and takes over the window's resize handler so
  UIRoot doesn't undo it.
- Fonts: Lilita One and Fredoka (SIL OFL, `assets/fonts/`). Music: `assets/audio/music/match_b.ogg`
  ("Happy Adventure (Loop)" by TinyWorlds, CC0 1.0, credited in Settings → Credits).
