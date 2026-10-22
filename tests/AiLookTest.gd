extends SmokeTestBase
## The practice AI's look (AiLooks): whole themed sets with real items in every category, a handful
## of toppers and table decors each in its own place, rarer extras for the General, the running
## holiday's set most of the time; the intro card names the set before the match, and the match
## dresses the AI's side in it (and the table in its board and arena while the player's are defaults). With a renderer it also warms the look on Low graphics (the browser
## path) and saves shots with --out=<dir>.
##   godot --headless --path . res://tests/AiLookTest.tscn
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/AiLookTest.tscn -- --out=<dir>

var _out := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(_out)
	await boot()
	_looks()
	_holiday()
	await _intro_and_match()
	finish()


func _looks() -> void:
	var season: Variant = ServerConfig.values.get("season")
	ServerConfig.values["season"] = {"slug": "no_holiday"}  # All-year sets only, whatever today is.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bad: Array = []
	var sets := {}
	for i in 60:
		var level := i % 3
		var look := AiLooks.pick(level, rng)
		sets[look["look_set"]] = true
		for category: String in Loadout.DEFAULTS:
			var slug := str(look.get(category, Loadout.DEFAULTS[category]))
			if slug != Loadout.DEFAULTS[category] and not CosmeticCatalog.items(category).has(slug):
				bad.append("%s/%s" % [category, slug])
		var slots: Array = look["toppers"]["slots"]
		if slots.size() < AiLooks.TOPPERS.x or slots.size() > ToppersLibrary.MAX_SLOTS or slots.any(func(s: Dictionary) -> bool: return not s.has("zone")):
			bad.append("toppers x%d" % slots.size())
		var items: Array = look["decors"]["items"]
		if items.size() < AiLooks.DECORS.x or items.any(func(d: Dictionary) -> bool: return not d.has("zone")):
			bad.append("decors x%d" % items.size())
		if AiLooks.set_name_of(look) == "":
			bad.append("no set name")
		if look["kills"].size() < 2 or look["kills"][0] != look["kill"] or look["clips"].size() < 2:
			bad.append("mix %s / %s" % [look["kills"], look["clips"]])
	check(bad.is_empty(), "60 AI looks use real items, 5+ placed toppers, 4+ placed decors and mixes of kills and clips (%s)" % ", ".join(bad.slice(0, 5)))
	check(sets.size() >= 15, "they come from many different sets (%d)" % sets.size())
	ServerConfig.values["season"] = season


func _holiday() -> void:
	var before: Variant = ServerConfig.values.get("season")
	ServerConfig.values["season"] = {"slug": "halloween", "name": "Halloween"}
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var spooky := 0
	for i in 40:
		if FeaturedBoards.season_of(str(AiLooks.pick(1, rng)["look_set"])) == "halloween":
			spooky += 1
	ServerConfig.values["season"] = before
	check(spooky >= 15 and spooky < 40, "during Halloween the AI often wears a Halloween set (%d of 40)" % spooky)


func _intro_and_match() -> void:
	var ui: UIRoot = main.get_node("UI")
	var game: Game3D = main.get_node("Game3D")
	var rendered := DisplayServer.get_name() != "headless"
	var choice := Graphics.get_choice()
	if rendered:  # The chooser before it (side by side on landscape phones).
		ui.show_screen("ai_setup")
		await _shot("ai_setup", 0.6)
	if rendered:
		Graphics.set_choice("low")  # The browser path: the look warms up behind the card.
	var saved := {"board": Loadout.items.get("board"), "arena": Loadout.items.get("arena")}
	Loadout.items["board"] = Loadout.DEFAULTS["board"]  # A player still on the defaults...
	Loadout.items["arena"] = Loadout.DEFAULTS["arena"]
	AiIntroCard.start(ui, SalpakanAI.Difficulty.HARD, PowerupLibrary.MODE_OFF)
	await frames(4)
	var texts := ui.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	check(texts.has("YOUR OPPONENT") and texts.any(func(t: String) -> bool: return t.begins_with("Wearing ")), "the intro card names the AI's set")
	await _shot("ai_intro", 0.0)  # At once: on Low it closes as soon as the look has warmed up.
	check(await wait_until(func() -> bool: return GameSession.has_match(), 20.0), "the match starts after the card")
	var look := GameSession.ai_loadout
	check(look.has("look_set"), "the AI wears the look the card showed")
	await wait_until(func() -> bool: return board._can_interact(), 8.0)
	var toppers := board.toppers_of(Ranks.BLACK)
	var decors := board.decors_of(Ranks.BLACK)
	check(toppers != null and toppers.get_child_count() >= AiLooks.TOPPERS.x, "its toppers stand along its rims")
	check(decors != null and decors.get_child_count() >= AiLooks.DECORS.x, "its decors sit beside its half")
	check(board.board_theme == str(look["board"]) and game.arena.current == str(look["arena"]),
		"a player on the default board and arena sees the AI's (%s, %s)" % [board.board_theme, game.arena.current])
	var mine: String = CosmeticCatalog.items("board").keys().filter(func(b: String) -> bool:
		return b != Loadout.DEFAULTS["board"] and b != str(look["board"]))[0]
	Loadout.items["board"] = mine
	game.refresh_cosmetics()
	check(board.board_theme == mine and game.arena.current == str(look["arena"]), "a board of their own is what they see; the AI's arena stays")
	for key: String in saved:
		if saved[key] == null:
			Loadout.items.erase(key)
		else:
			Loadout.items[key] = saved[key]
	game.refresh_cosmetics()
	var shape := ChipShapes.slug_or_default(str(look["shape"]))
	check(board.pieces.values().filter(func(p: Piece3D) -> bool: return p.side == Ranks.BLACK).all(
		func(p: Piece3D) -> bool: return p.shape == shape), "its pieces wear the set's shape")
	if rendered:
		game.rig.frame("wide")
		await _shot("ai_side", 1.5)
		GameSession.submit_setup(board.get_setup_placements())
		await wait_until(func() -> bool: return GameSession.status() == "active" and not board._busy, 10.0)
		game.rig.frame_celebration(false)  # Looking down on the AI's half.
		await _shot("ai_army", 2.0)
		Graphics.set_choice(choice)
	GameSession.leave()
	game.show_attract()


func _shot(file: String, wait := 0.8) -> void:
	await get_tree().create_timer(wait).timeout
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	print("saved ", file)
