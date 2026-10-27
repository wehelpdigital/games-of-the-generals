extends SmokeTestBase
## Staying logged in, offline (ApiManager.mock answers): a browser that lost the game's storage signs
## back in with the server's login cookie (ApiManager.restore_session: the session is saved again, as
## after logging in), and without a cookie it stays logged out quietly.
##   godot --headless --path . --audio-driver Dummy res://tests/StayLoggedInTest.tscn

const USER := {"id": 12, "username": "kapitan", "credits": 2500}

var cookie := true  # Whether the "browser" still has the login cookie.
var _auth_backup: Variant = null


func _ready() -> void:
	if FileAccess.file_exists(ApiManager.AUTH_FILE):
		_auth_backup = FileAccess.get_file_as_string(ApiManager.AUTH_FILE)
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	ApiManager.mock = _api
	Social.auto_connect = false
	await boot()
	ApiManager.token = ""
	ApiManager.user = {}

	cookie = false
	check(not await ApiManager.restore_session() and not ApiManager.is_logged_in(), "without the login cookie it stays logged out")
	cookie = true
	var changed := [false]
	ApiManager.auth_changed.connect(func(logged_in: bool) -> void: changed[0] = logged_in, CONNECT_ONE_SHOT)
	check(await ApiManager.restore_session(), "the login cookie signs the browser back in")
	check(ApiManager.token == "kept-token" and ApiManager.user.get("username") == "kapitan" and changed[0], "as that player (auth_changed fires)")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(ApiManager.AUTH_FILE))
	check(saved is Dictionary and saved.get("token") == "kept-token", "and the login is saved again")
	check(not await ApiManager.restore_session(), "an existing login isn't replaced")

	ApiManager.mock = Callable()
	ApiManager.token = ""
	ApiManager.user = {}
	if _auth_backup is String:
		FileAccess.open(ApiManager.AUTH_FILE, FileAccess.WRITE).store_string(_auth_backup)
	elif FileAccess.file_exists(ApiManager.AUTH_FILE):
		DirAccess.remove_absolute(ApiManager.AUTH_FILE)
	finish()


func _api(method: int, path: String, _body: Variant) -> Dictionary:
	if path == "/api/auth/restore" and method == HTTPClient.METHOD_POST:
		if cookie:
			return {"ok": true, "status": 200, "data": {"token": "kept-token", "user": USER}, "error": ""}
		return {"ok": false, "status": 401, "data": {"message": "Not signed in."}, "error": "Not signed in."}
	return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}
