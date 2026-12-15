class_name StartGate
extends Control
## The web game's first screen once it has loaded: the logo and one big Start. Browsers keep a page
## silent until the player taps or clicks it, so this tap is the one that lets the music and the
## sounds play (Audio unlocks on it) before anything else happens. A tap anywhere, Enter or Space
## starts. Only in the browser (UIRoot.show_start_gate); the rest of the game is already set up
## underneath (the title or dashboard, a login coming back, a checkout's thank-you), so it simply fades
## away.

signal started

var _logo: GameLogo
var _button: Button
var _gone := false
var _pulse: Tween


## Whether this build shows it: the browser (tests force it with `forced`).
static var forced := false


static func wanted() -> bool:
	return forced or OS.has_feature("web")


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()  # The board orbits behind (UIRoot hides the menus meanwhile).
	shade.color = Color(AppTheme.INK, 0.3)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var column := AppTheme.vbox(22)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_logo = GameLogo.new(230.0)
	_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_logo)
	_button = AppTheme.button("Start", "Primary", start, 78)
	_button.set_meta("no_loader", true)  # It's the page's first tap: straight in.
	_button.add_theme_font_size_override("font_size", 34)
	_button.custom_minimum_size.x = 260
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_button)
	var hint := AppTheme.label(Lang.t("%s anywhere to start, with music and sound") % (Lang.t("Tap") if DisplayServer.is_touchscreen_available() else Lang.t("Click")),
		"", 18, Color.WHITE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_outline_color", AppTheme.INK)
	hint.add_theme_constant_override("outline_size", 6)
	column.add_child(hint)
	var holder := AppTheme.centered(column, 460)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)


func _ready() -> void:
	_button.grab_focus.call_deferred()  # Enter, Space or a controller's A presses it too.
	_pulse = create_tween().set_loops()  # A gentle beat on the button, so it reads as the way in.
	_pulse.tween_property(_button, "scale", Vector2(1.06, 1.06), 0.55).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(_button, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)
	_button.resized.connect(func() -> void: _button.pivot_offset = _button.size / 2.0)


func _gui_input(event: InputEvent) -> void:
	var tap := (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed()
	if tap:
		accept_event()
		start()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		get_viewport().set_input_as_handled()
		start()


## Fades away; the game underneath carries on. Once.
func start() -> void:
	if _gone:
		return
	_gone = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _pulse:
		_pulse.kill()
	started.emit()
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.35)
	fade.tween_callback(queue_free)
