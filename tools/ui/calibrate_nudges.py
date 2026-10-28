"""Sets each interface theme's display-face nudge (UiThemes) from UiThemeShots --centring measurements,
so button capitals sit centred on the face. Prints what it would change; --write edits UiThemes.gd.

    godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/UiThemeShots.tscn
        -- --out=<dir> --only=buttons --centring [--themes=a,b] > centre.log
    python tools/ui/calibrate_nudges.py centre.log core/ui_themes/UiThemes.gd [--write]

usage: python calibrate_nudges.py <centre.log>[,<more.log>] <UiThemes.gd> [--write] [--min 0.8] [--target -0.9]
The target is where Cartoon Candy's capitals sit (a hair above the middle, as AppTheme's 1 px lift
intends); only themes further than --min from it change."""
import re, sys, statistics
log, path = sys.argv[1], sys.argv[2]
write = "--write" in sys.argv
least = float(sys.argv[sys.argv.index("--min") + 1]) if "--min" in sys.argv else 0.8
target = float(sys.argv[sys.argv.index("--target") + 1]) if "--target" in sys.argv else -0.9
rows = {}
lines = [l for f in log.split(",") for l in open(f, encoding="utf-8", errors="replace")]
for line in lines:
    m = re.match(r"CENTRE (\w+) (\w+) (\S+) ([+-][0-9.]+) (\d+)", line)
    if m:
        rows.setdefault(m.group(1), []).append((float(m.group(4)), int(m.group(5))))
src = open(path, encoding="utf-8").read()
changes = []
for theme, vals in sorted(rows.items()):
    off = statistics.median(v for v, _ in vals)
    fs = statistics.median(f for _, f in vals)
    if abs(off - target) < least:
        continue
    start = src.find('\t"%s": {' % theme)
    if start < 0:
        start = src.find('"%s": {' % theme)
    nxt = re.compile(r'\n\t"[a-z_0-9]+": \{').search(src, start + 5)
    end = nxt.start() if nxt else len(src)
    block = src[start:end]
    key = '"display": {' if '"display": {' in block else '"heading": {'
    i = block.find(key)
    j = block.find("}", i)
    spec = block[i:j + 1]
    old = re.search(r'"nudge": (-?[0-9.]+)', spec)
    old_v = float(old.group(1)) if old else 0.0
    new_v = round(old_v + (off - target) * 24.0 / fs, 1)
    if old:
        new_spec = spec.replace(old.group(0), '"nudge": %s' % new_v)
    else:
        new_spec = spec[:-1] + ', "nudge": %s}' % new_v
    changes.append((theme, off, fs, old_v, new_v))
    src = src[:start] + block.replace(spec, new_spec, 1) + src[end:]
for c in changes:
    print("%-16s median %+5.2f px at %2d px: nudge %5.1f -> %5.1f" % c)
if write:
    open(path, "w", encoding="utf-8", newline="").write(src)
    print("written", len(changes))
