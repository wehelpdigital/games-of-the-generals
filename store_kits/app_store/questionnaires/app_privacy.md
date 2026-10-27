# App Store: App Privacy ("nutrition labels") (App Store Connect → App Privacy)

From what the game and the server do (`../../shared/data_and_content_facts.md`), for an iOS build
with **no ads SDK** and with **app events not forwarded to Meta** (see Tracking below).

## Data Linked to You

| Data type | Used for |
|---|---|
| Contact Info → Email Address | App Functionality (sign-in, account recovery); Developer's Advertising or Marketing only if the owner's email list sends marketing (owner to confirm) |
| User Content → Photos or Videos (profile photo, guild logo, flag pictures; optional) | App Functionality |
| User Content → Other User Content (chat, private messages, guild and room names) | App Functionality |
| Identifiers → User ID (username, account id) | App Functionality; Analytics |
| Location → Coarse Location (the hometown the player picks; optional) | App Functionality |
| Purchases → Purchase History | App Functionality; Analytics |
| Usage Data → Product Interaction (games played, results, sign-ups, shares) | App Functionality; Analytics |

## Data Not Linked to You

| Data type | Used for |
|---|---|
| Identifiers → Device ID (the random per-install analytics id, when analytics is on) | Analytics |

## Data Used to Track You

**None, as long as the server does not forward iOS app events to Meta's Conversions API.** The
server today forwards the Android and Steam builds' events to Meta with a hashed account id when
the owner sets the Meta secret (`App\Analytics\EventRelay`); doing that for iOS is "tracking" in
Apple's terms and needs the App Tracking Transparency prompt and "Data Used to Track You" answers.
Recommended: skip Meta for `platform = ios` on the server, or add the ATT prompt.

Not collected: name, phone, address, health, financial info (payment is Apple's), precise
location, contacts, emails or texts outside the game, browsing or search history, sensitive info,
audio, gameplay content other than results, crash or performance data (no crash SDK).
