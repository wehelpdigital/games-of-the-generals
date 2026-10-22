extends Node
## Close-ups and match-camera shots of auras, board glows and move trails, a few slugs at a time,
## for checking new or changed items. Each slug gets a match view and a close view side by side
## in one contact sheet per category. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/LookShots.tscn -- --out=<dir> --category=aura|glow|trail --slugs=a,b,c [--audio-driver Dummy]

const CELL := Vector2i(640, 360)

var out_dir := "user://look_shots"
var category := "aura"
var slugs: Array = []
var game: Game3D
var board: Board3D
var _aimed: Array = []  # [from, at, fov] while a fixed camera is in use (re-applied every wait)


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--category="):
			category = arg.trim_prefix("--category=")
		elif arg.begins_with("--slugs="):
			slugs = Array(arg.trim_prefix("--slugs=").split(","))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/game/Game3D.tscn").instantiate()
	add_child(game)
	await _wait(0.6)
	game.rig.attract = false
	board = game.board
	if slugs.is_empty():
		slugs = CosmeticCatalog.slugs(category)
	var frames: Array[Image] = []
	for slug: String in slugs:
		match category:
			"aura":
				frames.append_array(await _aura(slug))
			"glow":
				frames.append_array(await _glow(slug))
			"trail":
				frames.append_array(await _trail(slug))
	_sheet("%s_sheet" % category, frames, 4)
	get_tree().quit()


func _aura(slug: String) -> Array[Image]:
	_full_armies()
	board.set_aura(Ranks.WHITE, slug)
	board.set_aura(Ranks.BLACK, slug)
	_camera(9.0, -58.0, Vector2(0.0, 1.6))
	await _wait(1.0)
	var far := await _grab()
	_aim(Vector3(0.0, 1.95, 4.4), Vector3(0.0, 0.55, 1.5), 34.0)
	await _wait(0.4)
	var near := await _grab()
	game.rig.set_process(true)
	return [far, near]


func _glow(slug: String) -> Array[Image]:
	_full_armies()
	board.set_board_glow(Ranks.WHITE, slug)
	_camera(12.0, -48.0, Vector2(0.0, 1.0))
	await _wait(1.0)
	var far := await _grab()
	_aim(Vector3(3.2, 1.9, 7.0), Vector3(2.2, 0.1, 3.9), 36.0)
	await _wait(0.3)
	var near := await _grab()
	game.rig.set_process(true)
	board.set_board_glow(Ranks.WHITE, BoardGlowFX.NONE)
	return [far, near]


func _trail(slug: String) -> Array[Image]:
	board.sync_pieces([{"id": "runner", "side": Ranks.WHITE, "rank": "SPY", "x": 2, "y": 2},
		{"id": "watcher", "side": Ranks.BLACK, "rank": null, "x": 7, "y": 5}])
	board.set_trail(Ranks.WHITE, slug)
	_aim(Vector3(0.0, 3.6, 4.4), Vector3(0.0, 0.0, 1.2), 44.0)
	await _wait(0.3)
	var runner: Piece3D = board.pieces["runner"]
	runner.snap_to(Board3D.cell_to_local(Vector2i(2, 2)))
	await _wait(0.1)
	runner.slide_to(Board3D.cell_to_local(Vector2i(6, 2)))
	await _wait(0.42)
	var mid := await _grab()
	await _wait(0.45)
	var after := await _grab()
	board.set_trail(Ranks.WHITE, TrailFX.NONE)
	await _wait(2.0)
	return [mid, after]


# --- Helpers -------------------------------------------------------------------------------------

func _full_armies() -> void:
	var list: Array = []
	var i := 0
	seed(5)
	for side: String in [Ranks.WHITE, Ranks.BLACK]:
		for p: Dictionary in Ranks.random_formation(side):
			list.append({"id": "%s%d" % [side, i], "side": side, "x": p["x"], "y": p["y"], "rank": p["rank"] if side == Ranks.WHITE else null})
			i += 1
	board.sync_pieces(list)


func _camera(distance: float, pitch: float, pan: Vector2) -> void:
	var rig := game.rig
	_aimed = []
	rig.set_process(true)
	rig._target_distance = distance
	rig._distance = distance
	rig._target_pitch = pitch
	rig._pitch = pitch
	rig._target_pan = pan
	rig._pan = pan
	rig._target_yaw = 0.0
	rig._yaw = 0.0


func _aim(from: Vector3, at: Vector3, fov: float) -> void:
	_aimed = [from, at, fov]
	game.rig.set_process(false)
	var cam: Camera3D = game.rig.camera
	cam.fov = fov
	cam.global_position = from
	cam.look_at(at, Vector3.UP)


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	return image


func _sheet(name: String, frames: Array[Image], columns: int) -> void:
	var rows := ceili(frames.size() / float(columns))
	var sheet := Image.create_empty(CELL.x * columns, CELL.y * maxi(rows, 1), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.1, 0.1, 0.12))
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, CELL), Vector2i((i % columns) * CELL.x, (i / columns) * CELL.y))
	var path := "%s/%s.png" % [out_dir, name]
	sheet.save_png(path)
	print("saved %s: %s" % [path, ", ".join(slugs)])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	if not _aimed.is_empty():
		var cam: Camera3D = game.rig.camera
		cam.fov = _aimed[2]
		cam.global_position = _aimed[0]
		cam.look_at(_aimed[1], Vector3.UP)
	await RenderingServer.frame_post_draw
