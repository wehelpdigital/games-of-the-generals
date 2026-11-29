extends SmokeTestBase
## The app's own updates (AppUpdater): which pack a launch uses (decide), from the server's manifest,
## the downloaded pack and the APK's version; and the address split its downloads use. The launch
## itself (download, check, load) runs against a local server in tools/android/make_update.py's
## workflow: see docs/android.md.
##   godot --headless --path . --audio-driver Dummy res://tests/AppUpdaterTest.tscn

const N := AppUpdater.NATIVE


func _ready() -> void:
	await boot()
	var offer := {"version": 300, "native": N, "size": 10, "sha256": "x"}
	var have := {"version": 300, "native": N}
	check(AppUpdater.decide(offer, {}, 100) == "download", "a newer pack on the server is downloaded")
	check(AppUpdater.decide(offer, have, 100) == "cached", "the same pack already downloaded is used as it is")
	check(AppUpdater.decide({"version": 400, "native": N}, have, 100) == "download", "a newer one than the downloaded pack is downloaded")
	check(AppUpdater.decide({"version": 250, "native": N}, have, 100) == "download", "a rolled-back server pack replaces a newer download")
	check(AppUpdater.decide(offer, {}, 300) == "drop", "an APK as new as the server needs no pack")
	check(AppUpdater.decide(offer, have, 400) == "drop", "a newer APK drops an older pack")
	check(AppUpdater.decide({}, have, 100) == "keep", "offline: the downloaded pack, newer than the APK")
	check(AppUpdater.decide({}, have, 300) == "none", "offline, the APK as new: nothing")
	check(AppUpdater.decide({}, {}, 100) == "none", "offline, nothing downloaded: the APK")
	check(AppUpdater.decide({"version": 300, "native": N + 1}, {}, 100) == "none", "a pack for another native build is never used")
	check(AppUpdater.decide(offer, {"version": 300, "native": N + 1}, 100) == "download", "a downloaded pack for another native build is replaced")
	check(AppUpdater.decide(offer, {"bad": [300]}, 100) == "none", "a pack that didn't reach the menus isn't tried again")
	check(AppUpdater.decide(offer, {"version": 200, "native": N, "bad": [300]}, 100) == "keep", "and the last good one is kept")

	var parts := AppUpdater._split_url("https://example.com/app/android.pck?v=3")
	check(parts["tls"] and parts["host"] == "example.com" and parts["port"] == 443 and parts["path"] == "/app/android.pck?v=3", "https address split")
	parts = AppUpdater._split_url("http://127.0.0.1:8077/app/android.json")
	check(not parts["tls"] and parts["host"] == "127.0.0.1" and parts["port"] == 8077 and parts["path"] == "/app/android.json", "local address split")
	check(AppUpdater._split_url("ftp://x").is_empty(), "other schemes refused")
	check(not AppUpdater.enabled() and AppUpdater.status == "off", "desktop runs don't update themselves (unless --ota)")
	finish()
