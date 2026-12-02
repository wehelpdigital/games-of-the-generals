extends Node
## Updates for the installed app without the store (Android): the game's code and assets travel in
## one pack, and a newer pack on the server is downloaded and loaded at launch, before the rest of
## the game, so the app plays the latest version like the web game does. The Android loader keeps
## animating meanwhile (it's drawn on Android's own thread).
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
const CHECK_TIMEOUT_MS := 4000  ## Asking whether there's an update takes no longer than this...
const DOWNLOAD_TIMEOUT_MS := 180000  ## ...and a download that takes longer is given up (the game starts as it is).

var built_in := 0  ## The APK's own version (res://build.txt), 0 when it has none (development runs).
var version := 0  ## The version playing now: built_in, or the loaded pack's.
var status := "off"  ## What happened at launch: off, built-in, unreachable, updated, cached, offline, kept, failed.

var _state := {}


func _init() -> void:
	built_in = read_built_in()
	version = built_in
	if not enabled():
		return
	_launch()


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


## What to do at launch, from the manifest (empty: offline), the downloaded pack's state and the
## APK's version: "download", "cached" (the downloaded pack is the newest), "keep" (no newer one to
## get: the downloaded pack, still newer than the APK), "drop" (the APK is as new: remove packs) or
## "none". Pure, for AppUpdaterTest.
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
	var manifest := _fetch_manifest()
	match decide(manifest, _state, built_in):
		"download":
			if _download(manifest):
				_apply("updated")
			elif decide({}, _state, built_in) == "keep":
				_apply("kept")  # The download failed: the last pack, still newer than the APK.
			else:
				status = "failed"
		"cached":
			_apply("cached")
		"keep":
			_apply("offline" if manifest.is_empty() else "kept")
		"drop":
			_remove_pack()
			status = "built-in"
		_:
			status = "unreachable" if manifest.is_empty() else "built-in"  # Unreachable: the check got no answer.


func _apply(kind: String) -> void:
	var file := str(_state.get("file", ""))
	if not FileAccess.file_exists(file) or FileAccess.open(file, FileAccess.READ).get_length() != int(_state.get("size", -1)):
		_remove_pack()
		status = "built-in"
		return
	_state["trying"] = str(_state.get("version", 0))
	_save_state()
	if ProjectSettings.load_resource_pack(file, true):
		version = int(_state["version"])
		status = kind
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


func _fetch_manifest() -> Dictionary:
	var res := _request(_server() + MANIFEST, CHECK_TIMEOUT_MS)
	if not res["ok"]:
		return {}
	var parsed: Variant = JSON.parse_string((res["body"] as PackedByteArray).get_string_from_utf8())
	return parsed if parsed is Dictionary else {}


## Downloads the manifest's pack to its own file, checking its size and SHA-256; true when it's in.
func _download(manifest: Dictionary) -> bool:
	var target := "%s/game-%d.pck" % [DIR, int(manifest["version"])]
	var url := str(manifest.get("url", ""))
	if url.begins_with("/"):
		url = _server() + url
	var res := _request(url, DOWNLOAD_TIMEOUT_MS, target + ".part")
	if not res["ok"] or int(res["size"]) != int(manifest.get("size", -1)) or str(res["sha256"]) != str(manifest.get("sha256", "")):
		DirAccess.remove_absolute(target + ".part")
		return false
	_remove_pack()
	DirAccess.rename_absolute(target + ".part", target)
	_state["version"] = int(manifest["version"])
	_state["build"] = str(manifest.get("build", ""))
	_state["native"] = NATIVE
	_state["size"] = int(manifest["size"])
	_state["file"] = target
	_save_state()
	return true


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


## A blocking GET (this runs before the game, and the Android loader animates on its own thread).
## Follows redirects. With `to_file` the body goes to that file, hashed on the way.
## Returns {ok, status, body, size, sha256}.
func _request(url: String, timeout_ms: int, to_file := "") -> Dictionary:
	var failed := {"ok": false, "status": 0, "body": PackedByteArray(), "size": 0, "sha256": ""}
	var deadline := Time.get_ticks_msec() + timeout_ms
	for hop in 4:
		var parts := _split_url(url)
		if parts.is_empty():
			return failed
		var http := HTTPClient.new()
		var tls: TLSOptions = TLSOptions.client() if parts["tls"] else null
		if http.connect_to_host(parts["host"], parts["port"], tls) != OK:
			return failed
		while http.get_status() in [HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_RESOLVING]:
			http.poll()
			if Time.get_ticks_msec() > deadline:
				return failed
			OS.delay_msec(10)
		if http.get_status() != HTTPClient.STATUS_CONNECTED:
			return failed
		if http.request(HTTPClient.METHOD_GET, parts["path"], ["Accept: application/json, */*", "Cache-Control: no-cache"]) != OK:
			return failed
		while http.get_status() == HTTPClient.STATUS_REQUESTING:
			http.poll()
			if Time.get_ticks_msec() > deadline:
				return failed
			OS.delay_msec(10)
		if not http.has_response():
			return failed
		var code := http.get_response_code()
		if code in [301, 302, 303, 307, 308]:
			var location := str(http.get_response_headers_as_dictionary().get("Location", http.get_response_headers_as_dictionary().get("location", "")))
			if location == "":
				return failed
			url = location if location.begins_with("http") else "%s://%s%s" % ["https" if parts["tls"] else "http", parts["host_port"], location]
			continue
		var file: FileAccess = FileAccess.open(to_file, FileAccess.WRITE) if to_file != "" else null
		var hasher := HashingContext.new()
		hasher.start(HashingContext.HASH_SHA256)
		var body := PackedByteArray()
		var size := 0
		while http.get_status() == HTTPClient.STATUS_BODY:
			http.poll()
			var chunk := http.read_response_body_chunk()
			if chunk.is_empty():
				OS.delay_msec(5)
			else:
				size += chunk.size()
				hasher.update(chunk)
				if file:
					file.store_buffer(chunk)
				else:
					body.append_array(chunk)
			if Time.get_ticks_msec() > deadline:
				if file:
					file.close()
				return failed
		if file:
			file.close()
		var ok := code >= 200 and code < 300
		return {"ok": ok, "status": code, "body": body, "size": size, "sha256": hasher.finish().hex_encode()}
	return failed


static func _split_url(url: String) -> Dictionary:
	var tls := url.begins_with("https://")
	if not tls and not url.begins_with("http://"):
		return {}
	var rest := url.substr(8 if tls else 7)
	var slash := rest.find("/")
	var host_port := rest if slash < 0 else rest.substr(0, slash)
	var path := "/" if slash < 0 else rest.substr(slash)
	var host := host_port
	var port := 443 if tls else 80
	if host_port.contains(":"):
		host = host_port.get_slice(":", 0)
		port = int(host_port.get_slice(":", 1))
	return {"tls": tls, "host": host, "port": port, "path": path, "host_port": host_port}
