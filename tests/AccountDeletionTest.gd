extends SmokeTestBase
## Settings → Delete account, offline (ApiManager.mock answers): it shows only while signed in, the
## dialog asks for the username (and the password on password accounts, not on Google or Steam ones),
## a wrong one is refused before anything is sent, and Delete for good sends DELETE /api/user, signs
## out and goes home.
##   godot --headless --path . --audio-driver Dummy res://tests/AccountDeletionTest.tscn

var calls: Array = []


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"
	await boot()
	var ui: UIRoot = main.get_node("UI")
	ApiManager.mock = _api
	ui.show_screen("settings")
	await frames(3)
	var settings: Screen = ui.screen("settings")
	var account: Control = settings.get("_account")
	check(not account.visible, "signed out: no Delete account")

	ApiManager.call("_set_session", "token-1", {"id": 7, "username": "Kapitan", "delete_needs_password": true})
	await frames(2)
	check(account.visible, "signed in: Delete account shows in Settings")

	var dialog := DeleteAccountDialog.open(ui)
	await frames(3)
	check(dialog.password_field != null, "a password account is asked for its password")
	dialog.name_field.text = "Kapitn"
	dialog.password_field.text = "secret-1"
	dialog.call("_delete")
	await frames(2)
	check(dialog.error_label.visible and _deletes().is_empty(), "a mistyped username is refused before anything is sent")
	dialog.name_field.text = "kapitan"
	dialog.password_field.text = "wrong"
	dialog.call("_delete")
	await frames(3)
	check(dialog.error_label.visible and ApiManager.is_logged_in(), "the server's no shows in the dialog and nothing changes")
	dialog.password_field.text = "secret-1"
	dialog.call("_delete")
	await frames(3)
	var last: Array = _deletes().back()
	check(last[0] == HTTPClient.METHOD_DELETE and last[1] == "/api/user" and last[2] == {"confirm": "kapitan", "password": "secret-1"}, "Delete for good sends DELETE /api/user with the username and password")
	check(not ApiManager.is_logged_in() and not account.visible, "and signs out")
	check(not is_instance_valid(dialog) or not dialog.is_inside_tree(), "the dialog closes")

	ApiManager.call("_set_session", "token-2", {"id": 8, "username": "Tandang", "delete_needs_password": false})
	var google := DeleteAccountDialog.open(ui)
	await frames(3)
	check(google.password_field == null, "a Google or Steam account isn't asked for a password")
	google.name_field.text = "Tandang"
	google.call("_delete")
	await frames(3)
	check((_deletes().back() as Array)[2] == {"confirm": "Tandang"} and not ApiManager.is_logged_in(), "it deletes with the username alone")

	ApiManager.mock = Callable()
	finish()


func _deletes() -> Array:
	return calls.filter(func(call: Array) -> bool: return call[0] == HTTPClient.METHOD_DELETE)


func _api(method: int, path: String, body: Variant) -> Dictionary:
	calls.append([method, path, body])
	if method == HTTPClient.METHOD_DELETE and path == "/api/user":
		var data: Dictionary = body
		if data.get("password", "secret-1") != "secret-1":
			return {"ok": false, "status": 422, "data": {}, "error": "Type your username and password exactly to delete your account."}
		return {"ok": true, "status": 204, "data": {}, "error": ""}
	return {"ok": false, "status": 503, "data": {}, "error": "offline"}
