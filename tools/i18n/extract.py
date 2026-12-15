"""Lists the English lines players read, for translation: i18n/source.json.

    python tools/i18n/extract.py            # writes i18n/source.json and prints a summary
    python tools/i18n/extract.py --wrap     # also puts Lang.t() around lines made with %, + or .to_upper()

Reads the interface's scripts (ui/, autoload/, scenes/, core/tutorial/ and core/*.gd but the shop
catalogue and the rank tables) and the scenes' text properties. Godot translates a control's text by
itself when the text is a key in the language's table, so a plain line needs nothing in the code. A
line followed by % (a number or name goes in), joined with + to something made at run time, or
followed by .to_upper() is no longer the key once it's filled in, so --wrap rewrites "..." % x as
Lang.t("...") % x (and "..." + x as Lang.t("...") + x). Names stay English
(gdscan.KEEP): ranks, Boot Camp, No Ads, brands. The powerup cards' descriptions are in the list,
their names aren't; shop items, music and the credits aren't (they keep their names).
"""
import argparse
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gdscan  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "i18n", "source.json")
DIRS = ["ui", "autoload", "scenes", "core/tutorial"]
CORE_SKIP = {"CosmeticLibrary.gd", "PlayerRanks.gd", "Ranks.gd", "PieceIcons.gd", "InsigniaFactory.gd",
             "ShaderSweep.gd", "PerfProbe.gd", "SalpakanAI.gd", "Analytics.gd", "Sfx.gd",
             "AppUpdater.gd", "Ads.gd"}  # (The last two: status lines for support, and AppUpdater runs before Lang.)
FILE_SKIP = {"ui/screens/CreditsScreen.gd", "ui/widgets/clips/ClipProps.gd"}  # Attributions; SVG drawings.
# Files whose text is only some of their values: a dictionary key ("desc": the powerup cards'
# descriptions; their names stay), a whole constant ("SORT_LABELS") or a key in one ("CATEGORIES", "label").
VALUES_ONLY = {
    "core/powerups/PowerupLibrary.gd": {"desc", "KIND_LABELS", "RARITY_LABELS", "SORT_LABELS"},
    "core/cosmetics/CosmeticCatalog.gd": {("CATEGORIES", "label"), ("CATEGORIES", "blurb")},
    "core/audio/MusicThemes.gd": {"mood", ("SURPRISE_INFO", "name")},  # The themes' names stay.
    "core/audio/SoundPacks.gd": {("SURPRISE_INFO", "name"), ("SURPRISE_INFO", "blurb")},
    "core/audio/SoundIndex.gd": {"blurb"},  # The sound and voice packs' blurbs (generated file; names stay).
    "core/cosmetics/ToppersLibrary.gd": {"REGIONS"},  # The country flags' regions (shop and My Board headings).
}
# Files whose only lines for players are the ones the code hands to Lang.t() (the rest are names).
T_ONLY = {"core/cosmetics/FeaturedBoards.gd", "core/powerups/PowerupLoadout.gd"}
# Tables of names (countries, the dashboard's and shoutouts' theme names): left as they are.
CONST_SKIP = {("ui/widgets/LocationPicker.gd", "COUNTRIES"), ("ui/dashboard/DashboardThemes.gd", "THEMES"),
              ("ui/widgets/ShoutoutMarquee.gd", "THEMES"), ("core/Lang.gd", "LANGUAGES"), ("core/Lang.gd", "ALIASES")}
TSCN_PROPS = re.compile(r'^(text|placeholder_text|tooltip_text|title|dialog_text) = "((?:[^"\\]|\\.)*)"', re.M)


def scripts():
    files = []
    for d in DIRS:
        files += glob.glob(os.path.join(ROOT, d, "**", "*.gd"), recursive=True)
    files += [f for f in glob.glob(os.path.join(ROOT, "core", "*.gd")) if os.path.basename(f) not in CORE_SKIP]
    files += [os.path.join(ROOT, f) for f in list(VALUES_ONLY) + sorted(T_ONLY)]
    rel = lambda f: os.path.relpath(f, ROOT).replace(os.sep, "/")
    return sorted(f for f in files if rel(f) not in FILE_SKIP)


def collect(wrap=False):
    found = {}  # text -> {"where": [...], "format": bool}
    wrapped = 0
    for path in scripts():
        rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
        with open(path, encoding="utf-8", newline="") as f:
            src = f.read()
        edits = []
        for lit in gdscan.literals(src):
            chosen = lit.call == "t" and lit.first_arg and re.search(r"[A-Za-z]{2}", lit.text)  # Lang.t("piece"): text by intent.
            if lit.use == "skip" or not (chosen or gdscan.ui_text(lit.text)) or (rel, lit.owner) in CONST_SKIP:
                continue
            if rel in T_ONLY and not chosen:
                continue
            if rel in VALUES_ONLY and not ({lit.key, lit.owner, (lit.owner, lit.key)} & VALUES_ONLY[rel]):
                continue
            entry = found.setdefault(lit.text, {"where": [], "format": False})
            if len(entry["where"]) < 3:
                entry["where"].append(f"{rel}:{lit.line}")
            if lit.use == "format" or lit.call == "t" and re.search(r"%[-+ 0#]*\d*(\.\d+)?[sdif]", lit.text):
                entry["format"] = True  # %s and %d get filled in: keep them, in this order.
            if wrap and lit.use in ("format", "upper", "concat"):
                edits.append(lit)
        if edits:
            for lit in sorted(edits, key=lambda l: -l.start):
                src = src[:lit.start] + "Lang.t(" + src[lit.start:lit.end] + ")" + src[lit.end:]
            with open(path, "w", encoding="utf-8", newline="") as f:
                f.write(src)
            wrapped += len(edits)
    for path in sorted(glob.glob(os.path.join(ROOT, "scenes", "**", "*.tscn"), recursive=True)
                       + glob.glob(os.path.join(ROOT, "ui", "**", "*.tscn"), recursive=True)):
        rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
        with open(path, encoding="utf-8") as f:
            for m in TSCN_PROPS.finditer(f.read()):
                text = gdscan._unescape(m.group(2))
                if gdscan.ui_text(text):
                    found.setdefault(text, {"where": [], "format": False})["where"].append(rel)
    return found, wrapped


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--wrap", action="store_true", help="put Lang.t() around lines made with % or .to_upper()")
    args = ap.parse_args()
    found, wrapped = collect(args.wrap)
    lines = [{"text": t, "where": found[t]["where"], **({"format": True} if found[t]["format"] else {})}
             for t in sorted(found, key=lambda s: (found[s]["where"][0], s))]
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"about": "English lines players read (tools/i18n/extract.py). Translations: i18n/<code>.json.",
                   "count": len(lines), "lines": lines}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    words = sum(len(l["text"].split()) for l in lines)
    print(f"{len(lines)} lines ({words} words) in {OUT}" + (f"; wrapped {wrapped} in Lang.t()" if args.wrap else ""))


if __name__ == "__main__":
    main()
