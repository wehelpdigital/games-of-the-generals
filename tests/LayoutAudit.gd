class_name LayoutAudit
extends RefCounted
## Finds UI that runs off the side of the screen: the deepest visible controls whose right edge is
## past the safe area (SafeArea: the viewport less camera cutouts and rounded corners, or the whole
## viewport where there are none), or left edge before it. Screenshot tests call report() with --audit.


static func report(root: Node, tag: String) -> int:
	var view := SafeArea.size(root)  # The UI lays out in the safe area (camera cutouts, round corners).
	var found: Array[String] = []
	_walk(root, view, found)
	for line in found:
		print("OVERFLOW [%s] %s" % [tag, line])
	var causes: Array[String] = []
	_wide(root, view.x - 4.0, causes)
	for line in causes:
		print("TOO WIDE [%s] %s" % [tag, line])
	_scroll_cuts(root, tag)
	return found.size()


## Content of an AppTheme.scroll_fit() box (pages, sheets, dialogs) wider than the box: the box
## doesn't widen or scroll sideways, so the content's right side is cut off inside the screen, where
## the checks above don't look ("SCROLL CUT", with the widest row down from it).
static func _scroll_cuts(root: Node, tag: String) -> int:
	var found := 0
	for node: Node in root.find_children("*", "Control", true, false):
		if not node.has_meta("fit_slot") or not (node as Control).is_visible_in_tree():
			continue
		var slot := node as Control
		if slot.get_child_count() == 0 or slot.get_child(0).get_child_count() == 0:
			continue
		var scaler := slot.get_child(0) as Control
		var content := scaler.get_child(0) as Control
		var need := content.get_combined_minimum_size().x
		var room := slot.size.x / maxf(scaler.scale.x, 0.01)
		if need > room + 2.0:
			found += 1
			print("SCROLL CUT [%s] %s needs %d px in a %d px scroll box%s" % [tag, _path(content), need, room,
				_widest_chain(content).replace("\n", "")])
	return found


## The deepest visible containers whose minimum width alone is wider than the screen: these are
## what force a page wider than the phone (rows that need to wrap, stack or clip).
static func _wide(node: Node, limit: float, found: Array[String]) -> bool:
	var child_wide := false
	for child in node.get_children():
		if _wide(child, limit, found):
			child_wide = true
	if not (node is Control) or not (node as Control).is_visible_in_tree() or node is ScrollContainer or _clipped(node as Control):
		return child_wide  # Content of a sideways-scrolling box (the shop's tab row) may be wider by design.
	var c := node as Control
	var w := c.get_combined_minimum_size().x
	if w > limit and not child_wide:
		var parts: Array[String] = []
		for child in c.get_children():
			if child is Control and (child as Control).visible:
				var label := ""
				if child is Label:
					label = "'%s'" % (child as Label).text.left(18)
				elif child is Button:
					label = "'%s'" % (child as Button).text.left(18)
				parts.append("%s%s=%d" % [child.get_class().left(10), label, (child as Control).get_combined_minimum_size().x])
		found.append("%s min=%d children: %s  (%s)%s" % [c.get_class(), w, ", ".join(parts), _path(c), _widest_chain(c)])
	return w > limit or child_wide


## Down from a too-wide container, the widest child at each level while it's nearly as wide (each
## nested box only adds a margin): where the chain stops is the row that needs to wrap, stack or
## shrink, listed with its children.
static func _widest_chain(c: Control) -> String:
	var chain: Array[String] = []
	var node := c
	for depth in 16:
		var widest: Control = null
		for child in node.get_children():
			if child is Control and (child as Control).visible 					and (widest == null or (child as Control).get_combined_minimum_size().x > widest.get_combined_minimum_size().x):
				widest = child
		if widest == null or widest.get_combined_minimum_size().x < node.get_combined_minimum_size().x * 0.8:
			break
		node = widest
		chain.append("%s%s=%d" % [node.get_class().left(12), _text_of(node), node.get_combined_minimum_size().x])
	if chain.is_empty():
		return ""
	var parts: Array[String] = []
	for child in node.get_children():
		if child is Control and (child as Control).visible:
			parts.append("%s%s=%d" % [child.get_class().left(10), _text_of(child), (child as Control).get_combined_minimum_size().x])
	return "
    widest: %s  [%s]" % [" > ".join(chain), ", ".join(parts)]


static func _text_of(node: Node) -> String:
	if node is Label:
		return "'%s'" % (node as Label).text.left(18)
	if node is Button:
		return "'%s'" % (node as Button).text.left(18)
	return ""


static func _walk(node: Node, view: Vector2, found: Array[String]) -> bool:
	var child_overflowed := false
	for child in node.get_children():
		if _walk(child, view, found):
			child_overflowed = true
	if not (node is Control) or not (node as Control).is_visible_in_tree():
		return child_overflowed
	var c := node as Control
	if c is ScrollContainer or _clipped(c) or c.has_meta("safe_bleed"):
		return child_overflowed  # Content inside a scroll or clip area may be wider by design; backgrounds bleed.
	var rect := c.get_global_rect()
	var over := rect.end.x > view.x + 2.0 or rect.position.x < -2.0
	if over and not child_overflowed and rect.size.x > 0.0:
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		found.append("%s %s x=%d..%d (view %d) min=%d %s" % [c.get_class(), c.name, rect.position.x, rect.end.x, view.x,
			c.get_combined_minimum_size().x, ("\"" + text.left(30) + "\"") if text != "" else _path(c)])
	return over or child_overflowed


## Dialogs on UIRoot's overlay that don't fit the screen: a card running past an edge or closer than
## `margin` to it ("DIALOG EDGE": dialogs keep AppTheme.DIALOG_MARGIN all round), or a card taller
## than the screen, so the whole card scrolls and its title or buttons scroll out of sight
## ("DIALOG SCROLLS"). Returns how many it found.
static func dialogs(ui: CanvasLayer, tag: String, margin := AppTheme.DIALOG_MARGIN - 1.0) -> int:
	var overlay := ui.get("_overlay") as Control
	if overlay == null:
		return 0
	var view := Rect2(Vector2.ZERO, SafeArea.size(overlay))  # In the UI layer's coordinates.
	var found := 0
	for node: Node in overlay.find_children("*", "ScrollContainer", true, false):
		var scroll := node as ScrollContainer
		if not scroll.is_visible_in_tree() or scroll.get_child_count() == 0 or not scroll.get_child(0) is CenterContainer \
				or scroll.get_global_rect().size.y < view.size.y * 0.9:
			continue  # Only AppTheme.centered() holders (screen-sized, the card in a CenterContainer).
		var center := scroll.get_child(0) as Control
		if center.get_child_count() == 0:
			continue
		var card := center.get_child(0) as Control
		if card.has_meta("card_slot") and card.get_child_count() > 0 and card.get_child(0).get_child_count() > 0:
			card = card.get_child(0).get_child(0) as Control  # Slot, scaler, card (AppTheme.centered).
		var r := card.get_global_rect()
		var what: String = card.get_script().get_global_name() if card.get_script() else card.get_class()
		# The card's scale in the scroll's own units: its fit (AppTheme._fit_scale), not the frame the
		# scroll sits in (ProfileUi.fit scales the whole frame up on portrait screens).
		var scale_y := card.get_global_transform().get_scale().y / maxf(scroll.get_global_transform().get_scale().y, 0.01)
		if card.get_combined_minimum_size().y * scale_y > scroll.size.y + 1.0:
			found += 1
			print("DIALOG SCROLLS [%s] %s is %d tall (x%.2f) in a %d high screen: the whole card scrolls" % [tag, what,
				card.get_combined_minimum_size().y, scale_y, scroll.size.y])
		elif r.position.x < view.position.x + margin or r.position.y < view.position.y + margin \
				or r.end.x > view.end.x - margin or r.end.y > view.end.y - margin:
			found += 1
			print("DIALOG EDGE [%s] %s at %d,%d..%d,%d (view %dx%d)" % [tag, what, r.position.x, r.position.y,
				r.end.x, r.end.y, view.size.x, view.size.y])
	return found


static func _clipped(c: Control) -> bool:
	var p := c.get_parent()
	while p is Control:
		if (p as Control).clip_contents and not (p is ScrollContainer):
			return false
		if p is ScrollContainer and (p as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return true
		p = p.get_parent()
	return false


static func _path(c: Control) -> String:
	var parts: Array[String] = []
	var n: Node = c
	for i in 4:
		if n == null:
			break
		parts.push_front(n.name)
		n = n.get_parent()
	return "/".join(parts)
