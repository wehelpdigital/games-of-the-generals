class_name Decors3D
extends Node3D
## One player's table decors (DecorLibrary), standing on the ground beside their half of the board.
## Built from the loadout's `decors` value ({items: [{slug, zone, u, v}]}); both players see both
## sets, the other side's turned half a turn. Places clashing with the arena's props (keep_out, in
## board space) or each other settle to the nearest free spot, or the decor stays away. Meshes and
## materials are baked once and shared; moving parts animate like toppers' (Toppers3D.pose).

var side := Ranks.WHITE

var _key := ""
var _items: Array = []  # The settled items shown, in order.
var _nodes: Array[Node3D] = []
var _keep_out: Array = []  # Rect2s in this side's frame.
var _anims: Array[Dictionary] = []  # {node, anim, base}
var _time := 0.0


## Rebuilds the decors when anything changed. `keep_out`: the arena's prop footprints (Rect2 in
## board-space XZ), which decors keep clear of.
func configure(for_side: String, config: Dictionary, keep_out: Array) -> void:
	var key := JSON.stringify([for_side, config, keep_out.map(func(r: Rect2) -> String: return str(r))])
	if key == _key:
		return
	_key = key
	side = for_side
	rotation.y = 0.0 if side == Ranks.WHITE else PI
	_keep_out = keep_out if side == Ranks.WHITE else keep_out.map(func(r: Rect2) -> Rect2: return Rect2(-r.end, r.size))
	for child in get_children():
		child.queue_free()
	_anims.clear()
	_nodes.clear()
	_items = DecorLibrary.sanitize(config, _keep_out)["items"]
	for item: Dictionary in _items:
		_nodes.append(_build(item))


## The arena's keep-out rects in this side's frame (My Board checks drags against them).
func keep_out() -> Array:
	return _keep_out


## The items as shown (settled places), in order.
func items() -> Array:
	return _items


## Moves a decor while it's dragged (My Board) without rebuilding the others.
func move_item(index: int, zone: String, u: float, v: float) -> void:
	if index < 0 or index >= _nodes.size() or not is_instance_valid(_nodes[index]):
		return
	var item: Dictionary = _items[index]
	item["zone"] = zone
	item["u"] = u
	item["v"] = v
	_place(_nodes[index], item)


## Where item `index` stands, in this side's frame.
func item_position(index: int) -> Vector3:
	return _nodes[index].position if index >= 0 and index < _nodes.size() and is_instance_valid(_nodes[index]) else Vector3.ZERO


func item_count() -> int:
	return _nodes.size()


func _process(delta: float) -> void:
	if _anims.is_empty():
		return
	_time += delta
	for entry in _anims:
		var node: Node3D = entry["node"]
		if is_instance_valid(node):
			node.transform = entry["base"] * Toppers3D.pose(entry["anim"], _time)


func _build(item: Dictionary) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	var toy := DecorLibrary.create(str(item["slug"]))
	toy.scale = Vector3.ONE * DecorLibrary.SCALE
	holder.add_child(toy)
	_place(holder, item)
	_collect_anims(toy)
	return holder


## Stands a decor at its place on the ground, turned to face the board's middle on its side.
func _place(holder: Node3D, item: Dictionary) -> void:
	var p := DecorLibrary.item_point(item)
	holder.position = Vector3(p.x, Board3D.GROUND_Y, p.z)
	holder.rotation.y = atan2(-p.x, 4.0 - p.z) * 0.5  # Half turned toward the board: faces the player, angled in.


func _collect_anims(node: Node) -> void:
	if node is Node3D and node.has_meta("anim"):
		_anims.append({"node": node, "anim": node.get_meta("anim"), "base": (node as Node3D).transform})
	for child in node.get_children():
		_collect_anims(child)
