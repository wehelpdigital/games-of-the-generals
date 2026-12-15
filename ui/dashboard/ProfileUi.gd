class_name ProfileUi
extends RefCounted
## Shared pieces for the profile screens (dashboard, profile, ranks, leaderboards, guilds):
## coloured candy buttons, play buttons with a subtitle, icon tiles, player rows, notes, and the
## phone frame that keeps text readable in portrait.

## Portrait phones lay screens out at this width, then scale them up to fill the screen.
const PHONE_WIDTH := 600.0
## Below this width (UI pixels) rows drop secondary columns and pages trim their padding.
const NARROW := 520.0
const FACE_PAD := 7.0  ## The padding AppTheme keeps between a button face and its text.
## Pixels kept between a play button's title letters (outlines and all) and the line's under it.
## Below zero: the glyph boxes carry a pixel of padding all round, so -1.5 lets the outlines meet.
const TUCK_CLEAR := -1.5
const TUCK_MOST := -12  ## The furthest that line tucks into the title's line box.

## Set by fit(): true on phone-width screens, so row builders can keep to the essentials.
static var narrow := false


## Covers the viewport with `frame`. In portrait the frame is PHONE_WIDTH wide and scaled up, so
## a 390 px phone shows text at a readable size. Returns true in portrait.
static func fit(frame: Control, view: Vector2, design_width := PHONE_WIDTH) -> bool:
	var portrait := view.y > view.x
	var k := maxf(1.0, view.x / design_width) if portrait else 1.0
	frame.set_anchors_preset(Control.PRESET_TOP_LEFT)
	frame.position = Vector2.ZERO
	frame.scale = Vector2(k, k)
	frame.size = view / k
	narrow = frame.size.x < NARROW
	return portrait


## A scaled frame holding a centred card, shown as a UIRoot overlay (dialogs, sheets). The frame
## keeps fitting the screen while it's up: a phone browser's toolbars come and go (the screen gets
## shorter or taller) and phones turn.
static func overlay(ui: UIRoot, card: Control, max_width := 480.0, backdrop: Control = null) -> void:
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var viewport := ui.get_viewport()
	fit(frame, SafeArea.size(ui))
	var refit := func() -> void: fit(frame, SafeArea.size(ui))
	viewport.size_changed.connect(refit)
	frame.tree_exiting.connect(func() -> void: viewport.size_changed.disconnect(refit))
	if backdrop:
		frame.add_child(backdrop)
	frame.add_child(AppTheme.centered(card, max_width))
	ui.show_overlay(frame)
	AppTheme.pop_in(card)


## A candy button in any colour (AppTheme only has the named kinds).
static func colored_button(text: String, bg: Color, fg := Color.WHITE, action := Callable(), height := 52.0) -> Button:
	var b := AppTheme.button(text, "Primary", action, height)
	paint_button(b, bg)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, fg)
	if fg != Color.WHITE:
		b.add_theme_constant_override("outline_size", 0)
	return b


## The interface theme's button face in any colour (a candy lip, flat, chamfered... per theme).
static func candy(bg: Color, pressed: bool) -> StyleBoxFlat:
	return AppTheme.button_style(bg, "pressed" if pressed else "normal")


## Colours a button in the theme's button shape, for every state.
static func paint_button(b: Button, bg: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, AppTheme.button_style(bg, state))


## Narrower side padding on a button coloured with paint_button() (tight rows, wide theme fonts).
static func slim_sides(b: Button, px := 12) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		# Before the button is in the tree it can't see the game's theme yet (it would get Godot's
		# grey default), so theme-styled buttons read their variation's style straight from it.
		var themed := b.is_inside_tree() or b.has_theme_stylebox_override(state)
		var source := b.get_theme_stylebox(state) if themed else AppTheme.get_theme().get_stylebox(state, b.theme_type_variation)
		var style := source.duplicate() as StyleBox
		style.content_margin_left = px
		style.content_margin_right = px
		b.add_theme_stylebox_override(state, style)


## Lays `content` over a button's face: inside its border and above its bottom lip, as the theme
## places text, and `lift` px higher because icon-and-caption stacks look low when centred by
## the numbers. Call it after the button has its styles. The button grows taller when the content
## needs it (a theme font with taller lines), so the content never runs onto the lip or past it.
static func on_face(b: Button, content: Control, left := 0.0, right := 0.0, lift := 2.0) -> void:
	var s := b.get_theme_stylebox("normal")
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = left
	content.offset_right = -right
	content.offset_top = s.content_margin_top - FACE_PAD - lift
	content.offset_bottom = -(s.content_margin_bottom - FACE_PAD) - lift
	if not content.has_meta("on_face"):
		content.set_meta("on_face", true)
		var hold := _hold_face.bind(b, content)
		content.tree_entered.connect(hold, CONNECT_DEFERRED)  # Its labels measure once in the tree.
		content.minimum_size_changed.connect(hold, CONNECT_DEFERRED)
		b.minimum_size_changed.connect(hold, CONNECT_DEFERRED)
	_hold_face.call_deferred(b, content)  # New insets (a restyled face).


## Makes the button at least as tall as its face content plus the face's insets, keeping any
## height its screen gives it (which may change later) as the least.
static func _hold_face(b: Button, content: Control) -> void:
	if not is_instance_valid(b) or not is_instance_valid(content) or content.get_parent() != b:
		return
	if not is_equal_approx(b.custom_minimum_size.y, float(b.get_meta("face_grown", -1.0))):
		b.set_meta("face_base", b.custom_minimum_size.y)  # Set by its screen.
	var need := content.get_combined_minimum_size().y + content.offset_top - content.offset_bottom
	var height := maxf(float(b.get_meta("face_base", 0.0)), ceilf(need))
	b.set_meta("face_grown", height)
	if not is_equal_approx(b.custom_minimum_size.y, height):
		b.custom_minimum_size.y = height


## A panel box in the theme's corner style (round, chamfered, hand-cut or pixel).
static func box(bg: Color, radius: int, border: int, border_color := AppTheme.INK) -> StyleBoxFlat:
	return AppTheme._box(bg, radius, border, border_color)


## A big play button: a chunky title with a smaller line under it.
static func play_button(title: String, subtitle: String, bg: Color, action: Callable, height := 76.0, icon := "") -> Button:
	var b := colored_button("", bg, Color.WHITE, action, height)
	var row := AppTheme.hbox(12)
	on_face(b, row, 18, 14, 0.0)  # Title and subtitle centred on the face (the lift reads high here).
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var compact := height < 70.0
	if icon != "":
		var glyph := TileIcon.new(icon, Vector2.ONE * height * (0.42 if compact else 0.5))
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(glyph)
	var text := AppTheme.vbox(0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := AppTheme.label(title, "", 21 if compact else 28, Color.WHITE)
	AppTheme.fit_label(head, 15)  # Wide theme fonts shrink a little rather than lose letters.
	head.add_theme_font_override("font", AppTheme.heading_font())
	head.add_theme_color_override("font_outline_color", AppTheme.INK)
	head.add_theme_constant_override("outline_size", 7)
	text.add_child(head)
	if subtitle != "":
		var sub := AppTheme.label(subtitle, "", 15, Color(1, 1, 1, 0.95))  # 15: 9 px on the smallest phones.
		# A drop shadow, not an outline: one round its letters' tops would keep it further from
		# the title (_tuck).
		sub.add_theme_constant_override("outline_size", 0)
		sub.add_theme_color_override("font_shadow_color", Color(AppTheme.INK, 0.7))
		sub.add_theme_constant_override("shadow_offset_x", 0)
		sub.add_theme_constant_override("shadow_offset_y", 2)
		sub.add_theme_constant_override("shadow_outline_size", 2)
		AppTheme.fit_label(sub, 11)
		text.add_child(sub)
		var tuck := _tuck.bind(text, head, sub)
		for l: Label in [head, sub]:  # Once measured, and again when fitting shrinks a font.
			l.resized.connect(tuck, CONNECT_DEFERRED)
	row.add_child(text)
	b.add_child(row)
	return b


## Tucks a play button's subtitle up under its title as far as their letters allow. The title
## font's empty room under its letters and the line's above its own would leave a gap as tall as
## the letters; a tail (the Q of Quick, the y of Play) keeps clear of the letters under it, and
## where there's none the line comes closer.
static func _tuck(text: VBoxContainer, head: Label, sub: Label) -> void:
	if not is_instance_valid(text) or not head.is_inside_tree():
		return
	var need := float(TUCK_MOST)
	var head_height := head.get_combined_minimum_size().y
	var over := _letters(head)
	var under := _letters(sub)
	if over.is_empty() or under.is_empty():
		return  # Nothing measured: left as it is.
	for above: Rect2 in over:
		for below: Rect2 in under:
			if above.position.x < below.end.x and below.position.x < above.end.x:  # In the same columns.
				need = maxf(need, above.end.y + TUCK_CLEAR - below.position.y - head_height)
	var separation := clampi(ceili(need), TUCK_MOST, 2)
	if text.get_theme_constant("separation") != separation:
		text.add_theme_constant_override("separation", separation)


## Where a one-line label's letters are drawn, outlines included, from its top left (left aligned).
static func _letters(l: Label) -> Array[Rect2]:
	var size := l.get_theme_font_size("font_size")
	var line := TextLine.new()
	line.add_string(l.text, l.get_theme_font("font"), size)
	var ts := TextServerManager.get_primary_interface()
	var origin := Vector2(0.0, l.get_theme_stylebox("normal").get_margin(SIDE_TOP) + line.get_line_ascent())
	var grow := l.get_theme_constant("outline_size") / 2.0
	var found: Array[Rect2] = []
	var pen := 0.0
	for g: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
		var font_rid: RID = g.get("font_rid", RID())
		var index := int(g.get("index", 0))
		if font_rid.is_valid() and index != 0:
			var at := Vector2i(int(g.get("font_size", size)), 0)
			var glyph := ts.font_get_glyph_size(font_rid, at, index)
			if glyph.x > 0.0 and glyph.y > 0.0:
				var corner := origin + Vector2(pen, 0.0) + (g.get("offset", Vector2.ZERO) as Vector2) + ts.font_get_glyph_offset(font_rid, at, index)
				found.append(Rect2(corner, glyph).grow(grow))
		pen += float(g.get("advance", 0.0)) * int(g.get("repeat", 1))
	return found


## Square-ish shortcut tile: an icon over a short name.
static func tile(title: String, icon: String, bg: Color, action: Callable) -> Button:
	var b := colored_button("", bg, Color.WHITE, action, 92)
	b.custom_minimum_size.x = 96
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := AppTheme.vbox(2)
	on_face(b, column)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var glyph := TileIcon.new(icon, Vector2(38, 38))
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(glyph)
	var name_label := AppTheme.label(title, "", 15, Color.WHITE)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	AppTheme.fit_label(name_label, 11)
	name_label.add_theme_color_override("font_outline_color", AppTheme.INK)
	name_label.add_theme_constant_override("outline_size", 5)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	b.add_child(column)
	return b


## A home card (MissionsPanel, SharePanel, BootCampCard...) in a dialog: a fresh copy, set up for
## `owner` (its setup(dashboard: Screen)), in the home's `colors` when it takes them, with the X at
## the end of its own title row. A card's own "hide this" x makes way for it.
static func card_dialog(ui: UIRoot, script: Script, owner: Screen, width: float, colors := {}) -> Control:
	var card: Control = script.new()
	if card.has_method("setup"):
		card.call("setup", owner)
	if not colors.is_empty() and card.has_method("set_colors"):
		card.call("set_colors", colors)
	var dismiss: Variant = card.get("_close")
	if dismiss is Button:
		(dismiss as Button).visible = false
	var row := _title_row(card)
	var x := close_x(ui.close_dialog, 40)
	if row:
		row.add_child(x)
		row.move_child(x, row.get_child_count() - 1)
	else:
		var sheet := AppTheme.vbox(6)
		var top := AppTheme.hbox(0)
		top.add_child(AppTheme.spacer())
		top.add_child(x)
		sheet.add_child(top)
		sheet.add_child(card)
		overlay(ui, sheet, width)
		return card
	overlay(ui, card, width)
	return card


## A card's title row: its first HBoxContainer, a few levels down at most.
static func _title_row(node: Node, depth := 0) -> HBoxContainer:
	for child: Node in node.get_children():
		if child is HBoxContainer:
			return child
	if depth >= 2:
		return null
	for child: Node in node.get_children():
		var found := _title_row(child, depth + 1)
		if found:
			return found
	return null


## The X that closes a dialog or a page, for the top-right corner of its title row: a square in
## the paper colour with the theme's X. Android's back button presses it (meta "back_button").
static func close_x(action: Callable, height := 44.0) -> Button:
	var b := colored_button("", AppTheme.PAPER, AppTheme.INK, action, height)
	b.tooltip_text = "Close"
	b.set_meta("back_button", true)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var normal := b.get_theme_stylebox("normal") as StyleBoxFlat
	var lip := maxf(0.0, float(normal.border_width_bottom - normal.border_width_top)) if normal else 0.0
	var width := height - lip
	for state: String in ["normal", "hover", "pressed", "disabled"]:  # A square face: no room kept for words.
		var style := b.get_theme_stylebox(state).duplicate() as StyleBox
		style.content_margin_left = 0.0
		style.content_margin_right = 0.0
		b.add_theme_stylebox_override(state, style)
	b.custom_minimum_size = Vector2(width, height)
	var icon_size := roundf(width * 0.46)
	var icon := TileIcon.new("close", Vector2(icon_size, icon_size))
	b.add_child(icon)
	on_face(b, icon, (width - icon_size) / 2.0, (width - icon_size) / 2.0, 0.0)
	return b


## Small inline button for rows and headers.
static func small_button(text: String, kind: String, action: Callable, height := 40.0) -> Button:
	var b := AppTheme.button(text, kind, action, height)
	b.add_theme_font_size_override("font_size", 17)
	return b


static func heading(text: String, size := 30) -> Label:
	return AppTheme.label(text, "HeadingLabel", size)


## Small caps label above a section ("NEXT RANK", "HOMETOWN").
static func eyebrow(text: String, color := AppTheme.MUTED) -> Label:
	# Small bold caps on a card: bright accents are darkened until they read (WCAG AA on paper).
	for i in 8:
		if UiThemes.contrast(color, AppTheme.PAPER) >= 4.5:
			break
		color = color.darkened(0.12)
	var l := AppTheme.label(Lang.t(text).to_upper(), "", 14, color)
	l.add_theme_font_override("font", AppTheme.heading_font())
	return l


## Muted, wrapped, centred text for empty, loading and error states.
static func note(text: String, size := 18) -> Label:
	var l := AppTheme.label(text, "MutedLabel", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 120
	return l


static func wrap(text: String, size := 18, color := Color(0, 0, 0, 0)) -> Label:
	var l := AppTheme.label(text, "", size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 80
	return l


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## Rank position chip: gold, silver and bronze for the podium.
static func position_chip(rank: int) -> Control:
	var colors := [AppTheme.GOLD, AppTheme.SILVER, AppTheme.BRONZE]
	var chip: PanelContainer
	if rank >= 1 and rank <= 3:
		chip = AppTheme.pill(str(rank), colors[rank - 1], AppTheme.INK, 17)
	else:
		chip = AppTheme.pill(str(rank) if rank > 0 else "-", Color(AppTheme.INK, 0.08), AppTheme.INK, 17)
		chip.add_theme_stylebox_override("panel", _plain_chip())
	chip.custom_minimum_size = Vector2(40 if narrow else 50, 0)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return chip


static func _plain_chip() -> StyleBoxFlat:
	var s := box(Color(AppTheme.INK, 0.06), 999, 0)
	s.set_content_margin_all(6)
	return s


## A player line for leaderboards and member lists: position, photo, rank insignia, name with a
## sub line, then stat cells [[text, min_width, caption], ...]. `extra` goes at the end (buttons).
static func player_row(entry: Dictionary, position: int, sub: String, stats: Array, me := false, extra: Control = null) -> PanelContainer:
	var row := AppTheme.card("Row")
	if me:
		row.add_theme_stylebox_override("panel", highlight_style())
	else:
		opens_player_card(row, entry)
	var line := AppTheme.hbox(7 if narrow else 10)
	row.add_child(line)
	if position >= 0:
		line.add_child(position_chip(position))
	var avatar := AvatarView.new(36 if narrow else 44)
	avatar.set_user(entry)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(avatar)
	var names := AppTheme.vbox(0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	var title_row := AppTheme.hbox(6)
	if entry.get("rank_tier") != null and not narrow:  # Phones: the rank is in the line below.
		var insignia := RankInsignia.new(entry["rank_tier"], 22)
		insignia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		title_row.add_child(insignia)
	var name_label := AppTheme.label(str(entry.get("username", entry.get("name", "?"))), "", 17 if narrow else 20)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # "LakanDiwa..." not "LakanDiw".
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(name_label)
	if entry.get("title") != null and str(entry["title"]) != "":
		var worn := AppTheme.label(str(entry["title"]), "MutedLabel", 14)
		worn.add_theme_color_override("font_color", AppTheme.PURPLE)
		title_row.add_child(worn)
	names.add_child(title_row)
	if sub != "":
		var sub_label := AppTheme.label(sub, "MutedLabel", 14 if narrow else 15)
		sub_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		names.add_child(sub_label)
	line.add_child(names)
	for stat: Array in stats.slice(0, max_stats()):
		var cell := AppTheme.vbox(0)
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.custom_minimum_size.x = stat[1] * (0.68 if narrow else 1.0)
		var value := AppTheme.label(str(stat[0]), "", 17 if narrow else 19)
		value.add_theme_font_override("font", AppTheme.heading_font())
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(value)
		if stat.size() > 2 and str(stat[2]) != "":
			var caption := AppTheme.label(str(stat[2]), "MutedLabel", 13)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(caption)
		line.add_child(cell)
	if extra:
		extra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if narrow and extra.get_combined_minimum_size().x > 90.0:
			extra.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			names.add_child(extra)  # Phones: wide extras (buttons) go under the name, not beside it.
		else:
			line.add_child(extra)
	return row


## A row that stacks into a centred column on phone-width screens (photo above the details).
static func flex(separation := 12) -> BoxContainer:
	var box := BoxContainer.new()
	box.vertical = narrow
	box.add_theme_constant_override("separation", separation)
	if narrow:
		box.alignment = BoxContainer.ALIGNMENT_CENTER
	return box


## A flex() row on a page() that also stacks when its parts don't fit side by side in the page's
## width (a long language on a tablet held upright: the page's scroll box doesn't widen or scroll
## sideways, so the row's end was cut off), and is a row again when they fit.
static func stack_when_tight(box: BoxContainer, p: Dictionary) -> void:
	var scroll: ScrollContainer = p["scroll"]
	var body: Control = p["body"]
	var queued := [false]
	var check := func() -> void:
		if queued[0]:
			return
		queued[0] = true
		(func() -> void:
			queued[0] = false
			if is_instance_valid(box) and is_instance_valid(body):
				_stack_if_tight(box, scroll, body)).call_deferred()
	scroll.resized.connect(check)
	box.minimum_size_changed.connect(check)
	box.tree_exited.connect(func() -> void:
		if is_instance_valid(scroll) and scroll.resized.is_connected(check):
			scroll.resized.disconnect(check), CONNECT_ONE_SHOT)
	check.call()


static func _stack_if_tight(box: BoxContainer, scroll: ScrollContainer, body: Control) -> void:
	if not box.is_inside_tree() or narrow:
		return  # (Phones: flex() stacks it already.)
	var need := 0.0
	var shown := 0
	for child in box.get_children():
		if child is Control and (child as Control).visible:
			need += (child as Control).get_combined_minimum_size().x
			shown += 1
	need += box.get_theme_constant("separation") * maxi(shown - 1, 0)
	# The body's width: the scroll box less its bar and the 6 px margins page() keeps inside it; then
	# less what the box's own holders (a card's padding) take around it.
	var room := scroll.size.x - scroll.get_v_scroll_bar().size.x - 12.0 - maxf(body.size.x - box.size.x, 0.0)
	var stack := need > room
	if box.vertical != stack:
		box.vertical = stack
		box.alignment = BoxContainer.ALIGNMENT_CENTER if stack else BoxContainer.ALIGNMENT_BEGIN


## How many stat columns rows show: phones keep the first two.
static func max_stats() -> int:
	return 2 if narrow else 99


static func highlight_style() -> StyleBoxFlat:
	var s := box(Color(AppTheme.YELLOW, 0.38), 18, 3)
	s.set_content_margin_all(10)
	s.content_margin_left = 14
	s.content_margin_right = 12
	return s


## Thousands separators: 12500 -> "12,500".
static func grouped(value: Variant) -> String:
	var n := int(value) if (value is int or value is float) else 0
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out


## A gap of fixed height (or width inside an HBox).
static func gap(amount: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(amount, amount)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A tab strip that wraps on narrow screens; `on_pick` receives the key. Returns the buttons by key.
static func tabs(parent: Control, entries: Array, on_pick: Callable) -> Dictionary:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	parent.add_child(flow)
	var buttons := {}
	for entry: Array in entries:
		var b := small_button(entry[1], "Ghost", on_pick.bind(entry[0]), 42)
		buttons[entry[0]] = b
		flow.add_child(b)
	return buttons


static func select_tab(buttons: Dictionary, key: String) -> void:
	for k: String in buttons:
		buttons[k].theme_type_variation = "AccentButton" if k == key else "GhostButton"


## A full-height card page, shown as a dialog over the screen it was opened from (UIRoot keeps
## that one in view under a shade): a title row with the X (close_x) over a scrolling body.
## Returns {frame, card, head, title, body, scroll}; call fit_page() from the screen's layout.
static func page(owner: Control, title: String, back: Callable, max_width := 780.0) -> Dictionary:
	owner.set_meta("modal_page", true)  # UIRoot.show_screen: over the screen below, not instead of it.
	owner.z_index = 5  # Over the screen below's raised bits (unread badges draw at z 2); dialogs are at 10.
	var shade := ColorRect.new()
	shade.color = Color(AppTheme.INK, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP  # The screen below waits.
	owner.add_child(shade)
	SafeArea.bleed(shade)
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner.add_child(frame)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	frame.add_child(margin)
	var center := AppTheme.hbox(0)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(center)
	var card := AppTheme.card()
	card.add_theme_stylebox_override("panel", _page_style())
	center.add_child(card)
	var column := AppTheme.vbox(12)
	card.add_child(column)
	var head := AppTheme.hbox(10)
	var title_label := heading(title, 34)
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	head.add_child(close_x(back, 44))
	column.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# A little room inside the scroll box, so hovered buttons can grow without being cut off at its edges.
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 6)
	AppTheme.scroll_fit(scroll, room)  # A body just a little too tall shrinks to show whole.
	var body := AppTheme.vbox(14)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_child(body)
	column.add_child(scroll)
	return {"frame": frame, "card": card, "head": head, "title": title_label, "body": body, "scroll": scroll,
		"max_width": max_width}


## Puts `button` in a page()'s title bar, before Back: a page's own action stays on screen however
## long the page (phones: no button only scrolling reaches).
static func page_action(p: Dictionary, button: Control) -> void:
	var head: HBoxContainer = p["head"]
	head.add_child(button)
	head.move_child(button, head.get_child_count() - 2)


## Re-fits a page() to the viewport. Returns true in portrait. Landscape phones (short screens) get
## a smaller title and slimmer margins, so the scrolling body keeps more of the height.
static func fit_page(p: Dictionary, view: Vector2) -> bool:
	var frame: Control = p["frame"]
	var portrait := fit(frame, view)
	var short := not portrait and (view.y < 560.0 or UiScale.is_phone())  # Landscape phones: their UI is 600 tall, their screens short.
	var card: PanelContainer = p["card"]
	var margin := 6 if narrow else (8 if short else 14)
	var holder: MarginContainer = frame.get_child(0)
	for side in ["left", "right", "top", "bottom"]:
		holder.add_theme_constant_override("margin_" + side, margin)
	var style := card.get_theme_stylebox("panel") as StyleBoxFlat
	style.set_content_margin_all(12 if narrow or short else 20)
	(p["title"] as Label).add_theme_font_size_override("font_size", roundi((26 if short else 34) * AppTheme.display_scale()))
	(card.get_child(0) as VBoxContainer).add_theme_constant_override("separation", 8 if short else 12)
	# Whole pixels, with a little to spare: a fraction (or an exact fit) can round the page wider
	# than the screen.
	card.custom_minimum_size.x = floorf(minf(float(p["max_width"]), frame.size.x - margin * 2.0 - 4.0))
	return portrait


static func _page_style() -> StyleBoxFlat:
	var s := box(AppTheme.PAPER, 28, 4)
	s.set_content_margin_all(20)
	s.shadow_color = Color(AppTheme.INK, 0.35)
	s.shadow_offset = Vector2(0, 8)
	s.shadow_size = 2
	return s


## Tapping `control` opens the player's card (profile, add friend, invite, block, report). Taps
## only (TouchScroll.on_tap): a drag still scrolls the list the control sits in, and the buttons
## in a row keep their own taps.
static func opens_player_card(control: Control, user: Dictionary, from_match := 0) -> void:
	if int(user.get("id", 0)) <= 0:
		return
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	TouchScroll.on_tap(control, func() -> void: PlayerCardSheet.open(UIRoot.current, user, from_match))


## A labelled stat tile: big number over a caption.
static func stat_tile(value: String, caption: String, color := AppTheme.INK, coin := false, size := 30) -> PanelContainer:
	var tile_panel := AppTheme.card("Row")
	tile_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := AppTheme.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var number := AppTheme.label(value, "", size, color)
	number.add_theme_font_override("font", AppTheme.heading_font())
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if coin:  # Credits: the coin before the number.
		var row := AppTheme.hbox(6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var icon := CoinIcon.new(size)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		row.add_child(number)
		column.add_child(row)
	else:
		column.add_child(number)
	var label := AppTheme.label(caption, "MutedLabel", 15)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	tile_panel.add_child(column)
	return tile_panel


## Round guild logo (falls back to the tag's letters).
static func guild_logo(guild: Dictionary, diameter := 56.0) -> AvatarView:
	var logo := AvatarView.new(diameter)
	var url: Variant = guild.get("logo_url")
	logo.ring_color = AppTheme.MINT
	logo.set_avatar(str(url) if url != null else "", str(guild.get("tag", guild.get("name", "?"))))
	return logo
