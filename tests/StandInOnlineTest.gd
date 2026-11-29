extends SmokeTestBase
## Quick Match with nobody else looking: after the server's wait (stand_in_after_min/max_seconds)
## a stand-in opponent takes the seat. It looks like any player (a name, a rank, no "AI" anywhere in
## the match), sets up its army, and answers moves; the match plays and ends like any other.
## Against a local backend with a short wait and a fresh database (no other searches):
##   STAND_IN_AFTER_MIN_SECONDS=5 STAND_IN_AFTER_MAX_SECONDS=6 php artisan serve --port=8077 (and reverb:start)
##   godot --headless --path . res://tests/StandInOnlineTest.tscn -- --api-url=http://127.0.0.1:8077
## The PHP dev server can't wait after a response, so the stand-in acts when the client next asks
## (or the scheduler): the waits here are long; on the real server it acts on time.

const SEAT_WAIT := 90.0
const SETUP_WAIT := 120.0
const REPLY_WAIT := 90.0


func _ready() -> void:
	if not local_server_only():
		return  # Never against the live game.
	await boot()
	var stamp := str(Time.get_ticks_usec()).right(7)
	var password := "password123"
	var res := await ApiManager.register("solo" + stamp, "solo%s@example.test" % stamp, password, password)
	check(res.ok, "register a player %s" % res.error)
	check(await GameSession.ensure_realtime(), "realtime configured")

	var found := await GameSession.find_match()
	check(found.ok, "Quick Match search starts %s" % str(found.get("error", "")))
	var started := Time.get_ticks_msec()
	var seated := await wait_until(func() -> bool:
		_poke()
		return GameSession.status() in ["setup", "active"], SEAT_WAIT)
	check(seated, "with nobody else looking, an opponent takes the seat (%d s)" % ((Time.get_ticks_msec() - started) / 1000))
	if not seated:
		finish()
		return

	var view: Dictionary = GameSession.match_view
	var mine := GameSession.my_side()
	var theirs := Ranks.BLACK if mine == Ranks.WHITE else Ranks.WHITE
	var opponent: Dictionary = view.get("players", {}).get(theirs, {})
	var name_text := str(opponent.get("username", ""))
	check(name_text != "" and name_text != ApiManager.user.get("username"), "the opponent has a player's name (%s)" % name_text)
	check(opponent.get("rank_tier") != null, "and a rank")
	var shown := JSON.stringify(view).to_lower()
	check(not shown.contains("stand_in") and not shown.contains("\"bot\"") and not name_text.to_lower().contains("bot"),
		"nothing in the match says it's a stand-in")

	GameSession.submit_setup(board.get_setup_placements())
	started = Time.get_ticks_msec()
	var live := await wait_until(func() -> bool:
		_poke()
		return GameSession.status() == "active", SETUP_WAIT)
	check(live, "the opponent sets up its army and the match starts (%d s)" % ((Time.get_ticks_msec() - started) / 1000))
	if not live:
		finish()
		return

	# Two of my moves and the opponent's answers, whoever starts.
	var answered := 0
	for turn in 4:
		if GameSession.status() != "active":
			break
		if GameSession.is_my_turn():
			await wait_until(func() -> bool: return board._can_interact(), 10.0)
			var move := find_legal_move()
			if move.is_empty():
				break
			var before := GameSession.version
			await tap_move(move["from"], move["to"])
			check(await wait_until(func() -> bool: return GameSession.version > before, 15.0), "my move %d is accepted" % (turn / 2 + 1))
		else:
			var before := GameSession.version
			started = Time.get_ticks_msec()
			var moved := await wait_until(func() -> bool:
				_poke()
				return GameSession.version > before and not board._busy, REPLY_WAIT)
			check(moved, "the opponent answers (%d s)" % ((Time.get_ticks_msec() - started) / 1000))
			if moved:
				answered += 1
	check(answered >= 1, "the opponent played %d move%s" % [answered, "" if answered == 1 else "s"])

	GameSession.resign()
	check(await wait_until(func() -> bool: return GameSession.status() == "finished", 20.0), "resigning ends the match like any other")
	var board_res := await ApiManager.leaderboard("monthly")
	var names: Array = (board_res.data.get("data", []) as Array).map(func(row: Dictionary) -> String: return str(row.get("username", "")))
	check(board_res.ok and not names.has(name_text), "the stand-in isn't on the leaderboard")
	finish()


## The dev server can't act after a response, so ask about the match now and then (the real
## server's stand-ins act on their own time).
var _last_poke := 0
func _poke() -> void:
	if Time.get_ticks_msec() - _last_poke < 2000:
		return
	_last_poke = Time.get_ticks_msec()
	GameSession.refresh()
