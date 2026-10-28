class_name WorldArenas
extends RefCounted
## The World Cultures arenas (WorldCultures): the world round the board for each country, built
## into the Arena3D that asks (Arena3D.set_arena calls build() for the slugs here). They use the
## arena's own merging helpers (_toon, _glow, _put...), so a whole world is still a few draw calls,
## and the same rules: props stay outside the board (radius 6.7) and low near it, tall ones out of
## the camera's way in front of white's side (_in_front), table-decor zones clear (_off_tables).
## Catalogue entries are in ArenaLibrary; one recipe per arena below, named after its slug.

const GROUND_Y := Arena3D.GROUND_Y

## slug -> recipe (a static function here).
const RECIPES := {
	"temple_hill": "_temple_hill",
	"carnaval_coast": "_carnaval_coast",
	"onion_dome_square": "_onion_dome_square",
	"kampung_river": "_kampung_river",
	"island_gates": "_island_gates",
	"palace_courtyard": "_palace_courtyard",
	"hacienda_fiesta": "_hacienda_fiesta",
	"hanok_palace": "_hanok_palace",
	"golden_spires": "_golden_spires",
	"lantern_river": "_lantern_river",
	"moon_gate_garden": "_moon_gate_garden",
	"canal_piazza": "_canal_piazza",
	"cafe_lavender": "_cafe_lavender",
	"azulejo_patio": "_azulejo_patio",
	"village_green": "_village_green",
	"timber_square": "_timber_square",
	"windmill_canal": "_windmill_canal",
	"emerald_hills": "_emerald_hills",
	"balloon_valley": "_balloon_valley",
	"andean_terraces": "_andean_terraces",
	"tango_harbour": "_tango_harbour",
	"county_fair": "_county_fair",
	"maple_lake": "_maple_lake",
	"pastel_bay": "_pastel_bay",
	"outback_station": "_outback_station",
	"geyser_valley": "_geyser_valley",
	"island_lagoon": "_island_lagoon",
	"riad_courtyard": "_riad_courtyard",
	"safari_camp": "_safari_camp",
	"market_street": "_market_street",
	"winelands_farm": "_winelands_farm",
	"canoe_beach": "_canoe_beach",
	"highland_village": "_highland_village",
	"baobab_avenue": "_baobab_avenue",
	"dhow_creek": "_dhow_creek",
}


static func has(slug: String) -> bool:
	return RECIPES.has(slug)


static func build(a: Arena3D, slug: String) -> void:
	Callable(WorldArenas, str(RECIPES[slug])).call(a)


# --- Shared builders ------------------------------------------------------------------------------

## A lighter sphere than Arena3D._sphere for the many round things (blossom, leaves, rocks, hills):
## at toon shading the difference doesn't show, and the arena stays cheap on phones.
static func ball(radius := 1.0) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 10
	m.rings = 6
	return m


## A roof with sweeping eaves, flat-shaded: rectangular rings from the eave (y 0) up to the top.
## `rings` are [inset, height] steps above the eave; the half sizes shrink by the inset (the short
## side runs out first, so a long roof ends in a ridge). The eave's corners curl up by `curl` and
## reach out a little, like a temple roof's.
static func roof(hx: float, hz: float, rings: Array, curl := 0.0, lift := 0.0) -> ArrayMesh:
	var levels: Array = []
	var steps: Array = [[0.0, 0.0]] + rings
	for k in steps.size():
		var inset: float = steps[k][0]
		var y: float = steps[k][1] + lift
		var x := maxf(hx - inset, 0.0)
		var z := maxf(hz - inset, 0.0)
		var c := curl if k == 0 else (curl * 0.25 if k == 1 else 0.0)
		var reach := c * 0.5
		levels.append([Vector3(x + reach, y + c, z + reach), Vector3(0, y, z), Vector3(-x - reach, y + c, z + reach), Vector3(-x, y, 0),
			Vector3(-x - reach, y + c, -z - reach), Vector3(0, y, -z), Vector3(x + reach, y + c, -z - reach), Vector3(x, y, 0)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in levels.size() - 1:
		var lo: Array = levels[k]
		var hi: Array = levels[k + 1]
		for i in 8:
			var j := (i + 1) % 8
			_tri(st, lo[i], lo[j], hi[j])
			_tri(st, lo[i], hi[j], hi[i])
	var top: Array = levels[levels.size() - 1]
	var top_y: float = steps[steps.size() - 1][1] + lift
	if (top[7] as Vector3).x > 0.01 and (top[1] as Vector3).z > 0.01:
		for i in 8:
			ShapeKit._face(st, [Vector3(0, top_y, 0), top[i], top[(i + 1) % 8]], Vector3.UP)
	var eave: Array = levels[0]
	for i in 8:
		ShapeKit._face(st, [Vector3(0, lift, 0), eave[(i + 1) % 8], eave[i]], Vector3.DOWN)
	return st.commit()


## roof() as a ShapeKit mesh maker for toys (toppers, decors, finales): the outline copy grows out
## and down by `grow`.
static func roof_maker(hx: float, hz: float, rings: Array, curl := 0.0) -> Callable:
	return func(grow: float) -> Mesh:
		var grown: Array = rings.map(func(r: Array) -> Array: return [r[0], r[1] + grow * 2.0])
		return roof(hx + grow * 1.3, hz + grow * 1.3, grown, curl, -grow)


## A flat triangle facing away from the roof's axis (skipped when it has no area).
static func _tri(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3) -> void:
	var n := (p1 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-8:
		return
	n = n.normalized()
	var mid := (p0 + p1 + p2) / 3.0
	var away := Vector3(mid.x, 0.0, mid.z)
	if n.dot(away + Vector3.UP * 0.2) < 0.0:
		n = -n
	ShapeKit._face(st, [p0, p1, p2], n)


## A shrine gate: two tapered pillars on black feet, a tie beam, a strut with a plaque and a top
## beam whose ends sweep up, black on top. `h` is the pillar height; it faces along `yaw`.
static func torii(a: Arena3D, at: Vector3, yaw: float, h: float, red: String, black: String, plaque := "") -> void:
	var s := Vector3(cos(yaw), 0, -sin(yaw))
	var w := h * 0.46  # Half the span between the pillars.
	var r := h * 0.055
	for side: float in [-1.0, 1.0]:
		var foot := at + s * side * w
		a._put(red, a._cyl(r * 0.92, r, h, 10), foot + Vector3(0, GROUND_Y + h * 0.5, 0))
		a._put(black, a._cyl(r * 1.25, r * 1.3, h * 0.08, 10), foot + Vector3(0, GROUND_Y + h * 0.04, 0))
	var y := GROUND_Y + h
	a._put(red, a._box(Vector3(w * 2.5, h * 0.06, r * 1.4)), at + Vector3(0, y - h * 0.22, 0), yaw)  # Tie beam.
	a._put(red, a._box(Vector3(w * 2.6, h * 0.07, r * 1.9)), at + Vector3(0, y + h * 0.02, 0), yaw)
	var top := y + h * 0.1
	var mid_len := w * 2.0
	a._put(red, a._box(Vector3(mid_len, h * 0.06, r * 2.2)), at + Vector3(0, top, 0), yaw)
	a._put(black, a._box(Vector3(mid_len, h * 0.05, r * 2.4)), at + Vector3(0, top + h * 0.055, 0), yaw)
	for side: float in [-1.0, 1.0]:
		var tilt := Vector3(0, 0, side * 0.16)
		var end := at + s * side * (w + h * 0.16) + Vector3(0, top + h * 0.03, 0)
		a._put(red, a._box(Vector3(h * 0.36, h * 0.06, r * 2.2)), end, yaw, Vector3.ONE, tilt)
		a._put(black, a._box(Vector3(h * 0.38, h * 0.05, r * 2.4)), end + Vector3(0, h * 0.055, 0) + s * side * h * 0.008, yaw, Vector3.ONE, tilt)
	a._put(red, a._box(Vector3(h * 0.07, h * 0.2, r * 1.2)), at + Vector3(0, y - h * 0.1, 0), yaw)
	if plaque != "":
		a._put(plaque, a._box(Vector3(h * 0.13, h * 0.16, r * 1.5)), at + Vector3(0, y - h * 0.09, 0), yaw)


## A stone lantern: a wide foot, a post, a ledge, a glowing fire box, a six-sided roof with turned-up
## corners and a little jewel on top. `s` scales it (1 is about 2.6 tall).
static func stone_lantern(a: Arena3D, at: Vector3, s: float, stone: String, lamp: String) -> void:
	var b := at + Vector3(0, GROUND_Y, 0)
	a._put(stone, a._cyl(0.55 * s, 0.7 * s, 0.3 * s, 6), b + Vector3(0, 0.15 * s, 0))
	a._put(stone, a._cyl(0.17 * s, 0.2 * s, 0.9 * s, 8), b + Vector3(0, 0.75 * s, 0))
	a._put(stone, a._cyl(0.55 * s, 0.4 * s, 0.22 * s, 6), b + Vector3(0, 1.3 * s, 0))
	a._put(lamp, a._cyl(0.36 * s, 0.36 * s, 0.5 * s, 6), b + Vector3(0, 1.66 * s, 0))
	a._put(stone, a._cyl(0.0, 0.78 * s, 0.42 * s, 6), b + Vector3(0, 2.12 * s, 0))
	for k in 6:
		var ang := TAU * k / 6.0
		var out := Vector3(cos(ang), 0, sin(ang))
		a._put_along(stone, a._cyl(0.0, 0.08 * s, 0.24 * s, 4), b + out * 0.74 * s + Vector3(0, 1.98 * s, 0), out, 1.0)
	a._put(stone, a._sphere(0.13 * s), b + Vector3(0, 2.42 * s, 0))
	a._put(stone, a._cyl(0.0, 0.08 * s, 0.22 * s, 6), b + Vector3(0, 2.6 * s, 0))


## A cherry tree in bloom: a crooked trunk, two branches and round clouds of blossom.
static func cherry_tree(a: Arena3D, at: Vector3, s: float, trunk: String, blooms: Array) -> void:
	var rng := a._rng
	var lean := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)) * s
	var base := at + Vector3(0, GROUND_Y, 0)
	var fork := base + Vector3(0, 2.2 * s, 0) + lean
	a._put(trunk, a._tube([base, base + Vector3(0, 1.1 * s, 0) + lean * 0.3, fork], 0.32 * s, 6, 0.7), Vector3.ZERO)
	var tips: Array = [fork + Vector3(0, 1.4 * s, 0)]
	for k in 3:
		var ang := rng.randf() * TAU
		var dir := Vector3(cos(ang), 0, sin(ang))
		var tip := fork + dir * rng.randf_range(1.4, 2.0) * s + Vector3(0, rng.randf_range(0.6, 1.2) * s, 0)
		a._put(trunk, a._tube([fork, fork.lerp(tip, 0.5) + Vector3(0, 0.3 * s, 0), tip], 0.17 * s, 5, 0.5), Vector3.ZERO)
		tips.append(tip)
	for k in tips.size():
		var tip: Vector3 = tips[k]
		for n in 2:
			var off := Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.2, 0.5), rng.randf_range(-0.7, 0.7)) * s
			a._put(blooms[(k + n) % blooms.size()], ball(), tip + off, 0.0, Vector3(1.25, 0.95, 1.25) * s * rng.randf_range(0.85, 1.15))


## A garden pine pruned into cloud pads on a twisting trunk.
static func garden_pine(a: Arena3D, at: Vector3, s: float, trunk: String, pads: Array) -> void:
	var rng := a._rng
	var base := at + Vector3(0, GROUND_Y, 0)
	var pts: Array = [base]
	var p := base
	for k in 4:
		p += Vector3(rng.randf_range(-0.6, 0.6), 1.0, rng.randf_range(-0.6, 0.6)) * s
		pts.append(p)
	a._put(trunk, a._tube(pts, 0.28 * s, 6, 0.55), Vector3.ZERO)
	for k in range(1, pts.size()):
		var c: Vector3 = pts[k]
		var ang := rng.randf() * TAU
		var arm := Vector3(cos(ang), 0, sin(ang)) * (1.3 - k * 0.2) * s
		var pad := c + arm + Vector3(0, 0.3 * s, 0)
		a._put(trunk, a._tube([c, pad - Vector3(0, 0.1, 0)], 0.1 * s, 4, 0.6), Vector3.ZERO)
		a._put(pads[k % pads.size()], ball(), pad, rng.randf() * TAU, Vector3(1.5 - k * 0.15, 0.5, 1.2 - k * 0.1) * s)
	a._put(pads[0], ball(), p + Vector3(0, 0.4 * s, 0), 0.0, Vector3(1.0, 0.55, 1.0) * s)


## Misty hills far off, all round (or only behind, `behind`).
static func far_hills(a: Arena3D, keys: Array, count: int, r_min: float, r_max: float, h_min: float, h_max: float, behind := false) -> void:
	var rng := a._rng
	for k in count:
		var ang := (PI + PI * (k + 0.5) / count) if behind else TAU * (k + rng.randf_range(-0.3, 0.3)) / count
		var r := rng.randf_range(r_min, r_max)
		var at := Vector3(cos(ang) * r, 0, sin(ang) * r)
		var h := rng.randf_range(h_min, h_max)
		a._put(keys[k % keys.size()], ball(), at + Vector3(0, GROUND_Y, 0), rng.randf() * TAU, Vector3(h * 1.6, h, h * 1.3))


# --- Temple Hill (Japan) --------------------------------------------------------------------------

static func _temple_hill(a: Arena3D) -> void:
	# A temple and shrine on a spring hillside: a raked-gravel court round the table, a path of
	# stepping stones and stone lanterns through a great vermilion gate to the main hall, a
	# five-storey pagoda, a tunnel of small gates, a koi pond under an arched bridge, cherry trees
	# in bloom, garden pines and misty mountains.
	var red := a._toon("th_red", Color("e0442e"), 0.06)
	var black := a._toon("th_black", Color("2b2326"), 0.05)
	var wood := a._toon("th_wood", Color("6a3a24"), 0.05)
	var white := a._toon("th_white", Color("f6efe2"), 0.05)
	var tile := a._toon("th_tile", Color("4a4e5e"), 0.07)
	var tile_hi := a._toon("th_tile_hi", Color("6a7088"), 0.05)
	var gold := a._toon("th_gold", Color("e8b43a"), 0.04)
	var stone := a._toon("th_stone", Color("bdb8ae"), 0.05)
	var stone_dk := a._toon("th_stone_dk", Color("8e8a82"), 0.05)
	var lamp := a._glow("th_lamp", Color("ffd890"), 1.5)
	var paper := a._glow("th_chochin", Color("ff6a4a"), 1.5)
	# The court of raked gravel round the table, combed in rings.
	var gravel := a._toon("th_gravel", Color("c9bc9f"), 0.0)
	var raked := a._toon("th_raked", Color("b0a283"), 0.0)
	a._put(gravel, a._cyl(10.8, 10.8, 0.03, 40), Vector3(0, GROUND_Y + 0.015, 0))
	for k in 5:
		var r := 7.3 + k * 0.8
		var ring := TorusMesh.new()
		ring.inner_radius = r - 0.07
		ring.outer_radius = r + 0.07
		ring.rings = 48
		ring.ring_segments = 4
		a._put(raked, ring, Vector3(0, GROUND_Y + 0.036, 0), 0.0, Vector3(1.0, 0.1, 1.0))
	# Stepping stones out to the great gate and up to the hall.
	for k in 15:
		var z := -12.8 - k * 1.9
		a._put(stone, a._cyl(0.75, 0.8, 0.12, 8), Vector3(a._rng.randf_range(-0.3, 0.3), GROUND_Y + 0.06, z), a._rng.randf())
	# The great gate, framing the hall.
	torii(a, Vector3(0, 0, -17.0), 0.0, 8.0, red, black, a._toon("th_plaque", Color("1d1a22"), 0.03))
	# Lanterns along the approach.
	for z: float in [-15.5, -21.0, -26.5, -32.0]:
		for x: float in [-3.4, 3.4]:
			stone_lantern(a, Vector3(x, 0, z), 1.0, stone, lamp)
	# The main hall on its stone platform: white walls between vermilion pillars, wooden doors, a
	# great tiled roof with a gold ridge and red paper lanterns under the eaves.
	var hall := Vector3(0, 0, -44.0)
	a._put(stone_dk, a._box(Vector3(21.0, 2.4, 13.0)), hall + Vector3(0, GROUND_Y + 1.2, 0))
	for k in 7:
		a._put(stone, a._box(Vector3(6.0, 0.35, 0.8)), hall + Vector3(0, GROUND_Y + 0.17 + k * 0.35, 6.9 + (6 - k) * 0.8))
	a._put(white, a._box(Vector3(15.0, 5.6, 8.0)), hall + Vector3(0, GROUND_Y + 5.2, 0))
	for k in 8:
		var x := -7.2 + k * (14.4 / 7.0)
		a._put(red, a._cyl(0.32, 0.34, 5.8, 8), hall + Vector3(x, GROUND_Y + 5.3, 4.1))
		if k < 7:
			a._put(wood if k % 2 == 0 else red, a._box(Vector3(1.4, 3.6, 0.12)), hall + Vector3(x + 1.03, GROUND_Y + 4.2, 4.02))
	a._put(red, a._box(Vector3(15.6, 0.5, 0.5)), hall + Vector3(0, GROUND_Y + 7.9, 4.1))
	a._put(red, a._box(Vector3(15.6, 0.35, 0.4)), hall + Vector3(0, GROUND_Y + 6.4, 4.15))
	a._put(tile, roof(11.0, 7.6, [[0.9, 0.55], [2.4, 1.7], [4.2, 3.4], [6.2, 5.0], [7.6, 5.7]], 0.9), hall + Vector3(0, GROUND_Y + 8.2, 0))
	a._put(tile_hi, a._box(Vector3(7.6, 0.5, 0.7)), hall + Vector3(0, GROUND_Y + 14.0, 0))
	for x: float in [-3.9, 3.9]:
		a._put(gold, a._cyl(0.0, 0.45, 1.2, 6), hall + Vector3(x, GROUND_Y + 14.6, 0), 0.0, Vector3.ONE, Vector3(0, 0, x * -0.05))
	for x: float in [-3.4, 3.4]:
		var at := hall + Vector3(x, GROUND_Y + 7.0, 5.4)
		a._put(paper, a._capsule(0.7, 1.9), at)
		a._put(black, a._cyl(0.45, 0.45, 0.16, 10), at + Vector3(0, 0.95, 0))
		a._put(black, a._cyl(0.45, 0.45, 0.16, 10), at + Vector3(0, -0.95, 0))
	# The five-storey pagoda, up the hill on the left.
	var pagoda := Vector3(-19.0, 0, -31.0)
	a._put(stone_dk, a._box(Vector3(7.0, 1.0, 7.0)), pagoda + Vector3(0, GROUND_Y + 0.5, 0))
	var y := GROUND_Y + 1.0
	for k in 5:
		var w := 4.4 - k * 0.42
		var h := 2.5 - k * 0.12
		a._put(red, a._box(Vector3(w, h, w)), pagoda + Vector3(0, y + h * 0.5, 0))
		a._put(white, a._box(Vector3(w * 0.5, h * 0.55, w + 0.04)), pagoda + Vector3(0, y + h * 0.45, 0))
		a._put(white, a._box(Vector3(w + 0.04, h * 0.55, w * 0.5)), pagoda + Vector3(0, y + h * 0.45, 0))
		y += h
		var reach := w * 0.5 + 1.7 - k * 0.12
		a._put(tile, roof(reach, reach, [[0.45, 0.32], [1.1, 0.72], [reach - w * 0.32, 1.1]], 0.55), pagoda + Vector3(0, y, 0))
		y += 1.1
	a._put(gold, a._cyl(0.12, 0.16, 5.2, 6), pagoda + Vector3(0, y + 2.6, 0))
	for k in 9:
		a._put(gold, a._torus(0.16, 0.42, 12), pagoda + Vector3(0, y + 1.0 + k * 0.4, 0))
	a._put(gold, a._sphere(0.35), pagoda + Vector3(0, y + 5.4, 0))
	# A tunnel of small gates climbing the hill on the right.
	for k in 9:
		var t := k / 8.0
		var at := Vector3(lerpf(12.0, 22.0, t), 0, lerpf(-14.0, -38.0, t))
		torii(a, at, atan2(10.0, -24.0), 4.2, red, black)
	# The koi pond with its arched bridge, on the right of the court.
	var pond := Vector3(20.0, 0, -3.0)
	var water := a._toon("th_water", Color("4fb6c4"), 0.0)
	var water_hi := a._toon("th_water_hi", Color("8ad8de"), 0.0)
	a._put(stone_dk, a._cyl(6.4, 6.6, 0.1, 28), pond + Vector3(0, GROUND_Y + 0.03, 0), 0.0, Vector3(1.0, 1.0, 0.75))
	a._put(water, a._cyl(6.0, 6.0, 0.1, 28), pond + Vector3(0, GROUND_Y + 0.06, 0), 0.0, Vector3(1.0, 1.0, 0.75))
	for k in 4:
		a._put(water_hi, a._torus(1.2 + k * 1.1, 1.3 + k * 1.1, 24), pond + Vector3(-1.0, GROUND_Y + 0.12, 0.5), 0.0, Vector3(1.0, 0.15, 0.75))
	for k in 16:
		var ang := TAU * k / 16.0
		a._put(stone if k % 3 else stone_dk, ball(), pond + Vector3(cos(ang) * 6.3, GROUND_Y + 0.1, sin(ang) * 4.75),
			a._rng.randf() * TAU, a._vary(0.7, 0.4, 0.6))
	var koi_looks := [["ff7a2a", "fff4ec"], ["fff4ec", "e8402a"], ["ffcf3f", "ff8a2a"], ["ff6a2a", "2b2326"]]
	for k in 9:
		var look: Array = koi_looks[k % koi_looks.size()]
		var at := pond + Vector3(a._rng.randf_range(-4.5, 4.5), GROUND_Y + 0.13, a._rng.randf_range(-3.0, 3.0))
		var yaw := a._rng.randf() * TAU
		a._put(a._toon("th_koi_%d" % (k % 4), Color(look[0]), 0.0), a._capsule(0.2, 1.1), at, yaw, Vector3(1.0, 0.45, 1.0), Vector3(PI / 2.0, 0, 0))
		a._put(a._toon("th_koi_spot_%d" % (k % 4), Color(look[1]), 0.0), a._sphere(0.14), at + Vector3(sin(yaw), 0.05, cos(yaw)) * 0.15, yaw, Vector3(1.0, 0.5, 1.4))
	var pad := a._toon("th_lily", Color("5aa84a"), 0.0)
	for k in 7:
		a._put(pad, a._cyl(0.5, 0.5, 0.04, 10), pond + Vector3(a._rng.randf_range(-5.0, 5.0), GROUND_Y + 0.12, a._rng.randf_range(-3.5, 3.5)))
	# The drum bridge: a high arch of vermilion rails over plank decking.
	var span := 7.0
	var arch: Array = []
	for k in 13:
		var t := k / 12.0
		arch.append(pond + Vector3(-span + t * span * 2.0, GROUND_Y + 0.3 + 2.4 * sin(PI * t), 0.0))
	for k in 12:
		var p0: Vector3 = arch[k]
		var p1: Vector3 = arch[k + 1]
		var mid := (p0 + p1) * 0.5
		var tilt := atan2(p1.y - p0.y, p1.x - p0.x)
		a._put(wood, a._box(Vector3(p0.distance_to(p1) + 0.05, 0.16, 2.0)), mid, 0.0, Vector3.ONE, Vector3(0, 0, tilt))
	for side: float in [-1.0, 1.0]:
		var rail: Array = arch.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0.95, side * 0.95))
		a._put(red, a._tube(rail, 0.09, 5), Vector3.ZERO)
		for k in range(0, 13, 2):
			var p: Vector3 = arch[k]
			a._put(red, a._cyl(0.09, 0.09, 1.0, 5), p + Vector3(0, 0.5, side * 0.95))
		a._put(gold, a._sphere(0.18), (arch[0] as Vector3) + Vector3(0, 1.1, side * 0.95))
		a._put(gold, a._sphere(0.18), (arch[12] as Vector3) + Vector3(0, 1.1, side * 0.95))
	stone_lantern(a, pond + Vector3(-7.4, 0, 3.4), 0.9, stone, lamp)
	stone_lantern(a, pond + Vector3(5.8, 0, -5.4), 1.1, stone, lamp)
	# A little side shrine on the left with its own gate and lanterns.
	var shrine := Vector3(-21.0, 0, -9.0)
	var face := atan2(-shrine.x, -shrine.z)
	a._put(stone_dk, a._box(Vector3(6.0, 0.8, 5.0)), shrine + Vector3(0, GROUND_Y + 0.4, 0), face)
	a._put(white, a._box(Vector3(4.4, 3.0, 3.6)), shrine + Vector3(0, GROUND_Y + 2.3, 0), face)
	var front := Vector3(sin(face), 0, cos(face))
	for k in 4:
		var side := Vector3(cos(face), 0, -sin(face))
		a._put(red, a._cyl(0.2, 0.22, 3.2, 8), shrine + front * 1.9 + side * (-1.95 + k * 1.3) + Vector3(0, GROUND_Y + 2.4, 0))
	a._put(tile, roof(3.4, 2.9, [[0.6, 0.45], [1.6, 1.3], [2.9, 2.2]], 0.6), shrine + Vector3(0, GROUND_Y + 3.9, 0), face)
	torii(a, shrine + front * 5.2, face, 3.6, red, black)
	# Cherry trees round the hillside, garden pines by the pond and the hall.
	var trunk := a._toon("th_trunk", Color("5a3a30"), 0.05)
	var blooms := [a._toon("th_bloom_a", Color("ffc2da"), 0.07), a._toon("th_bloom_b", Color("ff9cc2"), 0.07), a._toon("th_bloom_c", Color("fff0f5"), 0.07)]
	var trees := [Vector3(-12.0, 0, -22.0), Vector3(-26.0, 0, -19.0), Vector3(-15.5, 0, -12.5), Vector3(-30.0, 0, -36.0), Vector3(11.5, 0, -27.0),
		Vector3(27.0, 0, -18.0), Vector3(-9.0, 0, -36.0), Vector3(9.5, 0, -38.0), Vector3(30.0, 0, 6.0), Vector3(-28.0, 0, 4.0),
		Vector3(-17.0, 0, 13.0), Vector3(18.0, 0, 14.0), Vector3(-34.0, 0, -6.0), Vector3(34.0, 0, -32.0)]
	for at: Vector3 in trees:
		cherry_tree(a, at, a._rng.randf_range(1.0, 1.35), trunk, blooms)
	var pine := a._toon("th_pine", Color("2f6a46"), 0.06)
	var pine_hi := a._toon("th_pine_hi", Color("4a8a5a"), 0.05)
	for at: Vector3 in [Vector3(13.5, 0, -11.5), Vector3(27.5, 0, 2.5), Vector3(-14.0, 0, -39.0), Vector3(14.5, 0, -44.0), Vector3(-24.0, 0, -27.0)]:
		garden_pine(a, at, a._rng.randf_range(0.9, 1.2), trunk, [pine, pine_hi])
	# Low clipped azaleas along the court's edge.
	var azalea := [a._toon("th_azalea", Color("e85a8a"), 0.05), a._toon("th_hedge", Color("4f9a4a"), 0.05)]
	for at in a._arc_ring(16, 12.0, 13.4, 0.0, TAU):
		if not a._in_front(at) and not (absf(at.x) < 3.0 and at.z < 0.0):
			a._put(azalea[a._rng.randi() % 2], ball(), at + Vector3(0, GROUND_Y + 0.2, 0), 0.0, a._vary(1.0, 0.6, 0.9))
	# Green hills close behind, misty mountains far away.
	var hill := [a._toon("th_hill_a", Color("7ab866"), 0.0), a._toon("th_hill_b", Color("6aa85e"), 0.0)]
	far_hills(a, hill, 7, 52.0, 62.0, 7.0, 11.0, true)
	var far := [a._toon("th_mount_a", Color("9ab8c8"), 0.0), a._toon("th_mount_b", Color("aac4d4"), 0.0)]
	for k in 6:
		var ang := PI * 1.08 + k * PI * 0.17
		var at := Vector3(cos(ang), 0, sin(ang)) * a._rng.randf_range(95.0, 120.0)
		a._put(far[k % 2], a._cyl(0.0, 34.0, 30.0, 7), at + Vector3(0, GROUND_Y + 15.0, 0), a._rng.randf() * TAU)


## A carnival float facing the table: a sequinned skirt on wheels, a deck, a great fan of plumes
## at the back, a golden sun and a feathered mask at the front. `colors` is [skirt, trim, plumes...].
static func carnival_float(a: Arena3D, at: Vector3, s: float, colors: Array, gold: String, dark: String) -> void:
	var yaw := atan2(-at.x, -at.z)
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var base := at + Vector3(0, GROUND_Y, 0)
	for x: float in [-2.6, 2.6]:
		for z: float in [-1.6, 1.6]:
			a._put(dark, a._cyl(0.55 * s, 0.55 * s, 0.4 * s, 10), base + side * x * s + f * z * s + Vector3(0, 0.55 * s, 0), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	a._put(colors[0], a._box(Vector3(6.6, 1.4, 4.4) * s), base + Vector3(0, 1.3 * s, 0), yaw)
	for k in 9:
		var x := -3.0 + k * 0.75
		a._put(colors[1] if k % 2 == 0 else gold, a._bead(0.22 * s), base + side * x * s + f * 2.25 * s + Vector3(0, 1.6 * s, 0))
	a._put(colors[1], a._box(Vector3(6.9, 0.3, 4.7) * s), base + Vector3(0, 2.1 * s, 0), yaw)
	# The fan of plumes behind.
	var plumes: Array = colors.slice(2)
	var hub := base - f * 1.4 * s + Vector3(0, 2.6 * s, 0)
	for k in 13:
		var ang := lerpf(-1.25, 1.25, k / 12.0)
		var dir := (side * sin(ang) + Vector3.UP * cos(ang)).normalized()
		var plume: String = plumes[k % plumes.size()]
		a._append(plume, ball(), Transform3D(Basis.looking_at(-f, dir) * Basis.from_scale(Vector3(0.55, 3.0, 0.18) * s), hub + dir * 3.1 * s))
		a._put(gold, ball(0.28 * s), hub + dir * 5.9 * s)
	# A golden sun in the middle of the fan.
	var sun := hub + f * 0.3 * s + Vector3(0, 0.4 * s, 0)
	a._put(gold, a._cyl(1.3 * s, 1.3 * s, 0.3 * s, 16), sun, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for k in 12:
		var ang := TAU * k / 12.0
		var dir := side * cos(ang) + Vector3.UP * sin(ang)
		a._append(gold, a._cyl(0.0, 0.3 * s, 0.9 * s, 4), Transform3D(Basis.looking_at(-f, dir), sun + dir * 1.75 * s))
	# A feathered mask at the front.
	var mask := base + f * 1.2 * s + Vector3(0, 3.4 * s, 0)
	a._put(colors[1], a._box(Vector3(2.6, 0.9, 0.3) * s), mask, yaw)
	for x: float in [-0.65, 0.65]:
		a._put(dark, a._sphere(0.28 * s), mask + side * x * s + f * 0.12 * s, 0.0, Vector3(1.3, 0.8, 0.5))
	for k in 5:
		var ang := lerpf(-0.7, 0.7, k / 4.0)
		var dir := (side * sin(ang) + Vector3.UP * cos(ang)).normalized()
		a._append(plumes[(k + 1) % plumes.size()], ball(), Transform3D(Basis.looking_at(-f, dir) * Basis.from_scale(Vector3(0.3, 1.3, 0.12) * s), mask + side * 1.0 * s + dir * 1.2 * s))


# --- Carnaval Coast (Brazil) ----------------------------------------------------------------------

static func _carnaval_coast(a: Arena3D) -> void:
	# A beach promenade on carnival day: the table stands on a wave-mosaic pavement by a turquoise
	# bay, rounded granite peaks rise out of the sea, palms and striped umbrellas line the sand,
	# two plumed carnival floats wait to parade, pastel old-town houses watch from the sides and
	# strings of little flags cross the sky.
	var white := a._toon("cc_stone_w", Color("f4f0e6"), 0.0)
	var black := a._toon("cc_stone_b", Color("2a2a30"), 0.0)
	var gold := a._toon("cc_gold", Color("ffcf1f"), 0.05)
	var dark := a._toon("cc_dark", Color("2a2240"), 0.05)
	# The promenade: white stone with black waves combed across it.
	a._put(white, a._cyl(11.0, 11.0, 0.03, 40), Vector3(0, GROUND_Y + 0.015, 0))
	for k in 8:
		var z := -9.45 + k * 2.7
		var half := sqrt(maxf(0.0, 10.6 * 10.6 - z * z)) - 0.4
		var pts: Array = []
		for i in 25:
			var x := lerpf(-half, half, i / 24.0)
			pts.append(Vector3(x, 0.0, z + 0.9 * sin(x * 0.55)))
		a._put(black, a._tube(pts, 0.45, 4), Vector3(0, GROUND_Y + 0.034, 0), 0.0, Vector3(1.0, 0.012, 1.0))
	# The bay: turquoise water from the shore out to the horizon, a fringe of foam, little waves.
	var sea := a._toon("cc_sea", Color("2fb8c8"), 0.0)
	var sea_far := a._toon("cc_sea_far", Color("2a98c0"), 0.0)
	var foam := a._toon("cc_foam", Color("f6fdff"), 0.0)
	a._put(sea, a._box(Vector3(240.0, 0.1, 60.0)), Vector3(0, GROUND_Y + 0.06, -56.0))
	a._put(sea_far, a._box(Vector3(240.0, 0.1, 90.0)), Vector3(0, GROUND_Y + 0.05, -131.0))
	var shore: Array = []
	for i in 31:
		var x := lerpf(-70.0, 70.0, i / 30.0)
		shore.append(Vector3(x, 0.0, -26.0 + 0.8 * sin(x * 0.2)))
	a._put(foam, a._tube(shore, 0.5, 4), Vector3(0, GROUND_Y + 0.12, 0), 0.0, Vector3(1.0, 0.25, 1.0))
	for k in 14:
		var at := Vector3(a._rng.randf_range(-60.0, 60.0), GROUND_Y + 0.13, a._rng.randf_range(-34.0, -70.0))
		a._put(foam, a._box(Vector3(a._rng.randf_range(2.0, 5.0), 0.04, 0.3)), at)
	# Granite peaks rising from the sea, green at their feet, and forested hills round the bay.
	var granite := a._toon("cc_granite", Color("9a8e7e"), 0.08)
	var granite_hi := a._toon("cc_granite_hi", Color("b4a894"), 0.06)
	var forest := [a._toon("cc_forest_a", Color("3f9a4a"), 0.06), a._toon("cc_forest_b", Color("2f8040"), 0.06)]
	var dome := PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.99, 0.25), Vector2(0.93, 0.55), Vector2(0.78, 0.8), Vector2(0.52, 0.96), Vector2(0.0, 1.03)])
	for peak: Array in [[Vector3(-34.0, 0, -84.0), 13.0, 36.0], [Vector3(-17.0, 0, -78.0), 8.0, 17.0], [Vector3(30.0, 0, -96.0), 11.0, 22.0], [Vector3(46.0, 0, -88.0), 7.0, 12.0]]:
		var at: Vector3 = peak[0]
		var r: float = peak[1]
		var h: float = peak[2]
		a._put(granite, a._lathe(dome, 12), at + Vector3(0, GROUND_Y, 0), 0.0, Vector3(r, h, r * 0.9))
		a._put(granite_hi, a._lathe(dome, 12), at + Vector3(r * 0.25, GROUND_Y + h * 0.2, r * 0.35), 0.0, Vector3(r * 0.55, h * 0.7, r * 0.5))
		for k in 6:
			var ang := TAU * k / 6.0
			a._put(forest[k % 2], ball(), at + Vector3(cos(ang) * r * 0.95, GROUND_Y, sin(ang) * r * 0.85), 0.0, Vector3(r * 0.45, r * 0.35, r * 0.4))
	far_hills(a, forest, 8, 70.0, 84.0, 10.0, 18.0)
	# Palms along the beach, umbrellas and loungers on the sand.
	var trunk := a._toon("cc_palm", Color("a8783a"), 0.04)
	var frond := a._toon("cc_frond", Color("3faa4a"), 0.04)
	var nut := a._toon("cc_nut", Color("6a4a22"), 0.03)
	for x: float in [-30.0, -21.0, -12.5, 12.5, 21.0, 30.0, -38.0, 38.0]:
		a._palm(Vector3(x + a._rng.randf_range(-1.5, 1.5), 0, -20.5 + a._rng.randf_range(-1.5, 1.5)), a._rng.randf_range(6.0, 8.0), trunk, frond, nut)
	for at in a._arc_ring(10, 26.0, 34.0, 0.0, PI):
		if not a._in_front(at):
			a._palm(at, a._rng.randf_range(6.0, 8.5), trunk, frond, nut)
	var stripes := [a._toon("cc_umb_r", Color("ff3d8a"), 0.04), a._toon("cc_umb_y", Color("ffcf1f"), 0.04), a._toon("cc_umb_b", Color("1f6fd8"), 0.04),
		a._toon("cc_umb_g", Color("12a05a"), 0.04)]
	var pole := a._toon("cc_pole", Color("f6f0e6"), 0.03)
	for k in 7:
		var at := Vector3(-18.0 + k * 6.0 + a._rng.randf_range(-1.0, 1.0), 0, -16.0 + a._rng.randf_range(-2.0, 2.0))
		if absf(at.x) < 4.0:
			continue
		a._put(pole, a._cyl(0.06, 0.06, 2.6, 5), at + Vector3(0, GROUND_Y + 1.3, 0))
		for n in 8:
			var panel: String = stripes[k % stripes.size()] if n % 2 == 0 else pole
			a._put(panel, a._cyl(0.0, 1.5, 0.6, 3), at + Vector3(0, GROUND_Y + 2.8, 0), TAU * n / 8.0 + PI / 8.0, Vector3(0.5, 1.0, 1.0))
		a._put(stripes[(k + 1) % stripes.size()], a._box(Vector3(0.8, 0.12, 1.9)), at + Vector3(0.9, GROUND_Y + 0.35, 0.6), 0.3)
	# Two carnival floats, ready to parade.
	var pink := a._toon("cc_pink", Color("ff3d8a"), 0.05)
	var purple := a._toon("cc_purple", Color("7a2ad6"), 0.05)
	var green := a._toon("cc_green", Color("12a05a"), 0.05)
	var yellow := a._toon("cc_yellow", Color("ffdf3f"), 0.05)
	var blue := a._toon("cc_blue", Color("1f6fd8"), 0.05)
	var orange := a._toon("cc_orange", Color("ff8a1f"), 0.05)
	carnival_float(a, Vector3(-19.0, 0, -10.0), 1.0, [purple, pink, pink, yellow, orange, green], gold, dark)
	carnival_float(a, Vector3(19.5, 0, -11.0), 1.0, [green, yellow, blue, green, yellow, pink], gold, dark)
	# Samba drums on stands between the floats and the table.
	var chrome := a._toon("cc_chrome", Color("d8dce4"), 0.04)
	var rims := [pink, yellow, blue]
	for k in 6:
		var side := -1.0 if k < 3 else 1.0
		var at := Vector3(side * (12.5 + (k % 3) * 1.6), 0, -6.5 - (k % 3) * 1.4)
		a._put(dark, a._cyl(0.05, 0.05, 1.0, 4), at + Vector3(0, GROUND_Y + 0.5, 0))
		a._put(chrome, a._cyl(0.62, 0.62, 0.9, 12), at + Vector3(0, GROUND_Y + 1.45, 0))
		a._put(rims[k % 3], a._torus(0.56, 0.7, 16), at + Vector3(0, GROUND_Y + 1.9, 0))
		a._put(rims[k % 3], a._torus(0.56, 0.7, 16), at + Vector3(0, GROUND_Y + 1.0, 0))
	# Pastel old-town houses on the sides, tiled roofs and white window frames.
	var walls := [a._toon("cc_wall_a", Color("ffb3c8"), 0.06), a._toon("cc_wall_b", Color("8ad8c8"), 0.06), a._toon("cc_wall_c", Color("ffe08a"), 0.06),
		a._toon("cc_wall_d", Color("b8a8ff"), 0.06), a._toon("cc_wall_e", Color("ffa86a"), 0.06), a._toon("cc_wall_f", Color("a8d870"), 0.06)]
	var trim := a._toon("cc_trim", Color("fffaf0"), 0.03)
	var window := a._toon("cc_window", Color("2a4a6a"), 0.0)
	var roof_tile := a._toon("cc_roof", Color("c8643a"), 0.06)
	var n := 0
	for at in a._ring(18, 34.0, 38.0):
		if a._in_front(at) or at.z < -20.0:
			continue
		var yaw := atan2(at.x, at.z)
		var hf := Vector3(-sin(yaw), 0, -cos(yaw))
		var hs := Vector3(-hf.z, 0, hf.x)
		var w := a._rng.randf_range(5.0, 6.5)
		var h := a._rng.randf_range(5.5, 7.5)
		a._put(walls[n % walls.size()], a._box(Vector3(w, h, 5.0)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
		for row in 2:
			for i in 3:
				var local := Vector3(-w * 0.3 + i * w * 0.3, 1.5 + row * 2.6, 2.52)
				a._put(trim, a._box(Vector3(1.1, 1.7, 0.1)), a._at(at, hf, hs, local), yaw)
				a._put(window, a._box(Vector3(0.8, 1.4, 0.12)), a._at(at, hf, hs, local), yaw)
		a._put(roof_tile, roof(w * 0.55, 2.8, [[0.5, 0.6], [1.6, 1.5], [2.8, 2.2]], 0.15), at + Vector3(0, GROUND_Y + h, 0), yaw)
		n += 1
	# Strings of little flags over the promenade.
	var rope := a._toon("cc_rope", Color("6a4a2a"), 0.0)
	var flags := [pink, yellow, blue, green, orange, purple]
	var poles: Array = []
	for k in 10:
		var ang := TAU * k / 10.0 + 0.3
		var at := Vector3(cos(ang), 0, sin(ang)) * 12.5
		if a._off_tables(at, 0.6) and not a._in_front(at):
			a._put(pole, a._cyl(0.09, 0.11, 6.0, 6), at + Vector3(0, GROUND_Y + 3.0, 0))
			a._put(gold, a._sphere(0.22), at + Vector3(0, GROUND_Y + 6.1, 0))
			poles.append(at)
	for k in poles.size():
		var p0: Vector3 = poles[k]
		var p1: Vector3 = poles[(k + 1) % poles.size()]
		if p0.distance_to(p1) < 14.0:
			a._bunting(p0 + Vector3(0, GROUND_Y + 5.7, 0), p1 + Vector3(0, GROUND_Y + 5.7, 0), 0.9, rope, flags, 12)
	# Sailboats out on the bay.
	var sail := a._toon("cc_sail", Color("fffaf0"), 0.04)
	var hull := a._toon("cc_hull", Color("1f4fa8"), 0.05)
	for at: Vector3 in [Vector3(-8.0, 0, -48.0), Vector3(14.0, 0, -60.0), Vector3(-26.0, 0, -58.0)]:
		a._put(hull, a._box(Vector3(3.2, 0.6, 1.0)), at + Vector3(0, GROUND_Y + 0.35, 0))
		a._put(sail, a._slab(PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.6, 0.0), Vector2(0.0, 3.6)]), 0.08), at + Vector3(-0.4, GROUND_Y + 0.7, 0))


## An onion dome on a drum: a ring of arched windows, the bulb swelling and narrowing to a point,
## and a golden spire. `at` is the drum's foot; returns the spire's tip.
static func onion_dome(a: Arena3D, at: Vector3, r: float, bulb: String, drum: String, gold: String) -> Vector3:
	a._put(drum, a._cyl(r * 0.62, r * 0.62, r * 1.1, 12), at + Vector3(0, r * 0.55, 0))
	a._put(gold, a._torus(r * 0.55, r * 0.72, 16), at + Vector3(0, r * 1.1, 0), 0.0, Vector3(1.0, 0.4, 1.0))
	var onion := PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.86, 0.18), Vector2(1.0, 0.5), Vector2(0.96, 0.8), Vector2(0.72, 1.12),
		Vector2(0.4, 1.42), Vector2(0.14, 1.72), Vector2(0.0, 1.95)])
	a._put(bulb, a._lathe(onion, 14), at + Vector3(0, r * 1.1, 0), 0.0, Vector3.ONE * r)
	var top := at + Vector3(0, r * 3.0, 0)
	a._put(gold, a._sphere(r * 0.14), top - Vector3(0, r * 0.05, 0))
	a._put(gold, a._cyl(0.0, r * 0.07, r * 0.9, 6), top + Vector3(0, r * 0.45, 0))
	return top + Vector3(0, r * 0.9, 0)


## A snowy pine: stacked dark cones, each capped with snow.
static func snowy_pine(a: Arena3D, at: Vector3, s: float, green: String, snow: String, trunk: String) -> void:
	a._put(trunk, a._cyl(0.2 * s, 0.25 * s, 1.0 * s, 6), at + Vector3(0, GROUND_Y + 0.5 * s, 0))
	for k in 3:
		var y := GROUND_Y + (1.0 + k * 1.3) * s
		var r := (2.0 - k * 0.5) * s
		a._put(green, a._cyl(0.0, r, 2.0 * s, 8), at + Vector3(0, y + 1.0 * s, 0), a._rng.randf())
		a._put(snow, a._cyl(0.0, r * 0.62, 1.0 * s, 8), at + Vector3(0, y + 1.55 * s, 0), a._rng.randf())


## A birch: a white trunk marked with black dashes, thin branches and a frosted crown.
static func birch(a: Arena3D, at: Vector3, s: float, bark: String, mark: String, crowns: Array) -> void:
	var rng := a._rng
	var h := rng.randf_range(5.5, 7.5) * s
	var base := at + Vector3(0, GROUND_Y, 0)
	var lean := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)) * s
	a._put(bark, a._tube([base, base + Vector3(0, h * 0.5, 0) + lean * 0.4, base + Vector3(0, h, 0) + lean], 0.22 * s, 6, 0.5), Vector3.ZERO)
	for k in 5:
		var y := rng.randf_range(0.6, h * 0.75)
		a._put(mark, a._box(Vector3(0.36, 0.1, 0.36) * s), base + Vector3(0, y, 0) + lean * (y / h), rng.randf() * TAU, Vector3(1.0, 1.0, 0.7))
	for k in 4:
		var ang := rng.randf() * TAU
		var tip := base + Vector3(cos(ang) * 1.2 * s, h * rng.randf_range(0.7, 0.95), sin(ang) * 1.2 * s) + lean
		a._put(crowns[k % crowns.size()], ball(), tip, 0.0, Vector3(1.2, 1.4, 1.2) * s * rng.randf_range(0.7, 1.0))


## A log cabin with a steep snowy roof and carved white window frames, facing the table.
static func izba(a: Arena3D, at: Vector3, keys: Dictionary) -> void:
	var yaw := atan2(at.x, at.z)
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 5.0
	a._put(keys["log"], a._box(Vector3(w, 3.2, 4.2)), at + Vector3(0, GROUND_Y + 1.6, 0), yaw)
	for k in 6:
		a._put(keys["log_dark"], a._box(Vector3(w + 0.3, 0.12, 4.5)), at + Vector3(0, GROUND_Y + 0.3 + k * 0.52, 0), yaw)
	for x: float in [-1.3, 1.3]:
		var local := Vector3(x, 1.8, 2.12)
		a._put(keys["frame"], a._box(Vector3(1.3, 1.5, 0.12)), a._at(at, hf, hs, local), yaw)
		a._put(keys["window"], a._box(Vector3(0.9, 1.0, 0.16)), a._at(at, hf, hs, local), yaw)
		a._put(keys["frame"], a._slab(PackedVector2Array([Vector2(-0.8, 0.0), Vector2(0.8, 0.0), Vector2(0.0, 0.55)]), 0.14), a._at(at, hf, hs, local + Vector3(0, 0.75, 0.0)), yaw)
		a._put(keys["shutter"], a._box(Vector3(0.3, 1.2, 0.1)), a._at(at, hf, hs, local + Vector3(-0.8, 0, 0.02)), yaw)
		a._put(keys["shutter"], a._box(Vector3(0.3, 1.2, 0.1)), a._at(at, hf, hs, local + Vector3(0.8, 0, 0.02)), yaw)
	var gable := PackedVector2Array([Vector2(-w * 0.62, 0.0), Vector2(w * 0.62, 0.0), Vector2(0.0, 2.8)])
	a._put(keys["log_dark"], a._slab(gable, 4.6), at + Vector3(0, GROUND_Y + 3.2, 0) - hf * 2.3, yaw)
	a._put(keys["snow"], a._slab(PackedVector2Array([Vector2(-w * 0.7, -0.1), Vector2(w * 0.7, -0.1), Vector2(0.0, 3.1)]), 4.4), at + Vector3(0, GROUND_Y + 3.35, 0) - hf * 2.2, yaw)
	a._put(keys["frame"], a._slab(PackedVector2Array([Vector2(-w * 0.62, 0.0), Vector2(w * 0.62, 0.0), Vector2(0.0, 2.8), Vector2(0.0, 2.4), Vector2(-w * 0.5, 0.05)]), 0.12),
		a._at(at, hf, hs, Vector3(0, 3.2, 2.32)), yaw)
	a._put(keys["chimney"], a._box(Vector3(0.6, 1.6, 0.6)), a._at(at, hf, hs, Vector3(1.2, 5.0, -0.6)), yaw)


## A wooden nesting doll as tall as a person, standing in the snow (`h` tall).
static func big_doll(a: Arena3D, at: Vector3, h: float, keys: Dictionary, body: String, scarf: String) -> void:
	var doll := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.5, 0.12), Vector2(0.52, 0.35), Vector2(0.44, 0.55), Vector2(0.34, 0.66),
		Vector2(0.36, 0.78), Vector2(0.32, 0.92), Vector2(0.18, 1.0), Vector2(0.0, 1.02)])
	var yaw := atan2(-at.x, -at.z)
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(body, a._lathe(doll, 16), base, yaw, Vector3.ONE * h)
	a._put(scarf, a._lathe(PackedVector2Array([Vector2(0.37, 0.64), Vector2(0.38, 0.78), Vector2(0.33, 0.93), Vector2(0.19, 1.01), Vector2(0.0, 1.03)]), 16), base, yaw, Vector3.ONE * h * 1.02)
	a._put(keys["face"], a._sphere(0.2 * h), base + f * 0.33 * h + Vector3(0, 0.79 * h, 0), yaw, Vector3(1.0, 1.0, 0.45))
	for side: float in [-1.0, 1.0]:
		var sv := Vector3(cos(yaw), 0, -sin(yaw)) * side
		a._put(keys["ink"], a._sphere(0.028 * h), base + f * 0.42 * h + sv * 0.07 * h + Vector3(0, 0.81 * h, 0))
		a._put(keys["cheek"], a._sphere(0.035 * h), base + f * 0.41 * h + sv * 0.11 * h + Vector3(0, 0.75 * h, 0), 0.0, Vector3(1.0, 0.7, 0.5))
	a._put(keys["apron"], a._sphere(0.3 * h), base + f * 0.42 * h + Vector3(0, 0.33 * h, 0), yaw, Vector3(0.9, 1.1, 0.5))
	for k in 5:
		var ang := TAU * k / 5.0
		a._put(keys["flower"], a._sphere(0.06 * h), base + f * 0.56 * h + Vector3(cos(ang) * 0.09 * h, 0.36 * h + sin(ang) * 0.09 * h, 0))
	a._put(keys["gold"], a._sphere(0.06 * h), base + f * 0.58 * h + Vector3(0, 0.36 * h, 0))


## A horse in harness (a toy one): body, legs, a bowed neck, a mane and a little red blanket.
static func toy_horse(a: Arena3D, at: Vector3, yaw: float, hide: String, mane: String, cloth: String) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(hide, a._capsule(0.5, 2.0), base + Vector3(0, 1.45, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for fx: float in [-0.65, 0.65]:
		for sx: float in [-0.25, 0.25]:
			a._put(hide, a._cyl(0.1, 0.12, 1.1, 6), base + f * fx + side * sx + Vector3(0, 0.55, 0))
	a._put(hide, a._capsule(0.26, 1.3), base + f * 1.0 + Vector3(0, 2.0, 0), yaw, Vector3.ONE, Vector3(0.6, 0, 0))
	a._put(hide, a._box(Vector3(0.38, 0.4, 0.8)), base + f * 1.45 + Vector3(0, 2.45, 0), yaw, Vector3.ONE, Vector3(0.5, 0, 0))
	a._put(mane, a._box(Vector3(0.12, 0.5, 1.0)), base + f * 0.9 + Vector3(0, 2.3, 0), yaw, Vector3.ONE, Vector3(0.6, 0, 0))
	a._put(mane, a._cyl(0.05, 0.12, 0.9, 5), base - f * 1.05 + Vector3(0, 1.3, 0), yaw, Vector3.ONE, Vector3(-0.5, 0, 0))
	a._put(cloth, a._box(Vector3(1.05, 0.5, 0.9)), base + Vector3(0, 1.75, 0), yaw)


# --- Onion Dome Square (Russia) -------------------------------------------------------------------

static func _onion_dome_square(a: Arena3D) -> void:
	# A snowy town square from a winter fairy tale: a carved wooden palace with towers under
	# colourful onion domes, two slender dome towers either side, log cabins with carved window
	# frames, birch groves and snowy pines, lamps glowing round the square, a frozen pond, a troika
	# waiting with its horses, and three giant nesting dolls standing in the snow.
	var snow := a._toon("od_snow", Color("f8fbff"), 0.05)
	var gold := a._toon("od_gold", Color("f0b830"), 0.05)
	var white := a._toon("od_white", Color("f6f0e6"), 0.06)
	var red := a._toon("od_red", Color("c8342d"), 0.05)
	var wood := a._toon("od_wood", Color("a8683a"), 0.06)
	var wood_dark := a._toon("od_wood_dark", Color("6a3e22"), 0.06)
	var domes := [a._toon("od_dome_blue", Color("2f6bd8"), 0.06), a._toon("od_dome_green", Color("2fa86a"), 0.06), gold,
		a._toon("od_dome_red", Color("d83a3a"), 0.06), a._toon("od_dome_teal", Color("2ab0b8"), 0.06)]
	var drum := a._toon("od_drum", Color("f2e6c8"), 0.05)
	var lit := a._glow("od_lit", Color("ffd27a"), 1.5)
	# A cleared square of grey stone round the table.
	a._put(a._toon("od_square", Color("b4bccc"), 0.0), a._cyl(11.0, 11.0, 0.03, 40), Vector3(0, GROUND_Y + 0.015, 0))
	a._put(a._toon("od_square_rim", Color("8a92a6"), 0.0), a._torus(10.6, 11.2, 48), Vector3(0, GROUND_Y + 0.035, 0), 0.0, Vector3(1.0, 0.03, 1.0))
	# The palace: a long, low carved wooden hall on a white stone base, kept low so its domes stay in
	# view: a golden onion over the middle, a blue and a red one on the round towers at its ends, and
	# two little dome pavilions either side of its stair.
	var p := Vector3(0, 0, -34.0)
	a._put(white, a._box(Vector3(26.0, 1.2, 10.0)), p + Vector3(0, GROUND_Y + 0.6, 0))
	a._put(wood, a._box(Vector3(24.0, 3.0, 9.0)), p + Vector3(0, GROUND_Y + 2.7, 0))
	for k in 9:
		var x := -10.4 + k * 2.6
		if absf(x) < 2.0:
			continue
		a._put(white, a._box(Vector3(1.4, 1.8, 0.2)), p + Vector3(x, GROUND_Y + 2.6, 4.55))
		a._put(lit, a._box(Vector3(0.9, 1.3, 0.24)), p + Vector3(x, GROUND_Y + 2.55, 4.56))
		a._put(red, a._slab(PackedVector2Array([Vector2(-0.8, 0.0), Vector2(0.8, 0.0), Vector2(0.0, 0.6)]), 0.26), p + Vector3(x, GROUND_Y + 3.55, 4.5))
	a._put(red, a._box(Vector3(24.6, 0.3, 9.6)), p + Vector3(0, GROUND_Y + 4.35, 0))
	a._put(wood_dark, roof(12.6, 5.0, [[0.8, 0.5], [2.6, 1.3], [5.0, 1.8]], 0.2), p + Vector3(0, GROUND_Y + 4.5, 0))
	for k in 4:
		var x := -9.0 + k * 6.0
		a._put(gold, a._slab(PackedVector2Array([Vector2(-1.3, 0.0), Vector2(1.3, 0.0), Vector2(1.1, 0.7), Vector2(0.6, 1.2), Vector2(0.0, 1.45),
			Vector2(-0.6, 1.2), Vector2(-1.1, 0.7)]), 0.3), p + Vector3(x, GROUND_Y + 4.5, 4.8))
	# The porch and its stair.
	for k in 3:
		a._put(white, a._box(Vector3(5.0, 0.4, 0.9)), p + Vector3(0, GROUND_Y + 0.2 + k * 0.4, 7.3 - k * 0.9))
	for x: float in [-2.0, 2.0]:
		a._put(red, a._cyl(0.22, 0.26, 3.0, 8), p + Vector3(x, GROUND_Y + 2.7, 6.0))
	a._put(wood_dark, a._cyl(0.0, 3.2, 1.4, 4), p + Vector3(0, GROUND_Y + 4.9, 6.0), PI / 4.0)
	# The middle tower: a short white drum with a big golden onion.
	a._put(white, a._box(Vector3(4.6, 1.8, 4.6)), p + Vector3(0, GROUND_Y + 5.3, 0))
	for k in 4:
		var ang := k * PI / 2.0
		var out := Vector3(sin(ang), 0, cos(ang))
		a._put(lit, a._box(Vector3(0.9, 1.0, 0.2)), p + out * 2.32 + Vector3(0, GROUND_Y + 5.3, 0), ang)
		a._put(red, a._slab(PackedVector2Array([Vector2(-1.3, 0.0), Vector2(1.3, 0.0), Vector2(1.1, 0.6), Vector2(0.0, 1.1), Vector2(-1.1, 0.6)]), 0.3),
			p + out * 2.3 + Vector3(0, GROUND_Y + 6.2, 0), ang)
	onion_dome(a, p + Vector3(0, GROUND_Y + 6.2, 0), 1.15, gold, drum, gold)
	for side: float in [-1.0, 1.0]:
		var t := p + Vector3(side * 13.2, 0, 1.0)
		a._put(white, a._cyl(2.0, 2.2, 5.6, 10), t + Vector3(0, GROUND_Y + 2.8, 0))
		a._put(red, a._torus(1.9, 2.4, 20), t + Vector3(0, GROUND_Y + 5.6, 0), 0.0, Vector3(1.0, 0.5, 1.0))
		for k in 6:
			var ang := TAU * k / 6.0
			a._put(lit, a._box(Vector3(0.5, 1.1, 0.2)), t + Vector3(sin(ang) * 2.05, GROUND_Y + 3.6, cos(ang) * 2.05), ang)
		onion_dome(a, t + Vector3(0, GROUND_Y + 5.7, 0), 1.3, domes[0] if side < 0.0 else domes[3], drum, gold)
	# Two little dome pavilions either side of the stair.
	for side: float in [-1.0, 1.0]:
		var t := p + Vector3(side * 6.5, 0, 8.5)
		a._put(white, a._cyl(1.0, 1.1, 1.8, 8), t + Vector3(0, GROUND_Y + 0.9, 0))
		a._put(red, a._torus(0.9, 1.25, 16), t + Vector3(0, GROUND_Y + 1.8, 0), 0.0, Vector3(1.0, 0.5, 1.0))
		a._put(lit, a._box(Vector3(0.5, 0.9, 0.2)), t + Vector3(0, GROUND_Y + 0.95, 1.02))
		onion_dome(a, t + Vector3(0, GROUND_Y + 1.85, 0), 0.85, domes[4] if side < 0.0 else domes[1], drum, gold)
	# Two slender dome towers either side of the square.
	for side: float in [-1.0, 1.0]:
		var t := Vector3(side * 19.0, 0, -24.0)
		a._put(white, a._box(Vector3(3.6, 5.0, 3.6)), t + Vector3(0, GROUND_Y + 2.5, 0))
		a._put(red, a._box(Vector3(4.0, 0.5, 4.0)), t + Vector3(0, GROUND_Y + 5.0, 0))
		a._put(white, a._cyl(1.4, 1.6, 2.0, 8), t + Vector3(0, GROUND_Y + 6.2, 0))
		for k in 4:
			var ang := k * PI / 2.0 + PI / 4.0
			a._put(red, a._slab(PackedVector2Array([Vector2(-0.9, 0.0), Vector2(0.9, 0.0), Vector2(0.0, 0.9)]), 0.2), t + Vector3(sin(ang) * 1.5, GROUND_Y + 7.2, cos(ang) * 1.5), ang)
		onion_dome(a, t + Vector3(0, GROUND_Y + 7.2, 0), 1.4, domes[4] if side < 0.0 else domes[1], drum, gold)
	# Log cabins round the square.
	var keys := {"log": a._toon("od_log", Color("b8783e"), 0.06), "log_dark": wood_dark, "frame": a._toon("od_frame", Color("fffaf0"), 0.03),
		"window": lit, "shutter": a._toon("od_shutter", Color("2f6bd8"), 0.03), "snow": snow, "chimney": a._toon("od_brick", Color("b8584a"), 0.04)}
	for at in a._ring(14, 27.0, 31.0):
		if a._in_front(at) or at.z < -18.0:
			continue
		izba(a, at, keys)
	# Birch groves and snowy pines.
	var bark := a._toon("od_birch", Color("f4f2ea"), 0.05)
	var mark := a._toon("od_birch_mark", Color("2a2a2e"), 0.0)
	var frost := [a._toon("od_frost_a", Color("e8f0dc"), 0.05), a._toon("od_frost_b", Color("d8e4c8"), 0.05), a._toon("od_frost_c", Color("f0e6b8"), 0.05)]
	for at in a._arc_ring(16, 16.0, 24.0, PI * 0.95, PI * 2.05):
		if not a._in_front(at) and absf(at.x) > 9.0:
			birch(a, at, a._rng.randf_range(0.9, 1.15), bark, mark, frost)
	var pine := a._toon("od_pine", Color("2f5a46"), 0.06)
	var trunk := a._toon("od_trunk", Color("5a3a2a"), 0.04)
	for at in a._ring(22, 40.0, 52.0):
		if not a._in_front(at):
			snowy_pine(a, at, a._rng.randf_range(1.6, 2.4), pine, snow, trunk)
	# Lamps round the square.
	var iron := a._toon("od_iron", Color("2a2a36"), 0.04)
	for k in 8:
		var ang := TAU * k / 8.0 + 0.2
		var at := Vector3(cos(ang), 0, sin(ang)) * 12.0
		if a._in_front(at) or not a._off_tables(at, 0.4):
			continue
		a._put(iron, a._cyl(0.08, 0.12, 3.6, 6), at + Vector3(0, GROUND_Y + 1.8, 0))
		a._put(lit, a._box(Vector3(0.5, 0.7, 0.5)), at + Vector3(0, GROUND_Y + 3.95, 0))
		a._put(iron, a._cyl(0.0, 0.45, 0.4, 4), at + Vector3(0, GROUND_Y + 4.5, 0), PI / 4.0)
	# The frozen pond.
	var pond := Vector3(17.0, 0, -6.0)
	a._put(a._toon("od_ice", Color("bfe4f4"), 0.0), a._cyl(5.0, 5.0, 0.08, 28), pond + Vector3(0, GROUND_Y + 0.04, 0), 0.0, Vector3(1.0, 1.0, 0.7))
	var streak := a._toon("od_ice_hi", Color("eaf8ff"), 0.0)
	for k in 5:
		a._put(streak, a._box(Vector3(a._rng.randf_range(1.5, 3.0), 0.02, 0.16)), pond + Vector3(a._rng.randf_range(-3.0, 3.0), GROUND_Y + 0.1, a._rng.randf_range(-2.0, 2.0)), a._rng.randf_range(-0.5, 0.5))
	for k in 12:
		var ang := TAU * k / 12.0
		a._put(snow, ball(), pond + Vector3(cos(ang) * 5.1, GROUND_Y + 0.1, sin(ang) * 3.6), 0.0, a._vary(0.9, 0.4, 0.7))
	# A troika waiting by the square: three horses in harness and a red sleigh.
	var troika := Vector3(-16.0, 0, -12.0)
	var yaw := 0.5
	var fw := Vector3(sin(yaw), 0, cos(yaw))
	var sd := Vector3(cos(yaw), 0, -sin(yaw))
	var hides := [a._toon("od_horse_a", Color("f4ece0"), 0.05), a._toon("od_horse_b", Color("8a5a3a"), 0.05), a._toon("od_horse_c", Color("f4ece0"), 0.05)]
	var mane := a._toon("od_mane", Color("3a2a22"), 0.04)
	for k in 3:
		toy_horse(a, troika + sd * (k - 1) * 1.5 + fw * 2.2, yaw, hides[k], mane, red if k == 1 else domes[0])
	a._put(red, a._tube([troika + sd * -0.2 + fw * 2.0 + Vector3(0, GROUND_Y + 2.6, 0), troika + fw * 2.0 + Vector3(0, GROUND_Y + 3.6, 0),
		troika + sd * 0.2 + fw * 2.0 + Vector3(0, GROUND_Y + 2.6, 0)], 0.12, 5), Vector3.ZERO)
	a._put(gold, a._sphere(0.2), troika + fw * 2.0 + Vector3(0, GROUND_Y + 3.4, 0))
	a._put(red, a._box(Vector3(2.4, 1.2, 2.8)), troika - fw * 1.0 + Vector3(0, GROUND_Y + 1.0, 0), yaw)
	a._put(gold, a._box(Vector3(2.5, 0.2, 2.9)), troika - fw * 1.0 + Vector3(0, GROUND_Y + 1.65, 0), yaw)
	a._put(red, a._tube([troika - fw * 2.4 + Vector3(0, GROUND_Y + 1.6, 0), troika - fw * 2.3 + Vector3(0, GROUND_Y + 2.8, 0), troika - fw * 1.9 + Vector3(0, GROUND_Y + 3.0, 0)], 0.5, 6), Vector3.ZERO)
	for sx: float in [-1.1, 1.1]:
		a._put(gold, a._tube([troika - fw * 2.6 + sd * sx + Vector3(0, GROUND_Y + 0.3, 0), troika + sd * sx + Vector3(0, GROUND_Y + 0.15, 0),
			troika + fw * 0.6 + sd * sx + Vector3(0, GROUND_Y + 0.8, 0)], 0.1, 5), Vector3.ZERO)
	# Three giant nesting dolls in the snow.
	var doll_keys := {"face": a._toon("od_face", Color("ffe8d8"), 0.04), "ink": a._toon("od_ink", Color("1d1736"), 0.0),
		"cheek": a._toon("od_cheek", Color("ff8a8a"), 0.0), "apron": a._toon("od_apron", Color("fff4dc"), 0.04),
		"flower": a._toon("od_flower", Color("e8342c"), 0.03), "gold": gold}
	var scarves := [a._toon("od_scarf_y", Color("f0b830"), 0.05), a._toon("od_scarf_b", Color("2f6bd8"), 0.05), a._toon("od_scarf_g", Color("2fa86a"), 0.05)]
	var doll_bodies := [red, a._toon("od_doll_blue", Color("3a5ad8"), 0.06), a._toon("od_doll_green", Color("2f9a5a"), 0.06)]
	for k in 3:
		big_doll(a, Vector3(-14.6 + k * 0.6, 0, -3.0 + k * 2.8), 4.2 - k * 0.8, doll_keys, doll_bodies[k], scarves[k])
	# Snowy hills far away.
	far_hills(a, [snow, a._toon("od_hill_b", Color("e2ecf6"), 0.0)], 9, 66.0, 80.0, 9.0, 15.0)


## A kampung house on stilts facing the table: a raised floor, painted wooden walls with louvred
## windows, a veranda with railings and steps, and a steep gable roof with crossed ridge ends.
static func stilt_house(a: Arena3D, at: Vector3, keys: Dictionary, wall: String) -> void:
	var yaw := atan2(at.x, at.z)
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := a._rng.randf_range(5.5, 6.5)
	for x: float in [-0.42, 0.0, 0.42]:
		for z: float in [-1.8, 0.0, 1.8, 3.3]:
			a._put(keys["post"], a._cyl(0.14, 0.16, 2.0, 6), a._at(at, hf, hs, Vector3(x * w, 1.0, z)))
	a._put(keys["floor"], a._box(Vector3(w + 0.4, 0.3, 4.8)), a._at(at, hf, hs, Vector3(0, 2.1, 0)), yaw)
	a._put(wall, a._box(Vector3(w, 2.6, 4.2)), a._at(at, hf, hs, Vector3(0, 3.55, -0.2)), yaw)
	for x: float in [-0.28, 0.28]:
		a._put(keys["trim"], a._box(Vector3(1.3, 1.5, 0.12)), a._at(at, hf, hs, Vector3(x * w, 3.6, 1.92)), yaw)
		a._put(keys["louvre"], a._box(Vector3(1.0, 1.2, 0.16)), a._at(at, hf, hs, Vector3(x * w, 3.6, 1.93)), yaw)
	a._put(keys["door"], a._box(Vector3(1.1, 2.0, 0.14)), a._at(at, hf, hs, Vector3(0, 3.3, 1.92)), yaw)
	# The veranda, its railing and steps.
	a._put(keys["floor"], a._box(Vector3(w * 0.7, 0.25, 1.6)), a._at(at, hf, hs, Vector3(0, 1.9, 2.9)), yaw)
	a._put(keys["trim"], a._box(Vector3(w * 0.7, 0.12, 0.12)), a._at(at, hf, hs, Vector3(0, 2.8, 3.65)), yaw)
	for k in 7:
		a._put(keys["trim"], a._box(Vector3(0.08, 0.8, 0.08)), a._at(at, hf, hs, Vector3(-w * 0.33 + k * w * 0.11, 2.4, 3.65)), yaw)
	for k in 4:
		a._put(keys["floor"], a._box(Vector3(1.2, 0.18, 0.5)), a._at(at, hf, hs, Vector3(w * 0.45, 0.2 + k * 0.45, 4.1 + (3 - k) * 0.45)), yaw)
	# A steep gable roof, a carved board on the gable and crossed ridge ends.
	var gable := PackedVector2Array([Vector2(-w * 0.62, 0.0), Vector2(w * 0.62, 0.0), Vector2(0.0, 3.2)])
	a._put(keys["roof"], a._slab(gable, 5.2), a._at(at, hf, hs, Vector3(0, 4.85, -2.8)), yaw)
	a._put(keys["board"], a._slab(PackedVector2Array([Vector2(-w * 0.5, 0.15), Vector2(w * 0.5, 0.15), Vector2(0.0, 2.7)]), 0.12), a._at(at, hf, hs, Vector3(0, 4.85, 2.42)), yaw)
	for k in 5:
		a._put(keys["trim"], a._box(Vector3(0.08, 1.6 - k * 0.25, 0.14)), a._at(at, hf, hs, Vector3(-1.0 + k * 0.5, 5.6, 2.5)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["roof"], a._box(Vector3(0.14, 1.4, 0.14)), a._at(at, hf, hs, Vector3(side * 0.3, 8.3, 2.45)), yaw, Vector3.ONE, Vector3(0, 0, side * 0.5))


## A banana plant: a soft trunk and big drooping leaves.
static func banana_plant(a: Arena3D, at: Vector3, s: float, trunk: String, leaf: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(trunk, a._cyl(0.18 * s, 0.26 * s, 2.4 * s, 6), base + Vector3(0, 1.2 * s, 0))
	for k in 6:
		var ang := TAU * k / 6.0 + a._rng.randf() * 0.4
		var dir := Vector3(cos(ang), 0, sin(ang))
		var mid := base + Vector3(0, 2.5 * s, 0) + dir * 1.1 * s
		a._append(leaf, ball(), Transform3D(Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(0.45, 0.06, 1.3) * s), mid))


## A rainforest giant: a tall straight trunk with buttress roots and layered crowns.
static func jungle_tree(a: Arena3D, at: Vector3, s: float, trunk: String, crowns: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var h := a._rng.randf_range(9.0, 13.0) * s
	a._put(trunk, a._cyl(0.35 * s, 0.6 * s, h, 7), base + Vector3(0, h * 0.5, 0))
	for k in 3:
		var ang := TAU * k / 3.0 + a._rng.randf()
		a._put_along(trunk, a._cyl(0.0, 0.4 * s, 1.6 * s, 4), base + Vector3(cos(ang), 0.5, sin(ang)) * 0.6 * s, Vector3(cos(ang), 0, sin(ang)), 0.6)
	for k in 4:
		var off := Vector3(a._rng.randf_range(-1.5, 1.5), a._rng.randf_range(-0.5, 1.0), a._rng.randf_range(-1.5, 1.5)) * s
		a._put(crowns[k % crowns.size()], ball(), base + Vector3(0, h, 0) + off, 0.0, Vector3(2.6, 1.3, 2.6) * s * a._rng.randf_range(0.8, 1.1))


## A big moon kite (wau) high in the sky on its long string: layered colours on a crescent tail.
static func sky_kite(a: Arena3D, at: Vector3, s: float, layers: Array, string: String, anchor: Vector3) -> void:
	var yaw := atan2(-at.x, -at.z)
	var tilt := Vector3(-0.35, 0, 0)
	for k in layers.size():
		var outline := WorldProps.wau_outline(s * (1.0 - k * 0.22))
		a._put(layers[k], a._slab(outline, 0.12, 0.02), at + Vector3(sin(yaw), 0, cos(yaw)) * (0.07 * k), yaw, Vector3.ONE, tilt)
	a._put(string, a._tube([at, at.lerp(anchor, 0.5) + Vector3(0, -2.0, 0), anchor], 0.04, 3), Vector3.ZERO)


# --- Kampung by the River (Malaysia) --------------------------------------------------------------

static func _kampung_river(a: Arena3D) -> void:
	# A village by the river: painted stilt houses with steep gables and verandas, coconut palms and
	# banana plants, hibiscus in bloom, a winding river with a jetty and a little boat, rainforest
	# giants on the hills behind, and moon kites flying high over it all.
	var post := a._toon("kr_post", Color("6a4024"), 0.04)
	var keys := {"post": post, "floor": a._toon("kr_floor", Color("8a5430"), 0.05), "trim": a._toon("kr_trim", Color("fff6e4"), 0.03),
		"louvre": a._toon("kr_louvre", Color("f0c860"), 0.03), "door": a._toon("kr_door", Color("6a2a1a"), 0.03),
		"roof": a._toon("kr_roof", Color("5a3220"), 0.07), "board": a._toon("kr_board", Color("f6ead0"), 0.04)}
	var walls := [a._toon("kr_wall_teal", Color("3aa89a"), 0.06), a._toon("kr_wall_sky", Color("6ab8e8"), 0.06), a._toon("kr_wall_mint", Color("8ad8a8"), 0.06),
		a._toon("kr_wall_wood", Color("b8784a"), 0.06), a._toon("kr_wall_rose", Color("f0a0a8"), 0.06)]
	# A packed-earth yard round the table.
	a._put(a._toon("kr_yard", Color("bca070"), 0.0), a._cyl(10.8, 10.8, 0.04, 40), Vector3(0, GROUND_Y + 0.02, 0))
	# The river winding across behind, with sandy banks.
	var river: Array = []
	var bank: Array = []
	for i in 33:
		var x := lerpf(-90.0, 90.0, i / 32.0)
		var z := -22.0 + 4.0 * sin(x * 0.06)
		river.append(Vector3(x, 0.0, z))
		bank.append(Vector3(x, 0.0, z))
	a._put(a._toon("kr_bank", Color("c8b07a"), 0.0), a._tube(bank, 5.8, 6), Vector3(0, GROUND_Y + 0.02, 0), 0.0, Vector3(1.0, 0.012, 1.0))
	a._put(a._toon("kr_river", Color("4aa8b8"), 0.0), a._tube(river, 4.6, 6), Vector3(0, GROUND_Y + 0.05, 0), 0.0, Vector3(1.0, 0.012, 1.0))
	var glint := a._toon("kr_glint", Color("bfeef2"), 0.0)
	for k in 12:
		var x := a._rng.randf_range(-40.0, 40.0)
		a._put(glint, a._box(Vector3(a._rng.randf_range(1.0, 2.6), 0.03, 0.18)), Vector3(x, GROUND_Y + 0.12, -22.0 + 4.0 * sin(x * 0.06) + a._rng.randf_range(-2.5, 2.5)))
	# A jetty and a little boat.
	var jetty := Vector3(8.0, 0, -17.0)
	for k in 4:
		for side: float in [-0.9, 0.9]:
			a._put(post, a._cyl(0.12, 0.12, 1.4, 5), jetty + Vector3(side, GROUND_Y + 0.5, -k * 1.4))
	a._put(keys["floor"], a._box(Vector3(2.2, 0.16, 5.6)), jetty + Vector3(0, GROUND_Y + 1.1, -2.1))
	var boat := Vector3(3.5, 0, -22.5)
	a._put(a._toon("kr_boat", Color("2f6bd8"), 0.05), a._lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.55, 0.05), Vector2(0.7, 0.5), Vector2(0.0, 0.5)]), 8),
		boat + Vector3(0, GROUND_Y + 0.05, 0), 0.0, Vector3(1.0, 1.0, 4.0))
	a._put(a._toon("kr_boat_rim", Color("e8342c"), 0.03), a._box(Vector3(1.4, 0.12, 5.4)), boat + Vector3(0, GROUND_Y + 0.55, 0))
	# Stilt houses on the near bank and across the river.
	var n := 0
	for at in a._ring(10, 20.0, 24.0):
		if a._in_front(at) or at.z < -12.0:
			continue
		stilt_house(a, at, keys, walls[n % walls.size()])
		n += 1
	for x: float in [-30.0, -16.0, 14.0, 28.0, 42.0, -44.0]:
		var at := Vector3(x + a._rng.randf_range(-2.0, 2.0), 0, -34.0 + a._rng.randf_range(-3.0, 3.0))
		stilt_house(a, at, keys, walls[n % walls.size()])
		n += 1
	# Palms, banana plants and hibiscus.
	var trunk := a._toon("kr_palm", Color("a8783a"), 0.04)
	var frond := a._toon("kr_frond", Color("3faa4a"), 0.04)
	var nut := a._toon("kr_nut", Color("6a4a22"), 0.03)
	for at in a._ring(16, 14.0, 30.0):
		if not a._in_front(at) and absf(at.z + 22.0) > 7.0:
			a._palm(at, a._rng.randf_range(6.0, 8.5), trunk, frond, nut)
	var banana := a._toon("kr_banana", Color("8ab84a"), 0.04)
	var banana_leaf := a._toon("kr_banana_leaf", Color("4fb04a"), 0.05)
	for at in a._arc_ring(10, 12.5, 16.0, 0.0, TAU):
		if not a._in_front(at):
			banana_plant(a, at, a._rng.randf_range(0.9, 1.2), banana, banana_leaf)
	var bush := a._toon("kr_bush", Color("2f8a3a"), 0.05)
	var hibiscus := a._toon("kr_hibiscus", Color("e8243e"), 0.03)
	for at in a._arc_ring(14, 11.5, 13.0, 0.0, TAU):
		if a._in_front(at):
			continue
		a._put(bush, ball(), at + Vector3(0, GROUND_Y + 0.4, 0), 0.0, Vector3(1.1, 0.8, 1.1))
		for k in 4:
			var ang := TAU * k / 4.0 + a._rng.randf()
			a._put(hibiscus, a._sphere(0.22), at + Vector3(cos(ang) * 0.8, GROUND_Y + 0.75, sin(ang) * 0.8), 0.0, Vector3(1.0, 0.5, 1.0))
	# Rainforest giants and green hills behind the village.
	var bark := a._toon("kr_bark", Color("8a7a6a"), 0.05)
	var crowns := [a._toon("kr_crown_a", Color("2f7a3a"), 0.06), a._toon("kr_crown_b", Color("3f9a4a"), 0.06), a._toon("kr_crown_c", Color("1f6a3a"), 0.06)]
	for at in a._ring(14, 46.0, 56.0):
		if not a._in_front(at):
			jungle_tree(a, at, a._rng.randf_range(1.0, 1.4), bark, crowns)
	far_hills(a, crowns, 9, 70.0, 84.0, 12.0, 20.0)
	# Moon kites flying high over the village.
	var string := a._toon("kr_string", Color("f6efe0"), 0.0)
	var kites := [[a._toon("kr_kite_a1", Color("1d3a8a"), 0.06), a._toon("kr_kite_a2", Color("ffcf3f"), 0.04), a._toon("kr_kite_a3", Color("e8243e"), 0.03)],
		[a._toon("kr_kite_b1", Color("8a1a2e"), 0.06), a._toon("kr_kite_b2", Color("3ac8b8"), 0.04), a._toon("kr_kite_b3", Color("fff6e4"), 0.03)],
		[a._toon("kr_kite_c1", Color("1f6a3a"), 0.06), a._toon("kr_kite_c2", Color("ff8a1f"), 0.04), a._toon("kr_kite_c3", Color("ffcf3f"), 0.03)]]
	var spots := [Vector3(-14.0, 20.0, -40.0), Vector3(10.0, 25.0, -48.0), Vector3(26.0, 18.0, -30.0)]
	for k in 3:
		var at: Vector3 = spots[k]
		sky_kite(a, at, 2.6, kites[k], string, Vector3(at.x * 0.6, GROUND_Y, -24.0))


## One half of a split gate (candi bentar): a tall stepped tower of brick and grey stone, cut
## clean on its inner face; `side` -1 for the left half, 1 for the right. `at` is the middle of the
## gap; the gate faces +z.
static func split_gate_half(a: Arena3D, at: Vector3, side: float, h: float, brick: String, stone: String, gold: String) -> void:
	var gap := 1.7
	var base := at + Vector3(0, GROUND_Y, 0)
	var y := 0.0
	var tiers := [[4.2, 2.6], [3.6, 2.0], [3.0, 1.7], [2.5, 1.4], [2.0, 1.2], [1.5, 1.0], [1.0, 0.8]]
	var scale := h / 10.7
	for k in tiers.size():
		var w: float = tiers[k][0] * scale
		var th: float = tiers[k][1] * scale
		var cx: float = side * (gap + w * 0.5)
		a._put(brick if k % 2 == 0 else stone, a._box(Vector3(w, th, 3.2 * scale * (1.0 - k * 0.06))), base + Vector3(cx, y + th * 0.5, 0))
		a._put(stone, a._box(Vector3(w + 0.3 * scale, 0.25 * scale, 3.4 * scale * (1.0 - k * 0.06))), base + Vector3(cx, y + th, 0))
		# Little stepped spurs on the outer side of each tier.
		a._put(stone, a._cyl(0.0, 0.32 * scale, 0.8 * scale, 4), base + Vector3(side * (gap + w), y + th + 0.4 * scale, 1.3 * scale), PI / 4.0)
		a._put(stone, a._cyl(0.0, 0.32 * scale, 0.8 * scale, 4), base + Vector3(side * (gap + w), y + th + 0.4 * scale, -1.3 * scale), PI / 4.0)
		y += th + 0.25 * scale
	a._put(gold, a._cyl(0.0, 0.4 * scale, 1.4 * scale, 6), base + Vector3(side * (gap + 0.5 * scale), y + 0.7 * scale, 0))


## A tiered shrine tower (meru): a brick base and `tiers` thatched square roofs shrinking upward.
static func meru(a: Arena3D, at: Vector3, tiers: int, s: float, brick: String, thatch: String, wood: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(brick, a._box(Vector3(5.0, 2.4, 5.0) * s), base + Vector3(0, 1.2 * s, 0))
	a._put(wood, a._box(Vector3(3.6, 2.2, 3.6) * s), base + Vector3(0, 3.5 * s, 0))
	var y := 4.6 * s
	for k in tiers:
		var w := lerpf(6.4, 2.4, float(k) / maxf(tiers - 1, 1)) * s
		a._put(thatch, a._cyl(w * 0.42, w * 0.71, 0.9 * s, 4), base + Vector3(0, y + 0.45 * s, 0), PI / 4.0)
		a._put(wood, a._box(Vector3(w * 0.5, 0.5 * s, w * 0.5)), base + Vector3(0, y + 1.15 * s, 0))
		y += 1.4 * s
	a._put(thatch, a._cyl(0.0, 0.9 * s, 1.2 * s, 4), base + Vector3(0, y + 0.6 * s, 0), PI / 4.0)


## A penjor: a tall bamboo pole that arcs over at the top, hung with a woven ornament and streamers.
static func penjor(a: Arena3D, at: Vector3, lean: Vector3, h: float, bamboo: String, palm: String, accent: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var pts: Array = []
	for k in 7:
		var t := k / 6.0
		pts.append(base + Vector3(0, h * t, 0) + lean * pow(t, 3.0) * h * 0.45 - Vector3(0, pow(t, 4.0) * h * 0.18, 0))
	a._put(bamboo, a._tube(pts, 0.12, 5, 0.4), Vector3.ZERO)
	var tip: Vector3 = pts[6]
	a._put(palm, a._lathe(PackedVector2Array([Vector2(0.0, -0.9), Vector2(0.4, -0.5), Vector2(0.45, -0.1), Vector2(0.0, 0.2)]), 8), tip - Vector3(0, 0.3, 0))
	a._put(accent, a._sphere(0.18), tip - Vector3(0, 1.3, 0))
	for k in 4:
		var y := h * (0.35 + k * 0.12)
		var p := base + Vector3(0, y, 0) + lean * pow(y / h, 3.0) * h * 0.45
		a._put(palm, a._box(Vector3(0.06, 1.1, 0.5)), p + lean.normalized() * 0.3 - Vector3(0, 0.5, 0), atan2(lean.x, lean.z))


## A frangipani tree: a crooked grey trunk forking into stubby branches, each tipped with leaves
## and a cluster of white-and-yellow blossoms.
static func frangipani_tree(a: Arena3D, at: Vector3, s: float, bark: String, leaf: String, petal: String, heart: String) -> void:
	var rng := a._rng
	var base := at + Vector3(0, GROUND_Y, 0)
	var fork := base + Vector3(rng.randf_range(-0.4, 0.4), 1.8 * s, rng.randf_range(-0.4, 0.4))
	a._put(bark, a._tube([base, base + Vector3(0, 0.9 * s, 0), fork], 0.28 * s, 6, 0.7), Vector3.ZERO)
	for k in 5:
		var ang := TAU * k / 5.0 + rng.randf() * 0.5
		var tip := fork + Vector3(cos(ang) * 1.6 * s, rng.randf_range(0.8, 1.6) * s, sin(ang) * 1.6 * s)
		a._put(bark, a._tube([fork, fork.lerp(tip, 0.5) + Vector3(0, 0.2, 0), tip], 0.14 * s, 5, 0.7), Vector3.ZERO)
		a._put(leaf, ball(), tip + Vector3(0, 0.25 * s, 0), ang, Vector3(1.0, 0.45, 1.0) * s)
		for n in 3:
			var p := tip + Vector3(rng.randf_range(-0.4, 0.4), 0.55 * s, rng.randf_range(-0.4, 0.4))
			a._put(petal, ball(0.2 * s), p, 0.0, Vector3(1.0, 0.55, 1.0))
			a._put(heart, a._bead(0.08 * s), p + Vector3(0, 0.1 * s, 0))


## A bell-shaped stupa on a square base, in a plain generic style.
static func stupa(a: Arena3D, at: Vector3, s: float, stone: String, dark: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(stone, a._box(Vector3(3.0, 0.7, 3.0) * s), base + Vector3(0, 0.35 * s, 0))
	a._put(stone, a._lathe(PackedVector2Array([Vector2(1.2, 0.0), Vector2(1.25, 0.4), Vector2(1.05, 1.3), Vector2(0.55, 1.95), Vector2(0.0, 2.1)]), 12),
		base + Vector3(0, 0.7 * s, 0), 0.0, Vector3.ONE * s)
	for k in 8:
		var ang := TAU * k / 8.0
		a._put(dark, a._box(Vector3(0.16, 0.24, 0.1) * s), base + Vector3(cos(ang) * 1.1 * s, 1.5 * s, sin(ang) * 1.1 * s), -ang + PI / 2.0)
	a._put(stone, a._box(Vector3(0.6, 0.5, 0.6) * s), base + Vector3(0, 2.95 * s, 0))
	a._put(stone, a._cyl(0.0, 0.22 * s, 1.0 * s, 6), base + Vector3(0, 3.7 * s, 0))


# --- Island Gates (Indonesia) ---------------------------------------------------------------------

static func _island_gates(a: Arena3D) -> void:
	# An island temple court at golden hour: a tall split gate of brick and grey stone frames the
	# way in, tiered thatched shrine towers rise in the court behind, penjor poles arc over the
	# path, frangipani trees bloom, three bell-shaped stupas stand on a terrace, rice terraces climb
	# the hills and a volcano smokes far away.
	var brick := a._toon("ig_brick", Color("b8583a"), 0.06)
	var stone := a._toon("ig_stone", Color("8e8a7a"), 0.06)
	var stone_lt := a._toon("ig_stone_lt", Color("b4ae9a"), 0.05)
	var gold := a._toon("ig_gold", Color("e8b43a"), 0.04)
	var thatch := a._toon("ig_thatch", Color("3e3228"), 0.07)
	var wood := a._toon("ig_wood", Color("8a4a2a"), 0.05)
	# A court of grey stone round the table, edged with brick.
	a._put(stone_lt, a._cyl(10.8, 10.8, 0.03, 40), Vector3(0, GROUND_Y + 0.015, 0))
	a._put(brick, a._torus(10.6, 11.3, 48), Vector3(0, GROUND_Y + 0.035, 0), 0.0, Vector3(1.0, 0.03, 1.0))
	# The path of stone slabs out to the split gate.
	for k in 6:
		a._put(stone, a._box(Vector3(2.6, 0.1, 1.3)), Vector3(0, GROUND_Y + 0.05, -11.8 - k * 1.6))
	for k in 5:
		a._put(stone_lt, a._box(Vector3(4.2, 0.35, 0.9)), Vector3(0, GROUND_Y + 0.17 + k * 0.35, -21.0 - k * 0.9))
	# The split gate.
	for side: float in [-1.0, 1.0]:
		split_gate_half(a, Vector3(0, 0, -22.0), side, 11.5, brick, stone, gold)
	# Low brick walls running off from the gate.
	for side: float in [-1.0, 1.0]:
		a._put(brick, a._box(Vector3(18.0, 2.4, 1.2)), Vector3(side * 15.0, GROUND_Y + 1.2, -22.5))
		a._put(stone, a._box(Vector3(18.4, 0.4, 1.5)), Vector3(side * 15.0, GROUND_Y + 2.5, -22.5))
		for k in 5:
			a._put(stone, a._cyl(0.0, 0.35, 0.9, 4), Vector3(side * (7.5 + k * 3.6), GROUND_Y + 3.1, -22.5), PI / 4.0)
	# Shrine towers and a pavilion in the court behind.
	meru(a, Vector3(-9.0, 0, -36.0), 7, 1.0, brick, thatch, wood)
	meru(a, Vector3(7.0, 0, -40.0), 5, 0.9, brick, thatch, wood)
	meru(a, Vector3(17.0, 0, -33.0), 3, 0.8, brick, thatch, wood)
	var red := a._toon("ig_red", Color("c8342d"), 0.04)
	var bale := Vector3(-1.0, 0, -31.0)
	a._put(stone, a._box(Vector3(6.0, 1.0, 4.4)), bale + Vector3(0, GROUND_Y + 0.5, 0))
	for x: float in [-2.4, 2.4]:
		for z: float in [-1.6, 1.6]:
			a._put(red, a._cyl(0.16, 0.16, 2.6, 6), bale + Vector3(x, GROUND_Y + 2.3, z))
	a._put(thatch, roof(3.6, 2.8, [[0.8, 0.8], [1.8, 1.8], [2.8, 2.4]], 0.2), bale + Vector3(0, GROUND_Y + 3.6, 0))
	# Penjor poles arcing over the path and round the court.
	var bamboo := a._toon("ig_bamboo", Color("c8b060"), 0.04)
	var palm_leaf := a._toon("ig_janur", Color("f0e09a"), 0.04)
	var accents := [red, a._toon("ig_white", Color("fffaf0"), 0.03), gold]
	for k in 4:
		for side: float in [-1.0, 1.0]:
			penjor(a, Vector3(side * 3.6, 0, -11.5 - k * 2.6), Vector3(-side, 0, 0.2), 7.0, bamboo, palm_leaf, accents[k % 3])
	for at in a._arc_ring(8, 12.0, 13.0, PI * 0.05, PI * 0.95):
		if not a._in_front(at):
			penjor(a, at, -at.normalized(), 7.5, bamboo, palm_leaf, accents[a._rng.randi() % 3])
	# Frangipani trees.
	var bark := a._toon("ig_bark", Color("8a8478"), 0.05)
	var leaf := a._toon("ig_leaf", Color("3f8a3a"), 0.05)
	var petal := a._toon("ig_petal", Color("fffaf0"), 0.04)
	var heart := a._toon("ig_heart", Color("ffcf3f"), 0.02)
	for at: Vector3 in [Vector3(-13.0, 0, -13.0), Vector3(13.5, 0, -14.0), Vector3(-17.0, 0, 6.0), Vector3(17.5, 0, 5.0), Vector3(-22.0, 0, -6.0), Vector3(22.0, 0, -8.0)]:
		frangipani_tree(a, at, a._rng.randf_range(1.0, 1.3), bark, leaf, petal, heart)
	# Three stupas on a terrace to the left.
	var terrace := Vector3(-27.0, 0, -18.0)
	a._put(stone, a._box(Vector3(14.0, 1.6, 6.0)), terrace + Vector3(0, GROUND_Y + 0.8, 0), 0.4)
	for k in 3:
		stupa(a, terrace + Vector3(-4.0 + k * 4.0, 1.6, 0).rotated(Vector3.UP, 0.4), 1.0, stone_lt, stone)
	# Palms, rice terraces on the hills to the right, and a volcano far off.
	var trunk := a._toon("ig_palm", Color("a8783a"), 0.04)
	var frond := a._toon("ig_frond", Color("3faa4a"), 0.04)
	var nut := a._toon("ig_nut", Color("6a4a22"), 0.03)
	for at in a._ring(16, 28.0, 38.0):
		if not a._in_front(at):
			a._palm(at, a._rng.randf_range(6.5, 9.0), trunk, frond, nut)
	var paddy := [a._toon("ig_paddy_a", Color("7ac84a"), 0.04), a._toon("ig_paddy_b", Color("a8d860"), 0.04), a._toon("ig_paddy_c", Color("5ab040"), 0.04)]
	var hill := Vector3(44.0, 0, -36.0)
	for k in 7:
		var r := 22.0 - k * 2.8
		a._put(paddy[k % 3], a._cyl(r, r + 0.4, 1.4, 20), hill + Vector3(0, GROUND_Y + 0.7 + k * 1.4, 0), 0.0, Vector3(1.0, 1.0, 0.7))
	far_hills(a, [a._toon("ig_hill_a", Color("5aa84a"), 0.0), a._toon("ig_hill_b", Color("4a9a44"), 0.0)], 8, 70.0, 84.0, 9.0, 15.0)
	var volcano := Vector3(-40.0, 0, -110.0)
	a._put(a._toon("ig_volcano", Color("7a8a7a"), 0.0), a._cyl(5.0, 36.0, 34.0, 10), volcano + Vector3(0, GROUND_Y + 17.0, 0))
	a._put(a._toon("ig_volcano_top", Color("6a6a62"), 0.0), a._cyl(4.4, 6.0, 2.0, 10), volcano + Vector3(0, GROUND_Y + 34.6, 0))
	var smoke := a._toon("ig_smoke", Color("f2f0ec"), 0.0)
	for k in 4:
		a._put(smoke, ball(), volcano + Vector3(k * 2.5, GROUND_Y + 38.0 + k * 3.0, 0), 0.0, Vector3(4.0 + k, 2.5 + k * 0.6, 4.0))


## A scalloped (cusped) arch outline, `w` wide and `h` tall, for recesses and openings.
static func cusped_arch(w: float, h: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(w * 0.5, h * 0.55)])
	for k in 7:
		var t := k / 6.0
		var ang := lerpf(0.0, PI, t)
		var r := w * 0.5 * (0.88 if k % 2 == 1 else 1.0)
		out.append(Vector2(cos(ang) * r, h * 0.55 + sin(ang) * r * (h * 0.45 / (w * 0.5))))
	out.append(Vector2(-w * 0.5, h * 0.55))
	return out


## A rooftop pavilion (chhatri): four slim pillars under a little dome with a gold tip.
static func chhatri(a: Arena3D, at: Vector3, s: float, stone: String, dome: String, gold: String) -> void:
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.7, 0.7]:
			a._put(stone, a._cyl(0.1 * s, 0.12 * s, 1.6 * s, 6), at + Vector3(x * s, 0.8 * s, z * s))
	a._put(stone, a._box(Vector3(1.9, 0.25, 1.9) * s), at + Vector3(0, 1.72 * s, 0))
	a._put(dome, a._lathe(PackedVector2Array([Vector2(0.85, 0.0), Vector2(0.95, 0.25), Vector2(0.8, 0.7), Vector2(0.4, 1.05), Vector2(0.0, 1.15)]), 10),
		at + Vector3(0, 1.84 * s, 0), 0.0, Vector3.ONE * s)
	a._put(gold, a._cyl(0.0, 0.1 * s, 0.6 * s, 5), at + Vector3(0, 3.25 * s, 0))


## A toy-like decorated elephant facing `yaw`: grey body, a painted face, a red and gold cloth.
static func decorated_elephant(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["hide"], ball(), base + Vector3(0, 2.6 * s, 0), yaw, Vector3(1.5, 1.35, 2.0) * s)
	for fx: float in [-0.9, 0.9]:
		for sx: float in [-0.6, 0.6]:
			a._put(keys["hide"], a._cyl(0.38 * s, 0.42 * s, 1.8 * s, 8), base + f * fx * s + side * sx * s + Vector3(0, 0.9 * s, 0))
			a._put(keys["nail"], a._cyl(0.43 * s, 0.43 * s, 0.15 * s, 8), base + f * fx * s + side * sx * s + Vector3(0, 0.08 * s, 0))
	var head := base + f * 1.8 * s + Vector3(0, 3.2 * s, 0)
	a._put(keys["hide"], ball(), head, yaw, Vector3(1.0, 1.0, 0.9) * s)
	for sx: float in [-1.0, 1.0]:
		a._put(keys["hide"], ball(), head + side * sx * 0.95 * s - f * 0.2 * s, yaw, Vector3(0.15, 0.9, 0.75) * s)
		a._put(keys["ink"], a._sphere(0.1 * s), head + side * sx * 0.45 * s + f * 0.7 * s + Vector3(0, 0.15 * s, 0))
		a._put(keys["tusk"], a._tube([head + side * sx * 0.35 * s + f * 0.7 * s - Vector3(0, 0.45 * s, 0), head + side * sx * 0.4 * s + f * 1.3 * s - Vector3(0, 0.6 * s, 0),
			head + side * sx * 0.35 * s + f * 1.6 * s - Vector3(0, 0.3 * s, 0)], 0.1 * s, 5, 0.4), Vector3.ZERO)
	a._put(keys["hide"], a._tube([head + f * 0.8 * s, head + f * 1.3 * s - Vector3(0, 0.9 * s, 0), head + f * 1.4 * s - Vector3(0, 2.0 * s, 0),
		head + f * 1.7 * s - Vector3(0, 2.6 * s, 0)], 0.3 * s, 7, 0.45), Vector3.ZERO)
	a._put(keys["paint"], a._slab(PackedVector2Array([Vector2(0.0, 0.5), Vector2(0.35, 0.0), Vector2(0.0, -0.9), Vector2(-0.35, 0.0)]), 0.1), head + f * 0.85 * s + Vector3(0, 0.15 * s, 0), yaw, Vector3.ONE * s)
	a._put(keys["cloth"], a._box(Vector3(2.4, 0.12, 2.6) * s), base + Vector3(0, 3.9 * s, -0.1 * s) - f * 0.1 * s, yaw)
	for sx: float in [-1.0, 1.0]:
		a._put(keys["cloth"], a._box(Vector3(0.12, 1.4, 2.4) * s), base + side * sx * 1.25 * s + Vector3(0, 3.2 * s, 0) - f * 0.1 * s, yaw)
		a._put(keys["gold"], a._box(Vector3(0.14, 0.2, 2.5) * s), base + side * sx * 1.26 * s + Vector3(0, 2.5 * s, 0) - f * 0.1 * s, yaw)
	a._put(keys["gold"], a._box(Vector3(1.0, 0.7, 0.12) * s), head + f * 0.75 * s + Vector3(0, 0.75 * s, 0), yaw)
	a._put(keys["hide"], a._tube([base - f * 1.9 * s + Vector3(0, 2.8 * s, 0), base - f * 2.2 * s + Vector3(0, 1.8 * s, 0)], 0.08 * s, 4), Vector3.ZERO)


# --- Palace Courtyard (India) ---------------------------------------------------------------------

static func _palace_courtyard(a: Arena3D) -> void:
	# A palace courtyard at dusk on the festival of lights: pink sandstone walls with scalloped arches,
	# balconies and little domed rooftop pavilions, a great gateway under a dome, colonnades on the
	# sides strung with marigold garlands, a giant rangoli round the table ringed with glowing clay
	# lamps, hanging star lanterns and a painted elephant standing by.
	var sand := a._toon("pc_sand", Color("e09a72"), 0.07)
	var sand_lt := a._toon("pc_sand_lt", Color("f0c0a0"), 0.05)
	var shade := a._toon("pc_shade", Color("6a3a3a"), 0.0)
	var dome := a._toon("pc_dome", Color("f6e6d8"), 0.06)
	var gold := a._toon("pc_gold", Color("f0b830"), 0.04)
	var lamp := a._glow("pc_lamp", Color("ffc04a"), 1.8)
	var window := a._glow("pc_window", Color("ffb860"), 1.4)
	# The courtyard floor and the rangoli round the table.
	a._put(sand_lt, a._cyl(11.4, 11.4, 0.03, 40), Vector3(0, GROUND_Y + 0.015, 0))
	var powders := [a._toon("pc_pink", Color("ff3d8a"), 0.0), a._toon("pc_orange", Color("ff8a1f"), 0.0), a._toon("pc_yellow", Color("ffd23f"), 0.0),
		a._toon("pc_green", Color("27b86a"), 0.0), a._toon("pc_blue", Color("2f8ae8"), 0.0), a._toon("pc_violet", Color("8a4ad6"), 0.0)]
	var dots := a._toon("pc_dots", Color("fffaf0"), 0.0)
	for k in 4:
		var r := 7.2 + k * 0.85
		a._put(powders[k], a._torus(r - 0.32, r + 0.32, 56), Vector3(0, GROUND_Y + 0.035, 0), 0.0, Vector3(1.0, 0.025, 1.0))
	for k in 24:
		var ang := TAU * k / 24.0
		a._put(powders[(k % 3) + 3], ball(), Vector3(cos(ang) * 10.6, GROUND_Y + 0.035, sin(ang) * 10.6), -ang, Vector3(0.8, 0.012, 0.45))
		a._put(dots, a._bead(0.12), Vector3(cos(ang + 0.13) * 9.95, GROUND_Y + 0.035, sin(ang + 0.13) * 9.95), 0.0, Vector3(1.0, 0.08, 1.0))
	# Clay lamps all round the edge of the courtyard.
	var clay := a._toon("pc_clay", Color("b8583a"), 0.03)
	for k in 36:
		var ang := TAU * k / 36.0
		var at := Vector3(cos(ang) * 11.6, GROUND_Y, sin(ang) * 11.6)
		if not a._off_tables(at, 0.3):
			continue
		a._put(clay, a._lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.22, 0.04), Vector2(0.28, 0.16), Vector2(0.0, 0.14)]), 6), at)
		a._put(lamp, a._cyl(0.0, 0.07, 0.22, 4), at + Vector3(0, 0.27, 0))
	# The palace across the court, kept low so its domes stay in view: a long sandstone front with a
	# row of arches below and lit balcony windows above, little domed pavilions on the roof, and a
	# gateway between two slim towers under a broad dome.
	var p := Vector3(0, 0, -32.0)
	a._put(sand, a._box(Vector3(56.0, 7.0, 6.0)), p + Vector3(0, GROUND_Y + 3.5, 0))
	a._put(sand_lt, a._box(Vector3(56.6, 0.5, 6.6)), p + Vector3(0, GROUND_Y + 7.2, 0))
	for k in 12:
		var x := -24.75 + k * 4.5
		if absf(x) < 5.0:
			continue
		a._put(shade, a._slab(cusped_arch(2.4, 3.2), 0.2), p + Vector3(x, GROUND_Y + 0.6, 3.0))
		a._put(window if k % 2 == 0 else shade, a._slab(cusped_arch(1.6, 2.0), 0.24), p + Vector3(x, GROUND_Y + 4.3, 3.0))
		a._put(sand_lt, a._box(Vector3(2.6, 0.3, 1.2)), p + Vector3(x, GROUND_Y + 4.15, 3.5))
	for x: float in [-22.0, -13.0, 13.0, 22.0]:
		chhatri(a, p + Vector3(x, GROUND_Y + 7.45, 0), 0.95, sand_lt, dome, gold)
	# The gateway: a tall scalloped arch in a framed block between two slim towers, a dome on top.
	a._put(sand_lt, a._box(Vector3(11.0, 9.0, 7.0)), p + Vector3(0, GROUND_Y + 4.5, 0.6))
	a._put(shade, a._slab(cusped_arch(5.6, 7.4), 0.2), p + Vector3(0, GROUND_Y + 0.0, 4.12))
	a._put(window, a._slab(cusped_arch(3.8, 5.2), 0.24), p + Vector3(0, GROUND_Y + 0.0, 4.14))
	for x: float in [-4.6, 4.6]:
		a._put(sand, a._cyl(0.5, 0.6, 9.4, 8), p + Vector3(x, GROUND_Y + 4.7, 4.2))
		chhatri(a, p + Vector3(x, GROUND_Y + 9.4, 4.2), 0.6, sand_lt, dome, gold)
	a._put(sand, a._cyl(3.0, 3.2, 1.0, 16), p + Vector3(0, GROUND_Y + 9.5, 0.0))
	a._put(dome, a._lathe(PackedVector2Array([Vector2(3.1, 0.0), Vector2(3.5, 0.9), Vector2(3.3, 2.0), Vector2(2.3, 3.2), Vector2(1.0, 4.0), Vector2(0.0, 4.3)]), 16),
		p + Vector3(0, GROUND_Y + 10.0, 0.0))
	a._put(gold, a._sphere(0.3), p + Vector3(0, GROUND_Y + 14.3, 0.0))
	a._put(gold, a._cyl(0.0, 0.26, 1.6, 6), p + Vector3(0, GROUND_Y + 15.2, 0.0))
	# Colonnades down both sides of the court, strung with marigold garlands and star lanterns.
	var marigold := [a._toon("pc_marigold_o", Color("ff8a1f"), 0.03), a._toon("pc_marigold_y", Color("ffc81f"), 0.03)]
	for side: float in [-1.0, 1.0]:
		var x := side * 21.0
		a._put(sand, a._box(Vector3(4.0, 0.8, 34.0)), Vector3(x + side * 1.0, GROUND_Y + 7.2, -8.0))
		a._put(sand, a._box(Vector3(5.0, 7.0, 34.0)), Vector3(x + side * 3.0, GROUND_Y + 3.5, -8.0))
		a._put(sand_lt, a._box(Vector3(4.4, 0.5, 34.4)), Vector3(x + side * 1.0, GROUND_Y + 7.8, -8.0))
		var tops: Array = []
		for k in 8:
			var z := -23.0 + k * 4.3
			if a._in_front(Vector3(x, 0, z)):
				continue
			a._put(sand_lt, a._cyl(0.35, 0.42, 6.8, 8), Vector3(x, GROUND_Y + 3.4, z))
			a._put(shade, a._slab(cusped_arch(3.4, 5.2), 0.2), Vector3(x + side * 0.5, GROUND_Y + 0.0, z + 2.15), PI / 2.0)
			tops.append(Vector3(x, GROUND_Y + 6.5, z))
		for k in tops.size() - 1:
			var pts := a._catenary(tops[k], tops[k + 1], 1.1, 12)
			for i in pts.size():
				a._put(marigold[i % 2], a._bead(0.17), pts[i])
			a._put(lamp, a._slab(a._star_poly(5, 0.5, 0.22), 0.3), (tops[k] + tops[k + 1]) * 0.5 - Vector3(0, 2.0, 0), PI / 2.0)
	# Garlands across the gateway.
	for k in 3:
		var y := GROUND_Y + 8.2 - k * 1.0
		var pts := a._catenary(p + Vector3(-5.0, y, 4.4), p + Vector3(5.0, y, 4.4), 1.4, 16)
		for i in pts.size():
			a._put(marigold[(i + k) % 2], a._bead(0.2), pts[i])
	# A painted elephant standing by on the left, and potted trees.
	decorated_elephant(a, Vector3(-16.0, 0, -13.0), 0.6, 1.0, {"hide": a._toon("pc_hide", Color("8a90a8"), 0.06), "nail": a._toon("pc_nail", Color("f0e8dc"), 0.03),
		"ink": a._toon("pc_ink", Color("1d1736"), 0.0), "tusk": a._toon("pc_tusk", Color("fff8ec"), 0.04), "paint": a._toon("pc_paint", Color("ff3d8a"), 0.0),
		"cloth": a._toon("pc_cloth", Color("c8202e"), 0.05), "gold": gold})
	var pot := a._toon("pc_pot", Color("c8643a"), 0.04)
	var leaves := [a._toon("pc_leaf_a", Color("3a8a3a"), 0.05), a._toon("pc_leaf_b", Color("4fa04a"), 0.05)]
	for at in a._arc_ring(6, 13.5, 14.5, PI * 1.1, PI * 1.9):
		a._put(pot, a._lathe(PackedVector2Array([Vector2(0.4, 0.0), Vector2(0.6, 0.5), Vector2(0.7, 0.9), Vector2(0.0, 0.9)]), 8), at + Vector3(0, GROUND_Y, 0))
		a._put(leaves[a._rng.randi() % 2], ball(), at + Vector3(0, GROUND_Y + 1.8, 0), 0.0, Vector3(1.0, 1.1, 1.0))
	# Trees and hills beyond the walls.
	var trunk := a._toon("pc_trunk", Color("6a4a32"), 0.04)
	for at in a._ring(14, 40.0, 50.0):
		if not a._in_front(at):
			a._round_tree(at, a._rng.randf_range(2.0, 2.8), trunk, leaves)
	far_hills(a, [a._toon("pc_hill_a", Color("8a6a7a"), 0.0), a._toon("pc_hill_b", Color("7a5a72"), 0.0)], 8, 72.0, 86.0, 8.0, 14.0)


## A saguaro cactus: a ribbed column with upturned arms.
static func saguaro(a: Arena3D, at: Vector3, h: float, green: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(green, a._capsule(0.45, h), base + Vector3(0, h * 0.5, 0))
	for k in 2:
		var ang := a._rng.randf() * TAU
		var out := Vector3(cos(ang), 0, sin(ang))
		var y := h * a._rng.randf_range(0.4, 0.6)
		a._put(green, a._tube([base + Vector3(0, y, 0) + out * 0.3, base + Vector3(0, y, 0) + out * 1.2, base + Vector3(0, y + 1.6, 0) + out * 1.3], 0.32, 6), Vector3.ZERO)
		a._put(green, a._sphere(0.32), base + Vector3(0, y + 1.6, 0) + out * 1.3)


## An agave: a rosette of stiff pointed leaves.
static func agave(a: Arena3D, at: Vector3, s: float, green: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 9:
		var ang := TAU * k / 9.0 + a._rng.randf() * 0.3
		var out := Vector3(cos(ang), 0, sin(ang))
		a._put_along(green, a._cyl(0.0, 0.25 * s, 1.8 * s, 4), base + out * 0.5 * s + Vector3(0, 0.7 * s, 0), out, 0.7 + (k % 3) * 0.2)


## A string of cut-paper banners from a to b in turns of colour.
static func papel_picado(a: Arena3D, p0: Vector3, p1: Vector3, sag: float, rope: String, flags: Array, count: int, white: String) -> void:
	var pts := a._catenary(p0, p1, sag, 14)
	a._put(rope, a._tube(pts, 0.03, 3), Vector3.ZERO)
	var dir := p1 - p0
	var yaw := atan2(-dir.z, dir.x)
	for i in count:
		var t := (i + 0.5) / count
		var at := p0.lerp(p1, t) + Vector3(0, -sag * 4.0 * t * (1.0 - t) - 0.5, 0)
		a._put(flags[i % flags.size()], a._box(Vector3(0.75, 0.95, 0.04)), at, yaw)
		a._put(white, a._box(Vector3(0.12, 0.12, 0.05)), at + Vector3(0, 0.1, 0), yaw + PI / 4.0, Vector3.ONE, Vector3(0, 0, 0))
		a._put(white, a._box(Vector3(0.6, 0.06, 0.05)), at + Vector3(0, -0.36, 0), yaw)


# --- Hacienda Fiesta (Mexico) ---------------------------------------------------------------------

static func _hacienda_fiesta(a: Arena3D) -> void:
	# A sunset fiesta in a hacienda plaza: houses painted pink, cobalt, yellow and turquoise with
	# shady arcades, a tiled fountain, strings of papel picado zigzagging overhead, an arch of
	# marigolds, a star piñata hanging between posts, saguaros and agaves, and red mesas far away.
	var terracotta := a._toon("hf_terracotta", Color("d8845a"), 0.0)
	var cobalt := a._toon("hf_cobalt", Color("2a5ad8"), 0.04)
	var white := a._toon("hf_white", Color("fff8ec"), 0.04)
	var yellow := a._toon("hf_yellow", Color("ffc83a"), 0.04)
	var orange := a._toon("hf_orange", Color("ff8a1f"), 0.04)
	var shade := a._toon("hf_shade", Color("5a2a3a"), 0.0)
	var wood := a._toon("hf_wood", Color("7a4a2a"), 0.04)
	# A terracotta court round the table, bordered with blue-and-white tiles.
	a._put(terracotta, a._cyl(11.0, 11.0, 0.03, 40), Vector3(0, GROUND_Y + 0.015, 0))
	for k in 44:
		var ang := TAU * k / 44.0
		a._put(white if k % 2 == 0 else cobalt, a._box(Vector3(1.4, 0.02, 0.7)), Vector3(cos(ang) * 10.6, GROUND_Y + 0.034, sin(ang) * 10.6), -ang + PI / 2.0)
	# Painted houses round the plaza with arcades.
	var walls := [a._toon("hf_pink", Color("ff6a9a"), 0.06), a._toon("hf_blue", Color("3a7ae8"), 0.06), yellow,
		a._toon("hf_turquoise", Color("2ac0b0"), 0.06), orange, a._toon("hf_violet", Color("9a5ad8"), 0.06)]
	var arch := PackedVector2Array([Vector2(-1.1, 0.0), Vector2(1.1, 0.0), Vector2(1.1, 2.2)])
	for k in 9:
		var ang := PI * k / 8.0
		arch.append(Vector2(cos(ang) * 1.1, 2.2 + sin(ang) * 1.1))
	arch.append(Vector2(-1.1, 2.2))
	var n := 0
	for at in a._ring(16, 24.0, 27.0):
		if a._in_front(at):
			continue
		var yaw := atan2(at.x, at.z)
		var hf := Vector3(-sin(yaw), 0, -cos(yaw))
		var hs := Vector3(-hf.z, 0, hf.x)
		var w := a._rng.randf_range(6.0, 8.0)
		var h := a._rng.randf_range(5.0, 7.5)
		var wall: String = walls[n % walls.size()]
		a._put(wall, a._box(Vector3(w, h, 5.0)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
		a._put(white, a._box(Vector3(w + 0.3, 0.4, 5.3)), at + Vector3(0, GROUND_Y + h, 0), yaw)
		for i in 3:
			var x := -w * 0.32 + i * w * 0.32
			a._put(shade, a._slab(arch, 0.2), a._at(at, hf, hs, Vector3(x, 0.0, 2.52)), yaw)
			a._put(white, a._box(Vector3(1.0, 1.2, 0.12)), a._at(at, hf, hs, Vector3(x, h - 1.8, 2.52)), yaw)
			a._put(wood, a._box(Vector3(0.8, 1.0, 0.16)), a._at(at, hf, hs, Vector3(x, h - 1.8, 2.53)), yaw)
		n += 1
	# The tiled fountain beyond the table.
	var fountain := Vector3(0, 0, -17.0)
	for k in 8:
		var ang := TAU * k / 8.0
		a._put(white if k % 2 == 0 else cobalt, a._box(Vector3(2.3, 1.0, 0.4)), fountain + Vector3(cos(ang) * 2.8, GROUND_Y + 0.5, sin(ang) * 2.8), -ang + PI / 2.0)
	a._put(a._toon("hf_water", Color("4ac8e0"), 0.0), a._cyl(2.7, 2.7, 0.9, 16), fountain + Vector3(0, GROUND_Y + 0.45, 0))
	a._put(yellow, a._cyl(0.5, 0.7, 2.6, 8), fountain + Vector3(0, GROUND_Y + 1.3, 0))
	a._put(cobalt, a._cyl(1.3, 0.6, 0.5, 12), fountain + Vector3(0, GROUND_Y + 2.8, 0))
	a._put(white, a._cyl(0.3, 0.4, 1.0, 8), fountain + Vector3(0, GROUND_Y + 3.5, 0))
	a._put(a._glow("hf_spray", Color("dff6ff"), 1.1), a._sphere(0.5), fountain + Vector3(0, GROUND_Y + 4.2, 0), 0.0, Vector3(1.0, 1.4, 1.0))
	# An arch of marigolds over the way behind the fountain.
	var marigold := [orange, a._toon("hf_marigold_y", Color("ffb020"), 0.03)]
	var arch_pts: Array = []
	for k in 25:
		var t := k / 24.0
		arch_pts.append(Vector3(lerpf(-5.0, 5.0, t), GROUND_Y + 6.5 * sin(PI * t), -22.0))
	for k in arch_pts.size():
		a._put(marigold[k % 2], ball(), arch_pts[k], 0.0, Vector3.ONE * 0.55)
	# Papel picado zigzagging over the plaza.
	var rope := a._toon("hf_rope", Color("6a4a2a"), 0.0)
	var flags := [a._toon("hf_flag_pink", Color("ff3d8a"), 0.0), a._toon("hf_flag_orange", Color("ff8a1f"), 0.0), a._toon("hf_flag_yellow", Color("ffd23f"), 0.0),
		a._toon("hf_flag_green", Color("27c98f"), 0.0), a._toon("hf_flag_blue", Color("2f8ae8"), 0.0), a._toon("hf_flag_violet", Color("9a4ad6"), 0.0)]
	var flag_white := a._toon("hf_flag_white", Color("fff8ec"), 0.0)
	var poles: Array = []
	for k in 10:
		var ang := TAU * k / 10.0 + 0.3
		var at := Vector3(cos(ang), 0, sin(ang)) * 13.0
		if a._off_tables(at, 0.6) and not a._in_front(at):
			a._put(wood, a._cyl(0.1, 0.12, 6.4, 6), at + Vector3(0, GROUND_Y + 3.2, 0))
			poles.append(at)
	for k in poles.size():
		var p0: Vector3 = poles[k]
		var p1: Vector3 = poles[(k + 1) % poles.size()]
		if p0.distance_to(p1) < 14.0:
			papel_picado(a, p0 + Vector3(0, GROUND_Y + 6.2, 0), p1 + Vector3(0, GROUND_Y + 6.2, 0), 0.7, rope, flags, 10, flag_white)
	# A star piñata hanging between two posts on the left.
	var pin := Vector3(-16.0, 0, -8.0)
	for z: float in [-2.2, 2.2]:
		a._put(wood, a._cyl(0.14, 0.16, 7.0, 6), pin + Vector3(0, GROUND_Y + 3.5, z))
	a._put(rope, a._tube([pin + Vector3(0, GROUND_Y + 6.9, -2.2), pin + Vector3(0, GROUND_Y + 6.0, 0), pin + Vector3(0, GROUND_Y + 6.9, 2.2)], 0.04, 3), Vector3.ZERO)
	var star := pin + Vector3(0, GROUND_Y + 4.6, 0)
	a._put(a._toon("hf_pinata", Color("ff3d8a"), 0.06), a._sphere(0.9), star)
	for k in 7:
		var dir := Vector3(cos(TAU * k / 7.0), sin(TAU * k / 7.0), 0.0) if k < 5 else (Vector3.UP if k == 5 else Vector3.DOWN)
		var turn := Basis(Vector3.RIGHT, PI) if dir.y < -0.99 else Basis(Quaternion(Vector3.UP, dir))
		var cone_key: String = [orange, yellow, cobalt, flags[3], flags[5], orange, yellow][k]
		a._append(cone_key, a._cyl(0.0, 0.42, 1.5, 6), Transform3D(turn, star + dir * 1.35))
	# Saguaros, agaves and red mesas.
	var cactus := a._toon("hf_cactus", Color("4f9f55"), 0.06)
	var agave_green := a._toon("hf_agave", Color("6aa8a0"), 0.04)
	for at in a._ring(14, 32.0, 44.0):
		if not a._in_front(at):
			saguaro(a, at, a._rng.randf_range(5.0, 8.0), cactus)
	for at in a._arc_ring(10, 15.0, 19.0, 0.0, TAU):
		if not a._in_front(at):
			agave(a, at, a._rng.randf_range(0.9, 1.3), agave_green)
	var mesas := [a._toon("hf_mesa_a", Color("d9774a"), 0.1), a._toon("hf_mesa_b", Color("c8613a"), 0.1), a._toon("hf_mesa_c", Color("eb9763"), 0.1)]
	for at in a._ring(9, 70.0, 90.0):
		var r := a._rng.randf_range(8.0, 14.0)
		var y := GROUND_Y
		for i in 3:
			var hh := a._rng.randf_range(3.0, 5.0)
			a._put(mesas[i], a._cyl(r * (1.0 - i * 0.16), r * (1.0 - i * 0.12), hh, 7), at + Vector3(0, y + hh * 0.5, 0), a._rng.randf() * TAU)
			y += hh


## A hanok house facing the table: a stone base, white walls between dark timber posts, paper
## lattice windows and a curved tiled roof with upswept eaves.
static func hanok(a: Arena3D, at: Vector3, keys: Dictionary) -> void:
	var yaw := atan2(at.x, at.z)
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := a._rng.randf_range(7.0, 9.0)
	a._put(keys["stone"], a._box(Vector3(w + 1.2, 0.8, 5.6)), at + Vector3(0, GROUND_Y + 0.4, 0), yaw)
	a._put(keys["wall"], a._box(Vector3(w, 3.0, 4.4)), at + Vector3(0, GROUND_Y + 2.3, 0), yaw)
	for k in 5:
		a._put(keys["timber"], a._box(Vector3(0.25, 3.0, 0.25)), a._at(at, hf, hs, Vector3(-w * 0.5 + k * w * 0.25, 2.3, 2.25)), yaw)
	a._put(keys["timber"], a._box(Vector3(w + 0.2, 0.3, 0.3)), a._at(at, hf, hs, Vector3(0, 3.7, 2.25)), yaw)
	for k in 4:
		a._put(keys["paper"], a._box(Vector3(w * 0.18, 1.6, 0.12)), a._at(at, hf, hs, Vector3(-w * 0.375 + k * w * 0.25, 2.4, 2.26)), yaw)
	a._put(keys["tile"], WorldArenas.roof(w * 0.5 + 1.4, 3.6, [[0.5, 0.5], [1.6, 1.5], [3.6, 2.5]], 0.9), at + Vector3(0, GROUND_Y + 3.85, 0), yaw)
	a._put(keys["ridge"], a._box(Vector3(w * 0.5, 0.35, 0.5)), at + Vector3(0, GROUND_Y + 6.4, 0), yaw)


## A gate pavilion in palace style: red pillars, painted beams under the eaves and a two-tier
## curved tiled roof, on a stone base with three arched openings. Faces +z.
static func palace_gate(a: Arena3D, at: Vector3, keys: Dictionary) -> void:
	# Kept low and wide (toy proportions) so both roofs stay in view behind the table.
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["stone"], a._box(Vector3(17.0, 2.6, 6.4)), base + Vector3(0, 1.3, 0))
	a._put(keys["stone_lt"], a._box(Vector3(17.4, 0.4, 6.8)), base + Vector3(0, 2.75, 0))
	for x: float in [-5.0, 0.0, 5.0]:
		var w := 2.4 if x == 0.0 else 2.0
		var arch := PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(w * 0.5, 1.0)])
		for k in 9:
			var ang := PI * k / 8.0
			arch.append(Vector2(cos(ang) * w * 0.5, 1.0 + sin(ang) * w * 0.5))
		arch.append(Vector2(-w * 0.5, 1.0))
		a._put(keys["shade"], a._slab(arch, 0.2), base + Vector3(x, 0.0, 3.22))
	for x in [-6.0, -2.0, 2.0, 6.0]:
		for z: float in [-1.8, 1.8]:
			a._put(keys["red"], a._cyl(0.28, 0.32, 2.2, 8), base + Vector3(x, 4.05, z))
	a._put(keys["paint"], a._box(Vector3(13.6, 0.6, 4.6)), base + Vector3(0, 5.2, 0))
	for k in 14:
		a._put([keys["blue"], keys["yellow"], keys["red"], keys["white"]][k % 4], a._box(Vector3(0.7, 0.32, 0.1)), base + Vector3(-6.5 + k * 1.0, 5.2, 2.32))
	a._put(keys["tile"], WorldArenas.roof(9.0, 4.0, [[0.6, 0.35], [1.6, 0.9], [3.0, 1.3]], 1.0), base + Vector3(0, 5.5, 0))
	a._put(keys["paint"], a._box(Vector3(8.4, 1.2, 3.0)), base + Vector3(0, 7.3, 0))
	for k in 9:
		a._put([keys["blue"], keys["yellow"], keys["red"], keys["white"]][k % 4], a._box(Vector3(0.6, 0.3, 0.1)), base + Vector3(-4.0 + k * 1.0, 7.5, 1.52))
	a._put(keys["tile"], WorldArenas.roof(6.8, 3.4, [[0.6, 0.4], [1.8, 1.1], [3.4, 1.6]], 1.0), base + Vector3(0, 7.9, 0))
	a._put(keys["ridge"], a._box(Vector3(7.0, 0.4, 0.5)), base + Vector3(0, 9.55, 0))
	for x: float in [-3.6, 3.6]:
		a._put(keys["ridge"], a._cyl(0.0, 0.3, 0.8, 5), base + Vector3(x, 9.95, 0), 0.0, Vector3.ONE, Vector3(0, 0, -x * 0.08))


# --- Hanok Palace (South Korea) -------------------------------------------------------------------

static func _hanok_palace(a: Arena3D) -> void:
	# A palace court in autumn: a stone gateway carrying a two-tier pavilion with painted eaves and
	# curved tiled roofs, hanok houses and stone walls round the court, a square pond with a little
	# pavilion on stilts, red pines and maples in autumn colour, silk lanterns and blue mountains.
	var keys := {"stone": a._toon("hp_stone", Color("a8a49a"), 0.07), "stone_lt": a._toon("hp_stone_lt", Color("c8c4b8"), 0.05),
		"shade": a._toon("hp_shade", Color("3a3438"), 0.0), "red": a._toon("hp_red", Color("b8302a"), 0.05), "paint": a._toon("hp_paint", Color("2a8a6a"), 0.05),
		"blue": a._toon("hp_blue", Color("2a5ab8"), 0.03), "yellow": a._toon("hp_yellow", Color("f0c030"), 0.03), "white": a._toon("hp_white", Color("fbf7ee"), 0.03),
		"tile": a._toon("hp_tile", Color("4a4e5a"), 0.07), "ridge": a._toon("hp_ridge", Color("3a3e48"), 0.05)}
	var house := {"stone": keys["stone"], "wall": a._toon("hp_wall", Color("f6f0e2"), 0.06), "timber": a._toon("hp_timber", Color("5a3a24"), 0.04),
		"paper": a._toon("hp_paper", Color("f4e4b8"), 0.0), "tile": keys["tile"], "ridge": keys["ridge"]}
	# A court of pale granite round the table.
	a._put(keys["stone_lt"], a._cyl(11.0, 11.0, 0.04, 40), Vector3(0, GROUND_Y + 0.02, 0))
	# The palace gate behind.
	palace_gate(a, Vector3(0, 0, -26.0), keys)
	# Stone walls with tiled tops running off from the gate.
	for side: float in [-1.0, 1.0]:
		a._put(house["wall"], a._box(Vector3(22.0, 3.2, 1.2)), Vector3(side * 20.0, GROUND_Y + 1.6, -26.0))
		a._put(keys["tile"], WorldArenas.roof(11.2, 1.1, [[0.4, 0.4], [1.1, 0.8]], 0.2), Vector3(side * 20.0, GROUND_Y + 3.2, -26.0))
		for k in 5:
			a._put(keys["stone"], ball(), Vector3(side * (12.0 + k * 3.6), GROUND_Y + 1.4, -25.35), 0.0, Vector3(0.9, 0.6, 0.2))
	# Hanok houses round the court.
	for at in a._ring(10, 22.0, 25.0):
		if a._in_front(at) or at.z < -15.0:
			continue
		hanok(a, at, house)
	# The square pond and its pavilion on stilts.
	var pond := Vector3(17.0, 0, -9.0)
	a._put(keys["stone"], a._box(Vector3(10.0, 0.3, 8.0)), pond + Vector3(0, GROUND_Y + 0.1, 0))
	a._put(a._toon("hp_water", Color("4a9ab0"), 0.0), a._box(Vector3(9.0, 0.32, 7.0)), pond + Vector3(0, GROUND_Y + 0.12, 0))
	var pad := a._toon("hp_pad", Color("4f8a3a"), 0.0)
	for k in 6:
		a._put(pad, a._cyl(0.45, 0.45, 0.04, 10), pond + Vector3(a._rng.randf_range(-4.0, 4.0), GROUND_Y + 0.3, a._rng.randf_range(-3.0, 3.0)))
	var pav := pond + Vector3(1.0, 0, -0.5)
	for x: float in [-1.4, 1.4]:
		for z: float in [-1.4, 1.4]:
			a._put(keys["stone"], a._box(Vector3(0.5, 1.4, 0.5)), pav + Vector3(x, GROUND_Y + 0.7, z))
			a._put(keys["red"], a._cyl(0.15, 0.17, 2.6, 6), pav + Vector3(x, GROUND_Y + 2.9, z))
	a._put(house["timber"], a._box(Vector3(3.8, 0.3, 3.8)), pav + Vector3(0, GROUND_Y + 1.55, 0))
	a._put(keys["paint"], a._box(Vector3(3.4, 0.5, 3.4)), pav + Vector3(0, GROUND_Y + 4.25, 0))
	a._put(keys["tile"], WorldArenas.roof(2.6, 2.6, [[0.4, 0.4], [1.2, 1.2], [2.4, 1.9]], 0.6), pav + Vector3(0, GROUND_Y + 4.5, 0))
	# Silk lanterns at the gate: blue tops over red skirts.
	var lamp_red := a._glow("hp_lamp_red", Color("ff5a4a"), 1.4)
	var lamp_blue := a._glow("hp_lamp_blue", Color("5a8aff"), 1.3)
	for x: float in [-4.0, 0.0, 4.0]:
		var at := Vector3(x, GROUND_Y + 4.1, -22.4)
		a._put(lamp_blue, a._cyl(0.35, 0.45, 0.4, 8), at + Vector3(0, 0.35, 0))
		a._put(lamp_red, a._cyl(0.45, 0.35, 0.7, 8), at - Vector3(0, 0.2, 0))
		a._put(keys["yellow"], a._cyl(0.08, 0.08, 0.5, 4), at - Vector3(0, 0.8, 0))
	# Red pines and autumn maples.
	var pine_bark := a._toon("hp_pine_bark", Color("a8583a"), 0.05)
	var pine := a._toon("hp_pine", Color("2f6a46"), 0.06)
	var pine_hi := a._toon("hp_pine_hi", Color("4a8a5a"), 0.05)
	for at: Vector3 in [Vector3(-14.0, 0, -15.0), Vector3(-19.0, 0, -4.0), Vector3(12.0, 0, -18.0), Vector3(-10.0, 0, -32.0), Vector3(14.0, 0, -34.0)]:
		garden_pine(a, at, a._rng.randf_range(1.2, 1.5), pine_bark, [pine, pine_hi])
	var maple_trunk := a._toon("hp_maple_trunk", Color("5a3a2a"), 0.04)
	var maples := [a._toon("hp_maple_red", Color("e0402a"), 0.06), a._toon("hp_maple_orange", Color("ff8a2a"), 0.06), a._toon("hp_maple_gold", Color("f0b030"), 0.06)]
	for at in a._ring(14, 30.0, 38.0):
		if not a._in_front(at):
			a._round_tree(at, a._rng.randf_range(2.0, 2.8), maple_trunk, maples)
	# Blue mountains behind, layer on layer.
	var ridges := [a._toon("hp_ridge_a", Color("6a8aa8"), 0.0), a._toon("hp_ridge_b", Color("8aa4bc"), 0.0), a._toon("hp_ridge_c", Color("a8bcd0"), 0.0)]
	for layer in 3:
		for k in 5:
			var ang := PI * 1.15 + k * PI * 0.18 + layer * 0.07
			var at := Vector3(cos(ang), 0, sin(ang)) * (70.0 + layer * 22.0)
			a._put(ridges[layer], a._cyl(0.0, 22.0 + layer * 6.0, 22.0 + layer * 6.0, 6), at + Vector3(0, GROUND_Y + 10.0 + layer * 2.0, 0), a._rng.randf() * TAU)


## A temple hall in a generic Thai style: a white body on a stepped platform, three layers of steep
## gable roofs in red and green edged with gold, horn-like gold finials at the gable tips and gold
## gable boards. Faces +z.
static func spire_hall(a: Arena3D, at: Vector3, s: float, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["white"], a._box(Vector3(16.0, 1.6, 26.0) * s), base + Vector3(0, 0.8 * s, 0))
	for k in 4:
		a._put(keys["white"], a._box(Vector3(6.0, 0.4, 0.9) * s), base + Vector3(0, (0.2 + k * 0.4) * s, (13.4 + (3 - k) * 0.9) * s))
	a._put(keys["white"], a._box(Vector3(12.0, 6.0, 22.0) * s), base + Vector3(0, 4.6 * s, 0))
	for k in 5:
		var z := (-8.0 + k * 4.0) * s
		for side: float in [-1.0, 1.0]:
			a._put(keys["gold"], a._box(Vector3(0.2, 3.0, 1.6) * s), base + Vector3(side * 6.02 * s, 4.4 * s, z))
	for x: float in [-4.0, -1.4, 1.4, 4.0]:
		a._put(keys["gold"], a._cyl(0.4 * s, 0.45 * s, 6.0 * s, 8), base + Vector3(x * s, 4.6 * s, 11.6 * s))
	a._put(keys["gold"], a._box(Vector3(2.4, 4.0, 0.2) * s), base + Vector3(0, 3.6 * s, 11.02 * s))
	for tier in 3:
		var w := (13.0 - tier * 2.6) * s
		var h := (5.0 - tier * 0.6) * s
		var y := (7.6 + tier * 1.4) * s
		var z := (-1.0 + tier * 0.0) * s
		var run := (24.0 - tier * 5.0) * s
		var gable := PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(0.0, h)])
		a._put(keys["roof_a"] if tier % 2 == 0 else keys["roof_b"], a._slab(gable, run), base + Vector3(0, y, z - run * 0.5))
		var front := base + Vector3(0, y, z + run * 0.5 + 0.05 * s)
		a._put(keys["gold"], a._slab(PackedVector2Array([Vector2(-w * 0.42, 0.2 * s), Vector2(w * 0.42, 0.2 * s), Vector2(0.0, h * 0.86)]), 0.2 * s), front)
		a._put(keys["red"], a._slab(PackedVector2Array([Vector2(-w * 0.3, 0.6 * s), Vector2(w * 0.3, 0.6 * s), Vector2(0.0, h * 0.62)]), 0.24 * s), front)
		for side: float in [-1.0, 1.0]:
			a._put(keys["gold"], a._box(Vector3(0.3 * s, 0.3 * s, run + 0.3 * s)), base + Vector3(side * w * 0.5, y + 0.1 * s, z))
		var tip := front + Vector3(0, h + 0.1 * s, 0)
		a._put(keys["gold"], a._tube([tip, tip + Vector3(0, 1.0, 0.3) * s, tip + Vector3(0, 1.6, -0.2) * s, tip + Vector3(0, 1.4, -0.6) * s], 0.18 * s, 5, 0.3), Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			var eave := front + Vector3(side * w * 0.5, 0.1 * s, 0)
			a._put(keys["gold"], a._tube([eave, eave + Vector3(side * 0.5, 0.6, 0.3) * s, eave + Vector3(side * 0.4, 1.1, 0.1) * s], 0.12 * s, 4, 0.3), Vector3.ZERO)


## A bell-shaped chedi: square terraces, a white bell and a tall ringed gold spire.
static func chedi(a: Arena3D, at: Vector3, s: float, white: String, gold: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 3:
		a._put(white, a._box(Vector3(6.0 - k * 1.4, 1.0, 6.0 - k * 1.4) * s), base + Vector3(0, (0.5 + k) * s, 0))
	a._put(white, a._lathe(PackedVector2Array([Vector2(1.9, 0.0), Vector2(2.0, 0.5), Vector2(1.7, 1.8), Vector2(1.1, 2.8), Vector2(0.6, 3.2), Vector2(0.0, 3.3)]), 14),
		base + Vector3(0, 3.0 * s, 0), 0.0, Vector3.ONE * s)
	a._put(gold, a._box(Vector3(1.2, 0.8, 1.2) * s), base + Vector3(0, 6.5 * s, 0))
	for k in 7:
		a._put(gold, a._torus(0.15 * s, (0.6 - k * 0.07) * s, 12), base + Vector3(0, (7.0 + k * 0.45) * s, 0))
	a._put(gold, a._cyl(0.0, 0.3 * s, 3.4 * s, 8), base + Vector3(0, 11.6 * s, 0))
	a._put(gold, a._sphere(0.28 * s), base + Vector3(0, 10.2 * s, 0))


# --- Golden Spires (Thailand) ---------------------------------------------------------------------

static func _golden_spires(a: Arena3D) -> void:
	# A temple garden at twilight on the night of the lantern festival: a white hall under layered
	# red-and-green roofs edged with gold and tipped with golden finials, white-and-gold chedis with
	# ringed spires, a lotus pond, a river with long-tail boats and floating flower lanterns, palms
	# and pink bougainvillea, while paper lanterns drift up into the sky.
	var keys := {"white": a._toon("gs_white", Color("f6f2ea"), 0.07), "gold": a._toon("gs_gold", Color("f0b830"), 0.04),
		"roof_a": a._toon("gs_roof_red", Color("c8302a"), 0.07), "roof_b": a._toon("gs_roof_green", Color("2a8a5a"), 0.07), "red": a._toon("gs_red", Color("b82028"), 0.04)}
	# A courtyard of pale stone.
	a._put(a._toon("gs_court", Color("e8e0d0"), 0.0), a._cyl(11.0, 11.0, 0.03, 40), Vector3(0, GROUND_Y + 0.015, 0))
	a._put(keys["gold"], a._torus(10.7, 11.2, 48), Vector3(0, GROUND_Y + 0.035, 0), 0.0, Vector3(1.0, 0.04, 1.0))
	# The temple hall and its chedis.
	spire_hall(a, Vector3(0, 0, -34.0), 0.64, keys)
	chedi(a, Vector3(-15.0, 0, -27.0), 0.78, keys["white"], keys["gold"])
	chedi(a, Vector3(15.5, 0, -28.0), 0.68, keys["white"], keys["gold"])
	chedi(a, Vector3(-26.0, 0, -12.0), 0.55, keys["white"], keys["gold"])
	# A low white wall with gold posts round the temple ground.
	for side: float in [-1.0, 1.0]:
		a._put(keys["white"], a._box(Vector3(26.0, 1.4, 0.8)), Vector3(side * 17.0, GROUND_Y + 0.7, -22.0))
		for k in 6:
			a._put(keys["gold"], a._cyl(0.0, 0.3, 0.9, 4), Vector3(side * (5.0 + k * 4.8), GROUND_Y + 1.8, -22.0), PI / 4.0)
	# The lotus pond on the left.
	var pond := Vector3(-17.0, 0, -4.0)
	a._put(keys["white"], a._cyl(5.6, 5.8, 0.4, 24), pond + Vector3(0, GROUND_Y + 0.2, 0), 0.0, Vector3(1.0, 1.0, 0.8))
	a._put(a._toon("gs_pond", Color("3aa8a8"), 0.0), a._cyl(5.2, 5.2, 0.42, 24), pond + Vector3(0, GROUND_Y + 0.21, 0), 0.0, Vector3(1.0, 1.0, 0.8))
	var pad := a._toon("gs_pad", Color("4f9a3a"), 0.0)
	var lotus := [a._toon("gs_lotus", Color("ff8ab8"), 0.03), a._toon("gs_lotus_hi", Color("ffd0e2"), 0.03)]
	for k in 9:
		var at := pond + Vector3(a._rng.randf_range(-4.2, 4.2), GROUND_Y + 0.44, a._rng.randf_range(-3.2, 3.2))
		a._put(pad, a._cyl(0.6, 0.6, 0.04, 10), at)
		if k % 2 == 0:
			for n in 6:
				var ang := TAU * n / 6.0
				a._put(lotus[n % 2], a._cyl(0.0, 0.18, 0.5, 4), at + Vector3(cos(ang) * 0.15, 0.25, sin(ang) * 0.15), 0.0, Vector3.ONE, Vector3(sin(ang) * 0.4, 0, -cos(ang) * 0.4))
	# The river on the right with long-tail boats and floating flower lanterns.
	var river: Array = []
	for i in 21:
		var z := lerpf(30.0, -90.0, i / 20.0)
		river.append(Vector3(26.0 + 4.0 * sin(z * 0.05), 0.0, z))
	a._put(a._toon("gs_river", Color("3a98b0"), 0.0), a._tube(river, 6.0, 6), Vector3(0, GROUND_Y + 0.05, 0), 0.0, Vector3(1.0, 0.012, 1.0))
	var hull_cols := [a._toon("gs_boat_a", Color("6a3a20"), 0.05), a._toon("gs_boat_b", Color("8a5030"), 0.05)]
	var garland := [a._toon("gs_garland_a", Color("ff3d8a"), 0.03), a._toon("gs_garland_b", Color("ffd23f"), 0.03), a._toon("gs_garland_c", Color("2fb8ff"), 0.03)]
	for k in 2:
		var at := Vector3(25.0 + k * 3.0, 0, -6.0 - k * 14.0)
		a._put(hull_cols[k], a._lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.6, 0.05), Vector2(0.7, 0.5), Vector2(0.0, 0.5)]), 8), at + Vector3(0, GROUND_Y + 0.05, 0), 0.0, Vector3(1.0, 1.0, 6.0))
		a._put(hull_cols[k], a._tube([at + Vector3(0, GROUND_Y + 0.5, -4.0), at + Vector3(0, GROUND_Y + 1.6, -5.0)], 0.2, 5), Vector3.ZERO)
		for n in 3:
			a._put(garland[n], a._torus(0.15, 0.28, 10), at + Vector3(0, GROUND_Y + 1.1 + n * 0.25, -4.6 - n * 0.2), 0.0, Vector3(1.0, 1.0, 1.0), Vector3(PI / 2.0, 0, 0))
	var float_glow := a._glow("gs_krathong", Color("ffd27a"), 1.6)
	var leaf := a._toon("gs_banana_leaf", Color("3f8a3a"), 0.03)
	for k in 8:
		var z := lerpf(10.0, -50.0, k / 7.0)
		var at := Vector3(26.0 + 4.0 * sin(z * 0.05) + a._rng.randf_range(-2.5, 2.5), GROUND_Y + 0.12, z)
		a._put(leaf, a._cyl(0.45, 0.5, 0.2, 8), at)
		a._put(lotus[k % 2], a._cyl(0.0, 0.3, 0.35, 6), at + Vector3(0, 0.25, 0))
		a._put(float_glow, a._bead(0.1), at + Vector3(0, 0.5, 0))
	# Palms, frangipani-white and bougainvillea-pink bushes.
	var trunk := a._toon("gs_palm", Color("a8783a"), 0.04)
	var frond := a._toon("gs_frond", Color("3faa4a"), 0.04)
	var nut := a._toon("gs_nut", Color("6a4a22"), 0.03)
	for at in a._ring(16, 28.0, 40.0):
		if not a._in_front(at) and at.x < 18.0:
			a._palm(at, a._rng.randf_range(6.5, 9.0), trunk, frond, nut)
	var bush := a._toon("gs_bush", Color("2f7a3a"), 0.05)
	var bougain := a._toon("gs_bougainvillea", Color("e83a9a"), 0.04)
	for at in a._arc_ring(12, 12.5, 14.0, PI * 1.05, PI * 1.95):
		a._put(bush, ball(), at + Vector3(0, GROUND_Y + 0.5, 0), 0.0, Vector3(1.2, 0.9, 1.2))
		a._put(bougain, ball(), at + Vector3(0.3, GROUND_Y + 1.1, 0.2), 0.0, Vector3(0.8, 0.5, 0.8))
	far_hills(a, [a._toon("gs_hill_a", Color("4a7a6a"), 0.0), a._toon("gs_hill_b", Color("5a8a74"), 0.0)], 8, 72.0, 86.0, 8.0, 14.0)


## A silk lantern hanging at `at`: a glowing ribbed body in `glow`, gold caps and a tassel.
static func silk_lantern(a: Arena3D, at: Vector3, s: float, glow: String, gold: String) -> void:
	a._put(glow, a._lathe(PackedVector2Array([Vector2(0.15, -0.45), Vector2(0.38, -0.25), Vector2(0.45, 0.0), Vector2(0.38, 0.25), Vector2(0.15, 0.45)]), 8), at, 0.0, Vector3.ONE * s)
	a._put(gold, a._cyl(0.17 * s, 0.17 * s, 0.08 * s, 8), at + Vector3(0, 0.48 * s, 0))
	a._put(gold, a._cyl(0.17 * s, 0.17 * s, 0.08 * s, 8), at - Vector3(0, 0.48 * s, 0))
	a._put(glow, a._cyl(0.02 * s, 0.08 * s, 0.4 * s, 5), at - Vector3(0, 0.75 * s, 0))


## An old-town shophouse facing the table: ochre walls, dark wood shutters, a balcony with flowers,
## a tiled roof, and silk lanterns at its door. Returns the eave point where lantern strings tie on.
static func ochre_house(a: Arena3D, at: Vector3, keys: Dictionary, lamp: String) -> Vector3:
	var yaw := atan2(at.x, at.z)
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := a._rng.randf_range(5.0, 6.5)
	a._put(keys["wall"], a._box(Vector3(w, 4.6, 5.0)), at + Vector3(0, GROUND_Y + 2.3, 0), yaw)
	for x: float in [-0.25, 0.25]:
		a._put(keys["shutter"], a._box(Vector3(w * 0.3, 1.7, 0.12)), a._at(at, hf, hs, Vector3(x * w, 1.0, 2.52)), yaw)
		a._put(keys["shutter"], a._box(Vector3(w * 0.22, 1.1, 0.12)), a._at(at, hf, hs, Vector3(x * w, 3.3, 2.52)), yaw)
	a._put(keys["wood"], a._box(Vector3(w, 0.2, 1.4)), a._at(at, hf, hs, Vector3(0, 2.3, 3.1)), yaw)
	a._put(keys["wood"], a._box(Vector3(w, 0.5, 0.1)), a._at(at, hf, hs, Vector3(0, 2.65, 3.75)), yaw)
	for k in 5:
		a._put(keys["flower"], ball(), a._at(at, hf, hs, Vector3(-w * 0.4 + k * w * 0.2, 3.0, 3.6)), 0.0, Vector3(0.45, 0.3, 0.3))
	a._put(keys["tile"], WorldArenas.roof(w * 0.5 + 0.6, 3.2, [[0.5, 0.4], [1.6, 1.0], [3.2, 1.4]], 0.3), at + Vector3(0, GROUND_Y + 4.6, 0), yaw)
	for x: float in [-0.35, 0.35]:
		silk_lantern(a, a._at(at, hf, hs, Vector3(x * w, 1.6, 3.3)), 0.8, lamp, keys["gold"])
	return a._at(at, hf, hs, Vector3(0, 4.4, 3.0))


## A junk under ribbed red sails.
static func junk_boat(a: Arena3D, at: Vector3, s: float, hull: String, sail: String, rib: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(hull, a._box(Vector3(7.0, 1.4, 2.4) * s), base + Vector3(0, 0.7 * s, 0))
	a._put(hull, a._box(Vector3(2.0, 1.0, 2.2) * s), base + Vector3(-3.0 * s, 1.6 * s, 0))
	for k in 3:
		var x := (-2.0 + k * 2.2) * s
		var h := (6.0 - absf(k - 1) * 1.5) * s
		a._put(rib, a._cyl(0.08 * s, 0.1 * s, h, 5), base + Vector3(x, 1.4 * s + h * 0.5, 0))
		a._put(sail, a._slab(PackedVector2Array([Vector2(-1.4, 0.0), Vector2(1.0, 0.0), Vector2(1.2, h * 0.75 / s), Vector2(-1.0, h * 0.9 / s)]) , 0.1), base + Vector3(x, 1.9 * s, 0.1 * s), 0.0, Vector3.ONE * s)
		for n in 4:
			a._put(rib, a._box(Vector3(2.5, 0.08, 0.14) * s), base + Vector3(x, 1.9 * s + (n + 1) * h * 0.18, 0.12 * s))


# --- Lantern River (Vietnam) ----------------------------------------------------------------------

static func _lantern_river(a: Arena3D) -> void:
	# An old riverside town at dusk: ochre shophouses with dark wooden shutters, flower balconies and
	# tiled roofs, silk lanterns of every colour strung over the water, little boats and floating
	# paper lanterns, rice paddies to one side, bamboo, and limestone islands rising from the bay
	# far off with red-sailed junks among them.
	var keys := {"wall": a._toon("lr_ochre", Color("f0c050"), 0.06), "shutter": a._toon("lr_shutter", Color("4a3424"), 0.03),
		"wood": a._toon("lr_wood", Color("6a4428"), 0.04), "flower": a._toon("lr_bougain", Color("e83a8a"), 0.03),
		"tile": a._toon("lr_tile", Color("a8583a"), 0.06), "gold": a._toon("lr_gold", Color("e8b43a"), 0.03)}
	var lamps := [a._glow("lr_lamp_red", Color("ff4a3a"), 1.5), a._glow("lr_lamp_yellow", Color("ffc83a"), 1.5), a._glow("lr_lamp_green", Color("4ad87a"), 1.4),
		a._glow("lr_lamp_blue", Color("4a8aff"), 1.4), a._glow("lr_lamp_violet", Color("b85aff"), 1.4), a._glow("lr_lamp_pink", Color("ff6ab8"), 1.4)]
	# A paved quay round the table.
	a._put(a._toon("lr_quay", Color("c8bca8"), 0.0), a._cyl(11.0, 11.0, 0.04, 40), Vector3(0, GROUND_Y + 0.02, 0))
	# The river behind, and the houses on its far bank.
	var river: Array = []
	for i in 33:
		var x := lerpf(-90.0, 90.0, i / 32.0)
		river.append(Vector3(x, 0.0, -20.0 + 2.5 * sin(x * 0.05)))
	a._put(a._toon("lr_river", Color("3a6a8a"), 0.0), a._tube(river, 6.0, 6), Vector3(0, GROUND_Y + 0.05, 0), 0.0, Vector3(1.0, 0.012, 1.0))
	var anchors: Array = []
	for k in 8:
		var at := Vector3(-24.5 + k * 7.0, 0, -31.0 + a._rng.randf_range(-1.0, 1.0))
		anchors.append(ochre_house(a, at, keys, lamps[k % lamps.size()]))
	for at in a._ring(10, 22.0, 26.0):
		if a._in_front(at) or at.z < -14.0:
			continue
		ochre_house(a, at, keys, lamps[a._rng.randi() % lamps.size()])
	# Lantern strings over the river from the houses to the quay.
	var rope := a._toon("lr_rope", Color("3a2a22"), 0.0)
	for k in anchors.size():
		var top: Vector3 = anchors[k]
		var near := Vector3(top.x * 0.55, GROUND_Y + 4.6, -12.0)
		var pts := a._catenary(top, near, 1.6, 10)
		a._put(rope, a._tube(pts, 0.03, 3), Vector3.ZERO)
		for i in range(1, 10, 2):
			silk_lantern(a, pts[i] + Vector3(0, -0.6, 0), 0.7, lamps[(k + i) % lamps.size()], keys["gold"])
	for x: float in [-18.0, -6.0, 6.0, 18.0]:
		a._put(keys["wood"], a._cyl(0.12, 0.15, 4.6, 6), Vector3(x * 0.55 + (2.0 if x > 0.0 else -2.0), GROUND_Y + 2.3, -12.0))
	# Boats and floating lanterns on the river.
	var boat := a._toon("lr_boat", Color("6a4428"), 0.05)
	var boat_trim := a._toon("lr_boat_trim", Color("2a8a6a"), 0.03)
	for k in 3:
		var at := Vector3(-14.0 + k * 13.0, 0, -20.0 + a._rng.randf_range(-1.5, 1.5))
		a._put(boat, a._lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.6, 0.05), Vector2(0.75, 0.5), Vector2(0.0, 0.5)]), 8), at + Vector3(0, GROUND_Y + 0.05, 0),
			PI / 2.0, Vector3(1.0, 1.0, 4.0))
		a._put(boat_trim, a._box(Vector3(5.6, 0.14, 1.5)), at + Vector3(0, GROUND_Y + 0.55, 0))
		a._put(a._toon("lr_canopy", Color("c8a060"), 0.04), a._box(Vector3(1.8, 0.9, 1.3)), at + Vector3(0.6, GROUND_Y + 1.1, 0))
	for k in 12:
		var x := a._rng.randf_range(-30.0, 30.0)
		var at := Vector3(x, GROUND_Y + 0.15, -20.0 + 2.5 * sin(x * 0.05) + a._rng.randf_range(-3.5, 3.5))
		a._put(keys["shutter"], a._box(Vector3(0.5, 0.15, 0.5)), at)
		a._put(lamps[k % lamps.size()], a._bead(0.16), at + Vector3(0, 0.22, 0))
	# Rice paddies and bamboo on the left, palms on the right.
	var paddy := [a._toon("lr_paddy_a", Color("8ad05a"), 0.0), a._toon("lr_paddy_b", Color("6ab04a"), 0.0), a._toon("lr_paddy_water", Color("6aa8b8"), 0.0)]
	for i in 3:
		for j in 3:
			a._put(paddy[(i + j) % 3], a._box(Vector3(6.0, 0.08, 5.0)), Vector3(-30.0 - i * 6.6, GROUND_Y + 0.05, -2.0 + j * 5.6))
	var bamboo := a._toon("lr_bamboo", Color("7ab84a"), 0.04)
	var bamboo_leaf := a._toon("lr_bamboo_leaf", Color("4f9a3a"), 0.04)
	for k in 14:
		var at := Vector3(-20.0 + a._rng.randf_range(-3.0, 3.0), 0, 6.0 + a._rng.randf_range(-6.0, 6.0))
		if a._in_front(at):
			continue
		var h := a._rng.randf_range(7.0, 10.0)
		a._put(bamboo, a._cyl(0.12, 0.15, h, 5), at + Vector3(0, GROUND_Y + h * 0.5, 0), 0.0, Vector3.ONE, Vector3(a._rng.randf_range(-0.1, 0.1), 0, a._rng.randf_range(-0.1, 0.1)))
		a._put(bamboo_leaf, ball(), at + Vector3(0, GROUND_Y + h, 0), 0.0, Vector3(1.0, 0.6, 1.0))
	var trunk := a._toon("lr_palm", Color("a8783a"), 0.04)
	var frond := a._toon("lr_frond", Color("3faa4a"), 0.04)
	var nut := a._toon("lr_nut", Color("6a4a22"), 0.03)
	for at in a._arc_ring(6, 24.0, 30.0, -0.3, PI * 0.5):
		if not a._in_front(at):
			a._palm(at, a._rng.randf_range(6.5, 8.5), trunk, frond, nut)
	# Limestone islands far out in the bay, with junks.
	var karst := [a._toon("lr_karst_a", Color("7a8a7a"), 0.0), a._toon("lr_karst_b", Color("8a9a88"), 0.0)]
	var jungle := a._toon("lr_jungle", Color("3a7a4a"), 0.0)
	var bay := a._toon("lr_bay", Color("4a8a9a"), 0.0)
	a._put(bay, a._box(Vector3(260.0, 0.1, 120.0)), Vector3(0, GROUND_Y + 0.03, -120.0))
	for k in 9:
		var at := Vector3(lerpf(-80.0, 80.0, k / 8.0) + a._rng.randf_range(-8.0, 8.0), 0, -60.0 - a._rng.randf_range(0.0, 30.0))
		var h := a._rng.randf_range(16.0, 30.0)
		var r := a._rng.randf_range(5.0, 9.0)
		a._put(karst[k % 2], a._lathe(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.95, 0.5), Vector2(0.8, 0.85), Vector2(0.45, 1.0), Vector2(0.0, 1.04)]), 9),
			at + Vector3(0, GROUND_Y, 0), a._rng.randf(), Vector3(r, h, r * 0.8))
		a._put(jungle, ball(), at + Vector3(0, GROUND_Y + h * 0.95, 0), 0.0, Vector3(r * 0.6, h * 0.12, r * 0.5))
	var junk_hull := a._toon("lr_junk", Color("5a3420"), 0.05)
	var junk_sail := a._toon("lr_junk_sail", Color("c8402a"), 0.05)
	junk_boat(a, Vector3(-22.0, 0, -62.0), 1.2, junk_hull, junk_sail, keys["shutter"])
	junk_boat(a, Vector3(28.0, 0, -72.0), 1.0, junk_hull, junk_sail, keys["shutter"])


## The two halves of a wall panel with a round moon-gate opening: `w` half-width, `h` height and
## an opening of radius `r` resting on the ground. Returns [left, right] outlines.
static func moon_gate_outlines(w: float, h: float, r: float, sill := 0.15) -> Array:
	var left := PackedVector2Array([Vector2(0.0, h), Vector2(-w, h), Vector2(-w, 0.0), Vector2(0.0, 0.0)])
	for k in 13:
		var ang := -PI / 2.0 - PI * k / 12.0
		left.append(Vector2(cos(ang) * r, r + sill + sin(ang) * r))
	var right := PackedVector2Array()
	for k in range(left.size() - 1, -1, -1):
		right.append(Vector2(-left[k].x, left[k].y))
	return [left, right]


## An eight-sided pagoda: storeys of white walls and red posts under flared eaves.
static func octagon_pagoda(a: Arena3D, at: Vector3, s: float, wall: String, red: String, tile: String, gold: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(wall, a._cyl(3.4 * s, 3.6 * s, 1.0 * s, 8), base + Vector3(0, 0.5 * s, 0), PI / 8.0)
	var y := 1.0 * s
	for k in 7:
		var r := (2.6 - k * 0.24) * s
		var h := (2.4 - k * 0.12) * s
		a._put(wall, a._cyl(r, r, h, 8), base + Vector3(0, y + h * 0.5, 0), PI / 8.0)
		for n in 8:
			var ang := TAU * n / 8.0
			a._put(red, a._cyl(0.12 * s, 0.12 * s, h, 5), base + Vector3(cos(ang) * r, y + h * 0.5, sin(ang) * r))
		y += h
		var eave := r + 1.1 * s
		a._put(tile, a._cyl(r * 0.85, eave, 0.6 * s, 8), base + Vector3(0, y + 0.3 * s, 0), PI / 8.0)
		for n in 8:
			var ang := TAU * n / 8.0 + PI / 8.0
			var out := Vector3(cos(ang), 0, sin(ang))
			a._put_along(tile, a._cyl(0.0, 0.18 * s, 0.7 * s, 4), base + out * (eave / cos(PI / 8.0) * 0.98) + Vector3(0, y + 0.2 * s, 0), out, 1.0)
		y += 0.6 * s
	a._put(gold, a._cyl(0.0, 0.5 * s, 3.0 * s, 8), base + Vector3(0, y + 1.5 * s, 0))
	a._put(gold, a._sphere(0.4 * s), base + Vector3(0, y + 0.6 * s, 0))


## A plum tree in blossom: a dark crooked trunk, angular branches and clusters of blossom.
static func plum_tree(a: Arena3D, at: Vector3, s: float, bark: String, blooms: Array) -> void:
	var rng := a._rng
	var base := at + Vector3(0, GROUND_Y, 0)
	var p := base
	var pts: Array = [p]
	for k in 3:
		p += Vector3(rng.randf_range(-0.8, 0.8), 1.1, rng.randf_range(-0.8, 0.8)) * s
		pts.append(p)
	a._put(bark, a._tube(pts, 0.3 * s, 5, 0.5), Vector3.ZERO)
	for k in 5:
		var from: Vector3 = pts[1 + k % 3]
		var ang := rng.randf() * TAU
		var mid := from + Vector3(cos(ang) * 0.9, 0.7, sin(ang) * 0.9) * s
		var tip := mid + Vector3(cos(ang + 0.6) * 0.9, 0.5, sin(ang + 0.6) * 0.9) * s
		a._put(bark, a._tube([from, mid, tip], 0.12 * s, 4, 0.5), Vector3.ZERO)
		for n in 4:
			var q := mid.lerp(tip, n / 3.0) + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.1, 0.3), rng.randf_range(-0.3, 0.3)) * s
			a._put(blooms[(k + n) % blooms.size()], ball(), q, 0.0, Vector3.ONE * 0.45 * s)


## A weeping willow: a trunk, a round crown and strands drooping almost to the ground.
static func willow(a: Arena3D, at: Vector3, s: float, bark: String, leaf: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(bark, a._cyl(0.25 * s, 0.4 * s, 4.0 * s, 6), base + Vector3(0, 2.0 * s, 0))
	var crown := base + Vector3(0, 4.6 * s, 0)
	a._put(leaf, ball(), crown, 0.0, Vector3(2.2, 1.0, 2.2) * s)
	for k in 10:
		var ang := TAU * k / 10.0
		var out := Vector3(cos(ang), 0, sin(ang))
		a._put(leaf, a._tube([crown + out * 1.8 * s, crown + out * 2.3 * s - Vector3(0, 1.4, 0) * s, crown + out * 2.4 * s - Vector3(0, 3.4, 0) * s], 0.22 * s, 4, 0.4), Vector3.ZERO)


# --- Moon Gate Garden (China) ---------------------------------------------------------------------

static func _moon_gate_garden(a: Arena3D) -> void:
	# A classical garden in early spring: a white wall with a round moon gate looks through to a pond
	# with a zig-zag bridge, a little pavilion and an eight-sided pagoda; plum trees blossom red and
	# pink, willows droop over the water, bamboo and holey garden rocks stand about, and ink-wash
	# mountains fade into the mist.
	var wall := a._toon("mg_wall", Color("f6f2ea"), 0.07)
	var coping := a._toon("mg_coping", Color("3a3e48"), 0.06)
	var red := a._toon("mg_red", Color("b82a2a"), 0.05)
	var tile := a._toon("mg_tile", Color("3a3e48"), 0.07)
	var gold := a._toon("mg_gold", Color("e8b43a"), 0.04)
	var stone := a._toon("mg_stone", Color("a8a8a0"), 0.06)
	# A court of grey stone round the table.
	a._put(a._toon("mg_court", Color("cfccc2"), 0.0), a._cyl(11.0, 11.0, 0.04, 40), Vector3(0, GROUND_Y + 0.02, 0))
	# The white wall with its moon gate, in two long halves so no seam frames the gate.
	var wz := -19.0
	var halves: Array = moon_gate_outlines(25.2, 5.0, 2.2)
	a._put(wall, a._slab(halves[0], 1.0), Vector3(0, GROUND_Y, wz - 0.5))
	a._put(wall, a._slab(halves[1], 1.0), Vector3(0, GROUND_Y, wz - 0.5))
	a._put(stone, a._torus(2.1, 2.45, 32), Vector3(0, GROUND_Y + 2.35, wz + 0.05), 0.0, Vector3(1.0, 1.0, 1.0), Vector3(PI / 2.0, 0, 0))
	a._put(coping, a._box(Vector3(51.2, 0.5, 1.6)), Vector3(0, GROUND_Y + 5.25, wz))
	a._put(tile, a._cyl(0.0, 1.1, 0.7, 4), Vector3(0, GROUND_Y + 5.8, wz), PI / 4.0, Vector3(36.0, 1.0, 1.0))
	for x: float in [-12.0, 12.0]:
		a._put(wall, a._box(Vector3(1.2, 1.2, 0.3)), Vector3(x, GROUND_Y + 3.0, wz + 0.5), PI / 4.0)
		a._put(coping, a._box(Vector3(0.7, 0.7, 0.32)), Vector3(x, GROUND_Y + 3.0, wz + 0.52), PI / 4.0)
	# The pond, the zig-zag bridge, a pavilion and the pagoda beyond the wall.
	var water := a._toon("mg_water", Color("5aa0a8"), 0.0)
	a._put(stone, a._cyl(15.0, 15.5, 0.3, 28), Vector3(0, GROUND_Y + 0.12, -34.0), 0.0, Vector3(1.4, 1.0, 0.7))
	a._put(water, a._cyl(14.4, 14.4, 0.32, 28), Vector3(0, GROUND_Y + 0.13, -34.0), 0.0, Vector3(1.4, 1.0, 0.7))
	var pad := a._toon("mg_pad", Color("4f8a3a"), 0.0)
	for k in 10:
		a._put(pad, a._cyl(0.6, 0.6, 0.04, 10), Vector3(a._rng.randf_range(-16.0, 16.0), GROUND_Y + 0.32, -34.0 + a._rng.randf_range(-7.0, 7.0)))
	var zig := [Vector3(0, 0, -23.0), Vector3(-3.0, 0, -27.0), Vector3(2.0, 0, -31.0), Vector3(-2.0, 0, -35.0), Vector3(1.5, 0, -39.0)]
	for k in zig.size() - 1:
		var p0: Vector3 = zig[k]
		var p1: Vector3 = zig[k + 1]
		var mid := (p0 + p1) * 0.5
		var yaw := atan2(p1.x - p0.x, p1.z - p0.z)
		var l := p0.distance_to(p1)
		a._put(stone, a._box(Vector3(1.8, 0.25, l + 0.4)), mid + Vector3(0, GROUND_Y + 0.6, 0), yaw)
		for side: float in [-1.0, 1.0]:
			var off := Vector3(cos(yaw), 0, -sin(yaw)) * 0.85 * side
			a._put(red, a._box(Vector3(0.1, 0.1, l)), mid + off + Vector3(0, GROUND_Y + 1.5, 0), yaw)
			a._put(red, a._box(Vector3(0.12, 0.8, 0.12)), p0 + off + Vector3(0, GROUND_Y + 1.1, 0))
	var pav := Vector3(-12.0, 0, -30.0)
	for k in 6:
		var ang := TAU * k / 6.0
		a._put(red, a._cyl(0.18, 0.2, 3.4, 6), pav + Vector3(cos(ang) * 2.2, GROUND_Y + 1.7, sin(ang) * 2.2))
	a._put(stone, a._cyl(2.8, 2.9, 0.5, 6), pav + Vector3(0, GROUND_Y + 0.25, 0))
	a._put(tile, a._cyl(0.2, 3.6, 2.2, 6), pav + Vector3(0, GROUND_Y + 4.5, 0))
	for k in 6:
		var ang := TAU * k / 6.0
		var out := Vector3(cos(ang), 0, sin(ang))
		a._put_along(tile, a._cyl(0.0, 0.2, 0.9, 4), pav + out * 3.6 + Vector3(0, GROUND_Y + 3.6, 0), out, 0.9)
	a._put(gold, a._sphere(0.3), pav + Vector3(0, GROUND_Y + 5.8, 0))
	octagon_pagoda(a, Vector3(13.0, 0, -46.0), 0.5, wall, red, tile, gold)
	# Plum trees, willows, bamboo and garden rocks.
	var bark := a._toon("mg_bark", Color("3a2a2a"), 0.05)
	var blooms := [a._toon("mg_plum_red", Color("e83a5a"), 0.04), a._toon("mg_plum_pink", Color("ff9ab8"), 0.04), a._toon("mg_plum_white", Color("fff0f4"), 0.04)]
	for at: Vector3 in [Vector3(-13.0, 0, -12.0), Vector3(13.5, 0, -12.5), Vector3(-17.0, 0, 3.0), Vector3(17.5, 0, 2.0), Vector3(-6.0, 0, -44.0), Vector3(20.0, 0, -28.0),
			Vector3(-22.0, 0, -36.0), Vector3(-24.0, 0, 12.0), Vector3(24.0, 0, 13.0)]:
		plum_tree(a, at, a._rng.randf_range(1.1, 1.4), bark, blooms)
	var willow_leaf := a._toon("mg_willow", Color("8ac05a"), 0.05)
	for at: Vector3 in [Vector3(-18.0, 0, -28.0), Vector3(18.0, 0, -36.0), Vector3(4.0, 0, -46.0)]:
		willow(a, at, 1.2, bark, willow_leaf)
	var bamboo := a._toon("mg_bamboo", Color("6aa848"), 0.04)
	var bamboo_leaf := a._toon("mg_bamboo_leaf", Color("3f8a3a"), 0.04)
	for k in 12:
		var at := Vector3(20.0 + a._rng.randf_range(-2.5, 2.5), 0, -6.0 + a._rng.randf_range(-3.0, 3.0))
		var h := a._rng.randf_range(6.0, 9.0)
		a._put(bamboo, a._cyl(0.1, 0.13, h, 5), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		a._put(bamboo_leaf, ball(), at + Vector3(0, GROUND_Y + h, 0), 0.0, Vector3(0.9, 0.5, 0.9))
	var rock := a._toon("mg_rock", Color("9a9a94"), 0.06)
	var hole := a._toon("mg_rock_hole", Color("4a4a48"), 0.0)
	for at: Vector3 in [Vector3(-9.0, 0, -15.0), Vector3(9.5, 0, -16.0), Vector3(-15.0, 0, -6.0)]:
		a._put(rock, ball(), at + Vector3(0, GROUND_Y + 1.8, 0), a._rng.randf(), Vector3(1.0, 2.0, 0.8))
		for n in 3:
			a._put(hole, a._sphere(0.25), at + Vector3(a._rng.randf_range(-0.5, 0.5), GROUND_Y + 1.0 + n * 0.9, 0.7), 0.0, Vector3(1.0, 1.3, 0.4))
	# Ink-wash mountains fading into the mist.
	var inks := [a._toon("mg_mount_a", Color("6a7a8a"), 0.0), a._toon("mg_mount_b", Color("8a98a6"), 0.0), a._toon("mg_mount_c", Color("aab4c0"), 0.0)]
	for layer in 3:
		for k in 6:
			var ang := PI * 1.1 + k * PI * 0.16 + layer * 0.05
			var at := Vector3(cos(ang), 0, sin(ang)) * (72.0 + layer * 20.0)
			a._put(inks[layer], a._lathe(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.8, 0.4), Vector2(0.5, 0.8), Vector2(0.2, 1.0), Vector2(0.0, 1.02)]), 7),
				at + Vector3(0, GROUND_Y, 0), a._rng.randf(), Vector3(12.0 + layer * 3.0, 26.0 + layer * 4.0, 10.0))


## A round-topped arch outline `w` wide and `h` tall at its crown (windows, doors, bridges).
static func round_arch(w: float, h: float, segs := 8) -> PackedVector2Array:
	var r := w * 0.5
	var out := PackedVector2Array([Vector2(-r, 0.0), Vector2(r, 0.0)])
	for k in segs + 1:
		var ang := PI * k / segs
		out.append(Vector2(cos(ang) * r, h - r + sin(ang) * r))
	return out


## A plastered Italian house facing along its front (`yaw`): green-shuttered windows in white
## frames (round-topped when `arched`, as on the canal), a door, geraniums in window boxes, a low
## terracotta hip roof and a chimney (a funnel-topped one on the canal).
static func italian_house(a: Arena3D, at: Vector3, yaw: float, w: float, h: float, wall: String, keys: Dictionary, arched := false) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 5.0
	var front := d * 0.5
	a._put(wall, a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["stone"], a._box(Vector3(w + 0.2, 0.7, d + 0.2)), at + Vector3(0, GROUND_Y + 0.35, 0), yaw)
	a._put(keys["white"], a._box(Vector3(w + 0.3, 0.3, d + 0.3)), at + Vector3(0, GROUND_Y + h - 0.15, 0), yaw)
	var cols := maxi(2, int(w / 2.3))
	var floors := clampi(int((h - 1.4) / 2.4), 2, 3)
	for row in floors:
		var y := 0.9 + row * 2.4
		for k in cols:
			var x := -w * 0.5 + (k + 0.5) * w / cols
			if row == 0 and k == cols / 2:
				a._put(keys["white"], a._slab(round_arch(1.6, 2.6), 0.14), a._at(at, hf, hs, Vector3(x, 0.0, front + 0.02)), yaw)
				a._put(keys["door"], a._slab(round_arch(1.2, 2.4), 0.16), a._at(at, hf, hs, Vector3(x, 0.0, front + 0.03)), yaw)
				continue
			if arched:
				a._put(keys["white"], a._slab(round_arch(1.3, 1.9), 0.12), a._at(at, hf, hs, Vector3(x, y - 0.1, front + 0.02)), yaw)
				a._put(keys["glass"], a._slab(round_arch(0.9, 1.6), 0.14), a._at(at, hf, hs, Vector3(x, y, front + 0.03)), yaw)
			else:
				a._put(keys["white"], a._box(Vector3(1.2, 1.7, 0.12)), a._at(at, hf, hs, Vector3(x, y + 0.75, front + 0.02)), yaw)
				a._put(keys["glass"], a._box(Vector3(0.85, 1.35, 0.14)), a._at(at, hf, hs, Vector3(x, y + 0.75, front + 0.03)), yaw)
			for side: float in [-1.0, 1.0]:
				a._put(keys["shutter"], a._box(Vector3(0.5, 1.45, 0.12)), a._at(at, hf, hs, Vector3(x + side * 0.88, y + 0.75, front + 0.06)), yaw)
			if row == floors - 1:
				a._put(keys["box"], a._box(Vector3(1.1, 0.25, 0.45)), a._at(at, hf, hs, Vector3(x, y - 0.25, front + 0.22)), yaw)
				a._put(keys["geranium"], ball(), a._at(at, hf, hs, Vector3(x, y, front + 0.28)), yaw, Vector3(0.6, 0.28, 0.26))
	a._put(keys["roof"], roof(w * 0.5 + 0.5, front + 0.5, [[front + 0.5, 1.6]]), at + Vector3(0, GROUND_Y + h, 0), yaw)
	var chimney := at + hs * (w * 0.28) - hf * 0.6
	a._put(keys["white"], a._box(Vector3(0.6, 1.8, 0.6)), chimney + Vector3(0, GROUND_Y + h + 1.0, 0), yaw)
	if arched:
		a._put(keys["roof"], a._cyl(0.75, 0.32, 0.9, 8), chimney + Vector3(0, GROUND_Y + h + 2.3, 0))
	else:
		a._put(keys["roof"], a._box(Vector3(0.85, 0.2, 0.85)), chimney + Vector3(0, GROUND_Y + h + 2.0, 0), yaw)


## A gondola lying along `yaw` (bow toward the turned +z): a long black hull swept up at the bow and
## stern, a silver comb at the bow and a red seat. At `s` 1 it is about 10 long.
static func gondola(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y + 0.25 * s, 0)
	var hull := PackedVector2Array([Vector2(0.0, -4.6), Vector2(0.35, -3.8), Vector2(0.7, -1.5), Vector2(0.75, 0.6), Vector2(0.55, 3.0), Vector2(0.25, 4.4), Vector2(0.0, 4.9)])
	a._append(keys["black"], a._lathe(hull, 10), Transform3D(turn * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.55) * s), base))
	var to := func(p: Vector3) -> Vector3: return base + turn * (p * s)
	a._put(keys["black"], a._tube([to.call(Vector3(0, 0.1, 4.2)), to.call(Vector3(0, 0.6, 4.9)), to.call(Vector3(0, 1.2, 5.2))], 0.2 * s, 5, 0.6), Vector3.ZERO)
	a._put(keys["black"], a._tube([to.call(Vector3(0, 0.1, -4.0)), to.call(Vector3(0, 0.6, -4.6)), to.call(Vector3(0, 1.0, -4.7))], 0.2 * s, 5, 0.5), Vector3.ZERO)
	var comb := PackedVector2Array([Vector2(-0.15, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 0.15), Vector2(0.45, 0.22), Vector2(0.15, 0.32), Vector2(0.45, 0.4),
		Vector2(0.15, 0.5), Vector2(0.45, 0.58), Vector2(0.15, 0.68), Vector2(0.3, 0.9), Vector2(0.0, 1.0), Vector2(-0.2, 0.85)])
	a._put(keys["metal"], a._slab(comb, 0.12), to.call(Vector3(0, 1.1, 5.2)), yaw - PI / 2.0, Vector3.ONE * s)
	a._put(keys["seat"], a._box(Vector3(1.0, 0.35, 1.0) * s), to.call(Vector3(0, 0.45, -1.0)), yaw)
	a._put(keys["gold"], a._box(Vector3(1.05, 0.1, 1.05) * s), to.call(Vector3(0, 0.66, -1.0)), yaw)


## A striped mooring pole `h` tall with a gold cap.
static func mooring_pole(a: Arena3D, at: Vector3, h: float, pole: String, stripe: String, gold: String) -> void:
	a._put(pole, a._cyl(0.16, 0.18, h, 8), at + Vector3(0, GROUND_Y + h * 0.5, 0))
	for k in 4:
		a._put(stripe, a._cyl(0.185, 0.19, h * 0.11, 8), at + Vector3(0, GROUND_Y + h * (0.18 + k * 0.2), 0))
	a._put(gold, a._sphere(0.32), at + Vector3(0, GROUND_Y + h + 0.2, 0))


## A humpbacked stone bridge `span` long and `width` wide, crossing along `yaw`'s x, with parapets.
static func hump_bridge(a: Arena3D, at: Vector3, yaw: float, span: float, width: float, stone: String, trim: String) -> void:
	var half := span * 0.5
	var arch_r := half * 0.55
	var rise := 2.1
	var deck := [Vector2(-half, 0.0), Vector2(-half * 0.45, rise + 1.0), Vector2(0.0, rise + 1.25), Vector2(half * 0.45, rise + 1.0), Vector2(half, 0.0)]
	var outline := PackedVector2Array([Vector2(-half, 0.0), Vector2(-arch_r, 0.0)])
	for k in range(1, 12):
		var ang := PI - PI * k / 12.0
		outline.append(Vector2(cos(ang) * arch_r, sin(ang) * rise))
	outline.append_array(PackedVector2Array([Vector2(arch_r, 0.0), Vector2(half, 0.0), deck[3], deck[2], deck[1]]))
	a._put(stone, a._slab(outline, width), at + Vector3(0, GROUND_Y, 0), yaw)
	var strip := PackedVector2Array()
	for p: Vector2 in deck:
		strip.append(p + Vector2(0, -0.1))
	for k in range(deck.size() - 1, -1, -1):
		strip.append((deck[k] as Vector2) + Vector2(0, 0.75))
	var side_dir := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	for side: float in [-1.0, 1.0]:
		a._put(trim, a._slab(strip, 0.3), at + side_dir * side * (width * 0.5 - 0.15) + Vector3(0, GROUND_Y, 0), yaw)


## A cypress: a dark green flame of a tree on a short trunk, `h` tall.
static func cypress(a: Arena3D, at: Vector3, h: float, green: String, trunk: String) -> void:
	a._put(trunk, a._cyl(0.15, 0.2, 1.0, 5), at + Vector3(0, GROUND_Y + 0.5, 0))
	a._put(green, a._lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.8, 0.08), Vector2(1.0, 0.32), Vector2(0.78, 0.68), Vector2(0.32, 0.92), Vector2(0.0, 1.0)]), 7),
		at + Vector3(0, GROUND_Y + 0.4, 0), a._rng.randf() * TAU, Vector3(h * 0.12, h, h * 0.12))


## An olive tree: a gnarled trunk and a loose crown of grey-green leaves.
static func olive_tree(a: Arena3D, at: Vector3, s: float, bark: String, leaves: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var lean := a._rng.randf_range(-0.5, 0.5)
	a._put(bark, a._tube([base, base + Vector3(0.4 + lean, 1.0, 0.1) * s, base + Vector3(-0.2, 1.8, 0.2 + lean) * s, base + Vector3(0.1, 2.5, 0.0) * s], 0.38 * s, 6, 0.6), Vector3.ZERO)
	for k in 4:
		var ang := TAU * k / 4.0 + a._rng.randf()
		var off := Vector3(cos(ang) * 0.9, a._rng.randf_range(-0.1, 0.4), sin(ang) * 0.9) * s
		a._put(leaves[k % leaves.size()], ball(), base + Vector3(0, 2.9 * s, 0) + off, a._rng.randf() * TAU, Vector3(1.3, 0.75, 1.2) * s)


## A lemon tree in a terracotta pot.
static func potted_lemon(a: Arena3D, at: Vector3, s: float, pot: String, trunk: String, leaf: String, fruit: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(pot, a._cyl(0.65 * s, 0.48 * s, 1.0 * s, 10), base + Vector3(0, 0.5 * s, 0))
	a._put(pot, a._cyl(0.72 * s, 0.72 * s, 0.18 * s, 10), base + Vector3(0, 0.95 * s, 0))
	a._put(trunk, a._cyl(0.08 * s, 0.11 * s, 1.1 * s, 5), base + Vector3(0, 1.55 * s, 0))
	a._put(leaf, ball(), base + Vector3(0, 2.55 * s, 0), 0.0, Vector3(1.1, 1.0, 1.1) * s)
	for k in 6:
		var ang := TAU * k / 6.0 + 0.4
		a._put(fruit, a._bead(0.17 * s), base + Vector3(cos(ang) * 0.95, 2.4 + 0.35 * sin(k * 2.1), sin(ang) * 0.95) * s)


# --- Canal Piazza (Italy) -------------------------------------------------------------------------

static func _canal_piazza(a: Arena3D) -> void:
	# A sunny piazza by a canal: plastered houses in ochre, rose and sienna with green shutters and
	# terracotta roofs round a brick square, an old stone well, potted lemon trees and café tables;
	# behind the table a canal with gondolas at striped mooring poles, a humpbacked stone bridge and a
	# row of canal houses with funnel chimneys; beyond the water a hill town of stone towers among
	# cypresses and olive groves, and golden hills far away.
	var keys := {"stone": a._toon("cp_stone", Color("d8ccb0"), 0.06), "white": a._toon("cp_white", Color("fbf3e2"), 0.05),
		"glass": a._toon("cp_glass", Color("3a3444"), 0.0), "shutter": a._toon("cp_shutter", Color("3f6a3a"), 0.03),
		"door": a._toon("cp_door", Color("6a3a24"), 0.0), "box": a._toon("cp_box", Color("8a5a3a"), 0.03),
		"geranium": a._toon("cp_geranium", Color("e8343a"), 0.03), "roof": a._toon("cp_roof", Color("c4603a"), 0.06)}
	var walls := [a._toon("cp_ochre", Color("f0c070"), 0.06), a._toon("cp_rose", Color("e8a08a"), 0.06), a._toon("cp_cream", Color("f4dca8"), 0.06),
		a._toon("cp_sienna", Color("e88a5a"), 0.06), a._toon("cp_peach", Color("f2b898"), 0.06), a._toon("cp_brick", Color("c8644a"), 0.06)]
	# Houses round the piazza.
	var n := 0
	for at in a._ring(11, 23.0, 26.0):
		if a._in_front(at) or at.z < -13.0:
			continue
		italian_house(a, at, atan2(at.x, at.z), a._rng.randf_range(6.0, 8.0), a._rng.randf_range(6.2, 8.4), walls[n % walls.size()], keys)
		n += 1
	# The canal behind the table, with stone banks.
	var water := a._toon("cp_water", Color("3f8f9a"), 0.0)
	a._put(water, a._box(Vector3(220.0, 0.1, 6.4)), Vector3(0, GROUND_Y + 0.03, -19.0))
	a._put(keys["stone"], a._box(Vector3(220.0, 0.4, 0.8)), Vector3(0, GROUND_Y + 0.2, -22.4))
	# The near bank is broken on the left where a side canal runs in toward the piazza.
	a._put(keys["stone"], a._box(Vector3(90.8, 0.4, 0.8)), Vector3(-64.6, GROUND_Y + 0.2, -15.6))
	a._put(keys["stone"], a._box(Vector3(125.0, 0.4, 0.8)), Vector3(47.5, GROUND_Y + 0.2, -15.6))
	a._put(water, a._box(Vector3(4.0, 0.1, 11.0)), Vector3(-17.0, GROUND_Y + 0.03, -10.5))
	for side: float in [-1.0, 1.0]:
		a._put(keys["stone"], a._box(Vector3(0.4, 0.4, 10.6)), Vector3(-17.0 + side * 2.2, GROUND_Y + 0.2, -10.7))
	a._put(keys["stone"], a._box(Vector3(4.8, 0.4, 0.6)), Vector3(-17.0, GROUND_Y + 0.2, -5.1))
	# Canal houses on the far bank, facing the piazza.
	var x := -48.0
	var k := 0
	while x < 48.0:
		var w := a._rng.randf_range(5.6, 7.6)
		var h := a._rng.randf_range(6.6, 8.8)
		italian_house(a, Vector3(x + w * 0.5, 0, -28.6 - (k % 3) * 0.35), PI, w, h, walls[(k * 2 + 1) % walls.size()], keys, true)
		x += w + 0.05
		k += 1
	# The bridge, gondolas and mooring poles.
	hump_bridge(a, Vector3(-17.0, 0, -10.0), 0.0, 8.0, 3.0, a._toon("cp_bridge", Color("c8b088"), 0.06), keys["white"])
	var boat := {"black": a._toon("cp_gondola", Color("1d1a22"), 0.05), "metal": a._toon("cp_metal", Color("dfe4ee"), 0.03),
		"seat": a._toon("cp_seat", Color("b8182a"), 0.03), "gold": a._toon("cp_gold", Color("e8b43a"), 0.03)}
	for spot: Array in [[Vector3(5.0, 0, -19.4), PI / 2.0], [Vector3(19.0, 0, -18.8), -PI / 2.0], [Vector3(-24.0, 0, -19.2), PI / 2.0]]:
		gondola(a, spot[0], spot[1], 0.75, boat)
	var stripes := [a._toon("cp_stripe_blue", Color("2a4ab0"), 0.0), a._toon("cp_stripe_red", Color("c8302a"), 0.0)]
	for p: Array in [[Vector3(1.0, 0, -21.6), 0], [Vector3(2.6, 0, -21.6), 0], [Vector3(14.5, 0, -21.6), 1], [Vector3(16.1, 0, -21.6), 1], [Vector3(-8.0, 0, -21.6), 0],
			[Vector3(-29.0, 0, -21.6), 1], [Vector3(-14.4, 0, -6.4), 1]]:
		mooring_pole(a, p[0], 5.2, keys["white"], stripes[p[1]], boat["gold"])
	# An old stone well, café tables and potted lemon trees on the piazza.
	var well := Vector3(16.0, 0, -8.5)
	var iron := a._toon("cp_iron", Color("2a2630"), 0.03)
	a._put(keys["stone"], a._cyl(1.7, 1.8, 0.4, 8), well + Vector3(0, GROUND_Y + 0.2, 0), PI / 8.0)
	a._put(a._toon("cp_well", Color("e8dcc0"), 0.06), a._cyl(1.15, 1.2, 1.5, 8), well + Vector3(0, GROUND_Y + 1.15, 0), PI / 8.0)
	a._put(keys["stone"], a._cyl(1.32, 1.28, 0.25, 8), well + Vector3(0, GROUND_Y + 2.0, 0), PI / 8.0)
	a._put(iron, a._tube([well + Vector3(-1.0, GROUND_Y + 2.1, 0), well + Vector3(-0.8, GROUND_Y + 3.4, 0), well + Vector3(0, GROUND_Y + 3.9, 0),
		well + Vector3(0.8, GROUND_Y + 3.4, 0), well + Vector3(1.0, GROUND_Y + 2.1, 0)], 0.07, 4), Vector3.ZERO)
	a._put(boat["metal"], a._cyl(0.3, 0.24, 0.45, 8), well + Vector3(0.0, GROUND_Y + 3.0, 0))
	var canvas := [a._toon("cp_parasol", Color("fbf3e2"), 0.04), a._toon("cp_parasol_g", Color("3f6a3a"), 0.04)]
	var wood := a._toon("cp_wood", Color("8a5a3a"), 0.03)
	for cafe: Vector3 in [Vector3(-16.5, 0, 2.5), Vector3(-19.8, 0, -1.8), Vector3(17.5, 0, 3.0), Vector3(19.8, 0, -1.6)]:
		a._put(iron, a._cyl(0.06, 0.12, 1.0, 6), cafe + Vector3(0, GROUND_Y + 0.5, 0))
		a._put(keys["white"], a._cyl(0.7, 0.7, 0.1, 12), cafe + Vector3(0, GROUND_Y + 1.05, 0))
		for side: float in [-1.0, 1.0]:
			a._put(wood, a._box(Vector3(0.6, 0.12, 0.6)), cafe + Vector3(side * 1.05, GROUND_Y + 0.65, 0.2))
			a._put(wood, a._box(Vector3(0.12, 0.8, 0.6)), cafe + Vector3(side * 1.35, GROUND_Y + 1.05, 0.2))
		a._put(keys["white"], a._cyl(0.05, 0.05, 2.6, 5), cafe + Vector3(0, GROUND_Y + 2.1, 0))
		a._put(canvas[int(cafe.x > 0.0)], a._cyl(0.08, 1.9, 0.7, 8), cafe + Vector3(0, GROUND_Y + 3.4, 0))
	var pot := a._toon("cp_pot", Color("c8643a"), 0.05)
	var lemon_leaf := a._toon("cp_lemon_leaf", Color("3f8a3a"), 0.05)
	var lemon := a._toon("cp_lemon", Color("ffd83a"), 0.02)
	for arc: Vector2 in [Vector2(PI * 1.2, PI * 1.36), Vector2(PI * 1.64, PI * 1.84)]:
		for at in a._arc_ring(2, 12.6, 13.4, arc.x, arc.y):
			potted_lemon(a, at, 1.0, pot, wood, lemon_leaf, lemon)
	# Cypresses and olive groves round the town, and the hill town beyond the canal.
	var cyp := a._toon("cp_cypress", Color("2f5a32"), 0.05)
	var trunk := a._toon("cp_trunk", Color("5a4030"), 0.03)
	for at in a._ring(14, 30.0, 34.0):
		if not a._in_front(at) and at.z > -24.0:
			cypress(a, at, a._rng.randf_range(7.0, 9.5), cyp, trunk)
	var olive_leaves := [a._toon("cp_olive_a", Color("8aa070"), 0.05), a._toon("cp_olive_b", Color("a8b890"), 0.05)]
	for at in a._ring(16, 36.0, 46.0):
		if not a._in_front(at) and at.z > -30.0:
			olive_tree(a, at, a._rng.randf_range(1.1, 1.5), trunk, olive_leaves)
	var hill := a._toon("cp_hill", Color("94b060"), 0.0)
	var town := Vector3(4.0, 0, -76.0)
	a._put(hill, ball(), town + Vector3(0, GROUND_Y - 6.0, 0), 0.0, Vector3(42.0, 12.0, 20.0))
	var tower := a._toon("cp_tower", Color("d8c49a"), 0.05)
	var slit := a._toon("cp_slit", Color("3a3040"), 0.0)
	for k2 in 14:
		var dx := a._rng.randf_range(-16.0, 16.0)
		var dz := a._rng.randf_range(-4.0, 6.0)
		var top := -6.0 + 12.0 * sqrt(maxf(0.0, 1.0 - pow(dx / 42.0, 2.0) - pow(dz / 20.0, 2.0)))
		var at := town + Vector3(dx, GROUND_Y + top - 0.6, dz)
		var hw := a._rng.randf_range(2.4, 3.6)
		a._put(walls[k2 % walls.size()], a._box(Vector3(hw, 2.4, 2.6)), at + Vector3(0, 1.2, 0))
		a._put(keys["roof"], roof(hw * 0.5 + 0.3, 1.6, [[1.6, 0.9]]), at + Vector3(0, 2.4, 0))
	for dx: float in [-11.0, -4.0, 2.5, 9.0]:
		var top := -6.0 + 12.0 * sqrt(maxf(0.0, 1.0 - pow(dx / 42.0, 2.0)))
		var th := a._rng.randf_range(7.0, 9.5)
		var at := town + Vector3(dx, GROUND_Y + top - 0.6, a._rng.randf_range(-1.0, 1.0))
		a._put(tower, a._box(Vector3(1.8, th, 1.8)), at + Vector3(0, th * 0.5, 0))
		for row in 3:
			a._put(slit, a._box(Vector3(0.35, 0.8, 0.1)), at + Vector3(0, th * (0.45 + row * 0.18), 0.92))
	for k2 in 12:
		var dx := lerpf(-26.0, 26.0, k2 / 11.0) + a._rng.randf_range(-1.5, 1.5)
		var top := -6.0 + 12.0 * sqrt(maxf(0.0, 1.0 - pow(dx / 42.0, 2.0) - pow(9.0 / 20.0, 2.0)))
		cypress(a, town + Vector3(dx, top - 0.5, 9.0), a._rng.randf_range(4.5, 6.0), cyp, trunk)
	far_hills(a, [a._toon("cp_far_gold", Color("d8b868"), 0.0), a._toon("cp_far_green", Color("9aac68"), 0.0), a._toon("cp_far_sage", Color("b0b88a"), 0.0)],
		12, 82.0, 100.0, 7.0, 13.0)


## A Paris-style building facing along `yaw`: cream stone, two storeys of tall windows with iron
## rails and a long balcony, a grey zinc mansard roof with dormers and chimney pots, and a shop or
## café front under a striped awning on the ground floor.
static func paris_building(a: Arena3D, at: Vector3, yaw: float, w: float, keys: Dictionary, shop: String, awning: Array) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 5.0
	var front := d * 0.5
	var h := 7.0
	a._put(keys["stone"], a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["cornice"], a._box(Vector3(w + 0.3, 0.3, d + 0.3)), at + Vector3(0, GROUND_Y + h - 0.15, 0), yaw)
	a._put(keys["cornice"], a._box(Vector3(w + 0.1, 0.2, d + 0.1)), at + Vector3(0, GROUND_Y + 2.9, 0), yaw)
	# The shop front and its striped awning.
	a._put(shop, a._box(Vector3(w - 0.6, 2.5, 0.16)), a._at(at, hf, hs, Vector3(0, 1.25, front + 0.02)), yaw)
	a._put(keys["glass"], a._box(Vector3(w - 1.6, 1.5, 0.18)), a._at(at, hf, hs, Vector3(0, 1.1, front + 0.03)), yaw)
	a._put(keys["gilt"], a._box(Vector3(w - 1.0, 0.32, 0.2)), a._at(at, hf, hs, Vector3(0, 2.2, front + 0.04)), yaw)
	var stripes := int((w - 0.6) / 0.55)
	var sw := (w - 0.6) / stripes
	for k in stripes:
		var x := -w * 0.5 + 0.3 + (k + 0.5) * sw
		a._put(awning[k % 2], a._box(Vector3(sw, 0.08, 1.7)), a._at(at, hf, hs, Vector3(x, 2.45, front + 0.78)), yaw, Vector3.ONE, Vector3(-0.42, 0, 0))
		a._put(awning[k % 2], a._box(Vector3(sw, 0.35, 0.06)), a._at(at, hf, hs, Vector3(x, 1.96, front + 1.57)), yaw)
	# Two storeys of tall windows; iron rails, and a long balcony on the first floor.
	var cols := maxi(2, int(w / 1.9))
	for row in 2:
		var y := 3.3 + row * 1.85
		for k in cols:
			var x := -w * 0.5 + (k + 0.5) * w / cols
			a._put(keys["frame"], a._box(Vector3(1.0, 1.55, 0.12)), a._at(at, hf, hs, Vector3(x, y + 0.75, front + 0.02)), yaw)
			a._put(keys["glass"], a._box(Vector3(0.72, 1.3, 0.14)), a._at(at, hf, hs, Vector3(x, y + 0.72, front + 0.03)), yaw)
			if row == 1:
				a._put(keys["iron"], a._box(Vector3(1.0, 0.42, 0.08)), a._at(at, hf, hs, Vector3(x, y + 0.24, front + 0.28)), yaw)
	a._put(keys["iron"], a._box(Vector3(w - 0.2, 0.12, 0.7)), a._at(at, hf, hs, Vector3(0, 3.2, front + 0.35)), yaw)
	a._put(keys["iron"], a._box(Vector3(w - 0.2, 0.5, 0.06)), a._at(at, hf, hs, Vector3(0, 3.5, front + 0.68)), yaw)
	# The zinc mansard roof with its dormers and a chimney stack with pots.
	a._put(keys["zinc"], roof(w * 0.5, front, [[0.6, 1.9], [front, 2.5]]), at + Vector3(0, GROUND_Y + h, 0), yaw)
	for k in cols:
		var x := -w * 0.5 + (k + 0.5) * w / cols
		a._put(keys["frame"], a._box(Vector3(0.8, 1.0, 0.7)), a._at(at, hf, hs, Vector3(x, h + 0.5, front - 0.45)), yaw)
		a._put(keys["glass"], a._box(Vector3(0.5, 0.65, 0.72)), a._at(at, hf, hs, Vector3(x, h + 0.48, front - 0.44)), yaw)
		a._put(keys["zinc"], roof(0.5, 0.42, [[0.42, 0.4]]), a._at(at, hf, hs, Vector3(x, h + 1.0, front - 0.45)), yaw)
	var stack := at + hs * (w * 0.25)
	a._put(keys["chimney"], a._box(Vector3(1.4, 1.3, 0.8)), stack + Vector3(0, GROUND_Y + h + 2.5, 0), yaw)
	for k in 3:
		a._put(keys["pot"], a._cyl(0.14, 0.16, 0.45, 6), stack + hs * (-0.45 + k * 0.45) + Vector3(0, GROUND_Y + h + 3.35, 0))


## A bistro table with two rattan chairs, set along `yaw`.
static func bistro_set(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var turn := Basis(Vector3.UP, yaw)
	a._put(keys["iron"], a._cyl(0.06, 0.3, 1.0, 6), base + Vector3(0, 0.5, 0))
	a._put(keys["marble"], a._cyl(0.55, 0.55, 0.08, 12), base + Vector3(0, 1.04, 0))
	for side: float in [-1.0, 1.0]:
		var c := base + turn * Vector3(side * 0.95, 0, 0)
		a._put(keys["rattan"], a._cyl(0.32, 0.32, 0.1, 8), c + Vector3(0, 0.62, 0))
		a._put(keys["bentwood"], a._cyl(0.04, 0.04, 0.6, 4), c + Vector3(0, 0.3, 0))
		a._put(keys["bentwood"], a._torus(0.22, 0.3, 10), c + turn * Vector3(side * 0.3, 1.0, 0), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))


## A boulevard street lamp: a dark green iron post with a glowing lantern on top.
static func street_lamp(a: Arena3D, at: Vector3, h: float, iron: String, glow: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(iron, a._cyl(0.32, 0.42, 0.7, 8), base + Vector3(0, 0.35, 0))
	a._put(iron, a._cyl(0.1, 0.15, h, 8), base + Vector3(0, h * 0.5, 0))
	a._put(iron, a._torus(0.1, 0.24, 10), base + Vector3(0, h * 0.45, 0))
	a._put(glow, a._cyl(0.4, 0.27, 0.9, 4), base + Vector3(0, h + 0.5, 0), PI / 4.0)
	a._put(iron, a._cyl(0.0, 0.55, 0.45, 4), base + Vector3(0, h + 1.15, 0), PI / 4.0)
	a._put(iron, a._sphere(0.1), base + Vector3(0, h + 1.45, 0))


## A plane tree: a pale, patchy trunk and a broad round crown.
static func plane_tree(a: Arena3D, at: Vector3, s: float, bark: String, patch: String, crowns: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(bark, a._cyl(0.3 * s, 0.4 * s, 4.2 * s, 7), base + Vector3(0, 2.1 * s, 0))
	for k in 5:
		var ang := a._rng.randf() * TAU
		a._put(patch, a._bead(0.16 * s), base + Vector3(cos(ang) * 0.34 * s, (0.7 + k * 0.7) * s, sin(ang) * 0.34 * s))
	for k in 4:
		var off := Vector3(a._rng.randf_range(-1.2, 1.2), a._rng.randf_range(-0.2, 0.6), a._rng.randf_range(-1.2, 1.2)) * s
		a._put(crowns[k % crowns.size()], ball(), base + Vector3(0, 5.2 * s, 0) + off, 0.0, Vector3(2.0, 1.5, 2.0) * s)


## A round poster column: coloured posters round a cream drum under a green dome.
static func poster_column(a: Arena3D, at: Vector3, green: String, cream: String, posters: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(green, a._cyl(1.05, 1.15, 0.5, 14), base + Vector3(0, 0.25, 0))
	a._put(cream, a._cyl(0.95, 0.95, 3.0, 14), base + Vector3(0, 2.0, 0))
	for k in 6:
		var ang := TAU * k / 6.0
		a._put(posters[k % posters.size()], a._box(Vector3(0.85, 1.5, 0.08)), base + Vector3(cos(ang) * 0.95, 2.0, sin(ang) * 0.95), PI / 2.0 - ang)
	a._put(green, a._cyl(1.1, 1.0, 0.3, 14), base + Vector3(0, 3.6, 0))
	a._put(green, a._lathe(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.9, 0.45), Vector2(0.55, 0.85), Vector2(0.0, 1.0)]), 14), base + Vector3(0, 3.75, 0))
	a._put(green, a._cyl(0.06, 0.12, 0.6, 6), base + Vector3(0, 5.0, 0))


## A stone farmhouse of the south: rough walls, blue shutters and a low tiled roof.
static func farmhouse(a: Arena3D, at: Vector3, yaw: float, w: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 5.0
	a._put(keys["mas"], a._box(Vector3(w, 4.2, d)), at + Vector3(0, GROUND_Y + 2.1, 0), yaw)
	for k in 3:
		var x := -w * 0.32 + k * w * 0.32
		for side: float in [-1.0, 1.0]:
			a._put(keys["shutter"], a._box(Vector3(0.5, 1.2, 0.1)), a._at(at, hf, hs, Vector3(x + side * 0.55, 2.8, d * 0.5 + 0.03)), yaw)
		a._put(keys["glass"], a._box(Vector3(0.6, 1.1, 0.08)), a._at(at, hf, hs, Vector3(x, 2.8, d * 0.5 + 0.02)), yaw)
	a._put(keys["shutter"], a._box(Vector3(1.1, 2.0, 0.1)), a._at(at, hf, hs, Vector3(0, 1.0, d * 0.5 + 0.03)), yaw)
	a._put(keys["tile"], roof(w * 0.5 + 0.4, d * 0.5 + 0.4, [[d * 0.5 + 0.4, 1.5]]), at + Vector3(0, GROUND_Y + 4.2, 0), yaw)


# --- Café & Lavender (France) ---------------------------------------------------------------------

static func _cafe_lavender(a: Arena3D) -> void:
	# A café square under zinc rooftops: cream stone buildings with tall windows, iron balconies and
	# striped awnings over the cafés, bistro tables, street lamps, a poster column, a fountain and
	# plane trees; at the back the square opens onto lavender fields in long purple rows rolling
	# away to a stone farmhouse, cypresses and blue hills.
	var keys := {"stone": a._toon("cl_stone", Color("efe2c8"), 0.06), "cornice": a._toon("cl_cornice", Color("fbf4e4"), 0.04),
		"frame": a._toon("cl_frame", Color("fbf4e4"), 0.03), "glass": a._toon("cl_glass", Color("3a3a50"), 0.0),
		"iron": a._toon("cl_iron", Color("2a2a34"), 0.03), "zinc": a._toon("cl_zinc", Color("8896a8"), 0.06),
		"chimney": a._toon("cl_chimney", Color("d8c8b0"), 0.05), "pot": a._toon("cl_pot", Color("c8704a"), 0.03),
		"gilt": a._toon("cl_gilt", Color("e8c060"), 0.02), "marble": a._toon("cl_marble", Color("f6f2ea"), 0.03),
		"rattan": a._toon("cl_rattan", Color("d8b070"), 0.03), "bentwood": a._toon("cl_bentwood", Color("5a3424"), 0.02),
		"mas": a._toon("cl_mas", Color("e8d8b8"), 0.06), "shutter": a._toon("cl_shutter", Color("6a8ab8"), 0.03),
		"tile": a._toon("cl_tile", Color("c8704a"), 0.06)}
	var white := a._toon("cl_white", Color("fbf7f0"), 0.03)
	var shops := [a._toon("cl_shop_green", Color("2a5a44"), 0.04), a._toon("cl_shop_red", Color("8a2034"), 0.04), a._toon("cl_shop_blue", Color("2a4a7a"), 0.04)]
	var awnings := [[a._toon("cl_awning_red", Color("c8302a"), 0.03), white], [a._toon("cl_awning_green", Color("2f7a5a"), 0.03), white],
		[a._toon("cl_awning_blue", Color("3a5ab0"), 0.03), white]]
	# Buildings round the square, open at the back.
	var n := 0
	for at in a._ring(10, 23.0, 26.0):
		if a._in_front(at) or at.z < -12.0:
			continue
		paris_building(a, at, atan2(at.x, at.z), a._rng.randf_range(6.5, 8.5), keys, shops[n % shops.size()], awnings[n % awnings.size()])
		n += 1
	for at: Vector3 in [Vector3(-23.0, 0, -15.0), Vector3(23.5, 0, -14.0)]:
		paris_building(a, at, atan2(at.x, at.z), 8.0, keys, shops[n % shops.size()], awnings[n % awnings.size()])
		n += 1
	# Café tables, lamps, a poster column and a fountain on the square.
	for spot: Vector3 in [Vector3(-17.5, 0, 3.0), Vector3(-19.5, 0, -2.0), Vector3(-18.0, 0, -6.5), Vector3(17.5, 0, 3.5), Vector3(19.5, 0, -1.5)]:
		bistro_set(a, spot, atan2(spot.x, spot.z) + PI / 2.0, keys)
	var lamp_iron := a._toon("cl_lamp_iron", Color("2a4a3a"), 0.03)
	var lamp_glow := a._glow("cl_lamp_glow", Color("ffe8a8"), 1.3)
	for spot: Vector3 in [Vector3(-13.0, 0, -12.5), Vector3(13.0, 0, -12.5), Vector3(-16.0, 0, 7.0), Vector3(16.0, 0, 7.0)]:
		street_lamp(a, spot, 4.2, lamp_iron, lamp_glow)
	var posters := [a._toon("cl_poster_a", Color("e8a03a"), 0.02), a._toon("cl_poster_b", Color("c8302a"), 0.02), a._toon("cl_poster_c", Color("3a6ab8"), 0.02),
		a._toon("cl_poster_d", Color("f0d860"), 0.02)]
	poster_column(a, Vector3(-14.5, 0, -10.0), lamp_iron, keys["marble"], posters)
	var fountain := Vector3(15.0, 0, -9.0)
	var basin := a._toon("cl_basin", Color("d8ccb4"), 0.05)
	a._put(basin, a._cyl(2.6, 2.7, 0.7, 16), fountain + Vector3(0, GROUND_Y + 0.35, 0))
	a._put(a._toon("cl_fountain_water", Color("6ab0c8"), 0.0), a._cyl(2.35, 2.35, 0.6, 16), fountain + Vector3(0, GROUND_Y + 0.38, 0))
	a._put(basin, a._cyl(0.3, 0.45, 2.0, 8), fountain + Vector3(0, GROUND_Y + 1.4, 0))
	a._put(basin, a._lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(1.0, 0.35), Vector2(1.05, 0.45), Vector2(0.0, 0.45)]), 12), fountain + Vector3(0, GROUND_Y + 2.3, 0))
	a._put(a._glow("cl_spray", Color("dff6ff"), 1.1), a._sphere(0.4), fountain + Vector3(0, GROUND_Y + 3.0, 0), 0.0, Vector3(1.0, 1.3, 1.0))
	# Plane trees round the square.
	var bark := a._toon("cl_bark", Color("c8c0a0"), 0.04)
	var patch := a._toon("cl_bark_patch", Color("8a8a70"), 0.0)
	var crowns := [a._toon("cl_plane_a", Color("6a9a4a"), 0.06), a._toon("cl_plane_b", Color("82ae58"), 0.06)]
	for at in a._ring(12, 29.0, 34.0):
		if not a._in_front(at) and at.z > -16.0:
			plane_tree(a, at, a._rng.randf_range(1.0, 1.25), bark, patch, crowns)
	# A low stone balustrade at the back of the square, and the lavender fields beyond.
	a._put(basin, a._box(Vector3(26.0, 0.9, 0.6)), Vector3(0, GROUND_Y + 0.45, -15.0))
	a._put(keys["cornice"], a._box(Vector3(26.4, 0.2, 0.8)), Vector3(0, GROUND_Y + 1.0, -15.0))
	a._put(a._toon("cl_field", Color("8aa850"), 0.0), a._box(Vector3(160.0, 0.06, 80.0)), Vector3(0, GROUND_Y + 0.03, -57.0))
	var lav := [a._toon("cl_lavender", Color("8a6ad0"), 0.04), a._toon("cl_lavender_hi", Color("a486e0"), 0.04)]
	var mas_x := Vector2(13.0, 32.0)
	for k in 41:
		var x := -60.0 + k * 3.0
		var spans: Array = [Vector2(-17.5, -90.0)]
		if x > mas_x.x and x < mas_x.y:
			spans = [Vector2(-17.5, -36.0), Vector2(-49.0, -90.0)]
		for span: Vector2 in spans:
			a._put(lav[k % 2], a._tube([Vector3(x, GROUND_Y + 0.15, span.x), Vector3(x, GROUND_Y + 0.15, span.y)], 0.85, 6), Vector3.ZERO)
	farmhouse(a, Vector3(23.0, 0, -42.0), atan2(23.0, -42.0), 9.0, keys)
	var cyp := a._toon("cl_cypress", Color("2f5a32"), 0.05)
	var trunk := a._toon("cl_trunk", Color("5a4030"), 0.03)
	for at: Vector3 in [Vector3(16.5, 0, -40.0), Vector3(15.0, 0, -44.5), Vector3(30.5, 0, -45.0)]:
		cypress(a, at, a._rng.randf_range(6.5, 8.0), cyp, trunk)
	for k in 9:
		cypress(a, Vector3(-60.0 + k * 6.5 + a._rng.randf_range(-1.0, 1.0), 0, -92.0), a._rng.randf_range(7.0, 9.0), cyp, trunk)
	far_hills(a, [a._toon("cl_hill_a", Color("8a92c4"), 0.0), a._toon("cl_hill_b", Color("a2aad0"), 0.0)], 9, 100.0, 115.0, 10.0, 16.0, true)
	far_hills(a, [a._toon("cl_hill_c", Color("9aac70"), 0.0)], 8, 80.0, 95.0, 6.0, 10.0)


## A whitewashed patio wall `length` long facing along `yaw`: a tiled dado of little blue, yellow and
## green squares, green doors in ochre frames, barred windows upstairs, rows of blue pots of red
## geraniums hung on the wall, and a tiled roof cap.
static func patio_wall(a: Arena3D, at: Vector3, yaw: float, length: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var h := 7.2
	var d := 3.0
	var front := d * 0.5
	a._put(keys["white"], a._box(Vector3(length, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["blue"], a._box(Vector3(length, 1.3, 0.08)), a._at(at, hf, hs, Vector3(0, 0.65, front + 0.03)), yaw)
	a._put(keys["yellow"], a._box(Vector3(length, 0.14, 0.12)), a._at(at, hf, hs, Vector3(0, 1.35, front + 0.04)), yaw)
	var tiles := int(length / 0.65)
	for k in tiles:
		var x := -length * 0.5 + (k + 0.5) * length / tiles
		for row in 2:
			var key: String = [keys["yellow"], keys["white"], keys["green"]][(k + row * 2) % 3]
			a._put(key, a._box(Vector3(0.36, 0.36, 0.1)), a._at(at, hf, hs, Vector3(x, 0.38 + row * 0.55, front + 0.05)), yaw, Vector3.ONE, Vector3(0, 0, PI / 4.0))
	var doors := maxi(2, int(length / 8.0))
	for k in doors:
		var x := -length * 0.5 + (k + 0.5) * length / doors
		a._put(keys["ochre"], a._slab(round_arch(2.2, 3.3), 0.12), a._at(at, hf, hs, Vector3(x, 0.0, front + 0.08)), yaw)
		a._put(keys["door"], a._slab(round_arch(1.6, 3.0), 0.16), a._at(at, hf, hs, Vector3(x, 0.0, front + 0.1)), yaw)
		a._put(keys["iron"], a._cyl(0.18, 0.12, 0.5, 4), a._at(at, hf, hs, Vector3(x + 1.6, 3.0, front + 0.3)), yaw + PI / 4.0)
		for side: float in [-1.0, 1.0]:
			var wx := x + side * length / doors * 0.3
			a._put(keys["glass"], a._box(Vector3(1.1, 1.5, 0.1)), a._at(at, hf, hs, Vector3(wx, 5.4, front + 0.02)), yaw)
			for bar in 4:
				a._put(keys["iron"], a._box(Vector3(0.07, 1.6, 0.08)), a._at(at, hf, hs, Vector3(wx - 0.39 + bar * 0.26, 5.4, front + 0.18)), yaw)
			a._put(keys["iron"], a._box(Vector3(1.3, 0.08, 0.3)), a._at(at, hf, hs, Vector3(wx, 4.6, front + 0.2)), yaw)
	var pots := int(length / 1.3)
	for row in 2:
		for k in pots:
			var x := -length * 0.5 + (k + 0.5 + row * 0.5) * length / pots
			if x > length * 0.5 - 0.5:
				continue
			var y := 3.6 + row * 0.95
			a._put(keys["pot"], a._cyl(0.24, 0.17, 0.42, 6), a._at(at, hf, hs, Vector3(x, y, front + 0.28)), yaw)
			a._put(keys["geranium"] if (k + row) % 3 != 0 else keys["pink"], ball(), a._at(at, hf, hs, Vector3(x, y + 0.3, front + 0.32)), 0.0, Vector3(0.36, 0.26, 0.3))
	a._put(keys["tile"], roof(length * 0.5 + 0.3, front + 0.45, [[front + 0.45, 1.2]]), at + Vector3(0, GROUND_Y + h, 0), yaw)


## A low whitewashed arcade facing along `yaw`: round arches in ochre frames over shade, slim white
## columns between them and a tiled roof cap.
static func patio_arcade(a: Arena3D, at: Vector3, yaw: float, length: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var h := 4.6
	var d := 3.0
	var front := d * 0.5
	a._put(keys["white"], a._box(Vector3(length, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	var bays := int(length / 3.3)
	var bay := length / bays
	for k in bays:
		var x := -length * 0.5 + (k + 0.5) * bay
		a._put(keys["ochre"], a._slab(round_arch(2.6, 3.7, 10), 0.12), a._at(at, hf, hs, Vector3(x, 0.0, front + 0.02)), yaw)
		a._put(keys["shade"], a._slab(round_arch(2.1, 3.4, 10), 0.16), a._at(at, hf, hs, Vector3(x, 0.0, front + 0.04)), yaw)
		if k > 0:
			var cx := -length * 0.5 + k * bay
			a._put(keys["white"], a._cyl(0.2, 0.24, 3.2, 8), a._at(at, hf, hs, Vector3(cx, 1.6, front + 0.35)))
			a._put(keys["ochre"], a._box(Vector3(0.6, 0.3, 0.6)), a._at(at, hf, hs, Vector3(cx, 3.3, front + 0.35)), yaw)
	a._put(keys["blue"], a._box(Vector3(length, 0.3, 0.1)), a._at(at, hf, hs, Vector3(0, 4.05, front + 0.03)), yaw)
	a._put(keys["tile"], roof(length * 0.5 + 0.3, front + 0.45, [[front + 0.45, 1.1]]), at + Vector3(0, GROUND_Y + h, 0), yaw)


## An orange tree in a tiled octagonal planter: a round dark crown hung with oranges and blossom.
static func orange_tree(a: Arena3D, at: Vector3, s: float, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["blue"], a._cyl(1.0 * s, 1.05 * s, 0.7 * s, 8), base + Vector3(0, 0.35 * s, 0), PI / 8.0)
	a._put(keys["white"], a._cyl(1.08 * s, 1.08 * s, 0.16 * s, 8), base + Vector3(0, 0.74 * s, 0), PI / 8.0)
	a._put(keys["trunk"], a._cyl(0.14 * s, 0.2 * s, 1.8 * s, 6), base + Vector3(0, 1.6 * s, 0))
	var crown := base + Vector3(0, 3.2 * s, 0)
	a._put(keys["leaf"], ball(), crown, a._rng.randf() * TAU, Vector3(1.7, 1.45, 1.7) * s)
	for k in 10:
		var ang := TAU * k / 10.0 + a._rng.randf() * 0.4
		var lat := a._rng.randf_range(-0.5, 0.6)
		var dir := Vector3(cos(ang) * cos(lat), sin(lat), sin(ang) * cos(lat))
		a._put(keys["orange"] if k % 3 != 2 else keys["blossom"], a._bead((0.2 if k % 3 != 2 else 0.14) * s), crown + Vector3(dir.x * 1.65, dir.y * 1.4, dir.z * 1.65) * s)


# --- Azulejo Patio (Spain) ------------------------------------------------------------------------

static func _azulejo_patio(a: Arena3D) -> void:
	# An Andalusian courtyard: whitewashed walls with a tiled dado, green doors, barred windows and
	# rows of blue pots of red geraniums, a low arcade of ochre-framed arches at the back, orange
	# trees in tiled planters round a star-shaped tiled fountain, big clay jars and bougainvillea;
	# over the arcade, a white hill village with tiled roofs among olive groves, and a dry sierra.
	var keys := {"white": a._toon("ap_white", Color("fbf8f0"), 0.06), "blue": a._toon("ap_blue", Color("1f4ab0"), 0.04),
		"yellow": a._toon("ap_yellow", Color("e8a820"), 0.03), "green": a._toon("ap_green", Color("2a8a5a"), 0.03),
		"ochre": a._toon("ap_ochre", Color("e8b860"), 0.04), "door": a._toon("ap_door", Color("1f6a4a"), 0.03),
		"glass": a._toon("ap_glass", Color("3a3444"), 0.0), "iron": a._toon("ap_iron", Color("2a2630"), 0.02),
		"pot": a._toon("ap_pot", Color("2a5ab8"), 0.03), "geranium": a._toon("ap_geranium", Color("e8243a"), 0.03),
		"pink": a._toon("ap_pink", Color("ff5a8a"), 0.03), "tile": a._toon("ap_tile", Color("c8704a"), 0.06),
		"shade": a._toon("ap_shade", Color("5a4a50"), 0.0), "trunk": a._toon("ap_trunk", Color("6a4a30"), 0.04),
		"leaf": a._toon("ap_leaf", Color("2f7a3a"), 0.06), "orange": a._toon("ap_orange", Color("f08a1a"), 0.02),
		"blossom": a._toon("ap_blossom", Color("fffaf0"), 0.02)}
	# The courtyard: two storeys of whitewashed walls on the sides, a low arcade at the back.
	patio_arcade(a, Vector3(0, 0, -17.0), PI, 36.0, keys)
	patio_wall(a, Vector3(-19.0, 0, -6.5), -PI / 2.0, 25.0, keys)
	patio_wall(a, Vector3(19.0, 0, -6.5), PI / 2.0, 25.0, keys)
	# Orange trees in tiled planters, and the star fountain.
	for at: Vector3 in [Vector3(-13.5, 0, -11.5), Vector3(13.5, 0, -11.5), Vector3(-14.5, 0, -3.0), Vector3(14.5, 0, -3.0), Vector3(-14.0, 0, 5.0), Vector3(14.0, 0, 5.0)]:
		if a._off_tables(at, 0.4):
			orange_tree(a, at, 1.0, keys)
	var fountain := Vector3(0, GROUND_Y, -11.0)
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	a._append(keys["blue"], a._slab(a._star_poly(8, 3.2, 2.55, 22.5), 0.8), Transform3D(flat, fountain + Vector3(0, 0.4, 0)))
	a._append(keys["white"], a._slab(a._star_poly(8, 3.25, 2.6, 22.5), 0.12), Transform3D(flat, fountain + Vector3(0, 0.84, 0)))
	a._append(a._toon("ap_water", Color("5ab8d0"), 0.0), a._slab(a._star_poly(8, 2.7, 2.15, 22.5), 0.1), Transform3D(flat, fountain + Vector3(0, 0.88, 0)))
	a._put(keys["white"], a._cyl(0.25, 0.4, 1.8, 8), fountain + Vector3(0, 1.4, 0))
	a._put(keys["blue"], a._lathe(PackedVector2Array([Vector2(0.25, 0.0), Vector2(1.0, 0.3), Vector2(1.05, 0.42), Vector2(0.0, 0.4)]), 12), fountain + Vector3(0, 2.25, 0))
	a._put(keys["white"], a._cyl(0.12, 0.18, 0.6, 8), fountain + Vector3(0, 2.9, 0))
	a._put(a._glow("ap_spray", Color("e0f6ff"), 1.1), a._sphere(0.35), fountain + Vector3(0, 3.35, 0), 0.0, Vector3(1.0, 1.3, 1.0))
	# Big clay jars and bougainvillea in the corners.
	var clay := a._toon("ap_clay", Color("c8805a"), 0.05)
	for at: Vector3 in [Vector3(-16.0, 0, -14.6), Vector3(-15.0, 0, -15.0), Vector3(16.2, 0, -14.4)]:
		a._put(clay, a._lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.75, 0.5), Vector2(0.8, 0.9), Vector2(0.5, 1.5), Vector2(0.4, 1.6), Vector2(0.0, 1.6)]), 10),
			at + Vector3(0, GROUND_Y, 0))
	var bougain := [a._toon("ap_bougain", Color("d8247a"), 0.04), a._toon("ap_bougain_hi", Color("f04a9a"), 0.04)]
	var vine := a._toon("ap_vine", Color("3a7a3a"), 0.04)
	for corner: Vector3 in [Vector3(-17.0, 0, -14.6), Vector3(17.0, 0, -14.6)]:
		var inward := -signf(corner.x)
		for k in 16:
			var at := corner + Vector3(inward * a._rng.randf_range(0.0, 2.6), GROUND_Y + 1.2 + a._rng.randf() * 5.4, a._rng.randf_range(-0.2, 0.9))
			var key: String = vine if k % 3 == 0 else bougain[k % 2]
			a._put(key, ball(), at, a._rng.randf() * TAU, Vector3(0.7, 0.55, 0.45) * a._rng.randf_range(0.7, 1.1))
	# The white village on the hill behind, olive groves and the sierra.
	var hill := a._toon("ap_hill", Color("c8b070"), 0.0)
	var village := Vector3(-6.0, 0, -62.0)
	a._put(hill, ball(), village + Vector3(0, GROUND_Y - 9.5, 0), 0.0, Vector3(46.0, 16.0, 24.0))
	for k in 22:
		var dx := a._rng.randf_range(-20.0, 20.0)
		var dz := a._rng.randf_range(-6.0, 10.0)
		var top := -9.5 + 16.0 * sqrt(maxf(0.0, 1.0 - pow(dx / 46.0, 2.0) - pow(dz / 24.0, 2.0)))
		var at := village + Vector3(dx, GROUND_Y + top - 0.8, dz)
		var hw := a._rng.randf_range(2.2, 3.4)
		var hh := a._rng.randf_range(2.0, 3.0)
		a._put(keys["white"], a._box(Vector3(hw, hh, 2.6)), at + Vector3(0, hh * 0.5, 0))
		a._put(keys["tile"], roof(hw * 0.5 + 0.25, 1.55, [[1.55, 0.8]]), at + Vector3(0, hh, 0))
	var trunk := a._toon("ap_olive_trunk", Color("6a5a40"), 0.03)
	var olive := [a._toon("ap_olive_a", Color("8aa070"), 0.05), a._toon("ap_olive_b", Color("a8b48a"), 0.05)]
	for at in a._ring(18, 30.0, 44.0):
		if not a._in_front(at) and absf(at.x) > 22.0:
			olive_tree(a, at, a._rng.randf_range(1.0, 1.4), trunk, olive)
	for k in 10:
		var x := lerpf(-50.0, 50.0, k / 9.0) + a._rng.randf_range(-3.0, 3.0)
		if absf(x + 6.0) > 22.0:
			olive_tree(a, Vector3(x, 0, -40.0 - a._rng.randf_range(0.0, 8.0)), a._rng.randf_range(1.1, 1.5), trunk, olive)
	var palm_trunk := a._toon("ap_palm", Color("a8783a"), 0.04)
	var frond := a._toon("ap_frond", Color("4a9a3a"), 0.04)
	for at: Vector3 in [Vector3(-27.0, 0, -24.0), Vector3(28.0, 0, -26.0), Vector3(24.0, 0, -32.0)]:
		a._palm(at, a._rng.randf_range(8.0, 10.0), palm_trunk, frond, trunk)
	far_hills(a, [a._toon("ap_sierra_a", Color("b0886a"), 0.0), a._toon("ap_sierra_b", Color("a0909a"), 0.0)], 10, 95.0, 115.0, 12.0, 18.0, true)
	far_hills(a, [a._toon("ap_far_olive", Color("a8a870"), 0.0)], 8, 70.0, 85.0, 5.0, 9.0)


## A thatched cottage facing along `yaw`: white or honey-stone walls, a deep rounded thatch with an
## eyebrow over the upstairs window, a brick chimney, a coloured door with roses climbing round it,
## hollyhocks and a white picket fence in front.
static func thatched_cottage(a: Arena3D, at: Vector3, yaw: float, w: float, wall: String, door: String, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 4.6
	var front := d * 0.5
	var h := 3.4
	a._put(wall, a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["thatch"], roof(w * 0.5 + 0.7, front + 0.8, [[0.35, 0.9], [0.9, 2.1], [front + 0.8, 3.4]]), at + Vector3(0, GROUND_Y + h - 0.3, 0), yaw)
	a._put(keys["glass"], a._box(Vector3(0.9, 0.7, 0.4)), a._at(at, hf, hs, Vector3(0, h + 0.45, front + 0.42)), yaw)
	a._put(keys["white"], a._box(Vector3(1.05, 0.12, 0.42)), a._at(at, hf, hs, Vector3(0, h + 0.1, front + 0.43)), yaw)
	a._put(keys["thatch"], ball(), a._at(at, hf, hs, Vector3(0, h + 0.95, front + 0.3)), yaw, Vector3(0.95, 0.42, 0.62))
	a._put(door, a._box(Vector3(1.0, 2.1, 0.12)), a._at(at, hf, hs, Vector3(0, 1.05, front + 0.02)), yaw)
	for side: float in [-1.0, 1.0]:
		var wx := side * w * 0.3
		a._put(keys["white"], a._box(Vector3(1.2, 1.1, 0.12)), a._at(at, hf, hs, Vector3(wx, 1.8, front + 0.02)), yaw)
		a._put(keys["glass"], a._box(Vector3(0.95, 0.85, 0.14)), a._at(at, hf, hs, Vector3(wx, 1.8, front + 0.03)), yaw)
		a._put(keys["white"], a._box(Vector3(0.08, 0.85, 0.16)), a._at(at, hf, hs, Vector3(wx, 1.8, front + 0.04)), yaw)
		a._put(keys["white"], a._box(Vector3(0.95, 0.08, 0.16)), a._at(at, hf, hs, Vector3(wx, 1.8, front + 0.04)), yaw)
	for k in 9:
		var ang := PI * k / 8.0
		a._put(keys["rose"] if k % 2 == 0 else keys["rose_red"], ball(), a._at(at, hf, hs, Vector3(cos(ang) * 0.75, 1.0 + sin(ang) * 1.45, front + 0.2)), 0.0, Vector3.ONE * 0.28)
		a._put(keys["leaf"], ball(), a._at(at, hf, hs, Vector3(cos(ang + 0.15) * 0.85, 0.85 + sin(ang + 0.15) * 1.45, front + 0.12)), 0.0, Vector3.ONE * 0.26)
	var chimney := at + hs * (w * 0.5 - 0.5)
	a._put(keys["brick"], a._box(Vector3(0.85, 3.6, 0.85)), chimney + Vector3(0, GROUND_Y + h + 1.0, 0), yaw)
	a._put(keys["pot"], a._cyl(0.18, 0.2, 0.45, 6), chimney + Vector3(0, GROUND_Y + h + 3.0, 0))
	# Hollyhocks by the door and a white picket fence with a gate.
	for side: float in [-1.0, 1.0]:
		var hx := side * (w * 0.5 - 0.6)
		a._put(keys["leaf"], a._cyl(0.05, 0.06, 2.4, 4), a._at(at, hf, hs, Vector3(hx, 1.2, front + 0.6)))
		for k in 4:
			a._put(keys["hollyhock"] if side < 0.0 else keys["rose"], a._bead(0.2), a._at(at, hf, hs, Vector3(hx + 0.12 * (k % 2), 1.3 + k * 0.32, front + 0.66)))
	var fence := front + 2.0
	var posts := int((w + 1.0) / 0.42)
	for k in posts:
		var x := -(w + 1.0) * 0.5 + (k + 0.5) * (w + 1.0) / posts
		if absf(x) < 0.7:
			continue
		a._put(keys["white"], a._box(Vector3(0.14, 1.0, 0.08)), a._at(at, hf, hs, Vector3(x, 0.5, fence)), yaw)
	for side: float in [-1.0, 1.0]:
		var half := (w + 1.0) * 0.5
		a._put(keys["white"], a._box(Vector3(half - 0.7, 0.1, 0.06)), a._at(at, hf, hs, Vector3(side * (half + 0.7) * 0.5, 0.7, fence + 0.06)), yaw)


## A white duck sitting on the water, facing `yaw`.
static func pond_duck(a: Arena3D, at: Vector3, yaw: float, white: String, beak: String) -> void:
	var turn := Basis(Vector3.UP, yaw)
	a._put(white, a._bead(0.4), at, yaw, Vector3(1.3, 0.8, 1.0))
	a._put(white, a._bead(0.22), at + turn * Vector3(0.38, 0.4, 0))
	a._put(beak, a._cyl(0.0, 0.1, 0.2, 4), at + turn * Vector3(0.6, 0.38, 0), yaw, Vector3.ONE, Vector3(0, 0, -PI / 2.0))


# --- Village Green (United Kingdom) ---------------------------------------------------------------

static func _village_green(a: Arena3D) -> void:
	# A village green in early summer: thatched cottages with roses round the doors, hollyhocks and
	# picket fences, a maypole hung with ribbons, bunting, a duck pond with reeds, a big oak and a
	# striped fete tent; beyond the green, a patchwork of fields and hedgerows with sheep, rolling
	# away to green hills.
	var keys := {"thatch": a._toon("vg_thatch", Color("c8a060"), 0.06), "glass": a._toon("vg_glass", Color("3a3a4a"), 0.0),
		"white": a._toon("vg_white", Color("fbf8f0"), 0.03), "rose": a._toon("vg_rose", Color("ff7aa0"), 0.03),
		"rose_red": a._toon("vg_rose_red", Color("d8243e"), 0.03), "leaf": a._toon("vg_leaf", Color("3a7a3a"), 0.03),
		"brick": a._toon("vg_brick", Color("b8644a"), 0.05), "pot": a._toon("vg_pot", Color("c8704a"), 0.03),
		"hollyhock": a._toon("vg_hollyhock", Color("e85ab0"), 0.02)}
	var walls := [a._toon("vg_whitewash", Color("f6f0e2"), 0.06), a._toon("vg_honey", Color("ecd29a"), 0.06), a._toon("vg_cream", Color("f2e6c8"), 0.06)]
	var doors := [a._toon("vg_door_red", Color("c8302a"), 0.03), a._toon("vg_door_green", Color("2f6a44"), 0.03), a._toon("vg_door_blue", Color("2a4a8a"), 0.03),
		a._toon("vg_door_yellow", Color("e8b830"), 0.03)]
	var n := 0
	for at in a._ring(11, 23.0, 26.0):
		if a._in_front(at):
			continue
		thatched_cottage(a, at, atan2(at.x, at.z), a._rng.randf_range(6.0, 7.5), walls[n % walls.size()], doors[n % doors.size()], keys)
		n += 1
	# The maypole and bunting behind the table.
	var pole := Vector3(0, 0, -15.0)
	a._put(keys["white"], a._cyl(0.18, 0.26, 9.0, 8), pole + Vector3(0, GROUND_Y + 4.5, 0))
	var ribbons := [a._toon("vg_ribbon_red", Color("e8344a"), 0.0), a._toon("vg_ribbon_blue", Color("3a6ad8"), 0.0), a._toon("vg_ribbon_yellow", Color("f0c030"), 0.0),
		a._toon("vg_ribbon_green", Color("3aa85a"), 0.0), a._toon("vg_ribbon_pink", Color("ff7ab0"), 0.0), a._toon("vg_ribbon_white", Color("fbf8f0"), 0.0)]
	for k in 12:
		var ang := TAU * k / 12.0
		var foot := pole + Vector3(cos(ang) * 3.6, GROUND_Y + 0.3, sin(ang) * 3.6)
		a._put(ribbons[k % ribbons.size()], a._tube([pole + Vector3(0, GROUND_Y + 8.6, 0), pole + Vector3(cos(ang) * 1.6, GROUND_Y + 5.0, sin(ang) * 1.6), foot], 0.07, 3), Vector3.ZERO)
	for k in 10:
		var ang := TAU * k / 10.0
		a._put(keys["rose"] if k % 2 == 0 else keys["hollyhock"], a._bead(0.28), pole + Vector3(cos(ang) * 0.45, GROUND_Y + 8.7, sin(ang) * 0.45))
	a._put(keys["leaf"], a._torus(0.3, 0.55, 12), pole + Vector3(0, GROUND_Y + 8.65, 0))
	var rope := a._toon("vg_rope", Color("f6f0e2"), 0.0)
	var flags := [ribbons[0], ribbons[1], ribbons[2], ribbons[3], ribbons[5]]
	for side: float in [-1.0, 1.0]:
		var post := Vector3(side * 13.0, 0, -13.0)
		a._put(keys["white"], a._cyl(0.1, 0.14, 6.0, 6), post + Vector3(0, GROUND_Y + 3.0, 0))
		a._bunting(post + Vector3(0, GROUND_Y + 5.8, 0), pole + Vector3(side * 0.3, GROUND_Y + 7.8, 0), 0.8, rope, flags, 12)
		a._bunting(post + Vector3(0, GROUND_Y + 5.8, 0), Vector3(side * 21.0, GROUND_Y + 5.2, -4.0), 1.0, rope, flags, 10)
	# The duck pond, the oak and the fete tent.
	var pond := Vector3(-15.5, 0, -8.0)
	var water := a._toon("vg_water", Color("5aa8c0"), 0.0)
	a._put(a._toon("vg_bank", Color("8a7a50"), 0.0), a._cyl(4.6, 4.8, 0.12, 20), pond + Vector3(0, GROUND_Y + 0.06, 0), 0.0, Vector3(1.0, 1.0, 0.75))
	a._put(water, a._cyl(4.2, 4.2, 0.16, 20), pond + Vector3(0, GROUND_Y + 0.08, 0), 0.0, Vector3(1.0, 1.0, 0.75))
	var reed := a._toon("vg_reed", Color("6a9a3a"), 0.02)
	var mace := a._toon("vg_bulrush", Color("6a4428"), 0.02)
	for k in 14:
		var ang := PI * 0.9 + k * 0.1
		var at := pond + Vector3(cos(ang) * 4.1, GROUND_Y, sin(ang) * 3.1)
		var rh := a._rng.randf_range(1.2, 2.0)
		a._put(reed, a._cyl(0.03, 0.05, rh, 4), at + Vector3(0, rh * 0.5, 0))
		if k % 3 == 0:
			a._put(mace, a._cyl(0.08, 0.08, 0.4, 5), at + Vector3(0, rh - 0.1, 0))
	var duck_white := a._toon("vg_duck", Color("fbfbf6"), 0.03)
	var beak := a._toon("vg_beak", Color("f0a020"), 0.02)
	for spot: Array in [[Vector3(-14.0, 0, -7.0), 0.3], [Vector3(-16.6, 0, -9.0), 2.5], [Vector3(-13.0, 0, -9.6), -1.2]]:
		pond_duck(a, spot[0] + Vector3(0, GROUND_Y + 0.25, 0), spot[1], duck_white, beak)
	var pad := a._toon("vg_pad", Color("4a8a3a"), 0.0)
	for k in 5:
		a._put(pad, a._cyl(0.45, 0.45, 0.04, 10), pond + Vector3(a._rng.randf_range(-2.8, 2.8), GROUND_Y + 0.18, a._rng.randf_range(-1.8, 1.8)))
	var bark := a._toon("vg_bark", Color("6a4a30"), 0.05)
	var oak := [a._toon("vg_oak_a", Color("4a8a3a"), 0.06), a._toon("vg_oak_b", Color("5f9a44"), 0.06)]
	var tree := Vector3(16.0, 0, -10.5)
	a._put(bark, a._tube([tree + Vector3(0, GROUND_Y, 0), tree + Vector3(0.3, GROUND_Y + 2.6, 0.1), tree + Vector3(-0.2, GROUND_Y + 4.2, 0)], 0.75, 7, 0.6), Vector3.ZERO)
	for k in 6:
		var ang := TAU * k / 6.0
		a._put(oak[k % 2], ball(), tree + Vector3(cos(ang) * 2.2, GROUND_Y + 5.6 + (k % 2) * 0.8, sin(ang) * 2.0), 0.0, Vector3(2.4, 1.9, 2.4))
	a._put(oak[0], ball(), tree + Vector3(0, GROUND_Y + 7.0, 0), 0.0, Vector3(2.6, 2.0, 2.6))
	var tent := Vector3(-17.5, 0, 3.5)
	var tent_green := a._toon("vg_tent", Color("3a8a5a"), 0.05)
	a._put(keys["white"], a._box(Vector3(4.4, 2.2, 4.4)), tent + Vector3(0, GROUND_Y + 1.1, 0))
	a._put(tent_green, a._cyl(0.0, 3.4, 2.0, 4), tent + Vector3(0, GROUND_Y + 3.2, 0), PI / 4.0)
	for k in 4:
		var ang := k * PI / 2.0
		a._put(tent_green, a._box(Vector3(0.7, 2.2, 0.06)), tent + Vector3(sin(ang) * 2.23, GROUND_Y + 1.1, cos(ang) * 2.23), ang)
	a._put(keys["white"], a._cyl(0.05, 0.05, 1.2, 4), tent + Vector3(0, GROUND_Y + 4.6, 0))
	a._put(ribbons[0], a._slab(PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.25), Vector2(0.0, 0.5)]), 0.05), tent + Vector3(0.05, GROUND_Y + 4.7, 0))
	# The patchwork of fields and hedgerows beyond the green, with sheep, and green hills.
	var fields := [a._toon("vg_field_a", Color("8ac05a"), 0.0), a._toon("vg_field_b", Color("6aa848"), 0.0), a._toon("vg_field_c", Color("f0d040"), 0.0),
		a._toon("vg_field_d", Color("c8b870"), 0.0), a._toon("vg_field_e", Color("9ac868"), 0.0)]
	var hedge := a._toon("vg_hedge", Color("2f6a32"), 0.04)
	for i in 9:
		for j in 5:
			var cx := -64.0 + i * 16.0
			var cz := -36.0 - j * 14.0
			a._put(fields[(i * 3 + j * 2) % fields.size()], a._box(Vector3(15.6, 0.05, 13.6)), Vector3(cx, GROUND_Y + 0.03, cz))
	for i in 10:
		a._put(hedge, ball(), Vector3(-72.0 + i * 16.0, GROUND_Y + 0.4, -63.0), 0.0, Vector3(0.9, 1.1, 28.0))
	for j in 6:
		a._put(hedge, ball(), Vector3(0, GROUND_Y + 0.4, -29.0 - j * 14.0), 0.0, Vector3(74.0, 1.1, 0.9))
	var wool := a._toon("vg_sheep", Color("f6f2e8"), 0.03)
	for k in 14:
		var at := Vector3(a._rng.randf_range(-50.0, 50.0), GROUND_Y + 0.5, a._rng.randf_range(-34.0, -60.0))
		a._put(wool, a._bead(0.6), at, 0.0, Vector3(1.3, 0.9, 1.0))
	for at in a._ring(10, 30.0, 34.0):
		if not a._in_front(at) and at.z > -24.0:
			a._round_tree(at, a._rng.randf_range(2.0, 2.6), bark, oak)
	far_hills(a, [a._toon("vg_hill_a", Color("6aa04a"), 0.0), a._toon("vg_hill_b", Color("82b05a"), 0.0)], 10, 92.0, 108.0, 9.0, 14.0, true)
	far_hills(a, [a._toon("vg_hill_c", Color("8aba62"), 0.0)], 8, 72.0, 86.0, 5.0, 8.0)


## A half-timbered town house with its steep gable to the square (`yaw`): white plaster between dark
## posts, rails and braces, each storey jutting a little over the one below, window boxes of red
## geraniums, shutters, a tiled roof and a timbered gable with a little window.
static func timber_house(a: Arena3D, at: Vector3, yaw: float, w: float, keys: Dictionary, plaster: String, shutter: String) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 6.0
	var storey := 2.2
	var posts := [-w * 0.5 + 0.12, -w / 6.0, w / 6.0, w * 0.5 - 0.12]
	for k in 3:
		var jut := k * 0.3
		var y0 := k * storey
		var front := d * 0.5 + jut + 0.02
		a._put(plaster if k > 0 else keys["stone"], a._box(Vector3(w, storey, d)), a._at(at, hf, hs, Vector3(0, y0 + storey * 0.5, jut)), yaw)
		for x: float in posts:
			a._put(keys["timber"], a._box(Vector3(0.22, storey, 0.12)), a._at(at, hf, hs, Vector3(x, y0 + storey * 0.5, front)), yaw)
		a._put(keys["timber"], a._box(Vector3(w + 0.1, 0.24, 0.16)), a._at(at, hf, hs, Vector3(0, y0 + storey - 0.12, front + 0.01)), yaw)
		for side: float in [-1.0, 1.0]:
			var panel_mid := side * (w / 6.0 + w / 3.0) * 0.5 + side * 0.06
			if k == 0:
				a._put(keys["glass"], a._box(Vector3(w / 3.0 - 0.7, 1.2, 0.14)), a._at(at, hf, hs, Vector3(panel_mid, 1.1, front)), yaw)
				continue
			a._put(keys["white"], a._box(Vector3(1.0, 1.15, 0.13)), a._at(at, hf, hs, Vector3(panel_mid, y0 + 1.15, front)), yaw)
			a._put(keys["glass"], a._box(Vector3(0.75, 0.9, 0.15)), a._at(at, hf, hs, Vector3(panel_mid, y0 + 1.15, front + 0.01)), yaw)
			a._put(shutter, a._box(Vector3(0.36, 1.05, 0.1)), a._at(at, hf, hs, Vector3(panel_mid - side * 0.72, y0 + 1.15, front + 0.03)), yaw)
			a._put(keys["box"], a._box(Vector3(1.0, 0.24, 0.36)), a._at(at, hf, hs, Vector3(panel_mid, y0 + 0.45, front + 0.18)), yaw)
			a._put(keys["geranium"], ball(), a._at(at, hf, hs, Vector3(panel_mid, y0 + 0.66, front + 0.22)), yaw, Vector3(0.55, 0.25, 0.24))
			var brace := Vector2(w / 3.0 - 0.3, storey - 0.3)
			a._put(keys["timber"], a._box(Vector3(0.16, brace.length() * 0.42, 0.1)), a._at(at, hf, hs, Vector3(side * (w * 0.5 - 0.5), y0 + 0.5, front)), yaw, Vector3.ONE,
				Vector3(0, 0, side * atan2(brace.x, brace.y)))
		if k > 0:
			a._put(keys["white"], a._box(Vector3(0.9, 1.15, 0.13)), a._at(at, hf, hs, Vector3(0, y0 + 1.15, front)), yaw)
			a._put(keys["glass"], a._box(Vector3(0.66, 0.9, 0.15)), a._at(at, hf, hs, Vector3(0, y0 + 1.15, front + 0.01)), yaw)
		else:
			a._put(keys["door"], a._slab(round_arch(1.3, 1.9), 0.16), a._at(at, hf, hs, Vector3(0, 0.0, front)), yaw)
	# The steep roof, and the timbered gable under it.
	var top := 3.0 * storey
	var gable_jut := 0.6
	a._put(keys["roof"], a._slab(PackedVector2Array([Vector2(-w * 0.5 - 0.45, 0.0), Vector2(w * 0.5 + 0.45, 0.0), Vector2(0.0, 3.7)]), d + 0.9), a._at(at, hf, hs, Vector3(0, top, gable_jut)), yaw)
	var face := (d + 0.9) * 0.5 + gable_jut + 0.02
	a._put(plaster, a._slab(PackedVector2Array([Vector2(-w * 0.5 + 0.15, 0.0), Vector2(w * 0.5 - 0.15, 0.0), Vector2(0.0, 3.25)]), 0.1), a._at(at, hf, hs, Vector3(0, top, face)), yaw)
	a._put(keys["timber"], a._box(Vector3(0.2, 3.0, 0.12)), a._at(at, hf, hs, Vector3(0, top + 1.5, face + 0.06)), yaw)
	a._put(keys["timber"], a._box(Vector3(w * 0.62, 0.2, 0.12)), a._at(at, hf, hs, Vector3(0, top + 1.2, face + 0.06)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["timber"], a._box(Vector3(0.18, 1.5, 0.12)), a._at(at, hf, hs, Vector3(side * w * 0.2, top + 0.6, face + 0.06)), yaw, Vector3.ONE, Vector3(0, 0, -side * 0.6))
	a._put(keys["glass"], a._box(Vector3(0.6, 0.5, 0.14)), a._at(at, hf, hs, Vector3(0, top + 2.1, face + 0.05)), yaw)


## A little dark fir: a short trunk and three stacked tiers.
static func fir(a: Arena3D, at: Vector3, h: float, greens: Array, trunk: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(trunk, a._cyl(0.12 * h * 0.12, 0.18 * h * 0.12, h * 0.2, 5), base + Vector3(0, h * 0.1, 0))
	for k in 3:
		var r := h * (0.3 - k * 0.07)
		a._put(greens[k % greens.size()], a._cyl(0.0, r, h * 0.42, 7), base + Vector3(0, h * (0.32 + k * 0.22), 0), a._rng.randf() * TAU)


# --- Timber Square (Germany) ----------------------------------------------------------------------

static func _timber_square(a: Arena3D) -> void:
	# A cobbled market square of half-timbered houses with steep red roofs, geranium boxes and painted
	# shutters, an old town gate in a stone wall, a market fountain and flower and bread stalls; past
	# the gate and over the roofs, the dark firs of the forest on rolling hills.
	var keys := {"stone": a._toon("ts_stone", Color("c8bca8"), 0.06), "timber": a._toon("ts_timber", Color("4a2a18"), 0.03),
		"glass": a._toon("ts_glass", Color("3a4050"), 0.0), "white": a._toon("ts_white", Color("fbf6ea"), 0.03),
		"box": a._toon("ts_box", Color("6a4028"), 0.03), "geranium": a._toon("ts_geranium", Color("e02a30"), 0.03),
		"door": a._toon("ts_door", Color("5a3020"), 0.0), "roof": a._toon("ts_roof", Color("b84a32"), 0.07)}
	var plasters := [a._toon("ts_plaster", Color("f6f0e2"), 0.06), a._toon("ts_cream", Color("f2e2c0"), 0.06), a._toon("ts_peach", Color("f0d4b8"), 0.06),
		a._toon("ts_sage", Color("dce6cc"), 0.06)]
	var shutters := [a._toon("ts_shutter_green", Color("2f6a3a"), 0.03), a._toon("ts_shutter_red", Color("a8302a"), 0.03), a._toon("ts_shutter_blue", Color("3a5a8a"), 0.03)]
	var n := 0
	for at in a._ring(11, 23.0, 26.0):
		if a._in_front(at) or at.z < -17.0:
			continue
		timber_house(a, at, atan2(at.x, at.z), a._rng.randf_range(6.2, 7.6), keys, plasters[n % plasters.size()], shutters[n % shutters.size()])
		n += 1
	# The town wall and its gate tower behind the table.
	var wall := a._toon("ts_wall", Color("b8ac98"), 0.06)
	for side: float in [-1.0, 1.0]:
		a._put(wall, a._box(Vector3(26.0, 3.2, 1.6)), Vector3(side * 16.4, GROUND_Y + 1.6, -26.0))
		a._put(keys["stone"], a._box(Vector3(26.4, 0.4, 2.0)), Vector3(side * 16.4, GROUND_Y + 3.4, -26.0))
	var gate := Vector3(0, GROUND_Y, -26.0)
	a._put(wall, a._box(Vector3(6.8, 5.2, 4.6)), gate + Vector3(0, 2.6, 0))
	a._put(a._toon("ts_shade", Color("3a3438"), 0.0), a._slab(round_arch(3.0, 3.8), 0.2), gate + Vector3(0, 0, 2.32))
	a._put(keys["stone"], a._slab(round_arch(3.6, 4.2), 0.16), gate + Vector3(0, 0, 2.3))
	a._put(plasters[0], a._box(Vector3(7.2, 2.2, 5.0)), gate + Vector3(0, 6.3, 0))
	for x: float in [-3.45, -1.15, 1.15, 3.45]:
		a._put(keys["timber"], a._box(Vector3(0.22, 2.2, 0.12)), gate + Vector3(x, 6.3, 2.52))
	a._put(keys["timber"], a._box(Vector3(7.3, 0.24, 0.16)), gate + Vector3(0, 5.3, 2.54))
	for x: float in [-2.3, 0.0, 2.3]:
		a._put(keys["glass"], a._box(Vector3(0.7, 0.8, 0.14)), gate + Vector3(x, 6.4, 2.53))
	a._put(keys["roof"], a._cyl(0.0, 5.4, 3.4, 4), gate + Vector3(0, 9.1, 0), PI / 4.0)
	a._put(a._toon("ts_gold", Color("e8b43a"), 0.03), a._sphere(0.3), gate + Vector3(0, 11.0, 0))
	# The market fountain, and stalls of flowers and bread.
	var fountain := Vector3(0, GROUND_Y, -14.0)
	a._put(keys["stone"], a._cyl(2.5, 2.6, 0.8, 8), fountain + Vector3(0, 0.4, 0), PI / 8.0)
	a._put(a._toon("ts_water", Color("6aa8c0"), 0.0), a._cyl(2.25, 2.25, 0.7, 8), fountain + Vector3(0, 0.42, 0), PI / 8.0)
	a._put(keys["stone"], a._cyl(0.35, 0.45, 3.4, 8), fountain + Vector3(0, 2.0, 0))
	a._put(keys["stone"], a._cyl(0.7, 0.45, 0.4, 8), fountain + Vector3(0, 3.9, 0))
	a._put(a._toon("ts_gold", Color("e8b43a"), 0.03), a._sphere(0.45), fountain + Vector3(0, 4.5, 0))
	for k in 4:
		var ang := TAU * k / 4.0 + PI / 4.0
		a._put(a._toon("ts_bronze", Color("6a8a6a"), 0.03), a._cyl(0.06, 0.1, 0.6, 5), fountain + Vector3(cos(ang) * 0.5, 2.6, sin(ang) * 0.5), 0.0, Vector3.ONE, Vector3(sin(ang) * 1.2, 0, -cos(ang) * 1.2))
	var stall_wood := a._toon("ts_stall", Color("8a5a34"), 0.04)
	var awnings := [a._toon("ts_awning_red", Color("c8302a"), 0.04), a._toon("ts_awning_white", Color("fbf6ea"), 0.04)]
	var wares := [[a._toon("ts_flower_a", Color("ff6aa0"), 0.02), a._toon("ts_flower_b", Color("ffd23f"), 0.02), a._toon("ts_flower_c", Color("a06ae8"), 0.02)],
		[a._toon("ts_bread_a", Color("c8843a"), 0.02), a._toon("ts_bread_b", Color("e0a860"), 0.02), a._toon("ts_bread_c", Color("8a5228"), 0.02)]]
	for k in 2:
		var at := Vector3(-16.5 if k == 0 else 16.5, 0, -7.0)
		var yaw := atan2(at.x, at.z)
		a._put(stall_wood, a._box(Vector3(3.6, 1.0, 1.6)), at + Vector3(0, GROUND_Y + 0.5, 0), yaw)
		for x: float in [-1.7, 1.7]:
			a._put(stall_wood, a._cyl(0.08, 0.08, 2.8, 5), at + Basis(Vector3.UP, yaw) * Vector3(x, 0, 0) + Vector3(0, GROUND_Y + 1.4, 0))
		for s in 6:
			a._put(awnings[s % 2], a._box(Vector3(0.62, 0.08, 2.0)), at + Basis(Vector3.UP, yaw) * Vector3(-1.55 + s * 0.62, 0, 0.2) + Vector3(0, GROUND_Y + 2.8, 0), yaw, Vector3.ONE, Vector3(-0.3, 0, 0))
		for s in 9:
			a._put(wares[k][s % 3], a._bead(0.26), at + Basis(Vector3.UP, yaw) * Vector3(-1.4 + (s % 5) * 0.7, 0, -0.3 + (s / 5) * 0.55) + Vector3(0, GROUND_Y + 1.2, 0))
	# Firs round the town and on the hills beyond the wall.
	var firs := [a._toon("ts_fir_a", Color("1f4a32"), 0.05), a._toon("ts_fir_b", Color("2a5a3a"), 0.05), a._toon("ts_fir_c", Color("356a44"), 0.05)]
	var trunk := a._toon("ts_trunk", Color("5a3a24"), 0.03)
	for at in a._ring(18, 30.0, 40.0):
		if not a._in_front(at) and at.z > -24.0:
			fir(a, at, a._rng.randf_range(7.0, 10.0), firs, trunk)
	for k in 46:
		var at := Vector3(a._rng.randf_range(-60.0, 60.0), 0, a._rng.randf_range(-32.0, -70.0))
		if absf(at.x) < 4.0 and at.z > -36.0:
			continue
		fir(a, at, a._rng.randf_range(6.0, 10.0), firs, trunk)
	var meadow := a._toon("ts_meadow", Color("7aa850"), 0.0)
	a._put(meadow, a._box(Vector3(200.0, 0.05, 80.0)), Vector3(0, GROUND_Y + 0.02, -68.0))
	far_hills(a, [a._toon("ts_hill_a", Color("2a5a3a"), 0.0), a._toon("ts_hill_b", Color("3a6a48"), 0.0)], 12, 80.0, 100.0, 9.0, 15.0)


## The outline of a Dutch gable `w` wide: "step", "bell" or "neck", from the eaves (y 0) to the top.
static func dutch_gable(w: float, kind: String) -> PackedVector2Array:
	var h := w * 0.5
	var out := PackedVector2Array()
	match kind:
		"step":
			var steps := 3
			var right: Array = []
			for k in steps:
				var x := h - k * h / (steps + 0.6)
				var y := k * 0.9
				right.append(Vector2(x, y))
				right.append(Vector2(x, y + 0.9))
			right.append(Vector2(h * 0.18, steps * 0.9))
			right.append(Vector2(h * 0.18, steps * 0.9 + 0.7))
			for p: Vector2 in right:
				out.append(p)
			for k in range(right.size() - 1, -1, -1):
				out.append(Vector2(-(right[k] as Vector2).x, (right[k] as Vector2).y))
		"bell":
			var right := [Vector2(h, 0.0), Vector2(h, 0.4), Vector2(h * 0.75, 0.8), Vector2(h * 0.55, 1.5), Vector2(h * 0.5, 2.2), Vector2(h * 0.38, 2.75), Vector2(h * 0.2, 3.05), Vector2(0.0, 3.15)]
			for p: Vector2 in right:
				out.append(p)
			for k in range(right.size() - 2, -1, -1):
				out.append(Vector2(-(right[k] as Vector2).x, (right[k] as Vector2).y))
		_:
			var right := [Vector2(h, 0.0), Vector2(h, 0.3), Vector2(h * 0.75, 0.55), Vector2(h * 0.5, 0.75), Vector2(h * 0.42, 1.0), Vector2(h * 0.42, 2.6), Vector2(h * 0.3, 2.95), Vector2(0.0, 3.05)]
			for p: Vector2 in right:
				out.append(p)
			for k in range(right.size() - 2, -1, -1):
				out.append(Vector2(-(right[k] as Vector2).x, (right[k] as Vector2).y))
	return out


## A tall narrow canal house facing along `yaw`: brick with white window frames over three storeys,
## a stepped, bell or neck gable trimmed in white, a hoisting beam at the top and steps to the door.
static func canal_house(a: Arena3D, at: Vector3, yaw: float, w: float, h: float, brick: String, kind: String, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 7.0
	var front := d * 0.5
	a._put(brick, a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["roof"], a._slab(PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(0.0, 2.6)]), d - 0.4), at + Vector3(0, GROUND_Y + h, 0), yaw)
	var gable := dutch_gable(w, kind)
	a._put(keys["white"], a._slab(gable, 0.3), a._at(at, hf, hs, Vector3(0, h - 0.05, front - 0.05)), yaw, Vector3(1.04, 1.03, 1.0))
	a._put(brick, a._slab(gable, 0.34), a._at(at, hf, hs, Vector3(0, h, front - 0.02)), yaw)
	a._put(keys["white"], a._box(Vector3(w + 0.16, 0.22, 0.36)), a._at(at, hf, hs, Vector3(0, h, front)), yaw)
	var cols := 2 if w < 4.4 else 3
	for row in 3:
		var y := 1.0 + row * 2.2
		for k in cols:
			var x := -w * 0.5 + (k + 0.5) * w / cols
			if row == 0 and k == 0:
				a._put(keys["door"], a._box(Vector3(1.0, 2.0, 0.14)), a._at(at, hf, hs, Vector3(x, 1.4, front + 0.02)), yaw)
				for step in 2:
					a._put(keys["stone"], a._box(Vector3(1.4, 0.2, 0.5 - step * 0.2)), a._at(at, hf, hs, Vector3(x, 0.1 + step * 0.2, front + 0.25 - step * 0.1)), yaw)
				continue
			a._put(keys["white"], a._box(Vector3(1.0, 1.55, 0.12)), a._at(at, hf, hs, Vector3(x, y + 0.75, front + 0.02)), yaw)
			a._put(keys["glass"], a._box(Vector3(0.74, 1.3, 0.14)), a._at(at, hf, hs, Vector3(x, y + 0.75, front + 0.03)), yaw)
			a._put(keys["white"], a._box(Vector3(0.74, 0.08, 0.16)), a._at(at, hf, hs, Vector3(x, y + 0.85, front + 0.04)), yaw)
	a._put(keys["white"], a._box(Vector3(0.9, 1.0, 0.12)), a._at(at, hf, hs, Vector3(0, h + 1.15, front + 0.18)), yaw)
	a._put(keys["glass"], a._box(Vector3(0.62, 0.78, 0.14)), a._at(at, hf, hs, Vector3(0, h + 1.15, front + 0.2)), yaw)
	a._put(keys["dark"], a._box(Vector3(0.2, 0.2, 1.2)), a._at(at, hf, hs, Vector3(0, h + 2.1, front + 0.6)), yaw)
	a._put(keys["dark"], a._cyl(0.03, 0.03, 0.5, 4), a._at(at, hf, hs, Vector3(0, h + 1.75, front + 1.1)))


## A Dutch windmill: a tapering eight-sided tower of grey thatch on a brick base, a gallery, a round
## cap and four lattice sails, set at `yaw` and `s` scale (1 is about 13 tall to the sail tips).
static func dutch_windmill(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var turn := Basis(Vector3.UP, yaw)
	a._put(keys["brick"], a._cyl(2.7 * s, 2.8 * s, 1.6 * s, 8), base + Vector3(0, 0.8 * s, 0), yaw + PI / 8.0)
	a._put(keys["thatch"], a._cyl(1.6 * s, 2.5 * s, 5.4 * s, 8), base + Vector3(0, 4.3 * s, 0), yaw + PI / 8.0)
	a._put(keys["wood"], a._cyl(3.3 * s, 3.3 * s, 0.22 * s, 12), base + Vector3(0, 2.5 * s, 0))
	a._put(keys["white"], a._box(Vector3(0.7, 1.0, 0.2) * s), base + turn * Vector3(0, 4.6 * s, 2.06 * s), yaw)
	a._put(keys["door"], a._box(Vector3(1.0, 1.5, 0.2) * s), base + turn * Vector3(0, 0.75 * s, 2.66 * s), yaw)
	a._put(keys["cap"], a._lathe(PackedVector2Array([Vector2(1.9, 0.0), Vector2(1.8, 0.5), Vector2(1.3, 1.1), Vector2(0.6, 1.45), Vector2(0.0, 1.5)]), 10), base + Vector3(0, 7.0 * s, 0), 0.0, Vector3.ONE * s)
	var hub := base + Vector3(0, 7.7 * s, 0) + turn * Vector3(0, 0, 2.1 * s)
	a._put(keys["wood"], a._cyl(0.35 * s, 0.35 * s, 1.0 * s, 8), base + Vector3(0, 7.7 * s, 0) + turn * Vector3(0, 0, 1.6 * s), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for k in 4:
		var ang := PI / 4.0 + k * PI / 2.0 + 0.2
		var arm := turn * Vector3(cos(ang), sin(ang), 0.0)
		var side := turn * Vector3(-sin(ang), cos(ang), 0.0)
		var spin := Basis(turn * Vector3.BACK, ang - PI / 2.0) * turn
		a._append(keys["wood"], a._box(Vector3(0.3 * s, 5.6 * s, 0.25 * s)), Transform3D(spin, hub + arm * 2.8 * s))
		a._append(keys["sail"], a._box(Vector3(1.5 * s, 4.0 * s, 0.1 * s)), Transform3D(spin, hub + arm * 3.5 * s + side * 0.85 * s - turn * Vector3(0, 0, 0.1 * s)))
		for n in 5:
			a._append(keys["wood"], a._box(Vector3(1.6 * s, 0.12 * s, 0.14 * s)), Transform3D(spin, hub + arm * (1.7 + n * 0.95) * s + side * 0.85 * s - turn * Vector3(0, 0, 0.16 * s)))


## A bicycle standing on its stand, facing along `yaw`.
static func bicycle(a: Arena3D, at: Vector3, yaw: float, frame: String, tyre: String) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for z: float in [-0.55, 0.55]:
		a._put(tyre, a._torus(0.36, 0.42, 14), base + turn * Vector3(0, 0.42, z), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	var p := func(v: Vector3) -> Vector3: return base + turn * v
	a._put(frame, a._tube([p.call(Vector3(0, 0.42, -0.55)), p.call(Vector3(0, 0.95, -0.15)), p.call(Vector3(0, 0.95, 0.4)), p.call(Vector3(0, 0.42, 0.55))], 0.04, 4), Vector3.ZERO)
	a._put(frame, a._tube([p.call(Vector3(0, 0.95, -0.15)), p.call(Vector3(0, 0.42, 0.0)), p.call(Vector3(0, 0.42, -0.55))], 0.04, 4), Vector3.ZERO)
	a._put(frame, a._tube([p.call(Vector3(0, 0.42, 0.55)), p.call(Vector3(0, 1.15, 0.45))], 0.035, 4), Vector3.ZERO)
	a._put(tyre, a._box(Vector3(0.6, 0.05, 0.05)), p.call(Vector3(0, 1.17, 0.45)), yaw)
	a._put(tyre, a._box(Vector3(0.12, 0.06, 0.28)), p.call(Vector3(0, 1.0, -0.2)), yaw)


# --- Windmill Canal (Netherlands) -----------------------------------------------------------------

static func _windmill_canal(a: Arena3D) -> void:
	# A brick square by a canal: tall narrow canal houses with stepped, bell and neck gables, white
	# windows and hoisting beams line both sides, bicycles stand along the quay, houseboats lie on the
	# canal under a white drawbridge; beyond it the flat polder stretches away in stripes of tulips,
	# with windmills turning their sails against a big sky.
	var keys := {"white": a._toon("wc_white", Color("fbfaf6"), 0.04), "glass": a._toon("wc_glass", Color("2a3444"), 0.0),
		"door": a._toon("wc_door", Color("1f4a3a"), 0.03), "stone": a._toon("wc_stone", Color("b8b4a8"), 0.04),
		"dark": a._toon("wc_dark", Color("2a2630"), 0.03), "roof": a._toon("wc_roof", Color("4a4a52"), 0.06)}
	var bricks := [a._toon("wc_brick_red", Color("a84a32"), 0.06), a._toon("wc_brick_brown", Color("7a4a32"), 0.06), a._toon("wc_brick_dark", Color("5a3a30"), 0.06),
		a._toon("wc_brick_orange", Color("c8683a"), 0.06), a._toon("wc_cream", Color("e8dcc4"), 0.06)]
	var gables := ["step", "bell", "neck"]
	var n := 0
	for side: float in [-1.0, 1.0]:
		var z := -15.0
		while z < 6.5:
			var w := a._rng.randf_range(3.8, 4.8)
			canal_house(a, Vector3(side * 21.5, 0, z + w * 0.5), PI / 2.0 * side, w, a._rng.randf_range(6.4, 7.4), bricks[n % bricks.size()], gables[n % gables.size()], keys)
			z += w + 0.04
			n += 1
		var z2 := -34.0
		while z2 < -25.5:
			var w := a._rng.randf_range(3.8, 4.6)
			canal_house(a, Vector3(side * 21.5, 0, z2 + w * 0.5), PI / 2.0 * side, w, a._rng.randf_range(6.4, 7.4), bricks[n % bricks.size()], gables[n % gables.size()], keys)
			z2 += w + 0.04
			n += 1
	# The canal behind the table, its quays, bicycles, houseboats and a white drawbridge.
	var water := a._toon("wc_water", Color("4a8aa0"), 0.0)
	a._put(water, a._box(Vector3(220.0, 0.1, 6.0)), Vector3(0, GROUND_Y + 0.03, -20.5))
	for z: float in [-17.4, -23.6]:
		a._put(keys["stone"], a._box(Vector3(220.0, 0.4, 0.6)), Vector3(0, GROUND_Y + 0.2, z))
	var frames := [a._toon("wc_bike_black", Color("1d1a22"), 0.02), a._toon("wc_bike_red", Color("c8303a"), 0.02), a._toon("wc_bike_blue", Color("2a5ab0"), 0.02),
		a._toon("wc_bike_green", Color("2a8a5a"), 0.02)]
	var tyre := a._toon("wc_tyre", Color("2a2630"), 0.02)
	for k in 7:
		var x := -16.0 + k * 1.3 + (0.0 if k < 4 else 20.0)
		bicycle(a, Vector3(x, 0, -16.2), PI / 2.0 + a._rng.randf_range(-0.15, 0.15), frames[k % frames.size()], tyre)
	var hull := [a._toon("wc_hull_green", Color("2a5a3a"), 0.05), a._toon("wc_hull_blue", Color("2a4a7a"), 0.05)]
	for k in 2:
		var at := Vector3(-12.0 if k == 0 else 13.0, 0, -21.6)
		a._put(hull[k], a._box(Vector3(9.0, 1.0, 3.0)), at + Vector3(0, GROUND_Y + 0.4, 0))
		a._put(keys["white"], a._box(Vector3(5.6, 1.4, 2.4)), at + Vector3(-0.6, GROUND_Y + 1.6, 0))
		a._put(hull[k], a._box(Vector3(5.9, 0.2, 2.7)), at + Vector3(-0.6, GROUND_Y + 2.4, 0))
		for w in 3:
			a._put(keys["glass"], a._box(Vector3(0.9, 0.6, 2.42)), at + Vector3(-2.4 + w * 1.8, GROUND_Y + 1.7, 0))
		for f in 4:
			a._put(a._toon("wc_pot", Color("c8704a"), 0.03), a._cyl(0.18, 0.14, 0.3, 6), at + Vector3(3.0 + (f % 2) * 0.6, GROUND_Y + 1.05, -0.8 + (f / 2) * 1.6))
	var bridge := Vector3(0, GROUND_Y, -20.5)
	a._put(keys["white"], a._box(Vector3(4.0, 0.35, 8.0)), bridge + Vector3(0, 0.9, 0))
	for x: float in [-1.9, 1.9]:
		a._put(keys["white"], a._box(Vector3(0.12, 0.7, 8.0)), bridge + Vector3(x, 1.4, 0))
		a._put(keys["white"], a._box(Vector3(0.35, 5.0, 0.35)), bridge + Vector3(x, 2.5, -4.6))
		a._put(keys["white"], a._box(Vector3(0.3, 0.3, 7.0)), bridge + Vector3(x, 5.0, -3.8), 0.0, Vector3.ONE, Vector3(-0.35, 0, 0))
		a._put(keys["dark"], a._tube([bridge + Vector3(x, 6.1, -0.7), bridge + Vector3(x, 1.1, 2.5)], 0.04, 3), Vector3.ZERO)
	a._put(keys["white"], a._box(Vector3(4.2, 0.35, 0.35)), bridge + Vector3(0, 5.0, -4.6))
	a._put(keys["white"], a._box(Vector3(4.2, 0.3, 0.3)), bridge + Vector3(0, 6.2, -0.7))
	# The polder: green fields in tulip stripes, ditches, poplars and windmills.
	a._put(a._toon("wc_polder", Color("7ab84a"), 0.0), a._box(Vector3(240.0, 0.05, 90.0)), Vector3(0, GROUND_Y + 0.02, -70.0))
	var tulips := [a._toon("wc_tulip_red", Color("e8243a"), 0.0), a._toon("wc_tulip_yellow", Color("ffd23f"), 0.0), a._toon("wc_tulip_pink", Color("ff7ab0"), 0.0),
		a._toon("wc_tulip_white", Color("fbfaf6"), 0.0), a._toon("wc_tulip_purple", Color("8a4ad6"), 0.0), a._toon("wc_tulip_orange", Color("ff8a1f"), 0.0)]
	var leaf := a._toon("wc_tulip_leaf", Color("4a9a3a"), 0.0)
	for k in 30:
		var x := -44.0 + k * 3.0
		a._put(leaf, a._box(Vector3(2.4, 0.3, 48.0)), Vector3(x, GROUND_Y + 0.15, -62.0))
		a._put(tulips[(k / 3) % tulips.size()], a._box(Vector3(2.0, 0.5, 47.0)), Vector3(x, GROUND_Y + 0.45, -62.0))
	var ditch := a._toon("wc_ditch", Color("5a9ab0"), 0.0)
	for x: float in [-47.0, 47.5]:
		a._put(ditch, a._box(Vector3(1.4, 0.07, 60.0)), Vector3(x, GROUND_Y + 0.05, -56.0))
	var mill := {"brick": a._toon("wc_mill_brick", Color("8a4a32"), 0.06), "thatch": a._toon("wc_mill_thatch", Color("6a6a62"), 0.06),
		"wood": a._toon("wc_mill_wood", Color("4a3a30"), 0.04), "white": keys["white"], "door": a._toon("wc_mill_door", Color("2a6a4a"), 0.03),
		"cap": a._toon("wc_mill_cap", Color("3a3a40"), 0.06), "sail": a._toon("wc_sail", Color("e8e2d4"), 0.03)}
	for spot: Array in [[Vector3(-12.0, 0, -42.0), 0.75], [Vector3(11.0, 0, -50.0), 0.7], [Vector3(-30.0, 0, -58.0), 0.62], [Vector3(30.0, 0, -66.0), 0.6], [Vector3(2.0, 0, -86.0), 0.55]]:
		var at: Vector3 = spot[0]
		dutch_windmill(a, at, atan2(-at.x, 30.0 - at.z) * 0.6, spot[1], mill)
	var poplar := a._toon("wc_poplar", Color("3a7a3a"), 0.04)
	var trunk := a._toon("wc_trunk", Color("6a5040"), 0.03)
	for k in 16:
		var x := -70.0 + k * 9.0 + a._rng.randf_range(-2.0, 2.0)
		if absf(x) < 50.0:
			continue
		cypress(a, Vector3(x, 0, -40.0 - a._rng.randf_range(0.0, 30.0)), a._rng.randf_range(8.0, 11.0), poplar, trunk)
	for k in 10:
		cypress(a, Vector3(-60.0 + k * 13.0, 0, -100.0), a._rng.randf_range(7.0, 9.0), poplar, trunk)
	far_hills(a, [a._toon("wc_far_a", Color("8ab868"), 0.0), a._toon("wc_far_b", Color("9ac078"), 0.0)], 12, 110.0, 125.0, 3.0, 5.0)


## A dry-stone wall from `p0` to `p1` (ground points): two courses of grey stones and a capping row,
## about a metre high.
static func stone_wall(a: Arena3D, p0: Vector3, p1: Vector3, stones: Array) -> void:
	var length := p0.distance_to(p1)
	var dir := (p1 - p0).normalized()
	var yaw := atan2(dir.x, dir.z)
	var count := maxi(2, int(length / 0.85))
	for k in count:
		var at := p0.lerp(p1, (k + 0.5) / count)
		for row in 3:
			var size := Vector3(0.5, 0.32, 0.62) * a._rng.randf_range(0.85, 1.15) if row < 2 else Vector3(0.45, 0.22, 0.4)
			var off := dir * (0.42 if row == 1 else 0.0) + Vector3(0, GROUND_Y + 0.25 + row * 0.36, 0)
			a._put(stones[(k + row) % stones.size()], ball(), at + off, yaw + a._rng.randf_range(-0.3, 0.3), size)


## A whitewashed Irish cottage facing along `yaw`: long and low under a deep thatch, a red half-door,
## small deep-set windows with red frames, a chimney at each gable and a stack of turf beside it.
static func irish_cottage(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 9.0
	var d := 4.4
	var front := d * 0.5
	a._put(keys["white"], a._box(Vector3(w, 2.8, d)), at + Vector3(0, GROUND_Y + 1.4, 0), yaw)
	a._put(keys["thatch"], roof(w * 0.5 + 0.45, front + 0.6, [[0.3, 0.7], [0.8, 1.6], [front + 0.6, 2.5]]), at + Vector3(0, GROUND_Y + 2.6, 0), yaw)
	a._put(keys["thatch_dark"], a._box(Vector3(w - d + 0.4, 0.3, 0.5)), at + Vector3(0, GROUND_Y + 5.1, 0), yaw)
	for k in 6:
		a._put(keys["rope"], a._box(Vector3(w + 0.6, 0.05, 0.05)), a._at(at, hf, hs, Vector3(0, 2.75 + k * 0.38, front + 0.3 - k * 0.42)), yaw, Vector3.ONE, Vector3(-0.85, 0, 0))
	for side: float in [-1.0, 1.0]:
		a._put(keys["white"], a._box(Vector3(0.9, 1.6, 0.9)), at + hs * side * (w * 0.5 - 0.45) + Vector3(0, GROUND_Y + 4.7, 0), yaw)
		a._put(keys["dark"], a._box(Vector3(0.95, 0.2, 0.95)), at + hs * side * (w * 0.5 - 0.45) + Vector3(0, GROUND_Y + 5.55, 0), yaw)
		var wx := side * w * 0.27
		a._put(keys["red"], a._box(Vector3(1.0, 1.0, 0.12)), a._at(at, hf, hs, Vector3(wx, 1.5, front + 0.02)), yaw)
		a._put(keys["glass"], a._box(Vector3(0.75, 0.75, 0.14)), a._at(at, hf, hs, Vector3(wx, 1.5, front + 0.03)), yaw)
		a._put(keys["white"], a._box(Vector3(0.07, 0.75, 0.16)), a._at(at, hf, hs, Vector3(wx, 1.5, front + 0.04)), yaw)
	a._put(keys["red"], a._box(Vector3(1.0, 1.0, 0.14)), a._at(at, hf, hs, Vector3(-0.6, 0.5, front + 0.03)), yaw)
	a._put(keys["glass"], a._box(Vector3(1.0, 1.0, 0.12)), a._at(at, hf, hs, Vector3(-0.6, 1.5, front + 0.01)), yaw)
	a._put(keys["turf"], a._box(Vector3(1.6, 1.1, 1.2)), a._at(at, hf, hs, Vector3(w * 0.5 + 1.3, 0.55, 0.8)), yaw + 0.2)
	a._put(keys["turf"], a._cyl(0.0, 1.0, 0.7, 6), a._at(at, hf, hs, Vector3(w * 0.5 + 1.3, 1.45, 0.8)), yaw + 0.2)


## A woolly sheep facing `yaw`: a fleece of white puffs, a black face and legs, a blue mark.
static func field_sheep(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 4:
		a._put(keys["face"], a._cyl(0.06 * s, 0.06 * s, 0.5 * s, 4), base + turn * Vector3((k % 2 - 0.5) * 0.4, 0.25, (k / 2 - 0.5) * 0.7) * s)
	a._put(keys["wool"], a._bead(0.55 * s), base + turn * Vector3(0, 0.75, 0) * s, yaw, Vector3(0.95, 0.8, 1.3))
	a._put(keys["wool"], a._bead(0.3 * s), base + turn * Vector3(0.18, 1.0, -0.2) * s)
	a._put(keys["wool"], a._bead(0.3 * s), base + turn * Vector3(-0.18, 1.0, 0.15) * s)
	a._put(keys["face"], a._bead(0.22 * s), base + turn * Vector3(0, 0.9, 0.72) * s, yaw, Vector3(0.85, 1.0, 1.25))
	if a._rng.randf() < 0.6:
		a._put(keys["mark"], a._bead(0.16 * s), base + turn * Vector3(0, 1.17, -0.25) * s, 0.0, Vector3(1.4, 0.35, 1.0))


# --- Emerald Hills (Ireland) ----------------------------------------------------------------------

static func _emerald_hills(a: Arena3D) -> void:
	# Green fields crossed by grey dry-stone walls round a little stone yard: whitewashed cottages
	# under deep thatch with red half-doors and turf stacks, sheep with paint marks grazing, wind-bent
	# hawthorns, a stream under a stone bridge, and beyond, green hills, sea cliffs and a lighthouse on
	# a headland above the blue Atlantic.
	var keys := {"white": a._toon("eh_white", Color("f8f6ee"), 0.06), "thatch": a._toon("eh_thatch", Color("c8a060"), 0.06),
		"thatch_dark": a._toon("eh_thatch_dark", Color("a8844a"), 0.05), "rope": a._toon("eh_rope", Color("8a6a3a"), 0.0),
		"dark": a._toon("eh_dark", Color("3a3438"), 0.03), "red": a._toon("eh_red", Color("c8302a"), 0.03),
		"glass": a._toon("eh_glass", Color("2a2a34"), 0.0), "turf": a._toon("eh_turf", Color("4a3424"), 0.04)}
	var stones := [a._toon("eh_stone_a", Color("9a9a92"), 0.05), a._toon("eh_stone_b", Color("b0aea4"), 0.05), a._toon("eh_stone_c", Color("848480"), 0.05)]
	# A stone wall round the yard behind the table, open toward you.
	var flag := a._toon("eh_flags", Color("a8a89c"), 0.0)
	for k in 26:
		var ang := TAU * k / 26.0 + 0.1
		a._put(flag, a._cyl(0.75, 0.8, 0.03, 7), Vector3(cos(ang) * 10.3, GROUND_Y + 0.016, sin(ang) * 10.3), a._rng.randf() * TAU, Vector3(1.0, 1.0, 0.75))
	for k in 16:
		var a0 := PI * 0.95 + k * PI * 1.1 / 16.0
		var a1 := PI * 0.95 + (k + 1) * PI * 1.1 / 16.0
		stone_wall(a, Vector3(cos(a0), 0, sin(a0)) * 15.5, Vector3(cos(a1), 0, sin(a1)) * 15.5, stones)
	# Field walls running away across the land.
	for wall: Array in [[Vector3(-16.0, 0, -6.0), Vector3(-34.0, 0, -2.0)], [Vector3(16.0, 0, -6.0), Vector3(36.0, 0, -12.0)], [Vector3(-8.0, 0, -15.0), Vector3(-14.0, 0, -44.0)],
			[Vector3(8.0, 0, -15.0), Vector3(18.0, 0, -42.0)], [Vector3(-14.0, 0, -30.0), Vector3(-40.0, 0, -34.0)], [Vector3(14.0, 0, -28.0), Vector3(40.0, 0, -30.0)],
			[Vector3(-30.0, 0, 4.0), Vector3(-40.0, 0, -20.0)], [Vector3(30.0, 0, 4.0), Vector3(42.0, 0, -14.0)]]:
		stone_wall(a, wall[0], wall[1], stones)
	# Cottages, turf and sheep.
	for at: Vector3 in [Vector3(-12.0, 0, -24.0), Vector3(22.0, 0, -18.0), Vector3(-25.0, 0, -6.0)]:
		irish_cottage(a, at, atan2(at.x, at.z), keys)
	var sheep := {"wool": a._toon("eh_wool", Color("f6f2e6"), 0.04), "face": a._toon("eh_face", Color("2a2428"), 0.03), "mark": a._toon("eh_mark", Color("3a6ad8"), 0.0)}
	for k in 18:
		var at := Vector3(a._rng.randf_range(-40.0, 40.0), 0, a._rng.randf_range(-50.0, -14.0))
		if absf(at.x) < 6.0 and at.z > -20.0:
			continue
		field_sheep(a, at, a._rng.randf() * TAU, a._rng.randf_range(1.0, 1.25), sheep)
	for at: Vector3 in [Vector3(-18.0, 0, 3.0), Vector3(19.0, 0, 2.0), Vector3(-15.5, 0, 6.5)]:
		field_sheep(a, at, a._rng.randf() * TAU, 1.2, sheep)
	# Wind-bent hawthorns.
	var bark := a._toon("eh_bark", Color("5a4430"), 0.04)
	var haw := [a._toon("eh_haw_a", Color("4a8a3a"), 0.05), a._toon("eh_haw_b", Color("5f9a44"), 0.05)]
	for at: Vector3 in [Vector3(-20.0, 0, -14.0), Vector3(25.0, 0, -6.0), Vector3(4.0, 0, -36.0), Vector3(-34.0, 0, -26.0), Vector3(34.0, 0, -36.0)]:
		var base := at + Vector3(0, GROUND_Y, 0)
		a._put(bark, a._tube([base, base + Vector3(0.6, 1.4, 0.1), base + Vector3(1.6, 2.4, 0.2)], 0.3, 5, 0.6), Vector3.ZERO)
		a._put(haw[0], ball(), base + Vector3(1.9, 2.8, 0.2), 0.0, Vector3(2.4, 1.0, 1.6))
		a._put(haw[1], ball(), base + Vector3(0.9, 2.6, 0.0), 0.0, Vector3(1.4, 0.8, 1.2))
	# A stream winding in from the hills under a little stone bridge.
	var water := a._toon("eh_water", Color("5aa0c0"), 0.0)
	var stream: Array = []
	for i in 12:
		var z := lerpf(-70.0, 8.0, i / 11.0)
		stream.append(Vector3(-36.0 + 6.0 * sin(z * 0.08) + (z + 70.0) * 0.08, 0.0, z))
	a._put(water, a._tube(stream, 1.6, 6), Vector3(0, GROUND_Y + 0.03, 0), 0.0, Vector3(1.0, 0.03, 1.0))
	var bridge_z := -16.0
	hump_bridge(a, Vector3(-36.0 + 6.0 * sin(bridge_z * 0.08) + (bridge_z + 70.0) * 0.08, 0, bridge_z), 0.0, 6.0, 2.6, stones[1], stones[0])
	# Green hills, sea cliffs, the sea and a lighthouse on the headland.
	var hills := [a._toon("eh_hill_a", Color("4a9a44"), 0.0), a._toon("eh_hill_b", Color("5aaa4c"), 0.0), a._toon("eh_hill_c", Color("6ab858"), 0.0)]
	for k in 7:
		var x := -70.0 + k * 18.0 + a._rng.randf_range(-4.0, 4.0)
		if x > 22.0:
			continue
		a._put(hills[k % hills.size()], ball(), Vector3(x, GROUND_Y - 4.0, -64.0 - a._rng.randf_range(0.0, 10.0)), 0.0, Vector3(16.0, 10.0, 12.0))
	a._put(a._toon("eh_sea", Color("3a7ab8"), 0.0), a._box(Vector3(170.0, 0.1, 150.0)), Vector3(95.0, GROUND_Y + 0.04, -125.0))
	var cliff := a._toon("eh_cliff", Color("8a8278"), 0.05)
	var turf_top := a._toon("eh_cliff_top", Color("5aa84a"), 0.04)
	for k in 6:
		var at := Vector3(26.0 + k * 9.0, 0, -52.0 + k * 3.0 - (k % 2) * 4.0)
		a._put(cliff, a._box(Vector3(9.6, 5.0, 8.0)), at + Vector3(0, GROUND_Y + 1.2, 0), 0.3 + k * 0.1)
		a._put(turf_top, a._box(Vector3(9.8, 0.6, 8.2)), at + Vector3(0, GROUND_Y + 3.9, 0), 0.3 + k * 0.1)
	for at: Vector3 in [Vector3(58.0, 0, -74.0), Vector3(70.0, 0, -66.0)]:
		a._put(cliff, a._cyl(1.6, 3.0, 9.0, 6), at + Vector3(0, GROUND_Y + 2.5, 0))
		a._put(turf_top, a._cyl(1.7, 1.7, 0.4, 6), at + Vector3(0, GROUND_Y + 7.1, 0))
	var head := Vector3(30.0, 0, -50.0)
	a._put(keys["white"], a._cyl(0.9, 1.3, 6.0, 10), head + Vector3(0, GROUND_Y + 7.0, 0))
	a._put(keys["red"], a._cyl(1.05, 1.15, 1.2, 10), head + Vector3(0, GROUND_Y + 7.2, 0))
	a._put(keys["dark"], a._cyl(1.3, 1.3, 0.2, 10), head + Vector3(0, GROUND_Y + 10.1, 0))
	a._put(a._glow("eh_lamp", Color("fff2b0"), 1.6), a._cyl(0.7, 0.7, 1.0, 8), head + Vector3(0, GROUND_Y + 10.7, 0))
	a._put(keys["dark"], a._cyl(0.0, 0.9, 0.8, 8), head + Vector3(0, GROUND_Y + 11.6, 0))
	far_hills(a, [hills[0], hills[1]], 8, 90.0, 105.0, 8.0, 12.0, true)


## A bazaar stall facing along `yaw`: a stone front with red bands and an arched niche full of
## wares (spice cones, copper pots), hanging glass lamps, rugs on the piers, a striped awning.
static func bazaar_stall(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary, wares: Array, lamps: Array, rugs: Array) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 6.4
	var h := 5.0
	var d := 4.0
	var front := d * 0.5
	a._put(keys["stone"], a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	for y: float in [3.9, 4.55]:
		a._put(keys["red_stone"], a._box(Vector3(w + 0.06, 0.32, d + 0.06)), at + Vector3(0, GROUND_Y + y, 0), yaw)
	a._put(keys["stone"], a._box(Vector3(w + 0.4, 0.3, d + 0.4)), at + Vector3(0, GROUND_Y + h + 0.15, 0), yaw)
	a._put(keys["ochre"], a._slab(round_arch(4.6, 3.9, 10), 0.12), a._at(at, hf, hs, Vector3(0, 0.0, front + 0.02)), yaw)
	a._put(keys["shade"], a._slab(round_arch(4.0, 3.6, 10), 0.16), a._at(at, hf, hs, Vector3(0, 0.0, front + 0.03)), yaw)
	a._put(keys["wood"], a._box(Vector3(3.8, 1.0, 1.0)), a._at(at, hf, hs, Vector3(0, 0.5, front + 0.6)), yaw)
	for k in 5:
		var x := -1.5 + k * 0.75
		a._put(keys["brass"], a._cyl(0.34, 0.26, 0.16, 8), a._at(at, hf, hs, Vector3(x, 1.08, front + 0.6)))
		a._put(wares[k % wares.size()], a._cyl(0.0, 0.3, 0.6, 8), a._at(at, hf, hs, Vector3(x, 1.46, front + 0.6)))
	for k in 3:
		a._put(keys["copper"], a._sphere(0.3), a._at(at, hf, hs, Vector3(-1.2 + k * 1.2, 2.3, front + 0.25)), 0.0, Vector3(1.0, 0.8, 1.0))
	for k in 3:
		var lamp_at := a._at(at, hf, hs, Vector3(-1.0 + k * 1.0, 3.0 - (k % 2) * 0.3, front + 0.35))
		a._put(keys["cord"], a._cyl(0.02, 0.02, 0.6, 3), lamp_at + Vector3(0, 0.55, 0))
		a._put(lamps[(k + int(at.x)) % lamps.size()], a._sphere(0.26), lamp_at)
		a._put(keys["brass"], a._cyl(0.1, 0.16, 0.12, 6), lamp_at + Vector3(0, 0.24, 0))
	for side: float in [-1.0, 1.0]:
		var rug: String = rugs[(int(side + 1.0) + int(absf(at.z))) % rugs.size()]
		a._put(rug, a._box(Vector3(0.9, 2.6, 0.08)), a._at(at, hf, hs, Vector3(side * 2.75, 2.1, front + 0.06)), yaw)
		for k in 3:
			a._put(keys["rug_mark"], a._box(Vector3(0.36, 0.36, 0.1)), a._at(at, hf, hs, Vector3(side * 2.75, 1.3 + k * 0.8, front + 0.07)), yaw, Vector3.ONE, Vector3(0, 0, PI / 4.0))
	var stripes := 10
	for k in stripes:
		var x := -w * 0.5 + (k + 0.5) * w / stripes
		a._put(keys["awning_a"] if k % 2 == 0 else keys["awning_b"], a._box(Vector3(w / stripes, 0.08, 1.5)), a._at(at, hf, hs, Vector3(x, 4.1, front + 0.7)), yaw, Vector3.ONE, Vector3(-0.38, 0, 0))


## A fairy chimney: a tall cone of soft rock under a darker cap stone, with little cave windows and a
## door cut into the side that faces the table.
static func fairy_chimney(a: Arena3D, at: Vector3, h: float, r: float, rock: String, cap: String, dark: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(rock, a._lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.86, h * 0.3), Vector2(r * 0.56, h * 0.68), Vector2(r * 0.36, h * 0.9), Vector2(0.0, h)]), 10), base, a._rng.randf() * TAU)
	a._put(cap, ball(), base + Vector3(0, h * 0.96, 0), a._rng.randf() * TAU, Vector3(r * 0.72, h * 0.11, r * 0.7))
	var dir := Vector3(-at.x, 0, -at.z).normalized()
	var yaw := atan2(dir.x, dir.z)
	for k in 3:
		var t := 0.12 + k * 0.22
		var rad := lerpf(r, r * 0.56, (t - 0.0) / 0.68) * 0.98
		var side := Vector3(dir.z, 0, -dir.x) * (0.0 if k == 0 else (0.5 if k == 1 else -0.4)) * rad
		a._put(dark, a._slab(round_arch(0.7 if k > 0 else 0.9, 1.0 if k > 0 else 1.5, 6), 0.4), base + dir * rad + side + Vector3(0, h * t, 0), yaw)


## A hot-air balloon at `at` (the basket's height included): a striped envelope in bands of
## colour, ropes and a wicker basket. At `s` 1 it is about 7 tall.
static func hot_air_balloon(a: Arena3D, at: Vector3, s: float, colors: Array, basket: String, rope: String) -> void:
	var prof := [Vector2(0.55, 0.0), Vector2(1.3, 0.6), Vector2(2.2, 1.7), Vector2(2.5, 2.9), Vector2(2.3, 3.9), Vector2(1.5, 4.7), Vector2(0.0, 5.0)]
	var mouth := at + Vector3(0, 1.6 * s, 0)
	for k in prof.size() - 1:
		a._put(colors[k % colors.size()], a._lathe(PackedVector2Array([prof[k], prof[k + 1]]), 12), mouth, 0.0, Vector3.ONE * s)
	a._put(basket, a._box(Vector3(0.8, 0.7, 0.8) * s), at + Vector3(0, 0.35 * s, 0))
	for k in 4:
		var ang := PI / 4.0 + k * PI / 2.0
		a._put(rope, a._tube([at + Vector3(cos(ang) * 0.38, 0.7, sin(ang) * 0.38) * s, mouth + Vector3(cos(ang) * 0.5, 0.0, sin(ang) * 0.5) * s], 0.03 * s, 3), Vector3.ZERO)


# --- Balloon Valley (Türkiye) ---------------------------------------------------------------------

static func _balloon_valley(a: Arena3D) -> void:
	# A bazaar square at the edge of a valley of fairy chimneys: stone stalls with red bands and arched
	# niches full of spice cones, copper and glass lamps, rugs and striped awnings, a tiled fountain,
	# and past the stalls the soft rock cones of the valley, cave windows and all, with hot-air
	# balloons rising over them in the morning light.
	var keys := {"stone": a._toon("bv_stone", Color("ead8b8"), 0.06), "red_stone": a._toon("bv_red_stone", Color("b8503a"), 0.04),
		"ochre": a._toon("bv_ochre", Color("e0a860"), 0.04), "shade": a._toon("bv_shade", Color("4a3430"), 0.0),
		"wood": a._toon("bv_wood", Color("7a4a2a"), 0.04), "brass": a._toon("bv_brass", Color("e0b040"), 0.03),
		"copper": a._toon("bv_copper", Color("c8643a"), 0.04), "cord": a._toon("bv_cord", Color("3a2a22"), 0.0),
		"rug_mark": a._toon("bv_rug_mark", Color("f2e6c8"), 0.0), "awning_a": a._toon("bv_awning_red", Color("c8302a"), 0.03),
		"awning_b": a._toon("bv_awning_white", Color("fbf6ea"), 0.03)}
	var wares := [a._toon("bv_paprika", Color("d8341e"), 0.03), a._toon("bv_turmeric", Color("f0c020"), 0.03), a._toon("bv_saffron", Color("f08a1a"), 0.03),
		a._toon("bv_mint", Color("5aa040"), 0.03), a._toon("bv_sumac", Color("8a2a3a"), 0.03)]
	var lamps := [a._glow("bv_lamp_red", Color("ff5a4a"), 1.6), a._glow("bv_lamp_blue", Color("4a8aff"), 1.6), a._glow("bv_lamp_green", Color("4ad87a"), 1.5),
		a._glow("bv_lamp_amber", Color("ffb83a"), 1.6), a._glow("bv_lamp_violet", Color("b85aff"), 1.5)]
	var rugs := [a._toon("bv_rug_red", Color("a8282a"), 0.03), a._toon("bv_rug_blue", Color("2a3a7a"), 0.03), a._toon("bv_rug_ochre", Color("c88a2a"), 0.03)]
	# The stalls stand in a horseshoe round the square, open toward the valley behind the fountain.
	for at: Vector3 in [Vector3(-14.0, 0, -16.0), Vector3(-20.0, 0, -10.0), Vector3(-23.0, 0, -2.0), Vector3(-24.0, 0, 6.0), Vector3(-22.0, 0, 14.0)]:
		for side: float in [-1.0, 1.0]:
			var spot := Vector3(at.x * side, 0, at.z)
			bazaar_stall(a, spot, atan2(spot.x, spot.z), keys, wares, lamps, rugs)
	# A tiled fountain on the square.
	var tile := a._toon("bv_tile", Color("1a8a90"), 0.05)
	var cobalt := a._toon("bv_cobalt", Color("1f3a8a"), 0.04)
	var fountain := Vector3(0, GROUND_Y, -13.0)
	a._put(tile, a._cyl(2.4, 2.5, 0.9, 8), fountain + Vector3(0, 0.45, 0), PI / 8.0)
	a._put(keys["stone"], a._cyl(2.55, 2.55, 0.18, 8), fountain + Vector3(0, 0.95, 0), PI / 8.0)
	a._put(a._toon("bv_water", Color("6ac0d0"), 0.0), a._cyl(2.15, 2.15, 0.12, 8), fountain + Vector3(0, 0.98, 0), PI / 8.0)
	a._put(cobalt, a._cyl(0.35, 0.5, 1.8, 8), fountain + Vector3(0, 1.8, 0))
	a._put(tile, a._lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(1.0, 0.3), Vector2(1.05, 0.42), Vector2(0.0, 0.4)]), 12), fountain + Vector3(0, 2.7, 0))
	a._put(keys["brass"], a._sphere(0.25), fountain + Vector3(0, 3.35, 0))
	# The valley: fairy chimneys of soft rock with their caps, and ridges beyond.
	var rocks := [a._toon("bv_rock_a", Color("e6caa4"), 0.06), a._toon("bv_rock_b", Color("ecc2a8"), 0.06), a._toon("bv_rock_c", Color("dcc09a"), 0.06)]
	var cap := a._toon("bv_cap", Color("8a6a5a"), 0.05)
	var cave := a._toon("bv_cave", Color("4a3430"), 0.0)
	a._put(a._toon("bv_valley", Color("d8c09a"), 0.0), a._box(Vector3(200.0, 0.06, 80.0)), Vector3(0, GROUND_Y + 0.02, -66.0))
	for k in 16:
		var at := Vector3(a._rng.randf_range(-46.0, 46.0), 0, a._rng.randf_range(-30.0, -70.0))
		if absf(at.x) < 7.0 and at.z > -40.0:
			continue
		var h := a._rng.randf_range(6.0, 11.0) * (0.7 if at.z > -40.0 else 1.0)
		fairy_chimney(a, at, h, h * a._rng.randf_range(0.28, 0.36), rocks[k % rocks.size()], cap, cave)
	for at: Vector3 in [Vector3(-24.0, 0, -26.0), Vector3(25.0, 0, -28.0), Vector3(-34.0, 0, -14.0), Vector3(34.0, 0, -16.0)]:
		fairy_chimney(a, at, a._rng.randf_range(5.0, 7.0), 2.2, rocks[0], cap, cave)
	var poplar := a._toon("bv_poplar", Color("6a9a4a"), 0.04)
	var trunk := a._toon("bv_trunk", Color("6a5040"), 0.03)
	for k in 8:
		cypress(a, Vector3(-30.0 + k * 8.5 + a._rng.randf_range(-1.0, 1.0), 0, -34.0 - (k % 3) * 2.0), a._rng.randf_range(6.0, 8.0), poplar, trunk)
	far_hills(a, [a._toon("bv_ridge_a", Color("d8b494"), 0.0), a._toon("bv_ridge_b", Color("c8a08a"), 0.0), a._toon("bv_ridge_c", Color("e0c0a8"), 0.0)], 12, 85.0, 105.0, 8.0, 14.0, true)
	# Hot-air balloons rising over the valley.
	var envelope := [[a._toon("bv_balloon_red", Color("e8342c"), 0.05), a._toon("bv_balloon_yellow", Color("ffd23f"), 0.05)],
		[a._toon("bv_balloon_blue", Color("2a6ad8"), 0.05), a._toon("bv_balloon_white", Color("fbf6ea"), 0.05)],
		[a._toon("bv_balloon_teal", Color("1a9aa0"), 0.05), a._toon("bv_balloon_orange", Color("ff8a2a"), 0.05)],
		[a._toon("bv_balloon_violet", Color("8a4ad6"), 0.05), a._toon("bv_balloon_pink", Color("ff7ab0"), 0.05)]]
	var basket := a._toon("bv_basket", Color("8a5a30"), 0.04)
	for k in 10:
		var at := Vector3(lerpf(-40.0, 40.0, k / 9.0) + a._rng.randf_range(-3.0, 3.0), a._rng.randf_range(3.0, 9.0), -36.0 - a._rng.randf_range(0.0, 28.0))
		hot_air_balloon(a, at + Vector3(0, GROUND_Y, 0), a._rng.randf_range(0.9, 1.3), envelope[k % envelope.size()], basket, keys["cord"])


## A terraced hillside: green fields held up by grey stone walls, climbing toward the back, each step
## a little narrower; `steps` terraces of `rise` from a base radius `r`, squashed front to back.
static func terraces(a: Arena3D, at: Vector3, r: float, steps: int, rise: float, wall: String, fields: Array, squash := 0.8) -> void:
	for k in steps:
		var rr := r * (1.0 - float(k) / (steps + 1.5))
		var c := at + Vector3(0, GROUND_Y + k * rise, -k * r * 0.05)
		a._put(wall, a._cyl(rr, rr * 1.03, rise, 20), c + Vector3(0, rise * 0.5, 0), 0.0, Vector3(1.0, 1.0, squash))
		a._put(fields[k % fields.size()], a._cyl(rr - 0.4, rr - 0.4, 0.14, 20), c + Vector3(0, rise + 0.07, 0), 0.0, Vector3(1.0, 1.0, squash))


## A snowy peak: a cone of rock with a wider cone of snow over its top.
static func snowy_peak(a: Arena3D, at: Vector3, h: float, r: float, rock: String, snow: String) -> void:
	var yaw := a._rng.randf() * TAU
	a._put(rock, a._cyl(0.0, r, h, 9), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(snow, a._cyl(0.0, r * 0.46, h * 0.4, 9), at + Vector3(0, GROUND_Y + h * 0.8 + 0.1, 0), yaw)


## An Andean adobe house facing along `yaw`: earth walls on a stone footing under a red clay-tile
## roof, a painted door and shuttered windows; a two-storey one has a wooden balcony hung with
## striped woven blankets.
static func adobe_house(a: Arena3D, at: Vector3, yaw: float, w: float, keys: Dictionary, wall: String, door: String, blankets: Array, tall: bool) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 4.4
	var front := d * 0.5
	var h := 5.4 if tall else 3.4
	a._put(keys["stone"], a._box(Vector3(w + 0.16, 0.8, d + 0.16)), at + Vector3(0, GROUND_Y + 0.4, 0), yaw)
	a._put(wall, a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["tile"], roof(w * 0.5 + 0.55, front + 0.6, [[0.3, 0.45], [front + 0.6, 1.5]]), at + Vector3(0, GROUND_Y + h, 0), yaw)
	a._put(keys["tile_dark"], a._box(Vector3(w - d + 0.6, 0.2, 0.3)), at + Vector3(0, GROUND_Y + h + 1.55, 0), yaw)
	a._put(door, a._box(Vector3(1.1, 2.1, 0.14)), a._at(at, hf, hs, Vector3(-w * 0.18, 1.05, front + 0.02)), yaw)
	a._put(keys["frame"], a._box(Vector3(1.3, 0.18, 0.18)), a._at(at, hf, hs, Vector3(-w * 0.18, 2.15, front + 0.04)), yaw)
	var wx := w * 0.22
	a._put(keys["glass"], a._box(Vector3(0.8, 0.9, 0.12)), a._at(at, hf, hs, Vector3(wx, 1.7, front + 0.02)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(door, a._box(Vector3(0.42, 0.95, 0.12)), a._at(at, hf, hs, Vector3(wx + side * 0.63, 1.7, front + 0.05)), yaw)
	a._put(keys["frame"], a._box(Vector3(1.0, 0.14, 0.24)), a._at(at, hf, hs, Vector3(wx, 1.18, front + 0.08)), yaw)
	if not tall:
		# A blanket airing over a cord along the front.
		a._put(blankets[0][0], a._box(Vector3(1.3, 1.0, 0.06)), a._at(at, hf, hs, Vector3(w * 0.42, 2.2, front + 0.25)), yaw)
		for k in 3:
			a._put(blankets[0][1 + k % 2], a._box(Vector3(1.32, 0.12, 0.08)), a._at(at, hf, hs, Vector3(w * 0.42, 1.9 + k * 0.28, front + 0.25)), yaw)
		return
	# The balcony upstairs, its rail hung with woven blankets.
	var bw := w * 0.7
	a._put(keys["wood"], a._box(Vector3(bw, 0.18, 1.0)), a._at(at, hf, hs, Vector3(0, 3.2, front + 0.5)), yaw)
	a._put(keys["wood"], a._box(Vector3(bw, 0.14, 0.14)), a._at(at, hf, hs, Vector3(0, 4.2, front + 0.95)), yaw)
	for k in 7:
		a._put(keys["wood"], a._box(Vector3(0.1, 0.9, 0.1)), a._at(at, hf, hs, Vector3(-bw * 0.5 + 0.1 + k * (bw - 0.2) / 6.0, 3.75, front + 0.95)), yaw)
	for k in 3:
		var bx := (k - 1) * bw * 0.32
		var look: Array = blankets[k % blankets.size()]
		a._put(look[0], a._box(Vector3(bw * 0.28, 1.6, 0.06)), a._at(at, hf, hs, Vector3(bx, 3.45, front + 1.04)), yaw)
		for n in 4:
			a._put(look[1 + n % 2], a._box(Vector3(bw * 0.28 + 0.02, 0.12, 0.08)), a._at(at, hf, hs, Vector3(bx, 2.85 + n * 0.36, front + 1.04)), yaw)
	a._put(keys["glass"], a._box(Vector3(0.8, 1.2, 0.12)), a._at(at, hf, hs, Vector3(0, 4.3, front + 0.02)), yaw)


## A llama standing at `at` facing `yaw`: long legs, a woolly body, a tall neck and banana ears with
## coloured tassels, and a striped blanket on its back.
static func field_llama(a: Arena3D, at: Vector3, yaw: float, s: float, wool: String, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 4:
		a._put(wool, a._cyl(0.07 * s, 0.06 * s, 0.9 * s, 5), base + turn * Vector3((k % 2 - 0.5) * 0.36, 0.45, (k / 2 - 0.5) * 0.72) * s)
	a._put(wool, a._bead(0.45 * s), base + turn * Vector3(0, 1.05, 0) * s, yaw, Vector3(0.85, 0.72, 1.3))
	a._put(wool, a._cyl(0.13 * s, 0.17 * s, 1.0 * s, 6), base + turn * Vector3(0, 1.6, 0.42) * s, yaw, Vector3.ONE, Vector3(0.18, 0, 0))
	a._put(wool, a._bead(0.19 * s), base + turn * Vector3(0, 2.12, 0.58) * s, yaw, Vector3(0.85, 0.85, 1.45))
	a._put(wool, a._bead(0.22 * s), base + turn * Vector3(0, 1.15, -0.55) * s, yaw, Vector3(0.7, 0.8, 0.7))
	for side: float in [-1.0, 1.0]:
		a._put(wool, a._cyl(0.0, 0.06 * s, 0.26 * s, 4), base + turn * Vector3(side * 0.09, 2.36, 0.5) * s)
		a._put(keys["tassel_a"] if side < 0.0 else keys["tassel_b"], a._bead(0.08 * s), base + turn * Vector3(side * 0.1, 2.5, 0.5) * s)
	a._put(keys["blanket"], a._box(Vector3(0.82, 0.08, 0.6) * s), base + turn * Vector3(0, 1.36, -0.05) * s, yaw)
	a._put(keys["tassel_b"], a._box(Vector3(0.84, 0.09, 0.12) * s), base + turn * Vector3(0, 1.37, -0.05) * s, yaw)


## A reed boat: two fat bundles of reeds whose ends curl up high, bound with cord.
static func reed_boat(a: Arena3D, at: Vector3, yaw: float, s: float, reed: String, cord: String) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for side: float in [-1.0, 1.0]:
		var pts: Array = []
		for i in 9:
			var t := (i / 8.0) * 2.0 - 1.0
			pts.append(at + turn * Vector3(side * 0.42, 0.25 + 1.6 * pow(absf(t), 3.0), t * 3.0) * s)
		a._put(reed, a._tube(pts, 0.42 * s, 7, 1.0), Vector3(0, GROUND_Y, 0))
	for k in 5:
		var z := (k - 2) * 1.1
		a._put(cord, a._box(Vector3(1.75, 0.16, 0.12) * s), at + turn * Vector3(0, 0.55, z) * s + Vector3(0, GROUND_Y, 0), yaw)


## A market stall of woven cloth facing along `yaw`: four poles under a striped awning, blankets
## hanging along the back rail and a counter piled with folded cloths in every colour.
static func textile_stall(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary, blankets: Array) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 5.2
	var d := 2.4
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			a._put(keys["wood"], a._cyl(0.09, 0.11, 3.2 - (0.3 if sz > 0.0 else 0.0), 6), a._at(at, hf, hs, Vector3(sx * w * 0.5, 1.6 - (0.15 if sz > 0.0 else 0.0), sz * d * 0.5)))
	var stripes := 10
	for k in stripes:
		var x := -w * 0.5 + (k + 0.5) * w / stripes
		var look: Array = blankets[(k / 2) % blankets.size()]
		a._put(look[0] if k % 2 == 0 else keys["cream"], a._box(Vector3(w / stripes, 0.08, d + 0.7)), a._at(at, hf, hs, Vector3(x, 3.1, 0.0)), yaw, Vector3.ONE, Vector3(-0.14, 0, 0))
	a._put(keys["wood"], a._box(Vector3(w, 0.12, 0.12)), a._at(at, hf, hs, Vector3(0, 2.6, -d * 0.5)), yaw)
	for k in 4:
		var look: Array = blankets[k % blankets.size()]
		var bx := -w * 0.5 + 0.7 + k * (w - 1.4) / 3.0
		a._put(look[0], a._box(Vector3(1.05, 1.8, 0.06)), a._at(at, hf, hs, Vector3(bx, 1.65, -d * 0.5 + 0.05)), yaw)
		for n in 4:
			a._put(look[1 + n % 2], a._box(Vector3(1.07, 0.12, 0.08)), a._at(at, hf, hs, Vector3(bx, 1.0 + n * 0.4, -d * 0.5 + 0.05)), yaw)
	a._put(keys["wood"], a._box(Vector3(w * 0.9, 0.9, 0.8)), a._at(at, hf, hs, Vector3(0, 0.45, d * 0.5 - 0.4)), yaw)
	for k in 5:
		for j in 3:
			var look: Array = blankets[(k + j) % blankets.size()]
			a._put(look[j % 3], a._box(Vector3(0.72, 0.13, 0.55)), a._at(at, hf, hs, Vector3(-w * 0.36 + k * w * 0.18, 0.97 + j * 0.14, d * 0.5 - 0.4)), yaw + (j - 1) * 0.08)


# --- Andean Terraces (Peru) -----------------------------------------------------------------------

static func _andean_terraces(a: Arena3D) -> void:
	# An adobe village plaza high in the mountains: earth houses under red clay tiles with painted
	# doors and shutters, balconies hung with striped woven blankets and a market laid out on cloths,
	# llamas in ear tassels, and beyond the village green terraces stepping up the slopes, a lake with
	# reed boats and snowy peaks against a deep blue sky.
	var keys := {"stone": a._toon("at_stone", Color("8a8478"), 0.05), "tile": a._toon("at_tile", Color("c0583a"), 0.06),
		"tile_dark": a._toon("at_tile_dark", Color("9a4030"), 0.04), "frame": a._toon("at_frame", Color("6a4a30"), 0.03),
		"wood": a._toon("at_wood", Color("7a5034"), 0.03), "glass": a._toon("at_glass", Color("2a2630"), 0.0)}
	var walls := [a._toon("at_adobe", Color("d8a878"), 0.06), a._toon("at_plaster", Color("f2ead8"), 0.06), a._toon("at_ochre", Color("e8b860"), 0.06)]
	var doors := [a._toon("at_door_blue", Color("2a6ab8"), 0.03), a._toon("at_door_green", Color("2a8a6a"), 0.03), a._toon("at_door_teal", Color("1a8a9a"), 0.03)]
	var magenta := a._toon("at_magenta", Color("c8306a"), 0.0)
	var red := a._toon("at_red", Color("d8302a"), 0.0)
	var gold := a._toon("at_gold", Color("f2b42a"), 0.0)
	var teal := a._toon("at_teal", Color("1a8a8a"), 0.0)
	var orange := a._toon("at_orange", Color("f07a2a"), 0.0)
	var blankets := [[red, gold, teal], [magenta, orange, gold], [teal, magenta, gold], [orange, red, teal]]
	var n := 0
	for at in a._ring(10, 22.0, 25.0):
		if a._in_front(at) or at.z < -16.0:
			continue
		adobe_house(a, at, atan2(at.x, at.z), a._rng.randf_range(6.0, 7.4), keys, walls[n % walls.size()], doors[n % doors.size()], blankets.slice(n % 2, n % 2 + 3), n % 2 == 0)
		n += 1
	# The market: woven cloths laid out with heaps of potatoes, corn and fruit.
	var heaps := [a._toon("at_potato_purple", Color("6a3a6a"), 0.03), a._toon("at_potato_gold", Color("e8c060"), 0.03), a._toon("at_corn", Color("f0d040"), 0.03),
		a._toon("at_potato_red", Color("b8483a"), 0.03), a._toon("at_lime", Color("8ac040"), 0.03)]
	for k in 6:
		var ang := PI * 1.15 + k * PI * 0.7 / 5.0
		var at := Vector3(cos(ang), 0, sin(ang)) * 16.0
		var look: Array = blankets[k % blankets.size()]
		a._put(look[0], a._box(Vector3(2.6, 0.04, 1.8)), at + Vector3(0, GROUND_Y + 0.02, 0), -ang)
		a._put(look[1], a._box(Vector3(2.62, 0.045, 0.2)), at + Vector3(0, GROUND_Y + 0.022, 0), -ang)
		for j in 3:
			var off := Vector3(cos(-ang), 0, -sin(-ang)) * (j - 1) * 0.8
			a._put(heaps[(k + j) % heaps.size()], a._cyl(0.1, 0.45, 0.45, 8), at + off + Vector3(0, GROUND_Y + 0.26, 0))
			a._put(heaps[(k + j) % heaps.size()], ball(), at + off + Vector3(0, GROUND_Y + 0.5, 0), 0.0, Vector3(0.3, 0.2, 0.3))
	# Stalls of woven cloth behind the market.
	keys["cream"] = a._toon("at_cream", Color("fbf4e4"), 0.0)
	for at: Vector3 in [Vector3(-6.5, 0, -20.0), Vector3(6.5, 0, -20.0)]:
		textile_stall(a, at, atan2(at.x, at.z), keys, blankets)
	# Llamas about the plaza, and a few up on the terraces.
	var wools := [a._toon("at_wool_cream", Color("f4ecdc"), 0.04), a._toon("at_wool_brown", Color("8a5a3a"), 0.04), a._toon("at_wool_white", Color("fbfaf6"), 0.04),
		a._toon("at_wool_dark", Color("4a3428"), 0.04)]
	var trim := [{"tassel_a": magenta, "tassel_b": gold, "blanket": teal}, {"tassel_a": red, "tassel_b": teal, "blanket": magenta},
		{"tassel_a": orange, "tassel_b": magenta, "blanket": red}]
	var spots := [Vector3(-17.5, 0, 3.0), Vector3(18.0, 0, 5.0), Vector3(-15.0, 0, -12.0), Vector3(14.5, 0, -13.5), Vector3(-26.0, 0, -9.0), Vector3(27.0, 0, -6.0),
		Vector3(0.5, 0, -16.5), Vector3(-11.5, 0, -16.0), Vector3(12.0, 0, -17.0)]
	for k in spots.size():
		field_llama(a, spots[k], a._rng.randf() * TAU, a._rng.randf_range(1.1, 1.3), wools[k % wools.size()], trim[k % trim.size()])
	# Molle trees with feathery crowns round the plaza.
	var bark := a._toon("at_bark", Color("6a5040"), 0.04)
	var crowns := [a._toon("at_leaf_a", Color("5a9a48"), 0.05), a._toon("at_leaf_b", Color("6aa852"), 0.05)]
	for at: Vector3 in [Vector3(-21.0, 0, -6.0), Vector3(21.0, 0, -9.0), Vector3(-15.0, 0, -21.0), Vector3(15.5, 0, -22.0)]:
		a._round_tree(at, 1.6, bark, crowns)
	# Green terraces climbing the slopes behind the village, and up the sides.
	var wall := a._toon("at_terrace_wall", Color("9a9284"), 0.05)
	var fields := [a._toon("at_field_a", Color("6aaa48"), 0.0), a._toon("at_field_b", Color("7ab852"), 0.0), a._toon("at_field_c", Color("5a9a40"), 0.0),
		a._toon("at_field_d", Color("a8b85a"), 0.0)]
	terraces(a, Vector3(-16.0, 0, -44.0), 20.0, 8, 1.15, wall, fields, 0.7)
	terraces(a, Vector3(18.0, 0, -48.0), 22.0, 8, 1.15, wall, fields, 0.7)
	terraces(a, Vector3(-46.0, 0, -18.0), 16.0, 6, 1.15, wall, fields, 0.9)
	terraces(a, Vector3(48.0, 0, -22.0), 17.0, 6, 1.15, wall, fields, 0.9)
	# A lake off to the side with reed boats drawn up by the shore.
	var water := a._toon("at_lake", Color("3a8ac8"), 0.0)
	a._put(water, a._cyl(14.0, 14.0, 0.06, 28), Vector3(-44.0, GROUND_Y + 0.03, 10.0), 0.0, Vector3(1.0, 1.0, 0.7))
	var reed := a._toon("at_reed", Color("d8b860"), 0.05)
	var cord := a._toon("at_cord", Color("8a6a3a"), 0.0)
	reed_boat(a, Vector3(-36.0, 0.0, 6.0), 0.4, 1.3, reed, cord)
	reed_boat(a, Vector3(-40.0, 0.0, 14.0), 1.2, 1.2, reed, cord)
	for k in 9:
		var at := Vector3(-33.0 - a._rng.randf_range(0.0, 3.0), 0, 0.0 + k * 2.2)
		a._put(reed, a._cyl(0.08, 0.12, 2.2, 4), at + Vector3(0, GROUND_Y + 1.1, 0), 0.0, Vector3.ONE, Vector3(a._rng.randf_range(-0.2, 0.2), 0, a._rng.randf_range(-0.2, 0.2)))
	# Snowy peaks against the sky.
	var rock := [a._toon("at_rock_a", Color("8a7a70"), 0.0), a._toon("at_rock_b", Color("9a8a7e"), 0.0)]
	var snow := a._toon("at_snow", Color("fbfcff"), 0.0)
	for k in 7:
		var at := Vector3(-70.0 + k * 23.0 + a._rng.randf_range(-5.0, 5.0), 0, -96.0 - a._rng.randf_range(0.0, 14.0))
		snowy_peak(a, at, a._rng.randf_range(20.0, 28.0), a._rng.randf_range(14.0, 18.0), rock[k % 2], snow)
	far_hills(a, [a._toon("at_hill_a", Color("8aa860"), 0.0), a._toon("at_hill_b", Color("a8a070"), 0.0)], 9, 70.0, 82.0, 6.0, 10.0, true)


## A port house of corrugated tin facing along `yaw`: two storeys sheeted in patches of colour, a
## tin roof, a balcony with an iron rail upstairs, shutters, a painted sign over the door, and on
## some an outside stair up to the balcony.
static func tin_house(a: Arena3D, at: Vector3, yaw: float, w: float, keys: Dictionary, sheets: Array, base: String, stair: bool) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 4.6
	var front := d * 0.5
	var h := 6.2
	a._put(base, a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	var cols := maxi(3, int(w / 1.7))
	var pw := w / cols
	for row in 2:
		for k in cols:
			var x := -w * 0.5 + (k + 0.5) * pw
			var y := h * 0.25 + row * h * 0.5
			a._put(sheets[(k * 2 + row * 3 + int(absf(at.x))) % sheets.size()], a._box(Vector3(pw - 0.04, h * 0.5 - 0.06, 0.06)), a._at(at, hf, hs, Vector3(x, y, front + 0.03)), yaw)
			for r in 3:
				a._put(keys["seam"], a._box(Vector3(0.04, h * 0.5 - 0.2, 0.04)), a._at(at, hf, hs, Vector3(x - pw * 0.5 + (r + 0.75) * pw / 3.5, y, front + 0.07)), yaw)
	a._put(keys["roof"], roof(w * 0.5 + 0.4, front + 0.5, [[front + 0.5, 1.1]]), at + Vector3(0, GROUND_Y + h, 0), yaw)
	# Downstairs: a door, a window with shutters and a painted sign over the door.
	a._put(keys["door"], a._box(Vector3(1.1, 2.2, 0.14)), a._at(at, hf, hs, Vector3(-w * 0.22, 1.1, front + 0.08)), yaw)
	a._put(keys["sign"], a._box(Vector3(1.8, 0.6, 0.1)), a._at(at, hf, hs, Vector3(-w * 0.22, 2.65, front + 0.1)), yaw)
	a._put(keys["gold"], a._box(Vector3(1.86, 0.08, 0.12)), a._at(at, hf, hs, Vector3(-w * 0.22, 2.95, front + 0.1)), yaw)
	a._put(keys["gold"], a._box(Vector3(1.86, 0.08, 0.12)), a._at(at, hf, hs, Vector3(-w * 0.22, 2.35, front + 0.1)), yaw)
	for k in 3:
		a._put(sheets[(k * 2 + 1) % sheets.size()], a._bead(0.16), a._at(at, hf, hs, Vector3(-w * 0.22 - 0.5 + k * 0.5, 2.65, front + 0.16)))
	a._put(keys["glass"], a._box(Vector3(1.0, 1.1, 0.12)), a._at(at, hf, hs, Vector3(w * 0.2, 1.6, front + 0.08)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["shutter"], a._box(Vector3(0.5, 1.15, 0.1)), a._at(at, hf, hs, Vector3(w * 0.2 + side * 0.78, 1.6, front + 0.1)), yaw)
	# Upstairs: a balcony with an iron rail, and French windows behind it.
	var bw := w * 0.78
	a._put(keys["wood"], a._box(Vector3(bw, 0.16, 1.1)), a._at(at, hf, hs, Vector3(0, 3.25, front + 0.55)), yaw)
	a._put(keys["iron"], a._box(Vector3(bw, 0.08, 0.08)), a._at(at, hf, hs, Vector3(0, 4.25, front + 1.06)), yaw)
	for k in 9:
		a._put(keys["iron"], a._box(Vector3(0.05, 0.92, 0.05)), a._at(at, hf, hs, Vector3(-bw * 0.5 + 0.06 + k * (bw - 0.12) / 8.0, 3.8, front + 1.06)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["glass"], a._box(Vector3(0.8, 1.7, 0.12)), a._at(at, hf, hs, Vector3(side * w * 0.22, 4.3, front + 0.08)), yaw)
		a._put(keys["shutter"], a._box(Vector3(0.4, 1.75, 0.1)), a._at(at, hf, hs, Vector3(side * w * 0.22 + side * 0.62, 4.3, front + 0.1)), yaw)
	if stair:
		# An outside stair climbing the side wall to the balcony.
		var sx := w * 0.5 + 0.55
		for k in 8:
			a._put(keys["wood"], a._box(Vector3(1.0, 0.16, 0.5)), a._at(at, hf, hs, Vector3(sx, 0.4 + k * 0.4, front - 0.3 - k * 0.42)), yaw)
		a._put(keys["iron"], a._tube([a._at(at, hf, hs, Vector3(sx + 0.48, 1.3, front - 0.2)), a._at(at, hf, hs, Vector3(sx + 0.48, 4.1, front - 3.4))], 0.05, 4), Vector3.ZERO)


## A little fishing boat: a painted hull with a stripe, a cabin and a mast, afloat at `at`.
static func port_boat(a: Arena3D, at: Vector3, yaw: float, s: float, hull: String, stripe: String, cabin: String, mast: String) -> void:
	var outline := PackedVector2Array([Vector2(-0.9, -2.0), Vector2(0.9, -2.0), Vector2(1.05, 0.4), Vector2(0.7, 1.6), Vector2(0.0, 2.5), Vector2(-0.7, 1.6), Vector2(-1.05, 0.4)])
	var turn := Basis(Vector3.UP, yaw)
	a._put(hull, a._slab(outline, 0.9, 0.12), at + Vector3(0, GROUND_Y + 0.45 * s, 0), yaw, Vector3.ONE * s, Vector3(PI / 2.0, 0, 0))
	a._put(stripe, a._slab(outline, 0.18, 0.04), at + Vector3(0, GROUND_Y + 0.72 * s, 0), yaw, Vector3(1.03, 1.03, 1.0) * s, Vector3(PI / 2.0, 0, 0))
	a._put(cabin, a._box(Vector3(1.1, 0.9, 1.2) * s), at + turn * Vector3(0, 1.35, -0.6) * s + Vector3(0, GROUND_Y, 0), yaw)
	a._put(stripe, a._box(Vector3(1.25, 0.14, 1.35) * s), at + turn * Vector3(0, 1.86, -0.6) * s + Vector3(0, GROUND_Y, 0), yaw)
	a._put(mast, a._cyl(0.06 * s, 0.07 * s, 2.6 * s, 5), at + turn * Vector3(0, 2.1, 0.7) * s + Vector3(0, GROUND_Y, 0))


## An old dockside crane in rusty red: a lattice tower, a long jib and a hook on its cable.
static func dock_crane(a: Arena3D, at: Vector3, yaw: float, steel: String, dark: String) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			a._put(steel, a._box(Vector3(0.25, 6.0, 0.25)), base + turn * Vector3(sx * 0.8, 3.0, sz * 0.8), yaw)
	for k in 4:
		a._put(steel, a._box(Vector3(1.85, 0.14, 0.14)), base + turn * Vector3(0, 1.2 + k * 1.5, 0.8), yaw)
		a._put(steel, a._box(Vector3(1.85, 0.14, 0.14)), base + turn * Vector3(0, 1.2 + k * 1.5, -0.8), yaw)
	a._put(dark, a._box(Vector3(2.2, 1.2, 2.2)), base + turn * Vector3(0, 6.6, 0), yaw)
	a._put(steel, a._box(Vector3(0.35, 0.35, 8.0)), base + turn * Vector3(0, 7.6, -3.0), yaw, Vector3.ONE, Vector3(0.18, 0, 0))
	a._put(dark, a._box(Vector3(0.06, 3.4, 0.06)), base + turn * Vector3(0, 6.2, -6.4), yaw)
	a._put(dark, a._box(Vector3(0.5, 0.5, 0.5)), base + turn * Vector3(0, 4.4, -6.4), yaw)


## A jacaranda: a dark, leaning trunk under a wide crown of violet blossom.
static func jacaranda(a: Arena3D, at: Vector3, s: float, bark: String, blooms: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var lean := Vector3(a._rng.randf_range(-0.6, 0.6), 0, a._rng.randf_range(-0.6, 0.6))
	a._put(bark, a._tube([base, base + Vector3(0, 1.6, 0) * s + lean * 0.4, base + Vector3(0, 3.0, 0) * s + lean], 0.3 * s, 6, 0.6), Vector3.ZERO)
	for k in 5:
		var ang := TAU * k / 5.0 + a._rng.randf()
		var off := Vector3(cos(ang) * 1.3, a._rng.randf_range(-0.2, 0.4), sin(ang) * 1.3) * s
		a._put(blooms[k % blooms.size()], ball(), base + Vector3(0, 3.6, 0) * s + lean + off, 0.0, Vector3(1.35, 0.85, 1.35) * s)
	a._put(blooms[0], ball(), base + Vector3(0, 4.3, 0) * s + lean, 0.0, Vector3(1.5, 0.9, 1.5) * s)


## A brick barbecue grill with glowing coals and sausages on the bars.
static func parrilla(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	a._put(keys["brick"], a._box(Vector3(2.8, 1.0, 1.3)), a._at(at, hf, hs, Vector3(0, 0.5, 0)), yaw)
	a._put(keys["coal"], a._box(Vector3(2.4, 0.1, 1.0)), a._at(at, hf, hs, Vector3(0, 1.05, 0)), yaw)
	a._put(keys["iron"], a._box(Vector3(2.6, 0.08, 1.15)), a._at(at, hf, hs, Vector3(0, 1.25, 0)), yaw)
	for k in 4:
		a._put(keys["sausage"], a._capsule(0.11, 0.8), a._at(at, hf, hs, Vector3(-0.9 + k * 0.45, 1.38, 0.0)), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(keys["brick"], a._box(Vector3(0.6, 1.6, 0.6)), a._at(at, hf, hs, Vector3(1.6, 0.8, -0.3)), yaw)


# --- Tango Harbour (Argentina) --------------------------------------------------------------------

static func _tango_harbour(a: Arena3D) -> void:
	# An old port street: two-storey houses of corrugated tin painted in patches of every colour, with
	# balconies, shutters, painted signs and outside stairs; jacarandas in violet bloom, iron street
	# lamps and a brick grill, and past the cobbled quay little fishing boats, an old crane and the
	# warehouses across the water.
	var keys := {"seam": a._toon("th_seam", Color("3a3438"), 0.0), "roof": a._toon("th_roof", Color("b8402e"), 0.06),
		"door": a._toon("th_door", Color("1f6a4a"), 0.03), "sign": a._toon("th_sign", Color("1d1a1a"), 0.03),
		"gold": a._toon("th_gold", Color("f2c230"), 0.0), "glass": a._toon("th_glass", Color("2a2630"), 0.0),
		"shutter": a._toon("th_shutter", Color("2a8a5a"), 0.03), "wood": a._toon("th_wood", Color("7a5034"), 0.03),
		"iron": a._toon("th_iron", Color("1d1a22"), 0.02), "brick": a._toon("th_brick", Color("b8583a"), 0.04),
		"coal": a._glow("th_coal", Color("ff6a2a"), 1.6), "sausage": a._toon("th_sausage", Color("8a2a1e"), 0.03)}
	var sheets := [a._toon("th_tin_red", Color("d8302a"), 0.0), a._toon("th_tin_yellow", Color("f2c230"), 0.0), a._toon("th_tin_blue", Color("2a74c0"), 0.0),
		a._toon("th_tin_green", Color("2a9a5a"), 0.0), a._toon("th_tin_pink", Color("f08aa8"), 0.0), a._toon("th_tin_sky", Color("7ac0e8"), 0.0),
		a._toon("th_tin_orange", Color("f0802a"), 0.0)]
	var bases := [a._toon("th_base_a", Color("e8e0d0"), 0.06), a._toon("th_base_b", Color("d0c8b8"), 0.06)]
	var n := 0
	for at in a._ring(11, 21.0, 24.5):
		if a._in_front(at) or at.z < -14.0:
			continue
		var turn := atan2(at.x, at.z)
		tin_house(a, at, turn, a._rng.randf_range(6.4, 7.6), keys, sheets.slice(n % 3) + sheets.slice(0, n % 3), bases[n % 2], n % 3 == 0)
		n += 1
	# The quay: a stone kerb along the water with bollards, boats moored beyond it.
	var stone := a._toon("th_stone", Color("8a8680"), 0.05)
	a._put(stone, a._box(Vector3(120.0, 0.6, 1.0)), Vector3(0, GROUND_Y + 0.3, -20.5))
	a._put(a._toon("th_water", Color("4a7aa8"), 0.0), a._box(Vector3(220.0, 0.08, 100.0)), Vector3(0, GROUND_Y + 0.04, -71.0))
	for k in 9:
		var x := -24.0 + k * 6.0
		a._put(keys["iron"], a._cyl(0.25, 0.3, 0.8, 8), Vector3(x, GROUND_Y + 0.6, -20.2))
		a._put(keys["iron"], a._cyl(0.36, 0.36, 0.14, 8), Vector3(x, GROUND_Y + 1.05, -20.2))
	var hulls := [a._toon("th_hull_red", Color("c8302a"), 0.05), a._toon("th_hull_blue", Color("2a5ab0"), 0.05), a._toon("th_hull_green", Color("2a8a5a"), 0.05),
		a._toon("th_hull_yellow", Color("f2c230"), 0.05)]
	var white := a._toon("th_white", Color("fbf8f0"), 0.03)
	var boats := [Vector3(-13.0, 0, -26.0), Vector3(-5.0, 0, -29.0), Vector3(4.0, 0, -26.5), Vector3(12.0, 0, -30.0), Vector3(-20.0, 0, -33.0), Vector3(20.0, 0, -27.0)]
	for k in boats.size():
		port_boat(a, boats[k], 0.3 * (k % 3 - 1) + (PI if k % 2 == 0 else 0.0), a._rng.randf_range(0.9, 1.1), hulls[k % hulls.size()], white, hulls[(k + 2) % hulls.size()], keys["wood"])
	dock_crane(a, Vector3(17.0, 0, -18.5), PI * 0.1, a._toon("th_crane", Color("c8502a"), 0.04), a._toon("th_crane_dark", Color("4a3430"), 0.03))
	# Warehouses and cranes across the water.
	var brick := [a._toon("th_ware_a", Color("a8503a"), 0.0), a._toon("th_ware_b", Color("c0684a"), 0.0), a._toon("th_ware_c", Color("8a8a80"), 0.0)]
	var roofs := a._toon("th_ware_roof", Color("6a6a70"), 0.0)
	for k in 9:
		var x := -64.0 + k * 16.0 + a._rng.randf_range(-3.0, 3.0)
		var wh := a._rng.randf_range(4.0, 6.5)
		a._put(brick[k % brick.size()], a._box(Vector3(13.0, wh, 7.0)), Vector3(x, GROUND_Y + wh * 0.5, -82.0))
		a._put(roofs, roof(6.8, 3.8, [[3.8, 1.8]]), Vector3(x, GROUND_Y + wh, -82.0))
	a._put(a._toon("th_far_quay", Color("a8a49a"), 0.0), a._box(Vector3(220.0, 0.12, 30.0)), Vector3(0, GROUND_Y + 0.06, -89.0))
	for x: float in [-30.0, 26.0]:
		dock_crane(a, Vector3(x, 0, -76.0), PI, a._toon("th_crane_far", Color("d8683a"), 0.0), a._toon("th_crane_far_dark", Color("5a4440"), 0.0))
	# Jacarandas in bloom, iron lamps and a grill on the street.
	var bark := a._toon("th_bark", Color("4a3a34"), 0.04)
	var blooms := [a._toon("th_bloom_a", Color("a07ae0"), 0.05), a._toon("th_bloom_b", Color("8a62d0"), 0.05), a._toon("th_bloom_c", Color("b894ec"), 0.05)]
	for at: Vector3 in [Vector3(-12.0, 0, -16.5), Vector3(-25.0, 0, -11.0), Vector3(25.5, 0, -9.0), Vector3(-30.0, 0, 6.0), Vector3(29.0, 0, 9.0), Vector3(6.0, 0, -17.5)]:
		jacaranda(a, at, a._rng.randf_range(1.0, 1.25), bark, blooms)
	var lamp := a._glow("th_lamp", Color("ffe0a0"), 1.6)
	for at: Vector3 in [Vector3(-6.0, 0, -18.0), Vector3(-17.5, 0, -2.0), Vector3(17.5, 0, -1.0), Vector3(12.5, 0, -17.0)]:
		street_lamp(a, at, 3.6, keys["iron"], lamp)
	parrilla(a, Vector3(-17.5, 0, 6.5), atan2(-17.5, 6.5), keys)
	# Crates and barrels waiting on the quay, and benches facing the water.
	var crate := a._toon("th_crate", Color("b88a5a"), 0.04)
	var barrel := a._toon("th_barrel", Color("8a5a3a"), 0.04)
	for at: Vector3 in [Vector3(-16.5, 0, -17.0), Vector3(9.0, 0, -18.0), Vector3(22.0, 0, -15.0)]:
		for k in 3:
			a._put(crate, a._box(Vector3(1.1, 1.0, 1.1)), at + Vector3((k % 2) * 1.15, GROUND_Y + 0.5 + (k / 2) * 1.0, (k / 2) * 0.3), a._rng.randf_range(-0.2, 0.2))
		for k in 2:
			a._put(barrel, a._cyl(0.5, 0.5, 1.1, 10), at + Vector3(-1.4, GROUND_Y + 0.55, 0.6 - k * 1.2))
			a._put(keys["iron"], a._cyl(0.52, 0.52, 0.1, 10), at + Vector3(-1.4, GROUND_Y + 0.75, 0.6 - k * 1.2))
	for at: Vector3 in [Vector3(-2.5, 0, -18.0), Vector3(3.0, 0, -18.0)]:
		a._put(keys["wood"], a._box(Vector3(2.4, 0.14, 0.6)), at + Vector3(0, GROUND_Y + 0.6, 0))
		a._put(keys["wood"], a._box(Vector3(2.4, 0.5, 0.12)), at + Vector3(0, GROUND_Y + 0.95, 0.28), 0.0, Vector3.ONE, Vector3(0.15, 0, 0))
		for side: float in [-1.0, 1.0]:
			a._put(keys["iron"], a._box(Vector3(0.1, 0.6, 0.55)), at + Vector3(side * 1.05, GROUND_Y + 0.3, 0))
	far_hills(a, [a._toon("th_far_a", Color("8aa8b8"), 0.0), a._toon("th_far_b", Color("9ab4c0"), 0.0)], 8, 110.0, 125.0, 5.0, 8.0, true)


## A red barn facing along `yaw`, its gable end to the table: red board walls with white trim, a
## gambrel roof, big doors with white cross braces, a hayloft door and a cupola on the ridge.
static func red_barn(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 8.0
	var l := 10.0
	var h := 3.6
	var front := l * 0.5
	a._put(keys["red"], a._box(Vector3(w, h, l)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	var hw := w * 0.5
	var outer := PackedVector2Array([Vector2(-hw - 0.45, -0.2), Vector2(-hw * 0.72, 2.3), Vector2(0.0, 3.6), Vector2(hw * 0.72, 2.3), Vector2(hw + 0.45, -0.2)])
	var inner := PackedVector2Array([Vector2(-hw, 0.0), Vector2(-hw * 0.66, 2.05), Vector2(0.0, 3.2), Vector2(hw * 0.66, 2.05), Vector2(hw, 0.0)])
	a._put(keys["roof"], a._slab(outer, l + 0.6, 0.06), at + Vector3(0, GROUND_Y + h, 0), yaw)
	a._put(keys["red"], a._slab(inner, l + 0.7, 0.04), at + Vector3(0, GROUND_Y + h, 0), yaw)
	# The big doors with white cross braces, and the hayloft door above.
	a._put(keys["red_dark"], a._box(Vector3(3.6, 3.0, 0.16)), a._at(at, hf, hs, Vector3(0, 1.5, front + 0.05)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["white"], a._box(Vector3(1.8, 0.16, 0.2)), a._at(at, hf, hs, Vector3(side * 0.9, 1.5, front + 0.12)), yaw, Vector3(1.9, 1.0, 1.0), Vector3(0, 0, side * 1.0))
		a._put(keys["white"], a._box(Vector3(1.8, 0.16, 0.2)), a._at(at, hf, hs, Vector3(side * 0.9, 1.5, front + 0.12)), yaw, Vector3(1.9, 1.0, 1.0), Vector3(0, 0, -side * 1.0))
		a._put(keys["white"], a._box(Vector3(0.18, 3.1, 0.22)), a._at(at, hf, hs, Vector3(side * 1.8, 1.55, front + 0.1)), yaw)
	a._put(keys["white"], a._box(Vector3(3.8, 0.18, 0.22)), a._at(at, hf, hs, Vector3(0, 3.05, front + 0.1)), yaw)
	a._put(keys["white"], a._box(Vector3(0.18, 3.0, 0.22)), a._at(at, hf, hs, Vector3(0, 1.5, front + 0.1)), yaw)
	a._put(keys["dark"], a._box(Vector3(1.4, 1.2, 0.14)), a._at(at, hf, hs, Vector3(0, h + 1.3, front + 0.38)), yaw)
	a._put(keys["white"], a._box(Vector3(1.7, 0.16, 0.18)), a._at(at, hf, hs, Vector3(0, h + 1.95, front + 0.4)), yaw)
	a._put(keys["white"], a._box(Vector3(1.7, 0.16, 0.18)), a._at(at, hf, hs, Vector3(0, h + 0.65, front + 0.4)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["white"], a._box(Vector3(0.16, 1.45, 0.18)), a._at(at, hf, hs, Vector3(side * 0.78, h + 1.3, front + 0.4)), yaw)
		a._put(keys["white"], a._box(Vector3(0.2, h, 0.2)), a._at(at, hf, hs, Vector3(side * (hw - 0.1), h * 0.5, front + 0.02)), yaw)
	# A cupola on the ridge with a weathervane.
	a._put(keys["white"], a._box(Vector3(1.1, 1.0, 1.1)), at + Vector3(0, GROUND_Y + h + 3.6, 0), yaw)
	a._put(keys["roof"], a._cyl(0.0, 1.0, 0.8, 4), at + Vector3(0, GROUND_Y + h + 4.5, 0), yaw + PI / 4.0)
	a._put(keys["dark"], a._cyl(0.05, 0.05, 0.8, 4), at + Vector3(0, GROUND_Y + h + 5.2, 0))
	a._put(keys["dark"], a._slab(rooster_outline(1.1), 0.08, 0.02), at + Vector3(0, GROUND_Y + h + 5.6, 0), yaw + 0.4)


## A weathervane rooster's outline (XY, about `s` across, its feet at the origin).
static func rooster_outline(s: float) -> PackedVector2Array:
	var poly := PackedVector2Array([Vector2(-0.5, 0.15), Vector2(-0.42, -0.05), Vector2(-0.2, -0.15), Vector2(0.15, -0.15), Vector2(0.32, 0.02), Vector2(0.36, 0.3), Vector2(0.48, 0.4), Vector2(0.38, 0.45), Vector2(0.36, 0.56), Vector2(0.28, 0.62), Vector2(0.2, 0.55), Vector2(0.18, 0.4), Vector2(0.05, 0.18), Vector2(-0.15, 0.2), Vector2(-0.3, 0.45), Vector2(-0.45, 0.5)])
	var out := PackedVector2Array()
	for p in poly:
		out.append((p + Vector2(0.0, 0.15)) * s)
	return out


## A striped fair tent: a round wall of red and white stripes under a pointed white roof, a
## pennant on top.
static func fair_tent(a: Arena3D, at: Vector3, s: float, wall: String, stripe: String, top: String, flag: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(wall, a._cyl(2.4 * s, 2.4 * s, 2.4 * s, 16), base + Vector3(0, 1.2 * s, 0))
	for k in 8:
		var ang := TAU * k / 8.0
		a._put(stripe, a._box(Vector3(0.9, 2.42, 0.06) * s), base + Vector3(cos(ang) * 2.4, 1.2, sin(ang) * 2.4) * s, -ang + PI / 2.0)
	a._put(top, a._cyl(0.0, 2.9 * s, 2.2 * s, 16), base + Vector3(0, 3.5 * s, 0))
	for k in 8:
		var ang := TAU * (k + 0.5) / 8.0
		a._put(stripe, a._bead(0.28 * s), base + Vector3(cos(ang) * 2.75, 2.35, sin(ang) * 2.75) * s)
	a._put(top, a._cyl(0.05, 0.05, 1.2, 4), base + Vector3(0, 4.6 * s + 0.6, 0))
	a._put(flag, a._slab(PackedVector2Array([Vector2(0, 0.25), Vector2(0.9, 0.0), Vector2(0, -0.25)]), 0.05, 0.01), base + Vector3(0.05, 4.6 * s + 1.0, 0))


## A streamlined roadside diner facing along `yaw`: a long chrome car with a cream barrel roof, a red
## band, a row of windows, steps up to the door and a sign on posts topped with a coffee cup.
static func diner_car(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var l := 11.0
	var d := 4.2
	var front := d * 0.5
	a._put(keys["chrome"], a._box(Vector3(l, 3.2, d)), at + Vector3(0, GROUND_Y + 1.9, 0), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["chrome"], a._cyl(d * 0.5, d * 0.5, 3.2, 12), at + hs * side * l * 0.5 + Vector3(0, GROUND_Y + 1.9, 0))
		a._put(keys["cream"], a._cyl(d * 0.5 + 0.15, d * 0.5 + 0.15, 0.5, 12), at + hs * side * l * 0.5 + Vector3(0, GROUND_Y + 3.7, 0))
	a._put(keys["cream"], a._box(Vector3(l, 0.5, d + 0.3)), at + Vector3(0, GROUND_Y + 3.7, 0), yaw)
	a._put(keys["cream"], a._cyl(d * 0.5 + 0.1, d * 0.5 + 0.1, l, 14), at + Vector3(0, GROUND_Y + 3.95, 0), yaw, Vector3(0.3, 1.0, 1.0), Vector3(0, 0, PI / 2.0))
	a._put(keys["band"], a._box(Vector3(l + 0.02, 0.45, d + 0.04)), at + Vector3(0, GROUND_Y + 1.15, 0), yaw)
	a._put(keys["glass"], a._box(Vector3(l - 1.0, 1.1, d + 0.06)), at + Vector3(0, GROUND_Y + 2.45, 0), yaw)
	for k in 9:
		a._put(keys["chrome"], a._box(Vector3(0.12, 1.12, d + 0.1)), at + hs * (-l * 0.5 + 0.5 + k * (l - 1.0) / 8.0) + Vector3(0, GROUND_Y + 2.45, 0), yaw)
	a._put(keys["band"], a._box(Vector3(1.3, 2.6, 0.14)), a._at(at, hf, hs, Vector3(0, 1.7, front + 0.05)), yaw)
	a._put(keys["glass"], a._box(Vector3(0.9, 1.2, 0.16)), a._at(at, hf, hs, Vector3(0, 2.3, front + 0.06)), yaw)
	for k in 2:
		a._put(keys["chrome"], a._box(Vector3(1.8, 0.2, 0.55)), a._at(at, hf, hs, Vector3(0, 0.1 + k * 0.2, front + 0.75 - k * 0.4)), yaw)
	var sign := a._at(at, hf, hs, Vector3(l * 0.5 + 2.6, 0, front))
	for side: float in [-1.0, 1.0]:
		a._put(keys["chrome"], a._cyl(0.1, 0.1, 4.2, 6), sign + hs * side * 1.0 + Vector3(0, 2.1, 0))
	a._put(keys["band"], a._box(Vector3(2.8, 1.3, 0.3)), sign + Vector3(0, 4.4, 0), yaw)
	a._put(keys["neon"], a._box(Vector3(2.9, 0.12, 0.34)), sign + Vector3(0, 5.05, 0), yaw)
	a._put(keys["neon"], a._box(Vector3(2.9, 0.12, 0.34)), sign + Vector3(0, 3.75, 0), yaw)
	a._put(keys["cream"], a._cyl(0.55, 0.45, 0.8, 12), sign + Vector3(0, 5.5, 0))
	a._put(keys["cream"], a._torus(0.15, 0.3, 10), sign + hs * 0.65 + Vector3(0, 5.55, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(keys["band"], a._cyl(0.47, 0.47, 0.1, 12), sign + Vector3(0, 5.88, 0))


## A farm windmill pump: a lattice tower, a wheel of blades and a tail vane, beside a round tank.
static func windpump(a: Arena3D, at: Vector3, yaw: float, steel: String, blades: String, tank: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 4:
		var ang := PI / 4.0 + k * PI / 2.0
		a._put(steel, a._tube([base + Vector3(cos(ang) * 1.3, 0, sin(ang) * 1.3), base + Vector3(cos(ang) * 0.25, 7.0, sin(ang) * 0.25)], 0.08, 4), Vector3.ZERO)
	for k in 3:
		var y := 1.8 + k * 1.8
		var r := lerpf(1.3, 0.25, y / 7.0)
		a._put(steel, a._box(Vector3(r * 2.0, 0.08, 0.08)), base + Vector3(0, y, 0), yaw)
	var hub := base + Vector3(0, 7.4, 0)
	var turn := Basis(Vector3.UP, yaw)
	for k in 14:
		var ang := TAU * k / 14.0
		a._put(blades, a._box(Vector3(0.35, 1.5, 0.05)), hub + turn * Vector3(cos(ang) * 1.0, sin(ang) * 1.0, 0.3), yaw, Vector3.ONE, Vector3(0, 0, ang - PI / 2.0))
	a._put(steel, a._cyl(0.2, 0.2, 0.5, 8), hub, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(steel, a._box(Vector3(0.08, 0.08, 2.2)), hub + turn * Vector3(0, 0, -1.2), yaw)
	a._put(blades, a._box(Vector3(0.05, 1.0, 1.0)), hub + turn * Vector3(0, 0.2, -2.3), yaw)
	a._put(tank, a._cyl(1.8, 1.8, 1.1, 14), base + Vector3(2.6, 0.55, 1.0))


## A black-and-white dairy cow standing facing `yaw`.
static func fair_cow(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 4:
		a._put(keys["cow_white"], a._cyl(0.12 * s, 0.1 * s, 0.9 * s, 5), base + turn * Vector3((k % 2 - 0.5) * 0.5, 0.45, (k / 2 - 0.5) * 1.1) * s)
	a._put(keys["cow_white"], a._box(Vector3(0.9, 0.8, 1.6) * s), base + turn * Vector3(0, 1.25, 0) * s, yaw)
	a._put(keys["cow_black"], a._box(Vector3(0.92, 0.5, 0.6) * s), base + turn * Vector3(0, 1.35, -0.3) * s, yaw)
	a._put(keys["cow_black"], a._box(Vector3(0.6, 0.3, 0.4) * s), base + turn * Vector3(0.18, 1.5, 0.5) * s, yaw)
	a._put(keys["cow_white"], a._box(Vector3(0.5, 0.55, 0.6) * s), base + turn * Vector3(0, 1.55, 1.05) * s, yaw)
	a._put(keys["cow_pink"], a._box(Vector3(0.52, 0.3, 0.3) * s), base + turn * Vector3(0, 1.35, 1.38) * s, yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["cow_black"], a._box(Vector3(0.3, 0.12, 0.16) * s), base + turn * Vector3(side * 0.38, 1.75, 0.95) * s, yaw)
		a._put(keys["cow_horn"], a._cyl(0.0, 0.06 * s, 0.25 * s, 4), base + turn * Vector3(side * 0.18, 1.95, 0.95) * s)


# --- County Fair (United States) ------------------------------------------------------------------

static func _county_fair(a: Arena3D) -> void:
	# A summer county fair on the farm: a red barn with a silo, striped tents and bunting, prize cows
	# in a pen, hay bales, a chrome roadside diner with its sign, a windmill pump, white fences, and
	# beyond them fields of sunflowers and corn, oak trees and a water tower against a blue sky.
	var keys := {"red": a._toon("cf_red", Color("c8302a"), 0.06), "red_dark": a._toon("cf_red_dark", Color("9a2420"), 0.03),
		"roof": a._toon("cf_roof", Color("5a5a62"), 0.06), "white": a._toon("cf_white", Color("fbf8f0"), 0.03), "dark": a._toon("cf_dark", Color("3a2a2a"), 0.03),
		"chrome": a._toon("cf_chrome", Color("d0d6de"), 0.05), "cream": a._toon("cf_cream", Color("f6ecd0"), 0.05), "band": a._toon("cf_band", Color("d02a3a"), 0.03),
		"glass": a._toon("cf_glass", Color("6ab8d8"), 0.0), "neon": a._glow("cf_neon", Color("7affe0"), 1.8),
		"cow_white": a._toon("cf_cow_white", Color("f8f6f0"), 0.04), "cow_black": a._toon("cf_cow_black", Color("2a2428"), 0.0),
		"cow_pink": a._toon("cf_cow_pink", Color("f0a8a8"), 0.03), "cow_horn": a._toon("cf_cow_horn", Color("e8dcc0"), 0.02)}
	red_barn(a, Vector3(-15.0, 0, -22.0), atan2(-15.0, -22.0), keys)
	# The silo beside the barn.
	var silo := Vector3(-24.0, 0, -25.0)
	a._put(a._toon("cf_silo", Color("8aa4b8"), 0.06), a._cyl(2.0, 2.0, 7.5, 14), silo + Vector3(0, GROUND_Y + 3.75, 0))
	for k in 5:
		a._put(keys["white"], a._cyl(2.04, 2.04, 0.14, 14), silo + Vector3(0, GROUND_Y + 1.0 + k * 1.4, 0))
	a._put(a._toon("cf_silo_top", Color("c8cfd8"), 0.05), ball(2.0), silo + Vector3(0, GROUND_Y + 7.5, 0), 0.0, Vector3(1.0, 0.75, 1.0))
	# Hay bales: round ones lying about, square ones stacked.
	var hay := a._toon("cf_hay", Color("e8c86a"), 0.05)
	var hay_end := a._toon("cf_hay_end", Color("d8b050"), 0.0)
	for at: Vector3 in [Vector3(-7.0, 0, -19.0), Vector3(-9.5, 0, -17.5), Vector3(22.0, 0, -20.0), Vector3(-27.0, 0, -12.0)]:
		var yaw := a._rng.randf() * TAU
		a._put(hay, a._cyl(0.9, 0.9, 1.4, 12), at + Vector3(0, GROUND_Y + 0.9, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for k in 6:
		var at := Vector3(-19.5, 0, -14.0) + Vector3((k % 3) * 1.3, 0, 0)
		a._put(hay, a._box(Vector3(1.25, 0.7, 0.8)), at + Vector3(0, GROUND_Y + 0.35 + (k / 3) * 0.7, (k / 3) * 0.1), 0.3)
		a._put(hay_end, a._box(Vector3(1.26, 0.06, 0.82)), at + Vector3(0, GROUND_Y + 0.5 + (k / 3) * 0.7, (k / 3) * 0.1), 0.3)
	# Striped tents with bunting strung between them.
	var tent_red := a._toon("cf_tent_red", Color("e0342e"), 0.05)
	var tent_blue := a._toon("cf_tent_blue", Color("2a6ac8"), 0.05)
	var tent_white := a._toon("cf_tent_white", Color("fbf8f0"), 0.05)
	var pennant := a._toon("cf_pennant", Color("f6c02a"), 0.02)
	var tents := [[Vector3(5.0, 0, -22.0), tent_red], [Vector3(13.0, 0, -18.0), tent_blue], [Vector3(25.0, 0, -9.0), tent_red], [Vector3(-26.0, 0, 1.0), tent_blue]]
	for t: Array in tents:
		fair_tent(a, t[0], 1.0, tent_white, t[1], tent_white, pennant)
	var rope := a._toon("cf_rope", Color("3a2a2a"), 0.0)
	var flags := [a._toon("cf_flag_y", Color("f6c02a"), 0.0), a._toon("cf_flag_t", Color("1aa8a0"), 0.0), a._toon("cf_flag_o", Color("f08a2a"), 0.0), a._toon("cf_flag_p", Color("e8508a"), 0.0)]
	a._bunting(Vector3(5.0, GROUND_Y + 4.2, -22.0), Vector3(13.0, GROUND_Y + 4.2, -18.0), 0.8, rope, flags, 9)
	a._bunting(Vector3(13.0, GROUND_Y + 4.2, -18.0), Vector3(25.0, GROUND_Y + 4.2, -9.0), 0.9, rope, flags, 12)
	# Prize cows in a white-fenced pen.
	var pen := Vector3(-24.0, 0, -4.0)
	for k in 10:
		var ang := TAU * k / 10.0
		a._put(keys["white"], a._box(Vector3(0.2, 1.2, 0.2)), pen + Vector3(cos(ang) * 4.0, GROUND_Y + 0.6, sin(ang) * 3.2))
	a._put(keys["white"], a._torus(3.95, 4.05, 30), pen + Vector3(0, GROUND_Y + 1.05, 0), 0.0, Vector3(1.0, 1.0, 0.8))
	a._put(keys["white"], a._torus(3.95, 4.05, 30), pen + Vector3(0, GROUND_Y + 0.6, 0), 0.0, Vector3(1.0, 1.0, 0.8))
	fair_cow(a, pen + Vector3(-1.3, 0, 0.6), 0.8, 1.15, keys)
	fair_cow(a, pen + Vector3(1.4, 0, -0.5), -2.2, 1.1, keys)
	a._put(a._toon("cf_ribbon", Color("2a5ad8"), 0.02), a._cyl(0.35, 0.35, 0.1, 10), pen + Vector3(3.2, GROUND_Y + 1.4, 2.4), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	# The roadside diner and its sign.
	diner_car(a, Vector3(23.0, 0, 3.0), atan2(23.0, 3.0), keys)
	windpump(a, Vector3(-30.0, 0, -20.0), 0.6, a._toon("cf_steel", Color("9aa0a8"), 0.04), a._toon("cf_blades", Color("e8e4dc"), 0.03), a._toon("cf_tank", Color("7a8a94"), 0.05))
	# White fences along the fields.
	for fence: Array in [[Vector3(-34.0, 0, -30.0), Vector3(-6.0, 0, -31.0)], [Vector3(8.0, 0, -28.0), Vector3(34.0, 0, -26.0)]]:
		var p0: Vector3 = fence[0]
		var p1: Vector3 = fence[1]
		var count := int(p0.distance_to(p1) / 2.0)
		for k in count + 1:
			a._put(keys["white"], a._box(Vector3(0.2, 1.2, 0.2)), p0.lerp(p1, float(k) / count) + Vector3(0, GROUND_Y + 0.6, 0))
		var mid := (p0 + p1) * 0.5
		var yaw := atan2(p1.z - p0.z, p1.x - p0.x)
		for y: float in [0.5, 1.0]:
			a._put(keys["white"], a._box(Vector3(p0.distance_to(p1), 0.14, 0.1)), mid + Vector3(0, GROUND_Y + y, 0), -yaw)
	# Sunflower fields and rows of corn beyond the fences.
	var stem := a._toon("cf_stem", Color("4a8a3a"), 0.0)
	var petal := a._toon("cf_petal", Color("f8c824"), 0.04)
	var seed := a._toon("cf_seed", Color("6a4020"), 0.0)
	for k in 70:
		var at := Vector3(a._rng.randf_range(-40.0, -8.0) if k % 2 == 0 else a._rng.randf_range(10.0, 42.0), 0, a._rng.randf_range(-44.0, -33.0))
		var h := a._rng.randf_range(2.2, 3.0)
		a._put(stem, a._cyl(0.06, 0.08, h, 4), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		var face := atan2(-at.x, -at.z)
		a._put(petal, a._cyl(0.7, 0.7, 0.12, 10), at + Vector3(0, GROUND_Y + h + 0.2, 0), face, Vector3.ONE, Vector3(PI / 2.0 - 0.3, 0, 0))
		a._put(seed, a._cyl(0.36, 0.36, 0.14, 8), at + Vector3(0, GROUND_Y + h + 0.2, 0) + Vector3(sin(face), 0, cos(face)) * 0.03, face, Vector3.ONE, Vector3(PI / 2.0 - 0.3, 0, 0))
	var corn := [a._toon("cf_corn_a", Color("6aa83a"), 0.0), a._toon("cf_corn_b", Color("7ab848"), 0.0)]
	for row in 7:
		for k in 26:
			var at := Vector3(-60.0 + k * 4.8 + a._rng.randf_range(-0.8, 0.8), 0, -50.0 - row * 3.0)
			var h := a._rng.randf_range(3.0, 4.2)
			a._put(corn[(k + row) % 2], a._cyl(0.0, 0.9, h, 5), at + Vector3(0, GROUND_Y + h * 0.5, 0), a._rng.randf() * TAU)
	# Oak trees, a water tower and low hills far away.
	var bark := a._toon("cf_bark", Color("6a5040"), 0.04)
	var crowns := [a._toon("cf_oak_a", Color("4a8a3a"), 0.05), a._toon("cf_oak_b", Color("5a9a44"), 0.05)]
	for at: Vector3 in [Vector3(-33.0, 0, -8.0), Vector3(31.0, 0, -18.0), Vector3(-2.0, 0, -30.0), Vector3(36.0, 0, 10.0), Vector3(-36.0, 0, 12.0)]:
		a._round_tree(at, 2.0, bark, crowns)
	var tower := Vector3(40.0, 0, -62.0)
	var steel := a._toon("cf_tower", Color("b8c4d0"), 0.04)
	for k in 4:
		var ang := PI / 4.0 + k * PI / 2.0
		a._put(steel, a._cyl(0.25, 0.25, 9.0, 5), tower + Vector3(cos(ang) * 2.2, GROUND_Y + 4.5, sin(ang) * 2.2))
	a._put(steel, a._cyl(3.4, 3.4, 4.0, 16), tower + Vector3(0, GROUND_Y + 11.0, 0))
	a._put(steel, a._cyl(0.0, 3.6, 1.6, 16), tower + Vector3(0, GROUND_Y + 13.8, 0))
	far_hills(a, [a._toon("cf_hill_a", Color("7aa85a"), 0.0), a._toon("cf_hill_b", Color("8ab868"), 0.0)], 9, 80.0, 95.0, 5.0, 9.0, true)


## A maple leaf's outline (XY, y up), about `s` across and centred: five lobes with toothed edges,
## the stem notch at the bottom. Toys leave the teeth off (`teeth` false) so their bevel stays clean.
static func maple_leaf_outline(s: float, teeth := true) -> PackedVector2Array:
	var lobes := [[90.0, 1.0], [35.0, 0.9], [145.0, 0.9], [-12.0, 0.62], [192.0, 0.62]]
	var out := PackedVector2Array()
	for k in 72:
		var deg := -90.0 + k * 5.0
		var r := 0.28
		for lobe: Array in lobes:
			var diff := absf(wrapf(deg - float(lobe[0]), -180.0, 180.0))
			var w := maxf(0.0, 1.0 - diff / 26.0)
			r = maxf(r, 0.36 + (float(lobe[1]) - 0.36) * pow(w, 0.8))
		if absf(wrapf(deg + 90.0, -180.0, 180.0)) < 24.0:
			r = 0.22
		if teeth:
			r += 0.035 * absf(sin(deg_to_rad(deg) * 18.0)) * float(r > 0.4)
		out.append(Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r * s * 0.5 + Vector2(0.0, 0.04 * s))
	return out


## A log cabin facing along `yaw`: walls of stacked round logs with the ends crossing at the corners,
## a shingle roof, a stone chimney, a porch with posts and a stack of firewood.
static func log_cabin(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 7.0
	var d := 5.0
	var front := d * 0.5
	var turn := Basis(Vector3.UP, yaw)
	a._put(keys["log_dark"], a._box(Vector3(w - 0.3, 3.0, d - 0.3)), at + Vector3(0, GROUND_Y + 1.5, 0), yaw)
	for k in 7:
		var y := GROUND_Y + 0.22 + k * 0.42
		var course: String = keys["log"] if k % 2 == 0 else keys["log_b"]
		for side: float in [-1.0, 1.0]:
			a._put(course, a._cyl(0.24, 0.24, w + 0.8, 7), at + turn * Vector3(0, 0, side * (d * 0.5 - 0.1)) + Vector3(0, y, 0), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
			a._put(course, a._cyl(0.24, 0.24, d + 0.8, 7), at + turn * Vector3(side * (w * 0.5 - 0.1), 0, 0) + Vector3(0, y + 0.21, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(keys["roof"], roof(w * 0.5 + 0.7, front + 0.7, [[front + 0.7, 2.0]]), at + Vector3(0, GROUND_Y + 3.0, 0), yaw)
	# Gable ends in logs too, under the roof.
	var gable := PackedVector2Array([Vector2(-d * 0.5, 0.0), Vector2(0.0, 1.8), Vector2(d * 0.5, 0.0)])
	a._put(keys["log"], a._slab(gable, w - 0.2, 0.05), at + Vector3(0, GROUND_Y + 3.0, 0), yaw + PI / 2.0)
	a._put(keys["door"], a._box(Vector3(1.0, 2.0, 0.2)), a._at(at, hf, hs, Vector3(-w * 0.2, 1.0, front + 0.12)), yaw)
	for side: float in [-1.0, 1.0]:
		var wx := w * 0.22 if side > 0.0 else -w * 0.42
		if side < 0.0:
			continue
		a._put(keys["trim"], a._box(Vector3(1.2, 1.0, 0.2)), a._at(at, hf, hs, Vector3(wx, 1.7, front + 0.12)), yaw)
		a._put(keys["glass"], a._box(Vector3(0.95, 0.78, 0.24)), a._at(at, hf, hs, Vector3(wx, 1.7, front + 0.12)), yaw)
	# The porch.
	a._put(keys["plank"], a._box(Vector3(w, 0.2, 1.8)), a._at(at, hf, hs, Vector3(0, 0.1, front + 0.9)), yaw)
	for k in 4:
		a._put(keys["log"], a._cyl(0.12, 0.12, 2.6, 6), a._at(at, hf, hs, Vector3(-w * 0.45 + k * w * 0.3, 1.3, front + 1.6)))
	a._put(keys["roof"], a._box(Vector3(w + 0.2, 0.18, 2.1)), a._at(at, hf, hs, Vector3(0, 2.7, front + 1.0)), yaw, Vector3.ONE, Vector3(-0.2, 0, 0))
	# A stone chimney up the side wall, and firewood stacked on the other side.
	var chim := at + hs * (w * 0.5 + 0.35)
	a._put(keys["stone"], a._box(Vector3(1.1, 5.6, 1.2)), chim + Vector3(0, GROUND_Y + 2.8, 0), yaw)
	a._put(keys["stone_dark"], a._box(Vector3(1.25, 0.25, 1.35)), chim + Vector3(0, GROUND_Y + 5.6, 0), yaw)
	for k in 9:
		var p := at - hs * (w * 0.5 + 0.7) + hf * (-1.2 + (k % 3) * 0.55) + Vector3(0, GROUND_Y + 0.25 + (k / 3) * 0.45, 0)
		a._put(keys["log_b"], a._cyl(0.22, 0.22, 1.4, 6), p, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		a._put(keys["log_end"], a._cyl(0.18, 0.18, 1.44, 6), p, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))


## A maple in autumn: a grey trunk under a round crown of red, orange or gold.
static func autumn_maple(a: Arena3D, at: Vector3, s: float, bark: String, crowns: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(bark, a._cyl(0.18 * s, 0.3 * s, 2.6 * s, 6), base + Vector3(0, 1.3 * s, 0))
	for k in 5:
		var ang := TAU * k / 5.0 + a._rng.randf()
		var off := Vector3(cos(ang) * 1.0, a._rng.randf_range(-0.2, 0.5), sin(ang) * 1.0) * s
		a._put(crowns[(k + int(absf(at.x))) % crowns.size()], ball(), base + Vector3(0, 3.4, 0) * s + off, 0.0, Vector3(1.3, 1.05, 1.3) * s)
	a._put(crowns[int(absf(at.z)) % crowns.size()], ball(), base + Vector3(0, 4.2, 0) * s, 0.0, Vector3(1.4, 1.1, 1.4) * s)


## A spruce: a tall, narrow stack of dark green tiers.
static func spruce(a: Arena3D, at: Vector3, h: float, green: String, dark: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(dark, a._cyl(0.15, 0.2, h * 0.3, 5), base + Vector3(0, h * 0.15, 0))
	for k in 4:
		var y := h * (0.2 + k * 0.19)
		var r := h * (0.26 - k * 0.05)
		a._put(green if k % 2 == 0 else dark, a._cyl(0.0, r, h * 0.34, 8), base + Vector3(0, y + h * 0.17, 0), k * 0.4)


## A moose standing in the shallows, facing `yaw`: long pale legs, a dark humped body and broad
## flat antlers.
static func lake_moose(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 4:
		a._put(keys["leg"], a._cyl(0.09 * s, 0.07 * s, 1.5 * s, 5), base + turn * Vector3((k % 2 - 0.5) * 0.5, 0.75, (k / 2 - 0.5) * 1.3) * s)
	a._put(keys["hide"], a._bead(0.7 * s), base + turn * Vector3(0, 1.8, 0) * s, yaw, Vector3(0.75, 0.75, 1.3))
	a._put(keys["hide"], a._bead(0.5 * s), base + turn * Vector3(0, 2.15, 0.5) * s, yaw, Vector3(0.8, 0.9, 0.9))
	a._put(keys["hide"], a._cyl(0.2 * s, 0.26 * s, 0.7 * s, 6), base + turn * Vector3(0, 2.2, 1.0) * s, yaw, Vector3.ONE, Vector3(0.9, 0, 0))
	a._put(keys["hide"], a._bead(0.3 * s), base + turn * Vector3(0, 2.2, 1.45) * s, yaw, Vector3(0.75, 0.75, 1.6))
	a._put(keys["hide"], a._cyl(0.06 * s, 0.1 * s, 0.4 * s, 4), base + turn * Vector3(0, 1.85, 1.35) * s)
	for side: float in [-1.0, 1.0]:
		a._put(keys["antler"], a._box(Vector3(0.9, 0.12, 0.55) * s), base + turn * Vector3(side * 0.6, 2.7, 1.2) * s, yaw, Vector3.ONE, Vector3(0, 0, side * 0.4))
		for k in 3:
			a._put(keys["antler"], a._cyl(0.0, 0.08 * s, 0.4 * s, 4), base + turn * Vector3(side * (0.45 + k * 0.25), 2.95 + k * 0.08, 1.2 + (k - 1) * 0.15) * s)


# --- Maple Lake (Canada) --------------------------------------------------------------------------

static func _maple_lake(a: Arena3D) -> void:
	# A lake in the woods in autumn: log cabins with stone chimneys and porches on the shore, a
	# wooden dock with red canoes and a pair of lake chairs, maples blazing red, orange and gold among
	# dark spruce, granite boulders, a moose in the shallows and blue hills beyond the water.
	var keys := {"log": a._toon("ml_log", Color("a8703a"), 0.05), "log_b": a._toon("ml_log_b", Color("8a5a30"), 0.05),
		"log_dark": a._toon("ml_log_dark", Color("5a3a20"), 0.0), "log_end": a._toon("ml_log_end", Color("e8c890"), 0.0),
		"roof": a._toon("ml_roof", Color("4a4a50"), 0.06), "door": a._toon("ml_door", Color("b8301e"), 0.03),
		"trim": a._toon("ml_trim", Color("1f4a32"), 0.03), "glass": a._toon("ml_glass", Color("2a3038"), 0.0),
		"plank": a._toon("ml_plank", Color("9a7a52"), 0.04), "stone": a._toon("ml_stone", Color("8a8a86"), 0.05),
		"stone_dark": a._toon("ml_stone_dark", Color("5a5a58"), 0.03)}
	for at: Vector3 in [Vector3(-19.0, 0, -15.0), Vector3(21.0, 0, -12.0), Vector3(-25.0, 0, 3.0)]:
		log_cabin(a, at, atan2(at.x, at.z), keys)
	# The lake: a broad sheet of water behind the table, granite along its shore.
	var water := a._toon("ml_water", Color("3a7aa8"), 0.0)
	a._put(water, a._cyl(60.0, 60.0, 0.08, 40), Vector3(0, GROUND_Y + 0.04, -80.0), 0.0, Vector3(1.4, 1.0, 1.0))
	var rock := [a._toon("ml_granite_a", Color("a8a4a0"), 0.05), a._toon("ml_granite_b", Color("c8b8a8"), 0.05), a._toon("ml_granite_c", Color("8a8680"), 0.05)]
	for k in 26:
		var x := -48.0 + k * 3.8 + a._rng.randf_range(-1.0, 1.0)
		var z := -80.0 + sqrt(maxf(0.0, 3600.0 - (x / 1.4) * (x / 1.4))) * 1.0 + a._rng.randf_range(-0.5, 1.0)
		if absf(x) < 4.0:
			continue
		a._put(rock[k % rock.size()], ball(), Vector3(x, GROUND_Y + 0.1, z), a._rng.randf() * TAU, Vector3(1.3, 0.6, 1.0) * a._rng.randf_range(0.8, 1.5))
	# The dock reaching out into the lake, with canoes tied alongside and two lake chairs.
	var dock := a._toon("ml_dock", Color("8a6a48"), 0.04)
	a._put(dock, a._box(Vector3(2.6, 0.22, 12.0)), Vector3(4.0, GROUND_Y + 0.45, -24.0))
	for k in 6:
		for side: float in [-1.0, 1.0]:
			a._put(keys["log_b"], a._cyl(0.15, 0.15, 1.2, 5), Vector3(4.0 + side * 1.2, GROUND_Y + 0.2, -19.0 - k * 2.0))
	var canoes := [a._toon("ml_canoe_red", Color("d0302a"), 0.05), a._toon("ml_canoe_green", Color("2a7a4a"), 0.05), a._toon("ml_canoe_yellow", Color("f0b030"), 0.05)]
	var inside := a._toon("ml_canoe_in", Color("c8a070"), 0.0)
	for k in 3:
		var at := Vector3(4.0 + (2.3 if k % 2 == 0 else -2.3), GROUND_Y + 0.25, -21.0 - k * 3.5)
		a._put(canoes[k], a._lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.45, 0.05), Vector2(0.55, 0.4), Vector2(0.0, 0.4)]), 12), at - Vector3(0, 0.1, 0), 0.05 * (k - 1), Vector3(1.0, 1.0, 4.4))
		a._put(inside, a._cyl(0.46, 0.46, 0.04, 12), at + Vector3(0, 0.31, 0), 0.05 * (k - 1), Vector3(1.0, 1.0, 4.6))
	var chair := a._toon("ml_chair", Color("2a8a9a"), 0.04)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(4.0 + side * 0.7, GROUND_Y + 0.56, -28.5)
		a._put(chair, a._box(Vector3(0.7, 0.12, 0.8)), at + Vector3(0, 0.35, 0))
		a._put(chair, a._box(Vector3(0.7, 1.1, 0.12)), at + Vector3(0, 0.85, 0.45), 0.0, Vector3.ONE, Vector3(0.35, 0, 0))
		a._put(chair, a._box(Vector3(0.12, 0.08, 0.9)), at + Vector3(0.38, 0.65, 0.05))
		a._put(chair, a._box(Vector3(0.12, 0.08, 0.9)), at + Vector3(-0.38, 0.65, 0.05))
	# A moose in the shallows, and maples blazing among the dark spruce.
	var moose := {"hide": a._toon("ml_moose", Color("4a3426"), 0.05), "leg": a._toon("ml_moose_leg", Color("8a7a68"), 0.04), "antler": a._toon("ml_antler", Color("d8c8a8"), 0.04)}
	lake_moose(a, Vector3(-12.0, 0, -27.0), 0.9, 1.35, moose)
	var bark := a._toon("ml_bark", Color("6a6460"), 0.04)
	var crowns := [a._toon("ml_maple_red", Color("d8342a"), 0.05), a._toon("ml_maple_orange", Color("f0702a"), 0.05), a._toon("ml_maple_gold", Color("f6b62a"), 0.05),
		a._toon("ml_maple_crimson", Color("b8242a"), 0.05)]
	var green := a._toon("ml_spruce", Color("2a5a3a"), 0.05)
	var dark := a._toon("ml_spruce_dark", Color("1f4a30"), 0.05)
	var n := 0
	for at in a._ring(22, 17.0, 30.0):
		if a._in_front(at) or not a._off_tables(at, 2.0):
			continue
		if at.z < -18.0 and absf(at.x) < 22.0:
			continue
		if n % 3 == 2:
			spruce(a, at, a._rng.randf_range(7.0, 9.0), green, dark)
		else:
			autumn_maple(a, at, a._rng.randf_range(1.1, 1.4), bark, crowns)
		n += 1
	# A fire pit ringed with stones and lake chairs on the grass, a canoe turned over on trestles and
	# more maples and spruce along the shore.
	var pit := Vector3(-9.0, 0, -16.5)
	for k in 10:
		var ang := TAU * k / 10.0
		a._put(rock[k % rock.size()], ball(), pit + Vector3(cos(ang) * 1.1, GROUND_Y + 0.15, sin(ang) * 1.1), ang, Vector3(0.4, 0.3, 0.35))
	a._put(keys["log_b"], a._cyl(0.15, 0.15, 1.2, 5), pit + Vector3(0, GROUND_Y + 0.2, 0), 0.5, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(keys["log_b"], a._cyl(0.15, 0.15, 1.2, 5), pit + Vector3(0, GROUND_Y + 0.3, 0), -0.6, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(a._glow("ml_fire", Color("ffaa3a"), 1.8), a._cyl(0.0, 0.45, 0.9, 6), pit + Vector3(0, GROUND_Y + 0.65, 0))
	for k in 3:
		var ang := PI * 0.35 + k * 0.7
		var at := pit + Vector3(cos(ang) * 2.4, GROUND_Y, sin(ang) * 2.4)
		var yaw := atan2(pit.x - at.x, pit.z - at.z) + PI
		a._put(chair, a._box(Vector3(0.7, 0.12, 0.8)), at + Vector3(0, 0.45, 0), yaw)
		a._put(chair, a._box(Vector3(0.7, 1.1, 0.12)), at + Basis(Vector3.UP, yaw) * Vector3(0, 0.95, 0.45), yaw, Vector3.ONE, Vector3(0.35, 0, 0))
		for side: float in [-1.0, 1.0]:
			a._put(chair, a._box(Vector3(0.1, 0.45, 0.8)), at + Basis(Vector3.UP, yaw) * Vector3(side * 0.38, 0.22, 0), yaw)
	var trestle := Vector3(12.0, 0, -17.0)
	for k in 2:
		a._put(keys["log_b"], a._box(Vector3(1.4, 0.9, 0.2)), trestle + Vector3(0, GROUND_Y + 0.45, -1.4 + k * 2.8))
	a._put(canoes[1], a._lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.45, 0.05), Vector2(0.55, 0.4), Vector2(0.0, 0.4)]), 12), trestle + Vector3(0, GROUND_Y + 1.3, 0), 0.0, Vector3(1.0, 1.0, 4.4), Vector3(PI, 0, 0))
	for at: Vector3 in [Vector3(-15.0, 0, -21.0), Vector3(17.5, 0, -19.0), Vector3(-30.0, 0, -12.0), Vector3(29.0, 0, -6.0), Vector3(-15.5, 0, -8.5), Vector3(16.0, 0, -6.5)]:
		if int(absf(at.x)) % 2 == 0:
			spruce(a, at, a._rng.randf_range(6.5, 8.0), green, dark)
		else:
			autumn_maple(a, at, a._rng.randf_range(1.0, 1.2), bark, crowns)
	# The far shore: a ribbon of autumn woods and blue hills.
	for k in 40:
		var at := Vector3(-90.0 + k * 4.6 + a._rng.randf_range(-1.5, 1.5), 0, -143.0 - a._rng.randf_range(0.0, 8.0))
		if k % 3 == 0:
			spruce(a, at, a._rng.randf_range(6.0, 9.0), green, dark)
		else:
			a._put(crowns[k % crowns.size()], ball(), at + Vector3(0, GROUND_Y + 2.5, 0), 0.0, Vector3(3.0, 2.6, 2.4))
	far_hills(a, [a._toon("ml_hill_a", Color("6a8aa8"), 0.0), a._toon("ml_hill_b", Color("7a98b4"), 0.0)], 9, 140.0, 155.0, 9.0, 14.0, true)


## A pastel gingerbread house facing along `yaw`: a painted wooden house on a low footing with a
## porch along the front, white fretwork trim on the eaves and porch, shutters and a tin roof.
static func gingerbread_house(a: Arena3D, at: Vector3, yaw: float, w: float, keys: Dictionary, wall: String, shutter: String) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 4.4
	var front := d * 0.5
	var h := 3.6
	a._put(keys["footing"], a._box(Vector3(w + 0.2, 0.6, d + 0.2)), at + Vector3(0, GROUND_Y + 0.3, 0), yaw)
	a._put(wall, a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + 0.6 + h * 0.5, 0), yaw)
	a._put(keys["roof"], roof(w * 0.5 + 0.5, front + 2.3, [[0.6, 0.8], [front + 2.3, 2.2]]), at + hf * 0.9 + Vector3(0, GROUND_Y + 0.6 + h, 0), yaw)
	# The porch: a deck, white posts and rail, fretwork brackets and a scalloped valance.
	a._put(keys["deck"], a._box(Vector3(w, 0.18, 1.8)), a._at(at, hf, hs, Vector3(0, 0.6, front + 0.9)), yaw)
	for k in 5:
		var x := -w * 0.5 + 0.15 + k * (w - 0.3) / 4.0
		a._put(keys["white"], a._box(Vector3(0.16, h, 0.16)), a._at(at, hf, hs, Vector3(x, 0.6 + h * 0.5, front + 1.7)), yaw)
	a._put(keys["white"], a._box(Vector3(w, 0.12, 0.1)), a._at(at, hf, hs, Vector3(0, 1.55, front + 1.72)), yaw)
	for k in 14:
		var x := -w * 0.5 + 0.3 + k * (w - 0.6) / 13.0
		a._put(keys["white"], a._box(Vector3(0.07, 0.8, 0.07)), a._at(at, hf, hs, Vector3(x, 1.15, front + 1.72)), yaw)
	var scallops := int(w / 0.5)
	for k in scallops:
		var x := -w * 0.5 + (k + 0.5) * w / scallops
		a._put(keys["white"], a._cyl(0.24, 0.24, 0.08, 8), a._at(at, hf, hs, Vector3(x, 0.6 + h - 0.15, front + 1.78)), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(keys["white"], a._box(Vector3(w + 0.1, 0.24, 0.1)), a._at(at, hf, hs, Vector3(0, 0.6 + h - 0.02, front + 1.78)), yaw)
	# Door and shuttered windows.
	a._put(keys["door"], a._box(Vector3(1.0, 2.2, 0.12)), a._at(at, hf, hs, Vector3(0, 1.75, front + 0.04)), yaw)
	for side: float in [-1.0, 1.0]:
		var wx := side * w * 0.3
		a._put(keys["glass"], a._box(Vector3(0.8, 1.2, 0.1)), a._at(at, hf, hs, Vector3(wx, 2.2, front + 0.03)), yaw)
		for k in 2:
			a._put(shutter, a._box(Vector3(0.42, 1.3, 0.1)), a._at(at, hf, hs, Vector3(wx + (k - 0.5) * 1.0, 2.2, front + 0.06)), yaw)
			for n in 5:
				a._put(keys["slat"], a._box(Vector3(0.36, 0.05, 0.12)), a._at(at, hf, hs, Vector3(wx + (k - 0.5) * 1.0, 1.75 + n * 0.22, front + 0.07)), yaw)


## A steel band's stand: a little stage with a striped canopy and steel pans on their stands.
static func pan_stage(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	a._put(keys["deck"], a._cyl(3.4, 3.5, 0.5, 16), at + Vector3(0, GROUND_Y + 0.25, 0))
	for k in 6:
		var ang := TAU * k / 6.0
		a._put(keys["white"], a._cyl(0.12, 0.12, 3.4, 6), at + Vector3(cos(ang) * 3.1, GROUND_Y + 2.2, sin(ang) * 3.1))
	for k in 12:
		var ang := TAU * k / 12.0
		var wedge := PackedVector2Array([Vector2(0.0, 0.0), Vector2(cos(-PI / 12.0) * 3.7, sin(-PI / 12.0) * 3.7), Vector2(cos(PI / 12.0) * 3.7, sin(PI / 12.0) * 3.7)])
		a._append(keys["canopy_a"] if k % 2 == 0 else keys["canopy_b"], a._slab(wedge, 0.14, 0.02), Transform3D(Basis(Vector3.UP, ang) * Basis(Vector3(0, 0, 1), -0.3) * Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, GROUND_Y + 4.95, 0)))
	a._put(keys["white"], a._sphere(0.3), at + Vector3(0, GROUND_Y + 5.6, 0))
	for k in 4:
		var p := a._at(at, hf, hs, Vector3(-1.8 + k * 1.2, 0.5, 0.4 * (k % 2)))
		for n in 3:
			var ang := TAU * n / 3.0
			a._put(keys["steel"], a._cyl(0.04, 0.04, 1.1, 4), p + Vector3(cos(ang) * 0.3, 0.55, sin(ang) * 0.3))
		a._put(keys["pan"], a._cyl(0.55, 0.55, 0.45, 14), p + Vector3(0, 1.3, 0), yaw, Vector3.ONE, Vector3(-0.35, 0, 0))
		a._put(keys["steel"], a._cyl(0.5, 0.5, 0.06, 14), p + Vector3(0, 1.56, 0) + hf * 0.08, yaw, Vector3.ONE, Vector3(-0.35, 0, 0))


## A hibiscus bush: a round green shrub dotted with big red and pink flowers.
static func hibiscus_bush(a: Arena3D, at: Vector3, s: float, leaf: String, blooms: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 3:
		var off := Vector3(cos(k * 2.1) * 0.6, 0.0, sin(k * 2.1) * 0.6) * s
		a._put(leaf, ball(), base + off + Vector3(0, 0.9 * s, 0), 0.0, Vector3(1.1, 0.9, 1.1) * s)
	for k in 8:
		var ang := TAU * k / 8.0 + 0.3
		a._put(blooms[k % blooms.size()], a._bead(0.26 * s), base + Vector3(cos(ang) * 1.05, 1.0 + (k % 3) * 0.3, sin(ang) * 1.05) * s, 0.0, Vector3(1.0, 0.55, 1.0))


# --- Pastel Bay (Caribbean) -----------------------------------------------------------------------

static func _pastel_bay(a: Arena3D) -> void:
	# A palm beach on a turquoise bay: pastel gingerbread houses with porches, fretwork and shutters
	# on the sides, a bandstand of steel pans under a striped canopy, hibiscus in bloom, a fruit stall,
	# bright fishing boats drawn up on the sand, and a green volcanic island out in the bay.
	var keys := {"footing": a._toon("pb_footing", Color("d8d0c0"), 0.05), "roof": a._toon("pb_roof", Color("d8503a"), 0.06),
		"deck": a._toon("pb_deck", Color("c8a070"), 0.04), "white": a._toon("pb_white", Color("fbfaf6"), 0.03), "door": a._toon("pb_door", Color("2a8aa0"), 0.03),
		"glass": a._toon("pb_glass", Color("2a3a48"), 0.0), "slat": a._toon("pb_slat", Color("1a4a40"), 0.0),
		"steel": a._toon("pb_steel", Color("c8ccd6"), 0.04), "pan": a._toon("pb_pan", Color("f0604a"), 0.05),
		"canopy_a": a._toon("pb_canopy_a", Color("f8c830"), 0.04), "canopy_b": a._toon("pb_canopy_b", Color("18a8b0"), 0.04)}
	var walls := [a._toon("pb_pink", Color("f8b0c0"), 0.06), a._toon("pb_mint", Color("a8e0c8"), 0.06), a._toon("pb_lemon", Color("f8e090"), 0.06),
		a._toon("pb_lilac", Color("c8b0e8"), 0.06), a._toon("pb_sky", Color("a8d4f0"), 0.06), a._toon("pb_peach", Color("f8c8a0"), 0.06)]
	var shutters := [a._toon("pb_sh_teal", Color("18a8b0"), 0.03), a._toon("pb_sh_green", Color("2a9a5a"), 0.03), a._toon("pb_sh_blue", Color("2a6ac8"), 0.03),
		a._toon("pb_sh_coral", Color("f0604a"), 0.03)]
	var n := 0
	for at in a._ring(11, 21.0, 24.0):
		if a._in_front(at) or at.z < -12.0:
			continue
		gingerbread_house(a, at, atan2(at.x, at.z), a._rng.randf_range(5.6, 6.8), keys, walls[n % walls.size()], shutters[n % shutters.size()])
		n += 1
	# The bay: turquoise shallows, deeper blue beyond, a line of surf on the sand.
	a._put(a._toon("pb_shallow", Color("4ad0d0"), 0.0), a._box(Vector3(240.0, 0.08, 14.0)), Vector3(0, GROUND_Y + 0.04, -26.0))
	a._put(a._toon("pb_sea", Color("1a8ac0"), 0.0), a._box(Vector3(240.0, 0.07, 120.0)), Vector3(0, GROUND_Y + 0.025, -92.0))
	var surf := a._toon("pb_surf", Color("f4fcff"), 0.0)
	for k in 30:
		var x := -60.0 + k * 4.0 + a._rng.randf_range(-1.0, 1.0)
		a._put(surf, a._box(Vector3(3.4, 0.1, 0.5)), Vector3(x, GROUND_Y + 0.06, -19.2 + sin(x * 0.3) * 0.4), a._rng.randf_range(-0.15, 0.15))
	# Palms along the beach and round the houses.
	var trunk := a._toon("pb_trunk", Color("a8805a"), 0.04)
	var frond := a._toon("pb_frond", Color("3a9a4a"), 0.04)
	var nut := a._toon("pb_nut", Color("6a4a2a"), 0.03)
	for at: Vector3 in [Vector3(-11.0, 0, -16.0), Vector3(-17.5, 0, -14.0), Vector3(11.5, 0, -16.5), Vector3(18.0, 0, -15.0), Vector3(-26.0, 0, -10.0), Vector3(27.0, 0, -11.0),
			Vector3(-4.5, 0, -18.0), Vector3(30.0, 0, 6.0), Vector3(-31.0, 0, 8.0)]:
		a._palm(at, a._rng.randf_range(6.0, 7.5), trunk, frond, nut)
	# A bandstand of steel pans, hibiscus bushes and a fruit stall.
	pan_stage(a, Vector3(17.0, 0, -7.0), atan2(17.0, -7.0), keys)
	var leaf := a._toon("pb_leaf", Color("2a8a3a"), 0.05)
	var blooms := [a._toon("pb_hibiscus_red", Color("e82a3a"), 0.03), a._toon("pb_hibiscus_pink", Color("ff6aa0"), 0.03), a._toon("pb_hibiscus_yellow", Color("ffd23f"), 0.03)]
	for at: Vector3 in [Vector3(-14.5, 0, -2.0), Vector3(-15.5, 0, -9.5), Vector3(19.5, 0, 2.0), Vector3(5.5, 0, -13.5), Vector3(-10.0, 0, -13.0)]:
		hibiscus_bush(a, at, 1.2, leaf, blooms)
	var stall := Vector3(-16.0, 0, -6.0)
	var syaw := atan2(stall.x, stall.z)
	var hf := Vector3(-sin(syaw), 0, -cos(syaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	a._put(keys["deck"], a._box(Vector3(3.6, 1.0, 1.6)), a._at(stall, hf, hs, Vector3(0, 0.5, 0)), syaw)
	for k in 6:
		a._put(keys["canopy_a"] if k % 2 == 0 else keys["canopy_b"], a._box(Vector3(0.62, 0.08, 2.2)), a._at(stall, hf, hs, Vector3(-1.55 + k * 0.62, 2.7, 0.2)), syaw, Vector3.ONE, Vector3(-0.2, 0, 0))
	for side: float in [-1.0, 1.0]:
		a._put(keys["deck"], a._cyl(0.08, 0.08, 2.6, 5), a._at(stall, hf, hs, Vector3(side * 1.7, 1.3, 0.9)))
	var fruit := [a._toon("pb_banana", Color("f8d040"), 0.03), a._toon("pb_mango", Color("f8902a"), 0.03), a._toon("pb_lime", Color("8ac040"), 0.03), a._toon("pb_papaya", Color("f86a3a"), 0.03)]
	for k in 8:
		a._put(fruit[k % fruit.size()], a._bead(0.28), a._at(stall, hf, hs, Vector3(-1.4 + (k % 4) * 0.9, 1.2 + (k / 4) * 0.25, 0.3 - (k / 4) * 0.4)))
	# Fishing boats drawn up on the sand.
	var hulls := [a._toon("pb_hull_teal", Color("18a8b0"), 0.05), a._toon("pb_hull_yellow", Color("f8c830"), 0.05), a._toon("pb_hull_coral", Color("f0604a"), 0.05)]
	var boats := [[Vector3(-6.5, 0, -16.8), 0.5], [Vector3(2.0, 0, -17.6), -0.3], [Vector3(8.0, 0, -16.6), 0.2]]
	for k in boats.size():
		port_boat(a, boats[k][0], boats[k][1], 0.8, hulls[k], keys["white"], hulls[(k + 1) % hulls.size()], keys["deck"])
	# A green volcanic island out in the bay.
	var isle := Vector3(-36.0, 0, -88.0)
	a._put(a._toon("pb_isle", Color("3a8a4a"), 0.0), a._cyl(4.0, 26.0, 18.0, 12), isle + Vector3(0, GROUND_Y + 9.0, 0))
	a._put(a._toon("pb_isle_top", Color("4a9a54"), 0.0), ball(), isle + Vector3(0, GROUND_Y + 17.0, 0), 0.0, Vector3(5.0, 2.6, 5.0))
	a._put(a._toon("pb_isle_sand", Color("f4e0b0"), 0.0), a._cyl(27.0, 28.0, 0.3, 12), isle + Vector3(0, GROUND_Y + 0.15, 0))
	far_hills(a, [a._toon("pb_far_a", Color("6aa8a0"), 0.0), a._toon("pb_far_b", Color("7ab4b0"), 0.0)], 6, 150.0, 165.0, 6.0, 10.0, true)


## A raised timber homestead facing along `yaw`: weatherboard walls up on stumps with lattice between
## them, a corrugated iron hip roof, a deep verandah with white posts and rails all along the front,
## and steps up to it.
static func homestead(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 9.0
	var d := 6.0
	var front := d * 0.5
	var lift := 1.4
	var h := 3.0
	for k in 5:
		for side: float in [-1.0, 1.0]:
			a._put(keys["stump"], a._box(Vector3(0.3, lift, 0.3)), a._at(at, hf, hs, Vector3(-w * 0.5 + 0.3 + k * (w - 0.6) / 4.0, lift * 0.5, side * (front - 0.3))), yaw)
	a._put(keys["lattice"], a._box(Vector3(w - 0.4, lift - 0.2, d - 0.4)), at + Vector3(0, GROUND_Y + lift * 0.5, 0), yaw)
	a._put(keys["wall"], a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + lift + h * 0.5, 0), yaw)
	a._put(keys["roof"], roof(w * 0.5 + 0.4, front + 2.6, [[0.8, 0.9], [front + 2.6, 2.2]]), at + hf * 1.1 + Vector3(0, GROUND_Y + lift + h, 0), yaw)
	# The verandah: a deck on the stumps, white posts and a rail, and steps down.
	a._put(keys["deck"], a._box(Vector3(w, 0.2, 2.2)), a._at(at, hf, hs, Vector3(0, lift - 0.1, front + 1.1)), yaw)
	for k in 6:
		var x := -w * 0.5 + 0.15 + k * (w - 0.3) / 5.0
		a._put(keys["white"], a._box(Vector3(0.16, h, 0.16)), a._at(at, hf, hs, Vector3(x, lift + h * 0.5, front + 2.05)), yaw)
		a._put(keys["stump"], a._box(Vector3(0.26, lift, 0.26)), a._at(at, hf, hs, Vector3(x, lift * 0.5, front + 2.05)), yaw)
	a._put(keys["white"], a._box(Vector3(w, 0.12, 0.1)), a._at(at, hf, hs, Vector3(0, lift + 0.9, front + 2.08)), yaw)
	for k in 18:
		var x := -w * 0.5 + 0.3 + k * (w - 0.6) / 17.0
		if absf(x) < 0.8:
			continue
		a._put(keys["white"], a._box(Vector3(0.07, 0.8, 0.07)), a._at(at, hf, hs, Vector3(x, lift + 0.45, front + 2.08)), yaw)
	for k in 4:
		a._put(keys["deck"], a._box(Vector3(1.4, 0.16, 0.45)), a._at(at, hf, hs, Vector3(0, 0.2 + k * 0.33, front + 2.3 + (3 - k) * 0.42)), yaw)
	a._put(keys["door"], a._box(Vector3(1.0, 2.1, 0.12)), a._at(at, hf, hs, Vector3(0, lift + 1.05, front + 0.04)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["glass"], a._box(Vector3(1.2, 1.4, 0.1)), a._at(at, hf, hs, Vector3(side * w * 0.28, lift + 1.6, front + 0.03)), yaw)
		for k in 5:
			a._put(keys["white"], a._box(Vector3(1.24, 0.07, 0.14)), a._at(at, hf, hs, Vector3(side * w * 0.28, lift + 1.0 + k * 0.3, front + 0.05)), yaw)


## A gum tree: a pale, smooth trunk forking into crooked limbs and loose clumps of grey-green leaves.
static func gum_tree(a: Arena3D, at: Vector3, s: float, bark: String, leaves: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var top := base + Vector3(a._rng.randf_range(-0.4, 0.4), 3.4, a._rng.randf_range(-0.4, 0.4)) * s
	a._put(bark, a._tube([base, base + Vector3(0, 1.8, 0) * s, top], 0.35 * s, 6, 0.55), Vector3.ZERO)
	for k in 3:
		var ang := TAU * k / 3.0 + a._rng.randf()
		var tip := top + Vector3(cos(ang) * 1.7, a._rng.randf_range(0.8, 1.6), sin(ang) * 1.7) * s
		a._put(bark, a._tube([top, top + (tip - top) * 0.5 + Vector3(0, 0.3, 0) * s, tip], 0.18 * s, 5, 0.5), Vector3.ZERO)
		a._put(leaves[k % leaves.size()], ball(), tip + Vector3(0, 0.3, 0) * s, a._rng.randf() * TAU, Vector3(1.5, 0.75, 1.3) * s)
		a._put(leaves[(k + 1) % leaves.size()], ball(), tip + Vector3(0.6, -0.1, 0.3) * s, a._rng.randf() * TAU, Vector3(0.9, 0.5, 0.8) * s)


## A kangaroo sitting up on its big feet and tail, facing `yaw`, ears up.
static func field_kangaroo(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for side: float in [-1.0, 1.0]:
		a._put(keys["fur"], a._box(Vector3(0.18, 0.12, 0.8) * s), base + turn * Vector3(side * 0.2, 0.06, 0.15) * s, yaw)
	a._put(keys["fur"], a._bead(0.42 * s), base + turn * Vector3(0, 0.55, -0.05) * s, yaw, Vector3(0.9, 0.9, 1.0))
	a._put(keys["fur"], a._cyl(0.22 * s, 0.34 * s, 1.0 * s, 6), base + turn * Vector3(0, 1.15, 0.05) * s, yaw, Vector3.ONE, Vector3(0.15, 0, 0))
	a._put(keys["belly"], a._bead(0.22 * s), base + turn * Vector3(0, 0.95, 0.28) * s, yaw, Vector3(0.9, 1.3, 0.6))
	a._put(keys["fur"], a._bead(0.2 * s), base + turn * Vector3(0, 1.85, 0.2) * s, yaw, Vector3(0.85, 0.9, 1.3))
	a._put(keys["fur"], a._cyl(0.06 * s, 0.11 * s, 0.4 * s, 4), base + turn * Vector3(0, 1.82, 0.5) * s, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for side: float in [-1.0, 1.0]:
		a._put(keys["fur"], a._cyl(0.0, 0.1 * s, 0.38 * s, 4), base + turn * Vector3(side * 0.1, 2.15, 0.12) * s, yaw, Vector3(1.0, 1.0, 0.5), Vector3(0, 0, side * 0.2))
	a._put(keys["fur"], a._tube([base + turn * Vector3(0, 0.45, -0.35) * s, base + turn * Vector3(0, 0.15, -0.9) * s, base + turn * Vector3(0, 0.08, -1.4) * s], 0.13 * s, 5, 0.4), Vector3.ZERO)


## A termite mound: a tall lumpy spire of red earth.
static func termite_mound(a: Arena3D, at: Vector3, h: float, earth: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(earth, a._cyl(0.25 * h * 0.3, 0.55 * h * 0.3, h, 7), base + Vector3(0, h * 0.5, 0), a._rng.randf() * TAU)
	for k in 3:
		var ang := TAU * k / 3.0 + a._rng.randf()
		var hh := h * a._rng.randf_range(0.4, 0.7)
		a._put(earth, a._cyl(0.08 * h, 0.16 * h, hh, 6), base + Vector3(cos(ang), 0, sin(ang)) * h * 0.14 + Vector3(0, hh * 0.5, 0), ang)


## A clump of spinifex: a low dome of spiky gold-green grass.
static func spinifex(a: Arena3D, at: Vector3, s: float, grass: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 7:
		var ang := TAU * k / 7.0
		a._put(grass, a._cyl(0.0, 0.16 * s, 0.9 * s, 4), base + Vector3(cos(ang) * 0.35, 0.35, sin(ang) * 0.35) * s, 0.0, Vector3.ONE, Vector3(sin(ang) * 0.6, 0, -cos(ang) * 0.6))
	a._put(grass, ball(), base + Vector3(0, 0.15, 0) * s, 0.0, Vector3(0.6, 0.3, 0.6) * s)


# --- Outback Station (Australia) ------------------------------------------------------------------

static func _outback_station(a: Arena3D) -> void:
	# A homestead in the red-dust outback: a timber house up on stumps with a wide verandah and a
	# corrugated iron roof, a windmill pump and a water tank, gum trees, kangaroos sitting up,
	# termite mounds and spinifex, a wire fence on the dusty track, and a long flat-topped range of
	# red rock on the horizon.
	var keys := {"stump": a._toon("os_stump", Color("6a5040"), 0.03), "lattice": a._toon("os_lattice", Color("4a3a30"), 0.0),
		"wall": a._toon("os_wall", Color("f4ead8"), 0.06), "roof": a._toon("os_roof", Color("a8b0b4"), 0.06), "rib": a._toon("os_rib", Color("8a9094"), 0.0),
		"deck": a._toon("os_deck", Color("a8805a"), 0.04), "white": a._toon("os_white", Color("fbfaf6"), 0.03), "door": a._toon("os_door", Color("3a7a5a"), 0.03),
		"glass": a._toon("os_glass", Color("2a3038"), 0.0)}
	homestead(a, Vector3(-17.0, 0, -20.0), atan2(-17.0, -20.0), keys)
	# The windmill pump and a corrugated water tank on a stand.
	windpump(a, Vector3(17.0, 0, -22.0), -0.5, a._toon("os_steel", Color("9aa0a8"), 0.04), a._toon("os_blades", Color("e8e4dc"), 0.03), a._toon("os_tank", Color("a8b0b4"), 0.05))
	var tank := Vector3(23.0, 0, -15.0)
	for k in 4:
		var ang := PI / 4.0 + k * PI / 2.0
		a._put(keys["stump"], a._box(Vector3(0.3, 2.0, 0.3)), tank + Vector3(cos(ang) * 1.5, GROUND_Y + 1.0, sin(ang) * 1.5))
	a._put(keys["roof"], a._cyl(2.1, 2.1, 2.6, 16), tank + Vector3(0, GROUND_Y + 3.3, 0))
	for k in 6:
		a._put(keys["rib"], a._cyl(2.14, 2.14, 0.08, 16), tank + Vector3(0, GROUND_Y + 2.2 + k * 0.42, 0))
	a._put(keys["roof"], a._cyl(0.0, 2.25, 0.6, 16), tank + Vector3(0, GROUND_Y + 4.9, 0))
	# Gum trees, kangaroos, termite mounds and spinifex.
	var bark := a._toon("os_bark", Color("e8e0d0"), 0.04)
	var leaves := [a._toon("os_gum_a", Color("7a9a7a"), 0.05), a._toon("os_gum_b", Color("8aa888"), 0.05), a._toon("os_gum_c", Color("6a8a6a"), 0.05)]
	for at: Vector3 in [Vector3(-26.0, 0, -6.0), Vector3(-9.0, 0, -24.0), Vector3(9.0, 0, -18.0), Vector3(27.0, 0, -4.0), Vector3(-30.0, 0, 10.0), Vector3(31.0, 0, 12.0), Vector3(-2.0, 0, -32.0)]:
		gum_tree(a, at, a._rng.randf_range(1.2, 1.5), bark, leaves)
	var roo := {"fur": a._toon("os_roo", Color("b87a52"), 0.04), "belly": a._toon("os_roo_belly", Color("f0dcc0"), 0.03)}
	for spot: Array in [[Vector3(-15.0, 0, -9.0), 0.8], [Vector3(-12.5, 0, -11.5), 1.4], [Vector3(14.5, 0, -11.0), -0.9], [Vector3(4.0, 0, -18.5), 0.3], [Vector3(-4.0, 0, -19.5), -0.4],
			[Vector3(22.0, 0, 2.0), -1.6]]:
		var at: Vector3 = spot[0]
		field_kangaroo(a, at, spot[1], a._rng.randf_range(1.0, 1.25), roo)
	var earth := [a._toon("os_mound_a", Color("c8643a"), 0.05), a._toon("os_mound_b", Color("b85a34"), 0.05)]
	for k in 8:
		var at := Vector3(a._rng.randf_range(-40.0, 40.0), 0, a._rng.randf_range(-48.0, -26.0))
		if absf(at.x) < 8.0:
			continue
		termite_mound(a, at, a._rng.randf_range(2.5, 4.5), earth[k % 2])
	var grass := a._toon("os_spinifex", Color("c8b860"), 0.03)
	for at in a._ring(26, 14.0, 34.0):
		if a._in_front(at) or not a._off_tables(at, 1.5):
			continue
		spinifex(a, at, a._rng.randf_range(1.0, 1.6), grass)
	# A wire fence along the track.
	var post := a._toon("os_post", Color("7a5a40"), 0.03)
	var wire := a._toon("os_wire", Color("4a4448"), 0.0)
	for k in 15:
		a._put(post, a._cyl(0.08, 0.1, 1.3, 5), Vector3(-36.0 + k * 5.0, GROUND_Y + 0.65, -29.0 + sin(k * 0.7) * 0.4))
	for y: float in [0.6, 1.1]:
		a._put(wire, a._box(Vector3(72.0, 0.04, 0.04)), Vector3(-1.0, GROUND_Y + y, -29.0))
	# The range: long flat-topped mesas of red rock along the horizon.
	var rock := [a._toon("os_range_a", Color("b85a3a"), 0.0), a._toon("os_range_b", Color("c8704a"), 0.0), a._toon("os_range_c", Color("a85034"), 0.0)]
	for k in 9:
		var x := -110.0 + k * 27.0 + a._rng.randf_range(-6.0, 6.0)
		var h := a._rng.randf_range(6.0, 10.0)
		var w := a._rng.randf_range(18.0, 30.0)
		a._put(rock[k % rock.size()], a._cyl(w * 0.42, w * 0.5, h, 9), Vector3(x, GROUND_Y + h * 0.5, -120.0 - a._rng.randf_range(0.0, 15.0)), a._rng.randf() * TAU, Vector3(1.0, 1.0, 0.45))
	far_hills(a, [a._toon("os_far_a", Color("d89a6a"), 0.0), a._toon("os_far_b", Color("c88a60"), 0.0)], 8, 75.0, 90.0, 3.0, 5.0, true)


## A tree fern: a shaggy dark trunk under a crown of long fronds arching out and down.
static func tree_fern(a: Arena3D, at: Vector3, h: float, trunk: String, fronds: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var top := base + Vector3(a._rng.randf_range(-0.3, 0.3), h, a._rng.randf_range(-0.3, 0.3))
	a._put(trunk, a._tube([base, base + Vector3(0, h * 0.5, 0), top], 0.34, 6, 0.8), Vector3.ZERO)
	var outline := PackedVector2Array()
	for k in 7:
		var t := k / 6.0
		outline.append(Vector2(t * 3.2, (0.44 if k % 2 == 1 else 0.16) * sin(t * PI) + 0.06))
	for k in 7:
		var t := 1.0 - k / 6.0
		outline.append(Vector2(t * 3.2, -(0.44 if k % 2 == 1 else 0.16) * sin(t * PI) - 0.06))
	var frond := a._slab(outline, 0.06, 0.015)
	for k in 11:
		var yaw := TAU * k / 11.0 + a._rng.randf() * 0.2
		var lift := 0.15 if k % 2 == 0 else -0.25
		var outer := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lift) * Basis(Vector3.RIGHT, PI / 2.0)
		a._append(fronds[k % fronds.size()], frond, Transform3D(outer * Basis.from_scale(Vector3(0.5, 1.0, 1.0)), top + Vector3(0, 0.15, 0)))
		var mid := top + Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lift) * Vector3(1.6, 0.0, 0.0) + Vector3(0, 0.15, 0)
		a._append(fronds[(k + 1) % fronds.size()], frond, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lift - 0.7) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.55, 0.9, 1.0)), mid))
	a._put(trunk, ball(), top + Vector3(0, 0.1, 0), 0.0, Vector3(0.5, 0.3, 0.5))


## A pohutukawa: a broad, gnarled tree of dark leaves dotted with crimson blossom.
static func pohutukawa(a: Arena3D, at: Vector3, s: float, bark: String, leaf: String, bloom: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 3:
		var ang := TAU * k / 3.0 + a._rng.randf()
		var tip := base + Vector3(cos(ang) * 1.6, 2.6, sin(ang) * 1.6) * s
		a._put(bark, a._tube([base, base + Vector3(cos(ang) * 0.4, 1.0, sin(ang) * 0.4) * s, tip], 0.26 * s, 5, 0.6), Vector3.ZERO)
		a._put(leaf, ball(), tip + Vector3(0, 0.5, 0) * s, 0.0, Vector3(1.9, 1.0, 1.7) * s)
	a._put(leaf, ball(), base + Vector3(0, 3.5, 0) * s, 0.0, Vector3(2.2, 1.1, 2.0) * s)
	for k in 16:
		var ang := TAU * k / 16.0
		a._put(bloom, a._bead(0.28 * s), base + Vector3(cos(ang) * 2.1, 3.0 + (k % 3) * 0.5, sin(ang) * 2.0) * s)


## A hot pool: milky turquoise water ringed with white sinter and an orange stain.
static func hot_pool(a: Arena3D, at: Vector3, r: float, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["stain"], a._cyl(r * 1.35, r * 1.45, 0.06, 18), base + Vector3(0.3, 0.03, 0.2))
	a._put(keys["sinter"], a._cyl(r * 1.12, r * 1.2, 0.2, 18), base + Vector3(0, 0.1, 0))
	a._put(keys["pool"], a._cyl(r, r, 0.08, 18), base + Vector3(0, 0.18, 0))
	a._put(keys["pool_hi"], a._cyl(r * 0.45, r * 0.45, 0.02, 14), base + Vector3(-r * 0.2, 0.225, -r * 0.15))


## A geyser: a stepped mound of sinter with a jet of water shooting up and spray at its top.
static func geyser(a: Arena3D, at: Vector3, h: float, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 4:
		var r := 3.0 - k * 0.65
		a._put(keys["sinter"] if k % 2 == 0 else keys["stain"], a._cyl(r - 0.25, r, 0.5, 14), base + Vector3(0, 0.25 + k * 0.5, 0))
	a._put(keys["jet_hi"], a._cyl(0.9, 0.55, h, 12), base + Vector3(0, 2.0 + h * 0.5, 0))
	a._put(keys["jet"], a._cyl(0.55, 0.3, h * 0.95, 10), base + Vector3(0.1, 2.0 + h * 0.48, 0.15))
	# The plume: a bushy crown of spray, and droplets arcing down round it.
	for k in 12:
		var ang := TAU * k / 12.0
		var r := 0.8 + (k % 3) * 0.45
		a._put(keys["jet"] if k % 2 == 0 else keys["jet_hi"], a._bead(0.75 - (k % 3) * 0.12), base + Vector3(cos(ang) * r, 2.0 + h + 0.3 - (k % 3) * 0.7, sin(ang) * r))
	for k in 16:
		var ang := TAU * k / 16.0 + 0.2
		var drop := 1.2 + (k % 4) * 0.9
		a._put(keys["jet_hi"], a._bead(0.22), base + Vector3(cos(ang) * (1.6 + drop * 0.35), 2.0 + h - drop, sin(ang) * (1.6 + drop * 0.35)))
	# Steam drifting round the mound.
	for k in 7:
		var ang := TAU * k / 7.0 + 0.5
		a._put(keys["steam"], a._bead(0.9 + (k % 3) * 0.3), base + Vector3(cos(ang) * 2.6, 2.4 + (k % 3) * 0.8, sin(ang) * 2.2), 0.0, Vector3(1.4, 0.8, 1.4))


# --- Geyser Valley (New Zealand) ------------------------------------------------------------------

static func _geyser_valley(a: Arena3D) -> void:
	# A geothermal valley: hot pools of milky turquoise ringed with white sinter and orange stains,
	# bubbling mud, a geyser shooting up from its stepped mound, a boardwalk winding between them,
	# tree ferns and crimson-flowering pohutukawa, green hills with a few sheep, and snowy peaks.
	var keys := {"sinter": a._toon("gv_sinter", Color("f2ece0"), 0.05), "stain": a._toon("gv_stain", Color("e8a048"), 0.04),
		"pool": a._toon("gv_pool", Color("4ac0c8"), 0.0), "pool_hi": a._toon("gv_pool_hi", Color("a8e8e4"), 0.0),
		"mud": a._toon("gv_mud", Color("8a7a6a"), 0.03), "mud_hi": a._toon("gv_mud_hi", Color("a8988a"), 0.0),
		"jet": a._toon("gv_jet", Color("f4fbff"), 0.04), "jet_hi": a._toon("gv_jet_hi", Color("a8dcf0"), 0.03), "steam": a._toon("gv_steam", Color("e8eef0"), 0.0),
		"wood": a._toon("gv_wood", Color("8a6a4a"), 0.04)}
	for spot: Array in [[Vector3(-14.0, 0, -16.0), 2.4], [Vector3(-7.5, 0, -20.0), 1.8], [Vector3(9.0, 0, -14.5), 2.4], [Vector3(16.0, 0, -12.5), 1.6],
			[Vector3(-19.0, 0, -8.0), 1.7], [Vector3(3.0, 0, -24.0), 2.0], [Vector3(20.5, 0, -22.0), 2.2]]:
		hot_pool(a, spot[0], spot[1], keys)
	# Bubbling mud pots: grey mud with rings of bubbles.
	for at: Vector3 in [Vector3(-2.0, 0, -18.0), Vector3(14.5, 0, -6.0), Vector3(-15.5, 0, 0.5)]:
		a._put(keys["mud"], a._cyl(1.6, 1.7, 0.18, 14), at + Vector3(0, GROUND_Y + 0.09, 0))
		for k in 6:
			var ang := TAU * k / 6.0
			a._put(keys["mud_hi"], a._torus(0.12, 0.24, 10), at + Vector3(cos(ang) * 0.8, GROUND_Y + 0.2, sin(ang) * 0.7))
		a._put(keys["mud_hi"], a._bead(0.3), at + Vector3(0.2, GROUND_Y + 0.25, -0.1), 0.0, Vector3(1.0, 0.55, 1.0))
	geyser(a, Vector3(0.0, 0, -32.0), 7.0, keys)
	# A boardwalk winding between the pools, with rails.
	var path := [Vector3(-26.0, 0, -4.0), Vector3(-18.0, 0, -12.0), Vector3(-10.5, 0, -14.5), Vector3(-4.0, 0, -22.0), Vector3(6.0, 0, -21.5), Vector3(14.0, 0, -15.5), Vector3(24.0, 0, -15.0)]
	for k in path.size() - 1:
		var p0: Vector3 = path[k]
		var p1: Vector3 = path[k + 1]
		var mid := (p0 + p1) * 0.5
		var yaw := atan2(p1.x - p0.x, p1.z - p0.z)
		var length := p0.distance_to(p1)
		a._put(keys["wood"], a._box(Vector3(1.6, 0.18, length + 0.4)), mid + Vector3(0, GROUND_Y + 0.35, 0), yaw)
		for side: float in [-1.0, 1.0]:
			var off := Vector3(cos(yaw), 0, -sin(yaw)) * side * 0.75
			a._put(keys["wood"], a._box(Vector3(0.08, 0.08, length + 0.3)), mid + off + Vector3(0, GROUND_Y + 1.15, 0), yaw)
			for n in int(length / 1.6) + 1:
				var t := float(n) / maxf(1.0, floorf(length / 1.6))
				a._put(keys["wood"], a._box(Vector3(0.1, 0.9, 0.1)), p0.lerp(p1, t) + off + Vector3(0, GROUND_Y + 0.75, 0), yaw)
	# Tree ferns and pohutukawa round the valley.
	var trunk := a._toon("gv_fern_trunk", Color("4a3424"), 0.04)
	var fronds := [a._toon("gv_frond_a", Color("4a9a3a"), 0.03), a._toon("gv_frond_b", Color("5aaa44"), 0.03), a._toon("gv_frond_c", Color("3a8a34"), 0.03)]
	for at: Vector3 in [Vector3(-23.0, 0, -13.0), Vector3(-27.0, 0, 3.0), Vector3(24.0, 0, -6.0), Vector3(27.0, 0, 6.0), Vector3(-10.0, 0, -27.0), Vector3(12.0, 0, -27.0),
			Vector3(31.0, 0, -16.0)]:
		tree_fern(a, at, a._rng.randf_range(3.8, 5.0), trunk, fronds)
	var bark := a._toon("gv_bark", Color("6a5a4a"), 0.04)
	var leaf := a._toon("gv_pohutukawa", Color("2f6a3a"), 0.05)
	var bloom := a._toon("gv_bloom", Color("d81e2e"), 0.02)
	for at: Vector3 in [Vector3(-22.0, 0, 13.0), Vector3(23.0, 0, 14.0), Vector3(-34.0, 0, -6.0), Vector3(34.0, 0, -2.0)]:
		pohutukawa(a, at, a._rng.randf_range(1.2, 1.4), bark, leaf, bloom)
	# Green hills with a few sheep, and snowy peaks beyond.
	var hills := [a._toon("gv_hill_a", Color("5aa848"), 0.0), a._toon("gv_hill_b", Color("6ab854"), 0.0), a._toon("gv_hill_c", Color("4a9a40"), 0.0)]
	for k in 8:
		var x := -80.0 + k * 22.0 + a._rng.randf_range(-5.0, 5.0)
		a._put(hills[k % hills.size()], ball(), Vector3(x, GROUND_Y - 5.0, -58.0 - a._rng.randf_range(0.0, 12.0)), 0.0, Vector3(18.0, 11.0, 13.0))
	var sheep := {"wool": a._toon("gv_wool", Color("f6f2e6"), 0.04), "face": a._toon("gv_face", Color("f0e6d6"), 0.03), "mark": a._toon("gv_mark", Color("f6f2e6"), 0.0)}
	for k in 7:
		var at := Vector3(a._rng.randf_range(-45.0, 45.0), 0, a._rng.randf_range(-48.0, -40.0))
		if absf(at.x) < 8.0:
			continue
		field_sheep(a, at, a._rng.randf() * TAU, 1.3, sheep)
	var rock := [a._toon("gv_rock_a", Color("7a7a88"), 0.0), a._toon("gv_rock_b", Color("8a8a96"), 0.0)]
	var snow := a._toon("gv_snow", Color("fbfcff"), 0.0)
	for k in 8:
		var at := Vector3(-80.0 + k * 22.0 + a._rng.randf_range(-5.0, 5.0), 0, -100.0 - a._rng.randf_range(0.0, 12.0))
		snowy_peak(a, at, a._rng.randf_range(22.0, 30.0), a._rng.randf_range(11.0, 15.0), rock[k % 2], snow)


## An overwater hut: a thatched hut up on stilts over the lagoon, a little deck in front and a
## ladder down to the water, facing along `yaw`.
static func overwater_hut(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var lift := 1.4
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			a._put(keys["pole"], a._cyl(0.14, 0.16, lift + 0.4, 5), a._at(at, hf, hs, Vector3(sx * 1.6, lift * 0.5, sz * 1.6)))
	a._put(keys["deck"], a._box(Vector3(4.0, 0.2, 4.6)), a._at(at, hf, hs, Vector3(0, lift, 0.3)), yaw)
	a._put(keys["wall"], a._box(Vector3(3.2, 1.9, 3.0)), a._at(at, hf, hs, Vector3(0, lift + 1.05, -0.2)), yaw)
	a._put(keys["thatch"], roof(2.3, 2.1, [[0.5, 0.7], [2.1, 2.6]]), a._at(at, hf, hs, Vector3(0, lift + 1.95, -0.2)), yaw)
	a._put(keys["thatch_dark"], a._cyl(0.0, 0.35, 0.6, 6), a._at(at, hf, hs, Vector3(0, lift + 4.7, -0.2)))
	a._put(keys["door"], a._box(Vector3(0.9, 1.4, 0.12)), a._at(at, hf, hs, Vector3(0, lift + 0.8, 1.32)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["door"], a._box(Vector3(0.7, 0.6, 0.12)), a._at(at, hf, hs, Vector3(side * 1.0, lift + 1.3, 1.32)), yaw)
	for k in 6:
		a._put(keys["pole"], a._cyl(0.05, 0.05, 0.8, 4), a._at(at, hf, hs, Vector3(-1.9 + k * 0.76, lift + 0.5, 2.55)))
	a._put(keys["pole"], a._box(Vector3(4.0, 0.08, 0.08)), a._at(at, hf, hs, Vector3(0, lift + 0.9, 2.55)), yaw)


## An outrigger canoe facing along `yaw`: a slim hull with an outrigger float on two booms.
static func outrigger(a: Arena3D, at: Vector3, yaw: float, s: float, hull: String, wood: String) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(hull, a._lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.4, 0.04), Vector2(0.48, 0.5), Vector2(0.0, 0.5)]), 10), base, yaw, Vector3(1.0, 1.0, 6.0) * s)
	a._put(wood, a._cyl(0.36, 0.36, 0.06, 10), base + Vector3(0, 0.5 * s, 0), yaw, Vector3(1.0, 1.0, 6.4) * s)
	for z: float in [-1.0, 1.0]:
		a._put(wood, a._box(Vector3(3.0, 0.1, 0.12) * s), base + turn * Vector3(1.3, 0.55, z) * s, yaw)
	a._put(wood, a._capsule(0.18 * s, 3.6 * s), base + turn * Vector3(2.7, 0.18, 0) * s, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))


## A beach fale: an open-sided house on a raised platform, a big oval thatched roof on posts.
static func beach_fale(a: Arena3D, at: Vector3, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["stone"], a._cyl(4.2, 4.4, 0.5, 18), base + Vector3(0, 0.25, 0), 0.0, Vector3(1.0, 1.0, 0.7))
	for k in 10:
		var ang := TAU * k / 10.0
		a._put(keys["pole"], a._cyl(0.14, 0.16, 2.6, 5), base + Vector3(cos(ang) * 3.7, 1.8, sin(ang) * 3.7 * 0.7))
	a._put(keys["thatch"], a._cyl(1.2, 4.9, 2.6, 18), base + Vector3(0, 4.3, 0), 0.0, Vector3(1.0, 1.0, 0.72))
	a._put(keys["thatch_dark"], a._cyl(0.0, 1.3, 1.0, 18), base + Vector3(0, 6.1, 0), 0.0, Vector3(1.0, 1.0, 0.72))
	a._put(keys["mat"], a._cyl(3.4, 3.4, 0.06, 16), base + Vector3(0, 0.53, 0), 0.0, Vector3(1.0, 1.0, 0.65))


# --- Island Lagoon (Polynesia) --------------------------------------------------------------------

static func _island_lagoon(a: Arena3D) -> void:
	# A white beach on a turquoise lagoon: thatched huts on stilts out over the water joined by a
	# wooden walkway, an open-sided fale on a stone platform, outrigger canoes on the sand and the
	# water, palms and flowering plumeria trees, and a jagged green volcanic island ringed with surf.
	var keys := {"pole": a._toon("il_pole", Color("7a5a3a"), 0.04), "deck": a._toon("il_deck", Color("b08a5a"), 0.04),
		"wall": a._toon("il_wall", Color("d8b880"), 0.05), "thatch": a._toon("il_thatch", Color("d8a850"), 0.06),
		"thatch_dark": a._toon("il_thatch_dark", Color("b88a3a"), 0.04), "door": a._toon("il_door", Color("5a3a24"), 0.0),
		"stone": a._toon("il_stone", Color("6a6a6a"), 0.05), "mat": a._toon("il_mat", Color("e8d098"), 0.0)}
	# The lagoon: turquoise shallows, deeper blue beyond the reef.
	a._put(a._toon("il_shallow", Color("4cbcc0"), 0.0), a._box(Vector3(260.0, 0.08, 60.0)), Vector3(0, GROUND_Y + 0.04, -46.0))
	a._put(a._toon("il_deep", Color("2a78b0"), 0.0), a._box(Vector3(260.0, 0.07, 100.0)), Vector3(0, GROUND_Y + 0.025, -126.0))
	var surf := a._toon("il_surf", Color("f4fcff"), 0.0)
	for k in 34:
		var x := -70.0 + k * 4.2 + a._rng.randf_range(-1.0, 1.0)
		a._put(surf, a._box(Vector3(3.6, 0.1, 0.5)), Vector3(x, GROUND_Y + 0.06, -16.2 + sin(x * 0.27) * 0.4), a._rng.randf_range(-0.12, 0.12))
		a._put(surf, a._box(Vector3(3.2, 0.12, 0.7)), Vector3(x + 1.5, GROUND_Y + 0.07, -76.0 + sin(x * 0.2) * 1.5), a._rng.randf_range(-0.2, 0.2))
	# Overwater huts along a walkway curving out over the lagoon.
	var walk := [Vector3(-14.0, 0, -13.5), Vector3(-15.0, 0, -26.0), Vector3(-6.0, 0, -32.0), Vector3(6.0, 0, -32.0), Vector3(15.0, 0, -26.0), Vector3(14.0, 0, -13.5)]
	for k in walk.size() - 1:
		var p0: Vector3 = walk[k]
		var p1: Vector3 = walk[k + 1]
		var mid := (p0 + p1) * 0.5
		var yaw := atan2(p1.x - p0.x, p1.z - p0.z)
		a._put(keys["deck"], a._box(Vector3(1.6, 0.16, p0.distance_to(p1) + 0.6)), mid + Vector3(0, GROUND_Y + 1.35, 0), yaw)
		for n in 4:
			var at: Vector3 = p0.lerp(p1, (n + 0.5) / 4.0)
			a._put(keys["pole"], a._cyl(0.1, 0.12, 1.4, 4), at + Vector3(0, GROUND_Y + 0.6, 0))
	# Each hut sits off a bend in the walkway, a short gangway leading to its door.
	for spot: Array in [[Vector3(-19.5, 0, -29.5), walk[1]], [Vector3(-7.5, 0, -37.0), walk[2]], [Vector3(7.5, 0, -37.0), walk[3]], [Vector3(19.5, 0, -29.5), walk[4]]]:
		var hut: Vector3 = spot[0]
		var bend: Vector3 = spot[1]
		var to := bend - hut
		var yaw := atan2(-to.x, -to.z)
		overwater_hut(a, hut, yaw, keys)
		a._put(keys["deck"], a._box(Vector3(1.2, 0.14, to.length())), (hut + bend) * 0.5 + Vector3(0, GROUND_Y + 1.36, 0), atan2(to.x, to.z))
	# The fale on the beach, outrigger canoes, palms and plumeria.
	beach_fale(a, Vector3(-22.0, 0, -4.0), keys)
	var hulls := [a._toon("il_hull_a", Color("e8e0d0"), 0.05), a._toon("il_hull_b", Color("c8402a"), 0.05), a._toon("il_hull_c", Color("2a6aa8"), 0.05)]
	outrigger(a, Vector3(19.0, 0, -8.0), 0.3, 1.0, hulls[0], keys["pole"])
	outrigger(a, Vector3(23.0, 0, -4.0), 0.5, 1.0, hulls[1], keys["pole"])
	outrigger(a, Vector3(-3.0, 0, -22.0), PI * 0.5, 0.9, hulls[2], keys["pole"])
	var trunk := a._toon("il_trunk", Color("a8805a"), 0.04)
	var frond := a._toon("il_frond", Color("3aa04a"), 0.04)
	var nut := a._toon("il_nut", Color("6a4a2a"), 0.03)
	for at: Vector3 in [Vector3(-10.0, 0, -13.0), Vector3(10.5, 0, -13.0), Vector3(-29.0, 0, -12.0), Vector3(28.0, 0, -12.0), Vector3(-31.0, 0, 8.0), Vector3(30.0, 0, 6.0)]:
		a._palm(at, a._rng.randf_range(6.0, 7.5), trunk, frond, nut)
	var bark := a._toon("il_bark", Color("8a7a6a"), 0.04)
	var leaf := a._toon("il_leaf", Color("3a8a44"), 0.05)
	var petal := a._toon("il_petal", Color("fbf6ee"), 0.03)
	var heart := a._toon("il_heart", Color("f8c840"), 0.0)
	for at: Vector3 in [Vector3(-17.0, 0, 5.0), Vector3(18.0, 0, 4.0), Vector3(25.0, 0, -15.0)]:
		frangipani_tree(a, at, 1.2, bark, leaf, petal, heart)
	# A jagged green volcanic island beyond the reef.
	var green := [a._toon("il_peak_a", Color("2f7a3a"), 0.0), a._toon("il_peak_b", Color("3a8a44"), 0.0)]
	var isle := Vector3(10.0, 0, -110.0)
	a._put(a._toon("il_isle_sand", Color("f4e8c8"), 0.0), a._cyl(34.0, 36.0, 0.3, 16), isle + Vector3(0, GROUND_Y + 0.15, 0), 0.0, Vector3(1.0, 1.0, 0.5))
	for spike: Array in [[Vector3(-8.0, 0, 0.0), 21.0, 12.0], [Vector3(4.0, 0, -4.0), 27.0, 11.0], [Vector3(14.0, 0, 2.0), 18.0, 10.0], [Vector3(-18.0, 0, 3.0), 12.0, 12.0], [Vector3(24.0, 0, 5.0), 10.0, 10.0]]:
		var h: float = spike[1]
		var r: float = spike[2]
		a._put(green[int(h) % 2], a._cyl(r * 0.18, r, h, 9), isle + spike[0] + Vector3(0, GROUND_Y + h * 0.5, 0), a._rng.randf() * TAU)
	far_hills(a, [a._toon("il_far_a", Color("5a9a8a"), 0.0), a._toon("il_far_b", Color("6aa898"), 0.0)], 6, 160.0, 175.0, 6.0, 10.0, true)


## A horseshoe arch outline (XY, base on y 0): straight jambs and a round head that swells out past
## them, `w` wide at the foot and `h` tall.
static func horseshoe_arch(w: float, h: float, segs := 14) -> PackedVector2Array:
	var r := w * 0.5 / cos(deg_to_rad(30.0))
	var yc := h - r
	var out := PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0)])
	for k in segs + 1:
		var ang := deg_to_rad(-30.0 + 240.0 * k / segs)
		out.append(Vector2(cos(ang) * r, yc + sin(ang) * r))
	return out


## A date palm: a straight rough trunk ringed with old leaf bases, a crown of stiff feathery fronds
## that rise and arch over, and orange bunches of dates hanging under them.
static func date_palm(a: Arena3D, at: Vector3, h: float, trunk: String, stub: String, frond: String, dates: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var lean := Vector3(a._rng.randf_range(-0.12, 0.12), 0, a._rng.randf_range(-0.12, 0.12)) * h
	var top := base + Vector3(0, h, 0) + lean
	a._put(trunk, a._tube([base, base.lerp(top, 0.5) + lean * 0.1, top], 0.34, 7, 0.8), Vector3.ZERO)
	for k in int(h / 0.9):
		var t := (k + 0.5) / int(h / 0.9)
		if t > 0.15:
			a._put(stub, a._cyl(0.36 - t * 0.06, 0.4 - t * 0.06, 0.16, 7), base.lerp(top, t), a._rng.randf() * TAU)
	var leaf := PackedVector2Array([Vector2(0.0, -0.08)])
	for k in 4:
		var x := 0.45 + k * 0.72
		var w := 0.42 * sin(PI * minf((x + 0.2) / 3.2, 1.0)) * (1.0 if k % 2 == 0 else 0.6)
		leaf.append(Vector2(x, -w))
	leaf.append(Vector2(3.15, 0.0))
	for k in range(3, -1, -1):
		var x := 0.45 + k * 0.72
		var w := 0.42 * sin(PI * minf((x + 0.2) / 3.2, 1.0)) * (1.0 if k % 2 == 0 else 0.6)
		leaf.append(Vector2(x, w))
	leaf.append(Vector2(0.0, 0.08))
	var blade := a._slab(leaf, 0.06, 0.0)
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	for k in 11:
		var yaw := TAU * k / 11.0 + a._rng.randf() * 0.2
		var rise := 0.55 if k % 3 == 0 else (0.15 if k % 3 == 1 else -0.25)
		var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, rise) * flat
		a._append(frond, blade, Transform3D(turn, top + Vector3(0, 0.15, 0)))
	for k in 3:
		var ang := TAU * k / 3.0 + 0.4
		var hang := top + Vector3(cos(ang) * 0.5, -0.55, sin(ang) * 0.5)
		a._put(dates, a._cyl(0.32, 0.12, 0.8, 7), hang)
		a._put(dates, a._bead(0.3), hang + Vector3(0, -0.4, 0), 0.0, Vector3(1.0, 0.7, 1.0))


## A wing of a riad facing along `yaw`: two storeys of rose-ochre plaster with a band of zellige
## stars along the foot, horseshoe-arched doorways in carved plaster frames, upstairs windows behind
## wooden lattice screens, a carved cedar frieze and a green glazed-tile eave along the top.
static func riad_wing(a: Arena3D, at: Vector3, yaw: float, length: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var h := 6.0
	var d := 4.0
	var front := d * 0.5
	a._put(keys["wall"], a._box(Vector3(length, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["green"], a._box(Vector3(length, 1.2, 0.08)), a._at(at, hf, hs, Vector3(0, 0.6, front + 0.03)), yaw)
	a._put(keys["cream"], a._box(Vector3(length, 0.14, 0.12)), a._at(at, hf, hs, Vector3(0, 1.26, front + 0.04)), yaw)
	var tile := a._box(Vector3(0.4, 0.4, 0.08))
	var stars := int(length / 1.1)
	for k in stars:
		var x := -length * 0.5 + (k + 0.5) * length / stars
		for turn: float in [0.0, PI / 4.0]:
			a._put(keys["cream"] if k % 2 == 0 else keys["cobalt"], tile, a._at(at, hf, hs, Vector3(x, 0.6, front + 0.08)), yaw, Vector3.ONE, Vector3(0, 0, turn))
	var doors := maxi(2, int(length / 7.0))
	for k in doors:
		var x := -length * 0.5 + (k + 0.5) * length / doors
		a._put(keys["cream"], a._slab(horseshoe_arch(2.5, 3.6, 10), 0.12, 0.0), a._at(at, hf, hs, Vector3(x, 0.0, front + 0.06)), yaw)
		a._put(keys["door_a"] if k % 2 == 0 else keys["shade"], a._slab(horseshoe_arch(1.9, 3.15, 10), 0.16, 0.0), a._at(at, hf, hs, Vector3(x, 0.0, front + 0.08)), yaw)
		for side: float in [-1.0, 1.0]:
			var wx := x + side * length / doors * 0.3
			a._put(keys["cream"], a._slab(horseshoe_arch(1.3, 1.8, 8), 0.1, 0.0), a._at(at, hf, hs, Vector3(wx, 3.4, front + 0.04)), yaw)
			a._put(keys["wood"], a._slab(horseshoe_arch(1.0, 1.55, 8), 0.14, 0.0), a._at(at, hf, hs, Vector3(wx, 3.45, front + 0.06)), yaw)
			for bar in 3:
				a._put(keys["cream"], a._box(Vector3(0.06, 1.1, 0.06)), a._at(at, hf, hs, Vector3(wx - 0.25 + bar * 0.25, 4.0, front + 0.16)), yaw)
				a._put(keys["cream"], a._box(Vector3(0.9, 0.06, 0.06)), a._at(at, hf, hs, Vector3(wx, 3.65 + bar * 0.3, front + 0.16)), yaw)
	a._put(keys["wood"], a._box(Vector3(length, 0.45, 0.14)), a._at(at, hf, hs, Vector3(0, h - 0.75, front + 0.06)), yaw)
	for k in int(length / 0.7):
		a._put(keys["wood_dark"], a._box(Vector3(0.14, 0.34, 0.1)), a._at(at, hf, hs, Vector3(-length * 0.5 + (k + 0.5) * 0.7, h - 0.75, front + 0.15)), yaw)
	# The green tile eave sloping out over the courtyard, its rows of tiles in two greens.
	a._put(keys["green"], a._box(Vector3(length + 0.3, 0.22, 1.8)), a._at(at, hf, hs, Vector3(0, h - 0.15, front + 0.55)), yaw, Vector3.ONE, Vector3(0.38, 0, 0))
	for row in 3:
		a._put(keys["green_dark"], a._box(Vector3(length + 0.32, 0.08, 0.12)), a._at(at, hf, hs, Vector3(0, h - 0.02 - row * 0.2, front + 0.2 + row * 0.5)), yaw, Vector3.ONE, Vector3(0.38, 0, 0))


## A kasbah house of rose-red earth facing along `yaw`: a block with a narrower upper storey, small
## white-framed windows, a band of carved triangles under stepped merlons and a horseshoe door.
static func kasbah_house(a: Arena3D, at: Vector3, yaw: float, w: float, h: float, keys: Dictionary, wall: String) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 4.0
	var front := d * 0.5
	a._put(wall, a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	var top_w := w * 0.6
	var top_h := h * 0.45
	a._put(wall, a._box(Vector3(top_w, top_h, d * 0.7)), a._at(at, hf, hs, Vector3(w * 0.18, h + top_h * 0.5, -0.3)), yaw)
	for tier: Array in [[w, h, front, 0.0], [top_w, h + top_h, front - 0.3 - d * 0.15, w * 0.18]]:
		var tw: float = tier[0]
		var ty: float = tier[1]
		var tz: float = tier[2]
		var tx: float = tier[3]
		var count := int(tw / 0.9)
		for k in count:
			var x := tx - tw * 0.5 + (k + 0.5) * tw / count
			a._put(wall, a._box(Vector3(0.45, 0.45, 0.45)), a._at(at, hf, hs, Vector3(x, ty + 0.22, tz - 0.22)), yaw)
			a._put(wall, a._cyl(0.0, 0.32, 0.3, 4), a._at(at, hf, hs, Vector3(x, ty + 0.6, tz - 0.22)), yaw + PI / 4.0)
		for k in count:
			var x := tx - tw * 0.5 + (k + 0.5) * tw / count
			a._put(keys["relief"], a._box(Vector3(0.3, 0.3, 0.06)), a._at(at, hf, hs, Vector3(x, ty - 0.55, tz + 0.02)), yaw, Vector3.ONE, Vector3(0, 0, PI / 4.0))
	a._put(keys["shade"], a._slab(horseshoe_arch(1.2, 2.1, 8), 0.1, 0.0), a._at(at, hf, hs, Vector3(-w * 0.25, 0.0, front + 0.02)), yaw)
	for k in 3:
		var wx := -w * 0.3 + k * w * 0.3
		a._put(keys["cream"], a._box(Vector3(0.7, 0.8, 0.08)), a._at(at, hf, hs, Vector3(wx, h * 0.62, front + 0.02)), yaw)
		a._put(keys["shade"], a._box(Vector3(0.45, 0.55, 0.12)), a._at(at, hf, hs, Vector3(wx, h * 0.62, front + 0.03)), yaw)


## A tiled fountain: an eight-sided basin in green zellige with a cream rim, still water and a
## marble bowl on a pedestal whose spout runs over.
static func zellige_fountain(a: Arena3D, at: Vector3, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["green"], a._cyl(2.6, 2.7, 0.8, 8), base + Vector3(0, 0.4, 0), PI / 8.0)
	var tile := a._box(Vector3(0.38, 0.38, 0.08))
	for k in 8:
		var ang := TAU * (k + 0.5) / 8.0
		var out := Vector3(cos(ang), 0, sin(ang))
		for turn: float in [0.0, PI / 4.0]:
			a._put(keys["cream"], tile, base + out * 2.45 + Vector3(0, 0.42, 0), atan2(out.x, out.z), Vector3.ONE, Vector3(0, 0, turn))
	a._put(keys["cream"], a._cyl(2.78, 2.78, 0.18, 8), base + Vector3(0, 0.88, 0), PI / 8.0)
	a._put(keys["water"], a._cyl(2.45, 2.45, 0.1, 8), base + Vector3(0, 0.92, 0), PI / 8.0)
	a._put(keys["marble"], a._cyl(0.3, 0.45, 1.6, 8), base + Vector3(0, 1.7, 0))
	a._put(keys["marble"], a._lathe(PackedVector2Array([Vector2(0.25, 0.0), Vector2(1.0, 0.25), Vector2(1.1, 0.42), Vector2(0.0, 0.4)]), 16), base + Vector3(0, 2.4, 0))
	a._put(keys["water"], a._cyl(0.95, 0.95, 0.06, 16), base + Vector3(0, 2.78, 0))
	a._put(keys["marble"], a._cyl(0.08, 0.16, 0.5, 8), base + Vector3(0, 2.95, 0))
	a._put(keys["marble"], a._bead(0.16), base + Vector3(0, 3.25, 0))


## A souk stall facing along `yaw`: a striped awning on poles over a counter of glazed tagines and
## stacked dishes, rugs hung along the back, rows of leather slippers on a rack and brass lanterns
## glowing under the awning.
static func souk_stall(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary, rugs: Array, wares: Array) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 5.6
	var d := 2.6
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			a._put(keys["wood"], a._cyl(0.09, 0.11, 3.3, 6), a._at(at, hf, hs, Vector3(sx * w * 0.5, 1.65, sz * d * 0.5)))
	for k in 8:
		var x := -w * 0.5 + (k + 0.5) * w / 8.0
		a._put(keys["awning_a"] if k % 2 == 0 else keys["awning_b"], a._box(Vector3(w / 8.0, 0.08, d + 0.9)), a._at(at, hf, hs, Vector3(x, 3.2, 0.1)), yaw, Vector3.ONE, Vector3(-0.16, 0, 0))
	a._put(keys["wood"], a._box(Vector3(w, 0.12, 0.12)), a._at(at, hf, hs, Vector3(0, 2.7, -d * 0.5)), yaw)
	for k in 3:
		var rug: Array = rugs[k % rugs.size()]
		var bx := -w * 0.33 + k * w * 0.33
		a._put(rug[0], a._box(Vector3(1.5, 2.2, 0.06)), a._at(at, hf, hs, Vector3(bx, 1.6, -d * 0.5 + 0.06)), yaw)
		a._put(rug[1], a._box(Vector3(1.0, 1.7, 0.08)), a._at(at, hf, hs, Vector3(bx, 1.6, -d * 0.5 + 0.08)), yaw)
		for j in 3:
			a._put(rug[2], a._box(Vector3(0.36, 0.36, 0.1)), a._at(at, hf, hs, Vector3(bx, 1.05 + j * 0.55, -d * 0.5 + 0.1)), yaw, Vector3.ONE, Vector3(0, 0, PI / 4.0))
	# The counter: tagines with tall painted lids and stacks of glazed dishes.
	a._put(keys["wood"], a._box(Vector3(w * 0.86, 0.9, 0.9)), a._at(at, hf, hs, Vector3(0, 0.45, d * 0.5 - 0.35)), yaw)
	for k in 5:
		var key: String = wares[k % wares.size()]
		var x := -w * 0.35 + k * w * 0.175
		a._put(key, a._cyl(0.36, 0.3, 0.12, 10), a._at(at, hf, hs, Vector3(x, 0.96, d * 0.5 - 0.35)))
		a._put(key, a._cyl(0.0, 0.32, 0.55, 10), a._at(at, hf, hs, Vector3(x, 1.3, d * 0.5 - 0.35)))
		a._put(keys["cream"], a._bead(0.07), a._at(at, hf, hs, Vector3(x, 1.6, d * 0.5 - 0.35)))
	# Leather slippers in rows on a slanting rack beside the counter.
	var slipper_keys := [keys["slipper_a"], keys["slipper_b"], keys["slipper_c"]]
	a._put(keys["wood"], a._box(Vector3(0.12, 1.6, 1.4)), a._at(at, hf, hs, Vector3(w * 0.5 + 0.5, 0.8, 0.0)), yaw)
	for row in 3:
		for k in 3:
			a._put(slipper_keys[(row + k) % 3], a._capsule(0.1, 0.42), a._at(at, hf, hs, Vector3(w * 0.5 + 0.62, 0.45 + row * 0.45, -0.45 + k * 0.45)), yaw, Vector3(1.0, 1.0, 0.6), Vector3(PI / 2.0 - 0.5, 0, 0))
	for k in 3:
		var lamp := a._at(at, hf, hs, Vector3(-w * 0.3 + k * w * 0.3, 2.35 - (k % 2) * 0.25, 0.4))
		a._put(keys["brass"], a._cyl(0.02, 0.02, 0.5, 3), lamp + Vector3(0, 0.5, 0))
		a._put(keys["lamp"], a._cyl(0.2, 0.15, 0.4, 6), lamp)
		a._put(keys["brass"], a._cyl(0.0, 0.24, 0.3, 6), lamp + Vector3(0, 0.34, 0))
		a._put(keys["brass"], a._cyl(0.16, 0.2, 0.06, 6), lamp + Vector3(0, -0.22, 0))


## A brass lantern on a tall iron post: a six-sided lamp glowing through coloured panes under a
## domed brass cap.
static func lantern_post(a: Arena3D, at: Vector3, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["iron"], a._cyl(0.3, 0.38, 0.3, 8), base + Vector3(0, 0.15, 0))
	a._put(keys["iron"], a._cyl(0.08, 0.1, 3.6, 6), base + Vector3(0, 2.0, 0))
	a._put(keys["brass"], a._cyl(0.42, 0.3, 0.14, 6), base + Vector3(0, 3.85, 0))
	a._put(keys["lamp"], a._cyl(0.46, 0.34, 0.8, 6), base + Vector3(0, 4.3, 0))
	for k in 6:
		var ang := TAU * k / 6.0
		a._put(keys["brass"], a._box(Vector3(0.07, 0.84, 0.07)), base + Vector3(cos(ang) * 0.42, 4.3, sin(ang) * 0.42), -ang, Vector3.ONE, Vector3(0, 0, 0))
	a._put(keys["brass"], a._lathe(PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.5, 0.08), Vector2(0.36, 0.35), Vector2(0.14, 0.55), Vector2(0.0, 0.6)]), 12), base + Vector3(0, 4.7, 0))
	a._put(keys["brass"], a._bead(0.1), base + Vector3(0, 5.35, 0))


# --- Riad Courtyard (Morocco) ---------------------------------------------------------------------

static func _riad_courtyard(a: Arena3D) -> void:
	# A riad courtyard paved in terracotta bricks: rose-ochre wings with zellige stars along their
	# feet, horseshoe doorways, lattice-screened windows and green tiled eaves, a tiled fountain,
	# brass lanterns on posts, rose bushes and date palms, a souk stall of tagines, rugs and leather
	# slippers and a mint tea corner; past a low crenellated terrace wall, a palm grove, red-earth
	# kasbah houses on the foothills and the high mountains beyond.
	var keys := {"wall": a._toon("rc_wall", Color("e0a080"), 0.06), "green": a._toon("rc_green", Color("1f8a6a"), 0.05),
		"green_dark": a._toon("rc_green_dark", Color("15664e"), 0.0), "cream": a._toon("rc_cream", Color("f6ecd8"), 0.03),
		"cobalt": a._toon("rc_cobalt", Color("2a4aa8"), 0.0), "shade": a._toon("rc_shade", Color("3a2420"), 0.0),
		"door_a": a._toon("rc_door", Color("2a6a8a"), 0.03), "wood": a._toon("rc_wood", Color("8a5a34"), 0.03),
		"wood_dark": a._toon("rc_wood_dark", Color("5a3a22"), 0.0), "water": a._toon("rc_water", Color("5ac0c8"), 0.0),
		"marble": a._toon("rc_marble", Color("f4f0e8"), 0.05), "iron": a._toon("rc_iron", Color("2a2428"), 0.04),
		"brass": a._toon("rc_brass", Color("e0b040"), 0.04), "lamp": a._glow("rc_lamp", Color("ffc860"), 1.6),
		"relief": a._toon("rc_relief", Color("a8583a"), 0.0)}
	# The two wings of the riad either side of the courtyard, and a low terrace wall across the back.
	riad_wing(a, Vector3(-22.0, 0, -4.0), atan2(-22.0, 0.0), 30.0, keys)
	riad_wing(a, Vector3(22.0, 0, -4.0), atan2(22.0, 0.0), 30.0, keys)
	a._put(keys["wall"], a._box(Vector3(40.0, 1.3, 1.0)), Vector3(0, GROUND_Y + 0.65, -21.0))
	for k in 33:
		var x := -19.2 + k * 1.2
		a._put(keys["wall"], a._box(Vector3(0.5, 0.45, 0.5)), Vector3(x, GROUND_Y + 1.52, -21.0))
		a._put(keys["wall"], a._cyl(0.0, 0.35, 0.3, 4), Vector3(x, GROUND_Y + 1.9, -21.0), PI / 4.0)
	a._put(keys["green"], a._box(Vector3(40.0, 0.12, 1.06)), Vector3(0, GROUND_Y + 1.25, -21.0))
	zellige_fountain(a, Vector3(0, 0, -13.5), keys)
	for at: Vector3 in [Vector3(-11.0, 0, -15.0), Vector3(11.0, 0, -15.0), Vector3(-15.0, 0, 8.5), Vector3(15.0, 0, 8.5)]:
		lantern_post(a, at, keys)
	# Rose bushes along the wings, palms in tiled planters at the back corners.
	var leaf := a._toon("rc_leaf", Color("3a7a3a"), 0.05)
	var roses := [a._toon("rc_rose_pink", Color("f06a9a"), 0.03), a._toon("rc_rose_red", Color("d83a5a"), 0.03)]
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var at := Vector3(side * 18.6, 0, -16.0 + k * 5.5)
			if not a._off_tables(at, 1.2):
				continue
			a._put(leaf, a._bead(1.0), at + Vector3(0, GROUND_Y + 0.7, 0), a._rng.randf() * TAU, Vector3(1.2, 0.9, 1.1))
			for n in 5:
				var ang := TAU * n / 5.0 + k
				a._put(roses[(n + k) % 2], a._bead(0.22), at + Vector3(cos(ang) * 0.85, GROUND_Y + 0.95 + (n % 2) * 0.35, sin(ang) * 0.75))
	var trunk := a._toon("rc_trunk", Color("9a7050"), 0.04)
	var stub := a._toon("rc_stub", Color("7a5638"), 0.03)
	var frond := a._toon("rc_frond", Color("4a8a4a"), 0.04)
	var dates := a._toon("rc_dates", Color("e08a2a"), 0.03)
	for at: Vector3 in [Vector3(-16.5, 0, -18.0), Vector3(16.5, 0, -18.0)]:
		a._put(keys["green"], a._cyl(1.3, 1.4, 1.0, 8), at + Vector3(0, GROUND_Y + 0.5, 0), PI / 8.0)
		a._put(keys["cream"], a._cyl(1.42, 1.42, 0.16, 8), at + Vector3(0, GROUND_Y + 1.02, 0), PI / 8.0)
		date_palm(a, at + Vector3(0, 1.0, 0), 7.0, trunk, stub, frond, dates)
	# The souk stall and the mint tea corner, out front at the sides.
	var rugs := [[a._toon("rc_rug_red", Color("b8282a"), 0.03), a._toon("rc_rug_navy", Color("22306a"), 0.0), a._toon("rc_rug_gold", Color("f0b830"), 0.0)],
		[a._toon("rc_rug_saffron", Color("e89a2a"), 0.03), a._toon("rc_rug_rust", Color("a8402a"), 0.0), keys["cream"]],
		[a._toon("rc_rug_blue", Color("2a5aa8"), 0.03), a._toon("rc_rug_ivory", Color("f2e8d4"), 0.0), a._toon("rc_rug_plum", Color("6a2a4a"), 0.0)]]
	var wares := [keys["green"], keys["cobalt"], a._toon("rc_glaze_yellow", Color("f0c040"), 0.03), a._toon("rc_clay", Color("c8643a"), 0.03)]
	keys["awning_a"] = a._toon("rc_awning_red", Color("c83a2a"), 0.03)
	keys["awning_b"] = a._toon("rc_awning_cream", Color("f6ecd8"), 0.03)
	keys["slipper_a"] = a._toon("rc_slipper_yellow", Color("f6c83a"), 0.02)
	keys["slipper_b"] = a._toon("rc_slipper_red", Color("d03a3a"), 0.02)
	keys["slipper_c"] = a._toon("rc_slipper_teal", Color("1a8a8a"), 0.02)
	souk_stall(a, Vector3(-19.0, 0, 13.0), atan2(-19.0, 13.0), keys, rugs, wares)
	var tea := Vector3(19.0, 0, 12.0)
	a._put(rugs[0][0], a._box(Vector3(4.6, 0.05, 3.4)), tea + Vector3(0, GROUND_Y + 0.025, 0), -0.6)
	a._put(rugs[0][2], a._box(Vector3(4.7, 0.055, 0.25)), tea + Vector3(0, GROUND_Y + 0.03, 0), -0.6)
	a._put(keys["brass"], a._cyl(1.0, 1.0, 0.1, 16), tea + Vector3(0, GROUND_Y + 0.75, 0))
	a._put(keys["wood"], a._cyl(0.75, 0.85, 0.7, 8), tea + Vector3(0, GROUND_Y + 0.35, 0))
	a._put(keys["marble"], a._bead(0.3), tea + Vector3(0, GROUND_Y + 1.05, 0), 0.0, Vector3(1.0, 0.85, 1.0))
	a._put(keys["marble"], a._cyl(0.0, 0.2, 0.3, 8), tea + Vector3(0, GROUND_Y + 1.38, 0))
	for k in 4:
		var ang := TAU * k / 4.0 + 0.4
		a._put([keys["slipper_b"], keys["slipper_c"], keys["slipper_a"], keys["green"]][k], a._cyl(0.55, 0.6, 0.5, 10), tea + Vector3(cos(ang) * 1.7, GROUND_Y + 0.25, sin(ang) * 1.7))
	# Past the terrace wall: a palm grove, then kasbah houses on the foothills and the mountains.
	for k in 8:
		var at := Vector3(-28.0 + k * 8.0 + a._rng.randf_range(-1.5, 1.5), 0, -27.0 - (k % 3) * 3.5)
		date_palm(a, at, a._rng.randf_range(7.5, 9.5), trunk, stub, frond, dates)
	var earth := [a._toon("rc_kasbah_a", Color("c8704a"), 0.06), a._toon("rc_kasbah_b", Color("d88a5a"), 0.06), a._toon("rc_kasbah_c", Color("b8603e"), 0.06)]
	var hill := [a._toon("rc_hill_a", Color("b8784a"), 0.0), a._toon("rc_hill_b", Color("a86a40"), 0.0)]
	a._put(hill[0], ball(), Vector3(-26.0, GROUND_Y - 2.0, -62.0), 0.3, Vector3(36.0, 9.0, 16.0))
	a._put(hill[1], ball(), Vector3(28.0, GROUND_Y - 2.0, -66.0), 1.1, Vector3(38.0, 10.0, 16.0))
	var n := 0
	for spot: Array in [[Vector3(-36.0, 0, -48.0), 0.0], [Vector3(-24.0, 0, -51.0), 1.8], [Vector3(-12.0, 0, -50.0), 0.6], [Vector3(-30.0, 0, -58.0), 4.0],
			[Vector3(-16.0, 0, -60.0), 4.4], [Vector3(14.0, 0, -50.0), 0.8], [Vector3(26.0, 0, -52.0), 2.0], [Vector3(38.0, 0, -49.0), 0.4],
			[Vector3(20.0, 0, -61.0), 4.6], [Vector3(34.0, 0, -62.0), 4.2], [Vector3(2.0, 0, -58.0), 1.4]]:
		var at: Vector3 = spot[0]
		kasbah_house(a, at + Vector3(0, spot[1], 0), atan2(at.x, at.z), a._rng.randf_range(5.0, 7.0), a._rng.randf_range(3.8, 5.0), keys, earth[n % earth.size()])
		n += 1
	var rock := [a._toon("rc_atlas_a", Color("9a5a44"), 0.0), a._toon("rc_atlas_b", Color("8a5a5a"), 0.0)]
	var snow := a._toon("rc_snow", Color("fbf8f4"), 0.0)
	for k in 6:
		var at := Vector3(-80.0 + k * 32.0 + a._rng.randf_range(-6.0, 6.0), 0, -118.0 - a._rng.randf_range(0.0, 12.0))
		var h := a._rng.randf_range(24.0, 32.0)
		var yaw := a._rng.randf() * TAU
		a._put(rock[k % 2], a._cyl(0.0, 26.0, h, 9), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw, Vector3(1.6, 1.0, 0.8))
		a._put(snow, a._cyl(0.0, 7.0, h * 0.27, 9), at + Vector3(0, GROUND_Y + h * 0.865 + 0.1, 0), yaw, Vector3(1.6, 1.0, 0.8))
	far_hills(a, [a._toon("rc_far_a", Color("c89070"), 0.0), a._toon("rc_far_b", Color("b88068"), 0.0)], 8, 80.0, 92.0, 4.0, 7.0, true)


## A flat-topped acacia: a slim trunk forking into spreading limbs under a wide, flat crown of
## feathery leaves.
static func flat_acacia(a: Arena3D, at: Vector3, s: float, bark: String, crowns: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var fork := base + Vector3(a._rng.randf_range(-0.3, 0.3), 2.0, a._rng.randf_range(-0.3, 0.3)) * s
	a._put(bark, a._tube([base, base + Vector3(0, 1.0, 0) * s, fork], 0.22 * s, 6, 0.7), Vector3.ZERO)
	var top := 3.9 * s
	var spin := a._rng.randf() * TAU
	for k in 4:
		var ang := spin + TAU * k / 4.0
		var tip := base + Vector3(cos(ang) * 2.1 * s, top - 0.2 * s, sin(ang) * 2.1 * s)
		a._put(bark, a._tube([fork, fork.lerp(tip, 0.5) + Vector3(0, 0.25, 0) * s, tip], 0.12 * s, 5, 0.5), Vector3.ZERO)
	a._put(crowns[0], ball(), base + Vector3(0, top + 0.15 * s, 0), spin, Vector3(4.0, 0.55, 3.4) * s)
	for k in 4:
		var ang := spin + TAU * (k + 0.5) / 4.0
		a._put(crowns[(k + 1) % crowns.size()], ball(), base + Vector3(cos(ang) * 2.4 * s, top + 0.05 * s, sin(ang) * 2.0 * s), ang, Vector3(1.8, 0.42, 1.4) * s)


## A giraffe standing at `at` facing `yaw`: long legs, a sloping body, a tall neck leaning forward,
## a small head with ossicones and big brown patches.
static func field_giraffe(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 4:
		var leg := Vector3((k % 2 - 0.5) * 0.5, 1.0, (k / 2 - 0.5) * 1.2)
		a._put(keys["coat"], a._cyl(0.08 * s, 0.1 * s, 2.0 * s, 5), base + turn * leg * s)
		a._put(keys["dark"], a._cyl(0.1 * s, 0.11 * s, 0.14 * s, 5), base + turn * Vector3(leg.x, 0.07, leg.z) * s)
	a._put(keys["coat"], a._bead(0.7 * s), base + turn * Vector3(0, 2.3, 0.05) * s, yaw, Vector3(0.82, 0.78, 1.35), Vector3(-0.12, 0, 0))
	a._put(keys["coat"], a._cyl(0.17 * s, 0.3 * s, 2.5 * s, 6), base + turn * Vector3(0, 3.35, 0.85) * s, yaw, Vector3.ONE, Vector3(0.4, 0, 0))
	a._put(keys["coat"], a._bead(0.26 * s), base + turn * Vector3(0, 4.5, 1.42) * s, yaw, Vector3(0.75, 0.8, 1.6))
	a._put(keys["dark"], a._bead(0.12 * s), base + turn * Vector3(0, 4.42, 1.78) * s, yaw, Vector3(1.0, 0.9, 1.0))
	for side: float in [-1.0, 1.0]:
		a._put(keys["coat"], a._cyl(0.035 * s, 0.045 * s, 0.32 * s, 4), base + turn * Vector3(side * 0.08, 4.8, 1.32) * s)
		a._put(keys["dark"], a._bead(0.06 * s), base + turn * Vector3(side * 0.08, 4.97, 1.32) * s)
		a._put(keys["coat"], a._cyl(0.0, 0.07 * s, 0.24 * s, 4), base + turn * Vector3(side * 0.22, 4.62, 1.3) * s, yaw, Vector3(1.0, 1.0, 0.5), Vector3(0, 0, side * 1.2))
	a._put(keys["coat"], a._cyl(0.03 * s, 0.04 * s, 1.0 * s, 4), base + turn * Vector3(0, 2.0, -0.95) * s, yaw, Vector3.ONE, Vector3(-0.25, 0, 0))
	a._put(keys["dark"], a._bead(0.08 * s), base + turn * Vector3(0, 1.5, -1.05) * s, yaw, Vector3(0.8, 1.6, 0.8))
	a._put(keys["dark"], a._box(Vector3(0.06, 0.24, 1.8) * s), base + turn * Vector3(0, 3.43, 0.67) * s, yaw, Vector3.ONE, Vector3(-1.17, 0, 0))
	# Patches on the flanks and neck.
	for side: float in [-1.0, 1.0]:
		for k in 6:
			var p := Vector3(side * 0.53, 2.12 + (k % 2) * 0.32, -0.55 + (k / 2) * 0.45)
			a._put(keys["patch"], a._bead(0.17 * s), base + turn * p * s, yaw, Vector3(0.3, 0.85, 1.0))
		for k in 4:
			var p := Vector3(side * 0.2, 2.8 + k * 0.42, 0.62 + k * 0.17)
			a._put(keys["patch"], a._bead(0.12 * s), base + turn * p * s, yaw, Vector3(0.35, 0.9, 0.9))


## A zebra standing at `at` facing `yaw`: a white body ringed with black stripes, a striped neck
## with an upright mane, and striped legs.
static func field_zebra(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 4:
		var leg := Vector3((k % 2 - 0.5) * 0.42, 0.55, (k / 2 - 0.5) * 1.0)
		a._put(keys["white"], a._cyl(0.08 * s, 0.07 * s, 1.1 * s, 5), base + turn * leg * s)
		for n in 2:
			a._put(keys["black"], a._cyl(0.085 * s, 0.085 * s, 0.1 * s, 5), base + turn * Vector3(leg.x, 0.35 + n * 0.32, leg.z) * s)
		a._put(keys["black"], a._cyl(0.08 * s, 0.09 * s, 0.1 * s, 5), base + turn * Vector3(leg.x, 0.05, leg.z) * s)
	var body := Vector3(0.36, 0.34, 0.68) * s
	a._put(keys["white"], ball(), base + turn * Vector3(0, 1.3, 0) * s, yaw, body)
	for k in 7:
		var z := -0.5 + k * 0.17
		var f := sqrt(maxf(0.0, 1.0 - pow(z / 0.68, 2.0)))
		a._put(keys["black"], a._torus(0.9, 1.0, 14), base + turn * Vector3(0, 1.3, z) * s, yaw, Vector3(body.x * f * 1.02, 0.9 * s, body.y * f * 1.02), Vector3(PI / 2.0, 0, 0))
	a._put(keys["white"], a._cyl(0.12 * s, 0.2 * s, 0.9 * s, 6), base + turn * Vector3(0, 1.75, 0.62) * s, yaw, Vector3.ONE, Vector3(0.7, 0, 0))
	for k in 3:
		a._put(keys["black"], a._cyl(0.15 * s - k * 0.02 * s, 0.17 * s - k * 0.02 * s, 0.09 * s, 6), base + turn * Vector3(0, 1.6 + k * 0.17, 0.5 + k * 0.13) * s, yaw, Vector3.ONE, Vector3(0.7, 0, 0))
	a._put(keys["white"], a._bead(0.18 * s), base + turn * Vector3(0, 2.05, 0.98) * s, yaw, Vector3(0.75, 0.8, 1.6))
	a._put(keys["black"], a._bead(0.1 * s), base + turn * Vector3(0, 1.98, 1.24) * s, yaw)
	a._put(keys["black"], a._box(Vector3(0.06, 0.18, 0.8) * s), base + turn * Vector3(0, 2.0, 0.62) * s, yaw, Vector3.ONE, Vector3(-0.75, 0, 0))
	for side: float in [-1.0, 1.0]:
		a._put(keys["white"], a._cyl(0.0, 0.07 * s, 0.22 * s, 4), base + turn * Vector3(side * 0.09, 2.26, 0.86) * s, yaw, Vector3(1.0, 1.0, 0.5), Vector3(0, 0, side * 0.3))
	a._put(keys["black"], a._cyl(0.025 * s, 0.03 * s, 0.6 * s, 4), base + turn * Vector3(0, 1.2, -0.72) * s, yaw, Vector3.ONE, Vector3(-0.3, 0, 0))


## An elephant standing at `at` facing `yaw`: a great grey body on pillar legs, a domed head with
## fanned ears and a trunk curling down.
static func field_elephant(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 4:
		var leg := Vector3((k % 2 - 0.5) * 0.9, 0.75, (k / 2 - 0.5) * 1.4)
		a._put(keys["grey"], a._cyl(0.3 * s, 0.32 * s, 1.5 * s, 7), base + turn * leg * s)
		a._put(keys["toe"], a._cyl(0.33 * s, 0.33 * s, 0.1 * s, 7), base + turn * Vector3(leg.x, 0.05, leg.z) * s)
	a._put(keys["grey"], a._bead(1.0), base + turn * Vector3(0, 2.0, 0) * s, yaw, Vector3(0.95, 0.9, 1.35) * s)
	a._put(keys["grey"], a._bead(0.62 * s), base + turn * Vector3(0, 2.55, 1.35) * s, yaw, Vector3(1.0, 1.05, 0.95))
	for side: float in [-1.0, 1.0]:
		a._put(keys["ear"], a._cyl(0.62 * s, 0.62 * s, 0.1 * s, 10), base + turn * Vector3(side * 0.62, 2.45, 1.15) * s, yaw + side * 0.5, Vector3(1.0, 1.0, 0.95), Vector3(0, 0, side * (PI / 2.0 - 0.15)))
		a._put(keys["toe"], a._bead(0.07 * s), base + turn * Vector3(side * 0.34, 2.7, 1.86) * s)
	var trunk := [base + turn * Vector3(0, 2.4, 1.85) * s, base + turn * Vector3(0, 1.7, 2.1) * s, base + turn * Vector3(0, 1.0, 2.15) * s, base + turn * Vector3(0, 0.55, 2.35) * s]
	a._put(keys["grey"], a._tube(trunk, 0.24 * s, 7, 0.5), Vector3.ZERO)
	a._put(keys["grey"], a._cyl(0.04 * s, 0.05 * s, 0.9 * s, 4), base + turn * Vector3(0, 1.9, -1.35) * s, yaw, Vector3.ONE, Vector3(-0.3, 0, 0))


## A safari tent on a wooden deck facing along `yaw`: canvas walls under a ridged fly sheet that
## reaches out over a veranda, the door flaps rolled up, two camp chairs and a lantern by the door.
static func safari_tent(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	a._put(keys["deck"], a._box(Vector3(6.4, 0.5, 8.0)), a._at(at, hf, hs, Vector3(0, 0.25, 0.6)), yaw)
	a._put(keys["deck"], a._box(Vector3(1.6, 0.25, 0.5)), a._at(at, hf, hs, Vector3(0, 0.125, 4.85)), yaw)
	a._put(keys["canvas"], a._box(Vector3(4.6, 2.4, 5.0)), a._at(at, hf, hs, Vector3(0, 1.7, -0.6)), yaw)
	a._put(keys["fly"], roof(3.2, 4.4, [[3.2, 1.9]]), a._at(at, hf, hs, Vector3(0, 2.9, 0.2)), yaw)
	a._put(keys["shade"], a._box(Vector3(1.4, 1.9, 0.12)), a._at(at, hf, hs, Vector3(0, 1.45, 1.92)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["canvas"], a._cyl(0.14, 0.14, 1.9, 6), a._at(at, hf, hs, Vector3(side * 0.85, 1.45, 2.0)))
		a._put(keys["pole"], a._cyl(0.06, 0.06, 2.5, 4), a._at(at, hf, hs, Vector3(side * 2.9, 1.75, 4.4)))
		a._put(keys["chair"], a._box(Vector3(0.6, 0.5, 0.6)), a._at(at, hf, hs, Vector3(side * 1.7, 0.75, 3.6)), yaw)
		a._put(keys["chair"], a._box(Vector3(0.6, 0.7, 0.08)), a._at(at, hf, hs, Vector3(side * 1.7, 1.25, 3.3)), yaw)
	a._put(keys["lamp"], a._bead(0.16), a._at(at, hf, hs, Vector3(1.0, 2.2, 2.05)))


# --- Safari Camp (Kenya) --------------------------------------------------------------------------

static func _safari_camp(a: Arena3D) -> void:
	# A safari camp on the golden savanna: canvas tents on wooden decks under flat-topped acacias,
	# a campfire ringed with stones and camp chairs, giraffes browsing, zebras grazing, elephants at
	# a waterhole, tufts of tall grass, and low blue hills and a long flat escarpment far away.
	var keys := {"deck": a._toon("sc_deck", Color("9a6a3e"), 0.04), "canvas": a._toon("sc_canvas", Color("d8c8a0"), 0.06),
		"fly": a._toon("sc_fly", Color("8a8a5a"), 0.06), "shade": a._toon("sc_shade", Color("3a3020"), 0.0),
		"pole": a._toon("sc_pole", Color("6a4a2a"), 0.03), "chair": a._toon("sc_chair", Color("2a5a3a"), 0.03),
		"lamp": a._glow("sc_lamp", Color("ffc860"), 1.6)}
	for at: Vector3 in [Vector3(-19.0, 0, -15.0), Vector3(-9.0, 0, -22.0), Vector3(19.0, 0, -15.0)]:
		safari_tent(a, at, atan2(at.x, at.z), keys)
	# The campfire with stones, logs and chairs round it.
	var fire := Vector3(16.0, GROUND_Y, 11.0)
	var stone := a._toon("sc_stone", Color("8a8278"), 0.04)
	for k in 9:
		var ang := TAU * k / 9.0
		a._put(stone, a._bead(0.32), fire + Vector3(cos(ang) * 1.1, 0.15, sin(ang) * 1.1), ang, Vector3(1.2, 0.8, 1.0))
	var logs := a._toon("sc_log", Color("6a4a2a"), 0.03)
	for k in 3:
		var ang := TAU * k / 3.0
		a._put(logs, a._cyl(0.14, 0.14, 1.5, 6), fire + Vector3(cos(ang) * 0.25, 0.3, sin(ang) * 0.25), ang, Vector3.ONE, Vector3(0, 0, PI / 2.0 - 0.35))
	a._put(a._glow("sc_flame", Color("ffa030"), 1.8), a._cyl(0.0, 0.5, 1.2, 7), fire + Vector3(0, 0.8, 0))
	a._put(a._glow("sc_flame_core", Color("ffe070"), 2.0), a._cyl(0.0, 0.28, 0.8, 6), fire + Vector3(0, 0.6, 0))
	for k in 3:
		var ang := PI * 0.9 + k * 0.7
		var at := fire + Vector3(cos(ang) * 2.6, 0, sin(ang) * 2.6)
		a._put(keys["chair"], a._box(Vector3(0.7, 0.55, 0.7)), at + Vector3(0, 0.6, 0), -ang + PI / 2.0)
		a._put(keys["canvas"], a._box(Vector3(0.7, 0.8, 0.1)), at + Vector3(cos(ang) * 0.35, 1.1, sin(ang) * 0.35), -ang + PI / 2.0)
	# Flat-topped acacias across the plain.
	var bark := a._toon("sc_bark", Color("5a4030"), 0.04)
	var crowns := [a._toon("sc_crown_a", Color("5a8a3a"), 0.05), a._toon("sc_crown_b", Color("6a9a42"), 0.05), a._toon("sc_crown_c", Color("4e7a34"), 0.05)]
	for at: Vector3 in [Vector3(-26.0, 0, -6.0), Vector3(-14.0, 0, -29.0), Vector3(6.0, 0, -31.0), Vector3(25.0, 0, -26.0), Vector3(27.0, 0, -3.0), Vector3(-28.0, 0, 12.0),
			Vector3(29.0, 0, 14.0)]:
		flat_acacia(a, at, a._rng.randf_range(1.2, 1.5), bark, crowns)
	for k in 9:
		var at := Vector3(-60.0 + k * 15.0 + a._rng.randf_range(-4.0, 4.0), 0, -52.0 - a._rng.randf_range(0.0, 20.0))
		flat_acacia(a, at, a._rng.randf_range(1.0, 1.4), bark, crowns)
	# Giraffes browsing, zebras grazing and elephants by the waterhole.
	var giraffe := {"coat": a._toon("sc_giraffe", Color("e8b860"), 0.04), "patch": a._toon("sc_patch", Color("9a5428"), 0.0), "dark": a._toon("sc_hoof", Color("4a3020"), 0.03)}
	field_giraffe(a, Vector3(-23.0, 0, -9.0), 1.9, 1.15, giraffe)
	field_giraffe(a, Vector3(22.0, 0, -6.0), -2.1, 1.0, giraffe)
	field_giraffe(a, Vector3(10.0, 0, -27.0), -0.6, 1.05, giraffe)
	var zebra := {"white": a._toon("sc_zebra_white", Color("f8f6f0"), 0.04), "black": a._toon("sc_zebra_black", Color("1e1c20"), 0.03)}
	for spot: Array in [[Vector3(-15.0, 0, -11.0), 0.6], [Vector3(-13.0, 0, -13.5), 2.2], [Vector3(-17.5, 0, -12.5), 1.2], [Vector3(14.5, 0, -12.0), -1.0], [Vector3(-3.0, 0, -18.0), -0.3]]:
		field_zebra(a, spot[0], spot[1], 1.15, zebra)
	var water := Vector3(-4.0, 0, -36.0)
	a._put(a._toon("sc_mud", Color("8a6a48"), 0.0), a._cyl(9.0, 9.0, 0.06, 24), water + Vector3(0, GROUND_Y + 0.03, 0), 0.0, Vector3(1.0, 1.0, 0.55))
	a._put(a._toon("sc_water", Color("6aa0b8"), 0.0), a._cyl(7.6, 7.6, 0.08, 24), water + Vector3(0, GROUND_Y + 0.05, 0), 0.0, Vector3(1.0, 1.0, 0.5))
	var elephant := {"grey": a._toon("sc_elephant", Color("9a9894"), 0.05), "ear": a._toon("sc_ear", Color("8a8884"), 0.04), "toe": a._toon("sc_toe", Color("6a6864"), 0.0)}
	field_elephant(a, water + Vector3(-8.0, 0, 3.0), 0.9, 1.25, elephant)
	field_elephant(a, water + Vector3(-5.2, 0, 4.4), 0.7, 0.75, elephant)
	field_elephant(a, water + Vector3(8.5, 0, 2.0), -1.1, 1.2, elephant)
	# Tufts of tall golden grass, kept out of the camera's way and off the tables.
	var grass := [a._toon("sc_grass_a", Color("d8b450"), 0.03), a._toon("sc_grass_b", Color("c8a040"), 0.03)]
	for at in a._ring(30, 13.0, 34.0):
		if a._in_front(at) or not a._off_tables(at, 1.5):
			continue
		var g: String = grass[int(absf(at.x)) % 2]
		for k in 6:
			var ang := TAU * k / 6.0
			a._put(g, a._cyl(0.0, 0.12, 1.2, 4), at + Vector3(cos(ang) * 0.25, GROUND_Y + 0.55, sin(ang) * 0.25), 0.0, Vector3.ONE, Vector3(sin(ang) * 0.35, 0, -cos(ang) * 0.35))
	# Low blue hills and a long flat escarpment on the horizon.
	var ridge := [a._toon("sc_ridge_a", Color("8a98a8"), 0.0), a._toon("sc_ridge_b", Color("7a8aa0"), 0.0)]
	for k in 5:
		var x := -100.0 + k * 50.0 + a._rng.randf_range(-6.0, 6.0)
		var h := a._rng.randf_range(9.0, 13.0)
		a._put(ridge[k % 2], a._cyl(30.0, 38.0, h, 10), Vector3(x, GROUND_Y + h * 0.5, -128.0 - a._rng.randf_range(0.0, 10.0)), a._rng.randf() * TAU, Vector3(1.4, 1.0, 0.45))
	far_hills(a, [a._toon("sc_far_a", Color("a8a878"), 0.0), a._toon("sc_far_b", Color("98a07a"), 0.0)], 9, 72.0, 85.0, 4.0, 7.0, true)


## A two-storey shophouse facing along `yaw`: painted walls, a shop with a rolled-up shutter under a
## coloured awning and a blank signboard, a balcony with a rail upstairs, louvred windows, a low
## tin roof and a black water tank up top.
static func shophouse(a: Arena3D, at: Vector3, yaw: float, w: float, keys: Dictionary, wall: String, trim: String, sign: String) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var h := 6.0
	var d := 5.0
	var front := d * 0.5
	a._put(wall, a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["shade"], a._box(Vector3(w * 0.66, 2.3, 0.1)), a._at(at, hf, hs, Vector3(0, 1.15, front + 0.02)), yaw)
	a._put(keys["shutter"], a._box(Vector3(w * 0.66, 0.6, 0.14)), a._at(at, hf, hs, Vector3(0, 2.0, front + 0.04)), yaw)
	for k in 3:
		a._put(keys["shutter_line"], a._box(Vector3(w * 0.66, 0.05, 0.16)), a._at(at, hf, hs, Vector3(0, 1.8 + k * 0.17, front + 0.05)), yaw)
	a._put(trim, a._box(Vector3(w * 0.9, 0.12, 1.3)), a._at(at, hf, hs, Vector3(0, 2.55, front + 0.6)), yaw, Vector3.ONE, Vector3(0.3, 0, 0))
	a._put(sign, a._box(Vector3(w * 0.8, 0.75, 0.12)), a._at(at, hf, hs, Vector3(0, 3.15, front + 0.06)), yaw)
	a._put(keys["cream"], a._box(Vector3(w * 0.8 + 0.12, 0.08, 0.14)), a._at(at, hf, hs, Vector3(0, 3.55, front + 0.07)), yaw)
	a._put(keys["cream"], a._box(Vector3(w * 0.96, 0.16, 1.2)), a._at(at, hf, hs, Vector3(0, 3.7, front + 0.6)), yaw)
	a._put(keys["rail"], a._box(Vector3(w * 0.96, 0.1, 0.1)), a._at(at, hf, hs, Vector3(0, 4.55, front + 1.15)), yaw)
	for k in int(w / 0.6):
		a._put(keys["rail"], a._box(Vector3(0.06, 0.8, 0.06)), a._at(at, hf, hs, Vector3(-w * 0.46 + k * 0.6, 4.15, front + 1.15)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["shade"], a._box(Vector3(1.0, 1.4, 0.1)), a._at(at, hf, hs, Vector3(side * w * 0.25, 4.6, front + 0.02)), yaw)
		for k in 4:
			a._put(trim, a._box(Vector3(1.06, 0.08, 0.14)), a._at(at, hf, hs, Vector3(side * w * 0.25, 4.05 + k * 0.33, front + 0.05)), yaw)
	a._put(keys["tin"], roof(w * 0.5 + 0.3, front + 0.3, [[0.6, 0.35], [front + 0.3, 0.9]]), at + Vector3(0, GROUND_Y + h, 0), yaw)
	a._put(keys["tank"], a._cyl(0.55, 0.55, 1.0, 10), a._at(at, hf, hs, Vector3(w * 0.3, h + 1.2, -0.8)))
	a._put(keys["rail"], a._box(Vector3(0.9, 0.5, 0.9)), a._at(at, hf, hs, Vector3(w * 0.3, h + 0.45, -0.8)), yaw)


## A yellow minibus at `at` facing `yaw`: a boxy van with two black stripes along its sides, dark
## windows, round headlights and a roof rack piled with bundles and a basket.
static func minibus(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary, cargo: Array) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["yellow"], a._box(Vector3(2.2, 1.9, 4.4)), base + turn * Vector3(0, 1.4, -0.2), yaw)
	a._put(keys["yellow"], a._box(Vector3(2.2, 1.1, 0.9)), base + turn * Vector3(0, 1.0, 2.4), yaw)
	a._put(keys["glass"], a._box(Vector3(2.26, 0.7, 3.8)), base + turn * Vector3(0, 1.85, -0.3), yaw)
	a._put(keys["glass"], a._box(Vector3(1.9, 0.75, 0.1)), base + turn * Vector3(0, 1.85, 2.0), yaw, Vector3.ONE, Vector3(-0.35, 0, 0))
	for y: float in [1.18, 0.86]:
		a._put(keys["black"], a._box(Vector3(2.26, 0.14, 5.3)), base + turn * Vector3(0, y, 0.25), yaw)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var wheel := base + turn * Vector3(sx * 1.05, 0.42, 1.55 if sz > 0.0 else -1.6)
			a._put(keys["black"], a._cyl(0.42, 0.42, 0.3, 10), wheel, yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
			a._put(keys["hub"], a._cyl(0.2, 0.2, 0.32, 8), wheel, yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
		a._put(keys["lamp"], a._bead(0.16), base + turn * Vector3(sx * 0.75, 1.0, 2.86))
	a._put(keys["black"], a._box(Vector3(2.0, 0.12, 0.12)), base + turn * Vector3(0, 0.55, 2.86), yaw)
	a._put(keys["rack"], a._box(Vector3(2.0, 0.1, 3.8)), base + turn * Vector3(0, 2.42, -0.4), yaw)
	for k in 4:
		var key: String = cargo[k % cargo.size()]
		a._put(key, a._box(Vector3(0.8, 0.5, 0.8)), base + turn * Vector3((k % 2 - 0.5) * 0.9, 2.72, -1.6 + k * 0.75), yaw + k * 0.2)
	a._put(keys["basket"], a._cyl(0.5, 0.4, 0.5, 8), base + turn * Vector3(0.3, 2.72, 1.0))


## A market umbrella over a trestle of produce: a pole, a wide canopy and baskets heaped with
## tomatoes, peppers, yams and plantains.
static func market_umbrella(a: Arena3D, at: Vector3, canopy: String, keys: Dictionary, heaps: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["rail"], a._cyl(0.06, 0.06, 3.4, 4), base + Vector3(0, 1.7, 0))
	a._put(canopy, a._cyl(0.15, 2.4, 0.8, 8), base + Vector3(0, 3.5, 0))
	a._put(keys["cream"], a._cyl(0.06, 0.18, 0.3, 6), base + Vector3(0, 4.0, 0))
	a._put(keys["table"], a._box(Vector3(2.6, 0.12, 1.4)), base + Vector3(0, 0.9, 0.0))
	for sx: float in [-1.0, 1.0]:
		a._put(keys["table"], a._box(Vector3(0.1, 0.9, 1.2)), base + Vector3(sx * 1.1, 0.45, 0.0))
	for k in 3:
		var key: String = heaps[k % heaps.size()]
		var x := -0.8 + k * 0.8
		a._put(keys["basket"], a._cyl(0.36, 0.28, 0.3, 8), base + Vector3(x, 1.1, 0.0))
		a._put(key, ball(), base + Vector3(x, 1.3, 0.0), 0.0, Vector3(0.36, 0.22, 0.36))


# --- Market Street (Nigeria) ----------------------------------------------------------------------

static func _market_street(a: Arena3D) -> void:
	# A busy market street: painted two-storey shophouses with balconies, blank signboards and rolled
	# shutters, yellow minibuses with black stripes parked along the kerb, market umbrellas over
	# baskets of tomatoes, peppers, yams and plantains, lines of indigo cloth drying in the sun, oil
	# palms, and low roofs and trees beyond.
	var keys := {"shade": a._toon("ms_shade", Color("2a2028"), 0.0), "shutter": a._toon("ms_shutter", Color("9aa0a8"), 0.03),
		"shutter_line": a._toon("ms_shutter_line", Color("7a8088"), 0.0), "cream": a._toon("ms_cream", Color("f6f0e2"), 0.03),
		"rail": a._toon("ms_rail", Color("2a2a30"), 0.03), "tin": a._toon("ms_tin", Color("9a6a4a"), 0.05),
		"tank": a._toon("ms_tank", Color("1e1e24"), 0.04), "yellow": a._toon("ms_yellow", Color("f6c81e"), 0.06),
		"black": a._toon("ms_black", Color("1e1c20"), 0.03), "glass": a._toon("ms_glass", Color("2a3440"), 0.0),
		"hub": a._toon("ms_hub", Color("b8bcc4"), 0.0), "lamp": a._glow("ms_lamp", Color("fff2c0"), 1.4),
		"rack": a._toon("ms_rack", Color("4a4a50"), 0.03), "basket": a._toon("ms_basket", Color("c8a060"), 0.04),
		"table": a._toon("ms_table", Color("8a6040"), 0.03)}
	var walls := [a._toon("ms_wall_teal", Color("3ab8b0"), 0.06), a._toon("ms_wall_salmon", Color("f0907a"), 0.06), a._toon("ms_wall_lime", Color("a8d060"), 0.06),
		a._toon("ms_wall_sky", Color("7ab8e8"), 0.06), a._toon("ms_wall_peach", Color("f6c890"), 0.06)]
	var trims := [a._toon("ms_trim_red", Color("d03a2a"), 0.03), a._toon("ms_trim_blue", Color("2a4aa8"), 0.03), a._toon("ms_trim_green", Color("2a8a4a"), 0.03)]
	var signs := [a._toon("ms_sign_white", Color("fbfaf6"), 0.03), a._toon("ms_sign_yellow", Color("f6c81e"), 0.03), a._toon("ms_sign_red", Color("e04a3a"), 0.03),
		a._toon("ms_sign_blue", Color("3a6ad8"), 0.03)]
	# A row of shophouses across the back of the street, and more down each side.
	var n := 0
	for k in 7:
		var x := -27.0 + k * 9.0
		shophouse(a, Vector3(x, 0, -26.0), PI, 8.6, keys, walls[n % walls.size()], trims[n % trims.size()], signs[n % signs.size()])
		n += 1
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var at := Vector3(side * 26.0, 0, -15.0 + k * 9.0)
			shophouse(a, at, atan2(at.x, 0.0), 8.6, keys, walls[n % walls.size()], trims[n % trims.size()], signs[n % signs.size()])
			n += 1
	# Minibuses parked along the far kerb and one up the side street.
	var cargo := [a._toon("ms_bag_red", Color("c83a2a"), 0.03), a._toon("ms_bag_blue", Color("2a5ab8"), 0.03), a._toon("ms_bag_check", Color("f0e8d0"), 0.03),
		a._toon("ms_bag_green", Color("3a8a4a"), 0.03)]
	minibus(a, Vector3(-13.0, 0, -18.5), PI / 2.0, keys, cargo)
	minibus(a, Vector3(-4.0, 0, -18.0), PI / 2.0 + 0.05, keys, cargo)
	minibus(a, Vector3(11.0, 0, -18.5), -PI / 2.0, keys, cargo)
	minibus(a, Vector3(20.5, 0, -4.0), 0.1, keys, cargo)
	# Market umbrellas along the sides of the square.
	var canopies := [a._toon("ms_umbrella_red", Color("e0402a"), 0.05), a._toon("ms_umbrella_yellow", Color("f6c81e"), 0.05), a._toon("ms_umbrella_blue", Color("2a6ad8"), 0.05),
		a._toon("ms_umbrella_green", Color("2a9a5a"), 0.05)]
	var heaps := [a._toon("ms_tomato", Color("e0302a"), 0.03), a._toon("ms_pepper", Color("f07a1a"), 0.03), a._toon("ms_yam", Color("b88a5a"), 0.03),
		a._toon("ms_plantain", Color("e8c838"), 0.03), a._toon("ms_greens", Color("4a9a3a"), 0.03)]
	var m := 0
	for at: Vector3 in [Vector3(-17.0, 0, -11.0), Vector3(-15.5, 0, 13.0), Vector3(17.0, 0, -11.5), Vector3(15.0, 0, 12.5), Vector3(-6.0, 0, -13.0), Vector3(6.5, 0, -13.5)]:
		if not a._off_tables(at, 1.2):
			continue
		market_umbrella(a, at, canopies[m % canopies.size()], keys, heaps.slice(m % 3, m % 3 + 3))
		m += 1
	# Lines of indigo cloth drying between poles.
	var indigo := [a._toon("ms_indigo", Color("1e2a6a"), 0.03), a._toon("ms_indigo_mid", Color("2e4aa0"), 0.03)]
	var resist := a._toon("ms_resist", Color("e8ecf6"), 0.0)
	for line: Array in [[Vector3(-22.0, 0, 3.0), Vector3(-22.0, 0, 15.0)], [Vector3(22.0, 0, 5.0), Vector3(22.0, 0, 17.0)]]:
		var p0: Vector3 = line[0]
		var p1: Vector3 = line[1]
		for p: Vector3 in [p0, p1]:
			a._put(keys["rail"], a._cyl(0.07, 0.07, 3.4, 4), p + Vector3(0, GROUND_Y + 1.7, 0))
		a._put(keys["rail"], a._tube(a._catenary(p0 + Vector3(0, GROUND_Y + 3.2, 0), p1 + Vector3(0, GROUND_Y + 3.2, 0), 0.3), 0.03, 4), Vector3.ZERO)
		for k in 5:
			var t := (k + 0.5) / 5.0
			var at := p0.lerp(p1, t) + Vector3(0, GROUND_Y + 3.2 - 1.2 * t * (1.0 - t) - 0.92, 0)
			a._put(indigo[k % 2], a._box(Vector3(0.06, 1.8, 1.9)), at, 0.0)
			for j in 4:
				a._put(resist, a._cyl(0.18, 0.18, 0.08, 8), at + Vector3(signf(-p0.x) * 0.04, -0.5 + (j / 2) * 0.9, -0.45 + (j % 2) * 0.9), 0.0, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	# Oil palms along the street, and roofs and trees beyond the shophouses.
	var trunk := a._toon("ms_trunk", Color("7a6048"), 0.04)
	var stub := a._toon("ms_stub", Color("5a4634"), 0.03)
	var frond := a._toon("ms_frond", Color("2f7a3a"), 0.04)
	var fruit := a._toon("ms_palm_fruit", Color("d84a1a"), 0.03)
	for at: Vector3 in [Vector3(-21.0, 0, -19.0), Vector3(1.5, 0, -21.0), Vector3(21.0, 0, -19.5), Vector3(-29.0, 0, 6.0), Vector3(29.0, 0, 8.0)]:
		date_palm(a, at, a._rng.randf_range(7.0, 8.5), trunk, stub, frond, fruit)
	var roofs := [a._toon("ms_roof_a", Color("a8704a"), 0.04), a._toon("ms_roof_b", Color("8a7a6a"), 0.04)]
	var low := [a._toon("ms_low_a", Color("e8d8b8"), 0.05), a._toon("ms_low_b", Color("d8c8e0"), 0.05), a._toon("ms_low_c", Color("c8e0d0"), 0.05)]
	for k in 12:
		var at := Vector3(-50.0 + k * 9.0 + a._rng.randf_range(-2.0, 2.0), 0, -42.0 - a._rng.randf_range(0.0, 14.0))
		var h := a._rng.randf_range(3.5, 6.5)
		a._put(low[k % 3], a._box(Vector3(7.0, h, 6.0)), at + Vector3(0, GROUND_Y + h * 0.5, 0), a._rng.randf_range(-0.2, 0.2))
		a._put(roofs[k % 2], roof(3.9, 3.4, [[3.4, 1.4]]), at + Vector3(0, GROUND_Y + h, 0), a._rng.randf_range(-0.2, 0.2))
	var crowns := [a._toon("ms_tree_a", Color("3a8a3a"), 0.05), a._toon("ms_tree_b", Color("4a9a42"), 0.05)]
	for k in 8:
		a._round_tree(Vector3(-44.0 + k * 12.0 + a._rng.randf_range(-3.0, 3.0), 0, -36.0 - a._rng.randf_range(0.0, 8.0)), a._rng.randf_range(2.0, 2.6), trunk, crowns)
	far_hills(a, [a._toon("ms_far_a", Color("8ab07a"), 0.0), a._toon("ms_far_b", Color("7aa070"), 0.0)], 8, 80.0, 92.0, 4.0, 7.0, true)


## Our own curving farmhouse gable: straight shoulders, a hollow and a swelling scroll each side,
## and a round top, `w` wide and `h` tall.
static func farm_gable(w: float, h: float) -> PackedVector2Array:
	var hw := w * 0.5
	var r := hw * 0.42
	var out := PackedVector2Array([Vector2(-hw, 0.0), Vector2(hw, 0.0), Vector2(hw, h * 0.22), Vector2(hw * 0.78, h * 0.34), Vector2(hw * 0.86, h * 0.46),
		Vector2(hw * 0.72, h * 0.6), Vector2(hw * 0.48, h * 0.66)])
	for k in 9:
		var ang := PI * k / 8.0
		out.append(Vector2(cos(ang) * r, h - r + sin(ang) * r))
	out.append_array(PackedVector2Array([Vector2(-hw * 0.48, h * 0.66), Vector2(-hw * 0.72, h * 0.6), Vector2(-hw * 0.86, h * 0.46), Vector2(-hw * 0.78, h * 0.34), Vector2(-hw, h * 0.22)]))
	return out


## A whitewashed farmhouse facing along `yaw`: a long thatched house with a curving gable over the
## front door, green shutters and a round window in the gable.
static func gable_farmhouse(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 16.0
	var d := 6.0
	var h := 3.8
	var front := d * 0.5
	a._put(keys["white"], a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["plinth"], a._box(Vector3(w + 0.1, 0.5, d + 0.1)), at + Vector3(0, GROUND_Y + 0.25, 0), yaw)
	a._put(keys["thatch"], roof(w * 0.5 + 0.4, front + 0.5, [[front + 0.5, 3.4]]), at + Vector3(0, GROUND_Y + h, 0), yaw)
	a._put(keys["thatch_dark"], a._box(Vector3(w - d + 0.4, 0.3, 0.5)), at + Vector3(0, GROUND_Y + h + 3.35, 0), yaw)
	a._put(keys["white"], a._slab(farm_gable(4.6, 4.6), 0.6, 0.05), a._at(at, hf, hs, Vector3(0, h - 0.3, front + 0.1)), yaw)
	a._put(keys["green"], a._cyl(0.42, 0.42, 0.12, 12), a._at(at, hf, hs, Vector3(0, h + 2.4, front + 0.42)), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(keys["white"], a._cyl(0.3, 0.3, 0.14, 12), a._at(at, hf, hs, Vector3(0, h + 2.4, front + 0.44)), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(keys["door"], a._box(Vector3(1.4, 2.4, 0.12)), a._at(at, hf, hs, Vector3(0, 1.2, front + 0.02)), yaw)
	a._put(keys["white"], a._box(Vector3(1.8, 0.2, 0.2)), a._at(at, hf, hs, Vector3(0, 2.5, front + 0.06)), yaw)
	for k in 4:
		var x: float = [-6.0, -3.3, 3.3, 6.0][k]
		a._put(keys["glass"], a._box(Vector3(1.0, 1.4, 0.1)), a._at(at, hf, hs, Vector3(x, 1.9, front + 0.02)), yaw)
		for side: float in [-1.0, 1.0]:
			a._put(keys["green"], a._box(Vector3(0.5, 1.5, 0.12)), a._at(at, hf, hs, Vector3(x + side * 0.78, 1.9, front + 0.04)), yaw)
	a._put(keys["step"], a._box(Vector3(3.0, 0.3, 1.0)), a._at(at, hf, hs, Vector3(0, 0.15, front + 0.55)), yaw)


## A row of vines on posts and a wire, its leaves in one long hedge with dark grape bunches under.
static func vine_row(a: Arena3D, p0: Vector3, p1: Vector3, keys: Dictionary) -> void:
	var mid := (p0 + p1) * 0.5
	var yaw := atan2(p1.x - p0.x, p1.z - p0.z)
	var length := p0.distance_to(p1)
	a._put(keys["vine"], a._box(Vector3(0.8, 1.0, length)), mid + Vector3(0, GROUND_Y + 1.0, 0), yaw)
	a._put(keys["vine_top"], a._box(Vector3(0.6, 0.3, length - 0.2)), mid + Vector3(0, GROUND_Y + 1.6, 0), yaw)
	var posts := int(length / 4.0) + 1
	for k in posts:
		var at := p0.lerp(p1, float(k) / maxf(posts - 1, 1))
		a._put(keys["post"], a._cyl(0.06, 0.07, 1.6, 4), at + Vector3(0, GROUND_Y + 0.8, 0))
	for k in int(length / 2.5):
		var at := p0.lerp(p1, (k + 0.5) / int(length / 2.5))
		a._put(keys["grape"], a._bead(0.16), at + Vector3(0.42 * cos(yaw), GROUND_Y + 0.55, -0.42 * sin(yaw)), 0.0, Vector3(1.0, 1.4, 1.0))


## An aloe: a rosette of thick spiky leaves and tall stems of orange flower candles.
static func aloe(a: Arena3D, at: Vector3, s: float, leaf: String, flower: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	for k in 9:
		var ang := TAU * k / 9.0
		var out := Vector3(cos(ang), 0, sin(ang))
		a._put_along(leaf, a._cyl(0.0, 0.16 * s, 1.3 * s, 4), base + out * 0.32 * s + Vector3(0, 0.5 * s, 0), out, 0.75)
	for k in 3:
		var ang := TAU * k / 3.0 + 0.5
		var lean := Vector3(cos(ang) * 0.3, 0, sin(ang) * 0.3) * s
		a._put(leaf, a._tube([base + Vector3(0, 0.4, 0) * s, base + Vector3(0, 1.4, 0) * s + lean * 0.6, base + Vector3(0, 2.0, 0) * s + lean], 0.05 * s, 4), Vector3.ZERO)
		a._put(flower, a._cyl(0.06 * s, 0.17 * s, 0.7 * s, 6), base + Vector3(0, 2.3, 0) * s + lean)


## A protea bush: a grey-green shrub with big cupped flower heads.
static func protea_bush(a: Arena3D, at: Vector3, s: float, leaf: String, blooms: Array, cone: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(leaf, a._bead(1.0), base + Vector3(0, 0.75, 0) * s, a._rng.randf() * TAU, Vector3(1.4, 0.9, 1.2) * s)
	for k in 5:
		var ang := TAU * k / 5.0 + a._rng.randf() * 0.5
		var bloom: String = blooms[k % blooms.size()]
		var top := base + Vector3(cos(ang) * 0.85, 1.4 + (k % 2) * 0.2, sin(ang) * 0.75) * s
		a._put(bloom, a._cyl(0.4 * s, 0.15 * s, 0.45 * s, 8), top)
		a._put(cone, a._bead(0.22 * s), top + Vector3(0, 0.12, 0) * s, 0.0, Vector3(1.0, 0.8, 1.0))


## An African penguin standing at `at` facing `yaw`: black back, white front with a black band and
## a pink patch over the eye.
static func beach_penguin(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["black"], a._bead(0.36 * s), base + turn * Vector3(0, 0.55, -0.04) * s, yaw, Vector3(1.0, 1.55, 0.95))
	a._put(keys["white"], a._bead(0.3 * s), base + turn * Vector3(0, 0.52, 0.06) * s, yaw, Vector3(0.95, 1.5, 0.85))
	a._put(keys["black"], a._torus(0.25 * s, 0.3 * s, 14), base + turn * Vector3(0, 0.72, 0.04) * s, yaw, Vector3(1.0, 1.0, 1.0), Vector3(-0.2, 0, 0))
	a._put(keys["black"], a._bead(0.2 * s), base + turn * Vector3(0, 1.1, 0.02) * s)
	a._put(keys["white"], a._bead(0.12 * s), base + turn * Vector3(0, 1.08, 0.12) * s, yaw, Vector3(1.4, 0.8, 0.6))
	a._put(keys["black"], a._cyl(0.0, 0.06 * s, 0.22 * s, 5), base + turn * Vector3(0, 1.07, 0.26) * s, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for side: float in [-1.0, 1.0]:
		a._put(keys["pink"], a._bead(0.05 * s), base + turn * Vector3(side * 0.12, 1.16, 0.12) * s)
		a._put(keys["black"], a._box(Vector3(0.06, 0.45, 0.18) * s), base + turn * Vector3(side * 0.33, 0.62, 0.0) * s, yaw, Vector3.ONE, Vector3(0, 0, side * 0.25))
		a._put(keys["feet"], a._box(Vector3(0.12, 0.05, 0.2) * s), base + turn * Vector3(side * 0.1, 0.03, 0.1) * s, yaw)


# --- Winelands Farm (South Africa) ----------------------------------------------------------------

static func _winelands_farm(a: Arena3D) -> void:
	# A winelands farm: a whitewashed thatched farmhouse with a curving gable and green shutters, oaks,
	# rows of vines across the slopes, aloes with orange flower candles and protea bushes, a braai,
	# penguins among granite boulders on a little beach by the sea, and jagged blue mountains beyond.
	var keys := {"white": a._toon("wf_white", Color("fbfaf4"), 0.06), "plinth": a._toon("wf_plinth", Color("d8d2c4"), 0.03),
		"thatch": a._toon("wf_thatch", Color("b08a50"), 0.06), "thatch_dark": a._toon("wf_thatch_dark", Color("8a6a3a"), 0.03),
		"green": a._toon("wf_green", Color("2a6a4a"), 0.03), "door": a._toon("wf_door", Color("6a3a1e"), 0.03),
		"glass": a._toon("wf_glass", Color("2a3440"), 0.0), "step": a._toon("wf_step", Color("b8b0a0"), 0.03)}
	gable_farmhouse(a, Vector3(0, 0, -25.0), PI, keys)
	var bark := a._toon("wf_bark", Color("5a4434"), 0.04)
	var oak := [a._toon("wf_oak_a", Color("3a7a3a"), 0.05), a._toon("wf_oak_b", Color("4a8a42"), 0.05)]
	for at: Vector3 in [Vector3(-12.5, 0, -21.0), Vector3(12.5, 0, -21.5), Vector3(-26.0, 0, -12.0), Vector3(26.0, 0, -10.0)]:
		a._round_tree(at, a._rng.randf_range(2.4, 2.8), bark, oak)
	# Rows of vines across the slopes either side.
	var vines := {"vine": a._toon("wf_vine", Color("4a8a3a"), 0.05), "vine_top": a._toon("wf_vine_top", Color("5a9a42"), 0.04),
		"post": a._toon("wf_post", Color("8a7050"), 0.0), "grape": a._toon("wf_grape", Color("5a2a5a"), 0.0)}
	for side: float in [-1.0, 1.0]:
		for k in 8:
			var z := -14.0 - k * 4.0
			vine_row(a, Vector3(side * 16.0, 0, z), Vector3(side * (38.0 + k * 1.5), 0, z), vines)
	for k in 6:
		var z := -34.0 - k * 4.0
		vine_row(a, Vector3(-12.0, 0, z), Vector3(12.0, 0, z), vines)
	# Aloes and protea bushes round the yard, kept off the tables.
	var aloe_leaf := a._toon("wf_aloe", Color("6a9a8a"), 0.04)
	var aloe_flower := a._toon("wf_aloe_flower", Color("f0702a"), 0.03)
	for at: Vector3 in [Vector3(-16.0, 0, -6.0), Vector3(16.5, 0, -7.0), Vector3(-15.0, 0, 15.0), Vector3(28.0, 0, 4.0), Vector3(-29.0, 0, 3.0)]:
		aloe(a, at, a._rng.randf_range(1.2, 1.5), aloe_leaf, aloe_flower)
	var bush := a._toon("wf_bush", Color("7a9a7a"), 0.05)
	var blooms := [a._toon("wf_protea_pink", Color("f070a0"), 0.03), a._toon("wf_protea_cream", Color("f6e6d0"), 0.03), a._toon("wf_protea_coral", Color("f08a6a"), 0.03)]
	var cone := a._toon("wf_protea_cone", Color("f8e0d0"), 0.0)
	for at: Vector3 in [Vector3(-18.5, 0, -12.5), Vector3(18.5, 0, -13.0), Vector3(-6.0, 0, -16.0), Vector3(7.0, 0, -16.5), Vector3(20.0, 0, 16.0)]:
		if a._off_tables(at, 1.2):
			protea_bush(a, at, a._rng.randf_range(1.1, 1.3), bush, blooms, cone)
	# A brick braai with glowing coals and chairs round it.
	var braai := Vector3(17.0, 0, 11.5)
	var brick := a._toon("wf_brick", Color("b8603a"), 0.05)
	a._put(brick, a._box(Vector3(3.2, 1.2, 1.6)), braai + Vector3(0, GROUND_Y + 0.6, 0), -0.5)
	a._put(brick, a._box(Vector3(0.4, 2.6, 1.6)), braai + Vector3(0, GROUND_Y + 1.3, 0) + Vector3(cos(-0.5), 0, -sin(-0.5)) * 1.4, -0.5)
	a._put(a._glow("wf_coals", Color("ff7a2a"), 1.6), a._box(Vector3(2.4, 0.12, 1.2)), braai + Vector3(0, GROUND_Y + 1.25, 0), -0.5)
	a._put(a._toon("wf_grill", Color("2a2428"), 0.0), a._box(Vector3(2.5, 0.06, 1.3)), braai + Vector3(0, GROUND_Y + 1.42, 0), -0.5)
	for k in 3:
		var at := braai + Vector3(-2.4 + k * 1.6, 0, 2.6 - absf(k - 1) * 0.8)
		a._put(keys["green"], a._box(Vector3(0.7, 0.5, 0.7)), at + Vector3(0, GROUND_Y + 0.55, 0), k * 0.4)
		a._put(keys["green"], a._box(Vector3(0.7, 0.7, 0.1)), at + Vector3(0, GROUND_Y + 1.0, 0.3), k * 0.4)
	# The little beach: sand, sea and granite boulders with penguins.
	var sand := a._toon("wf_sand", Color("f2e6c8"), 0.0)
	var sea := a._toon("wf_sea", Color("3a90c8"), 0.0)
	var foam := a._toon("wf_foam", Color("f4fbff"), 0.0)
	a._put(sand, a._cyl(13.0, 13.0, 0.06, 24), Vector3(-30.0, GROUND_Y + 0.03, 14.0), 0.0, Vector3(1.0, 1.0, 1.2))
	a._put(sea, a._box(Vector3(40.0, 0.07, 80.0)), Vector3(-58.0, GROUND_Y + 0.04, 10.0))
	for k in 6:
		a._put(foam, a._box(Vector3(0.6, 0.09, 4.0)), Vector3(-39.0 - (k % 2) * 0.6, GROUND_Y + 0.06, -4.0 + k * 6.0), a._rng.randf_range(-0.2, 0.2))
	var rocks := [a._toon("wf_rock_a", Color("a8a4a0"), 0.06), a._toon("wf_rock_b", Color("98948e"), 0.06)]
	for spot: Array in [[Vector3(-27.0, 0, 7.0), 2.4], [Vector3(-30.0, 0, 10.0), 1.8], [Vector3(-33.0, 0, 16.0), 2.8], [Vector3(-25.5, 0, 18.0), 1.6], [Vector3(-36.0, 0, 6.0), 2.0]]:
		var at: Vector3 = spot[0]
		var r: float = spot[1]
		a._put(rocks[int(r * 10.0) % 2], a._bead(r), at + Vector3(0, GROUND_Y + r * 0.45, 0), a._rng.randf() * TAU, Vector3(1.2, 0.85, 1.0))
	var pen := {"black": a._toon("wf_penguin_black", Color("1e1c22"), 0.04), "white": a._toon("wf_penguin_white", Color("fbfaf6"), 0.03),
		"pink": a._toon("wf_penguin_pink", Color("f08aa0"), 0.0), "feet": a._toon("wf_penguin_feet", Color("2a2428"), 0.0)}
	for spot: Array in [[Vector3(-23.5, 0, 11.0), 1.2], [Vector3(-24.5, 0, 13.5), 0.9], [Vector3(-27.0, 0, 13.0), 0.5], [Vector3(-22.0, 0, 15.5), 1.6], [Vector3(-29.0, 0, 19.5), 0.8]]:
		beach_penguin(a, spot[0], spot[1], 1.35, pen)
	# Jagged blue mountains and green foothills beyond the farm.
	var hills := [a._toon("wf_hill_a", Color("6a9a5a"), 0.0), a._toon("wf_hill_b", Color("5a8a52"), 0.0)]
	a._put(hills[0], ball(), Vector3(-30.0, GROUND_Y - 3.0, -70.0), 0.0, Vector3(40.0, 11.0, 18.0))
	a._put(hills[1], ball(), Vector3(32.0, GROUND_Y - 3.0, -74.0), 0.6, Vector3(42.0, 12.0, 18.0))
	var peaks := [a._toon("wf_peak_a", Color("7a80b8"), 0.0), a._toon("wf_peak_b", Color("6a72a8"), 0.0), a._toon("wf_peak_c", Color("8a8ec0"), 0.0)]
	for k in 9:
		var at := Vector3(-90.0 + k * 22.0 + a._rng.randf_range(-5.0, 5.0), 0, -112.0 - a._rng.randf_range(0.0, 14.0))
		var h := a._rng.randf_range(22.0, 34.0)
		a._put(peaks[k % 3], a._cyl(0.0, a._rng.randf_range(16.0, 22.0), h, 6), at + Vector3(0, GROUND_Y + h * 0.5, 0), a._rng.randf() * TAU, Vector3(1.3, 1.0, 0.8))
	far_hills(a, [a._toon("wf_far_a", Color("9ab0c8"), 0.0), a._toon("wf_far_b", Color("8aa0b8"), 0.0)], 8, 82.0, 95.0, 4.0, 7.0, true)


## The side outline of a fishing canoe (XY, x along its length, `l` long): a flat run of keel that
## sweeps up into a tall pointed prow and stern.
static func canoe_outline(l: float, h: float) -> PackedVector2Array:
	var hl := l * 0.5
	return PackedVector2Array([Vector2(-hl * 0.84, 0.0), Vector2(hl * 0.84, 0.0), Vector2(hl, h * 0.45), Vector2(hl * 1.12, h * 1.45), Vector2(hl * 0.96, h),
		Vector2(-hl * 0.96, h), Vector2(-hl * 1.12, h * 1.45), Vector2(-hl, h * 0.45)])


## A painted fishing canoe at `at` along `yaw`: a long dugout with swept-up ends, a tarred bottom and
## bold bands of paint along each side, seats across it and a rolled net with orange floats.
static func painted_canoe(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary, paint: Array) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	var l := 10.0 * s
	var h := 1.2 * s
	var beam := 1.5 * s
	a._put(keys["hull"], a._slab(canoe_outline(l, h), beam, 0.06), base, yaw)
	a._put(keys["tar"], a._box(Vector3(l * 0.86, 0.34 * s, beam + 0.05)), base + turn * Vector3(0, 0.17 * s, 0), yaw)
	for side: float in [-1.0, 1.0]:
		var z := side * (beam * 0.5 + 0.02)
		a._put(paint[0], a._box(Vector3(l * 0.9, 0.24 * s, 0.05)), base + turn * Vector3(0, 0.95 * s, z), yaw)
		a._put(paint[1], a._box(Vector3(l * 0.88, 0.18 * s, 0.05)), base + turn * Vector3(0, 0.62 * s, z), yaw)
		for k in 6:
			a._put(paint[2], a._box(Vector3(0.36, 0.36, 0.06) * s), base + turn * Vector3(-l * 0.32 + k * l * 0.13, 0.62 * s, z * 1.01), yaw, Vector3.ONE, Vector3(0, 0, PI / 4.0))
		a._put(paint[0], a._box(Vector3(0.5, 0.5, 0.06) * s), base + turn * Vector3(l * 0.4, 0.8 * s, z * 1.02), yaw, Vector3.ONE, Vector3(0, 0, PI / 4.0))
	a._put(keys["inside"], a._box(Vector3(l * 0.86, 0.06, beam - 0.3 * s)), base + turn * Vector3(0, h + 0.01, 0), yaw)
	for k in 3:
		a._put(keys["hull"], a._box(Vector3(0.3 * s, 0.12 * s, beam)), base + turn * Vector3(-l * 0.25 + k * l * 0.25, h + 0.05, 0), yaw)
	a._put(keys["net"], a._capsule(0.4 * s, 1.8 * s), base + turn * Vector3(l * 0.12, h + 0.25 * s, 0), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	for k in 4:
		a._put(keys["float"], a._bead(0.16 * s), base + turn * Vector3(l * 0.12 - 0.6 * s + k * 0.4 * s, h + 0.62 * s, 0.1 * s))


## A round clay fish-smoking oven with trays of fish stacked on top and smoke curling up.
static func smoke_oven(a: Arena3D, at: Vector3, keys: Dictionary) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["clay"], a._cyl(1.25, 1.35, 1.1, 12), base + Vector3(0, 0.55, 0))
	a._put(keys["shade"], a._box(Vector3(0.8, 0.5, 0.2)), base + Vector3(0, 0.3, 1.25))
	for k in 3:
		a._put(keys["tray"], a._box(Vector3(2.4, 0.12, 2.4)), base + Vector3(0, 1.16 + k * 0.22, 0), k * 0.1)
	for k in 6:
		var ang := TAU * k / 6.0
		a._put(keys["fish"], a._capsule(0.12, 0.6), base + Vector3(cos(ang) * 0.6, 1.8, sin(ang) * 0.6), -ang, Vector3(1.0, 1.0, 0.6), Vector3(0, 0, PI / 2.0))
	for k in 4:
		a._put(keys["smoke"], a._bead(0.45 - k * 0.06), base + Vector3(sin(k * 1.7) * 0.4, 2.4 + k * 0.7, cos(k * 1.3) * 0.3))


## A cocoa tree: a short trunk under a dense glossy crown, big ridged pods growing straight from the
## trunk and boughs in gold, orange and maroon.
static func cocoa_tree(a: Arena3D, at: Vector3, s: float, bark: String, crowns: Array, pods: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(bark, a._tube([base, base + Vector3(0.2, 1.4, 0.1) * s, base + Vector3(0.0, 2.6, 0.0) * s], 0.22 * s, 6, 0.7), Vector3.ZERO)
	for k in 3:
		var ang := TAU * k / 3.0 + a._rng.randf()
		a._put(crowns[k % crowns.size()], ball(), base + Vector3(cos(ang) * 0.9, 3.2 + (k % 2) * 0.4, sin(ang) * 0.9) * s, ang, Vector3(1.6, 1.2, 1.5) * s)
	for k in 6:
		var ang := TAU * k / 6.0
		a._put(pods[k % pods.size()], a._bead(0.22 * s), base + Vector3(cos(ang) * 0.24, 0.8 + (k % 3) * 0.45, sin(ang) * 0.24) * s, ang, Vector3(0.9, 1.7, 0.9))


# --- Canoe Beach (Ghana) --------------------------------------------------------------------------

static func _canoe_beach(a: Arena3D) -> void:
	# A fishing beach: long dugout canoes painted in bold bands drawn up on the sand and riding the
	# surf, nets heaped with orange floats, coconut palms, round clay ovens smoking fish under a shade
	# roof, cocoa trees and racks of cocoa beans drying in the sun, little painted houses, and the
	# Atlantic rolling in with more canoes out on the water.
	var keys := {"hull": a._toon("cb_hull", Color("8a5a34"), 0.05), "tar": a._toon("cb_tar", Color("2a2220"), 0.03),
		"inside": a._toon("cb_inside", Color("5a3a22"), 0.0), "net": a._toon("cb_net", Color("2a6a5a"), 0.04),
		"float": a._toon("cb_float", Color("f07a1a"), 0.02), "clay": a._toon("cb_clay", Color("b8603a"), 0.05),
		"shade": a._toon("cb_shade", Color("2a1c18"), 0.0), "tray": a._toon("cb_tray", Color("c8a060"), 0.03),
		"fish": a._toon("cb_fish", Color("a8783a"), 0.02), "smoke": a._toon("cb_smoke", Color("d8d4d0"), 0.0)}
	var red := a._toon("cb_red", Color("d8342a"), 0.0)
	var gold := a._toon("cb_gold", Color("f6c020"), 0.0)
	var green := a._toon("cb_green", Color("1e8a4a"), 0.0)
	var blue := a._toon("cb_blue", Color("2a5ac8"), 0.0)
	var white := a._toon("cb_white", Color("fbfaf4"), 0.0)
	var paints := [[gold, red, white], [blue, gold, red], [red, white, green], [green, gold, blue], [white, blue, gold]]
	# The sea behind the beach, its surf, and canoes on the sand and out on the water.
	a._put(a._toon("cb_shallow", Color("3aa8c8"), 0.0), a._box(Vector3(260.0, 0.08, 30.0)), Vector3(0, GROUND_Y + 0.04, -42.0))
	a._put(a._toon("cb_deep", Color("1f6aa8"), 0.0), a._box(Vector3(260.0, 0.07, 110.0)), Vector3(0, GROUND_Y + 0.025, -112.0))
	var foam := a._toon("cb_foam", Color("f4fbff"), 0.0)
	for k in 30:
		var x := -64.0 + k * 4.4 + a._rng.randf_range(-1.0, 1.0)
		a._put(foam, a._box(Vector3(3.8, 0.1, 0.6)), Vector3(x, GROUND_Y + 0.07, -27.4 + sin(x * 0.3) * 0.5), a._rng.randf_range(-0.12, 0.12))
		a._put(foam, a._box(Vector3(3.0, 0.1, 0.5)), Vector3(x + 2.0, GROUND_Y + 0.07, -36.0 + sin(x * 0.2) * 1.0), a._rng.randf_range(-0.2, 0.2))
	var n := 0
	for spot: Array in [[Vector3(-14.0, 0, -18.0), 0.25, 1.0], [Vector3(-3.5, 0, -21.0), -0.15, 1.05], [Vector3(8.0, 0, -19.0), 0.2, 1.0], [Vector3(18.0, 0, -16.5), -0.35, 0.95],
			[Vector3(-22.0, 0, -11.0), 1.2, 0.9], [Vector3(-12.0, 0, -44.0), 0.1, 0.9], [Vector3(14.0, 0, -52.0), -0.2, 0.9], [Vector3(-34.0, 0, -60.0), 0.3, 0.8]]:
		painted_canoe(a, spot[0], spot[1], spot[2], keys, paints[n % paints.size()])
		n += 1
	# Coconut palms along the beach.
	var trunk := a._toon("cb_trunk", Color("a8805a"), 0.04)
	var frond := a._toon("cb_frond", Color("3aa04a"), 0.04)
	var nut := a._toon("cb_nut", Color("6a4a2a"), 0.03)
	for at: Vector3 in [Vector3(-26.0, 0, -18.0), Vector3(-10.0, 0, -26.0), Vector3(3.0, 0, -25.0), Vector3(25.0, 0, -22.0), Vector3(-31.0, 0, 6.0), Vector3(31.0, 0, 4.0), Vector3(14.0, 0, -26.5)]:
		a._palm(at, a._rng.randf_range(7.0, 8.5), trunk, frond, nut)
	# Fish-smoking ovens under a shade roof on the right.
	for at: Vector3 in [Vector3(20.0, 0, -4.0), Vector3(24.0, 0, -8.0)]:
		smoke_oven(a, at, keys)
	var post := a._toon("cb_post", Color("6a4a2a"), 0.03)
	var tin := a._toon("cb_tin", Color("a8a8a4"), 0.05)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			a._put(post, a._cyl(0.1, 0.12, 3.6, 5), Vector3(22.0 + sx * 3.6, GROUND_Y + 1.8, -6.0 + sz * 3.6))
	a._put(tin, a._box(Vector3(8.4, 0.16, 8.4)), Vector3(22.0, GROUND_Y + 3.65, -6.0), 0.0, Vector3.ONE, Vector3(0.12, 0, 0))
	# Cocoa trees and racks of beans drying on the left.
	var bark := a._toon("cb_bark", Color("6a4a34"), 0.04)
	var crowns := [a._toon("cb_leaf_a", Color("2f7a3a"), 0.05), a._toon("cb_leaf_b", Color("3a8a42"), 0.05), a._toon("cb_leaf_new", Color("a8583a"), 0.05)]
	var pods := [a._toon("cb_pod_gold", Color("f2b420"), 0.03), a._toon("cb_pod_orange", Color("f07a1a"), 0.03), a._toon("cb_pod_maroon", Color("8a2a3a"), 0.03)]
	for at: Vector3 in [Vector3(-27.0, 0, -6.0), Vector3(-30.0, 0, -12.0), Vector3(-24.0, 0, 13.0), Vector3(-33.0, 0, 0.0)]:
		cocoa_tree(a, at, a._rng.randf_range(1.3, 1.6), bark, crowns, pods)
	var mat := a._toon("cb_mat", Color("d8b878"), 0.03)
	var beans := a._toon("cb_beans", Color("6a3a22"), 0.0)
	for at: Vector3 in [Vector3(-19.0, 0, -4.0), Vector3(-19.5, 0, 3.5)]:
		if not a._off_tables(at, 0.6):
			continue
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				a._put(post, a._cyl(0.08, 0.08, 1.0, 4), at + Vector3(sx * 1.8, GROUND_Y + 0.5, sz * 0.9))
		a._put(mat, a._box(Vector3(4.2, 0.12, 2.2)), at + Vector3(0, GROUND_Y + 1.05, 0))
		a._put(beans, a._box(Vector3(3.8, 0.1, 1.8)), at + Vector3(0, GROUND_Y + 1.15, 0))
		for k in 3:
			a._put(beans, a._bead(0.4), at + Vector3(-1.2 + k * 1.2, GROUND_Y + 1.2, 0), 0.0, Vector3(1.0, 0.4, 0.8))
	# Little painted houses with tin roofs behind the trees on both sides.
	var walls := [a._toon("cb_wall_blue", Color("5ab0d8"), 0.06), a._toon("cb_wall_pink", Color("f09aa0"), 0.06), a._toon("cb_wall_yellow", Color("f6d070"), 0.06)]
	for k in 6:
		var side := -1.0 if k < 3 else 1.0
		var at := Vector3(side * (34.0 + (k % 3) * 2.0), 0, -16.0 + (k % 3) * 11.0)
		var h := 3.2
		a._put(walls[k % 3], a._box(Vector3(5.0, h, 6.0)), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		a._put(tin, roof(2.9, 3.4, [[2.9, 1.2]]), at + Vector3(0, GROUND_Y + h, 0), PI / 2.0)
		a._put(keys["shade"], a._box(Vector3(0.12, 2.0, 1.1)), at + Vector3(-side * 2.52, GROUND_Y + 1.0, 0.0))
	var far := [a._toon("cb_head_a", Color("4a8a4a"), 0.0), a._toon("cb_head_b", Color("5a9a52"), 0.0)]
	a._put(far[0], ball(), Vector3(90.0, GROUND_Y - 2.0, -120.0), 0.4, Vector3(50.0, 12.0, 20.0))
	a._put(far[1], ball(), Vector3(-110.0, GROUND_Y - 2.0, -130.0), 1.2, Vector3(40.0, 9.0, 16.0))


## A round highland house: an earth wall with a painted band and a door, under a tall cone of
## thatch with a little clay pot on its tip, a stick fence round its yard.
static func round_house(a: Arena3D, at: Vector3, s: float, keys: Dictionary, wall: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var r := 2.4 * s
	var h := 2.4 * s
	a._put(wall, a._cyl(r, r * 1.04, h, 14), base + Vector3(0, h * 0.5, 0))
	a._put(keys["band"], a._cyl(r * 1.045, r * 1.06, 0.4 * s, 14), base + Vector3(0, 0.3 * s, 0))
	a._put(keys["thatch"], a._cyl(0.15 * s, r * 1.38, 3.6 * s, 14), base + Vector3(0, h + 1.7 * s, 0))
	a._put(keys["thatch_dark"], a._cyl(r * 1.38, r * 1.42, 0.25 * s, 14), base + Vector3(0, h - 0.05 * s, 0))
	a._put(keys["clay"], a._bead(0.28 * s), base + Vector3(0, h + 3.6 * s, 0), 0.0, Vector3(1.0, 0.8, 1.0))
	var dir := Vector3(-at.x, 0, -at.z).normalized()
	var yaw := atan2(dir.x, dir.z)
	a._put(keys["shade"], a._slab(round_arch(1.1, 1.9, 8), 0.2), base + dir * (r - 0.04), yaw)
	a._put(keys["door"], a._box(Vector3(1.4, 0.2, 0.3)), base + dir * (r + 0.05) + Vector3(0, 2.0, 0), yaw)
	for k in 16:
		var ang := TAU * k / 16.0
		if Vector3(cos(ang), 0, sin(ang)).dot(dir) > 0.86:
			continue
		a._put(keys["stick"], a._cyl(0.05, 0.06, 1.0, 4), base + Vector3(cos(ang), 0, sin(ang)) * r * 1.65 + Vector3(0, 0.5, 0))


## A eucalyptus: a tall pale trunk with a slender, tall crown of blue-green leaves.
static func eucalyptus(a: Arena3D, at: Vector3, h: float, bark: String, leaves: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var top := base + Vector3(a._rng.randf_range(-0.3, 0.3), h, a._rng.randf_range(-0.3, 0.3))
	a._put(bark, a._tube([base, base.lerp(top, 0.5), top], 0.2, 6, 0.6), Vector3.ZERO)
	for k in 3:
		a._put(leaves[k % leaves.size()], ball(), base.lerp(top, 0.62 + k * 0.14) + Vector3(a._rng.randf_range(-0.4, 0.4), 0, a._rng.randf_range(-0.4, 0.4)), a._rng.randf() * TAU, Vector3(1.3 - k * 0.25, 1.8, 1.2 - k * 0.2))


## A flat-topped highland mountain: steep sides of rock in tiers with a green cap.
static func amba(a: Arena3D, at: Vector3, r: float, h: float, rock: String, cap: String) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var yaw := a._rng.randf() * TAU
	a._put(rock, a._cyl(r * 0.82, r, h * 0.55, 9), base + Vector3(0, h * 0.275, 0), yaw, Vector3(1.3, 1.0, 0.8))
	a._put(rock, a._cyl(r * 0.6, r * 0.78, h * 0.45, 9), base + Vector3(0, h * 0.775, 0), yaw + 0.3, Vector3(1.3, 1.0, 0.8))
	a._put(cap, a._cyl(r * 0.62, r * 0.62, h * 0.06, 9), base + Vector3(0, h + h * 0.02, 0), yaw + 0.3, Vector3(1.3, 1.0, 0.8))


## A gelada sitting at `at` facing `yaw`: a long golden-brown mane over its shoulders, a dark face
## and the bright red patch on its chest.
static func field_gelada(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["fur"], a._bead(0.5 * s), base + turn * Vector3(0, 0.55, 0) * s, yaw, Vector3(1.0, 1.15, 0.9))
	a._put(keys["mane"], a._bead(0.56 * s), base + turn * Vector3(0, 0.95, -0.1) * s, yaw, Vector3(1.15, 0.9, 1.0))
	a._put(keys["red"], a._bead(0.2 * s), base + turn * Vector3(0, 0.75, 0.38) * s, yaw, Vector3(1.0, 1.3, 0.4))
	a._put(keys["fur"], a._bead(0.26 * s), base + turn * Vector3(0, 1.35, 0.12) * s)
	a._put(keys["face"], a._bead(0.15 * s), base + turn * Vector3(0, 1.3, 0.34) * s, yaw, Vector3(1.0, 1.1, 1.0))
	for side: float in [-1.0, 1.0]:
		a._put(keys["fur"], a._cyl(0.08 * s, 0.1 * s, 0.6 * s, 5), base + turn * Vector3(side * 0.35, 0.35, 0.2) * s, yaw, Vector3.ONE, Vector3(0.3, 0, 0))
		a._put(keys["fur"], a._bead(0.16 * s), base + turn * Vector3(side * 0.28, 0.12, 0.38) * s, yaw, Vector3(1.0, 0.6, 1.4))
	a._put(keys["fur"], a._tube([base + turn * Vector3(0, 0.2, -0.4) * s, base + turn * Vector3(0, 0.05, -0.9) * s, base + turn * Vector3(0.2, 0.05, -1.3) * s], 0.07 * s, 4), Vector3.ZERO)


# --- Highland Village (Ethiopia) ------------------------------------------------------------------

static func _highland_village(a: Arena3D) -> void:
	# A highland village: round earth houses under tall cones of thatch with stick fences, a coffee
	# ceremony laid out on fresh grass with a clay pot on glowing coals, woven baskets, eucalyptus
	# trees, geladas sitting on the rocks, terraces of golden teff, and steep flat-topped mountains
	# beyond.
	var keys := {"band": a._toon("hv_band", Color("a82a6a"), 0.03), "thatch": a._toon("hv_thatch", Color("c8a060"), 0.06),
		"thatch_dark": a._toon("hv_thatch_dark", Color("9a7840"), 0.03), "clay": a._toon("hv_clay", Color("6a3a24"), 0.03),
		"shade": a._toon("hv_shade", Color("2a1c16"), 0.0), "door": a._toon("hv_lintel", Color("6a4a2a"), 0.03),
		"stick": a._toon("hv_stick", Color("8a6a44"), 0.0)}
	var walls := [a._toon("hv_wall_earth", Color("c8885a"), 0.06), a._toon("hv_wall_white", Color("f2ead8"), 0.06), a._toon("hv_wall_ochre", Color("d8a868"), 0.06)]
	var n := 0
	for at: Vector3 in [Vector3(-20.0, 0, -14.0), Vector3(-9.0, 0, -22.0), Vector3(8.0, 0, -23.0), Vector3(20.0, 0, -15.0), Vector3(-27.0, 0, 4.0), Vector3(27.0, 0, 2.0), Vector3(0.0, 0, -32.0)]:
		round_house(a, at, a._rng.randf_range(1.0, 1.15), keys, walls[n % walls.size()])
		n += 1
	# The coffee ceremony out front on the right: grass strewn on the ground, a low stool, a tray of
	# little cups, the clay pot on a brazier of glowing coals and a basket of popcorn.
	var spot := Vector3(17.5, 0, 11.0)
	var grass := a._toon("hv_grass", Color("5aa040"), 0.0)
	for k in 14:
		a._put(grass, a._box(Vector3(0.12, 0.04, 1.6)), spot + Vector3(-2.4 + k * 0.35, GROUND_Y + 0.02, a._rng.randf_range(-0.8, 0.8)), a._rng.randf_range(-0.8, 0.8))
	var wood := a._toon("hv_wood", Color("6a4a2a"), 0.03)
	a._put(wood, a._cyl(1.2, 1.1, 0.5, 12), spot + Vector3(0, GROUND_Y + 0.25, 0))
	var cup := a._toon("hv_cup", Color("fbfaf4"), 0.02)
	for k in 6:
		a._put(cup, a._cyl(0.17, 0.12, 0.22, 8), spot + Vector3(-0.6 + (k % 3) * 0.6, GROUND_Y + 0.61, -0.3 + (k / 3) * 0.6))
	var brazier := spot + Vector3(-2.0, 0, 1.2)
	a._put(keys["clay"], a._cyl(0.6, 0.45, 0.6, 10), brazier + Vector3(0, GROUND_Y + 0.3, 0))
	a._put(a._glow("hv_coals", Color("ff7a2a"), 1.8), a._cyl(0.5, 0.5, 0.1, 10), brazier + Vector3(0, GROUND_Y + 0.62, 0))
	var pot := brazier + Vector3(0, GROUND_Y + 0.65, 0)
	a._put(a._toon("hv_jebena", Color("2a2220"), 0.04), a._lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.4, 0.05), Vector2(0.5, 0.35), Vector2(0.38, 0.65), Vector2(0.14, 0.82), Vector2(0.12, 1.3), Vector2(0.18, 1.42), Vector2(0.0, 1.42)]), 12), pot)
	a._put(a._toon("hv_jebena", Color("2a2220"), 0.04), a._cyl(0.06, 0.1, 0.6, 5), pot + Vector3(0.4, 0.6, 0), 0.0, Vector3.ONE, Vector3(0, 0, -0.8))
	a._put(keys["band"], a._cyl(0.55, 0.42, 0.5, 10), spot + Vector3(1.9, GROUND_Y + 0.25, 1.2))
	a._put(a._toon("hv_popcorn", Color("fbf6e0"), 0.0), a._bead(0.48), spot + Vector3(1.9, GROUND_Y + 0.5, 1.2), 0.0, Vector3(1.0, 0.5, 1.0))
	# Tall woven baskets by the houses.
	var straw := a._toon("hv_straw", Color("e0c080"), 0.04)
	var dyes := [keys["band"], a._toon("hv_dye_saffron", Color("f0b030"), 0.0), a._toon("hv_dye_purple", Color("5a2a7a"), 0.0), a._toon("hv_dye_green", Color("2a8a4a"), 0.0)]
	for bp: Vector3 in [Vector3(-15.5, 0, -10.0), Vector3(15.0, 0, -11.0), Vector3(-22.0, 0, 9.5)]:
		a._put(straw, a._cyl(0.45, 0.7, 0.5, 10), bp + Vector3(0, GROUND_Y + 0.25, 0))
		a._put(straw, a._cyl(1.0, 0.45, 0.6, 12), bp + Vector3(0, GROUND_Y + 0.8, 0))
		a._put(straw, a._cyl(0.0, 1.05, 1.6, 12), bp + Vector3(0, GROUND_Y + 1.9, 0))
		for k in 3:
			a._put(dyes[k % dyes.size()], a._cyl(1.04 - k * 0.3, 1.06 - k * 0.3, 0.2, 12), bp + Vector3(0, GROUND_Y + 1.25 + k * 0.45, 0))
	# Eucalyptus trees about the village.
	var bark := a._toon("hv_bark", Color("d8d0c0"), 0.04)
	var leaves := [a._toon("hv_euc_a", Color("6a9a8a"), 0.05), a._toon("hv_euc_b", Color("7aa898"), 0.05)]
	for at: Vector3 in [Vector3(-14.0, 0, -26.0), Vector3(14.5, 0, -27.0), Vector3(-30.0, 0, -8.0), Vector3(31.0, 0, -9.0), Vector3(-25.0, 0, 16.0), Vector3(26.0, 0, 18.0)]:
		eucalyptus(a, at, a._rng.randf_range(8.0, 9.5), bark, leaves)
	# Geladas sitting on the rocks.
	var rock := [a._toon("hv_rock_a", Color("8a7a6a"), 0.06), a._toon("hv_rock_b", Color("9a8a78"), 0.06)]
	var gelada := {"fur": a._toon("hv_gelada", Color("a87a48"), 0.04), "mane": a._toon("hv_gelada_mane", Color("c8985a"), 0.04),
		"red": a._toon("hv_gelada_red", Color("e83a3a"), 0.0), "face": a._toon("hv_gelada_face", Color("3a2a24"), 0.0)}
	for spot2: Array in [[Vector3(-17.0, 0, -4.0), 1.2], [Vector3(-18.5, 0, 0.5), 1.7], [Vector3(16.5, 0, -3.5), -1.3], [Vector3(-12.0, 0, -15.0), 0.6], [Vector3(11.0, 0, -16.0), -0.6]]:
		var at: Vector3 = spot2[0]
		a._put(rock[int(absf(at.x)) % 2], a._bead(1.1), at + Vector3(0, GROUND_Y + 0.35, 0), a._rng.randf() * TAU, Vector3(1.3, 0.6, 1.1))
		field_gelada(a, at + Vector3(0, 0.62, 0), spot2[1], 1.05, gelada)
	# Terraces of golden teff on the slopes, and steep flat-topped mountains beyond.
	var tw := a._toon("hv_terrace", Color("8a7050"), 0.04)
	var fields := [a._toon("hv_teff_gold", Color("e0c060"), 0.0), a._toon("hv_teff_green", Color("8ab850"), 0.0), a._toon("hv_teff_pale", Color("d8c880"), 0.0)]
	terraces(a, Vector3(-24.0, 0, -50.0), 22.0, 7, 1.1, tw, fields, 0.7)
	terraces(a, Vector3(24.0, 0, -52.0), 22.0, 7, 1.1, tw, fields, 0.7)
	var cliff := [a._toon("hv_cliff_a", Color("8a6a5a"), 0.0), a._toon("hv_cliff_b", Color("7a6a5e"), 0.0)]
	var cap := a._toon("hv_cliff_cap", Color("6a9a5a"), 0.0)
	for k in 7:
		var at := Vector3(-90.0 + k * 30.0 + a._rng.randf_range(-6.0, 6.0), 0, -105.0 - a._rng.randf_range(0.0, 18.0))
		amba(a, at, a._rng.randf_range(12.0, 18.0), a._rng.randf_range(16.0, 24.0), cliff[k % 2], cap)
	far_hills(a, [a._toon("hv_far_a", Color("8aa880"), 0.0), a._toon("hv_far_b", Color("7a9a78"), 0.0)], 9, 72.0, 85.0, 4.0, 7.0, true)


## A giant baobab: a fat, smooth bottle of a trunk and a short crown of stubby branches with sparse
## tufts of leaves. `h` is the trunk's height.
static func baobab(a: Arena3D, at: Vector3, h: float, r: float, bark: String, leaves: Array) -> void:
	var base := at + Vector3(0, GROUND_Y, 0)
	var spin := a._rng.randf() * TAU
	a._put(bark, a._lathe(PackedVector2Array([Vector2(r * 1.1, 0.0), Vector2(r * 1.15, h * 0.2), Vector2(r, h * 0.55), Vector2(r * 0.72, h * 0.85), Vector2(r * 0.55, h), Vector2(0.0, h)]), 12), base, spin)
	var top := base + Vector3(0, h, 0)
	for k in 6:
		var ang := spin + TAU * k / 6.0
		var out := Vector3(cos(ang), 0, sin(ang))
		var tip := top + out * r * 1.4 + Vector3(0, r * 0.9 + (k % 2) * r * 0.4, 0)
		a._put(bark, a._tube([top - Vector3(0, 0.4, 0) + out * r * 0.3, top + out * r * 0.8 + Vector3(0, r * 0.4, 0), tip], r * 0.22, 5, 0.5), Vector3.ZERO)
		a._put(leaves[k % leaves.size()], ball(), tip + Vector3(0, 0.25, 0), ang, Vector3(1.0, 0.55, 0.9) * r * 0.75)
	a._put(leaves[0], ball(), top + Vector3(0, r * 0.9, 0), spin, Vector3(1.1, 0.5, 1.0) * r * 0.7)


## A zebu cart at `at` facing `yaw`: a grey humped zebu with lyre horns pulling a two-wheeled wooden
## cart under a hooped canvas cover.
static func zebu_cart(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	# The zebu.
	for k in 4:
		a._put(keys["zebu"], a._cyl(0.11, 0.1, 0.9, 5), base + turn * Vector3((k % 2 - 0.5) * 0.5, 0.45, 2.6 + (k / 2 - 0.5) * 1.2))
	a._put(keys["zebu"], a._bead(0.55), base + turn * Vector3(0, 1.2, 2.6), yaw, Vector3(0.85, 0.75, 1.5))
	a._put(keys["zebu_dark"], a._bead(0.32), base + turn * Vector3(0, 1.72, 3.1), yaw, Vector3(0.9, 1.0, 0.9))
	a._put(keys["zebu"], a._bead(0.3), base + turn * Vector3(0, 1.3, 3.55), yaw, Vector3(0.8, 0.9, 1.4))
	a._put(keys["zebu"], a._bead(0.2), base + turn * Vector3(0, 1.0, 3.25), yaw, Vector3(0.9, 1.4, 0.6))
	for side: float in [-1.0, 1.0]:
		a._put(keys["horn"], a._tube([base + turn * Vector3(side * 0.15, 1.5, 3.55), base + turn * Vector3(side * 0.45, 1.85, 3.5), base + turn * Vector3(side * 0.35, 2.2, 3.45)], 0.07, 4, 0.4), Vector3.ZERO)
		a._put(keys["zebu"], a._cyl(0.0, 0.1, 0.3, 4), base + turn * Vector3(side * 0.28, 1.35, 3.45), yaw, Vector3(1.0, 1.0, 0.5), Vector3(0, 0, side * 1.3))
	a._put(keys["wood"], a._box(Vector3(0.12, 0.12, 1.6)), base + turn * Vector3(0, 1.05, 1.5), yaw)
	# The cart.
	a._put(keys["wood"], a._box(Vector3(1.6, 0.16, 2.4)), base + turn * Vector3(0, 0.95, 0.0), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["wood"], a._box(Vector3(0.1, 0.5, 2.4)), base + turn * Vector3(side * 0.78, 1.25, 0.0), yaw)
		a._put(keys["wheel"], a._cyl(0.7, 0.7, 0.14, 12), base + turn * Vector3(side * 0.95, 0.7, -0.1), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
		a._put(keys["wood"], a._cyl(0.18, 0.18, 0.18, 8), base + turn * Vector3(side * 0.95, 0.7, -0.1), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	a._put(keys["cover"], a._cyl(0.85, 0.85, 2.2, 12), base + turn * Vector3(0, 1.45, -0.1), yaw, Vector3(1.0, 1.0, 1.0), Vector3(PI / 2.0, 0, 0))
	a._put(keys["load"], a._box(Vector3(1.4, 0.5, 0.6)), base + turn * Vector3(0, 1.3, 1.2), yaw)


## A highland house facing along `yaw`: two tall storeys of red brick with a wooden balcony on posts
## across the front and a steep thatched roof.
static func brick_house(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 5.0
	var d := 4.0
	var h := 5.4
	var front := d * 0.5
	a._put(keys["brick"], a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["thatch"], roof(w * 0.5 + 0.4, front + 0.4, [[front + 0.4, 3.0]]), at + Vector3(0, GROUND_Y + h, 0), yaw)
	a._put(keys["wood"], a._box(Vector3(w + 0.2, 0.16, 1.4)), a._at(at, hf, hs, Vector3(0, 2.8, front + 0.7)), yaw)
	for k in 4:
		a._put(keys["wood"], a._box(Vector3(0.14, 2.8, 0.14)), a._at(at, hf, hs, Vector3(-w * 0.5 + 0.2 + k * (w - 0.4) / 3.0, 1.4, front + 1.3)), yaw)
	a._put(keys["wood"], a._box(Vector3(w + 0.2, 0.1, 0.1)), a._at(at, hf, hs, Vector3(0, 3.6, front + 1.35)), yaw)
	for k in 8:
		a._put(keys["wood"], a._box(Vector3(0.06, 0.7, 0.06)), a._at(at, hf, hs, Vector3(-w * 0.5 + 0.35 + k * (w - 0.7) / 7.0, 3.25, front + 1.35)), yaw)
	for side: float in [-1.0, 1.0]:
		a._put(keys["shutter"], a._box(Vector3(0.9, 1.4, 0.1)), a._at(at, hf, hs, Vector3(side * 1.3, 4.1, front + 0.02)), yaw)
		a._put(keys["shutter"], a._box(Vector3(0.9, 1.6, 0.1)), a._at(at, hf, hs, Vector3(side * 1.3, 1.0, front + 0.02)), yaw)


## A ring-tailed lemur sitting at `at` facing `yaw`, its long black-and-white tail curled up behind.
static func field_lemur(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	a._put(keys["grey"], a._bead(0.28 * s), base + turn * Vector3(0, 0.32, 0) * s, yaw, Vector3(0.9, 1.2, 0.85))
	a._put(keys["white"], a._bead(0.18 * s), base + turn * Vector3(0, 0.3, 0.12) * s, yaw, Vector3(0.9, 1.3, 0.5))
	a._put(keys["grey"], a._bead(0.18 * s), base + turn * Vector3(0, 0.72, 0.05) * s)
	a._put(keys["white"], a._bead(0.12 * s), base + turn * Vector3(0, 0.7, 0.16) * s, yaw, Vector3(1.0, 0.9, 0.8))
	a._put(keys["black"], a._bead(0.06 * s), base + turn * Vector3(0, 0.68, 0.27) * s)
	for side: float in [-1.0, 1.0]:
		a._put(keys["grey"], a._cyl(0.0, 0.07 * s, 0.14 * s, 4), base + turn * Vector3(side * 0.14, 0.88, 0.02) * s)
		a._put(keys["eye"], a._bead(0.04 * s), base + turn * Vector3(side * 0.07, 0.76, 0.2) * s)
	var pts: Array = []
	for k in 9:
		var t := k / 8.0
		pts.append(base + turn * Vector3(0, 0.15 + t * 1.3, -0.25 - sin(t * PI) * 0.35 + t * t * 0.4) * s)
	for k in 8:
		a._put(keys["black"] if k % 2 == 0 else keys["white"], a._tube([pts[k], pts[k + 1]], 0.07 * s, 6), Vector3.ZERO)


# --- Baobab Avenue (Madagascar) -------------------------------------------------------------------

static func _baobab_avenue(a: Arena3D) -> void:
	# A red-earth road running away between giant baobabs at sunset: zebu carts rolling along it,
	# tall brick highland houses with wooden balconies and steep thatch, ring-tailed lemurs sitting
	# on the stones, green rice terraces climbing the hills and a low warm sun over far ridges.
	var bark := a._toon("ba_bark", Color("9a7a68"), 0.06)
	var leaves := [a._toon("ba_leaf_a", Color("5a8a3a"), 0.04), a._toon("ba_leaf_b", Color("6a9a42"), 0.04)]
	# The road.
	var road := a._toon("ba_road", Color("a8482a"), 0.0)
	a._put(road, a._box(Vector3(7.0, 0.04, 130.0)), Vector3(0, GROUND_Y + 0.02, -76.0))
	a._put(road, a._cyl(7.5, 7.5, 0.04, 20), Vector3(0, GROUND_Y + 0.02, -12.0), 0.0, Vector3(1.6, 1.0, 0.6))
	# Giant baobabs in two rows along the road, getting smaller toward the horizon.
	for k in 8:
		var z := -16.0 - k * 9.0
		for side: float in [-1.0, 1.0]:
			var x := side * (7.5 + a._rng.randf_range(-0.6, 0.6))
			var shrink := 1.0 - k * 0.04
			baobab(a, Vector3(x, 0, z + side * 2.0), a._rng.randf_range(7.5, 9.0) * shrink, a._rng.randf_range(1.5, 1.9) * shrink, bark, leaves)
	for at: Vector3 in [Vector3(-24.0, 0, -6.0), Vector3(25.0, 0, -8.0), Vector3(-30.0, 0, 12.0), Vector3(31.0, 0, 10.0)]:
		baobab(a, at, a._rng.randf_range(7.0, 8.0), a._rng.randf_range(1.6, 1.9), bark, leaves)
	# Zebu carts on the road.
	var keys := {"zebu": a._toon("ba_zebu", Color("c8c0b8"), 0.04), "zebu_dark": a._toon("ba_zebu_hump", Color("8a8078"), 0.04),
		"horn": a._toon("ba_horn", Color("e8dcc0"), 0.0), "wood": a._toon("ba_wood", Color("7a5034"), 0.03),
		"wheel": a._toon("ba_wheel", Color("5a3a24"), 0.03), "cover": a._toon("ba_cover", Color("e8dcc0"), 0.05),
		"load": a._toon("ba_load", Color("d8b060"), 0.03)}
	zebu_cart(a, Vector3(-1.8, 0, -24.0), 0.0, keys)
	zebu_cart(a, Vector3(1.8, 0, -44.0), PI, keys)
	# Tall brick houses either side of the yard.
	var house := {"brick": a._toon("ba_brick", Color("b8583a"), 0.06), "thatch": a._toon("ba_thatch", Color("b89050"), 0.06),
		"wood": a._toon("ba_house_wood", Color("6a4428"), 0.03), "shutter": a._toon("ba_shutter", Color("2a6a5a"), 0.03)}
	for at: Vector3 in [Vector3(-18.0, 0, -15.0), Vector3(18.0, 0, -16.0), Vector3(-27.0, 0, -2.0)]:
		brick_house(a, at, atan2(at.x, at.z), house)
	# Ring-tailed lemurs sitting on flat stones.
	var stone := a._toon("ba_stone", Color("8a8078"), 0.05)
	var lemur := {"grey": a._toon("ba_lemur", Color("9a948e"), 0.04), "white": a._toon("ba_lemur_white", Color("fbfaf6"), 0.03),
		"black": a._toon("ba_lemur_black", Color("1e1c20"), 0.03), "eye": a._toon("ba_lemur_eye", Color("f6a020"), 0.0)}
	for spot: Array in [[Vector3(-15.0, 0, -3.0), 1.2], [Vector3(-16.0, 0, 1.0), 1.8], [Vector3(15.5, 0, -4.0), -1.4], [Vector3(-8.0, 0, -15.0), 0.4], [Vector3(9.0, 0, -15.5), -0.5]]:
		var at: Vector3 = spot[0]
		a._put(stone, a._cyl(0.8, 0.95, 0.4, 8), at + Vector3(0, GROUND_Y + 0.2, 0), a._rng.randf() * TAU)
		field_lemur(a, at + Vector3(0, 0.4, 0), spot[1], 1.4, lemur)
	# Rice terraces climbing the hills, and far ridges under the low sun.
	var tw := a._toon("ba_terrace", Color("8a5a3a"), 0.04)
	var paddies := [a._toon("ba_paddy_a", Color("6ab048"), 0.0), a._toon("ba_paddy_b", Color("8ac058"), 0.0), a._toon("ba_paddy_c", Color("7ab8b8"), 0.0)]
	terraces(a, Vector3(-34.0, 0, -42.0), 22.0, 7, 1.1, tw, paddies, 0.7)
	terraces(a, Vector3(34.0, 0, -44.0), 22.0, 7, 1.1, tw, paddies, 0.7)
	a._put(a._glow("ba_sun", Color("ffb050"), 1.3), a._sphere(14.0), Vector3(-18.0, GROUND_Y + 10.0, -170.0))
	var ridge := [a._toon("ba_ridge_a", Color("a86a6a"), 0.0), a._toon("ba_ridge_b", Color("9a6070"), 0.0)]
	for k in 6:
		var x := -110.0 + k * 44.0 + a._rng.randf_range(-6.0, 6.0)
		var h := a._rng.randf_range(8.0, 13.0)
		a._put(ridge[k % 2], a._cyl(18.0, 30.0, h, 9), Vector3(x, GROUND_Y + h * 0.5, -132.0 - a._rng.randf_range(0.0, 10.0)), a._rng.randf() * TAU, Vector3(1.4, 1.0, 0.5))
	far_hills(a, [a._toon("ba_far_a", Color("c88a6a"), 0.0), a._toon("ba_far_b", Color("b87a62"), 0.0)], 8, 75.0, 88.0, 3.0, 6.0, true)


## A wooden dhow facing along `yaw`: a long hull rising to a high square stern and a raked bow, two
## masts with their long sloping yards and furled sails, ropes to the quay and sacks on deck.
static func dhow(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	var l := 12.0 * s
	var outline := PackedVector2Array([Vector2(-l * 0.4, 0.0), Vector2(l * 0.32, 0.0), Vector2(l * 0.5, 1.1 * s), Vector2(l * 0.56, 2.3 * s), Vector2(l * 0.44, 1.7 * s),
		Vector2(-l * 0.4, 1.7 * s), Vector2(-l * 0.46, 2.6 * s), Vector2(-l * 0.5, 2.6 * s), Vector2(-l * 0.48, 0.8 * s)])
	a._put(keys["hull"], a._slab(outline, 2.6 * s, 0.08), base, yaw)
	a._put(keys["trim"], a._box(Vector3(l * 0.86, 0.22 * s, 2.66 * s)), base + turn * Vector3(-l * 0.02, 1.45 * s, 0), yaw)
	a._put(keys["deck"], a._box(Vector3(l * 0.82, 0.1, 2.3 * s)), base + turn * Vector3(-l * 0.02, 1.72 * s, 0), yaw)
	a._put(keys["hull"], a._box(Vector3(1.6 * s, 0.9 * s, 2.5 * s)), base + turn * Vector3(-l * 0.4, 2.1 * s, 0), yaw)
	for m: Array in [[l * 0.12, 6.0], [-l * 0.18, 4.5]]:
		var mx: float = m[0]
		var mh: float = m[1] * s
		a._put(keys["mast"], a._cyl(0.1 * s, 0.14 * s, mh, 6), base + turn * Vector3(mx, 1.7 * s + mh * 0.5, 0))
		a._put(keys["mast"], a._cyl(0.06 * s, 0.08 * s, mh * 1.2, 5), base + turn * Vector3(mx + 0.4 * s, 1.7 * s + mh * 0.82, 0), yaw, Vector3.ONE, Vector3(0, 0, -1.0))
		a._put(keys["sail"], a._capsule(0.22 * s, mh * 0.95), base + turn * Vector3(mx + 0.4 * s, 1.7 * s + mh * 0.76, 0.12 * s), yaw, Vector3.ONE, Vector3(0, 0, -1.0))
	for k in 3:
		a._put(keys["sack"], a._bead(0.4 * s), base + turn * Vector3(-l * 0.1 + k * 0.9 * s, 2.0 * s, (k % 2 - 0.5) * 0.7 * s), yaw, Vector3(1.0, 0.7, 0.8))


## A coral-stone house facing along `yaw`: pale plastered walls, wooden lattice screens over the
## windows, a carved door and a square wind tower with slatted openings on the roof.
static func wind_tower_house(a: Arena3D, at: Vector3, yaw: float, w: float, keys: Dictionary) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var d := 5.0
	var h := 4.2
	var front := d * 0.5
	a._put(keys["coral"], a._box(Vector3(w, h, d)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
	a._put(keys["coral"], a._box(Vector3(w + 0.2, 0.3, d + 0.2)), at + Vector3(0, GROUND_Y + h + 0.15, 0), yaw)
	for k in int(w / 1.0):
		a._put(keys["coral"], a._box(Vector3(0.4, 0.4, 0.3)), a._at(at, hf, hs, Vector3(-w * 0.5 + 0.5 + k * 1.0, h + 0.45, front - 0.05)), yaw)
	a._put(keys["door"], a._slab(round_arch(1.3, 2.4, 8), 0.14), a._at(at, hf, hs, Vector3(-w * 0.22, 0.0, front + 0.02)), yaw)
	for k in 3:
		a._put(keys["stud"], a._bead(0.06), a._at(at, hf, hs, Vector3(-w * 0.22 - 0.35 + k * 0.35, 1.3, front + 0.12)))
	var sx := w * 0.2
	a._put(keys["shade"], a._box(Vector3(1.6, 1.6, 0.1)), a._at(at, hf, hs, Vector3(sx, 2.3, front + 0.02)), yaw)
	for k in 5:
		a._put(keys["teak"], a._box(Vector3(0.08, 1.7, 0.12)), a._at(at, hf, hs, Vector3(sx - 0.7 + k * 0.35, 2.3, front + 0.08)), yaw)
		a._put(keys["teak"], a._box(Vector3(1.7, 0.08, 0.12)), a._at(at, hf, hs, Vector3(sx, 1.6 + k * 0.35, front + 0.08)), yaw)
	# The wind tower: a square shaft rising from the roof with tall slatted openings near the top.
	var tw := 1.8
	var tower := a._at(at, hf, hs, Vector3(w * 0.25, h, -0.6))
	a._put(keys["coral"], a._box(Vector3(tw, 3.2, tw)), tower + Vector3(0, 1.6, 0), yaw)
	for side: Vector3 in [hf, -hf, hs, -hs]:
		a._put(keys["shade"], a._box(Vector3(1.1, 1.6, 0.1)), tower + side * (tw * 0.5 + 0.02) + Vector3(0, 2.1, 0), atan2(side.x, side.z))
		for k in 3:
			a._put(keys["teak"], a._box(Vector3(0.1, 1.6, 0.14)), tower + side * (tw * 0.5 + 0.05) + Vector3(0, 2.1, 0) + Vector3(side.z, 0, -side.x) * (-0.35 + k * 0.35), atan2(side.x, side.z))
	a._put(keys["coral"], a._box(Vector3(tw + 0.3, 0.25, tw + 0.3)), tower + Vector3(0, 3.3, 0), yaw)


## A dromedary at `at` facing `yaw`, standing on long legs or kneeling to rest, with a woven saddle
## cloth over its hump.
static func field_camel(a: Arena3D, at: Vector3, yaw: float, s: float, keys: Dictionary, kneel: bool) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var base := at + Vector3(0, GROUND_Y, 0)
	var lift := 0.3 if kneel else 1.3
	if not kneel:
		for k in 4:
			a._put(keys["coat"], a._cyl(0.08 * s, 0.07 * s, 1.5 * s, 5), base + turn * Vector3((k % 2 - 0.5) * 0.5, 0.75, (k / 2 - 0.5) * 1.2) * s)
	else:
		for side: float in [-1.0, 1.0]:
			a._put(keys["coat"], a._capsule(0.14 * s, 1.4 * s), base + turn * Vector3(side * 0.35, 0.14, 0.1) * s, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	a._put(keys["coat"], a._bead(0.55 * s), base + turn * Vector3(0, lift + 0.55, 0) * s, yaw, Vector3(0.8, 0.75, 1.45))
	a._put(keys["coat"], a._bead(0.42 * s), base + turn * Vector3(0, lift + 1.0, -0.05) * s, yaw, Vector3(0.85, 0.85, 1.0))
	a._put(keys["cloth"], a._box(Vector3(1.0, 0.1, 0.8) * s), base + turn * Vector3(0, lift + 1.3, -0.05) * s, yaw, Vector3.ONE, Vector3(0, 0, 0))
	a._put(keys["tassel"], a._box(Vector3(1.04, 0.3, 0.12) * s), base + turn * Vector3(0, lift + 1.1, 0.25) * s, yaw)
	a._put(keys["tassel"], a._box(Vector3(1.04, 0.3, 0.12) * s), base + turn * Vector3(0, lift + 1.1, -0.35) * s, yaw)
	a._put(keys["coat"], a._tube([base + turn * Vector3(0, lift + 0.7, 0.75) * s, base + turn * Vector3(0, lift + 1.0, 1.2) * s, base + turn * Vector3(0, lift + 1.6, 1.35) * s], 0.18 * s, 6, 0.8), Vector3.ZERO)
	a._put(keys["coat"], a._bead(0.22 * s), base + turn * Vector3(0, lift + 1.7, 1.5) * s, yaw, Vector3(0.8, 0.8, 1.5))
	for side: float in [-1.0, 1.0]:
		a._put(keys["coat"], a._cyl(0.0, 0.06 * s, 0.14 * s, 4), base + turn * Vector3(side * 0.12, lift + 1.88, 1.4) * s)
	a._put(keys["coat"], a._cyl(0.03 * s, 0.04 * s, 0.6 * s, 4), base + turn * Vector3(0, lift + 0.6, -0.85) * s, yaw, Vector3.ONE, Vector3(-0.3, 0, 0))


## A low desert tent of dark woven wool, open along the front over rugs and cushions, a brass lantern
## glowing at its pole.
static func desert_tent(a: Arena3D, at: Vector3, yaw: float, keys: Dictionary, rugs: Array) -> void:
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := 8.0
	var d := 5.0
	for k in 3:
		for z: float in [-d * 0.5, 0.0, d * 0.5]:
			a._put(keys["pole"], a._cyl(0.08, 0.1, 2.6 - (0.5 if z > 0.0 else 0.0), 5), a._at(at, hf, hs, Vector3(-w * 0.4 + k * w * 0.4, 1.3 - (0.25 if z > 0.0 else 0.0), z)))
	a._put(keys["tent"], roof(w * 0.5 + 0.3, d * 0.5 + 0.6, [[0.6, 0.4], [d * 0.5 + 0.6, 0.6]]), a._at(at, hf, hs, Vector3(0, 2.1, 0)), yaw)
	a._put(keys["tent"], a._box(Vector3(w, 1.9, 0.12)), a._at(at, hf, hs, Vector3(0, 1.1, -d * 0.5)), yaw)
	for k in 3:
		a._put(keys["stripe"], a._box(Vector3(w + 0.1, 0.12, 0.14)), a._at(at, hf, hs, Vector3(0, 0.6 + k * 0.5, -d * 0.5)), yaw)
	for k in 3:
		var rug: Array = rugs[k % rugs.size()]
		a._put(rug[0], a._box(Vector3(2.4, 0.05, 3.6)), a._at(at, hf, hs, Vector3(-2.6 + k * 2.6, 0.025, 0.4)), yaw)
		a._put(rug[1], a._box(Vector3(2.0, 0.06, 3.2)), a._at(at, hf, hs, Vector3(-2.6 + k * 2.6, 0.03, 0.4)), yaw)
		a._put(rug[2], a._capsule(0.3, 1.6), a._at(at, hf, hs, Vector3(-2.6 + k * 2.6, 0.3, -1.6)), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	a._put(keys["brass"], a._cyl(0.2, 0.25, 0.5, 6), a._at(at, hf, hs, Vector3(0, 1.4, d * 0.5 + 0.2)))
	a._put(keys["lamp"], a._cyl(0.18, 0.16, 0.4, 6), a._at(at, hf, hs, Vector3(0, 1.0, d * 0.5 + 0.2)))


# --- Dhow Creek (Arabian Peninsula) ---------------------------------------------------------------

static func _dhow_creek(a: Arena3D) -> void:
	# A creek-side quay: wooden dhows moored along a green-blue creek with sacks on deck, coral-stone
	# houses with wind towers and wooden lattice screens, a spice stall, brass lanterns on posts, and
	# on the other side golden dunes round an oasis of date palms, camels resting, a falcon on its
	# perch and a low desert tent open over rugs and cushions.
	var keys := {"hull": a._toon("dc_hull", Color("8a5a34"), 0.05), "trim": a._toon("dc_trim", Color("f2e6c8"), 0.0),
		"deck": a._toon("dc_deck", Color("b88a58"), 0.0), "mast": a._toon("dc_mast", Color("6a4428"), 0.03),
		"sail": a._toon("dc_sail", Color("f2ead6"), 0.04), "sack": a._toon("dc_sack", Color("c8a878"), 0.03),
		"coral": a._toon("dc_coral", Color("eedcc0"), 0.06), "door": a._toon("dc_door", Color("6a4428"), 0.03),
		"stud": a._toon("dc_stud", Color("e0b040"), 0.0), "shade": a._toon("dc_shade", Color("2a2024"), 0.0),
		"teak": a._toon("dc_teak", Color("7a4e2e"), 0.0)}
	# The creek across the back, a stone quay along it and dhows moored.
	a._put(a._toon("dc_water", Color("2a9aa0"), 0.0), a._box(Vector3(260.0, 0.08, 16.0)), Vector3(0, GROUND_Y + 0.04, -31.0))
	a._put(a._toon("dc_quay", Color("d8c8a8"), 0.04), a._box(Vector3(80.0, 0.5, 1.4)), Vector3(0, GROUND_Y + 0.25, -22.6))
	for k in 6:
		a._put(keys["mast"], a._cyl(0.22, 0.26, 1.1, 6), Vector3(-25.0 + k * 10.0, GROUND_Y + 0.55, -22.2))
	dhow(a, Vector3(-12.0, 0, -27.5), PI / 2.0 + 0.06, 1.0, keys)
	dhow(a, Vector3(7.0, 0, -28.5), -PI / 2.0 - 0.05, 0.95, keys)
	dhow(a, Vector3(26.0, 0, -29.0), PI / 2.0, 0.9, keys)
	# Coral-stone houses with wind towers along the left, and more across the creek.
	for at: Vector3 in [Vector3(-26.0, 0, -12.0), Vector3(-27.0, 0, -2.0), Vector3(-20.0, 0, -18.0)]:
		wind_tower_house(a, at, atan2(at.x, at.z), 8.0, keys)
	for k in 7:
		var at := Vector3(-36.0 + k * 12.0, 0, -44.0 - (k % 2) * 3.0)
		wind_tower_house(a, at, PI, a._rng.randf_range(8.0, 10.0), keys)
	# A spice stall of open sacks under a cloth awning, and brass lanterns on posts.
	var spices := [a._toon("dc_saffron", Color("e0402a"), 0.03), a._toon("dc_turmeric", Color("f0c020"), 0.03), a._toon("dc_cardamom", Color("7aa040"), 0.03),
		a._toon("dc_cinnamon", Color("a8582a"), 0.03), a._toon("dc_pepper", Color("3a2a24"), 0.03)]
	var stall := Vector3(-17.0, 0, 12.0)
	var post: String = keys["mast"]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			a._put(post, a._cyl(0.08, 0.1, 3.0, 5), stall + Vector3(sx * 2.4, GROUND_Y + 1.5, sz * 1.4))
	a._put(a._toon("dc_awning", Color("b0584e"), 0.04), a._box(Vector3(5.6, 0.1, 3.6)), stall + Vector3(0, GROUND_Y + 3.0, 0), 0.0, Vector3.ONE, Vector3(-0.12, 0, 0))
	for k in 5:
		var at := stall + Vector3(-1.9 + k * 0.95, 0, 0.3 * (k % 2))
		a._put(keys["sack"], a._cyl(0.42, 0.36, 0.7, 8), at + Vector3(0, GROUND_Y + 0.35, 0))
		a._put(keys["sack"], a._torus(0.3, 0.5), at + Vector3(0, GROUND_Y + 0.72, 0))
		a._put(spices[k], a._bead(0.36), at + Vector3(0, GROUND_Y + 0.76, 0), 0.0, Vector3(1.0, 0.55, 1.0))
	var lantern := {"iron": a._toon("dc_iron", Color("2a2428"), 0.04), "brass": a._toon("dc_brass", Color("e0b040"), 0.04), "lamp": a._glow("dc_lamp", Color("ffc860"), 1.6)}
	for at: Vector3 in [Vector3(-12.5, 0, -15.0), Vector3(12.5, 0, -15.5), Vector3(-15.0, 0, 7.5)]:
		lantern_post(a, at, lantern)
	# Golden dunes round an oasis of date palms on the right, camels, a falcon perch and a tent.
	var sand := [a._toon("dc_dune_a", Color("e8c080"), 0.0), a._toon("dc_dune_b", Color("dcb070"), 0.0)]
	for d: Array in [[Vector3(30.0, 0, 8.0), Vector3(14.0, 3.5, 10.0)], [Vector3(36.0, 0, -10.0), Vector3(16.0, 4.5, 12.0)], [Vector3(52.0, 0, 6.0), Vector3(18.0, 6.0, 14.0)],
			[Vector3(70.0, 0, -30.0), Vector3(26.0, 9.0, 16.0)], [Vector3(-70.0, 0, -70.0), Vector3(40.0, 10.0, 18.0)], [Vector3(40.0, 0, -80.0), Vector3(50.0, 12.0, 20.0)]]:
		var at: Vector3 = d[0]
		a._put(sand[int(absf(at.x)) % 2], ball(), at + Vector3(0, GROUND_Y - 0.5, 0), a._rng.randf() * TAU, d[1])
	var pool := Vector3(20.0, 0, -12.0)
	a._put(a._toon("dc_oasis_edge", Color("8ab060"), 0.0), a._cyl(5.6, 5.6, 0.06, 20), pool + Vector3(0, GROUND_Y + 0.03, 0), 0.0, Vector3(1.0, 1.0, 0.6))
	a._put(a._toon("dc_oasis", Color("3ab0a8"), 0.0), a._cyl(4.4, 4.4, 0.08, 20), pool + Vector3(0, GROUND_Y + 0.05, 0), 0.0, Vector3(1.0, 1.0, 0.55))
	var trunk := a._toon("dc_trunk", Color("9a7050"), 0.04)
	var stub := a._toon("dc_stub", Color("7a5638"), 0.03)
	var frond := a._toon("dc_frond", Color("4a8a4a"), 0.04)
	var dates := a._toon("dc_dates", Color("c8642a"), 0.03)
	for at: Vector3 in [Vector3(15.0, 0, -15.0), Vector3(24.0, 0, -15.5), Vector3(26.0, 0, -9.0), Vector3(16.0, 0, -8.5), Vector3(-30.0, 0, 9.0)]:
		date_palm(a, at, a._rng.randf_range(6.5, 8.5), trunk, stub, frond, dates)
	var camel := {"coat": a._toon("dc_camel", Color("d0a068"), 0.04), "cloth": a._toon("dc_camel_cloth", Color("b0302a"), 0.03),
		"tassel": a._toon("dc_camel_tassel", Color("f0c040"), 0.0)}
	field_camel(a, Vector3(17.0, 0, -2.0), -1.9, 1.25, camel, true)
	field_camel(a, Vector3(21.0, 0, 1.5), -2.3, 1.2, camel, false)
	field_camel(a, Vector3(31.0, 0, -18.0), 2.6, 1.15, camel, false)
	# The falcon on its perch by the tent.
	var perch := Vector3(16.0, 0, 9.0)
	a._put(keys["mast"], a._cyl(0.08, 0.1, 1.2, 5), perch + Vector3(0, GROUND_Y + 0.6, 0))
	a._put(a._toon("dc_perch", Color("2a7a6a"), 0.03), a._cyl(0.35, 0.3, 0.25, 8), perch + Vector3(0, GROUND_Y + 1.3, 0))
	a._put(a._toon("dc_falcon", Color("8a6a4a"), 0.04), a._bead(0.3), perch + Vector3(0, GROUND_Y + 1.75, 0), 0.0, Vector3(0.8, 1.3, 0.8))
	a._put(a._toon("dc_falcon_chest", Color("f2e6d0"), 0.0), a._bead(0.2), perch + Vector3(0, GROUND_Y + 1.7, 0.14), 0.0, Vector3(0.9, 1.4, 0.6))
	a._put(a._toon("dc_falcon", Color("8a6a4a"), 0.04), a._bead(0.17), perch + Vector3(0, GROUND_Y + 2.2, 0.04))
	var rugs := [[a._toon("dc_rug_red", Color("a82a2a"), 0.03), a._toon("dc_rug_navy", Color("22306a"), 0.0), a._toon("dc_cushion_a", Color("e0a030"), 0.03)],
		[a._toon("dc_rug_rose", Color("b0584e"), 0.03), a._toon("dc_rug_cream", Color("f2e6c8"), 0.0), a._toon("dc_cushion_b", Color("2a7a6a"), 0.03)]]
	var tent := {"pole": keys["mast"], "tent": a._toon("dc_tent", Color("4a3a30"), 0.06), "stripe": a._toon("dc_tent_stripe", Color("e8dcc0"), 0.0),
		"brass": lantern["brass"], "lamp": lantern["lamp"]}
	desert_tent(a, Vector3(22.0, 0, 13.0), atan2(22.0, 13.0), tent, rugs)
	far_hills(a, [a._toon("dc_far_a", Color("e0b878"), 0.0), a._toon("dc_far_b", Color("d4a868"), 0.0)], 9, 80.0, 92.0, 5.0, 9.0, true)
