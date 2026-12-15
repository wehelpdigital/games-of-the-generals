class_name ShopSpotlightPanel
extends PanelContainer
## Dashboard panel (DashboardRegistry "side", where the global chat was): the shop's window on the
## home. One spotlight at a time fills a big picture, fading into the next every few seconds:
## today's Featured Board, the day's featured looks (the admin's picks first, then epic and
## legendary ones on sale, a different kind each), the theme of the day and an interface theme.
## What the player already owns is left out. Each says what it is, its name, its collection and its
## price, and opens in the shop (the item's sheet, the theme's shelf, the board in Featured Boards).
## Arrows or a swipe step through them. Where the column has height to spare (phones held upright)
## a grid of small pictures under it shows them all and picks one. The picks are seeded by the date,
## so they stay the same all day.

const HOLD := 5.5  ## Seconds a spotlight shows.
const FADE := 0.6  ## Seconds one picture takes to fade into the next.
const RADIUS := 16
const PADDING := 16
const SHORT_SCREEN := 560.0  ## Shorter screens (landscape phones) get slimmer padding.
const LOOKS := 5  ## Featured looks among the spotlights.
const STAGE_MIN := 84.0  ## The picture is at least this tall.
const PICK_GAP := 6
const PICK_MIN_WIDTH := 70.0  ## Narrower than this, the small pictures take two rows.
const PICK_MIN := 40.0  ## The small pictures are at least this tall, or they stay away.
const PICK_MAX := 78.0
const SUB_MIN := 150.0  ## A picture shorter than this leaves out the collection line.
const ARROWS_MIN := 100.0  ## ...and shorter than this, the arrows (a swipe still steps).
const NARROW := 320.0  ## Narrower than this, the button just says "View".
const SWIPE := 40.0  ## A drag this far across steps to the next spotlight.

var ui: UIRoot
## The spotlights, in the order they play: {key, category, slug, swatch, kind, kind_color, name,
## sub, note, note_color, price, action, args}. category/slug is the picture.
var spots: Array[Dictionary] = []
var index := 0

var _style: StyleBoxFlat
var _box: VBoxContainer
var _header: HBoxContainer
var _shop_button: Button
var _stage: Control
var _views: Array[Control] = []
var _overlay: MarginContainer
var _kind: PanelContainer
var _count: Label
var _name: Label
var _sub: Label
var _arrows: Array[Control] = []
var _border: Control
var _foot: HBoxContainer
var _note: Label
var _price: Label
var _go: Button
var _picks: GridContainer
var _timer: Timer
var _press := Vector2.ZERO
var _pressing := false
var _fitting := false


func _init() -> void:
	custom_minimum_size = Vector2(260, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style = ProfileUi.box(AppTheme.PAPER, 24, 4)  # In the interface theme's corner style.
	_style.set_content_margin_all(PADDING)
	_style.shadow_color = Color(AppTheme.INK, 0.3)
	_style.shadow_offset = Vector2(0, 6)
	_style.shadow_size = 2
	add_theme_stylebox_override("panel", _style)

	_box = AppTheme.vbox(10)
	add_child(_box)
	_header = AppTheme.hbox(8)
	var icon := TileIcon.new("cart", Vector2(28, 28))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header.add_child(icon)
	var title := AppTheme.label("Shop Spotlight", "HeadingLabel", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size.x = 60
	AppTheme.fit_label(title, 15)  # Narrow columns (landscape phones), wide theme fonts.
	_header.add_child(title)
	_shop_button = AppTheme.button("Shop", "Ghost", func() -> void: _open_shop({}), 40)
	_shop_button.add_theme_font_size_override("font_size", 16)
	ChatView.compact_button(_shop_button)
	_header.add_child(_shop_button)
	_box.add_child(_header)

	_build_stage()
	_box.add_child(_stage)

	_foot = AppTheme.hbox(10)
	var words := AppTheme.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_note = AppTheme.label("", "MutedLabel", 14)
	_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_note)
	_price = AppTheme.label("", "", 22)
	_price.add_theme_font_override("font", AppTheme.heading_font())
	_price.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_price)
	_foot.add_child(words)
	_go = AppTheme.button("View in shop", "Primary", func() -> void: _open_current(), 44)
	_go.add_theme_font_size_override("font_size", 17)
	_go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ChatView.compact_button(_go)
	_foot.add_child(_go)
	_box.add_child(_foot)

	_picks = GridContainer.new()
	_picks.add_theme_constant_override("h_separation", PICK_GAP)
	_picks.add_theme_constant_override("v_separation", PICK_GAP)
	_picks.visible = false
	_box.add_child(_picks)

	_timer = Timer.new()
	_timer.wait_time = HOLD
	_timer.timeout.connect(func() -> void:
		if is_visible_in_tree():  # Another screen is up: it waits where it is.
			_show(index + 1))
	add_child(_timer)
	resized.connect(_fit_soon)
	Loadout.shop_updated.connect(func() -> void:
		if is_inside_tree():
			_rebuild())


## The picture: the spotlight's ThumbView (its clip playing for things that move) in a rounded
## frame, a shade along the bottom under its name and collection, its kind in a pill at the top,
## how far through the spotlights in the corner, and arrows at the sides.
func _build_stage() -> void:
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size.y = STAGE_MIN
	_stage.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW  # The pictures take the frame's shape.
	_stage.mouse_filter = Control.MOUSE_FILTER_PASS  # Taps and swipes here; drags still scroll the home.
	_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_stage.draw.connect(func() -> void:
		_stage.draw_style_box(ProfileUi.box(AppTheme.PAPER.darkened(0.25), RADIUS, 0), Rect2(Vector2.ZERO, _stage.size)))
	_stage.gui_input.connect(_on_stage_input)

	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(AppTheme.INK, 0.0))
	gradient.set_color(1, Color(AppTheme.INK, 0.72))
	var fill := GradientTexture2D.new()
	fill.gradient = gradient
	fill.fill_from = Vector2(0, 0)
	fill.fill_to = Vector2(0, 1)
	shade.texture = fill
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_right = 1.0
	shade.anchor_top = 0.45
	shade.anchor_bottom = 1.0
	_stage.add_child(shade)

	_overlay = MarginContainer.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		_overlay.add_theme_constant_override("margin_" + side, 8 if side != "left" else 10)
	var column := AppTheme.vbox(2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(column)
	var top := AppTheme.hbox(6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kind = AppTheme.pill("", AppTheme.PINK, Color.WHITE, 13)
	_kind.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(_kind)
	top.add_child(AppTheme.spacer())
	_count = _on_picture("", 15)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING  # Its own width, beside the spacer.
	_count.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(_count)
	column.add_child(top)
	var middle := AppTheme.hbox(0)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for step: int in [-1, 1]:
		var arrow := Arrow.new(step, _step)
		_arrows.append(arrow)
		middle.add_child(arrow)
		if step < 0:
			middle.add_child(AppTheme.spacer())
	column.add_child(middle)
	_name = _on_picture("", 22)
	_name.add_theme_constant_override("outline_size", 6)
	AppTheme.fit_label(_name, 15)
	column.add_child(_name)
	_sub = _on_picture("", 15)
	_sub.add_theme_font_override("font", AppTheme.body_font())
	_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(_sub)
	_stage.add_child(_overlay)

	_border = Control.new()
	_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	_border.draw.connect(func() -> void:
		var line := ProfileUi.box(Color(0, 0, 0, 0), RADIUS, 3, Color(AppTheme.INK, 0.8))
		line.draw_center = false
		_border.draw_style_box(line, Rect2(Vector2.ZERO, _border.size)))
	_stage.add_child(_border)
	_stage.resized.connect(_border.queue_redraw)


## White words with an ink outline, readable over any picture.
func _on_picture(text: String, size: int) -> Label:
	var label := AppTheme.label(text, "", size, Color.WHITE)
	label.add_theme_font_override("font", AppTheme.heading_font())
	label.add_theme_color_override("font_outline_color", AppTheme.INK)
	label.add_theme_constant_override("outline_size", 5)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## DashboardRegistry hook.
func setup(dashboard: Screen) -> void:
	ui = dashboard.ui


## DashboardRegistry hook: called whenever the home opens (a new day brings new picks).
func refresh() -> void:
	_rebuild()


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_soon)
	if spots.is_empty():
		_rebuild()


# --- What it shows -------------------------------------------------------------------------------

## The day's spotlights again (after a purchase, prices and ownership coming in, a new day),
## staying on the one showing when it's still there.
func _rebuild() -> void:
	var showing := str(spots[index]["key"]) if index < spots.size() else ""
	spots = build_spots()
	var keep := -1
	for i in spots.size():
		if str(spots[i]["key"]) == showing:
			keep = i
	_fill_picks()
	if keep >= 0:
		index = keep
		_paint()  # Prices may have changed; the picture stays.
		_mark_pick()
	else:
		index = -1
		_show(0)
	_fit_soon()


## Today's spotlights: the Featured Board, the featured looks, the theme of the day and an
## interface theme, interleaved so the kinds take turns. Owned things are left out; when the player
## owns them all, the featured looks come back so the window is never empty.
func build_spots() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var looks := _featured_looks(LOOKS, true)
	if looks.is_empty():
		looks = _featured_looks(LOOKS, false)
	var extras: Array[Dictionary] = []
	var board := _board_of_the_day()
	if board != "":
		extras.append(_board_spot(board))
	var tag := Collections.spotlight()
	if tag != "" and not _theme_items(tag).is_empty():
		extras.append(_theme_spot(tag))
	var look_theme := _interface_theme_of_the_day()
	if look_theme != "":
		extras.append(_item_spot("ui_theme", look_theme))
	# Board, look, theme, look, interface, look, look...
	var at := 0
	for pair: Array in looks:
		if at < extras.size():
			list.append(extras[at])
			at += 1
		list.append(_item_spot(pair[0], pair[1]))
	while at < extras.size():
		list.append(extras[at])
		at += 1
	return list


## Whether the shop sells it to this player now: on sale, not retired, not a free basic one, with
## a picture, and (when `skip_owned`) not theirs already.
func _offered(category: String, slug: String, skip_owned: bool) -> bool:
	if CosmeticCatalog.info(category, slug).is_empty() or CosmeticCatalog.is_free(category, slug):
		return false
	if CosmeticCatalog.is_retired(category, slug) or not Loadout.available(category, slug):
		return false
	if skip_owned and Loadout.owns(category, slug) and not Loadout.test_mode():
		return false
	return ShopThumbs.exists(category, slug)


## The admin's featured looks first, then epic and legendary ones on sale in today's order (the
## same seed as the shop's Featured today), a different kind each before any kind comes twice.
func _featured_looks(count: int, skip_owned: bool) -> Array:
	var picked: Array = []
	var kinds := {}
	for key: String in Loadout.shop_items:
		var parts := key.split("/")
		if picked.size() < count and parts.size() == 2 and parts[0] != "ui_theme" \
				and bool((Loadout.shop_items[key] as Dictionary).get("featured", false)) and _offered(parts[0], parts[1], skip_owned):
			picked.append([parts[0], parts[1]])
			kinds[parts[0]] = true
	var pool: Array = []
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category := str(entry["key"])
		if category == "ui_theme":
			continue  # An interface theme has its own turn.
		for slug: String in CosmeticCatalog.slugs(category):
			if str(CosmeticCatalog.info(category, slug).get("rarity", "")) in ["epic", "legendary"] and _offered(category, slug, skip_owned):
				pool.append([category, slug])
	var rng := RandomNumberGenerator.new()
	var date := Time.get_date_dict_from_system()
	rng.seed = date["year"] * 1000 + date["month"] * 40 + date["day"]
	for i in range(pool.size() - 1, 0, -1):  # Shuffled with today's seed: the same picks all day.
		var j := rng.randi_range(0, i)
		var swap: Array = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	for round_ in 2:  # A kind not shown yet first, then any.
		for pair: Array in pool:
			if picked.size() >= count:
				break
			if round_ == 0 and kinds.has(pair[0]):
				continue
			if picked.any(func(p: Array) -> bool: return p[0] == pair[0] and p[1] == pair[1]):
				continue
			picked.append(pair)
			kinds[pair[0]] = true
	return picked


## The Featured Board the shop's carousel opens on today, or the next one the player doesn't
## have the whole of.
func _board_of_the_day() -> String:
	var boards := FeaturedBoards.all().filter(func(slug: String) -> bool:
		return FeaturedBoards.season_of(slug) == "" or FeaturedBoards.available(slug))
	if boards.is_empty():
		return ""
	var day := int(Time.get_unix_time_from_system() / 86400.0)
	for i in boards.size():
		var slug: String = boards[posmod(day + i, boards.size())]
		if (Loadout.test_mode() or not FeaturedBoards.owns_all(slug)) and ShopThumbs.exists("featured", slug):
			return slug
	return ""


func _interface_theme_of_the_day() -> String:
	var themes := CosmeticCatalog.slugs("ui_theme").filter(func(slug: String) -> bool:
		return slug != AppTheme.theme_id and _offered("ui_theme", slug, true))
	if themes.is_empty():
		return ""
	return themes[posmod(_day(), themes.size())]


func _theme_items(tag: String) -> Array:
	return Collections.items(tag).filter(func(pair: Array) -> bool:
		return Loadout.season_of(pair[0], pair[1]) == "" or Loadout.available(pair[0], pair[1]))


func _day() -> int:
	var date := Time.get_date_dict_from_system()
	return int(Time.get_unix_time_from_datetime_dict({"year": date["year"], "month": date["month"], "day": date["day"]}) / 86400)


func _price_of(category: String, slug: String) -> String:
	if Loadout.test_mode():
		return "Free"
	if Loadout.owns(category, slug):
		return "Owned"
	var cents := Store.item_cents(category, slug)
	return Store.price_text(cents) if cents > 0 else "Free"


func _item_spot(category: String, slug: String) -> Dictionary:
	var item := CosmeticCatalog.info(category, slug)
	var rarity := str(item.get("rarity", "common"))
	var rarity_color: Color = {"rare": AppTheme.BLUE, "epic": AppTheme.PURPLE, "legendary": AppTheme.PINK}.get(rarity, AppTheme.MUTED)
	var tag := Collections.theme_of(category, slug)
	var interface := category == "ui_theme"
	return {
		"key": "item/%s/%s" % [category, slug], "category": category, "slug": slug, "swatch": item.get("swatch", []),
		"kind": "INTERFACE THEME" if interface else SeasonReel._kind(category).to_upper(),
		"kind_color": AppTheme.PURPLE if interface else rarity_color,
		"name": str(item.get("name", slug.capitalize())),
		"sub": "Menus, buttons and fonts. Only you see it." if interface else Collections.name_of(tag),
		"note": rarity.capitalize(), "note_color": AppTheme.readable_text(rarity_color.darkened(0.15)),
		"price": _price_of(category, slug), "action": "View in shop",
		"args": {"category": category, "item": slug},
	}


func _board_spot(slug: String) -> Dictionary:
	var tag := FeaturedBoards.theme_of(slug)
	var count := FeaturedBoards.items(slug).size()
	var price := "Free" if Loadout.test_mode() else Store.item_price_text("bundle", slug)
	return {
		"key": "board/" + slug, "category": "featured", "slug": slug, "swatch": [Collections.color_of(tag)],
		"kind": "FEATURED BOARD", "kind_color": AppTheme.PINK,
		"name": FeaturedBoards.name_of(slug), "sub": Lang.t("%s  ·  %d pieces") % [Collections.name_of(tag), count],
		"note": "The whole set, about 20% off", "note_color": AppTheme.MUTED,
		"price": price, "action": "See the set",
		"args": {"category": "featured", "board": slug},
	}


func _theme_spot(tag: String) -> Dictionary:
	var picture := ["", ""]
	var boards := FeaturedBoards.of_theme(tag)
	if not boards.is_empty() and ShopThumbs.exists("featured", boards[0]):
		picture = ["featured", boards[0]]
	else:
		var cover := Collections.cover(tag)
		if not cover.is_empty():
			picture = cover
	return {
		"key": "theme/" + tag, "category": picture[0], "slug": picture[1], "swatch": [Collections.color_of(tag)],
		"kind": "THEME OF THE DAY", "kind_color": Collections.color_of(tag),
		"name": Collections.name_of(tag), "sub": Collections.blurb_of(tag),
		"note": "A whole collection", "note_color": AppTheme.MUTED,
		"price": Lang.t("%d items") % _theme_items(tag).size(), "action": Lang.t("Shop the theme"),
		"args": {"theme": tag},
	}


# --- Playing ---------------------------------------------------------------------------------------

## Shows spotlight `at` (wrapping round), fading its picture in over the last one.
func _show(at: int) -> void:
	if spots.is_empty():
		for view in _views:
			view.queue_free()
		_views.clear()
		_timer.stop()
		visible = false
		return
	visible = true
	at = posmod(at, spots.size())
	var changed := at != index or _views.is_empty()
	index = at
	if changed:
		var spot := spots[index]
		var view := ThumbView.new(spot["category"], spot["slug"], 0.0, spot["swatch"])
		view.custom_minimum_size = Vector2.ZERO
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
		_stage.add_child(view)
		_stage.move_child(view, _views.size())  # Over the last picture, under the shade and the words.
		var first := _views.is_empty()
		_views.append(view)
		if not first:
			view.modulate.a = 0.0
			var fade := view.create_tween()
			fade.tween_property(view, "modulate:a", 1.0, FADE)
			while _views.size() > 1:
				var old: Control = _views.pop_front()
				fade.tween_callback(old.queue_free)
	_paint()
	_mark_pick()
	if spots.size() > 1:
		_timer.start(HOLD)  # A full turn for the one just picked.
	else:
		_timer.stop()


func _step(step: int) -> void:
	_show(index + step)


## The words for the spotlight showing.
func _paint() -> void:
	if index < 0 or index >= spots.size():
		return
	var spot := spots[index]
	AppTheme.set_pill(_kind, str(spot["kind"]), spot["kind_color"])
	_count.text = "%d / %d" % [index + 1, spots.size()] if spots.size() > 1 else ""
	_name.text = str(spot["name"])
	AppTheme.fit_label(_name, 15)
	_sub.text = str(spot["sub"])
	_note.text = str(spot["note"])
	AppTheme.fit_label(_note, 11)  # Long languages step down before they end in "...".
	_note.add_theme_color_override("font_color", spot["note_color"])
	_price.text = str(spot["price"])
	_go.text = "View" if size.x > 0.0 and size.x < NARROW else str(spot["action"])
	_stage.tooltip_text = "%s  ·  %s" % [spot["name"], spot["price"]]
	for arrow in _arrows:
		arrow.visible = spots.size() > 1 and arrow.get_meta("room", true)


## The small pictures, one for each spotlight (shown when there's room: _fit).
func _fill_picks() -> void:
	ProfileUi.clear(_picks)
	for i in spots.size():
		var spot := spots[i]
		var pick := ThumbView.new(spot["category"], spot["slug"], PICK_MIN, spot["swatch"])
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.mouse_filter = Control.MOUSE_FILTER_STOP
		pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pick.tooltip_text = str(spot["name"])
		pick.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_show(i))
		_picks.add_child(pick)


## The one showing at full strength, the others dimmed.
func _mark_pick() -> void:
	for i in _picks.get_child_count():
		(_picks.get_child(i) as Control).modulate = Color.WHITE if i == index else Color(1, 1, 1, 0.45)


# --- Taps and swipes -----------------------------------------------------------------------------

func _on_stage_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		return
	var click := event as InputEventMouseButton
	if click.pressed:
		_pressing = true
		_press = click.position
	elif _pressing:
		_pressing = false
		var moved := click.position - _press
		if absf(moved.x) >= SWIPE and absf(moved.x) > absf(moved.y) * 1.5:
			_step(-1 if moved.x > 0.0 else 1)  # Swiped right: the one before.
		elif moved.length() < 12.0:
			_open_current()


func _open_current() -> void:
	if index >= 0 and index < spots.size():
		_open_shop(spots[index]["args"])


func _open_shop(args: Dictionary) -> void:
	if ui:
		ui.show_screen("shop", args)


# --- Fitting ---------------------------------------------------------------------------------------

func _fit_soon() -> void:
	if not _fitting:
		_fitting = true
		_fit.call_deferred()


## The column sets the panel's height. The picture takes what the header and the price row leave;
## when that's more than a 2:1 picture needs, the small pictures come in under the price row. A
## short picture leaves out the collection line, then the arrows.
func _fit() -> void:
	_fitting = false
	if not is_inside_tree():
		return
	var short := SafeArea.size(self).y < SHORT_SCREEN
	var pad := 12 if short else PADDING
	_style.set_content_margin_all(pad)
	var gap := float(_box.get_theme_constant("separation"))
	var width := size.x - 2.0 * pad
	var room := size.y - 2.0 * pad - _header.get_combined_minimum_size().y - _foot.get_combined_minimum_size().y - 2.0 * gap
	var count := spots.size()
	var columns := maxi(count, 1)
	var cell := (width - PICK_GAP * (columns - 1)) / columns
	if cell < PICK_MIN_WIDTH:
		columns = ceili(count / 2.0)
		cell = (width - PICK_GAP * (columns - 1)) / maxf(columns, 1)
	var pick_height := floorf(minf(cell * 0.6, PICK_MAX))
	var rows := ceili(float(count) / maxf(columns, 1))
	var picks := rows * pick_height + (rows - 1) * PICK_GAP
	var show_picks := count > 1 and pick_height >= PICK_MIN and room - picks - gap >= maxf(width * 0.5, STAGE_MIN)
	_picks.visible = show_picks
	if show_picks:
		_picks.columns = columns
		for pick: Node in _picks.get_children():
			(pick as Control).custom_minimum_size.y = pick_height
	var stage := room - (picks + gap if show_picks else 0.0)
	_sub.visible = stage >= SUB_MIN and _sub.text != ""
	for arrow in _arrows:
		arrow.set_meta("room", stage >= ARROWS_MIN and width >= 240.0)
	_paint()


## A round arrow over the picture's side: steps to the spotlight before or after.
class Arrow extends Control:
	var step := 1
	var action: Callable

	func _init(direction: int, on_step: Callable) -> void:
		step = direction
		action = on_step
		custom_minimum_size = Vector2(34, 34)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Next" if direction > 0 else "Before"

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			action.call(step)

	func _draw() -> void:
		var center := size / 2.0
		var radius := minf(size.x, size.y) / 2.0
		draw_circle(center, radius, Color(AppTheme.INK, 0.55))
		var s := radius * 0.4
		var tip := Vector2(s * 0.55 * step, 0.0)
		draw_polyline(PackedVector2Array([center - Vector2(tip.x, s), center + tip, center - Vector2(tip.x, -s)]), Color.WHITE, 3.0, true)
