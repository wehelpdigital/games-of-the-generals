extends SmokeTestBase
## The monetization model, offline (no server: ApiManager.mock answers; fake plugin singletons stand
## in for AdMob and Google Play Billing, which the Android port adds):
##   - no play limits: the Commander Pass battery, upgrade dialog and pass sheet are gone (the
##     classes, and any "free battles" words on home, the lobby and Ranked), and every script compiles;
##   - Ads: one interstitial after a finished game for a free Android player, once the game-over card
##     is up; none after a cancelled match or in Boot Camp, none twice for a game, none for No Ads
##     players or when the admin turned ads off, none without the plugin; the test unit by default;
##   - Store: in the "Android app" a cosmetic is ordered, bought through Billing with the order id as
##     the obfuscated ids, verified by the server and owned at once (the tier consumed); No Ads is
##     bought and acknowledged; restore sends what Play holds; local prices come from Play; test mode
##     still claims for free; in the browser the price shows with "Android app" and nothing is bought;
##   - powerups: owned and locked cards in the binder and the pre-game picker, prices in credits,
##     buying unlocks at once, practice Random deals from owned cards (guests: from every card);
##   - country flags: the Philippine Flag is free and owned by everyone; the flags with religious
##     writing (Afghanistan, Iraq, Iran, Saudi Arabia) are no longer sold (not in the shop or the
##     World Flags picker), yet a player who bought one still has it, sees it and can place it.
##   godot --headless --path . --audio-driver Dummy res://tests/MonetizationTest.tscn

const REMOVED_CLASSES := ["PlayPass", "BattleBattery", "PlayPassBadge", "UpgradeDialog", "CommanderPassSheet"]
const REMOVED_FILES := [
	"res://core/PlayPass.gd", "res://ui/widgets/BattleBattery.gd", "res://ui/widgets/PlayPassBadge.gd",
	"res://ui/widgets/UpgradeDialog.gd", "res://ui/widgets/CommanderPassSheet.gd",
]
const Fakes := preload("res://tests/StoreFakes.gd")
const KEPT_FILES := ["user://auth.json", "user://powerups.cfg", "user://loadout.cfg"]
const ORDER_ID := "6f1c3f4e-1111-4b8a-9d55-000000000001"
const USER := {"id": 9, "username": "KapitanTikbalang", "credits": 5000, "ad_free": false, "rank_tier": 3, "xp": 900}

var calls: Array = []
var server_owned := {"arena": ["classic"], "board": ["board_mahogany"]}
var server_ad_free := false
var server_powerups: Array = []  # Bought beyond the starter set.
var _kept := {}


func _ready() -> void:
	for path: String in KEPT_FILES:
		if FileAccess.file_exists(path):
			_kept[path] = FileAccess.get_file_as_bytes(path)
	_no_battery_classes()
	_every_script_compiles()
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	ApiManager.mock = _api
	Social.auto_connect = false
	Store.auto_restore = false  # Restores run when this test says.
	ServerConfig.values["shop_test_mode"] = false
	await boot()
	var ui: UIRoot = main.get_node("UI")
	_log_in()
	await Loadout.refresh_shop()
	await _no_battery_on_screens(ui)
	await _ads(ui)
	await _consent()
	await _app_open()
	await _game_over_card(ui)
	await _store_on_the_web(ui)
	await _web_checkout(ui)
	await _store_on_android(ui)
	await _test_mode_is_free(ui)
	await _country_flags(ui)
	await _powerups(ui)
	_cleanup()
	finish()


func _log_in() -> void:
	ApiManager.token = "fake-token"
	ApiManager.user = USER.duplicate()


func _cleanup() -> void:
	ApiManager.mock = Callable()
	ApiManager.token = ""
	ApiManager.user = {}
	Ads.reset_for_tests()
	Store.reset_for_tests()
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
		"/api/shop/items":
			return _ok({"test_mode": ServerConfig.values["shop_test_mode"], "data": [
				{"category": "arena", "item": "lava_pit", "slug": "arena.lava_pit", "price_cents": 500, "product_id": "item_tier_5", "type": "arena", "available": true},
				{"category": "aura", "item": "aura_sea_spray", "slug": "aura.aura_sea_spray", "price_cents": 300, "product_id": "item_tier_3", "type": "aura", "available": true},
			]})
		"/api/shop/inventory":
			return _ok(_inventory())
		"/api/shop/purchase":
			return _ok({"credits": 5000, "test_mode": true, "equipped": {}})
		"/api/store/orders":
			if data.get("store") == "web":
				return _ok({"order_id": ORDER_ID, "product_id": "item_tier_5", "price_cents": 500, "kind": "item", "store": "web",
					"price_php": 290, "checkout_url": "https://games.example.com/pay/Ab3dEf6hIj9kLm2nOp5qRs8tUv1wXy4z"}, 201)
			if data.get("product") == "remove_ads":
				return _ok({"order_id": ORDER_ID, "product_id": "remove_ads", "price_cents": 100, "kind": "remove_ads"}, 201)
			var cents := 500 if str(data.get("slug")) == "lava_pit" else 300
			return _ok({"order_id": ORDER_ID, "product_id": "item_tier_%d" % (cents / 100), "price_cents": cents, "kind": "item"}, 201)
		"/api/store/google/verify":
			if str(data.get("order_id")) != ORDER_ID or not str(data.get("purchase_token")).begins_with("tok-"):
				return _fail(409, {"message": "This purchase belongs to a different order.", "error": "wrong_order"})
			if data.get("product_id") == "remove_ads":
				server_ad_free = true
				return _ok(_with_inventory({"status": "completed", "consumed": false, "acknowledged": false}))
			(server_owned["arena"] as Array).append("lava_pit")
			return _ok(_with_inventory({"status": "completed", "consumed": false, "acknowledged": true}))
		"/api/store/google/restore":
			server_ad_free = true
			var results: Array = []
			for entry: Dictionary in data.get("purchases", []):
				results.append({"product_id": entry["product_id"], "status": "restored"})
			return _ok(_with_inventory({"results": results}))
		"/api/powerups/loadout":
			if method == HTTPClient.METHOD_GET:
				return _ok({"slots": Array(PowerupLibrary.DEFAULT_LOADOUT), "owned": PowerupLibrary.STARTER + server_powerups, "credits": 5000})
			return _ok({"slots": data.get("slots", [])})
	if path.begins_with("/api/powerups/") and path.ends_with("/buy"):
		var id := path.trim_prefix("/api/powerups/").trim_suffix("/buy")
		server_powerups.append(id)
		return _ok({"id": id, "owned": PowerupLibrary.STARTER + server_powerups, "credits": 5000 - PowerupLibrary.price(id), "price": PowerupLibrary.price(id)})
	return _fail(404, {"message": "Not found (mock)."})


func _inventory() -> Dictionary:
	return {"credits": 5000, "test_mode": ServerConfig.values["shop_test_mode"], "ad_free": server_ad_free, "owned": server_owned.duplicate(true)}


func _with_inventory(data: Dictionary) -> Dictionary:
	data.merge(_inventory())
	return data


func _ok(data: Dictionary, status := 200) -> Dictionary:
	return {"ok": true, "status": status, "data": data, "error": ""}


func _fail(status: int, data: Dictionary) -> Dictionary:
	return {"ok": false, "status": status, "data": data, "error": ApiManager._error_message(status, data)}


func _calls_to(path: String) -> Array:
	return calls.filter(func(c: Array) -> bool: return c[1] == path)


# --- No limits --------------------------------------------------------------------------------

func _no_battery_classes() -> void:
	var known := {}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		known[str(entry["class"])] = true
	for name: String in REMOVED_CLASSES:
		check(not known.has(name), "no %s class" % name)
	for path: String in REMOVED_FILES:
		check(not FileAccess.file_exists(path), "%s is gone" % path)


## Every script under res:// (not addons, nor folders Godot ignores: a .gdignore, like the Android
## build template's android/build) compiles, so nothing still names a removed class.
func _every_script_compiles() -> void:
	var bad: Array[String] = []
	var count := 0
	var stack: Array[String] = ["res://"]
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for sub: String in DirAccess.get_directories_at(dir):
			if not sub.begins_with(".") and sub != "addons" and not FileAccess.file_exists(dir.path_join(sub).path_join(".gdignore")):
				stack.append(dir.path_join(sub))
		for file: String in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd"):
				continue
			count += 1
			var script: Script = load(dir.path_join(file))
			if script == null or not script.can_instantiate():
				bad.append(dir.path_join(file))
	check(count > 200 and bad.is_empty(), "all %d scripts compile%s" % [count, "" if bad.is_empty() else " (not: %s)" % ", ".join(bad)])


## Home, the lobby and Ranked: no battery, no "free battles", no upgrade, and Ranked opens at once.
func _no_battery_on_screens(ui: UIRoot) -> void:
	for screen: String in ["dashboard", "lobby", "ranked"]:
		ui.show_screen(screen)
		await frames(4)
		ui.close_dialog()
		var words := _texts(ui.screen(screen)).to_lower()
		check(not words.contains("free battle") and not words.contains("go unlimited") and not words.contains("commander pass"),
			"%s: no battery or upgrade words" % screen)
		check(ui.screen(screen).find_children("*", "", true, false).filter(func(n: Node) -> bool:
			return n.name.to_lower().contains("battery") or n.name.to_lower().contains("pass")).is_empty(), "%s: no battery node" % screen)
	ui.show_screen("dashboard")
	await frames(2)
	ui.screen("dashboard").call("_open_ranked")
	await frames(3)
	check(ui.current_name == "ranked", "Ranked opens straight away")
	ui.close_dialog()
	ui.show_screen("dashboard")
	await frames(2)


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


# --- Ads ---------------------------------------------------------------------------------------

func _fake_ads() -> Array:
	var admob := Fakes.FakeAdMob.new()
	var inter := Fakes.FakeInterstitial.new()
	Ads.reset_for_tests()
	Ads.test_singletons = {Ads.ADMOB: admob, Ads.INTERSTITIAL: inter}
	return [admob, inter]


func _ads(_ui: UIRoot) -> void:
	ServerConfig.values["ads"] = {"enabled": true, "android_interstitial": ""}
	GameSession.match_view = {"status": "finished"}
	var fakes := _fake_ads()
	var inter: Fakes.FakeInterstitial = fakes[1]

	# Web and desktop: no-ops.
	Ads.prepare()
	check(not Ads.after_game(1) and Ads.last_skip == "not_android" and inter.loads.is_empty(), "outside Android nothing loads or shows")

	Ads.test_android = true
	Ads.test_singletons = {}
	check(not Ads.after_game(1) and Ads.last_skip == "no_plugin", "the Android app without the plugin: no ad, no crash")

	fakes = _fake_ads()
	Ads.test_android = true
	var admob: Fakes.FakeAdMob = fakes[0]
	inter = fakes[1]
	Ads.prepare()
	check(inter.loads.is_empty(), "nothing loads before the ads SDK says it's ready (it refuses loads before)")
	await frames(5)
	check(admob.initialized == 1 and inter.loads.size() == 1, "a free Android player's ad loads ahead of time")
	check(Ads.status_text() == "an ad is ready", "Settings can say an ad is ready (%s)" % Ads.status_text())
	check(admob.request_configuration.get("max_ad_content_rating") == "T", "ads are teen-rated at most (the game is for 13+)")
	check(inter.loads[0][0] == Ads.TEST_INTERSTITIAL_ANDROID, "Google's test ad unit by default")
	check(Ads.after_game(1) and inter.shows.size() == 1 and Ads.showing, "one ad after a finished game")
	check(AudioServer.is_bus_mute(0), "the game's sound is off while the ad plays")
	check(not Ads.after_game(1) and Ads.last_skip == "already_shown" and inter.shows.size() == 1, "never twice for the same game")
	inter.close()
	await frames(2)
	check(not Ads.showing and not AudioServer.is_bus_mute(0) and inter.destroyed.size() == 1, "closed: sound back, the ad freed")
	check(inter.loads.size() == 2, "the next ad loads after one closes")
	check(Ads.after_game(2) and inter.shows.size() == 2, "the next game gets its own ad")
	inter.close()
	await frames(2)

	GameSession.match_view = {"status": "cancelled"}
	check(not Ads.after_game(3) and Ads.last_skip == "cancelled", "no ad after a cancelled match")
	GameSession.match_view = {"status": "finished"}
	GameSession.tutorial = TutorialRun.new(TutorialLessons.all()[0])
	check(not Ads.after_game(4) and Ads.last_skip == "tutorial", "no ad in Boot Camp")
	GameSession.tutorial.free()
	GameSession.tutorial = null
	ApiManager.user["ad_free"] = true
	check(not Ads.after_game(5) and Ads.last_skip == "ad_free", "no ad for No Ads players")
	check(not Ads.offer_remove_ads(), "No Ads players aren't offered it")
	ApiManager.user["ad_free"] = false
	ServerConfig.values["ads"] = {"enabled": false, "android_interstitial": ""}
	check(not Ads.after_game(6) and Ads.last_skip == "disabled", "no ad when the admin turned ads off")

	ServerConfig.values["ads"] = {"enabled": true, "android_interstitial": "ca-app-pub-1111111111111111/2222222222"}
	fakes = _fake_ads()
	Ads.test_android = true
	inter = fakes[1]
	inter.fill = false
	Ads.prepare()
	await frames(5)
	check(inter.loads[0][0] == "ca-app-pub-1111111111111111/2222222222", "the admin's ad unit once set")
	check(Ads.status_text().contains("code 3: No fill"), "Settings shows the SDK's reason (%s)" % Ads.status_text())
	check(not Ads.after_game(7) and Ads.last_skip == "not_loaded", "no fill: the game goes on without an ad")
	check(inter.loads.size() == 2, "and it tries to load one for next time")


## Google's consent question (UMP) before any ad, for players who must be asked; a way to change it.
func _consent() -> void:
	ServerConfig.values["ads"] = {"enabled": true, "android_interstitial": ""}
	GameSession.match_view = {"status": "finished"}
	var fakes := _fake_ads()
	var inter: Fakes.FakeInterstitial = fakes[1]
	var info := Fakes.FakeConsentInfo.new()
	var ump := Fakes.FakeUmp.new()
	ump.info = info
	info.status = Ads.CONSENT_REQUIRED
	info.form_available = true
	Ads.test_singletons[Ads.CONSENT_INFO] = info
	Ads.test_singletons[Ads.UMP] = ump
	Ads.test_android = true
	Ads.prepare()
	check(inter.loads.is_empty(), "a player who must be asked: no ad loads before they answer")
	await frames(8)
	check(info.updates == 1 and ump.shown == 1, "Google's consent form shows once")
	check(inter.loads.size() == 1, "once they answered, the ad loads")
	Ads.prepare()
	await frames(5)
	check(info.updates == 1 and ump.shown == 1, "and they're not asked again")

	fakes = _fake_ads()
	inter = fakes[1]
	info = Fakes.FakeConsentInfo.new()
	ump = Fakes.FakeUmp.new()
	ump.info = info
	info.status = Ads.CONSENT_UNKNOWN
	info.fail = true
	Ads.test_singletons[Ads.CONSENT_INFO] = info
	Ads.test_singletons[Ads.UMP] = ump
	Ads.test_android = true
	Ads.prepare()
	await frames(8)
	check(inter.loads.is_empty() and not Ads.after_game(9), "Google unreachable and consent unknown: no ads")
	Ads.prepare()
	await frames(4)
	check(info.updates == 2, "it asks again later")
	info.fail = false
	info.status = Ads.CONSENT_NOT_REQUIRED
	Ads.prepare()
	await frames(8)
	check(inter.loads.size() == 1, "where consent isn't needed, ads load")

	check(not Ads.privacy_options_required(), "no privacy choices button where the rules don't ask for one")
	info.privacy_required = Ads.PRIVACY_OPTIONS_REQUIRED
	check(Ads.privacy_options_required(), "Settings offers Ad privacy choices where they do")
	Ads.show_privacy_options()
	check(ump.privacy_shown == 1, "which opens Google's form")
	Ads.reset_for_tests()


## The opening ad (AdMob app open): when the app opens or the player comes back to the home screen,
## never on the first launch, at most once every few hours, never right after another ad.
func _app_open() -> void:
	const STATE := "user://test_ads.cfg"
	ServerConfig.values["ads"] = {"enabled": true, "android_interstitial": "", "app_open_enabled": true, "android_app_open": "", "app_open_hours": 4}
	GameSession.match_view = {"status": "finished"}
	if FileAccess.file_exists(STATE):
		DirAccess.remove_absolute(STATE)
	var fakes := _fake_ads()
	var inter: Fakes.FakeInterstitial = fakes[1]
	var opener := Fakes.FakeAppOpen.new()
	Ads.test_singletons[Ads.APP_OPEN] = opener
	Ads.state_file = STATE
	Ads.test_android = true
	Ads.on_home = true
	Ads.test_now = 1000000

	Ads.app_launched()
	Ads.prepare()
	await frames(5)
	check(opener.loads.is_empty() and not Ads.show_app_open() and Ads.app_open_skip == "first_launch", "never on the very first launch")

	Ads.app_launched()
	Ads.prepare()
	await frames(5)
	check(opener.loads.size() == 1 and opener.loads[0][0] == Ads.TEST_APP_OPEN_ANDROID, "the next launch loads one (Google's test unit by default)")
	check(opener.shows.size() == 1 and Ads.app_open_showing and AudioServer.is_bus_mute(0), "and shows it on the fresh start, the game's sound off")
	opener.close()
	await frames(2)
	check(not Ads.app_open_showing and not AudioServer.is_bus_mute(0) and opener.destroyed.size() == 1, "closed: sound back, the ad freed")

	Ads.test_now += 3600
	Ads.app_paused()
	Ads.test_now += 120
	check(not Ads.app_resumed() and Ads.app_open_skip == "too_soon" and opener.loads.size() == 1, "at most one every 4 hours")
	Ads.test_now += 4 * 3600
	Ads.app_paused()
	Ads.test_now += 10
	check(not Ads.app_resumed() and Ads.app_open_skip == "short_away", "a quick look away doesn't count")
	Ads.app_paused()
	Ads.test_now += 120
	check(not Ads.app_resumed() and Ads.app_open_skip == "not_loaded", "back after a while with none ready: no wait, no ad")
	await frames(2)
	check(opener.loads.size() == 2 and opener.shows.size() == 1, "it loads one for next time and doesn't spring it later")

	Ads.app_paused()
	Ads.test_now += 120
	Ads.on_home = false
	check(not Ads.app_resumed() and Ads.app_open_skip == "not_home", "never over a match, a lobby or the shop")
	Ads.on_home = true
	Store._busy = true
	Ads.app_paused()
	Store._busy = false
	Ads.test_now += 120
	check(not Ads.app_resumed() and Ads.app_open_skip == "short_away", "Google Play's purchase sheet isn't leaving the app")
	Ads.app_paused()
	Ads.test_now += 120
	Store._busy = true
	check(not Ads.app_resumed() and Ads.app_open_skip == "buying", "nor does an ad cut into a purchase")
	Store._busy = false

	check(Ads.after_game(50), "an after-game ad shows")
	inter.close()
	await frames(2)
	Ads.app_paused()
	Ads.test_now += 120
	check(not Ads.app_resumed() and Ads.app_open_skip == "after_ad", "no opening ad within 10 minutes of another ad")
	Ads.test_now += 600
	Ads.app_paused()
	Ads.test_now += 120
	check(Ads.app_resumed() and opener.shows.size() == 2, "back on the home screen later: the opening ad")
	opener.close()
	await frames(2)
	Ads.prepare_app_open()
	check(opener.loads.size() == 2, "none loads while the next one is 4 hours off (it would go stale)")

	ServerConfig.values["ads"] = {"enabled": true, "android_interstitial": "", "app_open_enabled": true, "android_app_open": "ca-app-pub-1111111111111111/3333333333", "app_open_hours": 4}
	Ads.test_now += 60
	Ads.prepare_app_open()
	check(opener.loads.size() == 3 and opener.loads[2][0] == "ca-app-pub-1111111111111111/3333333333", "the admin's ad unit once set")
	ServerConfig.values["ads"] = {"enabled": true, "android_interstitial": "", "app_open_enabled": false, "android_app_open": "", "app_open_hours": 4}
	check(not Ads.show_app_open() and Ads.app_open_skip == "disabled", "the admin can turn the opening ad off")
	ServerConfig.values["ads"] = {"enabled": true, "android_interstitial": "", "app_open_enabled": true, "android_app_open": "", "app_open_hours": 4}
	ApiManager.user["ad_free"] = true
	check(not Ads.show_app_open() and Ads.app_open_skip == "ad_free", "never for No Ads players")
	ApiManager.user["ad_free"] = false

	# A fresh start the player touches before the ad is ready: it waits for their next return.
	fakes = _fake_ads()
	opener = Fakes.FakeAppOpen.new()
	Ads.test_singletons[Ads.APP_OPEN] = opener
	Ads.test_android = true
	Ads.on_home = true
	Ads.test_now = 1000000 + 30 * 3600
	Ads.app_launched()
	Ads.end_cold_start()
	Ads.prepare()
	await frames(5)
	check(opener.loads.size() == 1 and opener.shows.is_empty(), "a touch first: no ad springs up afterwards")

	Ads.reset_for_tests()
	Ads.state_file = "user://ads.cfg"
	DirAccess.remove_absolute(STATE)


# --- The game-over card --------------------------------------------------------------------------

## A practice game ends: the card shows, then the ad; the card offers No Ads ($1) to free players.
func _game_over_card(ui: UIRoot) -> void:
	ServerConfig.values["ads"] = {"enabled": true, "android_interstitial": ""}
	var fakes := _fake_ads()
	Ads.test_android = true
	var inter: Fakes.FakeInterstitial = fakes[1]
	Store.reset_for_tests()
	Store.test_billing = Fakes.FakeBilling.new()
	GameSession.start_practice(SalpakanAI.Difficulty.EASY, PowerupLibrary.MODE_OFF)
	await frames(6)
	await close_dialogs()
	check(inter.loads.size() == 1, "the ad loads as the match starts")
	await frames(2)
	var before := inter.shows.size()
	GameSession._emit_finished({"winner": "white", "end_reason": "flag_captured", "pieces": [], "clashes": []})
	var shown := await wait_until(func() -> bool: return inter.shows.size() > before, 6.0)
	check(shown and inter.shows.size() == before + 1, "an ad after the game, once the card is up")
	var line := ui.find_child("RemoveAdsLine", true, false)
	check(line != null and _texts(line).contains("No Ads"), "the card offers No Ads to free Android players")
	inter.close()
	await frames(2)
	var hud: Screen = ui.screen("hud")
	hud.call("_show_result_card")  # Back from the recap.
	await frames(2)
	check(inter.shows.size() == before + 1, "reopening the card shows no second ad")

	# The same card on the web: no ad, no offer.
	Ads.test_android = false
	Store.reset_for_tests()
	hud.call("_show_result_card")
	await frames(2)
	check(ui.find_child("RemoveAdsLine", true, false) == null, "no No Ads line outside the Android app")
	ui.close_dialog()
	GameSession.leave()
	ui.back_to_menu()
	await frames(3)


# --- Store -----------------------------------------------------------------------------------------

func _store_on_the_web(ui: UIRoot) -> void:
	Store.reset_for_tests()
	Store.test_web = true
	ServerConfig.values["shop_test_mode"] = false
	# Its own switches: ServerConfig may have read the live server's at start, where the web store is open.
	ServerConfig.values["store"] = {"google_play": false, "steam": false, "web": false}
	await Loadout.refresh_shop()
	check(Store.storefront() == "web" and not Store.native(), "the browser has no Google Play")
	check(Store.item_price_text("arena", "lava_pit") == "$5.00", "prices show in US dollars on the web")
	check(Store.buy_label("Buy", "$5.00") == "$5.00 · Android app", "the Buy button says where it's sold")
	calls.clear()
	var res: Dictionary = await Store.buy_item(ui, "arena", "lava_pit")
	check(not res.ok and res.error == "android_only" and _calls_to("/api/store/orders").is_empty(), "no purchase is attempted on the web")
	check(_texts(ui).contains("Get it in the Android app") and _texts(ui).contains("$5.00") and _texts(ui).contains("Coming soon on the web"), "the sheet says it's in the Android app, with the price")
	ui.close_dialog()
	ApiManager.token = ""  # A guest in the browser gets the same answer, not the login page.
	res = await Store.buy_item(ui, "arena", "lava_pit")
	check(res.error == "android_only" and _texts(ui).contains("Get it in the Android app") and ui.current_name != "auth", "guests on the web see where it's sold too")
	ui.close_dialog()
	ApiManager.token = "fake-token"

	# The shop's cards say the same.
	ui.show_screen("shop")
	await frames(4)
	var shop: Screen = ui.screen("shop")
	shop.call("_switch", "arena")
	await frames(4)
	var words := _texts(shop)
	check(words.contains("$5.00"), "the shop's arena cards show $5.00")
	check(words.contains("Android app"), "and point to the Android app")
	check(not words.contains("Not enough credits"), "no credits for cosmetics")
	shop.call("_open_sheet", "arena", "lava_pit")
	await frames(3)
	check(_texts(ui).contains("$5.00 · Android app"), "the item sheet's button: the price and the Android app")
	ui.close_dialog()
	shop.call("_try_on_board", "arena", "lava_pit")
	await frames(6)
	check(_texts(ui.screen("my_board").get("_try_bar") as Control).contains("$5.00 · Android app"), "My Board's try bar: the price and the Android app")
	ui.show_screen("shop")
	await frames(2)
	Store.test_web = false


## The web game, once the server sells there: prices in pesos, and Buy opens the studio website's
## checkout (GCash), after saying where the player is going.
func _web_checkout(ui: UIRoot) -> void:
	Store.reset_for_tests()
	Store.test_web = true
	ServerConfig.values["store"] = {"google_play": false, "steam": false, "web": true}
	ServerConfig.values["php_per_usd"] = 58.0
	check(Store.web_sells() and Store.sells_here() and not Store.native(), "the web game sells once the server's website is set")
	check(Store.item_price_text("arena", "lava_pit") == "₱290", "web prices are in pesos at the server's rate (%s)" % Store.item_price_text("arena", "lava_pit"))
	check(Store.peso_text(12345 * 100) == "₱716,010", "pesos are grouped by thousands (%s)" % Store.peso_text(12345 * 100))
	check(Store.buy_label("Buy", "₱290") == "Buy  ·  ₱290", "the Buy button is a purchase, not a pointer to the app")
	# The browser has no system fonts: the peso sign needs a font of the game's own in every interface font.
	var body := EmojiPicker.with_emoji(CosmeticLibrary.display_font(650))
	var heading := EmojiPicker.with_emoji(load("res://assets/fonts/LilitaOne-Regular.ttf"))
	check(body.has_char(EmojiPicker.PESO) and heading.has_char(EmojiPicker.PESO), "the interface fonts can draw the peso sign")
	check(not body.fallbacks.is_empty() and body.fallbacks.back() == EmojiPicker.color_font(), "the emoji font stays the last fallback")
	calls.clear()
	var res: Dictionary = await Store.buy_item(ui, "arena", "lava_pit")
	var orders := _calls_to("/api/store/orders")
	check(orders.size() == 1 and (orders[0][2] as Dictionary).get("store") == "web", "Buy opens a web order")
	check(res.status == 202 and res.error == "web_checkout", "the item comes once the website has checked the payment")
	check(_texts(ui).contains("₱290") and _texts(ui).contains("GCash") and _texts(ui).contains("Go to checkout"), "the game says where the player is going, and the price")
	check(Store.last_checkout_url == "", "nothing opens until the player says yes")
	for b: Node in ui.find_children("*", "Button", true, false):
		if b is Button and (b as Button).text == "Go to checkout":
			(b as Button).pressed.emit()
	check(Store.last_checkout_url == "https://games.example.com/pay/Ab3dEf6hIj9kLm2nOp5qRs8tUv1wXy4z", "yes: off to the website's checkout")
	ui.close_dialog()

	ui.show_screen("shop")
	await frames(4)
	var shop: Screen = ui.screen("shop")
	shop.call("_switch", "arena")
	await frames(4)
	var words := _texts(shop)
	check(words.contains("₱290") and not words.contains("Android app"), "the shop's cards show pesos and sell here")
	ui.show_screen("title")
	await frames(2)
	ServerConfig.values["store"] = {}
	ServerConfig.values.erase("php_per_usd")
	Store.test_web = false
	Store.reset_for_tests()


func _store_on_android(ui: UIRoot) -> void:
	Store.reset_for_tests()
	var refused := Fakes.FakeBilling.new()
	refused.refuse = true
	Store.test_billing = refused
	ServerConfig.values["store"] = {"google_play": true, "web": false}
	var no: Dictionary = await Store.buy_item(ui, "arena", "lava_pit")
	check(not no.ok and str(no.error).contains("(code 3: Billing service unavailable on device)"), "Google Play's refusal is in the message: %s" % no.error)
	ui.close_dialog()
	Store.reset_for_tests()
	var billing := Fakes.FakeBilling.new()
	Store.test_billing = billing
	check(Store.native() and Store.storefront() == "google_play", "the Android app sells through Google Play")
	calls.clear()
	var res: Dictionary = await Store.buy_item(ui, "arena", "lava_pit")
	check(res.ok, "buying a cosmetic: %s" % res.get("error", ""))
	check(billing.launched == ["item_tier_5"], "Play sells the $5 tier")
	check(billing.account_id == ORDER_ID and billing.profile_id == ORDER_ID, "the order id is the obfuscated account and profile id")
	var verify := _calls_to("/api/store/google/verify")
	check(verify.size() == 1 and verify[0][2]["order_id"] == ORDER_ID and verify[0][2]["purchase_token"] == "tok-1", "the server verifies the purchase")
	check(Loadout.owns("arena", "lava_pit"), "the item is owned at once")
	check(billing.consumed == ["tok-1"], "the tier is consumed when the server couldn't")
	check(Store.price_text(500) == "₱280.00", "Play's local price once known")

	billing.outcome = "cancel"
	calls.clear()
	res = await Store.buy_item(ui, "aura", "aura_sea_spray")
	check(not res.ok and bool(res.data.get("cancelled", false)) and _calls_to("/api/store/google/verify").is_empty(), "a cancelled purchase verifies nothing")
	billing.outcome = "pending"
	res = await Store.buy_item(ui, "aura", "aura_sea_spray")
	check(not res.ok and res.status == 202 and _calls_to("/api/store/google/verify").is_empty(), "a pending payment is granted later, not now")
	billing.outcome = "buy"

	res = await Store.buy_remove_ads(ui)
	check(res.ok and Ads.ad_free() and bool(ApiManager.user.get("ad_free", false)), "No Ads bought: the account is ad-free")
	check(billing.launched.back() == "remove_ads" and billing.acknowledged.size() == 1, "No Ads is acknowledged")
	res = await Store.buy_remove_ads(ui)
	check(res.ok and billing.launched.count("remove_ads") == 1, "buying No Ads twice does nothing")

	# Restore: what Play holds goes to the server.
	ApiManager.user["ad_free"] = false
	server_ad_free = false
	billing.held = [{"product_ids": PackedStringArray(["remove_ads"]), "purchase_state": 1, "purchase_token": "tok-ads"}]
	calls.clear()
	res = await Store.restore(ui)
	var sent := _calls_to("/api/store/google/restore")
	check(res.ok and sent.size() == 1 and sent[0][2]["purchases"] == [{"product_id": "remove_ads", "purchase_token": "tok-ads"}], "restore sends Play's purchases")
	check(Ads.ad_free(), "No Ads comes back")

	# Settings: Remove ads and Restore purchases in the Android app.
	ApiManager.user["ad_free"] = false
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(3)
	var words := _texts(ui.screen("settings"))
	check(words.contains("Remove ads") and words.contains("Restore purchases"), "Settings: Remove ads and Restore purchases")
	ApiManager.user["ad_free"] = true
	ApiManager.user_updated.emit(ApiManager.user)
	await frames(2)
	words = _texts(ui.screen("settings"))
	check(not words.contains("Remove ads  ·") and words.contains("THANK YOU"), "Settings thanks No Ads players")
	Store.reset_for_tests()
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(2)
	check(not _texts(ui.screen("settings")).contains("Restore purchases"), "no Purchases section outside the Android app")
	ApiManager.user["ad_free"] = false
	ui.show_screen("dashboard")
	await frames(2)


func _test_mode_is_free(ui: UIRoot) -> void:
	ServerConfig.values["shop_test_mode"] = true
	await Loadout.refresh_shop()
	Store.reset_for_tests()
	Store.test_billing = Fakes.FakeBilling.new()
	calls.clear()
	var res: Dictionary = await Store.buy_item(ui, "aura", "aura_sea_spray")
	check(res.ok and _calls_to("/api/shop/purchase").size() == 1 and _calls_to("/api/store/orders").is_empty(), "test mode: claimed for free, no store")
	check(Loadout.owns("aura", "aura_sea_spray"), "test mode: everything owned")
	ServerConfig.values["shop_test_mode"] = false
	await Loadout.refresh_shop()
	Store.reset_for_tests()


# --- Country flags ------------------------------------------------------------------------------

func _country_flags(ui: UIRoot) -> void:
	ServerConfig.values["shop_test_mode"] = false
	await Loadout.refresh_shop()
	var ph := "topper_flag_philippines"
	check(not Loadout.test_mode() and not server_owned.has("topper"), "a paid shop, and the server lists no toppers for this player")
	check(CosmeticCatalog.is_free("topper", ph) and CosmeticCatalog.price_cents("topper", ph) == 0 and Loadout.price_cents("topper", ph) == 0,
		"the Philippine Flag costs nothing")
	check(Loadout.owns("topper", ph), "every player has the Philippine Flag")
	var retired: Array = CountryFlags.NOT_SOLD.map(ToppersLibrary.country_slug)
	check(retired.size() == 4 and retired.all(func(slug: String) -> bool:
		return CosmeticCatalog.is_retired("topper", slug) and not Loadout.available("topper", slug) and not Loadout.owns("topper", slug)),
		"the Afghanistan, Iraq, Iran and Saudi Arabia flags are no longer sold %s" % [retired])
	check(not CosmeticCatalog.is_retired("topper", "topper_country_jp") and Loadout.available("topper", "topper_country_jp"), "other country flags still are")
	ui.show_screen("shop")
	await frames(3)
	var shop: Screen = ui.screen("shop")
	var shown: Array = shop.call("_shown_slugs", "topper")
	check(shown.has(ph) and shown.has("topper_country_jp") and not retired.any(func(slug: String) -> bool: return shown.has(slug)),
		"the shop lists the Philippine Flag and Japan, not the retired flags")
	shop.call("_switch", "topper")
	await frames(4)
	var words := _texts(shop)
	check(words.contains("Philippine Flag") and words.contains("Free") and not words.contains("Saudi Arabia Flag"),
		"the Toppers page shows the Philippine Flag as free, and no Saudi Arabia flag")
	var picker := FlagEditor.new({}, "topper_flag_world")
	add_child(picker)
	await frames(2)
	var codes: Dictionary = picker.get("_country_buttons")
	check(codes.has("ph") and codes.has("jp") and not CountryFlags.NOT_SOLD.any(func(code: String) -> bool: return codes.has(code)),
		"the World Flags picker leaves out the retired flags")
	picker.queue_free()
	var flying := FlagEditor.new({"country": "sa"}, "topper_flag_world")
	add_child(flying)
	await frames(2)
	check((flying.get("_country_buttons") as Dictionary).has("sa"), "a World Flags design already flying one keeps it in the picker")
	flying.queue_free()

	# A player who bought the Saudi Arabia flag before keeps it.
	server_owned["topper"] = ["topper_country_sa"]
	await Loadout.refresh_shop()
	check(Loadout.owns("topper", "topper_country_sa") and not Loadout.available("topper", "topper_country_sa"), "an owner still has a retired flag")
	check((shop.call("_shown_slugs", "topper") as Array).has("topper_country_sa"), "and still sees it in the shop, as owned")
	var kept := Loadout.get_toppers()
	Loadout.set_toppers({"slots": [{"kind": "flag", "slug": "topper_country_sa"}, {"kind": "flag", "slug": ph}]})
	var slugs: Array = (Loadout.get_toppers()["slots"] as Array).map(func(s: Dictionary) -> String: return str(s["slug"]))
	check(slugs == ["topper_country_sa", ph], "an owner can place it, and anyone the Philippine Flag %s" % [slugs])
	check(ToppersLibrary.styles().has("topper_country_sa") and CountryFlags.texture("sa") != null, "retired flags still render")
	Loadout.set_toppers(kept)
	server_owned.erase("topper")
	await Loadout.refresh_shop()


# --- Powerups ----------------------------------------------------------------------------------

func _powerups(ui: UIRoot) -> void:
	var powerups := GameSession.powerups
	server_powerups = []
	await powerups.fetch()
	var locked_id := ""
	for id: String in PowerupLibrary.ids():
		if not PowerupLibrary.STARTER.has(id) and PowerupLibrary.rarity(id) == "epic":
			locked_id = id
			break
	check(powerups.owned_count() == PowerupLibrary.STARTER.size(), "a new player owns the %d starter cards" % PowerupLibrary.STARTER.size())
	check(not powerups.owns(locked_id) and PowerupLibrary.price(locked_id) == 1200, "an epic card costs 1,200 credits")

	ui.show_screen("powerups")
	await frames(4)
	var screen: Screen = ui.screen("powerups")
	screen.call("card_of", locked_id)  # It may be far down the binder: cards exist near the view.
	screen.call("card_of", "spy_card")
	var cards: Dictionary = screen.get("_cards")
	var footers: Dictionary = screen.get("_footers")
	check((cards[locked_id] as PowerupCard).locked and not (cards["spy_card"] as PowerupCard).locked, "the binder shows locked and owned cards")
	check(_texts(footers[locked_id]).contains("1,200") and _texts(footers["spy_card"]).contains("Starter"), "locked cards show their credit price and Buy")
	screen.call("_toggle", locked_id)
	await frames(2)
	check(not (screen.get("_selected") as Array).has(locked_id), "a locked card can't join the hand")
	ui.close_dialog()
	await screen.call("_buy", locked_id)
	await frames(2)
	check(powerups.owns(locked_id) and not (cards[locked_id] as PowerupCard).locked, "bought: unlocked at once")
	check(_calls_to("/api/powerups/%s/buy" % locked_id).size() == 1, "bought with credits on the server")
	check(_texts(footers[locked_id]).contains("Owned"), "and marked owned")

	# The pre-game picker: every card, the locked ones with their price; buying picks it.
	var options := GameOptions.new(PowerupLibrary.MODE_SELECT)
	options.ui = ui
	add_child(options)
	await frames(2)
	var tiles: Dictionary = options.get("_tiles")
	var other := ""
	for id: String in PowerupLibrary.ids():
		if not powerups.owns(id) and PowerupLibrary.rarity(id) == "legendary":
			other = id
			break
	check(tiles.size() == PowerupLibrary.ids().size(), "the picker shows every card")
	check((tiles[other] as PowerupCard).locked and not (tiles[locked_id] as PowerupCard).locked, "locked and owned in the picker")
	options.call("_toggle_pick", options.picks()[0])
	options.call("_toggle_pick", other)
	check(not options.picks().has(other), "a locked card isn't picked")
	var buy := options.find_child("BuyCard", true, false) as Button
	check(buy != null and (buy.text + _texts(buy)).contains("3,000"), "it offers to buy it for 3,000 credits")
	if buy:
		buy.pressed.emit()
		await wait_until(func() -> bool: return powerups.owns(other), 3.0)
		await frames(2)
	check(powerups.owns(other) and options.picks().has(other) and not (tiles[other] as PowerupCard).locked, "bought from the picker: unlocked and picked")
	options.queue_free()

	# Practice Random deals from owned cards; a guest's from every card.
	var owned := powerups.unlocked_ids()
	var only_owned := true
	for i in 12:
		for id: String in PowerupLibrary.deal(null, powerups.deal_pool()):
			only_owned = only_owned and owned.has(id)
	check(only_owned, "Random deals only owned cards")
	ApiManager.token = ""
	check(powerups.deal_pool().size() == PowerupLibrary.ids().size(), "a guest's practice deals from all %d cards" % PowerupLibrary.ids().size())
	ApiManager.token = "fake-token"
	ui.show_screen("dashboard")
	await frames(2)
