extends SmokeTestBase
## Playing with a controller (GamepadCursor): the left stick brings up a pointer and moves it, A taps
## what's under it (a dialog's button), B goes back (closes the dialog), the right stick scrolls the
## list under the pointer, and the mouse taking over hides the pointer again. Runs with a window (at
## the Steam Deck's size here):
##   godot --path . --rendering-driver opengl3 --resolution 1280x800 --audio-driver Dummy res://tests/GamepadCursorTest.tscn -- --device=handheld

var _cursor: GamepadCursor


func _ready() -> void:
	Social.auto_connect = false
	await boot()
	var ui: UIRoot = main.get_node("UI")
	for node: Node in main.get_children():
		if node is GamepadCursor:
			_cursor = node
	check(_cursor != null and not _cursor.active, "the controller pointer is installed, hidden until a controller is used")
	if _cursor == null:
		finish()
		return

	# The left stick shows the pointer and moves it right.
	_stick(JOY_AXIS_LEFT_X, 1.0)
	await frames(2)
	var start := _cursor.get("_pos") as Vector2
	await get_tree().create_timer(0.4).timeout  # By time, not frames: headless frames can be very short.
	_stick(JOY_AXIS_LEFT_X, 0.0)
	check(_cursor.active and (_cursor.get("_arrow") as Control).visible, "the left stick shows the pointer")
	check((_cursor.get("_pos") as Vector2).x > start.x + 20.0, "and moves it (%s -> %s)" % [start, _cursor.get("_pos")])

	# A taps the button under the pointer.
	var said := [false]
	ui.confirm("Ready for battle?", "Charge!", func() -> void: said[0] = true, false)
	await frames(6)
	var yes := _button(ui, "Charge!")
	_point_at(yes)
	await frames(2)
	_press(JOY_BUTTON_A, true)
	await frames(2)
	_press(JOY_BUTTON_A, false)
	check(await wait_until(func() -> bool: return said[0], 2.0), "A taps the button under the pointer")

	# B closes a dialog.
	ui.confirm("Leave the table?", "Leave", func() -> void: pass, false)
	await frames(6)
	check(ui.top_dialog() != null, "a dialog is up")
	_press(JOY_BUTTON_B, true)
	_press(JOY_BUTTON_B, false)
	check(await wait_until(func() -> bool: return ui.top_dialog() == null, 2.0), "B closes it")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):  # A picture of the pointer over the title screen.
			await frames(10)
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shot="))

	# The right stick scrolls the list under the pointer.
	ui.show_screen("credits", {"back": "title"})
	await frames(10)
	var scroll: ScrollContainer = null
	for node: Node in ui.screen("credits").find_children("*", "ScrollContainer", true, false):
		if (node as ScrollContainer).is_visible_in_tree():
			scroll = node
	if scroll:
		_point_at(scroll)
		await frames(2)
		_stick(JOY_AXIS_RIGHT_Y, 1.0)
		await frames(30)
		_stick(JOY_AXIS_RIGHT_Y, 0.0)
	check(scroll != null and scroll.scroll_vertical > 0, "the right stick scrolls the page under the pointer")

	# The mouse takes over.
	var mouse := InputEventMouseMotion.new()
	mouse.position = Vector2(200, 200)
	mouse.relative = Vector2(30, 0)
	Input.parse_input_event(mouse)
	await frames(3)
	check(not _cursor.active and not (_cursor.get("_arrow") as Control).visible, "moving the mouse hides the pointer")
	ui.home()
	finish()


func _stick(axis: JoyAxis, value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	Input.parse_input_event(motion)


func _press(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _point_at(control: Control) -> void:
	if control == null:
		return
	var center := control.get_global_rect().get_center()
	_cursor.call("_move_to", get_viewport().get_final_transform() * center)


func _button(root: Node, text: String) -> Button:
	for node: Node in root.find_children("*", "Button", true, false):
		if (node as Button).text == text and (node as Button).is_visible_in_tree():
			return node
	return null
