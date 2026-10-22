class_name UiThemePreview
extends Control
## A little mock screen in any interface theme (UiThemes), for the shop's pictures: the theme's
## home tint behind a card with a heading, a line of text and two buttons, beside a player row with
## a level pill, a button and a text field, all in the theme's own fonts, colours and shapes.
## tests/ThumbnailBaker bakes it at 512 x 256 (the shop's 2:1 still); it lays out at any size of
## about that or bigger.

const DESIGN := Vector2(512, 256)


func _init(theme_id: String) -> void:
	var spec := UiThemes.get_spec(theme_id)
	var c: Dictionary = spec["colors"]
	var scale := float(spec["fonts"].get("display", spec["fonts"]["heading"]).get("scale", 1.0))
	theme = AppTheme.preview_theme(theme_id)
	custom_minimum_size = DESIGN
	clip_contents = true

	var tint: Dictionary = spec["dashboard"]
	var page: Color = c.get("page", (c["paper"] as Color).darkened(0.05))
	var gradient := Gradient.new()
	gradient.set_color(0, page.lerp(tint["tint_top"], maxf(float(tint["tint_top_a"]), 0.15)))
	gradient.set_color(1, page.lerp(tint["tint_bottom"], float(tint["tint_bottom_a"])))
	var fill := GradientTexture2D.new()
	fill.gradient = gradient
	fill.fill_from = Vector2(0.0, 0.0)
	fill.fill_to = Vector2(0.4, 1.0)
	var back := TextureRect.new()
	back.texture = fill
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 64)  # Shop cards crop up to an eighth a side.
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	var card := PanelContainer.new()
	var paper := theme.get_stylebox("panel", "CardPanel").duplicate() as StyleBoxFlat
	paper.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", paper)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.45
	row.add_child(card)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 8)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(words)
	words.add_child(_text("Ready, General?", "HeadingLabel", roundi(24 * scale)))
	var line := _text("Your move. Pick a battle.", "", 14)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(line)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.add_child(_button("Play", "Primary", roundi(17 * scale)))
	buttons.add_child(_button("Rooms", "Secondary", roundi(17 * scale)))
	words.add_child(buttons)

	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 9)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	var player := PanelContainer.new()
	player.theme_type_variation = "RowPanel"
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 6)
	player.add_child(who)
	var name_label := _text("Kapitan", "", 14)
	name_label.add_theme_font_override("font", theme.get_font("font", "PrimaryButton"))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(name_label)
	who.add_child(_pill(spec, "LV 7", c["yellow"], c["ink"]))
	side.add_child(player)
	side.add_child(_button("Rewards", "Accent", roundi(16 * scale)))
	var field := LineEdit.new()
	field.placeholder_text = "Say hi..."
	field.add_theme_font_size_override("font_size", 14)
	field.focus_mode = Control.FOCUS_NONE
	side.add_child(field)


func _text(text: String, kind: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = kind
	l.add_theme_font_size_override("font_size", size)
	return l


func _button(text: String, kind: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = kind + "Button"
	b.custom_minimum_size.y = 40
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", size)
	return b


func _pill(spec: Dictionary, text: String, bg: Color, fg: Color) -> PanelContainer:
	var shape: Dictionary = spec["shape"]
	var style := AppTheme.shape_box(spec, bg, shape["pill_radius"], shape["pill_border"], spec["colors"]["line"])
	style.set_content_margin_all(3)
	style.content_margin_left = 9
	style.content_margin_right = 9
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := _text(text, "", 13)
	l.add_theme_font_override("font", theme.get_font("font", "PrimaryButton"))
	l.add_theme_color_override("font_color", fg)
	p.add_child(l)
	return p
