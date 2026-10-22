extends SmokeTestBase
## Frame sheets of the motion cosmetics for visual review. Move styles: one row per style, seven
## moments through a sideways move (x 4 to x 5 on row 2, seen from the side). Victory finales: one
## row per finale, six moments over the white half. Deploy entrances: one row per entrance, six
## moments as the white army arrives. Finales and entrances use the match camera. Real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/MotionShots.tscn -- --out=<dir> [--only=<slug>[,<slug>...]] [--kind=move|finale|entrance]

const CELL := Vector2i(256, 240)
const MOMENTS := [0.0, 0.15, 0.3, 0.45, 0.6, 0.78, 1.02]  ## Shares of the move's time.
const ROWS := 6

var _out := "user://motion"
var _only := ""
var _picked: Array = []  # --only=a,b,c
var _kind := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
			_picked = Array(_only.split(","))
		elif arg.begins_with("--kind="):
			_kind = arg.trim_prefix("--kind=")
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
	if _kind in ["", "finale"]:
		await _finales(game, camera)
	if _kind in ["", "entrance"]:
		await _entrances(game)
	if _kind in ["finale", "entrance"]:
		finish()
		return
	game.rig.set_process(false)
	camera.fov = 40.0
	camera.global_position = middle + Vector3(0.0, 0.7, 3.0)
	camera.look_at(middle, Vector3.UP)
	var slugs: Array = CosmeticCatalog.slugs("move").filter(func(s: String) -> bool: return _only == "" or s in _picked)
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


## Victory finales: a small army on the white half, six moments through each finale.
func _finales(game: Game3D, camera: Camera3D) -> void:
	var board := game.board
	# The match camera's own end-of-game view: behind the white half, looking down at the board.
	camera.fov = 40.0
	game.rig.set_process(true)
	game.rig.attract = false
	game.rig.set_side(Ranks.WHITE)
	game.rig.reset_view()
	await get_tree().create_timer(1.0).timeout
	var army: Array = []
	var ranks := ["G5", "COL", "SPY", "MAJ", "CPT", "1LT", "SGT", "PVT", "FLG"]
	for y in range(1, 3):
		for x in Ranks.COLS:
			if (x + y) % 2 == 0:
				army.append({"id": "w%d_%d" % [x, y], "side": Ranks.WHITE, "x": x, "y": y, "rank": ranks[(x + y) % ranks.size()]})
	board.sync_pieces(army)
	await get_tree().create_timer(0.5).timeout
	var moments := [0.2, 0.55, 0.9, 1.3, 1.75, 2.25]
	var cell := Vector2i(320, 180)
	var slugs: Array = CosmeticCatalog.slugs("finale").filter(func(s: String) -> bool: return _only == "" or s in _picked)
	var sheet: Image = null
	var row := 0
	var page := 0
	for slug: String in slugs:
		if sheet == null:
			sheet = Image.create_empty(cell.x * moments.size(), cell.y * 5, false, Image.FORMAT_RGBA8)
			sheet.fill(Color("1d1736"))
		var fx := FinaleFX.play(board, Ranks.WHITE, slug)
		var began := Time.get_ticks_msec() / 1000.0
		for i in moments.size():
			var wait: float = moments[i] - (Time.get_ticks_msec() / 1000.0 - began)
			if wait > 0.0:
				await get_tree().create_timer(wait).timeout
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			if i == 3:
				shot.save_png("%s/%s.png" % [_out, slug])  # One full-size moment per finale.
			shot.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, cell), Vector2i(i * cell.x, row * cell.y))
		if fx.is_running():
			await fx.finished
		await get_tree().create_timer(1.7).timeout
		print("shot ", slug)
		row += 1
		if row == 5:
			sheet.save_png("%s/finales_%d.png" % [_out, page])
			sheet = null
			row = 0
			page += 1
	if sheet != null:
		sheet.save_png("%s/finales_%d.png" % [_out, page])


## Deploy entrances: the white army arrives, six moments through each entrance.
func _entrances(game: Game3D) -> void:
	var board := game.board
	game.rig.set_process(true)
	game.rig.attract = false
	game.rig.set_side(Ranks.WHITE)
	game.rig.reset_view()
	await get_tree().create_timer(1.0).timeout
	var army: Array = []
	var ranks := ["G5", "COL", "SPY", "MAJ", "CPT", "1LT", "SGT", "PVT", "FLG"]
	for y in range(0, 3):
		for x in Ranks.COLS:
			if (x + y) % 3 != 1:
				army.append({"id": "w%d_%d" % [x, y], "side": Ranks.WHITE, "x": x, "y": y, "rank": ranks[(x + y) % ranks.size()]})
	var moments := [0.1, 0.35, 0.6, 0.85, 1.1, 1.45]
	var cell := Vector2i(320, 180)
	var slugs: Array = CosmeticCatalog.slugs("entrance").filter(func(s: String) -> bool: return _only == "" or s in _picked)
	var sheet: Image = null
	var row := 0
	var page := 0
	board.entrances_enabled = true
	for slug: String in slugs:
		if sheet == null:
			sheet = Image.create_empty(cell.x * moments.size(), cell.y * 5, false, Image.FORMAT_RGBA8)
			sheet.fill(Color("1d1736"))
		board.sync_pieces([])
		while board.is_animating():
			await get_tree().process_frame
		board.reset_entrances()
		board.set_entrance(Ranks.WHITE, slug)
		board.sync_pieces(army)
		var began := Time.get_ticks_msec() / 1000.0
		for i in moments.size():
			var wait: float = moments[i] - (Time.get_ticks_msec() / 1000.0 - began)
			if wait > 0.0:
				await get_tree().create_timer(wait).timeout
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			if i == 2:
				shot.save_png("%s/%s.png" % [_out, slug])
			shot.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, cell), Vector2i(i * cell.x, row * cell.y))
		while board.is_animating():
			await get_tree().process_frame
		print("shot ", slug)
		row += 1
		if row == 5:
			sheet.save_png("%s/entrances_%d.png" % [_out, page])
			sheet = null
			row = 0
			page += 1
	if sheet != null:
		sheet.save_png("%s/entrances_%d.png" % [_out, page])
	board.entrances_enabled = false
