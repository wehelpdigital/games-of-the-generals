extends "res://tests/ThemeSweepShots.gd"
## World Cultures review shots (WorldCultures), per country: its arena in a practice match with both
## armies set up (the player's camera and a low hero angle), the home screen in its interface theme,
## My Board wearing its Featured Board (with the country's table decors), and the shop shelf of its
## collection. Each shot runs the same TextAudit / LayoutAudit as ThemeSweepShots. With --perf it also
## lists every country's arena against reference arenas: draw calls, objects and primitives in a match
## frame, and the arena's vertex count. Fake data, no server. Real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/WorldCultureShots.tscn -- --out=<dir> [--countries=world_japan,...] [--perf]
## Shots go to <out>/<country>/<shot>.png.

const REFERENCE_ARENAS := ["classic", "rice_terraces", "lantern_street", "great_wave_coast", "fiesta_plaza"]

var _countries: Array = WorldCultures.ORDER
var _perf := false


func _ready() -> void:
	_out = "user://screenshots/world_cultures"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--countries="):
			_countries = Array(arg.trim_prefix("--countries=").split(","))
		elif arg == "--perf":
			_perf = true
	Social.auto_connect = false
	GoogleSignIn.test_web = true
	await boot()
	var ui: UIRoot = main.get_node("UI")
	ApiManager.base_url = "http://127.0.0.1:9"
	ApiManager.mock = func(_method: int, path: String, _body: Variant) -> Dictionary:
		if path == "/api/config":
			return {"ok": true, "status": 200, "data": {"google_login": true, "season": null, "maintenance_message": ""}, "error": ""}
		return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}
	_fake_pictures()
	_profile = _fake_profile()
	Profile.mock = _mock
	Profile.tiers = _fake_tiers()
	Economy.mock = _economy
	_missions = _fake_missions()
	ServerConfig.values["dashboard_theme"] = "classic"
	ServerConfig.values["season"] = null
	ServerConfig.values["maintenance_message"] = ""
	ServerConfig.values["shop_test_mode"] = true  # Everything owned, so the whole look can be worn.
	_log_in()
	for country: String in _countries:
		if not WorldCultures.has(country):
			print("unknown country ", country)
			continue
		_theme = country
		_issues = []
		DirAccess.make_dir_recursive_absolute("%s/%s" % [_out, country])
		await _country(ui, country)
		print("COUNTRY %s: %d issues" % [country, _issues.size()])
		_total += _issues.size()
	if _perf:
		await _measure(ui)
	ui.apply_ui_theme(UiThemes.DEFAULT, false)
	Loadout.reset()
	_log_out()
	ApiManager.mock = Callable()
	GoogleSignIn.test_web = false
	print("\n%d screenshots in %s, %d issues" % [_shots, ProjectSettings.globalize_path(_out), _total])
	finish()


## Wears the country's Featured Board, its table decors and its interface theme.
func _dress(country: String) -> void:
	var info: Dictionary = WorldCultures.COUNTRIES[country]
	var look := FeaturedBoards.look(str(info["featured"]))
	for category: String in look:
		if category == "toppers":
			Loadout.set_toppers(look[category])
		elif category in Loadout.DEFAULTS:
			Loadout.equip(category, str(look[category]))
	var decors: Array = []
	var places := [["L", 0.3, 0.45], ["R", 0.3, 0.45]]
	for slug: String in CosmeticCatalog.slugs("decor"):
		if CosmeticCatalog.collection_of("decor", slug) == country and decors.size() < places.size():
			var place: Array = places[decors.size()]
			decors.append({"slug": slug, "zone": place[0], "u": place[1], "v": place[2]})
	Loadout.set_decors({"items": decors})
	(main.get_node("UI") as UIRoot).apply_ui_theme(str(info["ui_theme"]), false)


func _country(ui: UIRoot, country: String) -> void:
	_dress(country)
	ui.show_screen("dashboard")
	await frames(3)
	ui.close_dialog()
	await _snap("01_home", 1.4)
	ui.show_screen("my_board")
	await _snap("02_my_board", 1.6)
	ui.show_screen("shop")
	await frames(3)
	var shop: Screen = ui.screen("shop")
	shop.call("_switch", "themes", country)
	await _snap("03_shop_shelf", 2.5)
	# A practice match: both armies set up, from the player's seat and a low hero angle.
	ui.show_screen("dashboard")
	await frames(3)
	ui.close_dialog()
	GameSession.start_practice(SalpakanAI.Difficulty.EASY)
	await frames(12)
	ui.close_dialog()
	GameSession.submit_setup(board.get_setup_placements())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board.is_animating())
	ui.close_dialog()
	await _snap("04_match", 2.0)
	var rig: CameraRig = ui.game.rig
	var cam: Camera3D = rig.camera
	rig.set_process(false)
	var keep := cam.global_transform
	cam.global_position = Vector3(0.0, 5.5, 17.0)
	cam.look_at(Vector3(0.0, 0.5, -6.0))
	await _snap("05_match_hero", 0.6)
	cam.global_position = Vector3(-14.0, 9.0, 13.0)
	cam.look_at(Vector3(0.0, 0.0, -4.0))
	await _snap("06_match_side", 0.6)
	cam.global_transform = keep
	rig.set_process(true)
	GameSession.leave()
	ui.back_to_menu()
	await frames(3)


## Draw calls, objects and primitives of a match frame and the arena's vertices, per arena.
func _measure(ui: UIRoot) -> void:
	var arenas: Array = REFERENCE_ARENAS.duplicate()
	for country: String in _countries:
		arenas.append(str(WorldCultures.COUNTRIES[country]["arena"]))
	ui.apply_ui_theme(UiThemes.DEFAULT, false)
	Loadout.reset()
	ui.show_screen("dashboard")
	await frames(3)
	ui.close_dialog()
	GameSession.start_practice(SalpakanAI.Difficulty.EASY)
	await frames(12)
	ui.close_dialog()
	GameSession.submit_setup(board.get_setup_placements())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board.is_animating())
	ui.close_dialog()
	var arena: Arena3D = ui.game.get_node("Arena3D")
	print("\nPERF arena                draws  objects  primitives  arena verts")
	for slug: String in arenas:
		arena.set_arena(slug)
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		var verts := 0
		for mesh: MeshInstance3D in arena.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh != null and not mesh.mesh is PlaneMesh:
				verts += (mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		print("PERF %-22s %5d  %7d  %10d  %11d" % [slug, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), verts])
	GameSession.leave()
	ui.back_to_menu()
	await frames(3)
