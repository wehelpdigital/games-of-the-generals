# Web kit: the game's own site, link previews, itch.io-style portals

The browser build lives on the game's website (the web repo's `public/play`). These files are for
the website itself, for the picture and text that show when a link to the game is shared, and for
listing the game on portals such as itch.io. Unlike Google Play and the App Store, the game's own
pages may say "Free to play".

| Where | File | Spec |
|---|---|---|
| `<head>` of the game's page (title, description, Open Graph, X card, icons) | `site/head_meta.html` | title ≤ 60 characters, description ≤ 160 (what search results show); replace `[SITE]` |
| Link preview picture (Facebook, Messenger, X, WhatsApp, Discord...) | `link_preview/og_image_1200x630.jpg` | 1200 x 630 JPEG under 1 MB (Open Graph's recommended 1.91:1; X's large card takes the same) |
| Site icons | `icons/icon_512.png`, `icon_192.png` (web app manifest), `icon_180.png` (apple-touch-icon) | |
| Screenshots with captions (site, press, portals) | `screenshots/01..05_*_1920x1080.jpg` | 1920 x 1080 |
| itch.io cover | `itch_io/cover_630x500.png` | 630 x 500 (itch.io's recommended size; 315 x 250 minimum) |
| itch.io page banner | `itch_io/banner_1920x400.jpg` | wide header for a custom page theme |
| itch.io fields and description | `itch_io/listing.md`, `itch_io/description.md` | |
| Press kit | `press/fact_sheet.md`, `press/looks_collage_1920x1080.jpg` (the board in twelve Featured Boards) | |
| Trailer (embed from YouTube) | `../shared/video/trailer_1920x1080.mp4` | |

The website's current share card (`public/brand/social-card.jpg`, made by
`tools/brand/make_social_card.py`) can be replaced by `og_image_1200x630.jpg` if you prefer the
castle-arena art; both follow the same rules.

## Owner

- The site's address (`[SITE]`), a privacy policy page and a contact/support page: the stores link
  to them too.
- `app-ads.txt` at the site root once AdMob is set up (Google Play ads).
