# Consoles: Nintendo Switch, PlayStation, Xbox

Nothing can be generated here yet. Each console maker's store-asset specs, certification rules
and SDKs are confidential: they are only shown to approved developers under a non-disclosure
agreement (NDA). This page lists what is public, so the work can start the day an account opens.

## How to get in (public information)

| Platform | Program | What it takes |
|---|---|---|
| Nintendo Switch (and its successor) | Nintendo Developer Portal, <https://developer.nintendo.com> | Register as a developer, apply with the company and the game; once approved, sign the agreements, buy dev kits, then submit through Nintendo's system |
| PlayStation 4 / 5 | PlayStation Partners, <https://partners.playstation.net> | Apply as a company; after approval and NDA, dev kits and the PlayStation Store submission tools |
| Xbox (Xbox One, Series X/S, Windows) | ID@Xbox, <https://developer.microsoft.com/games/xbox/partner/id-at-xbox> | Apply with the game; after approval, Partner Center access, dev kits (or developer mode on a retail Xbox for testing) |

All three usually expect a registered company, a publishing plan and a playable build.

## What will be needed (public, general)

- **Age ratings**: IARC covers the Nintendo eShop and the Microsoft Store in many regions (the same
  questionnaire as Google Play, `../google_play/questionnaires/content_rating_and_audience.md`);
  PlayStation uses ESRB, PEGI and the other national boards (physical or online submissions).
- **Store art**: key art, logos, icons, screenshots and a trailer at each store's own sizes (under
  NDA). The masters in `../shared/` are big enough to cut any of them: key art 3840x2160 and
  2000x3000 (`../shared/key_art/`), the logo at 2000 px and the row logo (`../shared/logo/`), the
  icon at 1024 (`../shared/icon/`), the trailer at 1920x1080 (`../shared/video/`), and the renders
  can be redone at any size with `tests/StoreShots.tscn -- --set=looks --size=WxH`.
- **Store text**: the descriptions in `../steam/store_page/` read well for consoles (no store
  names); each store has its own limits.
- **Engine port**: Godot 4.7 has no public console export. Console ports go through the console
  makers' approved Godot porting partners (W4 Games and others) or a studio with the SDKs.
- **Online play and accounts**: each console requires its own sign-in (Nintendo Account, PSN,
  Xbox network), its own rules for chat and user-generated content (parental controls, reporting),
  and its own in-game purchase system for cosmetics. Cross-play with the web, Android and Steam is
  allowed by all three today but each approves it per game.
- **Certification**: every console tests the build against its technical requirements (TRC/TCR/
  lotcheck) before release.

## Notes for this game

- The controller play already in the game (`ui/GamepadCursor.gd`, `docs/steam.md` → Steam Deck)
  is the starting point; consoles will want native focus navigation and button glyphs too.
- The cosmetic shop sells through price tiers (`../shared/pricing/cosmetic_prices.csv`); each
  console store would need the same five tiers as its own products.
- Ads are not allowed on consoles; No Ads is Android-only.
