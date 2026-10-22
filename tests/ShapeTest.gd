extends SmokeTestBase
## Chip shapes (ChipShapes): every shape in the catalogue builds and keeps the shape contract. The
## rank face points at its owner (or straight up), and a standing shape's neutral back points away.
## Every surface role has a material, and the model fits its tile. A piece in any shape, for either
## side, shows its rank only to its owner; the enemy's pieces are blank.
##   godot --headless --path . res://tests/ShapeTest.tscn


func _ready() -> void:
	await boot()
	_check_catalogue()
	_check_geometry()
	await _check_pieces()
	finish()


func _check_catalogue() -> void:
	var styles := CosmeticCatalog.items("shape")
	check(styles.size() >= 40, "Chip Shapes lists %d shapes" % styles.size())
	check(styles.has(ChipShapes.DEFAULT) and not styles.has(ChipShapes.SIMPLE_CARD), "the classic plaque is listed; Simple view's card is not")
	check(ChipShapes.slug_or_default("not_a_shape") == ChipShapes.DEFAULT and ChipShapes.slug_or_default(ChipShapes.SIMPLE_CARD) == ChipShapes.SIMPLE_CARD,
		"unknown shapes fall back to the plaque; the simple card stays")
	var problems: Array[String] = []
	var rarities := {}
	for slug: String in styles:
		var item: Dictionary = styles[slug]
		for key: String in ["name", "rarity", "desc", "swatch"]:
			if not item.has(key):
				problems.append("%s has no %s" % [slug, key])
		rarities[item.get("rarity", "")] = true
		if item.has("season") and not Seasons.OCCASIONS.has(str(item["season"])):
			problems.append("%s: unknown season %s" % [slug, item["season"]])
		if item.has("collection") and not Collections.exists(str(item["collection"])):
			problems.append("%s: unknown collection %s" % [slug, item["collection"]])
		var pair: Variant = item.get("pair")
		if pair is Dictionary and pair.has("chip") and not CosmeticLibrary.PIECE_SKINS.has(str(pair["chip"])):
			problems.append("%s: pairs with unknown skin %s" % [slug, pair["chip"]])
	check(problems.is_empty(), "every shape has its fields and known tags%s" % ("" if problems.is_empty() else ": " + "; ".join(problems)))
	check(rarities.size() == 4, "shapes come in all four rarities")


## The geometry contract, shape by shape.
func _check_geometry() -> void:
	var bad_face: Array[String] = []
	var bad_back: Array[String] = []
	var bad_roles: Array[String] = []
	var too_big: Array[String] = []
	var outside: Array[String] = []
	for slug: String in CosmeticCatalog.slugs("shape") + [ChipShapes.SIMPLE_CARD]:
		var geo := ChipShapes.geometry(slug)
		var face: Transform3D = geo["face"]
		var normal := face.basis.z.normalized()
		# Toward the owner (+z for the white side the shape is built for) or up, never away or down.
		if normal.z < -0.01 or normal.y < -0.05 or (normal.z < 0.3 and normal.y < 0.9):
			bad_face.append("%s %s" % [slug, normal])
		var back: Variant = geo["back"]
		if back is Transform3D:
			var away := (back as Transform3D).basis.z.normalized()
			if away.z > -0.3:
				bad_back.append("%s %s" % [slug, away])
		elif not (geo["emblem"] or slug == "shape_wish_orb" or slug == ChipShapes.SIMPLE_CARD):
			bad_back.append("%s: face-up without the neutral emblem" % slug)
		var mesh: ArrayMesh = geo["mesh"]
		var roles: Array = geo["roles"]
		if mesh.get_surface_count() != roles.size():
			bad_roles.append("%s: %d surfaces, %d roles" % [slug, mesh.get_surface_count(), roles.size()])
		for role: Variant in roles:
			for side: String in [Ranks.WHITE, Ranks.BLACK]:
				if not ChipShapes.material(str(role), CosmeticLibrary.DEFAULT_PIECES, side) is Material:
					bad_roles.append("%s: %s" % [slug, role])
		var box := mesh.get_aabb()
		if box.size.x > 0.95 or box.size.z > 0.95 or box.end.y > 0.95 or box.position.y < -0.05:
			too_big.append("%s %s" % [slug, box])
		# The face sits on the model, inside its pick box.
		var pick: Array = geo["pick"]
		var pick_box := AABB(pick[1] - pick[0] * 0.5, pick[0]).grow(0.06)
		if not pick_box.has_point(face.origin) or not box.grow(0.05).has_point(face.origin):
			outside.append(slug)
	check(bad_face.is_empty(), "every face points at its owner or up%s" % ("" if bad_face.is_empty() else ": " + ", ".join(bad_face)))
	check(bad_back.is_empty(), "standing shapes show a neutral back, face-up ones the emblem%s" % ("" if bad_back.is_empty() else ": " + ", ".join(bad_back)))
	check(bad_roles.is_empty(), "every surface role has a material%s" % ("" if bad_roles.is_empty() else ": " + ", ".join(bad_roles)))
	check(too_big.is_empty(), "every shape fits its tile%s" % ("" if too_big.is_empty() else ": " + ", ".join(too_big)))
	check(outside.is_empty(), "every face sits on its model, inside the pick box%s" % ("" if outside.is_empty() else ": " + ", ".join(outside)))


## Real pieces in each shape: own pieces show their rank, the enemy's stay blank, and the shape
## swaps in place without leaving anything behind.
func _check_pieces() -> void:
	board.set_mode(Board3D.Mode.SPECTATE, Ranks.WHITE, false)
	board.sync_pieces([{"id": "w", "side": Ranks.WHITE, "x": 4, "y": 2, "rank": "G5"},
		{"id": "b", "side": Ranks.BLACK, "x": 4, "y": 5, "rank": null}])
	await frames(2)
	var mine: Piece3D = board.pieces["w"]
	var theirs: Piece3D = board.pieces["b"]
	var leaks: Array[String] = []
	var blank_own: Array[String] = []
	var growing: Array[String] = []
	var children := mine.find_children("*", "", true, false).size()
	for slug: String in CosmeticCatalog.slugs("shape"):
		for piece: Piece3D in [mine, theirs]:
			piece.set_shape(slug)
		await frames(1)
		var their_face: Node3D = theirs.get("_face")
		if theirs.rank != "" or their_face.get_children().any(func(c: Node) -> bool: return not c.is_queued_for_deletion()):
			leaks.append(slug)
		var my_face: Node3D = mine.get("_face")
		if my_face.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size() < 2:
			blank_own.append(slug)
		if mine.find_children("*", "", true, false).size() > children + 2:
			growing.append(slug)
	check(leaks.is_empty(), "enemy pieces never show a rank in any shape%s" % ("" if leaks.is_empty() else ": " + ", ".join(leaks)))
	check(blank_own.is_empty(), "own pieces show their rank badge and label in every shape%s" % ("" if blank_own.is_empty() else ": " + ", ".join(blank_own)))
	check(growing.is_empty(), "switching shapes leaves no extra nodes%s" % ("" if growing.is_empty() else ": " + ", ".join(growing)))
	for piece: Piece3D in [mine, theirs]:
		piece.set_shape(ChipShapes.DEFAULT)
