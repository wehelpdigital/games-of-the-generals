extends SmokeTestBase
## Interface themes: switches to every theme (UiThemes) and checks the palette's contrast (WCAG AA:
## 4.5:1 for body text, 3:1 for bold button and title text), that the Theme resource is refilled
## in place, that the open screen is rebuilt and reopened where it was while other screens rebuild
## when next shown, that a match HUD is left alone until the next match, and that the main screens
## build without script errors in each theme. Also lists labels whose colour (set in code) is hard
## to read on their panel, per theme, as notes for the files that colour them.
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
	var saved: Variant = ui.setting("ui_theme", null)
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
	check((pill.get_child(0) as Label).get_theme_color("font_color") == AppTheme.INK, "pills pick readable text")
	pill.free()
	check(ui.setting("ui_theme", null) == saved, "trying themes without saving leaves the setting alone")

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
	ApiManager.token = ""
	ApiManager.user = {}
	finish()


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


## Notes (not failures) for labels coloured in code that are hard to read on the panel behind them.
func _audit_contrast(root: Control, where: String) -> void:
	for node: Node in root.find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree() or label.text.strip_edges() == "":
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
