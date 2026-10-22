extends Screen
## The powerup binder: every card in the game, all open to everyone, found by search, filtered by
## rarity or what's in your hand, and sorted by type, name or rarity. Tap a card to see it big (tap it again to flip it over)
## and add it to or drop it from your hand of 5: the cards you bring to "Select" games (online and
## against the AI; "Random" games deal 5 instead, and some games have powerups off).

const GAP := 10.0
const TRAY_GAP := 8.0
const TRAY_MIN_CARD := 96.0  ## Narrower than this in one row of 5 (phones), the hand takes two rows.
const SHORT_HEIGHT := 600.0  ## Landscape screens shorter than this (UI px): smaller cards, a side-by-side card viewer.
const FILTER_RARITIES := [["any", "Any rarity"], ["common", "Common"], ["rare", "Rare"], ["epic", "Epic"], ["legendary", "Legendary"], ["hand", "In my hand"]]

var _page: Dictionary
var _body: VBoxContainer
var _tray: HFlowContainer
var _status: Label
var _shown_label: Label
var _grid: GridContainer
var _rarity_tabs: Dictionary
var _cards: Dictionary = {}  # id -> PowerupCard in the binder
var _selected: Array[String] = []
var _rarity := "any"  # Or "hand": only the cards in your hand.
var _search: LineEdit
var _sort := "type"
var _sort_button: Button
var _empty: Label
var _card_width := 0.0
var _width := 0.0  # The body width the cards were last sized for.


func _ready() -> void:
	_page = ProfileUi.page(self, "Powerups", func() -> void: ui.home(), 1000)
	_body = _page["body"]
	get_viewport().size_changed.connect(_layout)
	GameSession.powerups.changed.connect(_on_loadout_changed)
	_build()


func _on_loadout_changed() -> void:
	if visible:
		_selected = GameSession.powerups.active_slots()
		_refresh()


func open(_args: Dictionary) -> void:
	_selected = GameSession.powerups.active_slots()
	_layout()
	_refresh()
	AppTheme.pop_in(_page["card"])
	if ApiManager.is_logged_in():
		await GameSession.powerups.fetch()
		if visible:
			_selected = GameSession.powerups.active_slots()
			_refresh()


func _layout() -> void:
	ProfileUi.fit_page(_page, get_viewport().get_visible_rect().size)
	_size_cards.call_deferred()


func _build() -> void:
	_body.add_child(ProfileUi.wrap("Every card is open to everyone: build the hand of 5 you bring to Select games. Random games deal you 5, and some games are played with powerups off. Each card works once per match, on your turn (two per turn, tops).", 16, AppTheme.MUTED))

	var hand := AppTheme.card("Row")
	var box := AppTheme.vbox(10)
	hand.add_child(box)
	var head := AppTheme.hbox(8)
	head.add_child(ProfileUi.eyebrow("Your hand", AppTheme.PURPLE))
	head.add_child(AppTheme.spacer())
	_status = AppTheme.label("", "MutedLabel", 15)
	head.add_child(_status)
	box.add_child(head)
	_tray = HFlowContainer.new()
	_tray.alignment = FlowContainer.ALIGNMENT_CENTER
	_tray.add_theme_constant_override("h_separation", int(TRAY_GAP))
	_tray.add_theme_constant_override("v_separation", int(TRAY_GAP))
	box.add_child(_tray)
	var actions := HFlowContainer.new()
	actions.alignment = FlowContainer.ALIGNMENT_END
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	actions.add_child(ProfileUi.small_button("Defaults", "Ghost", _defaults, 42))
	actions.add_child(ProfileUi.small_button("Deal 5", "Ghost", _deal, 42))
	actions.add_child(ProfileUi.small_button("Save hand", "Primary", _save, 42))
	box.add_child(actions)
	_body.add_child(hand)

	_search = AppTheme.field("Search: spy, mine, clock, flag...")
	_search.custom_minimum_size.y = 46
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text: String) -> void: _refresh())
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var find := AppTheme.hbox(8)
	find.add_child(_search)
	_sort_button = ProfileUi.small_button(PowerupLibrary.SORT_LABELS[_sort], "Ghost", _cycle_sort, 46)
	find.add_child(_sort_button)
	_body.add_child(find)
	_rarity_tabs = _chip_row(FILTER_RARITIES, _filter_rarity)
	_shown_label = AppTheme.label("", "MutedLabel", 15)
	_body.add_child(_shown_label)
	_empty = ProfileUi.wrap("No card matches. Try another word or clear the filters.", 16, AppTheme.MUTED)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(_empty)

	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", int(GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP) + 4)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for id in PowerupLibrary.ids():
		var card := PowerupCard.new(id, 160)
		card.pressed.connect(func(c: PowerupCard) -> void: _inspect(c.id))
		_cards[id] = card
		_grid.add_child(card)
	_body.add_child(_grid)
	_body.add_child(ProfileUi.gap(8))


## Card sizes follow the page: two per row on phones, up to six on wide screens (seven smaller ones
## on phones in landscape, where height is short).
func _size_cards() -> void:
	var width := _content_width()
	if is_equal_approx(width, _width):
		return
	_width = width
	var columns := clampi(int((width + GAP) / ((135.0 if _short() else 170.0) + GAP)), 2, 7 if _short() else 6)
	var card_width := floorf(minf((width - GAP * (columns - 1)) / columns, 210.0))
	_grid.columns = columns
	if not is_equal_approx(card_width, _card_width):
		_card_width = card_width
		for card: PowerupCard in _cards.values():
			card.set_card_width(card_width)
	_fill_tray(width)


## The body's width, from the page's own size (not from the body, which the cards would hold wide).
func _content_width() -> float:
	var card: PanelContainer = _page["card"]
	var style := card.get_theme_stylebox("panel")
	var width := card.custom_minimum_size.x if card.custom_minimum_size.x > 0.0 else float(_page["max_width"])
	return floorf(width - style.get_content_margin(SIDE_LEFT) - style.get_content_margin(SIDE_RIGHT) - 20.0)  # 20: the scroll bar.


func _refresh() -> void:
	var query := _search.text.strip_edges().to_lower() if _search else ""
	for id: String in _cards:
		var card: PowerupCard = _cards[id]
		card.selected = _selected.has(id)
		var rarity_ok := _rarity == "any" or (_rarity == "hand" and _selected.has(id)) or PowerupLibrary.rarity(id) == _rarity
		card.visible = rarity_ok and PowerupLibrary.matches(id, query)
	var shown := _cards.values().filter(func(c: PowerupCard) -> bool: return c.visible).size()
	_shown_label.text = "Showing %d of %d cards" % [shown, _cards.size()]
	_empty.visible = shown == 0
	ProfileUi.select_tab(_rarity_tabs, _rarity)
	_fill_tray(_content_width())


## Your hand: one row of 5 where they fit at a readable size, else 3 over 2 bigger ones (phones).
func _fill_tray(width: float) -> void:
	ProfileUi.clear(_tray)
	var room := width - 30.0  # 30: the tray panel padding.
	var slots := PowerupLibrary.MAX_SLOTS
	var per_row := slots if (room - TRAY_GAP * (slots - 1)) / slots >= TRAY_MIN_CARD else ceili(slots / 2.0)
	var slot_width := floorf(clampf((room - TRAY_GAP * (per_row - 1)) / per_row, 44.0, 124.0))
	if _short():
		slot_width = minf(slot_width, maxf(TRAY_MIN_CARD, floorf(_view().y * 0.3 / PowerupCard.ASPECT)))  # A short hand row leaves room for the cards below.
	for i in PowerupLibrary.MAX_SLOTS:
		if i < _selected.size():
			var card := PowerupCard.new(_selected[i], slot_width)
			card.pressed.connect(func(c: PowerupCard) -> void: _inspect(c.id))
			_tray.add_child(card)
		else:
			_tray.add_child(_empty_slot(slot_width))
	_status.text = "%d / %d picked" % [_selected.size(), PowerupLibrary.MAX_SLOTS]


func _empty_slot(width: float) -> Control:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(width, roundf(width * PowerupCard.ASPECT))
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := ProfileUi.box(Color(AppTheme.PURPLE, 0.08), int(width * 0.075), 2, Color(AppTheme.PURPLE, 0.45))
	slot.add_theme_stylebox_override("panel", style)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plus := AppTheme.label("+", "", int(width * 0.4), Color(AppTheme.PURPLE, 0.55))
	plus.add_theme_font_override("font", AppTheme.heading_font())
	plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot.add_child(plus)
	return slot


## A row of filter chips that scrolls sideways when it doesn't fit (phones). Returns key -> button.
func _chip_row(entries: Array, on_pick: Callable) -> Dictionary:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.custom_minimum_size.y = 46
	var row := AppTheme.hbox(6)
	scroll.add_child(row)
	var buttons := {}
	for entry: Array in entries:
		var b := ProfileUi.small_button(entry[1], "Ghost", on_pick.bind(entry[0]), 42)
		buttons[entry[0]] = b
		row.add_child(b)
	_body.add_child(scroll)
	return buttons


## By type, A to Z, by rarity: the grid follows.
func _cycle_sort() -> void:
	_sort = PowerupLibrary.SORTS[(PowerupLibrary.SORTS.find(_sort) + 1) % PowerupLibrary.SORTS.size()]
	_sort_button.text = PowerupLibrary.SORT_LABELS[_sort]
	var order: Array = PowerupLibrary.sorted(_cards.keys(), _sort)
	for i in order.size():
		_grid.move_child(_cards[order[i]], i)


func _filter_rarity(rarity: String) -> void:
	_rarity = rarity
	_refresh()


## The card big: tap it to flip it over; add it to the hand or drop it. On phones in landscape the
## card fills the height and its buttons stand beside it.
func _inspect(id: String) -> void:
	var view := _view()
	var short := _short()
	var box: BoxContainer = AppTheme.hbox(18) if short else AppTheme.vbox(12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var width := floorf(clampf(minf(minf(view.x, 520.0) * 0.72, (view.y - 210.0) / PowerupCard.ASPECT), 190.0, 340.0))
	if short:
		width = floorf(clampf((view.y - 40.0) / PowerupCard.ASPECT, 150.0, 340.0))
	var card := PowerupCard.new(id, width)
	card.hover_lift = false
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.pressed.connect(func(c: PowerupCard) -> void: c.flip(not c.face_down))
	box.add_child(card)
	var side := AppTheme.vbox(12) if short else box
	if short:
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(side)
	var hint := AppTheme.pill("Tap the card to flip it over", AppTheme.INK, Color.WHITE, 15)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	side.add_child(hint)
	var row: BoxContainer = AppTheme.vbox(8) if short else AppTheme.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var picked := _selected.has(id)
	row.add_child(ProfileUi.small_button("Drop from hand" if picked else "Add to hand", "Ghost" if picked else "Primary", _pick_from_viewer.bind(id), 48))
	row.add_child(ProfileUi.small_button("Close", "Ghost", ui.close_dialog, 48))
	side.add_child(row)
	var backdrop := Control.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(_on_backdrop_input)
	ProfileUi.overlay(ui, box, minf(view.x - 24.0, 620.0) if short else 520.0, backdrop)


func _view() -> Vector2:
	return get_viewport().get_visible_rect().size if is_inside_tree() else (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size


## Phones in landscape and other short, wide windows.
func _short() -> bool:
	var view := _view()
	return view.y < SHORT_HEIGHT and view.x > view.y


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		ui.close_dialog()


func _pick_from_viewer(id: String) -> void:
	ui.close_dialog()
	_toggle(id)


func _toggle(id: String) -> void:
	if _selected.has(id):
		_selected.erase(id)
	elif _selected.size() >= PowerupLibrary.MAX_SLOTS:
		ui.toast("Your hand holds %d. Drop one first." % PowerupLibrary.MAX_SLOTS, AppTheme.BLUE)
		return
	else:
		_selected.append(id)
		AppTheme.pop_in(_tray)
	_refresh()
	_hint_unsaved()


## Picks only count once saved: say so after a change.
func _hint_unsaved() -> void:
	if _selected != GameSession.powerups.active_slots():
		_status.text = "%d / %d picked - not saved yet" % [_selected.size(), PowerupLibrary.MAX_SLOTS]


func _defaults() -> void:
	_selected = PowerupLibrary.DEFAULT_LOADOUT.duplicate()
	_refresh()


func _deal() -> void:
	_selected = PowerupLibrary.deal()
	_refresh()


func _save() -> void:
	var problem: String = await GameSession.powerups.save(_selected)
	if problem != "":
		ui.toast(problem, AppTheme.RED)
	else:
		ui.toast("Hand saved!", AppTheme.MINT)
