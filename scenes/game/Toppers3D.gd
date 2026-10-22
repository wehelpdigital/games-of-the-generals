class_name Toppers3D
extends Node3D
## Up to nine table toppers beside one player's half of the board, each on a little pedestal
## bolted to the board frame (outside the playing area, so they never cover a cell): anywhere along
## the left and right rims and behind the back row (ToppersLibrary.RIMS). Built from the loadout's
## `toppers` value ({slots: [{kind, slug, zone, t, flag?}]}); both players see both sets. The ones
## behind the back row shrink while the owner's camera looks low across them, so they never hide
## that player's back row. Meshes and materials are shared between toppers. Toy
## parts animate here (ToppersLibrary "anim" metas); flag cloth waves in its shader. Cloths read
## the right way round from both sides: the back face shows a copy with the picture and emblem
## pre-flipped (national flags show their true mirror image, like real ones).

const TOY_SCALE := 1.3
const BACK_ROW_Z := 3.92  ## The owner's back row (board-local z), whose pieces the back spots must not hide.
const PIECE_FOOT := 0.12  ## Where the back row's pieces stand: a back topper stays below the sightline to it.

var side := Ranks.WHITE

var _key := ""
var _theme := CosmeticLibrary.DEFAULT_BOARD
var _pedestals: Array[MeshInstance3D] = []
var _anims: Array[Dictionary] = []  # {node, anim, base}
var _backs: Array[Dictionary] = []  # Back-edge toppers: {node, spot: Vector3, height, holder}
var _holders: Array[Node3D] = []  # One per slot, in the loadout's order.
var _slots: Array = []  # The sanitised slots they show.
var _logo_url := ""
var _local_images := false
var _time := 0.0

static var _pedestal_geo: Dictionary
static var _cloths: Dictionary = {}  # form -> PlaneMesh


## Rebuilds the toppers when anything changed. `local_images`: flags may show pictures saved only
## on this device (the player's own side, before or without an upload).
func configure(for_side: String, config: Dictionary, guild_logo_url: String, local_images: bool, theme: String) -> void:
	_theme = theme
	var key := JSON.stringify([for_side, config, guild_logo_url, local_images])
	if key == _key:
		set_board_theme(theme)
		return
	_key = key
	side = for_side
	rotation.y = 0.0 if side == Ranks.WHITE else PI
	for child in get_children():
		child.queue_free()
	_anims.clear()
	_pedestals.clear()
	_backs.clear()
	_holders.clear()
	_logo_url = guild_logo_url
	_local_images = local_images
	_slots = ToppersLibrary.sanitize(config)["slots"]
	for slot: Dictionary in _slots:
		_holders.append(_build_slot(slot, guild_logo_url, local_images))


## Moves a placed topper while it's dragged (My Board), without rebuilding the others; one that
## changes rim is rebuilt to face its new side. The loadout saves the place on drop.
func move_slot(index: int, zone: String, t: float) -> void:
	if index < 0 or index >= _holders.size() or not is_instance_valid(_holders[index]):
		return
	var slot: Dictionary = _slots[index]
	if str(slot["zone"]) != zone:
		slot["zone"] = zone
		slot["t"] = t
		var old := _holders[index]
		_backs = _backs.filter(func(entry: Dictionary) -> bool: return entry["holder"] != old)
		_anims = _anims.filter(func(entry: Dictionary) -> bool: return is_instance_valid(entry["node"]) and not old.is_ancestor_of(entry["node"]))
		old.queue_free()
		_holders[index] = _build_slot(slot, _logo_url, _local_images)
		return
	slot["t"] = t
	var p := ToppersLibrary.rim_point(zone, t)
	_holders[index].position = Vector3(p.x, Board3D.FRAME_TOP, p.z)
	for entry in _backs:
		if entry["holder"] == _holders[index]:
			entry["spot"] = p


## Where slot `index` stands, in this side's local space (for picking it with the pointer).
func slot_position(index: int) -> Vector3:
	return _holders[index].position if index >= 0 and index < _holders.size() and is_instance_valid(_holders[index]) else Vector3.ZERO


func slot_count() -> int:
	return _holders.size()


func set_board_theme(slug: String) -> void:
	_theme = slug
	for pedestal in _pedestals:
		if is_instance_valid(pedestal):
			pedestal.set_surface_override_material(0, CosmeticLibrary.board_material(_theme, "frame"))


func _process(delta: float) -> void:
	_time += delta
	for entry in _anims:
		var node: Node3D = entry["node"]
		if is_instance_valid(node):
			node.transform = entry["base"] * _pose(entry["anim"])
	if not _backs.is_empty():
		_duck_back_toppers(delta)


## Behind your own back row, a topper sits between your camera and your pieces. While the camera
## looks low across it (tilted toward eye level), it shrinks to stay under the line of sight from
## the camera to the foot of the back row (vanishing if it must), and grows back as the view rises.
## The other player's camera never looks across them, so for them they stay full size.
func _duck_back_toppers(delta: float) -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := to_local(camera.global_position) if camera != null else Vector3(0, 99, 99)
	var w := 1.0 - exp(-10.0 * delta)
	for entry in _backs:
		var node: Node3D = entry["node"]
		if not is_instance_valid(node):
			continue
		var spot: Vector3 = entry["spot"]
		var target := 1.0
		if eye.z > spot.z + 0.2:  # Our camera, behind the back edge.
			# Height of the sightline from the eye to the back row's feet, where the topper stands.
			var over := PIECE_FOOT + (eye.y - PIECE_FOOT) * (spot.z - BACK_ROW_Z) / maxf(eye.z - BACK_ROW_Z, 0.01)
			target = clampf((over - Board3D.FRAME_TOP - 0.05) / float(entry["height"]), 0.0, 1.0)
		var scale := lerpf(node.scale.x, target, w)
		node.scale = Vector3.ONE * maxf(scale, 0.001)
		node.visible = scale > 0.05


func _build_slot(slot: Dictionary, guild_logo_url: String, local_images: bool) -> Node3D:
	var spot := ToppersLibrary.slot_point(slot)
	var back := ToppersLibrary.is_back_zone(str(slot["zone"]))
	var outward := signf(spot.x) if spot.x != 0.0 else 1.0
	var holder := Node3D.new()
	holder.position = Vector3(spot.x, Board3D.FRAME_TOP, spot.z)
	add_child(holder)
	_add_pedestal(holder, outward, back)

	var slug: String = slot["slug"]
	var toy := ToppersLibrary.create(slug)
	if back:  # A node of its own to shrink, so the toy keeps its own scale.
		var duck := Node3D.new()
		holder.add_child(duck)
		duck.add_child(toy)
		_backs.append({"node": duck, "spot": spot, "height": 1.75 if slot["kind"] == "flag" else 1.35, "holder": holder})
	else:
		holder.add_child(toy)
	if slot["kind"] == "flag":
		if ToppersLibrary.form_of(slug) in ["banner", "feather"] and outward < 0.0:
			toy.rotation.y = PI  # Their arm or bend reaches outward, away from the board.
		_add_flag(toy, slug, slot.get("flag", {}), outward, guild_logo_url, local_images)
	else:
		toy.rotation.y = 0.0 if back else -outward * 0.45  # Turn a little toward the board (back ones face you).
		toy.scale = Vector3.ONE * TOY_SCALE
	_collect_anims(toy)
	return holder


func _add_pedestal(holder: Node3D, outward: float, back := false) -> void:
	if _pedestal_geo.is_empty():
		_pedestal_geo = ShapeKit.bake([
			ShapeKit.part("frame", ShapeKit.cylinder(0.44, 0.4, 0.12, 32), ShapeKit.at(Vector3(0, -0.06, 0))),
			ShapeKit.part("frame", ShapeKit.box(Vector3(0.5, 0.3, 0.1), 0.06, 0.02), ShapeKit.at(Vector3(-0.5, -0.06, 0), ShapeKit.FLAT)),
		])
	var base := Node3D.new()
	base.rotation.y = -PI / 2.0 if back else (0.0 if outward > 0.0 else PI)  # Bracket toward the board.
	holder.add_child(base)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _pedestal_geo["mesh"]
	mesh.set_surface_override_material(0, CosmeticLibrary.board_material(_theme, "frame"))
	base.add_child(mesh)
	var hull := MeshInstance3D.new()
	hull.mesh = _pedestal_geo["hull"]
	hull.material_override = CosmeticLibrary.outline_material(CosmeticLibrary.INK)
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(hull)
	_pedestals.append(mesh)


## The cloth flies outward, away from the board (banners hang under their arm, feather flags fill
## their bent pole). Pictures load in the background.
func _add_flag(pole: Node3D, slug: String, design: Dictionary, outward: float, guild_logo_url: String, local_images: bool) -> void:
	var form := ToppersLibrary.form_of(slug)
	design = ToppersLibrary.flag_design(slug, design)
	if not _cloths.has(form):
		_cloths[form] = FlagFactory.cloth_mesh(form)
	var size: Vector2 = FlagFactory.cloth_size(form)
	var cloth := MeshInstance3D.new()
	cloth.mesh = _cloths[form]
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var holder: Node3D = _find_holder(pole)
	var mount := ToppersLibrary.flag_mount(slug)
	# Flags fly toward `outward` from their pole (the hoist at the cloth's pole end); banners and
	# feather flags were turned to face outward, so they always extend along their own +X.
	var pole_at_end := false
	match form:
		"banner":
			cloth.position = mount + Vector3(0, -size.y * 0.5, 0)
		"feather":
			cloth.position = mount + Vector3(size.x * 0.5, -size.y * 0.5, 0)
		_:
			cloth.position = mount + Vector3(outward * (size.x * 0.5 + 0.01), -size.y * 0.5, 0)
			pole_at_end = outward < 0.0
	# The face that sees the hoist on its right gets the copy with the picture pre-flipped.
	var faces := func(image: Image, mode: String, picture_key: String) -> Array:
		var plain := FlagFactory.texture(design, image, mode, 1.0, picture_key, false)
		var flipped := FlagFactory.texture(design, image, mode, 1.0, picture_key, true)
		return [flipped, plain] if pole_at_end else [plain, flipped]
	var first: Array = faces.call(null, "photo", "")
	var material := FlagFactory.cloth_material(first[0], first[1], pole_at_end, form == "banner",
		{"banner": 0.7, "feather": 0.35}.get(form, 1.0))
	cloth.material_override = material
	holder.add_child(cloth)

	var apply := func(image: Image, mode: String, picture_key: String) -> void:
		if image != null and is_instance_valid(cloth):
			var both: Array = faces.call(image, mode, picture_key)
			material.set_shader_parameter("cloth", both[0])
			material.set_shader_parameter("cloth_back", both[1])
	if form == "country":
		return  # National flags show no pictures.
	if bool(design.get("use_guild_logo", false)) and guild_logo_url != "":
		RemoteImage.fetch(guild_logo_url, func(texture: Texture2D) -> void:
			if texture:
				apply.call(texture.get_image(), "logo", guild_logo_url))
	elif design.get("image_media_id") != null:
		var url := "/api/media/%d" % int(design["image_media_id"])
		RemoteImage.fetch(url, func(texture: Texture2D) -> void:
			if texture:
				apply.call(texture.get_image(), "photo", url))
	elif local_images and str(design.get("local_image", "")) != "":
		var path := str(design["local_image"])
		if FileAccess.file_exists(path):
			apply.call(Image.load_from_file(path), "photo", path + str(FileAccess.get_modified_time(path)))


## The part a cloth hangs on: a swinging holder (banners) or the toy itself.
func _find_holder(node: Node3D) -> Node3D:
	for child in node.get_children():
		if child is Node3D and child.has_meta("cloth_holder"):
			return child
	return node


func _collect_anims(node: Node) -> void:
	if node is Node3D and node.has_meta("anim"):
		_anims.append({"node": node, "anim": node.get_meta("anim"), "base": (node as Node3D).transform})
	for child in node.get_children():
		_collect_anims(child)


## Offset from a moving part's rest transform at the current time.
func _pose(anim: Dictionary) -> Transform3D:
	return pose(anim, _time)


## A moving part's offset at `time` (seconds) for its "anim" meta (Decors3D plays them too).
static func pose(anim: Dictionary, time: float) -> Transform3D:
	var speed: float = anim.get("speed", 1.0)
	var amount: float = anim.get("amount", 0.1)
	var phase: float = anim.get("phase", 0.0)
	var t := time * speed
	match str(anim.get("kind", "")):
		"sway", "rock":
			return Transform3D(Basis(Vector3.BACK, amount * sin(t + phase)), Vector3.ZERO)
		"turn":
			return Transform3D(Basis(Vector3.UP, amount * sin(t + phase)), Vector3.ZERO)
		"nod":
			return Transform3D(Basis(Vector3.RIGHT, amount * sin(t + phase)), Vector3.ZERO)
		"wave":
			return Transform3D(Basis(Vector3.RIGHT, -amount * (0.5 + 0.5 * sin(t + phase))), Vector3.ZERO)
		"spin":
			return Transform3D(Basis(Vector3.UP, t), Vector3.ZERO)
		"spin_z":
			return Transform3D(Basis(Vector3.BACK, t), Vector3.ZERO)
		"bob":
			return Transform3D(Basis.IDENTITY, Vector3(0, amount * sin(t + phase), 0))
		"float":
			return Transform3D(Basis.IDENTITY, Vector3(0, amount * sin(t + phase), 0))
		"pulse":
			return Transform3D(Basis().scaled(Vector3.ONE * (1.0 + amount * sin(t + phase))), Vector3.ZERO)
		"flicker":
			var f := 1.0 + amount * sin(t) * sin(t * 0.37 + 1.0)
			return Transform3D(Basis().scaled(Vector3(2.0 - f, f, 2.0 - f)), Vector3.ZERO)
		"steam":
			var c := fposmod(t + phase, 1.0)
			return Transform3D(Basis().scaled(Vector3.ONE * maxf(0.05, sin(c * PI))), Vector3(0, c * amount, 0))
	return Transform3D.IDENTITY
