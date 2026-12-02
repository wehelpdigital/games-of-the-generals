"""Rebuilds every store kit in store_kits/ with one command.

    python tools/store/build.py --godot <godot exe> [--wrap "bash <render_lock.sh>"] [--steps renders,trailer,compose,pricing,check]

Steps (all by default, in this order):
  renders  Godot renders into build/store_renders/ (git-ignored): the logo and icons from the brand
           SVGs (render_svg.gd), the game's screens at desktop, phone and tablet layouts and the 3D
           board for the key art (tests/StoreShots.tscn). Real renderer, one Godot at a time.
  trailer  Records tests/TrailerScene.tscn and cuts the trailer and the App Store previews
           (make_trailer.py; needs ffmpeg).
  compose  Draws the store art into store_kits/ (compose.py).
  pricing  Product and price files from the cosmetics catalog (build_pricing.py).
  check    Sizes, formats, text limits and videos against the stores' rules (check_kits.py).

Every Godot run is offline (--api-url=http://127.0.0.1:9): no login is read and no server is
contacted. --wrap runs each Godot command through a wrapper (on the dev PC, the shared render lock,
which also adds --audio-driver Dummy).
"""

import argparse
import os
import shlex
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HERE = os.path.dirname(os.path.abspath(__file__))
RENDERS = os.path.join(ROOT, "build", "store_renders")
OFFLINE = "--api-url=http://127.0.0.1:9"

# StoreShots runs: (output folder, window size, scene args).
SCREEN_SETS = [
    ("desktop", "1920x1080", ["--set=desktop"]),
    ("phone", "2330x1075", ["--set=phone", "--css=932x430", "--device=phone_store"]),  # iPhone-size phone, 2.5x pixels
    ("tablet43", "1856x1392", ["--set=tablet", "--css=1376x1032", "--device=tablet_store"]),  # iPad 13"
    ("tablet1610", "2240x1400", ["--set=tablet", "--css=1280x800", "--device=tablet_store"]),  # 10" Android tablet
    ("fold11", "1392x1392", ["--set=tablet", "--css=1032x1032", "--device=tablet_store"]),  # A foldable's square inner screen
]
# The 3D board alone, rendered off screen at any size.
LOOK_SETS = [
    ("key_wide,key_right", "3840x2160"),
    ("key_tall", "2000x3000"),
    ("key_hero", "3840x1240"),
    ("look_", "1920x1080"),
]
SVGS = [
    ("res://assets/brand/src/logo.svg", "logo.png", 4000),
    ("res://assets/brand/android/play_store_512.svg", "icon_square.png", 1024),
    ("res://icon.svg", "icon_round.png", 1024),
    ("res://assets/brand/src/layers/shield.svg", "shield.png", 1600),
    ("res://assets/brand/src/layers/star.svg", "star.png", 1000),
    ("res://assets/brand/src/layers/wordmark.svg", "wordmark.png", 3000),
    ("res://assets/brand/src/layers/ribbon.svg", "ribbon.png", 2400),
]


def run(cmd):
    print("$", " ".join(shlex.quote(c) for c in cmd[:8]), "..." if len(cmd) > 8 else "", flush=True)
    result = subprocess.run(cmd, cwd=ROOT)
    if result.returncode != 0:
        raise SystemExit(f"failed: exit {result.returncode}")


def godot(args, wrap, extra):
    return (shlex.split(wrap) if wrap else []) + [args.godot, "--path", ROOT] + extra


def renders(args):
    svg_dir = os.path.join(RENDERS, "svg")
    os.makedirs(svg_dir, exist_ok=True)
    run(godot(args, args.wrap, ["--headless", "--script", "res://tools/store/render_svg.gd", "--"]
              + [f"{src}={os.path.join(svg_dir, out)}@{w}".replace("\\", "/") for src, out, w in SVGS]))
    for folder, window, extra in SCREEN_SETS:
        out = os.path.join(RENDERS, folder).replace("\\", "/")
        run(godot(args, args.wrap, ["--rendering-driver", "opengl3", "--resolution", window, "res://tests/StoreShots.tscn",
                                    "--", OFFLINE, f"--out={out}"] + extra))
    for only, size in LOOK_SETS:
        out = os.path.join(RENDERS, "key").replace("\\", "/")
        run(godot(args, args.wrap, ["--rendering-driver", "opengl3", "--resolution", "640x360", "res://tests/StoreShots.tscn",
                                    "--", OFFLINE, f"--out={out}", "--set=looks", f"--size={size}", f"--only={only}"]))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--wrap", default="")
    ap.add_argument("--steps", default="renders,trailer,compose,pricing,check")
    ap.add_argument("--catalog", default="", help="cosmetics_catalog.json (default: the web repo's docs/)")
    args = ap.parse_args()
    steps = args.steps.split(",")
    py = [sys.executable, "-I"]
    if "renders" in steps:
        renders(args)
    if "trailer" in steps:
        run(py + [os.path.join(HERE, "make_trailer.py"), "--godot", args.godot] + (["--wrap", args.wrap] if args.wrap else []))
    if "compose" in steps:
        run(py + [os.path.join(HERE, "compose.py"), "--renders", RENDERS])
    if "pricing" in steps:
        run(py + [os.path.join(HERE, "build_pricing.py")] + (["--catalog", args.catalog] if args.catalog else []))
    if "check" in steps:
        run(py + [os.path.join(HERE, "check_kits.py")])


if __name__ == "__main__":
    main()
