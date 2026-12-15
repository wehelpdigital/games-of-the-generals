extends Screen
## My Board: your board as everyone sees it, filling the screen, with one locker to wear what you
## own. The locker is built like the Shop: categories as the Shop's tabs (CategoryButton: a rail
## down its side in landscape, a row across a portrait sheet) and items as the Shop's cards. Pick a
## category, tap an item, and the board changes on the spot (and syncs to your account, so
## opponents see it). Effects that only show in play get a demo: a move for trails, a
## knockout for kill effects, a throw for taunts. Toppers have their three spots and the flag
## editor. Randomize, Reset and "Get more" sit at the bottom.
##
## The locker is a side panel in landscape and a foldable sheet at the bottom in portrait; the
## camera keeps the board centred in the room that's left (on phones, filling it) and can be pinched
## and dragged. The expand button in the locker's corner makes it fill the screen, for more items at
## a time, and puts it back.
## "Try on" (from the shop) shows an item you don't own yet, without equipping it, or a Featured
## Board's whole look ("try_look") with Buy the set and Wear what I own.

const ORDER := ["arena", "board", "territory", "chip", "shape", "icons", "aura", "glow", "move", "trail", "kill", "clip", "entrance", "finale", "ambience", "topper", "decor", "taunt"]
## Beside the side panel, close shots step back so more of the board shows (wide shots already fit).
const DESKTOP_ZOOM_OUT := {"close": 1.6, "half": 1.3, "toppers": 1.5, "decors": 1.0}
const PORTRAIT_ZOOM := {"toppers": 1.2, "decors": 1.0}
const NUDGE := 0.3  ## How far an arrow press moves the selected topper or decor (world units).
const PANEL_WIDTH := 600.0  ## The locker beside the board, its category rail included.
const RAIL_WIDTH := 198.0
const RAIL_WIDTH_COMPACT := 174.0
const CARD_MIN := 150.0  ## Item cards: at least this wide (two across at least)...
const CARD_MIN_COMPACT := 130.0  ## ...or this on phones.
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
var _box: VBoxContainer  # The locker's column: heading, tabs (portrait), hint, items, footer.
var _rail_scroll: ScrollContainer  # Landscape: the categories down the locker's left side.
var _rail: VBoxContainer
var _tab_scroll: ScrollContainer  # Portrait: the categories in a row across the sheet.
var _tab_row: HBoxContainer
var _cats_portrait := false  # How the category tabs were last built (they're rebuilt when it changes).
var _cats_compact := false
var _panel_width := PANEL_WIDTH
var _chips: Dictionary = {}  # Category -> its tab.
var _hint: Label
var _items_scroll: ScrollContainer
var _items: VBoxContainer
var _footer: HBoxContainer
var _try_bar: PanelContainer
var _try_label: Label
var _try_actions: HBoxContainer
var _try_more: BoxContainer  # The try bar's buttons but Stop, under the name when one line is too narrow.
var _board_room := Rect2()  # Where the board shows (frame pixels), beside the top bar and the locker.
var _category := "arena"
var _portrait := false
var _folded := false
var _maximized := false  # The locker fills the screen (its expand button), the board hidden behind it.
var _tile_width := 150.0
var _top_compact := false  # Phones: the top bar's slimmer buttons.
var _title_pill: Control  # MY BOARD (left out beside the locker on the smallest landscape phones).
var _size_button: Button  # Expand / contract, in the locker's heading row.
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


const FIRST_TILES := 12

var _listed: Array = []  # _list_state() when the list was built.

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
	var try_lines := AppTheme.vbox(8)
	_try_bar.add_child(try_lines)
	var try_row := AppTheme.hbox(10)
	try_lines.add_child(try_row)
	_try_label = AppTheme.label("", "", 17)
	_try_label.add_theme_font_override("font", AppTheme.heading_font())
	_try_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_try_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_try_label.custom_minimum_size.x = 120
	try_row.add_child(_try_label)
	_try_actions = AppTheme.hbox(8)
	try_row.add_child(_try_actions)
	_try_more = BoxContainer.new()
	_try_more.add_theme_constant_override("separation", 8)
	_try_more.visible = false
	try_lines.add_child(_try_more)
	_frame.add_child(_try_bar)

	_panel = AppTheme.card()
	_frame.add_child(_panel)
	var outer := AppTheme.vbox(10)  # The categories and items, with the footer across the bottom.
	_panel.add_child(outer)
	var body := AppTheme.hbox(12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)
	_rail_scroll = ScrollContainer.new()
	_rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rail = AppTheme.vbox(6)
	_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rail_scroll.add_child(_hover_room(_rail, 6, 4))  # Room for a hovered tab to grow.
	body.add_child(_rail_scroll)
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
	_size_button = ProfileUi.colored_button("", AppTheme.PAPER, AppTheme.INK, _toggle_maximized, 40)
	_size_button.custom_minimum_size.x = 40
	_size_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var size_icon := TileIcon.new("expand", Vector2(20, 20))
	_size_button.add_child(size_icon)
	ProfileUi.on_face(_size_button, size_icon, 10, 10, 0.0)
	head.add_child(_size_button)
	_paint_size_button()
	box.add_child(head)

	_tab_scroll = ScrollContainer.new()
	_tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_tab_row = AppTheme.hbox(8)
	_tab_scroll.add_child(_hover_room(_tab_row, 6, 5))
	box.add_child(_tab_scroll)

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
		var b := AppTheme.button(spec[0], spec[1], spec[2], 48)
		if spec[0] == "Get more":
			_get_more_button = b
		b.add_theme_font_size_override("font_size", 16)  # Wide theme fonts are set smaller (display scale).
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_footer.add_child(b)
	outer.add_child(_footer)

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
	ui.game.clear_showcase()
	ui.game.show_attract(false)  # Both armies on the board: your look on your side, the rival's plain.
	ui.game.rig.showcase = true  # Fingers turn the board like a model, rather than sliding it about.
	_folded = false
	_maximized = false
	_paint_size_button()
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
	_end_try(false)
	ui.game.rig.screen_shift = Vector2.ZERO
	ui.game.rig.showcase = false
	ui.game.rig.fit_room = Rect2()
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
		b.size_flags_stretch_ratio = b.get_theme_font("font").get_string_size(Lang.t(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 34.0


## Back, the MY BOARD pill and the centre-view button. `compact` (phones) slims them so they share a
## phone's width.
func _build_top(compact: bool) -> void:
	_top_compact = compact
	ProfileUi.clear(_top)
	_top.add_theme_constant_override("separation", 6 if compact else 10)
	var back := AppTheme.button("Back", "Ghost", func() -> void: ui.home(), 46)
	back.add_theme_font_size_override("font_size", 18)  # As the Shop's header.
	_top.add_child(back)
	var title_bg := AppTheme.PURPLE.darkened(0.1)  # Deep enough for white text at 4.5:1.
	var title := AppTheme.pill("MY BOARD", title_bg, AppTheme.readable_on(title_bg, Color.WHITE, 4.5), 14 if compact else 18)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(title)
	_title_pill = title
	# Centre the view: back to the category's shot, undoing any pinch, drag or tilt.
	_top.add_child(ViewResetButton.make(func() -> void: _frame_shot(_shot()), 42.0 if compact else 46.0))
	if compact:
		back.add_theme_font_size_override("font_size", 17)
		ProfileUi.slim_sides(back, 12)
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
	var compact := short or narrow or _portrait
	if _chips.is_empty() or _portrait != _cats_portrait or compact != _cats_compact:
		_cats_portrait = _portrait
		_cats_compact = compact
		_build_categories()
	_rail_scroll.visible = not _portrait
	_rail_scroll.custom_minimum_size.x = (RAIL_WIDTH_COMPACT if compact else RAIL_WIDTH) + _bar_room() - 14.0  # The tabs keep their width beside the bar.
	_rail.add_theme_constant_override("separation", 4 if compact else 6)
	_tab_scroll.visible = _portrait and not _folded
	_heading.add_theme_font_size_override("font_size", 22 if short else 26)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	AppTheme.set_card_padding(_panel, narrow or _portrait or short)
	_fold_button.visible = _portrait and not _maximized
	_fold_button.text = "Show" if _folded else "Hide"
	_title_pill.visible = true
	var shift := Vector2.ZERO
	var board_room := Rect2()  # Where the board shows, in pixels of the frame: the camera fits it in there.
	if _maximized:  # The locker fills the screen under the top bar; the board waits behind it.
		_name_get_more("Get more")
		_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8 if _portrait else 14)
		_panel.offset_top = TOP_BAR + (2.0 if _portrait else 6.0)
		board_room = Rect2(0.0, TOP_BAR, view.x, maxf(view.y - TOP_BAR, 60.0))
		_panel_width = view.x
	elif _portrait:
		_name_get_more("Get more")
		var sheet := FOLDED_HEIGHT if _folded else roundf(view.y * (PLACING_SHEET_SHARE if _category in ["topper", "decor"] else SHEET_SHARE))
		_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 8)
		_panel.offset_top = -sheet
		_panel.offset_bottom = -8
		shift = Vector2(0.0, -(sheet / view.y) * 0.5 + (TOP_BAR / view.y) * 0.5)
		board_room = Rect2(0.0, TOP_BAR, view.x, maxf(view.y - sheet - 8.0 - TOP_BAR, 60.0))
	else:
		var width := minf(PANEL_WIDTH - 40.0, view.x * 0.56) if short else minf(PANEL_WIDTH, view.x * 0.47)
		width = maxf(width, _panel.get_combined_minimum_size().x)  # Never narrower than its content.
		_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE, Control.PRESET_MODE_MINSIZE, 14)
		_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_panel.offset_left = -width - 14.0
		_panel.offset_right = -14.0
		_panel.offset_top = 14.0 if short else TOP_BAR + 6.0
		_panel.offset_bottom = -14.0
		if short:
			_top.offset_right = -width - 28.0
		# Beside a landscape phone's locker the top bar gives way: the MY BOARD pill goes, so nothing
		# slides under the locker.
		var room := view.x - width - 42.0
		if short and _top.get_combined_minimum_size().x > room:
			_title_pill.visible = false
		# A narrow locker keeps Randomize and Reset whole beside the shorter word.
		_name_get_more("Get more" if not short or width >= 420.0 else "Shop")
		shift = Vector2(-((width + 14.0) / view.x) * 0.5, (TOP_BAR / view.y) * 0.5)
		board_room = Rect2(0.0, TOP_BAR, maxf(view.x - width - 28.0, 60.0), view.y - TOP_BAR)
		_panel_width = width
	var folded := _portrait and _folded and not _maximized
	_hint.visible = not folded and (not short or _maximized)
	_items_scroll.visible = not folded
	_footer.visible = not folded
	ui.game.rig.screen_shift = shift
	_board_room = board_room
	_place_try_bar()  # And the camera's room for the board (_apply_room).


## What a scroll bar takes from the width beside it (AppTheme's, and a little air).
static func _bar_room() -> float:
	return AppTheme.SCROLLBAR_THICKNESS + 6.0


## Cards fill the locker's width: two across in the side panel and a phone's sheet, more when wide.
func _fit_tiles() -> void:
	var inner := _items_scroll.size.x - _bar_room() - ITEM_ROOM * 2.0  # Room for the scroll bar and the margin.
	if inner <= 0.0:
		return
	var least := CARD_MIN_COMPACT if _cats_compact else CARD_MIN
	var columns := clampi(int((inner + 8.0) / (least + 8.0)), 2, 6)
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
	_fold_try_bar(width)
	_try_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE)
	var left := 14.0 if _portrait else maxf(14.0, (view.x - _panel_width - 28.0 - width) / 2.0)
	_try_bar.position = Vector2(roundf(left if not _portrait else (view.x - width) / 2.0), TOP_BAR + 4.0)
	_apply_room()


## The camera fits the board in the room the top bar and the locker leave it, and while something is
## tried on, under the try bar too (on a phone it covered the board's far rows).
func _apply_room() -> void:
	var view := _frame.size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var room := _board_room
	if _try_bar.visible:
		var below := _try_bar.position.y + _try_bar.get_combined_minimum_size().y + 6.0
		room = Rect2(room.position.x, below, room.size.x, maxf(room.end.y - below, 60.0))
	var fit_room := Rect2(room.position / view, room.size / view)
	if not ui.game.rig.fit_room.is_equal_approx(fit_room):
		ui.game.rig.fit_room = fit_room
		if _trying.is_empty() and _category != "":
			_frame_shot(_shot())  # The room changed: fit the board in again.


## When the buttons leave too little of the name to read on one line (a phone; a landscape phone,
## beside the locker), the buttons but Stop go on a line of their own under the name, and under one
## another when even that's too narrow ("Move again" and "$3.00 · Android app" on a small phone).
func _fold_try_bar(width: float) -> void:
	var buttons: Array[Node] = _try_more.get_children() + _try_actions.get_children()  # Stop is last.
	for b: Node in buttons:
		b.get_parent().remove_child(b)
		_try_actions.add_child(b)
		(b as Control).size_flags_horizontal = Control.SIZE_FILL
	_try_more.visible = false
	var font := _try_label.get_theme_font("font")
	var text := font.get_string_size(Lang.t(_try_label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, _try_label.get_theme_font_size("font_size")).x + 2.0
	_try_label.custom_minimum_size.x = minf(text, 150.0 if _portrait else 200.0)  # Enough of the name to read.
	if _try_bar.get_combined_minimum_size().x <= width:
		return
	_try_label.custom_minimum_size.x = 70.0 if _portrait else 120.0
	if buttons.size() < 2:
		return
	for b: Node in buttons.slice(0, -1):
		_try_actions.remove_child(b)
		_try_more.add_child(b)
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_try_more.vertical = false
	_try_more.visible = true
	if _try_bar.get_combined_minimum_size().x > width:
		_try_more.vertical = true


## A camera shot for the category. Portrait shots come closer than the shop preview's: the board
## only has the room above the locker sheet, and nothing else needs to fit.
func _frame_shot(shot: String) -> void:
	ui.game.rig.frame(shot)
	_zoom_for(shot)
	ui.game.rig.fit_shot(UiScale.is_phone())  # The board whole beside the locker; on a phone's small screen, filling its room.


## Portrait: closer, except the toppers and decors, which stand past the board's width. (A factor
## of 1 leaves the shot alone: zooming clamps to the rig's max distance, and the decors' shot is past it.)
func _zoom_for(shot: String) -> void:
	var factor := float(PORTRAIT_ZOOM.get(shot, 0.8)) if _portrait else float(DESKTOP_ZOOM_OUT.get(shot, 1.0))
	if not is_equal_approx(factor, 1.0):
		ui.game.rig.zoom_by(factor)


func _toggle_fold() -> void:
	_folded = not _folded
	_layout()


## The locker's expand button: the locker fills the screen, more items at a time, or goes back
## beside the board (with the category's shot).
func _toggle_maximized() -> void:
	_set_maximized(not _maximized)
	AppTheme.pop_in(_panel)


func _set_maximized(on: bool) -> void:
	if on == _maximized:
		return
	_maximized = on
	if on:
		_folded = false
	_paint_size_button()
	_layout()
	_refresh_items()
	if not on:
		_frame_shot(_shot())


## Arrows out while the locker is beside the board, in while it fills the screen.
func _paint_size_button() -> void:
	if _size_button == null:
		return
	for child: Node in _size_button.get_children():
		if child is TileIcon:
			(child as TileIcon).set_icon("contract" if _maximized else "expand")
	_size_button.tooltip_text = "Back to the board" if _maximized else "Make the locker bigger"


## The footer's way to the Shop, named to fit the locker (its stretch follows the word).
func _name_get_more(text: String) -> void:
	if _get_more_button.text != text:
		_get_more_button.text = text
		_fit_footer()


## The camera shot for the category.
func _shot() -> String:
	return str(Game3D.PREVIEW_SHOTS.get(_category, "half"))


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
		CategoryButton.light(_chips[key], key == category)
	if _portrait and _chips.has(category):
		_center_tab.call_deferred(_chips[category])
	_heading.text = CosmeticCatalog.label(category)
	_set_hint()
	if _trying.is_empty():
		_frame_shot(_shot())
	if category in ["topper", "decor"] or _listed != _list_state():
		_refresh_items()  # Those two tabs also list what's placed on the table.


## What the list shows: coming back to it unchanged (every time the page opens) keeps what's built.
func _list_state() -> Array:
	return [_category, _tile_width, _owned(_category), Loadout.items.get(_category)]


## The category tabs, as the Shop's (CategoryButton): down the locker's side in landscape, in a
## row across a portrait sheet; rebuilt when that changes or a phone's compact ones come or go.
func _build_categories() -> void:
	ProfileUi.clear(_rail)
	ProfileUi.clear(_tab_row)
	_chips.clear()
	for key: String in ORDER:
		var b := CategoryButton.make(CosmeticCatalog.label(key), CategoryButton.item_picture(key, _cats_compact), _switch.bind(key), _cats_compact)
		CategoryButton.light(b, key == _category)
		if _cats_portrait:
			CategoryButton.fit_width(b)
			_tab_row.add_child(b)
		else:
			_rail.add_child(b)
		_chips[key] = b


## Portrait: scrolls the row of tabs so the open one sits in the middle.
func _center_tab(tab: Button) -> void:
	if is_instance_valid(tab) and tab.get_parent() == _tab_row:
		_tab_scroll.scroll_horizontal = int(tab.position.x + tab.size.x * 0.5 - _tab_scroll.size.x * 0.5)


## Wraps `box` in a margin inside its scroll box, so hovered buttons have room to grow.
func _hover_room(box: Control, sides: int, ends: int) -> MarginContainer:
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right"]:
		room.add_theme_constant_override("margin_" + side, sides)
	for side: String in ["top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, ends)
	room.add_child(box)
	return room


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
				var each := Lang.t("each knockout") if _category == "kill" else Lang.t("each battle you win")
				_hint.text = Lang.t("Wear several: %s plays one of them at random. Tap one to add it or take it off.") % each
			else:
				var who := Lang.t(" Opponents still on the default see it too.") if _category in ["arena", "board"] else Lang.t(" Your opponent sees it too.")
				_hint.text = Lang.t("Tap to wear it.") + who


func _refresh_items() -> void:
	if _editor != null:
		return  # The flag editor owns the locker until Done.
	ProfileUi.clear(_items)
	_listed = _list_state()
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
		_items.add_child(flow)
		var category := _category
		ChunkedBuild.fill(flow, owned, func(slug: String) -> Control: return _tile(category, slug), _first_tiles(owned.size()))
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
	box.add_child(AppTheme.label(Lang.t("Country flags  ·  %d") % flags.size(), "", 16, AppTheme.MUTED))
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
		var header := AppTheme.button("%s  ·  %d   %s" % [Lang.t(region), list.size(), "▾" if region == open else "▸"],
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
	ChunkedBuild.fill(flow, slugs, func(slug: String) -> Control: return _tile("topper", slug), _first_tiles(slugs.size()))
	return flow


## Your taunts with their pictures, names and what each does (TauntTile): one per row in the side
## panel or a phone's sheet, two across when the locker is wide. A tap throws it on the board.
func _taunt_list(slugs: Array) -> GridContainer:
	var grid := GridContainer.new()
	var inner := _items_scroll.size.x - _bar_room() - ITEM_ROOM * 2.0
	grid.columns = 2 if inner >= 560.0 else 1
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	ChunkedBuild.fill(grid, slugs, func(slug: String) -> Control: return TauntTile.make(slug, _pick.bind("taunt", slug)), _first_tiles(slugs.size()))
	return grid


## A screenful now and the rest in the next frames; all of it when the list is scrolled (wearing
## something rebuilds it), so it doesn't come back shorter and jump to the top.
func _first_tiles(total: int) -> int:
	return total if _items_scroll.scroll_vertical > 0 else FIRST_TILES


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


## An item's card, as the Shop shows them: its picture, name and rarity. Tap it to wear it (to
## throw it, for taunts; to place it, for toppers and decors). The one you wear is lit and says so.
func _tile(category: String, slug: String) -> PanelContainer:
	var item := CosmeticCatalog.info(category, slug)
	var worn := category not in ["taunt", "topper", "decor"] and Loadout.is_worn(category, slug)
	var card := PanelContainer.new()
	var style := ProfileUi.box(AppTheme.PAPER.lerp(AppTheme.ACCENT, 0.35) if worn else AppTheme.PAPER, 18, 3)
	style.set_content_margin_all(8)
	style.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size.x = _tile_width
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = str(item.get("desc", ""))
	TouchScroll.on_tap(card, _pick.bind(category, slug))  # A drag scrolls the locker instead.
	var box := AppTheme.vbox(6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	var picture_height := roundf((_tile_width - 16.0) * 0.56)
	var picture: Control
	if category == "topper" and ToppersLibrary.is_country_item(slug):  # The flag itself reads best.
		var flag := TextureRect.new()
		flag.texture = CountryFlags.texture(ToppersLibrary.country_of(slug))
		flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		flag.custom_minimum_size.y = picture_height
		flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture = flag
	else:
		picture = ThumbView.new(category, slug, picture_height, item.get("swatch", []))
	box.add_child(picture)
	# The words sit a little in from the picture's edge, as on the Shop's cards.
	var words_room := MarginContainer.new()
	words_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words_room.add_theme_constant_override("margin_left", 4)
	words_room.add_theme_constant_override("margin_right", 2)
	var words := AppTheme.vbox(4)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words_room.add_child(words)
	box.add_child(words_room)
	var label_text := "Default" if slug == Loadout.DEFAULTS.get(category) and category in ["arena", "board", "chip", "icons", "shape", "territory", "kill"] 		else ("None" if slug == "none" else str(item.get("name", slug.capitalize())))
	var name_label := AppTheme.label(label_text, "", 14 if UiScale.is_phone() else 16)  # Phones: boosted (AppTheme) to 19.
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Long names take another line (three in the widest theme fonts,
	name_label.max_lines_visible = 4 if UiScale.is_phone() else 3  # four with a phone's bigger text on the narrowest phones).
	words.add_child(name_label)
	var line := AppTheme.hbox(6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rarity := str(item.get("rarity", "common"))
	var rarity_color := _rarity_color(rarity)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(11, 11)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", ProfileUi.box(rarity_color, 6, 2))
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(dot)
	if worn:  # Where the Shop says "Owned".
		var wearing := AppTheme.label("Wearing", "", 14, AppTheme.readable_text(AppTheme.MINT.darkened(0.25)))
		wearing.add_theme_font_override("font", AppTheme.heading_font())
		line.add_child(wearing)
	else:
		var rarity_label := AppTheme.label(rarity.capitalize(), "", 13, AppTheme.readable_text(rarity_color.darkened(0.15)))
		rarity_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		AppTheme.fit_label(rarity_label, 10)
		line.add_child(rarity_label)
	words.add_child(line)
	return card


## The Shop's rarity colours.
func _rarity_color(rarity: String) -> Color:
	return {"common": AppTheme.MUTED, "rare": AppTheme.BLUE, "epic": AppTheme.PURPLE, "legendary": AppTheme.PINK}.get(rarity, AppTheme.MUTED)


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
		var placed := Lang.t("%d of %d placed. Tap one to move or remove it; tap a topper below to add it.") if kind == "topper" \
			else Lang.t("%d of %d placed. Tap one to move or remove it; tap a decor below to add it.")
		words.text = placed % [list.size(), limit]
		words.add_theme_color_override("font_color", AppTheme.MUTED)
	else:
		var entry: Dictionary = list[_selected]
		var slug: String = entry["slug"]
		words.text = Lang.t("%s  ·  tap another below to swap it") % str(CosmeticCatalog.info(kind, slug).get("name", slug))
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
	_set_maximized(false)  # The board shows what's tried on.
	if category in ORDER and category != _category:
		_switch(category)
	ui.game.preview_item(category, slug)
	_try_label.text = Lang.t("Trying on: %s") % str(CosmeticCatalog.info(category, slug).get("name", slug))
	_try_bar.visible = true
	_show_try_actions()  # First: the board's room ends at the try bar.
	_zoom_for(Game3D.PREVIEW_SHOTS.get(category, "half"))
	ui.game.rig.fit_shot(UiScale.is_phone())  # As _frame_shot.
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
	_set_maximized(false)
	ui.game.preview_look(FeaturedBoards.look(slug))
	_try_label.text = Lang.t("Trying on: %s (the whole set)") % FeaturedBoards.name_of(slug)
	_try_bar.visible = true
	_show_try_actions()  # First: the board's room ends at the try bar.
	ui.game.rig.zoom_by(0.8 if _portrait else 1.15)
	ui.game.rig.fit_shot()
	AppTheme.pop_in(_try_bar)


func _show_try_actions() -> void:
	if _trying.is_empty():
		return
	ProfileUi.clear(_try_actions)
	ProfileUi.clear(_try_more)
	if _trying[0] == "look":
		_show_look_actions(_trying[1])
	else:
		_show_item_actions(_trying[0], _trying[1])
	_place_try_bar()


func _show_item_actions(category: String, slug: String) -> void:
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
		action = AppTheme.button(Lang.t("Back %s") % Loadout.returns_text(category, slug), "Ghost", Callable(), 42)
		action.disabled = true
	else:
		action = AppTheme.button(Store.buy_label("Buy", Store.item_price_text(category, slug)), "Primary" if Store.sells_here() else "Secondary", _buy_tried, 42)
		action.add_theme_font_size_override("font_size", 16)
		action.disabled = _buying
	if action != null:
		action.add_theme_font_size_override("font_size", 16)
		_try_actions.add_child(action)
	var stop := AppTheme.button("Stop", "Ghost", func() -> void:
		_end_try()
		_frame_shot(_shot()), 42)
	stop.add_theme_font_size_override("font_size", 16)
	_try_actions.add_child(stop)


func _show_look_actions(slug: String) -> void:
	var buttons: Array = []
	if FeaturedBoards.owns_all(slug):
		buttons.append(AppTheme.button("Wear the set", "Success", _wear_tried, 42))
	else:
		var buy := AppTheme.button(Store.buy_label("Buy the set", Store.item_price_text("bundle", slug)), "Primary" if Store.sells_here() else "Secondary", _buy_tried, 42)
		buy.add_theme_font_size_override("font_size", 16)
		buy.disabled = _buying or not FeaturedBoards.available(slug)
		buttons.append(buy)
		if FeaturedBoards.owned_count(slug) > 0:
			buttons.append(AppTheme.button("Wear what I own", "Ghost", _wear_tried, 42))
	buttons.append(AppTheme.button("Stop", "Ghost", func() -> void:
		_end_try()
		_frame_shot(_shot()), 42))
	for b: Button in buttons:
		b.add_theme_font_size_override("font_size", 16)
		_try_actions.add_child(b)


func _wear_tried() -> void:
	var pair := _trying.duplicate()
	_end_try()
	if pair[0] == "look":
		var worn := FeaturedBoards.wear_owned(pair[1])
		ui.toast(Lang.t("Wearing %d pieces of %s.") % [worn, FeaturedBoards.name_of(pair[1])], AppTheme.MINT)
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
		ui.toast(Lang.t("Unlocked %s!") % title, AppTheme.MINT)
		if not _trying.is_empty() and _trying[1] == pair[1]:
			_wear_tried()
	elif not _trying.is_empty():
		_show_try_actions()


## `refit`: the board gets the try bar's room back (not when leaving My Board).
func _end_try(refit := true) -> void:
	if _trying.is_empty():
		return
	_trying = []
	_try_bar.visible = false
	ui.game.set_showcase({})
	if refit:
		_apply_room()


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
