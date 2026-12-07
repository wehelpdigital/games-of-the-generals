# Android build

The Android app is the same Godot 4.7.2 project as the web build, exported with the GL Compatibility
renderer (OpenGL ES 3.0). This page covers the toolchain, building a test APK and a Play Store
bundle, keystores, the Play Console release, and the billing and AdMob plugins still to add. The
money side (products, prices, server checks) is in the web repo's `docs/monetization.md`.

## What the build is

| | |
|---|---|
| Package name | `com.dragonscalegames.salpakan` (fixed forever once uploaded to Play). The first choice, `com.salpakan.tactics`, was already taken on Google Play (2026-12-02) |
| Export presets | **Android** (AAB, for Google Play) and **Android APK** (APK, to sideload and test). Both use the Gradle build |
| Version | `version/code` 4, `version/name` 1.0.0 (2: the AdMob app ID; 3: Google Play Billing started on phones; 4: ads wait for the SDK to be ready; 5: updates checked in the background, ads not blocked by a failed consent check; 6: a plainer title screen). Raise the code by one for every upload to Play |
| Min SDK | 24, Android 7.0: the lowest Godot 4.7 supports. About 99 % of active devices (Android Studio's distribution data, December 2025) |
| Target SDK | 36, Android 16: what Google Play requires of new apps and updates from 31 August 2026 |
| Architectures | arm64-v8a (nearly every phone), armeabi-v7a (older and Android Go phones), x86_64 (Chromebooks, emulators), and in the Play bundle x86 (older Intel phones) |
| Graphics | OpenGL ES 3.0, required (`uses-feature`), so Play hides the app from the few ES 2.0-only devices |
| Permissions | `INTERNET` and `VIBRATE`, plus what the billing and AdMob libraries add (see below) |
| Screen | Immersive full screen; landscape either way up (project setting `display/window/handheld/orientation` = sensor landscape, `userLandscape` in the manifest); resizable (split screen, foldables, ChromeOS windows); small to xlarge screens |
| Native libraries | The "Android" bundle keeps them uncompressed and 16 KB page-aligned (Play's default and requirement); the "Android APK" preset compresses them (`gradle_build/compress_native_libraries`): a smaller file to send around, and some Android 7-10 phones won't install an APK with uncompressed libraries (Godot issue 108842) |
| Icons | Adaptive (foreground, background, monochrome for themed icons) and a legacy icon, from `assets/brand/android/` (`godot --headless --path . --script res://tools/android/make_icons.gd` remakes them from `icon.svg`) |

### How the game adapts to devices

- **UI size.** `core/UiScale.gd` works in density-independent pixels: on Android it divides the
  window by the display's density (`DisplayServer.screen_get_dpi() / 160`), so a 160 dpi phone and
  a 640 dpi phone get the same physical button sizes. Screens whose short side is under 600 dp are
  phones, larger ones tablets. (Godot's `screen_get_scale()` is not used on Android: it is capped
  at the screen size over 800x600 and made big phones look like tablets.) In landscape, the way
  phones play, the UI is 600 UI pixels tall on every phone, as mobile games do, so every phone gets
  the same layout: 0.65 dp per UI pixel on a 390 dp tall phone (a 16 px label about 10 dp, a 56 px
  button about 36 dp), never below 0.6 or above 0.75. The phone sweeps check the result: TextAudit
  reports text under 9 dp (SMALL) and buttons under 28 dp tall (TAP). A powerup card too small to
  read its rules on a phone shows its name and a bigger picture (`brief`); a tap shows the whole card.
- **Safe area.** The game draws under camera cutouts and up to the rounded corners (the 3D board
  fills the display), but every screen, dialog, toast and the match HUD lay out inside
  `core/SafeArea.gd`'s rectangle: `DisplayServer.get_display_safe_area()` (the cutout), plus 8 dp
  at both short ends of an 18:9-or-longer landscape phone for rounded corners (16:9 phones and
  tablets have square or barely rounded ones). UIRoot's canvas layer sits at the
  safe area's corner; full-screen backgrounds and a dialog's dimming bleed out to the edges. The
  safe area is checked again every half second, as the cutout swaps sides when the phone turns over.
- **Back button.** `application/config/quit_on_go_back` is off. Back (button or gesture) skips a
  battle clip, else closes the top dialog (through its own Back, Close or Cancel button when it has
  one), else goes back a screen (the screen's Back button; in a match it closes the open powerup
  card, chat or taunt menu, else asks before leaving the match), else on the home screen asks
  "Leave Salpakan Tactics?". See `UIRoot.go_back()` and `Screen.go_back()`.
- **On-screen keyboard.** Android lays the keyboard over the game (the window keeps its size), so
  while it's up the interface slides up just enough for the text field being typed in to show above
  it, and back down when it closes (`UIRoot.follow_keyboard`, from
  `DisplayServer.virtual_keyboard_get_height()`).
- **Orientation.** The app runs in landscape. Android 16 ignores orientation locks on large
  screens (tablets and foldables, smallest width 600 dp and up) for apps targeting API 36, so those
  may run in portrait: the interface has portrait layouts.
- **Loader.** Godot can only show a still image while it starts, as its thread is busy loading the
  game. So `addons/android_loader/GameLoader.java`, the web loader's twin (the logo's layers and timing,
  drifting confetti, the candy bar, tips on taller screens), runs on Android's UI thread over the game's
  view and fades out once the first frame is drawn. Every Android export copies it, its images and its
  font into the build template and adds the two calls to it in `GodotApp.java`. Anything going wrong
  in it removes the loader and leaves the game to carry on.
- **Continue with Google.** It runs in the phone's browser, as Google refuses sign-ins inside an
  app's own web view: `core/GoogleSignIn.gd` opens the server's `/auth/google/redirect` with a PKCE
  challenge, and the server's last page opens the app with `com.salpakan.tactics://google?google_code=...`.
  `addons/android_return_link` adds that link's intent filter to every Android export (check it with
  `aapt2 dump xmltree`: the `.GoogleSignInReturn` alias must come after `.GodotApp`, or Android refuses
  to install the app). It needs nothing from Google beyond the Web client, and no signing key.
  The link's name is not the package name: it stayed `com.salpakan.tactics://google` when the package
  changed, so the live server (`GoogleSignIn::APP_LINK` in the web repo) needed no change. Keep the
  three in step: that constant, `core/GoogleSignIn.gd` and `addons/android_return_link`.
- **Graphics.** "Auto" is Low on phones and tablets (`core/Graphics.gd`): no MSAA, no dynamic
  shadows, no glow, lighter ambience, and the 3D view rendered at 1.5x the density-independent size
  on dense screens (a 2.75 dpr phone renders the board at about 55 % of its pixels). The interface
  stays sharp at full resolution.

Test hooks for all of this: `--device=phone_landscape` or `tablet_landscape` and a `--resolution`
in CSS pixels make a desktop run behave like that device, and `--safe-inset=L,T,R,B` (window
pixels) adds a pretend cutout. `tests/AndroidCompatTest.tscn` (headless) checks the safe area and
the back button; the screenshot sweeps check the layout against the safe area:

```sh
godot --path . --rendering-driver opengl3 --resolution 800x360 res://tests/ThemeSweepShots.tscn -- --out=<dir> --device=phone_landscape --safe-inset=40,0,8,0 --themes=candy,neon
godot --path . --rendering-driver opengl3 --resolution 640x360 res://tests/ModalShots.tscn -- --out=<dir> --device=phone_landscape --audit
```

## Toolchain (once per PC)

1. **JDK 17** (Temurin, the zip is enough):
   <https://adoptium.net/temurin/releases/?version=17>.
2. **Android SDK** without Android Studio: download the *command-line tools only* zip from
   <https://developer.android.com/studio#command-line-tools-only>, unzip it so the tools are in
   `<sdk>/cmdline-tools/latest/bin`, then install the packages Godot 4.7.2's build template uses
   (`platform/android/java/app/config.gradle`: compileSdk 36, build tools 36.1.0, NDK
   29.0.14206865):

   ```sh
   # cmdline-tools 23+: sdkmanager forwards to the new "android" CLI (it accepts licences itself)
   <sdk>/cmdline-tools/latest/bin/android --no-metrics --sdk=<sdk> sdk install platform-tools build-tools/36.1.0 platforms/android-36 ndk/29.0.14206865
   # older cmdline-tools:
   <sdk>/cmdline-tools/latest/bin/sdkmanager --sdk_root=<sdk> --licenses
   <sdk>/cmdline-tools/latest/bin/sdkmanager --sdk_root=<sdk> "platform-tools" "build-tools;36.1.0" "platforms;android-36" "ndk;29.0.14206865"
   ```

   The NDK is only used to strip native libraries and pack their debug symbols, but Gradle expects
   it.
3. **Export templates.** In the editor, *Editor → Manage Export Templates → Download*. Or by hand:
   download `Godot_v4.7.2-stable_export_templates.tpz` from the
   [4.7.2-stable release](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable),
   check it against that release's `SHA512-SUMS.txt`, and copy `templates/android_debug.apk`,
   `android_release.apk` and `android_source.zip` into
   `%APPDATA%\Godot\export_templates\4.7.2.stable\` (the tpz is a zip).
4. **Editor settings** (*Editor → Editor Settings → Export → Android*, or
   `%APPDATA%\Godot\editor_settings-4.7.tres`, which command-line exports read):
   `export/android/java_sdk_path` = the JDK folder, `export/android/android_sdk_path` = the SDK
   folder, `export/android/debug_keystore` = the debug keystore (see below).
5. **Gradle**, the first time, downloads itself and the Android libraries into `GRADLE_USER_HOME`
   (default `%USERPROFILE%\.gradle`, about 1 GB). Its default Java heap (4.5 GB from the
   template's `gradle.properties`) is a lot for this PC: put these in
   `%GRADLE_USER_HOME%\gradle.properties`, which overrides the project's:

   ```properties
   org.gradle.jvmargs=-Xmx2g -XX:MaxMetaspaceSize=768m -Dfile.encoding=UTF-8
   org.gradle.daemon=false
   org.gradle.parallel=false
   org.gradle.workers.max=2
   kotlin.compiler.execution.strategy=in-process
   ```

Windows keeps paths under 260 characters unless long paths are switched on, and Gradle's caches
and the NDK go deep. Keep the JDK, the SDK and `GRADLE_USER_HOME` at a short path outside the Temp
folder, which cleanups empty (on the dev PC: `F:\godot\android-toolchain`; set
`GRADLE_USER_HOME=F:\godot\android-toolchain\gradle-home` when exporting).

## Building

The Gradle build template lives in `android/` (git-ignored: it is generated from the export
templates, about 230 MB). Exports install it the first time with `--install-android-build-template`;
after upgrading Godot, delete `android/` and export with that flag again. Exports go to `build/`
(git-ignored).

```sh
# Test APK (debug-signed with the debug keystore), to sideload:
godot --headless --path . --install-android-build-template --export-debug "Android APK" build/android/SalpakanTactics-debug.apk

# Play Store bundle, signed with the upload key (the passwords come from the environment, never
# from export_presets.cfg):
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/salpakan-upload.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=upload
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=...
godot --headless --path . --export-release "Android" build/android/SalpakanTactics.aab
```

(PowerShell: `$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = "..."`.) A release APK works the same
with the "Android APK" preset and `--export-release`. In the editor: *Project → Export*, pick the
preset, untick *Export With Debug* for a release.

Check what came out (build tools 36.1.0):

```sh
aapt2 dump badging build/android/SalpakanTactics-debug.apk   # package, versions, min/target SDK, permissions, ABIs
apksigner verify --print-certs build/android/SalpakanTactics-debug.apk
zipalign -c -P 16 -v 4 build/android/SalpakanTactics-debug.apk   # 16 KB page alignment (Play requires it)
```

For a bundle, `bundletool build-apks --bundle=SalpakanTactics.aab --output=x.apks --mode=universal`
or `bundletool dump manifest --bundle=SalpakanTactics.aab`.

### Installing a test build on a phone

- With a USB cable: turn on *Developer options → USB debugging* on the phone, then
  `adb install -r build/android/SalpakanTactics-debug.apk` (`adb` is in `<sdk>/platform-tools`).
- Without: copy the APK to the phone (Drive, a cable, a chat to yourself), open it, and allow
  *Install unknown apps* for the app you opened it with when Android asks.

A debug build and a Play build are signed with different keys: uninstall one before installing the
other.

### Size

Measured on 1.0.0 (version code 1):

| Build | Size |
|---|---|
| `SalpakanTactics.aab` (release, all three architectures) | 100 MB |
| What Play downloads to a phone (`bundletool get-size total`) | 47 MB (arm64-v8a) to 48 MB (armeabi-v7a, x86_64) |
| `SalpakanTactics-debug.apk` (debug, three architectures, compressed libraries) | 117 MB |
| Release APK signed with a test key | 100 MB |

Native code is most of it: Godot's engine library is about 71-75 MB per architecture uncompressed
in a release build (24-26 MB compressed), 76-83 MB in a debug one. The game data is 26 MB (21 MB
compressed): the music, the fonts and the 222 powerup illustrations (lossy WebP, about 4.5 MB).
Play builds a device-specific APK from the bundle, so a phone downloads one architecture's library
plus the game data. Shop thumbnails and the music themes are not in the app: the website serves
them and the game downloads what it shows (`ShopThumbs`, `MusicThemes`). Tests, tools and docs
are left out of the game data by the presets' exclude filter.

## Updates without the store (AppUpdater)

The installed app updates its game content by itself, like the web game: `core/AppUpdater.gd`,
the first autoload, asks the server for `app/android.json` at every launch. When that names a
newer pack than the APK's own version (`res://build.txt`), it downloads the pack (size and
SHA-256 checked) while the Android loader animates, and loads it before the rest of the game, so
every script, scene and asset comes from the pack. Offline it plays the last pack it downloaded.
A pack that never got the game to its menus is skipped from then on (the app falls back to what
it has).

To ship an update to installed apps, from a clean checkout at the commit to release:

```sh
python tools/android/make_update.py --project <client checkout> --web F:/godot/release/server
# then commit public/app/android.pck and android.json in the web repo and push (deploys).
```

`--apk <file>` also exports a signed APK carrying the same version (set the
`GODOT_ANDROID_KEYSTORE_RELEASE_*` variables), so a fresh install doesn't download the same pack.
The APK needs the Android build template, which only the main project folder has.

A pack can't carry: `core/AppUpdater.gd` itself, `project.godot` (autoloads, input map, display
and other settings), the Android plugins (`addons/android_*`, billing, ads) or the engine version.
For those, raise `AppUpdater.NATIVE`, ship a new APK through the store, and raise the server's
`min_client_build` so older apps are asked to update. A pack made for another NATIVE is never
loaded. `tests/AppUpdaterTest` covers the launch decisions; a desktop run with
`-- --ota --api-url=http://127.0.0.1:8077` updates itself from a local server.

## Keystores

Every APK and bundle is signed. Two keys matter:

- **Debug keystore**, for test builds. Godot makes one (`androiddebugkey`, password `android`) if
  `export/android/debug_keystore` is empty, or make your own:
  `keytool -genkeypair -keystore debug.keystore -storepass android -keypass android -alias androiddebugkey -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000`.
- **Upload keystore**, for Play. Make it once and keep it forever:

  ```sh
  keytool -genkeypair -v -keystore salpakan-upload.keystore -storetype PKCS12 -alias upload -keyalg RSA -keysize 2048 -validity 10000
  ```

  `keytool` (in the JDK's `bin`) asks for a password and your name and organisation. Godot needs
  the keystore and key passwords to be the same (PKCS12 makes them the same). Keep the file and
  its password in a password manager and a second, offline backup. Never put either in git: the
  repo ignores `*.keystore`, `*.jks` and `build/`, and `export_presets.cfg` keeps the keystore
  fields empty. Pass them to exports through the `GODOT_ANDROID_KEYSTORE_RELEASE_*` variables
  above, or the editor's export dialog (stored in `.godot/export_credentials.cfg`, git-ignored).

**Play App Signing**: Google keeps the key that signs what players install (it is created when you
upload the first bundle); you sign uploads with the upload key. If the upload key is lost or
leaked, the account owner asks for an upload key reset in the Play Console (*Test and release →
App integrity*); players are not affected. The app signing key's SHA-1 and SHA-256 (also in *App
integrity*) are what Google services such as Google Sign-In for Android need.

## Releasing on Google Play

1. **Developer account.** Sign up at <https://play.google.com/console/signup> (US$25 once):
   personal or organisation (an organisation needs a D-U-N-S number), identity and contact checks.
   New personal accounts must run a **closed test with at least 12 testers for 14 days in a row**
   before they can apply for production; organisation accounts can skip it. To sell in-app
   products, also set up a payments profile (*Settings → Payments profile*) with tax details.
2. **Create the app.** *Create app*: name "Salpakan Tactics!", default language, **Game**, **Free**
   (a free app can't become paid later), accept the declarations.
3. **Upload a first build.** *Test and release → Testing → Internal testing → Create new release*,
   accept Play App Signing, upload `SalpakanTactics.aab` (signed with the upload key). This fixes
   the package name `com.dragonscalegames.salpakan`. Add yourself and testers by email, roll out, and
   install from the opt-in link.
4. **App content** (*Policy and programs → App content*; every item must be done before review):
   - **Privacy policy**: a public URL. Required: the game has accounts, chat and purchases. The
     game server serves `/privacy` (and `/terms`); once `WEBSITE_URL` is set they move to the studio
     website.
   - **App access**: online play needs an account, so give reviewers a test login (username and
     password), or explain that Play vs AI works without one.
   - **Ads**: "Yes, my app contains ads" (free players see an interstitial after each game and,
     at most every 4 hours, an app open ad when the app opens). Also the **Advertising ID** declaration: AdMob uses it (purpose: advertising).
   - **Content rating**: the IARC questionnaire, category *Game*. Answers for this game: no
     realistic violence (pieces capture each other on a board), no gambling or simulated
     gambling (the random powerup deal can't be bought with money), users can interact (global
     chat, private messages, GIFs, shoutouts), digital purchases (cosmetics and No Ads; none of
     them random).
   - **Target audience and content**: pick 13+ (or older). Open chat with strangers and
     interstitial ads make an under-13 audience fall under the Families policy (certified ad SDKs
     only, child-directed ad requests, stricter data rules).
   - **Data safety**: what the app and the server collect and why. From the code: account email,
     username and user ID (account management); the hometown city players may enter
     (*approximate location*, optional, for local leaderboards); chat and private messages
     (*other in-app messages*); purchase history (*financial info*); games, ranks and stats (*app
     activity*); with AdMob, the advertising ID (*device or other IDs*, collected and shared for
     advertising) plus what AdMob's own Data safety guidance lists. Data is encrypted in transit
     (HTTPS and WSS). Play requires a way to **delete the account** from inside the app and from
     a web link (asked in this form): Settings → Account → Delete account in the game, and
     `/delete-account` on the server.
   - Government apps, financial features, health, news: no.
5. **Store listing** (*Grow users → Store presence → Main store listing*): app name (up to 30
   characters), short description (up to 80), full description (up to 4,000), the 512x512 icon
   `assets/brand/android/play_store_512.png`, the 1024x500 feature graphic
  `assets/brand/android/feature_graphic.png` (both from `tools/android/make_icons.gd`), and at least 2 phone
   screenshots (4 or more 1920x1080 landscape shots for games), plus 7-inch and 10-inch tablet
   screenshots to be shown on tablets. Category: *Board* or *Strategy*; contact email.
6. **Closed test** (personal accounts): *Closed testing*, a list of at least 12 testers, keep it
   running 14 days, then *Apply for production access* from the dashboard.
7. **Production**: *Production → Create new release*, upload a new bundle (higher version code),
   choose countries, and roll out (a staged rollout, say 20 %, then 100 %).
8. **Products** (after a build with the billing plugin is on a testing track): the six one-time
   products in the web repo's `docs/monetization.md`, plus license testers.

## Google Play Billing and AdMob (in the app since 1 December 2026)

Both are Godot 4 Android plugins (v2: an `addons/` folder whose export plugin adds Android
libraries), enabled in `project.godot`, so they need the Gradle build, which both presets use.
`core/Store.gd` and `core/Ads.gd` talk to their engine singletons and do nothing without them (web,
desktop, the editor).

- **Google Play Billing**: `addons/GodotGooglePlayBilling`, the official
  [godot-google-play-billing](https://github.com/godot-sdk-integrations/godot-google-play-billing)
  3.3.0 release (Billing Library 9.1, above Play's minimum of 8). It adds the
  `com.android.vending.BILLING` permission. `Store.gd` uses its `GodotGooglePlayBilling` singleton
  (the camelCase methods and signals its `BillingClient.gd` wraps; `tests/StoreFakes.gd` copies
  them). Purchases only work in a build installed from a Play testing track, with the products
  created (the web repo's `docs/monetization.md`) and the server's `GOOGLE_PLAY_*` set.
- **AdMob**: `addons/admob_android`, our own small export plugin around Poing Studios' Android
  libraries (`bin/`, from their godot-admob-plugin v5.1.0 release, `android-template-v4.7.2.zip`, MIT)
  and Google's Next-Gen Mobile Ads SDK 1.4.0 from Maven. Poing's editor add-on (download manager,
  samples, C#) is left out: only the runtime is needed. It adds `AD_ID`,
  `com.google.android.gms.permission.AD_ID`, `ACCESS_NETWORK_STATE`, `READ_BASIC_PHONE_STATE`,
  `WAKE_LOCK` and `FOREGROUND_SERVICE` (WorkManager, untyped) through the libraries' manifests.
  - **AdMob app ID** (`ca-app-pub-...~...`, AdMob → Apps → App settings): the environment variable
    `SALPAKAN_ADMOB_APP_ID` at export, else the project setting `salpakan/android/admob_app_id`
    (the studio's `ca-app-pub-7025975017983214~8017257558` since 2 December 2026), else Google's
    sample app ID (test ads only; a release export warns). It's in the manifest, so changing it
    needs a new APK/bundle, not an update pack.
  - **Ad units**: the server's admin settings `admob_interstitial_android` (the ad after games) and
    `admob_app_open_android` (the opening ad), by default the studio's units; empty: Google's test
    units.
  - **The opening ad** (an AdMob *app open* ad; a normal interstitial when an app opens breaks
    AdMob's rules): `Ads.app_launched/app_paused/app_resumed`, called by `UIRoot`. It shows when a
    free player opens the app or comes back after a minute away, on the home screen only; never on
    the first launch, never within 10 minutes of another ad, never during a purchase or in Boot Camp,
    at most once every `app_open_hours` (admin setting, 4). On a fresh start only if it's ready
    within six seconds and nothing has been touched yet. The bundle already carries Poing's
    `PoingGodotAdMobAppOpenAd`, so it came in an update pack.
  - Add your own phones as **test devices** in AdMob (Settings → Test devices): real ads on a
    developer's phone, and taps on them, count as invalid traffic.
  - **Consent**: at start (`UIRoot`, two seconds after the first screen) `Ads.consent()` asks
    Google's User Messaging Platform whether this player must be asked (EEA, UK, Switzerland) and
    shows Google's form once; no ad loads until consent is settled. Where the rules give players a
    way to change it, Settings → Purchases shows **Ad privacy choices**. Set up the form's messages
    in AdMob → Privacy & messaging (GDPR, and US states).
  - Requests ask for teen-rated ads at most (`max_ad_content_rating` T), not child-directed.
  - The website serves `app-ads.txt` at its root (`google.com, pub-7025975017983214, DIRECT,
    f08c47fec0942fa0`); the Play listing's website must be that site.

Check an export with `aapt2 dump badging` (permissions) and `aapt2 dump xmltree --file
AndroidManifest.xml` (the `org.godotengine.plugin.v2.*` entries and the
`com.google.android.gms.ads.APPLICATION_ID` meta-data).

## Compatibility checklist (1 December 2026)

| | |
|---|---|
| Android versions | 7.0 (API 24) to 16 (API 36); target 36 as Play requires |
| Graphics | OpenGL ES 3.0 (GL Compatibility renderer), on essentially every device since 2014; Vulkan isn't needed |
| CPUs | The Play bundle has arm64-v8a, armeabi-v7a, x86_64 and x86 (older Intel phones); Play sends each phone only its own |
| 16 KB memory pages | Native libraries uncompressed and 16 KB aligned in the bundle (`zipalign -c -P 16`); required by Play for target 35+ |
| Screens | Small to extra-large, phones to tablets and Chromebooks; landscape either way up; cutouts and rounded corners (`SafeArea`); `appCategory` game, so Android 16's large-screen orientation override doesn't apply |
| Input | Touch, mouse, keyboard, game controllers (`GamepadCursor`); Android's back button and gesture (`UIRoot.go_back`) |
| Text entry | The on-screen keyboard slides the screen up (`UIRoot.follow_keyboard`), also for Help & support's text area |
| Store services | Billing needs the Play Store and ads Google Play services, which every phone that installs from Google Play has. A copy sideloaded onto a phone without them (some Huawei phones) is untested |

Play's **pre-launch report** (Release → Testing → Pre-launch report) installs every build uploaded to
a testing track on a range of real phones and tablets and lists crashes, screenshots and
accessibility notes: check it for each release.
