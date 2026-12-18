"""google_ads.py [--renders DIR] [--out DIR]: the pictures and videos for a Google Ads App campaign.

App campaigns take images in three shapes (landscape 1.91:1 at 1200x628, square 1200x1200,
portrait 4:5 at 1200x1500) and YouTube videos in three (landscape, square, portrait). This draws
three images of each shape in the store art's look (tools/store/compose.py, from the renders in
build/store_renders) and frames the trailer (store_kits/shared/video) as a square and a portrait
video, then writes the ad texts and where everything goes.

Writes google_ads_upload/ (git-ignored). Needs Pillow and ffmpeg (on PATH or C:/ffmpeg/ffmpeg-2025/bin).
"""
import argparse
import importlib.util
import os
import shutil
import subprocess

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TRAILER = os.path.join(ROOT, "store_kits", "shared", "video", "trailer_1920x1080.mp4")
FFMPEG_DIRS = ["C:/ffmpeg/ffmpeg-2025/bin"]

spec = importlib.util.spec_from_file_location("compose", os.path.join(ROOT, "tools", "store", "compose.py"))
C = importlib.util.module_from_spec(spec)
spec.loader.exec_module(C)

HEADLINES = ["Hidden Ranks. Real Strategy.", "The Classic Board Game in 3D", "Bluff, Deduce, Take the Flag",
             "Play Online or vs the AI", "Challenge a Friend by Link"]
DESCRIPTIONS = ["Two armies, 21 pieces each, every rank hidden. Outsmart real players online.",
                "The classic strategy board game of hidden ranks, rebuilt in bright 3D.",
                "Ranked matches, rooms and friends. Learn the rules in 5 minutes in Boot Camp.",
                "Optional powerup cards, Battle Clips and taunts add twists to the classic.",
                "Over 1,500 arenas, boards and pieces. Nothing you buy changes who wins."]


def ffmpeg():
    found = shutil.which("ffmpeg")
    if found:
        return found
    for d in FFMPEG_DIRS:
        path = os.path.join(d, "ffmpeg.exe")
        if os.path.exists(path):
            return path
    raise SystemExit("ffmpeg not found")


def heading(img, cx, y, text, size, max_w, scale, fill=C.CREAM):
    f = C.sized(text, C.HEADING, size, max_w)
    C.draw_line(img, cx, y, text, f, fill, C.GOLD, max(2, round(5 * scale)), shadow=round(5 * scale))
    return y + f.getbbox("Hg")[3]


def subline(img, cx, y, text, size, max_w):
    f = C.sized(text, C.BODY, size, max_w, "SemiBold")
    C.draw_line(img, cx, y, text, f, C.SOFT_GOLD, C.CREAM, 0)
    return y + f.getbbox("Hg")[3]


def logo_art(key, logo, w, h, logo_box, shade, focus, tagline=None, tag_y=None, reach=0.55, strength=200):
    """Key art with the logo, and a tagline under it."""
    img = C.art_with_logo(key, logo, w, h, logo_box, shade, focus, reach, strength)
    if tagline and tag_y > h * 0.6:
        # A tagline at the bottom gets its own shade, so it reads over the busy board.
        img = img.transpose(Image.FLIP_TOP_BOTTOM)
        C.side_shade(img, "top", 0.3, 170)
        img = img.transpose(Image.FLIP_TOP_BOTTOM)
    if tagline:
        scale = min(w, h) / 1080
        x, _, bw, _ = logo_box
        heading(img, x + bw / 2, tag_y, tagline, round(64 * scale), bw + round(80 * scale), scale)
    return img.convert("RGB")


def shots(rdir, names, w, h, headline, sub, index, logo_row=None, gap_frac=0.03):
    """Brand background, the caption on top, one or more framed renders stacked under it, and the
    row logo at the bottom when there is room."""
    scale = min(w, h) / 1080
    img = C.background(w, h, C.ACCENTS[index % len(C.ACCENTS)]).convert("RGBA")
    C.dots(img, C.CREAM, round(64 * scale), round(9 * scale), 14)
    margin = round(w * 0.045)
    top = round(h * 0.035)
    y = heading(img, w / 2, top, headline, round(88 * scale), w - 2 * margin, scale)
    y = subline(img, w / 2, y + round(10 * scale), sub, round(40 * scale), w - 2 * margin) + round(26 * scale)
    bottom = h - round(h * 0.035)
    logo_h = 0
    if logo_row is not None:
        logo_h = round(h * 0.11)
        bottom -= logo_h + round(h * 0.02)
    renders = [C.shot(rdir, "desktop", n) for n in names]
    gap = round(h * gap_frac)
    avail_h = bottom - y - gap * (len(renders) - 1)
    each_h = avail_h / len(renders)
    r_scale = min((w - 2 * margin) / renders[0].width, each_h / renders[0].height)
    fw, fh = round(renders[0].width * r_scale), round(renders[0].height * r_scale)
    stack_h = fh * len(renders) + gap * (len(renders) - 1)
    ry = y + (bottom - y - stack_h) // 2
    x = (w - fw) // 2
    for r in renders:
        C.drop_shadow(img, C.framed(r, fw, fh, scale), (x, ry), scale)
        ry += fh + gap
    if logo_row is not None:
        C.logo_on(img, logo_row, (margin, h - round(h * 0.035) - logo_h, w - 2 * margin, logo_h))
    C.sparkles(img, index * 7 + 3, [(0, y, x, h), (x + fw, y, w, h), (0, 0, margin * 2, y), (w - margin * 2, 0, w, y)], scale)
    return img.convert("RGB")


def video_still(w, h, video_w, video_h, video_y, logo, tagline, sub, index, features=()):
    """The picture around the trailer: background, logo above, tagline below, and a cream frame with
    round corners. Its middle is see-through, so the video under it shows (RGBA, w x h)."""
    scale = min(w, h) / 1080
    img = C.background(w, h, C.ACCENTS[index % len(C.ACCENTS)]).convert("RGBA")
    C.dots(img, C.CREAM, round(64 * scale), round(9 * scale), 14)
    vx = (w - video_w) // 2
    pad = round(40 * scale)
    C.logo_on(img, logo, (pad, pad, w - 2 * pad, video_y - 2 * pad))
    below = video_y + video_h + pad
    y = heading(img, w / 2, below, tagline, round(80 * scale), w - 2 * pad, scale)
    y = subline(img, w / 2, y + round(14 * scale), sub, round(42 * scale), w - 2 * pad)
    # A few lines on what is in the game (portrait: phones keep their own buttons over the last fifth).
    y += round(56 * scale)
    d = ImageDraw.Draw(img)
    colors = [C.GOLD, C.MINT, C.PINK, C.SKY]
    for i, line in enumerate(features):
        f = C.sized(line, C.BODY, round(46 * scale), w - 4 * pad, "SemiBold")
        tw = f.getlength(line)
        r = round(9 * scale)
        x0 = (w - tw) / 2 + r * 2
        C.sparkle(d, x0 - r * 4, y + f.getbbox("Hg")[3] * 0.55, r, colors[i % len(colors)])
        d.text((x0, y), line, font=f, fill=C.CREAM)
        y += round(f.getbbox("Hg")[3] * 1.55)
    C.sparkles(img, index * 5 + 1, [(0, 0, vx + pad, video_y), (w - vx - pad * 2, 0, w, video_y), (0, below, pad * 2, h),
                                    (w - pad * 2, below, w, h)], scale)
    border, radius = round(8 * scale), round(28 * scale)
    fw, fh = video_w + 2 * border, video_h + 2 * border
    piece = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    pd = ImageDraw.Draw(piece)
    pd.rounded_rectangle((0, 0, fw - 1, fh - 1), radius + border, fill=C.CREAM + (255,))
    pd.rounded_rectangle((0, 0, fw - 1, fh - 1), radius + border, outline=C.INK + (255,), width=max(2, round(3 * scale)))
    C.drop_shadow(img, piece, (vx - border, video_y - border), scale)
    hole = Image.new("L", (w, h), 255)
    ImageDraw.Draw(hole).rounded_rectangle((vx, video_y, vx + video_w - 1, video_y + video_h - 1), radius, fill=0)
    img.putalpha(hole)
    return img


def make_video(out_path, w, h, video_w, video_y, logo, tagline, sub, index, tmp, features=()):
    video_h = round(video_w * 1080 / 1920 / 2) * 2
    still = video_still(w, h, video_w, video_h, video_y, logo, tagline, sub, index, features)
    still_path = os.path.join(tmp, f"still_{w}x{h}.png")
    still.save(still_path)
    vx = (w - video_w) // 2
    graph = (f"[1:v]scale={video_w}:{video_h}:flags=lanczos,setsar=1,pad={w}:{h}:{vx}:{video_y}:black[v];"
             f"[v][0:v]overlay=0:0:shortest=1,format=yuv420p[out]")
    cmd = [ffmpeg(), "-v", "error", "-y", "-loop", "1", "-framerate", "30", "-i", still_path, "-i", TRAILER,
           "-filter_complex", graph, "-map", "[out]", "-map", "1:a?",
           "-c:v", "libx264", "-preset", "slow", "-crf", "20", "-r", "30", "-c:a", "aac", "-b:a", "160k",
           "-movflags", "+faststart", "-shortest", out_path]
    subprocess.run(cmd, check=True)
    print(f"  {os.path.relpath(out_path, ROOT)}  {w}x{h}  {os.path.getsize(out_path) // (1024 * 1024)} MB")


def write_readme(out):
    lines = [
        "GOOGLE ADS: APP CAMPAIGN (Salpak Generals!, Android)",
        "",
        "Google Ads > + New campaign > App promotion > App > Android > Salpak Generals! > App installs.",
        "In the ad group's Assets, paste the texts and add the images and videos below.",
        "",
        "HEADLINES (up to 5, 30 characters each)",
        *[f"  {h}   ({len(h)})" for h in HEADLINES],
        "",
        "DESCRIPTIONS (up to 5, 90 characters each)",
        *[f"  {d}   ({len(d)})" for d in DESCRIPTIONS],
        "",
        "IMAGES (Assets > Images > Upload): all nine, from images/",
        "  landscape_1200x628/   1.91:1",
        "  square_1200x1200/     1:1",
        "  portrait_1200x1500/   4:5",
        "",
        "VIDEOS (Assets > Videos): Google Ads takes YouTube links, so upload these to the studio's",
        "YouTube channel first (Unlisted is fine; not made for kids), then paste each link:",
        "  videos/SalpakGenerals_ad_landscape_1920x1080.mp4 (the Play Store trailer; if it is on YouTube already, use that link)",
        "  videos/SalpakGenerals_ad_square_1080x1080.mp4",
        "  videos/SalpakGenerals_ad_portrait_1080x1920.mp4",
        "",
        "Rules kept: no other game's name, no prices, no \"best\" or \"#1\". Every picture is the game itself.",
    ]
    with open(os.path.join(out, "README.txt"), "w", encoding="utf-8", newline="\r\n") as f:
        f.write("\n".join(lines) + "\n")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--renders", default=os.path.join(ROOT, "build", "store_renders"))
    ap.add_argument("--out", default=os.path.join(ROOT, "google_ads_upload"))
    ap.add_argument("--no-video", action="store_true")
    args = ap.parse_args()
    r = C.load_renders(args.renders)
    rdir = args.renders
    out = args.out
    if os.path.isdir(out):
        shutil.rmtree(out)
    img_dir = os.path.join(out, "images")
    row = C.horizontal_logo(r)
    print("images/")

    # Landscape 1200x628.
    d = os.path.join(img_dir, "landscape_1200x628")
    C.save(logo_art(r["key_right"], r["logo"], 1200, 628, (40, 34, 500, 440), "left", (0.5, 0.5),
                    "Hidden ranks. *Real* strategy.", 500, reach=0.62, strength=190),
           os.path.join(d, "01_logo_1200x628.jpg"))
    C.save(shots(rdir, ["battle"], 1200, 628, "Bluff, deduce, *take the flag*", "The classic board game of hidden ranks, in 3D", 0),
           os.path.join(d, "02_battle_1200x628.jpg"))
    C.save(shots(rdir, ["powerups"], 1200, 628, "The classic, with *twists*", "Optional powerup cards: freeze, spy, fortify", 2),
           os.path.join(d, "03_powerups_1200x628.jpg"))

    # Square 1200x1200.
    d = os.path.join(img_dir, "square_1200x1200")
    C.save(logo_art(r["key_wide"], r["logo"], 1200, 1200, (200, 40, 800, 560), "top", (0.5, 0.62),
                    "Hidden ranks. *Real* strategy.", 1060, reach=0.55, strength=170),
           os.path.join(d, "01_logo_1200x1200.jpg"))
    C.save(shots(rdir, ["clash_19"], 1200, 1200, "Every clash is a *surprise*", "The arbiter decides. The ranks stay hidden.", 1, row),
           os.path.join(d, "02_clash_1200x1200.jpg"))
    C.save(shots(rdir, ["powerups"], 1200, 1200, "The classic, with *twists*", "Optional powerup cards, Battle Clips and taunts", 2, row),
           os.path.join(d, "03_powerups_1200x1200.jpg"))

    # Portrait 1200x1500.
    d = os.path.join(img_dir, "portrait_1200x1500")
    C.save(logo_art(r["key_tall"], r["logo"], 1200, 1500, (170, 50, 860, 600), "top", (0.5, 0.6),
                    "Hidden ranks. *Real* strategy.", 1330, reach=0.55, strength=170),
           os.path.join(d, "01_logo_1200x1500.jpg"))
    C.save(shots(rdir, ["battle", "clash_19"], 1200, 1500, "Bluff, deduce, *take the flag*", "Every rank hidden. Every clash a surprise.", 0, row),
           os.path.join(d, "02_battle_clash_1200x1500.jpg"))
    C.save(shots(rdir, ["dashboard", "invite"], 1200, 1500, "Play anyone, *anywhere*", "Ranked, Quick Match, Rooms, or a friend by link", 3, row),
           os.path.join(d, "03_online_1200x1500.jpg"))

    if not args.no_video:
        print("videos/")
        vdir = os.path.join(out, "videos")
        tmp = os.path.join(out, "_tmp")
        os.makedirs(vdir, exist_ok=True)
        os.makedirs(tmp, exist_ok=True)
        make_video(os.path.join(vdir, "SalpakGenerals_ad_square_1080x1080.mp4"), 1080, 1080, 1000, 300, r["logo"],
                   "Hidden ranks. *Real* strategy.", "The classic board game, in 3D", 0, tmp)
        make_video(os.path.join(vdir, "SalpakGenerals_ad_portrait_1080x1920.mp4"), 1080, 1920, 1000, 600, r["logo"],
                   "Hidden ranks. *Real* strategy.", "The classic board game, in 3D", 0, tmp,
                   ["Ranked, Quick Match and Rooms", "Play a friend with one link", "Powerup cards for a twist"])
        shutil.rmtree(tmp)
        shutil.copy2(TRAILER, os.path.join(vdir, "SalpakGenerals_ad_landscape_1920x1080.mp4"))

    write_readme(out)
    print(f"wrote {out}")


if __name__ == "__main__":
    main()
