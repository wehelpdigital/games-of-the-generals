extends SmokeTestBase
## My Board screenshots and checks: the locker per category, equipping from it (the board and the
## saved loadout change), toppers and the flag editor, moving toppers and table decors (dragged on
## the map and on the table, nudged with the arrows), trying an item on without equipping it, and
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
	# Every item to wear: the shop's test mode. Set on Loadout, not ServerConfig: the settings the
	# game asked the live server for at start-up (test mode off there) can land later and replace it.
	Loadout.set("_server_test_mode", true)
	Loadout.reset()
	ui.show_screen("my_board")
	await _shot("board_arena", 1.4)
	check(ui.game.visible and not ui.game.rig.attract, "My Board shows the board with a still camera")

	board.call("_switch", "chip")
	await _shot("board_chip", 1.0)
	board.call("_toggle_maximized")  # The locker's expand button: it fills the screen.
	await _shot("board_locker_big", 1.2)
	check((board.get("_panel") as Control).get_global_rect().size.x > get_viewport().get_visible_rect().size.x * 0.9, "expand makes the locker fill the screen")  # On screen: upright, its frame is scaled up (ProfileUi.fit).
	board.call("_toggle_maximized")
	await frames(5)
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
	board.set("_selected", 0)  # Swaps the cactus for it, in its place.
	board.call("_place_topper", "topper_banner_hall")
	await _shot("board_banner_editor", 1.2)
	var editor := board.get("_editor") as FlagEditor
	check(editor != null and str(editor.design["shape"]).begins_with("banner_"), "a banner opens the editor with banner shapes")
	editor.done.emit()
	var gold_place := [(Loadout.get_toppers()["slots"] as Array)[1]["zone"], (Loadout.get_toppers()["slots"] as Array)[1]["t"]]
	board.set("_selected", 1)
	board.call("_place_topper", "topper_flag_world")
	editor = board.get("_editor") as FlagEditor
	check(editor != null and editor.design.get("country") == "ph", "World Flags starts on the Philippines")
	editor.call("_pick_country", "jp")
	await frames(2)
	var swapped: Dictionary = (Loadout.get_toppers()["slots"] as Array)[1]
	check(str(swapped["flag"].get("country", "")) == "jp" and [swapped["zone"], swapped["t"]] == gold_place,
		"picking a country flies it, in the swapped topper's place")
	(editor.get("_country_search") as LineEdit).text = "bra"
	editor.call("_filter_countries", "bra")
	await _shot("board_country_picker", 1.2)
	var shown := (editor.get("_country_buttons") as Dictionary).values().filter(func(b: Button) -> bool: return b.visible)
	check(shown.size() >= 1 and shown.size() < 10, "searching narrows the countries (%d shown)" % shown.size())
	editor.done.emit()
	board.call("_place_topper", "topper_flag_philippines")
	check(board.get("_editor") == null, "the Philippine Flag needs no editor")
	await _shot("board_new_toppers", 1.2)

	# Nine toppers from an older loadout (fixed spots): the map, the back ones shrinking at eye level.
	var nine: Array = []
	var picks := ["topper_cactus", "topper_flag_philippines", "topper_banner_hall", "topper_trophy", "topper_country_jp",
		"topper_feather_flag", "topper_lucky_cat", "topper_country_br", "topper_teddy"]
	for i in 9:
		nine.append({"kind": ToppersLibrary.kind_of(picks[i]), "slug": picks[i], "spot": ToppersLibrary.SPOT_ORDER[i]})
	Loadout.set_toppers({"slots": nine})
	board.set("_selected", 8)
	board.call("_refresh_items")
	board.call("_frame_shot", "toppers")
	await _shot("board_nine_toppers", 1.6)
	var slots: Array = Loadout.get_toppers()["slots"]
	check(slots.size() == 9 and slots.all(func(s: Dictionary) -> bool: return s.has("zone") and s.has("t") and not s.has("spot")), "nine toppers fit, saved as rim places")
	check(_texts(board.get("_items") as Control).contains("Teddy Bear"), "the selected topper is named under the map")
	var own: Toppers3D = ui.game.board.toppers_of(ui.game.board.my_side)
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

	# Moving one: nudged along the rims (hopping its neighbours), dragged on the map, dragged on the table.
	board.set("_selected", 0)
	var before: Dictionary = (Loadout.get_toppers()["slots"] as Array)[0].duplicate()
	board.call("_nudge", 1, 0)
	await frames(2)
	var after: Dictionary = (Loadout.get_toppers()["slots"] as Array)[0].duplicate()
	check([after["zone"], after["t"]] != [before["zone"], before["t"]] and _toppers_apart(), "the arrows move the selected topper along the rims, still apart")
	get_viewport().gui_release_focus()
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_LEFT
		key.physical_keycode = KEY_LEFT
		key.pressed = pressed
		Input.parse_input_event(key)
		await frames(2)
	var keyed: Dictionary = (Loadout.get_toppers()["slots"] as Array)[0]
	check([keyed["zone"], keyed["t"]] != [after["zone"], after["t"]], "the arrow keys (and a gamepad's d-pad) nudge it too")
	Loadout.set_toppers({"slots": nine.slice(0, 4)})
	board.set("_selected", -1)
	board.call("_refresh_items")
	await frames(3)
	var map := board.get("_map") as ToppersMap
	(board.get("_items_scroll") as ScrollContainer).scroll_vertical = 0
	await frames(2)
	var first: Dictionary = (Loadout.get_toppers()["slots"] as Array)[0]
	var from := map.get_global_transform_with_canvas() * map.to_map(ToppersLibrary.slot_point(first))
	var to := map.get_global_transform_with_canvas() * map.to_map(ToppersLibrary.rim_point("B", 0.2))
	check((board.get("_items_scroll") as Control).get_global_rect().has_point(from) and (board.get("_items_scroll") as Control).get_global_rect().has_point(to),
		"the placing map shows in the locker")
	await _drag(from, to)
	first = (Loadout.get_toppers()["slots"] as Array)[0]
	check(first["zone"] == "B" and absf(float(first["t"]) - 0.2) < 0.08, "dragging a marker on the map moves the topper there (%s %.2f)" % [first["zone"], first["t"]])
	check(own.slot_position(0).distance_to(ToppersLibrary.slot_point(first) + Vector3(0, Board3D.FRAME_TOP, 0)) < 0.01, "the table follows the map")
	await _shot("board_topper_dragged_map", 0.6)
	var cam := ui.game.rig.camera
	var picked := -1
	var screen := Vector2.ZERO
	for i in own.slot_count():
		screen = cam.unproject_position(own.to_global(own.slot_position(i)))
		if not board.call("_over_ui", screen) and get_viewport().get_visible_rect().grow(-20).has_point(screen):
			picked = i
			break
	if picked >= 0:
		var was: Dictionary = (Loadout.get_toppers()["slots"] as Array)[picked].duplicate()
		var target := ToppersLibrary.rim_point(was["zone"], clampf(float(was["t"]) + (0.3 if float(was["t"]) < 0.5 else -0.3), 0.0, 1.0))
		var aim := cam.unproject_position(own.to_global(target + Vector3(0, Board3D.FRAME_TOP, 0)))
		await _drag(screen, aim)
		var now: Dictionary = (Loadout.get_toppers()["slots"] as Array)[picked]
		check(ToppersLibrary.slot_point(now).distance_to(target) < 0.4 and _toppers_apart(), "dragging a topper on the table slides it along its rim (%s → %s, aimed %s)" % [[was["zone"], snappedf(was["t"], 0.01)], [now["zone"], snappedf(now["t"], 0.01)], target])
		check(board.get("_selected") == picked, "the dragged topper is selected")
		await _shot("board_topper_dragged_table", 0.6)
	else:
		check(false, "a topper is in view to drag on the table")
	board.call("_remove_selected")
	check((Loadout.get_toppers()["slots"] as Array).size() == 3, "Remove takes the selected topper off")
	board.set("_selected", -1)
	Loadout.set_toppers({"slots": []})

	# Table decors: six at most, clear of each other and the arena's props; dragged and nudged.
	board.call("_switch", "decor")
	await _shot("board_decor_empty", 1.2)
	var decor_picks: Array = ["decor_desk_lamp", "decor_sari_sari", "decor_book_stack", "decor_potted_fern", "decor_globe", "decor_field_radio"]
	decor_picks.append(DecorLibrary.STYLES.keys()[-1])
	for slug: String in decor_picks:
		board.set("_selected", -1)
		board.call("_pick", "decor", slug)
	await frames(3)
	var placed: Array = Loadout.get_decors()["items"]
	check(placed.size() == 6, "six decors placed, the seventh turned away (%d)" % placed.size())
	var decors := ui.game.board.decors_of(ui.game.board.my_side)
	check(decors != null and decors.item_count() == 6 and _decors_apart(decors), "the table shows them clear of each other and the arena's props")
	board.set("_selected", -1)
	board.call("_refresh_items")
	await _shot("board_decors", 1.4)
	map = board.get("_map") as ToppersMap
	check(map != null and map.mode == "decor", "the decor map shows")
	(board.get("_items_scroll") as ScrollContainer).scroll_vertical = 0
	await frames(2)
	var lamp: Dictionary = (Loadout.get_decors()["items"] as Array)[0]
	from = map.get_global_transform_with_canvas() * map.to_map(DecorLibrary.item_point(lamp))
	to = map.get_global_transform_with_canvas() * map.to_map(DecorLibrary.point("R", 0.8, 0.9))
	await _drag(from, to)
	lamp = (Loadout.get_decors()["items"] as Array)[0]
	check(lamp["zone"] == "R" and _decors_apart(decors), "dragging a decor on the map takes it across to the other side, still clear")
	map = board.get("_map") as ToppersMap
	from = map.get_global_transform_with_canvas() * map.to_map(DecorLibrary.item_point(lamp))
	to = map.get_global_transform_with_canvas() * map.to_map(Vector3(0.0, 0, 2.0))
	await _drag(from, to)
	lamp = (Loadout.get_decors()["items"] as Array)[0]
	check(lamp["zone"] in ["L", "R"] and absf(DecorLibrary.item_point(lamp).x) > 6.0, "a decor dragged onto the board stays beside it")
	board.set("_selected", 1)
	var sari: Dictionary = (Loadout.get_decors()["items"] as Array)[1].duplicate()
	board.call("_nudge", 0, 1)
	await frames(2)
	check((Loadout.get_decors()["items"] as Array)[1]["v"] != sari["v"] and _decors_apart(decors), "the arrows step the selected decor, still clear")
	decors = ui.game.board.decors_of(ui.game.board.my_side)
	picked = -1
	for i in decors.item_count():
		screen = cam.unproject_position(decors.to_global(decors.item_position(i) + Vector3(0, 0.15, 0)))
		if not board.call("_over_ui", screen) and get_viewport().get_visible_rect().grow(-30).has_point(screen):
			picked = i
			break
	if picked >= 0:
		var item: Dictionary = (Loadout.get_decors()["items"] as Array)[picked].duplicate()
		var p := DecorLibrary.item_point(item)
		var inward := 1.0 if p.x < 0.0 else -1.0  # Toward the board, then back along the zone.
		var goal := Vector3(p.x + inward * 0.4 * float(item["u"] > 0.3), 0, p.z + (0.9 if item["v"] < 0.5 else -0.9))
		var start := cam.unproject_position(decors.to_global(Vector3(p.x, Board3D.GROUND_Y, p.z)))
		await _drag(start, cam.unproject_position(decors.to_global(Vector3(goal.x, Board3D.GROUND_Y, goal.z))))
		var moved: Dictionary = (Loadout.get_decors()["items"] as Array)[picked]
		check(DecorLibrary.item_point(moved).distance_to(p) > 0.3 and _decors_apart(decors), "dragging a decor on the table moves it, still clear")
		await _shot("board_decor_dragged_table", 0.6)
	else:
		check(false, "a decor is in view to drag on the table")
	board.call("_remove_selected")
	check((Loadout.get_decors()["items"] as Array).size() == 5, "Remove takes the selected decor off")
	ui.game.refresh_cosmetics()
	await frames(2)
	check(ui.game.board.decors_of(ui.game.board.my_side).item_count() == 5, "the saved decors come back when the board is rebuilt")
	Loadout.set_decors({"items": []})
	board.call("_switch", "topper")

	# Country flags (all owned in test mode): their own list with a search and one region open.
	var items := board.get("_items") as Control
	var listed := _texts(items)
	check(listed.contains(Lang.t("Country flags  ·  %d") % 254) and listed.contains("%s  ·  53" % Lang.t("Asia")),
		"My Board lists the country flags by region")  # (In the --lang the screens are in.)
	var tiles := items.find_children("*", "ThumbView", true, false).size()
	check(tiles < ToppersLibrary.STYLES.size() + 80, "only one region of flags is built (%d tiles)" % tiles)
	await frames(2)  # A late refit can rebuild the list: find the heading after it.
	for label in items.find_children("*", "Label", true, false):  # Scroll to the country flags for the shot.
		if (label as Label).text.begins_with("Country flags"):
			(board.get("_items_scroll") as ScrollContainer).scroll_vertical = int((label as Control).position.y + (label.get_parent() as Control).position.y)
			break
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
	var labels := (board.get("_try_bar") as Control).find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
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
	Loadout.set("_server_test_mode", null)
	ApiManager.token = ""
	finish()


func _shot(file: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	if "--audit" in OS.get_cmdline_user_args():
		LayoutAudit.report(get_tree().root, file)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("saved ", file)


## A press, a few moves and a release, as a mouse.
func _drag(from: Vector2, to: Vector2) -> void:
	await pointer(from, true)
	for i in range(1, 7):
		await pointer_motion(from.lerp(to, i / 6.0), (to - from) / 6.0)
	await pointer(to, false)
	await frames(2)


func _toppers_apart() -> bool:
	var slots: Array = Loadout.get_toppers()["slots"]
	for i in slots.size():
		for j in range(i + 1, slots.size()):
			if ToppersLibrary.slot_point(slots[i]).distance_to(ToppersLibrary.slot_point(slots[j])) < ToppersLibrary.MIN_GAP - 0.01:
				return false
	return true


func _decors_apart(decors: Decors3D) -> bool:
	var items: Array = Loadout.get_decors()["items"]
	for i in items.size():
		var others := items.duplicate()
		others.remove_at(i)
		if not DecorLibrary.fits(str(items[i]["slug"]), DecorLibrary.item_point(items[i]), others, decors.keep_out()):
			return false
	return true


func _texts(node: Node) -> String:
	var out := ""
	for child in node.find_children("*", "", true, false):
		if child is Label:
			out += (child as Label).text + "\n"
		elif child is Button:
			out += (child as Button).text + "\n"
	return out
