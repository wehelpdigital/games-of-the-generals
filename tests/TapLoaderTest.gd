extends SmokeTestBase
## The loader a tap shows before its action runs (TapLoader). A real press and release: the loader comes
## up first, the action runs once it has been drawn, and the click sound and the button's connections
## stay as they were. A button that took no time runs straight away from then on, a slow one keeps
## its loader. It waits for the requests the action started, but not once a page or dialog is up, takes
## a second tap while it's up, and gives up in the end. Presses from code, a press let go elsewhere,
## toggles and "no_loader" buttons don't show it, and tappable cards do.
##   godot --headless --path . --audio-driver Dummy res://tests/TapLoaderTest.tscn

var ui: UIRoot
var loader: TapLoader
var _root: Control
var _made: Array[Control] = []


func _ready() -> void:
	await boot()
	ui = main.get_node("UI")
	loader = ui.tap_loader
	_root = ui.get("_root")
	ui.show_screen("how_to_play", {"back": "title"})
	await frames(3)
	check(not loader.visible, "hidden until a tap")
	await _loader_first()
	await _quick_and_slow()
	await _not_for_these()
	await _waits_for_requests()
	await _page_or_dialog_ends_it()
	await _takes_the_second_tap()
	await _gives_up()
	await _cards()
	await _gone_before_it_ran()
	await _freezes_stay_slow()
	finish()


# --- Pointer --------------------------------------------------------------------------------

func _middle(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size / 2.0)


func _pointer(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)


## Press and release, no frames passing: what's true right after is what the release did by itself.
func _click(control: Control) -> void:
	var at := _middle(control)
	_pointer(at, true)
	_pointer(at, false)


func _button(words: String, action: Callable, row := 0) -> Button:
	var button := AppTheme.button(words, "Primary", action, 50)
	button.position = Vector2(20, 20 + 60 * row)
	button.size = Vector2(220, 50)
	_under_loader(button)
	return button


## Where the screens and dialogs are: Godot hands taps out by tree order, so these are what it covers.
func _under_loader(control: Control) -> void:
	_root.add_child(control)
	_root.move_child(control, loader.get_index())
	_made.append(control)


func _settled() -> void:
	await get_tree().create_timer(TapLoader.FADE + 0.1).timeout


func _clean() -> void:
	for control: Control in _made:
		if is_instance_valid(control):
			control.queue_free()
	_made.clear()
	await frames(2)


func _connections(button: BaseButton) -> int:
	return button.pressed.get_connections().size()


# --- Checks ---------------------------------------------------------------------------------

func _loader_first() -> void:
	var ran := [0]
	var button := _button("First", func() -> void: ran[0] += 1)
	var before := _connections(button)
	await frames(1)
	var clicks := func() -> bool:
		return button.pressed.get_connections().any(func(c: Dictionary) -> bool: return c["callable"].get_object() == Audio)
	check(clicks.call(), "buttons have their click sound")

	_pointer(_middle(button), true)
	check(button.has_meta("tap_holding") and clicks.call(), "pressed: its action waits, the click sound doesn't")
	check(not loader.visible and ran[0] == 0, "and nothing shows yet (it may be the start of a scroll)")
	_pointer(_middle(button), false)
	check(loader.visible and ran[0] == 0, "let go: the loader is up and the action hasn't run")
	check(loader.mouse_filter == Control.MOUSE_FILTER_STOP, "and it takes the taps")
	check(not button.has_meta("tap_holding") and _connections(button) == before, "the button's connections are back as they were")
	await frames(1)
	check(ran[0] == 0, "a frame on, still waiting: that frame draws the loader")
	await frames(1)
	check(ran[0] == 1, "then the action runs, once")
	await frames(1)
	await _settled()
	check(not loader.visible and ran[0] == 1, "and the loader goes (its action took no time)")
	await _clean()


func _quick_and_slow() -> void:
	var ran := [0]
	var quick := _button("Quick", func() -> void: ran[0] += 1)
	await frames(1)
	_click(quick)
	await frames(3)
	await _settled()
	check(ran[0] == 1, "a quick button's first tap runs")
	_click(quick)
	check(ran[0] == 2 and not loader.visible, "the next runs straight away with no loader: no flicker")
	quick.pressed.emit()
	check(ran[0] == 3, "still connected as usual")
	ApiManager.auth_changed.emit(ApiManager.is_logged_in())
	_click(quick)
	check(ran[0] == 3 and loader.visible, "signing in or out forgets that: buttons do more when signed in")
	await frames(3)
	await _settled()

	var slow := _button("Slow", func() -> void:
		ran[0] += 1
		OS.delay_msec(120), 1)
	await frames(1)
	for i in 2:
		var had: int = ran[0]
		_click(slow)
		check(loader.visible and ran[0] == had, "a slow button shows the loader first, tap %d" % (i + 1))
		await frames(3)
		await _settled()
		check(ran[0] == had + 1 and not loader.visible, "and then runs and goes")
	await _clean()


func _not_for_these() -> void:
	var ran := [0]
	var count := func() -> void: ran[0] += 1
	var button := _button("Code", count)
	await frames(1)
	var before := _connections(button)
	button.pressed.emit()
	check(ran[0] == 1 and not loader.visible, "a press from code runs at once, with no loader (tests, the Back button)")

	# Pressed, slid off, let go: not a tap.
	var at := _middle(button)
	_pointer(at, true)
	check(button.has_meta("tap_holding"), "(pressed)")
	var away := at + Vector2(500, 300)
	pointer_motion(away, away - at)
	await frames(1)
	_pointer(away, false)
	await frames(2)
	check(ran[0] == 1 and not loader.visible, "slid off and let go: nothing runs and nothing shows")
	check(not button.has_meta("tap_holding") and _connections(button) == before, "and its connections are back")

	var off := _button("Off", count, 1)
	off.set_meta("no_loader", true)
	await frames(1)
	_click(off)
	check(ran[0] == 2 and not loader.visible, "a \"no_loader\" button runs straight away")

	var toggle := CheckButton.new()
	toggle.position = Vector2(20, 140)
	toggle.size = Vector2(120, 40)
	toggle.toggled.connect(func(_on: bool) -> void: ran[0] += 1)
	_under_loader(toggle)
	await frames(1)
	_click(toggle)
	check(ran[0] == 3 and not loader.visible, "toggles flip straight away")
	await _clean()


func _waits_for_requests() -> void:
	var out := func() -> void: ApiManager.watched_requests += 1
	var button := _button("Ask", out)
	await frames(1)
	_click(button)
	await frames(6)
	await _settled()
	check(loader.visible and ApiManager.watched_requests == 1, "the loader stays while the request it started is out")
	ApiManager.watched_requests -= 1
	ApiManager.watched_request_done.emit()
	await frames(2)
	await _settled()
	check(not loader.visible, "and goes when it has answered")

	# The real thing, to nowhere: counted, then done, and never remembered as quick.
	var base := ApiManager.base_url
	ApiManager.base_url = "http://127.0.0.1:9"
	var answered := [false]
	var ask := func() -> void:
		await ApiManager.request(HTTPClient.METHOD_GET, "/nowhere", null, false)
		answered[0] = true
	var real := _button("Real", ask, 1)
	await frames(1)
	_click(real)
	await frames(2)
	check(ApiManager.watched_requests == 1 and loader.visible, "a real request is counted while it's out")
	check(await wait_until(func() -> bool: return answered[0], 20.0), "(it answers)")
	await frames(2)
	await _settled()
	check(ApiManager.watched_requests == 0 and not loader.visible, "and the loader goes with its answer")
	check(not loader.get("_quick").has("%s|Real" % ui.current_name), "a button that asks the server is never remembered as quick")

	# Background work isn't the tap's: a request started while the loader is up doesn't hold it.
	var later := [false]
	var quick_again := _button("Plain", func() -> void: pass, 2)
	await frames(1)
	_click(quick_again)
	check(loader.visible, "(a tap)")
	_background(later)
	await frames(3)
	await _settled()
	check(ApiManager.watched_requests == 0 and not loader.visible and not later[0], "a background request during a tap isn't waited for")
	ApiManager.base_url = base
	await _clean()


func _background(done: Array) -> void:
	await ApiManager.request(HTTPClient.METHOD_GET, "/background", null, false)
	done[0] = true


func _page_or_dialog_ends_it() -> void:
	var page := _button("Page", func() -> void:
		ApiManager.watched_requests += 1  # The new page's own fetch: it shows its own loading.
		ui.show_screen("credits", {"back": "how_to_play"}))
	await frames(1)
	_click(page)
	await frames(4)
	await _settled()
	check(ui.current_name == "credits" and not loader.visible, "a page coming up ends it, whatever that page is still fetching")
	ApiManager.watched_requests -= 1
	ui.show_screen("how_to_play", {"back": "title"})
	await _clean()

	var dialog := _button("Dialog", func() -> void:
		ApiManager.watched_requests += 1
		ui.confirm("Sure?", "Yes", func() -> void: pass))
	await frames(1)
	_click(dialog)
	await frames(4)
	await _settled()
	check(ui.get("_overlay").get_child_count() > 0 and not loader.visible, "and so does a dialog")
	ApiManager.watched_requests -= 1
	ui.close_dialog()
	await _clean()


func _takes_the_second_tap() -> void:
	var ran := [0, 0]
	var first := _button("Ask again", func() -> void:
		ran[0] += 1
		ApiManager.watched_requests += 1)
	var other := _button("Other", func() -> void: ran[1] += 1, 1)
	await frames(1)
	_click(first)
	await frames(4)
	check(loader.visible and ran[0] == 1, "(waiting)")
	_click(first)
	_click(other)
	await frames(4)
	check(ran == [1, 0], "taps while it's up do nothing: no second purchase from an impatient double tap")
	ApiManager.watched_requests -= 1
	ApiManager.watched_request_done.emit()
	await frames(2)
	await _settled()
	check(not loader.visible, "(gone)")
	await _clean()


func _gives_up() -> void:
	var stuck := _button("Stuck", func() -> void: ApiManager.watched_requests += 1)
	await frames(1)
	_click(stuck)
	await frames(4)
	check(loader.visible, "(a request that never answers)")
	loader.set("_shown", TapLoader.LONGEST + 1.0)
	await frames(2)
	await _settled()
	check(not loader.visible, "it can't trap the player: it goes after %d s" % int(TapLoader.LONGEST))
	ApiManager.watched_requests -= 1
	await _clean()


func _cards() -> void:
	var ran := [0]
	var card := PanelContainer.new()
	card.position = Vector2(20, 20)
	card.size = Vector2(220, 80)
	TouchScroll.on_tap(card, func() -> void: ran[0] += 1)
	_under_loader(card)
	await frames(1)
	_click(card)
	check(loader.visible and ran[0] == 0, "a tappable card shows it first too")
	await frames(3)
	await _settled()
	check(ran[0] == 1 and not loader.visible, "and then runs")
	_click(card)
	check(ran[0] == 2 and not loader.visible, "and it's remembered as quick like a button")
	await _clean()


## The worst freezes are what the loader is for: however low they drag the frame rate, they aren't
## taken for quick.
func _freezes_stay_slow() -> void:
	var button := _button("Freeze", func() -> void: OS.delay_msec(1300))
	await frames(1)
	for i in 3:
		_click(button)
		check(loader.visible, "a long freeze shows the loader first, tap %d (at %d fps)" % [i + 1, Engine.get_frames_per_second()])
		await frames(4)
		await _settled()
		check(not loader.visible, "and goes")
	await _clean()


func _gone_before_it_ran() -> void:
	var target := Label.new()
	_root.add_child(target)
	var button := _button("Gone", target.hide)
	await frames(1)
	_click(button)
	target.free()
	button.free()
	await frames(4)
	await _settled()
	check(not loader.visible, "a button or action freed while waiting is skipped, and the loader goes")
	_made.clear()
