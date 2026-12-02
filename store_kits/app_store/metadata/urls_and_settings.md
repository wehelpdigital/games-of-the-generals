# App Store Connect: app information and version fields

Character limits are checked by `tools/store/check_kits.py`. Sources:
<https://developer.apple.com/help/app-store-connect/reference/app-information/app-information> and
<https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information>.

| Field (where) | Value | Limit |
|---|---|---|
| Name (App Information) | `name.txt` | 2–30 characters |
| Subtitle (App Information) | `subtitle.txt` | 30 characters |
| Primary category | **Games**, subcategories **Board** and **Strategy** | |
| Secondary category | Entertainment (optional) | |
| Content rights | The game shows third-party content: GIFs from GIPHY in chat. Answer that it **contains third-party content and you have the rights** to use it (GIPHY's API terms, which ask for the "Powered by GIPHY" mark the picker shows) | |
| Age rating | `../questionnaires/age_rating.md` | |
| Promotional text (version) | `promotional_text.txt` | 170 characters |
| Description (version) | `description.txt` | 4,000 characters |
| Keywords (version) | `keywords.txt` (comma-separated, no spaces; words already in the name aren't repeated) | 100 bytes |
| Support URL | `[OWNER: support page URL with contact details]` | required |
| Marketing URL | `[OWNER: the game's website]` | optional |
| Privacy Policy URL (App Privacy) | `[OWNER: privacy policy URL]` | required |
| Copyright | `2026 [OWNER: legal name of the developer]` | |
| What's New | not shown for the first version | 4,000 characters |
| Price | Free | |
| Bundle ID | `[OWNER: e.g. com.dragonscalegames.salpakan, set in Xcode / the Godot iOS export]` | |
| SKU | `salpakan-tactics-ios` (any unique internal id) | |

Do not name other platforms (Android, Google Play, Steam) anywhere in the App Store metadata,
screenshots or previews (App Review Guideline 2.3.10). The copy here doesn't.
