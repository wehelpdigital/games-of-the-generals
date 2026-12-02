extends Node
## Updates for the installed app without the store (Android): the game's code and assets travel in
## one pack. Once the game is running, the server is asked whether there's a newer pack; one that
## is gets downloaded in the background and is loaded at the next launch, before the rest of the
## game, so the app plays the latest version (one start later than the web game).
##
## Why not check at launch: on phones the engine's TLS isn't ready while autoloads are made, so an
## HTTPS request from _init fails ("SSL module failed to initialize!", seen on a Galaxy S25 on
## 2026-12-03: every check said "unreachable" and no update ever arrived). Loading a pack already on
## the phone needs no network, so that part stays in _init.
##
## This is the first autoload, and its _init is where the pack loads: every autoload, scene and
## script after it then comes from the pack, new class_names included (Godot 4.7 reads the pack's
## class list). So it uses only the engine's classes, never the game's. What a pack can't carry is
## this script, the project settings (autoloads, input map, display), the app's native parts
## (Android plugins) and the engine: changing any of those takes a new APK and a higher NATIVE, and
## a pack made for another NATIVE is never loaded (ServerConfig's min_client_build asks those players
## to update from the store).
##
## The server's manifest, <server>/app/android.json:
##     {"version": 202611301200, "build": "<client commit>", "native": 1, "size": <bytes>,
##      "sha256": "<hex>", "url": "/app/android.pck?v=202611301200"}
## The APK's own version is in res://build.txt ("<version> <commit>"), written by the release
## (tools/android/make_update.py) before exporting. A pack is used only when it's newer than that.
## A pack that didn't get the game to its menus (booted() never came) is left out from then on.
##   Desktop test runs: -- --ota --api-url=http://127.0.0.1:8077

const NATIVE := 1  ## Raise with anything a pack can't carry (see above), and ship a new APK.
const SERVER := "https://games-of-the-generals-web-production-6zraos.laravel.cloud"
const MANIFEST := "/app/android.json"
const DIR := "user://updates"
const STATE := "user://updates/state.cfg"
const CHECK_DELAY_SECONDS := 4.0  ## The check waits this long after the game starts (its first screen settles).
const CHECK_TIMEOUT_SECONDS := 20.0
const DOWNLOAD_TIMEOUT_SECONDS := 600.0  ## A pack is about 33 MB; on a slow line it may take a while.

var built_in := 0  ## The APK's own version (res://build.txt), 0 when it has none (development runs).
var version := 0  ## The version playing now: built_in, or the loaded pack's.
var status := "off"  ## What this launch plays: off, built-in, cached (a downloaded pack), failed.
## The background check, in words (Settings → About shows it): "checking", "up to date",
## "update downloaded: restart the game", "check failed (...)".
var check := ""

var _state := {}


func _init() -> void:
	built_in = read_built_in()
	version = built_in
	if not enabled():
		return
	_launch()


func _ready() -> void:
	if enabled():
		get_tree().create_timer(CHECK_DELAY_SECONDS).timeout.connect(check_now)


static func enabled() -> bool:
	return OS.has_feature("android") or "--ota" in OS.get_cmdline_user_args()


## The game reached its menus with this version: it's a good one (UIRoot calls this once).
func booted() -> void:
	if str(_state.get("trying", "")) != "":
		_state["trying"] = ""
		_save_state()


## The APK's own version, from res://build.txt ("<version> <commit>").
static func read_built_in() -> int:
	if not FileAccess.file_exists("res://build.txt"):
		return 0
	return int(FileAccess.get_file_as_string("res://build.txt").strip_edges().split(" ")[0])


## What to do with the server's manifest (empty: no answer), the downloaded pack's state and the
## APK's version: "download", "cached" (the downloaded pack is the newest), "keep" (no newer one to
## get: the downloaded pack, still newer than the APK), "drop" (the APK is as new: remove packs) or
## "none". At launch it's asked with no manifest (only what's on the phone). Pure, for AppUpdaterTest.
static func decide(manifest: Dictionary, state: Dictionary, apk_version: int, native := NATIVE) -> String:
	var bad: Array = state.get("bad", [])
	var have := int(state.get("version", 0))
	var have_ok := have > apk_version and int(state.get("native", -1)) == native and not bad.has(have)
	var offered := int(manifest.get("version", 0)) if int(manifest.get("native", -1)) == native else 0
	if manifest.is_empty() or offered == 0:
		return "keep" if have_ok else "none"
	if offered <= apk_version:
		return "drop"
	if bad.has(offered):
		return "keep" if have_ok else "none"
	if have == offered and have_ok:
		return "cached"
	return "download"


## At launch, before the rest of the game: the downloaded pack if it's newer than the APK. No network.
func _launch() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_load_state()
	var trying := str(_state.get("trying", ""))
	if trying != "":  # Last launch with this pack never reached the menus.
		var bad: Array = _state.get("bad", [])
		bad.append(int(trying))
		_state["bad"] = bad
		_state["trying"] = ""
		_save_state()
	if decide({}, _state, built_in) == "keep":
		_apply()
	else:
		if str(_state.get("file", "")) != "":
			_remove_pack()  # As old as the APK (or bad): not needed.
		status = "built-in"


func _apply() -> void:
	var file := str(_state.get("file", ""))
	if not FileAccess.file_exists(file) or FileAccess.open(file, FileAccess.READ).get_length() != int(_state.get("size", -1)):
		_remove_pack()
		status = "built-in"
		return
	_state["trying"] = str(_state.get("version", 0))
	_save_state()
	if ProjectSettings.load_resource_pack(file, true):
		version = int(_state["version"])
		status = "cached"
	else:
		_state["trying"] = ""
		var bad: Array = _state.get("bad", [])
		bad.append(int(_state["version"]))
		_state["bad"] = bad
		_save_state()
		status = "failed"


func _server() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--api-url="):
			return arg.trim_prefix("--api-url=").rstrip("/")
	return SERVER


## Coroutine, in the background once the game runs: asks the server for its manifest and downloads a
## newer pack for the next launch. Never touches the pack this launch plays.
func check_now() -> void:
	if check in ["checking", "downloading"]:
		return
	check = "checking"
	var got := await _fetch(_server() + MANIFEST, CHECK_TIMEOUT_SECONDS)
	if not got["ok"]:
		check = "check failed (%s)" % got["why"]
		return
	var parsed: Variant = JSON.parse_string((got["body"] as PackedByteArray).get_string_from_utf8())
	var manifest: Dictionary = parsed if parsed is Dictionary else {}
	if manifest.is_empty():
		check = "check failed (no manifest)"
		return
	match decide(manifest, _state, built_in):
		"download":
			if int(manifest.get("version", 0)) <= version:
				check = "up to date"  # The server went back to the version playing now.
			else:
				await _download(manifest)
		"cached":
			check = "up to date" if version == int(_state.get("version", 0)) else "update downloaded: restart the game"
		"drop":
			if str(_state.get("file", "")) != "":
				_remove_pack()  # The APK is as new as the server: no pack next launch (this one keeps its open file).
			check = "up to date"
		_:
			check = "up to date"


## Downloads the manifest's pack to its own file, checking its size and SHA-256.
func _download(manifest: Dictionary) -> void:
	check = "downloading"
	var target := "%s/game-%d.pck" % [DIR, int(manifest["version"])]
	var url := str(manifest.get("url", ""))
	if url.begins_with("/"):
		url = _server() + url
	var got := await _fetch(url, DOWNLOAD_TIMEOUT_SECONDS, target + ".part")
	if not got["ok"]:
		DirAccess.remove_absolute(target + ".part")
		check = "download failed (%s)" % got["why"]
		return
	var size := FileAccess.open(target + ".part", FileAccess.READ).get_length() if FileAccess.file_exists(target + ".part") else -1
	if size != int(manifest.get("size", -1)) or FileAccess.get_sha256(target + ".part") != str(manifest.get("sha256", "")):
		DirAccess.remove_absolute(target + ".part")
		check = "download failed (size or checksum)"
		return
	var old := str(_state.get("file", ""))
	if old != "" and old != target and version != int(_state.get("version", 0)):
		DirAccess.remove_absolute(old)  # Not the pack playing now: no longer needed.
	DirAccess.rename_absolute(target + ".part", target)
	_state["version"] = int(manifest["version"])
	_state["build"] = str(manifest.get("build", ""))
	_state["native"] = NATIVE
	_state["size"] = int(manifest["size"])
	_state["file"] = target
	_save_state()
	check = "update downloaded: restart the game"


func _remove_pack() -> void:
	var file := str(_state.get("file", ""))
	if file != "" and FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	for key: String in ["version", "build", "native", "size", "file", "trying"]:
		_state.erase(key)
	_save_state()


func _load_state() -> void:
	var cfg := ConfigFile.new()
	_state = {}
	if cfg.load(STATE) == OK:
		for key: String in cfg.get_section_keys("pack"):
			_state[key] = cfg.get_value("pack", key)


func _save_state() -> void:
	var cfg := ConfigFile.new()
	for key: String in _state:
		cfg.set_value("pack", key, _state[key])
	cfg.save(STATE)


## Coroutine: a GET with an HTTPRequest (non-blocking; it follows redirects). With `to_file` the
## body goes to that file. Returns {ok, body, why} (`why` says what went wrong, for Settings).
func _fetch(url: String, timeout: float, to_file := "") -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = timeout
	http.max_redirects = 4
	if to_file != "":
		http.download_file = to_file
	add_child(http)
	var err := http.request(url, ["Accept: application/json, */*", "Cache-Control: no-cache"])
	if err != OK:
		http.queue_free()
		return {"ok": false, "body": PackedByteArray(), "why": "request error %d" % err}
	var done: Array = await http.request_completed  # [result, code, headers, body]
	http.queue_free()
	var result := int(done[0])
	var code := int(done[1])
	if result != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "body": PackedByteArray(), "why": _result_text(result)}
	if code < 200 or code >= 300:
		return {"ok": false, "body": PackedByteArray(), "why": "HTTP %d" % code}
	return {"ok": true, "body": done[3], "why": ""}


static func _result_text(result: int) -> String:
	match result:
		HTTPRequest.RESULT_CANT_CONNECT:
			return "can't connect"
		HTTPRequest.RESULT_CANT_RESOLVE:
			return "can't resolve the server"
		HTTPRequest.RESULT_CONNECTION_ERROR:
			return "connection error"
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "secure connection failed"
		HTTPRequest.RESULT_TIMEOUT:
			return "timed out"
		HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
			return "can't save the file"
	return "error %d" % result
