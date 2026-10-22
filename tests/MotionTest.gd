extends SmokeTestBase
## Motion cosmetics (MoveStyles): the catalogue is complete, every move style finishes inside the
## classic hop's time and lands exactly on its tile (forward, sideways and diagonal), the opponent's
## style comes from their loadout, enemy pieces stay blank (fog of war), and reduced effects use
## fewer particles.
##   godot --headless --path . res://tests/MotionTest.tscn

const SLACK := 0.12  ## Frames and the board's own queue on top of the tween itself.


func _ready() -> void:
	await boot()
	var game: Game3D = main.get_node("Game3D")
	var board := game.board
	_check_catalogue()
	await _check_moves(board)
	_check_loadouts(game)
	_check_reduced(board)
	finish()


func _check_catalogue() -> void:
	var styles := CosmeticCatalog.items("move")
	check(styles.size() >= 20, "Move Styles lists %d styles" % styles.size())
	check(CosmeticCatalog.label("move") == "Move Styles", "category is labelled Move Styles")
	check(Loadout.DEFAULTS.get("move") == MoveStyles.DEFAULT and styles.has(MoveStyles.DEFAULT), "the classic hop is the free default")
	var problems: Array[String] = []
	var seasonal := 0
	for slug: String in styles:
		var item: Dictionary = styles[slug]
		for key: String in ["name", "rarity", "desc", "swatch", "kind"]:
			if not item.has(key):
				problems.append("%s has no %s" % [slug, key])
		var kind := str(item.get("kind", ""))
		if slug != MoveStyles.DEFAULT and not MoveStyles.PACE.has(kind):
			problems.append("%s: kind %s has no pace" % [slug, kind])
		if slug != MoveStyles.DEFAULT and not SoundIndex.SFX.has(Audio.item_sound("move", slug)):
			problems.append("%s: no sound" % slug)
		if item.has("stream") and not TrailFX.STYLES.has(str(item["stream"])):
			problems.append("%s: unknown trail %s" % [slug, item["stream"]])
		if item.has("season"):
			seasonal += 1
			if not Seasons.OCCASIONS.has(str(item["season"])):
				problems.append("%s: unknown season %s" % [slug, item["season"]])
		if item.has("collection") and not Collections.exists(str(item["collection"])):
			problems.append("%s: unknown collection %s" % [slug, item["collection"]])
	check(problems.is_empty(), "every style has its fields, pace, sound and tags%s" % ("" if problems.is_empty() else ": " + "; ".join(problems)))
	check(seasonal >= 4, "%d holiday move styles" % seasonal)
	var dressed := FeaturedBoards.all().filter(func(fb: String) -> bool: return FeaturedBoards.look(fb).get("move", MoveStyles.DEFAULT) != MoveStyles.DEFAULT)
	check(dressed.size() >= 10, "%d Featured Boards wear a move style" % dressed.size())


## Every style, forward, sideways and diagonally (Flank): inside the hop's time, on the tile, the
## piece upright and back to normal size; the enemy piece it passes stays blank.
func _check_moves(board: Board3D) -> void:
	board.set_mode(Board3D.Mode.SPECTATE, Ranks.WHITE, false)
	var slow: Array[String] = []
	var off: Array[String] = []
	var bad_rig: Array[String] = []
	var worst := 0.0
	var steps := [[Vector2i(4, 2), Vector2i(4, 3)], [Vector2i(4, 3), Vector2i(5, 3)], [Vector2i(5, 3), Vector2i(4, 2)]]
	for slug: String in CosmeticCatalog.slugs("move"):
		board.set_move_style(Ranks.WHITE, slug)
		board.set_move_style(Ranks.BLACK, slug)
		board.sync_pieces([{"id": "m", "side": Ranks.WHITE, "x": 4, "y": 2, "rank": "G5"},
			{"id": "e", "side": Ranks.BLACK, "x": 2, "y": 5, "rank": null}])
		await _idle(board)
		for step: Array in steps:
			var from: Vector2i = step[0]
			var to: Vector2i = step[1]
			var distance := Vector2(to - from).length()
			var began := Time.get_ticks_msec() / 1000.0
			board.apply_move_result({"piece_id": "m", "from": {"x": from.x, "y": from.y}, "to": {"x": to.x, "y": to.y}, "clash": null})
			await _idle(board)
			var took := Time.get_ticks_msec() / 1000.0 - began
			var allowed := MoveStyles.budget(distance, false)
			worst = maxf(worst, took - allowed)
			if took > allowed + SLACK:
				slow.append("%s %.2fs > %.2fs" % [slug, took, allowed])
			var piece: Piece3D = board.pieces.get("m")
			var target := Board3D.cell_to_local(to)
			if piece == null or Vector2(piece.position.x - target.x, piece.position.z - target.z).length() > 0.001:
				off.append(slug)
			var rig: Node3D = piece.get("_rig") if piece else null
			if rig == null or rig.position.length() > 0.001 or (rig.scale - Vector3.ONE).length() > 0.001 or rig.rotation.length() > 0.001:
				bad_rig.append(slug)
		# The enemy piece moves in the same style and stays blank.
		board.apply_move_result({"piece_id": "e", "from": {"x": 2, "y": 5}, "to": {"x": 2, "y": 4}, "clash": null})
		await _idle(board)
		var enemy: Piece3D = board.pieces.get("e")
		if enemy == null or enemy.rank != "":
			off.append("%s (enemy rank shown)" % slug)
	check(slow.is_empty(), "every move style fits inside the hop's time (worst %+.2fs)%s" % [worst, "" if slow.is_empty() else ": " + ", ".join(slow)])
	check(off.is_empty(), "every style lands exactly on its tile and enemy pieces stay blank%s" % ("" if off.is_empty() else ": " + ", ".join(off)))
	check(bad_rig.is_empty(), "the piece ends upright at normal size%s" % ("" if bad_rig.is_empty() else ": " + ", ".join(bad_rig)))


## The opponent's move style comes from their loadout, like their other cosmetics.
func _check_loadouts(game: Game3D) -> void:
	check(Loadout.complete({"move": "move_zip"})["move"] == "move_zip" and Loadout.complete({})["move"] == MoveStyles.DEFAULT,
		"loadouts carry the move slot, defaulting to the hop")
	game.set_showcase({"move": "move_comet"}, {"move": "move_ninja"})
	var board := game.board
	check(board.move_styles[board.my_side] == "move_comet" and board.move_styles[Ranks.opponent(board.my_side)] == "move_ninja",
		"each side moves in its own loadout's style")
	game.set_showcase({})
	board.set_move_style(Ranks.WHITE, "not_a_style")
	check(board.move_styles[Ranks.WHITE] == MoveStyles.DEFAULT, "an unknown style falls back to the hop")


func _check_reduced(board: Board3D) -> void:
	var spec: Dictionary = MoveStyles.STYLES["move_teleport"]["start"]
	var was := AmbienceFX.reduced
	var counts: Array[int] = []
	for reduced: bool in [false, true]:
		AmbienceFX.reduced = reduced
		MoveStyles.burst(board, Vector3.ZERO, spec)
		var last: CPUParticles3D = null
		for child in board.get_children():
			if child is CPUParticles3D:
				last = child
		counts.append(last.amount if last else -1)
	AmbienceFX.reduced = was
	check(counts[0] > 0 and counts[1] > 0 and counts[1] <= counts[0] / 2 + 1, "reduced effects halve the bursts (%d -> %d)" % [counts[0], counts[1]])


func _idle(board: Board3D) -> void:
	await frames(2)
	while board.is_animating():
		await get_tree().process_frame
