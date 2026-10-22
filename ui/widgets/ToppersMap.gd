class_name ToppersMap
extends Control
## My Board's topper picker: a little top-down map of your half of the board (the middle line at the
## top, your back row at the bottom) with the nine topper spots around it, three along each rim and
## three behind the back row. Each spot shows what stands there; tap one to select it.
##
##     var map := ToppersMap.new(slots, selected_spot, func(spot: String) -> void: ...)

const BOARD_W := 10.08  ## The half board's size in world units (9 × 4 cells with their gaps)...
const HALF_D := 4.98  ## ...and its depth from the middle line to the back edge, frame included.
const SLAB_HALF_W := 5.54

var _slots: Dictionary = {}  # spot -> slot
var _selected := ""
var _on_pick: Callable
var _buttons: Dictionary = {}  # spot -> Button


func _init(slots: Array, selected: String, on_pick: Callable) -> void:
	for slot: Dictionary in slots:
		_slots[str(slot.get("spot", ""))] = slot
	_selected = selected
	_on_pick = on_pick
	custom_minimum_size = Vector2(0, 236)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	for spot: String in ToppersLibrary.SPOT_ORDER:
		var b := _spot_button(spot)
		_buttons[spot] = b
		add_child(b)
	resized.connect(_place_buttons)


func _spot_button(spot: String) -> Button:
	var filled := _slots.has(spot)
	var chosen := spot == _selected
	var b := AppTheme.button("" if filled else "+", "Accent" if chosen else "Ghost", _on_pick.bind(spot), 0)
	b.add_theme_font_size_override("font_size", 20)
	b.tooltip_text = ToppersLibrary.spot_name(spot) + (": " + str(CosmeticCatalog.info("topper", _slots[spot]["slug"]).get("name", "")) if filled else " (empty)")
	if filled:
		var picture := _picture(_slots[spot])
		ProfileUi.on_face(b, picture, 5, 5, 0.0)
		b.add_child(picture)
	return b


## What stands at a spot: a country's flag, or the topper's shop picture (its swatch until it loads).
func _picture(slot: Dictionary) -> Control:
	var slug: String = slot["slug"]
	var country := str((slot.get("flag", {}) as Dictionary).get("country", "")) if slot.get("flag") is Dictionary else ""
	if ToppersLibrary.form_of(slug) == "country" and CountryFlags.has(country):
		var flag := TextureRect.new()
		flag.texture = CountryFlags.texture(country)
		flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return flag
	var view := ThumbView.new("topper", slug, 30.0, CosmeticCatalog.info("topper", slug).get("swatch", []))
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view


## Spot buttons around the half board, which _draw() paints in the middle. The map is a sketch:
## the side spots are spread evenly down each rim (nearest the middle line at the top).
func _place_buttons() -> void:
	var cell := _cell()
	var rect := _board_rect()
	for spot: String in _buttons:
		var pos: Vector3 = ToppersLibrary.SPOTS[spot]
		var center: Vector2
		if ToppersLibrary.is_back_spot(spot):
			center = Vector2(rect.get_center().x + pos.x / SLAB_HALF_W * rect.size.x * 0.5, rect.end.y + cell * 0.62)
		else:
			var along := {"3": 0.17, "2": 0.5, "1": 0.83}.get(spot.substr(1), 0.5) as float
			center = Vector2(rect.position.x - cell * 0.62 if pos.x < 0.0 else rect.end.x + cell * 0.62,
				rect.position.y + along * rect.size.y)
		var b: Button = _buttons[spot]
		b.size = Vector2(cell, cell)
		b.position = (center - b.size * 0.5).round()
	queue_redraw()


## The spot buttons' side length, so all of them and the board fit.
func _cell() -> float:
	return clampf(minf(size.x / 6.4, (size.y - 8.0) / 4.6), 34.0, 56.0)


func _board_rect() -> Rect2:
	var cell := _cell()
	var w := size.x - cell * 2.6
	var h := size.y - 4.0 - cell * 1.35
	return Rect2(Vector2((size.x - w) * 0.5, 4.0), Vector2(w, h))


func _draw() -> void:
	var rect := _board_rect()
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(AppTheme.PAPER).darkened(0.08)
	frame.set_corner_radius_all(10)
	frame.set_border_width_all(3)
	frame.border_color = AppTheme.INK
	frame.corner_radius_top_left = 0
	frame.corner_radius_top_right = 0
	draw_style_box(frame, rect)
	# Your 9 × 4 cells, the back row darker; a dashed middle line at the top.
	var inner := rect.grow(-8.0)
	var step := Vector2(inner.size.x / 9.0, inner.size.y / 4.0)
	for row in 4:
		for col in 9:
			var c := Rect2(inner.position + Vector2(col * step.x, row * step.y), step).grow(-2.0)
			draw_rect(c, Color(AppTheme.INK, 0.16 if row == 3 else 0.07))
	var y := rect.position.y + 1.0
	var x := rect.position.x
	while x < rect.end.x:
		draw_line(Vector2(x, y), Vector2(minf(x + 10.0, rect.end.x), y), AppTheme.INK, 3.0, true)
		x += 18.0
	var font := AppTheme.body_font()
	var label := "YOUR BACK ROW"
	var font_size := 11
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(inner.get_center().x - width * 0.5, inner.end.y - step.y * 0.5 + 4.0), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(AppTheme.INK, 0.6))
