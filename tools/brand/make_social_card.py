"""The share card: the picture Facebook, Messenger, X and WhatsApp show with a link to the game
(the website's og:image / twitter:image, 1200x630), and the same picture in the game's share dialog.

The logo and a tagline on the brand's purple, beside a real render of the board (both armies, the
default look) in a tilted frame. Make the render first (tests/SocialCardShots.tscn), then:

    python tools/brand/make_social_card.py <board render.png> <web repo>

It writes <web repo>/public/brand/social-card.jpg and assets/brand/social_card.jpg (the game's copy).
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


def main() -> None:
    render_path, web_repo = sys.argv[1], sys.argv[2]
    heading = os.path.join(ROOT, "assets", "fonts", "LilitaOne-Regular.ttf")
    card = background().convert("RGBA")
    sparkles(card)
    paste_with_shadow(card, framed_board(Image.open(render_path)), (548, 58), -4.0)
    logo = Image.open(os.path.join(web_repo, "public", "brand", "logo@2x.png")).convert("RGBA")
    logo_w = 470
    logo = logo.resize((logo_w, round(logo.height * logo_w / logo.width)), Image.LANCZOS)
    card.alpha_composite(logo, (40, 20))
    tagline = ImageFont.truetype(heading, 44)
    outlined_text(card, (52, 382), "The classic Filipino", tagline, CREAM)
    outlined_text(card, (52, 434), "strategy game, in 3D!", tagline, GOLD)
    small = ImageFont.truetype(heading, 26)
    x = pill(card, (52, 520), "Free", small, (39, 201, 143), INK)
    x = pill(card, (x + 12, 520), "Online & vs AI", small, CREAM, INK)
    out = card.convert("RGB")
    web_out = os.path.join(web_repo, "public", "brand", "social-card.jpg")
    out.save(web_out, quality=88, optimize=True, progressive=True)
    game_out = os.path.join(ROOT, "assets", "brand", "social_card.jpg")
    out.resize((600, 315), Image.LANCZOS).save(game_out, quality=88, optimize=True)
    print(web_out, os.path.getsize(web_out), "bytes")
    print(game_out, os.path.getsize(game_out), "bytes")


if __name__ == "__main__":
    main()
