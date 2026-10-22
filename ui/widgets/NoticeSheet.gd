class_name NoticeSheet
extends PanelContainer
## The bell's sheet, over the current screen: running announcements pinned at the top (megaphone,
## accent colour), then notifications grouped Today / Earlier, each with its icon or the player's
## photo, title, text and time. A tap does what the entry is about: opens the DM thread, Friends,
## the shop or a screen, a web link, or (announcements) shows the whole note; invites and rematch
## offers get Play buttons. "Mark all read" at the top; more pages load at the bottom.
##
##     NoticeSheet.open(ui)

const BODY_LINES := 2  # Lines of text an entry shows before it's opened.

var ui: UIRoot

var _list: VBoxContainer
var _note: Label
var _mark_all: Button
var _more: Button
var _scroll: ScrollContainer
var _expanded: Dictionary = {}  # id -> true: announcements showing their whole text
var _loading := false


static func open(root: UIRoot) -> void:
	if root == null or not ApiManager.is_logged_in():
		return
	var sheet := NoticeSheet.new()
	sheet.ui = root
	ProfileUi.overlay(root, sheet, 620)


func _init() -> void:
	theme_type_variation = "CardPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	var narrow := UiScale.narrow(self)
	AppTheme.set_card_padding(self, narrow)
	var box := AppTheme.vbox(10)
	add_child(box)

	var head := AppTheme.hbox(10)
	var bell := TileIcon.new("alert", Vector2(34, 34) if narrow else Vector2(40, 40))
	bell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(bell)
	var title := AppTheme.label("Notifications", "HeadingLabel", 24 if narrow else 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	head.add_child(title)
	_mark_all = ProfileUi.small_button("Mark all read", "Ghost", _mark_all_read, 42)
	if not narrow:
		head.add_child(_mark_all)
	head.add_child(ProfileUi.small_button("Close", "Ghost", _close, 42))
	box.add_child(head)
	if narrow:  # Phones: the title keeps its room; Mark all read gets a row of its own.
		_mark_all.size_flags_horizontal = Control.SIZE_SHRINK_END
		box.add_child(_mark_all)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size.y = clampf(get_viewport().get_visible_rect().size.y * 0.62, 180.0, 620.0)
	var room := MarginContainer.new()  # Room for hovered buttons to grow inside the scroll box.
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 4)
	_list = AppTheme.vbox(8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_child(_list)
	_scroll.add_child(room)
	box.add_child(_scroll)
	_note = ProfileUi.note("Loading...", 16)
	_list.add_child(_note)

	Social.notice_sheet_open = true
	tree_exiting.connect(func() -> void: Social.notice_sheet_open = false)
	Social.notifications_changed.connect(_render)
	_render()
	_load()


func _load() -> void:
	_loading = true
	await Social.load_notifications()
	_loading = false
	if is_inside_tree():
		_render()


func _render() -> void:
	if not is_instance_valid(_list):
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_mark_all.disabled = Social.notices_unread <= 0
	var pinned: Array[Dictionary] = []
	var today: Array[Dictionary] = []
	var earlier: Array[Dictionary] = []
	var today_key := Time.get_date_string_from_system()
	for item: Dictionary in Social.notices:
		if bool(item.get("pinned", false)):
			pinned.append(item)
		elif _local_day(str(item.get("at", ""))) == today_key:
			today.append(item)
		else:
			earlier.append(item)
	if pinned.is_empty() and today.is_empty() and earlier.is_empty():
		_note = ProfileUi.note("Loading..." if _loading else "You're all caught up! Friend requests, messages, invites and news show up here.", 16)
		_list.add_child(_note)
		return
	for item: Dictionary in pinned:
		_list.add_child(_row(item))
	for group: Array in [["Today", today], ["Earlier", earlier]]:
		if (group[1] as Array).is_empty():
			continue
		_list.add_child(ProfileUi.eyebrow(group[0]))
		for item: Dictionary in group[1]:
			_list.add_child(_row(item))
	if Social.notices_next_page > 0:
		_more = ProfileUi.small_button("Show older", "Ghost", _load_more, 42)
		_more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_list.add_child(_more)


## One entry: the icon (or the player's photo), the words, the time and an unread dot. Pinned
## announcements get the accent colour; invites and rematch offers their own buttons.
func _row(item: Dictionary) -> PanelContainer:
	var narrow := UiScale.narrow(self)
	var pinned := bool(item.get("pinned", false))
	var unread := not bool(item.get("read", false))
	var card := PanelContainer.new()
	var bg := AppTheme.PAPER.lerp(AppTheme.YELLOW, 0.22) if pinned else (AppTheme.SURFACE if unread else AppTheme.PAPER)
	var style := ProfileUi.box(bg, 16, 3 if pinned else 2, AppTheme.GOLD.darkened(0.25) if pinned else Color(AppTheme.INK, 0.35 if unread else 0.18))
	style.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", style)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_on_tap(card, _act.bind(item))

	var line := AppTheme.hbox(10)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	var user: Dictionary = item.get("user") if item.get("user") is Dictionary else {}
	var photo := 40.0 if narrow else 46.0
	if not user.is_empty():
		var avatar := AvatarView.new(photo)
		avatar.set_user(user)
		avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(avatar)
	else:
		var glyph := TileIcon.new(_glyph(item), Vector2(photo, photo))
		glyph.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(glyph)

	var words := AppTheme.vbox(2)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := AppTheme.hbox(6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := AppTheme.label(_title(item), "", 17 if narrow else 18)
	title.add_theme_font_override("font", AppTheme.heading_font())
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if unread:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", ProfileUi.box(AppTheme.RED, 6, 0))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.tooltip_text = "New"
		top.add_child(dot)
	words.add_child(top)
	var body := str(item.get("body", ""))
	if body != "":
		var text := ProfileUi.wrap(body, 15, AppTheme.MUTED)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not _expanded.has(str(item.get("id", ""))):
			text.max_lines_visible = BODY_LINES
			text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(text)
	var when := AppTheme.label(("Pinned  ·  " if pinned else "") + FriendRow.ago(str(item.get("at", ""))), "MutedLabel", 13)
	when.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(when)
	var buttons := _buttons(item)
	if buttons:
		words.add_child(buttons)
	line.add_child(words)
	return card


## Invites and rematch offers answer right here; announcements with a link get "Open".
func _buttons(item: Dictionary) -> HBoxContainer:
	var action: Dictionary = item.get("action") if item.get("action") is Dictionary else {}
	var type := str(action.get("type", ""))
	var row := AppTheme.hbox(8)
	if type == "invite" and not _expired(action):
		row.add_child(ProfileUi.small_button("Play", "Success", _act.bind(item), 40))
		row.add_child(ProfileUi.small_button("Not now", "Ghost", func() -> void:
			Social.mark_notices_read([item.get("id")])
			Social.decline_invite({"id": int(action.get("invite_id", 0))}), 40))
	elif type == "rematch":
		row.add_child(ProfileUi.small_button("Rematch", "Success", _act.bind(item), 40))
	elif bool(item.get("pinned", false)) and type in ["screen", "link"] and _expanded.has(str(item.get("id", ""))):
		row.add_child(ProfileUi.small_button("Open", "Accent", _follow.bind(item), 40))
	else:
		return null
	return row


func _act(item: Dictionary) -> void:
	var id: Variant = item.get("id")
	Social.mark_notices_read([id])
	var action: Dictionary = item.get("action") if item.get("action") is Dictionary else {}
	match str(action.get("type", "")):
		"dm":
			var user: Dictionary = item.get("user") if item.get("user") is Dictionary else {"id": int(action.get("user_id", 0))}
			DmSheet.open(ui, user)
		"friends":
			ui.close_dialog()
			ui.show_screen("friends", {"tab": str(action.get("tab", "friends")), "back": ui.current_name})
		"invite":
			if _expired(action):
				ui.toast("That invite has expired.", AppTheme.PURPLE)
				return
			var res: Dictionary = await Social.accept_invite({"id": int(action.get("invite_id", 0))})
			if res.ok:
				ui.close_dialog()
			else:
				ui.toast(str(res.error) if str(res.error) != "" else "That invite is no longer open.", AppTheme.RED)
		"rematch":
			var res: Dictionary = await Social.request_rematch(int(action.get("match_id", 0)))
			if not res.ok:
				ui.toast(str(res.error) if str(res.error) != "" else "That rematch is no longer open.", AppTheme.RED)
			elif str(res.data.get("status", "")) == "waiting":
				ui.toast("Rematch asked! Waiting for them to say yes.", AppTheme.MINT)
		"screen", "link":
			if bool(item.get("pinned", false)) and not _expanded.has(str(id)):
				_expanded[str(id)] = true  # Announcements open to their whole text first.
				_render()
				return
			_follow(item)
		_:
			# An announcement without a link: show (or fold) its whole text.
			if _expanded.has(str(id)):
				_expanded.erase(str(id))
			else:
				_expanded[str(id)] = true
			_render()


## Goes where an entry points: a game screen (the shop's Seasonal shelf for "seasonal") or a web page.
func _follow(item: Dictionary) -> void:
	var action: Dictionary = item.get("action") if item.get("action") is Dictionary else {}
	if str(action.get("type", "")) == "link":
		var url := str(action.get("url", ""))
		if url.begins_with("https://") or url.begins_with("http://"):
			OS.shell_open(url)
		return
	var screen := str(action.get("screen", ""))
	ui.close_dialog()
	if screen == "seasonal":
		ui.show_screen("shop", {"category": "seasonal"})
	elif ui.has_screen(screen):
		ui.show_screen(screen, {"back": ui.current_name})
	else:
		ui.toast("Update the game to open that.", AppTheme.PURPLE)


func _mark_all_read() -> void:
	Social.mark_notices_read([], true)


func _load_more() -> void:
	if _more:
		_more.disabled = true
	await Social.load_notifications(Social.notices_next_page)


func _close() -> void:
	ui.close_dialog()


## A tap (or click) that isn't the start of a drag-scroll.
func _on_tap(control: Control, action: Callable) -> void:
	var start := Vector2.ZERO
	control.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				start = event.global_position
			elif event.global_position.distance_to(start) < 12.0:
				action.call())


func _title(item: Dictionary) -> String:
	var title := str(item.get("title", ""))
	if str(item.get("kind", "")) == "dm" and int(item.get("count", 1)) > 1 and not bool(item.get("read", false)):
		title += "  (%d new)" % int(item["count"])
	return title


func _glyph(item: Dictionary) -> String:
	var icon := str(item.get("icon", ""))
	if icon in TileIcon.GLYPHS:
		return icon
	return "megaphone" if bool(item.get("pinned", false)) else "alert"


func _expired(action: Dictionary) -> bool:
	var at := GameSession.parse_time(str(action.get("expires_at", "")))
	return at > 0.0 and at < Time.get_unix_time_from_system()


## The local date ("2026-10-29") of an ISO time, for the Today / Earlier groups.
static func _local_day(iso: String) -> String:
	var at := GameSession.parse_time(iso)
	if at <= 0.0:
		return ""
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return Time.get_date_string_from_unix_time(int(at) + bias)
