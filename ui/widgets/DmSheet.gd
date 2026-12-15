class_name DmSheet
extends PanelContainer
## A direct-message conversation with a friend, over the current screen: their photo, name and
## level, the messages (ChatView: text, emoji and GIFs), and an input row with emoji and GIF
## pickers. Live through Social.direct_message; opening it marks the thread read, and while it's
## open new messages from this friend don't toast.
##
##     DmSheet.open(ui, friend)  # friend: a PlayerCard {id, username, rank_tier, avatar_url}

var ui: UIRoot
var user: Dictionary = {}

var _chat: ChatView
var _field: LineEdit
var _send: Button
var _emoji: EmojiPicker
var _gifs: GifPicker
var _gif_button: Button
var _note: Label
var _busy := false
var _main: VBoxContainer  # The conversation, the note and the input row.
var _side: VBoxContainer  # Landscape phones: the open picker sits here, beside the conversation.
var _row: HBoxContainer


static func open(root: UIRoot, friend: Dictionary) -> void:
	if root == null or int(friend.get("id", 0)) <= 0:
		return
	var sheet := DmSheet.new()
	sheet.ui = root
	sheet.user = friend
	ProfileUi.overlay(root, sheet, 600)


func _init() -> void:
	theme_type_variation = "CardPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	var narrow := UiScale.narrow(self) or AppTheme.short_screen(self)  # Phones: slimmer padding and heading.
	AppTheme.set_card_padding(self, narrow)
	var box := AppTheme.vbox(10)
	add_child(box)

	var head := AppTheme.hbox(10)
	var avatar := AvatarView.new(44.0 if narrow else 52.0)
	avatar.set_user(user)
	ProfileUi.opens_player_card(avatar, user)
	head.add_child(avatar)
	var names := AppTheme.vbox(2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := AppTheme.label(str(user.get("username", "Friend")), "HeadingLabel", 24 if narrow else 28)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(title)
	if user.get("rank_tier") != null:
		var level := LevelPill.make(user["rank_tier"], narrow)
		level.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		names.add_child(level)
	head.add_child(names)
	head.add_child(ProfileUi.close_x(_close, 42))
	box.add_child(head)

	var split := AppTheme.hbox(12)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(split)
	_main = AppTheme.vbox(10)
	_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(_main)
	_side = AppTheme.vbox(0)
	_side.visible = false
	split.add_child(_side)
	_chat = ChatView.new()
	_main.add_child(_chat)
	_note = ProfileUi.note("Loading messages...", 15)
	_main.add_child(_note)

	_emoji = EmojiPicker.new()
	_emoji.visible = false
	_emoji.picked.connect(func(emoji: String) -> void:
		_field.insert_text_at_caret(emoji)
		_field.grab_focus())
	_main.add_child(_emoji)
	_gifs = GifPicker.new()
	_gifs.visible = false
	_gifs.picked.connect(_send_gif)
	_main.add_child(_gifs)

	var row := AppTheme.hbox(6)
	_row = row
	var emoji_button := AppTheme.button("", "Ghost", func() -> void:
		_gifs.visible = false
		_emoji.visible = not _emoji.visible
		_fit(), 46)
	emoji_button.icon = EmojiPicker.icon("smile")
	emoji_button.add_theme_constant_override("icon_max_width", 24)
	emoji_button.tooltip_text = "Emoji"
	ChatView.compact_button(emoji_button)
	row.add_child(emoji_button)
	_gif_button = ChatView.gif_button(func() -> void:
		_emoji.visible = false
		_gifs.visible = not _gifs.visible
		_fit())
	_gif_button.visible = false
	row.add_child(_gif_button)
	_field = AppTheme.field(Lang.t("Message %s...") % str(user.get("username", Lang.t("your friend"))))
	_field.max_length = Social.MAX_CHAT_LENGTH
	_field.custom_minimum_size.y = 46
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.text_submitted.connect(func(_text: String) -> void: _submit())
	row.add_child(_field)
	_send = AppTheme.button("Send", "Primary", _submit, 46)
	ChatView.compact_button(_send)
	row.add_child(_send)
	_main.add_child(row)

	_fit()
	Social.direct_message.connect(_on_message)
	Social.open_dm_user = int(user.get("id", 0))
	tree_exiting.connect(func() -> void:
		if Social.open_dm_user == int(user.get("id", 0)):
			Social.open_dm_user = 0)
	_load()
	_gif_button.visible = await Social.gifs_enabled()


## The conversation takes about half the screen, less while a picker is open, and never more than
## the screen leaves, so the sheet with the input row always fits (phones in landscape included).
## On short landscape screens an open picker moves beside the conversation (the sheet widens), so
## the messages and the input row keep their room; elsewhere it sits above the input row.
func _fit() -> void:
	var view := SafeArea.size(self)
	var landscape := view.x > view.y and view.y < 560.0
	var open: Control = _gifs if _gifs.visible else (_emoji if _emoji.visible else null)
	var side := landscape and open != null
	for picker: Control in [_emoji, _gifs]:
		var home: Control = _side if side else _main
		if picker.get_parent() != home:
			picker.reparent(home, false)
			if home == _main:
				_main.move_child(picker, _row.get_index())  # Above the input row.
	_side.visible = side
	_side.custom_minimum_size.x = 236.0 if side else 0.0  # Room for the search box and two GIF columns.
	_gifs.set_columns(2 if side and view.x < 800.0 else 3)  # Small phones: a slimmer side pane.
	_emoji.set_columns(6 if side else EmojiPicker.COLUMNS)  # Six fit the side pane's 236 px.
	_gifs.set_list_height()
	if side:  # Beside the messages the GIF list gets the sheet's height (under the heading).
		var column := _room() - get_theme_stylebox("panel").get_minimum_size().y 			- (get_child(0).get_child(0) as Control).get_combined_minimum_size().y - 10.0
		_gifs.set_list_height(clampf(column - _gifs.height_around_list(), 96.0, GifPicker.TILE.y * 2 + 24))
	_set_width(minf(980.0, view.x - 24.0) if side else 600.0)
	var picker_room := 0.0
	if not side and _gifs.visible:
		picker_room = 270.0
	elif not side and _emoji.visible:
		picker_room = 180.0
	var share := 0.52 if landscape else 0.45
	_chat.custom_minimum_size.y = clampf(view.y * share - picker_room, 96.0, 460.0)
	_fit_chat.call_deferred()


## The screen's height for the sheet (in its overlay frame), less a margin above and below.
func _room() -> float:
	var view := SafeArea.size(self)
	return view.y / maxf(get_global_transform().get_scale().y, 0.01) - AppTheme.DIALOG_MARGIN * 2.0


## Shrinks the conversation when the sheet would still be taller than the screen.
func _fit_chat() -> void:
	if not is_inside_tree():
		return
	var over := get_combined_minimum_size().y - _room()
	if over > 0.0:
		_chat.custom_minimum_size.y = maxf(96.0, _chat.custom_minimum_size.y - over)


## The sheet's width on its overlay (AppTheme.centered keeps it at most `width`).
func _set_width(width: float) -> void:
	var scroll := get_parent()
	while scroll != null and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	if scroll == null:
		return
	for connection: Dictionary in (scroll as Control).resized.get_connections():
		(scroll as Control).resized.disconnect(connection["callable"])
	(scroll as Control).resized.connect(AppTheme._fit_width.bind(scroll, self, width))
	AppTheme._fit_width(scroll as Control, self, width)


func _load() -> void:
	var id := int(user.get("id", 0))
	Social.mark_dm_read(id)
	var res: Dictionary = await Social.dm_history(id)
	if not is_inside_tree():
		return
	if not res.ok:
		_note.text = res.error if res.error != "" else "Couldn't load the messages."
		return
	if res.data.get("user") is Dictionary:
		user.merge(res.data["user"], true)
	var messages: Array = []
	for message: Variant in res.data.get("data", []):
		if message is Dictionary:
			messages.append(_chat_message(message))
	_chat.set_messages(messages)
	_note.visible = messages.is_empty()
	_note.text = Lang.t("Say hi to %s! Only the two of you can see this.") % str(user.get("username", Lang.t("your friend")))


## A DM in ChatView's shape (the sender's card for the photo and name).
func _chat_message(message: Dictionary) -> Dictionary:
	var mine := int(message.get("from", 0)) == int(ApiManager.user.get("id", -1))
	return {"id": "dm%s" % str(message.get("id", "")), "user": ApiManager.user if mine else user, "mine": mine,
		"kind": message.get("kind", "text"), "body": message.get("body", ""), "gif": message.get("gif"),
		"created_at": message.get("created_at", "")}


func _on_message(message: Dictionary, _from: Dictionary) -> void:
	var id := int(user.get("id", 0))
	var me := int(ApiManager.user.get("id", -1))
	var between := (int(message.get("from", 0)) == id and int(message.get("to", 0)) == me) \
		or (int(message.get("from", 0)) == me and int(message.get("to", 0)) == id)
	if between and is_instance_valid(_chat):
		_note.visible = false
		_chat.add_message(_chat_message(message))


func _submit() -> void:
	if _busy or _field.text.strip_edges() == "":
		return
	_busy = true
	var res: Dictionary = await Social.send_dm(int(user.get("id", 0)), _field.text)
	_busy = false
	if res.ok:
		_field.text = ""
		_emoji.visible = false
		_fit()
	elif res.error != "":
		ui.toast(res.error, AppTheme.RED)


func _send_gif(gif: Dictionary) -> void:
	_gifs.visible = false
	_fit()
	var res: Dictionary = await Social.send_dm_gif(int(user.get("id", 0)), gif)
	if not res.ok and res.error != "":
		ui.toast(res.error, AppTheme.RED)


func _close() -> void:
	ui.close_dialog()
