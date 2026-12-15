extends PanelContainer
## Dashboard card (DashboardRegistry "main", after the missions): invite friends. "Play a friend"
## opens your table with a link to it (QuickInviteSheet). Under it, sharing the game: the picture a
## shared link shows (the share card), then one button per app (Facebook, Messenger, X, WhatsApp,
## Copy link, and the device's own share sheet where the browser has one); a tap shares straight
## away and earns the daily sharing XP (Share.share_to).

var _ui: UIRoot
var _busy := false
var _picture: TextureRect


func _init() -> void:
	theme_type_variation = "CardPanel"
	var box := AppTheme.vbox(10)
	add_child(box)
	var head := AppTheme.hbox(8)
	var glyph := TileIcon.new("share", Vector2(24, 24))
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(glyph)
	head.add_child(ProfileUi.eyebrow("Invite friends", AppTheme.PINK.darkened(0.25)))
	var perk := AppTheme.label("+XP & credits daily", "MutedLabel", 14)
	perk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	perk.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Long languages wrap instead of widening the card.
	head.add_child(perk)
	box.add_child(head)
	var play := ProfileUi.play_button("Play a friend", "Send a link to your table", AppTheme.PINK,
		func() -> void: QuickInviteSheet.start(_ui), 58, "users")
	box.add_child(play)
	box.add_child(ProfileUi.wrap("Or challenge everyone to a battle of hidden ranks. Your link shows this:", 15, AppTheme.MUTED))
	_picture = TextureRect.new()
	_picture.texture = Share.CARD
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.custom_minimum_size.y = 120
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.resized.connect(_fit_picture)
	box.add_child(_picture)
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 8)
	buttons.add_theme_constant_override("v_separation", 8)
	for entry: Dictionary in Share.PLATFORMS:
		var b := ShareSheet.app_button(entry, _share.bind(str(entry["key"])), 42)
		b.add_theme_font_size_override("font_size", 16)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(b)
	if Share.can_device_share():
		var more := AppTheme.button("More apps...", "Ghost", _share.bind("other"), 42)
		more.add_theme_font_size_override("font_size", 16)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(more)
	box.add_child(buttons)


func setup(dashboard: Screen) -> void:
	if UiScale.narrow(dashboard):  # Phones: slimmer padding, like the missions card.
		var style := get_theme_stylebox("panel", "CardPanel").duplicate() as StyleBoxFlat
		if style:
			style.set_content_margin_all(12)
			add_theme_stylebox_override("panel", style)
	_ui = dashboard.ui


## The share card keeps its shape (1200x630) at the card's width.
func _fit_picture() -> void:
	var height := roundf(_picture.size.x * 630.0 / 1200.0)
	if absf(_picture.custom_minimum_size.y - height) > 1.0:
		_picture.custom_minimum_size.y = clampf(height, 80.0, 220.0)


func _share(platform: String) -> void:
	if _busy:
		return
	_busy = true
	await Share.share_to(_ui, platform)
	_busy = false
