extends SmokeTestBase
## The board for the website's share card (the picture Facebook, Messenger, X and WhatsApp show
## with a link to the game): both armies on the board, a still three-quarter view, no interface.
## tools/brand/make_social_card.py puts the logo and the tagline on it. Real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1600x840 res://tests/SocialCardShots.tscn -- --out=<dir> [--look=<featured board>]

var _out := "user://social_card"
var _look := ""


func _ready() -> void:
	var yaw := -28.0
	var pitch := -38.0
	var distance := 14.8
	var pan := Vector2(0.35, 0.5)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--look="):
			_look = arg.trim_prefix("--look=")
		elif arg.begins_with("--view="):  # yaw,pitch,distance,pan_x,pan_y
			var v := arg.trim_prefix("--view=").split(",")
			yaw = float(v[0])
			pitch = float(v[1])
			distance = float(v[2])
			pan = Vector2(float(v[3]), float(v[4]))
	DirAccess.make_dir_recursive_absolute(_out)
	ApiManager.base_url = "http://127.0.0.1:9"
	seed(7)
	await boot()
	var ui: UIRoot = main.get_node("UI")
	var game: Game3D = ui.game
	ui.visible = false
	game.show_attract(false)
	# A Featured Board's look, or the plain default one (never this computer's saved loadout).
	game.set_showcase(Loadout.complete(FeaturedBoards.look(_look) if FeaturedBoards.exists(_look) else {}))
	var rig := game.rig
	rig.attract = false
	rig.set("_target_yaw", yaw)
	rig.set("_target_pitch", pitch)
	rig.set("_target_distance", distance)
	rig.set("_target_pan", pan)
	await get_tree().create_timer(3.0).timeout
	var name := _look if _look != "" else "classic"
	get_viewport().get_texture().get_image().save_png("%s/board_%s.png" % [_out, name])
	print("saved ", name)
	finish()
