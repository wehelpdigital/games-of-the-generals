extends SmokeTestBase
## Phones and tablets, headless: the safe area (a simulated camera cutout) and Android's back button.
##   godot --headless --path . res://tests/AndroidCompatTest.tscn
## - Safe area: with a cutout on the left and a rounded corner on the right (SafeArea.simulate), the
##   UI layer sits at the safe area's corner and is its size; screens fit inside it (LayoutAudit);
##   a dialog's dimming covers the whole display while its card stays inside; the match HUD's top
##   bar starts clear of the cutout; a press on the display still finds the control under it
##   (TouchScroll.control_at); turning the phone over moves everything to the other side.
## - Back (UIRoot.go_back, NOTIFICATION_WM_GO_BACK_REQUEST, and Esc): skips a battle clip; closes the top
##   dialog through its own Cancel; a screen's Back goes back; in a match it asks before leaving;
##   at home it asks before quitting; the project doesn't quit on back by itself.
## - On-screen keyboard (UIRoot.follow_keyboard with a pretend keyboard height): the UI slides up so
##   the login field being typed in shows above it, and back down when it closes.

const NO_CUTOUT := Vector4(-1, -1, -1, -1)


func _ready() -> void:
	Social.auto_connect = false
	get_window().size = Vector2i(844, 390)  # A landscape phone (headless windows start tiny).
	await boot()
	var ui: UIRoot = main.get_node("UI")
	check(not bool(ProjectSettings.get_setting("application/config/quit_on_go_back", true)),
		"application/config/quit_on_go_back is off (the game handles back itself)")
	check(is_equal_approx(Graphics.pixel_ratio(), UiScale.density()), "graphics and UI scale agree on the display's density")
	await _safe_area(ui)
	SafeArea.simulate(NO_CUTOUT, get_tree())
	await frames(3)
	await _back_button(ui)
	await _keyboard(ui)
	await _update_prompt(ui)
	finish()


## An installed app older than the server's min_client_build asks to be updated, once.
func _update_prompt(ui: UIRoot) -> void:
	ui.close_dialog()
	await frames(2)
	ServerConfig.values["min_client_build"] = ServerConfig.CLIENT_BUILD
	ServerConfig.changed.emit()
	await frames(2)
	check(ui.top_dialog() == null, "an app as new as the server allows isn't asked to update")
	ServerConfig.values["min_client_build"] = ServerConfig.CLIENT_BUILD + 1
	ServerConfig.changed.emit()
	await frames(2)
	check(_text_in(ui.top_dialog()).contains("A new version"), "an older app is asked to update")
	ui.close_dialog()
	ServerConfig.changed.emit()
	await frames(2)
	check(ui.top_dialog() == null, "only once a session")
	ServerConfig.values["min_client_build"] = 0


func _safe_area(ui: UIRoot) -> void:
	var window := Vector2(get_window().size)
	var k := get_viewport().get_visible_rect().size / window  # UI px per window px.
	SafeArea.simulate(Vector4(40, 0, 8, 0), get_tree())  # A punch-hole on the left, a rounded corner on the right.
	await frames(3)
	check(is_equal_approx(SafeArea.insets.x, ceilf(40.0 * k.x)) and is_equal_approx(SafeArea.insets.z, ceilf(8.0 * k.x)),
		"the insets are in UI pixels (%s)" % SafeArea.insets)
	check(ui.offset.is_equal_approx(Vector2(SafeArea.insets.x, SafeArea.insets.y)), "the UI layer sits at the safe area's corner")
	var root := ui.get("_root") as Control
	check(root.size.is_equal_approx(SafeArea.size(ui)), "the UI's root is the safe area's size (%s)" % root.size)
	for screen_name: String in ["title", "ai_setup", "settings", "leaderboard"]:
		ui.show_screen(screen_name, {"back": "title"})
		await frames(4)
		check(LayoutAudit.report(main, "safe/" + screen_name) == 0, "%s fits inside the safe area" % screen_name)

	ui.show_screen("title")
	ui.confirm("Testing the safe area?", "Yes", func() -> void: pass, false)
	await frames(3)
	var shade := ui.top_dialog()
	var dim := shade.get_global_rect() if shade else Rect2()
	var display := SafeArea.display_rect(ui)
	check(shade != null and dim.position.x <= display.position.x + 0.5 and dim.end.x >= display.end.x - 0.5,
		"a dialog's dimming covers the whole display, the cutout too (%s)" % dim)
	var card := _first(shade, "PanelContainer")
	var inside := Rect2(Vector2.ZERO, SafeArea.size(ui)).grow(0.5)
	check(card != null and inside.encloses(card.get_global_rect()), "the dialog's card stays inside the safe area")
	ui.close_dialog()
	await frames(2)

	GameSession.start_practice()
	await wait_until(func() -> bool: return ui.current_name == "hud", 6.0)
	await close_dialogs()
	var hud: Screen = ui.screen("hud")
	var top := hud.get("_top") as Control
	check(top.get_global_rect().position.x >= 0.0, "the match HUD's top bar starts clear of the cutout")
	var menu := hud.get("_menu_button") as Button
	var on_display := menu.get_global_rect().get_center() + Vector2(SafeArea.insets.x, SafeArea.insets.y)
	check(TouchScroll.control_at(on_display) == menu, "a press where the Menu button shows on the display finds it")

	# A phone losing its signal in an online match: two fetches in a row that can't reach the server
	# and the HUD says it's reconnecting; the next one that gets through, that it's back.
	var offline := hud.get("_offline") as Control
	GameSession.call("_note_connection", {"ok": false, "status": 0})
	check(GameSession.connected and not offline.visible, "one failed fetch isn't a lost connection yet")
	GameSession.call("_note_connection", {"ok": false, "status": 0})
	check(not GameSession.connected and offline.visible, "two in a row: the match HUD says it's reconnecting")
	GameSession.call("_note_connection", {"ok": true, "status": 200})
	check(GameSession.connected and not offline.visible, "the next fetch that gets through: back online")

	SafeArea.simulate(Vector4(8, 0, 40, 0), get_tree())  # Turned over: the cutout is on the right now.
	await frames(3)
	check(is_equal_approx(ui.offset.x, ceilf(8.0 * k.x)) and root.size.is_equal_approx(SafeArea.size(ui)),
		"turning the phone over moves the UI to the other side of the cutout")
	GameSession.leave()
	ui.back_to_menu()
	await frames(3)


func _back_button(ui: UIRoot) -> void:
	ui.show_screen("title")
	await frames(2)
	ui.show_screen("ai_setup")
	await frames(3)
	var did := ui.go_back()
	await frames(2)
	check(did == "screen:ai_setup" and ui.current_name == "title", "back on Play vs AI goes back to the title (%s, now %s, dialog: %s)" % [did, ui.current_name, _text_in(ui.top_dialog())])

	ui.show_screen("settings", {"back": "title"})
	await frames(3)
	did = ui.go_back()
	await frames(2)
	check(did == "screen:settings" and ui.current_name == "title", "back on Settings presses its Back (%s, now %s)" % [did, ui.current_name])

	did = ui.go_back()
	await frames(2)
	check(did == "ask_quit" and _text_in(ui.top_dialog()).contains("Leave Salpakan Tactics?"), "back at home asks before quitting")
	did = ui.go_back()
	await frames(2)
	check(did == "dialog_button:Cancel" and ui.top_dialog() == null and ui.current_name == "title",
		"back again closes that question through its Cancel (%s)" % did)

	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)  # What Android sends.
	await frames(2)
	check(ui.top_dialog() != null, "the system's back request reaches the UI")
	ui.close_dialog()
	await frames(2)

	# Esc on a keyboard is back too (desktop, Steam, the browser).
	ui.show_screen("settings", {"back": "title"})
	await frames(3)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	get_viewport().push_input(esc)
	await frames(2)
	check(ui.current_name == "title", "Esc goes back a screen (now %s)" % ui.current_name)
	get_viewport().push_input(esc)
	await frames(2)
	check(ui.top_dialog() != null, "Esc at home asks before quitting, like back")
	get_viewport().push_input(esc)
	await frames(2)
	check(ui.top_dialog() == null, "and Esc again closes the question")

	GameSession.start_practice()
	await wait_until(func() -> bool: return ui.current_name == "hud", 6.0)
	await close_dialogs()
	did = ui.go_back()
	await frames(2)
	check(did == "screen:hud" and _text_in(ui.top_dialog()).contains("Quit this practice game?"),
		"back in a match asks before leaving it (%s)" % did)
	ui.go_back()
	await frames(2)
	check(ui.top_dialog() == null and ui.current_name == "hud" and GameSession.has_match(), "back again keeps playing")

	var clip := {"attacker": {"rank": "G5", "side": Ranks.WHITE}, "defender": {"rank": "COL", "side": Ranks.BLACK},
		"outcome": "attacker", "viewer": Ranks.WHITE, "reveal": true}
	ui.play_clash(clip)  # Not awaited: the clip runs on its own.
	await frames(3)
	did = ui.go_back()
	await frames(2)
	var cut_in := ui.get("_cut_in") as Control
	check(did == "skip_clip" and not cut_in.visible, "back skips a battle clip (%s)" % did)
	GameSession.leave()
	ui.back_to_menu()
	await frames(3)


func _keyboard(ui: UIRoot) -> void:
	ui.show_screen("auth", {"next": "home", "mode": "login"})
	await frames(4)
	var field: LineEdit = null
	for node: Node in ui.screen("auth").find_children("*", "LineEdit", true, false):
		var edit := node as LineEdit
		if edit.is_visible_in_tree() and (field == null or edit.get_global_rect().end.y > field.get_global_rect().end.y):
			field = edit  # The lowest field: the one a keyboard covers first.
	check(field != null, "the login screen has a text field")
	if field == null:
		return
	field.grab_focus()
	await frames(1)
	var window := Vector2(get_window().size)
	var keyboard := int(window.y * 0.55)  # A landscape phone's keyboard covers about half the screen.
	ui.follow_keyboard(keyboard)
	await frames(1)
	var keyboard_top := (window.y - keyboard) * get_viewport().get_visible_rect().size.y / window.y
	var shown := field.get_global_rect().end.y + ui.offset.y  # Where it is on the display now.
	check(SafeArea.pan > 0.0 and shown <= keyboard_top + 1.0,
		"with the keyboard up the UI slides up %d px so the field shows above it (bottom %d, keyboard from %d)" % [SafeArea.pan, shown, keyboard_top])
	check(is_equal_approx(ui.offset.y, SafeArea.insets.y - SafeArea.pan), "the UI layer moved with it")
	ui.follow_keyboard(0)
	await frames(1)
	check(SafeArea.pan == 0.0 and is_equal_approx(ui.offset.y, SafeArea.insets.y), "the keyboard closes: the UI slides back down")
	field.release_focus()
	ui.show_screen("title")
	await frames(2)


func _first(node: Node, type: String) -> Control:
	if node == null:
		return null
	var found := node.find_children("*", type, true, false)
	return found[0] as Control if not found.is_empty() else null


func _text_in(node: Node) -> String:
	if node == null:
		return ""
	var words: Array[String] = []
	for label: Node in node.find_children("*", "Label", true, false):
		words.append((label as Label).text)
	return " ".join(words)
