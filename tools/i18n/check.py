"""Checks the translations in i18n/<code>.json against i18n/source.json.

    python tools/i18n/check.py [code ...]       # all languages in core/Lang.gd when none given

For each language: every English line has a translation (missing ones show in English, so they're
listed, not fatal, unless --strict), no line that isn't in the game any more, and each translation
keeps what the code fills in or draws: the %s/%d placeholders in the same order (GDScript's % is
positional), [bbcode] tags, line breaks, spaces at either end, and the names that stay English
(gdscan.KEEP and the glossary's list). Exits 1 on any problem.
"""
import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gdscan  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
I18N = os.path.join(ROOT, "i18n")
CODES = ["fil", "es", "pt", "id"]
PLACEHOLDER = re.compile(r"%[-+0#]*\d*(?:\.\d+)?[sdifxXcobeEgG%]")  # ("20% off" is not one.)
TAG = re.compile(r"\[/?[a-z_]+(?:=[^\]]*)?\]")
# Names that must come through unchanged wherever the English has them.
NAMES = ["Salpak Generals!", "Boot Camp", "No Ads", "XP", "GIPHY", "Google Play", "Steam"]


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def check(code, source, strict):
    problems, missing = [], []
    path = os.path.join(I18N, f"{code}.json")
    if not os.path.exists(path):
        return [f"{code}: no file i18n/{code}.json"], 0
    table = load(path)
    for english in source:
        text = table.get(english)
        if not isinstance(text, str) or text.strip() == "":
            missing.append(english)
            continue
        where = f"{code}: {english[:60]!r}"
        if PLACEHOLDER.findall(english) != PLACEHOLDER.findall(text):
            problems.append(f"{where}: placeholders {PLACEHOLDER.findall(english)} -> {PLACEHOLDER.findall(text)}")
        if TAG.findall(english) != TAG.findall(text):
            problems.append(f"{where}: tags {TAG.findall(english)} -> {TAG.findall(text)}")
        if english.count("\n") != text.count("\n"):
            problems.append(f"{where}: {english.count(chr(10))} line breaks -> {text.count(chr(10))}")
        lead = len(english) - len(english.lstrip(" "))
        trail = len(english) - len(english.rstrip(" "))
        if len(text) - len(text.lstrip(" ")) != lead or len(text) - len(text.rstrip(" ")) != trail:
            problems.append(f"{where}: keep the spaces at the ends ({lead} before, {trail} after)")
        for name in NAMES:
            if name in english and name not in text:
                problems.append(f"{where}: keep the name {name!r}")
    for english in table:
        if english not in source:
            problems.append(f"{code}: not in the game any more: {english[:60]!r}")
    if missing and strict:
        problems += [f"{code}: missing {m[:60]!r}" for m in missing]
    return problems, len(missing)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("codes", nargs="*")
    ap.add_argument("--strict", action="store_true", help="missing translations are problems too")
    args = ap.parse_args()
    source = [line["text"] for line in load(os.path.join(I18N, "source.json"))["lines"]]
    failed = False
    for code in args.codes or CODES:
        problems, missing = check(code, source, args.strict)
        for p in problems:
            print("  PROBLEM", p)
        print(f"{code}: {len(source) - missing}/{len(source)} translated, {len(problems)} problems")
        failed = failed or bool(problems)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
