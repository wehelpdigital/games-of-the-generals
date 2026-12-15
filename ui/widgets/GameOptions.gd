class_name GameOptions
extends VBoxContainer
## The powerup rules for the next game, chosen before every start (Play vs AI, Quick Match,
## Ranked, hosting or joining a room): powerups On or Off and, when on, Select (your own 5, picked
## right here, from cards found by search and rarity) or Random (5 dealt from the cards you own). The
## picker shows every card: the ones you don't own yet are dimmed with their price in credits, and
## tapping one offers to buy it (credits only, never money), after which it can be picked at once.
## The last choice is remembered.
## Joining someone's room shows the host's rules instead (`fixed_mode`). Guests (not logged in,
## Play vs AI) only choose On or Off: on, they're dealt 5 at random, revealed with a spin of the
## reels (PowerupReels) as the match starts. On short, wide screens
## (phones in landscape) the choice sits in a side column with the title and buttons, and the cards
## fill the rest of the width, so everything fits without scrolling the dialog.
##
##     GameOptions.ask(ui, {"title": "Quick Match", "confirm": "Find match"}, func(mode: String) -> void:
##         GameSession.find_match(mode))

const SETTING := "powerup_mode"
## The rarities the picker's rarity button cycles through.
const RARITY_CYCLE := ["any", "common", "rare", "epic", "legendary"]
const SHORT_HEIGHT := 600.0  ## Landscape screens shorter than this (UI px) get the side-by-side layout.
const SIDE_WIDTH := 270.0
const WIDE_TILE := 72.0
const WIDE_TILE_PHONE := 88.0  ## Phones: bigger cards (fewer to a row), so long names stay readable.
const DIALOG_MARGIN := 12.0  ## Around the side-by-side dialog, and its padding.

var ui: UIRoot  ## For toasts; set by ask().

var _mode := PowerupLibrary.MODE_SELECT
var _last_on := PowerupLibrary.MODE_SELECT  # What "On" goes back to.
var _fixed := ""
var _picks: Array[String] = []
var _toggles: Dictionary = {}  # mode button key ("on", "off", "select", "random") -> Button
var _style_row: HBoxContainer
var _detail: VBoxContainer
var _count: Label
var _tiles: Dictionary = {}  # powerup id -> PowerupCard
var _info: Label  # What the last tapped card does.
var _query := ""  # Picker filters, kept while the picker is rebuilt.
var _rarity := "any"
var _picked_only := false
var _sort := "type"
var _rarity_button: Button
var _picked_button: Button
var _sort_button: Button
var _grid: GridContainer
var _no_match: Label
var _side: VBoxContainer  # The side column on short, wide screens (null otherwise).
var _guest := false  # Not logged in: powerups are On (5 at random) or Off, no picking.


## `mode`: the starting choice; `fixed_mode`: the host's rules when joining a room ("" = choose).
func _init(mode := PowerupLibrary.MODE_SELECT, fixed_mode := "") -> void:
	add_theme_constant_override("separation", 8 if _compact() else 10)
	_fixed = fixed_mode
	_guest = fixed_mode == "" and not ApiManager.is_logged_in()
	_mode = fixed_mode if fixed_mode != "" else (mode if mode in PowerupLibrary.MODES else PowerupLibrary.MODE_SELECT)
	if _guest and _mode == PowerupLibrary.MODE_SELECT:
		_mode = PowerupLibrary.MODE_RANDOM
	if _mode != PowerupLibrary.MODE_OFF:
		_last_on = _mode
	if _guest:
		_last_on = PowerupLibrary.MODE_RANDOM
	_picks = GameSession.powerups.active_slots()
	_build()


func mode() -> String:
	return _mode


func picks() -> Array[String]:
	return _picks.duplicate()


## "" when the game can start, otherwise what's missing.
func problem() -> String:
	var need := GameSession.powerups.hand_size()
	if _mode == PowerupLibrary.MODE_SELECT and _picks.size() != need:
		return Lang.t("Pick %d powerups first (%d picked).") % [need, _picks.size()]
	return ""


## Opens the choice as a dialog. `opts`: title, subtitle?, confirm (button text), fixed_mode?,
## extra? (a Control shown above the rules, e.g. a password field) and check? (a Callable
## returning "" or a problem, run before starting). `on_confirm(mode)` runs once the player's
## Select picks are saved.
static func ask(ui: UIRoot, opts: Dictionary, on_confirm: Callable) -> void:
	var card := AppTheme.card()
	var options := GameOptions.new(str(ui.setting(SETTING, PowerupLibrary.MODE_SELECT)), str(opts.get("fixed_mode", "")))
	options.ui = ui
	var side := options.side_column()
	var compact := options._compact()  # Short portrait phones: smaller heading, buttons and gaps.
	AppTheme.set_card_padding(card, compact or UiScale.narrow(ui))
	var box := AppTheme.vbox(10 if compact else 14)
	card.add_child(box)
	# Short, wide screens: title, rules and buttons in the side column, the cards beside them.
	var head_box: VBoxContainer = side if side else box
	var at := 0
	var title := ProfileUi.heading(str(opts.get("title", "New game")), 24 if side or compact else 30)
	head_box.add_child(title)
	head_box.move_child(title, at)
	if str(opts.get("subtitle", "")) != "":
		var subtitle := ProfileUi.wrap(str(opts["subtitle"]), 14 if side else (15 if compact else 17), AppTheme.MUTED)
		head_box.add_child(subtitle)
		at += 1
		head_box.move_child(subtitle, at)
	if opts.get("extra") is Control:
		head_box.add_child(opts["extra"])
		at += 1
		head_box.move_child(opts["extra"], at)
	box.add_child(options)
	var row := AppTheme.hbox(10 if side else 12)
	var cancel := AppTheme.button("Cancel", "Ghost", ui.close_dialog, 46 if side or compact else 54)
	var go := AppTheme.button(str(opts.get("confirm", "Start")), "Primary", Callable(), 46 if side or compact else 54)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel)
	row.add_child(go)
	if side:
		side.add_child(row)
		var style: StyleBox = AppTheme.get_theme().get_stylebox("panel", "CardPanel").duplicate()
		style.set_content_margin_all(DIALOG_MARGIN)
		card.add_theme_stylebox_override("panel", style)
	else:
		box.add_child(row)
	var check: Callable = opts.get("check", Callable())
	go.pressed.connect(func() -> void:
		var issue: String = check.call() if check.is_valid() else ""
		if issue == "":
			issue = options.problem()
		if issue != "":
			ui.toast(issue, AppTheme.BLUE)
			return
		go.disabled = true
		if options.mode() == PowerupLibrary.MODE_SELECT:
			var saved: String = await GameSession.powerups.save(options.picks())
			if saved != "":
				go.disabled = false
				ui.toast(saved, AppTheme.RED)
				return
		if str(opts.get("fixed_mode", "")) == "":
			ui.set_setting(SETTING, options.mode())
		ui.close_dialog()
		on_confirm.call(options.mode()))
	ProfileUi.overlay(ui, card, options._dialog_width() if side else 600.0)


## A small pill naming a game's powerup rules (room and lobby lists).
static func mode_pill(mode: String, size := 13, short := false) -> PanelContainer:
	match mode:
		PowerupLibrary.MODE_OFF:
			return AppTheme.pill("NO POWERUPS", AppTheme.MUTED, Color.WHITE, size)
		PowerupLibrary.MODE_RANDOM:
			return AppTheme.pill("RANDOM 5" if short else "RANDOM POWERUPS", AppTheme.PINK, Color.WHITE, size)
	return AppTheme.pill("PICK 5" if short else "PICK 5 POWERUPS", AppTheme.PURPLE, Color.WHITE, size)


func _build() -> void:
	ProfileUi.clear(self)
	_toggles.clear()
	var column: BoxContainer = self
	if _short():
		var row := AppTheme.hbox(14)
		add_child(row)
		_side = AppTheme.vbox(8)
		_side.custom_minimum_size.x = _side_width()
		row.add_child(_side)
		column = _side
	var head := AppTheme.hbox(8)
	head.add_child(ProfileUi.eyebrow("Powerups", AppTheme.PURPLE))
	head.add_child(AppTheme.spacer())
	if _fixed != "":
		head.add_child(mode_pill(_fixed, 13, ProfileUi.narrow))  # Phones: the short words ("RANDOM 5").
	column.add_child(head)
	if _fixed == "":
		var on_off := AppTheme.hbox(8)
		on_off.add_child(_toggle("on", "On", "Tricks and twists", _set_on.bind(true)))
		on_off.add_child(_toggle("off", "Off", "Classic rules", _set_on.bind(false)))
		column.add_child(on_off)
		if not _guest:  # Guests get 5 at random: nothing to choose.
			_style_row = AppTheme.hbox(8)
			_style_row.add_child(_toggle("select", "Select", "Pick your 5", _set_mode.bind(PowerupLibrary.MODE_SELECT)))
			_style_row.add_child(_toggle("random", "Random", "Get 5 at random", _set_mode.bind(PowerupLibrary.MODE_RANDOM)))
			column.add_child(_style_row)
	_detail = AppTheme.vbox(8)
	if _side:
		# What the last tapped card does sits under the choice; the cards take the rest of the width.
		_info = AppTheme.label("", "", 13)
		_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_side.add_child(_info)
		_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_side.get_parent().add_child(_detail)
	else:
		add_child(_detail)
	_refresh()


## The side column on short, wide screens (where ask() puts the title and buttons), or null.
func side_column() -> VBoxContainer:
	return _side


## Short portrait screens (phones with their browser's toolbars): the one-column dialog slims down.
func _compact() -> bool:
	return UiScale.is_handheld() and not _short() and _view().y < 700.0


## Phones in landscape (whatever their UI height: UiScale gives them the same 600) and other short,
## wide windows.
func _short() -> bool:
	var view := _view()
	return view.x > view.y and (view.y < SHORT_HEIGHT or UiScale.is_phone())


## The width beside the side column, for the filters and the cards.
func _card_room() -> float:
	return _dialog_width() - DIALOG_MARGIN * 2.0 - _side_width() - 14.0 - 8.0


## The side column's width: slimmer on the narrowest landscape phones (16:9).
func _side_width() -> float:
	return SIDE_WIDTH if _view().x >= 640.0 else SIDE_WIDTH - 30.0


## Beside the side column on the narrowest phones the filters take two lines.
func _two_line_filters() -> bool:
	return _side != null and _card_room() < 520.0


## The side-by-side dialog spans the screen's width, less a margin.
func _dialog_width() -> float:
	return minf(_view().x - DIALOG_MARGIN * 2.0, 980.0)


func _toggle(key: String, title: String, sub: String, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 56 if _short() or _compact() else 64
	b.pressed.connect(action)
	var words := AppTheme.vbox(0)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var big := AppTheme.label(title, "", 18 if _short() else 21)
	big.add_theme_font_override("font", AppTheme.heading_font())
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	AppTheme.fit_label(big, 15)  # Wide theme fonts (and phones' bigger text) step down to the button's width.
	words.add_child(big)
	var small := AppTheme.label(sub, "", 12 if _short() else 13)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	AppTheme.fit_label(small, 12)
	words.add_child(small)
	b.add_child(words)
	_toggles[key] = b
	return b


func _style_toggle(key: String, selected: bool, color: Color) -> void:
	var b: Button = _toggles.get(key)
	if b == null:
		return
	var bg := color if selected else Color.WHITE
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var tint := bg.lightened(0.12) if state == "hover" and not selected else bg
		b.add_theme_stylebox_override(state, ProfileUi.candy(tint, selected and state == "pressed"))
	var words: VBoxContainer = b.get_child(0)
	ProfileUi.on_face(b, words, 6, 6, 0.0)  # Above the face's bottom lip, so the second line isn't on it.
	for l: Label in words.get_children():
		l.add_theme_color_override("font_color", Color.WHITE if selected else AppTheme.INK)


func _set_on(on: bool) -> void:
	_mode = _last_on if on else PowerupLibrary.MODE_OFF
	_refresh()


func _set_mode(mode: String) -> void:
	_mode = mode
	_last_on = mode
	_refresh()


func _refresh() -> void:
	var on := _mode != PowerupLibrary.MODE_OFF
	_style_toggle("on", on, AppTheme.MINT)
	_style_toggle("off", not on, AppTheme.INK)
	_style_toggle("select", _mode == PowerupLibrary.MODE_SELECT, AppTheme.PURPLE)
	_style_toggle("random", _mode == PowerupLibrary.MODE_RANDOM, AppTheme.PINK)
	if _style_row:
		_style_row.visible = on
	ProfileUi.clear(_detail)
	_tiles.clear()
	_count = null
	if _side:
		_info.text = Lang.t("Tap cards to build your hand of %d.") % PowerupLibrary.MAX_SLOTS
		_info.visible = _mode == PowerupLibrary.MODE_SELECT
	else:
		_info = null
	match _mode:
		PowerupLibrary.MODE_OFF:
			_detail.add_child(ProfileUi.wrap("Classic rules: no powerups for either side. Pure ranks and nerve.", 16, AppTheme.MUTED))
		PowerupLibrary.MODE_RANDOM:
			_detail.add_child(_random_row())
			var dealt := Lang.t("You'll be dealt %d cards at random from the %d powerups you own when the game starts. Your opponent gets their own.") % [PowerupLibrary.MAX_SLOTS, GameSession.powerups.owned_count()]
			if _guest:
				dealt = Lang.t("You'll be dealt %d cards at random from all %d powerups, with a spin of the reels as the game starts. Log in to pick your own.") % [PowerupLibrary.MAX_SLOTS, PowerupLibrary.ids().size()]
			_detail.add_child(ProfileUi.wrap(dealt, 16, AppTheme.MUTED))
		_:
			_detail.add_child(_picker())


## Random: five card backs dealt onto the table (the real hand is dealt when the game starts).
func _random_row() -> HBoxContainer:
	var row := AppTheme.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var width := 52.0 if _narrow() else 64.0
	if _side != null:  # Beside the side column: as wide as the room there allows (16:9 phones).
		width = clampf(floorf((_card_room() - 8.0 * (PowerupLibrary.MAX_SLOTS - 1)) / PowerupLibrary.MAX_SLOTS), 44.0, width)
	for i in PowerupLibrary.MAX_SLOTS:
		var back := PowerupCard.new("", width, true)
		back.interactive = false
		back.hover_lift = false
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(back)
		_deal_in(back, i)
	return row


func _deal_in(card: Control, i: int) -> void:
	card.modulate.a = 0.0
	await card.ready
	var t := card.create_tween().set_parallel()
	t.tween_property(card, "modulate:a", 1.0, 0.18).set_delay(0.08 * i)
	t.tween_property(card, "position:y", card.position.y, 0.26).from(card.position.y - 26.0).set_delay(0.08 * i) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Select: every card in the game; tap to put it in (or take it out of) your hand of 5.
func _picker() -> VBoxContainer:
	var box := AppTheme.vbox(8)
	box.add_child(_filters())
	var columns := 4 if _narrow() else 6
	var width := 66.0 if _narrow() else 80.0
	if _side:
		# Beside the side column: as many columns as the width holds.
		width = WIDE_TILE_PHONE if UiScale.is_phone() else WIDE_TILE
		columns = maxi(3, floori((_card_room() + 6.0) / (width + 6.0)))
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_grid = grid
	for id in PowerupLibrary.ids():
		var card := PowerupCard.new(id, width)
		card.lift_direction = Vector2.ZERO  # Picked cards glow in place (the scroll would clip a lift).
		card.tooltip_text = "%s\n%s" % [PowerupLibrary.display_name(id), Lang.t(str(PowerupLibrary.info(id).get("desc", "")))]
		card.pressed.connect(func(c: PowerupCard) -> void: _toggle_pick(c.id))
		_tiles[id] = card
		grid.add_child(card)
	var row_height := width * PowerupCard.ASPECT + 10.0
	var holder := AppTheme.vbox(0)
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_child(grid)
	_no_match = AppTheme.label("No card matches.", "MutedLabel", 15)
	_no_match.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(_no_match)
	var scroll: ScrollContainer
	if _side:
		# The rest of the screen's height, under the filters.
		scroll = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var filters := 40.0 + (46.0 if _two_line_filters() else 0.0)
		scroll.custom_minimum_size.y = maxf(row_height, _view().y - DIALOG_MARGIN * 4.0 - filters - 8.0 - 16.0)
		scroll.add_child(holder)
	else:
		# The dialog's scrolling middle: two and a bit rows where there's room, fewer on short
		# screens (AppTheme.centered sizes it), so the title and Start stay on screen.
		scroll = AppTheme.dialog_body(holder, row_height, row_height * 2.4)
	box.add_child(scroll)
	if not _side:
		_info = AppTheme.label(Lang.t("Tap cards to build your hand of %d.") % PowerupLibrary.MAX_SLOTS, "", 14)
		_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info.custom_minimum_size.y = 0 if _compact() else 40
		box.add_child(_info)
	_paint_tiles()
	_filter_tiles()
	_order_tiles()
	return box


## Search and the picked count, a rarity button that cycles, a Picked toggle and a sort button: one
## row, or two on phones.
func _filters() -> VBoxContainer:
	var box := AppTheme.vbox(6)
	var line := AppTheme.hbox(6)
	box.add_child(line)
	var buttons := AppTheme.hbox(6)
	var search := AppTheme.field("Search cards")
	search.custom_minimum_size = Vector2(90 if _side else 120, 40)
	search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text = _query
	search.text_changed.connect(func(text: String) -> void:
		_query = text
		_filter_tiles())
	line.add_child(search)
	_rarity_button = ProfileUi.small_button("", "Ghost", _cycle_rarity, 40)
	buttons.add_child(_rarity_button)
	_picked_button = ProfileUi.small_button("Picked", "Ghost", _toggle_picked_only, 40)
	_sort_button = ProfileUi.small_button(PowerupLibrary.SORT_LABELS[_sort], "Ghost", _cycle_sort, 40)
	buttons.add_child(_sort_button)
	if _narrow() or _two_line_filters():
		line.add_child(_picked_button)
		box.add_child(buttons)
	else:
		buttons.add_child(_picked_button)
		line.add_child(buttons)
	_count = AppTheme.label("", "", 18)
	_count.add_theme_font_override("font", AppTheme.heading_font())
	_count.custom_minimum_size.x = 48
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(_count)
	return box


## By type, A to Z, by rarity: the tiles follow.
func _cycle_sort() -> void:
	_sort = PowerupLibrary.SORTS[(PowerupLibrary.SORTS.find(_sort) + 1) % PowerupLibrary.SORTS.size()]
	_sort_button.text = PowerupLibrary.SORT_LABELS[_sort]
	_order_tiles()


func _order_tiles() -> void:
	if _grid == null:
		return
	var order: Array = PowerupLibrary.sorted(_tiles.keys(), _sort)
	for i in order.size():
		_grid.move_child(_tiles[order[i]], i)


## Show only the cards in your hand (or everything again).
func _toggle_picked_only() -> void:
	_picked_only = not _picked_only
	_filter_tiles()


func _cycle_rarity() -> void:
	_rarity = RARITY_CYCLE[(RARITY_CYCLE.find(_rarity) + 1) % RARITY_CYCLE.size()]
	_filter_tiles()


func _filter_tiles() -> void:
	var shown := 0
	for id: String in _tiles:
		var rarity_ok := _rarity == "any" or PowerupLibrary.rarity(id) == _rarity
		var card: PowerupCard = _tiles[id]
		card.visible = (_picks.has(id) or not _picked_only) and rarity_ok and PowerupLibrary.matches(id, _query)
		shown += 1 if card.visible else 0
	if _no_match:
		_no_match.visible = shown == 0
	if _rarity_button:
		_rarity_button.text = "Any rarity" if _rarity == "any" else PowerupLibrary.RARITY_LABELS[_rarity]
	if _picked_button:
		_picked_button.theme_type_variation = "AccentButton" if _picked_only else "GhostButton"


func _narrow() -> bool:
	return _view().x < 560.0


## The screen size (the options are built before they join the tree).
func _view() -> Vector2:
	return SafeArea.size()


func _toggle_pick(id: String) -> void:
	if _info:
		_info.text = "%s: %s" % [PowerupLibrary.display_name(id), Lang.t(str(PowerupLibrary.info(id).get("desc", "")))]
	if not GameSession.powerups.owns(id):
		_offer_buy(id)
		return
	if _picks.has(id):
		_picks.erase(id)
	elif _picks.size() >= GameSession.powerups.hand_size():
		if ui:
			ui.toast(Lang.t("Your hand holds %d. Tap a picked card to drop it first.") % GameSession.powerups.hand_size(), AppTheme.BLUE)
		return
	else:
		_picks.append(id)
	_paint_tiles()
	if _picked_only:
		_filter_tiles()


## A card you don't own: its price, and Buy (credits); once bought it's picked straight away.
func _offer_buy(id: String) -> void:
	if ui == null:
		return
	if not ApiManager.is_logged_in():
		ui.toast("Log in to buy powerups.", AppTheme.BLUE)
		return
	var price := PowerupLibrary.price(id)
	if int(ApiManager.user.get("credits", 0)) < price:
		ui.toast(Lang.t("%s costs %s %s. Win games and missions for more credits.") % [PowerupLibrary.display_name(id), EconomyUi.COIN, ProfileUi.grouped(price)], AppTheme.BLUE)
		return
	if _info:
		_info.text = Lang.t("%s: %s credits. Tap Buy to unlock it.") % [PowerupLibrary.display_name(id), ProfileUi.grouped(price)]
	_show_buy(id, price)


## The Buy button under the cards (beside the card's words): pressed, the card is yours and picked.
func _show_buy(id: String, price: int) -> void:
	var holder: Control = _info.get_parent() if _info else _detail
	var old := holder.get_node_or_null("BuyCard")
	if old:
		old.queue_free()
	var buy := AppTheme.button("Buy", "Primary", Callable(), 40)
	buy.name = "BuyCard"
	buy.add_theme_font_size_override("font_size", 16)
	buy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	EconomyUi.coin_button_text(buy, Lang.t("Buy %s  %s %s") % [PowerupLibrary.display_name(id), EconomyUi.COIN, ProfileUi.grouped(price)])
	buy.pressed.connect(func() -> void:
		buy.disabled = true
		var res: Dictionary = await GameSession.powerups.buy(id)
		if not is_instance_valid(buy):
			return
		buy.queue_free()
		if res.ok:
			if ui:
				ui.toast(Lang.t("%s is yours!") % PowerupLibrary.display_name(id), AppTheme.MINT)
			if _picks.size() < GameSession.powerups.hand_size() and not _picks.has(id):
				_picks.append(id)
			_paint_tiles()
		elif ui:
			ui.toast(str(res.error), AppTheme.RED))
	holder.add_child(buy)
	if _info:
		holder.move_child(buy, _info.get_index() + 1)


func _paint_tiles() -> void:
	var full := _picks.size() >= GameSession.powerups.hand_size()
	for id: String in _tiles:
		var card: PowerupCard = _tiles[id]
		var picked := _picks.has(id)
		var owned := GameSession.powerups.owns(id)
		card.selected = picked
		if card.locked != not owned:
			card.set_locked(not owned, PowerupLibrary.price(id))
		card.modulate = Color.WHITE if picked or not full or not owned else Color(1, 1, 1, 0.55)
	if _count:
		var need := GameSession.powerups.hand_size()
		_count.text = "%d / %d" % [_picks.size(), need]
		_count.add_theme_color_override("font_color", AppTheme.MINT if _picks.size() == need else AppTheme.PINK)
