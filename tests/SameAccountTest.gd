extends SmokeTestBase
## One player on two devices, offline (ApiManager.mock answers): a game the player has on the server
## (GET /api/games/current) opens on this device too, on signing in or when the other device says so
## (MatchFollow on the user channel); a game already showing isn't loaded again; a practice game in
## progress asks first, once; and a shared link waiting to seat the player wins.
##   godot --headless --path . --audio-driver Dummy res://tests/SameAccountTest.tscn

const ME := {"id": 12, "username": "kapitan", "credits": 2500}
const RIVAL := {"id": 30, "username": "maria_clara"}

var calls: Array = []
var current: Variant = null  # What GET /api/games/current answers with.


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	ApiManager.mock = _api
	Social.auto_connect = false
	await boot()
	var ui: UIRoot = main.get_node("UI")
	ApiManager.token = "fake-token"
	ApiManager.user = ME
	ui.show_screen("dashboard")
	await frames(3)

	# Nothing on the server: nothing happens.
	Social.follow_current()
	await wait_until(func() -> bool: return _count("/api/games/current") == 1, 3.0)
	await frames(3)
	check(ui.current_name == "dashboard" and not GameSession.has_match(), "without a game elsewhere, this device stays where it is")

	# A game started on the other device opens here.
	current = _view(77, "setup")
	Social.set("_user_channel", "private-user.12")
	Social.call("_on_event", "private-user.12", ".MatchFollow", {"match_id": 77, "status": "setup"})
	check(await wait_until(func() -> bool: return ui.current_name == "hud" and GameSession.match_id() == 77, 4.0), "the game from the other device opens here")
	check(GameSession.kind == GameSession.Kind.ONLINE and GameSession.my_side() == "white", "as this player's side")
	var asked := _count("/api/games/current")
	Social.call("_on_event", "private-user.12", ".MatchFollow", {"match_id": 77, "status": "setup"})
	await frames(5)
	check(_count("/api/games/current") == asked, "a game already showing isn't loaded again")
	GameSession.leave()
	ui.home()
	await frames(3)

	# A practice game in progress asks first, once.
	GameSession.kind = GameSession.Kind.PRACTICE
	GameSession.match_view = {"id": 0, "status": "active"}
	current = _view(88, "active")
	Social.follow_current(88)
	check(await wait_until(func() -> bool: return _button_with(ui, "Open it") != null, 4.0), "a practice game in progress asks before leaving it")
	ui.close_dialog()
	await frames(2)
	Social.follow_current(88)
	await frames(10)
	check(_button_with(ui, "Open it") == null, "and asks once per game")
	GameSession.kind = GameSession.Kind.PRACTICE
	Social.set("_offered_follow", 0)
	Social.follow_current(88)
	await wait_until(func() -> bool: return _button_with(ui, "Open it") != null, 4.0)
	var open := _button_with(ui, "Open it")
	if open:
		open.pressed.emit()
	check(await wait_until(func() -> bool: return GameSession.kind == GameSession.Kind.ONLINE and GameSession.match_id() == 88, 4.0), "Open it switches to the online game")
	GameSession.leave()
	ui.home()
	await frames(3)

	# A shared link waiting to seat the player wins.
	asked = _count("/api/games/current")
	Social.set("_pending_link", {"room": 5, "code": "abc"})
	Social.follow_current()
	await frames(5)
	check(_count("/api/games/current") == asked, "a shared link waiting to be used wins")
	Social.set("_pending_link", {})

	ui.close_dialog()
	GameSession.leave()
	ApiManager.mock = Callable()
	ApiManager.token = ""
	ApiManager.user = {}
	finish()


func _api(method: int, path: String, _body: Variant) -> Dictionary:
	calls.append([method, path])
	if path == "/api/games/current":
		return {"ok": true, "status": 200, "data": {"match": current}, "error": ""}
	return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}


func _view(id: int, status: String) -> Dictionary:
	return {"id": id, "status": status, "your_side": "white", "turn": "white", "players": {"white": ME, "black": RIVAL},
		"pieces": [], "setup_ready": {}}


func _count(path: String) -> int:
	return calls.filter(func(c: Array) -> bool: return c[1] == path).size()


func _button_with(root: Node, text: String) -> Button:
	for node: Node in root.find_children("*", "Button", true, false):
		if (node as Button).text == text and not node.is_queued_for_deletion() and (node as Button).is_visible_in_tree():
			return node
	return null
