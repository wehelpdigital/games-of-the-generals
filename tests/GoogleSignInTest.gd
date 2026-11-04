extends SmokeTestBase
## Continue with Google, offline (no server: ApiManager.mock answers; GoogleSignIn.test_web stands
## in for the browser). The game starting with #google_code in the address trades it for a login
## kept like any other (user://auth.json) and lands on the dashboard with the commander name dialog
## (bad names refused, Save renames once, Keep closes, an old account gets no dialog); the button is
## hidden without the server's google_login and outside the browser, shown above the form with an
## "or" line when both are on, and sends the page to /auth/google/redirect; #google_error and a
## refused or banned code end on the login screen with the reason and a toast. The Android app
## (GoogleSignIn.test_app): the button waits for the server's google_app_login, opens the redirect with
## the challenge of a verifier kept in user://, and the link coming back signs in once with it, through
## Main when the app returns to the front; an older link on the intent, other links and an old sign-in
## don't count.
##   godot --headless --path . res://tests/GoogleSignInTest.tscn

const NEW_USER := {"id": 77, "username": "EmilioAguinaldo", "credits": 500, "elo": 1200, "rank_tier": 0, "xp": 0}
const OLD_USER := {"id": 12, "username": "kapitan", "credits": 2500, "elo": 1288, "rank_tier": 5, "xp": 1840}

var calls: Array = []
var _auth_backup: Variant = null  # The developer's own saved login, put back at the end.


func _ready() -> void:
	_backup_auth()
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	ApiManager.token = ""
	ApiManager.user = {}
	ApiManager.mock = _api
	Social.auto_connect = false
	ServerConfig.values["google_login"] = true
	_parsing()
	# Back from Google: the game starts with the code in its address.
	GoogleSignIn.test_web = true
	GoogleSignIn.test_fragment = "#google_code=fresh-code"
	await boot()
	var ui: UIRoot = main.get_node("UI")
	await _signed_in(ui)
	await _name_dialog(ui)
	await _returning(ui)
	await _button(ui)
	await _errors(ui)
	await _android_app(ui)
	ApiManager.mock = Callable()
	GoogleSignIn.test_web = false
	_restore_auth()
	finish()


# --- Fake server ----------------------------------------------------------------------------

func _api(method: int, path: String, body: Variant) -> Dictionary:
	calls.append([method, path, body])
	var data: Dictionary = body if body is Dictionary else {}
	match path:
		"/api/config":
			return _ok({"google_login": bool(ServerConfig.values.get("google_login", false))})
		"/api/auth/google/exchange":
			match str(data.get("code", "")):
				"fresh-code":
					return _ok({"token": "google-token", "user": NEW_USER.duplicate(), "new_account": true})
				"returning-code":
					return _ok({"token": "google-token-2", "user": OLD_USER.duplicate(), "new_account": false})
				"banned-code":
					return _fail(403, {"message": "This account has been banned.", "banned": true, "reason": "Cheating"})
			return _fail(422, {"message": "x", "errors": {"code": ["That Google sign-in expired. Please try again."]}})
		"/api/user/username":
			if str(data.get("username", "")).to_lower() == "taken":
				return _fail(422, {"message": "x", "errors": {"username": ["That username is already taken."]}})
			return _ok({"user": NEW_USER.merged({"username": data.get("username")}, true)})
	return _fail(404, {"message": "Not found (mock)."})


func _ok(data: Dictionary) -> Dictionary:
	return {"ok": true, "status": 200, "data": data, "error": ""}


func _fail(status: int, data: Dictionary) -> Dictionary:
	return {"ok": false, "status": status, "data": data, "error": ApiManager._error_message(status, data)}


func _calls_to(path: String) -> Array:
	return calls.filter(func(c: Array) -> bool: return c[1] == path)


# --- Checks ---------------------------------------------------------------------------------

func _parsing() -> void:
	check(GoogleSignIn.parse_fragment("#google_code=abc123") == {"code": "abc123"}, "#google_code is read")
	check(GoogleSignIn.parse_fragment("#google_error=cancelled") == {"error": "cancelled"}, "#google_error is read")
	check(GoogleSignIn.parse_fragment("#room=4&google_code=a%2Bb") == {"code": "a+b"}, "among other keys, and decoded")
	check(GoogleSignIn.parse_fragment("").is_empty() and GoogleSignIn.parse_fragment("#google_code=").is_empty()
		and GoogleSignIn.parse_fragment("#settings").is_empty(), "nothing else counts")
	check(GoogleSignIn.error_message("unverified").contains("verified") and GoogleSignIn.error_message("cancelled").contains("cancelled"),
		"reasons read as friendly sentences")
	check(GoogleSignIn.error_message("weird").begins_with("Google sign-in didn't work"), "an unknown reason still reads well")


func _signed_in(ui: UIRoot) -> void:
	check(await wait_until(func() -> bool: return ApiManager.is_logged_in(), 3.0), "the code from the address signs in on start")
	check(GoogleSignIn.test_fragment == "", "and is taken out of the address")
	var exchange := _calls_to("/api/auth/google/exchange")
	check(exchange.size() == 1 and exchange[0][2].get("code") == "fresh-code" and str(exchange[0][2].get("device_name", "")).begins_with("Godot"),
		"the code is exchanged once, with the device name")
	check(ApiManager.token == "google-token" and ApiManager.user.get("username") == "EmilioAguinaldo", "the session is the Google account's")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(ApiManager.AUTH_FILE)) if FileAccess.file_exists(ApiManager.AUTH_FILE) else null
	check(saved is Dictionary and saved.get("token") == "google-token", "saved like any login, so later visits stay signed in")
	check(_calls_to("/api/user").is_empty(), "no stale profile fetch raced the sign-in")
	await frames(3)
	check(ui.current_name == "dashboard", "it lands on the dashboard (%s)" % ui.current_name)
	var dialog := _dialog(ui)
	check(dialog != null, "a new account is offered the name dialog")
	if dialog:
		check(dialog.field.text == "EmilioAguinaldo", "pre-filled with the name Google gave")
	check(_toast_has(ui, "Welcome, EmilioAguinaldo!"), "with a welcome toast")


func _name_dialog(ui: UIRoot) -> void:
	var dialog := _dialog(ui)
	if dialog == null:
		check(false, "name dialog to test")
		return
	dialog.field.text = "two words"
	await dialog._save()
	check(dialog.error_label.visible and _calls_to("/api/user/username").is_empty(), "a name with a space is refused before asking the server")
	dialog.field.text = "Taken"
	await dialog._save()
	check(dialog.error_label.visible and dialog.error_label.text == "That username is already taken." and _dialog(ui) != null,
		"a taken name shows the server's reason and the dialog stays")
	dialog.field.text = "Heneral_Tikbalang"
	await dialog._save()
	await frames(2)
	check(ApiManager.user.get("username") == "Heneral_Tikbalang", "Save renames the account")
	check(_dialog(ui) == null, "and closes the dialog")
	var renames := _calls_to("/api/user/username")
	check(renames.size() == 2 and renames[-1][0] == HTTPClient.METHOD_PATCH, "PATCH /api/user/username")

	var again := CommanderNameDialog.open(ui, "EmilioAguinaldo")
	await frames(2)
	again.field.text = "EmilioAguinaldo"
	await again._save()
	await frames(2)
	check(_dialog(ui) == null and _calls_to("/api/user/username").size() == 2, "saving the same name just keeps it")
	again = CommanderNameDialog.open(ui, "EmilioAguinaldo")
	await frames(2)
	again.keep_button.pressed.emit()
	await frames(2)
	check(_dialog(ui) == null and _calls_to("/api/user/username").size() == 2, "Keep this one closes without renaming")


func _returning(ui: UIRoot) -> void:
	ApiManager._clear_session()
	await GoogleSignIn.finish(ui, {"code": "returning-code"})
	await frames(3)
	check(ApiManager.user.get("username") == "kapitan" and ui.current_name == "dashboard", "a returning player signs in and goes home")
	check(_dialog(ui) == null, "with no name dialog")


func _button(ui: UIRoot) -> void:
	ApiManager._clear_session()
	var auth := ui.screen("auth")
	GoogleSignIn.test_web = false
	ui.show_screen("auth", {"next": "home"})
	await frames(2)
	var google := auth.get("_google") as Control
	check(google != null and not google.visible, "outside the browser the button is hidden, even with the flag on")
	GoogleSignIn.test_web = true
	ServerConfig.values["google_login"] = false
	ServerConfig.changed.emit()
	check(not google.visible, "hidden while the server hasn't set Google up")
	ServerConfig.values["google_login"] = true
	ServerConfig.changed.emit()
	check(google.visible, "shown in the browser once google_login arrives")
	var button := auth.get("_google_button") as Button
	var username := auth.get("_username") as Control
	check(button != null and button.is_visible_in_tree() and google.get_index() < username.get_index(), "above the email and password form")
	check(google.find_child("OrDivider", true, false) != null, "with an \"or\" line")
	var words: Array = button.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	var logo := button.find_child("GoogleLogo", true, false) as TextureRect
	check(words.has("Continue with Google") and logo != null and logo.texture != null, "the G and \"Continue with Google\"")
	var face := button.get_theme_stylebox("normal") as StyleBoxFlat
	check(face != null and face.bg_color == Color.WHITE and face.border_color == Color("#747775") and face.border_width_left == 1,
		"Google's light button: white with a 1 px #747775 outline")
	auth.call("_set_mode", "register")
	check(google.visible, "on the sign-up tab too")
	auth.call("_set_mode", "login")
	GoogleSignIn.last_navigation = ""
	button.pressed.emit()
	check(GoogleSignIn.last_navigation == ApiManager.base_url + "/auth/google/redirect", "tapping it opens the server's Google redirect")
	check(button.disabled, "and holds the button while the page leaves")
	ui.show_screen("title")
	ui.show_screen("auth", {"next": "home"})
	check(not button.disabled, "coming back to the screen frees it again")


func _errors(ui: UIRoot) -> void:
	GoogleSignIn.test_fragment = "#google_error=cancelled"
	var result := GoogleSignIn.take_result()
	check(result == {"error": "cancelled"}, "an error in the address is read")
	await GoogleSignIn.finish(ui, result)
	await frames(2)
	var error := ui.screen("auth").get("_error") as Label
	check(ui.current_name == "auth" and error.visible and error.text == GoogleSignIn.error_message("cancelled"),
		"it opens the login screen with the reason (%s)" % error.text)
	check(_toast_has(ui, "Google sign-in was cancelled."), "and a toast")
	check(not ApiManager.is_logged_in(), "nobody is signed in")

	await GoogleSignIn.finish(ui, {"code": "used-code"})
	await frames(2)
	check(ui.current_name == "auth" and error.text == "That Google sign-in expired. Please try again." and not ApiManager.is_logged_in(),
		"a used or expired code: the login screen says so")
	await GoogleSignIn.finish(ui, {"code": "banned-code"})
	await frames(2)
	check(error.text == "This account has been banned." and not ApiManager.is_logged_in(), "a banned account is refused like at login")
	var file_left := FileAccess.file_exists(ApiManager.AUTH_FILE)
	check(not file_left, "no session is saved after a refusal")


func _android_app(ui: UIRoot) -> void:
	check(GoogleSignIn.challenge_for("dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk") == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM",
		"the code challenge matches RFC 7636's example")
	var link := GoogleSignIn.APP_LINK + "?google_code="
	check(GoogleSignIn.parse_link(link + "a%2Bb") == {"code": "a+b"} and GoogleSignIn.parse_link(GoogleSignIn.APP_LINK + "?google_error=state") == {"error": "state"},
		"the return link is read")
	check(GoogleSignIn.parse_link("https://example.com/?google_code=x").is_empty() and GoogleSignIn.parse_link("com.salpakan.tactics://elsewhere?google_code=x").is_empty()
		and GoogleSignIn.parse_link(GoogleSignIn.APP_LINK).is_empty(), "no other link counts")

	DirAccess.remove_absolute(GoogleSignIn.PENDING_FILE)
	GoogleSignIn.test_web = false
	GoogleSignIn.test_app = true
	GoogleSignIn.test_link = ""
	ui.show_screen("auth", {"next": "home"})
	await frames(2)
	var auth: Screen = ui.screen("auth")
	var google := auth.get("_google") as Control
	ServerConfig.values["google_login"] = true
	ServerConfig.values["google_app_login"] = false
	ServerConfig.changed.emit()
	check(not google.visible, "the app hides the button on a server that can't bring it back yet, even with google_login on")
	ServerConfig.values["google_app_login"] = true
	ServerConfig.changed.emit()
	check(google.visible and GoogleSignIn.available(), "shown once the server says google_app_login")

	# Started: an older sign-in's link is still on the intent.
	GoogleSignIn.test_link = link + "old-code"
	GoogleSignIn.last_navigation = ""
	(auth.get("_google_button") as Button).pressed.emit()
	await frames(1)
	var pending := ConfigFile.new()
	pending.load(GoogleSignIn.PENDING_FILE)
	var verifier := str(pending.get_value("google", "verifier", ""))
	check(verifier.length() >= 43 and not verifier.contains("=") and not verifier.contains("+") and not verifier.contains("/"), "tapping it keeps a url-safe verifier on the device")
	check(GoogleSignIn.last_navigation == "%s/auth/google/redirect?challenge=%s" % [ApiManager.base_url, GoogleSignIn.challenge_for(verifier)],
		"and opens the redirect with only its challenge")
	check(_toast_has(ui, "in your browser"), "and says where to go")
	check(GoogleSignIn.take_result().is_empty(), "the older link on the intent doesn't count")

	# Back from the browser with something else, then with the real link, through Main.
	GoogleSignIn.test_link = "https://example.com/?google_code=fresh-code"
	check(GoogleSignIn.take_result().is_empty() and FileAccess.file_exists(GoogleSignIn.PENDING_FILE), "another link neither counts nor ends the sign-in")
	GoogleSignIn.test_link = link + "returning-code"
	var before := _calls_to("/api/auth/google/exchange").size()
	main.notification(NOTIFICATION_APPLICATION_RESUMED)
	await frames(3)
	var exchanges := _calls_to("/api/auth/google/exchange")
	check(exchanges.size() == before + 1 and exchanges[-1][2]["code"] == "returning-code" and exchanges[-1][2]["verifier"] == verifier,
		"the app coming back trades the code with its verifier")
	check(ApiManager.is_logged_in() and ApiManager.token == "google-token-2" and ui.current_name == "dashboard", "and is signed in, on the dashboard (%s)" % ui.current_name)
	check(not FileAccess.file_exists(GoogleSignIn.PENDING_FILE), "the sign-in under way is over")
	main.notification(NOTIFICATION_APPLICATION_RESUMED)
	main.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await frames(2)
	check(_calls_to("/api/auth/google/exchange").size() == before + 1, "coming back again with the same link does nothing")

	# Signing in again later: the used link stays on the intent and mustn't end the new sign-in.
	ApiManager.token = ""
	ApiManager.user = {}
	GoogleSignIn.start()
	check(GoogleSignIn.take_result().is_empty() and FileAccess.file_exists(GoogleSignIn.PENDING_FILE), "a later sign-in ignores the used link")

	# A failure in the browser, and a sign-in left too long.
	GoogleSignIn.test_link = GoogleSignIn.APP_LINK + "?google_error=cancelled"
	check(GoogleSignIn.take_result() == {"error": "cancelled"} and not FileAccess.file_exists(GoogleSignIn.PENDING_FILE), "an error comes back without the verifier")
	GoogleSignIn.test_link = ""
	GoogleSignIn.start()
	pending.load(GoogleSignIn.PENDING_FILE)
	pending.set_value("google", "started", Time.get_unix_time_from_system() - GoogleSignIn.PENDING_SECONDS - 5)
	pending.save(GoogleSignIn.PENDING_FILE)
	GoogleSignIn.test_link = link + "late-code"
	check(GoogleSignIn.take_result().is_empty() and not FileAccess.file_exists(GoogleSignIn.PENDING_FILE), "a sign-in left too long is dropped")

	GoogleSignIn.test_app = false
	GoogleSignIn.test_link = ""
	ServerConfig.values["google_app_login"] = false


# --- Helpers --------------------------------------------------------------------------------

func _dialog(ui: UIRoot) -> CommanderNameDialog:
	for node: Node in ui.find_children("*", "PanelContainer", true, false):
		if node is CommanderNameDialog and not node.is_queued_for_deletion():
			return node
	return null


func _toast_has(ui: UIRoot, text: String) -> bool:
	var box := ui.get("_toast_box") as Node
	for label: Node in box.find_children("*", "Label", true, false):
		if (label as Label).text.contains(text):
			return true
	for node: Node in box.find_children("*", "RichTextLabel", true, false):
		if (node as RichTextLabel).text.contains(text):
			return true
	return false


func _backup_auth() -> void:
	if FileAccess.file_exists(ApiManager.AUTH_FILE):
		_auth_backup = FileAccess.get_file_as_string(ApiManager.AUTH_FILE)


func _restore_auth() -> void:
	if _auth_backup is String:
		var file := FileAccess.open(ApiManager.AUTH_FILE, FileAccess.WRITE)
		file.store_string(_auth_backup)
	elif FileAccess.file_exists(ApiManager.AUTH_FILE):
		DirAccess.remove_absolute(ApiManager.AUTH_FILE)
