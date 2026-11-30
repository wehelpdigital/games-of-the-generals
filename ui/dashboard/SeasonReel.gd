class_name SeasonReel
extends Control
## The season's collection as a little film (SeasonOfferCard, on a landscape phone's home): a square
## beside the offer's badge, one item at a time across it, its clip playing (animated items: auras,
## trails, taunts...) or its picture drifting slowly closer (arenas, boards...), fading into the next
## every few seconds, its name over a shade along the bottom and how far through the collection in
## the corner. As big as the home's column has room for, in a frame with the theme's corners; a tap
## opens the collection in the shop.

const HOLD := 3.6  ## Seconds an item shows.
const FADE := 0.7  ## Seconds one item takes to fade into the next.
const DRIFT := 1.1  ## How much closer a still comes while it shows.
const RADIUS := 14

var tapped: Callable  ## What a tap does (the card's "Shop the collection").

var _items: Array = []  # [category, slug]
var _index := -1
var _views: Array[Control] = []
var _shade: TextureRect
var _caption: Label
var _count: Label
var _timer: Timer
var _border: Control


func _init() -> void:
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW  # The pictures stay inside the rounded frame.
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shade = TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(AppTheme.INK, 0.0))
	gradient.set_color(1, Color(AppTheme.INK, 0.65))
	var fill := GradientTexture2D.new()
	fill.gradient = gradient
	fill.fill_from = Vector2(0, 0)
	fill.fill_to = Vector2(0, 1)
	_shade.texture = fill
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.anchor_left = 0.0
	_shade.anchor_right = 1.0
	_shade.anchor_top = 0.55
	_shade.anchor_bottom = 1.0
	add_child(_shade)
	_caption = _overlay_label(HORIZONTAL_ALIGNMENT_LEFT)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # A long name takes a second line.
	_caption.max_lines_visible = 2
	_caption.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_count = _overlay_label(HORIZONTAL_ALIGNMENT_RIGHT)
	_count.vertical_alignment = VERTICAL_ALIGNMENT_TOP  # In the top corner.
	_count.offset_top = 6.0
	_count.offset_bottom = 0.0
	_border = Control.new()
	_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	_border.draw.connect(func() -> void:
		var line := ProfileUi.box(Color(0, 0, 0, 0), RADIUS, 3, Color(AppTheme.INK, 0.8))
		line.draw_center = false
		_border.draw_style_box(line, Rect2(Vector2.ZERO, _border.size)))
	add_child(_border)
	_timer = Timer.new()
	_timer.wait_time = HOLD
	_timer.timeout.connect(_next)
	add_child(_timer)
	resized.connect(func() -> void:
		for view in _views:
			view.pivot_offset = size / 2.0
		_border.queue_redraw())
	gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and tapped.is_valid():
			tapped.call())


func _overlay_label(align: HorizontalAlignment) -> Label:
	var label := AppTheme.label("", "", 15, Color.WHITE)
	label.add_theme_font_override("font", AppTheme.heading_font())
	label.add_theme_color_override("font_outline_color", AppTheme.INK)
	label.add_theme_constant_override("outline_size", 5)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = 0.0
	label.anchor_bottom = 1.0
	label.offset_left = 8.0
	label.offset_right = -8.0
	label.offset_bottom = -6.0
	add_child(label)
	return label


## The frame, in the theme's corners: solid, as the pictures take its shape and its opacity
## (clip_children), and dim under a picture still loading.
func _draw() -> void:
	draw_style_box(ProfileUi.box(AppTheme.PAPER.darkened(0.25), RADIUS, 0), Rect2(Vector2.ZERO, size))


## The collection to play, [category, slug] each: the board's looks first (arenas, boards, pieces,
## effects in motion), interface themes (pictures of menus) last.
func set_items(items: Array) -> void:
	items = items.duplicate()
	var order := func(item: Array) -> int: return 1 if str(item[0]) == "ui_theme" else 0
	items.sort_custom(func(a: Array, b: Array) -> bool: return order.call(a) < order.call(b))
	_items = items
	_index = -1
	for view in _views:
		view.queue_free()
	_views.clear()
	_timer.stop()
	if items.is_empty():
		_caption.text = ""
		_count.text = ""
		return
	_next()
	if items.size() > 1:
		_timer.start()


func _next() -> void:
	if _items.is_empty() or not is_inside_tree() and _index >= 0:
		return
	_index = (_index + 1) % _items.size()
	var item: Array = _items[_index]
	var view := ThumbView.new(item[0], item[1], 0.0)
	view.custom_minimum_size = Vector2.ZERO
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.pivot_offset = size / 2.0
	add_child(view)
	move_child(view, _views.size())  # Over the last one, under the shade and the words.
	var first := _views.is_empty()
	_views.append(view)
	if not first:
		view.modulate.a = 0.0
		var fade := view.create_tween()
		fade.tween_property(view, "modulate:a", 1.0, FADE)
		var old: Control = _views.pop_front()
		fade.tween_callback(old.queue_free)
	if not ShopThumbs.is_clip(str(item[0])):  # Stills drift closer; clips play.
		var drift := view.create_tween()
		drift.tween_property(view, "scale", Vector2.ONE * DRIFT, HOLD + FADE).from(Vector2.ONE)
	var info := CosmeticCatalog.info(item[0], item[1])
	_caption.text = str(info.get("name", item[1]))
	tooltip_text = "%s  ·  %s" % [_caption.text, _kind(str(item[0]))]
	_count.text = "%d / %d" % [_index + 1, _items.size()]


static func _kind(category: String) -> String:
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		if str(entry["key"]) == category:
			var label := str(entry["label"])
			return label.trim_suffix("s") if label.ends_with("s") and not label.ends_with("ss") else label
	return category.capitalize()
