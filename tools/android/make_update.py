"""Makes an update for the installed Android app (core/AppUpdater.gd): the game pack and its manifest.

    python tools/android/make_update.py --project F:/godot/release/client --web F:/godot/release/server [--apk out.apk]
        [--aab out.aab --aab-keystore salpakan-upload.keystore --aab-password-file salpakan-upload.pass]

Writes <project>/build.txt ("<version> <commit>": the version a pack or APK made now carries), exports
the "Android APK" preset's pack (and with --apk the APK, so a fresh install doesn't download the
same version again), and puts it in <web>/public/app/android.pck with android.json beside it:
{"version", "build", "native", "size", "sha256", "url"}. Commit those two files in the web repo
and push to deploy: apps update themselves at their next launch.

A pack can't carry changes to core/AppUpdater.gd, project.godot (autoloads, input map, display),
the Android plugins or the engine: for those, raise AppUpdater.NATIVE and ship a new APK.
Signing an APK needs the GODOT_ANDROID_KEYSTORE_RELEASE_* variables (docs/android.md); --aab signs the
Play bundle with the upload key given (or the same variables).
"""
import argparse
import datetime
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys

GODOT = "F:/godot/Godot_v4.7.2-stable_win64_console.exe"


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--project", required=True, help="a clean client checkout (F:/godot/release/client)")
    parser.add_argument("--web", required=True, help="the web repo checkout to put public/app in")
    parser.add_argument("--apk", help="also export the APK here, with the same version")
    parser.add_argument("--aab", help="also export the Play bundle (preset \"Android\") here, with the same version")
    parser.add_argument("--aab-keystore", help="the upload keystore for the bundle (default: the GODOT_ANDROID_KEYSTORE_RELEASE_* environment)")
    parser.add_argument("--aab-password-file", help="a file holding that keystore's password (alias \"upload\")")
    parser.add_argument("--godot", default=GODOT)
    args = parser.parse_args()

    project = os.path.abspath(args.project)
    updater = open(os.path.join(project, "core", "AppUpdater.gd"), encoding="utf-8").read()
    native = int(re.search(r"^const NATIVE := (\d+)", updater, re.M).group(1))
    commit = subprocess.check_output(["git", "-C", project, "rev-parse", "--short", "HEAD"], text=True).strip()
    version = int(datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%d%H%M"))
    build_txt = os.path.join(project, "build.txt")
    with open(build_txt, "w", encoding="utf-8") as f:
        f.write(f"{version} {commit}\n")

    out_dir = os.path.join(os.path.abspath(args.web), "public", "app")
    os.makedirs(out_dir, exist_ok=True)
    pack = os.path.join(out_dir, "android.pck")
    godot = [args.godot, "--headless", "--path", project, "--audio-driver", "Dummy"]
    try:
        subprocess.run(godot + ["--export-pack", "Android APK", pack], check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if args.apk:
            subprocess.run(godot + ["--export-release", "Android APK", os.path.abspath(args.apk)], check=True,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if args.aab:
            env = dict(os.environ)
            if args.aab_keystore:
                env["GODOT_ANDROID_KEYSTORE_RELEASE_PATH"] = os.path.abspath(args.aab_keystore)
                env["GODOT_ANDROID_KEYSTORE_RELEASE_USER"] = "upload"
            if args.aab_password_file:
                env["GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD"] = open(args.aab_password_file, encoding="utf-8").read().strip()
            subprocess.run(godot + ["--export-release", "Android", os.path.abspath(args.aab)], check=True, env=env,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    finally:
        os.remove(build_txt)

    data = open(pack, "rb").read()
    manifest = {
        "version": version,
        "build": commit,
        "native": native,
        "size": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
        "url": f"/app/android.pck?v={version}",
    }
    with open(os.path.join(out_dir, "android.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=1)
        f.write("\n")
    print(json.dumps(manifest))
    return 0


if __name__ == "__main__":
    sys.exit(main())
