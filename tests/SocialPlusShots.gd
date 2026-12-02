extends SmokeTestBase
## Screenshots of the newer social features with fake data, at any screen size: the Quick Match
## bracket picker, the lobby and rooms lists with players' levels, the widen-search offer, and
## (when present) the GIF picker, a GIF in chat and a DM sheet. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/SocialPlusShots.tscn -- --out=<dir> [--audit]
## Phones: --resolution 390x844 -- --device=phone_portrait; also try 844x390, 820x1180, 1920x1080.
## Files are prefixed with the resolution, e.g. 390x844_01_bracket.png.
## GIF shots need GIFs served over HTTP: --gifs=http://127.0.0.1:8092/a.gif,http://.../b.gif
## (any small GIFs, e.g. `php -S 127.0.0.1:8092 -t <folder>`); without it they're skipped.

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
var _gif_urls: PackedStringArray = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--audit":
			_audit = true
		elif arg.begins_with("--gifs="):
			_gif_urls = arg.trim_prefix("--gifs=").split(",", false)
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
	lobby.call("_show_matches", [])
	await _shot("01a_lobby_none_open", 0.8)
	check(not (lobby.get("_right") as Control).visible, "no open matches: the lobby doesn't show an empty list")
	lobby.call("_show_matches", LOBBY)
	await _shot("01_lobby_levels", 0.8)
	check((lobby.get("_right") as Control).visible, "open matches show as a list")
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
	rooms.call("show_rooms", [])
	await _shot("03a_rooms_none_open", 0.8)
	check(not (rooms.get("_right") as Control).visible, "no open rooms: no empty list either")
	rooms.call("show_rooms", ROOMS)
	await _shot("03_rooms_levels", 0.8)

	# The widen-search offer while waiting in a bracketed quick match.
	Social.toasts.show_offer({"key": "widen", "user": ApiManager.user, "seconds": 60,
		"title": "Find a match faster? Widen the search from Generals to any level.",
		"accept_text": "Widen", "decline_text": "Keep waiting"})
	await _shot("04_widen_offer", 0.7)
	Social.toasts.dismiss("widen")

	await _extra_shots(ui)
	await _friends_shots(ui)
	finish()


## Friends (with unread DMs), a friend's player card and Ranked.
func _friends_shots(ui: UIRoot) -> void:
	var friends := [
		{"id": 7, "username": "maria_clara", "rank_tier": 9, "avatar_url": null, "status": "online"},
		{"id": 8, "username": "jose.r", "rank_tier": 2, "avatar_url": null, "status": "in_match"},
		{"id": 9, "username": "Lakan", "rank_tier": 0, "avatar_url": null, "status": "offline", "last_seen_at": ""},
		{"id": 11, "username": "Datu_Puti", "rank_tier": 6, "avatar_url": null, "status": "online"},
	]
	ui.show_screen("friends")
	Social.friends = {"friends": friends, "incoming": [], "outgoing": [], "recent": []}
	Social.dm_unread = {7: 2}
	var screen: Screen = ui.screen("friends")
	screen.call("_switch", "friends")
	await _shot("08_friends", 0.9)
	var card := PlayerCardSheet.open(ui, friends[0])
	await get_tree().create_timer(0.3).timeout
	card.set("_relation", "friend")
	card.call("_render_main")
	await _shot("09_player_card", 0.8)
	ui.close_dialog()
	ui.show_screen("ranked")
	await _shot("10_ranked", 0.9)
	var ranked: Screen = ui.screen("ranked")
	ranked.set("_waited", 52.0)
	ranked.call("_set_searching", true)
	await _shot("11_ranked_searching", 0.9)
	ranked.call("_set_searching", false)


## The DM sheet (with a GIF line), the GIF picker and a GIF in the global chat.
func _extra_shots(ui: UIRoot) -> void:
	Social.set("_gifs_enabled", not _gif_urls.is_empty())  # Shows the GIF buttons.
	var friend := {"id": 7, "username": "maria_clara", "rank_tier": 9, "avatar_url": null}
	var me := ApiManager.user
	var messages := [
		{"id": "d1", "user": friend, "kind": "text", "body": "GG! That spy trick was evil 😂", "created_at": ""},
		{"id": "d2", "user": me, "mine": true, "kind": "text", "body": "Rematch tonight? 🔥", "created_at": ""},
	]
	if not _gif_urls.is_empty():
		messages.append({"id": "d3", "user": friend, "kind": "gif", "body": "GIF: Happy dance", "created_at": "",
			"gif": {"id": "a", "url": _gif_urls[0], "width": 100, "height": 56, "title": "Happy dance"}})
	ui.show_screen("friends")
	DmSheet.open(ui, friend)
	await get_tree().create_timer(0.4).timeout
	var sheet := _find(ui, "DmSheet") as DmSheet
	check(sheet != null, "the DM sheet opens")
	if sheet:
		(sheet.get("_chat") as ChatView).set_messages(messages)
		(sheet.get("_note") as Control).visible = false
		await _shot("05_dm_sheet", 1.6)
		if not _gif_urls.is_empty():
			var picker: GifPicker = sheet.get("_gifs")
			picker.set("_loaded_once", true)  # No search request: fill it with the test GIFs.
			picker.visible = true
			sheet.call("_fit")
			var grid: GridContainer = picker.get("_grid")
			for i in 6:
				grid.add_child(picker.call("_tile", {"id": str(i), "url": _gif_urls[i % _gif_urls.size()],
					"still": _gif_urls[i % _gif_urls.size()], "width": 100, "height": 75, "title": "GIF %d" % i}))
			(picker.get("_note") as Control).visible = false
			await _shot("06_gif_picker", 1.6)
	ui.close_dialog()
	# A GIF line in the global chat, as the home shows it.
	if not _gif_urls.is_empty():
		var layer := CanvasLayer.new()
		layer.layer = 5
		add_child(layer)
		var holder := Control.new()
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.theme = AppTheme.get_theme()
		layer.add_child(holder)
		var panel := GlobalChatPanel.new()
		var width := minf(420.0, get_viewport().get_visible_rect().size.x - 20.0)
		panel.custom_minimum_size = Vector2(width, 560)
		holder.add_child(AppTheme.centered(panel, width))
		var view: ChatView = panel.get("_chat")
		view.add_message({"id": 91, "user": friend, "kind": "text", "body": "Who's up for a match? ⚔️", "created_at": ""})
		view.add_message({"id": 92, "user": {"id": 8, "username": "jose.r", "rank_tier": 2}, "kind": "gif", "body": "GIF",
			"created_at": "", "gif": {"id": "b", "url": _gif_urls[min(1, _gif_urls.size() - 1)], "width": 100, "height": 58}})
		await _shot("07_gif_in_chat", 1.8)
		layer.queue_free()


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
