extends RefCounted
## Finds text that doesn't fit or collides, for the interface theme sweep (tests/ThemeSweepShots):
## every visible Label's and Button's text is laid out as the control lays it out (theme font and
## size, wrapping, alignment, line spacing) and measured to the ink of its glyphs (script faces'
## swashes and descenders, outlines), then reported as
## - CUT: text a clipping label or button cuts off (clip_text: letters cut mid-way) or lines it
##   hides; TRIM: text an ellipsis shortens (fine for names, not for a short word or a title);
## - CLIPPED: ink cut off by a clipping ancestor (a panel that clips, a scroll box across the axis
##   it doesn't scroll) or by the edge of the screen; also buttons pushed off the screen;
## - OVERLAP: two texts, or a text and an icon, drawn over each other (two texts: letters of one on
##   letters of the other, so a tail hanging over a gap in the line below is fine); ON BOX: text running onto a
##   panel, button or field it isn't part of (a pill, a neighbour's face, a clock).
## On a phone (UiScale.kind "phone") also: SMALL: text under MIN_PHONE_TEXT CSS pixels; TAP: a button
## shorter than MIN_PHONE_TAP CSS pixels (hard to hit with a thumb); FOLD: a button that takes
## scrolling to reach (past the visible part of a scroll box, or off the screen) when it isn't one
## of a list's or grid's items (lists scroll; their actions shouldn't).
## Only what's on top counts: anything drawn before the last full-screen shade or backdrop (a
## dialog's dim layer) is ignored, and so is anything an opaque panel drawn later covers (or a face
## drawn in code that says it's opaque, with the meta "opaque_face": PowerupCard's, in a cascade).
##   var problems: Array[String] = TextAudit.check(get_tree().root)

const TOLERANCE := 2.0  ## Pixels of ink allowed past a rect (glyph textures carry a pixel of padding).
const MIN_OVERLAP := 2.5  ## Two rects overlap when they share more than this both ways.
const ICON_MAX := 120.0  ## Pictures bigger than this are backgrounds or art, not icons.
const FADED := 0.6  ## Things drawn fainter than this (locked tiles, fading toasts) aren't checked for overlaps.
const MIN_PHONE_TEXT := 9.0  ## CSS px: the smallest text a phone shows (mobile games' captions).
const MIN_PHONE_TAP := 28.0  ## CSS px: the shortest button a thumb hits reliably.


static func check(root: Node) -> Array[String]:
	var view := Rect2(Vector2.ZERO, SafeArea.size(root))  # The safe area, in the UI layer's coordinates.
	var nodes: Array[Control] = []
	_collect(root, nodes)
	# Draw order: canvas layer, z index, then tree order.
	var keys := {}
	for i in nodes.size():
		keys[nodes[i]] = _draw_key(nodes[i], i)
	var floor_key: Array = []  # The last full-screen shade or backdrop: what's drawn before it is hidden.
	var covers: Array[Control] = []
	for c in nodes:
		if c.get_meta("opaque_face", false) and _alpha(c) >= 0.85:
			covers.append(c)  # A card drawn in code: what it lies over is hidden.
			continue
		var fill := _fill_alpha(c)
		if fill <= 0.0:
			continue
		var r := c.get_global_rect()
		if fill >= 0.25 and r.intersection(view).get_area() >= view.get_area() * 0.9:
			if floor_key.is_empty() or _before(floor_key, keys[c]):
				floor_key = keys[c]
		elif fill >= 0.85 and not c is TextureRect and r.get_area() >= view.get_area() * 0.15:
			covers.append(c)  # A sheet or card over a page (not badges: those overlapping text is a problem).
	var items: Array[Dictionary] = []
	var boxes: Array[Dictionary] = []
	var problems: Array[String] = []
	for c in nodes:
		if not floor_key.is_empty() and _before(keys[c], floor_key):
			continue
		if UiScale.kind == "phone" and c is BaseButton:
			_fold(c, view, covers, keys, problems)
		var item := {}
		if c is Label or c is Button:
			item = _text_item(c, problems)
		elif _is_icon(c):
			var r := c.get_global_rect()
			item = {"control": c, "ink": r, "text": "", "icon": true}
		if _is_box(c, view):
			var visible_box := _visible_part(c, c.get_global_rect(), view, [], "")
			if visible_box.get_area() > 0.0 and _alpha(c) >= FADED:
				boxes.append({"control": c, "visible": visible_box})
		if item.is_empty():
			continue
		var visible := _visible_part(c, item["ink"], view, problems, item["text"])
		if visible.get_area() <= 0.0:
			continue
		if _covered(c, visible, covers, keys) or _alpha(c) < FADED:
			continue
		item["visible"] = visible
		items.append(item)
		if UiScale.kind == "phone" and not item.get("icon", false):
			_phone_sizes(c, item["text"], problems)
	for a: Dictionary in items:
		if a.get("icon", false):
			continue
		var ca: Control = a["control"]
		for b: Dictionary in boxes:
			var cb: Control = b["control"]
			if cb == ca or cb.is_ancestor_of(ca) or cb.get_parent() is Button and cb.get_parent().is_ancestor_of(ca):
				continue  # Its own background, or a tag laid on the same button's face (Get in shop).
			var both := (a["visible"] as Rect2).intersection(b["visible"])
			if both.size.x > MIN_OVERLAP and both.size.y > MIN_OVERLAP:
				problems.append("ON BOX %s runs onto %s %s (%dx%d px) at %d,%d  [%s | %s]" % [_name(a), cb.get_class(),
					_box_text(cb), both.size.x, both.size.y, both.position.x, both.position.y, _path(ca), _path(cb)])
	for i in items.size():
		for j in range(i + 1, items.size()):
			var a: Dictionary = items[i]
			var b: Dictionary = items[j]
			if a.get("icon", false) and b.get("icon", false):
				continue
			var ca: Control = a["control"]
			var cb: Control = b["control"]
			if a.get("icon", false) and ca.is_ancestor_of(cb) or b.get("icon", false) and cb.is_ancestor_of(ca):
				continue  # Text on a picture.
			if not a.get("icon", false) and not b.get("icon", false) and (ca.is_ancestor_of(cb) or cb.is_ancestor_of(ca)):
				continue
			var both := (a["visible"] as Rect2).intersection(b["visible"])
			if both.size.x <= MIN_OVERLAP or both.size.y <= MIN_OVERLAP:
				continue
			if a["text"] == b["text"] and (a["ink"] as Rect2).get_center().distance_to((b["ink"] as Rect2).get_center()) < 6.0:
				continue  # A drop shadow or outline made of a second copy.
			if not _letters_meet(a, b):
				continue  # Only their outlines' boxes overlap: a "y" over a gap in the line below.
			problems.append("OVERLAP %s with %s (%dx%d px) at %d,%d  [%s | %s]" % [_name(a), _name(b), both.size.x, both.size.y,
				both.position.x, both.position.y, _path(ca), _path(cb)])
	if Lang.current == "zz":
		_english(nodes, floor_key, keys, problems)
	return problems


## ENGLISH (only with --lang=zz, the pseudo-language that doubles every third letter of the lines it
## knows): three or more plain English words in a row on a control, so a sentence that missed
## translation (built from parts, or never extracted). Controls that show players' own words
## (auto-translate off: names, chat) are skipped; capitalised words (names) don't count.
static func _english(nodes: Array[Control], floor_key: Array, keys: Dictionary, problems: Array[String]) -> void:
	var word := RegEx.create_from_string("[A-Za-z']+")
	for c in nodes:
		if not floor_key.is_empty() and _before(keys[c], floor_key) or not c.can_auto_translate():
			continue
		var shown := ""
		if c is Label or c is Button:
			shown = c.atr(c.get("text"))
		elif c is RichTextLabel:
			shown = (c as RichTextLabel).get_parsed_text()
		var run := 0
		for m: RegExMatch in word.search_all(shown):
			var w := m.get_string()
			var plain := w.length() >= 3 and w == w.to_lower() and w[1] != w[2]
			run = run + 1 if plain else 0
			if run >= 3:
				problems.append("ENGLISH %s \"%s\"  [%s]" % [c.get_class(), shown.replace("\n", " ").left(60), _path(c)])
				break


## FOLD: an action button only scrolling reaches. Items of a list or grid (a tile in a grid or flow,
## anything inside a row that's repeated four or more times) may scroll: that's what lists are for;
## so may whatever a screen marks a "feed" (a catalogue, a list's "Show older").
static func _fold(c: Control, view: Rect2, covers: Array[Control], keys: Dictionary, problems: Array[String]) -> void:
	var b := c as BaseButton
	if b.disabled or c.mouse_filter == Control.MOUSE_FILTER_IGNORE or _alpha(c) < FADED:
		return
	var r := c.get_global_rect()
	if r.size.x <= 1.0 or r.size.y <= 1.0:
		return
	var room := view
	var child: Node = c
	var node := c.get_parent()
	if c.get_meta("feed", false):
		return
	while node is Control:
		if node is GridContainer or node is FlowContainer or _repeated(child) or node.get_meta("feed", false):
			return
		if node is ScrollContainer:
			room = room.intersection((node as Control).get_global_rect())
		child = node
		node = node.get_parent()
	if room.grow(1.0).encloses(r):
		return
	var shown := r.intersection(view)
	if _covered(c, shown if shown.has_area() else r, covers, keys):
		return
	var text := (c as Button).text if c is Button else ""
	problems.append("FOLD %s \"%s\" takes scrolling to reach (at %d,%d to %d,%d; the room shown ends at %d,%d)  [%s]" % [
		c.get_class(), (text if text != "" else c.tooltip_text).left(24), r.position.x, r.position.y, r.end.x, r.end.y,
		room.end.x, room.end.y, _path(c)])


## Whether `child` is one of four or more alike in its parent (list rows, tabs, entries).
static func _repeated(child: Node) -> bool:
	var parent := child.get_parent()
	if parent == null or parent is Window:
		return false
	var alike := 0
	for other: Node in parent.get_children():
		if other is CanvasItem and other.get_class() == child.get_class() and other.get_script() == child.get_script() 				and (other as CanvasItem).visible:
			alike += 1
	return alike >= 4


## SMALL and TAP, in CSS pixels (the tests' phone windows are CSS pixels; a device's are divided by
## its density).
static func _phone_sizes(c: Control, text: String, problems: Array[String]) -> void:
	var window := c.get_window()
	var css_per_pixel := UiScale.css_viewport(window).y / maxf(float(window.size.y), 1.0)
	var scale := c.get_global_transform_with_canvas().get_scale().y * css_per_pixel
	var size := c.get_theme_font_size("font_size") * scale
	if text.strip_edges() != "" and not c.get_meta("swatch", false) and size < MIN_PHONE_TEXT:
		problems.append("SMALL %s \"%s\" is %.1f px on a phone  [%s]" % [c.get_class(), text.left(28), size, _path(c)])
	if c is BaseButton and not (c as BaseButton).disabled and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		var tall := c.size.y * scale
		if tall < MIN_PHONE_TAP:
			problems.append("TAP Button \"%s\" is %.0f px tall on a phone  [%s]" % [text.left(28), tall, _path(c)])


# --- Text layout --------------------------------------------------------------------------------

## The text's advance box and ink box in global coordinates, with CUT problems noted.
static func _text_item(c: Control, problems: Array[String]) -> Dictionary:
	var text := ""
	var font: Font
	var font_size := 0
	var outline := 0
	var spacing := 0
	var style: StyleBox
	var wrap := TextServer.AUTOWRAP_OFF
	var clip := false
	var trim := TextServer.OVERRUN_NO_TRIMMING
	var h_align := HORIZONTAL_ALIGNMENT_LEFT
	var v_align := VERTICAL_ALIGNMENT_TOP
	var icon_room := 0.0
	if c is Label:
		var l := c as Label
		text = l.atr(l.text).to_upper() if l.uppercase else l.atr(l.text)  # As it shows (translated).
		font = l.get_theme_font("font")
		font_size = l.get_theme_font_size("font_size")
		outline = l.get_theme_constant("outline_size")
		spacing = l.get_theme_constant("line_spacing")
		if l.label_settings:
			font = l.label_settings.font if l.label_settings.font else font
			font_size = l.label_settings.font_size
			outline = l.label_settings.outline_size
			spacing = int(l.label_settings.line_spacing)
		style = l.get_theme_stylebox("normal")
		wrap = l.autowrap_mode
		clip = l.clip_text
		trim = l.text_overrun_behavior
		h_align = l.horizontal_alignment
		v_align = l.vertical_alignment
		if l.get_visible_line_count() < l.get_line_count() - l.lines_skipped and text.strip_edges() != "":
			problems.append("%s %s shows %d of its %d lines" % ["CUT" if l.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING else "TRIM",
				_describe(c, text), l.get_visible_line_count(), l.get_line_count()])
	else:
		var b := c as Button
		text = b.atr(b.text)
		font = b.get_theme_font("font")
		font_size = b.get_theme_font_size("font_size")
		outline = b.get_theme_constant("outline_size")
		style = b.get_theme_stylebox("disabled" if b.disabled else "normal")
		wrap = b.autowrap_mode
		clip = b.clip_text
		trim = b.text_overrun_behavior
		h_align = b.alignment
		v_align = VERTICAL_ALIGNMENT_CENTER
		if b.icon != null and b.icon_alignment != HORIZONTAL_ALIGNMENT_CENTER:
			icon_room = minf(b.icon.get_width(), b.size.y) + b.get_theme_constant("h_separation")
	if text.strip_edges() == "" or font == null or font_size <= 0:
		return {}
	var inner := Rect2(Vector2.ZERO, c.size)
	if style:
		inner = Rect2(style.get_margin(SIDE_LEFT), style.get_margin(SIDE_TOP), c.size.x - style.get_minimum_size().x,
			c.size.y - style.get_minimum_size().y)
	inner.position.x += icon_room
	inner.size.x -= icon_room
	var para := TextParagraph.new()
	para.add_string(text, font, font_size)
	if wrap != TextServer.AUTOWRAP_OFF:
		para.width = maxf(inner.size.x, 1.0)
		match wrap:
			TextServer.AUTOWRAP_ARBITRARY:
				para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND
			TextServer.AUTOWRAP_WORD:
				para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
			_:
				para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	else:
		para.break_flags = TextServer.BREAK_MANDATORY
	var lines := para.get_line_count()
	if c is Label and (c as Label).max_lines_visible >= 0:
		lines = mini(lines, (c as Label).max_lines_visible)
	var total_h := 0.0
	var widest := 0.0
	for i in lines:
		total_h += para.get_line_size(i).y + (spacing if i > 0 else 0)
		widest = maxf(widest, para.get_line_width(i))
	var y := 0.0
	match v_align:
		VERTICAL_ALIGNMENT_CENTER:
			y = floorf((inner.size.y - total_h) / 2.0)
		VERTICAL_ALIGNMENT_BOTTOM:
			y = inner.size.y - total_h
	var box := Rect2()
	var ink := Rect2()
	var letters: Array[Rect2] = []  # Each glyph's ink with its outline (none when an ellipsis or a clip cuts it).
	var ts := TextServerManager.get_primary_interface()
	var trims := clip or trim != TextServer.OVERRUN_NO_TRIMMING
	for i in lines:
		var w := para.get_line_width(i)
		var cut := trims and w > inner.size.x  # Drawn trimmed (or clipped) to the control's width.
		if cut:
			w = inner.size.x
		var x := 0.0
		match h_align:
			HORIZONTAL_ALIGNMENT_CENTER:
				x = floorf((inner.size.x - w) / 2.0)
			HORIZONTAL_ALIGNMENT_RIGHT:
				x = inner.size.x - w
		var ascent := para.get_line_ascent(i)
		var line_h := para.get_line_size(i).y
		var line_box := Rect2(inner.position + Vector2(x, y), Vector2(w, line_h))
		var line_letters: Array[Rect2] = []
		var glyph_ink := _ink(ts, para.get_line_rid(i), line_letters)
		var line_ink := line_box
		if glyph_ink.size.x > 0.0:
			line_ink = Rect2(line_box.position + Vector2(glyph_ink.position.x, ascent + glyph_ink.position.y), glyph_ink.size)
		line_ink = line_ink.grow(outline / 2.0)
		for g in line_letters:
			letters.append(Rect2(line_box.position + Vector2(g.position.x, ascent + g.position.y), g.size).grow(outline / 2.0))
		if cut:
			line_ink.position.x = line_box.position.x
			line_ink.size.x = line_box.size.x
		box = line_box if i == 0 else box.merge(line_box)
		ink = line_ink if i == 0 else ink.merge(line_ink)
		y += line_h + spacing
	var cut_w := widest - inner.size.x
	if trims and cut_w > TOLERANCE:
		var kind := "CUT" if trim == TextServer.OVERRUN_NO_TRIMMING else "TRIM"
		problems.append("%s %s loses %d px of its text (needs %d, has %d)" % [kind, _describe(c, text), cut_w, widest, inner.size.x])
	if clip and (ink.position.y < -TOLERANCE or ink.end.y > c.size.y + TOLERANCE):
		problems.append("CUT %s clips its letters' tops or tails (ink %d..%d, height %d)" % [_describe(c, text), ink.position.y,
			ink.end.y, c.size.y])
	if clip:
		ink = ink.intersection(Rect2(Vector2.ZERO, c.size))
	var xf := c.get_global_transform()
	var global_letters: Array[Rect2] = []
	if not trims or cut_w <= 0.0:
		for g in letters:
			global_letters.append(xf * g)
	return {"control": c, "text": text, "box": xf * box, "ink": xf * ink, "letters": global_letters}


## Whether two texts' letters touch (with their outlines), not just the boxes around them. Texts
## whose letters weren't measured (cut by an ellipsis or a clip) count their whole ink.
static func _letters_meet(a: Dictionary, b: Dictionary) -> bool:
	var la: Array = a.get("letters", [])
	var lb: Array = b.get("letters", [])
	if la.is_empty() or lb.is_empty():
		return true
	for ra: Rect2 in la:
		var va := ra.intersection(a["visible"])
		if va.size.x <= 0.0 or va.size.y <= 0.0:
			continue
		for rb: Rect2 in lb:
			var both := va.intersection(rb.intersection(b["visible"]))
			if both.size.x > MIN_OVERLAP and both.size.y > MIN_OVERLAP:
				return true
	return false


## The ink rect of a shaped line, relative to its pen start and baseline; each glyph's goes in `letters`.
static func _ink(ts: TextServer, rid: RID, letters: Array[Rect2] = []) -> Rect2:
	var pen := 0.0
	var found := false
	var left := 0.0
	var right := 0.0
	var top := 0.0
	var bottom := 0.0
	for g: Dictionary in ts.shaped_text_get_glyphs(rid):
		var font_rid: RID = g.get("font_rid", RID())
		var index := int(g.get("index", 0))
		var offset: Vector2 = g.get("offset", Vector2.ZERO)
		if font_rid.is_valid() and index != 0:
			var at := Vector2i(int(g.get("font_size", 16)), 0)
			var size := ts.font_get_glyph_size(font_rid, at, index)
			if size.x > 0.0 and size.y > 0.0:
				var corner := Vector2(pen, 0.0) + offset + ts.font_get_glyph_offset(font_rid, at, index)
				letters.append(Rect2(corner, size))
				if not found:
					left = corner.x
					right = corner.x + size.x
					top = corner.y
					bottom = corner.y + size.y
					found = true
				else:
					left = minf(left, corner.x)
					right = maxf(right, corner.x + size.x)
					top = minf(top, corner.y)
					bottom = maxf(bottom, corner.y + size.y)
		pen += float(g.get("advance", 0.0)) * int(g.get("repeat", 1))
	return Rect2(left, top, right - left, bottom - top) if found else Rect2()


# --- Visibility ---------------------------------------------------------------------------------

## The part of `ink` left after clipping ancestors and the screen. Clipping across an axis a scroll
## box scrolls is just scrolling; any other clip (or the screen's edge) that cuts into the ink is a
## CLIPPED problem.
static func _visible_part(c: Control, ink: Rect2, view: Rect2, problems: Array, text: String) -> Rect2:
	var shown := ink
	var cut := Vector2.ZERO  # How much a hard clip cuts off, per axis.
	var scrolls := Vector2.ZERO  # Axes some scroll box scrolls (the screen edge doesn't cut there).
	var node := c.get_parent()
	while node is Control:
		var parent := node as Control
		if parent.clip_contents:
			var r := parent.get_global_rect()
			var hard_x := true
			var hard_y := true
			if parent is ScrollContainer:
				var s := parent as ScrollContainer
				hard_x = s.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
				hard_y = s.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
				scrolls.x = maxf(scrolls.x, 0.0 if hard_x else 1.0)
				scrolls.y = maxf(scrolls.y, 0.0 if hard_y else 1.0)
			var part := shown.intersection(r)
			if part.get_area() <= 0.0:
				return Rect2()
			if hard_x:
				cut.x = maxf(cut.x, maxf(r.position.x - ink.position.x, ink.end.x - r.end.x))
			if hard_y:
				cut.y = maxf(cut.y, maxf(r.position.y - ink.position.y, ink.end.y - r.end.y))
			shown = part
		node = node.get_parent()
	var on_screen := shown.intersection(view)
	if on_screen.get_area() <= 0.0:
		return Rect2()
	if scrolls.x == 0.0:
		cut.x = maxf(cut.x, maxf(view.position.x - ink.position.x, ink.end.x - view.end.x))
	if scrolls.y == 0.0:
		cut.y = maxf(cut.y, maxf(view.position.y - ink.position.y, ink.end.y - view.end.y))
	if text != "" and (cut.x > TOLERANCE or cut.y > TOLERANCE):
		var what := "off the screen" if not view.encloses(ink.grow(-TOLERANCE)) and shown == on_screen else "by %s" % _path(_clipper(c))
		problems.append("CLIPPED %s cut %dx%d px %s" % [_describe(c, text), maxf(cut.x, 0.0), maxf(cut.y, 0.0), what])
	return on_screen


static func _clipper(c: Control) -> Control:
	var node := c.get_parent()
	while node is Control:
		if (node as Control).clip_contents:
			return node
		node = node.get_parent()
	return c


## True when an opaque panel drawn after `c` (and not around it) covers the middle of its ink.
static func _covered(c: Control, rect: Rect2, covers: Array[Control], keys: Dictionary) -> bool:
	for cover in covers:
		if cover == c or cover.is_ancestor_of(c) or c.is_ancestor_of(cover):
			continue
		if _before(keys[c], keys[cover]) and cover.get_global_rect().has_point(rect.get_center()):
			return true
	return false


## How opaque a control's own fill is (0 when it draws no fill of its own).
static func _fill_alpha(c: Control) -> float:
	var alpha := _alpha(c)
	if alpha < 0.05:
		return 0.0
	if c is ColorRect:
		return (c as ColorRect).color.a * alpha
	if c is PanelContainer or c is Panel:
		var box := c.get_theme_stylebox("panel") as StyleBoxFlat
		if box and box.draw_center and box.skew == Vector2.ZERO:
			return box.bg_color.a * alpha
	if c is TextureRect and (c as TextureRect).texture != null and not (c as TextureRect).texture is GradientTexture2D:
		return alpha * 0.9
	return 0.0


static func _alpha(c: CanvasItem) -> float:
	var a := c.self_modulate.a
	var node: Node = c
	while node is CanvasItem:
		a *= (node as CanvasItem).modulate.a
		node = node.get_parent()
	return a


## A panel, button face or field drawn as a shape of its own (not a page-sized background).
static func _is_box(c: Control, view: Rect2) -> bool:
	if c.size.x < 12.0 or c.size.y < 12.0 or c.get_global_rect().get_area() > view.get_area() * 0.25:
		return false
	var style: StyleBox
	if c is PanelContainer or c is Panel:
		style = c.get_theme_stylebox("panel")
	elif c is Button and not (c as Button).flat:
		style = c.get_theme_stylebox("disabled" if (c as Button).disabled else "normal")
	elif c is LineEdit:
		style = c.get_theme_stylebox("normal")
	var flat := style as StyleBoxFlat
	if flat == null:
		return false
	return flat.draw_center and flat.bg_color.a >= 0.5 or flat.border_width_top > 0 and flat.border_color.a >= 0.5


## The text of a box (its own, or its first label's) for the report.
static func _box_text(c: Control) -> String:
	var text := ""
	if c is Button:
		text = (c as Button).text
	if text == "":
		for node: Node in c.find_children("*", "Label", true, false):
			if (node as Label).text.strip_edges() != "":
				text = (node as Label).text
				break
	return "\"%s\"" % text.replace("\n", " ").left(20)


static func _is_icon(c: Control) -> bool:
	var script: Script = c.get_script()
	var icon := c is TextureRect and (c as TextureRect).texture != null \
		or script != null and script.get_global_name() == "TileIcon"
	return icon and c.size.x > 4.0 and c.size.y > 4.0 and c.size.x <= ICON_MAX and c.size.y <= ICON_MAX


static func _collect(node: Node, out: Array[Control]) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Viewport and node != node.get_tree().root:
		return  # Tooltips, popups and sub-viewports (their own coordinates).
	if node is Control and _alpha(node as Control) >= 0.1 and (node as Control).size.x > 0.0:
		out.append(node as Control)
	for child in node.get_children():
		_collect(child, out)


## [canvas layer, z index, tree order]: what sorts later is drawn on top.
static func _draw_key(c: Control, order: int) -> Array:
	var layer := 0
	var canvas := c.get_canvas_layer_node()
	if canvas:
		layer = canvas.layer
	var z := 0
	var node: Node = c
	while node is CanvasItem:
		z += (node as CanvasItem).z_index
		if not (node as CanvasItem).z_as_relative:
			break
		node = node.get_parent()
	return [layer, z, order]


static func _before(a: Array, b: Array) -> bool:
	for i in 3:
		if a[i] != b[i]:
			return a[i] < b[i]
	return false


static func _name(item: Dictionary) -> String:
	if item.get("icon", false):
		var c: Control = item["control"]
		var script: Script = c.get_script()
		return "icon %s" % (script.get_global_name() if script and script.get_global_name() != "" else c.get_class())
	return _describe(item["control"], item["text"])


static func _describe(c: Control, text: String) -> String:
	return "%s \"%s\"" % [c.get_class(), text.replace("\n", " ").left(28)]


static func _path(c: Control) -> String:
	var parts: Array[String] = []
	var n: Node = c
	for i in 4:
		if n == null:
			break
		var script: Script = n.get_script()
		var named: String = script.get_global_name() if script and script.get_global_name() != "" else ""
		parts.push_front(named if named != "" and not n.name.begins_with(named) else str(n.name))
		n = n.get_parent()
	return "/".join(parts)
