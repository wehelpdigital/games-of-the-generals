class_name DesktopWindow
extends RefCounted
## The window of the desktop builds (Steam on Windows and the Steam Deck, any other PC export): the
## game starts full screen (borderless, so the Steam overlay and Alt+Tab behave), F11 or Alt+Enter
## switches between full screen and a window, and Settings has a "Full screen" switch. The choice is
## kept in the player's settings ("fullscreen"). The browser, phones, the editor and headless runs
## are left alone.
##
##     DesktopWindow.start(ui)      # Main, at start
##     DesktopWindow.toggle(ui)     # F11 / Alt+Enter

const SETTING := "fullscreen"

## Tests: pretend to be a desktop build (window calls are skipped).
static var test_desktop := false
static var test_fullscreen := false


static func applies() -> bool:
	if test_desktop:
		return true
	return OS.has_feature("pc") and not OS.has_feature("web") and not OS.has_feature("editor") \
		and DisplayServer.get_name() != "headless"


static func is_fullscreen() -> bool:
	if test_desktop:
		return test_fullscreen
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## At start: full screen unless the player chose a window.
static func start(ui: UIRoot) -> void:
	if applies():
		set_fullscreen(ui, bool(ui.setting(SETTING, true)))


static func set_fullscreen(ui: UIRoot, on: bool) -> void:
	if not applies():
		return
	if ui:
		ui.set_setting(SETTING, on)
	if test_desktop:
		test_fullscreen = on
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


static func toggle(ui: UIRoot) -> void:
	set_fullscreen(ui, not is_fullscreen())


## F11, or Alt+Enter.
static func is_toggle_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	return key.keycode == KEY_F11 or (key.alt_pressed and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER))
