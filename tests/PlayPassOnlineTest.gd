extends SmokeTestBase
## The daily free online battles against a running backend. This client is player A through
## Social, GameSession and the screens; player B uses raw HTTP. Run the backend with
## BROADCAST_CONNECTION=log (no realtime: A learns from responses and refreshes) and the admin
## setting play_pass_free_daily = 2 so the limit is reached quickly:
##   php artisan tinker --execute='App\Support\Settings::set("play_pass_free_daily", 2);'
##   godot --headless --path . res://tests/PlayPassOnlineTest.tscn -- --api-url=http://127.0.0.1:8078
##
## Walks: a fresh account's 2 battles; a quick match that pairs uses one for each player and
## leaving during setup gives them back; a fought battle counts; a lobby game counts; out of
## battles, Quick Match, the ranked queue and hosting are refused with 402 daily_limit and the
## screens open the upgrade dialog; rooms with friends stay free.

var token_b := ""


func _ready() -> void:
	print("API: ", ApiManager.base_url)
	await boot()
	var ui: UIRoot = main.get_node("UI")
	var stamp := str(Time.get_ticks_usec()).right(6)
	var reg := await ApiManager.register("pa" + stamp, "pa%s@example.test" % stamp, "password123", "password123")
	check(reg.ok, "player A registered")
	var b_reg := await _raw(HTTPClient.METHOD_POST, "/api/register", {"username": "pb" + stamp,
		"email": "pb%s@example.test" % stamp, "password": "password123", "password_confirmation": "password123"}, "")
	token_b = str(b_reg.data.get("token", ""))
	check(token_b != "", "player B registered")
	check(PlayPass.active() and PlayPass.limit() == 2 and PlayPass.left() == 2 and not PlayPass.unlimited(),
		"A starts with 2 free battles (play_pass_free_daily = 2): %s" % ApiManager.play_pass)
	check(PlayPass.seconds_to_reset() > 0, "that recharge at the next game day")

	# 1. A quick match pairs: one battle each. Leaving during setup gives both back.
	var mine: Dictionary = await Social.quick_match(PowerupLibrary.MODE_OFF)
	check(mine.ok and GameSession.status() == "waiting" and PlayPass.left() == 2, "A waits in a quick match: waiting is free")
	var joined := await _raw(HTTPClient.METHOD_POST, "/api/games", {"powerup_mode": "off"}, token_b)
	check(joined.ok and int(joined.data.get("match", {}).get("id", 0)) == GameSession.match_id()
		and int(joined.data.get("play_pass", {}).get("left", -1)) == 1, "B joins it and has 1 left")
	await GameSession.refresh()  # No realtime here: the host sees the join on its next look.
	check(await wait_until(func() -> bool: return PlayPass.left() == 1, 6.0), "A's battery drops to 1 once the match pairs")
	await GameSession.resign()
	check(GameSession.status() == "cancelled" and PlayPass.left() == 2, "leaving during setup gives A's battle back")
	var b_pass := await _raw(HTTPClient.METHOD_GET, "/api/play-pass", null, token_b)
	check(int(b_pass.data.get("play_pass", {}).get("left", -1)) == 2, "and B's")
	GameSession.leave()

	# 2. A battle that starts counts, however it ends.
	await _pair_and_fight(true)
	await ApiManager.refresh_play_pass()
	check(PlayPass.left() == 1, "a fought quick match used one: 1 left")

	# 3. A lobby game: B hosts, A joins from the lobby.
	var hosted := await _raw(HTTPClient.METHOD_POST, "/api/games/create", {"powerup_mode": "off"}, token_b)
	check(hosted.status == 201, "B hosts a lobby game")
	var join_res: Dictionary = await GameSession.join_match(int(hosted.data.get("match", {}).get("id", 0)))
	check(join_res.ok and GameSession.status() == "setup" and PlayPass.left() == 0, "joining it uses A's last battle: 0 left")
	await _fight()
	ui.show_screen("dashboard")
	await frames(4)
	var badges := ui.screen("dashboard").find_children("*", "HBoxContainer", true, false).filter(func(n: Node) -> bool: return n is PlayPassBadge)
	check(not badges.is_empty() and badges.all(func(b: PlayPassBadge) -> bool: return b.visible and b.battery.charge == 0),
		"home's batteries are empty")

	# 4. Out of battles: the server refuses, the client explains.
	var refused: Dictionary = await Social.quick_match(PowerupLibrary.MODE_OFF)
	check(PlayPass.is_daily_limit(refused) and str(refused.data.get("resets_at", "")) != "" and int(refused.data.get("retry_after", 0)) > 0,
		"Quick Match: 402 daily_limit with the reset time")
	check(not GameSession.has_match(), "and no match opens")
	check(PlayPass.is_daily_limit(await Social.queue_ranked(PowerupLibrary.MODE_OFF)), "the ranked queue: 402 too")
	check(PlayPass.is_daily_limit(await GameSession.create_match(PowerupLibrary.MODE_OFF)), "hosting a lobby game: 402 too")
	ui.show_screen("lobby")
	await frames(3)
	await ui.screen("lobby").call("_run", Social.quick_match.bind(PowerupLibrary.MODE_OFF, BracketPicker.ANY))
	await frames(3)
	check(_dialog(ui, "UpgradeDialog") != null, "a refused Quick Match in the lobby opens the upgrade dialog")
	ui.close_dialog()
	ui.show_screen("dashboard")
	await frames(3)
	ui.screen("dashboard").call("_open_ranked")
	await frames(3)
	check(_dialog(ui, "UpgradeDialog") != null and ui.current_name == "dashboard", "the empty Ranked button asks to upgrade first")
	ui.close_dialog()

	# 5. Rooms with friends stay free.
	var room: Dictionary = await Social.create_room("Friends only", "", PowerupLibrary.MODE_OFF)
	check(room.ok and GameSession.status() == "waiting", "A can still host a room")
	var room_join := await _raw(HTTPClient.METHOD_POST, "/api/rooms/%d/join" % GameSession.match_id(), {}, token_b)
	check(room_join.ok, "and B (also out of battles) can join it")
	await ApiManager.refresh_play_pass()
	check(PlayPass.left() == 0 and int(room_join.data.get("match", {}).get("id", 0)) == GameSession.match_id(), "no battle used")
	await GameSession.resign()
	GameSession.leave()
	finish()


## A hosts (or joins) a quick match, B joins (or hosts), both deploy, then A resigns.
func _pair_and_fight(a_hosts: bool) -> void:
	if a_hosts:
		await Social.quick_match(PowerupLibrary.MODE_OFF)
		await _raw(HTTPClient.METHOD_POST, "/api/games", {"powerup_mode": "off"}, token_b)
		await GameSession.refresh()
	await _fight()


## Both deploy, the battle starts, A resigns: it counts.
func _fight() -> void:
	var id := GameSession.match_id()
	var my_side := GameSession.my_side()
	var setup := await ApiManager.submit_setup(id, _placements(my_side))
	var theirs := await _raw(HTTPClient.METHOD_POST, "/api/games/%d/setup" % id, {"placements": _placements(Ranks.opponent(my_side))}, token_b)
	check(setup.ok and theirs.ok and str(theirs.data.get("match", {}).get("status", "")) == "active", "both deploy: the battle starts (match %d)" % id)
	await GameSession.force_refresh()
	await GameSession.resign()
	check(GameSession.status() == "finished", "A resigns the battle")
	GameSession.leave()


func _placements(side: String) -> Array:
	var cells: Array[Vector2i] = []
	for y in Ranks.ROWS:
		for x in Ranks.COLS:
			if Ranks.is_home_cell(side, Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	var placements: Array = []
	var ranks := Ranks.full_set()
	for i in ranks.size():
		placements.append({"rank": ranks[i], "x": cells[i].x, "y": cells[i].y})
	return placements


func _dialog(ui: UIRoot, cls: String) -> Node:
	for node: Node in ui.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == cls and not node.is_queued_for_deletion():
			return node
	return null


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
