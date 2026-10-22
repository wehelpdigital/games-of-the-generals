extends SmokeTestBase
## Looks: boards, territories, chip skins and arenas. Every item is complete in the catalogue (name,
## rarity, theme or holiday, picture colours, description) with a unique name, and the counts stay
## up. Every pattern an item names exists and draws (the coloured LookPatterns ones too, glowing
## colours included); every board, territory and skin material builds, and every skin dresses every
## chip shape (and Simple view's card) on both sides. The coloured patterns add no new material
## kinds (so no new shader for the web build to compile). Every arena builds, keeps its props off
## the board (beyond its corners) and low near it, and stays within a vertex budget.
##   godot --headless --path . res://tests/LookLibraryTest.tscn

const MINIMUM := {"board": 70, "territory": 65, "chip": 70, "arena": 48}
## The grey CosmeticLibrary patterns (the coloured ones are LookPatterns').
const GREY := ["weave", "veins", "dapple", "waves", "panel", "panel_glow", "cracks", "hearts", "candy", "scales", "seigaiha",
	"planks", "map", "circuit", "pixel", "bricks", "halftone", "glyphs", "specks"]
## Above this (over the ground) is out of every camera's way: the camera never rises past ~25.
const CEILING := 32.0
const VERTEX_BUDGET := 100000  ## The Great Wave of Kanagawa, the heaviest arena, is under 80k.


func _ready() -> void:
	await boot()
	for category: String in ["board", "territory", "chip", "arena"]:
		_check_items(category)
	_check_patterns()
	_check_materials()
	_check_shapes()
	_check_variants()
	await _check_arenas()
	finish()


func _check_items(category: String) -> void:
	var items := CosmeticCatalog.items(category)
	check(items.size() >= MINIMUM[category], "%s: %d items (at least %d)" % [category, items.size(), MINIMUM[category]])
	var broken: Array = []
	var names := {}
	var rarities := {}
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
		if category == "arena":
			var ground: Dictionary = item.get("ground", {})
			if not item.has("ambient") or not item.has("sky") or int(ground.get("pattern", 0)) < -1 or int(ground.get("pattern", 0)) > 17:
				broken.append("%s: sky, ambient or ground" % slug)
	check(broken.is_empty(), "%s: every item is complete and uniquely named %s" % [category, broken])
	check(rarities.size() == 4, "%s: items in all four rarities %s" % [category, rarities.keys()])


## [pattern, palette, glow slots, where] for every pattern an item names.
func _named_patterns() -> Array:
	var out: Array = []
	for slug: String in CosmeticLibrary.BOARD_THEMES:
		var t: Dictionary = CosmeticLibrary.BOARD_THEMES[slug]
		if str(t.get("tile_pattern", "")) != "":
			out.append([t["tile_pattern"], t.get("pattern_colors", []), t.get("glow_slots", []), slug])
		if str(t.get("frame_pattern", "")) != "":
			out.append([t["frame_pattern"], t.get("frame_colors", []), [], slug + " frame"])
	for slug: String in CosmeticLibrary.TERRITORIES:
		var t: Dictionary = CosmeticLibrary.TERRITORIES[slug]
		if str(t.get("pattern", "")) != "":
			out.append([t["pattern"], t.get("pattern_colors", []), t.get("glow_slots", []), slug])
	for slug: String in CosmeticLibrary.PIECE_SKINS:
		for side: String in ["white", "black"]:
			var t: Dictionary = CosmeticLibrary.PIECE_SKINS[slug][side]
			if str(t.get("pattern", "")) != "":
				out.append([t["pattern"], t.get("pattern_colors", []), t.get("glow_slots", []), "%s %s" % [slug, side]])
	return out


static func _varied(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var img := tex.get_image()
	if img == null or img.is_empty():
		return false
	img.clear_mipmaps()
	var first := img.get_pixel(0, 0)
	for y in range(0, img.get_height(), 7):
		for x in range(0, img.get_width(), 5):
			if not img.get_pixel(x, y).is_equal_approx(first):
				return true
	return false


func _check_patterns() -> void:
	var unknown: Array = []
	var flat: Array = []
	var dark: Array = []
	var coloured := 0
	for entry: Array in _named_patterns():
		var pattern: String = entry[0]
		if LookPatterns.has(pattern):
			coloured += 1
			if not _varied(LookPatterns.texture(pattern, Color("888888"), entry[1])):
				flat.append(entry[3])
			if not (entry[2] as Array).is_empty() and not _varied(LookPatterns.glow_texture(pattern, Color("888888"), entry[1], entry[2])):
				dark.append(entry[3])
		elif pattern in GREY:
			if not _varied(CosmeticLibrary.pattern_texture(pattern)):
				flat.append(entry[3])
		else:
			unknown.append("%s (%s)" % [entry[3], pattern])
	check(unknown.is_empty(), "every pattern an item names exists %s" % [unknown])
	check(flat.is_empty(), "every pattern draws a picture, not a flat colour %s" % [flat])
	check(dark.is_empty(), "every glowing pattern lights some of its colours %s" % [dark])
	var slowest := ""
	var worst := 0
	var unused: Array = []
	var used := {}
	for entry: Array in _named_patterns():
		used[entry[0]] = true
	for pattern: String in LookPatterns.all():
		var started := Time.get_ticks_usec()
		var tex := LookPatterns.texture(pattern, Color("6a8ad8"), [Color("e8344e"), Color("ffcf3f")])
		var took := Time.get_ticks_usec() - started
		if took > worst:
			worst = took
			slowest = pattern
		if not _varied(tex):
			flat.append(pattern)
		if not used.has(pattern):
			unused.append(pattern)
	check(flat.is_empty(), "all %d coloured patterns draw" % LookPatterns.all().size())
	check(unused.is_empty(), "every coloured pattern is worn by some item %s" % [unused])
	print("  %d items wear coloured patterns; slowest pattern %s (%d ms)" % [coloured, slowest, worst / 1000])


func _check_materials() -> void:
	var broken: Array = []
	for slug: String in CosmeticLibrary.BOARD_THEMES:
		for part: String in ["frame", "bed", "tile_a", "tile_b", "divider", "outline"]:
			if not CosmeticLibrary.board_material(slug, part) is Material:
				broken.append("%s/%s" % [slug, part])
	for slug: String in CosmeticLibrary.TERRITORIES:
		if slug == CosmeticLibrary.DEFAULT_TERRITORY:
			continue
		for part: String in ["tile_a", "tile_b"]:
			if not CosmeticLibrary.territory_material(slug, part) is Material:
				broken.append("%s/%s" % [slug, part])
	for slug: String in CosmeticLibrary.PIECE_SKINS:
		for side: String in ["white", "black"]:
			for part: String in ["body", "base", "insignia", "emblem", "outline"]:
				if not CosmeticLibrary.piece_material(slug, side, part) is Material:
					broken.append("%s/%s/%s" % [slug, side, part])
	check(broken.is_empty(), "every board, territory and skin material builds %s" % [broken])
	var unpainted: Array = []
	for slug: String in CosmeticLibrary.PIECE_SKINS:
		for side: String in ["white", "black"]:
			var label: Dictionary = CosmeticLibrary.piece_label_colors(slug, side)
			if not (label["color"] is Color and label["outline"] is Color):
				unpainted.append("%s/%s" % [slug, side])
	check(unpainted.is_empty(), "every skin colours its rank labels %s" % [unpainted])


func _check_shapes() -> void:
	var missing: Array = []
	var shapes: Array = CosmeticCatalog.slugs("shape") + [ChipShapes.SIMPLE_CARD]
	for shape: String in shapes:
		var roles: Array = ChipShapes.geometry(shape)["roles"]
		for slug: String in CosmeticLibrary.PIECE_SKINS:
			for side: String in [Ranks.WHITE, Ranks.BLACK]:
				for role: Variant in roles:
					if not ChipShapes.material(str(role), slug, side) is Material:
						missing.append("%s on %s (%s, %s)" % [slug, shape, side, role])
	check(missing.is_empty(), "every skin dresses all %d chip shapes on both sides %s" % [shapes.size(), missing.slice(0, 6)])


## The parts of a StandardMaterial3D that pick its shader.
static func _signature(m: Material) -> String:
	if not m is BaseMaterial3D:
		return m.get_class()
	var b := m as BaseMaterial3D
	return "%d/%d/%d/%d/%d/%d|tri %d %d|vc %d|em %d %d|rim %d|tf %d|grow %d" % [b.transparency, b.shading_mode, b.diffuse_mode, b.specular_mode,
		b.blend_mode, b.cull_mode, int(b.uv1_triplanar), int(b.uv1_world_triplanar), int(b.vertex_color_use_as_albedo), int(b.emission_enabled),
		b.emission_operator if b.emission_enabled else -1, int(b.rim_enabled), b.texture_filter, int(b.grow)]


func _check_variants() -> void:
	var plain := {}
	var painted: Array = []
	var add := func(m: Material, coloured: bool, what: String) -> void:
		if coloured:
			painted.append([_signature(m), what])
		else:
			plain[_signature(m)] = true
	for slug: String in CosmeticLibrary.BOARD_THEMES:
		var t: Dictionary = CosmeticLibrary.BOARD_THEMES[slug]
		for part: String in ["tile_a", "tile_b"]:
			add.call(CosmeticLibrary.board_material(slug, part), LookPatterns.has(str(t.get("tile_pattern", ""))), slug)
		add.call(CosmeticLibrary.board_material(slug, "frame"), LookPatterns.has(str(t.get("frame_pattern", ""))), slug + " frame")
	for slug: String in CosmeticLibrary.TERRITORIES:
		if slug != CosmeticLibrary.DEFAULT_TERRITORY:
			add.call(CosmeticLibrary.territory_material(slug, "tile_a"), LookPatterns.has(str(CosmeticLibrary.TERRITORIES[slug].get("pattern", ""))), slug)
	for slug: String in CosmeticLibrary.PIECE_SKINS:
		for side: String in ["white", "black"]:
			add.call(CosmeticLibrary.piece_material(slug, side, "body"), LookPatterns.has(str(CosmeticLibrary.PIECE_SKINS[slug][side].get("pattern", ""))), slug)
	var fresh: Array = []
	for entry: Array in painted:
		if not plain.has(entry[0]):
			fresh.append("%s %s" % [entry[1], entry[0]])
	check(fresh.is_empty(), "coloured patterns reuse the material kinds the grey ones have (%d kinds), so no new shaders %s" % [plain.size(), fresh])


func _check_arenas() -> void:
	var arena := Arena3D.new()
	add_child(arena)
	await frames(1)
	var crowding: Array = []
	var heavy: Array = []
	var empty: Array = []
	var sizes: Array = []
	var started := Time.get_ticks_msec()
	for slug: String in ArenaLibrary.ARENAS:
		arena.set_arena(slug)
		var verts := 0
		var nearest := 99.0
		var tallest_near := 0.0
		var props := 0
		for mesh: MeshInstance3D in arena.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh == null or mesh.mesh is PlaneMesh:
				continue
			props += 1
			var points: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			verts += points.size()
			for p: Vector3 in points:
				var q := mesh.transform * p
				if q.y > Arena3D.GROUND_Y + CEILING:
					continue  # A vault's dome or the sky's props, far above any camera.
				var r := Vector2(q.x, q.z).length()
				if q.y > Arena3D.GROUND_Y + 0.35:
					nearest = minf(nearest, r)
				if r < 10.0:
					tallest_near = maxf(tallest_near, q.y - Arena3D.GROUND_Y)
		if props == 0 and slug != "classic":
			empty.append(slug)
		if nearest < 6.7 or tallest_near > 4.5:
			crowding.append("%s (nearest %.1f, %.1f tall within 10)" % [slug, nearest, tallest_near])
		if verts > VERTEX_BUDGET:
			heavy.append("%s %d" % [slug, verts])
		sizes.append([verts, slug])
	arena.set_arena("classic")
	check(empty.is_empty(), "every arena but the classic plaza builds props %s" % [empty])
	check(crowding.is_empty(), "every arena keeps its props off the board and low near it %s" % [crowding])
	check(heavy.is_empty(), "every arena stays within %d vertices %s" % [VERTEX_BUDGET, heavy])
	sizes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("  %d arenas built in %d ms; the heaviest: %s" % [ArenaLibrary.ARENAS.size(), Time.get_ticks_msec() - started,
		", ".join(sizes.slice(0, 6).map(func(e: Array) -> String: return "%s %dk" % [e[1], e[0] / 1000]))])
	arena.queue_free()
