extends SmokeTestBase
## Settings > Sound at any screen size: the three pickers (music, sound effects, voices) folded with
## Surprise me in use, then each one open with an option picked and another previewing, and the
## Credits' music themes and third-party notices. Every shot is checked with TextAudit (text cut,
## clipped or overlapping) and every tile's preview button must sit inside its tile, on screen.
## Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/MusicShots.tscn -- --out=<dir> [--themes=a,b] [--audit]
## Phones: --resolution 390x844 -- --device=phone_portrait; 844x390 -- --device=phone_landscape.
## --themes picks interface themes (each gets its own shots, prefixed with its id; --themes=all for
## every one); --audit also runs LayoutAudit. Headless, it only checks (no images): add --size=WxH
## (and --device=...) to check a screen size, e.g. every theme on a phone:
##   godot --headless --path . res://tests/MusicShots.tscn -- --themes=all --size=390x844 --device=phone_portrait

const TextAudit := preload("res://tests/TextAudit.gd")
const KEYS := ["music_theme", SoundPacks.SFX_SETTING, SoundPacks.VOICE_SETTING]

var _out := "user://music_shots"
var _prefix := ""
var _audit := false
var _themes: Array = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--audit":
			_audit = true
		elif arg.begins_with("--themes="):
			_themes = UiThemes.ORDER.duplicate() if arg == "--themes=all" else Array(arg.trim_prefix("--themes=").split(","))
	DirAccess.make_dir_recursive_absolute(_out)
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: the tracks come from the build folder.
	Social.auto_connect = false
	await boot()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):  # Headless runs too.
			var wh := arg.trim_prefix("--size=").split("x")
			get_window().size = Vector2i(int(wh[0]), int(wh[1]))
			await frames(5)
	var window := get_window().size
	var ui: UIRoot = main.get_node("UI")
	var cfg: ConfigFile = ui.get("_settings")
	var saved := {}
	for key: String in KEYS:
		saved[key] = cfg.get_value("ui", key) if cfg.has_section_key("ui", key) else null
	if _themes.is_empty():
		_themes = [AppTheme.theme_id]
	var first := true
	for theme: String in _themes:
		if theme != AppTheme.theme_id:
			ui.apply_ui_theme(theme, false)
			await frames(4)
		_prefix = "%dx%d_%s_" % [window.x, window.y, theme]
		await _sound_section(ui)
		if first:
			await _credits(ui)
			first = false

	for key: String in KEYS:  # Leave this machine's choices as they were.
		if saved[key] != null:
			ui.set_setting(key, saved[key])
		elif cfg.has_section_key("ui", key):
			cfg.erase_section_key("ui", key)
	cfg.save(UIRoot.SETTINGS_FILE)
	Audio.set_music_theme(MusicThemes.saved())
	Audio.set_sound_pack(SoundPacks.saved_sfx())
	Audio.set_voice_pack(SoundPacks.saved_voice())
	if AppTheme.theme_id != UiThemes.DEFAULT:
		ui.apply_ui_theme(UiThemes.DEFAULT, false)
	finish()


func _sound_section(ui: UIRoot) -> void:
	var cfg: ConfigFile = ui.get("_settings")
	for key: String in KEYS:  # A player who never picked: Surprise me everywhere.
		if cfg.has_section_key("ui", key):
			cfg.erase_section_key("ui", key)
	cfg.save(UIRoot.SETTINGS_FILE)
	Audio.set_music_theme(MusicThemes.SURPRISE)
	Audio.set_sound_pack(SoundPacks.SURPRISE)
	Audio.set_voice_pack(SoundPacks.SURPRISE)
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(4)
	var settings := ui.screen("settings")
	var pickers: Dictionary = settings.get("_pickers")
	check(pickers.size() == 3, "three pickers")
	await _scroll_to(settings, "SOUND")
	await _shot("01_sound_folded", 1.0)

	settings.call("_open_picker", "music", 1)
	_pick(pickers, "music", "jazz")
	(pickers["music"]["tiles"]["chiptune"]["play"] as Button).pressed.emit()
	await frames(4)
	await _scroll_to(settings, "MUSIC")
	await _shot("02_music_open", 1.0)
	check(MusicThemes.saved() == "jazz", "the music pick is saved")
	check(Audio.previewing() == "chiptune", "Chiptune previews")
	_report_tiles(pickers["music"]["tiles"], "music")
	Audio.stop_theme_preview()
	settings.call("_open_picker", "music", 0)

	settings.call("_open_picker", "sfx", 1)
	_pick(pickers, "sfx", "farm")
	(pickers["sfx"]["tiles"]["cartoon"]["play"] as Button).pressed.emit()
	await frames(4)
	await _scroll_to(settings, "SOUND EFFECTS")
	await _shot("03_sound_effects_open", 0.4)
	check(SoundPacks.saved_sfx() == "farm", "the sound pack pick is saved")
	_report_tiles(pickers["sfx"]["tiles"], "sound effects")
	Audio.stop_pack_preview()
	settings.call("_open_picker", "sfx", 0)

	settings.call("_open_picker", "voice", 1)
	_pick(pickers, "voice", "duck")
	(pickers["voice"]["tiles"]["robot"]["play"] as Button).pressed.emit()
	await frames(4)
	await _scroll_to(settings, "VOICES")
	await _shot("04_voices_open", 0.4)
	check(SoundPacks.saved_voice() == "duck", "the voice pick is saved")
	_report_tiles(pickers["voice"]["tiles"], "voices")
	Audio.stop_pack_preview()
	settings.call("_open_picker", "voice", 0)


func _credits(ui: UIRoot) -> void:
	ui.show_screen("credits", {"back": "settings"})
	await frames(4)
	await _scroll_to(ui.screen("credits"), "MUSIC THEMES")
	await _shot("05_credits_music", 0.8)
	await _scroll_to(ui.screen("credits"), "SOUND EFFECTS")
	await _shot("06_credits_sounds", 0.5)
	await _scroll_to(ui.screen("credits"), "THIRD-PARTY NOTICES")
	await _shot("07_credits_notices", 0.5)


## The texts of Settings' Sound section (from its heading to the Sound test button), which these
## shots are about; {} on other screens.
func _sound_texts() -> Dictionary:
	var ui: UIRoot = main.get_node("UI")
	if ui.current_name != "settings":
		return {}
	var body: Node = (ui.screen("settings").get("_page") as Dictionary)["body"]
	var texts := {}
	var inside := false
	for child: Node in body.get_children():
		if child is Label and (child as Label).text == "SOUND":
			inside = true
		if not inside:
			continue
		for node: Node in [child] + child.find_children("*", "", true, false):
			if node is Label or node is Button:
				texts[node.get("text")] = true
		if child is Button and (child as Button).text.begins_with("Sound test"):
			break
	return texts


func _pick(pickers: Dictionary, key: String, id: String) -> void:
	((pickers[key]["tiles"][id]["panel"] as Node).get_child(0) as Button).pressed.emit()


## Scrolls the screen's page so the section headed `heading` is at the top.
func _scroll_to(screen: Node, heading: String) -> void:
	await frames(2)
	for scroll: ScrollContainer in screen.find_children("*", "ScrollContainer", true, false):
		for label: Label in scroll.find_children("*", "Label", true, false):
			if label.text == heading:
				scroll.scroll_vertical = int(label.global_position.y - scroll.get_child(0).global_position.y) - 8
				return


## Tiles must fit the page: the preview button inside its tile, the tile on screen.
func _report_tiles(tiles: Dictionary, what: String) -> void:
	var bad: Array[String] = []
	for id: String in tiles:
		var panel: Control = tiles[id]["panel"]
		var play: Control = tiles[id]["play"]
		var outer := panel.get_global_rect()
		if not outer.grow(1.0).encloses(play.get_global_rect()) or outer.end.x > get_viewport().get_visible_rect().size.x:
			bad.append(id)
	check(bad.is_empty(), "every %s tile and its preview button fit%s" % [what, "" if bad.is_empty() else ": %s" % ", ".join(bad)])


func _shot(file: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	if DisplayServer.get_name() != "headless":  # (Headless never draws: check only.)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [_out, _prefix, file])
	var problems: Array[String] = []
	var ours := _sound_texts()
	var quoted := RegEx.create_from_string("\"([^\"]*)\"")
	for line in TextAudit.check(get_tree().root):
		var found := quoted.search(line)
		var mine := ours.is_empty() or (found != null and ours.has(found.get_string(1)))
		print("  %s [%s%s] %s" % ["ISSUE" if mine else "note (not in Sound)", _prefix, file, line])
		if mine:
			problems.append(line)
	check(problems.is_empty(), "%s%s: no text cut, clipped or overlapping" % [_prefix, file])
	if _audit:
		LayoutAudit.report(get_tree().root, _prefix + file)
	print("saved ", _prefix, file)
