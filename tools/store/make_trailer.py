"""Records the store trailer's gameplay and cuts it into the trailer and the App Store previews.

1. Records tests/TrailerScene.tscn (a scripted game: the board, a clash, a powerup, the looks, online
   play, a friend's invite and a win) at a fixed 30 fps, once per layout: desktop 1920x1080, iPhone
   1920x886, iPad 1600x1200. The scene saves every frame at full size (JPEG, quality 95); Movie
   Maker runs alongside for the game's sounds (its AVI keeps them in step with the frames; its own
   pictures stay at the project's 1152x648, whatever the window).
2. Cuts the takes into segments at the markers the scene prints, lays the captions over them (drawn
   here with the brand fonts), adds the title and end cards (trailer only) and the game's own CC0
   music (assets/audio/music/match_b.ogg, "Happy Adventure (Loop)" by TinyWorlds, CC0 1.0) under the
   game's sounds, and encodes H.264 High + AAC with ffmpeg.

    python tools/store/make_trailer.py --godot <godot exe> [--wrap "bash <render_lock.sh>"] [--skip-record]

Writes store_kits/shared/video/trailer_1920x1080.mp4 (Steam, YouTube for Google Play, the website)
and store_kits/app_store/previews/*.mp4 (App Store app previews, 15-30 s). Takes go to
build/store_renders/video/ (git-ignored, about 1 GB per take).
"""

import argparse
import os
import shlex
import shutil
import subprocess
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose as C  # noqa: E402

ROOT = C.ROOT
FPS = 30
MUSIC = os.path.join(ROOT, "assets", "audio", "music", "match_b.ogg")
RENDERS = os.path.join(ROOT, "build", "store_renders")  # tools/store/build.py's renders (the logo).
FFMPEG = shutil.which("ffmpeg") or r"C:\ffmpeg\ffmpeg-2025\bin\ffmpeg.exe"

TAKES = {
    # name: (window, extra scene args)
    "desktop": ("1920x1080", []),
    "iphone": ("1920x886", ["--set=phone", "--css=932x430"]),
    "ipad": ("1600x1200", ["--set=tablet", "--css=1376x1032"]),
}

# Segments: (from marker, to marker, at most this many seconds, caption or None). A caption is
# (seconds after the segment starts, seconds shown, text); *stars* are drawn in gold.
TRAILER = [
    ("flyover", "match", 5.8, (0.5, 2.6, "The Filipino classic, *in 3D*")),
    ("match", "match_end", 19.5, (0.2, 1.9, "Hidden ranks. *Real* strategy.")),
    ("looks", "online", 5.0, (0.2, 2.0, "Make the board *yours*")),
    ("online", "invite", 3.8, (0.2, 1.8, "Play online *at your level*")),
    ("invite", "victory", 3.0, (0.2, 1.8, "Play a friend with *one link*")),
    ("victory", "end", 7.4, (0.3, 1.8, "From Private to *General*")),
]
# The powerup caption sits inside the match segment.
TRAILER_EXTRA = [("powerup", 0.1, 1.7, "Play *powerup* cards")]
# App Store previews: 15-30 s, only the game (no title or end cards), no prices.
PREVIEW = [
    ("match", "match_end", 12.5, (0.2, 1.9, "Hidden ranks. *Real* strategy.")),
    ("looks", "online", 4.6, (0.2, 1.8, "Make the board *yours*")),
    ("online", "invite", 3.6, (0.2, 1.7, "Play online *at your level*")),
    ("victory", "end", 6.6, (0.3, 1.7, "From Private to *General*")),
]


def run(cmd, log=None):
    print("$", " ".join(shlex.quote(c) for c in cmd[:6]), "..." if len(cmd) > 6 else "")
    out = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace")
    if log:
        with open(log, "w", encoding="utf-8") as f:
            f.write(out.stdout)
    if out.returncode != 0:
        print(out.stdout[-4000:])
        raise SystemExit(f"failed ({out.returncode})")
    return out.stdout


def record(godot, wrap, work, name):
    window, extra = TAKES[name]
    take = os.path.join(work, name)
    shutil.rmtree(take, ignore_errors=True)
    os.makedirs(take)
    cmd = shlex.split(wrap) if wrap else []
    cmd += [godot, "--path", ROOT, "--rendering-driver", "opengl3", "--fixed-fps", str(FPS), "--write-movie",
            os.path.join(take, "take.avi").replace("\\", "/"), "res://tests/TrailerScene.tscn", "--",
            "--api-url=http://127.0.0.1:9", f"--window={window}",
            "--frames=" + os.path.join(take, "frames").replace("\\", "/")] + extra
    run(cmd, os.path.join(take, "godot.log"))


def marks(take):
    out = {}
    with open(os.path.join(take, "godot.log"), encoding="utf-8") as f:
        for line in f:
            if line.startswith("MARK "):
                _, name, frame = line.split()
                out[name] = int(frame)
    return out


# --- Cards and captions ---------------------------------------------------------------------------

def caption_png(path, w, h, text):
    """A band across the middle with the caption: ink at 75 %, gold rules, the headline."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    s = h / 1080
    band_h = round(150 * s)
    top = (h - band_h) // 2
    d = ImageDraw.Draw(img)
    d.rectangle((0, top, w, top + band_h), fill=C.INK + (190,))
    d.rectangle((0, top, w, top + round(5 * s)), fill=C.GOLD + (255,))
    d.rectangle((0, top + band_h - round(5 * s), w, top + band_h), fill=C.GOLD + (255,))
    f = C.sized(text, C.HEADING, round(86 * s), w - round(120 * s))
    th = f.getbbox("Hg")[3]
    C.draw_line(img, w / 2, top + (band_h - th) / 2 - round(4 * s), text, f, C.CREAM, C.GOLD, max(2, round(5 * s)))
    img.save(path)


def title_card(path, w, h, end=False):
    img = C.background(w, h, C.ACCENTS[0], (0.5, 0.42)).convert("RGBA")
    C.dots(img, C.CREAM, round(64 * h / 1080), round(9 * h / 1080), 14)
    logo = Image.open(os.path.join(RENDERS, "svg", "logo.png")).convert("RGBA")
    s = h / 1080
    if not end:
        C.logo_on(img, logo, (w * 0.2, h * 0.12, w * 0.6, h * 0.62))
        f = C.font(C.HEADING, round(58 * s))
        C.draw_line(img, w / 2, h * 0.79, "The classic Filipino strategy game", f, C.CREAM, C.GOLD, round(5 * s))
    else:
        C.logo_on(img, logo, (w * 0.25, h * 0.08, w * 0.5, h * 0.5))
        pill = C.font(C.HEADING, round(64 * s))
        d = ImageDraw.Draw(img)
        text = "Free to play"
        tw = d.textlength(text, font=pill)
        x0, y0 = (w - tw) / 2 - 40 * s, h * 0.64
        d.rounded_rectangle((x0, y0, x0 + tw + 80 * s, y0 + 96 * s), 48 * s, fill=C.MINT, outline=C.INK, width=round(6 * s))
        d.text((x0 + 40 * s, y0 + 12 * s), text, font=pill, fill=C.INK)
        f = C.font(C.BODY, round(42 * s), "SemiBold")
        C.draw_line(img, w / 2, h * 0.79, "Play online, against the AI, or with a friend by link", f, C.SOFT_GOLD, C.CREAM, 0)
        C.draw_line(img, w / 2, h * 0.85, "One account on every device", f, C.SOFT_GOLD, C.CREAM, 0)
    C.sparkles(img, 5, [(0, 0, w * 0.2, h), (w * 0.8, 0, w, h)], s * 1.6)
    img.convert("RGB").save(path)


# --- Assembly ---------------------------------------------------------------------------------------

def assemble(work, name, size, segments, extra_captions, out_path, bitrate, cards=False):
    """The take's segments back to back (hard cuts) with their captions, the music under the game's
    sounds, and for the trailer a title card before and an end card after (cross-faded)."""
    take = os.path.join(work, name)
    m = marks(take)
    w, h = size
    tmp = os.path.join(work, "cards")
    os.makedirs(tmp, exist_ok=True)
    base = m["flyover"]
    inputs = ["-framerate", str(FPS), "-start_number", str(base), "-i", os.path.join(take, "frames", "f%08d.jpg"),
              "-ss", f"{base / FPS:.3f}", "-i", os.path.join(take, "take.avi")]
    filters, vparts, aparts, captions = [], [], [], []
    t = 0.0
    for i, (a, b, longest, caption) in enumerate(segments):
        if a not in m or b not in m:
            continue
        s0 = (m[a] - base) / FPS
        s1 = min((m[b] - base) / FPS, s0 + longest)
        filters.append(f"[0:v]trim={s0:.3f}:{s1:.3f},setpts=PTS-STARTPTS,scale={w}:{h},format=yuv420p[v{i}]")
        filters.append(f"[1:a]atrim={s0:.3f}:{s1:.3f},asetpts=PTS-STARTPTS,aresample=48000[a{i}]")
        vparts.append(f"[v{i}]")
        aparts.append(f"[a{i}]")
        if caption:
            captions.append((t + caption[0], caption[1], caption[2]))
        for mark, after, shown, text in extra_captions:
            if mark in m and s0 <= (m[mark] - base) / FPS < s1:
                captions.append((t + (m[mark] - base) / FPS - s0 + after, shown, text))
        t += s1 - s0
    body = t
    filters.append("".join(vparts) + f"concat=n={len(vparts)}:v=1:a=0[body]")
    filters.append("".join(aparts) + f"concat=n={len(aparts)}:v=0:a=1[sfx0]")
    last, n_in = "body", 2
    for i, (t0, shown, text) in enumerate(captions):
        png = os.path.join(tmp, f"cap_{name}_{i}.png")
        caption_png(png, w, h, text)
        inputs += ["-loop", "1", "-framerate", str(FPS), "-t", f"{t0 + shown:.3f}", "-i", png]
        filters.append(f"[{n_in}:v]format=rgba,fade=in:st={t0:.3f}:d=0.25:alpha=1,"
                       f"fade=out:st={t0 + shown - 0.25:.3f}:d=0.25:alpha=1[c{i}]")
        filters.append(f"[{last}][c{i}]overlay=0:0:enable='between(t,{t0:.3f},{t0 + shown:.3f})'[p{i}]")
        last, n_in = f"p{i}", n_in + 1
    if cards:
        intro, outro, fade = 3.0, 4.5, 0.5
        title_card(os.path.join(tmp, "intro.png"), w, h)
        title_card(os.path.join(tmp, "outro.png"), w, h, end=True)
        inputs += ["-loop", "1", "-framerate", str(FPS), "-t", str(intro), "-i", os.path.join(tmp, "intro.png"),
                   "-loop", "1", "-framerate", str(FPS), "-t", str(outro), "-i", os.path.join(tmp, "outro.png")]
        filters.append(f"[{n_in}:v]format=yuv420p,fps={FPS},settb=1/{FPS},fade=t=in:d=0.4[intro]")
        filters.append(f"[{n_in + 1}:v]format=yuv420p,fps={FPS},settb=1/{FPS}[outro]")
        filters.append(f"[{last}]fps={FPS},settb=1/{FPS}[bodyx]")
        filters.append(f"[intro][bodyx]xfade=transition=fade:duration={fade}:offset={intro - fade}[ib]")
        filters.append(f"[ib][outro]xfade=transition=fade:duration={fade}:offset={intro + body - 2 * fade:.3f}[v]")
        n_in += 2
        total = intro + body + outro - 2 * fade
        delay = int((intro - fade) * 1000)
        filters.append(f"[sfx0]adelay={delay}|{delay}[sfx]")
    else:
        total = body
        filters.append(f"[{last}]fade=t=out:st={total - 0.6:.3f}:d=0.6[v]")
        filters.append("[sfx0]anull[sfx]")
    inputs += ["-stream_loop", "-1", "-i", MUSIC]
    filters.append(f"[{n_in}:a]aresample=48000,atrim=0:{total:.3f},volume=0.55,afade=t=in:d=0.8,"
                   f"afade=t=out:st={total - 2.0:.3f}:d=2.0[mus]")
    filters.append("[mus][sfx]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95[a]")
    cmd = [FFMPEG, "-y", "-hide_banner", "-loglevel", "error"] + inputs + [
        "-filter_complex", ";".join(filters), "-map", "[v]", "-map", "[a]", "-t", f"{total:.3f}",
        "-c:v", "libx264", "-profile:v", "high", "-level:v", "4.0", "-pix_fmt", "yuv420p", "-preset", "slow",
        "-b:v", bitrate, "-maxrate", bitrate, "-bufsize", "12M", "-r", str(FPS), "-g", str(FPS),
        "-c:a", "aac", "-b:a", "256k", "-ar", "48000", "-ac", "2", "-movflags", "+faststart", out_path]
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    run(cmd)
    print(f"  {os.path.relpath(out_path, ROOT)}  {total:.1f} s  {os.path.getsize(out_path) / 1e6:.1f} MB")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--wrap", default="", help="a command to run Godot through, e.g. a render lock script")
    ap.add_argument("--work", default=os.path.join(ROOT, "build", "store_renders", "video"))
    ap.add_argument("--skip-record", action="store_true")
    ap.add_argument("--only", default="", help="comma list of: desktop, iphone, ipad")
    args = ap.parse_args()
    names = [n for n in TAKES if not args.only or n in args.only.split(",")]
    if not args.skip_record:
        for name in names:
            record(args.godot, args.wrap, args.work, name)
    if "desktop" in names:
        assemble(args.work, "desktop", (1920, 1080), TRAILER, TRAILER_EXTRA,
                 os.path.join(C.KITS, "shared", "video", "trailer_1920x1080.mp4"), "5500k", cards=True)
    if "iphone" in names:
        assemble(args.work, "iphone", (1920, 886), PREVIEW, TRAILER_EXTRA,
                 os.path.join(C.KITS, "app_store", "previews", "iphone_preview_1920x886.mp4"), "6000k")
    if "ipad" in names:
        assemble(args.work, "ipad", (1600, 1200), PREVIEW, TRAILER_EXTRA,
                 os.path.join(C.KITS, "app_store", "previews", "ipad_preview_1600x1200.mp4"), "6000k")


if __name__ == "__main__":
    main()
