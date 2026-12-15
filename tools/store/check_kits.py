"""Checks store_kits/ against the stores' rules: every image's exact size, format and alpha, every
text field's length, the videos' format, and words a store doesn't allow.

    python tools/store/check_kits.py

Prints one line per problem and exits 1 if there are any (0 when everything passes). The limits are
the ones written in each platform's README, with their sources.
"""

import glob
import json
import os
import re
import shutil
import subprocess
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
KITS = os.path.join(ROOT, "store_kits")
FFPROBE = shutil.which("ffprobe") or r"C:\ffmpeg\ffmpeg-2025\bin\ffprobe.exe"

problems = []
checked = {"images": 0, "texts": 0, "videos": 0}


def bad(path, why):
    problems.append(f"{os.path.relpath(path, ROOT)}: {why}")


def k(*parts):
    return os.path.join(KITS, *parts)


# --- Images -----------------------------------------------------------------------------------------

def image(path, size=None, fmt=None, alpha=None, max_kb=None, ratio=None, sides=None, width_or_height=None):
    """size (w, h) exact; fmt 'PNG'/'JPEG' or a tuple; alpha True (must have) / False (must not);
    ratio (w, h) within 1 %; sides (min, max) for both sides; width_or_height (w, h): one matches."""
    if not os.path.exists(path):
        bad(path, "missing")
        return
    checked["images"] += 1
    with Image.open(path) as im:
        w, h = im.size
        has_alpha = im.mode in ("RGBA", "LA", "PA") or (im.mode == "P" and "transparency" in im.info)
        if size and (w, h) != tuple(size):
            bad(path, f"is {w}x{h}, must be {size[0]}x{size[1]}")
        if fmt and im.format not in ((fmt,) if isinstance(fmt, str) else fmt):
            bad(path, f"is {im.format}, must be {fmt}")
        if alpha is True and not has_alpha:
            bad(path, "needs an alpha channel")
        if alpha is False and has_alpha:
            bad(path, f"must not have alpha (mode {im.mode})")
        if ratio and abs(w / h - ratio[0] / ratio[1]) > 0.01:
            bad(path, f"is {w}x{h}, must be {ratio[0]}:{ratio[1]}")
        if sides and not (sides[0] <= min(w, h) and max(w, h) <= sides[1]):
            bad(path, f"sides {w}x{h} outside {sides[0]}-{sides[1]} px")
        if width_or_height and w != width_or_height[0] and h != width_or_height[1]:
            bad(path, f"is {w}x{h}: must be {width_or_height[0]} wide or {width_or_height[1]} tall")
    if max_kb and os.path.getsize(path) > max_kb * 1024:
        bad(path, f"is {os.path.getsize(path) // 1024} KB, at most {max_kb} KB")


def image_set(folder, pattern, count, **rules):
    files = sorted(glob.glob(os.path.join(folder, pattern)))
    if not count[0] <= len(files) <= count[1]:
        bad(folder, f"has {len(files)} images, needs {count[0]}-{count[1]}")
    for f in files:
        image(f, **rules)


def images():
    # Google Play (support.google.com/googleplay/android-developer/answer/9866151)
    gp = k("google_play")
    image(os.path.join(gp, "graphics", "icon_512.png"), (512, 512), "PNG", alpha=True, max_kb=1024)
    image(os.path.join(gp, "graphics", "feature_graphic_1024x500.png"), (1024, 500), ("PNG", "JPEG"), alpha=False, max_kb=15 * 1024)
    image_set(os.path.join(gp, "screenshots", "phone"), "*.jpg", (2, 8), fmt="JPEG", alpha=False, ratio=(16, 9), sides=(320, 3840), max_kb=8 * 1024)
    image_set(os.path.join(gp, "screenshots", "tablet_7in"), "*.jpg", (1, 8), fmt="JPEG", alpha=False, ratio=(16, 9), sides=(320, 3840), max_kb=8 * 1024)
    image_set(os.path.join(gp, "screenshots", "tablet_10in"), "*.jpg", (1, 8), fmt="JPEG", alpha=False, ratio=(16, 9), sides=(1080, 7680), max_kb=8 * 1024)
    # Foldables, inner screen (Google, 2026): exactly 1:1 with sides 320-3,840, and exactly 4:3 with sides 427-3,840.
    image_set(os.path.join(gp, "screenshots", "foldable_1x1"), "*.jpg", (1, 8), fmt="JPEG", alpha=False, ratio=(1, 1), sides=(320, 3840), max_kb=8 * 1024)
    image_set(os.path.join(gp, "screenshots", "foldable_4x3"), "*.jpg", (1, 8), fmt="JPEG", alpha=False, ratio=(4, 3), sides=(427, 3840), max_kb=8 * 1024)
    # Steam (partner.steamgames.com/doc/store/assets/standard, .../libraryassets, .../community)
    st = k("steam")
    for name, size in [("header_capsule_920x430.jpg", (920, 430)), ("small_capsule_462x174.jpg", (462, 174)),
                       ("main_capsule_1232x706.jpg", (1232, 706)), ("vertical_capsule_748x896.jpg", (748, 896)),
                       ("page_background_1438x810.jpg", (1438, 810))]:
        image(os.path.join(st, "store_capsules", name), size, ("JPEG", "PNG"), alpha=False)
    image(os.path.join(st, "library", "library_capsule_600x900.jpg"), (600, 900), ("JPEG", "PNG"), alpha=False)
    image(os.path.join(st, "library", "library_header_920x430.jpg"), (920, 430), ("JPEG", "PNG"), alpha=False)
    image(os.path.join(st, "library", "library_hero_3840x1240.jpg"), (3840, 1240), ("JPEG", "PNG"), alpha=False)
    logos = glob.glob(os.path.join(st, "library", "library_logo_*.png"))
    if len(logos) != 1:
        bad(os.path.join(st, "library"), "needs exactly one library_logo_*.png")
    for f in logos:
        image(f, fmt="PNG", alpha=True, width_or_height=(1280, 720))
    image(os.path.join(st, "icons", "app_icon_184x184.jpg"), (184, 184), "JPEG", alpha=False)
    image(os.path.join(st, "icons", "shortcut_icon_512x512.png"), (512, 512), "PNG")
    if not os.path.exists(os.path.join(st, "icons", "shortcut_icon.ico")):
        bad(os.path.join(st, "icons", "shortcut_icon.ico"), "missing")
    files = sorted(glob.glob(os.path.join(st, "screenshots", "*.jpg")))
    if len(files) < 5:
        bad(os.path.join(st, "screenshots"), f"has {len(files)} screenshots, Steam needs at least 5")
    for f in files:
        image(f, fmt="JPEG", alpha=False, ratio=(16, 9))
        with Image.open(f) as im:
            if im.size[0] < 1920:
                bad(f, "narrower than 1920 px")
    # App Store (developer.apple.com/help/app-store-connect/reference/screenshot-specifications)
    ap = k("app_store")
    image(os.path.join(ap, "icon", "app_icon_1024.png"), (1024, 1024), "PNG", alpha=False)
    for folder, size in [("iphone_6.9in", (2868, 1320)), ("iphone_6.5in", (2778, 1284)), ("iphone_6.3in", (2622, 1206)),
                         ("ipad_13in", (2752, 2064))]:
        image_set(os.path.join(ap, "screenshots", folder), "*.jpg", (1, 10), size=size, fmt="JPEG", alpha=False)
    # Web
    wb = k("web")
    image(os.path.join(wb, "link_preview", "og_image_1200x630.jpg"), (1200, 630), "JPEG", alpha=False, max_kb=1024)
    image(os.path.join(wb, "itch_io", "cover_630x500.png"), (630, 500), "PNG", max_kb=3 * 1024)
    image(os.path.join(wb, "itch_io", "banner_1920x400.jpg"), (1920, 400), "JPEG")
    image_set(os.path.join(wb, "screenshots"), "*.jpg", (3, 8), size=(1920, 1080), fmt="JPEG", alpha=False)
    for n in (512, 192, 180):
        image(os.path.join(wb, "icons", f"icon_{n}.png"), (n, n), "PNG")
    # Shared masters
    sh = k("shared")
    image(os.path.join(sh, "key_art", "key_wide_clean_3840x2160.jpg"), (3840, 2160), "JPEG")
    image(os.path.join(sh, "key_art", "key_tall_clean_2000x3000.jpg"), (2000, 3000), "JPEG")
    image(os.path.join(sh, "key_art", "key_art_logo_3840x2160.jpg"), (3840, 2160), "JPEG")
    image(os.path.join(sh, "logo", "logo_2000x1480.png"), (2000, 1480), "PNG", alpha=True)
    image(os.path.join(sh, "icon", "icon_square_1024.png"), (1024, 1024), "PNG", alpha=False)


# --- Text ---------------------------------------------------------------------------------------------

def text(path, limit, minimum=1, unit="chars", strip_tags=False):
    if not os.path.exists(path):
        bad(path, "missing")
        return
    checked["texts"] += 1
    with open(path, encoding="utf-8") as f:
        t = f.read().rstrip("\n")
    if strip_tags:
        t = re.sub(r"</?[a-zA-Z-]+>\n?", "", t).strip()
    n = len(t.encode("utf-8")) if unit == "bytes" else len(t)
    if n > limit:
        bad(path, f"{n} {unit}, the limit is {limit}")
    if n < minimum:
        bad(path, f"{n} {unit}, at least {minimum}")
    return t


# Trademarks: never in any kit text. The board game's other name may appear only in Google Play's
# full descriptions, said descriptively ("known as ..."), at most GOTG_MAX times (docs/aso: the
# owner's 2026-12-15 decision; never in a title, short description, icon or caption).
GOTG = r"game of the generals"
GOTG_MAX = 4
BANNED_EVERYWHERE = [GOTG, r"stratego"]
# Google Play metadata policy: no ranking, price or call-to-action words in the title and images.
BANNED_PLAY_GRAPHICS = [r"\bfree\b", r"\bbest\b", r"#1", r"\btop\b", r"\bdownload\b", r"\bplay now\b", r"\binstall\b", r"\bsale\b", r"\bnew\b"]
# The same words in the translated listings' languages (store_kits/google_play/listing/translations).
BANNED_PLAY_LOCAL = {
    "fil": [r"\blibre(ng)?\b", r"\bpinakamahusay\b", r"\bpinakamagaling\b", r"\bi-download\b", r"\bi-install\b"],
    "es-419": [r"\bgratis\b", r"\bgratuito\b", r"\bmejor\b", r"\bnuevo\b", r"\bdescarga", r"\boferta\b"],
    "pt-BR": [r"\bgrátis\b", r"\bgratuito\b", r"\bmelhor\b", r"\bnovo\b", r"\bbaixe\b", r"\boferta\b"],
    "id": [r"\bgratis\b", r"\bterbaik\b", r"\bbaru\b", r"\bunduh\b", r"\bdiskon\b"],
}
# App Store Review Guideline 2.3.10: no other platforms in the metadata; 2.3.7: no prices.
BANNED_APPLE = [r"\bandroid\b", r"google", r"\bsteam\b", r"\bfree\b", r"\$\d"]


def words(path, patterns, what):
    if not os.path.exists(path):
        return
    with open(path, encoding="utf-8") as f:
        t = f.read().lower()
    for p in patterns:
        if re.search(p, t):
            bad(path, f"contains '{p}' ({what})")


def play_listing(folder, banned):
    """One Play store listing (the main one or a translation): the three fields' lengths, no ranking or
    price words in the title and short description, and the board game's other name only in the full
    description, at most GOTG_MAX times."""
    text(os.path.join(folder, "title.txt"), 30)
    text(os.path.join(folder, "short_description.txt"), 80)
    full = text(os.path.join(folder, "full_description.txt"), 4000, minimum=2500) or ""
    for name in ("title.txt", "short_description.txt"):
        words(os.path.join(folder, name), banned, "Play metadata policy")
    uses = len(re.findall(GOTG, full.lower()))
    if uses > GOTG_MAX:
        bad(os.path.join(folder, "full_description.txt"), f"says '{GOTG}' {uses} times, at most {GOTG_MAX}")


def play_full_description(path):
    rel = os.path.relpath(path, k("google_play", "listing")).replace(os.sep, "/")
    return rel == "full_description.txt" or re.fullmatch(r"translations/[^/]+/full_description\.txt", rel) is not None


def release_notes(path):
    """Play's release notes: one <lang>...</lang> block per language, 500 characters each."""
    if not os.path.exists(path):
        bad(path, "missing")
        return
    checked["texts"] += 1
    with open(path, encoding="utf-8") as f:
        blocks = re.findall(r"<([a-zA-Z-]+)>\n?(.*?)\n?</\1>", f.read(), re.S)
    if not blocks:
        bad(path, "no <lang>...</lang> block")
    for lang, body in blocks:
        if len(body.strip()) > 500:
            bad(path, f"{lang}: {len(body.strip())} chars, the limit is 500")
        if not body.strip():
            bad(path, f"{lang}: empty")


def texts():
    gp = k("google_play", "listing")
    play_listing(gp, BANNED_PLAY_GRAPHICS)
    for f in glob.glob(os.path.join(gp, "release_notes_*.txt")):
        release_notes(f)
    translations = sorted(glob.glob(os.path.join(gp, "translations", "*", "")))
    for folder in translations:
        lang = os.path.basename(os.path.dirname(folder))
        if lang not in BANNED_PLAY_LOCAL:
            bad(folder, f"unknown language '{lang}': add its promotional words to BANNED_PLAY_LOCAL")
        play_listing(folder, BANNED_PLAY_GRAPHICS + BANNED_PLAY_LOCAL.get(lang, []))
    alt = k("google_play", "screenshots", "alt_text.txt")
    if os.path.exists(alt):
        with open(alt, encoding="utf-8") as f:
            for line in f:
                if line.strip() and not line.startswith("#"):
                    body = line.split(":", 1)[1].strip()
                    checked["texts"] += 1
                    if len(body) > 140:
                        bad(alt, f"alt text over 140 characters: {body[:40]}...")
    text(k("steam", "store_page", "short_description.txt"), 300)
    text(k("steam", "store_page", "about_this_game.txt"), 50000)
    words(k("steam", "store_page", "about_this_game.txt"), [r"https?://", r"www\."], "Steam: no links in the description")
    words(k("steam", "store_page", "short_description.txt"), [r"https?://", r"www\."], "Steam: no links")
    ap = k("app_store", "metadata")
    text(os.path.join(ap, "name.txt"), 30, minimum=2)
    text(os.path.join(ap, "subtitle.txt"), 30)
    text(os.path.join(ap, "promotional_text.txt"), 170)
    text(os.path.join(ap, "description.txt"), 4000)
    kw = text(os.path.join(ap, "keywords.txt"), 100, unit="bytes")
    if kw and (", " in kw or "salpakan" in kw.lower() or "tactics" in kw.lower()):
        bad(os.path.join(ap, "keywords.txt"), "keywords: no spaces after commas, and no words from the app name")
    text(os.path.join(ap, "review_notes.txt"), 4000)
    for name in ["name.txt", "subtitle.txt", "promotional_text.txt", "description.txt", "keywords.txt"]:
        words(os.path.join(ap, name), BANNED_APPLE, "App Store metadata")
    # Screenshot captions: Play and App Store art share the "store" set.
    cap_path = k("shared", "screenshot_captions.json")
    with open(cap_path, encoding="utf-8") as f:
        cap = json.load(f)
    for c in cap["store"]:
        line = (c["headline"] + " " + c["subline"]).lower()
        checked["texts"] += 1
        for p in BANNED_PLAY_GRAPHICS + BANNED_APPLE:
            if re.search(p, line):
                bad(cap_path, f"store caption '{c['headline']}' contains '{p}'")
        if len(c.get("alt", "")) > 140:
            bad(cap_path, f"alt text over 140 characters for {c['shot']}")
    # Web page head: title <= 60, description <= 160 (what search results show).
    head = k("web", "site", "head_meta.html")
    if os.path.exists(head):
        with open(head, encoding="utf-8") as f:
            h = f.read()
        title = re.search(r"<title>(.*?)</title>", h).group(1)
        desc = re.search(r'name="description" content="(.*?)"', h).group(1)
        checked["texts"] += 2
        if len(title) > 60:
            bad(head, f"<title> is {len(title)} characters, keep it to 60")
        if len(desc) > 160:
            bad(head, f"meta description is {len(desc)} characters, keep it to 160")
    # Product files.
    with open(k("google_play", "in_app_products", "one_time_products.json"), encoding="utf-8") as f:
        play = json.load(f)
    for p in play["oneTimeProducts"]:
        checked["texts"] += 1
        if not re.fullmatch(r"[a-z0-9][a-z0-9_.]*", p["productId"]):
            bad(k("google_play", "in_app_products"), f"bad product id {p['productId']}")
        for listing in p["listings"]:
            if len(listing["title"]) > 55 or len(listing["description"]) > 200:
                bad(k("google_play", "in_app_products"), f"{p['productId']}: title <= 55, description <= 200")
    with open(k("app_store", "in_app_purchases", "in_app_purchases.json"), encoding="utf-8") as f:
        apple = json.load(f)
    for p in apple["products"]:
        checked["texts"] += 1
        if not (2 <= len(p["display_name"]) <= 30 and len(p["description"]) <= 45 and len(p["reference_name"]) <= 64):
            bad(k("app_store", "in_app_purchases"), f"{p['product_id']}: display name 2-30, description 45, reference name 64")
        if not re.fullmatch(r"[A-Za-z0-9_.-]{1,100}", p["product_id"]):
            bad(k("app_store", "in_app_purchases"), f"bad product id {p['product_id']}")
    # No franchise names anywhere in the kits' text (Play's full descriptions: see play_listing).
    for path in glob.glob(os.path.join(KITS, "**", "*"), recursive=True):
        if os.path.isfile(path) and path.endswith((".txt", ".md", ".json", ".html", ".csv")):
            banned = [p for p in BANNED_EVERYWHERE if p != GOTG] if play_full_description(path) else BANNED_EVERYWHERE
            words(path, banned, "trademarked name")


# --- Videos ------------------------------------------------------------------------------------------

def probe(path):
    out = subprocess.run([FFPROBE, "-v", "error", "-show_entries",
                          "format=duration:stream=codec_type,codec_name,width,height,r_frame_rate,channels,sample_rate,profile",
                          "-of", "json", path], capture_output=True, text=True)
    return json.loads(out.stdout or "{}")


def video(path, size, min_s, max_s, max_fps=60, max_mb=None):
    if not os.path.exists(path):
        bad(path, "missing (python tools/store/make_trailer.py)")
        return
    checked["videos"] += 1
    info = probe(path)
    v = next((s for s in info.get("streams", []) if s["codec_type"] == "video"), None)
    a = next((s for s in info.get("streams", []) if s["codec_type"] == "audio"), None)
    dur = float(info.get("format", {}).get("duration", 0))
    if not v or v["codec_name"] != "h264":
        bad(path, "video must be H.264")
    elif (v["width"], v["height"]) != size:
        bad(path, f"is {v['width']}x{v['height']}, must be {size[0]}x{size[1]}")
    else:
        num, den = v["r_frame_rate"].split("/")
        if int(num) / int(den) > max_fps + 0.01:
            bad(path, f"{v['r_frame_rate']} fps, at most {max_fps}")
    if not a or a["codec_name"] != "aac" or int(a.get("channels", 0)) != 2:
        bad(path, "audio must be AAC stereo")
    if not min_s <= dur <= max_s:
        bad(path, f"{dur:.1f} s, must be {min_s}-{max_s} s")
    if max_mb and os.path.getsize(path) > max_mb * 1e6:
        bad(path, f"{os.path.getsize(path) / 1e6:.1f} MB, keep it under {max_mb} MB (git)")


def videos():
    video(k("shared", "video", "trailer_1920x1080.mp4"), (1920, 1080), 30, 60, max_fps=30, max_mb=45)
    video(k("app_store", "previews", "iphone_preview_1920x886.mp4"), (1920, 886), 15, 30, max_fps=30)
    video(k("app_store", "previews", "ipad_preview_1600x1200.mp4"), (1600, 1200), 15, 30, max_fps=30)


def main():
    if not os.path.exists(os.path.join(KITS, ".gdignore")):
        bad(os.path.join(KITS, ".gdignore"), "missing: Godot would import the kits into the game")
    images()
    texts()
    videos()
    print(f"Checked {checked['images']} images, {checked['texts']} text fields, {checked['videos']} videos.")
    for p in problems:
        print("  PROBLEM", p)
    print("PASS" if not problems else f"FAIL ({len(problems)} problems)")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
