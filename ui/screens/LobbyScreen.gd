extends Screen
## Global lobby: quick match, ranked, custom rooms, friends, open matches from other players (join
## one), host your own, or resume the match you're already in. Updates live from the public `lobby`
## channel, with a slow poll as a fallback.

const LOBBY_CHANNEL := "lobby"
const POLL_SECONDS := 6.0
## Shorter screens than this (landscape phones) put the buttons and the match list side by side.
const SHORT_HEIGHT := 560.0

var _card: PanelContainer
var _live: PanelContainer
var _resume_box: VBoxContainer
var _list: VBoxContainer
var _buttons: Array[Button] = []
var _poll: Timer
var _loading := false
var _page: ScrollContainer
var _columns: BoxContainer
var _left: VBoxContainer
var _right: VBoxContainer
var _list_scroll: ScrollContainer
var _back: Button
var _box: VBoxContainer
var _action_rows: Array[BoxContainer] = []
var _side := false  # Landscape side-by-side layout: match rows use their compact form.
var _matches: Array = []


func _ready() -> void:
	_card = AppTheme.card()
	var box := AppTheme.vbox(14)
	_box = box
	_card.add_child(box)

	var header := HFlowContainer.new()  # Title and live pill; the pill wraps under on phones.
	header.add_theme_constant_override("h_separation", 10)
	header.add_theme_constant_override("v_separation", 6)
	var heading := AppTheme.label("Global Lobby", "HeadingLabel")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	_live = AppTheme.pill("CONNECTING", AppTheme.MUTED)
	_live.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_live)
	box.add_child(header)

	var specs := [
		[["Quick Match", "Primary", _quick_match], ["Ranked", "Accent", _ranked]],
		[["Custom Rooms", "Secondary", func() -> void: ui.show_screen("rooms", {"back": "lobby"})], ["Host Match", "Ghost", _create_match]],
		[["Play with Friends", "Success", func() -> void: ui.show_screen("friends", {"back": "lobby"})]],
	]
	var narrow := UiScale.narrow(self)
	# Buttons on the left and the open matches on the right on short landscape screens; one
	# column otherwise (see _layout()).
	_columns = BoxContainer.new()
	_columns.vertical = true
	_columns.add_theme_constant_override("separation", 14)
	_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left = AppTheme.vbox(10)
	_right = AppTheme.vbox(10)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_columns.add_child(_left)
	_columns.add_child(_right)
	box.add_child(_columns)
	for row_specs: Array in specs:
		var actions := BoxContainer.new()  # A row of buttons; stacked in the landscape side column.
		actions.add_theme_constant_override("separation", 8 if narrow else 10)
		_action_rows.append(actions)
		for spec: Array in row_specs:
			var b := AppTheme.button(spec[0], spec[1], spec[2], 50 if narrow else 58)
			if narrow:
				b.add_theme_font_size_override("font_size", 19)  # Phones: two buttons fit a row.
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			AppTheme.fit_button(b)  # Long languages step down instead of widening the row.
			_buttons.append(b)
			actions.add_child(b)
		_left.add_child(actions)

	_resume_box = AppTheme.vbox(8)
	_left.add_child(_resume_box)

	var list_header := AppTheme.hbox()
	var open_title := AppTheme.label("Open matches", "", 22)
	open_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_header.add_child(open_title)
	AppTheme.fit_label(open_title, 15)  # Long languages step down beside Refresh.
	list_header.add_child(AppTheme.button("Refresh", "Ghost", refresh, 40))
	_right.add_child(list_header)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 300
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll = scroll
	_list = AppTheme.vbox(8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_right.add_child(scroll)
	_right.visible = false  # Shown only while something is open: an empty list reads as "nobody plays".

	_back = AppTheme.button("Back", "Ghost", func() -> void: ui.home(), 48)
	box.add_child(_back)
	_page = AppTheme.centered(_card, 640)
	add_child(_page)
	get_viewport().size_changed.connect(_layout)

	_poll = Timer.new()
	_poll.wait_time = POLL_SECONDS
	_poll.timeout.connect(refresh)
	add_child(_poll)
	ReverbManager.event_received.connect(_on_realtime_event)
	ReverbManager.subscribed.connect(_on_subscribed)
	ReverbManager.disconnected.connect(func() -> void: _set_live(false))


func open(_args: Dictionary) -> void:
	AppTheme.set_card_padding(_card, UiScale.narrow(self))  # In the tree, so the card has its style.
	_layout()
	AppTheme.pop_in(_card)
	_set_live(ReverbManager.is_subscribed(LOBBY_CHANNEL))
	_poll.start()
	refresh()
	if await GameSession.ensure_realtime():
		ReverbManager.subscribe(LOBBY_CHANNEL)
	else:
		_set_live(false)


## Landscape phones (short screens): a wider card with the buttons in a left column (Back at its
## foot) and the open matches filling the right. Elsewhere one column, as before.
func _layout() -> void:
	if not is_inside_tree():
		return
	var view := SafeArea.size(self)
	var side := view.x > view.y and (view.y < SHORT_HEIGHT or UiScale.is_phone())  # Phones' UI is 600 tall.
	if side != _side:
		_side = side
		if not _matches.is_empty():
			_show_matches(_matches)
	_columns.vertical = not side
	var tight := side and view.y < 405.0  # SE-sized phones: slimmer buttons, so Back stays on screen.
	for row: BoxContainer in _action_rows:
		row.vertical = side
		row.add_theme_constant_override("separation", 6 if tight else (8 if side or UiScale.narrow(self) else 10))
		for b: Button in row.get_children():
			b.custom_minimum_size.y = (36.0 if tight else 42.0) if side else (50.0 if UiScale.narrow(self) else 58.0)
			if side or UiScale.narrow(self):
				b.add_theme_font_size_override("font_size", 17 if tight else 19)
			else:
				b.remove_theme_font_size_override("font_size")
	var lone := side and not _right.visible  # Nothing open: the buttons alone, in a narrower card.
	_left.custom_minimum_size.x = (220.0 if view.x < 800.0 else 260.0) if side else 0.0
	_left.size_flags_horizontal = Control.SIZE_FILL if side and not lone else Control.SIZE_EXPAND_FILL
	var back_home: Control = _left if side else _box
	if _back.get_parent() != back_home:
		_back.reparent(back_home, false)
	_back.custom_minimum_size.y = (36.0 if tight else 42.0) if side else 48.0
	_left.add_theme_constant_override("separation", 6 if tight else 8 if side else 10)
	_list_scroll.custom_minimum_size.y = maxf(140.0, view.y - 210.0) if side else 300.0
	var max_width := minf(440.0 if lone else 1000.0, view.x - 24.0) if side else 640.0
	for connection: Dictionary in _page.resized.get_connections():
		_page.resized.disconnect(connection["callable"])
	_page.resized.connect(AppTheme._fit_width.bind(_page, _card, max_width))
	AppTheme._fit_width(_page, _card, max_width)


func close() -> void:
	_poll.stop()
	ReverbManager.unsubscribe(LOBBY_CHANNEL)


func refresh() -> void:
	if _loading or not visible:
		return
	_loading = true
	var res := await ApiManager.lobby()
	_loading = false
	if not res.ok:
		if res.status == 401:
			ui.show_screen("auth", {"next": "lobby"})
		else:
			ui.toast(res.error, AppTheme.RED)
		return
	_show_resume(res.data.get("your_match"))
	_show_matches(res.data.get("data", []))


func _show_matches(matches: Array) -> void:
	_matches = matches
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	# No "nothing open" message (owner, 2026-12-03): with nothing open the list simply isn't there.
	var shown := not matches.is_empty()
	if _right.visible != shown:
		_right.visible = shown
		_layout()  # Landscape phones: the card narrows to the buttons, or widens for the list.
	for entry: Dictionary in matches:
		_list.add_child(_match_row(entry))


func _match_row(entry: Dictionary) -> PanelContainer:
	var row := AppTheme.card("Row")
	var line := AppTheme.hbox(12)
	row.add_child(line)
	var host: Dictionary = entry.get("host", {})
	var username := str(host.get("username", "?"))
	var narrow := _side or UiScale.narrow(self)  # The compact row: phones, and the landscape right column.
	var avatar := AvatarView.new(36.0 if narrow else 44.0)
	avatar.set_user(host)
	line.add_child(avatar)
	var info := AppTheme.vbox(0)
	var is_room: bool = entry.get("is_room", false) or entry.get("name") != null or entry.get("room_name") != null
	var title := str(entry.get("name", entry.get("room_name", ""))) if is_room else username
	info.add_child(AppTheme.label(title if title != "" else username, "", 22))
	# The host's level, and who a bracketed quick match takes, so players can decide before joining.
	var who := HFlowContainer.new()
	who.add_theme_constant_override("h_separation", 8)
	who.add_theme_constant_override("v_separation", 4)
	if host.get("rank_tier") != null:
		who.add_child(LevelPill.make(host["rank_tier"], narrow))
	var bracket := str(entry.get("bracket", BracketPicker.ANY))
	if bracket != BracketPicker.ANY:
		var takes := AppTheme.pill(Lang.t("%s ONLY") % Lang.t(BracketPicker.title_of(bracket)).to_upper(), AppTheme.BLUE.darkened(0.2), Color.WHITE, 12)
		takes.tooltip_text = "This quick match only takes players in this bracket."
		var takes_words := takes.get_child(0) as Label
		if narrow and takes_words.text.length() > 16:  # ("NEAR MY LEVEL ONLY", longer in some languages.)
			takes_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Phones: two lines rather than a wider row.
			takes_words.custom_minimum_size.x = 120.0
		who.add_child(takes)
	var sub := (Lang.t("by %s") % username) if is_room else Lang.t("ELO %s") % AppTheme.num(host.get("elo", "?"))
	var when := AppTheme.label("%s  ·  %s" % [sub, _ago(str(entry.get("created_at", "")))], "MutedLabel", 16)
	info.add_child(who)
	if narrow:  # Phones: its own line, ending in "..." rather than widening the row.
		when.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(when)
	else:
		who.add_child(when)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(info)
	if entry.get("has_password", false):
		var lock := TextureRect.new()
		lock.texture = EmojiPicker.icon("lock")
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.custom_minimum_size = Vector2(26, 26)
		lock.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(lock)
	var id := int(entry.get("id", 0))
	var rules := GameOptions.mode_pill(str(entry.get("powerup_mode", PowerupLibrary.MODE_SELECT)), 13, narrow)
	rules.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if narrow:
		rules.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		who.add_child(rules)  # Phones: the rules sit with the level, under the name.
	else:
		line.add_child(rules)
	var join := AppTheme.button("Join", "Success", _join_entry.bind(entry) if is_room else _join.bind(id, str(entry.get("powerup_mode", PowerupLibrary.MODE_SELECT))), 42 if narrow else 46)
	if narrow:
		join.add_theme_font_size_override("font_size", 19)
		ProfileUi.slim_sides(join, 12)  # Phones: room for the name and pills beside it.
		line.add_theme_constant_override("separation", 8)
	join.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_buttons.append(join)
	line.add_child(join)
	return row


func _show_resume(view: Variant) -> void:
	for child in _resume_box.get_children():
		child.queue_free()
	if not view is Dictionary:
		return
	var row := AppTheme.card("Row")
	var line := AppTheme.hbox(10)
	row.add_child(line)
	var status := str(view.get("status", ""))
	var text := "Your match is waiting for an opponent." if status == "waiting" else "You have a match in progress."
	var l := AppTheme.label(text, "", 19)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_child(l)
	var id := int(view.get("id", 0))
	line.add_child(AppTheme.button("Resume", "Accent", func() -> void: _run(GameSession.open_match.bind(id)), 46))
	_resume_box.add_child(row)


func _ranked() -> void:
	ui.show_screen("ranked", {"back": "lobby"})


func _quick_match() -> void:
	var view := SafeArea.size(self)
	if view.x > view.y and (view.y < SHORT_HEIGHT or UiScale.is_phone()):
		_who_to_face()  # Landscape phones: "Who to face" gets its own short step first.
		return
	_powerup_rules(BracketPicker.new(ui))


## Quick Match's powerup rules (and, unless it had its own step, who to face).
func _powerup_rules(who: Control = null) -> void:
	var opts := {
		"title": "Quick Match",
		"subtitle": "You'll face someone who picked the same powerup rules.",
		"confirm": "Find match",
	}
	if who:
		opts["extra"] = who  # Who to face: any level, near yours, or a level bracket.
	GameOptions.ask(ui, opts, func(mode: String) -> void: _run(Social.quick_match.bind(mode, BracketPicker.saved(ui))))


## Step one on landscape phones: who to face, then Next opens the powerup rules.
func _who_to_face() -> void:
	var card := AppTheme.card()
	AppTheme.set_card_padding(card, ProfileUi.narrow or AppTheme.short_screen(self))  # Phones: slimmer padding.
	var box := AppTheme.vbox(12)
	card.add_child(box)
	box.add_child(ProfileUi.heading("Quick Match", 28))
	box.add_child(BracketPicker.new(ui))
	var row := AppTheme.hbox(12)
	var cancel := AppTheme.button("Cancel", "Ghost", ui.close_dialog, 50)
	var next := AppTheme.button("Next: powerups", "Primary", func() -> void: _powerup_rules(), 50)
	for b: Button in [cancel, next]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		AppTheme.fit_button(b)
	box.add_child(row)
	ProfileUi.overlay(ui, card, 720)


func _create_match() -> void:
	GameOptions.ask(ui, {"title": "Host Match", "subtitle": "Your rules: whoever joins plays by them.", "confirm": "Host"},
		func(mode: String) -> void: _run(GameSession.create_match.bind(mode)))


func _join(id: int, mode := PowerupLibrary.MODE_SELECT) -> void:
	GameOptions.ask(ui, {"title": "Join Match", "subtitle": "The host chose these rules.", "confirm": "Join", "fixed_mode": mode},
		func(_mode: String) -> void: _run(GameSession.join_match.bind(id)))


## Rooms join through the rooms screen, which asks for the password when there is one.
func _join_entry(entry: Dictionary) -> void:
	var room := entry.duplicate()
	if not room.has("name"):
		room["name"] = entry.get("room_name", "Room")
	ui.screen("rooms").call("join_room", room)


## Runs a GameSession online request with the buttons locked. Success switches to the HUD by
## itself (GameSession emits match_loaded); failures explain themselves.
func _run(request_fn: Callable) -> void:
	_set_buttons_disabled(true)
	var res: Dictionary = await request_fn.call()
	_set_buttons_disabled(false)
	if res.ok:
		return
	if res.status == 401:
		ui.show_screen("auth", {"next": "lobby"})
		return
	ui.toast(res.error, AppTheme.RED)
	refresh()


func _set_buttons_disabled(disabled: bool) -> void:
	for b in _buttons:
		if is_instance_valid(b):
			b.disabled = disabled


func _set_live(live: bool) -> void:
	AppTheme.set_pill(_live, "LIVE" if live else "AUTO-REFRESH", AppTheme.MINT if live else AppTheme.MUTED)


func _on_subscribed(channel: String) -> void:
	if channel == LOBBY_CHANNEL and visible:
		_set_live(true)


func _on_realtime_event(channel: String, event: String, _data: Dictionary) -> void:
	if channel == LOBBY_CHANNEL and event == "LobbyUpdated":
		refresh()


func _ago(iso: String) -> String:
	var created := Time.get_unix_time_from_datetime_string(iso.left(19))
	if iso == "" or created <= 0:
		return "just now"
	var minutes := int((Time.get_unix_time_from_system() - created) / 60.0)
	if minutes < 1:
		return "just now"
	return Lang.t("%d min ago") % minutes
