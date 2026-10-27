# Steam: tags, genre, languages, system requirements, links

Steamworks → your app → Edit Store Page. Facts behind the answers: `../../shared/data_and_content_facts.md`.

## Basic info

| Field | Value |
|---|---|
| Name | Salpakan Tactics! |
| Developer / Publisher | `[OWNER: developer and publisher names, as on the Steamworks account]` |
| Release type | Free to Play (Steam Direct "Free" app; in-game purchases through Steam MicroTxn) |
| Genre | Strategy, Casual, Free to Play, Board Game is a tag (Steam's genres: Strategy, Casual, Free to Play) |
| Supported languages | **English**: Interface ✓, Full Audio ✗ (no voice-over), Subtitles ✗ (no spoken dialogue) |
| Controller support | Full controller support (the whole game plays with a controller, `ui/GamepadCursor.gd`) |
| Website | `[OWNER: the game's website]` (links go here, never in the description) |
| Privacy policy URL | `[OWNER: privacy policy URL]` (not published yet) |
| Support email / URL | `[OWNER: support email or URL]` |

## User-defined tags (Steam allows 20; most important first)

Strategy, Board Game, Free to Play, Multiplayer, PvP, Online PvP, Turn-Based Strategy,
Turn-Based Tactics, Tactical, Casual, Colorful, Cartoony, Stylized, 3D, Singleplayer,
Cross-Platform Multiplayer, Controller, Family Friendly, Cute, Competitive

(Family Friendly: keep only if the content survey lands on "all ages"; drop it otherwise.)

## Steam Deck

Valve tests and labels the game itself. What is in place: full controller play, Steam's on-screen
keyboard for text fields, a 1280x800 layout checked on every screen, no launcher, touch input.
See `docs/steam.md` → Steam Deck.

## System requirements (Windows; a Godot 4.7 Compatibility-renderer game)

Estimates until the Windows export is measured (`docs/steam.md` → Windows export). Check the
download size and a low-end PC before publishing.

| | Minimum | Recommended |
|---|---|---|
| OS | Windows 10 64-bit | Windows 10 / 11 64-bit |
| Processor | Dual-core 2 GHz, x86-64 | Quad-core 3 GHz |
| Memory | 4 GB RAM | 8 GB RAM |
| Graphics | OpenGL 3.3 graphics with 1 GB VRAM (Intel HD 5000 / GeForce GT 640 / Radeon HD 7000 class) | GeForce GTX 960 / Radeon RX 470 class |
| Network | Broadband internet connection (online play) | Broadband internet connection |
| Storage | 500 MB available space | 500 MB available space |
| Additional notes | Play vs AI and Boot Camp work offline; online play needs a free account (Continue with Steam) | |

macOS and Linux: not offered (Steam Deck runs the Windows build through Proton). A native Linux
depot is optional (`docs/steam.md`).
