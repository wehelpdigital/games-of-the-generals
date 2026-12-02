"""The studio website's long trailer (about two minutes): more of the game than the 51-second store
trailer, cut from renders that already exist (build/store_renders, git-ignored):

  video/desktop    TrailerScene's take (frames + take.avi for the game's sounds), as in make_trailer.py
  video/iphone     the same scripted game in the phone layout, shown inside a phone
  site/tour        SiteMediaShots' arena tour (the camera turning over an arena)
  site/arenas      SiteMediaShots' arena stills, with a slow push-in and the arena's name
  desktop/*.png    StoreShots' screens (leaderboards, Boot Camp, the controller layout)

and title, rules and end cards drawn here in the brand's look. Captions as in the store trailer;
the game's own CC0 music under the game's sounds (two tracks, cross-faded halfway).

    python tools/store/site_trailer.py [--site website]

Writes videos/salpakan/trailer-long-1080.mp4 and -720.mp4 and the poster trailer-long.webp into the
website, and prints the length for config/site.php ('trailer' => ['length' => ...]).
"""

import argparse
import os
import shutil
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose as C  # noqa: E402
import make_trailer as T  # noqa: E402

ROOT = C.ROOT
RENDERS = os.path.join(ROOT, "build", "store_renders")
FPS = 30
W, H = 1920, 1080
FFMPEG = T.FFMPEG
THREADS = "4"  # Keep the PC responsive while it encodes.
MUSIC = [os.path.join(ROOT, "assets", "audio", "music", "match_b.ogg"),  # "Happy Adventure (Loop)", TinyWorlds, CC0
         os.path.join(ROOT, "assets", "audio", "music", "lobby.ogg")]  # "menumusicloop-tiggo", qubodup, CC0

# The arena tour's first four looks, then these stills (file, name, place).
TOUR_ARENAS = 4
STILL_ARENAS = [
    ("philippine_myths", "Diwata's Grove", "Philippines"),
    ("world_mexico", "Fiesta de Colores", "Mexico"),
    ("world_korea", "Palace Autumn", "Korea"),
    ("world_thailand", "Lantern Night", "Thailand"),
    ("world_france", "Café Terrace", "France"),
    ("world_peru", "Highland Market", "Peru"),
    ("world_polynesia", "Lagoon Isle", "Polynesia"),
    ("cyber_neon", "Neon Downtown", "Fantasy"),
]
RULES = [
    ("1/4", "Hide your army.", "Your rival can't see *a single rank*."),
    ("2/4", "When two pieces meet,", "the *higher rank* stays."),
    ("3/4", "The *Spy* beats every officer...", "...but a *Private* catches the Spy."),
    ("4/4", "Capture the enemy *Flag*", "and the game is yours!"),
]
SCREENS = [
    ("leaderboard", "Climb with *your town*"),
    ("bootcamp", "Learn in *five minutes*"),
    ("controller", "Touch, mouse or *controller*"),
]


def run(cmd):
    out = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace")
    if out.returncode != 0:
        print(out.stdout[-3000:])
        raise SystemExit(f"failed ({out.returncode})")


# Every segment the same: 1920x1080 at 30 fps, H.264 in limited range, stereo AAC at 48 kHz.
def seg_out(path):
    return ["-r", str(FPS), "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p", "-color_range", "tv",
            "-video_track_timescale", "15360", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2", "-threads", THREADS, path]


SILENCE = ["-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo"]
TV = "scale=1920:1080:flags=lanczos:out_range=tv,format=yuv420p"


class Cut:
    """The segments in order, and the captions over them (absolute times)."""

    def __init__(self, work):
        self.work = work
        self.files, self.starts, self.captions, self.t = [], {}, [], 0.0
        os.makedirs(work, exist_ok=True)

    def add(self, path, seconds, captions=()):
        for at, shown, text in captions:
            self.captions.append((self.t + at, shown, text))
        self.files.append(path)
        self.starts[os.path.basename(path)] = self.t
        self.t += seconds
        print(f"  {os.path.basename(path)}  {seconds:.1f} s  (to {self.t:.1f} s)")

    def path(self, name):
        return os.path.join(self.work, name + ".mp4")


# --- Pictures drawn here ---------------------------------------------------------------------------

def card_png(path, kind):
    T.title_card(path, W, H, end=kind == "end")


def blurred_art():
    art = Image.open(os.path.join(C.KITS, "shared", "key_art", "key_wide_clean_3840x2160.jpg")).convert("RGB")
    art = C.cover(art, W, H, (0.5, 0.6)).filter(ImageFilter.GaussianBlur(16)).convert("RGBA")
    art.alpha_composite(Image.new("RGBA", (W, H), C.INK + (150,)))
    return art


def rule_png(path, step, first, second):
    """A how-to-play card: a white sticker over the blurred board, the step and two lines."""
    img = blurred_art()
    d = ImageDraw.Draw(img)
    box = (260, 250, 1660, 830)
    d.rounded_rectangle((box[0], box[1] + 16, box[2], box[3] + 16), 56, fill=(228, 221, 245, 255))
    d.rounded_rectangle(box, 56, fill=(255, 255, 255, 255))
    pill = C.font(C.HEADING, 40)
    label = f"HOW TO PLAY  {step}"
    tw = d.textlength(label, font=pill)
    d.rounded_rectangle((W / 2 - tw / 2 - 34, 310, W / 2 + tw / 2 + 34, 380), 35, fill=(255, 79, 134, 255))
    d.text((W / 2 - tw / 2, 318), label, font=pill, fill=(255, 255, 255))
    for i, line in enumerate((first, second)):
        f = C.sized(line, C.HEADING, 100, 1240)
        C.draw_line(img, W / 2, 440 + i * 150, line, f, (29, 22, 64), (214, 51, 108), 0)
    img.convert("RGB").save(path)


def label_png(path, name, place):
    """An arena's name in a white sticker, bottom left."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    big, small = C.font(C.HEADING, 58), C.font(C.BODY, 30, "Bold")
    w = max(d.textlength(name, font=big), d.textlength(place.upper(), font=small)) + 64
    x, y = 70, H - 70 - 150
    d.rounded_rectangle((x, y + 10, x + w, y + 160), 30, fill=(43, 26, 110, 90))
    d.rounded_rectangle((x, y, x + w, y + 150), 30, fill=(255, 255, 255, 245))
    d.text((x + 32, y + 22), place.upper(), font=small, fill=(214, 51, 108))
    d.text((x + 32, y + 62), name, font=big, fill=(29, 22, 64))
    img.save(path)


def phone_pngs(bg_path, frame_path, screen):
    """The phone shot's background (with its headline) and the phone's body around `screen` (x, y, w, h)."""
    bg = C.background(W, H, C.ACCENTS[0], (0.5, 0.35)).convert("RGBA")
    C.dots(bg, C.CREAM, 64, 9, 14)
    f = C.font(C.HEADING, 84)
    C.draw_line(bg, W / 2, 70, "Play on your *phone*, tablet or PC", f, C.CREAM, C.GOLD, 6)
    bg.convert("RGB").save(bg_path)
    x, y, w, h = screen
    pad, r = 34, 70
    body = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)
    d.rounded_rectangle((x - pad, y - pad + 14, x + w + pad, y + h + pad + 14), r + pad, fill=(10, 6, 28, 140))
    d.rounded_rectangle((x - pad, y - pad, x + w + pad, y + h + pad), r + pad, fill=(29, 22, 64, 255))
    d.rounded_rectangle((x - pad + 6, y - pad + 6, x + w + pad - 6, y + h + pad - 6), r + pad - 6, outline=(70, 58, 130, 255), width=4)
    hole = Image.new("L", (W, H), 0)
    ImageDraw.Draw(hole).rounded_rectangle((x, y, x + w, y + h), r, fill=255)
    body.putalpha(Image.composite(Image.new("L", (W, H), 0), body.getchannel("A"), hole))
    d = ImageDraw.Draw(body)
    d.rounded_rectangle((x + w + 8, y + h / 2 - 60, x + w + 16, y + h / 2 + 60), 4, fill=(70, 58, 130, 255))  # The camera notch.
    body.save(frame_path)


# --- Segments --------------------------------------------------------------------------------------

def take_segment(cut, name, take, first, last, captions=()):
    out = cut.path(name)
    frames = os.path.join(RENDERS, "video", take, "frames", "f%08d.jpg")
    n = last - first
    run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-framerate", str(FPS), "-start_number", str(first), "-i", frames,
         "-ss", f"{first / FPS:.3f}", "-i", os.path.join(RENDERS, "video", take, "take.avi"),
         "-frames:v", str(n), "-t", f"{n / FPS:.3f}", "-vf", TV, "-af", "aresample=48000", "-shortest"] + seg_out(out))
    cut.add(out, n / FPS, captions)


def card_segment(cut, name, png, seconds, fade_in=0.4, fade_out=0.4, captions=()):
    out = cut.path(name)
    vf = f"{TV},fade=t=in:d={fade_in}" + (f",fade=t=out:st={seconds - fade_out:.3f}:d={fade_out}" if fade_out else "")
    run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-loop", "1", "-framerate", str(FPS), "-i", png] + SILENCE
        + ["-t", f"{seconds:.3f}", "-vf", vf] + seg_out(out))
    cut.add(out, seconds, captions)


def still_segment(cut, name, png, seconds, label=None, zoom=0.07, captions=()):
    """A still with a slow push-in (upscaled first, so the zoom doesn't wobble)."""
    out = cut.path(name)
    n = round(seconds * FPS)
    inputs = ["-i", png]
    graph = (f"[0:v]scale=3840:2160:flags=lanczos,zoompan=z='1+{zoom}*on/{n}':d={n}:x='iw/2-(iw/zoom/2)':"
             f"y='ih/2-(ih/zoom/2)':s={W}x{H}:fps={FPS}[z]")
    last = "z"
    if label:
        inputs += ["-loop", "1", "-framerate", str(FPS), "-i", label]
        graph += f";[1:v]format=rgba,fade=t=in:st=0.15:d=0.3:alpha=1[l];[z][l]overlay=0:0:shortest=1[zl]"
        last = "zl"
    graph += f";[{last}]{TV}[v]"
    audio = inputs.count("-i")  # The silence comes after the picture inputs.
    run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error"] + inputs + SILENCE
        + ["-filter_complex", graph, "-map", "[v]", "-map", f"{audio}:a", "-frames:v", str(n), "-t", f"{n / FPS:.3f}"] + seg_out(out))
    cut.add(out, n / FPS, captions)


def tour_segment(cut, name, arenas, fade_frames=15, captions=()):
    """The first arenas of SiteMediaShots' tour, cross-faded."""
    src = os.path.join(RENDERS, "site", "tour")
    segs = []
    with open(os.path.join(src, "marks.txt"), encoding="utf-8") as f:
        for line in f:
            if line.strip():
                _, first, count = line.split()
                segs.append((int(first), int(first) + int(count)))
    segs = segs[:arenas]
    fade = fade_frames / FPS
    parts, total = [], 0.0
    for i, (a, b) in enumerate(segs):
        parts.append(f"[0:v]trim=start_frame={a}:end_frame={b},setpts=PTS-STARTPTS[s{i}]")
    last, total = "s0", (segs[0][1] - segs[0][0]) / FPS
    for i in range(1, len(segs)):
        parts.append(f"[{last}][s{i}]xfade=transition=fade:duration={fade:.4f}:offset={total - fade:.4f}[x{i}]")
        last, total = f"x{i}", total + (segs[i][1] - segs[i][0]) / FPS - fade
    out = cut.path(name)
    run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-framerate", str(FPS), "-i", os.path.join(src, "f%06d.jpg")] + SILENCE
        + ["-filter_complex", ";".join(parts) + f";[{last}]{TV}[v]", "-map", "[v]", "-map", "1:a", "-t", f"{total:.3f}"] + seg_out(out))
    cut.add(out, total, captions)


def phone_segment(cut, name, first, last):
    """The phone layout's take inside a phone, its sounds kept."""
    w = 1500
    h = round(w * 886 / 1920 / 2) * 2
    screen = ((W - w) // 2, 250 + (H - 250 - h) // 2, w, h)
    bg, body = os.path.join(cut.work, "phone_bg.png"), os.path.join(cut.work, "phone_body.png")
    phone_pngs(bg, body, screen)
    n = last - first
    out = cut.path(name)
    take = os.path.join(RENDERS, "video", "iphone")
    graph = (f"[1:v]scale={w}:{h}:flags=lanczos[s];[0:v][s]overlay={screen[0]}:{screen[1]}[a];"
             f"[a][2:v]overlay=0:0[b];[b]{TV}[v]")
    run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-loop", "1", "-framerate", str(FPS), "-i", bg,
         "-framerate", str(FPS), "-start_number", str(first), "-i", os.path.join(take, "frames", "f%08d.jpg"),
         "-loop", "1", "-framerate", str(FPS), "-i", body,
         "-ss", f"{first / FPS:.3f}", "-i", os.path.join(take, "take.avi"),
         "-filter_complex", graph, "-map", "[v]", "-map", "3:a", "-frames:v", str(n), "-t", f"{n / FPS:.3f}"] + seg_out(out))
    cut.add(out, n / FPS)


# --- The cut -----------------------------------------------------------------------------------------

def build(site, work):
    shutil.rmtree(work, ignore_errors=True)
    cut = Cut(work)
    m = T.marks(os.path.join(RENDERS, "video", "desktop"))
    pngs = os.path.join(work, "png")
    os.makedirs(pngs, exist_ok=True)

    card_png(os.path.join(pngs, "intro.png"), "intro")
    card_segment(cut, "01_intro", os.path.join(pngs, "intro.png"), 3.0, fade_out=0.3)
    tour_segment(cut, "02_tour", TOUR_ARENAS, captions=[(0.4, 2.4, "The classic board game, *in 3D*")])
    take_segment(cut, "03_flyover", "desktop", m["flyover"], m["flyover"] + 180,
                 captions=[(0.3, 2.3, "21 pieces each. *Every rank hidden.*")])
    take_segment(cut, "04_match", "desktop", m["match"], m["match_end"],
                 captions=[(0.2, 1.9, "Your move, *General*"),
                           ((m["powerup"] - m["match"]) / FPS + 0.1, 1.7, "Play *powerup* cards")])
    for i, (step, first, second) in enumerate(RULES):
        png = os.path.join(pngs, f"rule_{i}.png")
        rule_png(png, step, first, second)
        card_segment(cut, f"05_rule_{i}", png, 2.8, fade_in=0.25, fade_out=0.25)
    take_segment(cut, "06_looks", "desktop", m["looks"], m["online"], captions=[(0.2, 2.0, "Make the board *yours*")])
    for i, (slug, name, place) in enumerate(STILL_ARENAS):
        label = os.path.join(pngs, f"label_{i}.png")
        label_png(label, name, place)
        caps = [(0.3, 2.0, "Arenas from *cultures everywhere*")] if i == 0 else []
        still_segment(cut, f"07_arena_{i}", os.path.join(RENDERS, "site", "arenas", f"arena_{slug}.png"), 2.4,
                      label=None if i == 0 else label, captions=caps)
    take_segment(cut, "08_online", "desktop", m["online"], m["invite"], captions=[(0.2, 1.8, "Play online *at your level*")])
    for i, (shot, text) in enumerate(SCREENS):
        still_segment(cut, f"09_screen_{i}", os.path.join(RENDERS, "desktop", f"{shot}.png"), 2.8, zoom=0.04,
                      captions=[(0.2, 2.2, text)])
    take_segment(cut, "10_invite", "desktop", m["invite"], m["victory"], captions=[(0.2, 1.8, "Play a friend with *one link*")])
    phone_segment(cut, "11_phone", m["clash"] - 6, m["powerup"])
    take_segment(cut, "12_victory", "desktop", m["victory"], m["end"], captions=[(0.3, 1.8, "From Private to *General*")])
    card_png(os.path.join(pngs, "outro.png"), "end")
    card_segment(cut, "13_outro", os.path.join(pngs, "outro.png"), 4.5, fade_out=0.8)

    # One file of all the segments, then the captions and the music over it.
    listing = os.path.join(work, "list.txt")
    with open(listing, "w", encoding="utf-8") as f:
        for path in cut.files:
            f.write(f"file '{path.replace(os.sep, '/')}'\n")
    joined = os.path.join(work, "joined.mp4")
    run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", listing, "-c", "copy", joined])
    total = cut.t
    inputs = ["-i", joined]
    graph, last, n_in = [], "0:v", 1
    for i, (t0, shown, text) in enumerate(cut.captions):
        png = os.path.join(pngs, f"cap_{i}.png")
        T.caption_png(png, W, H, text)
        inputs += ["-loop", "1", "-framerate", str(FPS), "-t", f"{t0 + shown:.3f}", "-i", png]
        graph.append(f"[{n_in}:v]format=rgba,fade=in:st={t0:.3f}:d=0.25:alpha=1,fade=out:st={t0 + shown - 0.25:.3f}:d=0.25:alpha=1[c{i}]")
        graph.append(f"[{last}][c{i}]overlay=0:0:enable='between(t,{t0:.3f},{t0 + shown:.3f})'[p{i}]")
        last, n_in = f"p{i}", n_in + 1
    half = total / 2
    inputs += ["-stream_loop", "-1", "-i", MUSIC[0], "-stream_loop", "-1", "-i", MUSIC[1]]
    graph.append(f"[{n_in}:a]aresample=48000,atrim=0:{half + 1.5:.3f},asetpts=PTS-STARTPTS[m1]")
    graph.append(f"[{n_in + 1}:a]aresample=48000,atrim=0:{total - half + 1.5:.3f},asetpts=PTS-STARTPTS[m2]")
    graph.append(f"[m1][m2]acrossfade=d=3[mus0]")
    graph.append(f"[mus0]atrim=0:{total:.3f},volume=0.5,afade=t=in:d=0.8,afade=t=out:st={total - 2.5:.3f}:d=2.5[mus]")
    graph.append("[0:a]volume=1.0[sfx]")
    graph.append("[mus][sfx]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95[a]")
    master = os.path.join(work, "master.mp4")
    run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error"] + inputs + [
        "-filter_complex", ";".join(graph), "-map", f"[{last}]", "-map", "[a]", "-t", f"{total:.3f}",
        "-c:v", "libx264", "-preset", "fast", "-crf", "14", "-pix_fmt", "yuv420p", "-color_range", "tv",
        "-c:a", "aac", "-b:a", "192k", "-threads", THREADS, master])

    out_dir = os.path.join(site, "public", "videos", "salpakan")
    for h, crf, name in [(1080, 29, "trailer-long-1080.mp4"), (720, 28, "trailer-long-720.mp4")]:
        path = os.path.join(out_dir, name)
        run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-i", master, "-vf", f"scale=-2:{h}:flags=lanczos",
             "-c:v", "libx264", "-profile:v", "high", "-preset", "slow", "-tune", "animation", "-crf", str(crf),
             "-pix_fmt", "yuv420p", "-g", str(FPS), "-movflags", "+faststart", "-c:a", "aac", "-b:a", "128k", "-ac", "2",
             "-threads", THREADS, path])
        print(f"  {os.path.relpath(path, ROOT)}  {os.path.getsize(path) / 1e6:.1f} MB")
    # The poster: the first clash, three seconds into the match.
    poster_at = cut.starts["04_match.mp4"] + 3.0
    frame = os.path.join(work, "poster.png")
    run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", "-ss", f"{poster_at:.2f}", "-i", master, "-frames:v", "1", frame])
    Image.open(frame).convert("RGB").save(os.path.join(out_dir, "trailer-long.webp"), "WEBP", quality=84, method=6)
    print(f"length {int(total // 60)}:{int(round(total % 60)):02d}")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--site", default=os.path.join(ROOT, "website"))
    ap.add_argument("--work", default=os.path.join(RENDERS, "video", "site_trailer"))
    args = ap.parse_args()
    build(args.site, args.work)


if __name__ == "__main__":
    main()
