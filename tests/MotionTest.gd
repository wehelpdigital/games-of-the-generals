extends SmokeTestBase
## Motion cosmetics. Move styles (MoveStyles): the catalogue is complete, every style finishes
## inside the classic hop's time and lands exactly on its tile (forward, sideways and diagonal), the
## opponent's style comes from their loadout, enemy pieces stay blank (fog of war), and reduced
## effects use fewer particles. Victory finales (FinaleFX): every finale ends within its time and
## puts the winner's pieces back, a tap skips it, and a game over plays the winner's finale. Deploy
## entrances (EntranceStyles): each side's army arrives once per match in its own style, within its
## time, with the board taking no input meanwhile, and every piece ends in place.
##   godot --headless --path . res://tests/MotionTest.tscn [-- --only=move|finale|entrance]

const SLACK := 0.12  ## Frames and the board's own queue on top of the tween itself.


func _ready() -> void:
	var only := ""  # --only=move|finale|entrance: just that category's checks.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	await boot()
	var game: Game3D = main.get_node("Game3D")
	var board := game.board
	if only in ["", "move"]:
		_check_catalogue()
		await _check_moves(board)
		_check_loadouts(game)
		_check_reduced(board)
	if only in ["", "finale"]:
		_check_finale_catalogue()
		await _check_finales(board)
		await _check_game_over(game)
	if only in ["", "entrance"]:
		_check_entrance_catalogue()
		await _check_entrances(game)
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


func _check_finale_catalogue() -> void:
	var styles := CosmeticCatalog.items("finale")
	check(styles.size() >= 40, "Victory Finales lists %d finales" % styles.size())
	check(Loadout.DEFAULTS.get("finale") == FinaleFX.DEFAULT and styles.has(FinaleFX.DEFAULT), "the Victory Hop is the free default")
	var methods := {}
	for m: Dictionary in (FinaleFX as Script).get_script_method_list():
		methods[m["name"]] = true
	var problems: Array[String] = []
	var seasonal := 0
	for slug: String in styles:
		var item: Dictionary = styles[slug]
		for key: String in ["name", "rarity", "desc", "swatch", "act"]:
			if not item.has(key):
				problems.append("%s has no %s" % [slug, key])
		if not methods.has("_act_" + str(item.get("act", ""))):
			problems.append("%s: no _act_%s" % [slug, item.get("act", "")])
		if not SoundIndex.SFX.has(Audio.item_sound("finale", slug)):
			problems.append("%s: no sound" % slug)
		if item.has("season"):
			seasonal += 1
			if not Seasons.OCCASIONS.has(str(item["season"])):
				problems.append("%s: unknown season %s" % [slug, item["season"]])
		if item.has("collection") and not Collections.exists(str(item["collection"])):
			problems.append("%s: unknown collection %s" % [slug, item["collection"]])
	check(problems.is_empty(), "every finale has its fields, act, sound and tags%s" % ("" if problems.is_empty() else ": " + "; ".join(problems)))
	check(seasonal >= 5, "%d holiday finales" % seasonal)


## Each finale on a small army: done within its time, nothing left moved or added to the pieces.
func _check_finales(board: Board3D) -> void:
	board.set_mode(Board3D.Mode.SPECTATE, Ranks.WHITE, false)
	var army: Array = []
	for x in Ranks.COLS:
		army.append({"id": "w%d" % x, "side": Ranks.WHITE, "x": x, "y": 1 + x % 2, "rank": "PVT"})
	army.append({"id": "b0", "side": Ranks.BLACK, "x": 4, "y": 6, "rank": null})
	board.sync_pieces(army)
	await _idle(board)
	var slow: Array[String] = []
	var moved: Array[String] = []
	for slug: String in CosmeticCatalog.slugs("finale"):
		var began := Time.get_ticks_msec() / 1000.0
		var fx := FinaleFX.play(board, Ranks.WHITE, slug)
		await fx.finished
		var took := Time.get_ticks_msec() / 1000.0 - began
		if took > FinaleFX.DURATION + 0.2:
			slow.append("%s %.2fs" % [slug, took])
		await frames(2)
		for piece: Piece3D in board.pieces.values():
			var rig := piece.rig()
			var home := Board3D.cell_to_local(piece.cell)
			if rig.position.length() > 0.001 or (rig.scale - Vector3.ONE).length() > 0.001 or rig.rotation.length() > 0.001 					or Vector2(piece.position.x - home.x, piece.position.z - home.z).length() > 0.001:
				moved.append(slug)
				break
		if board.get_node("Pieces").get_child_count() != board.pieces.size():
			moved.append("%s (extra nodes among the pieces)" % slug)
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(1.8).timeout
	var left := board.get_children().filter(func(n: Node) -> bool: return n is FinaleFX and not n.is_queued_for_deletion())
	check(left.is_empty(), "every finale cleans up after itself (%d left)" % left.size())
	# Skipped mid-way, with its props up: the pieces are back in place at once.
	var unskipped: Array[String] = []
	for slug: String in ["finale_coronation", "finale_breakdance", "finale_vanish", "finale_kaiju_stomp", "finale_power_aura"]:
		if not FinaleFX.STYLES.has(slug):
			continue
		var running := FinaleFX.play(board, Ranks.WHITE, slug)
		await get_tree().create_timer(0.9).timeout
		running.skip()
		await frames(2)
		for piece: Piece3D in board.pieces.values():
			var rig := piece.rig()
			if rig.position.length() > 0.001 or (rig.scale - Vector3.ONE).length() > 0.001 or rig.rotation.length() > 0.001:
				unskipped.append(slug)
				break
		await get_tree().create_timer(1.7).timeout
	check(unskipped.is_empty(), "a skipped finale puts the pieces back at once%s" % ("" if unskipped.is_empty() else ": " + ", ".join(unskipped)))
	check(slow.is_empty(), "every finale ends within %.1fs%s" % [FinaleFX.DURATION, "" if slow.is_empty() else ": " + ", ".join(slow)])
	check(moved.is_empty(), "the winner's pieces end where they were, upright%s" % ("" if moved.is_empty() else ": " + ", ".join(moved)))
	# A tap skips it.
	var fx := FinaleFX.play(board, Ranks.WHITE, "finale_trophy")
	await get_tree().create_timer(0.6).timeout
	var tapped := Time.get_ticks_msec() / 1000.0
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = get_viewport().get_visible_rect().size * 0.5
	get_viewport().push_input(press)
	if fx.is_running():
		await fx.finished
	check(Time.get_ticks_msec() / 1000.0 - tapped < 0.2 and not fx.is_running(), "a tap skips the finale")
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	get_viewport().push_input(release)
	await get_tree().create_timer(1.8).timeout
	check(board.get_node_or_null("Finale") == null, "a finished finale removes itself")


## A game over plays the winner's finale (the black side's here, from the opponent's loadout).
func _check_game_over(game: Game3D) -> void:
	game.set_showcase({"finale": "finale_confetti"}, {"finale": "finale_fireworks"})
	var winner := Ranks.opponent(game.board.my_side)
	check(game.board.finales[winner] == "finale_fireworks", "the opponent's finale comes from their loadout")
	game.call("_on_game_over", {"winner": winner, "pieces": [], "you_won": false})
	await get_tree().create_timer(0.6).timeout
	check(game.finale_running(), "a game over starts the winner's finale")
	# The game's own finale (another one may still be fading out on the board under the same name).
	await wait_until(func() -> bool: return is_instance_valid(game.get("_finale")) and (game.get("_finale") as FinaleFX).is_running(), 3.0)
	var playing: FinaleFX = game.get("_finale") if is_instance_valid(game.get("_finale")) else null
	check(playing != null and playing.slug == "finale_fireworks" and playing.side == winner,
		"it is the winner's own finale (%s)" % (playing.slug if playing != null else "none playing"))
	var began := Time.get_ticks_msec() / 1000.0
	await game.finale_finished
	check(Time.get_ticks_msec() / 1000.0 - began <= FinaleFX.DURATION + 0.2, "the game-over card waits at most the finale's time")
	game.call("_on_game_over", {"winner": null, "pieces": [], "you_won": false})
	await get_tree().create_timer(0.6).timeout
	check(not game.finale_running(), "a draw has no finale")
	game.set_showcase({})


func _check_entrance_catalogue() -> void:
	var styles := CosmeticCatalog.items("entrance")
	check(styles.size() >= 40, "Deploy Entrances lists %d entrances" % styles.size())
	check(Loadout.DEFAULTS.get("entrance") == EntranceStyles.DEFAULT and styles.has(EntranceStyles.DEFAULT), "Drop In is the free default")
	var problems: Array[String] = []
	var seasonal := 0
	for slug: String in styles:
		var item: Dictionary = styles[slug]
		for key: String in ["name", "rarity", "desc", "swatch", "kind"]:
			if not item.has(key):
				problems.append("%s has no %s" % [slug, key])
		if not str(item.get("kind", "")) in EntranceStyles.KINDS:
			problems.append("%s: unknown kind %s" % [slug, item.get("kind", "")])
		if not SoundIndex.SFX.has(Audio.item_sound("entrance", slug)):
			problems.append("%s: no sound" % slug)
		if item.has("season"):
			seasonal += 1
			if not Seasons.OCCASIONS.has(str(item["season"])):
				problems.append("%s: unknown season %s" % [slug, item["season"]])
		if item.has("collection") and not Collections.exists(str(item["collection"])):
			problems.append("%s: unknown collection %s" % [slug, item["collection"]])
		if item.has("stream") and not TrailFX.STYLES.has(str(item["stream"])):
			problems.append("%s: unknown trail %s" % [slug, item["stream"]])
		if EntranceStyles.duration(slug) > 2.0:
			problems.append("%s takes %.2fs" % [slug, EntranceStyles.duration(slug)])
	check(problems.is_empty(), "every entrance has its fields, kind, sound and tags%s" % ("" if problems.is_empty() else ": " + "; ".join(problems)))
	check(seasonal >= 4, "%d holiday entrances" % seasonal)


## Each entrance with both armies arriving: in time, no input meanwhile, everything in place, its
## props gone soon after, and only once per match (a refresh doesn't replay it). skip() lands an
## army at once.
func _check_entrances(game: Game3D) -> void:
	var board := game.board
	board.set_mode(Board3D.Mode.SETUP, Ranks.WHITE, true)
	board.entrances_enabled = true
	var armies: Array = []
	for x in Ranks.COLS:
		armies.append({"id": "w%d" % x, "side": Ranks.WHITE, "x": x, "y": x % 3, "rank": "PVT"})
		armies.append({"id": "b%d" % x, "side": Ranks.BLACK, "x": x, "y": 7 - x % 3, "rank": null})
	var slow: Array[String] = []
	var off: Array[String] = []
	var open_input: Array[String] = []
	var leftovers: Array[String] = []
	for slug: String in CosmeticCatalog.slugs("entrance"):
		board.sync_pieces([])
		await _idle(board)
		board.reset_entrances()
		board.set_entrance(Ranks.WHITE, slug)
		board.set_entrance(Ranks.BLACK, slug)
		var began := Time.get_ticks_msec() / 1000.0
		board.sync_pieces(armies)
		await frames(3)
		if board.call("_can_interact"):
			open_input.append(slug)
		await _idle(board)
		var took := Time.get_ticks_msec() / 1000.0 - began
		if took > EntranceStyles.duration(slug) + SLACK:
			slow.append("%s %.2fs" % [slug, took])
		await get_tree().create_timer(0.05).timeout
		for piece: Piece3D in board.pieces.values():
			var rig := piece.rig()
			var home := Board3D.cell_to_local(piece.cell)
			if not piece.visible or rig.position.length() > 0.001 or (rig.scale - Vector3.ONE).length() > 0.001 or rig.rotation.length() > 0.001 					or Vector2(piece.position.x - home.x, piece.position.z - home.z).length() > 0.001 or (piece.side == Ranks.BLACK and piece.rank != ""):
				off.append(slug)
				break
		# Carriers drive or fly off the far side; then nothing the entrance added is left.
		await get_tree().create_timer(0.75).timeout
		if _entrance_props(board) > 0:
			leftovers.append(slug)
	check(slow.is_empty(), "every entrance lands in its time (%.1fs, carriers %.2fs)%s" % [EntranceStyles.duration(), EntranceStyles.duration("entrance_jeepney"),
		"" if slow.is_empty() else ": " + ", ".join(slow)])
	check(open_input.is_empty(), "the board takes no input while an army arrives%s" % ("" if open_input.is_empty() else ": " + ", ".join(open_input)))
	check(off.is_empty(), "every piece ends visible, upright and on its tile, enemies blank%s" % ("" if off.is_empty() else ": " + ", ".join(off)))
	check(leftovers.is_empty(), "no entrance leaves props behind%s" % ("" if leftovers.is_empty() else ": " + ", ".join(leftovers)))
	# Skipped halfway (carrier and riders in flight): every piece stands in place at once, props gone.
	var skipped: Array[String] = []
	for slug: String in ["entrance_jeepney", "entrance_parachute", "entrance_rappel", "entrance_cannon", "entrance_hologram"]:
		board.sync_pieces([])
		await _idle(board)
		board.reset_entrances()
		board.set_entrance(Ranks.WHITE, slug)
		board.sync_pieces(armies)
		await get_tree().create_timer(0.6).timeout
		EntranceStyles.skip(board)
		await frames(2)
		for piece: Piece3D in board.pieces.values():
			var rig := piece.rig()
			var home := Board3D.cell_to_local(piece.cell)
			if not piece.visible or not rig.visible or rig.position.length() > 0.001 or (rig.scale - Vector3.ONE).length() > 0.001 \
					or Vector2(piece.position.x - home.x, piece.position.z - home.z).length() > 0.001:
				skipped.append(slug)
				break
		if _entrance_props(board) > 0:
			skipped.append("%s (props left)" % slug)
		await _idle(board)
	check(skipped.is_empty(), "a skipped entrance lands every piece at once%s" % ("" if skipped.is_empty() else ": " + ", ".join(skipped)))
	# The shop and My Board preview: played again before it is over, a carrier makes way for the
	# new one, and everything lands and clears.
	board.entrances_enabled = false
	board.set_mode(Board3D.Mode.SPECTATE, Ranks.WHITE, false)
	board.sync_pieces(armies)
	await _idle(board)
	game.preview_entrance("entrance_jeepney")
	await get_tree().create_timer(0.5).timeout
	game.preview_entrance("entrance_jeepney")
	await get_tree().create_timer(0.1).timeout
	var carriers := board.get_children().filter(func(n: Node) -> bool: return n.has_meta("carrier_side") and not n.is_queued_for_deletion())
	check(carriers.size() == 1, "a replayed preview brings one carrier, not two (%d)" % carriers.size())
	await get_tree().create_timer(EntranceStyles.duration("entrance_jeepney") + 0.8).timeout
	var settled := board.pieces.values().all(func(p: Piece3D) -> bool:
		return p.visible and p.rig().position.length() < 0.001 and Vector2(p.position.x - Board3D.cell_to_local(p.cell).x, p.position.z - Board3D.cell_to_local(p.cell).z).length() < 0.001)
	check(settled and _entrance_props(board) == 0, "the replayed preview lands every piece and clears up")
	# A refresh of the same match doesn't replay it.
	var began := Time.get_ticks_msec() / 1000.0
	board.sync_pieces(armies)
	await _idle(board)
	check(Time.get_ticks_msec() / 1000.0 - began < 0.3, "a refresh doesn't replay the entrance")
	# The opponent's entrance comes from their loadout.
	game.set_showcase({"entrance": "entrance_beam"}, {"entrance": "entrance_march"})
	check(board.entrances[board.my_side] == "entrance_beam" and board.entrances[Ranks.opponent(board.my_side)] == "entrance_march",
		"each side arrives in its own loadout's entrance")
	game.set_showcase({})
	board.entrances_enabled = false
	board.set_mode(Board3D.Mode.SPECTATE, Ranks.WHITE, false)


## Nodes an entrance added (carriers, beams, parachutes, ropes...) still on the board or a piece.
func _entrance_props(board: Board3D) -> int:
	var count := 0
	for node in board.get_tree().get_nodes_in_group(EntranceStyles.PROP):
		if board.is_ancestor_of(node) and not node.is_queued_for_deletion():
			count += 1
	return count
