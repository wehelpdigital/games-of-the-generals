# Google Play: content rating (IARC), target audience, ads, app access

Policy and programs → App content. Facts: `../../shared/data_and_content_facts.md`.

## Content rating (IARC questionnaire)

| Question | Answer | Why |
|---|---|---|
| Email for rating notices | `[OWNER: support email]` | |
| Category | **Game** | |
| Violence | **Yes: cartoon or fantasy violence, mild.** No blood, no gore, no realistic violence, no violence against humans or animals | Pieces on a board knock each other out; some cosmetic effects are toy-style weapons and explosions (Bazooka Blast, Grenade Toss, Airstrike) |
| Fear / horror | **Mild** | Seasonal cosmetics: friendly ghosts, cartoon zombies, graveyards, witches |
| Sexuality, nudity | No | |
| Profanity | No in the game's own text. Player chat is filtered (English and Filipino) | |
| Crude humour (bodily functions played for laughs) | **Yes** | Taunts sold in the shop: Whoopee Cushion (it deflates with a rude noise), Stink Cloud ("PEE-YEW") and Cartoon Poo ("PLOP", googly eyes) |
| Controlled substances | **References to alcohol: mild** (a New Year chip set called "Champagne Toast"). No drugs, no tobacco | Answer "No" if Play's question is only about depictions of use |
| Gambling | **No real-money gambling, no simulated gambling.** No item is sold at random | The Coin Flip and Lucky Wheel powerup cards and the random powerup deal are game rules, never bought with money; the day-7 login reward is free |
| Users can interact or exchange content | **Yes** (private messages, match chat, shoutouts, GIFs, profile photos) | |
| Shares the user's current location with other users | **No** (the hometown is typed or picked by the player, not read from the device) | |
| Digital purchases | **Yes** (cosmetics and No Ads; none random) | |
| Unrestricted internet access | No (GIFs come from a curated, PG-rated search) | |

Expected outcome: around PEGI 7 / ESRB Everyone 10+ / USK 6 with "In-Game Purchases" and
"Users Interact" notices. IARC decides; play the game once with the questionnaire open.

## Target audience and content

- **Target age groups: 13–15, 16–17, 18 and over.** Do not tick under 13: open chat with
  strangers and interstitial ads would put the app under the Families policy (certified ad SDKs
  only, child-directed ad requests, stricter data rules).
- Could the store listing unintentionally appeal to children? **No** (the art is colourful but the
  game is a strategy game with chat; say so if Play asks).

## Ads

- **"Yes, my app contains ads"** (the AdMob plugin is in the build since 2026-12-01: an
  interstitial after a finished game and an app open ad when the app opens, at most every 4 hours,
  for players without No Ads). Also the *Advertising ID* declaration: **Yes, it uses the advertising ID**, for
  **Advertising or marketing** (AdMob adds `com.google.android.gms.permission.AD_ID`).
- Add the AdMob `app-ads.txt` line to the website listed as the developer website.
- Show Google's UMP consent form before the first ad in the EEA, the UK and Switzerland.

## App access

Online play needs an account. Give reviewers a working login:
`[OWNER: reviewer username]` / `[OWNER: reviewer password]` (a normal account made on the live
game, not an admin). Also tell them: "Play vs AI and Boot Camp work without signing in."

## Other declarations

- News app, COVID-19, financial features, health, government, VPN, data broker: **No**.
- Foreground service, exact alarms, full-screen intents: **None** (the app asks only for
  `INTERNET`; billing and AdMob add their own).
