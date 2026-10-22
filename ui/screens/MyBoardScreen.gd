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

const ORDER := ["arena", "board", "territory", "chip", "shape", "icons", "aura", "glow", "move", "trail", "kill", "clip", "entrance", "finale", "ambience", "topper", "taunt"]
## Beside the side panel, close shots step back so more of the board shows (wide shots already fit).
const DESKTOP_ZOOM_OUT := {"close": 1.6, "half": 1.3, "toppers": 1.5}
const PORTRAIT_ZOOM := {"toppers": 1.2}
const PANEL_WIDTH := 390.0
const SHEET_SHARE := 0.48  # Portrait: how much of the screen the open locker covers.
const FOLDED_HEIGHT := 132.0
const TOP_BAR := 74.0
const ITEM_ROOM := 5  # Margin around the item tiles inside their scroll box.

var _frame: Control  # Scaled up on portrait phones (ProfileUi.fit).
var _top: HBoxContainer
var _panel: PanelContainer
var _heading: Label
var _fold_button: Button
var _chip_grid: GridContainer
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
var _selected_spot := ""  # Toppers: the spot the next topper goes to ("" = the first free one).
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
	var box := AppTheme.vbox(10)
	_panel.add_child(box)
	var head := AppTheme.hbox(8)
	_heading = AppTheme.label("Locker", "HeadingLabel", 26)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.clip_text = true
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
		# Wide theme fonts are set smaller, so the three still share a phone's width.
		b.add_theme_font_size_override("font_size", roundi(16 * AppTheme.display_scale()))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_footer.add_child(b)
	box.add_child(_footer)

	get_viewport().size_changed.connect(func() -> void:
		if visible:
			_layout()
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
	# Centre the view: back to the category's shot, undoing any pinch, drag or tilt.
	_top.add_child(ViewResetButton.make(func() -> void: _frame_shot(Game3D.PREVIEW_SHOTS.get(_category, "half")), 42.0 if compact else 46.0))
	_top.add_child(AppTheme.spacer())
	var shop := ProfileUi.colored_button("Shop", AppTheme.GOLD, AppTheme.INK, func() -> void: ui.show_screen("shop", {"category": _category}), 46)
	_top.add_child(shop)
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
	_portrait = ProfileUi.fit(_frame, get_viewport().get_visible_rect().size)
	var view := _frame.size
	var narrow := view.x < ProfileUi.NARROW
	if narrow != _top_compact:
		_build_top(narrow)
	_fit_footer()
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	AppTheme.set_card_padding(_panel, narrow or _portrait)
	_fold_button.visible = _portrait
	# Balanced rows of at most six beside the board; two rows in a portrait sheet (slimmer
	# toggles), so the item tiles keep most of the sheet.
	var rows := 2 if _portrait else ceili(ORDER.size() / 6.0)
	_chip_grid.columns = ceili(ORDER.size() / float(rows))
	_chip_grid.add_theme_constant_override("h_separation", 4 if _portrait else 6)
	for key: String in _chips:
		(_chips[key] as Button).custom_minimum_size = Vector2(30, 40) if _portrait else Vector2(40, 44)
	_fold_button.text = "Show" if _folded else "Hide"
	var shift := Vector2.ZERO
	if _portrait:
		var sheet := FOLDED_HEIGHT if _folded else roundf(view.y * SHEET_SHARE)
		_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 8)
		_panel.offset_top = -sheet
		_panel.offset_bottom = -8
		shift = Vector2(0.0, -(sheet / view.y) * 0.5 + (TOP_BAR / view.y) * 0.5)
	else:
		var width := minf(PANEL_WIDTH, view.x * 0.42)
		_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE, Control.PRESET_MODE_MINSIZE, 14)
		_panel.offset_left = -width - 14.0
		_panel.offset_right = -14.0
		_panel.offset_top = TOP_BAR + 6.0
		_panel.offset_bottom = -14.0
		shift = Vector2(-((width + 14.0) / view.x) * 0.5, (TOP_BAR / view.y) * 0.5)
	_hint.visible = not (_portrait and _folded)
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
		width = minf(width, view.x - PANEL_WIDTH - 60.0)
	_try_bar.custom_minimum_size.x = width
	_try_label.custom_minimum_size.x = 70.0 if _portrait else 120.0  # Phones: room for two buttons.
	_try_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE)
	var left := 14.0 if _portrait else maxf(14.0, (view.x - PANEL_WIDTH - 28.0 - width) / 2.0)
	_try_bar.position = Vector2(roundf(left if not _portrait else (view.x - width) / 2.0), TOP_BAR + 4.0)


## A camera shot for the category. Portrait shots come closer than the shop preview's: the board
## only has the room above the locker sheet, and nothing else needs to fit.
func _frame_shot(shot: String) -> void:
	ui.game.rig.frame(shot)
	# Portrait: closer, except the toppers, whose side spots stand past the board's width.
	ui.game.rig.zoom_by(float(PORTRAIT_ZOOM.get(shot, 0.8)) if _portrait else float(DESKTOP_ZOOM_OUT.get(shot, 1.0)))


func _toggle_fold() -> void:
	_folded = not _folded
	_layout()


# --- Categories ----------------------------------------------------------------------------------

func _switch(category: String) -> void:
	_close_editor()
	_category = category
	_selected_spot = ""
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
		"topper":
			_hint.text = "Up to nine around your half: along each side and behind your back row."
		_:
			_hint.text = "Tap to wear it." + (" Your opponent sees it too." if _category not in ["arena", "board"] else " Only you see it.")


func _refresh_items() -> void:
	if _editor != null:
		return  # The flag editor owns the locker until Done.
	ProfileUi.clear(_items)
	if _category == "topper":
		_items.add_child(_topper_spots())
		_items.add_child(AppTheme.label("Your toppers", "", 16, AppTheme.MUTED))
	var owned := _owned(_category)
	var flags: Array = []
	if _category == "topper":  # Country flags get their own list below, by region.
		flags = owned.filter(ToppersLibrary.is_country_item)
		owned = owned.filter(func(slug: String) -> bool: return not ToppersLibrary.is_country_item(slug))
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
	var worn := category not in ["taunt", "topper"] and Loadout.get_item(category) == slug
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
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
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
		_:
			_end_try()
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


# --- Toppers -------------------------------------------------------------------------------------

## The nine spots around your half as a little map, and what you can do with the selected one.
func _topper_spots() -> Control:
	var box := AppTheme.vbox(8)
	var slots: Array = Loadout.get_toppers()["slots"]
	box.add_child(ToppersMap.new(slots, _selected_spot, func(spot: String) -> void:
		_selected_spot = "" if _selected_spot == spot else spot
		_refresh_items()))
	var index := _slot_at(slots, _selected_spot)
	var row := AppTheme.hbox(8)
	var words := AppTheme.label("", "", 15)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	if _selected_spot == "":
		words.text = "%d of %d spots used. Tap a spot, then a topper to put it there." % [slots.size(), ToppersLibrary.MAX_SLOTS]
		words.add_theme_color_override("font_color", AppTheme.MUTED)
	elif index < 0:
		words.text = "%s is empty: tap a topper below to put it there." % ToppersLibrary.spot_name(_selected_spot)
	else:
		var slug: String = slots[index]["slug"]
		words.text = "%s: %s" % [ToppersLibrary.spot_name(_selected_spot), ToppersLibrary.styles()[slug]["name"]]
		if slots[index]["kind"] == "flag" and ToppersLibrary.country_of(slug) == "":
			var design := AppTheme.button("Country" if ToppersLibrary.form_of(slug) == "country" else "Design", "Accent", _edit_flag.bind(index), 38)
			design.add_theme_font_size_override("font_size", 15)
			row.add_child(design)
		var remove := AppTheme.button("Remove", "Ghost", _remove_topper.bind(_selected_spot), 38)
		remove.add_theme_font_size_override("font_size", 15)
		row.add_child(remove)
	box.add_child(row)
	return box


## Index of the slot at `spot` in `slots`, or -1.
func _slot_at(slots: Array, spot: String) -> int:
	for i in slots.size():
		if str(slots[i].get("spot", "")) == spot:
			return i
	return -1


## Puts a topper at the selected spot (replacing what was there), else at the first free spot.
func _place_topper(slug: String) -> void:
	if not Loadout.owns("topper", slug):
		return
	var config: Dictionary = Loadout.get_toppers().duplicate(true)
	var slots: Array = config["slots"]
	var slot := {"kind": ToppersLibrary.kind_of(slug), "slug": slug}
	if slot["kind"] == "flag":
		slot["flag"] = ToppersLibrary.flag_design(slug, {})
	var spot := _selected_spot if ToppersLibrary.SPOTS.has(_selected_spot) else ToppersLibrary.free_spot(slots)
	if spot == "":
		spot = ToppersLibrary.SPOT_ORDER[-1]
		ui.toast("All nine spots were full, so %s was swapped. Tap a spot to pick which." % ToppersLibrary.spot_name(spot), AppTheme.PURPLE)
	slot["spot"] = spot
	var index := _slot_at(slots, spot)
	if index >= 0:
		slots[index] = slot
	else:
		index = slots.size()
		slots.append(slot)
	_selected_spot = ""
	Loadout.set_toppers(config)
	_frame_shot("toppers")
	if slot["kind"] == "flag" and ToppersLibrary.country_of(slug) == "":
		_edit_flag(index)


func _remove_topper(spot: String) -> void:
	var config: Dictionary = Loadout.get_toppers().duplicate(true)
	var slots: Array = config["slots"]
	var index := _slot_at(slots, spot)
	if index >= 0:
		slots.remove_at(index)
	_selected_spot = ""
	Loadout.set_toppers(config)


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
	var shot: String = Game3D.PREVIEW_SHOTS.get(category, "half")
	ui.game.rig.zoom_by(float(PORTRAIT_ZOOM.get(shot, 0.8)) if _portrait else float(DESKTOP_ZOOM_OUT.get(shot, 1.0)))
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
		action = AppTheme.button("Wear it", "Success", _wear_tried, 42)
	elif not Loadout.available(category, slug):
		action = AppTheme.button("Back %s" % Loadout.returns_text(category, slug), "Ghost", Callable(), 42)
		action.disabled = true
	else:
		action = AppTheme.button("Buy · %s" % AppTheme.num(Loadout.price(category, slug)), "Primary", _buy_tried, 42)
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
		var buy := AppTheme.button("Buy the set · %s" % AppTheme.num(FeaturedBoards.set_price(slug)), "Primary", _buy_tried, 42)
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
	var res: Dictionary = await Loadout.buy("bundle" if look else pair[0], pair[1])
	_buying = false
	if res.ok:
		var title: String = FeaturedBoards.name_of(pair[1]) + " set" if look else str(CosmeticCatalog.info(pair[0], pair[1]).get("name", pair[1]))
		ui.toast("Unlocked %s!" % title, AppTheme.MINT)
		if not _trying.is_empty() and _trying[1] == pair[1]:
			_wear_tried()
	else:
		ui.toast(str(res.get("error", "")) if str(res.get("error", "")) != "" else "Not enough credits.", AppTheme.RED)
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
