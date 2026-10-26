extends Screen
## My Board: your board as everyone sees it, filling the screen, with one slim locker to wear what
## you own. Pick a category, tap an item, and the board changes on the spot (and syncs to your
## account, so opponents see it). Effects that only show in play get a demo: a move for trails, a
## knockout for kill effects, a throw for taunts. Toppers have their three spots and the flag
## editor. Randomize, Reset and "Get more" sit at the bottom.
##
## The locker is a side panel in landscape and a foldable sheet at the bottom in portrait; the
## camera keeps the board centred in the room that's left and can be pinched and dragged.
## "Try on" (from the shop) shows an item you don't own yet, without equipping it, or a Featured
## Board's whole look ("try_look") with Buy the set and Wear what I own.

const ORDER := ["arena", "board", "territory", "chip", "shape", "icons", "aura", "glow", "move", "trail", "kill", "clip", "entrance", "finale", "ambience", "topper", "decor", "taunt"]
## Beside the side panel, close shots step back so more of the board shows (wide shots already fit).
const DESKTOP_ZOOM_OUT := {"close": 1.6, "half": 1.3, "toppers": 1.5, "decors": 1.0}
const PORTRAIT_ZOOM := {"toppers": 1.2, "decors": 1.0}
const NUDGE := 0.3  ## How far an arrow press moves the selected topper or decor (world units).
const PANEL_WIDTH := 390.0
const SHEET_SHARE := 0.48  # Portrait: how much of the screen the open locker covers.
const PLACING_SHEET_SHARE := 0.56  # ...for toppers and decors, so their placing map shows whole.
const FOLDED_HEIGHT := 132.0
const TOP_BAR := 74.0
const SHORT_LANDSCAPE := 520.0  ## Landscape phones: below this height the locker runs the full height.
const ITEM_ROOM := 5  # Margin around the item tiles inside their scroll box.

var _frame: Control  # Scaled up on portrait phones (ProfileUi.fit).
var _top: HBoxContainer
var _panel: PanelContainer
var _heading: Label
var _fold_button: Button
var _chip_grid: GridContainer
var _box: VBoxContainer  # The locker's column: heading, toggles (not on a landscape phone), hint, items, footer.
var _chip_side: Control  # Landscape phones: the toggles in two columns down the locker's left edge.
var _panel_width := PANEL_WIDTH
var _chips: Dictionary = {}
var _hint: Label
var _items_scroll: ScrollContainer
var _items: VBoxContainer
var _footer: HBoxContainer
var _try_bar: PanelContainer
var _try_label: Label
var _try_actions: HBoxContainer
var _category := "arena"
var _portrait := false
var _folded := false
var _tile_width := 104.0
var _top_compact := false  # Phones: the top bar's slimmer buttons.
var _title_pill: Control  # MY BOARD (left out beside the locker on the smallest landscape phones).
var _shop_button: Button
var _get_more_button: Button
var _selected := -1  # Toppers and decors: the selected one (index in the loadout's list), or -1.
var _map: ToppersMap  # The placement map in the locker (toppers and decors).
var _drag_index := -1  # Dragging a topper or decor on the table itself.
var _drag_moved := false
var _editor: FlagEditor
var _editing_slot := -1
var _trying: Array = []  # [category, slug] while trying an item on; ["look", set] for a whole look.
var _buying := false
var _flag_query := ""  # Toppers: the country flag search.
var _flag_region := ""  # Toppers: the open region of country flags ("" = the first one that has any).
var _flag_list: VBoxContainer


func _ready() -> void:
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)

	_top = AppTheme.hbox(10)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top(false)
	_frame.add_child(_top)

	_try_bar = AppTheme.card("Row")
	_try_bar.visible = false
	var try_row := AppTheme.hbox(10)
	_try_bar.add_child(try_row)
	_try_label = AppTheme.label("", "", 17)
	_try_label.add_theme_font_override("font", AppTheme.heading_font())
	_try_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_try_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_try_label.custom_minimum_size.x = 120
	try_row.add_child(_try_label)
	_try_actions = AppTheme.hbox(8)
	try_row.add_child(_try_actions)
	_frame.add_child(_try_bar)

	_panel = AppTheme.card()
	_frame.add_child(_panel)
	var body := AppTheme.hbox(10)
	_panel.add_child(body)
	_chip_side = AppTheme.vbox(0)
	_chip_side.visible = false
	body.add_child(_chip_side)
	var box := AppTheme.vbox(10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(box)
	_box = box
	var head := AppTheme.hbox(8)
	_heading = AppTheme.label("Locker", "HeadingLabel", 26)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_heading)
	_fold_button = AppTheme.button("Hide", "Ghost", _toggle_fold, 40)
	_fold_button.add_theme_font_size_override("font_size", 16)
	head.add_child(_fold_button)
	box.add_child(head)

	# One icon toggle per category, all in view (two rows of seven, or one row when there's room);
	# the lit one is the open category, named by the heading.
	_chip_grid = GridContainer.new()
	_chip_grid.columns = 7
	_chip_grid.add_theme_constant_override("h_separation", 6)
	_chip_grid.add_theme_constant_override("v_separation", 6)
	for key: String in ORDER:
		_chips[key] = _category_toggle(key)
		_chip_grid.add_child(_chips[key])
	box.add_child(_chip_grid)

	_hint = AppTheme.label("", "MutedLabel", 15)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_hint)

	_items_scroll = ScrollContainer.new()
	_items_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_items_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var room := MarginContainer.new()  # So hovered tiles can grow without touching the scroll edges.
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, ITEM_ROOM)
	_items_scroll.add_child(room)
	_items = AppTheme.vbox(10)
	_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_child(_items)
	_items_scroll.resized.connect(_fit_tiles)
	box.add_child(_items_scroll)

	_footer = AppTheme.hbox(8)
	for spec: Array in [["Randomize", "Secondary", _randomize], ["Reset", "Ghost", _reset], ["Get more", "Primary", _get_more]]:
		var b := AppTheme.button(spec[0], spec[1], spec[2], 44)
		if spec[0] == "Get more":
			_get_more_button = b
		b.add_theme_font_size_override("font_size", 16)  # Wide theme fonts are set smaller (display scale).
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_footer.add_child(b)
	box.add_child(_footer)

	get_viewport().size_changed.connect(func() -> void:
		if visible:
			_layout()
			_set_hint()
			_refresh_items())
	Loadout.changed.connect(func(_c: String, _s: String) -> void:
		if visible and _editor == null:
			_refresh_items())
	Loadout.shop_updated.connect(func() -> void:
		if visible and _editor == null:
			_refresh_items()
			_show_try_actions())


func open(args: Dictionary) -> void:
	if not ApiManager.is_logged_in():
		ui.show_screen.call_deferred("auth", {"next": "my_board"})
		return
	ui.game.visible = true
	ui.game.set_showcase({})
	ui.game.show_attract(false)  # Both armies on the board: your look on your side, the rival's plain.
	_folded = false
	_close_editor()
	_category = str(args.get("category", _category)) if str(args.get("category", "")) in ORDER else _category
	_layout()
	_switch(_category)
	if str(args.get("place", "")) != "":
		if _category == "decor":
			_place_decor(str(args["place"]))
		else:
			_place_topper(str(args["place"]))
	if str(args.get("try_slug", "")) != "":
		_try_on(str(args.get("try_category", "")), str(args["try_slug"]))
	elif FeaturedBoards.exists(str(args.get("try_look", ""))):
		_try_look(str(args["try_look"]))
	AppTheme.pop_in(_panel)
	Loadout.refresh_shop()


func close() -> void:
	_close_editor()
	_end_try()
	ui.game.rig.screen_shift = Vector2.ZERO
	ui.game.show_attract()


# --- Layout --------------------------------------------------------------------------------------

## A wide theme font could push Randomize, Reset and Get more past the locker's edge: they share
## the row by how long each word is, and only a word that can't fit then gives way (ellipsis).
func _fit_footer() -> void:
	for node in _footer.get_children():
		var b := node as Button
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		for state: String in ["normal", "hover", "pressed", "disabled"]:  # Slim sides: a narrow locker keeps whole words.
			var style := AppTheme.get_theme().get_stylebox(state, b.theme_type_variation).duplicate() as StyleBox
			style.content_margin_left = 10
			style.content_margin_right = 10
			b.add_theme_stylebox_override(state, style)
		b.custom_minimum_size.x = 56.0
		var font_size := b.get_theme_font_size("font_size")
		b.size_flags_stretch_ratio = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 34.0


## Back, the MY BOARD pill, the centre-view button and Shop. `compact` (phones) slims them so
## they share a phone's width.
func _build_top(compact: bool) -> void:
	_top_compact = compact
	ProfileUi.clear(_top)
	_top.add_theme_constant_override("separation", 6 if compact else 10)
	var back := AppTheme.button("Back", "Ghost", func() -> void: ui.home(), 46)
	_top.add_child(back)
	var title_bg := AppTheme.PURPLE.darkened(0.1)  # Deep enough for white text at 4.5:1.
	var title := AppTheme.pill("MY BOARD", title_bg, AppTheme.readable_on(title_bg, Color.WHITE, 4.5), 14 if compact else 18)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(title)
	_title_pill = title
	# Centre the view: back to the category's shot, undoing any pinch, drag or tilt.
	_top.add_child(ViewResetButton.make(func() -> void: _frame_shot(Game3D.PREVIEW_SHOTS.get(_category, "half")), 42.0 if compact else 46.0))
	_top.add_child(AppTheme.spacer())
	var shop := ProfileUi.colored_button("Shop", AppTheme.GOLD, AppTheme.INK, func() -> void: ui.show_screen("shop", {"category": _category}), 46)
	_top.add_child(shop)
	_shop_button = shop
	if compact:
		for b: Button in [back, shop]:
			b.add_theme_font_size_override("font_size", 17)
			ProfileUi.slim_sides(b, 12)
		var style := title.get_theme_stylebox("panel").duplicate() as StyleBox
		style.content_margin_left = 9
		style.content_margin_right = 9
		title.add_theme_stylebox_override("panel", style)


## Landscape: the locker on the right and the board centred in the room left of it. Portrait: the
## locker is a sheet along the bottom (foldable), the board sits above it.
func _layout() -> void:
	_portrait = ProfileUi.fit(_frame, SafeArea.size(self))
	var view := _frame.size
	var narrow := view.x < ProfileUi.NARROW
	if narrow != _top_compact:
		_build_top(narrow)
	_fit_footer()
	# A landscape phone: the locker takes the full height beside the top bar (which ends before it),
	# its toggles in two columns down its left edge and no hint, so its items have the height.
	var short := not _portrait and view.y < SHORT_LANDSCAPE
	if short and _chip_grid.get_parent() != _chip_side:
		_chip_grid.reparent(_chip_side, false)
	elif not short and _chip_grid.get_parent() != _box:
		_chip_grid.reparent(_box, false)
		_box.move_child(_chip_grid, 1)
	_chip_side.visible = short
	_heading.add_theme_font_size_override("font_size", 22 if short else 26)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	AppTheme.set_card_padding(_panel, narrow or _portrait or short)
	_fold_button.visible = _portrait
	# Balanced rows of at most six beside the board; two rows in a portrait sheet (slimmer
	# toggles), so the item tiles keep most of the sheet.
	var rows := 2 if _portrait else ceili(ORDER.size() / 6.0)
	_chip_grid.columns = 2 if short else ceili(ORDER.size() / float(rows))
	_chip_grid.add_theme_constant_override("h_separation", 4 if _portrait or short else 6)
	_chip_grid.add_theme_constant_override("v_separation", 4 if short else 6)
	var chip := Vector2(40, 44)
	if _portrait:
		chip = Vector2(30, 40)
	elif short:  # Nine rows down the locker's height.
		chip = Vector2(34, clampf(floorf((view.y - 28.0 - 28.0 - 8.0 * 4.0) / 9.0), 30.0, 40.0))
	for key: String in _chips:
		(_chips[key] as Button).custom_minimum_size = chip
	_fold_button.text = "Show" if _folded else "Hide"
	var shift := Vector2.ZERO
	if _portrait:
		var sheet := FOLDED_HEIGHT if _folded else roundf(view.y * (PLACING_SHEET_SHARE if _category in ["topper", "decor"] else SHEET_SHARE))
		_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 8)
		_panel.offset_top = -sheet
		_panel.offset_bottom = -8
		shift = Vector2(0.0, -(sheet / view.y) * 0.5 + (TOP_BAR / view.y) * 0.5)
	else:
		var width := minf(PANEL_WIDTH + 80.0, view.x * 0.52) if short else minf(PANEL_WIDTH, view.x * 0.42)
		width = maxf(width, _panel.get_combined_minimum_size().x)  # Never narrower than its content.
		_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE, Control.PRESET_MODE_MINSIZE, 14)
		_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_panel.offset_left = -width - 14.0
		_panel.offset_right = -14.0
		_panel.offset_top = 14.0 if short else TOP_BAR + 6.0
		_panel.offset_bottom = -14.0
		if short:
			_top.offset_right = -width - 28.0
		# Beside a landscape phone's locker the top bar gives way: the MY BOARD pill first, then the
		# Shop button's padding, so nothing slides under the locker.
		var room := view.x - width - 42.0
		_title_pill.visible = true
		if short and _top.get_combined_minimum_size().x > room:
			_title_pill.visible = false
		if short and _top.get_combined_minimum_size().x > room:
			ProfileUi.slim_sides(_shop_button, 10)
		# The top bar's Shop does what Get more does: a narrow locker keeps Randomize and Reset whole.
		_get_more_button.visible = not short or width >= 420.0
		shift = Vector2(-((width + 14.0) / view.x) * 0.5, (TOP_BAR / view.y) * 0.5)
		_panel_width = width
	_hint.visible = not (_portrait and _folded) and not short
	_items_scroll.visible = not (_portrait and _folded)
	_footer.visible = not (_portrait and _folded)
	ui.game.rig.screen_shift = shift
	_place_try_bar()


## Tiles fill the locker's width: three across in the side panel, more on a wide phone sheet.
func _fit_tiles() -> void:
	var inner := _items_scroll.size.x - 14.0 - ITEM_ROOM * 2.0  # Room for the scroll bar and the margin.
	if inner <= 0.0:
		return
	var columns := clampi(int(inner / 104.0), 3, 6)
	var width := floorf((inner - (columns - 1) * 8.0) / columns)
	if absf(width - _tile_width) > 1.0:
		_tile_width = width
		_refresh_items.call_deferred()


func _place_try_bar() -> void:
	var view := _frame.size
	var width := minf(view.x - 28.0, 560.0)
	if not _portrait:
		width = minf(width, view.x - _panel_width - 60.0)
	_try_bar.custom_minimum_size.x = width
	_try_label.custom_minimum_size.x = 70.0 if _portrait else 120.0  # Phones: room for two buttons.
	_try_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE)
	var left := 14.0 if _portrait else maxf(14.0, (view.x - _panel_width - 28.0 - width) / 2.0)
	_try_bar.position = Vector2(roundf(left if not _portrait else (view.x - width) / 2.0), TOP_BAR + 4.0)


## A camera shot for the category. Portrait shots come closer than the shop preview's: the board
## only has the room above the locker sheet, and nothing else needs to fit.
func _frame_shot(shot: String) -> void:
	ui.game.rig.frame(shot)
	_zoom_for(shot)


## Portrait: closer, except the toppers and decors, which stand past the board's width. (A factor
## of 1 leaves the shot alone: zooming clamps to the rig's max distance, and the decors' shot is past it.)
func _zoom_for(shot: String) -> void:
	var factor := float(PORTRAIT_ZOOM.get(shot, 0.8)) if _portrait else float(DESKTOP_ZOOM_OUT.get(shot, 1.0))
	if not is_equal_approx(factor, 1.0):
		ui.game.rig.zoom_by(factor)


func _toggle_fold() -> void:
	_folded = not _folded
	_layout()


# --- Categories ----------------------------------------------------------------------------------

func _switch(category: String) -> void:
	_close_editor()
	var resheet := _portrait and (category in ["topper", "decor"]) != (_category in ["topper", "decor"])
	_category = category
	_selected = -1
	_drag_index = -1
	if resheet:
		_layout()
	for key: String in _chips:
		_paint_toggle(_chips[key], key == category)
	_heading.text = CosmeticCatalog.label(category)
	_set_hint()
	if _trying.is_empty():
		_frame_shot(Game3D.PREVIEW_SHOTS.get(category, "half"))
	_refresh_items()


func _category_toggle(key: String) -> Button:
	var b := AppTheme.button("", "Ghost", _switch.bind(key), 44)
	b.custom_minimum_size.x = 40
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = CosmeticCatalog.label(key)
	var picture := TileIcon.new(TileIcon.category_icon(key), Vector2(30, 30))  # In the interface theme's icon style.
	ProfileUi.on_face(b, picture, 4, 4, 0.0)
	b.add_child(picture)
	_paint_toggle(b, false)
	return b


## Lights the open category's toggle. Slim side padding, so a phone's row of nine fits.
func _paint_toggle(b: Button, lit: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style := AppTheme.get_theme().get_stylebox(state, "AccentButton" if lit else "GhostButton").duplicate() as StyleBox
		style.content_margin_left = 4
		style.content_margin_right = 4
		b.add_theme_stylebox_override(state, style)


func _set_hint() -> void:
	match _category:
		"taunt":
			_hint.text = "All your taunts are in the Taunt menu during matches. Tap one to throw it."
		# Phones: one line, so the placing map below still shows in the sheet.
		"topper":
			_hint.text = "Drag them along the rims, or tap one." if _portrait \
				else "Up to nine along the rims of your half. Drag them on the table or the map, or tap one and use the arrows."
		"decor":
			_hint.text = "Drag them beside the board, or tap one." if _portrait \
				else "Up to six on the table beside your half. Drag them where you like, or tap one and use the arrows."
		_:
			if Loadout.POOLS.has(_category):
				var each := "each knockout" if _category == "kill" else "each battle you win"
				_hint.text = "Wear several: %s plays one of them at random. Tap one to add it or take it off." % each
			else:
				var who := " Opponents still on the default see it too." if _category in ["arena", "board"] else " Your opponent sees it too."
				_hint.text = "Tap to wear it." + who


func _refresh_items() -> void:
	if _editor != null:
		return  # The flag editor owns the locker until Done.
	ProfileUi.clear(_items)
	_map = null
	if _category in ["topper", "decor"]:
		_items.add_child(_arrange_panel())
		_items.add_child(AppTheme.label("Your toppers" if _category == "topper" else "Your table decors", "", 16, AppTheme.MUTED))
	var owned := _owned(_category)
	var flags: Array = []
	if _category == "topper":  # Country flags get their own list below, by region.
		flags = owned.filter(ToppersLibrary.is_country_item)
		owned = owned.filter(func(slug: String) -> bool: return not ToppersLibrary.is_country_item(slug))
	if _category == "taunt":
		_items.add_child(_taunt_list(owned))
	else:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		for slug: String in owned:
			flow.add_child(_tile(_category, slug))
		_items.add_child(flow)
	var defaults := 1 if Loadout.DEFAULTS.has(_category) else 0
	if owned.size() + flags.size() <= defaults:
		var note := ProfileUi.note("Nothing else here yet. Find more in the Shop.", 16)
		_items.add_child(note)
	if not flags.is_empty():
		_items.add_child(_country_flags(flags))


## Your country flags. A few show as they are; a lot get a search field and region headers, one
## region open at a time, so the locker never becomes a 250-tile scroll.
func _country_flags(flags: Array) -> Control:
	var box := AppTheme.vbox(8)
	box.add_child(AppTheme.label("Country flags  ·  %d" % flags.size(), "", 16, AppTheme.MUTED))
	flags.sort_custom(func(a: String, b: String) -> bool:
		var pa := ToppersLibrary.country_of(a) == "ph"
		var pb := ToppersLibrary.country_of(b) == "ph"
		if pa != pb:
			return pa
		return str(CosmeticCatalog.info("topper", a).get("name", a)) < str(CosmeticCatalog.info("topper", b).get("name", b)))
	if flags.size() <= 12:
		box.add_child(_flag_flow(flags))
		return box
	var search := LineEdit.new()
	search.placeholder_text = "Search your flags"
	search.clear_button_enabled = true
	search.custom_minimum_size.y = 42
	search.text = _flag_query
	box.add_child(search)
	_flag_list = AppTheme.vbox(6)
	box.add_child(_flag_list)
	search.text_changed.connect(func(text: String) -> void:
		_flag_query = text
		_fill_flag_list(flags))
	_fill_flag_list(flags)
	return box


func _fill_flag_list(flags: Array) -> void:
	if not is_instance_valid(_flag_list):
		return
	ProfileUi.clear(_flag_list)
	var query := _flag_query.strip_edges().to_lower()
	if query != "":
		var found := flags.filter(func(slug: String) -> bool:
			var item := CosmeticCatalog.info("topper", slug)
			return str(item.get("name", "")).to_lower().contains(query) or str(item.get("tags", "")).to_lower().contains(query))
		if found.is_empty():
			_flag_list.add_child(ProfileUi.note("No flag called that.", 15))
		else:
			_flag_list.add_child(_flag_flow(found.slice(0, 40)))
		return
	var by_region := {}
	for slug: String in flags:
		var region := str(CosmeticCatalog.info("topper", slug).get("region", "Other"))
		if not by_region.has(region):
			by_region[region] = []
		(by_region[region] as Array).append(slug)
	var open := _flag_region
	if not by_region.has(open):
		open = ""
		for region: String in ToppersLibrary.REGIONS:
			if by_region.has(region):
				open = region
				break
	for region: String in ToppersLibrary.REGIONS:
		if not by_region.has(region):
			continue
		var list: Array = by_region[region]
		var header := AppTheme.button("%s  ·  %d   %s" % [region, list.size(), "▾" if region == open else "▸"],
			"Accent" if region == open else "Ghost", Callable(), 40)
		header.add_theme_font_size_override("font_size", 16)
		header.alignment = HORIZONTAL_ALIGNMENT_LEFT
		header.pressed.connect(func() -> void:
			_flag_region = "-" if _flag_region == region or (_flag_region == "" and region == open) else region
			_fill_flag_list(flags))
		_flag_list.add_child(header)
		if region == open and _flag_region != "-":
			_flag_list.add_child(_flag_flow(list))


func _flag_flow(slugs: Array) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	for slug: String in slugs:
		flow.add_child(_tile("topper", slug))
	return flow


## Your taunts with their pictures, names and what each does (TauntTile): one per row in the side
## panel or a phone's sheet, two across when the locker is wide. A tap throws it on the board.
func _taunt_list(slugs: Array) -> GridContainer:
	var grid := GridContainer.new()
	var inner := _items_scroll.size.x - 14.0 - ITEM_ROOM * 2.0
	grid.columns = 2 if inner >= 560.0 else 1
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for slug: String in slugs:
		grid.add_child(TauntTile.make(slug, _pick.bind("taunt", slug)))
	return grid


## Owned items of a category, the default first.
func _owned(category: String) -> Array:
	var out: Array = []
	var fallback := str(Loadout.DEFAULTS.get(category, ""))
	if fallback != "":
		out.append(fallback)
	for slug: String in CosmeticCatalog.slugs(category):
		if slug != fallback and Loadout.owns(category, slug):
			out.append(slug)
	return out


## A small picture tile: tap to wear it (or throw it, for taunts; place it, for toppers). The one
## you wear has a check.
func _tile(category: String, slug: String) -> Button:
	var item := CosmeticCatalog.info(category, slug)
	var worn := category not in ["taunt", "topper", "decor"] and Loadout.is_worn(category, slug)
	var b := AppTheme.button("", "Accent" if worn else "Ghost", _pick.bind(category, slug), 0)
	b.custom_minimum_size = Vector2(_tile_width, 0)
	var column := AppTheme.vbox(4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 6
	column.offset_right = -6
	column.offset_top = 6
	column.offset_bottom = -9
	var picture: Control
	if category == "topper" and ToppersLibrary.is_country_item(slug):  # The flag itself reads best this small.
		var flag := TextureRect.new()
		flag.texture = CountryFlags.texture(ToppersLibrary.country_of(slug))
		flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		flag.custom_minimum_size.y = roundf(_tile_width * 0.56)
		flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture = flag
	else:
		picture = ThumbView.new(category, slug, roundf(_tile_width * 0.56), item.get("swatch", []))
	column.add_child(picture)
	var label_text := "Default" if slug == Loadout.DEFAULTS.get(category) and category in ["arena", "board", "chip", "icons", "shape", "territory", "kill"] \
		else ("None" if slug == "none" else str(item.get("name", slug.capitalize())))
	var name_label := AppTheme.label(label_text, "", 14)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	AppTheme.fit_label(name_label, 11)  # A little smaller in wide theme fonts, then "...".
	column.add_child(name_label)
	b.add_child(column)
	b.custom_minimum_size.y = roundf(_tile_width * 0.56) + 46.0
	if worn:
		var check := TileIcon.new("check", Vector2(26, 26))
		check.set_anchors_preset(Control.PRESET_TOP_RIGHT)  # Pinned inside the tile's top-right corner.
		check.offset_left = -30
		check.offset_right = -4
		check.offset_top = 3
		check.offset_bottom = 29
		b.add_child(check)
	b.tooltip_text = str(item.get("desc", ""))
	return b


func _pick(category: String, slug: String) -> void:
	match category:
		"taunt":
			ui.game.throw_taunt(ui.game.board.my_side, slug)
		"topper":
			_place_topper(slug)
		"decor":
			_place_decor(slug)
		_:
			_end_try()
			if Loadout.POOLS.has(category):  # Kills and clips: several worn, each tap in or out.
				var adding := not Loadout.is_worn(category, slug)
				Loadout.toggle_worn(category, slug)
				if not adding:
					return
			else:
				Loadout.equip(category, slug)
			if category == "clip":
				ClashCutIn.demo(ui, slug)
			elif category == "finale":
				ui.game.preview_finale(slug)
			elif category == "entrance":
				ui.game.preview_entrance(slug)
			elif category in ["move", "trail", "kill"]:
				await get_tree().create_timer(0.35).timeout
				if visible:
					ui.game.preview_effect(category)
					if category == "move":
						Audio.play_item("move", slug)


# --- Toppers and table decors: placing them ------------------------------------------------------

## The placement map, and what you can do with the selected topper or decor.
func _arrange_panel() -> Control:
	var box := AppTheme.vbox(8)
	var kind := _category
	var list := _arranged()
	if _selected >= list.size():
		_selected = -1
	var entries: Array = []
	for i in list.size():
		var entry: Dictionary = list[i]
		entries.append({"p": _place_point(kind, entry), "slug": entry["slug"], "flag": entry.get("flag")})
	var decors := ui.game.board.decors_of(ui.game.board.my_side)
	_map = ToppersMap.new(kind, entries, _selected, decors.keep_out() if kind == "decor" and decors != null else [])
	_map.max_height = _items_scroll.size.y - 2.0 * ITEM_ROOM - 4.0  # Whole in view, even in a short locker.
	_map.picked.connect(func(index: int) -> void:
		_selected = -1 if index == _selected else index
		_refresh_items())
	_map.dragged.connect(func(index: int, at: Vector3, done: bool) -> void:
		_selected = index
		_move_to(index, at, done))
	box.add_child(_map)
	var limit := ToppersLibrary.MAX_SLOTS if kind == "topper" else DecorLibrary.MAX_ITEMS
	var words := AppTheme.label("", "", 15)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(words)
	if _selected < 0:
		words.text = "%d of %d placed. Tap one to move or remove it; tap a %s below to add it." % [list.size(), limit, "topper" if kind == "topper" else "decor"]
		words.add_theme_color_override("font_color", AppTheme.MUTED)
	else:
		var entry: Dictionary = list[_selected]
		var slug: String = entry["slug"]
		words.text = "%s  ·  tap another below to swap it" % str(CosmeticCatalog.info(kind, slug).get("name", slug))
		var row := HFlowContainer.new()  # Wraps in a narrow locker.
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 6)
		var steps := [[-1, 0], [1, 0]] if kind == "topper" else [[-1, 0], [1, 0], [0, -1], [0, 1]]
		for step: Array in steps:
			var b := AppTheme.button("", "Ghost", _nudge.bind(step[0], step[1]), 40)
			b.custom_minimum_size.x = 44
			var tips := {Vector2i(-1, 0): "Move left", Vector2i(1, 0): "Move right", Vector2i(0, -1): "Move away", Vector2i(0, 1): "Move closer"}
			b.tooltip_text = ("Back along the rims" if step[0] < 0 else "On along the rims") if kind == "topper" else tips[Vector2i(step[0], step[1])]
			var arrow := Chevron.new(Vector2(step[0], step[1]))
			arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
			b.add_child(arrow)
			row.add_child(b)
		if kind == "topper" and entry.get("kind") == "flag" and ToppersLibrary.country_of(slug) == "":
			var design := AppTheme.button("Country" if ToppersLibrary.form_of(slug) == "country" else "Design", "Accent", _edit_flag.bind(_selected), 40)
			design.add_theme_font_size_override("font_size", 15)
			row.add_child(design)
		var remove := AppTheme.button("Remove", "Ghost", _remove_selected, 40)
		remove.add_theme_font_size_override("font_size", 15)
		row.add_child(remove)
		box.add_child(row)
	return box


## An arrow drawn on a nudge button (pointing `dir`), in the button's ink.
class Chevron extends Control:
	var dir := Vector2.RIGHT

	func _init(direction: Vector2) -> void:
		dir = direction
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.2
		var side := Vector2(-dir.y, dir.x)
		draw_polyline(PackedVector2Array([c - dir * r * 0.5 + side * r, c + dir * r * 0.6, c - dir * r * 0.5 - side * r]),
			AppTheme.get_theme().get_color("font_color", "GhostButton"), 3.5, true)


## The open category's placed things: topper slots, or decor items as the table shows them (as
## saved while something is tried on).
func _arranged() -> Array:
	if _category == "topper":
		return Loadout.get_toppers()["slots"]
	var decors := ui.game.board.decors_of(ui.game.board.my_side)
	return decors.items() if decors != null and _trying.is_empty() else Loadout.get_decors()["items"]


func _place_point(kind: String, entry: Dictionary) -> Vector3:
	return ToppersLibrary.slot_point(entry) if kind == "topper" else DecorLibrary.item_point(entry)


## Adds a topper at the first free place on the rims (or swaps the selected one for it).
func _place_topper(slug: String) -> void:
	if not Loadout.owns("topper", slug):
		return
	var config: Dictionary = Loadout.get_toppers().duplicate(true)
	var slots: Array = config["slots"]
	var slot := {"kind": ToppersLibrary.kind_of(slug), "slug": slug}
	if slot["kind"] == "flag":
		slot["flag"] = ToppersLibrary.flag_design(slug, {})
	var index := _selected
	if index >= 0 and index < slots.size():
		slot["zone"] = slots[index]["zone"]
		slot["t"] = slots[index]["t"]
		slots[index] = slot
	elif slots.size() >= ToppersLibrary.MAX_SLOTS:
		ui.toast("Nine is the most. Tap one on the map to swap it, or remove one first.", AppTheme.PURPLE)
		return
	else:
		var at := ToppersLibrary.free_place(slots)
		slot["zone"] = at[0]
		slot["t"] = at[1]
		index = slots.size()
		slots.append(slot)
		_selected = -1  # Added: the next tile adds another (a selected one would be swapped).
	Loadout.set_toppers(config)
	_frame_shot("toppers")
	if slot["kind"] == "flag" and ToppersLibrary.country_of(slug) == "":
		_edit_flag(index)


## Adds a decor in the first free place beside your half (or swaps the selected one for it).
func _place_decor(slug: String) -> void:
	if not Loadout.owns("decor", slug):
		return
	var items: Array = _arranged().duplicate(true)
	var keep_out := _keep_out()
	var index := _selected
	if index >= 0 and index < items.size():
		var others := items.duplicate()
		others.remove_at(index)
		var at := DecorLibrary.settle(slug, items[index]["zone"], items[index]["u"], items[index]["v"], others, keep_out)
		if at.is_empty():
			ui.toast("No room for that one here.", AppTheme.RED)
			return
		items[index] = {"slug": slug, "zone": at[0], "u": at[1], "v": at[2]}
	elif items.size() >= DecorLibrary.MAX_ITEMS:
		ui.toast("Six is the most. Tap one on the map to swap it, or remove one first.", AppTheme.PURPLE)
		return
	else:
		var at := DecorLibrary.free_place(slug, items, keep_out)
		if at.is_empty():
			ui.toast("No free room on the table in this arena.", AppTheme.RED)
			return
		items.append({"slug": slug, "zone": at[0], "u": at[1], "v": at[2]})
		_selected = -1
	Loadout.set_decors({"items": items})
	_frame_shot("decors")


func _keep_out() -> Array:
	var decors := ui.game.board.decors_of(ui.game.board.my_side)
	return decors.keep_out() if decors != null else []


func _remove_selected() -> void:
	if _category == "topper":
		var config: Dictionary = Loadout.get_toppers().duplicate(true)
		if _selected >= 0 and _selected < (config["slots"] as Array).size():
			(config["slots"] as Array).remove_at(_selected)
		_selected = -1
		Loadout.set_toppers(config)
	else:
		var items: Array = _arranged().duplicate(true)
		if _selected >= 0 and _selected < items.size():
			items.remove_at(_selected)
		_selected = -1
		Loadout.set_decors({"items": items})


## Moves topper or decor `index` toward `at` (white's frame): a topper slides to the nearest free
## place on the rims, a decor goes there if it fits (else stays where it last fitted). The table
## follows live; `done` saves the place.
func _move_to(index: int, at: Vector3, done: bool) -> void:
	var board := ui.game.board
	if _category == "topper":
		var slots: Array = Loadout.get_toppers()["slots"]
		if index < 0 or index >= slots.size():
			return
		var others := slots.duplicate()
		others.remove_at(index)
		var rim := ToppersLibrary.nearest_rim(at)
		var place := ToppersLibrary.settle(others, rim[0], rim[1])
		var node := board.toppers_of(board.my_side)
		if node != null:
			node.move_slot(index, place[0], place[1])
		if _map != null:
			_map.set_entry_point(index, ToppersLibrary.rim_point(place[0], place[1]))
		if done:
			var config: Dictionary = Loadout.get_toppers().duplicate(true)
			config["slots"][index]["zone"] = place[0]
			config["slots"][index]["t"] = place[1]
			Loadout.set_toppers(config)
	else:
		var items: Array = _arranged().duplicate(true)
		if index < 0 or index >= items.size():
			return
		var others := items.duplicate()
		others.remove_at(index)
		var slug: String = items[index]["slug"]
		# Kept inside the nearer zone, so a drag past its edge slides along it.
		var zone: Rect2 = DecorLibrary.ZONES["L" if at.x < 0.0 else "R"].grow(-DecorLibrary.radius(slug) - 0.01)
		var place := DecorLibrary.place_of(Vector3(clampf(at.x, zone.position.x, zone.end.x), 0.0, clampf(at.z, zone.position.y, zone.end.y)))
		if DecorLibrary.fits(slug, DecorLibrary.point(place[0], place[1], place[2]), others, _keep_out()):
			var node := board.decors_of(board.my_side)
			if node != null:
				node.move_item(index, place[0], place[1], place[2])
			if _map != null:
				_map.set_entry_point(index, DecorLibrary.point(place[0], place[1], place[2]))
			items[index].merge({"zone": place[0], "u": place[1], "v": place[2]}, true)
		if done:
			Loadout.set_decors({"items": items})


## Arrow buttons and keys: the selected topper slides along the rims, a decor steps across the
## table; either hops over a neighbour in the way to the next free place.
func _nudge(dx: int, dz: int) -> void:
	var list := _arranged()
	if _selected < 0 or _selected >= list.size():
		return
	var entry: Dictionary = list[_selected]
	var others := list.duplicate()
	others.remove_at(_selected)
	if _category == "topper":
		var along := ToppersLibrary.to_path(entry["zone"], entry["t"]) + dx * NUDGE * 2.0
		while along >= 0.0 and along <= ToppersLibrary.path_length():
			var at: Array = ToppersLibrary.from_path(along)
			if ToppersLibrary.is_free(others, at[0], at[1]):
				_move_to(_selected, ToppersLibrary.rim_point(at[0], at[1]), true)
				return
			along += dx * 0.05
	else:
		var slug := str(entry["slug"])
		for step in range(1, 16):
			var p := DecorLibrary.item_point(entry) + Vector3(dx, 0, dz) * NUDGE * step
			if DecorLibrary.fits(slug, p, others, _keep_out()):
				_move_to(_selected, p, true)
				return


## Dragging a topper or decor on the table itself (mouse or one finger), when its category is open.
func _input(event: InputEvent) -> void:
	if not visible or not _category in ["topper", "decor"] or _editor != null or not _trying.is_empty():
		return
	var pos := Vector2.ZERO
	var pressed := false
	var released := false
	var motion := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenTouch and event.index == 0:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseMotion and _drag_index >= 0 and event.device != InputEvent.DEVICE_ID_EMULATION:
		pos = event.position
		motion = true
	elif event is InputEventScreenDrag and event.index == 0 and _drag_index >= 0:
		pos = event.position
		motion = true
	else:
		return
	if pressed:
		if _over_ui(pos):
			return
		var hit := _pick_on_table(pos)
		if hit < 0:
			return
		_drag_index = hit
		_drag_moved = false
		get_viewport().set_input_as_handled()
	elif motion:
		var at: Variant = _table_point(pos)
		if at != null:
			_drag_moved = true
			_move_to(_drag_index, at, false)
		get_viewport().set_input_as_handled()
	elif released and _drag_index >= 0:
		var index := _drag_index
		_drag_index = -1
		var at: Variant = _table_point(pos)
		if _drag_moved and at != null:
			_selected = index
			_move_to(index, at, true)
		else:
			_selected = index
			_refresh_items()
		get_viewport().set_input_as_handled()


## Arrow keys (and a gamepad's d-pad) nudge the selected topper or decor.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _category in ["topper", "decor"] or _selected < 0 or _editor != null:
		return
	for step: Array in [["ui_left", -1, 0], ["ui_right", 1, 0], ["ui_up", 0, -1], ["ui_down", 0, 1]]:
		if event.is_action_pressed(step[0], true):
			if _category == "decor" or step[2] == 0:
				_nudge(step[1], step[2])
				get_viewport().set_input_as_handled()
			return


func _over_ui(pos: Vector2) -> bool:
	var at := SafeArea.to_layer(pos)  # A viewport position; the controls are in the safe area.
	for control: Control in [_panel, _top, _try_bar]:
		if control.visible and control.get_global_rect().has_point(at):
			return true
	return false


## The point on the table (white's frame) under a screen position: the board's top for toppers,
## the ground for decors. Null if the ray misses.
func _table_point(pos: Vector2) -> Variant:
	var camera := ui.game.rig.camera
	var board := ui.game.board
	var plane_y := board.global_position.y + (Board3D.FRAME_TOP if _category == "topper" else Board3D.GROUND_Y)
	var origin := camera.project_ray_origin(pos)
	var dir := camera.project_ray_normal(pos)
	if absf(dir.y) < 0.001:
		return null
	var t := (plane_y - origin.y) / dir.y
	if t < 0.0:
		return null
	var node: Node3D = board.toppers_of(board.my_side) if _category == "topper" else board.decors_of(board.my_side)
	var hit := origin + dir * t
	return node.to_local(hit) if node != null else board.to_local(hit)


## Which of your toppers or decors is under a screen position (-1: none).
func _pick_on_table(pos: Vector2) -> int:
	var at: Variant = _table_point(pos)
	if at == null:
		return -1
	var board := ui.game.board
	var best := -1
	var best_d := INF
	if _category == "topper":
		var node := board.toppers_of(board.my_side)
		if node == null:
			return -1
		for i in node.slot_count():
			var d := Vector2(at.x, at.z).distance_to(Vector2(node.slot_position(i).x, node.slot_position(i).z))
			if d < 0.75 and d < best_d:
				best_d = d
				best = i
	else:
		var node := board.decors_of(board.my_side)
		if node == null:
			return -1
		var items := node.items()
		for i in node.item_count():
			var d := Vector2(at.x, at.z).distance_to(Vector2(node.item_position(i).x, node.item_position(i).z))
			if d < DecorLibrary.radius(str(items[i]["slug"])) + 0.35 and d < best_d:
				best_d = d
				best = i
	return best


func _edit_flag(index: int) -> void:
	var slots: Array = Loadout.get_toppers()["slots"]
	if index >= slots.size() or slots[index]["kind"] != "flag":
		return
	_close_editor()
	ProfileUi.clear(_items)
	_editing_slot = index
	var slug: String = slots[index]["slug"]
	_editor = FlagEditor.new(slots[index].get("flag", {}), slug)
	_editor.ui = ui
	_editor.changed.connect(_on_flag_changed)
	_editor.done.connect(func() -> void:
		_close_editor()
		_set_hint()
		_refresh_items())
	_items.add_child(_editor)
	_hint.text = {"banner": "Your banner hangs beside your half. Everyone sees it.",
		"feather": "Your feather flag stands beside your half. Everyone sees it.",
		"country": "Pick the flag to fly beside your half. Everyone sees it."}.get(ToppersLibrary.form_of(slug), "Your flag waves beside your half. Everyone sees it.")
	if _portrait and _folded:
		_toggle_fold()


func _on_flag_changed(design: Dictionary) -> void:
	var config: Dictionary = Loadout.get_toppers().duplicate(true)
	var slots: Array = config["slots"]
	if _editing_slot >= 0 and _editing_slot < slots.size():
		slots[_editing_slot]["flag"] = design
		Loadout.set_toppers(config)


func _close_editor() -> void:
	if _editor != null and is_instance_valid(_editor):
		_editor.queue_free()
	_editor = null
	_editing_slot = -1


# --- Trying something on -------------------------------------------------------------------------

## Shows an item on your board without equipping it (from the shop's "Try on My Board").
func _try_on(category: String, slug: String) -> void:
	if CosmeticCatalog.info(category, slug).is_empty():
		return
	_trying = [category, slug]
	if category in ORDER and category != _category:
		_switch(category)
	ui.game.preview_item(category, slug)
	_zoom_for(Game3D.PREVIEW_SHOTS.get(category, "half"))
	_try_label.text = "Trying on: %s" % str(CosmeticCatalog.info(category, slug).get("name", slug))
	_try_bar.visible = true
	_show_try_actions()
	_place_try_bar()
	AppTheme.pop_in(_try_bar)
	if category in ["aura", "glow", "topper"]:
		Audio.play_item(category, slug)
	if category in ["move", "trail", "kill", "clip", "taunt", "finale", "entrance"]:
		await get_tree().create_timer(0.5).timeout
		if visible and not _trying.is_empty():
			if category == "clip":
				ClashCutIn.demo(ui, slug)
			elif category in ["finale", "entrance"]:
				_replay_tried()
			elif category == "taunt":
				_throw_tried()
			else:
				_replay_tried()


## Moves and trails being tried on: a piece steps forward and back in it (again).
func _replay_tried() -> void:
	if _trying.is_empty() or not _trying[0] in ["move", "trail", "kill", "finale", "entrance"]:
		return
	if _trying[0] == "finale":
		ui.game.preview_finale(_trying[1])
	elif _trying[0] == "entrance":
		ui.game.preview_entrance(_trying[1])
		return  # It plays its own sound.
	else:
		ui.game.preview_effect(_trying[0])
	if _trying[0] in ["move", "trail", "finale"]:
		Audio.play_item(_trying[0], _trying[1])


## Taunts being tried on: throw it across the board (again).
func _throw_tried() -> void:
	if not _trying.is_empty() and _trying[0] == "taunt":
		ui.game.throw_taunt(ui.game.board.my_side, _trying[1])


## Shows a Featured Board's whole look on your side, seen whole, without equipping anything.
func _try_look(slug: String) -> void:
	_trying = ["look", slug]
	ui.game.preview_look(FeaturedBoards.look(slug))
	ui.game.rig.zoom_by(0.8 if _portrait else 1.15)
	_try_label.text = "Trying on: %s (the whole set)" % FeaturedBoards.name_of(slug)
	_try_bar.visible = true
	_show_try_actions()
	_place_try_bar()
	AppTheme.pop_in(_try_bar)


func _show_try_actions() -> void:
	if _trying.is_empty():
		return
	ProfileUi.clear(_try_actions)
	if _trying[0] == "look":
		_show_look_actions(_trying[1])
		return
	var category: String = _trying[0]
	var slug: String = _trying[1]
	if category in ["move", "trail", "finale", "entrance"]:
		var again := {"finale": "Celebrate again", "entrance": "Deploy again"}.get(category, "Move again") as String
		var replay := AppTheme.button(again, "Secondary", _replay_tried, 42)
		replay.add_theme_font_size_override("font_size", 16)
		_try_actions.add_child(replay)
	if category == "taunt":
		var again := AppTheme.button("Throw again", "Secondary", _throw_tried, 42)
		again.add_theme_font_size_override("font_size", 16)
		_try_actions.add_child(again)
	var action: Button
	if category == "taunt" and Loadout.owns(category, slug):
		action = null  # Owned taunts are already in the match menu; nothing to wear.
	elif Loadout.owns(category, slug):
		action = AppTheme.button("Place it" if category in ["topper", "decor"] else "Wear it", "Success", _wear_tried, 42)
	elif not Loadout.available(category, slug):
		action = AppTheme.button("Back %s" % Loadout.returns_text(category, slug), "Ghost", Callable(), 42)
		action.disabled = true
	else:
		action = AppTheme.button(Store.buy_label("Buy", Store.item_price_text(category, slug)), "Primary" if Store.native() else "Secondary", _buy_tried, 42)
		action.add_theme_font_size_override("font_size", 16)
		action.disabled = _buying
	if action != null:
		action.add_theme_font_size_override("font_size", 16)
		_try_actions.add_child(action)
	var stop := AppTheme.button("Stop", "Ghost", func() -> void:
		_end_try()
		_frame_shot(Game3D.PREVIEW_SHOTS.get(_category, "half")), 42)
	stop.add_theme_font_size_override("font_size", 16)
	_try_actions.add_child(stop)


func _show_look_actions(slug: String) -> void:
	var buttons: Array = []
	if FeaturedBoards.owns_all(slug):
		buttons.append(AppTheme.button("Wear the set", "Success", _wear_tried, 42))
	else:
		var buy := AppTheme.button(Store.buy_label("Buy the set", Store.item_price_text("bundle", slug)), "Primary" if Store.native() else "Secondary", _buy_tried, 42)
		buy.add_theme_font_size_override("font_size", 16)
		buy.disabled = _buying or not FeaturedBoards.available(slug)
		buttons.append(buy)
		if FeaturedBoards.owned_count(slug) > 0:
			buttons.append(AppTheme.button("Wear what I own", "Ghost", _wear_tried, 42))
	buttons.append(AppTheme.button("Stop", "Ghost", func() -> void:
		_end_try()
		_frame_shot(Game3D.PREVIEW_SHOTS.get(_category, "half")), 42))
	for b: Button in buttons:
		b.add_theme_font_size_override("font_size", 16)
		_try_actions.add_child(b)


func _wear_tried() -> void:
	var pair := _trying.duplicate()
	_end_try()
	if pair[0] == "look":
		var worn := FeaturedBoards.wear_owned(pair[1])
		ui.toast("Wearing %d pieces of %s." % [worn, FeaturedBoards.name_of(pair[1])], AppTheme.MINT)
		_frame_shot("wide")
		return
	_pick(pair[0], pair[1])


func _buy_tried() -> void:
	if _buying or _trying.is_empty():
		return
	_buying = true
	_show_try_actions()
	var pair := _trying.duplicate()
	var look: bool = pair[0] == "look"
	var res: Dictionary = await Store.buy_item(ui, "bundle" if look else pair[0], pair[1])  # Says itself what went wrong.
	_buying = false
	if res.ok:
		var title: String = FeaturedBoards.name_of(pair[1]) + " set" if look else str(CosmeticCatalog.info(pair[0], pair[1]).get("name", pair[1]))
		ui.toast("Unlocked %s!" % title, AppTheme.MINT)
		if not _trying.is_empty() and _trying[1] == pair[1]:
			_wear_tried()
	elif not _trying.is_empty():
		_show_try_actions()


func _end_try() -> void:
	if _trying.is_empty():
		return
	_trying = []
	_try_bar.visible = false
	ui.game.set_showcase({})


# --- Footer --------------------------------------------------------------------------------------

func _randomize() -> void:
	_end_try()
	_close_editor()
	Loadout.randomize_all()
	ui.toast("A random look from your locker!", AppTheme.PURPLE)


func _reset() -> void:
	_end_try()
	_close_editor()
	ui.confirm("Put every look back to the default?", "Reset", func() -> void: Loadout.reset(), false)


func _get_more() -> void:
	ui.show_screen("shop", {"category": _category})
