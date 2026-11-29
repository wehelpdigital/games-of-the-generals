extends SmokeTestBase
## My Board's camera (CameraRig in showcase), with touches fed through Input like a phone's: the
## board fits whole in the room beside (or above) the locker; one finger turns and tilts it and a
## flick spins it on and stops; pinching zooms; a pinch from a far shot doesn't jump in; two fingers
## move it only once zoomed in, and nothing drifts off after a twist; close-ups and items being tried
## on fit too; the locker's expand button makes it fill the screen and puts it back; leaving My Board
## hands the camera back to the match gestures.
##   godot --headless --path . --audio-driver Dummy res://tests/MyBoardGestureTest.tscn

var rig: CameraRig
var ui: UIRoot
var screen: Screen


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: every request fails fast.
	await boot()
	ui = main.get_node("UI")
	rig = ui.game.rig
	ApiManager.token = "offline-test"
	ApiManager.user = {"username": "tester", "credits": 1200}
	ui.show_screen("my_board")
	screen = ui.screen("my_board")
	await _settle()
	check(rig.showcase and rig.fit_room.has_area(), "My Board shows the board as a model, in the room beside the locker")
	_fits("the whole board fits beside the locker")
	var view := get_viewport().get_visible_rect().size
	var mid := (rig.fit_room.position + rig.fit_room.size * 0.5) * view

	# One finger turns (and tilts), it doesn't slide the board away.
	var pan: Vector2 = rig.get("_target_pan")
	await _down(0, mid)
	for i in 12:
		await _move(0, mid + Vector2(12 * (i + 1), -2 * (i + 1)))
	var yaw: float = rig.get("_yaw")
	check(absf(yaw) > 20.0, "one finger turns the board (%.0f degrees)" % yaw)
	check((rig.get("_target_pan") as Vector2).distance_to(pan) < 0.01, "and doesn't slide it")
	await _up(0, mid + Vector2(144, -24))
	await frames(10)
	check(absf(rig.get("_yaw") - yaw) > 3.0, "a flick keeps it spinning")
	await get_tree().create_timer(2.5).timeout
	var still: float = rig.get("_yaw")
	await frames(10)
	check(absf(float(rig.get("_yaw")) - still) < 0.5, "and the spin slows to a stop")

	screen.call("_frame_shot", "wide")
	await _settle()
	check(absf(rig.get("_target_yaw")) < 0.01, "the centre button turns it back to face you")

	# Pinching zooms in, and it stays there.
	var far: float = rig.get("_distance")
	await _pinch(mid, 40.0, 140.0)
	var near: float = rig.get("_distance")
	check(near < far * 0.6, "pinching out zooms in (%.1f -> %.1f)" % [far, near])
	await get_tree().create_timer(0.6).timeout
	check(absf(float(rig.get("_distance")) - near) < 0.8, "and the zoom stays when the fingers lift")

	# Zoomed in, two fingers move the board; at the shot's own zoom they don't.
	var shot_pan: Vector2 = rig.get("_shot_pan")
	await _two_finger_drag(mid, Vector2(0, 60))
	check((rig.get("_target_pan") as Vector2).distance_to(shot_pan) > 0.3, "zoomed in, two fingers move the board")
	screen.call("_frame_shot", "wide")
	await _settle()
	await _two_finger_drag(mid, Vector2(0, 60))
	await get_tree().create_timer(0.6).timeout
	check((rig.get("_target_pan") as Vector2).distance_to(rig.get("_shot_pan")) < 0.01, "at the shot's zoom it eases back to the middle")

	# A twist turns it, and nothing glides away after.
	await _twist(mid, 60.0)
	await get_tree().create_timer(1.0).timeout
	check(absf(rig.get("_yaw")) > 20.0, "a two-finger twist turns the board")
	check((rig.get("_target_pan") as Vector2).distance_to(rig.get("_shot_pan")) < 0.01, "and the board doesn't drift off after it")

	# The decors' far shot: a pinch zooms smoothly from there instead of jumping in.
	screen.call("_switch", "decor")
	await _settle()
	far = rig.get("_distance")
	var a := mid + Vector2(-60, 0)
	var b := mid + Vector2(60, 0)
	await _down(0, a)
	await _down(1, b)
	await _move(0, a + Vector2(-3, 0), false)
	await _move(1, b + Vector2(3, 0))
	await _move(0, a + Vector2(-6, 0), false)
	await _move(1, b + Vector2(6, 0))
	check(absf(float(rig.get("_distance")) - far) < far * 0.15, "a pinch from the far decors shot doesn't jump in (%.1f -> %.1f)" % [far, rig.get("_distance")])
	await _up(0, a)
	await _up(1, b)

	for category: String in ["topper", "kill", "arena", "chip"]:
		screen.call("_switch", category)
		await _settle()
		_fits("the %s shot fits beside the locker" % category)

	# Trying a chip on: its close shot still fits, turned away it centres back, and the centre
	# button takes it back to that same fitted shot.
	screen.call("_try_on", "chip", "pieces_venetian_glass")
	await _settle()
	_fits("a chip being tried on fits beside the locker")
	await _down(0, mid)
	for i in 12:
		await _move(0, mid + Vector2(12 * (i + 1), -4 * (i + 1)))
	await _up(0, mid + Vector2(144, -48))
	await get_tree().create_timer(2.5).timeout
	screen.call("_frame_shot", Game3D.PREVIEW_SHOTS["chip"])
	await _settle()
	check(absf(rig.get("_yaw")) < 1.0, "the centre button turns a tried-on board back to face you")
	_fits("and it fits beside the locker again")
	screen.call("_end_try")

	# The locker's expand button makes it fill the screen, and puts it back beside the board.
	var panel: Control = screen.get("_panel")
	var screen_size := get_viewport().get_visible_rect().size
	screen.call("_toggle_maximized")
	await _settle()
	check(panel.visible and panel.size.x > screen_size.x * 0.9, "expand makes the locker fill the screen (%d of %d)" % [panel.size.x, screen_size.x])
	screen.call("_toggle_maximized")
	await _settle()
	check(panel.visible and panel.size.x < screen_size.x * 0.6 and rig.fit_room.size.x < 0.7, "and contract puts it back beside the board")
	_fits("the chip shot fits beside it again")

	ui.home()
	await frames(3)
	check(not rig.showcase and not rig.fit_room.has_area(), "leaving My Board gives the camera back to the match gestures")
	ApiManager.token = ""
	ApiManager.user = {}
	finish()


func _fits(what: String) -> void:
	var view := get_viewport().get_visible_rect().size
	var room := Rect2(rig.fit_room.position * view, rig.fit_room.size * view).grow(2.0)
	var box: Variant = rig.call("_projected_box", rig.call("_shot_points"))
	check(box is Rect2 and room.encloses(box), "%s (%s in %s)" % [what, box, room])


func _settle() -> void:
	await get_tree().create_timer(1.2).timeout


func _pinch(at: Vector2, from_gap: float, to_gap: float) -> void:
	await _down(0, at - Vector2(from_gap * 0.5, 0))
	await _down(1, at + Vector2(from_gap * 0.5, 0))
	for i in 12:
		var gap := lerpf(from_gap, to_gap, (i + 1) / 12.0)
		await _move(0, at - Vector2(gap * 0.5, 0), false)
		await _move(1, at + Vector2(gap * 0.5, 0))
	await _up(0, at - Vector2(to_gap * 0.5, 0))
	await _up(1, at + Vector2(to_gap * 0.5, 0))


func _two_finger_drag(at: Vector2, by: Vector2) -> void:
	var a := at + Vector2(-50, 0)
	var b := at + Vector2(50, 0)
	await _down(0, a)
	await _down(1, b)
	for i in 10:
		var step := by * (i + 1) / 10.0
		await _move(0, a + step, false)
		await _move(1, b + step)
	await _up(0, a + by)
	await _up(1, b + by)


func _twist(at: Vector2, degrees: float) -> void:
	var arm := Vector2(50, 0)
	await _down(0, at - arm)
	await _down(1, at + arm)
	for i in 15:
		var turned := arm.rotated(deg_to_rad(degrees * (i + 1) / 15.0))
		await _move(0, at - turned, false)
		await _move(1, at + turned)
	await _up(0, at - arm)
	await _up(1, at + arm)


func _down(index: int, at: Vector2) -> void:
	_touch(index, at, true)
	await frames(1)


func _up(index: int, at: Vector2) -> void:
	_touch(index, at, false)
	await frames(1)


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	Input.parse_input_event(e)


func _move(index: int, at: Vector2, wait := true) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = at
	Input.parse_input_event(e)
	if wait:
		await frames(1)
