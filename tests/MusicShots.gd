extends SmokeTestBase
## Settings > Music at any screen size: the theme rows with Classic in use, a theme picked and one
## previewing, and the Credits' music themes and third-party notices. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/MusicShots.tscn -- --out=<dir> [--audit]
## Phones: --resolution 390x844 -- --device=phone_portrait; 844x390 -- --device=phone_landscape.

var _out := "user://music_shots"
var _prefix := ""
var _audit := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--audit":
			_audit = true
	DirAccess.make_dir_recursive_absolute(_out)
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: the tracks come from the build folder.
	Social.auto_connect = false
	var saved := MusicThemes.saved()
	await boot()
	var window := DisplayServer.window_get_size()
	_prefix = "%dx%d_" % [window.x, window.y]
	var ui: UIRoot = main.get_node("UI")
	ui.set_setting("music_theme", "classic")
	Audio.set_music_theme("classic")

	ui.show_screen("settings", {"back": "dashboard"})
	await frames(4)
	var settings := ui.screen("settings")
	await _scroll_to(settings, "MUSIC")
	await _shot("01_settings_music", 1.0)
	var rows: Dictionary = settings.get("_music_rows")
	check(rows.size() == MusicThemes.THEMES.size(), "a row per theme (%d)" % rows.size())
	_report_rows(rows)

	((rows["jazz"]["panel"] as Node).get_child(0) as Button).pressed.emit()
	(rows["chiptune"]["play"] as Button).pressed.emit()
	await frames(4)
	await _scroll_to(settings, "MUSIC")
	await _shot("02_jazz_picked_chiptune_preview", 1.0)
	check(MusicThemes.saved() == "jazz", "the pick is saved")
	check(Audio.previewing() == "chiptune", "Chiptune previews")
	Audio.stop_theme_preview()

	ui.show_screen("credits", {"back": "settings"})
	await frames(4)
	await _scroll_to(ui.screen("credits"), "MUSIC THEMES")
	await _shot("03_credits_music", 0.8)
	await _scroll_to(ui.screen("credits"), "THIRD-PARTY NOTICES")
	await _shot("04_credits_notices", 0.5)

	ui.set_setting("music_theme", saved)
	Audio.set_music_theme(saved)
	finish()


## Scrolls the screen's page so the section headed `heading` is at the top.
func _scroll_to(screen: Node, heading: String) -> void:
	await frames(2)
	for scroll: ScrollContainer in screen.find_children("*", "ScrollContainer", true, false):
		for label: Label in scroll.find_children("*", "Label", true, false):
			if label.text == heading:
				scroll.scroll_vertical = int(label.global_position.y - scroll.get_child(0).global_position.y) - 8
				return


## Rows must fit the page: the name, the mood and the preview button inside the row.
func _report_rows(rows: Dictionary) -> void:
	var bad: Array[String] = []
	for id: String in rows:
		var panel: Control = rows[id]["panel"]
		var play: Control = rows[id]["play"]
		var outer := panel.get_global_rect()
		if not outer.grow(1.0).encloses(play.get_global_rect()) or outer.end.x > get_viewport().get_visible_rect().size.x:
			bad.append(id)
	check(bad.is_empty(), "every row and its preview button fit%s" % ("" if bad.is_empty() else ": %s" % ", ".join(bad)))


func _shot(file: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [_out, _prefix, file])
	if _audit:
		LayoutAudit.report(get_tree().root, _prefix + file)
	print("saved ", _prefix, file)
