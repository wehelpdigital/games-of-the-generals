extends SmokeTestBase
## Frame sheets of every Battle Clip (ClipStyles) for visual review: one PNG per style with six
## moments side by side (face-off, act, hit, reaction, X, WINS!), plus all.png with every style's
## hit frame. Odd styles are played with the winner on the right, so both directions get seen.
## Needs a real renderer; use a phone-sized window too:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/ClipShots.tscn -- --out=<dir> [--only=slug[,slug...]]
##   godot --path . --rendering-driver opengl3 --resolution 390x844 res://tests/ClipShots.tscn -- --out=<dir>

const TIMES := [0.55, 0.9, 1.08, 1.2, 1.45, 1.9]  # Clip time of each frame (the act starts at 0.62).
const HIT_FRAME := 3

var _out := "user://clip_shots"
var _only := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(_out)
	await boot()
	var ui: UIRoot = main.get_node("UI")
	await get_tree().create_timer(1.0).timeout
	var hits: Array[Image] = []
	var index := 0
	for slug: String in CosmeticCatalog.slugs("clip"):
		if _only != "" and not (slug in _only.split(",")):
			continue
		var flipped := index % 2 == 1
		index += 1
		ui.play_clash({"attacker": {"side": Ranks.WHITE, "rank": "COL"}, "defender": {"side": Ranks.BLACK, "rank": "MAJ"},
			"outcome": "defender" if flipped else "attacker", "viewer": Ranks.BLACK if flipped else Ranks.WHITE,
			"reveal": false, "style": slug})
		var start := Time.get_ticks_msec() / 1000.0
		var frames: Array[Image] = []
		for t: float in TIMES:
			var wait: float = t - (Time.get_ticks_msec() / 1000.0 - start)
			if wait > 0.0:
				await get_tree().create_timer(wait).timeout
			await RenderingServer.frame_post_draw
			frames.append(get_viewport().get_texture().get_image())
		_save_sheet(frames, slug)
		hits.append(frames[HIT_FRAME])
		await get_tree().create_timer(1.0).timeout
		print("shot ", slug)
	if hits.size() > 1:
		_save_overview(hits)
	get_tree().quit()


## Six frames in a 3×2 grid at half size.
func _save_sheet(frames: Array[Image], slug: String) -> void:
	var size := frames[0].get_size() / 2
	var sheet := Image.create_empty(size.x * 3, size.y * 2, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		var f := frames[i]
		f.convert(Image.FORMAT_RGBA8)
		f.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(f, Rect2i(Vector2i.ZERO, size), Vector2i((i % 3) * size.x, int(i / 3.0) * size.y))
	sheet.save_png(_out.path_join("%s.png" % slug))


func _save_overview(hits: Array[Image]) -> void:
	var cols := 6
	var size := hits[0].get_size() / 2  # The hit frames are already half size (see _save_sheet).
	var rows := int(ceil(hits.size() / float(cols)))
	var sheet := Image.create_empty(size.x * cols, size.y * rows, false, Image.FORMAT_RGBA8)
	for i in hits.size():
		var f := hits[i]
		f.convert(Image.FORMAT_RGBA8)
		f.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(f, Rect2i(Vector2i.ZERO, size), Vector2i((i % cols) * size.x, int(i / float(cols)) * size.y))
	sheet.save_png(_out.path_join("all.png"))
