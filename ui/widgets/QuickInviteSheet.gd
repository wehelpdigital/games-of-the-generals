class_name QuickInviteSheet
extends PanelContainer
## "Invite a friend": your table is open and this is the link to it. A button per app
## (Share.PLATFORMS) and the device's own share sheet send it with an invite line; the link shows
## underneath with Copy. Whoever opens it first sits down opposite you: a new player signs up first
## and comes straight to the table (Social keeps the link through that). Closing it leaves you
## waiting at the table, where the HUD's RoomShareWidget can bring it back. Landscape phones get two
## columns, like the share dialog.
##
##     QuickInviteSheet.start(ui)                               # The rules, your table, then this.
##     QuickInviteSheet.open(ui, await Social.room_link(id))    # A link to a room you host.

var ui: UIRoot
var link: Dictionary  ## Social.quick_invite / room_link's answer: url, data.expires_at.
var _busy := false


## Asks the powerup rules (the last choice is remembered), opens your table (the room you're
## hosting, or a new private one) and shows the link to it.
static func start(root: UIRoot) -> void:
	if not ApiManager.is_logged_in():
		root.show_screen("auth", {"mode": "register", "next": "home"})
		return
	GameOptions.ask(root, {
		"title": "Invite a friend",
		"subtitle": "Your friend plays by your rules.",
		"confirm": "Get my link",
	}, func(mode: String) -> void: _open_table(root, mode))


static func _open_table(root: UIRoot, mode: String) -> void:
	var res: Dictionary = await Social.quick_invite(mode)
	if res.ok:
		open(root, res)
		return
	var busy_id := int(res.data.get("match_id", 0)) if res.data is Dictionary else 0
	if int(res.status) == 409 and busy_id > 0:
		root.confirm("You're already in a match. Jump back into it?", "Resume", func() -> void: GameSession.open_match(busy_id), false)
		return
	root.toast(str(res.error) if str(res.error) != "" else "Couldn't open your table. Try again.", AppTheme.RED)


static func open(root: UIRoot, res: Dictionary) -> void:
	var sheet := QuickInviteSheet.new()
	sheet.ui = root
	sheet.link = res
	ProfileUi.overlay(root, sheet, 820.0 if AppTheme.short_screen(root) else 480.0)


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var short := AppTheme.short_screen(self)
	AppTheme.set_card_padding(self, short or UiScale.narrow(self))
	var columns := BoxContainer.new()
	columns.vertical = not short
	columns.add_theme_constant_override("separation", 18 if short else 12)
	add_child(columns)
	var box := AppTheme.vbox(10 if short else 12)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(box)
	var head := AppTheme.hbox(10)
	head.add_child(TileIcon.new("users", Vector2(34, 34) if short else Vector2(40, 40)))
	head.add_child(ProfileUi.heading("Invite a friend", 26 if short else 30))
	box.add_child(head)
	box.add_child(ProfileUi.wrap("Your table is ready. Send this link: the first friend to open it sits down opposite you. "
		+ "New players sign up first, then come straight here.", 16 if short else 17, AppTheme.MUTED))
	var row := AppTheme.hbox(8)
	var field := AppTheme.field("")
	field.text = str(link.get("url", ""))
	field.editable = false
	field.select_all_on_focus = true
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 44 if short else 48
	row.add_child(field)
	row.add_child(AppTheme.button("Copy", "Secondary", _share.bind("copy_link"), 44 if short else 48))
	box.add_child(row)
	field.add_theme_stylebox_override("read_only", field.get_theme_stylebox("normal"))  # Plain to read, not greyed out.
	field.add_theme_color_override("font_uneditable_color", AppTheme.INK)
	box.add_child(ProfileUi.note(_lifetime(), 15))

	var side := AppTheme.vbox(10 if short else 12)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(side)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var height := 46.0 if short else 52.0
	for entry: Dictionary in Share.PLATFORMS:
		if entry["key"] == "copy_link":
			continue  # Copy sits beside the link.
		var b := ShareSheet.app_button(entry, _share.bind(str(entry["key"])), height)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	if Share.can_device_share():
		var more := AppTheme.button("More apps...", "Ghost", _share.bind("other"), height)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(more)
	side.add_child(grid)
	side.add_child(AppTheme.button("Wait at the table", "Ghost", func() -> void: ui.close_dialog(), 44 if short else 48))


## "Works once, for the next 30 minutes."
func _lifetime() -> String:
	var data: Variant = link.get("data")
	var until := GameSession.parse_time((data as Dictionary).get("expires_at", "")) if data is Dictionary else 0.0
	var minutes := ceili((until - Time.get_unix_time_from_system()) / 60.0) if until > 0.0 else 30
	return (Lang.t("Works once, for the next %d minute.") if minutes <= 1 else Lang.t("Works once, for the next %d minutes.")) % maxi(minutes, 1)


func _share(platform: String) -> void:
	if _busy:
		return
	_busy = true
	if not await Share.share_to(ui, platform, ui.close_dialog, str(link.get("url", Share.URL)), Share.invite_message()):
		_busy = false
