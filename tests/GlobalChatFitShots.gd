extends "res://tests/DashboardShots.gd"
## The home's global chat on landscape phones, in a few interface themes (wide fonts too): the
## panel keeps inside the screen with the left column's margins, its message list takes the height
## left and scrolls, and the input row (emoji, GIF, field, Send) stays whole, also when the
## keyboard takes the bottom of the screen away (the window gets shorter). No server needed:
##   godot --path . --rendering-driver opengl3 --resolution 844x390 res://tests/GlobalChatFitShots.tscn -- --out=<dir> --device=phone_landscape
## Files are <width>x<height>_<theme>[_keyboard].png.

const SIZES := [Vector2i(844, 390), Vector2i(740, 330), Vector2i(667, 375), Vector2i(932, 430)]
const THEMES := ["candy", "comic", "tactical", "neon", "royal", "jeepney"]
const KEYBOARD := 0.55  ## The share of the height a landscape keyboard leaves to the page.
const MARGIN := 10.0  ## The home's margin around its columns.


func _ready() -> void:
	_out = "user://screenshots/global_chat_fit"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	Social.auto_connect = false
	# The chat is off on the home for now (Social.GLOBAL_CHAT_ON_HOME): this run puts it back.
	for entry: Dictionary in DashboardRegistry.panels:
		if entry["script"] == preload("res://ui/dashboard/ShopSpotlightPanel.gd"):
			entry["script"] = preload("res://ui/widgets/GlobalChatPanel.gd")
	await boot()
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
	Social.set("_gifs_enabled", true)  # The GIF button too: the longest input row.
	Social.global_messages.clear()
	for i in 14:
		Social.global_messages.append({"id": 500 + i, "kind": "text", "created_at": "",
			"user": {"id": 20 + i % 4, "username": NAMES[i % NAMES.size()], "rank_tier": i % 9},
			"body": ["Who's up for a match?", "GG everyone!", "That spy trick was evil 😂", "Rematch tonight? 🔥"][i % 4]})

	var start := get_window().size
	for size: Vector2i in SIZES:
		for id: String in THEMES:
			get_window().size = size
			ui.apply_ui_theme(id, false)
			ui.show_screen("dashboard")
			await frames(3)
			ui.close_dialog()  # The daily calendar pops up by itself.
			await _check(ui, "%dx%d_%s" % [size.x, size.y, id], 1.0)
			# The keyboard takes the bottom of the screen: the input row stays in the part left.
			get_window().size = Vector2i(size.x, roundi(size.y * KEYBOARD))
			await _check(ui, "%dx%d_%s_keyboard" % [size.x, size.y, id], 0.6)
	get_window().size = start
	ui.apply_ui_theme(UiThemes.DEFAULT, false)
	ApiManager.token = ""
	ApiManager.user = {}
	finish()


func _check(ui: UIRoot, file: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	var view := get_viewport().get_visible_rect()
	var panel := _find_panel(ui.screen("dashboard"))
	check(panel != null and panel.is_visible_in_tree(), "%s: the global chat shows" % file)
	if panel == null:
		return
	var rect := panel.get_global_rect()
	var row := panel.get("_input_row") as Control
	var well := panel.get("_well") as Control
	var row_rect := row.get_global_rect()
	var keyboard := file.ends_with("_keyboard")
	check(rect.end.y <= view.end.y - MARGIN + 1.0 and rect.end.x <= view.end.x - MARGIN + 1.0,
		"%s: the panel keeps the home's margin (ends at %d,%d in %dx%d)" % [file, rect.end.x, rect.end.y, view.size.x, view.size.y])
	check(row.is_visible_in_tree() and rect.encloses(row_rect) and view.encloses(row_rect),
		"%s: the input row is whole on the screen (%d..%d of %d)" % [file, row_rect.position.y, row_rect.end.y, view.size.y])
	check(row_rect.end.y >= view.end.y - MARGIN - 20.0, "%s: the input row sits at the bottom (%d)" % [file, row_rect.end.y])
	if not keyboard:
		check(well.is_visible_in_tree() and well.size.y >= 80.0, "%s: the messages get the height left (%d px)" % [file, well.size.y])
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	_shots += 1


func _find_panel(root: Node) -> GlobalChatPanel:
	for node: Node in root.find_children("*", "", true, false):
		if node is GlobalChatPanel:
			return node
	return null
