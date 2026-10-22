extends SmokeTestBase
## Renders every table topper (three at a time on the player's pedestals), flags with designed and
## uploaded-picture cloths, the Hall Banner, Feather Flag, World Flags and Philippine Flag (designs,
## pictures, both sides of the board and from the opponent's seat), an overview with the opponent's
## toppers, and texture sheets for flags, banners, feather flags and national flags.
## Real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/TopperShots.tscn -- --out=<dir>
## `--only=slug,slug` renders just those objects and stops; `--nine` just the nine-a-side shots and
## frame times.

var _out := "user://toppers"
var _only: Array = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	seed(5)
	await boot()
	var game: Game3D = main.get_node("Game3D")
	main.get_node("UI").visible = false
	game.rig.attract = false
	game.rig.set_side(Ranks.WHITE)
	game._opponent_loadout = {"toppers": {"slots": [{"slug": "topper_trophy"}, {"slug": "topper_flag_gold", "flag": {"shape": "burgee", "pattern": "cross", "emblem": "dragon", "color": "#1b3f8f", "color2": "#ffd23f"}}, {"slug": "topper_lucky_cat"}]}}
	game.refresh_cosmetics()

	if "--nine" in OS.get_cmdline_user_args():
		await _nine_a_side(game)
		Loadout.reset()
		get_tree().quit()
		return

	var right := Camera3D.new()
	right.fov = 40.0
	game.add_child(right)
	right.look_at_from_position(Vector3(3.2, 2.0, 5.9), Vector3(5.5, 0.45, 2.1))
	var left := Camera3D.new()
	left.fov = 40.0
	game.add_child(left)
	left.look_at_from_position(Vector3(-3.4, 1.9, 5.6), Vector3(-5.6, 0.4, 2.8))

	var objects: Array = ToppersLibrary.object_slugs()
	if not _only.is_empty():
		objects = objects.filter(func(s: String) -> bool: return s in _only)
	var group := 0
	while group * 3 < objects.size():
		var slots: Array = []
		for slug: String in objects.slice(group * 3, group * 3 + 3):
			slots.append({"kind": "object", "slug": slug})
		Loadout.set_toppers({"slots": slots})
		print("group %d: %s" % [group, objects.slice(group * 3, group * 3 + 3)])
		right.make_current()
		await _shot("objects_%d_right" % group, 0.8)
		left.make_current()
		await _shot("objects_%d_left" % group, 0.2)
		group += 1
	if not _only.is_empty():
		Loadout.reset()
		get_tree().quit()
		return

	var photo := _sample_photo()
	var path := Loadout.save_local_flag_image(photo)
	Loadout.set_toppers({"slots": [
		{"kind": "flag", "slug": "topper_flag_wood", "flag": {"shape": "swallowtail", "pattern": "stripes_h", "emblem": "star"}},
		{"kind": "flag", "slug": "topper_flag_steel", "flag": {"shape": "rectangle", "local_image": path}},
		{"kind": "flag", "slug": "topper_flag_gold", "flag": {"shape": "guidon", "pattern": "sunburst", "emblem": "raven", "color": "#8b5cf6", "color2": "#22f2ff"}},
	]})
	right.make_current()
	await _shot("flags_right", 0.8)
	left.make_current()
	await _shot("flags_left", 0.2)
	game.rig.camera.make_current()
	await _shot("overview", 0.3)

	# The newer cloths: a banner with the picture, a designed feather flag, a World Flag.
	Loadout.set_toppers({"slots": [
		{"kind": "flag", "slug": "topper_banner_hall", "flag": {"shape": "banner_tails", "local_image": path}},
		{"kind": "flag", "slug": "topper_feather_flag", "flag": {"shape": "feather", "pattern": "stripes_v", "emblem": "bolt", "color": "#ff4f8b", "color2": "#3d8bff"}},
		{"kind": "flag", "slug": "topper_flag_world", "flag": {"country": "jp"}},
	]})
	right.make_current()
	await _shot("cloths_right", 1.0)
	left.make_current()
	await _shot("cloths_left", 0.2)
	Loadout.set_toppers({"slots": [
		{"kind": "flag", "slug": "topper_flag_philippines"},
		{"kind": "flag", "slug": "topper_feather_flag", "flag": {"shape": "feather_wave", "local_image": path}},
		{"kind": "flag", "slug": "topper_banner_hall", "flag": {"shape": "banner_point", "pattern": "sunburst", "emblem": "crown", "color": "#8b5cf6", "color2": "#ffd23f"}},
	]})
	right.make_current()
	await _shot("cloths2_right", 1.0)
	left.make_current()
	await _shot("cloths2_left", 0.2)
	# The opponent's seat: their view of our cloths' backs (pictures still read the right way).
	var across := Camera3D.new()
	across.fov = 40.0
	game.add_child(across)
	across.look_at_from_position(Vector3(-3.0, 2.1, -1.4), Vector3(-5.6, 0.75, 2.4))
	across.make_current()
	await _shot("cloths2_from_opponent", 0.3)
	var across_right := Camera3D.new()
	across_right.fov = 40.0
	game.add_child(across_right)
	across_right.look_at_from_position(Vector3(3.0, 2.1, -1.4), Vector3(5.6, 0.75, 2.2))
	across_right.make_current()
	await _shot("cloths2_from_opponent_right", 0.2)
	game.rig.camera.make_current()
	await _shot("cloths_overview", 0.3)
	_cloth_sheet(photo)
	await _nine_a_side(game)

	# Flag design sheet: every shape and pattern, a few emblems.
	var sheet := Image.create_empty(1344, 864, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("efe6d6"))
	var shapes: Array = FlagFactory.shapes("flag")
	var patterns: Array = FlagFactory.PATTERNS.keys()
	var emblems: Array = FlagFactory.EMBLEMS.keys()
	for i in 16:
		var design := {"shape": shapes[i % shapes.size()], "pattern": patterns[i % patterns.size()], "emblem": emblems[i % emblems.size()],
			"color": FlagFactory.PALETTE[i % 16], "color2": FlagFactory.PALETTE[(i * 5 + 3) % 16]}
		var img: Image = FlagFactory.texture(design).get_image()
		img.decompress()
		if img.has_mipmaps():
			img.clear_mipmaps()
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % 4) * 336, (i / 4) * 216))
	var with_photo: Image = FlagFactory.texture({"shape": "wave"}, photo).get_image()
	with_photo.clear_mipmaps()
	sheet.save_png("%s/flag_sheet.png" % _out)
	with_photo.save_png("%s/flag_photo.png" % _out)
	print("saved flag sheets")
	Loadout.reset()
	get_tree().quit()


## Banners and feather flags in every shape (designed and with a picture), and a row of national flags.
func _cloth_sheet(photo: Image) -> void:
	var sheet := Image.create_empty(2240, 1180, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("efe6d6"))
	var i := 0
	var y := 0
	for form: String in ["banner", "feather"]:
		var x := 0
		var tallest := 0
		for shape: String in FlagFactory.shapes(form):
			var design := {"shape": shape, "pattern": FlagFactory.PATTERNS.keys()[i % 9], "emblem": FlagFactory.EMBLEMS.keys()[1 + i % 8],
				"color": FlagFactory.PALETTE[i % 16], "color2": FlagFactory.PALETTE[(i * 5 + 3) % 16]}
			for pic: Variant in [null, photo]:
				var img: Image = FlagFactory.texture(design, pic).get_image()
				img.clear_mipmaps()
				sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, y))
				x += img.get_width() + 6
				tallest = maxi(tallest, img.get_height())
			i += 1
		y += tallest + 10
	var col := 0
	for code: String in ["ph", "us", "jp", "np", "br", "gb", "kr", "za", "ca", "in", "mx", "ch"]:
		var img: Image = FlagFactory.texture({"shape": "country", "country": code}).get_image()
		img.clear_mipmaps()
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(col * 180, y))
		col += 1
	sheet.save_png("%s/cloth_sheet.png" % _out)
	print("saved cloth sheet")


## Nine toppers and six table decors a side (30 things on the table): the default view from both
## seats, eye level (your back ones shrink under your line of sight), and the frame time with and
## without them, on High and Low graphics (vsync off).
func _nine_a_side(game: Game3D) -> void:
	var mine := ["topper_cactus", "topper_flag_philippines", "topper_banner_hall", "topper_trophy", "topper_country_jp",
		"topper_feather_flag", "topper_lucky_cat", "topper_country_br", "topper_teddy"]
	var theirs := ["topper_rocket", "topper_country_us", "topper_dino", "topper_snow_globe", "topper_flag_world",
		"topper_toy_robot", "topper_country_kr", "topper_bonsai", "topper_lava_lamp"]
	var slots := func(picks: Array) -> Array:
		var out: Array = []
		for i in picks.size():
			out.append({"kind": ToppersLibrary.kind_of(picks[i]), "slug": picks[i], "spot": ToppersLibrary.SPOT_ORDER[i]})
		return out
	var my_decors := {"items": ["decor_desk_lamp", "decor_sari_sari", "decor_book_stack", "decor_potted_fern", "decor_globe", "decor_field_radio"].map(
		func(slug: String) -> Dictionary: return {"slug": slug})}
	var their_decors := {"items": ["decor_retro_tv", "decor_lantern_pair", "decor_napping_cat", "decor_rc_car", "decor_sunflower_vase", "decor_typewriter"].map(
		func(slug: String) -> Dictionary: return {"slug": slug})}
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # Frame times as rendered, not as refreshed.
	for node in main.find_children("*", "", true, false):  # The title's showcase would re-dress the board.
		if node is FeatureShowcase:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	Loadout.set_toppers({"slots": []})
	Loadout.set_decors({"items": []})
	game._opponent_loadout = {}
	game.set_showcase({})  # Our own loadout on our side (not the menu's showcase look).
	game.rig.camera.make_current()
	game.rig.set_side(Ranks.WHITE)
	game.rig.reset_view()
	var bare := await _frame_stats(120)
	var built := Time.get_ticks_usec()
	Loadout.set_toppers({"slots": slots.call(mine)})
	Loadout.set_decors(my_decors)
	game._opponent_loadout = {"toppers": {"slots": slots.call(theirs)}, "decors": their_decors}
	game.refresh_cosmetics()
	print("built 18 toppers and 12 decors in %.1f ms" % ((Time.get_ticks_usec() - built) / 1000.0))
	await _shot("nine_default", 1.2)
	var full := await _frame_stats(120)
	print("High graphics, bare: %s; with 18 toppers and 12 decors: %s" % [_stats_text(bare), _stats_text(full)])
	var was := Graphics.get_choice()
	Graphics.set_choice("low")
	await get_tree().create_timer(0.5).timeout
	var low_full := await _frame_stats(120)
	Loadout.set_toppers({"slots": []})
	Loadout.set_decors({"items": []})
	game._opponent_loadout = {}
	game.refresh_cosmetics()
	await get_tree().create_timer(0.5).timeout
	var low_bare := await _frame_stats(120)
	print("Low graphics, bare: %s; with 18 toppers and 12 decors: %s" % [_stats_text(low_bare), _stats_text(low_full)])
	Graphics.set_choice(was)
	Loadout.set_toppers({"slots": slots.call(mine)})
	Loadout.set_decors(my_decors)
	game._opponent_loadout = {"toppers": {"slots": slots.call(theirs)}, "decors": their_decors}
	game.refresh_cosmetics()
	game.rig.frame("decors")
	await _shot("decors_both_sides", 1.6)
	game.rig.reset_view()
	await get_tree().create_timer(1.2).timeout
	game.rig.set("_target_pitch", -5.0)
	game.rig.set("_target_distance", 9.0)
	await _shot("nine_eye_level", 1.6)
	var eye_level := game.rig.camera.global_transform
	game.rig.reset_view()
	await get_tree().create_timer(1.2).timeout
	# The rival's seat: the same shots turned half a turn round the board.
	var rival := Camera3D.new()
	rival.fov = game.rig.camera.fov
	game.add_child(rival)
	var turn := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	rival.global_transform = turn * game.rig.camera.global_transform
	rival.make_current()
	await _shot("nine_from_rival", 1.0)
	rival.global_transform = turn * eye_level
	await _shot("nine_from_rival_eye_level", 1.6)
	game.rig.camera.make_current()
	rival.queue_free()


## Over `count` frames: the average frame time and GPU render time (ms), and draw calls per frame.
func _frame_stats(count: int) -> Array:
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	await get_tree().process_frame
	var start := Time.get_ticks_usec()
	var gpu := 0.0
	for i in count:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	return [(Time.get_ticks_usec() - start) / 1000.0 / count, gpu / count, draws]


func _stats_text(stats: Array) -> String:
	return "%.2f ms a frame, %.2f ms GPU, %d draw calls" % stats


## A stand-in "uploaded photo": sky gradient, sun and hills.
func _sample_photo() -> Image:
	var img := Image.create_empty(320, 240, false, Image.FORMAT_RGBA8)
	for y in 240:
		for x in 320:
			var c := Color("3d8bff").lerp(Color("ffd6a5"), y / 240.0)
			if Vector2(x - 220, y - 80).length() < 34:
				c = Color("ffd23f")
			if y > 170 + 25 * sin(x / 40.0):
				c = Color("27c98f")
			img.set_pixel(x, y, c)
	return img


func _shot(file: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("saved ", file)
