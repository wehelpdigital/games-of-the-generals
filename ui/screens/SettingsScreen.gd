extends Screen
## Settings: graphics quality (and Full screen in desktop builds), text size, the language (Lang), battle
## clips, opponent taunts, ambience, sound and volume (plus a Sound test page with every sound), the
## music theme, sound effect pack and voice pack (free: Surprise me until the player picks one),
## purchases (No Ads and Restore purchases, in the Android app; Restore purchases on
## Steam), the Credits, the privacy policy and terms (read in the game: LegalScreen), Help & support,
## Share the game, Rate the game (Android) and, while signed in, the password (change it, or set one on an account made
## with Google or Steam) and Delete account. Every choice is saved
## in user://settings.cfg and applies right away. Opened from the gear button on the title screen
## and the dashboard; Back returns to wherever it was opened from. Interface themes are sold, so they
## live in the shop (its Interface page tries, buys and uses them), not here.
## Landscape phones: three tabs in the title bar (Game, Sound, More), each in two columns, so every
## button shows without scrolling; elsewhere one scrolling column.

const GRAPHICS := [["auto", "Auto"], ["low", "Low"], ["high", "High"]]
const TEXT_SIZES := [["small", "Small"], ["normal", "Normal"], ["large", "Large"]]
## The sections, in the one-column order, and how the landscape phone tabs share them out: [left, right].
const ORDER := ["graphics", "text", "language", "battles", "sound", "pickers", "voices", "test", "purchases", "about", "account"]
const TABS := [["game", "Game"], ["sound", "Sound"], ["more", "More"]]
const TAB_COLUMNS := {"game": [["graphics", "text", "language"], ["battles"]], "sound": [["sound", "test", "voices"], ["pickers"]],
	"more": [["about"], ["purchases", "account"]]}
const TABBED_WIDTH := 1120.0  ## The page's widest on landscape phones (two columns).

var _back := "home"
var _page: Dictionary
var _graphics_note: Label
var _choices: Array[Button] = []  # Graphics and text size buttons, slimmed on phones.
var _pickers := {}  # "music" / "sfx" / "voice" -> its tiles, grid, summary row and whether it's open.
var _music_rows := {}  # Music theme id -> {"panel", "check", "play", "glyph"} (the music picker's tiles).
var _purchases: VBoxContainer  # No Ads and Restore purchases (the Android app only).
var _account: VBoxContainer  # Change or set a password and Delete account, while signed in.
var _password_button: Button  # "Change password", or "Set a password" on accounts made with Google or Steam.
var _support: Button  # Help & support (SupportSheet): write to the team, read their answers.
var _version_line: Label  # About: the version playing and the update check (Android).
var _ads_line: Label  # About: what the ads did last (Android).
var _fullscreen: CheckButton  # Desktop builds, and the web game on a phone.
var _groups := {}  # Section name (ORDER) -> its column of controls.
var _tabbed := false  # Laid out in tabs (landscape phones).
var _arranged := false
var _tab := "game"
var _tab_buttons := {}
var _tab_row: HBoxContainer  # In the title bar, between the title and Back.
var _columns: HBoxContainer  # The open tab's two columns.
var _parking: Control  # Hidden: the sections the open tab doesn't show.


func _ready() -> void:
	_page = ProfileUi.page(self, "Settings", _go_back, 620)
	for key: String in ORDER:
		_groups[key] = AppTheme.vbox(14)
	_parking = Control.new()
	_parking.visible = false
	(_page["frame"] as Control).add_child(_parking)
	_columns = AppTheme.hbox(24)
	_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 2:
		var column := AppTheme.vbox(14)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_columns.add_child(column)
	_parking.add_child(_columns)
	_tab_row = AppTheme.hbox(6)
	_tab_row.visible = false
	for entry: Array in TABS:  # A row of their own (ProfileUi.tabs() would wrap them in the title bar).
		var tab := ProfileUi.small_button(entry[1], "Ghost", _show_tab.bind(entry[0]), 42)
		_tab_buttons[entry[0]] = tab
		_tab_row.add_child(tab)
	var head: HBoxContainer = _page["head"]
	head.add_child(_tab_row)
	head.move_child(_tab_row, head.get_child_count() - 2)  # Before Back.

	var body: VBoxContainer = _groups["graphics"]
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

	body = _groups["text"]
	body.add_child(ProfileUi.eyebrow("Text size"))
	body.add_child(_choice_row(TEXT_SIZES, UiScale.text_size(), _set_text_size))
	body.add_child(ProfileUi.wrap("Bigger or smaller menus and text on this device.", 15, AppTheme.MUTED))

	body = _groups["language"]
	body.add_child(ProfileUi.eyebrow("Language"))
	var language := AppTheme.button(Lang.label(Lang.chosen), "Ghost", func() -> void: LanguageSheet.open(ui), 48)
	language.name = "LanguageButton"
	language.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # The language's own name.
	language.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(language)

	body = _groups["battles"]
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

	body = _groups["sound"]
	body.add_child(ProfileUi.eyebrow("Sound"))
	body.add_child(_toggle("Sound on", "sound_off", false, true, _on_sound))
	for bus: Array in [["Music", "Music"], ["SFX", "Effects"], ["Ambience", "Ambience"]]:
		body.add_child(_volume_row(bus[0], bus[1]))

	_build_sound_choices(_groups["pickers"], _groups["voices"])
	body = _groups["test"]
	var test := AppTheme.button("Sound test: hear every sound", "Ghost", func() -> void: ui.show_screen("sound_test", {"back": "settings"}), 48)
	test.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Wide theme fonts wrap instead of widening the page.
	body.add_child(test)

	_purchases = _groups["purchases"]
	_purchases.add_theme_constant_override("separation", 10)

	body = _groups["about"]
	body.add_child(ProfileUi.eyebrow("About"))
	# Two to a row, so the landscape phone's More tab shows them all without scrolling.
	var links := GridContainer.new()
	links.columns = 2
	links.add_theme_constant_override("h_separation", 10)
	links.add_theme_constant_override("v_separation", 10)
	body.add_child(links)
	var about: Array[Button] = [AppTheme.button("Credits", "Ghost", func() -> void: ui.show_screen("credits", {"back": "settings"}), 48)]
	for page: Array in [["Privacy policy", "privacy"], ["Terms of use", "terms"]]:  # In the game (LegalScreen), from the website.
		about.append(AppTheme.button(page[0], "Ghost", func() -> void: ui.show_screen("legal", {"page": page[1], "back": "settings"}), 48))
	_support = AppTheme.button("Help & support", "Ghost", func() -> void: SupportSheet.open(ui), 48)
	about.append(_support)
	about.append(AppTheme.button("Share the game", "Ghost", func() -> void: ShareSheet.open(ui, true), 48))
	if RateApp.available():  # The Android app: its Google Play page.
		var rate := AppTheme.button("Rate the game", "Ghost", func() -> void:
			ui.set_setting(RateApp.KEY_DONE, true)  # The card needn't ask any more.
			RateApp.open_store(), 48)
		rate.name = "RateButton"
		about.append(rate)
	for b: Button in about:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		links.add_child(b)
	if AppUpdater.version > 0:  # The version playing (the app's own, or the update it loaded), for support.
		_version_line = ProfileUi.wrap("", 14, AppTheme.MUTED)
		body.add_child(_version_line)
	if Ads.is_android():  # What the ads are doing, for support ("no ad (code 3: ...)" and the like).
		_ads_line = ProfileUi.wrap("", 14, AppTheme.MUTED)
		body.add_child(_ads_line)
	_fill_status()
	if not (OS.has_feature("web") or OS.has_feature("mobile")):  # Desktop and Steam: a way out besides Esc.
		body.add_child(AppTheme.button("Quit game", "Ghost", func() -> void:
			ui.confirm("Leave Salpak Generals?", "Quit", func() -> void: get_tree().quit()), 48))

	_account = _groups["account"]
	_account.add_theme_constant_override("separation", 10)
	_account.add_child(ProfileUi.eyebrow("Account"))
	_password_button = AppTheme.button("Change password", "Ghost", func() -> void: PasswordDialog.open(ui), 48)
	_password_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_account.add_child(_password_button)
	var delete := AppTheme.button("Delete account", "Danger", func() -> void: DeleteAccountDialog.open(ui), 48)
	delete.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_account.add_child(delete)
	_account.add_child(ProfileUi.wrap("Deletes your account and everything in it, for good.", 15, AppTheme.MUTED))
	_account.visible = ApiManager.is_logged_in()
	ApiManager.auth_changed.connect(func(logged_in: bool) -> void: _account.visible = logged_in)

	get_viewport().size_changed.connect(_layout)
	ApiManager.user_updated.connect(func(_user: Dictionary) -> void:
		if visible:
			_fill_purchases()  # No Ads bought or restored.
			_fill_account())  # A first password set.
	_layout()


func open(args: Dictionary) -> void:
	_back = str(args.get("back", _back))  # Coming back from Sound test or Credits keeps the way out.
	_fill_status()  # Now, not when the screen was made at start (the checks finish later).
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
	_paint_support()
	if ApiManager.is_logged_in() and visible:
		_refresh_support()


## "Help & support", with how many answers from the team are new.
func _paint_support() -> void:
	_support.text = "Help & support" if Support.unread <= 0 else (Lang.t("Help & support · %d new answer") if Support.unread == 1 else Lang.t("Help & support · %d new answers")) % Support.unread


## Coroutine: whether the team answered (the button says so).
func _refresh_support() -> void:
	await Support.list()
	if is_inside_tree():
		_paint_support()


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
	if Ads.privacy_options_required() and not Ads.ad_free():  # EEA, UK...: change the ad consent choice.
		_purchases.add_child(AppTheme.button("Ad privacy choices", "Ghost", Ads.show_privacy_options, 46))


## No Ads: the $1 button, or a thank-you once bought.
func _add_no_ads() -> void:
	if Ads.ad_free():
		var thanks := AppTheme.pill("NO ADS · THANK YOU!", AppTheme.MINT, AppTheme.INK, 16)
		thanks.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_purchases.add_child(thanks)
		_purchases.add_child(ProfileUi.wrap("Ads are off on every device you play on with this account.", 15, AppTheme.MUTED))
		return
	var buy := AppTheme.button(Lang.t("Remove ads  ·  %s") % Store.remove_ads_text(), "Primary", Callable(), 48)
	buy.pressed.connect(func() -> void:
		buy.disabled = true
		await Store.buy_remove_ads(ui)
		if is_instance_valid(buy):
			buy.disabled = false
			_fill_purchases())
	_purchases.add_child(buy)
	_purchases.add_child(ProfileUi.wrap("One payment, no more ads, on every device with this account.", 15, AppTheme.MUTED))


func _layout() -> void:
	var tabbed := UiScale.is_phone() and AppTheme.short_screen(self)
	if tabbed != _tabbed or not _arranged:
		_arrange(tabbed)
	_page["max_width"] = TABBED_WIDTH if _tabbed else 620.0
	ProfileUi.fit_page(_page, SafeArea.size(self))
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


## One scrolling column, or (landscape phones) the tabs in the title bar and the open tab's columns.
func _arrange(tabbed: bool) -> void:
	_tabbed = tabbed
	_arranged = true
	var body: VBoxContainer = _page["body"]
	for group: Control in _groups.values():
		if group.get_parent():
			group.get_parent().remove_child(group)
	if _columns.get_parent():
		_columns.get_parent().remove_child(_columns)
	_tab_row.visible = tabbed
	if tabbed:
		body.add_child(_columns)
		_show_tab(_tab)
	else:
		_parking.add_child(_columns)
		for key: String in ORDER:
			body.add_child(_groups[key])


## Landscape phones: the tab's sections in its two columns; the rest wait out of sight.
func _show_tab(key: String) -> void:
	_tab = key
	ProfileUi.select_tab(_tab_buttons, key)
	if not _tabbed:
		return
	for group: Control in _groups.values():
		if group.get_parent():
			group.get_parent().remove_child(group)
		_parking.add_child(group)
	for side in 2:
		var column := _columns.get_child(side) as VBoxContainer
		for name_key: String in TAB_COLUMNS[key][side]:
			_groups[name_key].reparent(column, false)
	(_page["scroll"] as ScrollContainer).scroll_vertical = 0


func _go_back() -> void:
	if _back != "home" and ui.has_screen(_back):
		ui.show_screen(_back)
	else:
		ui.home()


## Room around `box` inside the scroll box: for hovered buttons to grow and the picked tile's ring.
func _hover_room(box: Control) -> MarginContainer:
	var room := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 6)
	room.add_child(box)
	return room


## A row of candy buttons where exactly one is lit (like tabs).
## On phones a wide theme font can still overrun a third of the row ("Normal" in pixel fonts): such
## a button steps its text down until the word fits inside its padding.
func _fit_choices() -> void:
	for b: Button in _choices:
		var box := b.get_theme_stylebox("normal")
		var room := b.size.x - box.get_content_margin(SIDE_LEFT) - box.get_content_margin(SIDE_RIGHT) - 4.0
		var font := b.get_theme_font("font")
		var size := 18
		while size > 12 and font.get_string_size(Lang.t(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
			size -= 1
		b.set_meta("exact_size", true)  # Fitted to the room (AppTheme's phone boost would undo it).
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
	toggle.add_theme_font_size_override("font_size", 18 + AppTheme.text_boost_for(18))  # (Not an AppTheme.button: boosted here.)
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
	var prefix := Lang.t("Auto picked %s on this device. ") % Lang.t(now.capitalize()) if Graphics.get_choice() == "auto" else ""
	_graphics_note.text = prefix + Lang.t(str(notes.get(now, "")))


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
func _build_sound_choices(body: VBoxContainer, voice_body: VBoxContainer) -> void:
	var music: Array = [_option(MusicThemes.SURPRISE_INFO, MusicThemes.SURPRISE)]
	for theme: Dictionary in MusicThemes.THEMES:
		music.append({"id": theme["id"], "name": theme["name"], "icon": theme["icon"], "blurb": Lang.t(str(theme["mood"]))})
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
	_picker(voice_body, "voice", "Voices", voices, "Your general's reactions when a clash is won or lost, and at the end of a match.", toggle)
	_music_rows = _pickers["music"]["tiles"]
	Audio.music_theme_changed.connect(_on_sound_choice)
	Audio.theme_preview_changed.connect(_on_sound_choice)
	Audio.theme_track_loaded.connect(_on_theme_track)
	Audio.packs_changed.connect(_show_choices)
	Audio.pack_preview_changed.connect(func(_kind: String, _id: String) -> void: _show_choices())
	_show_choices.call_deferred()  # Once the buttons are in the tree and know their colours.


func _option(info: Dictionary, id: String) -> Dictionary:
	# Names stay as they are (only "Surprise me" has a translation); the moods are translated.
	return {"id": id, "name": Lang.t(str(info["name"])), "icon": info["icon"], "blurb": Lang.t(str(info.get("blurb", info.get("mood", ""))))}


## A picker: its heading, `extra` (the voices' on/off switch), the summary row (the choice in use,
## tap to see them all) and the grid of tiles with its note, closed at first.
func _picker(body: VBoxContainer, key: String, title: String, options: Array, note: String, extra: Control = null) -> void:
	body.add_child(ProfileUi.eyebrow(title))
	if extra:
		body.add_child(extra)
	var summary := AppTheme.card("Row")
	summary.mouse_filter = Control.MOUSE_FILTER_PASS
	var open := _ghost_button(Lang.t("Show all %d") % options.size(), _open_picker.bind(key))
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
			play.tooltip_text = "Stop" if mode == "stop" else Lang.t("Hear %s") % (picker["options"][id] as Dictionary)["name"]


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


## The version and ads lines in About, as they are now.
func _fill_status() -> void:
	if _version_line:
		var update_check := (" · " + AppUpdater.check) if AppUpdater.check != "" else ""
		_version_line.text = Lang.t("Version %d (%s)%s") % [AppUpdater.version, AppUpdater.status, update_check]
	if _ads_line:
		_ads_line.text = Lang.t("Ads: %s") % Ads.status_text()
