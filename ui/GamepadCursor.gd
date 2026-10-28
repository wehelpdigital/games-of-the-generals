class_name GamepadCursor
extends CanvasLayer
## Plays the whole game with a controller (the Steam Deck and other handhelds, or a pad on a PC or
## in the browser): the left stick moves a pointer that works like the mouse, so every screen, dialog
## and the board work without a controller layout of their own.
##
##     left stick   moves the pointer (the D-pad nudges it)
##     A            taps; hold A and move to drag (turn the board, scroll a list on a touch screen)
##     B            goes back (UIRoot.go_back: a dialog's Close or Cancel, else the screen's Back)
##     right stick  scrolls the list under the pointer (or zooms the board)
##     LB / RB      zoom the board out / in
##
## The pointer appears as soon as a controller is used, and hides when the mouse or a finger is
## (the mouse pointer comes back). Its clicks and moves are ordinary mouse events (device DEVICE),
## so hover, buttons, scroll boxes and the board's picking need nothing extra. A text field it taps
## on a Steam Deck opens Steam's on-screen keyboard (SteamApp.show_keyboard).
##
##     GamepadCursor.install(ui)   # Once, from the main scene.

const DEVICE := 7701  ## The device id on the mouse events the pointer sends.
const DEAD_ZONE := 0.22  ## Stick travel ignored (worn sticks drift).
const CROSS_SECONDS := 1.1  ## A stick held all the way crosses the screen's width in this long.
const CURVE := 1.7  ## Small stick moves are slow and precise, big ones fast.
const NUDGE_PX := 8.0  ## A D-pad press moves the pointer this far (window pixels).
const SCROLLS_PER_SECOND := 14.0  ## The right stick held all the way scrolls this often.
const SIZE := 30.0  ## The pointer's height in UI pixels.

static var pad := -1  ## The controller driving the pointer (its device id), -1 when none is (Haptics).

var ui: UIRoot
var active := false  ## A controller is driving the pointer.
var _pos := Vector2.ZERO  # The pointer, in window pixels.
var _axes := {}  # JoyAxis -> value, from the controller's events.
var _holding := false  # A is down.
var _scroll_wait := 0.0
var _arrow: Control
var _hinted := false


static func install(root_ui: UIRoot) -> GamepadCursor:
	var cursor := GamepadCursor.new()
	cursor.ui = root_ui
	root_ui.get_parent().add_child(cursor)
	return cursor


func _init() -> void:
	layer = 128  # Over every dialog and toast.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.visible = false
	_arrow.draw.connect(_draw_arrow)
	add_child(_arrow)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		_axes[motion.axis] = motion.axis_value
		if absf(motion.axis_value) > DEAD_ZONE and motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			_activate()
			pad = motion.device
		get_viewport().set_input_as_handled()  # Not Godot's focus moves (ui_up and the rest) too.
	elif event is InputEventJoypadButton:
		_activate()
		pad = event.device
		_button(event as InputEventJoypadButton)
		get_viewport().set_input_as_handled()  # Godot's own ui_accept / ui_cancel would act twice.
	elif active and event.device != DEVICE and (event is InputEventScreenTouch \
			or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0) \
			or event is InputEventMouseButton):
		_deactivate()  # The mouse or a finger took over.


func _process(delta: float) -> void:
	if not active:
		return
	var stick := Vector2(_axis(JOY_AXIS_LEFT_X), _axis(JOY_AXIS_LEFT_Y))
	if stick != Vector2.ZERO:
		var window := Vector2(get_window().size)
		var speed := window.x / CROSS_SECONDS
		_move_to(_pos + stick.normalized() * pow(stick.length(), CURVE) * speed * delta)
	var scroll := _axis(JOY_AXIS_RIGHT_Y)
	_scroll_wait -= delta
	if scroll != 0.0 and _scroll_wait <= 0.0:
		_scroll_wait = 1.0 / (SCROLLS_PER_SECOND * absf(scroll))
		_wheel(MOUSE_BUTTON_WHEEL_DOWN if scroll > 0.0 else MOUSE_BUTTON_WHEEL_UP)


## A stick's value past the dead zone, rescaled to 0..1.
func _axis(axis: JoyAxis) -> float:
	var value := float(_axes.get(axis, 0.0))
	if absf(value) <= DEAD_ZONE:
		return 0.0
	return signf(value) * (absf(value) - DEAD_ZONE) / (1.0 - DEAD_ZONE)


func _button(event: InputEventJoypadButton) -> void:
	match event.button_index:
		JOY_BUTTON_A:
			_click(event.pressed)
		JOY_BUTTON_B:
			if event.pressed and ui:
				ui.go_back()
		JOY_BUTTON_LEFT_SHOULDER:
			if event.pressed:
				_wheel(MOUSE_BUTTON_WHEEL_DOWN)
		JOY_BUTTON_RIGHT_SHOULDER:
			if event.pressed:
				_wheel(MOUSE_BUTTON_WHEEL_UP)
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
			if event.pressed:
				var step := {JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT,
					JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN}[event.button_index] as Vector2
				_move_to(_pos + step * NUDGE_PX * _ui_px())


func _activate() -> void:
	if active:
		return
	active = true
	var window := Vector2(get_window().size)
	var mouse := get_viewport().get_mouse_position()
	_pos = (get_viewport().get_final_transform() * mouse) if mouse != Vector2.ZERO else window / 2.0
	_pos = _pos.clamp(Vector2.ZERO, window - Vector2.ONE)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_arrow.visible = true
	_place_arrow()
	if not _hinted and ui:
		_hinted = true
		ui.toast("Controller: the left stick moves the pointer, A taps, B goes back.", AppTheme.BLUE)


func _deactivate() -> void:
	if _holding:
		_click(false)
	active = false
	pad = -1
	_axes.clear()
	_arrow.visible = false
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _move_to(target: Vector2) -> void:
	var window := Vector2(get_window().size)
	var next := target.clamp(Vector2.ZERO, window - Vector2.ONE)
	if next == _pos:
		return
	var motion := InputEventMouseMotion.new()
	motion.device = DEVICE
	motion.position = next
	motion.global_position = next
	motion.relative = next - _pos
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if _holding else 0
	_pos = next
	Input.parse_input_event(motion)
	_place_arrow()


func _click(pressed: bool) -> void:
	if pressed == _holding:
		return
	_holding = pressed
	var press := InputEventMouseButton.new()
	press.device = DEVICE
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = pressed
	press.position = _pos
	press.global_position = _pos
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(press)
	_arrow.queue_redraw()
	if not pressed:
		_keyboard_for_field.call_deferred()


func _wheel(button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var wheel := InputEventMouseButton.new()
		wheel.device = DEVICE
		wheel.button_index = button
		wheel.pressed = pressed
		wheel.factor = 1.0
		wheel.position = _pos
		wheel.global_position = _pos
		Input.parse_input_event(wheel)


## A text field the pointer just tapped: Steam's on-screen keyboard on a Steam Deck.
func _keyboard_for_field() -> void:
	await get_tree().process_frame  # The tap has reached the field.
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		var to_screen := get_viewport().get_final_transform()
		var rect := Rect2(to_screen * focus.get_global_position(), focus.size * to_screen.get_scale())
		SteamApp.show_keyboard(rect, focus is TextEdit)


## Window pixels per UI pixel.
func _ui_px() -> float:
	return get_viewport().get_final_transform().get_scale().x


func _place_arrow() -> void:
	_arrow.position = get_viewport().get_final_transform().affine_inverse() * _pos
	_arrow.queue_redraw()


## An arrow pointer with an ink outline: white, pink while A is held.
func _draw_arrow() -> void:
	var s := SIZE / 24.0
	var points := PackedVector2Array([Vector2(0, 0), Vector2(0, 20), Vector2(5, 15.5), Vector2(8.5, 23.5),
		Vector2(12.5, 21.8), Vector2(9, 14), Vector2(15.5, 14)])
	for i in points.size():
		points[i] *= s
	var shadow := PackedVector2Array()
	for p: Vector2 in points:
		shadow.append(p + Vector2(1.5, 2.0) * s)
	_arrow.draw_colored_polygon(shadow, Color(0, 0, 0, 0.25))
	_arrow.draw_colored_polygon(points, AppTheme.PINK if _holding else Color.WHITE)
	var outline := points.duplicate()
	outline.append(points[0])
	_arrow.draw_polyline(outline, AppTheme.INK, 2.2 * s, true)
