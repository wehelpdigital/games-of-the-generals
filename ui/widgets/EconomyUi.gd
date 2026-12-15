class_name EconomyUi
extends RefCounted
## Small shared pieces for the economy UI (daily reward, missions, achievements, match rewards).


## "2d 5h", "5h 12m" or "12m" until an ISO-8601 UTC time; "" when unknown.
static func time_left(iso: String) -> String:
	if iso == "":
		return ""
	var target := Time.get_unix_time_from_datetime_string(iso.trim_suffix("Z").left(19))
	var seconds := int(target - Time.get_unix_time_from_system())
	if seconds <= 0:
		return Lang.t("a moment")
	if seconds >= 86400:
		return Lang.t("%dd %dh") % [seconds / 86400, (seconds % 86400) / 3600]
	if seconds >= 3600:
		return Lang.t("%dh %dm") % [seconds / 3600, (seconds % 3600) / 60]
	return "%dm" % maxi(1, ceili(seconds / 60.0))


## An emoji picture (assets/emoji/<code>.png) at a fixed size.
static func emoji(code: String, side := 32.0) -> TextureRect:
	var rect := TextureRect.new()
	var path := EmojiPicker.DIR + code + ".png"
	rect.texture = load(path) if ResourceLoader.exists(path) else EmojiPicker.texture("2b50")
	rect.custom_minimum_size = Vector2(side, side)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## A rounded chip: coloured background, ink border, short text.
static func chip(text: String, bg: Color, fg := Color.WHITE, size := 14) -> PanelContainer:
	return AppTheme.pill(text, bg, fg, size)


## Credits are shown as the coin and the number. Put COIN in text for coin_text, UIRoot.confirm or
## UIRoot.toast and the coin shows there.
const COIN := "{coin}"


## An amount of credits: the coin, then the number (grouped) in the heading font.
static func coins(amount: int, size := 18, color := AppTheme.INK, prefix := "") -> HBoxContainer:
	var row := AppTheme.hbox(maxi(3, size / 5))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin := CoinIcon.new(roundf(size * 1.15))
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coin)
	var number := AppTheme.label(prefix + ProfileUi.grouped(amount), "", size)
	number.add_theme_font_override("font", AppTheme.heading_font())
	number.add_theme_color_override("font_color", color)
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(number)
	return row


## Changes the number on a coins() row.
static func set_coins(row: HBoxContainer, amount: int, prefix := "") -> void:
	(row.get_child(1) as Label).text = prefix + ProfileUi.grouped(amount)


## A pill (AppTheme.pill) holding the coin and an amount: the wallet.
static func coin_pill(amount: int, bg := AppTheme.GOLD, fg := AppTheme.INK, size := 16) -> PanelContainer:
	var pill := AppTheme.pill(ProfileUi.grouped(amount), bg, fg, size)
	var number := pill.get_child(0) as Label
	pill.remove_child(number)
	var row := AppTheme.hbox(maxi(3, size / 5))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin := CoinIcon.new(roundf(size * 1.15))
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coin)
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(number)
	pill.add_child(row)
	return pill


## Changes the amount on a coin_pill().
static func set_coin_pill(pill: PanelContainer, amount: int) -> void:
	(pill.get_child(0).get_child(1) as Label).text = ProfileUi.grouped(amount)


## Puts the coin on a button, left of its text (the amount).
static func coin_button(button: Button, side := 22) -> void:
	button.icon = CoinIcon.texture(side * 2)
	button.expand_icon = false
	button.add_theme_constant_override("icon_max_width", side)
	button.add_theme_constant_override("h_separation", maxi(4, side / 4))


## Text with the coin wherever it says COIN ("Send it for {coin} 300?"). It wraps like a wrapping
## Label (give it a width); `wrap` false keeps it on one line, as wide as its words.
static func coin_text(text: String, size := 18, color := AppTheme.INK, centered := false, wrap := true) -> RichTextLabel:
	var rich := RichTextLabel.new()
	rich.fit_content = true
	rich.scroll_active = false
	rich.bbcode_enabled = false
	rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered:
		rich.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rich.add_theme_font_size_override("normal_font_size", size)
	rich.add_theme_color_override("default_color", color)
	set_coin_text(rich, text, size)
	return rich


## Replaces a coin_text()'s words.
static func set_coin_text(rich: RichTextLabel, text: String, size := 18) -> void:
	rich.clear()
	var side := roundi(size * 1.1)
	var parts := text.split(COIN)
	for i in parts.size():
		if i > 0:
			rich.add_image(CoinIcon.texture(side * 2), side, side, Color.WHITE, INLINE_ALIGNMENT_CENTER)
		rich.add_text(parts[i])


## How wide coin text runs on one line (for fitting it to a phone).
static func coin_text_width(text: String, size: int, font: Font) -> float:
	var parts := text.split(COIN)
	return font.get_string_size("".join(parts), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + (parts.size() - 1) * size * 1.1


## coin_text() dressed like `label` (font, size, colour, outline, alignment, sizing), to take its
## place. Works before the label is in the tree.
static func coin_text_like(label: Label, text: String) -> RichTextLabel:
	var rich := coin_text(text, _look(label, "font_size", "font_size"), _look(label, "color", "font_color"),
		label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, label.autowrap_mode != TextServer.AUTOWRAP_OFF)
	rich.add_theme_font_override("normal_font", _look(label, "font", "font"))
	var outline: int = _look(label, "constant", "outline_size")
	if outline > 0:
		rich.add_theme_constant_override("outline_size", outline)
		rich.add_theme_color_override("font_outline_color", _look(label, "color", "font_outline_color"))
	rich.custom_minimum_size = label.custom_minimum_size
	rich.size_flags_horizontal = label.size_flags_horizontal
	rich.size_flags_vertical = label.size_flags_vertical
	return rich


## Words with the coin on a button ("Buy  ·  {coin} 900"), laid on its face in its font and
## colours (they dim while it's disabled). Words without COIN go back to being the button's text.
## Set the button's words only through here once it has shown the coin.
static func coin_button_text(button: Button, text: String) -> void:
	var rich := button.get_node_or_null("CoinText") as RichTextLabel
	button.remove_meta("coin_text")
	if not text.contains(COIN):
		if rich:
			rich.free()
		button.text = text
		return
	if not button.is_inside_tree():  # Its look isn't known yet: the words now, the coin once it shows.
		button.text = text.replace(COIN, "")
		button.set_meta("coin_text", text)
		button.tree_entered.connect(func() -> void:
			if button.has_meta("coin_text"):
				coin_button_text(button, str(button.get_meta("coin_text"))), CONNECT_ONE_SHOT)
		return
	var size := button.get_theme_font_size("font_size")
	var font := button.get_theme_font("font")
	if rich == null:
		rich = coin_text("", size, button.get_theme_color("font_color"), true, false)
		rich.name = "CoinText"
		rich.fit_content = false
		rich.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rich.add_theme_font_override("normal_font", font)
		var outline := button.get_theme_constant("outline_size")
		if outline > 0:
			rich.add_theme_constant_override("outline_size", outline)
			rich.add_theme_color_override("font_outline_color", button.get_theme_color("font_outline_color"))
		button.add_child(rich)
		ProfileUi.on_face(button, rich, 0.0, 0.0, 0.0)
		if not button.has_meta("coin_dims"):  # Once per button; the words may come and go.
			button.set_meta("coin_dims", true)
			button.draw.connect(func() -> void:
				var face := button.get_node_or_null("CoinText") as CanvasItem
				if face:
					face.modulate.a = 0.6 if button.disabled else 1.0)
	button.text = ""
	set_coin_text(rich, text, size)
	var s := button.get_theme_stylebox("normal")
	button.custom_minimum_size.x = maxf(button.custom_minimum_size.x,
		coin_text_width(text, size, font) + s.content_margin_left + s.content_margin_right)


## A theme item of a label as it will show: its own override, else its variation's, else Label's.
static func _look(label: Label, kind: String, item: String) -> Variant:
	if label.is_inside_tree():
		match kind:
			"font": return label.get_theme_font(item)
			"font_size": return label.get_theme_font_size(item)
			"color": return label.get_theme_color(item)
			_: return label.get_theme_constant(item)
	var theme := AppTheme.get_theme()
	match kind:
		"font":
			if label.has_theme_font_override(item):
				return label.get_theme_font(item)
			for type: String in [label.theme_type_variation, "Label"]:
				if type != "" and theme.has_font(item, type):
					return theme.get_font(item, type)
			return theme.default_font
		"font_size":
			if label.has_theme_font_size_override(item):
				return label.get_theme_font_size(item)
			for type: String in [label.theme_type_variation, "Label"]:
				if type != "" and theme.has_font_size(item, type):
					return theme.get_font_size(item, type)
			return theme.default_font_size
		"color":
			if label.has_theme_color_override(item):
				return label.get_theme_color(item)
			for type: String in [label.theme_type_variation, "Label"]:
				if type != "" and theme.has_color(item, type):
					return theme.get_color(item, type)
			return AppTheme.INK
		_:
			if label.has_theme_constant_override(item):
				return label.get_theme_constant(item)
			for type: String in [label.theme_type_variation, "Label"]:
				if type != "" and theme.has_constant(item, type):
					return theme.get_constant(item, type)
			return 0
