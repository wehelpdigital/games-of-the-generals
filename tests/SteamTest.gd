extends SmokeTestBase
## The Steam build, offline (no server: ApiManager.mock answers; StoreFakes.FakeSteam stands in for
## GodotSteam and the Steam client):
##   - without GodotSteam (every other build), or with Steam not running, nothing is Steam's;
##   - Continue with Steam: the Web API ticket goes to the server as hex, made for the server's
##     identity, and the one before it is cancelled; at start a quiet sign-in signs in the linked
##     account and goes home, and never creates one; the login screen's button (shown only once the
##     server has Steam set up) creates one and offers the name dialog; an account signed in elsewhere
##     gets Steam linked, once;
##   - purchases: a cosmetic is ordered with store "steam" and the ticket, approved in the overlay,
##     finalized by the server and owned at once; a declined one finalizes nothing; No Ads is never
##     sold and no ads ever show; Settings has only Restore purchases, which asks the server; the
##     browser names Steam once it sells;
##   - desktop builds start full screen; F11 and Alt+Enter switch to a window and back, kept in the
##     settings, and Settings has the switch;
##   - on a Steam Deck a text field gets Steam's on-screen keyboard beside it (only there).
##   godot --headless --path . --audio-driver Dummy res://tests/SteamTest.tscn

const Fakes := preload("res://tests/StoreFakes.gd")
const KEPT_FILES := ["user://auth.json", "user://powerups.cfg", "user://loadout.cfg", "user://settings.cfg"]
const ORDER_ID := "6f1c3f4e-1111-4b8a-9d55-000000000002"
const LINKED := {"id": 31, "username": "Heneral_Luna", "credits": 900, "ad_free": false, "steam_linked": true, "rank_tier": 2, "xp": 300}
const NEW_USER := {"id": 32, "username": "JoseRizal", "credits": 500, "ad_free": false, "steam_linked": true, "rank_tier": 0, "xp": 0}

var steam: Fakes.FakeSteam
var calls: Array = []
var linked := true  # Whether the server knows this Steam account.
var approve_next := true  # The player's answer in Steam's overlay to the next order.
var server_owned := {"arena": ["classic"]}
var _orders := 0
var _kept := {}


func _ready() -> void:
	for path: String in KEPT_FILES:
		if FileAccess.file_exists(path):
			_kept[path] = FileAccess.get_file_as_bytes(path)
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	ApiManager.token = ""
	ApiManager.user = {}
	ApiManager.mock = _api
	Social.auto_connect = false
	Store.auto_restore = false
	ServerConfig.values["shop_test_mode"] = false
	ServerConfig.values["steam_login"] = true
	ServerConfig.values["store"] = {"google_play": false, "steam": true, "web": false}
	_without_steam()
	steam = Fakes.FakeSteam.new()
	SteamApp.test_steam = steam
	DesktopWindow.test_desktop = true
	await boot()
	var ui: UIRoot = main.get_node("UI")
	await _quiet_sign_in(ui)
	await _tickets()
	await _continue_with_steam(ui)
	await _link(ui)
	await Loadout.refresh_shop()
	await _buying(ui)
	await _no_ads(ui)
	await _restore(ui)
	_browser_names_steam()
	await _desktop_window(ui)
	_deck_keyboard()
	_cleanup()
	finish()


func _deck_keyboard() -> void:
	SteamApp.test_steam = steam  # The Steam build again (the browser check above took it away).
	steam.deck = false
	check(not SteamApp.show_keyboard(Rect2(100, 200, 300, 40)) and steam.keyboards.is_empty(), "off the Steam Deck, no Steam keyboard")
	steam.deck = true
	check(SteamApp.on_steam_deck() and SteamApp.show_keyboard(Rect2(100, 200, 300, 40)), "on a Steam Deck a text field gets Steam's keyboard")
	check(steam.keyboards == [[0, 100, 200, 300, 40]], "single line, beside the field (%s)" % [steam.keyboards])
	steam.deck = false


func _cleanup() -> void:
	ApiManager.mock = Callable()
	ApiManager.token = ""
	ApiManager.user = {}
	SteamApp.reset_for_tests()
	Store.reset_for_tests()
	DesktopWindow.test_desktop = false
	for path: String in KEPT_FILES:
		if _kept.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(_kept[path])
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


# --- Fake server -----------------------------------------------------------------------------------

func _api(method: int, path: String, body: Variant) -> Dictionary:
	calls.append([method, path, body])
	var data: Dictionary = body if body is Dictionary else {}
	match path:
		"/api/config":
			# What the server says (the game asks again whenever the login changes).
			return _ok({"steam_login": true, "store": {"google_play": false, "steam": true, "web": false}, "shop_test_mode": false})
		"/api/auth/steam":
			if str(data.get("ticket", "")).length() != 10:
				return _fail(422, {"message": "Steam couldn't confirm who you are. Please try again.", "error": "steam_ticket"})
			if linked:
				return _ok({"token": "steam-token", "user": LINKED.duplicate(), "new_account": false})
			if bool(data.get("create", false)):
				linked = true
				return _ok({"token": "steam-token-new", "user": NEW_USER.duplicate(), "new_account": true})
			return _fail(404, {"message": "This Steam account isn't linked to a Salpakan account yet.", "error": "not_linked"})
		"/api/auth/steam/link":
			return _ok({"status": "linked", "user": ApiManager.user.merged({"steam_linked": true}, true)})
		"/api/shop/items":
			return _ok({"test_mode": false, "data": [
				{"category": "arena", "item": "lava_pit", "slug": "arena.lava_pit", "price_cents": 500, "product_id": "item_tier_5", "type": "arena", "available": true},
				{"category": "aura", "item": "aura_sea_spray", "slug": "aura.aura_sea_spray", "price_cents": 300, "product_id": "item_tier_3", "type": "aura", "available": true},
			]})
		"/api/shop/inventory":
			return _ok(_inventory())
		"/api/store/orders":
			_orders += 1
			var steam_order := "81234567890123456%02d" % _orders
			steam.approve.call_deferred(steam_order, approve_next)  # The player answers in the overlay.
			var cents := 500 if str(data.get("slug")) == "lava_pit" else 300
			return _ok({"order_id": ORDER_ID, "steam_order_id": steam_order, "store": "steam", "product_id": "item_tier_%d" % (cents / 100), "price_cents": cents, "kind": "item"}, 201)
		"/api/store/steam/finalize":
			(server_owned["arena"] as Array).append("lava_pit")
			return _ok(_inventory().merged({"status": "completed", "already": false}))
		"/api/store/steam/restore":
			return _ok(_inventory().merged({"results": [{"order_id": ORDER_ID, "status": "completed"}]}))
	return _fail(404, {"message": "Not found (mock)."})


func _inventory() -> Dictionary:
	return {"credits": 900, "test_mode": false, "ad_free": false, "owned": server_owned.duplicate(true)}


func _ok(data: Dictionary, status := 200) -> Dictionary:
	return {"ok": true, "status": status, "data": data, "error": ""}


func _fail(status: int, data: Dictionary) -> Dictionary:
	return {"ok": false, "status": status, "data": data, "error": ApiManager._error_message(status, data)}


func _calls_to(path: String) -> Array:
	return calls.filter(func(c: Array) -> bool: return c[1] == path)


# --- Checks ------------------------------------------------------------------------------------------

func _without_steam() -> void:
	SteamApp.reset_for_tests()
	check(not SteamApp.running() and not SteamApp.available() and Store.storefront() != "steam", "without GodotSteam nothing is Steam's")
	var down := Fakes.FakeSteam.new()
	down.init_status = 2
	SteamApp.test_steam = down
	check(not SteamApp.running() and not Store.native(), "Steam not running counts as no Steam")
	check(down.inits == [[SteamApp.APP_ID, true]], "Steam is started once, with its callbacks run every frame")
	SteamApp.reset_for_tests()


func _quiet_sign_in(ui: UIRoot) -> void:
	check(await wait_until(func() -> bool: return ApiManager.is_logged_in(), 3.0), "at start Steam's player is signed in quietly")
	var sent := _calls_to("/api/auth/steam")
	check(sent.size() == 1 and sent[0][2]["ticket"] == "deadbeef01" and not bool(sent[0][2]["create"]) and sent[0][2]["persona"] == "José Rizal",
		"with the ticket as hex (its size, not the whole buffer), the Steam name, and never creating an account")
	check(steam.identities == [SteamApp.IDENTITY] and SteamApp.IDENTITY == "salpakan", "the ticket is made for the server's identity")
	check(ApiManager.token == "steam-token" and ApiManager.user.get("username") == "Heneral_Luna", "the linked account's session")
	await frames(3)
	check(ui.current_name == "dashboard", "and the title gives way to home (%s)" % ui.current_name)

	ApiManager._clear_session()
	linked = false
	ui.show_screen("title")
	calls.clear()
	await SteamApp.sign_in_quietly(ui)
	await frames(2)
	check(not ApiManager.is_logged_in() and ui.current_name == "title", "an unlinked Steam account stays on the title, signed out")
	check(_calls_to("/api/auth/steam").size() == 1, "after one quiet try")


func _tickets() -> void:
	var first := await SteamApp.web_ticket()
	var second := await SteamApp.web_ticket()
	check(first != "" and second != "" and first != second, "each ticket is fresh")
	check(steam.cancelled.size() >= 2 and steam.cancelled.back() == steam.next_handle - 1, "the ticket before is cancelled")


func _continue_with_steam(ui: UIRoot) -> void:
	ui.show_screen("auth", {"next": "home"})
	await frames(2)
	var auth := ui.screen("auth")
	var button := auth.get("_steam_button") as Button
	var google := auth.get("_google_button") as Button
	check(button != null and button.is_visible_in_tree() and not google.visible, "the login screen offers Continue with Steam (Google is the browser's)")
	check(button.text == "Continue with Steam", "with its words")
	ServerConfig.values["steam_login"] = false
	ServerConfig.changed.emit()
	check(not button.is_visible_in_tree(), "hidden while the server hasn't set Steam up")
	ServerConfig.values["steam_login"] = true
	ServerConfig.changed.emit()
	calls.clear()
	button.pressed.emit()
	check(await wait_until(func() -> bool: return ApiManager.is_logged_in(), 3.0), "tapping it signs in")
	var sent := _calls_to("/api/auth/steam")
	check(sent.size() == 1 and bool(sent[0][2]["create"]), "making the account the first time")
	check(ApiManager.token == "steam-token-new" and ApiManager.user.get("username") == "JoseRizal", "the new account's session")
	await frames(3)
	check(ui.current_name == "dashboard", "home")
	var dialog := _dialog(ui)
	check(dialog != null and dialog.field.text == "JoseRizal" and _texts(dialog).contains("your Steam name"),
		"the name dialog offers to rename it, naming Steam")
	ui.close_dialog()
	await frames(2)


func _link(ui: UIRoot) -> void:
	ApiManager._set_session("web-token", {"id": 5, "username": "kapitan", "credits": 900, "ad_free": false, "steam_linked": false})
	calls.clear()
	await SteamApp.sign_in_quietly(ui)
	check(_calls_to("/api/auth/steam/link").size() == 1 and _calls_to("/api/auth/steam").is_empty(), "an account signed in elsewhere gets Steam linked")
	check(bool(ApiManager.user.get("steam_linked", false)) and ApiManager.token == "web-token", "and keeps its own session")
	calls.clear()
	await SteamApp.sign_in_quietly(ui)
	check(calls.is_empty(), "once")


func _buying(ui: UIRoot) -> void:
	check(Store.native() and Store.storefront() == "steam" and Store.server_ready(), "the Steam build sells through Steam")
	check(Store.buy_label("Buy", Store.item_price_text("arena", "lava_pit")) == "Buy  ·  $5.00", "Buy buttons show the price in dollars")
	approve_next = true
	calls.clear()
	var res: Dictionary = await Store.buy_item(ui, "arena", "lava_pit")
	check(res.ok, "buying a cosmetic: %s" % res.get("error", ""))
	var order := _calls_to("/api/store/orders")
	check(order.size() == 1 and order[0][2].get("store") == "steam" and order[0][2].get("slug") == "lava_pit"
		and str(order[0][2].get("steam_ticket", "")).length() == 10, "the order goes to Steam with a ticket")
	var finalize := _calls_to("/api/store/steam/finalize")
	check(finalize.size() == 1 and finalize[0][2]["order_id"] == ORDER_ID, "approved in the overlay: the server finalizes it")
	check(Loadout.owns("arena", "lava_pit"), "the item is owned at once")

	approve_next = false
	calls.clear()
	res = await Store.buy_item(ui, "aura", "aura_sea_spray")
	check(not res.ok and bool(res.data.get("cancelled", false)) and _calls_to("/api/store/steam/finalize").is_empty(),
		"declined in the overlay: nothing is finalized")


func _no_ads(ui: UIRoot) -> void:
	calls.clear()
	var res: Dictionary = await Store.buy_remove_ads(ui)
	check(not res.ok and res.error == "no_ads_on_steam" and _calls_to("/api/store/orders").is_empty(), "No Ads is never sold on Steam")
	check(not Ads.available() and not Ads.active() and not Ads.offer_remove_ads(), "and no ads ever show")
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(3)
	var words := _texts(ui.screen("settings"))
	check(words.contains("Restore purchases") and not words.contains("Remove ads"), "Settings: only Restore purchases")


func _restore(ui: UIRoot) -> void:
	calls.clear()
	var res: Dictionary = await Store.restore(ui)
	check(res.ok and _calls_to("/api/store/steam/restore").size() == 1, "Restore purchases asks the server to finish Steam orders")
	ui.show_screen("dashboard")
	await frames(2)


func _browser_names_steam() -> void:
	SteamApp.reset_for_tests()
	check(Store.storefront() != "steam" and Store.android_only_text().contains("Android app and on Steam"), "the browser names Steam once it sells")
	ServerConfig.values["store"] = {"google_play": false, "steam": false, "web": false}
	check(not Store.android_only_text().contains("Steam"), "and not before")


func _desktop_window(ui: UIRoot) -> void:
	check(DesktopWindow.is_fullscreen() and bool(ui.setting(DesktopWindow.SETTING, false)), "a desktop build starts full screen")
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.pressed = true
	main.call("_unhandled_key_input", f11)
	check(not DesktopWindow.is_fullscreen() and not bool(ui.setting(DesktopWindow.SETTING, true)), "F11 switches to a window, and it's remembered")
	var alt_enter := InputEventKey.new()
	alt_enter.keycode = KEY_ENTER
	alt_enter.alt_pressed = true
	alt_enter.pressed = true
	main.call("_unhandled_key_input", alt_enter)
	check(DesktopWindow.is_fullscreen(), "Alt+Enter goes back to full screen")
	var plain_enter := InputEventKey.new()
	plain_enter.keycode = KEY_ENTER
	plain_enter.pressed = true
	check(not DesktopWindow.is_toggle_key(plain_enter), "Enter alone does nothing to the window")
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(2)
	var toggle := ui.screen("settings").get("_fullscreen") as CheckButton
	check(toggle != null and toggle.button_pressed and toggle.text.begins_with("Full screen"), "Settings has the Full screen switch, on")
	if toggle:
		toggle.button_pressed = false
		check(not DesktopWindow.is_fullscreen(), "turning it off makes a window")
	ui.show_screen("dashboard")
	await frames(2)


# --- Helpers -----------------------------------------------------------------------------------------

func _dialog(ui: UIRoot) -> CommanderNameDialog:
	for node: Node in ui.find_children("*", "PanelContainer", true, false):
		if node is CommanderNameDialog and not node.is_queued_for_deletion():
			return node
	return null


func _texts(node: Node) -> String:
	var out := ""
	for child: Node in node.find_children("*", "", true, false):
		if child is Label:
			out += (child as Label).text + "\n"
		elif child is Button:
			out += (child as Button).text + "\n"
		elif child is RichTextLabel:
			out += (child as RichTextLabel).get_parsed_text() + "\n"
	return out
