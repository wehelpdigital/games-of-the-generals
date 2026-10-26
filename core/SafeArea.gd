class_name SafeArea
extends RefCounted
## Keeps the interface clear of notches, punch-hole cameras and rounded screen corners. The Android
## and iOS apps run full screen (immersive), so the 3D board fills the whole display, but a button
## there could sit under a camera cutout or be clipped by a rounded corner.
##
## How: UIRoot's CanvasLayer is moved to the safe rectangle's corner (`fit_layer`) and its root
## control is the safe rectangle's size, so every screen, dialog and toast lays out inside it, and
## a control's global position is still in the same coordinates its screen lays out in. Layout code
## asks size() for the room it has (not the viewport's size, which is the whole display). Full-screen
## backgrounds call bleed() to still reach the edges of the display (a dialog's dimming, the shop's
## page colour). Input handlers that get viewport positions (_input) map them with to_layer().
##
## Where the insets come from:
## - Android and iOS: DisplayServer.get_display_safe_area() (window pixels; in immersive mode
##   Android reports the display cutout there), and on a long landscape phone at least
##   ROUND_CORNER_DP at the left and right ends for rounded corners, which Godot doesn't report.
## - Tests: the user argument --safe-inset=L,T,R,B (window pixels) or simulate() fakes a cutout.
## - Everywhere else (desktop, the web build): none.

signal changed
signal panned  ## The keyboard pan moved (fitted layers follow).

## Room kept at both short ends of a landscape phone for its rounded corners: with the screens' own
## margins, a corner button stays inside a ~45 dp corner radius. Only on phones of 18:9 and longer
## (ROUND_CORNER_ASPECT): their displays have rounded corners; 16:9 phones and tablets have square or
## barely rounded ones, and the narrowest 16:9 screens need every pixel.
const ROUND_CORNER_DP := 8.0
const ROUND_CORNER_ASPECT := 1.9
## Re-checked this often on phones (the cutout moves to the other side when the phone turns over;
## the viewport's size doesn't change then).
const POLL_SECONDS := 0.5

## The insets in UI pixels (the root viewport's canvas coordinates): left, top, right, bottom.
static var insets := Vector4.ZERO
## How far fitted layers are moved up (UI pixels) so a text field shows above the on-screen keyboard
## (UIRoot.follow_keyboard). 0 normally.
static var pan := 0.0
static var _simulated := Vector4(-1, -1, -1, -1)  # Window pixels; x < 0: not simulated.
static var _arg_read := false
static var _signals: SafeArea


static func signals() -> SafeArea:
	if _signals == null:
		_signals = SafeArea.new()
	return _signals


## Pretends the display has these insets (window pixels: left, top, right, bottom), for tests.
## Vector4(-1, -1, -1, -1) goes back to the real ones.
static func simulate(window_insets: Vector4, tree: SceneTree = null) -> void:
	_arg_read = true
	_simulated = window_insets
	if tree:
		apply(tree)


## Works the insets out for the current window and emits `changed` when they moved. UIRoot calls it
## on every resize and, on phones, every POLL_SECONDS.
static func apply(tree: SceneTree) -> void:
	var window := tree.root
	var px := _window_insets(window)
	var view := window.get_visible_rect().size
	var k := view / Vector2(maxi(window.size.x, 1), maxi(window.size.y, 1))  # UI px per window px.
	var next := Vector4(ceilf(px.x * k.x), ceilf(px.y * k.y), ceilf(px.z * k.x), ceilf(px.w * k.y))
	if next.is_equal_approx(insets):
		return
	insets = next
	signals().changed.emit()


## The safe rectangle in UI pixels, in the root viewport's canvas coordinates.
static func rect(node: Node = null) -> Rect2:
	var view := _view(node)
	return Rect2(insets.x, insets.y, maxf(view.x - insets.x - insets.z, 1.0), maxf(view.y - insets.y - insets.w, 1.0))


## The room the interface has, in UI pixels: the viewport's size less the insets. Layout code uses
## this where it would use get_viewport().get_visible_rect().size.
static func size(node: Node = null) -> Vector2:
	return rect(node).size


## The whole display (insets included) in the coordinates of controls under a layer that fit_layer()
## moved: what is on screen, for culling and hover room.
static func display_rect(node: Node = null) -> Rect2:
	return Rect2(-Vector2(insets.x, insets.y), _view(node))


## Moves fitted layers up by `value` UI pixels (0 puts them back).
static func set_pan(value: float) -> void:
	if is_equal_approx(value, pan):
		return
	pan = value
	signals().panned.emit()


static func has_insets() -> bool:
	return insets != Vector4.ZERO


## Moves `layer` to the safe rectangle's corner and sizes `root` (a full-rect control on it) to the
## rectangle, now and whenever the insets change.
static func fit_layer(layer: CanvasLayer, root: Control) -> void:
	var fit := func() -> void:
		if not is_instance_valid(layer) or not is_instance_valid(root):
			return
		layer.offset = Vector2(insets.x, insets.y - pan)
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.offset_left = 0.0
		root.offset_top = 0.0
		root.offset_right = -(insets.x + insets.z)
		root.offset_bottom = -(insets.y + insets.w)
	fit.call()
	_follow(root, fit, signals().panned)


## Stretches `control` (anchored to the whole of a parent that fills the safe rectangle) past the
## insets to the display's edges: full-screen backgrounds, a dialog's dimming.
static func bleed(control: Control) -> void:
	control.set_meta("safe_bleed", true)  # Layout audits expect it past the safe area's edges.
	var fit := func() -> void:
		if not is_instance_valid(control):
			return
		control.set_anchors_preset(Control.PRESET_FULL_RECT)
		control.offset_left = -insets.x
		control.offset_top = -insets.y
		control.offset_right = insets.z
		control.offset_bottom = insets.w
	fit.call()
	_follow(control, fit)


## The opposite of bleed(): keeps `control` (anchored to the whole of a parent that covers the
## display, like a dialog's dimming) inside the safe area.
static func inset(control: Control) -> void:
	var fit := func() -> void:
		if not is_instance_valid(control):
			return
		control.set_anchors_preset(Control.PRESET_FULL_RECT)
		control.offset_left = insets.x
		control.offset_top = insets.y
		control.offset_right = -insets.z
		control.offset_bottom = -insets.w
	fit.call()
	_follow(control, fit)


## A viewport position (an _input event's, or Camera3D's) in the coordinates of controls under a
## layer that fit_layer() moved.
static func to_layer(point: Vector2) -> Vector2:
	return point - Vector2(insets.x, insets.y - pan)


## Keeps calling `fit` on `changed` (and on `also`, when given) while `node` is in the tree.
static func _follow(node: Node, fit: Callable, also: Signal = Signal()) -> void:
	var hook := func() -> void:
		for sig: Signal in [signals().changed, also]:
			if not sig.is_null() and not sig.is_connected(fit):
				sig.connect(fit)
		fit.call()
	var unhook := func() -> void:
		for sig: Signal in [signals().changed, also]:
			if not sig.is_null() and sig.is_connected(fit):
				sig.disconnect(fit)
	node.tree_entered.connect(hook)
	node.tree_exiting.connect(unhook)
	if node.is_inside_tree():
		hook.call()


static func _view(node: Node) -> Vector2:
	if node != null and node.is_inside_tree():
		return node.get_viewport().get_visible_rect().size
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_visible_rect().size if tree else Vector2(1280, 720)


## Left, top, right, bottom in window pixels.
static func _window_insets(window: Window) -> Vector4:
	if not _arg_read:
		_arg_read = true
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--safe-inset="):
				var parts := arg.trim_prefix("--safe-inset=").split(",")
				if parts.size() == 4:
					_simulated = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
	var size := Vector2(window.size)
	if _simulated.x >= 0.0:
		return _clamp(_simulated, size)
	if not OS.has_feature("mobile") or OS.has_feature("web"):
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var px := Vector4.ZERO
	if safe.size.x > 0 and safe.size.y > 0:
		px = Vector4(safe.position.x, safe.position.y, size.x - safe.end.x, size.y - safe.end.y)
	if size.x > size.y and size.x / maxf(size.y, 1.0) >= ROUND_CORNER_ASPECT:
		var corner := ROUND_CORNER_DP * UiScale.density()
		px.x = maxf(px.x, corner)
		px.z = maxf(px.z, corner)
	return _clamp(px, size)


## No negative insets, and never more than a quarter of the screen on a side (bogus reports).
static func _clamp(px: Vector4, size: Vector2) -> Vector4:
	return Vector4(clampf(px.x, 0.0, size.x * 0.25), clampf(px.y, 0.0, size.y * 0.25),
		clampf(px.z, 0.0, size.x * 0.25), clampf(px.w, 0.0, size.y * 0.25))
