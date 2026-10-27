extends SmokeTestBase
## Quick Match brackets, direct messages and GIF chat against a running backend. This client is
## player A through Social and GameSession; player B uses raw HTTP. Realtime isn't needed (run
## the backend with BROADCAST_CONNECTION=log): DM notices are fed to Social as Reverb would.
##   godot --headless --path . res://tests/SocialPlusOnlineTest.tscn -- --api-url=http://127.0.0.1:8077

var token_b := ""
var b := {}


func _ready() -> void:
	if not local_server_only():
		return  # Never against the live game.
	print("API: ", ApiManager.base_url)
	await boot()
	var ui: UIRoot = main.get_node("UI")
	var stamp := str(Time.get_ticks_usec()).right(6)
	var reg := await ApiManager.register("sa" + stamp, "sa%s@example.test" % stamp, "password123", "password123")
	check(reg.ok, "player A registered")
	var b_reg := await _raw(HTTPClient.METHOD_POST, "/api/register", {"username": "sb" + stamp,
		"email": "sb%s@example.test" % stamp, "password": "password123", "password_confirmation": "password123"}, "")
	token_b = str(b_reg.data.get("token", ""))
	b = b_reg.data.get("user", {})
	var b_id := int(b.get("id", 0))
	var a_id := int(ApiManager.user.get("id", 0))
	check(token_b != "" and b_id > 0, "player B registered")

	# Quick Match with a bracket: A (a Private) can't pick a bracket below... there is none below,
	# so A asks for Generals only and waits; B (also a Private) doesn't fit and hosts their own.
	var mine: Dictionary = await Social.quick_match(PowerupLibrary.MODE_OFF, "generals")
	check(mine.ok and GameSession.status() == "waiting" and str(mine.data.get("bracket", "")) == "generals", "A waits in a Generals-only quick match")
	var a_match := GameSession.match_id()
	var b_quick := await _raw(HTTPClient.METHOD_POST, "/api/games", {"powerup_mode": "off"}, token_b)
	check(b_quick.ok and int(b_quick.data.get("match", {}).get("id", 0)) != a_match, "B (a Private) isn't paired into it")
	var lobby := await _raw(HTTPClient.METHOD_GET, "/api/lobby", null, token_b)
	var listed := _find(lobby.data.get("data", []), a_match)
	check(str(listed.get("bracket", "")) == "generals" and listed.get("host", {}).get("rank_tier") != null, "the lobby shows the bracket and the host's level")
	var b_join := await _raw(HTTPClient.METHOD_POST, "/api/games/%d/join" % a_match, null, token_b)
	check(b_join.status == 403, "B can't join it from the lobby either")
	# Widening: A takes anyone, and moves into B's waiting game.
	var widened: Dictionary = await Social.widen_search()
	check(widened.ok and GameSession.match_id() == int(b_quick.data.get("match", {}).get("id", 0)) and GameSession.status() == "setup",
		"widening moves A into B's game")
	await _raw(HTTPClient.METHOD_POST, "/api/games/%d/resign" % GameSession.match_id(), null, token_b)
	GameSession.leave()

	# Friends, then direct messages.
	await Social.add_friend(b_id)
	var b_friends := await _raw(HTTPClient.METHOD_GET, "/api/friends", null, token_b)
	var incoming: Array = b_friends.data.get("incoming", [])
	await _raw(HTTPClient.METHOD_POST, "/api/friends/requests/%d/accept" % int(incoming[0].get("request_id", 0)) if not incoming.is_empty() else "/api/friends", null, token_b)
	var got: Array = []
	Social.direct_message.connect(func(message: Dictionary, _user: Dictionary) -> void: got.append(message))
	var sent: Dictionary = await Social.send_dm(b_id, "gg wp 😀")
	check(sent.ok and str(sent.data.get("message", {}).get("body", "")) == "gg wp 😀", "A messages B (emoji and all)")
	check(got.size() == 1, "A's own message reaches the open sheet's signal")
	var b_dm := await _raw(HTTPClient.METHOD_POST, "/api/dms/%d" % a_id, {"body": "rematch?"}, token_b)
	check(b_dm.ok, "B replies")
	Social._on_event("private-user.%d" % a_id, "DirectMessage", {"message": b_dm.data.get("message", {}), "user": b})
	await get_tree().process_frame
	check(int(Social.dm_unread.get(b_id, 0)) == 1, "B's reply counts as unread for A")
	check(Social.toasts.has_offer("dm:%d" % b_id), "a new DM pops a Reply toast")
	Social.toasts.dismiss("dm:%d" % b_id)
	# The bell: B's friend acceptance and DM thread are in A's notifications.
	var bell: Dictionary = await Social.load_notifications()
	var kinds := Social.notices.map(func(n: Dictionary) -> String: return str(n.get("kind", "")))
	check(bell.ok and kinds.has("dm") and kinds.has("friend_accepted") and Social.notices_unread >= 2, "the bell lists the DM thread and the new friend")
	var threads: Dictionary = await Social.load_dm_threads()
	check(threads.ok and int(threads.data.get("unread", 0)) == 1 and Social.dm_unread_total() == 1, "threads list one unread message")
	DmSheet.open(ui, b)
	await wait_until(func() -> bool: return Social.open_dm_user == b_id, 3.0)
	await get_tree().create_timer(1.0).timeout
	check(Social.dm_unread_total() == 0, "opening the conversation reads it")
	var history: Dictionary = await Social.dm_history(b_id)
	check(history.ok and (history.data.get("data", []) as Array).size() == 2, "the conversation has both messages")
	ui.close_dialog()
	await get_tree().process_frame
	await Social.load_notifications()
	var thread: Array = Social.notices.filter(func(n: Dictionary) -> bool: return str(n.get("kind", "")) == "dm")
	check(not thread.is_empty() and bool(thread[0].get("read", false)), "reading the thread reads its bell entry")
	await Social.mark_notices_read([], true)
	var after: Dictionary = await _raw(HTTPClient.METHOD_GET, "/api/notifications", null, ApiManager.token)
	check(after.ok and int(after.data.get("unread", -1)) == 0, "Mark all read clears the bell on the server")

	# GIFs: off without a key (test backends have none).
	check(not await Social.gifs_enabled(), "GIFs are off without a GIPHY key")
	finish()


func _find(list: Variant, id: int) -> Dictionary:
	if list is Array:
		for item: Variant in list:
			if item is Dictionary and int(item.get("id", item.get("user", {}).get("id", 0) if item.get("user") is Dictionary else 0)) == id:
				return item
	return {}


func _raw(method: int, path: String, body: Variant, token: String) -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	var headers := PackedStringArray(["Accept: application/json"])
	if body != null:
		headers.append("Content-Type: application/json")
	if token != "":
		headers.append("Authorization: Bearer " + token)
	http.request(ApiManager.base_url + path, headers, method, JSON.stringify(body) if body != null else "")
	var response: Array = await http.request_completed
	http.queue_free()
	var parsed: Variant = JSON.parse_string((response[3] as PackedByteArray).get_string_from_utf8())
	var status: int = response[1]
	return {"ok": status >= 200 and status < 300, "status": status, "data": parsed if parsed is Dictionary else {}}
