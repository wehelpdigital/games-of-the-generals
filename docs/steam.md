# Steam build

The Steam version is the same Godot 4.7.2 project as the web and Android builds, exported for
Windows (Steam Deck runs it through Proton). It is free to play, like everywhere else, and earns
from cosmetics only. This page covers what the game already does on Steam, Valve's rules that shape
it, and the steps still to take. The money side (orders, prices, refunds, server settings) is in the
web repo's `docs/monetization.md` ("Real-money purchases (Steam)").

## What's built

| | |
|---|---|
| Steam client | [GodotSteam](https://godotsteam.com) (GDExtension, MIT, 4.11 or newer), added at port time. `core/SteamApp.gd` talks to its `Steam` singleton by name, so every build compiles and runs without it; without it (or with Steam not running) nothing is Steam's |
| Sign-in | At start the Steam player is signed in quietly when their Steam account is linked to a Salpakan account; an account signed in already (made on the web or in the Android app) gets Steam linked, so everything they own follows them. The login screen adds **Continue with Steam**, which makes an account the first time (named from the Steam name, renamable once). No email or password needed |
| Cosmetics | $1 to $5, the same prices as Android. Bought with the Steam Wallet: the server opens the order, Steam asks the player to approve it in the overlay, the server finalizes it and the item is theirs at once (`core/Store.gd`). Prices show in US dollars in the game; Steam shows the player's own currency when they approve |
| Powerups | Credits only, never money, as everywhere |
| Ads | **None.** Valve doesn't allow them (below). No Ads isn't sold; Settings shows only **Restore purchases** |
| Refunds | Steam refunds and chargebacks take the item back (the server checks Steam's report every hour) |
| Test | `tests/SteamTest.tscn` (headless, a fake Steam client): sign-in, linking, buying, declining, no ads, restore |

## Steam Deck and other handhelds

| | |
|---|---|
| Controller | The whole game plays with a controller (`ui/GamepadCursor.gd`): the left stick moves a pointer that works like the mouse, **A** taps (hold to drag the board), **B** goes back (closes a dialog, or the screen's Back), the right stick scrolls, **LB / RB** zoom the board. The pointer shows as soon as a controller is used and hides again for the mouse, trackpads or a finger. A one-line hint explains the buttons the first time |
| Typing | A text field tapped with the controller on a Steam Deck opens Steam's on-screen keyboard (`SteamApp.show_keyboard`, Steam's floating gamepad text input) |
| Touch | The Deck's touch screen works like a phone's: tap, drag lists, pinch and turn the board |
| Screen | 1280x800 shows the full desktop layout; every dialog and page was checked at that size (`tests/ModalShots.tscn -- --device=handheld --audit`, no problems). Settings → Text size → Large makes everything bigger. Desktop builds start full screen (F11 or Alt+Enter toggles) |
| Other handhelds | ROG Ally, Legion Go, MSI Claw and the like run the Windows build: the same controller pointer (XInput), touch screen and full-screen start |
| Test | `tests/GamepadCursorTest.tscn` (windowed, `--resolution 1280x800 ... -- --device=handheld`): the stick shows and moves the pointer, A taps a button, B closes a dialog, the right stick scrolls, the mouse hides the pointer |

The Windows build runs on the Deck through Proton, which Valve tests for Deck compatibility. A native
Linux build is optional: add a **Linux** export preset (x86_64) with GodotSteam's Linux library and
upload it as a second depot.


## Valve's rules that shape the Steam version

- **No ads.** Since 2025, Steamworks' *Advertising on Steam* rules ban ads as a business model, ads
  players must watch to keep playing, and rewarded ads. Free-to-play games earn through in-game
  purchases or DLC instead. So the Android after-game ads and the $1 No Ads never appear on Steam.
- **Steam players pay with Steam.** The game sells through Steam's own in-game purchase system (the
  Steam Wallet, with Steam's approval prompt and receipts), which is what Valve expects of games on
  Steam, rather than a payment page of its own.

## Steps to launch on Steam

1. **Steamworks account.** Sign up at partner.steamgames.com, fill in the identity, tax and bank
   forms, and pay the Steam Direct fee ($100 per game, paid back once the game earns $1,000). Valve
   makes a new developer wait 30 days after paying before the first release.
2. **Create the app** in Steamworks. Its app id goes in:
   - the server: `STEAM_APP_ID`, plus `STEAM_PUBLISHER_KEY` (web repo, `docs/monetization.md`);
   - the game: `core/SteamApp.gd` → `APP_ID` (or leave it 0: Steam's launch says it).
3. **Add GodotSteam.** From the Godot Asset Library ("GodotSteam GDExtension") or its GitHub releases,
   into `addons/godotsteam/` (ignored by git, like the Android plugins: it includes Valve's
   `steam_api64.dll`). Nothing else changes in the code.
4. **Windows export.** The **Windows Desktop** preset (x86_64, the Android presets' exclude filter,
   the pack embedded in `build/steam/windows/SalpakanTactics.exe`, the icon from
   `assets/brand/windows/icon.ico`) and a **Linux** preset (x86_64, for a native Deck depot) are in
   `export_presets.cfg`. Install Godot 4.7.2's Windows (and Linux) export templates (Editor →
   Manage Export Templates; the templates file is on the Godot 4.7.2 release page), then export.
   GodotSteam's DLLs are copied beside the game. While testing outside Steam, put a
   `steam_appid.txt` with the app id next to the exe (never in the uploaded build).
5. **Upload the build** with SteamPipe (the Steamworks SDK's ContentBuilder, or `steamcmd` with an
   app build script) to a depot, set it live on a beta branch, and play it from your Steam library.
6. **Test purchases** with `STEAM_MICROTXN_SANDBOX=true` on the server: approving takes no money,
   and the purchases are marked as tests on the admin's player page.
7. **Store page.** Capsule images, screenshots, a trailer, the description ("free to play, optional
   cosmetic purchases"), the content survey (for age ratings), the privacy policy link, and the
   supported languages (English). It must be visible as *Coming Soon* for at least two weeks before
   release.
8. **Reviews.** Valve reviews the store page and then the build (a few working days each) before the
   game can be released.
9. **Launch.** Remove the sandbox setting on the server and press release.

## Still to do before launch

- **Privacy policy and account deletion** are built: `/privacy`, `/terms` and `/delete-account` on
  the website, Settings → Delete account in the game (web repo `App\Accounts\DeleteAccount`). Set
  `LEGAL_CONTACT_EMAIL` on the server before the store page goes up.
- **Steam Deck review.** Valve tests every game on the Deck and labels it Verified, Playable or
  Unsupported. Controller play, the on-screen keyboard, the 1280x800 layout and no launcher are in
  place (above). Valve also looks for controller button pictures wherever the game names a button:
  the game names them only in its one-line hint, so that is the place to add Steam Input's glyphs
  (`getGlyphPNGForActionOrigin`) if the review asks.
- **Steam features** that are nice but not needed for launch: achievements (the game has its own
  already), Steam Cloud (progress lives on the server, so not needed), rich presence.
- Prices in each currency: the game charges in USD and Steam converts. Valve recommends setting
  prices per currency; the server can add a table later without changing the game.
