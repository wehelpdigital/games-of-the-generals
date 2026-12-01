extends "res://tests/DashboardShots.gd"
## The home's Shop Spotlight (the side panel while the global chat is off): what it features (a
## Featured Board, several kinds of featured looks, the theme of the day, an interface theme),
## leaving out what the player owns; stepping through them; each opening the right place in the
## shop (the item's sheet, the board in the carousel, the theme's shelf). Then at each size and in
## a few interface themes (wide fonts too): the panel keeps inside the screen with the home's
## margin, its picture has room, its button is whole, and the small pictures only come in where
## there's height for them. No server needed:
##   godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution 844x390 res://tests/ShopSpotlightShots.tscn -- --out=<dir> --device=phone_landscape --sizes=844x390,667x375
## Without --sizes it uses the window's size. Files are <width>x<height>_<theme>.png. Headless it
## still runs every check.

const THEMES := ["candy", "comic", "tactical", "neon", "royal", "jeepney"]
const MARGIN := 10.0  ## The home's margin around its columns.

var _sizes: Array[Vector2i] = []


func _ready() -> void:
	_out = "user://screenshots/shop_spotlight"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--sizes="):
			for wh: String in arg.trim_prefix("--sizes=").split(",", false):
				var parts := wh.split("x")
				_sizes.append(Vector2i(int(parts[0]), int(parts[1])))
	DirAccess.make_dir_recursive_absolute(_out)
	Social.auto_connect = false
	await boot()
	if _sizes.is_empty():
		_sizes.append(get_window().size)
	var ui: UIRoot = main.get_node("UI")
	ApiManager.base_url = "http://127.0.0.1:9"
	ApiManager.token = "fake-token"
	ApiManager.user = {"id": ME, "username": "KapitanTikbalang", "credits": 4850}
	_fake_pictures()
	_profile = _fake_profile()
	Profile.mock = _mock
	Profile._set_data(_profile.duplicate(true), true)
	Profile.tiers = _fake_tiers()
	ServerConfig.values["dashboard_theme"] = "classic"
	ServerConfig.values["season"] = null
	ServerConfig.values["maintenance_message"] = ""
	ServerConfig.values["shop_test_mode"] = false
	Loadout.set("_server_test_mode", false)

	ui.show_screen("dashboard")
	await frames(3)
	ui.close_dialog()  # The daily calendar pops up by itself.
	await _features(ui)

	var start := get_window().size
	for size: Vector2i in _sizes:
		for id: String in THEMES:
			get_window().size = size
			ui.apply_ui_theme(id, false)
			ui.show_screen("dashboard")
			await frames(3)
			ui.close_dialog()
			var panel := _find_panel(ui.screen("dashboard"))
			if panel and not panel.spots.is_empty():
				panel.call("_show", THEMES.find(id) % panel.spots.size())  # A different kind in each picture.
			await _check(ui, "%dx%d_%s" % [size.x, size.y, id], 1.0)
	get_window().size = start
	ui.apply_ui_theme(UiThemes.DEFAULT, false)
	ApiManager.token = ""
	ApiManager.user = {}
	finish()


## What it features, stepping, and where each spotlight opens.
func _features(ui: UIRoot) -> void:
	check(not Social.GLOBAL_CHAT_ON_HOME and _find_chat(ui.screen("dashboard")) == null, "the global chat is off the home")
	var panel := _find_panel(ui.screen("dashboard"))
	check(panel != null and panel.is_visible_in_tree(), "the Shop Spotlight shows on the home")
	if panel == null:
		return
	var spots := panel.spots
	var kinds := spots.map(func(s: Dictionary) -> String: return str(s["kind"]))
	var categories := {}
	for spot: Dictionary in spots:
		if str(spot["key"]).begins_with("item/") and spot["category"] != "ui_theme":
			categories[spot["category"]] = true
	check(spots.size() >= 6, "it features several things (%d: %s)" % [spots.size(), ", ".join(kinds)])
	check("FEATURED BOARD" in kinds and "THEME OF THE DAY" in kinds and "INTERFACE THEME" in kinds,
		"a Featured Board, the theme of the day and an interface theme among them")
	check(categories.size() >= 4, "and featured looks of different kinds (%s)" % ", ".join(categories.keys()))
	check(spots.all(func(s: Dictionary) -> bool: return str(s["price"]) != "" and str(s["name"]) != ""), "each with a name and a price")
	check(str(spots[0]["kind"]) == "FEATURED BOARD" and str(spots[1]["key"]).begins_with("item/"), "the kinds take turns (board, look, ...)")
	var again := panel.build_spots().map(func(s: Dictionary) -> String: return str(s["key"]))
	check(again == spots.map(func(s: Dictionary) -> String: return str(s["key"])), "the same picks all day")

	# What the player owns is left out.
	var look: Dictionary = spots[1]
	Loadout._owned["%s/%s" % [look["category"], look["slug"]]] = true
	Loadout.shop_updated.emit()
	await frames(2)
	check(not panel.spots.any(func(s: Dictionary) -> bool: return s["key"] == look["key"]), "a look the player owns drops out (%s)" % look["name"])
	Loadout._owned.erase("%s/%s" % [look["category"], look["slug"]])
	Loadout.shop_updated.emit()
	await frames(2)

	# Stepping: the arrows' step, round the end, and by itself after a while.
	panel.call("_show", 0)
	var name_label := panel.get("_name") as Label
	var first := name_label.text
	panel.call("_step", 1)
	check(panel.index == 1 and name_label.text != first, "the next one shows (%s, then %s)" % [first, name_label.text])
	panel.call("_step", -2)
	check(panel.index == panel.spots.size() - 1, "and back round the end")
	panel.call("_show", 0)
	await get_tree().create_timer(ShopSpotlightPanel.HOLD + 0.6).timeout
	check(panel.index == 1, "it moves on by itself every %.1f s" % ShopSpotlightPanel.HOLD)

	# Each opens its place in the shop.
	var shop := ui.screen("shop")
	for kind: String in ["FEATURED BOARD", "THEME OF THE DAY", "INTERFACE THEME", "item"]:
		var at := -1
		for i in panel.spots.size():
			var spot := panel.spots[i]
			if str(spot["kind"]) == kind or (kind == "item" and str(spot["key"]).begins_with("item/") and spot["category"] != "ui_theme"):
				at = i
				break
		if at < 0:
			check(false, "a %s to open" % kind)
			continue
		var spot: Dictionary = panel.spots[at]
		panel.call("_show", at)
		panel.call("_open_current")
		await frames(4)
		check(ui.current_name == "shop", "%s opens the shop" % spot["name"])
		match kind:
			"FEATURED BOARD":
				var boards: Array = shop.call("_carousel_boards")
				check(shop.get("_category") == "featured" and boards[int(shop.get("_carousel"))] == spot["slug"],
					"on its board in Featured Boards")
			"THEME OF THE DAY":
				check(shop.get("_category") == "themes" and shop.get("_theme") == spot["args"]["theme"], "on the theme's shelf")
			_:
				check(shop.get("_sheet_key") == "%s/%s" % [spot["category"], spot["slug"]], "with %s's sheet open" % spot["name"])
		ui.close_dialog()
		ui.show_screen("dashboard")
		await frames(3)
		ui.close_dialog()


func _check(ui: UIRoot, file: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	var view := get_viewport().get_visible_rect()
	var panel := _find_panel(ui.screen("dashboard"))
	check(panel != null and panel.is_visible_in_tree(), "%s: the Shop Spotlight shows" % file)
	if panel == null:
		return
	var rect := panel.get_global_rect()
	var stage := panel.get("_stage") as Control
	var go := panel.get("_go") as Button
	var picks := panel.get("_picks") as Control
	var foot := panel.get("_foot") as Control
	var scrolling := bool(ui.screen("dashboard").get("_portrait"))  # One scrolling column: the panel is further down.
	if scrolling:
		var scroll := panel.get_parent()
		while scroll and not scroll is ScrollContainer:
			scroll = scroll.get_parent()
		if scroll:
			(scroll as ScrollContainer).ensure_control_visible(panel)
			await get_tree().create_timer(0.8).timeout  # Its pictures load once on screen.
			rect = panel.get_global_rect()
	else:
		check(rect.end.y <= view.end.y - MARGIN + 1.0 and rect.end.x <= view.end.x - MARGIN + 1.0,
			"%s: the panel keeps the home's margin (ends at %d,%d in %dx%d)" % [file, rect.end.x, rect.end.y, view.size.x, view.size.y])
		check(view.encloses(go.get_global_rect()), "%s: its button is on the screen" % file)
	check(stage.size.y >= ShopSpotlightPanel.STAGE_MIN - 0.5 and stage.size.x >= 180.0, "%s: the picture has room (%dx%d)" % [file, stage.size.x, stage.size.y])
	check(rect.encloses(go.get_global_rect()) and go.size.x >= go.get_combined_minimum_size().x - 0.5,
		"%s: the button is whole (%s)" % [file, go.text])
	check(rect.encloses(foot.get_global_rect()), "%s: the price row is inside the panel" % file)
	if picks.visible:
		check(rect.encloses(picks.get_global_rect()) and stage.size.y >= stage.size.x * 0.5 - 1.0,
			"%s: the small pictures fit under a whole picture (%dx%d)" % [file, stage.size.x, stage.size.y])
	var price := panel.get("_price") as Label
	var font := price.get_theme_font("font")
	check(font.get_string_size(price.text, HORIZONTAL_ALIGNMENT_LEFT, -1, price.get_theme_font_size("font_size")).x <= price.size.x + 1.0,
		"%s: the price reads in full (%s)" % [file, price.text])
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	_shots += 1


func _find_panel(root: Node) -> ShopSpotlightPanel:
	for node: Node in root.find_children("*", "", true, false):
		if node is ShopSpotlightPanel:
			return node
	return null


func _find_chat(root: Node) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		if node is GlobalChatPanel:
			return node
	return null
