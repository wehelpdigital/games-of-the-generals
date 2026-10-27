extends Node
## App entry point: the 3D board (Game3D) runs underneath the UI screens (UIRoot). Starts on the
## title screen with the board orbiting behind it, and refreshes a saved login in the background
## (or finishes a Continue with Google sign-in the browser just came back from). The Steam build signs
## in Steam's player quietly (SteamApp). Desktop builds start full screen (DesktopWindow). In the
## browser, a login the browser forgot comes back from the server's login cookie.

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
	var google := GoogleSignIn.take_result()  # Web: back from Google's sign-in (#google_code=...).
	if not google.is_empty():
		GoogleSignIn.finish(ui, google)  # Signs in (or says what went wrong); no stale profile fetch.
	elif ApiManager.is_logged_in():
		ApiManager.fetch_user()  # Refreshes the profile; a revoked token logs out (401).
	elif OS.has_feature("web"):
		_restore_login()
	SteamApp.sign_in_quietly(ui)  # The Steam build: Steam's player signed in (or their account linked).


func _restore_login() -> void:
	if await ApiManager.restore_session() and ui.current_name == "title":
		ui.home()


func _unhandled_key_input(event: InputEvent) -> void:
	if DesktopWindow.applies() and DesktopWindow.is_toggle_key(event):
		DesktopWindow.toggle(ui)
		get_viewport().set_input_as_handled()
