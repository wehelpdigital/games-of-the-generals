class_name WorldProps
extends RefCounted
## The World Cultures toys (WorldCultures): table toppers and table decors for each country, built
## from ShapeKit primitives in flat toon colours with an ink outline, like every other toy. Their
## catalogue entries stay in ToppersLibrary.STYLES and DecorLibrary.STYLES; those libraries ask here
## for the recipes they don't have (one static function per item, named after its slug without the
## "topper_" or "decor_" prefix, returning {parts, anims?}). Toppers stand about 0.5–0.8 tall; decors
## are modelled small (about 0.2–0.45) and stood up at DecorLibrary.SCALE.

const OUTLINE := 0.022


static func has_topper(slug: String) -> bool:
	return slug.begins_with("topper_") and _recipe("topper_", slug).is_valid()


static func topper(slug: String) -> Dictionary:
	return _recipe("topper_", slug).call()


static func has_decor(slug: String) -> bool:
	return slug.begins_with("decor_") and _recipe("decor_", slug).is_valid()


static func decor(slug: String) -> Dictionary:
	return _recipe("decor_", slug).call()


static var _methods: Dictionary = {}


static func _recipe(prefix: String, slug: String) -> Callable:
	if _methods.is_empty():
		var script: Script = load("res://core/cosmetics/WorldProps.gd")
		for m: Dictionary in script.get_script_method_list():
			_methods[m["name"]] = true
	var method := "_" + slug.trim_prefix(prefix)
	return Callable(WorldProps, method) if _methods.has(method) else Callable()


# --- Part helpers (ToppersLibrary's) --------------------------------------------------------------

static func _p(color: Variant, maker: Callable, pos: Vector3, basis := Basis.IDENTITY, hull := OUTLINE) -> Dictionary:
	return ToppersLibrary._p(color, maker, pos, basis, hull)


static func _c(hex: String, shine := 0.25, glow := 0.0, alpha := 1.0) -> Dictionary:
	return ToppersLibrary._c(hex, shine, glow, alpha)


static func _tilt(axis: Vector3, angle: float) -> Basis:
	return Basis(axis.normalized(), angle)


## A box of `size` with its base at `at`.
static func _block(color: Variant, size: Vector3, at: Vector3, basis := Basis.IDENTITY, hull := OUTLINE) -> Dictionary:
	return _p(color, ShapeKit.box(size, minf(0.01, minf(size.x, size.y) * 0.3), 0.004), at + basis * Vector3(0, size.y * 0.5, 0), basis, hull)


## A cylinder of radius r and height h with its base at `at`.
static func _post(color: Variant, r: float, h: float, at: Vector3, seg := 12, basis := Basis.IDENTITY, hull := OUTLINE) -> Dictionary:
	return _p(color, ShapeKit.cylinder(r, r, h, seg), at + basis * Vector3(0, h * 0.5, 0), basis, hull)


## A tapered rod from `a` (radius `ra`) to `b` (radius `rb`): legs, tails, trunks, necks.
static func _limb(color: Variant, a: Vector3, b: Vector3, ra: float, rb: float, seg := 8, hull := OUTLINE) -> Dictionary:
	var up := (a - b).normalized()
	var side := up.cross(Vector3.BACK)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	return _p(color, ShapeKit.cylinder(ra, rb, a.distance_to(b), seg), (a + b) * 0.5, Basis(side, up, side.cross(up)), hull)


## A round stone or wooden base, `h` tall.
static func _plinth(color: String, r := 0.13, h := 0.05) -> Dictionary:
	return _p(color, ShapeKit.cylinder(r * 0.92, r, h, 20), Vector3(0, h * 0.5, 0))


# --- Japan: toppers -------------------------------------------------------------------------------

static func _pagoda() -> Dictionary:
	var red := _c("e0442e", 0.35)
	var white := _c("fbf3e6", 0.2)
	var tile := _c("3e4458", 0.3)
	var gold := _c("e8b43a", 0.8)
	var parts := [_block("8e8a82", Vector3(0.28, 0.045, 0.28), Vector3.ZERO)]
	var y := 0.045
	for k in 5:
		var w := 0.17 - k * 0.016
		var h := 0.085 - k * 0.004
		parts.append(_block(red, Vector3(w, h, w), Vector3(0, y, 0)))
		parts.append(_block(white, Vector3(w * 0.42, h * 0.55, w + 0.008), Vector3(0, y + h * 0.22, 0), Basis.IDENTITY, 0.0))
		parts.append(_block(white, Vector3(w + 0.008, h * 0.55, w * 0.42), Vector3(0, y + h * 0.22, 0), Basis.IDENTITY, 0.0))
		y += h
		var reach := w * 0.5 + 0.05 - k * 0.003
		parts.append(_p(tile, WorldArenas.roof_maker(reach, reach, [[0.015, 0.01], [0.035, 0.024], [reach - w * 0.36, 0.034]], 0.016), Vector3(0, y, 0), Basis.IDENTITY, 0.01))
		y += 0.034
	parts.append(_post(gold, 0.007, 0.15, Vector3(0, y, 0), 8))
	for k in 6:
		parts.append(_p(gold, ShapeKit.torus(0.006, 0.018, 12, 4), Vector3(0, y + 0.03 + k * 0.017, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(gold, ShapeKit.sphere(0.017, -1.0, 10), Vector3(0, y + 0.16, 0), Basis.IDENTITY, 0.008))
	return {"parts": parts}


static func _torii() -> Dictionary:
	var red := _c("e0442e", 0.35)
	var black := _c("2b2326", 0.3)
	var parts := [_block("bdb8ae", Vector3(0.46, 0.04, 0.14), Vector3.ZERO)]
	for x: float in [-0.165, 0.165]:
		parts.append(_post(red, 0.022, 0.5, Vector3(x, 0.04, 0), 12))
		parts.append(_post(black, 0.028, 0.04, Vector3(x, 0.04, 0), 12))
	parts.append(_block(red, Vector3(0.44, 0.03, 0.026), Vector3(0, 0.4, 0)))
	parts.append(_block(red, Vector3(0.025, 0.08, 0.024), Vector3(0, 0.43, 0)))
	parts.append(_block(black, Vector3(0.05, 0.05, 0.03), Vector3(0, 0.42, 0.005), Basis.IDENTITY, 0.006))
	parts.append(_block(red, Vector3(0.46, 0.035, 0.036), Vector3(0, 0.505, 0)))
	parts.append(_block(red, Vector3(0.36, 0.03, 0.048), Vector3(0, 0.54, 0)))
	parts.append(_block(black, Vector3(0.36, 0.022, 0.052), Vector3(0, 0.57, 0)))
	for side: float in [-1.0, 1.0]:
		var bend := _tilt(Vector3.BACK, side * 0.22)
		parts.append(_block(red, Vector3(0.12, 0.03, 0.048), Vector3(side * 0.225, 0.545, 0), bend))
		parts.append(_block(black, Vector3(0.125, 0.022, 0.052), Vector3(side * 0.228, 0.575, 0), bend))
	# A straw rope with paper streamers, swaying in the breeze.
	var rope := [_p(_c("d8c088", 0.1), ShapeKit.cylinder(0.008, 0.008, 0.3, 8), Vector3.ZERO, _tilt(Vector3.BACK, PI / 2.0), 0.006)]
	for x: float in [-0.09, 0.0, 0.09]:
		rope.append(_p(_c("ffffff", 0.1), ShapeKit.prism(PackedVector2Array([Vector2(-0.01, 0), Vector2(0.01, 0), Vector2(0.012, -0.03), Vector2(-0.004, -0.03),
			Vector2(0.006, -0.06), Vector2(-0.012, -0.06)]), 0.004, 0.001), Vector3(x, -0.006, 0), Basis.IDENTITY, 0.005))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.37, 0.02), "parts": rope, "anim": {"kind": "nod", "amount": 0.18, "speed": 1.6}}]}


static func _koinobori() -> Dictionary:
	var parts := [_plinth("8a5a2a", 0.11, 0.05), _post(_c("f6efe2", 0.3), 0.012, 0.84, Vector3(0, 0.05, 0), 10)]
	parts.append(_p(_c("e8b43a", 0.8), ShapeKit.sphere(0.024, -1.0, 10), Vector3(0, 0.9, 0)))
	var wheel := [_p(_c("e8b43a", 0.7), ShapeKit.torus(0.008, 0.016, 10, 4), Vector3.ZERO, _tilt(Vector3.RIGHT, PI / 2.0), 0.0)]
	for k in 6:
		wheel.append(_p(_c("f6efe2", 0.3), ShapeKit.cylinder(0.004, 0.004, 0.09, 4), Vector3.ZERO, _tilt(Vector3.BACK, k * PI / 3.0), 0.0))
	var anims: Array = [{"at": Vector3(0, 0.86, 0.02), "parts": wheel, "anim": {"kind": "spin_z", "speed": 3.0}}]
	var carp := [["2b2326", "f6efe2"], ["e8402a", "ffcf3f"], ["2f6bd8", "bfe6ff"]]
	for k in 3:
		var body: String = carp[k][0]
		var belly: String = carp[k][1]
		var length := 0.3 - k * 0.04
		var r := 0.055 - k * 0.007
		var fish := [
			_p(_c(body, 0.25), ShapeKit.cylinder(r * 0.55, r, length, 16), Vector3(length * 0.5 + 0.02, 0, 0), _tilt(Vector3.BACK, -PI / 2.0)),
			_p(_c("ffffff", 0.3), ShapeKit.torus(r * 0.8, r * 1.05, 16, 4), Vector3(0.022, 0, 0), _tilt(Vector3.BACK, PI / 2.0), 0.006),
			_p(_c(body, 0.25), ShapeKit.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0.04), Vector2(0.045, 0), Vector2(0.06, -0.04)]), 0.01, 0.003),
				Vector3(length + 0.015, 0, 0)),
		]
		for n in 3:
			fish.append(_p(_c(belly, 0.3), ShapeKit.torus(r * 0.7 - n * r * 0.08, r * 0.92 - n * r * 0.08, 16, 3), Vector3(0.08 + n * length * 0.22, 0, 0),
				_tilt(Vector3.BACK, PI / 2.0), 0.0))
		for side: float in [-1.0, 1.0]:
			fish.append(_p(_c("ffffff", 0.4), ShapeKit.sphere(r * 0.32, -1.0, 8), Vector3(0.05, r * 0.35, side * r * 0.8), Basis.IDENTITY, 0.006))
			fish.append(_p(_c("1d1736", 0.4), ShapeKit.sphere(r * 0.16, -1.0, 6), Vector3(0.055, r * 0.35, side * r * 0.98), Basis.IDENTITY, 0.0))
		anims.append({"at": Vector3(0.0, 0.78 - k * 0.13, 0.0), "parts": fish, "anim": {"kind": "turn", "amount": 0.35, "speed": 1.4 + k * 0.2, "phase": k * 1.3}})
	return {"parts": parts, "anims": anims}


# --- Japan: decors --------------------------------------------------------------------------------

static func _matcha_set() -> Dictionary:
	var parts := [
		DecorLibrary._box(_c("5a3420", 0.3), Vector3(0.46, 0.02, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.01),
		# A wide, shallow tea bowl brimming with frothy green tea.
		_p(_c("d8b48a", 0.35), ShapeKit.lathe(PackedVector2Array([Vector2(0.045, 0.0), Vector2(0.05, 0.01), Vector2(0.1, 0.03), Vector2(0.115, 0.065),
			Vector2(0.115, 0.065), Vector2(0.105, 0.065)]), 22), Vector3(-0.08, 0.02, 0.01)),
		DecorLibrary._ring(_c("8a5a3a", 0.3), 0.105, 0.118, Vector3(-0.08, 0.088, 0.01)),
		DecorLibrary._cyl(_c("6ab030", 0.3), 0.104, 0.006, Vector3(-0.08, 0.084, 0.01), 22, Basis.IDENTITY, 0.0),
		DecorLibrary._cyl(_c("c8ec8a", 0.2), 0.055, 0.004, Vector3(-0.09, 0.089, 0.02), 16, Basis.IDENTITY, 0.0),
		# The bamboo whisk, lying beside it.
		_p(_c("e0cc98", 0.3), ShapeKit.cylinder(0.014, 0.014, 0.08, 10), Vector3(0.1, 0.04, -0.07), _tilt(Vector3.BACK, PI / 2.0)),
		_p(_c("f0e2b8", 0.2), ShapeKit.cylinder(0.034, 0.016, 0.07, 14), Vector3(0.175, 0.045, -0.07), _tilt(Vector3.BACK, PI / 2.0)),
		# The black lacquer tea caddy, gold on its lid.
		DecorLibrary._cyl(_c("1d1a22", 0.8), 0.042, 0.06, Vector3(0.13, 0.02, 0.06), 18),
		_p(_c("1d1a22", 0.8), ShapeKit.sphere(0.042, 0.03, 18), Vector3(0.13, 0.08, 0.06)),
		DecorLibrary._cyl(_c("e8b43a", 0.8), 0.043, 0.008, Vector3(0.13, 0.064, 0.06), 18, Basis.IDENTITY, 0.0),
		# A pink blossom sweet on a little plate.
		DecorLibrary._cyl(_c("fbf3e6", 0.5), 0.045, 0.008, Vector3(0.03, 0.02, 0.1), 16),
		_p(_c("ffa8c4", 0.3), ShapeKit.sphere(0.028, 0.03, 12), Vector3(0.03, 0.042, 0.1)),
		_p(_c("fff4f8", 0.3), ShapeKit.sphere(0.01, -1.0, 8), Vector3(0.03, 0.058, 0.1), Basis.IDENTITY, 0.0),
	]
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(-0.08, 0.11, 0.01))}


static func _wind_chime() -> Dictionary:
	var wood := _c("8a5a2a", 0.3)
	var parts := [
		DecorLibrary._box(wood, Vector3(0.2, 0.03, 0.15), Vector3.ZERO, Basis.IDENTITY, 0.01),
		DecorLibrary._cyl(wood, 0.014, 0.44, Vector3(-0.07, 0.03, 0), 8),
		DecorLibrary._box(wood, Vector3(0.2, 0.02, 0.02), Vector3(0.02, 0.46, 0), Basis.IDENTITY, 0.006),
	]
	var chime := [
		_p(_c("1d1736", 0.2), ShapeKit.cylinder(0.003, 0.003, 0.03, 4), Vector3(0, -0.015, 0), Basis.IDENTITY, 0.0),
		_p(_c("e6f8ff", 0.9, 0.0, 0.65), ShapeKit.lathe(PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.075, 0.012), Vector2(0.066, 0.055), Vector2(0.038, 0.085),
			Vector2(0.0, 0.092)]), 22), Vector3(0, -0.122, 0), Basis.IDENTITY, 0.008),
		_p(_c("ff5a3a", 0.4), ShapeKit.sphere(0.018, 0.012, 10), Vector3(0.0, -0.085, 0.066), Basis.IDENTITY, 0.0),
		_p(_c("ff5a3a", 0.4), ShapeKit.sphere(0.014, 0.01, 10), Vector3(0.05, -0.09, 0.046), Basis.IDENTITY, 0.0),
		_p(_c("2f6bd8", 0.4), ShapeKit.box(Vector3(0.1, 0.008, 0.02), 0.004, 0.001), Vector3(0.0, -0.118, 0.07), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.cylinder(0.003, 0.003, 0.1, 4), Vector3(0, -0.16, 0), Basis.IDENTITY, 0.0),
		_p(_c("e0442e", 0.3), ShapeKit.sphere(0.012, -1.0, 8), Vector3(0, -0.13, 0), Basis.IDENTITY, 0.0),
		_p(_c("fff6e0", 0.1), ShapeKit.box(Vector3(0.05, 0.14, 0.005), 0.005, 0.001), Vector3(0, -0.28, 0), Basis.IDENTITY, 0.006),
		_p(_c("e0442e", 0.1), ShapeKit.box(Vector3(0.05, 0.02, 0.006), 0.003, 0.001), Vector3(0, -0.22, 0), Basis.IDENTITY, 0.0),
		_p(_c("4a8ad6", 0.1), ShapeKit.box(Vector3(0.008, 0.07, 0.006), 0.002, 0.001), Vector3(0, -0.29, 0), Basis.IDENTITY, 0.0),
	]
	return {"parts": parts, "anims": [{"at": Vector3(0.09, 0.46, 0), "parts": chime, "anim": {"kind": "sway", "amount": 0.16, "speed": 1.7}}]}


# --- Brazil: toppers ------------------------------------------------------------------------------

static func _toucan() -> Dictionary:
	var wood := _c("8a5a2a", 0.2)
	var parts := [_plinth("5a3a24", 0.11, 0.05), _post(wood, 0.018, 0.34, Vector3(0, 0.05, 0), 8),
		_p(wood, ShapeKit.cylinder(0.016, 0.016, 0.24, 8), Vector3(0, 0.38, 0), _tilt(Vector3.BACK, PI / 2.0)),
		_p(_c("3fa04a", 0.2), ShapeKit.sphere(0.035, 0.02, 10), Vector3(0.11, 0.395, 0.0), Basis.IDENTITY, 0.01)]
	var black := _c("1d1a22", 0.4)
	var bird := [
		_p(black, ShapeKit.sphere(0.07, 0.17, 16), Vector3(0, 0.0, -0.01), _tilt(Vector3.RIGHT, -0.25)),
		_p(black, ShapeKit.prism(PackedVector2Array([Vector2(-0.03, 0.0), Vector2(0.03, 0.0), Vector2(0.02, -0.12), Vector2(-0.02, -0.12)]), 0.03, 0.006),
			Vector3(0, -0.06, -0.06), _tilt(Vector3.RIGHT, 0.5)),
		_p(_c("ffe24a", 0.3), ShapeKit.sphere(0.045, 0.07, 12), Vector3(0, 0.05, 0.045)),
		_p(_c("e8402a", 0.3), ShapeKit.sphere(0.03, 0.02, 10), Vector3(0, -0.02, 0.05), Basis.IDENTITY, 0.006),
	]
	var head := [
		_p(black, ShapeKit.sphere(0.055, -1.0, 14), Vector3.ZERO),
		_p(_c("ffe24a", 0.3), ShapeKit.sphere(0.04, -1.0, 10), Vector3(0, -0.012, 0.03), Basis.IDENTITY, 0.0),
		_p(_c("ff9a1f", 0.5), ShapeKit.capsule(0.035, 0.2, 12), Vector3(0, -0.01, 0.12), _tilt(Vector3.RIGHT, PI / 2.0 + 0.15)),
		_p(_c("ffe24a", 0.5), ShapeKit.capsule(0.03, 0.14, 12), Vector3(0, 0.0, 0.1), _tilt(Vector3.RIGHT, PI / 2.0 + 0.12), 0.0),
		_p(_c("e8402a", 0.5), ShapeKit.sphere(0.03, 0.04, 10), Vector3(0, -0.025, 0.205), Basis.IDENTITY, 0.008),
		_p(_c("1d1736", 0.2), ShapeKit.box(Vector3(0.072, 0.006, 0.12), 0.002, 0.001), Vector3(0, -0.014, 0.12), _tilt(Vector3.RIGHT, 0.15), 0.0),
	]
	for side: float in [-1.0, 1.0]:
		head.append(_p(_c("4ab8ff", 0.4), ShapeKit.sphere(0.016, -1.0, 8), Vector3(side * 0.045, 0.012, 0.012), Basis.IDENTITY, 0.0))
		head.append(_p(_c("1d1736", 0.4), ShapeKit.sphere(0.009, -1.0, 6), Vector3(side * 0.055, 0.014, 0.016), Basis.IDENTITY, 0.0))
	# Built facing +Z, turned to show its profile: the big beak reads best from the side.
	var side_on := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	return {"parts": parts, "anims": [
		{"at": Vector3(-0.02, 0.48, 0.0), "parts": _moved(bird, side_on), "anim": {"kind": "sway", "amount": 0.04, "speed": 1.2}},
		{"at": Vector3(0.01, 0.57, 0.0), "parts": _moved(head, side_on), "anim": {"kind": "sway", "amount": 0.18, "speed": 2.2}},
	]}


static func _samba_drum() -> Dictionary:
	var chrome := _c("dfe4ee", 0.9)
	var parts := [_plinth("2a2240", 0.13, 0.04)]
	for k in 3:
		var ang := TAU * k / 3.0
		parts.append(_p(chrome, ShapeKit.cylinder(0.008, 0.008, 0.3, 6), Vector3(cos(ang) * 0.08, 0.18, sin(ang) * 0.08), _tilt(Vector3(sin(ang), 0, -cos(ang)), 0.35), 0.008))
	var drum := [
		_p(chrome, ShapeKit.cylinder(0.15, 0.15, 0.22, 24), Vector3.ZERO),
		_p(_c("ffffff", 0.3), ShapeKit.cylinder(0.142, 0.142, 0.01, 24), Vector3(0, 0.112, 0), Basis.IDENTITY, 0.0),
		_p(_c("ff3d8a", 0.4), ShapeKit.torus(0.14, 0.165, 24, 6), Vector3(0, 0.1, 0), Basis.IDENTITY, 0.008),
		_p(_c("12a05a", 0.4), ShapeKit.torus(0.14, 0.165, 24, 6), Vector3(0, -0.1, 0), Basis.IDENTITY, 0.008),
	]
	for k in 8:
		var ang := TAU * k / 8.0
		drum.append(_p(_c("ffcf1f", 0.8), ShapeKit.cylinder(0.005, 0.005, 0.2, 4), Vector3(cos(ang) * 0.152, 0, sin(ang) * 0.152), Basis.IDENTITY, 0.0))
	var mallet := [
		_p(_c("8a5a2a", 0.3), ShapeKit.cylinder(0.008, 0.008, 0.2, 6), Vector3(0.0, 0.1, 0.0)),
		_p(_c("ffcf1f", 0.4), ShapeKit.sphere(0.03, 0.04, 10), Vector3(0.0, 0.0, 0.0)),
	]
	return {"parts": parts, "anims": [
		{"at": Vector3(0, 0.44, 0), "parts": drum, "anim": {"kind": "pulse", "amount": 0.05, "speed": 9.0}},
		{"at": Vector3(0.06, 0.58, 0.04), "parts": mallet, "anim": {"kind": "nod", "amount": 0.45, "speed": 9.0}},
	]}


static func _carnival_mask() -> Dictionary:
	var parts := [_plinth("2a2240", 0.1, 0.05), _post(_c("ffcf1f", 0.8), 0.012, 0.3, Vector3(0, 0.05, 0), 8)]
	var mask_shape := PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.06, -0.06), Vector2(0.14, -0.05), Vector2(0.19, 0.0), Vector2(0.17, 0.05),
		Vector2(0.08, 0.06), Vector2(0.0, 0.03), Vector2(-0.08, 0.06), Vector2(-0.17, 0.05), Vector2(-0.19, 0.0), Vector2(-0.14, -0.05), Vector2(-0.06, -0.06)])
	var mask := [
		_p(_c("7a2ad6", 0.6), ShapeKit.prism(mask_shape, 0.03, 0.008), Vector3.ZERO),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.035, 0.022, 12), Vector3(-0.09, 0.0, 0.017), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.035, 0.022, 12), Vector3(0.09, 0.0, 0.017), Basis.IDENTITY, 0.0),
	]
	for k in 10:
		var ang := TAU * k / 10.0
		mask.append(_p(_c("ffcf1f", 0.9, 0.4), ShapeKit.sphere(0.008, -1.0, 6), Vector3(cos(ang) * 0.15, sin(ang) * 0.045, 0.018), Basis.IDENTITY, 0.0))
	var plumes := ["ff3d8a", "ffcf1f", "12a05a", "1f6fd8", "ff8a1f", "ff3d8a", "7a2ad6"]
	for k in 7:
		var ang := lerpf(-0.9, 0.9, k / 6.0)
		mask.append(_p(_c(plumes[k], 0.3), ShapeKit.sphere(0.03, 0.2, 10), Vector3(sin(ang) * 0.1, 0.13 + cos(ang) * 0.06, -0.01), _tilt(Vector3.BACK, -ang), 0.008))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.42, 0), "parts": mask, "anim": {"kind": "sway", "amount": 0.08, "speed": 1.5}}]}


# --- Brazil: decors -------------------------------------------------------------------------------

static func _acai_bowl() -> Dictionary:
	var parts := [
		_p(_c("8a5a3a", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.06, 0.01), Vector2(0.12, 0.05), Vector2(0.13, 0.09),
			Vector2(0.13, 0.09), Vector2(0.12, 0.09)]), 22), Vector3.ZERO),
		DecorLibrary._cyl(_c("5a2a6a", 0.4), 0.118, 0.008, Vector3(0, 0.088, 0), 22, Basis.IDENTITY, 0.0),
	]
	for k in 5:
		var ang := 0.4 + k * 0.42
		parts.append(DecorLibrary._cyl(_c("fff2b0", 0.3), 0.026, 0.008, Vector3(cos(ang) * 0.06, 0.096, sin(ang) * 0.06), 14, Basis.IDENTITY, 0.006))
	for k in 9:
		var ang := 3.3 + k * 0.22
		parts.append(_p(_c("c8944a", 0.2), ShapeKit.sphere(0.012, -1.0, 6), Vector3(cos(ang) * (0.05 + (k % 3) * 0.02), 0.1, sin(ang) * (0.05 + (k % 3) * 0.02)), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("e8243e", 0.4), ShapeKit.sphere(0.024, 0.03, 10), Vector3(-0.02, 0.11, -0.02)))
	parts.append(_p(_c("3fa04a", 0.3), ShapeKit.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0.008), Vector2(0.028, 0), Vector2(0.014, -0.008)]), 0.004, 0.001),
		Vector3(-0.012, 0.13, -0.03), _tilt(Vector3.RIGHT, -PI / 2.0) * _tilt(Vector3.BACK, 0.5), 0.0))
	parts.append(_p(_c("dfe4ee", 0.8), ShapeKit.box(Vector3(0.02, 0.006, 0.16), 0.003, 0.001), Vector3(0.09, 0.11, 0.06), _tilt(Vector3.RIGHT, -0.4) * _tilt(Vector3.UP, 0.6), 0.006))
	return {"parts": parts}


static func _pandeiro() -> Dictionary:
	var wood := _c("c8843a", 0.4)
	var parts := [DecorLibrary._box(_c("2a2240", 0.3), Vector3(0.16, 0.03, 0.12), Vector3.ZERO, Basis.IDENTITY, 0.01),
		DecorLibrary._cyl(_c("2a2240", 0.3), 0.01, 0.12, Vector3(0, 0.03, -0.02), 6)]
	var drum := [
		_p(wood, ShapeKit.torus(0.13, 0.16, 28, 6), Vector3.ZERO, _tilt(Vector3.RIGHT, PI / 2.0)),
		_p(_c("f6ead0", 0.2), ShapeKit.cylinder(0.135, 0.135, 0.008, 28), Vector3(0, 0, -0.01), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
		_p(_c("12a05a", 0.3), ShapeKit.torus(0.148, 0.16, 28, 3), Vector3(0, 0, 0.005), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
	]
	for k in 5:
		var ang := TAU * k / 5.0 + 0.3
		drum.append(_p(_c("ffcf1f", 0.9), ShapeKit.cylinder(0.022, 0.022, 0.006, 12), Vector3(cos(ang) * 0.145, sin(ang) * 0.145, 0.018), _tilt(Vector3.RIGHT, PI / 2.0), 0.005))
	drum.append(_p(_c("ff3d8a", 0.4), ShapeKit.sphere(0.03, 0.006, 12), Vector3(0, 0, -0.016), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.3, -0.02), "parts": drum, "anim": {"kind": "rock", "amount": 0.08, "speed": 3.0}}]}


# --- Russia: toppers ------------------------------------------------------------------------------

## A nesting doll's lower and upper halves (`h` tall): [bottom parts, top parts (based at the split)].
static func _doll_halves(h: float, body: String, scarf: String) -> Array:
	var split := 0.42 * h
	var low := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.27 * h, 0.0), Vector2(0.32 * h, 0.08 * h), Vector2(0.33 * h, 0.25 * h), Vector2(0.3 * h, split)])
	var high := PackedVector2Array([Vector2(0.3 * h, 0.0), Vector2(0.27 * h, 0.12 * h), Vector2(0.22 * h, 0.22 * h), Vector2(0.24 * h, 0.34 * h),
		Vector2(0.2 * h, 0.48 * h), Vector2(0.1 * h, 0.56 * h), Vector2(0.0, 0.58 * h)])
	var bottom := [
		_p(_c(body, 0.6), ShapeKit.lathe(low, 20), Vector3.ZERO),
		_p(_c("fff4dc", 0.4), ShapeKit.sphere(0.17 * h, 0.3 * h, 14), Vector3(0, 0.22 * h, 0.27 * h), Basis.from_scale(Vector3(1.0, 1.0, 0.45)), 0.0),
		_p(_c("e8342c", 0.4), ShapeKit.sphere(0.06 * h, -1.0, 10), Vector3(0, 0.24 * h, 0.34 * h), Basis.IDENTITY, 0.0),
	]
	for k in 5:
		var ang := TAU * k / 5.0
		bottom.append(_p(_c("f0b830", 0.6), ShapeKit.sphere(0.028 * h, -1.0, 8), Vector3(cos(ang) * 0.09 * h, 0.24 * h + sin(ang) * 0.09 * h, 0.33 * h), Basis.IDENTITY, 0.0))
	var top := [
		_p(_c(body, 0.6), ShapeKit.lathe(high, 20), Vector3.ZERO),
		_p(_c(scarf, 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.25 * h, 0.2 * h), Vector2(0.25 * h, 0.34 * h), Vector2(0.21 * h, 0.48 * h), Vector2(0.1 * h, 0.57 * h),
			Vector2(0.0, 0.595 * h)]), 20), Vector3.ZERO, Basis.IDENTITY, 0.0),
		_p(_c("ffe8d8", 0.3), ShapeKit.sphere(0.15 * h, -1.0, 14), Vector3(0, 0.34 * h, 0.2 * h), Basis.from_scale(Vector3(1.0, 1.0, 0.55)), 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.02 * h, -1.0, 6), Vector3(-0.05 * h, 0.36 * h, 0.27 * h), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.02 * h, -1.0, 6), Vector3(0.05 * h, 0.36 * h, 0.27 * h), Basis.IDENTITY, 0.0),
		_p(_c("ff7a7a", 0.2), ShapeKit.sphere(0.03 * h, -1.0, 6), Vector3(-0.08 * h, 0.31 * h, 0.25 * h), Basis.from_scale(Vector3(1.0, 0.7, 0.5)), 0.0),
		_p(_c("ff7a7a", 0.2), ShapeKit.sphere(0.03 * h, -1.0, 6), Vector3(0.08 * h, 0.31 * h, 0.25 * h), Basis.from_scale(Vector3(1.0, 0.7, 0.5)), 0.0),
		_p(_c("e8342c", 0.3), ShapeKit.sphere(0.018 * h, 0.012 * h, 6), Vector3(0, 0.29 * h, 0.27 * h), Basis.IDENTITY, 0.0),
	]
	return [bottom, top]


## `parts` moved by `xf` (one toy's parts placed inside another's).
static func _moved(parts: Array, xf: Transform3D) -> Array:
	return parts.map(func(d: Dictionary) -> Dictionary:
		var m := d.duplicate()
		m["xf"] = xf * (d["xf"] as Transform3D)
		return m)


static func _matryoshka() -> Dictionary:
	var parts := [_plinth("6a3e22", 0.15, 0.04)]
	var inner: Array = _doll_halves(0.36, "2f6bd8", "f0b830")
	parts.append_array(_moved(inner[0], Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0))))
	parts.append_array(_moved(inner[1], Transform3D(Basis.IDENTITY, Vector3(0, 0.04 + 0.36 * 0.42, 0))))
	var outer: Array = _doll_halves(0.62, "d8342c", "2fa86a")
	parts.append_array(_moved(outer[0], Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0))))
	# The big doll's top half lifts now and then to peek at the little one inside.
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.04 + 0.62 * 0.42, 0), "parts": outer[1], "anim": {"kind": "bob", "amount": 0.11, "speed": 1.4}}]}


static func _samovar() -> Dictionary:
	var brass := _c("d8a03a", 0.9)
	var urn := PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.1, 0.03), Vector2(0.08, 0.08), Vector2(0.15, 0.13), Vector2(0.17, 0.26), Vector2(0.14, 0.36),
		Vector2(0.08, 0.4), Vector2(0.08, 0.42)])
	var parts := [
		_p(_c("8a2a2a", 0.4), ShapeKit.cylinder(0.2, 0.2, 0.02, 24), Vector3(0, 0.01, 0)),
		_p(brass, ShapeKit.lathe(urn, 24), Vector3(0, 0.02, 0)),
		_p(brass, ShapeKit.torus(0.13, 0.17, 20, 4), Vector3(0, 0.22, 0), Basis.IDENTITY, 0.0),
		_p(brass, ShapeKit.cylinder(0.012, 0.016, 0.1, 8), Vector3(0, 0.13, 0.19), _tilt(Vector3.RIGHT, 1.2)),
		_p(_c("1d1736", 0.3), ShapeKit.sphere(0.014, -1.0, 6), Vector3(0, 0.15, 0.24), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("1d1736", 0.4), ShapeKit.torus(0.02, 0.035, 12, 4), Vector3(side * 0.17, 0.32, 0), _tilt(Vector3.FORWARD, PI / 2.0), 0.008))
	# A little red teapot painted with flowers keeps warm on top.
	var teapot := [
		_p(_c("d8342c", 0.6), ShapeKit.sphere(0.07, 0.11, 16), Vector3(0, 0.05, 0)),
		_p(_c("d8342c", 0.6), ShapeKit.cylinder(0.008, 0.014, 0.08, 6), Vector3(0.08, 0.06, 0), _tilt(Vector3.BACK, -0.9)),
		_p(_c("f0b830", 0.7), ShapeKit.sphere(0.014, -1.0, 6), Vector3(0, 0.12, 0)),
		_p(_c("ffffff", 0.3), ShapeKit.sphere(0.02, 0.012, 8), Vector3(0, 0.06, 0.066), Basis.IDENTITY, 0.0),
		_p(_c("f0b830", 0.3), ShapeKit.sphere(0.01, -1.0, 6), Vector3(0, 0.06, 0.072), Basis.IDENTITY, 0.0),
	]
	parts.append_array(_moved(teapot, Transform3D(Basis.IDENTITY, Vector3(0, 0.44, 0))))
	var puff := _c("ffffff", 0.0, 0.0, 0.7)
	return {"parts": parts, "anims": [
		{"at": Vector3(0.11, 0.58, 0), "parts": [_p(puff, ShapeKit.sphere(0.04, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)], "anim": {"kind": "steam", "speed": 0.6, "amount": 0.3}},
		{"at": Vector3(0.12, 0.58, 0.02), "parts": [_p(puff, ShapeKit.sphere(0.03, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)], "anim": {"kind": "steam", "speed": 0.6, "amount": 0.3, "phase": 0.5}},
	]}


static func _onion_tower() -> Dictionary:
	var white := _c("f6f0e6", 0.3)
	var gold := _c("f0b830", 0.9)
	var parts := [_block("c8ccd6", Vector3(0.24, 0.04, 0.24), Vector3.ZERO), _block(white, Vector3(0.18, 0.26, 0.18), Vector3(0, 0.04, 0)),
		_block(_c("d8342c", 0.4), Vector3(0.2, 0.025, 0.2), Vector3(0, 0.3, 0)), _post(white, 0.065, 0.12, Vector3(0, 0.325, 0), 12)]
	for k in 4:
		var ang := k * PI / 2.0
		parts.append(_p(_c("ffd27a", 0.2, 1.2), ShapeKit.box(Vector3(0.04, 0.08, 0.01), 0.01, 0.002), Vector3(sin(ang) * 0.091, 0.18, cos(ang) * 0.091), _tilt(Vector3.UP, ang), 0.0))
		parts.append(_p(_c("d8342c", 0.4), ShapeKit.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, 0.05)]), 0.012, 0.003),
			Vector3(sin(ang) * 0.092, 0.29, cos(ang) * 0.092), _tilt(Vector3.UP, ang), 0.008))
	var onion := PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.085, 0.02), Vector2(0.1, 0.05), Vector2(0.096, 0.08), Vector2(0.072, 0.112),
		Vector2(0.04, 0.142), Vector2(0.014, 0.172), Vector2(0.0, 0.195)])
	parts.append(_p(_c("2f6bd8", 0.6), ShapeKit.lathe(onion, 20), Vector3(0, 0.445, 0)))
	for k in 7:
		var ang := TAU * k / 7.0
		parts.append(_p(gold, ShapeKit.sphere(0.008, -1.0, 6), Vector3(cos(ang) * 0.098, 0.51 + (k % 2) * 0.02, sin(ang) * 0.098), Basis.IDENTITY, 0.0))
	parts.append(_p(gold, ShapeKit.torus(0.055, 0.07, 16, 4), Vector3(0, 0.445, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(gold, ShapeKit.cone(0.012, 0.1, 6), Vector3(0, 0.69, 0)))
	parts.append(_p(gold, ShapeKit.sphere(0.016, -1.0, 8), Vector3(0, 0.645, 0), Basis.IDENTITY, 0.006))
	return {"parts": parts}


# --- Russia: decors -------------------------------------------------------------------------------

static func _tea_glass() -> Dictionary:
	var silver := _c("c8ccd6", 0.9)
	var parts := [
		DecorLibrary._cyl(_c("f6f0e6", 0.5), 0.1, 0.012, Vector3(-0.03, 0.0, 0.0), 24),
		DecorLibrary._tube(_c("e6f6ff", 0.9, 0.0, 0.45), 0.052, 0.045, 0.16, Vector3(-0.03, 0.012, 0.0), 20),
		DecorLibrary._tube(_c("c8642a", 0.4, 0.0, 0.85), 0.048, 0.043, 0.13, Vector3(-0.03, 0.014, 0.0), 20),
		DecorLibrary._tube(silver, 0.056, 0.05, 0.08, Vector3(-0.03, 0.012, 0.0), 20),
		_p(silver, ShapeKit.torus(0.022, 0.034, 12, 4), Vector3(0.035, 0.07, 0.0), _tilt(Vector3.RIGHT, PI / 2.0), 0.008),
		_p(_c("fff6c8", 0.4), ShapeKit.box(Vector3(0.012, 0.012, 0.012), 0.002, 0.001), Vector3(-0.04, 0.16, 0.01), Basis.IDENTITY, 0.0),
	]
	for k in 5:
		var at := Vector3(0.1 + (k % 2) * 0.03, 0.012 + k * 0.016, 0.06 - k * 0.012)
		parts.append(_p(_c("d8a050", 0.3), ShapeKit.torus(0.016, 0.034, 14, 6), at, _tilt(Vector3.BACK, 0.15 * (k % 2)), 0.006))
	parts.append(_p(_c("6a3e22", 0.2), ShapeKit.torus(0.028, 0.032, 16, 3), Vector3(0.115, 0.05, 0.035), _tilt(Vector3.RIGHT, PI / 2.0 - 0.3), 0.0))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(-0.03, 0.2, 0.0))}


static func _balalaika() -> Dictionary:
	var wood := _c("c8843a", 0.5)
	var parts := [DecorLibrary._box(_c("6a3e22", 0.3), Vector3(0.24, 0.02, 0.12), Vector3.ZERO, Basis.IDENTITY, 0.008),
		DecorLibrary._box(_c("6a3e22", 0.3), Vector3(0.02, 0.1, 0.02), Vector3(0.0, 0.02, -0.04), Basis.IDENTITY, 0.004)]
	var lean := _tilt(Vector3.RIGHT, -0.32)
	var body := PackedVector2Array([Vector2(-0.12, 0.0), Vector2(0.12, 0.0), Vector2(0.0, 0.2)])
	var instrument := [
		_p(wood, ShapeKit.prism(body, 0.05, 0.01), Vector3(0, 0.0, 0)),
		_p(_c("e8b878", 0.4), ShapeKit.prism(PackedVector2Array([Vector2(-0.1, 0.006), Vector2(0.1, 0.006), Vector2(0.0, 0.17)]), 0.006, 0.002), Vector3(0, 0.0, 0.026), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.cylinder(0.018, 0.018, 0.004, 14), Vector3(0, 0.07, 0.03), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
		_p(_c("6a3e22", 0.4), ShapeKit.box(Vector3(0.026, 0.24, 0.02), 0.006, 0.002), Vector3(0, 0.31, 0.01)),
		_p(_c("d8342c", 0.4), ShapeKit.box(Vector3(0.04, 0.06, 0.022), 0.008, 0.002), Vector3(0, 0.45, 0.01)),
		_p(_c("f0b830", 0.6), ShapeKit.box(Vector3(0.05, 0.012, 0.01), 0.002, 0.001), Vector3(0, 0.035, 0.03), Basis.IDENTITY, 0.0),
	]
	for x: float in [-0.007, 0.0, 0.007]:
		instrument.append(_p(_c("e8ecf4", 0.8), ShapeKit.box(Vector3(0.0025, 0.41, 0.003), 0.001, 0.0), Vector3(x, 0.24, 0.032), Basis.IDENTITY, 0.0))
	parts.append_array(_moved(instrument, Transform3D(lean, Vector3(0, 0.03, 0.02))))
	return {"parts": parts}


## The outline of a moon kite (wau bulan): a pointed head, wide swept wings and a crescent-moon
## tail, about 2 wide and 1.7 tall at size 1, centred on its spine.
static func wau_outline(s := 1.0) -> PackedVector2Array:
	var right := [Vector2(0.0, 1.05), Vector2(0.2, 0.88), Vector2(0.6, 0.8), Vector2(1.0, 0.64), Vector2(0.96, 0.44), Vector2(0.55, 0.33),
		Vector2(0.3, 0.24), Vector2(0.27, 0.02), Vector2(0.6, -0.1), Vector2(1.0, 0.02), Vector2(0.92, -0.3), Vector2(0.56, -0.52), Vector2(0.2, -0.6)]
	var out := PackedVector2Array()
	for p: Vector2 in right:
		out.append(p * s)
	out.append(Vector2(0.0, -0.62) * s)
	for k in range(right.size() - 1, 0, -1):
		out.append(Vector2(-right[k].x, right[k].y) * s)
	return out


# --- Malaysia: toppers ----------------------------------------------------------------------------

static func _wau_kite() -> Dictionary:
	var parts := [_plinth("6a4024", 0.11, 0.05), _post(_c("c8a070", 0.3), 0.012, 0.42, Vector3(0, 0.05, 0), 8)]
	var colors := ["1d3a8a", "ffcf3f", "e8243e", "3ac8b8"]
	var kite: Array = []
	for k in 4:
		kite.append(_p(_c(colors[k], 0.3), ShapeKit.prism(wau_outline(0.19 * (1.0 - k * 0.2)), 0.012, 0.003), Vector3(0, 0.008 * k, 0.008 * k),
			Basis.IDENTITY, 0.01 if k == 0 else 0.0))
	kite.append(_p(_c("c8a070", 0.3), ShapeKit.cylinder(0.005, 0.005, 0.33, 4), Vector3(0, 0.03, -0.006), Basis.IDENTITY, 0.0))
	kite.append(_p(_c("c8a070", 0.3), ShapeKit.torus(0.15, 0.16, 24, 3), Vector3(0, 0.1, -0.01), Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.35)), 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.6, 0), "parts": kite, "anim": {"kind": "sway", "amount": 0.14, "speed": 1.3}}]}


static func _takraw_ball() -> Dictionary:
	var parts := [_plinth("8a5430", 0.1, 0.05), _post(_c("e8243e", 0.4), 0.05, 0.1, Vector3(0, 0.05, 0), 16)]
	var rattan := _c("d8b060", 0.3)
	var ball := [_p(_c("c89a48", 0.2), ShapeKit.sphere(0.1, -1.0, 16), Vector3.ZERO)]
	for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3(1, 0, 1).normalized(), Vector3(1, 0, -1).normalized(), Vector3.UP]:
		ball.append(_p(rattan, ShapeKit.torus(0.094, 0.108, 24, 4), Vector3.ZERO, Basis(axis, PI / 2.0) if axis != Vector3.UP else Basis.IDENTITY, 0.006))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.32, 0), "parts": ball, "anim": {"kind": "spin", "speed": 2.0}}]}


static func _hibiscus() -> Dictionary:
	var parts: Array = _pot_parts("d8784a", 0.13, 0.16)
	parts.append(_post(_c("4a7a2a", 0.2), 0.012, 0.3, Vector3(0, 0.16, 0), 6))
	for k in 6:
		var ang := TAU * k / 6.0
		parts.append(_p(_c("2f8a3a", 0.3), ShapeKit.sphere(0.06, 0.1, 10), Vector3(cos(ang) * 0.07, 0.3 + (k % 2) * 0.07, sin(ang) * 0.07), _tilt(Vector3(sin(ang), 0, -cos(ang)), 0.9), 0.01))
	var bloom: Array = []
	for k in 5:
		var ang := TAU * k / 5.0
		bloom.append(_p(_c("e8243e", 0.3), ShapeKit.sphere(0.06, 0.03, 12), Vector3(cos(ang) * 0.055, 0.0, sin(ang) * 0.055), _tilt(Vector3(-sin(ang), 0, cos(ang)), 0.35), 0.01))
	bloom.append(_p(_c("ffcf3f", 0.4), ShapeKit.cylinder(0.006, 0.006, 0.09, 6), Vector3(0, 0.04, 0.01), _tilt(Vector3.RIGHT, -0.4), 0.0))
	bloom.append(_p(_c("ffcf3f", 0.4), ShapeKit.sphere(0.012, -1.0, 6), Vector3(0, 0.08, 0.03), Basis.IDENTITY, 0.0))
	bloom.append(_p(_c("8a0a1e", 0.2), ShapeKit.sphere(0.022, 0.01, 8), Vector3(0, 0.004, 0), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0.0, 0.47, 0.03), "parts": bloom, "anim": {"kind": "sway", "amount": 0.1, "speed": 1.1}}]}


## ToppersLibrary's terracotta-style pot.
static func _pot_parts(color: String, radius: float, height: float) -> Array:
	return ToppersLibrary._pot(color, radius, height)


# --- Malaysia: decors -----------------------------------------------------------------------------

static func _teh_tarik() -> Dictionary:
	var steel := _c("a8b0bc", 0.5)
	var tea := _c("c8884a", 0.3)
	var parts := [
		DecorLibrary._box(_c("3aa89a", 0.3), Vector3(0.4, 0.02, 0.24), Vector3.ZERO, Basis.IDENTITY, 0.01),
		# A glass of pulled tea under its thick froth.
		DecorLibrary._tube(_c("e6f6ff", 0.9, 0.0, 0.45), 0.05, 0.044, 0.15, Vector3(-0.08, 0.02, 0.0), 18),
		DecorLibrary._cyl(tea, 0.043, 0.1, Vector3(-0.08, 0.022, 0.0), 18, Basis.IDENTITY, 0.0),
		DecorLibrary._cyl(_c("fff0d8", 0.2), 0.045, 0.035, Vector3(-0.08, 0.122, 0.0), 18, Basis.IDENTITY, 0.0),
		# The steel mug held high, pulling the tea down into the glass in one long stream.
		_p(steel, ShapeKit.cylinder(0.046, 0.04, 0.1, 18), Vector3(0.0, 0.36, 0.0), _tilt(Vector3.BACK, 1.95)),
		_p(_c("1d1736", 0.2), ShapeKit.cylinder(0.04, 0.04, 0.004, 18), Vector3(-0.046, 0.339, 0.0), _tilt(Vector3.BACK, 1.95), 0.0),
		_p(steel, ShapeKit.torus(0.018, 0.028, 12, 4), Vector3(-0.02, 0.41, 0.0), _tilt(Vector3.RIGHT, PI / 2.0), 0.006),
		_p(tea, ShapeKit.cylinder(0.012, 0.008, 0.18, 8), Vector3(-0.0625, 0.245, 0.0), _tilt(Vector3.BACK, -0.2), 0.0),
		# A plate of roti with a little bowl of curry.
		DecorLibrary._cyl(_c("fffaf0", 0.5), 0.07, 0.008, Vector3(0.09, 0.02, 0.06), 18),
		_p(_c("f0c060", 0.3), ShapeKit.sphere(0.05, 0.02, 14), Vector3(0.08, 0.035, 0.06)),
		DecorLibrary._tube(_c("fffaf0", 0.5), 0.028, 0.02, 0.025, Vector3(0.14, 0.028, 0.09), 12),
		DecorLibrary._cyl(_c("d8742a", 0.3), 0.025, 0.005, Vector3(0.14, 0.05, 0.09), 12, Basis.IDENTITY, 0.0),
	]
	return {"parts": parts}


static func _stilt_house() -> Dictionary:
	var post := _c("6a4024", 0.2)
	var wall := _c("3aa89a", 0.3)
	var trim := _c("fff6e4", 0.2)
	var parts := [DecorLibrary._box(_c("8ab84a", 0.2), Vector3(0.42, 0.02, 0.36), Vector3.ZERO, Basis.IDENTITY, 0.01)]
	for x: float in [-0.13, 0.0, 0.13]:
		for z: float in [-0.1, 0.02, 0.12]:
			parts.append(DecorLibrary._cyl(post, 0.008, 0.1, Vector3(x, 0.02, z), 6))
	parts.append(DecorLibrary._box(_c("8a5430", 0.3), Vector3(0.32, 0.016, 0.26), Vector3(0, 0.12, 0.0)))
	parts.append(DecorLibrary._box(wall, Vector3(0.28, 0.12, 0.18), Vector3(0, 0.136, -0.03)))
	for x: float in [-0.07, 0.07]:
		parts.append(DecorLibrary._box(trim, Vector3(0.06, 0.06, 0.006), Vector3(x, 0.165, 0.062), Basis.IDENTITY, 0.004, 0.0))
		parts.append(DecorLibrary._box(_c("f0c860", 0.2), Vector3(0.044, 0.046, 0.008), Vector3(x, 0.172, 0.063), Basis.IDENTITY, 0.003, 0.0))
	parts.append(DecorLibrary._box(_c("6a2a1a", 0.2), Vector3(0.05, 0.09, 0.008), Vector3(0, 0.136, 0.062), Basis.IDENTITY, 0.003, 0.0))
	parts.append(_p(_c("5a3220", 0.2), ShapeKit.prism(PackedVector2Array([Vector2(-0.18, 0.0), Vector2(0.18, 0.0), Vector2(0.0, 0.16)]), 0.24, 0.01), Vector3(0, 0.256, -0.03)))
	parts.append(_p(trim, ShapeKit.prism(PackedVector2Array([Vector2(-0.14, 0.01), Vector2(0.14, 0.01), Vector2(0.0, 0.13)]), 0.008, 0.002), Vector3(0, 0.256, 0.092), Basis.IDENTITY, 0.006))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("5a3220", 0.2), ShapeKit.box(Vector3(0.012, 0.07, 0.012), 0.003, 0.001), Vector3(side * 0.018, 0.43, 0.09), _tilt(Vector3.BACK, side * 0.5), 0.006))
	for k in 4:
		parts.append(DecorLibrary._box(_c("8a5430", 0.3), Vector3(0.06, 0.012, 0.025), Vector3(0.12, 0.02 + k * 0.026, 0.13 + (3 - k) * 0.022), Basis.IDENTITY, 0.004, 0.006))
	parts.append(_p(_c("e8243e", 0.3), ShapeKit.sphere(0.02, -1.0, 8), Vector3(-0.17, 0.04, 0.13), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("2f8a3a", 0.3), ShapeKit.sphere(0.035, 0.05, 10), Vector3(-0.17, 0.025, 0.11), Basis.IDENTITY, 0.006))
	return {"parts": parts}


# --- Indonesia: toppers ---------------------------------------------------------------------------

## The leaf-and-mountain outline of a gunungan (the shadow-puppet scene marker), pointed at the top.
static func gunungan_outline(s := 1.0) -> PackedVector2Array:
	var right := [Vector2(0.0, 1.0), Vector2(0.12, 0.86), Vector2(0.26, 0.62), Vector2(0.38, 0.36), Vector2(0.44, 0.12), Vector2(0.42, -0.06), Vector2(0.3, -0.14)]
	var out := PackedVector2Array()
	for p: Vector2 in right:
		out.append(p * s)
	out.append(Vector2(0.0, -0.16) * s)
	for k in range(right.size() - 1, 0, -1):
		out.append(Vector2(-right[k].x, right[k].y) * s)
	return out


static func _gunungan_parts(s: float) -> Array:
	var parts := [
		_p(_c("e8b43a", 0.7), ShapeKit.prism(gunungan_outline(s), 0.012 * s / 0.4, 0.003), Vector3.ZERO, Basis.IDENTITY, 0.012),
		_p(_c("b8282e", 0.4), ShapeKit.prism(gunungan_outline(s * 0.86), 0.012 * s / 0.4, 0.003), Vector3(0, 0.02 * s, 0.006 * s / 0.4), Basis.IDENTITY, 0.0),
		_p(_c("1f3a6a", 0.4), ShapeKit.prism(gunungan_outline(s * 0.66), 0.012 * s / 0.4, 0.003), Vector3(0, 0.07 * s, 0.012 * s / 0.4), Basis.IDENTITY, 0.0),
	]
	# The tree of life inside: a trunk, branches and round leaves.
	var z := 0.018 * s / 0.4
	parts.append(_p(_c("8a5a2a", 0.3), ShapeKit.box(Vector3(0.05 * s, 0.5 * s, 0.01), 0.01 * s, 0.002), Vector3(0, 0.2 * s, z), Basis.IDENTITY, 0.0))
	for k in 6:
		var y := 0.1 * s + k * 0.09 * s
		var side := -1.0 if k % 2 == 0 else 1.0
		parts.append(_p(_c("8a5a2a", 0.3), ShapeKit.box(Vector3(0.16 * s * (1.0 - k * 0.1), 0.025 * s, 0.01), 0.005 * s, 0.002), Vector3(side * 0.07 * s, y, z),
			_tilt(Vector3.BACK, side * 0.5), 0.0))
		parts.append(_p(_c("4ab86a", 0.4), ShapeKit.sphere(0.035 * s, 0.025, 8), Vector3(side * 0.15 * s * (1.0 - k * 0.1), y + 0.04 * s, z), Basis.IDENTITY, 0.0))
	var gate := PackedVector2Array()
	for v: Vector2 in [Vector2(-0.1, -0.1), Vector2(0.1, -0.1), Vector2(0.1, 0.0), Vector2(0.0, 0.06), Vector2(-0.1, 0.0)]:
		gate.append(v * s)
	parts.append(_p(_c("e8b43a", 0.6), ShapeKit.prism(gate, 0.01, 0.002), Vector3(0, 0.0, z + 0.004), Basis.IDENTITY, 0.0))
	return parts


static func _gunungan() -> Dictionary:
	var parts := [_plinth("6a8a3a", 0.11, 0.06), _post(_c("3a2a1e", 0.4), 0.012, 0.26, Vector3(0, 0.06, 0), 8)]
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.38, 0), "parts": _gunungan_parts(0.4), "anim": {"kind": "turn", "amount": 0.35, "speed": 1.0}}]}


static func _komodo() -> Dictionary:
	var hide := _c("6e6a52", 0.3)
	var dark := _c("4a4636", 0.2)
	var claw := _c("e8e0c8", 0.3)
	# A sun-warmed boulder to bask on.
	var parts := [
		_p(_c("9a9080", 0.2), ShapeKit.sphere(0.2, 0.16, 14), Vector3(0, 0.02, 0), Basis.from_scale(Vector3(1.35, 1.0, 0.85))),
		_p(_c("7a7262", 0.2), ShapeKit.sphere(0.07, 0.07, 10), Vector3(-0.2, 0.01, 0.1), Basis.IDENTITY, 0.008),
		# A long low body, wider than it is tall.
		_p(hide, ShapeKit.capsule(0.07, 0.28, 14), Vector3(0, 0.17, 0), _tilt(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(0.9, 1.0, 1.15))),
		_limb(hide, Vector3(0.1, 0.18, 0), Vector3(0.22, 0.215, 0), 0.06, 0.05, 12, 0.014),
	]
	# The heavy tail drapes off the rock and curls round.
	var tail := [Vector3(-0.12, 0.165, 0.0), Vector3(-0.24, 0.135, 0.03), Vector3(-0.33, 0.08, 0.09), Vector3(-0.38, 0.03, 0.17)]
	var radii := [0.062, 0.045, 0.03, 0.01]
	for k in 3:
		parts.append(_limb(hide, tail[k], tail[k + 1], radii[k], radii[k + 1], 10, 0.014))
		if k > 0:
			parts.append(_p(hide, ShapeKit.sphere(radii[k], -1.0, 10), tail[k], Basis.IDENTITY, 0.0))
	# Four bowed legs, elbows out, claws gripping the stone.
	for x: float in [-0.09, 0.09]:
		for side: float in [-1.0, 1.0]:
			var shoulder := Vector3(x, 0.16, side * 0.06)
			var elbow := Vector3(x + 0.01, 0.13, side * 0.13)
			var foot := Vector3(x + 0.03, 0.065, side * 0.14)
			parts.append(_limb(hide, shoulder, elbow, 0.03, 0.025, 8, 0.01))
			parts.append(_p(hide, ShapeKit.sphere(0.025, -1.0, 8), elbow, Basis.IDENTITY, 0.0))
			parts.append(_limb(hide, elbow, foot, 0.025, 0.02, 8, 0.01))
			parts.append(_p(hide, ShapeKit.sphere(0.03, 0.02, 10), foot + Vector3(0.012, 0.0, 0.0), Basis.IDENTITY, 0.01))
			for c in 3:
				parts.append(_p(claw, ShapeKit.sphere(0.006, -1.0, 6), foot + Vector3(0.04, -0.004, (c - 1) * 0.014), Basis.IDENTITY, 0.0))
	# Darker blotches down the back and tail.
	for k in 7:
		parts.append(_p(dark, ShapeKit.sphere(0.02, 0.01, 8), Vector3(-0.13 + k * 0.045, 0.232 - absf(k - 3) * 0.004, ((k % 3) - 1) * 0.025), Basis.IDENTITY, 0.0))
	var head := [
		_p(hide, ShapeKit.capsule(0.045, 0.15, 12), Vector3(0.07, 0, 0), _tilt(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(0.8, 1.0, 1.0))),
		_p(dark, ShapeKit.box(Vector3(0.1, 0.005, 0.094), 0.002, 0.001), Vector3(0.09, -0.012, 0), Basis.IDENTITY, 0.0),
		_p(_c("ffcf3f", 0.4), ShapeKit.sphere(0.011, -1.0, 6), Vector3(0.04, 0.022, 0.034), Basis.IDENTITY, 0.0),
		_p(_c("ffcf3f", 0.4), ShapeKit.sphere(0.011, -1.0, 6), Vector3(0.04, 0.022, -0.034), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.006, -1.0, 6), Vector3(0.046, 0.024, 0.042), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.006, -1.0, 6), Vector3(0.046, 0.024, -0.042), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 6), Vector3(0.135, 0.014, 0.014), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 6), Vector3(0.135, 0.014, -0.014), Basis.IDENTITY, 0.0),
	]
	var tongue := [
		_p(_c("ff6a6a", 0.4), ShapeKit.box(Vector3(0.05, 0.005, 0.01), 0.002, 0.001), Vector3(0.025, 0, 0), Basis.IDENTITY, 0.0),
		_p(_c("ff6a6a", 0.4), ShapeKit.box(Vector3(0.022, 0.005, 0.007), 0.002, 0.001), Vector3(0.058, 0, 0.006), _tilt(Vector3.UP, -0.5), 0.0),
		_p(_c("ff6a6a", 0.4), ShapeKit.box(Vector3(0.022, 0.005, 0.007), 0.002, 0.001), Vector3(0.058, 0, -0.006), _tilt(Vector3.UP, 0.5), 0.0),
	]
	return {"parts": parts, "anims": [
		{"at": Vector3(0.22, 0.215, 0), "parts": head, "anim": {"kind": "turn", "amount": 0.3, "speed": 0.8}},
		{"at": Vector3(0.355, 0.203, 0), "parts": tongue, "anim": {"kind": "pulse", "amount": 0.6, "speed": 7.0}},
	]}


static func _gamelan_gong() -> Dictionary:
	var red := _c("b8282e", 0.4)
	var gold := _c("e8b43a", 0.8)
	var parts := [_block("6a3a20", Vector3(0.4, 0.04, 0.14), Vector3.ZERO)]
	for x: float in [-0.16, 0.16]:
		parts.append(_post(red, 0.022, 0.5, Vector3(x, 0.04, 0), 8))
		parts.append(_p(gold, ShapeKit.sphere(0.03, -1.0, 8), Vector3(x, 0.56, 0)))
	parts.append(_block(red, Vector3(0.44, 0.04, 0.05), Vector3(0, 0.5, 0)))
	parts.append(_p(gold, ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.04), Vector2(0.09, 0.09), Vector2(0.05, 0.07)]), 0.02, 0.004), Vector3(0.22, 0.52, 0), Basis.IDENTITY, 0.008))
	parts.append(_p(gold, ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.06, 0.04), Vector2(-0.09, 0.09), Vector2(-0.05, 0.07)]), 0.02, 0.004), Vector3(-0.22, 0.52, 0), Basis.IDENTITY, 0.008))
	var bronze := _c("c8902a", 0.9)
	var gong := [
		_p(_c("2a1a10", 0.2), ShapeKit.cylinder(0.003, 0.003, 0.05, 4), Vector3(0, -0.025, 0), Basis.IDENTITY, 0.0),
		_p(bronze, ShapeKit.cylinder(0.13, 0.13, 0.03, 28), Vector3(0, -0.18, 0), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p(bronze, ShapeKit.torus(0.115, 0.135, 28, 4), Vector3(0, -0.18, 0.016), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
		_p(_c("e8b43a", 0.9), ShapeKit.sphere(0.035, -1.0, 12), Vector3(0, -0.18, 0.02)),
	]
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.48, 0), "parts": gong, "anim": {"kind": "sway", "amount": 0.06, "speed": 2.2}}]}


# --- Indonesia: decors ----------------------------------------------------------------------------

static func _tumpeng() -> Dictionary:
	var parts := [
		DecorLibrary._tube(_c("c8a060", 0.2), 0.2, 0.18, 0.04, Vector3.ZERO, 24),
		DecorLibrary._cyl(_c("3f8a3a", 0.3), 0.19, 0.006, Vector3(0, 0.04, 0), 24, Basis.IDENTITY, 0.0),
		_p(_c("ffd04a", 0.3), ShapeKit.cone(0.1, 0.24, 20), Vector3(0, 0.166, 0)),
		_p(_c("e8342c", 0.4), ShapeKit.cone(0.02, 0.05, 8), Vector3(0, 0.3, 0)),
	]
	var sides := [["fff6e4", "ffcf3f"], ["8a4a2a", ""], ["3fa04a", ""], ["e8342c", ""], ["f0c070", ""], ["6a3a20", ""]]
	for k in 8:
		var ang := TAU * k / 8.0
		var look: Array = sides[k % sides.size()]
		var at := Vector3(cos(ang) * 0.14, 0.05, sin(ang) * 0.14)
		parts.append(_p(_c(look[0], 0.3), ShapeKit.sphere(0.028, 0.03, 10), at + Vector3(0, 0.012, 0)))
		if look[1] != "":
			parts.append(_p(_c(look[1], 0.4), ShapeKit.sphere(0.012, 0.012, 8), at + Vector3(0, 0.03, 0), Basis.IDENTITY, 0.0))
	return {"parts": parts}


static func _bonang() -> Dictionary:
	var red := _c("b8282e", 0.4)
	var gold := _c("e8b43a", 0.7)
	var bronze := _c("c8902a", 0.9)
	var parts := [
		DecorLibrary._box(red, Vector3(0.46, 0.06, 0.2), Vector3(0, 0.03, 0)),
		DecorLibrary._box(gold, Vector3(0.48, 0.015, 0.21), Vector3(0, 0.09, 0), Basis.IDENTITY, 0.005, 0.006),
	]
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.08, 0.08]:
			parts.append(DecorLibrary._box(red, Vector3(0.03, 0.03, 0.03), Vector3(x, 0.0, z), Basis.IDENTITY, 0.006))
	for row in 2:
		for k in 5:
			var at := Vector3(-0.17 + k * 0.085, 0.105, -0.045 + row * 0.09)
			parts.append(DecorLibrary._tube(bronze, 0.03, 0.036, 0.022, at, 16))
			parts.append(_p(bronze, ShapeKit.sphere(0.014, 0.022, 10), at + Vector3(0, 0.03, 0)))
	parts.append(_p(_c("6a3a20", 0.3), ShapeKit.cylinder(0.006, 0.006, 0.18, 6), Vector3(0.08, 0.16, 0.11), _tilt(Vector3.FORWARD, 1.3), 0.006))
	parts.append(_p(_c("d8342c", 0.3), ShapeKit.capsule(0.012, 0.04, 8), Vector3(0.0, 0.14, 0.11), _tilt(Vector3.FORWARD, 1.3), 0.006))
	return {"parts": parts}


# --- India: toppers -------------------------------------------------------------------------------

static func _elephant() -> Dictionary:
	var hide := _c("8a90a8", 0.3)
	var gold := _c("f0b830", 0.8)
	var parts := [_block("c8643a", Vector3(0.34, 0.03, 0.2), Vector3.ZERO)]
	parts.append(_p(hide, ShapeKit.sphere(0.13, 0.2, 16), Vector3(0, 0.22, 0), _tilt(Vector3.BACK, PI / 2.0)))
	for x: float in [-0.08, 0.08]:
		for z: float in [-0.06, 0.06]:
			parts.append(_post(hide, 0.035, 0.12, Vector3(x, 0.03, z), 10))
			parts.append(_post(_c("f6efe2", 0.3), 0.037, 0.015, Vector3(x, 0.03, z), 10, Basis.IDENTITY, 0.0))
	parts.append(_p(_c("c8202e", 0.4), ShapeKit.box(Vector3(0.18, 0.012, 0.22), 0.02, 0.004), Vector3(0, 0.31, 0)))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("c8202e", 0.4), ShapeKit.box(Vector3(0.16, 0.09, 0.012), 0.02, 0.004), Vector3(0, 0.27, side * 0.11)))
		parts.append(_p(gold, ShapeKit.box(Vector3(0.16, 0.014, 0.014), 0.004, 0.002), Vector3(0, 0.225, side * 0.117), Basis.IDENTITY, 0.0))
		for k in 3:
			parts.append(_p(gold, ShapeKit.sphere(0.008, -1.0, 6), Vector3(-0.05 + k * 0.05, 0.215, side * 0.12), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("ffcf3f", 0.6), ShapeKit.cylinder(0.025, 0.035, 0.06, 10), Vector3(0, 0.345, 0)))
	parts.append(_p(hide, ShapeKit.capsule(0.01, 0.06, 6), Vector3(-0.15, 0.22, 0), _tilt(Vector3.BACK, -0.5), 0.008))
	var head := [
		_p(hide, ShapeKit.sphere(0.085, -1.0, 14), Vector3.ZERO),
		_p(hide, ShapeKit.sphere(0.095, 0.15, 12), Vector3(-0.02, 0.0, 0.085), _tilt(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3(1.0, 1.0, 0.2))),
		_p(hide, ShapeKit.sphere(0.095, 0.15, 12), Vector3(-0.02, 0.0, -0.085), _tilt(Vector3.RIGHT, -0.2) * Basis.from_scale(Vector3(1.0, 1.0, 0.2))),
		_p(_c("ff3d8a", 0.3), ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.04), Vector2(0.025, 0.0), Vector2(0.0, -0.05), Vector2(-0.025, 0.0)]), 0.01, 0.002),
			Vector3(0.08, 0.02, 0), _tilt(Vector3.UP, PI / 2.0), 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.01, -1.0, 6), Vector3(0.07, 0.025, 0.035), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.01, -1.0, 6), Vector3(0.07, 0.025, -0.035), Basis.IDENTITY, 0.0),
		_p(_c("fff8ec", 0.4), ShapeKit.cone(0.012, 0.06, 6), Vector3(0.08, -0.04, 0.03), _tilt(Vector3.BACK, -1.9), 0.006),
		_p(_c("fff8ec", 0.4), ShapeKit.cone(0.012, 0.06, 6), Vector3(0.08, -0.04, -0.03), _tilt(Vector3.BACK, -1.9), 0.006),
		_p(gold, ShapeKit.box(Vector3(0.012, 0.06, 0.05), 0.004, 0.002), Vector3(0.075, 0.06, 0), Basis.IDENTITY, 0.006),
	]
	var trunk := [
		_p(hide, ShapeKit.cylinder(0.018, 0.03, 0.08, 10), Vector3(0, -0.04, 0)),
		_p(hide, ShapeKit.cylinder(0.014, 0.018, 0.06, 10), Vector3(0.012, -0.1, 0), _tilt(Vector3.BACK, 0.4)),
	]
	# Built facing +x, then turned three-quarters toward the viewer so the face, ears and trunk read.
	var face := Transform3D(Basis(Vector3.UP, -0.75), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": [
		{"at": face * Vector3(0.14, 0.3, 0), "parts": _moved(head, Transform3D(face.basis, Vector3.ZERO)), "anim": {"kind": "turn", "amount": 0.15, "speed": 1.0}},
		{"at": face * Vector3(0.24, 0.28, 0), "parts": _moved(trunk, Transform3D(face.basis, Vector3.ZERO)), "anim": {"kind": "sway", "amount": 0.3, "speed": 1.6}},
	]}


static func _diya_stand() -> Dictionary:
	var brass := _c("e0a83a", 0.9)
	var parts := [_p(brass, ShapeKit.cylinder(0.08, 0.12, 0.03, 20), Vector3(0, 0.015, 0)), _post(brass, 0.015, 0.36, Vector3(0, 0.03, 0), 10)]
	var flames: Array = []
	for k in 5:
		var ang := TAU * k / 5.0
		var y := 0.24 if k > 0 else 0.42
		var at := Vector3(cos(ang) * 0.1, y, sin(ang) * 0.1) if k > 0 else Vector3(0, 0.42, 0)
		if k > 0:
			parts.append(_p(brass, ShapeKit.cylinder(0.006, 0.006, 0.11, 6), Vector3(cos(ang) * 0.05, 0.22, sin(ang) * 0.05), _tilt(Vector3(-sin(ang), 0, cos(ang)), 1.2), 0.0))
		parts.append(_p(_c("c8643a", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.006), Vector2(0.04, 0.025), Vector2(0.0, 0.022)]), 12), at))
		flames.append({"at": at + Vector3(0, 0.03, 0), "parts": [_p(_c("ffcf3f", 0.0, 2.2), ShapeKit.sphere(0.012, 0.035, 8), Vector3(0, 0.015, 0), Basis.IDENTITY, 0.0)],
			"anim": {"kind": "flicker", "speed": 9.0 + k, "amount": 0.2}})
	parts.append(_p(_c("ff8a1f", 0.3), ShapeKit.torus(0.02, 0.032, 14, 4), Vector3(0, 0.33, 0), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": flames}


static func _auto_rickshaw() -> Dictionary:
	var green := _c("2fa86a", 0.4)
	var yellow := _c("ffd23f", 0.4)
	var parts := [_block("8a8a90", Vector3(0.4, 0.02, 0.24), Vector3.ZERO)]
	for at: Vector3 in [Vector3(0.12, 0.045, 0.0), Vector3(-0.1, 0.045, 0.085), Vector3(-0.1, 0.045, -0.085)]:
		parts.append(_p(_c("1d1a22", 0.3), ShapeKit.cylinder(0.042, 0.042, 0.03, 14), at + Vector3(0, 0.007, 0), _tilt(Vector3.RIGHT, PI / 2.0)))
		parts.append(_p(_c("c8ccd6", 0.7), ShapeKit.cylinder(0.018, 0.018, 0.034, 10), at + Vector3(0, 0.007, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	parts.append(_p(green, ShapeKit.box(Vector3(0.3, 0.05, 0.2), 0.02, 0.006), Vector3(-0.02, 0.09, 0)))
	parts.append(_p(green, ShapeKit.box(Vector3(0.1, 0.11, 0.14), 0.02, 0.006), Vector3(0.11, 0.15, 0)))
	parts.append(_p(_c("cfeaff", 0.8, 0.0, 0.7), ShapeKit.box(Vector3(0.01, 0.07, 0.12), 0.01, 0.002), Vector3(0.16, 0.19, 0), Basis.IDENTITY, 0.006))
	parts.append(_p(yellow, ShapeKit.box(Vector3(0.32, 0.02, 0.22), 0.03, 0.006), Vector3(-0.02, 0.27, 0)))
	parts.append(_p(yellow, ShapeKit.box(Vector3(0.02, 0.15, 0.2), 0.01, 0.004), Vector3(-0.17, 0.19, 0)))
	for z: float in [-0.095, 0.095]:
		parts.append(_p(yellow, ShapeKit.cylinder(0.008, 0.008, 0.14, 6), Vector3(0.06, 0.19, z), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("ffcf3f", 0.6, 1.0), ShapeKit.sphere(0.015, -1.0, 8), Vector3(0.165, 0.12, 0.0), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("c8202e", 0.3), ShapeKit.box(Vector3(0.14, 0.04, 0.16), 0.01, 0.004), Vector3(-0.08, 0.13, 0)))
	parts.append(_p(_c("1d1a22", 0.3), ShapeKit.box(Vector3(0.012, 0.012, 0.13), 0.004, 0.001), Vector3(0.165, 0.23, 0), Basis.IDENTITY, 0.0))
	# Turned three-quarters toward the viewer.
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, -0.6), Vector3.ZERO)), "anim": {"kind": "rock", "amount": 0.03, "speed": 6.0}}


# --- India: decors --------------------------------------------------------------------------------

static func _chai_set() -> Dictionary:
	var steel := _c("c8ccd6", 0.9)
	var chai := _c("c8945a", 0.3)
	var parts := [
		DecorLibrary._box(_c("8a5430", 0.3), Vector3(0.42, 0.02, 0.26), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_p(steel, ShapeKit.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.09, 0.05), Vector2(0.09, 0.12), Vector2(0.05, 0.16), Vector2(0.0, 0.17)]), 18), Vector3(-0.1, 0.02, -0.03)),
		_p(steel, ShapeKit.cylinder(0.01, 0.016, 0.1, 8), Vector3(-0.0, 0.11, -0.03), _tilt(Vector3.BACK, -0.9)),
		_p(_c("1d1736", 0.3), ShapeKit.torus(0.03, 0.045, 12, 4), Vector3(-0.19, 0.11, -0.03), _tilt(Vector3.RIGHT, PI / 2.0), 0.006),
	]
	for k in 3:
		var at := Vector3(0.05 + k * 0.06, 0.02, 0.05 - (k % 2) * 0.05)
		parts.append(DecorLibrary._tube(_c("e6f6ff", 0.9, 0.0, 0.5), 0.026, 0.02, 0.07, at, 14))
		parts.append(DecorLibrary._tube(chai, 0.024, 0.019, 0.055, at + Vector3(0, 0.002, 0), 14))
	parts.append(DecorLibrary._cyl(_c("fffaf0", 0.5), 0.05, 0.008, Vector3(0.13, 0.02, -0.08), 16))
	for k in 3:
		parts.append(_p(_c("e8b85a", 0.3), ShapeKit.box(Vector3(0.04, 0.012, 0.03), 0.006, 0.002), Vector3(0.12 + k * 0.012, 0.035 + k * 0.012, -0.08), _tilt(Vector3.UP, k * 0.5)))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(0.11, 0.12, 0.0))}


static func _mithai_box() -> Dictionary:
	var parts := [
		DecorLibrary._box(_c("ff3d8a", 0.4), Vector3(0.36, 0.05, 0.26), Vector3.ZERO, Basis.IDENTITY, 0.01),
		DecorLibrary._box(_c("f0b830", 0.6), Vector3(0.37, 0.012, 0.27), Vector3(0, 0.05, 0), Basis.IDENTITY, 0.004, 0.0),
		DecorLibrary._box(_c("ff3d8a", 0.4), Vector3(0.36, 0.2, 0.02), Vector3(0, 0.0, -0.14), _tilt(Vector3.RIGHT, -0.5), 0.01),
	]
	var sweets := [["ffa020", "ball"], ["f6e8c8", "diamond"], ["ffa020", "ball"], ["7ac84a", "diamond"], ["f6e8c8", "diamond"], ["ffa020", "ball"]]
	for k in sweets.size():
		var at := Vector3(-0.11 + (k % 3) * 0.11, 0.07, -0.05 + (k / 3) * 0.1)
		if sweets[k][1] == "ball":
			parts.append(_p(_c(sweets[k][0], 0.3), ShapeKit.sphere(0.035, -1.0, 12), at + Vector3(0, 0.02, 0)))
		else:
			parts.append(_p(_c(sweets[k][0], 0.3), ShapeKit.prism(PackedVector2Array([Vector2(0, 0.04), Vector2(0.04, 0), Vector2(0, -0.04), Vector2(-0.04, 0)]), 0.02, 0.004),
				at + Vector3(0, 0.01, 0), ShapeKit.FLAT))
			parts.append(_p(_c("e0e4ec", 0.9), ShapeKit.prism(PackedVector2Array([Vector2(0, 0.034), Vector2(0.034, 0), Vector2(0, -0.034), Vector2(-0.034, 0)]), 0.004, 0.001),
				at + Vector3(0, 0.022, 0), ShapeKit.FLAT, 0.0))
	return {"parts": parts}


# --- Mexico: toppers ------------------------------------------------------------------------------

static func _pinata() -> Dictionary:
	var parts := [_plinth("7a4a2a", 0.1, 0.05), _post(_c("7a4a2a", 0.3), 0.012, 0.66, Vector3(-0.12, 0.05, 0), 8),
		_p(_c("7a4a2a", 0.3), ShapeKit.cylinder(0.01, 0.01, 0.16, 6), Vector3(-0.05, 0.7, 0), _tilt(Vector3.BACK, PI / 2.0), 0.008)]
	var colours := ["ff8a1f", "ffd23f", "2f8ae8", "27c98f", "9a4ad6", "ff3d8a", "ffd23f"]
	var star := [
		_p(_c("6a4a2a", 0.2), ShapeKit.cylinder(0.003, 0.003, 0.08, 4), Vector3(0, -0.04, 0), Basis.IDENTITY, 0.0),
		_p(_c("ff3d8a", 0.3), ShapeKit.sphere(0.08, -1.0, 14), Vector3(0, -0.16, 0)),
	]
	for k in 7:
		var dir := Vector3(cos(TAU * k / 7.0), sin(TAU * k / 7.0), 0.0)
		var tip := Vector3(0, -0.16, 0) + dir * 0.12
		star.append(_p(_c(colours[k], 0.3), ShapeKit.cone(0.035, 0.12, 10), tip, Basis(Quaternion(Vector3.UP, dir))))
		star.append(_p(_c(colours[(k + 2) % 7], 0.2), ShapeKit.cylinder(0.006, 0.002, 0.08, 4), tip + dir * 0.06 + Vector3(0, -0.04, 0), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0.03, 0.7, 0), "parts": star, "anim": {"kind": "sway", "amount": 0.12, "speed": 1.4}}]}


static func _talavera_vase() -> Dictionary:
	var profile := PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.11, 0.06), Vector2(0.13, 0.15), Vector2(0.1, 0.24), Vector2(0.06, 0.29), Vector2(0.07, 0.33)])
	var parts := [
		_p(_c("fff8ec", 0.7), ShapeKit.lathe(profile, 24), Vector3.ZERO),
		_p(_c("2a5ad8", 0.6), ShapeKit.torus(0.115, 0.135, 24, 4), Vector3(0, 0.08, 0), Basis.IDENTITY, 0.0),
		_p(_c("ffc83a", 0.6), ShapeKit.torus(0.12, 0.135, 24, 3), Vector3(0, 0.17, 0), Basis.IDENTITY, 0.0),
		_p(_c("2a5ad8", 0.6), ShapeKit.torus(0.06, 0.075, 18, 3), Vector3(0, 0.3, 0), Basis.IDENTITY, 0.0),
	]
	for k in 6:
		var ang := TAU * k / 6.0
		parts.append(_p(_c("2a5ad8", 0.6), ShapeKit.sphere(0.02, -1.0, 8), Vector3(cos(ang) * 0.13, 0.13, sin(ang) * 0.13), Basis.IDENTITY, 0.0))
	var bunch: Array = []
	for k in 5:
		var ang := TAU * k / 5.0
		var at := Vector3(cos(ang) * 0.05, 0.12 + (k % 2) * 0.04, sin(ang) * 0.05)
		bunch.append(_p(_c("3f8a3a", 0.3), ShapeKit.cylinder(0.005, 0.005, 0.14, 4), at * 0.5 + Vector3(0, 0.0, 0), Basis.IDENTITY, 0.0))
		bunch.append(_p(_c("ff8a1f" if k % 2 == 0 else "ffb020", 0.3), ShapeKit.sphere(0.04, 0.05, 10), at))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.3, 0), "parts": bunch, "anim": {"kind": "sway", "amount": 0.06, "speed": 1.2}}]}


static func _papel_banner() -> Dictionary:
	var wood := _c("7a4a2a", 0.3)
	var parts := [_block("7a4a2a", Vector3(0.5, 0.03, 0.08), Vector3.ZERO)]
	for x: float in [-0.22, 0.22]:
		parts.append(_post(wood, 0.01, 0.6, Vector3(x, 0.03, 0), 6))
	var colours := ["ff3d8a", "ff8a1f", "ffd23f", "27c98f", "2f8ae8"]
	var banner := [_p(_c("6a4a2a", 0.2), ShapeKit.cylinder(0.003, 0.003, 0.44, 4), Vector3.ZERO, _tilt(Vector3.BACK, PI / 2.0), 0.0)]
	for k in 5:
		var x := -0.17 + k * 0.085
		banner.append(_p(_c(colours[k], 0.2), ShapeKit.box(Vector3(0.07, 0.09, 0.004), 0.004, 0.001), Vector3(x, -0.05, 0), Basis.IDENTITY, 0.006))
		banner.append(_p(_c("fff8ec", 0.2), ShapeKit.box(Vector3(0.016, 0.016, 0.006), 0.002, 0.001), Vector3(x, -0.04, 0), _tilt(Vector3.BACK, PI / 4.0), 0.0))
		banner.append(_p(_c("fff8ec", 0.2), ShapeKit.box(Vector3(0.05, 0.006, 0.006), 0.001, 0.0), Vector3(x, -0.08, 0), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.6, 0), "parts": banner, "anim": {"kind": "nod", "amount": 0.2, "speed": 1.8}}]}


# --- Mexico: decors -------------------------------------------------------------------------------

static func _churros() -> Dictionary:
	var parts := [
		DecorLibrary._box(_c("2a5ad8", 0.4), Vector3(0.36, 0.02, 0.22), Vector3.ZERO, Basis.IDENTITY, 0.01),
		DecorLibrary._tube(_c("fff8ec", 0.6), 0.055, 0.045, 0.1, Vector3(-0.1, 0.02, 0.0), 18),
		DecorLibrary._cyl(_c("5a2a14", 0.4), 0.05, 0.008, Vector3(-0.1, 0.11, 0.0), 18, Basis.IDENTITY, 0.0),
		DecorLibrary._ring(_c("2a5ad8", 0.5), 0.05, 0.058, Vector3(-0.1, 0.07, 0.0)),
	]
	for k in 4:
		var at := Vector3(0.04 + k * 0.035, 0.035, -0.03 + (k % 2) * 0.04)
		parts.append(_p(_c("d8943a", 0.3), ShapeKit.cylinder(0.012, 0.012, 0.2, 6), at, _tilt(Vector3.RIGHT, PI / 2.0) * _tilt(Vector3.FORWARD, 0.4 - k * 0.25)))
	for k in 6:
		parts.append(_p(_c("fff6e0", 0.2), ShapeKit.sphere(0.004, -1.0, 4), Vector3(0.05 + k * 0.02, 0.05, (k % 3) * 0.02 - 0.02), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(-0.1, 0.15, 0.0))}


static func _molcajete() -> Dictionary:
	var stone := _c("4a4440", 0.2)
	var parts := [
		_p(stone, ShapeKit.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.1, 0.02), Vector2(0.13, 0.08), Vector2(0.13, 0.08), Vector2(0.11, 0.08), Vector2(0.09, 0.05), Vector2(0.0, 0.05)]), 18), Vector3(0, 0.03, 0)),
		_p(_c("8ac04a", 0.3), ShapeKit.sphere(0.105, 0.05, 18), Vector3(0, 0.108, 0), Basis.IDENTITY, 0.0),
		_p(_c("e8342c", 0.3), ShapeKit.sphere(0.014, -1.0, 6), Vector3(0.02, 0.13, 0.03), Basis.IDENTITY, 0.0),
		_p(_c("fff8ec", 0.3), ShapeKit.sphere(0.012, -1.0, 6), Vector3(-0.03, 0.13, 0.01), Basis.IDENTITY, 0.0),
	]
	for k in 3:
		var ang := TAU * k / 3.0
		parts.append(DecorLibrary._cyl(stone, 0.025, 0.03, Vector3(cos(ang) * 0.07, 0.0, sin(ang) * 0.07), 8))
	for k in 6:
		var ang := 0.4 + k * 0.5
		parts.append(_p(_c("ffc83a", 0.3), ShapeKit.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.0), Vector2(0.025, 0.045)]), 0.006, 0.001),
			Vector3(0.16 + cos(ang) * 0.04, 0.012, sin(ang) * 0.06), _tilt(Vector3.UP, ang) * _tilt(Vector3.RIGHT, -1.2), 0.006))
	return {"parts": parts}


# --- South Korea: toppers -------------------------------------------------------------------------

static func _jeongja() -> Dictionary:
	var red := _c("b8302a", 0.4)
	var parts := [_block("a8a49a", Vector3(0.36, 0.05, 0.36), Vector3.ZERO), _block(_c("5a3a24", 0.3), Vector3(0.3, 0.025, 0.3), Vector3(0, 0.11, 0))]
	for x: float in [-0.12, 0.12]:
		for z: float in [-0.12, 0.12]:
			parts.append(_post(_c("a8a49a", 0.2), 0.016, 0.06, Vector3(x, 0.05, z), 6))
			parts.append(_post(red, 0.012, 0.22, Vector3(x, 0.135, z), 8))
	parts.append(_block(_c("2a8a6a", 0.3), Vector3(0.28, 0.035, 0.28), Vector3(0, 0.34, 0)))
	for k in 8:
		var cols := ["2a5ab8", "f0c030", "b8302a", "fbf7ee"]
		parts.append(_p(_c(cols[k % 4], 0.3), ShapeKit.box(Vector3(0.02, 0.018, 0.004), 0.002, 0.001), Vector3(-0.1 + k * 0.028, 0.357, 0.141), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("4a4e5a", 0.3), WorldArenas.roof_maker(0.2, 0.2, [[0.03, 0.025], [0.09, 0.07], [0.19, 0.11]], 0.04), Vector3(0, 0.375, 0), Basis.IDENTITY, 0.01))
	parts.append(_p(_c("3a3e48", 0.3), ShapeKit.sphere(0.02, -1.0, 8), Vector3(0, 0.49, 0)))
	return {"parts": parts}


static func _silk_lantern() -> Dictionary:
	var parts := [_plinth("5a3a24", 0.1, 0.05), _post(_c("5a3a24", 0.3), 0.012, 0.66, Vector3(-0.1, 0.05, 0), 8),
		_p(_c("5a3a24", 0.3), ShapeKit.cylinder(0.01, 0.01, 0.16, 6), Vector3(-0.03, 0.7, 0), _tilt(Vector3.BACK, PI / 2.0), 0.008)]
	var lantern := [
		_p(_c("1d1736", 0.2), ShapeKit.cylinder(0.003, 0.003, 0.06, 4), Vector3(0, -0.03, 0), Basis.IDENTITY, 0.0),
		_p(_c("f0c030", 0.7), ShapeKit.cylinder(0.04, 0.04, 0.015, 12), Vector3(0, -0.065, 0)),
		_p(_c("4a7aff", 0.3, 0.9), ShapeKit.cylinder(0.06, 0.075, 0.06, 14), Vector3(0, -0.1, 0)),
		_p(_c("ff4a3a", 0.3, 0.9), ShapeKit.cylinder(0.075, 0.06, 0.11, 14), Vector3(0, -0.185, 0)),
		_p(_c("f0c030", 0.7), ShapeKit.cylinder(0.05, 0.05, 0.015, 12), Vector3(0, -0.245, 0)),
		_p(_c("f0c030", 0.5), ShapeKit.cylinder(0.006, 0.006, 0.08, 4), Vector3(0, -0.29, 0), Basis.IDENTITY, 0.0),
		_p(_c("ff4a3a", 0.3), ShapeKit.cone(0.02, 0.05, 8), Vector3(0, -0.34, 0), _tilt(Vector3.RIGHT, PI)),
	]
	return {"parts": parts, "anims": [{"at": Vector3(0.04, 0.7, 0), "parts": lantern, "anim": {"kind": "sway", "amount": 0.1, "speed": 1.3}}]}


static func _janggu() -> Dictionary:
	var parts := [_block("5a3a24", Vector3(0.36, 0.03, 0.18), Vector3.ZERO)]
	for x: float in [-0.12, 0.12]:
		parts.append(_post(_c("5a3a24", 0.3), 0.012, 0.16, Vector3(x, 0.03, 0), 6))
	var drum := [
		_p(_c("c8302a", 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.06, 0.08), Vector2(0.025, 0.15), Vector2(0.025, 0.17),
			Vector2(0.06, 0.24), Vector2(0.09, 0.32)]), 20), Vector3(-0.16, 0, 0), _tilt(Vector3.BACK, -PI / 2.0)),
		_p(_c("fbf7ee", 0.3), ShapeKit.cylinder(0.105, 0.105, 0.012, 20), Vector3(-0.16, 0, 0), _tilt(Vector3.BACK, PI / 2.0)),
		_p(_c("fbf7ee", 0.3), ShapeKit.cylinder(0.105, 0.105, 0.012, 20), Vector3(0.16, 0, 0), _tilt(Vector3.BACK, PI / 2.0)),
		_p(_c("2a5ab8", 0.4), ShapeKit.torus(0.095, 0.11, 20, 4), Vector3(-0.155, 0, 0), _tilt(Vector3.BACK, PI / 2.0), 0.0),
		_p(_c("2a5ab8", 0.4), ShapeKit.torus(0.095, 0.11, 20, 4), Vector3(0.155, 0, 0), _tilt(Vector3.BACK, PI / 2.0), 0.0),
	]
	for k in 8:
		var ang := TAU * k / 8.0
		drum.append(_p(_c("f0c030", 0.3), ShapeKit.cylinder(0.003, 0.003, 0.3, 4), Vector3(0, sin(ang) * 0.06, cos(ang) * 0.06), _tilt(Vector3.BACK, PI / 2.0) * _tilt(Vector3.RIGHT, 0.0), 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.27, 0), "parts": drum, "anim": {"kind": "pulse", "amount": 0.04, "speed": 7.0}}]}


# --- South Korea: decors --------------------------------------------------------------------------

static func _dolsot_bowl() -> Dictionary:
	var parts := [
		DecorLibrary._box(_c("5a3a24", 0.3), Vector3(0.3, 0.02, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_p(_c("3a3438", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.11, 0.02), Vector2(0.12, 0.09), Vector2(0.12, 0.09), Vector2(0.11, 0.09), Vector2(0.1, 0.075), Vector2(0.0, 0.075)]), 20), Vector3(0, 0.02, 0)),
		DecorLibrary._cyl(_c("fbf7ee", 0.3), 0.108, 0.006, Vector3(0, 0.104, 0), 20, Basis.IDENTITY, 0.0),
	]
	var veg := ["e8402a", "3fa04a", "ff8a2a", "8a5a2a", "f0d060", "6a3a8a"]
	for k in 6:
		var ang := TAU * k / 6.0
		parts.append(_p(_c(veg[k], 0.3), ShapeKit.sphere(0.035, 0.012, 10), Vector3(cos(ang) * 0.065, 0.113, sin(ang) * 0.065), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("fffaf0", 0.3), ShapeKit.sphere(0.035, 0.014, 12), Vector3(0, 0.116, 0), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("ffb020", 0.4), ShapeKit.sphere(0.016, 0.012, 8), Vector3(0, 0.124, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("c8c0b0", 0.8), ShapeKit.box(Vector3(0.012, 0.006, 0.18), 0.003, 0.001), Vector3(0.13, 0.03, 0.0), _tilt(Vector3.UP, 0.2), 0.006))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(0, 0.16, 0))}


static func _hand_fan() -> Dictionary:
	var parts := [DecorLibrary._box(_c("5a3a24", 0.3), Vector3(0.14, 0.03, 0.1), Vector3.ZERO, Basis.IDENTITY, 0.01),
		DecorLibrary._cyl(_c("5a3a24", 0.3), 0.01, 0.12, Vector3(0, 0.03, 0), 6)]
	var fan: Array = []
	var cols := ["ff6a9a", "2ab08a", "f0c030", "2a5ab8", "ff6a9a", "2ab08a", "f0c030"]
	for k in 7:
		var ang := lerpf(-1.2, 1.2, k / 6.0)
		fan.append(_p(_c(cols[k], 0.3), ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.05, 0.22), Vector2(0.05, 0.22)]), 0.006, 0.001),
			Vector3(0, 0, 0.003 * k), _tilt(Vector3.BACK, -ang), 0.008))
	fan.append(_p(_c("f0c030", 0.8), ShapeKit.sphere(0.014, -1.0, 8), Vector3(0, 0, 0.03), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.16, 0), "parts": fan, "anim": {"kind": "sway", "amount": 0.08, "speed": 1.6}}]}


# --- Thailand: toppers ----------------------------------------------------------------------------

static func _krathong() -> Dictionary:
	# The float sits up on a gold footed tray (a phan), so it stands as tall as the other toppers.
	var gold := _c("e8b43a", 0.8)
	var stand := [
		_p(gold, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.12, 0.025), Vector2(0.05, 0.06), Vector2(0.035, 0.16),
			Vector2(0.1, 0.19), Vector2(0.19, 0.205), Vector2(0.19, 0.22), Vector2(0.0, 0.22)]), 24), Vector3.ZERO),
		_p(_c("c8302a", 0.4), ShapeKit.torus(0.035, 0.05, 14, 4), Vector3(0, 0.11, 0), Basis.IDENTITY, 0.0),
	]
	var float_parts := [_p(_c("3f8a3a", 0.3), ShapeKit.cylinder(0.11, 0.12, 0.05, 16), Vector3(0, 0.025, 0))]
	for k in 8:
		var ang := TAU * k / 8.0
		float_parts.append(_p(_c("4fa04a", 0.3), ShapeKit.cone(0.03, 0.08, 4), Vector3(cos(ang) * 0.11, 0.075, sin(ang) * 0.11), _tilt(Vector3(-sin(ang), 0, cos(ang)), -0.4)))
	for k in 6:
		var ang := TAU * k / 6.0 + 0.3
		float_parts.append(_p(_c("ff8ab8" if k % 2 == 0 else "ffd0e2", 0.3), ShapeKit.cone(0.035, 0.1, 6), Vector3(cos(ang) * 0.06, 0.095, sin(ang) * 0.06),
			_tilt(Vector3(-sin(ang), 0, cos(ang)), -0.35)))
	float_parts.append(_p(_c("ffd23f", 0.3), ShapeKit.sphere(0.03, -1.0, 8), Vector3(0, 0.085, 0)))
	float_parts.append(_post(_c("fff8ec", 0.3), 0.012, 0.09, Vector3(0, 0.095, 0), 8))
	var big := Transform3D(Basis.from_scale(Vector3.ONE * 1.35), Vector3.ZERO)
	return {"parts": stand, "anims": [
		{"at": Vector3(0, 0.22, 0), "parts": _moved(float_parts, big), "anim": {"kind": "bob", "amount": 0.012, "speed": 1.4}},
		{"at": Vector3(0, 0.22 + 0.185 * 1.35, 0), "parts": [_p(_c("ffcf3f", 0.0, 2.2), ShapeKit.sphere(0.019, 0.054, 8), Vector3(0, 0.02, 0), Basis.IDENTITY, 0.0)],
			"anim": {"kind": "flicker", "speed": 9.0, "amount": 0.2}},
	]}


static func _longtail_boat() -> Dictionary:
	var wood := _c("8a5030", 0.4)
	var parts := [_block("3a98b0", Vector3(0.46, 0.02, 0.16), Vector3.ZERO)]
	parts.append(_p(wood, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.005), Vector2(0.06, 0.05), Vector2(0.0, 0.05)]), 10), Vector3(0, 0.02, 0),
		Basis.from_scale(Vector3(1.0, 1.0, 1.0)) * _tilt(Vector3.BACK, 0.0) * Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 4.2))))
	parts.append(_p(wood, ShapeKit.cylinder(0.012, 0.02, 0.18, 8), Vector3(0.23, 0.11, 0), _tilt(Vector3.BACK, -0.5)))
	for n in 3:
		parts.append(_p(_c(["ff3d8a", "ffd23f", "2fb8ff"][n], 0.3), ShapeKit.torus(0.008, 0.02, 10, 4), Vector3(0.26 + n * 0.012, 0.15 + n * 0.02, 0), _tilt(Vector3.BACK, PI / 2.0 - 0.5), 0.0))
	parts.append(_p(_c("2a6ad8", 0.4), ShapeKit.box(Vector3(0.14, 0.04, 0.09), 0.01, 0.004), Vector3(0.0, 0.08, 0)))
	parts.append(_p(_c("c8302a", 0.4), ShapeKit.box(Vector3(0.05, 0.05, 0.05), 0.01, 0.004), Vector3(-0.2, 0.08, 0)))
	parts.append(_p(_c("c8ccd6", 0.8), ShapeKit.cylinder(0.006, 0.006, 0.26, 6), Vector3(-0.3, 0.06, 0), _tilt(Vector3.BACK, PI / 2.0 + 0.2), 0.006))
	parts.append(_p(_c("ffd23f", 0.4), ShapeKit.box(Vector3(0.01, 0.04, 0.03), 0.004, 0.001), Vector3(-0.43, 0.03, 0), Basis.IDENTITY, 0.006))
	# A striped canopy over the seats, so the boat reads from across the table.
	for x: float in [-0.08, 0.09]:
		for z: float in [-0.045, 0.045]:
			parts.append(_post(wood, 0.006, 0.11, Vector3(x, 0.06, z), 6))
	parts.append(_p(_c("c8302a", 0.3), ShapeKit.box(Vector3(0.24, 0.016, 0.13), 0.006, 0.002), Vector3(0.005, 0.178, 0)))
	parts.append(_p(_c("fff6e6", 0.3), ShapeKit.box(Vector3(0.245, 0.018, 0.04), 0.006, 0.002), Vector3(0.005, 0.179, 0), Basis.IDENTITY, 0.0))
	return {"parts": _moved(parts, Transform3D(Basis.from_scale(Vector3.ONE * 1.2), Vector3(0.05, 0, 0))), "anim": {"kind": "rock", "amount": 0.04, "speed": 2.0}}


static func _lotus_bowl() -> Dictionary:
	var parts := [
		_p(_c("f6f2ea", 0.6), ShapeKit.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.14, 0.04), Vector2(0.16, 0.12), Vector2(0.16, 0.12), Vector2(0.15, 0.12), Vector2(0.13, 0.1), Vector2(0.0, 0.1)]), 22), Vector3.ZERO),
		_p(_c("f0b830", 0.8), ShapeKit.torus(0.15, 0.165, 22, 3), Vector3(0, 0.11, 0), Basis.IDENTITY, 0.0),
		_p(_c("3aa8a8", 0.4), ShapeKit.cylinder(0.15, 0.15, 0.008, 22), Vector3(0, 0.115, 0), Basis.IDENTITY, 0.0),
		_p(_c("4f9a3a", 0.3), ShapeKit.cylinder(0.07, 0.07, 0.008, 14), Vector3(0.06, 0.122, 0.04), Basis.IDENTITY, 0.006),
		_post(_c("3f8a3a", 0.3), 0.008, 0.2, Vector3(0, 0.12, 0), 6),
	]
	var flower: Array = []
	for k in 8:
		var ang := TAU * k / 8.0
		flower.append(_p(_c("ff8ab8" if k % 2 == 0 else "ffc0d8", 0.3), ShapeKit.cone(0.035, 0.12, 6), Vector3(cos(ang) * 0.04, 0.05, sin(ang) * 0.04),
			_tilt(Vector3(-sin(ang), 0, cos(ang)), -0.5)))
	flower.append(_p(_c("ffd23f", 0.4), ShapeKit.cylinder(0.025, 0.03, 0.03, 10), Vector3(0, 0.03, 0)))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.32, 0), "parts": flower, "anim": {"kind": "sway", "amount": 0.08, "speed": 1.2}}]}


# --- Thailand: decors -----------------------------------------------------------------------------

static func _mango_sticky_rice() -> Dictionary:
	var parts := [
		DecorLibrary._cyl(_c("3f8a3a", 0.3), 0.15, 0.012, Vector3.ZERO, 22),
		DecorLibrary._cyl(_c("fff6e6", 0.5), 0.13, 0.012, Vector3(0, 0.012, 0), 22),
		# A tall mound of sticky rice under coconut cream, sprinkled with toasted mung beans.
		_p(_c("fffbf2", 0.3), ShapeKit.sphere(0.055, 0.1, 14), Vector3(-0.045, 0.055, -0.01)),
		_p(_c("fff2c8", 0.3), ShapeKit.sphere(0.04, 0.03, 12), Vector3(-0.045, 0.098, -0.01), Basis.IDENTITY, 0.0),
	]
	for k in 5:
		parts.append(_p(_c("e8c058", 0.3), ShapeKit.sphere(0.006, -1.0, 4), Vector3(-0.06 + (k % 3) * 0.015, 0.112, -0.02 + (k / 3) * 0.02), Basis.IDENTITY, 0.0))
	# Golden mango slices fanned beside it.
	for k in 5:
		var ang := -0.7 + k * 0.35
		parts.append(_p(_c("ffb81f", 0.45), ShapeKit.sphere(0.03, 0.026, 12), Vector3(0.05 + cos(ang) * 0.035, 0.032, sin(ang) * 0.055),
			_tilt(Vector3.UP, -ang) * Basis.from_scale(Vector3(1.0, 1.0, 2.0))))
	return {"parts": parts}


static func _benjarong_bowl() -> Dictionary:
	var parts := [
		_p(_c("1f8a8a", 0.7), ShapeKit.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.12, 0.04), Vector2(0.14, 0.11), Vector2(0.13, 0.14)]), 24), Vector3(0, 0.0, 0)),
		_p(_c("1f8a8a", 0.7), ShapeKit.sphere(0.135, 0.12, 22), Vector3(0, 0.14, 0)),
		_p(_c("f0b830", 0.9), ShapeKit.torus(0.13, 0.145, 22, 3), Vector3(0, 0.14, 0), Basis.IDENTITY, 0.0),
		_p(_c("f0b830", 0.9), ShapeKit.cone(0.03, 0.08, 10), Vector3(0, 0.23, 0)),
		_p(_c("f0b830", 0.9), ShapeKit.sphere(0.018, -1.0, 8), Vector3(0, 0.275, 0)),
	]
	for k in 8:
		var ang := TAU * k / 8.0
		parts.append(_p(_c("ff8ab8" if k % 2 == 0 else "ffd23f", 0.6), ShapeKit.sphere(0.018, -1.0, 8), Vector3(cos(ang) * 0.135, 0.08, sin(ang) * 0.135), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("2fa86a", 0.6), ShapeKit.sphere(0.012, -1.0, 6), Vector3(cos(ang + 0.4) * 0.12, 0.17, sin(ang + 0.4) * 0.12), Basis.IDENTITY, 0.0))
	return {"parts": parts}


# --- Vietnam: toppers -----------------------------------------------------------------------------

static func _hoi_an_lantern() -> Dictionary:
	var parts := [_plinth("4a3424", 0.1, 0.05), _post(_c("6a4428", 0.3), 0.012, 0.66, Vector3(-0.1, 0.05, 0), 8),
		_p(_c("6a4428", 0.3), ShapeKit.cylinder(0.01, 0.01, 0.16, 6), Vector3(-0.03, 0.7, 0), _tilt(Vector3.BACK, PI / 2.0), 0.008)]
	var lantern := [
		_p(_c("1d1736", 0.2), ShapeKit.cylinder(0.003, 0.003, 0.05, 4), Vector3(0, -0.025, 0), Basis.IDENTITY, 0.0),
		_p(_c("e8b43a", 0.8), ShapeKit.cylinder(0.035, 0.035, 0.02, 10), Vector3(0, -0.06, 0)),
		_p(_c("ff4a3a", 0.3, 0.9), ShapeKit.lathe(PackedVector2Array([Vector2(0.035, 0.0), Vector2(0.08, 0.04), Vector2(0.095, 0.09), Vector2(0.08, 0.14), Vector2(0.035, 0.18)]), 8),
			Vector3(0, -0.25, 0)),
		_p(_c("e8b43a", 0.8), ShapeKit.cylinder(0.035, 0.035, 0.02, 10), Vector3(0, -0.26, 0)),
		_p(_c("ff4a3a", 0.3), ShapeKit.cylinder(0.004, 0.02, 0.09, 6), Vector3(0, -0.32, 0), Basis.IDENTITY, 0.0),
	]
	for k in 8:
		var ang := TAU * k / 8.0
		lantern.append(_p(_c("e8b43a", 0.6), ShapeKit.cylinder(0.003, 0.003, 0.17, 4), Vector3(cos(ang) * 0.075, -0.16, sin(ang) * 0.075), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0.04, 0.7, 0), "parts": lantern, "anim": {"kind": "sway", "amount": 0.1, "speed": 1.2}}]}


static func _conical_hat() -> Dictionary:
	var parts := [_plinth("6a4428", 0.1, 0.05), _post(_c("6a4428", 0.3), 0.012, 0.28, Vector3(0, 0.05, 0), 8)]
	var hat := [
		_p(_c("f0dca0", 0.3), ShapeKit.cone(0.22, 0.13, 28), Vector3(0, 0.065, 0)),
		_p(_c("c8a868", 0.3), ShapeKit.torus(0.205, 0.222, 28, 3), Vector3(0, 0.005, 0), Basis.IDENTITY, 0.0),
	]
	for k in 3:
		hat.append(_p(_c("c8a868", 0.3), ShapeKit.torus(0.06 + k * 0.05, 0.065 + k * 0.05, 24, 3), Vector3(0, 0.1 - k * 0.03, 0), Basis.IDENTITY, 0.0))
	hat.append(_p(_c("e83a6a", 0.3), ShapeKit.torus(0.13, 0.14, 24, 3), Vector3(0, 0.04, 0), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.33, 0), "parts": hat, "anim": {"kind": "turn", "amount": 0.5, "speed": 0.8}}]}


static func _junk() -> Dictionary:
	var hull := _c("5a3420", 0.3)
	var sail := _c("c8402a", 0.3)
	var parts := [_block("3a6a8a", Vector3(0.46, 0.02, 0.18), Vector3.ZERO),
		_p(hull, ShapeKit.box(Vector3(0.38, 0.07, 0.12), 0.02, 0.006), Vector3(0, 0.055, 0)),
		_p(hull, ShapeKit.box(Vector3(0.1, 0.05, 0.11), 0.01, 0.004), Vector3(-0.16, 0.11, 0)),
		_p(_c("e8b43a", 0.5), ShapeKit.box(Vector3(0.38, 0.012, 0.125), 0.004, 0.001), Vector3(0, 0.085, 0), Basis.IDENTITY, 0.0)]
	for k in 3:
		var x := -0.1 + k * 0.11
		var h := 0.3 - absf(k - 1) * 0.07
		parts.append(_post(_c("3a2a1a", 0.3), 0.005, h, Vector3(x, 0.09, 0), 6, Basis.IDENTITY, 0.0))
		parts.append(_p(sail, ShapeKit.prism(PackedVector2Array([Vector2(-0.07, 0.0), Vector2(0.05, 0.0), Vector2(0.06, h * 0.75), Vector2(-0.05, h * 0.9)]), 0.006, 0.002),
			Vector3(x, 0.12, 0.008)))
		for n in 3:
			parts.append(_p(_c("3a2a1a", 0.2), ShapeKit.box(Vector3(0.12, 0.005, 0.01), 0.001, 0.0), Vector3(x, 0.12 + (n + 1) * h * 0.2, 0.013), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anim": {"kind": "rock", "amount": 0.04, "speed": 1.8}}


# --- Vietnam: decors ------------------------------------------------------------------------------

static func _phin_coffee() -> Dictionary:
	var steel := _c("c8ccd6", 0.9)
	var parts := [
		DecorLibrary._tube(_c("e6f6ff", 0.9, 0.0, 0.45), 0.05, 0.042, 0.1, Vector3(0, 0.0, 0), 18),
		DecorLibrary._tube(_c("fff2d8", 0.3), 0.04, 0.038, 0.025, Vector3(0, 0.002, 0), 16),
		DecorLibrary._tube(_c("3a2214", 0.3), 0.046, 0.04, 0.05, Vector3(0, 0.027, 0), 16),
		DecorLibrary._cyl(steel, 0.06, 0.006, Vector3(0, 0.1, 0), 18),
		DecorLibrary._tube(steel, 0.04, 0.036, 0.06, Vector3(0, 0.106, 0), 16),
		DecorLibrary._cyl(steel, 0.042, 0.008, Vector3(0, 0.166, 0), 16),
		_p(steel, ShapeKit.sphere(0.01, -1.0, 6), Vector3(0, 0.18, 0), Basis.IDENTITY, 0.0),
		_p(_c("3a2214", 0.3), ShapeKit.sphere(0.006, 0.012, 6), Vector3(0, 0.09, 0), Basis.IDENTITY, 0.0),
		DecorLibrary._cyl(_c("8a5a30", 0.3), 0.07, 0.012, Vector3(0.0, -0.012, 0), 18),
	]
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(0, 0.2, 0))}


static func _lacquer_box() -> Dictionary:
	var lacquer := _c("7a1a14", 0.9)
	var parts := [
		DecorLibrary._box(lacquer, Vector3(0.3, 0.1, 0.22), Vector3.ZERO, Basis.IDENTITY, 0.02),
		DecorLibrary._box(lacquer, Vector3(0.31, 0.04, 0.23), Vector3(0, 0.1, 0), Basis.IDENTITY, 0.02),
		DecorLibrary._box(_c("e8b43a", 0.8), Vector3(0.312, 0.008, 0.232), Vector3(0, 0.1, 0), Basis.IDENTITY, 0.004, 0.0),
	]
	for k in 5:
		var ang := k * TAU / 5.0
		parts.append(_p(_c("f4f0f8", 0.9), ShapeKit.sphere(0.022, 0.006, 10), Vector3(cos(ang) * 0.03, 0.143, sin(ang) * 0.03), _tilt(Vector3.UP, -ang) * Basis.from_scale(Vector3(1.5, 1.0, 0.8)), 0.0))
	parts.append(_p(_c("e8b43a", 0.8), ShapeKit.sphere(0.012, 0.006, 8), Vector3(0, 0.145, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("e8f0f4", 0.9), ShapeKit.box(Vector3(0.08, 0.004, 0.012), 0.002, 0.0), Vector3(0.09, 0.142, -0.06), _tilt(Vector3.UP, 0.6), 0.0))
	return {"parts": parts}


# --- China: toppers -------------------------------------------------------------------------------

static func _moon_gate() -> Dictionary:
	# The opening must close below the wall's top, or the outline crosses itself and won't fill.
	var halves: Array = WorldArenas.moon_gate_outlines(0.24, 0.42, 0.13, 0.04)
	var parts := [_block("a8a8a0", Vector3(0.52, 0.03, 0.12), Vector3.ZERO),
		_p(_c("f6f2ea", 0.3), ShapeKit.prism(halves[0], 0.06, 0.006), Vector3(0, 0.03, 0)),
		_p(_c("f6f2ea", 0.3), ShapeKit.prism(halves[1], 0.06, 0.006), Vector3(0, 0.03, 0)),
		_p(_c("a8a8a0", 0.3), ShapeKit.torus(0.13, 0.15, 28, 4), Vector3(0, 0.03 + 0.04 + 0.13, 0.0), _tilt(Vector3.RIGHT, PI / 2.0), 0.008),
		_p(_c("3a3e48", 0.3), ShapeKit.box(Vector3(0.54, 0.03, 0.1), 0.006, 0.002), Vector3(0, 0.465, 0)),
		_p(_c("3a3e48", 0.3), ShapeKit.prism(PackedVector2Array([Vector2(-0.28, 0.0), Vector2(0.28, 0.0), Vector2(0.24, 0.035), Vector2(-0.24, 0.035)]), 0.12, 0.004),
			Vector3(0, 0.48, 0.06), _tilt(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)),
	]
	for k in 4:
		parts.append(_p(_c("e83a5a" if k % 2 == 0 else "ff9ab8", 0.3), ShapeKit.sphere(0.022, -1.0, 8), Vector3(-0.2 + k * 0.035, 0.44 - (k % 2) * 0.03, 0.04), Basis.IDENTITY, 0.006))
	return {"parts": parts}


static func _porcelain_vase() -> Dictionary:
	var profile := PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.08, 0.04), Vector2(0.1, 0.18), Vector2(0.14, 0.32), Vector2(0.12, 0.4), Vector2(0.05, 0.44),
		Vector2(0.04, 0.48), Vector2(0.05, 0.5)])
	var blue := _c("1f4aa8", 0.6)
	var parts := [_p(_c("8a4a2a", 0.4), ShapeKit.cylinder(0.1, 0.11, 0.03, 18), Vector3(0, 0.015, 0)),
		_p(_c("f8f8ff", 0.9), ShapeKit.lathe(profile, 24), Vector3(0, 0.03, 0)),
		_p(blue, ShapeKit.torus(0.084, 0.098, 24, 3), Vector3(0, 0.1, 0), Basis.IDENTITY, 0.0),
		_p(blue, ShapeKit.torus(0.11, 0.124, 24, 3), Vector3(0, 0.4, 0), Basis.IDENTITY, 0.0),
		_p(blue, ShapeKit.torus(0.042, 0.054, 18, 3), Vector3(0, 0.5, 0), Basis.IDENTITY, 0.0)]
	# Painted flowers and leaves in cobalt round the belly, and a band of dots at the neck.
	for k in 8:
		var ang := TAU * k / 8.0
		var out := Vector3(cos(ang), 0, sin(ang))
		var at := out * 0.137 + Vector3(0, 0.31, 0)
		var face := Basis.looking_at(out, Vector3.UP)
		for n in 5:
			var petal_ang := TAU * n / 5.0
			parts.append(_p(blue, ShapeKit.sphere(0.012, 0.006, 8), at + face * Vector3(cos(petal_ang) * 0.016, sin(petal_ang) * 0.016, 0.0), face, 0.0))
		parts.append(_p(blue, ShapeKit.sphere(0.012, 0.006, 6), out * 0.115 + Vector3(0, 0.2, 0) + Vector3(cos(ang + 0.4), 0, sin(ang + 0.4)) * 0.01, face, 0.0))
		parts.append(_p(blue, ShapeKit.sphere(0.007, -1.0, 6), Vector3(cos(ang + 0.4) * 0.068, 0.46, sin(ang + 0.4) * 0.068), Basis.IDENTITY, 0.0))
	return {"parts": parts}


static func _octagon_pagoda() -> Dictionary:
	var parts := [_p(_c("a8a8a0", 0.2), ShapeKit.cylinder(0.15, 0.16, 0.05, 8), Vector3(0, 0.025, 0))]
	var y := 0.05
	for k in 6:
		var r := 0.1 - k * 0.01
		var h := 0.08 - k * 0.005
		parts.append(_p(_c("f6f2ea", 0.3), ShapeKit.cylinder(r, r, h, 8), Vector3(0, y + h * 0.5, 0), _tilt(Vector3.UP, PI / 8.0)))
		# A red door on four of the eight faces, turning a little each storey.
		for n in 4:
			var ang := n * PI / 2.0 + k * PI / 4.0
			parts.append(_p(_c("b82a2a", 0.4), ShapeKit.box(Vector3(r * 0.5, h * 0.62, 0.008), 0.004, 0.001),
				Vector3(sin(ang) * r * 0.93, y + h * 0.45, cos(ang) * r * 0.93), _tilt(Vector3.UP, ang), 0.0))
		y += h
		parts.append(_p(_c("5a6272", 0.3), ShapeKit.cylinder(r * 0.8, r + 0.04, 0.024, 8), Vector3(0, y + 0.012, 0), _tilt(Vector3.UP, PI / 8.0)))
		y += 0.024
	parts.append(_p(_c("e8b43a", 0.8), ShapeKit.cone(0.02, 0.12, 8), Vector3(0, y + 0.06, 0)))
	parts.append(_p(_c("e8b43a", 0.8), ShapeKit.sphere(0.018, -1.0, 8), Vector3(0, y + 0.02, 0), Basis.IDENTITY, 0.006))
	return {"parts": parts}


# --- China: decors --------------------------------------------------------------------------------

static func _dim_sum() -> Dictionary:
	var bamboo := _c("d8b878", 0.3)
	var parts := [
		DecorLibrary._tube(bamboo, 0.14, 0.14, 0.07, Vector3(-0.04, 0.0, 0.0), 22),
		DecorLibrary._ring(_c("b8985a", 0.3), 0.135, 0.15, Vector3(-0.04, 0.035, 0.0)),
		DecorLibrary._cyl(_c("e8d8b0", 0.3), 0.13, 0.008, Vector3(-0.04, 0.066, 0.0), 22, Basis.IDENTITY, 0.0),
		_p(bamboo, ShapeKit.cylinder(0.14, 0.14, 0.03, 22), Vector3(0.14, 0.04, -0.08), _tilt(Vector3.FORWARD, 1.2)),
	]
	for k in 4:
		var at := Vector3(-0.04 + (k % 2) * 0.07 - 0.035, 0.09, (k / 2) * 0.07 - 0.035)
		parts.append(_p(_c("fffaf2", 0.4), ShapeKit.sphere(0.032, 0.04, 12), at))
		parts.append(_p(_c("f0e8d8", 0.3), ShapeKit.cone(0.012, 0.02, 6), at + Vector3(0, 0.025, 0), Basis.IDENTITY, 0.0))
	parts.append(DecorLibrary._cyl(_c("f8f8ff", 0.7), 0.035, 0.012, Vector3(0.1, 0.0, 0.1), 14))
	parts.append(DecorLibrary._cyl(_c("3a1a10", 0.4), 0.03, 0.006, Vector3(0.1, 0.012, 0.1), 14, Basis.IDENTITY, 0.0))
	parts.append(_p(_c("b82a2a", 0.4), ShapeKit.box(Vector3(0.006, 0.006, 0.2), 0.002, 0.0), Vector3(0.15, 0.01, 0.0), _tilt(Vector3.UP, 0.2), 0.004))
	parts.append(_p(_c("b82a2a", 0.4), ShapeKit.box(Vector3(0.006, 0.006, 0.2), 0.002, 0.0), Vector3(0.165, 0.01, 0.0), _tilt(Vector3.UP, 0.25), 0.004))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(-0.04, 0.14, 0.0))}


static func _gaiwan_tea() -> Dictionary:
	var porcelain := _c("f8f8ff", 0.8)
	var blue := _c("1f4aa8", 0.6)
	var parts := [
		DecorLibrary._box(_c("5a3a24", 0.4), Vector3(0.36, 0.025, 0.24), Vector3.ZERO, Basis.IDENTITY, 0.01),
		DecorLibrary._cyl(porcelain, 0.07, 0.01, Vector3(-0.08, 0.025, 0.0), 18),
		_p(porcelain, ShapeKit.lathe(PackedVector2Array([Vector2(0.025, 0.0), Vector2(0.05, 0.03), Vector2(0.06, 0.06), Vector2(0.06, 0.06), Vector2(0.055, 0.06), Vector2(0.045, 0.045), Vector2(0.0, 0.045)]), 18), Vector3(-0.08, 0.035, 0.0)),
		_p(porcelain, ShapeKit.sphere(0.058, 0.03, 18), Vector3(-0.08, 0.1, 0.0)),
		_p(porcelain, ShapeKit.sphere(0.012, -1.0, 8), Vector3(-0.08, 0.118, 0.0), Basis.IDENTITY, 0.006),
		_p(blue, ShapeKit.torus(0.054, 0.062, 18, 3), Vector3(-0.08, 0.075, 0.0), Basis.IDENTITY, 0.0),
		_p(_c("8a4a2a", 0.5), ShapeKit.sphere(0.06, 0.08, 16), Vector3(0.08, 0.065, -0.02)),
		_p(_c("8a4a2a", 0.5), ShapeKit.cylinder(0.008, 0.014, 0.06, 8), Vector3(0.145, 0.08, -0.02), _tilt(Vector3.BACK, -0.9)),
		_p(_c("8a4a2a", 0.5), ShapeKit.torus(0.02, 0.03, 12, 4), Vector3(0.02, 0.07, -0.02), _tilt(Vector3.RIGHT, PI / 2.0), 0.006),
		_p(_c("8a4a2a", 0.5), ShapeKit.sphere(0.012, -1.0, 8), Vector3(0.08, 0.11, -0.02), Basis.IDENTITY, 0.006),
	]
	for k in 2:
		parts.append(DecorLibrary._tube(porcelain, 0.025, 0.018, 0.03, Vector3(0.04 + k * 0.07, 0.025, 0.08), 14))
		parts.append(DecorLibrary._cyl(_c("c8a050", 0.3), 0.022, 0.004, Vector3(0.04 + k * 0.07, 0.048, 0.08), 12, Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(-0.08, 0.14, 0.0))}


# --- Italy: toppers -------------------------------------------------------------------------------

static func _gondola() -> Dictionary:
	# A model gondola on a display stand, so the long, low boat reads from across the table.
	var gold := _c("e8b43a", 0.8)
	var wood := _c("6a4028", 0.35)
	var oval := Basis.from_scale(Vector3(1.0, 1.0, 0.5))
	var parts := [
		_p(wood, ShapeKit.lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.31, 0.02), Vector2(0.29, 0.045), Vector2(0.0, 0.045)]), 28), Vector3.ZERO, oval),
		_p(_c("3f8f9a", 0.6), ShapeKit.cylinder(0.25, 0.25, 0.008, 28), Vector3(0, 0.048, 0), oval, 0.0),
		_p(gold, ShapeKit.torus(0.285, 0.3, 28, 4), Vector3(0, 0.03, 0), oval, 0.0),
	]
	for x: float in [-0.11, 0.11]:
		parts.append(_post(gold, 0.012, 0.07, Vector3(x, 0.045, 0.0), 10))
		parts.append(_p(gold, ShapeKit.box(Vector3(0.03, 0.02, 0.07), 0.006, 0.002), Vector3(x, 0.12, 0.0)))
	# Two striped mooring poles with gold caps behind the boat.
	for x: float in [-0.17, 0.17]:
		parts.append(_post(_c("fbf6ea", 0.3), 0.013, 0.6, Vector3(x, 0.045, -0.1), 10))
		for k in 4:
			parts.append(_p(_c("2a4ab0" if x < 0.0 else "c8302a", 0.3), ShapeKit.cylinder(0.0155, 0.0155, 0.055, 10), Vector3(x, 0.13 + k * 0.13, -0.1), Basis.IDENTITY, 0.0))
		parts.append(_p(gold, ShapeKit.sphere(0.026, -1.0, 10), Vector3(x, 0.67, -0.1), Basis.IDENTITY, 0.008))
	var black := _c("1d1a22", 0.6)
	var hull := PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.018, -0.17), Vector2(0.034, -0.08), Vector2(0.036, 0.03), Vector2(0.026, 0.13), Vector2(0.012, 0.19), Vector2(0.0, 0.21)])
	var boat := [
		_p(black, ShapeKit.lathe(hull, 16), Vector3.ZERO, Basis(Vector3.BACK, -PI / 2.0) * Basis.from_scale(Vector3(0.6, 1.0, 1.0))),
		_limb(black, Vector3(0.19, 0.0, 0), Vector3(0.215, 0.04, 0), 0.012, 0.01),
		_limb(black, Vector3(0.215, 0.038, 0), Vector3(0.222, 0.075, 0), 0.01, 0.008),
		_limb(black, Vector3(-0.18, 0.0, 0), Vector3(-0.205, 0.035, 0), 0.012, 0.008),
		_limb(black, Vector3(-0.205, 0.033, 0), Vector3(-0.2, 0.06, 0), 0.008, 0.006),
		_p(_c("dfe4ee", 0.9), ShapeKit.prism(PackedVector2Array([Vector2(-0.008, 0.0), Vector2(0.01, 0.0), Vector2(0.01, 0.01), Vector2(0.03, 0.016), Vector2(0.01, 0.024),
			Vector2(0.03, 0.03), Vector2(0.01, 0.038), Vector2(0.03, 0.044), Vector2(0.01, 0.052), Vector2(0.02, 0.066), Vector2(0.0, 0.072), Vector2(-0.012, 0.062)]), 0.006, 0.001),
			Vector3(0.222, 0.07, 0), Basis.IDENTITY, 0.006),
		_p(_c("b8182a", 0.4), ShapeKit.box(Vector3(0.08, 0.022, 0.044), 0.008, 0.003), Vector3(-0.04, 0.028, 0)),
		_p(gold, ShapeKit.box(Vector3(0.084, 0.006, 0.048), 0.003, 0.001), Vector3(-0.04, 0.04, 0), Basis.IDENTITY, 0.0),
		_p(gold, ShapeKit.sphere(0.008, -1.0, 8), Vector3(0.04, 0.026, 0.018), Basis.IDENTITY, 0.0),
		_p(gold, ShapeKit.sphere(0.008, -1.0, 8), Vector3(0.04, 0.026, -0.018), Basis.IDENTITY, 0.0),
		_limb(_c("c89a5a", 0.3), Vector3(-0.15, 0.03, 0.025), Vector3(0.12, -0.01, 0.06), 0.004, 0.004, 6, 0.004),
	]
	var big := Transform3D(Basis.from_scale(Vector3.ONE * 1.45), Vector3.ZERO)
	return {"parts": parts, "anims": [{"at": Vector3(0.0, 0.17, 0.0), "parts": _moved(boat, big), "anim": {"kind": "rock", "amount": 0.03, "speed": 1.2}}]}


static func _pizza_oven() -> Dictionary:
	var stone := _c("d8c8a8", 0.2)
	var brick := _c("c8643a", 0.3)
	var wood_log := _c("8a5a3a", 0.2)
	var parts := [
		_block(stone, Vector3(0.34, 0.2, 0.3), Vector3.ZERO),
		_p(_c("2a1e1a", 0.1), ShapeKit.box(Vector3(0.22, 0.11, 0.02), 0.01, 0.002), Vector3(0, 0.09, 0.145), Basis.IDENTITY, 0.0),
		_block(_c("a89878", 0.2), Vector3(0.37, 0.03, 0.33), Vector3(0, 0.2, 0)),
		_p(_c("f0e6d4", 0.25), ShapeKit.lathe(PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.155, 0.03), Vector2(0.14, 0.1), Vector2(0.1, 0.16), Vector2(0.05, 0.19),
			Vector2(0.0, 0.2)]), 24), Vector3(0, 0.23, -0.02)),
		_p(brick, ShapeKit.prism(WorldArenas.round_arch(0.15, 0.13), 0.07, 0.008), Vector3(0, 0.23, 0.11)),
		_p(_c("ff9a3a", 0.0, 1.4), ShapeKit.prism(WorldArenas.round_arch(0.1, 0.09), 0.01, 0.002), Vector3(0, 0.23, 0.147), Basis.IDENTITY, 0.0),
		_post(brick, 0.024, 0.14, Vector3(0, 0.36, 0.06), 10),
		_p(brick, ShapeKit.cylinder(0.034, 0.03, 0.02, 10), Vector3(0, 0.505, 0.06)),
	]
	for k in 5:
		parts.append(_p(wood_log, ShapeKit.cylinder(0.019, 0.019, 0.04, 8), Vector3(-0.07 + (k % 3) * 0.05 + (k / 3) * 0.025, 0.06 + (k / 3) * 0.036, 0.15), _tilt(Vector3.RIGHT, PI / 2.0), 0.006))
	# A pizza on its peel, resting on the hearth with the handle out to the side.
	parts.append(_p(_c("d8a868", 0.3), ShapeKit.cylinder(0.075, 0.075, 0.008, 20), Vector3(0.1, 0.236, 0.1)))
	parts.append(_p(_c("d8a868", 0.3), ShapeKit.box(Vector3(0.2, 0.012, 0.018), 0.004, 0.001), Vector3(0.26, 0.236, 0.12), _tilt(Vector3.UP, 0.15)))
	parts.append(_p(_c("f0c070", 0.3), ShapeKit.cylinder(0.064, 0.066, 0.014, 20), Vector3(0.1, 0.247, 0.1)))
	parts.append(_p(_c("d8342c", 0.4), ShapeKit.cylinder(0.052, 0.052, 0.006, 20), Vector3(0.1, 0.255, 0.1), Basis.IDENTITY, 0.0))
	for k in 5:
		var ang := TAU * k / 5.0
		parts.append(_p(_c("fffaf0", 0.3), ShapeKit.sphere(0.012, 0.008, 8), Vector3(0.1 + cos(ang) * 0.03, 0.259, 0.1 + sin(ang) * 0.03), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("3a9a3a", 0.3), ShapeKit.sphere(0.008, 0.005, 6), Vector3(0.1 + cos(ang + 0.6) * 0.018, 0.26, 0.1 + sin(ang + 0.6) * 0.018), Basis.IDENTITY, 0.0))
	var flame := [_p(_c("ffcf3f", 0.0, 2.0), ShapeKit.sphere(0.02, 0.05, 8), Vector3(-0.015, 0.0, 0), Basis.IDENTITY, 0.0),
		_p(_c("ff8a2a", 0.0, 1.8), ShapeKit.sphere(0.018, 0.04, 8), Vector3(0.018, -0.004, 0), Basis.IDENTITY, 0.0)]
	var puff := _c("e8e4e0", 0.0, 0.0, 0.7)
	var big := Transform3D(Basis.from_scale(Vector3.ONE * 1.15), Vector3.ZERO)
	return {"parts": _moved(parts, big), "anims": [
		{"at": Vector3(0, 0.27, 0.165) * 1.15, "parts": flame, "anim": {"kind": "flicker", "amount": 0.25, "speed": 9.0}},
		{"at": Vector3(0, 0.6, 0.06) * 1.15, "parts": [_p(puff, ShapeKit.sphere(0.035, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)], "anim": {"kind": "steam", "speed": 0.5, "amount": 0.3}},
		{"at": Vector3(0.01, 0.6, 0.07) * 1.15, "parts": [_p(puff, ShapeKit.sphere(0.028, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)], "anim": {"kind": "steam", "speed": 0.5, "amount": 0.3, "phase": 0.5}},
	]}


static func _tuscan_tower() -> Dictionary:
	var stone := _c("d8c49a", 0.2)
	var dark := _c("3a3040", 0.1)
	var green := _c("2f5a32", 0.3)
	var parts := [
		_p(_c("7aa04a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.19, 0.03), Vector2(0.13, 0.065), Vector2(0.0, 0.08)]), 24), Vector3.ZERO),
		_block(stone, Vector3(0.11, 0.5, 0.11), Vector3(0.04, 0.05, -0.04)),
		_block(stone, Vector3(0.125, 0.025, 0.125), Vector3(0.04, 0.55, -0.04)),
		_block(_c("f0c070", 0.25), Vector3(0.15, 0.11, 0.1), Vector3(-0.07, 0.05, 0.06)),
		_p(_c("c4603a", 0.3), ShapeKit.prism(PackedVector2Array([Vector2(-0.09, 0.0), Vector2(0.09, 0.0), Vector2(0.0, 0.055)]), 0.12, 0.006), Vector3(-0.07, 0.16, 0.06)),
		_p(_c("3f6a3a", 0.2), ShapeKit.box(Vector3(0.026, 0.05, 0.006), 0.004, 0.001), Vector3(-0.105, 0.115, 0.112), Basis.IDENTITY, 0.0),
		_p(_c("3f6a3a", 0.2), ShapeKit.box(Vector3(0.026, 0.05, 0.006), 0.004, 0.001), Vector3(-0.035, 0.115, 0.112), Basis.IDENTITY, 0.0),
		_p(_c("6a3a24", 0.2), ShapeKit.box(Vector3(0.03, 0.06, 0.006), 0.004, 0.001), Vector3(-0.07, 0.08, 0.112), Basis.IDENTITY, 0.0),
		_p(_c("e8343a", 0.3), ShapeKit.sphere(0.012, -1.0, 6), Vector3(-0.1, 0.06, 0.12), Basis.IDENTITY, 0.004),
	]
	for k in 3:
		parts.append(_p(dark, ShapeKit.box(Vector3(0.02, 0.05, 0.004), 0.004, 0.0), Vector3(0.04, 0.24 + k * 0.1, 0.016), Basis.IDENTITY, 0.0))
	var cypress := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.032, 0.03), Vector2(0.04, 0.1), Vector2(0.03, 0.2), Vector2(0.012, 0.28), Vector2(0.0, 0.3)])
	parts.append(_post(_c("5a4030", 0.2), 0.006, 0.04, Vector3(0.13, 0.05, 0.07), 6))
	parts.append(_p(green, ShapeKit.lathe(cypress, 12), Vector3(0.13, 0.08, 0.07)))
	parts.append(_post(_c("5a4030", 0.2), 0.005, 0.04, Vector3(-0.15, 0.04, -0.04), 6))
	parts.append(_p(green, ShapeKit.lathe(cypress, 12), Vector3(-0.15, 0.07, -0.04), Basis.from_scale(Vector3.ONE * 0.75)))
	return {"parts": parts}


# --- Italy: decors --------------------------------------------------------------------------------

static func _espresso_set() -> Dictionary:
	var china := _c("fbf8f2", 0.6)
	var cup := PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.03, 0.006), Vector2(0.036, 0.03), Vector2(0.038, 0.05), Vector2(0.038, 0.05), Vector2(0.033, 0.05),
		Vector2(0.03, 0.044), Vector2(0.0, 0.044)])
	var parts: Array = []
	for at: Vector3 in [Vector3(-0.09, 0.0, 0.03), Vector3(0.04, 0.0, -0.06)]:
		parts.append(DecorLibrary._cyl(china, 0.062, 0.008, at, 20, Basis.IDENTITY, 0.008))
		parts.append(_p(china, ShapeKit.lathe(cup, 20), at + Vector3(0, 0.008, 0), Basis.IDENTITY, 0.01))
		parts.append(DecorLibrary._cyl(_c("8a5a30", 0.3), 0.03, 0.004, at + Vector3(0, 0.05, 0), 16, Basis.IDENTITY, 0.0))
		parts.append(DecorLibrary._cyl(_c("c8945a", 0.2), 0.018, 0.0045, at + Vector3(-0.004, 0.0505, 0.003), 12, Basis.IDENTITY, 0.0))
		parts.append(_p(china, ShapeKit.torus(0.008, 0.016, 12, 4), at + Vector3(0.044, 0.035, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.006))
		parts.append(_p(_c("c8ccd6", 0.9), ShapeKit.box(Vector3(0.008, 0.004, 0.06), 0.002, 0.0), at + Vector3(-0.04, 0.011, 0.02), _tilt(Vector3.UP, 0.5), 0.004))
	parts.append(DecorLibrary._cyl(china, 0.06, 0.008, Vector3(0.1, 0.0, 0.08), 20, Basis.IDENTITY, 0.008))
	for k in 3:
		var at := Vector3(0.085 + k * 0.016, 0.016 + (k % 2) * 0.012, 0.07 + k * 0.012)
		parts.append(_p(_c("e0b070", 0.3), ShapeKit.box(Vector3(0.06, 0.018, 0.024), 0.006, 0.002), at, _tilt(Vector3.UP, 0.4 + k * 0.5), 0.006))
		parts.append(_p(_c("fff2d8", 0.2), ShapeKit.sphere(0.006, 0.004, 6), at + Vector3(0.008, 0.009, 0.004), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(-0.09, 0.09, 0.03))}


static func _fresh_pasta() -> Dictionary:
	var pasta := _c("f2d878", 0.3)
	var parts := [
		DecorLibrary._box(_c("c89a5a", 0.3), Vector3(0.42, 0.02, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_p(_c("f6eedc", 0.1), ShapeKit.lathe(PackedVector2Array([Vector2(0.095, 0.0), Vector2(0.075, 0.012), Vector2(0.048, 0.024), Vector2(0.034, 0.022), Vector2(0.0, 0.016)]), 20),
			Vector3(-0.11, 0.02, -0.05), Basis.IDENTITY, 0.012),
		_p(_c("ffc83a", 0.6), ShapeKit.sphere(0.024, 0.016, 12), Vector3(-0.11, 0.04, -0.05), Basis.IDENTITY, 0.006),
		_p(_c("fbf6ee", 0.4), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.006), Vector2(0.028, 0.022), Vector2(0.026, 0.022), Vector2(0.0, 0.008)]), 14),
			Vector3(-0.17, 0.02, 0.06), _tilt(Vector3.BACK, 0.4), 0.008),
		_p(_c("d8a868", 0.3), ShapeKit.cylinder(0.017, 0.017, 0.26, 12), Vector3(-0.02, 0.038, 0.1), _tilt(Vector3.BACK, PI / 2.0), 0.008),
		_p(_c("b8884a", 0.3), ShapeKit.cylinder(0.009, 0.009, 0.05, 8), Vector3(0.135, 0.038, 0.1), _tilt(Vector3.BACK, PI / 2.0), 0.006),
		_p(_c("b8884a", 0.3), ShapeKit.cylinder(0.009, 0.009, 0.05, 8), Vector3(-0.175, 0.038, 0.1), _tilt(Vector3.BACK, PI / 2.0), 0.006),
	]
	for at: Vector3 in [Vector3(0.03, 0.02, 0.0), Vector3(0.12, 0.02, -0.02), Vector3(0.07, 0.02, -0.1)]:
		parts.append(_p(pasta, ShapeKit.torus(0.014, 0.045, 18, 6), at + Vector3(0, 0.012, 0), Basis.from_scale(Vector3(1.0, 1.4, 1.0)), 0.005))
		parts.append(_p(pasta, ShapeKit.sphere(0.03, 0.022, 12), at + Vector3(0, 0.016, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("e8c060", 0.3), ShapeKit.torus(0.022, 0.028, 14, 3), at + Vector3(0.004, 0.026, 0.002), _tilt(Vector3.RIGHT, 0.3), 0.0))
	for at: Vector3 in [Vector3(0.16, 0.0, 0.1), Vector3(0.18, 0.0, 0.05)]:
		parts.append(_p(_c("e8342c", 0.5), ShapeKit.sphere(0.03, 0.05, 14), at + Vector3(0, 0.045, 0), Basis.IDENTITY, 0.008))
		parts.append(_p(_c("3a8a3a", 0.3), ShapeKit.cylinder(0.0, 0.014, 0.012, 5), at + Vector3(0, 0.074, 0), Basis.IDENTITY, 0.004))
	parts.append(_limb(_c("3a8a3a", 0.3), Vector3(0.16, 0.078, 0.1), Vector3(0.18, 0.078, 0.05), 0.003, 0.003, 5, 0.004))
	for k in 3:
		parts.append(_p(_c("3faa4a", 0.3), ShapeKit.sphere(0.02, 0.008, 10), Vector3(-0.06 + k * 0.024, 0.024, -0.1 + (k % 2) * 0.016), _tilt(Vector3.UP, k * 1.1) * Basis.from_scale(Vector3(1.0, 1.0, 0.55)), 0.004))
	return {"parts": parts}


## A thin flat triangle through three points (canopy panels, roof gores).
static func _tri_panel(color: Variant, p0: Vector3, p1: Vector3, p2: Vector3, depth := 0.004, hull := 0.004) -> Dictionary:
	var x := (p1 - p0).normalized()
	var n := (p1 - p0).cross(p2 - p0).normalized()
	var y := n.cross(x)
	var o := (p0 + p1 + p2) / 3.0
	var poly := PackedVector2Array()
	for p: Vector3 in [p0, p1, p2]:
		poly.append(Vector2((p - o).dot(x), (p - o).dot(y)))
	return _p(color, ShapeKit.prism(poly, depth, depth * 0.3), o, Basis(x, y, n), hull)


## A striped cone canopy (parasol, carousel roof): `count` panels from the rim up to the apex.
static func _striped_canopy(colors: Array, r: float, h: float, y: float, count: int) -> Array:
	var parts: Array = []
	var apex := Vector3(0, y + h, 0)
	for k in count:
		var a0 := TAU * k / count
		var a1 := TAU * (k + 1) / count
		parts.append(_tri_panel(colors[k % colors.size()], Vector3(cos(a0) * r, y, sin(a0) * r), Vector3(cos(a1) * r, y, sin(a1) * r), apex, 0.006, 0.006))
	return parts


# --- France: toppers ------------------------------------------------------------------------------

static func _cafe_table() -> Dictionary:
	var iron := _c("2a2a34", 0.4)
	var rattan := _c("d8b070", 0.3)
	var wood := _c("6a3a24", 0.3)
	var china := _c("fbf8f2", 0.6)
	var parts := [
		_p(_c("b8b4ac", 0.2), ShapeKit.cylinder(0.2, 0.21, 0.03, 24), Vector3(0, 0.015, 0)),
		_p(iron, ShapeKit.cylinder(0.05, 0.06, 0.012, 16), Vector3(0, 0.036, 0)),
		_post(iron, 0.008, 0.17, Vector3(0, 0.03, 0), 8),
		_p(_c("f6f2ea", 0.7), ShapeKit.cylinder(0.08, 0.08, 0.012, 24), Vector3(0, 0.206, 0)),
		_p(_c("c8c0b0", 0.3), ShapeKit.torus(0.075, 0.083, 24, 3), Vector3(0, 0.2, 0), Basis.IDENTITY, 0.0),
		_post(_c("fbf6ea", 0.3), 0.006, 0.42, Vector3(0, 0.212, 0), 8),
		_p(_c("e8c060", 0.8), ShapeKit.sphere(0.012, -1.0, 8), Vector3(0, 0.66, 0), Basis.IDENTITY, 0.006),
	]
	parts.append_array(_striped_canopy([_c("c8302a", 0.3), _c("fbf6ea", 0.3)], 0.21, 0.08, 0.565, 10))
	for side: float in [-1.0, 1.0]:
		var cx := side * 0.13
		parts.append(_p(rattan, ShapeKit.cylinder(0.042, 0.042, 0.012, 16), Vector3(cx, 0.12, 0.02)))
		for leg in 4:
			parts.append(_post(wood, 0.004, 0.09, Vector3(cx + (0.03 if leg % 2 == 0 else -0.03), 0.03, 0.02 + (0.03 if leg < 2 else -0.03)), 6, Basis.IDENTITY, 0.006))
		parts.append(_p(wood, ShapeKit.torus(0.028, 0.036, 16, 4), Vector3(cx + side * 0.038, 0.168, 0.02), _tilt(Vector3.BACK, PI / 2.0), 0.006))
		parts.append(_p(rattan, ShapeKit.cylinder(0.029, 0.029, 0.006, 14), Vector3(cx + side * 0.038, 0.168, 0.02), _tilt(Vector3.BACK, PI / 2.0), 0.0))
	# A cup of coffee and a croissant on the table.
	parts.append(DecorLibrary._cyl(china, 0.024, 0.004, Vector3(0.03, 0.212, 0.02), 14, Basis.IDENTITY, 0.008))
	parts.append(_p(china, ShapeKit.lathe(PackedVector2Array([Vector2(0.011, 0.0), Vector2(0.016, 0.014), Vector2(0.016, 0.022), Vector2(0.013, 0.022), Vector2(0.0, 0.018)]), 14),
		Vector3(0.03, 0.216, 0.02)))
	parts.append(_p(_c("d89a48", 0.4), ShapeKit.capsule(0.01, 0.045, 10), Vector3(-0.03, 0.222, -0.01), _tilt(Vector3.UP, 0.4) * _tilt(Vector3.BACK, PI / 2.0), 0.006))
	return {"parts": parts}


static func _boulevard_lamp() -> Dictionary:
	var iron := _c("2a4a3a", 0.5)
	var gold := _c("e8c060", 0.8)
	var parts := [
		_block(_c("b8b4ac", 0.2), Vector3(0.17, 0.03, 0.17), Vector3.ZERO),
		_p(iron, ShapeKit.lathe(PackedVector2Array([Vector2(0.065, 0.0), Vector2(0.065, 0.02), Vector2(0.048, 0.045), Vector2(0.032, 0.1), Vector2(0.024, 0.12),
			Vector2(0.024, 0.13), Vector2(0.0, 0.13)]), 16), Vector3(0, 0.03, 0)),
		_post(iron, 0.014, 0.42, Vector3(0, 0.15, 0), 10),
		_p(gold, ShapeKit.torus(0.012, 0.024, 12, 4), Vector3(0, 0.3, 0), Basis.IDENTITY, 0.0),
		_p(iron, ShapeKit.torus(0.012, 0.026, 12, 4), Vector3(0, 0.565, 0), Basis.IDENTITY, 0.006),
		_p(iron, ShapeKit.frustum(4, 0.03, 0.042, 0.022, PI / 4.0), Vector3(0, 0.585, 0)),
		_p(_c("ffe8a8", 0.2, 1.3), ShapeKit.frustum(4, 0.042, 0.058, 0.09, PI / 4.0), Vector3(0, 0.64, 0)),
		_p(iron, ShapeKit.frustum(4, 0.074, 0.0, 0.055, PI / 4.0), Vector3(0, 0.712, 0)),
		_p(gold, ShapeKit.sphere(0.012, -1.0, 8), Vector3(0, 0.748, 0), Basis.IDENTITY, 0.006),
		# A hanging basket of geraniums on a little arm.
		_limb(iron, Vector3(0, 0.5, 0), Vector3(0.11, 0.52, 0), 0.005, 0.005, 6, 0.006),
		_limb(iron, Vector3(0.11, 0.52, 0), Vector3(0.11, 0.47, 0), 0.003, 0.003, 4, 0.0),
		_p(_c("8a5a30", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.01), Vector2(0.04, 0.035), Vector2(0.0, 0.035)]), 14), Vector3(0.11, 0.42, 0)),
	]
	for k in 4:
		var ang := PI / 4.0 + k * PI / 2.0
		parts.append(_limb(iron, Vector3(cos(ang) * 0.042, 0.595, sin(ang) * 0.042), Vector3(cos(ang) * 0.058, 0.685, sin(ang) * 0.058), 0.004, 0.004, 4, 0.004))
	for k in 6:
		var ang := TAU * k / 6.0
		parts.append(_p(_c("e8344a" if k % 2 == 0 else "ff7aa0", 0.3), ShapeKit.sphere(0.014, -1.0, 8), Vector3(0.11 + cos(ang) * 0.03, 0.46, sin(ang) * 0.03), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("3f8a3a", 0.3), ShapeKit.sphere(0.026, 0.02, 10), Vector3(0.11, 0.455, 0), Basis.IDENTITY, 0.0))
	return {"parts": parts}


## A carousel horse facing +x: a white body with a gold mane and tail, a red saddle, galloping legs.
static func _carousel_horse(coat: String) -> Array:
	var body := _c(coat, 0.5)
	var gold := _c("e8c060", 0.8)
	var parts := [
		_p(body, ShapeKit.capsule(0.022, 0.09, 12), Vector3.ZERO, _tilt(Vector3.BACK, PI / 2.0), 0.006),
		_limb(body, Vector3(0.03, 0.008, 0), Vector3(0.05, 0.05, 0), 0.013, 0.01, 8, 0.006),
		_limb(body, Vector3(0.048, 0.056, 0), Vector3(0.075, 0.036, 0), 0.012, 0.008, 8, 0.006),
		_limb(gold, Vector3(0.026, 0.028, 0), Vector3(0.046, 0.066, 0), 0.006, 0.004, 6, 0.004),
		_limb(gold, Vector3(-0.045, 0.006, 0), Vector3(-0.072, -0.022, 0), 0.006, 0.003, 6, 0.004),
		_p(_c("c8302a", 0.4), ShapeKit.box(Vector3(0.032, 0.008, 0.044), 0.004, 0.001), Vector3(0.0, 0.022, 0), Basis.IDENTITY, 0.004),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 6), Vector3(0.062, 0.05, 0.009), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 6), Vector3(0.062, 0.05, -0.009), Basis.IDENTITY, 0.0),
	]
	for z: float in [-0.01, 0.01]:
		parts.append(_limb(body, Vector3(0.03, -0.012, z), Vector3(0.062, -0.04, z), 0.006, 0.004, 6, 0.004))
		parts.append(_limb(body, Vector3(-0.03, -0.012, z), Vector3(-0.058, -0.045, z), 0.006, 0.004, 6, 0.004))
	return parts


static func _carousel() -> Dictionary:
	var gold := _c("e8c060", 0.8)
	var red := _c("c8302a", 0.4)
	var cream := _c("fbf4e4", 0.3)
	var parts := [
		_p(_c("2a4a7a", 0.3), ShapeKit.cylinder(0.235, 0.245, 0.045, 32), Vector3(0, 0.0225, 0)),
		_p(gold, ShapeKit.torus(0.23, 0.245, 32, 4), Vector3(0, 0.045, 0), Basis.IDENTITY, 0.0),
	]
	var ride := [
		_p(cream, ShapeKit.cylinder(0.215, 0.215, 0.022, 32), Vector3(0, 0.011, 0)),
		_p(red, ShapeKit.torus(0.205, 0.22, 32, 4), Vector3(0, 0.011, 0), Basis.IDENTITY, 0.0),
		_post(gold, 0.028, 0.37, Vector3(0, 0.02, 0), 12),
		_p(red, ShapeKit.cylinder(0.055, 0.055, 0.12, 12), Vector3(0, 0.28, 0)),
		_p(gold, ShapeKit.torus(0.05, 0.062, 12, 4), Vector3(0, 0.22, 0), Basis.IDENTITY, 0.0),
		_p(gold, ShapeKit.torus(0.05, 0.062, 12, 4), Vector3(0, 0.34, 0), Basis.IDENTITY, 0.0),
		_p(gold, ShapeKit.sphere(0.022, -1.0, 10), Vector3(0, 0.555, 0), Basis.IDENTITY, 0.006),
		_p(red, ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.02), Vector2(0.0, 0.04)]), 0.004, 0.001), Vector3(0.004, 0.57, 0), Basis.IDENTITY, 0.004),
		_post(gold, 0.004, 0.05, Vector3(0, 0.56, 0), 6, Basis.IDENTITY, 0.0),
	]
	ride.append_array(_striped_canopy([red, cream], 0.25, 0.15, 0.39, 12))
	for k in 12:
		var ang := TAU * (k + 0.5) / 12.0
		ride.append(_p(gold if k % 2 == 0 else red, ShapeKit.sphere(0.022, 0.03, 8), Vector3(cos(ang) * 0.24, 0.382, sin(ang) * 0.24), Basis.IDENTITY, 0.004))
	var coats := ["fbf6ee", "f2e2c8", "fbf6ee", "c8c4cc"]
	for k in 4:
		var ang := PI / 4.0 + k * PI / 2.0
		var at := Vector3(cos(ang) * 0.15, 0.13 + (k % 2) * 0.05, sin(ang) * 0.15)
		ride.append(_limb(gold, Vector3(at.x, 0.022, at.z), Vector3(at.x, 0.39, at.z), 0.004, 0.004, 6, 0.004))
		ride.append_array(_moved(_carousel_horse(coats[k]), Transform3D(Basis(Vector3.UP, PI / 2.0 - ang), at)))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.045, 0), "parts": ride, "anim": {"kind": "spin", "speed": 0.8}}]}


# --- France: decors -------------------------------------------------------------------------------

## A croissant lying at `at`, turned by `yaw`: puffy rolled layers along a crescent.
static func _croissant(at: Vector3, s: float, yaw: float) -> Array:
	var parts: Array = []
	var turn := Basis(Vector3.UP, yaw)
	for k in 5:
		var t := (k - 2) / 2.0
		var ang := t * 1.15
		var r := 0.032 * s * (1.0 - absf(t) * 0.45)
		var pos := Vector3(sin(ang) * 0.05 * s, r * 0.75, 0.05 * s - cos(ang) * 0.05 * s)
		parts.append(_p(_c("d8984a" if k % 2 == 0 else "e8b462", 0.45), ShapeKit.sphere(r, r * 1.5, 12), at + turn * pos, turn * Basis(Vector3.UP, -ang) * Basis.from_scale(Vector3(0.75, 1.0, 1.25)), 0.008))
	return parts


static func _croissants() -> Dictionary:
	var china := _c("fbf8f2", 0.6)
	var parts := [DecorLibrary._cyl(china, 0.11, 0.01, Vector3(-0.05, 0.0, 0.02), 24, Basis.IDENTITY, 0.008)]
	parts.append_array(_croissant(Vector3(-0.07, 0.01, 0.0), 1.3, 0.3))
	parts.append_array(_croissant(Vector3(-0.03, 0.01, 0.06), 1.1, -0.6))
	# A bowl of café au lait with a blue band, and a pot of jam.
	parts.append(_p(china, ShapeKit.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.05, 0.012), Vector2(0.058, 0.05), Vector2(0.056, 0.05), Vector2(0.05, 0.042), Vector2(0.0, 0.04)]), 20),
		Vector3(0.1, 0.0, -0.05), Basis.IDENTITY, 0.01))
	parts.append(_p(_c("3a5ab0", 0.4), ShapeKit.torus(0.052, 0.059, 20, 3), Vector3(0.1, 0.035, -0.05), Basis.IDENTITY, 0.0))
	parts.append(DecorLibrary._cyl(_c("c89060", 0.3), 0.049, 0.004, Vector3(0.1, 0.04, -0.05), 18, Basis.IDENTITY, 0.0))
	parts.append(DecorLibrary._cyl(_c("c8304a", 0.6, 0.0, 0.9), 0.024, 0.04, Vector3(0.11, 0.0, 0.07), 14, Basis.IDENTITY, 0.008))
	parts.append(DecorLibrary._cyl(_c("fbf6ee", 0.3), 0.028, 0.012, Vector3(0.11, 0.04, 0.07), 14, Basis.IDENTITY, 0.008))
	parts.append(DecorLibrary._cyl(_c("c8302a", 0.3), 0.022, 0.003, Vector3(0.11, 0.052, 0.07), 14, Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(0.1, 0.09, -0.05))}


static func _accordion() -> Dictionary:
	var red := _c("c8302a", 0.7)
	var pearl := _c("fbf6ee", 0.8)
	var parts := [
		DecorLibrary._box(_c("fbf6ee", 0.2), Vector3(0.16, 0.004, 0.12), Vector3(0.1, 0.0, 0.05), _tilt(Vector3.UP, 0.3), 0.004, 0.004),
		_p(red, ShapeKit.box(Vector3(0.03, 0.2, 0.09), 0.012, 0.004), Vector3(-0.07, 0.1, 0)),
		_p(red, ShapeKit.box(Vector3(0.045, 0.2, 0.09), 0.012, 0.004), Vector3(0.075, 0.1, 0)),
		_p(pearl, ShapeKit.box(Vector3(0.026, 0.17, 0.012), 0.004, 0.001), Vector3(0.083, 0.1, 0.046), Basis.IDENTITY, 0.004),
		_p(_c("e8c060", 0.8), ShapeKit.torus(0.016, 0.022, 14, 3), Vector3(-0.087, 0.12, 0), _tilt(Vector3.BACK, PI / 2.0), 0.0),
	]
	for k in 5:
		parts.append(_p(_c("1d1a22", 0.3), ShapeKit.box(Vector3(0.012, 0.006, 0.006), 0.001, 0.0), Vector3(0.078, 0.045 + k * 0.03, 0.053), Basis.IDENTITY, 0.0))
	for row in 4:
		for col in 2:
			parts.append(_p(pearl, ShapeKit.sphere(0.005, -1.0, 6), Vector3(-0.07 + (col - 0.5) * 0.012, 0.06 + row * 0.025, 0.047), Basis.IDENTITY, 0.0))
	var bellows: Array = []
	for k in 7:
		bellows.append(_p(_c("1d1a22" if k % 2 == 0 else "e8e0f0", 0.4), ShapeKit.box(Vector3(0.016, 0.19 - (k % 2) * 0.01, 0.088 - (k % 2) * 0.008), 0.004, 0.002),
			Vector3(-0.045 + k * 0.016, 0.0, 0), Basis.IDENTITY, 0.004))
	for k in 8:
		var ang := TAU * k / 8.0
		parts.append(_p(_c("e8344a" if k % 2 == 0 else "ffd0dc", 0.3), ShapeKit.sphere(0.012, 0.008, 8), Vector3(0.13 + cos(ang) * 0.014, 0.006, 0.09 + sin(ang) * 0.014), Basis.IDENTITY, 0.004))
	parts.append(_limb(_c("3a8a3a", 0.3), Vector3(0.13, 0.006, 0.09), Vector3(0.2, 0.006, 0.13), 0.003, 0.003, 4, 0.004))
	return {"parts": parts, "anims": [{"at": Vector3(0.0, 0.1, 0.0), "parts": bellows, "anim": {"kind": "pulse", "amount": 0.04, "speed": 3.0}}]}


# --- Spain: toppers -------------------------------------------------------------------------------

static func _orange_tree() -> Dictionary:
	var blue := _c("1f4ab0", 0.6)
	var white := _c("fbf6ea", 0.5)
	var parts := [_block(white, Vector3(0.2, 0.14, 0.2), Vector3.ZERO), _block(blue, Vector3(0.216, 0.022, 0.216), Vector3(0, 0.14, 0)),
		_p(_c("6a4a2a", 0.2), ShapeKit.cylinder(0.088, 0.088, 0.01, 16), Vector3(0, 0.165, 0), Basis.IDENTITY, 0.0)]
	for face in 4:
		var turn := _tilt(Vector3.UP, face * PI / 2.0)
		for k in 3:
			var tile := blue if k % 2 == 0 else _c("e8a820", 0.5)
			parts.append(_p(tile, ShapeKit.box(Vector3(0.042, 0.042, 0.006), 0.005, 0.001), turn * Vector3(-0.06 + k * 0.06, 0.07, 0.101), turn * _tilt(Vector3.BACK, PI / 4.0), 0.0))
	parts.append(_limb(_c("6a4a30", 0.3), Vector3(0, 0.16, 0), Vector3(0.01, 0.34, 0.0), 0.016, 0.012))
	var crown := [
		_p(_c("2f7a3a", 0.35), ShapeKit.sphere(0.15, 0.27, 18), Vector3(0, 0.0, 0)),
		_p(_c("3a8a44", 0.35), ShapeKit.sphere(0.1, 0.17, 14), Vector3(-0.1, -0.03, 0.05)),
		_p(_c("2f7a3a", 0.35), ShapeKit.sphere(0.11, 0.18, 14), Vector3(0.09, -0.02, -0.04)),
	]
	for k in 11:
		var ang := TAU * k / 11.0 + 0.3
		var lat := -0.35 + (k % 3) * 0.35
		var at := Vector3(cos(ang) * cos(lat) * 0.15, sin(lat) * 0.125, sin(ang) * cos(lat) * 0.15)
		if k % 4 == 3:
			crown.append(_p(_c("fffaf0", 0.3), ShapeKit.sphere(0.013, -1.0, 8), at * 1.04, Basis.IDENTITY, 0.004))
		else:
			crown.append(_p(_c("f08a1a", 0.5), ShapeKit.sphere(0.024, -1.0, 10), at * 1.02, Basis.IDENTITY, 0.006))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.45, 0), "parts": crown, "anim": {"kind": "sway", "amount": 0.04, "speed": 1.2}}]}


static func _patio_fountain() -> Dictionary:
	var blue := _c("1f4ab0", 0.6)
	var white := _c("fbf8f0", 0.5)
	var flat := _tilt(Vector3.RIGHT, PI / 2.0)
	var star := func(r: float, inner: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for k in 16:
			var ang := deg_to_rad(22.5 + k * 22.5)
			out.append(Vector2(cos(ang), sin(ang)) * (r if k % 2 == 0 else r * inner))
		return out
	var parts := [
		_p(blue, ShapeKit.prism(star.call(0.22, 0.8), 0.07, 0.01), Vector3(0, 0.035, 0), flat),
		_p(white, ShapeKit.prism(star.call(0.225, 0.8), 0.012, 0.003), Vector3(0, 0.074, 0), flat, 0.006),
		_p(_c("5ab8d0", 0.7), ShapeKit.prism(star.call(0.18, 0.8), 0.006, 0.002), Vector3(0, 0.081, 0), flat, 0.0),
		_post(white, 0.022, 0.24, Vector3(0, 0.07, 0), 10),
		_p(blue, ShapeKit.lathe(PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.09, 0.03), Vector2(0.095, 0.045), Vector2(0.085, 0.045), Vector2(0.0, 0.035)]), 20), Vector3(0, 0.28, 0)),
		_post(white, 0.012, 0.09, Vector3(0, 0.31, 0), 8),
		_p(blue, ShapeKit.lathe(PackedVector2Array([Vector2(0.012, 0.0), Vector2(0.05, 0.02), Vector2(0.052, 0.03), Vector2(0.045, 0.03), Vector2(0.0, 0.024)]), 16), Vector3(0, 0.4, 0)),
	]
	var water := _c("bfe8ff", 0.6, 0.6, 0.85)
	var anims := [{"at": Vector3(0, 0.47, 0), "parts": [_p(water, ShapeKit.sphere(0.03, 0.08, 10), Vector3(0, 0.03, 0), Basis.IDENTITY, 0.0)], "anim": {"kind": "pulse", "amount": 0.2, "speed": 5.0}}]
	for k in 4:
		var ang := TAU * k / 4.0 + 0.4
		anims.append({"at": Vector3(cos(ang) * 0.07, 0.36, sin(ang) * 0.07), "parts": [_p(water, ShapeKit.sphere(0.012, 0.022, 8), Vector3.ZERO, Basis.IDENTITY, 0.0)],
			"anim": {"kind": "float", "amount": 0.03, "speed": 4.0, "phase": k * 1.5}})
	return {"parts": parts, "anims": anims}


static func _spanish_guitar() -> Dictionary:
	var wood := _c("6a3a1a", 0.3)
	var parts := [
		_block(wood, Vector3(0.22, 0.02, 0.1), Vector3(0, 0.0, -0.02)),
		_limb(wood, Vector3(-0.07, 0.02, 0.02), Vector3(-0.07, 0.07, 0.03), 0.008, 0.008, 6),
		_limb(wood, Vector3(0.07, 0.02, 0.02), Vector3(0.07, 0.07, 0.03), 0.008, 0.008, 6),
		_p(wood, ShapeKit.box(Vector3(0.18, 0.012, 0.03), 0.004, 0.002), Vector3(0, 0.072, 0.034)),
		_limb(wood, Vector3(0, 0.02, -0.06), Vector3(0, 0.42, -0.07), 0.008, 0.007, 6),
	]
	var side := [Vector2(0.0, 0.0), Vector2(0.035, 0.005), Vector2(0.06, 0.02), Vector2(0.074, 0.05), Vector2(0.076, 0.085), Vector2(0.064, 0.12), Vector2(0.05, 0.145),
		Vector2(0.056, 0.17), Vector2(0.06, 0.2), Vector2(0.053, 0.23), Vector2(0.036, 0.252)]
	var body := PackedVector2Array()
	for p: Vector2 in side:
		body.append(p)
	body.append(Vector2(0.0, 0.26))
	for k in range(side.size() - 1, 0, -1):
		body.append(Vector2(-side[k].x, side[k].y))
	var guitar := [
		_p(_c("d8a058", 0.5), ShapeKit.prism(body, 0.042, 0.008), Vector3(0, 0, 0)),
		_p(_c("1d1418", 0.2), ShapeKit.cylinder(0.022, 0.022, 0.004, 20), Vector3(0, 0.175, 0.021), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
		_p(_c("2a8a5a", 0.3), ShapeKit.torus(0.024, 0.032, 20, 3), Vector3(0, 0.175, 0.0215), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
		_p(_c("c8302a", 0.3), ShapeKit.torus(0.033, 0.036, 20, 3), Vector3(0, 0.175, 0.0215), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
		_p(_c("4a2410", 0.3), ShapeKit.box(Vector3(0.06, 0.012, 0.008), 0.003, 0.001), Vector3(0, 0.055, 0.024), Basis.IDENTITY, 0.004),
		_p(_c("4a2410", 0.3), ShapeKit.box(Vector3(0.032, 0.2, 0.02), 0.006, 0.002), Vector3(0, 0.355, 0.004)),
		_p(_c("2a1810", 0.3), ShapeKit.box(Vector3(0.028, 0.2, 0.006), 0.004, 0.001), Vector3(0, 0.355, 0.015), Basis.IDENTITY, 0.0),
		_p(_c("4a2410", 0.3), ShapeKit.box(Vector3(0.042, 0.07, 0.014), 0.006, 0.002), Vector3(0, 0.49, -0.004), _tilt(Vector3.RIGHT, -0.25)),
	]
	for k in 6:
		var x := -0.0125 + k * 0.005
		guitar.append(_limb(_c("f6f2ea", 0.6), Vector3(x, 0.056, 0.03), Vector3(x * 0.8, 0.455, 0.02), 0.0012, 0.0012, 4, 0.0))
	for k in 3:
		for s: float in [-1.0, 1.0]:
			guitar.append(_p(_c("f6f2ea", 0.6), ShapeKit.cylinder(0.005, 0.005, 0.014, 6), Vector3(s * 0.028, 0.47 + k * 0.02, -0.008), _tilt(Vector3.BACK, PI / 2.0), 0.0))
	for k in 6:
		var ang := TAU * k / 6.0
		guitar.append(_p(_c("e8102e" if k % 2 == 0 else "ff4a6a", 0.3), ShapeKit.sphere(0.012, -1.0, 8), Vector3(0.024 + cos(ang) * 0.012, 0.43 + sin(ang) * 0.012, 0.022), Basis.IDENTITY, 0.004))
	parts.append_array(_moved(guitar, Transform3D(_tilt(Vector3.RIGHT, -0.18) * Basis.from_scale(Vector3.ONE * 1.2), Vector3(0, 0.07, 0.03))))
	return {"parts": parts}


# --- Spain: decors --------------------------------------------------------------------------------

static func _paella_pan() -> Dictionary:
	var steel := _c("3a3a42", 0.6)
	var parts := [
		_p(steel, ShapeKit.lathe(PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.15, 0.006), Vector2(0.162, 0.03), Vector2(0.156, 0.03), Vector2(0.146, 0.022), Vector2(0.0, 0.018)]), 28), Vector3.ZERO),
		_p(_c("f2c040", 0.3), ShapeKit.cylinder(0.146, 0.146, 0.008, 28), Vector3(0, 0.022, 0), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(_p(steel, ShapeKit.torus(0.016, 0.026, 12, 4), Vector3(side * 0.18, 0.026, 0), _tilt(Vector3.BACK, side * 0.25), 0.006))
	for k in 5:
		var ang := TAU * k / 5.0 + 0.3
		var at := Vector3(cos(ang) * 0.09, 0.03, sin(ang) * 0.09)
		for n in 4:
			var curl := ang + n * 0.55
			parts.append(_p(_c("f07a50" if n < 3 else "e8402a", 0.4), ShapeKit.sphere(0.012 - n * 0.002, -1.0, 8), at + Vector3(cos(curl) * 0.016, 0.004, sin(curl) * 0.016), Basis.IDENTITY, 0.003))
		var shell := Vector3(cos(ang + 0.6) * 0.05, 0.03, sin(ang + 0.6) * 0.05)
		parts.append(_p(_c("2a2a40", 0.6), ShapeKit.sphere(0.018, 0.01, 10), shell, _tilt(Vector3.UP, ang) * Basis.from_scale(Vector3(1.5, 1.0, 0.85)), 0.003))
		parts.append(_p(_c("f0a050", 0.4), ShapeKit.sphere(0.012, 0.008, 8), shell + Vector3(0, 0.004, 0), _tilt(Vector3.UP, ang) * Basis.from_scale(Vector3(1.4, 1.0, 0.8)), 0.0))
		parts.append(_p(_c("e8402a", 0.4), ShapeKit.box(Vector3(0.05, 0.006, 0.012), 0.003, 0.001), Vector3(cos(ang + 1.2) * 0.11, 0.03, sin(ang + 1.2) * 0.11), _tilt(Vector3.UP, ang), 0.004))
	for k in 12:
		var ang := TAU * k / 12.0 + 0.1
		parts.append(_p(_c("5ab040", 0.3), ShapeKit.sphere(0.007, -1.0, 6), Vector3(cos(ang) * (0.03 + (k % 3) * 0.035), 0.028, sin(ang) * (0.03 + (k % 3) * 0.035)), Basis.IDENTITY, 0.0))
	for k in 2:
		var ang := 0.8 + k * 2.6
		parts.append(_p(_c("ffe24a", 0.5), ShapeKit.prism(PackedVector2Array([Vector2(-0.025, 0.0), Vector2(0.025, 0.0), Vector2(0.0, 0.03)]), 0.02, 0.004),
			Vector3(cos(ang) * 0.06, 0.03, sin(ang) * 0.06), _tilt(Vector3.UP, ang), 0.006))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(0.0, 0.08, 0.0))}


static func _tapas_plates() -> Dictionary:
	var clay := _c("c8704a", 0.45)
	var dish := PackedVector2Array([Vector2(0.036, 0.0), Vector2(0.052, 0.006), Vector2(0.058, 0.024), Vector2(0.052, 0.024), Vector2(0.0, 0.018)])
	var parts := [DecorLibrary._box(_c("b8844a", 0.3), Vector3(0.44, 0.02, 0.28), Vector3.ZERO, Basis.IDENTITY, 0.01)]
	# Green olives, garlic prawns and spicy sausage in little clay dishes.
	for at: Vector3 in [Vector3(-0.13, 0.02, -0.06), Vector3(-0.01, 0.02, -0.07), Vector3(0.11, 0.02, -0.07)]:
		parts.append(_p(clay, ShapeKit.lathe(dish, 20), at, Basis.IDENTITY, 0.008))
	for k in 6:
		var ang := TAU * k / 6.0
		parts.append(_p(_c("7a9a2a", 0.6), ShapeKit.sphere(0.013, 0.02, 10), Vector3(-0.13 + cos(ang) * 0.025, 0.044, -0.06 + sin(ang) * 0.025), _tilt(Vector3.UP, ang), 0.004))
	parts.append(_p(_c("e8a040", 0.3), ShapeKit.cylinder(0.046, 0.046, 0.004, 16), Vector3(-0.01, 0.04, -0.07), Basis.IDENTITY, 0.0))
	for k in 4:
		var ang := TAU * k / 4.0 + 0.4
		var at := Vector3(-0.01 + cos(ang) * 0.022, 0.046, -0.07 + sin(ang) * 0.022)
		for n in 3:
			parts.append(_p(_c("f0805a", 0.4), ShapeKit.sphere(0.009 - n * 0.002, -1.0, 8), at + Vector3(cos(ang + n * 0.9) * 0.008 * n, 0.0, sin(ang + n * 0.9) * 0.008 * n), Basis.IDENTITY, 0.003))
	for k in 5:
		var ang := TAU * k / 5.0
		parts.append(_p(_c("c8302a", 0.4), ShapeKit.cylinder(0.014, 0.014, 0.008, 12), Vector3(0.11 + cos(ang) * 0.024, 0.044 + (k % 2) * 0.004, -0.07 + sin(ang) * 0.024),
			_tilt(Vector3(cos(ang), 0, sin(ang)), 0.3), 0.004))
	# A wedge of potato omelette, bread with tomato and a wedge of cheese.
	var wedge := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, -0.032), Vector2(0.075, 0.032)])
	parts.append(_p(_c("f2c860", 0.3), ShapeKit.prism(wedge, 0.03, 0.006), Vector3(-0.13, 0.035, 0.05), _tilt(Vector3.UP, 2.6) * _tilt(Vector3.RIGHT, -PI / 2.0), 0.008))
	parts.append(_p(_c("c88a3a", 0.3), ShapeKit.prism(wedge, 0.004, 0.001), Vector3(-0.13, 0.051, 0.05), _tilt(Vector3.UP, 2.6) * _tilt(Vector3.RIGHT, -PI / 2.0), 0.0))
	for k in 2:
		var at := Vector3(-0.02 + k * 0.06, 0.02, 0.06 + k * 0.01)
		parts.append(_p(_c("e8c080", 0.3), ShapeKit.box(Vector3(0.05, 0.014, 0.04), 0.008, 0.002), at + Vector3(0, 0.007, 0), _tilt(Vector3.UP, 0.3 - k * 0.5), 0.008))
		parts.append(_p(_c("d8342c", 0.4), ShapeKit.box(Vector3(0.042, 0.004, 0.032), 0.006, 0.001), at + Vector3(0, 0.016, 0), _tilt(Vector3.UP, 0.3 - k * 0.5), 0.0))
	parts.append(_p(_c("f6e6b0", 0.3), ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, -0.026), Vector2(0.06, 0.026)]), 0.034, 0.005), Vector3(0.12, 0.037, 0.05), _tilt(Vector3.UP, -0.5) * _tilt(Vector3.RIGHT, -PI / 2.0), 0.008))
	parts.append(_p(_c("6a4a2a", 0.3), ShapeKit.box(Vector3(0.006, 0.036, 0.056), 0.002, 0.0), Vector3(0.12, 0.037, 0.05) + _tilt(Vector3.UP, -0.5) * Vector3(0.061, 0, 0), _tilt(Vector3.UP, -0.5), 0.004))
	return {"parts": parts}


# --- United Kingdom: toppers ----------------------------------------------------------------------

static func _thatch_cottage() -> Dictionary:
	var thatch := _c("c8a060", 0.2)
	var white := _c("fbf8f0", 0.3)
	var parts := [
		_p(_c("7ab84a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.18, 0.025), Vector2(0.0, 0.035)]), 28), Vector3.ZERO),
		_block(_c("f6f0e2", 0.25), Vector3(0.24, 0.13, 0.15), Vector3(0, 0.03, -0.02)),
		_p(thatch, WorldArenas.roof_maker(0.15, 0.105, [[0.012, 0.035], [0.035, 0.08], [0.105, 0.13]], 0.0), Vector3(0, 0.15, -0.02), Basis.IDENTITY, 0.012),
		_p(thatch, ShapeKit.sphere(0.04, 0.03, 12), Vector3(0, 0.205, 0.07), Basis.IDENTITY, 0.008),
		_p(_c("3a3a4a", 0.2), ShapeKit.box(Vector3(0.036, 0.024, 0.01), 0.004, 0.001), Vector3(0, 0.188, 0.08), Basis.IDENTITY, 0.004),
		_p(_c("c8302a", 0.4), ShapeKit.box(Vector3(0.036, 0.07, 0.006), 0.004, 0.001), Vector3(0, 0.065, 0.056), Basis.IDENTITY, 0.004),
		_block(_c("b8644a", 0.3), Vector3(0.03, 0.2, 0.03), Vector3(0.1, 0.12, -0.04)),
		_p(_c("c8704a", 0.3), ShapeKit.cylinder(0.008, 0.009, 0.02, 8), Vector3(0.1, 0.33, -0.04)),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(_p(white, ShapeKit.box(Vector3(0.04, 0.036, 0.008), 0.004, 0.001), Vector3(side * 0.07, 0.1, 0.056), Basis.IDENTITY, 0.004))
		parts.append(_p(_c("3a3a4a", 0.2), ShapeKit.box(Vector3(0.032, 0.028, 0.009), 0.003, 0.0), Vector3(side * 0.07, 0.1, 0.057), Basis.IDENTITY, 0.0))
	for k in 7:
		var ang := PI * k / 6.0
		parts.append(_p(_c("ff7aa0" if k % 2 == 0 else "d8243e", 0.3), ShapeKit.sphere(0.009, -1.0, 6), Vector3(cos(ang) * 0.026, 0.065 + sin(ang) * 0.045, 0.062), Basis.IDENTITY, 0.0))
	# A picket fence along the front with a gap for the path.
	for k in 12:
		var x := -0.2 + k * (0.4 / 11.0)
		if absf(x) < 0.04:
			continue
		parts.append(_p(white, ShapeKit.prism(PackedVector2Array([Vector2(-0.007, 0.0), Vector2(0.007, 0.0), Vector2(0.007, 0.036), Vector2(0.0, 0.046), Vector2(-0.007, 0.036)]), 0.006, 0.001),
			Vector3(x * 0.85, 0.025, 0.125), Basis.IDENTITY, 0.004))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(white, ShapeKit.box(Vector3(0.13, 0.008, 0.006), 0.002, 0.0), Vector3(side * 0.1, 0.05, 0.129), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("d8c8a0", 0.2), ShapeKit.box(Vector3(0.04, 0.004, 0.1), 0.004, 0.001), Vector3(0, 0.034, 0.095), Basis.IDENTITY, 0.0))
	var puff := _c("e8e4e0", 0.0, 0.0, 0.7)
	var big := Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3(0, 0, -0.04))
	return {"parts": _moved(parts, big), "anims": [
		{"at": Vector3(0.1, 0.36, -0.04) * 1.3, "parts": [_p(puff, ShapeKit.sphere(0.035, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)], "anim": {"kind": "steam", "speed": 0.5, "amount": 0.3}},
		{"at": Vector3(0.11, 0.36, -0.03) * 1.3, "parts": [_p(puff, ShapeKit.sphere(0.028, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)], "anim": {"kind": "steam", "speed": 0.5, "amount": 0.3, "phase": 0.5}},
	]}


## One plate of a cake stand at height `y`, radius `r`: white china with a gold rim and pink roses.
static func _stand_plate(y: float, r: float) -> Array:
	var parts := [
		_p(_c("fbf8f2", 0.7), ShapeKit.lathe(PackedVector2Array([Vector2(r * 0.5, 0.0), Vector2(r, 0.01), Vector2(r * 1.02, 0.016), Vector2(r * 0.95, 0.016), Vector2(0.0, 0.01)]), 26), Vector3(0, y, 0)),
		_p(_c("e8c060", 0.9), ShapeKit.torus(r * 0.97, r * 1.03, 26, 3), Vector3(0, y + 0.015, 0), Basis.IDENTITY, 0.0),
	]
	for k in 6:
		var ang := TAU * k / 6.0
		parts.append(_p(_c("ff8ab0", 0.3), ShapeKit.sphere(0.006, 0.003, 6), Vector3(cos(ang) * r * 0.85, y + 0.014, sin(ang) * r * 0.85), Basis.IDENTITY, 0.0))
	return parts


static func _cake_stand() -> Dictionary:
	var gold := _c("e8c060", 0.9)
	var parts := [_p(_c("fbf8f2", 0.7), ShapeKit.cylinder(0.05, 0.06, 0.02, 20), Vector3(0, 0.01, 0)), _post(gold, 0.008, 0.52, Vector3(0, 0.02, 0), 10),
		_p(gold, ShapeKit.torus(0.026, 0.036, 16, 4), Vector3(0, 0.575, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.006),
		_p(gold, ShapeKit.sphere(0.012, -1.0, 8), Vector3(0, 0.54, 0), Basis.IDENTITY, 0.006)]
	parts.append_array(_stand_plate(0.06, 0.16))
	parts.append_array(_stand_plate(0.24, 0.125))
	parts.append_array(_stand_plate(0.41, 0.09))
	# Sandwiches on the bottom tier.
	for k in 6:
		var ang := TAU * k / 6.0 + 0.2
		var at := Vector3(cos(ang) * 0.1, 0.075, sin(ang) * 0.1)
		var tri := PackedVector2Array([Vector2(-0.03, 0.0), Vector2(0.03, 0.0), Vector2(0.0, 0.045)])
		var turn := _tilt(Vector3.UP, -ang + PI / 2.0) * _tilt(Vector3.RIGHT, -PI / 2.0)
		parts.append(_p(_c("fbf3e0", 0.2), ShapeKit.prism(tri, 0.014, 0.003), at + Vector3(0, 0.0, 0), turn, 0.006))
		parts.append(_p(_c("8ac05a", 0.3), ShapeKit.prism(tri, 0.004, 0.001), at + Vector3(0, 0.009, 0), turn, 0.0))
		parts.append(_p(_c("fbf3e0", 0.2), ShapeKit.prism(tri, 0.008, 0.002), at + Vector3(0, 0.016, 0), turn, 0.006))
	# Scones with jam and cream on the middle tier.
	for k in 4:
		var ang := TAU * k / 4.0 + 0.4
		var at := Vector3(cos(ang) * 0.072, 0.26, sin(ang) * 0.072)
		parts.append(_p(_c("e0b070", 0.3), ShapeKit.cylinder(0.026, 0.03, 0.03, 14), at + Vector3(0, 0.015, 0)))
		parts.append(_p(_c("fffaf0", 0.3), ShapeKit.sphere(0.018, 0.012, 10), at + Vector3(0, 0.034, 0), Basis.IDENTITY, 0.004))
		parts.append(_p(_c("c8102e", 0.6), ShapeKit.sphere(0.01, 0.008, 8), at + Vector3(0.004, 0.04, 0.004), Basis.IDENTITY, 0.0))
	# Little cakes and strawberries on top.
	for k in 4:
		var ang := TAU * k / 4.0
		var at := Vector3(cos(ang) * 0.05, 0.425, sin(ang) * 0.05)
		if k % 2 == 0:
			parts.append(_block(_c("ff9ac0", 0.4), Vector3(0.03, 0.026, 0.03), at, _tilt(Vector3.UP, ang)))
			parts.append(_p(_c("fbf8f2", 0.3), ShapeKit.sphere(0.006, -1.0, 6), at + Vector3(0, 0.03, 0), Basis.IDENTITY, 0.0))
		else:
			parts.append(_p(_c("e8243a", 0.6), ShapeKit.sphere(0.016, 0.026, 10), at + Vector3(0, 0.014, 0)))
			parts.append(_p(_c("3a8a3a", 0.3), ShapeKit.cylinder(0.0, 0.01, 0.008, 5), at + Vector3(0, 0.028, 0), Basis.IDENTITY, 0.0))
	return {"parts": parts}


static func _cricket_set() -> Dictionary:
	var willow := _c("f0d8a0", 0.4)
	var parts := [
		_p(_c("7ab84a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.18, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO),
		_p(_c("c8b070", 0.2), ShapeKit.box(Vector3(0.12, 0.004, 0.3), 0.004, 0.0), Vector3(0, 0.03, 0.0), Basis.IDENTITY, 0.0),
		_p(_c("fbf8f0", 0.2), ShapeKit.box(Vector3(0.12, 0.002, 0.008), 0.001, 0.0), Vector3(0, 0.033, 0.05), Basis.IDENTITY, 0.0),
	]
	for x: float in [-0.03, 0.0, 0.03]:
		parts.append(_post(willow, 0.009, 0.42, Vector3(x, 0.03, -0.03), 10))
		parts.append(_p(willow, ShapeKit.cylinder(0.0, 0.009, 0.02, 10), Vector3(x, 0.025, -0.03), Basis.IDENTITY, 0.0))
	for x: float in [-0.015, 0.015]:
		parts.append(_p(willow, ShapeKit.capsule(0.005, 0.034, 8), Vector3(x, 0.457, -0.03), _tilt(Vector3.BACK, PI / 2.0), 0.005))
	# A bat leaning on the stumps and a red ball in the grass.
	var bat := [
		_p(willow, ShapeKit.box(Vector3(0.07, 0.3, 0.025), 0.012, 0.004), Vector3(0, 0.15, 0)),
		_p(_c("2a4a8a", 0.4), ShapeKit.cylinder(0.011, 0.011, 0.12, 10), Vector3(0, 0.36, 0)),
		_p(_c("8a6a3a", 0.3), ShapeKit.cylinder(0.008, 0.008, 0.02, 8), Vector3(0, 0.305, 0)),
	]
	parts.append_array(_moved(bat, Transform3D(_tilt(Vector3.UP, 0.4) * _tilt(Vector3.BACK, 0.35), Vector3(0.1, 0.035, 0.02))))
	parts.append(_p(_c("b81c2a", 0.7), ShapeKit.sphere(0.03, -1.0, 16), Vector3(-0.08, 0.06, 0.07)))
	parts.append(_p(_c("fbf8f0", 0.4), ShapeKit.torus(0.029, 0.033, 18, 3), Vector3(-0.08, 0.06, 0.07), _tilt(Vector3.BACK, 0.5), 0.0))
	return {"parts": parts}


# --- United Kingdom: decors -----------------------------------------------------------------------

static func _tea_for_two() -> Dictionary:
	var china := _c("fbf8f2", 0.7)
	var rose := _c("ff7aa0", 0.3)
	var gold := _c("e8c060", 0.9)
	var parts := [
		_p(china, ShapeKit.sphere(0.065, 0.1, 18), Vector3(-0.07, 0.05, -0.02), Basis.IDENTITY, 0.012),
		_p(china, ShapeKit.cylinder(0.006, 0.014, 0.07, 8), Vector3(-0.0, 0.07, -0.02), _tilt(Vector3.BACK, -1.0), 0.008),
		_p(china, ShapeKit.torus(0.022, 0.032, 14, 4), Vector3(-0.14, 0.06, -0.02), _tilt(Vector3.RIGHT, PI / 2.0), 0.006),
		_p(china, ShapeKit.sphere(0.034, 0.02, 14), Vector3(-0.07, 0.1, -0.02), Basis.IDENTITY, 0.008),
		_p(gold, ShapeKit.sphere(0.01, -1.0, 8), Vector3(-0.07, 0.112, -0.02), Basis.IDENTITY, 0.006),
		_p(gold, ShapeKit.torus(0.06, 0.066, 20, 3), Vector3(-0.07, 0.09, -0.02), Basis.IDENTITY, 0.0),
	]
	for k in 5:
		var ang := -0.8 + k * 0.4
		parts.append(_p(rose, ShapeKit.sphere(0.01, 0.006, 8), Vector3(-0.07 + sin(ang) * 0.064, 0.05, -0.02 + cos(ang) * 0.064), Basis.IDENTITY, 0.0))
	var cup := PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.026, 0.006), Vector2(0.034, 0.03), Vector2(0.034, 0.03), Vector2(0.03, 0.03), Vector2(0.0, 0.026)])
	for at: Vector3 in [Vector3(0.07, 0.0, 0.05), Vector3(0.1, 0.0, -0.06)]:
		parts.append(DecorLibrary._cyl(china, 0.05, 0.006, at, 18, Basis.IDENTITY, 0.008))
		parts.append(_p(china, ShapeKit.lathe(cup, 18), at + Vector3(0, 0.006, 0), Basis.IDENTITY, 0.008))
		parts.append(DecorLibrary._cyl(_c("b06a3a", 0.3), 0.029, 0.004, at + Vector3(0, 0.029, 0), 14, Basis.IDENTITY, 0.0))
		parts.append(_p(gold, ShapeKit.torus(0.032, 0.036, 18, 3), at + Vector3(0, 0.035, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(china, ShapeKit.torus(0.007, 0.014, 10, 4), at + Vector3(0.04, 0.02, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.005))
		parts.append(_p(rose, ShapeKit.sphere(0.008, 0.005, 6), at + Vector3(0, 0.018, 0.033), Basis.IDENTITY, 0.0))
	parts.append(_p(china, ShapeKit.lathe(PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.025, 0.03), Vector2(0.02, 0.045), Vector2(0.0, 0.045)]), 14), Vector3(0.0, 0.0, 0.1), Basis.IDENTITY, 0.008))
	parts.append(_p(china, ShapeKit.cylinder(0.0, 0.01, 0.012, 6), Vector3(-0.024, 0.045, 0.1), _tilt(Vector3.BACK, 1.2), 0.004))
	parts.append(_p(_c("fbf3e0", 0.2), ShapeKit.cylinder(0.018, 0.018, 0.004, 12), Vector3(0.0, 0.04, 0.1), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(-0.0, 0.13, -0.02))}


static func _fish_chips() -> Dictionary:
	var paper := _c("f6f0e2", 0.2)
	var chip := _c("f2c860", 0.3)
	var parts := [
		_p(paper, ShapeKit.box(Vector3(0.34, 0.006, 0.26), 0.02, 0.002), Vector3(0, 0.003, 0), _tilt(Vector3.UP, 0.15), 0.008),
		_p(_c("e8a040", 0.4), ShapeKit.capsule(0.04, 0.22, 14), Vector3(0.02, 0.035, -0.03), _tilt(Vector3.UP, 0.4) * _tilt(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(0.6, 1.0, 1.0)), 0.01),
		_p(_c("d88a30", 0.4), ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, -0.03), Vector2(0.05, 0.03)]), 0.02, 0.004), Vector3(-0.115, 0.035, 0.026), _tilt(Vector3.UP, 0.4 + PI) * _tilt(Vector3.RIGHT, -PI / 2.0), 0.008),
		_p(_c("ffe24a", 0.4), ShapeKit.prism(PackedVector2Array([Vector2(-0.025, 0.0), Vector2(0.025, 0.0), Vector2(0.0, 0.028)]), 0.016, 0.004), Vector3(0.11, 0.06, -0.06), _tilt(Vector3.UP, 0.8), 0.008),
		_p(_c("fbf8f2", 0.5), ShapeKit.cylinder(0.032, 0.028, 0.03, 14), Vector3(0.1, 0.015, 0.08), Basis.IDENTITY, 0.008),
		DecorLibrary._cyl(_c("6ab040", 0.3), 0.029, 0.004, Vector3(0.1, 0.028, 0.08), 14, Basis.IDENTITY, 0.0),
		_p(_c("d8b880", 0.3), ShapeKit.box(Vector3(0.012, 0.004, 0.07), 0.002, 0.0), Vector3(0.05, 0.03, 0.09), _tilt(Vector3.UP, -0.5) * _tilt(Vector3.RIGHT, 0.4), 0.004),
	]
	for k in 12:
		var at := Vector3(-0.06 + (k % 4) * 0.035, 0.012 + (k / 4) * 0.012, 0.03 + ((k * 7) % 5) * 0.012)
		parts.append(_p(chip, ShapeKit.box(Vector3(0.016, 0.014, 0.07), 0.004, 0.001), at, _tilt(Vector3.UP, 0.3 + k * 0.7), 0.006))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(0.0, 0.08, -0.02))}


# --- Germany: toppers -----------------------------------------------------------------------------

static func _cuckoo_clock() -> Dictionary:
	var wood := _c("6a3a20", 0.35)
	var dark := _c("3a2010", 0.3)
	var leaf := _c("3a6a2a", 0.3)
	var gold := _c("e8b43a", 0.8)
	var parts := [
		_block(_c("8a5a34", 0.3), Vector3(0.24, 0.03, 0.14), Vector3.ZERO),
		_block(_c("b88a5a", 0.25), Vector3(0.22, 0.66, 0.025), Vector3(0, 0.03, -0.05)),
		_block(wood, Vector3(0.17, 0.17, 0.08), Vector3(0, 0.3, 0.0)),
		_p(dark, ShapeKit.prism(PackedVector2Array([Vector2(-0.12, 0.0), Vector2(0.12, 0.0), Vector2(0.0, 0.09)]), 0.11, 0.008), Vector3(0, 0.47, 0.0)),
		_p(_c("f6eedc", 0.4), ShapeKit.cylinder(0.05, 0.05, 0.008, 24), Vector3(0, 0.39, 0.042), _tilt(Vector3.RIGHT, PI / 2.0), 0.006),
		_p(dark, ShapeKit.box(Vector3(0.006, 0.036, 0.004), 0.002, 0.0), Vector3(0.0, 0.405, 0.048), Basis.IDENTITY, 0.0),
		_p(dark, ShapeKit.box(Vector3(0.028, 0.006, 0.004), 0.002, 0.0), Vector3(0.012, 0.39, 0.048), Basis.IDENTITY, 0.0),
		_p(_c("1d1418", 0.2), ShapeKit.box(Vector3(0.034, 0.03, 0.006), 0.004, 0.001), Vector3(0, 0.495, 0.056), Basis.IDENTITY, 0.004),
	]
	for k in 12:
		var ang := TAU * k / 12.0
		parts.append(_p(dark, ShapeKit.sphere(0.004, -1.0, 6), Vector3(cos(ang) * 0.04, 0.39 + sin(ang) * 0.04, 0.047), Basis.IDENTITY, 0.0))
	# Carved leaves over the roof with a little bird on top.
	for k in 7:
		var x := -0.09 + k * 0.03
		parts.append(_p(leaf, ShapeKit.sphere(0.024, 0.016, 8), Vector3(x, 0.47 + 0.09 * (1.0 - absf(x) / 0.12) + 0.008, 0.02), _tilt(Vector3.BACK, x * 6.0), 0.006))
	parts.append(_p(dark, ShapeKit.sphere(0.018, 0.022, 10), Vector3(0, 0.585, 0.02), Basis.IDENTITY, 0.006))
	parts.append(_p(dark, ShapeKit.cone(0.008, 0.02, 6), Vector3(0.022, 0.592, 0.02), _tilt(Vector3.BACK, -PI / 2.0), 0.0))
	parts.append(_p(dark, ShapeKit.box(Vector3(0.02, 0.012, 0.006), 0.003, 0.001), Vector3(-0.022, 0.6, 0.02), _tilt(Vector3.BACK, 0.5), 0.004))
	for x: float in [-0.08, 0.08]:
		parts.append(_p(leaf, ShapeKit.sphere(0.03, 0.02, 8), Vector3(x, 0.33, 0.045), _tilt(Vector3.BACK, x * 8.0), 0.006))
	# Chains and pine-cone weights.
	var cone := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.008), Vector2(0.016, 0.03), Vector2(0.012, 0.05), Vector2(0.0, 0.056)])
	for x: float in [-0.04, 0.04]:
		parts.append(_post(_c("c8a050", 0.7), 0.0025, 0.16, Vector3(x, 0.14, 0.01), 4, Basis.IDENTITY, 0.0))
		parts.append(_p(_c("5a3218", 0.5), ShapeKit.lathe(cone, 10), Vector3(x, 0.09, 0.01), Basis.IDENTITY, 0.006))
	var bird := [_p(_c("8a5a2a", 0.4), ShapeKit.sphere(0.016, 0.02, 10), Vector3(0, 0, 0.0), Basis.IDENTITY, 0.006),
		_p(_c("f0b830", 0.4), ShapeKit.cone(0.006, 0.016, 6), Vector3(0, 0.0, 0.02), _tilt(Vector3.RIGHT, PI / 2.0), 0.0)]
	var pendulum := [_limb(gold, Vector3(0, 0.0, 0), Vector3(0, -0.14, 0), 0.003, 0.003, 4, 0.0),
		_p(leaf, ShapeKit.sphere(0.024, 0.008, 10), Vector3(0, -0.15, 0.0), _tilt(Vector3.RIGHT, PI / 2.0), 0.006)]
	return {"parts": parts, "anims": [
		{"at": Vector3(0, 0.497, 0.065), "parts": bird, "anim": {"kind": "bob", "amount": 0.012, "speed": 3.0}},
		{"at": Vector3(0, 0.3, 0.05), "parts": pendulum, "anim": {"kind": "sway", "amount": 0.35, "speed": 3.0}},
	]}


static func _timber_house() -> Dictionary:
	var timber := _c("4a2a18", 0.3)
	var plaster := _c("f6f0e2", 0.25)
	var parts := [_p(_c("b8b0a0", 0.2), ShapeKit.cylinder(0.17, 0.18, 0.03, 24), Vector3(0, 0.015, 0))]
	for k in 3:
		var jut := k * 0.008
		var y0 := 0.03 + k * 0.1
		parts.append(_block(_c("c8bca8", 0.25) if k == 0 else plaster, Vector3(0.18, 0.1, 0.14), Vector3(0, y0, jut)))
		var front := 0.07 + jut + 0.001
		for x: float in [-0.084, -0.03, 0.03, 0.084]:
			parts.append(_p(timber, ShapeKit.box(Vector3(0.012, 0.1, 0.006), 0.002, 0.0), Vector3(x, y0 + 0.05, front), Basis.IDENTITY, 0.0))
		parts.append(_p(timber, ShapeKit.box(Vector3(0.19, 0.012, 0.008), 0.002, 0.0), Vector3(0, y0 + 0.094, front), Basis.IDENTITY, 0.004))
		if k == 0:
			parts.append(_p(_c("5a3020", 0.2), ShapeKit.box(Vector3(0.03, 0.06, 0.008), 0.004, 0.001), Vector3(0, y0 + 0.03, front), Basis.IDENTITY, 0.004))
		for x: float in ([-0.057, 0.057] if k == 0 else [-0.057, 0.0, 0.057]):
			parts.append(_p(_c("9ac8e8", 0.6), ShapeKit.box(Vector3(0.03, 0.036, 0.007), 0.003, 0.0), Vector3(x, y0 + 0.052, front + 0.001), Basis.IDENTITY, 0.004))
			if k > 0:
				parts.append(_p(_c("2f6a3a", 0.3), ShapeKit.box(Vector3(0.012, 0.036, 0.006), 0.002, 0.0), Vector3(x - 0.024, y0 + 0.052, front + 0.002), Basis.IDENTITY, 0.0))
				parts.append(_p(_c("6a4028", 0.3), ShapeKit.box(Vector3(0.034, 0.01, 0.014), 0.002, 0.0), Vector3(x, y0 + 0.028, front + 0.006), Basis.IDENTITY, 0.003))
				parts.append(_p(_c("e02a30", 0.3), ShapeKit.sphere(0.009, 0.008, 6), Vector3(x, y0 + 0.036, front + 0.008), Basis.from_scale(Vector3(1.8, 1.0, 1.0)), 0.0))
	parts.append(_p(_c("b84a32", 0.35), ShapeKit.prism(PackedVector2Array([Vector2(-0.11, 0.0), Vector2(0.11, 0.0), Vector2(0.0, 0.17)]), 0.17, 0.01), Vector3(0, 0.33, 0.016)))
	parts.append(_p(plaster, ShapeKit.prism(PackedVector2Array([Vector2(-0.085, 0.0), Vector2(0.085, 0.0), Vector2(0.0, 0.135)]), 0.006, 0.001), Vector3(0, 0.33, 0.104), Basis.IDENTITY, 0.0))
	parts.append(_p(timber, ShapeKit.box(Vector3(0.01, 0.12, 0.006), 0.002, 0.0), Vector3(0, 0.39, 0.108), Basis.IDENTITY, 0.0))
	parts.append(_p(timber, ShapeKit.box(Vector3(0.11, 0.01, 0.006), 0.002, 0.0), Vector3(0, 0.38, 0.108), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("9ac8e8", 0.6), ShapeKit.box(Vector3(0.024, 0.024, 0.007), 0.003, 0.0), Vector3(0, 0.415, 0.109), Basis.IDENTITY, 0.003))
	parts.append(_block(_c("b84a32", 0.3), Vector3(0.024, 0.06, 0.024), Vector3(0.05, 0.43, -0.03)))
	return {"parts": _moved(parts, Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO))}


static func _pretzel_parts(color: String, s: float) -> Array:
	var path := [Vector2(-0.03, -0.055), Vector2(-0.01, -0.012), Vector2(0.012, 0.025), Vector2(0.032, 0.05), Vector2(0.062, 0.058), Vector2(0.084, 0.034),
		Vector2(0.086, -0.008), Vector2(0.066, -0.048), Vector2(0.032, -0.072), Vector2(0.0, -0.078), Vector2(-0.032, -0.072), Vector2(-0.066, -0.048),
		Vector2(-0.086, -0.008), Vector2(-0.084, 0.034), Vector2(-0.062, 0.058), Vector2(-0.032, 0.05), Vector2(-0.012, 0.025), Vector2(0.01, -0.012), Vector2(0.03, -0.055)]
	var dough := _c(color, 0.6)
	var parts: Array = []
	for k in path.size() - 1:
		var a: Vector2 = path[k] * s
		var b: Vector2 = path[k + 1] * s
		var thick := (0.016 if k in [0, 17] else (0.019 if k > 6 and k < 11 else 0.015)) * s
		parts.append(_limb(dough, Vector3(a.x, a.y, 0.004 * s if k > 1 and k < 16 else 0.0), Vector3(b.x, b.y, 0.004 * s if k > 0 and k < 17 else 0.0), thick, thick, 8, 0.008))
		parts.append(_p(dough, ShapeKit.sphere(thick, -1.0, 8), Vector3(b.x, b.y, 0.0), Basis.IDENTITY, 0.0))
	for k in 9:
		var p: Vector2 = path[2 + k * 2] * s
		parts.append(_p(_c("fbfbf6", 0.3), ShapeKit.box(Vector3(0.007, 0.007, 0.007) * s, 0.001, 0.0), Vector3(p.x, p.y, 0.016 * s), _tilt(Vector3(1, 1, 0), k * 0.7), 0.0))
	return parts


static func _pretzel_sign() -> Dictionary:
	var iron := _c("2a2630", 0.4)
	var parts := [_plinth("8a8478", 0.11, 0.04), _post(iron, 0.014, 0.66, Vector3(-0.1, 0.04, 0), 10),
		_p(_c("e8b43a", 0.8), ShapeKit.sphere(0.02, -1.0, 10), Vector3(-0.1, 0.71, 0), Basis.IDENTITY, 0.006),
		_limb(iron, Vector3(-0.1, 0.62, 0), Vector3(0.16, 0.62, 0), 0.008, 0.008, 6, 0.008),
		_p(iron, ShapeKit.torus(0.035, 0.045, 16, 4), Vector3(-0.055, 0.585, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.006),
		_p(iron, ShapeKit.torus(0.022, 0.03, 14, 4), Vector3(0.0, 0.6, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.006),
	]
	var sign := [_limb(iron, Vector3(-0.05, 0.0, 0), Vector3(-0.05, -0.06, 0), 0.003, 0.003, 4, 0.0), _limb(iron, Vector3(0.05, 0.0, 0), Vector3(0.05, -0.06, 0), 0.003, 0.003, 4, 0.0)]
	sign.append_array(_moved(_pretzel_parts("c8843a", 1.55), Transform3D(Basis.IDENTITY, Vector3(0, -0.17, 0))))
	return {"parts": parts, "anims": [{"at": Vector3(0.08, 0.61, 0), "parts": sign, "anim": {"kind": "sway", "amount": 0.08, "speed": 1.4}}]}


# --- Germany: decors ------------------------------------------------------------------------------

static func _cherry_cake() -> Dictionary:
	var choc := _c("4a2418", 0.4)
	var cream := _c("fbf6ee", 0.3)
	var china := _c("fbf8f2", 0.6)
	var parts := [DecorLibrary._cyl(china, 0.12, 0.01, Vector3(-0.04, 0.0, 0.0), 26, Basis.IDENTITY, 0.008),
		DecorLibrary._cyl(choc, 0.09, 0.035, Vector3(-0.04, 0.01, 0.0), 26, Basis.IDENTITY, 0.01),
		DecorLibrary._cyl(cream, 0.091, 0.012, Vector3(-0.04, 0.045, 0.0), 26, Basis.IDENTITY, 0.0),
		DecorLibrary._cyl(choc, 0.09, 0.03, Vector3(-0.04, 0.057, 0.0), 26, Basis.IDENTITY, 0.0),
		DecorLibrary._cyl(cream, 0.09, 0.016, Vector3(-0.04, 0.087, 0.0), 26, Basis.IDENTITY, 0.01)]
	for k in 8:
		var ang := TAU * k / 8.0
		var at := Vector3(-0.04 + cos(ang) * 0.065, 0.11, sin(ang) * 0.065)
		parts.append(_p(cream, ShapeKit.sphere(0.016, 0.02, 10), at, Basis.IDENTITY, 0.004))
		parts.append(_p(_c("c8102e", 0.8), ShapeKit.sphere(0.011, -1.0, 10), at + Vector3(0, 0.016, 0), Basis.IDENTITY, 0.004))
	for k in 10:
		parts.append(_p(choc, ShapeKit.box(Vector3(0.012, 0.004, 0.006), 0.001, 0.0), Vector3(-0.04 + sin(k * 2.3) * 0.03, 0.104, cos(k * 2.3) * 0.03), _tilt(Vector3.UP, k * 1.1), 0.0))
	# A slice on its own plate with a fork.
	parts.append(DecorLibrary._cyl(china, 0.06, 0.008, Vector3(0.12, 0.0, 0.06), 20, Basis.IDENTITY, 0.008))
	var wedge := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, -0.03), Vector2(0.075, 0.03)])
	var lie := _tilt(Vector3.UP, 2.4) * _tilt(Vector3.RIGHT, -PI / 2.0)
	var y := 0.008
	for layer: Array in [[choc, 0.034], [cream, 0.012], [choc, 0.028], [cream, 0.014]]:
		var h: float = layer[1]
		parts.append(_p(layer[0], ShapeKit.prism(wedge, h, 0.003), Vector3(0.15, y + h * 0.5, 0.04), lie, 0.006 if layer == [cream, 0.014] else 0.0))
		y += h
	parts.append(_p(_c("c8102e", 0.8), ShapeKit.sphere(0.01, -1.0, 8), Vector3(0.12, y + 0.008, 0.07), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("c8ccd6", 0.9), ShapeKit.box(Vector3(0.008, 0.004, 0.08), 0.002, 0.0), Vector3(0.07, 0.012, 0.1), _tilt(Vector3.UP, 0.6), 0.004))
	return {"parts": parts}


static func _garden_gnome() -> Dictionary:
	var parts := [
		_p(_c("6aa848", 0.2), ShapeKit.cylinder(0.11, 0.12, 0.02, 20), Vector3(0, 0.01, 0), Basis.IDENTITY, 0.008),
		_p(_c("5a3a24", 0.3), ShapeKit.sphere(0.024, 0.02, 10), Vector3(-0.025, 0.026, 0.01), Basis.IDENTITY, 0.008),
		_p(_c("5a3a24", 0.3), ShapeKit.sphere(0.024, 0.02, 10), Vector3(0.025, 0.026, 0.01), Basis.IDENTITY, 0.008),
		_p(_c("2a5ab0", 0.35), ShapeKit.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.052, 0.04), Vector2(0.044, 0.08), Vector2(0.03, 0.1), Vector2(0.0, 0.104)]), 18), Vector3(0, 0.03, 0), Basis.IDENTITY, 0.012),
		_p(_c("4a2a18", 0.4), ShapeKit.torus(0.042, 0.052, 18, 4), Vector3(0, 0.07, 0), Basis.IDENTITY, 0.004),
		_p(_c("e8b43a", 0.8), ShapeKit.box(Vector3(0.014, 0.012, 0.006), 0.002, 0.0), Vector3(0, 0.07, 0.05), Basis.IDENTITY, 0.0),
		_p(_c("ffc8a8", 0.3), ShapeKit.sphere(0.032, -1.0, 14), Vector3(0, 0.15, 0.004), Basis.IDENTITY, 0.01),
		_p(_c("ff9a8a", 0.3), ShapeKit.sphere(0.011, -1.0, 8), Vector3(0, 0.148, 0.034), Basis.IDENTITY, 0.004),
		_p(_c("fbfbf6", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.012), Vector2(0.03, 0.04), Vector2(0.0, 0.05)]), 14), Vector3(0, 0.088, 0.024), _tilt(Vector3.RIGHT, 0.15), 0.006),
		_p(_c("d8242e", 0.4), ShapeKit.cone(0.04, 0.13, 16), Vector3(0, 0.235, -0.008), _tilt(Vector3.RIGHT, -0.18), 0.012),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.005, -1.0, 6), Vector3(-0.012, 0.16, 0.03), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.005, -1.0, 6), Vector3(0.012, 0.16, 0.03), Basis.IDENTITY, 0.0),
		# A little spade in one hand.
		_limb(_c("8a5a34", 0.3), Vector3(0.05, 0.06, 0.03), Vector3(0.07, 0.17, 0.03), 0.004, 0.004, 6, 0.004),
		_p(_c("a8acb4", 0.8), ShapeKit.box(Vector3(0.024, 0.03, 0.004), 0.004, 0.001), Vector3(0.046, 0.045, 0.03), _tilt(Vector3.BACK, -0.2), 0.004),
		_p(_c("2a5ab0", 0.35), ShapeKit.sphere(0.016, 0.03, 8), Vector3(0.05, 0.1, 0.02), _tilt(Vector3.BACK, -0.6), 0.004),
	]
	return {"parts": parts}


# --- Netherlands: toppers -------------------------------------------------------------------------

static func _polder_mill() -> Dictionary:
	var parts := [
		_p(_c("6aa848", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.19, 0.03), Vector2(0.0, 0.045)]), 26), Vector3.ZERO),
		_p(_c("8a4a32", 0.3), ShapeKit.frustum(8, 0.12, 0.115, 0.07, PI / 8.0), Vector3(0, 0.075, 0)),
		_p(_c("6a6a62", 0.25), ShapeKit.frustum(8, 0.11, 0.07, 0.3, PI / 8.0), Vector3(0, 0.26, 0)),
		_p(_c("4a3a30", 0.3), ShapeKit.cylinder(0.15, 0.15, 0.012, 20), Vector3(0, 0.14, 0)),
		_p(_c("2a6a4a", 0.3), ShapeKit.box(Vector3(0.04, 0.06, 0.006), 0.004, 0.001), Vector3(0, 0.07, 0.116), Basis.IDENTITY, 0.004),
		_p(_c("fbfaf6", 0.3), ShapeKit.box(Vector3(0.03, 0.04, 0.006), 0.004, 0.001), Vector3(0, 0.27, 0.088), _tilt(Vector3.RIGHT, -0.13), 0.004),
		_p(_c("3a3a40", 0.35), ShapeKit.lathe(PackedVector2Array([Vector2(0.085, 0.0), Vector2(0.08, 0.025), Vector2(0.055, 0.05), Vector2(0.0, 0.062)]), 18), Vector3(0, 0.41, 0)),
		_p(_c("4a3a30", 0.3), ShapeKit.cylinder(0.016, 0.016, 0.08, 10), Vector3(0, 0.44, 0.08), _tilt(Vector3.RIGHT, PI / 2.0)),
	]
	for k in 8:
		var ang := TAU * k / 8.0
		parts.append(_post(_c("4a3a30", 0.3), 0.003, 0.035, Vector3(cos(ang) * 0.145, 0.146, sin(ang) * 0.145), 4, Basis.IDENTITY, 0.0))
	for k in 10:
		var ang := TAU * k / 10.0 + 0.3
		parts.append(_p(_c(["e8243a", "ffd23f", "ff7ab0"][k % 3], 0.3), ShapeKit.sphere(0.012, 0.016, 8), Vector3(cos(ang) * 0.17, 0.04, sin(ang) * 0.17), Basis.IDENTITY, 0.004))
	var sails: Array = []
	for k in 4:
		var ang := k * PI / 2.0 + PI / 4.0
		var arm := Basis(Vector3.BACK, ang)
		sails.append(_p(_c("4a3a30", 0.3), ShapeKit.box(Vector3(0.016, 0.3, 0.012), 0.003, 0.001), arm * Vector3(0, 0.15, 0), arm, 0.005))
		sails.append(_p(_c("e8e2d4", 0.2), ShapeKit.box(Vector3(0.07, 0.22, 0.006), 0.004, 0.001), arm * Vector3(0.042, 0.18, -0.006), arm, 0.005))
		for n in 5:
			sails.append(_p(_c("c8302a" if n == 0 else "4a3a30", 0.3), ShapeKit.box(Vector3(0.08, 0.008, 0.01), 0.002, 0.0), arm * Vector3(0.042, 0.08 + n * 0.055, -0.01), arm, 0.0))
	sails.append(_p(_c("c8302a", 0.4), ShapeKit.sphere(0.02, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.006))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.44, 0.125), "parts": sails, "anim": {"kind": "spin_z", "speed": 1.2}}]}


static func _canal_house() -> Dictionary:
	var brick := _c("a84a32", 0.3)
	var white := _c("fbfaf6", 0.3)
	var glass := _c("2a3444", 0.4)
	var parts := [_block(_c("b8b4a8", 0.2), Vector3(0.24, 0.025, 0.2), Vector3.ZERO), _block(brick, Vector3(0.16, 0.42, 0.14), Vector3(0, 0.025, -0.02))]
	var bell := WorldArenas.dutch_gable(1.0, "bell")
	var small := PackedVector2Array()
	for p: Vector2 in bell:
		small.append(p * Vector2(0.16, 0.06))
	var trim := PackedVector2Array()
	for p: Vector2 in bell:
		trim.append(p * Vector2(0.17, 0.064))
	parts.append(_p(white, ShapeKit.prism(trim, 0.012, 0.002), Vector3(0, 0.443, 0.03)))
	parts.append(_p(brick, ShapeKit.prism(small, 0.13, 0.004), Vector3(0, 0.445, -0.02)))
	parts.append(_block(white, Vector3(0.17, 0.014, 0.15), Vector3(0, 0.436, -0.02)))
	for row in 3:
		for x: float in [-0.04, 0.04]:
			if row == 0 and x < 0.0:
				parts.append(_p(_c("1f4a3a", 0.3), ShapeKit.box(Vector3(0.036, 0.08, 0.006), 0.004, 0.001), Vector3(x, 0.07, 0.052), Basis.IDENTITY, 0.004))
				parts.append(_block(_c("b8b4a8", 0.2), Vector3(0.05, 0.012, 0.03), Vector3(x, 0.025, 0.065)))
				continue
			parts.append(_p(white, ShapeKit.box(Vector3(0.042, 0.075, 0.006), 0.003, 0.001), Vector3(x, 0.09 + row * 0.12, 0.051), Basis.IDENTITY, 0.004))
			parts.append(_p(glass, ShapeKit.box(Vector3(0.032, 0.062, 0.007), 0.002, 0.0), Vector3(x, 0.09 + row * 0.12, 0.052), Basis.IDENTITY, 0.0))
	parts.append(_p(white, ShapeKit.box(Vector3(0.03, 0.04, 0.006), 0.003, 0.001), Vector3(0, 0.49, 0.049), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("2a2630", 0.3), ShapeKit.box(Vector3(0.012, 0.012, 0.07), 0.002, 0.0), Vector3(0, 0.535, 0.075), Basis.IDENTITY, 0.004))
	parts.append(_post(_c("2a2630", 0.3), 0.0025, 0.03, Vector3(0, 0.5, 0.105), 4, Basis.IDENTITY, 0.0))
	# A bicycle leaning by the door.
	var bike := [_p(_c("1d1a22", 0.3), ShapeKit.torus(0.026, 0.032, 14, 4), Vector3(-0.045, 0.032, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.003),
		_p(_c("1d1a22", 0.3), ShapeKit.torus(0.026, 0.032, 14, 4), Vector3(0.045, 0.032, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.003),
		_limb(_c("c8303a", 0.4), Vector3(-0.045, 0.032, 0), Vector3(-0.01, 0.07, 0), 0.003, 0.003, 4, 0.003),
		_limb(_c("c8303a", 0.4), Vector3(-0.01, 0.07, 0), Vector3(0.03, 0.07, 0), 0.003, 0.003, 4, 0.003),
		_limb(_c("c8303a", 0.4), Vector3(0.03, 0.07, 0), Vector3(0.045, 0.032, 0), 0.003, 0.003, 4, 0.003),
		_limb(_c("c8303a", 0.4), Vector3(-0.01, 0.07, 0), Vector3(0.0, 0.032, 0), 0.003, 0.003, 4, 0.003),
		_limb(_c("c8303a", 0.4), Vector3(0.0, 0.032, 0), Vector3(-0.045, 0.032, 0), 0.003, 0.003, 4, 0.003),
		_limb(_c("c8303a", 0.4), Vector3(0.03, 0.07, 0), Vector3(0.036, 0.09, 0), 0.003, 0.003, 4, 0.003),
		_p(_c("1d1a22", 0.3), ShapeKit.box(Vector3(0.006, 0.006, 0.04), 0.002, 0.0), Vector3(0.036, 0.09, 0), Basis.IDENTITY, 0.003),
		_p(_c("1d1a22", 0.3), ShapeKit.box(Vector3(0.02, 0.006, 0.012), 0.002, 0.0), Vector3(-0.012, 0.076, 0), Basis.IDENTITY, 0.003)]
	parts.append_array(_moved(bike, Transform3D(_tilt(Vector3.UP, 0.3) * _tilt(Vector3.BACK, 0.15), Vector3(0.06, 0.025, 0.1))))
	return {"parts": _moved(parts, Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3.ZERO))}


## A yellow wooden clog with a turned-up toe, painted with a little flower; the opening faces +y.
static func _clog(color: String) -> Array:
	var body := _c(color, 0.5)
	return [
		_p(body, ShapeKit.sphere(0.05, 0.07, 16), Vector3(0, 0.035, 0), Basis.from_scale(Vector3(2.4, 1.0, 1.0))),
		_p(body, ShapeKit.sphere(0.03, -1.0, 12), Vector3(0.11, 0.05, 0), Basis.from_scale(Vector3(1.4, 1.0, 1.0))),
		_p(_c("5a3a24", 0.2), ShapeKit.sphere(0.036, 0.03, 12), Vector3(-0.04, 0.07, 0), Basis.from_scale(Vector3(1.6, 1.0, 1.0)), 0.0),
		_p(_c("c8302a", 0.3), ShapeKit.sphere(0.01, 0.006, 8), Vector3(0.06, 0.055, 0.042), Basis.IDENTITY, 0.0),
		_p(_c("2a5ab0", 0.3), ShapeKit.sphere(0.006, 0.004, 6), Vector3(0.075, 0.05, 0.044), Basis.IDENTITY, 0.0),
		_p(_c("2a5ab0", 0.3), ShapeKit.sphere(0.006, 0.004, 6), Vector3(0.045, 0.05, 0.044), Basis.IDENTITY, 0.0),
	]


## A tulip on a stem `h` long: a cup of three petals, two long leaves.
static func _tulip(color: String, h: float, lean := 0.0) -> Array:
	var stem := _c("4a9a3a", 0.3)
	var top := Vector3(lean * h, h, 0)
	return [
		_limb(stem, Vector3.ZERO, top, 0.005, 0.004, 5, 0.004),
		_p(stem, ShapeKit.sphere(0.012, 0.09, 8), Vector3(-0.012, h * 0.3, 0.0), _tilt(Vector3.BACK, 0.35) * Basis.from_scale(Vector3(1.0, 1.0, 0.35)), 0.004),
		_p(stem, ShapeKit.sphere(0.012, 0.08, 8), Vector3(0.012, h * 0.25, 0.0), _tilt(Vector3.BACK, -0.35) * Basis.from_scale(Vector3(1.0, 1.0, 0.35)), 0.004),
		_p(_c(color, 0.4), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.008), Vector2(0.024, 0.03), Vector2(0.02, 0.046), Vector2(0.0, 0.034)]), 12), top, Basis.IDENTITY, 0.005),
	]


static func _wooden_clogs() -> Dictionary:
	var parts := [_p(_c("6aa848", 0.2), ShapeKit.cylinder(0.17, 0.18, 0.025, 24), Vector3(0, 0.0125, 0)),
		_block(_c("8a5a34", 0.3), Vector3(0.3, 0.08, 0.16), Vector3(0, 0.025, 0))]
	parts.append_array(_moved(_clog("f2c03a"), Transform3D(_tilt(Vector3.UP, 0.25) * Basis.from_scale(Vector3.ONE * 1.35), Vector3(-0.03, 0.105, -0.04))))
	parts.append_array(_moved(_clog("f2c03a"), Transform3D(_tilt(Vector3.UP, 0.05) * Basis.from_scale(Vector3.ONE * 1.35), Vector3(-0.04, 0.105, 0.05))))
	var colours := ["e8243a", "ffd23f", "ff7ab0", "e8243a", "fbfaf6", "8a4ad6"]
	for k in 6:
		var at := Vector3(-0.1 + (k % 3) * 0.035, 0.18, (-0.04 if k < 3 else 0.05) + (k % 2) * 0.008)
		parts.append_array(_moved(_tulip(colours[k], 0.24 + (k % 3) * 0.05, (k % 3 - 1) * 0.12), Transform3D(Basis.from_scale(Vector3.ONE * 1.2), at)))
	return {"parts": parts}


# --- Netherlands: decors --------------------------------------------------------------------------

static func _cheese_wheels() -> Dictionary:
	var wax := _c("f2b830", 0.5)
	var cheese := _c("fbe08a", 0.3)
	var parts := [DecorLibrary._box(_c("b8844a", 0.3), Vector3(0.42, 0.02, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.01, 0.01),
		_p(wax, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.004), Vector2(0.115, 0.03), Vector2(0.1, 0.056), Vector2(0.0, 0.06)]), 26), Vector3(-0.08, 0.02, 0.0), Basis.IDENTITY, 0.012),
		_p(_c("e8a020", 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.004), Vector2(0.1, 0.025), Vector2(0.09, 0.048), Vector2(0.0, 0.052)]), 26), Vector3(-0.08, 0.08, 0.0), Basis.IDENTITY, 0.012),
		_p(_c("d8302a", 0.7), ShapeKit.sphere(0.05, -1.0, 18), Vector3(0.13, 0.07, -0.08), Basis.IDENTITY, 0.012),
	]
	# A cut wedge showing the pale cheese with a few holes, and a cheese slicer.
	var wedge := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, -0.04), Vector2(0.11, 0.04)])
	var lie := _tilt(Vector3.UP, 2.3) * _tilt(Vector3.RIGHT, -PI / 2.0)
	parts.append(_p(cheese, ShapeKit.prism(wedge, 0.05, 0.004), Vector3(0.12, 0.045, 0.06), lie, 0.008))
	parts.append(_p(wax, ShapeKit.box(Vector3(0.01, 0.05, 0.085), 0.003, 0.0), Vector3(0.12, 0.045, 0.06) + _tilt(Vector3.UP, 2.3) * Vector3(0.112, 0, 0), _tilt(Vector3.UP, 2.3), 0.006))
	for k in 3:
		parts.append(_p(_c("e8c860", 0.2), ShapeKit.sphere(0.006, -1.0, 6), Vector3(0.12, 0.07, 0.06) + _tilt(Vector3.UP, 2.3) * Vector3(0.03 + k * 0.025, 0.002, (k - 1) * 0.012), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("c8ccd6", 0.9), ShapeKit.box(Vector3(0.05, 0.004, 0.04), 0.004, 0.001), Vector3(0.0, 0.024, 0.1), _tilt(Vector3.UP, 0.4), 0.004))
	parts.append(_p(_c("8a5a34", 0.3), ShapeKit.box(Vector3(0.016, 0.012, 0.07), 0.004, 0.001), Vector3(-0.025, 0.026, 0.14), _tilt(Vector3.UP, 0.4), 0.004))
	return {"parts": parts}


static func _delft_vase() -> Dictionary:
	var white := _c("fbfaf6", 0.7)
	var blue := _c("26449a", 0.6)
	var parts := [_p(white, ShapeKit.frustum(8, 0.1, 0.09, 0.03, PI / 8.0), Vector3(0, 0.015, 0), Basis.IDENTITY, 0.01)]
	var y := 0.03
	for k in 3:
		var r := 0.085 - k * 0.022
		var h := 0.075 - k * 0.012
		parts.append(_p(white, ShapeKit.frustum(8, r, r * 0.86, h, PI / 8.0), Vector3(0, y + h * 0.5, 0), Basis.IDENTITY, 0.01))
		parts.append(_p(blue, ShapeKit.frustum(8, r * 0.87 + 0.002, r * 0.87 + 0.002, 0.008, PI / 8.0), Vector3(0, y + h - 0.006, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(blue, ShapeKit.frustum(8, r + 0.002, r * 0.98, 0.008, PI / 8.0), Vector3(0, y + 0.008, 0), Basis.IDENTITY, 0.0))
		for n in 4:
			var ang := n * PI / 2.0 + k * PI / 4.0
			var out := Vector3(cos(ang), 0, sin(ang))
			parts.append(_p(blue, ShapeKit.sphere(0.01, 0.006, 8), out * r * 0.93 + Vector3(0, y + h * 0.45, 0), Basis.looking_at(out, Vector3.UP), 0.0))
			var spout := out * (r * 0.75) + Vector3(0, y + h, 0)
			parts.append(_p(white, ShapeKit.cylinder(0.009, 0.012, 0.03, 8), spout + Vector3(0, 0.012, 0), Basis.IDENTITY, 0.006))
			parts.append_array(_moved(_tulip(["e8243a", "ffd23f", "ff7ab0", "8a4ad6"][(n + k) % 4], 0.07 + k * 0.01, 0.0), Transform3D(_tilt(out.cross(Vector3.UP).normalized(), -0.35), spout + Vector3(0, 0.02, 0))))
		y += h
	parts.append(_p(white, ShapeKit.sphere(0.025, 0.03, 10), Vector3(0, y + 0.012, 0), Basis.IDENTITY, 0.008))
	parts.append_array(_moved(_tulip("e8243a", 0.08, 0.0), Transform3D(Basis.IDENTITY, Vector3(0, y + 0.02, 0))))
	return {"parts": parts}


# --- Ireland: toppers -----------------------------------------------------------------------------

static func _white_cottage() -> Dictionary:
	var white := _c("f8f6ee", 0.25)
	var thatch := _c("c8a060", 0.2)
	var red := _c("c8302a", 0.4)
	var parts := [
		_p(_c("6aa848", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.2, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.014),
		_block(white, Vector3(0.3, 0.1, 0.13), Vector3(0, 0.03, -0.03)),
		_p(thatch, WorldArenas.roof_maker(0.17, 0.09, [[0.01, 0.025], [0.03, 0.06], [0.09, 0.1]], 0.0), Vector3(0, 0.12, -0.03), Basis.IDENTITY, 0.01),
		_p(_c("a8844a", 0.2), ShapeKit.box(Vector3(0.17, 0.014, 0.022), 0.004, 0.001), Vector3(0, 0.222, -0.03), Basis.IDENTITY, 0.004),
		_p(red, ShapeKit.box(Vector3(0.034, 0.036, 0.006), 0.003, 0.001), Vector3(-0.03, 0.05, 0.036), Basis.IDENTITY, 0.004),
		_p(_c("2a2a34", 0.2), ShapeKit.box(Vector3(0.034, 0.034, 0.004), 0.003, 0.0), Vector3(-0.03, 0.085, 0.035), Basis.IDENTITY, 0.0),
	]
	for k in 4:
		parts.append(_p(_c("8a6a3a", 0.2), ShapeKit.box(Vector3(0.33, 0.003, 0.003), 0.001, 0.0), Vector3(0, 0.135 + k * 0.022, 0.05 - k * 0.022), _tilt(Vector3.RIGHT, -0.8), 0.0))
	for side: float in [-1.0, 1.0]:
		parts.append(_block(white, Vector3(0.03, 0.05, 0.03), Vector3(side * 0.13, 0.19, -0.03)))
		parts.append(_block(_c("3a3438", 0.2), Vector3(0.034, 0.008, 0.034), Vector3(side * 0.13, 0.24, -0.03)))
	for x: float in [0.05, 0.1]:
		parts.append(_p(red, ShapeKit.box(Vector3(0.032, 0.032, 0.005), 0.003, 0.001), Vector3(x, 0.075, 0.036), Basis.IDENTITY, 0.004))
		parts.append(_p(_c("2a2a34", 0.2), ShapeKit.box(Vector3(0.024, 0.024, 0.006), 0.002, 0.0), Vector3(x, 0.075, 0.037), Basis.IDENTITY, 0.0))
	parts.append(_block(_c("4a3424", 0.2), Vector3(0.06, 0.05, 0.05), Vector3(0.19, 0.03, 0.02), _tilt(Vector3.UP, 0.3)))
	parts.append(_p(_c("4a3424", 0.2), ShapeKit.cone(0.04, 0.03, 6), Vector3(0.19, 0.095, 0.02), Basis.IDENTITY, 0.006))
	# A little dry-stone wall along the front.
	for k in 11:
		var x := -0.19 + k * 0.038
		if absf(x + 0.03) < 0.03:
			continue
		parts.append(_p(_c(["9a9a92", "b0aea4", "848480"][k % 3], 0.2), ShapeKit.sphere(0.02, 0.026, 8), Vector3(x, 0.042, 0.13), _tilt(Vector3.UP, k * 0.8) * Basis.from_scale(Vector3(1.0, 1.0, 0.8)), 0.005))
		parts.append(_p(_c(["b0aea4", "848480", "9a9a92"][k % 3], 0.2), ShapeKit.sphere(0.017, 0.02, 8), Vector3(x + 0.015, 0.064, 0.13), Basis.IDENTITY, 0.005))
	var puff := _c("e8e4e0", 0.0, 0.0, 0.7)
	return {"parts": _moved(parts, Transform3D(Basis.from_scale(Vector3.ONE * 1.4), Vector3(0, 0, -0.03))), "anims": [
		{"at": Vector3(-0.13, 0.26, -0.03) * 1.4 + Vector3(0, 0, -0.03), "parts": [_p(puff, ShapeKit.sphere(0.035, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)], "anim": {"kind": "steam", "speed": 0.45, "amount": 0.3}},
		{"at": Vector3(-0.12, 0.26, -0.02) * 1.4 + Vector3(0, 0, -0.03), "parts": [_p(puff, ShapeKit.sphere(0.028, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)], "anim": {"kind": "steam", "speed": 0.45, "amount": 0.3, "phase": 0.5}},
	]}


static func _woolly_sheep() -> Dictionary:
	var wool := _c("f6f2e6", 0.25)
	var face := _c("2a2428", 0.3)
	var parts := [
		_p(_c("8a8a84", 0.2), ShapeKit.sphere(0.17, 0.16, 14), Vector3(0, 0.05, 0), Basis.from_scale(Vector3(1.0, 1.0, 0.8))),
		_p(_c("5aa84a", 0.2), ShapeKit.sphere(0.12, 0.05, 12), Vector3(-0.04, 0.12, 0.02), Basis.IDENTITY, 0.008),
	]
	for k in 4:
		parts.append(_limb(face, Vector3((k % 2 - 0.5) * 0.08, 0.13, (k / 2 - 0.5) * 0.13), Vector3((k % 2 - 0.5) * 0.08, 0.22, (k / 2 - 0.5) * 0.13), 0.011, 0.012, 6, 0.006))
	parts.append(_p(wool, ShapeKit.sphere(0.1, 0.14, 16), Vector3(0, 0.29, 0), Basis.from_scale(Vector3(1.0, 1.0, 1.35))))
	for k in 9:
		var ang := TAU * k / 9.0
		parts.append(_p(wool, ShapeKit.sphere(0.042, -1.0, 10), Vector3(cos(ang) * 0.075, 0.3 + (k % 3) * 0.025, sin(ang) * 0.11), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("3a6ad8", 0.3), ShapeKit.sphere(0.04, 0.012, 10), Vector3(0, 0.355, -0.04), Basis.IDENTITY, 0.0))
	var head := [
		_p(face, ShapeKit.sphere(0.045, 0.07, 12), Vector3(0, 0.0, 0.035), _tilt(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(0.9, 1.0, 1.3))),
		_p(wool, ShapeKit.sphere(0.035, 0.04, 10), Vector3(0, 0.035, 0.0), Basis.IDENTITY, 0.006),
		_p(_c("fbfbf6", 0.4), ShapeKit.sphere(0.009, -1.0, 6), Vector3(0.026, 0.012, 0.06), Basis.IDENTITY, 0.0),
		_p(_c("fbfbf6", 0.4), ShapeKit.sphere(0.009, -1.0, 6), Vector3(-0.026, 0.012, 0.06), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		head.append(_p(face, ShapeKit.sphere(0.02, 0.012, 8), Vector3(side * 0.05, 0.02, 0.01), _tilt(Vector3.BACK, side * 0.5) * Basis.from_scale(Vector3(1.6, 1.0, 1.0)), 0.004))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.33, 0.13), "parts": head, "anim": {"kind": "nod", "amount": 0.18, "speed": 1.2}}]}


static func _lighthouse() -> Dictionary:
	var white := _c("fbfaf6", 0.35)
	var red := _c("c8302a", 0.4)
	var dark := _c("2a2a34", 0.4)
	var parts := [
		_p(_c("3a7ab8", 0.6), ShapeKit.cylinder(0.2, 0.2, 0.02, 26), Vector3(0, 0.01, 0)),
		_p(_c("eaf6ff", 0.3), ShapeKit.torus(0.11, 0.135, 22, 4), Vector3(0, 0.022, 0), Basis.IDENTITY, 0.0),
		_p(_c("8a8278", 0.2), ShapeKit.sphere(0.12, 0.12, 12), Vector3(0, 0.04, 0)),
		_p(_c("9a9288", 0.2), ShapeKit.sphere(0.06, 0.06, 10), Vector3(0.09, 0.035, 0.05)),
		_p(white, ShapeKit.cylinder(0.04, 0.062, 0.42, 18), Vector3(0, 0.31, 0)),
		_p(red, ShapeKit.cylinder(0.05, 0.054, 0.08, 18), Vector3(0, 0.3, 0), Basis.IDENTITY, 0.006),
		_p(red, ShapeKit.cylinder(0.044, 0.047, 0.06, 18), Vector3(0, 0.45, 0), Basis.IDENTITY, 0.006),
		_p(dark, ShapeKit.cylinder(0.07, 0.07, 0.014, 18), Vector3(0, 0.528, 0)),
		_p(_c("1f4a3a", 0.3), ShapeKit.box(Vector3(0.026, 0.04, 0.006), 0.004, 0.001), Vector3(0, 0.14, 0.06), Basis.IDENTITY, 0.004),
		_p(dark, ShapeKit.box(Vector3(0.016, 0.022, 0.006), 0.003, 0.0), Vector3(0, 0.38, 0.049), Basis.IDENTITY, 0.0),
		_p(dark, ShapeKit.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.045, 0.02), Vector2(0.025, 0.04), Vector2(0.0, 0.05)]), 16), Vector3(0, 0.6, 0)),
		_p(dark, ShapeKit.cone(0.008, 0.03, 6), Vector3(0, 0.665, 0)),
	]
	for k in 8:
		var ang := TAU * k / 8.0
		parts.append(_post(dark, 0.003, 0.025, Vector3(cos(ang) * 0.066, 0.535, sin(ang) * 0.066), 4, Basis.IDENTITY, 0.0))
		parts.append(_post(dark, 0.003, 0.06, Vector3(cos(ang) * 0.04, 0.538, sin(ang) * 0.04), 4, Basis.IDENTITY, 0.0))
	var lamp := [_p(_c("fff2b0", 0.0, 1.6), ShapeKit.cylinder(0.036, 0.036, 0.058, 14), Vector3.ZERO, Basis.IDENTITY, 0.0)]
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.567, 0), "parts": lamp, "anim": {"kind": "pulse", "amount": 0.08, "speed": 3.0}}]}


# --- Ireland: decors ------------------------------------------------------------------------------

static func _turf_fire() -> Dictionary:
	var turf := _c("4a3424", 0.2)
	var parts := []
	for k in 9:
		var ang := TAU * k / 9.0
		parts.append(_p(_c(["9a9a92", "848480"][k % 2], 0.2), ShapeKit.sphere(0.028, 0.03, 8), Vector3(cos(ang) * 0.09, 0.012, sin(ang) * 0.09), Basis.IDENTITY, 0.006))
	for k in 6:
		var ang := TAU * k / 6.0 + 0.3
		parts.append(_p(turf, ShapeKit.box(Vector3(0.022, 0.07, 0.03), 0.004, 0.001), Vector3(cos(ang) * 0.03, 0.04, sin(ang) * 0.03), _tilt(Vector3(-sin(ang), 0, cos(ang)), 0.45) * _tilt(Vector3.UP, ang), 0.006))
	parts.append(_p(_c("ff8a2a", 0.0, 1.4), ShapeKit.sphere(0.035, 0.02, 10), Vector3(0, 0.012, 0), Basis.IDENTITY, 0.0))
	# A black kettle hanging from an iron tripod over the fire.
	var iron := _c("2a2630", 0.5)
	for k in 3:
		var ang := TAU * k / 3.0 + 0.5
		parts.append(_limb(iron, Vector3(cos(ang) * 0.11, 0.0, sin(ang) * 0.11), Vector3(0, 0.25, 0), 0.004, 0.004, 4, 0.004))
	parts.append(_limb(iron, Vector3(0, 0.25, 0), Vector3(0, 0.19, 0), 0.0025, 0.0025, 4, 0.0))
	parts.append(_p(iron, ShapeKit.sphere(0.045, 0.06, 14), Vector3(0, 0.15, 0), Basis.IDENTITY, 0.008))
	parts.append(_p(iron, ShapeKit.cylinder(0.006, 0.01, 0.05, 6), Vector3(0.05, 0.16, 0), _tilt(Vector3.BACK, -0.9), 0.004))
	parts.append(_p(iron, ShapeKit.torus(0.026, 0.032, 12, 4), Vector3(0, 0.19, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	# A stack of spare turf beside it.
	for k in 5:
		parts.append(_p(turf, ShapeKit.box(Vector3(0.06, 0.022, 0.028), 0.004, 0.001), Vector3(0.15 + (k % 3) * 0.0, 0.011 + (k / 2) * 0.022, -0.06 + (k % 2) * 0.03), _tilt(Vector3.UP, 0.3 * k), 0.006))
	var flame := [_p(_c("ffcf3f", 0.0, 2.2), ShapeKit.sphere(0.02, 0.06, 8), Vector3(-0.01, 0.0, 0), Basis.IDENTITY, 0.0),
		_p(_c("ff8a2a", 0.0, 1.8), ShapeKit.sphere(0.016, 0.045, 8), Vector3(0.014, -0.004, 0.006), Basis.IDENTITY, 0.0)]
	var anims: Array = [{"at": Vector3(0, 0.06, 0), "parts": flame, "anim": {"kind": "flicker", "amount": 0.3, "speed": 9.0}}]
	anims.append_array(DecorLibrary._steam(Vector3(0.07, 0.22, 0.0)))
	return {"parts": parts, "anims": anims}


static func _bodhran() -> Dictionary:
	var rim := _c("a8743a", 0.4)
	var skin := _c("f2e6c8", 0.25)
	var green := _c("1f7a4a", 0.4)
	var drum := [
		_p(rim, ShapeKit.cylinder(0.13, 0.13, 0.045, 30), Vector3.ZERO, _tilt(Vector3.RIGHT, PI / 2.0), 0.008),
		_p(skin, ShapeKit.cylinder(0.122, 0.122, 0.048, 30), Vector3(0, 0, 0.002), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
	]
	for k in 2:
		drum.append(_p(green, ShapeKit.torus(0.06 + k * 0.03, 0.068 + k * 0.03, 26, 3), Vector3(0, 0, 0.027), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	for k in 4:
		var ang := k * PI / 2.0 + PI / 4.0
		drum.append(_p(green, ShapeKit.sphere(0.012, 0.006, 8), Vector3(cos(ang) * 0.075, sin(ang) * 0.075, 0.027), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	var parts := [DecorLibrary._box(_c("6a4a2a", 0.3), Vector3(0.06, 0.03, 0.06), Vector3(0.0, 0.0, -0.06), Basis.IDENTITY, 0.006, 0.006)]
	parts.append_array(_moved(drum, Transform3D(_tilt(Vector3.RIGHT, -0.32), Vector3(0, 0.13, 0.0))))
	parts.append(_limb(_c("6a3a1a", 0.4), Vector3(0.1, 0.008, 0.1), Vector3(0.18, 0.008, 0.02), 0.006, 0.006, 6, 0.004))
	parts.append(_p(_c("6a3a1a", 0.4), ShapeKit.sphere(0.01, -1.0, 6), Vector3(0.1, 0.008, 0.1), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("6a3a1a", 0.4), ShapeKit.sphere(0.01, -1.0, 6), Vector3(0.18, 0.008, 0.02), Basis.IDENTITY, 0.004))
	return {"parts": parts}


# --- Türkiye: toppers -----------------------------------------------------------------------------

## A hanging mosaic lamp: a glowing globe set with bands of coloured glass pieces between brass caps,
## with a bead tassel (at the origin, the hook at the top).
static func _mosaic_globe(r: float) -> Array:
	var brass := _c("e0b040", 0.8)
	var parts := [
		_p(_c("c8601a", 0.2, 0.55), ShapeKit.sphere(r * 0.98, -1.0, 18), Vector3(0, -r, 0), Basis.IDENTITY, 0.008),
		_p(brass, ShapeKit.cylinder(r * 0.35, r * 0.6, r * 0.35, 12), Vector3(0, -r * 0.1, 0)),
		_p(brass, ShapeKit.cylinder(r * 0.5, r * 0.25, r * 0.3, 12), Vector3(0, -r * 1.93, 0)),
		_p(brass, ShapeKit.cone(r * 0.12, r * 0.4, 8), Vector3(0, -r * 2.25, 0), _tilt(Vector3.RIGHT, PI), 0.004),
		_p(_c("c8302a", 0.4), ShapeKit.sphere(r * 0.12, -1.0, 8), Vector3(0, -r * 2.5, 0), Basis.IDENTITY, 0.004),
	]
	# Bands of glass: red and gold at the top and bottom, cobalt, then a middle band of mixed colours.
	var bands := [["ff3a2a", "ffc83a"], ["3a7aff", "3a7aff"], ["ff3a2a", "3ad87a", "3a7aff", "ffc83a"], ["3a7aff", "3a7aff"], ["ff3a2a", "ffc83a"]]
	for ring in 5:
		var lat := -0.9 + ring * 0.45
		var count := roundi(14.0 * cos(lat))
		var band: Array = bands[ring]
		for k in count:
			var lon := TAU * k / count + ring * 0.3
			var dir := Vector3(cos(lon) * cos(lat), sin(lat), sin(lon) * cos(lat))
			parts.append(_p(_c(band[k % band.size()], 0.2, 1.25), ShapeKit.sphere(r * 0.19, r * 0.1, 8), Vector3(0, -r, 0) + dir * r * 0.97,
				Basis(Quaternion(Vector3.UP, dir)), 0.0))
	return parts


static func _mosaic_lamp() -> Dictionary:
	var brass := _c("e0b040", 0.8)
	var parts := [_plinth("1a8a90", 0.11, 0.04), _post(brass, 0.012, 0.68, Vector3(-0.08, 0.04, 0), 10),
		_p(brass, ShapeKit.sphere(0.02, -1.0, 8), Vector3(-0.08, 0.73, 0), Basis.IDENTITY, 0.006),
		_limb(brass, Vector3(-0.08, 0.68, 0), Vector3(0.06, 0.7, 0), 0.006, 0.006, 6, 0.006),
		_limb(brass, Vector3(0.06, 0.7, 0), Vector3(0.07, 0.66, 0), 0.005, 0.005, 6, 0.005)]
	var lamp := [_limb(_c("3a2a22", 0.3), Vector3(0, 0.0, 0), Vector3(0, -0.05, 0), 0.003, 0.003, 4, 0.0)]
	lamp.append_array(_moved(_mosaic_globe(0.105), Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0))))
	return {"parts": parts, "anims": [{"at": Vector3(0.07, 0.66, 0), "parts": lamp, "anim": {"kind": "sway", "amount": 0.08, "speed": 1.2}}]}


## A little hot-air balloon with a striped envelope and a basket (its basket's base at the origin).
static func _mini_balloon(colors: Array, s: float) -> Array:
	var prof := [Vector2(0.012, 0.0), Vector2(0.028, 0.012), Vector2(0.046, 0.034), Vector2(0.05, 0.058), Vector2(0.046, 0.078), Vector2(0.03, 0.094), Vector2(0.0, 0.1)]
	var parts: Array = [_p(_c("8a5a30", 0.3), ShapeKit.box(Vector3(0.022, 0.018, 0.022) * s, 0.003, 0.001), Vector3(0, 0.009 * s, 0), Basis.IDENTITY, 0.004)]
	for k in prof.size() - 1:
		parts.append(_p(_c(colors[k % colors.size()], 0.4), ShapeKit.lathe(PackedVector2Array([prof[k] * s, prof[k + 1] * s]), 16), Vector3(0, 0.04 * s, 0), Basis.IDENTITY, 0.006))
	for k in 4:
		var ang := PI / 4.0 + k * PI / 2.0
		parts.append(_limb(_c("3a2a22", 0.2), Vector3(cos(ang) * 0.01, 0.018, sin(ang) * 0.01) * s, Vector3(cos(ang) * 0.012, 0.04, sin(ang) * 0.012) * s, 0.0015 * s, 0.0015 * s, 3, 0.0))
	return parts


static func _fairy_chimney() -> Dictionary:
	var parts := [
		_p(_c("d8c09a", 0.2), ShapeKit.cylinder(0.19, 0.2, 0.03, 24), Vector3(0, 0.015, 0)),
		_p(_c("e6caa4", 0.25), ShapeKit.lathe(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.085, 0.13), Vector2(0.055, 0.3), Vector2(0.035, 0.4), Vector2(0.0, 0.45)]), 18), Vector3(-0.03, 0.03, -0.02)),
		_p(_c("8a6a5a", 0.25), ShapeKit.sphere(0.07, 0.05, 14), Vector3(-0.03, 0.47, -0.02)),
		_p(_c("ecc2a8", 0.25), ShapeKit.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.05, 0.08), Vector2(0.03, 0.18), Vector2(0.0, 0.22)]), 14), Vector3(0.1, 0.03, 0.04)),
		_p(_c("8a6a5a", 0.25), ShapeKit.sphere(0.04, 0.03, 12), Vector3(0.1, 0.25, 0.04)),
	]
	for spot: Array in [[Vector3(-0.03, 0.06, 0.071), 1.4], [Vector3(-0.045, 0.2, 0.052), 1.0], [Vector3(-0.005, 0.27, 0.042), 0.8], [Vector3(0.1, 0.08, 0.087), 0.9]]:
		var s: float = spot[1]
		parts.append(_p(_c("4a3430", 0.2), ShapeKit.prism(WorldArenas.round_arch(0.022 * s, 0.032 * s, 6), 0.012, 0.002), spot[0], Basis.IDENTITY, 0.0))
	var balloon := _mini_balloon(["e8342c", "ffd23f"], 1.6)
	return {"parts": parts, "anims": [{"at": Vector3(0.14, 0.42, 0.02), "parts": balloon, "anim": {"kind": "bob", "amount": 0.03, "speed": 1.0}}]}


static func _spice_cones() -> Dictionary:
	var wood := _c("7a4a2a", 0.3)
	var brass := _c("e0b040", 0.8)
	var parts := [_block(wood, Vector3(0.38, 0.12, 0.22), Vector3(0, 0.06, 0)),
		_block(_c("a8282a", 0.3), Vector3(0.36, 0.08, 0.006), Vector3(0, 0.06, 0.112), Basis.IDENTITY, 0.004)]
	for k in 4:
		parts.append(_block(_c("f2e6c8", 0.3), Vector3(0.03, 0.03, 0.006), Vector3(-0.135 + k * 0.09, 0.06, 0.116), _tilt(Vector3.BACK, PI / 4.0), 0.0))
	# Tall cones of spice in brass bowls: three at the back, two in front.
	var colours := ["d8341e", "f0c020", "8a2a3a", "f08a1a", "6a9a3a"]
	var spots := [Vector3(-0.11, 0.12, -0.045), Vector3(0.0, 0.12, -0.05), Vector3(0.11, 0.12, -0.045), Vector3(-0.055, 0.12, 0.05), Vector3(0.055, 0.12, 0.05)]
	for k in 5:
		var at: Vector3 = spots[k]
		var h := 0.21 if k < 3 else 0.15
		parts.append(_p(brass, ShapeKit.cylinder(0.045, 0.034, 0.02, 14), at + Vector3(0, 0.01, 0), Basis.IDENTITY, 0.008))
		parts.append(_p(_c(colours[k], 0.15), ShapeKit.cone(0.042, h, 14), at + Vector3(0, 0.02 + h * 0.5, 0), Basis.IDENTITY, 0.01))
	# A striped canopy on two posts behind, sloping down toward you.
	for side: float in [-1.0, 1.0]:
		parts.append(_post(wood, 0.009, 0.5, Vector3(side * 0.17, 0.12, -0.1), 6))
	for k in 8:
		var x := -0.2 + (k + 0.5) * 0.4 / 8.0
		parts.append(_p(_c("c8302a" if k % 2 == 0 else "fbf6ea", 0.3), ShapeKit.box(Vector3(0.4 / 8.0, 0.01, 0.26), 0.002, 0.0), Vector3(x, 0.58, 0.01), _tilt(Vector3.RIGHT, 0.42), 0.004))
	parts.append(_p(_c("c8302a", 0.3), ShapeKit.box(Vector3(0.41, 0.03, 0.008), 0.002, 0.0), Vector3(0, 0.52, 0.13), _tilt(Vector3.RIGHT, 0.42), 0.004))
	# A copper coffee pot at the end of the counter.
	parts.append(_p(_c("c8643a", 0.6), ShapeKit.cylinder(0.022, 0.03, 0.05, 12), Vector3(0.16, 0.145, 0.07), Basis.IDENTITY, 0.008))
	parts.append(_limb(_c("e0b040", 0.8), Vector3(0.14, 0.16, 0.07), Vector3(0.1, 0.17, 0.07), 0.004, 0.004, 6, 0.004))
	return {"parts": parts}


# --- Türkiye: decors ------------------------------------------------------------------------------

static func _tulip_tea() -> Dictionary:
	var glass := _c("f0f8ff", 0.9, 0.0, 0.5)
	var tea := _c("b8341e", 0.4, 0.0, 0.92)
	var red := _c("c8302a", 0.5)
	var gold := _c("e0b040", 0.8)
	var parts: Array = []
	var cup := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.004), Vector2(0.026, 0.02), Vector2(0.018, 0.04), Vector2(0.026, 0.07), Vector2(0.0, 0.07)])
	var fill := PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.02, 0.008), Vector2(0.023, 0.02), Vector2(0.016, 0.04), Vector2(0.021, 0.056), Vector2(0.0, 0.056)])
	for at: Vector3 in [Vector3(-0.08, 0.0, 0.05), Vector3(0.02, 0.0, 0.08)]:
		parts.append(DecorLibrary._cyl(red, 0.045, 0.006, at, 18, Basis.IDENTITY, 0.006))
		parts.append(_p(gold, ShapeKit.torus(0.04, 0.045, 18, 3), at + Vector3(0, 0.006, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(tea, ShapeKit.lathe(fill, 16), at + Vector3(0, 0.006, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(glass, ShapeKit.lathe(cup, 16), at + Vector3(0, 0.006, 0), Basis.IDENTITY, 0.006))
		parts.append(_p(_c("c8ccd6", 0.9), ShapeKit.box(Vector3(0.005, 0.003, 0.05), 0.001, 0.0), at + Vector3(0.03, 0.008, 0.0), _tilt(Vector3.UP, 0.3), 0.003))
	# The double teapot: a big kettle with a small teapot sitting on top.
	var steel := _c("c8ccd6", 0.9)
	parts.append(_p(steel, ShapeKit.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.065, 0.03), Vector2(0.06, 0.07), Vector2(0.04, 0.085), Vector2(0.0, 0.085)]), 20), Vector3(0.08, 0.0, -0.05), Basis.IDENTITY, 0.01))
	parts.append(_p(steel, ShapeKit.cylinder(0.006, 0.012, 0.06, 6), Vector3(0.14, 0.05, -0.05), _tilt(Vector3.BACK, -0.9), 0.005))
	parts.append(_p(red, ShapeKit.sphere(0.038, 0.05, 16), Vector3(0.08, 0.11, -0.05), Basis.IDENTITY, 0.008))
	parts.append(_p(red, ShapeKit.cylinder(0.004, 0.008, 0.04, 6), Vector3(0.12, 0.115, -0.05), _tilt(Vector3.BACK, -1.0), 0.004))
	parts.append(_p(gold, ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.08, 0.14, -0.05), Basis.IDENTITY, 0.004))
	parts.append(_p(steel, ShapeKit.torus(0.018, 0.024, 12, 4), Vector3(0.02, 0.06, -0.05), _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	# Sugar cubes on a little plate.
	parts.append(DecorLibrary._cyl(_c("fbf8f2", 0.5), 0.035, 0.006, Vector3(-0.07, 0.0, -0.06), 16, Basis.IDENTITY, 0.006))
	for k in 3:
		parts.append(_block(_c("fffefa", 0.2), Vector3(0.016, 0.016, 0.016), Vector3(-0.08 + k * 0.014, 0.006 + (k % 2) * 0.016, -0.06 + (k - 1) * 0.008), _tilt(Vector3.UP, k * 0.5), 0.004))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(0.08, 0.17, -0.05))}


static func _turkish_delight() -> Dictionary:
	var parts := [
		_p(_c("c89a5a", 0.3), ShapeKit.box(Vector3(0.24, 0.03, 0.18), 0.006, 0.002), Vector3(0, 0.015, 0), Basis.IDENTITY, 0.008),
		_p(_c("1a8a90", 0.4), ShapeKit.box(Vector3(0.25, 0.008, 0.19), 0.004, 0.001), Vector3(0, 0.004, 0), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("b89058", 0.3), ShapeKit.box(Vector3(0.25, 0.04, 0.008), 0.003, 0.001), Vector3(0, 0.03, side * 0.093), Basis.IDENTITY, 0.006))
		parts.append(_p(_c("b89058", 0.3), ShapeKit.box(Vector3(0.008, 0.04, 0.19), 0.003, 0.001), Vector3(side * 0.123, 0.03, 0), Basis.IDENTITY, 0.006))
	var tones := ["ff8ab4", "fbf3e6", "9ccf6a", "ffcf5a"]
	for i in 5:
		for j in 4:
			var at := Vector3(-0.092 + i * 0.046, 0.05, -0.066 + j * 0.044)
			parts.append(_p(_c(tones[(i + j * 2) % tones.size()], 0.3), ShapeKit.box(Vector3(0.036, 0.03, 0.036), 0.008, 0.003), at, _tilt(Vector3.UP, (i * 3 + j) * 0.07), 0.004))
			parts.append(_p(_c("fffaf4", 0.1), ShapeKit.box(Vector3(0.022, 0.003, 0.022), 0.004, 0.001), at + Vector3(0, 0.0155, 0), _tilt(Vector3.UP, (i * 3 + j) * 0.07 + 0.3), 0.0))
	for k in 2:
		var at := Vector3(0.16 + k * 0.03, 0.015, 0.08 - k * 0.05)
		parts.append(_p(_c(tones[k], 0.3), ShapeKit.box(Vector3(0.036, 0.03, 0.036), 0.008, 0.003), at, _tilt(Vector3.UP, 0.5 + k), 0.004))
		parts.append(_p(_c("5aa040", 0.3), ShapeKit.sphere(0.005, -1.0, 6), at + Vector3(0.006, 0.016, 0.004), Basis.IDENTITY, 0.0))
	return {"parts": parts}


# --- Peru: toppers --------------------------------------------------------------------------------

static func _alpaca() -> Dictionary:
	var wool := _c("f4ecdc", 0.2)
	var face := _c("e8dcc4", 0.25)
	var parts := [
		_p(_c("7ab852", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.165, 0.02), Vector2(0.0, 0.03)]), 24), Vector3.ZERO, Basis.IDENTITY, 0.012),
		_p(wool, ShapeKit.sphere(0.095, 0.3, 16), Vector3(0, 0.25, 0), _tilt(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 1.1))),
		_p(wool, ShapeKit.sphere(0.06, -1.0, 12), Vector3(-0.1, 0.26, 0), Basis.IDENTITY, 0.012),
		_p(wool, ShapeKit.sphere(0.075, -1.0, 12), Vector3(0.08, 0.28, 0), Basis.IDENTITY, 0.012),
	]
	for k in 4:
		var at := Vector3((k % 2 - 0.5) * 0.15, 0.03, (k / 2 - 0.5) * 0.1)
		parts.append(_limb(wool, at, at + Vector3(0, 0.17, 0), 0.02, 0.026, 8, 0.01))
		parts.append(_p(_c("6a5040", 0.3), ShapeKit.sphere(0.02, 0.016, 8), at + Vector3(0.006, 0.006, 0), Basis.IDENTITY, 0.006))
	# A woven blanket over its back, striped and fringed.
	var stripes := ["c8306a", "f2b42a", "1a8a8a", "f2b42a", "c8306a"]
	for k in stripes.size():
		parts.append(_p(_c(stripes[k], 0.3), ShapeKit.box(Vector3(0.028, 0.012, 0.2), 0.004, 0.001), Vector3(-0.06 + k * 0.028, 0.355, 0), _tilt(Vector3.BACK, (k - 2) * 0.12), 0.006))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("c8306a", 0.3), ShapeKit.box(Vector3(0.14, 0.07, 0.008), 0.004, 0.001), Vector3(0.0, 0.32, side * 0.105), Basis.IDENTITY, 0.006))
		parts.append(_p(_c("f2b42a", 0.3), ShapeKit.box(Vector3(0.142, 0.014, 0.01), 0.002, 0.0), Vector3(0.0, 0.3, side * 0.106), Basis.IDENTITY, 0.0))
	# The long woolly neck.
	parts.append(_limb(wool, Vector3(0.1, 0.3, 0), Vector3(0.13, 0.48, 0), 0.05, 0.042, 12, 0.012))
	parts.append(_p(wool, ShapeKit.sphere(0.05, -1.0, 12), Vector3(0.115, 0.4, 0), Basis.IDENTITY, 0.012))
	for k in 3:
		parts.append(_p(wool, ShapeKit.sphere(0.04, -1.0, 10), Vector3(0.118 + (k % 2) * 0.012, 0.34 + k * 0.05, (k - 1) * 0.022), Basis.IDENTITY, 0.01))
	var head := [
		_p(face, ShapeKit.sphere(0.05, 0.075, 12), Vector3(0.02, 0.0, 0), _tilt(Vector3.BACK, -1.2) * Basis.from_scale(Vector3(1.0, 1.25, 0.95))),
		_p(wool, ShapeKit.sphere(0.042, -1.0, 12), Vector3(-0.005, 0.04, 0), Basis.IDENTITY, 0.01),
		_p(_c("5a4034", 0.3), ShapeKit.sphere(0.016, 0.012, 8), Vector3(0.075, -0.01, 0), Basis.IDENTITY, 0.004),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.011, -1.0, 8), Vector3(0.035, 0.018, 0.035), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.011, -1.0, 8), Vector3(0.035, 0.018, -0.035), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		head.append(_p(face, ShapeKit.capsule(0.012, 0.06, 8), Vector3(-0.005, 0.07, side * 0.028), _tilt(Vector3.RIGHT, side * -0.25) * _tilt(Vector3.BACK, 0.25), 0.006))
		head.append(_p(_c("c8306a" if side < 0.0 else "f2b42a", 0.3), ShapeKit.sphere(0.014, -1.0, 8), Vector3(-0.012, 0.105, side * 0.038), Basis.IDENTITY, 0.005))
		head.append(_p(_c("1a8a8a", 0.3), ShapeKit.sphere(0.01, -1.0, 6), Vector3(-0.004, 0.082, side * 0.036), Basis.IDENTITY, 0.004))
	# Built facing +x, then turned three-quarters toward the viewer.
	var face_turn := Transform3D(Basis(Vector3.UP, -0.8), Vector3.ZERO)
	return {"parts": _moved(parts, face_turn), "anims": [
		{"at": face_turn * Vector3(0.14, 0.5, 0), "parts": _moved(head, Transform3D(face_turn.basis, Vector3.ZERO)), "anim": {"kind": "nod", "amount": 0.14, "speed": 1.1}},
	]}


static func _reed_boat() -> Dictionary:
	var reed := _c("d8b860", 0.2)
	var cord := _c("8a6a3a", 0.2)
	var parts := [
		_p(_c("3a8ac8", 0.6), ShapeKit.cylinder(0.25, 0.25, 0.02, 28), Vector3(0, 0.01, 0)),
		_p(_c("cfe8ff", 0.3), ShapeKit.torus(0.17, 0.195, 24, 4), Vector3(0, 0.022, 0), Basis.IDENTITY, 0.0),
	]
	var boat: Array = []
	# Two fat bundles of reeds bent into a crescent whose ends curl up and in, and a thinner one on top.
	var arc := func(deg: float, lift: float) -> Vector3:
		var a := deg_to_rad(deg)
		var r := 0.24 * (1.0 - 0.25 * maxf(0.0, (absf(deg) - 50.0) / 40.0))
		return Vector3(r * sin(a), 0.29 - r * cos(a) + lift, 0.0)
	for side: float in [-1.0, 0.0, 1.0]:
		var top := 0.03 if side == 0.0 else 0.0
		var span := 60.0 if side == 0.0 else 90.0
		var prev: Vector3 = arc.call(-span, top)
		for i in range(1, 19):
			var deg := -span + i * span * 2.0 / 18.0
			var at: Vector3 = arc.call(deg, top)
			var u := absf(deg - span / 18.0) / 90.0
			var r := (0.026 if side == 0.0 else 0.036) * (1.0 - 0.75 * u * u)
			boat.append(_limb(reed, prev + Vector3(0, 0, side * 0.03), at + Vector3(0, 0, side * 0.03), r, r, 8, 0.007))
			prev = at
	for deg: float in [-50.0, -25.0, 0.0, 25.0, 50.0]:
		var a := deg_to_rad(deg)
		var at: Vector3 = arc.call(deg, 0.0)
		var ring := Basis(Quaternion(Vector3.UP, Vector3(cos(a), sin(a), 0.0))) * Basis.from_scale(Vector3(1.0, 1.0, 1.75))
		boat.append(_p(cord, ShapeKit.torus(0.04, 0.046, 16, 3), at, ring, 0.004))
	# A mast with a sail of woven reed mat.
	boat.append(_post(_c("6a4a30", 0.3), 0.006, 0.4, Vector3(0.0, 0.06, 0), 6, Basis.IDENTITY, 0.005))
	boat.append(_p(_c("e8cc80", 0.2), ShapeKit.box(Vector3(0.14, 0.19, 0.006), 0.006, 0.002), Vector3(0.0, 0.31, 0.01), _tilt(Vector3.UP, 0.4), 0.006))
	for k in 5:
		boat.append(_p(_c("b89040", 0.2), ShapeKit.box(Vector3(0.142, 0.006, 0.008), 0.002, 0.0), Vector3(0.0, 0.235 + k * 0.038, 0.01), _tilt(Vector3.UP, 0.4), 0.0))
	boat.append(_p(_c("c8306a", 0.3), ShapeKit.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.05, -0.012), Vector2(0, -0.024)]), 0.004, 0.001), Vector3(0.006, 0.45, 0), Basis.IDENTITY, 0.004))
	# Reeds growing by the shore.
	for k in 7:
		var ang := 2.3 + k * 0.16
		parts.append(_limb(_c("6a9a3a", 0.2), Vector3(cos(ang) * 0.21, 0.02, sin(ang) * 0.21), Vector3(cos(ang) * 0.23, 0.14 + (k % 3) * 0.03, sin(ang) * 0.23), 0.005, 0.003, 4, 0.004))
	var turn := Transform3D(Basis(Vector3.UP, -0.5) * Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, -0.01, 0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.0, 0), "parts": _moved(boat, turn), "anim": {"kind": "bob", "amount": 0.008, "speed": 1.4}}]}


static func _panpipes() -> Dictionary:
	var cane := _c("e8cc80", 0.3)
	var parts := [
		_plinth("7a5034", 0.13, 0.05),
		_p(_c("c8306a", 0.3), ShapeKit.cylinder(0.125, 0.125, 0.012, 24), Vector3(0, 0.056, 0), Basis.IDENTITY, 0.006),
		_block(_c("6a4a30", 0.3), Vector3(0.26, 0.04, 0.07), Vector3(0, 0.06, 0)),
	]
	var pipes: Array = []
	for row in 2:
		var count := 7 if row == 0 else 6
		for k in count:
			var x := -0.105 + k * 0.035 + row * 0.0175
			var h := 0.42 - k * 0.045 - row * 0.03
			var z := -0.012 if row == 0 else 0.018
			pipes.append(_post(cane, 0.0145, h, Vector3(x, 0.0, z), 10, Basis.IDENTITY, 0.006))
			pipes.append(_p(_c("3a2618", 0.2), ShapeKit.cylinder(0.009, 0.009, 0.004, 10), Vector3(x, h + 0.001, z), Basis.IDENTITY, 0.0))
			pipes.append(_p(_c("b89040", 0.3), ShapeKit.torus(0.0135, 0.0165, 10, 3), Vector3(x, h * 0.7, z), Basis.IDENTITY, 0.0))
	# The woven band that ties the pipes together, with pompom tassels.
	var band := ["c8306a", "f2b42a", "1a8a8a"]
	for k in 3:
		pipes.append(_p(_c(band[k], 0.3), ShapeKit.box(Vector3(0.27, 0.016, 0.07), 0.004, 0.001), Vector3(0.0, 0.07 + k * 0.016, 0.003), Basis.IDENTITY, 0.006))
	var tassels := []
	for k in 3:
		var x := -0.08 + k * 0.08
		tassels.append(_limb(_c("3a2618", 0.2), Vector3(x, 0.0, 0), Vector3(x, -0.05, 0), 0.0025, 0.0025, 4, 0.0))
		tassels.append(_p(_c(band[(k + 1) % 3], 0.3), ShapeKit.sphere(0.02, -1.0, 10), Vector3(x, -0.065, 0), Basis.IDENTITY, 0.006))
	var stand := Transform3D(_tilt(Vector3.RIGHT, -0.12), Vector3(0, 0.08, 0))
	parts.append_array(_moved(pipes, stand))
	return {"parts": parts, "anims": [{"at": stand * Vector3(0, 0.07, 0.045), "parts": tassels, "anim": {"kind": "sway", "amount": 0.18, "speed": 1.4}}]}


# --- Peru: decors ---------------------------------------------------------------------------------

static func _chicha_morada() -> Dictionary:
	var glass := _c("f0f8ff", 0.9, 0.0, 0.45)
	var purple := _c("5a1a4a", 0.5, 0.0, 0.95)
	var parts := [
		DecorLibrary._box(_c("c8306a", 0.3), Vector3(0.42, 0.012, 0.26), Vector3.ZERO, Basis.IDENTITY, 0.006, 0.006),
		_p(_c("f2b42a", 0.3), ShapeKit.box(Vector3(0.42, 0.004, 0.03), 0.002, 0.0), Vector3(0, 0.012, 0.09), Basis.IDENTITY, 0.0),
		_p(_c("f2b42a", 0.3), ShapeKit.box(Vector3(0.42, 0.004, 0.03), 0.002, 0.0), Vector3(0, 0.012, -0.09), Basis.IDENTITY, 0.0),
	]
	# A glass jug of purple corn drink.
	var jug := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.004), Vector2(0.058, 0.05), Vector2(0.05, 0.13), Vector2(0.054, 0.15), Vector2(0.0, 0.15)])
	var drink := PackedVector2Array([Vector2(0.0, 0.006), Vector2(0.047, 0.01), Vector2(0.054, 0.05), Vector2(0.046, 0.115), Vector2(0.0, 0.115)])
	parts.append(_p(purple, ShapeKit.lathe(drink, 18), Vector3(-0.1, 0.012, -0.02), Basis.IDENTITY, 0.0))
	parts.append(_p(glass, ShapeKit.lathe(jug, 18), Vector3(-0.1, 0.012, -0.02), Basis.IDENTITY, 0.008))
	parts.append(_p(glass, ShapeKit.torus(0.022, 0.03, 12, 4), Vector3(-0.16, 0.1, -0.02), _tilt(Vector3.RIGHT, PI / 2.0), 0.005))
	# Two glasses, a lime slice on one rim.
	var cup := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.03, 0.075), Vector2(0.0, 0.075)])
	var fill := PackedVector2Array([Vector2(0.0, 0.003), Vector2(0.024, 0.003), Vector2(0.027, 0.06), Vector2(0.0, 0.06)])
	for at: Vector3 in [Vector3(0.03, 0.012, 0.05), Vector3(0.1, 0.012, -0.03)]:
		parts.append(_p(purple, ShapeKit.lathe(fill, 14), at, Basis.IDENTITY, 0.0))
		parts.append(_p(glass, ShapeKit.lathe(cup, 14), at, Basis.IDENTITY, 0.006))
	parts.append(_p(_c("8ac040", 0.4), ShapeKit.cylinder(0.022, 0.022, 0.006, 14), Vector3(0.1, 0.09, -0.005), _tilt(Vector3.RIGHT, 1.2), 0.004))
	# A cob of purple corn and cinnamon sticks.
	var cob := [_p(_c("4a1438", 0.4), ShapeKit.capsule(0.022, 0.13, 12), Vector3.ZERO, _tilt(Vector3.BACK, PI / 2.0), 0.008)]
	for k in 12:
		var ang := TAU * k / 6.0
		cob.append(_p(_c("6a2458", 0.4), ShapeKit.sphere(0.008, -1.0, 6), Vector3(-0.045 + (k / 6) * 0.03 + (k % 2) * 0.015, cos(ang) * 0.02, sin(ang) * 0.02), Basis.IDENTITY, 0.0))
	for k in 2:
		cob.append(_p(_c("d8c890", 0.2), ShapeKit.box(Vector3(0.06, 0.004, 0.022), 0.003, 0.0), Vector3(0.07, 0.006, (k - 0.5) * 0.024), _tilt(Vector3.UP, (k - 0.5) * 0.6), 0.004))
	parts.append_array(_moved(cob, Transform3D(_tilt(Vector3.UP, 0.5), Vector3(0.04, 0.035, 0.11))))
	for k in 2:
		parts.append(_limb(_c("9a5a2a", 0.3), Vector3(0.13 + k * 0.015, 0.016, -0.1), Vector3(0.17 + k * 0.015, 0.016, -0.04), 0.006, 0.006, 6, 0.004))
	return {"parts": parts}


static func _picarones() -> Dictionary:
	var dough := _c("c8843a", 0.4)
	var syrup := _c("6a2e14", 0.7)
	var parts := [
		DecorLibrary._cyl(_c("fbf6ea", 0.5), 0.12, 0.012, Vector3(-0.02, 0.0, 0.0), 24, Basis.IDENTITY, 0.008),
		_p(_c("1a8a8a", 0.4), ShapeKit.torus(0.103, 0.116, 28, 4), Vector3(-0.02, 0.012, 0.0), Basis.from_scale(Vector3(1.0, 0.5, 1.0)), 0.0),
	]
	var rings := [Vector3(-0.07, 0.024, -0.03), Vector3(0.02, 0.024, -0.04), Vector3(-0.05, 0.024, 0.05), Vector3(0.04, 0.024, 0.045), Vector3(-0.01, 0.046, 0.005)]
	for k in rings.size():
		var at: Vector3 = rings[k]
		var tilt := _tilt(Vector3(1, 0, 0.6), 0.12 * (k % 3 - 1))
		parts.append(_p(dough, ShapeKit.torus(0.016, 0.046, 18, 8), at, tilt * Basis.from_scale(Vector3(1.0, 0.75, 1.0)), 0.008))
		parts.append(_p(syrup, ShapeKit.torus(0.024, 0.04, 16, 6), at + Vector3(0, 0.009, 0), tilt * Basis.from_scale(Vector3(1.0, 0.4, 1.0)), 0.0))
	# A little jug of dark syrup.
	parts.append(_p(_c("e8a860", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.004), Vector2(0.036, 0.04), Vector2(0.024, 0.07), Vector2(0.028, 0.08), Vector2(0.0, 0.08)]), 16), Vector3(0.14, 0.0, -0.07), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("e8a860", 0.3), ShapeKit.torus(0.014, 0.02, 10, 3), Vector3(0.17, 0.045, -0.07), _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	parts.append(_p(syrup, ShapeKit.cylinder(0.022, 0.022, 0.004, 14), Vector3(0.14, 0.079, -0.07), Basis.IDENTITY, 0.0))
	# A fork beside the plate.
	parts.append(_p(_c("c8ccd6", 0.9), ShapeKit.box(Vector3(0.012, 0.004, 0.13), 0.002, 0.0), Vector3(0.13, 0.004, 0.07), _tilt(Vector3.UP, 0.3), 0.004))
	return {"parts": parts}


# --- Argentina: toppers ---------------------------------------------------------------------------

static func _tin_house() -> Dictionary:
	var parts := [
		_p(_c("8a8680", 0.2), ShapeKit.cylinder(0.2, 0.21, 0.03, 26), Vector3(0, 0.015, 0)),
		_block(_c("e8e0d0", 0.2), Vector3(0.26, 0.36, 0.17), Vector3(0, 0.03, -0.02)),
	]
	# The front, sheeted in patches of colour with dark seams.
	var sheets := [["d8302a", "f2c230", "2a74c0"], ["2a9a5a", "f08aa8", "f0802a"]]
	for row in 2:
		for k in 3:
			parts.append(_p(_c(sheets[row][k], 0.3), ShapeKit.box(Vector3(0.084, 0.17, 0.006), 0.003, 0.001), Vector3(-0.087 + k * 0.087, 0.12 + row * 0.18, 0.066), Basis.IDENTITY, 0.0))
			for r in 2:
				parts.append(_p(_c("3a3438", 0.2), ShapeKit.box(Vector3(0.003, 0.15, 0.004), 0.001, 0.0), Vector3(-0.1 + k * 0.087 + r * 0.028, 0.12 + row * 0.18, 0.07), Basis.IDENTITY, 0.0))
	for row in 2:
		parts.append(_p(_c(["7ac0e8", "f2c230"][row], 0.3), ShapeKit.box(Vector3(0.006, 0.17, 0.16), 0.003, 0.001), Vector3(0.132, 0.12 + row * 0.18, -0.02), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("b8402e", 0.3), WorldArenas.roof_maker(0.15, 0.1, [[0.1, 0.06]]), Vector3(0, 0.39, -0.02), Basis.IDENTITY, 0.008))
	# A green door and a painted sign below, a balcony with an iron rail and shutters above.
	parts.append(_p(_c("1f6a4a", 0.3), ShapeKit.box(Vector3(0.05, 0.09, 0.008), 0.003, 0.001), Vector3(-0.06, 0.075, 0.072), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("1d1a1a", 0.3), ShapeKit.box(Vector3(0.1, 0.035, 0.008), 0.003, 0.001), Vector3(-0.06, 0.15, 0.073), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("f2c230", 0.5), ShapeKit.box(Vector3(0.09, 0.004, 0.004), 0.001, 0.0), Vector3(-0.06, 0.161, 0.078), Basis.IDENTITY, 0.0))
	for k in 3:
		parts.append(_p(_c(["d8302a", "2a9a5a", "2a74c0"][k], 0.3), ShapeKit.sphere(0.006, -1.0, 6), Vector3(-0.085 + k * 0.025, 0.148, 0.078), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("2a2630", 0.2), ShapeKit.box(Vector3(0.04, 0.045, 0.006), 0.003, 0.0), Vector3(0.06, 0.11, 0.071), Basis.IDENTITY, 0.0))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("2a8a5a", 0.3), ShapeKit.box(Vector3(0.018, 0.048, 0.005), 0.002, 0.0), Vector3(0.06 + side * 0.031, 0.11, 0.073), Basis.IDENTITY, 0.003))
		parts.append(_p(_c("2a2630", 0.2), ShapeKit.box(Vector3(0.036, 0.07, 0.006), 0.003, 0.0), Vector3(side * 0.06, 0.3, 0.071), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("2a8a5a", 0.3), ShapeKit.box(Vector3(0.016, 0.072, 0.005), 0.002, 0.0), Vector3(side * 0.06 + side * 0.028, 0.3, 0.073), Basis.IDENTITY, 0.003))
	parts.append(_block(_c("7a5034", 0.3), Vector3(0.24, 0.01, 0.045), Vector3(0, 0.235, 0.09), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("1d1a22", 0.4), ShapeKit.box(Vector3(0.24, 0.005, 0.005), 0.001, 0.0), Vector3(0, 0.29, 0.11), Basis.IDENTITY, 0.003))
	for k in 9:
		parts.append(_post(_c("1d1a22", 0.4), 0.0025, 0.05, Vector3(-0.115 + k * 0.0288, 0.245, 0.11), 4, Basis.IDENTITY, 0.0))
	# An outside stair up the side to the balcony.
	for k in 6:
		parts.append(_block(_c("7a5034", 0.3), Vector3(0.05, 0.012, 0.03), Vector3(0.16, 0.03 + k * 0.035, 0.03 - k * 0.026), Basis.IDENTITY, 0.004))
	var sign := [
		_limb(_c("1d1a22", 0.4), Vector3(0, 0, 0), Vector3(0, -0.03, 0), 0.002, 0.002, 4, 0.0),
		_p(_c("1d1a1a", 0.3), ShapeKit.box(Vector3(0.07, 0.05, 0.006), 0.004, 0.001), Vector3(0, -0.055, 0), Basis.IDENTITY, 0.004),
		_p(_c("f2c230", 0.5), ShapeKit.torus(0.012, 0.016, 12, 3), Vector3(0, -0.055, 0.004), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
		_p(_c("d8302a", 0.3), ShapeKit.sphere(0.007, -1.0, 6), Vector3(-0.022, -0.055, 0.004), Basis.IDENTITY, 0.0),
		_p(_c("2a9a5a", 0.3), ShapeKit.sphere(0.007, -1.0, 6), Vector3(0.022, -0.055, 0.004), Basis.IDENTITY, 0.0),
	]
	parts.append(_limb(_c("1d1a22", 0.4), Vector3(-0.13, 0.2, 0.07), Vector3(-0.19, 0.2, 0.07), 0.003, 0.003, 4, 0.003))
	var turn := Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.35), Vector3.ZERO)
	return {"parts": _moved(parts, turn), "anims": [{"at": turn * Vector3(-0.18, 0.2, 0.07), "parts": _moved(sign, Transform3D(turn.basis, Vector3.ZERO)), "anim": {"kind": "sway", "amount": 0.15, "speed": 1.3}}]}


## A bandoneón: two square wooden ends studded with pearl buttons and a black bellows with red edges
## (its middle at the origin, along x).
static func _bandoneon_parts(open: float) -> Array:
	var wood := _c("2a1a14", 0.6)
	var parts: Array = []
	for side: float in [-1.0, 1.0]:
		var x := side * (0.06 + open * 0.5)
		parts.append(_p(wood, ShapeKit.box(Vector3(0.11, 0.11, 0.035), 0.012, 0.004), Vector3(x + side * 0.0175, 0, 0), _tilt(Vector3.UP, PI / 2.0), 0.008))
		parts.append(_p(_c("e8c060", 0.7), ShapeKit.box(Vector3(0.112, 0.112, 0.008), 0.012, 0.002), Vector3(x + side * 0.03, 0, 0), _tilt(Vector3.UP, PI / 2.0), 0.0))
		for k in 9:
			parts.append(_p(_c("fbf6ee", 0.6), ShapeKit.sphere(0.0065, -1.0, 6), Vector3(x + side * 0.036, -0.03 + (k / 3) * 0.03, -0.03 + (k % 3) * 0.03), Basis.IDENTITY, 0.0))
	var folds := 6
	for k in folds:
		var x := lerpf(-0.06 - open * 0.5, 0.06 + open * 0.5, (k + 0.5) / folds)
		parts.append(_p(_c("1d1a22" if k % 2 == 0 else "2a2630", 0.4), ShapeKit.box(Vector3(0.1, 0.1, (0.12 + open) / folds), 0.006, 0.002), Vector3(x, 0, 0), _tilt(Vector3.UP, PI / 2.0), 0.006))
		parts.append(_p(_c("c8102e", 0.4), ShapeKit.box(Vector3(0.104, 0.104, 0.004), 0.006, 0.001), Vector3(x + (0.12 + open) / folds * 0.5, 0, 0), _tilt(Vector3.UP, PI / 2.0), 0.0))
	return parts


static func _bandoneon() -> Dictionary:
	var iron := _c("2a2630", 0.5)
	var parts := [
		_p(iron, ShapeKit.cylinder(0.08, 0.1, 0.02, 20), Vector3(0, 0.01, 0)),
		_post(iron, 0.012, 0.24, Vector3(0, 0.02, 0), 10, Basis.IDENTITY, 0.006),
		_p(_c("f2eadc", 0.6), ShapeKit.cylinder(0.13, 0.13, 0.02, 26), Vector3(0, 0.27, 0)),
		_p(_c("8a6a50", 0.4), ShapeKit.torus(0.124, 0.134, 26, 4), Vector3(0, 0.27, 0), Basis.IDENTITY, 0.004),
	]
	# A red rose in a little glass vase.
	parts.append(_p(_c("e6f6ff", 0.9, 0.0, 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.02, 0.03), Vector2(0.01, 0.07), Vector2(0.0, 0.07)]), 12), Vector3(-0.085, 0.28, 0.07), Basis.IDENTITY, 0.005))
	parts.append(_limb(_c("3a7a3a", 0.3), Vector3(-0.085, 0.3, 0.07), Vector3(-0.08, 0.42, 0.07), 0.003, 0.003, 4, 0.003))
	parts.append(_p(_c("3a7a3a", 0.3), ShapeKit.sphere(0.014, 0.006, 8), Vector3(-0.07, 0.38, 0.07), _tilt(Vector3.BACK, -0.6), 0.003))
	parts.append(_p(_c("c8102e", 0.4), ShapeKit.sphere(0.022, 0.03, 10), Vector3(-0.08, 0.435, 0.07), Basis.IDENTITY, 0.006))
	# The bandoneón on the table, opening and closing.
	var squeeze := _bandoneon_parts(0.03)
	return {"parts": parts, "anims": [{"at": Vector3(0.02, 0.37, -0.02), "parts": _moved(squeeze, Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.6), Vector3.ZERO)),
		"anim": {"kind": "rock", "amount": 0.07, "speed": 2.4}}]}


static func _jacaranda() -> Dictionary:
	var bark := _c("4a3a34", 0.25)
	var parts := [
		_p(_c("8a8680", 0.2), ShapeKit.cylinder(0.17, 0.18, 0.03, 24), Vector3(0, 0.015, 0)),
		_limb(bark, Vector3(0, 0.03, 0), Vector3(0.02, 0.2, 0.01), 0.026, 0.032, 8, 0.01),
		_limb(bark, Vector3(0.02, 0.2, 0.01), Vector3(-0.05, 0.36, 0.0), 0.016, 0.026, 8, 0.008),
		_limb(bark, Vector3(0.02, 0.2, 0.01), Vector3(0.08, 0.34, 0.02), 0.014, 0.022, 8, 0.008),
	]
	for k in 9:
		var ang := TAU * k / 9.0
		parts.append(_p(_c(["a07ae0", "8a62d0", "b894ec"][k % 3], 0.2), ShapeKit.sphere(0.02, 0.008, 8), Vector3(cos(ang) * (0.08 + (k % 3) * 0.025), 0.034, sin(ang) * (0.08 + (k % 3) * 0.025)), Basis.IDENTITY, 0.004))
	var crown: Array = []
	var spots := [Vector3(0.0, 0.08, 0.0), Vector3(-0.1, 0.04, 0.03), Vector3(0.1, 0.03, -0.02), Vector3(0.02, 0.05, 0.1), Vector3(-0.03, 0.03, -0.1), Vector3(0.08, 0.1, 0.06),
		Vector3(-0.08, 0.1, -0.05), Vector3(0.0, 0.15, 0.0)]
	for k in spots.size():
		crown.append(_p(_c(["a07ae0", "8a62d0", "b894ec"][k % 3], 0.2), ShapeKit.sphere(0.075 - (k % 2) * 0.012, 0.11 - (k % 2) * 0.015, 12), spots[k] * Vector3(1.3, 1.0, 1.3), Basis.IDENTITY, 0.012))
	for k in 6:
		var ang := TAU * k / 6.0 + 0.3
		crown.append(_p(_c("5a9a48", 0.2), ShapeKit.sphere(0.03, 0.012, 8), Vector3(cos(ang) * 0.14, 0.02, sin(ang) * 0.14), _tilt(Vector3(-sin(ang), 0, cos(ang)), 0.4), 0.004))
	return {"parts": parts, "anims": [{"at": Vector3(0.0, 0.38, 0.0), "parts": crown, "anim": {"kind": "sway", "amount": 0.05, "speed": 0.9}}]}


# --- Argentina: decors ----------------------------------------------------------------------------

static func _mate_gourd() -> Dictionary:
	var silver := _c("d8dce4", 0.9)
	var parts := [
		DecorLibrary._cyl(_c("8a5a3a", 0.3), 0.08, 0.01, Vector3(-0.06, 0.0, 0.02), 20, Basis.IDENTITY, 0.006),
		_p(_c("6a3a1a", 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.004), Vector2(0.058, 0.035), Vector2(0.056, 0.07), Vector2(0.044, 0.094),
			Vector2(0.04, 0.1), Vector2(0.0, 0.1)]), 20), Vector3(-0.06, 0.01, 0.02), Basis.IDENTITY, 0.008),
		_p(silver, ShapeKit.torus(0.038, 0.046, 20, 4), Vector3(-0.06, 0.11, 0.02), Basis.IDENTITY, 0.004),
		_p(_c("6a9a3a", 0.2), ShapeKit.sphere(0.039, 0.016, 14), Vector3(-0.06, 0.112, 0.02), Basis.IDENTITY, 0.0),
		_limb(silver, Vector3(-0.05, 0.1, 0.02), Vector3(-0.02, 0.2, -0.0), 0.004, 0.004, 6, 0.004),
		_p(silver, ShapeKit.box(Vector3(0.014, 0.022, 0.006), 0.003, 0.001), Vector3(-0.019, 0.205, 0.0), _tilt(Vector3.BACK, -0.3), 0.003),
	]
	# The flask of hot water beside it.
	parts.append(_p(_c("2a5a4a", 0.6), ShapeKit.cylinder(0.035, 0.035, 0.17, 18), Vector3(0.09, 0.085, -0.04)))
	parts.append(_p(silver, ShapeKit.cylinder(0.037, 0.037, 0.035, 18), Vector3(0.09, 0.19, -0.04)))
	parts.append(_p(silver, ShapeKit.cylinder(0.02, 0.028, 0.02, 14), Vector3(0.09, 0.218, -0.04), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("1d1a22", 0.4), ShapeKit.torus(0.026, 0.032, 12, 3), Vector3(0.128, 0.1, -0.04), _tilt(Vector3.RIGHT, PI / 2.0) * _tilt(Vector3.UP, PI / 2.0), 0.004))
	# Three alfajores on a little plate.
	parts.append(DecorLibrary._cyl(_c("fbf6ea", 0.5), 0.05, 0.008, Vector3(0.06, 0.0, 0.1), 18, Basis.IDENTITY, 0.006))
	for k in 3:
		var at := Vector3(0.045 + (k % 2) * 0.03, 0.008 + (k / 2) * 0.024, 0.09 + (k % 2) * 0.02)
		parts.append(_p(_c("e8c890", 0.3), ShapeKit.cylinder(0.022, 0.022, 0.008, 14), at + Vector3(0, 0.004, 0), Basis.IDENTITY, 0.004))
		parts.append(_p(_c("a8642a", 0.3), ShapeKit.cylinder(0.021, 0.021, 0.006, 14), at + Vector3(0, 0.011, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("fbf8f0", 0.2), ShapeKit.cylinder(0.022, 0.022, 0.008, 14), at + Vector3(0, 0.018, 0), Basis.IDENTITY, 0.004))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(-0.07, 0.14, 0.02), 0.55)}


static func _asado_grill() -> Dictionary:
	var iron := _c("2a2630", 0.5)
	var parts := [DecorLibrary._box(_c("8a5a3a", 0.3), Vector3(0.42, 0.014, 0.26), Vector3.ZERO, Basis.IDENTITY, 0.006, 0.006)]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			parts.append(_post(iron, 0.006, 0.1, Vector3(sx * 0.12, 0.014, sz * 0.07), 6, Basis.IDENTITY, 0.004))
	parts.append(_p(iron, ShapeKit.box(Vector3(0.26, 0.016, 0.16), 0.004, 0.001), Vector3(0, 0.05, 0), Basis.IDENTITY, 0.006))
	for k in 7:
		parts.append(_p(_c(["ff6a2a", "ffaa3a", "e8402a"][k % 3], 0.0, 1.5), ShapeKit.sphere(0.017, 0.012, 8), Vector3(-0.09 + k * 0.03, 0.062, (k % 2 - 0.5) * 0.05), Basis.IDENTITY, 0.0))
	parts.append(_p(iron, ShapeKit.box(Vector3(0.27, 0.008, 0.17), 0.003, 0.001), Vector3(0, 0.114, 0), Basis.IDENTITY, 0.004))
	for k in 9:
		parts.append(_p(_c("4a4450", 0.6), ShapeKit.box(Vector3(0.004, 0.005, 0.16), 0.001, 0.0), Vector3(-0.12 + k * 0.03, 0.12, 0), Basis.IDENTITY, 0.0))
	# Chorizos, a steak with grill marks and a red pepper on the bars.
	for k in 2:
		parts.append(_p(_c("9a2a1e", 0.5), ShapeKit.capsule(0.016, 0.11, 10), Vector3(-0.08 + k * 0.04, 0.138, 0.0), _tilt(Vector3.RIGHT, PI / 2.0), 0.006))
	parts.append(_p(_c("8a4a2a", 0.4), ShapeKit.box(Vector3(0.08, 0.06, 0.016), 0.015, 0.004), Vector3(0.04, 0.132, 0.0), _tilt(Vector3.RIGHT, PI / 2.0), 0.006))
	for k in 3:
		parts.append(_p(_c("4a2410", 0.3), ShapeKit.box(Vector3(0.006, 0.004, 0.05), 0.001, 0.0), Vector3(0.02 + k * 0.02, 0.141, 0.0), _tilt(Vector3.UP, 0.6), 0.0))
	parts.append(_p(_c("d8302a", 0.5), ShapeKit.sphere(0.022, 0.03, 10), Vector3(0.1, 0.142, 0.03), Basis.IDENTITY, 0.006))
	# A bowl of chimichurri with a spoon.
	parts.append(_p(_c("fbf6ea", 0.4), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.002), Vector2(0.034, 0.025), Vector2(0.0, 0.025)]), 16), Vector3(0.16, 0.014, 0.09), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("4a8a2a", 0.3), ShapeKit.cylinder(0.031, 0.031, 0.004, 16), Vector3(0.16, 0.038, 0.09), Basis.IDENTITY, 0.0))
	parts.append(_limb(_c("c8ccd6", 0.9), Vector3(0.16, 0.04, 0.09), Vector3(0.2, 0.06, 0.06), 0.003, 0.003, 4, 0.003))
	var coals: Array = []
	for k in 3:
		coals.append({"at": Vector3(-0.07 + k * 0.07, 0.07, 0.0), "parts": [_p(_c("ffaa3a", 0.0, 2.0), ShapeKit.sphere(0.014, 0.03, 8), Vector3(0, 0.012, 0), Basis.IDENTITY, 0.0)],
			"anim": {"kind": "flicker", "speed": 8.0 + k, "amount": 0.25}})
	return {"parts": parts, "anims": coals}


# --- United States: toppers -----------------------------------------------------------------------

static func _red_barn() -> Dictionary:
	var red := _c("c8302a", 0.3)
	var white := _c("fbf8f0", 0.3)
	var roof := _c("5a5a62", 0.3)
	var parts := [
		_p(_c("6aa848", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.2, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012),
		_block(red, Vector3(0.22, 0.15, 0.26), Vector3(-0.02, 0.03, -0.02)),
	]
	var outer := PackedVector2Array([Vector2(-0.125, -0.005), Vector2(-0.08, 0.075), Vector2(0.0, 0.115), Vector2(0.08, 0.075), Vector2(0.125, -0.005)])
	var inner := PackedVector2Array([Vector2(-0.11, 0.0), Vector2(-0.072, 0.066), Vector2(0.0, 0.1), Vector2(0.072, 0.066), Vector2(0.11, 0.0)])
	parts.append(_p(roof, ShapeKit.prism(outer, 0.28, 0.004), Vector3(-0.02, 0.18, -0.02), Basis.IDENTITY, 0.008))
	parts.append(_p(red, ShapeKit.prism(inner, 0.284, 0.003), Vector3(-0.02, 0.18, -0.02), Basis.IDENTITY, 0.0))
	# Doors with white cross braces and a hayloft door on the gable.
	var front := 0.11 + 0.002
	parts.append(_p(_c("9a2420", 0.3), ShapeKit.box(Vector3(0.11, 0.1, 0.004), 0.003, 0.001), Vector3(-0.02, 0.08, front), Basis.IDENTITY, 0.0))
	for side: float in [-1.0, 1.0]:
		for dir: float in [-1.0, 1.0]:
			parts.append(_p(white, ShapeKit.box(Vector3(0.068, 0.008, 0.004), 0.002, 0.0), Vector3(-0.02 + side * 0.0275, 0.08, front + 0.003), _tilt(Vector3.BACK, dir * 0.95), 0.0))
		parts.append(_p(white, ShapeKit.box(Vector3(0.008, 0.106, 0.005), 0.002, 0.0), Vector3(-0.02 + side * 0.056, 0.08, front + 0.003), Basis.IDENTITY, 0.0))
		parts.append(_p(white, ShapeKit.box(Vector3(0.008, 0.15, 0.006), 0.002, 0.0), Vector3(-0.02 + side * 0.106, 0.105, front + 0.002), Basis.IDENTITY, 0.0))
	parts.append(_p(white, ShapeKit.box(Vector3(0.118, 0.008, 0.005), 0.002, 0.0), Vector3(-0.02, 0.132, front + 0.003), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("3a2a2a", 0.2), ShapeKit.box(Vector3(0.05, 0.045, 0.004), 0.003, 0.0), Vector3(-0.02, 0.225, front + 0.02), Basis.IDENTITY, 0.0))
	parts.append(_p(white, ShapeKit.box(Vector3(0.058, 0.053, 0.003), 0.004, 0.0), Vector3(-0.02, 0.225, front + 0.018), Basis.IDENTITY, 0.0))
	# A silo beside it with a dome, and a round hay bale.
	parts.append(_p(_c("8aa4b8", 0.4), ShapeKit.cylinder(0.05, 0.05, 0.3, 18), Vector3(0.14, 0.18, -0.06)))
	for k in 3:
		parts.append(_p(white, ShapeKit.torus(0.048, 0.054, 18, 3), Vector3(0.14, 0.09 + k * 0.09, -0.06), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("c8cfd8", 0.5), ShapeKit.sphere(0.052, 0.07, 16), Vector3(0.14, 0.33, -0.06)))
	parts.append(_p(_c("e8c86a", 0.2), ShapeKit.cylinder(0.035, 0.035, 0.05, 14), Vector3(0.12, 0.065, 0.11), _tilt(Vector3.RIGHT, PI / 2.0) * _tilt(Vector3.BACK, 0.3), 0.008))
	# A cupola on the ridge.
	parts.append(_block(white, Vector3(0.04, 0.035, 0.04), Vector3(-0.02, 0.29, -0.02)))
	parts.append(_p(roof, ShapeKit.cone(0.035, 0.03, 4), Vector3(-0.02, 0.34, -0.02), _tilt(Vector3.UP, PI / 4.0), 0.006))
	parts.append(_post(_c("3a2a2a", 0.3), 0.0025, 0.06, Vector3(-0.02, 0.355, -0.02), 4, Basis.IDENTITY, 0.0))
	var vane := [_p(_c("3a2a2a", 0.4), ShapeKit.prism(WorldArenas.rooster_outline(0.06), 0.005, 0.0015), Vector3(0, -0.006, 0), Basis.IDENTITY, 0.003)]
	var turn := Transform3D(Basis(Vector3.UP, -0.45) * Basis.from_scale(Vector3.ONE * 1.4), Vector3(0, 0, 0))
	return {"parts": _moved(parts, turn), "anims": [{"at": turn * Vector3(-0.02, 0.41, -0.02), "parts": _moved(vane, Transform3D(turn.basis, Vector3.ZERO)), "anim": {"kind": "turn", "amount": 1.2, "speed": 0.6}}]}


static func _ferris_wheel() -> Dictionary:
	var steel := _c("e8ecf2", 0.6)
	var parts := [_plinth("2a6ac8", 0.14, 0.04)]
	for side: float in [-1.0, 1.0]:
		parts.append(_limb(steel, Vector3(-0.1, 0.04, side * 0.05), Vector3(0.0, 0.32, side * 0.04), 0.008, 0.008, 6, 0.005))
		parts.append(_limb(steel, Vector3(0.1, 0.04, side * 0.05), Vector3(0.0, 0.32, side * 0.04), 0.008, 0.008, 6, 0.005))
	parts.append(_p(_c("f6c02a", 0.6), ShapeKit.cylinder(0.014, 0.014, 0.1, 10), Vector3(0, 0.32, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.005))
	var wheel: Array = []
	for side: float in [-1.0, 1.0]:
		wheel.append(_p(_c("d02a3a", 0.5), ShapeKit.torus(0.2, 0.212, 32, 4), Vector3(0, 0, side * 0.03), _tilt(Vector3.RIGHT, PI / 2.0), 0.005))
		wheel.append(_p(steel, ShapeKit.torus(0.1, 0.108, 24, 3), Vector3(0, 0, side * 0.03), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
		for k in 12:
			wheel.append(_p(steel, ShapeKit.cylinder(0.003, 0.003, 0.2, 4), Vector3(0, 0, side * 0.03) + Vector3(cos(TAU * k / 12.0), sin(TAU * k / 12.0), 0) * 0.1, _tilt(Vector3.BACK, TAU * k / 12.0 - PI / 2.0), 0.0))
	var cars := ["d02a3a", "f6c02a", "1aa8a0", "2a6ac8", "e8508a", "f08a2a"]
	for k in 12:
		var at := Vector3(cos(TAU * k / 12.0), sin(TAU * k / 12.0), 0) * 0.212
		wheel.append(_p(_c("fff2b0", 0.0, 1.8), ShapeKit.sphere(0.008, -1.0, 6), at, Basis.IDENTITY, 0.0))
		if k % 2 == 0:
			wheel.append(_p(_c(cars[(k / 2) % cars.size()], 0.5), ShapeKit.sphere(0.03, -1.0, 12), at * 0.94, Basis.IDENTITY, 0.006))
			wheel.append(_p(_c("e6f6ff", 0.9, 0.0, 0.6), ShapeKit.sphere(0.022, 0.03, 10), at * 0.94 + Vector3(0, 0.012, 0.012), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.32, 0), "parts": wheel, "anim": {"kind": "spin_z", "speed": 0.5}}]}


static func _jukebox() -> Dictionary:
	var parts: Array = []
	# A checkered floor tile to stand on.
	for k in 16:
		var at := Vector3(-0.12 + (k % 4) * 0.08, 0.0, -0.12 + (k / 4) * 0.08)
		parts.append(_block(_c("fbf8f0" if (k + k / 4) % 2 == 0 else "1d1a22", 0.3), Vector3(0.08, 0.02, 0.08), at, Basis.IDENTITY, 0.0))
	parts.append(_p(_c("1d1a22", 0.3), ShapeKit.box(Vector3(0.33, 0.33, 0.02), 0.01, 0.002), Vector3(0, 0.01, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.01))
	var wood := _c("8a3a2a", 0.6)
	var chrome := _c("e0e6ee", 0.9)
	parts.append(_block(wood, Vector3(0.24, 0.3, 0.14), Vector3(0, 0.02, 0)))
	parts.append(_p(wood, ShapeKit.cylinder(0.12, 0.12, 0.14, 24), Vector3(0, 0.32, 0), _tilt(Vector3.RIGHT, PI / 2.0)))
	parts.append(_p(chrome, ShapeKit.box(Vector3(0.18, 0.1, 0.01), 0.01, 0.003), Vector3(0, 0.1, 0.072), Basis.IDENTITY, 0.004))
	for k in 6:
		parts.append(_p(_c("6a6a72", 0.4), ShapeKit.box(Vector3(0.16, 0.005, 0.004), 0.001, 0.0), Vector3(0, 0.065 + k * 0.014, 0.078), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("1d1a22", 0.6), ShapeKit.box(Vector3(0.16, 0.1, 0.008), 0.03, 0.003), Vector3(0, 0.25, 0.071), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("2a2630", 0.5), ShapeKit.cylinder(0.045, 0.045, 0.004, 20), Vector3(0, 0.25, 0.076), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	parts.append(_p(_c("f6c02a", 0.6), ShapeKit.cylinder(0.014, 0.014, 0.006, 12), Vector3(0, 0.25, 0.078), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	parts.append(_p(chrome, ShapeKit.box(Vector3(0.2, 0.012, 0.03), 0.004, 0.001), Vector3(0, 0.185, 0.07), Basis.IDENTITY, 0.004))
	for k in 5:
		parts.append(_p(_c(["d02a3a", "f6c02a", "1aa8a0", "e8508a", "fbf8f0"][k], 0.5), ShapeKit.sphere(0.006, -1.0, 6), Vector3(-0.06 + k * 0.03, 0.19, 0.086), Basis.IDENTITY, 0.0))
	# Bubble tubes glowing round the arch.
	var lights := []
	for k in 15:
		var ang := PI * k / 14.0
		lights.append(_p(_c(["ff5a8a", "f6c02a", "7affe0"][k % 3], 0.0, 1.6), ShapeKit.sphere(0.012, -1.0, 8), Vector3(cos(ang) * 0.108, sin(ang) * 0.108, 0.07), Basis.IDENTITY, 0.0))
	for side: float in [-1.0, 1.0]:
		lights.append(_p(_c("7affe0", 0.0, 1.6), ShapeKit.cylinder(0.009, 0.009, 0.24, 10), Vector3(side * 0.115, -0.15, 0.06), Basis.IDENTITY, 0.0))
	return {"parts": _moved(parts, Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3.ZERO)), "anims": [{"at": Vector3(0, 0.32, 0) * 1.3, "parts": _moved(lights, Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3.ZERO)), "anim": {"kind": "pulse", "amount": 0.02, "speed": 3.0}}]}


# --- United States: decors ------------------------------------------------------------------------

static func _burger_fries() -> Dictionary:
	var parts := [
		DecorLibrary._box(_c("d02a3a", 0.4), Vector3(0.3, 0.035, 0.2), Vector3(-0.04, 0.0, 0.0), Basis.IDENTITY, 0.01, 0.008),
	]
	for k in 5:
		parts.append(_p(_c("fbf8f0" if k % 2 == 0 else "d02a3a", 0.3), ShapeKit.box(Vector3(0.06, 0.004, 0.19), 0.001, 0.0), Vector3(-0.16 + k * 0.06, 0.037, 0.0), Basis.IDENTITY, 0.0))
	# The burger: bun, patty, cheese, lettuce and tomato.
	var at := Vector3(-0.07, 0.04, 0.0)
	parts.append(_p(_c("e0a058", 0.3), ShapeKit.cylinder(0.065, 0.062, 0.022, 20), at + Vector3(0, 0.011, 0), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("6a3a20", 0.3), ShapeKit.cylinder(0.068, 0.068, 0.024, 20), at + Vector3(0, 0.034, 0), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("f6c02a", 0.4), ShapeKit.box(Vector3(0.11, 0.11, 0.006), 0.01, 0.002), at + Vector3(0, 0.048, 0), _tilt(Vector3.RIGHT, PI / 2.0) * _tilt(Vector3.BACK, PI / 4.0), 0.004))
	parts.append(_p(_c("6ac040", 0.3), ShapeKit.cylinder(0.074, 0.07, 0.008, 12), at + Vector3(0, 0.056, 0), _tilt(Vector3.UP, 0.2), 0.004))
	parts.append(_p(_c("d8302a", 0.4), ShapeKit.cylinder(0.06, 0.06, 0.01, 18), at + Vector3(0, 0.064, 0), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("e0a058", 0.4), ShapeKit.sphere(0.066, 0.06, 20), at + Vector3(0, 0.072, 0), Basis.IDENTITY, 0.008))
	for k in 8:
		var ang := TAU * k / 8.0 + 0.2
		parts.append(_p(_c("fbf6e6", 0.3), ShapeKit.sphere(0.005, 0.003, 6), at + Vector3(cos(ang) * 0.03 * (1 + k % 2), 0.1 - (k % 2) * 0.006, sin(ang) * 0.03 * (1 + k % 2)), Basis.IDENTITY, 0.0))
	# Fries in a red carton.
	var carton := Vector3(0.09, 0.04, -0.02)
	parts.append(_p(_c("d02a3a", 0.4), ShapeKit.cylinder(0.04, 0.03, 0.07, 4), carton + Vector3(0, 0.035, 0), _tilt(Vector3.UP, PI / 4.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.6)), 0.006))
	for k in 9:
		var tilt := _tilt(Vector3(1, 0, 0.4 * (k % 3 - 1)), 0.12 * (k % 3 - 1)) * _tilt(Vector3.BACK, 0.15 * (k % 4 - 1.5))
		parts.append(_p(_c("f8d060", 0.3), ShapeKit.box(Vector3(0.008, 0.07, 0.008), 0.002, 0.0), carton + Vector3(-0.024 + (k % 5) * 0.012, 0.085 + (k % 2) * 0.008, -0.006 + (k / 5) * 0.012), tilt, 0.004))
	# A ramekin of ketchup.
	parts.append(_p(_c("fbf8f0", 0.4), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.026, 0.022), Vector2(0.0, 0.022)]), 16), Vector3(0.13, 0.0, 0.08), Basis.IDENTITY, 0.005))
	parts.append(_p(_c("c8201e", 0.5), ShapeKit.cylinder(0.023, 0.023, 0.003, 16), Vector3(0.13, 0.021, 0.08), Basis.IDENTITY, 0.0))
	return {"parts": parts}


static func _banana_split() -> Dictionary:
	var glass := _c("e6f6ff", 0.9, 0.0, 0.5)
	var parts := [
		_p(glass, ShapeKit.box(Vector3(0.34, 0.11, 0.035), 0.05, 0.012), Vector3(0, 0.028, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.008),
		_p(glass, ShapeKit.cylinder(0.03, 0.04, 0.012, 14), Vector3(0, 0.006, 0), Basis.IDENTITY, 0.006),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("f6dc70", 0.3), ShapeKit.capsule(0.02, 0.3, 12), Vector3(0, 0.05, side * 0.035), _tilt(Vector3.BACK, PI / 2.0) * _tilt(Vector3.RIGHT, side * 0.15), 0.008))
	var scoops := ["fbf4e0", "ff9ab0", "7a4a2a"]
	for k in 3:
		var at := Vector3(-0.09 + k * 0.09, 0.075, 0.0)
		parts.append(_p(_c(scoops[k], 0.3), ShapeKit.sphere(0.04, 0.07, 14), at, Basis.IDENTITY, 0.008))
		parts.append(_p(_c("fbfbf8", 0.2), ShapeKit.cone(0.022, 0.035, 10), at + Vector3(0, 0.045, 0), Basis.IDENTITY, 0.006))
		parts.append(_p(_c("c8102e", 0.6), ShapeKit.sphere(0.012, -1.0, 10), at + Vector3(0, 0.07, 0), Basis.IDENTITY, 0.005))
		parts.append(_limb(_c("4a6a2a", 0.3), at + Vector3(0, 0.08, 0), at + Vector3(0.008, 0.1, 0.004), 0.0018, 0.0018, 4, 0.0))
		for n in 5:
			var ang := TAU * n / 5.0 + k
			parts.append(_p(_c(["f6c02a", "1aa8a0", "e8508a", "fbf8f0", "2a6ac8"][n], 0.3), ShapeKit.box(Vector3(0.008, 0.003, 0.003), 0.001, 0.0), at + Vector3(cos(ang) * 0.025, 0.03, sin(ang) * 0.025), _tilt(Vector3.UP, ang), 0.0))
	parts.append(_limb(_c("4a2a14", 0.5), Vector3(-0.12, 0.1, 0.02), Vector3(0.12, 0.1, -0.02), 0.004, 0.004, 6, 0.0))
	parts.append(_p(_c("c8ccd6", 0.9), ShapeKit.box(Vector3(0.01, 0.004, 0.13), 0.002, 0.0), Vector3(0.13, 0.004, 0.08), _tilt(Vector3.UP, -0.4), 0.004))
	return {"parts": parts}


# --- Canada: toppers ------------------------------------------------------------------------------

static func _moose() -> Dictionary:
	var hide := _c("4a3426", 0.25)
	var leg := _c("8a7a68", 0.25)
	var parts := [
		_p(_c("6a9a4a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.185, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012),
		_p(_c("9a9690", 0.2), ShapeKit.sphere(0.05, 0.04, 10), Vector3(-0.12, 0.035, 0.08), Basis.IDENTITY, 0.008),
	]
	for k in 5:
		var ang := TAU * k / 5.0 + 0.4
		parts.append(_p(_c(["d8342a", "f0702a", "f6b62a"][k % 3], 0.2), ShapeKit.prism(WorldArenas.maple_leaf_outline(0.04, false), 0.004, 0.001), Vector3(cos(ang) * 0.14, 0.037, sin(ang) * 0.13), _tilt(Vector3.RIGHT, -PI / 2.0) * _tilt(Vector3.BACK, ang), 0.003))
	parts.append(_p(hide, ShapeKit.capsule(0.075, 0.28, 14), Vector3(-0.01, 0.27, 0), _tilt(Vector3.BACK, PI / 2.0)))
	parts.append(_p(hide, ShapeKit.sphere(0.07, -1.0, 12), Vector3(0.07, 0.31, 0)))
	for k in 4:
		var at := Vector3((k % 2 - 0.5) * 0.17, 0.035, (k / 2 - 0.5) * 0.08)
		parts.append(_limb(leg, at, at + Vector3(0, 0.21, 0), 0.016, 0.02, 8, 0.008))
		parts.append(_p(_c("2a2420", 0.3), ShapeKit.sphere(0.016, 0.012, 8), at + Vector3(0.004, 0.004, 0), Basis.IDENTITY, 0.005))
	parts.append(_limb(hide, Vector3(0.09, 0.3, 0), Vector3(0.15, 0.32, 0), 0.05, 0.04, 10, 0.012))
	parts.append(_limb(hide, Vector3(-0.14, 0.29, 0), Vector3(-0.16, 0.26, 0), 0.012, 0.008, 6, 0.006))
	var head := [
		_p(hide, ShapeKit.capsule(0.04, 0.14, 12), Vector3(0.05, -0.03, 0), _tilt(Vector3.BACK, PI / 2.0 + 0.55)),
		_p(_c("3a281c", 0.3), ShapeKit.sphere(0.042, 0.05, 10), Vector3(0.1, -0.065, 0), Basis.IDENTITY, 0.008),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.035, 0.0, 0.032), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.035, 0.0, -0.032), Basis.IDENTITY, 0.0),
		_p(hide, ShapeKit.capsule(0.012, 0.06, 8), Vector3(0.03, -0.09, 0), Basis.IDENTITY, 0.006),
	]
	var antler := _c("c8b088", 0.35)
	var paddle := PackedVector2Array([Vector2(0.0, -0.01), Vector2(0.05, -0.03), Vector2(0.13, -0.03), Vector2(0.17, 0.0), Vector2(0.185, 0.04), Vector2(0.16, 0.03),
		Vector2(0.155, 0.075), Vector2(0.13, 0.045), Vector2(0.115, 0.085), Vector2(0.095, 0.05), Vector2(0.075, 0.08), Vector2(0.06, 0.04), Vector2(0.03, 0.05), Vector2(0.02, 0.02)])
	for side: float in [-1.0, 1.0]:
		head.append(_p(hide, ShapeKit.sphere(0.02, 0.034, 8), Vector3(-0.015, 0.03, side * 0.045), _tilt(Vector3.RIGHT, side * 0.7), 0.005))
		var spread := _tilt(Vector3.RIGHT, -0.45 * side) * Basis(Vector3.UP, -side * PI / 2.0) * _tilt(Vector3.RIGHT, -PI / 2.0)
		head.append(_limb(antler, Vector3(-0.01, 0.035, side * 0.015), Vector3(-0.012, 0.05, side * 0.035), 0.008, 0.008, 6, 0.005))
		head.append(_p(antler, ShapeKit.prism(paddle, 0.012, 0.004), Vector3(-0.012, 0.05, side * 0.03), spread, 0.006))
	head.append(_p(_c("ffffff", 0.3), ShapeKit.sphere(0.004, -1.0, 4), Vector3(0.04, 0.006, 0.036), Basis.IDENTITY, 0.0))
	head.append(_p(_c("ffffff", 0.3), ShapeKit.sphere(0.004, -1.0, 4), Vector3(0.04, 0.006, -0.036), Basis.IDENTITY, 0.0))
	var face := Transform3D(Basis(Vector3.UP, -0.7), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": [
		{"at": face * Vector3(0.16, 0.33, 0), "parts": _moved(head, Transform3D(face.basis, Vector3.ZERO)), "anim": {"kind": "turn", "amount": 0.25, "speed": 0.8}},
	]}


static func _canoe() -> Dictionary:
	var parts := [
		_p(_c("3a7aa8", 0.6), ShapeKit.cylinder(0.24, 0.24, 0.02, 28), Vector3(0, 0.01, 0)),
		_p(_c("cfe8ff", 0.3), ShapeKit.torus(0.17, 0.19, 24, 4), Vector3(0, 0.022, 0), Basis.IDENTITY, 0.0),
		_p(_c("a8a4a0", 0.2), ShapeKit.sphere(0.08, 0.06, 12), Vector3(-0.1, 0.03, -0.08), Basis.from_scale(Vector3(1.3, 1.0, 1.0))),
		_p(_c("c8b8a8", 0.2), ShapeKit.sphere(0.045, 0.04, 10), Vector3(-0.02, 0.025, -0.13)),
	]
	# A spruce on the little rock island.
	parts.append(_post(_c("4a3426", 0.3), 0.01, 0.1, Vector3(-0.12, 0.05, -0.09), 6))
	for k in 4:
		var y := 0.1 + k * 0.1
		parts.append(_p(_c("2a5a3a" if k % 2 == 0 else "1f4a30", 0.2), ShapeKit.cone(0.075 - k * 0.014, 0.14, 10), Vector3(-0.12, y + 0.07, -0.09)))
	# The red canoe with two paddles, floating.
	var red := _c("d0302a", 0.5)
	var canoe: Array = [
		_p(red, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.004), Vector2(0.045, 0.035), Vector2(0.0, 0.035)]), 14), Vector3.ZERO, Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 4.4)), 0.008),
		_p(_c("c8a070", 0.3), ShapeKit.cylinder(0.034, 0.034, 0.004, 14), Vector3(0, 0.036, 0), Basis.from_scale(Vector3(4.2, 1.0, 1.0)), 0.0),
	]
	for side: float in [-1.0, 1.0]:
		canoe.append(_p(red, ShapeKit.cone(0.02, 0.05, 8), Vector3(side * 0.19, 0.04, 0), _tilt(Vector3.BACK, -side * 0.7), 0.006))
	for x: float in [-0.06, 0.06]:
		canoe.append(_p(_c("8a6a48", 0.3), ShapeKit.box(Vector3(0.01, 0.006, 0.08), 0.002, 0.0), Vector3(x, 0.038, 0), Basis.IDENTITY, 0.003))
	for k in 2:
		var x := -0.04 + k * 0.1
		canoe.append(_limb(_c("e8c890", 0.3), Vector3(x - 0.04, 0.045, -0.03), Vector3(x + 0.05, 0.08, 0.05), 0.004, 0.004, 6, 0.004))
		canoe.append(_p(_c("e8c890", 0.3), ShapeKit.box(Vector3(0.026, 0.05, 0.006), 0.01, 0.002), Vector3(x + 0.06, 0.085, 0.06), _tilt(Vector3.UP, 0.8) * _tilt(Vector3.BACK, -0.4), 0.004))
	return {"parts": parts, "anims": [{"at": Vector3(0.06, 0.02, 0.08), "parts": _moved(canoe, Transform3D(Basis(Vector3.UP, -0.4) * Basis.from_scale(Vector3.ONE * 1.15), Vector3.ZERO)), "anim": {"kind": "rock", "amount": 0.05, "speed": 1.6}}]}


static func _log_cabin() -> Dictionary:
	var logs_a := _c("a8703a", 0.25)
	var log_b := _c("8a5a30", 0.25)
	var parts := [
		_p(_c("6a9a4a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.195, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012),
		_block(_c("5a3a20", 0.2), Vector3(0.24, 0.15, 0.16), Vector3(0, 0.03, -0.01), Basis.IDENTITY, 0.0),
	]
	for k in 5:
		var y := 0.045 + k * 0.03
		var key := logs_a if k % 2 == 0 else log_b
		for side: float in [-1.0, 1.0]:
			parts.append(_p(key, ShapeKit.cylinder(0.016, 0.016, 0.28, 8), Vector3(0, y, -0.01 + side * 0.075), _tilt(Vector3.BACK, PI / 2.0), 0.006))
			parts.append(_p(key, ShapeKit.cylinder(0.016, 0.016, 0.2, 8), Vector3(side * 0.115, y + 0.015, -0.01), _tilt(Vector3.RIGHT, PI / 2.0), 0.006))
	parts.append(_p(_c("4a4a50", 0.3), WorldArenas.roof_maker(0.16, 0.12, [[0.12, 0.1]]), Vector3(0, 0.19, -0.01), Basis.IDENTITY, 0.008))
	parts.append(_p(logs_a, ShapeKit.prism(PackedVector2Array([Vector2(-0.08, 0.0), Vector2(0.0, 0.085), Vector2(0.08, 0.0)]), 0.22, 0.004), Vector3(0, 0.19, -0.01), Basis(Vector3.UP, PI / 2.0), 0.0))
	parts.append(_p(_c("b8301e", 0.3), ShapeKit.box(Vector3(0.04, 0.075, 0.008), 0.003, 0.001), Vector3(-0.04, 0.0675, 0.088), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("1f4a32", 0.3), ShapeKit.box(Vector3(0.05, 0.04, 0.008), 0.003, 0.001), Vector3(0.05, 0.1, 0.088), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("ffd890", 0.0, 1.0), ShapeKit.box(Vector3(0.036, 0.028, 0.006), 0.002, 0.0), Vector3(0.05, 0.1, 0.092), Basis.IDENTITY, 0.0))
	# The stone chimney and a stack of firewood.
	for k in 6:
		parts.append(_block(_c(["8a8a86", "a8a4a0"][k % 2], 0.2), Vector3(0.05, 0.045, 0.05), Vector3(0.155, k * 0.045 + 0.03, -0.03), _tilt(Vector3.UP, k * 0.3), 0.006))
	for k in 6:
		parts.append(_p(_c("8a5a30", 0.3), ShapeKit.cylinder(0.014, 0.014, 0.06, 8), Vector3(-0.15 + (k % 3) * 0.028, 0.045 + (k / 3) * 0.026, 0.06), _tilt(Vector3.RIGHT, PI / 2.0), 0.005))
	var puff := _c("d8d4d0", 0.0, 0.0, 0.75)
	var smoke := []
	for k in 3:
		smoke.append({"at": Vector3(0.155 + 0.006 * (k - 1), 0.3, -0.03), "parts": [_p(puff, ShapeKit.sphere(0.014 - k * 0.002, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)],
			"anim": {"kind": "steam", "speed": 0.45, "amount": 0.12, "phase": k / 3.0}})
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.5), Vector3.ZERO)), "anims": _moved_anims(smoke, Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.5), Vector3.ZERO))}


## Anims moved like _moved moves parts: each anim's pivot goes through `xf`, its parts turn and scale.
static func _moved_anims(anims: Array, xf: Transform3D) -> Array:
	var out: Array = []
	for anim: Dictionary in anims:
		var copy := anim.duplicate()
		copy["at"] = xf * (anim["at"] as Vector3)
		copy["parts"] = _moved(anim["parts"], Transform3D(xf.basis, Vector3.ZERO))
		out.append(copy)
	return out


# --- Canada: decors -------------------------------------------------------------------------------

static func _maple_syrup() -> Dictionary:
	var glass := _c("f0f8ff", 0.9, 0.0, 0.45)
	var amber := _c("c8701e", 0.6, 0.0, 0.92)
	var parts := [DecorLibrary._box(_c("b8301e", 0.3), Vector3(0.36, 0.012, 0.24), Vector3.ZERO, Basis.IDENTITY, 0.006, 0.006)]
	for k in 5:
		parts.append(_p(_c("1d1a1a", 0.2), ShapeKit.box(Vector3(0.36, 0.004, 0.024), 0.001, 0.0), Vector3(0, 0.013, -0.096 + k * 0.048), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("1d1a1a", 0.2), ShapeKit.box(Vector3(0.024, 0.004, 0.24), 0.001, 0.0), Vector3(-0.144 + k * 0.072, 0.013, 0), Basis.IDENTITY, 0.0))
	# A glass jug of syrup with a loop handle and a leaf on its label.
	var jug := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.052, 0.004), Vector2(0.058, 0.06), Vector2(0.03, 0.12), Vector2(0.02, 0.15), Vector2(0.022, 0.17), Vector2(0.0, 0.17)])
	var fill := PackedVector2Array([Vector2(0.0, 0.006), Vector2(0.049, 0.01), Vector2(0.054, 0.06), Vector2(0.03, 0.11), Vector2(0.0, 0.11)])
	var at := Vector3(-0.07, 0.012, -0.02)
	parts.append(_p(amber, ShapeKit.lathe(fill, 18), at, Basis.IDENTITY, 0.0))
	parts.append(_p(glass, ShapeKit.lathe(jug, 18), at, Basis.IDENTITY, 0.008))
	parts.append(_p(glass, ShapeKit.torus(0.014, 0.02, 10, 4), at + Vector3(0.035, 0.125, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	parts.append(_p(_c("b8301e", 0.4), ShapeKit.cylinder(0.024, 0.024, 0.016, 12), at + Vector3(0, 0.178, 0), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("e8d0a0", 0.3), ShapeKit.cylinder(0.06, 0.06, 0.04, 18), at + Vector3(0, 0.05, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("2a6a3a", 0.3), ShapeKit.cylinder(0.0605, 0.0605, 0.006, 18), at + Vector3(0, 0.068, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("f0802a", 0.4), ShapeKit.prism(WorldArenas.maple_leaf_outline(0.05, false), 0.004, 0.001), at + Vector3(0, 0.05, 0.061), Basis.IDENTITY, 0.0))
	# Leaf-shaped maple sugar candies.
	for k in 4:
		var p := Vector3(0.06 + (k % 2) * 0.06, 0.016, -0.05 + (k / 2) * 0.08)
		parts.append(_p(_c("e8a850", 0.4), ShapeKit.prism(WorldArenas.maple_leaf_outline(0.07, false), 0.016, 0.003), p, _tilt(Vector3.RIGHT, -PI / 2.0) * _tilt(Vector3.BACK, k * 0.9), 0.005))
	return {"parts": parts}


static func _nanaimo_bars() -> Dictionary:
	var parts := [
		DecorLibrary._cyl(_c("fbf6ea", 0.5), 0.13, 0.012, Vector3.ZERO, 24, Basis.IDENTITY, 0.008),
		_p(_c("2a6a4a", 0.4), ShapeKit.torus(0.114, 0.124, 28, 4), Vector3(0, 0.012, 0), Basis.from_scale(Vector3(1.0, 0.5, 1.0)), 0.0),
	]
	var spots := [Vector3(-0.045, 0.012, -0.04), Vector3(0.04, 0.012, -0.045), Vector3(-0.04, 0.012, 0.045), Vector3(0.045, 0.012, 0.04), Vector3(0.0, 0.052, 0.0)]
	for k in spots.size():
		var at: Vector3 = spots[k]
		var turn := _tilt(Vector3.UP, 0.3 * k)
		parts.append(_block(_c("4a2a16", 0.3), Vector3(0.07, 0.016, 0.07), at, turn, 0.006))
		parts.append(_block(_c("f6dc80", 0.3), Vector3(0.07, 0.016, 0.07), at + Vector3(0, 0.016, 0), turn, 0.0))
		parts.append(_block(_c("3a2010", 0.7), Vector3(0.07, 0.008, 0.07), at + Vector3(0, 0.032, 0), turn, 0.005))
		for n in 3:
			parts.append(_p(_c("fbf4e6", 0.2), ShapeKit.sphere(0.003, -1.0, 4), at + turn * Vector3(-0.02 + n * 0.02, 0.006, 0.0355), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("c8ccd6", 0.9), ShapeKit.box(Vector3(0.012, 0.004, 0.13), 0.002, 0.0), Vector3(0.15, 0.004, 0.06), _tilt(Vector3.UP, 0.3), 0.004))
	return {"parts": parts}


# --- Caribbean: toppers ---------------------------------------------------------------------------

## A steel pan: a short drum painted in bands, its silver top hammered into note dimples (top at the
## origin's level, centred).
static func _steel_pan_parts(r: float) -> Array:
	var parts := [
		_p(_c("f0604a", 0.6), ShapeKit.cylinder(r, r, r * 0.42, 26), Vector3(0, -r * 0.21, 0)),
		_p(_c("f8c830", 0.6), ShapeKit.cylinder(r * 1.005, r * 1.005, r * 0.1, 26), Vector3(0, -r * 0.3, 0), Basis.IDENTITY, 0.0),
		_p(_c("c8d0dc", 0.95), ShapeKit.cylinder(r * 0.98, r * 0.98, r * 0.06, 26), Vector3(0, 0.0, 0), Basis.IDENTITY, 0.0),
		_p(_c("eef2f8", 0.95), ShapeKit.torus(r * 0.94, r * 1.05, 26, 4), Vector3(0, r * 0.03, 0), Basis.IDENTITY, 0.005),
	]
	for k in 8:
		var ang := TAU * k / 8.0
		parts.append(_p(_c("8a96a8", 0.95), ShapeKit.sphere(r * 0.2, r * 0.06, 10), Vector3(cos(ang) * r * 0.66, r * 0.035, sin(ang) * r * 0.66), Basis.IDENTITY, 0.003))
	for k in 3:
		var ang := TAU * k / 3.0 + 0.5
		parts.append(_p(_c("8a96a8", 0.95), ShapeKit.sphere(r * 0.17, r * 0.06, 10), Vector3(cos(ang) * r * 0.25, r * 0.035, sin(ang) * r * 0.25), Basis.IDENTITY, 0.003))
	return parts


static func _steel_pan() -> Dictionary:
	var steel := _c("2a2630", 0.6)
	var parts := [_plinth("18a8b0", 0.14, 0.04)]
	for k in 3:
		var ang := TAU * k / 3.0 + PI / 2.0
		parts.append(_limb(steel, Vector3(cos(ang) * 0.11, 0.04, sin(ang) * 0.11), Vector3(cos(ang) * 0.06, 0.3, sin(ang) * 0.06), 0.006, 0.006, 6, 0.004))
	parts.append(_p(steel, ShapeKit.torus(0.055, 0.065, 18, 4), Vector3(0, 0.3, 0), Basis.IDENTITY, 0.004))
	var pan := Transform3D(_tilt(Vector3.RIGHT, 0.65), Vector3(0, 0.38, 0.0))
	parts.append_array(_moved(_steel_pan_parts(0.14), pan))
	var anims: Array = []
	for side: float in [-1.0, 1.0]:
		var stick := [
			_limb(_c("e8c890", 0.3), Vector3(0, 0, 0), Vector3(side * 0.03, 0.12, 0.09), 0.004, 0.004, 6, 0.004),
			_p(_c("e8243a", 0.4), ShapeKit.sphere(0.016, -1.0, 8), Vector3(0, 0, 0), Basis.IDENTITY, 0.005),
		]
		anims.append({"at": pan * Vector3(side * 0.05, 0.03, 0.02), "parts": stick, "anim": {"kind": "bob", "amount": 0.025, "speed": 9.0, "phase": 0.0 if side < 0.0 else PI}})
	return {"parts": parts, "anims": anims}


static func _pastel_cottage() -> Dictionary:
	var white := _c("fbfaf6", 0.3)
	var parts := [
		_p(_c("f4e0b0", 0.2), ShapeKit.cylinder(0.2, 0.21, 0.03, 26), Vector3(0, 0.015, 0)),
		_block(_c("d8d0c0", 0.2), Vector3(0.24, 0.03, 0.2), Vector3(-0.02, 0.03, -0.02)),
		_block(_c("f8b0c0", 0.3), Vector3(0.22, 0.15, 0.14), Vector3(-0.02, 0.06, -0.04)),
		_p(_c("d8503a", 0.4), WorldArenas.roof_maker(0.135, 0.13, [[0.02, 0.025], [0.13, 0.08]]), Vector3(-0.02, 0.21, -0.01), Basis.IDENTITY, 0.008),
		_block(_c("c8a070", 0.3), Vector3(0.22, 0.012, 0.06), Vector3(-0.02, 0.06, 0.06), Basis.IDENTITY, 0.004),
		_p(_c("2a8aa0", 0.3), ShapeKit.box(Vector3(0.04, 0.08, 0.006), 0.003, 0.001), Vector3(-0.02, 0.112, 0.032), Basis.IDENTITY, 0.004),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("2a3a48", 0.2), ShapeKit.box(Vector3(0.03, 0.045, 0.006), 0.002, 0.0), Vector3(-0.02 + side * 0.065, 0.13, 0.031), Basis.IDENTITY, 0.0))
		for k in 2:
			parts.append(_p(_c("18a8b0", 0.3), ShapeKit.box(Vector3(0.016, 0.05, 0.005), 0.002, 0.0), Vector3(-0.02 + side * 0.065 + (k - 0.5) * 0.048, 0.13, 0.033), Basis.IDENTITY, 0.003))
	# White porch posts, rail and a scalloped valance.
	for k in 4:
		parts.append(_post(white, 0.005, 0.13, Vector3(-0.12 + k * 0.067, 0.072, 0.085), 6, Basis.IDENTITY, 0.003))
	parts.append(_p(white, ShapeKit.box(Vector3(0.22, 0.006, 0.006), 0.002, 0.0), Vector3(-0.02, 0.1, 0.086), Basis.IDENTITY, 0.003))
	parts.append(_p(white, ShapeKit.box(Vector3(0.23, 0.014, 0.008), 0.002, 0.0), Vector3(-0.02, 0.198, 0.088), Basis.IDENTITY, 0.003))
	for k in 9:
		parts.append(_p(white, ShapeKit.cylinder(0.011, 0.011, 0.006, 10), Vector3(-0.12 + k * 0.025, 0.188, 0.089), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	parts.append(_p(_c("d8503a", 0.4), ShapeKit.box(Vector3(0.24, 0.008, 0.08), 0.003, 0.001), Vector3(-0.02, 0.21, 0.08), _tilt(Vector3.RIGHT, 0.25), 0.005))
	# A little palm beside it.
	var trunk := _c("a8805a", 0.3)
	var prev := Vector3(0.14, 0.03, 0.04)
	for k in 5:
		var at := Vector3(0.14 + k * k * 0.004, 0.03 + (k + 1) * 0.085, 0.04)
		parts.append(_limb(trunk, prev, at, 0.014 - k * 0.0012, 0.016 - k * 0.0012, 8, 0.006))
		prev = at
	var leaf := PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0.025), Vector2(0.1, 0.03), Vector2(0.16, 0.015), Vector2(0.19, 0), Vector2(0.16, -0.015), Vector2(0.1, -0.03), Vector2(0.04, -0.025)])
	var crown: Array = []
	for k in 7:
		var ang := TAU * k / 7.0
		crown.append(_p(_c("3a9a4a" if k % 2 == 0 else "2a8a3a", 0.3), ShapeKit.prism(leaf, 0.006, 0.002), Vector3.ZERO, Basis(Vector3.UP, ang) * _tilt(Vector3.BACK, -0.45) * _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	for k in 3:
		crown.append(_p(_c("6a4a2a", 0.3), ShapeKit.sphere(0.014, -1.0, 8), Vector3(cos(k * 2.1) * 0.018, -0.015, sin(k * 2.1) * 0.018), Basis.IDENTITY, 0.004))
	var turn := Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 1.35), Vector3.ZERO)
	return {"parts": _moved(parts, turn), "anims": [{"at": turn * prev, "parts": _moved(crown, Transform3D(turn.basis, Vector3.ZERO)), "anim": {"kind": "sway", "amount": 0.08, "speed": 1.1}}]}


## A palm for toppers: a gently curving ringed trunk with a crown of drooping fronds and coconuts,
## the crown at the returned end point (parts appended to `parts`).
static func _topper_palm(parts: Array, base: Vector3, h: float, lean: float) -> Vector3:
	var trunk := _c("a8805a", 0.3)
	var prev := base
	for k in 6:
		var t := (k + 1) / 6.0
		var at := base + Vector3(lean * t * t * h, t * h, 0.0)
		parts.append(_limb(trunk, prev, at, 0.013 - k * 0.001, 0.016 - k * 0.001, 8, 0.006))
		parts.append(_p(_c("8a6a48", 0.3), ShapeKit.torus(0.012 - k * 0.001, 0.0165 - k * 0.001, 10, 3), at, Basis.IDENTITY, 0.0))
		prev = at
	var leaf := PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.028), Vector2(0.12, 0.034), Vector2(0.19, 0.016), Vector2(0.22, 0), Vector2(0.19, -0.016), Vector2(0.12, -0.034), Vector2(0.05, -0.028)])
	for k in 8:
		var ang := TAU * k / 8.0 + 0.2
		parts.append(_p(_c("3a9a4a" if k % 2 == 0 else "2a8a3a", 0.3), ShapeKit.prism(leaf, 0.006, 0.002), prev, Basis(Vector3.UP, ang) * _tilt(Vector3.BACK, -0.5) * _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	for k in 3:
		parts.append(_p(_c("6a4a2a", 0.3), ShapeKit.sphere(0.016, -1.0, 8), prev + Vector3(cos(k * 2.1) * 0.02, -0.02, sin(k * 2.1) * 0.02), Basis.IDENTITY, 0.004))
	return prev


static func _palm_hammock() -> Dictionary:
	var parts := [
		_p(_c("4ad0d0", 0.6), ShapeKit.cylinder(0.22, 0.22, 0.02, 28), Vector3(0, 0.01, 0)),
		_p(_c("f4e0b0", 0.25), ShapeKit.lathe(PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.16, 0.025), Vector2(0.0, 0.04)]), 24), Vector3(0, 0.015, 0), Basis.IDENTITY, 0.008),
	]
	var left := _topper_palm(parts, Vector3(-0.11, 0.04, 0.0), 0.5, -0.12)
	var right := _topper_palm(parts, Vector3(0.11, 0.04, 0.0), 0.46, 0.1)
	# The hammock slung between the trunks: a striped sling sagging in the middle, on ropes.
	var a := Vector3(-0.115, 0.26, 0.0)
	var b := Vector3(0.115, 0.25, 0.0)
	var sling: Array = []
	var colours := ["f0604a", "f8c830", "18a8b0", "fbfaf6"]
	for k in 8:
		var t := (k + 0.5) / 8.0
		var at := a.lerp(b, t) + Vector3(0, -0.07 * 4.0 * t * (1.0 - t), 0) - a.lerp(b, 0.5)
		var slope := atan2(-0.07 * 4.0 * (1.0 - 2.0 * t), 0.23)
		sling.append(_p(_c(colours[k % colours.size()], 0.3), ShapeKit.box(Vector3(0.032, 0.006, 0.07), 0.002, 0.0), at, _tilt(Vector3.BACK, slope), 0.004))
	for side: float in [-1.0, 1.0]:
		sling.append(_limb(_c("e8d8b0", 0.2), Vector3(side * 0.115, 0.0, 0.0), Vector3(side * 0.13, 0.0, 0.0), 0.0025, 0.0025, 4, 0.0))
	parts.append(_p(_c("6a4a2a", 0.3), ShapeKit.sphere(0.02, 0.016, 8), Vector3(0.06, 0.05, 0.1), Basis.IDENTITY, 0.005))
	parts.append(_p(_c("f0604a", 0.4), ShapeKit.sphere(0.012, 0.008, 8), Vector3(-0.08, 0.05, 0.11), Basis.IDENTITY, 0.004))
	var turn := Transform3D(Basis(Vector3.UP, -0.25) * Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO)
	return {"parts": _moved(parts, turn), "anims": [{"at": turn * a.lerp(b, 0.5), "parts": _moved(sling, Transform3D(turn.basis, Vector3.ZERO)), "anim": {"kind": "nod", "amount": 0.25, "speed": 1.2}}]}


# --- Caribbean: decors ----------------------------------------------------------------------------

static func _coconut_water() -> Dictionary:
	var parts := [
		_p(_c("5a9a3a", 0.4), ShapeKit.sphere(0.07, 0.12, 18), Vector3(-0.04, 0.06, 0.0), Basis.IDENTITY, 0.008),
		_p(_c("fbf6e6", 0.3), ShapeKit.cylinder(0.037, 0.037, 0.008, 16), Vector3(-0.04, 0.112, 0.0), Basis.IDENTITY, 0.004),
		_p(_c("e8f0d8", 0.6, 0.0, 0.85), ShapeKit.cylinder(0.028, 0.028, 0.004, 16), Vector3(-0.04, 0.117, 0.0), Basis.IDENTITY, 0.0),
		_limb(_c("ff6aa0", 0.4), Vector3(-0.04, 0.1, 0.0), Vector3(-0.01, 0.22, 0.02), 0.0045, 0.0045, 6, 0.004),
		_limb(_c("e8d8b0", 0.3), Vector3(-0.06, 0.1, 0.0), Vector3(-0.1, 0.2, -0.02), 0.002, 0.002, 4, 0.0),
		_p(_c("f8c830", 0.3), ShapeKit.cone(0.05, 0.022, 12), Vector3(-0.1, 0.21, -0.02), _tilt(Vector3.BACK, 0.4), 0.005),
		_p(_c("f0604a", 0.3), ShapeKit.cone(0.052, 0.01, 12), Vector3(-0.1, 0.2, -0.02), _tilt(Vector3.BACK, 0.4), 0.0),
	]
	# A brown coconut cracked in half, white inside.
	for k in 2:
		var at := Vector3(0.07 + k * 0.06, 0.0, 0.05 - k * 0.09)
		var tilt := _tilt(Vector3(1, 0, 1), 0.25 * (k * 2 - 1))
		parts.append(_p(_c("6a4a2a", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.004), Vector2(0.046, 0.03), Vector2(0.0, 0.03)]), 16), at, tilt, 0.008))
		parts.append(_p(_c("fbf8f0", 0.3), ShapeKit.cylinder(0.04, 0.04, 0.004, 16), at + tilt * Vector3(0, 0.031, 0), tilt, 0.0))
	return {"parts": parts}


static func _tropical_fruit() -> Dictionary:
	var parts := [_p(_c("c8a070", 0.4), ShapeKit.cylinder(0.15, 0.14, 0.016, 26), Vector3(0, 0.008, 0), Basis.from_scale(Vector3(1.25, 1.0, 0.9)), 0.008)]
	# A pineapple with its spiky crown.
	parts.append(_p(_c("e8a830", 0.3), ShapeKit.sphere(0.042, 0.11, 14), Vector3(-0.1, 0.07, -0.02), Basis.IDENTITY, 0.007))
	for k in 12:
		var ang := TAU * k / 6.0 + (k / 6) * 0.5
		parts.append(_p(_c("a8701e", 0.3), ShapeKit.sphere(0.006, -1.0, 4), Vector3(-0.1 + cos(ang) * 0.04, 0.05 + (k / 6) * 0.04, -0.02 + sin(ang) * 0.04), Basis.IDENTITY, 0.0))
	for k in 6:
		var ang := TAU * k / 6.0
		parts.append(_p(_c("3a8a3a", 0.3), ShapeKit.cone(0.012, 0.06, 6), Vector3(-0.1 + cos(ang) * 0.01, 0.15, -0.02 + sin(ang) * 0.01), _tilt(Vector3(-sin(ang), 0, cos(ang)), 0.35), 0.004))
	# A mango cut like a hedgehog, a papaya half with its seeds, bananas and star fruit slices.
	parts.append(_p(_c("f8902a", 0.3), ShapeKit.sphere(0.04, 0.04, 12), Vector3(0.0, 0.03, 0.05), Basis.from_scale(Vector3(1.0, 1.0, 1.3)), 0.006))
	for k in 9:
		parts.append(_block(_c("ffb040", 0.3), Vector3(0.016, 0.016, 0.016), Vector3(-0.016 + (k % 3) * 0.016, 0.045, 0.034 + (k / 3) * 0.016), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("f86a3a", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.004), Vector2(0.038, 0.025), Vector2(0.0, 0.025)]), 16), Vector3(0.08, 0.016, 0.0), Basis.from_scale(Vector3(1.0, 1.0, 1.6)), 0.006))
	parts.append(_p(_c("f8a060", 0.3), ShapeKit.cylinder(0.034, 0.034, 0.004, 16), Vector3(0.08, 0.041, 0.0), Basis.from_scale(Vector3(1.0, 1.0, 1.6)), 0.0))
	for k in 7:
		parts.append(_p(_c("1d1a22", 0.5), ShapeKit.sphere(0.0055, -1.0, 6), Vector3(0.08 + (k % 2 - 0.5) * 0.008, 0.044, -0.02 + k * 0.0065), Basis.IDENTITY, 0.0))
	for k in 3:
		parts.append(_p(_c("f8d040", 0.3), ShapeKit.capsule(0.012, 0.11, 10), Vector3(0.0, 0.03 + k * 0.006, -0.08 + k * 0.022), _tilt(Vector3.BACK, PI / 2.0) * _tilt(Vector3.UP, 0.3 + k * 0.1), 0.006))
	for k in 2:
		parts.append(_p(_c("f8e060", 0.3), ShapeKit.prism(PackedVector2Array(FxSprites.star_points(Vector2.ZERO, 0.026, 0.55, 5)), 0.008, 0.002), Vector3(0.13 + k * 0.03, 0.02, 0.07 - k * 0.03), _tilt(Vector3.RIGHT, -PI / 2.0), 0.004))
	return {"parts": parts}


# --- Australia: toppers ---------------------------------------------------------------------------

static func _kangaroo() -> Dictionary:
	var fur := _c("b87a52", 0.25)
	var belly := _c("f0dcc0", 0.25)
	var parts := [_p(_c("c8643a", 0.2), ShapeKit.cylinder(0.17, 0.18, 0.03, 24), Vector3(0, 0.015, 0))]
	for k in 4:
		var ang := TAU * k / 4.0 + 0.4
		parts.append(_p(_c("c8b860", 0.2), ShapeKit.cone(0.02, 0.05, 5), Vector3(cos(ang) * 0.14, 0.055, sin(ang) * 0.13), _tilt(Vector3(sin(ang), 0, -cos(ang)), 0.4), 0.004))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(fur, ShapeKit.capsule(0.02, 0.13, 8), Vector3(0.04, 0.045, side * 0.04), _tilt(Vector3.BACK, PI / 2.0), 0.008))
	parts.append(_p(fur, ShapeKit.sphere(0.075, 0.1, 14), Vector3(-0.01, 0.12, 0)))
	parts.append(_limb(fur, Vector3(0.0, 0.14, 0), Vector3(0.04, 0.32, 0), 0.07, 0.05, 12, 0.014))
	parts.append(_p(belly, ShapeKit.sphere(0.05, 0.12, 12), Vector3(0.045, 0.22, 0), Basis.IDENTITY, 0.008))
	parts.append(_limb(fur, Vector3(-0.06, 0.08, 0), Vector3(-0.2, 0.035, 0), 0.03, 0.012, 8, 0.01))
	parts.append(_limb(fur, Vector3(-0.2, 0.035, 0), Vector3(-0.26, 0.03, 0), 0.012, 0.006, 6, 0.006))
	for side: float in [-1.0, 1.0]:
		parts.append(_limb(fur, Vector3(0.06, 0.29, side * 0.035), Vector3(0.09, 0.24, side * 0.03), 0.01, 0.008, 6, 0.006))
	# A joey peeking out of the pouch.
	parts.append(_p(fur, ShapeKit.sphere(0.022, 0.026, 10), Vector3(0.085, 0.215, 0), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 4), Vector3(0.105, 0.222, 0.008), Basis.IDENTITY, 0.0))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(fur, ShapeKit.capsule(0.006, 0.026, 6), Vector3(0.08, 0.24, side * 0.01), _tilt(Vector3.RIGHT, side * 0.3), 0.004))
	var head := [
		_p(fur, ShapeKit.sphere(0.04, 0.05, 12), Vector3.ZERO, Basis.IDENTITY, 0.008),
		_p(fur, ShapeKit.capsule(0.022, 0.07, 10), Vector3(0.04, -0.008, 0), _tilt(Vector3.BACK, PI / 2.0 + 0.15), 0.006),
		_p(_c("2a1e1a", 0.3), ShapeKit.sphere(0.009, 0.007, 6), Vector3(0.075, -0.004, 0), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.007, -1.0, 6), Vector3(0.022, 0.012, 0.026), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.007, -1.0, 6), Vector3(0.022, 0.012, -0.026), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		head.append(_p(fur, ShapeKit.sphere(0.016, 0.06, 8), Vector3(-0.01, 0.05, side * 0.022), _tilt(Vector3.RIGHT, side * -0.25), 0.005))
		head.append(_p(belly, ShapeKit.sphere(0.009, 0.04, 6), Vector3(-0.004, 0.05, side * 0.022), _tilt(Vector3.RIGHT, side * -0.25), 0.0))
	var face := Transform3D(Basis(Vector3.UP, -0.75) * Basis.from_scale(Vector3.ONE * 1.3), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": [
		{"at": face * Vector3(0.05, 0.37, 0), "parts": _moved(head, Transform3D(face.basis, Vector3.ZERO)), "anim": {"kind": "turn", "amount": 0.3, "speed": 1.0}},
	]}


static func _koala() -> Dictionary:
	var bark := _c("e8e0d0", 0.25)
	var grey := _c("85858f", 0.2)
	var parts := [
		_p(_c("c8643a", 0.2), ShapeKit.cylinder(0.15, 0.16, 0.03, 24), Vector3(0, 0.015, 0)),
		_limb(bark, Vector3(0.0, 0.03, 0), Vector3(0.01, 0.5, 0), 0.046, 0.036, 10, 0.01),
		_limb(bark, Vector3(0.01, 0.4, 0), Vector3(0.1, 0.52, 0.02), 0.018, 0.013, 8, 0.006),
	]
	# The koala hugging the trunk, big enough to read across the table: a round grey body, fluffy
	# white ears and a big dark nose.
	var hug := Vector3(0.03, 0.27, 0.02)
	var grow := 1.45
	var bear := [_p(grey, ShapeKit.sphere(0.065, 0.11, 14), Vector3(0.045, 0.27, 0.02)),
		_p(_c("f4f0ea", 0.2), ShapeKit.sphere(0.04, 0.07, 10), Vector3(0.075, 0.26, 0.02), Basis.IDENTITY, 0.006)]
	for side: float in [-1.0, 1.0]:
		bear.append(_limb(grey, Vector3(0.05, 0.31, side * 0.04), Vector3(0.0, 0.33, side * 0.05), 0.016, 0.014, 8, 0.006))
		bear.append(_limb(grey, Vector3(0.05, 0.22, side * 0.045), Vector3(0.0, 0.2, side * 0.05), 0.016, 0.014, 8, 0.006))
	parts.append_array(_moved(bear, Transform3D(Basis.from_scale(Vector3.ONE * grow), hug * (1.0 - grow))))
	var head := [
		_p(grey, ShapeKit.sphere(0.05, 0.046, 14), Vector3.ZERO),
		_p(_c("2a2428", 0.5), ShapeKit.sphere(0.016, 0.026, 8), Vector3(0.048, -0.004, 0), Basis.IDENTITY, 0.004),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.006, -1.0, 6), Vector3(0.04, 0.014, 0.024), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.006, -1.0, 6), Vector3(0.04, 0.014, -0.024), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		head.append(_p(grey, ShapeKit.sphere(0.032, 0.032, 10), Vector3(-0.005, 0.03, side * 0.052), Basis.IDENTITY, 0.006))
		head.append(_p(_c("f4f0ea", 0.2), ShapeKit.sphere(0.022, 0.022, 8), Vector3(0.006, 0.03, side * 0.052), Basis.IDENTITY, 0.0))
	# Gum leaves on the branch tips, swaying.
	var crown: Array = []
	for k in 9:
		var ang := TAU * k / 9.0
		crown.append(_p(_c(["5f9a5a", "79b06e", "4f8a52"][k % 3], 0.2), ShapeKit.sphere(0.014, 0.07, 6), Vector3(cos(ang) * 0.06, 0.02 + (k % 3) * 0.02, sin(ang) * 0.06), _tilt(Vector3(-sin(ang), 0, cos(ang)), 1.0), 0.004))
	crown.append(_p(_c("5f9a5a", 0.2), ShapeKit.sphere(0.085, 0.06, 10), Vector3(0, 0.04, 0), Basis.IDENTITY, 0.008))
	var face := Transform3D(Basis(Vector3.UP, -0.8), Vector3.ZERO)
	var head_at := hug + (Vector3(0.05, 0.36, 0.02) - hug) * grow
	return {"parts": _moved(parts, face), "anims": [
		{"at": face * head_at, "parts": _moved(head, Transform3D(face.basis * Basis.from_scale(Vector3.ONE * grow), Vector3.ZERO)), "anim": {"kind": "turn", "amount": 0.2, "speed": 0.6}},
		{"at": face * Vector3(0.01, 0.52, 0), "parts": _moved(crown, Transform3D(face.basis, Vector3.ZERO)), "anim": {"kind": "sway", "amount": 0.08, "speed": 1.0}},
		{"at": face * Vector3(0.1, 0.53, 0.02), "parts": _moved(crown, Transform3D(face.basis * Basis.from_scale(Vector3.ONE * 0.8), Vector3.ZERO)), "anim": {"kind": "sway", "amount": 0.1, "speed": 1.2, "phase": 1.0}},
	]}


static func _queenslander() -> Dictionary:
	var white := _c("fbfaf6", 0.3)
	var parts := [_p(_c("c8643a", 0.2), ShapeKit.cylinder(0.2, 0.21, 0.03, 26), Vector3(0, 0.015, 0))]
	for k in 4:
		for side: float in [-1.0, 1.0]:
			parts.append(_post(_c("6a5040", 0.3), 0.007, 0.07, Vector3(-0.1 + k * 0.067, 0.03, side * 0.06), 6, Basis.IDENTITY, 0.004))
	parts.append(_block(_c("f4ead8", 0.3), Vector3(0.24, 0.12, 0.13), Vector3(0, 0.1, -0.02)))
	parts.append(_p(_c("a8b0b4", 0.6), WorldArenas.roof_maker(0.15, 0.13, [[0.03, 0.03], [0.13, 0.08]]), Vector3(0, 0.22, 0.0), Basis.IDENTITY, 0.008))
	parts.append(_block(_c("a8805a", 0.3), Vector3(0.24, 0.01, 0.06), Vector3(0, 0.1, 0.075), Basis.IDENTITY, 0.004))
	for k in 5:
		parts.append(_post(white, 0.004, 0.12, Vector3(-0.115 + k * 0.0575, 0.11, 0.1), 6, Basis.IDENTITY, 0.003))
	parts.append(_p(white, ShapeKit.box(Vector3(0.24, 0.006, 0.006), 0.002, 0.0), Vector3(0, 0.15, 0.1), Basis.IDENTITY, 0.003))
	for k in 12:
		parts.append(_post(white, 0.0025, 0.04, Vector3(-0.115 + k * 0.021, 0.11, 0.1), 4, Basis.IDENTITY, 0.0))
	parts.append(_p(_c("3a7a5a", 0.3), ShapeKit.box(Vector3(0.035, 0.07, 0.006), 0.003, 0.0), Vector3(0, 0.145, 0.047), Basis.IDENTITY, 0.004))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("2a3038", 0.2), ShapeKit.box(Vector3(0.04, 0.045, 0.006), 0.003, 0.0), Vector3(side * 0.07, 0.16, 0.047), Basis.IDENTITY, 0.0))
		for k in 3:
			parts.append(_p(white, ShapeKit.box(Vector3(0.042, 0.004, 0.008), 0.001, 0.0), Vector3(side * 0.07, 0.145 + k * 0.014, 0.049), Basis.IDENTITY, 0.0))
	for k in 3:
		parts.append(_block(_c("a8805a", 0.3), Vector3(0.05, 0.01, 0.022), Vector3(0, 0.03 + k * 0.025, 0.12 + (2 - k) * 0.02), Basis.IDENTITY, 0.004))
	# A corrugated water tank on a stand beside it.
	for k in 3:
		var ang := TAU * k / 3.0
		parts.append(_post(_c("6a5040", 0.3), 0.005, 0.07, Vector3(0.17 + cos(ang) * 0.025, 0.03, -0.08 + sin(ang) * 0.025), 6, Basis.IDENTITY, 0.004))
	parts.append(_p(_c("a8b0b4", 0.6), ShapeKit.cylinder(0.04, 0.04, 0.09, 18), Vector3(0.17, 0.145, -0.08)))
	for k in 4:
		parts.append(_p(_c("8a9094", 0.6), ShapeKit.torus(0.039, 0.043, 18, 3), Vector3(0.17, 0.11 + k * 0.022, -0.08), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("a8b0b4", 0.6), ShapeKit.cone(0.044, 0.025, 18), Vector3(0.17, 0.2, -0.08), Basis.IDENTITY, 0.006))
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.45), Vector3.ZERO))}


# --- Australia: decors ----------------------------------------------------------------------------

static func _lamingtons() -> Dictionary:
	var choc := _c("5a3220", 0.3)
	var coco := _c("fbf8f0", 0.2)
	var parts := [DecorLibrary._cyl(_c("fbf6ea", 0.5), 0.12, 0.012, Vector3.ZERO, 24, Basis.IDENTITY, 0.008),
		_p(_c("3a7a5a", 0.4), ShapeKit.torus(0.104, 0.114, 28, 4), Vector3(0, 0.012, 0), Basis.from_scale(Vector3(1.0, 0.5, 1.0)), 0.0)]
	var spots := [Vector3(-0.04, 0.012, -0.04), Vector3(0.04, 0.012, -0.035), Vector3(-0.035, 0.012, 0.04), Vector3(0.0, 0.058, 0.0)]
	for k in spots.size():
		var at: Vector3 = spots[k]
		var turn := _tilt(Vector3.UP, 0.25 * k)
		parts.append(_p(choc, ShapeKit.box(Vector3(0.05, 0.044, 0.05), 0.012, 0.006), at + turn * Vector3(0, 0.022, 0), turn, 0.006))
		for n in 26:
			var p := Vector3((_bit_hash(k, n) - 0.5) * 0.044, 0.044 + (n % 3) * 0.0015, (_bit_hash(n, k + 3) - 0.5) * 0.044)
			parts.append(_p(coco, ShapeKit.box(Vector3(0.006, 0.0025, 0.003), 0.001, 0.0), at + turn * p, turn * _tilt(Vector3.UP, n * 0.7), 0.0))
		for n in 16:
			var side := n % 4
			var sx: float = [0.026, -0.026, 0.0, 0.0][side]
			var sz: float = [0.0, 0.0, 0.026, -0.026][side]
			var slide := (_bit_hash(n, k) - 0.5) * 0.04
			var p := turn * Vector3(sx + (slide if sx == 0.0 else 0.0), 0.008 + (n / 4) * 0.01, sz + (slide if sz == 0.0 else 0.0))
			parts.append(_p(coco, ShapeKit.box(Vector3(0.005, 0.004, 0.005), 0.001, 0.0), at + p, _tilt(Vector3.UP, n), 0.0))
	# One cut open: sponge with a line of jam.
	var cut := Vector3(0.05, 0.012, 0.045)
	parts.append(_block(choc, Vector3(0.05, 0.046, 0.026), cut, _tilt(Vector3.UP, -0.4), 0.006))
	parts.append(_p(_c("f6dc90", 0.2), ShapeKit.box(Vector3(0.042, 0.038, 0.004), 0.003, 0.0), cut + _tilt(Vector3.UP, -0.4) * Vector3(0, 0.023, 0.0135), _tilt(Vector3.UP, -0.4), 0.0))
	parts.append(_p(_c("c8203a", 0.3), ShapeKit.box(Vector3(0.042, 0.005, 0.005), 0.001, 0.0), cut + _tilt(Vector3.UP, -0.4) * Vector3(0, 0.023, 0.0145), _tilt(Vector3.UP, -0.4), 0.0))
	return {"parts": parts}


## A cheap repeatable hash for scattering little bits (0..1).
static func _bit_hash(a: int, b: int) -> float:
	return LookPatterns._h(a + 101, b + 37)


static func _pavlova() -> Dictionary:
	var parts := [DecorLibrary._cyl(_c("8ac8d8", 0.5), 0.13, 0.014, Vector3.ZERO, 26, Basis.IDENTITY, 0.008)]
	var meringue := _c("fbf6ee", 0.2)
	parts.append(_p(meringue, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.095, 0.0), Vector2(0.105, 0.03), Vector2(0.1, 0.055), Vector2(0.0, 0.055)]), 24), Vector3(0, 0.014, 0), Basis.IDENTITY, 0.008))
	for k in 14:
		var ang := TAU * k / 14.0
		parts.append(_p(meringue, ShapeKit.sphere(0.018, 0.022, 8), Vector3(cos(ang) * 0.094, 0.068, sin(ang) * 0.094), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("fffaf0", 0.2), ShapeKit.sphere(0.085, 0.03, 18), Vector3(0, 0.072, 0), Basis.IDENTITY, 0.0))
	# Strawberries, kiwi slices and passionfruit on the cream.
	for k in 5:
		var ang := TAU * k / 5.0
		parts.append(_p(_c("e8243a", 0.5), ShapeKit.sphere(0.016, 0.022, 10), Vector3(cos(ang) * 0.055, 0.092, sin(ang) * 0.055), Basis.IDENTITY, 0.005))
		parts.append(_p(_c("3a8a3a", 0.3), ShapeKit.cone(0.008, 0.008, 5), Vector3(cos(ang) * 0.055, 0.106, sin(ang) * 0.055), Basis.IDENTITY, 0.0))
	for k in 4:
		var ang := TAU * k / 4.0 + 0.6
		var at := Vector3(cos(ang) * 0.03, 0.09, sin(ang) * 0.03)
		var tilt := _tilt(Vector3(sin(ang), 0, -cos(ang)), 0.25)
		parts.append(_p(_c("6ab83a", 0.3), ShapeKit.cylinder(0.018, 0.018, 0.005, 14), at, tilt, 0.003))
		parts.append(_p(_c("f0f4c8", 0.2), ShapeKit.cylinder(0.006, 0.006, 0.006, 8), at, tilt, 0.0))
	for k in 6:
		parts.append(_p(_c("f8b020", 0.5, 0.0, 0.9), ShapeKit.sphere(0.008, 0.004, 6), Vector3((k % 3 - 1) * 0.02, 0.1, (k / 3 - 0.5) * 0.02), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("1d1a22", 0.3), ShapeKit.sphere(0.0025, -1.0, 4), Vector3((k % 3 - 1) * 0.02 + 0.003, 0.103, (k / 3 - 0.5) * 0.02), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("4a9a3a", 0.3), ShapeKit.sphere(0.01, 0.003, 6), Vector3(0.0, 0.104, 0.0), _tilt(Vector3.UP, 0.4) * Basis.from_scale(Vector3(1.6, 1.0, 1.0)), 0.0))
	return {"parts": parts}


# --- New Zealand: toppers -------------------------------------------------------------------------

## A fern frond (outline along +x), a slim leaf with a toothed edge.
static func _fern_frond_outline(l: float) -> PackedVector2Array:
	var top: Array = []
	var bottom: Array = []
	for k in 17:
		var t := k / 16.0
		var w := l * 0.15 * sin(t * PI) * (1.0 - t * 0.35)
		var cut := 1.0 if k % 2 == 0 else 0.35
		top.append(Vector2(t * l + (0.02 * l if k % 2 == 0 else 0.0), w * cut))
		bottom.append(Vector2(t * l + (0.02 * l if k % 2 == 0 else 0.0), -w * cut))
	var out := PackedVector2Array(top)
	bottom.reverse()
	out.append_array(PackedVector2Array(bottom.slice(1, bottom.size() - 1)))
	return out


static func _kiwi_bird() -> Dictionary:
	var feather := _c("8a6a4a", 0.2)
	var parts := [
		_p(_c("5a9a3a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.18, 0.0), Vector2(0.175, 0.025), Vector2(0.0, 0.035)]), 24), Vector3.ZERO, Basis.IDENTITY, 0.012),
		_p(_c("6a5a4a", 0.2), ShapeKit.capsule(0.03, 0.2, 10), Vector3(-0.07, 0.05, -0.1), _tilt(Vector3.BACK, PI / 2.0) * _tilt(Vector3.UP, 0.3), 0.008),
	]
	# Fern fronds arching up behind, and a fallen crimson blossom.
	for k in 4:
		var yaw := -0.9 + k * 0.6
		parts.append(_p(_c("4a9a3a" if k % 2 == 0 else "5aaa44", 0.2), ShapeKit.prism(_fern_frond_outline(0.36), 0.006, 0.001), Vector3(-0.06, 0.035, -0.08),
			Basis(Vector3.UP, PI / 2.0 + yaw) * _tilt(Vector3.BACK, 1.05 - (k % 2) * 0.2) * _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	for k in 8:
		var ang := TAU * k / 8.0
		parts.append(_limb(_c("d81e2e", 0.3), Vector3(0.12, 0.036, 0.08), Vector3(0.12 + cos(ang) * 0.025, 0.04, 0.08 + sin(ang) * 0.025), 0.003, 0.003, 4, 0.0))
	parts.append(_p(_c("f0c040", 0.3), ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.12, 0.04, 0.08), Basis.IDENTITY, 0.0))
	# The kiwi: a round brown body, stout legs and a long thin beak.
	parts.append(_p(feather, ShapeKit.sphere(0.12, 0.17, 18), Vector3(0.0, 0.16, 0.0), Basis.from_scale(Vector3(1.25, 1.0, 1.0))))
	for k in 10:
		var ang := TAU * k / 10.0
		parts.append(_p(_c("7a5a3a", 0.2), ShapeKit.sphere(0.03, 0.014, 6), Vector3(cos(ang) * 0.12, 0.17 + sin(k * 1.7) * 0.05, sin(ang) * 0.1), Basis(Quaternion(Vector3.UP, Vector3(cos(ang), 0.3, sin(ang)).normalized())), 0.0))
	for side: float in [-1.0, 1.0]:
		parts.append(_limb(_c("c8a070", 0.3), Vector3(0.02, 0.09, side * 0.04), Vector3(0.03, 0.04, side * 0.045), 0.012, 0.01, 6, 0.006))
		for t in 3:
			parts.append(_limb(_c("c8a070", 0.3), Vector3(0.03, 0.04, side * 0.045), Vector3(0.03 + 0.03 * cos((t - 1) * 0.6), 0.036, side * 0.045 + 0.03 * sin((t - 1) * 0.6)), 0.005, 0.004, 4, 0.004))
	var head := [
		_p(feather, ShapeKit.sphere(0.055, 0.06, 12), Vector3.ZERO),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.03, 0.015, 0.035), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.03, 0.015, -0.035), Basis.IDENTITY, 0.0),
		_limb(_c("e8d0a0", 0.3), Vector3(0.045, -0.01, 0), Vector3(0.12, -0.045, 0), 0.01, 0.007, 6, 0.005),
		_limb(_c("e8d0a0", 0.3), Vector3(0.12, -0.045, 0), Vector3(0.17, -0.09, 0), 0.007, 0.004, 6, 0.004),
	]
	var face := Transform3D(Basis(Vector3.UP, -0.6) * Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": [
		{"at": face * Vector3(0.13, 0.22, 0), "parts": _moved(head, Transform3D(face.basis, Vector3.ZERO)), "anim": {"kind": "sway", "amount": -0.28, "speed": 1.6}},
	]}


## A feathery fern frond along +x: a curving midrib with pairs of leaflets, `n` pairs, drooping by
## `droop` toward its tip.
static func _pinnate_frond(l: float, n: int, droop: float, color: String) -> Array:
	var parts: Array = []
	var prev := Vector3.ZERO
	for k in n:
		var t := (k + 1.0) / n
		var at := Vector3(t * l, -droop * t * t * l, 0.0)
		parts.append(_limb(_c("3a6a2a", 0.2), prev, at, 0.004, 0.004, 4, 0.0))
		var size := l * 0.16 * (1.0 - t * 0.55)
		for side: float in [-1.0, 1.0]:
			parts.append(_p(_c(color, 0.2), ShapeKit.sphere(size * 0.42, size * 0.1, 6), at + Vector3(-size * 0.15, -size * 0.12, side * size * 0.85),
				Basis(Vector3.UP, side * 0.45) * Basis.from_scale(Vector3(1.0, 1.0, 2.2)), 0.0))
		prev = at
	return parts


static func _tree_fern() -> Dictionary:
	var parts := [
		_p(_c("5a9a3a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.16, 0.0), Vector2(0.155, 0.025), Vector2(0.0, 0.035)]), 24), Vector3.ZERO, Basis.IDENTITY, 0.012),
		_limb(_c("4a3424", 0.2), Vector3(0, 0.03, 0), Vector3(0.01, 0.2, 0), 0.032, 0.036, 10, 0.01),
		_limb(_c("4a3424", 0.2), Vector3(0.01, 0.2, 0), Vector3(0.0, 0.38, 0.01), 0.028, 0.032, 10, 0.01),
	]
	for k in 8:
		var y := 0.06 + k * 0.042
		parts.append(_p(_c("5a4030", 0.2), ShapeKit.torus(0.024, 0.04, 12, 4), Vector3(0.005, y, 0.004), _tilt(Vector3.RIGHT, 0.2 * (k % 2)), 0.0))
	for k in 5:
		var ang := TAU * k / 5.0
		parts.append_array(_moved(_pinnate_frond(0.1, 5, 0.4, "4a9a3a"), Transform3D(Basis(Vector3.UP, -ang) * _tilt(Vector3.BACK, 0.7), Vector3(cos(ang) * 0.03, 0.035, sin(ang) * 0.03))))
	var crown: Array = []
	var inner := _fern_frond_outline(0.17)
	var outer := _fern_frond_outline(0.14)
	for k in 12:
		var yaw := TAU * k / 12.0
		var rise := 0.3 if k % 2 == 0 else 0.1
		var green := "4a9a3a" if k % 2 == 0 else "5aaa44"
		var turn := Basis(Vector3.UP, yaw)
		crown.append(_p(_c(green, 0.2), ShapeKit.prism(inner, 0.005, 0.001), Vector3.ZERO, turn * _tilt(Vector3.BACK, rise) * _tilt(Vector3.RIGHT, PI / 2.0), 0.003))
		var tip := turn * _tilt(Vector3.BACK, rise) * Vector3(0.16, 0.0, 0.0)
		crown.append(_p(_c(green, 0.2), ShapeKit.prism(outer, 0.005, 0.001), tip, turn * _tilt(Vector3.BACK, rise - 0.75) * _tilt(Vector3.RIGHT, PI / 2.0), 0.003))
		crown.append(_limb(_c("a8c870", 0.2), Vector3.ZERO, tip, 0.0025, 0.0025, 4, 0.0))
	crown.append(_p(_c("4a3424", 0.2), ShapeKit.sphere(0.035, 0.03, 10), Vector3(0, 0.005, 0), Basis.IDENTITY, 0.006))
	return {"parts": _moved(parts, Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO)),
		"anims": [{"at": Vector3(0.0, 0.39, 0.01) * 1.25, "parts": _moved(crown, Transform3D(Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO)), "anim": {"kind": "sway", "amount": 0.06, "speed": 1.0}}]}


static func _geyser() -> Dictionary:
	var sinter := _c("f2ece0", 0.2)
	var stain := _c("e8a048", 0.2)
	var parts := [
		_p(_c("8a7a6a", 0.2), ShapeKit.cylinder(0.2, 0.21, 0.03, 26), Vector3(0, 0.015, 0)),
	]
	for k in 4:
		var r := 0.17 - k * 0.035
		parts.append(_p(sinter if k % 2 == 0 else stain, ShapeKit.cylinder(r - 0.015, r, 0.035, 22), Vector3(0, 0.045 + k * 0.035, 0), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("4ac0c8", 0.6), ShapeKit.cylinder(0.05, 0.05, 0.01, 18), Vector3(0.12, 0.035, 0.1), Basis.IDENTITY, 0.0))
	parts.append(_p(sinter, ShapeKit.torus(0.05, 0.062, 18, 4), Vector3(0.12, 0.036, 0.1), Basis.IDENTITY, 0.004))
	for k in 5:
		var ang := TAU * k / 5.0 + 0.4
		parts.append(_p(_c("e8eef0", 0.1, 0.0, 0.75), ShapeKit.sphere(0.035 + (k % 2) * 0.01, 0.04, 10), Vector3(cos(ang) * 0.12, 0.2 + (k % 3) * 0.03, sin(ang) * 0.1), Basis.IDENTITY, 0.0))
	# The jet: a column of blue-white water widening into a bushy plume, droplets arcing down.
	var water := _c("bfe6f4", 0.4, 0.0, 0.9)
	var white := _c("f4fbff", 0.3, 0.0, 0.95)
	var jet: Array = [
		_p(water, ShapeKit.cylinder(0.05, 0.03, 0.3, 14), Vector3(0, 0.15, 0), Basis.IDENTITY, 0.005),
		_p(white, ShapeKit.cylinder(0.03, 0.016, 0.28, 10), Vector3(0.008, 0.14, 0.01), Basis.IDENTITY, 0.0),
	]
	for k in 10:
		var ang := TAU * k / 10.0
		var r := 0.035 + (k % 3) * 0.02
		jet.append(_p(white if k % 2 == 0 else water, ShapeKit.sphere(0.03 - (k % 3) * 0.005, -1.0, 10), Vector3(cos(ang) * r, 0.31 - (k % 3) * 0.02, sin(ang) * r), Basis.IDENTITY, 0.004))
	for k in 12:
		var ang := TAU * k / 12.0 + 0.2
		var fall := 0.04 + (k % 3) * 0.045
		jet.append(_p(water, ShapeKit.sphere(0.009, -1.0, 6), Vector3(cos(ang) * (0.08 + fall * 0.5), 0.3 - fall, sin(ang) * (0.08 + fall * 0.5)), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.16, 0), "parts": jet, "anim": {"kind": "bob", "amount": 0.02, "speed": 3.0}}]}


# --- New Zealand: decors --------------------------------------------------------------------------

static func _hokey_pokey() -> Dictionary:
	var waffle := _c("d8a060", 0.3)
	var cream := _c("fbf2dc", 0.2)
	var parts := [DecorLibrary._box(_c("6a8a9a", 0.3), Vector3(0.36, 0.012, 0.22), Vector3.ZERO, Basis.IDENTITY, 0.006, 0.006)]
	# A wire stand holding two cones of vanilla ice cream studded with honeycomb toffee.
	parts.append(_p(_c("c8ccd6", 0.9), ShapeKit.box(Vector3(0.2, 0.008, 0.07), 0.004, 0.001), Vector3(-0.06, 0.09, 0.0), Basis.IDENTITY, 0.004))
	for x: float in [-0.15, 0.03]:
		parts.append(_post(_c("c8ccd6", 0.9), 0.004, 0.08, Vector3(x, 0.012, 0.0), 6, Basis.IDENTITY, 0.003))
	for k in 2:
		var at := Vector3(-0.11 + k * 0.1, 0.03, 0.0)
		parts.append(_p(waffle, ShapeKit.cone(0.032, 0.13, 14), at + Vector3(0, 0.065, 0), _tilt(Vector3.RIGHT, PI), 0.006))
		parts.append(_p(cream, ShapeKit.sphere(0.04, 0.07, 14), at + Vector3(0, 0.15, 0), Basis.IDENTITY, 0.006))
		for n in 6:
			var ang := TAU * n / 6.0 + k
			parts.append(_p(_c("e8a030", 0.4), ShapeKit.box(Vector3(0.012, 0.01, 0.012), 0.002, 0.001), at + Vector3(cos(ang) * 0.033, 0.15 + (n % 2) * 0.018, sin(ang) * 0.033), _tilt(Vector3.UP, n), 0.0))
	# A slab of honeycomb toffee, broken, golden and full of holes.
	for k in 3:
		var at := Vector3(0.1 + (k % 2) * 0.05, 0.012, -0.03 + k * 0.035)
		parts.append(_block(_c("f0b03a", 0.4), Vector3(0.05, 0.032, 0.04), at, _tilt(Vector3.UP, k * 0.7), 0.006))
		for n in 4:
			parts.append(_p(_c("c8801e", 0.3), ShapeKit.sphere(0.006, 0.003, 6), at + _tilt(Vector3.UP, k * 0.7) * Vector3(-0.015 + (n % 2) * 0.03, 0.033, -0.01 + (n / 2) * 0.02), Basis.IDENTITY, 0.0))
	return {"parts": parts}


static func _green_mussels() -> Dictionary:
	var parts := [
		_p(_c("2a2630", 0.6), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.004), Vector2(0.1, 0.06), Vector2(0.0, 0.06)]), 22), Vector3(-0.03, 0.0, 0.0), Basis.IDENTITY, 0.008),
		_p(_c("e8d8b0", 0.2), ShapeKit.cylinder(0.088, 0.088, 0.006, 22), Vector3(-0.03, 0.062, 0.0), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("2a2630", 0.6), ShapeKit.torus(0.012, 0.02, 10, 3), Vector3(-0.03 + side * 0.105, 0.05, 0.0), _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	# Green-lipped mussels piled in the pot, shells open on golden flesh.
	for k in 9:
		var ang := TAU * k / 9.0 + (k / 9) * 0.5
		var r := 0.03 + (k % 3) * 0.022
		var at := Vector3(-0.03 + cos(ang) * r, 0.072 + (k % 2) * 0.008, sin(ang) * r)
		var turn := Basis(Vector3.UP, ang + 0.6)
		parts.append(_p(_c("2a3a2a", 0.6), ShapeKit.sphere(0.024, 0.012, 10), at, turn * Basis.from_scale(Vector3(1.6, 1.0, 1.0)), 0.004))
		parts.append(_p(_c("5ac04a", 0.5), ShapeKit.torus(0.02, 0.026, 12, 3), at + Vector3(0, 0.004, 0), turn * Basis.from_scale(Vector3(1.6, 0.6, 1.0)), 0.0))
		parts.append(_p(_c("f0b860", 0.3), ShapeKit.sphere(0.014, 0.008, 8), at + Vector3(0, 0.007, 0), turn * Basis.from_scale(Vector3(1.5, 1.0, 1.0)), 0.0))
	# Lemon wedges on the side.
	for k in 2:
		parts.append(_p(_c("f8e050", 0.4), ShapeKit.sphere(0.024, 0.02, 10), Vector3(0.11, 0.01, -0.04 + k * 0.05), _tilt(Vector3.UP, k * 0.8) * Basis.from_scale(Vector3(1.4, 1.0, 0.7)), 0.005))
	return {"parts": parts}


# --- Polynesia: toppers ---------------------------------------------------------------------------

static func _outrigger() -> Dictionary:
	var parts := [
		_p(_c("38d0c8", 0.6), ShapeKit.cylinder(0.24, 0.24, 0.02, 28), Vector3(0, 0.01, 0)),
		_p(_c("e8fcff", 0.3), ShapeKit.torus(0.16, 0.185, 24, 4), Vector3(0, 0.022, 0), Basis.IDENTITY, 0.0),
	]
	var wood := _c("7a5a3a", 0.3)
	var boat: Array = [
		_p(_c("c8402a", 0.4), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.028, 0.004), Vector2(0.034, 0.04), Vector2(0.0, 0.04)]), 12), Vector3.ZERO, Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 5.6)), 0.008),
		_p(_c("e8d8b0", 0.3), ShapeKit.cylinder(0.024, 0.024, 0.004, 12), Vector3(0, 0.041, 0), Basis.from_scale(Vector3(6.0, 1.0, 1.0)), 0.0),
	]
	for side: float in [-1.0, 1.0]:
		boat.append(_p(_c("c8402a", 0.4), ShapeKit.cone(0.018, 0.05, 8), Vector3(side * 0.19, 0.045, 0), _tilt(Vector3.BACK, -side * 0.9), 0.005))
	for x: float in [-0.06, 0.06]:
		boat.append(_p(wood, ShapeKit.box(Vector3(0.012, 0.01, 0.16), 0.003, 0.0), Vector3(x, 0.045, 0.07), Basis.IDENTITY, 0.004))
	boat.append(_p(_c("e8d8b0", 0.3), ShapeKit.capsule(0.012, 0.2, 8), Vector3(0.0, 0.02, 0.14), _tilt(Vector3.BACK, PI / 2.0), 0.005))
	# A crab-claw sail of woven pandanus on a leaning mast.
	boat.append(_limb(wood, Vector3(0.0, 0.04, 0.0), Vector3(-0.02, 0.32, 0.0), 0.005, 0.004, 6, 0.004))
	var sail := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.1), Vector2(0.2, 0.26), Vector2(0.12, 0.18), Vector2(0.06, 0.28), Vector2(0.02, 0.12)])
	boat.append(_p(_c("e8cc90", 0.2), ShapeKit.prism(sail, 0.005, 0.0015), Vector3(-0.08, 0.06, 0.0), _tilt(Vector3.UP, 0.3), 0.004))
	for k in 3:
		boat.append(_limb(_c("b8944a", 0.2), Vector3(-0.08 + 0.02 * k, 0.09 + k * 0.05, 0.004), Vector3(0.0 + 0.04 * k, 0.12 + k * 0.06, 0.004), 0.002, 0.002, 4, 0.0))
	var turn := Transform3D(Basis(Vector3.UP, -0.45) * Basis.from_scale(Vector3.ONE * 1.35), Vector3(0, 0.02, -0.02))
	return {"parts": parts, "anims": [{"at": Vector3.ZERO, "parts": _moved(boat, turn), "anim": {"kind": "rock", "amount": 0.05, "speed": 1.5}}]}


static func _overwater_hut() -> Dictionary:
	var parts := [
		_p(_c("38d0c8", 0.6), ShapeKit.cylinder(0.22, 0.22, 0.02, 28), Vector3(0, 0.01, 0)),
		_p(_c("e8fcff", 0.3), ShapeKit.torus(0.17, 0.195, 24, 4), Vector3(0, 0.022, 0), Basis.IDENTITY, 0.0),
	]
	var pole := _c("7a5a3a", 0.3)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			parts.append(_post(pole, 0.008, 0.15, Vector3(sx * 0.09, 0.02, sz * 0.09), 6, Basis.IDENTITY, 0.004))
	parts.append(_block(_c("b08a5a", 0.3), Vector3(0.24, 0.016, 0.26), Vector3(0, 0.16, 0.02), Basis.IDENTITY, 0.006))
	parts.append(_block(_c("d8b880", 0.3), Vector3(0.17, 0.11, 0.15), Vector3(0, 0.176, -0.02)))
	parts.append(_p(_c("d8a850", 0.25), WorldArenas.roof_maker(0.13, 0.12, [[0.03, 0.04], [0.12, 0.15]]), Vector3(0, 0.285, -0.02), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("b88a3a", 0.25), ShapeKit.cone(0.02, 0.04, 6), Vector3(0, 0.45, -0.02), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("5a3a24", 0.2), ShapeKit.box(Vector3(0.05, 0.075, 0.006), 0.004, 0.0), Vector3(0, 0.215, 0.057), Basis.IDENTITY, 0.0))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("5a3a24", 0.2), ShapeKit.box(Vector3(0.035, 0.03, 0.006), 0.003, 0.0), Vector3(side * 0.055, 0.235, 0.057), Basis.IDENTITY, 0.0))
	for k in 5:
		parts.append(_post(pole, 0.003, 0.035, Vector3(-0.1 + k * 0.05, 0.176, 0.14), 4, Basis.IDENTITY, 0.0))
	parts.append(_p(pole, ShapeKit.box(Vector3(0.22, 0.005, 0.005), 0.001, 0.0), Vector3(0, 0.21, 0.14), Basis.IDENTITY, 0.003))
	# A ladder down to the water and a flower by the door.
	for side: float in [-1.0, 1.0]:
		parts.append(_limb(pole, Vector3(0.1 + side * 0.02, 0.17, 0.15), Vector3(0.11 + side * 0.02, 0.02, 0.19), 0.003, 0.003, 4, 0.003))
	for k in 3:
		parts.append(_limb(pole, Vector3(0.082, 0.05 + k * 0.04, 0.165 + (2 - k) * 0.012), Vector3(0.122, 0.05 + k * 0.04, 0.165 + (2 - k) * 0.012), 0.0025, 0.0025, 4, 0.0))
	parts.append(_p(_c("f8c840", 0.3), ShapeKit.sphere(0.01, -1.0, 6), Vector3(-0.06, 0.18, 0.1), Basis.IDENTITY, 0.0))
	for k in 5:
		var ang := TAU * k / 5.0
		parts.append(_p(_c("fbf6ee", 0.3), ShapeKit.sphere(0.012, 0.005, 6), Vector3(-0.06 + cos(ang) * 0.012, 0.18, 0.1 + sin(ang) * 0.012), Basis.IDENTITY, 0.002))
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, -0.4) * Basis.from_scale(Vector3.ONE * 1.3), Vector3.ZERO))}


static func _ukulele() -> Dictionary:
	var wood := _c("c8843a", 0.5)
	var dark := _c("5a3420", 0.4)
	var parts := [_plinth("38a8b0", 0.13, 0.04)]
	# A little easel stand.
	parts.append(_limb(dark, Vector3(-0.07, 0.04, 0.03), Vector3(0.0, 0.3, -0.03), 0.005, 0.005, 6, 0.004))
	parts.append(_limb(dark, Vector3(0.07, 0.04, 0.03), Vector3(0.0, 0.3, -0.03), 0.005, 0.005, 6, 0.004))
	parts.append(_limb(dark, Vector3(0.0, 0.04, -0.08), Vector3(0.0, 0.28, -0.04), 0.005, 0.005, 6, 0.004))
	parts.append(_p(dark, ShapeKit.box(Vector3(0.14, 0.012, 0.03), 0.004, 0.001), Vector3(0, 0.09, 0.03), Basis.IDENTITY, 0.004))
	# The ukulele: a figure-of-eight body with a sound hole, a long neck and four strings.
	var uke: Array = []
	# Figure-of-eight body: a wide lower bout and a smaller upper one, traced up the right side and
	# back down the left.
	var right: Array = []
	for k in 21:
		var y := lerpf(-0.094, 0.104, k / 20.0)
		var w := 0.0
		if absf(y + 0.03) < 0.064:
			w = sqrt(0.064 * 0.064 - (y + 0.03) * (y + 0.03))
		if absf(y - 0.056) < 0.048:
			w = maxf(w, sqrt(0.048 * 0.048 - (y - 0.056) * (y - 0.056)))
		right.append(Vector2(maxf(w, 0.012), y))
	var body := PackedVector2Array()
	for p: Vector2 in right:
		body.append(p)
	for k in range(right.size() - 1, -1, -1):
		body.append(Vector2(-(right[k] as Vector2).x, (right[k] as Vector2).y))
	uke.append(_p(wood, ShapeKit.prism(body, 0.036, 0.008), Vector3.ZERO, Basis.IDENTITY, 0.006))
	uke.append(_p(_c("2a1810", 0.3), ShapeKit.cylinder(0.018, 0.018, 0.004, 14), Vector3(0, 0.045, 0.019), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	uke.append(_p(_c("e8c890", 0.3), ShapeKit.torus(0.018, 0.023, 14, 3), Vector3(0, 0.045, 0.02), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	uke.append(_p(dark, ShapeKit.box(Vector3(0.022, 0.2, 0.016), 0.004, 0.001), Vector3(0, 0.17, 0.012), Basis.IDENTITY, 0.004))
	uke.append(_p(dark, ShapeKit.box(Vector3(0.034, 0.045, 0.016), 0.008, 0.002), Vector3(0, 0.29, 0.012), Basis.IDENTITY, 0.004))
	uke.append(_p(dark, ShapeKit.box(Vector3(0.04, 0.008, 0.008), 0.002, 0.0), Vector3(0, -0.055, 0.022), Basis.IDENTITY, 0.003))
	for k in 4:
		uke.append(_p(_c("f4f0e6", 0.4), ShapeKit.box(Vector3(0.0018, 0.33, 0.0018), 0.0005, 0.0), Vector3(-0.0075 + k * 0.005, 0.11, 0.024), Basis.IDENTITY, 0.0))
	parts.append_array(_moved(uke, Transform3D(_tilt(Vector3.RIGHT, -0.22) * Basis.from_scale(Vector3.ONE * 1.25), Vector3(0, 0.21, 0.035))))
	# A garland of plumeria hung round the neck, looping down over the body.
	var lei: Array = []
	var colours := ["fbf6ee", "ff9ab0", "f8d040", "fbf6ee", "ff6a8a"]
	for k in 12:
		var ang := TAU * k / 12.0
		var drop := 1.0 - cos(ang)
		var at := Vector3(sin(ang) * 0.06, -drop * 0.065, -0.018 + drop * 0.042)
		lei.append_array(_plumeria_parts(colours[k % colours.size()], at, _tilt(Vector3.RIGHT, PI / 2.0 - 0.3) * Basis(Vector3.UP, k * 1.1), 1.35))
	return {"parts": parts, "anims": [{"at": Vector3(0.0, 0.455, -0.005), "parts": lei, "anim": {"kind": "sway", "amount": 0.08, "speed": 1.2}}]}


# --- Polynesia: decors ----------------------------------------------------------------------------

## A plumeria flower for toys: five petals round a golden heart, facing up along `basis`'s y.
static func _plumeria_parts(colour: String, at: Vector3, basis: Basis, size := 1.0) -> Array:
	var out: Array = []
	for p in 5:
		var pa := TAU * p / 5.0
		var petal := basis * Basis(Vector3.UP, -pa - 0.35) * Basis.from_scale(Vector3(1.5, 1.0, 1.0) * size)
		out.append(_p(_c(colour, 0.3), ShapeKit.sphere(0.012, 0.007, 8), at + basis * Vector3(cos(pa) * 0.012, 0.0, sin(pa) * 0.012) * size, petal, 0.003))
	out.append(_p(_c("f8c840", 0.3), ShapeKit.sphere(0.006 * size, -1.0, 6), at + basis * Vector3(0, 0.003, 0) * size, Basis.IDENTITY, 0.0))
	return out


static func _flower_lei() -> Dictionary:
	# A woven pandanus basket heaped with blossoms, one garland draped over its rim to the ground.
	var weave := _c("d8b878", 0.2)
	var parts := [
		_p(weave, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.09, 0.05), Vector2(0.094, 0.07), Vector2(0.0, 0.07)]), 22), Vector3(-0.04, 0.0, 0.0), Basis.IDENTITY, 0.008),
		_p(_c("b8945a", 0.2), ShapeKit.torus(0.086, 0.1, 22, 4), Vector3(-0.04, 0.07, 0.0), Basis.IDENTITY, 0.004),
	]
	for k in 3:
		parts.append(_p(_c("b8945a", 0.2), ShapeKit.torus(0.08 + k * 0.004, 0.084 + k * 0.004, 22, 3), Vector3(-0.04, 0.018 + k * 0.018, 0.0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("3a8a44", 0.3), ShapeKit.sphere(0.084, 0.03, 16), Vector3(-0.04, 0.074, 0.0), Basis.IDENTITY, 0.0))
	var colours := ["fbf6ee", "ff9ab0", "f8d040", "fbf6ee", "ff6a8a"]
	# The heap of blossoms in the basket.
	for k in 10:
		var ang := TAU * k / 10.0
		parts.append_array(_plumeria_parts(colours[k % colours.size()], Vector3(-0.04 + cos(ang) * 0.064, 0.086, sin(ang) * 0.064), Basis(Vector3.UP, k) * _tilt(Vector3(-sin(ang), 0, cos(ang)), 0.25), 1.25))
	for k in 6:
		var ang := TAU * k / 6.0 + 0.3
		parts.append_array(_plumeria_parts(colours[(k + 3) % colours.size()], Vector3(-0.04 + cos(ang) * 0.034, 0.098, sin(ang) * 0.034), Basis(Vector3.UP, k * 2.0), 1.25))
	parts.append_array(_plumeria_parts("ff9ab0", Vector3(-0.04, 0.106, 0.0), Basis.IDENTITY, 1.25))
	# The garland: a tilted ring of flowers, its far side on the heap, its near side on the ground.
	var tilt := _tilt(Vector3.BACK, -0.42)
	var centre := Vector3(0.08, 0.046, 0.02)
	for k in 15:
		var ang := TAU * k / 15.0
		var at := centre + tilt * Vector3(cos(ang) * 0.1, 0.0, sin(ang) * 0.085)
		at.y = maxf(at.y, 0.014)
		parts.append_array(_plumeria_parts(colours[(k + 2) % colours.size()], at, tilt * Basis(Vector3.UP, k * 1.3), 1.2))
	for k in 5:
		var ang := TAU * k / 5.0 + 0.3
		var at := centre + tilt * Vector3(cos(ang) * 0.106, -0.004, sin(ang) * 0.09)
		at.y = maxf(at.y, 0.008)
		parts.append(_p(_c("3a8a44", 0.3), ShapeKit.sphere(0.012, 0.004, 6), at, tilt * Basis(Vector3.UP, -ang) * Basis.from_scale(Vector3(2.2, 1.0, 1.0)), 0.0))
	return {"parts": parts}


static func _poke_bowl() -> Dictionary:
	var parts := [
		_p(_c("2a6aa8", 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.05, 0.012), Vector2(0.098, 0.05), Vector2(0.106, 0.078), Vector2(0.0, 0.078)]), 26), Vector3(-0.02, 0.0, 0.0), Basis.IDENTITY, 0.008),
		_p(_c("f4f6fa", 0.4), ShapeKit.torus(0.098, 0.108, 26, 4), Vector3(-0.02, 0.076, 0.0), Basis.IDENTITY, 0.0),
		_p(_c("fbfaf4", 0.2), ShapeKit.sphere(0.098, 0.03, 20), Vector3(-0.02, 0.08, 0.0), Basis.IDENTITY, 0.0),
	]
	# Cubes of fish, avocado slices, seaweed salad, edamame and sesame on the rice.
	for k in 8:
		parts.append(_block(_c("e8504a", 0.45), Vector3(0.022, 0.02, 0.022), Vector3(-0.085 + (k % 3) * 0.024, 0.098, -0.03 + (k / 3) * 0.024), _tilt(Vector3.UP, k * 0.5), 0.004))
	for k in 4:
		parts.append(_p(_c("a8d070", 0.3), ShapeKit.sphere(0.022, 0.012, 8), Vector3(0.0 + k * 0.016, 0.098, 0.035 - k * 0.004), Basis(Vector3.UP, 1.2) * Basis.from_scale(Vector3(1.8, 1.0, 0.8)), 0.003))
		parts.append(_p(_c("3a7a2a", 0.3), ShapeKit.sphere(0.022, 0.006, 8), Vector3(0.0 + k * 0.016, 0.092, 0.042 - k * 0.004), Basis(Vector3.UP, 1.2) * Basis.from_scale(Vector3(1.85, 1.0, 0.6)), 0.0))
	for k in 9:
		var ang := k * 0.7
		parts.append(_limb(_c("3aa040", 0.3), Vector3(0.02 + cos(ang) * 0.01, 0.094, -0.045 + sin(ang) * 0.01), Vector3(0.02 + cos(ang) * 0.03, 0.104, -0.045 + sin(ang) * 0.025), 0.004, 0.003, 4, 0.0))
	for k in 6:
		parts.append(_p(_c("7ac04a", 0.3), ShapeKit.sphere(0.011, 0.014, 6), Vector3(-0.07 + (k % 3) * 0.018, 0.098, 0.045 + (k / 3) * 0.016), Basis.IDENTITY, 0.003))
	parts.append(_p(_c("f8a040", 0.4), ShapeKit.box(Vector3(0.02, 0.016, 0.02), 0.004, 0.002), Vector3(0.05, 0.098, -0.01), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("f8a040", 0.4), ShapeKit.box(Vector3(0.02, 0.016, 0.02), 0.004, 0.002), Vector3(0.03, 0.098, 0.005), _tilt(Vector3.UP, 0.5), 0.004))
	for k in 14:
		parts.append(_p(_c("fbf6e0", 0.2), ShapeKit.sphere(0.0025, -1.0, 4), Vector3(-0.08 + _bit_hash(k, 1) * 0.12, 0.096, -0.06 + _bit_hash(k, 2) * 0.12), Basis.IDENTITY, 0.0))
	# Chopsticks on a little rest beside the bowl.
	parts.append(_p(_c("5a3a24", 0.3), ShapeKit.box(Vector3(0.03, 0.014, 0.016), 0.004, 0.001), Vector3(0.12, 0.007, -0.05), Basis.IDENTITY, 0.004))
	for k in 2:
		parts.append(_limb(_c("d8b880", 0.3), Vector3(0.112 + k * 0.014, 0.018, -0.07), Vector3(0.118 + k * 0.008, 0.006, 0.11), 0.0035, 0.0025, 5, 0.003))
	return {"parts": parts}


# --- Morocco: toppers -----------------------------------------------------------------------------

static func _brass_lantern() -> Dictionary:
	var brass := _c("e0b040", 0.85)
	var dark := _c("8a6a24", 0.6)
	var parts := [_p(_c("1f8a6a", 0.6), ShapeKit.cylinder(0.12, 0.13, 0.05, 8), Vector3(0, 0.025, 0)),
		_p(_c("f6ecd8", 0.3), ShapeKit.cylinder(0.131, 0.131, 0.012, 8), Vector3(0, 0.05, 0), Basis.IDENTITY, 0.006)]
	for k in 8:
		var ang := TAU * k / 8.0 + PI / 8.0
		parts.append(_p(_c("f6ecd8", 0.3), ShapeKit.prism(PackedVector2Array(FxSprites.star_points(Vector2.ZERO, 0.016, 0.6, 8)), 0.004, 0.001), Vector3(cos(ang) * 0.123, 0.026, sin(ang) * 0.123), Basis(Vector3.UP, -ang + PI / 2.0), 0.0))
	# Three ball feet, a six-sided tray, coloured glass panes in a brass frame and a pierced dome.
	for k in 3:
		var ang := TAU * k / 3.0
		parts.append(_p(brass, ShapeKit.sphere(0.014, -1.0, 8), Vector3(cos(ang) * 0.06, 0.066, sin(ang) * 0.06), Basis.IDENTITY, 0.004))
	parts.append(_p(brass, ShapeKit.frustum(6, 0.07, 0.085, 0.03), Vector3(0, 0.094, 0), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("ffd890", 0.0, 1.6), ShapeKit.cylinder(0.055, 0.045, 0.2, 12), Vector3(0, 0.21, 0), Basis.IDENTITY, 0.0))
	var panes := ["e8343a", "2aa86a", "f0a830", "2a6ad8", "e8343a", "f0a830"]
	for k in 6:
		var ang := TAU * (k + 0.5) / 6.0
		var out := Vector3(cos(ang), 0, sin(ang))
		var tilt := Basis(Vector3.UP, -ang + PI / 2.0) * _tilt(Vector3.RIGHT, 0.09)
		parts.append(_p(_c(panes[k], 0.2, 1.3), ShapeKit.box(Vector3(0.068, 0.17, 0.006), 0.008, 0.001), Vector3(0, 0.205, 0) + out * 0.078, tilt, 0.0))
	for k in 6:
		var ang := TAU * k / 6.0
		parts.append(_limb(brass, Vector3(cos(ang) * 0.07, 0.11, sin(ang) * 0.07), Vector3(cos(ang) * 0.088, 0.3, sin(ang) * 0.088), 0.006, 0.006, 6, 0.005))
	parts.append(_p(brass, ShapeKit.torus(0.076, 0.092, 6, 4), Vector3(0, 0.205, 0), Basis.IDENTITY, 0.004))
	parts.append(_p(brass, ShapeKit.frustum(6, 0.09, 0.098, 0.022), Vector3(0, 0.31, 0), Basis.IDENTITY, 0.006))
	parts.append(_p(brass, ShapeKit.lathe(PackedVector2Array([Vector2(0.095, 0.0), Vector2(0.098, 0.02), Vector2(0.08, 0.07), Vector2(0.045, 0.12), Vector2(0.018, 0.15), Vector2(0.0, 0.16)]), 18), Vector3(0, 0.32, 0), Basis.IDENTITY, 0.008))
	# The dome's pierced holes, glowing: little stars and dots in rings.
	for ring: Array in [[0.03, 0.097, 10, true], [0.075, 0.079, 8, false], [0.11, 0.054, 6, true]]:
		var y: float = ring[0]
		var r: float = ring[1]
		var count: int = ring[2]
		for k in count:
			var ang := TAU * (k + (0.5 if ring[3] else 0.0)) / count
			var normal := Vector3(cos(ang), 0.55, sin(ang)).normalized()
			var at := Vector3(cos(ang) * r, 0.32 + y, sin(ang) * r)
			if ring[3]:
				parts.append(_p(_c("ffe8a0", 0.0, 1.8), ShapeKit.prism(PackedVector2Array(FxSprites.star_points(Vector2.ZERO, 0.01, 0.5, 6)), 0.003, 0.0), at, Basis.looking_at(normal, Vector3.UP), 0.0))
			else:
				parts.append(_p(_c("ffe8a0", 0.0, 1.8), ShapeKit.sphere(0.006, -1.0, 6), at, Basis.IDENTITY, 0.0))
	parts.append(_p(dark, ShapeKit.sphere(0.02, -1.0, 10), Vector3(0, 0.49, 0), Basis.IDENTITY, 0.005))
	parts.append(_p(brass, ShapeKit.cylinder(0.006, 0.012, 0.05, 8), Vector3(0, 0.52, 0), Basis.IDENTITY, 0.004))
	parts.append(_p(brass, ShapeKit.sphere(0.014, -1.0, 8), Vector3(0, 0.55, 0), Basis.IDENTITY, 0.004))
	parts.append(_p(brass, ShapeKit.torus(0.016, 0.026, 12, 4), Vector3(0, 0.585, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	var glow := [_p(_c("fff0c0", 0.0, 2.0), ShapeKit.sphere(0.03, 0.05, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)]
	return {"parts": _moved(parts, Transform3D(Basis.from_scale(Vector3.ONE * 1.18), Vector3.ZERO)),
		"anims": [{"at": Vector3(0, 0.2, 0) * 1.18, "parts": _moved(glow, Transform3D(Basis.from_scale(Vector3.ONE * 1.18), Vector3.ZERO)), "anim": {"kind": "flicker", "speed": 7.0, "amount": 0.2}}]}


## A goat standing on all fours facing +x (body, legs, a head with horns and a beard).
static func _goat_parts(coat: String, horn: String, size: float) -> Dictionary:
	var fur := _c(coat, 0.2)
	var body := [
		_p(fur, ShapeKit.capsule(0.032, 0.11, 12), Vector3(0, 0.07, 0), _tilt(Vector3.BACK, PI / 2.0), 0.006),
		_p(fur, ShapeKit.capsule(0.014, 0.05, 8), Vector3(0.05, 0.1, 0), _tilt(Vector3.BACK, -0.6), 0.005),
		_p(fur, ShapeKit.cone(0.008, 0.03, 6), Vector3(-0.058, 0.09, 0), _tilt(Vector3.BACK, 0.8), 0.004),
	]
	for k in 4:
		var x := 0.03 if k < 2 else -0.03
		var z := 0.016 if k % 2 == 0 else -0.016
		body.append(_limb(fur, Vector3(x, 0.06, z), Vector3(x + 0.003, 0.0, z), 0.007, 0.006, 6, 0.004))
		body.append(_p(_c("2a2420", 0.3), ShapeKit.sphere(0.007, 0.01, 6), Vector3(x + 0.003, 0.003, z), Basis.IDENTITY, 0.0))
	var head := [
		_p(fur, ShapeKit.capsule(0.017, 0.05, 10), Vector3(0.012, -0.006, 0), _tilt(Vector3.BACK, PI / 2.0 - 0.6), 0.005),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 4), Vector3(0.006, 0.006, 0.014), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 4), Vector3(0.006, 0.006, -0.014), Basis.IDENTITY, 0.0),
		_p(fur, ShapeKit.cone(0.005, 0.02, 5), Vector3(0.026, -0.032, 0), _tilt(Vector3.BACK, PI), 0.003),
	]
	for side: float in [-1.0, 1.0]:
		head.append(_p(fur, ShapeKit.capsule(0.006, 0.026, 6), Vector3(-0.004, 0.006, side * 0.02), _tilt(Vector3.RIGHT, side * 1.2), 0.003))
		head.append(_limb(_c(horn, 0.4), Vector3(-0.004, 0.012, side * 0.008), Vector3(-0.022, 0.034, side * 0.012), 0.004, 0.002, 5, 0.003))
	return {"body": _moved(body, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)),
		"head": _moved(head, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)), "neck": Vector3(0.062, 0.12, 0) * size}


static func _argan_goats() -> Dictionary:
	var bark := _c("6a4a30", 0.25)
	var parts := [_p(_c("d8a870", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.195, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	for k in 4:
		var ang := TAU * k / 4.0 + 0.6
		parts.append(_p(_c("b89870", 0.2), ShapeKit.sphere(0.022, 0.016, 8), Vector3(cos(ang) * 0.15, 0.036, sin(ang) * 0.13), Basis.IDENTITY, 0.004))
	for k in 6:
		parts.append(_p(_c("8a6a2a", 0.3), ShapeKit.sphere(0.008, 0.011, 6), Vector3(0.05 + _bit_hash(k, 1) * 0.1, 0.037, -0.08 + _bit_hash(k, 4) * 0.16), Basis.IDENTITY, 0.002))
	# A short gnarled trunk forking into low spreading boughs under flat dark-green crowns.
	parts.append(_limb(bark, Vector3(0.0, 0.03, 0.0), Vector3(0.01, 0.2, 0.0), 0.036, 0.03, 9, 0.008))
	var tips := [Vector3(-0.13, 0.32, 0.04), Vector3(0.13, 0.33, -0.03), Vector3(0.0, 0.36, -0.1), Vector3(0.02, 0.3, 0.11)]
	for tip: Vector3 in tips:
		var mid := Vector3(0.01, 0.2, 0.0).lerp(tip, 0.5) + Vector3(0, 0.03, 0)
		parts.append(_limb(bark, Vector3(0.01, 0.2, 0.0), mid, 0.024, 0.018, 7, 0.006))
		parts.append(_limb(bark, mid, tip, 0.018, 0.011, 7, 0.005))
	var greens := ["3a6a34", "4a7a3a", "2f5a2c"]
	var pads := [[Vector3(-0.13, 0.33, 0.04), 0.1], [Vector3(0.13, 0.34, -0.03), 0.1], [Vector3(0.0, 0.37, -0.1), 0.09], [Vector3(0.03, 0.31, 0.12), 0.08], [Vector3(0.0, 0.39, 0.02), 0.08]]
	for k in pads.size():
		var at: Vector3 = pads[k][0]
		var r: float = pads[k][1]
		parts.append(_p(_c(greens[k % 3], 0.2), ShapeKit.sphere(r, r * 0.75, 14), at, Basis.IDENTITY, 0.01))
	for k in 10:
		var pad: Array = pads[k % pads.size()]
		var at: Vector3 = pad[0]
		parts.append(_p(_c("e8b830", 0.4), ShapeKit.sphere(0.009, 0.012, 6), at + Vector3((_bit_hash(k, 2) - 0.5) * 0.14, -0.02, (_bit_hash(k, 5) - 0.5) * 0.14), Basis.IDENTITY, 0.002))
	# The goats: a white one high on the crown, a black one on a bough and a brown one on a branch.
	var anims: Array = []
	var goats := [["f6f2ea", "8a7a6a", Vector3(0.0, 0.42, 0.02), 0.0, 1.55], ["2a2628", "c8b8a0", Vector3(-0.13, 0.37, 0.04), PI * 0.75, 1.45], ["c8885a", "4a3a2a", Vector3(0.14, 0.378, -0.03), -0.4, 1.45]]
	for k in goats.size():
		var g: Array = goats[k]
		var built := _goat_parts(g[0], g[1], g[4])
		var turn := Transform3D(Basis(Vector3.UP, g[3]), g[2])
		parts.append_array(_moved(built["body"], turn))
		anims.append({"at": turn * (built["neck"] as Vector3), "parts": _moved(built["head"], Transform3D(turn.basis, Vector3.ZERO)), "anim": {"kind": "turn", "amount": 0.35, "speed": 0.9 + k * 0.25, "phase": k * 1.7}})
	var face := Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims(anims, face)}


static func _souk_stall() -> Dictionary:
	var wood := _c("8a5a34", 0.3)
	var parts := [_p(_c("e0a080", 0.2), ShapeKit.cylinder(0.2, 0.21, 0.03, 8), Vector3(0, 0.015, 0), Basis(Vector3.UP, PI / 8.0)),
		_p(_c("1f8a6a", 0.4), ShapeKit.cylinder(0.212, 0.212, 0.012, 8), Vector3(0, 0.026, 0), Basis(Vector3.UP, PI / 8.0), 0.006)]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			parts.append(_post(wood, 0.007, 0.36 - (0.04 if sz > 0.0 else 0.0), Vector3(sx * 0.13, 0.03, sz * 0.08), 6, Basis.IDENTITY, 0.004))
	# The striped awning sloping toward the front.
	for k in 6:
		var x := -0.14 + (k + 0.5) * 0.28 / 6.0
		parts.append(_p(_c("c83a2a" if k % 2 == 0 else "f6ecd8", 0.3), ShapeKit.box(Vector3(0.28 / 6.0 + 0.001, 0.008, 0.24), 0.002, 0.001), Vector3(x, 0.375, 0.01), _tilt(Vector3.RIGHT, 0.2), 0.005))
	parts.append(_p(_c("c83a2a", 0.3), ShapeKit.box(Vector3(0.3, 0.03, 0.006), 0.003, 0.001), Vector3(0, 0.34, 0.13), Basis.IDENTITY, 0.004))
	# A rug hung at the back, a counter of tagines and dishes, slippers and a lantern.
	parts.append(_p(_c("b8282a", 0.2), ShapeKit.box(Vector3(0.2, 0.22, 0.006), 0.004, 0.001), Vector3(0, 0.2, -0.078), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("22306a", 0.2), ShapeKit.box(Vector3(0.14, 0.16, 0.006), 0.004, 0.001), Vector3(0, 0.2, -0.074), Basis.IDENTITY, 0.0))
	for k in 3:
		parts.append(_p(_c("f0b830", 0.3), ShapeKit.box(Vector3(0.026, 0.026, 0.006), 0.002, 0.0), Vector3(0, 0.15 + k * 0.05, -0.07), _tilt(Vector3.BACK, PI / 4.0), 0.0))
	parts.append(_block(wood, Vector3(0.24, 0.08, 0.07), Vector3(0, 0.03, 0.04), Basis.IDENTITY, 0.006))
	var glazes := ["1f8a6a", "2a4aa8", "f0c040"]
	for k in 3:
		var x := -0.08 + k * 0.08
		parts.append(_p(_c(glazes[k], 0.6), ShapeKit.cylinder(0.032, 0.026, 0.012, 14), Vector3(x, 0.116, 0.04), Basis.IDENTITY, 0.004))
		parts.append(_p(_c(glazes[k], 0.6), ShapeKit.cone(0.03, 0.06, 14), Vector3(x, 0.152, 0.04), Basis.IDENTITY, 0.005))
		parts.append(_p(_c("f6ecd8", 0.4), ShapeKit.torus(0.016, 0.022, 12, 3), Vector3(x, 0.142, 0.04), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("f6ecd8", 0.4), ShapeKit.sphere(0.007, -1.0, 6), Vector3(x, 0.185, 0.04), Basis.IDENTITY, 0.002))
	for k in 2:
		var slip := Transform3D(Basis(Vector3.UP, 0.3 + k * 0.2), Vector3(0.13 - k * 0.035, 0.034, 0.13))
		parts.append(_p(_c(["f6c83a", "d03a3a"][k], 0.3), ShapeKit.capsule(0.013, 0.055, 8), slip.origin + Vector3(0, 0.006, 0), slip.basis * _tilt(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.55)), 0.004))
	var lamp := [
		_limb(_c("2a2428", 0.3), Vector3(0, 0.05, 0), Vector3.ZERO, 0.002, 0.002, 4, 0.0),
		_p(_c("ffc860", 0.0, 1.6), ShapeKit.frustum(6, 0.014, 0.02, 0.04), Vector3(0, -0.02, 0), Basis.IDENTITY, 0.003),
		_p(_c("e0b040", 0.8), ShapeKit.cone(0.024, 0.026, 6), Vector3(0, 0.012, 0), Basis.IDENTITY, 0.004),
	]
	var turn := Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.5), Vector3.ZERO)
	return {"parts": _moved(parts, turn), "anims": _moved_anims([{"at": Vector3(0.075, 0.345, 0.07), "parts": _moved(lamp, Transform3D(Basis.from_scale(Vector3.ONE * 1.7), Vector3.ZERO)), "anim": {"kind": "sway", "amount": 0.2, "speed": 1.4}}], turn)}


# --- Morocco: decors ------------------------------------------------------------------------------

static func _mint_tea_tray() -> Dictionary:
	var brass := _c("e0b040", 0.85)
	var silver := _c("dfe2ea", 0.95)
	var parts := [
		_p(brass, ShapeKit.cylinder(0.14, 0.13, 0.012, 32), Vector3(0, 0.006, 0), Basis.IDENTITY, 0.006),
		_p(_c("c8962a", 0.7), ShapeKit.torus(0.13, 0.142, 32, 4), Vector3(0, 0.014, 0), Basis.IDENTITY, 0.0),
	]
	for k in 8:
		var ang := TAU * k / 8.0
		parts.append(_p(_c("b8862a", 0.6), ShapeKit.prism(PackedVector2Array(FxSprites.star_points(Vector2.ZERO, 0.014, 0.55, 8)), 0.002, 0.0), Vector3(cos(ang) * 0.1, 0.0125, sin(ang) * 0.1), _tilt(Vector3.RIGHT, -PI / 2.0), 0.0))
	# The teapot: a round silver belly, a domed lid with a finial, a long curved spout and a handle.
	var pot := Vector3(-0.035, 0.012, -0.02)
	parts.append(_p(silver, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.008), Vector2(0.05, 0.03), Vector2(0.052, 0.05), Vector2(0.04, 0.072), Vector2(0.026, 0.082), Vector2(0.0, 0.082)]), 22), pot, Basis.IDENTITY, 0.007))
	parts.append(_p(silver, ShapeKit.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.028, 0.012), Vector2(0.016, 0.032), Vector2(0.006, 0.042), Vector2(0.0, 0.046)]), 18), pot + Vector3(0, 0.08, 0), Basis.IDENTITY, 0.005))
	parts.append(_p(silver, ShapeKit.sphere(0.008, 0.014, 8), pot + Vector3(0, 0.13, 0), Basis.IDENTITY, 0.003))
	parts.append(_p(brass, ShapeKit.torus(0.026, 0.032, 18, 3), pot + Vector3(0, 0.08, 0), Basis.IDENTITY, 0.0))
	var spout := [pot + Vector3(0.04, 0.03, 0), pot + Vector3(0.068, 0.05, 0), pot + Vector3(0.082, 0.08, 0), pot + Vector3(0.1, 0.104, 0)]
	for k in 3:
		parts.append(_limb(silver, spout[k], spout[k + 1], 0.009 - k * 0.0022, 0.007 - k * 0.0022, 8, 0.004))
	parts.append(_p(silver, ShapeKit.torus(0.022, 0.03, 14, 4), pot + Vector3(-0.055, 0.05, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	# Painted tea glasses of green mint tea, a sprig of mint leaves and a little bowl of sugar.
	var glasses := [["2a8a6a", Vector3(0.07, 0.012, 0.05)], ["c8343a", Vector3(0.0, 0.012, 0.085)], ["2a5ab8", Vector3(0.085, 0.012, -0.03)]]
	for g: Array in glasses:
		var at: Vector3 = g[1]
		parts.append(_p(_c(g[0], 0.6, 0.0, 0.85), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.018, 0.012), Vector2(0.023, 0.05), Vector2(0.0, 0.05)]), 16), at, Basis.IDENTITY, 0.004))
		parts.append(_p(_c("e8b830", 0.8), ShapeKit.torus(0.019, 0.024, 16, 3), at + Vector3(0, 0.049, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("e8b830", 0.8), ShapeKit.torus(0.016, 0.02, 14, 3), at + Vector3(0, 0.02, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("a8c870", 0.5), ShapeKit.cylinder(0.021, 0.021, 0.004, 14), at + Vector3(0, 0.046, 0), Basis.IDENTITY, 0.0))
	for k in 4:
		var ang := k * 1.3
		parts.append(_p(_c("3aa040" if k % 2 == 0 else "2a8a34", 0.3), ShapeKit.sphere(0.012, 0.006, 8), Vector3(0.0 + cos(ang) * 0.008, 0.066, 0.085 + sin(ang) * 0.008), Basis(Vector3.UP, ang) * Basis.from_scale(Vector3(1.8, 1.0, 1.0)), 0.003))
	parts.append(_p(brass, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.028, 0.022), Vector2(0.0, 0.022)]), 16), Vector3(-0.08, 0.012, 0.07), Basis.IDENTITY, 0.004))
	for k in 5:
		parts.append(_p(_c("fbfaf6", 0.3), ShapeKit.box(Vector3(0.01, 0.01, 0.01), 0.002, 0.0), Vector3(-0.088 + (k % 3) * 0.008, 0.038 + (k / 3) * 0.006, 0.066 + (k % 2) * 0.008), Basis(Vector3.UP, k), 0.0))
	return {"parts": parts, "anims": DecorLibrary._steam(Vector3(0.0, 0.07, 0.085), 0.5)}


static func _tagine() -> Dictionary:
	var parts := [_p(_c("c8a070", 0.2), ShapeKit.cylinder(0.15, 0.15, 0.008, 30), Vector3(0, 0.004, 0), Basis.IDENTITY, 0.006)]
	for k in 3:
		parts.append(_p(_c("a8803a", 0.2), ShapeKit.torus(0.05 + k * 0.035, 0.054 + k * 0.035, 30, 3), Vector3(0, 0.009, 0), Basis.IDENTITY, 0.0))
	# A glazed dish under a tall painted cone of a lid with a knob, a stripe and a band of dots.
	var at := Vector3(-0.02, 0.008, -0.01)
	parts.append(_p(_c("1f7a6a", 0.6), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.105, 0.022), Vector2(0.11, 0.03), Vector2(0.0, 0.03)]), 26), at, Basis.IDENTITY, 0.007))
	parts.append(_p(_c("c8643a", 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.092, 0.0), Vector2(0.088, 0.014), Vector2(0.06, 0.05), Vector2(0.032, 0.09), Vector2(0.016, 0.13), Vector2(0.0, 0.14)]), 26), at + Vector3(0, 0.028, 0), Basis.IDENTITY, 0.007))
	parts.append(_p(_c("f6ecd8", 0.5), ShapeKit.torus(0.077, 0.087, 24, 3), at + Vector3(0, 0.05, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("1f7a6a", 0.5), ShapeKit.torus(0.044, 0.053, 20, 3), at + Vector3(0, 0.094, 0), Basis.IDENTITY, 0.0))
	for k in 12:
		var ang := TAU * k / 12.0
		parts.append(_p(_c("f0c040", 0.5), ShapeKit.sphere(0.005, -1.0, 5), at + Vector3(cos(ang) * 0.066, 0.072, sin(ang) * 0.066), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("1f7a6a", 0.6), ShapeKit.sphere(0.014, 0.018, 10), at + Vector3(0, 0.172, 0), Basis.IDENTITY, 0.004))
	# Round flat bread, olives and a quarter of preserved lemon beside it.
	parts.append(_p(_c("d8a050", 0.3), ShapeKit.cylinder(0.052, 0.056, 0.016, 18), Vector3(0.1, 0.016, 0.07), _tilt(Vector3(1, 0, 1), 0.12), 0.005))
	for k in 6:
		parts.append(_p(_c("c88a40", 0.3), ShapeKit.sphere(0.003, -1.0, 4), Vector3(0.09 + (k % 3) * 0.01, 0.026, 0.06 + (k / 3) * 0.018), Basis.IDENTITY, 0.0))
	for k in 4:
		parts.append(_p(_c("4a5a2a" if k % 2 == 0 else "2a2420", 0.6), ShapeKit.sphere(0.009, 0.012, 8), Vector3(0.1 + k * 0.015, 0.014, -0.07 + (k % 2) * 0.012), Basis(Vector3.UP, k) * Basis.from_scale(Vector3(1.3, 1.0, 1.0)), 0.003))
	parts.append(_p(_c("f6d040", 0.4), ShapeKit.sphere(0.018, 0.02, 10), Vector3(0.06, 0.016, -0.1), Basis.from_scale(Vector3(1.5, 1.0, 1.0)), 0.004))
	return {"parts": parts, "anims": DecorLibrary._steam(at + Vector3(0, 0.18, 0), 0.6)}


# --- Kenya: toppers -------------------------------------------------------------------------------

static func _giraffe() -> Dictionary:
	var coat := _c("e8b860", 0.25)
	var patch := _c("9a5428", 0.2)
	var dark := _c("4a3020", 0.3)
	var parts := [_p(_c("d8b450", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.165, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	for k in 5:
		var ang := TAU * k / 5.0 + 0.3
		parts.append(_p(_c("c8a040", 0.2), ShapeKit.cone(0.014, 0.05, 5), Vector3(cos(ang) * 0.13, 0.055, sin(ang) * 0.12), _tilt(Vector3(sin(ang), 0, -cos(ang)), 0.3), 0.003))
	# Long legs, a sloping body and a short tufted tail.
	for k in 4:
		var x := 0.06 if k < 2 else -0.06
		var z := 0.028 if k % 2 == 0 else -0.028
		parts.append(_limb(coat, Vector3(x, 0.24, z), Vector3(x, 0.035, z), 0.011, 0.009, 7, 0.005))
		parts.append(_p(dark, ShapeKit.cylinder(0.011, 0.012, 0.014, 7), Vector3(x, 0.042, z), Basis.IDENTITY, 0.003))
	parts.append(_p(coat, ShapeKit.capsule(0.05, 0.18, 14), Vector3(0.0, 0.27, 0), _tilt(Vector3.BACK, PI / 2.0 - 0.12), 0.008))
	parts.append(_limb(coat, Vector3(-0.085, 0.27, 0), Vector3(-0.1, 0.19, 0), 0.006, 0.004, 5, 0.003))
	parts.append(_p(dark, ShapeKit.sphere(0.01, 0.026, 6), Vector3(-0.102, 0.18, 0), Basis.IDENTITY, 0.003))
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var at := Vector3(-0.06 + k * 0.03, 0.255 + (k % 2) * 0.03, side * 0.047)
			parts.append(_p(patch, ShapeKit.sphere(0.014, 0.022, 6), at, Basis.from_scale(Vector3(1.0, 1.0, 0.35)), 0.0))
	var neck := [
		_limb(coat, Vector3.ZERO, Vector3(0.07, 0.26, 0), 0.028, 0.017, 10, 0.007),
		_p(dark, ShapeKit.box(Vector3(0.016, 0.25, 0.018), 0.004, 0.002), Vector3(0.01, 0.145, 0), _tilt(Vector3.BACK, -0.26), 0.003),
		_p(coat, ShapeKit.capsule(0.022, 0.07, 10), Vector3(0.1, 0.27, 0), _tilt(Vector3.BACK, PI / 2.0 - 0.35), 0.005),
		_p(dark, ShapeKit.sphere(0.012, 0.014, 6), Vector3(0.132, 0.256, 0), Basis.IDENTITY, 0.003),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.005, -1.0, 4), Vector3(0.088, 0.288, 0.016), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.005, -1.0, 4), Vector3(0.088, 0.288, -0.016), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		neck.append(_limb(coat, Vector3(0.078, 0.29, side * 0.008), Vector3(0.074, 0.318, side * 0.01), 0.004, 0.004, 5, 0.003))
		neck.append(_p(dark, ShapeKit.sphere(0.006, -1.0, 5), Vector3(0.074, 0.322, side * 0.01), Basis.IDENTITY, 0.0))
		neck.append(_p(coat, ShapeKit.capsule(0.006, 0.026, 6), Vector3(0.07, 0.29, side * 0.024), _tilt(Vector3.RIGHT, side * 1.1), 0.003))
		for k in 3:
			neck.append(_p(patch, ShapeKit.sphere(0.011, 0.018, 6), Vector3(0.018 + k * 0.02, 0.06 + k * 0.065, side * (0.024 - k * 0.003)), Basis.from_scale(Vector3(1.0, 1.0, 0.4)), 0.0))
	# A sprig of acacia it browses from, on a thin branch.
	var face := Transform3D(Basis(Vector3.UP, -0.7) * Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims([{"at": Vector3(0.08, 0.3, 0), "parts": neck, "anim": {"kind": "sway", "amount": 0.08, "speed": 0.7}}], face)}


static func _safari_tent() -> Dictionary:
	var canvas := _c("d8c8a0", 0.2)
	var fly := _c("8a8a5a", 0.25)
	var wood := _c("9a6a3e", 0.3)
	var parts := [_p(_c("d8b450", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.195, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	parts.append(_block(wood, Vector3(0.24, 0.025, 0.28), Vector3(0, 0.035, 0.0), Basis.IDENTITY, 0.006))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			parts.append(_post(wood, 0.006, 0.02, Vector3(sx * 0.1, 0.03, sz * 0.12), 5, Basis.IDENTITY, 0.0))
	parts.append(_block(canvas, Vector3(0.17, 0.09, 0.17), Vector3(0, 0.06, -0.035)))
	parts.append(_p(fly, WorldArenas.roof_maker(0.12, 0.15, [[0.12, 0.075]]), Vector3(0, 0.15, -0.01), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("3a3020", 0.2), ShapeKit.box(Vector3(0.05, 0.075, 0.004), 0.004, 0.001), Vector3(0, 0.1, 0.052), Basis.IDENTITY, 0.0))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(canvas, ShapeKit.cylinder(0.008, 0.008, 0.075, 8), Vector3(side * 0.032, 0.1, 0.055), Basis.IDENTITY, 0.004))
		parts.append(_post(wood, 0.004, 0.095, Vector3(side * 0.11, 0.06, 0.13), 5, Basis.IDENTITY, 0.003))
		var chair := Vector3(side * 0.065, 0.06, 0.1)
		parts.append(_block(_c("2a5a3a", 0.3), Vector3(0.03, 0.018, 0.03), chair + Vector3(0, 0.012, 0), Basis.IDENTITY, 0.004))
		parts.append(_block(_c("2a5a3a", 0.3), Vector3(0.03, 0.03, 0.005), chair + Vector3(0, 0.03, -0.016), Basis.IDENTITY, 0.003))
		for k in 2:
			parts.append(_post(wood, 0.002, 0.014, chair + Vector3((k - 0.5) * 0.024, 0.0, 0.0), 4, Basis.IDENTITY, 0.0))
	parts.append(_p(_c("ffc860", 0.0, 1.8), ShapeKit.sphere(0.01, 0.016, 8), Vector3(0.04, 0.135, 0.06), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("2a2428", 0.3), ShapeKit.cone(0.01, 0.01, 6), Vector3(0.04, 0.147, 0.06), Basis.IDENTITY, 0.002))
	# An acacia behind the tent.
	var bark := _c("5a4030", 0.25)
	parts.append(_limb(bark, Vector3(-0.13, 0.03, -0.12), Vector3(-0.12, 0.26, -0.12), 0.012, 0.009, 7, 0.005))
	for k in 3:
		var ang := TAU * k / 3.0 + 0.4
		parts.append(_limb(bark, Vector3(-0.12, 0.26, -0.12), Vector3(-0.12 + cos(ang) * 0.07, 0.33, -0.12 + sin(ang) * 0.06), 0.007, 0.004, 5, 0.003))
	parts.append(_p(_c("5a8a3a", 0.2), ShapeKit.sphere(0.12, 0.04, 16), Vector3(-0.12, 0.345, -0.12), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("6a9a42", 0.2), ShapeKit.sphere(0.06, 0.03, 12), Vector3(-0.07, 0.36, -0.09), Basis.IDENTITY, 0.006))
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.6), Vector3.ZERO))}


## A weaver bird: a round yellow body with a black face, a short dark beak, perched facing +x.
static func _weaver_parts() -> Array:
	return [
		_p(_c("f6d020", 0.3), ShapeKit.sphere(0.022, 0.026, 10), Vector3.ZERO, Basis.IDENTITY, 0.004),
		_p(_c("1d1a1a", 0.3), ShapeKit.sphere(0.012, 0.014, 8), Vector3(0.016, 0.006, 0), Basis.IDENTITY, 0.0),
		_p(_c("2a2420", 0.4), ShapeKit.cone(0.006, 0.014, 6), Vector3(0.03, 0.004, 0), _tilt(Vector3.BACK, -PI / 2.0), 0.002),
		_p(_c("d8a818", 0.3), ShapeKit.box(Vector3(0.024, 0.006, 0.014), 0.003, 0.001), Vector3(-0.024, -0.004, 0), _tilt(Vector3.BACK, 0.4), 0.002),
		_p(_c("f6e070", 0.0, 0.0), ShapeKit.sphere(0.003, -1.0, 4), Vector3(0.02, 0.012, 0.007), Basis.IDENTITY, 0.0),
	]


static func _weaver_tree() -> Dictionary:
	var bark := _c("5a4030", 0.25)
	var parts := [_p(_c("d8b450", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.165, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	parts.append(_limb(bark, Vector3(0.0, 0.03, 0.0), Vector3(0.01, 0.3, 0.0), 0.022, 0.016, 8, 0.006))
	var tips := [Vector3(-0.17, 0.42, 0.04), Vector3(0.17, 0.43, -0.02), Vector3(0.02, 0.45, -0.15), Vector3(0.0, 0.42, 0.15)]
	for tip: Vector3 in tips:
		parts.append(_limb(bark, Vector3(0.01, 0.3, 0.0), tip, 0.013, 0.007, 6, 0.004))
	parts.append(_p(_c("5a8a3a", 0.2), ShapeKit.sphere(0.21, 0.07, 18), Vector3(0.0, 0.47, 0.0), Basis.IDENTITY, 0.01))
	for k in 5:
		var ang := TAU * k / 5.0 + 0.3
		parts.append(_p(_c("6a9a42" if k % 2 == 0 else "4e7a34", 0.2), ShapeKit.sphere(0.08, 0.04, 12), Vector3(cos(ang) * 0.17, 0.485, sin(ang) * 0.15), Basis.IDENTITY, 0.006))
	# Woven nests hanging from the crown's edge on short grass threads.
	var anims: Array = []
	var nests := [Vector3(-0.14, 0.445, 0.08), Vector3(0.15, 0.445, 0.06), Vector3(0.05, 0.445, -0.14), Vector3(-0.06, 0.445, 0.15)]
	for k in nests.size():
		var nest := [
			_limb(_c("b89a58", 0.2), Vector3.ZERO, Vector3(0, -0.035, 0), 0.0025, 0.0025, 4, 0.0),
			_p(_c("c8a868", 0.2), ShapeKit.sphere(0.03, 0.046, 10), Vector3(0, -0.06, 0), Basis.IDENTITY, 0.005),
			_p(_c("a88a48", 0.2), ShapeKit.cylinder(0.011, 0.013, 0.03, 8), Vector3(0, -0.09, 0.0), Basis.IDENTITY, 0.003),
			_p(_c("2a2018", 0.2), ShapeKit.sphere(0.008, -1.0, 6), Vector3(0, -0.105, 0.0), Basis.IDENTITY, 0.0),
		]
		anims.append({"at": nests[k], "parts": nest, "anim": {"kind": "sway", "amount": 0.18, "speed": 1.3 + k * 0.2, "phase": k * 1.1}})
	# Bright yellow weavers on the crown and one at a nest.
	var birds := [[Vector3(-0.05, 0.53, 0.06), 0.4], [Vector3(0.1, 0.52, -0.04), 2.6], [Vector3(-0.12, 0.5, -0.07), -1.0]]
	for k in birds.size():
		var b: Array = birds[k]
		var bird := _moved(_weaver_parts(), Transform3D(Basis(Vector3.UP, b[1]) * Basis.from_scale(Vector3.ONE * 1.9), Vector3.ZERO))
		anims.append({"at": b[0], "parts": bird, "anim": {"kind": "nod", "amount": 0.25, "speed": 2.4 + k * 0.4, "phase": k * 0.9}})
	var face := Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims(anims, face)}


# --- Kenya: decors --------------------------------------------------------------------------------

static func _chai_mandazi() -> Dictionary:
	var parts := [_p(_c("c84a2a", 0.3), ShapeKit.cylinder(0.14, 0.14, 0.008, 4), Vector3(0, 0.004, 0), Basis(Vector3.UP, PI / 4.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.75)), 0.006)]
	for k in 6:
		parts.append(_p(_c("f2b830" if k % 2 == 0 else "1e1c20", 0.3), ShapeKit.box(Vector3(0.012, 0.003, 0.14), 0.001, 0.0), Vector3(-0.09 + k * 0.036, 0.009, 0.0), Basis.IDENTITY, 0.0))
	# An enamel mug of milky chai with a blue rim, steaming.
	var mug := Vector3(-0.05, 0.008, -0.03)
	parts.append(_p(_c("f6f4ee", 0.6), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.038, 0.0), Vector2(0.04, 0.075), Vector2(0.0, 0.075)]), 20), mug, Basis.IDENTITY, 0.006))
	parts.append(_p(_c("2a5ab8", 0.6), ShapeKit.torus(0.037, 0.044, 20, 4), mug + Vector3(0, 0.075, 0), Basis.IDENTITY, 0.003))
	parts.append(_p(_c("c8a070", 0.4), ShapeKit.cylinder(0.036, 0.036, 0.004, 18), mug + Vector3(0, 0.073, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("f6f4ee", 0.6), ShapeKit.torus(0.016, 0.024, 12, 4), mug + Vector3(-0.042, 0.04, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	parts.append(_p(_c("2a5ab8", 0.6), ShapeKit.torus(0.038, 0.042, 20, 3), mug + Vector3(0, 0.004, 0), Basis.IDENTITY, 0.0))
	# A plate of golden mandazi: puffy fried triangles.
	parts.append(_p(_c("f6f4ee", 0.5), ShapeKit.cylinder(0.07, 0.06, 0.01, 22), Vector3(0.06, 0.013, 0.03), Basis.IDENTITY, 0.005))
	var tri := PackedVector2Array([Vector2(-0.028, -0.018), Vector2(0.028, -0.018), Vector2(0.0, 0.03)])
	var spots := [[Vector3(0.04, 0.03, 0.02), 0.3, 0.2], [Vector3(0.085, 0.03, 0.035), 2.1, -0.2], [Vector3(0.055, 0.03, 0.07), 4.0, 0.1], [Vector3(0.065, 0.055, 0.035), 1.0, 0.35]]
	for sp: Array in spots:
		var basis := Basis(Vector3.UP, sp[1]) * _tilt(Vector3.RIGHT, -PI / 2.0 + float(sp[2]))
		parts.append(_p(_c("d8963a", 0.4), ShapeKit.prism(tri, 0.02, 0.008, true), sp[0], basis, 0.005))
	return {"parts": parts, "anims": DecorLibrary._steam(mug + Vector3(0, 0.085, 0), 0.55)}


static func _sisal_basket() -> Dictionary:
	var bands := ["d8c090", "c83a2a", "d8c090", "f0a030", "1e1c20", "d8c090", "1a8a8a", "d8c090"]
	var parts: Array = []
	var at := Vector3(-0.01, 0.0, 0.0)
	parts.append(_p(_c("d8c090", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.088, 0.03), Vector2(0.09, 0.09), Vector2(0.084, 0.15), Vector2(0.0, 0.15)]), 24), at, Basis.IDENTITY, 0.008))
	for k in bands.size():
		var y := 0.012 + k * 0.017
		var r := 0.083 + 0.007 * sin(PI * (y / 0.15))
		parts.append(_p(_c(bands[k], 0.2), ShapeKit.cylinder(r + 0.003, r + 0.003, 0.015, 24), at + Vector3(0, y + 0.008, 0), Basis.IDENTITY, 0.0))
	for k in 10:
		var ang := TAU * k / 10.0
		parts.append(_p(_c("1e1c20", 0.2), ShapeKit.box(Vector3(0.012, 0.012, 0.004), 0.001, 0.0), at + Vector3(cos(ang) * 0.095, 0.075, sin(ang) * 0.095), Basis(Vector3.UP, -ang + PI / 2.0) * _tilt(Vector3.BACK, PI / 4.0), 0.0))
	# Leather rim and two leather handles.
	parts.append(_p(_c("7a4a26", 0.4), ShapeKit.torus(0.08, 0.09, 24, 4), at + Vector3(0, 0.15, 0), Basis.IDENTITY, 0.004))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("7a4a26", 0.4), ShapeKit.torus(0.05, 0.058, 16, 4), at + Vector3(0, 0.155, side * 0.03), Basis(Vector3.UP, PI / 2.0) * _tilt(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 1.25)), 0.004))
	# A folded printed cloth on top.
	parts.append(_p(_c("c83a2a", 0.3), ShapeKit.box(Vector3(0.1, 0.06, 0.012), 0.008, 0.003), at + Vector3(0.0, 0.16, -0.01), _tilt(Vector3.RIGHT, -PI / 2.0 + 0.2), 0.004))
	parts.append(_p(_c("f2b830", 0.3), ShapeKit.box(Vector3(0.1, 0.012, 0.014), 0.003, 0.001), at + Vector3(0.0, 0.168, 0.012), Basis.IDENTITY, 0.0))
	return {"parts": parts}


# --- Nigeria: toppers -----------------------------------------------------------------------------

## A talking drum lying along x: two laced drumheads on a waisted wooden body, the cords running
## between them.
static func _talking_drum_parts(length: float, r: float) -> Array:
	var wood := _c("a8683a", 0.4)
	var parts := [_p(wood, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, -length * 0.5), Vector2(r, -length * 0.5), Vector2(r * 0.86, -length * 0.3), Vector2(r * 0.55, 0.0), Vector2(r * 0.86, length * 0.3), Vector2(r, length * 0.5), Vector2(0.0, length * 0.5)]), 20), Vector3.ZERO, _tilt(Vector3.BACK, PI / 2.0), 0.006)]
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("f0dcb0", 0.3), ShapeKit.cylinder(r * 1.12, r * 1.12, 0.012, 20), Vector3(side * length * 0.5, 0, 0), _tilt(Vector3.BACK, PI / 2.0), 0.005))
		parts.append(_p(_c("6a3a1a", 0.3), ShapeKit.torus(r * 1.04, r * 1.2, 20, 4), Vector3(side * (length * 0.5 - 0.004), 0, 0), _tilt(Vector3.BACK, PI / 2.0), 0.004))
	for k in 16:
		var ang := TAU * k / 16.0
		var a := Vector3(-length * 0.5 + 0.01, cos(ang) * r * 1.1, sin(ang) * r * 1.1)
		var b := Vector3(length * 0.5 - 0.01, cos(ang + 0.3) * r * 1.1, sin(ang + 0.3) * r * 1.1)
		var mid := Vector3(0.0, cos(ang + 0.15) * r * 0.62, sin(ang + 0.15) * r * 0.62)
		parts.append(_limb(_c("e8d8b8", 0.2), a, mid, 0.0022, 0.0022, 4, 0.0))
		parts.append(_limb(_c("e8d8b8", 0.2), mid, b, 0.0022, 0.0022, 4, 0.0))
	parts.append(_p(_c("c8302a", 0.3), ShapeKit.torus(r * 0.56, r * 0.68, 16, 3), Vector3.ZERO, _tilt(Vector3.BACK, PI / 2.0), 0.0))
	return parts


static func _talking_drum() -> Dictionary:
	var wood := _c("6a3a1a", 0.3)
	var parts := [_plinth("1e2a6a", 0.14, 0.04)]
	for k in 10:
		var ang := TAU * k / 10.0
		parts.append(_p(_c("e8ecf6", 0.2), ShapeKit.cylinder(0.008, 0.008, 0.004, 8), Vector3(cos(ang) * 0.11, 0.041, sin(ang) * 0.11), Basis.IDENTITY, 0.0))
	# A carved cradle holding the drum tilted up, and a hooked beater.
	for side: float in [-1.0, 1.0]:
		parts.append(_limb(wood, Vector3(side * 0.08, 0.04, 0.05), Vector3(side * 0.06, 0.2, 0.0), 0.008, 0.007, 6, 0.005))
		parts.append(_limb(wood, Vector3(side * 0.08, 0.04, -0.05), Vector3(side * 0.06, 0.2, 0.0), 0.008, 0.007, 6, 0.005))
	var drum := _moved(_talking_drum_parts(0.3, 0.065), Transform3D(_tilt(Vector3.BACK, 0.45), Vector3(0, 0.27, 0)))
	parts.append_array(drum)
	var beater := [
		_limb(_c("c8a070", 0.3), Vector3.ZERO, Vector3(0.0, 0.11, 0.0), 0.005, 0.005, 6, 0.004),
		_limb(_c("c8a070", 0.3), Vector3(0.0, 0.11, 0.0), Vector3(-0.04, 0.13, 0.0), 0.005, 0.005, 6, 0.004),
		_p(_c("c8302a", 0.3), ShapeKit.sphere(0.012, -1.0, 8), Vector3(-0.045, 0.13, 0.0), Basis.IDENTITY, 0.004),
	]
	var turn := Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.35), Vector3.ZERO)
	return {"parts": _moved(parts, turn), "anims": _moved_anims([{"at": Vector3(0.2, 0.22, 0.03), "parts": beater, "anim": {"kind": "sway", "amount": 0.25, "speed": 6.0}}], turn)}


static func _danfo_bus() -> Dictionary:
	var yellow := _c("f6c81e", 0.4)
	var black := _c("1e1c20", 0.3)
	var glass := _c("2a3440", 0.6)
	var parts := [_p(_c("8a8078", 0.2), ShapeKit.cylinder(0.21, 0.22, 0.03, 26), Vector3(0, 0.015, 0)),
		_p(_c("f6f0e2", 0.2), ShapeKit.box(Vector3(0.06, 0.004, 0.012), 0.001, 0.0), Vector3(0.12, 0.032, 0.0), Basis.IDENTITY, 0.0),
		_p(_c("f6f0e2", 0.2), ShapeKit.box(Vector3(0.06, 0.004, 0.012), 0.001, 0.0), Vector3(-0.12, 0.032, 0.0), Basis.IDENTITY, 0.0)]
	var bus: Array = [
		_block(yellow, Vector3(0.12, 0.11, 0.25), Vector3(0, 0.035, -0.012)),
		_block(yellow, Vector3(0.12, 0.06, 0.05), Vector3(0, 0.035, 0.135)),
		_p(glass, ShapeKit.box(Vector3(0.124, 0.04, 0.21), 0.006, 0.002), Vector3(0, 0.122, -0.018), _tilt(Vector3.RIGHT, PI / 2.0) * _tilt(Vector3.RIGHT, -PI / 2.0), 0.0),
		_p(glass, ShapeKit.box(Vector3(0.1, 0.045, 0.006), 0.006, 0.002), Vector3(0, 0.122, 0.112), _tilt(Vector3.RIGHT, -0.35), 0.0),
		_p(black, ShapeKit.box(Vector3(0.124, 0.008, 0.3), 0.002, 0.0), Vector3(0, 0.08, 0.012), Basis.IDENTITY, 0.0),
		_p(black, ShapeKit.box(Vector3(0.124, 0.008, 0.3), 0.002, 0.0), Vector3(0, 0.064, 0.012), Basis.IDENTITY, 0.0),
		_p(black, ShapeKit.box(Vector3(0.11, 0.008, 0.008), 0.002, 0.0), Vector3(0, 0.05, 0.161), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		for z: float in [0.085, -0.09]:
			bus.append(_p(black, ShapeKit.cylinder(0.024, 0.024, 0.018, 14), Vector3(side * 0.058, 0.035, z), _tilt(Vector3.BACK, PI / 2.0), 0.004))
			bus.append(_p(_c("b8bcc4", 0.6), ShapeKit.cylinder(0.011, 0.011, 0.02, 10), Vector3(side * 0.058, 0.035, z), _tilt(Vector3.BACK, PI / 2.0), 0.0))
		bus.append(_p(_c("fff2c0", 0.0, 1.4), ShapeKit.sphere(0.009, -1.0, 8), Vector3(side * 0.04, 0.075, 0.161), Basis.IDENTITY, 0.002))
	# The roof rack piled with bundles and a basket of yams.
	bus.append(_p(_c("4a4a50", 0.3), ShapeKit.box(Vector3(0.11, 0.006, 0.2), 0.002, 0.0), Vector3(0, 0.15, -0.03), Basis.IDENTITY, 0.003))
	var bags := [["c83a2a", Vector3(-0.025, 0.17, -0.08)], ["2a5ab8", Vector3(0.025, 0.17, -0.08)], ["f0e8d0", Vector3(0.0, 0.17, -0.02)], ["3a8a4a", Vector3(-0.02, 0.2, -0.06)]]
	for bag: Array in bags:
		bus.append(_p(_c(bag[0], 0.3), ShapeKit.box(Vector3(0.045, 0.035, 0.045), 0.01, 0.004), bag[1], Basis(Vector3.UP, 0.3), 0.004))
	bus.append(_p(_c("c8a060", 0.2), ShapeKit.cylinder(0.026, 0.022, 0.03, 10), Vector3(0.02, 0.17, 0.04), Basis.IDENTITY, 0.004))
	for k in 3:
		bus.append(_p(_c("b88a5a", 0.3), ShapeKit.capsule(0.01, 0.04, 6), Vector3(0.012 + k * 0.009, 0.19, 0.04), _tilt(Vector3.BACK, 0.5 + k * 0.3), 0.003))
	var turn := Transform3D(Basis(Vector3.UP, -0.6) * Basis.from_scale(Vector3.ONE * 1.75), Vector3.ZERO)
	bus = _moved(bus, Transform3D(Basis.IDENTITY, Vector3(0, 0.017, 0)))
	return {"parts": _moved(parts, turn), "anims": _moved_anims([{"at": Vector3.ZERO, "parts": bus, "anim": {"kind": "bob", "amount": 0.004, "speed": 9.0}}], turn)}


static func _yam_mortar() -> Dictionary:
	var wood := _c("9a5a2a", 0.35)
	var parts := [_p(_c("c8a070", 0.2), ShapeKit.cylinder(0.17, 0.18, 0.03, 24), Vector3(0, 0.015, 0))]
	parts.append(_p(wood, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.07, 0.02), Vector2(0.04, 0.06), Vector2(0.04, 0.12), Vector2(0.085, 0.17), Vector2(0.09, 0.24), Vector2(0.0, 0.24)]), 22), Vector3(0, 0.03, 0), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("6a3a1a", 0.3), ShapeKit.torus(0.08, 0.094, 22, 4), Vector3(0, 0.27, 0), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("f6f2e8", 0.3), ShapeKit.sphere(0.074, 0.03, 16), Vector3(0, 0.27, 0), Basis.IDENTITY, 0.0))
	for k in 3:
		parts.append(_p(_c("6a3a1a", 0.3), ShapeKit.torus(0.04, 0.046, 14, 3), Vector3(0, 0.08 + k * 0.03, 0), Basis.IDENTITY, 0.0))
	# Yams and a calabash bowl beside the mortar.
	for k in 3:
		parts.append(_p(_c("8a5a3a", 0.3), ShapeKit.capsule(0.022, 0.1, 8), Vector3(0.12, 0.05 + k * 0.012, -0.06 + k * 0.04), _tilt(Vector3.BACK, PI / 2.0 - 0.1) * Basis(Vector3.UP, k * 0.4), 0.005))
	parts.append(_p(_c("d8a848", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.05, 0.025), Vector2(0.0, 0.025)]), 16), Vector3(-0.12, 0.03, 0.07), Basis.IDENTITY, 0.005))
	# Two long pestles pounding in turn.
	var anims: Array = []
	for k in 2:
		var pestle := [
			_limb(_c("c89060", 0.3), Vector3(0, 0.0, 0), Vector3(0, 0.26, 0), 0.017, 0.015, 8, 0.006),
			_p(_c("c89060", 0.3), ShapeKit.sphere(0.02, 0.03, 8), Vector3(0, 0.0, 0), Basis.IDENTITY, 0.005),
			_p(_c("c89060", 0.3), ShapeKit.sphere(0.018, 0.026, 8), Vector3(0, 0.26, 0), Basis.IDENTITY, 0.005),
		]
		var lean := _tilt(Vector3.BACK, 0.12 if k == 0 else -0.12)
		anims.append({"at": Vector3(0.022 if k == 0 else -0.022, 0.31, 0.0), "parts": _moved(pestle, Transform3D(lean, Vector3.ZERO)), "anim": {"kind": "bob", "amount": 0.06, "speed": 5.0, "phase": 0.0 if k == 0 else PI}})
	var turn := Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 1.4), Vector3.ZERO)
	return {"parts": _moved(parts, turn), "anims": _moved_anims(anims, turn)}


# --- Nigeria: decors ------------------------------------------------------------------------------

static func _jollof_pot() -> Dictionary:
	var iron := _c("2a2628", 0.5)
	var parts := [_p(_c("f6f0e2", 0.4), ShapeKit.cylinder(0.15, 0.13, 0.012, 28), Vector3(0, 0.006, 0), Basis.IDENTITY, 0.006),
		_p(_c("2a8a4a", 0.4), ShapeKit.torus(0.135, 0.148, 28, 3), Vector3(0, 0.013, 0), Basis.IDENTITY, 0.0)]
	# A round iron pot heaped with orange-red rice.
	var at := Vector3(-0.025, 0.012, -0.02)
	parts.append(_p(iron, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.085, 0.03), Vector2(0.088, 0.075), Vector2(0.0, 0.075)]), 24), at, Basis.IDENTITY, 0.008))
	parts.append(_p(iron, ShapeKit.torus(0.08, 0.092, 24, 4), at + Vector3(0, 0.075, 0), Basis.IDENTITY, 0.004))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(iron, ShapeKit.torus(0.012, 0.018, 10, 4), at + Vector3(side * 0.094, 0.06, 0), _tilt(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, PI / 2.0), 0.003))
	parts.append(_p(_c("e0602a", 0.3), ShapeKit.sphere(0.08, 0.05, 18), at + Vector3(0, 0.078, 0), Basis.IDENTITY, 0.0))
	for k in 30:
		var ang := k * 2.4
		var r := 0.012 + _bit_hash(k, 3) * 0.06
		parts.append(_p(_c("f07a3a" if k % 3 != 0 else "d84a1a", 0.3), ShapeKit.capsule(0.004, 0.012, 4), at + Vector3(cos(ang) * r, 0.098 - r * 0.25, sin(ang) * r), Basis(Vector3.UP, ang) * _tilt(Vector3.BACK, PI / 2.0), 0.0))
	for k in 3:
		parts.append(_p(_c("4a9a3a", 0.3), ShapeKit.sphere(0.006, -1.0, 5), at + Vector3(-0.02 + k * 0.02, 0.102, 0.01 - k * 0.01), Basis.IDENTITY, 0.0))
	# Fried plantain slices, a tomato and a scotch bonnet pepper.
	for k in 6:
		var ang := 0.6 + k * 0.32
		parts.append(_p(_c("e89a2a", 0.4), ShapeKit.cylinder(0.018, 0.018, 0.01, 12), Vector3(cos(ang) * 0.115, 0.018, sin(ang) * 0.115), Basis(Vector3.UP, ang) * Basis.from_scale(Vector3(1.0, 1.0, 1.5)), 0.004))
		parts.append(_p(_c("b8601a", 0.4), ShapeKit.cylinder(0.009, 0.009, 0.011, 10), Vector3(cos(ang) * 0.115, 0.0185, sin(ang) * 0.115), Basis(Vector3.UP, ang) * Basis.from_scale(Vector3(1.0, 1.0, 1.5)), 0.0))
	parts.append(_p(_c("e0302a", 0.5), ShapeKit.sphere(0.024, 0.022, 12), Vector3(0.08, 0.023, -0.08), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("3a8a3a", 0.3), ShapeKit.cone(0.008, 0.008, 5), Vector3(0.08, 0.036, -0.08), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("f6a01a", 0.5), ShapeKit.sphere(0.014, 0.016, 10), Vector3(0.105, 0.02, -0.05), Basis.IDENTITY, 0.003))
	return {"parts": parts, "anims": DecorLibrary._steam(at + Vector3(0, 0.12, 0), 0.6)}


static func _suya_skewers() -> Dictionary:
	var parts := [_p(_c("ece4d0", 0.2), ShapeKit.box(Vector3(0.26, 0.2, 0.006), 0.012, 0.002), Vector3(0, 0.003, 0), _tilt(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, 0.15), 0.006)]
	for k in 3:
		var z := -0.05 + k * 0.05
		var rot := Basis(Vector3.UP, 0.15 - k * 0.12)
		parts.append(_p(_c("d8c098", 0.3), ShapeKit.cylinder(0.003, 0.003, 0.26, 5), Vector3(0.0, 0.022, z), rot * _tilt(Vector3.BACK, PI / 2.0), 0.0))
		for n in 5:
			var x := -0.08 + n * 0.04
			parts.append(_p(_c("8a3a1a", 0.3), ShapeKit.box(Vector3(0.032, 0.022, 0.026), 0.008, 0.004), Vector3(0.0, 0.022, z) + rot * Vector3(x, 0.0, 0.0), rot * Basis(Vector3.RIGHT, n * 0.6), 0.004))
			for m in 3:
				parts.append(_p(_c("c8642a", 0.2), ShapeKit.sphere(0.003, -1.0, 4), Vector3(0.0, 0.034, z) + rot * Vector3(x - 0.008 + m * 0.008, 0.0, 0.006 * (m - 1)), Basis.IDENTITY, 0.0))
	# Onion rings, tomato slices and a little heap of ground spice.
	for k in 4:
		parts.append(_p(_c("f4ece8", 0.4), ShapeKit.torus(0.012, 0.018, 12, 3), Vector3(0.09 + (k % 2) * 0.025, 0.008, 0.06 + (k / 2) * 0.02), Basis.IDENTITY, 0.002))
	for k in 2:
		parts.append(_p(_c("e0302a", 0.4), ShapeKit.cylinder(0.018, 0.018, 0.008, 12), Vector3(-0.09 + k * 0.03, 0.009, 0.075), Basis.IDENTITY, 0.003))
	parts.append(_p(_c("b8501a", 0.2), ShapeKit.cone(0.03, 0.02, 12), Vector3(-0.1, 0.014, -0.07), Basis.IDENTITY, 0.004))
	return {"parts": parts}


# --- South Africa: toppers ------------------------------------------------------------------------

## An African penguin standing upright, facing +z: black back and flippers, white front with a black
## band, a pink patch over each eye and a hooked black beak.
static func _penguin_parts(s: float, chick: bool) -> Array:
	var black := _c("1e1c22", 0.35)
	var white := _c("fbfaf6", 0.3)
	if chick:
		var fluff := _c("8a7a6a", 0.15)
		return _moved([
			_p(fluff, ShapeKit.sphere(0.05, 0.085, 12), Vector3(0, 0.045, 0), Basis.IDENTITY, 0.006),
			_p(_c("d8d0c4", 0.15), ShapeKit.sphere(0.036, 0.06, 10), Vector3(0, 0.04, 0.02), Basis.IDENTITY, 0.0),
			_p(fluff, ShapeKit.sphere(0.032, -1.0, 10), Vector3(0, 0.1, 0.005), Basis.IDENTITY, 0.005),
			_p(black, ShapeKit.cone(0.008, 0.022, 6), Vector3(0, 0.098, 0.042), _tilt(Vector3.RIGHT, PI / 2.0), 0.003),
			_p(_c("1d1736", 0.2), ShapeKit.sphere(0.005, -1.0, 4), Vector3(0.014, 0.108, 0.026), Basis.IDENTITY, 0.0),
			_p(_c("1d1736", 0.2), ShapeKit.sphere(0.005, -1.0, 4), Vector3(-0.014, 0.108, 0.026), Basis.IDENTITY, 0.0),
		], Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO))
	var parts := [
		_p(black, ShapeKit.sphere(0.058, 0.16, 14), Vector3(0, 0.085, -0.006), Basis.IDENTITY, 0.007),
		_p(white, ShapeKit.sphere(0.05, 0.14, 12), Vector3(0, 0.08, 0.012), Basis.IDENTITY, 0.0),
		_p(black, ShapeKit.torus(0.044, 0.053, 16, 3), Vector3(0, 0.115, 0.008), _tilt(Vector3.RIGHT, -0.25), 0.0),
		_p(black, ShapeKit.sphere(0.034, -1.0, 12), Vector3(0, 0.17, 0.0), Basis.IDENTITY, 0.006),
		_p(white, ShapeKit.sphere(0.022, 0.03, 10), Vector3(0, 0.166, 0.018), Basis.from_scale(Vector3(1.35, 1.0, 0.7)), 0.0),
		_p(black, ShapeKit.cone(0.009, 0.034, 6), Vector3(0, 0.168, 0.044), _tilt(Vector3.RIGHT, PI / 2.0), 0.003),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("f08aa0", 0.3), ShapeKit.sphere(0.008, -1.0, 6), Vector3(side * 0.018, 0.182, 0.024), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("1d1736", 0.2), ShapeKit.sphere(0.005, -1.0, 4), Vector3(side * 0.02, 0.178, 0.028), Basis.IDENTITY, 0.0))
		parts.append(_p(black, ShapeKit.box(Vector3(0.012, 0.075, 0.03), 0.005, 0.002), Vector3(side * 0.056, 0.09, 0.0), _tilt(Vector3.BACK, side * 0.3), 0.004))
		parts.append(_p(_c("2a2428", 0.3), ShapeKit.box(Vector3(0.022, 0.008, 0.03), 0.003, 0.001), Vector3(side * 0.02, 0.004, 0.018), Basis.IDENTITY, 0.002))
	return _moved(parts, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO))


static func _penguin_rock() -> Dictionary:
	var parts := [
		_p(_c("3a90c8", 0.6), ShapeKit.cylinder(0.22, 0.22, 0.02, 28), Vector3(0, 0.01, 0)),
		_p(_c("f4fbff", 0.3), ShapeKit.torus(0.17, 0.195, 24, 4), Vector3(0, 0.022, 0), Basis.IDENTITY, 0.0),
		_p(_c("f2e6c8", 0.2), ShapeKit.sphere(0.12, 0.05, 16), Vector3(0.05, 0.02, 0.05), Basis.IDENTITY, 0.006),
		_p(_c("a8a4a0", 0.25), ShapeKit.sphere(0.13, 0.17, 16), Vector3(-0.04, 0.06, -0.04), Basis.from_scale(Vector3(1.2, 1.0, 1.0)), 0.01),
		_p(_c("98948e", 0.25), ShapeKit.sphere(0.07, 0.08, 12), Vector3(0.1, 0.035, -0.08), Basis.IDENTITY, 0.008),
	]
	parts.append_array(_moved(_penguin_parts(1.45, false), Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.05, 0.135, -0.03))))
	parts.append_array(_moved(_penguin_parts(1.45, true), Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.13, 0.03, 0.09))))
	var waddle := _moved(_penguin_parts(1.45, false), Transform3D(Basis(Vector3.UP, -0.5), Vector3.ZERO))
	var face := Transform3D(Basis(Vector3.UP, -0.2) * Basis.from_scale(Vector3.ONE * 1.2), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims([{"at": Vector3(0.11, 0.02, 0.07), "parts": waddle, "anim": {"kind": "rock", "amount": 0.12, "speed": 3.0}}], face)}


static func _gable_farmhouse() -> Dictionary:
	var white := _c("fbfaf4", 0.3)
	var green := _c("2a6a4a", 0.35)
	var parts := [_p(_c("8cc060", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.205, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	parts.append(_block(white, Vector3(0.28, 0.1, 0.12), Vector3(0, 0.035, -0.03)))
	parts.append(_p(_c("b08a50", 0.2), WorldArenas.roof_maker(0.15, 0.07, [[0.07, 0.085]]), Vector3(0, 0.135, -0.03), Basis.IDENTITY, 0.008))
	var gable := PackedVector2Array()
	for p: Vector2 in WorldArenas.farm_gable(0.11, 0.12):
		gable.append(p)
	parts.append(_p(white, ShapeKit.prism(gable, 0.02, 0.003), Vector3(0, 0.125, 0.034), Basis.IDENTITY, 0.006))
	parts.append(_p(green, ShapeKit.cylinder(0.012, 0.012, 0.006, 12), Vector3(0, 0.188, 0.045), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	parts.append(_p(_c("6a3a1e", 0.3), ShapeKit.box(Vector3(0.03, 0.06, 0.004), 0.004, 0.001), Vector3(0, 0.065, 0.031), Basis.IDENTITY, 0.0))
	for x: float in [-0.095, -0.05, 0.05, 0.095]:
		parts.append(_p(_c("2a3440", 0.5), ShapeKit.box(Vector3(0.022, 0.03, 0.004), 0.002, 0.0), Vector3(x, 0.09, 0.031), Basis.IDENTITY, 0.0))
		for side: float in [-1.0, 1.0]:
			parts.append(_p(green, ShapeKit.box(Vector3(0.01, 0.032, 0.004), 0.002, 0.0), Vector3(x + side * 0.017, 0.09, 0.032), Basis.IDENTITY, 0.0))
	# An oak beside the house and a little aloe in front.
	parts.append(_limb(_c("5a4434", 0.3), Vector3(0.16, 0.03, -0.1), Vector3(0.16, 0.2, -0.1), 0.012, 0.009, 7, 0.005))
	for k in 3:
		var ang := TAU * k / 3.0 + 0.3
		parts.append(_p(_c(["3a7a3a", "4a8a42", "3a7a3a"][k], 0.2), ShapeKit.sphere(0.06, 0.055, 12), Vector3(0.16 + cos(ang) * 0.035, 0.24 + (k % 2) * 0.02, -0.1 + sin(ang) * 0.035), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("4a8a42", 0.2), ShapeKit.sphere(0.055, -1.0, 12), Vector3(0.16, 0.29, -0.1), Basis.IDENTITY, 0.006))
	for k in 6:
		var ang := TAU * k / 6.0
		parts.append(_p(_c("6a9a8a", 0.2), ShapeKit.cone(0.008, 0.05, 4), Vector3(-0.13 + cos(ang) * 0.012, 0.055, 0.1 + sin(ang) * 0.012), _tilt(Vector3(-sin(ang), 0, cos(ang)), 0.6), 0.003))
	parts.append(_limb(_c("6a9a8a", 0.2), Vector3(-0.13, 0.05, 0.1), Vector3(-0.13, 0.12, 0.1), 0.003, 0.003, 4, 0.0))
	parts.append(_p(_c("f0702a", 0.3), ShapeKit.cone(0.008, 0.03, 6), Vector3(-0.13, 0.135, 0.1), Basis.IDENTITY, 0.003))
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.6), Vector3.ZERO))}


static func _king_protea() -> Dictionary:
	var parts := [_p(_c("c8643a", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.095, 0.11), Vector2(0.105, 0.12), Vector2(0.0, 0.12)]), 22), Vector3.ZERO, Basis.IDENTITY, 0.008),
		_p(_c("a84a2a", 0.3), ShapeKit.torus(0.094, 0.108, 22, 4), Vector3(0, 0.12, 0), Basis.IDENTITY, 0.004),
		_p(_c("4a3428", 0.2), ShapeKit.cylinder(0.092, 0.092, 0.01, 20), Vector3(0, 0.116, 0), Basis.IDENTITY, 0.0)]
	parts.append(_limb(_c("6a8a5a", 0.3), Vector3(0, 0.12, 0), Vector3(0.01, 0.34, 0.0), 0.009, 0.008, 6, 0.004))
	for k in 6:
		var ang := TAU * k / 6.0 + 0.4
		var out := Vector3(cos(ang), 0, sin(ang))
		var at := Vector3(0.005, 0.16 + k * 0.03, 0.0)
		parts.append(_p(_c("6a8a6a" if k % 2 == 0 else "7a9a7a", 0.2), ShapeKit.sphere(0.022, 0.075, 8), at + out * 0.04, Basis(Vector3.UP, -ang) * _tilt(Vector3.BACK, -1.15) * Basis.from_scale(Vector3(1.0, 1.0, 0.35)), 0.004))
	# The flower head: a crown of pointed pink bracts round a pale silky cone.
	var bloom: Array = []
	for k in 14:
		var ang := TAU * k / 14.0
		var out := Vector3(cos(ang), 0, sin(ang))
		var tilt := Basis(Vector3.UP, -ang + PI / 2.0) * _tilt(Vector3.RIGHT, 0.75)
		bloom.append(_p(_c("e8507a", 0.4), ShapeKit.prism(PackedVector2Array([Vector2(-0.024, 0.0), Vector2(0.024, 0.0), Vector2(0.0, 0.11)]), 0.008, 0.003), out * 0.055 + Vector3(0, -0.01, 0), tilt, 0.004))
	for k in 10:
		var ang := TAU * (k + 0.5) / 10.0
		var out := Vector3(cos(ang), 0, sin(ang))
		var tilt := Basis(Vector3.UP, -ang + PI / 2.0) * _tilt(Vector3.RIGHT, 0.45)
		bloom.append(_p(_c("f6a0b8", 0.4), ShapeKit.prism(PackedVector2Array([Vector2(-0.02, 0.0), Vector2(0.02, 0.0), Vector2(0.0, 0.09)]), 0.008, 0.003), out * 0.04 + Vector3(0, 0.0, 0), tilt, 0.004))
	bloom.append(_p(_c("f8e8e0", 0.3), ShapeKit.sphere(0.05, 0.075, 14), Vector3(0, 0.035, 0), Basis.IDENTITY, 0.006))
	for k in 12:
		var ang := TAU * k / 12.0
		bloom.append(_p(_c("d84a7a", 0.3), ShapeKit.sphere(0.005, -1.0, 4), Vector3(cos(ang) * 0.03, 0.06, sin(ang) * 0.03), Basis.IDENTITY, 0.0))
	bloom.append(_p(_c("6a8a5a", 0.3), ShapeKit.sphere(0.05, 0.03, 12), Vector3(0, -0.02, 0), Basis.IDENTITY, 0.004))
	var turn := Transform3D(Basis(Vector3.UP, -0.2) * Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO)
	return {"parts": _moved(parts, turn), "anims": _moved_anims([{"at": Vector3(0.01, 0.37, 0.0), "parts": _moved(bloom, Transform3D(_tilt(Vector3.RIGHT, 0.35), Vector3.ZERO)), "anim": {"kind": "sway", "amount": 0.06, "speed": 1.0}}], turn)}


# --- South Africa: decors -------------------------------------------------------------------------

static func _rooibos_rusks() -> Dictionary:
	var parts := [_p(_c("f6f2ea", 0.5), ShapeKit.cylinder(0.13, 0.12, 0.01, 26), Vector3(0, 0.005, 0), Basis.from_scale(Vector3(1.2, 1.0, 0.9)), 0.006),
		_p(_c("e8507a", 0.4), ShapeKit.torus(0.115, 0.125, 26, 3), Vector3(0, 0.011, 0), Basis.from_scale(Vector3(1.2, 1.0, 0.9)), 0.0)]
	# A glass mug of red-amber rooibos with a slice of lemon, steaming.
	var mug := Vector3(-0.06, 0.01, -0.02)
	parts.append(_p(_c("c84a1a", 0.6, 0.0, 0.92), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.033, 0.0), Vector2(0.035, 0.062), Vector2(0.0, 0.062)]), 18), mug, Basis.IDENTITY, 0.0))
	parts.append(_p(_c("f6fbff", 0.9, 0.0, 0.45), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.038, 0.0), Vector2(0.04, 0.075), Vector2(0.0, 0.075)]), 18), mug, Basis.IDENTITY, 0.006))
	parts.append(_p(_c("f6fbff", 0.9, 0.0, 0.6), ShapeKit.torus(0.016, 0.023, 12, 4), mug + Vector3(-0.044, 0.038, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.004))
	parts.append(_p(_c("f6d040", 0.4), ShapeKit.cylinder(0.018, 0.018, 0.004, 12), mug + Vector3(0.025, 0.074, 0), _tilt(Vector3.BACK, 1.2), 0.003))
	# Rusks: long rough biscuits, two leaning in a jar and three on the plate, and a honey pot.
	for k in 3:
		parts.append(_p(_c("d8a868", 0.3), ShapeKit.box(Vector3(0.026, 0.024, 0.09), 0.006, 0.003), Vector3(0.05 + k * 0.004, 0.024 + k * 0.024, 0.02 + k * 0.006), Basis(Vector3.UP, 0.4 + k * 0.25), 0.004))
		for n in 4:
			parts.append(_p(_c("b88a48", 0.2), ShapeKit.sphere(0.003, -1.0, 4), Vector3(0.05 + k * 0.004, 0.036 + k * 0.024, 0.02 + k * 0.006) + Basis(Vector3.UP, 0.4 + k * 0.25) * Vector3(0.0, 0.0, -0.03 + n * 0.02), Basis.IDENTITY, 0.0))
	var jar := Vector3(0.02, 0.01, -0.08)
	parts.append(_p(_c("f6c838", 0.6, 0.0, 0.9), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.03, 0.03), Vector2(0.022, 0.05), Vector2(0.0, 0.05)]), 16), jar, Basis.IDENTITY, 0.005))
	parts.append(_p(_c("e8507a", 0.3), ShapeKit.cylinder(0.02, 0.02, 0.01, 14), jar + Vector3(0, 0.055, 0), Basis.IDENTITY, 0.003))
	return {"parts": parts, "anims": DecorLibrary._steam(mug + Vector3(0, 0.085, 0), 0.55)}


static func _koeksisters() -> Dictionary:
	var parts := [_p(_c("f6f2ea", 0.5), ShapeKit.cylinder(0.13, 0.115, 0.012, 28), Vector3(0, 0.006, 0), Basis.IDENTITY, 0.006),
		_p(_c("2a6a4a", 0.4), ShapeKit.torus(0.112, 0.124, 28, 3), Vector3(0, 0.013, 0), Basis.IDENTITY, 0.0)]
	# Twisted, syrup-glazed plaits of fried dough piled on the plate.
	var spots := [[Vector3(-0.05, 0.026, -0.03), 0.3], [Vector3(0.04, 0.026, -0.04), 1.6], [Vector3(-0.03, 0.026, 0.05), 2.4], [Vector3(0.05, 0.026, 0.045), -0.4], [Vector3(0.0, 0.05, 0.0), 0.9]]
	for sp: Array in spots:
		var basis := Basis(Vector3.UP, sp[1])
		# A plait: two strands of dough crossing over and under each other along its length.
		for n in 6:
			var x := -0.035 + n * 0.014
			var side := 1.0 if n % 2 == 0 else -1.0
			parts.append(_p(_c("b8661c" if n % 2 == 0 else "c87a26", 0.9), ShapeKit.sphere(0.011, 0.016, 8), sp[0] + basis * Vector3(x, 0.006, side * 0.006), basis * Basis(Vector3.UP, side * 0.7) * Basis.from_scale(Vector3(1.6, 1.0, 1.0)), 0.004))
		parts.append(_p(_c("e8a850", 0.9), ShapeKit.sphere(0.004, -1.0, 4), sp[0] + basis * Vector3(-0.01, 0.016, 0.0), Basis.IDENTITY, 0.0))
	# A little jug of syrup and a scatter of coconut.
	var jug := Vector3(0.1, 0.012, -0.09)
	parts.append(_p(_c("f6f2ea", 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.026, 0.03), Vector2(0.018, 0.045), Vector2(0.0, 0.045)]), 16), jug, Basis.IDENTITY, 0.005))
	parts.append(_p(_c("f6f2ea", 0.5), ShapeKit.torus(0.01, 0.015, 10, 4), jug + Vector3(-0.025, 0.025, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.003))
	for k in 10:
		parts.append(_p(_c("fbf8f0", 0.2), ShapeKit.box(Vector3(0.006, 0.002, 0.003), 0.001, 0.0), Vector3(-0.06 + _bit_hash(k, 7) * 0.12, 0.068 - (k % 3) * 0.015, -0.05 + _bit_hash(k, 9) * 0.1), Basis(Vector3.UP, k), 0.0))
	return {"parts": parts}


# --- Ghana: toppers -------------------------------------------------------------------------------

static func _cocoa_tree() -> Dictionary:
	var bark := _c("6a4a34", 0.25)
	var parts := [_p(_c("8a6a3a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.165, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	parts.append(_limb(bark, Vector3(0.0, 0.03, 0.0), Vector3(0.015, 0.36, 0.0), 0.028, 0.022, 9, 0.007))
	for tip: Vector3 in [Vector3(-0.12, 0.44, 0.03), Vector3(0.12, 0.45, -0.02), Vector3(0.02, 0.48, -0.1)]:
		parts.append(_limb(bark, Vector3(0.015, 0.34, 0.0), tip, 0.016, 0.01, 7, 0.005))
	var leaves := ["2f7a3a", "3a8a42", "2a6a34", "a8583a"]
	for k in 9:
		var ang := TAU * k / 9.0
		var at := Vector3(cos(ang) * 0.12, 0.47 + (k % 3) * 0.035, sin(ang) * 0.11)
		parts.append(_p(_c(leaves[k % 4], 0.5), ShapeKit.sphere(0.034, 0.016, 10), at, Basis(Vector3.UP, -ang) * _tilt(Vector3.BACK, -0.35) * Basis.from_scale(Vector3(2.4, 1.0, 1.0)), 0.004))
	parts.append(_p(_c("2f7a3a", 0.4), ShapeKit.sphere(0.1, 0.07, 14), Vector3(0.0, 0.5, 0.0), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("3a8a42", 0.4), ShapeKit.sphere(0.07, 0.05, 12), Vector3(0.02, 0.56, -0.02), Basis.IDENTITY, 0.006))
	# Ridged pods growing straight from the trunk and boughs.
	var pods := [["f2b420", Vector3(0.03, 0.14, 0.03), 0.3], ["f07a1a", Vector3(-0.03, 0.22, 0.02), -0.4], ["8a2a3a", Vector3(0.03, 0.29, -0.02), 0.5],
		["f2b420", Vector3(-0.08, 0.4, 0.03), -0.6], ["f07a1a", Vector3(0.09, 0.4, 0.0), 0.6]]
	for pod: Array in pods:
		var at: Vector3 = pod[1]
		var lean := _tilt(Vector3.BACK, pod[2])
		parts.append(_p(_c(pod[0], 0.45), ShapeKit.sphere(0.026, 0.085, 12), at, lean, 0.005))
		for k in 4:
			var ang := TAU * k / 4.0 + 0.4
			parts.append(_p(_c("6a3a1e", 0.3), ShapeKit.capsule(0.003, 0.07, 4), at + lean * Vector3(cos(ang) * 0.024, 0.0, sin(ang) * 0.024), lean, 0.0))
		parts.append(_limb(_c("5a7a3a", 0.3), at + lean * Vector3(0, 0.042, 0), at + lean * Vector3(0, 0.058, 0), 0.005, 0.004, 5, 0.0))
	# A little mat of cocoa beans drying at its foot.
	parts.append(_p(_c("d8b878", 0.2), ShapeKit.box(Vector3(0.12, 0.09, 0.006), 0.006, 0.002), Vector3(0.1, 0.038, 0.09), _tilt(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, 0.3), 0.004))
	for k in 12:
		parts.append(_p(_c("6a3a22", 0.4), ShapeKit.sphere(0.008, 0.007, 6), Vector3(0.06 + _bit_hash(k, 2) * 0.08, 0.044, 0.065 + _bit_hash(k, 5) * 0.05), Basis.from_scale(Vector3(1.4, 1.0, 1.0)), 0.0))
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO))}


static func _painted_canoe() -> Dictionary:
	var parts := [
		_p(_c("3aa8c8", 0.6), ShapeKit.cylinder(0.24, 0.24, 0.02, 28), Vector3(0, 0.01, 0)),
		_p(_c("f4fbff", 0.3), ShapeKit.torus(0.18, 0.205, 24, 4), Vector3(0, 0.022, 0), Basis.IDENTITY, 0.0),
		_p(_c("f2e0b0", 0.2), ShapeKit.sphere(0.1, 0.04, 14), Vector3(-0.12, 0.02, -0.1), Basis.IDENTITY, 0.006),
	]
	# A palm on the little spit of sand behind the canoe.
	var _crown := _topper_palm(parts, Vector3(-0.13, 0.03, -0.11), 0.46, 0.08)
	var hull := _c("8a5a34", 0.3)
	var outline := PackedVector2Array()
	for p: Vector2 in WorldArenas.canoe_outline(0.4, 0.05):
		outline.append(p)
	var boat: Array = [
		_p(hull, ShapeKit.prism(outline, 0.07, 0.006), Vector3.ZERO, Basis.IDENTITY, 0.006),
		_p(_c("2a2220", 0.3), ShapeKit.box(Vector3(0.34, 0.014, 0.072), 0.003, 0.0), Vector3(0, 0.007, 0), Basis.IDENTITY, 0.0),
		_p(_c("5a3a22", 0.2), ShapeKit.box(Vector3(0.33, 0.004, 0.056), 0.001, 0.0), Vector3(0, 0.051, 0), Basis.IDENTITY, 0.0),
	]
	var bands := [["f6c020", 0.038, 0.012], ["d8342a", 0.025, 0.009]]
	for side: float in [-1.0, 1.0]:
		for b: Array in bands:
			boat.append(_p(_c(b[0], 0.4), ShapeKit.box(Vector3(0.34, b[2], 0.003), 0.001, 0.0), Vector3(0, b[1], side * 0.0365), Basis.IDENTITY, 0.0))
		for k in 5:
			boat.append(_p(_c("fbfaf4", 0.4), ShapeKit.box(Vector3(0.012, 0.012, 0.003), 0.002, 0.0), Vector3(-0.12 + k * 0.06, 0.025, side * 0.0375), _tilt(Vector3.BACK, PI / 4.0), 0.0))
		boat.append(_p(_c("2a5ac8", 0.4), ShapeKit.box(Vector3(0.03, 0.02, 0.003), 0.003, 0.0), Vector3(0.19, 0.045, side * 0.034), _tilt(Vector3.BACK, -1.1), 0.0))
	for k in 2:
		boat.append(_p(hull, ShapeKit.box(Vector3(0.014, 0.008, 0.07), 0.002, 0.0), Vector3(-0.08 + k * 0.16, 0.054, 0), Basis.IDENTITY, 0.003))
	boat.append(_p(_c("2a6a5a", 0.2), ShapeKit.capsule(0.018, 0.09, 8), Vector3(0.02, 0.066, 0), _tilt(Vector3.BACK, PI / 2.0), 0.004))
	for k in 3:
		boat.append(_p(_c("f07a1a", 0.3), ShapeKit.sphere(0.008, -1.0, 6), Vector3(-0.01 + k * 0.022, 0.085, 0.006), Basis.IDENTITY, 0.002))
	# A paddle standing up and a pole with a net hung out to dry.
	boat.append(_limb(_c("c8a070", 0.3), Vector3(-0.1, 0.05, 0.02), Vector3(-0.08, 0.3, 0.02), 0.004, 0.004, 6, 0.003))
	boat.append(_p(_c("c8a070", 0.3), ShapeKit.box(Vector3(0.026, 0.06, 0.006), 0.01, 0.002), Vector3(-0.078, 0.33, 0.02), _tilt(Vector3.BACK, -0.08), 0.004))
	boat.append(_limb(_c("c8a070", 0.3), Vector3(0.12, 0.05, -0.02), Vector3(0.07, 0.28, -0.02), 0.004, 0.004, 6, 0.003))
	boat.append(_p(_c("c8a070", 0.3), ShapeKit.box(Vector3(0.026, 0.06, 0.006), 0.01, 0.002), Vector3(0.064, 0.305, -0.02), _tilt(Vector3.BACK, 0.2), 0.004))
	var turn := Transform3D(Basis(Vector3.UP, -0.45) * Basis.from_scale(Vector3.ONE * 1.35), Vector3(0.03, 0.015, 0.05))
	var face := Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims([{"at": turn.origin, "parts": _moved(boat, Transform3D(turn.basis, Vector3.ZERO)), "anim": {"kind": "rock", "amount": 0.05, "speed": 1.4}}], face)}


static func _gourd_xylophone() -> Dictionary:
	var wood := _c("8a5a2a", 0.3)
	var parts := [_plinth("c8a060", 0.15, 0.04)]
	# A slanting frame on four legs, wooden keys across it shortest to longest, and a gourd hanging
	# under each key.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			parts.append(_limb(wood, Vector3(sx * 0.12, 0.04, sz * 0.06), Vector3(sx * 0.12, 0.2 + sz * 0.03, sz * 0.05), 0.006, 0.006, 6, 0.004))
	var slope := _tilt(Vector3.RIGHT, 0.3)
	for sz: float in [-1.0, 1.0]:
		parts.append(_p(wood, ShapeKit.box(Vector3(0.28, 0.014, 0.014), 0.003, 0.001), Vector3(0, 0.205, sz * 0.05) + Vector3(0, sz * 0.015, 0), Basis.IDENTITY, 0.004))
	for k in 9:
		var x := -0.11 + k * 0.0275
		var length := 0.13 - k * 0.006
		parts.append(_p(_c("c8843a" if k % 2 == 0 else "b8742e", 0.5), ShapeKit.box(Vector3(0.022, 0.012, length), 0.004, 0.002), Vector3(x, 0.222, 0.0), slope, 0.004))
		var r := 0.03 - k * 0.0018
		parts.append(_p(_c("d8a848" if k % 2 == 0 else "c89838", 0.4), ShapeKit.sphere(r, r * 2.1, 12), Vector3(x, 0.17 - r, 0.0), Basis.IDENTITY, 0.004))
	# Two mallets bouncing on the keys.
	var anims: Array = []
	for k in 2:
		var mallet := [
			_limb(_c("e8d0a0", 0.3), Vector3.ZERO, Vector3(0.0, 0.14, 0.07), 0.004, 0.004, 6, 0.003),
			_p(_c("2a2420", 0.4), ShapeKit.sphere(0.015, -1.0, 8), Vector3.ZERO, Basis.IDENTITY, 0.004),
		]
		anims.append({"at": Vector3(-0.05 + k * 0.1, 0.245, 0.0), "parts": mallet, "anim": {"kind": "nod", "amount": 0.35, "speed": 7.0, "phase": 0.0 if k == 0 else PI}})
	var turn := Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 1.85), Vector3.ZERO)
	return {"parts": _moved(parts, turn), "anims": _moved_anims(anims, turn)}


# --- Ghana: decors --------------------------------------------------------------------------------

static func _kelewele() -> Dictionary:
	var parts := [_p(_c("f6f0e2", 0.4), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.09, 0.04), Vector2(0.1, 0.05), Vector2(0.0, 0.05)]), 24), Vector3(-0.02, 0.0, 0.0), Basis.IDENTITY, 0.007),
		_p(_c("1a7a7a", 0.4), ShapeKit.torus(0.092, 0.104, 24, 3), Vector3(-0.02, 0.048, 0.0), Basis.IDENTITY, 0.0)]
	# Cubes of spicy fried plantain heaped in the bowl, peanuts and a toothpick.
	for k in 16:
		var ang := k * 2.3
		var r := 0.012 + _bit_hash(k, 1) * 0.06
		var at := Vector3(-0.02 + cos(ang) * r, 0.058 + (0.06 - r) * 0.35 + (k % 3) * 0.006, sin(ang) * r)
		parts.append(_p(_c("d8701e" if k % 3 != 0 else "c8501a", 0.45), ShapeKit.box(Vector3(0.022, 0.02, 0.022), 0.005, 0.003), at, Basis(Vector3.UP, k * 0.7) * _tilt(Vector3.RIGHT, k * 0.3), 0.004))
	for k in 8:
		parts.append(_p(_c("c8a070", 0.3), ShapeKit.sphere(0.006, 0.009, 6), Vector3(0.09 + (k % 3) * 0.014, 0.006, -0.06 + (k / 3) * 0.016), Basis(Vector3.UP, k), 0.002))
	parts.append(_limb(_c("e8d0a0", 0.3), Vector3(-0.02, 0.07, 0.0), Vector3(0.0, 0.12, 0.02), 0.002, 0.002, 4, 0.0))
	return {"parts": parts}


static func _fufu_soup() -> Dictionary:
	var parts := [_p(_c("f6f0e2", 0.5), ShapeKit.cylinder(0.14, 0.12, 0.012, 28), Vector3(0, 0.006, 0), Basis.IDENTITY, 0.006)]
	# A bowl of red-orange light soup with a smooth white fufu ball, fish and garden eggs.
	var at := Vector3(-0.02, 0.012, 0.0)
	parts.append(_p(_c("2a6a8a", 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.1, 0.045), Vector2(0.104, 0.06), Vector2(0.0, 0.06)]), 26), at, Basis.IDENTITY, 0.007))
	parts.append(_p(_c("fbfaf4", 0.4), ShapeKit.torus(0.096, 0.106, 26, 3), at + Vector3(0, 0.058, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("d8501e", 0.6), ShapeKit.cylinder(0.095, 0.095, 0.006, 24), at + Vector3(0, 0.056, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("fbf6ea", 0.4), ShapeKit.sphere(0.045, 0.06, 18), at + Vector3(0, 0.07, 0), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("a8703a", 0.4), ShapeKit.sphere(0.02, 0.016, 10), at + Vector3(0.055, 0.062, 0.03), Basis.from_scale(Vector3(1.8, 1.0, 1.0)), 0.004))
	for k in 2:
		parts.append(_p(_c("f6f2d8", 0.4), ShapeKit.sphere(0.014, 0.02, 10), at + Vector3(-0.05, 0.062, -0.04 + k * 0.03), Basis.IDENTITY, 0.003))
	for k in 8:
		parts.append(_p(_c("f6a040", 0.5), ShapeKit.sphere(0.004, -1.0, 4), at + Vector3(-0.06 + _bit_hash(k, 3) * 0.12, 0.06, -0.06 + _bit_hash(k, 6) * 0.12), Basis.IDENTITY, 0.0))
	# Two little garden eggs and a pepper beside the bowl.
	for k in 2:
		parts.append(_p(_c("f6f0d0", 0.5), ShapeKit.sphere(0.018, 0.024, 10), Vector3(0.1 + k * 0.03, 0.024, 0.07), Basis.IDENTITY, 0.004))
		parts.append(_p(_c("4a8a3a", 0.3), ShapeKit.cone(0.008, 0.008, 5), Vector3(0.1 + k * 0.03, 0.04, 0.07), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("d8302a", 0.5), ShapeKit.sphere(0.012, 0.03, 8), Vector3(0.11, 0.018, -0.07), _tilt(Vector3.BACK, PI / 2.0), 0.003))
	return {"parts": parts, "anims": DecorLibrary._steam(at + Vector3(0, 0.11, 0), 0.6)}


# --- Ethiopia: toppers ----------------------------------------------------------------------------

## A gelada sitting up facing +z: a long golden mane over its shoulders, a dark face with a pale
## muzzle and the red patch on its chest.
static func _gelada_parts() -> Dictionary:
	var fur := _c("8a6440", 0.2)
	var mane := _c("c8985a", 0.15)
	var body := [
		_p(fur, ShapeKit.sphere(0.075, 0.13, 14), Vector3(0, 0.07, 0), Basis.IDENTITY, 0.008),
		_p(mane, ShapeKit.sphere(0.088, 0.1, 14), Vector3(0, 0.135, -0.012), Basis.IDENTITY, 0.008),
		_p(mane, ShapeKit.sphere(0.07, 0.13, 12), Vector3(0, 0.1, -0.04), Basis.IDENTITY, 0.006),
		_p(_c("e83a3a", 0.3), ShapeKit.sphere(0.02, 0.026, 10), Vector3(0, 0.116, 0.07), Basis.from_scale(Vector3(1.0, 1.0, 0.4)), 0.003),
		_p(_c("e83a3a", 0.3), ShapeKit.sphere(0.024, 0.03, 10), Vector3(0, 0.088, 0.07), Basis.from_scale(Vector3(1.0, 1.0, 0.4)), 0.003),
		_p(_c("f6c0b0", 0.2), ShapeKit.sphere(0.008, 0.016, 6), Vector3(0, 0.1, 0.078), Basis.from_scale(Vector3(1.0, 1.0, 0.4)), 0.0),
	]
	for side: float in [-1.0, 1.0]:
		body.append(_limb(fur, Vector3(side * 0.06, 0.1, 0.02), Vector3(side * 0.045, 0.02, 0.06), 0.016, 0.013, 7, 0.005))
		body.append(_p(_c("3a2a24", 0.3), ShapeKit.sphere(0.014, 0.012, 6), Vector3(side * 0.045, 0.016, 0.066), Basis.IDENTITY, 0.003))
		body.append(_p(fur, ShapeKit.sphere(0.03, 0.022, 8), Vector3(side * 0.04, 0.012, 0.045), Basis.from_scale(Vector3(1.0, 1.0, 1.5)), 0.004))
	body.append(_limb(fur, Vector3(0.0, 0.02, -0.06), Vector3(0.05, 0.005, -0.14), 0.012, 0.008, 6, 0.004))
	body.append(_limb(fur, Vector3(0.05, 0.005, -0.14), Vector3(0.09, 0.005, -0.18), 0.008, 0.006, 6, 0.003))
	body.append(_p(_c("6a4a2a", 0.3), ShapeKit.sphere(0.014, 0.03, 6), Vector3(0.095, 0.008, -0.19), Basis.IDENTITY, 0.003))
	var head := [
		_p(mane, ShapeKit.sphere(0.05, 0.05, 12), Vector3(0, 0.0, -0.008), Basis.IDENTITY, 0.006),
		_p(_c("3a2a24", 0.3), ShapeKit.sphere(0.034, 0.04, 10), Vector3(0, -0.004, 0.028), Basis.IDENTITY, 0.004),
		_p(_c("5a4034", 0.3), ShapeKit.sphere(0.02, 0.018, 8), Vector3(0, -0.018, 0.055), Basis.IDENTITY, 0.003),
		_p(_c("fbfaf4", 0.2), ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.014, 0.008, 0.055), Basis.IDENTITY, 0.0),
		_p(_c("fbfaf4", 0.2), ShapeKit.sphere(0.008, -1.0, 6), Vector3(-0.014, 0.008, 0.055), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 4), Vector3(0.014, 0.008, 0.062), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 4), Vector3(-0.014, 0.008, 0.062), Basis.IDENTITY, 0.0),
	]
	return {"body": body, "head": head, "neck": Vector3(0, 0.205, 0.012)}


static func _gelada() -> Dictionary:
	var parts := [_p(_c("7ab050", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.18, 0.0), Vector2(0.175, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012),
		_p(_c("9a8a78", 0.25), ShapeKit.sphere(0.14, 0.13, 14), Vector3(-0.01, 0.06, -0.01), Basis.from_scale(Vector3(1.15, 1.0, 1.0)), 0.01),
		_p(_c("8a7a6a", 0.25), ShapeKit.sphere(0.06, 0.06, 10), Vector3(0.12, 0.03, 0.06), Basis.IDENTITY, 0.007)]
	for k in 7:
		var ang := TAU * k / 7.0 + 0.3
		parts.append(_p(_c("6aa044" if k % 2 == 0 else "8ab850", 0.2), ShapeKit.cone(0.008, 0.07, 4), Vector3(cos(ang) * 0.15, 0.06, sin(ang) * 0.14), _tilt(Vector3(sin(ang), 0, -cos(ang)), 0.35), 0.003))
	parts.append(_p(_c("f6d040", 0.3), ShapeKit.sphere(0.01, -1.0, 6), Vector3(-0.13, 0.05, 0.08), Basis.IDENTITY, 0.002))
	parts.append(_p(_c("f6d040", 0.3), ShapeKit.sphere(0.01, -1.0, 6), Vector3(0.14, 0.05, -0.07), Basis.IDENTITY, 0.002))
	var g := _gelada_parts()
	var seat := Transform3D(Basis.from_scale(Vector3.ONE * 1.6), Vector3(-0.01, 0.12, -0.01))
	parts.append_array(_moved(g["body"], seat))
	# A stalk of grass in its hand.
	parts.append_array(_moved([_limb(_c("8ab850", 0.2), Vector3(0.045, 0.02, 0.07), Vector3(0.07, 0.12, 0.1), 0.003, 0.002, 4, 0.0)], seat))
	var face := Transform3D(Basis(Vector3.UP, -0.35) * Basis.from_scale(Vector3.ONE * 1.2), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims([{"at": seat * (g["neck"] as Vector3), "parts": _moved(g["head"], Transform3D(seat.basis, Vector3.ZERO)), "anim": {"kind": "turn", "amount": 0.35, "speed": 0.8}}], face)}


static func _mesob_basket() -> Dictionary:
	var straw := _c("e0c080", 0.2)
	var dyes := ["a82a6a", "f0b030", "5a2a7a", "2a8a4a"]
	var parts := [_p(_c("f2ead8", 0.2), ShapeKit.cylinder(0.16, 0.17, 0.02, 24), Vector3(0, 0.01, 0))]
	# The foot, the round bowl and the tall cone of a lid, woven in bands with zigzags of colour.
	parts.append(_p(straw, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.06, 0.06), Vector2(0.06, 0.1), Vector2(0.14, 0.17), Vector2(0.15, 0.2), Vector2(0.0, 0.2)]), 24), Vector3(0, 0.02, 0), Basis.IDENTITY, 0.008))
	parts.append(_p(straw, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.152, 0.0), Vector2(0.14, 0.06), Vector2(0.1, 0.16), Vector2(0.05, 0.27), Vector2(0.03, 0.31), Vector2(0.0, 0.32)]), 24), Vector3(0, 0.22, 0), Basis.IDENTITY, 0.008))
	parts.append(_p(_c(dyes[0], 0.3), ShapeKit.sphere(0.03, 0.04, 10), Vector3(0, 0.55, 0), Basis.IDENTITY, 0.004))
	var bands := [[0.06, 0.06, 18], [0.17, 0.142, 22], [0.24, 0.146, 22], [0.3, 0.13, 20], [0.38, 0.095, 16], [0.46, 0.064, 12]]
	for k in bands.size():
		var y: float = bands[k][0]
		var r: float = bands[k][1]
		var count: int = bands[k][2]
		var col: String = dyes[k % dyes.size()]
		parts.append(_p(_c(col, 0.3), ShapeKit.cylinder(r + 0.004, r + 0.004, 0.016, 24), Vector3(0, 0.02 + y, 0), Basis.IDENTITY, 0.0))
		for n in count:
			var ang := TAU * (n + 0.5 * (k % 2)) / count
			parts.append(_p(_c(dyes[(k + 1) % dyes.size()], 0.3), ShapeKit.prism(PackedVector2Array([Vector2(-0.008, 0.0), Vector2(0.008, 0.0), Vector2(0.0, 0.016)]), 0.004, 0.0), Vector3(cos(ang) * (r + 0.006), 0.03 + y, sin(ang) * (r + 0.006)), Basis(Vector3.UP, -ang + PI / 2.0), 0.0))
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, 0.2) * Basis.from_scale(Vector3.ONE * 1.2), Vector3.ZERO))}


static func _highland_hut() -> Dictionary:
	var parts := [_p(_c("7ab050", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.205, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	parts.append(_post(_c("c8885a", 0.2), 0.1, 0.13, Vector3(0, 0.035, 0), 22))
	parts.append(_p(_c("a82a6a", 0.3), ShapeKit.cylinder(0.102, 0.104, 0.022, 22), Vector3(0, 0.055, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("c8a060", 0.2), ShapeKit.cylinder(0.006, 0.145, 0.2, 22), Vector3(0, 0.27, 0), Basis.IDENTITY, 0.01))
	parts.append(_p(_c("9a7840", 0.2), ShapeKit.torus(0.13, 0.15, 22, 3), Vector3(0, 0.172, 0), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("6a3a24", 0.3), ShapeKit.sphere(0.018, 0.022, 10), Vector3(0, 0.38, 0), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("2a1c16", 0.2), ShapeKit.box(Vector3(0.05, 0.08, 0.01), 0.02, 0.002), Vector3(0, 0.075, 0.097), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("6a4a2a", 0.3), ShapeKit.box(Vector3(0.07, 0.012, 0.016), 0.003, 0.001), Vector3(0, 0.122, 0.1), Basis.IDENTITY, 0.003))
	for k in 18:
		var ang := TAU * k / 18.0
		if absf(ang - PI / 2.0) < 0.35:
			continue
		parts.append(_post(_c("8a6a44", 0.3), 0.004, 0.05, Vector3(cos(ang) * 0.17, 0.03, sin(ang) * 0.17), 4, Basis.IDENTITY, 0.0))
	# A eucalyptus beside it and a little coffee pot by the door.
	parts.append(_limb(_c("d8d0c0", 0.3), Vector3(-0.15, 0.03, -0.08), Vector3(-0.15, 0.42, -0.09), 0.012, 0.008, 6, 0.005))
	for k in 3:
		parts.append(_p(_c(["6a9a8a", "7aa898", "6a9a8a"][k], 0.2), ShapeKit.sphere(0.045 - k * 0.008, 0.09, 10), Vector3(-0.15, 0.36 + k * 0.07, -0.09), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("2a2220", 0.4), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.002), Vector2(0.022, 0.016), Vector2(0.008, 0.03), Vector2(0.006, 0.048), Vector2(0.0, 0.05)]), 12), Vector3(0.07, 0.035, 0.13), Basis.IDENTITY, 0.004))
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 1.45), Vector3.ZERO))}


# --- Ethiopia: decors -----------------------------------------------------------------------------

## A clay coffee pot with a round belly, a tall neck, a spout and a handle, its base at `at`.
static func _jebena_parts(at: Vector3, s: float) -> Array:
	var clay := _c("2a2220", 0.5)
	return [
		_p(clay, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.002), Vector2(0.042, 0.025), Vector2(0.034, 0.052), Vector2(0.012, 0.066), Vector2(0.01, 0.1), Vector2(0.014, 0.11), Vector2(0.0, 0.11)]), 16), at, Basis.from_scale(Vector3.ONE * s), 0.005),
		_limb(clay, at + Vector3(0.03, 0.04, 0) * s, at + Vector3(0.06, 0.07, 0) * s, 0.007 * s, 0.004 * s, 6, 0.003),
		_p(clay, ShapeKit.torus(0.014, 0.019, 10, 4), at + Vector3(-0.03, 0.065, 0) * s, _tilt(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * s), 0.003),
		_p(_c("c8a868", 0.2), ShapeKit.cylinder(0.008, 0.01, 0.025, 8), at + Vector3(0, 0.12, 0) * s, Basis.from_scale(Vector3.ONE * s), 0.003),
	]


static func _coffee_ceremony() -> Dictionary:
	var parts := [_p(_c("5aa040", 0.2), ShapeKit.cylinder(0.15, 0.15, 0.006, 26), Vector3(0, 0.003, 0), Basis.IDENTITY, 0.005)]
	for k in 10:
		parts.append(_p(_c("6ab048", 0.2), ShapeKit.box(Vector3(0.006, 0.003, 0.07), 0.001, 0.0), Vector3(-0.12 + _bit_hash(k, 1) * 0.24, 0.0075, -0.1 + _bit_hash(k, 2) * 0.2), Basis(Vector3.UP, k * 0.8), 0.0))
	# A low wooden table with six little cups.
	var table := Vector3(0.04, 0.006, -0.02)
	parts.append(_p(_c("6a4a2a", 0.3), ShapeKit.cylinder(0.075, 0.065, 0.035, 12), table + Vector3(0, 0.0175, 0), Basis.IDENTITY, 0.006))
	parts.append(_p(_c("8a6a3a", 0.3), ShapeKit.torus(0.068, 0.078, 12, 3), table + Vector3(0, 0.035, 0), Basis.IDENTITY, 0.0))
	for k in 6:
		var at := table + Vector3(-0.036 + (k % 3) * 0.036, 0.036, -0.018 + (k / 3) * 0.036)
		parts.append(_p(_c("fbfaf4", 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.009, 0.0), Vector2(0.014, 0.022), Vector2(0.0, 0.022)]), 12), at, Basis.IDENTITY, 0.003))
		parts.append(_p(_c("2a6aa8" if k % 2 == 0 else "a82a6a", 0.4), ShapeKit.torus(0.011, 0.0135, 12, 3), at + Vector3(0, 0.012, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("4a2a18", 0.4), ShapeKit.cylinder(0.012, 0.012, 0.003, 10), at + Vector3(0, 0.02, 0), Basis.IDENTITY, 0.0))
	# The clay coffee pot on a little brazier of glowing coals, and a basket of popcorn.
	var brazier := Vector3(-0.09, 0.006, 0.04)
	parts.append(_p(_c("8a4a2a", 0.3), ShapeKit.cylinder(0.035, 0.028, 0.03, 10), brazier + Vector3(0, 0.015, 0), Basis.IDENTITY, 0.005))
	parts.append(_p(_c("ff7a2a", 0.0, 1.8), ShapeKit.cylinder(0.03, 0.03, 0.004, 10), brazier + Vector3(0, 0.031, 0), Basis.IDENTITY, 0.0))
	parts.append_array(_jebena_parts(brazier + Vector3(0, 0.033, 0), 1.0))
	parts.append(_p(_c("e0c080", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.04, 0.03), Vector2(0.0, 0.03)]), 16), Vector3(0.06, 0.006, 0.08), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("a82a6a", 0.3), ShapeKit.torus(0.034, 0.041, 16, 3), Vector3(0.06, 0.025, 0.08), Basis.IDENTITY, 0.0))
	for k in 9:
		var ang := k * 2.2
		var r := _bit_hash(k, 4) * 0.028
		parts.append(_p(_c("fbf6e0", 0.2), ShapeKit.sphere(0.008, -1.0, 5), Vector3(0.06 + cos(ang) * r, 0.04 + (k % 3) * 0.004, 0.08 + sin(ang) * r), Basis.IDENTITY, 0.002))
	return {"parts": parts, "anims": DecorLibrary._steam(brazier + Vector3(0.062, 0.11, 0), 0.5)}


static func _injera_platter() -> Dictionary:
	var parts := [_p(_c("c8c4bc", 0.7), ShapeKit.cylinder(0.14, 0.13, 0.01, 30), Vector3(0, 0.005, 0), Basis.IDENTITY, 0.006),
		_p(_c("d8b888", 0.2), ShapeKit.cylinder(0.125, 0.125, 0.008, 30), Vector3(0, 0.014, 0), Basis.IDENTITY, 0.004)]
	for k in 30:
		parts.append(_p(_c("b8945e", 0.1), ShapeKit.cylinder(0.004, 0.004, 0.002, 6), Vector3(-0.11 + _bit_hash(k, 3) * 0.22, 0.0185, -0.11 + _bit_hash(k, 8) * 0.22), Basis.IDENTITY, 0.0))
	# Dollops of stews in red, gold, green and brown round a heap in the middle.
	var stews := [["a8301e", Vector3(0.0, 0.018, 0.0), 0.034], ["e8a830", Vector3(0.06, 0.018, 0.03), 0.026], ["4a8a3a", Vector3(-0.055, 0.018, 0.04), 0.026],
		["6a3a1e", Vector3(0.03, 0.018, -0.065), 0.026], ["e05a2a", Vector3(-0.06, 0.018, -0.04), 0.024], ["f6e8c8", Vector3(0.075, 0.018, -0.03), 0.02]]
	for st: Array in stews:
		var r: float = st[2]
		parts.append(_p(_c(st[0], 0.5), ShapeKit.sphere(r, r * 0.7, 12), st[1] + Vector3(0, r * 0.25, 0), Basis.IDENTITY, 0.004))
	parts.append(_p(_c("f6e8c8", 0.4), ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.0, 0.034, 0.0), Basis.IDENTITY, 0.0))
	# Rolls of injera at the side.
	for k in 3:
		parts.append(_p(_c("d8b888", 0.2), ShapeKit.capsule(0.014, 0.09, 10), Vector3(0.12 + k * 0.01, 0.02 + k * 0.022, 0.07 - k * 0.012), _tilt(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, 0.4), 0.004))
	return {"parts": parts}


# --- Madagascar: toppers --------------------------------------------------------------------------

static func _ringtail_lemur() -> Dictionary:
	var grey := _c("9a948e", 0.2)
	var white := _c("fbfaf6", 0.2)
	var black := _c("1e1c20", 0.3)
	var parts := [_p(_c("c8603a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.165, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	# A forked stump to sit on.
	parts.append(_p(_c("7a5a40", 0.25), ShapeKit.cylinder(0.06, 0.075, 0.1, 12), Vector3(0, 0.085, 0), Basis.IDENTITY, 0.008))
	parts.append(_p(_c("9a7a58", 0.25), ShapeKit.cylinder(0.058, 0.058, 0.006, 12), Vector3(0, 0.136, 0), Basis.IDENTITY, 0.0))
	parts.append(_limb(_c("7a5a40", 0.25), Vector3(-0.04, 0.12, -0.02), Vector3(-0.09, 0.2, -0.05), 0.012, 0.008, 6, 0.004))
	parts.append(_p(_c("5a8a3a", 0.2), ShapeKit.sphere(0.03, 0.02, 8), Vector3(-0.095, 0.21, -0.05), Basis.IDENTITY, 0.004))
	# The lemur sitting up: grey back, white front, a white face with a dark nose and amber eyes.
	var seat := Vector3(0.0, 0.14, 0.0)
	var grow := Transform3D(Basis.from_scale(Vector3.ONE * 1.3), seat)
	var lemur := [_p(grey, ShapeKit.sphere(0.05, 0.11, 14), Vector3(0, 0.055, -0.005), Basis.IDENTITY, 0.007),
		_p(white, ShapeKit.sphere(0.04, 0.09, 12), Vector3(0, 0.05, 0.016), Basis.IDENTITY, 0.0)]
	for side: float in [-1.0, 1.0]:
		lemur.append(_limb(grey, Vector3(side * 0.035, 0.08, 0.015), Vector3(side * 0.03, 0.01, 0.045), 0.009, 0.008, 6, 0.004))
		lemur.append(_p(grey, ShapeKit.sphere(0.018, 0.014, 6), Vector3(side * 0.028, 0.006, 0.05), Basis.from_scale(Vector3(1.0, 1.0, 1.5)), 0.003))
	var head := [
		_p(grey, ShapeKit.sphere(0.034, -1.0, 12), Vector3.ZERO, Basis.IDENTITY, 0.005),
		_p(white, ShapeKit.sphere(0.028, 0.03, 10), Vector3(0, -0.004, 0.016), Basis.IDENTITY, 0.0),
		_p(grey, ShapeKit.cone(0.016, 0.03, 8), Vector3(0, -0.006, 0.042), _tilt(Vector3.RIGHT, PI / 2.0), 0.003),
		_p(black, ShapeKit.sphere(0.008, -1.0, 6), Vector3(0, -0.005, 0.06), Basis.IDENTITY, 0.0),
	]
	for side: float in [-1.0, 1.0]:
		head.append(_p(black, ShapeKit.sphere(0.011, 0.012, 6), Vector3(side * 0.014, 0.008, 0.026), Basis.IDENTITY, 0.0))
		head.append(_p(_c("f6a020", 0.3, 0.3), ShapeKit.sphere(0.006, -1.0, 6), Vector3(side * 0.014, 0.009, 0.034), Basis.IDENTITY, 0.0))
		head.append(_p(grey, ShapeKit.cone(0.012, 0.024, 5), Vector3(side * 0.024, 0.03, -0.004), _tilt(Vector3.BACK, -side * 0.4), 0.003))
	# The long tail in black and white rings, curling up high behind.
	var tail: Array = []
	var prev := Vector3(0, 0.0, 0)
	for k in 14:
		var t := (k + 1) / 14.0
		var at := Vector3(0.0, t * 0.36, -0.06 - sin(t * PI) * 0.06 + t * t * 0.07)
		tail.append(_limb(_c("1e1c20" if k % 2 == 0 else "fbfaf6", 0.2), prev, at, 0.013 - t * 0.003, 0.013 - t * 0.003, 8, 0.004))
		prev = at
	lemur.append_array(_moved(tail, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, -0.045))))
	parts.append_array(_moved(lemur, grow))
	var face := Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 1.3), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims([{"at": grow * Vector3(0, 0.135, 0.004), "parts": _moved(head, Transform3D(grow.basis, Vector3.ZERO)), "anim": {"kind": "turn", "amount": 0.4, "speed": 1.1}}], face)}


static func _baobab_tree() -> Dictionary:
	var bark := _c("9a7a68", 0.25)
	var parts := [_p(_c("c8603a", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.185, 0.025), Vector2(0.0, 0.035)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	parts.append(_p(bark, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.092, 0.08), Vector2(0.08, 0.22), Vector2(0.058, 0.34), Vector2(0.04, 0.4), Vector2(0.0, 0.4)]), 16), Vector3(0, 0.03, 0), Basis.IDENTITY, 0.01))
	for k in 3:
		parts.append(_p(_c("8a6a58", 0.2), ShapeKit.capsule(0.004, 0.18, 4), Vector3(cos(k * 2.1) * 0.088, 0.14, sin(k * 2.1) * 0.088), Basis.IDENTITY, 0.0))
	var top := Vector3(0, 0.42, 0)
	for k in 6:
		var ang := TAU * k / 6.0 + 0.3
		var out := Vector3(cos(ang), 0, sin(ang))
		var tip := top + out * 0.1 + Vector3(0, 0.07 + (k % 2) * 0.03, 0)
		parts.append(_limb(bark, top + out * 0.015 - Vector3(0, 0.02, 0), tip, 0.014, 0.008, 6, 0.005))
		parts.append(_p(_c("5a8a3a" if k % 2 == 0 else "6a9a42", 0.2), ShapeKit.sphere(0.038, 0.026, 10), tip + Vector3(0, 0.014, 0), Basis.IDENTITY, 0.005))
	parts.append(_p(_c("5a8a3a", 0.2), ShapeKit.sphere(0.04, 0.026, 10), top + Vector3(0, 0.06, 0), Basis.IDENTITY, 0.005))
	# A little humped zebu grazing at its foot, lyre horns up.
	var coat := _c("b8a898", 0.2)
	var zebu := [
		_p(coat, ShapeKit.sphere(0.03, 0.038, 10), Vector3(0, 0.055, 0), Basis.from_scale(Vector3(1.7, 1.0, 1.0)), 0.004),
		_p(_c("6a5a50", 0.2), ShapeKit.sphere(0.017, 0.024, 8), Vector3(0.025, 0.08, 0), Basis.IDENTITY, 0.003),
		_p(coat, ShapeKit.sphere(0.015, 0.016, 8), Vector3(0.065, 0.045, 0), Basis.from_scale(Vector3(1.5, 1.0, 1.0)), 0.003),
		_p(_c("4a3a34", 0.2), ShapeKit.sphere(0.007, -1.0, 6), Vector3(0.085, 0.041, 0), Basis.IDENTITY, 0.0),
	]
	for k in 4:
		zebu.append(_limb(coat, Vector3((k / 2 - 0.5) * 0.06, 0.04, (k % 2 - 0.5) * 0.026), Vector3((k / 2 - 0.5) * 0.06, 0.0, (k % 2 - 0.5) * 0.026), 0.006, 0.005, 5, 0.003))
	for side: float in [-1.0, 1.0]:
		zebu.append(_limb(_c("f2ead8", 0.3), Vector3(0.06, 0.056, side * 0.008), Vector3(0.055, 0.074, side * 0.024), 0.003, 0.002, 4, 0.002))
		zebu.append(_limb(_c("f2ead8", 0.3), Vector3(0.055, 0.074, side * 0.024), Vector3(0.062, 0.088, side * 0.018), 0.002, 0.0015, 4, 0.0))
		zebu.append(_p(coat, ShapeKit.sphere(0.006, 0.014, 6), Vector3(0.058, 0.05, side * 0.018), _tilt(Vector3.RIGHT, side * 1.0), 0.002))
	zebu.append(_limb(coat, Vector3(-0.05, 0.06, 0), Vector3(-0.06, 0.02, 0), 0.003, 0.002, 4, 0.0))
	parts.append_array(_moved(zebu, Transform3D(Basis(Vector3.UP, 0.6) * Basis.from_scale(Vector3.ONE * 1.2), Vector3(0.1, 0.03, 0.1))))
	return {"parts": _moved(parts, Transform3D(Basis(Vector3.UP, -0.3) * Basis.from_scale(Vector3.ONE * 1.35), Vector3.ZERO))}


static func _chameleon() -> Dictionary:
	var parts := [_plinth("5a8a3a", 0.12, 0.04)]
	# A curving branch on a little post.
	var wood := _c("7a5a40", 0.3)
	parts.append(_limb(wood, Vector3(-0.06, 0.04, 0.0), Vector3(-0.04, 0.3, 0.0), 0.014, 0.012, 7, 0.005))
	parts.append(_limb(wood, Vector3(-0.04, 0.3, 0.0), Vector3(0.12, 0.34, 0.0), 0.012, 0.009, 7, 0.005))
	parts.append(_limb(wood, Vector3(0.12, 0.34, 0.0), Vector3(0.17, 0.4, 0.02), 0.009, 0.006, 6, 0.004))
	for k in 3:
		parts.append(_p(_c("5a9a3a", 0.3), ShapeKit.sphere(0.02, 0.008, 8), Vector3(0.16 + k * 0.014, 0.41, 0.02 + k * 0.01), Basis(Vector3.UP, k) * Basis.from_scale(Vector3(1.8, 1.0, 1.0)), 0.003))
	# The chameleon gripping the branch: a deep body banded green, turquoise and orange, a crested head,
	# a curled tail and a turret eye.
	var body := Vector3(0.04, 0.39, 0.0)
	var green := _c("3aa860", 0.5)
	parts.append(_p(green, ShapeKit.sphere(0.05, 0.065, 14), body, Basis.from_scale(Vector3(1.4, 1.0, 0.7)), 0.006))
	for k in 3:
		var dx := -0.03 + k * 0.03
		var f := sqrt(1.0 - pow(dx / 0.07, 2.0))
		parts.append(_p(_c(["2ab8b0", "f08a2a", "2ab8b0"][k], 0.5), ShapeKit.sphere(0.05, 0.065, 12), body + Vector3(dx, 0.0, 0.0), Basis.from_scale(Vector3(0.22, 1.04 * f, 0.74 * f)), 0.0))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("fbe070", 0.4), ShapeKit.sphere(0.05, 0.065, 12), body + Vector3(0.0, -0.008, side * 0.026), Basis.from_scale(Vector3(1.25, 0.18, 0.25)), 0.0))
	parts.append(_p(green, ShapeKit.sphere(0.034, 0.04, 12), body + Vector3(0.075, 0.012, 0.0), Basis.from_scale(Vector3(1.3, 1.0, 0.8)), 0.005))
	parts.append(_p(green, ShapeKit.prism(PackedVector2Array([Vector2(-0.03, 0.0), Vector2(0.02, 0.0), Vector2(-0.02, 0.04)]), 0.02, 0.004), body + Vector3(0.07, 0.03, 0.0), Basis.IDENTITY, 0.004))
	for k in 6:
		parts.append(_p(green, ShapeKit.cone(0.006, 0.014, 4), body + Vector3(-0.05 + k * 0.02, 0.034 - absf(k - 2.5) * 0.002, 0.0), Basis.IDENTITY, 0.002))
	var tail_prev := body + Vector3(-0.06, -0.005, 0.0)
	for k in 10:
		var ang := k * 0.55
		var r := 0.04 - k * 0.003
		var at := body + Vector3(-0.08 - sin(ang) * r, -0.04 - (1.0 - cos(ang)) * r, 0.0)
		parts.append(_limb(green, tail_prev, at, 0.01 - k * 0.0007, 0.009 - k * 0.0007, 6, 0.003))
		tail_prev = at
	for side: float in [-1.0, 1.0]:
		parts.append(_limb(green, body + Vector3(0.03, -0.02, side * 0.025), body + Vector3(0.04, -0.045, side * 0.02), 0.007, 0.006, 5, 0.003))
		parts.append(_limb(green, body + Vector3(-0.03, -0.02, side * 0.025), body + Vector3(-0.04, -0.045, side * 0.02), 0.007, 0.006, 5, 0.003))
	var eye := [
		_p(green, ShapeKit.sphere(0.014, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.003),
		_p(_c("1d1736", 0.3), ShapeKit.sphere(0.006, -1.0, 6), Vector3(0.006, 0.0, 0.011), Basis.IDENTITY, 0.0),
	]
	var face := Transform3D(Basis(Vector3.UP, -0.4) * Basis.from_scale(Vector3.ONE * 1.4), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims([{"at": body + Vector3(0.085, 0.025, 0.022), "parts": eye, "anim": {"kind": "turn", "amount": 0.8, "speed": 1.5}}], face)}


# --- Madagascar: decors ---------------------------------------------------------------------------

static func _vanilla_pods() -> Dictionary:
	var parts := [_p(_c("d8b878", 0.2), ShapeKit.box(Vector3(0.26, 0.18, 0.006), 0.02, 0.002), Vector3(0, 0.003, 0), _tilt(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, -0.1), 0.006)]
	for k in 5:
		parts.append(_p(_c("b89858", 0.2), ShapeKit.box(Vector3(0.26, 0.004, 0.003), 0.001, 0.0), Vector3(0, 0.0065, -0.07 + k * 0.035), Basis(Vector3.UP, 0.1), 0.0))
	# A bundle of long dark pods tied with raffia.
	for k in 7:
		var off := Vector3(0, 0.012 + (k % 3) * 0.009, -0.03 + k * 0.009)
		parts.append(_p(_c("3a2418" if k % 2 == 0 else "4a2e1e", 0.6), ShapeKit.capsule(0.007, 0.2, 6), Vector3(-0.02, 0.0, 0.0) + off, Basis(Vector3.UP, 0.2) * _tilt(Vector3.BACK, PI / 2.0), 0.003))
	parts.append(_p(_c("e8d8a0", 0.2), ShapeKit.torus(0.026, 0.034, 14, 3), Vector3(-0.02, 0.025, 0.0), Basis(Vector3.UP, 0.2) * _tilt(Vector3.BACK, PI / 2.0), 0.002))
	# A vanilla orchid flower and a leaf.
	var flower := Vector3(0.08, 0.02, 0.06)
	for k in 5:
		var ang := TAU * k / 5.0
		parts.append(_p(_c("e8ecb0", 0.3), ShapeKit.sphere(0.02, 0.008, 8), flower + Vector3(cos(ang) * 0.018, 0.0, sin(ang) * 0.018), Basis(Vector3.UP, -ang) * Basis.from_scale(Vector3(1.8, 1.0, 0.8)), 0.003))
	parts.append(_p(_c("f6d860", 0.3), ShapeKit.cone(0.012, 0.02, 8), flower + Vector3(0, 0.008, 0), Basis.IDENTITY, 0.003))
	parts.append(_p(_c("3a8a3a", 0.4), ShapeKit.sphere(0.03, 0.008, 8), Vector3(0.1, 0.012, -0.05), Basis(Vector3.UP, 0.6) * Basis.from_scale(Vector3(2.2, 1.0, 1.0)), 0.003))
	return {"parts": parts}


static func _lychee_bowl() -> Dictionary:
	var parts := [_p(_c("d8b878", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.09, 0.04), Vector2(0.1, 0.055), Vector2(0.0, 0.055)]), 22), Vector3(-0.02, 0.0, 0.0), Basis.IDENTITY, 0.007)]
	for k in 3:
		parts.append(_p(_c("b89858", 0.2), ShapeKit.torus(0.06 + k * 0.012, 0.064 + k * 0.012, 22, 3), Vector3(-0.02, 0.014 + k * 0.014, 0.0), Basis.IDENTITY, 0.0))
	# Bumpy red lychees heaped in the bowl, two peeled ones beside it and a sprig of leaves.
	for k in 11:
		var ang := k * 2.4
		var r := 0.01 + _bit_hash(k, 2) * 0.06
		var at := Vector3(-0.02 + cos(ang) * r, 0.065 + (0.07 - r) * 0.3, sin(ang) * r)
		parts.append(_p(_c("d8303a" if k % 3 != 0 else "c8283a", 0.4), ShapeKit.sphere(0.02, -1.0, 10), at, Basis.IDENTITY, 0.004))
		for m in 3:
			parts.append(_p(_c("a8202a", 0.3), ShapeKit.sphere(0.004, -1.0, 4), at + Vector3(cos(m * 2.1) * 0.016, 0.01, sin(m * 2.1) * 0.016), Basis.IDENTITY, 0.0))
	for k in 2:
		var at := Vector3(0.1 + k * 0.03, 0.017, 0.05 - k * 0.03)
		parts.append(_p(_c("f6f2ea", 0.6, 0.0, 0.92), ShapeKit.sphere(0.017, -1.0, 10), at, Basis.IDENTITY, 0.004))
		parts.append(_p(_c("d8303a", 0.4), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.002), Vector2(0.02, 0.012), Vector2(0.0, 0.012)]), 10), at + Vector3(0.0, -0.017, 0.0), Basis.IDENTITY, 0.003))
	parts.append(_p(_c("3a8a3a", 0.4), ShapeKit.sphere(0.03, 0.008, 8), Vector3(0.09, 0.05, -0.06), Basis(Vector3.UP, 0.8) * _tilt(Vector3.BACK, 0.3) * Basis.from_scale(Vector3(2.0, 1.0, 1.0)), 0.003))
	return {"parts": parts}


# --- Arabian Peninsula: toppers -------------------------------------------------------------------

## A falcon standing on a perch, facing +z: brown back and folded wings speckled darker, a cream
## streaked chest, a dark moustache stripe and a hooked beak.
static func _falcon_parts() -> Dictionary:
	var brown := _c("8a6a4a", 0.25)
	var dark := _c("4a3424", 0.25)
	var body := [
		_p(brown, ShapeKit.sphere(0.05, 0.12, 14), Vector3(0, 0.06, -0.008), _tilt(Vector3.RIGHT, -0.2), 0.006),
		_p(_c("f2e6d0", 0.2), ShapeKit.sphere(0.038, 0.1, 12), Vector3(0, 0.055, 0.016), _tilt(Vector3.RIGHT, -0.2), 0.0),
		_p(brown, ShapeKit.box(Vector3(0.05, 0.1, 0.012), 0.02, 0.004), Vector3(0, -0.01, -0.04), _tilt(Vector3.RIGHT, 0.35), 0.004),
	]
	for k in 6:
		body.append(_p(_c("6a4a30", 0.2), ShapeKit.sphere(0.004, 0.009, 4), Vector3(-0.015 + (k % 3) * 0.015, 0.04 + (k / 3) * 0.025, 0.05), Basis.IDENTITY, 0.0))
	for side: float in [-1.0, 1.0]:
		body.append(_p(dark, ShapeKit.sphere(0.03, 0.1, 10), Vector3(side * 0.04, 0.06, -0.012), _tilt(Vector3.RIGHT, -0.25) * Basis.from_scale(Vector3(0.55, 1.0, 1.0)), 0.004))
		body.append(_p(_c("f0c030", 0.3), ShapeKit.box(Vector3(0.012, 0.012, 0.022), 0.003, 0.001), Vector3(side * 0.014, 0.003, 0.012), Basis.IDENTITY, 0.003))
	var head := [
		_p(brown, ShapeKit.sphere(0.032, -1.0, 12), Vector3.ZERO, Basis.IDENTITY, 0.005),
		_p(_c("f2e6d0", 0.2), ShapeKit.sphere(0.024, 0.026, 10), Vector3(0, -0.01, 0.016), Basis.IDENTITY, 0.0),
		_p(_c("f0c030", 0.3), ShapeKit.sphere(0.01, -1.0, 6), Vector3(0, 0.0, 0.032), Basis.IDENTITY, 0.0),
		_p(_c("2a2428", 0.4), ShapeKit.cone(0.008, 0.02, 6), Vector3(0, -0.006, 0.042), _tilt(Vector3.RIGHT, PI / 2.0 + 0.5), 0.003),
	]
	for side: float in [-1.0, 1.0]:
		head.append(_p(_c("1d1736", 0.3), ShapeKit.sphere(0.008, -1.0, 6), Vector3(side * 0.018, 0.006, 0.02), Basis.IDENTITY, 0.0))
		head.append(_p(dark, ShapeKit.box(Vector3(0.006, 0.02, 0.006), 0.002, 0.0), Vector3(side * 0.022, -0.012, 0.016), Basis.IDENTITY, 0.0))
	return {"body": body, "head": head, "neck": Vector3(0, 0.12, 0.006)}


static func _falcon_perch() -> Dictionary:
	var wood := _c("6a4428", 0.3)
	var parts := [_plinth("e8c080", 0.13, 0.04),
		_post(wood, 0.012, 0.22, Vector3(0, 0.04, 0), 8),
		_p(_c("2a7a6a", 0.3), ShapeKit.cylinder(0.05, 0.045, 0.04, 14), Vector3(0, 0.28, 0), Basis.IDENTITY, 0.006),
		_p(_c("e0b040", 0.7), ShapeKit.torus(0.046, 0.054, 14, 3), Vector3(0, 0.262, 0), Basis.IDENTITY, 0.0)]
	for k in 3:
		var ang := TAU * k / 3.0
		parts.append(_limb(wood, Vector3(cos(ang) * 0.09, 0.04, sin(ang) * 0.09), Vector3(cos(ang) * 0.012, 0.12, sin(ang) * 0.012), 0.006, 0.006, 5, 0.004))
	# A leather leash with a brass ring hanging from the perch.
	parts.append(_limb(_c("8a5a34", 0.3), Vector3(0.03, 0.28, 0.03), Vector3(0.06, 0.2, 0.05), 0.003, 0.003, 4, 0.0))
	parts.append(_p(_c("e0b040", 0.7), ShapeKit.torus(0.008, 0.012, 10, 3), Vector3(0.062, 0.19, 0.05), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	var f := _falcon_parts()
	var stand := Transform3D(Basis.from_scale(Vector3.ONE * 1.9), Vector3(0, 0.3, 0))
	parts.append_array(_moved(f["body"], stand))
	var face := Transform3D(Basis(Vector3.UP, -0.4) * Basis.from_scale(Vector3.ONE * 1.25), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims([{"at": stand * (f["neck"] as Vector3), "parts": _moved(f["head"], Transform3D(stand.basis, Vector3.ZERO)), "anim": {"kind": "turn", "amount": 0.6, "speed": 0.9}}], face)}


static func _dhow() -> Dictionary:
	var parts := [
		_p(_c("2a9aa0", 0.6), ShapeKit.cylinder(0.24, 0.24, 0.02, 28), Vector3(0, 0.01, 0)),
		_p(_c("e8fcff", 0.3), ShapeKit.torus(0.18, 0.205, 24, 4), Vector3(0, 0.022, 0), Basis.IDENTITY, 0.0),
	]
	var hull := _c("8a5a34", 0.3)
	var l := 0.36
	var outline := PackedVector2Array([Vector2(-l * 0.4, 0.0), Vector2(l * 0.32, 0.0), Vector2(l * 0.5, 0.034), Vector2(l * 0.56, 0.07), Vector2(l * 0.44, 0.05),
		Vector2(-l * 0.4, 0.05), Vector2(-l * 0.46, 0.078), Vector2(-l * 0.5, 0.078), Vector2(-l * 0.48, 0.024)])
	var boat: Array = [
		_p(hull, ShapeKit.prism(outline, 0.075, 0.006), Vector3.ZERO, Basis.IDENTITY, 0.006),
		_p(_c("f2e6c8", 0.3), ShapeKit.box(Vector3(l * 0.86, 0.007, 0.077), 0.002, 0.0), Vector3(-l * 0.02, 0.043, 0), Basis.IDENTITY, 0.0),
		_p(_c("b88a58", 0.2), ShapeKit.box(Vector3(l * 0.82, 0.004, 0.066), 0.001, 0.0), Vector3(-l * 0.02, 0.051, 0), Basis.IDENTITY, 0.0),
		_block(hull, Vector3(0.05, 0.026, 0.07), Vector3(-l * 0.4, 0.05, 0), Basis.IDENTITY, 0.004),
	]
	# The mast, its long sloping yard and a full lateen sail.
	var wood := _c("6a4428", 0.3)
	boat.append(_limb(wood, Vector3(0.03, 0.05, 0), Vector3(0.03, 0.34, 0), 0.006, 0.005, 6, 0.004))
	boat.append(_limb(wood, Vector3(-0.12, 0.17, 0.004), Vector3(0.17, 0.42, 0.004), 0.004, 0.003, 6, 0.003))
	var sail := PackedVector2Array([Vector2(-0.14, 0.15), Vector2(0.16, 0.41), Vector2(0.1, 0.06)])
	boat.append(_p(_c("f2ead6", 0.2), ShapeKit.prism(sail, 0.005, 0.0015), Vector3(0, 0.0, 0.012), Basis.IDENTITY, 0.004))
	boat.append(_p(_c("e8dcc0", 0.2), ShapeKit.box(Vector3(0.003, 0.2, 0.004), 0.001, 0.0), Vector3(0.02, 0.2, 0.016), _tilt(Vector3.BACK, 0.2), 0.0))
	for k in 3:
		boat.append(_p(_c("c8a878", 0.2), ShapeKit.sphere(0.014, 0.012, 8), Vector3(-0.07 + k * 0.03, 0.06, (k % 2 - 0.5) * 0.03), Basis.IDENTITY, 0.003))
	var turn := Transform3D(Basis(Vector3.UP, -0.5) * Basis.from_scale(Vector3.ONE * 1.4), Vector3(0, 0.018, 0.0))
	return {"parts": parts, "anims": [{"at": turn.origin, "parts": _moved(boat, Transform3D(turn.basis, Vector3.ZERO)), "anim": {"kind": "rock", "amount": 0.05, "speed": 1.3}}]}


static func _desert_camel() -> Dictionary:
	var coat := _c("d0a068", 0.25)
	var parts := [_p(_c("e8c080", 0.2), ShapeKit.lathe(PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.18, 0.03), Vector2(0.08, 0.055), Vector2(0.0, 0.06)]), 26), Vector3.ZERO, Basis.IDENTITY, 0.012)]
	for k in 4:
		var x := 0.055 if k < 2 else -0.055
		var z := 0.022 if k % 2 == 0 else -0.022
		parts.append(_limb(coat, Vector3(x, 0.2, z), Vector3(x, 0.05, z), 0.009, 0.007, 6, 0.004))
		parts.append(_p(_c("6a4a30", 0.3), ShapeKit.sphere(0.01, 0.008, 6), Vector3(x, 0.052, z), Basis.IDENTITY, 0.0))
	parts.append(_p(coat, ShapeKit.capsule(0.042, 0.17, 12), Vector3(0, 0.23, 0), _tilt(Vector3.BACK, PI / 2.0), 0.007))
	parts.append(_p(coat, ShapeKit.sphere(0.045, 0.06, 12), Vector3(-0.005, 0.275, 0), Basis.IDENTITY, 0.006))
	# A woven saddle cloth with a fringe of tassels over the hump.
	parts.append(_p(_c("b0302a", 0.3), ShapeKit.sphere(0.05, 0.03, 12), Vector3(-0.005, 0.3, 0), Basis.from_scale(Vector3(1.1, 1.0, 1.1)), 0.004))
	for side: float in [-1.0, 1.0]:
		parts.append(_p(_c("b0302a", 0.3), ShapeKit.box(Vector3(0.07, 0.04, 0.004), 0.004, 0.001), Vector3(-0.005, 0.26, side * 0.046), Basis.IDENTITY, 0.003))
		for k in 4:
			parts.append(_p(_c("f0c040", 0.3), ShapeKit.sphere(0.006, 0.012, 5), Vector3(-0.03 + k * 0.02, 0.236, side * 0.048), Basis.IDENTITY, 0.0))
	parts.append(_limb(coat, Vector3(-0.09, 0.24, 0), Vector3(-0.105, 0.17, 0), 0.006, 0.004, 5, 0.003))
	var head := [
		_limb(coat, Vector3.ZERO, Vector3(0.045, 0.1, 0), 0.02, 0.016, 8, 0.005),
		_p(coat, ShapeKit.capsule(0.017, 0.06, 8), Vector3(0.065, 0.105, 0), _tilt(Vector3.BACK, PI / 2.0 - 0.3), 0.004),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 4), Vector3(0.058, 0.118, 0.014), Basis.IDENTITY, 0.0),
		_p(_c("1d1736", 0.2), ShapeKit.sphere(0.004, -1.0, 4), Vector3(0.058, 0.118, -0.014), Basis.IDENTITY, 0.0),
		_p(_c("f0c040", 0.3), ShapeKit.torus(0.016, 0.02, 10, 3), Vector3(0.075, 0.1, 0), _tilt(Vector3.BACK, PI / 2.0 - 0.3), 0.0),
	]
	for side: float in [-1.0, 1.0]:
		head.append(_p(coat, ShapeKit.cone(0.006, 0.014, 4), Vector3(0.048, 0.122, side * 0.012), Basis.IDENTITY, 0.002))
		head.append(_p(_c("b0302a", 0.3), ShapeKit.sphere(0.006, 0.012, 5), Vector3(0.08, 0.088, side * 0.018), Basis.IDENTITY, 0.0))
	var face := Transform3D(Basis(Vector3.UP, -0.6) * Basis.from_scale(Vector3.ONE * 1.4), Vector3.ZERO)
	return {"parts": _moved(parts, face), "anims": _moved_anims([{"at": Vector3(0.09, 0.24, 0), "parts": head, "anim": {"kind": "sway", "amount": 0.08, "speed": 0.9}}], face)}


# --- Arabian Peninsula: decors --------------------------------------------------------------------

static func _dallah_dates() -> Dictionary:
	var brass := _c("e0b040", 0.85)
	var parts := [_p(_c("b0584e", 0.3), ShapeKit.cylinder(0.14, 0.14, 0.008, 6), Vector3(0, 0.004, 0), Basis(Vector3.UP, PI / 6.0), 0.005)]
	# The brass coffee pot: a waisted body, a tall pointed lid with a finial, a long beak spout and a
	# loop handle.
	var pot := Vector3(-0.045, 0.008, -0.02)
	parts.append(_p(brass, ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.044, 0.0), Vector2(0.046, 0.01), Vector2(0.03, 0.05), Vector2(0.026, 0.075), Vector2(0.034, 0.09), Vector2(0.0, 0.09)]), 20), pot, Basis.IDENTITY, 0.006))
	parts.append(_p(brass, ShapeKit.lathe(PackedVector2Array([Vector2(0.034, 0.0), Vector2(0.03, 0.012), Vector2(0.016, 0.04), Vector2(0.006, 0.06), Vector2(0.0, 0.062)]), 16), pot + Vector3(0, 0.09, 0), Basis.IDENTITY, 0.005))
	parts.append(_p(brass, ShapeKit.sphere(0.008, 0.014, 8), pot + Vector3(0, 0.158, 0), Basis.IDENTITY, 0.003))
	parts.append(_p(_c("c8962a", 0.7), ShapeKit.torus(0.028, 0.034, 16, 3), pot + Vector3(0, 0.075, 0), Basis.IDENTITY, 0.0))
	var spout := [pot + Vector3(0.025, 0.05, 0), pot + Vector3(0.05, 0.09, 0), pot + Vector3(0.07, 0.12, 0), pot + Vector3(0.095, 0.13, 0)]
	for k in 3:
		parts.append(_limb(brass, spout[k], spout[k + 1], 0.008 - k * 0.002, 0.006 - k * 0.002, 6, 0.003))
	parts.append(_p(brass, ShapeKit.torus(0.02, 0.026, 12, 4), pot + Vector3(-0.042, 0.065, 0), _tilt(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.9, 1.0, 1.4)), 0.003))
	# Small handleless cups and a plate of dates.
	for k in 3:
		var at := Vector3(0.04 + k * 0.03, 0.008, -0.07 + k * 0.012)
		parts.append(_p(_c("fbfaf4", 0.5), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.01, 0.0), Vector2(0.016, 0.026), Vector2(0.0, 0.026)]), 12), at, Basis.IDENTITY, 0.003))
		parts.append(_p(_c("2a7a6a", 0.5), ShapeKit.torus(0.013, 0.016, 12, 3), at + Vector3(0, 0.02, 0), Basis.IDENTITY, 0.0))
		parts.append(_p(_c("d8b058", 0.4), ShapeKit.cylinder(0.014, 0.014, 0.002, 10), at + Vector3(0, 0.024, 0), Basis.IDENTITY, 0.0))
	parts.append(_p(_c("fbfaf4", 0.5), ShapeKit.cylinder(0.06, 0.05, 0.01, 20), Vector3(0.06, 0.013, 0.06), Basis.IDENTITY, 0.004))
	for k in 9:
		var ang := k * 2.3
		var r := 0.008 + _bit_hash(k, 4) * 0.036
		parts.append(_p(_c("6a2a14" if k % 2 == 0 else "8a3a1a", 0.7), ShapeKit.sphere(0.009, 0.026, 8), Vector3(0.06 + cos(ang) * r, 0.026 + (k % 3) * 0.004, 0.06 + sin(ang) * r), Basis(Vector3.UP, ang) * _tilt(Vector3.BACK, PI / 2.0), 0.003))
	return {"parts": parts, "anims": DecorLibrary._steam(pot + Vector3(0.1, 0.14, 0), 0.5)}


static func _spice_sacks() -> Dictionary:
	var parts: Array = []
	var sacks := [["e0402a", Vector3(-0.06, 0.0, -0.03), 0.055], ["f0c020", Vector3(0.05, 0.0, -0.05), 0.05], ["7aa040", Vector3(0.0, 0.0, 0.06), 0.05]]
	for k in sacks.size():
		var sk: Array = sacks[k]
		var at: Vector3 = sk[1]
		var r: float = sk[2]
		parts.append(_p(_c("c8a878", 0.15), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.9, 0.0), Vector2(r, r * 0.6), Vector2(r * 0.96, r * 1.3), Vector2(0.0, r * 1.3)]), 14), at, Basis.IDENTITY, 0.006))
		parts.append(_p(_c("b89868", 0.15), ShapeKit.torus(r * 0.8, r * 1.15, 14, 4), at + Vector3(0, r * 1.3, 0), Basis.IDENTITY, 0.004))
		parts.append(_p(_c(sk[0], 0.3), ShapeKit.sphere(r * 0.85, r * 0.7, 14), at + Vector3(0, r * 1.36, 0), Basis.IDENTITY, 0.0))
	for k in 6:
		parts.append(_p(_c("6a8a30", 0.3), ShapeKit.sphere(0.006, 0.01, 6), Vector3(-0.012 + (k % 3) * 0.012, 0.13, 0.06 + (k / 3) * 0.01), Basis(Vector3.UP, k), 0.0))
	# A wooden scoop resting in the turmeric and a few cinnamon sticks.
	parts.append(_p(_c("a87040", 0.3), ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.02, 0.012), Vector2(0.0, 0.012)]), 10), Vector3(0.06, 0.098, -0.05), _tilt(Vector3.BACK, 0.4), 0.003))
	parts.append(_limb(_c("a87040", 0.3), Vector3(0.068, 0.104, -0.05), Vector3(0.11, 0.14, -0.05), 0.004, 0.004, 5, 0.003))
	for k in 3:
		parts.append(_p(_c("a8582a", 0.3), ShapeKit.capsule(0.006, 0.08, 6), Vector3(0.1, 0.006, 0.05 + k * 0.014), _tilt(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, 0.4), 0.003))
	return {"parts": parts}
