extends SmokeTestBase
## Screenshots of every interface theme (UiThemes) for visual review: the title, the dashboard
## (fake profile, as in DashboardShots), the shop, a practice match HUD, a confirm dialog and
## Settings, plus a 2x close-up of every button kind (normal, hover, pressed, small) with a check
## that each button's capitals sit centred on its visible face (above any lip). Real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/UiThemeShots.tscn -- --out=<dir>
## Phone: --resolution 390x844 and --device=phone_portrait (adds a "phone_" prefix).
## --centring prints every button's measured offset (CENTRE theme kind text off font_size), to tune a
## display face's nudge. --themes=a,b picks themes; --only=<shot prefix> (title, dash, shop, hud, dialog, settings, buttons,
## icons: every TileIcon glyph on tiles and small, at 2x; locked: Settings in a paid shop, where
## themes you don't own say Get in shop).

const KINDS := ["Primary", "Secondary", "Accent", "Success", "Danger", "Ghost"]
const ICONS := ["board", "cart", "bolt", "ranks", "trophy", "users", "shield", "crown", "gear", "gift", "chat",
	"swords", "globe", "robot", "logout", "star", "share", "pin", "lock", "check", "center", "camera", "person"]
const CENTRE_TOLERANCE := 2.0  # Pixels the capitals' middle may sit off the face's middle.

var _out := "user://screenshots/themes"
var _only := ""
var _prefix := ""
var _themes: Array = UiThemes.ORDER
var _shots := 0
var _fake: Node  # DashboardShots, borrowed for its fake profile and server.


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--themes="):
			_themes = Array(arg.trim_prefix("--themes=").split(","))
	DirAccess.make_dir_recursive_absolute(_out)
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: requests that slip past the mock fail fast.
	await boot()
	var view := get_viewport().get_visible_rect().size
	_prefix = "phone_" if view.y > view.x else ""
	var ui: UIRoot = main.get_node("UI")
	_fake = load("res://tests/DashboardShots.gd").new()

	for id: String in _themes:
		ui.apply_ui_theme(id, false)
		_log_out()
		ui.show_screen("title")
		await _shot(id, "title", 1.2)
		_log_in()
		await _show(ui, id, "dashboard", {}, "dash", 1.2)
		if _wanted("dialog"):
			ui.confirm("Leave this match? It counts as a loss.", "Leave", func() -> void: pass)
			await _shot(id, "dialog", 0.6)
			ui.close_dialog()
		await _show(ui, id, "shop", {}, "shop", 1.4)
		await _show(ui, id, "settings", {"back": "dashboard"}, "settings", 0.9)
		if _wanted("hud"):
			ui.show_screen("dashboard")
			GameSession.start_practice()
			await frames(5)
			GameSession.submit_setup(board.get_setup_placements())
			await wait_until(func() -> bool: return GameSession.status() == "active" and not board._busy)
			await _shot(id, "hud", 1.0)
			GameSession.leave()
			ui.back_to_menu()
			await frames(3)
		if _wanted("buttons"):
			await _buttons(id)
		if _wanted("icons"):
			await _icons(id)

	if _wanted("locked"):
		ui.apply_ui_theme(UiThemes.DEFAULT, false)
		Loadout.set("_server_test_mode", false)
		Loadout.set("_owned", {"ui_theme/minimal": true})
		Loadout.set("_shop_loaded", true)
		ui.show_screen("settings", {"back": "dashboard"})
		await _shot("candy", "locked", 0.9)
		var locked := 0
		for tile: Node in (ui.screen("settings").get("_theme_grid") as Node).get_children():
			locked += 1 if tile.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Get in shop") else 0
		check(locked == UiThemes.GROUPS[0]["themes"].size() - 2, "paid shop: Settings marks the %d Classic themes you don't own" % locked)
		ui.screen("settings").call("_show_group", "seasonal")
		await _shot("candy", "locked_seasonal", 0.6)
		Loadout.set("_server_test_mode", null)
		Loadout.set("_owned", {})

	_log_out()
	ui.apply_ui_theme(UiThemes.DEFAULT, false)
	_fake.free()
	print("\n%d screenshots in %s" % [_shots, ProjectSettings.globalize_path(_out)])
	finish()


func _wanted(file: String) -> bool:
	return _only == "" or file.begins_with(_only)


func _show(ui: UIRoot, id: String, screen: String, args: Dictionary, file: String, wait: float) -> void:
	if not _wanted(file):
		return
	ui.show_screen(screen, args)
	await _shot(id, file, wait)
	check(ui.current_name == screen, "%s: %s stays open" % [id, screen])


func _shot(id: String, file: String, wait := 0.6) -> void:
	if not _wanted(file):
		return
	await get_tree().create_timer(wait).timeout
	if "--audit" in OS.get_cmdline_user_args():
		LayoutAudit.report(get_tree().root, "%s_%s" % [id, file])
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s_%s.png" % [_out, _prefix, id, file])
	_shots += 1
	print("saved ", _prefix, id, "_", file)


func _log_in() -> void:
	ApiManager.token = "fake-token"
	ApiManager.user = {"id": 7, "username": "KapitanTikbalang", "credits": 4850}
	_fake.call("_fake_pictures")
	Profile.mock = Callable(_fake, "_mock")
	Profile._set_data(_fake.call("_fake_profile"), true)
	Profile.tiers = _fake.call("_fake_tiers")
	ServerConfig.values["dashboard_theme"] = "classic"
	ServerConfig.values["season"] = null


func _log_out() -> void:
	ApiManager.token = ""
	ApiManager.user = {}


## Every button kind as normal, hover and pressed, plus a small one, on a card; saved at 2x. Also
## checks the capitals are centred on each face.
func _buttons(id: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var back := ColorRect.new()
	back.color = AppTheme.PAPER
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var page := AppTheme.vbox(14)
	page.position = Vector2(16, 16)
	page.theme = AppTheme.get_theme()
	layer.add_child(page)
	var measured: Array[Button] = []
	var view := get_viewport().get_visible_rect().size.x
	var states := ["normal", "hover", "pressed"] if view > 600.0 else ["normal", "pressed"]  # Phones: wide enough to measure.
	var width := minf(200.0, (view - 60.0) / states.size() - 14.0)
	for kind: String in KINDS:
		var row := AppTheme.hbox(12)
		for state: String in states:
			var b := AppTheme.button("PLAY %s" % state.to_upper(), kind, Callable(), 56)
			b.custom_minimum_size.x = width
			if state == "hover":  # Same margins as hover; only the colour differs.
				b.add_theme_stylebox_override("normal", AppTheme.get_theme().get_stylebox(state, kind + "Button"))
			elif state == "pressed":
				b.toggle_mode = true
				b.button_pressed = true
			row.add_child(b)
			measured.append(b)
		if states.size() == 3:
			var small := AppTheme.button("Small", kind, Callable(), 40)
			small.add_theme_font_size_override("font_size", 17)
			row.add_child(small)
		page.add_child(row)
	await frames(3)
	if DisplayServer.get_name() != "headless" and _wanted("buttons"):
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var k := get_viewport().get_final_transform().get_scale().x
		var area := Rect2i(Vector2i.ZERO, Vector2i((page.size + Vector2(32, 32)) * k)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		var crop := image.get_region(area)
		crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
		crop.save_png("%s/%s%s_buttons.png" % [_out, _prefix, id])
		_shots += 1
		for b: Button in measured:
			var off := _text_offset(image, b)
			if not is_nan(off):
				if "--centring" in OS.get_cmdline_user_args():  # Every measurement, for tuning a face's nudge.
					print("CENTRE %s %s %s %+.2f %d" % [id, b.theme_type_variation, b.text.replace(" ", "_"), off, b.get_theme_font_size("font_size")])
				check(absf(off) <= CENTRE_TOLERANCE, "%s: %s \"%s\" capitals %+.1f px from the face's middle" % [id, b.theme_type_variation, b.text, off])
	layer.queue_free()
	await frames(1)


## Every glyph as the home draws it (on coloured tiles, big enough for the theme's plate), then
## small (no plate) and the shop categories; saved at 2x.
func _icons(id: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var back := ColorRect.new()
	back.color = AppTheme.PAPER
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var page := AppTheme.vbox(10)
	page.position = Vector2(12, 12)
	page.theme = AppTheme.get_theme()
	layer.add_child(page)
	var colors := [AppTheme.PRIMARY, AppTheme.SECONDARY, AppTheme.SUCCESS, AppTheme.ACCENT, AppTheme.PURPLE, AppTheme.DANGER]
	var per_row := 8 if get_viewport().get_visible_rect().size.x > 600.0 else 4
	var row: HBoxContainer
	for i in ICONS.size():
		if i % per_row == 0:
			row = AppTheme.hbox(8)
			page.add_child(row)
		var tile := ProfileUi.colored_button("", colors[i % colors.size()], Color.WHITE, Callable(), 64)
		tile.custom_minimum_size.x = 64
		var glyph := TileIcon.new(ICONS[i], Vector2(40, 40))
		ProfileUi.on_face(tile, glyph, 12, 12, 0.0)
		tile.add_child(glyph)
		row.add_child(tile)
	var small := AppTheme.hbox(6)
	for name: String in ICONS.slice(0, per_row * 2 if per_row == 8 else 12):
		small.add_child(TileIcon.new(name, Vector2(26, 26)))
	page.add_child(small)
	var categories := HFlowContainer.new()
	categories.add_theme_constant_override("h_separation", 6)
	categories.add_theme_constant_override("v_separation", 6)
	categories.custom_minimum_size.x = per_row * 72.0
	for category: String in TileIcon.CATEGORY_ICONS:
		categories.add_child(TileIcon.new(TileIcon.category_icon(category), Vector2(34, 34)))
	page.add_child(categories)
	await frames(3)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var k := get_viewport().get_final_transform().get_scale().x
		var area := Rect2i(Vector2i.ZERO, Vector2i((page.size + Vector2(24, 24)) * k)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		var crop := image.get_region(area)
		crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
		crop.save_png("%s/%s%s_icons.png" % [_out, _prefix, id])
		_shots += 1
	layer.queue_free()
	await frames(1)


## How far (px, + is lower) the middle of the button's text sits from the middle of its visible
## face: the box inside its borders and lip, moved by the style's expand margins.
func _text_offset(image: Image, b: Button) -> float:
	var style := b.get_theme_stylebox("pressed" if b.button_pressed else "normal") as StyleBoxFlat
	var xf := b.get_viewport().get_final_transform() * b.get_global_transform_with_canvas()
	var k := xf.get_scale().y  # Window pixels per UI pixel (UiScale).
	var origin := xf * Vector2.ZERO
	var face_top := origin.y + (style.border_width_top - style.expand_margin_top) * k
	var face_bottom := origin.y + (b.size.y + style.expand_margin_bottom - style.border_width_bottom) * k
	var ink := b.get_theme_color("font_color")
	var inset := style.border_width_left + maxi(style.corner_radius_top_left, style.corner_radius_bottom_left) + absf(style.skew.x) * b.size.y + 4
	var x0 := int(origin.x + inset * k)
	var x1 := int(origin.x + (b.size.x - inset) * k)
	var top := -1
	var bottom := -1
	for y in range(int(face_top) + 1, int(face_bottom) - 1):
		for x in range(x0, x1):
			var p := image.get_pixel(x, y)
			if absf(p.r - ink.r) + absf(p.g - ink.g) + absf(p.b - ink.b) < 0.12:
				if top < 0:
					top = y
				bottom = y
				break
	if top < 0:
		return NAN
	return ((top + bottom + 1) / 2.0 - (face_top + face_bottom) / 2.0) / k
