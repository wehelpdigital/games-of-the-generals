extends Screen
## Settings: interface theme, graphics quality, text size, battle clips, opponent taunts, ambience,
## sound and volume (plus a Sound test page with every sound) and the Credits. Every choice is saved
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


func _ready() -> void:
	_page = ProfileUi.page(self, "Settings", _go_back, 620)
	var body: VBoxContainer = _page["body"]

	body.add_child(ProfileUi.eyebrow("Interface"))
	var groups := HFlowContainer.new()  # Classic, Space, Cute...: one group of tiles at a time.
	groups.add_theme_constant_override("h_separation", 8)
	groups.add_theme_constant_override("v_separation", 8)
	for group: Dictionary in UiThemes.GROUPS:
		var b := AppTheme.button(group["label"], "Ghost", _show_group.bind(group["key"]), 42)
		b.add_theme_font_size_override("font_size", roundi(17 * AppTheme.display_scale()))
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

	body.add_child(ProfileUi.eyebrow("Text size"))
	body.add_child(_choice_row(TEXT_SIZES, UiScale.text_size(), _set_text_size))
	body.add_child(ProfileUi.wrap("Bigger or smaller menus and text on this device.", 15, AppTheme.MUTED))

	body.add_child(ProfileUi.eyebrow("Battles"))
	body.add_child(_toggle("Battle clips when pieces clash", "clash_clips", true))
	body.add_child(_toggle("Simple view in matches (a flat board from above)", "simple_view", false, false,
		func(on: bool) -> void: ui.game.set_simple_view(on)))
	body.add_child(_toggle("Show my opponent's taunts", "mute_taunts", false, true))
	body.add_child(_toggle("Reduce ambience effects (lighter on phones)", "reduce_ambience", false, false, _on_ambience))

	body.add_child(ProfileUi.eyebrow("Sound"))
	body.add_child(_toggle("Sound on", "sound_off", false, true, _on_sound))
	for bus: Array in [["Music", "Music"], ["SFX", "Effects"], ["Ambience", "Ambience"]]:
		body.add_child(_volume_row(bus[0], bus[1]))
	var test := AppTheme.button("Sound test: hear every sound", "Ghost", func() -> void: ui.show_screen("sound_test", {"back": "settings"}), 48)
	test.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Wide theme fonts wrap instead of widening the page.
	body.add_child(test)

	body.add_child(ProfileUi.eyebrow("About"))
	body.add_child(AppTheme.button("Credits", "Ghost", func() -> void: ui.show_screen("credits", {"back": "settings"}), 48))

	get_viewport().size_changed.connect(_layout)
	Loadout.shop_updated.connect(func() -> void:
		if visible:
			_fill_themes())  # Bought or logged in: what you own may have changed.
	_layout()


func open(args: Dictionary) -> void:
	_back = str(args.get("back", _back))  # Coming back from Sound test or Credits keeps the way out.
	_fill_themes()  # Here, not at boot: the previews load every theme's fonts.
	_layout()
	_update_graphics_note()
	AppTheme.pop_in(_page["card"])


func _layout() -> void:
	ProfileUi.fit_page(_page, get_viewport().get_visible_rect().size)
	_theme_grid.columns = 2 if ProfileUi.narrow else 4
	for b: Button in _choices:  # Three to a row must fit a phone in every theme's font.
		if ProfileUi.narrow:
			b.add_theme_font_size_override("font_size", roundi(18 * AppTheme.display_scale()))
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
