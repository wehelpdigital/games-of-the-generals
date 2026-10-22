extends SmokeTestBase
## Effect cosmetics: every aura, board glow and move trail builds on real pieces and the board and
## cleans up after itself; every item is complete in the catalogue (name, rarity, theme, picture
## colours, description) with a unique name; the sprites each item names exist; the richer parts
## share their shaders (the web build compiles each shader once); and the counts stay up.
##   godot --headless --path . res://tests/CosmeticFxTest.tscn [-- --only=aura|glow|trail|icons]

const MINIMUM := {"aura": 60, "glow": 55, "trail": 60, "icons": 40}


func _ready() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	var game: Game3D = load("res://scenes/game/Game3D.tscn").instantiate()
	add_child(game)
	await frames(5)
	board = game.board
	board.sync_pieces([{"id": "a", "side": Ranks.WHITE, "x": 2, "y": 1, "rank": "G5"},
		{"id": "b", "side": Ranks.WHITE, "x": 4, "y": 2, "rank": "SPY"},
		{"id": "c", "side": Ranks.WHITE, "x": 6, "y": 1, "rank": "PVT"},
		{"id": "d", "side": Ranks.BLACK, "x": 4, "y": 5, "rank": null}])
	await frames(2)
	for category: String in ["aura", "glow", "trail", "icons"]:
		if only in ["", category]:
			_check_items(category)
	if only in ["", "aura"]:
		await _check_auras()
	if only in ["", "glow"]:
		await _check_glows()
	if only in ["", "trail"]:
		await _check_trails()
	finish()


## Catalogue fields every shop item needs.
func _check_items(category: String) -> void:
	var items := CosmeticCatalog.items(category)
	check(items.size() >= MINIMUM[category], "%s: %d items (at least %d)" % [category, items.size(), MINIMUM[category]])
	var broken: Array = []
	var names: Dictionary = {}
	for slug: String in items:
		var item: Dictionary = items[slug]
		var name := str(item.get("name", ""))
		if name == "" or str(item.get("desc", "")) == "":
			broken.append("%s: no name or description" % slug)
		if not CosmeticCatalog.RARITY_ORDER.has(str(item.get("rarity", ""))):
			broken.append("%s: rarity %s" % [slug, item.get("rarity")])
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
	check(broken.is_empty(), "%s: every item is complete and uniquely named %s" % [category, broken])
	var rarities: Dictionary = {}
	for slug: String in items:
		rarities[str(items[slug].get("rarity", ""))] = true
	check(rarities.size() == 4, "%s: items in all four rarities %s" % [category, rarities.keys()])


## A sprite name an effect can draw: FxTextures' or FxSprites'.
func _sprite_known(name: String) -> bool:
	return name in FxTextures.SHAPES or FxSprites.has(name)


func _auras() -> Array:
	var found: Array = []
	for piece: Piece3D in board.pieces.values():
		var aura: Variant = piece.get("_aura")
		if piece.side == Ranks.WHITE and aura is Node3D and is_instance_valid(aura) and (aura as Node3D).is_inside_tree():
			found.append(aura)
	return found


func _check_auras() -> void:
	var missing: Array = []
	var heavy: Array = []
	var built := 0
	for slug: String in AuraFX.STYLES:
		var s: Dictionary = AuraFX.STYLES[slug]
		for key: String in ["shape", "ring_shape"]:
			if s.has(key) and not _sprite_known(str(s[key])):
				missing.append("%s: %s" % [slug, s[key]])
		for o: Dictionary in s.get("orbits", []):
			if not _sprite_known(str(o.get("sprite", "dot"))):
				missing.append("%s: %s" % [slug, o["sprite"]])
		for e: Dictionary in s.get("particles", []):
			if not _sprite_known(str(e["shape"])):
				missing.append("%s: %s" % [slug, e["shape"]])
		if s.has("halo") and not _sprite_known(str(s["halo"].get("ring_shape", "glow_ring"))):
			missing.append("%s: halo" % slug)
		board.set_aura(Ranks.WHITE, slug)
		await frames(2)
		var auras := _auras()
		if slug == AuraFX.NONE:
			check(auras.is_empty(), "no aura nodes for 'none'")
			continue
		if auras.size() == 3:
			built += 1
		var aura: Node3D = auras[0] if not auras.is_empty() else null
		if aura != null:
			var particles := 0
			for p: CPUParticles3D in aura.find_children("*", "CPUParticles3D", true, false):
				particles += p.amount
			if particles > 10 or aura.get_child_count() > 5:
				heavy.append("%s (%d particles, %d parts)" % [slug, particles, aura.get_child_count()])
	check(built == AuraFX.STYLES.size() - 1, "every aura builds on every piece (%d of %d)" % [built, AuraFX.STYLES.size() - 1])
	check(missing.is_empty(), "every aura's sprites exist %s" % [missing])
	check(heavy.is_empty(), "auras stay light: at most 10 particles and 5 parts per piece %s" % [heavy])
	board.set_aura(Ranks.WHITE, AuraFX.NONE)
	await frames(2)
	check(_auras().is_empty(), "switching to no aura removes every aura node")
	var shaders: Dictionary = {}
	for cache: Dictionary in [AuraFX._ring_materials, AuraFX._materials]:
		for m: Variant in cache.values():
			if m is ShaderMaterial:
				shaders[(m as ShaderMaterial).shader] = true
	check(shaders.size() <= 6, "every aura ring, orbit and column shares six shaders at most (%d)" % shaders.size())
	var rare: Array = AuraFX.STYLES.keys().filter(func(k: String) -> bool:
		var s: Dictionary = AuraFX.STYLES[k]
		return s.has("orbits") or s.has("column") or s.has("halo") or s.has("ring_spin") or s.has("ring_rock") or s.has("ring_throb"))
	check(rare.size() >= 20, "at least 20 auras move in their own way: orbits, columns, halos, turning patterns (%d)" % rare.size())


func _glow_nodes() -> Array:
	var nodes: Dictionary = board.get("_glow_nodes")
	return nodes.values().filter(func(n: Variant) -> bool: return n is Node and is_instance_valid(n) and not (n as Node).is_queued_for_deletion())


func _check_glows() -> void:
	var missing: Array = []
	var heavy: Array = []
	var built := 0
	for slug: String in BoardGlowFX.STYLES:
		var s: Dictionary = BoardGlowFX.STYLES[slug]
		if s.has("shape") and not _sprite_known(str(s["shape"])):
			missing.append("%s: %s" % [slug, s["shape"]])
		if s.has("tile") and not BoardTiles.has(str(s["tile"].get("name", ""))):
			missing.append("%s: tile %s" % [slug, s["tile"].get("name")])
		if (s.get("tile", {}) as Dictionary).get("palette", []).size() > 6:
			missing.append("%s: more than 6 palette colours" % slug)
		board.set_board_glow(Ranks.WHITE, slug)
		board.set_board_glow(Ranks.BLACK, slug)
		await frames(1)
		var nodes := _glow_nodes()
		if slug == BoardGlowFX.NONE:
			check(nodes.is_empty(), "no glow nodes for 'none'")
			continue
		if nodes.size() == 2:
			built += 1
		for node: Node in nodes:
			for p: CPUParticles3D in node.find_children("*", "CPUParticles3D", true, false):
				if p.amount > 50:
					heavy.append("%s (%d particles)" % [slug, p.amount])
			if node.get_child_count() > 4:
				heavy.append("%s (%d parts)" % [slug, node.get_child_count()])
	check(built == BoardGlowFX.STYLES.size() - 1, "every glow builds on both halves (%d of %d)" % [built, BoardGlowFX.STYLES.size() - 1])
	check(missing.is_empty(), "every glow's tiles and sprites exist %s" % [missing])
	check(heavy.is_empty(), "glows stay light: at most 50 particles and 4 parts per half %s" % [heavy])
	board.set_board_glow(Ranks.WHITE, BoardGlowFX.NONE)
	board.set_board_glow(Ranks.BLACK, BoardGlowFX.NONE)
	await frames(2)
	check(_glow_nodes().is_empty(), "switching to no glow removes the glow")
	var shaders: Dictionary = {}
	for m: Variant in BoardGlowFX._materials.values():
		if m is ShaderMaterial:
			shaders[(m as ShaderMaterial).shader] = true
	check(shaders.size() <= 4, "every glow shares four shaders at most (%d)" % shaders.size())
	var tiled := BoardGlowFX.STYLES.keys().filter(func(k: String) -> bool: return BoardGlowFX.STYLES[k].has("tile"))
	check(tiled.size() >= 20, "at least 20 glows are edge tiles: fences, lights, bunting, icicles... (%d)" % tiled.size())
	var hanging := tiled.filter(func(k: String) -> bool: return BoardGlowFX.STYLES[k]["tile"].get("hang", false))
	check(hanging.size() >= 2, "some glows hang down the board's side (%d)" % hanging.size())


## Leftover trail nodes on a rig: particles and stampers not on their way out.
func _trail_nodes(rig: Node) -> Array:
	return rig.get_children().filter(func(n: Node) -> bool: return (n is CPUParticles3D or n is TrailStamper) and not n.is_queued_for_deletion())


func _check_trails() -> void:
	var missing: Array = []
	for slug: String in TrailFX.STYLES:
		var s: Dictionary = TrailFX.STYLES[slug]
		if s.has("shape") and not _sprite_known(str(s["shape"])):
			missing.append("%s: %s" % [slug, s["shape"]])
		var stamp: Dictionary = s.get("stamp", {})
		for key: String in ["sprite", "end"]:
			if stamp.has(key) and not _sprite_known(str(stamp[key])):
				missing.append("%s: %s" % [slug, stamp[key]])
		if slug != TrailFX.NONE and not s.has("shape") and stamp.is_empty():
			missing.append("%s: neither particles nor stamps" % slug)
	check(missing.is_empty(), "every trail's sprites exist %s" % [missing])
	# Every trail at once on one moving piece: each leaves something, then everything clears up.
	var piece: Piece3D = board.pieces["b"]
	var rig: Node3D = piece.get("_rig")
	piece.snap_to(Board3D.cell_to_local(Vector2i(1, 2)))
	await frames(2)
	for slug: String in TrailFX.STYLES:
		TrailFX.emit(rig, slug, 0.5)
	piece.create_tween().tween_property(piece, "position", Board3D.cell_to_local(Vector2i(6, 2)), 0.5)
	await get_tree().create_timer(0.6).timeout
	var stampers := rig.get_children().filter(func(n: Node) -> bool: return n is TrailStamper)
	var stamp_styles := TrailFX.STYLES.keys().filter(func(k: String) -> bool: return TrailFX.STYLES[k].has("stamp"))
	check(stampers.size() == stamp_styles.size(), "every stamp trail starts a stamper (%d of %d)" % [stampers.size(), stamp_styles.size()])
	var empty := stampers.filter(func(st: TrailStamper) -> bool: return st.get("_count") == 0)
	check(empty.is_empty(), "every stamper left stamps along a 5-tile move %s" % [empty.map(func(st: TrailStamper) -> String: return st.slug)])
	var ghosts := stampers.filter(func(st: TrailStamper) -> bool: return st.style.get("ghost", false))
	check(ghosts.all(func(st: TrailStamper) -> bool: return (st.get("_ghosts") as Array).size() >= 3), "afterimages copy the piece along the way")
	await get_tree().create_timer(3.0).timeout
	await frames(2)
	check(_trail_nodes(rig).is_empty(), "every trail cleans up after itself (%d left)" % _trail_nodes(rig).size())
	# Changing trail clears the old one's stamps at once (My Board, the shop's try-on, pictures).
	board.set_trail(Ranks.WHITE, "trail_paw_prints")
	piece.slide_to(Board3D.cell_to_local(Vector2i(2, 2)))
	await get_tree().create_timer(0.3).timeout
	check(rig.get_children().any(func(n: Node) -> bool: return n is TrailStamper), "a piece's own stamp trail runs while it moves")
	board.set_trail(Ranks.WHITE, TrailFX.NONE)
	await frames(2)
	check(not rig.get_children().any(func(n: Node) -> bool: return n is TrailStamper and not n.is_queued_for_deletion()), "switching trail clears the old stamps")
	var moving := TrailFX.STYLES.keys().filter(func(k: String) -> bool:
		return TrailFX.STYLES[k].has("stamp") or str(TrailFX.STYLES[k].get("shape", "")) in FxSprites.SPRITES)
	check(moving.size() >= 20, "at least 20 trails are new kinds: stamps along the path or new sprites (%d)" % moving.size())
