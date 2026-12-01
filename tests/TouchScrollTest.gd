extends SmokeTestBase
## Touch drags scroll every time, wherever they start: real touch events (InputEventScreenTouch /
## InputEventScreenDrag through Input, which also makes the emulated mouse events, as on a phone)
## from the middle of Play vs AI's card grid, Settings, the shop item sheet, the daily reward
## popup, the DM conversation and long pages, over cards, buttons, switches, labels and pictures;
## a sideways drag on a row of tabs scrolls the row. A drag never presses what it started on;
## a tap (even one that wobbles a few pixels) still does. Times a drag and checks it doesn't lay the
## list out again every frame. Runs headless (add --touchscreen to report a touch screen as phones
## do):
##   godot --headless --path . res://tests/TouchScrollTest.tscn -- --device=phone_landscape [--touchscreen]

const FRIEND := {"id": 7, "username": "maria_clara", "rank_tier": 9, "avatar_url": null, "status": "online"}

var ui: UIRoot
var _presses := 0


func _ready() -> void:
	# --touchscreen: report a touch screen, as phones do (Godot's own drag-scrolling would be live).
	Input.emulate_touch_from_mouse = "--touchscreen" in OS.get_cmdline_user_args()
	ApiManager.base_url = "http://127.0.0.1:9"
	Social.auto_connect = false
	await boot()
	ui = main.get_node("UI")
	get_window().size = Vector2i(740, 330)  # A landscape phone with its browser's toolbars.
	await frames(5)
	print("  UI %s" % get_viewport().get_visible_rect().size)
	ApiManager.token = "offline"
	ApiManager.user = {"id": 1, "username": "tester", "credits": 900}
	Profile._set_data({"id": 1, "username": "tester", "rank_tier": 3, "xp": 600, "credits": 900}, true)
	ServerConfig.values["shop_test_mode"] = true  # Everything owned: full lists.

	await _settings()
	await _play_vs_ai()
	await _shop_sheet()
	await _daily()
	await _dm()
	for page: String in ["credits", "how_to_play", "rank_chart"]:
		ui.show_screen(page, {"back": "title"})
		await frames(6)
		var scroll := _largest_scroll(ui.screen(page))
		await _drags(scroll, page.capitalize() + " page")
	await _tab_row()
	await _jank()
	ui.close_dialog()
	ServerConfig.values["shop_test_mode"] = false
	ApiManager.token = ""
	ApiManager.user = {}
	finish()


# --- Scenarios --------------------------------------------------------------------------------------

func _settings() -> void:
	ui.show_screen("settings")
	await frames(6)
	var scroll: ScrollContainer = (ui.screen("settings").get("_page") as Dictionary)["scroll"]
	await _drags(scroll, "Settings")
	for kind: String in ["Button", "CheckButton", "PanelContainer", "HSlider"]:
		var start := await _scroll_to(scroll, kind)
		if start == null:
			check(false, "Settings shows a %s to drag from" % kind)
			continue
		var before := scroll.scroll_vertical
		_presses = 0
		if start is BaseButton:
			(start as BaseButton).pressed.connect(_count)
		var up := _room(scroll) < 60.0  # Near the end: drag the other way.
		await _drag(start.get_global_rect().get_center(), Vector2(0, 120 if up else -120))
		check(absi(scroll.scroll_vertical - before) > 40, "a drag from a %s scrolls Settings (%d -> %d)" % [kind, before, scroll.scroll_vertical])
		check(_presses == 0, "the drag doesn't press the %s" % kind)
		if start is BaseButton:
			(start as BaseButton).pressed.disconnect(_count)
		await _settle()
	# Taps still press, even one that wobbles.
	scroll.scroll_vertical = 0
	await frames(3)
	var target := _visible_in(scroll, "Button") as Button
	if target:
		_presses = 0
		target.pressed.connect(_count)
		await _tap(target.get_global_rect().get_center())
		check(_presses == 1, "a tap on a button in a scroll box presses it")
		await _drag(target.get_global_rect().get_center(), Vector2(3, 6))
		check(_presses == 2, "a tap that wobbles 6 px still presses it")
		target.pressed.disconnect(_count)


func _play_vs_ai() -> void:
	ui.show_screen("ai_setup")
	await frames(3)
	GameOptions.ask(ui, {"title": "Play vs AI"}, func(_mode: String) -> void: pass)
	await frames(8)
	var options := _find_class(ui, "GameOptions")
	var grid: Control = options.get("_grid") if options else null
	var scroll := TouchScroll.scroll_above(grid) if grid else null
	check(scroll != null, "Play vs AI shows the card grid in a scroll box")
	if scroll == null:
		return
	var picks: Array = options.call("picks")
	await _drags(scroll, "Play vs AI's card grid")
	check(options.call("picks") == picks, "dragging the grid picks no card")
	ui.close_dialog()


func _shop_sheet() -> void:
	ui.show_screen("shop")
	await frames(5)
	var shop: Screen = ui.screen("shop")
	shop.call("_switch", "shape")
	shop.call("_open_sheet", "shape", "shape_wish_orb")
	await frames(8)
	var body := _dialog_body(ui.get("_overlay"))
	check(body != null, "the shop item sheet has a scrolling middle")
	if body and body.get_v_scroll_bar().max_value - body.get_v_scroll_bar().page > 10.0:
		await _drags(body, "the shop item sheet")
	elif body:  # Only a little too tall: it shows whole, shrunk to fit the screen (AppTheme.fit_dialog).
		var view := get_viewport().get_visible_rect()
		var card := body.get_parent() as Control
		while card and not (card.get_parent() and card.get_parent().has_meta("fit_scaler")):
			card = card.get_parent() as Control
		check(card != null and view.grow(1.0).encloses(card.get_global_rect()), "the shop item sheet shows whole on the screen")
	shop.call("_close_sheet")


func _daily() -> void:
	get_window().size = Vector2i(520, 220)  # So short the calendar can't fit: the card scrolls.
	await frames(5)
	ui.show_screen("title")
	Economy.daily = {"streak": 2, "claimed_today": false, "calendar": []}
	for i in 7:
		(Economy.daily["calendar"] as Array).append({"day": i + 1, "credits": 50 * (i + 1), "claimed": i < 2, "today": i == 2})
	DailyRewardPopup.open(ui)
	await frames(8)
	var holder := _largest_scroll(ui.get("_overlay"))
	if holder:
		await _drags(holder, "the daily reward popup")
	else:  # It may fit whole now (its calendar packs tighter): then it must sit inside the screen.
		var view := get_viewport().get_visible_rect()
		var cards: Array = (ui.get("_overlay") as Node).find_children("*", "PanelContainer", true, false).filter(
			func(n: Node) -> bool: return (n as Control).is_visible_in_tree())
		var outer: Control = cards[0] if not cards.is_empty() else null
		check(outer != null and view.grow(1.0).encloses(outer.get_global_rect()), "the daily reward popup fits the screen when it doesn't scroll")
	ui.close_dialog()
	get_window().size = Vector2i(740, 330)
	await frames(5)


func _dm() -> void:
	ui.show_screen("title")
	DmSheet.open(ui, FRIEND)
	await frames(6)
	var sheet := _find_class(ui, "DmSheet")
	if sheet == null:
		check(false, "the DM sheet opens")
		return
	var chat: ChatView = sheet.get("_chat")
	var lines := []
	for i in 30:
		lines.append({"id": "m%d" % i, "user": ApiManager.user if i % 2 else FRIEND, "mine": i % 2 == 1, "kind": "text",
			"body": "Message %d: rematch tonight? Bring your best formation" % i, "created_at": ""})
	chat.set_messages(lines)
	await frames(10)
	chat.scroll_vertical = 0
	await _drags(chat, "the DM conversation", Vector2(0, -110), false)
	ui.close_dialog()


## On a narrow screen: the powerup binder's filter chips wrap, every one whole on the screen (in a
## sideways row the last was cut in half at the edge). A row that still scrolls sideways (the
## shop's or My Board's tabs): a sideways drag scrolls the row, not the page; a downward one the
## page around it, where it sits in one.
func _tab_row() -> void:
	if not ui.has_screen("powerups"):
		return
	get_window().size = Vector2i(390, 844)
	await frames(5)
	ui.show_screen("powerups")
	await frames(8)
	var binder := ui.screen("powerups")
	var chips: Array = (binder.get("_rarity_tabs") as Dictionary).values() + [binder.get("_rarity_button")]
	var view := get_viewport().get_visible_rect()
	var cut := chips.filter(func(b: Control) -> bool: return not view.grow(1.0).encloses(b.get_global_rect()))
	check(cut.is_empty(), "the binder's filter chips all show whole on a narrow screen (%s cut)" % [cut.map(func(b: Button) -> String: return b.text)])
	var row: ScrollContainer = null
	var screen: Screen = null
	for key: String in ["shop", "my_board"]:
		ui.show_screen(key)
		await frames(8)
		for node: Node in ui.screen(key).find_children("*", "ScrollContainer", true, false):
			var s := node as ScrollContainer
			if s.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and s.is_visible_in_tree() \
					and s.get_h_scroll_bar().max_value - s.get_h_scroll_bar().page > 20.0:
				row = s
				screen = ui.screen(key)
				break
		if row:
			break
	check(row != null, "a row of tabs wider than a narrow screen scrolls sideways")
	if row:
		var page := _largest_scroll(screen)
		var page_before := page.scroll_vertical if page else 0
		await _drag(_middle(row), Vector2(-160, 0))
		check(row.scroll_horizontal > 40, "a sideways drag on the tabs scrolls them (%d, %s)" % [row.scroll_horizontal, screen.name])
		check(page == null or page.scroll_vertical == page_before, "and not the page")
		await _settle()
		if page and page.is_ancestor_of(row) and page.get_v_scroll_bar().max_value > page.size.y + 40.0:
			await _drag(_middle(row), Vector2(0, -120))
			check(page.scroll_vertical > page_before + 40, "a downward drag on the tabs scrolls the page (%d)" % page.scroll_vertical)
			await _settle()
	get_window().size = Vector2i(740, 330)
	await frames(5)


## A drag over a long page: how long each frame takes, and that the list isn't laid out again.
func _jank() -> void:
	ui.show_screen("credits")
	await frames(5)
	var scroll := _largest_scroll(ui.screen("credits"))
	scroll.scroll_vertical = 0
	await frames(2)
	var sorts := [0]
	var count := func() -> void: sorts[0] += 1
	var content := scroll.get_child(0) as Control
	var watched: Array = []
	for node: Node in content.find_children("*", "Container", true, false) + [content]:
		if node is Container:
			(node as Container).sort_children.connect(count)
			watched.append(node)
	var at := _middle(scroll)
	var window := get_viewport().get_final_transform()
	_touch(window * at, true)
	await frames(1)
	var worst := 0
	var previous := at
	for i in 20:
		var next := at + Vector2(0, -8.0 * (i + 1))
		var started := Time.get_ticks_usec()
		_drag_event(window * next, window.basis_xform(next - previous))
		await frames(1)
		worst = maxi(worst, Time.get_ticks_usec() - started)
		previous = next
	_touch(window * previous, false)
	await frames(2)
	for node: Container in watched:
		node.sort_children.disconnect(count)
	check(scroll.scroll_vertical > 80, "the drag scrolled the page (%d)" % scroll.scroll_vertical)
	check(sorts[0] <= 2, "scrolling doesn't lay the page out again each frame (%d sorts in 20 frames)" % sorts[0])
	print("  slowest drag frame: %.1f ms (headless)" % (worst / 1000.0))
	await _settle()


# --- Helpers ---------------------------------------------------------------------------------------

## Three drags from around the middle of `scroll` (centre, left of centre, right of centre): each
## must move it.
func _drags(scroll: ScrollContainer, what: String, by := Vector2(0, -110), reset := true) -> void:
	if scroll == null:
		check(false, "%s has a scroll box" % what)
		return
	var bar := scroll.get_v_scroll_bar()
	check(bar.max_value - bar.page > 10.0, "%s has more to scroll (%d of %d)" % [what, bar.page, bar.max_value])
	var middle := _middle(scroll)
	var width := scroll.get_global_rect().size.x
	for offset: float in [0.0, -0.25, 0.25]:
		TouchScroll._instance._stop_glide()
		if reset:
			scroll.scroll_vertical = 0
		await frames(2)
		var before := scroll.scroll_vertical
		var hit := TouchScroll.control_at(middle + Vector2(width * offset, 0))
		await _drag(middle + Vector2(width * offset, 0), by if _room(scroll) > 10.0 else -by)
		var enough := minf(30.0, bar.max_value - bar.page - 1.0)
		check(absi(scroll.scroll_vertical - before) >= enough, "a drag from the middle of %s scrolls it (%s, from %s: %d -> %d)"
			% [what, ["centre", "left", "right"][[0.0, -0.25, 0.25].find(offset)], hit.get_class() if hit else "nothing",
			before, scroll.scroll_vertical])
		await _settle()


## How much further `scroll` can go down.
func _room(scroll: ScrollContainer) -> float:
	var bar := scroll.get_v_scroll_bar()
	return bar.max_value - bar.page - bar.value


func _middle(scroll: Control) -> Vector2:
	return scroll.get_global_rect().intersection(scroll.get_viewport().get_visible_rect()).get_center()


## A finger's drag in GUI coordinates, as touch events (Input makes the emulated mouse ones).
func _drag(from: Vector2, by: Vector2) -> void:
	var window := get_viewport().get_final_transform()
	_touch(window * from, true)
	await frames(1)
	var at := from
	for i in 12:
		var next := from + by * (i + 1) / 12.0
		_drag_event(window * next, window.basis_xform(next - at))
		await frames(1)
		at = next
	_touch(window * at, false)
	await frames(4)  # A tap's action runs with its loader drawn first (TapLoader).


func _tap(at: Vector2) -> void:
	var window := get_viewport().get_final_transform()
	_touch(window * at, true)
	await frames(2)
	_touch(window * at, false)
	await frames(4)


func _touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = pressed
	Input.parse_input_event(event)


func _drag_event(at: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = at
	event.relative = relative
	event.screen_relative = relative
	Input.parse_input_event(event)


## Ends a fling's glide (headless frames are too quick to wait for it).
func _settle() -> void:
	await frames(3)
	TouchScroll._instance._stop_glide()
	await frames(1)


func _count() -> void:
	_presses += 1


## Scrolls until a control of `kind` shows, and returns it.
func _scroll_to(scroll: ScrollContainer, kind: String) -> Control:
	for y in range(0, 4000, 60):
		scroll.scroll_vertical = y
		await frames(2)
		var found := _visible_in(scroll, kind)
		if found:
			return found
	return null


## The first visible control of `kind` wholly inside `scroll`'s visible part.
func _visible_in(scroll: ScrollContainer, kind: String) -> Control:
	var area := scroll.get_global_rect().intersection(scroll.get_viewport().get_visible_rect())
	for node: Node in scroll.find_children("*", kind, true, false):
		var c := node as Control
		if c.get_class() == kind and c.is_visible_in_tree() and area.encloses(c.get_global_rect()) and c.size.y > 20:
			return c
	return null


func _largest_scroll(root: Node) -> ScrollContainer:
	var best: ScrollContainer = null
	for node: Node in root.find_children("*", "ScrollContainer", true, false):
		var s := node as ScrollContainer
		if s.is_visible_in_tree() and s.get_v_scroll_bar().max_value - s.get_v_scroll_bar().page > 1.0 \
				and (best == null or s.size.y * s.size.x > best.size.y * best.size.x):
			best = s
	return best


func _dialog_body(root: Node) -> ScrollContainer:
	for node: Node in root.find_children("*", "ScrollContainer", true, false):
		if node.has_meta("dialog_body") and (node as Control).is_visible_in_tree():
			return node
	return null


func _find_class(root: Node, cls: String) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		if node.get_script() and (node.get_script() as Script).get_global_name() == cls and not node.is_queued_for_deletion():
			return node
	return null
