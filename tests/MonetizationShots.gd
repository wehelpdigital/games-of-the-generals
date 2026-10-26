extends "res://tests/ModalShots.gd"
## Screenshots of the monetization screens, with fake data and fake Android plugins (StoreFakes), for
## checking they fit (landscape phones above all): the shop's grid, item sheet and Featured Boards in
## the browser (US dollars, "Android app") and in the Android app (Buy with the price), the "Get it
## in the Android app" sheet, test mode's free shop, the powerups binder and the pre-game picker with
## locked cards and credit prices, the game-over card with the No Ads line (Android) and Settings'
## Purchases. No server needed. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 844x390 res://tests/MonetizationShots.tscn -- --out=<dir> --device=phone_landscape --audit
## Files are prefixed with the window size. --only=<prefix> renders a subset; --audit prints
## OVERFLOW / TOO WIDE and DIALOG SCROLLS / DIALOG EDGE.

const Fakes := preload("res://tests/StoreFakes.gd")
const KEPT_FILES := ["user://auth.json", "user://powerups.cfg", "user://loadout.cfg"]

var _kept := {}


func _ready() -> void:
	_out = "user://screenshots/monetization"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg == "--audit":
			_audit = true
	for path: String in KEPT_FILES:
		if FileAccess.file_exists(path):
			_kept[path] = FileAccess.get_file_as_bytes(path)
	DirAccess.make_dir_recursive_absolute(_out)
	Social.auto_connect = false
	Store.auto_restore = false
	await boot()
	var window := DisplayServer.window_get_size()
	_prefix = "%dx%d_" % [window.x, window.y]
	var ui: UIRoot = main.get_node("UI")
	print("UiScale: %s x%.3f, window %s, UI %s" % [UiScale.kind, UiScale.factor, window, get_viewport().get_visible_rect().size])

	ApiManager.base_url = "http://127.0.0.1:9"
	ApiManager.token = "fake-token"
	ApiManager.user = {"id": ME, "username": "KapitanTikbalang", "credits": 4850, "ad_free": false}
	_fake_pictures()
	_profile = _fake_profile()
	Profile.mock = _mock
	Profile._set_data(_profile.duplicate(true), true)
	Profile.tiers = _fake_tiers()
	Economy.mock = _economy
	_daily = _fake_daily(true)
	_missions = _fake_missions()
	ServerConfig.values["dashboard_theme"] = "classic"
	ServerConfig.values["season"] = null
	ServerConfig.values["maintenance_message"] = ""
	ServerConfig.values["shop_test_mode"] = false
	ServerConfig.values["store"] = {"google_play": true, "web": false}
	ServerConfig.values["ads"] = {"enabled": true, "android_interstitial": ""}
	Loadout.set("_server_test_mode", false)
	Loadout.set("_owned", {"arena/candy_land": true, "aura/aura_sea_spray": true})
	Loadout.set("_shop_loaded", true)
	GameSession.powerups.set_owned(["satellite_scan", "counterspell"])

	await _web_shop(ui)
	await _android_shop(ui)
	await _powerups(ui)
	await _game_over(ui)
	await _settings(ui)
	await _test_mode(ui)
	await _themes_tab(ui)

	Ads.reset_for_tests()
	Store.reset_for_tests()
	Loadout.set("_server_test_mode", null)
	Loadout.set("_owned", {})
	ApiManager.token = ""
	ApiManager.user = {}
	for path: String in KEPT_FILES:
		if _kept.has(path):
			FileAccess.open(path, FileAccess.WRITE).store_buffer(_kept[path])
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("\n%d screenshots in %s, %d dialog problems" % [_shots, ProjectSettings.globalize_path(_out), _problems])
	finish()


## The browser: US dollar prices, "Android app" on the Buy buttons, and the sheet saying so.
func _web_shop(ui: UIRoot) -> void:
	if _only != "" and not _only.begins_with("m0"):
		return
	Store.reset_for_tests()
	Store.test_web = true
	ui.show_screen("shop")
	await frames(4)
	var shop: Screen = ui.screen("shop")
	shop.call("_switch", "arena")
	await _shot("m01_shop_web", 1.0)
	shop.call("_open_sheet", "arena", "lava_pit")
	await _shot("m02_sheet_web", 0.9)
	await Store.buy_item(ui, "arena", "lava_pit")  # Opens the "Get it in the Android app" sheet.
	await _shot("m03_android_only", 0.8)
	ui.close_dialog()
	Store.test_web = false


## The Android app: Buy with the price.
func _android_shop(ui: UIRoot) -> void:
	if _only != "" and not _only.begins_with("m0"):
		return
	Store.reset_for_tests()
	Store.test_billing = Fakes.FakeBilling.new()
	Loadout.shop_updated.emit()
	ui.show_screen("shop")
	await frames(4)
	var shop: Screen = ui.screen("shop")
	shop.call("_switch", "arena")
	await _shot("m04_shop_android", 1.0)
	shop.call("_open_sheet", "arena", "lava_pit")
	await _shot("m05_sheet_android", 0.9)
	ui.close_dialog()
	shop.call("_switch", "featured")
	await _shot("m06_featured_android", 1.2)
	var scroll := shop.get("_scroll") as ScrollContainer
	scroll.scroll_vertical = 330
	await _shot("m06b_featured_set_price", 0.8)
	scroll.scroll_vertical = 0


## The binder and the pre-game picker: owned cards, locked ones with their price in credits.
func _powerups(ui: UIRoot) -> void:
	if _only != "" and not _only.begins_with("m07") and not _only.begins_with("m08"):
		return
	ui.show_screen("powerups")
	await frames(4)
	var screen: Screen = ui.screen("powerups")
	await _shot("m07_binder", 1.0)
	var page: Dictionary = screen.get("_page")
	(page["scroll"] as ScrollContainer).scroll_vertical = 520
	await _shot("m07b_binder_cards", 0.6)
	screen.call("_filter_rarity", "locked")
	await frames(2)
	(page["scroll"] as ScrollContainer).scroll_vertical = 520
	await _shot("m07c_binder_to_buy", 0.6)
	(page["scroll"] as ScrollContainer).scroll_vertical = 0
	screen.call("_inspect", _first_locked())
	await _shot("m07d_binder_locked_card", 0.8)
	ui.close_dialog()
	screen.call("_filter_rarity", "any")
	ui.set_setting(GameOptions.SETTING, PowerupLibrary.MODE_SELECT)
	ui.show_screen("ai_setup")
	await frames(3)
	GameOptions.ask(ui, {"title": "Play vs Officer", "confirm": "Start"}, func(_mode: String) -> void: pass)
	await _shot("m08_picker", 0.9)
	var options := _find_class(ui, "GameOptions") as GameOptions
	if options:
		options.call("_toggle_pick", _first_locked())
	await _shot("m08b_picker_buy", 0.6)
	ui.close_dialog()


func _first_locked() -> String:
	for id: String in PowerupLibrary.ids():
		if not GameSession.powerups.owns(id) and PowerupLibrary.rarity(id) == "epic":
			return id
	return ""


## A practice game ends in the Android app: the card (with the No Ads line), then the ad (the fake
## shows nothing on screen).
func _game_over(ui: UIRoot) -> void:
	if _only != "" and not _only.begins_with("m09"):
		return
	var inter := Fakes.FakeInterstitial.new()
	Ads.reset_for_tests()
	Ads.test_android = true
	Ads.test_singletons = {Ads.ADMOB: Fakes.FakeAdMob.new(), Ads.INTERSTITIAL: inter}
	Store.reset_for_tests()
	Store.test_billing = Fakes.FakeBilling.new()
	ui.show_screen("dashboard")
	await frames(3)
	ui.close_dialog()
	GameSession.start_practice(SalpakanAI.Difficulty.EASY, PowerupLibrary.MODE_OFF)
	await frames(12)
	ui.close_dialog()
	GameSession._emit_finished({"winner": GameSession.my_side(), "end_reason": "flag_captured", "pieces": [], "clashes": []})
	await wait_until(func() -> bool: return not inter.shows.is_empty(), 8.0)
	await _shot("m09_game_over_android", 0.8)
	if not inter.shows.is_empty():
		inter.close()
	ui.close_dialog()
	GameSession.leave()
	ui.back_to_menu()
	await frames(3)


## Settings in the Android app: Purchases (Remove ads, Restore purchases), then after No Ads.
func _settings(ui: UIRoot) -> void:
	if _only != "" and not _only.begins_with("m10"):
		return
	Store.reset_for_tests()
	Store.test_billing = Fakes.FakeBilling.new()
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(4)
	var page: Dictionary = ui.screen("settings").get("_page")
	var scroll := page["scroll"] as ScrollContainer
	scroll.scroll_vertical = 100000
	await _shot("m10_settings_purchases", 1.0)
	ApiManager.user["ad_free"] = true
	ApiManager.user_updated.emit(ApiManager.user)
	await frames(2)
	scroll.scroll_vertical = 100000
	await _shot("m10b_settings_ad_free", 0.6)
	ApiManager.user["ad_free"] = false
	Store.reset_for_tests()


## Test mode: everything free and owned, prices out of the way.
func _test_mode(ui: UIRoot) -> void:
	if _only != "" and not _only.begins_with("m11"):
		return
	ServerConfig.values["shop_test_mode"] = true
	Loadout.set("_server_test_mode", true)
	Loadout.shop_updated.emit()
	ui.show_screen("shop")
	await frames(4)
	(ui.screen("shop") as Screen).call("_switch", "arena")
	await _shot("m11_shop_test_mode", 1.0)
	ServerConfig.values["shop_test_mode"] = false
	Loadout.set("_server_test_mode", false)
	Loadout.shop_updated.emit()


## The shop's Themes tab (shelves of cards with their prices), in the browser.
func _themes_tab(ui: UIRoot) -> void:
	if _only != "" and not _only.begins_with("m12"):
		return
	Store.reset_for_tests()
	Store.test_web = true
	ui.show_screen("shop")
	await frames(4)
	(ui.screen("shop") as Screen).call("_switch", "themes")
	await _shot("m12_shop_themes_web", 1.5)
	Store.test_web = false
