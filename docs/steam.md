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
4. **Windows export.** Install Godot 4.7.2's Windows export templates (Editor → Manage Export
   Templates), add a **Windows Desktop** preset (x86_64, the same exclude filter as the Android
   presets, export to `build/steam/windows/`), and export. GodotSteam's DLLs are copied beside the
   game. While testing outside Steam, put a `steam_appid.txt` with the app id next to the exe (never
   in the uploaded build).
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

- **Privacy policy page** on the website (the store page links to it; also needed for Google Play).
- **Account deletion** in the game and on the website (needed for Google Play; good practice on
  Steam too).
- **Steam Deck.** The game works with the Deck's touch screen and trackpads; "Deck Verified" also
  wants full controller support and the Deck's on-screen keyboard for text fields. Optional: Valve
  tests and labels it either way.
- **Steam features** that are nice but not needed for launch: achievements (the game has its own
  already), Steam Cloud (progress lives on the server, so not needed), rich presence.
- Prices in each currency: the game charges in USD and Steam converts. Valve recommends setting
  prices per currency; the server can add a table later without changing the game.
