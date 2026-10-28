extends SmokeTestBase
## The online setup clock, offline (ApiManager.mock answers as the server would): both players see the
## countdown under the banner, urgent in the last ten seconds; a player who is ready sees when the
## battle starts at the latest; when the player's own clock runs out the army they arranged goes to
## the server as it stands; and an army the server set out for a player who was away is what the board
## shows once the battle starts (after GameStarted, or when a late Ready is refused). Practice against
## the AI has no setup clock.
##   godot --headless --path . --audio-driver Dummy res://tests/SetupClockTest.tscn

const ME := {"id": 12, "username": "kapitan", "credits": 2500}
const RIVAL := {"id": 30, "username": "maria_clara"}

var ui: UIRoot
var calls: Array = []  # [method, path, body]
var view: Dictionary = {}  # What GET /api/games/{id} answers with.
var refuse_setup := false  # POST /setup answers 409 (the server already deployed for us).


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	ApiManager.mock = _api
	Social.auto_connect = false
	await boot()
	ui = main.get_node("UI")
	ApiManager.token = "fake-token"
	ApiManager.user = ME

	await _countdown_and_auto_ready()
	await _server_deployed_army()
	await _late_ready_refused()
	await _practice_has_no_clock()

	ui.close_dialog()
	GameSession.leave()
	ApiManager.mock = Callable()
	ApiManager.token = ""
	ApiManager.user = {}
	finish()


func _countdown_and_auto_ready() -> void:
	view = _setup_view(501, 40.0, false, 3)
	await GameSession.open_match(501)
	check(await wait_until(func() -> bool: return ui.current_name == "hud", 4.0), "the match opens in the HUD")
	await frames(5)
	var clock := _clock()
	check(clock != null and clock.visible, "the setup clock shows under the banner")
	check(GameSession.setup_time_left() > 38.0 and GameSession.setup_time_left() <= 40.0, "it counts down from the server's deadline (%.1f s left)" % GameSession.setup_time_left())
	check(_clock_text(clock) in ["0:40", "0:39"], "it reads the seconds left (%s)" % _clock_text(clock))
	check(_clock_who(clock) == "TIME LEFT", "while the army is still being arranged")
	check(_status() == "Arrange your formation, then press Ready.", "the status line says to arrange and press Ready")
	check(_hud_label_text("ARRANGE YOUR ARMY"), "the banner still says to arrange the army")

	# The last ten seconds: red, pulsing, and the status line says what happens at 0:00.
	view = _setup_view(501, 8.0, false, 3)
	GameSession.refresh()
	await wait_until(func() -> bool: return GameSession.setup_time_left() < 9.0, 3.0)
	await frames(3)
	var time_label: Label = clock.get("_time")
	check(time_label.get_theme_color("font_color") == AppTheme.RED, "the clock turns red in the last ten seconds")
	check(clock.get("_pulse") != null, "and pulses")
	check(_status().begins_with("Hurry!"), "the status line hurries the player (%s)" % _status())
	check(not _posted("/setup"), "nothing is sent before the clock runs out")

	# 0:00: the army goes as it stands.
	var arranged := _cells(board.get_setup_placements())
	view = _setup_view(501, 0.6, false, 3)
	GameSession.refresh()
	check(await wait_until(func() -> bool: return _posted("/api/games/501/setup"), 4.0), "at 0:00 the client sends its army by itself")
	var body: Dictionary = _last_body("/api/games/501/setup")
	var sent: Array = body.get("placements", [])
	check(sent.size() == 21, "all 21 pieces")
	check(_cells(sent) == arranged, "exactly as the player arranged them")
	check(await wait_until(func() -> bool: return GameSession.setup_ready(), 3.0), "the server took it: ready")
	await frames(3)
	check(_clock_who(clock) == "STARTS IN", "the clock now counts down to the battle")
	check(_status().begins_with("Waiting for your opponent"), "waiting for the opponent (%s)" % _status())
	await wait_until(func() -> bool: return _count("/api/games/501/setup") > 1, 5.0)
	check(_count("/api/games/501/setup") == 1, "the army is sent once")

	# A player who is ready with time to spare sees when the battle starts at the latest.
	view = _setup_view(501, 25.0, true, 5, sent)
	GameSession.refresh()
	await wait_until(func() -> bool: return GameSession.setup_time_left() > 20.0, 3.0)
	await frames(3)
	check(_status().begins_with("Waiting for your opponent… starts in 0:2"), "\"%s\"" % _status())
	check(_clock_text(clock).begins_with("0:2") and _clock_who(clock) == "STARTS IN", "with the same countdown on the clock")
	check(time_label.get_theme_color("font_color") != AppTheme.RED and clock.get("_pulse") == null, "calm again with time to spare")
	GameSession.leave()
	await frames(3)


func _server_deployed_army() -> void:
	# Away while the setup clock ran out (the app was in the background): the server set out an army.
	view = _setup_view(502, 60.0, false, 3)
	await GameSession.open_match(502)
	await wait_until(func() -> bool: return board.get_setup_placements().size() == 21, 3.0)
	await frames(5)
	check(board.pieces.keys().all(func(id: String) -> bool: return id.begins_with("setup_")), "the player's own arrangement is on the board")
	var server_army := _server_army()
	view = _active_view(502, 6, server_army)
	GameSession.call("_on_realtime_event", GameSession.get("_channel"), "GameStarted", {"match_id": 502, "version": 6})
	check(await wait_until(func() -> bool: return GameSession.status() == "active" and board.pieces.has("srv_0"), 4.0), "GameStarted: the battle view comes in")
	await wait_until(func() -> bool: return not board.is_animating(), 4.0)
	check(_army_matches(server_army), "the board shows the army the server set out, not the local arrangement")
	check(not board.pieces.keys().any(func(id: String) -> bool: return id.begins_with("setup_")), "nothing of the local arrangement is left")
	check(await wait_until(func() -> bool: return _ui_text_has("army was set up for you"), 3.0), "the player is told their army was set up for them")
	check(_clock_who(_clock()) == "YOUR CLOCK", "the setup clock gave way to the turn clock")
	GameSession.leave()
	await frames(3)


func _late_ready_refused() -> void:
	# The clock ran out and the client's army arrived after the server had already deployed one.
	refuse_setup = true
	view = _setup_view(503, 0.5, false, 3)
	await GameSession.open_match(503)
	var server_army := _server_army()
	await wait_until(func() -> bool: return _posted("/api/games/503/setup"), 4.0)
	view = _active_view(503, 6, server_army)
	check(await wait_until(func() -> bool: return GameSession.status() == "active" and board.pieces.has("srv_0"), 4.0), "a refused late Ready loads the match from the server")
	await wait_until(func() -> bool: return not board.is_animating(), 4.0)
	check(_army_matches(server_army), "with the server's army")
	refuse_setup = false
	GameSession.leave()
	await frames(3)


func _practice_has_no_clock() -> void:
	GameSession.start_practice()
	await frames(5)
	ui.close_dialog()  # The dealt-powerups reveal.
	await frames(3)
	check(GameSession.status() == "setup" and GameSession.setup_time_left() == INF, "practice against the AI has no setup clock")
	check(not _clock().visible, "and shows none")
	GameSession.leave()
	ui.home()
	await frames(3)


# --- The fake server --------------------------------------------------------------------------

func _api(method: int, path: String, body: Variant) -> Dictionary:
	calls.append([method, path, body])
	if path == "/api/realtime-config":
		return _ok({"key": null})  # Polling, no realtime.
	if path.ends_with("/setup") and method == HTTPClient.METHOD_POST:
		if refuse_setup:
			return {"ok": false, "status": 409, "data": {"message": "The match is not in the setup phase."}, "error": "The match is not in the setup phase."}
		var left := GameSession.setup_time_left()
		view = _setup_view(int(view["id"]), left if left < INF else 0.0, true, int(view["version"]) + 1, (body as Dictionary).get("placements", []))
		return _ok({"match": view})
	if path.ends_with("/timeout"):
		return {"ok": false, "status": 409, "data": {"message": "Not yet.", "retry_after": 5}, "error": "Not yet."}
	if path.begins_with("/api/games/") and method == HTTPClient.METHOD_GET:
		return _ok({"match": view})
	return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}


func _ok(data: Dictionary) -> Dictionary:
	return {"ok": true, "status": 200, "data": data, "error": ""}


## A MatchView in setup, as the server sends it: `left` seconds on the setup clock.
func _setup_view(id: int, left: float, ready: bool, version: int, placements: Array = []) -> Dictionary:
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var pieces: Array = []
	for i in placements.size():
		var p: Dictionary = placements[i]
		pieces.append({"id": "mine_%d" % i, "side": "white", "rank": p["rank"], "x": int(p["x"]), "y": int(p["y"])})
	return {
		"id": id, "status": "setup", "your_side": "white", "turn": null, "is_your_turn": false, "move_number": 0,
		"version": version, "players": {"white": ME, "black": RIVAL}, "pieces": pieces,
		"setup_ready": {"white": ready, "black": false}, "eliminated": {"white": 0, "black": 0},
		"auto_deployed": {"white": false, "black": false},
		"timer": {"turn": null, "deadline": null, "deadline_ms": null, "remaining_ms": null, "seconds": null, "paused": false,
			"setup_deadline_ms": now_ms + int(left * 1000.0), "setup_remaining_ms": maxi(0, int(left * 1000.0)), "setup_seconds": 90,
			"server_time_ms": now_ms},
	}


## The battle view after the server deployed for this (white) player: its army with ranks, the enemy's without.
func _active_view(id: int, version: int, army: Array) -> Dictionary:
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var pieces: Array = army.duplicate(true)
	var enemy := Ranks.random_formation(Ranks.BLACK)
	for i in enemy.size():
		pieces.append({"id": "foe_%d" % i, "side": "black", "rank": null, "x": enemy[i]["x"], "y": enemy[i]["y"]})
	return {
		"id": id, "status": "active", "your_side": "white", "turn": "white", "is_your_turn": true, "move_number": 0,
		"version": version, "players": {"white": ME, "black": RIVAL}, "pieces": pieces,
		"setup_ready": {"white": true, "black": true}, "eliminated": {"white": 0, "black": 0},
		"auto_deployed": {"white": true, "black": false}, "powerup_mode": "off",
		"timer": {"turn": "white", "deadline_ms": now_ms + 45000, "remaining_ms": 45000, "seconds": 45, "paused": false,
			"setup_deadline_ms": null, "server_time_ms": now_ms},
	}


## A formation the server might set out (not the one on the board).
func _server_army() -> Array:
	var army: Array = []
	var formation := Ranks.random_formation(Ranks.WHITE)
	for i in formation.size():
		army.append({"id": "srv_%d" % i, "side": "white", "rank": formation[i]["rank"], "x": formation[i]["x"], "y": formation[i]["y"]})
	return army


# --- Looking at the HUD -----------------------------------------------------------------------

func _clock() -> Control:
	for node in ui.find_children("*", "", true, false):
		if node.get_script() and node.get_script().resource_path == "res://ui/hud/TurnTimer.gd":
			return node
	return null


func _clock_text(clock: Control) -> String:
	return (clock.get("_time") as Label).text


func _clock_who(clock: Control) -> String:
	return (clock.get("_who") as Label).text


func _status() -> String:
	return (ui.screen("hud").get("_status") as Label).text


func _hud_label_text(text: String) -> bool:
	return ui.screen("hud").find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == text)


func _ui_text_has(text: String) -> bool:
	return ui.find_children("*", "Label", true, false).any(func(l: Label) -> bool:
		return not l.is_queued_for_deletion() and l.text.contains(text))


func _army_matches(army: Array) -> bool:
	for p: Dictionary in army:
		var piece: Piece3D = board.pieces.get(p["id"])
		if piece == null or piece.cell != Vector2i(p["x"], p["y"]) or piece.rank != p["rank"]:
			return false
	return board.pieces.values().filter(func(piece: Piece3D) -> bool: return piece.side == "white").size() == army.size()


## "rank@x,y" for each placement, sorted: the same army arranged the same way compares equal.
func _cells(placements: Array) -> Array:
	var keys: Array = placements.map(func(p: Dictionary) -> String: return "%s@%d,%d" % [p["rank"], int(p["x"]), int(p["y"])])
	keys.sort()
	return keys


func _posted(path_end: String) -> bool:
	return calls.any(func(c: Array) -> bool: return c[0] == HTTPClient.METHOD_POST and str(c[1]).ends_with(path_end))


func _count(path: String) -> int:
	return calls.filter(func(c: Array) -> bool: return c[0] == HTTPClient.METHOD_POST and c[1] == path).size()


func _last_body(path: String) -> Dictionary:
	for i in range(calls.size() - 1, -1, -1):
		if calls[i][1] == path and calls[i][2] is Dictionary:
			return calls[i][2]
	return {}
