"""Composes the store art in store_kits/ from the game's own renders.

The renders come from tests/StoreShots.tscn (in-game screens and the 3D board for key art) and
tools/store/render_svg.gd (logo and icons from the brand SVGs); tools/store/build.py makes them all
and then runs this. Everything is drawn in the brand's look: the night-purple background with a
glow, sparkles, Lilita One headlines with an ink outline, Fredoka sublines, and the game render in
a cream frame with round corners and a soft shadow.

    python tools/store/compose.py --renders build/store_renders

Writes into store_kits/<platform>/ (see store_kits/README.md for the list). Only Pillow is needed.
"""

import argparse
import importlib.util
import json
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
KITS = os.path.join(ROOT, "store_kits")
HEADING = os.path.join(ROOT, "assets", "fonts", "LilitaOne-Regular.ttf")
BODY = os.path.join(ROOT, "assets", "fonts", "Fredoka.ttf")

INK = (29, 23, 54)
CREAM = (255, 248, 236)
GOLD = (255, 207, 63)
SOFT_GOLD = (255, 226, 150)
MINT = (39, 201, 143)
PINK = (255, 79, 139)
SKY = (108, 178, 255)
# Background glows, one per screenshot in turn: the brand purple first.
ACCENTS = [(112, 72, 226), (214, 58, 128), (46, 112, 232), (22, 150, 132), (226, 112, 40), (150, 66, 214),
           (38, 140, 210), (200, 70, 90)]

JPEG = {"quality": 93, "optimize": True, "progressive": True, "subsampling": 0}


# --- Drawing helpers --------------------------------------------------------------------------------

def font(path, size, weight=None):
    f = ImageFont.truetype(path, size)
    if weight:
        f.set_variation_by_name(weight)
    return f


def background(w, h, accent, glow_at=(0.5, 0.18)):
    """The loader's night purple: a vertical fade into ink with a soft glow of the accent colour."""
    top = tuple(int(INK[i] * 0.55 + accent[i] * 0.45) for i in range(3))
    bg = Image.new("RGB", (w, h), INK)
    fade = Image.linear_gradient("L").resize((w, h))  # 0 at the top, 255 at the bottom.
    bg = Image.composite(bg, Image.new("RGB", (w, h), top), fade)
    glow = Image.new("L", (w // 4, h // 4), 0)
    d = ImageDraw.Draw(glow)
    cx, cy = glow_at[0] * w / 4, glow_at[1] * h / 4
    rx, ry = w / 4 * 0.62, h / 4 * 0.75
    steps = 40
    for i in range(steps, 0, -1):
        t = i / steps
        d.ellipse((cx - rx * t, cy - ry * t, cx + rx * t, cy + ry * t), fill=int(150 * (1 - t) ** 1.2))
    glow = glow.filter(ImageFilter.GaussianBlur(max(w, h) / 40)).resize((w, h), Image.BICUBIC)
    bright = tuple(min(255, int(c * 1.15 + 18)) for c in accent)
    return Image.composite(Image.new("RGB", (w, h), bright), bg, glow)


def dots(img, color, spacing, radius, alpha):
    """A faint polka-dot pattern, like the game's default ground."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for row, y in enumerate(range(-spacing, img.height + spacing, spacing)):
        off = spacing // 2 if row % 2 else 0
        for x in range(-spacing + off, img.width + spacing, spacing):
            d.ellipse((x - radius, y - radius * 0.7, x + radius, y + radius * 0.7), fill=color + (alpha,))
    img.alpha_composite(layer)


def sparkle(d, x, y, r, color, outline=INK):
    pts = [(x, y - r * 2), (x + r * 0.45, y - r * 0.45), (x + r * 2, y), (x + r * 0.45, y + r * 0.45),
           (x, y + r * 2), (x - r * 0.45, y + r * 0.45), (x - r * 2, y), (x - r * 0.45, y - r * 0.45)]
    d.polygon(pts, fill=color, outline=outline, width=max(1, int(r * 0.28)))


def sparkles(img, seed, boxes, scale):
    """A few four-pointed stars in the given free areas [(x0, y0, x1, y1), ...]."""
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    colors = [GOLD, MINT, PINK, CREAM, SKY]
    for i, (x0, y0, x1, y1) in enumerate(boxes):
        if x1 - x0 < 12 * scale or y1 - y0 < 12 * scale:
            continue
        r = rnd.uniform(5, 9) * scale
        sparkle(d, rnd.uniform(x0 + 2 * r, max(x0 + 2 * r, x1 - 2 * r)), rnd.uniform(y0 + 2 * r, max(y0 + 2 * r, y1 - 2 * r)),
                r, colors[(seed + i) % len(colors)])


def cover(img, w, h, focus=(0.5, 0.5)):
    """Scales an image to cover w x h and crops it around `focus` (fractions of the image)."""
    scale = max(w / img.width, h / img.height)
    big = img.resize((max(w, round(img.width * scale)), max(h, round(img.height * scale))), Image.LANCZOS)
    left = min(max(0, round(big.width * focus[0] - w / 2)), big.width - w)
    top = min(max(0, round(big.height * focus[1] - h / 2)), big.height - h)
    return big.crop((left, top, left + w, top + h))


def fit(img, w, h):
    scale = min(w / img.width, h / img.height)
    return img.resize((max(1, round(img.width * scale)), max(1, round(img.height * scale))), Image.LANCZOS)


def framed(render, w, h, scale):
    """The render in a cream frame with round corners and an ink outline (RGBA, w x h overall)."""
    border = max(3, round(7 * scale))
    radius = round(26 * scale)
    shot = render.convert("RGB").resize((w - 2 * border, h - 2 * border), Image.LANCZOS)
    frame = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), radius + border, fill=255)
    frame.paste(Image.new("RGBA", (w, h), CREAM + (255,)), (0, 0), mask)
    inner = Image.new("L", shot.size, 0)
    ImageDraw.Draw(inner).rounded_rectangle((0, 0, shot.width - 1, shot.height - 1), radius, fill=255)
    frame.paste(shot, (border, border), inner)
    ImageDraw.Draw(frame).rounded_rectangle((0, 0, w - 1, h - 1), radius + border, outline=INK, width=max(2, round(3 * scale)))
    return frame


def drop_shadow(canvas, piece, at, scale, strength=150):
    shadow = Image.new("RGBA", piece.size, (0, 0, 0, 0))
    shadow.paste((8, 4, 24, strength), (0, 0), piece.split()[3])
    pad = round(40 * scale)
    big = Image.new("RGBA", (piece.width + 2 * pad, piece.height + 2 * pad), (0, 0, 0, 0))
    big.paste(shadow, (pad, pad))
    big = big.filter(ImageFilter.GaussianBlur(16 * scale))
    canvas.alpha_composite(big, (at[0] - pad, at[1] - pad + round(12 * scale)))
    canvas.alpha_composite(piece, at)


def parts(text):
    """'Hidden ranks. *Real* strategy.' -> [(text, highlighted)]."""
    out = []
    for i, chunk in enumerate(text.split("*")):
        if chunk:
            out.append((chunk, i % 2 == 1))
    return out


def text_width(text, f):
    return sum(f.getlength(chunk) for chunk, _ in parts(text))


def sized(text, path, size, max_w, weight=None, min_size=10):
    while size > min_size:
        f = font(path, size, weight)
        if text_width(text, f) <= max_w:
            return f
        size -= 1
    return font(path, min_size, weight)


def draw_line(img, center_x, y, text, f, fill, highlight, stroke, stroke_fill=INK, shadow=0):
    """One line of text centred on center_x; *stars* switch to the highlight colour."""
    d = ImageDraw.Draw(img)
    x = center_x - text_width(text, f) / 2
    if shadow:
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        sd = ImageDraw.Draw(layer)
        sx = x
        for chunk, _ in parts(text):
            sd.text((sx, y + shadow), chunk, font=f, fill=INK + (200,), stroke_width=stroke, stroke_fill=INK + (200,))
            sx += f.getlength(chunk)
        img.alpha_composite(layer)
    for chunk, hot in parts(text):
        d.text((x, y), chunk, font=f, fill=highlight if hot else fill, stroke_width=stroke, stroke_fill=stroke_fill)
        x += f.getlength(chunk)


def save(img, path, fmt=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fmt = fmt or ("JPEG" if path.lower().endswith(".jpg") else "PNG")
    if fmt == "JPEG":
        img.convert("RGB").save(path, "JPEG", **JPEG)
    else:
        img.save(path, "PNG", optimize=True)
    print(f"  {os.path.relpath(path, ROOT)}  {img.width}x{img.height}  {os.path.getsize(path) // 1024} KB")


# --- Screenshots with captions ---------------------------------------------------------------------

def caption_shot(render, w, h, headline, subline, index, band=0.19):
    """A store screenshot: the caption on top (at most `band` of the height, Google's 20 % rule) and
    the game render below it, as large as fits."""
    scale = h / 1080
    accent = ACCENTS[index % len(ACCENTS)]
    img = background(w, h, accent).convert("RGBA")
    dots(img, CREAM, round(64 * scale), round(9 * scale), 14)
    band_h = round(h * band)
    margin_x = round(w * 0.035)
    max_text = w - 2 * margin_x
    head = sized(headline, HEADING, round(84 * scale), max_text)
    sub = sized(subline, BODY, round(40 * scale), max_text, "SemiBold")
    head_h = head.getbbox("Hg")[3]
    sub_h = sub.getbbox("Hg")[3]
    gap = round(10 * scale)
    top = max(round(10 * scale), (band_h - head_h - gap - sub_h) // 2)
    draw_line(img, w / 2, top, headline, head, CREAM, GOLD, max(2, round(5 * scale)), shadow=round(5 * scale))
    draw_line(img, w / 2, top + head_h + gap, subline, sub, SOFT_GOLD, CREAM, 0)
    # The render: under the caption, inside the side and bottom margins.
    avail_top = band_h + round(8 * scale)
    avail_w = w - 2 * margin_x
    avail_h = h - avail_top - round(h * 0.035)
    r_scale = min(avail_w / render.width, avail_h / render.height)
    fw, fh = round(render.width * r_scale), round(render.height * r_scale)
    piece = framed(render, fw, fh, scale)
    x = (w - fw) // 2
    y = avail_top + (avail_h - fh) // 2
    drop_shadow(img, piece, (x, y), scale)
    sparkles(img, index * 7 + 3, [(0, avail_top, x, h), (x + fw, avail_top, w, h), (0, 0, margin_x * 2, band_h),
                                  (w - margin_x * 2, 0, w, band_h)], scale)
    return img.convert("RGB")


# --- Key art ------------------------------------------------------------------------------------------

def logo_on(img, logo, box, shadow=True):
    """Pastes the logo fitted into box (x, y, w, h), centred, with a soft shadow."""
    x, y, w, h = box
    lg = fit(logo, w, h)
    at = (round(x + (w - lg.width) / 2), round(y + (h - lg.height) / 2))
    if shadow:
        s = max(1, img.height / 1080)
        sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
        sh.paste((10, 6, 30, 170), at, lg.split()[3])
        sh = sh.filter(ImageFilter.GaussianBlur(max(3, 14 * s)))
        img.alpha_composite(sh, (0, round(8 * s)))
    img.alpha_composite(lg, at)
    return at, lg.size


def side_shade(img, side="left", reach=0.55, strength=210, color=INK):
    """Darkens one side (or the top) so the logo stands out over busy art."""
    w, h = img.size
    if side in ("left", "right"):
        ramp = Image.linear_gradient("L").rotate(-90).resize((w, h))  # 255 at the left.
        if side == "right":
            ramp = ramp.transpose(Image.FLIP_LEFT_RIGHT)
    else:
        ramp = Image.linear_gradient("L").transpose(Image.FLIP_TOP_BOTTOM).resize((w, h))  # 255 at the top.
    ramp = ramp.point(lambda v: max(0, int((v / 255 - (1 - reach)) / reach * strength)) if v / 255 > 1 - reach else 0)
    img.alpha_composite(Image.merge("RGBA", (*Image.new("RGB", (w, h), color).split(), ramp)))


def vignette(img, strength=110):
    w, h = img.size
    mask = Image.new("L", (w // 8, h // 8), 0)
    d = ImageDraw.Draw(mask)
    for i in range(30, 0, -1):
        t = i / 30
        d.ellipse((w / 16 - w / 16 * 1.5 * t, h / 16 - h / 16 * 1.5 * t, w / 16 + w / 16 * 1.5 * t, h / 16 + h / 16 * 1.5 * t),
                  fill=int(255 * (1 - t)))
    mask = mask.filter(ImageFilter.GaussianBlur(w / 80)).resize((w, h), Image.BICUBIC)
    edge = mask.point(lambda v: int((255 - v) / 255 * strength))
    img.alpha_composite(Image.merge("RGBA", (*Image.new("RGB", (w, h), INK).split(), edge)))


def art_with_logo(key, logo, w, h, logo_box, shade="left", focus=(0.5, 0.5), reach=0.55, strength=200):
    img = cover(key, w, h, focus).convert("RGBA")
    if shade:
        side_shade(img, shade, reach, strength)
    vignette(img, 70)
    logo_on(img, logo, logo_box)
    return img


def horizontal_logo(r):
    """The logo laid out in a row for wide, short spaces: the shield and star, then the wordmark over
    the ribbon. Built from the logo's own layers (assets/brand/src/layers)."""
    shield, star = r["shield"], r["star"]
    word, ribbon = r["wordmark"], r["ribbon"]
    emblem = shield.copy()
    s = fit(star, round(shield.width * 0.61), round(shield.width * 0.61))
    emblem.alpha_composite(s, ((emblem.width - s.width) // 2, round(emblem.height * 0.17)))
    word = fit(word, 2400, 2400)
    rib = fit(ribbon, round(word.width * 0.72), 4000)
    emblem = fit(emblem, 4000, round((word.height + rib.height * 0.78) * 1.02))
    gap = round(word.height * 0.08)
    w = emblem.width + gap + word.width
    h = max(emblem.height, round(word.height + rib.height * 0.78))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.alpha_composite(emblem, (0, (h - emblem.height) // 2))
    tx = emblem.width + gap
    out.alpha_composite(word, (tx, 0))
    out.alpha_composite(rib, (tx + (word.width - rib.width) // 2, round(word.height * 0.78)))
    return out.crop(out.getbbox())


# --- Platform kits -------------------------------------------------------------------------------------

def load_renders(rdir):
    def load(*p):
        path = os.path.join(rdir, *p)
        return Image.open(path).convert("RGBA") if os.path.exists(path) else None
    r = {"dir": rdir}
    for name in ["logo", "icon_square", "icon_round", "shield", "star", "wordmark", "ribbon"]:
        r[name] = load("svg", name + ".png")
    for name in ["key_wide", "key_right", "key_tall", "key_hero"]:
        r[name] = load("key", name + ".png")
    return r


## File names for the renders in the kits.
NAMES = {"battle": "battle", "clash_19": "clash", "clash_11": "clash_vs", "powerups": "powerups",
         "powerups_card": "powerup_card", "dashboard": "online", "invite": "play_a_friend", "bootcamp": "boot_camp",
         "my_board": "my_board", "leaderboard": "rankings", "battle_tilt": "arenas", "victory": "victory",
         "controller": "controller"}


def shot(rdir, device, name):
    return Image.open(os.path.join(rdir, device, name + ".png")).convert("RGB")


def captions():
    with open(os.path.join(KITS, "shared", "screenshot_captions.json"), encoding="utf-8") as f:
        return json.load(f)


def screenshot_set(rdir, device, size, out_dir, entries, band=0.19):
    for i, c in enumerate(entries):
        img = caption_shot(shot(rdir, device, c["shot"]), size[0], size[1], c["headline"], c["subline"], i, band)
        save(img, os.path.join(out_dir, f"{i + 1:02d}_{NAMES.get(c['shot'], c['shot'])}_{size[0]}x{size[1]}.jpg"))


def shared(r):
    print("shared/")
    out = os.path.join(KITS, "shared")
    save(fit(r["logo"], 2000, 2000), os.path.join(out, "logo", "logo_2000x1480.png"))
    row = horizontal_logo(r)
    save(row.resize((2400, round(row.height * 2400 / row.width)), Image.LANCZOS), os.path.join(out, "logo", "logo_horizontal_2400.png"))
    save(r["icon_square"].convert("RGB"), os.path.join(out, "icon", "icon_square_1024.png"))
    save(r["icon_round"], os.path.join(out, "icon", "icon_rounded_1024.png"))
    for name, size in [("key_wide", (3840, 2160)), ("key_tall", (2000, 3000))]:
        save(r[name].convert("RGB"), os.path.join(out, "key_art", f"{name}_clean_{size[0]}x{size[1]}.jpg"))
    key = art_with_logo(r["key_right"], r["logo"], 3840, 2160, (180, 300, 1500, 1380), "left", reach=0.62, strength=190)
    save(key.convert("RGB"), os.path.join(out, "key_art", "key_art_logo_3840x2160.jpg"))


def google_play(r, cap):
    print("google_play/")
    out = os.path.join(KITS, "google_play")
    # 512x512 32-bit PNG icon (Play masks the corners itself): the existing listing icon, re-rendered.
    icon = fit(r["icon_square"], 512, 512)
    save(icon, os.path.join(out, "graphics", "icon_512.png"))
    # Feature graphic: 1024x500, no alpha. The logo sits left of centre (Play puts a play button in
    # the middle when there is a promo video), the board on the right.
    fg = art_with_logo(r["key_right"], r["logo"], 1024, 500, (40, 50, 440, 400), "left", reach=0.6, strength=200)
    save(fg.convert("RGB"), os.path.join(out, "graphics", "feature_graphic_1024x500.png"))
    entries = cap["store"]
    screenshot_set(r["dir"], "phone", (1920, 1080), os.path.join(out, "screenshots", "phone"), entries)
    screenshot_set(r["dir"], "tablet1610", (1920, 1080), os.path.join(out, "screenshots", "tablet_7in"), entries)
    screenshot_set(r["dir"], "tablet1610", (2560, 1440), os.path.join(out, "screenshots", "tablet_10in"), entries)
    # Foldables (inner screen, Google's sizes): one set at exactly 1:1 and one at 4:3. A game needs no
    # outer-screen set: the folded phone takes the phone screenshots.
    screenshot_set(r["dir"], "fold11", (2106, 2106), os.path.join(out, "screenshots", "foldable_1x1"), entries, band=0.14)
    screenshot_set(r["dir"], "tablet43", (2688, 2016), os.path.join(out, "screenshots", "foldable_4x3"), entries, band=0.15)
    with open(os.path.join(out, "screenshots", "alt_text.txt"), "w", encoding="utf-8", newline="\n") as f:
        f.write("# Alt text for each screenshot (Play Console > Store listing > the image's alt text, 140 characters at most).\n")
        f.write("# The same text fits every set (phone, tablets, foldables): they show the same screens.\n")
        for i, c in enumerate(entries):
            f.write(f"{i + 1:02d}_{NAMES.get(c['shot'], c['shot'])}: {c['alt']}\n")
        f.write("icon_512: The Salpakan Tactics! shield with a gold star on a night-purple tile.\n")
        f.write("feature_graphic: The Salpakan Tactics! logo beside a 3D Salpakan board set for battle in a castle arena.\n")


STEAM_SHOTS = ["battle", "clash_11", "clash_19", "powerups", "battle_tilt", "powerups_card", "bootcamp", "my_board",
               "victory", "controller"]


def steam(r):
    print("steam/")
    out = os.path.join(KITS, "steam")
    logo = r["logo"]
    cap = os.path.join(out, "store_capsules")
    save(art_with_logo(r["key_right"], logo, 920, 430, (34, 34, 420, 362), "left").convert("RGB"),
         os.path.join(cap, "header_capsule_920x430.jpg"))
    # Small capsule: the logo nearly fills it (Valve), so the row layout of the logo.
    small = cover(r["key_wide"], 462, 174, (0.5, 0.62)).convert("RGBA")
    small.alpha_composite(Image.new("RGBA", small.size, INK + (150,)))
    logo_on(small, horizontal_logo(r), (14, 10, 434, 154))
    save(small.convert("RGB"), os.path.join(cap, "small_capsule_462x174.jpg"))
    save(art_with_logo(r["key_right"], logo, 1232, 706, (50, 70, 560, 520), "left").convert("RGB"),
         os.path.join(cap, "main_capsule_1232x706.jpg"))
    vert = art_with_logo(r["key_tall"], logo, 748, 896, (64, 24, 620, 400), "top", focus=(0.5, 0.42), reach=0.6, strength=150)
    save(vert.convert("RGB"), os.path.join(cap, "vertical_capsule_748x896.jpg"))
    # Page background: ambient (Valve): the arena, blurred and dimmed into the page.
    bgimg = cover(r["key_wide"], 1438, 810).filter(ImageFilter.GaussianBlur(14)).convert("RGBA")
    bgimg.alpha_composite(Image.new("RGBA", bgimg.size, (27, 40, 56, 175)))
    save(bgimg.convert("RGB"), os.path.join(cap, "page_background_1438x810.jpg"))

    lib = os.path.join(out, "library")
    libcap = art_with_logo(r["key_tall"], logo, 600, 900, (40, 30, 520, 380), "top", focus=(0.5, 0.42), reach=0.6, strength=150)
    save(libcap.convert("RGB"), os.path.join(lib, "library_capsule_600x900.jpg"))
    save(art_with_logo(r["key_right"], logo, 920, 430, (34, 34, 420, 362), "left").convert("RGB"),
         os.path.join(lib, "library_header_920x430.jpg"))
    # Library hero: no text and no logo (the library logo goes over it).
    save(r["key_hero"].convert("RGB"), os.path.join(lib, "library_hero_3840x1240.jpg"))
    # Library logo: the logotype alone on transparency, 720 tall.
    lg = fit(logo, 1280, 720)
    save(lg, os.path.join(lib, "library_logo_%dx%d.png" % lg.size))

    icons = os.path.join(out, "icons")
    save(fit(r["icon_square"], 184, 184).convert("RGB"), os.path.join(icons, "app_icon_184x184.jpg"))
    shortcut = fit(r["icon_round"], 512, 512)
    save(shortcut, os.path.join(icons, "shortcut_icon_512x512.png"))
    shortcut.save(os.path.join(icons, "shortcut_icon.ico"), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print(f"  {os.path.relpath(os.path.join(icons, 'shortcut_icon.ico'), ROOT)}  16-256 px")

    shots = os.path.join(out, "screenshots")
    for i, name in enumerate(STEAM_SHOTS):
        save(shot(r["dir"], "desktop", name), os.path.join(shots, f"{i + 1:02d}_{NAMES.get(name, name)}_1920x1080.jpg"))


APPLE_IPHONE = {"iphone_6.9in": (2868, 1320), "iphone_6.5in": (2778, 1284), "iphone_6.3in": (2622, 1206)}


def app_store(r, cap):
    print("app_store/")
    out = os.path.join(KITS, "app_store")
    # 1024x1024 icon, square, no transparency (Apple rounds the corners).
    save(fit(r["icon_square"], 1024, 1024).convert("RGB"), os.path.join(out, "icon", "app_icon_1024.png"))
    entries = cap["store"]
    for folder, size in APPLE_IPHONE.items():
        screenshot_set(r["dir"], "phone", size, os.path.join(out, "screenshots", folder), entries, band=0.18)
    screenshot_set(r["dir"], "tablet43", (2752, 2064), os.path.join(out, "screenshots", "ipad_13in"), entries, band=0.15)


def web(r, cap):
    print("web/")
    out = os.path.join(KITS, "web")
    logo = r["logo"]
    # Link preview (Open Graph / X card), 1200x630: logo, tagline and the board.
    # It is the website's share card (tools/brand/make_social_card.py): the words in the middle
    # square, which phones in portrait and WhatsApp crop link pictures to.
    spec = importlib.util.spec_from_file_location("make_social_card", os.path.join(ROOT, "tools", "brand", "make_social_card.py"))
    card = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(card)
    og = card.compose(os.path.join(KITS, "shared", "key_art", "key_wide_clean_3840x2160.jpg"))
    save(og, os.path.join(out, "link_preview", "og_image_1200x630.jpg"))
    # itch.io-style cover, 630x500.
    cov = art_with_logo(r["key_tall"], logo, 630, 500, (125, 6, 380, 222), "top", focus=(0.5, 0.6), reach=0.5, strength=120)
    save(cov.convert("RGB"), os.path.join(out, "itch_io", "cover_630x500.png"))
    # itch.io page banner (the page header image), 960x200-ish: the row logo over the arena.
    ban = cover(r["key_hero"], 1920, 400, (0.5, 0.55)).convert("RGBA")
    ban.alpha_composite(Image.new("RGBA", ban.size, INK + (120,)))
    logo_on(ban, horizontal_logo(r), (460, 40, 1000, 320))
    save(ban.convert("RGB"), os.path.join(out, "itch_io", "banner_1920x400.jpg"))
    screenshot_set(r["dir"], "desktop", (1920, 1080), os.path.join(out, "screenshots"), cap["web"])
    # Every look in one picture (the 3D board in twelve Featured Boards), for the site and press.
    looks = sorted(p for p in os.listdir(os.path.join(r["dir"], "key")) if p.startswith("look_") and p.endswith(".png"))
    if looks:
        cols, rows = 4, 3
        w, h = 1920, 1080
        img = background(w, h, ACCENTS[0]).convert("RGBA")
        cell_w, cell_h = (w - 60) // cols, (h - 60) // rows
        for i, name in enumerate(looks[: cols * rows]):
            tile = cover(Image.open(os.path.join(r["dir"], "key", name)), cell_w - 24, cell_h - 24, (0.5, 0.55))
            piece = framed(tile, cell_w - 16, cell_h - 16, 0.6)
            drop_shadow(img, piece, (30 + (i % cols) * cell_w + 8, 30 + (i // cols) * cell_h + 8), 0.6)
        save(img.convert("RGB"), os.path.join(out, "press", "looks_collage_1920x1080.jpg"))
    # Site icons (the web build makes its own favicon from icon.svg; these are for the website).
    for size in (512, 192, 180):
        save(fit(r["icon_round"] if size != 180 else r["icon_square"], size, size), os.path.join(out, "icons", f"icon_{size}.png"))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--renders", default=os.path.join(ROOT, "build", "store_renders"))
    ap.add_argument("--only", default="", help="comma list of: shared, google_play, steam, app_store, web")
    args = ap.parse_args()
    r = load_renders(args.renders)
    cap = captions()
    steps = {"shared": lambda: shared(r), "google_play": lambda: google_play(r, cap), "steam": lambda: steam(r),
             "app_store": lambda: app_store(r, cap), "web": lambda: web(r, cap)}
    for name, step in steps.items():
        if not args.only or name in args.only.split(","):
            step()


if __name__ == "__main__":
    main()
