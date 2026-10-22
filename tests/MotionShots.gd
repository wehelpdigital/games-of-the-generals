extends SmokeTestBase
## Frame sheets of every move style for visual review: one row per style, seven moments through a
## sideways move (the piece goes from x 4 to x 5 on row 2, seen from the side). Real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/MotionShots.tscn -- --out=<dir> [--only=<slug>]

const CELL := Vector2i(256, 240)
const MOMENTS := [0.0, 0.15, 0.3, 0.45, 0.6, 0.78, 1.02]  ## Shares of the move's time.
const ROWS := 6

var _out := "user://motion"
var _only := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(_out)
	ApiManager.base_url = "http://127.0.0.1:9"
	await boot()
	var ui: UIRoot = main.get_node("UI")
	ui.visible = false
	ui.process_mode = Node.PROCESS_MODE_DISABLED  # The title screen's showcase would re-dress the board.
	var game: Game3D = main.get_node("Game3D")
	game.rig.set_process(false)
	var camera := game.rig.camera
	game.set_showcase(Loadout.complete({}), Loadout.complete({}))
	var board := game.board
	# From the side and a little above, centred between the two tiles, with room for high arcs.
	var middle := board.to_global((Board3D.cell_to_local(Vector2i(4, 2)) + Board3D.cell_to_local(Vector2i(5, 2))) * 0.5 + Vector3(0.0, 0.8, 0.0))
	camera.fov = 40.0
	camera.global_position = middle + Vector3(0.0, 0.7, 3.0)
	camera.look_at(middle, Vector3.UP)
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	camera.make_current()
	await frames(2)
	board.set_mode(Board3D.Mode.SPECTATE, Ranks.WHITE, false)
	var slugs: Array = CosmeticCatalog.slugs("move").filter(func(s: String) -> bool: return _only == "" or s == _only)
	var sheet: Image = null
	var row := 0
	var page := 0
	for slug: String in slugs:
		board.set_move_style(Ranks.WHITE, slug)
		board.sync_pieces([{"id": "m", "side": Ranks.WHITE, "x": 4, "y": 2, "rank": "G5"},
			{"id": "n", "side": Ranks.WHITE, "x": 3, "y": 1, "rank": "SPY"}])
		await get_tree().create_timer(0.5).timeout
		var time := MoveStyles.duration(slug, 1.0, false) if slug != MoveStyles.DEFAULT else MoveStyles.budget(1.0, false)
		if sheet == null:
			sheet = Image.create_empty(CELL.x * MOMENTS.size(), CELL.y * ROWS, false, Image.FORMAT_RGBA8)
			sheet.fill(Color("1d1736"))
		board.apply_move_result({"piece_id": "m", "from": {"x": 4, "y": 2}, "to": {"x": 5, "y": 2}, "clash": null})
		var began := Time.get_ticks_msec() / 1000.0
		for i in MOMENTS.size():
			var wait: float = MOMENTS[i] * time - (Time.get_ticks_msec() / 1000.0 - began)
			if wait > 0.0:
				await get_tree().create_timer(wait).timeout
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			var w := shot.get_width()
			var crop := shot.get_region(Rect2i(int(w * 0.2), 0, int(w * 0.6), shot.get_height()))  # The middle, where it moves.
			crop.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, row * CELL.y))
		while board.is_animating():
			await get_tree().process_frame
		print("shot ", slug)
		row += 1
		if row == ROWS:
			sheet.save_png("%s/moves_%d.png" % [_out, page])
			sheet = null
			row = 0
			page += 1
	if sheet != null:
		sheet.save_png("%s/moves_%d.png" % [_out, page])
	finish()
