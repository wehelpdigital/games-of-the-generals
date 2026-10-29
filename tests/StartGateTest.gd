extends SmokeTestBase
## The web game's Start screen (StartGate): it covers the title once the game has loaded, a tap on
## it lets the sound play (Audio unlocks and starts the music it was holding) and it goes away, the
## game underneath carrying on; Enter starts it too. Forced on here (it only shows in the browser).
##   godot --headless --path . --audio-driver Dummy res://tests/StartGateTest.tscn

func _ready() -> void:
	StartGate.forced = true
	Audio.set("_unlocked", false)  # As in a browser: silent until the first tap.
	await boot()
	var ui: UIRoot = main.get_node("UI")
	await frames(3)
	var gates := ui.find_children("*", "StartGate", true, false)
	check(gates.size() == 1, "the Start screen shows once the game has loaded")
	var gate: StartGate = gates[0] if gates.size() == 1 else null
	if gate == null:
		finish()
		return
	var overlay: Control = ui.get("_overlay")
	check(gate.get_index() < overlay.get_index() and ui.current_name in ["title", "dashboard"],
		"it covers the home screen (%s), under dialogs and toasts" % ui.current_name)
	check(ui.screen(ui.current_name).modulate.a == 0.0, "the menus are hidden behind it: just the board and Start")
	check(not bool(Audio.get("_unlocked")) and str(Audio.get("_pending_music")) != "", "the music waits, silent, for the tap")
	var texts := gate.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	texts.append_array(gate.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text))
	check(texts.has("Start") and texts.any(func(t: String) -> bool: return t.contains("anywhere to start")), "a Start button and a line saying what it's for")

	var started := [false]
	gate.started.connect(func() -> void: started[0] = true)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(40, 40)  # Anywhere, not only the button.
	tap.global_position = tap.position
	get_viewport().push_input(tap)
	var release := tap.duplicate() as InputEventMouseButton
	release.pressed = false
	get_viewport().push_input(release)
	await frames(2)
	check(started[0], "a tap anywhere starts")
	check(bool(Audio.get("_unlocked")) and str(Audio.get("_pending_music")) == "" and str(Audio.get("_music_track")) != "",
		"and lets the sound play: the music starts (%s)" % Audio.get("_music_track"))
	await get_tree().create_timer(0.6).timeout
	check(not is_instance_valid(gate), "the Start screen fades away")
	check(ui.current_name in ["title", "dashboard"] and ui.screen(ui.current_name).visible and ui.screen(ui.current_name).modulate.a > 0.99,
		"the game underneath carries on (%s), its menus faded back in" % ui.current_name)

	var again := ui.show_start_gate()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	again.call("_unhandled_key_input", key)
	await get_tree().create_timer(0.6).timeout
	check(not is_instance_valid(again), "Enter starts it too")
	StartGate.forced = false
	finish()
