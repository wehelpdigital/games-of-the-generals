extends Node
## Close-up contact sheets of looks: chip skins on both sides (in any chip shapes), and whole boards
## or territories from above, so new items can be judged side by side. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 960x540 res://tests/LookSheets.tscn -- --out=<png> --kind=chips|boards|territories --slugs=a,b [--shapes=shape_classic,shape_coin]

var game: Game3D
var cam: Camera3D


func _ready() -> void:
	var out := ""
	var kind := "chips"
	var slugs: PackedStringArray = []
	var shapes: PackedStringArray = ["shape_classic"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--kind="):
			kind = arg.trim_prefix("--kind=")
		elif arg.begins_with("--slugs="):
			slugs = arg.trim_prefix("--slugs=").split(",")
		elif arg.begins_with("--shapes="):
			shapes = arg.trim_prefix("--shapes=").split(",")
	game = load("res://scenes/game/Game3D.tscn").instantiate()
	add_child(game)
	await _wait(0.8)
	game.set_showcase(Loadout.complete({}), Loadout.complete({}))
	game.rig.set_process(false)
	cam = game.rig.camera
	var board: Board3D = game.board
	board.set_mode(Board3D.Mode.SPECTATE, Ranks.WHITE, false)
	var frames: Array[Image] = []
	if kind == "chips":
		board.sync_pieces([
			{"id": "w1", "side": Ranks.WHITE, "x": 3, "y": 2, "rank": "G5"},
			{"id": "w2", "side": Ranks.WHITE, "x": 4, "y": 2, "rank": "SPY"},
			{"id": "b1", "side": Ranks.BLACK, "x": 5, "y": 2, "rank": null},
			{"id": "b2", "side": Ranks.BLACK, "x": 6, "y": 2, "rank": null}])
		await _wait(0.3)
		for piece: Piece3D in board.pieces.values():
			if piece.side == Ranks.BLACK:
				piece.face_toward(Ranks.WHITE)
		_aim(Vector3(0.5, 1.9, 5.4), Vector3(0.5, 0.3, 1.5), 36.0)
		for slug: String in slugs:
			for shape: String in shapes:
				board.set_chip_shape(Ranks.WHITE, shape)
				board.set_chip_shape(Ranks.BLACK, shape)
				board.set_piece_skin(Ranks.WHITE, slug)
				board.set_piece_skin(Ranks.BLACK, slug)
				await _wait(0.25)
				for piece: Piece3D in board.pieces.values():
					if piece.side == Ranks.BLACK:
						piece.face_toward(Ranks.WHITE)
				await _wait(0.15)
				frames.append(await _grab())
	else:
		board.sync_pieces([{"id": "a", "side": Ranks.WHITE, "x": 3, "y": 2, "rank": "G5"},
			{"id": "b", "side": Ranks.BLACK, "x": 5, "y": 5, "rank": null}])
		_aim(Vector3(0.0, 9.5, 8.5), Vector3(0.0, -0.3, 0.6), 42.0)
		for slug: String in slugs:
			if kind == "boards":
				board.set_board_theme(slug)
			else:
				board.set_territory(Ranks.WHITE, slug)
				board.set_territory(Ranks.BLACK, slug)
			await _wait(0.25)
			frames.append(await _grab())
	var cols := 4
	var w := 480
	var h := 270
	var rows := ceili(frames.size() / float(cols))
	var sheet := Image.create_empty(cols * w, rows * h, false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	for i in frames.size():
		var f := frames[i]
		f.resize(w, h, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(f, Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	sheet.save_png(out)
	print("saved ", out)
	get_tree().quit()


func _aim(from: Vector3, at: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.global_position = from
	cam.look_at(at, Vector3.UP)


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
