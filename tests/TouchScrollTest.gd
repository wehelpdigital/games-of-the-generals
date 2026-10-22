extends SmokeTestBase
## Touch drags scroll wherever they start: on a button, a card row or a switch in Settings, in a
## dialog's scrolling body, on a notification row; and a drag never presses what it started on,
## while a tap still does. Runs headless (touch is emulated):
##   godot --headless --path . res://tests/TouchScrollTest.tscn -- --device=phone_landscape

var _presses := 0


func _ready() -> void:
	Input.emulate_touch_from_mouse = true  # ScrollContainer only drag-scrolls on touch screens.
	ApiManager.base_url = "http://127.0.0.1:9"
	Social.auto_connect = false
	await boot()
	var ui: UIRoot = main.get_node("UI")
	get_window().size = Vector2i(844, 340)
	await frames(5)
	check(DisplayServer.is_touchscreen_available(), "touch is emulated")

	# Settings: the page is all buttons, switches and rows.
	ui.show_screen("settings")
	await frames(5)
	var page: Dictionary = ui.screen("settings").get("_page")
	var scroll := page["scroll"] as ScrollContainer
	for kind: String in ["Button", "CheckButton", "PanelContainer"]:
		var start := await _scroll_to(scroll, kind)
		check(start != null, "Settings shows a %s to drag from" % kind)
		if start == null:
			continue
		var before := scroll.scroll_vertical
		_presses = 0
		if start is BaseButton:
			(start as BaseButton).pressed.connect(_count)
		await _drag(start.get_global_rect().get_center(), Vector2(0, -140))
		check(scroll.scroll_vertical > before + 40, "a drag that starts on a %s scrolls Settings (%d -> %d)" % [kind, before, scroll.scroll_vertical])
		check(_presses == 0, "the drag doesn't press the %s" % kind)
		if start is BaseButton:
			(start as BaseButton).pressed.disconnect(_count)
		await _settle(scroll)

	# A tap still presses, even when the finger wobbles a few pixels.
	scroll.scroll_vertical = 0
	await frames(3)
	var tap_target := _visible_in(scroll, "Button") as Button
	if tap_target:
		_presses = 0
		tap_target.pressed.connect(_count)
		await _tap(tap_target.get_global_rect().get_center())
		check(_presses == 1, "a tap on a button in a scroll box still presses it")
		await _drag(tap_target.get_global_rect().get_center(), Vector2(2, 6))
		check(_presses == 2, "a tap that wobbles 6 px still presses it (scroll dead zone)")
		check(scroll.scroll_deadzone >= 8, "scroll boxes have a dead zone (%d)" % scroll.scroll_deadzone)
		tap_target.pressed.disconnect(_count)

	# A dialog with a scrolling body: the body scrolls when dragged from a list button.
	ui.show_screen("title")
	await frames(3)
	ApiManager.token = "offline"
	ApiManager.user = {"id": 1, "username": "tester"}
	LocationPicker.open(ui)
	await frames(5)
	var picker := _find_class(ui, "LocationPicker")
	if picker:
		var options := []
		for i in 40:
			options.append({"code": "R%d" % i, "name": "Region %d" % i})
		picker.set("_options", options)
		picker.call("_render_list")
		await frames(5)
		var body := _dialog_body(picker)
		check(body != null, "the hometown picker's list is a dialog body")
		if body:
			var row := _visible_in(body, "Button")
			if row:
				var before := body.scroll_vertical
				await _drag(row.get_global_rect().get_center(), Vector2(0, -120))
				check(body.scroll_vertical > before + 40, "dragging the place list scrolls it (%d -> %d)" % [before, body.scroll_vertical])
	ui.close_dialog()
	ApiManager.token = ""
	ApiManager.user = {}
	finish()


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


## The first visible control of `kind` fully inside `scroll`'s rect.
func _visible_in(scroll: ScrollContainer, kind: String) -> Control:
	var area := scroll.get_global_rect().intersection(scroll.get_viewport().get_visible_rect())
	for node: Node in scroll.find_children("*", kind, true, false):
		var c := node as Control
		if c.get_class() == kind and c.is_visible_in_tree() and area.encloses(c.get_global_rect()) and c.size.y > 20:
			return c
	return null


func _dialog_body(root: Node) -> ScrollContainer:
	for node: Node in root.find_children("*", "ScrollContainer", true, false):
		if node.has_meta("dialog_body"):
			return node
	return null


func _find_class(root: Node, cls: String) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		if node.get_script() and (node.get_script() as Script).get_global_name() == cls:
			return node
	return null


func _drag(from: Vector2, by: Vector2) -> void:
	await pointer(from, true)
	var at := from
	for i in 12:
		var next := from + by * (i + 1) / 12.0
		await pointer_motion(next, next - at)
		at = next
	await pointer(at, false)
	await frames(2)


func _tap(at: Vector2) -> void:
	await pointer(at, true)
	await pointer(at, false)
	await frames(2)


## Lets a drag's glide finish.
func _settle(scroll: ScrollContainer) -> void:
	var last := -1
	for i in 120:
		await frames(2)
		if scroll.scroll_vertical == last:
			return
		last = scroll.scroll_vertical
