"""Publishes the music theme tracks to the website and writes the game's music manifest.

The tracks of the music themes players pick in Settings (core/audio/MusicThemes.gd) don't ship in
the game download: tools/audio/build_audio.py writes them to assets/audio/themes/<name>.ogg (ignored
by Godot and git) and the website serves them next to the web build, at
<web repo>/public/play/music/<name>.ogg. The game finds them through assets/audio/music_manifest.json
({"files": {name: hash}}); the hash goes on the URL so browsers fetch a track again only when it
changed, and the game checks downloads against it before caching them.

    python tools/publish_music.py [--web=../games-of-the-generals-web]

Copies new and changed tracks, removes ones that no longer exist, and rewrites the manifest.
Commit the manifest here and public/play/music in the web repo.
"""
import hashlib
import json
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "assets", "audio", "themes")
MANIFEST = os.path.join(ROOT, "assets", "audio", "music_manifest.json")
web = os.path.join(os.path.dirname(ROOT), "games-of-the-generals-web")
for arg in sys.argv[1:]:
    if arg.startswith("--web="):
        web = os.path.abspath(arg[len("--web="):])
TARGET = os.path.join(web, "public", "play", "music")

files = {}
copied = 0
os.makedirs(TARGET, exist_ok=True)
for name in sorted(os.listdir(SOURCE)):
    if not name.endswith(".ogg"):
        continue
    data = open(os.path.join(SOURCE, name), "rb").read()
    files[name[:-4]] = hashlib.md5(data).hexdigest()[:8]
    out = os.path.join(TARGET, name)
    if not os.path.exists(out) or open(out, "rb").read() != data:
        shutil.copyfile(os.path.join(SOURCE, name), out)
        copied += 1

removed = 0
for name in os.listdir(TARGET):
    if name[:-4] not in files or not name.endswith(".ogg"):
        os.remove(os.path.join(TARGET, name))
        removed += 1

with open(MANIFEST, "w", encoding="utf-8", newline="\n") as f:
    json.dump({"files": files}, f, indent=0, sort_keys=True)
    f.write("\n")
size = sum(os.path.getsize(os.path.join(TARGET, k + ".ogg")) for k in files)
print(f"{len(files)} tracks ({size / 1048576:.1f} MB): {copied} copied, {removed} removed -> {TARGET}")
