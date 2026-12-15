extends "res://tests/EconomyShots.gd"
## Every dialog, sheet and popup one after another, with fake data, for checking that each fits the
## screen (landscape phones above all): Settings (top and Music), the language picker, the daily reward, share, Invite a
## friend's link, hometown, guild charter, a shop item, DMs with the
## GIF and emoji pickers, notifications, a player card and its report form, the level-up moment,
## log out, Quick Match, a powerup card, a locked room, the match's leave / resign / Simple view /
## taunts / rules / game over / recap / cancelled cards, match chat, Invite a friend, Boot Camp's
## graduation, and the Boot Camp, How to Play, rank chart, Credits, awards, title, login, sign up from a
## friend's link, Play vs AI
## and Host Match pages and dialogs. No server needed. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 844x340 res://tests/ModalShots.tscn -- --out=<dir> --device=phone_landscape --audit
## Files are prefixed with the window size. --only=<prefix> renders a subset. --audit prints
## OVERFLOW / TOO WIDE (LayoutAudit.report), DIALOG SCROLLS / DIALOG EDGE (LayoutAudit.dialogs) and,
## on phones, FOLD: a button only scrolling reaches (TextAudit).

const TextAudit := preload("res://tests/TextAudit.gd")

const FRIEND := {"id": 7, "username": "maria_clara", "rank_tier": 9, "avatar_url": "fake/avatar/1.png", "status": "online"}

var _audit := false
var _problems := 0


func _ready() -> void:
	_out = "user://screenshots/modals"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg == "--audit":
			_audit = true
	DirAccess.make_dir_recursive_absolute(_out)
	Social.auto_connect = false
	RateApp.test_android = true  # Settings as the Android app has it (Rate the game).
	await boot()
	var window := DisplayServer.window_get_size()
	_prefix = "%dx%d_" % [window.x, window.y]
	var ui: UIRoot = main.get_node("UI")
	print("UiScale: %s x%.3f, window %s, UI %s, safe area %s" % [UiScale.kind, UiScale.factor, window, get_viewport().get_visible_rect().size, SafeArea.rect(self)])

	ApiManager.base_url = "http://127.0.0.1:9"
	ApiManager.token = "fake-token"
	ApiManager.user = {"id": ME, "username": "KapitanTikbalang", "credits": 4850}
	_fake_pictures()
	_profile = _fake_profile()
	Profile.mock = _mock
	Profile._set_data(_profile.duplicate(true), true)
	Profile.tiers = _fake_tiers()
	Economy.mock = _economy
	_daily = _fake_daily(false)
	_missions = _fake_missions()
	ServerConfig.values["dashboard_theme"] = "classic"
	ServerConfig.values["season"] = null
	ServerConfig.values["maintenance_message"] = ""
	ServerConfig.values["shop_test_mode"] = false

	await _menus(ui)
	await _social(ui)
	await _pages(ui)
	await _match(ui)
	await _guest(ui)

	ApiManager.token = ""
	ApiManager.user = {}
	print("\n%d screenshots in %s, %d dialog problems" % [_shots, ProjectSettings.globalize_path(_out), _problems])
	finish()


## Home-screen dialogs.
func _menus(ui: UIRoot) -> void:
	if _wanted("01_settings"):
		ui.show_screen("settings", {"back": "dashboard"})
		await _shot("01_settings", 1.0)
		var settings: Screen = ui.screen("settings")
		if settings.get("_tabbed"):  # Landscape phones: the Sound and More tabs.
			settings.call("_show_tab", "sound")
			await _shot("01b_settings_music", 0.5)
			settings.call("_show_tab", "more")
			await _shot("01c_settings_more", 0.5)
			settings.call("_show_tab", "game")
		else:
			var page: Dictionary = settings.get("_page")
			var scroll := page["scroll"] as ScrollContainer
			scroll.scroll_vertical = 100000
			await _shot("01b_settings_music", 0.5)
			scroll.scroll_vertical = 0
	if _wanted("01d_legal"):  # The privacy policy, read in the game (as the website's page parses).
		var cache := "user://legal_privacy.json"
		var kept := FileAccess.get_file_as_string(cache)
		FileAccess.open(cache, FileAccess.WRITE).store_string(FileAccess.get_file_as_string("res://tests/fixtures/legal_privacy.json"))
		ui.show_screen("legal", {"page": "privacy", "back": "settings"})
		await _shot("01d_legal", 1.0)
		var legal_page: Dictionary = ui.screen("legal").get("_page")
		(legal_page["scroll"] as ScrollContainer).scroll_vertical = 700
		await _shot("01e_legal_lists", 0.5)
		if kept != "":
			FileAccess.open(cache, FileAccess.WRITE).store_string(kept)
		else:
			DirAccess.remove_absolute(cache)
	if _wanted("01f_rate"):
		RatePrompt.open(ui)
		await _shot("01f_rate", 0.8)
		ui.close_dialog()
	if _wanted("01g_language"):  # Settings → Language.
		LanguageSheet.open(ui)
		await _shot("01g_language", 0.8)
		ui.close_dialog()

	ui.show_screen("dashboard")
	await frames(3)
	ui.close_dialog()  # The daily calendar pops up by itself; the steps below open their own.
	if _wanted("02_daily"):
		_daily = _fake_daily(false)
		await Economy.refresh_daily()
		DailyRewardPopup.open(ui)
		await _shot("02_daily", 0.9)
		var claim := _find_button(ui, "Claim reward")
		if claim:
			claim.pressed.emit()
		await _shot("02b_daily_claimed", 1.4)
		ui.close_dialog()
	if _wanted("04_share"):
		ShareSheet.open(ui)
		await _shot("04_share", 0.8)
		ui.close_dialog()
	if _wanted("04b_share_game"):  # Settings → Share the game.
		ShareSheet.open(ui, true)
		await _shot("04b_share_game", 0.8)
		ui.close_dialog()
	if _wanted("04c_quick_invite"):
		var until := Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) + 1800) + "Z"
		QuickInviteSheet.open(ui, {"url": Share.URL + "?room=4821&code=pV3xQ9kLm2ZtR8wY1aBcD4eF", "data": {"expires_at": until}})
		await _shot("04c_quick_invite", 0.8)
		ui.close_dialog()
	if _wanted("05_hometown"):
		LocationPicker.open(ui)
		await _shot("05_hometown", 1.0)
		# The browser's toolbar shows while it's open (the screen gets 50 px shorter): it still fits.
		var window := get_window().size
		get_window().size = window - Vector2i(0, 50)
		await _shot("05b_hometown_toolbar", 0.8)
		get_window().size = window
		await frames(5)
		ui.close_dialog()
	if _wanted("06_guild_create"):
		var major := _profile.duplicate(true)
		major["guild"] = null
		Profile._set_data(major, true)
		ui.show_screen("guilds")
		await frames(3)
		ui.screen("guilds").call("_open_create")
		await _shot("06_guild_create", 0.9)
		ui.close_dialog()
		Profile._set_data(_profile.duplicate(true), true)
	if _wanted("07_shop"):
		ui.show_screen("shop")
		await frames(5)
		var shop: Screen = ui.screen("shop")
		shop.call("_switch", "shape")
		shop.call("_open_sheet", "shape", "shape_wish_orb")
		await _shot("07_shop_sheet", 1.2)
		shop.call("_open_sheet", "ui_theme", "neon")
		await _shot("07b_shop_sheet_theme", 1.0)
		shop.call("_close_sheet")
	if _wanted("11_promotion"):
		ui.show_screen("dashboard")
		await frames(3)
		ui.close_dialog()
		ui.screen("dashboard").call("_celebrate", 6)
		await _shot("11_promotion", 1.4)
		ui.close_dialog()
	if _wanted("12_logout"):
		ui.show_screen("dashboard")
		await frames(3)
		ui.close_dialog()
		ui.screen("dashboard").call("_confirm_logout")
		await _shot("12_logout_confirm", 0.6)
		ui.close_dialog()
	if _wanted("13_quick_match") and ui.has_screen("lobby"):
		ui.show_screen("lobby")
		await frames(3)
		ui.screen("lobby").call("_who_to_face")
		await _shot("13_quick_match", 0.9)
		ui.close_dialog()
	if _wanted("14_powerup") and ui.has_screen("powerups"):
		ui.show_screen("powerups")
		await frames(3)
		ui.screen("powerups").call("_inspect", PowerupLibrary.DEFAULT_LOADOUT[0])
		await _shot("14_powerup_card", 1.0)
		ui.close_dialog()
	if _wanted("15_room") and ui.has_screen("rooms"):
		ui.show_screen("rooms")
		await frames(3)
		ui.screen("rooms").call("join_room", {"id": 101, "name": "Friday Night Generals", "has_password": true,
			"powerup_mode": PowerupLibrary.MODE_SELECT})
		await _shot("15_room_password", 0.9)
		ui.close_dialog()


## Friends, messages and notifications.
func _social(ui: UIRoot) -> void:
	Social.friends = {"friends": [FRIEND, {"id": 8, "username": "jose.r", "rank_tier": 2, "status": "in_match"},
		{"id": 9, "username": "Lakan", "rank_tier": 0, "status": "offline"}], "incoming": [], "outgoing": [], "recent": []}
	if _wanted("08_dm"):
		ui.show_screen("dashboard")
		await frames(3)
		ui.close_dialog()
		Social.set("_gifs_enabled", true)
		DmSheet.open(ui, FRIEND)
		await get_tree().create_timer(0.3).timeout
		var sheet := _find_class(ui, "DmSheet") as DmSheet
		if sheet:
			var me := ApiManager.user
			var lines := []
			for i in 9:
				lines.append({"id": "d%d" % i, "user": me if i % 2 else FRIEND, "mine": i % 2 == 1, "kind": "text",
					"body": ["GG! That spy trick was evil 😂", "Rematch tonight? 🔥", "Only if you leave your flag at the back again",
						"Deal. Bring your best formation", "I always do 😎"][i % 5], "created_at": ""})
			(sheet.get("_chat") as ChatView).set_messages(lines)
			(sheet.get("_note") as Control).visible = false
			await _shot("08_dm_sheet", 1.0)
			var gifs: GifPicker = sheet.get("_gifs")
			gifs.set("_loaded_once", true)
			gifs.visible = true
			sheet.call("_fit")
			await _shot("08b_gif_picker", 0.8)
			gifs.visible = false
			(sheet.get("_emoji") as Control).visible = true
			sheet.call("_fit")
			await _shot("08c_emoji_picker", 0.8)
		ui.close_dialog()
	if _wanted("09_notices"):
		_fill_notices()
		NoticeSheet.open(ui)
		await get_tree().create_timer(0.2).timeout
		_fill_notices()  # Opening loads (and fails offline); fill again.
		await _shot("09_notices", 0.9)
		ui.close_dialog()
	if _wanted("10_player_card"):
		var card := PlayerCardSheet.open(ui, FRIEND)
		await get_tree().create_timer(0.3).timeout
		card.set("_relation", "friend")
		card.call("_render_main")
		await _shot("10_player_card", 0.8)
		card.call("_render_report")
		await _shot("10b_player_report", 0.6)
		ui.close_dialog()
	if _wanted("11_support"):
		var sheet := SupportSheet.open(ui)
		await get_tree().create_timer(0.3).timeout
		var answer := {"id": 2, "author": "team", "team_name": "Ana", "created_at": "2026-12-01T09:30:00+00:00",
			"body": "Sorry about that! The Lava Pit arena is unlocked on your account now. Restart the game if it still shows the lock."}
		sheet.set("_tickets", [
			{"id": 12, "category": "purchase", "subject": "My Lava Pit arena did not unlock after paying", "status": "answered", "unread": 1,
				"last_message_at": "2026-12-01T09:30:00+00:00", "messages": [
					{"id": 1, "author": "player", "team_name": null, "created_at": "2026-11-30T10:00:00+00:00",
						"body": "I bought the Lava Pit arena in the shop and Google Play took the money, but it is still locked."}, answer]},
			{"id": 9, "category": "bug", "subject": "Typo in the rules", "status": "closed", "unread": 0, "last_message_at": "2026-11-20T10:00:00+00:00", "messages": []},
			{"id": 5, "category": "idea", "subject": "Please add a 2v2 mode", "status": "open", "unread": 0, "last_message_at": "2026-11-18T10:00:00+00:00", "messages": []}])
		sheet.call("_show_list")
		await _shot("11_support_list", 0.6)
		sheet.call("_show_thread", 12)
		await _shot("11b_support_thread", 0.6)
		sheet.call("_show_new")
		await _shot("11c_support_new", 0.6)
		ui.close_dialog()


## Full pages that read like sheets.
func _pages(ui: UIRoot) -> void:
	for page: Array in [["16_boot_camp", "boot_camp"], ["17_how_to_play", "how_to_play"], ["18_rank_chart", "rank_chart"],
			["19_credits", "credits"], ["20_achievements", "achievements"]]:
		if _wanted(page[0]) and ui.has_screen(page[1]):
			ui.show_screen(page[1], {"back": "dashboard"})
			await _shot(page[0], 1.0)
	if _wanted("21_title"):
		var token := ApiManager.token
		ApiManager.token = ""
		ui.show_screen("title")
		await _shot("21_title", 1.2)
		ui.show_screen("auth", {"next": "lobby"})
		await _shot("21b_login", 0.9)
		ui.show_screen("auth", {"mode": "register", "next": "home", "invite": {"status": "open", "host": FRIEND}})
		await _shot("21c_signup_invite", 0.9)
		ui.show_screen("auth", {"mode": "login", "next": "home"})  # Without an invite again.
		ApiManager.token = token
	if _wanted("22_ai_setup"):
		ui.show_screen("ai_setup")
		await _shot("22_ai_setup", 1.0)
	if _wanted("24_my_board_taunts"):
		ServerConfig.values["shop_test_mode"] = true  # Every taunt owned.
		ui.show_screen("my_board", {"category": "taunt"})
		await _shot("24_my_board_taunts", 1.4)
		ServerConfig.values["shop_test_mode"] = false
	if _wanted("23_host") and ui.has_screen("lobby"):
		ui.show_screen("lobby")
		await frames(3)
		ui.screen("lobby").call("_create_match")
		await _shot("23_host_match", 1.0)
		ui.close_dialog()


## A practice match: the HUD's own dialogs and the end of the game.
func _match(ui: UIRoot) -> void:
	if _only != "" and not _only.begins_with("3"):
		return
	ui.show_screen("dashboard")
	await frames(3)
	ui.close_dialog()
	GameSession.start_practice(SalpakanAI.Difficulty.EASY)
	await frames(12)
	var hud: Screen = ui.screen("hud")
	hud.call("_ask_resign")
	await _shot("30_leave_setup", 0.6)
	ui.close_dialog()
	GameSession.submit_setup(board.get_setup_placements())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board.is_animating())
	hud.call("_ask_leave")
	await _shot("31_quit_confirm", 0.6)
	ui.close_dialog()
	hud.call("_ask_resign")
	await _shot("32_resign_confirm", 0.6)
	ui.close_dialog()
	hud.call("_explain_simple")
	await _shot("33_simple_view", 0.8)
	ui.close_dialog()
	ServerConfig.values["shop_test_mode"] = true  # Every taunt owned: the longest menu.
	hud.call("_toggle_taunt_menu")
	await _shot("34_taunt_menu", 0.6)
	ui.close_dialog()  # The sheet on phones and upright screens,
	(hud.get("_taunt_menu") as Control).visible = false  # the menu under the button elsewhere.
	ServerConfig.values["shop_test_mode"] = false
	var rules := _find_script(hud, "res://ui/hud/RulesHelp.gd")
	if rules:
		rules.call("_open")
		await _shot("35_rules", 0.8)
		ui.close_dialog()
	var coach := _find_script(hud, "res://ui/hud/TutorialCoach.gd")
	if coach:
		coach.call("_celebrate_graduation")
		await _shot("36_graduation", 0.8)
		ui.close_dialog()
	var clashes := []
	for pair: Array in [["G5", "COL", "attacker"], ["SPY", "G5", "attacker"], ["PVT", "SPY", "attacker"], ["MAJ", "MAJ", "both"],
			["CPT", "1LT", "attacker"], ["2LT", "G1", "defender"]]:
		clashes.append({"attacker": {"rank": pair[0], "side": Ranks.WHITE}, "defender": {"rank": pair[1], "side": Ranks.BLACK},
			"outcome": pair[2], "move_number": 4 + clashes.size() * 5})
	GameSession._emit_finished({"winner": GameSession.my_side(), "end_reason": "flag_captured", "pieces": [], "clashes": clashes})
	await _shot("37_game_over", 3.4)
	hud.call("_show_recap")
	await _shot("38_recap", 0.8)
	hud.call("_show_cancelled_card", "setup")
	await _shot("39_cancelled", 0.8)
	ui.close_dialog()
	var chat := _find_script(hud, "res://ui/hud/MatchChat.gd")
	if chat:
		chat.call("_toggle_panel")
		await _shot("40_match_chat", 0.8)
		chat.call("_toggle_panel")
	var share := _find_script(hud, "res://ui/hud/RoomShareWidget.gd")
	if share:
		share.call("_pick_friend")
		await _shot("41_invite_friend", 0.9)
		ui.close_dialog()
	GameSession.leave()


## Free mode (not logged in): Play vs AI's On / Off choice, then the reels revealing the hand.
func _guest(ui: UIRoot) -> void:
	if _only != "" and not _only.begins_with("5"):
		return
	var token := ApiManager.token
	ApiManager.token = ""
	ui.show_screen("ai_setup")
	await frames(3)
	GameOptions.ask(ui, {"title": "Play vs Rookie", "subtitle": "With powerups on, the AI gets 5 random ones too.",
		"confirm": "Start"}, func(_mode: String) -> void: pass)
	await _shot("50_guest_options", 0.9)
	ui.close_dialog()
	GameSession.start_practice(SalpakanAI.Difficulty.EASY, PowerupLibrary.MODE_RANDOM)
	await _shot("51_reels_spinning", 0.75)
	await _shot("51b_reels_landed", 2.4)
	ui.close_dialog()
	GameSession.leave()
	ApiManager.token = token


func _shot(file: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	if _audit:
		var ui: UIRoot = main.get_node("UI")
		LayoutAudit.report(get_tree().root, _prefix + file)
		_problems += LayoutAudit.dialogs(ui, _prefix + file)
		for line: String in TextAudit.check(get_tree().root):
			if line.begins_with("FOLD ") or line.begins_with("ENGLISH "):  # Phones: a button only scrolling reaches; --lang=zz: untranslated.
				print("%s [%s%s]" % [line, _prefix, file])
				_problems += 1
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [_out, _prefix, file])
	_shots += 1
	print("saved ", _prefix, file)


func _fill_notices() -> void:
	var iso := func(seconds: int) -> String:
		return Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) - seconds) + "Z"
	Social.notices = [
		{"id": "a:1", "kind": "announcement", "title": "Halloween & Undas is here!", "pinned": true,
			"body": "Pumpkins, tombstones and friendly ghosts in the shop until November 3. Happy haunting, Generals!",
			"icon": "megaphone", "action": {"type": "announcement"}, "read": false, "at": iso.call(3600 * 26)},
		{"id": "n1", "kind": "dm", "title": "maria_clara", "body": "Rematch tonight? I have a new trick 😈", "icon": "chat",
			"user": FRIEND, "count": 3, "action": {"type": "dm", "user_id": 7}, "read": false, "at": iso.call(120)},
		{"id": "n2", "kind": "invite", "title": "Match invite", "body": "jose.r invited you to a match.", "icon": "swords",
			"user": {"id": 8, "username": "jose.r", "rank_tier": 2}, "read": false, "at": iso.call(600),
			"action": {"type": "invite", "invite_id": 5, "expires_at": iso.call(-300)}},
		{"id": "n3", "kind": "friend_request", "title": "Friend request", "body": "Lakan wants to be your friend.", "icon": "users",
			"user": {"id": 9, "username": "Lakan", "rank_tier": 0}, "read": false, "at": iso.call(1800),
			"action": {"type": "friends", "tab": "requests", "request_id": 3}},
		{"id": "n4", "kind": "level_up", "title": "Level up!", "body": "You're now a Major. See what the next level needs.",
			"icon": "ranks", "action": {"type": "screen", "screen": "ranks"}, "read": true, "at": iso.call(3600 * 30)},
	]
	Social.notices_unread = 4
	Social.notices_next_page = 2
	Social.notifications_changed.emit()


func _find_class(root: Node, cls: String) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == cls and not node.is_queued_for_deletion():
			return node
	return null


func _find_script(root: Node, path: String) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		if node.get_script() and (node.get_script() as Script).resource_path == path:
			return node
	return null
