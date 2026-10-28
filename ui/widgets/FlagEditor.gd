class_name FlagEditor
extends VBoxContainer
## Designs a topper's cloth: shape, two colours, pattern and emblem, or a picture (uploaded, or the
## player's guild logo). Every change emits `changed` with the new design, so the flag on the board
## updates live. Pictures are kept on this device first and uploaded to the account
## (POST /api/media, purpose "flag") when logged in, so opponents can see them too.
## The topper decides the cloth: flags, banners and feather flags offer their own shapes; World
## Flags gets a searchable country picker instead.

signal changed(design: Dictionary)
signal done

const ICON_SCALE := 0.25

var design: Dictionary
var ui: UIRoot  ## For toasts; set by whoever shows the editor.

var _slug := ""
var _form := "flag"
var _country_buttons: Dictionary = {}  # code -> Button
var _country_search: LineEdit

var _preview: TextureRect
var _shape_buttons: Dictionary = {}
var _pattern_buttons: Dictionary = {}
var _emblem_buttons: Dictionary = {}
var _palette_target := "color"
var _target_buttons: Dictionary = {}
var _custom_color: ColorPickerButton
var _guild_toggle: CheckButton
var _picture: Image  # The current picture (local, uploaded or guild logo), for the preview.
var _picture_mode := "photo"
var _picture_key := ""


## `slug`: the topper being designed (its cloth form and any fixed country); "" for a plain flag.
func _init(start_design: Dictionary, slug := "") -> void:
	_slug = slug
	_form = ToppersLibrary.form_of(slug) if slug != "" else "flag"
	design = ToppersLibrary.flag_design(slug, start_design) if slug != "" else FlagFactory.normalize(start_design)
	add_theme_constant_override("separation", 10)


func _ready() -> void:
	var header := AppTheme.hbox(8)
	var title := {"banner": "Design your banner", "feather": "Design your feather flag", "country": "Pick a country"}.get(_form, "Design your flag") as String
	var heading := AppTheme.label(title, "HeadingLabel", 26)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.custom_minimum_size.x = 80
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # A narrow locker: two lines, not cut off.
	header.add_child(heading)
	header.add_child(AppTheme.button("Done", "Success", func() -> void: done.emit(), 44))
	add_child(header)

	_preview = TextureRect.new()
	_preview.custom_minimum_size = Vector2(0, {"banner": 220, "feather": 240, "country": 100}.get(_form, 150))
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if _form == "country":  # Search and flags first (a phone's sheet is short); the pick flies on the board.
		_build_country_picker()
		add_child(_preview)
		_refresh()
		return
	add_child(_preview)

	_section("Shape")
	var shape_keys := FlagFactory.shapes(_form)
	add_child(_choice_grid(shape_keys, mini(shape_keys.size(), 5 if _form == "banner" else 4), _shape_buttons, _pick_shape))
	_section("Colours")
	var targets := AppTheme.hbox(6)
	for key: String in ["color", "color2"]:
		var b := AppTheme.button("Main" if key == "color" else "Accent", "Ghost", _set_target.bind(key), 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_give_way(b, 64.0)
		_target_buttons[key] = b
		targets.add_child(b)
	_custom_color = ColorPickerButton.new()
	_custom_color.custom_minimum_size = Vector2(76, 38)
	_custom_color.edit_alpha = false
	_custom_color.tooltip_text = "Any colour"
	_custom_color.color_changed.connect(func(c: Color) -> void: _set_color("#" + c.to_html(false)))
	targets.add_child(_custom_color)
	add_child(targets)
	var palette := GridContainer.new()
	palette.columns = 8
	palette.add_theme_constant_override("h_separation", 6)
	palette.add_theme_constant_override("v_separation", 6)
	for hex: String in FlagFactory.PALETTE:
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(0, 34)
		swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swatch.focus_mode = Control.FOCUS_NONE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(hex)
		style.set_corner_radius_all(10)
		style.set_border_width_all(3)
		style.border_color = AppTheme.INK
		for state: String in ["normal", "hover", "pressed"]:
			swatch.add_theme_stylebox_override(state, style)
		swatch.pressed.connect(_set_color.bind(hex))
		palette.add_child(swatch)
	add_child(palette)
	_section("Pattern")
	add_child(_choice_grid(FlagFactory.PATTERNS.keys(), 5, _pattern_buttons, _pick_pattern))
	_section("Emblem")
	add_child(_choice_grid(FlagFactory.EMBLEMS.keys(), 6, _emblem_buttons, _pick_emblem))

	_section("Picture")
	var pictures := AppTheme.hbox(6)
	var upload := AppTheme.button("Upload picture", "Secondary", _upload, 44)
	upload.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pictures.add_child(upload)
	var clear := AppTheme.button("Remove", "Ghost", _clear_picture, 44)
	pictures.add_child(clear)
	for b: Button in [upload, clear]:
		_give_way(b, 90.0)
	add_child(pictures)
	_guild_toggle = CheckButton.new()
	_guild_toggle.text = "Use my guild logo"
	_guild_toggle.focus_mode = Control.FOCUS_NONE
	_guild_toggle.toggled.connect(_toggle_guild_logo)
	add_child(_guild_toggle)
	# The game-icons.net attribution (CC BY 3.0) is on the Credits screen.

	_set_target("color")
	_load_picture()
	_refresh()


## World Flags: a search box over every country's flag (the Philippines first). Tap one to fly it.
## Flags no longer offered (CountryFlags.NOT_SOLD) are left out, unless this design already flies one.
func _build_country_picker() -> void:
	_country_search = LineEdit.new()
	_country_search.placeholder_text = "Search countries"
	_country_search.clear_button_enabled = true
	_country_search.custom_minimum_size.y = 44
	_country_search.text_changed.connect(_filter_countries)
	add_child(_country_search)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for code: String in CountryFlags.codes():
		if not CountryFlags.is_sold(code) and code != str(design.get("country", "")):
			continue
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = "GhostButton"
		b.tooltip_text = CountryFlags.name_of(code)
		b.pressed.connect(_pick_country.bind(code))
		var box := AppTheme.vbox(2)
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 6
		box.offset_right = -6
		box.offset_top = 6
		box.offset_bottom = -9
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.texture = CountryFlags.texture(code)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(picture)
		var label := AppTheme.label(CountryFlags.name_of(code), "", 13)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		box.add_child(label)
		b.add_child(box)
		_country_buttons[code] = b
		grid.add_child(b)
	add_child(grid)


func _filter_countries(query: String) -> void:
	var shown := {}
	for code: String in CountryFlags.search(query):
		shown[code] = true
	for code: String in _country_buttons:
		_country_buttons[code].visible = shown.has(code)


func _pick_country(code: String) -> void:
	_update({"country": code})


## Wide theme fonts (pixel, neon...) would widen the locker past a phone screen: the words give
## way (ellipsis) instead.
func _give_way(b: Button, min_width: float) -> void:
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size.x = min_width


func _section(title: String) -> void:
	add_child(AppTheme.label(title, "", 18, AppTheme.MUTED))


func _choice_grid(keys: Array, columns: int, store: Dictionary, on_pick: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for key: String in keys:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_mark(b, false)
		b.pressed.connect(on_pick.bind(key))
		store[key] = b
		grid.add_child(b)
	return grid


# --- Edits ---------------------------------------------------------------------------------------

func _pick_shape(key: String) -> void:
	_update({"shape": key})


func _pick_pattern(key: String) -> void:
	_update({"pattern": key})


func _pick_emblem(key: String) -> void:
	_update({"emblem": key})


func _set_target(key: String) -> void:
	_palette_target = key
	for k: String in _target_buttons:
		_target_buttons[k].theme_type_variation = "AccentButton" if k == key else "GhostButton"
	_custom_color.color = Color(str(design[key]))


func _set_color(hex: String) -> void:
	_update({_palette_target: hex})


func _toggle_guild_logo(on: bool) -> void:
	_update({"use_guild_logo": on})
	_load_picture()
	_refresh()


func _clear_picture() -> void:
	design.erase("local_image")
	_update({"image_media_id": null, "use_guild_logo": false})
	_load_picture()
	_refresh()


func _update(fields: Dictionary) -> void:
	for key: String in fields:
		design[key] = fields[key]
	design = ToppersLibrary.flag_design(_slug, design) if _slug != "" else FlagFactory.normalize(design)
	changed.emit(design.duplicate())
	_refresh()


func _upload() -> void:
	FilePicker.pick_image(self, _on_picked)


## Keep a copy on this device right away, then upload it to the account when logged in.
func _on_picked(image: Image) -> void:
	if image == null:
		return
	var path := Loadout.save_local_flag_image(image)
	design["local_image"] = path
	_update({"image_media_id": null, "use_guild_logo": false})
	_load_picture()
	_refresh()
	if not ApiManager.is_logged_in():
		_toast("Saved on this device. Log in to show it to your opponents.")
		return
	var body := FilePicker.to_upload(image)
	body["purpose"] = "flag"
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_POST, "/api/media", body)
	if res.ok and res.data.get("id") != null:
		_update({"image_media_id": int(res.data["id"])})
		_toast("Picture uploaded!")
	else:
		_toast("Saved on this device only (upload failed).", AppTheme.RED)


func _toast(text: String, color := AppTheme.MINT) -> void:
	if ui != null:
		ui.toast(text, color)


# --- Display -------------------------------------------------------------------------------------

func _load_picture() -> void:
	_picture = null
	var logo := _guild_logo()
	if design["use_guild_logo"] and logo != "":
		_fetch(logo, "logo")
	elif str(design.get("local_image", "")) != "" and FileAccess.file_exists(str(design["local_image"])):
		_picture = Image.load_from_file(str(design["local_image"]))
		_picture_mode = "photo"
		_picture_key = str(design["local_image"])
	elif design["image_media_id"] != null:
		_fetch("/api/media/%d" % int(design["image_media_id"]), "photo")


func _fetch(url: String, mode: String) -> void:
	RemoteImage.fetch(url, func(texture: Texture2D) -> void:
		if texture and is_instance_valid(self):
			_picture = texture.get_image()
			_picture_mode = mode
			_picture_key = url
			_refresh())


func _guild_logo() -> String:
	var guild: Variant = ApiManager.user.get("guild")
	return str(guild.get("logo_url", "")) if guild is Dictionary and guild.get("logo_url") != null else ""


func _refresh() -> void:
	if _preview == null:
		return
	var has_picture: bool = _picture != null and (design["use_guild_logo"] or str(design.get("local_image", "")) != "" or design["image_media_id"] != null)
	_preview.texture = FlagFactory.texture(design, _picture if has_picture else null, _picture_mode, 1.0, _picture_key)
	if _form == "country":
		for code: String in _country_buttons:
			_mark(_country_buttons[code], code == str(design.get("country", "")))
		return
	var plain := {"color": design["color"], "color2": design["color2"]}
	# Pattern and emblem samples on the form's plainest shape.
	var sample := {"banner": "banner_straight", "feather": "feather"}.get(_form, "rectangle") as String
	for key: String in _shape_buttons:
		_shape_buttons[key].icon = FlagFactory.texture(_merge(plain, {"shape": key, "pattern": "solid", "emblem": "none"}), null, "photo", ICON_SCALE)
		_mark(_shape_buttons[key], key == design["shape"])
	for key: String in _pattern_buttons:
		_pattern_buttons[key].icon = FlagFactory.texture(_merge(plain, {"shape": sample, "pattern": key, "emblem": "none"}), null, "photo", ICON_SCALE)
		_mark(_pattern_buttons[key], key == design["pattern"])
	for key: String in _emblem_buttons:
		_emblem_buttons[key].icon = FlagFactory.texture(_merge(plain, {"shape": sample, "pattern": "solid", "emblem": key}), null, "photo", ICON_SCALE)
		_mark(_emblem_buttons[key], key == design["emblem"])
	var logo := _guild_logo()
	_guild_toggle.disabled = logo == ""
	_guild_toggle.set_pressed_no_signal(design["use_guild_logo"] and logo != "")
	_guild_toggle.tooltip_text = "" if logo != "" else "Join a guild with a logo to use it here."


## Lit (Accent) or not (Ghost), with slim side padding, so a row of six still fits a narrow locker
## (a landscape phone's).
func _mark(button: Button, selected: bool) -> void:
	button.theme_type_variation = "AccentButton" if selected else "GhostButton"
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style := AppTheme.get_theme().get_stylebox(state, button.theme_type_variation).duplicate() as StyleBox
		style.content_margin_left = 4
		style.content_margin_right = 4
		button.add_theme_stylebox_override(state, style)


func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var d := a.duplicate()
	d.merge(b, true)
	return d
