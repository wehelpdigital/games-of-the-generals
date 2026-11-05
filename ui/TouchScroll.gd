class_name TouchScroll
extends Node
## Drag-to-scroll that works wherever a finger lands, the same in every scroll box. Godot's
## ScrollContainer scrolls by dragging only when the press reaches it, and most of what fills a
## list stops it on the way: cards (PanelContainer), buttons, powerup cards and other controls with
## their own input, text fields, sliders. So a drag worked or not depending on where it started
## (the middle of a dialog often didn't). TouchScroll watches touches before the controls do
## (_input): once a finger has moved DEADZONE px it finds the scroll boxes under where it went
## down (whatever control is there), takes the innermost one that can move that way (vertical or
## horizontal, so a row of chips scrolls sideways inside a page that scrolls down), moves it with
## the finger and lets it glide on release. The control the finger went down on gets Godot's
## NOTIFICATION_SCROLL_BEGIN (buttons let go of the press) and none of the drag's moves; a tap
## (under DEADZONE) goes to the controls as before. Godot's own drag-scrolling is switched off
## (its dead zone set out of reach), so the two never fight; the mouse wheel and scroll bars are
## untouched. Controls that drag things themselves (the toppers map) set the meta "own_drags".
##
##     TouchScroll.install(get_tree())  # Once, from the main scene.

const TAP_SLOP := 12.0  ## How far a finger may wander between press and release and still tap.
## How far a finger moves before the drag scrolls (and cancels the press it started on): a tap's
## jitter stays a tap.
const DEADZONE := 10.0
const BUILT_IN_OFF := 1000000  ## Godot's own drag dead zone: never reached, TouchScroll scrolls.
const GLIDE_DECAY := 3.2  ## How quickly a flung list slows down (exponential, per second).
const GLIDE_STOP := 40.0  ## Glides end below this speed (px a second).
const FLING_WINDOW := 100  ## The last milliseconds of a drag that set the fling's speed.

static var _instance: TouchScroll

var _down := Vector2.INF  # Where the finger went down (INF: no touch being followed).
var _scroll: ScrollContainer  # What this drag moves, once it's past the dead zone.
var _vertical := true
var _anchor := Vector2.ZERO  # Where the finger was when the scrolling began...
var _start := 0.0  # ...and the scroll position then.
var _samples: Array = []  # [msec, position] of the drag's last moves, for the fling.
var _glide := 0.0  # Speed of the glide after a fling (px a second along the scroll's axis).
var _glide_scroll: ScrollContainer
var _glide_at := 0.0


static func install(tree: SceneTree) -> void:
	if is_instance_valid(_instance):
		return
	_instance = TouchScroll.new()
	_instance.name = "TouchScroll"
	_instance.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_instance)
	tree.node_added.connect(_on_node_added)
	for node: Node in tree.root.find_children("*", "ScrollContainer", true, false):
		_check(node)


## Calls `action` when `control` is tapped: pressed and let go in about the same place, and not
## the start of a drag that scrolled. Drags scroll the list it sits in.
static func on_tap(control: Control, action: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_PASS
	var forget := func() -> void:  # The list scrolled: this press isn't a tap.
		if is_instance_valid(control):
			control.remove_meta("tap_from")
	control.gui_input.connect(func(event: InputEvent) -> void:
		if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
			return
		var scroll := scroll_above(control)
		if event.pressed:
			control.set_meta("tap_from", event.global_position)
			if scroll and not scroll.scroll_started.is_connected(forget):
				scroll.scroll_started.connect(forget)
			return
		if scroll and scroll.scroll_started.is_connected(forget):
			scroll.scroll_started.disconnect(forget)
		if control.has_meta("tap_from"):
			var from: Vector2 = control.get_meta("tap_from")
			control.remove_meta("tap_from")
			if from.distance_to(event.global_position) < TAP_SLOP:
				if UIRoot.current:
					UIRoot.current.tap_loader.tap(action, control)
				else:
					action.call())


## The nearest scroll box `control` sits in (within its own layer), or null.
static func scroll_above(control: Control) -> ScrollContainer:
	var node := control.get_parent()
	while node is Control:
		if node is ScrollContainer:
			return node
		if (node as Control).top_level:
			return null
		node = node.get_parent()
	return null


## The control a press at `point` (viewport coordinates) lands on, as Godot's GUI finds it: the
## last-drawn visible control there that doesn't ignore the mouse. Searches the UI (UIRoot).
static func control_at(point: Vector2) -> Control:
	var layer: Node = UIRoot.current
	if layer == null:
		return null
	point = SafeArea.to_layer(point)  # The UI layer sits at the safe area's corner.
	for i in range(layer.get_child_count() - 1, -1, -1):
		var child := layer.get_child(i) as Control
		if child:
			var hit := _hit(child, point)
			if hit:
				return hit
	return null


static func _hit(c: Control, point: Vector2) -> Control:
	if not c.visible:
		return null
	var inside := c.get_global_rect().has_point(point)
	if not inside and (c.clip_contents or c is Container):
		return null  # Clipped, or a container (it keeps its children inside it): nothing here.
	for i in range(c.get_child_count() - 1, -1, -1):
		var child := c.get_child(i) as Control
		if child:
			var hit := _hit(child, point)
			if hit:
				return hit
	return c if inside and c.mouse_filter != Control.MOUSE_FILTER_IGNORE else null


static func _on_node_added(node: Node) -> void:
	if node is ScrollContainer:
		_check.call_deferred(node)


static func _check(node: Variant) -> void:  # Untyped: the node may be freed before this deferred call.
	if not is_instance_valid(node) or not (node as Node).is_inside_tree():
		return
	var scroll := node as ScrollContainer
	if scroll.get_window() == scroll.get_tree().root:  # Popups' own lists keep Godot's dragging.
		scroll.scroll_deadzone = BUILT_IN_OFF


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed:
			_stop_glide()
			_scroll = null
			_down = button.position if _is_touch(button) else Vector2.INF
		else:
			if _scroll != null:
				_fling()
			_scroll = null
			_down = Vector2.INF
	elif event is InputEventMouseMotion and _down != Vector2.INF:
		var motion := event as InputEventMouseMotion
		if not (motion.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_down = Vector2.INF  # The release went missing: this isn't a drag any more.
			return
		if _scroll == null:
			if motion.position.distance_to(_down) < DEADZONE:
				return  # Still a tap.
			_take(motion.position)
			if _scroll == null:
				_down = Vector2.INF  # Nothing here scrolls that way: the controls have this drag.
				return
		_follow(motion.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _scroll != null:
		get_viewport().set_input_as_handled()  # The same drag as touch events: ours too.


func _process(delta: float) -> void:
	if not is_instance_valid(_glide_scroll) or not _glide_scroll.is_visible_in_tree() or absf(_glide) < GLIDE_STOP:
		_stop_glide()
		return
	_glide_at += _glide * delta
	_glide *= exp(-GLIDE_DECAY * delta)
	var landed := _set_position(_glide_scroll, _glide_at)
	if not is_equal_approx(landed, _glide_at):
		_stop_glide()  # Reached the top or the bottom.


## Touch screens (and a phone's emulated mouse): a desktop mouse drags nothing.
func _is_touch(event: InputEvent) -> bool:
	return event.device == InputEvent.DEVICE_ID_EMULATION or DisplayServer.is_touchscreen_available()


## The finger has moved past the dead zone: picks the scroll box to move, if any.
func _take(point: Vector2) -> void:
	var moved := point - _down
	_vertical = absf(moved.y) >= absf(moved.x)
	var hit := control_at(_down)
	var chain: Array[ScrollContainer] = []
	var node: Node = hit
	while node is Control:
		if node.has_meta("own_drags"):
			return  # It drags things itself (the toppers map).
		if node is ScrollContainer:
			chain.append(node)
		node = node.get_parent()
	var pick: ScrollContainer = null
	for scroll: ScrollContainer in chain:  # The innermost first.
		if not _scrolls(scroll):
			continue
		if pick == null:
			pick = scroll  # The innermost that scrolls this way at all...
		if _can_move(scroll, -(moved.y if _vertical else moved.x)):
			pick = scroll  # ...or, better, the innermost that can still move this way.
			break
	if pick == null:
		return
	_scroll = pick
	_anchor = point
	_start = _position(pick)
	_samples = [[Time.get_ticks_msec(), _start]]
	for scroll: ScrollContainer in chain:
		scroll.scroll_started.emit()  # Rows waiting for a tap (on_tap) let it go.
		if scroll == pick:
			break
	pick.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)  # Buttons let go of the press.


func _follow(point: Vector2) -> void:
	var moved := (point - _anchor).y if _vertical else (point - _anchor).x
	var now := Time.get_ticks_msec()
	_samples.append([now, _set_position(_scroll, _start - moved)])
	while _samples.size() > 2 and now - int(_samples[0][0]) > FLING_WINDOW:
		_samples.pop_front()


## Let go while moving: the list glides on, slowing down.
func _fling() -> void:
	var now := Time.get_ticks_msec()
	var first: Array = _samples[0]
	var last: Array = _samples[-1]
	var seconds := (int(last[0]) - int(first[0])) / 1000.0
	if seconds <= 0.0 or now - int(last[0]) > FLING_WINDOW:
		return  # Held still before letting go: no glide.
	_glide = (float(last[1]) - float(first[1])) / seconds
	_glide_scroll = _scroll
	_glide_at = float(last[1])
	set_process(true)


func _stop_glide() -> void:
	if is_instance_valid(_glide_scroll) and absf(_glide) > 0.0:
		_glide_scroll.scroll_ended.emit()
	_glide = 0.0
	_glide_scroll = null
	set_process(false)


func _ready() -> void:
	set_process(false)


func _bar(scroll: ScrollContainer) -> ScrollBar:
	return scroll.get_v_scroll_bar() if _vertical else scroll.get_h_scroll_bar()


func _scrolls(scroll: ScrollContainer) -> bool:
	var mode := scroll.vertical_scroll_mode if _vertical else scroll.horizontal_scroll_mode
	var bar := _bar(scroll)
	return mode != ScrollContainer.SCROLL_MODE_DISABLED and scroll.is_visible_in_tree() and bar.max_value - bar.page > 0.5


## Whether `scroll` has room to move by `amount` (positive: further down or right).
func _can_move(scroll: ScrollContainer, amount: float) -> bool:
	var bar := _bar(scroll)
	return bar.value < bar.max_value - bar.page - 0.5 if amount > 0.0 else bar.value > 0.5


func _position(scroll: ScrollContainer) -> float:
	return _bar(scroll).value


## Scrolls to `at` (within the content) and returns where it got to.
func _set_position(scroll: ScrollContainer, at: float) -> float:
	var bar := _bar(scroll)
	var clamped := clampf(at, 0.0, maxf(0.0, bar.max_value - bar.page))
	if _vertical:
		scroll.scroll_vertical = roundi(clamped)
	else:
		scroll.scroll_horizontal = roundi(clamped)
	return clamped
