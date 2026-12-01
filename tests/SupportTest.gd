extends SmokeTestBase
## Help & support, offline (ApiManager.mock answers as the server's /api/support does):
## - Settings has "Help & support"; it opens the sheet, which lists the player's requests (a new
##   answer marked) and counts new answers on the button.
## - A new request: it's checked before sending (what it's about, a subject, enough words), then sent
##   with its category, subject, message and the build; the conversation opens.
## - A conversation shows the player's and the team's messages (with the team member's name);
##   opening one with a new answer marks it read; writing again posts to it.
## - Logged out (the login screen) it's the form with an email, sent to /api/support/guest.
## - A bell notification that the team answered counts it and its tap opens the conversation.
##   godot --headless --path . --audio-driver Dummy res://tests/SupportTest.tscn

var calls: Array = []  # [method, path, body]
var tickets: Array = []
var _auth_backup: Variant = null


func _ready() -> void:
	if FileAccess.file_exists(ApiManager.AUTH_FILE):
		_auth_backup = FileAccess.get_file_as_string(ApiManager.AUTH_FILE)
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	Social.auto_connect = false
	get_window().size = Vector2i(844, 390)
	await boot()
	var ui: UIRoot = main.get_node("UI")
	ApiManager.mock = _mock

	await _guest(ui)
	ApiManager.token = "fake-token"
	ApiManager.user = {"id": 7, "username": "KapitanTikbalang"}
	await _settings_and_list(ui)
	await _new_request(ui)
	await _conversation(ui)
	await _bell(ui)

	ApiManager.mock = Callable()
	ApiManager.token = ""
	ApiManager.user = {}
	if _auth_backup is String:
		FileAccess.open(ApiManager.AUTH_FILE, FileAccess.WRITE).store_string(_auth_backup)
	finish()


func _ticket(id: int, subject: String, status: String, unread: int, messages: Array) -> Dictionary:
	return {"id": id, "category": "purchase", "subject": subject, "status": status, "unread": unread,
		"created_at": "2026-11-30T10:00:00+00:00", "last_message_at": "2026-12-01T09:30:00+00:00", "messages": messages}


func _mock(method: int, path: String, body: Variant) -> Dictionary:
	calls.append([method, path, body])
	if path == "/api/support" and method == HTTPClient.METHOD_GET:
		var unread := 0
		for t: Dictionary in tickets:
			unread += int(t["unread"])
		return {"ok": true, "status": 200, "data": {"data": tickets.duplicate(true), "unread": unread}, "error": ""}
	if path == "/api/support" and method == HTTPClient.METHOD_POST:
		var t := _ticket(30, str(body["subject"]), "open", 0, [{"id": 300, "author": "player", "team_name": null, "body": str(body["message"]), "created_at": "2026-12-01T10:00:00+00:00"}])
		t["category"] = str(body["category"])
		tickets.push_front(t)
		return {"ok": true, "status": 201, "data": {"ticket": t}, "error": ""}
	if path == "/api/support/guest":
		return {"ok": true, "status": 201, "data": {"ticket": {"id": 40, "subject": str(body["subject"]), "status": "open"}}, "error": ""}
	if path.ends_with("/read"):
		for t: Dictionary in tickets:
			if path == "/api/support/%d/read" % int(t["id"]):
				t["unread"] = 0
		return {"ok": true, "status": 200, "data": {"unread": 0}, "error": ""}
	if path.ends_with("/messages"):
		var id := int(path.get_slice("/", 3))
		for t: Dictionary in tickets:
			if int(t["id"]) == id:
				(t["messages"] as Array).append({"id": 999, "author": "player", "team_name": null, "body": str(body["message"]), "created_at": "2026-12-01T11:00:00+00:00"})
				t["status"] = "open"
				return {"ok": true, "status": 200, "data": {"ticket": t.duplicate(true)}, "error": ""}
	return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}


func _sheet(ui: UIRoot) -> SupportSheet:
	var found := ui.find_children("*", "SupportSheet", true, false)
	return found[0] as SupportSheet if not found.is_empty() else null


func _text_in(node: Node) -> String:
	if node == null:
		return ""
	var words: Array[String] = []
	for label: Node in node.find_children("*", "Label", true, false):
		words.append((label as Label).text)
	for button: Node in node.find_children("*", "Button", true, false):
		words.append((button as Button).text)
	return " ".join(words)


func _button(node: Node, text: String) -> Button:
	for button: Node in node.find_children("*", "Button", true, false):
		if (button as Button).text == text and (button as Button).is_visible_in_tree():
			return button as Button
	return null


func _guest(ui: UIRoot) -> void:
	ui.show_screen("auth")
	await frames(3)
	var help := _button(ui.get_node_or_null("."), "Help & support")
	check(help != null, "the login screen has Help & support")
	if help == null:
		return
	help.pressed.emit()
	await frames(3)
	var sheet := _sheet(ui)
	check(sheet != null and _text_in(sheet).contains("answer by email"), "logged out it's the form, answered by email")
	if sheet == null:
		return
	var email: LineEdit = sheet.get("_email")
	check(email != null, "with a field for the email")
	sheet.set("_category", "account")
	(sheet.get("_subject") as LineEdit).text = "Locked out"
	sheet.call("_submit_new")
	await frames(2)
	check(_text_in(sheet).contains("Enter the email"), "no email: it asks for one before sending")
	email.text = "ben@example.com"
	_set_message(sheet, "I forgot which email I used to sign up.")
	sheet.call("_submit_new")
	await frames(4)
	var sent: Array = calls.filter(func(c: Array) -> bool: return c[1] == "/api/support/guest")
	check(sent.size() == 1 and sent[0][2]["email"] == "ben@example.com" and sent[0][2]["category"] == "account", "sent as a guest request with the email")
	check(_text_in(sheet).contains("ben@example.com"), "and it says where the answer will come")
	ui.close_dialog()
	await frames(2)


func _settings_and_list(ui: UIRoot) -> void:
	tickets = [_ticket(12, "My board did not unlock", "answered", 1, [
		{"id": 1, "author": "player", "team_name": null, "body": "I bought the Lava Pit arena but it is still locked.", "created_at": "2026-11-30T10:00:00+00:00"},
		{"id": 2, "author": "team", "team_name": "Ana", "body": "Sorry! It is unlocked now.", "created_at": "2026-12-01T09:30:00+00:00"},
	]), _ticket(9, "Typo in the rules", "closed", 0, [
		{"id": 3, "author": "player", "team_name": null, "body": "The rules say Generel.", "created_at": "2026-11-20T10:00:00+00:00"},
	])]
	ui.show_screen("settings")
	await frames(6)
	var help := _button(ui, "Help & support · 1 new answer")
	check(help != null, "Settings says the team answered (Help & support · 1 new answer)")
	if help == null:
		help = _button(ui, "Help & support")
	help.pressed.emit()
	await frames(4)
	var sheet := _sheet(ui)
	var text := _text_in(sheet)
	check(text.contains("My board did not unlock") and text.contains("Typo in the rules"), "the sheet lists the player's requests")
	check(text.contains("New answer") and text.contains("Answered") and text.contains("Closed"), "with a new answer marked and each status")


func _new_request(ui: UIRoot) -> void:
	var sheet := _sheet(ui)
	sheet.call("_show_new")
	await frames(2)
	sheet.call("_submit_new")
	await frames(2)
	check(_text_in(sheet).contains("Pick what it's about"), "a request needs what it's about")
	sheet.set("_category", "bug")
	(sheet.get("_subject") as LineEdit).text = "Board flickers"
	_set_message(sheet, "short")
	sheet.call("_submit_new")
	await frames(2)
	check(_text_in(sheet).contains("a little more"), "and enough words")
	_set_message(sheet, "The board flickers when I open the shop on my phone.")
	sheet.call("_submit_new")
	await frames(4)
	var sent: Array = calls.filter(func(c: Array) -> bool: return c[0] == HTTPClient.METHOD_POST and c[1] == "/api/support")
	check(sent.size() == 1 and sent[0][2]["category"] == "bug" and sent[0][2]["subject"] == "Board flickers"
		and str(sent[0][2]["message"]).begins_with("The board flickers"), "sent with its category, subject and message")
	check(int(sheet.get("_open_id")) == 30 and _text_in(sheet).contains("The board flickers when I open the shop"), "and its conversation opens")


func _conversation(ui: UIRoot) -> void:
	var sheet := _sheet(ui)
	sheet.call("_show_thread", 12)
	await frames(4)
	var text := _text_in(sheet)
	check(text.contains("I bought the Lava Pit arena") and text.contains("Sorry! It is unlocked now."), "a conversation shows both sides")
	check(text.contains("Salpakan Tactics! team · Ana"), "with the team member's name")
	check(calls.any(func(c: Array) -> bool: return c[1] == "/api/support/12/read"), "opening a new answer marks it read")
	_set_message(sheet, "Thank you, it works!")
	sheet.call("_submit_reply", 12)
	await frames(4)
	check(calls.any(func(c: Array) -> bool: return c[1] == "/api/support/12/messages" and c[2]["message"] == "Thank you, it works!"), "writing again posts to the request")
	check(_text_in(sheet).contains("Thank you, it works!"), "and shows in the conversation")
	ui.close_dialog()
	await frames(2)


func _bell(ui: UIRoot) -> void:
	Support.unread = 0
	var item := {"id": "n1", "kind": "support", "title": "Support answered: My board did not unlock", "body": "Sorry!",
		"icon": "chat", "action": {"type": "support", "ticket_id": 12}, "read": false, "at": "2026-12-01T12:00:00Z"}
	Social._on_notification(item, 1)
	check(Support.unread == 1, "a support notification counts a new answer")
	NoticeSheet.open(ui)
	await frames(3)
	var notices: Node = ui.find_children("*", "NoticeSheet", true, false)[0]
	notices.call("_act", item)
	await frames(4)
	var sheet := _sheet(ui)
	check(sheet != null and int(sheet.get("_open_id")) == 12, "its tap opens that conversation")
	ui.close_dialog()
	await frames(2)


func _set_message(sheet: SupportSheet, text: String) -> void:
	var input: Control = sheet.get("_message")
	if input is LineEdit:
		(input as LineEdit).text = text
	elif input is TextEdit:
		(input as TextEdit).text = text
