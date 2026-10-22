extends SmokeTestBase
## Screenshots of the Commander Pass and the daily free online battles, with a fake play pass (no
## server): the battery in each state (7, 4, 1, 0 left and the pass) big and small, the home's
## Ranked and Quick Match buttons with 5 left, mid-drain, 1, 0 and the pass, the Lobby and Ranked
## cards, the upgrade dialog, the "coming soon" sheet and the in-match toast. Needs a real
## renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/PlayPassShots.tscn -- --out=<dir> [--audit]
## Phones: --resolution 390x844 -- --device=phone_portrait; 844x390 -- --device=phone_landscape.

const ME := {"id": 42, "username": "kapitan", "rank_tier": 5, "xp": 1840, "credits": 2500, "elo": 1288}
const STATES := [[7, false, "7 left"], [4, false, "4 left"], [1, false, "Last one"], [0, false, "Empty"], [7, true, "Commander Pass"]]

var _out := "user://play_pass_shots"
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
	Social.auto_connect = false
	await boot()
	var window := DisplayServer.window_get_size()
	_prefix = "%dx%d_" % [window.x, window.y]
	var ui: UIRoot = main.get_node("UI")
	ApiManager.token = "offline-shots"
	ApiManager.user = ME.duplicate()
	Profile._set_data(ME.duplicate(), true)
	ServerConfig.values["season"] = null
	ServerConfig.values["maintenance_message"] = ""

	_sheet(ui)
	await _shot("01_batteries", 1.0)
	ui.close_dialog()

	ApiManager.apply_play_pass(_pass(5))
	PlayPass.shown_left = 5
	ui.show_screen("dashboard")
	await _shot("02_home_5_left", 1.4)
	for badge: Node in ui.screen("dashboard").find_children("*", "HBoxContainer", true, false):
		if badge is PlayPassBadge:
			var host := (badge as PlayPassBadge).get("_host") as Button
			var narrow_button := host != null and host.size.x < PlayPassBadge.CORNER_BELOW
			check(bool(badge.get("_corner")) == narrow_button, "%s: %s on a %d px button" % [badge.kind, "a corner pill" if narrow_button else "on the face", host.size.x if host else 0])
	ApiManager.apply_play_pass(_pass(4))
	await _shot("03_home_draining", 0.12)
	await get_tree().create_timer(1.2).timeout
	ApiManager.apply_play_pass(_pass(1))
	await _shot("04_home_last_one", 0.9)
	ApiManager.apply_play_pass(_pass(0))
	await _shot("05_home_empty", 0.9)
	ApiManager.apply_play_pass(_pass(0, true))
	await _shot("06_home_unlimited", 0.9)

	ApiManager.apply_play_pass(_pass(4))
	ui.show_screen("lobby")
	await _shot("07_lobby", 1.0)
	ApiManager.apply_play_pass(_pass(2))
	ui.show_screen("ranked")
	await _shot("08_ranked", 1.0)
	ApiManager.apply_play_pass(_pass(0))
	await _shot("09_ranked_empty", 0.8)

	ui.show_screen("dashboard")
	await frames(3)
	ui.screen("dashboard").call("_open_ranked")
	await _shot("10_upgrade", 1.0)
	var dialog := _find(ui, "UpgradeDialog") as UpgradeDialog
	check(dialog != null, "the empty Ranked button opens the upgrade dialog")
	if dialog:
		dialog.upgrade_button.pressed.emit()
	await _shot("11_coming_soon", 1.0)
	check(_find(ui, "CommanderPassSheet") != null, "Upgrade opens the Commander Pass sheet")
	ui.close_dialog()

	ApiManager.apply_play_pass(_pass(5))
	await frames(2)
	PlayPassBadge.toast(Social.get("_toast_layer"), 5, 4, 7)
	await _shot("12_match_toast", 0.9)
	finish()


## A play pass as the server sends it: `left` of 7, recharging in 5h 12m.
static func _pass(left: int, subscribed := false) -> Dictionary:
	var resets := Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) + 5 * 3600 + 12 * 60 + 30) + "Z"
	return {"product": "Commander Pass", "subscribed": subscribed, "until": "2026-12-01T00:00:00Z" if subscribed else null,
		"unlimited": subscribed, "enabled": true, "limit": 7, "used": 7 - left, "left": 7 if subscribed else left,
		"resets_at": resets, "counted": ["ranked", "quick"]}


## Every state side by side: a big and a small battery under its name.
func _sheet(ui: UIRoot) -> void:
	var card := AppTheme.card()
	var box := AppTheme.vbox(14)
	card.add_child(box)
	box.add_child(ProfileUi.heading("Battle energy", 28))
	var narrow := ui.get_viewport().get_visible_rect().size.x < 700.0
	var grid := GridContainer.new()
	grid.columns = 3 if narrow else 5
	grid.add_theme_constant_override("h_separation", 10 if narrow else 18)
	grid.add_theme_constant_override("v_separation", 18)
	box.add_child(grid)
	for state: Array in STATES:
		var column := AppTheme.vbox(8)
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		var name_label := AppTheme.label(state[2], "", 17)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(name_label)
		for battery_size: Vector2 in [Vector2(84, 40) if narrow else Vector2(104, 50), Vector2(46, 23)]:
			var battery := BattleBattery.new(battery_size)
			battery.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			battery.set_state(int(state[0]), 7, bool(state[1]), false)
			column.add_child(battery)
		var strip := PanelContainer.new()
		var style := ProfileUi.box(AppTheme.BLUE, 14, 3)
		style.set_content_margin_all(6)
		strip.add_theme_stylebox_override("panel", style)
		var mini := BattleBattery.new(Vector2(40, 20))
		mini.set_state(int(state[0]), 7, bool(state[1]), false)
		strip.add_child(mini)
		strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(strip)
		grid.add_child(column)
	ProfileUi.overlay(ui, card, 720.0 if not narrow else 420.0)


func _find(root: Node, cls: String) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == cls and not node.is_queued_for_deletion():
			return node
	return null


func _shot(file: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [_out, _prefix, file])
	if _audit:
		LayoutAudit.report(get_tree().root, _prefix + file)
	print("saved ", _prefix, file)
