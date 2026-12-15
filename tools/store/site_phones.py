"""Draws the studio website's phones picture (images/games/salpakan/08-phone.webp, 1600x1000, and its
-960 copy): three phones held upright showing the home (with the logo), a Boot Camp drill and My
Board, on the brand's pink-to-purple.

Render the three screens first (one Godot, silent; a taller window than the monitor gets clamped):

    godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution 624x1350 res://tests/StoreShots.tscn \
        -- --api-url=http://127.0.0.1:9 --out=<dir> --set=phone --css=390x844 --only=dashboard,bootcamp,my_board

then:

    python tools/store/site_phones.py <dir>/dashboard.png <dir>/bootcamp.png <dir>/my_board.png <website>/public/images/games/salpakan/08-phone.webp
"""

import sys
from PIL import Image, ImageDraw, ImageFilter

W, H = 1600, 1000
TOP, BOTTOM = (253, 104, 150), (122, 74, 214)


def background():
    bg = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(bg)
    for y in range(H):
        t = y / (H - 1)
        d.line((0, y, W, y), fill=tuple(round(a + (b - a) * t) for a, b in zip(TOP, BOTTOM)))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    g = ImageDraw.Draw(glow)
    for (cx, cy, r, a) in [(220, 160, 300, 34), (1400, 120, 260, 30), (820, 980, 420, 26), (1500, 860, 240, 22), (90, 900, 200, 20)]:
        g.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 255, 255, a))
    bg = bg.convert("RGBA")
    bg.alpha_composite(glow.filter(ImageFilter.GaussianBlur(6)))
    return bg


def phone(canvas, shot, x, y, sw):
    """A phone at (x, y): the screen `sw` wide (the shot's shape), a dark body, a soft shadow."""
    img = Image.open(shot).convert("RGB")
    sh = round(sw * img.height / img.width)
    img = img.resize((sw, sh), Image.LANCZOS)
    pad, r = 16, 42
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((x - pad + 4, y - pad + 22, x + sw + pad + 4, y + sh + pad + 22), r + pad, fill=(40, 16, 90, 110))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)))
    body = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)
    d.rounded_rectangle((x - pad, y - pad, x + sw + pad, y + sh + pad), r + pad, fill=(29, 22, 54, 255))
    d.rounded_rectangle((x - pad + 4, y - pad + 4, x + sw + pad - 4, y + sh + pad - 4), r + pad - 4, outline=(78, 64, 140, 255), width=3)
    canvas.alpha_composite(body)
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw - 1, sh - 1), r, fill=255)
    canvas.paste(img, (x, y), mask)


def main():
    home, boot, board, out = sys.argv[1:5]
    canvas = background()
    sw = 372
    phone(canvas, home, 156, 132, sw)
    phone(canvas, boot, 614, 74, sw)
    phone(canvas, board, 1072, 132, sw)
    canvas.convert("RGB").save(out, "WEBP", quality=88, method=6)
    small = canvas.convert("RGB").resize((960, 600), Image.LANCZOS)
    small.save(out.replace(".webp", "-960.webp"), "WEBP", quality=84, method=6)
    print(out)


if __name__ == "__main__":
    main()
