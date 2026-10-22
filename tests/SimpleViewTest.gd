extends SmokeTestBase
## Simple view in a practice match: the HUD toggle explains it first, then the board is seen flat
## from straight above with plain face-up cards (no toppers, decors or arena props); setup swaps and
## moves still work by tapping and dragging; turning it off brings the full look back, and the menus
## never show it. With a renderer and --out=<dir> it also saves shots (add --audit for layout).
##   godot --headless --path . res://tests/SimpleViewTest.tscn
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/SimpleViewTest.tscn -- --out=<dir>
## Phones: --resolution 390x844 -- --device=phone_portrait (or 844x390 and phone_landscape).

var _out := ""
var _prefix := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(_out)
	var view := get_viewport().get_visible_rect().size
	_prefix = "%dx%d_" % [view.x, view.y]
	await boot()
	var ui: UIRoot = main.get_node("UI")
	var game: Game3D = main.get_node("Game3D")
	ui.set_setting("simple_view", false)
	ui.set_setting("simple_view_told", false)
	game.simple_view = false
	Loadout.items["shape"] = "shape_wish_orb"  # A shape that is nothing like a flat card.

	GameSession.start_practice()
	check(await wait_until(func() -> bool: return board._can_interact(), 6.0), "the army lands and the board takes input")
	var hud: Screen = ui.screen("hud")
	hud.call("_toggle_simple")
	await frames(3)
	var turn_on := _button(ui, "Turn it on")
	check(turn_on != null and not game.simple_view, "the toggle explains Simple view before turning it on")
	await _shot("simple_explain")
	if turn_on:
		turn_on.pressed.emit()
	await frames(3)
	check(game.simple_view and bool(ui.setting("simple_view", false)), "Turn it on switches it on and remembers it")
	check(game.rig.simple and game.rig.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "the camera looks straight down, flat")
	check(board.pieces.values().all(func(p: Piece3D) -> bool: return p.shape == ChipShapes.SIMPLE_CARD), "every piece is a flat card")
	check(game.arena.keep_out().is_empty() and game.arena.current == "classic", "no arena props")
	var mine := board.toppers_of(board.my_side)
	check(mine == null or mine.get_child_count() == 0 or not _any_visible(mine), "no toppers")
	await _shot("simple_setup", 1.0)

	# Setup still works by tapping in Simple view.
	var placements := board.get_setup_placements()
	var a := Vector2i(placements[0]["x"], placements[0]["y"])
	var b := Vector2i(placements[1]["x"], placements[1]["y"])
	var rank_a: String = placements[0]["rank"]
	await tap_move(a, b)
	await wait_until(func() -> bool: return board.piece_at(b) != null and board.piece_at(b).rank == rank_a)
	check(board.piece_at(b).rank == rank_a, "a setup tap swaps two pieces in Simple view")

	GameSession.submit_setup(board.get_setup_placements())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board._busy)
	for turn in 4:
		if not await wait_until(func() -> bool: return GameSession.is_my_turn() and board._can_interact(), 10.0):
			break
		var move := find_legal_move(turn >= 2)
		var before := GameSession.version
		if turn % 2 == 0:
			await tap_move(move["from"], move["to"])
		else:
			await drag_move(move["from"], move["to"])
		check(await wait_until(func() -> bool: return GameSession.version > before), "turn %d: a %s move works in Simple view" % [turn, "tap" if turn % 2 == 0 else "drag"])
	await wait_until(func() -> bool: return GameSession.is_my_turn() and not board._busy, 6.0)
	check(board.pieces.values().all(func(p: Piece3D) -> bool: return p.shape == ChipShapes.SIMPLE_CARD), "pieces stay flat cards through the match")
	await _shot("simple_play", 0.8)

	# A second toggle turns it straight off (no explainer) and brings the full look back.
	hud.call("_toggle_simple")
	await frames(3)
	check(not game.simple_view and not game.rig.simple, "the toggle turns Simple view off")
	check(game.rig.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "the usual camera is back")
	check(board.pieces.values().filter(func(p: Piece3D) -> bool: return p.side == board.my_side).all(
		func(p: Piece3D) -> bool: return p.shape == "shape_wish_orb"), "your own pieces wear your shape again")
	await _shot("simple_off", 0.8)

	# Next time it's on, no explainer if the player ticked "Don't show this again".
	ui.set_setting("simple_view_told", true)
	hud.call("_toggle_simple")
	await frames(3)
	check(game.simple_view and _button(ui, "Turn it on") == null, "once told, it switches on straight away")

	GameSession.resign()
	await wait_until(func() -> bool: return GameSession.status() == "finished", 3.0)
	await wait_until(func() -> bool: return not board._busy, 5.0)
	game.show_attract()
	await frames(3)
	check(not game.rig.simple and game.rig.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "menus show the full look")
	check(game.simple_view, "the choice is kept for the next match")
	ui.set_setting("simple_view", false)
	finish()


func _button(ui: UIRoot, text: String) -> Button:
	for node: Node in ui.find_children("*", "Button", true, false):
		if (node as Button).text == text and (node as Button).is_visible_in_tree():
			return node
	return null


func _any_visible(node: Node) -> bool:
	for child: Node in node.find_children("*", "VisualInstance3D", true, false):
		if (child as VisualInstance3D).is_visible_in_tree():
			return true
	return false


func _shot(file: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	if "--audit" in OS.get_cmdline_user_args():
		LayoutAudit.report(get_tree().root, _prefix + file)
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [_out, _prefix, file])
	print("saved ", _prefix, file)
