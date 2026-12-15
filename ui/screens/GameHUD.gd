extends Screen
## In-match HUD. Kept to the screen edges so it never covers the board: player chips and a turn
## banner on top, setup/resign buttons bottom-right, the hovered piece's rank bottom-centre, and
## the end-of-match card (with Rematch in online games). Tap the opponent's chip for their player
## card (add friend, block, report).

var _you: PanelContainer
var _them: PanelContainer
var _turn: PanelContainer
var _status: Label
var _setup_row: BoxContainer  # Shuffle and Ready: stacked in landscape, side by side in portrait.
var _resign: Button
var _hint: PanelContainer
var _pulse: Tween
var _actions: VBoxContainer  # Whichever holds the action buttons now: _column or _bar.
var _column: VBoxContainer  # Landscape: a narrow column in the top-right corner.
var _bar: VBoxContainer  # Portrait: rows of buttons along the bottom edge.
var _bar_row: HBoxContainer
var _top: HBoxContainer
var _chip_row: HBoxContainer  # Portrait, when the top bar is full: the player chips, under it.
var _center: VBoxContainer
var _portrait := false
var _clips_button: Button
var _menu_button: Button
var _reset_view: Button  # Centres the view; lit while the player has zoomed, panned or turned the board.
var _simple_button: Button  # Simple view on or off; lit while it's on.
var _view_tools: BoxContainer  # The two view buttons.
var _taunt_button: Button
var _taunt_menu: VBoxContainer
var _taunt_sheet: Control  # The taunts as a sheet (landscape phones), while it's open.
var _reels_for := 0  # The practice game whose dealt hand was last revealed (PowerupReels).
var _last_info: Dictionary = {}  # The finished match's game-over info (result card and recap).
var _recap_run := 0  # Bumped to cancel a running "Watch all".
var _last_status := ""  # The match status at the last refresh (to tell how a match ended up cancelled).
var _cancel_card_for := -1  # The match whose "cancelled" card was shown.
var _slots: Dictionary = {}  # HudRegistry slot name -> container
var _refit_queued := false
var _offline: PanelContainer  # "No connection: reconnecting..." under the status line.
var _auto_sent_for := -1  # The match whose setup clock ran out on us (its army went as it stood).
var _told_deployed := -1  # The match where we said the server set out the player's army.

const TAUNT_TILE_WIDTH := 270.0  ## Taunt tiles in the menu: wide enough for whole names.
const CHIP_MIN_TEXT := 56.0  ## The You and Opponent chips' narrowest text (a few letters and "...").


func _ready() -> void:
	var top := AppTheme.hbox(10)
	_top = top
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 12)
	top.offset_left = 12
	top.offset_right = -12
	add_child(top)
	_menu_button = AppTheme.button("Menu", "Ghost", _ask_leave, 46)
	top.add_child(_menu_button)
	_clips_button = AppTheme.button("Clips: ON", "Ghost", _toggle_clips, 46)
	top.add_child(_clips_button)
	_you = AppTheme.pill("You", AppTheme.BLUE)
	top.add_child(_you)
	top.add_child(AppTheme.spacer())
	_them = AppTheme.pill("Opponent", AppTheme.PINK)
	_them.mouse_filter = Control.MOUSE_FILTER_STOP
	_them.gui_input.connect(_on_them_input)
	top.add_child(_them)
	_chip_row = AppTheme.hbox(8)
	add_child(_chip_row)

	var center := AppTheme.vbox(8)  # Room for the status line's thick outline and any theme font's tails.
	_center = center
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
	center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(center)
	_turn = AppTheme.pill("SETUP", AppTheme.YELLOW, AppTheme.INK, 26)
	_turn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER  # Its own width, not the widest widget's under it.
	center.add_child(_turn)
	_status = AppTheme.label("", "", 18, Color.WHITE)
	_status.add_theme_color_override("font_outline_color", AppTheme.INK)
	_status.add_theme_constant_override("outline_size", 8)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_status)
	_offline = AppTheme.pill("No connection: reconnecting...", AppTheme.RED, Color.WHITE, 16)
	_offline.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_offline.visible = false
	center.add_child(_offline)

	var corner := AppTheme.vbox(10)
	_actions = corner
	_column = corner
	add_child(corner)
	_setup_row = BoxContainer.new()
	_setup_row.vertical = true
	_setup_row.add_theme_constant_override("separation", 8)
	_setup_row.add_child(AppTheme.button("Shuffle", "Accent", func() -> void: ui.game.shuffle_formation(), 54))
	_setup_row.add_child(AppTheme.button("Ready!", "Primary", _ready_up, 54))
	corner.add_child(_setup_row)
	_resign = AppTheme.button("Resign", "Danger", _ask_resign, 46)
	corner.add_child(_resign)
	_taunt_button = AppTheme.button("Taunt!", "Accent", _toggle_taunt_menu, 50)
	corner.add_child(_taunt_button)
	corner.move_child(_taunt_button, 0)
	_taunt_menu = AppTheme.vbox(6)
	_taunt_menu.visible = false
	corner.add_child(_taunt_menu)
	corner.move_child(_taunt_menu, 1)

	_hint = AppTheme.pill("", AppTheme.INK)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 18)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.visible = false
	add_child(_hint)

	_bar = AppTheme.vbox(8)
	_bar.alignment = BoxContainer.ALIGNMENT_END
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	_bar_row = AppTheme.hbox(8)
	_bar.add_child(_bar_row)

	_view_tools = BoxContainer.new()
	_view_tools.add_theme_constant_override("separation", 10)
	add_child(_view_tools)
	_reset_view = ViewResetButton.make(func() -> void: ui.game.rig.reset_view())
	_view_tools.add_child(_reset_view)
	_simple_button = ViewResetButton.make(_toggle_simple, 48.0, "board", "Simple view: a flat board seen from above")
	_view_tools.add_child(_simple_button)

	_build_slots(top, center, corner)
	get_viewport().size_changed.connect(_layout)
	_layout()

	GameSession.turn_changed.connect(_refresh)
	GameSession.match_loaded.connect(func(_view: Dictionary) -> void:
		_refresh()
		Ads.prepare()  # Android, free players: the after-game ad loads while they play.
		_reveal_hand.call_deferred())  # Once UIRoot has shown the HUD.
	GameSession.status_message.connect(func(text: String) -> void: _status.text = text)
	GameSession.move_rejected.connect(func(_id: String, message: String) -> void: ui.toast(message, AppTheme.RED))
	GameSession.game_over.connect(_on_game_over)
	GameSession.taunt_received.connect(_on_taunt)
	GameSession.connection_changed.connect(_on_connection)
	GameSession.setup_time_up.connect(_auto_ready)


## Containers where feature modules' widgets (HudRegistry) live, then the widgets themselves.
func _build_slots(top: HBoxContainer, center: VBoxContainer, corner: VBoxContainer) -> void:
	var top_left := AppTheme.hbox(10)
	top.add_child(top_left)
	top.move_child(top_left, 2)  # After Menu and Clips.
	var right := AppTheme.vbox(10)
	corner.add_child(right)
	corner.move_child(right, 0)
	var left := AppTheme.vbox(10)
	left.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	left.offset_top = 84.0
	add_child(left)
	var bottom_left := AppTheme.vbox(8)
	bottom_left.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	bottom_left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom_left.alignment = BoxContainer.ALIGNMENT_END
	add_child(bottom_left)
	var bottom_center := AppTheme.hbox(10)
	bottom_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 70)
	bottom_center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom_center.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(bottom_center)
	_slots = {"top_left": top_left, "top_center": center, "left": left, "right": right,
		"bottom_left": bottom_left, "bottom_center": bottom_center}
	for holder: Control in [center, left, top]:
		holder.minimum_size_changed.connect(_refit_soon)
	for entry: Dictionary in HudRegistry.widgets:
		var widget: Control = entry["script"].new()
		_slots[entry["slot"]].add_child(widget)
		if widget.has_method("setup"):
			widget.call("setup", self)


func open(_args: Dictionary) -> void:
	if not ui.game.board.hover_changed.is_connected(_on_hover):
		ui.game.board.hover_changed.connect(_on_hover)
	if not ui.game.rig.view_moved.is_connected(_on_view_moved):
		ui.game.rig.view_moved.connect(_on_view_moved)
	ViewResetButton.set_lit(_reset_view, ui.game.rig.is_moved())
	ViewResetButton.set_lit(_simple_button, ui.game.simple_view)
	_fit_simple.call_deferred()
	ui.game.board.clash_presenter = _present_clash
	_clips_button.text = "Clips: ON" if ui.setting("clash_clips", true) else "Clips: OFF"
	_last_info = {}
	_offline.visible = GameSession.kind == GameSession.Kind.ONLINE and not GameSession.connected
	_refresh()


func close() -> void:
	if _pulse:
		_pulse.kill()
	ui.game.board.clash_presenter = Callable()


func _refresh() -> void:
	if not GameSession.has_match():
		return
	var view := GameSession.match_view
	var my_side := GameSession.my_side()
	var players: Dictionary = view.get("players", {}) if view.get("players") is Dictionary else {}
	_set_pill(_you, _player_label(players.get(my_side), "You"), AppTheme.BLUE)
	_set_pill(_them, _player_label(players.get(Ranks.opponent(my_side)), "Waiting..."), AppTheme.PINK)

	var status := GameSession.status()
	if status == "cancelled" and visible and _cancel_card_for != GameSession.match_id():
		_cancel_card_for = GameSession.match_id()
		_show_cancelled_card(_last_status)
	_last_status = status
	var opponent: Variant = players.get(Ranks.opponent(my_side))
	_them.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _card_user(opponent).size() > 0 else Control.CURSOR_ARROW
	_setup_row.visible = status in ["waiting", "setup"]
	_resign.visible = status in ["waiting", "setup", "active"]
	_taunt_button.visible = status in ["setup", "active"]
	if not _taunt_button.visible:
		_taunt_menu.visible = false
	_resign.text = "Leave" if status in ["waiting", "setup"] else "Resign"
	_stack_bottom.call_deferred()
	match status:
		"waiting":
			_set_turn("WAITING FOR OPPONENT", AppTheme.YELLOW, AppTheme.INK, false)
		"setup":
			var ready: bool = view.get("setup_ready", {}).get(my_side, false)
			_set_turn("READY! WAITING..." if ready else "ARRANGE YOUR ARMY", AppTheme.YELLOW, AppTheme.INK, false)
		"active":
			if GameSession.is_my_turn():
				_set_turn("YOUR TURN", AppTheme.PINK, Color.WHITE, true)
			else:
				_set_turn("OPPONENT'S TURN", AppTheme.BLUE, Color.WHITE, false)
			_tell_deployed()
		"finished":
			_set_turn("GAME OVER", AppTheme.PURPLE, Color.WHITE, false)
		"cancelled":
			_set_turn("CANCELLED", AppTheme.MUTED, Color.WHITE, false)
	_refit_soon()


## Landscape: the action buttons form a narrow column in the top-right corner, beside the board's
## far (narrower) rows. Portrait phones: they become rows along the bottom edge (leaving the corner
## to the chat button), the powerup icons sit just above them, and the top bar drops Clips (it's
## in Settings) so the player chips fit.
func _layout() -> void:
	var screen := SafeArea.size(self)
	_portrait = screen.x < screen.y
	var short := not _portrait and screen.y < 560.0  # Landscape phones: little height to spare.
	_clips_button.visible = not _portrait and not short
	for pill: PanelContainer in [_you, _them]:
		var label := pill.get_child(0) as Label
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.custom_minimum_size.x = CHIP_MIN_TEXT  # _fit_top() / _share_bar_chips() widen them to the room there is.
		label.add_theme_font_size_override("font_size", 15 if _portrait else 18)
		AppTheme.fit_label(label, 15)  # A long name steps its text down before it ends in "...".
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _portrait else Control.SIZE_SHRINK_BEGIN
	_fit_turn()
	_menu_button.add_theme_font_size_override("font_size", 20 if _portrait else 24)
	for b: Control in [_taunt_button, _resign] + _setup_row.get_children():
		b.custom_minimum_size.y = 44.0 if short else 0.0
	_place_center()
	if _portrait:
		_setup_row.vertical = false
		for node: Node in [_taunt_menu, _setup_row]:
			node.reparent(_bar, false)
		_bar.move_child(_taunt_menu, 0)
		_bar.move_child(_setup_row, 1)
		for node: Node in [_taunt_button, _resign]:
			node.reparent(_bar_row, false)
		_bar.move_child(_bar_row, _bar.get_child_count() - 1)
		for b: Control in [_taunt_button, _resign] + _setup_row.get_children():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 12)
		_bar.offset_left = 12.0
		_bar.offset_right = -(_chat_buttons_width() + 24.0)  # The chat buttons own the bottom-right corner.
		_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_bar.visible = true
		_actions = _bar
		_column.visible = _column.get_child(0).get_child_count() > 0
	else:
		_setup_row.vertical = true
		var order: Array[Node] = [_taunt_button, _taunt_menu, _setup_row, _resign]
		for i in order.size():
			order[i].reparent(_column, false)
			_column.move_child(order[i], i + 1)  # After the "right" widget slot.
		for b: Control in [_taunt_button, _resign] + _setup_row.get_children():
			b.size_flags_horizontal = Control.SIZE_FILL
		_bar.visible = false
		_column.visible = true
		_actions = _column
		_column.custom_minimum_size.x = 150.0
		_column.alignment = BoxContainer.ALIGNMENT_BEGIN
		_column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
		_column.offset_top = 72.0 if short else 84.0
		_column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_column.grow_vertical = Control.GROW_DIRECTION_END
	_stack_bottom.call_deferred()
	_fit_column.call_deferred()


## Containers placed by their minimum size grow with their content but never shrink back by
## themselves (a slot stayed 641 px wide on a 381 px phone after its content shrank): re-place them
## whenever what's inside changes size.
func _refit_soon() -> void:
	if not _refit_queued:
		_refit_queued = true
		_refit.call_deferred()


func _refit() -> void:
	_refit_queued = false
	if not is_inside_tree():
		return
	_place_center()
	_stack_bottom()
	_fit_column()


## The turn banner (with the top_center widgets under it): centred under the top bar in portrait;
## in landscape level with it, between the player chips, which give up width (ending in "...") so
## the banner never covers them. When even a short chip won't fit beside it, it moves under the bar.
##
## Portrait: when the top bar has no room left for the chips (online, with voice chat), they get a
## row of their own under it, and the banner goes under that.
func _place_center() -> void:
	var bar_bottom := _top.offset_top + _top.get_combined_minimum_size().y
	var top := 74.0 if _portrait else 12.0
	_place_chips(_portrait and _chips_need_row())
	if _portrait and _you.get_parent() == _top:
		_share_bar_chips()
	if _chip_row.get_child_count() > 0:
		_chip_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 12)
		_chip_row.offset_top = bar_bottom + 6.0
		_chip_row.offset_bottom = _chip_row.offset_top + _chip_row.get_combined_minimum_size().y
		top = _chip_row.offset_bottom + 8.0
	elif not _portrait and not _fit_top():
		top = bar_bottom + 6.0
		_share_bar_chips()  # The banner went under the bar: the chips share the bar's room (a long language's buttons).
	_wrap_status()
	_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, int(top))
	_center.grow_horizontal = Control.GROW_DIRECTION_BOTH


## Landscape: a status line too long for the room between the action column in the top-right
## corner and its mirror on the left (a narrow phone, a wide theme font) wraps onto a second line
## instead of running under the column's buttons. Portrait: one too wide for the screen wraps too.
func _wrap_status() -> void:
	var screen := SafeArea.size(self)
	var room := floorf(screen.x - 24.0)
	if not _portrait:
		var column_left := screen.x + _column.offset_right - _column.get_combined_minimum_size().x
		room = floorf(2.0 * (column_left - 10.0 - screen.x / 2.0))
	var font := _status.get_theme_font("font")
	var natural := font.get_string_size(Lang.t(_status.text), HORIZONTAL_ALIGNMENT_LEFT, -1, _status.get_theme_font_size("font_size")).x
	var wrap := room > 120.0 and natural > room
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	_status.custom_minimum_size.x = room if wrap else 0.0


## Whether the top bar's buttons and widgets leave less than a readable width for the two chips.
func _chips_need_row() -> bool:
	# The chips may use the bar's right margin (as they always have on phones).
	return _chip_room() - _top.offset_right < _chip_padding(_you) + _chip_padding(_them) + 2.0 * CHIP_MIN_TEXT


## The width the top bar leaves the two chips (with their padding), beside its buttons and widgets.
func _chip_room() -> float:
	var sep := float(_top.get_theme_constant("separation"))
	var used := 0.0
	var count := 0
	for child in _top.get_children():
		if child is Control and (child as Control).visible and child != _you and child != _them:
			used += (child as Control).get_combined_minimum_size().x
			count += 1
	return SafeArea.size(self).x - _top.offset_left + _top.offset_right - used - sep * (count + 1)


## A chip's width around its text (the pill's margins).
func _chip_padding(pill: PanelContainer) -> float:
	return pill.get_combined_minimum_size().x - (pill.get_child(0) as Label).get_combined_minimum_size().x


## A chip's text at its full width.
func _chip_text_width(pill: PanelContainer) -> float:
	var label := pill.get_child(0) as Label
	return label.get_theme_font("font").get_string_size(Lang.t(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x + 2.0


## Chips in the top bar with the banner under it (portrait, or a crowded landscape bar): they share
## its leftover width by what they say, so a short "You" keeps just its own width and a long name
## ("Rookie AI", a username with its rank) gets the rest, instead of both getting half and the name
## ending in "...".
func _share_bar_chips() -> void:
	var room := _chip_room() - _chip_padding(_you) - _chip_padding(_them)
	var natural := {_you: _chip_text_width(_you), _them: _chip_text_width(_them)}
	var want := natural.duplicate()
	if want[_you] + want[_them] > room:
		var half := room / 2.0
		if want[_you] <= half:
			want[_them] = room - want[_you]
		elif want[_them] <= half:
			want[_you] = room - want[_them]
		else:
			want = {_you: half, _them: half}
	for pill: PanelContainer in [_you, _them]:
		# Never narrower than a few letters and "...", or than all of a shorter text.
		(pill.get_child(0) as Label).custom_minimum_size.x = maxf(floorf(want[pill]), minf(natural[pill], CHIP_MIN_TEXT))


## Moves the chips into the top bar (after the top_left widgets) or into their own row.
func _place_chips(own_row: bool) -> void:
	var holder := _chip_row if own_row else _top
	if _you.get_parent() == holder:
		return
	_you.reparent(holder, false)
	_them.reparent(holder, false)
	if not own_row:
		_top.move_child(_you, _slots["top_left"].get_index() + 1)
		_top.move_child(_them, _top.get_child_count() - 1)


## Landscape: sizes the You and Opponent chips to the room left and right of the turn banner.
## Returns false when a chip can't keep even a few letters there.
func _fit_top() -> bool:
	var screen := SafeArea.size(self)
	var wide := _turn.get_combined_minimum_size().x * 1.08  # Its pulse grows it 8 %.
	# The status line under it ("Arrange your formation...") when it comes down level with the chips
	# (a theme with a shorter banner, a thick outline): the chips leave room for it too.
	var status_top := 12.0 + _turn.get_combined_minimum_size().y + _center.get_theme_constant("separation") \
		- _status.get_theme_constant("outline_size") / 2.0
	if _status.text != "" and status_top < _top.offset_top + _top.get_combined_minimum_size().y:
		wide = maxf(wide, _status.get_combined_minimum_size().x)
	var half := wide / 2.0 + 10.0
	var sep := float(_top.get_theme_constant("separation"))
	var you_x := _top.offset_left
	for child in _top.get_children():
		if child == _you:
			break
		if child is Control and (child as Control).visible:
			you_x += (child as Control).get_combined_minimum_size().x + sep
	var rooms := {_you: screen.x / 2.0 - half - you_x, _them: screen.x + _top.offset_right - (screen.x / 2.0 + half)}
	var fits := true
	for pill: PanelContainer in [_you, _them]:
		var label := pill.get_child(0) as Label
		var padding := pill.get_combined_minimum_size().x - label.get_combined_minimum_size().x
		var font := label.get_theme_font("font")
		var natural := font.get_string_size(Lang.t(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x + 2.0
		var room := floorf(float(rooms[pill]) - padding)
		if room < 48.0:
			fits = false
		label.custom_minimum_size.x = clampf(room, 48.0, maxf(natural, 48.0)) if room >= 48.0 else minf(natural, 140.0)
	return fits


## How far down the top bar and the turn banner (with the clock under it) reach, in HUD
## coordinates: overlays that must not hide them start below this.
func top_reserved() -> float:
	var bottom := maxf(_top.get_global_rect().end.y, _center.get_global_rect().end.y)
	return maxf(bottom, _chip_row.get_global_rect().end.y) if _chip_row.get_child_count() > 0 else bottom


## Landscape: how far down the action column in the top-right corner reaches (0 in portrait, where
## the actions are rows along the bottom).
func right_reserved() -> float:
	return _column.get_global_rect().end.y if _column.visible and not _portrait else 0.0


## Landscape: the action column in the top-right corner ends above the chat buttons in the
## bottom-right one. On short screens (a 740x330 phone) its buttons, as tall as the theme's font
## makes them, could run onto those: then the gaps close up and the text gets smaller until it fits.
func _fit_column() -> void:
	var buttons: Array = [_taunt_button, _resign] + _setup_row.get_children()
	if _portrait or not _column.visible:
		for node: Control in buttons:
			node.remove_theme_font_size_override("font_size")
		_setup_row.add_theme_constant_override("separation", 8)
		return
	var room := _chat_buttons_top() - 10.0 - (_column.get_global_rect().position.y if _column.size.y > 0.0 else _column.offset_top)
	for step: int in 4:
		for node: Control in buttons:
			if step == 0:
				node.remove_theme_font_size_override("font_size")
			else:
				node.add_theme_font_size_override("font_size", [0, 21, 19, 17][step])
				node.custom_minimum_size.y = minf(node.custom_minimum_size.y, 40.0)
		_column.add_theme_constant_override("separation", 10 if step == 0 else 6)
		_setup_row.add_theme_constant_override("separation", 8 if step == 0 else 6)
		var height := 0.0
		var shown := 0
		for child in _column.get_children():
			if child is Control and (child as Control).visible and child != _taunt_menu:  # The open menu sizes itself.
				height += (child as Control).get_combined_minimum_size().y
				shown += 1
		height += _column.get_theme_constant("separation") * maxi(shown - 1, 0)
		if height <= room:
			return


## Where the match chat's buttons in the bottom-right corner begin, from the top of the screen.
func _chat_buttons_top() -> float:
	var screen := SafeArea.size(self)
	var holder: Control = _slots.get("bottom_left")
	if holder:
		for child in holder.get_children():
			var toggle: Variant = child.get("_toggle")
			if toggle is Control:
				var buttons := (toggle as Control).get_parent_control()
				if buttons.is_visible_in_tree() and buttons.size.y > 0.0:
					return buttons.get_global_rect().position.y
				return screen.y - 16.0 - buttons.get_combined_minimum_size().y
	return screen.y - 72.0


## Width of the match chat's buttons in the bottom-right corner (MatchChat places itself there).
func _chat_buttons_width() -> float:
	var holder: Control = _slots.get("bottom_left")
	if holder:
		for child in holder.get_children():
			var toggle: Variant = child.get("_toggle")
			if toggle is Control:
				var buttons := (toggle as Control).get_parent_control()
				return maxf(buttons.size.x, buttons.get_combined_minimum_size().x)
	return 72.0


func _on_view_moved(moved: bool) -> void:
	ViewResetButton.set_lit(_reset_view, moved)


## Practice with random powerups (always, for guests): the dealt hand is revealed with a spin of
## the reels as the game starts, while the player arranges their army, once per game. Not in Boot
## Camp. (The hand joins the match view when the battle begins; practice deals it at the start.)
func _reveal_hand() -> void:
	if GameSession.kind != GameSession.Kind.PRACTICE or GameSession.practice_mode != PowerupLibrary.MODE_RANDOM 			or GameSession.tutorial != null or GameSession.status() != "setup" or not visible:
		return
	var game: Variant = GameSession.get("_arbiter")
	if not game is LocalArbiter or (game as Object).get_instance_id() == _reels_for:
		return
	_reels_for = (game as Object).get_instance_id()
	var ids: Array = (game as LocalArbiter).loadouts.get(GameSession.my_side(), [])
	if not ids.is_empty():
		PowerupReels.open(ui, ids)


## Simple view on or off. Turning it on explains it first (until the player says not to).
func _toggle_simple() -> void:
	var on := not ui.game.simple_view
	if on and not bool(ui.setting("simple_view_told", false)):
		_explain_simple()
		return
	_set_simple(on)


func _set_simple(on: bool) -> void:
	ui.game.set_simple_view(on)
	ui.set_setting("simple_view", on)
	ViewResetButton.set_lit(_simple_button, on)


## What Simple view changes, before it's turned on. Landscape phones: the points sit beside the
## heading and buttons; elsewhere under them. The points scroll if the screen is too short.
func _explain_simple() -> void:
	var short := AppTheme.short_screen(self)
	var card := AppTheme.card()
	AppTheme.set_card_padding(card, short or UiScale.narrow(self))
	var columns := BoxContainer.new()
	columns.vertical = not short
	columns.add_theme_constant_override("separation", 20 if short else 14)
	card.add_child(columns)
	var box := AppTheme.vbox(12 if short else 14)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(box)
	var head := AppTheme.hbox(12)
	var glyph := TileIcon.new("board", Vector2(38, 38) if short else Vector2(44, 44))
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(glyph)
	var title := AppTheme.label("Simple view", "HeadingLabel", 24 if short else 28)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	box.add_child(head)
	box.add_child(ProfileUi.wrap("The board seen flat from straight above, for focused play.", 17 if short else 18))
	var points := AppTheme.vbox(10 if short else 14)
	for line: String in ["Plain cards with the ranks face up, in your board's colours.",
			"No arena, toppers, decors, auras or flashy moves and effects.",
			"Drag to move around; pinch or scroll to zoom.",
			"Only you see it. Your opponent still sees your full look."]:
		var row := AppTheme.hbox(10)
		var dot := TileIcon.new("check", Vector2(22, 22))
		dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(dot)
		var words := ProfileUi.wrap(line, 16 if short else 17, AppTheme.MUTED)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		points.add_child(row)
	var body := AppTheme.dialog_body(points)
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if short:
		columns.add_child(body)
	else:
		box.add_child(body)
	var remember := CheckButton.new()
	remember.text = "Don't show this again"
	remember.add_theme_font_size_override("font_size", 16 + AppTheme.text_boost_for(16))  # (Not an AppTheme.button.)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		remember.add_theme_color_override(color, AppTheme.INK)
	box.add_child(remember)
	var buttons := AppTheme.hbox(12)
	var cancel := AppTheme.button("Cancel", "Ghost", ui.close_dialog, 50)
	var go := AppTheme.button("Turn it on", "Primary", func() -> void:
		if remember.button_pressed:
			ui.set_setting("simple_view_told", true)
		ui.close_dialog()
		_set_simple(true), 50)
	for b: Button in [cancel, go]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(b)
	box.add_child(buttons)
	ProfileUi.overlay(ui, card, 780.0 if short else 460.0)


## What sits above the bottom edge: in portrait the powerup icons and the hovered piece's name go
## above the action rows; in landscape the name pill hugs the bottom edge.
func _stack_bottom() -> void:
	var left: Control = _slots.get("left")
	if left == null:
		return
	if _portrait:
		_bar.offset_right = -(_chat_buttons_width() + 24.0)
		var above := _bar.get_combined_minimum_size().y + 12.0 + 12.0
		left.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, above)
		left.grow_horizontal = Control.GROW_DIRECTION_BOTH
		left.grow_vertical = Control.GROW_DIRECTION_BEGIN
		var hint_gap := above + (left.get_combined_minimum_size().y + 10.0 if left.get_child_count() > 0 and left.get_child(0).visible else 0.0)
		_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, hint_gap)
		# Portrait: side by side in the bottom-right corner, above the powerup cards (level with
		# the hovered piece's name in the middle).
		_view_tools.vertical = false
		_view_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
		_view_tools.offset_bottom = -hint_gap
		_view_tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_view_tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		# Landscape: bottom-left, side by side (the powerups own the top-left, the chat the bottom-right).
		_view_tools.vertical = false
		_view_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
		_view_tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
		left.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)
		left.offset_top = 72.0 if SafeArea.size(self).y < 560.0 else 84.0
		left.grow_horizontal = Control.GROW_DIRECTION_END
		left.grow_vertical = Control.GROW_DIRECTION_END
		_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 18)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_fit_simple.call_deferred()  # Once the moved pieces have their final rects.


## Tells the camera which part of the screen the HUD leaves free, so Simple view's standard shot
## fits the whole board there: below the top bar and turn banner, and in landscape between the
## powerup column and the action column; in portrait above the view buttons and powerup cards.
func _fit_simple() -> void:
	if not is_inside_tree() or ui == null or ui.game == null:
		return
	var screen := SafeArea.size(self)
	const GAP := 10.0
	var top := top_reserved() + GAP
	var left := GAP
	var right := GAP
	var bottom := GAP
	if _portrait:
		bottom = screen.y - _view_tools.get_global_rect().position.y + GAP
	else:
		var powerups: Control = _slots.get("left")
		if powerups and powerups.get_child_count() > 0 and powerups.get_global_rect().size.x > 1.0:
			var column := powerups.get_global_rect()
			left = column.end.x + GAP
			# Short screens: the powerup column reaches the bottom, so the view buttons go beside it.
			if column.end.y > _view_tools.get_global_rect().position.y - 4.0:
				_view_tools.position.x = column.end.x + GAP
		if _column.visible:
			right = screen.x - _column.get_global_rect().position.x + GAP
		bottom = 56.0  # The hovered piece's name along the bottom edge.
		left = maxf(left, right)  # Centred on the screen, clear of both columns.
		right = left
	ui.game.rig.simple_margins = Vector4(left / screen.x, top / screen.y, right / screen.x, bottom / screen.y)


func _player_label(player: Variant, fallback: String) -> String:
	if not player is Dictionary:
		return fallback
	var text := str(player.get("username", fallback))
	if player.get("rank_tier") != null:
		text += "  ·  %s" % PlayerRanks.short_of(player["rank_tier"])  # Their level (e.g. BGEN).
	var title := Economy.title_of(player)
	if title != "":
		text += "  \"%s\"" % title
	if player.has("elo"):
		text += "  %s" % AppTheme.num(player["elo"])
	return text


func _set_pill(pill: PanelContainer, text: String, color: Color) -> void:
	(pill.get_child(0) as Label).text = text
	var style := pill.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.bg_color = color
	pill.add_theme_stylebox_override("panel", style)


## An online match lost its connection (the polls go on) or got it back.
func _on_connection(online: bool) -> void:
	_offline.visible = not online
	_refit_soon()
	if online and visible:
		ui.toast("Back online.", AppTheme.MINT)


## The turn banner at its size (21 on landscape phones, 26 elsewhere), stepped down while a long
## language would run past the screen's edges.
func _fit_turn() -> void:
	if not is_inside_tree():
		return
	var label := _turn.get_child(0) as Label
	var screen := SafeArea.size(self)
	var font_size := 21 if screen.x >= screen.y and screen.y < 560.0 else 26
	var room := screen.x - 24.0 - _turn.get_theme_stylebox("panel").get_minimum_size().x
	label.add_theme_font_size_override("font_size", font_size)
	while font_size > 15 and label.get_minimum_size().x > room:  # (The label's own measure: outline included.)
		font_size -= 1
		label.add_theme_font_size_override("font_size", font_size)


func _set_turn(text: String, bg: Color, fg: Color, pulse: bool) -> void:
	_set_pill(_turn, text, bg)
	_fit_turn()
	(_turn.get_child(0) as Label).add_theme_color_override("font_color", fg)
	if _pulse:
		_pulse.kill()
	_turn.pivot_offset = _turn.size * 0.5
	_turn.scale = Vector2.ONE
	if pulse:
		_pulse = _turn.create_tween().set_loops()
		_pulse.tween_property(_turn, "scale", Vector2.ONE * 1.08, 0.45).set_trans(Tween.TRANS_SINE)
		_pulse.tween_property(_turn, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


func _on_hover(piece: Piece3D) -> void:
	if piece == null or not visible:
		_hint.visible = false
		return
	var text := "Unknown enemy piece"
	if piece.rank != "":
		text = Ranks.display_name(piece.rank)
	(_hint.get_child(0) as Label).text = text
	_hint.visible = true


## The opponent's chip opens their player card (online games, real players only).
func _on_them_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var players: Variant = GameSession.match_view.get("players")
	if not players is Dictionary:
		return
	var user := _card_user((players as Dictionary).get(Ranks.opponent(GameSession.my_side())))
	if not user.is_empty():
		PlayerCardSheet.open(ui, user, GameSession.match_id())


func _card_user(player: Variant) -> Dictionary:
	if GameSession.kind != GameSession.Kind.ONLINE or not player is Dictionary or int((player as Dictionary).get("id", 0)) <= 0:
		return {}
	return player


func _ready_up() -> void:
	if GameSession.status() == "waiting":
		ui.toast("Waiting for someone to join first.", AppTheme.BLUE)
		return
	GameSession.submit_setup(ui.game.board.get_setup_placements())


## Online, the setup clock ran out before Ready: the army goes as it stands (a piece that isn't on a
## home square is placed at random, as Shuffle would), so the player keeps their own setup.
func _auto_ready() -> void:
	if GameSession.kind != GameSession.Kind.ONLINE or GameSession.status() != "setup" or GameSession.setup_ready():
		return
	if _auto_sent_for != GameSession.match_id():
		_auto_sent_for = GameSession.match_id()
		ui.toast("Time's up! Your army goes as it stands.", AppTheme.RED)
	GameSession.submit_setup(Ranks.complete_formation(GameSession.my_side(), ui.game.board.get_setup_placements()))


## The player was away when the setup clock ran out, so the server set out an army for them: say so
## (once), while their first move is still to come. Missing that turn too loses the match.
func _tell_deployed() -> void:
	if GameSession.kind != GameSession.Kind.ONLINE or not GameSession.auto_deployed() or _told_deployed == GameSession.match_id() \
			or int(GameSession.match_view.get("move_number", 0)) > 1 or not visible:
		return
	_told_deployed = GameSession.match_id()
	ui.toast("Time ran out, so your army was set up for you. Make your first move in time, or the match is lost!", AppTheme.PURPLE)


func _ask_resign() -> void:
	if GameSession.status() in ["waiting", "setup"]:
		ui.confirm("Leave this match?", "Leave", _leave_match)
	else:
		ui.confirm("Resign and give the win to your opponent?", "Resign", func() -> void: GameSession.resign())


## Android's back button in a match: a HUD widget's open card or panel closes first (the powerup
## hand's raised card, target picking, the effects tray), then the open taunt menu; otherwise it is
## the Menu button, except that it always asks first while a game is on, setup included (a stray
## back gesture shouldn't leave a match).
func go_back() -> bool:
	for slot: Control in _slots.values():
		for widget in slot.get_children():
			if widget.has_method("go_back") and widget.call("go_back"):
				return true
	if _taunt_menu.visible:
		_taunt_menu.visible = false
		return true
	if GameSession.status() in ["waiting", "setup"]:
		var online := GameSession.kind == GameSession.Kind.ONLINE
		ui.confirm("Leave this match?" if online else "Quit this practice game?", "Leave" if online else "Quit", _leave_match)
		return true
	_ask_leave()
	return true


func _ask_leave() -> void:
	if GameSession.status() == "active" and GameSession.kind == GameSession.Kind.ONLINE:
		ui.confirm("Leaving resigns the match. Leave anyway?", "Leave", _leave_match)
	elif GameSession.status() == "active":
		ui.confirm("Quit this practice game?", "Quit", _leave_match)
	else:
		_leave_match()


func _leave_match() -> void:
	if GameSession.kind == GameSession.Kind.ONLINE and GameSession.status() in ["waiting", "setup", "active"]:
		await GameSession.resign()
	ui.back_to_menu()


func _on_game_over(info: Dictionary) -> void:
	_refresh()
	_last_info = info
	# Let the final clash, its battle clip and the rank reveal play out first.
	await get_tree().create_timer(0.5).timeout
	if ui.game.board.is_animating():
		await ui.game.board.animations_idle
	await get_tree().create_timer(0.7).timeout
	# Then the winner's victory finale (at most FinaleFX.DURATION; a tap skips it).
	if ui.game.finale_running():
		await ui.game.finale_finished
	if visible and _last_info == info:
		_show_result_card()
		Ads.after_game(GameSession.games_finished)  # Free players in the Android app: one ad, once the card is up.
		if bool(info.get("you_won", false)):
			RateApp.note_win(ui)  # After a few wins, home asks for a Google Play rating (never here, over the result).


## The result: VICTORY or DEFEAT, why, the rating change and rewards, and the ways on. Landscape
## phones: the buttons stand beside the result. The rewards scroll if the screen is too short.
func _show_result_card() -> void:
	_recap_run += 1
	var info := _last_info
	var won: bool = info.get("you_won", false)
	var short := AppTheme.short_screen(self)
	var card := AppTheme.card()
	AppTheme.set_card_padding(card, short)
	var columns := BoxContainer.new()
	columns.vertical = not short
	columns.add_theme_constant_override("separation", 20 if short else 14)
	card.add_child(columns)
	var box := AppTheme.vbox(10 if short else 14)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(box)
	var title := AppTheme.label("VICTORY!" if won else "DEFEAT", "TitleLabel", 46 if short else 64)
	title.add_theme_color_override("font_color", AppTheme.YELLOW if won else AppTheme.BLUE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var reason := AppTheme.label(_reason_text(str(info.get("end_reason", "")), won), "", 19 if short else 22)
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(reason)
	var results := AppTheme.vbox(10)
	var rating: Variant = info.get("rating")
	if rating is Dictionary and rating.get(GameSession.my_side()) is Dictionary:
		var mine: Dictionary = rating[GameSession.my_side()]
		var delta := int(mine.get("after", 0)) - int(mine.get("before", 0))
		var pill := AppTheme.pill(Lang.t("ELO %s  (%+d)") % [AppTheme.num(mine.get("after")), delta], AppTheme.MINT if delta >= 0 else AppTheme.RED)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		results.add_child(pill)
	results.add_child(MatchRewardsView.new())  # Credits, XP, missions and achievements (Economy).
	box.add_child(AppTheme.dialog_body(results))
	var actions := AppTheme.vbox(10 if short else 14)
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(actions)
	var practice := GameSession.kind == GameSession.Kind.PRACTICE
	if GameSession.kind == GameSession.Kind.ONLINE and GameSession.match_id() > 0:
		actions.add_child(RematchButton.new(GameSession.match_id()))  # Same opponent, colours swapped.
	actions.add_child(AppTheme.button("Play again" if practice else "Back to lobby", "Primary", _play_again.bind(practice), 54 if short else 60))
	var clashes: Array = info.get("clashes", [])
	if not clashes.is_empty():
		actions.add_child(AppTheme.button(Lang.t("Battle recap (%d)") % clashes.size(), "Accent", _show_recap, 50 if short else 54))
	actions.add_child(AppTheme.button("Main menu", "Ghost", func() -> void: ui.back_to_menu(), 48 if short else 50))
	if Ads.offer_remove_ads():
		actions.add_child(_remove_ads_line(short))
	ui.show_overlay(AppTheme.centered(card, 740.0 if short else 420.0))
	AppTheme.pop_in(card)


## Free players in the Android app: a small, friendly way to buy No Ads ($1, once).
func _remove_ads_line(short: bool) -> Control:
	var row := AppTheme.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var words := AppTheme.label("Enjoying it? Skip the ads for good.", "MutedLabel", 14 if short else 15)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(words)
	var buy := AppTheme.button(Lang.t("No Ads · %s") % Store.remove_ads_text(), "Ghost", Callable(), 38 if short else 42)
	buy.add_theme_font_size_override("font_size", 15 if short else 16)
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.pressed.connect(func() -> void:
		buy.disabled = true
		var res: Dictionary = await Store.buy_remove_ads(ui)
		if is_instance_valid(row):
			row.visible = not res.ok
			buy.disabled = false)
	row.add_child(buy)
	row.name = "RemoveAdsLine"
	return row


## Every clash of the match with both ranks revealed; each row replays its battle clip.
func _show_recap() -> void:
	var clashes: Array = _last_info.get("clashes", [])
	var viewer := GameSession.my_side()
	var short := AppTheme.short_screen(self)
	var card := AppTheme.card()
	AppTheme.set_card_padding(card, short)
	var box := AppTheme.vbox(10 if short else 12)
	card.add_child(box)
	var heading := AppTheme.label("Battle Recap", "HeadingLabel", 26 if short else 36)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var sub := AppTheme.label("Every clash, ranks revealed. Tap Watch to replay one.", "MutedLabel", 15 if short else 17)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sub)
	var list := AppTheme.vbox(8)
	box.add_child(AppTheme.dialog_body(list, 0.0, 340.0))  # Scrolls; Back and Watch all stay below.
	for clash: Dictionary in clashes:
		list.add_child(_recap_row(clash, viewer))
	var actions := AppTheme.hbox(10)
	var back := AppTheme.button("Back", "Ghost", _show_result_card, 48 if short else 52)
	var all := AppTheme.button("Watch all", "Primary", _watch_all, 48 if short else 52)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(back)
	actions.add_child(all)
	box.add_child(actions)
	ui.show_overlay(AppTheme.centered(card, 600))
	AppTheme.pop_in(card)


func _recap_row(clash: Dictionary, viewer: String) -> PanelContainer:
	var row := AppTheme.card("Row")
	var stack := AppTheme.vbox(6)
	row.add_child(stack)
	var line := AppTheme.hbox(10)
	stack.add_child(line)
	line.add_child(_mini_badge(str(clash["attacker"].get("rank", ""))))
	var text := AppTheme.vbox(0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var caption := AppTheme.label(ClashCutIn.caption_text(clash["attacker"], clash["defender"], str(clash.get("outcome")), viewer, true), "", 18)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(caption)
	text.add_child(AppTheme.label(Lang.t("Move %s") % AppTheme.num(clash.get("move_number", 0)), "MutedLabel", 15))
	line.add_child(text)
	line.add_child(_mini_badge(str(clash["defender"].get("rank", ""))))
	var watch := AppTheme.button("Watch", "Secondary", _watch.bind(clash), 44)
	watch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if SafeArea.size(self).x < 600.0:
		watch.size_flags_horizontal = Control.SIZE_SHRINK_END  # Narrow: under the text, so it keeps the width.
		watch.custom_minimum_size.x = 120.0
		stack.add_child(watch)
	else:
		line.add_child(watch)
	return row


func _mini_badge(rank: String) -> TextureRect:
	var badge := TextureRect.new()
	badge.texture = PieceIcons.badge_or_mystery(rank)
	badge.custom_minimum_size = Vector2(52, 52)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return badge


func _watch(clash: Dictionary) -> void:
	await ui.play_clash(_recap_clip(clash))


func _watch_all() -> void:
	_recap_run += 1
	var run := _recap_run
	for clash: Dictionary in _last_info.get("clashes", []):
		if not visible or run != _recap_run:
			return  # Left the recap; stop the playlist.
		await ui.play_clash(_recap_clip(clash))


func _recap_clip(clash: Dictionary) -> Dictionary:
	return {"attacker": clash["attacker"], "defender": clash["defender"], "outcome": str(clash.get("outcome")),
		"viewer": GameSession.my_side(), "reveal": true}


## Live battle clip for a clash on the board. Only what this player knows is shown.
func _present_clash(data: Dictionary) -> void:
	if not visible or not ui.setting("clash_clips", true):
		return
	data["viewer"] = GameSession.my_side()
	data["reveal"] = false
	await ui.play_clash(data)


func _toggle_clips() -> void:
	var on: bool = not ui.setting("clash_clips", true)
	ui.set_setting("clash_clips", on)
	_clips_button.text = "Clips: ON" if on else "Clips: OFF"
	ui.toast(Lang.t("Battle clips on") if on else Lang.t("Battle clips off"))


## A match called off before its battle (the opponent left during setup, or nobody joined in
## time): say what happened and offer the way on, instead of leaving an empty board.
func _show_cancelled_card(was: String) -> void:
	var short := AppTheme.short_screen(self)
	var card := AppTheme.card()
	AppTheme.set_card_padding(card, short)
	var box := AppTheme.vbox(10 if short else 14)
	card.add_child(box)
	var title := AppTheme.label("MATCH CANCELLED", "TitleLabel", 32 if short else 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var why := "This match was called off before the battle began."
	if was == "setup" and GameSession.setup_overdue():
		why = "Time ran out before either army was ready."
	elif was == "setup":
		why = "Your opponent left before the battle began."
	elif was == "waiting":
		why = "Nobody joined in time."
	var reason := AppTheme.label(why, "", 19 if short else 22)
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(reason)
	var note := AppTheme.label("Nothing was won or lost.", "MutedLabel", 16 if short else 17)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	box.add_child(AppTheme.button("Find another match", "Primary", _play_again.bind(false), 52 if short else 60))
	box.add_child(AppTheme.button("Main menu", "Ghost", func() -> void:
		ui.close_dialog()
		ui.back_to_menu(), 48 if short else 50))
	ui.show_overlay(AppTheme.centered(card, 460.0 if short else 420.0))
	AppTheme.pop_in(card)


func _play_again(practice: bool) -> void:
	ui.close_dialog()
	if practice:
		AiIntroCard.start(ui, GameSession.practice_level, GameSession.practice_mode)  # A new look each match.
	else:
		GameSession.leave()
		ui.game.show_attract()
		ui.show_screen("lobby")


func _reason_text(reason: String, won: bool) -> String:
	match reason:
		"flag_captured":
			return "You captured the enemy flag!" if won else "Your flag was captured."
		"flag_reached":
			return "Your flag made it across!" if won else "Their flag slipped through your lines."
		"resignation":
			return "Your opponent resigned." if won else "You resigned."
		"no_moves":
			return "Your opponent ran out of moves." if won else "You ran out of moves."
		"timeout":
			return "Your opponent ran out of time three turns in a row." if won else "You ran out of time three turns in a row."
	return ""


# --- Taunts ---------------------------------------------------------------------------------------

func _on_taunt(side: String, slug: String) -> void:
	if not visible:
		return
	if side != GameSession.my_side() and ui.setting("mute_taunts", false):
		return
	ui.game.throw_taunt(side, slug)


func _toggle_taunt_menu() -> void:
	if AppTheme.short_screen(self) or _portrait or _taunt_menu_columns() == 0:
		_open_taunt_sheet()
		return
	_taunt_menu.visible = not _taunt_menu.visible
	if _taunt_menu.visible:
		_build_taunt_menu()


func _build_taunt_menu() -> void:
	for child in _taunt_menu.get_children():
		child.queue_free()
	var panel := AppTheme.card("Row")
	var box := AppTheme.vbox(6)
	panel.add_child(box)
	var grid := _taunt_grid(_taunt_menu_columns(), TAUNT_TILE_WIDTH)  # Wide enough for whole names: the column widens to fit them.
	var list := ScrollContainer.new()  # A full locker scrolls (_fit_taunt_menu) instead of running off the screen.
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.add_child(grid)
	box.add_child(list)
	_taunt_extras(box)
	_taunt_menu.add_child(panel)
	_fit_taunt_menu.call_deferred(list, grid)


## Phones and upright screens: the corner column (landscape phones) has no room for the list, and
## upright the row of powerup cards over the action buttons would cover it (a tablet held upright),
## so the taunts open as a sheet over the board, scrolling under its title and Close.
func _open_taunt_sheet() -> void:
	_taunt_menu.visible = false
	var card := AppTheme.card()
	AppTheme.set_card_padding(card, true)
	var box := AppTheme.vbox(10)
	card.add_child(box)
	var head := AppTheme.hbox(10)
	var title := AppTheme.label("Taunts", "HeadingLabel", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(ProfileUi.close_x(ui.close_dialog, 40))
	box.add_child(head)
	var wide := SafeArea.size(self).x >= 640.0
	box.add_child(AppTheme.dialog_body(_taunt_grid(2 if wide else 1)))
	_taunt_extras(box)
	_taunt_sheet = card
	ProfileUi.overlay(ui, card, 760.0 if wide else 460.0)


## How many columns of taunts the menu under the Taunt! button takes (landscape): as many (2 or 1)
## as leave the turn banner, the status line and the clock in the middle clear, else 0 (they open
## as a sheet: 4:3 tablets). The action column widens to the menu.
func _taunt_menu_columns() -> int:
	var screen := SafeArea.size(self)
	var middle_right := (screen.x + _center.get_combined_minimum_size().x) / 2.0 + 12.0
	var room := screen.x + _column.offset_right - middle_right
	for columns: int in [2, 1]:
		if columns * TAUNT_TILE_WIDTH + (columns - 1) * 6.0 + 44.0 <= room:  # Tiles, gaps, the card's padding.
			return columns
	return 0


## The taunts in the player's locker, each with its picture, name and what it does (TauntTile).
## `width`: each tile's least width (0: as narrow as the picture and a few words; names and lines
## too long for the column end in "...").
func _taunt_grid(columns: int, width := 0.0) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for slug: String in CosmeticCatalog.slugs("taunt"):
		if not Loadout.owns("taunt", slug):
			continue  # Only the taunts in the player's locker.
		var tile := TauntTile.make(slug, _throw.bind(slug))
		tile.custom_minimum_size.x = maxf(tile.custom_minimum_size.x, width)
		grid.add_child(tile)
	return grid


## Under the list: where to get more, and muting the opponent's taunts.
func _taunt_extras(box: VBoxContainer) -> void:
	var owned := 0
	for slug: String in CosmeticCatalog.slugs("taunt"):
		owned += 1 if Loadout.owns("taunt", slug) else 0
	if owned < CosmeticCatalog.slugs("taunt").size():
		var more := AppTheme.label("More taunts in the Shop!", "", 14, AppTheme.MUTED)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(more)
	var muted: bool = ui.setting("mute_taunts", false)
	var mute := AppTheme.button("Unmute their taunts" if muted else "Mute their taunts", "Ghost", _toggle_mute, 38)
	mute.add_theme_font_size_override("font_size", 15)
	box.add_child(mute)


## The taunt list as tall as it is, or as the screen allows: the menu opens down from the Taunt!
## button (with Resign under it) in the landscape column.
func _fit_taunt_menu(list: ScrollContainer, grid: GridContainer) -> void:
	if not is_instance_valid(list) or not list.is_inside_tree() or not _taunt_menu.visible:
		return
	var panel := list.get_parent().get_parent() as Control
	var others := panel.get_combined_minimum_size().y - list.custom_minimum_size.y
	var menu := _taunt_menu.get_global_rect()
	var below := 0.0  # The column's buttons under the menu.
	var after := false
	for node: Node in _taunt_menu.get_parent().get_children():
		if after and node is Control and (node as Control).visible:
			below += (node as Control).get_combined_minimum_size().y + float(_column.get_theme_constant("separation"))
		after = after or node == _taunt_menu
	var room := _chat_buttons_top() - 10.0 - menu.position.y - below  # The column ends above the chat buttons.
	var rows := grid.get_combined_minimum_size().y
	list.custom_minimum_size.y = clampf(room - others, minf(rows, 86.0), rows)


func _throw(slug: String) -> void:
	var problem: String = await GameSession.send_taunt(slug)
	if problem != "":
		ui.toast(problem, AppTheme.BLUE)
	else:
		_taunt_menu.visible = false
		if is_instance_valid(_taunt_sheet) and _taunt_sheet.is_inside_tree():
			ui.close_dialog()


func _toggle_mute() -> void:
	var muted: bool = not ui.setting("mute_taunts", false)
	ui.set_setting("mute_taunts", muted)
	ui.toast("Opponent taunts muted" if muted else "Opponent taunts on")
	if is_instance_valid(_taunt_sheet) and _taunt_sheet.is_inside_tree():
		_open_taunt_sheet()
	else:
		_build_taunt_menu()
