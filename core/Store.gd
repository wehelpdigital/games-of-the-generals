class_name Store
extends RefCounted
## Real-money purchases: cosmetics ($1 to $5, never credits) and No Ads ($1). The web repo's
## docs/monetization.md has the whole model. The Android app sells through Google Play Billing and
## the Steam build through Steam's in-game purchases (cosmetics only: Steam has no ads); the server
## checks every purchase before it grants anything. In the Android app:
##
##   1. POST /api/store/orders {category, slug} (or {product: "remove_ads"}) prices the item and
##      opens an order naming the Play product that pays for it: a price tier (item_tier_1 ...
##      item_tier_5, consumable) or remove_ads (non-consumable).
##   2. Google Play Billing sells that product with the order id as the obfuscated account and
##      profile ids.
##   3. POST /api/store/google/verify {order_id, product_id, purchase_token}: the server asks Google,
##      grants the item (or ad_free), consumes or acknowledges it and answers the new inventory.
##   restore() sends what Play still holds (No Ads after a reinstall, a purchase whose verify never
##   arrived) to POST /api/store/google/restore.
##
## In the Steam build (SteamApp):
##
##   1. POST /api/store/orders {category, slug, store: "steam", steam_ticket}: the ticket says which
##      Steam account pays; the server opens the order with Steam, which asks the player to approve
##      it in its overlay.
##   2. SteamApp.authorization() hears their answer; POST /api/store/steam/finalize {order_id} then
##      has the server take the money through Steam and grant the item.
##   restore() asks POST /api/store/steam/restore to finish orders a closed game left open.
##
## In the web game, once the server sells there (/api/config store.web: the studio website is set):
##
##   1. POST /api/store/orders {category, slug, store: "web"} opens an order and answers its
##      checkout_url, a page on the studio website. Prices show in pesos (php_per_usd).
##   2. The game leaves for that page, where the player pays (GCash or PayPal). DS AXIS checks the
##      receipt and has the server grant the item, then the website sends the player back to
##      /play/?paid=<order id>; the game reloads the inventory as it starts (returned_from_checkout).
##
## The Google Play Billing plugin (godot-sdk-integrations/godot-google-play-billing, Godot 4) is
## added at Android-port time: this talks straight to its engine singleton ("GodotGooglePlayBilling",
## the camelCase methods and signals its BillingClient.gd wraps), so it builds and runs without it.
## Without either, and outside the web game (desktop, the editor), nothing is sold here: the shop
## shows the USD price and says where it's sold (open_android_only).
##
##     var res: Dictionary = await Store.buy_item(ui, "arena", "lava_pit")   # {ok, status, data, error}

const BILLING := "GodotGooglePlayBilling"
const REMOVE_ADS := "remove_ads"
const REMOVE_ADS_CENTS := 100
const TIERS := ["item_tier_1", "item_tier_2", "item_tier_3", "item_tier_4", "item_tier_5"]
## BillingClient's codes (the plugin's BillingClient.gd), kept here so nothing needs the plugin.
const RESPONSE_OK := 0
const RESPONSE_USER_CANCELED := 1
const RESPONSE_ITEM_ALREADY_OWNED := 7
const STATE_PURCHASED := 1
const STATE_PENDING := 2
const CONNECT_SECONDS := 15.0
const QUERY_SECONDS := 20.0
const CHECKOUT_SECONDS := 900.0  ## How long the Play purchase sheet may stay open.

## Tests: stands in for the plugin's singleton (same method and signal names).
static var test_billing: Object = null
## Tests: pretend to run in the browser (Android-app messaging instead of a purchase).
static var test_web := false
## The quiet restore after logging in and at start (Loadout); tests switch it off.
static var auto_restore := true
## Tests: where the web checkout sent the browser (tests never leave the page).
static var last_checkout_url := ""

static var _billing: Object = null
static var _bridge: Bridge = null
static var _connected := false
static var _details: Dictionary = {}  # Play product id -> its product details (localized price).
static var _busy := false
## Why Google Play last failed to connect ("" when it didn't): shown with the error, so a player (or
## support) can tell a missing plugin from Google Play's own answer.
static var last_problem := ""


## A purchase is under way (Google Play's sheet is up): Ads leaves the player alone meanwhile.
static func busy() -> bool:
	return _busy


## Relays the plugin's signals (statics can't have signals of their own).
class Bridge:
	extends RefCounted
	signal connection(ok: Variant)
	signal details(response: Variant)
	signal purchases_updated(response: Variant)
	signal purchases_found(response: Variant)


class Waiter:
	extends RefCounted
	signal finished
	var done := false
	var value: Variant = null

	func finish(result: Variant) -> void:
		if not done:
			done = true
			value = result
			finished.emit()

	## Coroutine: the value, once it came (or null after the timeout).
	func result() -> Variant:
		if not done:
			await finished
		return value


# --- Where purchases happen ----------------------------------------------------------------------

## The billing plugin's singleton, or null (web, desktop, editor, an Android build without it).
static func billing() -> Object:
	var found: Object = test_billing if test_billing != null else (Engine.get_singleton(BILLING) if Engine.has_singleton(BILLING) else null)
	if found != _billing:
		_billing = found
		_connected = false
		_details.clear()
		if found != null:
			_hook(found)
	return _billing


## True where purchases happen in the game: the Android app with Google Play Billing, or the Steam
## build with Steam running.
static func native() -> bool:
	return billing() != null or SteamApp.running()


## "google_play" (the Android app), "steam" (the Steam build), "web" (the browser) or "none" (other
## desktop and editor builds).
static func storefront() -> String:
	if billing() != null:
		return "google_play"
	if SteamApp.running():
		return "steam"
	return "web" if OS.has_feature("web") or test_web else "none"


## Whether the server can take this build's purchases (GET /api/config "store").
static func server_ready() -> bool:
	return store_live(storefront())


## Whether purchases happen here: the Android app, the Steam build, or the web game once the server
## sells there (the studio website's checkout).
static func sells_here() -> bool:
	return native() or web_sells()


## The web game sells through the studio website's checkout (GCash in pesos, or PayPal).
static func web_sells() -> bool:
	return storefront() == "web" and store_live("web")


## Whether a store sells on the server now ("google_play", "steam", "web").
static func store_live(store: String) -> bool:
	var info: Variant = ServerConfig.get_value("store", {})
	return info is Dictionary and bool((info as Dictionary).get(store, false))


static func reset_for_tests() -> void:
	test_billing = null
	test_web = false
	last_checkout_url = ""
	_billing = null
	_bridge = null
	_connected = false
	_details.clear()
	_busy = false


# --- Prices ------------------------------------------------------------------------------------

## The Play product that sells something of this price ("" when none does).
static func tier_for(cents: int) -> String:
	if cents < CosmeticCatalog.MIN_CENTS or cents > CosmeticCatalog.MAX_CENTS or cents % 100 != 0:
		return ""
	return TIERS[cents / 100 - 1]


## A price to show: Play's localized one for the product in the Android app ("₱279.00"), pesos in
## the web game ("₱290"), else US dollars ("$5.00").
static func price_text(cents: int, product := "") -> String:
	if web_sells() and product != REMOVE_ADS:
		return peso_text(cents)
	if product == "":
		product = tier_for(cents)
	var details: Dictionary = _details.get(product, {})
	var offers: Variant = details.get("one_time_purchase_offer_details_list")
	if offers is Array and not (offers as Array).is_empty() and offers[0] is Dictionary:
		var formatted := str((offers[0] as Dictionary).get("formatted_price", ""))
		if formatted != "":
			return formatted
	return CosmeticCatalog.usd(cents)


## What this player pays for a cosmetic now, in cents (0: free or owned). A Featured Board costs
## only what's missing.
static func item_cents(category: String, slug: String) -> int:
	if category == "bundle":
		return FeaturedBoards.set_cents(slug)
	return Loadout.price_cents(category, slug)


## A US price in pesos, as the server charges it on the web: whole pesos, rounded up, at its rate.
static func peso_text(cents: int) -> String:
	var rate := maxf(1.0, float(ServerConfig.get_value("php_per_usd", 58.0)))
	var pesos := int(ceil(snappedf(cents / 100.0 * rate, 0.0001)))
	var digits := str(pesos)
	var grouped := ""
	while digits.length() > 3:
		grouped = "," + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	return "₱" + digits + grouped


static func item_price_text(category: String, slug: String) -> String:
	return price_text(item_cents(category, slug))


static func remove_ads_text() -> String:
	return price_text(REMOVE_ADS_CENTS, REMOVE_ADS)


# --- Buying ----------------------------------------------------------------------------------------

## Coroutine: buys a cosmetic. Free ones and everything in test mode are claimed straight away
## (Loadout.buy); paid ones go through Google Play in the Android app and through Steam in the Steam
## build. Elsewhere it explains where to buy it and resolves to {ok: false, error: "android_only"}.
## Resolves to {ok, status, data, error}; data.status is "completed", or "pending" while a payment is
## still on its way.
static func buy_item(ui: UIRoot, category: String, slug: String) -> Dictionary:
	if Loadout.test_mode() or item_cents(category, slug) <= 0:
		var free: Dictionary = await Loadout.buy(category, slug)
		_announce(ui, free, "")
		return free
	var name := _item_name(category, slug)
	if not sells_here():
		if ui:
			open_android_only(ui, name, item_price_text(category, slug))  # Logged in or not.
		return _fail(0, "android_only")
	if not ApiManager.is_logged_in():
		if ui:
			ui.require_login("shop")
		return _fail(401, "Log in to buy.")
	if web_sells():
		return await _web_checkout(ui, category, slug, name)
	var cents := item_cents(category, slug)  # Before: once owned it's free.
	var res := await _checkout({"category": category, "slug": slug})
	if res.ok:
		Analytics.purchase(category, slug, cents, str(res.data.get("order_id", "")))
	_announce(ui, res, "")  # The screen says it's unlocked.
	return res


## Coroutine: buys No Ads ($1, once) in the Android app. Same answers as buy_item(). Steam has no ads,
## so it isn't sold there.
static func buy_remove_ads(ui: UIRoot) -> Dictionary:
	if Ads.ad_free():
		return {"ok": true, "status": 200, "data": {"ad_free": true}, "error": ""}
	if storefront() == "steam":
		if ui:
			ui.toast("There are no ads on Steam.", AppTheme.BLUE)
		return _fail(0, "no_ads_on_steam")
	if not native():
		if ui:
			open_android_only(ui, "No Ads", remove_ads_text())
		return _fail(0, "android_only")
	if not ApiManager.is_logged_in():
		if ui:
			ui.require_login("settings")
		return _fail(401, "Log in to remove ads.")
	var res := await _checkout({"product": REMOVE_ADS})
	_announce(ui, res, "Ads are gone for good. Thank you!")
	return res


## Coroutine: sends every purchase Play still holds to the server (No Ads after a reinstall, a
## purchase whose check never arrived), which grants what this account paid for; in the Steam build
## the server finishes the Steam orders a closed game left open. `quiet` skips the toasts (the
## automatic check after logging in).
static func restore(ui: UIRoot, quiet := false) -> Dictionary:
	if not native() or not ApiManager.is_logged_in():
		if ui and not quiet:
			ui.toast("Restore purchases works in the Android app and on Steam." if not native() else "Log in first.", AppTheme.BLUE)
		return _fail(0, "android_only")
	if storefront() == "steam":
		return await _steam_restore(ui, quiet)
	if not await _connect():
		return _quiet_fail(ui, quiet, Lang.t("Google Play isn't available right now (%s).") % last_problem)
	var wait := wait_for(_bridge.purchases_found, QUERY_SECONDS)
	billing().call("queryPurchases", "inapp", false)
	var found: Variant = await wait.result()
	if not found is Dictionary or int((found as Dictionary).get("response_code", -1)) != RESPONSE_OK:
		return _quiet_fail(ui, quiet, "Couldn't read your Google Play purchases. Please try again.")
	var held: Array = []
	for purchase: Variant in (found as Dictionary).get("purchases", []):
		if purchase is Dictionary and int(purchase.get("purchase_state", 0)) == STATE_PURCHASED:
			for product: Variant in purchase.get("product_ids", []):
				held.append({"product_id": str(product), "purchase_token": str(purchase.get("purchase_token", ""))})
	if held.is_empty():
		if ui and not quiet:
			ui.toast("No purchases to restore.", AppTheme.BLUE)
		return {"ok": true, "status": 200, "data": {"results": []}, "error": ""}
	var res: Dictionary = await ApiManager.store_restore(held)
	if not res.ok:
		return _quiet_fail(ui, quiet, res.error)
	Loadout.apply_inventory(res.data)
	var restored := 0
	var results: Array = res.data.get("results", [])
	for i in results.size():
		var result: Variant = results[i]
		if not result is Dictionary or not str(result.get("status", "")) in ["completed", "restored"]:
			continue  # Pending, or another account's: left in Play for whoever it belongs to.
		restored += 1
		if i < held.size() and str(held[i]["product_id"]) in TIERS:
			billing().call("consumePurchase", held[i]["purchase_token"])  # Granted: the tier can be bought again.
	if ui and not quiet:
		ui.toast((Lang.t("Restored %d purchase.") if restored == 1 else Lang.t("Restored %d purchases.")) % restored if restored > 0 else "Nothing to restore for this account.", AppTheme.MINT if restored > 0 else AppTheme.BLUE)
	return res


## The web game: opens the order and, once the player says yes, leaves for the studio website's
## checkout. Resolves to {ok: false, status: 202, error: "web_checkout"} (the item comes with the
## player's return), or the order's failure.
static func _web_checkout(ui: UIRoot, category: String, slug: String, name: String) -> Dictionary:
	if _busy:
		return _fail(409, "A purchase is already open.")
	_busy = true
	var price := item_price_text(category, slug)
	var res: Dictionary = await ApiManager.store_order({"store": "web", "category": category, "slug": slug})
	_busy = false
	var url := str(res.data.get("checkout_url", "")) if res.ok else ""
	if url == "":
		if ui:
			ui.toast(res.error if not res.ok and res.error != "" else "The checkout couldn't open just now. Please try again.", AppTheme.RED)
		return res if not res.ok else _fail(0, "no_checkout")
	var go := func() -> void:
		last_checkout_url = url
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.location.assign(%s)" % JSON.stringify(url), true)
	if ui:
		ui.confirm(Lang.t("Get %s for %s? You'll pay on our website with GCash or PayPal (GCash adds a small fee for checking your receipt), then come straight back: it unlocks as soon as your payment is confirmed.") % [name, price], "Go to checkout", go, false)
	else:
		go.call()
	return {"ok": false, "status": 202, "data": res.data, "error": "web_checkout"}


## The web game came back from the studio website's checkout (/play/?paid=<order id>): the order id,
## or "" (and the address is tidied, so a reload doesn't say it again).
static func returned_from_checkout() -> String:
	if not OS.has_feature("web"):
		return ""
	var search: Variant = JavaScriptBridge.eval("window.location.search", true)
	if not search is String or not (search as String).contains("paid="):
		return ""
	var order := ""
	for pair in (search as String).trim_prefix("?").split("&", false):
		if pair.begins_with("paid="):
			order = pair.trim_prefix("paid=").uri_decode()
	JavaScriptBridge.eval("history.replaceState(null, '', window.location.pathname + window.location.hash)", true)
	return order if order != "" else "paid"


## The order, the store's checkout (Play's purchase sheet, or Steam's approval), then the server's check.
static func _checkout(body: Dictionary) -> Dictionary:
	if _busy:
		return _fail(409, "A purchase is already open.")
	_busy = true
	var res: Dictionary
	if storefront() == "steam":
		res = await _run_steam_checkout(body)
	else:
		res = await _run_checkout(body)
	_busy = false
	return res


static func _run_checkout(body: Dictionary) -> Dictionary:
	if not await _connect():
		return _fail(503, Lang.t("Google Play isn't available right now (%s). Please try again.") % last_problem)
	var order_res: Dictionary = await ApiManager.store_order(body)
	if not order_res.ok:
		return order_res
	var order: Dictionary = order_res.data
	var product := str(order.get("product_id", ""))
	var order_id := str(order.get("order_id", ""))
	if not _details.has(product):
		await _query_details([product])
	if not _details.has(product):
		return _fail(503, "That price isn't set up in Google Play yet.")
	var plugin := billing()
	plugin.call("setObfuscatedAccountId", order_id)
	plugin.call("setObfuscatedProfileId", order_id)
	var wait := wait_for(_bridge.purchases_updated, CHECKOUT_SECONDS)
	var launch: Variant = plugin.call("purchase", product, "", "", false)
	if launch is Dictionary and (launch as Dictionary).has("response_code") and int(launch["response_code"]) != RESPONSE_OK:
		return _fail(0, "Google Play couldn't open the purchase.")  # The wait just times out.
	var update: Variant = await wait.result()
	if not update is Dictionary:
		return _fail(0, "The purchase timed out.")
	var code := int((update as Dictionary).get("response_code", -1))
	if code == RESPONSE_USER_CANCELED:
		return {"ok": false, "status": 0, "data": {"cancelled": true}, "error": ""}
	if code != RESPONSE_OK:
		return _fail(0, Lang.t("Google Play couldn't finish the purchase (%d).") % code)
	for purchase: Variant in (update as Dictionary).get("purchases", []):
		if purchase is Dictionary and Array(purchase.get("product_ids", [])).has(product):
			if int(purchase.get("purchase_state", 0)) == STATE_PENDING:
				return {"ok": false, "status": 202, "data": {"status": "pending"}, "error": ""}
			return await _verify(order_id, product, str(purchase.get("purchase_token", "")))
	return _fail(0, "Google Play didn't return the purchase.")


## The server's check; on success the new inventory, then the Play side is finished.
static func _verify(order_id: String, product: String, token: String) -> Dictionary:
	var res: Dictionary = await ApiManager.store_verify(order_id, product, token)
	if res.status == 202:
		return {"ok": false, "status": 202, "data": res.data, "error": ""}
	if not res.ok:
		return res
	Loadout.apply_inventory(res.data)
	if product in TIERS and not bool(res.data.get("consumed", true)):
		billing().call("consumePurchase", token)  # The server couldn't: so it can be bought again.
	elif product == REMOVE_ADS and not bool(res.data.get("acknowledged", true)):
		billing().call("acknowledgePurchase", token)
	return res


# --- Steam ---------------------------------------------------------------------------------------

## The Steam build: a Web API ticket says which Steam account pays; the server opens the order with
## Steam, which asks the player in its overlay; once they approve, the server finalizes it (the money
## moves) and grants the item. An order they never answer is finished or given up by restore().
static func _run_steam_checkout(body: Dictionary) -> Dictionary:
	var ticket := await SteamApp.web_ticket()
	if ticket == "":
		return _fail(503, "Steam isn't available right now. Please try again.")
	var order_res: Dictionary = await ApiManager.store_order(body.merged({"store": "steam", "steam_ticket": ticket}))
	if not order_res.ok:
		return order_res
	var order: Dictionary = order_res.data
	var approved: Variant = await SteamApp.authorization(str(order.get("steam_order_id", "")), CHECKOUT_SECONDS)
	if approved == null:
		return _fail(0, "The purchase timed out.")
	if not approved:
		return {"ok": false, "status": 0, "data": {"cancelled": true}, "error": ""}
	var res: Dictionary = await ApiManager.store_steam_finalize(str(order.get("order_id", "")))
	if res.status == 202:
		return {"ok": false, "status": 202, "data": res.data, "error": ""}
	if res.ok:
		Loadout.apply_inventory(res.data)
	return res


static func _steam_restore(ui: UIRoot, quiet: bool) -> Dictionary:
	var res: Dictionary = await ApiManager.store_steam_restore()
	if not res.ok:
		return _quiet_fail(ui, quiet, res.error)
	Loadout.apply_inventory(res.data)
	var restored := 0
	for result: Variant in res.data.get("results", []):
		if result is Dictionary and str(result.get("status", "")) == "completed":
			restored += 1
	if ui and not quiet:
		ui.toast((Lang.t("Restored %d purchase.") if restored == 1 else Lang.t("Restored %d purchases.")) % restored if restored > 0 else "Nothing to restore for this account.", AppTheme.MINT if restored > 0 else AppTheme.BLUE)
	return res


static func _announce(ui: UIRoot, res: Dictionary, success: String) -> void:
	if ui == null:
		return
	if res.ok:
		ui.toast(success, AppTheme.MINT)  # "" shows nothing.
	elif res.status == 202:
		ui.toast(Lang.t("Payment pending: it's yours as soon as %s confirms it.") % ("Steam" if storefront() == "steam" else "Google Play"), AppTheme.BLUE)
	elif res.status == 401:
		ui.require_login("shop")
	elif str(res.get("error", "")) != "":
		ui.toast(str(res.error), AppTheme.RED)


# --- Google Play Billing -----------------------------------------------------------------------

static func _hook(plugin: Object) -> void:
	_bridge = Bridge.new()
	var bridge := _bridge
	# Always: an Android plugin's methods live in Java, so has_method() can't see them (it said no on
	# phones, initPlugin never ran and every purchase ended in "Google Play isn't available").
	plugin.call("initPlugin")
	plugin.connect("connected", func() -> void:
		_connected = true
		bridge.connection.emit(true))
	plugin.connect("connect_error", func(code: int, message: String) -> void:
		last_problem = "code %d%s" % [code, (": " + message.trim_suffix(".")) if message != "" else ""]
		bridge.connection.emit(false))
	plugin.connect("disconnected", func() -> void: _connected = false)
	plugin.connect("query_product_details_response", func(response: Dictionary) -> void: bridge.details.emit(response))
	plugin.connect("on_purchase_updated", func(response: Dictionary) -> void: bridge.purchases_updated.emit(response))
	plugin.connect("query_purchases_response", func(response: Dictionary) -> void: bridge.purchases_found.emit(response))


## Coroutine: connects to Google Play (once) and loads the products' local prices.
static func _connect() -> bool:
	var plugin := billing()
	if plugin == null:
		last_problem = "no billing plugin"
		return false
	if not _connected:
		last_problem = ""
		var wait := wait_for(_bridge.connection, CONNECT_SECONDS)
		plugin.call("startConnection")
		var ok: Variant = await wait.result()
		if not (ok is bool and ok):
			if last_problem == "":
				last_problem = "no answer"
			return false
		_connected = true
	if _details.is_empty():
		await _query_details(TIERS + [REMOVE_ADS])
	return true


## Coroutine: Play's product details (with local prices) for these products.
static func _query_details(products: Array) -> void:
	var wait := wait_for(_bridge.details, QUERY_SECONDS)
	billing().call("queryProductDetails", PackedStringArray(products), "inapp")
	var response: Variant = await wait.result()
	if response is Dictionary and int((response as Dictionary).get("response_code", -1)) == RESPONSE_OK:
		for details: Variant in (response as Dictionary).get("product_details", []):
			if details is Dictionary:
				_details[str(details.get("product_id", ""))] = details


## `sig`'s next first argument, or null after `seconds`: `var wait := wait_for(...)` before starting
## what emits it, then `await wait.result()`. The timer's callback keeps the waiter alive until then.
static func wait_for(sig: Signal, seconds: float) -> Waiter:
	var waiter := Waiter.new()
	var relay := func(value: Variant) -> void: waiter.finish(value)
	sig.connect(relay, CONNECT_ONE_SHOT)
	var tree := Engine.get_main_loop() as SceneTree
	tree.create_timer(seconds).timeout.connect(func() -> void:
		if sig.get_object() != null and sig.is_connected(relay):  # Its object may be gone by now.
			sig.disconnect(relay)
		waiter.finish(null))
	return waiter


static func _item_name(category: String, slug: String) -> String:
	if category == "bundle":
		return FeaturedBoards.name_of(slug)
	return str(CosmeticCatalog.info(category, slug).get("name", slug.capitalize()))


static func _fail(status: int, error: String) -> Dictionary:
	return {"ok": false, "status": status, "data": {}, "error": error}


static func _quiet_fail(ui: UIRoot, quiet: bool, error: String) -> Dictionary:
	if ui and not quiet:
		ui.toast(error, AppTheme.RED)
	return _fail(0, error)


# --- Messaging -------------------------------------------------------------------------------------

## Outside the Android app and the Steam build: where this can be bought. Shows the price; nothing is
## attempted.
static func open_android_only(ui: UIRoot, item_name: String, price: String) -> void:
	var card := AppTheme.card()
	var box := AppTheme.vbox(12)
	card.add_child(box)
	box.add_child(ProfileUi.heading("Get it in the app or on Steam" if store_live("steam") else "Get it in the Android app", 26))
	var line := AppTheme.hbox(10)
	var name_label := AppTheme.label(item_name, "", 20)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_child(name_label)
	var pill := AppTheme.pill(price, AppTheme.MINT, AppTheme.INK, 18)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(pill)
	box.add_child(line)
	box.add_child(ProfileUi.wrap(android_only_text(), 16))
	box.add_child(ProfileUi.note("Coming soon on the web.", 15))
	box.add_child(AppTheme.button("OK", "Primary", ui.close_dialog, 50))
	ProfileUi.overlay(ui, card, 460)


## Why the browser can't sell (yet). Steam is named once it sells.
static func android_only_text() -> String:
	var where := Lang.t("Android app and on Steam") if store_live("steam") else Lang.t("Android app")
	return Lang.t("Shop items are sold in the Salpak Generals %s for now. Buy it there with this account and it's yours here too.") % where


## The Buy button's words outside the Android app: the price and where it's sold.
static func elsewhere_label(price: String) -> String:
	return Lang.t("%s · Android app") % price


## A Buy button's words: "Buy  ·  $3.00" where it sells (the Android app, the Steam build, "Buy  ·
## ₱290" in the web game); elsewhere the price and where it's sold ("$3.00 · Android app").
static func buy_label(verb: String, price: String) -> String:
	return "%s  ·  %s" % [verb, price] if sells_here() else elsewhere_label(price)
