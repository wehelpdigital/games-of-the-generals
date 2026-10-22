class_name TouchScroll
extends RefCounted
## Drag-to-scroll wherever the finger lands. Godot's ScrollContainer scrolls by dragging its
## content (with a glide), but only drags that reach it: buttons, cards (PanelContainer), panels and
## plain controls stop pointer events by default, so a drag that started on one did nothing and
## lists of buttons felt stuck on phones. Inside a scroll box those controls pass the events on
## (MOUSE_FILTER_PASS): a tap still presses them, and a drag past the scroll box's dead zone
## (DEADZONE, so a tap's jitter stays a tap) scrolls instead (Godot then cancels the press). Controls that read drags or typing themselves
## (text fields, sliders, item lists, scripts with their own _gui_input, controls something
## listens to with gui_input) keep stopping events. Rows that open something when tapped use
## on_tap(), which ignores taps on the buttons inside them.
##
##     TouchScroll.install(get_tree())  # Once, from the main scene.

const TAP_SLOP := 12.0  ## How far a finger may wander between press and release and still tap.
## How far a drag goes before a scroll box scrolls (and cancels the press it started on). Godot's
## default is 0, so a finger's jitter during a tap would scroll and cancel it.
const DEADZONE := 10
## Controls that read drags or typing themselves.
const KEEP := ["LineEdit", "TextEdit", "Range", "ItemList", "Tree", "GraphEdit", "TabBar"]

static var _claim_frame := -1  # The frame and place of the last press or release a button took.
static var _claim_at := Vector2.INF


static func install(tree: SceneTree) -> void:
	if tree.node_added.is_connected(_on_node_added):
		return
	tree.node_added.connect(_on_node_added)
	for node: Node in tree.root.find_children("*", "Control", true, false):
		_check(node as Control)


## Calls `action` when `control` is tapped: pressed and let go in about the same place, not on a
## button inside it, and not the start of a drag that scrolled. Drags scroll the list it sits in.
static func on_tap(control: Control, action: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_PASS
	var forget := func() -> void:  # The list scrolled: this press isn't a tap.
		if is_instance_valid(control):
			control.remove_meta("tap_from")
	control.gui_input.connect(func(event: InputEvent) -> void:
		if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) or claimed(event):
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
				action.call())


## True when a button inside the control that got `event` took it (pressed or released on it), so
## a row that listens for taps leaves it to the button.
static func claimed(event: InputEvent) -> bool:
	return event is InputEventMouseButton and _claim_frame == Engine.get_process_frames() \
		and (event as InputEventMouseButton).global_position.is_equal_approx(_claim_at)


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


static func _on_node_added(node: Node) -> void:
	if node is Control:
		_check.call_deferred(node)  # After its builder has set its filter and hooked up its signals.


static func _check(node: Variant) -> void:  # Untyped: the node may be freed before this deferred call.
	if not is_instance_valid(node):
		return
	if node is ScrollContainer and (node as ScrollContainer).scroll_deadzone == 0:
		(node as ScrollContainer).scroll_deadzone = DEADZONE
	var c := node as Control
	if not c.is_inside_tree() or c.mouse_filter != Control.MOUSE_FILTER_STOP:
		return
	if c is ScrollContainer or _reads_input(c) or scroll_above(c) == null:
		return
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	if c is BaseButton and not c.gui_input.is_connected(_claim):
		c.gui_input.connect(_claim)


static func _reads_input(c: Control) -> bool:
	for kind: String in KEEP:
		if c.is_class(kind):
			return true
	if c is RichTextLabel and (c as RichTextLabel).selection_enabled:
		return true
	if c.get_script() != null and c.has_method("_gui_input"):
		return true
	return not c.gui_input.get_connections().is_empty()


static func _claim(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_claim_frame = Engine.get_process_frames()
		_claim_at = (event as InputEventMouseButton).global_position
