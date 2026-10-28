extends SmokeTestBase
## Music themes: every theme's tracks are published next to the web build (the web repo's
## public/play/music) and match the manifest; downloaded bytes are checked, cached and load as a
## stream; picking a theme in Settings saves it and puts it on at once (from a little local server,
## with Classic playing until the track arrives, then the rest of the theme fetched for later); a
## download that fails keeps Classic playing; the preview plays and stops; the Credits list every track
## (and the engine's third-party notices, Google Sans and every game-icons.net author).
##   godot --headless --path . res://tests/MusicThemesTest.tscn
## Needs the web repo beside this one (../games-of-the-generals-web) with the tracks published
## (tools/publish_music.py), or `-- --web=<web repo>` for another checkout.

const WEB_MUSIC := "../games-of-the-generals-web/public/play/music"
const CACHE := "user://music_test"

var _web_dir := ""
var _server: TCPServer
var _clients: Array[StreamPeerTCP] = []
var _incoming := {}  # client -> request text so far
var _outgoing := {}  # client -> [bytes, sent]
var _served: Array[String] = []


func _ready() -> void:
	var saved := MusicThemes.saved()
	_web_dir = ProjectSettings.globalize_path("res://").path_join(WEB_MUSIC).simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--web="):
			_web_dir = arg.trim_prefix("--web=").path_join("public/play/music").simplify_path()
	MusicThemes.cache_dir = CACHE
	MusicThemes.local_dir = ""  # Only the website and the cache count here, not the build folder.
	MusicThemes.clear()
	_wipe()
	await boot()
	var ui: UIRoot = main.get_node("UI")
	ui.set_setting("music_theme", "classic")
	Audio.set_music_theme("classic")

	_catalog()
	_published()
	_cache()
	_credits(ui)
	await _offline(ui)
	await _download(ui)
	await _preview(ui)

	ui.set_setting("music_theme", saved)  # Leave this machine's choice as it was.
	Audio.set_music_theme(saved)
	MusicThemes.url_override = ""
	_wipe()
	finish()


func _catalog() -> void:
	var ids := MusicThemes.ids()
	check(ids[0] == "classic" and MusicThemes.get_theme("no_such_theme")["id"] == "classic", "Classic comes first and is the fallback")
	check(MusicThemes.DEFAULT == MusicThemes.SURPRISE and not ids.has(MusicThemes.SURPRISE), "Surprise me is the default, not a theme")
	check(ids.size() >= 15, "Classic and at least fourteen themes (%d)" % ids.size())
	var seen := {}
	var bad: Array[String] = []
	for id in ids:
		var theme := MusicThemes.get_theme(id)
		if seen.has(id) or str(theme["name"]) == "" or str(theme["mood"]) == "" or not TileIcon.GLYPHS.has(theme["icon"]):
			bad.append(id)
		seen[id] = true
		if id != "classic" and ((theme["calm"] as Array).is_empty() or (theme["match"] as Array).is_empty()):
			bad.append(id + " (needs calm and match tracks)")
	check(bad.is_empty(), "every theme has a name, a mood, an icon and its tracks%s" % ("" if bad.is_empty() else ": %s" % ", ".join(bad)))
	check(MusicThemes.track_for("classic", "menu") == "" and MusicThemes.track_for("classic", "match") == "", "Classic plays the bundled music")
	check(MusicThemes.track_for("jazz", "shop") == "jazz_study_and_relax" and MusicThemes.track_for("jazz", "lobby") == "jazz_study_and_relax",
		"menus, the lobby and the shop play the calm track")
	check(MusicThemes.track_for("jazz", "match", 0) != MusicThemes.track_for("jazz", "match", 1), "matches take turns through the match tracks")
	check(MusicThemes.track_for("jazz", "menu_spooky") == "", "a Classic track asked for by name stays Classic")


func _published() -> void:
	var missing: Array[String] = []
	var stale: Array[String] = []
	var broken: Array[String] = []
	var total := 0
	var tracks := 0
	for id in MusicThemes.ids():
		for track in MusicThemes.tracks(id):
			tracks += 1
			var file := _web_dir.path_join(track + ".ogg")
			if not FileAccess.file_exists(file):
				missing.append(track)
				continue
			var bytes := FileAccess.get_file_as_bytes(file)
			total += bytes.size()
			if MusicThemes.hash_of(bytes) != MusicThemes.version(track):
				stale.append(track)
			var stream := MusicThemes.stream_from_bytes(bytes)
			if stream == null or stream.get_length() < 15.0 or not stream.loop:
				broken.append(track)
			if bytes.size() > 1100000:
				broken.append("%s is %d KB" % [track, bytes.size() / 1024])
			if not SoundIndex.THEME_TRACKS.has(track):
				broken.append(track + " has no credit")
	check(missing.is_empty(), "all %d theme tracks are published in %s%s" % [tracks, _web_dir, "" if missing.is_empty() else " (missing: %s)" % ", ".join(missing)])
	check(stale.is_empty(), "they match the manifest's hashes%s" % ("" if stale.is_empty() else " (republish: %s)" % ", ".join(stale)))
	check(broken.is_empty(), "each loads as a looping stream, under 1.1 MB, with its credit%s" % ("" if broken.is_empty() else ": %s" % ", ".join(broken)))
	print("  note  %d tracks, %.1f MB on the website" % [tracks, total / 1048576.0])


func _cache() -> void:
	var track := "chiptune_stage_select"
	var bytes := FileAccess.get_file_as_bytes(_web_dir.path_join(track + ".ogg"))
	check(MusicThemes.store(track, "<html>Not found</html>".to_utf8_buffer()) == null, "a page that isn't the track is refused")
	var damaged := bytes.duplicate()
	damaged[damaged.size() / 2] ^= 0xff
	check(MusicThemes.store(track, damaged) == null, "a damaged download is refused (its hash differs)")
	check(MusicThemes.store(track, bytes) != null, "the published bytes are accepted")
	var file := "%s/%s.%s.ogg" % [CACHE, track, MusicThemes.version(track)]
	check(FileAccess.file_exists(file), "and kept in the cache")
	MusicThemes.clear()
	var stream := MusicThemes.cached_stream(track)
	check(stream is AudioStreamOggVorbis and stream.get_length() > 15.0, "cached bytes load as a stream (%.1f s)" % (stream.get_length() if stream else 0.0))
	MusicThemes.clear()
	_wipe()


func _credits(ui: UIRoot) -> void:
	var lines := ""
	for theme: Dictionary in MusicThemes.credits():
		lines += "\n".join(theme["lines"]) + "\n"
	var doc := FileAccess.get_file_as_string("res://assets/audio/CREDITS.md")
	var missing: Array[String] = []
	for track: String in SoundIndex.THEME_TRACKS:
		var info: Dictionary = SoundIndex.THEME_TRACKS[track]
		if not lines.contains("\"%s\"" % info["title"]) or not doc.contains(str(info["url"])):
			missing.append(track)
		if info["licence"] == "CC BY 4.0" and not lines.contains(str(info["credit"])):
			missing.append(track + " (attribution)")
	check(missing.is_empty(), "every theme track is credited in the game and CREDITS.md%s" % ("" if missing.is_empty() else ": %s" % ", ".join(missing)))
	ui.show_screen("credits", {"back": "settings"})
	var shown := ui.screen("credits").find_children("*", "Label", true, false).any(
		func(l: Label) -> bool: return l.text.contains("Study And Relax") and l.text.contains("By Attribution 4.0"))
	check(shown, "the Credits screen shows them")
	var credits := "\n".join(ui.screen("credits").find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	check(credits.contains("The FreeType Project (www.freetype.org)") and credits.contains("HarfBuzz") and credits.contains("Google Sans Medium")
		and credits.contains("SeregaCthtuf") and not credits.contains("Roboto"),
		"and the engine's third-party notices (FreeType), Google Sans and every game-icons.net author")


## No website: the theme is saved and Classic keeps playing.
func _offline(ui: UIRoot) -> void:
	MusicThemes.url_override = "http://127.0.0.1:9/"  # Nothing listens there.
	Audio.fetch_timeout = 3.0  # (Windows keeps trying to connect until the timeout.)
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(3)
	var before := Audio.music_track()
	check(before.begins_with("menu"), "Settings plays the Classic menu music (%s)" % before)
	var settings := ui.screen("settings")
	_row_button(settings, "jazz").pressed.emit()
	check(MusicThemes.saved() == "jazz" and Audio.music_theme() == "jazz", "picking Jazz Lounge saves it and puts it on")
	check(Audio.music_track() == before, "Classic plays while it downloads")
	var started := Time.get_ticks_msec()
	var failed := await wait_until(func() -> bool: return Audio._fetch_failed.has("jazz_study_and_relax"), 10.0)
	check(failed, "offline, the download fails (after %.1f s)" % ((Time.get_ticks_msec() - started) / 1000.0))
	Audio.fetch_timeout = 30.0
	await frames(3)
	check(Audio.music_track() == before, "and Classic keeps playing (%s)" % Audio.music_track())
	check(DirAccess.get_files_at(CACHE).is_empty() if DirAccess.dir_exists_absolute(CACHE) else true, "nothing is cached")


## A website (a little server in this test): the track arrives, crossfades in, and the rest of the
## theme follows.
func _download(ui: UIRoot) -> void:
	var port := _listen()
	check(port > 0, "the test server listens (port %d)" % port)
	MusicThemes.url_override = "http://127.0.0.1:%d/" % port
	var settings := ui.screen("settings")
	_row_button(settings, "lofi").pressed.emit()
	check(MusicThemes.saved() == "lofi", "picking Lo-fi Chill saves it")
	check(Audio.music_track().begins_with("menu"), "Classic plays until the track arrives")
	var arrived := await wait_until(func() -> bool: return Audio.music_track() == "lofi_laundry_on_the_wire", 15.0)
	check(arrived, "the calm track downloads and plays (%s)" % Audio.music_track())
	var player: AudioStreamPlayer = Audio._music[0]
	check(player.playing and player.stream is AudioStreamOggVorbis and (player.stream as AudioStreamOggVorbis).loop, "it loops")
	check(_served.has("lofi_laundry_on_the_wire.ogg"), "fetched from the website's music folder")
	var all := await wait_until(func() -> bool: return MusicThemes.tracks("lofi").all(func(t: String) -> bool: return _served.has(t + ".ogg")), 20.0)
	check(all, "then the theme's match tracks follow, one at a time (%s)" % ", ".join(_served))
	var rows: Dictionary = settings.get("_music_rows")
	check((rows["lofi"]["check"] as Control).modulate.a > 0.9 and (rows["jazz"]["check"] as Control).modulate.a < 0.1, "Settings ticks Lo-fi Chill")
	Audio.music("match")
	await frames(2)
	check(Audio.music_track() in MusicThemes.get_theme("lofi")["match"], "a match plays a Lo-fi match track (%s)" % Audio.music_track())
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(2)


func _preview(ui: UIRoot) -> void:
	var settings := ui.screen("settings")
	var rows: Dictionary = settings.get("_music_rows")
	(rows["chiptune"]["play"] as Button).pressed.emit()
	check(Audio.previewing() == "chiptune", "the preview button previews Chiptune")
	var playing := await wait_until(func() -> bool: return Audio.music_track() == "chiptune_stage_select", 15.0)
	check(playing, "its calm track plays (%s)" % Audio.music_track())
	check((rows["chiptune"]["glyph"] as Control).get("mode") == "stop", "and its button turns to Stop")
	check(MusicThemes.saved() == "lofi", "previewing doesn't change the choice")
	(rows["chiptune"]["play"] as Button).pressed.emit()
	await frames(2)
	check(Audio.previewing() == "" and Audio.music_track() == "lofi_laundry_on_the_wire", "Stop goes back to the theme in use")
	(rows["space"]["play"] as Button).pressed.emit()
	ui.show_screen("dashboard")
	await frames(2)
	check(Audio.previewing() == "", "leaving Settings ends a preview")


func _row_button(settings: Node, id: String) -> Button:
	var rows: Dictionary = settings.get("_music_rows")
	return (rows[id]["panel"] as Node).get_child(0) as Button


# --- A tiny web server for the music folder ----------------------------------------------------

func _listen() -> int:
	_server = TCPServer.new()
	for port in range(47310, 47330):
		if _server.listen(port, "127.0.0.1") == OK:
			return port
	return 0


func _process(_delta: float) -> void:
	if _server == null:
		return
	while _server.is_connection_available():
		var client := _server.take_connection()
		_clients.append(client)
		_incoming[client] = ""
	for client: StreamPeerTCP in _clients.duplicate():
		client.poll()
		if client.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_clients.erase(client)
			continue
		if _outgoing.has(client):
			var job: Array = _outgoing[client]
			var data: PackedByteArray = job[0]
			var sent: int = job[1]
			var result: Array = client.put_partial_data(data.slice(sent, sent + 65536))
			job[1] = sent + int(result[1])
			if job[1] >= data.size():
				_outgoing.erase(client)
			continue
		var available := client.get_available_bytes()
		if available > 0:
			_incoming[client] = str(_incoming[client]) + client.get_utf8_string(available)
		var request := str(_incoming[client])
		if request.contains("\r\n\r\n"):
			var path := request.get_slice(" ", 1).get_slice("?", 0).trim_prefix("/")
			var file := _web_dir.path_join(path)
			var body := FileAccess.get_file_as_bytes(file) if path.ends_with(".ogg") and FileAccess.file_exists(file) else PackedByteArray()
			var status := "200 OK" if not body.is_empty() else "404 Not Found"
			var head := "HTTP/1.1 %s\r\nContent-Type: audio/ogg\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [status, body.size()]
			_outgoing[client] = [head.to_utf8_buffer() + body, 0]
			_incoming[client] = ""
			if not body.is_empty():
				_served.append(path)


func _wipe() -> void:
	if DirAccess.dir_exists_absolute(CACHE):
		for file in DirAccess.get_files_at(CACHE):
			DirAccess.remove_absolute(CACHE.path_join(file))
