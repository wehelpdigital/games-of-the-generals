extends SmokeTestBase
## Interface themes: switches to every theme (UiThemes) and checks the palette's contrast (WCAG AA:
## 4.5:1 for body text, 3:1 for bold button and title text), that the Theme resource is refilled
## in place, that the open screen is rebuilt and reopened where it was while other screens rebuild
## when next shown, that a match HUD is left alone until the next match, and that the main screens
## build without script errors in each theme. Then the shop side: every theme is a cosmetic in the
## "ui_theme" category with Cartoon Candy free, Settings marks the ones you don't own and sends you to
## the shop, owned ones are worn through Loadout, Try it puts one on and goes back, the account's
## theme is taken on at login, and a logged-out player keeps a theme picked on the device. Also
## lists labels whose colour (set in code) is hard to read on their panel, per theme, as notes for
## the files that colour them.
##   godot --headless --path . res://tests/UiThemeTest.tscn [-- --audit]

const SCREENS := ["title", "ai_setup", "auth", "leaderboard", "shop", "my_board", "settings", "how_to_play", "credits"]

var _audit := false


func _ready() -> void:
	_audit = "--audit" in OS.get_cmdline_user_args()
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: requests fail fast.
	await boot()
	ApiManager.token = "offline-test"  # The shop and My Board are for players; requests still fail fast.
	ApiManager.user = {"username": "tester", "credits": 1200}
	var ui: UIRoot = main.get_node("UI")
	check(AppTheme.theme_id == UiThemes.DEFAULT, "tests start in Cartoon Candy")
	check(UiThemes.ORDER.size() >= 7, "%d interface themes" % UiThemes.ORDER.size())
	var saved: Variant = ui.setting("ui_theme", "")
	var shared := AppTheme.get_theme()
	check(ui.get_tree().root.theme == shared, "the window uses the shared Theme")

	for id: String in UiThemes.ORDER:
		_check_palette(id)
		_check_fonts(id)

	ui.show_screen("settings", {"back": "title"})
	await frames(3)
	for id: String in UiThemes.ORDER:
		var before: Screen = ui.screen("settings")
		var title_before: Screen = ui.screen("title")
		ui.apply_ui_theme(id, false)
		await frames(4)
		check(AppTheme.theme_id == id, "%s: applied" % id)
		check(AppTheme.get_theme() == shared, "%s: the shared Theme is refilled in place" % id)
		var font := shared.get_font("font", "PrimaryButton")
		check(font == AppTheme.display_font(), "%s: buttons use the theme's display font" % id)
		var settings: Screen = ui.screen("settings")
		check(settings != before and settings.visible and ui.current_name == "settings", "%s: Settings rebuilt and reopened" % id)
		check(not is_instance_valid(before) or before.is_queued_for_deletion(), "%s: the old Settings is freed" % id)
		check(ui.screen("title") == title_before, "%s: hidden screens wait until they open" % id)
		check(settings.get("_back") == "title", "%s: Settings keeps its way back" % id)
		for screen_name: String in SCREENS:
			ui.show_screen(screen_name, {"back": "settings"} if screen_name in ["credits", "how_to_play"] else {})
			await frames(3)
			check(ui.current_name == screen_name and ui.screen(screen_name).visible, "%s: %s opens" % [id, screen_name])
			if _audit:
				_audit_contrast(ui.screen(screen_name), "%s/%s" % [id, screen_name])
		ui.show_screen("settings", {"back": "title"})
		await frames(2)

	# Readable pills: white on mint is too faint, so the pill switches to ink.
	ui.apply_ui_theme("candy", false)
	var pill := AppTheme.pill("Saved", AppTheme.MINT)
	var pill_label := pill.get_child(0) as Label
	var outlined := pill_label.get_theme_constant("outline_size") > 0
	check(UiThemes.contrast(pill_label.get_theme_color("font_outline_color" if outlined else "font_color"), AppTheme.MINT) >= (3.0 if outlined else 4.5),
		"pills read: white on mint gets an ink outline")
	pill.free()
	check(ui.setting("ui_theme", "") == saved, "trying themes without saving leaves the setting alone")

	# A screen's own button text size follows each theme's display scale, there and back again.
	var sized := AppTheme.button("Randomize", "Primary")
	sized.add_theme_font_size_override("font_size", 16)
	(ui.get("_root") as Control).add_child(sized)
	await frames(2)
	var sizes: Array[int] = [sized.get_theme_font_size("font_size")]
	ui.apply_ui_theme("protea_pink", false)
	await frames(2)
	sizes.append(sized.get_theme_font_size("font_size"))
	var wide_scale := AppTheme.display_scale()
	ui.apply_ui_theme("candy", false)
	await frames(2)
	sizes.append(sized.get_theme_font_size("font_size"))
	check(sizes == [16, roundi(16 * wide_scale), 16], "a button's size follows the theme's display scale both ways (%s)" % [sizes])
	sized.queue_free()

	# Mid-match: the HUD isn't rebuilt under the player; the next match gets the new look.
	GameSession.start_practice()
	await frames(5)
	check(ui.current_name == "hud", "practice opens the HUD")
	var hud: Screen = ui.screen("hud")
	ui.show_screen("settings", {"back": "hud"})
	ui.apply_ui_theme("neon", false)
	await frames(3)
	ui.show_screen("hud")
	await frames(3)
	check(ui.screen("hud") == hud and hud.visible, "the match HUD is kept mid-match")
	GameSession.submit_setup(board.get_setup_placements())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board._busy)
	check(GameSession.status() == "active", "the match carries on after a theme change")
	GameSession.leave()
	ui.back_to_menu()
	await frames(3)
	GameSession.start_practice()
	await frames(5)
	check(ui.screen("hud") != hud and ui.screen("hud").visible, "the next match gets a rebuilt HUD")
	GameSession.leave()
	ui.back_to_menu()
	ui.apply_ui_theme("candy", false)
	await frames(3)
	check(AppTheme.theme_id == "candy", "back to Cartoon Candy")
	await _check_shop_side(ui, saved)
	ApiManager.token = ""
	ApiManager.user = {}
	finish()


func _check_shop_side(ui: UIRoot, saved: Variant) -> void:
	var look_before: Dictionary = Loadout.items.duplicate(true)  # Paid-shop checks may reset items.
	var all := CosmeticCatalog.items("ui_theme")
	check(UiThemes.ORDER.all(func(id: String) -> bool: return all.has(id) and str(all[id].get("rarity", "")) != "" and str(all[id].get("desc", "")) != ""),
		"every theme is a shop item with a rarity and a description")
	check(Loadout.DEFAULTS["ui_theme"] == "candy" and str(all["candy"]["rarity"]) == "common", "Cartoon Candy is the free default")
	check(UiThemes.ORDER.all(func(id: String) -> bool: return Collections.exists(CosmeticCatalog.collection_of("ui_theme", id))),
		"every theme sits on a known shop shelf")
	check(Loadout.random_loadout()["ui_theme"] == Loadout.DEFAULTS["ui_theme"], "random looks leave the interface theme alone")
	var grouped: Array = []
	for group: Dictionary in UiThemes.GROUPS:
		grouped.append_array(group["themes"])
	check(grouped.size() == UiThemes.ORDER.size() and UiThemes.ORDER.all(func(id: String) -> bool: return grouped.count(id) == 1),
		"Settings groups list every theme once")
	var variants: Array = []
	for family: String in UiThemes.ICON_VARIANTS:
		variants.append_array((UiThemes.ICON_VARIANTS[family] as Dictionary).values())
	var missing := (variants + TileIcon.CATEGORY_ICONS.values()).filter(func(g: String) -> bool: return not g in TileIcon.GLYPHS)
	check(missing.is_empty(), "every family and category icon has a drawing %s" % [missing])
	var families := UiThemes.ORDER.map(func(id: String) -> String: return str(UiThemes.icon_style(id)["family"]))
	check(families.all(func(f: String) -> bool: return f == "" or UiThemes.ICON_VARIANTS.has(f)), "every icon family is known")
	check(UiThemes.icon_name("deep_space", "swords") == "rocket" and UiThemes.icon_name("candy", "swords") == "swords"
		and UiThemes.icon_name("jeepney", "gear") == "gear", "icon families swap their glyphs and fall back to the base ones")
	var seasonal := UiThemes.ORDER.filter(func(id: String) -> bool: return CosmeticCatalog.season_of("ui_theme", id) != "")
	check(seasonal.size() >= 6 and seasonal.all(func(id: String) -> bool: return Seasons.exists(CosmeticCatalog.season_of("ui_theme", id))),
		"%d holiday themes, each tagged with a real holiday" % seasonal.size())

	# A paid shop: Neon Cyber isn't owned, Tactical Ops is.
	Loadout.set("_server_test_mode", false)
	Loadout.set("_owned", {"ui_theme/tactical": true})
	Loadout.set("_shop_loaded", true)
	ui.show_screen("settings", {"back": "title"})
	await frames(3)
	var settings: Screen = ui.screen("settings")
	check(settings.get("_group") == UiThemes.group_of("candy"), "Settings opens on the worn theme's group")
	settings.call("_show_group", UiThemes.group_of("tactical"))
	var grid: GridContainer = settings.get("_theme_grid")
	var shown: Array = []
	for group: Dictionary in UiThemes.GROUPS:
		if group["key"] == settings.get("_group"):
			shown = group["themes"]
	var expected := shown.filter(func(id: String) -> bool: return not id in ["candy", "tactical"]).size()
	var locked := grid.get_children().filter(func(tile: Node) -> bool: return _texts(tile).contains("Get in shop") or _texts(tile).contains("Back "))
	check(grid.get_child_count() == shown.size() and locked.size() == expected, "Settings shows one group and marks the %d themes you don't own" % locked.size())
	settings.call("_pick_theme", "neon")
	await frames(3)
	check(ui.current_name == "shop" and _texts(ui).contains("Neon Cyber") and _texts(ui).contains("Buy"), "Get in shop opens the theme in the shop")
	check(AppTheme.theme_id == "candy", "an unowned theme isn't put on")
	ui.show_screen("settings", {"back": "title"})
	await frames(2)
	ui.screen("settings").call("_pick_theme", "tactical")
	await frames(4)
	check(AppTheme.theme_id == "tactical" and Loadout.items["ui_theme"] == "tactical" and ui.setting("ui_theme", "") == "tactical",
		"an owned theme is worn, applied and saved on the device")

	# Try it: on, then back; on again, then kept once bought.
	ui.show_screen("shop", {"category": "ui_theme"})
	await frames(3)
	ui.try_ui_theme("royal", {"category": "ui_theme"})
	await frames(3)
	check(AppTheme.theme_id == "royal" and ui.is_trying_ui_theme() and _texts(ui).contains("Trying on: Midnight Royal"), "Try it puts the theme on with a bar")
	check(ui.setting("ui_theme", "") == "tactical" and Loadout.items["ui_theme"] == "tactical", "a theme tried on isn't saved")
	ui.end_ui_theme_trial(false)
	await frames(3)
	check(AppTheme.theme_id == "tactical" and not ui.is_trying_ui_theme(), "Go back restores the worn theme")
	ui.try_ui_theme("royal", {"category": "ui_theme"})
	await frames(2)
	ui.end_ui_theme_trial(true)
	await frames(2)
	check(AppTheme.theme_id == "tactical", "an unowned theme can't be kept without buying it")
	(Loadout.get("_owned") as Dictionary)["ui_theme/royal"] = true
	ui.try_ui_theme("royal", {"category": "ui_theme"})
	await frames(2)
	ui.end_ui_theme_trial(true)
	await frames(3)
	check(AppTheme.theme_id == "royal" and Loadout.items["ui_theme"] == "royal" and ui.setting("ui_theme", "") == "royal", "Keep it wears an owned theme")

	# The account's theme is taken on at login.
	ApiManager.user = {"username": "tester", "loadout": {"ui_theme": "tactical"}}
	Loadout.call("_adopt_account_theme")
	await frames(4)
	check(AppTheme.theme_id == "tactical" and Loadout.items["ui_theme"] == "tactical", "logging in puts on the account's theme")

	# Ownership checks: logged out, a theme picked on this device stays; logged in it must be owned.
	Loadout.items["ui_theme"] = "neon"
	ApiManager.token = ""
	Loadout.call("_enforce_ownership")
	check(Loadout.items["ui_theme"] == "neon", "logged out, a theme picked on this device stays")
	ApiManager.token = "offline-test"
	Loadout.call("_enforce_ownership")
	await frames(4)
	check(Loadout.items["ui_theme"] == "candy" and AppTheme.theme_id == "candy", "logged in, a theme the account doesn't own goes back to Cartoon Candy")

	# Leave this device's settings as they were.
	Loadout.set("_server_test_mode", null)
	Loadout.set("_owned", {})
	Loadout.items = look_before
	Loadout.call("_save")
	ui.apply_ui_theme(UiThemes.DEFAULT, false)
	var settings_file: ConfigFile = ui.get("_settings")
	if str(saved) == "":
		if settings_file.has_section_key("ui", "ui_theme"):
			settings_file.erase_section_key("ui", "ui_theme")
		settings_file.save(UIRoot.SETTINGS_FILE)
	else:
		ui.set_setting("ui_theme", saved)
	await frames(3)


## Every label's and button's text under `node`, joined.
func _texts(node: Node) -> String:
	var out := ""
	for child in node.find_children("*", "", true, false):
		if child is Label:
			out += (child as Label).text + "\n"
		elif child is Button:
			out += (child as Button).text + "\n"
		elif child is RichTextLabel:  # Coin words on buttons (EconomyUi.coin_button_text).
			out += (child as RichTextLabel).get_parsed_text() + "\n"
	return out


func _check_palette(id: String) -> void:
	var spec := UiThemes.get_spec(id)
	var c: Dictionary = spec["colors"]
	for pair: Array in [["ink", "paper"], ["ink", "surface"], ["muted", "paper"], ["muted", "surface"]]:
		var ratio := UiThemes.contrast(c[pair[0]], c[pair[1]])
		check(ratio >= 4.5, "%s: %s text on %s %.1f:1" % [id, pair[0], pair[1], ratio])
	check(UiThemes.contrast(c["paper"], c["ink"]) >= 4.5, "%s: tooltip text" % id)
	check(UiThemes.contrast(c["ink"], c["yellow"]) >= 4.5, "%s: ink on yellow" % id)
	if id != "candy":  # Candy's coral red (2.9:1 on cream) predates the themes.
		check(UiThemes.contrast(c["red"], c["paper"]) >= 4.5, "%s: red text on paper" % id)
	var title_outline: Color = c.get("title_outline", c["outline"])
	if int(spec["shape"]["title_outline"]) > 0:
		check(UiThemes.contrast(c["title"], title_outline) >= 4.5, "%s: title against its outline" % id)
	var outline := int(spec["shape"]["text_outline"])
	for kind: String in spec["buttons"]:
		var bg: Color = spec["buttons"][kind][0]
		var fg: Color = spec["buttons"][kind][1]
		var ratio := UiThemes.contrast(fg, bg)
		var outlined := outline > 0 and UiThemes.contrast(fg, c["outline"]) > 4.5
		if outlined:
			ratio = maxf(ratio, UiThemes.contrast(c["outline"], bg))
		check(ratio >= 3.0, "%s: %s button text %.1f:1%s" % [id, kind, ratio, " (outlined)" if outlined else ""])


func _check_fonts(id: String) -> void:
	var theme := AppTheme.preview_theme(id)
	for type: String in ["PrimaryButton", "HeadingLabel", "TitleLabel"]:
		var font := theme.get_font("font", type)
		check(font != null and not font.get_rids().is_empty(), "%s: %s font loads" % [id, type])
	check(theme.default_font != null and not theme.default_font.get_rids().is_empty(), "%s: body font loads" % id)
	var spec := UiThemes.get_spec(id)
	for role: String in spec["fonts"]:
		var path := str(spec["fonts"][role]["path"])
		check(ResourceLoader.exists(path), "%s: %s font file %s" % [id, role, path.get_file()])
		if path.begins_with(UiThemes.FONTS):
			var folder := path.get_base_dir()
			check(FileAccess.file_exists(folder + "/OFL.txt") and FileAccess.file_exists(folder + "/SOURCE.txt"),
				"%s: %s font ships its licence and source" % [id, role])
	# Each face's letters stay within their line box (its spacing trims no more than the face
	# allows), small and large: otherwise one line runs into the next and clipped labels cut letters.
	var ts := TextServerManager.get_primary_interface()
	for role: String in ["heading", "body", "display"]:
		var font: Font = AppTheme._font(spec, role)
		for size: int in [16, 24]:
			var line := TextLine.new()
			line.add_string("Hgjpqy|Hxdlbkf!", font, size)
			var top := 0.0
			var bottom := 0.0
			for g: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
				var rid: RID = g["font_rid"]
				var glyph_size := ts.font_get_glyph_size(rid, Vector2i(size, 0), int(g["index"])) if rid.is_valid() else Vector2.ZERO
				if glyph_size.y > 0.0:
					var y := ts.font_get_glyph_offset(rid, Vector2i(size, 0), int(g["index"])).y
					top = minf(top, y)
					bottom = maxf(bottom, y + glyph_size.y)
			var over_top := -top - line.get_line_ascent()
			var over_bottom := bottom - line.get_line_descent()
			check(over_top <= 4.0 and over_bottom <= 4.0, "%s: %s letters fit their line at %d px (%+.0f above, %+.0f below)" % [
				id, role, size, over_top, over_bottom])


## Notes (not failures) for labels coloured in code that are hard to read on the panel behind them.
func _audit_contrast(root: Control, where: String) -> void:
	for node: Node in root.find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree() or label.text.strip_edges() == "" or label.has_meta("swatch"):
			continue
		var bg := _backdrop(label)
		if bg.a < 0.9:
			continue  # Over the 3D board or a see-through layer.
		var fg := label.get_theme_color("font_color")
		fg = bg.lerp(Color(fg, 1.0), fg.a)
		var ratio := UiThemes.contrast(fg, bg)
		if label.get_theme_constant("outline_size") > 0:
			ratio = maxf(ratio, UiThemes.contrast(label.get_theme_color("font_outline_color"), bg))
		var big := label.get_theme_font_size("font_size") >= 19
		if ratio < (3.0 if big else 4.5):
			print("  note  %s: %.1f:1 \"%s\" at %s" % [where, ratio, label.text.left(32).replace("\n", " "), root.get_path_to(label)])


func _backdrop(control: Control) -> Color:
	var node: Node = control
	while node is Control and node != null:
		var c := node as Control
		var style: StyleBox = null
		if c is PanelContainer or c is Panel:
			style = c.get_theme_stylebox("panel")
		elif c is Button:
			style = c.get_theme_stylebox("normal")
		if style is StyleBoxFlat and (style as StyleBoxFlat).draw_center and (style as StyleBoxFlat).bg_color.a > 0.05:
			return (style as StyleBoxFlat).bg_color
		if c is ColorRect and (c as ColorRect).color.a > 0.05:
			return (c as ColorRect).color
		node = node.get_parent()
	return Color(0, 0, 0, 0)
