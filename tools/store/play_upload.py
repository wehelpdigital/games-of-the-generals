"""play_upload.py [--aab PATH] [--out DIR]: everything Google Play asks for, in one folder to upload from.

Gathers the Play kit (store_kits/google_play) and the signed app bundle into play_store_upload/
(git-ignored), numbered in the order the Play Console asks for them: the bundle, the app name, the
icon, the screenshots, the feature graphic, the descriptions, the privacy policy, the content
rating answers and the data safety answers. Texts are plain .txt files. Run it again after the kit
or the bundle changes: it replaces the folder's contents.
"""
import argparse
import csv
import os
import re
import shutil
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
KIT = os.path.join(ROOT, "store_kits", "google_play")
TOOLCHAIN = "F:/godot/android-toolchain"
SITE = "https://dragonscalegames.digital"
GAME_SERVER = "https://games-of-the-generals-web-production-6zraos.laravel.cloud"
PACKAGE = "com.dragonscalegames.salpakan"
SAMPLE_ADMOB_APP = "ca-app-pub-3940256099942544~3347511713"  # Google's test app id.
# Play Console's names for the listing translations in store_kits/google_play/listing/translations.
LANGUAGES = {"fil": "Filipino", "es-419": "Spanish (Latin America)", "pt-BR": "Portuguese (Brazil)", "id": "Indonesian"}


def read(*parts):
    with open(os.path.join(KIT, *parts), encoding="utf-8") as f:
        return f.read().strip()


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\r\n") as f:  # Notepad-friendly.
        f.write(text.rstrip() + "\n")


def plain(markdown):
    """Markdown answers as plain text: tables become "question: answer (why)" lines."""
    out = []
    header = []  # The table's column names.
    lines = markdown.splitlines()
    for n, line in enumerate(lines):
        if re.match(r"^\|\s*:?-", line):
            continue  # A table's divider.
        if line.startswith("|"):
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if n + 1 < len(lines) and re.match(r"^\|\s*:?-", lines[n + 1]):
                header = cells  # The row over the divider names the columns.
                continue
            # A row: its first cell, then each other cell under its column's name.
            line = f"- {cells[0]}" + "".join(f"\n    {header[i] if i < len(header) else ''}: {cell}"
                                             for i, cell in enumerate(cells) if i > 0 and cell)
        heading = re.match(r"^(#+)\s+(.*)", line)
        if heading:
            title = heading.group(2)
            line = title.upper() if len(heading.group(1)) == 1 else f"{title}\n{'-' * len(title)}"
        line = re.sub(r"\*\*(.+?)\*\*", r"\1", line)
        line = re.sub(r"\*(.+?)\*", r"\1", line)
        line = line.replace("`", "").replace("../../shared/", "store_kits/shared/").replace("../shared/", "store_kits/shared/")
        line = re.sub(r"<(https?://[^>]+)>", r"\1", line)
        out.append(line)
    return re.sub(r"\n{3,}", "\n\n", "\n".join(out)).strip()


def bundle_facts(aab):
    """versionCode, versionName and the AdMob app id inside the bundle (bundletool), or None."""
    java = os.path.join(TOOLCHAIN, "jdk-17", "bin", "java.exe")
    tool = os.path.join(TOOLCHAIN, "bundletool", "bundletool-all.jar")
    if not (os.path.exists(java) and os.path.exists(tool)):
        return None
    result = subprocess.run([java, "-jar", tool, "dump", "manifest", "--bundle", aab], capture_output=True, text=True)
    if result.returncode != 0:
        return None
    manifest = result.stdout
    def attr(pattern):
        m = re.search(pattern, manifest)
        return m.group(1) if m else "?"
    return {"code": attr(r'android:versionCode="(\d+)"'), "name": attr(r'android:versionName="([^"]+)"'),
            "package": attr(r'package="([^"]+)"'),
            "admob": attr(r'gms\.ads\.APPLICATION_ID" android:value="([^"]+)"')}


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--aab", default=os.path.join(os.path.expanduser("~"), "Downloads", "SalpakGenerals-1.0.0-upload-to-play.aab"),
                    help="the signed bundle (tools/android/make_update.py --aab)")
    ap.add_argument("--out", default=os.path.join(ROOT, "play_store_upload"))
    args = ap.parse_args()
    out = args.out
    os.makedirs(out, exist_ok=True)
    for name in os.listdir(out):  # Empty it, keeping the folder (it may be open in Explorer).
        path = os.path.join(out, name)
        shutil.rmtree(path) if os.path.isdir(path) else os.remove(path)
    # Godot skips a folder with a .gdignore: its pictures are never imported or packed into a build.
    open(os.path.join(out, ".gdignore"), "w").close()

    # 1. The app bundle.
    bundle_dir = os.path.join(out, "1_app_bundle")
    os.makedirs(bundle_dir)
    about = ["APP BUNDLE (.aab)", "", "Play Console > Test and release > (a track) > Create new release > App bundles: upload the .aab here.", ""]
    if os.path.exists(args.aab):
        shutil.copy2(args.aab, os.path.join(bundle_dir, os.path.basename(args.aab)))
        facts = bundle_facts(args.aab)
        about += [f"File: {os.path.basename(args.aab)} ({os.path.getsize(args.aab) / 1e6:.0f} MB)"]
        if facts:
            about += [f"Package: {facts['package']}", f"Version: {facts['name']} (versionCode {facts['code']})",
                      f"AdMob app id inside: {facts['admob']}"]
            if facts["admob"] == SAMPLE_ADMOB_APP:
                about += ["", "NOTE: this is Google's SAMPLE AdMob app id, so the app shows test ads and earns nothing.",
                          "Fine for internal and closed testing. Before production, create the app in AdMob and build",
                          "a new bundle with SALPAKAN_ADMOB_APP_ID set (docs/android.md), with a higher versionCode."]
        about += ["", "Signed with the upload key (F:/godot/android-toolchain/keystores/salpakan-upload.keystore).",
                  "Play App Signing keeps the app signing key; keep a backup of the upload key and its password.",
                  "The game's own code updates itself after install (tools/android/make_update.py), so this",
                  "bundle only needs replacing for native changes: the AdMob id, plugins, the engine."]
    else:
        about += [f"MISSING: no bundle at {args.aab}. Build one with tools/android/make_update.py --aab (docs/android.md)."]
    write(os.path.join(bundle_dir, "about_this_bundle.txt"), "\n".join(about))

    # 2. App name.
    title = read("listing", "title.txt")
    write(os.path.join(out, "2_app_name.txt"), f"{title}\n\n(Default store listing > App name. {len(title)} of 30 characters.)")

    # 3. App icon and 5. feature graphic.
    shutil.copy2(os.path.join(KIT, "graphics", "icon_512.png"), os.path.join(out, "3_app_icon_512x512.png"))
    shutil.copy2(os.path.join(KIT, "graphics", "feature_graphic_1024x500.png"), os.path.join(out, "5_feature_graphic_1024x500.png"))

    # 4. Screenshots.
    shots = os.path.join(out, "4_screenshots")
    for kind in ["phone", "tablet_7in", "tablet_10in", "foldable_1x1", "foldable_4x3"]:
        shutil.copytree(os.path.join(KIT, "screenshots", kind), os.path.join(shots, kind))
    alt = read("screenshots", "alt_text.txt")
    write(os.path.join(shots, "alt_text.txt"), alt)
    write(os.path.join(shots, "where_they_go.txt"), "\n".join([
        "SCREENSHOTS (Default store listing > Graphics)",
        "",
        "phone/        -> Phone screenshots (all 8, in order: 01 first)",
        "tablet_7in/   -> 7-inch tablet screenshots",
        "tablet_10in/  -> 10-inch tablet screenshots",
        "foldable_1x1/ -> Foldable screenshots, inner screen 1:1 (2106x2106)",
        "foldable_4x3/ -> Foldable screenshots, inner screen 4:3 (2688x2016)",
        "  (Optional until April 2027, then at least one of each. Games need no outer-screen set:",
        "  the folded phone uses the phone screenshots.)",
        "",
        "Each picture can take an alt text: alt_text.txt has one per picture (the same for every set).",
        "Landscape 16:9 JPEGs at 1080p or more, so Play can feature them in its game recommendations."]))

    # 6. Descriptions.
    short = read("listing", "short_description.txt")
    full = read("listing", "full_description.txt")
    notes = read("listing", "release_notes_1.0.0.txt")
    write(os.path.join(out, "6_app_description.txt"), "\n".join([
        f"SHORT DESCRIPTION ({len(short)} of 80 characters)", "", short, "", "",
        f"FULL DESCRIPTION ({len(full)} of 4,000 characters)", "", full, "", "",
        "RELEASE NOTES for version 1.0.0 (Create new release > Release notes: paste all of it; one block per language, 500 characters each)", "", notes]))

    # 6b. The listing in other languages (Play shows each to phones set to that language).
    langs = os.path.join(KIT, "listing", "translations")
    blocks = ["LISTING TRANSLATIONS", "",
              "Grow users > Store presence > Store listings > Default store listing > Manage translations > Add your own translations:",
              "tick the languages below, then for each one paste its app name, short description and full",
              "description (the graphics are shared with English). The game itself plays in all five languages",
              "(Settings > Language); each description lists them in its last question.", ""]
    for code in sorted(os.listdir(langs)) if os.path.isdir(langs) else []:
        t = read("listing", "translations", code, "title.txt")
        sd = read("listing", "translations", code, "short_description.txt")
        fd = read("listing", "translations", code, "full_description.txt")
        blocks += ["=" * 72, f"{LANGUAGES.get(code, code)}  ({code})", "=" * 72, "",
                   f"APP NAME ({len(t)} of 30)", "", t, "",
                   f"SHORT DESCRIPTION ({len(sd)} of 80)", "", sd, "",
                   f"FULL DESCRIPTION ({len(fd)} of 4,000)", "", fd, "", ""]
    write(os.path.join(out, "6b_translations.txt"), "\n".join(blocks))

    # 7. Privacy policy.
    write(os.path.join(out, "7_privacy_policy.txt"), "\n".join([
        "PRIVACY POLICY URL (Policy and programs > App content > Privacy policy)", "",
        f"{SITE}/privacy", "",
        "The studio website's policy. It covers Salpak Generals! on Android: the account, profile and",
        "hometown, chat, purchases through Google Play, AdMob ads (after a game, on opening; No Ads), analytics,",
        "and deleting the account. It is public and needs no sign-in, as Play requires.", "",
        "Also asked for:",
        f"- Delete account URL (Data safety > Data deletion): {SITE}/delete-account",
        "  (in the app: Settings > Delete account)",
        f"- Website (Store settings > Store listing contact details): {SITE}",
        f"- Support page: {SITE}/support",
        f"- Terms of service (Play doesn't ask for it): {SITE}/terms"]))

    # 8. Content rating, target audience, ads, app access. 9. Data safety.
    write(os.path.join(out, "8_content_rating.txt"), plain(read("questionnaires", "content_rating_and_audience.md")))
    write(os.path.join(out, "9_data_safety.txt"), plain(read("questionnaires", "data_safety.md")))

    # 10. In-app products.
    products_dir = os.path.join(out, "10_in_app_products")
    os.makedirs(products_dir)
    for name in ["products.csv", "one_time_products.json"]:
        shutil.copy2(os.path.join(KIT, "in_app_products", name), os.path.join(products_dir, name))
    with open(os.path.join(KIT, "in_app_products", "products.csv"), encoding="utf-8", newline="") as f:
        products = list(csv.DictReader(f))
    lines = ["IN-APP PRODUCTS (Monetize with Play > Products > One-time products)", "",
             f"{len(products)} one-time products. The Products page opens once a bundle with Play Billing (this one) is on a",
             "testing track. For each product, in this order:", "",
             "  1. Create one-time product: Product ID and Name, Description (exactly as below).",
             "  2. Add a purchase option: ID  buy , type Buy, tick Backwards compatible (the app uses it).",
             "  3. Price: the US price below, then let Play fill in every other country from it",
             "     (Set prices / Bulk edit pricing).",
             "  4. Activate the product (and the purchase option).", "",
             "The product IDs must be exactly these: the app and the server ask Google Play for them by id.", ""]
    for i, p in enumerate(products, 1):
        lines += [f"{i}. {p['product_id']}",
                  f"   Name:        {p['title']}",
                  f"   Description: {p['description']}",
                  f"   Price:       US$ {p['price_usd']}",
                  f"   In the app:  {p['kind']}",
                  f"   Pays for:    {p['sells']}", ""]
    lines += ["How it works: every cosmetic in the shop costs $1 to $5, so each price has one product. The app",
              "asks the server for an order, Google Play charges the matching product, and the server checks",
              "the purchase with Google and gives the player the item. Powerups and credits are never sold",
              "for money.", "",
              "SO THAT PURCHASES WORK (once, on the server side; docs/monetization.md in the web repo):",
              "  a. Google Cloud (the project linked to the Play Console): enable the Google Play Android",
              "     Developer API, create a service account and a JSON key for it.",
              "  b. Play Console > Users and permissions > Invite new users: the service account's email,",
              "     with access to this app and the permissions View financial data and Manage orders and",
              "     subscriptions (can take up to a day to work).",
              f"  c. Laravel Cloud (the game server) environment: GOOGLE_PLAY_PACKAGE={PACKAGE} and",
              "     GOOGLE_PLAY_SERVICE_ACCOUNT_JSON (the key file, base64), then redeploy. Check:",
              f"     {GAME_SERVER}/api/store should then show \"google_play\":true",
              "     (it shows false today). Never put the key in git.",
              "  d. Play Console > Settings > License testing: add your testers' Google accounts. Their",
              "     purchases are free test purchases.", "",
              "Also in this folder: products.csv (the same list) and one_time_products.json (the same",
              "products for the Google Play Developer API, if you'd rather create them by script)."]
    write(os.path.join(products_dir, "products.txt"), "\n".join(lines))

    # 11. The promo video: Play takes a YouTube link, not a file.
    video_dir = os.path.join(out, "11_promo_video")
    os.makedirs(video_dir)
    shutil.copy2(os.path.join(ROOT, "store_kits", "shared", "video", "trailer_1920x1080.mp4"),
                 os.path.join(video_dir, "SalpakGenerals_trailer_1920x1080.mp4"))
    write(os.path.join(video_dir, "how_to_upload.txt"), "\n".join([
        "PROMO VIDEO (Default store listing > Video): a YouTube link", "",
        "1. Upload SalpakGenerals_trailer_1920x1080.mp4 to YouTube (the studio's channel).",
        "   Title: Salpak Generals! | Official Trailer",
        "   Description: The classic board game, in 3D. Hidden ranks, real strategy: play online",
        f"   at your level, against the AI, or with a friend by link. {SITE}",
        "   Audience: No, it's not made for kids.",
        "   Visibility: Public (or Unlisted). Leave embedding on and no age restriction.",
        "   Monetization: off (Play doesn't show videos with ads in front of them).",
        "2. Copy the video's address, like https://www.youtube.com/watch?v=XXXXXXXXXXX",
        "3. Paste it in Play Console > Default store listing > Video.", "",
        "The video is 1920x1080, about 51 seconds, real gameplay with captions, the game's own CC0",
        "music and sounds, no prices and no \"free\". Play shows it above the screenshots with the",
        "feature graphic as its cover."]))

    write(os.path.join(out, "README.txt"), "\n".join([
        f"GOOGLE PLAY UPLOAD: Salpak Generals! ({PACKAGE})", "",
        "Everything for the Play Console:", "",
        "1_app_bundle/                    the .aab to upload (see about_this_bundle.txt)",
        "2_app_name.txt                   App name",
        "3_app_icon_512x512.png           App icon",
        "4_screenshots/                   Phone, tablet and foldable screenshots, with alt text",
        "5_feature_graphic_1024x500.png   Feature graphic",
        "6_app_description.txt            Short and full description (and the release notes)",
        "6b_translations.txt              The listing in Filipino, Spanish, Portuguese and Indonesian",
        "7_privacy_policy.txt             Privacy policy URL (and the delete-account, website and support URLs)",
        "8_content_rating.txt             Content rating questionnaire, target audience, ads, app access",
        "9_data_safety.txt                Data safety form",
        "10_in_app_products/              The six in-app products (products.txt) and the server setup they need",
        "11_promo_video/                  The trailer to put on YouTube, and how (the listing takes a YouTube link)", "",
        "IN THE PLAY CONSOLE, STEP BY STEP",
        "",
        "Create app: name from 2_app_name.txt, default language English (United States), Game, Free",
        "(the app is free to download; in-app purchases don't change that).",
        "",
        "Grow users > Store presence > Store listings > Default store listing:",
        "  App name (2), short and full description (6), app icon (3), feature graphic (5),",
        "  phone / 7-inch / 10-inch tablet / foldable screenshots (4), video: the YouTube link (11).",
        "  Then Manage translations > Add your own translations: the four languages in 6b.",
        "Grow users > Store presence > Store settings:",
        "  App category: Game > Board. Tags: Abstract strategy, Board, Strategy, Tactics (+ Multiplayer).",
        f"  Contact details: email (YOU: a real support address, shown publicly), website {SITE}.",
        "",
        "Policy and programs > App content (every item needs an answer):",
        "  Privacy policy (7), App access (8: reviewer login), Ads (8: yes, contains ads),",
        "  Content rating (8), Target audience and content (8: 13 and over), Data safety (9),",
        "  Advertising ID (8: yes, for advertising), Government apps / Financial features / Health /",
        "  News: no.",
        "",
        "Test and release:",
        "  Internal testing first: create a release, upload the .aab (1), release notes (6).",
        "  New personal developer accounts must run a closed test with at least 12 testers for 14 days",
        "  before applying for production.",
        "",
        "Monetize with Play > Products > One-time products: the six products (10). Then the server",
        "setup in 10_in_app_products/products.txt, or purchases fail with \"store unavailable\".",
        "",
        "STILL TO FILL IN YOURSELF",
        "- The contact email (listing and content rating).",
        "- A reviewer login for App access: a normal account on the live game (not an admin).",
        "- AdMob: the app ID is in the bundle and the two ad units (after games, opening ad) are the",
        "  server's defaults. Add your own phones as test devices in AdMob (Settings > Test devices),",
        "  and check that https://dragonscalegames.digital/app-ads.txt is live.",
        "",
        "The source files live in store_kits/google_play (in git); this folder is made from them by",
        "tools/store/play_upload.py and is not in git."]))
    print("wrote", out)


if __name__ == "__main__":
    main()
