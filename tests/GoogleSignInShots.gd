extends SmokeTestBase
## Screenshots of Continue with Google, offline (ApiManager.mock answers; GoogleSignIn.test_web
## stands in for the browser): the login and sign-up screens with the Google button and the "or"
## line, the login screen after a Google sign-in came back with an error, and the "Choose your
## commander name" dialog over the dashboard. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/GoogleSignInShots.tscn -- --out=<dir> [--audit]
## Phones: --resolution 390x844 -- --device=phone_portrait; 844x390 -- --device=phone_landscape.

const ME := {"id": 77, "username": "EmilioAguinaldo", "rank_tier": 0, "xp": 0, "credits": 500, "elo": 1200}

var _out := "user://google_sign_in_shots"
var _prefix := ""
var _audit := false
var _auth_backup: Variant = null


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--audit":
			_audit = true
	DirAccess.make_dir_recursive_absolute(_out)
	if FileAccess.file_exists(ApiManager.AUTH_FILE):
		_auth_backup = FileAccess.get_file_as_string(ApiManager.AUTH_FILE)
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: requests fail fast.
	ApiManager.token = ""
	ApiManager.user = {}
	ApiManager.mock = func(_method: int, path: String, _body: Variant) -> Dictionary:
		if path == "/api/config":
			return {"ok": true, "status": 200, "data": {"google_login": true, "season": null, "maintenance_message": ""}, "error": ""}
		return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}
	Social.auto_connect = false
	GoogleSignIn.test_web = true
	await boot()
	var window := DisplayServer.window_get_size()
	_prefix = "%dx%d_" % [window.x, window.y]
	var ui: UIRoot = main.get_node("UI")
	ServerConfig.values["google_login"] = true
	ServerConfig.values["season"] = null
	ServerConfig.values["maintenance_message"] = ""
	ServerConfig.changed.emit()

	ui.show_screen("auth", {"next": "home", "mode": "login"})
	await _shot("01_login", 1.0)
	_check_fits(ui, "login")
	ui.show_screen("auth", {"next": "home", "mode": "register"})
	await _shot("02_signup", 0.8)
	await GoogleSignIn.finish(ui, {"error": "cancelled"})
	await _shot("03_login_google_error", 0.5)

	ApiManager.token = "offline-shots"
	ApiManager.user = ME.duplicate()
	Profile._set_data(ME.duplicate(), true)
	ui.show_screen("dashboard")
	await frames(3)
	for toast: Node in (ui.get("_toast_box") as Node).get_children():
		toast.queue_free()  # The error shot's toast would still be fading.
	var dialog := CommanderNameDialog.open(ui, "EmilioAguinaldo")
	await _shot("04_name_dialog", 1.0)
	_check_inside(dialog, "the name dialog")
	dialog.field.text = "two words"
	await dialog._save()
	await _shot("05_name_dialog_error", 0.4)
	_check_inside(dialog, "the name dialog with its error")

	ApiManager.mock = Callable()
	ApiManager.token = ""
	ApiManager.user = {}
	GoogleSignIn.test_web = false
	if _auth_backup is String:
		FileAccess.open(ApiManager.AUTH_FILE, FileAccess.WRITE).store_string(_auth_backup)
	finish()


## The login card (Google button included) fits the screen without scrolling.
func _check_fits(ui: UIRoot, what: String) -> void:
	var auth := ui.screen("auth")
	var card := auth.get("_card") as Control
	var button := auth.get("_google_button") as Control
	var view := get_viewport().get_visible_rect().size
	var rect := card.get_global_rect()
	check(button != null and button.is_visible_in_tree(), "%s: the Google button shows" % what)
	check(rect.position.y >= -1.0 and rect.end.y <= view.y + 1.0, "%s: the card fits the screen's height (%d of %d)" % [what, rect.size.y, view.y])


func _check_inside(control: Control, what: String) -> void:
	var view := get_viewport().get_visible_rect().size
	var rect := control.get_global_rect()
	check(rect.position.x >= -1.0 and rect.position.y >= -1.0 and rect.end.x <= view.x + 1.0 and rect.end.y <= view.y + 1.0,
		"%s sits inside the screen (%s in %s)" % [what, rect, view])


func _shot(file: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [_out, _prefix, file])
	if _audit:
		LayoutAudit.report(get_tree().root, _prefix + file)
	print("saved ", _prefix, file)
