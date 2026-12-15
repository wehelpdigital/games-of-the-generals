class_name SupportSheet
extends PanelContainer
## Help & support over the current screen (Settings, the login screen, a bell notification): the
## player's requests, a new one, and a request's conversation with the team, who answer from DS
## AXIS (Support). Logged out it is just the form, with the email to answer. Opening a request with
## a new answer marks it read; an answer arriving while the sheet is open shows straight away.
##
##     SupportSheet.open(ui)        # the list (or the form, with no requests yet / logged out)
##     SupportSheet.open(ui, 12)    # request 12's conversation (a bell notification)

var ui: UIRoot
var _start_ticket := 0
var _guest := false
var _narrow := false
var _back: Button
var _title: Label
var _content: VBoxContainer
var _tickets: Array = []
var _open_id := 0  # The request whose conversation is showing (0: none).
var _category := ""
var _subject: LineEdit
var _message: Control  # A TextEdit (several lines), or a LineEdit in the browser (WebTextInput).
var _email: LineEdit
var _name: LineEdit
var _error: Label
var _send: Button
var _busy := false


static func open(root: UIRoot, ticket_id := 0) -> SupportSheet:
	if root == null:
		return null
	var sheet := SupportSheet.new()
	sheet.ui = root
	sheet._start_ticket = ticket_id
	ProfileUi.overlay(root, sheet, 620)
	return sheet


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	_narrow = UiScale.narrow(self) or AppTheme.short_screen(self)
	_guest = not ApiManager.is_logged_in()
	AppTheme.set_card_padding(self, _narrow)
	var box := AppTheme.vbox(10 if _narrow else 12)
	add_child(box)
	var head := AppTheme.hbox(8)
	_back = ProfileUi.small_button("Back", "Ghost", _show_list, 40)
	_back.visible = false
	head.add_child(_back)
	_title = AppTheme.label("Help & support", "HeadingLabel", 24 if _narrow else 28)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_title)
	head.add_child(ProfileUi.close_x(ui.close_dialog, 40 if _narrow else 42))
	box.add_child(head)
	_content = AppTheme.vbox(10 if _narrow else 12)
	box.add_child(_content)
	Support.sheet_open = true
	tree_exiting.connect(func() -> void: Support.sheet_open = false)
	Social.notifications_changed.connect(_on_bell)
	if _guest:
		_show_new()
	else:
		_load(_start_ticket)


# --- Loading --------------------------------------------------------------------------------------

## Coroutine: the player's requests, then the conversation `show_id` (or the list, or the form
## when there are none yet).
func _load(show_id := 0) -> void:
	_set_view("Help & support", false)
	_content.add_child(ProfileUi.note("Loading...", 16))
	var res: Dictionary = await Support.list()
	if not is_inside_tree():
		return
	if not res.ok:
		_set_view("Help & support", false)
		_content.add_child(ProfileUi.wrap(res.error if res.error != "" else "Couldn't load your requests.", 16, AppTheme.RED))
		_content.add_child(AppTheme.button("Try again", "Primary", _load.bind(show_id), 50))
		return
	_tickets = res.data.get("data", []) if res.data.get("data") is Array else []
	if show_id > 0 and _find(show_id) != {}:
		_show_thread(show_id)
	elif _tickets.is_empty():
		_show_new()
	else:
		_show_list()


func _find(id: int) -> Dictionary:
	for ticket: Variant in _tickets:
		if ticket is Dictionary and int(ticket.get("id", 0)) == id:
			return ticket
	return {}


func _replace(ticket: Dictionary) -> void:
	var id := int(ticket.get("id", 0))
	_tickets = _tickets.filter(func(t: Variant) -> bool: return not (t is Dictionary and int(t.get("id", 0)) == id))
	_tickets.push_front(ticket)


## A new answer rang the bell while the sheet is open: show it.
func _on_bell() -> void:
	if _busy or _guest or not is_inside_tree():
		return
	var newest: Dictionary = Social.notices[0] if not Social.notices.is_empty() and Social.notices[0] is Dictionary else {}
	if str(newest.get("kind", "")) != "support" or bool(newest.get("read", false)):
		return
	var action: Dictionary = newest.get("action") if newest.get("action") is Dictionary else {}
	var id := int(action.get("ticket_id", 0))
	if _open_id == 0 or id == _open_id:
		Social.mark_notices_read([newest.get("id")])
		_load(_open_id)


# --- Views ------------------------------------------------------------------------------------------

func _set_view(title: String, back: bool) -> void:
	_title.text = title
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
	_back.visible = back
	_open_id = 0
	ProfileUi.clear(_content)


## The player's requests, newest first, with "New request" on top.
func _show_list() -> void:
	_set_view("Help & support", false)
	_content.add_child(ProfileUi.wrap("Questions, a purchase that didn't arrive, a bug? Write to us: we answer here and by email.", 16, AppTheme.MUTED))
	_content.add_child(AppTheme.button("New request", "Primary", _show_new, 50))
	var list := AppTheme.vbox(8)
	for ticket: Variant in _tickets:
		if ticket is Dictionary:
			list.add_child(_ticket_row(ticket))
	_content.add_child(AppTheme.dialog_body(list, 120.0))
	_add_email_line()


func _ticket_row(ticket: Dictionary) -> Control:
	var row := AppTheme.card("Row")
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := AppTheme.vbox(4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	var top := AppTheme.hbox(8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var subject := AppTheme.label(str(ticket.get("subject", "")), "", 18)
	subject.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # The player's own words.
	subject.add_theme_font_override("font", AppTheme.heading_font())
	subject.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subject.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	subject.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(subject)
	if int(ticket.get("unread", 0)) > 0:
		var fresh := AppTheme.pill("New answer", AppTheme.PINK, Color.WHITE, 14)
		fresh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(fresh)
	box.add_child(top)
	var line := AppTheme.hbox(8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var status := str(ticket.get("status", "open"))
	var pill := AppTheme.pill(Support.status_label(status), Support.status_color(status), Color.WHITE, 13)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(pill)
	var meta := AppTheme.label("%s · %s" % [Support.category_label(str(ticket.get("category", ""))), _when(str(ticket.get("last_message_at", "")))], "", 14, AppTheme.MUTED)
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(meta)
	box.add_child(line)
	var id := int(ticket.get("id", 0))
	TouchScroll.on_tap(row, func() -> void: _show_thread(id))
	return row


## A new request: what it's about, a subject and the message (logged out: the email to answer).
func _show_new() -> void:
	_set_view("New request" if not _guest else "Help & support", not _guest and not _tickets.is_empty())
	if _guest:
		_content.add_child(ProfileUi.wrap("Can't log in, or need a hand? Write to us and we'll answer by email.", 16, AppTheme.MUTED))
	var form := AppTheme.vbox(10)
	form.add_child(ProfileUi.eyebrow("What's it about?"))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	for entry: Array in Support.CATEGORIES:
		var key: String = entry[0]
		var chip := ProfileUi.small_button(entry[1], "Primary" if key == _category else "Ghost", func() -> void:
			_category = key
			_paint_chips(chips), 38)
		chip.set_meta("category", key)
		chips.add_child(chip)
	form.add_child(chips)
	if _guest:
		_email = AppTheme.field("Your email (we answer here)")
		_email.max_length = 190
		form.add_child(_email)
		_name = AppTheme.field("Your name or username (optional)")
		_name.max_length = 40
		form.add_child(_name)
	_subject = AppTheme.field("Subject")
	_subject.max_length = Support.SUBJECT_MAX
	form.add_child(_subject)
	_message = _message_input("What happened? The more you tell us, the faster we can help.")
	form.add_child(_message)
	_content.add_child(AppTheme.dialog_body(form, 160.0))
	_error = AppTheme.label("", "", 15, AppTheme.RED)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.visible = false
	_content.add_child(_error)
	_send = AppTheme.button("Send", "Primary", _submit_new, 52)
	_content.add_child(_send)
	if _guest:
		_add_email_line()


func _paint_chips(chips: Container) -> void:
	for chip: Node in chips.get_children():
		if chip is Button:
			var picked := str(chip.get_meta("category", "")) == _category
			(chip as Button).theme_type_variation = "PrimaryButton" if picked else "GhostButton"


## A request's conversation, newest at the bottom, and the reply box.
func _show_thread(id: int) -> void:
	var ticket := _find(id)
	if ticket.is_empty():
		_show_list()
		return
	_set_view(str(ticket.get("subject", "Your request")), true)
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # The player's own subject.
	_open_id = id
	var status := str(ticket.get("status", "open"))
	var line := AppTheme.hbox(8)
	line.add_child(AppTheme.pill(Support.status_label(status), Support.status_color(status), Color.WHITE, 14))
	var meta := AppTheme.label("%s · #%d" % [Support.category_label(str(ticket.get("category", ""))), id], "", 14, AppTheme.MUTED)
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(meta)
	if status != "closed":
		line.add_child(ProfileUi.small_button("Solved", "Ghost", _close_ticket.bind(id), 36))
	_content.add_child(line)
	var messages := AppTheme.vbox(8)
	for message: Variant in ticket.get("messages", []):
		if message is Dictionary:
			messages.add_child(_bubble(message))
	var scroll := AppTheme.dialog_body(messages, 120.0)
	_content.add_child(scroll)
	_scroll_to_end.call_deferred(scroll)
	if status == "closed":
		_content.add_child(ProfileUi.note("Closed. Write again to open it.", 15))
	var row := AppTheme.hbox(8)
	_message = _message_input("Write to the team...")
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_message)
	_send = AppTheme.button("Send", "Primary", _submit_reply.bind(id), 48)
	_send.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(_send)
	_content.add_child(row)
	_error = AppTheme.label("", "", 15, AppTheme.RED)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.visible = false
	_content.add_child(_error)
	if int(ticket.get("unread", 0)) > 0:
		ticket["unread"] = 0
		Support.mark_read(id)
		_mark_bell_read(id)


func _bubble(message: Dictionary) -> Control:
	var team := str(message.get("author", "")) == "team"
	var holder := AppTheme.hbox(0)
	if not team:
		holder.add_child(AppTheme.spacer())
	var card := AppTheme.card("Row")
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 6.0
	if not team:
		card.self_modulate = Color(0.86, 0.93, 1.0)  # The player's own, tinted like a sent message.
	var box := AppTheme.vbox(4)
	card.add_child(box)
	var who := "You"
	if team:
		var name := str(message.get("team_name", ""))
		who = Lang.t("Salpak Generals! team") + ("" if name in ["", "<null>"] else " · " + name)
	box.add_child(AppTheme.label("%s · %s" % [who, _when(str(message.get("created_at", "")))], "", 13, AppTheme.PURPLE if team else AppTheme.MUTED))
	var body := ProfileUi.wrap(str(message.get("body", "")), 16)
	body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # What the player or the team wrote.
	box.add_child(body)
	holder.add_child(card)
	if team:
		holder.add_child(AppTheme.spacer())
	return holder


func _scroll_to_end(scroll: ScrollContainer) -> void:
	if not is_instance_valid(scroll):
		return
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


## The support address under the list, when the server has one.
func _add_email_line() -> void:
	var address := str(ServerConfig.get_value("support_email", ""))
	if address not in ["", "<null>"]:
		_content.add_child(ProfileUi.note(Lang.t("Or email us: %s") % address, 14))


# --- Sending ------------------------------------------------------------------------------------------

func _submit_new() -> void:
	if _busy:
		return
	var fields := {"category": _category, "subject": _subject.text.strip_edges(), "message": _text_of(_message)}
	if _guest:
		fields["email"] = _email.text.strip_edges()
		if _name.text.strip_edges() != "":
			fields["name"] = _name.text.strip_edges()
	var problem := Support.problem(fields, _guest)
	if problem != "":
		_show_error(problem)
		return
	_busy = true
	_send.disabled = true
	_send.text = "Sending..."
	var res: Dictionary = await Support.send_new(fields)
	_busy = false
	if not is_inside_tree():
		return
	_send.disabled = false
	_send.text = "Send"
	if not res.ok:
		_show_error(res.error if res.error != "" else "Couldn't send it. Please try again.")
		return
	if _guest:
		_set_view("Help & support", false)
		_content.add_child(ProfileUi.heading("Thanks, we got it!", 24))
		_content.add_child(ProfileUi.wrap(Lang.t("We'll answer at %s, usually within a day or two.") % fields["email"], 16))
		_content.add_child(AppTheme.button("OK", "Primary", ui.close_dialog, 50))
		return
	_category = ""
	var ticket: Variant = res.data.get("ticket")
	if ticket is Dictionary:
		_replace(ticket)
		ui.toast("Sent! We'll answer here and by email.", AppTheme.MINT)
		_show_thread(int(ticket.get("id", 0)))
	else:
		_load()


func _submit_reply(id: int) -> void:
	var text := _text_of(_message)
	if _busy or text.length() < 2:
		return
	_busy = true
	_send.disabled = true
	var res: Dictionary = await Support.reply(id, text)
	_busy = false
	if not is_inside_tree():
		return
	_send.disabled = false
	if not res.ok:
		_show_error(res.error if res.error != "" else "Couldn't send it. Please try again.")
		return
	if res.data.get("ticket") is Dictionary:
		_replace(res.data["ticket"])
	_show_thread(id)


func _close_ticket(id: int) -> void:
	var res: Dictionary = await Support.close(id)
	if not is_inside_tree():
		return
	if res.ok and res.data.get("ticket") is Dictionary:
		_replace(res.data["ticket"])
		ui.toast("Glad it's sorted!", AppTheme.MINT)
		_show_thread(id)
	elif not res.ok:
		ui.toast(res.error if res.error != "" else "Couldn't close it just now.", AppTheme.RED)


func _show_error(text: String) -> void:
	if _error:
		_error.text = text
		_error.visible = true


## The bell's row for this request goes read with it.
func _mark_bell_read(id: int) -> void:
	var ids: Array = []
	for item: Variant in Social.notices:
		if item is Dictionary and str(item.get("kind", "")) == "support" and not bool(item.get("read", false)):
			var action: Dictionary = item.get("action") if item.get("action") is Dictionary else {}
			if int(action.get("ticket_id", 0)) == id:
				ids.append(item.get("id"))
	if not ids.is_empty():
		Social.mark_notices_read(ids)


# --- Helpers ----------------------------------------------------------------------------------------

## Several lines where the platform's keyboard allows it; the browser's needs a one-line field
## (WebTextInput lays a real <input> over it so phones open their keyboard).
func _message_input(placeholder: String) -> Control:
	if OS.has_feature("web"):
		var field := AppTheme.field(placeholder)
		field.max_length = Support.MESSAGE_MAX
		return field
	var text := TextEdit.new()
	text.placeholder_text = placeholder
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.custom_minimum_size.y = 96.0 if _narrow else 120.0
	text.scroll_fit_content_height = false
	return text


func _text_of(input: Control) -> String:
	var text := ""
	if input is LineEdit:
		text = (input as LineEdit).text
	elif input is TextEdit:
		text = (input as TextEdit).text
	return text.strip_edges().left(Support.MESSAGE_MAX)


## "Today 14:05", "Nov 28" or "" from an ISO 8601 time.
static func _when(iso: String) -> String:
	if iso.length() < 16:
		return ""
	var unix := Time.get_unix_time_from_datetime_string(iso.substr(0, 19))
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var local := Time.get_datetime_dict_from_unix_time(int(unix) + bias)
	var today := Time.get_datetime_dict_from_system()
	if local["year"] == today["year"] and local["month"] == today["month"] and local["day"] == today["day"]:
		return Lang.t("Today %02d:%02d") % [local["hour"], local["minute"]]
	return "%s %d" % [Seasons.MONTHS[clampi(int(local["month"]) - 1, 0, 11)], int(local["day"])]
