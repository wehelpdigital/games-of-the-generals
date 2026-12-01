extends "res://tests/ModalShots.gd"
## Every interface theme (UiThemes) on the screens players see most, with fake data and no server,
## for checking that each theme's fonts fit (landscape phones above all): the title, login with
## Continue with Google, home (with a season on) and its cards in their dialogs (missions, invite
## friends, Boot Camp: a landscape phone's top bar icons open them), the daily reward, Play vs AI and its options, the shop's grid and an
## item sheet, My Board (and its locker filling the screen), Settings, Powerups and the profile (pages: dialogs over the home), the match HUD in setup (online with its clock: arranging, the last
## seconds, ready and waiting) and in play (powerup hand), the taunt menu, a confirm dialog and game
## over. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 844x390 res://tests/ThemeSweepShots.tscn -- --out=<dir> --device=phone_landscape
## Shots go to <out>/<theme>/<NN_screen>.png. --themes=a,b picks themes; --only=<shot prefix>
## renders a subset; --size=WxH resizes the window first (for headless audits at other phone sizes).
## Each shot runs TextAudit (text cut, clipped or overlapping) and LayoutAudit
## (off the side of the screen, dialogs that don't fit); the problems go to <out>/<theme>/issues.txt
## and the output ("ISSUE [theme/shot] ..."). Headless, it audits without images.


var _themes: Array = UiThemes.ORDER
var _theme := ""
var _issues: Array[String] = []
var _total := 0


func _ready() -> void:
	_out = "user://screenshots/theme_sweep"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--themes="):
			_themes = Array(arg.trim_prefix("--themes=").split(","))
	Social.auto_connect = false
	GoogleSignIn.test_web = true
	await boot()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):  # Headless runs too: --size=667x375.
			var wh := arg.trim_prefix("--size=").split("x")
			get_window().size = Vector2i(int(wh[0]), int(wh[1]))
			await frames(5)
	var ui: UIRoot = main.get_node("UI")
	var window := DisplayServer.window_get_size()
	print("UiScale: %s x%.3f, window %s, UI %s, safe area %s" % [UiScale.kind, UiScale.factor, window, get_viewport().get_visible_rect().size, SafeArea.rect(self)])

	ApiManager.base_url = "http://127.0.0.1:9"
	var ends := Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) + 9 * 86400) + "Z"
	var season := {"slug": "christmas", "name": "Christmas", "ends_at": ends,
		"description": "Snowy arenas, gift-wrapped chips and jingle-bell taunts."}
	ApiManager.mock = func(_method: int, path: String, _body: Variant) -> Dictionary:
		if path == "/api/config":
			return {"ok": true, "status": 200, "data": {"google_login": true, "season": season, "maintenance_message": ""}, "error": ""}
		return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}
	_fake_pictures()
	_profile = _fake_profile()
	Profile.mock = _mock
	Profile.tiers = _fake_tiers()
	Economy.mock = _economy
	_missions = _fake_missions()
	ServerConfig.values["dashboard_theme"] = "classic"
	ServerConfig.values["season"] = season
	ServerConfig.values["maintenance_message"] = ""
	ServerConfig.values["shop_test_mode"] = true  # Everything owned: full grids, the longest taunt menu.
	ServerConfig.values["google_login"] = true

	for id: String in _themes:
		if not UiThemes.has(id):
			print("unknown theme ", id)
			continue
		_theme = id
		_issues = []
		DirAccess.make_dir_recursive_absolute("%s/%s" % [_out, id])
		ui.apply_ui_theme(id, false)
		await _sweep(ui)
		var file := FileAccess.open("%s/%s/issues.txt" % [_out, id], FileAccess.WRITE)
		file.store_string("\n".join(_issues) + "\n")
		print("THEME %s: %d issues" % [id, _issues.size()])
		_total += _issues.size()

	_log_out()
	ui.apply_ui_theme(UiThemes.DEFAULT, false)
	ApiManager.mock = Callable()
	GoogleSignIn.test_web = false
	print("\n%d screenshots in %s, %d issues" % [_shots, ProjectSettings.globalize_path(_out), _total])
	finish()


func _sweep(ui: UIRoot) -> void:
	_log_out()
	if _wanted("01_title"):
		ui.show_screen("title")
		await _snap("01_title", 1.2)
	if _wanted("02_login"):
		ui.show_screen("auth", {"next": "home", "mode": "login"})
		await _snap("02_login", 0.9)

	_log_in()
	ui.show_screen("dashboard")
	await frames(3)
	ui.close_dialog()  # The daily calendar pops up by itself; it gets its own shot.
	if _wanted("03_home"):
		await _snap("03_home", 1.2)
	var dashboard: Screen = ui.screen("dashboard")
	for card: Array in [["03a_missions", "res://ui/dashboard/MissionsPanel.gd", 540.0],
			["03b_invite", "res://ui/dashboard/SharePanel.gd", 520.0],
			["03d_boot_camp", "res://ui/widgets/BootCampCard.gd", 480.0]]:
		if _wanted(card[0]):
			dashboard.call("_open_card", load(card[1]), card[2])
			await _snap(card[0], 1.0)
			ui.close_dialog()
	if _wanted("04_daily"):
		_daily = _fake_daily(false)
		await Economy.refresh_daily()
		DailyRewardPopup.open(ui)
		await _snap("04_daily", 0.9)
		ui.close_dialog()
	if _wanted("05_ai_setup"):
		ui.show_screen("ai_setup")
		await _snap("05_ai_setup", 1.0)
	if _wanted("06_ai_options"):
		ui.show_screen("ai_setup")
		await frames(3)
		GameOptions.ask(ui, {"title": "Play vs Rookie", "subtitle": "With powerups on, the AI gets 5 random ones too.",
			"confirm": "Start"}, func(_mode: String) -> void: pass)
		await _snap("06_ai_options", 0.9)
		ui.close_dialog()
	if _wanted("07_shop") or _wanted("08_shop_sheet"):
		ui.show_screen("shop")
		await _snap("07_shop", 1.3)
		var shop: Screen = ui.screen("shop")
		shop.call("_switch", "shape")
		await frames(3)
		shop.call("_open_sheet", "shape", "shape_wish_orb")
		await _snap("08_shop_sheet", 1.1)
		shop.call("_close_sheet")
	if _wanted("09_my_board") or _wanted("09b_my_board_big"):
		ui.show_screen("my_board")
		await _snap("09_my_board", 1.3)
		ui.screen("my_board").call("_toggle_maximized")  # The locker's expand button: it fills the screen.
		await _snap("09b_my_board_big", 1.0)
		ui.screen("my_board").call("_toggle_maximized")
	if _wanted("10_settings"):
		ui.show_screen("settings", {"back": "dashboard"})
		await _snap("10_settings", 0.9)
	# Pages open as dialogs over the home (ProfileUi.page): Powerups, and the profile with the
	# levels, missions and achievements a landscape phone's top bar leaves to it.
	for page: Array in [["10b_powerups", "powerups"], ["10c_profile", "profile"]]:
		if _wanted(page[0]) and ui.has_screen(page[1]):
			ui.show_screen("dashboard")
			await frames(3)
			ui.close_dialog()
			ui.show_screen(page[1])
			await _snap(page[0], 1.0)
	if _only == "" or _only.begins_with("1"):
		await _match(ui)


## An online setup with its clock (arranging, the last seconds, ready and waiting), then a practice
## match with the player's powerup hand: setup, play, the taunt menu, leaving and the end.
func _match(ui: UIRoot) -> void:
	ui.show_screen("dashboard")
	await frames(3)
	ui.close_dialog()
	for shot: Array in [["11a_setup_clock", 55.0, false], ["11b_setup_clock_urgent", 8.0, false], ["11c_setup_waiting", 23.0, true]]:
		if _wanted(shot[0]):
			await _online_setup(shot[1], shot[2])
			await _snap(shot[0], 1.0)
	GameSession.leave()
	GameSession.start_practice(SalpakanAI.Difficulty.EASY, PowerupLibrary.MODE_SELECT)
	await frames(12)
	ui.close_dialog()  # Anything the match opens with.
	await _snap("11_hud_setup", 1.0)
	GameSession.submit_setup(board.get_setup_placements())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board.is_animating())
	await _snap("12_hud_play", 1.0)
	var hud: Screen = ui.screen("hud")
	hud.call("_toggle_taunt_menu")
	await _snap("13_taunts", 0.6)
	ui.close_dialog()  # The sheet on phones and upright screens,
	(hud.get("_taunt_menu") as Control).visible = false  # the menu under the button elsewhere.
	hud.call("_ask_leave")
	await _snap("14_confirm", 0.6)
	ui.close_dialog()
	var clashes := []
	for pair: Array in [["G5", "COL", "attacker"], ["SPY", "G5", "attacker"], ["PVT", "SPY", "attacker"], ["MAJ", "MAJ", "both"]]:
		clashes.append({"attacker": {"rank": pair[0], "side": Ranks.WHITE}, "defender": {"rank": pair[1], "side": Ranks.BLACK},
			"outcome": pair[2], "move_number": 4 + clashes.size() * 5})
	GameSession._emit_finished({"winner": GameSession.my_side(), "end_reason": "flag_captured", "pieces": [], "clashes": clashes})
	await _snap("15_game_over", 4.0)
	ui.close_dialog()
	GameSession.leave()
	ui.back_to_menu()
	await frames(3)


## An online match in setup as the server's view leaves it, its clock `left` seconds from running out;
## `ready`: the player's army is in and they wait for the opponent.
func _online_setup(left: float, ready: bool) -> void:
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var pieces: Array = []
	if ready:
		var formation := Ranks.random_formation(Ranks.WHITE)
		for i in formation.size():
			pieces.append({"id": "mine_%d" % i, "side": "white", "rank": formation[i]["rank"], "x": formation[i]["x"], "y": formation[i]["y"]})
	GameSession.leave()
	GameSession.kind = GameSession.Kind.ONLINE
	GameSession.call("_load_view", {
		"id": 900 + int(left), "status": "setup", "your_side": "white", "turn": null, "move_number": 0, "version": 3,
		"players": {"white": {"id": ME, "username": "kapitan", "rank_tier": 5},
			"black": {"id": 99, "username": "maria_clara", "rank_tier": 6}},
		"pieces": pieces, "setup_ready": {"white": ready, "black": false}, "powerup_mode": "select",
		"timer": {"turn": null, "deadline_ms": null, "seconds": null, "paused": false, "setup_deadline_ms": now_ms + int(left * 1000.0),
			"setup_seconds": 90, "server_time_ms": now_ms},
	})
	await frames(3)


func _snap(file: String, wait := 0.6) -> void:
	if not _wanted(file):
		return
	await get_tree().create_timer(wait).timeout
	var tag := "%s/%s" % [_theme, file]
	for line in TextAudit.check(get_tree().root):
		_issue(tag, line)
	var ui: UIRoot = main.get_node("UI")
	var before := _issues.size()
	LayoutAudit.dialogs(ui, tag)  # Prints its own lines.
	var view := SafeArea.size(self)
	var wide: Array[String] = []
	LayoutAudit._walk(get_tree().root, view, wide)
	for line in wide:
		_issue(tag, "OFFSIDE " + line)
	if _issues.size() == before:
		pass
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s/%s.png" % [_out, _theme, file])
	_shots += 1


func _issue(tag: String, line: String) -> void:
	_issues.append("%s  %s" % [tag.get_file(), line])
	print("ISSUE [%s] %s" % [tag, line])


func _log_in() -> void:
	ApiManager.token = "fake-token"
	ApiManager.user = {"id": ME, "username": "KapitanTikbalang", "credits": 4850}
	Profile._set_data(_profile.duplicate(true), true)


func _log_out() -> void:
	ApiManager.token = ""
	ApiManager.user = {}
