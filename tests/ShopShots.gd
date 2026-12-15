extends SmokeTestBase
## Shop screenshots: the Featured page, a few categories, search, the detail sheet, Try on My
## Board (an item, a Battle Clip and a Featured Board), Seasonal and More, then a simulated paid
## shop (US dollar prices, Owned, and outside the Android app "Android app" on the Buy buttons). Run it at desktop size and again as a phone (--device=phone_portrait
## with --resolution 390x844). Also exports the catalog for the server when given --catalog=<path>.
## Real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/ShopShots.tscn -- --out=<dir> [--audit] [--catalog=<file>]
## With --api-url=<site> the pictures not on disk come from <site>/play/thumbs (e.g. `php -S` on the
## web repo's public folder), as in the browser.

var _out := "user://shop"
var _catalog := ""
var _catalog_only := false  ## With --catalog: export and quit (headless is fine).


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--catalog="):
			_catalog = arg.trim_prefix("--catalog=")
		elif arg == "--catalog-only":
			_catalog_only = true
	DirAccess.make_dir_recursive_absolute(_out)
	if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--api-url=")):
		ApiManager.base_url = "http://127.0.0.1:9"  # Offline: every request fails fast.
	seed(11)
	await boot()
	if _catalog != "":
		_export_catalog()
		if _catalog_only:
			finish()
			return
	_check_themes()
	var ui: UIRoot = main.get_node("UI")
	var shop: Screen = ui.screen("shop")
	ApiManager.token = "offline-test"  # The shop is for players; requests still fail fast.
	ApiManager.user = {"username": "tester", "credits": 1200}
	ui.show_screen("shop")
	await _shot("shop_featured", 1.2)
	_check_off_season(shop)
	shop.call("_switch", "themes")
	await _shot("shop_themes", 1.0)
	check((shop.get("_content") as Control).get_child_count() > 3, "the Themes tab lists theme shelves")
	(shop.get("_scroll") as ScrollContainer).scroll_vertical = 100000  # The Holidays group: only those on sale.
	await _shot("shop_themes_holidays", 0.6)
	shop.call("_open_theme", "great_wave")
	await _shot("shop_theme_great_wave", 1.0)
	shop.call("_switch", "featured")
	for category: String in ["shape", "move", "entrance", "finale", "kill", "ambience", "topper", "decor"]:
		shop.call("_switch", category)
		await _shot("shop_%s" % category, 1.0)
	await _check_country_flags(shop)
	await _check_decors(ui, shop)
	var shop_search: LineEdit = shop.get("_shop_search")
	shop_search.text = "snow"
	shop_search.text_changed.emit("snow")
	await _shot("shop_search", 0.8)
	shop.call("_switch", "shape")
	shop.call("_open_sheet", "shape", "shape_wish_orb")
	await _shot("shop_sheet", 1.0)
	shop.call("_close_sheet")

	# No on-board preview in the shop: the sheet offers Try on My Board, which shows the item there.
	check(not shop.has_method("_open_preview") and not shop.has_method("_close_preview"), "the shop has no preview mode of its own")
	shop.call("_open_sheet", "clip", "clip_bazooka")
	await _shot("shop_sheet_clip", 0.8)
	var labels := _texts(ui)
	check(labels.contains("Try on My Board") and not labels.contains("Preview"), "the sheet offers Try on My Board, not Preview")
	shop.call("_try_on_board", "clip", "clip_bazooka")
	await _shot("tryon_clip", 1.4)  # My Board plays the Battle Clip.
	check(ui.current_name == "my_board", "Try on opens My Board")
	ui.show_screen("shop")
	await frames(5)
	shop.call("_try_board", "fb_treasure_seas")
	await _shot("tryon_look", 1.6)
	ui.show_screen("shop")
	await frames(5)
	check(not ui.game.visible and (shop.get("_page") as Control).visible, "back to shop: the catalogue covers the screen again")

	# Interface themes: their page, a sheet with Try it, and the whole shop tried on in another theme.
	shop.call("_switch", "ui_theme")
	await _shot("shop_ui_theme", 1.0)
	check(_texts(shop.get("_content") as Control).contains("Neon Cyber"), "the Interface page lists the themes")
	shop.call("_open_sheet", "ui_theme", "neon")
	await _shot("shop_ui_theme_sheet", 0.8)
	check(_texts(ui).contains("Try it") and not _texts(ui).contains("Try on My Board"), "a theme's sheet offers Try it")
	shop.call("_try_theme", "neon")
	await _shot("shop_ui_theme_trying", 1.0)
	shop = ui.screen("shop")  # Rebuilt in the new look.
	check(AppTheme.theme_id == "neon" and ui.is_trying_ui_theme() and ui.current_name == "shop", "Try it puts the theme on the whole shop")
	ui.end_ui_theme_trial(false)
	await frames(3)
	shop = ui.screen("shop")
	check(AppTheme.theme_id == UiThemes.DEFAULT and not ui.is_trying_ui_theme(), "Go back restores the theme")

	shop.call("_switch", "seasonal")
	await _shot("shop_seasonal", 1.2)
	shop.call("_switch", "extras")
	await _shot("shop_extras", 0.6)

	# Paid shop, logged in with 1,200 credits and a couple of owned items.
	Loadout.set("_server_test_mode", false)
	Loadout.shop_items["shape/shape_wish_orb"] = {"category": "shape", "item": "shape_wish_orb", "price_cents": 300, "featured": true}
	Loadout.set("_owned", {"shape/shape_coin": true, "shape/shape_dice": true})
	Loadout.set("_shop_loaded", true)
	Loadout.shop_updated.emit()
	shop.call("_switch", "shape")
	await _shot("shop_paid", 0.8)
	shop.call("_open_sheet", "shape", "shape_coin")
	await _shot("shop_sheet_owned", 0.8)
	shop.call("_close_sheet")
	shop.call("_open_sheet", "shape", "shape_wish_orb")
	await _shot("shop_sheet_paid", 0.8)
	shop.call("_try_on_board", "shape", "shape_wish_orb")
	await _shot("tryon_paid", 1.2)
	check(ui.game.visible, "paid: trying on from the item's sheet shows the board in My Board")
	var try_bar := ui.screen("my_board").get("_try_bar") as Control
	check(_texts(try_bar).contains(Lang.t("%s · Android app") % "$3.00"), "paid: the try bar shows the price and that it's sold in the Android app")
	check(Rect2(Vector2.ZERO, SafeArea.size(ui)).grow(0.5).encloses(try_bar.get_global_rect()),
		"paid: the try bar fits on the screen, its buttons under the name if need be (%s)" % try_bar.get_global_rect())
	ui.show_screen("shop")
	await frames(5)
	shop.call("_switch", FEATURED_KEY)
	await _shot("shop_featured_paid", 0.8)
	shop.call("_switch", "ui_theme")
	await _shot("shop_ui_theme_paid", 0.8)
	var theme_text := _texts(shop.get("_content") as Control)
	check(theme_text.contains("In use") and theme_text.contains("Android app") and theme_text.contains("$2.00"), "paid: Cartoon Candy is in use, the others are for sale (in the Android app)")
	Loadout.set("_server_test_mode", null)
	Loadout.set("_owned", {})
	ApiManager.token = ""
	ui.show_screen("title")
	await frames(3)
	check(ui.game.visible, "leaving the shop brings the board back")
	finish()


const FEATURED_KEY := "featured"


## Table decors: an owned one's sheet offers Place it; trying one on stands it on the table in My
## Board without placing it; the Buhay Pinoy shelf carries its decors.
func _check_decors(ui: UIRoot, shop: Screen) -> void:
	check(CosmeticCatalog.items("decor").size() >= 100, "the shop has at least 100 table decors (%d)" % CosmeticCatalog.items("decor").size())
	shop.call("_open_sheet", "decor", "decor_sari_sari")
	await _shot("shop_sheet_decor", 0.8)
	check(_texts(ui).contains("Place it") and _texts(ui).contains("Try on My Board"), "an owned decor's sheet offers Place it and Try on My Board")
	shop.call("_try_on_board", "decor", "decor_sari_sari")
	await _shot("tryon_decor", 1.6)
	var decors := ui.game.board.decors_of(ui.game.board.my_side)
	var shown: bool = decors != null and decors.items().any(func(i: Dictionary) -> bool: return i["slug"] == "decor_sari_sari")
	var placed: bool = (Loadout.get_decors()["items"] as Array).any(func(i: Dictionary) -> bool: return i["slug"] == "decor_sari_sari")
	check(ui.current_name == "my_board" and shown and not placed, "trying a decor on stands it on the table in My Board, without placing it")
	ui.show_screen("shop")
	await frames(5)
	shop.call("_open_theme", "pinoy_life")
	await _shot("shop_theme_pinoy_life", 1.0)
	check(_texts(shop.get("_content") as Control).contains("Sari-Sari Store"), "the Buhay Pinoy shelf carries its decors")
	shop.call("_switch", "featured")


## Toppers end with a Country Flags section grouped by region (two rows each until Show all), the
## search knows country names and aliases, and the Themes tab has a Flags of the World shelf.
func _check_country_flags(shop: Screen) -> void:
	check(CosmeticCatalog.items("topper").has("topper_country_jp") and CosmeticCatalog.items("topper").has("topper_country_gb_sct")
		and not CosmeticCatalog.items("topper").has("topper_country_ph"), "a topper per country (the Philippines keeps the Philippine Flag)")
	shop.call("_switch", "topper")
	await frames(2)
	var content := shop.get("_content") as Control
	var text := _texts(content)
	check(text.contains("Country Flags") and text.contains(Lang.t("Asia") + "  ·  ") and text.contains(Lang.t("Show all %d %s flags").get_slice("%", 0)),
		"Toppers end with Country Flags by region")  # (In the --lang the screens are in.)
	var cards := content.find_children("*", "ThumbView", true, false).size()
	var flags := CosmeticCatalog.items("topper").keys().filter(func(slug: String) -> bool: return slug.begins_with("topper_country_")).size()
	check(cards < CosmeticCatalog.items("topper").size() - flags / 2, "the country flags aren't all built at once (%d cards)" % cards)
	var title: Control = null
	for label in content.find_children("*", "Label", true, false):
		if (label as Label).text == "Country Flags":
			title = label
	await frames(2)
	if title != null:
		(shop.get("_scroll") as ScrollContainer).scroll_vertical = int(title.get_global_rect().position.y - (shop.get("_scroll") as Control).get_global_rect().position.y)
	await _shot("shop_country_flags", 1.4)
	var more: Button = null
	for b in content.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(Lang.t("Show all %d %s flags").get_slice("%", 0)) and (b as Button).text.contains(Lang.t("Europe")):
			more = b
	var found_more := more != null
	if found_more:
		more.pressed.emit()  # The button frees itself.
		for i in 60:  # ChunkedBuild adds a few rows a frame: fewer columns (phones), more frames.
			await frames(1)
			if _texts(content).contains("Sweden Flag"):
				break
	check(found_more and _texts(content).contains("Sweden Flag"), "Show all adds the rest of a region")
	var shop_search: LineEdit = shop.get("_shop_search")
	for query: String in ["usa", "pilipinas", "scotland"]:
		shop_search.text = query
		shop_search.text_changed.emit(query)
		await frames(2)
	check(_texts(content).contains("Scotland Flag"), "searching finds countries by name")
	shop_search.text = "usa"
	shop_search.text_changed.emit("usa")
	await _shot("shop_search_country", 1.0)
	check(_texts(content).contains("United States Flag"), "searching finds countries by alias (USA)")
	shop_search.text = ""
	shop_search.text_changed.emit("")
	shop.call("_open_theme", "country_flags")
	await _shot("shop_theme_flags", 1.2)
	check(_texts(content).contains("Flags of the World") and _texts(content).contains("World Flags"), "the Themes tab has a Flags of the World shelf")


## Off-season holidays stay out of the shop: their items, Featured Boards and theme shelves come
## back by themselves when the holiday does. Here the server says Halloween is on sale and
## Valentine's Day is not, whatever today's date is.
func _check_off_season(shop: Screen) -> void:
	var saved: Dictionary = Loadout.shop_items.duplicate(true)
	var off: Array = []
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category: String = entry["key"]
		for slug: String in CosmeticCatalog.slugs(category):
			var season := CosmeticCatalog.season_of(category, slug)
			if season in ["valentines", "halloween"]:
				var key := "%s/%s" % [category, slug]
				var info: Dictionary = (Loadout.shop_items.get(key, {}) as Dictionary).duplicate()
				info["available"] = season == "halloween"
				Loadout.shop_items[key] = info
				if season == "valentines":
					off.append([category, slug])
	Loadout.shop_items["bundle/fb_valentines"] = {"available": false}
	Loadout.shop_items["bundle/fb_halloween"] = {"available": true}
	check(not off.is_empty(), "there are Valentine's items to hide (%d)" % off.size())
	check((shop.call("_season_items", "valentines") as Array).is_empty() and not (shop.call("_season_items", "halloween") as Array).is_empty(),
		"Seasonal: only the holiday on sale is listed")
	check(not shop.call("_theme_shown", "valentines") and shop.call("_theme_shown", "halloween") and shop.call("_theme_shown", "great_wave"),
		"Themes: the off-season holiday shelf is hidden; on-sale holidays and every collection stay")
	var leaked := off.filter(func(pair: Array) -> bool: return (shop.call("_shown_slugs", pair[0]) as Array).has(pair[1]))
	check(leaked.is_empty(), "category grids and search skip off-season items %s" % [leaked])
	var boards: Array = shop.call("_carousel_boards")
	check(not boards.has("fb_valentines") and boards.has("fb_halloween") and boards.has("fb_great_wave"), "Featured Boards: off-season sets are hidden")
	shop.call("_switch", "seasonal")
	var text := _texts(shop.get("_content") as Control)
	check(not text.contains("Returns") and not text.contains("Valentine"), "the Seasonal tab has no off-season cards")
	shop.call("_switch", "themes")
	text = _texts(shop.get("_content") as Control)
	check(not text.contains("Valentine") and text.contains("Halloween"), "the Themes tab lists only on-sale holidays")
	var shop_search: LineEdit = shop.get("_shop_search")
	shop_search.text = "love"
	shop_search.text_changed.emit("love")
	text = _texts(shop.get("_content") as Control)
	var found := off.filter(func(pair: Array) -> bool: return text.contains(str(CosmeticCatalog.info(pair[0], pair[1]).get("name", "?"))))
	check(found.is_empty(), "search finds no off-season items %s" % [found])
	shop_search.text = ""
	shop_search.text_changed.emit("")
	Loadout.shop_items = saved
	shop.call("_switch", "featured")


## Every label's and button's text under `node`, joined.
func _texts(node: Node) -> String:
	var out := ""
	for child in node.find_children("*", "", true, false):
		if child is Label:
			out += (child as Label).text + "
"
		elif child is Button:
			out += (child as Button).text + "
"
		elif child is RichTextLabel:  # Words with the coin (EconomyUi.coin_text), on buttons too.
			out += (child as RichTextLabel).get_parsed_text() + "
"
	return out


## docs/cosmetics_catalog.json for the server: {category: {label, items: {slug: {name, rarity, desc,
## price_cents, season?, collection?, retired?}}}}. price_cents is the real-money price (CosmeticCatalog,
## 0 for the free basic items); Featured Boards also list their items' server slugs.
## Headless export only: godot --headless --path . res://tests/ShopShots.tscn -- --catalog=<file> --catalog-only
## Every item has a known theme, every theme a Featured Board, and every set only real items.
func _check_themes() -> void:
	var unknown: Array = []
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		for slug: String in CosmeticCatalog.slugs(entry["key"]):
			if not Collections.exists(CosmeticCatalog.collection_of(entry["key"], slug)):
				unknown.append("%s/%s" % [entry["key"], slug])
	check(unknown.is_empty(), "every item's theme is known %s" % [unknown])
	var bare: Array = Collections.listed().filter(func(t: String) -> bool:
		return FeaturedBoards.of_theme(t).is_empty() and not Collections.LIST.get(t, {}).get("no_set", false))
	check(bare.is_empty(), "every theme has a Featured Board %s" % [bare])
	var broken: Array = []
	for set_slug: String in FeaturedBoards.all():
		for pair: Array in FeaturedBoards.items(set_slug):
			if CosmeticCatalog.info(pair[0], pair[1]).is_empty():
				broken.append("%s: %s/%s" % [set_slug, pair[0], pair[1]])
			elif FeaturedBoards.season_of(set_slug) == "" and CosmeticCatalog.season_of(pair[0], pair[1]) != "":
				broken.append("%s: seasonal %s" % [set_slug, pair[1]])
	check(broken.is_empty(), "Featured Boards only use real, all-year items (holiday sets excepted) %s" % [broken])


func _export_catalog() -> void:
	var out: Dictionary = {}
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var key: String = entry["key"]
		var items: Dictionary = {}
		var all := CosmeticCatalog.items(key)
		for slug: String in all:
			items[slug] = {"name": str(all[slug].get("name", slug)), "rarity": str(all[slug].get("rarity", "common")), "desc": str(all[slug].get("desc", "")),
				"price_cents": CosmeticCatalog.price_cents(key, slug)}
			if str(all[slug].get("season", "")) != "":
				items[slug]["season"] = str(all[slug]["season"])  # The server sells it during that occasion.
			items[slug]["collection"] = CosmeticCatalog.collection_of(key, slug)  # Its shelf on the Themes tab.
			if CosmeticCatalog.is_retired(key, slug):
				items[slug]["retired"] = true  # No longer sold: the server takes it off sale, owners keep it.
		out[key] = {"label": entry["label"], "items": items}
	# Featured Boards sell as bundles: the items' server slugs and a price about 20% off ($1 to $5).
	var bundles: Dictionary = {}
	for slug: String in FeaturedBoards.all():
		var set_items: Array = FeaturedBoards.items(slug).map(func(pair: Array) -> String: return FeaturedBoards.server_slug(pair[0], pair[1]))
		bundles[slug] = {"name": FeaturedBoards.name_of(slug), "rarity": "legendary", "desc": "Featured Board: " + FeaturedBoards.blurb(slug),
			"collection": FeaturedBoards.theme_of(slug), "items": set_items, "price_cents": FeaturedBoards.default_cents(slug)}
		if FeaturedBoards.season_of(slug) != "":
			bundles[slug]["season"] = FeaturedBoards.season_of(slug)
	out["bundle"] = {"label": "Featured Boards", "items": bundles}
	var file := FileAccess.open(_catalog, FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "  ", true) + "\n")
	file.close()
	print("exported catalog: ", _catalog)


func _shot(file: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	if "--audit" in OS.get_cmdline_user_args():
		LayoutAudit.report(get_tree().root, file)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("saved ", file)
