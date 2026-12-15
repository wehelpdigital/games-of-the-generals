class_name Support
extends RefCounted
## Help & support: the player's requests to the team and their conversations (the server's
## App\SupportDesk\SupportDesk; the team answers from DS AXIS). An answer shows here (SupportSheet),
## rings the bell (a "support" notification) and is emailed. Someone who can't log in writes as a
## guest with an email and is answered by email only.
##
##     var res := await Support.send_new({"category": "bug", "subject": "...", "message": "..."})
##     SupportSheet.open(ui)            # the list, or the form when logged out

const CATEGORIES := [
	["account", "Account and login"],
	["purchase", "A purchase"],
	["bug", "Something's broken"],
	["gameplay", "Rules and gameplay"],
	["player", "Reporting a player"],
	["idea", "An idea"],
	["other", "Something else"],
]
const SUBJECT_MAX := 120
const MESSAGE_MAX := 4000
const MESSAGE_MIN := 10

## The team's answers the player hasn't opened yet (across their requests).
static var unread := 0
## The support sheet is open: an answer arriving refreshes it instead of toasting.
static var sheet_open := false


static func category_label(key: String) -> String:
	for entry: Array in CATEGORIES:
		if entry[0] == key:
			return entry[1]
	return "Something else"


## "Waiting for us", "Answered" or "Closed", and its colour.
static func status_label(status: String) -> String:
	match status:
		"answered":
			return "Answered"
		"closed":
			return "Closed"
	return "Waiting for us"


static func status_color(status: String) -> Color:
	match status:
		"answered":
			return AppTheme.MINT
		"closed":
			return AppTheme.MUTED
	return AppTheme.BLUE


## The build playing now, for the team (empty in development runs).
static func client_build() -> String:
	var version := int(AppUpdater.version) if AppUpdater.version > 0 else AppUpdater.read_built_in()
	return str(version) if version > 0 else ""


## Coroutine: the player's requests, newest activity first ({ok, data: {data: [...], unread}}).
static func list() -> Dictionary:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/support")
	if res.ok:
		unread = int(res.data.get("unread", 0))
	return res


## Coroutine: a new request. Logged in, it joins the account; otherwise `fields` needs an email
## (and may have a name) and the answer comes by email.
static func send_new(fields: Dictionary) -> Dictionary:
	var body := fields.duplicate()
	var build := client_build()
	if build != "":
		body["client_build"] = build
	var path := "/api/support" if ApiManager.is_logged_in() else "/api/support/guest"
	return await ApiManager.request(HTTPClient.METHOD_POST, path, body, ApiManager.is_logged_in())


static func reply(ticket_id: int, message: String) -> Dictionary:
	return await ApiManager.request(HTTPClient.METHOD_POST, "/api/support/%d/messages" % ticket_id, {"message": message})


## Coroutine: the player opened a request with unread answers.
static func mark_read(ticket_id: int) -> void:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_POST, "/api/support/%d/read" % ticket_id, {})
	if res.ok:
		unread = int(res.data.get("unread", unread))


static func close(ticket_id: int) -> Dictionary:
	return await ApiManager.request(HTTPClient.METHOD_POST, "/api/support/%d/close" % ticket_id, {})


## A bell notification said the team answered (Social).
static func on_answer() -> void:
	unread += 1


## What's wrong with a new request before sending it ("" when it's fine).
static func problem(fields: Dictionary, guest: bool) -> String:
	if str(fields.get("category", "")) == "":
		return "Pick what it's about."
	if guest:  # In the form's order: the email comes before the subject.
		var email := str(fields.get("email", "")).strip_edges()
		if not (email.contains("@") and email.get_slice("@", 1).contains(".")):
			return "Enter the email we should answer."
	if str(fields.get("subject", "")).strip_edges().length() < 3:
		return "Give it a short subject."
	if str(fields.get("message", "")).strip_edges().length() < MESSAGE_MIN:
		return Lang.t("Tell us a little more (at least %d characters).") % MESSAGE_MIN
	return ""
