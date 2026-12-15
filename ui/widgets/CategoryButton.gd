class_name CategoryButton
extends RefCounted
## A category tab, the same in the Shop's rail and My Board's locker: an icon (a real item's
## picture for item categories) and the name in the heading font; lit (AccentButton) when it's the
## open one. `compact` slims it for landscape phones.
##
##     var b := CategoryButton.make("Arenas", CategoryButton.item_picture("arena", false), _switch.bind("arena"), false)
##     CategoryButton.light(b, key == open_key)


static func make(label: String, glyph: Control, action: Callable, compact: bool) -> Button:
	var b := AppTheme.button("", "Ghost", action, 40 if compact else 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = label
	var row := AppTheme.hbox(8 if compact else 10)
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8 if compact else 12
	row.offset_right = -8
	var face := AppTheme.get_theme().get_stylebox("normal", "GhostButton")  # Lit tabs share its margins.
	# 5 px more above and below than the face pads (the middle stays put): room for a long name on two lines.
	row.offset_top = face.content_margin_top - ProfileUi.FACE_PAD - 5.0
	row.offset_bottom = -(face.content_margin_bottom - ProfileUi.FACE_PAD) + 5.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)
	var name_label := AppTheme.label(label, "", 15 if compact else 17)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	AppTheme.fit_label(name_label, 11, true)  # Long names shrink to the room beside the icon (in the theme's font), or take two lines.
	row.add_child(name_label)
	b.add_child(row)
	return b


## As wide as its icon and name need (a row of tabs, rather than a rail that sets the width).
static func fit_width(b: Button) -> void:
	var row := b.get_node("Row") as HBoxContainer
	var glyph := row.get_child(0) as Control
	var label := row.get_child(1) as Label
	var text := label.get_theme_font("font").get_string_size(Lang.t(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.x = ceilf(glyph.custom_minimum_size.x + row.get_theme_constant("separation") + text + row.offset_left - row.offset_right + 6.0)


static func light(b: Button, lit: bool) -> void:
	b.theme_type_variation = "AccentButton" if lit else "GhostButton"


## One of the interface theme's icons (for tabs that aren't an item category).
static func icon(name: String, compact: bool) -> Control:
	return TileIcon.new(name, Vector2(24, 24) if compact else Vector2(30, 30))


## A recognisable item of the category, as its tab's picture.
static func item_picture(category: String, compact: bool) -> Control:
	var picture := TextureRect.new()
	var sample := sample_slug(category)
	ShopThumbs.when_ready(category, sample, func() -> void:
		if is_instance_valid(picture):
			picture.texture = ShopThumbs.icon(category, sample, 44))
	picture.custom_minimum_size = Vector2(36, 25) if compact else Vector2(46, 32)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


## A recognisable item of the category (not the plain default, a seasonal one or a country flag).
static func sample_slug(category: String) -> String:
	var all := CosmeticCatalog.slugs(category)
	for slug: String in all:
		if slug != Loadout.DEFAULTS.get(category, "") and str(CosmeticCatalog.info(category, slug).get("season", "")) == "" \
				and not (category == "topper" and ToppersLibrary.is_country_item(slug)):
			return slug
	return all[0] if not all.is_empty() else ""
