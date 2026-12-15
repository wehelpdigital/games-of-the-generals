"""The studio website's share cards: the pictures Facebook, Messenger, X, WhatsApp, Viber and
Telegram show with a link to it (og:image and twitter:image, 1200x630 JPEG).

In the website's light look: white and lavender with the dot pattern, ink headings, chunky pills.
Everything that matters sits in the middle square (600 px wide): phones in portrait and WhatsApp
crop link pictures to a square from the centre, so only decoration lives at the sides.

    python tools/store/site_social.py [--site website]

Writes public/images/social/home-<n>.jpg (the studio) and salpakan-<n>.jpg (the game). Facebook
keeps a picture under its URL, so a new picture gets a new number (CARD_VERSION) and the pages
name the new file.
"""

import argparse
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose as C  # noqa: E402

ROOT = C.ROOT
W, H = 1200, 630
SAFE = 600  # The middle square's width less a margin.
CARD_VERSION = 8
SITE = os.path.join(ROOT, "website")  # The website's folder (--site).
INK = (29, 22, 64)
MUTED = (70, 61, 107)
PINK = (255, 79, 134)
PINK_D = (214, 51, 108)
VIOLET = (111, 77, 255)
GOLD = (255, 191, 47)
GOLD_D = (219, 149, 0)
MINT = (22, 201, 168)
MINT_D = (12, 154, 128)
LEDGE = (228, 221, 245)
LINE = (235, 230, 247)
ARENAS = os.path.join(ROOT, "build", "store_renders", "site", "arenas")


def light_background() -> Image.Image:
    """White into lavender, the dot pattern, and soft pink, violet and mint glows."""
    card = Image.new("RGBA", (W, H), (255, 255, 255, 255))
    fade = Image.linear_gradient("L").resize((W, H)).point(lambda v: int(v * 0.55))
    card.paste((244, 240, 255, 255), (0, 0), fade)
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    for (cx, cy, r, color) in [(1080, 40, 300, (185, 166, 255, 120)), (90, 600, 280, (255, 179, 203, 120)), (600, 640, 220, (159, 240, 223, 70))]:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)
    card.alpha_composite(glow.filter(ImageFilter.GaussianBlur(90)))
    dots = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dots)
    for y in range(13, H, 26):
        for x in range(13, W, 26):
            dd.ellipse((x - 1.8, y - 1.8, x + 1.8, y + 1.8), fill=(111, 77, 255, 34))
    card.alpha_composite(dots)
    return card


def font(size: int, weight: str = "") -> object:
    return C.font(C.BODY, size, weight) if weight else C.font(C.HEADING, size)


def centred(card: Image.Image, y: int, chunks: list, f, stroke: int = 0, stroke_fill=(255, 255, 255)) -> None:
    """One line centred on the card from (text, colour) chunks; it must fit the middle square."""
    d = ImageDraw.Draw(card)
    width = sum(d.textlength(t, font=f) for t, _ in chunks)
    assert width <= SAFE + 40, f"{''.join(t for t, _ in chunks)!r} is {width:.0f} px: keep it in the middle"
    x = (W - width) / 2
    for text, color in chunks:
        d.text((x, y), text, font=f, fill=color, stroke_width=stroke, stroke_fill=stroke_fill)
        x += d.textlength(text, font=f)


def pills(card: Image.Image, y: int, items: list, f) -> None:
    """Chunky pills in a centred row: (text, fill, ledge, text colour)."""
    d = ImageDraw.Draw(card)
    pad, gap, h = 24, 14, f.size + 26
    widths = [d.textlength(t, font=f) + pad * 2 for t, *_ in items]
    x = (W - sum(widths) - gap * (len(items) - 1)) / 2
    for (text, fill, ledge, fg), w in zip(items, widths):
        d.rounded_rectangle((x, y + 6, x + w, y + h + 6), h // 2, fill=ledge)
        d.rounded_rectangle((x, y, x + w, y + h), h // 2, fill=fill)
        d.text((x + pad, y + 10), text, font=f, fill=fg)
        x += w + gap


def framed(render: Image.Image, w: int, h: int, border: int = 9, radius: int = 26) -> Image.Image:
    """A render in a white frame on a lavender ledge, like the website's arena cards."""
    shot = C.cover(render.convert("RGB"), w - border * 2, h - border * 2)
    piece = Image.new("RGBA", (w, h + 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(piece)
    d.rounded_rectangle((0, 10, w - 1, h + 9), radius, fill=LEDGE)
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius, fill=(255, 255, 255))
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, shot.width - 1, shot.height - 1), radius - border + 4, fill=255)
    piece.paste(shot, (border, border), mask)
    return piece


def drop(card: Image.Image, piece: Image.Image, at: tuple, angle: float) -> None:
    turned = piece.rotate(angle, resample=Image.BICUBIC, expand=True)
    shadow = Image.new("RGBA", turned.size, (0, 0, 0, 0))
    shadow.paste((43, 26, 110, 70), (0, 0), turned.split()[3])
    card.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)), (at[0] + 6, at[1] + 16))
    card.alpha_composite(turned, at)


def home_card() -> Image.Image:
    """The studio: its mark and name, the line, and arenas from the game at the sides."""
    card = light_background()
    left = Image.open(os.path.join(ARENAS, "arena_world_japan.png"))
    right = Image.open(os.path.join(ARENAS, "arena_world_kenya.png"))
    drop(card, framed(left, 380, 240), (-120, 300), 8)
    drop(card, framed(right, 380, 240), (930, 300), -8)
    drop(card, framed(Image.open(os.path.join(ARENAS, "arena_world_morocco.png")), 300, 190), (-60, 40), -6)
    drop(card, framed(Image.open(os.path.join(ARENAS, "arena_world_brazil.png")), 300, 190), (950, 50), 6)
    mark = Image.open(os.path.join(SITE, "public", "images", "brand", "mark-512.png")).convert("RGBA")
    mark = C.fit(mark, 104, 104)
    # The wordmark: one word, each part in its own colour (as on the website).
    name_f = font(50)
    d = ImageDraw.Draw(card)
    parts = [("Dragon", (242, 166, 0)), ("Scale", (240, 64, 122)), ("Games", (16, 173, 148))]
    name_w = sum(d.textlength(word, font=name_f) for word, _ in parts)
    x = (W - (mark.width + 14 + name_w)) / 2
    card.alpha_composite(mark, (round(x), 44))
    x += mark.width + 14
    for word, colour in parts:
        d.text((x, 68), word, font=name_f, fill=colour)
        x += d.textlength(word, font=name_f)
    head = font(70)
    centred(card, 190, [("Games made to be", INK)], head)
    centred(card, 268, [("played together.", PINK_D)], head)
    centred(card, 372, [("Play Salpak Generals! free in your browser.", MUTED)], font(29, "SemiBold"))
    pills(card, 438, [("Free to play", MINT, MINT_D, (255, 255, 255)), ("Easy to learn", PINK, PINK_D, (255, 255, 255)),
                      ("No download", GOLD, GOLD_D, INK)], font(26))
    return card.convert("RGB")


def game_card() -> Image.Image:
    """Salpak Generals!: the logo over the board, the line on a white sticker, the pills."""
    card = light_background()
    art = Image.open(os.path.join(C.KITS, "shared", "key_art", "key_wide_clean_3840x2160.jpg")).convert("RGB")
    card.alpha_composite(C.cover(art, W, H, (0.5, 0.62)).convert("RGBA"))
    # A light veil, strongest behind the words, so they read on the bright board.
    veil = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(veil)
    for i in range(60, 0, -1):
        t = i / 60
        d.ellipse((W / 2 - 520 * t, H * 0.55 - 360 * t, W / 2 + 520 * t, H * 0.55 + 360 * t), fill=int(40 + 150 * (1 - t) ** 0.7))
    card.alpha_composite(Image.merge("RGBA", (*Image.new("RGB", (W, H), (255, 255, 255)).split(), veil.filter(ImageFilter.GaussianBlur(28)))))
    logo = Image.open(os.path.join(C.KITS, "shared", "logo", "logo_2000x1480.png")).convert("RGBA")
    C.logo_on(card, logo, ((W - 420) // 2, 14, 420, 312))
    sticker = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sticker)
    box = ((W - 600) // 2, 342, (W + 600) // 2, 470)
    sd.rounded_rectangle((box[0], box[1] + 8, box[2], box[3] + 8), 30, fill=LEDGE + (255,))
    sd.rounded_rectangle(box, 30, fill=(255, 255, 255, 250), outline=LINE + (255,), width=3)
    card.alpha_composite(sticker)
    head = font(48)
    centred(card, 356, [("The classic board game,", INK)], head)
    centred(card, 410, [("now in ", INK), ("3D!", PINK_D)], head)
    pills(card, 508, [("Free to play", MINT, MINT_D, (255, 255, 255)), ("Easy to learn", PINK, PINK_D, (255, 255, 255)),
                      ("In your browser", GOLD, GOLD_D, INK)], font(26))
    return card.convert("RGB")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--site", default=os.path.join(ROOT, "website"))
    args = ap.parse_args()
    global SITE
    SITE = args.site
    out = os.path.join(args.site, "public", "images", "social")
    os.makedirs(out, exist_ok=True)
    for name, make in [("home", home_card), ("salpakan", game_card)]:
        path = os.path.join(out, f"{name}-{CARD_VERSION}.jpg")
        make().save(path, "JPEG", quality=88, optimize=True, progressive=True)
        print(f"  {os.path.relpath(path, ROOT)}  {os.path.getsize(path) // 1024} KB")


if __name__ == "__main__":
    main()
