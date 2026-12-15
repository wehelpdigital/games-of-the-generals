"""Splits the lines to translate into chunks for a translator, and merges the answers back.

    python tools/i18n/chunks.py split <code> [--size 250]   # i18n/work/<code>/in_01.json ... (only lines not yet translated)
    python tools/i18n/chunks.py merge <code>                # i18n/work/<code>/out_*.json -> i18n/<code>.json

An in_NN.json is a list of {"text", "where"}; its answer out_NN.json is {"<English>": "<translation>"}.
Merging keeps the translations already in i18n/<code>.json, adds the new ones, drops lines the game
no longer has and writes the file sorted by English. i18n/work/ isn't in git.
"""
import argparse
import glob
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
I18N = os.path.join(ROOT, "i18n")


def load(path, default=None):
    if not os.path.exists(path):
        return default
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write("\n")


def split(code, size):
    lines = load(os.path.join(I18N, "source.json"))["lines"]
    done = load(os.path.join(I18N, f"{code}.json"), {})
    todo = [{"text": l["text"], "where": l["where"][0]} for l in lines if not done.get(l["text"])]
    work = os.path.join(I18N, "work", code)
    os.makedirs(work, exist_ok=True)
    open(os.path.join(I18N, "work", ".gdignore"), "w").close()  # Godot leaves the work files alone.
    answered = {os.path.basename(p)[4:6] for p in glob.glob(os.path.join(work, "out_*.json"))}
    for old in glob.glob(os.path.join(work, "in_*.json")):
        if os.path.basename(old)[3:5] not in answered:
            os.remove(old)  # Unanswered chunks are made again; answered ones stay with their answers.
    first = max([int(n) for n in answered] + [0]) + 1  # New chunks never reuse an answered chunk's number.
    for n, start in enumerate(range(0, len(todo), size), first):
        save(os.path.join(work, f"in_{n:02d}.json"), todo[start:start + size])
    print(f"{code}: {len(todo)} lines to translate in {(len(todo) + size - 1) // size} chunks from in_{first:02d}.json in {work}")


def merge(code):
    source = {l["text"] for l in load(os.path.join(I18N, "source.json"))["lines"]}
    table = load(os.path.join(I18N, f"{code}.json"), {})
    added = 0
    for path in sorted(glob.glob(os.path.join(I18N, "work", code, "out_*.json"))):
        for english, text in load(path, {}).items():
            if english in source and isinstance(text, str) and text.strip():
                added += english not in table
                table[english] = text
    table = {k: table[k] for k in sorted(table) if k in source}
    save(os.path.join(I18N, f"{code}.json"), table)
    print(f"{code}: {len(table)}/{len(source)} lines translated ({added} new)")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("action", choices=["split", "merge"])
    ap.add_argument("code")
    ap.add_argument("--size", type=int, default=250)
    args = ap.parse_args()
    split(args.code, args.size) if args.action == "split" else merge(args.code)


if __name__ == "__main__":
    main()
