class_name UiScale
extends RefCounted
## Makes menus, text and buttons a comfortable size on every screen. The project stretches a
## 1280x720 canvas to fit the window, so on a 390 px wide phone everything would be drawn at about
## a third of its size. UiScale sets the root window's content_scale_factor (2D only; the 3D board
## keeps rendering at full resolution) so one UI pixel is roughly one CSS pixel on phones and a
## little more on tablets, and leaves desktops as they were. The player's "Text size" setting
## (small / normal / large) multiplies the result.
##
## Device kinds: "phone" (short side < 600 CSS px and a touch screen), "tablet" (touch, larger) and
## "desktop". A Steam Deck (1280x800, --device=handheld in tests) is a desktop: its 7-inch screen
## shows the full desktop layout, and the Text size setting makes everything larger for those who
## want it. Tests can pretend to be a touch device with the user arg --device=phone_portrait,
## phone_landscape, tablet_portrait, tablet_landscape or desktop (run them with a matching
## --resolution; TEST_DEVICES lists the usual sizes).

signal changed

const SETTING := "text_size"
const TEXT_SIZES := {"small": 0.88, "normal": 1.0, "large": 1.15}
const SETTINGS_FILE := "user://settings.cfg"
const BASE := Vector2(1280, 720)  # display/window/size of the project.
## CSS pixels per UI pixel we aim for: just under 1 on phones keeps the 1280-wide designs from
## needing too much width; tablets get roomier, slightly larger text.
const PHONE_CSS_PER_UI := 0.92
## Phones play in landscape, where height is short: a little smaller, so screens keep their rows.
const PHONE_LANDSCAPE_CSS_PER_UI := 0.85
const TABLET_CSS_PER_UI := 1.1
const DESKTOP_MIN_CSS_PER_UI := 0.75
const MAX_FACTOR := 3.5  ## Never blow the UI up more than this (tiny windows).
const TEST_DEVICES := {
	"phone_portrait": Vector2(390, 844),
	"phone_landscape": Vector2(844, 390),
	"tablet_portrait": Vector2(820, 1180),
	"tablet_landscape": Vector2(1180, 820),
	"desktop": Vector2(1280, 720),
	"handheld": Vector2(1280, 800),  # The Steam Deck.
}

static var kind := "desktop"
static var factor := 1.0
static var _test_device := ""
static var _text_size := ""
static var _signals: UiScale
static var _orientation_set := false


static func signals() -> UiScale:
	if _signals == null:
		_signals = UiScale.new()
	return _signals


## Recomputes the scale for the current window and applies it. Safe to call on every resize.
static func apply(tree: SceneTree) -> void:
	var window := tree.root
	var css := css_viewport(window)
	kind = _kind_for(css)
	if kind == "phone" and OS.has_feature("mobile") and not _orientation_set:
		_orientation_set = true  # Native phone builds turn to landscape (the web shell asks the player to).
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	var fit := minf(css.x / BASE.x, css.y / BASE.y)  # CSS px per UI px before scaling.
	var target := fit
	match kind:
		"phone":
			target = PHONE_LANDSCAPE_CSS_PER_UI if css.x > css.y else PHONE_CSS_PER_UI
		"tablet":
			target = TABLET_CSS_PER_UI
		_:
			target = maxf(fit, DESKTOP_MIN_CSS_PER_UI)
	var new_factor := clampf(target / maxf(fit, 0.01), 1.0, MAX_FACTOR) * text_size_multiplier()
	if DisplayServer.get_name() == "headless" and _test_device == "-":
		new_factor = 1.0  # Headless runs have no real screen (often a 64 px window): keep the design size.
	if is_equal_approx(new_factor, window.content_scale_factor):
		return
	factor = new_factor
	window.content_scale_factor = new_factor
	signals().changed.emit()


## The window size in CSS pixels (on native builds, in device-independent pixels).
static func css_viewport(window: Window) -> Vector2:
	if _test_device == "":
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--device="):
				_test_device = arg.trim_prefix("--device=")
		if _test_device == "":
			_test_device = "-"
	if TEST_DEVICES.has(_test_device):
		return Vector2(window.size)  # Tests pretend the window's pixels are CSS pixels.
	if OS.has_feature("web"):
		# The shell's stage size: on a phone held upright it is turned sideways, so landscape.
		var w: Variant = JavaScriptBridge.eval("window.salpakanW || window.innerWidth", true)
		var h: Variant = JavaScriptBridge.eval("window.salpakanH || window.innerHeight", true)
		if (w is int or w is float) and (h is int or h is float) and float(w) > 0.0:
			return Vector2(float(w), float(h))
	return Vector2(window.size) / (density() if OS.has_feature("mobile") else 1.0)


## Device pixels per CSS pixel (density-independent pixel): the browser's devicePixelRatio, the
## display's density on Android (dpi / 160: 1.0 on a 160 dpi screen, 2.625 on a 420 dpi phone,
## 4.0 at 640 dpi), the point scale on iOS (2 or 3), and the screen's scale on desktops.
## Android's DisplayServer.screen_get_scale() can't be used for this: Godot caps it at the screen's
## size over 800x600, so a 2400x1080 phone at 2.625 reported 1.8 and looked like a 600 dp tall
## tablet with a tiny UI.
static func density() -> float:
	if OS.has_feature("web"):
		var ratio: Variant = JavaScriptBridge.eval("window.devicePixelRatio || 1", true)
		return float(ratio) if (ratio is float or ratio is int) and float(ratio) > 0.0 else 1.0
	if OS.get_name() == "Android":
		return clampf(DisplayServer.screen_get_dpi() / 160.0, 0.75, 6.0)
	return maxf(DisplayServer.screen_get_scale(), 1.0)


static func text_size() -> String:
	if _text_size == "":
		var cfg := ConfigFile.new()
		var saved := "normal"
		if cfg.load(SETTINGS_FILE) == OK:
			saved = str(cfg.get_value("ui", SETTING, "normal"))
		_text_size = saved if TEXT_SIZES.has(saved) else "normal"
	return _text_size


static func set_text_size(tree: SceneTree, size: String) -> void:
	_text_size = size if TEXT_SIZES.has(size) else "normal"
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_FILE)
	cfg.set_value("ui", SETTING, _text_size)
	cfg.save(SETTINGS_FILE)
	apply(tree)


static func text_size_multiplier() -> float:
	return TEXT_SIZES[text_size()]


## True when `node`'s screen is phone-narrow (in UI pixels): rows should stack, wrap or drop
## secondary columns.
static func narrow(node: Node) -> bool:
	return node.is_inside_tree() and SafeArea.size(node).x < 520.0


static func is_phone() -> bool:
	return kind == "phone"


static func is_handheld() -> bool:
	return kind != "desktop"


static func _kind_for(css: Vector2) -> String:
	var touch := Graphics.is_handheld() or _test_device.begins_with("phone") or _test_device.begins_with("tablet")
	if _test_device == "desktop":
		touch = false
	if not touch:
		return "desktop"
	return "phone" if minf(css.x, css.y) < 600.0 else "tablet"
