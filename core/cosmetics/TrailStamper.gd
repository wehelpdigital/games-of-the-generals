class_name TrailStamper
extends Node3D
## Leaves stamps along a moving piece's real path: footprints and tyre tracks turned the way the
## piece travels, a ribbon of short segments that follows its height, flowers that pop up, chalk
## dashes ending in an arrowhead, or see-through copies of the piece itself. TrailFX starts one per
## move (style key "stamp"); it rides on the piece's rig, keeps its stamps in world space (one
## MultiMesh, so a whole trail is one draw call) and frees itself once the last stamp has faded.
##
## Stamp keys: sprite, mode ("flat" on the board, "upright" a wall along the path, "standing" a
## sprite that always faces the camera), size (Vector2: across, along; for upright: along, tall),
## stride (distance between stamps), side (left/right step offset), life, colors (cycled per
## stamp), cycle (stamps per colour cycle: colours blend along the path), rainbow, additive, grow
## (Vector2: scale at birth, at the end), pop (overshoot at birth), fade_in, jitter (random turn,
## degrees), spin (any turn), height (over the board, or over the rig with follow), follow (ride
## at the rig's height), wave (upright: up/down wave along the path), wobble (width varies along
## the path), end (a sprite stamped where the move stops), end_size, ghost (copies of the piece).

const POOL := 48

var style: Dictionary = {}
var duration := 0.4
var slug := ""  ## The TrailFX style; the stamps clear if the piece changes trail meanwhile.

var _rig: Node3D
var _ground: Node3D
var _owned := false  # Started as the piece's own trail (not a move style's stream).
var _mesh: MultiMeshInstance3D
var _end: MultiMeshInstance3D
var _time := 0.0
var _last := Vector3.ZERO
var _last_dir := Vector3.FORWARD
var _travel := 0.0  # Distance since the last stamp.
var _count := 0
var _started := false
var _ended := false
var _born := PackedFloat32Array()
var _base: Array[Transform3D] = []
var _colors := PackedColorArray()
var _dead := PackedByteArray()
var _ghosts: Array = []  # [MeshInstance3D, StandardMaterial3D, born, colour]

static var _ghost_materials: Dictionary = {}
static var _quads: Dictionary = {}


static func start(rig: Node3D, settings: Dictionary, seconds: float, trail := "") -> TrailStamper:
	var stamper := TrailStamper.new()
	stamper.name = "TrailStamper"
	stamper.style = settings
	stamper.duration = seconds
	stamper.slug = trail
	rig.add_child(stamper)
	return stamper


func _ready() -> void:
	_rig = get_parent() as Node3D
	var piece := _rig.get_parent() as Node3D
	_ground = piece if piece is Piece3D else _rig
	_owned = piece is Piece3D and slug != "" and (piece as Piece3D).trail_style == slug
	_born.resize(POOL)
	_base.resize(POOL)
	_colors.resize(POOL)
	_dead.resize(POOL)
	if not style.get("ghost", false):
		_mesh = _layer(str(style.get("sprite", "dot")), POOL)
		if style.has("end"):
			_end = _layer(str(style["end"]), 1)


func _layer(sprite: String, count: int) -> MultiMeshInstance3D:
	var mode: String = style.get("mode", "flat")
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = _quad(mode)
	multi.instance_count = count
	for i in count:
		multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		multi.set_instance_color(i, Color(1, 1, 1, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = _material(sprite, mode, style.get("additive", false))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = true
	node.custom_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 6, 16))
	add_child(node)
	node.global_transform = Transform3D.IDENTITY
	return node


static func _quad(mode: String) -> Mesh:
	if not _quads.has(mode):
		if mode == "flat":
			var plane := PlaneMesh.new()
			plane.size = Vector2.ONE
			_quads[mode] = plane
		else:
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE
			if mode == "standing":
				quad.center_offset = Vector3(0.0, 0.5, 0.0)  # Grows up from the board.
			_quads[mode] = quad
	return _quads[mode]


static func _material(sprite: String, mode: String, additive: bool) -> StandardMaterial3D:
	if mode != "standing":
		return FxSprites.flat_material(sprite, additive)
	var key := "standing/%s/%s" % [sprite, additive]
	if not _ghost_materials.has(key):
		var m := FxSprites.flat_material(sprite, additive).duplicate() as StandardMaterial3D
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.billboard_keep_scale = true
		_ghost_materials[key] = m
	return _ghost_materials[key]


func _process(delta: float) -> void:
	if _owned and (_ground as Piece3D).trail_style != slug:
		queue_free()  # A new trail was put on: this one's stamps go at once.
		return
	_time += delta
	var at := _anchor()
	if not _started:
		_started = true
		_last = at
	elif _time <= duration + 0.05:
		var step := at - _last
		step.y = 0.0
		var length := step.length()
		if length > 1.5:
			_last = at  # A jump (teleport style): no stamps across the gap.
		elif length > 0.0001:
			var dir := step / length
			_last_dir = dir
			var stride: float = style.get("stride", 0.2)
			var walked := 0.0
			while _travel + (length - walked) >= stride:
				var need := stride - _travel
				walked += need
				_travel = 0.0
				var spot := _last + dir * walked
				spot.y = at.y
				_stamp(spot, dir)
			_travel += length - walked
			_last = at
	elif not _ended:
		_ended = true
		if _end != null:
			_stamp_end(_last, _last_dir)
	_update()
	var life: float = style.get("life", 1.2)
	if _ended and _time > duration + life + 0.3:
		queue_free()


## Where stamps go: on the board under the piece, or at the rig's height for ribbons.
func _anchor() -> Vector3:
	var p := _ground.global_position
	if style.get("follow", false):
		p.y = _rig.global_position.y
	return p


func _stamp(spot: Vector3, dir: Vector3) -> void:
	var i := _count % POOL
	var mode: String = style.get("mode", "flat")
	var size: Vector2 = style.get("size", Vector2(0.2, 0.2))
	var side: float = style.get("side", 0.0)
	var right := Vector3(-dir.z, 0.0, dir.x)
	var pos := spot + right * side * (1.0 if _count % 2 == 0 else -1.0)
	pos.y += style.get("height", 0.012 if mode == "flat" else 0.0)
	if style.has("wave"):
		pos.y += float(style["wave"]) * sin(_count * 0.9)
	var width := size.x * (1.0 + float(style.get("wobble", 0.0)) * sin(_count * 0.7))
	if style.get("ghost", false):
		_ghost(_count)
		_count += 1
		return
	var basis: Basis
	match mode:
		"flat":
			basis = Basis.looking_at(dir, Vector3.UP)
			var turn: float = style.get("jitter", 0.0)
			if style.get("spin", false):
				turn = 180.0
			if turn > 0.0:
				basis = basis.rotated(Vector3.UP, deg_to_rad(randf_range(-turn, turn)))
			basis = basis.scaled_local(Vector3(width, 1.0, size.y))
		"upright":
			var x := dir
			var y := Vector3.UP
			basis = Basis(x, y, x.cross(y)).scaled_local(Vector3(size.x, width if style.has("wobble") else size.y, 1.0))
		_:
			basis = Basis.from_scale(Vector3(width, size.y, 1.0))
	_base[i] = Transform3D(basis, pos)
	_born[i] = _time
	_colors[i] = _color(_count)
	_dead[i] = 0
	_count += 1


func _stamp_end(spot: Vector3, dir: Vector3) -> void:
	var size: float = style.get("end_size", 0.3)
	var basis := Basis.looking_at(dir, Vector3.UP).scaled_local(Vector3(size, 1.0, size))
	var pos := spot - dir * 0.36 + Vector3(0.0, 0.014, 0.0)  # Just short of the piece, pointing at it.
	_end.set_meta("born", _time)
	_end.set_meta("base", Transform3D(basis, pos))


func _color(index: int) -> Color:
	var colors: Array = style.get("colors", [Color.WHITE])
	if style.get("rainbow", false):
		return Color.from_hsv(fposmod(index * 0.045, 1.0), 0.7, 1.0, (colors[0] as Color).a)
	if style.has("cycle") and colors.size() > 1:
		var t := fposmod(index / float(style["cycle"]), 1.0) * colors.size()
		var a: Color = colors[int(t) % colors.size()]
		var b: Color = colors[(int(t) + 1) % colors.size()]
		return a.lerp(b, t - floorf(t))
	return colors[index % colors.size()]


## Fade and grow every live stamp.
func _update() -> void:
	var life: float = style.get("life", 1.2)
	var grow: Vector2 = style.get("grow", Vector2.ONE)
	var pop: float = style.get("pop", 0.0)
	var fade_in: float = style.get("fade_in", 0.08)
	if _mesh != null:
		var multi := _mesh.multimesh
		for i in mini(_count, POOL):
			var k := (_time - _born[i]) / life
			if k > 1.0:
				if _dead[i] == 0:
					multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), _base[i].origin))
					_dead[i] = 1
				continue
			var s := lerpf(grow.x, grow.y, k)
			if pop > 0.0:
				s *= minf(1.0, k * 8.0) * (1.0 + pop * sin(clampf(k * 8.0, 0.0, 1.0) * PI))
			var alpha := _colors[i].a * minf(1.0, k / maxf(fade_in, 0.001)) * (1.0 - smoothstep(0.55, 1.0, k))
			var t := _base[i]
			multi.set_instance_transform(i, Transform3D(t.basis.scaled_local(Vector3.ONE * maxf(s, 0.001)), t.origin))
			multi.set_instance_color(i, Color(_colors[i], alpha))
	if _end != null and _end.has_meta("born"):
		var k := (_time - float(_end.get_meta("born"))) / (life + 0.4)
		var t: Transform3D = _end.get_meta("base")
		var s := minf(1.0, k * 6.0) * (1.0 + 0.25 * sin(clampf(k * 6.0, 0.0, 1.0) * PI))
		_end.multimesh.set_instance_transform(0, Transform3D(t.basis.scaled_local(Vector3.ONE * maxf(s, 0.001)), t.origin))
		var c: Color = (style.get("colors", [Color.WHITE]) as Array)[0]
		_end.multimesh.set_instance_color(0, Color(c, c.a * (1.0 - smoothstep(0.6, 1.0, k))))
	for g: Array in _ghosts:
		var k := (_time - float(g[2])) / life
		var c: Color = g[3]
		(g[1] as StandardMaterial3D).albedo_color = Color(c, c.a * (1.0 - clampf(k, 0.0, 1.0)))
		if k >= 1.0 and is_instance_valid(g[0]):
			(g[0] as Node).queue_free()


## Afterimages: a see-through copy of the piece's body where it is now, fading out.
func _ghost(index: int) -> void:
	var body: MeshInstance3D = null
	for node: Node in _rig.find_children("*", "MeshInstance3D", true, false):
		if node.get_parent() != _rig and (node as MeshInstance3D).mesh != null:
			body = node
			break
	if body == null:
		return
	var colors: Array = style.get("colors", [Color(0.4, 0.9, 1.0, 0.5)])
	var c: Color = colors[index % colors.size()]
	var material := _ghost_base(style.get("additive", true)).duplicate() as StandardMaterial3D
	material.albedo_color = c
	var copy := MeshInstance3D.new()
	copy.mesh = body.mesh
	copy.material_override = material
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.top_level = true
	add_child(copy)
	copy.global_transform = body.global_transform
	_ghosts.append([copy, material, _time, c])


static func _ghost_base(additive: bool) -> StandardMaterial3D:
	var key := "ghost/%s" % additive
	if not _ghost_materials.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_BACK
		m.render_priority = 1
		if additive:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ghost_materials[key] = m
	return _ghost_materials[key]
