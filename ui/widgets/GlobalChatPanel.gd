class_name GlobalChatPanel
extends PanelContainer
## Dashboard panel: the everyone-online chat room. Live through the public `global` channel
## (Social), history from GET /api/chat/global. Logged-out players can read along and get a
## "Log in to chat" button instead of the input row. It folds down to its header (folded by
## default on phones held upright); while folded, a badge counts new messages from others.
## On short screens (landscape phones) the home's column sets its height: the message list takes
## what the header and the input row leave, and scrolls. When the keyboard leaves even less (the
## page gets shorter), only the input row shows, at the bottom, so it stays whole on the screen.

const MIN_HEIGHT := 320.0  ## Tall enough for a few messages; the home stretches it to fill its column.
const SHORT_SCREEN := 560.0  ## Screens shorter than this (landscape phones) give the panel its height.
const TINY_SCREEN := 300.0  ## Shorter than this (a keyboard up), the input row keeps the room.
const PADDING := 16
const NARROW := 340.0  ## Narrower than this (a 667 px landscape phone), the LIVE / OFFLINE pill is left out...
const NARROW_PHONE := 500.0  ## ...or than this on phones, whose bigger text needs the room for the title.

var ui: UIRoot

var _live: PanelContainer
var _chat: ChatView
var _input_row: HBoxContainer
var _login_row: Control
var _field: LineEdit
var _send: Button
var _picker: EmojiPicker
var _gifs: GifPicker
var _gif_button: Button
var _loading := false
var _well: PanelContainer
var _fold: Button
var _badge: UnreadBadge
var _online_box: HBoxContainer  # "(green dot) 12 online"
var _online: Label
var _box: VBoxContainer
var _header: HBoxContainer
var _style: StyleBoxFlat
var _collapsed := false
var _folded_once := false


func _init() -> void:
	theme_type_variation = "CardPanel"
	custom_minimum_size = Vector2(300, MIN_HEIGHT)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style = ProfileUi.box(AppTheme.PAPER, 24, 4)  # In the interface theme's corner style.
	_style.set_content_margin_all(PADDING)
	_style.shadow_color = Color(AppTheme.INK, 0.3)
	_style.shadow_offset = Vector2(0, 6)
	_style.shadow_size = 2
	add_theme_stylebox_override("panel", _style)

	var box := AppTheme.vbox(10)
	add_child(box)
	_box = box
	var header := AppTheme.hbox(8)
	_header = header
	var icon := TileIcon.new("chat", Vector2(28, 28))  # In the interface theme's icon style.
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(icon)
	var title := AppTheme.label("Global Chat", "HeadingLabel", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AppTheme.fit_label(title, 15)  # Narrow chat columns (landscape phones), wide theme fonts.
	title.custom_minimum_size.x = 60
	header.add_child(title)
	_online_box = AppTheme.hbox(5)
	_online_box.visible = false
	_online_box.tooltip_text = "Players active in the last few minutes"
	_online_box.mouse_filter = Control.MOUSE_FILTER_PASS
	var dot := Panel.new()
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = AppTheme.MINT
	dot_style.set_corner_radius_all(6)
	dot.add_theme_stylebox_override("panel", dot_style)
	dot.custom_minimum_size = Vector2(11, 11)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_online_box.add_child(dot)
	_online = AppTheme.label("", "MutedLabel", 15)
	_online.add_theme_color_override("font_color", AppTheme.MINT.darkened(0.3))
	_online.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_online_box.add_child(_online)
	header.add_child(_online_box)  # The title takes the free room, so this sits by the status pill.
	_live = AppTheme.pill("OFFLINE", AppTheme.MUTED, Color.WHITE, 13)
	_live.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_live)
	resized.connect(func() -> void: _live.visible = size.x >= (NARROW_PHONE if UiScale.is_phone() else NARROW))  # The title keeps the room.
	_fold = AppTheme.button("Hide", "Ghost", func() -> void: set_collapsed(not _collapsed), 40)
	_fold.add_theme_font_size_override("font_size", 16)
	ChatView.compact_button(_fold)
	_badge = UnreadBadge.new()
	_fold.add_child(_badge)
	header.add_child(_fold)
	box.add_child(header)

	var well := PanelContainer.new()
	var well_style := ProfileUi.box(AppTheme.PAPER.darkened(0.05), 16, 0)
	well_style.set_content_margin_all(8)
	well.add_theme_stylebox_override("panel", well_style)
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_well = well
	_chat = ChatView.new()
	_chat.dense = UiScale.is_phone()  # Small lines, so many messages fit (mobile games' chats).
	well.add_child(_chat)
	box.add_child(well)

	_picker = EmojiPicker.new()
	_picker.visible = false
	_picker.picked.connect(_on_emoji)
	box.add_child(_picker)
	_gifs = GifPicker.new()
	_gifs.visible = false
	_gifs.picked.connect(_send_gif)
	box.add_child(_gifs)

	_input_row = AppTheme.hbox(6)
	var emoji := AppTheme.button("", "Ghost", func() -> void:
		_gifs.visible = false
		_picker.visible = not _picker.visible, 46)
	emoji.icon = EmojiPicker.icon("smile")
	emoji.add_theme_constant_override("icon_max_width", 24)
	emoji.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	emoji.tooltip_text = "Emoji"
	ChatView.compact_button(emoji)
	_input_row.add_child(emoji)
	_gif_button = ChatView.gif_button(func() -> void:
		_picker.visible = false
		_gifs.visible = not _gifs.visible)
	_gif_button.visible = false  # Shown once the server says GIFs are on.
	_input_row.add_child(_gif_button)
	_field = AppTheme.field("Say hi to everyone...")
	_field.max_length = Social.MAX_CHAT_LENGTH
	_field.custom_minimum_size.y = 46
	_field.add_theme_constant_override("minimum_character_width", 2)  # Narrow columns (landscape phones).
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.text_submitted.connect(func(_text: String) -> void: _submit())
	_input_row.add_child(_field)
	_send = AppTheme.button("Send", "Primary", _submit, 46)
	_send.add_theme_font_size_override("font_size", 20)
	ChatView.compact_button(_send)
	_input_row.add_child(_send)
	box.add_child(_input_row)

	_login_row = AppTheme.button("Log in to chat", "Secondary", _login, 48)
	box.add_child(_login_row)

	Social.global_message.connect(_on_message)
	Social.live_changed.connect(func(_live_now: bool) -> void: _refresh_live())
	ApiManager.auth_changed.connect(func(_logged_in: bool) -> void: _refresh_input())
	_refresh_input()


## Players online, from GET /api/online (the server counts accounts active in the last minutes).
func _refresh_online() -> void:
	if not is_visible_in_tree():
		return
	var res := await ApiManager.request(HTTPClient.METHOD_GET, "/api/online", null, false)
	if res.ok and res.data.has("online"):
		var count := int(res.data["online"])
		_online.text = Lang.t("%s online") % AppTheme.num(count)
		_online_box.visible = count > 0


## DashboardRegistry hook.
func setup(dashboard: Screen) -> void:
	ui = dashboard.ui
	_fold_on_phones.call_deferred()


## Phones start folded so the dashboard isn't all chat; after that the player decides.
func _fold_on_phones() -> void:
	if _folded_once or not is_inside_tree():
		return
	_folded_once = true
	var view := SafeArea.size(self)
	set_collapsed(view.y > view.x)


## Folds the panel down to its header (or opens it). Opening clears the unread badge.
func set_collapsed(collapsed: bool) -> void:
	_collapsed = collapsed
	if collapsed:
		_picker.visible = false
		_gifs.visible = false
		_input_row.visible = false
		_login_row.visible = false
	else:
		_refresh_input()
		_badge.set_count(0)
		_chat.scroll_to_end()
	_fold.text = "Open" if collapsed else "Hide"
	_fit_height()


## Its height for the screen: MIN_HEIGHT at least on tall screens; on short ones whatever the home's
## column leaves (the message list shrinks and scrolls). On very short ones (the keyboard up) just
## the input row with slim padding, at the bottom of the column, so it stays whole on the screen.
func _fit_height() -> void:
	var view_height := SafeArea.size(self).y if is_inside_tree() else 720.0
	var short := view_height < SHORT_SCREEN
	var tiny := view_height < TINY_SCREEN and not _collapsed
	custom_minimum_size.y = 0.0 if _collapsed or short else maxf(MIN_HEIGHT, custom_minimum_size.y)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN if _collapsed else Control.SIZE_EXPAND_FILL
	_header.visible = not tiny
	_well.visible = not _collapsed and not tiny
	_box.alignment = BoxContainer.ALIGNMENT_END if tiny else BoxContainer.ALIGNMENT_BEGIN
	_style.set_content_margin_all(8 if tiny else (12 if short else PADDING))
	update_minimum_size()


func is_collapsed() -> bool:
	return _collapsed


func unread() -> int:
	return _badge.count


## DashboardRegistry hook: called whenever the dashboard opens.
func refresh() -> void:
	_refresh_input()
	_refresh_live()
	_refresh_online()
	if not Social.is_live():
		Social.connect_realtime()
	if _loading:
		return
	_loading = true
	var res: Dictionary = await Social.load_global()
	_loading = false
	if res.ok or _chat.message_count() == 0:
		_chat.set_messages(Social.global_messages)
	if _chat.message_count() == 0:
		_chat.add_system("No messages yet. Start the conversation!" if res.ok else "Chat is offline right now.")


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_height)
	_fit_height()
	var timer := Timer.new()  # Keeps the online count fresh while the panel is shown.
	timer.wait_time = 30.0
	timer.autostart = true
	timer.timeout.connect(_refresh_online)
	add_child(timer)
	if _chat.message_count() == 0 and not Social.global_messages.is_empty():
		_chat.set_messages(Social.global_messages)


func _login() -> void:
	if ui:
		ui.show_screen("auth", {"next": "home"})


func _on_message(message: Dictionary) -> void:
	if _chat.add_message(message) and _collapsed and not ChatView.is_mine(message):
		_badge.set_count(_badge.count + 1)


func _on_emoji(emoji: String) -> void:
	_field.insert_text_at_caret(emoji)
	_field.grab_focus()


func _send_gif(gif: Dictionary) -> void:
	_gifs.visible = false
	var res: Dictionary = await Social.send_global_gif(gif)
	if not res.ok and res.error != "" and ui:
		ui.toast(res.error, AppTheme.RED)


func _submit() -> void:
	var text := _field.text
	if Social.clean(text, Social.MAX_CHAT_LENGTH) == "":
		return
	_send.disabled = true
	var res: Dictionary = await Social.send_global(text)
	_send.disabled = false
	if res.ok:
		_field.text = ""
		_picker.visible = false
	elif res.error != "" and ui:
		ui.toast(res.error, AppTheme.RED)


func _refresh_input() -> void:
	if _collapsed:
		return
	var logged_in := ApiManager.is_logged_in()
	_input_row.visible = logged_in
	_login_row.visible = not logged_in
	if not logged_in:
		_picker.visible = false
		_gifs.visible = false
	elif not _gif_button.visible:
		_gif_button.visible = await Social.gifs_enabled()


func _refresh_live() -> void:
	var live := Social.is_live()
	AppTheme.set_pill(_live, "LIVE" if live else "OFFLINE", AppTheme.MINT if live else AppTheme.MUTED)
