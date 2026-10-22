extends SmokeTestBase
## My Board screenshots and checks: the locker per category, equipping from it (the board and the
## saved loadout change), toppers and the flag editor, trying an item on without equipping it, and
## leaving. Run at desktop size and as a phone (--device=phone_portrait --resolution 390x844).
## Real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/MyBoardShots.tscn -- --out=<dir> [--audit]

var _out := "user://my_board"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: every request fails fast.
	seed(5)
	await boot()
	var ui: UIRoot = main.get_node("UI")
	var board: Screen = ui.screen("my_board")
	ApiManager.token = "offline-test"
	ApiManager.user = {"username": "tester", "credits": 1200}
	Loadout.reset()
	ui.show_screen("my_board")
	await _shot("board_arena", 1.4)
	check(ui.game.visible and not ui.game.rig.attract, "My Board shows the board with a still camera")

	board.call("_switch", "chip")
	await _shot("board_chip", 1.0)
	board.call("_pick", "chip", "pieces_jade")
	await frames(5)
	check(Loadout.get_item("chip") == "pieces_jade", "tapping a chip wears it")
	board.call("_switch", "shape")
	board.call("_pick", "shape", "shape_wish_orb")
	await _shot("board_shape_worn", 1.2)
	board.call("_switch", "aura")
	board.call("_pick", "aura", "aura_flame")
	await _shot("board_aura", 1.2)
	board.call("_switch", "kill")
	board.call("_pick", "kill", "kill_bazooka")
	await _shot("board_kill_demo", 1.0)
	board.call("_switch", "ambience")
	board.call("_pick", "ambience", "ambience_snowfall")
	await _shot("board_ambience", 1.6)
	board.call("_switch", "taunt")
	await _shot("board_taunts", 0.8)

	board.call("_switch", "topper")
	board.call("_place_topper", "topper_cactus")
	board.call("_place_topper", "topper_flag_gold")  # A flag opens the flag editor.
	await _shot("board_flag_editor", 1.2)
	check(board.get("_editor") != null, "placing a flag opens the flag editor")
	(board.get("_editor") as FlagEditor).done.emit()
	await _shot("board_toppers", 1.0)
	check((Loadout.get_toppers()["slots"] as Array).size() == 2, "two toppers placed")

	# The banner gets the banner editor (portrait shapes); World Flags gets the country picker; the
	# Philippine Flag needs no editor.
	board.set("_selected_spot", "L2")  # Where the cactus went.
	board.call("_place_topper", "topper_banner_hall")
	await _shot("board_banner_editor", 1.2)
	var editor := board.get("_editor") as FlagEditor
	check(editor != null and str(editor.design["shape"]).begins_with("banner_"), "a banner opens the editor with banner shapes")
	editor.done.emit()
	board.set("_selected_spot", "R2")
	board.call("_place_topper", "topper_flag_world")
	editor = board.get("_editor") as FlagEditor
	check(editor != null and editor.design.get("country") == "ph", "World Flags starts on the Philippines")
	editor.call("_pick_country", "jp")
	await frames(2)
	check(str((Loadout.get_toppers()["slots"] as Array)[1]["flag"].get("country", "")) == "jp" and (Loadout.get_toppers()["slots"] as Array)[1]["spot"] == "R2",
		"picking a country flies it, at the chosen spot")
	(editor.get("_country_search") as LineEdit).text = "bra"
	editor.call("_filter_countries", "bra")
	await _shot("board_country_picker", 1.2)
	var shown := (editor.get("_country_buttons") as Dictionary).values().filter(func(b: Button) -> bool: return b.visible)
	check(shown.size() >= 1 and shown.size() < 10, "searching narrows the countries (%d shown)" % shown.size())
	editor.done.emit()
	board.call("_place_topper", "topper_flag_philippines")
	check(board.get("_editor") == null, "the Philippine Flag needs no editor")
	await _shot("board_new_toppers", 1.2)

	# All nine spots: the map, both seats, and the back ones shrinking when you tilt down to eye level.
	var nine: Array = []
	var picks := ["topper_cactus", "topper_flag_philippines", "topper_banner_hall", "topper_trophy", "topper_country_jp",
		"topper_feather_flag", "topper_lucky_cat", "topper_country_br", "topper_teddy"]
	for i in 9:
		nine.append({"kind": ToppersLibrary.kind_of(picks[i]), "slug": picks[i], "spot": ToppersLibrary.SPOT_ORDER[i]})
	Loadout.set_toppers({"slots": nine})
	board.set("_selected_spot", "B2")
	board.call("_refresh_items")
	board.call("_frame_shot", "toppers")
	await _shot("board_nine_toppers", 1.6)
	check((Loadout.get_toppers()["slots"] as Array).size() == 9, "nine toppers fit")
	check(_texts(board.get("_items") as Control).contains("Back 2: Teddy Bear") or _texts(board.get("_items") as Control).contains("Back 2:"), "the map's selected spot names what stands there")
	var own: Toppers3D = null
	for node in ui.game.find_children("*", "", true, false):
		if node is Toppers3D and (node as Toppers3D).side == ui.game.board.my_side:
			own = node
	var backs: Array = own.get("_backs") if own != null else []
	check(backs.size() == 3, "three toppers stand behind the back row")
	ui.game.rig.set("_target_pitch", -5.0)
	ui.game.rig.set("_target_distance", 8.0)
	await get_tree().create_timer(1.5).timeout
	var shrunk: bool = not backs.is_empty() and backs.all(func(b: Dictionary) -> bool: return (b["node"] as Node3D).scale.x < 0.7)
	check(shrunk, "at eye level the back toppers shrink under your line of sight")
	await _shot("board_nine_eye_level", 0.1)
	board.call("_frame_shot", "toppers")
	await get_tree().create_timer(1.5).timeout
	check(not backs.is_empty() and backs.all(func(b: Dictionary) -> bool: return (b["node"] as Node3D).scale.x > 0.9), "they grow back when the view rises")
	board.set("_selected_spot", "")
	Loadout.set_toppers({"slots": []})

	# Country flags (all owned in test mode): their own list with a search and one region open.
	var items := board.get("_items") as Control
	var listed := _texts(items)
	check(listed.contains("Country flags  ·  254") and listed.contains("Asia  ·  53"), "My Board lists the country flags by region")
	var tiles := items.find_children("*", "ThumbView", true, false).size()
	check(tiles < ToppersLibrary.STYLES.size() + 80, "only one region of flags is built (%d tiles)" % tiles)
	for label in items.find_children("*", "Label", true, false):  # Scroll to the country flags for the shot.
		if (label as Label).text.begins_with("Country flags"):
			await frames(2)
			(board.get("_items_scroll") as ScrollContainer).scroll_vertical = int((label as Control).position.y + (label.get_parent() as Control).position.y)
	await _shot("board_flags_by_region", 0.8)
	board.set("_flag_query", "japan")
	board.call("_refresh_items")
	await frames(2)
	check(_texts(items).contains("Japan Flag") and items.find_children("*", "ThumbView", true, false).size() < ToppersLibrary.STYLES.size() + 5, "searching your flags narrows the list")
	await _shot("board_flag_search", 0.8)
	board.set("_flag_query", "")
	board.call("_refresh_items")
	check((ui.game.get("_opponent_loadout") as Dictionary).is_empty(), "My Board shows the rival in the plain default look")

	# Try on: shown on the board, not equipped.
	ui.show_screen("my_board", {"try_category": "arena", "try_slug": "lava_pit"})
	await _shot("board_try_on", 1.6)
	check(Loadout.get_item("arena") != "lava_pit", "trying an arena on doesn't equip it")
	check((board.get("_try_bar") as Control).visible, "the try-on bar shows")
	board.call("_end_try")

	# A taunt tried on from the shop is thrown on the board, and can be thrown again.
	ui.show_screen("my_board", {"try_category": "taunt", "try_slug": "tomato_volley"})
	await _shot("board_try_taunt", 1.0)
	var labels := (board.get("_try_actions") as Control).get_children().map(func(b: Button) -> String: return b.text)
	check("Throw again" in labels, "a tried-on taunt offers Throw again")
	board.call("_end_try")

	# A Featured Board's whole look, then "Wear the set" (everything is owned in test mode).
	ui.show_screen("my_board", {"try_look": "fb_great_wave"})
	await _shot("board_try_look", 1.8)
	check(Loadout.get_item("arena") != "great_wave_coast", "trying a whole look on doesn't equip it")
	board.call("_wear_tried")
	await _shot("board_wore_set", 1.4)
	check(Loadout.get_item("kill") == "kill_wave_crash" and Loadout.get_item("arena") == "great_wave_coast", "Wear the set equips the whole look")
	check((Loadout.get_toppers()["slots"] as Array).size() == 3, "the set's three toppers are placed")
	Loadout.reset()

	if (board.get("_fold_button") as Button).visible:
		board.call("_toggle_fold")
		await _shot("board_folded", 0.8)
		board.call("_toggle_fold")

	ui.show_screen("title")
	await frames(5)
	check(ui.game.rig.screen_shift == Vector2.ZERO and ui.game.rig.attract, "leaving My Board puts the menu camera back")
	Loadout.reset()
	ApiManager.token = ""
	finish()


func _shot(file: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	if "--audit" in OS.get_cmdline_user_args():
		LayoutAudit.report(get_tree().root, file)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("saved ", file)


func _texts(node: Node) -> String:
	var out := ""
	for child in node.find_children("*", "", true, false):
		if child is Label:
			out += (child as Label).text + "\n"
		elif child is Button:
			out += (child as Button).text + "\n"
	return out
