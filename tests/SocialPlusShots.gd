extends SmokeTestBase
## Screenshots of the newer social features with fake data, at any screen size: the Quick Match
## bracket picker, the lobby and rooms lists with players' levels, the widen-search offer, and
## (when present) the GIF picker, a GIF in chat and a DM sheet. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/SocialPlusShots.tscn -- --out=<dir> [--audit]
## Phones: --resolution 390x844 -- --device=phone_portrait; also try 844x390, 820x1180, 1920x1080.
## Files are prefixed with the resolution, e.g. 390x844_01_bracket.png.

const ME := {"id": 42, "username": "kapitan", "rank_tier": 5, "xp": 1840, "credits": 2500, "elo": 1288}
const ROOMS := [
	{"id": 101, "name": "Friday Night Generals", "has_password": true, "is_yours": false, "created_at": "",
		"host": {"id": 7, "username": "maria_clara", "rank_tier": 9, "avatar_url": null}},
	{"id": 102, "name": "Alcala Barkada", "has_password": false, "is_yours": false, "created_at": "",
		"host": {"id": 8, "username": "jose.r", "rank_tier": 2, "avatar_url": null}},
	{"id": 103, "name": "Kapitan's den", "has_password": true, "is_yours": true, "created_at": "",
		"host": {"id": 42, "username": "kapitan", "rank_tier": 5, "avatar_url": null}},
	{"id": 104, "name": "Newbies welcome!", "has_password": false, "is_yours": false, "created_at": "",
		"host": {"id": 9, "username": "Lakan", "rank_tier": 0, "avatar_url": null}},
]
const LOBBY := [
	{"id": 201, "host": {"id": 7, "username": "maria_clara", "elo": 1510, "rank_tier": 9}, "powerup_mode": "select",
		"bracket": "generals", "created_at": ""},
	{"id": 202, "host": {"id": 8, "username": "jose.r", "elo": 1180, "rank_tier": 2}, "powerup_mode": "random",
		"bracket": "any", "created_at": ""},
	{"id": 203, "host": {"id": 11, "username": "Datu_Puti", "elo": 1302, "rank_tier": 6}, "powerup_mode": "off",
		"bracket": "near", "created_at": ""},
]

var _out := "user://social_plus"
var _prefix := ""
var _audit := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--audit":
			_audit = true
	DirAccess.make_dir_recursive_absolute(_out)
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: requests fail fast.
	await boot()
	var window := DisplayServer.window_get_size()
	_prefix = "%dx%d_" % [window.x, window.y]
	var ui: UIRoot = main.get_node("UI")
	ApiManager.token = "offline-shots"
	ApiManager.user = ME.duplicate()
	Profile._set_data(ME.duplicate(), true)

	# Quick Match: powerup rules plus "Who to face".
	ui.show_screen("lobby")
	var lobby: Screen = ui.screen("lobby")
	lobby.set("_loading", true)  # Keep the offline refresh from wiping the fake list.
	lobby.call("_show_matches", LOBBY)
	await _shot("01_lobby_levels", 0.8)
	ui.set_setting(BracketPicker.SETTING, "senior")
	lobby.call("_quick_match")
	await _shot("02_quick_match_bracket", 0.9)
	var picker := _find(ui, "BracketPicker") as BracketPicker
	check(picker != null, "the Quick Match dialog has the bracket picker")
	if picker:
		check(not (picker.get("_buttons") as Dictionary).has("enlisted"), "brackets below your level aren't offered")
		check(picker.bracket() == "senior", "the last bracket is remembered")
	ui.close_dialog()

	# Rooms with the host's level on every row.
	var rooms: Screen = ui.screen("rooms")
	rooms.set("_loading", true)
	ui.show_screen("rooms")
	rooms.call("show_rooms", ROOMS)
	await _shot("03_rooms_levels", 0.8)

	# The widen-search offer while waiting in a bracketed quick match.
	Social.toasts.show_offer({"key": "widen", "user": ApiManager.user, "seconds": 60,
		"title": "No one in Generals yet. Widen the search to any level?",
		"accept_text": "Widen", "decline_text": "Keep waiting"})
	await _shot("04_widen_offer", 0.7)
	Social.toasts.dismiss("widen")

	await _extra_shots(ui)
	finish()


## GIF picker, GIF chat lines and the DM sheet, once those widgets exist.
func _extra_shots(ui: UIRoot) -> void:
	if ClassDB.class_exists("GifPicker") or ResourceLoader.exists("res://ui/widgets/GifPicker.gd"):
		pass


func _find(root: Node, cls: String) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == cls:
			return node
	return null


func _shot(file: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [_out, _prefix, file])
	if _audit:
		LayoutAudit.report(get_tree().root, _prefix + file)
	print("saved ", _prefix, file)
