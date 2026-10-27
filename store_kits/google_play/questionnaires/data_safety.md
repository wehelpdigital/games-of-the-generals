# Google Play: Data safety form (Policy and programs → App content → Data safety)

Answered from what the Android app and the server actually do: `../../shared/data_and_content_facts.md`.
Two versions of some answers: **before AdMob** (the build today: no ads SDK) and **with AdMob**
(after the plugin is added, `docs/android.md`). Use the one that matches the build you submit.

## Data collection and security

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all of the user data collected by your app encrypted in transit? | **Yes** (HTTPS and WSS only) |
| Do you provide a way for users to request that their data is deleted? | **Not yet: build it first.** Play requires an in-app path and a web link (see README → Blockers). Then answer Yes and give the web URL |
| Independent security review | No |
| UPI payments verified | No |

## Data types

"Shared" below follows Play's definition: sending data to a service provider that processes it for
you (your own server, DS AXIS, the email service, Google Analytics as an analytics processor) is not
sharing; sending it to a third party for its own use (Meta's Conversions API, AdMob) is.

| Category → type | Collected | Shared | Optional? | Purposes |
|---|---|---|---|---|
| Personal info → **Email address** | Yes | No | Required for password accounts (Google gives it; Steam accounts have none) | Account management; Developer communications (the owner's email list, players can opt out) |
| Personal info → **User IDs** (username, account id) | Yes | With AdMob: no. With Meta on: **Yes** (a hashed account id) | Required for online play | Account management; App functionality; Analytics; Advertising or marketing (only when Meta is on) |
| Location → **Approximate location** (the hometown city the player picks) | Yes | No | Optional | App functionality (local leaderboards) |
| Photos and videos → **Photos** (profile photo, guild logo, flag pictures) | Yes | No | Optional | App functionality |
| Messages → **Other in-app messages** (global chat, match chat, private messages, shoutouts) | Yes | No | Optional | App functionality |
| Financial info → **Purchase history** | Yes | With Meta on: **Yes** (purchase value and item, for ad measurement) | Optional (only buyers) | App functionality; Account management; Analytics; Advertising or marketing (only when Meta is on) |
| App activity → **App interactions** (games played, results, sign-ups, shares) | Yes | With Meta on: **Yes** | Required (online play records results) | App functionality; Analytics; Advertising or marketing (only when Meta is on) |
| App activity → **Other user-generated content** (guild names, room names, flag designs) | Yes | No | Optional | App functionality |
| Device or other IDs (the random per-install analytics id) | Yes, when analytics is on | With Meta on: **Yes** (hashed) | Required while analytics is on | Analytics; Advertising or marketing (only when Meta is on) |

**With AdMob, add what Google lists for the Google Mobile Ads SDK** (check the current list at
<https://developers.google.com/admob/android/privacy/play-data-disclosure>): typically
*Device or other IDs* (the Advertising ID), *App interactions*, *Diagnostics* and *Approximate
location* (from the IP address), **collected and shared** for *Advertising or marketing*,
*Analytics* and *Fraud prevention, security, and compliance*.

Not collected: name, address, phone number, race, political or religious beliefs, sexual
orientation, precise location, contacts, calendar, SMS, call logs, health or fitness, audio
(voice chat is browser-only), music, files and docs, web browsing history, installed apps, crash
logs (no crash SDK), payment card numbers (Google Play handles payment).

## Decisions only the owner can make

- If the Meta Conversions API will **not** be switched on for app events, drop every "shared with
  Meta" answer above. If it will, the privacy policy must say so.
- Confirm whether the email list (DS AXIS → the email service) is used for marketing. If yes, keep
  "Developer communications" and add "Advertising or marketing" for the email address.
