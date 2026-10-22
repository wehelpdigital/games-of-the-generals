extends SmokeTestBase
## Table decors and topper places, checked without pictures: every decor builds (shared meshes),
## loadout values are cleaned up, decors keep clear of each arena's props (and settle when a place
## clashes), the far side is mirrored, and toppers' rim places (older spot loadouts land where they
## stood, MIN_GAP apart, the nudge path round-trips).
##   godot --headless --path . res://tests/DecorTest.tscn


func _ready() -> void:
	seed(7)
	await boot()
	var game: Game3D = main.get_node("Game3D")
	_library()
	_values()
	_arenas(game)
	_mirrored(game)
	_toppers()
	finish()


func _library() -> void:
	var slugs: Array = DecorLibrary.STYLES.keys()
	check(slugs.size() >= 100, "at least 100 table decors (%d)" % slugs.size())
	var broken: Array = []
	var untagged: Array = []
	var parts := 0
	var started := Time.get_ticks_msec()
	for slug: String in slugs:
		var item: Dictionary = DecorLibrary.STYLES[slug]
		var tag := str(item.get("collection", item.get("season", "")))
		if not item.has_all(["name", "rarity", "r", "desc", "swatch"]) or (not Collections.exists(tag) and str(item.get("season", "")) == ""):
			untagged.append(slug)
		var toy := DecorLibrary.create(slug)
		var meshes := toy.find_children("*", "MeshInstance3D", true, false)
		if meshes.is_empty():
			broken.append(slug)
		parts += meshes.size()
		toy.free()
	check(broken.is_empty(), "every decor builds a model %s" % [broken])
	check(untagged.is_empty(), "every decor has a name, rarity, footprint, blurb, swatch and a collection or season %s" % [untagged])
	print("  %d decors, %d mesh parts, built in %d ms" % [slugs.size(), parts, Time.get_ticks_msec() - started])
	var a := DecorLibrary.create("decor_desk_lamp")
	var b := DecorLibrary.create("decor_desk_lamp")
	var ma := a.find_children("*", "MeshInstance3D", true, false)
	var mb := b.find_children("*", "MeshInstance3D", true, false)
	check(not ma.is_empty() and (ma[0] as MeshInstance3D).mesh == (mb[0] as MeshInstance3D).mesh, "two of the same decor share their meshes")
	a.free()
	b.free()
	check(CosmeticCatalog.slugs("decor").size() == slugs.size(), "the shop lists every decor")
	check(CosmeticCatalog.label("decor") == "Table Decors", "the shop calls them Table Decors")


func _values() -> void:
	var many: Array = []
	for slug: String in DecorLibrary.STYLES.keys().slice(0, 9):
		many.append({"slug": slug, "zone": "L", "u": 0.5, "v": 0.5})
	many.insert(1, {"slug": "decor_nope", "zone": "L", "u": 0.1, "v": 0.1})
	var clean: Array = DecorLibrary.sanitize({"items": many})["items"]
	check(clean.size() == DecorLibrary.MAX_ITEMS, "at most six decors, unknown ones dropped (%d)" % clean.size())
	check(clean[0]["zone"] == "L" and is_equal_approx(clean[0]["u"], 0.5), "the first keeps its place")
	check(_apart(clean, []), "decors asked for the same place spread out, GAP apart")
	var odd: Array = DecorLibrary.sanitize({"items": [{"slug": "decor_desk_lamp", "zone": "X", "u": 9, "v": -3}, {"slug": "decor_book_stack"}]})["items"]
	check(odd.size() == 2 and odd.all(func(i: Dictionary) -> bool: return i["zone"] in ["L", "R"] and i["u"] >= 0.0 and i["u"] <= 1.0),
		"a bad zone or no place gets a free place in a zone")
	check(DecorLibrary.sanitize(null)["items"].is_empty() and DecorLibrary.sanitize({"items": "x"})["items"].is_empty(), "junk values become no decors")
	var board_x := 5.54 + 0.6
	var outside := DecorLibrary.ZONES.values().all(func(r: Rect2) -> bool: return r.position.x >= board_x or r.end.x <= -board_x)
	check(outside, "the decor zones stay off the board and its toppers")
	var random: Array = DecorLibrary.random_config()["items"]
	check(random.size() >= 1 and random.size() <= 3 and _apart(random, []), "random decors: one to three, apart")


func _arenas(game: Game3D) -> void:
	var six: Array = []
	var picks := ["decor_desk_lamp", "decor_sari_sari", "decor_book_stack", "decor_potted_fern", "decor_globe", "decor_field_radio"]
	picks = picks.filter(DecorLibrary.exists)
	for slug: String in DecorLibrary.STYLES.keys():
		if picks.size() >= 6:
			break
		if not slug in picks:
			picks.append(slug)
	for i in 6:
		var at: Array = DecorLibrary.FIRST_PLACES[i]
		six.append({"slug": picks[i], "zone": at[0], "u": at[1], "v": at[2]})
	var fewest := 6
	var moved_total := 0
	var clash_free := true
	var with_props := 0
	for slug: String in ArenaLibrary.ARENAS.keys():
		game.arena.set_arena(slug)
		var keep: Array = game.arena.keep_out()
		if not keep.is_empty():
			with_props += 1
		var shown: Array = DecorLibrary.sanitize({"items": six}, keep)["items"]
		fewest = mini(fewest, shown.size())
		for i in shown.size():
			if shown[i]["u"] != six[i]["u"] or shown[i]["v"] != six[i]["v"]:
				moved_total += 1
		if not _apart(shown, keep):
			clash_free = false
			print("  clash in ", slug)
	check(clash_free, "in every arena (%d) decors keep clear of the props and each other" % ArenaLibrary.ARENAS.size())
	check(fewest == 6, "every arena has room for six decors (fewest %d)" % fewest)
	check(with_props > 0, "arenas report their props near the table (%d of %d)" % [with_props, ArenaLibrary.ARENAS.size()])
	print("  %d decor places settled elsewhere across the arenas" % moved_total)
	# A place right on a prop settles next to it.
	for slug: String in ArenaLibrary.ARENAS.keys():
		game.arena.set_arena(slug)
		var keep: Array = game.arena.keep_out()
		for box: Rect2 in keep:
			var c := box.get_center()
			if absf(c.x) > 7.0 and absf(c.x) < 10.5 and c.y > 1.5 and c.y < 8.0:
				var place := DecorLibrary.place_of(Vector3(c.x, 0, c.y))
				var shown: Array = DecorLibrary.sanitize({"items": [{"slug": "decor_desk_lamp", "zone": place[0], "u": place[1], "v": place[2]}]}, keep)["items"]
				var p := DecorLibrary.item_point(shown[0]) if not shown.is_empty() else Vector3.ZERO
				check(not shown.is_empty() and DecorLibrary.fits("decor_desk_lamp", p, [], keep) and Vector2(p.x, p.z).distance_to(c) < 4.0,
					"%s: a decor put on a prop stands beside it instead" % slug)
				game.arena.set_arena("classic")
				return
	print("  (no arena has a prop inside the decor zones)")
	game.arena.set_arena("classic")


func _mirrored(game: Game3D) -> void:
	var config := {"items": [{"slug": "decor_desk_lamp", "zone": "L", "u": 0.3, "v": 0.4}, {"slug": "decor_book_stack", "zone": "R", "u": 0.5, "v": 0.7}]}
	game.board.set_decors(Ranks.WHITE, config, [])
	game.board.set_decors(Ranks.BLACK, config, [])
	var white := game.board.decors_of(Ranks.WHITE)
	var black := game.board.decors_of(Ranks.BLACK)
	check(white != null and black != null and white.item_count() == 2 and black.item_count() == 2, "both sides show their decors")
	var w := white.to_global(white.item_position(0))
	var k := black.to_global(black.item_position(0))
	check(Vector2(w.x, w.z).distance_to(Vector2(-k.x, -k.z)) < 0.01, "the far side's decors are mirrored round the board")
	var keep := [Rect2(Vector2(-9.5, 2.0), Vector2(2.0, 2.0))]
	game.board.set_decors(Ranks.BLACK, {"items": [{"slug": "decor_desk_lamp", "zone": "R", "u": 0.6, "v": 0.2}]}, keep)
	var flipped: Array = black.keep_out()
	check(not flipped.is_empty() and (flipped[0] as Rect2).position.is_equal_approx(Vector2(7.5, -4.0)), "the far side checks the arena's props turned round too")
	game.board.set_decors(Ranks.WHITE, {}, [])
	game.board.set_decors(Ranks.BLACK, {}, [])


func _toppers() -> void:
	var legacy: Array = []
	for spot: String in ToppersLibrary.SPOT_ORDER:
		legacy.append({"slug": "topper_cactus", "spot": spot})
	var slots: Array = ToppersLibrary.sanitize({"slots": legacy})["slots"]
	var same := true
	for i in slots.size():
		var was: Vector3 = ToppersLibrary.SPOTS[ToppersLibrary.SPOT_ORDER[i]]
		if ToppersLibrary.slot_point(slots[i]).distance_to(Vector3(was.x, 0, was.z)) > 0.02:
			same = false
			print("  moved: ", ToppersLibrary.SPOT_ORDER[i], " ", slots[i])
	check(slots.size() == 9 and same, "older loadouts' nine spots load where they stood")
	var crowded: Array = []
	for i in 9:
		crowded.append({"slug": "topper_cactus", "zone": "L", "t": 0.5})
	slots = ToppersLibrary.sanitize({"slots": crowded})["slots"]
	var apart := true
	for i in slots.size():
		for j in range(i + 1, slots.size()):
			if ToppersLibrary.slot_point(slots[i]).distance_to(ToppersLibrary.slot_point(slots[j])) < ToppersLibrary.MIN_GAP - 0.01:
				apart = false
	check(slots.size() == 9 and apart, "nine toppers asked for one place spread along the rims, MIN_GAP apart")
	var round_trip := true
	for zone: String in ToppersLibrary.RIM_PATH:
		for t: float in [0.02, 0.3, 0.98]:  # Not the very ends: a corner's two ends share one distance.
			var back: Array = ToppersLibrary.from_path(ToppersLibrary.to_path(zone, t))
			if ToppersLibrary.rim_point(back[0], back[1]).distance_to(ToppersLibrary.rim_point(zone, t)) > 0.01:
				round_trip = false
	check(round_trip, "the nudge path round-trips every rim place")
	var odd: Array = ToppersLibrary.sanitize({"slots": [{"slug": "topper_cactus", "zone": "Q", "t": 3}, {"slug": "topper_teddy", "zone": "B", "t": 7}]})["slots"]
	check(odd.size() == 2 and odd[1]["zone"] == "B" and odd[1]["t"] == 1.0, "a place past a rim's end is pulled back onto it")


## No decor overlaps another (GAP) or a keep-out rect, and all stand in their zones.
func _apart(items: Array, keep: Array) -> bool:
	for i in items.size():
		var others := items.duplicate()
		others.remove_at(i)
		if not DecorLibrary.fits(str(items[i]["slug"]), DecorLibrary.item_point(items[i]), others, keep):
			return false
	return true
