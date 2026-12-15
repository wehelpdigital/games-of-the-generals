extends SmokeTestBase
## Screenshots of the powerup hand (raised card, targeting, the effects tray, banners, the
## opponent's card flipping up), intel markers, shields, mines and Smoke Screen fog, the third to
## sixth waves' terrain, traps, badges and targeting, and the powerup library (search, filters, sort)
## and the game-options picker, for visual review. Also checks that tapping a card raises it and that
## picking a target on the board really plays a targeted card. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/PowerupShots.tscn -- --out=<dir>
## Add --device=phone_portrait (with --resolution 390x844) and so on for the other layouts, and
## --quick to stop after the hand, targeting, effects and banner shots.

const W := Ranks.WHITE
const B := Ranks.BLACK

var _out := "user://powerup_shots"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	await boot()
	var ui: UIRoot = main.get_node("UI")
	ui.show_screen("powerups")
	await _shot("01_library", 1.2)
	ui.screen("powerups")._inspect("counterspell")
	await _shot("01b_library_inspect", 0.8)
	ui.close_dialog()
	var binder: Node = ui.screen("powerups")
	binder._search.text = "mine"
	binder._refresh()
	await frames(2)
	binder._page["scroll"].scroll_vertical = int(binder._search.position.y) - 8  # Filters and grid in view.
	await _shot("01c_library_search", 0.6)
	binder._search.text = ""
	binder._filter_rarity("epic")
	await _shot("01d_library_epic", 0.6)
	check(binder._cards.values().all(func(c: PowerupCard) -> bool: return c.badge == ""), "binder cards carry no ribbons")
	check(not binder.FILTER_RARITIES.any(func(f: Array) -> bool: return f[0] == "new"), "no New filter in the binder")
	binder._filter_rarity("any")
	binder._cycle_sort()
	await _shot("01g_library_a_to_z", 0.6)
	binder._cycle_sort()
	binder._cycle_sort()
	await _hand_row_shots(ui)

	# Signed in, offline (a guest gets On / Off without the picker), whoever this machine last was.
	var base_url := ApiManager.base_url
	ApiManager.base_url = "http://127.0.0.1:9"
	ApiManager.token = "offline-test"
	ApiManager.user = {"id": 9, "username": "tester", "credits": 1200}
	GameOptions.ask(ui, {"title": "Play vs AI", "confirm": "Start"}, func(_mode: String) -> void: pass)
	await _shot("01e_picker", 0.8)
	var options := _options(ui)
	if options:
		var search: LineEdit = options.find_children("*", "LineEdit", true, false)[0]
		search.text = "flag"

		options._query = "flag"
		options._filter_tiles()
		await _shot("01f_picker_filtered", 0.6)
		search.text = ""
		options._query = ""
		options._filter_tiles()
		check(not "new" in options.RARITY_CYCLE and options._tiles.values().all(func(c: PowerupCard) -> bool: return c.badge == ""),
			"the picker has no New filter or ribbons")
	ui.close_dialog()
	ApiManager.token = ""
	ApiManager.user = {}
	ApiManager.base_url = base_url

	GameSession.start_practice(SalpakanAI.Difficulty.EASY)
	await close_dialogs()  # A guest's game opens with its powerups revealed.
	await frames(5)
	GameSession.submit_setup(board.get_setup_placements())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board.is_animating())
	var arbiter: LocalArbiter = GameSession._arbiter
	arbiter.turn_deadline = arbiter.now() + 600.0  # A slow run must not time white out of the match.
	arbiter.loadouts[W] = ["spy_card", "freeze", "fortify", "smoke_screen", "counterspell"]
	_reload()
	await _shot("02_hand", 1.8)  # After the opening deal turns every card up.

	var bar := _bar(ui)
	var card: PowerupCard = bar._cards["fortify"]
	var tap := card.get_global_rect().position + Vector2(card.size.x * 0.5, 16.0)  # Its uncovered top edge.
	await pointer(tap, true)
	await pointer(tap, false)
	check(bar._raised == card, "tapping a card raises it")
	await _shot("03_inspect", 0.6)

	bar._lower()
	bar._activate("freeze")
	await _shot("04_targeting_freeze", 0.6)
	var fx := ui.game.rules_fx()
	check(fx.is_targeting() and not fx._valid.is_empty(), "Freeze asks for a target")
	if not fx._valid.is_empty():
		fx._pick(fx._valid[0])
	await wait_until(func() -> bool: return arbiter.used[W].has("freeze"), 3.0)
	check(arbiter.used[W].has("freeze"), "picking a target on the board plays the card")
	await get_tree().create_timer(1.2).timeout
	check(bar._cards["freeze"].face_down, "a played card lies face down")

	arbiter._usage = {"side": "", "turn": 0, "count": 0}  # Room for two more this turn.
	await GameSession.use_powerup("spy_card")
	var my_piece := _own_piece(arbiter)
	await GameSession.use_powerup("fortify", {"piece_id": my_piece})
	await _shot("05_intel_and_shield", 1.2)

	# Black's side: a frozen piece of ours, a squeeze on our clock, smoke over their army.
	arbiter._add_effect("freeze", W, B, {"piece_id": _own_piece(arbiter, 1), "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("time_squeeze", W, B, {"from_turn": 0, "to_turn": 99, "seconds": -15})
	arbiter._mines[W].append({"x": 4, "y": 3, "until_turn": 99})
	arbiter._revealed[W].append({"piece_id": _enemy_piece(arbiter, 2), "group": "officer", "source": "scout_report", "move_number": 0})
	arbiter._revealed[W].append({"piece_id": _enemy_piece(arbiter, 3), "is_flag": false, "source": "recon_drone", "move_number": 0})
	arbiter._start_fog(B)
	arbiter.turn_deadline = arbiter.now() + 7.5
	arbiter.turn_allotment = 30
	_reload()
	await frames(5)
	bar._toggle_tray()
	await _shot("06_fog_mines_effects", 1.6)
	bar._toggle_tray()
	arbiter.turn_deadline = arbiter.now() + 600.0  # Keep white's turn for the shots below.

	GameSession.powerup_used.emit({"side": B, "id": "chaos_order", "name": "Chaos Order", "public": {}, "mine": false})
	await _shot("07_opponent_card", 1.0)
	await get_tree().create_timer(2.2).timeout
	GameSession.powerup_used.emit({"side": B, "id": "blitz", "name": "Blitz", "public": {"countered": true}, "countered": true, "mine": false})
	await _shot("08_opponent_countered", 1.1)
	await get_tree().create_timer(2.2).timeout
	if "--quick" in OS.get_cmdline_user_args():
		# Layout passes (other screen sizes) stop here: the binder, the picker, the hand, targeting,
		# the effects tray and the banners are all in.
		finish()
		return

	# The third wave on the board: wire, a flood, a bunker, hidden traps and guards, a War Game verdict.
	arbiter._fog = {}
	arbiter._usage = {"side": "", "turn": 0, "count": 0}
	arbiter.loadouts[W] = ["flank", "tornado", "leapfrog", "satellite_scan", "bunker"]
	arbiter.used[W] = []
	for x in [2, 3, 4]:
		arbiter._add_effect("barbed_wire", B, W, {"x": x, "y": 4, "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("flood", W, B, {"x": 7, "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("bunker", B, W, {"piece_id": _own_piece(arbiter, 2), "from_turn": 0, "to_turn": 99})
	for i in 3:
		arbiter._add_effect(["booby_trap", "overwatch", "camouflage"][i], W, W, {"piece_id": _own_piece(arbiter, 3 + i), "from_turn": 0, "to_turn": 99})
	arbiter._mines[W].append({"x": 1, "y": 3, "until_turn": 99, "kind": "tripwire"})
	arbiter._intel[W].append({"type": "wargame", "piece_id": _enemy_piece(arbiter, 4), "mine_id": _own_piece(arbiter, 0), "rank": "MAJ", "outcome": "win", "move_number": 0})
	arbiter._intel[W].append({"type": "heat_map", "counts": [2, 4, 1], "move_number": 0})
	arbiter._intel[W].append({"type": "census", "privates": 5, "move_number": 0})
	_reload()
	await frames(5)
	await _shot("11_third_wave_board", 1.6)
	bar._toggle_tray()
	await _shot("11b_third_wave_effects", 0.8)
	var chip: Control = bar._chips.get_child(mini(3, bar._chips.get_child_count() - 1))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	chip.gui_input.emit(press)
	check(bar._rule.text == chip.tooltip_text and chip.tooltip_text != "", "tapping an effect chip shows its card's rule")
	await _shot("11c_effect_rule", 0.6)
	bar._toggle_tray()
	bar._activate("flank")
	await _shot("12_targeting_flank", 0.6)
	if not fx._valid.is_empty():
		fx._pick(fx._valid[0])
		await _shot("13_targeting_flank_diagonal", 0.5)
	fx.cancel_targeting()
	bar._activate("tornado")
	await _shot("14_targeting_tornado", 0.6)
	fx.cancel_targeting()
	GameSession.powerup_result.emit({"id": "wildcard", "private": {"played": "eagle_eye",
		"result": {"pieces": [{"piece_id": _enemy_piece(arbiter, 0), "rank": "COL"}, {"piece_id": _enemy_piece(arbiter, 1), "rank": "SPY"}]}}})
	await _shot("15_banner_wildcard", 0.9)
	GameSession.powerup_used.emit({"side": B, "id": "mutiny", "name": "Mutiny", "public": {"piece_id": "gone", "defected": true,
		"piece": {"id": "new", "x": 4, "y": 2}}, "mine": false})
	await _shot("16_opponent_mutiny", 1.0)
	await get_tree().create_timer(2.2).timeout

	# The fourth wave: high ground, a shield wall, their held back row, a spring and a sleeper.
	arbiter._usage = {"side": "", "turn": 0, "count": 0}
	arbiter.loadouts[W] = ["flag_sprint", "switcheroo", "rapid_fire", "gambit", "high_ground"]
	arbiter.used[W] = []
	arbiter._add_effect("high_ground", W, W, {"x": 5, "y": 3, "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("shield_wall", B, W, {"y": 1, "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("hold_the_line", W, B, {"y": 7, "from_turn": 0, "to_turn": 99})
	arbiter._mines[W].append({"x": 7, "y": 3, "until_turn": 99, "kind": "spring"})
	arbiter._add_effect("sleeper_agent", W, W, {"piece_id": _enemy_piece(arbiter, 1), "from_turn": 99, "to_turn": 99})
	_reload()
	await frames(5)
	await _shot("17_fourth_wave_board", 1.4)
	bar._activate("flag_sprint")
	await _shot("18_targeting_flag_sprint", 0.6)
	fx.cancel_targeting()
	bar._activate("switcheroo")
	await _shot("19_targeting_switcheroo", 0.6)
	fx.cancel_targeting()
	GameSession.powerup_result.emit({"id": "bluff", "private": {"shown_as": "mine_field"}})
	await _shot("20_banner_bluff", 0.9)
	GameSession.powerup_used.emit({"side": B, "id": "pickpocket", "name": "Pickpocket", "public": {"card": "flank"}, "mine": false})
	await _shot("21_opponent_pickpocket", 1.0)
	await get_tree().create_timer(2.2).timeout

	# The fifth wave: Keep Out signs, a bounty, a pinned piece, Mine Boots, a Gauge reading, what they
	# know about ours, a Quick Draw card and a padlocked one, and the clock pressure chips.
	arbiter._usage = {"side": "", "turn": 0, "count": 0}
	arbiter.loadouts[W] = ["quick_draw", "line_up", "second_front", "keep_out_sign", "bounty"]
	arbiter.used[W] = ["quick_draw"]
	arbiter._fleeting[W] = ["bounty"]
	arbiter._add_effect("padlock", W, B, {"card": "keep_out_sign", "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("keep_out", W, W, {"x": 6, "y": 3, "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("keep_out", B, B, {"x": 2, "y": 4, "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("bounty", B, W, {"piece_id": _enemy_piece(arbiter, 2)})
	arbiter._add_effect("drill_sergeant", W, B, {"piece_id": _own_piece(arbiter, 1), "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("mine_boots", W, W, {"piece_id": _own_piece(arbiter, 0), "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("tariff", W, B, {"from_turn": 0, "to_turn": 99, "seconds": 10})
	arbiter._add_effect("sudden_death", W, B, {"from_turn": 0, "seconds": 15})
	arbiter._add_effect("lockbox", W, W, {"from_turn": 0, "to_turn": 99})
	arbiter._intel[W].append({"type": "gauge", "piece_id": _enemy_piece(arbiter, 3), "higher": true, "move_number": 0})
	arbiter._intel[W].append({"type": "counter_surveillance", "pieces": [{"piece_id": _own_piece(arbiter, 2), "rank": "COL"}], "move_number": 0})
	arbiter._intel[W].append({"type": "roll_call", "generals": 4, "officers": 5, "enlisted": 6, "spies": 2, "move_number": 0})
	_reload()
	await frames(5)
	check(bar._cards["bounty"].badge == "THIS TURN" and bar._cards["keep_out_sign"].badge == "LOCKED", "the hand flags a Quick Draw card and a padlocked one")
	await _shot("22_fifth_wave_board", 1.4)
	bar._toggle_tray()
	await _shot("22b_fifth_wave_effects", 0.8)
	bar._toggle_tray()
	bar._activate("line_up")
	await _shot("23_targeting_line_up", 0.6)
	check(fx.is_targeting() and fx._valid.all(func(c: Vector2i) -> bool: return board.piece_at(c) != null and board.piece_at(c).side == B), "Line-Up asks for enemy pieces")
	fx.cancel_targeting()
	bar._activate("second_front")
	if not fx._valid.is_empty():
		fx._pick(fx._valid[0])
		check(fx._valid.all(func(c: Vector2i) -> bool: return c.y >= 4 and c.y != 7), "Second Front lands on their half, off their back row")
	await _shot("24_targeting_second_front", 0.6)
	fx.cancel_targeting()
	GameSession.powerup_result.emit({"id": "lucky_wheel", "private": {"outcome": "card", "card": "rapid_fire"}})
	await _shot("25_banner_lucky_wheel", 0.9)
	GameSession.powerup_used.emit({"side": B, "id": "padlock", "name": "Padlock", "public": {"card": "keep_out_sign", "turns": 3}, "mine": false})
	await _shot("26_opponent_padlock", 1.0)
	await get_tree().create_timer(2.2).timeout
	GameSession.rule_event.emit({"kind": "valor", "side": W, "cell": {"x": 4, "y": 4}})
	await _shot("27_valor", 0.5)

	# The sixth wave: ice, fire, a barrage mark, a supply cache and a pit; sleeping, baited, provoked,
	# traced and tunnelled pieces; a borrowed card; the new targeting and banners.
	await get_tree().create_timer(1.0).timeout
	arbiter._effects = []  # A clean slate: no older terrain in the way of the new cards.
	arbiter._intel[W] = []
	arbiter.loadouts[W] = ["shove", "supply_cache", "grappling_hook", "sharpshooter", "borrow"]
	arbiter.used[W] = []
	arbiter._fleeting[W] = ["borrow"]
	var neighbour := _own_piece(arbiter, 0)
	var intruder := _enemy_piece(arbiter, 0)
	arbiter._place(arbiter.pieces[intruder], Vector2i(arbiter.pieces[neighbour]["x"], 3))
	arbiter._add_effect("ice", W, W, {"x": 7, "y": 3, "from_turn": 0, "to_turn": 99})
	var fire_x := (int(arbiter.pieces[neighbour]["x"]) + 4) % Ranks.COLS  # Clear of the shove's landing.
	arbiter._add_effect("wildfire", B, W, {"x": fire_x, "y": 4, "fire": 900, "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("wildfire", B, W, {"x": (fire_x + 1) % Ranks.COLS, "y": 4, "fire": 900, "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("supply_cache", B, B, {"x": (fire_x + 3) % Ranks.COLS, "y": 4, "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("barrage", W, W, {"x": 4, "y": 6, "from_turn": 0, "to_turn": 99})
	arbiter._mines[W].append({"x": 6, "y": 3, "from_turn": 0, "until_turn": 99, "kind": "pit"})
	arbiter._add_effect("lullaby", B, W, {"piece_id": _enemy_piece(arbiter, 2), "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("tracer", B, W, {"piece_id": _enemy_piece(arbiter, 3), "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("bait", W, W, {"piece_id": _own_piece(arbiter, 2), "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("provoke", W, B, {"piece_id": _own_piece(arbiter, 3), "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("escape_tunnel", W, W, {"piece_id": _own_piece(arbiter, 4), "from_turn": 0, "to_turn": 99})
	arbiter._add_effect("toll_booth", W, B, {"from_turn": 0, "to_turn": 99})
	arbiter._add_effect("spoils_of_war", W, W, {"from_turn": 0, "to_turn": 99, "left": 2})
	arbiter._intel[W].append({"type": "survey", "counts": [1, 0, 2], "move_number": 0})
	arbiter._intel[W].append({"type": "foresight", "card": "rapid_fire", "move_number": 0})
	_reload()
	await frames(5)
	check(bar._cards["borrow"].badge == "THIS TURN", "a borrowed card is only held this turn")
	check(["wildfire:", "ice:", "supply_cache:", "barrage:"].all(func(kind: String) -> bool: return fx._barriers.keys().any(func(k: String) -> bool: return k.begins_with(kind))),
		"fires, ice, the cache and the barrage mark stand on the board")
	await _shot("28_sixth_wave_board", 1.4)
	bar._toggle_tray()
	await _shot("28b_sixth_wave_effects", 0.8)
	bar._toggle_tray()
	bar._activate("supply_cache")
	check(fx.is_targeting() and not fx._valid.is_empty() and fx._valid.all(func(c: Vector2i) -> bool: return c.y in [3, 4] and board.piece_at(c) == null),
		"Supply Cache asks for an empty square in the middle rows")
	await _shot("29_targeting_supply_cache", 0.6)
	fx.cancel_targeting()
	bar._activate("shove")
	check(fx._valid == [Vector2i(arbiter.pieces[neighbour]["x"], arbiter.pieces[neighbour]["y"])], "Shove offers only the piece with an enemy beside it")
	if not fx._valid.is_empty():
		fx._pick(fx._valid[0])
		check(fx._valid == [Vector2i(arbiter.pieces[intruder]["x"], 3)], "then the enemy piece it can push")
	await _shot("30_targeting_shove", 0.6)
	fx.cancel_targeting()
	GameSession.powerup_result.emit({"id": "freeze", "private": {"backfired": {"played": "freeze", "result": {"piece_id": neighbour, "turns": 2}}}})
	await _shot("31_banner_backfire", 0.9)
	GameSession.powerup_used.emit({"side": B, "id": "insight", "name": "Insight", "public": {"trojan": true}, "mine": false})
	await _shot("32_opponent_trojan", 1.0)
	await get_tree().create_timer(2.2).timeout
	GameSession.rule_event.emit({"kind": "double_cross", "side": W, "cell": {"x": 4, "y": 3}})
	await _shot("33_double_cross", 0.5)
	if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--device=")):
		# Portrait phone layout (last: resizing the window back can stall some drivers).
		get_window().size = Vector2i(720, 1280)
		await _shot("09_portrait", 1.2)
		bar._raise(bar._cards.values()[0])
		await _shot("10_portrait_inspect", 0.8)
	finish()


## The binder's "Your hand" row: every card's name, type line and rules sit inside their own strips
## (none hangs over the line below), with long names, in wide theme fonts, on desktop and phone widths.
func _hand_row_shots(ui: UIRoot) -> void:
	var long_names: Array[String] = ["counter_surveillance", "generals_presence", "prisoner_exchange", "chain_of_command", "colonels_command"]
	var window := get_window().size
	var device := ""  # A --device run checks its own layout only.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--device="):
			device = arg.trim_prefix("--device=")
	for pass_name: String in ([device] if device != "" else ["desktop", "phone"]):
		if pass_name == "phone":
			get_window().size = Vector2i(390, 844)
		for theme: String in ["candy", "pixel", "royal", "tactical", "wood", "ink"]:
			ui.apply_ui_theme(theme, false)
			await frames(3)
			var binder: Node = ui.screen("powerups")
			binder._selected = long_names.duplicate()
			binder._refresh()
			await frames(3)
			binder._page["scroll"].scroll_vertical = 0
			var tray: Array = binder._tray.get_children().filter(func(c: Node) -> bool: return c is PowerupCard)
			check(tray.size() == 5 and tray.all(func(c: PowerupCard) -> bool: return _text_fits(c)),
				"%s, %s: hand-row card text stays in its strips" % [pass_name, theme])
			var least := 80.0 if get_viewport().get_visible_rect().size.x < 380.0 else 90.0  # A 360 px phone: three 82 px cards a row (their text still fits, checked above).
			check(tray.all(func(c: PowerupCard) -> bool: return c.size.x >= least), "%s, %s: hand-row cards are big enough to read (%s)" % [pass_name, theme,
				tray.map(func(c: PowerupCard) -> int: return roundi(c.size.x))])
			var grid: Array = binder._cards.values().filter(func(c: PowerupCard) -> bool: return c.id in long_names)
			check(grid.all(func(c: PowerupCard) -> bool: return _text_fits(c)), "%s, %s: binder card text stays in its strips" % [pass_name, theme])
			if theme in ["candy", "pixel", "royal"]:
				await _shot("01h_hand_row_%s_%s" % [pass_name, theme], 0.6)
	ui.apply_ui_theme("candy", false)
	get_window().size = window
	await frames(3)
	var binder: Node = ui.screen("powerups")
	binder._selected = GameSession.powerups.active_slots()
	binder._refresh()


## Whether each of a card's labels lies inside its region (a line taller than its strip would hang
## over the next one).
func _text_fits(card: PowerupCard) -> bool:
	var r: Dictionary = card._regions()
	for pair: Array in [[card._name, r["banner"]], [card._type, r["type"]], [card._rules, r["rules"]]]:
		var label: Label = pair[0]
		var rect: Rect2 = pair[1]
		if not label.visible or rect.size == Vector2.ZERO:
			continue
		var bottom := label.position.y + maxf(label.size.y, label.get_combined_minimum_size().y)
		if label.position.y < rect.position.y - 1.0 or bottom > rect.end.y + 1.0:
			return false
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			# Every wrapped line shows: none is clipped off the bottom.
			var font: Font = label.get_theme_font("font")
			var size := label.get_theme_font_size("font_size")
			var lines := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, label.size.x, size)
			if lines.y > label.size.y + 1.0:
				return false
	return true


func _reload() -> void:
	GameSession._practice_load("active", GameSession.version)


func _options(root: Node) -> GameOptions:
	for child in root.get_children():
		if child is GameOptions:
			return child
		var found := _options(child)
		if found:
			return found
	return null


func _bar(ui: UIRoot) -> Node:
	for node in ui.screen("hud").find_children("*", "VBoxContainer", true, false):
		if node.has_method("_activate"):
			return node
	return null


func _own_piece(arbiter: LocalArbiter, skip := 0) -> String:
	var mine: Array = arbiter.pieces.values().filter(func(p: Dictionary) -> bool: return p["side"] == W and p["y"] == 2)
	# The front row first; a deal with fewer pieces there lends some from the rows behind it.
	mine += arbiter.pieces.values().filter(func(p: Dictionary) -> bool: return p["side"] == W and p["y"] != 2)
	return mine[skip]["id"]


func _enemy_piece(arbiter: LocalArbiter, skip := 0) -> String:
	var theirs: Array = arbiter.pieces.values().filter(func(p: Dictionary) -> bool: return p["side"] == B and p["y"] == 5)
	theirs += arbiter.pieces.values().filter(func(p: Dictionary) -> bool: return p["side"] == B and p["y"] != 5)
	return theirs[skip]["id"]


func _shot(file: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	if "--audit" in OS.get_cmdline_user_args():
		LayoutAudit.report(get_tree().root, file)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("saved ", file)
