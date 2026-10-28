"""Builds every game sound from recipes.py into assets/audio, plus the generated index and docs.

    python tools/audio/build_audio.py --src <unpacked sources> [--catalog <catalog.json>] [--only name,prefix*,...]

--src is a folder holding the downloaded CC0 packs, unpacked as x/k_interface, x/k_impact,
x/k_rpg, x/k_scifi, x/k_casino, x/k_digital, x/k_jingles, x/junkala and x/musicbox, plus the
loose music files (see assets/audio/CREDITS.md for every URL), x/voice_u67: the voice lines,
fetched from Freesound with their titles in its SOURCES.tsv, x/k_voiceover and x/k_fighter (Kenney's
Voiceover Pack and Voiceover Pack: Fighter) and x/freesound: the CC0 recordings the sound and voice
packs use (recipes.FREESOUND; also listed in its SOURCES.tsv). Treat it as untrusted data: this
script only decodes audio from it with ffmpeg.

--only builds just the named sounds (a name ending in * stands for every name it begins: pack_*).

--catalog is a JSON dump of CosmeticCatalog (category -> slug -> {name}) used to document which
sound every shop item plays (assets/audio/SOUNDS.md); make it with tools/audio/dump_catalog.gd.
tests/AudioTest checks the same thing live. New shop items need no rebuild to make sound (keywords
and category defaults cover them); add them to recipes.ITEMS when they deserve their own.

--themes-src is the folder with the downloaded music theme sources (recipes.THEME_MUSIC; every URL
is in assets/audio/CREDITS.md). Without it the theme tracks are not rebuilt and keep their last
measurements. To pick a loop for a new theme track, print the best sections of its source with
    python tools/audio/build_audio.py --src <src> --themes-src <dir> --find-loops name,... [--loop-range 60,110]
and copy the (start, end) into recipes.THEME_MUSIC. Then publish them with tools/publish_music.py.

Outputs (all OGG Vorbis):
- assets/audio/sfx/<name>.ogg  one-shots, mono
- assets/audio/amb/<name>.ogg  seamless ambience loops, mono
- assets/audio/music/<name>.ogg  music loops, stereo
- assets/audio/themes/<name>.ogg  music theme loops, stereo (served by the website, not in the game)
- core/audio/SoundIndex.gd  paths, item mapping, keywords, defaults, groups (generated)
- assets/audio/CREDITS.md, assets/audio/SOUNDS.md (generated)
"""

import argparse
import json
import re
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))

import recipes  # noqa: E402
import sfxlib as S  # noqa: E402

OUT = ROOT / "assets" / "audio"

# Loudness targets: the loudest 50 ms window of a one-shot, in dBFS RMS, per group.
TARGET_RMS = {"ui": -20.0, "game": -16.0, "voice": -15.0, "kill": -12.0, "taunt": -14.0, "trail": -19.0, "aura": -19.0,
              "topper": -17.0, "equip": -17.0, "other": -16.0}
BITRATE = {"ui": 48, "game": 56, "voice": 56, "kill": 64, "taunt": 64, "trail": 48, "aura": 48, "topper": 48, "equip": 48, "other": 56}
LOOP_RMS = -26.0  # Ambience beds sit quietly under everything.
MUSIC_LUFS = -16.0


def group_of(name):
    for prefix, g in (("ui_", "ui"), ("kill_", "kill"), ("taunt_", "taunt"), ("trail_", "trail"), ("move_", "trail"), ("aura_", "aura"),
                      ("topper_", "topper"), ("equip_", "equip"), ("voice_", "voice")):
        if name.startswith(prefix):
            return g
    return "ui" if name in ("coins", "daily_reward", "rank_up", "achievement") else "game"


def db(x):
    return 20 * np.log10(max(1e-9, x))


def max_window_rms(x, win=0.05):
    n = int(win * S.SR)
    if len(x) <= n:
        return float(np.sqrt(np.mean(x ** 2)))
    sq = np.convolve(x ** 2, np.ones(n) / n, mode="valid")
    return float(np.sqrt(np.max(sq)))


def trim(x, lead_db=-60.0, tail_db=-55.0):
    a = np.abs(x)
    above = np.where(a > 10 ** (lead_db / 20))[0]
    if len(above) == 0:
        return x
    start = max(0, above[0] - int(0.002 * S.SR))
    tail = np.where(a > 10 ** (tail_db / 20))[0]
    end = min(len(x), tail[-1] + int(0.03 * S.SR))
    return x[start:end]


def limit(x, ceiling=0.89):
    peak = np.max(np.abs(x))
    return x * (ceiling / peak) if peak > ceiling else x


def write_wav(path, x, channels=1):
    data = np.clip(x, -1, 1)
    pcm = (data * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(S.SR)
        w.writeframes(pcm.tobytes())


def encode(x, path, kbps, channels=1):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "x.wav"
        write_wav(wav, x, channels)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-b:a", f"{kbps}k",
                        "-ac", str(channels), str(path)], check=True)


def seam(x, channels=1):
    """How well a loop joins: the sample jump at the seam and the level change across it."""
    mono = x.reshape(-1, channels).mean(axis=1) if channels > 1 else x
    n = int(0.05 * S.SR)
    head = float(np.sqrt(np.mean(mono[:n] ** 2)))
    tail = float(np.sqrt(np.mean(mono[-n:] ** 2)))
    jump = float(abs(mono[0] - mono[-1]))
    return jump, db(head) - db(tail)


def build_sfx(name, builder):
    g = group_of(name)
    x = trim(np.asarray(builder(), dtype=np.float32))
    x = S.fade(x, 0.0, 0.02)
    gain = 10 ** ((TARGET_RMS.get(g, -16) - db(max_window_rms(x))) / 20)
    x = limit(x * gain)
    path = OUT / "sfx" / f"{name}.ogg"
    encode(x, path, BITRATE.get(g, 56))
    return {"name": name, "kind": "sfx", "group": g, "dur": len(x) / S.SR, "peak": db(np.max(np.abs(x))),
            "rms": db(max_window_rms(x)), "kb": path.stat().st_size / 1024, "seam": ""}


def build_loop(name, builder):
    x = np.asarray(builder(), dtype=np.float32)
    rms = float(np.sqrt(np.mean(x ** 2)))
    x = limit(x * 10 ** ((LOOP_RMS - db(rms)) / 20), 0.7)
    path = OUT / "amb" / f"{name}.ogg"
    encode(x, path, 48)
    jump, step = seam(x)
    return {"name": name, "kind": "loop", "group": "ambience", "dur": len(x) / S.SR, "peak": db(np.max(np.abs(x))),
            "rms": db(float(np.sqrt(np.mean(x ** 2)))), "kb": path.stat().st_size / 1024,
            "seam": f"jump {jump:.4f}, level {step:+.1f} dB"}


def loudness(path):
    out = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128=framelog=quiet", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    m = re.findall(r"I:\s+(-?[\d.]+) LUFS", out)
    return float(m[-1]) if m else -20.0


def build_music(name, spec):
    rel, kbps, _ = spec
    src = recipes.SOURCES / rel
    cmd = ["ffmpeg", "-v", "error", "-i", str(src), "-f", "f32le", "-ac", "2", "-ar", str(S.SR), "-"]
    x = np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, dtype=np.float32).copy()
    # Encoders pad the ends with silence, which leaves a gap when the track loops.
    x = trim_ends(x.reshape(-1, 2)).reshape(-1)
    gain_db = MUSIC_LUFS - loudness(src)
    x = x * 10 ** (gain_db / 20)
    peak = np.max(np.abs(x))
    if peak > 0.89:
        x = x * (0.89 / peak)
    path = OUT / "music" / f"{name}.ogg"
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "m.wav"
        write_wav(wav, x, 2)
        path.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-b:a", f"{kbps}k", str(path)], check=True)
    jump, step = seam(x, 2)
    return {"name": name, "kind": "music", "group": "music", "dur": len(x) / 2 / S.SR, "peak": db(np.max(np.abs(x))),
            "rms": loudness(path), "kb": path.stat().st_size / 1024, "seam": f"jump {jump:.4f}, level {step:+.1f} dB"}


# --- Music themes (served by the website) --------------------------------------------------------

THEMES_OUT = OUT / "themes"
LOOP_FADE = 1.0  # Seconds of crossfade where a theme loop's end joins its start.
LIMIT_DB = 6.0  # The most a theme track's peaks are held down to reach MUSIC_LUFS (beyond that it plays quieter).


def limit_loop(frames, ceiling=0.89, window=0.02):
    """Holds a looping track's peaks under `ceiling` with a smooth gain (about 20 ms to duck and recover,
    wrapping round the seam so the loop still joins) instead of turning the whole track down."""
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    need = np.minimum(1.0, ceiling / np.maximum(np.abs(frames).max(axis=1), 1e-9))
    w = int(window * S.SR)
    gain = uniform_filter1d(minimum_filter1d(need, 4 * w + 1, mode="wrap"), 2 * w + 1, mode="wrap")
    return frames * gain[:, None]


def decode(path, channels=2, rate=S.SR):
    cmd = ["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", str(channels), "-ar", str(rate), "-"]
    x = np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, dtype=np.float32).copy()
    return x.reshape(-1, channels)


def align_end(frames, start, end, search=0.012, span=0.5):
    """Moves a loop's end by up to `search` seconds so the waveform after it lines up with the one after
    its start (the frame-level loop points are about 23 ms apart). Returns the end and the match (0..1)."""
    mono = frames.mean(axis=1)
    n, r = int(span * S.SR), int(search * S.SR)
    ref = mono[start:start + n]
    seg = mono[end - r:end + r + n]
    corr = np.correlate(seg, ref, mode="valid")
    energy = np.sqrt(np.convolve(seg ** 2, np.ones(n), mode="valid") * np.sum(ref ** 2)) + 1e-9
    match = corr / energy
    best = int(np.argmax(match))
    return end - r + best, float(match[best])


def theme_loop(frames, start, end):
    """The section [start, end) as a loop: its first LOOP_FADE seconds crossfade from what follows the
    end into the start, so playing it round and round never jumps."""
    n = int(LOOP_FADE * S.SR)
    out = frames[start:end].copy()
    t = np.linspace(0.0, 1.0, n)[:, None]
    fade_in = 0.5 - 0.5 * np.cos(np.pi * t)
    out[:n] = frames[start:start + n] * fade_in + frames[end:end + n] * (1.0 - fade_in)
    return out


def build_theme(name, spec, themes_src):
    rel, loop = spec
    frames = decode(Path(themes_src) / rel)
    note = ""
    if loop == "whole":
        frames = trim_ends(frames)
    else:
        start, end = int(loop[0] * S.SR), int(loop[1] * S.SR)
        end, match = align_end(frames, start, end)
        if end + int(LOOP_FADE * S.SR) > len(frames):
            raise SystemExit(f"{name}: the loop end needs {LOOP_FADE} s of music after it")
        frames = theme_loop(frames, start, end)
        note = f", seam match {match:.2f}"
    path = THEMES_OUT / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "t.wav"
        write_wav(wav, frames.reshape(-1), 2)
        gain = 10 ** ((MUSIC_LUFS - loudness(wav)) / 20)
        most = 0.89 * 10 ** (LIMIT_DB / 20)
        peak = np.max(np.abs(frames)) * gain
        if peak > most:
            gain *= most / peak  # Peaks that would need more than LIMIT_DB held down: quieter instead.
        x = limit_loop(frames * gain).reshape(-1)
        peak = np.max(np.abs(x))
        if peak > 0.89:
            x = x * (0.89 / peak)
        write_wav(wav, x, 2)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-b:a", f"{recipes.THEME_KBPS}k",
                        str(path)], check=True)
    jump, step = seam(x, 2)
    return {"name": name, "kind": "theme", "group": "music theme", "dur": len(x) / 2 / S.SR, "peak": db(np.max(np.abs(x))),
            "rms": loudness(path), "kb": path.stat().st_size / 1024, "seam": f"jump {jump:.4f}, level {step:+.1f} dB{note}"}


def trim_ends(frames):
    """Cuts the near-silence encoders pad a file's ends with (up to 0.3 s each), then fades the seam
    over 5 ms so a looping file can't click."""
    level = np.abs(frames).max(axis=1)
    idx = np.where(level > 10 ** (-60 / 20))[0]
    limit_n = int(0.3 * S.SR)
    start = idx[0] if idx[0] <= limit_n else 0
    end = idx[-1] + 1 if len(frames) - idx[-1] <= limit_n else len(frames)
    frames = frames[start:end].copy()
    n = int(0.005 * S.SR)
    frames[:n] *= np.linspace(0, 1, n)[:, None]
    frames[-n:] *= np.linspace(1, 0, n)[:, None]
    return frames


def find_loops(path, shortest, longest, latest_start=60.0, before=2.0, after=3.0, rate=22050, hop=512):
    """The sections of a track whose end sounds most like their start (so they loop): log band energies
    every hop, compared over `before` + `after` seconds around both points. Returns the best few as
    (score 0..1, start s, end s), at most one per 10 s of start."""
    x = decode(path, 1, rate)[:, 0]
    n_fft = 2048
    count = 1 + (len(x) - n_fft) // hop
    idx = np.arange(n_fft)[None, :] + hop * np.arange(count)[:, None]
    spec = np.abs(np.fft.rfft(x[idx] * np.hanning(n_fft).astype(np.float32), axis=1))
    freqs = np.fft.rfftfreq(n_fft, 1 / rate)
    edges = np.geomspace(60, 8000, 49)
    bands = np.stack([spec[:, (freqs >= a) & (freqs < b)].sum(axis=1) for a, b in zip(edges[:-1], edges[1:])], axis=1)
    f = np.log1p(bands * 10)
    f -= f.mean(axis=0)
    f = (f / (np.linalg.norm(f, axis=1, keepdims=True) + 1e-9)).astype(np.float32)
    fps = rate / hop
    w1, w2 = int(before * fps), int(after * fps)
    duration = len(x) / rate
    longest = min(longest, duration - after - LOOP_FADE - 1)
    lo, hi = int(shortest * fps), int(longest * fps)
    s_hi = min(int(min(latest_start, duration / 2) * fps), count - 1)
    found = {}
    for s0 in range(w1, s_hi, 64):
        rows = np.arange(s0, min(s0 + 64, s_hi))
        cols = np.arange(rows[0] + lo, min(rows[-1] + hi, count - w2 - 1))
        if len(cols) == 0:
            continue
        acc = np.zeros((len(rows), len(cols)), np.float32)
        for k in range(-w1, w2):
            acc += f[rows + k] @ f[cols + k].T
        acc /= w1 + w2
        for i, s in enumerate(rows):
            length = cols - s
            row = np.where((length >= lo) & (length <= hi), acc[i], -1.0)
            j = int(np.argmax(row))
            bucket = int(s / fps // 10)
            if row[j] > found.get(bucket, (-2.0,))[0]:
                found[bucket] = (float(row[j]), s / fps, cols[j] / fps)
    return sorted(found.values(), reverse=True)[:4]


# --- Generated GDScript and docs -------------------------------------------------------------------

def gd(value, indent=1):
    """A Python value as GDScript source."""
    pad = "\t" * indent
    if isinstance(value, dict):
        if not value:
            return "{}"
        items = [f"{pad}{json.dumps(k)}: {gd(v, indent + 1)}," for k, v in value.items()]
        return "{\n" + "\n".join(items) + "\n" + "\t" * (indent - 1) + "}"
    if isinstance(value, (list, tuple)):
        if all(isinstance(v, str) for v in value) and len(json.dumps(value)) < 90:
            return json.dumps(list(value))
        items = [f"{pad}{gd(v, indent + 1)}," for v in value]
        return "[\n" + "\n".join(items) + "\n" + "\t" * (indent - 1) + "]"
    return json.dumps(value)


def label_of(name):
    words = name.replace("ui_", "").replace("amb_", "").replace("_", " ")
    return words[:1].upper() + words[1:]


def write_index():
    sfx = {n: f"res://assets/audio/sfx/{n}.ogg" for n in recipes.SFX}
    loops = {n: f"res://assets/audio/amb/{n}.ogg" for n in recipes.LOOPS}
    music = {n: f"res://assets/audio/music/{n}.ogg" for n in recipes.MUSIC}
    labels = {n: label_of(n) for n in list(recipes.SFX) + list(recipes.LOOPS)}
    labels.update({n: spec[2] for n, spec in recipes.MUSIC.items()})
    labels.update(recipes.LABELS)
    groups = {g: names for g, names in recipes.GROUPS}
    themes = {n: {"title": t, "author": a, "licence": lic, "url": u, "credit": recipes.attribution(n)}
              for n, (t, a, lic, u) in recipes.THEME_SOURCES.items()}
    sound_packs = {k: {"name": v["name"], "icon": v["icon"], "blurb": v["blurb"], "credit": v["credit"], "events": v["events"]}
                   for k, v in recipes.SOUND_PACKS.items()}
    voice_packs = {k: {"name": v["name"], "icon": v["icon"], "blurb": v["blurb"], "credit": v["credit"], "lines": v["lines"]}
                   for k, v in recipes.VOICE_PACKS.items()}
    src = f'''class_name SoundIndex
extends RefCounted
## Every sound file in the game and which shop item plays which sound.
## GENERATED by tools/audio/build_audio.py from tools/audio/recipes.py: edit those and rebuild.

const SFX := {gd(sfx)}

const LOOPS := {gd(loops)}

const MUSIC := {gd(music)}

## category -> slug -> sound name ("" = silent). Items not listed fall back to KEYWORDS, then DEFAULTS.
const ITEMS := {gd(recipes.ITEMS)}

## category -> [[keyword, sound], ...], matched in order against "<slug> <item name>" in lower case.
const KEYWORDS := {gd(recipes.KEYWORDS)}

const DEFAULTS := {gd(recipes.DEFAULTS)}

## Sound test groups (shop categories are listed from CosmeticCatalog at runtime).
const GROUPS := {gd(groups)}

const LABELS := {gd(labels)}

## The music themes' tracks (MusicThemes), served by the website: name -> title, author, licence,
## source page and the credit line the Credits screen shows.
const THEME_TRACKS := {gd(themes)}

## The free sound effect packs (SoundPacks, Settings > Sound): id -> name, icon, blurb, credit and
## event -> the sounds it plays (one at random; [] is silent).
const SOUND_PACKS := {gd(sound_packs)}

## The free voice packs: id -> name, icon, blurb, credit and reaction -> its lines.
const VOICE_PACKS := {gd(voice_packs)}

## Who recorded the Freesound sounds the packs use (all CC0), for the Credits screen.
const FREESOUND_AUTHORS := {gd(sorted({a for _, a, _ in recipes.FREESOUND.values()}, key=str.lower))}
'''
    (ROOT / "core" / "audio").mkdir(parents=True, exist_ok=True)
    (ROOT / "core" / "audio" / "SoundIndex.gd").write_text(src, encoding="utf-8", newline="\n")


def resolve(category, slug, name):
    table = recipes.ITEMS.get(category, {})
    if slug in table:
        return table[slug], "listed"
    text = f"{slug} {name}".lower()
    for keyword, sound in recipes.KEYWORDS.get(category, []):
        if keyword in text:
            return sound, f"keyword '{keyword}'"
    return recipes.DEFAULTS.get(category, ""), "category default"


def write_docs(rows, catalog):
    by_name = {r["name"]: r for r in rows}
    lines = ["# Sounds", "", "Generated by `tools/audio/build_audio.py`. Every file is OGG Vorbis.", "",
             "Measured after processing: duration, peak (dBFS), loudness (one-shots: loudest 50 ms window in dBFS RMS;",
             "loops: whole-file RMS; music: integrated LUFS), size, and for loops the seam (sample jump and the level",
             "difference between the first and last 50 ms).", "",
             "| Sound | Kind | Group | Seconds | Peak dB | Loudness | KB | Loop seam |", "|---|---|---|---|---|---|---|---|"]
    for r in rows:
        lines.append(f"| {r['name']} | {r['kind']} | {r['group']} | {r['dur']:.2f} | {r['peak']:.1f} | {r['rms']:.1f} | {r['kb']:.1f} | {r['seam']} |")
    total = sum(r["kb"] for r in rows if r["kind"] != "theme")
    web = sum(r["kb"] for r in rows if r["kind"] == "theme")
    themed = sum(1 for r in rows if r["kind"] == "theme")
    lines += ["", f"Total: {len(rows) - themed} files, {total / 1024:.2f} MB in the game; {themed} music theme tracks, "
              f"{web / 1024:.2f} MB, served by the website.", ""]
    lines += ["## Sound and voice packs", "", "The sounds each free pack plays (Settings > Sound; one at random where several are listed).", "",
              "| Pack | Event | Sounds |", "|---|---|---|"]
    for pack in recipes.SOUND_PACKS.values():
        for event, names in pack["events"].items():
            lines.append(f"| {pack['name']} | {event} | {', '.join(names) or '(silent)'} |")
    for pack in recipes.VOICE_PACKS.values():
        for kind, names in pack["lines"].items():
            lines.append(f"| {pack['name']} (voice) | {kind} | {', '.join(names)} |")
    lines.append("")
    if catalog:
        lines += ["## Shop items", "", "Which sound each item plays and why (listed, keyword or category default).", ""]
        for category, items in catalog.items():
            lines += [f"### {category}", "", "| Item | Name | Sound | Rule |", "|---|---|---|---|"]
            for slug, info in sorted(items.items()):
                sound, rule = resolve(category, slug, info.get("name", ""))
                ok = "" if (sound == "" or sound in by_name) else " (MISSING)"
                lines.append(f"| {slug} | {info.get('name', '')} | {sound or '(silent)'}{ok} | {rule} |")
            lines.append("")
    (OUT / "SOUNDS.md").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def write_credits(rows):
    pack_rows = []
    for key, (title, author, url) in recipes.PACK_SOURCES.items():
        pack_rows.append(f"| {title} | {author} | CC0 1.0 | {url} |")
    music_rows = [f"| music/{n}.ogg | {t} | {a} | CC0 1.0 | {u} |" for n, (t, a, u) in recipes.MUSIC_SOURCES.items()]
    theme_rows = [f"| themes/{n}.ogg | {t} | {a} | {lic} | {u} |" for n, (t, a, lic, u) in recipes.THEME_SOURCES.items()]
    by_licence = [f"- {recipes.attribution(n)}" for n, src in recipes.THEME_SOURCES.items() if src[2] != "CC0 1.0"]
    freesound_rows = [f"| freesound/{n} | {t.replace('|', '/')} | {a} | CC0 1.0 | https://freesound.org/people/{a}/sounds/{i}/ |"
                      for n, (t, a, i) in recipes.FREESOUND.items()]
    pack_lines = [f"- {v['name']}: {v['credit']}" for v in recipes.SOUND_PACKS.values()]
    voice_lines = [f"- {v['name']}: {v['credit']}" for v in recipes.VOICE_PACKS.values()]
    used = {}
    for name, builder in list(recipes.SFX.items()) + list(recipes.LOOPS.items()):
        files = recipes.source_files_of(builder)
        rel = sorted({str(Path(f).relative_to(recipes.SOURCES)).replace("\\", "/") for f in files})
        used[name] = rel
    lines = ["# Audio credits and licences", "",
             "Every sound in the game is either CC0 1.0 (public domain: free for any use, no credit required) from the",
             "sources below, or synthesized by `tools/audio/sfxlib.py` (original, no licence needed). Many sounds mix both.",
             "Credit is given here anyway, with thanks. The music themes players can pick in Settings add tracks under",
             "CC0 1.0 and CC BY 4.0 (credit required: the lines below, also shown on the game's Credits screen).", "",
             "Licence texts: https://creativecommons.org/publicdomain/zero/1.0/ and https://creativecommons.org/licenses/by/4.0/", "",
             "## Sound effect packs", "", "| Pack | Author | Licence | Source |", "|---|---|---|---|", *pack_rows, "",
             "## Freesound recordings", "",
             "The animal, toy, kitchen, cartoon and battle recordings the sound and voice packs use, each CC0 1.0 on its",
             "own page (checked when downloaded).", "",
             "| Source file | Title | Author | Licence | Source |", "|---|---|---|---|---|", *freesound_rows, "",
             "## Sound and voice packs", "",
             "The free packs players pick in Settings > Sound (`recipes.SOUND_PACKS`, `recipes.VOICE_PACKS`):", "",
             "Sound effects:", "", *pack_lines, "", "Voices:", "", *voice_lines, "",
             "## Music", "", "| File | Track | Author | Licence | Source |", "|---|---|---|---|---|", *music_rows, "",
             "## Music themes", "",
             "Served by the website next to the web build (play/music/<name>.ogg, published by `tools/publish_music.py`),",
             "not shipped in the game. Each is a section of the track, looped, with its loudness evened out.", "",
             "| File | Track | Author | Licence | Source |", "|---|---|---|---|---|", *theme_rows, "",
             "Attribution (CC BY 4.0):", "", *by_licence, "",
             "## Per sound", "", "Source files mixed into each sound (none = fully synthesized).", "",
             "| Sound | Source files |", "|---|---|"]
    for name in sorted(used):
        lines.append(f"| {name} | {', '.join(used[name]) if used[name] else 'none (synthesized)'} |")
    (OUT / "CREDITS.md").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True)
    ap.add_argument("--catalog")
    ap.add_argument("--only", default="")
    ap.add_argument("--docs-only", action="store_true")
    ap.add_argument("--themes-src", help="the downloaded music theme sources (recipes.THEME_MUSIC)")
    ap.add_argument("--find-loops", default="", help="theme tracks to suggest loop points for (prints, builds nothing)")
    ap.add_argument("--loop-range", default="60,110", help="shortest,longest loop in seconds for --find-loops")
    args = ap.parse_args()
    recipes.SOURCES = Path(args.src)
    only = {n for n in args.only.split(",") if n}
    prefixes = tuple(n[:-1] for n in only if n.endswith("*"))
    only = {n for n in only if not n.endswith("*")} | {n for n in list(recipes.SFX) + list(recipes.LOOPS) + list(recipes.MUSIC)
                                                         + list(recipes.THEME_MUSIC) if prefixes and n.startswith(prefixes)}
    if prefixes and not only:
        raise SystemExit(f"nothing matches {args.only}")
    if args.find_loops:
        shortest, longest = (float(v) for v in args.loop_range.split(","))
        for name in args.find_loops.split(","):
            for score, start, end in find_loops(Path(args.themes_src) / recipes.THEME_MUSIC[name][0], shortest, longest):
                print(f"{name}: ({start:.2f}, {end:.2f})  {end - start:.1f} s, score {score:.3f}", flush=True)
        return
    rows = []
    if not args.docs_only:
        for name, builder in recipes.SFX.items():
            if not only or name in only:
                rows.append(build_sfx(name, builder))
                print("sfx", name, f"{rows[-1]['dur']:.2f}s {rows[-1]['kb']:.1f}KB", flush=True)
        for name, builder in recipes.LOOPS.items():
            if not only or name in only:
                rows.append(build_loop(name, builder))
                print("loop", name, rows[-1]["seam"], flush=True)
        for name, spec in recipes.MUSIC.items():
            if not only or name in only:
                rows.append(build_music(name, spec))
                print("music", name, f"{rows[-1]['rms']:.1f} LUFS {rows[-1]['kb']:.0f}KB", flush=True)
        for name, spec in recipes.THEME_MUSIC.items():
            if (not only or name in only) and args.themes_src:
                rows.append(build_theme(name, spec, args.themes_src))
                print("theme", name, f"{rows[-1]['dur']:.1f}s {rows[-1]['rms']:.1f} LUFS {rows[-1]['kb']:.0f}KB {rows[-1]['seam']}", flush=True)
            elif name in only:
                raise SystemExit(f"{name} is a music theme track: pass --themes-src")
    saved = HERE / "measurements.json"  # Kept out of the game files.
    if only or args.docs_only or not args.themes_src:
        # Partial builds (and builds without the theme sources) update their rows in the last
        # build's measurements.
        old = json.loads(saved.read_text(encoding="utf-8")) if saved.exists() else []
        fresh = {r["name"] for r in rows}
        keep = [r for r in old if r["name"] not in fresh and (only or args.docs_only or r["kind"] == "theme")]
        rows = keep + rows
    saved.write_text(json.dumps(rows, indent=1), encoding="utf-8")
    catalog = json.loads(Path(args.catalog).read_text(encoding="utf-8")) if args.catalog else None
    write_index()
    write_docs(rows, catalog)
    write_credits(rows)
    print("done", len(rows), "files", f"{sum(r['kb'] for r in rows) / 1024:.2f} MB")


if __name__ == "__main__":
    main()
