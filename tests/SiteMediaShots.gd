extends "res://tests/StoreShots.gd"
## The studio website's pictures and videos of the 3D board alone, with no interface over it
## (tools/store/site_media.py turns them into the website's files). Offline like StoreShots, and a
## real renderer:
##   godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 res://tests/SiteMediaShots.tscn -- --api-url=http://127.0.0.1:9 --out=<dir> --set=arenas --size=2560x1440
##   godot ... --fixed-fps 30 ... -- ... --set=tour --size=1920x1080 [--seconds=3.6]
## arenas: <out>/arena_<look>.png, one still per look with the arena around the board.
## tour: <out>/f%06d.jpg, the camera turning slowly over each look in turn; prints
## "MARK <look> <first frame> <frames>" for each.
## --looks=fb_a,fb_b picks the looks (default ARENAS or TOUR); --framing=<name>[,<name>] FRAMINGS
## entries (arenas: each look in each; tour: the first).

## The website's arena strip: the world cultures and a few of the fun ones.
const ARENAS := ["fb_world_japan", "fb_world_morocco", "fb_world_kenya", "fb_world_italy", "fb_world_brazil",
	"fb_world_india", "fb_world_mexico", "fb_world_korea", "fb_world_thailand", "fb_world_france",
	"fb_world_netherlands", "fb_world_peru", "fb_world_canada", "fb_world_polynesia", "fb_kalayaan",
	"fb_fiesta", "fb_cyber_neon", "fb_lava_fire", "fb_space_opera", "fb_ocean_water"]
## The hero video's tour.
const TOUR := ["fb_world_japan", "fb_world_morocco", "fb_world_kenya", "fb_fiesta", "fb_world_brazil", "fb_cyber_neon"]
## Camera framings: [yaw, pitch, distance, pan x, pan y, armies].
const FRAMINGS := {
	"gallery": [-22.0, -23.0, 15.0, 0.0, 0.1, "full"],
	"close": [-24.0, -18.0, 11.5, 0.0, 0.2, "battle"],
}

var _looks_list: Array = []
var _seconds := 3.6
var _framing := ""


func _ready() -> void:
	_out = "user://site_media"
	_set = "arenas"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--set="):
			_set = arg.trim_prefix("--set=")
		elif arg.begins_with("--size="):
			var s := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(s[0]), int(s[1]))
		elif arg.begins_with("--looks="):
			_looks_list = Array(arg.trim_prefix("--looks=").split(",", false))
		elif arg.begins_with("--seconds="):
			_seconds = float(arg.trim_prefix("--seconds="))
		elif arg.begins_with("--framing="):
			_framing = arg.trim_prefix("--framing=")
	DirAccess.make_dir_recursive_absolute(_out)
	if ApiManager.base_url.rstrip("/") == ApiManager.DEFAULT_BASE_URL.rstrip("/"):
		print("REFUSED: run with -- --api-url=http://127.0.0.1:9 (the shots never use a server).")
		get_tree().quit(1)
		return
	Graphics.choice = "high"  # In memory only, like StoreShots.
	Graphics._loaded = true
	Social.auto_connect = false
	Store.auto_restore = false
	seed(11)
	if _looks_list.is_empty():
		_looks_list = TOUR if _set == "tour" else ARENAS
	var vp := SubViewport.new()
	vp.size = _size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var game: Game3D = load("res://scenes/game/Game3D.tscn").instantiate()
	vp.add_child(game)
	await frames(4)
	vp.msaa_3d = Viewport.MSAA_4X
	game.rig.attract = false
	if _set == "tour":
		await _tour(vp, game)
	else:
		await _arenas(vp, game)
	vp.queue_free()
	print("\n%d files in %s" % [_shots, ProjectSettings.globalize_path(_out)])
	finish()


func _arenas(vp: SubViewport, game: Game3D) -> void:
	var framings: Array = Array(_framing.split(",", false)) if _framing != "" else ["gallery"]
	for slug: String in _looks_list:
		if not FeaturedBoards.exists(slug):
			print("  FAIL  no Featured Board ", slug)
			failures += 1
			continue
		for framing: String in framings:
			_dress(game, slug, framing)
			await get_tree().create_timer(3.2).timeout
			await RenderingServer.frame_post_draw
			var file := "arena_%s%s.png" % [slug.trim_prefix("fb_"), "" if framings.size() == 1 else "_" + framing]
			vp.get_texture().get_image().save_png("%s/%s" % [_out, file])
			_shots += 1
			print("saved ", file)


## Each look in turn, the camera sweeping a few degrees round it at an even pace; the first
## second and a half of each is left out so the arena has loaded and the sky has settled.
func _tour(vp: SubViewport, game: Game3D) -> void:
	var count := int(round(_seconds * 30.0))
	var sweep := 16.0
	var at := 0
	var marks := PackedStringArray()
	for slug: String in _looks_list:
		if not FeaturedBoards.exists(slug):
			continue
		var spec: Array = FRAMINGS[_framing if _framing != "" else "close"]
		_dress(game, slug, _framing if _framing != "" else "close")
		_hold(game.rig, spec[0] - sweep * 0.5)
		await get_tree().create_timer(1.5).timeout
		marks.append("%s %d %d" % [slug, at, count])
		print("MARK ", marks[-1])
		for i in count:
			_hold(game.rig, spec[0] - sweep * 0.5 + sweep * float(i) / float(count))
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg("%s/f%06d.jpg" % [_out, at], 0.95)
			at += 1
		_shots += count
	# site_media.py cuts the tour at these.
	FileAccess.open("%s/marks.txt" % _out, FileAccess.WRITE).store_string("\n".join(marks) + "\n")


func _dress(game: Game3D, slug: String, framing: String) -> void:
	var spec: Array = FRAMINGS[framing]
	var look := Loadout.complete(FeaturedBoards.look(slug))
	game.set_showcase(look, look)
	game.board.sync_pieces(_armies(spec[5]))
	var rig := game.rig
	rig.screen_shift = Vector2.ZERO
	for key: String in ["_pitch", "_target_pitch"]:
		rig.set(key, spec[1])
	for key: String in ["_distance", "_target_distance"]:
		rig.set(key, spec[2])
	for key: String in ["_pan", "_target_pan"]:
		rig.set(key, Vector2(spec[3], spec[4]))
	_hold(rig, spec[0])


## The camera at this yaw now, with no easing toward it.
func _hold(rig: CameraRig, yaw: float) -> void:
	rig.set("_yaw", yaw)
	rig.set("_target_yaw", yaw)
