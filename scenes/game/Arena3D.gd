class_name Arena3D
extends Node3D
## Builds the equipped arena around the board: sky, ambient and key light, fog, a procedural ground,
## toon decor and an ambient particle layer. Each arena is personal (only its owner sees it).
##
##     $Arena3D.set_arena("lava_pit")   # unknown slugs fall back to "classic"
##
## Decor is built from primitive meshes merged into one mesh per material (two draw calls with the
## ink outline pass), stays outside the board (radius >= 8) and low near it so the orbiting camera
## always sees the board. Catalogue: core/cosmetics/ArenaLibrary.gd.
##
## keep_out() lists the footprints (XZ rects) of the props standing near the board, worked out from
## their meshes' bounds as they're placed, so players' table decors (Decors3D) keep clear of them.

const GROUND_Y := Board3D.GROUND_Y  ## The arena ground meets the bottom of the board.
const INK := Color("1d1736")
const GROUND_SHADER := preload("res://materials/arena/arena_ground.gdshader")
const SPACE_SKY_SHADER := preload("res://materials/arena/space_sky.gdshader")

@export var environment_path: NodePath
@export var key_light_path: NodePath

var current := ""

var _env: Environment
var _light: DirectionalLight3D
var _root: Node3D
var _groups: Dictionary = {}  # bucket -> {material, verts, normals, colors, indices}
var _keys: Dictionary = {}    # colour key -> {bucket, color}
var _rng := RandomNumberGenerator.new()
var _keep_out: Array = []  # Rect2 footprints (XZ) of props near the board, for table decors.

## Props whose footprint reaches inside this box (XZ, around the board) are kept clear of decors.
const KEEP_OUT_AREA := Rect2(Vector2(-12.5, -10.5), Vector2(25.0, 21.0))


func _ready() -> void:
	var world_env := get_node_or_null(environment_path) as WorldEnvironment
	if world_env != null:
		_env = world_env.environment
	_light = get_node_or_null(key_light_path) as DirectionalLight3D
	set_arena("classic")


## `ground` replaces the arena's own ground spec (set_plain()).
func set_arena(slug: String, ground := {}) -> void:
	if not ArenaLibrary.ARENAS.has(slug):
		slug = "classic"
	current = slug
	if _root != null:
		remove_child(_root)
		_root.queue_free()
	_root = Node3D.new()
	_root.name = "Arena_" + slug
	add_child(_root)
	_groups.clear()
	_keys.clear()
	_keep_out.clear()
	_rng.seed = hash(slug)

	var arena: Dictionary = ArenaLibrary.ARENAS[slug]
	_apply_environment(arena)
	_build_ground(ground if not ground.is_empty() else arena.get("ground", {}))
	var builder := "_decor_" + slug
	if has_method(builder):
		call(builder)
	elif WorldArenas.has(slug):
		WorldArenas.build(self, slug)  # The World Cultures arenas are built with their family.
	_commit_decor()
	var preset: String = arena.get("particles", "")
	if preset != "":
		_root.add_child(_particles(preset))


## Simple view's surroundings: the classic sky and light over plain ground in `color` (the
## interface theme's page colour), with no props.
func set_plain(color: Color) -> void:
	set_arena("classic", {"pattern": 0, "a": color})


# --- Environment ------------------------------------------------------------------------------

func _apply_environment(arena: Dictionary) -> void:
	if _env != null:
		var sky_spec: Variant = arena.get("sky")
		if _env.sky == null:
			_env.sky = Sky.new()
		_env.background_mode = Environment.BG_SKY
		if sky_spec is String and sky_spec == "space":
			var space := ShaderMaterial.new()
			space.shader = SPACE_SKY_SHADER
			_env.sky.sky_material = space
		else:
			var sky := ProceduralSkyMaterial.new()
			var colors: Array = sky_spec
			sky.sky_top_color = colors[0]
			sky.sky_horizon_color = colors[1]
			sky.ground_horizon_color = colors[1]
			sky.ground_bottom_color = colors[2]
			sky.sky_curve = 0.12
			sky.sun_angle_max = 8.0
			sky.sun_curve = 0.05
			_env.sky.sky_material = sky
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = arena["ambient"]
		_env.ambient_light_energy = arena.get("ambient_energy", 0.62)
		_env.fog_enabled = arena.has("fog")
		if arena.has("fog"):
			var fog_range: Vector2 = arena.get("fog_range", Vector2(18.0, 60.0))
			_env.fog_mode = Environment.FOG_MODE_DEPTH
			_env.fog_light_color = arena["fog"]
			_env.fog_light_energy = 1.0
			_env.fog_density = 1.0
			_env.fog_depth_begin = fog_range.x
			_env.fog_depth_end = fog_range.y
			_env.fog_depth_curve = 1.0
			_env.fog_sky_affect = 0.6
	if _light != null:
		_light.light_color = arena.get("light", Color.WHITE)
		_light.light_energy = arena.get("light_energy", 0.21)


func _build_ground(spec: Dictionary) -> void:
	var pattern: int = spec.get("pattern", 0)
	if pattern < 0:
		return
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(170.0, 170.0)
	ground.mesh = plane
	ground.position.y = GROUND_Y
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = GROUND_SHADER
	m.set_shader_parameter("pattern", pattern)
	m.set_shader_parameter("color_a", spec.get("a", Color.WHITE))
	m.set_shader_parameter("color_b", spec.get("b", spec.get("a", Color.WHITE)))
	m.set_shader_parameter("color_c", spec.get("c", Color.WHITE))
	m.set_shader_parameter("glow_color", spec.get("glow", Color(1.0, 0.45, 0.1)))
	m.set_shader_parameter("glow_strength", spec.get("glow_strength", 1.5))
	m.set_shader_parameter("scale", spec.get("scale", 1.0))
	ground.material_override = m
	_root.add_child(ground)


# --- Decor recipes (one per arena; called by name) --------------------------------------------

func _decor_desert_canyon() -> void:
	var layers := [_toon("mesa_a", Color("d9774a"), 0.12), _toon("mesa_b", Color("c8613a"), 0.12), _toon("mesa_c", Color("eb9763"), 0.12)]
	for at in _ring(11, 22.0, 36.0):
		var r := _rng.randf_range(3.5, 7.0)
		var y := GROUND_Y
		for i in 3:
			var h := _rng.randf_range(1.8, 3.2)
			_put(layers[i], _cyl(r * (1.0 - i * 0.16), r * (1.0 - i * 0.12), h, 7), at + Vector3(0, y + h * 0.5, 0), _rng.randf() * TAU)
			y += h
	var cactus := _toon("cactus", Color("4f9f55"))
	for at in _ring(12, 9.0, 14.0):
		var h := _rng.randf_range(1.6, 2.6)
		_put(cactus, _capsule(0.24, h), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		for side: float in [-1.0, 1.0]:
			if _rng.randf() < 0.75:
				var arm_y := GROUND_Y + h * _rng.randf_range(0.45, 0.7)
				var yaw := _rng.randf() * TAU
				var out := Vector3(cos(yaw), 0, sin(yaw)) * side
				_put_along(cactus, _capsule(0.16, 0.7), at + out * 0.42 + Vector3(0, arm_y, 0), out, PI / 2.0)
				_put(cactus, _capsule(0.16, 0.9), at + out * 0.72 + Vector3(0, arm_y + 0.4, 0))
	var rock := _toon("rock", Color("c98a5a"))
	for at in _ring(14, 8.0, 12.0):
		_put(rock, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.1, 0), _rng.randf() * TAU, _vary(0.6, 0.35, 0.5))


func _decor_sakura_garden() -> void:
	var trunk := _toon("trunk", Color("7a4a3a"))
	var bloom := [_toon("bloom_a", Color("ffb3d1"), 0.1), _toon("bloom_b", Color("ff9ac2"), 0.1)]
	for at in _ring(13, 13.0, 23.0):
		var h := _rng.randf_range(2.6, 3.8)
		_put(trunk, _cyl(0.22, 0.38, h, 7), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		for i in 4:
			var off := Vector3(_rng.randf_range(-1.2, 1.2), _rng.randf_range(-0.3, 0.6), _rng.randf_range(-1.2, 1.2))
			_put(bloom[i % 2], _sphere(1.0), at + Vector3(0, GROUND_Y + h + 0.6, 0) + off, 0.0, Vector3.ONE * _rng.randf_range(1.2, 1.8))
	var stone := _toon("stone", Color("c4c6cc"))
	var lamp := _glow("lamp", Color("ffd38a"), 1.6)
	for at in _ring(6, 8.8, 10.5):
		_put(stone, _box(Vector3(0.8, 0.22, 0.8)), at + Vector3(0, GROUND_Y + 0.11, 0))
		_put(stone, _cyl(0.14, 0.14, 0.75, 6), at + Vector3(0, GROUND_Y + 0.6, 0))
		_put(lamp, _box(Vector3(0.48, 0.4, 0.48)), at + Vector3(0, GROUND_Y + 1.15, 0))
		_put(stone, _cyl(0.0, 0.62, 0.38, 4), at + Vector3(0, GROUND_Y + 1.53, 0), PI / 4.0)
	var bush := _toon("bush", Color("5fae4f"))
	for at in _ring(14, 8.0, 12.0):
		_put(bush, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.15, 0), 0.0, _vary(0.7, 0.45, 0.7))
	var red := _toon("torii", Color("e0453a"))
	var dark := _toon("torii_top", Color("2b1f22"))
	for z: float in [-27.0, 27.0]:
		for x: float in [-3.0, 3.0]:
			_put(red, _cyl(0.32, 0.36, 6.0, 8), Vector3(x, GROUND_Y + 3.0, z))
		_put(dark, _box(Vector3(9.0, 0.5, 0.7)), Vector3(0, GROUND_Y + 6.2, z))
		_put(red, _box(Vector3(7.4, 0.36, 0.45)), Vector3(0, GROUND_Y + 5.1, z))


func _decor_frozen_tundra() -> void:
	var ice := _toon("ice", Color("a8ecff"), 0.05, 0.4)
	for at in _ring(16, 9.0, 13.0):
		for i in 3:
			var h := _rng.randf_range(0.7, 2.0)
			var off := Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.6, 0.6))
			_put(ice, _cyl(0.0, _rng.randf_range(0.22, 0.42), h, 6), at + off + Vector3(0, GROUND_Y + h * 0.5, 0), _rng.randf() * TAU,
				Vector3.ONE, Vector3(_rng.randf_range(-0.25, 0.25), 0, _rng.randf_range(-0.25, 0.25)))
	var crystal := _toon("crystal", Color("7fdcff"), 0.1, 0.4)
	for at in _ring(8, 17.0, 25.0):
		var h := _rng.randf_range(4.0, 7.5)
		_put(crystal, _cyl(0.0, _rng.randf_range(0.9, 1.5), h, 6), at + Vector3(0, GROUND_Y + h * 0.5, 0), _rng.randf() * TAU,
			Vector3.ONE, Vector3(_rng.randf_range(-0.15, 0.15), 0, _rng.randf_range(-0.15, 0.15)))
	var pine := _toon("pine", Color("2f6b5a"), 0.08)
	var snow := _toon("snowcap", Color("ffffff"), 0.06)
	for at in _ring(14, 15.0, 27.0):
		var s := _rng.randf_range(0.9, 1.4)
		for i in 3:
			var y := GROUND_Y + (0.9 + i * 1.1) * s
			_put(pine, _cyl(0.0, (1.5 - i * 0.35) * s, 1.6 * s, 8), at + Vector3(0, y, 0))
		_put(snow, _cyl(0.0, 0.45 * s, 0.6 * s, 8), at + Vector3(0, GROUND_Y + 3.9 * s, 0))
	var mound := _toon("mound", Color("f4f9ff"))
	for at in _ring(12, 8.0, 12.0):
		_put(mound, _sphere(1.0), at + Vector3(0, GROUND_Y, 0), 0.0, _vary(1.0, 0.45, 0.9))


func _decor_candy_land() -> void:
	var stick := _toon("stick", Color("fffaf2"))
	var swirl := [_toon("pop_a", Color("ff5a8a"), 0.08, 0.6), _toon("pop_b", Color("5ac8ff"), 0.08, 0.6), _toon("pop_c", Color("ffd23f"), 0.08, 0.6)]
	for at in _ring(10, 14.0, 24.0):
		var h := _rng.randf_range(3.5, 5.5)
		_put(stick, _cyl(0.12, 0.12, h, 8), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		var yaw := _rng.randf() * TAU
		var c := _rng.randi() % 3
		_put(swirl[c], _cyl(1.5, 1.5, 0.32, 20), at + Vector3(0, GROUND_Y + h + 1.2, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		_put(swirl[(c + 1) % 3], _torus(0.55, 0.95), at + Vector3(0, GROUND_Y + h + 1.2, 0) + Vector3(sin(yaw), 0, cos(yaw)) * 0.17, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var cane_red := _toon("cane_red", Color("ff4a5a"), 0.06, 0.4)
	var cane_white := _toon("cane_white", Color("fff6f6"), 0.06, 0.4)
	for at in _ring(8, 12.0, 20.0):
		var bands := 9
		for i in bands:
			_put(cane_red if i % 2 == 0 else cane_white, _cyl(0.22, 0.22, 0.42, 10), at + Vector3(0, GROUND_Y + 0.21 + i * 0.42, 0))
		_put(cane_red, _sphere(0.3), at + Vector3(0, GROUND_Y + bands * 0.42 + 0.1, 0))
	var gum := [_toon("gum_a", Color("7fe0a8"), 0.06, 0.6), _toon("gum_b", Color("c39bff"), 0.06, 0.6), _toon("gum_c", Color("ffa45a"), 0.06, 0.6)]
	for at in _ring(16, 8.0, 12.0):
		_put(gum[_rng.randi() % 3], _sphere(1.0), at + Vector3(0, GROUND_Y + 0.05, 0), 0.0, _vary(0.55, 0.55, 0.55))
	var cup := _toon("cupcake", Color("ff9ec8"))
	var frost := _toon("frosting", Color("fffaf2"), 0.06, 0.5)
	var cherry := _toon("cherry", Color("e8243c"), 0.04, 0.6)
	for at in _ring(6, 9.0, 12.0):
		_put(cup, _cyl(0.6, 0.45, 0.65, 12), at + Vector3(0, GROUND_Y + 0.33, 0))
		_put(frost, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.75, 0), 0.0, Vector3(0.68, 0.5, 0.68))
		_put(cherry, _sphere(0.16), at + Vector3(0, GROUND_Y + 1.28, 0))
	var cone := _toon("cone", Color("e8b06a"), 0.1)
	var scoop := [_toon("scoop_a", Color("fff1d6"), 0.1, 0.4), _toon("scoop_b", Color("ff9ec8"), 0.1, 0.4), _toon("scoop_c", Color("8a5a3a"), 0.1, 0.4)]
	for at in _ring(6, 21.0, 29.0):
		_put(cone, _cyl(1.3, 0.1, 3.6, 10), at + Vector3(0, GROUND_Y + 1.8, 0))
		_put(scoop[_rng.randi() % 3], _sphere(1.35), at + Vector3(0, GROUND_Y + 4.0, 0))
		_put(scoop[_rng.randi() % 3], _sphere(1.1), at + Vector3(0, GROUND_Y + 5.6, 0))


func _decor_ocean_reef() -> void:
	var brain := _toon("brain", Color("ff7a9a"), 0.05)
	var tube := _toon("tube", Color("ff9a3d"), 0.04)
	var fan := _toon("fan", Color("b07aff"), 0.04)
	var anemone := _toon("anemone", Color("ffd23f"), 0.04)
	for at in _ring(16, 8.0, 13.0):
		match _rng.randi() % 4:
			0:
				_put(brain, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.15, 0), 0.0, _vary(0.8, 0.55, 0.8))
			1:
				for i in 4:
					var h := _rng.randf_range(0.7, 1.6)
					_put(tube, _cyl(0.17, 0.13, h, 8), at + Vector3(_rng.randf_range(-0.4, 0.4), GROUND_Y + h * 0.5, _rng.randf_range(-0.4, 0.4)))
			2:
				_put(fan, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.9, 0), _rng.randf() * TAU, Vector3(1.0, 1.1, 0.12))
			_:
				_put(anemone, _cyl(0.35, 0.25, 0.4, 10), at + Vector3(0, GROUND_Y + 0.2, 0))
				for i in 6:
					var a := TAU * i / 6.0
					_put(anemone, _sphere(0.12), at + Vector3(cos(a) * 0.28, GROUND_Y + 0.5, sin(a) * 0.28))
	var kelp := _toon("kelp", Color("3fae6a"), 0.05)
	for at in _ring(12, 13.0, 22.0):
		for i in 3:
			var h := _rng.randf_range(3.5, 7.0)
			_put(kelp, _capsule(0.13, h), at + Vector3(_rng.randf_range(-0.8, 0.8), GROUND_Y + h * 0.5, _rng.randf_range(-0.8, 0.8)), 0.0,
				Vector3.ONE, Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12)))
	var rock := _toon("reef_rock", Color("7c8aa0"))
	for at in _ring(10, 9.0, 14.0):
		_put(rock, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.1, 0), _rng.randf() * TAU, _vary(0.7, 0.4, 0.6))


func _decor_cloud_kingdom() -> void:
	var colors := [Color("ff5a5f"), Color("ffa63d"), Color("ffe066"), Color("5fd67a"), Color("4aa8ff"), Color("9b6bff")]
	for i in colors.size():
		var band := _glow("rainbow_%d" % i, colors[i], 1.05)
		var r := 15.0 - i * 0.62
		_put(band, _torus(r - 0.31, r + 0.31, 48), Vector3(0, GROUND_Y - 0.4, -34.0), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var grass := _toon("island_grass", Color("8fd96b"), 0.08)
	var dirt := _toon("island_rock", Color("b98a62"), 0.08)
	var leaves := _toon("island_tree", Color("4fb06a"), 0.08)
	for at in _ring(7, 17.0, 26.0):
		var y := _rng.randf_range(2.0, 5.5)
		var r := _rng.randf_range(1.6, 2.6)
		_put(grass, _cyl(r, r, 0.45, 12), at + Vector3(0, y, 0))
		_put(dirt, _cyl(r * 0.95, 0.2, r * 1.4, 10), at + Vector3(0, y - 0.22 - r * 0.7, 0))
		_put(leaves, _sphere(0.8), at + Vector3(_rng.randf_range(-0.5, 0.5), y + 0.95, _rng.randf_range(-0.5, 0.5)))
	var puff := _toon("puff", Color("ffffff"), 0.06)
	for at in _ring(14, 8.5, 13.0):
		for i in 3:
			_put(puff, _sphere(1.0), at + Vector3(_rng.randf_range(-0.7, 0.7), GROUND_Y + 0.15, _rng.randf_range(-0.7, 0.7)), 0.0, _vary(0.75, 0.5, 0.75))


func _decor_jungle_temple() -> void:
	var stone := _toon("temple", Color("8d9478"), 0.12)
	var moss := _toon("temple_moss", Color("5f9445"), 0.12)
	var gem := _glow("gem", Color("5fffb0"), 1.8)
	for z: float in [-29.0, 29.0]:
		for i in 5:
			var s := 12.0 - i * 2.0
			_put(stone if i % 2 == 0 else moss, _box(Vector3(s, 1.6, s)), Vector3(0, GROUND_Y + 0.8 + i * 1.6, z))
		_put(stone, _box(Vector3(2.6, 2.0, 2.6)), Vector3(0, GROUND_Y + 9.0, z))
		_put(gem, _sphere(0.6), Vector3(0, GROUND_Y + 10.6, z))
		_put(stone, _box(Vector3(2.2, 8.0, 3.0)), Vector3(0, GROUND_Y + 3.4, z - signf(z) * 5.6), 0.0, Vector3.ONE, Vector3(signf(z) * -0.85, 0, 0))
	var trunk := _toon("jungle_trunk", Color("6b4a2f"))
	var canopy := [_toon("canopy_a", Color("2f7d3c"), 0.1), _toon("canopy_b", Color("3f9a4a"), 0.1)]
	for at in _ring(14, 15.0, 26.0):
		if absf(at.x) < 8.0 and absf(at.z) > 22.0:
			continue  # Keep the temples clear.
		var h := _rng.randf_range(3.5, 5.5)
		_put(trunk, _cyl(0.28, 0.42, h, 7), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		for i in 3:
			var off := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.2, 0.4), _rng.randf_range(-1.0, 1.0))
			_put(canopy[i % 2], _sphere(1.0), at + Vector3(0, GROUND_Y + h + 0.4, 0) + off, 0.0, Vector3(1.9, 1.1, 1.9))
	var fern := [_toon("fern_a", Color("4f9a3c")), _toon("fern_b", Color("6fbf4a"))]
	for at in _ring(18, 8.0, 12.0):
		_put(fern[_rng.randi() % 2], _sphere(1.0), at + Vector3(0, GROUND_Y + 0.1, 0), 0.0, _vary(0.7, 0.4, 0.7))
	for at in _ring(6, 9.0, 13.0):
		var h := _rng.randf_range(0.8, 2.2)
		_put(stone, _cyl(0.38, 0.42, h, 8), at + Vector3(0, GROUND_Y + h * 0.5, 0))


func _decor_neon_city() -> void:
	var tower := _toon("tower", Color("1d1838"), 0.1)
	var trims := [_glow("neon_cyan", Color("19f0ff"), 2.2), _glow("neon_pink", Color("ff3dd0"), 2.2), _glow("neon_gold", Color("ffd23f"), 2.0)]
	for at in _ring(26, 18.0, 34.0):
		var size := Vector3(_rng.randf_range(2.8, 5.5), _rng.randf_range(6.0, 15.0), _rng.randf_range(2.8, 5.5))
		var yaw := _rng.randf() * TAU
		_put(tower, _box(size), at + Vector3(0, GROUND_Y + size.y * 0.5, 0), yaw)
		var trim: String = trims[_rng.randi() % 3]
		var bands := 2 + _rng.randi() % 3
		for i in bands:
			var y := GROUND_Y + size.y * (i + 1.0) / (bands + 1.0)
			_put(trim, _box(Vector3(size.x + 0.08, 0.18, size.z + 0.08)), at + Vector3(0, y, 0), yaw)
	var barrier := _toon("barrier", Color("2a2550"), 0.05)
	for at in _ring(10, 9.0, 11.5):
		var yaw := atan2(at.x, at.z) + PI / 2.0
		_put(barrier, _box(Vector3(1.8, 0.45, 0.4)), at + Vector3(0, GROUND_Y + 0.22, 0), yaw)
		_put(trims[0], _box(Vector3(1.82, 0.08, 0.42)), at + Vector3(0, GROUND_Y + 0.32, 0), yaw)
	for at in _ring(6, 14.0, 20.0):
		_put(trims[1], _torus(0.9, 1.1, 32), at + Vector3(0, GROUND_Y + _rng.randf_range(3.0, 5.5), 0), atan2(at.x, at.z), Vector3.ONE, Vector3(PI / 2.0, 0, 0))


func _decor_haunted_grove() -> void:
	var bark := _toon("dead_tree", Color("2b2236"), 0.07)
	for at in _ring(14, 13.0, 24.0):
		var h := _rng.randf_range(3.5, 5.5)
		var lean := Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12))
		_put(bark, _cyl(0.12, 0.42, h, 6), at + Vector3(0, GROUND_Y + h * 0.5, 0), 0.0, Vector3.ONE, lean)
		for i in 3:
			var yaw := _rng.randf() * TAU
			var y := GROUND_Y + h * _rng.randf_range(0.55, 0.85)
			var out := Vector3(cos(yaw), 0, sin(yaw))
			_put_along(bark, _cyl(0.04, 0.12, 1.6, 5), at + out * 0.6 + Vector3(0, y + 0.4, 0), out, 0.9)
	var grave := _toon("grave", Color("8d86a6"), 0.05)
	for at in _ring(14, 9.0, 13.0):
		var yaw := atan2(at.x, at.z) + _rng.randf_range(-0.4, 0.4)
		var tilt := Vector3(_rng.randf_range(-0.15, 0.15), 0, _rng.randf_range(-0.12, 0.12))
		_put(grave, _box(Vector3(0.8, 1.0, 0.24)), at + Vector3(0, GROUND_Y + 0.45, 0), yaw, Vector3.ONE, tilt)
		_put(grave, _cyl(0.4, 0.4, 0.24, 12), at + Vector3(0, GROUND_Y + 0.95, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0) + tilt)
	var pumpkin := _glow("pumpkin", Color("ff8a2a"), 1.3)
	var stalk := _toon("stalk", Color("4a6b2a"), 0.03)
	for at in _ring(8, 8.5, 11.0):
		_put(pumpkin, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.28, 0), 0.0, Vector3(0.45, 0.34, 0.45))
		_put(stalk, _cyl(0.05, 0.07, 0.22, 5), at + Vector3(0, GROUND_Y + 0.68, 0))
	_put(_glow("moon", Color("fff3c4"), 1.4), _sphere(6.0), Vector3(-34.0, 22.0, -48.0))


func _decor_spooky_graveyard() -> void:
	var stone := _toon("tombstone", Color("9a94b0"), 0.05)
	var dark := _toon("tombstone_dark", Color("6f688a"), 0.05)
	for at in _ring(22, 8.5, 15.0):
		var yaw := atan2(at.x, at.z) + _rng.randf_range(-0.35, 0.35)
		var tilt := Vector3(_rng.randf_range(-0.16, 0.16), 0, _rng.randf_range(-0.12, 0.12))
		var key := stone if _rng.randf() < 0.6 else dark
		var h := _rng.randf_range(0.8, 1.3)
		_put(key, _box(Vector3(0.8, h, 0.24)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw, Vector3.ONE, tilt)
		_put(key, _cyl(0.4, 0.4, 0.24, 14), at + Vector3(0, GROUND_Y + h, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0) + tilt)
	# A crooked iron fence ring.
	var iron := _toon("iron", Color("1d1726"), 0.04)
	for i in 64:
		var a := TAU * i / 64.0
		var at := Vector3(cos(a), 0, sin(a)) * 17.0
		_put(iron, _cyl(0.05, 0.05, 1.5, 5), at + Vector3(0, GROUND_Y + 0.75, 0), 0.0, Vector3.ONE, Vector3(_rng.randf_range(-0.08, 0.08), 0, 0))
		_put(iron, _cyl(0.0, 0.09, 0.22, 4), at + Vector3(0, GROUND_Y + 1.6, 0))
	for y: float in [0.5, 1.2]:
		_put(iron, _torus(16.95, 17.05, 96), Vector3(0, GROUND_Y + y, 0))
	var pumpkin := _glow("lantern_pumpkin", Color("ff8a2a"), 1.6)
	var stalk := _toon("stalk", Color("4a6b2a"), 0.03)
	for at in _ring(12, 7.6, 10.5):
		_put(pumpkin, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.3, 0), 0.0, Vector3(0.5, 0.38, 0.5))
		_put(stalk, _cyl(0.05, 0.07, 0.22, 5), at + Vector3(0, GROUND_Y + 0.74, 0))
	# Undas candles on the graves.
	var wax := _toon("candle", Color("fff6e0"), 0.03)
	var flame := _glow("candle_flame", Color("ffcf5a"), 2.4)
	for at in _ring(26, 8.0, 13.5):
		var h := _rng.randf_range(0.2, 0.4)
		_put(wax, _cyl(0.06, 0.06, h, 8), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		_put(flame, _sphere(1.0), at + Vector3(0, GROUND_Y + h + 0.07, 0), 0.0, Vector3(0.05, 0.1, 0.05))
	var bark := _toon("dead_tree", Color("2b2236"), 0.07)
	for at in _ring(8, 18.0, 26.0):
		var h := _rng.randf_range(4.0, 6.0)
		_put(bark, _cyl(0.14, 0.45, h, 6), at + Vector3(0, GROUND_Y + h * 0.5, 0), 0.0, Vector3.ONE, Vector3(_rng.randf_range(-0.1, 0.1), 0, _rng.randf_range(-0.1, 0.1)))
		for i in 3:
			var yaw := _rng.randf() * TAU
			var out := Vector3(cos(yaw), 0, sin(yaw))
			_put_along(bark, _cyl(0.04, 0.12, 1.8, 5), at + out * 0.6 + Vector3(0, GROUND_Y + h * _rng.randf_range(0.6, 0.85), 0), out, 0.9)
	_put(_glow("big_moon", Color("ffb45a"), 1.5), _sphere(8.0), Vector3(-30.0, 20.0, -50.0))


func _decor_snowy_village() -> void:
	var walls := [_toon("house_red", Color("d9573f"), 0.05), _toon("house_cream", Color("f4e3c4"), 0.05),
		_toon("house_mint", Color("9fd8c2"), 0.05), _toon("house_ginger", Color("c8803f"), 0.05)]
	var roof := _toon("roof", Color("6b3a2a"), 0.05)
	var snow := _toon("snow_cap", Color("ffffff"), 0.04)
	var window := _glow("window", Color("ffd36a"), 1.8)
	for at in _ring(10, 12.0, 18.0):
		var yaw := atan2(at.x, at.z)
		var w := _rng.randf_range(1.6, 2.4)
		var h := _rng.randf_range(1.4, 2.0)
		_put(walls[_rng.randi() % walls.size()], _box(Vector3(w, h, w * 0.85)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
		_put(roof, _cyl(0.0, w * 0.82, 1.1, 4), at + Vector3(0, GROUND_Y + h + 0.5, 0), yaw + PI / 4.0)
		_put(snow, _cyl(0.0, w * 0.74, 0.7, 4), at + Vector3(0, GROUND_Y + h + 0.75, 0), yaw + PI / 4.0)
		var front := Vector3(-sin(yaw), 0, -cos(yaw))
		_put(window, _box(Vector3(0.36, 0.36, 0.06)), at + front * (w * 0.43) + Vector3(0, GROUND_Y + h * 0.55, 0), yaw)
	var pine := _toon("pine", Color("2f7a4a"), 0.05)
	var trunk := _toon("trunk", Color("6b3e22"), 0.04)
	var bauble_colors := [_glow("bauble_r", Color("ff4f5a"), 1.4), _glow("bauble_y", Color("ffcf3f"), 1.4), _glow("bauble_b", Color("5fa8ff"), 1.4)]
	for at in _ring(16, 9.0, 24.0):
		var s := _rng.randf_range(0.8, 1.4)
		_put(trunk, _cyl(0.15, 0.2, 0.6, 6), at + Vector3(0, GROUND_Y + 0.3 * s, 0), 0.0, Vector3.ONE * s)
		for k in 3:
			_put(pine, _cyl(0.0, (1.1 - k * 0.28) * s, 1.0 * s, 8), at + Vector3(0, GROUND_Y + (0.8 + k * 0.6) * s, 0))
			_put(snow, _cyl(0.0, (0.55 - k * 0.14) * s, 0.4 * s, 8), at + Vector3(0, GROUND_Y + (1.15 + k * 0.6) * s, 0))
		for k in 4:
			var a := _rng.randf() * TAU
			_put(bauble_colors[k % 3], _sphere(0.09 * s), at + Vector3(cos(a) * 0.6 * s, GROUND_Y + (0.9 + k * 0.35) * s, sin(a) * 0.6 * s))
	var post := _toon("lamp_post", Color("2a2d40"), 0.04)
	var lamp := _glow("lamp", Color("fff0b0"), 2.2)
	for at in _ring(8, 8.0, 9.5):
		_put(post, _cyl(0.06, 0.08, 2.2, 6), at + Vector3(0, GROUND_Y + 1.1, 0))
		_put(lamp, _sphere(0.2), at + Vector3(0, GROUND_Y + 2.35, 0))
	# A big parol (star lantern) glowing in the sky.
	_put(_glow("sky_parol", Color("ffcf3f"), 1.8), _cyl(0.0, 3.0, 0.4, 5), Vector3(28.0, 18.0, -45.0), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))


func _decor_harvest_farm() -> void:
	# A red barn with a white-trimmed door and a hay loft.
	var barn := _toon("barn_red", Color("c8341c"), 0.06)
	var trim := _toon("barn_trim", Color("fff6e8"), 0.04)
	var barn_roof := _toon("barn_roof", Color("5a2a1a"), 0.05)
	var barn_at := Vector3(-14.0, 0.0, -13.0)
	var barn_yaw := atan2(barn_at.x, barn_at.z)
	_put(barn, _box(Vector3(5.0, 3.2, 4.0)), barn_at + Vector3(0, GROUND_Y + 1.6, 0), barn_yaw)
	_put(barn_roof, _cyl(0.0, 3.6, 1.8, 4), barn_at + Vector3(0, GROUND_Y + 4.1, 0), barn_yaw + PI / 4.0, Vector3(1.0, 1.0, 0.8))
	var front := Vector3(-sin(barn_yaw), 0, -cos(barn_yaw))
	_put(trim, _box(Vector3(1.6, 2.0, 0.1)), barn_at + front * 2.02 + Vector3(0, GROUND_Y + 1.0, 0), barn_yaw)
	_put(barn, _box(Vector3(1.3, 1.75, 0.12)), barn_at + front * 2.05 + Vector3(0, GROUND_Y + 0.92, 0), barn_yaw)
	# Round hay bales, corn stalks and a pumpkin patch around the table.
	var hay := _toon("hay", Color("e8c25a"), 0.05)
	for at in _ring(9, 9.0, 13.0):
		var r := _rng.randf_range(0.6, 0.8)
		_put(hay, _cyl(r, r, 0.9, 14), at + Vector3(0, GROUND_Y + r, 0), atan2(at.x, at.z), Vector3.ONE, Vector3(0, 0, PI / 2.0))
	var stalk := _toon("corn_stalk", Color("7aa83a"), 0.03)
	var cob := _toon("corn_cob", Color("ffd23f"), 0.03)
	for at in _ring(26, 15.0, 22.0):
		var h := _rng.randf_range(1.8, 2.6)
		_put(stalk, _cyl(0.05, 0.08, h, 5), at + Vector3(0, GROUND_Y + h * 0.5, 0), 0.0, Vector3.ONE, Vector3(_rng.randf_range(-0.1, 0.1), 0, _rng.randf_range(-0.1, 0.1)))
		_put(stalk, _cyl(0.0, 0.18, 0.9, 4), at + Vector3(0.18, GROUND_Y + h * 0.6, 0), 0.0, Vector3(1.0, 1.0, 0.3), Vector3(0, 0, -0.9))
		_put(cob, _sphere(0.1), at + Vector3(0.07, GROUND_Y + h * 0.7, 0.05), 0.0, Vector3(0.8, 2.2, 0.8))
	var pumpkin := _toon("farm_pumpkin", Color("ff8a1f"), 0.05)
	var vine := _toon("farm_vine", Color("4a6b2a"), 0.03)
	for at in _ring(14, 7.6, 10.0):
		var size := _rng.randf_range(0.35, 0.6)
		_put(pumpkin, _sphere(1.0), at + Vector3(0, GROUND_Y + size * 0.7, 0), 0.0, Vector3(size, size * 0.75, size))
		_put(vine, _cyl(0.04, 0.06, 0.2, 5), at + Vector3(0, GROUND_Y + size * 1.4, 0))
	# A wooden fence.
	var wood := _toon("fence_wood", Color("a8783a"), 0.04)
	for i in 40:
		var a := TAU * i / 40.0
		var at := Vector3(cos(a), 0, sin(a)) * 16.0
		_put(wood, _box(Vector3(0.18, 1.1, 0.18)), at + Vector3(0, GROUND_Y + 0.55, 0))
	for y: float in [0.45, 0.9]:
		_put(wood, _torus(15.95, 16.05, 80), Vector3(0, GROUND_Y + y, 0))
	_put(_glow("harvest_sun", Color("ffcf6a"), 1.4), _sphere(7.0), Vector3(30.0, 14.0, -55.0))


func _decor_sunny_beach() -> void:
	# The sea: a wide band of blue water with a foam line, out beyond the sand toward the horizon.
	var sea := _toon("sea", Color("1fb3d6"), 0.0)
	_put(sea, _box(Vector3(160.0, 0.1, 70.0)), Vector3(0, GROUND_Y + 0.02, -62.0))
	var foam := _toon("foam", Color("ffffff"), 0.0)
	for i in 3:
		_put(foam, _box(Vector3(160.0, 0.06, 0.5)), Vector3(0, GROUND_Y + 0.05, -26.8 - i * 1.4))
	# Palm trees with bending trunks.
	var trunk := _toon("palm_trunk", Color("a8783a"), 0.04)
	var frond := _toon("palm_frond", Color("2fa84a"), 0.04)
	var coconut := _toon("coconut", Color("5a3a24"), 0.03)
	for at in _ring(9, 10.0, 18.0):
		var h := _rng.randf_range(3.2, 4.6)
		var lean := Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2))
		_put(trunk, _cyl(0.14, 0.24, h, 7), at + Vector3(0, GROUND_Y + h * 0.5, 0), 0.0, Vector3.ONE, lean)
		var top := at + Vector3(lean.z * h * 0.5, GROUND_Y + h, -lean.x * h * 0.5)
		for k in 6:
			var yaw := TAU * k / 6.0
			var out := Vector3(cos(yaw), 0, sin(yaw))
			_put_along(frond, _cyl(0.02, 0.32, 1.9, 4), top + out * 0.6 + Vector3(0, -0.1, 0), out, 1.25)
		_put(coconut, _sphere(0.16), top + Vector3(0.12, -0.15, 0.0))
		_put(coconut, _sphere(0.16), top + Vector3(-0.1, -0.18, 0.08))
	# Striped umbrellas, towels and a little sandcastle.
	var umbrella_colors := [_toon("umbrella_red", Color("ff4f5a"), 0.04), _toon("umbrella_yellow", Color("ffcf3f"), 0.04),
		_toon("umbrella_blue", Color("3d8bff"), 0.04)]
	var pole := _toon("umbrella_pole", Color("fff6e8"), 0.03)
	var towels := [_toon("towel_pink", Color("ff8ec0"), 0.02), _toon("towel_mint", Color("4dd6a8"), 0.02)]
	for at in _ring(7, 8.0, 11.0):
		_put(pole, _cyl(0.04, 0.04, 2.2, 5), at + Vector3(0, GROUND_Y + 1.1, 0))
		_put(umbrella_colors[_rng.randi() % umbrella_colors.size()], _cyl(0.05, 1.3, 0.5, 8), at + Vector3(0, GROUND_Y + 2.3, 0))
		_put(towels[_rng.randi() % towels.size()], _box(Vector3(0.9, 0.03, 1.7)), at + Vector3(0.9, GROUND_Y + 0.02, 0.3), _rng.randf() * TAU)
	var sand := _toon("castle_sand", Color("eccf8a"), 0.04)
	var castle_at := Vector3(9.0, 0.0, 6.0)
	_put(sand, _box(Vector3(1.6, 0.6, 1.6)), castle_at + Vector3(0, GROUND_Y + 0.3, 0))
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		_put(sand, _cyl(0.3, 0.34, 1.0, 8), castle_at + Vector3(cos(a) * 0.85, GROUND_Y + 0.5, sin(a) * 0.85))
	_put(_glow("beach_sun", Color("fff0a0"), 1.6), _sphere(6.0), Vector3(-26.0, 24.0, -60.0))


func _decor_lava_pit() -> void:
	var rock := _toon("basalt", Color("3a2b2e"), 0.07)
	for at in _ring(16, 8.0, 12.0):
		_put(rock, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.1, 0), _rng.randf() * TAU, _vary(0.85, 0.5, 0.7))
	var spire := _toon("spire", Color("2b1f22"), 0.1)
	var ember := _glow("spire_glow", Color("ff7a2a"), 1.6)
	for at in _ring(14, 15.0, 27.0):
		var h := _rng.randf_range(4.5, 8.5)
		_put(spire, _cyl(0.15, _rng.randf_range(1.0, 1.8), h, 7), at + Vector3(0, GROUND_Y + h * 0.5, 0), _rng.randf() * TAU,
			Vector3.ONE, Vector3(_rng.randf_range(-0.1, 0.1), 0, _rng.randf_range(-0.1, 0.1)))
		_put(ember, _cyl(0.22, 0.26, 0.4, 7), at + Vector3(0, GROUND_Y + 0.2, 0))
	_put(spire, _cyl(4.5, 15.0, 13.0, 12), Vector3(-30.0, GROUND_Y + 6.5, -34.0))
	_put(_glow("crater", Color("ffb04a"), 2.4), _cyl(4.2, 4.2, 0.3, 16), Vector3(-30.0, GROUND_Y + 13.0, -34.0))


func _decor_deep_space() -> void:
	# The board rests on a flat-topped asteroid floating in the void.
	var top := _toon("island_top", Color("8f87b5"), 0.1)
	var under := _toon("island_under", Color("5f5880"), 0.1)
	_put(top, _cyl(7.6, 7.6, 0.6, 24), Vector3(0, GROUND_Y - 0.32, 0))
	_put(under, _cyl(7.4, 1.2, 4.6, 14), Vector3(0, GROUND_Y - 2.9, 0))
	for i in 10:
		var a := TAU * i / 10.0 + _rng.randf_range(-0.2, 0.2)
		_put(under, _sphere(1.0), Vector3(cos(a) * 7.2, GROUND_Y - 0.9, sin(a) * 7.2), _rng.randf() * TAU, _vary(1.2, 0.8, 1.0))
	var rocks := _toon("asteroid", Color("7a7392"), 0.06)
	for at in _ring(22, 10.0, 17.0):
		_put(rocks, _sphere(1.0), at + Vector3(0, _rng.randf_range(-5.0, 1.0), 0), _rng.randf() * TAU, _vary(0.6, 0.45, 0.5))
	_put(_toon("planet_a", Color("ffb36b"), 0.15), _sphere(8.0), Vector3(-28.0, -9.0, -32.0))
	_put(_toon("planet_ring", Color("ffe0a8"), 0.1), _torus(10.5, 13.5, 48), Vector3(-28.0, -9.0, -32.0), 0.3, Vector3(1.0, 0.08, 1.0),
		Vector3(0.35, 0, 0.2))
	_put(_toon("planet_b", Color("6fb6ff"), 0.12), _sphere(5.0), Vector3(24.0, -12.0, -26.0))
	_put(_toon("planet_c", Color("c8c4e8"), 0.1), _sphere(3.2), Vector3(22.0, -6.0, 22.0))


# --- Particles --------------------------------------------------------------------------------

# --- Themed collections ------------------------------------------------------------------------

func _decor_great_wave_coast() -> void:
	# In the style of Hokusai's woodblock print: a towering wave on the left curling over to the
	# right in bands of indigo with pale printed lines, foam claws along its lip, smaller swells,
	# long boats in the trough and a snowy volcano small in the distance. The table stands on a pier.
	var deep := _toon("gw_deep", Color("1b2f6b"), 0.07)
	var mid := _toon("gw_mid", Color("2f5a9e"), 0.07)
	var light := _toon("gw_light", Color("7aa6d6"), 0.06)
	var line := _toon("gw_line", Color("dfe8f2"), 0.0)
	var foam := _toon("gw_foam", Color("f6efdc"), 0.05)
	# Back of the wave from the sea, up over the crest, and the lip curling down and in.
	var crest := [Vector2(-16.0, 0.0), Vector2(-11.0, 3.0), Vector2(-7.5, 7.5), Vector2(-4.5, 12.0),
		Vector2(-1.5, 15.0), Vector2(2.5, 16.4), Vector2(6.2, 15.0), Vector2(7.8, 11.9), Vector2(6.8, 9.4),
		Vector2(4.6, 8.8), Vector2(3.4, 10.2)]
	var bands := [[0.3, deep], [0.32, line], [0.44, deep], [0.46, line], [0.58, mid], [0.6, line],
		[0.72, mid], [0.74, line], [0.94, light], [1.0, foam]]
	var big := _wave(crest, bands, Vector3(-22.0, GROUND_Y, -36.0), 30.0, 1.0)
	_foam_claws(big, foam, 1.0)
	# Smaller swells: one rising in front of the big wave, two far right.
	_foam_claws(_wave(crest, bands, Vector3(-6.0, GROUND_Y, -27.0), 14.0, 0.38), foam, 0.4)
	_foam_claws(_wave(crest, bands, Vector3(14.0, GROUND_Y, -40.0), 22.0, 0.5), foam, 0.5)
	_foam_claws(_wave(crest, bands, Vector3(30.0, GROUND_Y, -30.0), 16.0, 0.34), foam, 0.36)
	# Long boats riding the trough, each with a row of crouching rowers.
	var hull := _toon("gw_boat", Color("e9dcb8"), 0.05)
	var rower := _toon("gw_rower", Color("1b2f6b"), 0.04)
	for i in 3:
		var at := Vector3(-14.0 + i * 7.5, GROUND_Y + 0.9 + i * 0.4, -26.5 - i * 1.5)
		var tilt := Vector3(0, 0, 0.32 - i * 0.18)
		_put(hull, _box(Vector3(9.0, 0.6, 1.3)), at, 0.12, Vector3.ONE, tilt)
		for k in 8:
			var off := Vector3(-3.5 + k * 1.0, 0.0, 0.0).rotated(Vector3.FORWARD, -tilt.z)
			_put(rower, _sphere(0.34), at + off + Vector3(0, 0.5, 0), 0.0, Vector3(1.0, 0.8, 1.0))
	# The volcano: small, snowy and far off, seen through the trough.
	_put(_toon("gw_peak", Color("3e5a8e"), 0.06), _cyl(0.0, 9.0, 6.6, 12), Vector3(6.0, GROUND_Y + 3.3, -78.0))
	_put(_toon("gw_snow", Color("ffffff"), 0.05), _cyl(0.0, 3.4, 2.5, 12), Vector3(6.0, GROUND_Y + 5.4, -78.0))
	# Pale printed clouds and a small vermilion seal of a sun.
	var cloud := _toon("gw_cloud", Color("f6efdc"), 0.04)
	for i in 4:
		_put(cloud, _sphere(1.0), Vector3(-26.0 + i * 17.0, 18.0 + (i % 2) * 2.5, -62.0), 0.0, Vector3(7.0, 0.9, 1.4))
	_put(_glow("gw_sun", Color("d8341c"), 1.0), _sphere(3.2), Vector3(34.0, 21.0, -66.0))
	# The pier the table stands on: planks with dark seams and posts down into the water.
	var plank := _toon("gw_pier", Color("9c7b58"), 0.05)
	var seam := _toon("gw_pier_seam", Color("5e4430"), 0.0)
	_put(plank, _box(Vector3(13.0, 0.4, 13.0)), Vector3(0, GROUND_Y - 0.12, 0))
	for i in 7:
		_put(seam, _box(Vector3(0.06, 0.02, 13.0)), Vector3(-5.6 + i * 1.866, GROUND_Y + 0.09, 0))
	for x: float in [-6.2, 6.2]:
		for z: float in [-6.2, 6.2]:
			_put(seam, _cyl(0.3, 0.34, 2.4, 8), Vector3(x, GROUND_Y - 0.8, z))


## Sweeps a woodblock wave and returns its lip points for the foam claws. `points` trace the back
## and crest in (x, y) from the sea up and over the curl (Catmull-Rom smoothed); the profile gets a
## thickness (deep at the base, thin at the lip) and is swept `width` along z around `at`, sinking
## into the sea at both ends. `bands`: [[up to s, toon key], ...] colour it from base to lip.
func _wave(points: Array, bands: Array, at: Vector3, width: float, size: float) -> Array:
	var curve := _catmull(points, 8)
	var n := curve.size()
	var lens: Array[float] = [0.0]
	for i in range(1, n):
		lens.append(lens[i - 1] + curve[i].distance_to(curve[i - 1]))
	var total := lens[n - 1]
	var normals: Array[Vector2] = []
	var inner: Array[Vector2] = []
	for i in n:
		var t := (curve[mini(i + 1, n - 1)] - curve[maxi(i - 1, 0)]).normalized()
		var nrm := Vector2(-t.y, t.x)  # Left of travel: the wave's outside.
		normals.append(nrm)
		inner.append(curve[i] - nrm * lerpf(2.6, 0.3, lens[i] / total))
	var tools := {}
	for band: Array in bands:
		if not tools.has(band[1]):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[band[1]] = st
	var slices := 16
	var base_x: float = (points[0] as Vector2).x
	var place := func(p: Vector2, u: float) -> Vector3:
		var f := maxf(0.06, pow(sin(PI * u), 0.55))  # Sinks into the sea at both ends.
		var wobble := sin(u * 2.6 + at.x) * 1.2 * size
		return at + Vector3((base_x + (p.x - base_x) * lerpf(0.75, 1.0, f)) * size + wobble, p.y * f * size, (u - 0.5) * width)
	var lip: Array = []
	var used := {bands[-1][1]: true}  # The lip's colour always has the rim.
	for j in slices:
		var u0 := j / float(slices)
		var u1 := (j + 1) / float(slices)
		for i in n - 1:
			var s := (lens[i] + lens[i + 1]) * 0.5 / total
			var key: String = bands[-1][1]
			for band: Array in bands:
				if s <= float(band[0]):
					key = band[1]
					break
			var st: SurfaceTool = tools[key]
			used[key] = true
			var m0 := Vector3(normals[i].x, normals[i].y, 0.0)
			var m1 := Vector3(normals[i + 1].x, normals[i + 1].y, 0.0)
			var o00: Vector3 = place.call(curve[i], u0)
			var o10: Vector3 = place.call(curve[i + 1], u0)
			var o01: Vector3 = place.call(curve[i], u1)
			var o11: Vector3 = place.call(curve[i + 1], u1)
			ShapeKit._smooth(st, [o00, o10, o11], [m0, m1, m1])
			ShapeKit._smooth(st, [o00, o11, o01], [m0, m1, m0])
			var i00: Vector3 = place.call(inner[i], u0)
			var i10: Vector3 = place.call(inner[i + 1], u0)
			var i01: Vector3 = place.call(inner[i], u1)
			var i11: Vector3 = place.call(inner[i + 1], u1)
			var hollow: String = key if s > 0.93 else bands[0][1]  # Under the curl: deep indigo.
			used[hollow] = true
			ShapeKit._smooth(tools[hollow], [i00, i11, i10], [-m0, -m1, -m1])
			ShapeKit._smooth(tools[hollow], [i00, i01, i11], [-m0, -m0, -m1])
		# The thin rim at the lip joins the outside to the inside.
		var tip := curve[n - 1]
		var rim := Vector3((curve[n - 1] - curve[n - 2]).normalized().x, (curve[n - 1] - curve[n - 2]).normalized().y, 0.0)
		var a0: Vector3 = place.call(tip, u0)
		var a1: Vector3 = place.call(tip, u1)
		var b0: Vector3 = place.call(inner[n - 1], u0)
		var b1: Vector3 = place.call(inner[n - 1], u1)
		ShapeKit._face(tools[bands[-1][1]], [a0, b0, b1], rim)
		ShapeKit._face(tools[bands[-1][1]], [a0, b1, a1], rim)
		# Lip points for the claws: along the curl, with the outward direction there.
		var u := (u0 + u1) * 0.5
		for k: int in [n - 20, n - 12]:
			lip.append([place.call(curve[k], u), Vector3(normals[k].x, normals[k].y, 0.0), size])
	for key: String in tools:
		if used.has(key):
			_put(key, (tools[key] as SurfaceTool).commit(), Vector3.ZERO)
	return lip


## Foam claws along a wave's lip: little pale fingers reaching out and down, and foam beads.
func _foam_claws(lip: Array, foam: String, size: float) -> void:
	var finger := _cyl(0.0, 0.42 * size, 1.0 * size, 6)
	for k in lip.size():
		var at: Vector3 = lip[k][0]
		var out: Vector3 = lip[k][1]
		if k % 2 == 0:
			var dir := (out + Vector3(0.9, -0.2, 0.0)).normalized()  # Reaching forward, over the hollow.
			_put_along(foam, finger, at + dir * 0.6 * size, Vector3(signf(dir.x) if dir.x != 0.0 else 1.0, 0.0, 0.0), acos(clampf(dir.y, -1.0, 1.0)))
		else:
			_put(foam, _sphere(0.5 * size), at + out * 0.3 * size, 0.0, Vector3(1.3, 0.8, 1.3))


## Catmull-Rom points through `points` (Vector2), `per` steps between each pair.
static func _catmull(points: Array, per: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var last := points.size() - 1
	for i in last:
		var p0: Vector2 = points[maxi(i - 1, 0)]
		var p1: Vector2 = points[i]
		var p2: Vector2 = points[i + 1]
		var p3: Vector2 = points[mini(i + 2, last)]
		for k in per:
			var t := k / float(per)
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	out.append(points[last])
	return out


func _decor_pirate_ship_deck() -> void:
	# The deck the table stands on: planks, rails, masts with sails, barrels and cannons.
	var deck := _toon("deck", Color("a8703a"), 0.06)
	var seam := _toon("deck_seam", Color("6b3e22"), 0.0)
	_put(deck, _box(Vector3(20.0, 0.5, 46.0)), Vector3(0, GROUND_Y - 0.2, 0))
	for i in 11:
		_put(seam, _box(Vector3(0.06, 0.02, 46.0)), Vector3(-9.0 + i * 1.8, GROUND_Y + 0.06, 0))
	var rail := _toon("rail", Color("6b3e22"), 0.05)
	for side: float in [-1.0, 1.0]:
		_put(rail, _box(Vector3(0.3, 1.1, 46.0)), Vector3(side * 10.0, GROUND_Y + 0.5, 0))
		for i in 12:
			_put(rail, _cyl(0.1, 0.12, 1.0, 6), Vector3(side * 10.0, GROUND_Y + 0.5, -22.0 + i * 4.0))
	var mast := _toon("mast", Color("8a5a2a"), 0.06)
	var sail := _toon("sail", Color("fff4e0"), 0.05)
	var stripe := _toon("sail_stripe", Color("c8342d"), 0.03)
	for z: float in [-20.0, 20.0]:
		_put(mast, _cyl(0.32, 0.4, 16.0, 10), Vector3(0, GROUND_Y + 8.0, z))
		for k in 2:
			var y := GROUND_Y + 6.0 + k * 5.0
			_put(mast, _cyl(0.14, 0.14, 9.0 - k * 2.0, 6), Vector3(0, y + 2.4, z), 0.0, Vector3.ONE, Vector3(0, 0, PI / 2.0))
			_put(sail, _sphere(1.0), Vector3(0, y, z - 0.5), 0.0, Vector3(4.2 - k, 2.4, 0.5))
			_put(stripe, _box(Vector3(8.0 - k * 2.0, 0.5, 0.1)), Vector3(0, y, z - 0.98))
		_put(mast, _torus(0.6, 1.1, 16), Vector3(0, GROUND_Y + 14.0, z))
		_put(_toon("jolly", Color("1d1736"), 0.03), _box(Vector3(1.6, 1.0, 0.05)), Vector3(0.9, GROUND_Y + 16.2, z))
	var barrel := _toon("barrel", Color("b8783a"), 0.05)
	var hoop := _toon("hoop", Color("4a4f5e"), 0.03)
	for at: Vector3 in [Vector3(-8.2, 0, -7.0), Vector3(-7.4, 0, -8.0), Vector3(8.0, 0, 8.0), Vector3(7.2, 0, 9.0), Vector3(-8.0, 0, 9.5)]:
		_put(barrel, _cyl(0.5, 0.5, 1.1, 12), at + Vector3(0, GROUND_Y + 0.55, 0))
		_put(hoop, _torus(0.49, 0.56, 16), at + Vector3(0, GROUND_Y + 0.3, 0))
		_put(hoop, _torus(0.49, 0.56, 16), at + Vector3(0, GROUND_Y + 0.8, 0))
	var iron := _toon("cannon", Color("2a2d40"), 0.05)
	for side: float in [-1.0, 1.0]:
		for z: float in [-5.0, 0.0, 5.0]:
			_put(iron, _cyl(0.22, 0.3, 1.8, 10), Vector3(side * 9.2, GROUND_Y + 0.7, z), 0.0, Vector3.ONE, Vector3(0, 0, side * PI / 2.0))
	# The open sea all around, with a distant island.
	_put(_toon("island", Color("e8d090"), 0.06), _sphere(1.0), Vector3(-38.0, GROUND_Y, -46.0), 0.0, Vector3(9.0, 2.0, 6.0))
	_put(_toon("island_palm", Color("2fa84a"), 0.05), _sphere(1.0), Vector3(-38.0, GROUND_Y + 3.4, -46.0), 0.0, Vector3(2.6, 1.0, 2.6))
	_put(_glow("pirate_sun", Color("fff0a0"), 1.5), _sphere(6.0), Vector3(30.0, 22.0, -60.0))


func _decor_bamboo_grove() -> void:
	var cane := _toon("bamboo", Color("7ab84a"), 0.04)
	var node := _toon("bamboo_node", Color("5a9a32"), 0.02)
	var leaf := _toon("bamboo_leaf", Color("4f9a3a"), 0.03)
	for at in _ring(46, 17.0, 27.0):
		var h := _rng.randf_range(6.0, 11.0)
		var lean := Vector3(_rng.randf_range(-0.08, 0.08), 0, _rng.randf_range(-0.08, 0.08))
		_put(cane, _cyl(0.14, 0.16, h, 8), at + Vector3(0, GROUND_Y + h * 0.5, 0), 0.0, Vector3.ONE, lean)
		for k in int(h / 1.4):
			_put(node, _torus(0.12, 0.2, 10), at + Vector3(lean.z * k * 1.4, GROUND_Y + 1.0 + k * 1.4, -lean.x * k * 1.4))
		_put(leaf, _sphere(1.0), at + Vector3(lean.z * h, GROUND_Y + h, -lean.x * h), 0.0, Vector3(1.1, 0.35, 0.7))
	# A red shrine gate, stone lanterns and red maples around the clearing.
	var red := _toon("torii", Color("d6332a"), 0.06)
	var black := _toon("torii_top", Color("2a1a14"), 0.05)
	var gate := Vector3(0, 0, -21.0)
	for side: float in [-1.0, 1.0]:
		_put(red, _cyl(0.32, 0.36, 6.0, 12), gate + Vector3(side * 3.0, GROUND_Y + 3.0, 0))
	_put(black, _box(Vector3(8.6, 0.5, 0.7)), gate + Vector3(0, GROUND_Y + 6.2, 0))
	_put(red, _box(Vector3(7.4, 0.4, 0.5)), gate + Vector3(0, GROUND_Y + 5.2, 0))
	var stone := _toon("lantern_stone", Color("a8a8a0"), 0.05)
	var light := _glow("lantern_light", Color("ffd58a"), 1.8)
	for at in _ring(6, 8.2, 9.0):
		_put(stone, _cyl(0.22, 0.3, 1.0, 8), at + Vector3(0, GROUND_Y + 0.5, 0))
		_put(light, _box(Vector3(0.42, 0.36, 0.42)), at + Vector3(0, GROUND_Y + 1.2, 0))
		_put(stone, _cyl(0.0, 0.55, 0.4, 6), at + Vector3(0, GROUND_Y + 1.58, 0))
	var maple := _toon("maple", Color("e8442a"), 0.05)
	var trunk := _toon("maple_trunk", Color("5a3a24"), 0.04)
	for at in _ring(6, 24.0, 30.0):
		_put(trunk, _cyl(0.25, 0.4, 3.0, 7), at + Vector3(0, GROUND_Y + 1.5, 0))
		_put(maple, _sphere(1.0), at + Vector3(0, GROUND_Y + 4.0, 0), 0.0, Vector3(2.8, 2.0, 2.8))


func _decor_moonlit_rooftops() -> void:
	var roof := _toon("night_roof", Color("2a2350"), 0.06)
	var wall := _toon("night_wall", Color("4a4570"), 0.05)
	var window := _glow("night_window", Color("ffcf6a"), 1.6)
	for at in _ring(16, 15.0, 24.0):
		var yaw := atan2(at.x, at.z)
		var w := _rng.randf_range(2.4, 3.6)
		var h := _rng.randf_range(1.6, 3.4)
		_put(wall, _box(Vector3(w, h, w * 0.8)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
		_put(roof, _cyl(0.0, w * 0.86, 1.3, 4), at + Vector3(0, GROUND_Y + h + 0.6, 0), yaw + PI / 4.0, Vector3(1.0, 1.0, 0.8))
		if _rng.randf() < 0.7:
			var front := Vector3(-sin(yaw), 0, -cos(yaw))
			_put(window, _box(Vector3(0.5, 0.4, 0.06)), at + front * (w * 0.41) + Vector3(0, GROUND_Y + h * 0.55, 0), yaw)
	# A five-roofed pagoda and strings of red paper lanterns.
	var pagoda := Vector3(-16.0, 0, -18.0)
	for k in 5:
		var s := 1.0 - k * 0.15
		_put(wall, _box(Vector3(3.0 * s, 1.5, 3.0 * s)), pagoda + Vector3(0, GROUND_Y + 0.75 + k * 1.8, 0))
		_put(roof, _cyl(0.0, 3.1 * s, 0.8, 4), pagoda + Vector3(0, GROUND_Y + 1.8 + k * 1.8, 0), PI / 4.0)
	var lantern := _glow("red_paper_lantern", Color("ff4a3a"), 1.7)
	for at in _ring(14, 9.0, 10.5):
		_put(lantern, _sphere(1.0), at + Vector3(0, GROUND_Y + 1.6, 0), 0.0, Vector3(0.28, 0.36, 0.28))
	_put(_glow("big_moon_pale", Color("e8e6ff"), 1.4), _sphere(7.0), Vector3(26.0, 22.0, -52.0))


## A tall block with lit windows (cities, towns).
func _building(at: Vector3, size: Vector3, wall_key: String, window_key: String, yaw: float, tilt := Vector3.ZERO) -> void:
	_put(wall_key, _box(size), at + Vector3(0, GROUND_Y + size.y * 0.5, 0), yaw, Vector3.ONE, tilt)
	if window_key == "" or tilt != Vector3.ZERO:
		return
	var front := Vector3(-sin(yaw), 0, -cos(yaw))
	var across := Vector3(cos(yaw), 0, -sin(yaw))
	var rows := int(size.y / 1.2)
	for r in rows:
		for c in 2:
			if _rng.randf() < 0.65:
				var p := at + front * (size.z * 0.5 + 0.02) + across * ((c - 0.5) * size.x * 0.45) + Vector3(0, GROUND_Y + 0.9 + r * 1.2, 0)
				_put(window_key, _box(Vector3(size.x * 0.22, 0.45, 0.04)), p, yaw)


func _decor_robot_hangar() -> void:
	# Original blocky giant robots standing guard in a ring, under gantries.
	var armour := _toon("robot_armour", Color("e8eef8"), 0.07)
	var dark := _toon("robot_frame", Color("4f5a74"), 0.07)
	var accent := _toon("robot_accent", Color("2f6bd8"), 0.06)
	var visor := _glow("robot_visor", Color("3ad6ff"), 2.0)
	for at in _ring(5, 21.0, 23.0):
		var yaw := atan2(at.x, at.z)
		for side: float in [-1.0, 1.0]:
			var leg := at + Vector3(cos(yaw), 0, -sin(yaw)) * side * 1.1
			_put(dark, _box(Vector3(1.0, 4.2, 1.2)), leg + Vector3(0, GROUND_Y + 2.1, 0), yaw)
			_put(accent, _box(Vector3(1.3, 0.8, 1.6)), leg + Vector3(0, GROUND_Y + 0.4, 0), yaw)
		_put(armour, _box(Vector3(3.6, 3.2, 2.2)), at + Vector3(0, GROUND_Y + 5.8, 0), yaw)
		_put(accent, _box(Vector3(2.0, 1.0, 2.3)), at + Vector3(0, GROUND_Y + 5.2, 0), yaw)
		for side: float in [-1.0, 1.0]:
			var arm := at + Vector3(cos(yaw), 0, -sin(yaw)) * side * 2.5
			_put(armour, _box(Vector3(1.6, 1.2, 1.8)), arm + Vector3(0, GROUND_Y + 7.0, 0), yaw)
			_put(dark, _box(Vector3(0.9, 3.0, 0.9)), arm + Vector3(0, GROUND_Y + 5.0, 0), yaw)
		_put(armour, _box(Vector3(1.6, 1.3, 1.5)), at + Vector3(0, GROUND_Y + 8.1, 0), yaw)
		var front := Vector3(-sin(yaw), 0, -cos(yaw))
		_put(visor, _box(Vector3(1.2, 0.3, 0.1)), at + front * 0.76 + Vector3(0, GROUND_Y + 8.2, 0), yaw)
	# Gantries, hazard barriers and crates.
	var steel := _toon("gantry", Color("8a94a6"), 0.05)
	for at in _ring(8, 27.0, 29.0):
		_put(steel, _box(Vector3(0.5, 12.0, 0.5)), at + Vector3(0, GROUND_Y + 6.0, 0))
	_put(steel, _torus(27.8, 28.4, 64), Vector3(0, GROUND_Y + 11.0, 0))
	var yellow := _toon("hazard_y", Color("ffb020"), 0.04)
	var black := _toon("hazard_k", Color("1d1736"), 0.04)
	for i in 32:
		var a := TAU * i / 32.0
		_put(yellow if i % 2 == 0 else black, _box(Vector3(1.4, 0.7, 0.4)), Vector3(cos(a), 0, sin(a)) * 11.0 + Vector3(0, GROUND_Y + 0.35, 0), -a + PI / 2.0)
	var crate := _toon("crate", Color("6a7a5a"), 0.05)
	for at in _ring(7, 12.5, 15.0):
		_put(crate, _box(Vector3(1.2, 1.2, 1.2)), at + Vector3(0, GROUND_Y + 0.6, 0), _rng.randf() * TAU)


func _decor_kaiju_city() -> void:
	var walls := [_toon("city_a", Color("8a8fa0"), 0.05), _toon("city_b", Color("a8acb8"), 0.05), _toon("city_c", Color("6a7080"), 0.05)]
	var lit := _glow("city_window", Color("ffd58a"), 1.6)
	for at in _ring(28, 19.0, 30.0):
		var size := Vector3(_rng.randf_range(2.0, 3.4), _rng.randf_range(4.0, 11.0), _rng.randf_range(2.0, 3.4))
		var toppled := _rng.randf() < 0.18
		var tilt := Vector3(_rng.randf_range(-0.35, 0.35), 0, _rng.randf_range(0.2, 0.4)) if toppled else Vector3.ZERO
		_building(at, size, walls[_rng.randi() % walls.size()], lit, atan2(at.x, at.z), tilt)
	# Smoke columns rising from the rubble.
	var smoke := _toon("smoke", Color("4a4048"), 0.0)
	for at in _ring(5, 21.0, 27.0):
		for k in 4:
			_put(smoke, _sphere(1.0 + k * 0.4), at + Vector3(k * 0.4, GROUND_Y + 3.0 + k * 2.2, 0))
	# The giant: a round, horned silhouette with glowing eyes, wading through the far city.
	var hide := _toon("kaiju_hide", Color("3a3a48"), 0.1)
	var at := Vector3(-24.0, GROUND_Y, -42.0)
	_put(hide, _sphere(1.0), at + Vector3(0, 9.0, 0), 0.0, Vector3(6.0, 8.5, 5.0))
	_put(hide, _sphere(3.4), at + Vector3(1.0, 18.5, 1.0))
	for side: float in [-1.0, 1.0]:
		_put(hide, _cyl(0.0, 0.9, 4.0, 8), at + Vector3(side * 2.4, 22.0, 1.0), 0.0, Vector3.ONE, Vector3(0, 0, -side * 0.45))
		_put(hide, _capsule(1.0, 6.0), at + Vector3(side * 6.0, 11.0, 2.0), 0.0, Vector3.ONE, Vector3(0.6, 0, side * 0.7))
		_put(_glow("kaiju_eye", Color("ffcf3f"), 2.4), _sphere(0.6), at + Vector3(1.0 + side * 1.3, 19.0, 3.8))
	_put(_glow("dusk_sun", Color("ff8a3a"), 1.3), _sphere(7.0), Vector3(30.0, 12.0, -60.0))


func _decor_synthwave_sunset() -> void:
	# A huge striped sunset sun, wireframe-style mountains and palm silhouettes.
	var sun_at := Vector3(0.0, 14.0, -70.0)
	_put(_glow("synth_sun", Color("ffb020"), 1.5), _sphere(16.0), sun_at)
	var band := _toon("synth_band", Color("2a0a3a"), 0.0)
	for k in 6:
		_put(band, _box(Vector3(36.0, 0.5 + k * 0.25, 0.4)), sun_at + Vector3(0, -2.0 - k * 2.4, 16.5))
	var hill := _toon("synth_hill", Color("2a0a4a"), 0.0)
	var edge := _glow("synth_edge", Color("ff4fa8"), 1.8)
	for at in _ring(12, 34.0, 44.0):
		var h := _rng.randf_range(6.0, 14.0)
		var r := h * 0.9
		_put(hill, _cyl(0.0, r, h, 6), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		_put(edge, _cyl(0.0, r * 0.22, h * 0.22, 6), at + Vector3(0, GROUND_Y + h * 0.89 + 0.02, 0))
		_put(edge, _torus(r - 0.3, r, 24), at + Vector3(0, GROUND_Y + 0.05, 0))
	var trunk := _toon("synth_palm", Color("12062a"), 0.0)
	for at in _ring(8, 17.0, 24.0):
		var h := _rng.randf_range(4.0, 6.0)
		_put(trunk, _cyl(0.12, 0.22, h, 6), at + Vector3(0, GROUND_Y + h * 0.5, 0), 0.0, Vector3.ONE, Vector3(0.12, 0, 0.0))
		for k in 6:
			var yaw := TAU * k / 6.0
			var out := Vector3(cos(yaw), 0, sin(yaw))
			_put_along(trunk, _cyl(0.02, 0.3, 2.0, 4), at + Vector3(0.5, GROUND_Y + h, 0) + out * 0.6, out, 1.3)


func _decor_pixel_hills() -> void:
	# Everything is made of blocks: two-tone terraced hills, block trees, block clouds, floating gem
	# crates with a plus mark and pink gem pickups.
	var grass := _toon("px_grass", Color("6fd06a"), 0.05)
	var turf := _toon("px_turf", Color("2f9a5a"), 0.05)
	for at in _ring(10, 22.0, 32.0):
		var steps := 2 + _rng.randi() % 3
		for k in steps:
			var w := 8.0 - k * 2.0
			_put(turf, _box(Vector3(w, 1.6, w)), at + Vector3(0, GROUND_Y + 0.8 + k * 1.6, 0))
			_put(grass, _box(Vector3(w + 0.1, 0.4, w + 0.1)), at + Vector3(0, GROUND_Y + 1.5 + k * 1.6, 0))
	var trunk := _toon("px_trunk", Color("8a4a1e"), 0.04)
	var leaves := _toon("px_leaves", Color("2f9a3a"), 0.05)
	for at in _ring(10, 14.0, 20.0):
		_put(trunk, _box(Vector3(0.6, 2.0, 0.6)), at + Vector3(0, GROUND_Y + 1.0, 0))
		_put(leaves, _box(Vector3(2.0, 1.4, 2.0)), at + Vector3(0, GROUND_Y + 2.6, 0))
		_put(leaves, _box(Vector3(1.2, 0.8, 1.2)), at + Vector3(0, GROUND_Y + 3.7, 0))
	var cloud := _toon("px_cloud", Color("ffffff"), 0.04)
	for i in 7:
		var at := Vector3(-30.0 + i * 10.0, 14.0 + (i % 3) * 2.0, -30.0 - (i % 2) * 8.0)
		_put(cloud, _box(Vector3(4.0, 1.2, 1.6)), at)
		_put(cloud, _box(Vector3(2.0, 1.0, 1.6)), at + Vector3(0, 1.0, 0))
	# Gem crates: teal blocks with violet corner studs and a glowing violet plus on every side.
	var crate := _toon("px_crate", Color("27c4b4"), 0.05)
	var stud := _toon("px_stud", Color("7b4fe0"), 0.03)
	var plus := _glow("px_plus", Color("c9a8ff"), 1.3)
	for at in _ring(6, 13.0, 15.0):
		var c := at + Vector3(0, GROUND_Y + 4.5, 0)
		_put(crate, _box(Vector3(1.0, 1.0, 1.0)), c)
		for corner: Vector3 in [Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1),
				Vector3(1, -1, 1), Vector3(-1, -1, 1), Vector3(1, -1, -1), Vector3(-1, -1, -1)]:
			_put(stud, _box(Vector3(0.24, 0.24, 0.24)), c + corner * 0.45)
		_put(plus, _box(Vector3(0.5, 0.14, 1.04)), c)
		_put(plus, _box(Vector3(0.14, 0.5, 1.04)), c)
		_put(plus, _box(Vector3(1.04, 0.14, 0.5)), c)
		_put(plus, _box(Vector3(1.04, 0.5, 0.14)), c)
	# Gem pickups: little pink octahedra (two four-sided pyramids), turned 45 degrees.
	var gem := _glow("px_gem", Color("ff6fb8"), 1.3)
	for at in _ring(12, 9.0, 12.0):
		var g := at + Vector3(0, GROUND_Y + 1.6, 0)
		_put(gem, _cyl(0.0, 0.3, 0.36, 4), g + Vector3(0, 0.18, 0), PI / 4.0)
		_put(gem, _cyl(0.3, 0.0, 0.36, 4), g - Vector3(0, 0.18, 0), PI / 4.0)


func _decor_frontier_town() -> void:
	# A main street of false-front buildings with porches, a water tower and cacti.
	var walls := [_toon("ww_wall_a", Color("c8803f"), 0.05), _toon("ww_wall_b", Color("a8643a"), 0.05), _toon("ww_wall_c", Color("d8b070"), 0.05)]
	var porch := _toon("ww_porch", Color("6b3e22"), 0.04)
	for at in _ring(10, 18.0, 21.0):
		var yaw := atan2(at.x, at.z)
		var w := _rng.randf_range(3.0, 4.2)
		var h := _rng.randf_range(3.0, 4.6)
		_put(walls[_rng.randi() % walls.size()], _box(Vector3(w, h, 3.0)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
		_put(walls[_rng.randi() % walls.size()], _box(Vector3(w * 0.9, 1.0, 0.2)), at + Vector3(0, GROUND_Y + h + 0.5, 0), yaw)
		var front := Vector3(-sin(yaw), 0, -cos(yaw))
		_put(porch, _box(Vector3(w, 0.15, 1.4)), at + front * 2.2 + Vector3(0, GROUND_Y + 2.4, 0), yaw)
		for side: float in [-1.0, 1.0]:
			var post := at + front * 2.8 + Vector3(cos(yaw), 0, -sin(yaw)) * side * w * 0.42
			_put(porch, _cyl(0.07, 0.07, 2.4, 6), post + Vector3(0, GROUND_Y + 1.2, 0))
	var tower := Vector3(18.0, 0, -12.0)
	var wood := _toon("ww_tower", Color("8a5a2a"), 0.05)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		_put(wood, _cyl(0.12, 0.12, 6.0, 6), tower + Vector3(cos(a) * 1.4, GROUND_Y + 3.0, sin(a) * 1.4))
	_put(wood, _cyl(1.9, 1.9, 2.4, 14), tower + Vector3(0, GROUND_Y + 7.2, 0))
	_put(wood, _cyl(0.0, 2.1, 1.0, 14), tower + Vector3(0, GROUND_Y + 8.9, 0))
	var cactus := _toon("ww_cactus", Color("4fa04a"), 0.05)
	for at in _ring(10, 9.0, 12.0):
		var h := _rng.randf_range(1.4, 2.4)
		_put(cactus, _capsule(0.25, h), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		_put(cactus, _capsule(0.15, 0.9), at + Vector3(0.38, GROUND_Y + h * 0.6, 0), 0.0, Vector3.ONE, Vector3(0, 0, -0.4))
	var mesa := _toon("ww_mesa", Color("c8643a"), 0.08)
	for at in _ring(6, 36.0, 46.0):
		_put(mesa, _cyl(5.5, 7.0, _rng.randf_range(6.0, 10.0), 9), at + Vector3(0, GROUND_Y + 3.5, 0))
	_put(_glow("noon_sun", Color("fff0b0"), 1.6), _sphere(6.0), Vector3(-20.0, 28.0, -55.0))


func _decor_airship_dock() -> void:
	# Brass pipes, standing gears, smokestacks and airships moored overhead.
	var brass := _toon("sp_brass", Color("d8a03a"), 0.05)
	var copper := _toon("sp_copper", Color("c8743a"), 0.05)
	var iron := _toon("sp_iron", Color("4a4048"), 0.05)
	for at in _ring(6, 18.0, 21.0):
		var yaw := atan2(at.x, at.z)
		var r := _rng.randf_range(1.6, 2.6)
		_put(brass, _torus(r - 0.4, r, 24), at + Vector3(0, GROUND_Y + r, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		for k in 12:
			var a := TAU * k / 12.0
			_put(brass, _box(Vector3(0.4, 0.4, 0.3)), at + Vector3(0, GROUND_Y + r, 0) + Vector3(cos(a) * cos(yaw), sin(a), -cos(a) * sin(yaw)) * r, yaw)
		_put(iron, _cyl(0.25, 0.25, 0.5, 8), at + Vector3(0, GROUND_Y + r, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for i in 10:
		var a := TAU * i / 10.0
		_put(copper, _cyl(0.25, 0.25, 3.2, 10), Vector3(cos(a), 0, sin(a)) * 12.0 + Vector3(0, GROUND_Y + 0.3, 0), -a, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		_put(iron, _cyl(0.32, 0.32, 0.3, 10), Vector3(cos(a), 0, sin(a)) * 12.0 + Vector3(0, GROUND_Y + 0.3, 0), -a + PI / 2.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var smoke := _toon("sp_smoke", Color("d8d0c4"), 0.0)
	for at in _ring(5, 19.0, 24.0):
		_put(iron, _cyl(0.8, 1.0, 9.0, 10), at + Vector3(0, GROUND_Y + 4.5, 0))
		for k in 3:
			_put(smoke, _sphere(1.0 + k * 0.5), at + Vector3(k * 0.6, GROUND_Y + 10.0 + k * 1.6, 0))
	var envelope := _toon("sp_balloon", Color("c8a070"), 0.06)
	var gondola := _toon("sp_gondola", Color("6b3e22"), 0.05)
	for i in 3:
		var at := Vector3(-20.0 + i * 18.0, 13.0 + i * 2.0, -24.0 + i * 6.0)
		_put(envelope, _sphere(1.0), at, 0.4 * i, Vector3(5.0, 1.8, 1.8))
		_put(brass, _torus(1.7, 1.9, 20), at, 0.4 * i, Vector3(1.0, 1.0, 1.0), Vector3(0, 0, PI / 2.0))
		_put(gondola, _box(Vector3(2.4, 0.8, 1.0)), at + Vector3(0, -2.4, 0), 0.4 * i)


func _decor_fjord_longhouse() -> void:
	# A fjord between snowy mountains, a longhouse, a moored longship and standing runestones.
	_put(_toon("fjord_water", Color("2f5f8a"), 0.0), _box(Vector3(170.0, 0.1, 60.0)), Vector3(0, GROUND_Y + 0.02, -60.0))
	var rock := _toon("fjord_rock", Color("6a7488"), 0.08)
	var snow := _toon("fjord_snow", Color("ffffff"), 0.06)
	for at in _ring(9, 40.0, 52.0):
		var h := _rng.randf_range(12.0, 22.0)
		_put(rock, _cyl(0.0, h * 0.7, h, 7), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		_put(snow, _cyl(0.0, h * 0.26, h * 0.36, 7), at + Vector3(0, GROUND_Y + h * 0.84, 0))
	var timber := _toon("longhouse", Color("8a5a2a"), 0.06)
	var thatch := _toon("longhouse_roof", Color("c8a060"), 0.06)
	var house := Vector3(16.0, 0, -10.0)
	_put(timber, _box(Vector3(9.0, 2.4, 4.0)), house + Vector3(0, GROUND_Y + 1.2, 0), 0.5)
	_put(thatch, _cyl(0.0, 3.6, 2.4, 4), house + Vector3(0, GROUND_Y + 3.4, 0), 0.5 + PI / 4.0, Vector3(1.8, 1.0, 0.8))
	var ship := Vector3(-10.0, 0, -32.0)
	_put(timber, _sphere(1.0), ship + Vector3(0, GROUND_Y + 0.3, 0), 0.0, Vector3(6.0, 0.9, 1.4))
	_put(timber, _cyl(0.1, 0.3, 2.6, 6), ship + Vector3(5.8, GROUND_Y + 1.6, 0), 0.0, Vector3.ONE, Vector3(0, 0, -0.4))
	_put(timber, _torus(0.2, 0.42, 12), ship + Vector3(6.4, GROUND_Y + 2.9, 0), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	_put(timber, _cyl(0.12, 0.14, 6.0, 6), ship + Vector3(0, GROUND_Y + 3.4, 0))
	_put(_toon("longship_sail", Color("c8342d"), 0.05), _box(Vector3(0.1, 3.0, 3.6)), ship + Vector3(0.2, GROUND_Y + 4.0, 0))
	var shield := [_toon("shield_r", Color("c8342d"), 0.04), _toon("shield_y", Color("ffcf3f"), 0.04)]
	for k in 6:
		_put(shield[k % 2], _cyl(0.38, 0.38, 0.1, 12), ship + Vector3(-3.6 + k * 1.4, GROUND_Y + 0.9, 1.36), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var stone := _toon("runestone", Color("8a909a"), 0.06)
	var carve := _glow("rune_glow", Color("7fd6ff"), 1.6)
	for at in _ring(6, 9.0, 11.0):
		var yaw := atan2(at.x, at.z)
		_put(stone, _box(Vector3(1.0, 2.6, 0.5)), at + Vector3(0, GROUND_Y + 1.3, 0), yaw)
		var front := Vector3(-sin(yaw), 0, -cos(yaw))
		_put(carve, _box(Vector3(0.1, 1.6, 0.05)), at + front * 0.27 + Vector3(0, GROUND_Y + 1.4, 0), yaw)
	var pine := _toon("fjord_pine", Color("2a5a3a"), 0.05)
	for at in _ring(14, 20.0, 30.0):
		var s := _rng.randf_range(0.9, 1.5)
		for k in 3:
			_put(pine, _cyl(0.0, (1.1 - k * 0.28) * s, 1.0 * s, 8), at + Vector3(0, GROUND_Y + (0.8 + k * 0.6) * s, 0))
			_put(snow, _cyl(0.0, (0.5 - k * 0.12) * s, 0.35 * s, 8), at + Vector3(0, GROUND_Y + (1.15 + k * 0.6) * s, 0))


func _decor_pyramid_desert() -> void:
	var sand := _toon("pyramid", Color("e8c078"), 0.08)
	var cap := _glow("pyramid_cap", Color("ffd54a"), 1.3)
	for p: Array in [[Vector3(-22.0, 0, -40.0), 14.0], [Vector3(6.0, 0, -50.0), 18.0], [Vector3(30.0, 0, -36.0), 10.0]]:
		var at: Vector3 = p[0]
		var h: float = p[1]
		_put(sand, _cyl(0.0, h * 1.1, h, 4), at + Vector3(0, GROUND_Y + h * 0.5, 0), PI / 4.0)
		_put(cap, _cyl(0.0, h * 0.13, h * 0.12, 4), at + Vector3(0, GROUND_Y + h * 0.94, 0), PI / 4.0)
	var stone := _toon("obelisk", Color("d8b070"), 0.05)
	var gold := _glow("obelisk_tip", Color("ffd54a"), 1.4)
	for at in _ring(8, 19.0, 21.0):
		_put(stone, _box(Vector3(0.8, 6.0, 0.8)), at + Vector3(0, GROUND_Y + 3.0, 0))
		_put(gold, _cyl(0.0, 0.6, 0.8, 4), at + Vector3(0, GROUND_Y + 6.4, 0), PI / 4.0)
	var trunk := _toon("dp_palm", Color("a8783a"), 0.04)
	var frond := _toon("dp_frond", Color("3a9a3a"), 0.04)
	for at in _ring(8, 19.0, 25.0):
		var h := _rng.randf_range(3.0, 4.4)
		_put(trunk, _cyl(0.14, 0.22, h, 7), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		for k in 6:
			var yaw := TAU * k / 6.0
			var out := Vector3(cos(yaw), 0, sin(yaw))
			_put_along(frond, _cyl(0.02, 0.3, 1.8, 4), at + out * 0.6 + Vector3(0, GROUND_Y + h - 0.1, 0), out, 1.25)
	var lapis := _toon("lapis_banner", Color("1f3a8a"), 0.04)
	for at in _ring(6, 9.0, 9.6):
		_put(lapis, _box(Vector3(0.7, 2.4, 0.1)), at + Vector3(0, GROUND_Y + 1.6, 0), atan2(at.x, at.z))
	_put(_glow("desert_sun", Color("fff0b0"), 1.7), _sphere(7.0), Vector3(26.0, 26.0, -60.0))


func _decor_mount_olympus() -> void:
	# A ring of marble columns on the clouds, a temple far off and golden laurel braziers.
	var marble := _toon("ol_marble", Color("f6f8ff"), 0.05)
	var gold := _toon("ol_gold", Color("ffcf3f"), 0.04)
	for i in 18:
		var a := TAU * i / 18.0
		var at := Vector3(cos(a), 0, sin(a)) * 19.0
		_put(marble, _cyl(0.5, 0.55, 6.0, 14), at + Vector3(0, GROUND_Y + 3.0, 0))
		_put(marble, _box(Vector3(1.4, 0.4, 1.4)), at + Vector3(0, GROUND_Y + 6.2, 0))
		_put(marble, _box(Vector3(1.4, 0.4, 1.4)), at + Vector3(0, GROUND_Y + 0.2, 0))
	_put(marble, _torus(18.4, 19.6, 96), Vector3(0, GROUND_Y + 6.55, 0))
	var temple := Vector3(0, 0, -42.0)
	for k in 8:
		_put(marble, _cyl(0.7, 0.75, 9.0, 14), temple + Vector3(-10.5 + k * 3.0, GROUND_Y + 4.5, 0))
	_put(marble, _box(Vector3(26.0, 1.2, 4.0)), temple + Vector3(0, GROUND_Y + 9.6, 0))
	_put(marble, _cyl(0.0, 13.6, 3.0, 3), temple + Vector3(0, GROUND_Y + 11.4, 0), PI / 2.0, Vector3(1.0, 1.0, 0.16), Vector3(0, 0, 0))
	_put(gold, _box(Vector3(26.0, 0.3, 4.2)), temple + Vector3(0, GROUND_Y + 10.25, 0))
	var bowl := _toon("ol_brazier", Color("d8a03a"), 0.05)
	var flame := _glow("ol_flame", Color("ffb84a"), 2.2)
	for at in _ring(4, 8.5, 9.0):
		_put(bowl, _cyl(0.1, 0.15, 1.6, 8), at + Vector3(0, GROUND_Y + 0.8, 0))
		_put(bowl, _cyl(0.6, 0.3, 0.4, 12), at + Vector3(0, GROUND_Y + 1.8, 0))
		_put(flame, _cyl(0.0, 0.4, 0.8, 8), at + Vector3(0, GROUND_Y + 2.3, 0))
	var cloud := _toon("ol_cloud", Color("ffffff"), 0.04)
	for at in _ring(16, 20.0, 34.0):
		_put(cloud, _sphere(1.0), at + Vector3(0, GROUND_Y + _rng.randf_range(0.0, 2.0), 0), 0.0, _vary(3.0, 1.4, 2.4))


func _decor_diwata_forest() -> void:
	# Giant balete trees: twisted trunks, curtains of aerial roots and dark canopies.
	var bark := _toon("balete_bark", Color("6b5a3a"), 0.07)
	var root := _toon("balete_root", Color("5a4a2e"), 0.03)
	var canopy := _toon("balete_leaves", Color("2f6a3a"), 0.06)
	for at in _ring(8, 20.0, 28.0):
		for k in 4:
			var a := TAU * k / 4.0
			_put(bark, _cyl(0.5, 0.9, 9.0, 8), at + Vector3(cos(a) * 0.8, GROUND_Y + 4.5, sin(a) * 0.8), 0.0, Vector3.ONE, Vector3(sin(a) * 0.12, 0, cos(a) * 0.12))
		_put(canopy, _sphere(1.0), at + Vector3(0, GROUND_Y + 10.0, 0), 0.0, Vector3(5.0, 2.6, 5.0))
		for k in 10:
			var a := _rng.randf() * TAU
			var r := _rng.randf_range(2.0, 4.2)
			var h := _rng.randf_range(4.0, 8.0)
			_put(root, _cyl(0.04, 0.06, h, 4), at + Vector3(cos(a) * r, GROUND_Y + 9.0 - h * 0.5, sin(a) * r))
	var cap := [_glow("shroom_cyan", Color("4dfff0"), 1.8), _glow("shroom_lime", Color("c8ff6a"), 1.8)]
	var stem := _toon("shroom_stem", Color("f4ead2"), 0.03)
	for at in _ring(18, 8.5, 13.0):
		var s := _rng.randf_range(0.5, 1.0)
		_put(stem, _cyl(0.08 * s, 0.1 * s, 0.6 * s, 6), at + Vector3(0, GROUND_Y + 0.3 * s, 0))
		_put(cap[_rng.randi() % 2], _sphere(1.0), at + Vector3(0, GROUND_Y + 0.62 * s, 0), 0.0, Vector3(0.36, 0.2, 0.36) * s)
	var fern := _toon("fern", Color("4f9a3a"), 0.04)
	for at in _ring(16, 9.0, 14.0):
		for k in 5:
			var yaw := TAU * k / 5.0 + _rng.randf()
			var out := Vector3(cos(yaw), 0, sin(yaw))
			_put_along(fern, _cyl(0.02, 0.18, 1.2, 4), at + out * 0.2 + Vector3(0, GROUND_Y + 0.1, 0), out, 0.9)
	_put(_glow("forest_moon", Color("e8ffe0"), 1.3), _sphere(5.0), Vector3(-24.0, 22.0, -50.0))


func _decor_halftone_city() -> void:
	# Flat comic-book city blocks in primary colours, with floating action bursts.
	var walls := [_toon("comic_red", Color("e8341c"), 0.09), _toon("comic_blue", Color("3d8bff"), 0.09),
		_toon("comic_yellow", Color("ffd23f"), 0.09), _toon("comic_white", Color("fff8ec"), 0.09)]
	var lit := _toon("comic_window", Color("1d1736"), 0.0)
	for at in _ring(24, 19.0, 30.0):
		var size := Vector3(_rng.randf_range(2.4, 3.6), _rng.randf_range(5.0, 12.0), _rng.randf_range(2.4, 3.6))
		_building(at, size, walls[_rng.randi() % walls.size()], lit, atan2(at.x, at.z))
	var burst := [_toon("burst_y", Color("fff36b"), 0.08), _toon("burst_r", Color("ff5a3a"), 0.08)]
	var star_mesh: Mesh = ShapeKit.prism(InsigniaFactory.star_polygon(10, 1.0, 0.6), 0.2, 0.02).call(0.0)
	for at in _ring(5, 24.0, 28.0):
		_put(burst[_rng.randi() % 2], star_mesh, at + Vector3(0, GROUND_Y + 14.0, 0), atan2(at.x, at.z), Vector3.ONE * 3.0)
	_put(_glow("comic_sun", Color("fff6a8"), 1.5), _sphere(6.0), Vector3(-26.0, 26.0, -58.0))


func _decor_ruined_town() -> void:
	var walls := [_toon("ruin_a", Color("7a7a6a"), 0.05), _toon("ruin_b", Color("6a6a5a"), 0.05), _toon("ruin_c", Color("8a8070"), 0.05)]
	for at in _ring(18, 19.0, 28.0):
		var size := Vector3(_rng.randf_range(2.6, 3.8), _rng.randf_range(2.6, 6.0), _rng.randf_range(2.6, 3.8))
		var tilt := Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12))
		_building(at, size, walls[_rng.randi() % walls.size()], "", atan2(at.x, at.z), tilt)
	# Boarded windows and barricades of planks and barrels.
	var plank := _toon("ruin_plank", Color("8a6a3a"), 0.04)
	for at in _ring(12, 10.0, 11.5):
		var yaw := atan2(at.x, at.z) + PI / 2.0
		for k in 3:
			_put(plank, _box(Vector3(2.2, 0.25, 0.12)), at + Vector3(0, GROUND_Y + 0.3 + k * 0.35, 0), yaw, Vector3.ONE, Vector3(0, 0, _rng.randf_range(-0.25, 0.25)))
	var car := _toon("wreck", Color("5a7a8a"), 0.06)
	var tyre := _toon("wreck_tyre", Color("2a2a2a"), 0.04)
	for at in _ring(3, 14.0, 16.0):
		var yaw := _rng.randf() * TAU
		_put(car, _box(Vector3(3.2, 0.9, 1.6)), at + Vector3(0, GROUND_Y + 0.6, 0), yaw, Vector3.ONE, Vector3(0, 0, 0.18))
		_put(car, _box(Vector3(1.6, 0.7, 1.5)), at + Vector3(0, GROUND_Y + 1.3, 0), yaw, Vector3.ONE, Vector3(0, 0, 0.18))
		_put(tyre, _torus(0.2, 0.4, 12), at + Vector3(1.6, GROUND_Y + 0.4, 0.8), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var goo := _glow("ruin_goo", Color("9be15d"), 1.6)
	for at in _ring(10, 8.6, 12.0):
		_put(goo, _cyl(0.6, 0.6, 0.04, 12), at + Vector3(0, GROUND_Y + 0.02, 0), 0.0, _vary(1.0, 1.0, 0.7))
	var bark := _toon("dead_tree_green", Color("3a3a2a"), 0.07)
	for at in _ring(6, 22.0, 28.0):
		var h := _rng.randf_range(4.0, 6.0)
		_put(bark, _cyl(0.14, 0.45, h, 6), at + Vector3(0, GROUND_Y + h * 0.5, 0))
		for i in 3:
			var yaw := _rng.randf() * TAU
			var out := Vector3(cos(yaw), 0, sin(yaw))
			_put_along(bark, _cyl(0.04, 0.12, 1.8, 5), at + out * 0.6 + Vector3(0, GROUND_Y + h * 0.75, 0), out, 0.9)
	_put(_glow("sick_moon", Color("d8ffb0"), 1.3), _sphere(6.0), Vector3(24.0, 20.0, -55.0))


func _decor_starlight_garden() -> void:
	# Rainbows, crystal hearts and giant twinkling stars over a pink cloud floor.
	var bands := [Color("ff5a7a"), Color("ffb04a"), Color("ffe14d"), Color("6fe3a0"), Color("6aa8ff"), Color("b07aff")]
	for k in bands.size():
		var key := _toon("rainbow_%d" % k, bands[k], 0.0)
		_put(key, _torus(17.0 - k * 0.8, 17.8 - k * 0.8, 64), Vector3(0, GROUND_Y, -34.0), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var heart := [_glow("crystal_pink", Color("ff9ec7"), 1.5), _glow("crystal_lilac", Color("c9a8ff"), 1.5)]
	for at in _ring(8, 12.0, 16.0):
		var key: String = heart[_rng.randi() % 2]
		var y := GROUND_Y + _rng.randf_range(1.5, 3.0)
		_put(key, _sphere(0.6), at + Vector3(-0.35, y, 0))
		_put(key, _sphere(0.6), at + Vector3(0.35, y, 0))
		_put(key, _cyl(0.0, 0.85, 1.1, 4), at + Vector3(0, y - 0.7, 0), PI / 4.0, Vector3(1.0, 1.0, 0.7), Vector3(PI, 0, 0))
	var star := _glow("garden_star", Color("fff1b0"), 1.8)
	var star_mesh: Mesh = ShapeKit.prism(InsigniaFactory.star_polygon(5, 1.0, 0.45), 0.3, 0.04).call(0.0)
	for at in _ring(7, 20.0, 28.0):
		_put(star, star_mesh, at + Vector3(0, GROUND_Y + _rng.randf_range(8.0, 14.0), 0), atan2(at.x, at.z), Vector3.ONE * _rng.randf_range(1.2, 2.0))
	var bush := _toon("pastel_bush", Color("ffc2e0"), 0.05)
	for at in _ring(14, 9.0, 13.0):
		_put(bush, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.4, 0), 0.0, _vary(0.8, 0.6, 0.8))


func _decor_concert_arena() -> void:
	# A stage with truss towers, speaker stacks, LED screens, spotlights and a sea of light sticks.
	var stage := Vector3(0, 0, -21.0)
	var black := _toon("stage_black", Color("1d1736"), 0.05)
	var truss := _toon("truss", Color("8a94a6"), 0.03)
	_put(black, _box(Vector3(18.0, 1.4, 6.0)), stage + Vector3(0, GROUND_Y + 0.7, 0))
	for side: float in [-1.0, 1.0]:
		var tower := stage + Vector3(side * 8.0, 0, 0)
		for k in 4:
			var a := TAU * k / 4.0
			_put(truss, _cyl(0.08, 0.08, 10.0, 6), tower + Vector3(cos(a) * 0.5, GROUND_Y + 5.0, sin(a) * 0.5))
		_put(black, _box(Vector3(2.2, 3.0, 1.8)), tower + Vector3(side * 1.8, GROUND_Y + 2.9, 1.0))
		_put(black, _box(Vector3(2.2, 3.0, 1.8)), tower + Vector3(side * 1.8, GROUND_Y + 5.9, 1.0))
	_put(truss, _box(Vector3(16.6, 0.3, 0.3)), stage + Vector3(0, GROUND_Y + 10.0, 0))
	var screen := _glow("led_screen", Color("b84dff"), 1.6)
	_put(screen, _box(Vector3(10.0, 5.0, 0.2)), stage + Vector3(0, GROUND_Y + 5.4, -1.8))
	var beam := [_glow("spot_pink", Color("ff2bd6"), 1.4), _glow("spot_cyan", Color("3ad6ff"), 1.4)]
	for k in 6:
		_put(beam[k % 2], _cyl(0.1, 0.9, 6.0, 10), stage + Vector3(-7.5 + k * 3.0, GROUND_Y + 7.0, 0.6), 0.0, Vector3.ONE, Vector3(0.5, 0, (k - 2.5) * 0.12))
	var sticks := [_glow("stick_pink", Color("ff4fd8"), 2.0), _glow("stick_cyan", Color("4de8ff"), 2.0), _glow("stick_lime", Color("c8ff6a"), 2.0)]
	for at in _ring(140, 10.0, 20.0):
		if at.z < -16.0 and absf(at.x) < 10.0:
			continue
		_put(sticks[_rng.randi() % 3], _cyl(0.05, 0.05, 0.6, 5), at + Vector3(0, GROUND_Y + 1.3, 0), 0.0, Vector3.ONE, Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3)))


func _decor_skate_park() -> void:
	# Quarter pipes, rails and graffiti walls under a city skyline.
	var concrete := _toon("skate_concrete", Color("c9ccd2"), 0.05)
	for at in _ring(6, 14.0, 16.0):
		var yaw := atan2(at.x, at.z)
		_put(concrete, _cyl(2.0, 2.0, 5.0, 16), at + Vector3(0, GROUND_Y + 0.4, 0), yaw, Vector3(1.0, 1.0, 1.0), Vector3(0, 0, PI / 2.0))
	var paint := [_toon("graf_pink", Color("ff3bd6"), 0.05), _toon("graf_mint", Color("4dffb0"), 0.05),
		_toon("graf_orange", Color("ff6a1a"), 0.05), _toon("graf_cyan", Color("3ad6ff"), 0.05), _toon("graf_yellow", Color("ffd23f"), 0.05)]
	var wall := _toon("graf_wall", Color("8a8f9a"), 0.05)
	for at in _ring(8, 19.0, 21.0):
		var yaw := atan2(at.x, at.z)
		_put(wall, _box(Vector3(6.0, 3.0, 0.4)), at + Vector3(0, GROUND_Y + 1.5, 0), yaw + PI / 2.0)
		var front := Vector3(-sin(yaw), 0, -cos(yaw))
		for k in 3:
			var across := Vector3(cos(yaw + PI / 2.0), 0, -sin(yaw + PI / 2.0))
			_put(paint[_rng.randi() % paint.size()], _sphere(1.0), at + front * 0.22 + across * (k - 1) * 1.8 + Vector3(0, GROUND_Y + 1.6, 0),
				yaw, Vector3(0.8, _rng.randf_range(0.5, 1.0), 0.1))
	var rail := _toon("skate_rail", Color("4a4f5e"), 0.03)
	for at in _ring(4, 9.0, 10.0):
		_put(rail, _cyl(0.06, 0.06, 4.0, 6), at + Vector3(0, GROUND_Y + 0.7, 0), atan2(at.x, at.z), Vector3.ONE, Vector3(0, 0, PI / 2.0))
	var city := [_toon("sk_city_a", Color("6a7080"), 0.05), _toon("sk_city_b", Color("8a8fa0"), 0.05)]
	var lit := _glow("sk_window", Color("ffe08a"), 1.4)
	for at in _ring(16, 26.0, 32.0):
		_building(at, Vector3(3.0, _rng.randf_range(6.0, 14.0), 3.0), city[_rng.randi() % 2], lit, atan2(at.x, at.z))


func _decor_castle_kingdom() -> void:
	# Castle walls with crenellations, round towers with blue cone roofs and pennants.
	var stone := _toon("castle_stone", Color("c4c9d6"), 0.06)
	var roof := _toon("castle_roof", Color("2f4fae"), 0.06)
	var flag := [_toon("pennant_r", Color("c8342d"), 0.03), _toon("pennant_y", Color("ffcf3f"), 0.03)]
	var center := Vector3(0, 0, -24.0)
	_put(stone, _box(Vector3(30.0, 5.0, 2.0)), center + Vector3(0, GROUND_Y + 2.5, 0))
	for k in 15:
		_put(stone, _box(Vector3(1.0, 1.0, 2.0)), center + Vector3(-14.0 + k * 2.0, GROUND_Y + 5.5, 0))
	for k in 4:
		var at := center + Vector3(-15.0 + k * 10.0, 0, 0)
		_put(stone, _cyl(2.2, 2.4, 9.0, 14), at + Vector3(0, GROUND_Y + 4.5, 0))
		_put(roof, _cyl(0.0, 2.8, 4.0, 14), at + Vector3(0, GROUND_Y + 11.0, 0))
		_put(flag[k % 2], _box(Vector3(1.2, 0.6, 0.05)), at + Vector3(0.7, GROUND_Y + 13.6, 0))
		_put(stone, _cyl(0.04, 0.04, 1.6, 4), at + Vector3(0, GROUND_Y + 13.4, 0))
	var keep := center + Vector3(0, 0, -8.0)
	_put(stone, _box(Vector3(9.0, 12.0, 7.0)), keep + Vector3(0, GROUND_Y + 6.0, 0))
	_put(roof, _cyl(0.0, 5.0, 4.0, 4), keep + Vector3(0, GROUND_Y + 14.0, 0), PI / 4.0)
	var hill := _toon("castle_hill", Color("6ab854"), 0.06)
	for at in _ring(8, 34.0, 44.0):
		_put(hill, _sphere(1.0), at + Vector3(0, GROUND_Y, 0), 0.0, _vary(9.0, 4.0, 7.0))
	var tree := _toon("castle_tree", Color("3a8a3a"), 0.05)
	var trunk := _toon("castle_trunk", Color("6b3e22"), 0.04)
	for at in _ring(12, 15.0, 21.0):
		if at.z < -18.0:
			continue
		_put(trunk, _cyl(0.15, 0.22, 1.4, 6), at + Vector3(0, GROUND_Y + 0.7, 0))
		_put(tree, _cyl(0.0, 1.1, 2.6, 8), at + Vector3(0, GROUND_Y + 2.6, 0))
	var banner := _toon("royal_banner", Color("2f4fae"), 0.04)
	for at in _ring(6, 9.0, 9.6):
		_put(stone, _cyl(0.05, 0.05, 3.0, 4), at + Vector3(0, GROUND_Y + 1.5, 0))
		_put(banner, _box(Vector3(0.7, 1.2, 0.06)), at + Vector3(0.38, GROUND_Y + 2.3, 0), atan2(at.x, at.z))


# --- Shared builders for the newer arenas --------------------------------------------------------

## A small low-poly sphere for lights, sparks and beads, where a full sphere's detail is wasted.
func _bead(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 6
	m.rings = 3
	return m


## True when `at` keeps `margin` clear of the table-decor zones beside both halves
## (DecorLibrary.ZONES and their mirror), so props near the table leave room for six decors.
func _off_tables(at: Vector3, margin := 1.2) -> bool:
	for zone: Rect2 in DecorLibrary.ZONES.values():
		var r := zone.grow(margin)
		if r.has_point(Vector2(at.x, at.z)) or r.has_point(Vector2(-at.x, -at.z)):
			return false
	return true


## True for spots in front of the board on white's side, where the shop picture's and the hero
## camera look in: tall props stay out of there so they never stand between camera and board.
func _in_front(at: Vector3) -> bool:
	return at.z > 7.5 and absf(at.x) < 9.0 + (at.z - 7.5) * 0.7


## Like _ring, but only between angles a0..a1 (radians; 0 = +x, PI/2 = +z toward white's camera)
## and never in the table-decor zones.
func _arc_ring(count: int, r_min: float, r_max: float, a0: float, a1: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in count:
		var a := lerpf(a0, a1, (i + 0.5 + _rng.randf_range(-0.3, 0.3)) / count)
		var r := _rng.randf_range(r_min, r_max)
		var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if _off_tables(at):
			out.append(at)
	return out


## A surface of revolution: (radius, y) profile from the bottom up (ShapeKit's lathe).
func _lathe(profile: PackedVector2Array, segments := 14) -> ArrayMesh:
	return ShapeKit._lathe(profile, segments, 0.0)


## A flat outline (XY) made solid, `depth` thick along z, softly bevelled.
func _slab(poly: PackedVector2Array, depth: float, bevel := 0.03) -> ArrayMesh:
	return InsigniaFactory.beveled_prism(poly, depth, bevel, 0.0, false)


## A round tube through `points`, `sides` facets, its radius tapering by `taper` at the end.
func _tube(points: Array, radius: float, sides := 6, taper := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	var rings: Array = []
	for i in n:
		var p: Vector3 = points[i]
		var t: Vector3 = ((points[mini(i + 1, n - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := t.cross(Vector3.UP)
		if side.length_squared() < 0.01:
			side = t.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(t).normalized()
		var r := radius * lerpf(1.0, taper, float(i) / maxf(n - 1, 1))
		var ring: Array = []
		for k in sides:
			var a := TAU * k / sides
			var dir := side * cos(a) + up * sin(a)
			ring.append([p + dir * r, dir])
		rings.append(ring)
	for i in n - 1:
		for k in sides:
			var a: Array = rings[i][k]
			var b: Array = rings[i][(k + 1) % sides]
			var c: Array = rings[i + 1][(k + 1) % sides]
			var d: Array = rings[i + 1][k]
			ShapeKit._smooth(st, [a[0], b[0], c[0]], [a[1], b[1], c[1]])
			ShapeKit._smooth(st, [a[0], c[0], d[0]], [a[1], c[1], d[1]])
	for end: int in [0, n - 1]:
		var centre: Vector3 = points[end]
		var out: Vector3 = (centre - (points[1] if end == 0 else points[n - 2])).normalized()
		for k in sides:
			ShapeKit._face(st, [centre, rings[end][k][0], rings[end][(k + 1) % sides][0]], out)
	return st.commit()


## Points along a hanging string from a to b, sagging `sag` at the middle.
func _catenary(a: Vector3, b: Vector3, sag: float, steps := 10) -> Array:
	var pts: Array = []
	for i in steps + 1:
		var t := float(i) / steps
		pts.append(a.lerp(b, t) + Vector3(0, -sag * 4.0 * t * (1.0 - t), 0))
	return pts


func _star_poly(points: int, outer: float, inner: float, turn := 90.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		var a := deg_to_rad(turn + i * 180.0 / points)
		out.append(Vector2(cos(a), sin(a)) * (outer if i % 2 == 0 else inner))
	return out


func _heart_poly(size: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		var t := TAU * i / 40.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		out.append(Vector2(x, y) * size / 32.0)
	return out


## A string of little triangle flags from a to b.
func _bunting(a: Vector3, b: Vector3, sag: float, rope: String, flags: Array, count: int) -> void:
	var pts := _catenary(a, b, sag, 12)
	_put(rope, _tube(pts, 0.035, 4), Vector3.ZERO)
	var tri := _slab(PackedVector2Array([Vector2(-0.32, 0.0), Vector2(0.32, 0.0), Vector2(0.0, -0.62)]), 0.04, 0.01)
	var dir := b - a
	var yaw := atan2(-dir.z, dir.x)
	for i in count:
		var t := (i + 0.5) / count
		var at := a.lerp(b, t) + Vector3(0, -sag * 4.0 * t * (1.0 - t), 0)
		_put(flags[i % flags.size()], tri, at, yaw)


## A palm: a curving trunk, a crown of flat fronds that rise and then droop, and coconuts.
func _palm(at: Vector3, h: float, trunk: String, frond: String, nut: String) -> void:
	var lean := Vector3(_rng.randf_range(-0.18, 0.18), 0, _rng.randf_range(-0.18, 0.18))
	var pts: Array = []
	for i in 6:
		var t := i / 5.0
		pts.append(at + Vector3(lean.z * h * t * t * 1.4, GROUND_Y + h * t, -lean.x * h * t * t * 1.4))
	_put(trunk, _tube(pts, 0.22, 7, 0.65), Vector3.ZERO)
	var top: Vector3 = pts[5]
	var inner := _slab(PackedVector2Array([Vector2(0.0, -0.12), Vector2(1.3, -0.36), Vector2(1.3, 0.36), Vector2(0.0, 0.12)]), 0.06, 0.02)
	var outer := _slab(PackedVector2Array([Vector2(0.0, -0.36), Vector2(0.7, -0.3), Vector2(1.5, 0.0), Vector2(0.7, 0.3), Vector2(0.0, 0.36)]), 0.06, 0.02)
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	for k in 7:
		var yaw := TAU * k / 7.0 + _rng.randf() * 0.3
		var turn := Basis(Vector3.UP, yaw)
		var rise := turn * flat * Basis(Vector3.UP, -0.35)
		_append(frond, inner, Transform3D(rise, top + Vector3(0, 0.1, 0)))
		var tip: Vector3 = top + Vector3(0, 0.1, 0) + rise * Vector3(1.25, 0, 0)
		_append(frond, outer, Transform3D(turn * flat * Basis(Vector3.UP, 0.75), tip))
	for k in 3:
		_put(nut, _sphere(0.17), top + Vector3(cos(k * 2.1) * 0.22, -0.2, sin(k * 2.1) * 0.22))


## A round leafy tree.
func _round_tree(at: Vector3, s: float, trunk: String, crowns: Array) -> void:
	_put(trunk, _cyl(0.14 * s, 0.22 * s, 1.6 * s, 6), at + Vector3(0, GROUND_Y + 0.8 * s, 0))
	for k in 3:
		var off := Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.0, 0.5), _rng.randf_range(-0.5, 0.5)) * s
		_put(crowns[k % crowns.size()], _sphere(0.95 * s), at + Vector3(0, GROUND_Y + 2.2 * s, 0) + off, 0.0, Vector3(1.0, 0.85, 1.0))


## A bahay kubo: a stilted bamboo hut under a steep thatch roof. `lights` strings glowing bulbs
## along the eaves when given.
func _nipa_hut(at: Vector3, yaw: float, s: float, wall: String, roof: String, post: String, lights := "") -> void:
	for k in 4:
		var a := yaw + PI / 4.0 + k * PI / 2.0
		_put(post, _cyl(0.07 * s, 0.08 * s, 1.0 * s, 5), at + Vector3(cos(a) * 1.0 * s, GROUND_Y + 0.5 * s, sin(a) * 1.0 * s))
	_put(post, _box(Vector3(2.2, 0.12, 2.2) * s), at + Vector3(0, GROUND_Y + 1.0 * s, 0), yaw)
	_put(wall, _box(Vector3(1.9, 1.2, 1.9) * s), at + Vector3(0, GROUND_Y + 1.65 * s, 0), yaw)
	_put(roof, _cyl(0.0, 2.0 * s, 1.7 * s, 4), at + Vector3(0, GROUND_Y + 3.05 * s, 0), yaw + PI / 4.0)
	var front := Vector3(-sin(yaw), 0, -cos(yaw))
	_put(post, _box(Vector3(0.55, 0.8, 0.05) * s), at + front * 0.96 * s + Vector3(0, GROUND_Y + 1.55 * s, 0), yaw)
	_put(post, _box(Vector3(0.12, 0.7, 0.9) * s), at + front * 1.3 * s + Vector3(0, GROUND_Y + 0.55 * s, 0), yaw, Vector3.ONE, Vector3(0.6, 0, 0))
	if lights != "":
		for k in 12:
			var a := yaw + PI / 4.0 + TAU * k / 12.0
			_put(lights, _bead(0.08 * s), at + Vector3(cos(a) * 1.85 * s, GROUND_Y + 2.25 * s, sin(a) * 1.85 * s))


## A carabao (water buffalo), grazing.
func _carabao(at: Vector3, yaw: float, hide: String, muzzle: String, horn: String) -> void:
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var across := Vector3(cos(yaw), 0, -sin(yaw))
	_put(hide, _capsule(0.55, 2.0), at + Vector3(0, GROUND_Y + 1.05, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for fx: float in [-0.6, 0.6]:
		for sx: float in [-0.28, 0.28]:
			_put(hide, _cyl(0.12, 0.14, 0.8, 6), at + fwd * fx + across * sx + Vector3(0, GROUND_Y + 0.4, 0))
	var head := at + fwd * 1.15 + Vector3(0, GROUND_Y + 0.82, 0)
	_put(hide, _box(Vector3(0.52, 0.5, 0.6)), head, yaw, Vector3.ONE, Vector3(0.5, 0, 0))
	_put(muzzle, _sphere(0.24), head + fwd * 0.34 + Vector3(0, -0.15, 0), yaw, Vector3(1.1, 0.8, 0.9))
	for side: float in [-1.0, 1.0]:
		var pts: Array = []
		for k in 6:
			var t := k / 5.0
			pts.append(head + Vector3(0, 0.22, 0) + across * side * (0.22 + 0.55 * t) - fwd * (0.45 * t * t) + Vector3(0, 0.2 * t, 0))
		_put(horn, _tube(pts, 0.08, 5, 0.25), Vector3.ZERO)
	_put(hide, _cyl(0.03, 0.05, 0.9, 4), at - fwd * 1.3 + Vector3(0, GROUND_Y + 0.8, 0), yaw, Vector3.ONE, Vector3(-0.3, 0, 0))


# --- Rice Terraces -------------------------------------------------------------------------------

func _decor_rice_terraces() -> void:
	# Hand-built rice terraces climbing the mountains all round the valley: flooded steps mirror
	# the sky between green and golden rice, stone risers between them, huts on the steps and misty
	# ridges behind. The table stands on a grassy mound among the paddies.
	var riser := _toon("rt_riser", Color("4f7a34"), 0.06)
	var lip := _toon("rt_lip", Color("9ad65a"), 0.06)
	var tops := [_toon("rt_rice", Color("5fb03a"), 0.06), _toon("rt_young", Color("9ad24e"), 0.06), _toon("rt_water", Color("8cc4d4"), 0.06),
		_toon("rt_rice2", Color("74c044"), 0.06), _toon("rt_harvest", Color("d8c050"), 0.06)]
	var dike := _toon("rt_dike", Color("4f8f2a"), 0.0)
	var tools := {}
	for key: String in tops + [riser, lip]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[key] = st
	var levels := 7
	var segs := 144
	var radius := func(a: float, k: int) -> float:
		return 21.0 + k * 4.6 + 2.2 * sin(3.0 * a + k * 0.7) + 1.1 * sin(7.0 * a + k * 1.9)
	var height := func(k: int) -> float:
		return GROUND_Y + 0.15 + k * 1.75
	for k in levels:
		var y: float = height.call(k)
		var y_next: float = height.call(k + 1)
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var r00: float = radius.call(a0, k)
			var r01: float = radius.call(a1, k)
			var r10: float = radius.call(a0, k + 1)
			var r11: float = radius.call(a1, k + 1)
			var paddy := int(i / 6.0)
			var key: String = tops[posmod(hash(Vector2i(paddy, k * 7 + 3)), tops.size())]
			var e0 := r00 + 0.45
			var e1 := r01 + 0.45
			ShapeKit._face(tools[lip], [d0 * r00 + Vector3(0, y, 0), d1 * r01 + Vector3(0, y, 0), d1 * e1 + Vector3(0, y, 0)], Vector3.UP)
			ShapeKit._face(tools[lip], [d0 * r00 + Vector3(0, y, 0), d1 * e1 + Vector3(0, y, 0), d0 * e0 + Vector3(0, y, 0)], Vector3.UP)
			ShapeKit._face(tools[key], [d0 * e0 + Vector3(0, y, 0), d1 * e1 + Vector3(0, y, 0), d1 * r11 + Vector3(0, y, 0)], Vector3.UP)
			ShapeKit._face(tools[key], [d0 * e0 + Vector3(0, y, 0), d1 * r11 + Vector3(0, y, 0), d0 * r10 + Vector3(0, y, 0)], Vector3.UP)
			var inward := -(d0 + d1).normalized()
			ShapeKit._face(tools[riser], [d0 * r10 + Vector3(0, y, 0), d1 * r11 + Vector3(0, y, 0), d1 * r11 + Vector3(0, y_next, 0)], inward)
			ShapeKit._face(tools[riser], [d0 * r10 + Vector3(0, y, 0), d1 * r11 + Vector3(0, y_next, 0), d0 * r10 + Vector3(0, y_next, 0)], inward)
			if i % 6 == 0:
				_put(dike, _box(Vector3(0.18, 0.16, r10 - r00)), d0 * (r00 + r10) * 0.5 + Vector3(0, y + 0.08, 0), atan2(d0.x, d0.z))
	for key: String in tools:
		_put(key, (tools[key] as SurfaceTool).commit(), Vector3.ZERO)
	# Misty ridges behind, paler with distance.
	var ridges := [[Color("4f8f4a"), 58.0, 12, 22.0], [Color("78a888"), 78.0, 14, 30.0], [Color("a8c4c0"), 100.0, 16, 36.0]]
	for i in ridges.size():
		var spec: Array = ridges[i]
		var key := _toon("rt_ridge_%d" % i, spec[0], 0.0)
		for at in _ring(spec[2], spec[1], spec[1] + 8.0):
			var h: float = float(spec[3]) * _rng.randf_range(0.7, 1.15)
			var r := h * _rng.randf_range(1.0, 1.4)
			_put(key, _lathe(PackedVector2Array([Vector2(r, 0), Vector2(r * 0.8, h * 0.3), Vector2(r * 0.45, h * 0.72), Vector2(r * 0.12, h * 0.97), Vector2(0, h)]), 12),
				at + Vector3(0, GROUND_Y, 0), _rng.randf() * TAU)
	# A waterfall down the ridge behind the terraces.
	_put(_glow("rt_falls", Color("e8f8ff"), 1.1), _box(Vector3(1.6, 16.0, 0.4)), Vector3(-9.0, GROUND_Y + 13.0, -57.0))
	_put(_toon("rt_spray", Color("ffffff"), 0.04), _sphere(1.0), Vector3(-9.0, GROUND_Y + 5.2, -56.0), 0.0, Vector3(2.4, 1.0, 1.2))
	# Huts and trees on the steps.
	var wall := _toon("rt_hut_wall", Color("c8a46a"), 0.05)
	var thatch := _toon("rt_thatch", Color("8a6a3a"), 0.05)
	var post := _toon("rt_post", Color("5a3a22"), 0.04)
	for n in 9:
		var k := 1 + n % 4
		var a := -PI * 0.5 + (n - 2.0) * 0.32 if n < 5 else TAU * (n - 5 + 0.5) / 4.0 + 0.7
		var r: float = (radius.call(a, k) + radius.call(a, k + 1)) * 0.5
		var at := Vector3(cos(a) * r, height.call(k) - GROUND_Y, sin(a) * r)
		_nipa_hut(at, atan2(at.x, at.z) + PI, 1.15, wall, thatch, post)
	var trunk := _toon("rt_trunk", Color("6a4a2a"), 0.04)
	var crowns := [_toon("rt_crown_a", Color("3f8a3a"), 0.05), _toon("rt_crown_b", Color("5aa84a"), 0.05)]
	for n in 22:
		var k := levels
		var a := TAU * n / 22.0 + _rng.randf() * 0.2
		var r: float = radius.call(a, k) + _rng.randf_range(1.5, 6.0)
		_round_tree(Vector3(cos(a) * r, height.call(k) - GROUND_Y, sin(a) * r), _rng.randf_range(1.2, 1.8), trunk, crowns)
	# The table's grassy mound, rice sheaves and a pair of carabao grazing nearby.
	_put(_toon("rt_mound", Color("78a848"), 0.06), _lathe(PackedVector2Array([Vector2(7.9, -0.25), Vector2(7.5, 0.2), Vector2(6.9, 0.28), Vector2(0.0, 0.29)]), 40),
		Vector3(0, GROUND_Y - 0.25, 0))
	var sheaf := _toon("rt_sheaf", Color("e8c25a"), 0.04)
	var tie := _toon("rt_tie", Color("8a5a2a"), 0.03)
	for at in _arc_ring(9, 9.0, 12.5, 0.0, TAU):
		_put(sheaf, _lathe(PackedVector2Array([Vector2(0.36, 0.0), Vector2(0.24, 0.45), Vector2(0.21, 0.55), Vector2(0.3, 0.85), Vector2(0.44, 1.15),
			Vector2(0.3, 1.3), Vector2(0.0, 1.36)]), 9), at + Vector3(0, GROUND_Y, 0), _rng.randf() * TAU, Vector3.ONE, Vector3(_rng.randf_range(-0.12, 0.12), 0, 0))
		_put(tie, _cyl(0.24, 0.24, 0.12, 8), at + Vector3(0, GROUND_Y + 0.5, 0))
	var hide := _toon("rt_carabao", Color("5a5866"), 0.05)
	var snout := _toon("rt_muzzle", Color("8a8896"), 0.04)
	var horn := _toon("rt_horn", Color("3a3436"), 0.04)
	_carabao(Vector3(-4.0, 0, -13.5), 0.6, hide, snout, horn)
	_carabao(Vector3(12.5, 0, -6.0), -2.2, hide, snout, horn)


# --- Chocolate Hills -----------------------------------------------------------------------------

func _decor_chocolate_hills() -> void:
	# Round grassy hills by the hundred, browned like chocolate in the dry season, rolling away over
	# green plains. A viewing deck with its stair crowns the tallest; a tarsier watches the game
	# from a branch beside the table.
	var browns := [_toon("ch_hill_a", Color("8a5a2e"), 0.07), _toon("ch_hill_b", Color("7a4c26"), 0.07), _toon("ch_hill_c", Color("9c6a38"), 0.07)]
	var skirt := _toon("ch_skirt", Color("5fa83e"), 0.07)
	var hill := func(at: Vector3, r: float, h: float, segments: int) -> PackedVector2Array:
		var profile := PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.9, h * 0.16), Vector2(r * 0.74, h * 0.42), Vector2(r * 0.52, h * 0.7),
			Vector2(r * 0.28, h * 0.92), Vector2(0.0, h)])
		_put(browns[_rng.randi() % browns.size()], _lathe(profile, segments), at + Vector3(0, GROUND_Y - 0.1, 0), _rng.randf() * TAU)
		_put(skirt, _lathe(PackedVector2Array([Vector2(r * 1.1, 0.0), Vector2(r * 0.95, h * 0.13), Vector2(r * 0.86, h * 0.2)]), segments),
			at + Vector3(0, GROUND_Y - 0.1, 0))
		return profile
	# The tallest, behind the table, with a viewing deck and a stair up the side facing it.
	var tall := Vector3(3.0, 0.0, -31.0)
	var profile: PackedVector2Array = hill.call(tall, 5.6, 8.0, 14)
	var white := _toon("ch_deck", Color("f6f2ea"), 0.05)
	var red := _toon("ch_deck_roof", Color("c8402e"), 0.05)
	var top := tall + Vector3(0, GROUND_Y - 0.1 + 8.0, 0)
	_put(white, _cyl(1.6, 1.8, 0.5, 10), top + Vector3(0, 0.1, 0))
	for k in 6:
		var a := TAU * k / 6.0
		_put(white, _cyl(0.09, 0.09, 1.6, 5), top + Vector3(cos(a) * 1.4, 1.1, sin(a) * 1.4))
	_put(red, _cyl(0.0, 2.2, 1.0, 6), top + Vector3(0, 2.3, 0))
	var toward := Vector3(-tall.x, 0, -tall.z).normalized()
	for k in 18:
		var t := k / 17.0 * 4.999
		var p := profile[int(t)].lerp(profile[int(t) + 1], t - floorf(t))
		_put(white, _box(Vector3(1.1, 0.14, 0.55)), tall + toward * (p.x + 0.15) + Vector3(0, GROUND_Y - 0.04 + p.y, 0), atan2(toward.x, toward.z))
	# The rest, rolling away in rings.
	var bands := [[10, 15.0, 22.0, 2.4, 3.4, 12], [18, 25.0, 40.0, 3.6, 5.2, 12], [24, 46.0, 70.0, 5.0, 8.0, 10], [22, 76.0, 100.0, 7.0, 10.5, 10]]
	for band: Array in bands:
		for at in _ring(band[0], band[1], band[2]):
			if not _off_tables(at, 3.0) or at.distance_to(tall) < 10.0 or (at.length() < 30.0 and _in_front(at)):
				continue
			var r := _rng.randf_range(band[3], band[4])
			hill.call(at, r, r * _rng.randf_range(1.0, 1.35), band[5])
	# Palms and round trees on the plain between the hills.
	var trunk := _toon("ch_palm", Color("a8783a"), 0.04)
	var frond := _toon("ch_frond", Color("3fa04a"), 0.04)
	var nut := _toon("ch_nut", Color("6a4a22"), 0.03)
	for at in _arc_ring(9, 13.0, 21.0, 0.0, TAU):
		if not _in_front(at):
			_palm(at, _rng.randf_range(3.4, 4.6), trunk, frond, nut)
	var bark := _toon("ch_bark", Color("6a4a2a"), 0.04)
	var crowns := [_toon("ch_crown_a", Color("3f8f3a"), 0.05), _toon("ch_crown_b", Color("5aaa44"), 0.05)]
	for at in _arc_ring(10, 22.0, 34.0, 0.0, TAU):
		_round_tree(at, _rng.randf_range(1.1, 1.6), bark, crowns)
	# Wildflowers and stones near the table.
	var stem := _toon("ch_stem", Color("4f9a3a"), 0.0)
	var petals := [_toon("ch_flower_y", Color("ffd83a"), 0.03), _toon("ch_flower_p", Color("ff7ab0"), 0.03), _toon("ch_flower_w", Color("ffffff"), 0.03)]
	for at in _arc_ring(12, 8.6, 12.5, 0.0, TAU):
		for k in 4:
			var off := Vector3(_rng.randf_range(-0.5, 0.5), 0, _rng.randf_range(-0.5, 0.5))
			_put(stem, _cyl(0.02, 0.03, 0.5, 4), at + off + Vector3(0, GROUND_Y + 0.25, 0))
			_put(petals[(k + int(at.x)) % petals.size()], _sphere(0.12), at + off + Vector3(0, GROUND_Y + 0.52, 0), 0.0, Vector3(1.0, 0.6, 1.0))
	var stone := _toon("ch_stone", Color("b8ae9a"), 0.05)
	for at in _arc_ring(7, 9.0, 13.0, 0.0, TAU):
		_put(stone, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.05, 0), _rng.randf() * TAU, _vary(0.45, 0.25, 0.35))
	# Puffy clouds.
	var cloud := _toon("ch_cloud", Color("ffffff"), 0.04)
	for i in 7:
		var c := Vector3(-48.0 + i * 16.0, 24.0 + (i % 3) * 3.0, -58.0 - (i % 2) * 10.0)
		for k in 4:
			_put(cloud, _sphere(2.2 + (k % 2) * 0.8), c + Vector3(-3.0 + k * 2.0, (k % 2) * 0.9, 0))
	# The tarsier on its branch, big eyes on the board.
	var at := Vector3(-12.6, 0.0, -1.8)
	var wood := _toon("ch_branch", Color("6a4a2a"), 0.04)
	_put(wood, _cyl(0.22, 0.32, 1.3, 7), at + Vector3(0, GROUND_Y + 0.65, 0))
	var branch_end := at + Vector3(1.1, GROUND_Y + 1.7, 0.2)
	_put(wood, _tube([at + Vector3(0, GROUND_Y + 1.2, 0), at + Vector3(0.5, GROUND_Y + 1.5, 0.1), branch_end], 0.09, 5), Vector3.ZERO)
	_put(_toon("ch_leaf", Color("5aaa44"), 0.04), _sphere(0.3), branch_end + Vector3(0.1, 0.05, 0), 0.0, Vector3(1.0, 0.5, 0.7))
	var fur := _toon("ch_tarsier", Color("9a8a76"), 0.04)
	var eye := _toon("ch_eye", Color("f2c43a"), 0.02)
	var pupil := _toon("ch_pupil", Color("1d1736"), 0.0)
	var seat := at + Vector3(0.55, GROUND_Y + 1.62, 0.1)
	var face := Vector3(-at.x, 0, -at.z).normalized()
	var across := Vector3(face.z, 0, -face.x)
	_put(fur, _sphere(0.26), seat + Vector3(0, 0.2, 0), 0.0, Vector3(1.0, 1.25, 1.0))
	var head := seat + Vector3(0, 0.62, 0)
	_put(fur, _sphere(0.27), head)
	for side: float in [-1.0, 1.0]:
		_put(fur, _sphere(0.12), head + across * side * 0.22 + Vector3(0, 0.2, 0), 0.0, Vector3(0.6, 1.0, 1.0))
		_put(eye, _sphere(0.12), head + face * 0.18 + across * side * 0.12 + Vector3(0, 0.03, 0))
		_put(pupil, _sphere(0.065), head + face * 0.28 + across * side * 0.12 + Vector3(0, 0.03, 0))
		_put(fur, _tube([seat + across * side * 0.18 + Vector3(0, 0.3, 0), seat + face * 0.2 + across * side * 0.22 + Vector3(0, 0.05, 0)], 0.045, 4), Vector3.ZERO)
	_put(fur, _tube([seat + Vector3(0, 0.0, 0) - face * 0.15, seat - face * 0.2 + Vector3(0, -0.6, 0), seat - face * 0.05 + Vector3(0, -1.0, 0.1)], 0.03, 4, 0.5), Vector3.ZERO)


# --- Sari-Sari Street ----------------------------------------------------------------------------

## A box placed in a prop's own frame: `o` origin on the ground, `f` its front (toward the table),
## `s` its side; `local` is (side, up, front).
func _at(o: Vector3, f: Vector3, s: Vector3, local: Vector3) -> Vector3:
	return o + s * local.x + Vector3(0, GROUND_Y + local.y, 0) + f * local.z


## A jeepney: a long chrome-silver body with bold racing stripes and stars, open windows under a
## roof rack, a red hood with a big chrome grille and a horse ornament, a route board up top.
func _jeepney(o: Vector3, yaw: float) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw))  # Nose direction.
	var s := Vector3(cos(yaw), 0, -sin(yaw))
	var body := _toon("jp_body", Color("d8dee6"), 0.05)
	var chrome := _toon("jp_chrome", Color("eef2f6"), 0.04)
	var dark := _toon("jp_window", Color("2a3040"), 0.03)
	var tyre := _toon("jp_tyre", Color("1d1d24"), 0.04)
	var red := _toon("jp_red", Color("e8342c"), 0.03)
	var stripes := [red, _toon("jp_yellow", Color("ffcf3f"), 0.02), _toon("jp_blue", Color("2f6bd8"), 0.02)]
	_put(body, _box(Vector3(2.0, 1.5, 4.8)), _at(o, f, s, Vector3(0, 1.3, -0.6)), yaw)
	_put(dark, _box(Vector3(2.04, 0.55, 3.9)), _at(o, f, s, Vector3(0, 1.72, -0.75)), yaw)
	for k in 6:
		_put(body, _box(Vector3(2.06, 0.55, 0.1)), _at(o, f, s, Vector3(0, 1.72, -2.5 + k * 0.72)), yaw)
	_put(chrome, _box(Vector3(2.16, 0.12, 5.1)), _at(o, f, s, Vector3(0, 2.1, -0.6)), yaw)
	for x: float in [-0.95, 0.95]:
		_put(chrome, _box(Vector3(0.06, 0.28, 4.6)), _at(o, f, s, Vector3(x, 2.3, -0.7)), yaw)
	_put(stripes[1], _box(Vector3(1.9, 0.4, 0.1)), _at(o, f, s, Vector3(0, 2.38, 1.75)), yaw)
	for k in 3:
		_put(stripes[k], _box(Vector3(2.05, 0.13, 4.7)), _at(o, f, s, Vector3(0, 1.28 - k * 0.17, -0.6)), yaw)
	for x: float in [-1.03, 1.03]:
		for z: float in [-2.2, -0.8, 0.6]:
			_put(stripes[1], _slab(_star_poly(5, 0.17, 0.07), 0.04), _at(o, f, s, Vector3(x, 0.72, z)), yaw + PI / 2.0)
	_put(dark, _box(Vector3(1.8, 0.6, 0.08)), _at(o, f, s, Vector3(0, 1.72, 1.82)), yaw, Vector3.ONE, Vector3(-0.25, 0, 0))
	_put(red, _box(Vector3(1.7, 0.75, 1.6)), _at(o, f, s, Vector3(0, 0.98, 2.55)), yaw)
	for x: float in [-0.9, 0.9]:
		_put(red, _cyl(0.5, 0.5, 0.3, 12), _at(o, f, s, Vector3(x, 0.62, 2.4)), yaw, Vector3(1.0, 1.0, 1.0), Vector3(0, 0, PI / 2.0))
	_put(chrome, _box(Vector3(1.5, 0.8, 0.12)), _at(o, f, s, Vector3(0, 0.98, 3.38)), yaw)
	for k in 7:
		_put(dark, _box(Vector3(0.05, 0.6, 0.05)), _at(o, f, s, Vector3(-0.6 + k * 0.2, 0.98, 3.45)), yaw)
	_put(chrome, _box(Vector3(2.2, 0.2, 0.22)), _at(o, f, s, Vector3(0, 0.48, 3.5)), yaw)
	for x: float in [-0.75, 0.75]:
		_put(_toon("jp_lamp", Color("fff6d8"), 0.02), _sphere(0.17), _at(o, f, s, Vector3(x, 1.18, 3.38)))
	_put(chrome, _sphere(0.14), _at(o, f, s, Vector3(0, 1.48, 3.1)), yaw, Vector3(0.6, 1.2, 1.4))
	_put(chrome, _cyl(0.04, 0.09, 0.42, 5), _at(o, f, s, Vector3(0, 1.62, 3.25)), yaw, Vector3.ONE, Vector3(1.1, 0, 0))
	_put(dark, _box(Vector3(1.0, 1.3, 0.06)), _at(o, f, s, Vector3(0, 1.25, -3.02)), yaw)
	_put(chrome, _box(Vector3(1.2, 0.08, 0.4)), _at(o, f, s, Vector3(0, 0.4, -3.2)), yaw)
	for z: float in [2.3, -2.1]:
		for x: float in [-1.0, 1.0]:
			_put(tyre, _cyl(0.42, 0.42, 0.3, 12), _at(o, f, s, Vector3(x, 0.42, z)), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
			_put(chrome, _cyl(0.18, 0.18, 0.32, 8), _at(o, f, s, Vector3(x, 0.42, z)), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))


func _decor_sari_sari_street() -> void:
	# The table stands mid-court on a barangay basketball court: a sari-sari store with snacks
	# hanging in its grilled window, pastel houses with tin roofs, power poles and their tangle of
	# wires, banderitas, a parked jeepney and a dog asleep by the table.
	var line := _toon("ss_court_line", Color("f4f2ea"), 0.0)
	var y := GROUND_Y + 0.012
	_put(_toon("ss_court", Color("4f9ad0"), 0.0), _box(Vector3(26.0, 0.01, 15.2)), Vector3(0, GROUND_Y + 0.003, 0))
	for x: float in [-10.7, 10.7]:
		_put(_toon("ss_key", Color("e86a4a"), 0.0), _box(Vector3(4.6, 0.01, 4.0)), Vector3(x, GROUND_Y + 0.006, 0))
	for z: float in [-7.6, 7.6]:
		_put(line, _box(Vector3(26.2, 0.02, 0.14)), Vector3(0, y, z))
	for x: float in [-13.0, 13.0]:
		_put(line, _box(Vector3(0.14, 0.02, 15.3)), Vector3(x, y, 0))
		var side := signf(x)
		_put(line, _box(Vector3(0.14, 0.02, 4.0)), Vector3(x - side * 4.6, y, 0))
		for z: float in [-2.0, 2.0]:
			_put(line, _box(Vector3(4.6, 0.02, 0.14)), Vector3(x - side * 2.3, y, z))
		var arc: Array = []
		for k in 17:
			var a := -PI / 2.0 + PI * k / 16.0
			arc.append(Vector3(x - side * cos(a) * 6.2, GROUND_Y - 0.045, sin(a) * 6.2))
		_put(line, _tube(arc, 0.07, 4), Vector3.ZERO)
	# Hoops at both ends of the court.
	var pole := _toon("ss_hoop_pole", Color("3a6ad6"), 0.04)
	var board := _toon("ss_backboard", Color("ffffff"), 0.04)
	var red := _toon("ss_red", Color("e8342c"), 0.02)
	var rim := _toon("ss_rim", Color("ff7a1a"), 0.03)
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * 14.6, 0, 0)
		_put(pole, _cyl(0.12, 0.14, 3.8, 8), base + Vector3(0, GROUND_Y + 1.9, 0))
		_put(pole, _box(Vector3(0.9, 0.12, 0.12)), base + Vector3(-side * 0.45, GROUND_Y + 3.4, 0))
		_put(board, _box(Vector3(0.08, 1.1, 1.8)), base + Vector3(-side * 0.92, GROUND_Y + 3.5, 0))
		_put(red, _box(Vector3(0.1, 0.5, 0.6)), base + Vector3(-side * 0.95, GROUND_Y + 3.35, 0), 0.0, Vector3(1.0, 1.0, 1.0))
		_put(board, _box(Vector3(0.12, 0.36, 0.46)), base + Vector3(-side * 0.97, GROUND_Y + 3.35, 0))
		_put(rim, _torus(0.24, 0.3, 16), base + Vector3(-side * 1.25, GROUND_Y + 3.05, 0))
		_put(board, _cyl(0.2, 0.26, 0.4, 8), base + Vector3(-side * 1.25, GROUND_Y + 2.84, 0))
	# The sari-sari store, behind the table.
	var o := Vector3(-1.5, 0, -18.0)
	var f := Vector3(0, 0, 1)
	var s := Vector3(1, 0, 0)
	var wall := _toon("ss_store_wall", Color("8ad8c8"), 0.05)
	var tin := _toon("ss_tin", Color("a8b4c0"), 0.05)
	var rib := _toon("ss_tin_rib", Color("cfd8e0"), 0.0)
	var wood := _toon("ss_wood", Color("b8743a"), 0.04)
	var grille := _toon("ss_grille", Color("f2eee6"), 0.02)
	var hollow := _toon("ss_hollow", Color("2a2430"), 0.02)
	_put(_toon("ss_plinth", Color("b8b4ac"), 0.04), _box(Vector3(5.4, 0.3, 4.0)), _at(o, f, s, Vector3(0, 0.15, 0)))
	_put(wall, _box(Vector3(5.0, 3.0, 3.6)), _at(o, f, s, Vector3(0, 1.8, 0)))
	_put(tin, _box(Vector3(5.8, 0.14, 4.6)), _at(o, f, s, Vector3(0, 3.45, 0.1)), 0.0, Vector3.ONE, Vector3(0.16, 0, 0))
	for k in 10:
		_put(rib, _box(Vector3(0.08, 0.06, 4.6)), _at(o, f, s, Vector3(-2.7 + k * 0.6, 3.54, 0.1)), 0.0, Vector3.ONE, Vector3(0.16, 0, 0))
	_put(hollow, _box(Vector3(3.2, 1.5, 0.1)), _at(o, f, s, Vector3(0.6, 1.75, 1.81)))
	_put(wood, _box(Vector3(3.5, 0.12, 0.55)), _at(o, f, s, Vector3(0.6, 0.95, 2.0)))
	for k in 10:
		_put(grille, _cyl(0.03, 0.03, 1.55, 4), _at(o, f, s, Vector3(-0.95 + k * 0.345, 1.78, 1.97)))
	_put(grille, _box(Vector3(3.4, 0.08, 0.08)), _at(o, f, s, Vector3(0.6, 2.55, 1.97)))
	var sachets := [_toon("ss_snack_r", Color("e8342c"), 0.01), _toon("ss_snack_y", Color("ffcf3f"), 0.01), _toon("ss_snack_b", Color("3a8aff"), 0.01),
		_toon("ss_snack_g", Color("3fbf5a"), 0.01), _toon("ss_snack_o", Color("ff8a1f"), 0.01), _toon("ss_snack_p", Color("ff6ab0"), 0.01)]
	for strip in 8:
		for k in 4:
			_put(sachets[(strip + k * 2) % sachets.size()], _box(Vector3(0.22, 0.28, 0.03)),
				_at(o, f, s, Vector3(-0.8 + strip * 0.345 + 0.17, 2.32 - k * 0.32, 1.92)))
	_put(_toon("ss_sign", Color("ffcf3f"), 0.04), _box(Vector3(4.2, 0.72, 0.12)), _at(o, f, s, Vector3(0.3, 2.95, 1.86)))
	_put(red, _box(Vector3(3.8, 0.16, 0.14)), _at(o, f, s, Vector3(0.3, 2.85, 1.88)))
	_put(_toon("ss_sign_star", Color("2f6bd8"), 0.02), _slab(_star_poly(5, 0.22, 0.09), 0.06), _at(o, f, s, Vector3(-1.4, 3.08, 1.95)))
	_put(hollow, _box(Vector3(0.9, 2.0, 0.1)), _at(o, f, s, Vector3(-1.9, 1.3, 1.81)))
	_put(wood, _box(Vector3(2.2, 0.1, 0.45)), _at(o, f, s, Vector3(0.4, 0.55, 2.9)))
	for x: float in [-0.5, 1.3]:
		_put(wood, _box(Vector3(0.1, 0.5, 0.4)), _at(o, f, s, Vector3(x, 0.25, 2.9)))
	var stool := _toon("ss_stool", Color("e8342c"), 0.03)
	for x: float in [2.4, 3.1]:
		_put(stool, _cyl(0.24, 0.2, 0.46, 10), _at(o, f, s, Vector3(x, 0.23, 2.7)))
	_put(_toon("ss_lpg", Color("3a7ad6"), 0.03), _capsule(0.24, 0.8), _at(o, f, s, Vector3(2.75, 0.4, 1.9)))
	# Neighbours: pastel houses with tin roofs and jalousie windows.
	var walls := [_toon("ss_wall_y", Color("ffe08a"), 0.05), _toon("ss_wall_p", Color("ffb3c8"), 0.05), _toon("ss_wall_b", Color("a8d4ff"), 0.05),
		_toon("ss_wall_w", Color("f4efe4"), 0.05), _toon("ss_wall_o", Color("ffb87a"), 0.05)]
	var slat := _toon("ss_jalousie", Color("cfe6f0"), 0.0)
	var pot := _toon("ss_pot", Color("c8643a"), 0.03)
	var leaf := _toon("ss_leaf", Color("3f9a44"), 0.04)
	var bloom := _toon("ss_bougainvillea", Color("e83a9a"), 0.04)
	var i := 0
	for at in _arc_ring(9, 18.0, 21.5, 0.0, TAU):
		if _in_front(at) or at.distance_to(o) < 7.0 or at.distance_to(Vector3(-12.5, 0, -12.5)) < 6.5:
			continue
		var yaw := atan2(at.x, at.z)
		var hf := Vector3(-sin(yaw), 0, -cos(yaw))
		var hs := Vector3(-hf.z, 0, hf.x)
		var w := _rng.randf_range(3.6, 4.6)
		var h := 3.0 if i % 3 != 0 else 5.6
		_put(walls[i % walls.size()], _box(Vector3(w, h, 3.6)), at + Vector3(0, GROUND_Y + h * 0.5, 0), yaw)
		_put(tin, _box(Vector3(w + 0.6, 0.14, 4.4)), at + Vector3(0, GROUND_Y + h + 0.3, 0) + hf * 0.1, yaw, Vector3.ONE, Vector3(-0.18, 0, 0))
		for row in int(h / 2.6):
			for c in 2:
				var wp := _at(at, hf, hs, Vector3((c - 0.5) * w * 0.48, 1.6 + row * 2.6, 1.82))
				_put(hollow, _box(Vector3(1.0, 0.9, 0.05)), wp, yaw)
				for k in 5:
					_put(slat, _box(Vector3(0.96, 0.07, 0.07)), wp + Vector3(0, -0.36 + k * 0.18, 0) + hf * 0.04, yaw)
		_put(hollow, _box(Vector3(0.9, 1.9, 0.05)), _at(at, hf, hs, Vector3(w * 0.02, 0.95, 1.82)), yaw)
		_put(pot, _cyl(0.24, 0.18, 0.4, 8), _at(at, hf, hs, Vector3(w * 0.4, 0.2, 2.2)))
		_put(leaf, _sphere(0.4), _at(at, hf, hs, Vector3(w * 0.4, 0.62, 2.2)))
		if i % 2 == 0:
			for k in 5:
				_put(bloom, _sphere(0.42), _at(at, hf, hs, Vector3(-w * 0.45 + k * 0.25, h - 0.3 - (k % 2) * 0.4, 1.85)))
		i += 1
	# Power poles round the street, with their tangle of wires, a transformer and banderitas.
	var post := _toon("ss_pole", Color("8a8a84"), 0.04)
	var wire := _toon("ss_wire", Color("2a2a30"), 0.0)
	var flags := [_toon("ss_flag_r", Color("ff3d7f"), 0.0), _toon("ss_flag_y", Color("ffcf3f"), 0.0), _toon("ss_flag_b", Color("2fb8ff"), 0.0), _toon("ss_flag_g", Color("27c98f"), 0.0)]
	var tops: Array = []
	for k in 7:
		var a := -PI / 2.0 + TAU * (k - 3 + 0.5) / 9.0
		var at := Vector3(cos(a), 0, sin(a)) * 15.0
		_put(post, _cyl(0.12, 0.15, 7.6, 7), at + Vector3(0, GROUND_Y + 3.8, 0))
		var across := Vector3(-sin(a), 0, cos(a))
		_put(post, _box(Vector3(0.12, 0.12, 1.7)), at + Vector3(0, GROUND_Y + 7.2, 0), atan2(across.x, across.z))
		if k % 3 == 1:
			_put(_toon("ss_transformer", Color("9aa0a8"), 0.04), _cyl(0.3, 0.3, 0.85, 10), at + Vector3(0, GROUND_Y + 6.2, 0) - Vector3(cos(a), 0, sin(a)) * 0.35)
		tops.append(at)
	for k in tops.size() - 1:
		var a: Vector3 = tops[k] + Vector3(0, GROUND_Y + 7.2, 0)
		var b: Vector3 = tops[k + 1] + Vector3(0, GROUND_Y + 7.2, 0)
		for n in 3:
			var off := Vector3(0, -n * 0.18, 0)
			_put(wire, _tube(_catenary(a + off, b + off, 0.6 + n * 0.35, 10), 0.03, 4), Vector3.ZERO)
		_put(wire, _tube(_catenary(a + Vector3(0, -0.6, 0), b + Vector3(0, -0.7, 0), 1.4, 10), 0.04, 4), Vector3.ZERO)
		_put(wire, _torus(0.25, 0.32, 10), a + Vector3(0, -0.9, 0) + (b - a).normalized() * 0.8)
		_bunting(tops[k] + Vector3(0, GROUND_Y + 5.2, 0), tops[k + 1] + Vector3(0, GROUND_Y + 5.2, 0), 0.7, wire, flags, 12)
	# A jeepney parked on the street, and coconut palms and roofs further off.
	_jeepney(Vector3(-12.5, 0, -12.5), PI * 0.25)
	var trunk := _toon("ss_palm", Color("a8783a"), 0.04)
	var frond := _toon("ss_frond", Color("3fa04a"), 0.04)
	var nut := _toon("ss_nut", Color("6a4a22"), 0.03)
	for at in _ring(10, 26.0, 34.0):
		if not _in_front(at):
			_palm(at, _rng.randf_range(4.5, 6.5), trunk, frond, nut)
	for at in _ring(16, 26.0, 31.0):
		if _in_front(at):
			continue
		var size := Vector3(_rng.randf_range(4.0, 6.0), _rng.randf_range(3.5, 6.5), 4.0)
		_building(at, size, walls[_rng.randi() % walls.size()], hollow, atan2(at.x, at.z))
		_put(tin, _box(Vector3(size.x + 0.6, 0.15, size.z + 0.8)), at + Vector3(0, GROUND_Y + size.y + 0.2, 0), atan2(at.x, at.z), Vector3.ONE, Vector3(0.15, 0, 0))
	var bark := _toon("ss_bark", Color("6a4a2a"), 0.04)
	var crowns := [_toon("ss_mango_a", Color("2f8a3a"), 0.05), _toon("ss_mango_b", Color("4aa244"), 0.05)]
	for at in _ring(9, 23.0, 27.0):
		if not _in_front(at):
			_round_tree(at, _rng.randf_range(1.6, 2.2), bark, crowns)
	for at in _ring(14, 36.0, 48.0):
		var size := Vector3(_rng.randf_range(5.0, 8.0), _rng.randf_range(3.0, 7.0), 5.0)
		_building(at, size, walls[_rng.randi() % walls.size()], "", atan2(at.x, at.z))
		_put(tin, _box(size + Vector3(0.6, -size.y + 0.15, 0.8)), at + Vector3(0, GROUND_Y + size.y + 0.2, 0), atan2(at.x, at.z), Vector3.ONE, Vector3(0.15, 0, 0))
	# By the table: plastic chairs and a table, a ball, and a dog asleep in the shade.
	var plastic := _toon("ss_monobloc", Color("f4f4ee"), 0.03)
	var spot := Vector3(-3.5, 0, -10.5)
	_put(plastic, _cyl(0.55, 0.55, 0.06, 14), spot + Vector3(0, GROUND_Y + 0.72, 0))
	_put(plastic, _cyl(0.08, 0.25, 0.7, 8), spot + Vector3(0, GROUND_Y + 0.36, 0))
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var c := spot + Vector3(cos(a), 0, sin(a)) * 1.05
		var yaw := atan2(spot.x - c.x, spot.z - c.z)
		_put(plastic, _box(Vector3(0.5, 0.06, 0.5)), c + Vector3(0, GROUND_Y + 0.45, 0), yaw)
		_put(plastic, _box(Vector3(0.5, 0.55, 0.06)), c + Vector3(0, GROUND_Y + 0.75, 0) - Vector3(sin(yaw), 0, cos(yaw)) * 0.24, yaw, Vector3.ONE, Vector3(-0.2, 0, 0))
		for lx: float in [-0.2, 0.2]:
			for lz: float in [-0.2, 0.2]:
				_put(plastic, _cyl(0.025, 0.03, 0.45, 4), c + Vector3(cos(yaw) * lx + sin(yaw) * lz, GROUND_Y + 0.22, -sin(yaw) * lx + cos(yaw) * lz))
	_put(rim, _sphere(0.24), Vector3(3.0, GROUND_Y + 0.24, -10.6))
	var dog := _toon("ss_dog", Color("c8903f"), 0.04)
	var nap := Vector3(5.2, 0, -10.0)
	_put(dog, _capsule(0.32, 1.3), nap + Vector3(0, GROUND_Y + 0.26, 0), 0.4, Vector3(1.0, 0.75, 1.0), Vector3(0, 0, PI / 2.0))
	var head := nap + Vector3(-0.72, GROUND_Y + 0.24, 0.3)
	_put(dog, _sphere(0.26), head, 0.0, Vector3(1.1, 0.85, 1.0))
	_put(dog, _sphere(0.12), head + Vector3(-0.22, -0.04, 0.05), 0.0, Vector3(1.3, 0.8, 0.9))
	_put(_toon("ss_dog_ear", Color("8a5a24"), 0.03), _sphere(0.1), head + Vector3(0.05, 0.16, -0.12), 0.0, Vector3(0.8, 1.2, 0.6))
	_put(_toon("ss_dog_ear", Color("8a5a24"), 0.03), _sphere(0.1), head + Vector3(0.05, 0.16, 0.14), 0.0, Vector3(0.8, 1.2, 0.6))
	_put(dog, _tube([nap + Vector3(0.6, GROUND_Y + 0.3, -0.1), nap + Vector3(0.9, GROUND_Y + 0.4, 0.2), nap + Vector3(0.7, GROUND_Y + 0.5, 0.45)], 0.06, 5, 0.4), Vector3.ZERO)


# --- Fiesta Plaza --------------------------------------------------------------------------------

## A higante: a giant festival puppet with a wide robe, waving arms and a big friendly head.
func _higante(at: Vector3, robe: String, trim: String, skin: String, hair: String, cheek: String, ink: String) -> void:
	var f := Vector3(-at.x, 0, -at.z).normalized()
	var s := Vector3(f.z, 0, -f.x)
	_put(robe, _lathe(PackedVector2Array([Vector2(1.4, 0.0), Vector2(1.25, 1.0), Vector2(0.9, 2.6), Vector2(0.62, 3.6), Vector2(0.0, 3.8)]), 14), at + Vector3(0, GROUND_Y, 0))
	_put(trim, _torus(1.18, 1.42, 18), at + Vector3(0, GROUND_Y + 0.5, 0))
	_put(trim, _torus(0.5, 0.75, 14), at + Vector3(0, GROUND_Y + 3.6, 0))
	for side: float in [-1.0, 1.0]:
		var shoulder := at + Vector3(0, GROUND_Y + 3.3, 0) + s * side * 0.7
		var hand := shoulder + s * side * 1.4 + Vector3(0, 0.9 + side * 0.3, 0) + f * 0.3
		_put(robe, _tube([shoulder, shoulder + s * side * 0.8 + Vector3(0, 0.2, 0), hand], 0.24, 6, 0.8), Vector3.ZERO)
		_put(skin, _sphere(0.24), hand)
	var head := at + Vector3(0, GROUND_Y + 4.75, 0)
	_put(skin, _sphere(1.0), head, 0.0, Vector3(1.0, 1.08, 1.0))
	_put(hair, _sphere(1.04), head + Vector3(0, 0.25, 0) - f * 0.12, 0.0, Vector3(1.0, 0.82, 1.0))
	var whiskers := absf(at.x) > 16.0
	for side: float in [-1.0, 1.0]:
		_put(_toon("fp_eye_white", Color("fffaf0"), 0.0), _sphere(0.17), head + f * 0.88 + s * side * 0.33 + Vector3(0, 0.1, 0), 0.0, Vector3(1.0, 1.15, 0.6))
		_put(ink, _sphere(0.09), head + f * 0.97 + s * side * 0.33 + Vector3(0, 0.08, 0))
		_put(ink, _tube([head + f * 0.86 + s * side * 0.18 + Vector3(0, 0.38, 0), head + f * 0.84 + s * side * 0.36 + Vector3(0, 0.45, 0),
			head + f * 0.78 + s * side * 0.52 + Vector3(0, 0.4, 0)], 0.045, 4), Vector3.ZERO)
		_put(cheek, _sphere(0.13), head + f * 0.84 + s * side * 0.56 + Vector3(0, -0.24, 0), 0.0, Vector3(1.0, 0.7, 0.5))
		if whiskers:
			_put(hair, _tube([head + f * 0.98 + Vector3(0, -0.3, 0), head + f * 0.94 + s * side * 0.3 + Vector3(0, -0.36, 0),
				head + f * 0.84 + s * side * 0.5 + Vector3(0, -0.24, 0)], 0.07, 5, 0.4), Vector3.ZERO)
	_put(skin, _sphere(0.16), head + f * 1.0 + Vector3(0, -0.12, 0), 0.0, Vector3(0.9, 1.1, 1.0))
	_put(_toon("fp_mouth", Color("c8342d"), 0.0), _tube([head + f * 0.88 + s * -0.2 + Vector3(0, -0.5, 0), head + f * 0.95 + Vector3(0, -0.58, 0),
		head + f * 0.88 + s * 0.2 + Vector3(0, -0.5, 0)], 0.05, 4), Vector3.ZERO)


func _decor_fiesta_plaza() -> void:
	# The town plaza on fiesta day: an old stone church with a bell tower across the square, giant
	# higante puppets, a bandstand, food stalls, banderitas everywhere and confetti in the air.
	var stone := _toon("fp_stone", Color("e6d8bc"), 0.07)
	var trim := _toon("fp_trim", Color("c8b088"), 0.05)
	var dark := _toon("fp_dark", Color("4a342a"), 0.04)
	var o := Vector3(-3.0, 0, -38.0)
	var f := Vector3(0, 0, 1)
	var s := Vector3(1, 0, 0)
	_put(stone, _box(Vector3(16.0, 13.0, 3.0)), _at(o, f, s, Vector3(0, 6.5, 0)))
	_put(stone, _slab(PackedVector2Array([Vector2(-8.0, 0.0), Vector2(8.0, 0.0), Vector2(0.0, 4.6)]), 3.0, 0.05), _at(o, f, s, Vector3(0, 13.4, 0)))
	_put(trim, _box(Vector3(17.0, 0.55, 3.5)), _at(o, f, s, Vector3(0, 13.2, 0)))
	_put(trim, _box(Vector3(16.4, 0.45, 3.3)), _at(o, f, s, Vector3(0, 6.9, 0)))
	for x: float in [-7.4, -3.1, 3.1, 7.4]:
		_put(trim, _box(Vector3(0.9, 12.6, 0.4)), _at(o, f, s, Vector3(x, 6.4, 1.6)))
	_put(dark, _box(Vector3(3.2, 4.4, 0.2)), _at(o, f, s, Vector3(0, 2.2, 1.55)))
	_put(dark, _cyl(1.6, 1.6, 0.2, 16), _at(o, f, s, Vector3(0, 4.4, 1.55)), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	_put(trim, _torus(1.6, 2.05, 20), _at(o, f, s, Vector3(0, 4.4, 1.5)), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for x: float in [-5.3, 5.3]:
		_put(dark, _box(Vector3(1.2, 1.8, 0.2)), _at(o, f, s, Vector3(x, 9.4, 1.55)))
		_put(dark, _cyl(0.6, 0.6, 0.2, 12), _at(o, f, s, Vector3(x, 10.3, 1.55)), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	_put(_glow("fp_oculus", Color("ffc85a"), 1.2), _cyl(1.1, 1.1, 0.2, 18), _at(o, f, s, Vector3(0, 15.0, 1.55)), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	_put(trim, _torus(1.1, 1.45, 20), _at(o, f, s, Vector3(0, 15.0, 1.5)), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for k in 3:
		_put(trim, _box(Vector3(7.0 - k * 1.0, 0.3, 1.0)), _at(o, f, s, Vector3(0, 0.15 + k * 0.3, 2.0 + (2 - k) * 0.9)))
	# The bell tower: three tiers, arched openings and a bell, under a dome.
	var tower := _at(o, f, s, Vector3(11.5, 0.0, 0.0))
	_put(stone, _box(Vector3(5.0, 14.5, 5.0)), tower + Vector3(0, 7.25, 0))
	_put(trim, _box(Vector3(5.6, 0.5, 5.6)), tower + Vector3(0, 14.6, 0))
	_put(stone, _box(Vector3(4.2, 5.0, 4.2)), tower + Vector3(0, 17.3, 0))
	for k in 4:
		var a := k * PI / 2.0
		var out := Vector3(sin(a), 0, cos(a))
		_put(dark, _box(Vector3(1.6, 2.6, 0.2)), tower + out * 2.05 + Vector3(0, 17.0, 0), a)
		_put(dark, _cyl(0.8, 0.8, 0.2, 12), tower + out * 2.05 + Vector3(0, 18.3, 0), a, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	_put(_toon("fp_bell", Color("d8a03a"), 0.04), _lathe(PackedVector2Array([Vector2(0.75, 0.0), Vector2(0.62, 0.25), Vector2(0.42, 0.9), Vector2(0.3, 1.1), Vector2(0.0, 1.15)]), 12),
		tower + Vector3(0, 16.4, 0))
	_put(trim, _box(Vector3(4.8, 0.45, 4.8)), tower + Vector3(0, 19.95, 0))
	_put(stone, _box(Vector3(3.3, 2.6, 3.3)), tower + Vector3(0, 21.5, 0))
	_put(_toon("fp_dome", Color("c86a3a"), 0.05), _lathe(PackedVector2Array([Vector2(2.0, 0.0), Vector2(1.85, 0.8), Vector2(1.3, 1.7), Vector2(0.5, 2.3), Vector2(0.0, 2.45)]), 14),
		tower + Vector3(0, 22.8, 0))
	_put(trim, _sphere(0.35), tower + Vector3(0, 25.5, 0))
	# The bandstand: an octagon with white columns and a red pagoda roof.
	var white := _toon("fp_white", Color("f6f2e8"), 0.05)
	var band := Vector3(19.0, 0, -13.0)
	_put(white, _frustum8(3.4, 3.1, 1.0), band + Vector3(0, GROUND_Y + 0.5, 0))
	for k in 8:
		var a := TAU * k / 8.0
		_put(white, _cyl(0.14, 0.16, 2.8, 6), band + Vector3(cos(a) * 2.7, GROUND_Y + 2.4, sin(a) * 2.7))
		var b := TAU * (k + 0.5) / 8.0
		if k != 3:
			_put(white, _box(Vector3(0.1, 0.5, 2.0)), band + Vector3(cos(b) * 2.55, GROUND_Y + 1.35, sin(b) * 2.55), b)
	_put(_toon("fp_roof", Color("c8342d"), 0.06), _lathe(PackedVector2Array([Vector2(3.8, 0.0), Vector2(3.1, 0.55), Vector2(1.6, 1.5), Vector2(0.35, 2.3), Vector2(0.0, 2.6)]), 16),
		band + Vector3(0, GROUND_Y + 3.75, 0))
	_put(_toon("fp_gold", Color("ffcf3f"), 0.04), _sphere(0.3), band + Vector3(0, GROUND_Y + 6.5, 0))
	# Higantes: giant festival puppets round the square.
	var skin := _toon("fp_skin", Color("e8b48a"), 0.05)
	var hair := _toon("fp_hair", Color("2a1a14"), 0.05)
	var cheek := _toon("fp_cheek", Color("ff8a8a"), 0.0)
	var ink := _toon("fp_ink", Color("1d1736"), 0.0)
	var robes := [[Color("ff3d7f"), Color("ffcf3f")], [Color("2fb8ff"), Color("ffffff")], [Color("27c98f"), Color("ff8a1f")], [Color("8a4ad6"), Color("ffcf3f")]]
	var spots := [Vector3(-15.0, 0, -14.0), Vector3(-18.5, 0, 4.0), Vector3(17.0, 0, 5.0), Vector3(8.0, 0, -17.0)]
	for k in spots.size():
		_higante(spots[k], _toon("fp_robe_%d" % k, robes[k][0], 0.05), _toon("fp_robe_trim_%d" % k, robes[k][1], 0.04), skin, hair, cheek, ink)
	# Food stalls with striped awnings.
	var awnings := [_toon("fp_awning_r", Color("ff3d7f"), 0.03), _toon("fp_awning_w", Color("fff6e8"), 0.03), _toon("fp_awning_y", Color("ffcf3f"), 0.03),
		_toon("fp_awning_g", Color("27c98f"), 0.03)]
	var counter := _toon("fp_counter", Color("b8743a"), 0.04)
	var goods := [_toon("fp_good_a", Color("ff8a1f"), 0.03), _toon("fp_good_b", Color("e8342c"), 0.03), _toon("fp_good_c", Color("ffe08a"), 0.03)]
	var stalls := [Vector3(-12.0, 0, -20.0), Vector3(12.0, 0, -22.0), Vector3(-22.0, 0, -5.0), Vector3(23.0, 0, -2.0)]
	for n in stalls.size():
		var at: Vector3 = stalls[n]
		var sf := Vector3(-at.x, 0, -at.z).normalized()
		var ss := Vector3(sf.z, 0, -sf.x)
		var yaw := atan2(sf.x, sf.z)
		_put(counter, _box(Vector3(3.0, 1.0, 1.0)), _at(at, sf, ss, Vector3(0, 0.5, 0.4)), yaw)
		for x: float in [-1.4, 1.4]:
			for z: float in [-0.6, 0.8]:
				_put(counter, _cyl(0.06, 0.06, 2.6, 5), _at(at, sf, ss, Vector3(x, 1.3, z)))
		for k in 6:
			_put(awnings[1] if k % 2 == 1 else awnings[[0, 2, 3, 0][n]], _box(Vector3(0.52, 0.08, 1.9)), _at(at, sf, ss, Vector3(-1.3 + k * 0.52, 2.65, 0.2)), yaw,
				Vector3.ONE, Vector3(-0.2, 0, 0))
		for k in 5:
			_put(goods[k % goods.size()], _sphere(0.18), _at(at, sf, ss, Vector3(-1.0 + k * 0.5, 1.15, 0.5)))
	# Bamboo poles strung with banderitas round the plaza, palms behind.
	var bamboo := _toon("fp_bamboo", Color("c8b060"), 0.04)
	var rope := _toon("fp_rope", Color("6a4a2a"), 0.0)
	var flags := [_toon("fp_flag_r", Color("ff3d7f"), 0.0), _toon("fp_flag_y", Color("ffcf3f"), 0.0), _toon("fp_flag_b", Color("2fb8ff"), 0.0),
		_toon("fp_flag_g", Color("27c98f"), 0.0), _toon("fp_flag_o", Color("ff8a1f"), 0.0)]
	var poles: Array = []
	for k in 12:
		var a := TAU * k / 12.0 + 0.13
		var at := Vector3(cos(a), 0, sin(a)) * 14.0
		if _off_tables(at, 0.6) and not _in_front(at):
			_put(bamboo, _cyl(0.1, 0.13, 6.4, 6), at + Vector3(0, GROUND_Y + 3.2, 0))
			poles.append(at)
	for k in poles.size():
		var a: Vector3 = poles[k]
		var b: Vector3 = poles[(k + 1) % poles.size()]
		if a.distance_to(b) < 12.0:
			_bunting(a + Vector3(0, GROUND_Y + 6.0, 0), b + Vector3(0, GROUND_Y + 6.0, 0), 0.9, rope, flags, 12)
	for k in poles.size():
		var a: Vector3 = poles[k]
		if a.z < -6.0:
			_bunting(a + Vector3(0, GROUND_Y + 5.8, 0), o + Vector3(a.x * 0.4, GROUND_Y + 12.5, 1.5), 2.4, rope, flags, 18)
	var trunk := _toon("fp_palm", Color("a8783a"), 0.04)
	var frond := _toon("fp_frond", Color("3fa04a"), 0.04)
	var nut := _toon("fp_nut", Color("6a4a22"), 0.03)
	for at in _ring(12, 26.0, 34.0):
		if not _in_front(at) and absf(at.x - o.x) > 12.0:
			_palm(at, _rng.randf_range(5.0, 7.0), trunk, frond, nut)
	# Old stone-and-wood houses round the square, capiz windows upstairs under tile roofs.
	var lower := _toon("fp_house_stone", Color("d8c8a8"), 0.06)
	var upper := [_toon("fp_house_wood", Color("a8643a"), 0.06), _toon("fp_house_wood_b", Color("8a4a2a"), 0.06)]
	var pane := _toon("fp_capiz", Color("f4ead2"), 0.0)
	var tile := _toon("fp_tile_roof", Color("c8643a"), 0.06)
	var h := 0
	for at in _ring(18, 36.0, 42.0):
		if _in_front(at) or absf(at.x - o.x) < 13.0 and at.z < -25.0:
			continue
		var yaw := atan2(at.x, at.z)
		var hf := Vector3(-sin(yaw), 0, -cos(yaw))
		var hs := Vector3(-hf.z, 0, hf.x)
		var w := _rng.randf_range(6.0, 8.0)
		_put(lower, _box(Vector3(w, 3.0, 5.0)), at + Vector3(0, GROUND_Y + 1.5, 0), yaw)
		_put(upper[h % 2], _box(Vector3(w + 0.6, 2.8, 5.8)), at + Vector3(0, GROUND_Y + 4.4, 0) + hf * 0.3, yaw)
		for k in 4:
			_put(pane, _box(Vector3(w * 0.18, 1.5, 0.08)), _at(at, hf, hs, Vector3(-w * 0.33 + k * w * 0.22, 4.4, 3.22)), yaw)
		_put(lower, _box(Vector3(1.4, 2.2, 0.08)), _at(at, hf, hs, Vector3(0, 1.1, 2.52)), yaw)
		_put(tile, _cyl(0.0, w * 0.82, 2.4, 4), at + Vector3(0, GROUND_Y + 7.0, 0) + hf * 0.3, yaw + PI / 4.0, Vector3(1.0, 1.0, 0.75))
		h += 1


## An eight-sided frustum, flat-shaded (bandstand bases, plinths).
func _frustum8(bottom: float, top: float, height: float) -> ArrayMesh:
	return ShapeKit._frustum(8, bottom, top, height, PI / 8.0)


# --- Hidden Lagoon -------------------------------------------------------------------------------

## A flat ring of water (or anything) between radii r0 and r1, facing up.
func _annulus(r0: float, r1: float, y: float, segments := 48) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		ShapeKit._face(st, [d0 * r0 + Vector3(0, y, 0), d1 * r0 + Vector3(0, y, 0), d1 * r1 + Vector3(0, y, 0)], Vector3.UP)
		ShapeKit._face(st, [d0 * r0 + Vector3(0, y, 0), d1 * r1 + Vector3(0, y, 0), d0 * r1 + Vector3(0, y, 0)], Vector3.UP)
	return st.commit()


## A limestone karst island: jagged stacked rock, sheer and streaked, with jungle on its ledges and
## top and a ring of foam at the waterline.
func _karst(at: Vector3, h: float, r: float, rock: String, streak: String, jungle: Array, foam: String) -> void:
	var y := GROUND_Y - 0.5
	var tiers := 5
	var radius := r
	var centre := at
	for k in tiers:
		var th := h / tiers * _rng.randf_range(0.8, 1.2)
		var top := radius * _rng.randf_range(0.74, 0.92)
		_put(rock, ShapeKit._frustum(7, radius, top, th, _rng.randf() * TAU), centre + Vector3(0, y + th * 0.5, 0), 0.0, Vector3.ONE,
			Vector3(_rng.randf_range(-0.06, 0.06), 0, _rng.randf_range(-0.06, 0.06)))
		for n in 3:
			var a := _rng.randf() * TAU
			_put(streak, _box(Vector3(r * 0.07, th * 0.8, 0.12)), centre + Vector3(cos(a) * (radius + top) * 0.48, y + th * 0.5, sin(a) * (radius + top) * 0.48), a + PI / 2.0)
		y += th
		if k > 0:
			for n in 2:
				var a := _rng.randf() * TAU
				var ledge := centre + Vector3(cos(a) * top * 0.78, y, sin(a) * top * 0.78)
				_put(jungle[(k + n) % jungle.size()], _sphere(top * 0.42), ledge, 0.0, Vector3(1.0, 0.5, 1.0))
				_put(jungle[(k + n + 1) % jungle.size()], _box(Vector3(0.16, th * 0.9, 0.16)), ledge + Vector3(cos(a), 0, sin(a)) * top * 0.18 + Vector3(0, -th * 0.45, 0))
		radius = top
		centre += Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12)) * r
	_put(jungle[0], _sphere(radius * 1.05), centre + Vector3(0, y, 0), 0.0, Vector3(1.0, 0.45, 1.0))
	for n in 5:
		var off := Vector3(_rng.randf_range(-0.55, 0.55), 0, _rng.randf_range(-0.55, 0.55)) * radius
		_put(jungle[n % jungle.size()], _sphere(radius * _rng.randf_range(0.45, 0.7)), centre + off + Vector3(0, y + radius * 0.25, 0), 0.0, Vector3(1.0, 0.75, 1.0))
	_put(foam, _torus(r * 0.98, r * 1.12, 20), at + Vector3(0, GROUND_Y + 0.02, 0), 0.0, Vector3(1.0, 0.3, 1.0))


## A bangka: a slim outrigger canoe with bamboo floats on curved arms and a little canopy.
func _bangka(at: Vector3, yaw: float, hull: String, stripe: String, bamboo: String, canopy: String) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var s := Vector3(cos(yaw), 0, -sin(yaw))
	var c := at + Vector3(0, GROUND_Y + 0.28, 0)
	_put(hull, _capsule(0.4, 4.6), c, yaw, Vector3(1.0, 1.0, 0.72), Vector3(PI / 2.0, 0, 0))
	_put(stripe, _box(Vector3(0.84, 0.1, 3.6)), c + Vector3(0, 0.12, 0), yaw)
	for end: float in [-1.0, 1.0]:
		_put(hull, _cyl(0.0, 0.16, 0.6, 5), c + f * end * 2.2 + Vector3(0, 0.3, 0), yaw, Vector3.ONE, Vector3(-end * 0.9, 0, 0))
	for side: float in [-1.0, 1.0]:
		_put(bamboo, _cyl(0.09, 0.09, 4.8, 6), c + s * side * 1.9 + Vector3(0, -0.12, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		for z: float in [-1.3, 0.0, 1.3]:
			_put(bamboo, _tube([c + f * z + Vector3(0, 0.15, 0), c + f * z + s * side * 0.95 + Vector3(0, 0.6, 0), c + f * z + s * side * 1.9 + Vector3(0, -0.05, 0)], 0.05, 4), Vector3.ZERO)
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.7, 0.5]:
			_put(bamboo, _cyl(0.03, 0.03, 1.1, 4), c + s * x + f * z + Vector3(0, 0.75, 0))
	_put(canopy, _box(Vector3(1.0, 0.06, 1.7)), c + f * -0.1 + Vector3(0, 1.32, 0), yaw)


func _decor_hidden_lagoon() -> void:
	# A turquoise lagoon ringed by towering limestone islands draped in jungle, the water deepening
	# to blue further out. The table stands on a white sandbar; outrigger bangkas bob nearby, palms
	# lean over a little islet and a fisherman's hut stands on stilts in the shallows.
	_put(_toon("lg_shallow", Color("46c8d0"), 0.0), _annulus(24.0, 32.0, GROUND_Y + 0.008, 64), Vector3.ZERO)
	_put(_toon("lg_mid", Color("2aa6c4"), 0.0), _annulus(32.0, 42.0, GROUND_Y + 0.008, 64), Vector3.ZERO)
	_put(_toon("lg_deep", Color("1f84b0"), 0.0), _annulus(42.0, 170.0, GROUND_Y + 0.008, 64), Vector3.ZERO)
	var sand := _toon("lg_sand", Color("f8ead0"), 0.05)
	_put(_toon("lg_wet_sand", Color("e2cfa0"), 0.0), _lathe(PackedVector2Array([Vector2(9.8, -0.3), Vector2(9.3, 0.21)]), 48), Vector3(0, GROUND_Y - 0.2, 0))
	_put(sand, _lathe(PackedVector2Array([Vector2(9.2, -0.3), Vector2(8.6, 0.12), Vector2(7.8, 0.22), Vector2(0.0, 0.24)]), 48), Vector3(0, GROUND_Y - 0.2, 0))
	# The limestone islands.
	var rock := _toon("lg_rock", Color("aaa69c"), 0.08)
	var streak := _toon("lg_streak", Color("7e7a72"), 0.0)
	var jungle := [_toon("lg_jungle_a", Color("2f8a3a"), 0.06), _toon("lg_jungle_b", Color("4aa848"), 0.06), _toon("lg_jungle_c", Color("3a9a6a"), 0.06)]
	var foam := _toon("lg_foam", Color("ffffff"), 0.0)
	for spec: Array in [[Vector3(-26.0, 0, -46.0), 28.0, 7.5], [Vector3(6.0, 0, -62.0), 36.0, 9.0], [Vector3(34.0, 0, -44.0), 22.0, 6.5],
			[Vector3(-52.0, 0, -24.0), 20.0, 7.0], [Vector3(54.0, 0, -16.0), 18.0, 6.0], [Vector3(-44.0, 0, 24.0), 16.0, 6.0],
			[Vector3(46.0, 0, 34.0), 22.0, 7.0], [Vector3(4.0, 0, 70.0), 26.0, 8.0], [Vector3(-19.0, 0, -25.0), 8.0, 3.2], [Vector3(22.0, 0, -21.0), 6.5, 2.8]]:
		_karst(spec[0], spec[1], spec[2], rock, streak, jungle, foam)
	# Bangkas in the lagoon.
	var hull := _toon("lg_hull", Color("f4f4ee"), 0.05)
	var bamboo := _toon("lg_bamboo", Color("d8c070"), 0.03)
	_bangka(Vector3(-15.5, 0, -9.0), 0.4, hull, _toon("lg_stripe_b", Color("2f8fd6"), 0.02), bamboo, _toon("lg_canopy_y", Color("ffcf3f"), 0.03))
	_bangka(Vector3(14.5, 0, -14.0), -0.9, hull, _toon("lg_stripe_r", Color("e8342c"), 0.02), bamboo, _toon("lg_canopy_b", Color("3a9ad8"), 0.03))
	_bangka(Vector3(-6.0, 0, -19.5), 1.7, hull, _toon("lg_stripe_g", Color("27a86a"), 0.02), bamboo, _toon("lg_canopy_r", Color("ff6a5a"), 0.03))
	# A palm islet and a fisherman's hut on stilts.
	var islet := Vector3(18.0, 0, 8.0)
	_put(sand, _lathe(PackedVector2Array([Vector2(3.8, -0.3), Vector2(3.2, 0.2), Vector2(2.4, 0.4), Vector2(0.0, 0.45)]), 20), islet + Vector3(0, GROUND_Y - 0.2, 0))
	var trunk := _toon("lg_palm", Color("a8783a"), 0.04)
	var frond := _toon("lg_frond", Color("3fa84a"), 0.04)
	var nut := _toon("lg_nut", Color("6a4a22"), 0.03)
	for k in 3:
		_palm(islet + Vector3(cos(k * 2.1) * 1.4, 0.2, sin(k * 2.1) * 1.4), _rng.randf_range(4.0, 5.5), trunk, frond, nut)
	var hut := Vector3(-19.0, 0, 6.5)
	var post := _toon("lg_post", Color("6a4a2a"), 0.04)
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		_put(post, _cyl(0.08, 0.09, 2.2, 5), hut + Vector3(cos(a) * 1.1, GROUND_Y + 0.6, sin(a) * 1.1))
	_put(post, _box(Vector3(2.6, 0.12, 2.6)), hut + Vector3(0, GROUND_Y + 1.6, 0))
	_put(_toon("lg_hut_wall", Color("d8b878"), 0.05), _box(Vector3(2.0, 1.2, 2.0)), hut + Vector3(0, GROUND_Y + 2.25, 0))
	_put(_toon("lg_thatch", Color("a8844a"), 0.05), _cyl(0.0, 2.1, 1.5, 4), hut + Vector3(0, GROUND_Y + 3.55, 0), PI / 4.0)
	for k in 4:
		_put(post, _box(Vector3(0.5, 0.06, 0.3)), hut + Vector3(1.6 + k * 0.6, GROUND_Y + 1.5, 0.2))
	# Starfish and shells on the sandbar's edge.
	var star := _toon("lg_starfish", Color("ff8a4a"), 0.03)
	var shell := _toon("lg_shell", Color("ffe0d0"), 0.03)
	for at in _arc_ring(8, 7.0, 8.4, 0.0, TAU):
		if _rng.randf() < 0.5:
			_put(star, _slab(_star_poly(5, 0.38, 0.16), 0.1), at + Vector3(0, GROUND_Y + 0.06, 0), _rng.randf() * TAU, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		else:
			_put(shell, _lathe(PackedVector2Array([Vector2(0.22, 0.0), Vector2(0.16, 0.1), Vector2(0.06, 0.2), Vector2(0.0, 0.22)]), 8), at + Vector3(0, GROUND_Y + 0.02, 0))


# --- Lantern Street ------------------------------------------------------------------------------

## A curled roof: a dark tiled slab with tile ridges and upturned eave tips at its corners.
func _curled_roof(at: Vector3, yaw: float, w: float, d: float, tile: String, tip: String) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var s := Vector3(cos(yaw), 0, -sin(yaw))
	_put(tile, _box(Vector3(w, 0.32, d)), at, yaw)
	_put(tile, _box(Vector3(w * 0.8, 0.45, d * 0.45)), at + Vector3(0, 0.35, 0), yaw)
	_put(tip, _box(Vector3(w * 0.84, 0.16, 0.22)), at + Vector3(0, 0.62, 0), yaw)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var corner := at + s * x * w * 0.5 + f * z * d * 0.5
			var out := (s * x + f * z).normalized()
			_put_along(tip, _cyl(0.0, 0.16, 0.8, 5), corner + out * 0.25 + Vector3(0, 0.25, 0), out, 0.9)


## A red paper lantern: a glowing round body with gold caps and a tassel.
func _lantern(at: Vector3, size: float, glow: String, cap: String) -> void:
	_put(glow, _sphere(0.36 * size), at, 0.0, Vector3(1.0, 0.82, 1.0))
	_put(cap, _cyl(0.17 * size, 0.17 * size, 0.08 * size, 8), at + Vector3(0, 0.3 * size, 0))
	_put(cap, _cyl(0.17 * size, 0.17 * size, 0.08 * size, 8), at + Vector3(0, -0.3 * size, 0))
	_put(cap, _cyl(0.03 * size, 0.06 * size, 0.3 * size, 5), at + Vector3(0, -0.48 * size, 0))


## A two-storey shophouse facing the table: an arcade of red pillars, a lit shop front, a
## balcony, lit windows upstairs, a hanging sign and a curled roof. Returns where lantern strings
## tie on.
func _shophouse(at: Vector3, n: int, keys: Dictionary) -> Vector3:
	var red: String = keys["red"]
	var lit: String = keys["lit"]
	var yaw := atan2(at.x, at.z)
	var hf := Vector3(-sin(yaw), 0, -cos(yaw))
	var hs := Vector3(-hf.z, 0, hf.x)
	var w := _rng.randf_range(4.2, 5.4)
	var wall: String = keys["walls"][n % (keys["walls"] as Array).size()]
	_put(wall, _box(Vector3(w, 3.0, 4.0)), at + Vector3(0, GROUND_Y + 1.5, 0), yaw)
	_put(keys["dark"], _box(Vector3(w * 0.6, 2.1, 0.1)), _at(at, hf, hs, Vector3(0, 1.05, 2.02)), yaw)
	_put(lit, _box(Vector3(w * 0.5, 0.9, 0.12)), _at(at, hf, hs, Vector3(0, 1.4, 2.03)), yaw)
	for x: float in [-0.45, 0.45]:
		_put(red, _cyl(0.13, 0.15, 3.0, 8), _at(at, hf, hs, Vector3(x * w, 1.5, 2.6)))
	_put(keys["tile"], _box(Vector3(w + 0.4, 0.2, 1.4)), _at(at, hf, hs, Vector3(0, 3.0, 2.3)), yaw)
	_put(wall, _box(Vector3(w, 2.6, 4.0)), at + Vector3(0, GROUND_Y + 4.4, 0), yaw)
	for x: float in [-0.25, 0.25]:
		_put(lit, _box(Vector3(w * 0.28, 1.2, 0.1)), _at(at, hf, hs, Vector3(x * w, 4.5, 2.02)), yaw)
		_put(red, _box(Vector3(w * 0.3, 0.12, 0.12)), _at(at, hf, hs, Vector3(x * w, 3.85, 2.05)), yaw)
	_put(red, _box(Vector3(w, 0.12, 0.12)), _at(at, hf, hs, Vector3(0, 3.7, 2.55)), yaw)
	for k in 5:
		_put(red, _box(Vector3(0.06, 0.6, 0.06)), _at(at, hf, hs, Vector3(-w * 0.45 + k * w * 0.225, 3.4, 2.55)), yaw)
	_put(keys["gold"] if n % 2 == 1 else red, _box(Vector3(0.6, 2.2, 0.12)), _at(at, hf, hs, Vector3(w * 0.42, 4.4, 2.1)), yaw)
	_curled_roof(at + Vector3(0, GROUND_Y + 5.95, 0), yaw, w + 1.2, 5.0, keys["tile"], keys["gold"])
	for x: float in [-0.3, 0.3]:
		_lantern(_at(at, hf, hs, Vector3(x * w, 2.5, 2.6)), 0.9, keys["lamp"], keys["gold"])
	return _at(at, hf, hs, Vector3(0, 5.6, 2.3))


func _decor_lantern_street() -> void:
	# A festival street at dusk: two-storey shophouses with curled roofs and lit windows, strings of
	# glowing red lanterns, a painted gateway and a dragon dance winding past the table.
	var red := _toon("ls_red", Color("c8241e"), 0.05)
	var gold := _toon("ls_gold", Color("ffc83a"), 0.04)
	var tile := _toon("ls_tile", Color("3a3448"), 0.06)
	var lit := _glow("ls_window", Color("ffc070"), 1.5)
	var lamp := _glow("ls_lantern", Color("ff3a28"), 1.9)
	var walls := [_toon("ls_wall_cream", Color("efe0c4"), 0.06), _toon("ls_wall_teal", Color("5aa8a0"), 0.06), _toon("ls_wall_rose", Color("d8806a"), 0.06),
		_toon("ls_wall_ochre", Color("d8a850"), 0.06)]
	var dark := _toon("ls_dark", Color("2a2028"), 0.03)
	# The gateway behind the table.
	var gate := Vector3(0, 0, -27.0)
	for x: float in [-6.0, -2.3, 2.3, 6.0]:
		var h := 7.2 if absf(x) < 3.0 else 5.6
		_put(red, _cyl(0.34, 0.38, h, 10), gate + Vector3(x, GROUND_Y + h * 0.5, 0))
		_put(_toon("ls_plinth", Color("8a8480"), 0.05), _box(Vector3(1.2, 0.8, 1.2)), gate + Vector3(x, GROUND_Y + 0.4, 0))
		for k in 7:
			_put(red, _cyl(0.07, 0.07, 0.28, 6), gate + Vector3(x + 0.5, GROUND_Y + 2.4 - k * 0.3, 0.3))
	_put(red, _box(Vector3(6.0, 0.6, 0.7)), gate + Vector3(0, GROUND_Y + 6.4, 0))
	_put(gold, _box(Vector3(3.0, 1.2, 0.3)), gate + Vector3(0, GROUND_Y + 5.4, 0.25))
	_put(red, _box(Vector3(2.6, 0.9, 0.34)), gate + Vector3(0, GROUND_Y + 5.4, 0.26))
	_put(gold, _slab(_star_poly(8, 0.35, 0.18), 0.1), gate + Vector3(0, GROUND_Y + 5.4, 0.48))
	_curled_roof(gate + Vector3(0, GROUND_Y + 7.6, 0), 0.0, 6.8, 2.2, tile, gold)
	for side: float in [-1.0, 1.0]:
		_put(red, _box(Vector3(4.4, 0.5, 0.6)), gate + Vector3(side * 4.2, GROUND_Y + 5.0, 0))
		_curled_roof(gate + Vector3(side * 4.2, GROUND_Y + 6.0, 0), 0.0, 4.4, 1.8, tile, gold)
	for x: float in [-4.2, 0.0, 4.2]:
		_lantern(gate + Vector3(x, GROUND_Y + (5.6 if x != 0.0 else 7.0) - 1.3, 0.5), 1.4, lamp, gold)
	# Shophouses round the street, and a second row behind.
	var anchors: Array = []
	var keys := {"walls": walls, "dark": dark, "lit": lit, "red": red, "gold": gold, "tile": tile, "lamp": lamp}
	var n := 0
	for at in _ring(14, 17.5, 21.0):
		if _in_front(at) or absf(at.x) < 13.5 and at.z < -11.0:
			continue
		anchors.append(_shophouse(at, n, keys))
		n += 1
	for at in _ring(20, 30.0, 34.0):
		if not _in_front(at):
			_shophouse(at, n, keys)
			n += 1
	# Lantern strings from house to house, and across to the gateway.
	var rope := _toon("ls_rope", Color("3a2a22"), 0.0)
	anchors.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2(a.z, a.x) < atan2(b.z, b.x))
	for k in anchors.size():
		var a: Vector3 = anchors[k]
		var b: Vector3 = anchors[(k + 1) % anchors.size()]
		if a.distance_to(b) > 16.0:
			continue
		var pts := _catenary(a, b, 1.2, 10)
		_put(rope, _tube(pts, 0.03, 4), Vector3.ZERO)
		for i in range(1, 10, 2):
			_lantern(pts[i] + Vector3(0, -0.45, 0), 0.8, lamp, gold)
	# The dragon dance, winding across behind the table on its poles.
	var body := [red, gold]
	var spine := _toon("ls_spine", Color("2fb86a"), 0.03)
	var pole := _toon("ls_pole", Color("6a4a2a"), 0.03)
	var segs := 16
	var path: Array = []
	for i in segs:
		var t := i / float(segs - 1)
		path.append(Vector3(-10.5 + 19.5 * t, GROUND_Y + 2.7 + 1.1 * sin(t * TAU * 1.3), -17.0 + 2.2 * sin(t * TAU * 0.8)))
	for i in segs - 1:
		var p: Vector3 = path[i]
		var size := lerpf(0.45, 0.8, minf(1.0, i / 4.0))
		_put(body[i % 2], _sphere(size), p, 0.0, Vector3(1.15, 1.0, 1.0))
		_put(spine, _cyl(0.0, 0.16, 0.5 * size + 0.1, 4), p + Vector3(0, size * 0.95, 0))
		if i % 3 == 1:
			_put(pole, _cyl(0.05, 0.05, p.y - GROUND_Y, 5), Vector3(p.x, (p.y + GROUND_Y) * 0.5, p.z))
	_put(gold, _cyl(0.0, 0.4, 1.2, 5), (path[0] as Vector3) + Vector3(-0.8, 0.1, 0), 0.0, Vector3.ONE, Vector3(0, 0, PI / 2.0 + 0.3))
	var head: Vector3 = path[segs - 1] + Vector3(0.4, 0.4, 0)
	var face := Vector3(1, 0, 0.35).normalized()
	var side := Vector3(-face.z, 0, face.x)
	_put(red, _sphere(1.15), head)
	_put(gold, _box(Vector3(1.3, 0.6, 1.0)), head + face * 1.0 + Vector3(0, -0.15, 0), atan2(face.x, face.z))
	_put(red, _box(Vector3(1.2, 0.25, 0.9)), head + face * 0.95 + Vector3(0, -0.7, 0), atan2(face.x, face.z), Vector3.ONE, Vector3(0.25, 0, 0))
	for sd: float in [-1.0, 1.0]:
		_put(_toon("ls_eye", Color("fffaf0"), 0.03), _sphere(0.28), head + face * 0.75 + side * sd * 0.45 + Vector3(0, 0.45, 0))
		_put(dark, _sphere(0.14), head + face * 0.98 + side * sd * 0.45 + Vector3(0, 0.45, 0))
		_put_along(gold, _cyl(0.0, 0.14, 1.1, 5), head + side * sd * 0.5 + Vector3(0, 1.3, 0) - face * 0.3, (side * sd - face * 0.6).normalized(), 0.6)
		_put(gold, _tube([head + face * 1.5 + side * sd * 0.35, head + face * 2.1 + side * sd * 0.9 + Vector3(0, 0.2, 0), head + face * 2.3 + side * sd * 1.4 + Vector3(0, -0.4, 0)], 0.05, 4, 0.4), Vector3.ZERO)
		for k in 3:
			_put(spine, _cyl(0.0, 0.22, 0.9, 4), head - face * 0.7 + side * sd * (0.5 + k * 0.25) + Vector3(0, 0.6 - k * 0.3, 0), 0.0, Vector3.ONE, Vector3(0, 0, -sd * (0.8 + k * 0.2)))
	_put(pole, _cyl(0.05, 0.05, head.y - GROUND_Y, 5), Vector3(head.x, (head.y + GROUND_Y) * 0.5, head.z))
	# Potted mandarin trees by the table, and the moon rising.
	var pot := _toon("ls_pot", Color("b8281e"), 0.04)
	var bush := _toon("ls_bush", Color("2f7a3a"), 0.05)
	var fruit := _toon("ls_mandarin", Color("ff8a1a"), 0.02)
	for at in _arc_ring(6, 9.0, 12.0, 0.0, TAU):
		if _in_front(at):
			continue
		_put(pot, _lathe(PackedVector2Array([Vector2(0.35, 0.0), Vector2(0.48, 0.5), Vector2(0.52, 0.6), Vector2(0.0, 0.6)]), 10), at + Vector3(0, GROUND_Y, 0))
		_put(bush, _sphere(0.7), at + Vector3(0, GROUND_Y + 1.25, 0))
		for k in 7:
			var a := TAU * k / 7.0
			_put(fruit, _sphere(0.11), at + Vector3(cos(a) * 0.6, GROUND_Y + 1.15 + (k % 3) * 0.25, sin(a) * 0.6))
	_put(_glow("ls_moon", Color("fff0d0"), 1.3), _sphere(6.0), Vector3(-30.0, 26.0, -70.0))


# --- Rose Garden ---------------------------------------------------------------------------------

func _decor_rose_garden() -> void:
	# A garden in bloom at sunset: heart-shaped topiaries, rose bushes and arches, hedges, a white
	# gazebo, a fountain, two swans on a pond and heart balloons floating overhead.
	var hedge := _toon("rg_hedge", Color("3f9a4a"), 0.06)
	var hedge_top := _toon("rg_hedge_top", Color("5ab85a"), 0.04)
	var roses := [_toon("rg_rose_red", Color("e8243e"), 0.03), _toon("rg_rose_pink", Color("ff7aa8"), 0.03), _toon("rg_rose_white", Color("fff4f0"), 0.03)]
	var white := _toon("rg_white", Color("fff8f4"), 0.05)
	var pink := _toon("rg_pink", Color("ffb8cc"), 0.04)
	var pot := _toon("rg_pot", Color("d8744a"), 0.04)
	var heart := _heart_poly(1.0)
	# Heart topiaries in pots round the table.
	for at in _arc_ring(7, 9.5, 12.0, 0.0, TAU):
		if _in_front(at):
			continue
		var yaw := atan2(-at.x, -at.z)
		_put(pot, _lathe(PackedVector2Array([Vector2(0.35, 0.0), Vector2(0.5, 0.55), Vector2(0.55, 0.62), Vector2(0.0, 0.62)]), 10), at + Vector3(0, GROUND_Y, 0))
		_put(_toon("rg_stem", Color("6a4a2a"), 0.03), _cyl(0.06, 0.08, 0.7, 5), at + Vector3(0, GROUND_Y + 0.95, 0))
		_put(hedge, _slab(heart, 0.7, 0.18), at + Vector3(0, GROUND_Y + 1.85, 0), yaw, Vector3(1.6, 1.6, 1.0))
		for k in 5:
			var p := heart[k * 8] * 1.6 * 0.8
			_put(roses[k % 3], _sphere(0.13), at + Vector3(0, GROUND_Y + 1.85, 0) + Vector3(cos(yaw), 0, -sin(yaw)) * p.x + Vector3(0, p.y, 0) + Vector3(sin(yaw), 0, cos(yaw)) * 0.38)
	# Rose bushes.
	var leaf := _toon("rg_bush", Color("4a9a3e"), 0.05)
	for at in _arc_ring(12, 12.5, 15.0, 0.0, TAU):
		if _in_front(at):
			continue
		_put(leaf, _sphere(0.8), at + Vector3(0, GROUND_Y + 0.6, 0), 0.0, Vector3(1.2, 0.9, 1.2))
		for k in 6:
			var a := TAU * k / 6.0 + _rng.randf()
			_put(roses[(k + int(at.x)) % 3], _sphere(0.17), at + Vector3(cos(a) * 0.7, GROUND_Y + 0.75 + (k % 2) * 0.35, sin(a) * 0.7))
	# Hedge rings with openings, and rose arches over the paths.
	var flowers := [roses[0], roses[1], roses[2], _toon("rg_flower_y", Color("ffd83a"), 0.02), _toon("rg_flower_l", Color("c89aff"), 0.02)]
	var ball := _toon("rg_topiary", Color("4aa848"), 0.05)
	for ring: Array in [[18.5, 25], [23.0, 30]]:
		var r: float = ring[0]
		var segs: int = ring[1]
		for k in segs:
			var a := TAU * (k + 0.5) / segs
			var at := Vector3(cos(a), 0, sin(a)) * r
			if _in_front(at):
				continue
			if k % 5 == 0:
				for side: float in [-1.0, 1.0]:
					var post := Vector3(cos(a + side * PI / segs), 0, sin(a + side * PI / segs)) * r
					_put(ball, _sphere(0.6), post + Vector3(0, GROUND_Y + 1.6, 0))
				continue
			var len := TAU * r / segs + 0.05
			_put(hedge, _box(Vector3(len, 1.0, 0.9)), at + Vector3(0, GROUND_Y + 0.5, 0), -a + PI / 2.0)
			_put(hedge_top, _box(Vector3(len, 0.12, 0.92)), at + Vector3(0, GROUND_Y + 1.02, 0), -a + PI / 2.0)
			if r < 20.0:
				for i in 4:
					var fa := a + (i - 1.5) * (len / r) * 0.22
					var bed := Vector3(cos(fa), 0, sin(fa)) * (r - 1.0)
					_put(flowers[(k + i) % flowers.size()], _sphere(0.2), bed + Vector3(0, GROUND_Y + 0.2, 0), 0.0, Vector3(1.0, 0.8, 1.0))
					_put(flowers[(k + i + 2) % flowers.size()], _sphere(0.17), bed + Vector3(cos(fa), 0, sin(fa)) * -0.45 + Vector3(0, GROUND_Y + 0.17, 0))
	for k in 5:
		var a := TAU * (k * 5 + 0.5) / 25.0
		var at := Vector3(cos(a), 0, sin(a)) * 18.5
		if _in_front(at):
			continue
		var arc: Array = []
		var across := Vector3(-sin(a), 0, cos(a))
		for i in 13:
			var t := PI * i / 12.0
			arc.append(at + across * cos(t) * 1.4 + Vector3(0, GROUND_Y + 1.6 + sin(t) * 1.6, 0))
		_put(white, _tube(arc, 0.1, 5), Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			_put(white, _cyl(0.1, 0.1, 1.6, 5), at + across * side * 1.4 + Vector3(0, GROUND_Y + 0.8, 0))
		for i in 11:
			_put(roses[i % 3], _sphere(0.2), (arc[i + 1] as Vector3) + Vector3(0, 0.08, 0))
			_put(leaf, _sphere(0.16), (arc[i + 1] as Vector3) + Vector3(0, -0.1, 0.12))
	# The gazebo.
	var gz := Vector3(0, 0, -29.0)
	_put(white, _frustum8(4.0, 3.7, 0.8), gz + Vector3(0, GROUND_Y + 0.4, 0))
	for k in 8:
		var a := TAU * k / 8.0
		_put(white, _cyl(0.16, 0.18, 3.4, 8), gz + Vector3(cos(a) * 3.2, GROUND_Y + 2.5, sin(a) * 3.2))
		var b := TAU * (k + 0.5) / 8.0
		if k != 1:
			_put(white, _box(Vector3(0.1, 0.6, 2.3)), gz + Vector3(cos(b) * 3.05, GROUND_Y + 1.2, sin(b) * 3.05), b)
	_put(pink, _torus(3.3, 3.75, 24), gz + Vector3(0, GROUND_Y + 4.2, 0))
	_put(white, _lathe(PackedVector2Array([Vector2(4.2, 0.0), Vector2(3.8, 0.5), Vector2(2.6, 1.6), Vector2(1.2, 2.5), Vector2(0.0, 2.8)]), 16), gz + Vector3(0, GROUND_Y + 4.3, 0))
	_put(roses[0], _slab(heart, 0.3, 0.06), gz + Vector3(0, GROUND_Y + 7.6, 0), 0.0, Vector3(0.9, 0.9, 1.0))
	# The fountain.
	var fn := Vector3(7.0, 0, -13.5)
	var water := _glow("rg_water", Color("bfe8ff"), 1.0)
	_put(white, _lathe(PackedVector2Array([Vector2(2.6, 0.0), Vector2(2.7, 0.6), Vector2(2.4, 0.7), Vector2(0.0, 0.7)]), 18), fn + Vector3(0, GROUND_Y, 0))
	_put(water, _cyl(2.3, 2.3, 0.08, 18), fn + Vector3(0, GROUND_Y + 0.68, 0))
	_put(white, _cyl(0.25, 0.35, 1.6, 8), fn + Vector3(0, GROUND_Y + 1.4, 0))
	_put(white, _lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(1.2, 0.3), Vector2(1.25, 0.45), Vector2(0.0, 0.45)]), 14), fn + Vector3(0, GROUND_Y + 2.2, 0))
	_put(water, _cyl(1.1, 1.1, 0.06, 14), fn + Vector3(0, GROUND_Y + 2.62, 0))
	_put(water, _cyl(0.06, 0.1, 1.3, 6), fn + Vector3(0, GROUND_Y + 3.3, 0))
	_put(pink, _slab(heart, 0.25, 0.05), fn + Vector3(0, GROUND_Y + 4.2, 0), atan2(-fn.x, -fn.z), Vector3(0.7, 0.7, 1.0))
	# Two swans on a pond, necks making a heart.
	var pond := Vector3(-6.8, 0, -14.0)
	_put(_toon("rg_pond", Color("7fc8e8"), 0.04), _cyl(2.6, 2.6, 0.06, 24), pond + Vector3(0, GROUND_Y + 0.02, 0))
	_put(_toon("rg_pond_edge", Color("d8d0c4"), 0.04), _torus(2.5, 2.9, 28), pond + Vector3(0, GROUND_Y + 0.06, 0), 0.0, Vector3(1.0, 0.6, 1.0))
	var swan := _toon("rg_swan", Color("fffcf8"), 0.04)
	var beak := _toon("rg_beak", Color("ff8a2a"), 0.02)
	for side: float in [-1.0, 1.0]:
		var at := pond + Vector3(side * 0.9, GROUND_Y + 0.3, 0)
		_put(swan, _sphere(0.55), at, 0.0, Vector3(1.0, 0.65, 1.4))
		_put(swan, _cyl(0.0, 0.3, 0.6, 5), at + Vector3(side * 0.1, 0.25, -0.65), 0.0, Vector3.ONE, Vector3(-0.8, 0, 0))
		var neck := [at + Vector3(-side * 0.15, 0.2, 0.4), at + Vector3(side * 0.05, 0.9, 0.55), at + Vector3(-side * 0.25, 1.35, 0.45), at + Vector3(-side * 0.6, 1.15, 0.5)]
		_put(swan, _tube(neck, 0.12, 6, 0.75), Vector3.ZERO)
		_put(swan, _sphere(0.17), neck[3])
		_put(beak, _cyl(0.0, 0.07, 0.25, 5), (neck[3] as Vector3) + Vector3(-side * 0.18, -0.08, 0), 0.0, Vector3.ONE, Vector3(0, 0, side * 1.9))
	# Heart balloons floating overhead on long strings, and lamp posts.
	var string := _toon("rg_string", Color("fff4f4"), 0.0)
	var balloons := [roses[0], roses[1], _toon("rg_balloon_lilac", Color("c89aff"), 0.03)]
	for at in _ring(11, 18.0, 32.0):
		if _in_front(at):
			continue
		var top := at + Vector3(0, _rng.randf_range(8.0, 14.0), 0)
		_put(balloons[_rng.randi() % balloons.size()], _slab(heart, 0.5, 0.15), top, atan2(-at.x, -at.z), Vector3.ONE * _rng.randf_range(1.0, 1.5))
		_put(string, _tube([top + Vector3(0, -0.9, 0), top + Vector3(0.3, -4.0, 0.2), at + Vector3(0, GROUND_Y + 1.0, 0)], 0.02, 3), Vector3.ZERO)
	var lamp := _glow("rg_lamp", Color("fff0c8"), 1.8)
	for at in _arc_ring(6, 13.5, 14.0, 0.0, TAU):
		if _in_front(at):
			continue
		_put(white, _cyl(0.07, 0.09, 2.6, 6), at + Vector3(0, GROUND_Y + 1.3, 0))
		_put(lamp, _sphere(0.24), at + Vector3(0, GROUND_Y + 2.75, 0))
	_put(_glow("rg_sun", Color("ffb09a"), 1.3), _sphere(7.0), Vector3(-34.0, 9.0, -70.0))


# --- Midnight Rooftop ----------------------------------------------------------------------------

## A cylinder from a to b (struts, rays, poles at any angle).
func _strut(key: String, a: Vector3, b: Vector3, radius: float, sides := 5, tip := 1.0) -> void:
	var up := b - a
	var len := up.length()
	if len < 0.001:
		return
	var y := up / len
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	_append(key, _cyl(radius * tip, radius, len, sides), Transform3D(Basis(x, y, z), (a + b) * 0.5))


## A firework burst frozen in the sky: streaks flying out with a spark at each tip and an inner ring.
func _burst(centre: Vector3, size: float, streak: String, spark: String) -> void:
	for k in 22:
		var a := TAU * k / 22.0
		var tilt := (k % 3 - 1) * 0.35
		var dir := Vector3(cos(a) * cos(tilt), sin(a) * cos(tilt), sin(tilt)).normalized()
		_strut(streak, centre + dir * size * 0.3, centre + dir * size, 0.07 * size / 4.0, 4, 0.3)
		_put(spark, _bead(0.22 * size / 4.0), centre + dir * size * 1.05)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		_put(spark, _bead(0.14 * size / 4.0), centre + Vector3(cos(a), sin(a), 0) * size * 0.5)


func _decor_midnight_rooftop() -> void:
	# A rooftop party at the stroke of midnight: string lights along the parapet, balloons, a water
	# tank and vents, a city of lit windows all round, a clock tower showing twelve and fireworks
	# bursting over the skyline.
	# The roof itself (there is no ground: the city drops away below), tiled and strewn with confetti.
	_put(_toon("mr_roof", Color("4e4c5a"), 0.0), _cyl(16.6, 16.6, 1.2, 48), Vector3(0, GROUND_Y - 0.6, 0))
	var grout := _toon("mr_grout", Color("3a3846"), 0.0)
	for k in 21:
		var c := -15.0 + k * 1.5
		var half := sqrt(maxf(16.2 * 16.2 - c * c, 0.0))
		_put(grout, _box(Vector3(half * 2.0, 0.012, 0.05)), Vector3(0, GROUND_Y + 0.006, c))
		_put(grout, _box(Vector3(0.05, 0.012, half * 2.0)), Vector3(c, GROUND_Y + 0.006, 0))
	var bits := [_toon("mr_bit_gold", Color("ffcf3f"), 0.0), _toon("mr_bit_pink", Color("ff6ab8"), 0.0), _toon("mr_bit_white", Color("f4f4f8"), 0.0),
		_toon("mr_bit_cyan", Color("5ae0ff"), 0.0)]
	for k in 160:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf_range(7.4 * 7.4, 14.6 * 14.6))
		_put(bits[k % bits.size()], _box(Vector3(0.14, 0.012, 0.08)), Vector3(cos(a) * r, GROUND_Y + 0.01, sin(a) * r), _rng.randf() * TAU)
	var parapet := _toon("mr_parapet", Color("5a5868"), 0.05)
	var coping := _toon("mr_coping", Color("8a8898"), 0.04)
	var posts: Array = []
	for k in 36:
		var a := TAU * (k + 0.5) / 36.0
		var at := Vector3(cos(a), 0, sin(a)) * 15.0
		_put(parapet, _box(Vector3(2.65, 0.9, 0.45)), at + Vector3(0, GROUND_Y + 0.45, 0), -a + PI / 2.0)
		_put(coping, _box(Vector3(2.65, 0.12, 0.6)), at + Vector3(0, GROUND_Y + 0.95, 0), -a + PI / 2.0)
		if k % 3 == 0 and not _in_front(at):
			posts.append(at)
	var pole := _toon("mr_light_pole", Color("2a2a36"), 0.03)
	var bulbs := [_glow("mr_bulb_warm", Color("ffe0a0"), 2.0), _glow("mr_bulb_pink", Color("ff7ac8"), 2.0), _glow("mr_bulb_cyan", Color("7ae8ff"), 2.0),
		_glow("mr_bulb_gold", Color("ffc83a"), 2.0)]
	var wire := _toon("mr_wire", Color("1d1d28"), 0.0)
	for k in posts.size():
		var a: Vector3 = posts[k]
		_put(pole, _cyl(0.05, 0.06, 2.6, 5), a + Vector3(0, GROUND_Y + 2.2, 0))
		var b: Vector3 = posts[(k + 1) % posts.size()]
		if a.distance_to(b) > 9.0:
			continue
		var pts := _catenary(a + Vector3(0, GROUND_Y + 3.4, 0), b + Vector3(0, GROUND_Y + 3.4, 0), 0.6, 12)
		_put(wire, _tube(pts, 0.02, 3), Vector3.ZERO)
		for i in range(1, 12):
			_put(bulbs[(i + k) % bulbs.size()], _bead(0.1), (pts[i] as Vector3) + Vector3(0, -0.12, 0))
	# Roof furniture: a water tank on legs, vents and balloon bunches.
	var steel := _toon("mr_steel", Color("9a9aa8"), 0.05)
	var tank := Vector3(-9.0, 0, -12.2)
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		_put(steel, _cyl(0.07, 0.07, 1.6, 5), tank + Vector3(cos(a) * 0.9, GROUND_Y + 0.8, sin(a) * 0.9))
	_put(_toon("mr_tank", Color("7a6a5a"), 0.05), _cyl(1.2, 1.2, 2.0, 14), tank + Vector3(0, GROUND_Y + 2.6, 0))
	_put(steel, _cyl(0.0, 1.25, 0.5, 14), tank + Vector3(0, GROUND_Y + 3.85, 0))
	for at: Vector3 in [Vector3(9.5, 0, -11.5), Vector3(-3.0, 0, -12.0)]:
		_put(steel, _box(Vector3(1.4, 0.9, 1.0)), at + Vector3(0, GROUND_Y + 0.45, 0))
		_put(_toon("mr_fan", Color("3a3a48"), 0.0), _cyl(0.38, 0.38, 0.05, 12), at + Vector3(0, GROUND_Y + 0.92, 0))
	var string := _toon("mr_string", Color("f4f4f8"), 0.0)
	var party := [_toon("mr_balloon_gold", Color("ffcf3f"), 0.03), _toon("mr_balloon_silver", Color("d8dce8"), 0.03), _toon("mr_balloon_pink", Color("ff6ab8"), 0.03),
		_toon("mr_balloon_blue", Color("4a8aff"), 0.03)]
	for at in _arc_ring(5, 13.0, 13.8, 0.0, TAU):
		if _in_front(at):
			continue
		for k in 5:
			var top := at + Vector3(cos(k * 1.3) * 0.45, GROUND_Y + 2.4 + (k % 2) * 0.5, sin(k * 1.3) * 0.45)
			_put(party[k % party.size()], _sphere(0.36), top, 0.0, Vector3(1.0, 1.18, 1.0))
			_put(string, _tube([top + Vector3(0, -0.42, 0), at + Vector3(0, GROUND_Y + 0.9, 0)], 0.015, 3), Vector3.ZERO)
	# The city all round, lit up: near blocks fall away below the roof, towers rise further off.
	var towers := [_toon("mr_tower_a", Color("3a3a58"), 0.06), _toon("mr_tower_b", Color("4a4668"), 0.06), _toon("mr_tower_c", Color("2e3450"), 0.06)]
	var window := _glow("mr_window", Color("ffd890"), 1.5)
	var beacon := _glow("mr_beacon", Color("ff3a3a"), 2.0)
	var neon := [_glow("mr_neon_pink", Color("ff4fd8"), 2.0), _glow("mr_neon_cyan", Color("3ae8ff"), 2.0)]
	var bottom := GROUND_Y - 70.0
	for ring: Array in [[20, 24.0, 38.0, -16.0, 1.0], [26, 44.0, 70.0, -10.0, 9.0], [22, 78.0, 110.0, 2.0, 22.0]]:
		for at in _ring(ring[0], ring[1], ring[2]):
			var top := GROUND_Y + _rng.randf_range(ring[3], ring[4])
			var w := _rng.randf_range(5.0, 9.0)
			var d := _rng.randf_range(5.0, 9.0)
			var yaw := atan2(at.x, at.z)
			var front := Vector3(-sin(yaw), 0, -cos(yaw))
			var across := Vector3(cos(yaw), 0, -sin(yaw))
			_put(towers[_rng.randi() % towers.size()], _box(Vector3(w, top - bottom, d)), at + Vector3(0, (top + bottom) * 0.5, 0), yaw)
			for row in 6:
				for c in 3:
					if _rng.randf() < 0.6:
						_put(window, _box(Vector3(w * 0.18, 0.5, 0.05)), at + front * (d * 0.5 + 0.03) + across * ((c - 1) * w * 0.3) + Vector3(0, top - 1.2 - row * 1.4, 0), yaw)
			if _rng.randf() < 0.45:
				_put(steel, _cyl(0.06, 0.09, 3.5, 4), at + Vector3(0, top + 1.75, 0))
				_put(beacon, _bead(0.25), at + Vector3(0, top + 3.6, 0))
			elif _rng.randf() < 0.5:
				_put(_toon("mr_city_tank", Color("6a5a4a"), 0.05), _cyl(1.0, 1.0, 1.8, 10), at + Vector3(_rng.randf_range(-1.0, 1.0), top + 1.4, 0))
			if _rng.randf() < 0.3:
				_put(neon[_rng.randi() % 2], _box(Vector3(w * 0.7, 0.6, 0.1)), at + front * (d * 0.5 + 0.1) + Vector3(0, top - 0.6, 0), yaw)
	# The clock tower, both hands straight up.
	var clock := Vector3(17.0, 0, -38.0)
	var stone := _toon("mr_clock_stone", Color("6e6880"), 0.07)
	var ch := 9.5  # Height of the clock faces above the roof.
	_put(stone, _box(Vector3(5.0, ch + 67.0, 5.0)), clock + Vector3(0, GROUND_Y + (ch - 3.0 - 70.0) * 0.5, 0))
	_put(stone, _box(Vector3(6.2, 6.0, 6.2)), clock + Vector3(0, GROUND_Y + ch, 0))
	var face := _glow("mr_clock_face", Color("fff4d8"), 1.5)
	var hand := _toon("mr_clock_hand", Color("1d1736"), 0.0)
	for k in 4:
		var a := k * PI / 2.0
		var out := Vector3(sin(a), 0, cos(a))
		var c := clock + out * 3.15 + Vector3(0, GROUND_Y + ch, 0)
		_put(face, _cyl(2.2, 2.2, 0.12, 24), c, a, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		var across := Vector3(cos(a), 0, -sin(a))
		for h in 12:
			var ha := TAU * h / 12.0
			_put(hand, _box(Vector3(0.12, 0.4, 0.06)), c + out * 0.08 + across * sin(ha) * 1.8 + Vector3(0, cos(ha) * 1.8, 0), a, Vector3.ONE, Vector3(0, 0, -ha))
		_put(hand, _box(Vector3(0.24, 1.6, 0.06)), c + out * 0.12 + Vector3(0, 0.8, 0), a)
		_put(hand, _box(Vector3(0.14, 1.05, 0.06)), c + out * 0.16 + Vector3(0, 0.52, 0), a)
	_put(_toon("mr_clock_roof", Color("2a5a4a"), 0.06), _cyl(0.0, 4.8, 6.0, 4), clock + Vector3(0, GROUND_Y + ch + 6.0, 0), PI / 4.0)
	_put(_toon("mr_gold", Color("ffcf3f"), 0.03), _sphere(0.4), clock + Vector3(0, GROUND_Y + ch + 9.2, 0))
	# Fireworks over the skyline.
	var colours := [Color("ff4f9a"), Color("ffcf3f"), Color("4de8ff"), Color("8cff6a"), Color("c87aff"), Color("ff7a3a")]
	var spots := [Vector3(-24.0, 15.0, -64.0), Vector3(-2.0, 19.0, -82.0), Vector3(26.0, 14.0, -70.0), Vector3(-50.0, 13.0, -40.0), Vector3(48.0, 14.0, -46.0),
		Vector3(30.0, 17.0, 62.0), Vector3(-30.0, 19.0, 64.0)]
	for k in spots.size():
		var col: Color = colours[k % colours.size()]
		_burst(spots[k], _rng.randf_range(5.0, 7.5), _glow("mr_fw_%d" % k, col, 2.0), _glow("mr_fw_spark_%d" % k, col.lightened(0.4), 2.4))


# --- Command Camp --------------------------------------------------------------------------------

## A ridge tent facing the table: a canvas prism with a darker door, guy ropes and pegs.
func _ridge_tent(at: Vector3, w: float, h: float, long: float, canvas: String, door: String, rope: String) -> void:
	var f := Vector3(-at.x, 0, -at.z).normalized()
	var s := Vector3(f.z, 0, -f.x)
	var yaw := atan2(f.x, f.z)
	_put(canvas, _slab(PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(0.0, h)]), long, 0.06), at + Vector3(0, GROUND_Y, 0), yaw)
	_put(door, _slab(PackedVector2Array([Vector2(-w * 0.22, 0.0), Vector2(w * 0.22, 0.0), Vector2(0.0, h * 0.62)]), 0.06, 0.01), at + f * (long * 0.5 + 0.02) + Vector3(0, GROUND_Y, 0), yaw)
	for z: float in [-0.5, 0.5]:
		for x: float in [-1.0, 1.0]:
			var top := at + f * z * long * 0.9 + Vector3(0, GROUND_Y + h * 0.75, 0) + s * x * w * 0.12
			var peg := at + f * z * long * 0.9 + s * x * (w * 0.5 + 0.9) + Vector3(0, GROUND_Y, 0)
			_strut(rope, top, peg, 0.02, 3)


func _decor_command_camp() -> void:
	# A field headquarters: sandbag walls round the table, army tents and a command tent, a
	# watchtower with a searchlight, a flagpole, a radio mast, a jeep and a tank, crates under
	# camouflage netting, oil drums and a barbed-wire fence, hills beyond.
	var bag := _toon("cc_sandbag", Color("c8b080"), 0.05)
	for row in 3:
		var r := 11.8 - row * 0.05
		var n := 64
		for k in n:
			var a := TAU * (k + (0.5 if row % 2 == 1 else 0.0)) / n
			var at := Vector3(cos(a), 0, sin(a)) * r
			if not _off_tables(at, 0.6) or _in_front(at) or (at.z > 0.0 and absf(at.x) < 4.0):
				continue
			_put(bag, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.22 + row * 0.38, 0), -a + PI / 2.0, Vector3(0.62, 0.24, 0.34))
	var canvas := _toon("cc_canvas", Color("6a7a4a"), 0.06)
	var door := _toon("cc_door", Color("3e4a2a"), 0.03)
	var rope := _toon("cc_rope", Color("d8c8a0"), 0.0)
	for at: Vector3 in [Vector3(-17.0, 0, -9.0), Vector3(-12.0, 0, -17.0), Vector3(19.0, 0, 2.0), Vector3(-19.5, 0, 4.0)]:
		_ridge_tent(at, 3.2, 2.0, 3.4, canvas, door, rope)
	_ridge_tent(Vector3(4.0, 0, -21.0), 4.8, 2.8, 5.6, canvas, door, rope)
	# The watchtower.
	var wood := _toon("cc_wood", Color("8a6a3e"), 0.05)
	var tower := Vector3(-22.0, 0, -15.0)
	var legs: Array = []
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		var foot := tower + Vector3(cos(a) * 1.7, GROUND_Y, sin(a) * 1.7)
		var head := tower + Vector3(cos(a) * 1.15, GROUND_Y + 6.2, sin(a) * 1.15)
		_strut(wood, foot, head, 0.14, 6)
		legs.append([foot, head])
	for k in 4:
		var a: Array = legs[k]
		var b: Array = legs[(k + 1) % 4]
		_strut(wood, a[0], (b[1] as Vector3).lerp(b[0], 0.45), 0.06, 4)
		_strut(wood, b[0], (a[1] as Vector3).lerp(a[0], 0.45), 0.06, 4)
	_put(wood, _box(Vector3(3.4, 0.22, 3.4)), tower + Vector3(0, GROUND_Y + 6.3, 0))
	for k in 4:
		var a := k * PI / 2.0
		_put(wood, _box(Vector3(3.4, 0.9, 0.12)), tower + Vector3(sin(a), 0, cos(a)) * 1.65 + Vector3(0, GROUND_Y + 6.85, 0), a)
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		_put(wood, _cyl(0.07, 0.07, 1.9, 5), tower + Vector3(cos(a) * 1.55, GROUND_Y + 7.4, sin(a) * 1.55))
	_put(canvas, _cyl(0.0, 2.6, 1.3, 4), tower + Vector3(0, GROUND_Y + 8.9, 0), PI / 4.0)
	var steel := _toon("cc_steel", Color("4a5048"), 0.04)
	_put(steel, _cyl(0.32, 0.4, 0.55, 10), tower + Vector3(0.5, GROUND_Y + 7.1, 0.6), 0.0, Vector3.ONE, Vector3(0.9, 0, 0))
	_put(_glow("cc_lamp", Color("fff6c8"), 1.8), _cyl(0.3, 0.3, 0.06, 10), tower + Vector3(0.5, GROUND_Y + 7.25, 0.88), 0.0, Vector3.ONE, Vector3(0.9, 0, 0))
	# The flagpole and its flag.
	var flag_at := Vector3(13.0, 0, -18.0)
	_put(_toon("cc_pole", Color("d8dce0"), 0.04), _cyl(0.08, 0.12, 9.0, 8), flag_at + Vector3(0, GROUND_Y + 4.5, 0))
	_put(_toon("cc_gold", Color("ffcf3f"), 0.03), _sphere(0.22), flag_at + Vector3(0, GROUND_Y + 9.1, 0))
	_put(_toon("cc_flag", Color("3f6a3a"), 0.03), _box(Vector3(2.6, 1.6, 0.05)), flag_at + Vector3(1.35, GROUND_Y + 8.0, 0))
	_put(_toon("cc_star", Color("ffcf3f"), 0.0), _slab(_star_poly(5, 0.5, 0.2), 0.08), flag_at + Vector3(1.35, GROUND_Y + 8.0, 0.03))
	_put(steel, _cyl(0.5, 0.6, 0.4, 10), flag_at + Vector3(0, GROUND_Y + 0.2, 0))
	# The radio mast with a dish, and its hut.
	var mast := Vector3(21.0, 0, -9.0)
	for k in 3:
		var a := TAU * k / 3.0
		_strut(steel, mast + Vector3(cos(a) * 0.5, GROUND_Y, sin(a) * 0.5), mast + Vector3(0, GROUND_Y + 12.0, 0), 0.06, 4)
	for y: float in [3.0, 6.0, 9.0]:
		_put(steel, _torus(0.3, 0.38, 8), mast + Vector3(0, GROUND_Y + y, 0))
	_put(_toon("cc_dish", Color("d8dcd8"), 0.04), _lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.6, 0.12), Vector2(1.1, 0.4), Vector2(1.2, 0.5)]), 14),
		mast + Vector3(-0.6, GROUND_Y + 7.0, 0.3), 0.0, Vector3.ONE, Vector3(-1.1, 0, 0.4))
	_put(_glow("cc_beacon", Color("ff3a3a"), 2.0), _sphere(0.18), mast + Vector3(0, GROUND_Y + 12.2, 0))
	_put(canvas, _box(Vector3(2.6, 2.0, 2.2)), mast + Vector3(-2.2, GROUND_Y + 1.0, 2.0))
	_put(steel, _box(Vector3(2.9, 0.15, 2.5)), mast + Vector3(-2.2, GROUND_Y + 2.05, 2.0))
	# A jeep and a tank.
	var olive := _toon("cc_olive", Color("5a6a3a"), 0.05)
	var tyre := _toon("cc_tyre", Color("1d1d20"), 0.04)
	var jeep := Vector3(-15.0, 0, 9.5)
	var jf := Vector3(0.6, 0, -0.8).normalized()
	var js := Vector3(jf.z, 0, -jf.x)
	var jyaw := atan2(jf.x, jf.z)
	_put(olive, _box(Vector3(1.7, 0.8, 3.4)), _at(jeep, jf, js, Vector3(0, 0.95, 0)), jyaw)
	_put(olive, _box(Vector3(1.6, 0.5, 1.2)), _at(jeep, jf, js, Vector3(0, 1.25, 1.1)), jyaw)
	_put(steel, _box(Vector3(1.6, 0.7, 0.08)), _at(jeep, jf, js, Vector3(0, 1.75, 0.5)), jyaw, Vector3.ONE, Vector3(-0.3, 0, 0))
	_put(_toon("cc_jeep_star", Color("f4f0e0"), 0.0), _slab(_star_poly(5, 0.3, 0.12), 0.04), _at(jeep, jf, js, Vector3(0, 1.51, 1.1)), jyaw, Vector3.ONE, Vector3(-PI / 2.0, 0, 0))
	for z: float in [-1.1, 1.1]:
		for x: float in [-0.85, 0.85]:
			_put(tyre, _cyl(0.42, 0.42, 0.32, 12), _at(jeep, jf, js, Vector3(x, 0.42, z)), jyaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	_put(tyre, _cyl(0.38, 0.38, 0.28, 12), _at(jeep, jf, js, Vector3(0, 1.0, -1.85)), jyaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var tank := Vector3(16.0, 0, 11.0)
	var tf := Vector3(-0.7, 0, -0.7).normalized()
	var ts := Vector3(tf.z, 0, -tf.x)
	var tyaw := atan2(tf.x, tf.z)
	for x: float in [-1.15, 1.15]:
		_put(tyre, _capsule(0.5, 4.2), _at(tank, tf, ts, Vector3(x, 0.5, 0)), tyaw, Vector3(0.9, 1.0, 1.0), Vector3(PI / 2.0, 0, 0))
		for k in 5:
			_put(steel, _cyl(0.28, 0.28, 0.5, 10), _at(tank, tf, ts, Vector3(x, 0.45, -1.4 + k * 0.7)), tyaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	_put(olive, _box(Vector3(2.3, 0.8, 3.8)), _at(tank, tf, ts, Vector3(0, 1.1, 0)), tyaw)
	_put(olive, _cyl(0.9, 1.05, 0.7, 10), _at(tank, tf, ts, Vector3(0, 1.85, -0.2)), tyaw)
	_put(olive, _cyl(0.12, 0.14, 2.6, 8), _at(tank, tf, ts, Vector3(0, 1.9, 1.3)), tyaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	_put(_toon("cc_tank_star", Color("f4f0e0"), 0.0), _slab(_star_poly(5, 0.32, 0.13), 0.04), _at(tank, tf, ts, Vector3(0, 2.21, -0.2)), tyaw, Vector3.ONE, Vector3(-PI / 2.0, 0, 0))
	# Crates under camouflage netting, oil drums, and a map table by the board.
	var crate := _toon("cc_crate", Color("9a7a48"), 0.05)
	var net_at := Vector3(-23.0, 0, 3.0)
	for k in 5:
		_put(crate, _box(Vector3(1.2, 1.0, 1.2)), net_at + Vector3((k % 3) * 1.3 - 1.3, GROUND_Y + 0.5 + floorf(k / 3.0) * 1.0, (k % 2) * 0.4))
	_put(olive, _lathe(PackedVector2Array([Vector2(3.6, 0.0), Vector2(3.2, 0.9), Vector2(2.2, 1.9), Vector2(0.0, 2.4)]), 12), net_at + Vector3(0, GROUND_Y, 0))
	var spots := _toon("cc_camo_spot", Color("3e4a26"), 0.0)
	for k in 9:
		var a := TAU * k / 9.0
		_put(spots, _sphere(0.6), net_at + Vector3(cos(a) * 2.1, GROUND_Y + 1.5 + (k % 2) * 0.4, sin(a) * 2.1), a, Vector3(1.4, 0.3, 0.9))
	var drums := [_toon("cc_drum_a", Color("4a5a3a"), 0.04), _toon("cc_drum_b", Color("8a3a2a"), 0.04)]
	for at in _arc_ring(6, 13.0, 16.0, 0.0, TAU):
		if _in_front(at):
			continue
		for k in 3:
			_put(drums[k % 2], _cyl(0.38, 0.38, 1.1, 10), at + Vector3(cos(k * 2.1) * 0.5, GROUND_Y + 0.55, sin(k * 2.1) * 0.5))
	var map_at := Vector3(0.0, 0, -9.6)
	_put(wood, _box(Vector3(2.2, 0.08, 1.2)), map_at + Vector3(0, GROUND_Y + 0.85, 0))
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.5, 0.5]:
			_put(wood, _cyl(0.04, 0.04, 0.85, 4), map_at + Vector3(x, GROUND_Y + 0.42, z))
	_put(_toon("cc_map", Color("e8dcae"), 0.0), _box(Vector3(1.8, 0.02, 1.0)), map_at + Vector3(0, GROUND_Y + 0.9, 0), 0.08)
	_put(_toon("cc_pin", Color("e8342c"), 0.0), _sphere(0.06), map_at + Vector3(0.3, GROUND_Y + 0.95, 0.1))
	_put(steel, _box(Vector3(0.5, 0.35, 0.3)), map_at + Vector3(-0.6, GROUND_Y + 1.08, -0.2))
	# A barbed-wire fence round the camp and hills beyond.
	var wire := _toon("cc_wire", Color("5a5a58"), 0.0)
	for k in 40:
		var a := TAU * k / 40.0
		var at := Vector3(cos(a), 0, sin(a)) * 30.0
		_put(wood, _cyl(0.07, 0.09, 1.6, 5), at + Vector3(0, GROUND_Y + 0.8, 0))
		_put(wire, _torus(0.42, 0.5, 8), at + Vector3(0, GROUND_Y + 0.6, 0) + Vector3(-sin(a), 0, cos(a)) * 2.3, -a, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for k in 40:
		var a := TAU * k / 40.0
		var b := TAU * (k + 1) / 40.0
		_strut(wire, Vector3(cos(a), 0, sin(a)) * 30.0 + Vector3(0, GROUND_Y + 1.3, 0), Vector3(cos(b), 0, sin(b)) * 30.0 + Vector3(0, GROUND_Y + 1.3, 0), 0.025, 3)
	var hill := _toon("cc_hill", Color("7a8a5a"), 0.0)
	for at in _ring(14, 55.0, 75.0):
		var h := _rng.randf_range(8.0, 16.0)
		_put(hill, _lathe(PackedVector2Array([Vector2(h * 1.8, 0), Vector2(h * 1.2, h * 0.45), Vector2(h * 0.5, h * 0.9), Vector2(0, h)]), 12), at + Vector3(0, GROUND_Y, 0))


# --- Toy Room ------------------------------------------------------------------------------------

## A giant alphabet block: a coloured cube with a lighter panel on each face and a raised shape.
func _toy_block(at: Vector3, size: float, yaw: float, body: String, panel: String, emblem: String, shape: int) -> void:
	_put(body, _box(Vector3.ONE * size), at, yaw)
	var marks := [_star_poly(5, 0.32, 0.14), _star_poly(12, 0.3, 0.27), PackedVector2Array([Vector2(0.0, 0.3), Vector2(0.3, -0.22), Vector2(-0.3, -0.22)]),
		_heart_poly(0.62)]
	for k in 4:
		var a := yaw + k * PI / 2.0
		var out := Vector3(sin(a), 0, cos(a))
		_put(panel, _box(Vector3(size * 0.78, size * 0.78, 0.06)), at + out * size * 0.5, a)
		_put(emblem, _slab(marks[(shape + k) % marks.size()], 0.12), at + out * (size * 0.5 + 0.06), a, Vector3.ONE * size)
	_put(panel, _box(Vector3(size * 0.78, 0.06, size * 0.78)), at + Vector3(0, size * 0.5, 0), yaw)


func _decor_toy_room() -> void:
	# The table is a toy on a bedroom floor, standing on a round braided rug: giant alphabet blocks,
	# a stacking-ring toy, a rubber duck, a teddy bear, tin soldiers, crayons, a spinning top and a
	# toy train circling on its track, with striped wallpaper, a shelf of books and a sunny window.
	var walls := _toon("tr_wall", Color("a8d8f0"), 0.0)
	var stripe := _toon("tr_stripe", Color("c8e8f8"), 0.0)
	var white := _toon("tr_white", Color("fbf8f0"), 0.05)
	for k in 4:
		var a := k * PI / 2.0
		var out := Vector3(sin(a), 0, cos(a))
		var across := Vector3(cos(a), 0, -sin(a))
		_put(walls, _box(Vector3(98.0, 46.0, 1.0)), out * 48.5 + Vector3(0, GROUND_Y + 23.0, 0), a)
		_put(white, _box(Vector3(97.0, 1.8, 0.6)), out * 47.8 + Vector3(0, GROUND_Y + 0.9, 0), a)
		for i in 24:
			_put(stripe, _box(Vector3(1.2, 44.0, 0.1)), out * 47.95 + across * (-46.0 + i * 4.0) + Vector3(0, GROUND_Y + 24.0, 0), a)
	# The window, sunny outside, with curtains.
	var win := Vector3(-6.0, 0, -47.8)
	_put(_glow("tr_sky", Color("9ad8ff"), 1.0), _box(Vector3(18.0, 14.0, 0.2)), win + Vector3(0, GROUND_Y + 16.0, 0))
	var cloud := _toon("tr_cloud", Color("ffffff"), 0.0)
	for k in 3:
		_put(cloud, _sphere(1.6 + k * 0.3), win + Vector3(-5.0 + k * 4.5, GROUND_Y + 19.0 - k, 0.4), 0.0, Vector3(1.8, 0.9, 0.2))
	_put(_glow("tr_sun", Color("fff0a0"), 1.6), _cyl(1.8, 1.8, 0.2, 16), win + Vector3(5.0, GROUND_Y + 20.0, 0.35), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for x: float in [-9.2, 0.0, 9.2]:
		_put(white, _box(Vector3(0.6, 14.8, 0.6)), win + Vector3(x, GROUND_Y + 16.0, 0.4))
	for y: float in [9.0, 16.0, 23.0]:
		_put(white, _box(Vector3(19.0, 0.6, 0.6)), win + Vector3(0, GROUND_Y + y, 0.4))
	var curtain := _toon("tr_curtain", Color("e8505a"), 0.05)
	for side: float in [-1.0, 1.0]:
		for k in 4:
			_put(curtain, _cyl(0.7, 0.9, 17.0, 8), win + Vector3(side * (10.6 + k * 1.1), GROUND_Y + 15.5, 1.2))
	# A shelf of books on the left wall and a door on the right.
	var shelf := Vector3(-47.4, 0, -10.0)
	_put(white, _box(Vector3(1.6, 0.5, 18.0)), shelf + Vector3(0.5, GROUND_Y + 12.0, 0))
	var books := [_toon("tr_book_r", Color("e8342c"), 0.04), _toon("tr_book_b", Color("2f6bd8"), 0.04), _toon("tr_book_y", Color("ffcf3f"), 0.04),
		_toon("tr_book_g", Color("27a86a"), 0.04), _toon("tr_book_p", Color("8a4ad6"), 0.04)]
	for k in 14:
		var h := _rng.randf_range(2.2, 3.2)
		_put(books[k % books.size()], _box(Vector3(1.3, h, 0.9)), shelf + Vector3(0.6, GROUND_Y + 12.25 + h * 0.5, -7.5 + k * 1.1))
	_put(_toon("tr_door", Color("c8843a"), 0.05), _box(Vector3(0.3, 22.0, 10.0)), Vector3(47.7, GROUND_Y + 11.0, 12.0))
	_put(_toon("tr_knob", Color("ffcf3f"), 0.03), _sphere(0.5), Vector3(47.3, GROUND_Y + 10.0, 8.5))
	# The toy train circling on its track (kept flat so it never fences off the table).
	var rail := _toon("tr_rail", Color("b8c0c8"), 0.0)
	var tie := _toon("tr_tie", Color("8a5a2a"), 0.0)
	_put(rail, _annulus(13.15, 13.3, GROUND_Y + 0.035, 96), Vector3.ZERO)
	_put(rail, _annulus(14.0, 14.15, GROUND_Y + 0.035, 96), Vector3.ZERO)
	for k in 72:
		var a := TAU * k / 72.0
		_put(tie, _box(Vector3(0.3, 0.025, 1.4)), Vector3(cos(a), 0, sin(a)) * 13.65 + Vector3(0, GROUND_Y + 0.015, 0), PI / 2.0 - a)
	var red := _toon("tr_red", Color("e8342c"), 0.05)
	var blue := _toon("tr_blue", Color("2f6bd8"), 0.05)
	var yellow := _toon("tr_yellow", Color("ffcf3f"), 0.05)
	var green := _toon("tr_green", Color("27a86a"), 0.05)
	var dark := _toon("tr_dark", Color("2a2a36"), 0.04)
	var cars := [-1.75, -1.42, -1.12]
	for n in cars.size():
		var a: float = cars[n]
		var at := Vector3(cos(a), 0, sin(a)) * 13.65
		var f := Vector3(-sin(a), 0, cos(a))
		var s := Vector3(cos(a), 0, sin(a))
		var yaw := atan2(f.x, f.z)
		for z: float in [-0.7, 0.7]:
			for x: float in [-0.6, 0.6]:
				_put(dark, _cyl(0.38, 0.38, 0.2, 10), _at(at, f, s, Vector3(x, 0.45, z)), yaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
		if n == 0:
			_put(red, _cyl(0.62, 0.62, 2.0, 12), _at(at, f, s, Vector3(0, 1.2, 0.35)), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
			_put(blue, _box(Vector3(1.5, 1.6, 1.0)), _at(at, f, s, Vector3(0, 1.4, -0.9)), yaw)
			_put(red, _box(Vector3(1.7, 0.2, 1.3)), _at(at, f, s, Vector3(0, 2.3, -0.9)), yaw)
			_put(dark, _cyl(0.22, 0.3, 0.9, 8), _at(at, f, s, Vector3(0, 2.1, 0.9)))
			_put(yellow, _cyl(0.0, 0.6, 0.6, 6), _at(at, f, s, Vector3(0, 0.6, 1.6)), yaw, Vector3.ONE, Vector3(-PI / 2.0, 0, 0))
			_put(yellow, _sphere(0.2), _at(at, f, s, Vector3(0, 1.2, 1.4)))
		else:
			_put([green, yellow][n % 2], _box(Vector3(1.4, 0.8, 1.9)), _at(at, f, s, Vector3(0, 1.0, 0)), yaw)
			for k in 3:
				_put([red, blue, green][(k + n) % 3], _box(Vector3(0.5, 0.5, 0.5)), _at(at, f, s, Vector3(-0.35 + (k % 2) * 0.7, 1.6, -0.5 + k * 0.5)), yaw + k)
	# Alphabet blocks, stacked.
	var bodies := [red, blue, yellow, green]
	var panels := [_toon("tr_panel_r", Color("ff8a8a"), 0.0), _toon("tr_panel_b", Color("8ab8ff"), 0.0), _toon("tr_panel_y", Color("fff0a0"), 0.0),
		_toon("tr_panel_g", Color("8ae0b0"), 0.0)]
	var stacks := [[Vector3(-17.0, 0, -15.0), 3], [Vector3(19.0, 0, -11.0), 2], [Vector3(-21.0, 0, 6.0), 2], [Vector3(24.0, 0, 9.0), 1]]
	var b := 0
	for st: Array in stacks:
		var y := GROUND_Y
		for k in int(st[1]):
			var size := 2.8 - k * 0.3
			_toy_block((st[0] as Vector3) + Vector3(_rng.randf_range(-0.3, 0.3), y + size * 0.5, 0), size, _rng.randf_range(-0.4, 0.4),
				bodies[b % 4], panels[b % 4], bodies[(b + 2) % 4], b)
			y += size
			b += 1
	# The stacking-ring toy.
	var ring_at := Vector3(-8.5, 0, -19.0)
	_put(red, _cyl(2.0, 2.2, 0.7, 16), ring_at + Vector3(0, GROUND_Y + 0.35, 0))
	_put(_toon("tr_wood", Color("e0b070"), 0.04), _cyl(0.32, 0.36, 6.0, 10), ring_at + Vector3(0, GROUND_Y + 3.4, 0))
	var rainbow := [red, _toon("tr_orange", Color("ff8a1f"), 0.05), yellow, green, blue, _toon("tr_purple", Color("8a4ad6"), 0.05)]
	for k in 6:
		var outer := 2.0 - k * 0.24
		_put(rainbow[k], _torus(0.4, outer, 20), ring_at + Vector3(0, GROUND_Y + 1.15 + k * 0.82, 0), 0.0, Vector3(1.0, 1.25, 1.0))
	_put(yellow, _sphere(0.75), ring_at + Vector3(0, GROUND_Y + 6.6, 0))
	# The rubber duck.
	var duck := Vector3(13.0, 0, -21.0)
	var dface := Vector3(-duck.x, 0, -duck.z).normalized()
	var duck_body := _toon("tr_duck", Color("ffd83a"), 0.06)
	_put(duck_body, _sphere(2.3), duck + Vector3(0, GROUND_Y + 1.8, 0), atan2(dface.x, dface.z), Vector3(1.0, 0.8, 1.3))
	_put(duck_body, _sphere(1.5), duck + dface * 1.6 + Vector3(0, GROUND_Y + 4.0, 0))
	_put(duck_body, _cyl(0.0, 0.8, 1.2, 8), duck - dface * 2.6 + Vector3(0, GROUND_Y + 2.7, 0), atan2(dface.x, dface.z), Vector3.ONE, Vector3(-0.9, 0, 0))
	_put(_toon("tr_beak", Color("ff8a1f"), 0.04), _sphere(0.75), duck + dface * 3.0 + Vector3(0, GROUND_Y + 3.7, 0), atan2(dface.x, dface.z), Vector3(1.0, 0.42, 1.2))
	var dside := Vector3(dface.z, 0, -dface.x)
	for sd: float in [-1.0, 1.0]:
		_put(dark, _sphere(0.25), duck + dface * 2.7 + dside * sd * 0.6 + Vector3(0, GROUND_Y + 4.5, 0))
		_put(white, _sphere(0.08), duck + dface * 2.92 + dside * sd * 0.55 + Vector3(0, GROUND_Y + 4.6, 0))
	# The teddy bear, sitting.
	var bear := Vector3(-1.0, 0, -27.0)
	var fur := _toon("tr_bear", Color("c8843a"), 0.06)
	var muzzle := _toon("tr_muzzle", Color("f0d0a0"), 0.04)
	_put(fur, _sphere(2.6), bear + Vector3(0, GROUND_Y + 2.5, 0), 0.0, Vector3(1.0, 1.1, 0.9))
	_put(muzzle, _sphere(1.6), bear + Vector3(0, GROUND_Y + 2.3, 1.2), 0.0, Vector3(1.0, 1.1, 0.6))
	_put(fur, _sphere(1.9), bear + Vector3(0, GROUND_Y + 6.1, 0.2))
	_put(muzzle, _sphere(0.75), bear + Vector3(0, GROUND_Y + 5.7, 1.85), 0.0, Vector3(1.0, 0.8, 0.7))
	_put(dark, _sphere(0.28), bear + Vector3(0, GROUND_Y + 5.95, 2.4))
	for sd: float in [-1.0, 1.0]:
		_put(fur, _sphere(0.75), bear + Vector3(sd * 1.5, GROUND_Y + 7.6, 0.0))
		_put(muzzle, _sphere(0.4), bear + Vector3(sd * 1.5, GROUND_Y + 7.6, 0.35))
		_put(dark, _sphere(0.24), bear + Vector3(sd * 0.7, GROUND_Y + 6.6, 1.7))
		_put(fur, _sphere(1.0), bear + Vector3(sd * 2.5, GROUND_Y + 3.4, 0.8), 0.0, Vector3(0.8, 1.3, 0.8))
		_put(fur, _sphere(1.1), bear + Vector3(sd * 1.6, GROUND_Y + 0.9, 2.0), 0.0, Vector3(0.9, 0.8, 1.3))
		_put(muzzle, _sphere(0.6), bear + Vector3(sd * 1.6, GROUND_Y + 0.9, 3.25), 0.0, Vector3(1.0, 1.0, 0.3))
	_put(red, _torus(0.8, 1.15, 16), bear + Vector3(0, GROUND_Y + 4.35, 0.3), 0.0, Vector3(1.0, 0.6, 1.0))
	# Tin soldiers by the window, one with a drum.
	for sd: float in [-1.0, 1.0]:
		var at := Vector3(sd * 9.0 - 6.0, 0, -36.0)
		_put(blue, _cyl(0.9, 1.0, 3.2, 12), at + Vector3(0, GROUND_Y + 1.8, 0))
		_put(dark, _cyl(1.1, 1.1, 0.4, 12), at + Vector3(0, GROUND_Y + 0.2, 0))
		_put(red, _cyl(1.0, 1.0, 3.0, 12), at + Vector3(0, GROUND_Y + 4.8, 0))
		_put(yellow, _torus(0.95, 1.12, 14), at + Vector3(0, GROUND_Y + 4.0, 0))
		_put(muzzle, _sphere(0.95), at + Vector3(0, GROUND_Y + 7.1, 0))
		_put(dark, _cyl(0.85, 0.95, 2.4, 12), at + Vector3(0, GROUND_Y + 8.9, 0))
		_put(yellow, _sphere(0.3), at + Vector3(0, GROUND_Y + 10.2, 0))
		for side: float in [-1.0, 1.0]:
			_put(red, _capsule(0.35, 2.6), at + Vector3(side * 1.25, GROUND_Y + 4.8, 0))
		if sd > 0.0:
			_put(white, _cyl(1.0, 1.0, 1.0, 14), at + Vector3(0, GROUND_Y + 3.6, 1.2))
			_put(red, _torus(0.95, 1.08, 14), at + Vector3(0, GROUND_Y + 4.1, 1.2))
	# Crayons, a spinning top, a striped ball and a paper plane.
	var crayons := [red, blue, green, _toon("tr_crayon_p", Color("ff6ab8"), 0.05)]
	var crayon_spots := [Vector3(-16.0, 0, 15.0), Vector3(17.0, 0, 16.0), Vector3(-25.0, 0, -4.0), Vector3(26.0, 0, -2.0)]
	for k in crayon_spots.size():
		var at: Vector3 = crayon_spots[k]
		var yaw := _rng.randf() * TAU
		var f := Vector3(sin(yaw), 0, cos(yaw))
		_put(crayons[k], _cyl(0.55, 0.55, 6.0, 10), at + Vector3(0, GROUND_Y + 0.55, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		_put(crayons[k], _cyl(0.0, 0.55, 1.2, 10), at + f * 3.6 + Vector3(0, GROUND_Y + 0.55, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		_put(dark, _cyl(0.57, 0.57, 0.3, 10), at + f * 1.6 + Vector3(0, GROUND_Y + 0.55, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		_put(dark, _cyl(0.57, 0.57, 0.3, 10), at - f * 1.6 + Vector3(0, GROUND_Y + 0.55, 0), yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var top_at := Vector3(21.0, 0, -22.0)
	_put(red, _lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.9), Vector2(1.8, 1.6), Vector2(1.6, 2.1), Vector2(0.4, 2.4), Vector2(0.0, 2.4)]), 16),
		top_at + Vector3(0, GROUND_Y, 0), 0.0, Vector3.ONE, Vector3(0.12, 0, 0.1))
	_put(yellow, _torus(1.55, 1.85, 18), top_at + Vector3(0.15, GROUND_Y + 1.65, 0.1), 0.0, Vector3(1.0, 0.6, 1.0), Vector3(0.12, 0, 0.1))
	_put(_toon("tr_wood", Color("e0b070"), 0.04), _cyl(0.18, 0.18, 1.4, 8), top_at + Vector3(0.25, GROUND_Y + 3.0, 0.2), 0.0, Vector3.ONE, Vector3(0.12, 0, 0.1))
	var ball_at := Vector3(-24.0, 0, -18.0)
	_put(white, _sphere(2.2), ball_at + Vector3(0, GROUND_Y + 2.2, 0))
	for k in 3:
		_put([red, blue, yellow][k], _torus(2.0, 2.28, 24), ball_at + Vector3(0, GROUND_Y + 2.2, 0), k * PI / 3.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var plane := Vector3(9.0, 0, 11.5)
	_put(white, _slab(PackedVector2Array([Vector2(0.0, 1.6), Vector2(-1.2, -1.0), Vector2(0.0, -0.6), Vector2(1.2, -1.0)]), 0.05, 0.01), plane + Vector3(0, GROUND_Y + 0.4, 0), 0.6, Vector3.ONE, Vector3(-PI / 2.0 + 0.15, 0, 0))
	# Little toy bricks spilled by the table.
	var studs := [red, blue, yellow, green]
	for at in _arc_ring(9, 9.0, 12.0, 0.0, TAU):
		var col: String = studs[_rng.randi() % studs.size()]
		var yaw := _rng.randf() * TAU
		_put(col, _box(Vector3(0.9, 0.42, 0.5)), at + Vector3(0, GROUND_Y + 0.21, 0), yaw)
		for k in 2:
			_put(col, _cyl(0.15, 0.15, 0.14, 8), at + Vector3(cos(yaw) * (k - 0.5) * 0.42, GROUND_Y + 0.49, -sin(yaw) * (k - 0.5) * 0.42))


# --- Moon Base -----------------------------------------------------------------------------------

func _decor_moon_base() -> void:
	# A base on the moon: habitat domes linked by tubes, a lander on its pad, a six-wheeled rover,
	# solar arrays, a radar dish, an antenna mast and an astronaut out for a walk, crater rims and
	# boulders all round, and Earth hanging in the black sky.
	var hull := _toon("mb_hull", Color("e8ecf4"), 0.06)
	var grey := _toon("mb_grey", Color("8a8e98"), 0.05)
	var window := _glow("mb_window", Color("7ae8ff"), 1.6)
	var domes := [Vector3(-9.0, 0, -22.0), Vector3(5.0, 0, -25.0), Vector3(18.0, 0, -17.0)]
	var sizes := [4.6, 5.6, 3.8]
	for k in domes.size():
		var at: Vector3 = domes[k]
		var r: float = sizes[k]
		_put(grey, _cyl(r + 0.3, r + 0.4, 0.6, 24), at + Vector3(0, GROUND_Y + 0.3, 0))
		_put(hull, _lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.97, r * 0.25), Vector2(r * 0.87, r * 0.5), Vector2(r * 0.7, r * 0.72),
			Vector2(r * 0.45, r * 0.9), Vector2(0.0, r)]), 20), at + Vector3(0, GROUND_Y + 0.6, 0))
		_put(window, _torus(r * 0.9, r * 0.94, 32), at + Vector3(0, GROUND_Y + 0.6 + r * 0.42, 0), 0.0, Vector3(1.0, 0.6, 1.0))
		var face := Vector3(-at.x, 0, -at.z).normalized()
		_put(grey, _box(Vector3(1.6, 2.2, 1.4)), at + face * (r - 0.1) + Vector3(0, GROUND_Y + 1.7, 0), atan2(face.x, face.z))
		_put(window, _box(Vector3(0.9, 0.5, 0.1)), at + face * (r + 0.62) + Vector3(0, GROUND_Y + 2.3, 0), atan2(face.x, face.z))
		_put(grey, _cyl(0.08, 0.1, 2.0, 5), at + Vector3(0, GROUND_Y + 0.6 + r + 1.0, 0))
		_put(_glow("mb_blink", Color("ff4a3a"), 2.0), _sphere(0.18), at + Vector3(0, GROUND_Y + 0.6 + r + 2.1, 0))
	for k in domes.size() - 1:
		var a: Vector3 = domes[k]
		var b: Vector3 = domes[k + 1]
		var y := Vector3(0, GROUND_Y + 1.3, 0)
		_strut(hull, a + y, b + y, 0.75, 10)
		var dir := (b - a).normalized()
		var len := a.distance_to(b)
		for i in range(1, 6):
			_put(grey, _torus(0.7, 0.88, 12), a + dir * len * i / 6.0 + y, atan2(dir.x, dir.z), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	# The landing pad and the lander standing on it.
	var pad := Vector3(18.0, 0, 3.0)
	_put(_toon("mb_pad", Color("5a5e68"), 0.05), _frustum8(4.4, 4.0, 0.3), pad + Vector3(0, GROUND_Y + 0.15, 0))
	var marker := _glow("mb_marker", Color("ffcf3f"), 1.6)
	_put(marker, _torus(3.2, 3.45, 32), pad + Vector3(0, GROUND_Y + 0.31, 0), 0.0, Vector3(1.0, 0.15, 1.0))
	_put(marker, _box(Vector3(2.6, 0.04, 0.5)), pad + Vector3(0, GROUND_Y + 0.32, 0))
	_put(marker, _box(Vector3(0.5, 0.04, 2.6)), pad + Vector3(0, GROUND_Y + 0.32, 0))
	var gold := _toon("mb_foil", Color("e8b84a"), 0.05)
	_put(gold, _frustum8(1.5, 1.3, 1.4), pad + Vector3(0, GROUND_Y + 1.6, 0))
	_put(hull, _box(Vector3(1.8, 1.4, 1.6)), pad + Vector3(0, GROUND_Y + 3.0, 0), 0.4)
	_put(window, _box(Vector3(0.6, 0.4, 0.1)), pad + Vector3(-0.32, GROUND_Y + 3.2, -0.74), 0.4)
	_put(_toon("mb_nozzle", Color("3a3a44"), 0.04), _cyl(0.3, 0.6, 0.7, 10), pad + Vector3(0, GROUND_Y + 0.75, 0))
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		var out := Vector3(cos(a), 0, sin(a))
		_strut(grey, pad + out * 1.2 + Vector3(0, GROUND_Y + 1.8, 0), pad + out * 2.4 + Vector3(0, GROUND_Y + 0.4, 0), 0.08, 5)
		_put(grey, _cyl(0.35, 0.4, 0.12, 8), pad + out * 2.45 + Vector3(0, GROUND_Y + 0.37, 0))
	_put(hull, _lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.4, 0.08), Vector2(0.6, 0.2)]), 10), pad + Vector3(0.5, GROUND_Y + 3.9, 0.3), 0.0, Vector3.ONE, Vector3(-0.6, 0, 0))
	# The rover, six wheels and a mast camera.
	var rover := Vector3(-15.0, 0, 5.0)
	var rf := Vector3(0.6, 0, 0.8).normalized()
	var rs := Vector3(rf.z, 0, -rf.x)
	var ryaw := atan2(rf.x, rf.z)
	var tyre := _toon("mb_tyre", Color("3a3a44"), 0.04)
	for z: float in [-1.0, 0.0, 1.0]:
		for x: float in [-1.0, 1.0]:
			_put(tyre, _cyl(0.38, 0.38, 0.3, 10), _at(rover, rf, rs, Vector3(x, 0.38, z)), ryaw, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	_put(hull, _box(Vector3(1.7, 0.6, 2.6)), _at(rover, rf, rs, Vector3(0, 0.9, 0)), ryaw)
	_put(_toon("mb_panel", Color("2a3a8a"), 0.03), _box(Vector3(2.6, 0.06, 1.6)), _at(rover, rf, rs, Vector3(0, 1.28, -0.4)), ryaw)
	_put(grey, _cyl(0.06, 0.07, 1.3, 5), _at(rover, rf, rs, Vector3(0.5, 1.9, 0.9)))
	_put(grey, _box(Vector3(0.5, 0.3, 0.3)), _at(rover, rf, rs, Vector3(0.5, 2.6, 0.95)), ryaw)
	_put(window, _box(Vector3(0.3, 0.14, 0.05)), _at(rover, rf, rs, Vector3(0.5, 2.62, 1.12)), ryaw)
	# Solar arrays, the radar dish and an antenna mast.
	var cell := _toon("mb_cells", Color("2a3a8a"), 0.04)
	var grid := _toon("mb_cell_lines", Color("6a7ad8"), 0.0)
	for at in _arc_ring(7, 23.0, 29.0, 0.4, PI - 0.4):
		var yaw := atan2(at.x, at.z)
		_put(grey, _cyl(0.1, 0.12, 1.6, 5), at + Vector3(0, GROUND_Y + 0.8, 0))
		_put(cell, _box(Vector3(4.0, 0.08, 2.0)), at + Vector3(0, GROUND_Y + 1.7, 0), yaw, Vector3.ONE, Vector3(-0.55, 0, 0))
		for i in 3:
			_put(grid, _box(Vector3(0.05, 0.1, 2.0)), at + Vector3(cos(yaw), 0, -sin(yaw)) * (-1.0 + i) + Vector3(0, GROUND_Y + 1.72, 0), yaw, Vector3.ONE, Vector3(-0.55, 0, 0))
	for at in _arc_ring(6, 23.0, 29.0, PI + 0.9, TAU - 0.9):
		var yaw := atan2(at.x, at.z)
		_put(grey, _cyl(0.1, 0.12, 1.6, 5), at + Vector3(0, GROUND_Y + 0.8, 0))
		_put(cell, _box(Vector3(4.0, 0.08, 2.0)), at + Vector3(0, GROUND_Y + 1.7, 0), yaw, Vector3.ONE, Vector3(-0.55, 0, 0))
	var radar := Vector3(-22.0, 0, -13.0)
	_put(grey, _cyl(0.35, 0.5, 4.0, 8), radar + Vector3(0, GROUND_Y + 2.0, 0))
	_put(hull, _lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.2, 0.2), Vector2(2.3, 0.75), Vector2(2.6, 1.0)]), 18), radar + Vector3(0.4, GROUND_Y + 4.2, 0.3),
		0.0, Vector3.ONE, Vector3(-0.7, 0, 0.3))
	_strut(grey, radar + Vector3(0.4, GROUND_Y + 4.4, 0.3), radar + Vector3(0.9, GROUND_Y + 6.0, 1.4), 0.06, 4)
	var mast := Vector3(28.0, 0, -6.0)
	for k in 3:
		var a := TAU * k / 3.0
		_strut(grey, mast + Vector3(cos(a) * 0.6, GROUND_Y, sin(a) * 0.6), mast + Vector3(0, GROUND_Y + 11.0, 0), 0.07, 4)
	_put(_glow("mb_blink", Color("ff4a3a"), 2.0), _sphere(0.22), mast + Vector3(0, GROUND_Y + 11.2, 0))
	# An astronaut out for a walk.
	var walker := Vector3(-3.5, 0, -11.5)
	var suit := _toon("mb_suit", Color("f4f4f8"), 0.04)
	_put(suit, _capsule(0.42, 1.3), walker + Vector3(0, GROUND_Y + 1.15, 0))
	_put(suit, _sphere(0.42), walker + Vector3(0, GROUND_Y + 2.05, 0))
	_put(_glow("mb_visor", Color("ffc84a"), 1.2), _sphere(0.3), walker + Vector3(0, GROUND_Y + 2.05, 0.3), 0.0, Vector3(1.0, 0.8, 0.6))
	_put(grey, _box(Vector3(0.7, 0.8, 0.35)), walker + Vector3(0, GROUND_Y + 1.35, -0.4))
	for side: float in [-1.0, 1.0]:
		_put(suit, _capsule(0.16, 0.8), walker + Vector3(side * 0.28, GROUND_Y + 0.35, 0))
		_put(suit, _capsule(0.13, 0.75), walker + Vector3(side * 0.55, GROUND_Y + 1.3, 0.1), 0.0, Vector3.ONE, Vector3(0, 0, side * 0.5))
	# Crater rims, boulders and far ridges.
	var rim := _toon("mb_rim", Color("a8a8b0"), 0.05)
	for at in _ring(9, 30.0, 46.0):
		var r := _rng.randf_range(3.0, 7.0)
		_put(rim, _torus(r, r + 1.2, 24), at + Vector3(0, GROUND_Y + 0.1, 0), 0.0, Vector3(1.0, 0.7, 1.0))
	var boulder := _toon("mb_boulder", Color("9a9aa2"), 0.05)
	for at in _arc_ring(14, 9.0, 18.0, 0.0, TAU):
		if not _in_front(at) or at.length() > 12.0:
			_put(boulder, _sphere(1.0), at + Vector3(0, GROUND_Y + 0.1, 0), _rng.randf() * TAU, _vary(0.6, 0.35, 0.5))
	var ridge := _toon("mb_ridge", Color("7a7a84"), 0.0)
	for at in _ring(16, 60.0, 80.0):
		var h := _rng.randf_range(4.0, 11.0)
		_put(ridge, _lathe(PackedVector2Array([Vector2(h * 2.4, 0), Vector2(h * 1.4, h * 0.5), Vector2(h * 0.5, h * 0.9), Vector2(0, h)]), 10), at + Vector3(0, GROUND_Y, 0))
	# Earth in the black sky.
	var earth := Vector3(-30.0, 13.0, -105.0)
	_put(_glow("mb_ocean", Color("3a8aff"), 1.1), _sphere(11.0), earth)
	var land := _glow("mb_land", Color("5ac86a"), 1.1)
	for spec: Array in [[Vector3(-4.0, 3.0, 7.0), 4.5], [Vector3(5.0, -2.0, 7.5), 3.5], [Vector3(1.0, 7.0, 6.0), 3.0], [Vector3(-6.0, -5.0, 6.0), 2.6]]:
		_put(land, _sphere(spec[1]), earth + (spec[0] as Vector3).normalized() * 9.4, 0.0, Vector3(1.0, 1.0, 0.5))
	var clouds := _glow("mb_clouds", Color("ffffff"), 1.2)
	for spec: Array in [[Vector3(0.0, 5.0, 9.6), 5.0], [Vector3(-7.0, -1.0, 7.6), 3.6], [Vector3(6.0, 2.0, 8.4), 3.2]]:
		_put(clouds, _sphere(spec[1]), earth + spec[0], 0.0, Vector3(1.0, 0.3, 0.25))


# --- Parol Festival ------------------------------------------------------------------------------

## A giant parol: a glowing star inside a ring of petals, a smaller star over it, two tails, held
## up on a bamboo pole and turned to face the table. `glows` is five glow keys.
func _giant_parol(at: Vector3, height: float, size: float, glows: Array, pole: String) -> void:
	var face := Vector3(-at.x, 0, -at.z).normalized()
	var side := Vector3(face.z, 0, -face.x)
	var yaw := atan2(face.x, face.z)
	var c := at + Vector3(0, GROUND_Y + height, 0)
	_put(pole, _cyl(0.04 * size + 0.05, 0.06 * size + 0.06, height - size * 0.9, 6), at + Vector3(0, GROUND_Y + (height - size * 0.9) * 0.5, 0) - face * 0.3)
	_put(glows[0], _torus(size * 0.98, size * 1.1, 32), c, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for k in 10:
		var a := TAU * k / 10.0
		_put(glows[3 + k % 2], _bead(size * 0.22), c + side * cos(a) * size * 1.22 + Vector3(0, sin(a) * size * 1.22, 0), yaw, Vector3(1.0, 1.0, 0.35))
	_put(glows[1], _slab(_star_poly(5, size * 0.86, size * 0.38), size * 0.22, 0.04), c, yaw)
	_put(glows[2], _slab(_star_poly(5, size * 0.45, size * 0.2), size * 0.3, 0.04), c + face * size * 0.06, yaw)
	_put(glows[0], _sphere(size * 0.1), c + face * size * 0.2)
	for sd: float in [-1.0, 1.0]:
		var top := c + side * sd * size * 0.25 + Vector3(0, -size * 1.05, 0)
		var tail := [top, top + side * sd * size * 0.15 + Vector3(0, -size * 0.6, 0), top + side * sd * size * -0.05 + Vector3(0, -size * 1.2, 0)]
		_put(glows[3], _tube(tail, size * 0.05, 4, 0.6), Vector3.ZERO)
		_put(glows[4], _sphere(size * 0.12), tail[2] + Vector3(0, -size * 0.1, 0))


func _decor_parol_festival() -> void:
	# A Pinoy Christmas night: giant parol star lanterns glowing in every colour, little parols on
	# bamboo poles, nipa huts strung with lights, a tree of lights and a stall selling bibingka and
	# puto bumbong, with gold twinkles in the air.
	var bamboo := _toon("pf_bamboo", Color("a89058"), 0.04)
	var palettes := [
		[Color("ffcf3f"), Color("ff3d4a"), Color("fff0a0"), Color("4dffb0"), Color("ff8a3a")],
		[Color("4dc8ff"), Color("ffcf3f"), Color("ffffff"), Color("ff6ab8"), Color("8cff6a")],
		[Color("ff5ab0"), Color("8a6aff"), Color("ffe0f0"), Color("ffcf3f"), Color("4de8ff")],
		[Color("6aff8a"), Color("ff4a3a"), Color("fff6c8"), Color("ffb03a"), Color("4a8aff")],
	]
	var glow_sets: Array = []
	for p in palettes.size():
		var keys: Array = []
		for k in 5:
			keys.append(_glow("pf_glow_%d_%d" % [p, k], palettes[p][k], 1.8))
		glow_sets.append(keys)
	var spots := [[Vector3(-15.0, 0, -27.0), 7.2, 3.0], [Vector3(3.0, 0, -33.0), 8.2, 3.6], [Vector3(21.0, 0, -24.0), 7.0, 2.9],
		[Vector3(-30.0, 0, -6.0), 7.5, 3.0], [Vector3(31.0, 0, 4.0), 7.5, 3.0], [Vector3(-22.0, 0, 24.0), 8.0, 3.2], [Vector3(20.0, 0, 28.0), 8.0, 3.2]]
	for k in spots.size():
		var spec: Array = spots[k]
		_giant_parol(spec[0], spec[1], spec[2], glow_sets[k % glow_sets.size()], bamboo)
	# Little parols on bamboo poles round the table.
	var n := 0
	for at in _arc_ring(10, 12.5, 13.5, 0.0, TAU):
		if _in_front(at):
			continue
		_giant_parol(at, 3.0, 0.55, glow_sets[n % glow_sets.size()], bamboo)
		n += 1
	# Nipa huts strung with lights.
	var wall := _toon("pf_hut_wall", Color("b89a5a"), 0.05)
	var thatch := _toon("pf_thatch", Color("7a5a32"), 0.05)
	var post := _toon("pf_post", Color("4a3a24"), 0.04)
	var bulbs := _glow("pf_bulbs", Color("ffd27a"), 2.0)
	for at in _arc_ring(6, 17.0, 20.0, 0.0, TAU):
		if _in_front(at):
			continue
		_nipa_hut(at, atan2(at.x, at.z) + PI, 1.25, wall, thatch, post, bulbs)
		var yaw := atan2(at.x, at.z)
		var front := Vector3(-sin(yaw), 0, -cos(yaw))
		_put(_glow("pf_window", Color("ffb050"), 1.5), _box(Vector3(0.6, 0.45, 0.05)), at + front * 1.22 + Vector3(0, GROUND_Y + 2.15, 0) + Vector3(cos(yaw), 0, -sin(yaw)) * 0.6, yaw)
	# A tree of lights.
	var tree := Vector3(15.5, 0, -14.0)
	_put(_toon("pf_tree", Color("1f4a2a"), 0.05), _cyl(0.0, 2.6, 7.5, 12), tree + Vector3(0, GROUND_Y + 3.75, 0))
	var lights := [_glow("pf_light_r", Color("ff4a4a"), 2.0), _glow("pf_light_g", Color("6aff8a"), 2.0), _glow("pf_light_b", Color("6ab8ff"), 2.0), bulbs]
	for k in 44:
		var t := k / 44.0
		var a := t * TAU * 5.0
		var r := 2.6 * (1.0 - t) + 0.12
		_put(lights[k % lights.size()], _bead(0.13), tree + Vector3(cos(a) * r, GROUND_Y + 0.3 + t * 7.2, sin(a) * r))
	_put(glow_sets[0][0], _slab(_star_poly(5, 0.75, 0.32), 0.2, 0.03), tree + Vector3(0, GROUND_Y + 8.1, 0), atan2(-tree.x, -tree.z))
	# A stall selling bibingka and puto bumbong, its stove glowing.
	var stall := Vector3(-16.5, 0, -12.5)
	var sf := Vector3(-stall.x, 0, -stall.z).normalized()
	var ss := Vector3(sf.z, 0, -sf.x)
	var syaw := atan2(sf.x, sf.z)
	var wood := _toon("pf_wood", Color("8a5a2a"), 0.04)
	_put(wood, _box(Vector3(3.2, 1.0, 1.1)), _at(stall, sf, ss, Vector3(0, 0.5, 0.3)), syaw)
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.5, 0.8]:
			_put(bamboo, _cyl(0.06, 0.07, 2.6, 5), _at(stall, sf, ss, Vector3(x, 1.3, z)))
	_put(thatch, _box(Vector3(3.8, 0.12, 2.2)), _at(stall, sf, ss, Vector3(0, 2.65, 0.15)), syaw, Vector3.ONE, Vector3(-0.15, 0, 0))
	_put(_toon("pf_clay", Color("a8543a"), 0.04), _lathe(PackedVector2Array([Vector2(0.4, 0.0), Vector2(0.55, 0.3), Vector2(0.5, 0.55), Vector2(0.0, 0.55)]), 10),
		_at(stall, sf, ss, Vector3(-0.9, 1.0, 0.3)))
	_put(_glow("pf_embers", Color("ff7a2a"), 1.8), _cyl(0.42, 0.42, 0.06, 10), _at(stall, sf, ss, Vector3(-0.9, 1.58, 0.3)))
	var leaf := _toon("pf_banana_leaf", Color("3f9a3a"), 0.0)
	var cake := _toon("pf_bibingka", Color("e8b860"), 0.03)
	var purple := _toon("pf_puto", Color("7a3aa8"), 0.03)
	for k in 3:
		_put(leaf, _cyl(0.32, 0.32, 0.03, 10), _at(stall, sf, ss, Vector3(0.1 + k * 0.5, 1.02, 0.35)))
		_put(cake, _cyl(0.24, 0.26, 0.1, 10), _at(stall, sf, ss, Vector3(0.1 + k * 0.5, 1.08, 0.35)))
	for k in 4:
		_put(purple, _capsule(0.06, 0.45), _at(stall, sf, ss, Vector3(-0.2 + k * 0.14, 1.06, 0.7)), syaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	_put(_glow("pf_lamp", Color("ffd890"), 1.8), _sphere(0.22), _at(stall, sf, ss, Vector3(1.2, 2.3, 0.6)))
	# Palms against the night sky.
	var trunk := _toon("pf_palm", Color("5a4a3a"), 0.04)
	var frond := _toon("pf_frond", Color("2a5a3a"), 0.04)
	var nut := _toon("pf_nut", Color("3a2a1a"), 0.03)
	for at in _ring(12, 36.0, 46.0):
		if not _in_front(at):
			_palm(at, _rng.randf_range(6.0, 8.0), trunk, frond, nut)


# --- Perya Night ---------------------------------------------------------------------------------

## A carnival stall: a counter under a striped awning on bamboo posts, a string of bulbs along the
## front, and its game set out on the back wall. kind 0: the colour game board, 1: ring toss
## bottles, 2: a shooting gallery of targets.
func _perya_stall(at: Vector3, kind: int, keys: Dictionary) -> void:
	var f := Vector3(-at.x, 0, -at.z).normalized()
	var s := Vector3(f.z, 0, -f.x)
	var yaw := atan2(f.x, f.z)
	_put(keys["wood"], _box(Vector3(3.6, 1.0, 0.9)), _at(at, f, s, Vector3(0, 0.5, 0.9)), yaw)
	_put(keys["wood"], _box(Vector3(3.6, 2.6, 0.2)), _at(at, f, s, Vector3(0, 1.3, -0.8)), yaw)
	for x: float in [-1.75, 1.75]:
		for z: float in [-0.8, 1.3]:
			_put(keys["bamboo"], _cyl(0.06, 0.07, 2.8, 5), _at(at, f, s, Vector3(x, 1.4, z)))
	var stripes: Array = keys["stripes"]
	for k in 7:
		_put(stripes[k % 2], _box(Vector3(0.53, 0.08, 2.5)), _at(at, f, s, Vector3(-1.6 + k * 0.53, 2.85, 0.25)), yaw, Vector3.ONE, Vector3(-0.2, 0, 0))
	for k in 9:
		_put(keys["bulbs"][k % (keys["bulbs"] as Array).size()], _bead(0.09), _at(at, f, s, Vector3(-1.8 + k * 0.45, 2.55, 1.45)))
	match kind:
		0:
			var colours: Array = keys["game"]
			for k in 6:
				_put(colours[k], _box(Vector3(0.95, 0.95, 0.06)), _at(at, f, s, Vector3(-1.05 + (k % 3) * 1.05, 1.0 + floorf(k / 3.0) * 1.05, -0.66)), yaw)
			for k in 3:
				_put(keys["white"], _box(Vector3(0.3, 0.3, 0.3)), _at(at, f, s, Vector3(-0.6 + k * 0.6, 1.17, 0.9)), yaw + k * 0.4)
		1:
			for k in 12:
				_put(keys["glass"][k % (keys["glass"] as Array).size()], _lathe(PackedVector2Array([Vector2(0.11, 0.0), Vector2(0.11, 0.3), Vector2(0.04, 0.42), Vector2(0.04, 0.55), Vector2(0.0, 0.56)]), 8),
					_at(at, f, s, Vector3(-1.4 + (k % 6) * 0.56, 1.0, 0.7 - floorf(k / 6.0) * 0.5)))
			_put(keys["red"], _torus(0.14, 0.2, 10), _at(at, f, s, Vector3(0.8, 1.04, 1.15)))
		2:
			for k in 5:
				var c := _at(at, f, s, Vector3(-1.3 + k * 0.65, 1.7 + (k % 2) * 0.5, -0.66))
				_put(keys["white"], _cyl(0.26, 0.26, 0.05, 14), c, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
				_put(keys["red"], _cyl(0.17, 0.17, 0.06, 14), c + f * 0.01, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
				_put(keys["white"], _cyl(0.08, 0.08, 0.07, 10), c + f * 0.02, yaw, Vector3.ONE, Vector3(PI / 2.0, 0, 0))


func _decor_perya_night() -> void:
	# The perya comes to town: a Ferris wheel ringed with lights, a carousel of painted horses, game
	# stalls (the colour game, ring toss, a shooting gallery), a cotton-candy cart and strings of
	# bulbs over the trampled field, at night.
	var bulbs := [_glow("py_bulb_w", Color("fff0b0"), 2.0), _glow("py_bulb_r", Color("ff5a5a"), 2.0), _glow("py_bulb_g", Color("6aff8a"), 2.0),
		_glow("py_bulb_b", Color("6ab8ff"), 2.0), _glow("py_bulb_p", Color("ff7ad8"), 2.0)]
	var steel := _toon("py_steel", Color("d8dce8"), 0.05)
	var white := _toon("py_white", Color("fbf8f0"), 0.04)
	# The Ferris wheel.
	var hub := Vector3(3.0, GROUND_Y + 10.5, -32.0)
	var rim := 8.5
	for side: float in [-1.0, 1.0]:
		var z := Vector3(0, 0, side * 1.1)
		_put(steel, _torus(rim - 0.18, rim + 0.18, 64), hub + z, 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		_put(steel, _torus(rim * 0.55 - 0.12, rim * 0.55 + 0.12, 40), hub + z, 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		for k in 16:
			var a := TAU * k / 16.0
			_strut(steel, hub + z, hub + z + Vector3(cos(a), sin(a), 0) * rim, 0.07, 4)
		for k in 48:
			var a := TAU * (k + 0.5) / 48.0
			_put(bulbs[k % bulbs.size()], _bead(0.16), hub + z + Vector3(cos(a), sin(a), 0) * (rim + 0.3))
		for leg: float in [-1.0, 1.0]:
			_strut(steel, Vector3(hub.x + leg * 5.5, GROUND_Y, hub.z + side * 3.0), hub + z * 1.3, 0.22, 6)
	_put(_glow("py_hub", Color("ffcf3f"), 1.8), _cyl(0.8, 0.8, 3.0, 12), hub, 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var cabins := [_toon("py_cabin_r", Color("e8342c"), 0.05), _toon("py_cabin_y", Color("ffcf3f"), 0.05), _toon("py_cabin_b", Color("2f8fd6"), 0.05),
		_toon("py_cabin_g", Color("27a86a"), 0.05)]
	for k in 12:
		var a := TAU * k / 12.0 + 0.13
		var p := hub + Vector3(cos(a), sin(a), 0) * rim
		_put(steel, _cyl(0.05, 0.05, 2.2, 4), p + Vector3(0, 0, 0), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		_put(cabins[k % cabins.size()], _box(Vector3(1.3, 1.1, 1.6)), p + Vector3(0, -1.0, 0))
		_put(white, _cyl(0.0, 1.05, 0.5, 4), p + Vector3(0, -0.2, 0), PI / 4.0)
		_put(bulbs[0], _box(Vector3(1.0, 0.35, 1.62)), p + Vector3(0, -0.85, 0))
	# The carousel.
	var car := Vector3(-18.0, 0, -13.0)
	var stripes := [_toon("py_stripe_r", Color("e8342c"), 0.04), _toon("py_stripe_w", Color("fbf8f0"), 0.04)]
	_put(_toon("py_deck", Color("8a5a2a"), 0.05), _cyl(4.6, 4.8, 0.6, 24), car + Vector3(0, GROUND_Y + 0.3, 0))
	_put(_toon("py_gold", Color("e8b84a"), 0.04), _cyl(0.5, 0.6, 5.0, 10), car + Vector3(0, GROUND_Y + 3.0, 0))
	for k in 12:
		var a := TAU * k / 12.0
		var wedge := PackedVector2Array([Vector2(0.0, 0.0), Vector2(cos(-PI / 12.0) * 5.2, sin(-PI / 12.0) * 5.2), Vector2(cos(PI / 12.0) * 5.2, sin(PI / 12.0) * 5.2)])
		_append(stripes[k % 2], _slab(wedge, 0.18, 0.02), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), -0.32) * Basis(Vector3.RIGHT, PI / 2.0), car + Vector3(0, GROUND_Y + 6.4, 0)))
	for k in 24:
		var a := TAU * k / 24.0
		_put(stripes[k % 2], _sphere(0.42), car + Vector3(cos(a) * 4.95, GROUND_Y + 4.75, sin(a) * 4.95))
		_put(bulbs[int(k / 2.0) % bulbs.size()], _bead(0.12), car + Vector3(cos(a) * 5.0, GROUND_Y + 5.25, sin(a) * 5.0))
	_put(_toon("py_gold", Color("e8b84a"), 0.04), _sphere(0.5), car + Vector3(0, GROUND_Y + 7.9, 0))
	var horses := [_toon("py_horse_w", Color("fbf8f0"), 0.04), _toon("py_horse_p", Color("ffb0d0"), 0.04), _toon("py_horse_g", Color("ffd870"), 0.04)]
	for k in 6:
		var a := TAU * k / 6.0
		var at := car + Vector3(cos(a), 0, sin(a)) * 3.4
		var hf := Vector3(-sin(a), 0, cos(a))
		var lift := 1.5 + 0.4 * (k % 2)
		var horse: String = horses[k % horses.size()]
		_put(_toon("py_gold", Color("e8b84a"), 0.04), _cyl(0.05, 0.05, 4.4, 5), at + Vector3(0, GROUND_Y + 2.6, 0))
		_put(horse, _capsule(0.32, 1.4), at + Vector3(0, GROUND_Y + lift, 0), atan2(hf.x, hf.z), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		_put(horse, _box(Vector3(0.3, 0.7, 0.3)), at + hf * 0.62 + Vector3(0, GROUND_Y + lift + 0.4, 0), atan2(hf.x, hf.z), Vector3.ONE, Vector3(0.4, 0, 0))
		_put(horse, _box(Vector3(0.28, 0.28, 0.5)), at + hf * 0.85 + Vector3(0, GROUND_Y + lift + 0.75, 0), atan2(hf.x, hf.z))
		for fz: float in [-0.45, 0.45]:
			_put(horse, _cyl(0.06, 0.06, 0.7, 4), at + hf * fz + Vector3(0, GROUND_Y + lift - 0.55, 0), atan2(hf.x, hf.z), Vector3.ONE, Vector3(fz * 0.8, 0, 0))
	# Game stalls and a cotton-candy cart.
	var keys := {"wood": _toon("py_wood", Color("a8743a"), 0.05), "bamboo": _toon("py_bamboo", Color("c8b060"), 0.04), "stripes": [stripes[0], _toon("py_stripe_y", Color("ffcf3f"), 0.04)],
		"bulbs": bulbs, "white": white, "red": stripes[0],
		"game": [_toon("py_game_r", Color("e8342c"), 0.02), _toon("py_game_y", Color("ffcf3f"), 0.02), _toon("py_game_b", Color("2f6bd8"), 0.02),
			_toon("py_game_g", Color("27a86a"), 0.02), _toon("py_game_p", Color("ff6ab8"), 0.02), _toon("py_game_w", Color("f4f4f4"), 0.02)],
		"glass": [_toon("py_bottle_g", Color("4ad88a"), 0.03), _toon("py_bottle_b", Color("6ab8ff"), 0.03), _toon("py_bottle_a", Color("e8a040"), 0.03)]}
	var spots := [Vector3(17.0, 0, -14.0), Vector3(21.0, 0, -2.0), Vector3(-21.0, 0, 3.0)]
	for k in spots.size():
		_perya_stall(spots[k], k, keys)
	var cart := Vector3(12.5, 0, -18.5)
	_put(white, _box(Vector3(1.6, 1.0, 1.0)), cart + Vector3(0, GROUND_Y + 0.9, 0))
	for x: float in [-0.6, 0.6]:
		_put(_toon("py_tyre", Color("2a2a36"), 0.03), _cyl(0.35, 0.35, 0.15, 10), cart + Vector3(x, GROUND_Y + 0.35, 0.55), 0.0, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var fluff := _toon("py_cotton_candy", Color("ffb0e0"), 0.03)
	for k in 5:
		var at := cart + Vector3(-0.6 + k * 0.3, GROUND_Y + 1.4, -0.2 + (k % 2) * 0.3)
		_put(white, _cyl(0.02, 0.02, 0.8, 4), at + Vector3(0, 0.4, 0))
		_put(fluff, _sphere(0.28), at + Vector3(0, 0.95, 0), 0.0, Vector3(1.0, 1.2, 1.0))
	# Strings of bulbs over the field, on bamboo poles round it.
	var bamboo: String = keys["bamboo"]
	var wire := _toon("py_wire", Color("1d1d28"), 0.0)
	var poles: Array = []
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		var at := Vector3(cos(a), 0, sin(a)) * 14.0
		if _off_tables(at, 0.6) and not _in_front(at):
			_put(bamboo, _cyl(0.08, 0.1, 6.2, 5), at + Vector3(0, GROUND_Y + 3.1, 0))
			poles.append(at)
	for k in poles.size():
		var a: Vector3 = poles[k]
		var b: Vector3 = poles[(k + 1) % poles.size()]
		if a.distance_to(b) > 12.0:
			continue
		var pts := _catenary(a + Vector3(0, GROUND_Y + 6.0, 0), b + Vector3(0, GROUND_Y + 6.0, 0), 0.8, 12)
		_put(wire, _tube(pts, 0.025, 3), Vector3.ZERO)
		for i in range(1, 12):
			_put(bulbs[(i + k) % bulbs.size()], _bead(0.13), (pts[i] as Vector3) + Vector3(0, -0.15, 0))
	# Trees round the field against the night.
	var bark := _toon("py_bark", Color("3a2e24"), 0.04)
	var crowns := [_toon("py_crown_a", Color("1f3a2a"), 0.05), _toon("py_crown_b", Color("2a4a32"), 0.05)]
	for at in _ring(14, 34.0, 44.0):
		if not _in_front(at):
			_round_tree(at, _rng.randf_range(2.0, 2.8), bark, crowns)


# --- Treasure Vault ------------------------------------------------------------------------------

## A golden lion sitting guard, turned to face `toward`.
func _gold_lion(at: Vector3, toward: Vector3, gold: String, mane: String, eye: String) -> void:
	var f := Vector3(toward.x - at.x, 0, toward.z - at.z).normalized()
	var s := Vector3(f.z, 0, -f.x)
	_put(gold, _box(Vector3(2.6, 1.0, 3.0)), at + Vector3(0, GROUND_Y + 0.5, 0), atan2(f.x, f.z))
	_put(gold, _sphere(1.1), at - f * 0.5 + Vector3(0, GROUND_Y + 1.9, 0), 0.0, Vector3(1.0, 1.0, 1.2))
	_put(gold, _sphere(0.95), at + f * 0.4 + Vector3(0, GROUND_Y + 2.4, 0), 0.0, Vector3(0.9, 1.25, 0.8))
	_put(mane, _sphere(1.0), at + f * 0.75 + Vector3(0, GROUND_Y + 3.5, 0))
	_put(gold, _sphere(0.62), at + f * 1.35 + Vector3(0, GROUND_Y + 3.4, 0), 0.0, Vector3(1.0, 0.95, 0.9))
	_put(gold, _sphere(0.3), at + f * 1.88 + Vector3(0, GROUND_Y + 3.25, 0), 0.0, Vector3(1.0, 0.8, 0.8))
	for sd: float in [-1.0, 1.0]:
		_put(eye, _sphere(0.1), at + f * 1.88 + s * sd * 0.25 + Vector3(0, GROUND_Y + 3.6, 0))
		_put(gold, _sphere(0.2), at + f * 1.1 + s * sd * 0.5 + Vector3(0, GROUND_Y + 4.0, 0))
		_put(gold, _capsule(0.28, 1.6), at + f * 1.15 + s * sd * 0.5 + Vector3(0, GROUND_Y + 1.6, 0), 0.0, Vector3.ONE, Vector3(0, 0, 0))
		_put(gold, _sphere(0.36), at + f * 1.35 + s * sd * 0.5 + Vector3(0, GROUND_Y + 1.15, 0), 0.0, Vector3(1.0, 0.7, 1.3))


func _decor_treasure_vault() -> void:
	# Deep in a domed vault: mountains of gold coins, open chests spilling jewels, golden lions
	# guarding a crown on its pedestal, torch-lit columns, crystals glinting in the rock walls and
	# coins strewn over the paving.
	var rock := _toon("tv_rock", Color("4a3c34"), 0.0)
	_put(rock, _lathe(PackedVector2Array([Vector2(0.0, 44.0), Vector2(22.0, 40.0), Vector2(34.0, 32.0), Vector2(40.0, 22.0), Vector2(41.0, 8.0), Vector2(41.0, -3.0)]), 48),
		Vector3(0, GROUND_Y, 0))
	var bump := _toon("tv_rock_bump", Color("5a4a3e"), 0.06)
	for k in 46:
		var a := TAU * k / 46.0 + _rng.randf() * 0.1
		var y := _rng.randf_range(0.0, 20.0)
		_put(bump, _sphere(_rng.randf_range(1.8, 3.4)), Vector3(cos(a), 0, sin(a)) * 39.6 + Vector3(0, GROUND_Y + y, 0), _rng.randf() * TAU, _vary(1.0, 0.8, 0.6))
	var crystals := [_glow("tv_crystal_r", Color("ff4a6a"), 1.4), _glow("tv_crystal_g", Color("4aff9a"), 1.4), _glow("tv_crystal_b", Color("5ab0ff"), 1.4)]
	for k in 14:
		var a := TAU * (k + 0.5) / 14.0
		var base := Vector3(cos(a), 0, sin(a)) * 37.5 + Vector3(0, GROUND_Y + _rng.randf_range(1.0, 12.0), 0)
		var inward := -Vector3(cos(a), 0, sin(a))
		for n in 4:
			var dir := (inward + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.2, 0.9), _rng.randf_range(-0.4, 0.4))).normalized()
			_put_along(crystals[k % 3], _cyl(0.0, 0.42, 1.8, 6), base + dir * 0.9, Vector3(dir.x, 0, dir.z).normalized(), acos(clampf(dir.y, -1.0, 1.0)))
	# Columns with torches.
	var stone := _toon("tv_stone", Color("8a7a62"), 0.06)
	var gold := _toon("tv_gold", Color("f0b830"), 0.06)
	var flame := _glow("tv_flame", Color("ffb040"), 2.0)
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		var at := Vector3(cos(a), 0, sin(a)) * 23.0
		if _in_front(at):
			continue
		_put(stone, _lathe(PackedVector2Array([Vector2(1.5, 0.0), Vector2(1.5, 0.6), Vector2(1.1, 0.8), Vector2(0.95, 9.0), Vector2(1.3, 9.4), Vector2(1.5, 10.0)]), 12), at + Vector3(0, GROUND_Y, 0))
		_put(gold, _torus(0.95, 1.2, 14), at + Vector3(0, GROUND_Y + 1.0, 0))
		var inward := -Vector3(cos(a), 0, sin(a))
		_put(_toon("tv_sconce", Color("3a2e26"), 0.04), _cyl(0.25, 0.12, 0.8, 6), at + inward * 1.3 + Vector3(0, GROUND_Y + 5.5, 0))
		_put(flame, _cyl(0.0, 0.32, 0.9, 6), at + inward * 1.3 + Vector3(0, GROUND_Y + 6.3, 0))
	# Mountains of coins with jewels in them.
	var coin_tops := _toon("tv_coin", Color("ffd84a"), 0.04)
	var jewels := [_toon("tv_ruby", Color("e8243e"), 0.04), _toon("tv_emerald", Color("27c98f"), 0.04), _toon("tv_sapphire", Color("2f6bd8"), 0.04)]
	for at in _ring(10, 15.0, 30.0):
		if _in_front(at) or not _off_tables(at, 3.0) or (absf(at.x) < 9.5 and at.z < -10.0):
			continue
		var r := _rng.randf_range(2.8, 5.0)
		var h := r * _rng.randf_range(0.5, 0.75)
		_put(gold, _lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.8, h * 0.4), Vector2(r * 0.45, h * 0.85), Vector2(0.0, h)]), 14), at + Vector3(0, GROUND_Y, 0))
		for n in 14:
			var a := _rng.randf() * TAU
			var t := _rng.randf_range(0.15, 0.85)
			var p := at + Vector3(cos(a) * r * (1.0 - t), GROUND_Y + h * t * 1.05, sin(a) * r * (1.0 - t))
			_put(coin_tops, _cyl(0.32, 0.32, 0.06, 10), p, 0.0, Vector3.ONE, Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.6, 0.6)))
		for n in 3:
			var a := _rng.randf() * TAU
			_put(jewels[n % 3], _cyl(0.0, 0.3, 0.42, 6), at + Vector3(cos(a) * r * 0.5, GROUND_Y + h * 0.55, sin(a) * r * 0.5), 0.0, Vector3.ONE, Vector3(PI, 0, 0))
	# Open treasure chests.
	var wood := _toon("tv_chest", Color("8a4a2a"), 0.05)
	var glint := _glow("tv_glint", Color("ffe070"), 1.6)
	for at: Vector3 in [Vector3(-14.0, 0, -8.5), Vector3(14.5, 0, -9.5), Vector3(-9.0, 0, 12.5)]:
		var f := Vector3(-at.x, 0, -at.z).normalized()
		var s := Vector3(f.z, 0, -f.x)
		var yaw := atan2(f.x, f.z)
		_put(wood, _box(Vector3(2.0, 1.1, 1.3)), at + Vector3(0, GROUND_Y + 0.55, 0), yaw)
		for x: float in [-0.7, 0.7]:
			_put(gold, _box(Vector3(0.16, 1.14, 1.34)), at + s * x + Vector3(0, GROUND_Y + 0.55, 0), yaw)
		_put(glint, _box(Vector3(1.8, 0.1, 1.1)), at + Vector3(0, GROUND_Y + 1.12, 0), yaw)
		_put(wood, _box(Vector3(2.0, 0.9, 0.18)), at - f * 0.75 + Vector3(0, GROUND_Y + 1.5, 0), yaw, Vector3.ONE, Vector3(-0.35, 0, 0))
		for n in 5:
			_put(jewels[n % 3], _sphere(0.16), at + s * (-0.6 + n * 0.3) + Vector3(0, GROUND_Y + 1.22, 0.0) + f * (n % 2) * 0.2)
		for n in 6:
			_put(coin_tops, _cyl(0.25, 0.25, 0.05, 10), at + f * (0.9 + n * 0.25) + s * _rng.randf_range(-0.6, 0.6) + Vector3(0, GROUND_Y + 0.03, 0))
	# The crown on its pedestal, guarded by two golden lions.
	var throne := Vector3(0.0, 0, -27.0)
	_put(stone, _box(Vector3(9.0, 0.6, 6.0)), throne + Vector3(0, GROUND_Y + 0.3, 0))
	_put(_toon("tv_carpet", Color("b81d3a"), 0.0), _box(Vector3(3.0, 0.05, 14.0)), throne + Vector3(0, GROUND_Y + 0.02, 8.0))
	_put(stone, _lathe(PackedVector2Array([Vector2(1.3, 0.0), Vector2(1.2, 0.4), Vector2(0.8, 0.6), Vector2(0.7, 3.0), Vector2(1.2, 3.3), Vector2(1.2, 3.5), Vector2(0.0, 3.5)]), 12),
		throne + Vector3(0, GROUND_Y + 0.6, 0))
	_put(_toon("tv_cushion", Color("8a1f4a"), 0.04), _box(Vector3(1.8, 0.4, 1.8)), throne + Vector3(0, GROUND_Y + 4.3, 0))
	var crown := throne + Vector3(0, GROUND_Y + 4.55, 0)
	_put(gold, _cyl(0.85, 0.75, 0.6, 16), crown + Vector3(0, 0.3, 0))
	for k in 8:
		var a := TAU * k / 8.0
		_put(gold, _cyl(0.0, 0.22, 0.75, 5), crown + Vector3(cos(a) * 0.78, 0.95, sin(a) * 0.78))
		_put(jewels[k % 3], _sphere(0.12), crown + Vector3(cos(a) * 0.86, 0.3, sin(a) * 0.86))
		_put(_glow("tv_pearl", Color("fff6e0"), 1.4), _sphere(0.09), crown + Vector3(cos(a) * 0.78, 1.36, sin(a) * 0.78))
	_put(glint, _sphere(0.35), crown + Vector3(0, 0.75, 0))
	var mane := _toon("tv_mane", Color("d89a20"), 0.06)
	var eye := _toon("tv_eye", Color("3a2410"), 0.0)
	_gold_lion(throne + Vector3(-6.0, 0, 3.0), throne + Vector3(-6.0, 0, 30.0), gold, mane, eye)
	_gold_lion(throne + Vector3(6.0, 0, 3.0), throne + Vector3(6.0, 0, 30.0), gold, mane, eye)
	# Coins scattered by the table.
	for at in _arc_ring(18, 8.0, 13.0, 0.0, TAU):
		_put(coin_tops, _cyl(0.28, 0.28, 0.05, 10), at + Vector3(0, GROUND_Y + 0.03, 0))


func _particles(preset: String) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(20.0, 0.5, 20.0)
	p.direction = Vector3.UP
	p.spread = 20.0
	p.gravity = Vector3.ZERO
	var quad := QuadMesh.new()
	var additive := false
	var texture := _dot_texture()
	var colors := Gradient.new()
	match preset:
		"embers":
			p.amount = 130
			p.lifetime = 5.0
			p.position.y = GROUND_Y + 0.2
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 2.0
			p.gravity = Vector3(0.3, 0.25, 0.0)
			quad.size = Vector2(0.14, 0.14)
			additive = true
			colors.set_color(0, Color(1.0, 0.75, 0.3, 1.0))
			colors.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
		"petals":
			p.amount = 110
			p.lifetime = 9.0
			p.position.y = 8.0
			p.direction = Vector3(1.0, -1.0, 0.3)
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 1.1
			p.gravity = Vector3(0.0, -0.25, 0.0)
			p.angular_velocity_min = -120.0
			p.angular_velocity_max = 120.0
			p.angle_min = 0.0
			p.angle_max = 360.0
			quad.size = Vector2(0.2, 0.12)
			colors.set_color(0, Color("ffc6dd"))
			colors.set_color(1, Color(1.0, 0.7, 0.85, 0.0))
		"snow":
			p.amount = 140
			p.lifetime = 9.0
			p.position.y = 8.5
			p.direction = Vector3(0.2, -1.0, 0.1)
			p.initial_velocity_min = 0.6
			p.initial_velocity_max = 1.2
			p.gravity = Vector3(0.0, -0.2, 0.0)
			quad.size = Vector2(0.12, 0.12)
			colors.set_color(0, Color(1, 1, 1, 0.95))
			colors.set_color(1, Color(1, 1, 1, 0.0))
		"sparks":
			p.amount = 100
			p.lifetime = 6.0
			p.position.y = GROUND_Y + 0.5
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.9
			p.spread = 60.0
			quad.size = Vector2(0.1, 0.1)
			additive = true
			colors.set_color(0, Color("19f0ff"))
			colors.set_color(1, Color(1.0, 0.24, 0.82, 0.0))
		"dust":
			p.amount = 70
			p.lifetime = 7.0
			p.position.y = GROUND_Y + 1.2
			p.emission_box_extents = Vector3(20.0, 1.2, 20.0)
			p.direction = Vector3(1.0, 0.1, 0.2)
			p.initial_velocity_min = 0.6
			p.initial_velocity_max = 1.4
			quad.size = Vector2(0.16, 0.16)
			colors.set_color(0, Color(0.95, 0.8, 0.55, 0.6))
			colors.set_color(1, Color(0.95, 0.8, 0.55, 0.0))
		"bubbles":
			p.amount = 90
			p.lifetime = 7.0
			p.position.y = GROUND_Y + 0.2
			p.initial_velocity_min = 0.6
			p.initial_velocity_max = 1.3
			p.gravity = Vector3(0.0, 0.15, 0.0)
			quad.size = Vector2(0.2, 0.2)
			texture = _ring_texture()
			colors.set_color(0, Color(1, 1, 1, 0.85))
			colors.set_color(1, Color(0.8, 0.95, 1.0, 0.0))
		"sprinkles":
			p.amount = 110
			p.lifetime = 8.0
			p.position.y = 8.0
			p.direction = Vector3(0.1, -1.0, 0.0)
			p.initial_velocity_min = 0.7
			p.initial_velocity_max = 1.3
			p.gravity = Vector3(0.0, -0.25, 0.0)
			p.angle_min = 0.0
			p.angle_max = 360.0
			p.angular_velocity_min = -90.0
			p.angular_velocity_max = 90.0
			quad.size = Vector2(0.06, 0.2)
			texture = null
			var palette := Gradient.new()
			palette.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			palette.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
			palette.colors = PackedColorArray([Color("ff5a8a"), Color("5ac8ff"), Color("ffd23f"), Color("7fe0a8")])
			p.color_initial_ramp = palette
			colors.set_color(0, Color(1, 1, 1, 1))
			colors.set_color(1, Color(1, 1, 1, 0.0))
		"fireflies":
			p.amount = 70
			p.lifetime = 6.0
			p.position.y = GROUND_Y + 1.0
			p.emission_box_extents = Vector3(18.0, 1.0, 18.0)
			p.spread = 180.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.4
			quad.size = Vector2(0.14, 0.14)
			additive = true
			colors.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
			colors.colors = PackedColorArray([Color(0.8, 1.0, 0.3, 0.0), Color(0.85, 1.0, 0.35, 1.0), Color(0.8, 1.0, 0.3, 0.0)])
		"wisps":
			p.amount = 60
			p.lifetime = 7.0
			p.position.y = GROUND_Y + 0.4
			p.initial_velocity_min = 0.2
			p.initial_velocity_max = 0.6
			p.spread = 40.0
			quad.size = Vector2(0.28, 0.28)
			additive = true
			colors.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
			colors.colors = PackedColorArray([Color(0.6, 1.0, 0.9, 0.0), Color(0.65, 1.0, 0.92, 0.7), Color(0.7, 0.6, 1.0, 0.0)])
		"sparkles":
			p.amount = 60
			p.lifetime = 4.0
			p.position.y = 2.5
			p.emission_box_extents = Vector3(18.0, 2.5, 18.0)
			p.spread = 180.0
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.2
			quad.size = Vector2(0.12, 0.12)
			additive = true
			colors.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
			colors.colors = PackedColorArray([Color(1, 0.95, 0.6, 0.0), Color(1, 0.98, 0.8, 1.0), Color(1, 0.95, 0.6, 0.0)])
		"mist":
			# Slow banks of mist drifting round the valley, kept off the table.
			p.amount = 26
			p.lifetime = 16.0
			p.position.y = GROUND_Y + 2.5
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = 46.0
			p.emission_ring_inner_radius = 17.0
			p.emission_ring_height = 3.0
			p.direction = Vector3(1.0, 0.0, 0.3)
			p.spread = 15.0
			p.initial_velocity_min = 0.25
			p.initial_velocity_max = 0.6
			quad.size = Vector2(10.0, 3.2)
			texture = _dot_texture()
			colors.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
			colors.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)])
		"confetti":
			p.amount = 120
			p.lifetime = 8.0
			p.position.y = 9.0
			p.direction = Vector3(0.15, -1.0, 0.0)
			p.initial_velocity_min = 0.6
			p.initial_velocity_max = 1.2
			p.gravity = Vector3(0.0, -0.2, 0.0)
			p.angle_min = 0.0
			p.angle_max = 360.0
			p.angular_velocity_min = -200.0
			p.angular_velocity_max = 200.0
			quad.size = Vector2(0.15, 0.1)
			texture = null
			var party := Gradient.new()
			party.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			party.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
			party.colors = PackedColorArray([Color("ff3d7f"), Color("ffcf3f"), Color("2fb8ff"), Color("27c98f"), Color("ff8a1f")])
			p.color_initial_ramp = party
			colors.set_color(0, Color(1, 1, 1, 1))
			colors.set_color(1, Color(1, 1, 1, 0.0))
		"sky_lanterns":
			# Paper sky lanterns drifting up round the street, kept off the table.
			p.amount = 40
			p.lifetime = 14.0
			p.position.y = GROUND_Y + 6.0
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = 40.0
			p.emission_ring_inner_radius = 14.0
			p.emission_ring_height = 4.0
			p.spread = 12.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 0.9
			quad.size = Vector2(0.45, 0.55)
			additive = true
			colors.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
			colors.colors = PackedColorArray([Color(1.0, 0.6, 0.25, 0.0), Color(1.0, 0.72, 0.35, 1.0), Color(1.0, 0.55, 0.2, 0.9), Color(1.0, 0.5, 0.2, 0.0)])
		"fireworks":
			# Sparks falling from the bursts over the skyline.
			p.amount = 90
			p.lifetime = 3.0
			p.position = Vector3(0.0, 15.0, -58.0)
			p.emission_box_extents = Vector3(50.0, 6.0, 22.0)
			p.direction = Vector3.DOWN
			p.spread = 60.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 1.6
			p.gravity = Vector3(0.0, -0.8, 0.0)
			quad.size = Vector2(0.35, 0.35)
			additive = true
			var sparks := Gradient.new()
			sparks.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
			sparks.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
			sparks.colors = PackedColorArray([Color("ff4f9a"), Color("ffcf3f"), Color("4de8ff"), Color("8cff6a"), Color("c87aff")])
			p.color_initial_ramp = sparks
			colors.offsets = PackedFloat32Array([0.0, 0.1, 1.0])
			colors.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
		"stardust":
			p.amount = 90
			p.lifetime = 6.0
			p.position.y = 0.0
			p.emission_box_extents = Vector3(22.0, 6.0, 22.0)
			p.spread = 180.0
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.25
			quad.size = Vector2(0.1, 0.1)
			additive = true
			colors.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
			colors.colors = PackedColorArray([Color(0.8, 0.85, 1.0, 0.0), Color(0.9, 0.9, 1.0, 1.0), Color(0.8, 0.85, 1.0, 0.0)])
	p.color_ramp = colors
	p.preprocess = p.lifetime
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true  # Without it, unspawned particles draw as squares and size curves are ignored.
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if texture != null:
		m.albedo_texture = texture
	quad.material = m
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


# --- Mesh building helpers --------------------------------------------------------------------

## Registers a toon colour. All toon decor sharing an outline width lands in one vertex-coloured
## mesh (one draw call plus its ink outline pass), however many colours an arena uses.
func _toon(key: String, color: Color, grow := 0.06, _shine := 0.0) -> String:
	var bucket := "toon_%d" % roundi(grow * 100.0)
	if not _groups.has(bucket):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.roughness = 0.5
		if grow > 0.0:
			var ink := StandardMaterial3D.new()
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ink.cull_mode = BaseMaterial3D.CULL_FRONT
			ink.albedo_color = INK
			ink.grow = true
			ink.grow_amount = grow
			m.next_pass = ink
		_groups[bucket] = _new_bucket(m)
	_keys[key] = {"bucket": bucket, "color": color}
	return key


## Registers an unshaded glowing colour; `energy` above 1 blooms with the environment glow.
func _glow(key: String, color: Color, energy := 1.6) -> String:
	var bucket := "glow_%d" % roundi(energy * 10.0)
	if not _groups.has(bucket):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_color = Color(energy, energy, energy)
		_groups[bucket] = _new_bucket(m)
	_keys[key] = {"bucket": bucket, "color": color}
	return key


func _new_bucket(material: Material) -> Dictionary:
	return {"material": material, "verts": PackedVector3Array(), "normals": PackedVector3Array(),
		"colors": PackedColorArray(), "indices": PackedInt32Array()}


func _put(key: String, mesh: Mesh, at: Vector3, yaw := 0.0, size := Vector3.ONE, tilt := Vector3.ZERO) -> void:
	var basis := Basis.from_euler(Vector3(tilt.x, yaw, tilt.z)) * Basis.from_scale(size)
	_append(key, mesh, Transform3D(basis, at))


## Like _put, but tips the mesh's up axis `angle` radians toward the horizontal direction `out`
## (cactus arms, branches).
func _put_along(key: String, mesh: Mesh, at: Vector3, out: Vector3, angle: float) -> void:
	var axis := Vector3.UP.cross(out).normalized()
	_append(key, mesh, Transform3D(Basis(axis, angle), at))


func _append(key: String, mesh: Mesh, xf: Transform3D) -> void:
	_note_footprint(xf * mesh.get_aabb())
	var info: Dictionary = _keys[key]
	var bucket: Dictionary = _groups[info["bucket"]]
	var arrays := mesh.surface_get_arrays(0)
	var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var src_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var src_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var normal_basis := xf.basis.inverse().transposed()
	var base: int = bucket["verts"].size()
	var verts: PackedVector3Array = bucket["verts"]
	var normals: PackedVector3Array = bucket["normals"]
	var colors: PackedColorArray = bucket["colors"]
	var indices: PackedInt32Array = bucket["indices"]
	var color: Color = info["color"]
	for i in src_verts.size():
		verts.append(xf * src_verts[i])
		normals.append((normal_basis * src_normals[i]).normalized())
		colors.append(color)
	if src_indices.is_empty():
		for i in src_verts.size():
			indices.append(base + i)
	else:
		for index in src_indices:
			indices.append(base + index)
	bucket["verts"] = verts
	bucket["normals"] = normals
	bucket["colors"] = colors
	bucket["indices"] = indices


## Footprints (XZ rects, board space) of the arena's props near the board: table decors stay off them.
func keep_out() -> Array:
	return _keep_out


func _note_footprint(box: AABB) -> void:
	if box.end.y < GROUND_Y + 0.05 or box.size.x > 30.0 or box.size.z > 30.0:
		return  # Flat on the ground (paths, rugs) or a huge backdrop.
	var rect := Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))
	if rect.intersects(KEEP_OUT_AREA):
		_keep_out.append(rect.grow(0.05))


func _commit_decor() -> void:
	for name_key: String in _groups:
		var bucket: Dictionary = _groups[name_key]
		var verts: PackedVector3Array = bucket["verts"]
		if verts.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = bucket["normals"]
		arrays[Mesh.ARRAY_COLOR] = bucket["colors"]
		arrays[Mesh.ARRAY_INDEX] = bucket["indices"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var instance := MeshInstance3D.new()
		instance.name = name_key
		instance.mesh = mesh
		instance.material_override = bucket["material"]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(instance)
	_groups.clear()
	_keys.clear()


## `count` ground positions spread around a ring between r_min and r_max (deterministic per arena).
func _ring(count: int, r_min: float, r_max: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var offset := _rng.randf() * TAU
	for i in count:
		var a := offset + TAU * (i + _rng.randf_range(-0.3, 0.3)) / count
		var r := _rng.randf_range(r_min, r_max)
		out.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
	return out


func _vary(base: float, height: float, depth: float) -> Vector3:
	return Vector3(base * _rng.randf_range(0.7, 1.3), height * _rng.randf_range(0.7, 1.3), depth * _rng.randf_range(0.7, 1.3))


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	return m


func _cyl(top: float, bottom: float, height: float, segments := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return m


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = maxf(height, radius * 2.0)
	m.radial_segments = 10
	m.rings = 4
	return m


func _torus(inner: float, outer: float, rings := 24) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = rings
	m.ring_segments = 8
	return m


static var _textures: Dictionary = {}


func _dot_texture() -> Texture2D:
	if not _textures.has("dot"):
		_textures["dot"] = _radial(PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)]), PackedFloat32Array([0.0, 0.45, 1.0]))
	return _textures["dot"]


func _ring_texture() -> Texture2D:
	if not _textures.has("ring"):
		_textures["ring"] = _radial(PackedColorArray([Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.15), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]),
			PackedFloat32Array([0.0, 0.6, 0.82, 1.0]))
	return _textures["ring"]


static func _radial(colors: PackedColorArray, offsets: PackedFloat32Array) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = offsets
	gradient.colors = colors
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	return tex
