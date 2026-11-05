class_name TapLoader
extends Control
## Shows that a tap is being worked on. A button's action can block the game (the Shop, My Board and
## Settings build a lot) or wait for the server, and no frame can be drawn during a block, so the
## loader has to reach the screen first: from a button's press to its release its actions wait here
## (watch()), and on release the loader is drawn and only then do they run.
##
## It comes off once the page or dialog the action opened is up, or when the requests it started have
## answered, and after LONGEST seconds whatever happens. While it's up it takes the taps, so a second
## tap can't run the action twice. A button that turns out to take no time is remembered (by screen and
## text) and runs straight away from then on, so quick buttons don't flicker.
##
## Toggles, drop-downs and buttons with the meta "no_loader" skip all this, as does anything that presses
## a button from code (no button_down). TouchScroll.on_tap sends its tappable cards through tap().

const LONGEST := 16.0  ## Seconds, just past ApiManager.REQUEST_TIMEOUT: it can't trap the player.
const QUICK_USEC := 100000  ## An action up on screen within this needs no loader.
const FADE := 0.12
const WORDS := "Loading..."
const SHADE := 0.14

var ui: UIRoot
var _ring: Ring
var _running := 0  # Actions between their tap and the frame after they ran.
var _arrived := false  # Their page or dialog is up: no need to wait for the requests it started.
var _shown := 0.0
var _lifting: Tween
var _quick := {}  # Key (_key()) -> true: this button needs no loader.


func _init(root: UIRoot) -> void:
	ui = root
	name = "TapLoader"
	visible = false
	z_index = 11  # Over dialogs (UIRoot's overlay is 10).
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	var shade := ColorRect.new()
	shade.color = Color(AppTheme.INK, SHADE)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	var card := AppTheme.card()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	AppTheme.set_card_padding(card, true)
	middle.add_child(card)
	var row := AppTheme.hbox(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	_ring = Ring.new()
	row.add_child(_ring)
	var words := AppTheme.label(WORDS, "", 22)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)


func _ready() -> void:
	ApiManager.watched_request_done.connect(_settle)
	ApiManager.auth_changed.connect(func(_logged_in: bool) -> void: _quick.clear())  # Buttons do more when signed in.


## Every button as it joins the tree (UIRoot).
func watch(button: BaseButton) -> void:
	if not button.has_meta("tap_watched"):
		button.set_meta("tap_watched", true)
		button.button_down.connect(_on_press.bind(button))


## From press to release the button's actions wait in a stand-in, so the release can draw the loader
## first; the click sound stays. They go back on release, so code that presses or rewires the button
## finds it as it was.
func _on_press(button: BaseButton) -> void:
	if button.toggle_mode or button is OptionButton or button is MenuButton or button.has_meta("no_loader") or button.has_meta("tap_holding"):
		return
	var key := _key(button)
	if _quick.has(key):
		return
	var actions: Array[Callable] = []
	for connection: Dictionary in button.pressed.get_connections():
		var action: Callable = connection["callable"]
		if action.get_object() != Audio:
			actions.append(action)
			button.pressed.disconnect(action)
	if actions.is_empty():
		return
	var stand_in := _run.bind(actions, key)
	button.pressed.connect(stand_in)
	button.set_meta("tap_holding", true)
	button.button_up.connect(_on_release.bind(button, actions, stand_in), CONNECT_ONE_SHOT)


func _on_release(button: BaseButton, actions: Array[Callable], stand_in: Callable) -> void:
	button.remove_meta("tap_holding")
	button.pressed.disconnect(stand_in)
	for action: Callable in actions:
		if action.is_valid():
			button.pressed.connect(action)


func _key(button: BaseButton) -> String:
	return "%s|%s" % [ui.current_name, button.text if button.text != "" else str(button.get_path())]


## The same for a tappable control that isn't a button: `action` runs with the loader up first.
func tap(action: Callable, control: Control) -> void:
	var key := "%s|%s" % [ui.current_name, control.get_path()]
	if _quick.has(key):
		action.call()
	else:
		var actions: Array[Callable] = [action]
		_run(actions, key)


func _run(actions: Array[Callable], key: String) -> void:
	_begin()
	await get_tree().process_frame
	await get_tree().process_frame  # This frame's draw has happened: the loader is on screen.
	var started := Time.get_ticks_usec()
	ApiManager.watch_requests = true
	for action: Callable in actions:
		if action.is_valid():
			action.call()
	ApiManager.watch_requests = false
	await get_tree().process_frame  # A new page's layout and first draw are part of its cost.
	if Time.get_ticks_usec() - started < QUICK_USEC and ApiManager.watched_requests == 0:
		_quick[key] = true
	_running -= 1
	_settle()


func _begin() -> void:
	_running += 1
	_arrived = false
	_shown = 0.0
	if _lifting:
		_lifting.kill()
		_lifting = null
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	set_process(true)


## The page or dialog is up (UIRoot).
func arrived() -> void:
	_arrived = true
	_settle.call_deferred()


func _settle() -> void:
	if _running <= 0 and (_arrived or ApiManager.watched_requests <= 0):
		_lift()


func _lift() -> void:
	if not visible or _lifting:
		return
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lifting = create_tween()
	_lifting.tween_property(self, "modulate:a", 0.0, FADE)
	_lifting.tween_callback(drop)


## Off at once. UIRoot's dialogs take a still of the screen behind them, and it mustn't be in it.
func drop() -> void:
	if _lifting:
		_lifting.kill()
		_lifting = null
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_shown += delta
	_ring.turn(delta)
	if _shown > LONGEST:
		_lift()


## A ring in the theme's colours, with a bright arc going round it.
class Ring:
	extends Control

	const SIZE := 36.0
	const WIDTH := 5.0
	const TURNS_PER_SECOND := 1.2

	var _angle := -PI / 2.0

	func _init() -> void:
		custom_minimum_size = Vector2(SIZE, SIZE)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func turn(delta: float) -> void:
		_angle = fposmod(_angle + delta * TURNS_PER_SECOND * TAU, TAU)
		queue_redraw()

	func _draw() -> void:
		var middle := size / 2.0
		var radius := SIZE / 2.0 - WIDTH / 2.0
		draw_arc(middle, radius, 0.0, TAU, 48, Color(AppTheme.MUTED, 0.3), WIDTH, true)
		draw_arc(middle, radius, _angle, _angle + TAU * 0.3, 20, AppTheme.readable_text(AppTheme.FOCUS, AppTheme.PAPER, 3.0), WIDTH, true)
