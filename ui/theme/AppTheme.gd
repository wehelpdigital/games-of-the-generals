class_name AppTheme
extends RefCounted
## The game's UI look, generated in code from the active interface theme (UiThemes): button shapes,
## cards, rows, pills, fields, tooltips, fonts and the palette below. The default, Cartoon Candy,
## has chunky "candy" buttons with a pressed-down lip, cream cards with plum ink borders and drop
## shadows, Lilita One headings and Fredoka body text. Screens pick a variation ("PrimaryButton",
## "CardPanel", "TitleLabel"...) and use the small factories below so every screen stays
## consistent. apply_theme() switches the look; UIRoot.apply_ui_theme() also rebuilds the screens.

# Hues that mean the same in every theme (team colours, rarities, medals, status dots), so they
# stay constants; other scripts use them in their own constants.
const PINK := Color("ff4f8b")
const BLUE := Color("3d8bff")
const MINT := Color("27c98f")
const PURPLE := Color("8b5cf6")
const GOLD := Color("ffb703")
const BRONZE := Color("e08e45")

# Set from the active theme (these are Cartoon Candy's).
static var INK := Color("1d1736")  ## Text, outlines and ink lines.
static var PAPER := Color("fff8ec")  ## Cards.
static var YELLOW := Color("ffcf3f")  ## Warm highlight with INK text on it.
static var RED := Color("ff5a5f")  ## Errors and danger.
static var MUTED := Color("6e678c")  ## Secondary text.
static var SILVER := Color("b9c2d6")
static var SURFACE := Color("ffffff")  ## Rows and text fields.
static var PAGE := Color("f6e8d4")  ## Full-screen pages (the shop).
static var LINE := Color("1d1736")  ## Panel borders.
static var OUTLINE := Color("1d1736")  ## Outlines and shadows behind light text.
static var FOCUS := Color("ff4f8b")  ## Focused fields and the caret.
static var PRIMARY := PINK  ## Button colours of the theme's kinds...
static var SECONDARY := BLUE
static var ACCENT := Color("ffcf3f")
static var SUCCESS := MINT
static var DANGER := Color("ff5a5f")
static var ICON := Color("1d1736")  ## Tint for one-colour icons.

## Button kinds: {"bg": Color, "text": Color}, from the active theme.
static var BUTTONS := {}
static var theme_id := UiThemes.DEFAULT

static var _spec: Dictionary = UiThemes.get_spec(UiThemes.DEFAULT)
static var _theme: Theme
static var _heading: Font
static var _display: Font
static var _body: Font
static var _fonts := {}  # Font spec key -> Font, shared by every theme built.
static var _previews := {}  # Theme id -> Theme, for Settings' preview tiles.


static func _static_init() -> void:
	_use(_saved_theme())


static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build(_spec)
		_theme_boost = text_boost()
	elif _theme_boost != text_boost():  # Built before UiScale knew this is a phone.
		apply_theme(theme_id)
	return _theme


const SCROLLBAR_THICKNESS := 16  ## A scroll bar's width (UI px): seen on a phone, grabbed with a mouse.
const SCROLLBAR_HANDLE_MIN := 40  ## Its handle's shortest length (UI px), however long the page.

## Phones' small text is up to this many pixels bigger than the sizes screens ask for: their UI is
## drawn small (UiScale) so the layout fits, and the text gets back some size to read easily. The
## full boost up to BOOST_FULL_UNTIL px, less above, none from BOOST_NONE_FROM (headings and banners
## are big enough). Labels (label()) and buttons (button()) add it to whatever size they're given,
## then or later; a control with the "exact_size" meta keeps its size as set (text fitted to a
## shape, like a powerup card's).
const PHONE_TEXT_BOOST := 5
const BOOST_FULL_UNTIL := 18
const BOOST_NONE_FROM := 30

static var _theme_boost := 0


## Whether this device boosts text (phones), as the boost for 16 px text: 0 elsewhere.
static func text_boost() -> int:
	return text_boost_for(16)


## How many pixels bigger text set at `size` is drawn on this device.
static func text_boost_for(size: int) -> int:
	if not UiScale.is_phone() or size >= BOOST_NONE_FROM:
		return 0
	if size <= BOOST_FULL_UNTIL:
		return PHONE_TEXT_BOOST
	return roundi(PHONE_TEXT_BOOST * float(BOOST_NONE_FROM - size) / float(BOOST_NONE_FROM - BOOST_FULL_UNTIL))


## Switches the interface theme: the palette and fonts above change, and the shared Theme resource
## is refilled in place, so every control using it restyles at once. Colours that scripts stored on
## controls when building them only change when those controls are rebuilt (UIRoot does that).
static func apply_theme(id: String) -> void:
	_use(id)
	if _theme == null:
		return
	var fresh := _build(_spec)
	_theme_boost = text_boost()
	_theme.clear()
	_theme.merge_with(fresh)
	_theme.default_font = fresh.default_font
	_theme.default_font_size = fresh.default_font_size


## A finished Theme for any interface theme, without switching to it (Settings' preview tiles).
static func preview_theme(id: String) -> Theme:
	if not _previews.has(id):
		_previews[id] = _build(UiThemes.get_spec(id))
	return _previews[id]


## Bold UI text (pills, tiles, chips, eyebrows): Lilita One in Cartoon Candy.
static func heading_font() -> Font:
	if _heading == null:
		_heading = _font(_spec, "heading")
	return _heading


## The theme's showpiece face, on buttons, HeadingLabel and TitleLabel (often the heading font).
static func display_font() -> Font:
	if _display == null:
		_display = _font(_spec, "display")
	return _display


## The theme's text font (Fredoka in Cartoon Candy).
static func body_font() -> Font:
	if _body == null:
		_body = _font(_spec, "body")
	return _body


## How much the theme scales display text (buttons, headings, titles): wide faces are set smaller.
static func display_scale() -> float:
	return float(_display_spec(_spec).get("scale", 1.0))


# --- Factories --------------------------------------------------------------------------------

static func button(text: String, kind := "Primary", action := Callable(), height := 56.0) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = kind + "Button"
	b.custom_minimum_size.y = height
	b.focus_mode = Control.FOCUS_NONE
	if action.is_valid():
		b.pressed.connect(action)
	b.theme_changed.connect(_scale_size.bind(b))
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	# Hover grows a button a little; not on touch screens, where a finger dragging a list would
	# set every button it passes bouncing (and cost a tween each).
	b.mouse_entered.connect(func() -> void:
		if not UiScale.is_handheld():
			_bounce(b, 1.0 if b.disabled else hover_scale(b)))
	b.mouse_exited.connect(func() -> void:
		if not UiScale.is_handheld() or not b.scale.is_equal_approx(Vector2.ONE):
			_bounce(b, 1.0))
	return b


## A text size a screen gives a button (add_theme_font_size_override) is in Cartoon Candy's terms,
## like the theme's own button size: in a theme whose display face is set smaller (wide faces) or
## larger, it follows that scale too. Runs as the button joins the tree, on each new size and on
## each theme change, always from the screen's own size ("base_size"): a button made in Cartoon
## Candy kept its full size after a switch to a wide face and ran out of room ("Random...").
static func _scale_size(b: Button) -> void:
	if not b.has_theme_font_size_override("font_size") or b.get_meta("exact_size", false):
		return
	var size := b.get_theme_font_size("font_size")
	if size == int(b.get_meta("fit_set", -1)) and size != int(b.get_meta("scaled_size", -1)):
		return  # A size fit_button() stepped down to: already scaled (boosting it again cut the words).
	var base := size
	if size == int(b.get_meta("scaled_size", -1)):
		base = int(b.get_meta("base_size", size))  # The size set here: scale the screen's own again.
	var scaled := base
	if b.get_theme_font("font") == display_font():  # Not a button given a font of its own.
		scaled = roundi(base * display_scale())
	scaled += text_boost_for(scaled)
	b.set_meta("base_size", base)
	b.set_meta("scaled_size", scaled)
	if scaled != size:
		b.add_theme_font_size_override("font_size", scaled)


static func label(text: String, kind := "", size := 0, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	if kind != "":
		l.theme_type_variation = kind if kind.ends_with("Label") else kind + "Label"
	if size > 0:
		if l.theme_type_variation in ["HeadingLabel", "TitleLabel"]:
			size = roundi(size * display_scale())
		size += text_boost_for(size)
		l.add_theme_font_size_override("font_size", size)
		l.set_meta("boosted", size)
	if color.a > 0.0:
		l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if text_boost() > 0:
		l.theme_changed.connect(_boost_label.bind(l))
	return l


## Phones: a size a screen sets on a label after making it gets the boost too. Sizes set here, and
## the ones fit_label() steps down to, are left alone.
static func _boost_label(l: Label) -> void:
	if not l.has_theme_font_size_override("font_size") or l.get_meta("exact_size", false):
		return
	var size := l.get_theme_font_size("font_size")
	if size == int(l.get_meta("boosted", -1)) or size == int(l.get_meta("fit_set", -1)):
		return
	var boosted := size + text_boost_for(size)
	l.set_meta("boosted", boosted)
	if boosted != size:
		l.add_theme_font_size_override("font_size", boosted)


## Keeps a one-line label whole in the width its container gives it, in every theme's font: the
## text shrinks (to `min_size` at least) until it fits, and only then does an ellipsis shorten it.
## Unlike clip_text, letters are never cut through (tall faces' tops and tails, outlines). The label
## takes no width of its own, so give it some (expand, fill a column). Call again after new text.
## `two_lines`: a name too long for one line at a readable size (a longer language) breaks onto two
## lines instead, if the label is tall enough for them (a category tab's name).
static func fit_label(l: Label, min_size := 11, two_lines := false) -> Label:
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.set_meta("fit_min", min_size)
	l.set_meta("fit_two_lines", two_lines)
	if not l.resized.is_connected(_fit_label):
		l.resized.connect(_fit_label.bind(l))
	_fit_label(l)
	return l


static func _fit_label(l: Label) -> void:
	if not is_instance_valid(l) or not l.is_inside_tree() or l.size.x <= 1.0 or l.get_meta("fitting", false):
		return  # (Its own size change below can resize it again at once: no fitting inside a fitting.)
	l.set_meta("fitting", true)
	var current := l.get_theme_font_size("font_size")
	if not l.has_meta("fit_size") or current != int(l.get_meta("fit_set", current)):
		l.set_meta("fit_size", current)  # The size asked for (by the theme or the screen), before fitting.
	var want: int = l.get_meta("fit_size")
	var low: int = mini(l.get_meta("fit_min", 11), want)
	var font := l.get_theme_font("font")
	var text := Lang.t(l.text).to_upper() if l.uppercase else Lang.t(l.text)  # As it shows (translated).
	var room := l.size.x - l.get_theme_stylebox("normal").get_minimum_size().x
	var size := want
	while size > low and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	if l.get_meta("fit_two_lines", false):
		var one_line := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room and size >= want - 2
		var wrapped := -1
		if not one_line and text.contains(" "):
			for s in range(want, low - 1, -1):  # The largest size whose two lines fit, each word whole.
				var whole := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, s, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
				if whole.x <= room and whole.y <= font.get_height(s) * 2.0 + 1.0 and font.get_height(s) * 2.0 <= l.size.y + 6.0:  # (May reach 3 px into the padding.)
					wrapped = s
					break
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrapped > 0 else TextServer.AUTOWRAP_OFF
		l.max_lines_visible = 2 if wrapped > 0 else -1
		if wrapped > 0:
			size = wrapped
	l.set_meta("fit_set", size)
	if size != current:
		l.add_theme_font_size_override("font_size", size)
	l.set_meta("fitting", false)


## A button whose words follow the width its container gives it (a card's column), in any language
## and theme font: the words take no width of their own, step down (to `min_size` at least) until
## they fit, and only then break onto a second line. Call after setting its font size.
static func fit_button(b: Button, min_size := 12) -> Button:
	b.clip_text = true
	b.set_meta("fit_min", min_size)
	if not b.resized.is_connected(_fit_button):
		b.resized.connect(_fit_button.bind(b))
	_fit_button(b)
	return b


static func _fit_button(b: Button) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree() or b.size.x <= 1.0 or b.get_meta("fitting", false):
		return
	b.set_meta("fitting", true)
	var current := b.get_theme_font_size("font_size")
	if not b.has_meta("fit_size") or current != int(b.get_meta("fit_set", current)):
		b.set_meta("fit_size", current)
	var want: int = b.get_meta("fit_size")
	var low: int = mini(b.get_meta("fit_min", 12), want)
	var font := b.get_theme_font("font")
	var text := b.atr(b.text)
	var room := b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x - 2.0
	if b.icon:
		room -= b.icon.get_width() + b.get_theme_constant("h_separation")
	var size := want
	while size > low and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	var fits := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room
	b.clip_text = fits
	b.autowrap_mode = TextServer.AUTOWRAP_OFF if fits else TextServer.AUTOWRAP_WORD_SMART
	b.set_meta("fit_set", size)
	if size != current:
		b.add_theme_font_size_override("font_size", size)
	b.set_meta("fitting", false)


static func card(kind := "Card") -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = kind + "Panel"
	return p


## A coloured rounded "pill" (status chips, prices, badges). Text that would be hard to read on
## `bg` gets an ink outline (themes with outlined text) or switches to ink or white.
static func pill(text: String, bg: Color, fg := Color.WHITE, size := 18) -> PanelContainer:
	var p := PanelContainer.new()
	var shape: Dictionary = _spec["shape"]
	var style := _box(bg, shape["pill_radius"], shape["pill_border"], LINE)
	style.set_content_margin_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 14
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(text, "", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", heading_font())
	_pill_text(l, bg, fg)
	p.add_child(l)
	return p


## Recolour/retext a pill made by pill().
static func set_pill(p: PanelContainer, text: String, bg: Color, fg := Color.WHITE) -> void:
	var l := p.get_child(0) as Label
	l.text = text
	_pill_text(l, bg, fg)
	var style := p.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.bg_color = bg
	p.add_theme_stylebox_override("panel", style)


## Pill text reads at 4.5:1: light text keeps its colour with an outline in themes that outline
## text (Cartoon Candy, Retro Pixel), otherwise it turns ink or white.
static func _pill_text(l: Label, bg: Color, fg: Color) -> void:
	var outline := 0
	var color := fg
	if UiThemes.contrast(fg, bg) < 4.5:
		if int(_spec["shape"]["text_outline"]) > 0 and UiThemes.contrast(fg, OUTLINE) >= 4.5 and UiThemes.contrast(OUTLINE, bg) >= 3.0:
			outline = 4 if l.get_theme_font_size("font_size") >= 18 else 3
		else:
			color = readable_on(bg, fg, 4.5)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", outline)


## `preferred` when it is readable on `bg` (3:1 by default, for bold display text), else the
## theme's ink, white or the outline colour, whichever reads first, or black.
static func readable_on(bg: Color, preferred := Color.WHITE, ratio := 3.0) -> Color:
	if bg.a < 0.5 or UiThemes.contrast(preferred, bg) >= ratio:
		return preferred
	for color: Color in [INK, Color.WHITE, OUTLINE]:
		if UiThemes.contrast(color, bg) >= ratio:
			return color
	return Color.BLACK if UiThemes.contrast(Color.BLACK, bg) >= UiThemes.contrast(Color.WHITE, bg) else Color.WHITE


## `color` darkened (or, on a dark `bg`, lightened) just enough to read as text on `bg`: for
## coloured captions such as rarities, prices and "Owned".
static func readable_text(color: Color, bg := PAPER, ratio := 4.5) -> Color:
	var dark_bg := UiThemes.contrast(bg, Color.BLACK) < UiThemes.contrast(bg, Color.WHITE)
	for i in 12:
		if UiThemes.contrast(color, bg) >= ratio:
			break
		color = color.lightened(0.15) if dark_bg else color.darkened(0.12)
	return color


## The theme's button shape in any colour, for buttons coloured in code. `state`: "normal",
## "hover", "pressed" or "disabled" (the colour is adjusted to match).
static func button_style(bg: Color, state := "normal") -> StyleBoxFlat:
	return _button_box(_spec, bg, state, roundi(24 * display_scale()))


## JSON numbers arrive as floats; show them as whole numbers ("1200", not "1200.0").
static func num(value: Variant) -> String:
	return str(int(value)) if value is float or value is int else str(value)


static func vbox(separation := 14) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func hbox(separation := 12) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A text field. `secret` (passwords) hides what's typed, with an eye at the right end to show it.
static func field(placeholder: String, secret := false) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = placeholder
	f.secret = secret
	f.custom_minimum_size.y = 52
	f.resized.connect(_fit_placeholder.bind(f))
	if secret:
		_add_reveal(f)
	return f


const REVEAL_WIDTH := 46.0  ## A password field's eye button, at its right end.
const REVEAL_ROOM := 30  ## The part of it the typed text keeps clear of (the field's own padding is the rest).
static var _reveal_room: ImageTexture


## A password field's eye (meta "reveal" on the field): tap it to show the password, tap again to
## hide it. The field keeps clear of it with a blank right_icon, which LineEdit leaves room for;
## WebTextInput keeps its HTML input off it (meta "reveal_inset").
static func _add_reveal(f: LineEdit) -> void:
	if _reveal_room == null:
		_reveal_room = ImageTexture.create_from_image(Image.create_empty(REVEAL_ROOM, 1, false, Image.FORMAT_RGBA8))
	f.right_icon = _reveal_room
	f.set_meta("reveal_inset", REVEAL_WIDTH)
	var eye := Button.new()
	eye.name = "Reveal"
	eye.flat = true
	eye.toggle_mode = true
	eye.focus_mode = Control.FOCUS_NONE  # The field keeps the keyboard.
	eye.tooltip_text = "Show password"
	eye.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		eye.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	eye.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	eye.offset_left = -REVEAL_WIDTH
	var glyph := TileIcon.new("eye", Vector2(24, 24))
	glyph.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	glyph.offset_left = -12.0
	glyph.offset_top = -12.0
	glyph.offset_right = 12.0
	glyph.offset_bottom = 12.0
	glyph.modulate.a = 0.8
	eye.add_child(glyph)
	eye.toggled.connect(func(shown: bool) -> void:
		f.secret = not shown
		glyph.set_icon("eye_off" if shown else "eye")
		eye.tooltip_text = "Hide password" if shown else "Show password")
	f.add_child(eye)
	f.set_meta("reveal", eye)


## Hides a password field's text again (its eye back to closed): a form that is sent or reopened.
static func hide_secret(f: LineEdit) -> void:
	var eye: Variant = f.get_meta("reveal", null)
	if eye is Button and is_instance_valid(eye):
		(eye as Button).button_pressed = false


## A placeholder too long for its field (a narrow phone row, a wide theme font) drops words from
## the end, with an ellipsis, instead of being cut through a letter at the field's edge.
static func _fit_placeholder(f: LineEdit) -> void:
	if not is_instance_valid(f) or f.size.x <= 1.0:
		return
	if f.placeholder_text != str(f.get_meta("placeholder_set", "")):
		f.set_meta("placeholder_full", f.placeholder_text)  # New text from its screen.
	var full := Lang.t(str(f.get_meta("placeholder_full", f.placeholder_text)))  # As it shows (translated).
	var font := f.get_theme_font("font")
	var font_size := f.get_theme_font_size("font_size")
	var room := f.size.x - f.get_theme_stylebox("normal").get_minimum_size().x - 2.0
	if f.right_icon:  # A password field's eye.
		room -= f.right_icon.get_width()
	var words := full.split(" ")
	var text := full
	while words.size() > 1 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		words.resize(words.size() - 1)
		text = " ".join(words).rstrip(",.:;-") + "…"
	f.set_meta("placeholder_set", text)
	f.placeholder_text = text


## Centres `child` on screen, capped at `max_width` so wide monitors don't stretch it. A dialog
## with a dialog_body() keeps within the screen's height: the body scrolls, the rest stays put.
## Anything still taller than the screen (short landscape phones, large text) scrolls as a whole
## instead of running off the top and bottom.
static func centered(child: Control, max_width := 520.0) -> Control:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # At least the scroll's size, so the
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL  # child sits centred while it fits.
	scroll.add_child(center)
	child.custom_minimum_size.x = max_width
	# The card sits in a slot sized to it, through a scaler that shrinks it a little when it's just
	# taller than the screen (fit_dialog), so it shows whole instead of scrolling a sliver.
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.set_meta("card_slot", true)
	var scaler := Control.new()
	scaler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scaler.set_meta("fit_scaler", true)
	slot.add_child(scaler)
	scaler.add_child(child)
	center.add_child(slot)
	scroll.resized.connect(_fit_width.bind(scroll, child, max_width))
	child.minimum_size_changed.connect(_refit_soon.bind(scroll, child))
	return scroll


## Room a dialog keeps from every edge of the screen on phones: the same at the sides as above and
## below, so a dialog sits evenly in the screen (wider screens cap its width instead).
const DIALOG_MARGIN := 12.0
## A card (or a card's scrolling middle) only a little taller than the screen is shown whole, shrunk
## to fit with its margin, rather than scrolling a sliver: down to this scale. Anything taller keeps
## its size and scrolls.
const FIT_MIN_SCALE := 0.78
## The least a dialog body shrinks to on very short screens (then the whole card scrolls).
const DIALOG_BODY_MIN := 72.0


## The middle of a dialog card: scrolls when the card would be taller than the screen, so its title
## and close button (above it) and its buttons (below it) stay in sight. AppTheme.centered() sizes
## it: as tall as `content` (at least `min_height`, at most `max_height`, e.g. a list that keeps one
## size as it loads) while the card fits, else whatever height the screen leaves.
static func dialog_body(content: Control, min_height := 0.0, max_height := INF) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.set_meta("dialog_body", Vector2(min_height, max_height))
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return scroll


## True on screens too short for a dialog's roomy portrait layout (landscape phones): dialogs put
## things side by side there and use smaller headings.
static func short_screen(node: Node) -> bool:
	if not node.is_inside_tree():
		return false
	var view := SafeArea.size(node)
	# Landscape phones too: their UI is 600 px tall (UiScale) but a phone's screen is short.
	return view.x > view.y and (view.y < 560.0 or UiScale.is_phone())


## Sizes the dialog_body() scroll boxes in `card` so the card fits `holder` (centered()'s scroll
## box) with DIALOG_MARGIN above and below: each body is as tall as its content up to the height
## the rest of its column leaves.
static func fit_dialog(holder: Control, card: Control) -> void:
	if not is_instance_valid(card) or not card.is_inside_tree() or holder.size.y <= 0.0:
		return
	var room := holder.size.y - DIALOG_MARGIN * 2.0
	var bodies: Array[ScrollContainer] = []
	var wants: Array[float] = []
	var full := card.get_combined_minimum_size().y  # The card's height with every body shown whole.
	for node: Node in card.find_children("*", "ScrollContainer", true, false):
		var body := node as ScrollContainer
		if not body.has_meta("dialog_body") or body.get_child_count() == 0:
			continue
		var content := body.get_child(0) as Control
		if not body.has_meta("fit_hooked"):  # Its content changes size (a list loads): fit again.
			body.set_meta("fit_hooked", true)
			content.minimum_size_changed.connect(_refit_soon.bind(holder, card))
		if not body.visible:
			continue
		var limits: Vector2 = body.get_meta("dialog_body")
		var want := clampf(content.get_combined_minimum_size().y, limits.x, limits.y)
		full += want - body.get_combined_minimum_size().y
		bodies.append(body)
		wants.append(want)
	# Only a little too tall: every body shows whole and the card shrinks to fit (_fit_scale), so
	# nothing scrolls a sliver. Much taller: the bodies scroll in the room the rest of the card leaves.
	var whole := full <= room or full * FIT_MIN_SCALE <= room
	for i in bodies.size():
		var body := bodies[i]
		var want := wants[i]
		var height := want if whole else maxf(minf(want, room - _height_around(body, card)), minf(want, DIALOG_BODY_MIN))
		if absf(body.custom_minimum_size.y - height) > 0.5:
			body.custom_minimum_size.y = height
	_fit_scale(card, room, holder.size.x - DIALOG_MARGIN * 2.0)


## Shrinks a card that is only a little taller than `room` (by at most FIT_MIN_SCALE) so it shows
## whole, and sizes its slot to match, so centered() shows it with its margin. Taller cards keep
## their size and scroll. A card whose rows are wider than `room_x` (a row of buttons on a 360 px
## phone) shrinks to fit that too, as far as FIT_MIN_SCALE.
static func _fit_scale(card: Control, room: float, room_x := INF) -> void:
	var scaler := card.get_parent() as Control
	if scaler == null or not scaler.has_meta("fit_scaler"):
		return
	var natural := card.get_combined_minimum_size()
	card.size = natural  # The scaler isn't a container: the card takes its own size.
	var fit := 1.0
	if natural.y > room and natural.y > 0.0 and room / natural.y >= FIT_MIN_SCALE:
		fit = room / natural.y
	if natural.x > room_x and natural.x > 0.0:
		fit = minf(fit, maxf(room_x / natural.x, FIT_MIN_SCALE))
	scaler.scale = Vector2.ONE * fit
	(scaler.get_parent() as Control).custom_minimum_size = natural * fit

## How much height the card adds around `node`: the other rows of every column it sits in, their
## gaps, and panel and margin padding.
static func _height_around(node: Control, card: Control) -> float:
	var extra := 0.0
	while node != card and node.get_parent() is Control:
		var parent := node.get_parent() as Control
		if parent is BoxContainer and (parent as BoxContainer).vertical:
			var shown := 0
			for sibling: Node in parent.get_children():
				if sibling is Control and (sibling as Control).visible and not (sibling as Control).top_level:
					shown += 1
					if sibling != node:
						extra += (sibling as Control).get_combined_minimum_size().y
			extra += parent.get_theme_constant("separation") * maxi(shown - 1, 0)
		elif parent is PanelContainer:
			extra += parent.get_theme_stylebox("panel").get_minimum_size().y
		elif parent is MarginContainer:
			extra += parent.get_theme_constant("margin_top") + parent.get_theme_constant("margin_bottom")
		node = parent
	return extra


static func _refit_soon(holder: Control, card: Control) -> void:
	if not is_instance_valid(card) or card.has_meta("fit_queued"):
		return
	card.set_meta("fit_queued", true)
	var refit := func() -> void:
		if is_instance_valid(card) and is_instance_valid(holder):
			card.remove_meta("fit_queued")
			fit_dialog(holder, card)
	refit.call_deferred()


## Card padding: the theme's roomy 26 px, or 14 px on phone-width screens (and landscape phones).
## Works before the card is on screen too (it reads the theme's own style then).
static func set_card_padding(card: Control, compact: bool) -> void:
	if compact:
		var source := card.get_theme_stylebox("panel") if card.is_inside_tree() \
			else get_theme().get_stylebox("panel", card.theme_type_variation)
		var style := source.duplicate() as StyleBoxFlat
		if style:
			style.set_content_margin_all(14)
			card.add_theme_stylebox_override("panel", style)
	else:
		card.remove_theme_stylebox_override("panel")


## Puts `content` in `scroll` so that when it's only a little taller than the box (by at most
## FIT_MIN_SCALE) it shrinks, centred, to show whole rather than scroll a sliver; taller content keeps
## its size and scrolls as usual. Pages use it for their scrolling bodies.
static func scroll_fit(scroll: ScrollContainer, content: Control) -> void:
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.set_meta("fit_slot", true)
	var scaler := Control.new()
	scaler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(scaler)
	scaler.add_child(content)
	scroll.add_child(slot)
	var queued := [false]
	var refit := func() -> void:
		if queued[0]:
			return
		queued[0] = true
		(func() -> void:
			queued[0] = false
			_scroll_fit(scroll, slot, scaler, content)).call_deferred()
	scroll.resized.connect(refit)
	content.minimum_size_changed.connect(refit)
	refit.call()


static func _scroll_fit(scroll: ScrollContainer, slot: Control, scaler: Control, content: Control) -> void:
	if not is_instance_valid(content) or not content.is_inside_tree() or scroll.size.y <= 0.0:
		return
	var bar := scroll.get_v_scroll_bar()
	var width := scroll.size.x - (bar.size.x if bar.visible else 0.0)
	var natural := content.get_combined_minimum_size()
	var fit := 1.0
	if natural.y > scroll.size.y and scroll.size.y / natural.y >= FIT_MIN_SCALE:
		fit = scroll.size.y / natural.y
	elif natural.y <= scroll.size.y and content.size_flags_vertical & Control.SIZE_EXPAND:
		natural.y = scroll.size.y  # Content that fills the box (a centred card) still does.
	content.size = Vector2(maxf(width, natural.x), natural.y)  # The scaler isn't a container.
	scaler.scale = Vector2.ONE * fit
	scaler.position.x = width * (1.0 - fit) * 0.5
	slot.custom_minimum_size.y = natural.y * fit


## A card centred on a scrolling page with a margin. Phones get a slimmer margin and padding so
## the card can use nearly the full width.
static func page_scroll(owner: Control, card: Control, max_width: float) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.add_child(card)
	center.add_child(margin)
	scroll_fit(scroll, center)  # A card just a little too tall shrinks to show whole.
	var fit := func() -> void:
		var narrow := UiScale.narrow(owner)
		var gap := 8 if narrow or SafeArea.size(owner).x < 640.0 else 16  # Phones, 16:9 ones in landscape too.
		for side: String in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, gap)
		if narrow and not card.has_meta("compact"):
			var style := card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			if style:
				style.set_content_margin_all(14)
				card.add_theme_stylebox_override("panel", style)
			card.set_meta("compact", true)
		card.custom_minimum_size.x = minf(max_width, SafeArea.size(owner).x - gap * 2.0)
	owner.resized.connect(fit)
	fit.call_deferred()
	return scroll


static func _fit_width(scroll: Control, child: Control, max_width: float) -> void:
	child.custom_minimum_size.x = minf(max_width, scroll.size.x - DIALOG_MARGIN * 2.0)
	fit_dialog(scroll, child)


## Soft glow behind menu content so it stands out from the busy 3D board: cream in Cartoon Candy,
## a dark vignette in the darker themes.
static func backdrop_glow(strength := 0.8) -> TextureRect:
	var glow: Color = _spec["colors"]["glow"]
	var gradient := Gradient.new()
	gradient.set_color(0, Color(glow, strength))
	gradient.set_color(1, Color(glow, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var rect := TextureRect.new()
	rect.texture = tex
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Entrance animation: drop in with a little overshoot.
static func pop_in(control: Control, delay := 0.0) -> void:
	control.modulate.a = 0.0
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * 0.92
	var t := control.create_tween().set_parallel(true)
	t.tween_property(control, "modulate:a", 1.0, 0.18).set_delay(delay)
	t.tween_property(control, "scale", Vector2.ONE, 0.32).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _bounce(control: Control, to: float) -> void:
	if not control.is_inside_tree():
		return
	control.create_tween().tween_property(control, "scale", Vector2.ONE * to, 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## How much a hovered control (scaled around its centre) may grow: up to `grow`, at most about
## 8 px a side for wide buttons, and never past the edge of a scroll box, a clipped panel or the
## window, where it would be cut off. 1.0 when it has no room (the lighter hover colour still shows).
static func hover_scale(control: Control, grow := 1.05) -> float:
	if not control.is_inside_tree():
		return 1.0
	var xf := control.get_global_transform()
	var unscaled := xf.get_scale() / Vector2(maxf(control.scale.x, 0.01), maxf(control.scale.y, 0.01))
	var half := control.size * 0.5 * unscaled
	if half.x < 1.0 or half.y < 1.0:
		return 1.0
	var center := xf * (control.size * 0.5)
	var room := minf(grow, 1.0 + 8.0 / maxf(half.x, half.y))
	var limits: Array[Rect2] = [SafeArea.display_rect(control)]  # The display's edges.
	var node := control.get_parent()
	while node is CanvasItem:
		var clipper := node as Control
		if clipper != null and (clipper.clip_contents or clipper.clip_children != CanvasItem.CLIP_CHILDREN_DISABLED):
			limits.append(clipper.get_global_rect())
		node = node.get_parent()
	for r: Rect2 in limits:
		room = minf(room, minf(center.x - r.position.x, r.end.x - center.x) / half.x)
		room = minf(room, minf(center.y - r.position.y, r.end.y - center.y) / half.y)
	# The bounce overshoots its target by about a tenth of the way.
	return maxf(1.0, 1.0 + (room - 1.0) / 1.1)


# --- Active theme -----------------------------------------------------------------------------

## The saved choice (ui/ui_theme in user://settings.cfg, as UIRoot stores it). Test scenes use
## Cartoon Candy so their screenshots don't depend on the machine; --ui-theme=<id> picks another.
static func _saved_theme() -> String:
	var id := UiThemes.DEFAULT
	var testing := false
	for arg: String in OS.get_cmdline_args():
		testing = testing or arg.begins_with("res://tests/")
	var config := ConfigFile.new()
	if not testing and config.load("user://settings.cfg") == OK:
		id = str(config.get_value("ui", "ui_theme", id))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--ui-theme="):
			id = arg.trim_prefix("--ui-theme=")
	return id if UiThemes.has(id) else UiThemes.DEFAULT


static func _use(id: String) -> void:
	theme_id = id if UiThemes.has(id) else UiThemes.DEFAULT
	_spec = UiThemes.get_spec(theme_id)
	var c: Dictionary = _spec["colors"]
	INK = c["ink"]
	PAPER = c["paper"]
	YELLOW = c["yellow"]
	RED = c["red"]
	MUTED = c["muted"]
	SILVER = c["silver"]
	SURFACE = c["surface"]
	PAGE = c.get("page", c["paper"].darkened(0.05))
	LINE = c["line"]
	OUTLINE = c["outline"]
	FOCUS = c["focus"]
	ICON = c.get("icon", c["ink"])
	BUTTONS = {}
	for kind: String in _spec["buttons"]:
		BUTTONS[kind] = {"bg": _spec["buttons"][kind][0], "text": _spec["buttons"][kind][1]}
	PRIMARY = BUTTONS["Primary"]["bg"]
	SECONDARY = BUTTONS["Secondary"]["bg"]
	ACCENT = BUTTONS["Accent"]["bg"]
	SUCCESS = BUTTONS["Success"]["bg"]
	DANGER = BUTTONS["Danger"]["bg"]
	_heading = null
	_display = null
	_body = null


# --- Theme ------------------------------------------------------------------------------------

static func _build(spec: Dictionary) -> Theme:
	var c: Dictionary = spec["colors"]
	var shape: Dictionary = spec["shape"]
	var heading := _font(spec, "display")
	var scale := float(_display_spec(spec).get("scale", 1.0))
	var theme := Theme.new()
	theme.default_font = _font(spec, "body")
	theme.default_font_size = 20 + text_boost_for(20)

	theme.set_color("font_color", "Label", c["ink"])

	var button_size := roundi(24 * scale)
	button_size += text_boost_for(button_size)
	for kind: String in spec["buttons"]:
		var type := kind + "Button"
		theme.set_type_variation(type, "Button")
		var bg: Color = spec["buttons"][kind][0]
		var fg: Color = spec["buttons"][kind][1]
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var box := _button_box(spec, bg, state, button_size)
			if kind == "Ghost" and shape.get("ghost_border", 0) > 0:
				box.set_border_width_all(shape["ghost_border"])
				box.border_color = c["line"]
			theme.set_stylebox(state, type, box)
		theme.set_stylebox("focus", type, StyleBoxEmpty.new())
		theme.set_constant("align_to_largest_stylebox", type, 0)  # Text follows the face down when pressed.
		theme.set_font("font", type, heading)
		theme.set_font_size("font_size", type, button_size)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			theme.set_color(state, type, fg)
		theme.set_color("font_disabled_color", type, Color(fg, 0.7))
		if shape["text_outline"] > 0 and UiThemes.contrast(fg, c["outline"]) > 4.5:
			theme.set_color("font_outline_color", type, c["outline"])
			theme.set_constant("outline_size", type, shape["text_outline"])

	theme.set_type_variation("CardPanel", "PanelContainer")
	var card_style := shape_box(spec, c["paper"], shape["card_radius"], shape["card_border"], c["line"])
	card_style.border_width_left = shape.get("card_edge", shape["card_border"])  # A console-style edge.
	card_style.set_content_margin_all(26)
	var shadow: Array = shape["card_shadow"]
	card_style.shadow_color = Color(shape.get("shadow_color", c["outline"]), shadow[0])
	card_style.shadow_offset = shadow[1]
	card_style.shadow_size = shadow[2]
	theme.set_stylebox("panel", "CardPanel", card_style)

	theme.set_type_variation("RowPanel", "PanelContainer")
	var row := shape_box(spec, c["surface"], shape["row_radius"], shape["row_border"], shape.get("row_line", c["line"]))
	row.set_content_margin_all(10)
	row.content_margin_left = 14
	row.content_margin_right = 12
	theme.set_stylebox("panel", "RowPanel", row)

	theme.set_type_variation("BarPanel", "PanelContainer")
	var bar := shape_box(spec, Color(c["paper"], 0.94), shape["bar_radius"], shape["bar_border"], c["line"])
	bar.set_content_margin_all(8)
	bar.content_margin_left = 14
	bar.content_margin_right = 14
	theme.set_stylebox("panel", "BarPanel", bar)

	theme.set_type_variation("TitleLabel", "Label")
	theme.set_font("font", "TitleLabel", heading)
	theme.set_font_size("font_size", "TitleLabel", roundi(72 * scale))
	theme.set_color("font_color", "TitleLabel", c["title"])
	theme.set_color("font_outline_color", "TitleLabel", c.get("title_outline", c["outline"]))
	theme.set_constant("outline_size", "TitleLabel", shape["title_outline"])
	var title_shadow: Array = shape["title_shadow"]
	theme.set_color("font_shadow_color", "TitleLabel", Color(shape.get("title_shadow_color", c["outline"]), title_shadow[0]))
	theme.set_constant("shadow_offset_y", "TitleLabel", title_shadow[1])

	theme.set_type_variation("HeadingLabel", "Label")
	theme.set_font("font", "HeadingLabel", heading)
	theme.set_font_size("font_size", "HeadingLabel", roundi(36 * scale))
	theme.set_color("font_color", "HeadingLabel", c["ink"])

	theme.set_type_variation("MutedLabel", "Label")
	theme.set_font_size("font_size", "MutedLabel", 18 + text_boost_for(18))
	theme.set_color("font_color", "MutedLabel", c["muted"])

	# Scroll bars, on the side of whatever scrolls: a soft track, and a handle in the theme's main
	# colour, corner style and outline, thick enough to see on a phone (and to drag with a mouse).
	var handle_colour: Color = spec["buttons"]["Primary"][0]
	var thick := SCROLLBAR_THICKNESS / 2
	for type: String in ["VScrollBar", "HScrollBar"]:
		var across := "left" if type == "VScrollBar" else "top"
		var across_end := "right" if type == "VScrollBar" else "bottom"
		var along := "top" if type == "VScrollBar" else "left"
		var along_end := "bottom" if type == "VScrollBar" else "right"
		var track := shape_box(spec, Color(c["ink"], 0.1), thick, 0, c["line"])
		track.set("content_margin_" + across, thick)
		track.set("content_margin_" + across_end, thick)
		theme.set_stylebox("scroll", type, track)
		theme.set_stylebox("scroll_focus", type, track)
		for state: Array in [["grabber", handle_colour], ["grabber_highlight", handle_colour.lightened(0.15)],
				["grabber_pressed", handle_colour.darkened(0.12)]]:
			var handle := shape_box(spec, state[1], thick, mini(2, int(shape["row_border"])), c["line"])
			handle.set("content_margin_" + across, thick)
			handle.set("content_margin_" + across_end, thick)
			handle.set("content_margin_" + along, SCROLLBAR_HANDLE_MIN / 2)  # A handle, not a stub, on long pages.
			handle.set("content_margin_" + along_end, SCROLLBAR_HANDLE_MIN / 2)
			theme.set_stylebox(state[0], type, handle)

	# Switches (CheckButton, SwitchIcon): on is the theme's "yes" colour with the knob at the far end,
	# off a grey track with it at the near end. Godot's own were drawn for dark editors (on was a
	# white pill) and vanished on the light cards.
	var on_colour: Color = spec["buttons"]["Success"][0]
	for disabled: bool in [false, true]:
		var fade := 0.45 if disabled else 1.0
		var on_track := shape_box(spec, Color(on_colour, fade), 999, 2, Color(on_colour.darkened(0.3), fade))
		var off_track := shape_box(spec, Color(c["ink"], 0.16 * fade), 999, 2, Color(c["ink"], 0.4 * fade))
		var knob := shape_box(spec, Color(Color.WHITE, fade), 999, 2, Color(c["ink"], 0.5 * fade))
		var suffix := "_disabled" if disabled else ""
		theme.set_icon("checked" + suffix, "CheckButton", SwitchIcon.make(on_track, knob, true))
		theme.set_icon("unchecked" + suffix, "CheckButton", SwitchIcon.make(off_track, knob, false))
		theme.set_icon("checked" + suffix + "_mirrored", "CheckButton", SwitchIcon.make(on_track, knob, false))
		theme.set_icon("unchecked" + suffix + "_mirrored", "CheckButton", SwitchIcon.make(off_track, knob, true))

	var input := shape_box(spec, c["surface"], shape["field_radius"], shape["field_border"], shape.get("field_line", c["line"]))
	input.content_margin_left = 16
	input.content_margin_right = 16
	input.content_margin_top = 10
	input.content_margin_bottom = 10
	theme.set_stylebox("normal", "LineEdit", input)
	var focused := input.duplicate() as StyleBoxFlat
	focused.border_color = c["focus"]
	focused.set_border_width_all(maxi(shape["field_border"], 2))
	theme.set_stylebox("focus", "LineEdit", focused)
	theme.set_color("font_color", "LineEdit", c["ink"])
	theme.set_color("font_placeholder_color", "LineEdit", c["muted"])
	theme.set_color("caret_color", "LineEdit", c["focus"])
	theme.set_color("selection_color", "LineEdit", Color(c["focus"], 0.3))
	# Text areas (several lines: Help & support's message) look like the one-line fields.
	theme.set_stylebox("normal", "TextEdit", input)
	theme.set_stylebox("focus", "TextEdit", focused)
	theme.set_stylebox("read_only", "TextEdit", input)
	theme.set_color("font_color", "TextEdit", c["ink"])
	theme.set_color("font_placeholder_color", "TextEdit", c["muted"])
	theme.set_color("caret_color", "TextEdit", c["focus"])
	theme.set_color("selection_color", "TextEdit", Color(c["focus"], 0.3))
	theme.set_color("background_color", "TextEdit", Color(0, 0, 0, 0))

	# Tooltips: a dark card with light text (Label's ink colour would vanish on them).
	var tip := shape_box(spec, c["ink"], shape["tip_radius"], 3, c["paper"])
	tip.content_margin_left = 14
	tip.content_margin_right = 14
	tip.content_margin_top = 8
	tip.content_margin_bottom = 8
	tip.shadow_color = Color(c["outline"], 0.35)
	tip.shadow_size = 4
	theme.set_stylebox("panel", "TooltipPanel", tip)
	theme.set_color("font_color", "TooltipLabel", c["paper"])
	theme.set_color("font_shadow_color", "TooltipLabel", Color(0, 0, 0, 0))
	theme.set_font_size("font_size", "TooltipLabel", 18 + text_boost_for(18))
	return theme


## A button face in the theme's style:
## - candy / chamfer / pixel: a thick bottom lip (pixel also a right one) that thins when pressed;
## - flat / skew / ink: no lip; pressed, the face drops a little (skew glows, ink casts a printed
##   shadow that the face presses into).
## The text is centred on the visible face above the lip, a pixel high (centred by the numbers
## looks low), corrected per font (fonts' capitals sit high or low in their line box; measured by
## tests/UiThemeShots).
static func _button_box(spec: Dictionary, bg: Color, state: String, font_size := 24) -> StyleBoxFlat:
	var c: Dictionary = spec["colors"]
	var shape: Dictionary = spec["shape"]
	var style := str(shape["button"])
	var pressed := state == "pressed"
	var face := bg
	var pale := bg.get_luminance() > 0.8  # Lightening a near-white face wouldn't show; shade it.
	match state:
		"hover":
			face = bg.darkened(0.05) if pale else bg.lightened(0.12)
		"pressed":
			face = bg.darkened(0.1 if pale else 0.06)
		"disabled":
			face = bg.lerp(c.get("disabled", c["silver"].lerp(c["paper"], 0.35)), 0.7)
	var border: int = shape["button_border"]
	var s := shape_box(spec, face, shape["button_radius"], border, shape.get("button_line", c["line"]))
	var lip: int = shape["lip"]
	var drop := 0.0  # How far the face moves down when pressed.
	if style in ["candy", "chamfer", "pixel"] and lip > border:
		s.border_width_bottom = border if pressed else lip
		drop = (lip - border) / 2.0 if pressed else 0.0
		if style == "pixel":
			s.border_width_right = border if pressed else border + 2
	elif pressed:
		drop = 2.0 if style == "ink" else 1.0
		s.expand_margin_top = -drop  # Draw the whole face a little lower.
		s.expand_margin_bottom = drop
	if style == "skew":
		s.skew = Vector2(shape.get("skew", 0.18), 0.0)
		s.expand_margin_left = -5.0  # Keep the slanted corners inside the button (scroll boxes clip).
		s.expand_margin_right = -5.0
		s.shadow_color = Color(bg, 0.6 if state == "hover" else 0.45)
		s.shadow_size = 4 if pressed else 10
	if shape.get("button_glow", false) and state != "disabled":  # A soft glow in the button's own colour.
		s.shadow_color = Color(bg, 0.55 if state == "hover" else 0.4)
		s.shadow_size = 3 if pressed else 8
	var button_shadow: Array = shape.get("button_shadow", [])
	if not button_shadow.is_empty() and state != "disabled":
		s.shadow_color = Color(c["outline"], button_shadow[0])
		s.shadow_offset = button_shadow[1] * (0.4 if pressed else 1.0)
		s.shadow_size = button_shadow[2]
	# Up 1 px, plus the font's own correction (capitals that sit low in their line box), scaled.
	var nudge := 1.0 + float(_display_spec(spec).get("nudge", 0.0)) * font_size / 24.0
	var pad := 7.0
	var bottom_rest := float(lip if style in ["candy", "chamfer", "pixel"] and lip > border else border)
	s.content_margin_left = 22
	s.content_margin_right = 22 + (2.0 if style == "pixel" else 0.0)
	s.content_margin_top = roundf(pad + border - nudge + drop)
	s.content_margin_bottom = roundf(pad + bottom_rest + nudge - drop)
	if style == "pixel" and pressed:
		s.content_margin_left += 1
		s.content_margin_right -= 1
	return s


static func _candy(bg: Color, pressed: bool) -> StyleBoxFlat:
	return _button_box(_spec, bg, "pressed" if pressed else "normal", roundi(24 * display_scale()))


static func _box(bg: Color, radius: int, border: int, border_color: Color) -> StyleBoxFlat:
	return shape_box(_spec, bg, radius, border, border_color)


## A flat box in a theme's corner style (UiThemes.get_spec(id)): round, chamfered (cut corners),
## hand-cut (uneven corners) or pixel-square without antialiasing.
static func shape_box(spec: Dictionary, bg: Color, radius: int, border: int, border_color: Color) -> StyleBoxFlat:
	var shape: Dictionary = spec["shape"]
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.anti_aliasing = true
	if shape.get("pixel", false):
		s.set_corner_radius_all(0)
		s.anti_aliasing = false
	elif radius < 999:
		var chamfer: Variant = shape.get("chamfer", false)
		if chamfer:
			s.corner_detail = 1
			if chamfer is String and chamfer == "diagonal":
				s.corner_radius_top_right = 0
				s.corner_radius_bottom_left = 0
		elif shape.get("hand_cut", false) or str(shape["button"]) == "ink":
			s.corner_radius_top_left = roundi(radius * 0.6)
			s.corner_radius_top_right = roundi(radius * 1.4)
			s.corner_radius_bottom_right = roundi(radius * 0.8)
			s.corner_radius_bottom_left = roundi(radius * 1.6)
	return s


static func _display_spec(spec: Dictionary) -> Dictionary:
	return spec["fonts"].get("display", spec["fonts"]["heading"])


## A theme font: "heading", "display" or "body". Theme fonts fall back to Fredoka for symbols
## they lack.
static func _font(spec: Dictionary, role: String) -> Font:
	var f: Dictionary = _display_spec(spec) if role == "display" else spec["fonts"][role]
	var path := str(f["path"])
	var weight := int(f.get("wght", 0))
	var spacing: Array = f.get("spacing", [0, 0])
	if path == "res://assets/fonts/Fredoka.ttf":
		return EmojiPicker.with_emoji(CosmeticLibrary.display_font(weight if weight > 0 else 650))
	var key := "%s|%d|%d|%d" % [path, weight, spacing[0], spacing[1]]
	if _fonts.has(key):
		return _fonts[key]
	var base: Font = load(path)
	var font: Font = base
	if path != "res://assets/fonts/LilitaOne-Regular.ttf":
		var variation := FontVariation.new()
		variation.base_font = base
		if weight > 0:
			variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		variation.spacing_top = spacing[0]
		variation.spacing_bottom = spacing[1]
		variation.fallbacks = [EmojiPicker.with_emoji(CosmeticLibrary.display_font()), EmojiPicker.color_font()]
		font = variation
	else:
		font = EmojiPicker.with_emoji(base)  # Every interface font can draw emoji (text fields, chat).
	_fonts[key] = font
	return font
