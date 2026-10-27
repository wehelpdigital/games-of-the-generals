# App Store kit (iOS and iPadOS)

The iOS app isn't built yet (it needs a Mac with Xcode and the Godot iOS export). This kit is
ready for the day it is: the listing text, the icon, every required screenshot size, app
previews, the in-app purchases and the review forms. Specs checked on 2026-10-27 against
<https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications>,
<https://developer.apple.com/help/app-store-connect/reference/app-preview-specifications>,
<https://developer.apple.com/help/app-store-connect/reference/app-information/app-information>,
<https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information>
and <https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information>;
`tools/store/check_kits.py` enforces them.

The screenshots and previews were rendered from the same game with the phone layout of a
932 x 430 pt iPhone and the tablet layout of a 1376 x 1032 pt iPad. Before submitting, play the
iOS build once and re-render if its layout differs (`tools/store/build.py`). Nothing in the App
Store art or text names another platform, a price or "free" (Guidelines 2.3.7, 2.3.10).

## Upload checklist (App Store Connect)

### App Information and the version page

| Field | File | Spec |
|---|---|---|
| Name, subtitle, category, content rights, URLs, copyright | `metadata/urls_and_settings.md` | |
| Name | `metadata/name.txt` | 2–30 characters |
| Subtitle | `metadata/subtitle.txt` | 30 characters |
| Promotional text | `metadata/promotional_text.txt` | 170 characters |
| Description | `metadata/description.txt` | 4,000 characters |
| Keywords | `metadata/keywords.txt` | 100 bytes, comma-separated |
| App icon (in the Xcode project's asset catalog) | `icon/app_icon_1024.png` | 1024 x 1024 PNG, no transparency, square (Apple rounds it) |
| iPhone 6.9" screenshots | `screenshots/iphone_6.9in/*.jpg` | 2868 x 1320 landscape, 1–10, no alpha |
| iPhone 6.5" screenshots | `screenshots/iphone_6.5in/*.jpg` | 2778 x 1284 landscape (required when 6.9" isn't given) |
| iPhone 6.3" screenshots | `screenshots/iphone_6.3in/*.jpg` | 2622 x 1206 landscape (Apple's page asks for at least one "Dynamic Island, medium display" shot) |
| iPad 13" screenshots | `screenshots/ipad_13in/*.jpg` | 2752 x 2064 landscape, required if the app runs on iPad |
| iPhone app preview | `previews/iphone_preview_1920x886.mp4` | 1920 x 886 landscape, 15–30 s, 30 fps, H.264 High 4.0, AAC 256 kbps stereo 48 kHz; game footage only |
| iPad app preview | `previews/ipad_preview_1600x1200.mp4` | 1600 x 1200 landscape, same rules |
| App Review information | `metadata/review_notes.txt` (4,000 max) | reviewer login, how purchases work |

The previews are not in git (they weigh about 19 MB each): `python tools/store/make_trailer.py
--only=iphone,ipad` remakes them. Apple's poster frame defaults to 5 s, a clash.

### App Privacy and age rating

| Form | File |
|---|---|
| Privacy labels ("Data Linked to You" and so on) | `questionnaires/app_privacy.md` |
| Age rating questionnaire | `questionnaires/age_rating.md` |
| Export compliance | The app uses only standard HTTPS/WSS encryption: answer that it uses exempt encryption (set `ITSAppUsesNonExemptEncryption` = NO in Info.plist) |

### In-app purchases (Monetization → In-App Purchases)

| What | File |
|---|---|
| Five consumable tiers: product id, reference name, display name, description, USD price | `in_app_purchases/in_app_purchases.csv` / `.json` |
| Which tier pays for each cosmetic | `../shared/pricing/cosmetic_prices.csv` (same ids as Google Play) |
| Review screenshot for each IAP | **Take it from the iOS build** (the shop's item card with the Buy button, at one of the screenshot sizes above). It can't be made honestly before the iOS app exists |

Pick the US price point that matches each tier ($1.00 to $5.00; check that App Store Connect
offers round amounts for the base storefront, else use $0.99 to $4.99 and set the server's iOS
prices to match) and let Apple fill the other storefronts. No Ads is left out until the iOS app
shows ads.

## Things App Review will check (owner and developer)

- **Account deletion inside the app** (Guideline 5.1.1(v)): not built yet.
- **Privacy policy URL** and a **support URL with contact details**: not published yet.
- **Sign in with Apple** (Guideline 4.8): needed if the iOS app offers "Continue with Google" (or
  another third-party login), unless an equivalent private login option is offered.
- **In-app purchase design** (Guideline 3.1.1): cosmetics bought through consumable price tiers
  stay on the player's account and come back by signing in. Apple accepts consumables for items a
  server keeps, but a reviewer may ask why permanent items are consumables; the answer is in
  `metadata/review_notes.txt`. The fallback would be non-consumable products per item, which
  doesn't scale to 1,540 items.
- **Tracking** (App Tracking Transparency): don't forward iOS app events to Meta, or add the ATT
  prompt (`questionnaires/app_privacy.md`).
- **User-generated content** (Guideline 1.2): chat filter, report and block are in; the support
  contact must be reachable.
- The Godot iOS export, the Apple developer account ($99/year), signing, TestFlight.
