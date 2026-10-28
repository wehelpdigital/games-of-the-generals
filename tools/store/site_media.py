"""Makes the studio website's pictures and videos of the game (website/public/, its own git repo).

Sources (all renders of the game drawing itself, git-ignored under build/store_renders/):
  desktop/*.png         StoreShots' screens at 1920x1080 (tools/store/build.py --steps renders)
  site/arenas/*.png     SiteMediaShots --set=arenas: the board alone in each arena, 2560x1440
  site/tour/            SiteMediaShots --set=tour: frames of the camera turning over a few arenas
  video/desktop/frames  TrailerScene's take (tools/store/make_trailer.py), cut into short clips
  store_kits/shared/video/trailer_1920x1080.mp4   the trailer itself

    python tools/store/site_media.py [--site website] [--only images,arenas,tour,clips,trailer]

Writes images/games/salpakan/ (each screenshot at 1920 wide and a -960 one for small screens, the
arena strip) and videos/salpakan/ (H.264 + AAC MP4s with a WebP poster each; the loops have no sound).
"""

import argparse
import os
import shutil
import subprocess
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose as C  # noqa: E402

ROOT = C.ROOT
RENDERS = os.path.join(ROOT, "build", "store_renders")
TAKE = os.path.join(RENDERS, "video", "desktop", "frames", "f%08d.jpg")
TRAILER = os.path.join(C.KITS, "shared", "video", "trailer_1920x1080.mp4")
FFMPEG = shutil.which("ffmpeg") or r"C:\ffmpeg\ffmpeg-2025\bin\ffmpeg.exe"
FPS = 30

# The screenshot carousel: website file -> render. The file names are the ones DS AXIS lists.
SCREENSHOTS = {
    "01-match": "desktop/battle.png",
    "02-clash": "desktop/clash_19.png",
    "03-powerups": "desktop/powerups_card.png",
    "04-cultures": "site/arenas/arena_world_morocco.png",
    "05-my-board": "desktop/my_board.png",
    "06-boot-camp": "desktop/bootcamp.png",
    "07-home": "desktop/dashboard.png",
}
# The arena strip (config/site.php names them).
ARENAS = ["world_japan", "world_morocco", "world_kenya", "world_italy", "world_brazil", "world_india",
          "world_mexico", "world_korea", "world_thailand", "world_france", "world_netherlands", "world_peru",
          "world_canada", "world_polynesia", "philippine_myths", "cyber_neon", "lava_fire", "space_opera"]
# Short loops from the trailer's take: name -> (first frame, last frame).
CLIPS = {
    "clash": (393, 586),
    "powerup": (690, 835),
    "battle-clip": (840, 960),
    "looks": (1009, 1223),
    "invite": (1370, 1571),
    "victory": (1560, 1812),
}
TOUR_FADE = 15  # Frames the tour's arenas cross-fade over (and the end into the start).


def run(cmd):
    out = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace")
    if out.returncode != 0:
        print(out.stdout[-3000:])
        raise SystemExit(f"failed ({out.returncode}): {' '.join(cmd[:4])} ...")


def webp(img, path, width, quality=86):
    """The picture at `width` (Lanczos from the larger render, so edges and text stay crisp)."""
    img = img.convert("RGB")
    if img.width != width:
        img = img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)
    img.save(path, "WEBP", quality=quality, method=6)
    return os.path.getsize(path)


def report(path, extra=""):
    print(f"  {os.path.relpath(path, ROOT)}  {os.path.getsize(path) / 1024:.0f} KB {extra}")


# H.264 High in limited range (the renders are full-range JPEGs), fast start, a key frame a second.
# The game's flat colours and outlines keep well at a high CRF with the animation tuning.
def x264(crf, tune="animation"):
    return ["-c:v", "libx264", "-profile:v", "high", "-preset", "slow", "-tune", tune, "-crf", str(crf),
            "-pix_fmt", "yuv420p", "-color_range", "tv", "-g", str(FPS), "-movflags", "+faststart"]


def scale(w, h):
    return f"scale={w}:{h}:flags=lanczos:out_range=tv,format=yuv420p"


def images(site):
    out = os.path.join(site, "public", "images", "games", "salpakan")
    for name, src in SCREENSHOTS.items():
        img = Image.open(os.path.join(RENDERS, src))
        webp(img, os.path.join(out, f"{name}.webp"), 1920, 88)
        webp(img, os.path.join(out, f"{name}-960.webp"), 960, 84)
        report(os.path.join(out, f"{name}.webp"))
    # The phones picture is drawn by hand (no render): only its small copy is made here.
    phone = Image.open(os.path.join(out, "08-phone.webp"))
    webp(phone, os.path.join(out, "08-phone-960.webp"), 960, 84)
    report(os.path.join(out, "08-phone-960.webp"))


def arenas(site):
    out = os.path.join(site, "public", "images", "games", "salpakan", "arenas")
    os.makedirs(out, exist_ok=True)
    for slug in ARENAS:
        img = Image.open(os.path.join(RENDERS, "site", "arenas", f"arena_{slug}.png"))
        webp(img, os.path.join(out, f"{slug.replace('_', '-')}.webp"), 960, 84)
    print(f"  {len(ARENAS)} arenas in {os.path.relpath(out, ROOT)}")


def tour(site, out):
    """The hero's loop: each arena of the tour in turn, cross-faded, and the last back into the
    first so it loops without a seam. Starts TOUR_FADE frames into the first arena, where it ends."""
    src = os.path.join(RENDERS, "site", "tour")
    segs = []
    with open(os.path.join(src, "marks.txt"), encoding="utf-8") as f:
        for line in f:
            if line.strip():
                _, first, count = line.split()
                segs.append((int(first), int(first) + int(count)))
    fade = TOUR_FADE / FPS
    parts, lengths = [], []
    a, b = segs[0]
    parts.append(f"[0:v]trim=start_frame={a + TOUR_FADE}:end_frame={b},setpts=PTS-STARTPTS[s0]")
    lengths.append((b - a - TOUR_FADE) / FPS)
    for i, (a, b) in enumerate(segs[1:], start=1):
        parts.append(f"[0:v]trim=start_frame={a}:end_frame={b},setpts=PTS-STARTPTS[s{i}]")
        lengths.append((b - a) / FPS)
    a, _ = segs[0]
    parts.append(f"[0:v]trim=start_frame={a}:end_frame={a + TOUR_FADE},setpts=PTS-STARTPTS[s{len(segs)}]")
    lengths.append(fade)
    last, total = "s0", lengths[0]
    for i in range(1, len(lengths)):
        parts.append(f"[{last}][s{i}]xfade=transition=fade:duration={fade:.4f}:offset={total - fade:.4f}[x{i}]")
        last, total = f"x{i}", total + lengths[i] - fade
    for w, h, crf, name in [(1280, 720, 33, "tour.mp4"), (854, 480, 32, "tour-480.mp4")]:
        path = os.path.join(out, name)
        run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-framerate", str(FPS), "-i",
             os.path.join(src, "f%06d.jpg"), "-filter_complex", ";".join(parts) + f";[{last}]{scale(w, h)}[v]",
             "-map", "[v]", "-an", "-r", str(FPS)] + x264(crf) + [path])
        report(path, f"{total:.1f} s")
    poster = Image.open(os.path.join(src, f"f{segs[0][0] + TOUR_FADE:06d}.jpg"))
    webp(poster, os.path.join(out, "tour.webp"), 1280, 84)
    # The same frame stands in for the game's cover where a still is needed (the play check's card).
    webp(poster, os.path.join(site, "public", "images", "games", "salpakan", "hero.webp"), 1280, 86)


def clips(out):
    for name, (first, last) in CLIPS.items():
        path = os.path.join(out, f"{name}.mp4")
        run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-framerate", str(FPS), "-start_number", str(first),
             "-i", TAKE, "-frames:v", str(last - first), "-vf", scale(1280, 720), "-an"] + x264(28) + [path])
        report(path, f"{(last - first) / FPS:.1f} s")
        webp(Image.open(TAKE % first), os.path.join(out, f"{name}.webp"), 1280, 82)


def trailer(out):
    for h, crf, name in [(1080, 28, "trailer-1080.mp4"), (720, 27, "trailer-720.mp4")]:
        path = os.path.join(out, name)
        run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-i", TRAILER, "-vf",
             f"scale=-2:{h}:flags=lanczos:in_range=pc:out_range=tv,format=yuv420p"] + x264(crf)
            + ["-c:a", "aac", "-b:a", "160k", "-ac", "2", path])
        report(path)
    trailer_poster(out)


def trailer_poster(out):
    """The trailer's poster: the first clash (the Spy wins), its open middle left for the play button."""
    frame = os.path.join(out, "trailer-poster.png")
    run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-ss", "12", "-i", TRAILER, "-frames:v", "1", frame])
    webp(Image.open(frame), os.path.join(out, "trailer.webp"), 1920, 84)
    os.remove(frame)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--site", default=os.path.join(ROOT, "website"))
    ap.add_argument("--only", default="")
    args = ap.parse_args()
    steps = args.only.split(",") if args.only else ["images", "arenas", "tour", "clips", "trailer"]
    videos = os.path.join(args.site, "public", "videos", "salpakan")
    os.makedirs(videos, exist_ok=True)
    if "images" in steps:
        images(args.site)
    if "arenas" in steps:
        arenas(args.site)
    if "tour" in steps:
        tour(args.site, videos)
    if "clips" in steps:
        clips(videos)
    if "trailer" in steps:
        trailer(videos)


if __name__ == "__main__":
    main()
