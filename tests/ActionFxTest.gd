extends SmokeTestBase
## Action cosmetics: every kill effect, taunt and ambience is complete in the catalogue (name,
## rarity, theme, picture colours, description, a sound) with a unique name, the counts stay up,
## and every item builds on a real board, plays, and leaves nothing behind.
##   godot --headless --path . res://tests/ActionFxTest.tscn [-- --only=kill|taunt|ambience] [--slug=a,b]

const MINIMUM := {"kill": 80, "taunt": 75, "ambience": 75}
const DEATHS := ["burn", "sink", "lift", "squash", "split", "fly", "shatter", "vanish"]

var _slugs: Array = []  # --slug: just these items.


func _ready() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		elif arg.begins_with("--slug="):
			_slugs = Array(arg.trim_prefix("--slug=").split(","))
	var game: Game3D = load("res://scenes/game/Game3D.tscn").instantiate()
	add_child(game)
	await frames(5)
	board = game.board
	for category: String in ["kill", "taunt", "ambience"]:
		if only in ["", category]:
			_check_items(category)
	if only in ["", "kill"]:
		await _check_kills()
	if only in ["", "taunt"]:
		await _check_taunts()
	if only in ["", "ambience"]:
		await _check_ambience()
	finish()


func _wanted(slug: String) -> bool:
	return _slugs.is_empty() or slug in _slugs


## Catalogue fields every shop item needs, a sound that exists, and all four rarities.
func _check_items(category: String) -> void:
	var items := CosmeticCatalog.items(category)
	check(items.size() >= MINIMUM[category], "%s: %d items (at least %d)" % [category, items.size(), MINIMUM[category]])
	var broken: Array = []
	var names: Dictionary = {}
	var rarities: Dictionary = {}
	for slug: String in items:
		var item: Dictionary = items[slug]
		var name := str(item.get("name", ""))
		if name == "" or str(item.get("desc", "")) == "":
			broken.append("%s: no name or description" % slug)
		if not CosmeticCatalog.RARITY_ORDER.has(str(item.get("rarity", ""))):
			broken.append("%s: rarity %s" % [slug, item.get("rarity")])
		rarities[str(item.get("rarity", ""))] = true
		if not Collections.exists(CosmeticCatalog.collection_of(category, slug)):
			broken.append("%s: unknown theme %s" % [slug, CosmeticCatalog.collection_of(category, slug)])
		if str(item.get("season", "")) != "" and not Seasons.exists(str(item["season"])):
			broken.append("%s: unknown season %s" % [slug, item["season"]])
		var swatch: Variant = item.get("swatch")
		if not (swatch is Array and (swatch as Array).size() >= 2 and (swatch as Array).all(func(c: Variant) -> bool: return c is Color)):
			broken.append("%s: swatch" % slug)
		if names.has(name.to_lower()):
			broken.append("%s: same name as %s (%s)" % [slug, names[name.to_lower()], name])
		names[name.to_lower()] = slug
		var sound := Audio.item_sound(category, slug)
		var table: Dictionary = SoundIndex.LOOPS if category == "ambience" else SoundIndex.SFX
		if slug != "none" and not table.has(sound):
			broken.append("%s: sound %s" % [slug, sound])
	check(broken.is_empty(), "%s: every item is complete, uniquely named and has a sound %s" % [category, broken])
	check(rarities.size() == 4, "%s: items in all four rarities %s" % [category, rarities.keys()])


func _fx_children() -> Array:
	return board.get_children().filter(func(n: Node) -> bool: return (n is KillFX or n is TauntFX) and not n.is_queued_for_deletion())


## Every action kill: a sane impact and death, builds something, and frees itself afterwards. Played
## a few at a time from different directions, the way clashes come.
func _check_kills() -> void:
	var bad: Array = []
	for slug: String in KillFX.ACTIONS:
		var action: Dictionary = KillFX.ACTIONS[slug]
		if not KillFX.STYLES.has(slug):
			bad.append("%s: not in STYLES" % slug)
		if not str(action.get("death", "")) in DEATHS:
			bad.append("%s: death %s" % [slug, action.get("death")])
		if float(action.get("impact", 0.0)) <= 0.0 or float(action["impact"]) > KillFX.ACTION_LIFETIME - 0.8:
			bad.append("%s: impact %s" % [slug, action.get("impact")])
	check(bad.is_empty(), "every action kill has an impact time and a known death %s" % [bad])
	var empty: Array = []
	var slugs := KillFX.ACTIONS.keys().filter(_wanted)
	var directions := [Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(-1.0, 0.0, 1.0)]
	for start in range(0, slugs.size(), 6):
		var batch: Array = slugs.slice(start, start + 6)
		var nodes: Array = []
		for i in batch.size():
			var to := Vector3(-3.0 + i * 1.5, 0.45, 0.5 - (i % 2) * 1.0)
			KillFX.play_action(board, to + directions[(start + i) % directions.size()] * 0.58, to, batch[i])  # The winner stands where its lunge ended.
			nodes.append(board.get_child(board.get_child_count() - 1))
		await get_tree().create_timer(0.6).timeout
		for i in batch.size():
			var fx: Node = nodes[i]
			if not is_instance_valid(fx) or fx.get_child_count() == 0:
				empty.append(batch[i])
		await get_tree().create_timer(KillFX.ACTION_LIFETIME).timeout
		await frames(2)
	check(empty.is_empty(), "every action kill puts something on the board %s" % [empty])
	check(_fx_children().is_empty(), "every kill effect cleans up after itself (%d left)" % _fx_children().size())
	var plain := KillFX.STYLES.keys().filter(func(k: String) -> bool: return not KillFX.is_action(k) and _wanted(k))
	for slug: String in plain:
		KillFX.play(board, Vector3(0.0, 0.45, 0.0), slug)
	await get_tree().create_timer(KillFX.LIFETIME + 0.3).timeout
	check(_fx_children().is_empty(), "the burst kills clean up too")


## Every taunt flies, lands, puts its splat on the board and frees itself after lingering. Thrown
## three at a time (the per-board limit) at a faster clock.
func _check_taunts() -> void:
	var bad: Array = []
	for slug: String in TauntFX.STYLES:
		if not TauntFX.WORDS.has(slug):
			bad.append("%s: no word" % slug)
	check(bad.is_empty(), "every taunt shouts a word when it lands %s" % [bad])
	Engine.time_scale = 2.5
	var empty: Array = []
	var slugs := TauntFX.STYLES.keys().filter(_wanted)
	for start in range(0, slugs.size(), TauntFX.MAX_PER_BOARD):
		var batch: Array = slugs.slice(start, start + TauntFX.MAX_PER_BOARD)
		var nodes: Array = []
		for i in batch.size():
			TauntFX.throw(board, Ranks.WHITE if i % 2 == 0 else Ranks.BLACK, batch[i], start + i)
			nodes.append(_fx_children().back())
		await get_tree().create_timer(TauntFX.FLIGHT_TIME + 0.6).timeout
		for i in batch.size():
			var fx: Node = nodes[i]
			if not is_instance_valid(fx) or fx.get_child_count() < 2:
				empty.append(batch[i])
		await get_tree().create_timer(TauntFX.LINGER + TauntFX.FADE + 0.4).timeout
		await frames(2)
	Engine.time_scale = 1.0
	check(empty.is_empty(), "every taunt lands and leaves its splat %s" % [empty])
	check(_fx_children().is_empty(), "every taunt cleans up after itself (%d left)" % _fx_children().size())


## Every ambience builds on a half of the board, runs a while without growing out of hand, and
## goes away when switched off.
func _check_ambience() -> void:
	var heavy: Array = []
	var empty: Array = []
	var slugs := AmbienceFX.STYLES.keys().filter(func(k: String) -> bool: return k != AmbienceFX.NONE and _wanted(k))
	for slug: String in slugs:
		board.set_ambience(Ranks.WHITE, slug)
		await get_tree().create_timer(1.2).timeout
		var fx: Node = board.get("_ambience_nodes").get(Ranks.WHITE)
		if fx == null or not is_instance_valid(fx) or fx.get_child_count() == 0:
			empty.append(slug)
			continue
		var particles := 0
		for p: CPUParticles3D in fx.find_children("*", "CPUParticles3D", true, false):
			particles += p.amount
		var nodes := fx.find_children("*", "", true, false).size()
		if particles > 420 or nodes > 260:
			heavy.append("%s (%d particles, %d nodes)" % [slug, particles, nodes])
	check(empty.is_empty(), "every ambience puts something over the board %s" % [empty])
	check(heavy.is_empty(), "ambience stays light: at most 420 particles and 260 nodes %s" % [heavy])
	board.set_ambience(Ranks.WHITE, AmbienceFX.NONE)
	await frames(3)
	var left: Node = board.get("_ambience_nodes").get(Ranks.WHITE)
	check(left == null or not is_instance_valid(left), "switching to no ambience removes it")
	var stray := board.get_children().filter(func(n: Node) -> bool: return n is AmbienceFX and not n.is_queued_for_deletion() and n != board.get("_ambience_nodes").get(Ranks.BLACK)).map(func(n: Node) -> String: return "%s (%s)" % [n.name, n.get("style")])
	check(stray.is_empty(), "no ambience node is left behind on your side %s" % [stray])
