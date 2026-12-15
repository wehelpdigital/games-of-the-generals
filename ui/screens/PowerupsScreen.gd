extends Screen
## The powerup binder: every card in the game, found by search, filtered by rarity, what you own,
## what's left to buy or what's in your hand, and sorted by type, name or rarity. You own the free
## starter set; every other card shows its price in credits (earned by playing, never bought with
## money) and a Buy button, and is yours at once. Tap a card to see it big (tap it again to flip it
## over) and add it to or drop it from your hand of 5: the cards you bring to "Select" games (online
## and against the AI; "Random" games deal 5 from the cards you own, and some games have powerups off).

const GAP := 10.0
const TRAY_GAP := 8.0
const TRAY_MIN_CARD := 96.0  ## Narrower than this in one row of 5 (phones), the hand takes two rows.
const SHORT_HEIGHT := 600.0  ## Landscape screens shorter than this (UI px): smaller cards, a side-by-side card viewer.
const FILTER_RARITIES := [["any", "All cards"], ["owned", "Owned"], ["locked", "To buy"], ["hand", "In my hand"]]
const RARITY_CYCLE := ["any", "common", "rare", "epic", "legendary"]
const FOOTER := 34.0  ## Under each card: Owned, or its price and Buy.
const NEAR_VIEWS := 1.0  ## Cards exist and show this many screens above and below the view (_near_view).

var _page: Dictionary
var _body: VBoxContainer
var _tray: HFlowContainer
var _status: Label
var _shown_label: Label
var _grid: GridContainer
var _rarity_tabs: Dictionary
var _cards: Dictionary = {}  # id -> PowerupCard in the binder, once it has been near the view
var _cells: Dictionary = {}  # id -> the card's cell (the card and its footer), there from the start
var _footers: Dictionary = {}  # id -> the footer under the card, made with the card
var _waiting: Array[String] = []  # Cards to make, those in view first (_build_some).
var _scroll: ScrollContainer
var _wallet: PanelContainer  # Your credits.
var _intro: HBoxContainer  # The words on top (above the cards on phones held sideways: see _place_intro).
var _buying := false
var _selected: Array[String] = []
var _rarity := "any"  # Which cards: "any", "owned", "locked" or "hand" (only the cards in your hand).
var _rarity_pick := "any"  # And of which rarity (the cycling button).
var _rarity_button: Button
var _search: LineEdit
var _sort := "type"
var _sort_button: Button
var _empty: Label
var _card_width := 0.0
var _width := 0.0  # The body width the cards were last sized for.


func _ready() -> void:
	_page = ProfileUi.page(self, "Powerups", func() -> void: ui.home(), 1000)
	_body = _page["body"]
	_scroll = _page["scroll"]
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: _near_view())
	set_process(false)
	get_viewport().size_changed.connect(_layout)
	GameSession.powerups.changed.connect(_on_loadout_changed)
	ApiManager.user_updated.connect(func(_user: Dictionary) -> void:
		if visible:
			_paint_wallet())
	_build()


func _on_loadout_changed() -> void:
	if visible:
		_selected = GameSession.powerups.active_slots()
		_refresh()


func open(_args: Dictionary) -> void:
	_selected = GameSession.powerups.active_slots()
	ProfileUi.fit_page(_page, SafeArea.size(self))
	_size_cards()
	_refresh()
	_build_some()  # The first cards on this very frame.
	AppTheme.pop_in(_page["card"])
	if ApiManager.is_logged_in():
		await GameSession.powerups.fetch()
		if visible:
			_selected = GameSession.powerups.active_slots()
			_refresh()


func _layout() -> void:
	ProfileUi.fit_page(_page, SafeArea.size(self))
	_place_intro()
	_size_cards.call_deferred()


func _build() -> void:
	var intro := AppTheme.hbox(10)
	_intro = intro
	var words := ProfileUi.wrap("You own the starter cards. Buy more with credits you win by playing (never with money), then build the hand of 5 you bring to Select games. Random games deal you 5 of yours. Each card works once per match, on your turn (two per turn, tops).", 16, AppTheme.MUTED)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro.add_child(words)
	_wallet = EconomyUi.coin_pill(int(ApiManager.user.get("credits", 0)))
	_wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	intro.add_child(_wallet)
	_body.add_child(intro)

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
	_rarity_button = ProfileUi.small_button("Any rarity", "Ghost", _cycle_rarity, 42)
	(_rarity_tabs["any"] as Button).get_parent().add_child(_rarity_button)
	_shown_label = AppTheme.label("", "MutedLabel", 15)
	_shown_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Long languages wrap on a narrow screen.
	_body.add_child(_shown_label)
	_empty = ProfileUi.wrap("No card matches. Try another word or clear the filters.", 16, AppTheme.MUTED)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(_empty)

	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", int(GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP) + 4)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for id in PowerupLibrary.ids():
		var cell := AppTheme.vbox(4)
		cell.set_meta("id", id)
		_cells[id] = cell
		_grid.add_child(cell)
	_body.add_child(_grid)
	_body.add_child(ProfileUi.gap(8))
	_place_intro()


## A card and its footer in the cell waiting for them.
func _make_card(id: String) -> void:
	var card := PowerupCard.new(id, _card_width)
	card.pressed.connect(func(c: PowerupCard) -> void: _inspect(c.id))
	_cells[id].add_child(card)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.custom_minimum_size.y = FOOTER
	_cells[id].add_child(footer)
	_cards[id] = card
	_footers[id] = footer
	card.selected = _selected.has(id)
	var owned := GameSession.powerups.owns(id)
	card.set_locked(not owned)
	_fill_footer(id, owned)


## The binder's card for `id`, made now if it hasn't been near the view yet.
func card_of(id: String) -> PowerupCard:
	if not _cards.has(id):
		_make_card(id)
	return _cards[id]


## There are 222 cards and a screen shows a dozen: laying them all out took a phone seconds. Only cards
## near the view exist and show, each cell keeping its size, so the page scrolls its full length.
func _near_view() -> void:
	if not visible or _card_width <= 0.0:
		return
	var height := maxf(_scroll.size.y, _view().y * 0.5)
	var grid_top := 0.0  # Where the grid starts in the scrolled content, not counting the scroll box's
	var node: Control = _grid  # own child: scrolling is that child moving.
	while node != null and node.get_parent() != _scroll:
		grid_top += node.position.y
		node = node.get_parent() as Control
	var view_top := float(_scroll.scroll_vertical) - grid_top
	var row_height := roundf(_card_width * PowerupCard.ASPECT) + 4.0 + FOOTER + GAP + 4.0
	var in_view: Array[String] = []
	var around: Array[String] = []
	var seen := 0
	for cell: Control in _grid.get_children():
		if not cell.visible:
			continue
		var y := floorf(float(seen) / maxi(_grid.columns, 1)) * row_height
		seen += 1
		var near := y + row_height >= view_top - height * NEAR_VIEWS and y <= view_top + height * (1.0 + NEAR_VIEWS)
		var id := str(cell.get_meta("id"))
		if _cards.has(id):
			_cards[id].visible = near
			_footers[id].visible = near
		elif near:
			(in_view if y + row_height >= view_top and y <= view_top + height else around).append(id)
	_waiting = in_view + around
	set_process(not _waiting.is_empty())


## A frame's share of the waiting cards (ChunkedBuild's budget).
func _build_some() -> void:
	var start := Time.get_ticks_usec()
	while not _waiting.is_empty():
		_make_card(_waiting.pop_front())
		if not ChunkedBuild.all_at_once and Time.get_ticks_usec() - start >= ChunkedBuild.BUDGET_USEC:
			break
	if _waiting.is_empty():
		set_process(false)


func _process(_delta: float) -> void:
	if visible:
		_build_some()
	else:
		set_process(false)  # _near_view starts it again.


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
		var cell_size := Vector2(card_width, roundf(card_width * PowerupCard.ASPECT) + 4.0 + FOOTER)
		for cell: Control in _cells.values():
			cell.custom_minimum_size = cell_size
	_fill_tray(width)
	_near_view()


## The body's width, from the page's own size (not from the body, which the cards would hold wide).
func _content_width() -> float:
	var card: PanelContainer = _page["card"]
	var style := card.get_theme_stylebox("panel")
	var width := card.custom_minimum_size.x if card.custom_minimum_size.x > 0.0 else float(_page["max_width"])
	return floorf(width - style.get_content_margin(SIDE_LEFT) - style.get_content_margin(SIDE_RIGHT) - 20.0 - 12.0)  # 20: the scroll bar; 12: the page body's margins (ProfileUi.page).


func _refresh() -> void:
	var query := _search.text.strip_edges().to_lower() if _search else ""
	var powerups := GameSession.powerups
	for id: String in _cells:
		var owned := powerups.owns(id)
		var filter_ok := (_rarity == "any" or (_rarity == "hand" and _selected.has(id)) or (_rarity == "owned" and owned) \
			or (_rarity == "locked" and not owned)) and (_rarity_pick == "any" or PowerupLibrary.rarity(id) == _rarity_pick)
		(_cells[id] as Control).visible = filter_ok and PowerupLibrary.matches(id, query)
		var card: PowerupCard = _cards.get(id)
		if card:
			card.selected = _selected.has(id)
			if card.locked != not owned:
				card.set_locked(not owned)
				_fill_footer(id, owned)
	var shown := _cells.values().filter(func(c: Control) -> bool: return c.visible).size()
	_shown_label.text = Lang.t("Showing %d of %d cards · you own %d") % [shown, _cells.size(), powerups.owned_count()]
	_paint_wallet()
	_empty.visible = shown == 0
	ProfileUi.select_tab(_rarity_tabs, _rarity)
	_fill_tray(_content_width())
	_near_view()


## Under a card: "Owned", or its price in credits and a Buy button.
func _fill_footer(id: String, owned: bool) -> void:
	var footer: HBoxContainer = _footers[id]
	ProfileUi.clear(footer)
	if owned:
		var tag := AppTheme.label("Starter" if PowerupLibrary.STARTER.has(id) else "Owned", "", 14, AppTheme.readable_text(AppTheme.MINT.darkened(0.3)))
		tag.add_theme_font_override("font", AppTheme.heading_font())
		footer.add_child(tag)
		return
	var buy := AppTheme.button("Buy", "Primary", _ask_buy.bind(id), FOOTER)
	buy.add_theme_font_size_override("font_size", 15)
	buy.tooltip_text = "Buy"
	# Phones: just the price (a phone's bigger text made "Buy" and the price wider than the card).
	var price := "%s %s" % [EconomyUi.COIN, ProfileUi.grouped(PowerupLibrary.price(id))]
	EconomyUi.coin_button_text(buy, price if UiScale.is_phone() else Lang.t("Buy  ") + price)
	if UiScale.is_phone():
		ProfileUi.slim_sides(buy, 8)
	buy.disabled = _buying
	footer.add_child(buy)


func _paint_wallet() -> void:
	if _wallet:
		EconomyUi.set_coin_pill(_wallet, int(ApiManager.user.get("credits", 0)))
		_wallet.visible = ApiManager.is_logged_in()


## Buying a card: log in first; then a confirm with its price, and it's yours at once.
func _ask_buy(id: String) -> void:
	if not ApiManager.is_logged_in():
		ui.require_login("powerups")
		return
	var price := PowerupLibrary.price(id)
	var credits := int(ApiManager.user.get("credits", 0))
	if credits < price:
		ui.toast(Lang.t("%s costs %s %s. Win games and missions for more credits.") % [PowerupLibrary.display_name(id), EconomyUi.COIN, ProfileUi.grouped(price)], AppTheme.BLUE)
		return
	ui.confirm(Lang.t("Buy %s for %s %s?") % [PowerupLibrary.display_name(id), EconomyUi.COIN, ProfileUi.grouped(price)], "Buy", _buy.bind(id), false)


func _buy(id: String) -> void:
	if _buying:
		return
	_buying = true
	_refresh_footers()
	var res: Dictionary = await GameSession.powerups.buy(id)
	_buying = false
	if res.ok:
		ui.toast(Lang.t("%s is yours! Add it to your hand.") % PowerupLibrary.display_name(id), AppTheme.MINT)
		if _cards.has(id):
			AppTheme.pop_in(_cards[id])
	elif res.status == 401:
		ui.require_login("powerups")
	else:
		ui.toast(str(res.error), AppTheme.RED)
	_refresh_footers()
	_refresh()


func _refresh_footers() -> void:
	for id: String in _footers:
		_fill_footer(id, GameSession.powerups.owns(id))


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
	_status.text = Lang.t("%d / %d picked") % [_selected.size(), PowerupLibrary.MAX_SLOTS]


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
## The filter chips, wrapping onto a second line where the page is too narrow for one (a tablet held
## upright): a chip hidden past the edge of a sideways scroll was cut in half.
func _chip_row(entries: Array, on_pick: Callable) -> Dictionary:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var buttons := {}
	for entry: Array in entries:
		var b := ProfileUi.small_button(entry[1], "Ghost", on_pick.bind(entry[0]), 42)
		buttons[entry[0]] = b
		row.add_child(b)
	_body.add_child(row)
	return buttons


## By type, A to Z, by rarity: the grid follows.
func _cycle_sort() -> void:
	_sort = PowerupLibrary.SORTS[(PowerupLibrary.SORTS.find(_sort) + 1) % PowerupLibrary.SORTS.size()]
	_sort_button.text = PowerupLibrary.SORT_LABELS[_sort]
	var order: Array = PowerupLibrary.sorted(_cells.keys(), _sort)
	for i in order.size():
		_grid.move_child(_cells[order[i]], i)
	_near_view()


func _filter_rarity(rarity: String) -> void:
	_rarity = rarity
	_refresh()


## Any rarity, then common, rare, epic, legendary: the grid follows.
func _cycle_rarity() -> void:
	_rarity_pick = RARITY_CYCLE[(RARITY_CYCLE.find(_rarity_pick) + 1) % RARITY_CYCLE.size()]
	_rarity_button.text = "Any rarity" if _rarity_pick == "any" else PowerupLibrary.RARITY_LABELS[_rarity_pick]
	_rarity_button.theme_type_variation = "GhostButton" if _rarity_pick == "any" else "AccentButton"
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
	if GameSession.powerups.owns(id):
		row.add_child(ProfileUi.small_button("Drop from hand" if picked else "Add to hand", "Ghost" if picked else "Primary", _pick_from_viewer.bind(id), 48))
	else:
		var buy := ProfileUi.small_button("Buy", "Primary", func() -> void:
			ui.close_dialog()
			_ask_buy(id), 48)
		EconomyUi.coin_button_text(buy, Lang.t("Buy  %s %s") % [EconomyUi.COIN, ProfileUi.grouped(PowerupLibrary.price(id))])
		row.add_child(buy)
	side.add_child(row)
	var corner := AppTheme.hbox(0)
	corner.add_child(AppTheme.spacer())
	corner.add_child(ProfileUi.close_x(ui.close_dialog, 44))
	side.add_child(corner)
	side.move_child(corner, 0)
	var backdrop := Control.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(_on_backdrop_input)
	ProfileUi.overlay(ui, box, minf(view.x - 24.0, 620.0) if short else 520.0, backdrop)


func _view() -> Vector2:
	return SafeArea.size(self) if is_inside_tree() else SafeArea.size()


## The words on top of the page; on a phone held sideways, just above the cards instead, so the hand's
## buttons, the search and the sort stay on the first screen in every language.
func _place_intro() -> void:
	_body.move_child(_intro, _shown_label.get_index() - 1 if AppTheme.short_screen(self) else 0)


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
	if not _selected.has(id) and not GameSession.powerups.owns(id):
		_ask_buy(id)
		return
	if _selected.has(id):
		_selected.erase(id)
	elif _selected.size() >= PowerupLibrary.MAX_SLOTS:
		ui.toast(Lang.t("Your hand holds %d. Drop one first.") % PowerupLibrary.MAX_SLOTS, AppTheme.BLUE)
		return
	else:
		_selected.append(id)
		AppTheme.pop_in(_tray)
	_refresh()
	_hint_unsaved()


## Picks only count once saved: say so after a change.
func _hint_unsaved() -> void:
	if _selected != GameSession.powerups.active_slots():
		_status.text = Lang.t("%d / %d picked - not saved yet") % [_selected.size(), PowerupLibrary.MAX_SLOTS]


func _defaults() -> void:
	_selected = PowerupLibrary.DEFAULT_LOADOUT.duplicate()
	_refresh()


func _deal() -> void:
	_selected = PowerupLibrary.deal(null, GameSession.powerups.unlocked_ids())  # From the cards you own.
	_refresh()


func _save() -> void:
	var problem: String = await GameSession.powerups.save(_selected)
	if problem != "":
		ui.toast(problem, AppTheme.RED)
	else:
		ui.toast("Hand saved!", AppTheme.MINT)
