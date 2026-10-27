extends SmokeTestBase
## Quick invite, offline (ApiManager.mock answers): the dashboard's Invite friends card has "Play a
## friend", which asks the rules, opens your table (the HUD, waiting) and shows the link to it with a
## button per app and Copy; the HUD's Share link brings a link back. A friend who opens the link before
## logging in sees who invited them over Sign up, and signing up takes them straight to the table; a
## link that no longer works says so instead.
##   godot --headless --path . --audio-driver Dummy res://tests/QuickInviteTest.tscn

const HOST := {"id": 7, "username": "KapitanTikbalang", "credits": 4850}
const GUEST := {"id": 9, "username": "BagongSundalo", "credits": 500}
const URL := "https://example.test/?room=42&code=abc123"

var calls: Array = []  # [method, path, body]
var _auth_backup: Variant = null
var _mode_backup: Variant


func _ready() -> void:
	if FileAccess.file_exists(ApiManager.AUTH_FILE):
		_auth_backup = FileAccess.get_file_as_string(ApiManager.AUTH_FILE)
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	ApiManager.mock = _api
	Profile.mock = _api
	Social.auto_connect = false
	await boot()
	var ui: UIRoot = main.get_node("UI")
	_mode_backup = ui.setting(GameOptions.SETTING, PowerupLibrary.MODE_SELECT)
	ui.set_setting(GameOptions.SETTING, PowerupLibrary.MODE_OFF)

	await _host(ui)
	await _guest_signs_up(ui)
	await _gone_link(ui)

	ui.close_dialog()
	GameSession.leave()
	ui.set_setting(GameOptions.SETTING, _mode_backup)
	ApiManager.mock = Callable()
	Profile.mock = Callable()
	ApiManager.token = ""
	ApiManager.user = {}
	if _auth_backup is String:
		FileAccess.open(ApiManager.AUTH_FILE, FileAccess.WRITE).store_string(_auth_backup)
	elif FileAccess.file_exists(ApiManager.AUTH_FILE):
		DirAccess.remove_absolute(ApiManager.AUTH_FILE)
	finish()


func _host(ui: UIRoot) -> void:
	ApiManager.token = "fake-token"
	ApiManager.user = HOST
	ui.show_screen("dashboard")
	await frames(5)
	var card := _node(ui.screen("dashboard"), "SharePanel.gd")
	var play := _button_with(card, "Play a friend") if card else null
	check(play != null and play.is_visible_in_tree(), "the Invite friends card has Play a friend")
	if play == null:
		return
	play.pressed.emit()
	await frames(3)
	var go := _button_with(ui, "Get my link")
	check(go != null, "it asks the rules first")
	if go == null:
		return
	go.pressed.emit()
	check(await wait_until(func() -> bool: return _sheet(ui) != null, 3.0), "then shows the link to your table")
	check(ui.current_name == "hud" and GameSession.match_id() == 42 and GameSession.status() == "waiting", "while you wait at the table")
	var asked := _call("/api/rooms/quick-invite")
	check(not asked.is_empty() and (asked[2] as Dictionary).get("powerup_mode") == PowerupLibrary.MODE_OFF, "the table has the rules picked (%s)" % [asked])
	var sheet := _sheet(ui)
	if sheet == null:
		return
	var field := sheet.find_children("*", "LineEdit", true, false)[0] as LineEdit
	check(field.text == URL, "the link to the table shows (%s)" % field.text)
	var words := _texts(sheet)
	check(words.contains("Works once, for the next 30 minutes."), "with how long it works")
	for label: String in ["Facebook", "Messenger", "X", "WhatsApp", "Copy", "Wait at the table"]:
		check(_button_with(sheet, label) != null, "and %s" % label)
	_button_with(sheet, "Copy").pressed.emit()
	check(await wait_until(func() -> bool: return _sheet(ui) == null, 3.0), "Copy closes the sheet")
	await frames(3)
	check(_toast_has(ui, "Invite link copied!"), "and says the invite link is copied")

	# Back at the table, the HUD's widget makes a new link.
	var widget := _node(ui.screen("hud"), "RoomShareWidget.gd")
	if widget:
		widget.call("_refresh")
	var again := _button_with(widget, "Share link") if widget else null
	check(again != null and again.is_visible_in_tree(), "the waiting HUD has Share link")
	if again:
		again.pressed.emit()
		check(await wait_until(func() -> bool: return _sheet(ui) != null, 3.0) and not _call("/api/rooms/42/link").is_empty(), "which shows a new link")
	ui.close_dialog()
	GameSession.leave()
	ApiManager.token = ""
	ApiManager.user = {}
	ui.home()
	await frames(3)


func _guest_signs_up(ui: UIRoot) -> void:
	Social.set("_pending_link", {"room": 42, "code": "abc123"})
	Social.call("_invite_to_sign_up")
	check(await wait_until(func() -> bool: return ui.current_name == "auth", 3.0), "a link opened before logging in goes to Sign up")
	var auth := ui.screen("auth")
	check(auth.get("_mode") == "register", "on the Sign up tab")
	var line := auth.get("_invite_line") as Label
	check((auth.get("_invite") as Control).is_visible_in_tree() and line.text == "KapitanTikbalang invited you to a game!", "saying who invited them (%s)" % line.text)
	(auth.get("_username") as LineEdit).text = GUEST["username"]
	(auth.get("_email") as LineEdit).text = "bagong@example.test"
	(auth.get("_password") as LineEdit).text = "sundalo-123"
	(auth.get("_confirm") as LineEdit).text = "sundalo-123"
	auth.call("_submit_form")
	check(await wait_until(func() -> bool: return ui.current_name == "hud" and GameSession.match_id() == 42, 4.0), "signing up takes them straight to the friend's table")
	var joined := _call("/api/rooms/42/join")
	check(not joined.is_empty() and (joined[2] as Dictionary).get("code") == "abc123", "with the link's code")
	check(GameSession.my_side() == "black" and (Social.get("_pending_link") as Dictionary).is_empty(), "seated opposite the host, and the link is used up")
	ui.close_dialog()
	GameSession.leave()
	ApiManager.token = ""
	ApiManager.user = {}
	ui.home()
	await frames(3)


func _gone_link(ui: UIRoot) -> void:
	Social.set("_pending_link", {"room": 43, "code": "old"})
	Social.call("_invite_to_sign_up")
	check(await wait_until(func() -> bool: return _toast_has(ui, "expired"), 3.0), "a link that no longer works says so")
	check(ui.current_name != "auth" and (Social.get("_pending_link") as Dictionary).is_empty(), "and is dropped")


func _api(method: int, path: String, body: Variant) -> Dictionary:
	calls.append([method, path, body])
	match path:
		"/api/rooms/quick-invite":
			var view := {"id": 42, "status": "waiting", "your_side": "white", "turn": "white", "room_name": "Private game",
				"players": {"white": HOST}, "pieces": []}
			return _ok({"match": view, "room": {"id": 42, "name": "Private game"}, "room_id": 42, "code": "abc123", "url": URL, "expires_at": _iso(1800)})
		"/api/rooms/42/link":
			return _ok({"room_id": 42, "code": "def456", "url": URL.replace("abc123", "def456"), "expires_at": _iso(1800)})
		"/api/rooms/42/invite?code=abc123":
			return _ok({"status": "open", "host": HOST, "powerup_mode": "off", "expires_at": _iso(1500)})
		"/api/rooms/43/invite?code=old":
			return _ok({"status": "expired", "host": HOST, "powerup_mode": "off", "expires_at": _iso(-60)})
		"/api/register":
			return _ok({"token": "guest-token", "user": GUEST})
		"/api/rooms/42/join":
			var seated := {"id": 42, "status": "setup", "your_side": "black", "turn": "white", "room_name": "Private game",
				"players": {"white": HOST, "black": GUEST}, "pieces": [], "setup_ready": {}}
			return _ok({"match": seated})
		"/api/tasks/share":
			return _ok({"xp_awarded": 0})
	return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}


func _ok(data: Dictionary) -> Dictionary:
	return {"ok": true, "status": 200, "data": data, "error": ""}


func _call(path: String) -> Array:
	for c: Array in calls:
		if c[1] == path:
			return c
	return []


static func _iso(from_now: float) -> String:
	return Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system() + from_now)) + "Z"


func _sheet(ui: UIRoot) -> Control:
	for node: Node in ui.find_children("*", "PanelContainer", true, false):
		if node is QuickInviteSheet and not node.is_queued_for_deletion():
			return node
	return null


func _node(root: Node, script_file: String) -> Control:
	for node: Node in root.find_children("*", "", true, false):
		if node.get_script() != null and (node.get_script() as Script).resource_path.ends_with(script_file):
			return node
	return null


## The button whose text, or a label on its face, is `text`.
func _button_with(root: Node, text: String) -> Button:
	if root == null:
		return null
	for node: Node in root.find_children("*", "Button", true, false):
		var b := node as Button
		if b.is_queued_for_deletion():
			continue
		if b.text == text:
			return b
		for label: Node in b.find_children("*", "Label", true, false):
			if (label as Label).text == text:
				return b
	return null


func _texts(node: Node) -> String:
	var out := ""
	for child: Node in node.find_children("*", "", true, false):
		if child is Label:
			out += (child as Label).text + "\n"
		elif child is Button:
			out += (child as Button).text + "\n"
	return out


func _toast_has(ui: UIRoot, text: String) -> bool:
	var box := ui.get("_toast_box") as Node
	for label: Node in box.find_children("*", "Label", true, false):
		if (label as Label).text.contains(text):
			return true
	for node: Node in box.find_children("*", "RichTextLabel", true, false):
		if (node as RichTextLabel).text.contains(text):
			return true
	return false
