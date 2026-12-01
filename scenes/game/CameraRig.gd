class_name CameraRig
extends Node3D
## Tactical camera orbiting the board centre, with clamped yaw/pitch/zoom/pan and smoothing.
##
## Mouse: left-drag on empty board orbits (drag up to tilt down to the pieces' eye level), right- or
## middle-drag pans, the wheel zooms toward the cursor, double-click zooms in there. The HUD's
## centre button brings the standard shot back.
## Touch works like Google Maps, with the board stuck to the fingers:
## - one finger drags the board (small movements stay taps) and a flick keeps it gliding;
## - two fingers pinch to zoom around the point between them and drag to pan; twisting turns the
##   board once the twist is clear (so pinches don't wobble it), with no turn limit;
## - two fingers sliding up or down together tilt the view, down to eye level;
## - double-tap zooms in on that spot; double-tap, hold and drag down or up zooms in or out;
## - a quick two-finger tap zooms out.
## Past the zoom and pan limits the board gives a little, then springs back on release.
## Simple view (`simple`) looks straight down on a flat (orthographic) board: dragging pans and
## pinching or the wheel zooms, nothing tilts or turns.
## Showcase (`showcase`, My Board) handles the board like a model in a viewer instead: one finger
## (or the mouse) turns it all the way round and tilts it, and a flick keeps it spinning; pinching
## zooms; two fingers move it only once zoomed in, and it eases back to the middle as you zoom out.
## fit_shot() steps the camera back until the board shows whole in the part of the screen a panel
## leaves free (`fit_room`).
## Board3D sees input first and consumes it when the pointer grabs a piece, so dragging your own
## pieces during setup still moves them.

signal view_moved(moved: bool)  ## The player moved the view away from (or back to) the standard shot.

@export var camera: Camera3D
@export_range(-85.0, -20.0) var pitch_deg := -58.0
@export var min_pitch_deg := -82.0
@export var max_pitch_deg := -5.0         ## Lowest tilt: about the pieces' eye level.
@export var yaw_limit_deg := 30.0          ## Orbit range around the player's own side.
@export var distance := 12.6
@export var min_distance := 6.5
@export var max_distance := 19.0
@export var pan_limit := Vector2(5.0, 4.6)  ## Far enough to bring any square to the middle.
@export var orbit_sensitivity := 0.25      ## Degrees per pixel.
@export var smoothing := 12.0

const DEAD_ZONE_PX := 12.0  ## A press must travel this far before it moves the camera.
const FLING_FRICTION := 5.5  ## How quickly a flicked board glides to a stop (per second).
const FLING_MIN_SPEED := 0.6  ## Board units per second below which a release doesn't glide.
const PORTRAIT_DISTANCE := 1.32  ## How much further back the camera sits on portrait screens.
const PORTRAIT_PITCH := -64.0
const TILT_PER_PX := 0.2  ## Degrees of tilt per pixel of a two-finger slide.
const TWO_FINGER_DECIDE_PX := 14.0  ## Two fingers travel this far before the gesture picks tilt or pinch/pan.
const ROTATE_START_DEG := 12.0  ## A two-finger twist turns the board only past this, so pinches don't wobble it.
const TAP_MS := 260  ## A finger down and up this quickly, without moving, is a tap.
const DOUBLE_TAP_MS := 320  ## A second tap within this long, near the first, is a double tap.
const DOUBLE_TAP_PX := 48.0
const TAP_ZOOM := 0.6  ## A double tap brings the view this much closer; a two-finger tap undoes it.
const QUICK_ZOOM_PER_PX := 0.008  ## Double-tap, hold and drag: zoom per pixel (down zooms in).
const GIVE := 0.12  ## How far past the zoom limits the fingers can push before it stops (a fraction).
const PAN_GIVE := 0.8  ## The same for the pan limits, in board units.
## Below this pitch the look point rises toward the pieces' middle (EYE_LIFT), so at eye level
## they sit in the middle of the screen instead of along its bottom.
const LIFT_FROM_PITCH := -32.0
const EYE_LIFT := 0.45
const SIMPLE_PITCH := -89.0  ## Simple view looks straight down (a hair off, so "up" stays defined).
const SIMPLE_BOARD := Vector2(10.2, 9.2)  ## The board's width and depth with its frame (board units).
const SIMPLE_ZOOM := Vector2(0.4, 1.15)  ## Simple view's zoom range, as fractions of its standard shot.
const SPIN_PER_PX := 0.32  ## Showcase: degrees the board turns per pixel of a one-finger drag...
const SPIN_TILT_PER_PX := 0.22  ## ...and tilts per pixel up or down.
const SPIN_FRICTION := 4.0  ## How quickly a flicked spin slows down (per second).
const SPIN_MIN_SPEED := 25.0  ## Degrees per second below which a release doesn't spin on.
const FIT_MARGIN := 0.06  ## fit_shot(): the free room's share left empty around the board.

var _base_yaw := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _distance := 0.0
var _pan := Vector2.ZERO
var _target_yaw := 0.0
var _target_pitch := 0.0
var _target_distance := 0.0
var _target_pan := Vector2.ZERO
var _orbiting := false
var _panning := false
var _press_at := Vector2.ZERO
var _drag_live := false
var _moved := false
var _touches: Dictionary = {}  # index -> current position
var _touch_prev: Dictionary = {}  # index -> position at the last gesture step
var _touch_start: Dictionary = {}  # index -> where the finger went down (dead zone)
var _gesture_live := false  # Fingers are moving the camera (past the dead zone, or two fingers).
var _velocity := Vector2.ZERO  # Pan speed in board units per second, for the glide after a flick.
var _two_mode := ""  # What the current two-finger gesture does: "" (undecided), "tilt" or "free".
var _twist := 0.0  # Twist so far in this two-finger gesture, until it passes ROTATE_START_DEG.
var _rotating := false
var _two_down_at := 0  # When the second finger came down (msec), for the two-finger tap.
var _two_moved := false
var _two_mid := Vector2.ZERO  # Between the two fingers, last seen.
var _down_at := 0  # When the first finger came down (msec).
var _last_tap_at := -100000  # The last single-finger tap: when and where, for double taps.
var _last_tap_pos := Vector2.ZERO
var _double_tap_at := Vector2(-1.0, -1.0)  # Where a double tap came down, while it's held.
var _quick_zoom := false  # That double tap is being dragged: zooming.
var _flinging := false
var _shot := ""  # The last frame() shot, and where it (and fit_shot) settled.
var _shot_distance := 0.0
var _shot_pan := Vector2.ZERO
var _spin_speed := 0.0  # Showcase: degrees per second of the glide after a flicked turn.
var _spinning := false

## Showcase: the board as a model to look at (My Board). See the class notes.
var showcase := false:
	set(value):
		showcase = value
		_spinning = false
		_flinging = false

## The part of the screen the board should fit in, in fractions of it (x, y, w, h); empty: all of
## it. fit_shot() uses it; a side panel's owner sets it.
var fit_room := Rect2()

## Returns true while the board holds a piece under the finger (dragging it), so the camera
## leaves that finger alone. Set by Game3D.
var touch_blocked := Callable()
var _trauma := 0.0
var _portrait := false
var _shift := Vector2.ZERO

## Moves the board's picture by a fraction of the screen (x right, y down), e.g. -0.15 to centre
## it in the room left of a side panel. Eased like the rest of the camera.
var screen_shift := Vector2.ZERO

## Simple view: the part of the screen the HUD leaves free, as margins in fractions of the screen
## (left, top, right, bottom). Its standard shot fits the whole board in there, centred.
var simple_margins := Vector4(0.03, 0.14, 0.03, 0.08):
	set(value):
		var at_home := simple and not _moved
		simple_margins = value
		if at_home:
			reset_view()

## Simple view: straight down on a flat board (orthographic), like a paper board. Switching snaps to
## its standard shot (or back to the usual one).
var simple := false:
	set(value):
		if value == simple:
			return
		simple = value
		_flinging = false
		if camera:
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL if value else Camera3D.PROJECTION_PERSPECTIVE
		reset_view()
		_yaw = _target_yaw
		_pitch = _target_pitch
		_distance = _target_distance
		_pan = _target_pan

## Menu backdrop: a slow cinematic orbit that ignores player input.
var attract := false:
	set(value):
		attract = value
		if not value:
			_yaw = wrapf(_yaw, -180.0, 180.0)
			reset_view()


func _ready() -> void:
	if camera == null:
		camera = get_node_or_null("Camera3D")
	_target_pitch = pitch_deg
	_target_distance = distance
	_pitch = _target_pitch
	_distance = _target_distance
	get_viewport().size_changed.connect(_fit_aspect)
	_fit_aspect()
	_apply(0.0)


## White looks up the board from +Z, black from -Z.
func set_side(side: String) -> void:
	_base_yaw = 0.0 if side == Ranks.WHITE else 180.0
	_target_yaw = 0.0
	_target_pan = Vector2.ZERO
	_yaw = _target_yaw


func reset_view() -> void:
	_flinging = false
	_target_yaw = 0.0
	_target_pitch = _home_pitch()
	_target_distance = _home_distance()
	_target_pan = _home_pan()


## Shop preview shots, so each kind of item is seen where it matters: "close" (your pieces up
## close), "toppers" (the spots beside your half), "half" (your half of the board), "sky" (your
## half and the air above it) and "wide" (the whole arena). Ends attract mode; input still works.
func frame(shot: String) -> void:
	attract = false
	_flinging = false
	_spinning = false
	_shot = shot
	_target_yaw = 0.0  # A board spun round (showcase) turns back to face you.
	match shot:
		"close":
			_target_pitch = -34.0
			_target_distance = 7.6
			_target_pan = Vector2(0.0, 2.7)
		"toppers":  # High enough that the spots behind the back row show whole (Toppers3D).
			_target_pitch = -46.0
			_target_distance = 12.0
			_target_pan = Vector2(0.0, 2.9)
		"decors":  # Your half and the table beside it, left and right (past max_distance: a still shot).
			_target_pitch = -54.0
			_target_distance = 25.0 if _portrait else 30.0  # Landscape: room for the locker beside it.
			_target_pan = Vector2(0.0, 3.6)
		"sky":
			_target_pitch = -30.0
			_target_distance = 14.5
			_target_pan = Vector2(0.0, 0.8)
		"wide":
			_target_pitch = -27.0
			_target_distance = 17.5
			_target_pan = Vector2.ZERO
		_:
			_target_pitch = -50.0
			_target_distance = 12.0
			_target_pan = Vector2(0.0, 1.8)
	# Portrait screens fit the board's width, so step back for the same framing.
	if _portrait:
		_target_distance *= 1.45
		_target_pitch = minf(_target_pitch, -40.0)
	fit_shot()


## Steps back from the shot frame() set (never closer) until what the shot is about fits in
## `fit_room` with a margin: the whole board for "wide", your half (with the toppers' spots behind
## it) for "half", "close", "sky" and "toppers" ("close" only steps back where the room is too
## narrow for your army, as beside a phone's locker), your half and the table beside it for
## "decors" (a 4:3 tablet's room beside the locker cut them off the screen). `fill` (a phone's
## small screen): it comes closer too, until that fills the room. What it settles on becomes the
## shot: showcase gestures zoom and move from there. Call it again after zooming a shot (zoom_by).
func fit_shot(fill := false) -> void:
	var points := _shot_points()
	if not points.is_empty() and fit_room.has_area() and not simple:
		var view := get_viewport().get_visible_rect().size
		var room := Rect2(fit_room.position * view, fit_room.size * view)
		room = room.grow(-minf(room.size.x, room.size.y) * FIT_MARGIN)
		var middle := room.get_center()
		for i in 12:  # Perspective: stepping back shrinks the near edge faster, so it takes a few tries.
			var box: Variant = _projected_box(points)
			if box == null:
				break
			var r := box as Rect2
			var off := middle.x - r.get_center().x
			if fill and absf(off) > 2.0:  # Filling: centred across the room first, so neither side stops it early.
				_target_pan.x -= off * _world_per_pixel()
				continue
			var over := maxf(maxf(middle.x - r.position.x, r.end.x - middle.x) / (room.size.x * 0.5),
				maxf(middle.y - r.position.y, r.end.y - middle.y) / (room.size.y * 0.5))
			if over <= 1.01 and (not fill or over >= 0.95 or _target_distance <= min_distance):
				break
			_target_distance = maxf(_target_distance * clampf(over, 0.6, 2.0), min_distance if fill else 0.0)
	_shot_distance = _target_distance
	_shot_pan = _target_pan


## The board points (rig space) a shot is about, from the viewer's side: the frame's corners at the
## table and at the pieces' height.
func _shot_points() -> Array[Vector3]:
	var half_w := SIMPLE_BOARD.x * 0.5
	var half_d := SIMPLE_BOARD.y * 0.5
	var near := 1.0 if is_zero_approx(_base_yaw) else -1.0  # The viewer's own half.
	var depth := Vector2.ZERO
	var height := 1.0
	match _shot:
		"wide":
			depth = Vector2(-half_d, half_d)
		"half", "close":
			depth = Vector2(0.0, half_d)
		"sky":
			depth = Vector2(0.0, half_d)
			height = 2.2
		"toppers":
			depth = Vector2(0.0, half_d + 1.2)
		"decors":  # The table beside your half, both sides (DecorLibrary.ZONES), with the decors' height.
			var zones: Rect2 = DecorLibrary.ZONES["L"].merge(DecorLibrary.ZONES["R"])
			half_w = maxf(absf(zones.position.x), absf(zones.end.x))
			depth = Vector2(0.0, zones.end.y)
			height = 1.5
		_:
			return []
	var points: Array[Vector3] = []
	for x: float in [-half_w, half_w]:
		for z: float in [depth.x, depth.y]:
			for y: float in [0.0, height]:
				points.append(Vector3(x, y, z * near))
	return points


## Where points (rig space) land on the screen with the camera at the target view, as a box; the
## camera itself doesn't move. Null when one is behind the camera.
## World units per screen pixel across the view at the pivot, for the target distance.
func _world_per_pixel() -> float:
	var view := get_viewport().get_visible_rect().size
	var half := _target_distance * tan(deg_to_rad(camera.fov) * 0.5)
	var half_w := half * (view.x / maxf(view.y, 1.0)) if camera.keep_aspect == Camera3D.KEEP_HEIGHT else half
	return 2.0 * half_w / maxf(view.x, 1.0)


func _projected_box(points: Array[Vector3]) -> Variant:
	var yaw := deg_to_rad(_base_yaw + _target_yaw)
	var lift := EYE_LIFT * clampf(inverse_lerp(LIFT_FROM_PITCH, max_pitch_deg, _target_pitch), 0.0, 1.0)
	var pivot := Vector3(_target_pan.x, lift, _target_pan.y).rotated(Vector3.UP, yaw)
	var eye := pivot + Vector3(0.0, 0.0, _target_distance).rotated(Vector3.RIGHT, deg_to_rad(_target_pitch)).rotated(Vector3.UP, yaw)
	var view_t := global_transform * Transform3D(Basis(), eye).looking_at(pivot, Vector3.UP)
	# The screen shift (camera.h_offset / v_offset, as _apply sets them for this distance).
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	var half := _target_distance * tan(deg_to_rad(camera.fov) * 0.5)
	var half_w := half * aspect if camera.keep_aspect == Camera3D.KEEP_HEIGHT else half
	var half_h := half if camera.keep_aspect == Camera3D.KEEP_HEIGHT else half / aspect
	view_t.origin += view_t.basis.x * (-screen_shift.x * 2.0 * half_w) + view_t.basis.y * (screen_shift.y * 2.0 * half_h)
	var projection := camera.get_camera_projection()
	var box := Rect2()
	for i in points.size():
		var p := view_t.affine_inverse() * (global_transform * points[i])
		if p.z > -0.01:
			return null
		var clip := projection * Vector4(p.x, p.y, p.z, 1.0)
		var at := Vector2((clip.x / clip.w * 0.5 + 0.5) * view.x, (0.5 - clip.y / clip.w * 0.5) * view.y)
		box = Rect2(at, Vector2.ZERO) if i == 0 else box.expand(at)
	return box


## The victory finale's shot: closer in on the winner's half (`own_half`: the viewer's), so the
## celebration fills the screen, phones included. Fingers can still move away from it.
func frame_celebration(own_half: bool) -> void:
	attract = false
	_flinging = false
	if simple:  # Simple view keeps its flat shot; the whole board is already in view.
		return
	_target_yaw = 0.0
	# The far half is looked down on more steeply, so the near pieces don't fill the foreground.
	_target_pitch = (-44.0 if _portrait else -36.0) if own_half else (-62.0 if _portrait else -56.0)
	_target_distance = 8.5 * (1.45 if _portrait else 1.0)
	_target_pan = Vector2(0.0, 2.4 if own_half else -3.0)


## Trauma-based shake; stacks up to 1.0 and decays.
func shake(strength := 0.5) -> void:
	_trauma = minf(1.0, _trauma + strength)


func _process(delta: float) -> void:
	_update_moved()
	if not attract:
		_step_touch(delta)
		_step_fling(delta)
		_step_spin(delta)
	if attract:
		_target_yaw += delta * 7.0
		_target_pitch = -40.0
		_target_distance = distance * 1.12 * (PORTRAIT_DISTANCE if _portrait else 1.0)
		_target_pan = Vector2.ZERO
	_apply(delta)


func _apply(delta: float) -> void:
	var w := 1.0 if delta <= 0.0 else 1.0 - exp(-smoothing * delta)
	_yaw = lerpf(_yaw, _target_yaw, w)
	_pitch = lerpf(_pitch, _target_pitch, w)
	_distance = lerpf(_distance, _target_distance, w)
	_pan = _pan.lerp(_target_pan, w)

	var yaw := deg_to_rad(_base_yaw + _yaw)
	var pivot := Vector3(_pan.x, _lift(), _pan.y).rotated(Vector3.UP, yaw)
	var offset := Vector3(0.0, 0.0, _distance)
	offset = offset.rotated(Vector3.RIGHT, deg_to_rad(_pitch)).rotated(Vector3.UP, yaw)
	camera.position = pivot + offset
	camera.look_at(global_transform * pivot, Vector3.UP)
	if simple:  # The flat view shows what the perspective one would at the look point.
		camera.size = 2.0 * _distance * tan(deg_to_rad(camera.fov) * 0.5)

	_trauma = maxf(0.0, _trauma - delta * 1.6)
	var amount := _trauma * _trauma
	# The screen shift as a sideways and upward slide of the camera, sized to the view at the pivot.
	_shift = _shift.lerp(screen_shift, w)
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	var half := _distance * tan(deg_to_rad(camera.fov) * 0.5)
	var half_w := half * aspect if camera.keep_aspect == Camera3D.KEEP_HEIGHT else half
	var half_h := half if camera.keep_aspect == Camera3D.KEEP_HEIGHT else half / aspect
	camera.h_offset = -_shift.x * 2.0 * half_w + randf_range(-1.0, 1.0) * 0.18 * amount
	camera.v_offset = _shift.y * 2.0 * half_h + randf_range(-1.0, 1.0) * 0.18 * amount


## Portrait screens (phones) fit the board's width instead of its height, from further back and
## a little more overhead so the whole board fits between the HUD's top and bottom bars.
func _fit_aspect() -> void:
	var size := get_viewport().get_visible_rect().size
	var was_portrait := _portrait
	_portrait = size.x < size.y
	camera.keep_aspect = Camera3D.KEEP_WIDTH if _portrait else Camera3D.KEEP_HEIGHT
	if _portrait != was_portrait and not attract:
		reset_view()


## How far the look point rises above the table at the current pitch (0 from LIFT_FROM_PITCH up).
func _lift() -> float:
	return EYE_LIFT * clampf(inverse_lerp(LIFT_FROM_PITCH, max_pitch_deg, _pitch), 0.0, 1.0)


func _home_distance() -> float:
	if simple:
		return _simple_size() * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)
	return distance * (PORTRAIT_DISTANCE if _portrait else 1.0)


## Where the standard shot looks: the board's middle, or in Simple view wherever puts the board in
## the middle of the free part of the screen.
func _home_pan() -> Vector2:
	if not simple:
		return Vector2.ZERO
	var size := _simple_size()
	var aspect := _aspect()
	var seen := Vector2(size, size / aspect) if _portrait else Vector2(size * aspect, size)
	var m := simple_margins
	return -Vector2((m.x - m.z) * 0.5 * seen.x, (m.y - m.w) * 0.5 * seen.y)


## Simple view's standard shot: how much it shows across (portrait) or top to bottom (landscape) for
## the whole board to fit in the free part of the screen.
func _simple_size() -> float:
	var aspect := _aspect()
	var m := simple_margins
	var free := Vector2(maxf(0.3, 1.0 - m.x - m.z), maxf(0.3, 1.0 - m.y - m.w))
	if _portrait:
		return maxf(SIMPLE_BOARD.x / free.x, SIMPLE_BOARD.y * aspect / free.y)
	return maxf(SIMPLE_BOARD.y / free.y, SIMPLE_BOARD.x / (aspect * free.x))


func _aspect() -> float:
	var view := get_viewport().get_visible_rect().size
	return view.x / maxf(view.y, 1.0)


func _home_pitch() -> float:
	if simple:
		return SIMPLE_PITCH
	return PORTRAIT_PITCH if _portrait else pitch_deg


## How close and how far the camera may go (Simple view's range follows its standard shot).
func _zoom_range() -> Vector2:
	if simple:
		return SIMPLE_ZOOM * _home_distance()
	if showcase:  # A fitted (or far) shot is as far out as it goes: a pinch never jumps in from it.
		return Vector2(min_distance, maxf(max_distance, _shot_distance * 1.1))
	return Vector2(min_distance, max_distance)


func _unhandled_input(event: InputEvent) -> void:
	if attract:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
		return
	if event is InputEventScreenDrag:
		if _touches.has(event.index):
			_touches[event.index] = event.position
		return

	if event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return  # A finger: handled by the touch events above.
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_orbiting = event.pressed
				if event.pressed and event.double_click:
					_zoom_at(TAP_ZOOM, event.position)
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				_panning = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				_zoom_at(0.9, event.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_at(1.1, event.position)
		if event.pressed:
			_press_at = event.position
			_drag_live = false
	elif event is InputEventMouseMotion:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if not _drag_live and event.position.distance_to(_press_at) < DEAD_ZONE_PX:
			return  # Small movements stay clicks (select, move) instead of nudging the camera.
		_drag_live = true
		if _orbiting and not simple:
			_target_yaw -= event.relative.x * orbit_sensitivity
			if not showcase:  # A showcased board turns all the way round.
				_target_yaw = clampf(_target_yaw, -yaw_limit_deg, yaw_limit_deg)
			_target_pitch = clampf(_target_pitch - event.relative.y * orbit_sensitivity, min_pitch_deg, max_pitch_deg)
		elif _panning or _orbiting:  # Simple view: any drag moves the board.
			_pan_by(event.relative)
	elif event is InputEventMagnifyGesture:
		_zoom(1.0 / event.factor)
	elif event is InputEventPanGesture:
		_pan_by(-event.delta * 8.0)


func _on_touch(event: InputEventScreenTouch) -> void:
	var now := Time.get_ticks_msec()
	if event.pressed:
		_touches[event.index] = event.position
		_touch_prev[event.index] = event.position
		_touch_start[event.index] = event.position
		_flinging = false  # A finger on a gliding (or spinning) board catches it.
		_spinning = false
		_velocity = Vector2.ZERO
		_spin_speed = 0.0
		if _touches.size() >= 2:
			_gesture_live = true  # Two fingers always move the camera.
			_settle()
			_two_mode = ""
			_twist = 0.0
			_rotating = false
			_two_down_at = now
			_two_moved = false
			_double_tap_at = Vector2(-1.0, -1.0)
			_quick_zoom = false
		else:
			_down_at = now
			var double := now - _last_tap_at < DOUBLE_TAP_MS and event.position.distance_to(_last_tap_pos) < DOUBLE_TAP_PX
			if double and not _blocked():
				_double_tap_at = event.position  # Zooms in on release, or zooms while dragged.
				_quick_zoom = false
				_last_tap_at = -100000
		return
	var was_two := _touches.size() >= 2
	var start: Vector2 = _touch_start.get(event.index, event.position)
	_touches.erase(event.index)
	_touch_prev.erase(event.index)
	_touch_start.erase(event.index)
	_two_mode = ""
	if was_two:
		if not _two_moved and now - _two_down_at < TAP_MS and not _blocked():
			_zoom_at(1.0 / TAP_ZOOM, _two_mid)  # Two-finger tap: zoom out.
			_two_moved = true  # Once per tap, whichever finger lifts first.
			# The finger still down is just lifting too: it mustn't drag (and undo the zoom) or
			# count as a tap of its own.
			_gesture_live = false
			_down_at = -100000
			for index: int in _touches:
				_touch_start[index] = _touches[index]
	elif _touches.is_empty():
		if _double_tap_at.x >= 0.0:
			if not _quick_zoom and not _blocked():
				_zoom_at(TAP_ZOOM, _double_tap_at)
		elif not _gesture_live and now - _down_at < TAP_MS and event.position.distance_to(start) < DEAD_ZONE_PX:
			_last_tap_at = now  # A tap: the first half of a possible double tap.
			_last_tap_pos = event.position
		_double_tap_at = Vector2(-1.0, -1.0)
		_quick_zoom = false
	if _touches.is_empty():
		if showcase and not simple:  # A flicked turn spins on; nothing glides away.
			_spinning = _gesture_live and not was_two and absf(_spin_speed) > SPIN_MIN_SPEED
		else:
			_flinging = _gesture_live and _velocity.length() > FLING_MIN_SPEED
		_gesture_live = false
		_spring_back()
	else:
		for index: int in _touches:  # The finger left behind carries on from where it is.
			_touch_prev[index] = _touches[index]


## One gesture step per frame, from every finger's movement since the last step, so pinch, pan
## and twist combine smoothly instead of reacting to each finger's events in turn.
func _step_touch(delta: float) -> void:
	if _touches.is_empty():
		return
	var ids: Array = _touches.keys()
	if _blocked():
		_gesture_live = false
		for index: int in ids:
			_touch_prev[index] = _touches[index]
		return
	if ids.size() == 1:
		var only: int = ids[0]
		if _double_tap_at.x >= 0.0:  # Double-tap, hold and drag: down zooms in, up zooms out.
			var now_at: Vector2 = _touches[only]
			if not _quick_zoom:
				if absf(now_at.y - (_touch_start[only] as Vector2).y) < DEAD_ZONE_PX:
					return
				_quick_zoom = true
				_gesture_live = true
				_settle()
				_touch_prev[only] = now_at
				return
			var step: float = now_at.y - (_touch_prev[only] as Vector2).y
			_drag_points(_double_tap_at, _double_tap_at, exp(-step * QUICK_ZOOM_PER_PX), 0.0, 0.0)
			_velocity = Vector2.ZERO
			_touch_prev[only] = now_at
			return
		if not _gesture_live:
			if (_touches[only] as Vector2).distance_to(_touch_start[only]) < DEAD_ZONE_PX:
				return  # Still a tap.
			_gesture_live = true
			_settle()
			_touch_prev[only] = _touches[only]  # Start from here, so the board doesn't jump.
			return
		if showcase and not simple:
			_turn_by((_touches[only] as Vector2) - (_touch_prev[only] as Vector2), delta)
		else:
			_drag_points(_touch_prev[only], _touches[only], 1.0, 0.0, delta)
	else:
		var a0: Vector2 = _touch_prev[ids[0]]
		var b0: Vector2 = _touch_prev[ids[1]]
		var a1: Vector2 = _touches[ids[0]]
		var b1: Vector2 = _touches[ids[1]]
		_two_mid = (a1 + b1) * 0.5
		for index: int in ids:
			if (_touches[index] as Vector2).distance_to(_touch_start[index]) > DEAD_ZONE_PX:
				_two_moved = true
		if _two_mode == "":
			# The last positions stay put until the gesture is decided, so a0/b0 are where the
			# fingers started and nothing they did is lost. Simple view never tilts.
			_two_mode = "free" if simple else _pick_two_mode(a1 - a0, b1 - b0)
			if _two_mode == "":
				return
		if _two_mode == "tilt":
			_pitch = clampf(_pitch - ((a1.y - a0.y) + (b1.y - b0.y)) * 0.5 * TILT_PER_PX, min_pitch_deg, max_pitch_deg)
			_target_pitch = _pitch
			_apply(0.0)
			for index: int in ids:
				_touch_prev[index] = _touches[index]
			return
		var zoom := 1.0
		if a0.distance_to(b0) > 1.0 and a1.distance_to(b1) > 1.0:
			zoom = a0.distance_to(b0) / a1.distance_to(b1)
		var turn := 0.0 if simple else rad_to_deg(wrapf((b1 - a1).angle() - (b0 - a0).angle(), -PI, PI))
		if not _rotating:  # Turning starts once the twist is clear, from where it crossed the line.
			_twist += turn
			turn = 0.0
			if absf(_twist) > ROTATE_START_DEG:
				_rotating = true
				turn = signf(_twist) * (absf(_twist) - ROTATE_START_DEG)
		_drag_points((a0 + b0) * 0.5, (a1 + b1) * 0.5, zoom, turn, delta)
	for index: int in ids:
		_touch_prev[index] = _touches[index]


## Decides what a two-finger gesture does once the fingers have travelled a little (`ta` and `tb`
## since they came down): both sliding up
## or down together (side by side, same direction, spread unchanged) tilts; anything else is the
## usual pinch, pan and twist. "" while still undecided.
func _pick_two_mode(ta: Vector2, tb: Vector2) -> String:
	if maxf(ta.length(), tb.length()) < TWO_FINGER_DECIDE_PX:
		return ""
	var vertical := absf(ta.y) > absf(ta.x) * 1.4 and absf(tb.y) > absf(tb.x) * 1.4
	var together := signf(ta.y) == signf(tb.y) and minf(absf(ta.y), absf(tb.y)) > maxf(absf(ta.y), absf(tb.y)) * 0.45
	return "tilt" if vertical and together else "free"


## Moves the camera so the board point that was under `from` ends up under `to`, after zooming by
## `zoom` and turning by `turn` degrees. Applied at once (no smoothing): the board follows the
## fingers exactly.
func _drag_points(from: Vector2, to: Vector2, zoom: float, turn: float, delta: float) -> void:
	var anchor: Variant = _ground(from)
	var limits := _zoom_range()
	_distance = clampf(_distance * zoom, limits.x * (1.0 - GIVE), limits.y * (1.0 + GIVE))
	_yaw = wrapf(_yaw - turn, -180.0, 180.0)  # Fingers turn the board all the way round.
	_target_distance = _distance
	_target_yaw = _yaw
	_apply(0.0)
	var landed: Variant = _ground(to)
	if anchor == null or landed == null:
		return
	var before := _pan
	_pan = _clamp_pan(_pan + _to_pan((anchor as Vector3) - (landed as Vector3)), PAN_GIVE)
	_target_pan = _pan
	_apply(0.0)
	if delta > 0.0:  # Smoothed speed for the glide after release.
		_velocity = _velocity.lerp((_pan - before) / delta, 0.35)


## Showcase: a one-finger drag turns the board (sideways) and tilts it (up and down), at once.
func _turn_by(moved: Vector2, delta: float) -> void:
	var turn := moved.x * SPIN_PER_PX
	_yaw = wrapf(_yaw - turn, -180.0, 180.0)
	_target_yaw = _yaw
	_pitch = clampf(_pitch - moved.y * SPIN_TILT_PER_PX, min_pitch_deg, max_pitch_deg)
	_target_pitch = _pitch
	_apply(0.0)
	if delta > 0.0:  # Smoothed speed for the spin after release.
		_spin_speed = lerpf(_spin_speed, -turn / delta, 0.35)


## A flicked showcase board spins on and slows down.
func _step_spin(delta: float) -> void:
	if not _spinning:
		return
	_yaw = wrapf(_yaw + _spin_speed * delta, -180.0, 180.0)
	_target_yaw = _yaw
	_spin_speed *= exp(-SPIN_FRICTION * delta)
	if absf(_spin_speed) < 4.0:
		_spinning = false


## A flicked board glides on and slows down.
func _step_fling(delta: float) -> void:
	if not _flinging:
		return
	var before := _pan
	_pan = _clamp_pan(_pan + _velocity * delta)
	_target_pan = _pan
	_velocity *= exp(-FLING_FRICTION * delta)
	if (_pan - before).length() < 0.0005 or _velocity.length() < 0.05:
		_flinging = false


## The board point (on the table plane, in rig space) under a screen position, or null.
func _ground(screen_pos: Vector2) -> Variant:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return null
	var hit := from + dir * (-from.y / dir.y)
	return global_transform.affine_inverse() * hit


## A board-space shift as a change of the pan offset (which is measured along the view's yaw).
func _to_pan(shift: Vector3) -> Vector2:
	var local := shift.rotated(Vector3.UP, -deg_to_rad(_base_yaw + _yaw))
	return Vector2(local.x, local.z)


func _clamp_pan(pan: Vector2, give := 0.0, at_distance := -1.0) -> Vector2:
	if showcase and not simple:
		# Around the shot's own look point, and only as far as the zoom allows: none at the shot's
		# distance, all of the pan limits closest in. Zooming back out brings the board home.
		var zoomed := 1.0
		if _shot_distance > min_distance:
			zoomed = clampf(inverse_lerp(_shot_distance, min_distance, _distance if at_distance < 0.0 else at_distance), 0.0, 1.0)
		var room := pan_limit * zoomed + Vector2.ONE * give
		return _shot_pan + (pan - _shot_pan).clamp(-room, room)
	var limit := pan_limit + Vector2.ONE * give
	return Vector2(clampf(pan.x, -limit.x, limit.x), clampf(pan.y, -limit.y, limit.y))


## Fingers lifted past a limit: ease back inside (the smoothing in _apply animates it). Targets
## already inside (e.g. a tap's zoom) are left alone.
func _spring_back() -> void:
	_target_distance = clampf(_target_distance, _zoom_range().x, _zoom_range().y)
	_target_pan = _clamp_pan(_target_pan, 0.0, _target_distance)


## Catches up with any smoothing still in flight, so touch steps start from what's on screen.
func _settle() -> void:
	_target_yaw = _yaw
	_target_pitch = _pitch
	_target_distance = _distance
	_target_pan = _pan


func _blocked() -> bool:
	return touch_blocked.is_valid() and bool(touch_blocked.call())


## Zooms the current shot in (factor < 1) or out, within the limits.
func zoom_by(factor: float) -> void:
	_zoom(factor)


func _zoom(factor: float) -> void:
	_target_distance = clampf(_target_distance * factor, _zoom_range().x, _zoom_range().y)


## Zooms toward the board point under `screen_pos`, so it stays under the cursor (or fingers).
func _zoom_at(factor: float, screen_pos: Vector2) -> void:
	var before := _target_distance
	_zoom(factor)
	var applied := _target_distance / before
	if is_equal_approx(applied, 1.0):
		return
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return
	var hit := from + dir * (-from.y / dir.y)
	var local := global_transform.affine_inverse() * hit
	var yaw := deg_to_rad(_base_yaw + _yaw)
	var pivot := Vector3(_target_pan.x, 0.0, _target_pan.y).rotated(Vector3.UP, yaw)
	var shift := ((local - pivot) * (1.0 - applied)).rotated(Vector3.UP, -yaw)
	_target_pan = _clamp_pan(_target_pan + Vector2(shift.x, shift.z), 0.0, _target_distance)


## Whether the view is away from the standard shot (for the HUD's Reset view button).
func is_moved() -> bool:
	return _moved


func _update_moved() -> void:
	var moved := not attract and (absf(_target_yaw) > 2.0 or absf(_target_pitch - _home_pitch()) > 2.0
		or absf(_target_distance - _home_distance()) > 0.3 or (_target_pan - _home_pan()).length() > 0.2)
	if moved != _moved:
		_moved = moved
		view_moved.emit(moved)


func _pan_by(relative: Vector2) -> void:
	var units_per_pixel := _distance * 0.0016
	_target_pan = _clamp_pan(_target_pan - relative * units_per_pixel, 0.0, _target_distance)
