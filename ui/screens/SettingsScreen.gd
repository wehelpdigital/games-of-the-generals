extends Screen
## Settings: interface theme, graphics quality (and Full screen in desktop builds), text size, battle
## clips, opponent taunts, ambience, sound and volume (plus a Sound test page with every sound), the
## music theme, sound effect pack and voice pack (free: Surprise me until the player picks one),
## purchases (No Ads and Restore purchases, in the Android app; Restore purchases on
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
var _pickers := {}  # "music" / "sfx" / "voice" -> its tiles, grid, summary row and whether it's open.
var _music_rows := {}  # Music theme id -> {"panel", "check", "play", "glyph"} (the music picker's tiles).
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
	for bus: Array in [["Music", "Music"], ["SFX", "Effects"], ["Ambience", "Ambience"]]:
		body.add_child(_volume_row(bus[0], bus[1]))

	_build_sound_choices(body)
	var test := AppTheme.button("Sound test: hear every sound", "Ghost", func() -> void: ui.show_screen("sound_test", {"back": "settings"}), 48)
	test.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Wide theme fonts wrap instead of widening the page.
	body.add_child(test)

	_purchases = AppTheme.vbox(10)
	body.add_child(_purchases)

	body.add_child(ProfileUi.eyebrow("About"))
	body.add_child(AppTheme.button("Credits", "Ghost", func() -> void: ui.show_screen("credits", {"back": "settings"}), 48))
	for page: Array in [["Privacy policy", "/privacy"], ["Terms of use", "/terms"]]:  # The website's (the stores link them too).
		body.add_child(AppTheme.button(page[0], "Ghost", func() -> void: OS.shell_open(ApiManager.base_url + str(page[1])), 48))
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
	if ProfileUi.narrow:
		_fit_choices.call_deferred()  # Once the row has shared out its width.
	for picker: Dictionary in _pickers.values():
		(picker["grid"] as GridContainer).columns = 2 if ProfileUi.narrow else 3
		var change: Button = picker["toggle"]  # Slimmer on phones, so the choice's name keeps its room.
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			change.remove_theme_stylebox_override(state)
		if ProfileUi.narrow:
			change.add_theme_font_size_override("font_size", 17)
			ProfileUi.slim_sides(change, 10)
		else:
			change.remove_theme_font_size_override("font_size")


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
## On phones a wide theme font can still overrun a third of the row ("Normal" in pixel fonts): such
## a button steps its text down until the word fits inside its padding.
func _fit_choices() -> void:
	for b: Button in _choices:
		var box := b.get_theme_stylebox("normal")
		var room := b.size.x - box.get_content_margin(SIDE_LEFT) - box.get_content_margin(SIDE_RIGHT) - 4.0
		var font := b.get_theme_font("font")
		var size := 18
		while size > 12 and font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
			size -= 1
		b.add_theme_font_size_override("font_size", size)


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


# --- Music, sound effects and voices -----------------------------------------------------------

## Three free pickers (nothing here is sold or locked): the music theme (MusicThemes), the sound
## effect pack and the voice pack (SoundPacks). Each shows its choice in a row that opens a grid of
## tiles: Surprise me first (the default until a player picks), then every option with a preview
## button. Tapping a tile puts it on at once and saves it (a pack plays its preview too); a preview
## plays until it ends, it's stopped, or Settings closes.
func _build_sound_choices(body: VBoxContainer) -> void:
	var music: Array = [_option(MusicThemes.SURPRISE_INFO, MusicThemes.SURPRISE)]
	for theme: Dictionary in MusicThemes.THEMES:
		music.append({"id": theme["id"], "name": theme["name"], "icon": theme["icon"], "blurb": theme["mood"]})
	_picker(body, "music", "Music", music, "Themes stream from the game's website the first time they play "
		+ "(about 1 MB a track). Until then, and offline, Classic plays.")
	var packs: Array = [_option(SoundPacks.SURPRISE_INFO, SoundPacks.SURPRISE)]
	for id: String in SoundPacks.sfx_ids():
		packs.append(_option(SoundPacks.sfx_pack(id), id))
	_picker(body, "sfx", "Sound effects", packs, "Swaps the sounds of moves, clashes, cards and the clock in matches. "
		+ "Shop items keep their own sounds.")
	var voices: Array = [_option(SoundPacks.SURPRISE_INFO, SoundPacks.SURPRISE)]
	for id: String in SoundPacks.voice_ids():
		voices.append(_option(SoundPacks.voice_pack(id), id))
	var toggle := _toggle("Voice reactions in matches", Audio.VOICE_SETTING, true, false,
		func(on: bool) -> void:
			if on:
				Audio.voice("good"))
	_picker(body, "voice", "Voices", voices, "Your general's reactions when a clash is won or lost, and at the end of a match.", toggle)
	_music_rows = _pickers["music"]["tiles"]
	Audio.music_theme_changed.connect(_on_sound_choice)
	Audio.theme_preview_changed.connect(_on_sound_choice)
	Audio.theme_track_loaded.connect(_on_theme_track)
	Audio.packs_changed.connect(_show_choices)
	Audio.pack_preview_changed.connect(func(_kind: String, _id: String) -> void: _show_choices())
	_show_choices.call_deferred()  # Once the buttons are in the tree and know their colours.


func _option(info: Dictionary, id: String) -> Dictionary:
	return {"id": id, "name": info["name"], "icon": info["icon"], "blurb": info.get("blurb", info.get("mood", ""))}


## A picker: its heading, `extra` (the voices' on/off switch), the summary row (the choice in use,
## tap to see them all) and the grid of tiles with its note, closed at first.
func _picker(body: VBoxContainer, key: String, title: String, options: Array, note: String, extra: Control = null) -> void:
	body.add_child(ProfileUi.eyebrow(title))
	if extra:
		body.add_child(extra)
	var summary := AppTheme.card("Row")
	summary.mouse_filter = Control.MOUSE_FILTER_PASS
	var open := _ghost_button("Show all %d" % options.size(), _open_picker.bind(key))
	summary.add_child(open)
	var row := AppTheme.hbox(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary.add_child(row)
	var icon := TileIcon.new("gift", Vector2(40, 40))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := AppTheme.vbox(2)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_label := AppTheme.label("", "", 18, AppTheme.INK)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(name_label)
	var blurb := ProfileUi.wrap("", 15, AppTheme.MUTED)
	text.add_child(blurb)
	row.add_child(text)
	var toggle := AppTheme.button("Change", "Ghost", _open_picker.bind(key), 44)
	toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(toggle)
	body.add_child(_hover_room(summary))

	var grid := GridContainer.new()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var room := _hover_room(grid)
	room.visible = false
	body.add_child(room)
	var note_label := ProfileUi.wrap(note, 15, AppTheme.MUTED)
	note_label.visible = false
	body.add_child(note_label)
	var tiles := {}
	var names := {}
	for option: Dictionary in options:
		grid.add_child(_choice_tile(key, option, tiles))
		names[option["id"]] = option
	_pickers[key] = {"tiles": tiles, "options": names, "grid": grid, "room": room, "note": note_label, "open": false,
		"icon": icon, "name": name_label, "blurb": blurb, "toggle": toggle, "summary": open}


## A see-through button filling a row or tile (it sits behind the content) with a hover shade.
func _ghost_button(tooltip: String, action: Callable) -> Button:
	var pick := Button.new()
	pick.focus_mode = Control.FOCUS_NONE
	pick.tooltip_text = tooltip
	for state: String in ["normal", "focus", "disabled"]:
		pick.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state: String in ["hover", "pressed", "hover_pressed"]:
		var shade := StyleBoxFlat.new()
		shade.bg_color = Color(AppTheme.INK, 0.05 if state == "hover" else 0.1)
		shade.set_corner_radius_all(10)
		shade.set_expand_margin_all(8)
		pick.add_theme_stylebox_override(state, shade)
	pick.pressed.connect(action)
	return pick


## A tile: the option's icon, the tick when it's in use, its preview button and its name. Tapping the
## tile picks it.
func _choice_tile(key: String, option: Dictionary, tiles: Dictionary) -> PanelContainer:
	var id := str(option["id"])
	var panel := AppTheme.card("Row")
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(_ghost_button("%s: %s" % [option["name"], option["blurb"]], _pick_choice.bind(key, id)))
	var column := AppTheme.vbox(6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	var top := AppTheme.hbox(6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TileIcon.new(str(option["icon"]), Vector2(34, 34))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(icon)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var check := TileIcon.new("check", Vector2(22, 22))
	check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(check)
	var play := AppTheme.button("", "Secondary", _toggle_choice_preview.bind(key, id), 40)
	play.custom_minimum_size.x = 46
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	play.set_meta("no_click", true)  # The preview answers instead.
	var glyph := PlayGlyph.new()
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(glyph)
	play.ready.connect(func() -> void: ProfileUi.on_face(play, glyph, 0.0, 0.0, 0.0))
	top.add_child(play)
	column.add_child(top)
	var title := AppTheme.label(str(option["name"]), "", 16, AppTheme.INK)
	title.add_theme_font_override("font", AppTheme.heading_font())
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)
	tiles[id] = {"panel": panel, "check": check, "play": play, "glyph": glyph}
	return panel


## Opens or closes a picker's grid (`open` -1 toggles).
func _open_picker(key: String, open := -1) -> void:
	var picker: Dictionary = _pickers[key]
	picker["open"] = not picker["open"] if open < 0 else open == 1
	(picker["room"] as Control).visible = picker["open"]
	(picker["note"] as Control).visible = picker["open"]
	(picker["toggle"] as Button).text = "Close" if picker["open"] else "Change"


func _pick_choice(key: String, id: String) -> void:
	match key:
		"music":
			ui.set_setting("music_theme", id)
			Audio.set_music_theme(id)
		"sfx":
			ui.set_setting(SoundPacks.SFX_SETTING, id)
			Audio.set_sound_pack(id)
			Audio.preview_pack("sfx", id)
		"voice":
			ui.set_setting(SoundPacks.VOICE_SETTING, id)
			Audio.set_voice_pack(id)
			Audio.preview_pack("voice", id)


func _toggle_choice_preview(key: String, id: String) -> void:
	if key == "music":
		if Audio.previewing() == id:
			Audio.stop_theme_preview()
		else:
			Audio.preview_theme(id)
	elif Audio.pack_previewing(key) == id:
		Audio.stop_pack_preview()
	else:
		Audio.preview_pack(key, id)


func _on_sound_choice(_id: String) -> void:
	_show_choices()


## A preview that couldn't download stops (Classic plays on); other tiles just refresh.
func _on_theme_track(track: String, ok: bool) -> void:
	if not ok and Audio.previewing() != "" and Audio.preview_track() == track:
		Audio.stop_theme_preview()
	_show_choices()


## Rings and ticks the option in use in each picker, shows it in the summary row, and turns the
## preview buttons to Stop (or three dots while a theme downloads).
func _show_choices() -> void:
	for key: String in _pickers:
		var picker: Dictionary = _pickers[key]
		var current := Audio.music_theme() if key == "music" else (Audio.sound_pack() if key == "sfx" else Audio.voice_pack())
		var previewing := Audio.previewing() if key == "music" else Audio.pack_previewing(key)
		var chosen: Dictionary = (picker["options"] as Dictionary).get(current, {})
		if not chosen.is_empty():
			(picker["icon"] as TileIcon).set_icon(str(chosen["icon"]))
			(picker["name"] as Label).text = str(chosen["name"])
			(picker["blurb"] as Label).text = str(chosen["blurb"])
		for id: String in picker["tiles"]:
			var parts: Dictionary = picker["tiles"][id]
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
			var mode := "play"
			if previewing == id:
				var track := Audio.preview_track() if key == "music" else ""
				mode = "loading" if track != "" and Audio.is_fetching(track) else "stop"
			var glyph: PlayGlyph = parts["glyph"]
			var play: Button = parts["play"]
			if play.is_inside_tree():
				glyph.color = play.get_theme_color("font_color")
				var outlined := play.get_theme_constant("outline_size") > 0
				glyph.outline = play.get_theme_color("font_outline_color") if outlined else Color(0, 0, 0, 0)
			glyph.set_mode(mode)
			play.tooltip_text = "Stop" if mode == "stop" else "Hear %s" % (picker["options"][id] as Dictionary)["name"]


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
