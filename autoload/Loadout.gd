extends Node
## The player's equipped cosmetics: one slug per category (see CosmeticCatalog) plus up to three
## table toppers. Saved on this device in user://loadout.cfg and, when logged in, synced to the
## account so opponents see the visible ones online (auras, territory, chips, shapes, toppers...).
##
## Shop state lives here too: which items the player owns and what they cost, from the server
## (GET /api/shop/items, /api/shop/inventory). Cosmetics cost real money (US cents, see
## CosmeticCatalog.price_cents; bought through Store) and the basic ones are free. While the admin
## keeps the shop in test mode (ServerConfig "shop_test_mode") everything is free, owned and
## equippable without logging in.

signal changed(category: String, slug: String)
signal toppers_changed
signal shop_updated

const FILE := "user://loadout.cfg"
const DEFAULTS := {
	"arena": "classic",
	"board": "board_mahogany",
	"territory": "default",
	"chip": "pieces_classic_wood",
	"icons": "classic",
	"aura": "none",
	"glow": "none",
	"trail": "none",
	"kill": "classic",
	"shape": "shape_classic",
	"ambience": "none",
	"clip": "clip_classic",
	"move": "move_hop",
	"finale": "finale_jump",
	"entrance": "entrance_drop",
	"ui_theme": "candy",
}
## Slots that are the player's own settings rather than part of their board's look (the interface
## theme, see UiThemes): Randomize and Reset leave them alone, random looks (the practice AI) keep
## the default, and a player who isn't logged in keeps the one they picked on this device.
const PERSONAL := ["ui_theme"]
## Categories the player can wear several of at once: each clash plays one of them, picked the same
## on both players' screens (Board3D.pick_for_clash). items[category] stays the first of them.
const POOLS := {"kill": "kills", "clip": "clips"}
const MAX_POOL := 12
const FLAG_DIR := "user://flags"

var items: Dictionary = _fresh()
## Server shop data: "category/slug" -> {price, featured, season, available_until, ...}.
var shop_items: Dictionary = {}
var _owned: Dictionary = {}  # "category/slug" -> true
var _shop_loaded := false
var _server_test_mode: Variant = null  # The shop endpoints' own test_mode flag, once known.
var _push_pending := false


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) == OK:
		for category: String in DEFAULTS:
			var slug: Variant = cfg.get_value("loadout", category, DEFAULTS[category])
			if slug is String and _known(category, slug):
				items[category] = slug
		items["toppers"] = ToppersLibrary.sanitize(cfg.get_value("loadout", "toppers", {}))
		items["decors"] = DecorLibrary.sanitize(cfg.get_value("loadout", "decors", {}))
		for category: String in POOLS:
			items[POOLS[category]] = _clean_pool(category, cfg.get_value("loadout", POOLS[category], []), items[category])
	items["ui_theme"] = AppTheme.theme_id  # Kept with the settings, where the UI reads it at start.
	ApiManager.auth_changed.connect(_on_auth_changed)
	# The Android app: a purchase a closed app never finished is granted on the next start.
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if ApiManager.is_logged_in() and Store.native() and Store.auto_restore:
			Store.restore(null, true))
	ServerConfig.changed.connect(func() -> void: shop_updated.emit())


func _on_auth_changed(logged_in: bool) -> void:
	_owned.clear()
	_shop_loaded = false
	if logged_in:
		_adopt_account_theme()
		_push()
	await refresh_shop()
	if logged_in and Store.native() and Store.auto_restore:
		Store.restore(null, true)  # Purchases a closed app never finished, No Ads on a new device.


func get_item(category: String) -> String:
	return items.get(category, DEFAULTS.get(category, ""))


func equip(category: String, slug: String) -> void:
	if not DEFAULTS.has(category) or not _known(category, slug) or not owns(category, slug):
		return
	items[category] = slug
	if POOLS.has(category):
		items[POOLS[category]] = [slug]  # Equipping one on its own replaces the mix.
	_save()
	changed.emit(category, slug)
	_push()


func reset() -> void:
	for category: String in DEFAULTS:
		if not category in PERSONAL:
			equip(category, DEFAULTS[category])
	set_toppers({"slots": []})
	set_decors({"items": []})


func randomize_all() -> void:
	var picked := random_loadout(true)
	for category: String in DEFAULTS:
		if not category in PERSONAL:
			equip(category, picked[category])
	set_toppers(picked["toppers"])
	set_decors(picked["decors"])


# --- Kills and clips: several worn at once ---------------------------------------------------

## Everything worn in `category`: for kills and clips (POOLS) every one in the mix, else the one item.
func worn(category: String) -> Array:
	if POOLS.has(category):
		return _clean_pool(category, items.get(POOLS[category], []), get_item(category))
	return [get_item(category)]


func is_worn(category: String, slug: String) -> bool:
	return worn(category).has(slug)


## Kills and clips: puts `slug` in the mix (owned ones only, at most MAX_POOL).
func add_worn(category: String, slug: String) -> void:
	if not POOLS.has(category):
		equip(category, slug)
		return
	var pool := worn(category)
	if pool.has(slug) or not _known(category, slug) or not owns(category, slug):
		return
	if pool.size() == 1 and pool[0] == DEFAULTS[category]:
		pool.clear()  # The free default makes way for the first one the player picks.
	pool.append(slug)
	_set_pool(category, pool.slice(maxi(0, pool.size() - MAX_POOL)), slug)


## Kills and clips: in the mix or out of it (one always stays worn).
func toggle_worn(category: String, slug: String) -> void:
	var pool := worn(category)
	if not pool.has(slug):
		add_worn(category, slug)
	elif pool.size() > 1:
		pool.erase(slug)
		_set_pool(category, pool, slug)


func _set_pool(category: String, pool: Array, slug: String) -> void:
	items[POOLS[category]] = pool
	items[category] = pool[0]
	_save()
	changed.emit(category, slug)
	_push()


## A mix of known items, without repeats, never empty (`first` when nothing is left).
static func _clean_pool(category: String, raw: Variant, first: String) -> Array:
	var known := CosmeticCatalog.items(category)
	var pool: Array = []
	if raw is Array:
		for slug: Variant in raw:
			if slug is String and not pool.has(slug) and (known.is_empty() or known.has(slug) or slug == DEFAULTS[category]):
				pool.append(slug)
	if pool.is_empty():
		pool.append(first)
	return pool.slice(0, MAX_POOL)


# --- Toppers -------------------------------------------------------------------------------------

func get_toppers() -> Dictionary:
	return items.get("toppers", {"slots": []})


## Replaces the toppers (at most three; unknown or unowned items are dropped).
func set_toppers(config: Variant) -> void:
	var clean := ToppersLibrary.sanitize(config)
	clean["slots"] = (clean["slots"] as Array).filter(func(s: Dictionary) -> bool: return owns("topper", s["slug"]))
	items["toppers"] = clean
	_save()
	toppers_changed.emit()
	changed.emit("toppers", "")
	_push()


# --- Table decors --------------------------------------------------------------------------------

func get_decors() -> Dictionary:
	return items.get("decors", {"items": []})


## Replaces the table decors (at most six; unknown or unowned items are dropped). Places are kept as
## given; each arena settles clashes with its own props when it shows them (Decors3D).
func set_decors(config: Variant) -> void:
	var clean := DecorLibrary.sanitize(config)
	clean["items"] = (clean["items"] as Array).filter(func(i: Dictionary) -> bool: return owns("decor", i["slug"]))
	items["decors"] = clean
	_save()
	changed.emit("decors", "")
	_push()


## Keeps a flag picture on this device (logged out, or until the upload finishes). Returns its path.
func save_local_flag_image(image: Image) -> String:
	DirAccess.make_dir_recursive_absolute(FLAG_DIR)
	var path := "%s/flag_%d.png" % [FLAG_DIR, Time.get_ticks_msec()]
	image.save_png(path)
	return path


# --- Shop ----------------------------------------------------------------------------------------

func test_mode() -> bool:
	if _server_test_mode != null:
		return bool(_server_test_mode)
	return bool(ServerConfig.get_value("shop_test_mode", true))


func owns(category: String, slug: String) -> bool:
	if test_mode() or CosmeticCatalog.is_free(category, slug):
		return true
	var key := "%s/%s" % [category, slug]
	return _owned.has(key) or bool(shop_items.get(key, {}).get("is_default", false))


## Price in US cents: the server's (admins can override it), else the catalogue's. 0 for the basic
## items. A Featured Board's full price (FeaturedBoards.set_cents is what this player would pay).
func price_cents(category: String, slug: String) -> int:
	if category != "bundle" and CosmeticCatalog.is_free(category, slug):
		return 0
	var server: Dictionary = shop_items.get("%s/%s" % [category, slug], {})
	if bool(server.get("is_default", false)):
		return 0
	if server.get("price_cents") != null and int(server["price_cents"]) > 0:
		return int(server["price_cents"])
	if category == "bundle":
		return FeaturedBoards.default_cents(slug)
	return CosmeticCatalog.price_cents(category, slug)


## Server info for an item ({featured, season, available_until, ...}) or {}.
func shop_info(category: String, slug: String) -> Dictionary:
	return shop_items.get("%s/%s" % [category, slug], {})


## The occasion a seasonal item belongs to ("halloween", ...), or "".
func season_of(category: String, slug: String) -> String:
	var server: Variant = shop_info(category, slug).get("season")
	if server != null and str(server) != "":
		return str(server)
	return str(CosmeticCatalog.info(category, slug).get("season", ""))


## Whether an item can be bought today. Seasonal items sell only during their occasion; the server
## decides (`available` in /api/shop/items), and offline the yearly window in Seasons does. Retired
## items (CosmeticCatalog.is_retired) are never sold again.
func available(category: String, slug: String) -> bool:
	if CosmeticCatalog.is_retired(category, slug):
		return false
	var server: Dictionary = shop_info(category, slug)
	if server.has("available") and server["available"] != null:
		return bool(server["available"])
	var season := season_of(category, slug)
	return season == "" or Seasons.is_live(season)


## "Oct 15": when an off-season item is back on sale ("" when it is on sale).
func returns_text(category: String, slug: String) -> String:
	if available(category, slug):
		return ""
	var at: Variant = shop_info(category, slug).get("returns_at")
	if at != null and str(at).length() >= 10:
		var iso := str(at)
		return "%s %d" % [Seasons.MONTHS[clampi(int(iso.substr(5, 2)) - 1, 0, 11)], int(iso.substr(8, 2))]
	return Seasons.returns_text(season_of(category, slug))


## Server items of a type the client doesn't render as a cosmetic (guild charters, shoutouts...).
func server_items_of(type: String) -> Array:
	return shop_items.values().filter(func(i: Dictionary) -> bool: return str(i.get("type", "")) == type or str(i.get("category", "")) == type)


## Coroutine: loads prices (public) and, when logged in, what the player owns.
func refresh_shop() -> void:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/shop/items", null, false)
	if res.ok:
		shop_items.clear()
		for item: Variant in res.data.get("data", []):
			if item is Dictionary:
				var category := str(item.get("category", ""))
				var slug := str(item.get("item", item.get("slug", "")))
				shop_items["%s/%s" % [category, slug]] = item
		if res.data.has("test_mode"):
			_server_test_mode = bool(res.data["test_mode"])
	if ApiManager.is_logged_in():
		var inv: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/shop/inventory")
		if inv.ok:
			_owned.clear()
			var owned: Variant = inv.data.get("owned", {})
			if owned is Dictionary:
				for category: String in owned:
					for slug: Variant in owned[category]:
						_owned["%s/%s" % [category, str(slug)]] = true
			if inv.data.has("test_mode"):
				_server_test_mode = bool(inv.data["test_mode"])
			_take_ad_free(inv.data)
			_shop_loaded = true
	_enforce_ownership()
	shop_updated.emit()


## Coroutine: claims an item that costs nothing here: everything while the shop is in test mode,
## and the free basic items (paid ones go through Store.buy_item, which ends in grant()). Returns
## the request result ({ok, status, error...}).
func buy(category: String, slug: String) -> Dictionary:
	if not ApiManager.is_logged_in():
		return {"ok": false, "status": 401, "data": {}, "error": "Log in to buy."}
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_POST, "/api/shop/purchase", {"category": category, "slug": slug})
	if res.ok:
		_owned["%s/%s" % [category, slug]] = true
		var bundle: Variant = shop_info(category, slug).get("metadata", {})
		if bundle is Dictionary and bundle.get("items") is Array:
			await refresh_shop()  # Bundles grant several items.
		ApiManager.fetch_user()
		shop_updated.emit()
	return res


## Takes a new inventory from the server (a verified store purchase or a restore: the same shape as
## GET /api/shop/inventory) and tells the screens.
func apply_inventory(data: Dictionary) -> void:
	var owned: Variant = data.get("owned")
	if owned is Dictionary:
		_owned.clear()
		for category: String in owned:
			for slug: Variant in owned[category]:
				_owned["%s/%s" % [category, str(slug)]] = true
		_shop_loaded = true
	if data.has("test_mode"):
		_server_test_mode = bool(data["test_mode"])
	_take_ad_free(data)
	shop_updated.emit()


## No Ads rides on the inventory too: the account follows it.
func _take_ad_free(data: Dictionary) -> void:
	if data.has("ad_free") and ApiManager.is_logged_in() and bool(data["ad_free"]) != bool(ApiManager.user.get("ad_free", false)):
		ApiManager._merge_user({"ad_free": bool(data["ad_free"])})


## Outside test mode, items equipped while everything was free fall back to defaults once the
## server says the player doesn't own them.
func _enforce_ownership() -> void:
	if test_mode() or (ApiManager.is_logged_in() and not _shop_loaded):
		return
	for category: String in DEFAULTS:
		if category in PERSONAL and not ApiManager.is_logged_in():
			continue
		if not owns(category, items[category]):
			items[category] = DEFAULTS[category]
			changed.emit(category, items[category])
	var slots: Array = get_toppers()["slots"]
	if slots.any(func(s: Dictionary) -> bool: return not owns("topper", s["slug"])):
		set_toppers(get_toppers())
	if (get_decors()["items"] as Array).any(func(i: Dictionary) -> bool: return not owns("decor", i["slug"])):
		set_decors(get_decors())
	_save()


## On login the interface theme follows the account: the one saved with it replaces this device's
## pick (and, like every slot, goes back to Cartoon Candy if the shop says it isn't owned).
func _adopt_account_theme() -> void:
	var account: Variant = ApiManager.user.get("loadout")
	var slug: Variant = account.get("ui_theme") if account is Dictionary else null
	if slug is String and UiThemes.has(slug) and slug != items["ui_theme"]:
		items["ui_theme"] = slug
		_save()
		changed.emit("ui_theme", slug)


# --- Helpers -------------------------------------------------------------------------------------

## A random full loadout (the practice AI's look, and the Randomize button with `owned_only`).
static func random_loadout(owned_only := false) -> Dictionary:
	var picked := _fresh()
	for category: String in DEFAULTS:
		if category in PERSONAL:
			continue
		var options: Array = CosmeticCatalog.items(category).keys()
		if owned_only:
			options = options.filter(func(s: String) -> bool: return Loadout.owns(category, s))
		if not options.is_empty():
			picked[category] = options.pick_random()
	var toppers := ToppersLibrary.random_config()
	if owned_only:
		toppers["slots"] = (toppers["slots"] as Array).filter(func(s: Dictionary) -> bool: return Loadout.owns("topper", s["slug"]))
	picked["toppers"] = toppers
	picked["decors"] = DecorLibrary.random_config(func(slug: String) -> bool: return not owned_only or Loadout.owns("decor", slug))
	return picked


## Fill gaps in a loadout from someone else (e.g. an opponent) with defaults.
static func complete(loadout: Variant) -> Dictionary:
	var full := _fresh()
	if loadout is Dictionary:
		for category: String in DEFAULTS:
			var slug: Variant = loadout.get(category)
			if slug is String and slug != "":
				full[category] = slug
		full["toppers"] = ToppersLibrary.sanitize(loadout.get("toppers"))
		full["decors"] = DecorLibrary.sanitize(loadout.get("decors"))
	for category: String in POOLS:
		var raw: Variant = loadout.get(POOLS[category]) if loadout is Dictionary else null
		full[POOLS[category]] = _clean_pool(category, raw, full[category])
	return full


static func _fresh() -> Dictionary:
	var d := DEFAULTS.duplicate()
	d["toppers"] = {"slots": []}
	d["decors"] = {"items": []}
	return d


func _known(category: String, slug: String) -> bool:
	var all := CosmeticCatalog.items(category)
	return all.is_empty() or all.has(slug) or slug == DEFAULTS.get(category)


func _save() -> void:
	var cfg := ConfigFile.new()
	for category: String in items:
		cfg.set_value("loadout", category, items[category])
	cfg.save(FILE)


## Debounced: several quick changes become one request. Pictures that only exist on this device
## stay out of the account copy.
func _push() -> void:
	if not ApiManager.is_logged_in() or _push_pending:
		return
	_push_pending = true
	await get_tree().create_timer(0.8).timeout
	_push_pending = false
	if ApiManager.is_logged_in():
		var payload: Dictionary = items.duplicate(true)
		for slot: Dictionary in payload["toppers"]["slots"]:
			if slot.get("flag") is Dictionary:
				(slot["flag"] as Dictionary).erase("local_image")
		ApiManager.save_loadout(payload)
