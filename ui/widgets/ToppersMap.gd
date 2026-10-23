class_name ToppersMap
extends Control
## My Board's placement map: a little top-down sketch of your half of the board (the middle line at
## the top, your back row at the bottom) with your toppers along its rims ("topper" mode) or your
## table decors beside it ("decor" mode, with the arena's props greyed out). Tap a marker to select
## it, drag it to move it; My Board checks each place and moves the real thing on the table. It also
## works without dragging: tap to select, then nudge with the arrow buttons or keys.
##
##     var map := ToppersMap.new("topper", entries, selected)
##     map.picked.connect(func(index: int) -> void: ...)
##     map.dragged.connect(func(index: int, at: Vector3, done: bool) -> void: ...)

signal picked(index: int)  ## A marker was tapped (-1: empty space).
signal dragged(index: int, at: Vector3, done: bool)  ## A marker is being dragged to `at` (white's frame).

const SLAB := Vector2(5.54, 4.98)  ## The half board's half-width and depth (frame included).

var mode := "topper"
var max_height := 280.0  ## At most this tall (a short locker): the sketch then narrows to fit.
var _entries: Array = []  # {p: Vector3, slug, flag?}
var _selected := -1
var _keep_out: Array = []  # Rect2 (decor mode)
var _view := Rect2()  # The world area (XZ) the map shows.
var _drag := -1
var _pressed_at := Vector2.ZERO
var _moved := false
var _pictures: Dictionary = {}  # slug -> Texture2D


## `entries`: {p: Vector3 (white's frame), slug, flag?} per placed item, in order.
func _init(map_mode: String, entries: Array, selected: int, keep_out := []) -> void:
	mode = map_mode
	_entries = entries
	_selected = selected
	_keep_out = keep_out
	_view = Rect2(Vector2(-6.5, -0.2), Vector2(13.0, 6.6)) if mode == "topper" else Rect2(Vector2(-11.4, -0.2), Vector2(22.8, 9.2))
	custom_minimum_size = Vector2(0, 150)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("own_drags", true)  # Drags here move toppers, not the locker (TouchScroll).
	for entry: Dictionary in entries:
		_load_picture(weakref(self), "topper" if mode == "topper" else "decor", str(entry["slug"]))


## Moves a marker (after My Board settled the place), without rebuilding the map.
func set_entry_point(index: int, p: Vector3) -> void:
	if index >= 0 and index < _entries.size():
		_entries[index]["p"] = p
		queue_redraw()


## Static, so a map rebuilt before the picture loads leaves no callback on a freed object.
static func _load_picture(map: WeakRef, category: String, slug: String) -> void:
	ShopThumbs.when_ready(category, slug, func() -> void:
		var live: ToppersMap = map.get_ref()
		var tex := ShopThumbs.still(category, slug)
		if live != null and tex != null:
			live._pictures[slug] = tex
			live.queue_redraw())


# --- Geometry --------------------------------------------------------------------------------

## The map's scale and offset: the view fitted in the control, kept in proportion.
func _fit() -> Array:
	var s := minf(size.x / _view.size.x, size.y / _view.size.y)
	var offset := (size - _view.size * s) * 0.5
	return [s, offset]


func to_map(p: Vector3) -> Vector2:
	var f := _fit()
	return f[1] + (Vector2(p.x, p.z) - _view.position) * float(f[0])


func to_world(m: Vector2) -> Vector3:
	var f := _fit()
	var w: Vector2 = (m - f[1]) / float(f[0]) + _view.position
	return Vector3(w.x, 0.0, w.y)


func _marker_radius() -> float:
	return clampf(float(_fit()[0]) * (0.5 if mode == "topper" else 0.62), 13.0, 26.0)


# --- Input -----------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var pressed := false
	var released := false
	var motion := false
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		if _drag >= 0:
			accept_event()  # A finger's copy as a mouse: dragging a marker never scrolls the locker.
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenTouch and event.index == 0:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseMotion and _drag >= 0:
		pos = event.position
		motion = true
	elif event is InputEventScreenDrag and event.index == 0 and _drag >= 0:
		pos = event.position
		motion = true
	else:
		return
	if pressed:
		_drag = _marker_at(pos)
		_pressed_at = pos
		_moved = false
		if _drag >= 0:
			accept_event()  # Else a finger on empty map can still scroll the locker.
	elif motion:
		if _moved or pos.distance_to(_pressed_at) > 6.0:
			_moved = true
			dragged.emit(_drag, to_world(pos), false)
		accept_event()
	elif released:
		var index := _drag
		_drag = -1
		if index >= 0 and _moved:
			dragged.emit(index, to_world(pos), true)
		elif _pressed_at.distance_to(pos) < 12.0:
			picked.emit(_marker_at(pos))
		if index >= 0:
			accept_event()


func _marker_at(pos: Vector2) -> int:
	var best := -1
	var best_d := _marker_radius() + 8.0
	for i in _entries.size():
		var d := to_map(_entries[i]["p"]).distance_to(pos)
		if d < best_d:
			best_d = d
			best = i
	return best


# --- Drawing ---------------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		# As tall as the view needs at this width, so the map neither letterboxes nor overflows. Small
		# changes are let be: a scroll bar coming and going would otherwise resize it back and forth.
		var want := clampf(roundf(size.x * _view.size.y / _view.size.x) + 8.0, 100.0, maxf(max_height, 100.0))
		if absf(want - custom_minimum_size.y) > 12.0:
			custom_minimum_size.y = want
		queue_redraw()


func _draw() -> void:
	var ink := AppTheme.INK
	var top_left := to_map(Vector3(-SLAB.x, 0, 0.0))
	var bottom_right := to_map(Vector3(SLAB.x, 0, SLAB.y))
	var board := Rect2(top_left, bottom_right - top_left)
	if mode == "decor":
		for zone: String in DecorLibrary.ZONES:
			var rect: Rect2 = DecorLibrary.ZONES[zone]
			var a := to_map(Vector3(rect.position.x, 0, rect.position.y))
			var b := to_map(Vector3(rect.end.x, 0, rect.end.y))
			draw_rect(Rect2(a, b - a), Color(AppTheme.MINT, 0.14))
			draw_rect(Rect2(a, b - a), Color(AppTheme.MINT, 0.6), false, 2.0, true)
		for box: Rect2 in _keep_out:
			var a := to_map(Vector3(box.position.x, 0, box.position.y))
			var b := to_map(Vector3(box.end.x, 0, box.end.y))
			var r := Rect2(a, b - a).intersection(Rect2(Vector2.ZERO, size))
			if r.has_area():
				draw_rect(r, Color(ink, 0.22))
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(AppTheme.PAPER).darkened(0.08)
	frame.set_border_width_all(3)
	frame.border_color = ink
	frame.corner_radius_bottom_left = 8
	frame.corner_radius_bottom_right = 8
	draw_style_box(frame, board)
	# Your 9 × 4 cells, the back row darker; a dashed middle line at the top.
	var inner := board.grow(-5.0)
	var step := Vector2(inner.size.x / 9.0, inner.size.y / 4.0)
	for row in 4:
		for col in 9:
			draw_rect(Rect2(inner.position + Vector2(col * step.x, row * step.y), step).grow(-1.5), Color(ink, 0.16 if row == 3 else 0.07))
	var x := board.position.x
	while x < board.end.x:
		draw_line(Vector2(x, board.position.y + 1.0), Vector2(minf(x + 8.0, board.end.x), board.position.y + 1.0), ink, 2.0, true)
		x += 14.0
	if mode == "topper":
		for zone: String in ToppersLibrary.RIMS:  # The rims toppers slide along.
			var rim: Array = ToppersLibrary.RIMS[zone]
			draw_line(to_map(rim[0]), to_map(rim[1]), Color(AppTheme.BLUE, 0.5), 5.0, true)
	for i in _entries.size():
		_draw_marker(i)


func _draw_marker(i: int) -> void:
	var entry: Dictionary = _entries[i]
	var at := to_map(entry["p"])
	var r := _marker_radius()
	var chosen := i == _selected
	var slug := str(entry["slug"])
	var category := "topper" if mode == "topper" else "decor"
	draw_circle(at, r + 3.0, AppTheme.YELLOW if chosen else AppTheme.INK, true, -1.0, true)
	draw_circle(at, r, AppTheme.PAPER, true, -1.0, true)
	var country := ""
	if entry.get("flag") is Dictionary:
		country = str((entry["flag"] as Dictionary).get("country", ""))
	var inner := Rect2(at - Vector2(r, r) * 0.78, Vector2(r, r) * 1.56)
	if category == "topper" and CountryFlags.has(country) and ToppersLibrary.form_of(slug) == "country":
		var flag := CountryFlags.texture(country)
		var h := inner.size.x * 0.75
		draw_texture_rect(flag, Rect2(inner.position + Vector2(0, (inner.size.y - h) * 0.5), Vector2(inner.size.x, h)), false)
	elif _pictures.has(slug):
		var tex: Texture2D = _pictures[slug]
		# The middle of the picture, where the item stands (pictures are 2:1, or a clip strip).
		var frames := ShopThumbs.FRAMES if ShopThumbs.is_clip(category) else 1
		var w := tex.get_width() / float(frames)
		var hgt := float(tex.get_height())
		var side := hgt * 0.9
		var src := Rect2(Vector2((w - side) * (0.36 if category == "topper" else 0.5), (hgt - side) * 0.5), Vector2(side, side))
		draw_texture_rect_region(tex, inner, src)
	else:
		var swatch: Array = CosmeticCatalog.info(category, slug).get("swatch", [])
		draw_circle(at, r * 0.6, swatch[0] if not swatch.is_empty() else AppTheme.BLUE, true, -1.0, true)
	draw_arc(at, r, 0.0, TAU, 40, AppTheme.INK, 2.0, true)
