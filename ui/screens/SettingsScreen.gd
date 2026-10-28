extends Screen
## Settings: interface theme, graphics quality (and Full screen in desktop builds), text size, battle
## clips, opponent taunts, ambience, sound and volume (plus a Sound test page with every sound), the
## music theme, purchases (No Ads and Restore purchases, in the Android app; Restore purchases on
## Steam), the Credits, the privacy policy, terms and Contact support and, while signed in, the password (change it, or set one on an account made
## with Google or Steam) and Delete account. Every choice is saved
## in user://settings.cfg and applies right away. Opened from the gear button on the title screen
## and the dashboard; Back returns to wherever it was opened from.

const GRAPHICS := [["auto", "Auto"], ["low", "Low"], ["high", "High"]]
const TEXT_SIZES := [["small", "Small"], ["normal", "Normal"], ["large", "Large"]]

var _back := "home"
var _page: Dictionary
var _graphics_note: Label
var _theme_grid: GridContainer
var _group := ""  # The UiThemes group whose themes the picker shows.
var _group_buttons := {}
var _choices: Array[Button] = []  # Graphics and text size buttons, slimmed on phones.
var _music_rows := {}  # Music theme id -> {"panel", "check", "play", "glyph"}
var _purchases: VBoxContainer  # No Ads and Restore purchases (the Android app only).
var _account: VBoxContainer  # Change or set a password and Delete account, while signed in.
var _password_button: Button  # "Change password", or "Set a password" on accounts made with Google or Steam.
var _support: Button  # Contact support: an email to the server's support address, once it has one.
var _fullscreen: CheckButton  # Desktop builds, and the web game on a phone.


func _ready() -> void:
	_page = ProfileUi.page(self, "Settings", _go_back, 620)
	var body: VBoxContainer = _page["body"]

	body.add_child(ProfileUi.eyebrow("Interface"))
	var groups := HFlowContainer.new()  # Classic, Space, Cute...: one group of tiles at a time.
	groups.add_theme_constant_override("h_separation", 8)
	groups.add_theme_constant_override("v_separation", 8)
	for group: Dictionary in UiThemes.GROUPS:
		var b := AppTheme.button(group["label"], "Ghost", _show_group.bind(group["key"]), 42)
		b.add_theme_font_size_override("font_size", 17)
		_group_buttons[group["key"]] = b
		groups.add_child(b)
	body.add_child(_hover_room(groups))
	_theme_grid = GridContainer.new()
	_theme_grid.add_theme_constant_override("h_separation", 12)
	_theme_grid.add_theme_constant_override("v_separation", 12)  # Tiles are added on first open.
	body.add_child(_hover_room(_theme_grid))
	body.add_child(ProfileUi.wrap("The look of menus, buttons and cards on this device.", 15, AppTheme.MUTED))

	body.add_child(ProfileUi.eyebrow("Graphics"))
	body.add_child(_choice_row(GRAPHICS, Graphics.get_choice(), _set_graphics))
	_graphics_note = ProfileUi.wrap("", 15, AppTheme.MUTED)
	body.add_child(_graphics_note)
	if DesktopWindow.applies():
		_fullscreen = _toggle("Full screen (F11)", DesktopWindow.SETTING, true, false,
			func(on: bool) -> void: DesktopWindow.set_fullscreen(ui, on))
		body.add_child(_fullscreen)
	elif OS.has_feature("web") and DisplayServer.is_touchscreen_available() and not OS.has_feature("web_ios"):
		# A phone's browser bars take a big bite of the screen (iPhones' Safari can't go full screen).
		_fullscreen = _toggle("Full screen (hides the browser's bars)", "web_fullscreen", false, false,
			func(on: bool) -> void:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED))
		body.add_child(_fullscreen)

	body.add_child(ProfileUi.eyebrow("Text size"))
	body.add_child(_choice_row(TEXT_SIZES, UiScale.text_size(), _set_text_size))
	body.add_child(ProfileUi.wrap("Bigger or smaller menus and text on this device.", 15, AppTheme.MUTED))

	body.add_child(ProfileUi.eyebrow("Battles"))
	body.add_child(_toggle("Battle clips when pieces clash", "clash_clips", true))
	body.add_child(_toggle("Simple view in matches (a flat board from above)", "simple_view", false, false,
		func(on: bool) -> void: ui.game.set_simple_view(on)))
	body.add_child(_toggle("Show my opponent's taunts", "mute_taunts", false, true))
	body.add_child(_toggle("Reduce ambience effects (lighter on phones)", "reduce_ambience", false, false, _on_ambience))
	body.add_child(_toggle("Vibration at big moments (phones and controllers)", Haptics.SETTING, true, false,
		func(on: bool) -> void:
			Haptics.set_enabled(on)
			Haptics.buzz("turn")))

	body.add_child(ProfileUi.eyebrow("Sound"))
	body.add_child(_toggle("Sound on", "sound_off", false, true, _on_sound))
	body.add_child(_toggle("Voice reactions in matches (\"Nice!\", \"Oh no!\")", Audio.VOICE_SETTING, true, false,
		func(on: bool) -> void:
			if on:
				Audio.voice("good")))
	for bus: Array in [["Music", "Music"], ["SFX", "Effects"], ["Ambience", "Ambience"]]:
		body.add_child(_volume_row(bus[0], bus[1]))
	var test := AppTheme.button("Sound test: hear every sound", "Ghost", func() -> void: ui.show_screen("sound_test", {"back": "settings"}), 48)
	test.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Wide theme fonts wrap instead of widening the page.
	body.add_child(test)

	_build_music(body)

	_purchases = AppTheme.vbox(10)
	body.add_child(_purchases)

	body.add_child(ProfileUi.eyebrow("About"))
	body.add_child(AppTheme.button("Credits", "Ghost", func() -> void: ui.show_screen("credits", {"back": "settings"}), 48))
	var legal := AppTheme.hbox(10)  # The website's pages (also what the stores link to).
	for page: Array in [["Privacy policy", "/privacy"], ["Terms of use", "/terms"]]:
		var link := AppTheme.button(page[0], "Ghost", func() -> void: OS.shell_open(ApiManager.base_url + str(page[1])), 48)
		link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		legal.add_child(link)
	body.add_child(legal)
	_support = AppTheme.button("Contact support", "Ghost", func() -> void:
		OS.shell_open("mailto:%s?subject=%s" % [str(ServerConfig.get_value("support_email", "")), "Salpakan Tactics! help".uri_encode()]), 48)
	body.add_child(_support)
	if not (OS.has_feature("web") or OS.has_feature("mobile")):  # Desktop and Steam: a way out besides Esc.
		body.add_child(AppTheme.button("Quit game", "Ghost", func() -> void:
			ui.confirm("Leave Salpakan Tactics?", "Quit", func() -> void: get_tree().quit()), 48))

	_account = AppTheme.vbox(10)
	_account.add_child(ProfileUi.eyebrow("Account"))
	_password_button = AppTheme.button("Change password", "Ghost", func() -> void: PasswordDialog.open(ui), 48)
	_password_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_account.add_child(_password_button)
	var delete := AppTheme.button("Delete account", "Danger", func() -> void: DeleteAccountDialog.open(ui), 48)
	delete.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_account.add_child(delete)
	_account.add_child(ProfileUi.wrap("Deletes your account and everything in it, for good.", 15, AppTheme.MUTED))
	body.add_child(_account)
	_account.visible = ApiManager.is_logged_in()
	ApiManager.auth_changed.connect(func(logged_in: bool) -> void: _account.visible = logged_in)

	get_viewport().size_changed.connect(_layout)
	Loadout.shop_updated.connect(func() -> void:
		if visible:
			_fill_themes())  # Bought or logged in: what you own may have changed.
	ApiManager.user_updated.connect(func(_user: Dictionary) -> void:
		if visible:
			_fill_purchases()  # No Ads bought or restored.
			_fill_account())  # A first password set.
	_layout()


func open(args: Dictionary) -> void:
	_back = str(args.get("back", _back))  # Coming back from Sound test or Credits keeps the way out.
	_fill_themes()  # Here, not at boot: the previews load every theme's fonts.
	_fill_purchases()
	_fill_account()
	if _fullscreen:
		_fullscreen.set_pressed_no_signal(DesktopWindow.is_fullscreen())  # F11 may have changed it.
	_layout()
	_update_graphics_note()
	AppTheme.pop_in(_page["card"])


## The account section: "Change password", or "Set a password" until an account made with Google or
## Steam has one of its own.
func _fill_account() -> void:
	_password_button.text = "Change password" if PasswordDialog.has_password() else "Set a password to sign in anywhere"
	_support.visible = str(ServerConfig.get_value("support_email", "")) not in ["", "<null>"]


## Purchases, in the Android app: No Ads ($1, once) or a thank-you once bought, and Restore purchases.
## The Steam build has only Restore purchases (Steam has no ads). Nothing shows where nothing can be
## bought (the browser has no ads to remove).
func _fill_purchases() -> void:
	ProfileUi.clear(_purchases)
	_purchases.visible = Store.native()
	if not _purchases.visible:
		return
	_purchases.add_child(ProfileUi.eyebrow("Purchases"))
	if Store.storefront() != "steam":  # Steam has no ads to remove.
		_add_no_ads()
	var restore := AppTheme.button("Restore purchases", "Ghost", Callable(), 46)
	restore.pressed.connect(func() -> void:
		restore.disabled = true
		await Store.restore(ui)
		if is_instance_valid(restore):
			restore.disabled = false
			_fill_purchases())
	_purchases.add_child(restore)


## No Ads: the $1 button, or a thank-you once bought.
func _add_no_ads() -> void:
	if Ads.ad_free():
		var thanks := AppTheme.pill("NO ADS · THANK YOU!", AppTheme.MINT, AppTheme.INK, 16)
		thanks.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_purchases.add_child(thanks)
		_purchases.add_child(ProfileUi.wrap("Ads are off on every device you play on with this account.", 15, AppTheme.MUTED))
		return
	var buy := AppTheme.button("Remove ads  ·  %s" % Store.remove_ads_text(), "Primary", Callable(), 48)
	buy.pressed.connect(func() -> void:
		buy.disabled = true
		await Store.buy_remove_ads(ui)
		if is_instance_valid(buy):
			buy.disabled = false
			_fill_purchases())
	_purchases.add_child(buy)
	_purchases.add_child(ProfileUi.wrap("One payment, no more ads after games, on every device with this account.", 15, AppTheme.MUTED))


func _layout() -> void:
	ProfileUi.fit_page(_page, SafeArea.size(self))
	_theme_grid.columns = 2 if ProfileUi.narrow else 4
	for b: Button in _choices:  # Three to a row must fit a phone in every theme's font.
		if ProfileUi.narrow:
			b.add_theme_font_size_override("font_size", 18)
		else:
			b.remove_theme_font_size_override("font_size")


func _go_back() -> void:
	if _back != "home" and ui.has_screen(_back):
		ui.show_screen(_back)
	else:
		ui.home()


func _fill_themes() -> void:
	if _group == "":
		_group = UiThemes.group_of(AppTheme.theme_id)  # Open on the worn theme's group.
	ProfileUi.select_tab(_group_buttons, _group)
	ProfileUi.clear(_theme_grid)
	for group: Dictionary in UiThemes.GROUPS:
		if group["key"] == _group:
			for id: String in group["themes"]:
				_theme_grid.add_child(_theme_tile(id))


func _show_group(key: String) -> void:
	_group = key
	_fill_themes()


## Room around `box` inside the scroll box: for hovered buttons to grow and the current theme's ring.
func _hover_room(box: Control) -> MarginContainer:
	var room := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 6)
	room.add_child(box)
	return room


## A live preview of an interface theme: a little card in its paper, border and heading font with
## three of its buttons. Tapping one you own switches the whole interface (UIRoot rebuilds this
## screen); the others are marked Get in shop and open it there.
func _theme_tile(id: String) -> Button:
	var spec := UiThemes.get_spec(id)
	var preview := AppTheme.preview_theme(id)
	var on := id == AppTheme.theme_id
	var usable := on or Loadout.owns("ui_theme", id)
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(0, 112)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.focus_mode = Control.FOCUS_NONE
	tile.tooltip_text = "%s: %s" % [spec["name"], spec["blurb"]] if usable else "%s: get it in the shop" % spec["name"]
	var ring := StyleBoxFlat.new()  # The current theme gets a thick ring; the others a hover hint.
	ring.draw_center = false
	ring.set_corner_radius_all(16)
	ring.set_expand_margin_all(5)
	ring.border_color = AppTheme.FOCUS if on else Color(AppTheme.INK, 0.25)
	ring.set_border_width_all(4 if on else 0)
	tile.add_theme_stylebox_override("normal", ring)
	var hover := ring.duplicate() as StyleBoxFlat
	hover.set_border_width_all(4 if on else 2)
	for state: String in ["hover", "pressed", "hover_pressed"]:
		tile.add_theme_stylebox_override(state, hover)
	tile.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tile.pressed.connect(_pick_theme.bind(id))

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := preview.get_stylebox("panel", "CardPanel").duplicate() as StyleBoxFlat
	paper.set_content_margin_all(8)
	paper.shadow_size = mini(paper.shadow_size, 4)
	paper.shadow_offset *= 0.5
	card.add_theme_stylebox_override("panel", paper)
	tile.add_child(card)
	var column := AppTheme.vbox(8)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)
	var heading := preview.get_font("font", "HeadingLabel")
	var scale := float(spec["fonts"].get("display", spec["fonts"]["heading"]).get("scale", 1.0))
	var title := AppTheme.label(str(spec["name"]), "", 0, spec["colors"]["ink"])
	title.add_theme_font_override("font", heading)
	title.add_theme_font_size_override("font_size", roundi(17 * scale))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)
	var chips := AppTheme.hbox(6)
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	for kind: String in ["Primary", "Secondary", "Accent"]:
		var face := preview.get_stylebox("normal", kind + "Button").duplicate() as StyleBoxFlat
		face.content_margin_left = 7
		face.content_margin_right = 7
		face.content_margin_top = face.border_width_top + 2
		face.content_margin_bottom = face.border_width_bottom + 3
		face.shadow_size = mini(face.shadow_size, 4)
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", face)
		var text := AppTheme.label("Aa", "", 0, preview.get_color("font_color", kind + "Button"))
		text.set_meta("swatch", true)  # A colour sample of the theme's buttons, not text to read.
		text.add_theme_font_override("font", heading)
		text.add_theme_font_size_override("font_size", roundi(15 * scale))
		text.add_theme_color_override("font_outline_color", preview.get_color("font_outline_color", kind + "Button"))
		text.add_theme_constant_override("outline_size", ceili(preview.get_constant("outline_size", kind + "Button") * 0.6))
		chip.add_child(text)
		chips.add_child(chip)
	column.add_child(chips)
	if not usable:
		column.modulate.a = 0.45  # Faded, with the way to get it on top.
		var on_sale := Loadout.available("ui_theme", id)  # Holiday themes sell during their holiday.
		var badge := AppTheme.pill("Get in shop" if on_sale else "Back %s" % Loadout.returns_text("ui_theme", id), AppTheme.INK, Color.WHITE, 14)
		badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
		badge.grow_vertical = Control.GROW_DIRECTION_BOTH
		tile.add_child(badge)
	return tile


func _pick_theme(id: String) -> void:
	if id == AppTheme.theme_id:
		return
	if Loadout.owns("ui_theme", id):
		Loadout.equip("ui_theme", id)  # UIRoot puts it on (and the account remembers it).
	else:
		ui.show_screen("shop", {"category": "ui_theme", "item": id})


## A row of candy buttons where exactly one is lit (like tabs).
func _choice_row(options: Array, current: String, on_pick: Callable) -> HBoxContainer:
	var row := AppTheme.hbox(8)
	var buttons: Dictionary = {}
	for option: Array in options:
		var key: String = option[0]
		var b := AppTheme.button(option[1], "Ghost", Callable(), 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_choices.append(b)
		b.pressed.connect(func() -> void:
			ProfileUi.select_tab(buttons, key)
			on_pick.call(key))
		buttons[key] = b
		row.add_child(b)
	ProfileUi.select_tab(buttons, current)
	return row


## A switch row. `inverted` flips the stored value (e.g. "Show taunts" stores mute_taunts).
func _toggle(text: String, key: String, default: bool, inverted := false, after := Callable()) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = text
	toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toggle.custom_minimum_size.y = 48
	toggle.add_theme_font_size_override("font_size", 18)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		toggle.add_theme_color_override(color, AppTheme.INK)
	var stored: bool = bool(ui.setting(key, default)) if ui else default
	toggle.button_pressed = not stored if inverted else stored
	toggle.toggled.connect(func(on: bool) -> void:
		ui.set_setting(key, not on if inverted else on)
		if after.is_valid():
			after.call(not on if inverted else on))
	return toggle


func _set_graphics(level: String) -> void:
	Graphics.set_choice(level)
	_update_graphics_note()


func _update_graphics_note() -> void:
	var now := Graphics.effective()
	var notes := {
		"high": "Everything on: shadows, glow and the full title-screen show.",
		"medium": "Balanced for browsers: everything on, with fewer new looks loading mid-game.",
		"low": "Smoothest on phones: no shadows or glow, lighter effects, sharper frame rate.",
	}
	var prefix := "Auto picked %s on this device. " % now.capitalize() if Graphics.get_choice() == "auto" else ""
	_graphics_note.text = prefix + str(notes.get(now, ""))


func _set_text_size(size: String) -> void:
	UiScale.set_text_size(get_tree(), size)


func _on_ambience(on: bool) -> void:
	AmbienceFX.reduced = on or Graphics.is_low()
	if ui.game:
		ui.game.board.rebuild_ambience()


## A volume slider for one audio bus, saved in the settings file.
func _volume_row(bus: String, text: String) -> HBoxContainer:
	var row := AppTheme.hbox(12)
	var label := AppTheme.label(text, "", 18, AppTheme.INK)
	label.custom_minimum_size.x = 110
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Audio.volume(bus)
	slider.custom_minimum_size = Vector2(0, 44)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float) -> void:
		Audio.set_volume(bus, value)
		ui.set_setting(str(Audio.VOLUME_KEYS[bus]), value))
	slider.drag_ended.connect(func(_changed: bool) -> void: Audio.play("ui_click" if bus != "Music" else "coins"))
	row.add_child(slider)
	return row


func _on_sound(off: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), off)


# --- Music ------------------------------------------------------------------------------------

## A row per music theme (MusicThemes): its icon, name and mood, a preview button, and the one in
## use ringed and ticked. Tapping a row puts that theme on at once; the preview plays its calm track
## until it's stopped or Settings closes.
func _build_music(body: VBoxContainer) -> void:
	body.add_child(ProfileUi.eyebrow("Music"))
	var list := AppTheme.vbox(8)
	for theme: Dictionary in MusicThemes.THEMES:
		list.add_child(_music_row(theme))
	body.add_child(_hover_room(list))
	body.add_child(ProfileUi.wrap("New themes stream from the game's website the first time they play "
		+ "(about 2 MB each). Until then, and offline, Classic plays.", 15, AppTheme.MUTED))
	Audio.music_theme_changed.connect(_on_music_theme)
	Audio.theme_preview_changed.connect(_on_music_theme)
	Audio.theme_track_loaded.connect(_on_theme_track)
	_show_music_state.call_deferred()  # Once the buttons are in the tree and know their colours.


func _music_row(theme: Dictionary) -> PanelContainer:
	var id: String = theme["id"]
	var panel := AppTheme.card("Row")
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var pick := Button.new()  # The whole row picks the theme; it sits behind the content.
	pick.focus_mode = Control.FOCUS_NONE
	pick.tooltip_text = "Use %s" % theme["name"]
	for state: String in ["normal", "focus", "disabled"]:
		pick.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state: String in ["hover", "pressed", "hover_pressed"]:
		var shade := StyleBoxFlat.new()
		shade.bg_color = Color(AppTheme.INK, 0.05 if state == "hover" else 0.1)
		shade.set_corner_radius_all(10)
		shade.set_expand_margin_all(8)
		pick.add_theme_stylebox_override(state, shade)
	pick.pressed.connect(_pick_music.bind(id))
	panel.add_child(pick)

	var row := AppTheme.hbox(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var icon := TileIcon.new(str(theme["icon"]), Vector2(40, 40))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := AppTheme.vbox(2)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	var title_row := AppTheme.hbox(6)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := AppTheme.label(str(theme["name"]), "", 18, AppTheme.INK)
	title.add_theme_font_override("font", AppTheme.heading_font())
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size.x = 60
	title_row.add_child(title)
	var check := TileIcon.new("check", Vector2(22, 22))
	check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(check)
	text.add_child(title_row)
	text.add_child(ProfileUi.wrap(str(theme["mood"]), 15, AppTheme.MUTED))
	row.add_child(text)

	var play := AppTheme.button("", "Secondary", _toggle_preview.bind(id), 44)
	play.custom_minimum_size.x = 52
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	play.set_meta("no_click", true)  # The music answers instead.
	var glyph := PlayGlyph.new()
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(glyph)
	play.ready.connect(func() -> void: ProfileUi.on_face(play, glyph, 0.0, 0.0, 0.0))
	row.add_child(play)
	_music_rows[id] = {"panel": panel, "check": check, "play": play, "glyph": glyph}
	return panel


func _pick_music(id: String) -> void:
	ui.set_setting("music_theme", id)
	Audio.set_music_theme(id)


func _toggle_preview(id: String) -> void:
	if Audio.previewing() == id:
		Audio.stop_theme_preview()
	else:
		Audio.preview_theme(id)


func _on_music_theme(_id: String) -> void:
	_show_music_state()


## A preview that couldn't download stops (Classic plays on); other rows just refresh.
func _on_theme_track(track: String, ok: bool) -> void:
	var previewing := Audio.previewing()
	if not ok and previewing != "" and MusicThemes.preview_track(previewing) == track:
		Audio.stop_theme_preview()
	_show_music_state()


func _show_music_state() -> void:
	var current := Audio.music_theme()
	var previewing := Audio.previewing()
	for id: String in _music_rows:
		var parts: Dictionary = _music_rows[id]
		var panel: PanelContainer = parts["panel"]
		var on := id == current
		if panel.is_inside_tree():
			if not panel.has_meta("plain_style"):
				panel.set_meta("plain_style", panel.get_theme_stylebox("panel"))
			var ring := (panel.get_meta("plain_style") as StyleBox).duplicate() as StyleBox
			if ring is StyleBoxFlat and on:
				(ring as StyleBoxFlat).border_color = AppTheme.FOCUS
				(ring as StyleBoxFlat).set_border_width_all(3)
			panel.add_theme_stylebox_override("panel", ring)
		(parts["check"] as Control).modulate.a = 1.0 if on else 0.0
		var track := MusicThemes.preview_track(id)
		var mode := "play"
		if previewing == id:
			mode = "loading" if track != "" and Audio.is_fetching(track) else "stop"
		var glyph: PlayGlyph = parts["glyph"]
		var play: Button = parts["play"]
		if play.is_inside_tree():
			glyph.color = play.get_theme_color("font_color")
			var outlined := play.get_theme_constant("outline_size") > 0
			glyph.outline = play.get_theme_color("font_outline_color") if outlined else Color(0, 0, 0, 0)
		glyph.set_mode(mode)
		play.tooltip_text = "Stop" if mode == "stop" else "Hear %s" % MusicThemes.get_theme(id)["name"]


## The preview button's face: a play triangle, a stop square, or three dots while the track downloads.
class PlayGlyph extends Control:
	var mode := "play"
	var color := Color.WHITE
	var outline := Color(0, 0, 0, 0)

	func set_mode(value: String) -> void:
		mode = value
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.3
		var shape := PackedVector2Array()
		match mode:
			"stop":
				var h := r * 0.8
				shape = PackedVector2Array([c + Vector2(-h, -h), c + Vector2(h, -h), c + Vector2(h, h), c + Vector2(-h, h)])
			"loading":
				for i in 3:
					var dot := c + Vector2((i - 1) * r * 0.85, 0.0)
					if outline.a > 0.0:
						draw_circle(dot, r * 0.26 + 1.5, outline)
					draw_circle(dot, r * 0.26, color)
				return
			_:
				shape = PackedVector2Array([c + Vector2(-r * 0.65, -r), c + Vector2(r * 0.95, 0.0), c + Vector2(-r * 0.65, r)])
		draw_colored_polygon(shape, color)
		if outline.a > 0.0:
			shape.append(shape[0])
			draw_polyline(shape, outline, 2.0, true)
