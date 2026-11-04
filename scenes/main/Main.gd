extends Node
## App entry point: the 3D board (Game3D) runs underneath the UI screens (UIRoot). Starts on the
## title screen with the board orbiting behind it, and refreshes a saved login in the background
## (or finishes a Continue with Google sign-in the browser just came back from, also when the browser
## brings the Android app back to the front). In the browser a
## Start screen comes first (StartGate): its tap lets the music and sounds play. The Steam build signs
## in Steam's player quietly (SteamApp). Desktop builds start full screen (DesktopWindow). In the
## browser, a login the browser forgot comes back from the server's login cookie, and a player back
## from the studio website's checkout is thanked (the item is theirs by then).

@onready var game: Game3D = $Game3D
@onready var ui: UIRoot = $UI


func _ready() -> void:
	ui.game = game
	DesktopWindow.start(ui)
	Analytics.start()  # The tracking codes DS AXIS set, once the server says which.
	TouchScroll.install(get_tree())  # Drags that start on buttons and cards scroll their lists.
	GamepadCursor.install(ui)  # A controller (Steam Deck, handhelds) drives a pointer.
	game.simple_view = bool(ui.setting("simple_view", false))  # The player's Simple view choice.
	if PerfProbe.requested():
		var probe := PerfProbe.new()
		probe.ui = ui
		add_child(probe)
	if ShaderSweep.requested():
		var sweep := ShaderSweep.new()
		sweep.game = game
		add_child(sweep)
	ui.home()
	if StartGate.wanted():
		ui.show_start_gate()  # The browser: a Start tap first, so the music and sounds can play.
	var google := GoogleSignIn.take_result()  # Back from Google's sign-in (web: #google_code=..., app: its link).
	if not google.is_empty():
		GoogleSignIn.finish(ui, google)  # Signs in (or says what went wrong); no stale profile fetch.
	elif ApiManager.is_logged_in():
		ApiManager.fetch_user()  # Refreshes the profile; a revoked token logs out (401).
	elif OS.has_feature("web"):
		_restore_login()
	SteamApp.sign_in_quietly(ui)  # The Steam build: Steam's player signed in (or their account linked).
	if Store.returned_from_checkout() != "":  # Web: back from the studio website's checkout (?paid=...).
		_welcome_back_from_checkout()


## The website granted the item before sending the player back: the shop reloads what they own.
func _welcome_back_from_checkout() -> void:
	Loadout.refresh_shop()
	ui.toast("Thank you! Your purchase is in your locker.", AppTheme.MINT)


func _restore_login() -> void:
	if await ApiManager.restore_session() and ui.current_name == "title":
		ui.home()


## The Android app is usually still running behind the browser that signed in with Google.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN] and is_node_ready() and GoogleSignIn.in_app():
		var google := GoogleSignIn.take_result()
		if not google.is_empty():
			GoogleSignIn.finish(ui, google)


func _unhandled_key_input(event: InputEvent) -> void:
	if DesktopWindow.applies() and DesktopWindow.is_toggle_key(event):
		DesktopWindow.toggle(ui)
		get_viewport().set_input_as_handled()
