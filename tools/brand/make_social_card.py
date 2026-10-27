"""The share card: the picture Facebook, Messenger, X and WhatsApp show with a link to the game
(the website's og:image / twitter:image, 1200x630), and the same picture in the game's share dialog.

Everything that matters sits in the middle square: phones in portrait (Facebook and Messenger's
apps) and WhatsApp's thumbnail crop link pictures to a square from the centre, so the logo, the
tagline and the pills stay whole there, and the board fills the sides. The board is the store kit's
key art (store_kits/shared/key_art, a real render: tools/store/build.py), under a purple veil so the
words read:

    python tools/brand/make_social_card.py <key art.jpg> <web repo>

It writes <web repo>/public/brand/social-card-2.jpg (a new name for each new picture: Facebook keeps
the one it saved under a name), assets/brand/social_card.jpg (the game's copy)
and store_kits/web/link_preview/og_image_1200x630.jpg.
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
W, H = 1200, 630
CREAM = (255, 248, 236)
INK = (29, 23, 54)
GOLD = (255, 207, 63)


def background() -> Image.Image:
    """The loader's purple: a radial glow from the upper middle into deep ink."""
    bg = Image.new("RGB", (W, H), INK)
    glow = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(glow)
    for i in range(60, 0, -1):  # Concentric ellipses, brighter inside.
        t = i / 60
        d.ellipse((W * 0.35 - 900 * t, H * 0.25 - 620 * t, W * 0.35 + 900 * t, H * 0.25 + 620 * t), fill=int(255 * (1 - t) ** 0.9))
    glow = glow.filter(ImageFilter.GaussianBlur(40))
    purple = Image.new("RGB", (W, H), (74, 47, 148))
    return Image.composite(purple, bg, glow)


def sparkles(img: Image.Image) -> None:
    d = ImageDraw.Draw(img)
    for x, y, r, color in [(70, 560, 9, GOLD), (500, 40, 7, (39, 201, 143)), (1150, 600, 8, (255, 79, 139)), (40, 300, 6, CREAM), (560, 590, 6, GOLD)]:
        d.polygon([(x, y - r * 2), (x + r * 0.5, y - r * 0.5), (x + r * 2, y), (x + r * 0.5, y + r * 0.5), (x, y + r * 2), (x - r * 0.5, y + r * 0.5), (x - r * 2, y), (x - r * 0.5, y - r * 0.5)], fill=color)


def framed_board(render: Image.Image) -> Image.Image:
    """The render in a cream frame with round corners, ready to tilt and drop on the card."""
    shot = render.convert("RGB")
    target = (596, 464)
    scale = max(target[0] / shot.width, target[1] / shot.height)
    shot = shot.resize((round(shot.width * scale), round(shot.height * scale)), Image.LANCZOS)
    left = (shot.width - target[0]) // 2
    top = (shot.height - target[1]) // 2
    shot = shot.crop((left, top, left + target[0], top + target[1]))
    border = 10
    frame = Image.new("RGBA", (target[0] + border * 2, target[1] + border * 2), (0, 0, 0, 0))
    mask = Image.new("L", frame.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, frame.width - 1, frame.height - 1), 34, fill=255)
    frame.paste(Image.new("RGBA", frame.size, CREAM + (255,)), (0, 0), mask)
    inner = Image.new("L", target, 0)
    ImageDraw.Draw(inner).rounded_rectangle((0, 0, target[0] - 1, target[1] - 1), 26, fill=255)
    frame.paste(shot, (border, border), inner)
    outline = ImageDraw.Draw(frame)
    outline.rounded_rectangle((0, 0, frame.width - 1, frame.height - 1), 34, outline=INK, width=4)
    return frame


def paste_with_shadow(card: Image.Image, piece: Image.Image, at: tuple, angle: float) -> None:
    turned = piece.rotate(angle, resample=Image.BICUBIC, expand=True)
    shadow = Image.new("RGBA", turned.size, (0, 0, 0, 0))
    shadow.paste((10, 6, 30, 150), (0, 0), turned.split()[3])
    shadow = shadow.filter(ImageFilter.GaussianBlur(16))
    card.alpha_composite(shadow, (at[0] + 10, at[1] + 18))
    card.alpha_composite(turned, at)


def outlined_text(card: Image.Image, xy: tuple, text: str, font: ImageFont.FreeTypeFont, fill, outline=INK, width=6) -> None:
    ImageDraw.Draw(card).text(xy, text, font=font, fill=fill, stroke_width=width, stroke_fill=outline)


def pill(card: Image.Image, xy: tuple, text: str, font: ImageFont.FreeTypeFont, fill, fg) -> int:
    d = ImageDraw.Draw(card)
    w = d.textlength(text, font=font)
    h = font.size + 22
    x, y = xy
    d.rounded_rectangle((x, y, x + w + 40, y + h), h // 2, fill=fill, outline=INK, width=4)
    d.text((x + 20, y + 9), text, font=font, fill=fg)
    return int(x + w + 40)


CARD_FILE = "social-card-2.jpg"  ## web/shell.src.html names it in og:image and twitter:image.
SAFE = 600  ## The middle square's width (630 tall) less a margin: what every crop keeps.


def art_background(art_path: str) -> Image.Image:
    """The key art covering the card, the board low in the frame, under a purple veil that is
    deepest in the middle (behind the words) and lets the board show at the sides."""
    art = Image.open(art_path).convert("RGB")
    scale = max(W / art.width, H / art.height) * 1.08
    art = art.resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS)
    left = (art.width - W) // 2
    top = art.height - H - round(art.height * 0.02)  # Keep the board (low in the art) in view.
    card = art.crop((left, top, left + W, top + H)).convert("RGBA")
    veil = Image.new("RGBA", (W, H), (46, 24, 104, 0))
    alpha = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(alpha)
    for i in range(70, 0, -1):  # Concentric ellipses, denser in the middle.
        t = i / 70
        d.ellipse((W / 2 - 560 * t, H * 0.46 - 420 * t, W / 2 + 560 * t, H * 0.46 + 420 * t), fill=int(60 + 175 * (1 - t) ** 0.6))
    alpha = alpha.filter(ImageFilter.GaussianBlur(30))
    veil.putalpha(alpha)
    card.alpha_composite(veil)
    return card


def centred_pills(card: Image.Image, y: int, items: list, font: ImageFont.FreeTypeFont) -> None:
    d = ImageDraw.Draw(card)
    widths = [d.textlength(text, font=font) + 40 for text, _fill in items]
    gap = 14
    x = (W - (sum(widths) + gap * (len(items) - 1))) / 2
    for (text, fill), w in zip(items, widths):
        pill(card, (round(x), y), text, font, fill, INK)
        x += w + gap


def centred_line(card: Image.Image, y: int, text: str, font: ImageFont.FreeTypeFont, fill) -> None:
    w = ImageDraw.Draw(card).textlength(text, font=font)
    assert w <= SAFE, f"{text!r} is {w:.0f} px wide: keep it inside the middle square"
    outlined_text(card, ((W - w) / 2, y), text, font, fill)


def compose(art_path: str) -> Image.Image:
    """The card, 1200x630 (RGB). The store kit's web link preview is this too (tools/store/compose.py)."""
    heading = os.path.join(ROOT, "assets", "fonts", "LilitaOne-Regular.ttf")
    card = art_background(art_path)
    sparkles(card)
    logo = Image.open(os.path.join(ROOT, "store_kits", "shared", "logo", "logo_2000x1480.png")).convert("RGBA")
    logo_w = 440
    logo = logo.resize((logo_w, round(logo.height * logo_w / logo.width)), Image.LANCZOS)
    card.alpha_composite(logo, ((W - logo_w) // 2, 18))
    tagline = ImageFont.truetype(heading, 42)
    y = 18 + logo.height + 4
    centred_line(card, y, "The classic Filipino", tagline, CREAM)
    centred_line(card, y + 48, "strategy game, in 3D!", tagline, GOLD)
    centred_pills(card, y + 112, [("Free", (39, 201, 143)), ("Online & vs AI", CREAM)], ImageFont.truetype(heading, 26))
    return card.convert("RGB")


def main() -> None:
    art_path, web_repo = sys.argv[1], sys.argv[2]
    out = compose(art_path)
    web_out = os.path.join(web_repo, "public", "brand", CARD_FILE)
    out.save(web_out, quality=88, optimize=True, progressive=True)
    game_out = os.path.join(ROOT, "assets", "brand", "social_card.jpg")
    out.resize((600, 315), Image.LANCZOS).save(game_out, quality=88, optimize=True)
    kit_out = os.path.join(ROOT, "store_kits", "web", "link_preview", "og_image_1200x630.jpg")
    out.save(kit_out, quality=88, optimize=True, progressive=True)
    for path in (web_out, game_out, kit_out):
        print(path, os.path.getsize(path), "bytes")


if __name__ == "__main__":
    main()
