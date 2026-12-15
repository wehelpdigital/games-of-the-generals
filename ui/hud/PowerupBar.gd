extends VBoxContainer
## In-match powerups (HUD "left" slot) as a hand of trading cards (hidden when the game has powerups
## off). Tap a card to raise it and see it big, then tap it again (or Play) to use it, or to pick
## its target on the board. Played cards slam, then grey out face down; the opponent's cards flip
## up big for a moment.
##
## Landscape: a cascade of cards down the left column (a two-column grid of small cards on short
## screens, with the Effects button in the grid's last cell). Portrait: a row of small cards under
## the board, above the action buttons. What you learned and what they did shows away from the board
## (under the turn banner in portrait, bottom right in landscape), and the effects in play fold into
## an "Effects" tray.

enum Mode { COLUMN, GRID, ROW }

const RESULT_SECONDS := 5.0
const OPPONENT_CARD_SECONDS := 1.3
const COLUMN_LETTERS := "ABCDEFGHI"
const COLUMN_CARD_WIDTH := 150.0
const BANNER_WIDTH := 236.0
const VIEW_TOOLS_ROOM := 70.0  ## Landscape: the view buttons in the bottom-left corner, under the hand.

var _hud: Screen
var _fx: RulesFX
var _mode := Mode.COLUMN
var _header: HBoxContainer
var _title: PanelContainer
var _effects_button: Button
var _hand: Control
var _cards: Dictionary = {}  # id -> PowerupCard, in slot order
var _raised: PowerupCard
var _shown: PowerupCard  # The card the big view shows (raised, or hovered on desktop).
var _playing := ""  # The card whose slam is still running (its flip waits).
var _prompt: PanelContainer
var _prompt_card: PowerupCard
var _prompt_label: Label
var _pending_id := ""
var _chip_count := 0
var _hand_top := -1.0  # Where the hand started when it was last laid out.
var _effects_cell := Rect2()  # Short screens: the grid cell the Effects button takes.
# The overlay over the whole HUD, outside this column: banners, the inspected card (with a dimmer
# that closes it), the effects tray and the opponent's played card.
var _layer: Control
var _dimmer: ColorRect
var _inspect: VBoxContainer
var _inspect_card: PowerupCard
var _inspect_note: PanelContainer
var _inspect_buttons: HBoxContainer
var _play: Button
var _banners: VBoxContainer
var _tray: PanelContainer
var _chips: VBoxContainer
var _chip_scroll: ScrollContainer  # Holds the chips; scrolls when they're taller than the screen allows.
var _rule: Label  # The full rule of the chip last tapped or hovered.
var _stage: Control


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header = AppTheme.hbox(8)
	add_child(_header)
	_title = AppTheme.pill("POWERUPS", AppTheme.PURPLE, Color.WHITE, 14)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header.add_child(_title)
	_header.add_child(AppTheme.spacer())
	_effects_button = AppTheme.button("Effects", "Ghost", _toggle_tray, 36)
	_effects_button.add_theme_font_size_override("font_size", 15)
	_header.add_child(_effects_button)
	_hand = Control.new()
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.item_rect_changed.connect(_on_hand_moved)
	add_child(_hand)

	_prompt = AppTheme.card("Row")
	var prompt_row := AppTheme.hbox(10)
	_prompt.add_child(prompt_row)
	_prompt_card = _still_card("", 54)
	_prompt_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prompt_row.add_child(_prompt_card)
	var prompt_box := AppTheme.vbox(6)
	prompt_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_row.add_child(prompt_box)
	_prompt_label = AppTheme.label("", "", 16)
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_label.custom_minimum_size.x = 110
	prompt_box.add_child(_prompt_label)
	var cancel := AppTheme.button("Cancel", "Ghost", _cancel_targeting, 38)
	cancel.add_theme_font_size_override("font_size", 16)
	prompt_box.add_child(cancel)
	_prompt.visible = false
	add_child(_prompt)

	_build_overlay()
	visible = false
	GameSession.rules_changed.connect(_refresh)
	GameSession.turn_changed.connect(_refresh)
	GameSession.match_loaded.connect(func(_view: Dictionary) -> void: _refresh())
	GameSession.powerup_result.connect(_on_result)
	GameSession.powerup_used.connect(_on_used)
	get_viewport().size_changed.connect(_layout)
	_layout()


func setup(hud: Screen) -> void:
	_hud = hud
	hud.add_child.call_deferred(_layer)  # Last, so it draws over the other HUD widgets.
	_attach_fx.call_deferred()  # The 3D game is handed to the UI after the HUD is built.
	_layout.call_deferred()


func _attach_fx() -> void:
	if _fx != null or _hud == null or _hud.ui == null or _hud.ui.game == null:
		return
	_fx = _hud.ui.game.rules_fx()
	_fx.target_picked.connect(_on_target_picked)
	_fx.targeting_changed.connect(_on_targeting_changed)


func _build_overlay() -> void:
	_layer = Control.new()
	_layer.name = "PowerupOverlay"
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.visible = false
	_dimmer = ColorRect.new()
	_dimmer.color = Color(AppTheme.INK, 0.3)
	_dimmer.visible = false
	_dimmer.gui_input.connect(_on_dimmer_input)
	_layer.add_child(_dimmer)
	_banners = AppTheme.vbox(6)
	_layer.add_child(_banners)

	_tray = AppTheme.card("Row")
	_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tray_box := AppTheme.vbox(8)
	_tray.add_child(tray_box)
	_chip_scroll = ScrollContainer.new()
	_chip_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tray_box.add_child(_chip_scroll)
	_chips = AppTheme.vbox(5)
	_chip_scroll.add_child(_chips)
	_rule = AppTheme.label("Tap an effect to read its card.", "MutedLabel", 14)
	_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tray_box.add_child(_rule)
	_tray.visible = false
	_layer.add_child(_tray)

	_inspect = AppTheme.vbox(8)
	_inspect.visible = false
	_inspect_card = _still_card("", 220)
	_inspect_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_inspect.add_child(_inspect_card)
	_inspect_note = AppTheme.pill("", AppTheme.INK, Color.WHITE, 15)
	_inspect_note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_inspect.add_child(_inspect_note)
	_inspect_buttons = AppTheme.hbox(8)
	_play = AppTheme.button("Play it!", "Primary", _play_raised, 50)
	_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play.add_theme_font_size_override("font_size", 20)
	_inspect_buttons.add_child(_play)
	var close := AppTheme.button("Close", "Ghost", _lower, 50)
	close.add_theme_font_size_override("font_size", 18)
	_inspect_buttons.add_child(close)
	_inspect.add_child(_inspect_buttons)
	_layer.add_child(_inspect)

	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_stage)


## A card that only shows (no hover, no taps).
func _still_card(id: String, width: float) -> PowerupCard:
	var card := PowerupCard.new(id, width)
	card.interactive = false
	card.hover_lift = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card


# --- Layout --------------------------------------------------------------------------------------

func _layout() -> void:
	var screen := SafeArea.size(self)
	if screen.x < screen.y:
		_mode = Mode.ROW
	elif screen.y < 560.0 or screen.x / screen.y < 1.5:
		_mode = Mode.GRID  # Short, or squarish (the board then reaches further left): small cards.
	else:
		_mode = Mode.COLUMN
	_title.visible = _mode == Mode.COLUMN  # Short screens give the title's height to the cards.
	var effects_home: Control = _hand if _mode == Mode.GRID else _header
	if _effects_button.get_parent() != effects_home:
		_effects_button.reparent(effects_home, false)
		_effects_button.custom_minimum_size.x = 0.0
		_style_effects_button(_mode == Mode.GRID)
	_header.visible = _header_needed()
	_place_cards()
	_refresh()
	_place_overlay.call_deferred()


## Lays the hand out for the mode: a cascade (each card shows its name and the top of its art, the
## last one whole), a grid, or a row.
func _place_cards() -> void:
	var cards: Array = _cards.values()
	var n := maxi(cards.size(), 1)
	var screen := SafeArea.size(self)
	# Where the hand starts (the column sits under the top bar, with the header above the cards).
	var top := _hand.get_global_rect().position.y if _hand.is_inside_tree() and _hand.get_global_rect().position.y > 0.0 else 130.0
	_hand_top = top
	match _mode:
		Mode.ROW:
			var gap := 8.0
			var w := floorf(clampf((minf(screen.x, 600.0) - 24.0 - gap * (n - 1)) / n, 52.0, 104.0))
			for i in cards.size():
				_put(cards[i], w, Vector2(i * (w + gap), 0), Vector2.UP)
			_hand.custom_minimum_size = Vector2(n * w + (n - 1) * gap, roundf(w * PowerupCard.ASPECT))
			_prompt.custom_minimum_size.x = _hand.custom_minimum_size.x
		Mode.GRID:
			# Two columns, as tall as the screen allows down to the view buttons; the Effects button
			# takes the cell after the last card.
			var gap := 6.0
			var rows := ceili((n + 1) / 2.0)
			var w := floorf(clampf((screen.y - top - VIEW_TOOLS_ROOM - gap * (rows - 1)) / rows / PowerupCard.ASPECT, 44.0, 80.0))
			var h := roundf(w * PowerupCard.ASPECT)
			for i in cards.size():
				_put(cards[i], w, Vector2((i % 2) * (w + gap), (i / 2) * (h + gap)), Vector2.UP)
			_effects_cell = Rect2((n % 2) * (w + gap), (n / 2) * (h + gap), w, h)
			_place_effects_button()
			_hand.custom_minimum_size = Vector2(w * 2.0 + gap, rows * h + (rows - 1) * gap)
			_prompt.custom_minimum_size.x = 200.0
		Mode.COLUMN:
			var w := floorf(clampf(screen.x * 0.118, 112.0, COLUMN_CARD_WIDTH))  # Narrower where the board fills the width (tablets).
			var h := roundf(w * PowerupCard.ASPECT)
			# Room down to the view buttons in the bottom-left corner.
			var room := screen.y - top - VIEW_TOOLS_ROOM
			var step := clampf((room - h) / maxf(n - 1, 1), 44.0, h + 8.0)
			for i in cards.size():
				_put(cards[i], w, Vector2(0, i * step), Vector2.RIGHT)
			_hand.custom_minimum_size = Vector2(w + 20.0, h + step * (n - 1))
			_prompt.custom_minimum_size.x = 200.0


## The HUD moved the column (rotation, header shown or hidden): the room for the cards changed.
func _on_hand_moved() -> void:
	if _hand.is_inside_tree() and absf(_hand.get_global_rect().position.y - _hand_top) > 0.5 and _mode != Mode.ROW:
		_place_cards.call_deferred()


func _put(card: PowerupCard, width: float, at: Vector2, lift: Vector2) -> void:
	card.lift_direction = lift
	card.stack_selected = true
	card.set_card_width(width)
	card.position = at


func _place_overlay() -> void:
	if not _layer.is_inside_tree():
		return
	var screen := _layer.size
	if _mode == Mode.ROW:
		_banners.custom_minimum_size.x = minf(screen.x - 24.0, 400.0)
		_banners.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, _top_reserved() + 8.0)
		_banners.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_banners.grow_vertical = Control.GROW_DIRECTION_END
	else:
		# Bottom right, above the chat buttons and under the action column; older banners give way
		# when they don't fit.
		_banners.custom_minimum_size.x = BANNER_WIDTH if _mode == Mode.COLUMN else clampf(screen.x * 0.33, 210.0, BANNER_WIDTH)
		var room := screen.y - 84.0 - (_right_reserved() + 10.0)
		while _banners.get_child_count() > 1 and _banners.get_combined_minimum_size().y > room:
			var oldest := _banners.get_child(_banners.get_child_count() - 1)
			_banners.remove_child(oldest)
			oldest.queue_free()
		_banners.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
		_banners.offset_bottom = -84.0
		_banners.offset_top = _banners.offset_bottom - _banners.get_combined_minimum_size().y
		_banners.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_banners.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if _inspect.visible:
		_place_inspect()
	if _tray.visible:
		_place_tray()


func _top_reserved() -> float:
	return _hud.top_reserved() if _hud and _hud.has_method("top_reserved") else 120.0


func _right_reserved() -> float:
	return _hud.right_reserved() if _hud and _hud.has_method("right_reserved") else 240.0


## The inspected card: above the hand in portrait (as big as the room allows), beside the column
## in landscape, next to the card it shows.
func _place_inspect() -> void:
	var screen := _layer.size
	var hand := _hand.get_global_rect()
	var extras := (58.0 if _inspect_buttons.visible else 0.0) + (40.0 if _inspect_note.visible else 0.0)
	if _mode == Mode.ROW:
		var room := hand.position.y - 14.0 - (_top_reserved() + 6.0) - extras
		_inspect_card.set_card_width(floorf(clampf(minf(screen.x * 0.64, room / PowerupCard.ASPECT), 140.0, 290.0)))
	else:
		var room := screen.y - 90.0 - extras
		_inspect_card.set_card_width(floorf(clampf(room / PowerupCard.ASPECT, 150.0, 250.0)))
	_inspect.custom_minimum_size.x = maxf(_inspect_card.custom_minimum_size.x, 230.0 if _inspect_buttons.visible else 0.0)
	var size := _inspect.get_combined_minimum_size()
	_inspect.size = size
	if _mode == Mode.ROW:
		_inspect.position = Vector2(floorf((screen.x - size.x) / 2.0), maxf(hand.position.y - 14.0 - size.y, 8.0))
		_dimmer.position = Vector2.ZERO
		_dimmer.size = Vector2(screen.x, maxf(hand.position.y - 6.0, 0.0))
	else:
		var anchor := _shown.get_global_rect() if _shown and is_instance_valid(_shown) else hand
		var y := clampf(anchor.position.y - 20.0, 64.0, maxf(screen.y - size.y - 12.0, 64.0))
		_inspect.position = Vector2(hand.end.x + 24.0, floorf(y))
		_dimmer.position = Vector2(hand.end.x + 6.0, 0)
		_dimmer.size = Vector2(maxf(screen.x - hand.end.x - 6.0, 0.0), screen.y)


func _place_tray() -> void:
	var screen := _layer.size
	_rule.custom_minimum_size.x = clampf(screen.x - 64.0, 180.0, 300.0)
	_rule.size = Vector2(_rule.custom_minimum_size.x, 0.0)  # Wraps the rule at its width before it's measured (else word by word)...
	_rule.update_minimum_size()  # ...and drops the height cached from the narrow width.
	var chips := _chips.get_combined_minimum_size()
	var rest := _tray.get_combined_minimum_size().y - _chip_scroll.get_combined_minimum_size().y  # The rule and the padding.
	# Portrait: up to half the screen, above the Effects button. Landscape: beside it, as tall as fits.
	var tall := screen.y * 0.5 if _mode == Mode.ROW else screen.y - 16.0 - rest
	_chip_scroll.custom_minimum_size = Vector2(maxf(chips.x, _rule.custom_minimum_size.x), minf(chips.y, maxf(tall, 120.0)))
	var b := _effects_button.get_global_rect()
	var size := _tray.get_combined_minimum_size()
	_tray.size = size
	if _mode == Mode.ROW:
		_tray.position = Vector2(clampf(b.end.x - size.x, 12.0, screen.x - size.x - 12.0), maxf(b.position.y - 8.0 - size.y, 8.0))
	else:
		_tray.position = Vector2(b.end.x + 10.0, clampf(b.position.y, 8.0, maxf(screen.y - size.y - 8.0, 8.0)))


# --- The hand ------------------------------------------------------------------------------------

func _refresh() -> void:
	_attach_fx()
	var slots := GameSession.powerup_slots()
	visible = GameSession.has_match() and GameSession.status() == "active" and not slots.is_empty()
	_layer.visible = visible
	if not visible:
		if _fx and _fx.is_targeting():
			_fx.cancel_targeting()
		_lower()
		return
	var ids: Array = slots.map(func(s: Dictionary) -> String: return str(s.get("id", "")))
	var fresh := ids != _cards.keys()
	if fresh:
		_lower()
		for card: PowerupCard in _cards.values():
			card.queue_free()
		_cards.clear()
		for id: String in ids:
			var card := PowerupCard.new(id, 80, true)  # Dealt face down; turned up one by one below.
			card.pressed.connect(_on_card_pressed)
			card.mouse_entered.connect(_preview.bind(card, true))
			card.mouse_exited.connect(_preview.bind(card, false))
			_cards[id] = card
			_hand.add_child(card)
		_place_cards()
	for i in slots.size():
		var id := str(slots[i].get("id", ""))
		var card: PowerupCard = _cards[id]
		var used: bool = slots[i].get("used", false)
		_badge(card, slots[i])
		if fresh:
			card.used = used
			if not used:
				_turn_up_later(card, 0.25 + 0.14 * i)
			continue
		if id == _playing or card.used == used:
			continue
		card.used = used
		card.flip(used, 0.45)  # Spent cards lie face down; Recall turns one back up.
		if used and card == _raised:
			_lower()
	if _raised and _inspect.visible:
		_show_inspect(_raised, true)  # Turns change what may be played.
	_refresh_chips()


## A ribbon on a card in the hand: only for this turn (Quick Draw), padlocked, or stopped by an Embargo.
func _badge(card: PowerupCard, slot: Dictionary) -> void:
	var theirs: Array = GameSession.effects().get("opponent", [])
	var me := GameSession.my_side()
	var locked := theirs.any(func(e: Variant) -> bool:
		return e is Dictionary and e.get("type") == "padlock" and str(e.get("side")) == me and str(e.get("card")) == card.id)
	var embargoed: bool = card.id in PowerupLibrary.GAINERS and theirs.any(func(e: Variant) -> bool:
		return e is Dictionary and e.get("type") == "embargo" and str(e.get("side")) == me)
	if slot.get("used", false):
		card.set_badge("")
	elif slot.get("fleeting", false):
		card.set_badge("THIS TURN", AppTheme.GOLD.darkened(0.25))
	elif locked:
		card.set_badge("LOCKED", AppTheme.RED)
	elif embargoed:
		card.set_badge("EMBARGO", AppTheme.RED)
	else:
		card.set_badge("")


## The opening deal: each card turns face up in turn.
func _turn_up_later(card: PowerupCard, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if is_instance_valid(card) and not card.used:
		card.flip(false, 0.34)


func _on_card_pressed(card: PowerupCard) -> void:
	if _fx and _fx.is_targeting():
		_cancel_targeting()
	if card == _raised:
		_activate(card.id)
	else:
		_raise(card)


func _raise(card: PowerupCard) -> void:
	if _raised and _raised != card and is_instance_valid(_raised):
		_raised.selected = false
	_raised = card
	card.selected = true
	_tray.visible = false
	_show_inspect(card, true)


func _lower() -> void:
	if _raised and is_instance_valid(_raised):
		_raised.selected = false
	_raised = null
	_inspect.visible = false
	_dimmer.visible = false


## Desktop: hovering a card shows it big until a card is raised.
func _preview(card: PowerupCard, inside: bool) -> void:
	if _raised != null or UiScale.is_handheld() or DisplayServer.is_touchscreen_available():
		return
	if inside:
		_show_inspect(card, false)
	else:
		_inspect.visible = false


## Shows `card` big; `chosen` adds Play / Close (and why it can't be played right now).
func _show_inspect(card: PowerupCard, chosen: bool) -> void:
	if not _layer.is_inside_tree():
		return
	_shown = card
	_inspect_card.set_id(card.id)
	_inspect_card.used = card.used
	var problem := GameSession.powerup_problem(card.id)
	_inspect_buttons.visible = chosen
	_inspect_note.visible = chosen and problem != ""
	AppTheme.set_pill(_inspect_note, problem, AppTheme.INK)
	_play.disabled = problem != ""
	_play.text = "Pick a target" if not PowerupLibrary.picks(card.id).is_empty() else "Play it!"
	_dimmer.visible = chosen
	var was_visible := _inspect.visible
	_inspect.visible = true
	_place_inspect()
	if not was_visible:
		AppTheme.pop_in(_inspect)


func _on_dimmer_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_lower()
		_dimmer.accept_event()


func _play_raised() -> void:
	if _raised:
		_activate(_raised.id)


func _activate(id: String) -> void:
	var problem := GameSession.powerup_problem(id)
	if problem != "":
		_toast(problem, AppTheme.BLUE)
		return
	if _fx and _fx.is_targeting():
		_fx.cancel_targeting()
	_inspect.visible = false
	_dimmer.visible = false
	_tray.visible = false
	if PowerupLibrary.picks(id).is_empty():
		_use(id, {})
		return
	_pending_id = id
	_prompt_card.set_id(id)
	_attach_fx()
	if _fx:
		_fx.begin_targeting(id)


func _use(id: String, target: Dictionary) -> void:
	var card: PowerupCard = _cards.get(id)
	_playing = id
	var res: Dictionary = await GameSession.use_powerup(id, target)
	if not res.get("ok", false):
		_playing = ""
		_toast(str(res.get("error", "That didn't work.")), AppTheme.RED)
		return
	if card and is_instance_valid(card):
		await card.slam()
	_playing = ""
	_lower()
	_refresh()


func _on_target_picked(target: Dictionary) -> void:
	var id := _pending_id
	_pending_id = ""
	if id != "":
		_use(id, target)


func _on_targeting_changed(prompt: String) -> void:
	var targeting := prompt != ""
	_prompt.visible = targeting
	_prompt_label.text = prompt
	_hand.visible = not targeting
	_header.visible = _header_needed()
	if not targeting and _playing == "":
		_lower()


## Android's back button in a match: stops picking a target, else puts down the raised card or
## closes the effects tray. Returns false when nothing was open.
func go_back() -> bool:
	if _prompt.visible:
		_cancel_targeting()
		return true
	if _raised != null or _inspect.visible:
		_lower()
		return true
	if _tray.visible:
		_tray.visible = false
		return true
	return false


func _cancel_targeting() -> void:
	_pending_id = ""
	if _fx:
		_fx.cancel_targeting()


# --- What you learned, what they did ------------------------------------------------------------

func _on_result(result: Dictionary) -> void:
	var id := str(result.get("id", ""))
	var p: Dictionary = result.get("private", {}) if result.get("private") is Dictionary else {}
	if p.get("countered", false):
		_banner(id, "Countered!", Lang.t("Their Counterspell made your %s fizzle.%s") % [PowerupLibrary.display_name(id),
			Lang.t(" Insurance put it back in your hand.") if p.get("insured", false) else ""], false)
		return
	if p.get("trojan", false):
		_banner(id, "Trojan Horse!", Lang.t("That card was their Trojan: no effect, and %d s off your clock.") % PowerupLibrary.TROJAN_SECONDS, false)
		return
	if p.get("backfired") is Dictionary:
		var turned: Dictionary = p["backfired"]
		_banner(id, "Backfire!", Lang.t("Their Backfire fizzled your %s.") % PowerupLibrary.display_name(id) if turned.get("fizzled", false)
			else Lang.t("Their Backfire turned your %s around: it worked for them instead.") % PowerupLibrary.display_name(id), false)
		return
	if p.get("deflected", false):
		_banner(id, "Deflected!", Lang.t("Their Deflector caught your %s, and a copy went to their hand.") % PowerupLibrary.display_name(id), false)
		return
	var text := Lang.t(_result_text(id, p))  # Some come back in English: a sentence of their own.
	if p.get("mimicked") is Dictionary:
		text += Lang.t(" Their Mimicry made it work for them too.")
	if result.get("intercepted", false):
		text += Lang.t(" Their Intercept copied it into their hand.")
	if result.get("toll", false):
		text += Lang.t(" Their Toll Booth: it used up your turn.")
	_banner(id, PowerupLibrary.display_name(id), text.strip_edges(), true)


## What your own card did, for its result banner.
func _result_text(id: String, p: Dictionary) -> String:
	var text := ""
	match id:
		"spy_card", "intel_leak", "interrogation":
			text = Lang.t("That piece is a %s!") % Ranks.display_name(str(p.get("rank", "")))
		"insight":
			text = Lang.t("%d enemy officers still standing.") % int(p.get("officers", 0))
		"recon_drone":
			text = "It IS their Flag!" if p.get("is_flag", false) else "Not the Flag."
		"scout_report":
			var names: Array = []
			for entry: Variant in p.get("pieces", []):
				if entry is Dictionary:
					names.append(PowerupLibrary.GROUP_NAMES.get(str(entry.get("group")), "?"))
			text = Lang.t("Scouted: %s.") % ", ".join(names)
		"flag_hunter":
			text = Lang.t("Their Flag stands in column %s.") % _column(int(p.get("x", 0)))
		"sonar_ping":
			var count := int(p.get("count", 0))
			text = Lang.t("1 enemy piece is on your half.") if count == 1 else Lang.t("%d enemy pieces are on your half.") % count
		"spy_alarm":
			text = "A Spy stands right next to your pieces!" if p.get("alarm", false) else "No Spy next to your pieces."
		"radar_sweep":
			text = "A General is in that area!" if p.get("found", false) else "No General in that area."
		"code_breaker":
			var cards: Array = []
			for card: Variant in p.get("cards", []):
				cards.append(PowerupLibrary.display_name(str(card)))
			text = (Lang.t("Their hand: %s.") % ", ".join(cards)) if not cards.is_empty() else Lang.t("Their hand is empty.")
		"fortify":
			text = Lang.t("Shield up for %d turns. They can't see it.") % int(p.get("turns", PowerupLibrary.FORTIFY_TURNS))
		"decoy":
			text = Lang.t("Their intel will say it's a %s.") % Ranks.display_name(str(p.get("fake_rank", "")))
		"mine_field":
			text = Lang.t("Mine buried for %d turns.") % int(p.get("turns", PowerupLibrary.MINE_TURNS))
		"quicksand":
			text = Lang.t("Quicksand hidden for %d turns.") % int(p.get("turns", PowerupLibrary.QUICKSAND_TURNS))
		"roadblock":
			text = Lang.t("Roadblock up for %d of their turns.") % int(p.get("turns", PowerupLibrary.ROADBLOCK_TURNS))
		"trench":
			text = Lang.t("Dug in for %d turns.") % int(p.get("turns", PowerupLibrary.TRENCH_TURNS))
		"swap":
			text = "Swapped!"
		"teleport":
			text = "Teleported!"
		"retreat":
			text = "Fell back to safety."
		"reinforcement":
			text = "A Private rejoins the fight."
		"shuffle":
			text = "Two pieces traded ranks in secret."
		"promotion":
			text = "Promoted to Sergeant. Their intel on it is gone."
		"counter_intel":
			var wiped := int(p.get("wiped", 0))
			text = Lang.t("Their reads on %d of your pieces are gone.") % wiped if wiped > 0 else Lang.t("They knew nothing yet.")
		"recall":
			text = Lang.t("%s is back in your hand!") % PowerupLibrary.display_name(str(p.get("recalled", "")))
		"time_extension":
			text = Lang.t("+%d s on your next %d turns.") % [int(p.get("seconds", 20)), int(p.get("turns", 3))]
		"time_squeeze":
			text = Lang.t("Their next %d turns: %d s shorter.") % [int(p.get("turns", 3)), absi(int(p.get("seconds", -15)))]
		"time_steal":
			text = Lang.t("%d s stolen from each of their next %d turns.") % [int(p.get("seconds", 10)), int(p.get("turns", 2))]
		"blitz":
			text = Lang.t("Lightning round: both sides get half the time for %d turns.") % int(p.get("turns", 2))
		"quick_step":
			text = "No clock on your next turn."
		"haste":
			text = "This turn one piece may dash 2 squares."
		"ceasefire":
			text = "They can't attack on their next turn."
		"counterspell":
			text = "Set. Their next powerup fizzles."
		"sabotage":
			text = Lang.t("They can't use powerups for %d turns.") % int(p.get("turns", 3))
		"freeze":
			text = Lang.t("Frozen for %d of their turns.") % int(p.get("turns", 2))
		"jammer":
			text = "Their chat and taunts are jammed."
		"smoke_screen":
			text = "Your next move will be hidden."
		"chaos_order":
			text = "Their next move will be random!"
		"double_march":
			text = "Move two different pieces this turn."
		"second_chance", "rally_cry":
			text = "Armed and ready."
		"overclock":
			text = Lang.t("Double time on your next %d turns.") % int(p.get("turns", PowerupLibrary.OVERCLOCK_TURNS))
		"fresh_clock":
			text = Lang.t("Clock reset: %d s to play.") % int(p.get("seconds", 0))
		"hurry_up":
			text = Lang.t("Their next turn: %d s at most.") % int(p.get("seconds", PowerupLibrary.HURRY_UP_SECONDS))
		"time_bank":
			var banked := int(p.get("seconds", PowerupLibrary.TIME_BANK_SECONDS))
			text = Lang.t("Next turn -%d s, then +%d s on %d turns.") % [banked, banked, int(p.get("turns", PowerupLibrary.TIME_BANK_TURNS))]
		"last_second":
			text = Lang.t("For %d turns, a clock that runs out just passes your turn.") % int(p.get("turns", PowerupLibrary.LAST_SECOND_TURNS))
		"eagle_eye":
			var spotted: Array = []
			for entry: Variant in p.get("pieces", []):
				if entry is Dictionary:
					spotted.append(Ranks.display_name(str(entry.get("rank"))))
			text = Lang.t("Spotted: %s.") % ", ".join(spotted)
		"wiretap":
			text = Lang.t("Listening in: the next %d enemy pieces to move give away their ranks.") % int(p.get("pieces", PowerupLibrary.WIRETAP_PIECES))
		"heat_map":
			var counts: Array = p.get("counts", [0, 0, 0])
			text = Lang.t("Officers left / middle / right: %d / %d / %d.") % [int(counts[0]), int(counts[1]), int(counts[2])]
		"wargame":
			var sentence: String = {"win": "Your %s would WIN that fight!", "lose": "Your %s would lose that fight.",
				"tie": "Your %s would tie: both would fall."}.get(str(p.get("outcome")), "%s: ?")
			text = Lang.t(sentence) % Ranks.display_name(str(p.get("rank", "")))
		"flag_sense":
			text = Lang.t("Their Flag is %d steps from your closest piece.") % int(p.get("steps", 0))
		"census":
			text = Lang.t("%d enemy Privates left.") % int(p.get("privates", 0))
		"satellite_scan":
			var groups: Array = []
			for entry: Variant in p.get("pieces", []):
				if entry is Dictionary:
					groups.append(PowerupLibrary.GROUP_NAMES.get(str(entry.get("group")), "?"))
			text = (Lang.t("Scanned: %s.") % ", ".join(groups)) if not groups.is_empty() else Lang.t("No enemy pieces in that area.")
		"lie_detector":
			text = "Busted! It wore a Decoy, now destroyed." if p.get("decoy", false) else "No Decoy: what you know about it is true."
		"spy_catcher":
			text = "Spy unmasked!" if p.get("found", false) else "No hidden Spy left to catch."
		"debrief":
			text = Lang.t("That piece is a %s!") % Ranks.display_name(str(p.get("rank", "")))
		"flank":
			text = "Flanked!"
		"charge":
			text = "Charge!"
		"leapfrog":
			text = "Leapfrog!"
		"formation":
			text = Lang.t("%d pieces marched forward.") % p.get("pieces", []).size()
		"tornado":
			text = "Twister! Two enemy pieces swapped places."
		"rewind":
			text = "Their last move is undone."
		"wildcard":
			var drawn := str(p.get("played", ""))
			var inner: Dictionary = p.get("result", {}) if p.get("result") is Dictionary else {}
			text = Lang.t("Drew %s! %s") % [PowerupLibrary.display_name(drawn), _result_text(drawn, inner)]
		"coin_flip":
			if p.get("heads", false):
				text = Lang.t("Heads! That piece is a %s.") % Ranks.display_name(str(p.get("rank", "")))
			elif p.get("rank") != null:
				text = Lang.t("Tails... they learned your %s.") % Ranks.display_name(str(p.get("rank", "")))
			else:
				text = "Tails... but they already knew all your ranks."
		"morale_boost":
			text = Lang.t("Ties you start are wins for %d turns.") % int(p.get("turns", PowerupLibrary.MORALE_BOOST_TURNS))
		"earthquake":
			text = "The ground shakes: barriers, traps and ice are gone."
		"booby_trap":
			text = Lang.t("Rigged for %d turns. They can't see it.") % int(p.get("turns", PowerupLibrary.BOOBY_TRAP_TURNS))
		"overwatch":
			text = Lang.t("Lookout posted for %d turns.") % int(p.get("turns", PowerupLibrary.OVERWATCH_TURNS))
		"barbed_wire":
			text = Lang.t("Wire across %d squares for %d of their turns.") % [p.get("cells", []).size(), int(p.get("turns", PowerupLibrary.BARBED_WIRE_TURNS))]
		"flood":
			text = Lang.t("Column %s flooded for their next turn.") % _column(int(p.get("x", 0)))
		"tripwire":
			text = Lang.t("Tripwire hidden for %d turns.") % int(p.get("turns", PowerupLibrary.TRIPWIRE_TURNS))
		"mine_cluster":
			text = Lang.t("%d mines buried for %d turns.") % [p.get("mines", []).size(), int(p.get("turns", PowerupLibrary.MINE_CLUSTER_TURNS))]
		"mutiny":
			text = "Mutiny! Their Private joins your army." if p.get("defected", false) else "No mutiny: that one wasn't a Private."
		"radio_silence":
			text = Lang.t("No intel cards for them for %d turns.") % int(p.get("turns", PowerupLibrary.RADIO_SILENCE_TURNS))
		"decoy_flag":
			text = "Their intel will call it your Flag."
		"shell_game":
			text = "Two pieces traded ranks in secret."
		"camouflage":
			text = Lang.t("Hidden from their powerups for %d turns.") % int(p.get("turns", PowerupLibrary.CAMOUFLAGE_TURNS))
		"bunker":
			text = Lang.t("Safe in the bunker for %d of their turns.") % int(p.get("turns", PowerupLibrary.BUNKER_TURNS))
		"field_medic":
			var patient: Dictionary = p.get("piece", {}) if p.get("piece") is Dictionary else {}
			text = Lang.t("Your %s is back in the fight!") % Ranks.display_name(str(patient.get("rank", "")))
		"commission":
			text = Lang.t("Promoted to %s. Their intel on it is gone.") % Ranks.display_name(str(p.get("rank", "")))
		"supply_drop":
			text = Lang.t("%s dropped into your hand!") % PowerupLibrary.display_name(str(p.get("card", "")))
		"time_loan":
			text = Lang.t("+%d s now; your next %d turns are %d s shorter.") % [int(p.get("seconds", 30)), int(p.get("turns", 2)), int(p.get("cost", 15))]
		"second_wind":
			text = Lang.t("+%d s on your next %d turns.") % [int(p.get("seconds", 30)), int(p.get("turns", 3))]
		"hunch":
			text = "Yes, that's a General!" if p.get("general", false) else "Not a General."
		"sleeper_agent":
			text = Lang.t("Sleeper planted: you'll learn its rank in %d turns.") % int(p.get("turns", 3))
		"spy_network", "underdog":
			var names: Array = []
			for entry: Variant in p.get("pieces", []):
				if entry is Dictionary:
					names.append(Ranks.display_name(str(entry.get("rank"))))
			text = (Lang.t("Your Spies heard: %s.") if id == "spy_network" else Lang.t("Spotted: %s.")) % ", ".join(names)
		"static":
			text = Lang.t("Their intel hears only static for %d turns.") % int(p.get("turns", 3))
		"flag_sprint":
			text = "Your Flag sprints!"
		"colonels_command":
			text = "Yes, sir! One step."
		"echo", "copycat":
			var drawn := str(p.get("played", ""))
			var inner: Dictionary = p.get("result", {}) if p.get("result") is Dictionary else {}
			var copied := Lang.t("Echo of %s!") if id == "echo" else Lang.t("Copied %s!")
			text = copied % PowerupLibrary.display_name(drawn) + " " + Lang.t(_result_text(drawn, inner))
		"last_stand":
			text = Lang.t("For %d turns, your ties are wins.") % int(p.get("turns", 3))
		"switcheroo":
			text = "Switched places!"
		"rapid_fire":
			text = Lang.t("Play %d more cards this turn.") % PowerupLibrary.RAPID_FIRE_EXTRA
		"gambit":
			var unmasked: Array = []
			for entry: Variant in p.get("pieces", []):
				if entry is Dictionary:
					unmasked.append(Ranks.display_name(str(entry.get("rank"))))
			text = Lang.t("Your Private fell. Unmasked: %s.") % ", ".join(unmasked)
		"card_swap":
			text = Lang.t("You gave %s and got %s.") % [PowerupLibrary.display_name(str(p.get("gave", ""))), PowerupLibrary.display_name(str(p.get("took", "")))]
		"spring_trap":
			text = Lang.t("Spring hidden for %d turns.") % int(p.get("turns", PowerupLibrary.SPRING_TRAP_TURNS))
		"red_tape":
			text = Lang.t("They can play one card a turn for %d turns.") % int(p.get("turns", 3))
		"bluff":
			text = Lang.t("Bluffed! They think you played %s.") % PowerupLibrary.display_name(str(p.get("shown_as", "")))
		"blizzard":
			text = Lang.t("%d enemy pieces frozen solid.") % p.get("piece_ids", []).size()
		"vengeance":
			text = Lang.t("Vengeance armed for %d turns.") % int(p.get("turns", 6))
		"pickpocket":
			text = Lang.t("You stole %s!") % PowerupLibrary.display_name(str(p.get("card", "")))
		"generals_presence":
			text = Lang.t("Your General steadies the pieces beside it for %d turns.") % int(p.get("turns", 3))
		"shield_wall":
			text = Lang.t("Row %d holds its ties on their next turn.") % (int(p.get("y", 0)) + 1)
		"hold_the_line":
			text = "Your back row is closed on their next turn."
		"high_ground":
			text = Lang.t("High ground claimed for %d turns.") % int(p.get("turns", 6))
		"cleanse":
			var cleared := int(p.get("cleared", 0))
			text = Lang.t("%d of their effects cleared.") % cleared if cleared > 0 else Lang.t("Nothing to cleanse.")
		"demolition":
			var gone: Dictionary = {"roadblock": "Boom! The roadblock is gone.", "barbed_wire": "Boom! The wire is gone.", "flood": "Boom! The flood is gone.",
				"bunker": "Boom! The bunker is gone.", "": "Boom! The barrier is gone."}
			text = Lang.t(str(gone.get(str(p.get("blown", "")), gone[""])))
		"minesweeper":
			var swept := int(p.get("cleared", 0))
			text = Lang.t("%d enemy traps destroyed.") % swept if swept > 0 else Lang.t("No enemy traps there.")
		"mulligan":
			var fresh: Array = []
			for card: Variant in p.get("cards", []):
				fresh.append(PowerupLibrary.display_name(str(card)))
			text = Lang.t("New cards: %s.") % ", ".join(fresh)
		"rally_the_fallen":
			text = Lang.t("%d Privates rejoin the fight!") % p.get("pieces", []).size()
		"dispel":
			text = "A Counterspell was waiting for you: destroyed!" if p.get("found", false) else "No Counterspell was waiting."
		"clock_roulette":
			var spin := int(p.get("seconds", 0))
			text = Lang.t("Jackpot! +%d s on your next turn.") % spin if spin > 0 else Lang.t("Unlucky: %d s off your next turn.") % absi(spin)
		"sudden_death":
			text = Lang.t("Sudden death: every turn now lasts %d s at most.") % int(p.get("seconds", PowerupLibrary.SUDDEN_DEATH_SECONDS))
		"momentum":
			text = Lang.t("For %d turns, each piece your attacks take is worth +%d s.") % [int(p.get("turns", 3)), PowerupLibrary.MOMENTUM_SECONDS]
		"mirror_clock":
			text = "Their next turn lasts as long as you take now. Be quick!"
		"tariff":
			text = Lang.t("Each card they play costs them %d s, for %d turns.") % [int(p.get("seconds", 10)), int(p.get("turns", 3))]
		"gauge":
			text = "It outranks a Captain!" if p.get("higher", false) else "A Captain or lower (or a Spy, or the Flag)."
		"hot_or_cold":
			text = "Hot! Their Flag is within 2 steps of that square." if p.get("hot", false) else "Cold: their Flag isn't within 2 steps of it."
		"informant":
			var bought: Array = []
			for entry: Variant in p.get("pieces", []):
				if entry is Dictionary:
					bought.append(Ranks.display_name(str(entry.get("rank"))))
			var sold: Variant = p.get("given")
			text = Lang.t("Bought: %s.") % ", ".join(bought) + (Lang.t(" They learned your %s.") % Ranks.display_name(str(sold.get("rank"))) if sold is Dictionary else "")
		"searchlight", "lantern", "sentry_report", "showdown":
			var lit: Array = []
			for entry: Variant in p.get("pieces", []):
				if entry is Dictionary:
					lit.append(PowerupLibrary.GROUP_NAMES.get(str(entry.get("group")), "?"))
			var lead: String = {"searchlight": Lang.t("Lit up: %s."), "lantern": Lang.t("Lantern shows: %s."),
				"sentry_report": Lang.t("Closest to your Flag: %s."), "showdown": Lang.t("Showdown! You see: %s.")}[id]
			text = (lead % ", ".join(lit)) if not lit.is_empty() else Lang.t("Nobody there.")
		"counter_surveillance":
			var known: int = p.get("pieces", []).size()
			text = Lang.t("They have identified %d of your pieces (marked).") % known if known > 0 else Lang.t("They haven't identified any of your pieces.")
		"call_the_bluff":
			text = "Caught bluffing! No cards for them next turn." if p.get("caught", false) \
				else Lang.t("No bluff: it really was %s.") % PowerupLibrary.display_name(str(p.get("card", "")))
		"clear_signal":
			text = Lang.t("Your intel cuts through every lie for %d turns.") % int(p.get("turns", 3))
		"double_agent", "graveyard_shift":
			var named: Array = []
			for entry: Variant in p.get("pieces", []):
				if entry is Dictionary:
					named.append(Ranks.display_name(str(entry.get("rank"))))
			text = (Lang.t("Learned: %s. They know which pieces.") if id == "double_agent" else Lang.t("Their fallen: %s.")) % ", ".join(named)
		"line_up":
			text = {"first": "The first would win that fight.", "second": "The second would win that fight.",
				"tie": "A tie: both would fall."}.get(str(p.get("outcome")), "?")
		"roll_call":
			text = Lang.t("Generals %d, officers %d, enlisted %d, Spies %d.") % [int(p.get("generals", 0)), int(p.get("officers", 0)),
				int(p.get("enlisted", 0)), int(p.get("spies", 0))]
		"card_counter":
			var counts: Dictionary = p.get("counts", {}) if p.get("counts") is Dictionary else {}
			var held: Array = []
			for kind: String in PowerupLibrary.KINDS:
				if int(counts.get(kind, 0)) > 0:
					held.append("%d %s" % [int(counts[kind]), Lang.t(PowerupLibrary.KIND_LABELS[kind]).to_lower()])
			text = (Lang.t("Their hand: %s.") % ", ".join(held)) if not held.is_empty() else Lang.t("Their hand is empty.")
		"high_stakes":
			text = "Both 5-star Generals are revealed!"
		"quick_draw":
			text = Lang.t("%s drawn: play it this turn or lose it!") % PowerupLibrary.display_name(str(p.get("card", "")))
		"party_popper":
			var back: Variant = p.get("given")
			text = Lang.t("Pop! That piece is a %s.") % Ranks.display_name(str(p.get("rank", ""))) \
				+ (Lang.t(" They learned your %s.") % Ranks.display_name(str(back.get("rank"))) if back is Dictionary else "")
		"lucky_coin":
			text = "Your next tie is a coin flip."
		"lucky_wheel":
			match str(p.get("outcome")):
				"time":
					text = Lang.t("The wheel says: +%d s next turn!") % int(p.get("seconds", 30))
				"card":
					text = Lang.t("The wheel says: %s joins your hand!") % PowerupLibrary.display_name(str(p.get("card", "")))
				"intel":
					text = Lang.t("The wheel says: that piece is a %s!") % Ranks.display_name(str(p.get("rank", "")))
				"exposed":
					var shown: Dictionary = p.get("given", {}) if p.get("given") is Dictionary else {}
					text = Lang.t("Ouch! They learned your %s.") % Ranks.display_name(str(shown.get("rank", "")))
				"lost":
					text = Lang.t("Ouch! You lost %s.") % PowerupLibrary.display_name(str(p.get("card", "")))
				_:
					text = "The wheel says... nothing at all."
		"second_front":
			text = "Behind their lines!"
		"human_wave":
			text = Lang.t("%d Privates surge forward!") % p.get("pieces", []).size()
		"drill_sergeant":
			text = Lang.t("%d enemy pieces can't attack next turn.") % p.get("piece_ids", []).size()
		"bounty":
			text = Lang.t("A price on its head: %d cards when it falls.") % int(p.get("cards", PowerupLibrary.BOUNTY_CARDS))
		"padlock":
			text = Lang.t("Their %s is locked for %d turns.") % [PowerupLibrary.display_name(str(p.get("card", ""))), int(p.get("turns", 3))]
		"embargo":
			text = Lang.t("No card-drawing cards for them for %d turns.") % int(p.get("turns", 3))
		"purge":
			var purged := int(p.get("purged", 0))
			text = Lang.t("%d of their boosts purged!") % purged if purged > 0 else Lang.t("They had no boosts to purge.")
		"keep_out_sign":
			text = "Sign planted. Let them wonder what's under it."
		"demotion":
			text = Lang.t("Demoted! It's a %s now.") % Ranks.display_name(str(p["rank"])) if p.get("rank") != null else Lang.t("Demoted... unless it was a Private, a Spy or the Flag.")
		"last_gasp":
			text = Lang.t("%d enemy pieces frozen!") % p.get("piece_ids", []).size()
		"war_bonds", "late_bloomer":
			var bonds: Array = []
			for card: Variant in p.get("cards", []):
				bonds.append(PowerupLibrary.display_name(str(card)))
			text = Lang.t("New cards: %s.") % ", ".join(bonds)
		"lockbox":
			text = Lang.t("Your hand is locked away for %d turns.") % int(p.get("turns", 6))
		"insurance":
			text = "Insured: a countered card comes back."
		"care_package":
			text = Lang.t("You both got %s.") % PowerupLibrary.display_name(str(p.get("card", "")))
		"lend_lease":
			var repaid: Array = []
			for card: Variant in p.get("cards", []):
				repaid.append(PowerupLibrary.display_name(str(card)))
			text = Lang.t("You lent %s and drew %s.") % [PowerupLibrary.display_name(str(p.get("gave", ""))), ", ".join(repaid)]
		"salvage":
			text = Lang.t("Salvaged %s!") % PowerupLibrary.display_name(str(p.get("card", "")))
		"bug_sweep":
			var bugs := int(p.get("removed", 0))
			text = Lang.t("%d bugs found and removed!") % bugs if bugs > 0 else Lang.t("Clean: no bugs found.")
		"mine_boots":
			text = Lang.t("Mine boots on for %d turns.") % int(p.get("turns", 6))
		"firewall":
			text = Lang.t("Their cards can't target your pieces for %d turns.") % int(p.get("turns", 2))
		"valor":
			text = "Valor: your next piece to win an attack is promoted."
		"chain_of_command":
			text = "Your 4-star General stands ready to take command."
		"prisoner_exchange":
			var ranks: Array = []
			for piece: Variant in p.get("pieces", []):
				if piece is Dictionary:
					ranks.append(Ranks.display_name(str(piece.get("rank"))))
			text = Lang.t("Exchange! Your %s and their %s return.") % [ranks[0] if ranks.size() > 0 else "?", ranks[1] if ranks.size() > 1 else "?"]
		"deep_cover":
			text = Lang.t("Your Spies pass for Privates for %d turns.") % int(p.get("turns", 6))
		"royal_guard":
			text = Lang.t("Your General is guarded against Spies for %d turns.") % int(p.get("turns", 6))
		"overtime":
			text = Lang.t("+%d s on this turn's clock.") % int(p.get("seconds", 0))
		"chess_clock":
			text = "The time you don't use carries over to your next turn."
		"pressure_cooker":
			text = Lang.t("Their next %d turns lose %d s.") % [int(p.get("turns", 2)), absi(int(p.get("seconds", 0)))]
		"speed_bet":
			text = Lang.t("Finish within %d s: +%d s next turn. Slower: -%d s.") % [int(p.get("window", 10)), PowerupLibrary.SPEED_BET_WIN, PowerupLibrary.SPEED_BET_LOSS]
		"compass":
			var row: bool = p.get("row", false)
			var column: bool = p.get("column", false)
			if row and column:  # Whole sentences, so each language can word them its own way.
				text = Lang.t("Their Flag is in its row and its column!")
			elif row:
				text = Lang.t("Their Flag is in its row!")
			elif column:
				text = Lang.t("Their Flag is in its column!")
			else:
				text = Lang.t("Their Flag is in neither its row nor its column.")
		"survey":
			var thirds: Array = p.get("counts", [0, 0, 0])
			text = Lang.t("Their traps, left / middle / right: %d / %d / %d.") % [int(thirds[0]), int(thirds[1]), int(thirds[2])]
		"tracer":
			text = "Tagged. If it survives its next clash, you'll learn its rank."
		"spotter":
			text = Lang.t("Lookout posted for %d turns.") % int(p.get("turns", PowerupLibrary.SPOTTER_TURNS))
		"cards_on_the_table", "glimpse":
			var seen: Array = []
			for card: Variant in p.get("cards", []):
				seen.append(PowerupLibrary.display_name(str(card)))
			text = (Lang.t("They hold %s.") % ", ".join(seen)) if not seen.is_empty() else Lang.t("Their hand is empty.")
			if id == "cards_on_the_table":
				text += Lang.t(" They saw yours too.")
		"foresight":
			text = Lang.t("Their next draw will be %s.") % PowerupLibrary.display_name(str(p.get("card", "")))
		"lunge":
			text = "One piece may step or attack diagonally this turn."
		"knight_hop":
			text = "One piece may jump like a knight this turn."
		"shove":
			text = "Shoved!"
		"grappling_hook":
			text = "Hooked and pulled in!"
		"shockwave":
			text = Lang.t("%d pieces pushed back!") % p.get("pieces", []).size()
		"pincer":
			text = Lang.t("%d enemy pieces caught in the pincer!") % p.get("piece_ids", []).size()
		"hit_and_run":
			text = "Win an attack this turn and spring back."
		"escort":
			text = "Ready to follow your Captain."
		"dig_in":
			text = "Dug in: 2 more cards next turn."
		"double_or_nothing":
			text = "Your next attack: win 2 cards, or lose one."
		"resistance":
			text = Lang.t("Your Privates fight as Sergeants for %d turns.") % int(p.get("turns", 3))
		"sapper":
			text = "Boom! Both pieces are gone."
		"sharpshooter":
			text = "Hit! A Private down." if p.get("hit", false) else "Missed: it isn't a Private."
		"provoke":
			text = "Provoked: it may only attack next turn."
		"supply_cache":
			text = Lang.t("Cache dropped: the first to step on it gets %d cards.") % int(p.get("cards", PowerupLibrary.CACHE_CARDS))
		"spoils_of_war":
			text = Lang.t("A card for each enemy piece you take, %d at most.") % int(p.get("cards", PowerupLibrary.SPOILS_CARDS))
		"borrow":
			text = Lang.t("You borrowed %s for this turn.") % PowerupLibrary.display_name(str(p.get("card", "")))
		"card_duel":
			var duel := Lang.t("%s against %s: ") % [PowerupLibrary.display_name(str(p.get("mine", ""))), PowerupLibrary.display_name(str(p.get("theirs", "")))]
			text = duel + (Lang.t("you win their card!") if p.get("winner") == GameSession.my_side() else Lang.t("a draw.") if p.get("winner") == null else Lang.t("they win yours."))
		"ante":
			var pot: Array = p.get("cards", [])
			text = Lang.t("Pot: %s and %s. Take a piece first to win both.") % [PowerupLibrary.display_name(str(pot[0]) if pot.size() > 0 else ""),
				PowerupLibrary.display_name(str(pot[1]) if pot.size() > 1 else "")]
		"ice_patch":
			text = Lang.t("Iced for %d turns.") % int(p.get("turns", PowerupLibrary.ICE_TURNS))
		"barrage":
			text = "Shells land when your next turn starts."
		"no_retreat":
			text = Lang.t("Their pieces on your half can't step back for %d turns.") % int(p.get("turns", 2))
		"pitfall":
			text = Lang.t("Pit dug for %d turns.") % int(p.get("turns", PowerupLibrary.PITFALL_TURNS))
		"fatigue":
			text = "It'll fight one rank lower next time."
		"dead_mans_switch":
			text = "Armed: when your next piece falls, its attackers freeze."
		"lullaby":
			text = Lang.t("Asleep for %d turns, unless you wake it.") % int(p.get("turns", 3))
		"intercept":
			text = "Their next card will be copied to you."
		"trojan_horse":
			text = Lang.t("Your Trojan hides in their hand as %s.") % PowerupLibrary.display_name(str(p.get("card", "")))
		"spy_patrol":
			text = Lang.t("Their Spies can't attack for %d turns.") % int(p.get("turns", 2))
		"arson":
			text = Lang.t("Burned their %s!") % PowerupLibrary.display_name(str(p.get("card", "")))
		"bait":
			text = Lang.t("Bait set for %d turns.") % int(p.get("turns", PowerupLibrary.BAIT_TURNS))
		"wildfire":
			text = Lang.t("Fire! It spreads for %d of their turns.") % int(p.get("turns", 3))
		"hand_swap":
			text = Lang.t("Swapped hands: you gave %d cards and took %d.") % [p.get("gave", []).size(), p.get("took", []).size()]
		"double_cross":
			text = "A Spy that attacks you will switch sides."
		"toll_booth":
			text = Lang.t("Their first card each turn ends it, for %d turns.") % int(p.get("turns", 2))
		"reshuffle":
			text = Lang.t("%d of their cards redealt!") % int(p.get("count", 0))
		"backfire":
			text = "Their next card will work for you instead."
		"mimicry":
			text = "Their next card will work for you too."
		"scramble":
			text = Lang.t("%d ranks they knew are scrambled.") % int(p.get("count", 0))
		"adrenaline":
			text = "It fights one rank higher next time."
		"battle_plan":
			text = "A losing attack by your Major will be called off."
		"deflector":
			text = "The next card aimed at your pieces bounces to you."
		"investment":
			text = Lang.t("%d cards arrive in %d turns.") % [int(p.get("cards", 2)), int(p.get("turns", 4))]
		"body_double":
			text = "Your Flag slipped into another piece's place."
		"escape_tunnel":
			text = "Tunnel dug: it escapes the next time it would fall."
		"pontoon":
			text = "Bridges out: your steps cross barriers this turn."
		"reserve":
			text = Lang.t("%s waits in reserve.") % PowerupLibrary.display_name(str(p.get("card", "")))
		"rally_to_the_colors":
			text = "Rally to the Colors! They know your Flag now."
	if p.get("lockbox", false):
		text = "Their hand is in a Lockbox: your card did nothing."
	return text


func _on_used(event: Dictionary) -> void:
	if event.get("mine", false):
		return
	var id := str(event.get("id", ""))
	var p: Dictionary = event.get("public", {}) if event.get("public") is Dictionary else {}
	var countered: bool = event.get("countered", false) or p.get("countered", false)
	var detail := Lang.t(_used_detail(id, p))
	var card_name := PowerupLibrary.display_name(id)
	if countered:
		_show_opponent_card(id, Lang.t("Countered! %s fizzled") % card_name, true)
		_banner(id, Lang.t("Their %s fizzled!") % card_name, Lang.t("Your Counterspell stopped it."), true)
		return
	_show_opponent_card(id, Lang.t("Opponent played %s!") % card_name, false)
	if p.get("trojan", false):
		_banner(id, "Your Trojan Horse!", Lang.t("Their %s was your Trojan: no effect, and %d s off their clock.") % [card_name, PowerupLibrary.TROJAN_SECONDS], true)
		return
	if p.get("backfired") is Dictionary:
		var turned: Dictionary = p["backfired"]
		_banner(id, "Backfire!", Lang.t("Your Backfire fizzled their %s.") % card_name if turned.get("fizzled", false)
			else Lang.t("Your Backfire turned their %s around: it worked for you.") % card_name, true)
		return
	if p.get("deflected", false):
		_banner(id, "Deflected!", Lang.t("Your Deflector caught their %s: a copy is in your hand.") % card_name, true)
		return
	if p.get("mimicked") is Dictionary:
		detail += Lang.t(" Your Mimicry made it work for you too.")
	if event.get("intercepted", false):
		detail += Lang.t(" Your Intercept copied it into your hand.")
	if event.get("toll", false):
		detail += Lang.t(" Your Toll Booth ended their turn.")
	_banner(id, Lang.t("Opponent: %s!") % card_name, detail.strip_edges(), false)


## What the opponent's card means for you, from its public part.
func _used_detail(id: String, p: Dictionary) -> String:
	var detail := ""
	match id:
		"time_extension":
			detail = Lang.t("+%d s for their next %d turns.") % [int(p.get("seconds", 20)), int(p.get("turns", 3))]
		"time_squeeze":
			detail = Lang.t("Your next %d turns are shorter!") % int(p.get("turns", 3))
		"time_steal":
			detail = Lang.t("They steal %d s from your next %d turns!") % [int(p.get("seconds", 10)), int(p.get("turns", 2))]
		"blitz":
			detail = Lang.t("Both sides get half the time for %d turns!") % int(p.get("turns", 2))
		"sabotage":
			detail = Lang.t("No powerups for you for %d turns.") % int(p.get("turns", 3))
		"freeze":
			detail = "One of your pieces is frozen."
		"jammer":
			detail = "Your chat and taunts are jammed."
		"smoke_screen":
			detail = "Their next move will be hidden."
		"chaos_order":
			detail = "Your next move will be random!"
		"scout_report":
			detail = Lang.t("They scouted %d of your pieces.") % int(p.get("count", 3))
		"retreat":
			detail = "One of their pieces fell back."
		"roadblock":
			detail = Lang.t("A roadblock bars a square for %d turns.") % int(p.get("turns", PowerupLibrary.ROADBLOCK_TURNS))
		"haste":
			detail = "One of their pieces may dash 2 squares."
		"ceasefire":
			detail = "You can't attack on your next turn!"
		"counter_intel":
			detail = Lang.t("Your reads on %d of their pieces are gone!") % int(p.get("wiped", 0))
		"recall":
			detail = Lang.t("They took %s back into their hand!") % PowerupLibrary.display_name(str(p.get("recalled", "")))
		"overclock":
			detail = Lang.t("Their next %d turns run on double time.") % int(p.get("turns", PowerupLibrary.OVERCLOCK_TURNS))
		"fresh_clock":
			detail = "They restarted their clock."
		"hurry_up":
			detail = Lang.t("Your next turn: %d s at most!") % int(p.get("seconds", PowerupLibrary.HURRY_UP_SECONDS))
		"time_bank":
			detail = "They banked time for their next turns."
		"last_second":
			detail = Lang.t("For %d turns their clock can't force a random move.") % int(p.get("turns", PowerupLibrary.LAST_SECOND_TURNS))
		"flank", "charge", "leapfrog":
			detail = "One of their pieces moved."
		"formation":
			detail = Lang.t("%d of their pieces marched forward.") % p.get("pieces", []).size()
		"tornado":
			detail = "Two of your pieces were swept into each other's places!"
		"rewind":
			detail = "Your last move was rewound!"
		"wildcard":
			var drawn := str(p.get("played", ""))
			var inner: Dictionary = p.get("result", {}) if p.get("result") is Dictionary else {}
			detail = Lang.t("It drew %s. %s") % [PowerupLibrary.display_name(drawn), _used_detail(drawn, inner)]
		"coin_flip":
			detail = "Heads: they learned one of your ranks." if p.get("heads", false) else "Tails: you learned one of their ranks!"
		"morale_boost":
			detail = Lang.t("For %d turns, ties they start are their wins.") % int(p.get("turns", PowerupLibrary.MORALE_BOOST_TURNS))
		"earthquake":
			detail = "Earthquake! Barriers, traps and ice are gone."
		"barbed_wire":
			detail = Lang.t("Barbed wire across %d squares for %d turns.") % [p.get("cells", []).size(), int(p.get("turns", PowerupLibrary.BARBED_WIRE_TURNS))]
		"flood":
			detail = Lang.t("Column %s is flooded for your next turn!") % _column(int(p.get("x", 0)))
		"mutiny":
			detail = "One of your Privates defected!" if p.get("defected", false) else "Their mutiny found no Private."
		"radio_silence":
			detail = Lang.t("No intel cards for you for %d turns.") % int(p.get("turns", PowerupLibrary.RADIO_SILENCE_TURNS))
		"bunker":
			detail = Lang.t("One of their pieces is in a bunker for %d turns.") % int(p.get("turns", PowerupLibrary.BUNKER_TURNS))
		"field_medic":
			detail = "One of their fallen pieces is back on their back row."
		"supply_drop":
			detail = "A new card dropped into their hand."
		"time_loan":
			detail = Lang.t("They borrowed %d s for this turn.") % int(p.get("seconds", 30))
		"second_wind":
			detail = Lang.t("+%d s on their next %d turns.") % [int(p.get("seconds", 30)), int(p.get("turns", 3))]
		"last_stand":
			detail = Lang.t("For %d turns, their ties are wins!") % int(p.get("turns", 3))
		"rapid_fire":
			detail = Lang.t("They can play %d more cards this turn!") % PowerupLibrary.RAPID_FIRE_EXTRA
		"red_tape":
			detail = Lang.t("Only one card a turn for you for %d turns.") % int(p.get("turns", 3))
		"flag_sprint":
			detail = "Their Flag sprinted! Now you know which piece it is."
		"colonels_command":
			detail = "One of their pieces stepped on a Colonel's order."
		"echo", "copycat":
			var drawn := str(p.get("played", ""))
			var inner: Dictionary = p.get("result", {}) if p.get("result") is Dictionary else {}
			var copied := Lang.t("It echoed %s.") if id == "echo" else Lang.t("They copied %s.")
			detail = copied % PowerupLibrary.display_name(drawn) + " " + Lang.t(_used_detail(drawn, inner))
		"switcheroo":
			detail = "One of their pieces traded places with one of yours!"
		"gambit":
			detail = "They sacrificed a Private to unmask your pieces next to it!"
		"card_swap":
			detail = Lang.t("You got %s; they took your %s.") % [PowerupLibrary.display_name(str(p.get("gave", ""))), PowerupLibrary.display_name(str(p.get("took", "")))]
		"blizzard":
			detail = Lang.t("%d of your pieces are frozen!") % p.get("piece_ids", []).size()
		"pickpocket":
			detail = Lang.t("They stole your %s!") % PowerupLibrary.display_name(str(p.get("card", "")))
		"shield_wall":
			detail = Lang.t("Their row %d holds ties on your next turn.") % (int(p.get("y", 0)) + 1)
		"hold_the_line":
			detail = "You can't move onto their back row on your next turn."
		"high_ground":
			detail = "They claimed high ground."
		"cleanse":
			detail = Lang.t("They cleansed %d of your effects.") % int(p.get("cleared", 0))
		"demolition":
			var blown: Dictionary = {"roadblock": "They blew up a roadblock.", "barbed_wire": "They blew up the barbed wire.", "flood": "They blew up a flood.",
				"bunker": "They blew up a bunker.", "": "They blew up a barrier."}
			detail = Lang.t(str(blown.get(str(p.get("blown", "")), blown[""])))
		"minesweeper":
			detail = "They swept for traps."
		"mulligan":
			detail = Lang.t("They redrew %d cards.") % int(p.get("count", 0))
		"rally_the_fallen":
			detail = Lang.t("%d of their Privates are back!") % p.get("pieces", []).size()
		"clock_roulette":
			var spin := int(p.get("seconds", 0))
			detail = Lang.t("+%d s on their next turn.") % spin if spin > 0 else Lang.t("%d s off their next turn!") % absi(spin)
		"sudden_death":
			detail = Lang.t("Sudden death: every turn now lasts %d s at most!") % int(p.get("seconds", PowerupLibrary.SUDDEN_DEATH_SECONDS))
		"momentum":
			detail = Lang.t("For %d turns, each piece they take gives them +%d s.") % [int(p.get("turns", 3)), PowerupLibrary.MOMENTUM_SECONDS]
		"mirror_clock":
			detail = "Your next turn lasts only as long as their turn takes!"
		"tariff":
			detail = Lang.t("Each card you play costs %d s, for %d turns.") % [int(p.get("seconds", 10)), int(p.get("turns", 3))]
		"informant":
			var sold: Variant = p.get("given")
			detail = Lang.t("They bought 2 of your ranks") + (Lang.t(", and you learned their %s!") % Ranks.display_name(str(sold.get("rank"))) if sold is Dictionary else ".")
		"searchlight":
			detail = Lang.t("They lit up column %s of their half.") % _column(int(p.get("x", 0)))
		"call_the_bluff":
			detail = "Your Bluff was called! No cards for you next turn." if p.get("caught", false) else "They checked your last card."
		"double_agent":
			detail = Lang.t("They learned %d of your ranks (marked).") % p.get("piece_ids", []).size()
		"high_stakes":
			detail = "Both 5-star Generals are revealed!"
		"showdown":
			detail = "Showdown! You each see some of the other's groups."
		"party_popper":
			var back: Variant = p.get("given")
			detail = (Lang.t("Pop! You learned their %s; they learned one of yours.") % Ranks.display_name(str(back.get("rank")))) if back is Dictionary \
				else "Pop! They learned one of your ranks."
		"lucky_wheel":
			match str(p.get("outcome")):
				"time":
					detail = Lang.t("Their wheel: +%d s next turn.") % int(p.get("seconds", 30))
				"exposed":
					var shown: Dictionary = p.get("given", {}) if p.get("given") is Dictionary else {}
					detail = Lang.t("Their wheel backfired: you learned their %s!") % Ranks.display_name(str(shown.get("rank", "")))
				"nothing":
					detail = "Their wheel landed on nothing."
				_:
					detail = "Their wheel paid out in secret."
		"second_front":
			detail = "One of their pieces dropped behind your lines!"
		"human_wave":
			detail = Lang.t("%d of their Privates surge forward!") % p.get("pieces", []).size()
		"drill_sergeant":
			detail = Lang.t("%d of your pieces can't attack next turn!") % p.get("piece_ids", []).size()
		"bounty":
			detail = Lang.t("A bounty on one of your pieces: %d cards to them if it falls.") % int(p.get("cards", PowerupLibrary.BOUNTY_CARDS))
		"padlock":
			detail = Lang.t("Your %s is locked for %d turns!") % [PowerupLibrary.display_name(str(p.get("card", ""))), int(p.get("turns", 3))]
		"embargo":
			detail = Lang.t("No card-drawing cards for you for %d turns.") % int(p.get("turns", 3))
		"purge":
			detail = Lang.t("%d of your boosts were purged!") % int(p.get("purged", 0))
		"keep_out_sign":
			detail = "A Keep Out sign went up. Trap, or bluff?"
		"demotion":
			detail = "One of your pieces was demoted!"
		"last_gasp":
			detail = Lang.t("%d of your pieces are frozen!") % p.get("piece_ids", []).size()
		"war_bonds", "late_bloomer":
			detail = Lang.t("They drew %d cards.") % int(p.get("count", 0))
		"care_package":
			detail = Lang.t("You both got %s!") % PowerupLibrary.display_name(str(p.get("card", "")))
		"lend_lease":
			detail = Lang.t("They lent you %s and drew %d cards.") % [PowerupLibrary.display_name(str(p.get("gave", ""))), int(p.get("count", 0))]
		"salvage":
			detail = Lang.t("They salvaged your %s.") % PowerupLibrary.display_name(str(p.get("card", "")))
		"bug_sweep":
			detail = Lang.t("They swept away %d of your bugs.") % int(p.get("removed", 0))
		"firewall":
			detail = Lang.t("Your cards can't target their pieces for %d turns.") % int(p.get("turns", 2))
		"prisoner_exchange":
			detail = "Prisoner exchange: both sides get their latest fallen back."
		"overtime":
			detail = Lang.t("They added %d s to their clock.") % int(p.get("seconds", 0))
		"chess_clock":
			detail = "Their unused seconds carry over."
		"pressure_cooker":
			detail = Lang.t("Your next %d turns lose %d s!") % [int(p.get("turns", 2)), absi(int(p.get("seconds", 0)))]
		"speed_bet":
			detail = "They bet on a quick turn."
		"cards_on_the_table":
			var shown: Array = []
			for card: Variant in p.get("cards", []):
				shown.append(PowerupLibrary.display_name(str(card)))
			detail = (Lang.t("Their hand: %s. They saw yours too.") % ", ".join(shown)) if not shown.is_empty() else Lang.t("Their hand is empty. They saw yours.")
		"lunge":
			detail = "One of their pieces may move diagonally this turn."
		"knight_hop":
			detail = "One of their pieces may jump like a knight this turn."
		"shove":
			detail = "One of your pieces was shoved!"
		"grappling_hook":
			detail = "One of your pieces was hooked and pulled!"
		"shockwave":
			detail = Lang.t("A shockwave pushed %d pieces!") % p.get("pieces", []).size()
		"pincer":
			detail = Lang.t("%d of your pieces are caught in a pincer!") % p.get("piece_ids", []).size()
		"hit_and_run":
			detail = "Their next winning attack springs back."
		"escort":
			detail = "A piece will follow their Captain."
		"dig_in":
			detail = "They dug in: 2 more cards next turn."
		"resistance":
			detail = Lang.t("Their Privates fight as Sergeants for %d turns!") % int(p.get("turns", 3))
		"sapper":
			detail = "Their Private blew up with one of your pieces!"
		"sharpshooter":
			detail = "Sniped! One of your Privates is down." if p.get("hit", false) else "A shot missed one of your pieces."
		"provoke":
			detail = "One of your pieces may only attack next turn!"
		"supply_cache":
			detail = Lang.t("A supply cache dropped: step on it first for %d cards.") % int(p.get("cards", PowerupLibrary.CACHE_CARDS))
		"spoils_of_war":
			detail = "Each piece of yours they take gives them a card."
		"borrow":
			detail = Lang.t("They borrowed a copy of your %s.") % PowerupLibrary.display_name(str(p.get("card", "")))
		"card_duel":
			var mine_side := GameSession.my_side()
			detail = Lang.t("Their %s against your %s: %s") % [PowerupLibrary.display_name(str(p.get("mine", ""))), PowerupLibrary.display_name(str(p.get("theirs", ""))),
				Lang.t("you win their card!") if p.get("winner") == mine_side else Lang.t("a draw.") if p.get("winner") == null else Lang.t("they take yours.")]
		"ante":
			detail = "A card from each hand went into a pot: the first to take a piece wins both."
		"ice_patch":
			detail = "A square is iced: pieces slide on it."
		"barrage":
			detail = "Shells are coming down where they marked!"
		"no_retreat":
			detail = Lang.t("Your pieces on their half can't step back for %d turns.") % int(p.get("turns", 2))
		"lullaby":
			detail = "One of your pieces fell asleep."
		"spy_patrol":
			detail = Lang.t("Your Spies can't attack for %d turns.") % int(p.get("turns", 2))
		"arson":
			detail = Lang.t("Your %s burned!") % PowerupLibrary.display_name(str(p.get("card", "")))
		"bait":
			detail = "One of their pieces is bait. Attack it and you may freeze."
		"wildfire":
			detail = Lang.t("Fire! It spreads for %d of your turns.") % int(p.get("turns", 3))
		"hand_swap":
			detail = Lang.t("Hands swapped: you got %d of their cards for %d of yours.") % [int(p.get("gave", 0)), int(p.get("took", 0))]
		"toll_booth":
			detail = Lang.t("For %d turns, your first card each turn ends it.") % int(p.get("turns", 2))
		"reshuffle":
			detail = Lang.t("%d of your cards were redealt!") % int(p.get("count", 0))
		"scramble":
			detail = Lang.t("The ranks you knew for %d of their pieces got scrambled.") % int(p.get("count", 0))
		"pontoon":
			detail = "Their steps cross barriers this turn."
		"rally_to_the_colors":
			detail = Lang.t("They revealed their Flag: its neighbours hold for %d turns.") % int(p.get("turns", 3))
		_:
			detail = Lang.t(str(PowerupLibrary.info(id).get("desc", "")))
	if p.get("lockbox", false):
		detail = "Your Lockbox stopped it!"
	elif p.get("insured", false):
		detail = "Your Counterspell ate it, but Insurance gave it back."
	return detail


## The opponent's card: face down in the middle of the screen, it flips up, holds a moment, then
## flies off toward their name.
func _show_opponent_card(id: String, caption: String, countered: bool) -> void:
	if not _layer.is_inside_tree() or not PowerupLibrary.info(id).size():
		return
	for old in _stage.get_children():
		old.queue_free()
	var screen := _layer.size
	var holder := AppTheme.vbox(10)
	var card := _still_card(id, floorf(clampf(minf(screen.x * 0.46, screen.y * 0.3), 130.0, 230.0)))
	card.face_down = true
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.add_child(card)
	var pill := AppTheme.pill(caption, AppTheme.PURPLE if countered else AppTheme.RED, Color.WHITE, 17 if screen.x < 520.0 else 20)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.add_child(pill)
	_stage.add_child(holder)
	var size := holder.get_combined_minimum_size()
	holder.size = size
	holder.position = ((screen - size) / 2.0).floor()
	holder.pivot_offset = size / 2.0
	holder.scale = Vector2.ONE * 0.4
	holder.modulate.a = 0.0
	var t := holder.create_tween().set_parallel()
	t.tween_property(holder, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(holder, "modulate:a", 1.0, 0.18)
	await t.finished
	await card.flip(false, 0.36)
	if not is_instance_valid(card):
		return
	if countered:
		card.used = true
	else:
		card.slam()
	await get_tree().create_timer(OPPONENT_CARD_SECONDS).timeout
	if not is_instance_valid(holder):
		return
	var out := holder.create_tween().set_parallel()
	out.tween_property(holder, "modulate:a", 0.0, 0.32)
	out.tween_property(holder, "scale", Vector2.ONE * 0.35, 0.32).set_trans(Tween.TRANS_SINE)
	out.tween_property(holder, "position", Vector2(screen.x - size.x * 0.7, -size.y * 0.3), 0.32).set_trans(Tween.TRANS_SINE)
	out.chain().tween_callback(holder.queue_free)


func _banner(id: String, heading: String, text: String, mine: bool) -> void:
	var width := _banners.custom_minimum_size.x
	var card := AppTheme.card("Row")
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := AppTheme.hbox(10)
	card.add_child(row)
	# Short screens: a smaller picture leaves the words more width, so the banner stays short enough
	# for the room between the action column and the chat buttons.
	var art_width := 38.0 if _mode == Mode.GRID else 52.0
	row.add_child(_thumb(id, art_width))
	var words := AppTheme.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var text_width := maxf(width - art_width - 44.0, 100.0)
	var title := AppTheme.label(heading, "", 16, AppTheme.INK if mine else AppTheme.RED)
	title.add_theme_font_override("font", AppTheme.heading_font())
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = text_width
	words.add_child(title)
	if text != "":
		var body := AppTheme.label(text, "", 14)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = text_width
		words.add_child(body)
	row.add_child(words)
	_banners.add_child(card)
	_banners.move_child(card, 0)
	for old in _banners.get_children().slice(1 if _mode == Mode.ROW else 2):
		_banners.remove_child(old)
		old.queue_free()
	_place_overlay()
	AppTheme.pop_in(card)
	var t := card.create_tween()
	t.tween_interval(RESULT_SECONDS)
	t.tween_property(card, "modulate:a", 0.0, 0.4)
	t.tween_callback(_drop_banner.bind(card))


func _drop_banner(card: Control) -> void:
	if card.get_parent() == _banners:
		_banners.remove_child(card)
	card.queue_free()
	_place_overlay()


## A small framed crop of the card's art for banners, with the card's icon on its corner.
func _thumb(id: String, art_width := 52.0) -> Control:
	var frame := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PowerupLibrary.dark_color(id)
	style.set_corner_radius_all(9)
	style.set_border_width_all(2)
	style.border_color = AppTheme.INK
	style.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var art := TextureRect.new()
	var tex := PowerupCard.art(id)
	art.texture = tex if tex else PowerupLibrary.icon(id)
	art.custom_minimum_size = Vector2(art_width, roundf(art_width * 0.75))
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	if tex:
		# The card's icon on the corner, so the banner reads at a glance.
		var badge := TextureRect.new()
		badge.texture = PowerupLibrary.icon(id)
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.offset_left = -roundf(art_width * 0.35)
		badge.offset_top = -roundf(art_width * 0.35)
		badge.offset_right = 6.0
		badge.offset_bottom = 6.0
		art.add_child(badge)
	return frame


# --- Effects tray --------------------------------------------------------------------------------

## The header shows the title or the Effects button (when it isn't in the grid), never while
## targeting.
func _header_needed() -> bool:
	return not _prompt.visible and (_title.visible or (_effects_button.visible and _effects_button.get_parent() == _header))


## Short screens: the Effects button fills the width of its grid cell, centred in it.
func _place_effects_button() -> void:
	if _effects_button.get_parent() != _hand:
		return
	_effects_button.custom_minimum_size.x = _effects_cell.size.x
	_effects_button.add_theme_font_size_override("font_size", int(clampf(_effects_cell.size.x * 0.22, 11.0, 14.0)))
	_effects_button.size = _effects_button.get_combined_minimum_size()
	_effects_button.position = _effects_cell.position + Vector2(0.0, floorf((_effects_cell.size.y - _effects_button.size.y) / 2.0))


## In the grid the Effects button is a plain paper tile with slim padding, so it fits a small card's
## width in every theme; in the header it's the theme's own Ghost button.
func _style_effects_button(tile: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		if not tile:
			_effects_button.remove_theme_stylebox_override(state)
			continue
		var style := ProfileUi.box(AppTheme.PAPER.darkened(0.08) if state.begins_with("hover") or state == "pressed" else AppTheme.PAPER, 10, 2, AppTheme.INK)
		style.set_content_margin_all(4)
		_effects_button.add_theme_stylebox_override(state, style)
	_effects_button.add_theme_font_size_override("font_size", 15)  # The grid sizes its own to the cell.
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		if tile:
			_effects_button.add_theme_color_override(color, AppTheme.INK)
		else:
			_effects_button.remove_theme_color_override(color)


func _toggle_tray() -> void:
	_tray.visible = not _tray.visible
	if _tray.visible:
		_lower()
		_place_tray()
		AppTheme.pop_in(_tray)


## An effect chip: the card's icon and a short line. Hover or tap it to read the card's full rule
## under the chips.
func _chip(text: String, color: Color, id: String) -> PanelContainer:
	var pill := AppTheme.pill(text, color, Color.WHITE, 14)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var words := pill.get_child(0) as Label
	pill.remove_child(words)
	var row := AppTheme.hbox(6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if PowerupLibrary.has(id):
		var icon := TextureRect.new()
		icon.texture = PowerupLibrary.icon(id)
		icon.custom_minimum_size = Vector2(22, 22)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var rule := "%s: %s" % [PowerupLibrary.display_name(id), Lang.t(str(PowerupLibrary.info(id).get("desc", "")))]
		pill.tooltip_text = rule
		pill.mouse_filter = Control.MOUSE_FILTER_STOP
		pill.mouse_entered.connect(_show_rule.bind(rule))
		pill.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed:
				_show_rule(rule))
	row.add_child(words)
	pill.add_child(row)
	return pill


func _show_rule(rule: String) -> void:
	if _rule.text != rule:
		_rule.text = rule
		_rule.remove_theme_color_override("font_color")
		_rule.add_theme_color_override("font_color", AppTheme.INK)
		_place_tray()


func _refresh_chips() -> void:
	var chips := _chip_list()
	for chip in _chips.get_children():
		_chips.remove_child(chip)
		chip.queue_free()
	for c: Array in chips:
		_chips.add_child(_chip(c[0], c[1], str(c[2])))
	_effects_button.text = (Lang.t("Effects\n%d") if _effects_button.get_parent() == _hand else Lang.t("Effects %d")) % chips.size()
	_effects_button.visible = not chips.is_empty()
	_place_effects_button()
	if chips.size() > _chip_count and _effects_button.is_visible_in_tree():
		AppTheme.pop_in(_effects_button)
	_chip_count = chips.size()
	_header.visible = _header_needed()
	if chips.is_empty():
		_tray.visible = false
	elif _tray.visible:
		_place_tray()


## Standing intel and the effects in play, as [text, colour, card id] chips.
func _chip_list() -> Array:
	var chips: Array = []
	var intel := {}
	for entry: Variant in GameSession.intel():
		if entry is Dictionary:
			intel[str(entry.get("type"))] = entry  # The latest of each kind.
	if intel.has("insight"):
		chips.append([Lang.t("Officers left: %d") % int(intel["insight"].get("officers", 0)), AppTheme.BLUE, "insight"])
	if intel.has("flag_hunter"):
		chips.append([Lang.t("Flag: column %s") % _column(int(intel["flag_hunter"].get("x", 0))), AppTheme.PINK, "flag_hunter"])
	if intel.has("sonar_ping"):
		chips.append([Lang.t("Sonar: %d on your half") % int(intel["sonar_ping"].get("count", 0)), AppTheme.BLUE, "sonar_ping"])
	if intel.has("spy_alarm"):
		var alarm: bool = intel["spy_alarm"].get("alarm", false)
		chips.append(["Spy alarm!" if alarm else "No Spy nearby", AppTheme.RED if alarm else AppTheme.MINT, "spy_alarm"])
	if intel.has("radar_sweep"):
		chips.append(["Radar: General found!" if intel["radar_sweep"].get("found", false) else "Radar: no General", AppTheme.PURPLE, "radar_sweep"])
	if intel.has("code_breaker"):
		for card: Variant in intel["code_breaker"].get("cards", []):
			chips.append([Lang.t("They hold %s") % PowerupLibrary.display_name(str(card)), AppTheme.PURPLE, "code_breaker"])
	if intel.has("heat_map"):
		var counts: Array = intel["heat_map"].get("counts", [0, 0, 0])
		chips.append([Lang.t("Officers L/M/R: %d/%d/%d") % [int(counts[0]), int(counts[1]), int(counts[2])], AppTheme.BLUE, "heat_map"])
	if intel.has("census"):
		chips.append([Lang.t("Privates left: %d") % int(intel["census"].get("privates", 0)), AppTheme.BLUE, "census"])
	if intel.has("flag_sense"):
		chips.append([Lang.t("Flag: %d steps away") % int(intel["flag_sense"].get("steps", 0)), AppTheme.PINK, "flag_sense"])
	if intel.has("spy_catcher") and not intel["spy_catcher"].get("found", true):
		chips.append(["No hidden Spy", AppTheme.MINT, "spy_catcher"])
	if intel.has("hot_or_cold"):
		var spot: Dictionary = intel["hot_or_cold"]
		chips.append(["%s%d: %s" % [_column(int(spot.get("x", 0))), int(spot.get("y", 0)) + 1, "Flag near!" if spot.get("hot", false) else "no Flag near"],
			AppTheme.PINK if spot.get("hot", false) else AppTheme.MUTED, "hot_or_cold"])
	if intel.has("roll_call"):
		var roll: Dictionary = intel["roll_call"]
		chips.append([Lang.t("Gen %d / Off %d / Enl %d / Spy %d") % [int(roll.get("generals", 0)), int(roll.get("officers", 0)), int(roll.get("enlisted", 0)),
			int(roll.get("spies", 0))], AppTheme.BLUE, "roll_call"])
	if intel.has("card_counter"):
		var counts: Dictionary = intel["card_counter"].get("counts", {}) if intel["card_counter"].get("counts") is Dictionary else {}
		var held: Array = []
		for kind: String in PowerupLibrary.KINDS:
			if int(counts.get(kind, 0)) > 0:
				held.append("%d %s" % [int(counts[kind]), Lang.t(PowerupLibrary.KIND_LABELS[kind]).to_lower()])
		chips.append([Lang.t("They hold: %s") % (", ".join(held) if not held.is_empty() else Lang.t("nothing")), AppTheme.PURPLE, "card_counter"])
	if intel.has("graveyard_shift"):
		var fallen: Array = []
		for entry: Variant in intel["graveyard_shift"].get("pieces", []):
			if entry is Dictionary:
				fallen.append(str(entry.get("rank")))
		chips.append([Lang.t("Their fallen: %s") % ", ".join(fallen), AppTheme.MUTED, "graveyard_shift"])
	if intel.has("counter_surveillance"):
		chips.append([Lang.t("They know %d of yours") % intel["counter_surveillance"].get("pieces", []).size(), AppTheme.PURPLE, "counter_surveillance"])
	if intel.has("double_agent"):
		chips.append([Lang.t("Exposed: %d of yours") % intel["double_agent"].get("piece_ids", []).size(), AppTheme.RED, "double_agent"])
	if intel.has("survey"):
		var thirds: Array = intel["survey"].get("counts", [0, 0, 0])
		chips.append([Lang.t("Traps L/M/R: %d/%d/%d") % [int(thirds[0]), int(thirds[1]), int(thirds[2])], AppTheme.PURPLE, "survey"])
	if intel.has("foresight"):
		chips.append([Lang.t("Their next draw: %s") % PowerupLibrary.display_name(str(intel["foresight"].get("card", ""))), AppTheme.PURPLE, "foresight"])
	for kind: String in ["glimpse", "cards_on_the_table"]:
		if intel.has(kind):
			for card: Variant in intel[kind].get("cards", []):
				chips.append([Lang.t("Saw %s") % PowerupLibrary.display_name(str(card)), AppTheme.PURPLE, kind])
	var me := GameSession.my_side()
	var fx := GameSession.effects()
	var shown := {}
	for e: Variant in fx.get("mine", []):
		if not e is Dictionary:
			continue
		var type := str(e.get("type"))
		match type:
			"fortify":
				chips.append([Lang.t("Shield %s") % _turns(e), AppTheme.GOLD, type])
			"trench":
				chips.append([Lang.t("Dug in %s") % _turns(e), AppTheme.GOLD, type])
			"decoy":
				chips.append(["Decoy", AppTheme.PURPLE, type])
			"second_chance":
				chips.append(["2nd chance", AppTheme.MINT, type])
			"rally_cry":
				chips.append(["Rally ready", AppTheme.GOLD, type])
			"haste":
				chips.append(["Haste: dash 2", AppTheme.MINT, type])
			"quick_step":
				chips.append(["No clock", AppTheme.MINT, type])
			"time_extension":
				chips.append(["+%d s %s" % [int(e.get("seconds", 20)), _turns(e)], AppTheme.MINT, type])
			"smoke_screen":
				chips.append(["Smoke on" if e.get("active") else "Smoke armed", AppTheme.PURPLE, type])
			"chaos_order":
				chips.append(["Chaos armed", AppTheme.PURPLE, type])
			"counterspell":
				chips.append(["Counterspell set", AppTheme.PURPLE, type])
			"double_march":
				chips.append(["March: 2nd move" if e.get("first_piece_id") != null else "March: 2 moves", AppTheme.PINK, type])
			"freeze":
				chips.append([Lang.t("Froze one %s") % _turns(e), Color("5fc8ff"), type])
			"roadblock":
				chips.append([Lang.t("Roadblock %s") % _turns(e), AppTheme.PINK, type])
			"ceasefire":
				chips.append(["Ceasefire on them", AppTheme.PINK, type])
			"sabotage":
				chips.append([Lang.t("Sabotaging %s") % _turns(e), AppTheme.PINK, type])
			"time_squeeze":
				chips.append([Lang.t("Squeezing %s") % _turns(e), AppTheme.PINK, type])
			"jammer":
				chips.append(["Jammed them", AppTheme.PINK, type])
			"blitz", "time_steal":
				if str(e.get("side")) == me and not shown.has(type):
					shown[type] = true
					chips.append([Lang.t("Blitz %s") % _turns(e) if type == "blitz" else "+%d s %s" % [int(e.get("seconds", 10)), _turns(e)], AppTheme.YELLOW, type])
			"overclock":
				chips.append([Lang.t("Double time %s") % _turns(e), AppTheme.MINT, type])
			"time_bank":
				chips.append(["%+d s %s" % [int(e.get("seconds", 0)), _turns(e)], AppTheme.MINT if int(e.get("seconds", 0)) > 0 else AppTheme.YELLOW, type])
			"last_second":
				chips.append([Lang.t("Last Second %s") % _turns(e), AppTheme.MINT, type])
			"morale_boost":
				chips.append([Lang.t("Morale %s") % _turns(e), AppTheme.GOLD, type])
			"wiretap":
				chips.append([Lang.t("Wiretap: %d left") % int(e.get("left", 0)), AppTheme.PURPLE, type])
			"booby_trap":
				chips.append([Lang.t("Booby trap %s") % _turns(e), AppTheme.RED, type])
			"overwatch":
				chips.append([Lang.t("Lookout %s") % _turns(e), AppTheme.BLUE, type])
			"camouflage":
				chips.append([Lang.t("Camouflage %s") % _turns(e), AppTheme.MINT, type])
			"bunker":
				chips.append([Lang.t("Bunker %s") % _turns(e), AppTheme.GOLD, type])
			"hurry_up":
				chips.append(["Hurrying them", AppTheme.PINK, type])
			"radio_silence":
				chips.append([Lang.t("Silencing them %s") % _turns(e), AppTheme.PINK, type])
			"flood":
				chips.append([Lang.t("Flooded col %s") % _column(int(e.get("x", 0))), AppTheme.PINK, type])
			"barbed_wire":
				if not shown.has(type):
					shown[type] = true
					chips.append([Lang.t("Barbed wire %s") % _turns(e), AppTheme.PINK, type])
			"time_loan", "second_wind":
				chips.append(["%+d s %s" % [int(e.get("seconds", 0)), _turns(e)], AppTheme.MINT if int(e.get("seconds", 0)) > 0 else AppTheme.YELLOW, type])
			"last_stand":
				chips.append([Lang.t("Last stand %s") % _turns(e), AppTheme.GOLD, type])
			"rapid_fire":
				chips.append(["Rapid fire", AppTheme.GOLD, type])
			"red_tape":
				chips.append([Lang.t("Red tape on them %s") % _turns(e), AppTheme.PINK, type])
			"shield_wall":
				chips.append(["Shield wall", AppTheme.BLUE, type])
			"hold_the_line":
				chips.append(["Holding the line", AppTheme.BLUE, type])
			"high_ground":
				chips.append([Lang.t("High ground %s") % _turns(e), AppTheme.MINT, type])
			"static":
				chips.append([Lang.t("Static %s") % _turns(e), AppTheme.PURPLE, type])
			"vengeance":
				chips.append([Lang.t("Vengeance %s") % _turns(e), AppTheme.RED, type])
			"generals_presence":
				chips.append([Lang.t("Presence %s") % _turns(e), AppTheme.GOLD, type])
			"sleeper_agent":
				chips.append(["Sleeper agent", AppTheme.PURPLE, type])
			"clock_roulette", "lucky_wheel", "momentum_bonus":
				chips.append([Lang.t("%+d s next turn") % int(e.get("seconds", 0)), AppTheme.MINT if int(e.get("seconds", 0)) > 0 else AppTheme.YELLOW,
					"momentum" if type == "momentum_bonus" else type])
			"sudden_death":
				if not shown.has(type):
					shown[type] = true
					chips.append([Lang.t("Sudden death: %d s") % int(e.get("seconds", PowerupLibrary.SUDDEN_DEATH_SECONDS)), AppTheme.RED, type])
			"momentum":
				chips.append([Lang.t("Momentum %s") % _turns(e), AppTheme.GOLD, type])
			"mirror_clock":
				chips.append(["Mirror clock on them", AppTheme.PINK, type])
			"tariff":
				chips.append([Lang.t("Tariff on them %s") % _turns(e), AppTheme.PINK, type])
			"drill_sergeant":
				if not shown.has(type):
					shown[type] = true
					chips.append(["Drill Sergeant pins", AppTheme.PINK, type])
			"bounty":
				chips.append(["Bounty on a piece", AppTheme.GOLD, type])
			"padlock":
				chips.append([Lang.t("Locked their %s %s") % [PowerupLibrary.display_name(str(e.get("card", ""))), _turns(e)], AppTheme.PINK, type])
			"embargo":
				chips.append([Lang.t("Embargo on them %s") % _turns(e), AppTheme.PINK, type])
			"keep_out":
				if not shown.has(type):
					shown[type] = true
					chips.append(["Keep Out sign", AppTheme.YELLOW, "keep_out_sign"])
			"firewall":
				chips.append([Lang.t("Firewall %s") % _turns(e), AppTheme.MINT, type])
			"clear_signal":
				chips.append([Lang.t("Clear signal %s") % _turns(e), AppTheme.PURPLE, type])
			"lockbox":
				chips.append([Lang.t("Lockbox %s") % _turns(e), AppTheme.MINT, type])
			"insurance":
				chips.append(["Insured", AppTheme.MINT, type])
			"lucky_coin":
				chips.append(["Lucky coin", AppTheme.GOLD, type])
			"valor":
				chips.append(["Valor armed", AppTheme.GOLD, type])
			"chain_of_command":
				chips.append(["Chain of command", AppTheme.GOLD, type])
			"deep_cover":
				chips.append([Lang.t("Deep cover %s") % _turns(e), AppTheme.PURPLE, type])
			"royal_guard":
				chips.append([Lang.t("Royal guard %s") % _turns(e), AppTheme.GOLD, type])
			"mine_boots":
				chips.append([Lang.t("Mine boots %s") % _turns(e), AppTheme.MINT, type])
			"chess_clock", "speed_bet":
				chips.append([Lang.t("%+d s next turn") % int(e["seconds"]) if e.get("seconds") != null else (Lang.t("Chess clock on") if type == "chess_clock" else Lang.t("Speed bet on")),
					AppTheme.MINT if int(e.get("seconds", 1)) > 0 else AppTheme.YELLOW, type])
			"pressure_cooker":
				chips.append([Lang.t("Pressure on them %s") % _turns(e), AppTheme.PINK, type])
			"lunge", "knight_hop", "hit_and_run", "pontoon":
				chips.append([{"lunge": "Lunge: diagonal", "knight_hop": "Knight hop", "hit_and_run": "Hit and run", "pontoon": "Pontoon: cross barriers"}[type], AppTheme.MINT, type])
			"escort":
				chips.append(["Escort ready", AppTheme.MINT, type])
			"dig_in":
				chips.append(["Dug in: +2 cards", AppTheme.GOLD, type])
			"double_or_nothing":
				chips.append(["Double or nothing", AppTheme.GOLD, type])
			"resistance":
				chips.append([Lang.t("Resistance %s") % _turns(e), AppTheme.GOLD, type])
			"provoke":
				chips.append(["Provoked one", AppTheme.PINK, type])
			"supply_cache":
				chips.append([Lang.t("Supply cache %s") % _turns(e), AppTheme.GOLD, type])
			"spoils_of_war":
				chips.append([Lang.t("Spoils: %d left") % int(e.get("left", 0)), AppTheme.GOLD, type])
			"ice":
				if not shown.has(type):
					shown[type] = true
					chips.append([Lang.t("Ice patch %s") % _turns(e), Color("5fc8ff"), "ice_patch"])
			"barrage":
				chips.append(["Barrage incoming", AppTheme.RED, type])
			"no_retreat", "spy_patrol", "toll_booth":
				chips.append([Lang.t("%s on them %s") % [{"no_retreat": Lang.t("No retreat"), "spy_patrol": Lang.t("Spy patrol"), "toll_booth": Lang.t("Toll booth")}[type], _turns(e)], AppTheme.PINK, type])
			"fatigue", "tracer":
				chips.append(["%s %s" % ["Fatigue set" if type == "fatigue" else "Tracer on one", _turns(e)], AppTheme.PURPLE, type])
			"dead_mans_switch", "double_cross", "deflector", "intercept", "backfire", "mimicry", "battle_plan":
				chips.append(["%s %s" % [PowerupLibrary.display_name(type), _turns(e)], AppTheme.PURPLE, type])
			"lullaby":
				chips.append([Lang.t("Lullaby %s") % _turns(e), AppTheme.PINK, type])
			"bait":
				chips.append([Lang.t("Bait %s") % _turns(e), AppTheme.GOLD, type])
			"wildfire":
				if not shown.has(type):
					shown[type] = true
					chips.append([Lang.t("Wildfire %s") % _turns(e), AppTheme.RED, type])
			"adrenaline", "spotter", "escape_tunnel":
				chips.append(["%s %s" % [PowerupLibrary.display_name(type), _turns(e)], AppTheme.MINT, type])
			"investment":
				chips.append([Lang.t("Investment %s") % _turns(e), AppTheme.GOLD, type])
			"reserve":
				chips.append([Lang.t("Reserve: %s") % PowerupLibrary.display_name(str(e.get("card", ""))), AppTheme.GOLD, type])
			"rally_to_the_colors":
				chips.append([Lang.t("To the Colors %s") % _turns(e), AppTheme.GOLD, type])
			"ante":
				chips.append(["Ante pot: 2 cards", AppTheme.GOLD, type])
	for e: Variant in fx.get("opponent", []):
		if not e is Dictionary:
			continue
		var type := str(e.get("type"))
		match type:
			"freeze":
				chips.append([Lang.t("Frozen %s") % _turns(e), Color("5fc8ff"), type])
			"time_squeeze":
				chips.append([Lang.t("Squeezed %s") % _turns(e), AppTheme.RED, type])
			"sabotage":
				chips.append([Lang.t("Sabotaged %s") % _turns(e), AppTheme.RED, type])
			"jammer":
				chips.append(["Jammed", AppTheme.RED, type])
			"chaos_order":
				chips.append(["Chaos incoming!", AppTheme.RED, type])
			"smoke_screen":
				chips.append(["Smoke!", AppTheme.MUTED, type])
			"double_march":
				chips.append(["They march twice", AppTheme.RED, type])
			"roadblock":
				chips.append([Lang.t("Roadblock %s") % _turns(e), AppTheme.RED, type])
			"haste":
				chips.append(["Their haste", AppTheme.RED, type])
			"ceasefire":
				chips.append(["Ceasefire: no attacks", AppTheme.RED, type])
			"blitz", "time_steal":
				if str(e.get("side")) == me and not shown.has(type):
					shown[type] = true
					chips.append([Lang.t("Blitz %s") % _turns(e) if type == "blitz" else Lang.t("%d s stolen %s") % [absi(int(e.get("seconds", -10))), _turns(e)], AppTheme.RED, type])
			"overclock":
				chips.append(["Their double time", AppTheme.RED, type])
			"hurry_up":
				chips.append([Lang.t("Hurry up! %d s") % int(e.get("seconds", PowerupLibrary.HURRY_UP_SECONDS)), AppTheme.RED, type])
			"time_bank":
				chips.append(["Their time bank", AppTheme.MUTED, type])
			"last_second":
				chips.append(["Their Last Second", AppTheme.MUTED, type])
			"morale_boost":
				chips.append([Lang.t("Their morale %s") % _turns(e), AppTheme.RED, type])
			"bunker":
				chips.append([Lang.t("Their bunker %s") % _turns(e), AppTheme.RED, type])
			"radio_silence":
				chips.append([Lang.t("Radio silence %s") % _turns(e), AppTheme.RED, type])
			"flood":
				chips.append([Lang.t("Flood: col %s") % _column(int(e.get("x", 0))), AppTheme.RED, type])
			"barbed_wire":
				if not shown.has("their_wire"):
					shown["their_wire"] = true
					chips.append([Lang.t("Barbed wire %s") % _turns(e), AppTheme.RED, type])
			"second_wind":
				chips.append(["Their second wind", AppTheme.MUTED, type])
			"last_stand":
				chips.append([Lang.t("Their last stand %s") % _turns(e), AppTheme.RED, type])
			"rapid_fire":
				chips.append(["Their rapid fire", AppTheme.RED, type])
			"red_tape":
				chips.append([Lang.t("Red tape: 1 card %s") % _turns(e), AppTheme.RED, type])
			"shield_wall":
				chips.append(["Their shield wall", AppTheme.RED, type])
			"hold_the_line":
				chips.append(["Their back row is closed", AppTheme.RED, type])
			"high_ground":
				chips.append([Lang.t("Their high ground %s") % _turns(e), AppTheme.RED, type])
			"clock_roulette", "lucky_wheel", "momentum_bonus":
				chips.append([Lang.t("Their %+d s") % int(e.get("seconds", 0)), AppTheme.MUTED, "momentum" if type == "momentum_bonus" else type])
			"sudden_death":
				if str(e.get("side")) == me:
					chips.append([Lang.t("Sudden death: %d s") % int(e.get("seconds", PowerupLibrary.SUDDEN_DEATH_SECONDS)), AppTheme.RED, type])
			"momentum":
				chips.append([Lang.t("Their momentum %s") % _turns(e), AppTheme.RED, type])
			"mirror_clock":
				chips.append([Lang.t("Mirror clock: %d s") % int(e["seconds"]) if e.get("seconds") != null else Lang.t("Mirror clock on you"), AppTheme.RED, type])
			"tariff":
				chips.append([Lang.t("Tariff: -%d s a card %s") % [int(e.get("seconds", 10)), _turns(e)], AppTheme.RED, type])
			"drill_sergeant":
				if not shown.has("their_drill"):
					shown["their_drill"] = true
					chips.append(["Pinned: no attacks", AppTheme.RED, type])
			"bounty":
				chips.append(["Bounty on your piece", AppTheme.RED, type])
			"padlock":
				chips.append([Lang.t("%s locked %s") % [PowerupLibrary.display_name(str(e.get("card", ""))), _turns(e)], AppTheme.RED, type])
			"embargo":
				chips.append([Lang.t("Embargo %s") % _turns(e), AppTheme.RED, type])
			"keep_out":
				if not shown.has("their_sign"):
					shown["their_sign"] = true
					chips.append(["Their Keep Out sign", AppTheme.YELLOW, "keep_out_sign"])
			"firewall":
				chips.append([Lang.t("Their firewall %s") % _turns(e), AppTheme.RED, type])
			"chess_clock", "speed_bet":
				chips.append([Lang.t("Their %s") % PowerupLibrary.display_name(type), AppTheme.MUTED, type])  # Card names stay as they are.
			"pressure_cooker":
				if str(e.get("side")) == me:
					chips.append([Lang.t("Pressure: %d s %s") % [int(e.get("seconds", 0)), _turns(e)], AppTheme.RED, type])
			"lunge", "knight_hop", "hit_and_run", "pontoon", "escort", "dig_in", "resistance", "spoils_of_war", "rally_to_the_colors":
				chips.append([Lang.t("Their %s") % PowerupLibrary.display_name(type).to_lower(), AppTheme.RED, type])
			"provoke":
				chips.append(["Provoked: attack only", AppTheme.RED, type])
			"supply_cache":
				chips.append(["Supply cache up", AppTheme.GOLD, type])
			"ice":
				if not shown.has("their_ice"):
					shown["their_ice"] = true
					chips.append([Lang.t("Their ice %s") % _turns(e), Color("5fc8ff"), "ice_patch"])
			"barrage":
				chips.append(["Barrage incoming!", AppTheme.RED, type])
			"no_retreat":
				chips.append([Lang.t("No retreat %s") % _turns(e), AppTheme.RED, type])
			"spy_patrol":
				chips.append([Lang.t("Spy patrol %s") % _turns(e), AppTheme.RED, type])
			"toll_booth":
				chips.append([Lang.t("Toll booth %s") % _turns(e), AppTheme.RED, type])
			"lullaby":
				chips.append([Lang.t("One asleep %s") % _turns(e), AppTheme.RED, type])
			"bait":
				chips.append(["Their bait", AppTheme.YELLOW, type])
			"wildfire":
				if not shown.has("their_fire"):
					shown["their_fire"] = true
					chips.append(["Fire spreading", AppTheme.RED, type])
			"ante":
				chips.append(["Ante pot: 2 cards", AppTheme.GOLD, type])
	var counts := {"mine": 0, "quicksand": 0, "tripwire": 0, "spring": 0, "pit": 0}
	for m: Variant in GameSession.my_mines():
		if m is Dictionary:
			var kind := str(m.get("kind", "mine"))
			counts[kind if counts.has(kind) else "mine"] += 1
	if counts["mine"] > 0:
		chips.append([Lang.t("Mines: %d") % counts["mine"], AppTheme.RED, "mine_field"])
	if counts["quicksand"] > 0:
		chips.append([Lang.t("Quicksand: %d") % counts["quicksand"], AppTheme.BRONZE, "quicksand"])
	if counts["tripwire"] > 0:
		chips.append([Lang.t("Tripwires: %d") % counts["tripwire"], AppTheme.PURPLE, "tripwire"])
	if counts["spring"] > 0:
		chips.append([Lang.t("Springs: %d") % counts["spring"], AppTheme.MINT, "spring_trap"])
	if counts["pit"] > 0:
		chips.append([Lang.t("Pits: %d") % counts["pit"], AppTheme.BRONZE, "pitfall"])
	return chips


func _turns(effect: Dictionary) -> String:
	return "(%d)" % int(effect["turns_left"]) if effect.get("turns_left") != null else ""


func _column(x: int) -> String:
	return COLUMN_LETTERS[clampi(x, 0, COLUMN_LETTERS.length() - 1)]


func _toast(text: String, color: Color) -> void:
	if _hud and _hud.ui:
		_hud.ui.toast(text, color)
