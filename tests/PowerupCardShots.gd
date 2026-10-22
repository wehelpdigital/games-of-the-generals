extends Node
## Renders the powerup cards for review: every card in the library (or just --ids=a,b,...), every
## small icon at 32 and 24 px, then sizes and states (face down, selected, used, compact). Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/PowerupCardShots.tscn -- --out=<dir>

var _out := "user://powerup_cards"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.theme = AppTheme.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("f1d6b8")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var ids := PowerupLibrary.ids()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ids="):
			ids.assign(Array(arg.trim_prefix("--ids=").split(",")))
	var page := 0
	while page * 14 < ids.size():
		var grid := GridContainer.new()
		grid.columns = 7
		grid.position = Vector2(24, 24)
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 18)
		root.add_child(grid)
		for id in ids.slice(page * 14, page * 14 + 14):
			grid.add_child(PowerupCard.new(id, 200))
		await _shot("library_%d" % page)
		grid.queue_free()
		page += 1

	# Every small icon (toasts, banners, effect chips), at 32 and 24 px.
	for icon_size: int in [32, 24]:
		var icons := GridContainer.new()
		icons.columns = 14
		icons.position = Vector2(24, 24)
		icons.add_theme_constant_override("h_separation", 10)
		icons.add_theme_constant_override("v_separation", 10)
		root.add_child(icons)
		for id in PowerupLibrary.ids():
			var cell := VBoxContainer.new()
			cell.custom_minimum_size.x = 76
			var icon := TextureRect.new()
			icon.texture = PowerupLibrary.icon(id)
			icon.custom_minimum_size = Vector2(icon_size, icon_size)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			cell.add_child(icon)
			var label := Label.new()
			label.text = PowerupLibrary.display_name(id)
			label.add_theme_font_size_override("font_size", 10)
			label.add_theme_color_override("font_color", AppTheme.INK)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.clip_text = true
			label.custom_minimum_size.x = 76
			cell.add_child(label)
			icons.add_child(cell)
		await _shot("icons_%d" % icon_size)
		icons.queue_free()

	var row := HBoxContainer.new()
	row.position = Vector2(24, 20)
	row.add_theme_constant_override("separation", 24)
	root.add_child(row)
	var big := PowerupCard.new("counterspell", 240)
	row.add_child(big)
	var picked := PowerupCard.new("flag_hunter", 180)
	row.add_child(picked)
	picked.selected = true
	var spent := PowerupCard.new("spy_card", 180)
	row.add_child(spent)
	spent.used = true
	row.add_child(PowerupCard.new("haste", 180, true))
	var smalls := VBoxContainer.new()
	smalls.add_theme_constant_override("separation", 12)
	row.add_child(smalls)
	for id in ["time_steal", "radar_sweep", "trench"]:
		smalls.add_child(PowerupCard.new(id, 80))
	var tiny := HBoxContainer.new()
	tiny.add_theme_constant_override("separation", 8)
	tiny.position = Vector2(24, 420)
	root.add_child(tiny)
	for id in ["blitz", "interrogation", "roadblock", "quicksand", "promotion", "recall", "ceasefire"]:
		tiny.add_child(PowerupCard.new(id, 64 + 8 * (tiny.get_child_count() % 3)))
	await get_tree().create_timer(0.6).timeout
	await _shot("states")
	get_tree().quit()


func _shot(file_name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file_name + ".png"))
	print("shot ", file_name)
