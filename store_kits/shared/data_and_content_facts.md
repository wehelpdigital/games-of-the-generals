# What the game collects, shares and shows (the facts behind every store form)

Read from the code on 2026-10-27 (client `F:\godot\projects\games-of-the-generals`, server
`games-of-the-generals-web`). The Google Play Data safety form, the App Store privacy labels, the
age-rating questionnaires and Steam's content survey in this kit are all answered from this page.
If the code changes (a new SDK, a new kind of data), update this page first, then the forms.

## Accounts and profile (server: `users`, `docs/profile.md`)

| Data | Required? | Why | Where it goes |
|---|---|---|---|
| Username | yes (online play) | Shown to other players, leaderboards, chat | Server; public in the game |
| Email address | yes for a password account; given by Google for "Continue with Google"; none for "Continue with Steam" (a placeholder) | Sign-in, account recovery | Server; copied to DS AXIS (the owner's own admin system, `docs/axis.md`), which adds players to the owner's email list unless `marketing_opt_out` |
| Password | password accounts only | Sign-in | Server, hashed |
| Account id, Steam id (Steam build) | yes | The account | Server |
| Hometown (country, region, province, city) | optional, typed or picked by the player | Local leaderboards ("Near me") | Server; public on the profile and leaderboards |
| Profile photo, guild logo, custom flag pictures | optional uploads | Shown to other players | Server (`/api/media`), public |
| Guild membership, friends, blocks | optional | Social features | Server |

No precise location is read from the device. No contacts, no camera or microphone access in the
Android, iOS or Steam builds (voice chat exists only in the browser build, peer to peer with
WebRTC, after the player presses "Join voice"; the server only relays the connection set-up).

## Play and activity (server: `matches`, `player_stats`, `ActivityLog`)

- Matches, moves, results, XP, rank, credits, missions, achievements, daily-login streak.
- Usage history: one row per player per day per platform (sessions, matches, minutes), from
  signed-in requests and the `X-Client-Platform` header (web, android, ios, windows, linux, mac).
- Practice games against the AI: only a summary (won, minutes) for the usage history and practice
  rewards.

## Messages (server: chat, direct messages, shoutouts)

- Global chat, match chat, private messages, shoutouts, taunts (pre-made), GIFs.
- Player text is filtered for profanity in English and Filipino (`App\Social\Moderation`);
  suspended accounts can't post; players can report and block anyone (player card → Report /
  Block).
- GIF search goes through the server to GIPHY (rating "pg"); the GIF pictures load from GIPHY's
  servers, so GIPHY sees the player's IP address when a GIF shows ("Powered by GIPHY" in the picker).

## Purchases (server: `purchases`, `docs/monetization.md`)

- Real money buys cosmetics ($1 to $5) and No Ads ($1, Android only). Credits and powerups are
  never sold for money. Nothing random is sold (no loot boxes); the day-7 login reward gives a
  random common cosmetic for free.
- Orders: product, item, price, store (Google Play, Steam), status, store order id, test flag.
  Payment details stay with Google Play / Steam; the server never sees card numbers.

## Analytics and advertising (`core/Analytics.gd`, server `App\Analytics\EventRelay`, `core/Ads.gd`)

- Off until the owner switches analytics on in DS AXIS (`GET /api/config` → `analytics.enabled`).
- Events: `app_open {platform}`, `sign_up` / `login {method}`, `match_end {mode, result, minutes}`,
  `purchase {value, currency, item_name, item_category, transaction_id}`, `share {method}`.
- Browser build: loads the tags the owner configures (Google Analytics 4, Google Ads, Google Tag
  Manager, Meta Pixel, TikTok Pixel), which set their own cookies.
- Android and Steam builds: send events to the server with a random per-install id
  (`user://analytics.cfg` → `client_id`); the server passes them to GA4 (Measurement Protocol, with
  `user_id = "u" + account id` when signed in) and to Meta (Conversions API, with
  `external_id = sha256("u" + account id)` or of the install id) when their secrets are set. Meta use
  is for advertising measurement.
- Ads: Android only, one interstitial after a finished game (never in Boot Camp, never after a
  cancelled match) and an app open ad when the app opens or the player comes back to it (never on
  the first launch, at most every 4 hours), for players without No Ads, through Google AdMob
  (Poing Studios' Godot plugin, in the app since 2026-12-01). AdMob uses the Advertising ID and collects what Google lists in AdMob's own
  Data safety guidance. No ads on Steam, the web or (for now) iOS.
- Crash reporting: none (no crash SDK).

## Security and deletion

- Everything travels over HTTPS and WSS (Laravel Cloud, Reverb).
- **Account deletion:** in the game (Settings → Delete account) and on the website
  (`/delete-account`, for password accounts; Google and Steam accounts are pointed to the game).
  Everything in the account is deleted; only the old id and the date stay (`account_deletions`), so
  DS AXIS removes its copy too, including taking the player off the email list.
- **Privacy policy:** `/privacy` (and `/terms`) on the website, written from this page. Set
  `LEGAL_CONTACT_EMAIL` on the server so the pages show a contact address. Every store needs the
  privacy policy's URL.

## Content (for age ratings)

- A board game: pieces capture each other; no people are hurt, no blood or gore.
- Cartoon effects when a piece is taken, some styled as toy weapons and explosions (Bazooka Blast,
  Grenade Toss, Airstrike, Missile Lock), magic, animals and slapstick.
- Seasonal and spooky cosmetics: friendly ghosts, cartoon zombies, graveyards, witches, pumpkins.
- Cartoon toilet humour in three taunts: Whoopee Cushion (a rude deflating noise), Stink Cloud
  ("PEE-YEW") and Cartoon Poo ("PLOP", googly eyes). Crude humour: yes, mild.
- One New Year chip set called "Champagne Toast" (a reference to a drink); a "High Roller Chips"
  casino-chip look. No gambling: nothing of value is staked, and nothing random is sold.
- Players can chat (filtered), send GIFs (GIPHY, rated PG) and see other players' usernames,
  photos and hometowns.
- No sexual content, no drugs, no real-world violence.
- Fonts are SIL OFL; sounds and music are original, CC0 or CC BY, credited in Settings → Credits.
  Salpakan is a traditional game; the game uses no franchise names or logos.
