class_name LocalArbiter
extends RefCounted
## Full-information referee for offline games: practice against the AI, and AI benchmarks. It
## mirrors the server's rules (docs/API.md and docs/rules.md in the web repo; app/Game/Arbiter,
## Powerups/MatchRules, Powerups/PowerupEngine and MatchPresenter), turn timers and powerups
## included, and produces the same JSON shapes; online matches never use it.
##
## Turn timers are off unless `turn_seconds` > 0. Powerups need set_loadout() per side. Views are
## per viewer so fog of war and every powerup secret hold: view_pieces(), rules_view() and
## observation() only show what that side may know, and redact() conceals a smoke-screened move.
## Effects count turns per side like the server: {type, side, by, from_turn, to_turn, ...}.

const TIMEOUT_FORFEIT := 3       ## Consecutive timeouts by one side that lose the match.
const QUICK_STEP_MAX := 300.0    ## A Quick Step turn shows no clock but still ends after this.
## Effects the opponent can see; the rest stay secret until they trigger.
const VISIBLE_EFFECTS := ["time_extension", "time_squeeze", "quick_step", "freeze", "sabotage",
	"blitz", "time_steal", "roadblock", "haste", "ceasefire", "overclock", "hurry_up", "time_bank",
	"last_second", "morale_boost", "barbed_wire", "flood", "bunker", "radio_silence", "time_loan", "second_wind",
	"last_stand", "red_tape", "rapid_fire", "shield_wall", "hold_the_line", "high_ground", "clock_roulette",
	"sudden_death", "momentum", "momentum_bonus", "mirror_clock", "tariff", "lucky_wheel", "drill_sergeant", "bounty",
	"padlock", "embargo", "keep_out", "firewall", "chess_clock", "pressure_cooker", "speed_bet", "lunge", "knight_hop",
	"hit_and_run", "escort", "dig_in", "resistance", "spoils_of_war", "supply_cache", "ice", "barrage", "no_retreat",
	"lullaby", "spy_patrol", "bait", "wildfire", "pontoon", "rally_to_the_colors", "provoke", "toll_booth", "ante"]
## Effects that change a turn's seconds by their `seconds` (Blitz halves it, Overclock doubles it,
## CAP_EFFECTS cap it).
const CLOCK_EFFECTS := ["time_extension", "time_squeeze", "time_steal", "time_bank", "time_loan", "second_wind",
	"clock_roulette", "momentum_bonus", "lucky_wheel", "chess_clock", "pressure_cooker", "speed_bet"]
## Effects that cap a turn's seconds at their `seconds`: Hurry Up, Sudden Death, Mirror Clock (once its
## turn is timed).
const CAP_EFFECTS := ["hurry_up", "sudden_death", "mirror_clock"]
## Cleanse: the opponent's effects on the user it ends.
const CLEANSABLE := ["freeze", "time_squeeze", "hurry_up", "blitz", "time_steal", "ceasefire", "radio_silence",
	"red_tape", "sabotage", "hold_the_line", "padlock", "embargo", "tariff", "drill_sergeant", "mirror_clock",
	"pressure_cooker", "no_retreat", "lullaby", "provoke", "spy_patrol"]
## Effects that bar squares: Roadblock, Barbed Wire and Wildfire one square ({x, y}), Flood a whole
## column ({x}).
const BARRIER_EFFECTS := ["roadblock", "barbed_wire", "flood", "wildfire"]
const DIRECTIONS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## The targets that pick an enemy piece (a Deflector catches those).
const ENEMY_TARGETS := ["enemy_piece", "own_and_enemy_piece", "two_adjacent_enemy_pieces", "own_and_adjacent_enemy_piece",
	"two_enemy_pieces"]
## Adrenaline: the rank a piece fights with one step up (a 5-star General stays one).
const PROMOTE := {"PVT": "SGT", "SGT": "2LT", "2LT": "1LT", "1LT": "CPT", "CPT": "MAJ", "MAJ": "LTC", "LTC": "COL",
	"COL": "G1", "G1": "G2", "G2": "G3", "G3": "G4", "G4": "G5", "G5": "G5"}

var pieces: Dictionary = {}  # id -> {id, side, rank, x, y}
var turn := Ranks.WHITE
var move_number := 0
var winner := ""
var end_reason := ""
## Every clash with both ranks, for the post-game Battle Recap. Never shown during play.
var clash_log: Array = []

## Turn timer. `clock` returns unix seconds; tests swap in a fake clock.
var turn_seconds := 0             ## Base allotment; 0 = no timers.
var turn_deadline := 0.0          ## When the running turn ends; 0 = no clock.
var turn_paused := false          ## Quick Step: no clock shown (the turn still ends after 5 min).
var turn_allotment := 0           ## Seconds the running turn was given (after modifiers).
var _turn_started := 0.0          ## When the running turn (or its Fresh Clock) began, for Mirror Clock.
var timeouts := {Ranks.WHITE: 0, Ranks.BLACK: 0}
var clock := Callable(Time, "get_unix_time_from_system")

## Powerups each side brought (ids) and which it has used. `powerup_mode` (off, select, random)
## only decides how the hands were dealt (GameSession.start_practice); "off" also refuses any use.
var powerup_mode := PowerupLibrary.MODE_SELECT
var loadouts := {Ranks.WHITE: [], Ranks.BLACK: []}
var used := {Ranks.WHITE: [], Ranks.BLACK: []}
var _used_log := {Ranks.WHITE: [], Ranks.BLACK: []}  # play order, for Recall, Echo and Copycat
var _shown_as := {Ranks.WHITE: {}, Ranks.BLACK: {}}  # card -> the card a Bluff showed the opponent
var _fleeting := {Ranks.WHITE: [], Ranks.BLACK: []}  # Quick Draw: unplayed cards held only for this turn
var _trojans := {Ranks.WHITE: [], Ranks.BLACK: []}   # Trojan Horse: duds in the hand, shown as real cards
var _next_draw := {Ranks.WHITE: "", Ranks.BLACK: ""}  # Foresight: the card the side's next draw hands it

var _pending_flag: Dictionary = {}  # {id, side} while a flag waits out the reply on the goal row
var _next_id := 0
var _eliminated: Array = []  # every removed piece {id, side, rank, x, y}
var _turns := {Ranks.WHITE: 0, Ranks.BLACK: 0}  # turns each side has started
var _usage := {"side": "", "turn": 0, "count": 0}
var _effects: Array = []  # {seq, type, side, by, from_turn?, to_turn?, piece_id?, seconds?, fake_rank?}
var _seq := 0
var _revealed := {Ranks.WHITE: [], Ranks.BLACK: []}  # viewer -> [{piece_id, rank|group|is_flag, source, move_number}]
var _intel := {Ranks.WHITE: [], Ranks.BLACK: []}     # viewer -> [{type, officers|x, move_number}]
var _mines := {Ranks.WHITE: [], Ranks.BLACK: []}     # owner -> [{x, y, until_turn, kind}] (mine | quicksand)
var _fog: Dictionary = {}  # {side, pieces, eliminated, until_turn}: what the opponent sees of `side`
var _smoke := ""           # side whose next move will be hidden
var _chaos := ""           # side whose next move the referee picks at random
var _march: Dictionary = {}  # {side, first} while a Double March runs ("" = first move not made)
var _jammed_until := {Ranks.WHITE: 0.0, Ranks.BLACK: 0.0}
var _last_moved := {Ranks.WHITE: "", Ranks.BLACK: ""}
var _last_move: Dictionary = {}  # the latest move result {side, type, piece_id, from, to, hidden_from_opponent?}


## Places a formation ([{rank, x, y}]). Ids are handed out in shuffled order so they never follow
## rank order.
func deploy(side: String, formation: Array) -> void:
	var shuffled := formation.duplicate()
	shuffled.shuffle()
	for p: Dictionary in shuffled:
		_add_piece(side, str(p["rank"]), Vector2i(int(p["x"]), int(p["y"])))


## Both formations are down: white's first turn (and its clock) begins.
func start() -> void:
	_begin_turn(turn)


func set_loadout(side: String, ids: Array) -> void:
	loadouts[side] = PowerupLibrary.sanitize(ids)
	used[side] = []
	_used_log[side] = []
	_shown_as[side] = {}
	_fleeting[side] = []
	_trojans[side] = []
	_next_draw[side] = ""


func is_over() -> bool:
	return winner != ""


func now() -> float:
	return float(clock.call())


func piece_at(cell: Vector2i) -> Dictionary:
	for p: Dictionary in pieces.values():
		if p["x"] == cell.x and p["y"] == cell.y:
			return p
	return {}


## Everything `side` is allowed to know: its own pieces with ranks, enemy positions without (as
## they stood before a smoke-screened move), plus which of its own pieces are frozen.
func observation(side: String) -> Dictionary:
	var mine: Array = []
	var frozen: Array = []
	for p: Dictionary in pieces.values():
		if p["side"] == side:
			mine.append(p.duplicate())
			if is_frozen(side, p["id"]):
				frozen.append(p["id"])
	var enemy: Array = []
	for p: Dictionary in _enemies_seen_by(side):
		enemy.append({"id": p["id"], "x": p["x"], "y": p["y"]})
	return {"mine": mine, "enemy": enemy, "frozen": frozen, "blocked": blocked_cells(side),
		"no_attack": in_ceasefire(side)}


## [{id, from, to}] for every legal move of `side` (frozen pieces stay put; the second step of a
## Double March uses another piece and can't attack).
func legal_moves(side: String) -> Array[Dictionary]:
	var occupied: Dictionary = {}
	for p: Dictionary in pieces.values():
		occupied[Vector2i(p["x"], p["y"])] = p["side"]
	var first := _march_first(side)
	var reach := [1, 2] if has_haste(side) else [1]
	var moves: Array[Dictionary] = []
	for p: Dictionary in pieces.values():
		if p["side"] != side or p["id"] == first or is_frozen(side, p["id"]):
			continue
		var from := Vector2i(p["x"], p["y"])
		for dir in DIRECTIONS:
			for steps: int in reach:
				var to := from + dir * steps
				if step_problem(side, from, to) != "":
					continue
				if first != "" and occupied.get(to, "") != "":
					continue
				moves.append({"id": p["id"], "from": from, "to": to})
	return moves


## "" when a piece of `side` may step from `from` to `to` right now (MoveRules on the server): one
## square orthogonally, a 2-square straight dash under Haste (never over a piece or a barrier), a
## diagonal step under Lunge or a knight's jump onto an empty square under Knight Hop; never onto its
## own piece or a barred square (Roadblock, Barbed Wire, Flood, fire; a Pontoon crosses them), no
## attack on a piece in a Bunker, no attacks during a Ceasefire, none by a piece a Drill Sergeant
## pinned and none by a Spy under a Spy Patrol; a provoked piece may only attack, and No Retreat stops
## steps back on the enemy's half.
func step_problem(side: String, from: Vector2i, to: Vector2i) -> String:
	if not Ranks.in_bounds(to):
		return "That square is off the board."
	var delta := to - from
	var t: int = _turns[side]
	var dash := (absi(delta.x) == 2 and delta.y == 0) or (absi(delta.y) == 2 and delta.x == 0)
	var lunge := absi(delta.x) == 1 and absi(delta.y) == 1 and not _effect("lunge", side, "", t).is_empty()
	var hop := absi(delta.x) * absi(delta.y) == 2 and not _effect("knight_hop", side, "", t).is_empty()
	var bridged := not _effect("pontoon", side, "", t).is_empty()
	if absi(delta.x) + absi(delta.y) != 1 and not (dash and has_haste(side)) and not lunge and not hop:
		return "Pieces move one square forward, back or sideways."
	if dash:
		var middle := from + delta / 2
		if not piece_at(middle).is_empty() or (is_blocked(middle) and not bridged):
			return "Haste can't jump over pieces or roadblocks."
	var mover := piece_at(from)
	var target := piece_at(to)
	if hop and (not target.is_empty() or mover.get("rank") == "FLG"):
		return "The Flag can't jump." if mover.get("rank") == "FLG" else "A Knight Hop lands on an empty square."
	if not target.is_empty() and target["side"] == side:
		return "You can't capture your own piece."
	if not target.is_empty() and is_bunkered(target["id"]):
		return "That piece is safe in a bunker."
	if int(_effect("hold_the_line", side, "", t).get("y", -1)) == to.y:
		return "They're holding the line: you can't move onto their back row this turn."
	var barrier := "" if bridged else barrier_at(to)
	match barrier:
		"roadblock":
			return "A roadblock stands on that square."
		"barbed_wire":
			return "Barbed wire bars that square."
		"flood":
			return "That column is flooded."
		"wildfire":
			return "That square is on fire."
	if target.is_empty() and not mover.is_empty() and not _effect("provoke", side, mover["id"], t).is_empty():
		return "Provoked: that piece may only attack this turn."
	var back := delta.y < 0 if side == Ranks.WHITE else delta.y > 0
	if back and not is_own_half(side, from) and not _effect("no_retreat", side, "", t).is_empty():
		return "No retreat: your pieces on their half can't step back this turn."
	if not target.is_empty() and mover.get("rank") == "SPY" and not _effect("spy_patrol", side, "", t).is_empty():
		return "A Spy Patrol is out: Spies can't attack this turn."
	if not target.is_empty() and not mover.is_empty() and not _effect("drill_sergeant", side, mover["id"], t).is_empty():
		return "A Drill Sergeant has that piece pinned: it can't attack this turn."
	if not target.is_empty() and in_ceasefire(side):
		return "Ceasefire: you can't attack this turn."
	return ""


## "" when legal, otherwise the reason it isn't.
func validate(side: String, piece_id: String, from: Vector2i, to: Vector2i) -> String:
	if is_over():
		return "The game is over."
	if turn != side:
		return "Not your turn."
	var piece: Dictionary = pieces.get(piece_id, {})
	if piece.is_empty() or piece["side"] != side or Vector2i(piece["x"], piece["y"]) != from:
		return "That piece can't move."
	var problem := step_problem(side, from, to)
	if problem != "":
		return problem
	var target := piece_at(to)
	if is_frozen(side, piece_id):
		return "That piece is frozen."
	var first := _march_first(side)
	if first != "":
		if piece_id == first:
			return "Double March: move a different piece."
		if not target.is_empty():
			return "Double March: the second move can't be an attack."
	return ""


## Applies a validated move and returns its MoveResult (the caller stamps the version). `auto` is
## "" for a player's own move, "timeout" or "chaos" for one the referee played.
func apply(piece_id: String, to: Vector2i, auto := "") -> Dictionary:
	var piece: Dictionary = pieces[piece_id]
	var side: String = piece["side"]
	var from := Vector2i(piece["x"], piece["y"])
	var target := piece_at(to)
	if auto == "":
		timeouts[side] = 0
	var hidden := hides_moves_of(side)
	var delta := to - from
	if (absi(delta.x) == 2 and delta.y == 0) or (absi(delta.y) == 2 and delta.x == 0):
		_consume("haste", side)
	elif absi(delta.x) == 1 and absi(delta.y) == 1:
		_consume("lunge", side)
	elif absi(delta.x) * absi(delta.y) == 2:
		_consume("knight_hop", side)
	if _smoke == side:
		# The opponent keeps seeing this army as it stands now until their turn ends.
		_smoke = ""
		_start_fog(side)
	move_number += 1

	var clash: Variant = null
	var removed: Array = []
	var extras := {}
	var landed := to
	if target.is_empty():
		_place(piece, to)
		landed = _slide(piece, from, to)
		if landed != to:
			extras["slid"] = {"x": to.x, "y": to.y}
	else:
		var fight := _clash(piece, target, to)
		clash = fight[0]
		removed = fight[1]
	var tripped := _trip_mine(side, piece_id, landed, clash, removed, from)
	clash = tripped[0]
	removed = tripped[1]
	var trap: Dictionary = tripped[2]
	var caught := _overwatch(side, piece_id)
	_wiretap(side, piece_id)
	extras.merge(_after_move(side, piece_id, from, landed, clash))
	_eliminated.append_array(removed)
	_last_moved[side] = piece_id

	var fog_lifted := false
	_victory(side, piece_id, removed)
	if not is_over():
		if not _march.is_empty() and _march["side"] == side and _march["first"] == "":
			_march["first"] = piece_id
			if legal_moves(side).is_empty():
				fog_lifted = _end_turn(side)
		else:
			fog_lifted = _end_turn(side)

	var result := {
		"match_id": 0, "move_number": move_number, "type": "move" if clash == null else "clash", "side": side,
		"piece_id": piece_id, "from": {"x": from.x, "y": from.y}, "to": {"x": landed.x, "y": landed.y}, "clash": clash,
		"turn": null if is_over() else turn, "timer": timer(),
	}
	if auto != "":
		result["auto"] = true
		result[auto] = true
	result.merge(trap)
	result.merge(extras)
	if not caught.is_empty():
		result["overwatch"] = caught
	if hidden:
		result["hidden_from_opponent"] = true
	if fog_lifted:
		result["fog_lifted"] = true
	_last_move = {"side": side, "type": result["type"], "piece_id": piece_id, "from": result["from"], "to": result["to"],
		"hidden_from_opponent": hidden}
	return result


func resign(side: String) -> void:
	_finish(Ranks.opponent(side), "resignation")


## The move result as `viewer` may see it (MatchPresenter::concealed): an enemy move behind a
## smoke screen loses its piece and squares; a clash only shows which of `viewer`'s pieces fell,
## and `viewer`'s own Fortify or Mine going off.
static func redact(result: Dictionary, viewer: String) -> Dictionary:
	if not result.get("hidden_from_opponent", false) or result.get("side") == viewer:
		return result
	var concealed := {}
	for key: String in result:
		if not key in ["piece_id", "from", "to", "clash", "hidden_from_opponent", "quicksand", "tripwire", "overwatch", "spring",
				"pit", "slid", "hit_and_run", "escort", "woke", "cache"]:
			concealed[key] = result[key]
	# The viewer's own traps report what they caught without saying which piece.
	if result.get("quicksand") is Dictionary:
		concealed["quicksand"] = {"x": result["quicksand"]["x"], "y": result["quicksand"]["y"], "turns": result["quicksand"]["turns"]}
	if result.get("tripwire") is Dictionary:
		concealed["tripwire"] = {"x": result["tripwire"]["x"], "y": result["tripwire"]["y"]}
	if result.get("overwatch") is Dictionary:
		concealed["overwatch"] = {"turns": result["overwatch"]["turns"]}
	if result.get("spring") is Dictionary:
		concealed["spring"] = {"x": result["spring"]["x"], "y": result["spring"]["y"]}
	if result.get("pit") is Dictionary:
		concealed["pit"] = {"x": result["pit"]["x"], "y": result["pit"]["y"]}
	var clash: Variant = result.get("clash")
	if clash is Dictionary:
		var defender: Variant = clash.get("defender_id")
		var view := {"defender_id": defender,
			"eliminated": clash.get("eliminated", []).filter(func(id: Variant) -> bool: return id == defender)}
		if str(clash.get("outcome")) in ["bounce", "mine"]:
			view["outcome"] = clash["outcome"]
		if clash.has("mine"):
			view["mine"] = clash["mine"]
		if defender != null and clash.get("saved", []).has(defender):
			view["saved"] = [defender]
		clash = view
	concealed["clash"] = clash
	concealed["hidden"] = true
	return concealed


## Pieces as a MatchView list for `viewer`: enemy ranks hidden until the game is over (unless
## learned through powerups), the enemy army as it stood before a smoke-screened move.
func view_pieces(viewer: String) -> Array:
	var list: Array = []
	for p: Dictionary in pieces.values():
		if p["side"] == viewer:
			list.append(p.duplicate())
	if is_over():
		for p: Dictionary in pieces.values():
			if p["side"] != viewer:
				list.append(p.duplicate())
		return list
	for p: Dictionary in _enemies_seen_by(viewer):
		var shown: Dictionary = p.duplicate()
		var known := known_rank(viewer, p["id"])
		shown["rank"] = known if known != "" else null
		list.append(shown)
	return list


# --- Turn timer -----------------------------------------------------------------------------------

## The running turn's clock, shaped like MatchPresenter::timer().
func timer() -> Dictionary:
	var active := not is_over() and turn != "" and turn_deadline > 0.0
	var shown := active and not turn_paused
	var at := now()
	return {
		"turn": turn if active else null,
		"deadline": _iso(turn_deadline) if shown else null,
		"deadline_ms": int(turn_deadline * 1000.0) if shown else null,
		"remaining_ms": maxi(0, int((turn_deadline - at) * 1000.0)) if shown else null,
		"seconds": turn_allotment if shown else null,
		"paused": active and turn_paused,
		"server_time": _iso(at),
		"server_time_ms": int(at * 1000.0),
	}


## Seconds left on the running turn's clock, or INF without one.
func time_left() -> float:
	if turn_deadline <= 0.0 or is_over():
		return INF
	return turn_deadline - now()


## Call regularly: once the running turn's clock has run out, plays a random legal move for that
## side (both steps of a Double March), a pass if nothing can move, or forfeits on its third
## timeout in a row; under Last Second the turn just passes. Returns the results in order (empty
## when the clock hasn't run out).
func check_timeout() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if is_over() or turn_deadline <= 0.0 or now() < turn_deadline:
		return results
	var side := turn
	if not _effect("last_second", side, "", _turns[side]).is_empty():
		var passed := pass_turn(side, "timeout", "last_second")
		passed["last_second"] = true
		results.append(passed)
		return results
	timeouts[side] += 1
	if timeouts[side] >= TIMEOUT_FORFEIT:
		_finish(Ranks.opponent(side), "timeout")
		results.append({"type": "forfeit", "side": side, "timeout": true, "turn": null, "timer": timer()})
		return results
	return auto_move(side, "timeout")


## Chaos Order: true when the side to move must have its move played for it right now.
func forced_move_pending() -> bool:
	return not is_over() and _chaos != "" and _chaos == turn


func play_forced() -> Array[Dictionary]:
	_chaos = ""
	return auto_move(turn, "chaos")


## The referee plays `side`'s turn: a random legal move (both steps of a Double March), or a pass.
func auto_move(side: String, flag: String) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var move := random_move(side)
	if move.is_empty():
		results.append(pass_turn(side, flag))
		return results
	results.append(apply(move["id"], move["to"], flag))
	if not is_over() and turn == side:
		results.append_array(auto_move(side, flag))
	return results


## Nothing can move (everything frozen), or Last Second let the clock run out: the turn passes. A
## TurnPassed payload.
func pass_turn(side: String, flag := "", reason := "no_legal_moves") -> Dictionary:
	var lifted := _end_turn(side)
	var result := {"type": "pass", "side": side, "reason": reason, "turn": null if is_over() else turn,
		"move_number": move_number, "timer": timer()}
	if flag != "":
		result["auto"] = true
		result[flag] = true
	if lifted:
		result["fog_lifted"] = true
	return result


## Any legal move at random, preferring pieces other than the Flag and never sending the Flag into
## an attack (RandomMover::pick).
func random_move(side: String) -> Dictionary:
	var moves := legal_moves(side)
	var pool := moves.filter(func(m: Dictionary) -> bool: return pieces[m["id"]]["rank"] != "FLG")
	if pool.is_empty():
		pool = moves.filter(func(m: Dictionary) -> bool: return piece_at(m["to"]).is_empty())
	if pool.is_empty():
		pool = moves
	return pool.pick_random() if not pool.is_empty() else {}


## The latest move result {side, type, piece_id, from, to, hidden_from_opponent} ({} before any).
func last_move() -> Dictionary:
	return _last_move


## Every piece of `side` eliminated so far, oldest first.
func fallen(side: String) -> Array:
	return _eliminated.filter(func(p: Dictionary) -> bool: return p["side"] == side)


func jammed(side: String) -> bool:
	return now() < float(_jammed_until[side])


# --- Powerups -----------------------------------------------------------------------------------

## Uses powerup `id` for `side` (target: {piece_id?, piece_ids?, x?, y?}). Returns {ok, error,
## result: {id, private}, event: PowerupUsed payload (no version), ends_turn, forget}. `private`
## is only for `side`; `event.public` is what both players are told; `forget` lists the pieces
## whose secrets the opponent just lost (Shuffle, Shell Game...), so an AI opponent can forget them.
func use_powerup(side: String, id: String, target := {}) -> Dictionary:
	if is_over():
		return _fail("The match is not in progress.")
	if turn != side:
		return _fail("Powerups can only be used on your turn.")
	if powerup_mode == PowerupLibrary.MODE_OFF:
		return _fail("Powerups are off in this match.")
	if not loadouts[side].has(id):
		return _fail("You didn't bring that powerup to this match.")
	if used[side].has(id):
		return _fail("You already used that powerup in this match.")
	if is_padlocked(side, id):
		return _fail("That card is padlocked for now.")
	if is_sabotaged(side):
		return _fail("Sabotaged! You can't use powerups this turn.")
	if PowerupLibrary.kind(id) == "intel" and in_radio_silence(side):
		return _fail("Radio silence! No intel powerups this turn.")
	if id in PowerupLibrary.GAINERS and in_embargo(side):
		return _fail("Embargo! You can't play cards that add cards to a hand this turn.")
	if used_this_turn(side) >= per_turn_limit(side, _turns[side]):
		return _fail("You can't use another powerup this turn.")
	# A Trojan slipped in by the opponent is a dud: no Counterspell needed, no effect, seconds lost.
	var trojan: bool = _trojans[side].has(id)
	# An opponent's Counterspell eats the card (never a Dispel): spent, no effect, the turn goes on.
	var countered := not trojan and id != "dispel" and _consume("counterspell", side)
	# Backfire: the card works for the opponent instead.
	var backfire := not trojan and not countered and _spring_trap("backfire", side)
	var outcome: Dictionary
	if trojan:
		outcome = {"private": {"trojan": true}, "public": {"trojan": true}, "ends_turn": false}
	elif countered:
		outcome = {"private": {"countered": true}, "public": {"countered": true}, "ends_turn": false}
	elif backfire:
		outcome = _reverse(id, side)
		outcome["private"] = {"backfired": outcome["private"]}
		outcome["public"] = {"backfired": outcome["public"]}
	else:
		outcome = _apply_powerup(id, side, target)
	if outcome.has("error"):
		return _fail(outcome["error"])
	var ends_turn: bool = outcome.get("ends_turn", PowerupLibrary.consumes_turn(id))
	# Mimicry: the card also works for the opponent.
	var mimic := _reverse(id, side) if not trojan and not countered and not backfire and _spring_trap("mimicry", side) else {}
	if not mimic.is_empty() and not mimic["public"].get("fizzled", false):
		outcome["removed"] = outcome.get("removed", []) + mimic.get("removed", [])
		for part: String in ["private", "public"]:
			var told: Dictionary = outcome.get(part, {}).duplicate()
			told["mimicked"] = mimic["public"].duplicate(true)
			outcome[part] = told
	# Toll Booth: the first card of the turn uses the turn up.
	var tolled := not ends_turn and used_this_turn(side) == 0 and not _effect("toll_booth", side, "", _turns[side]).is_empty()
	if tolled:
		ends_turn = true

	used[side].append(id)
	_used_log[side].append(id)
	_usage = {"side": side, "turn": _turns[side], "count": used_this_turn(side) + 1}
	if trojan:
		_cut_clock(PowerupLibrary.TROJAN_SECONDS)
	# Intercept: the opponent gets a copy of the card.
	var intercept := _effect("intercept", side, "", _turns[side])
	if not intercept.is_empty():
		_effects.erase(intercept)
		if not loadouts[Ranks.opponent(side)].has(id):
			_give_card(Ranks.opponent(side), id)
	# Cards that eliminate pieces (Sapper, Sharpshooter): the fallen count like a clash's.
	var removed: Array = outcome.get("removed", [])
	var losses := {} if removed.is_empty() else _after_losses(removed)
	_eliminated.append_array(removed)
	var captured: Array = removed.filter(func(gone: Dictionary) -> bool: return gone["rank"] == "FLG")
	_release_reserve(side)
	# Insurance: a countered card comes back to the hand.
	var insured := countered and _consume("insurance", side)
	if insured:
		used[side].erase(id)
		_fleeting[side].erase(id)
		outcome["private"]["insured"] = true
		outcome["public"]["insured"] = true
	var tariff := _tariff(side, ends_turn)
	var shown: String = outcome.get("shown_as", id)  # A Bluff shows the opponent another card.
	if shown != id:
		_shown_as[side][id] = shown
	var lifted := false
	if not captured.is_empty():
		_finish(Ranks.opponent(captured[0]["side"]), "flag_captured")
	elif ends_turn:
		move_number += 1
		timeouts[side] = 0
		lifted = _end_turn(side)
	var event := {"match_id": 0, "side": side, "id": shown, "name": PowerupLibrary.display_name(shown),
		"public": outcome.get("public", {}), "ends_turn": ends_turn, "turn": null if is_over() else turn, "timer": timer()}
	if lifted:
		event["fog_lifted"] = true
	if countered:
		event["countered"] = true
	if tariff > 0:
		event["tariff"] = tariff
	if not intercept.is_empty():
		event["intercepted"] = true
	if tolled:
		event["toll"] = true
	if not losses.is_empty():
		event["losses"] = losses
	return {"ok": true, "error": "", "result": {"id": id, "private": outcome.get("private", {})}, "event": event,
		"ends_turn": ends_turn, "forget": outcome.get("forget", [])}


func can_use_powerup(side: String, id: String) -> bool:
	return not is_over() and turn == side and loadouts[side].has(id) and not used[side].has(id) \
		and not is_sabotaged(side) and used_this_turn(side) < per_turn_limit(side, _turns[side]) \
		and not (PowerupLibrary.kind(id) == "intel" and in_radio_silence(side)) and not is_padlocked(side, id) \
		and not (id in PowerupLibrary.GAINERS and in_embargo(side))


## Padlock: `side` can't play that card during its current turn.
func is_padlocked(side: String, id: String) -> bool:
	for e: Dictionary in _effects:
		if e["type"] == "padlock" and e["side"] == side and e["card"] == id \
				and _turns[side] >= int(e["from_turn"]) and _turns[side] <= int(e["to_turn"]):
			return true
	return false


## Embargo: `side` can't play cards that add cards to a hand this turn.
func in_embargo(side: String) -> bool:
	return not _effect("embargo", side, "", _turns[side]).is_empty()


## Quick Draw: whether that card is only in `side`'s hand until its turn ends.
func is_fleeting(side: String, id: String) -> bool:
	return _fleeting[side].has(id) and not used[side].has(id)


## How many powerups `side` may play in that turn of its own: one under Red Tape, two more after a
## Dig In and with Rapid Fire.
func per_turn_limit(side: String, at_turn: int) -> int:
	var limit := 1 if not _effect("red_tape", side, "", at_turn).is_empty() else PowerupLibrary.MAX_PER_TURN
	limit += PowerupLibrary.DIG_IN_EXTRA if not _effect("dig_in", side, "", at_turn).is_empty() else 0
	return limit + (PowerupLibrary.RAPID_FIRE_EXTRA if not _effect("rapid_fire", side, "", at_turn).is_empty() else 0)


## How many cards `side` has played so far (Late Bloomer).
func played_count(side: String) -> int:
	return _used_log[side].size()


## The cards `side` played, as its opponent saw them (a Bluff shows as another card).
func shown_used(side: String) -> Array:
	return used[side].map(func(card: String) -> String: return _shown_as[side].get(card, card))


func used_this_turn(side: String) -> int:
	return int(_usage["count"]) if _usage["side"] == side and _usage["turn"] == _turns[side] else 0


## Frozen (Freeze, Blizzard, traps...) or asleep (Lullaby): the piece can't move this turn of its side.
func is_frozen(side: String, piece_id: String) -> bool:
	return not _effect("freeze", side, piece_id, _turns[side]).is_empty() or not _effect("lullaby", side, piece_id, _turns[side]).is_empty()


func is_sabotaged(side: String) -> bool:
	return not _effect("sabotage", side, "", _turns[side]).is_empty()


## Haste: this turn the side may dash one piece 2 squares in a straight line.
func has_haste(side: String) -> bool:
	return not _effect("haste", side, "", _turns[side]).is_empty()


## Ceasefire: the side may not attack during its current turn.
func in_ceasefire(side: String) -> bool:
	return not _effect("ceasefire", side, "", _turns[side]).is_empty()


## A Roadblock, Barbed Wire or fire stands on the square, or its column is flooded: no piece may enter it.
func is_blocked(cell: Vector2i) -> bool:
	return barrier_at(cell) != ""


## The barrier on the square ("roadblock", "barbed_wire", "wildfire" or "flood"), or "".
func barrier_at(cell: Vector2i) -> String:
	for e: Dictionary in _effects:
		if e["type"] in BARRIER_EFFECTS and e["x"] == cell.x and (e["type"] == "flood" or e["y"] == cell.y):
			return e["type"]
	return ""


## Bunker: the piece can't be attacked.
func is_bunkered(piece_id: String) -> bool:
	for e: Dictionary in _effects:
		if e["type"] == "bunker" and e["piece_id"] == piece_id:
			return true
	return false


## Radio Silence: the side may not play intel powerups during its current turn.
func in_radio_silence(side: String) -> bool:
	return not _effect("radio_silence", side, "", _turns[side]).is_empty()


## Every square no piece may move onto right now: barred squares (a flooded column whole) and the
## squares of pieces in a Bunker; with `side`, also the back row its opponent is holding.
func blocked_cells(side := "") -> Array:
	var cells: Array = []
	var held := _effect("hold_the_line", side, "", _turns.get(side, 0)) if side != "" else {}
	if not held.is_empty():
		for x in Ranks.COLS:
			cells.append(Vector2i(x, int(held["y"])))
	for e: Dictionary in _effects:
		if e["type"] in ["roadblock", "barbed_wire", "wildfire"]:
			cells.append(Vector2i(e["x"], e["y"]))
		elif e["type"] == "flood":
			for y in Ranks.ROWS:
				cells.append(Vector2i(e["x"], y))
		elif e["type"] == "bunker" and pieces.has(e["piece_id"]):
			cells.append(Vector2i(pieces[e["piece_id"]]["x"], pieces[e["piece_id"]]["y"]))
	return cells


## True while `side`'s moves are announced without positions (armed smoke or its fog).
func hides_moves_of(side: String) -> bool:
	return _smoke == side or _fog.get("side", "") == side


## The rank `viewer` has learned for an enemy piece ("" if none). Decoys make it a lie.
func known_rank(viewer: String, piece_id: String) -> String:
	var rank := ""
	for entry: Dictionary in _revealed[viewer]:
		if entry["piece_id"] == piece_id and entry.has("rank"):
			rank = entry["rank"]
	return rank


## Boot Camp: lets `viewer` see an enemy piece's real rank (the drills before Fog of War show
## their targets).
func reveal_to(viewer: String, piece_id: String) -> void:
	var piece: Dictionary = pieces.get(piece_id, {})
	if not piece.is_empty() and piece["side"] != viewer:
		_reveal(viewer, {"piece_id": piece_id, "rank": piece["rank"], "source": "tutorial"})


## Rule state for `viewer`, merged into its MatchView next to `pieces` (MatchPresenter::forSide).
func rules_view(viewer: String) -> Dictionary:
	var enemy := Ranks.opponent(viewer)
	var clock_view := timer()
	var shown_ids: Array = _enemies_seen_by(viewer).map(func(p: Dictionary) -> String: return p["id"])
	var mines: Array = []
	for m: Dictionary in _mines[viewer]:
		mines.append({"x": m["x"], "y": m["y"], "kind": m.get("kind", "mine"),
			"turns_left": _turns_left({"side": viewer, "from_turn": m.get("from_turn", 0), "to_turn": m["until_turn"]})})
	var slots: Array = []
	for id: String in loadouts[viewer]:
		var slot := {"id": id, "used": used[viewer].has(id)}
		if _shown_as[viewer].has(id):
			slot["shown_as"] = _shown_as[viewer][id]
		if is_fleeting(viewer, id):
			slot["fleeting"] = true
		slots.append(slot)
	var my_turn := turn == viewer and not is_over()
	var next_turn: int = _turns[viewer] if my_turn else _turns[viewer] + 1
	var sabotage := _effect("sabotage", viewer, "", -1)
	var eliminated := {Ranks.WHITE: 0, Ranks.BLACK: 0}
	for gone: Dictionary in _eliminated:
		eliminated[gone["side"]] += 1
	if fog_against(viewer):
		eliminated[enemy] = _fog["eliminated"]
	return {
		"eliminated": eliminated,
		"turn_deadline": clock_view["deadline"],
		"turn_seconds": clock_view["seconds"],
		"base_turn_seconds": turn_seconds if turn_seconds > 0 else null,
		"server_time": clock_view["server_time"],
		"timer": clock_view,
		"powerup_mode": powerup_mode,
		"powerups": {"mine": slots, "opponent_used": shown_used(enemy), "turn_number": _turns[viewer],
			"used_this_turn": used_this_turn(viewer) if my_turn else 0, "per_turn": per_turn_limit(viewer, next_turn),
			"blocked": not _effect("sabotage", viewer, "", next_turn).is_empty(),
			"blocked_until_turn": sabotage.get("to_turn")},
		"revealed": _revealed[viewer].filter(func(e: Dictionary) -> bool: return is_over() or shown_ids.has(e["piece_id"])),
		"intel": _intel[viewer].duplicate(true),
		"effects": _effects_view(viewer),
		"fog": fog_against(viewer) and not is_over(),
		"mines": mines,
		"jammed_until": {Ranks.WHITE: _iso(_jammed_until[Ranks.WHITE]) if jammed(Ranks.WHITE) else null,
			Ranks.BLACK: _iso(_jammed_until[Ranks.BLACK]) if jammed(Ranks.BLACK) else null},
	}


## Smoke cast by `viewer`'s opponent is hiding their army from `viewer`.
func fog_against(viewer: String) -> bool:
	return not _fog.is_empty() and _fog["side"] == Ranks.opponent(viewer)


static func is_own_half(side: String, cell: Vector2i) -> bool:
	if not Ranks.in_bounds(cell):
		return false
	return cell.y * 2 < Ranks.ROWS if side == Ranks.WHITE else cell.y * 2 >= Ranks.ROWS


static func back_row(side: String) -> int:
	return 0 if side == Ranks.WHITE else Ranks.ROWS - 1


# --- Powerup effects (PowerupEngine) --------------------------------------------------------------

## {private, public, forget} on success, {error} when the target doesn't fit.
func _apply_powerup(id: String, side: String, target: Dictionary) -> Dictionary:
	var deflected := _deflected(id, side, target)
	if not deflected.is_empty():
		return deflected
	var enemy := Ranks.opponent(side)
	var now_turn: int = _turns[side]
	var next: int = _turns[enemy] + 1
	match id:
		"time_extension":
			return _window(id, side, side, now_turn + 1, PowerupLibrary.BUFF_TURNS, PowerupLibrary.TIME_BONUS)
		"time_squeeze":
			return _window(id, enemy, side, next, PowerupLibrary.BUFF_TURNS, -PowerupLibrary.TIME_PENALTY)
		"quick_step":
			return _window(id, side, side, now_turn + 1, 1)
		"sabotage":
			return _window(id, enemy, side, next, PowerupLibrary.SABOTAGE_TURNS)
		"freeze":
			var victim := _enemy_piece(side, target)
			if victim.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			_add_effect("freeze", enemy, side, {"piece_id": victim["id"], "from_turn": next, "to_turn": next + PowerupLibrary.FREEZE_TURNS - 1})
			var frozen := {"piece_id": victim["id"], "turns": PowerupLibrary.FREEZE_TURNS}
			return {"private": frozen, "public": frozen}
		"fortify":
			var guarded := _own_piece(side, target)
			if guarded.is_empty():
				return {"error": "Pick one of your pieces."}
			_add_effect("fortify", side, side, {"piece_id": guarded["id"], "from_turn": now_turn, "to_turn": now_turn + PowerupLibrary.FORTIFY_TURNS})
			return {"private": {"piece_id": guarded["id"], "turns": PowerupLibrary.FORTIFY_TURNS}}
		"decoy":
			var disguised := _own_piece(side, target)
			if disguised.is_empty():
				return {"error": "Pick one of your pieces."}
			var fake := _fake_rank(disguised)
			_add_effect("decoy", side, side, {"piece_id": disguised["id"], "fake_rank": fake})
			return {"private": {"piece_id": disguised["id"], "fake_rank": fake}}
		"second_chance", "rally_cry":
			_add_effect(id, side, side, {})
			return {}
		"spy_card":
			var hidden := _unidentified(side)
			if hidden.is_empty():
				return {"error": "Every enemy piece is already revealed."}
			var spied: Dictionary = hidden.pick_random()
			var rank := _apparent_rank(spied)
			_reveal(side, {"piece_id": spied["id"], "rank": rank, "source": "spy_card"})
			return {"private": {"piece_id": spied["id"], "rank": rank}}
		"insight":
			var officers := 0
			for p: Dictionary in _side_pieces(enemy):
				if int(Ranks.INFO[p["rank"]]["power"]) >= int(Ranks.INFO["SGT"]["power"]):
					officers += 1
			_intel[side].append({"type": "insight", "officers": officers, "move_number": move_number})
			return {"private": {"officers": officers}}
		"intel_leak":
			var last: String = _last_moved[enemy]
			if last == "":
				return {"error": "The enemy hasn't moved yet."}
			if not pieces.has(last):
				return {"error": "The last enemy piece to move is no longer on the board."}
			var rank := _apparent_rank(pieces[last])
			_reveal(side, {"piece_id": last, "rank": rank, "source": "intel_leak"})
			return {"private": {"piece_id": last, "rank": rank}}
		"recon_drone":
			var scanned := _enemy_piece(side, target)
			if scanned.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			var is_flag := _apparent_rank(scanned) == "FLG"
			_reveal(side, {"piece_id": scanned["id"], "is_flag": is_flag, "source": "recon_drone"})
			return {"private": {"piece_id": scanned["id"], "is_flag": is_flag}}
		"scout_report":
			var hidden: Array = _side_pieces(enemy).filter(func(p: Dictionary) -> bool: return not _knows_group(side, p["id"]))
			if hidden.is_empty():
				return {"error": "No hidden enemy pieces are left to scout."}
			hidden.shuffle()
			var report: Array = []
			for scouted: Dictionary in hidden.slice(0, PowerupLibrary.SCOUT_COUNT):
				var group := PowerupLibrary.group_of(_apparent_rank(scouted))
				_reveal(side, {"piece_id": scouted["id"], "group": group, "source": "scout_report"})
				report.append({"piece_id": scouted["id"], "group": group})
			return {"private": {"pieces": report}, "public": {"count": report.size()}}
		"flag_hunter":
			var flag := _seen_flag(side)
			if flag.is_empty():
				return {"error": "The enemy Flag is not on the board."}
			_intel[side].append({"type": "flag_hunter", "x": flag["x"], "move_number": move_number})
			return {"private": {"x": flag["x"]}}
		"swap":
			var ids: Variant = target.get("piece_ids")
			if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String or ids[0] == ids[1]:
				return {"error": "Pick two of your pieces."}
			var a := _own_piece(side, {"piece_id": ids[0]})
			var b := _own_piece(side, {"piece_id": ids[1]})
			if a.is_empty() or b.is_empty():
				return {"error": "Pick two of your pieces."}
			if is_frozen(side, a["id"]) or is_frozen(side, b["id"]):
				return {"error": "That piece is frozen."}
			if (a["rank"] == "FLG" and b["y"] == Ranks.goal_row(side)) or (b["rank"] == "FLG" and a["y"] == Ranks.goal_row(side)):
				return {"error": "The Flag can't be swapped onto the enemy's back row."}
			var cell_a := Vector2i(a["x"], a["y"])
			var cell_b := Vector2i(b["x"], b["y"])
			_place(a, cell_b)
			_place(b, cell_a)
			_drop_pending_flag([a["id"], b["id"]])
			var info := {"pieces": [{"id": a["id"], "x": cell_b.x, "y": cell_b.y}, {"id": b["id"], "x": cell_a.x, "y": cell_a.y}]}
			return {"private": info, "public": info}
		"teleport":
			var jumper := _own_piece(side, target)
			if jumper.is_empty():
				return {"error": "Pick one of your pieces."}
			if is_frozen(side, jumper["id"]):
				return {"error": "That piece is frozen."}
			var cell := _cell(target)
			if cell == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if not Ranks.is_home_cell(side, cell) or not piece_at(cell).is_empty() or is_blocked(cell):
				return {"error": "Pick an empty square in your three home rows."}
			return _relocate(jumper, cell)
		"mine_field":
			return _bury(side, target, now_turn, "mine", PowerupLibrary.MINE_TURNS)
		"reinforcement":
			var cell := _cell(target)
			if cell == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if cell.y != back_row(side) or not piece_at(cell).is_empty() or is_blocked(cell):
				return {"error": "Pick an empty square on your back row."}
			var index := -1
			for i in _eliminated.size():
				if _eliminated[i]["side"] == side and _eliminated[i]["rank"] == "PVT":
					index = i
					break
			if index < 0:
				return {"error": "None of your Privates has been eliminated."}
			_eliminated.remove_at(index)
			var recruit := _add_piece(side, "PVT", cell)
			# The rules say what came back, so the opponent knows it is a Private.
			_reveal(enemy, {"piece_id": recruit["id"], "rank": "PVT", "source": "reinforcement"})
			return {"private": {"piece": {"id": recruit["id"], "x": cell.x, "y": cell.y, "rank": "PVT"}},
				"public": {"piece": {"id": recruit["id"], "x": cell.x, "y": cell.y}}}
		"shuffle":
			var pending: String = _pending_flag.get("id", "")
			var hidden: Array = _side_pieces(side).filter(func(p: Dictionary) -> bool:
				return p["id"] != pending and known_rank(enemy, p["id"]) == "")
			var pairs: Array = []
			for i in hidden.size():
				for j in range(i + 1, hidden.size()):
					var a: Dictionary = hidden[i]
					var b: Dictionary = hidden[j]
					var flag_onto_goal: bool = (a["rank"] == "FLG" and b["y"] == Ranks.goal_row(side)) \
						or (b["rank"] == "FLG" and a["y"] == Ranks.goal_row(side))
					if a["rank"] != b["rank"] and not flag_onto_goal:
						pairs.append([a, b])
			if pairs.is_empty():
				return {"error": "You have no hidden pieces to shuffle."}
			var pair: Array = pairs.pick_random()
			var rank: String = pair[0]["rank"]
			pair[0]["rank"] = pair[1]["rank"]
			pair[1]["rank"] = rank
			var ids: Array = [pair[0]["id"], pair[1]["id"]]
			_revealed[enemy] = _revealed[enemy].filter(func(e: Dictionary) -> bool: return not ids.has(e["piece_id"]))
			return {"private": {"piece_ids": ids}, "forget": ids}
		"smoke_screen":
			_smoke = side
			return {}
		"chaos_order":
			_chaos = enemy
			return {}
		"double_march":
			_march = {"side": side, "first": ""}
			return {}
		"jammer":
			_jammed_until[enemy] = now() + PowerupLibrary.JAM_SECONDS
			var info := {"side": enemy, "jammed_until": _iso(_jammed_until[enemy])}
			return {"private": info, "public": info}
		"blitz":
			_add_effect("blitz", side, side, {"from_turn": now_turn + 1, "to_turn": now_turn + PowerupLibrary.BLITZ_TURNS})
			_add_effect("blitz", enemy, side, {"from_turn": next, "to_turn": next + PowerupLibrary.BLITZ_TURNS - 1})
			return {"private": {"turns": PowerupLibrary.BLITZ_TURNS}, "public": {"turns": PowerupLibrary.BLITZ_TURNS}}
		"time_steal":
			var turns := PowerupLibrary.STEAL_TURNS
			_add_effect("time_steal", side, side, {"from_turn": now_turn + 1, "to_turn": now_turn + turns, "seconds": PowerupLibrary.STEAL_SECONDS})
			_add_effect("time_steal", enemy, side, {"from_turn": next, "to_turn": next + turns - 1, "seconds": -PowerupLibrary.STEAL_SECONDS})
			var stolen := {"turns": turns, "seconds": PowerupLibrary.STEAL_SECONDS}
			return {"private": stolen, "public": stolen}
		"sonar_ping":
			var count := 0
			for seen: Dictionary in _enemies_seen_by(side):
				if is_own_half(side, Vector2i(seen["x"], seen["y"])):
					count += 1
			_intel[side].append({"type": "sonar_ping", "count": count, "move_number": move_number})
			return {"private": {"count": count}}
		"spy_alarm":
			var alarm := false
			for seen: Dictionary in _enemies_seen_by(side):
				if not pieces.has(seen["id"]) or _apparent_rank(pieces[seen["id"]]) != "SPY":
					continue
				for p: Dictionary in _side_pieces(side):
					if absi(p["x"] - seen["x"]) + absi(p["y"] - seen["y"]) == 1:
						alarm = true
			_intel[side].append({"type": "spy_alarm", "alarm": alarm, "move_number": move_number})
			return {"private": {"alarm": alarm}}
		"radar_sweep":
			var center := _cell(target)
			if center == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var found := false
			for seen: Dictionary in _enemies_seen_by(side):
				if pieces.has(seen["id"]) and absi(seen["x"] - center.x) <= 1 and absi(seen["y"] - center.y) <= 1 \
						and PowerupLibrary.group_of(_apparent_rank(pieces[seen["id"]])) == "general":
					found = true
			_intel[side].append({"type": "radar_sweep", "x": center.x, "y": center.y, "found": found, "move_number": move_number})
			return {"private": {"x": center.x, "y": center.y, "found": found}}
		"code_breaker":
			if _lockbox(enemy):
				return _lockboxed()
			var cards: Array = loadouts[enemy].filter(func(card: String) -> bool: return not used[enemy].has(card))
			_intel[side].append({"type": "code_breaker", "cards": cards.duplicate(), "move_number": move_number})
			return {"private": {"cards": cards}}
		"interrogation":
			var suspect := _enemy_piece(side, target)
			if suspect.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			var seen_at := Vector2i(suspect["x"], suspect["y"])
			for seen: Dictionary in _enemies_seen_by(side):
				if seen["id"] == suspect["id"]:
					seen_at = Vector2i(seen["x"], seen["y"])
			var adjacent := false
			for p: Dictionary in _side_pieces(side):
				if absi(p["x"] - seen_at.x) + absi(p["y"] - seen_at.y) == 1:
					adjacent = true
			if not adjacent:
				return {"error": "Pick an enemy piece standing next to one of yours."}
			var told := _apparent_rank(suspect)
			_reveal(side, {"piece_id": suspect["id"], "rank": told, "source": "interrogation"})
			return {"private": {"piece_id": suspect["id"], "rank": told}}
		"retreat":
			var runner := _own_piece(side, target)
			if runner.is_empty():
				return {"error": "Pick one of your pieces."}
			if is_frozen(side, runner["id"]):
				return {"error": "That piece is frozen."}
			var dest := _straight(runner, -1 if side == Ranks.WHITE else 1, PowerupLibrary.RETREAT_SQUARES)
			if dest.y == runner["y"]:
				return {"error": "That piece has no room to fall back."}
			return _relocate(runner, dest)
		"haste":
			return _window(id, side, side, now_turn, 1)
		"roadblock":
			var spot := _cell(target)
			if spot == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if not piece_at(spot).is_empty() or is_blocked(spot):
				return {"error": "Pick an empty square."}
			_add_effect("roadblock", enemy, side, {"x": spot.x, "y": spot.y, "from_turn": next, "to_turn": next + PowerupLibrary.ROADBLOCK_TURNS - 1})
			var barred := {"x": spot.x, "y": spot.y, "turns": PowerupLibrary.ROADBLOCK_TURNS}
			return {"private": barred, "public": barred}
		"quicksand":
			return _bury(side, target, now_turn, "quicksand", PowerupLibrary.QUICKSAND_TURNS)
		"counterspell":
			_add_effect("counterspell", enemy, side, {})
			return {}
		"trench":
			var dug := _own_piece(side, target)
			if dug.is_empty():
				return {"error": "Pick one of your pieces."}
			_add_effect("trench", side, side, {"piece_id": dug["id"], "from_turn": now_turn + 1, "to_turn": now_turn + PowerupLibrary.TRENCH_TURNS})
			return {"private": {"piece_id": dug["id"], "turns": PowerupLibrary.TRENCH_TURNS}}
		"ceasefire":
			return _window(id, enemy, side, next, PowerupLibrary.CEASEFIRE_TURNS)
		"counter_intel":
			var wiped: Array = []
			for entry: Dictionary in _revealed[enemy]:
				if not wiped.has(entry["piece_id"]):
					wiped.append(entry["piece_id"])
			_revealed[enemy] = []
			return {"private": {"wiped": wiped.size()}, "public": {"wiped": wiped.size()}, "forget": wiped}
		"promotion":
			var recruit := _own_piece(side, target)
			if recruit.is_empty() or recruit["rank"] != "PVT":
				return {"error": "Pick one of your Privates."}
			recruit["rank"] = "SGT"
			_revealed[enemy] = _revealed[enemy].filter(func(e: Dictionary) -> bool: return e["piece_id"] != recruit["id"])
			return {"private": {"piece_id": recruit["id"], "rank": "SGT"}, "forget": [recruit["id"]]}
		"recall":
			var back := ""
			for i in range(_used_log[side].size() - 1, -1, -1):
				var card: String = _used_log[side][i]
				if card != "recall" and used[side].has(card):
					back = card
					break
			if back == "":
				return {"error": "You haven't played another powerup yet."}
			used[side].erase(back)
			_fleeting[side].erase(back)
			return {"private": {"recalled": back}, "public": {"recalled": back}}
		"overclock":
			return _window(id, side, side, now_turn + 1, PowerupLibrary.OVERCLOCK_TURNS)
		"fresh_clock":
			if turn_paused or turn_seconds <= 0 or turn_deadline <= 0.0:
				return {"error": "Your clock isn't running this turn."}
			turn_deadline = now() + float(turn_allotment)
			_turn_started = now()
			timeouts[side] = 0
			return {"private": {"seconds": turn_allotment}, "public": {"seconds": turn_allotment}}
		"hurry_up":
			return _window(id, enemy, side, next, 1, PowerupLibrary.HURRY_UP_SECONDS)
		"time_bank":
			var banked := PowerupLibrary.TIME_BANK_SECONDS
			_add_effect("time_bank", side, side, {"from_turn": now_turn + 1, "to_turn": now_turn + 1, "seconds": -banked})
			_add_effect("time_bank", side, side, {"from_turn": now_turn + 2, "to_turn": now_turn + 1 + PowerupLibrary.TIME_BANK_TURNS, "seconds": banked})
			var bank := {"turns": PowerupLibrary.TIME_BANK_TURNS, "seconds": banked}
			return {"private": bank, "public": bank}
		"last_second":
			return _window(id, side, side, now_turn, PowerupLibrary.LAST_SECOND_TURNS)
		"eagle_eye":
			var hidden := _unidentified(side)
			if hidden.is_empty():
				return {"error": "Every enemy piece is already revealed."}
			hidden.shuffle()
			var report: Array = []
			for spied: Dictionary in hidden.slice(0, PowerupLibrary.EAGLE_EYE_PIECES):
				var rank := _apparent_rank(spied)
				_reveal(side, {"piece_id": spied["id"], "rank": rank, "source": "eagle_eye"})
				report.append({"piece_id": spied["id"], "rank": rank})
			return {"private": {"pieces": report}}
		"wiretap":
			_add_effect("wiretap", enemy, side, {"from_turn": next, "to_turn": next + PowerupLibrary.WIRETAP_TURNS - 1, "left": PowerupLibrary.WIRETAP_PIECES})
			return {"private": {"turns": PowerupLibrary.WIRETAP_TURNS, "pieces": PowerupLibrary.WIRETAP_PIECES}}
		"heat_map":
			var counts := [0, 0, 0]
			for seen: Dictionary in _enemies_seen_by(side):
				if pieces.has(seen["id"]) and _apparent_rank(pieces[seen["id"]]) in PowerupLibrary.OFFICER_RANKS:
					counts[floori(int(seen["x"]) * 3.0 / Ranks.COLS)] += 1
			_intel[side].append({"type": "heat_map", "counts": counts.duplicate(), "move_number": move_number})
			return {"private": {"counts": counts}}
		"wargame":
			var ids: Variant = target.get("piece_ids")
			if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String:
				return {"error": "Pick one of your pieces and an enemy piece."}
			var mine := _own_piece(side, {"piece_id": ids[0]})
			if mine.is_empty():
				return {"error": "Pick one of your pieces."}
			var foe := _enemy_piece(side, {"piece_id": ids[1]})
			if foe.is_empty():
				return {"error": _enemy_error(side, ids[1])}
			var outcome: String = {"attacker": "win", "defender": "lose", "both": "tie"}[Ranks.resolve_clash(mine["rank"], _apparent_rank(foe))]
			var game := {"piece_id": foe["id"], "mine_id": mine["id"], "rank": mine["rank"], "outcome": outcome}
			var entry := game.duplicate()
			entry["type"] = "wargame"
			entry["move_number"] = move_number
			_intel[side].append(entry)
			return {"private": game}
		"flag_sense":
			var flag := _seen_flag(side)
			if flag.is_empty():
				return {"error": "The enemy Flag is not on the board."}
			var steps := 999
			for p: Dictionary in _side_pieces(side):
				steps = mini(steps, absi(p["x"] - flag["x"]) + absi(p["y"] - flag["y"]))
			_intel[side].append({"type": "flag_sense", "steps": steps, "move_number": move_number})
			return {"private": {"steps": steps}}
		"census":
			var privates := _side_pieces(enemy).filter(func(p: Dictionary) -> bool: return p["rank"] == "PVT").size()
			_intel[side].append({"type": "census", "privates": privates, "move_number": move_number})
			return {"private": {"privates": privates}}
		"satellite_scan":
			var center := _cell(target)
			if center == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var found: Array = []
			for seen: Dictionary in _enemies_seen_by(side):
				if not pieces.has(seen["id"]) or absi(seen["x"] - center.x) > 1 or absi(seen["y"] - center.y) > 1:
					continue
				var group := PowerupLibrary.group_of(_apparent_rank(pieces[seen["id"]]))
				_reveal(side, {"piece_id": seen["id"], "group": group, "source": "satellite_scan"})
				found.append({"piece_id": seen["id"], "group": group})
			return {"private": {"x": center.x, "y": center.y, "pieces": found}}
		"lie_detector":
			var tested := _enemy_piece(side, target)
			if tested.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			var lie := _effect("decoy", enemy, tested["id"])
			if not lie.is_empty():
				_effects.erase(lie)
				_revealed[side] = _revealed[side].filter(func(e: Dictionary) -> bool: return e["piece_id"] != tested["id"])
			var verdict := {"piece_id": tested["id"], "decoy": not lie.is_empty()}
			_intel[side].append({"type": "lie_detector", "piece_id": tested["id"], "decoy": not lie.is_empty(), "move_number": move_number})
			return {"private": verdict}
		"spy_catcher":
			var spies: Array = _side_pieces(enemy).filter(func(p: Dictionary) -> bool:
				return known_rank(side, p["id"]) != "SPY" and _apparent_rank(p) == "SPY")
			if spies.is_empty():
				_intel[side].append({"type": "spy_catcher", "found": false, "move_number": move_number})
				return {"private": {"found": false}}
			var caught: Dictionary = spies.pick_random()
			_reveal(side, {"piece_id": caught["id"], "rank": "SPY", "source": "spy_catcher"})
			return {"private": {"found": true, "piece_id": caught["id"], "rank": "SPY"}}
		"debrief":
			for i in range(clash_log.size() - 1, -1, -1):
				var fight: Dictionary = clash_log[i]
				var winner: Dictionary = {"attacker": fight["attacker"], "defender": fight["defender"]}.get(fight["outcome"], {})
				var loser: Dictionary = {"attacker": fight["defender"], "defender": fight["attacker"]}.get(fight["outcome"], {})
				if winner.is_empty() or loser["side"] != side or not pieces.has(winner["id"]) or pieces[winner["id"]]["side"] == side:
					continue
				var told := _apparent_rank(pieces[winner["id"]])
				_reveal(side, {"piece_id": winner["id"], "rank": told, "source": "debrief"})
				return {"private": {"piece_id": winner["id"], "rank": told}}
			return {"error": "No enemy piece that beat one of yours is still on the board."}
		"flank":
			var flanker := _own_piece(side, target)
			if flanker.is_empty():
				return {"error": "Pick one of your pieces."}
			if is_frozen(side, flanker["id"]):
				return {"error": "That piece is frozen."}
			var cell := _cell(target)
			if cell == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if absi(cell.x - flanker["x"]) != 1 or absi(cell.y - flanker["y"]) != 1 or not piece_at(cell).is_empty() or is_blocked(cell):
				return {"error": "Pick an empty square diagonally next to that piece."}
			if flanker["rank"] == "FLG" and cell.y == Ranks.goal_row(side):
				return {"error": "The Flag can't be moved onto the enemy's back row."}
			return _relocate(flanker, cell)
		"charge":
			var charger := _own_piece(side, target)
			if charger.is_empty():
				return {"error": "Pick one of your pieces."}
			if is_frozen(side, charger["id"]):
				return {"error": "That piece is frozen."}
			if charger["rank"] == "FLG":
				return {"error": "The Flag can't charge."}
			var end := _straight(charger, 1 if side == Ranks.WHITE else -1, PowerupLibrary.CHARGE_SQUARES)
			if end.y == charger["y"]:
				return {"error": "That piece has no room to charge."}
			return _relocate(charger, end)
		"leapfrog":
			var jumper := _own_piece(side, target)
			if jumper.is_empty():
				return {"error": "Pick one of your pieces."}
			if is_frozen(side, jumper["id"]):
				return {"error": "That piece is frozen."}
			var cell := _cell(target)
			if cell == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var delta := cell - Vector2i(jumper["x"], jumper["y"])
			var line := (absi(delta.x) == 2 and delta.y == 0) or (delta.x == 0 and absi(delta.y) == 2)
			if not line or piece_at(Vector2i(jumper["x"], jumper["y"]) + delta / 2).is_empty() or not piece_at(cell).is_empty() or is_blocked(cell):
				return {"error": "Pick the empty square just beyond a piece next to yours."}
			if jumper["rank"] == "FLG" and cell.y == Ranks.goal_row(side):
				return {"error": "The Flag can't be moved onto the enemy's back row."}
			return _relocate(jumper, cell)
		"formation":
			var anchor := _own_piece(side, target)
			if anchor.is_empty():
				return {"error": "Pick one of your pieces."}
			var step := 1 if side == Ranks.WHITE else -1
			var marched: Array = []
			for p: Dictionary in _side_pieces(side):
				var ahead := Vector2i(p["x"], p["y"] + step)
				if p["y"] != anchor["y"] or p["rank"] == "FLG" or is_frozen(side, p["id"]) or not Ranks.in_bounds(ahead) \
						or not piece_at(ahead).is_empty() or is_blocked(ahead):
					continue
				marched.append({"id": p["id"], "from": {"x": p["x"], "y": p["y"]}, "to": {"x": ahead.x, "y": ahead.y}})
				_place(p, ahead)
			if marched.is_empty():
				return {"error": "None of your pieces in that row can advance."}
			marched.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["from"]["x"] < b["from"]["x"])
			return {"private": {"pieces": marched}, "public": {"pieces": marched}}
		"tornado":
			var ids: Variant = target.get("piece_ids")
			if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String or ids[0] == ids[1]:
				return {"error": "Pick two enemy pieces side by side."}
			var a := _enemy_piece(side, {"piece_id": ids[0]})
			var b := _enemy_piece(side, {"piece_id": ids[1]})
			if a.is_empty() or b.is_empty():
				return {"error": _enemy_error(side, ids[0] if a.is_empty() else ids[1])}
			if absi(a["x"] - b["x"]) + absi(a["y"] - b["y"]) != 1 or a["y"] in [0, Ranks.ROWS - 1] or b["y"] in [0, Ranks.ROWS - 1]:
				return {"error": "Pick two enemy pieces side by side, off the back rows."}
			var cell_a := Vector2i(a["x"], a["y"])
			var cell_b := Vector2i(b["x"], b["y"])
			_place(a, cell_b)
			_place(b, cell_a)
			var twisted := {"pieces": [{"id": a["id"], "x": cell_b.x, "y": cell_b.y}, {"id": b["id"], "x": cell_a.x, "y": cell_a.y}]}
			return {"private": twisted, "public": twisted}
		"wildcard":
			var pool: Array = PowerupLibrary.ids().filter(func(card: String) -> bool: return replayable(card))
			pool.shuffle()
			for card: String in pool:
				var inner := _replay(card, side)
				if not inner.has("error"):
					return inner
			return {"error": "No powerup could be played right now."}
		"coin_flip":
			var hidden := _unidentified(side)
			if hidden.is_empty():
				return {"error": "Every enemy piece is already revealed."}
			var heads := randi() % 2 == 1
			var viewer := side if heads else enemy
			var pool := hidden if heads else _unidentified(enemy)
			if pool.is_empty():
				return {"private": {"heads": false}, "public": {"heads": false}}
			var flipped: Dictionary = pool.pick_random()
			var shown := _apparent_rank(flipped)
			_reveal(viewer, {"piece_id": flipped["id"], "rank": shown, "source": "coin_flip"})
			return {"private": {"heads": heads, "piece_id": flipped["id"], "rank": shown}, "public": {"heads": heads}}
		"morale_boost":
			return _window(id, side, side, now_turn, PowerupLibrary.MORALE_BOOST_TURNS)
		"earthquake":
			_effects = _effects.filter(func(e: Dictionary) -> bool: return not e["type"] in BARRIER_EFFECTS + ["bunker", "freeze", "lullaby", "ice"])
			_mines = {Ranks.WHITE: [], Ranks.BLACK: []}
			return {}
		"rewind":
			var last := _last_move
			var visible: bool = not last.is_empty() and last["side"] == enemy and last["type"] == "move" and not last.get("hidden_from_opponent", false)
			var mover: Dictionary = pieces.get(str(last.get("piece_id", "")), {}) if visible else {}
			var back := Vector2i(int(last["from"]["x"]), int(last["from"]["y"])) if visible else Vector2i(-1, -1)
			if mover.is_empty() or mover["x"] != int(last["to"]["x"]) or mover["y"] != int(last["to"]["y"]) \
					or not piece_at(back).is_empty() or is_blocked(back):
				return {"error": "Their last move can't be rewound."}
			return _relocate(mover, back)
		"booby_trap", "overwatch", "camouflage":
			var guarded := _own_piece(side, target)
			if guarded.is_empty():
				return {"error": "Pick one of your pieces."}
			var turns: int = {"booby_trap": PowerupLibrary.BOOBY_TRAP_TURNS, "overwatch": PowerupLibrary.OVERWATCH_TURNS,
				"camouflage": PowerupLibrary.CAMOUFLAGE_TURNS}[id]
			_add_effect(id, side, side, {"piece_id": guarded["id"], "from_turn": now_turn + 1, "to_turn": now_turn + turns})
			return {"private": {"piece_id": guarded["id"], "turns": turns}}
		"barbed_wire":
			var spot := _cell(target)
			if spot == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if not piece_at(spot).is_empty() or is_blocked(spot):
				return {"error": "Pick an empty square."}
			var wired: Array = []
			for x: int in [spot.x - 1, spot.x, spot.x + 1]:
				var cell := Vector2i(x, spot.y)
				if Ranks.in_bounds(cell) and piece_at(cell).is_empty() and not is_blocked(cell):
					_add_effect("barbed_wire", enemy, side, {"x": x, "y": spot.y, "from_turn": next, "to_turn": next + PowerupLibrary.BARBED_WIRE_TURNS - 1})
					wired.append({"x": x, "y": spot.y})
			var wire := {"cells": wired, "turns": PowerupLibrary.BARBED_WIRE_TURNS}
			return {"private": wire, "public": wire}
		"flood":
			var spot := _cell(target)
			if spot == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			for e: Dictionary in _effects:
				if e["type"] == "flood" and e["x"] == spot.x:
					return {"error": "That column is already flooded."}
			_add_effect("flood", enemy, side, {"x": spot.x, "from_turn": next, "to_turn": next + PowerupLibrary.FLOOD_TURNS - 1})
			var water := {"x": spot.x, "turns": PowerupLibrary.FLOOD_TURNS}
			return {"private": water, "public": water}
		"tripwire":
			return _bury(side, target, now_turn, "tripwire", PowerupLibrary.TRIPWIRE_TURNS)
		"mine_cluster":
			var buried := _bury(side, target, now_turn, "mine", PowerupLibrary.MINE_CLUSTER_TURNS)
			if buried.has("error"):
				return buried
			var center := Vector2i(int(buried["private"]["x"]), int(buried["private"]["y"]))
			var cluster: Array = [{"x": center.x, "y": center.y}]
			var spots: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)] \
				.map(func(d: Vector2i) -> Vector2i: return center + d).filter(func(c: Vector2i) -> bool: return _trap_spot(side, c))
			if not spots.is_empty():
				var extra: Vector2i = spots.pick_random()
				_mines[side].append({"x": extra.x, "y": extra.y, "from_turn": now_turn + 1, "until_turn": now_turn + PowerupLibrary.MINE_CLUSTER_TURNS, "kind": "mine"})
				cluster.append({"x": extra.x, "y": extra.y})
			buried["private"]["mines"] = cluster
			return buried
		"mutiny":
			var rebel := _enemy_piece(side, target)
			if rebel.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			if rebel["rank"] != "PVT":
				var stayed := {"piece_id": rebel["id"], "defected": false}
				return {"private": stayed, "public": stayed.duplicate()}
			var cell := Vector2i(rebel["x"], rebel["y"])
			pieces.erase(rebel["id"])
			_effects = _effects.filter(func(e: Dictionary) -> bool: return e.get("piece_id", "") != rebel["id"])
			_revealed[side] = _revealed[side].filter(func(e: Dictionary) -> bool: return e["piece_id"] != rebel["id"])
			var recruit := _add_piece(side, "PVT", cell)
			_reveal(enemy, {"piece_id": recruit["id"], "rank": "PVT", "source": "mutiny"})
			return {"private": {"piece_id": rebel["id"], "defected": true, "piece": {"id": recruit["id"], "x": cell.x, "y": cell.y, "rank": "PVT"}},
				"public": {"piece_id": rebel["id"], "defected": true, "piece": {"id": recruit["id"], "x": cell.x, "y": cell.y}}}
		"radio_silence":
			return _window(id, enemy, side, next, PowerupLibrary.RADIO_SILENCE_TURNS)
		"decoy_flag":
			var dressed := _own_piece(side, target)
			if dressed.is_empty():
				return {"error": "Pick one of your pieces."}
			if dressed["rank"] == "FLG":
				return {"error": "Pick a piece that isn't your Flag."}
			var old := _effect("decoy", side, dressed["id"])
			if not old.is_empty():
				_effects.erase(old)
			_add_effect("decoy", side, side, {"piece_id": dressed["id"], "fake_rank": "FLG"})
			return {"private": {"piece_id": dressed["id"], "fake_rank": "FLG"}}
		"shell_game":
			var ids: Variant = target.get("piece_ids")
			if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String or ids[0] == ids[1]:
				return {"error": "Pick two of your pieces side by side."}
			var a := _own_piece(side, {"piece_id": ids[0]})
			var b := _own_piece(side, {"piece_id": ids[1]})
			if a.is_empty() or b.is_empty():
				return {"error": "Pick one of your pieces."}
			if absi(a["x"] - b["x"]) + absi(a["y"] - b["y"]) != 1:
				return {"error": "Pick two of your pieces side by side."}
			if a["rank"] == b["rank"]:
				return {"error": "Those two pieces have the same rank."}
			if _pending_flag.get("id", "") in [a["id"], b["id"]]:
				return {"error": "Your Flag waiting on their back row can't join in."}
			if (a["rank"] == "FLG" and b["y"] == Ranks.goal_row(side)) or (b["rank"] == "FLG" and a["y"] == Ranks.goal_row(side)):
				return {"error": "The Flag can't be swapped onto the enemy's back row."}
			var rank: String = a["rank"]
			a["rank"] = b["rank"]
			b["rank"] = rank
			var pair: Array = [a["id"], b["id"]]
			_revealed[enemy] = _revealed[enemy].filter(func(e: Dictionary) -> bool: return not pair.has(e["piece_id"]))
			return {"private": {"piece_ids": pair}, "forget": pair}
		"bunker":
			var sheltered := _own_piece(side, target)
			if sheltered.is_empty():
				return {"error": "Pick one of your pieces."}
			_add_effect("bunker", enemy, side, {"piece_id": sheltered["id"], "from_turn": next, "to_turn": next + PowerupLibrary.BUNKER_TURNS - 1})
			var shelter := {"piece_id": sheltered["id"], "turns": PowerupLibrary.BUNKER_TURNS}
			return {"private": shelter, "public": shelter.duplicate()}
		"field_medic":
			var cell := _cell(target)
			if cell == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if cell.y != back_row(side) or not piece_at(cell).is_empty() or is_blocked(cell):
				return {"error": "Pick an empty square on your back row."}
			var index := -1
			for i in range(_eliminated.size() - 1, -1, -1):
				if _eliminated[i]["side"] == side and _eliminated[i]["rank"] != "FLG":
					index = i
					break
			if index < 0:
				return {"error": "None of your pieces has been eliminated."}
			var rank: String = _eliminated[index]["rank"]
			_eliminated.remove_at(index)
			var patient := _add_piece(side, rank, cell)
			_reveal(enemy, {"piece_id": patient["id"], "rank": rank, "source": "field_medic"})
			return {"private": {"piece": {"id": patient["id"], "x": cell.x, "y": cell.y, "rank": rank}},
				"public": {"piece": {"id": patient["id"], "x": cell.x, "y": cell.y}}}
		"commission":
			var officer := _own_piece(side, target)
			if officer.is_empty() or not PowerupLibrary.COMMISSION.has(officer["rank"]):
				return {"error": "Pick one of your officers from Sergeant to Lieutenant Colonel."}
			officer["rank"] = PowerupLibrary.COMMISSION[officer["rank"]]
			_revealed[enemy] = _revealed[enemy].filter(func(e: Dictionary) -> bool: return e["piece_id"] != officer["id"])
			return {"private": {"piece_id": officer["id"], "rank": officer["rank"]}, "forget": [officer["id"]]}
		"supply_drop":
			var dropped := _draw(side, 1, ["supply_drop"])
			if dropped.is_empty():
				return {"error": "There is nothing left to drop."}
			return {"private": {"card": dropped[0]}}
		"time_loan":
			if turn_paused or turn_seconds <= 0 or turn_deadline <= 0.0:
				return {"error": "Your clock isn't running this turn."}
			turn_deadline += float(PowerupLibrary.TIME_LOAN_SECONDS)
			turn_allotment += PowerupLibrary.TIME_LOAN_SECONDS
			_add_effect("time_loan", side, side, {"from_turn": now_turn + 1, "to_turn": now_turn + PowerupLibrary.TIME_LOAN_TURNS, "seconds": -PowerupLibrary.TIME_LOAN_COST})
			var loan := {"seconds": PowerupLibrary.TIME_LOAN_SECONDS, "turns": PowerupLibrary.TIME_LOAN_TURNS, "cost": PowerupLibrary.TIME_LOAN_COST}
			return {"private": loan, "public": loan.duplicate()}
		"second_wind":
			if _behind(side) < 1:
				return {"error": _behind_error(1)}
			return _window(id, side, side, now_turn + 1, PowerupLibrary.SECOND_WIND_TURNS, PowerupLibrary.SECOND_WIND_SECONDS)
		"hunch":
			var asked := _enemy_piece(side, target)
			if asked.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			var general := PowerupLibrary.group_of(_apparent_rank(asked)) == "general"
			if general:
				_reveal(side, {"piece_id": asked["id"], "group": "general", "source": "hunch"})
			_intel[side].append({"type": "hunch", "piece_id": asked["id"], "general": general, "move_number": move_number})
			return {"private": {"piece_id": asked["id"], "general": general}}
		"sleeper_agent":
			var mark := _enemy_piece(side, target)
			if mark.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			var wake := now_turn + PowerupLibrary.SLEEPER_AGENT_TURNS
			_add_effect("sleeper_agent", side, side, {"piece_id": mark["id"], "from_turn": wake, "to_turn": wake})
			return {"private": {"piece_id": mark["id"], "turns": PowerupLibrary.SLEEPER_AGENT_TURNS}}
		"spy_network":
			var spies := _side_pieces(side).filter(func(p: Dictionary) -> bool: return p["rank"] == "SPY")
			if spies.is_empty():
				return {"error": "You have no Spy on the board."}
			var heard: Array = []
			for seen: Dictionary in _enemies_seen_by(side):
				if not pieces.has(seen["id"]) or not spies.any(func(spy: Dictionary) -> bool: return absi(spy["x"] - seen["x"]) + absi(spy["y"] - seen["y"]) == 1):
					continue
				var rank := _apparent_rank(pieces[seen["id"]])
				_reveal(side, {"piece_id": seen["id"], "rank": rank, "source": "spy_network"})
				heard.append({"piece_id": seen["id"], "rank": rank})
			if heard.is_empty():
				return {"error": "None of your Spies is next to an enemy piece."}
			return {"private": {"pieces": heard}}
		"underdog":
			if _behind(side) < PowerupLibrary.UNDERDOG_MARGIN:
				return {"error": _behind_error(PowerupLibrary.UNDERDOG_MARGIN)}
			var hidden := _unidentified(side)
			if hidden.is_empty():
				return {"error": "Every enemy piece is already revealed."}
			hidden.shuffle()
			var report: Array = []
			for spied: Dictionary in hidden.slice(0, PowerupLibrary.UNDERDOG_PIECES):
				var rank := _apparent_rank(spied)
				_reveal(side, {"piece_id": spied["id"], "rank": rank, "source": "underdog"})
				report.append({"piece_id": spied["id"], "rank": rank})
			return {"private": {"pieces": report}}
		"static":
			var noise := _window(id, enemy, side, next, PowerupLibrary.STATIC_TURNS)
			noise["public"] = {}
			return noise
		"flag_sprint":
			var flag := _own_rank(side, "FLG")
			if flag.is_empty():
				return {"error": "Your Flag is not on the board."}
			if is_frozen(side, flag["id"]):
				return {"error": "That piece is frozen."}
			var cell := _cell(target)
			if cell == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var delta := cell - Vector2i(flag["x"], flag["y"])
			var steps := absi(delta.x) + absi(delta.y)
			var clear := (delta.x == 0) != (delta.y == 0) and steps <= 2
			for i in range(1, steps + 1):
				var along := Vector2i(flag["x"], flag["y"]) + delta / steps * i
				clear = clear and piece_at(along).is_empty() and not is_blocked(along)
			if not clear:
				return {"error": "Pick an empty square 1 or 2 steps straight from your Flag."}
			if cell.y == Ranks.goal_row(side):
				return {"error": "The Flag can't be moved onto the enemy's back row."}
			return _relocate(flag, cell)
		"colonels_command":
			var colonels := _side_pieces(side).filter(func(p: Dictionary) -> bool: return p["rank"] == "COL")
			if colonels.is_empty():
				return {"error": "You have no Colonel on the board."}
			var stepper := _own_piece(side, target)
			if stepper.is_empty():
				return {"error": "Pick one of your pieces."}
			if is_frozen(side, stepper["id"]):
				return {"error": "That piece is frozen."}
			if not colonels.any(func(c: Dictionary) -> bool: return absi(c["x"] - stepper["x"]) + absi(c["y"] - stepper["y"]) == 1):
				return {"error": "Pick a piece next to your Colonel."}
			var cell := _cell(target)
			if cell == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if absi(cell.x - stepper["x"]) + absi(cell.y - stepper["y"]) != 1 or not piece_at(cell).is_empty() or is_blocked(cell):
				return {"error": "Pick an empty square next to that piece."}
			if stepper["rank"] == "FLG" and cell.y == Ranks.goal_row(side):
				return {"error": "The Flag can't be moved onto the enemy's back row."}
			return _relocate(stepper, cell)
		"echo":
			var previous: String = _used_log[side][-1] if used_this_turn(side) > 0 and not _used_log[side].is_empty() else ""
			if previous == "":
				return {"error": "Play another card first this turn."}
			if not replayable(previous):
				return {"error": "Echo can't repeat that card."}
			return _replay(previous, side)
		"last_stand":
			if _behind(side) < 1:
				return {"error": _behind_error(1)}
			return _window(id, side, side, now_turn, PowerupLibrary.LAST_STAND_TURNS)
		"switcheroo":
			var ids: Variant = target.get("piece_ids")
			if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String or ids[0] == ids[1]:
				return {"error": "Pick one of your pieces and an enemy piece next to it."}
			var mine := _own_piece(side, {"piece_id": ids[0]})
			if mine.is_empty():
				return {"error": "Pick one of your pieces."}
			var foe := _enemy_piece(side, {"piece_id": ids[1]})
			if foe.is_empty():
				return {"error": _enemy_error(side, ids[1])}
			if is_frozen(side, mine["id"]):
				return {"error": "That piece is frozen."}
			if absi(mine["x"] - foe["x"]) + absi(mine["y"] - foe["y"]) != 1 or mine["y"] in [0, Ranks.ROWS - 1] or foe["y"] in [0, Ranks.ROWS - 1]:
				return {"error": "Pick one of your pieces and an enemy piece next to it, off the back rows."}
			var cell_a := Vector2i(mine["x"], mine["y"])
			var cell_b := Vector2i(foe["x"], foe["y"])
			_place(mine, cell_b)
			_place(foe, cell_a)
			var traded := {"pieces": [{"id": mine["id"], "x": cell_b.x, "y": cell_b.y}, {"id": foe["id"], "x": cell_a.x, "y": cell_a.y}]}
			return {"private": traded, "public": traded}
		"rapid_fire":
			return _window(id, side, side, now_turn, 1)
		"copycat":
			var seen_last: String = _used_log[enemy][-1] if not _used_log[enemy].is_empty() else ""
			if seen_last == "":
				return {"error": "They haven't played a card yet."}
			seen_last = _shown_as[enemy].get(seen_last, seen_last)
			if not replayable(seen_last):
				return {"error": "Their last card can't be copied."}
			return _replay(seen_last, side)
		"gambit":
			var pawn := _own_piece(side, target)
			if pawn.is_empty() or pawn["rank"] != "PVT":
				return {"error": "Pick one of your Privates."}
			var near: Array = _enemies_seen_by(side).filter(func(seen: Dictionary) -> bool:
				return pieces.has(seen["id"]) and absi(seen["x"] - pawn["x"]) + absi(seen["y"] - pawn["y"]) == 1)
			if near.is_empty():
				return {"error": "No enemy piece stands next to that Private."}
			pieces.erase(pawn["id"])
			_effects = _effects.filter(func(e: Dictionary) -> bool: return e.get("piece_id", "") != pawn["id"])
			_eliminated.append(pawn.duplicate())
			var unmasked: Array = []
			for seen: Dictionary in near:
				var rank := _apparent_rank(pieces[seen["id"]])
				_reveal(side, {"piece_id": seen["id"], "rank": rank, "source": "gambit"})
				unmasked.append({"piece_id": seen["id"], "rank": rank})
			return {"private": {"piece_id": pawn["id"], "pieces": unmasked}, "public": {"piece_id": pawn["id"]}}
		"card_swap":
			if _lockbox(enemy):
				return _lockboxed()
			var pairs: Array = []
			for give: String in _unplayed(side):
				for take: String in _unplayed(enemy):
					if give != "card_swap" and not loadouts[side].has(take) and not loadouts[enemy].has(give):
						pairs.append([give, take])
			if pairs.is_empty():
				return {"error": "There are no two cards to swap."}
			var pair: Array = pairs.pick_random()
			_replace_slot(side, pair[0], pair[1])
			_replace_slot(enemy, pair[1], pair[0])
			var swapped := {"gave": pair[0], "took": pair[1]}
			return {"private": swapped, "public": swapped.duplicate()}
		"spring_trap":
			return _bury(side, target, now_turn, "spring", PowerupLibrary.SPRING_TRAP_TURNS)
		"red_tape":
			return _window(id, enemy, side, next, PowerupLibrary.RED_TAPE_TURNS)
		"bluff":
			var fakes: Array = PowerupLibrary.BLUFF_POOL.filter(func(card: String) -> bool: return not loadouts[side].has(card))
			var fake: String = fakes.pick_random()
			return {"private": {"shown_as": fake}, "shown_as": fake}
		"blizzard":
			var center := _cell(target)
			if center == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var iced: Array = []
			for seen: Dictionary in _enemies_seen_by(side):
				if pieces.has(seen["id"]) and absi(seen["x"] - center.x) <= 1 and absi(seen["y"] - center.y) <= 1:
					_add_effect("freeze", enemy, side, {"piece_id": seen["id"], "from_turn": next, "to_turn": next + PowerupLibrary.BLIZZARD_TURNS - 1})
					iced.append(seen["id"])
			if iced.is_empty():
				return {"error": "No enemy piece stands in that area."}
			var storm := {"x": center.x, "y": center.y, "piece_ids": iced, "turns": PowerupLibrary.BLIZZARD_TURNS}
			return {"private": storm, "public": storm}
		"vengeance":
			_add_effect("vengeance", side, side, {"from_turn": now_turn + 1, "to_turn": now_turn + PowerupLibrary.VENGEANCE_TURNS})
			return {"private": {"turns": PowerupLibrary.VENGEANCE_TURNS}}
		"pickpocket":
			if _lockbox(enemy):
				return _lockboxed()
			var loot: Array = _unplayed(enemy).filter(func(card: String) -> bool: return not loadouts[side].has(card))
			if loot.is_empty():
				return {"error": "They have no card you could take."}
			var card: String = loot.pick_random()
			_take_card(enemy, card)
			_give_card(side, card)
			return {"private": {"card": card}, "public": {"card": card}}
		"generals_presence":
			if _own_rank(side, "G5").is_empty():
				return {"error": "Your 5-star General is not on the board."}
			var presence := _window(id, enemy, side, next, PowerupLibrary.GENERALS_PRESENCE_TURNS)
			presence["public"] = {}
			return presence
		"shield_wall":
			var anchor := _own_piece(side, target)
			if anchor.is_empty():
				return {"error": "Pick one of your pieces."}
			return _window(id, enemy, side, next, PowerupLibrary.SHIELD_WALL_TURNS, 0, int(anchor["y"]))
		"hold_the_line":
			return _window(id, enemy, side, next, PowerupLibrary.HOLD_THE_LINE_TURNS, 0, back_row(side))
		"high_ground":
			var hill := _cell(target)
			if hill == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if not piece_at(hill).is_empty() or is_blocked(hill):
				return {"error": "Pick an empty square."}
			_add_effect("high_ground", side, side, {"x": hill.x, "y": hill.y, "from_turn": now_turn + 1, "to_turn": now_turn + PowerupLibrary.HIGH_GROUND_TURNS})
			var claim := {"x": hill.x, "y": hill.y, "turns": PowerupLibrary.HIGH_GROUND_TURNS}
			return {"private": claim, "public": claim}
		"cleanse":
			var before := _effects.size()
			_effects = _effects.filter(func(e: Dictionary) -> bool: return not (e["side"] == side and e["by"] != side and e["type"] in CLEANSABLE))
			var cleaned := {"cleared": before - _effects.size()}
			return {"private": cleaned, "public": cleaned.duplicate()}
		"demolition":
			var spot := _cell(target)
			if spot == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var standing := piece_at(spot)
			var blown := ""
			for e: Dictionary in _effects.duplicate():
				var barrier: bool = e["type"] in BARRIER_EFFECTS and e["x"] == spot.x and (e["type"] == "flood" or e["y"] == spot.y)
				var bunker: bool = e["type"] == "bunker" and not standing.is_empty() and e["piece_id"] == standing["id"]
				if barrier or bunker:
					_effects.erase(e)
					if blown == "":
						blown = e["type"]
			if blown == "":
				return {"error": "Nothing to blow up there."}
			var wreck := {"x": spot.x, "y": spot.y, "blown": blown}
			return {"private": wreck, "public": wreck}
		"minesweeper":
			var sweep := _cell(target)
			if sweep == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var before: int = _mines[enemy].size()
			_mines[enemy] = _mines[enemy].filter(func(m: Dictionary) -> bool: return absi(int(m["x"]) - sweep.x) > 1 or absi(int(m["y"]) - sweep.y) > 1)
			return {"private": {"x": sweep.x, "y": sweep.y, "cleared": before - _mines[enemy].size()}, "public": {"x": sweep.x, "y": sweep.y}}
		"mulligan":
			var old: Array = _unplayed(side).filter(func(card: String) -> bool: return card != "mulligan")
			if old.is_empty():
				return {"error": "You have no other unplayed card."}
			var drawn := _redeal(side, old)
			return {"private": {"cards": drawn}, "public": {"count": drawn.size()}}
		"rally_the_fallen":
			if _behind(side) < PowerupLibrary.RALLY_MARGIN:
				return {"error": _behind_error(PowerupLibrary.RALLY_MARGIN)}
			var row := back_row(side)
			var cells: Array = range(Ranks.COLS).filter(func(x: int) -> bool: return piece_at(Vector2i(x, row)).is_empty() and not is_blocked(Vector2i(x, row)))
			var fallen: Array = []
			for i in _eliminated.size():
				if _eliminated[i]["side"] == side and _eliminated[i]["rank"] == "PVT":
					fallen.append(i)
			var count := mini(PowerupLibrary.RALLY_PRIVATES, mini(cells.size(), fallen.size()))
			if count == 0:
				return {"error": "No fallen Private can return right now."}
			cells.shuffle()
			for k in range(count - 1, -1, -1):
				_eliminated.remove_at(fallen[k])
			var back: Array = []
			for x: int in cells.slice(0, count):
				var recruit := _add_piece(side, "PVT", Vector2i(x, row))
				_reveal(enemy, {"piece_id": recruit["id"], "rank": "PVT", "source": "rally_the_fallen"})
				back.append({"id": recruit["id"], "x": x, "y": row})
			return {"private": {"pieces": back.map(func(p: Dictionary) -> Dictionary: return {"id": p["id"], "x": p["x"], "y": p["y"], "rank": "PVT"})},
				"public": {"pieces": back}}
		"dispel":
			var found := _consume("counterspell", side)
			_intel[side].append({"type": "dispel", "found": found, "move_number": move_number})
			return {"private": {"found": found}}
		"clock_roulette":
			var spin := PowerupLibrary.CLOCK_ROULETTE_WIN if randi() % 2 == 1 else -PowerupLibrary.CLOCK_ROULETTE_LOSS
			return _window(id, side, side, now_turn + 1, 1, spin)
		"sudden_death":
			if not _endgame(PowerupLibrary.SUDDEN_DEATH_PIECES):
				return {"error": Lang.t("Only when both players have %d or fewer pieces.") % PowerupLibrary.SUDDEN_DEATH_PIECES}
			if not _effect("sudden_death", side).is_empty():
				return {"error": "Sudden Death is already on."}
			_add_effect("sudden_death", side, side, {"from_turn": now_turn + 1, "seconds": PowerupLibrary.SUDDEN_DEATH_SECONDS})
			_add_effect("sudden_death", enemy, side, {"from_turn": next, "seconds": PowerupLibrary.SUDDEN_DEATH_SECONDS})
			var cap := {"seconds": PowerupLibrary.SUDDEN_DEATH_SECONDS}
			return {"private": cap, "public": cap.duplicate()}
		"momentum":
			return _window(id, side, side, now_turn, PowerupLibrary.MOMENTUM_TURNS)
		"mirror_clock":
			return _window(id, enemy, side, next, 1)
		"tariff":
			return _window(id, enemy, side, next, PowerupLibrary.TARIFF_TURNS, PowerupLibrary.TARIFF_SECONDS)
		"gauge":
			var measured := _enemy_piece(side, target)
			if measured.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			var higher: bool = int(Ranks.INFO[_apparent_rank(measured)]["power"]) > int(Ranks.INFO["CPT"]["power"])
			_intel[side].append({"type": "gauge", "piece_id": measured["id"], "higher": higher, "move_number": move_number})
			return {"private": {"piece_id": measured["id"], "higher": higher}}
		"hot_or_cold":
			var spot := _cell(target)
			if spot == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var flag := _seen_flag(side)
			if flag.is_empty():
				return {"error": "The enemy Flag is not on the board."}
			var hot: bool = absi(flag["x"] - spot.x) + absi(flag["y"] - spot.y) <= PowerupLibrary.HOT_OR_COLD_RANGE
			_intel[side].append({"type": "hot_or_cold", "x": spot.x, "y": spot.y, "hot": hot, "move_number": move_number})
			return {"private": {"x": spot.x, "y": spot.y, "hot": hot}}
		"informant":
			if _unidentified(side).is_empty():
				return {"error": "Every enemy piece is already revealed."}
			var bought := _spy_on(side, PowerupLibrary.INFORMANT_PIECES, "informant")
			var sold: Variant = _leak(side, "informant")
			return {"private": {"pieces": bought, "given": sold}, "public": {"given": sold}}
		"searchlight":
			var column := _cell(target)
			if column == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var lit: Array = []
			for seen: Dictionary in _enemies_seen_by(side):
				if pieces.has(seen["id"]) and int(seen["x"]) == column.x and is_own_half(side, Vector2i(seen["x"], seen["y"])):
					lit.append(_note_group(side, pieces[seen["id"]], "searchlight"))
			return {"private": {"x": column.x, "pieces": lit}, "public": {"x": column.x}}
		"sentry_report":
			var home := _own_rank(side, "FLG")
			if home.is_empty():
				return {"error": "Your Flag is not on the board."}
			var near: Array = _enemies_seen_by(side).filter(func(seen: Dictionary) -> bool: return pieces.has(seen["id"]))
			near.shuffle()
			var steps_to := func(p: Dictionary) -> int: return absi(int(p["x"]) - home["x"]) + absi(int(p["y"]) - home["y"])
			near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return steps_to.call(a) < steps_to.call(b))
			var sentries: Array = []
			for seen: Dictionary in near.slice(0, PowerupLibrary.SENTRY_REPORT_PIECES):
				var noted := _note_group(side, pieces[seen["id"]], "sentry_report")
				noted["steps"] = steps_to.call(seen)
				sentries.append(noted)
			return {"private": {"pieces": sentries}}
		"counter_surveillance":
			var believed: Array = []
			for p: Dictionary in _side_pieces(side):
				var facts: Array = _revealed[enemy].filter(func(e: Dictionary) -> bool: return e["piece_id"] == p["id"])
				if facts.is_empty():
					continue
				var fact := {"piece_id": p["id"]}
				var rank := known_rank(enemy, p["id"])
				if rank != "":
					fact["rank"] = rank
				else:
					for key: String in ["group", "is_flag"]:
						if facts[-1].has(key):
							fact[key] = facts[-1][key]
				believed.append(fact)
			_intel[side].append({"type": "counter_surveillance", "pieces": believed.duplicate(true), "move_number": move_number})
			return {"private": {"pieces": believed}}
		"lantern":
			var lieutenants := _side_pieces(side).filter(func(p: Dictionary) -> bool: return p["rank"] in ["1LT", "2LT"])
			if lieutenants.is_empty():
				return {"error": "You have no Lieutenant on the board."}
			var glow: Array = []
			for seen: Dictionary in _enemies_seen_by(side):
				if pieces.has(seen["id"]) and lieutenants.any(func(lt: Dictionary) -> bool:
						return absi(lt["x"] - int(seen["x"])) + absi(lt["y"] - int(seen["y"])) <= PowerupLibrary.LANTERN_RANGE):
					glow.append(_note_group(side, pieces[seen["id"]], "lantern"))
			if glow.is_empty():
				return {"error": Lang.t("No enemy piece is within %d steps of your Lieutenants.") % PowerupLibrary.LANTERN_RANGE}
			return {"private": {"pieces": glow}}
		"call_the_bluff":
			if _used_log[enemy].is_empty():
				return {"error": "They haven't played a card yet."}
			var real: String = _used_log[enemy][-1]
			var caught: bool = _shown_as[enemy].get(real, real) != real
			if caught:
				_shown_as[enemy].erase(real)
				_add_effect("sabotage", enemy, side, {"from_turn": next, "to_turn": next + PowerupLibrary.CALL_THE_BLUFF_TURNS - 1})
			_intel[side].append({"type": "call_the_bluff", "card": real, "caught": caught, "move_number": move_number})
			return {"private": {"card": real, "caught": caught}, "public": {"caught": caught}}
		"clear_signal":
			var clear := _window(id, side, side, now_turn, PowerupLibrary.CLEAR_SIGNAL_TURNS)
			clear["public"] = {}
			return clear
		"double_agent":
			if _unidentified(side).is_empty():
				return {"error": "Every enemy piece is already revealed."}
			var learned := _spy_on(side, PowerupLibrary.DOUBLE_AGENT_PIECES, "double_agent")
			var named: Array = learned.map(func(e: Dictionary) -> String: return e["piece_id"])
			_intel[enemy].append({"type": "double_agent", "piece_ids": named.duplicate(), "move_number": move_number})
			return {"private": {"pieces": learned}, "public": {"piece_ids": named}}
		"graveyard_shift":
			var graves: Array = []
			for gone: Dictionary in _eliminated:
				if gone["side"] == enemy:
					graves.append({"piece_id": gone["id"], "rank": gone["rank"]})
			if graves.is_empty():
				return {"error": "None of their pieces has fallen yet."}
			_intel[side].append({"type": "graveyard_shift", "pieces": graves.duplicate(true), "move_number": move_number})
			return {"private": {"pieces": graves}}
		"line_up":
			var ids: Variant = target.get("piece_ids")
			if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String or ids[0] == ids[1]:
				return {"error": "Pick two enemy pieces."}
			var first := _enemy_piece(side, {"piece_id": ids[0]})
			var second := _enemy_piece(side, {"piece_id": ids[1]})
			if first.is_empty() or second.is_empty():
				return {"error": _enemy_error(side, ids[0] if first.is_empty() else ids[1])}
			var bout: String = {"attacker": "first", "defender": "second", "both": "tie"}[Ranks.resolve_clash(_apparent_rank(first), _apparent_rank(second))]
			var lined := {"piece_ids": [first["id"], second["id"]], "outcome": bout}
			_intel[side].append({"type": "line_up", "piece_ids": lined["piece_ids"].duplicate(), "outcome": bout, "move_number": move_number})
			return {"private": lined}
		"roll_call":
			var counts := {"generals": 0, "officers": 0, "enlisted": 0, "spies": 0}
			var keys := {"general": "generals", "officer": "officers", "enlisted": "enlisted", "spy": "spies"}
			for p: Dictionary in _side_pieces(enemy):
				var key: String = keys.get(PowerupLibrary.group_of(p["rank"]), "")
				if key != "":
					counts[key] += 1
			var roll := counts.duplicate()
			roll["type"] = "roll_call"
			roll["move_number"] = move_number
			_intel[side].append(roll)
			return {"private": counts}
		"card_counter":
			if _lockbox(enemy):
				return _lockboxed()
			var tally := {"clock": 0, "intel": 0, "tactics": 0, "trap": 0, "support": 0}
			for card: String in _unplayed(enemy):
				tally[PowerupLibrary.kind(card)] += 1
			_intel[side].append({"type": "card_counter", "counts": tally.duplicate(), "move_number": move_number})
			return {"private": {"counts": tally}}
		"high_stakes":
			var mine := _own_rank(side, "G5")
			var theirs := _own_rank(enemy, "G5")
			if mine.is_empty() or theirs.is_empty():
				return {"error": "Both 5-star Generals must be on the board."}
			_reveal(side, {"piece_id": theirs["id"], "rank": "G5", "source": "high_stakes"})
			_reveal(enemy, {"piece_id": mine["id"], "rank": "G5", "source": "high_stakes"})
			var stakes := {"piece_ids": [mine["id"], theirs["id"]]}
			return {"private": stakes, "public": stakes.duplicate(true)}
		"showdown":
			if not _endgame(PowerupLibrary.SHOWDOWN_PIECES):
				return {"error": Lang.t("Only when both players have %d or fewer pieces.") % PowerupLibrary.SHOWDOWN_PIECES}
			var seen_by_me := _glimpse(side)
			var given: Array = _glimpse(enemy).map(func(e: Dictionary) -> String: return e["piece_id"])
			return {"private": {"pieces": seen_by_me, "given": given}, "public": {"count": seen_by_me.size(), "given": given.duplicate()}}
		"quick_draw":
			var drawn := _draw(side, 1, ["quick_draw"], true)
			if drawn.is_empty():
				return {"error": "There is nothing left to draw."}
			return {"private": {"card": drawn[0]}}
		"party_popper":
			if _unidentified(side).is_empty():
				return {"error": "Every enemy piece is already revealed."}
			var popped: Dictionary = _spy_on(side, 1, "party_popper")[0]
			var back: Variant = _leak(side, "party_popper")
			popped["given"] = back
			return {"private": popped, "public": {"given": back}}
		"lucky_coin", "insurance", "valor":
			_add_effect(id, side, side, {})
			return {}
		"lucky_wheel":
			var outcome: String = PowerupLibrary.WHEEL.pick_random()
			var prize := {}
			match outcome:
				"time":
					prize = {"seconds": PowerupLibrary.LUCKY_WHEEL_SECONDS}
					_add_effect("lucky_wheel", side, side, {"from_turn": now_turn + 1, "to_turn": now_turn + 1, "seconds": PowerupLibrary.LUCKY_WHEEL_SECONDS})
				"card":
					var won := _draw(side, 1, ["lucky_wheel"])
					if not won.is_empty():
						prize = {"card": won[0]}
				"intel":
					if not _unidentified(side).is_empty():
						prize = _spy_on(side, 1, "lucky_wheel")[0]
				"exposed":
					var exposed: Variant = _leak(side, "lucky_wheel")
					if exposed != null:
						prize = {"given": exposed}
				"lost":
					var losable: Array = _unplayed(side).filter(func(card: String) -> bool: return card != "lucky_wheel")
					if not losable.is_empty():
						prize = {"card": losable.pick_random()}
						_take_card(side, prize["card"])
			if prize.is_empty():
				outcome = "nothing"
			var wheel_private := {"outcome": outcome}
			wheel_private.merge(prize)
			var wheel_public := {"outcome": outcome}
			if outcome in ["time", "exposed"]:
				wheel_public.merge(prize.duplicate(true))
			return {"private": wheel_private, "public": wheel_public}
		"second_front":
			if _behind(side) < PowerupLibrary.SECOND_FRONT_MARGIN:
				return {"error": _behind_error(PowerupLibrary.SECOND_FRONT_MARGIN)}
			var raider := _own_piece(side, target)
			if raider.is_empty():
				return {"error": "Pick one of your pieces."}
			if is_frozen(side, raider["id"]):
				return {"error": "That piece is frozen."}
			if raider["rank"] == "FLG":
				return {"error": "Pick a piece that isn't your Flag."}
			var drop := _cell(target)
			if drop == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if not is_own_half(enemy, drop) or drop.y == Ranks.goal_row(side) or not piece_at(drop).is_empty() or is_blocked(drop):
				return {"error": "Pick an empty square on their half, off their back row."}
			return _relocate(raider, drop)
		"human_wave":
			var step := 1 if side == Ranks.WHITE else -1
			var privates := _side_pieces(side).filter(func(p: Dictionary) -> bool: return p["rank"] == "PVT")
			privates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return a["y"] * step > b["y"] * step or (a["y"] == b["y"] and a["x"] < b["x"]))
			var surged: Array = []
			for p: Dictionary in privates:
				var ahead := Vector2i(p["x"], p["y"] + step)
				if is_frozen(side, p["id"]) or not Ranks.in_bounds(ahead) or not piece_at(ahead).is_empty() or is_blocked(ahead):
					continue
				surged.append({"id": p["id"], "from": {"x": p["x"], "y": p["y"]}, "to": {"x": ahead.x, "y": ahead.y}})
				_place(p, ahead)
				_reveal(enemy, {"piece_id": p["id"], "rank": "PVT", "source": "human_wave"})
			if surged.is_empty():
				return {"error": "None of your Privates can advance."}
			return {"private": {"pieces": surged}, "public": {"pieces": surged.duplicate(true)}}
		"drill_sergeant":
			var sergeants := _side_pieces(side).filter(func(p: Dictionary) -> bool: return p["rank"] == "SGT")
			if sergeants.is_empty():
				return {"error": "You have no Sergeant on the board."}
			var pinned: Array = []
			for seen: Dictionary in _enemies_seen_by(side):
				if pieces.has(seen["id"]) and sergeants.any(func(sgt: Dictionary) -> bool:
						return absi(sgt["x"] - int(seen["x"])) + absi(sgt["y"] - int(seen["y"])) == 1):
					_add_effect("drill_sergeant", enemy, side, {"piece_id": seen["id"], "from_turn": next, "to_turn": next + PowerupLibrary.DRILL_SERGEANT_TURNS - 1})
					pinned.append(seen["id"])
			if pinned.is_empty():
				return {"error": "No enemy piece stands next to your Sergeant."}
			var drill := {"piece_ids": pinned, "turns": PowerupLibrary.DRILL_SERGEANT_TURNS}
			return {"private": drill, "public": drill.duplicate(true)}
		"bounty":
			var wanted := _enemy_piece(side, target)
			if wanted.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			if not _effect("bounty", enemy, wanted["id"]).is_empty():
				return {"error": "That piece already has a bounty on it."}
			_add_effect("bounty", enemy, side, {"piece_id": wanted["id"]})
			var price := {"piece_id": wanted["id"], "cards": PowerupLibrary.BOUNTY_CARDS}
			return {"private": price, "public": price.duplicate()}
		"padlock":
			if _lockbox(enemy):
				return _lockboxed()
			var locked: Array = _effects.filter(func(e: Dictionary) -> bool: return e["type"] == "padlock" and e["side"] == enemy) \
				.map(func(e: Dictionary) -> String: return e["card"])
			var lockable: Array = _unplayed(enemy).filter(func(card: String) -> bool: return not locked.has(card))
			if lockable.is_empty():
				return {"error": "They have no unplayed card to lock."}
			var shut: String = lockable.pick_random()
			_add_effect("padlock", enemy, side, {"card": shut, "from_turn": next, "to_turn": next + PowerupLibrary.PADLOCK_TURNS - 1})
			var lock := {"card": shut, "turns": PowerupLibrary.PADLOCK_TURNS}
			return {"private": lock, "public": lock.duplicate()}
		"embargo":
			return _window(id, enemy, side, next, PowerupLibrary.EMBARGO_TURNS)
		"purge":
			var before := _effects.size()
			_effects = _effects.filter(func(e: Dictionary) -> bool:
				return not (e["by"] == enemy and e["type"] in PowerupLibrary.PURGEABLE and int(e.get("seconds", 1)) > 0))
			var purged := {"purged": before - _effects.size()}
			return {"private": purged, "public": purged.duplicate()}
		"keep_out_sign":
			var plot := _cell(target)
			if plot == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var signed := _effects.any(func(e: Dictionary) -> bool: return e["type"] == "keep_out" and e["x"] == plot.x and e["y"] == plot.y)
			if not is_own_half(side, plot) or not piece_at(plot).is_empty() or is_blocked(plot) or signed:
				return {"error": "Pick an empty square on your half of the board."}
			_add_effect("keep_out", side, side, {"x": plot.x, "y": plot.y, "from_turn": now_turn + 1, "to_turn": now_turn + PowerupLibrary.KEEP_OUT_TURNS})
			var posted := {"x": plot.x, "y": plot.y, "turns": PowerupLibrary.KEEP_OUT_TURNS}
			return {"private": posted, "public": posted.duplicate()}
		"demotion":
			var demoted := _enemy_piece(side, target)
			if demoted.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			if PowerupLibrary.DEMOTE.has(demoted["rank"]):
				demoted["rank"] = PowerupLibrary.DEMOTE[demoted["rank"]]
			var known := known_rank(side, demoted["id"])
			var lowered := {"piece_id": demoted["id"]}
			if PowerupLibrary.DEMOTE.has(known):
				lowered["rank"] = PowerupLibrary.DEMOTE[known]
				_reveal(side, {"piece_id": demoted["id"], "rank": lowered["rank"], "source": "demotion"})
			return {"private": lowered, "public": {"piece_id": demoted["id"]}}
		"last_gasp":
			var mine := _side_pieces(side)
			if mine.size() > PowerupLibrary.LAST_GASP_PIECES:
				return {"error": Lang.t("Only when you have %d or fewer pieces.") % PowerupLibrary.LAST_GASP_PIECES}
			var gasped: Array = []
			for seen: Dictionary in _enemies_seen_by(side):
				if pieces.has(seen["id"]) and mine.any(func(p: Dictionary) -> bool: return absi(p["x"] - int(seen["x"])) + absi(p["y"] - int(seen["y"])) == 1):
					_add_effect("freeze", enemy, side, {"piece_id": seen["id"], "from_turn": next, "to_turn": next + PowerupLibrary.LAST_GASP_TURNS - 1})
					gasped.append(seen["id"])
			if gasped.is_empty():
				return {"error": "No enemy piece stands next to yours."}
			var gasp := {"piece_ids": gasped, "turns": PowerupLibrary.LAST_GASP_TURNS}
			return {"private": gasp, "public": gasp.duplicate(true)}
		"war_bonds":
			if now_turn < PowerupLibrary.WAR_BONDS_TURN:
				return {"error": Lang.t("Only from your %dth turn on.") % PowerupLibrary.WAR_BONDS_TURN}
			var bonds := _draw(side, PowerupLibrary.WAR_BONDS_CARDS, ["war_bonds"])
			if bonds.is_empty():
				return {"error": "There is nothing left to draw."}
			return {"private": {"cards": bonds}, "public": {"count": bonds.size()}}
		"late_bloomer":
			var gap: int = played_count(enemy) - played_count(side)
			if gap < 1:
				return {"error": "Only when you've played fewer powerups than your opponent."}
			var bloom := _draw(side, mini(gap, PowerupLibrary.LATE_BLOOMER_MAX), ["late_bloomer"])
			if bloom.is_empty():
				return {"error": "There is nothing left to draw."}
			return {"private": {"cards": bloom}, "public": {"count": bloom.size()}}
		"lockbox", "deep_cover", "royal_guard":
			if id == "royal_guard" and _own_rank(side, "G5").is_empty():
				return {"error": "Your 5-star General is not on the board."}
			var turns: int = {"lockbox": PowerupLibrary.LOCKBOX_TURNS, "deep_cover": PowerupLibrary.DEEP_COVER_TURNS,
				"royal_guard": PowerupLibrary.ROYAL_GUARD_TURNS}[id]
			var hidden_window := _window(id, side, side, now_turn + 1, turns)
			hidden_window["public"] = {}
			return hidden_window
		"care_package":
			var shared: Array = PowerupLibrary.ids().filter(func(card: String) -> bool:
				return card != "care_package" and not loadouts[side].has(card) and not loadouts[enemy].has(card))
			if shared.is_empty():
				return {"error": "There is nothing left to share."}
			var gift: String = shared.pick_random()
			_give_card(side, gift)
			_give_card(enemy, gift)
			return {"private": {"card": gift}, "public": {"card": gift}}
		"lend_lease":
			var lendable: Array = _unplayed(side).filter(func(card: String) -> bool: return card != "lend_lease" and not loadouts[enemy].has(card))
			if lendable.is_empty():
				return {"error": "You have no card you could lend."}
			var lent: String = lendable.pick_random()
			_take_card(side, lent)
			_give_card(enemy, lent)
			var repaid := _draw(side, PowerupLibrary.LEND_LEASE_CARDS, ["lend_lease", lent])
			return {"private": {"gave": lent, "cards": repaid}, "public": {"gave": lent, "count": repaid.size()}}
		"salvage":
			var scrap: Array = []
			for card: String in shown_used(enemy):
				if not loadouts[side].has(card) and not scrap.has(card):
					scrap.append(card)
			if scrap.is_empty():
				return {"error": "They have played no card you could salvage."}
			var salvaged: String = scrap.pick_random()
			_give_card(side, salvaged)
			return {"private": {"card": salvaged}, "public": {"card": salvaged}}
		"bug_sweep":
			var bugs: Array = []
			for e: Dictionary in _effects.duplicate():
				var on_me: bool = e["type"] in ["wiretap", "static"] and e["side"] == side
				if e["by"] == enemy and (on_me or e["type"] == "sleeper_agent"):
					_effects.erase(e)
					bugs.append(e["type"])
			var kinds: Array = []
			for bug: String in bugs:
				if not kinds.has(bug):
					kinds.append(bug)
			return {"private": {"removed": bugs.size(), "types": kinds}, "public": {"removed": bugs.size()}}
		"mine_boots":
			var booted := _own_piece(side, target)
			if booted.is_empty():
				return {"error": "Pick one of your pieces."}
			_add_effect("mine_boots", side, side, {"piece_id": booted["id"], "from_turn": now_turn + 1, "to_turn": now_turn + PowerupLibrary.MINE_BOOTS_TURNS})
			return {"private": {"piece_id": booted["id"], "turns": PowerupLibrary.MINE_BOOTS_TURNS}}
		"firewall":
			return _window(id, enemy, side, next, PowerupLibrary.FIREWALL_TURNS)
		"chain_of_command":
			if _own_rank(side, "G5").is_empty() or _own_rank(side, "G4").is_empty():
				return {"error": "Needs both your 5-star and your 4-star General on the board."}
			if not _effect("chain_of_command", side).is_empty():
				return {"error": "Your chain of command is already set."}
			_add_effect("chain_of_command", side, side, {})
			return {}
		"prisoner_exchange":
			var returning: Array = []
			for owner: String in [side, enemy]:
				var index := -1
				for i in range(_eliminated.size() - 1, -1, -1):
					if _eliminated[i]["side"] == owner and _eliminated[i]["rank"] != "FLG":
						index = i
						break
				var row := back_row(owner)
				var room: Array = range(Ranks.COLS).filter(func(x: int) -> bool: return piece_at(Vector2i(x, row)).is_empty() and not is_blocked(Vector2i(x, row)))
				if index < 0 or room.is_empty():
					return {"error": "Both players need a fallen piece and room on their back row."}
				returning.append({"index": index, "side": owner, "rank": _eliminated[index]["rank"], "x": room.pick_random(), "y": row})
			var indexes: Array = returning.map(func(r: Dictionary) -> int: return r["index"])
			indexes.sort()
			indexes.reverse()
			for index: int in indexes:
				_eliminated.remove_at(index)
			var exchanged: Array = []
			for back: Dictionary in returning:
				var freed := _add_piece(back["side"], back["rank"], Vector2i(back["x"], back["y"]))
				_reveal(Ranks.opponent(back["side"]), {"piece_id": freed["id"], "rank": back["rank"], "source": "prisoner_exchange"})
				exchanged.append({"id": freed["id"], "side": back["side"], "x": back["x"], "y": back["y"], "rank": back["rank"]})
			return {"private": {"pieces": exchanged}, "public": {"pieces": exchanged.duplicate(true)}}
	return _apply_sixth(id, side, target)


## The sixth wave: hand and card warfare, new moves, terrain, rank boosts and wagers.
func _apply_sixth(id: String, side: String, target: Dictionary) -> Dictionary:
	var enemy := Ranks.opponent(side)
	var now_turn: int = _turns[side]
	var next: int = _turns[enemy] + 1
	match id:
		"overtime":
			if turn_paused or turn_seconds <= 0 or turn_deadline <= 0.0:
				return {"error": "Your clock isn't running this turn."}
			var extra := mini(PowerupLibrary.OVERTIME_MAX, PowerupLibrary.OVERTIME_SECONDS * played_count(side))
			if extra == 0:
				return {"error": "Play another card first."}
			turn_deadline += float(extra)
			turn_allotment += extra
			return {"private": {"seconds": extra}, "public": {"seconds": extra}}
		"chess_clock", "lunge", "knight_hop", "hit_and_run", "pontoon":
			return _window(id, side, side, now_turn, 1)
		"pressure_cooker":
			var ahead := _behind(side)
			if ahead < 1:
				return {"error": _behind_error(1)}
			return _window(id, enemy, side, next, PowerupLibrary.PRESSURE_COOKER_TURNS,
				-mini(PowerupLibrary.PRESSURE_COOKER_MAX, PowerupLibrary.PRESSURE_COOKER_SECONDS * ahead))
		"speed_bet":
			_add_effect("speed_bet", side, side, {"from_turn": now_turn, "to_turn": now_turn, "at": floori(now())})
			return {"private": {"window": PowerupLibrary.SPEED_BET_WINDOW}, "public": {"window": PowerupLibrary.SPEED_BET_WINDOW}}
		"compass":
			var marked := _enemy_piece(side, target)
			if marked.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			var seen := marked
			for candidate: Dictionary in _enemies_seen_by(side):
				if candidate["id"] == marked["id"]:
					seen = candidate
			var flag := _seen_flag(side)
			if flag.is_empty():
				return {"error": "The enemy Flag is not on the board."}
			var bearing := {"piece_id": marked["id"], "row": int(flag["y"]) == int(seen["y"]), "column": int(flag["x"]) == int(seen["x"])}
			var noted := bearing.duplicate()
			noted.merge({"type": "compass", "move_number": move_number})
			_intel[side].append(noted)
			return {"private": bearing}
		"survey":
			var counts := [0, 0, 0]
			for m: Dictionary in _mines[enemy]:
				counts[floori(int(m["x"]) * 3.0 / Ranks.COLS)] += 1
			_intel[side].append({"type": "survey", "counts": counts.duplicate(), "move_number": move_number})
			return {"private": {"counts": counts}}
		"tracer", "fatigue", "lullaby":
			var tagged := _enemy_piece(side, target)
			if tagged.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			var span: int = {"tracer": PowerupLibrary.TRACER_TURNS, "fatigue": PowerupLibrary.FATIGUE_TURNS, "lullaby": PowerupLibrary.LULLABY_TURNS}[id]
			_add_effect(id, enemy, side, {"piece_id": tagged["id"], "from_turn": next, "to_turn": next + span - 1})
			var tag := {"piece_id": tagged["id"], "turns": span}
			return {"private": tag, "public": tag.duplicate() if id == "lullaby" else {}}
		"spotter", "adrenaline", "escape_tunnel", "bait":
			var guarded := _own_piece(side, target)
			if guarded.is_empty():
				return {"error": "Pick one of your pieces."}
			var span: int = {"spotter": PowerupLibrary.SPOTTER_TURNS, "adrenaline": PowerupLibrary.ADRENALINE_TURNS,
				"escape_tunnel": PowerupLibrary.ESCAPE_TUNNEL_TURNS, "bait": PowerupLibrary.BAIT_TURNS}[id]
			_add_effect(id, side, side, {"piece_id": guarded["id"], "from_turn": now_turn + 1, "to_turn": now_turn + span})
			var guard := {"piece_id": guarded["id"], "turns": span}
			return {"private": guard, "public": guard.duplicate() if id == "bait" else {}}
		"cards_on_the_table":
			if _lockbox(enemy):
				return _lockboxed()
			var theirs := _unplayed(enemy)
			var mine: Array = _unplayed(side).filter(func(card: String) -> bool: return card != "cards_on_the_table")
			_intel[side].append({"type": "cards_on_the_table", "cards": theirs.duplicate(), "move_number": move_number})
			_intel[enemy].append({"type": "cards_on_the_table", "cards": mine.duplicate(), "move_number": move_number})
			return {"private": {"cards": theirs}, "public": {"cards": mine}}
		"glimpse":
			if _lockbox(enemy):
				return _lockboxed()
			var hand := _unplayed(enemy)
			if hand.is_empty():
				return {"error": "They have no unplayed card."}
			hand.shuffle()
			var peeked: Array = hand.slice(0, PowerupLibrary.GLIMPSE_CARDS)
			_intel[side].append({"type": "glimpse", "cards": peeked.duplicate(), "move_number": move_number})
			return {"private": {"cards": peeked}}
		"foresight":
			var upcoming: Array = PowerupLibrary.ids().filter(func(card: String) -> bool: return card != "foresight" and not loadouts[enemy].has(card))
			if upcoming.is_empty():
				return {"error": "There is nothing left for them to draw."}
			var foreseen: String = upcoming.pick_random()
			_next_draw[enemy] = foreseen
			_intel[side].append({"type": "foresight", "card": foreseen, "move_number": move_number})
			return {"private": {"card": foreseen}}
		"shove":
			var pair := _own_and_enemy(side, target, "Pick one of your pieces and an enemy piece next to it.")
			if pair.has("error"):
				return pair
			var pusher: Dictionary = pair["mine"]
			var pushed: Dictionary = pair["enemy"]
			if absi(pusher["x"] - pushed["x"]) + absi(pusher["y"] - pushed["y"]) != 1:
				return {"error": "Pick one of your pieces and an enemy piece next to it."}
			var dest := Vector2i(pushed["x"] * 2 - pusher["x"], pushed["y"] * 2 - pusher["y"])
			if not _landing(side, dest):
				return {"error": "There is no room to shove that piece."}
			return _relocate(pushed, dest)
		"grappling_hook":
			var pair := _own_and_enemy(side, target, "Pick one of your pieces and an enemy piece in line with it.")
			if pair.has("error"):
				return pair
			var step := _line_step(pair["mine"], pair["enemy"], PowerupLibrary.GRAPPLE_RANGE)
			var dest := Vector2i(pair["mine"]["x"], pair["mine"]["y"]) + step
			if step == Vector2i.ZERO or not _landing(side, dest):
				return {"error": "Pick an enemy piece 2 to 4 squares away in a straight line, with nothing in between."}
			return _relocate(pair["enemy"], dest)
		"sharpshooter":
			var pair := _own_and_enemy(side, target, "Pick one of your pieces and an enemy piece in line with it.")
			if pair.has("error"):
				return pair
			var aimed: Dictionary = pair["enemy"]
			if _line_step(pair["mine"], aimed, PowerupLibrary.SHARPSHOOTER_RANGE) == Vector2i.ZERO:
				return {"error": "Pick an enemy piece 2 or 3 squares away in a straight line, with nothing in between."}
			var hit: bool = aimed["rank"] == "PVT"
			var shot := {"piece_id": aimed["id"], "hit": hit}
			_intel[side].append({"type": "sharpshooter", "piece_id": aimed["id"], "hit": hit, "move_number": move_number})
			if not hit:
				return {"private": shot, "public": shot.duplicate()}
			pieces.erase(aimed["id"])
			_drop_effects_on(aimed["id"])
			return {"private": shot, "public": shot.duplicate(), "removed": [aimed.duplicate()]}
		"sapper":
			var pair := _own_and_enemy(side, target, "Pick one of your Privates and an enemy piece next to it.")
			if pair.has("error"):
				return pair
			var charge: Dictionary = pair["mine"]
			var blown: Dictionary = pair["enemy"]
			if charge["rank"] != "PVT" or absi(charge["x"] - blown["x"]) + absi(charge["y"] - blown["y"]) != 1:
				return {"error": "Pick one of your Privates and an enemy piece next to it."}
			for gone: Dictionary in [charge, blown]:
				pieces.erase(gone["id"])
				_drop_effects_on(gone["id"])
			var blast := {"piece_ids": [charge["id"], blown["id"]]}
			return {"private": blast, "public": blast.duplicate(true), "removed": [charge.duplicate(), blown.duplicate()]}
		"shockwave":
			var center := _cell(target)
			if center == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var row: Array = pieces.values().filter(func(p: Dictionary) -> bool: return p["y"] == center.y and p["x"] != center.x)
			row.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absi(a["x"] - center.x) > absi(b["x"] - center.x))
			var pushed: Array = []
			for p: Dictionary in row:
				var to := Vector2i(p["x"] + (1 if p["x"] > center.x else -1), center.y)
				if not Ranks.in_bounds(to) or not piece_at(to).is_empty() or is_blocked(to):
					continue
				pushed.append({"id": p["id"], "from": {"x": p["x"], "y": center.y}, "to": {"x": to.x, "y": to.y}})
				_place(p, to)
			if pushed.is_empty():
				return {"error": "Nothing in that row can be pushed."}
			_drop_pending_flag(pushed.map(func(m: Dictionary) -> String: return m["id"]))
			var wave := {"x": center.x, "y": center.y, "pieces": pushed}
			return {"private": wave, "public": wave.duplicate(true)}
		"pincer":
			var mine_at := func(x: int, y: int) -> bool: return piece_at(Vector2i(x, y)).get("side", "") == side
			var caught: Array = []
			for seen: Dictionary in _enemies_seen_by(side):
				var x := int(seen["x"])
				var y := int(seen["y"])
				if not pieces.has(seen["id"]) or not ((mine_at.call(x - 1, y) and mine_at.call(x + 1, y)) or (mine_at.call(x, y - 1) and mine_at.call(x, y + 1))):
					continue
				_add_effect("freeze", enemy, side, {"piece_id": seen["id"], "from_turn": next, "to_turn": next + PowerupLibrary.FREEZE_TURNS - 1})
				caught.append(seen["id"])
			if caught.is_empty():
				return {"error": "No enemy piece is caught between two of yours."}
			var pinch := {"piece_ids": caught, "turns": PowerupLibrary.FREEZE_TURNS}
			return {"private": pinch, "public": pinch.duplicate(true)}
		"escort":
			var captains := _side_pieces(side).filter(func(p: Dictionary) -> bool: return p["rank"] == "CPT")
			if captains.is_empty():
				return {"error": "You have no Captain on the board."}
			var follower := _own_piece(side, target)
			if follower.is_empty():
				return {"error": "Pick one of your pieces."}
			var leaders := captains.filter(func(c: Dictionary) -> bool: return absi(c["x"] - follower["x"]) + absi(c["y"] - follower["y"]) == 1)
			if follower["rank"] == "FLG":
				return {"error": "Pick a piece that isn't your Flag."}
			if leaders.is_empty():
				return {"error": "Pick a piece next to your Captain."}
			_add_effect("escort", side, side, {"piece_id": follower["id"], "leader": leaders[0]["id"], "from_turn": now_turn, "to_turn": now_turn})
			var escort := {"piece_id": follower["id"], "leader": leaders[0]["id"]}
			return {"private": escort, "public": escort.duplicate()}
		"dig_in":
			return _window(id, side, side, now_turn + 1, 1)
		"double_or_nothing", "dead_mans_switch", "double_cross", "deflector":
			var span: int = {"double_or_nothing": PowerupLibrary.DOUBLE_OR_NOTHING_TURNS, "dead_mans_switch": PowerupLibrary.DEAD_MANS_SWITCH_TURNS,
				"double_cross": PowerupLibrary.DOUBLE_CROSS_TURNS, "deflector": PowerupLibrary.DEFLECTOR_TURNS}[id]
			var secret := _window(id, side, side, now_turn + 1, span)
			secret["public"] = {}
			return secret
		"resistance":
			if _behind(side) < PowerupLibrary.RESISTANCE_MARGIN:
				return {"error": _behind_error(PowerupLibrary.RESISTANCE_MARGIN)}
			return _window(id, side, side, now_turn, PowerupLibrary.RESISTANCE_TURNS)
		"provoke":
			var goaded := _enemy_piece(side, target)
			if goaded.is_empty():
				return {"error": _enemy_error(side, target.get("piece_id"))}
			if not _side_pieces(side).any(func(p: Dictionary) -> bool: return absi(p["x"] - goaded["x"]) + absi(p["y"] - goaded["y"]) == 1):
				return {"error": "Pick an enemy piece standing next to one of yours."}
			_add_effect("provoke", enemy, side, {"piece_id": goaded["id"], "from_turn": next, "to_turn": next})
			var taunt := {"piece_id": goaded["id"], "turns": 1}
			return {"private": taunt, "public": taunt.duplicate()}
		"supply_cache":
			var spot := _cell(target)
			if spot == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var taken := _effects.any(func(e: Dictionary) -> bool: return e["type"] == "supply_cache" and e["x"] == spot.x and e["y"] == spot.y)
			if not is_middle_row(spot.y) or not piece_at(spot).is_empty() or is_blocked(spot) or taken:
				return {"error": "Pick an empty square in the two middle rows."}
			_add_effect("supply_cache", side, side, {"x": spot.x, "y": spot.y, "from_turn": now_turn + 1, "to_turn": now_turn + PowerupLibrary.CACHE_TURNS})
			var cache := {"x": spot.x, "y": spot.y, "cards": PowerupLibrary.CACHE_CARDS}
			return {"private": cache, "public": cache.duplicate()}
		"spoils_of_war":
			_add_effect("spoils_of_war", side, side, {"from_turn": now_turn, "to_turn": now_turn + PowerupLibrary.SPOILS_TURNS - 1, "left": PowerupLibrary.SPOILS_CARDS})
			var spoils := {"turns": PowerupLibrary.SPOILS_TURNS, "cards": PowerupLibrary.SPOILS_CARDS}
			return {"private": spoils, "public": spoils.duplicate()}
		"borrow":
			if _lockbox(enemy):
				return _lockboxed()
			var lendable: Array = _unplayed(enemy).filter(func(card: String) -> bool: return not loadouts[side].has(card))
			if lendable.is_empty():
				return {"error": "They have no card you could borrow."}
			var borrowed: String = lendable.pick_random()
			_give_card(side, borrowed, true)
			return {"private": {"card": borrowed}, "public": {"card": borrowed}}
		"card_duel":
			if _lockbox(enemy):
				return _lockboxed()
			var stakes := _stakes(side, ["card_duel"])
			if stakes.is_empty():
				return {"error": "Both players need an unplayed card."}
			var mine_rarity := PowerupLibrary.RARITIES.find(PowerupLibrary.rarity(stakes[0]))
			var their_rarity := PowerupLibrary.RARITIES.find(PowerupLibrary.rarity(stakes[1]))
			var victor := side if mine_rarity > their_rarity else (enemy if mine_rarity < their_rarity else "")
			if victor != "":
				var prize: String = stakes[1] if victor == side else stakes[0]
				_take_card(Ranks.opponent(victor), prize)
				if not loadouts[victor].has(prize):
					_give_card(victor, prize)
			var duel := {"mine": stakes[0], "theirs": stakes[1], "winner": null}
			if victor != "":
				duel["winner"] = victor
			return {"private": duel, "public": duel.duplicate()}
		"ante":
			if _lockbox(enemy):
				return _lockboxed()
			var stakes := _stakes(side, ["ante"])
			if stakes.is_empty():
				return {"error": "Both players need an unplayed card."}
			_take_card(side, stakes[0])
			_take_card(enemy, stakes[1])
			_add_effect("ante", side, side, {"cards": stakes.duplicate()})
			return {"private": {"cards": stakes}, "public": {"cards": stakes.duplicate()}}
		"ice_patch":
			var rink := _cell(target)
			if rink == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			var iced := _effects.any(func(e: Dictionary) -> bool: return e["type"] == "ice" and e["x"] == rink.x and e["y"] == rink.y)
			if not piece_at(rink).is_empty() or is_blocked(rink) or iced:
				return {"error": "Pick an empty square."}
			_add_effect("ice", side, side, {"x": rink.x, "y": rink.y, "from_turn": now_turn + 1, "to_turn": now_turn + PowerupLibrary.ICE_TURNS})
			var patch := {"x": rink.x, "y": rink.y, "turns": PowerupLibrary.ICE_TURNS}
			return {"private": patch, "public": patch.duplicate()}
		"barrage":
			var mark := _cell(target)
			if mark == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			_add_effect("barrage", side, side, {"x": mark.x, "y": mark.y, "from_turn": now_turn + 1, "to_turn": now_turn + 1})
			return {"private": {"x": mark.x, "y": mark.y}, "public": {"x": mark.x, "y": mark.y}}
		"no_retreat", "spy_patrol", "toll_booth":
			var span: int = {"no_retreat": PowerupLibrary.NO_RETREAT_TURNS, "spy_patrol": PowerupLibrary.SPY_PATROL_TURNS,
				"toll_booth": PowerupLibrary.TOLL_BOOTH_TURNS}[id]
			return _window(id, enemy, side, next, span)
		"pitfall":
			return _bury(side, target, now_turn, "pit", PowerupLibrary.PITFALL_TURNS)
		"intercept", "backfire", "mimicry":
			var span: int = {"intercept": PowerupLibrary.INTERCEPT_TURNS, "backfire": PowerupLibrary.BACKFIRE_TURNS,
				"mimicry": PowerupLibrary.MIMICRY_TURNS}[id]
			var trap := _window(id, enemy, side, next, span)
			trap["public"] = {}
			return trap
		"trojan_horse":
			if _lockbox(enemy):
				return _lockboxed()
			var disguises: Array = PowerupLibrary.ids().filter(func(card: String) -> bool: return card != "trojan_horse" and not loadouts[enemy].has(card))
			if disguises.is_empty():
				return {"error": "There is no card left to disguise it as."}
			var disguise: String = disguises.pick_random()
			_give_card(enemy, disguise, false, true)
			return {"private": {"card": disguise}}
		"arson":
			if _lockbox(enemy):
				return _lockboxed()
			var hand := _unplayed(enemy)
			if hand.is_empty():
				return {"error": "They have no unplayed card to burn."}
			var burnt: String = hand.pick_random()
			_take_card(enemy, burnt)
			return {"private": {"card": burnt}, "public": {"card": burnt}}
		"wildfire":
			var spark := _cell(target)
			if spark == Vector2i(-1, -1):
				return {"error": "Pick a square on the board."}
			if not piece_at(spark).is_empty() or is_blocked(spark):
				return {"error": "Pick an empty square."}
			_add_effect("wildfire", enemy, side, {"x": spark.x, "y": spark.y, "from_turn": next, "to_turn": next + PowerupLibrary.WILDFIRE_SPREADS - 1})
			_effects[-1]["fire"] = _effects[-1]["seq"]
			var blaze := {"x": spark.x, "y": spark.y, "turns": PowerupLibrary.WILDFIRE_SPREADS}
			return {"private": blaze, "public": blaze.duplicate()}
		"hand_swap":
			if _lockbox(enemy):
				return _lockboxed()
			var traded := _swap_hands(side, enemy, ["hand_swap"])
			return {"private": {"gave": traded[0], "took": traded[1]}, "public": {"gave": traded[0].size(), "took": traded[1].size()}}
		"reshuffle":
			if _lockbox(enemy):
				return _lockboxed()
			var hand := _unplayed(enemy)
			if hand.is_empty():
				return {"error": "They have no unplayed card."}
			var count := _redeal(enemy, hand).size()
			return {"private": {"count": count}, "public": {"count": count}}
		"scramble":
			var known: Array = []
			for p: Dictionary in _side_pieces(side):
				var rank := known_rank(enemy, p["id"])
				if rank != "":
					known.append([p["id"], rank])
			if known.size() < 2:
				return {"error": "They know fewer than 2 of your ranks."}
			known.shuffle()
			for i in known.size():
				_reveal(enemy, {"piece_id": known[i][0], "rank": known[(i + 1) % known.size()][1], "source": "scramble"})
			return {"private": {"count": known.size()}, "public": {"count": known.size()}}
		"battle_plan":
			if _own_rank(side, "MAJ").is_empty():
				return {"error": "You have no Major on the board."}
			var plan := _window(id, side, side, now_turn + 1, PowerupLibrary.BATTLE_PLAN_TURNS)
			plan["public"] = {}
			return plan
		"investment":
			_add_effect("investment", side, side, {"from_turn": now_turn + PowerupLibrary.INVESTMENT_TURNS, "to_turn": now_turn + PowerupLibrary.INVESTMENT_TURNS})
			return {"private": {"turns": PowerupLibrary.INVESTMENT_TURNS, "cards": PowerupLibrary.INVESTMENT_CARDS}}
		"body_double":
			var flag := _own_rank(side, "FLG")
			if flag.is_empty():
				return {"error": "Your Flag is not on the board."}
			if not _enemy_adjacent(Vector2i(flag["x"], flag["y"]), side):
				return {"error": "Only when an enemy piece stands next to your Flag."}
			var waiting := str(_pending_flag.get("id", ""))
			var doubles := _side_pieces(side).filter(func(p: Dictionary) -> bool:
				return p["id"] != flag["id"] and p["id"] != waiting and p["y"] != Ranks.goal_row(side) and known_rank(enemy, p["id"]) == "")
			if doubles.is_empty() or flag["id"] == waiting:
				return {"error": "No piece of yours could stand in for the Flag."}
			var double: Dictionary = doubles.pick_random()
			var stand_in: String = double["rank"]
			double["rank"] = flag["rank"]
			flag["rank"] = stand_in
			_forget(enemy, [flag["id"], double["id"]])
			return {"private": {"piece_ids": [flag["id"], double["id"]]}, "forget": [flag["id"], double["id"]]}
		"reserve":
			if not _effect("reserve", side).is_empty():
				return {"error": "You already have a card in reserve."}
			var spares: Array = PowerupLibrary.ids().filter(func(card: String) -> bool: return card != "reserve" and not loadouts[side].has(card))
			if spares.is_empty():
				return {"error": "There is nothing left to set aside."}
			var spare: String = spares.pick_random()
			_add_effect("reserve", side, side, {"card": spare})
			return {"private": {"card": spare}}
		"rally_to_the_colors":
			var colors := _own_rank(side, "FLG")
			if colors.is_empty():
				return {"error": "Your Flag is not on the board."}
			_add_effect("rally_to_the_colors", side, side, {"from_turn": now_turn, "to_turn": now_turn + PowerupLibrary.COLORS_TURNS - 1})
			_reveal(enemy, {"piece_id": colors["id"], "rank": "FLG", "source": "rally_to_the_colors"})
			var rally := {"piece_id": colors["id"], "turns": PowerupLibrary.COLORS_TURNS}
			return {"private": rally, "public": rally.duplicate()}
	return {"error": "That powerup does not exist."}


## Backfire and Mimicry: the card `side` just played works for its opponent instead (or as well). A
## card aimed at an enemy piece hits a random piece of `side`'s own, a card on one's own piece lands on
## a random piece of the opponent's; anything else that needs a target, uses the turn or works on the
## running clock can't, and fizzles. The parts are the turned-around play's, as {played, result}.
func _reverse(id: String, side: String) -> Dictionary:
	var other := Ranks.opponent(side)
	var fizzled := {"private": {"played": id, "fizzled": true}, "public": {"played": id, "fizzled": true}, "ends_turn": false}
	var aim: String = PowerupLibrary.info(id).get("target", "")
	if not aim in [PowerupLibrary.TARGET_NONE, PowerupLibrary.TARGET_ENEMY_PIECE, PowerupLibrary.TARGET_OWN_PIECE] \
			or PowerupLibrary.consumes_turn(id) or id in PowerupLibrary.NOT_REVERSIBLE:
		return fizzled
	var target := {}
	if aim != PowerupLibrary.TARGET_NONE:
		var owner := side if aim == PowerupLibrary.TARGET_ENEMY_PIECE else other
		var open: Array = _side_pieces(owner).filter(func(p: Dictionary) -> bool: return _effect("camouflage", owner, p["id"]).is_empty())
		if open.is_empty():
			return fizzled
		target = {"piece_id": open.pick_random()["id"]}
	var outcome := _apply_powerup(id, other, target)
	if outcome.has("error"):
		return fizzled
	var result: Dictionary = outcome.get("public", {})
	return {"private": {"played": id, "result": result}, "public": {"played": id, "result": result.duplicate(true)},
		"forget": outcome.get("forget", []), "ends_turn": false, "removed": outcome.get("removed", [])}


## Deflector: a card aimed at one of the opponent's pieces (one it could really target) is spent for
## nothing, and the opponent gets a copy. {} when nothing deflects it.
func _deflected(id: String, side: String, target: Dictionary) -> Dictionary:
	var enemy := Ranks.opponent(side)
	if not PowerupLibrary.info(id).get("target", "") in ENEMY_TARGETS:
		return {}
	var ids: Array = []
	if target.get("piece_id") is String:
		ids.append(target["piece_id"])
	if target.get("piece_ids") is Array:
		ids.append_array(target["piece_ids"].filter(func(pid: Variant) -> bool: return pid is String))
	var hit := ids.any(func(pid: String) -> bool: return pieces.has(pid) and pieces[pid]["side"] == enemy and _effect("camouflage", enemy, pid).is_empty())
	if not hit or not _effect("firewall", side, "", _turns[side]).is_empty() or not _consume("deflector", enemy):
		return {}
	if not loadouts[enemy].has(id):
		_give_card(enemy, id)
	return {"private": {"deflected": true}, "public": {"deflected": true}, "ends_turn": false}


## A secret trap on `side`'s cards (Backfire, Mimicry) goes off: true if one was waiting.
func _spring_trap(type: String, side: String) -> bool:
	var trap := _effect(type, side, "", _turns[side])
	if trap.is_empty():
		return false
	_effects.erase(trap)
	return true


## Seconds off the running turn's clock, never below a few seconds left (Tariff, a Trojan).
func _cut_clock(seconds: int) -> void:
	if turn_paused or turn_deadline <= 0.0:
		return
	turn_deadline = maxf(turn_deadline - float(seconds), minf(turn_deadline, now() + float(PowerupLibrary.TARIFF_FLOOR)))


## A card joins `side`'s hand, unplayed: a fleeting one only until its turn ends, a Trojan a dud.
func _give_card(side: String, card: String, fleeting := false, trojan := false) -> void:
	loadouts[side].append(card)
	_fleeting[side].erase(card)
	_trojans[side].erase(card)
	if fleeting:
		_fleeting[side].append(card)
	if trojan:
		_trojans[side].append(card)


## An unplayed card leaves `side`'s hand.
func _take_card(side: String, card: String) -> void:
	loadouts[side].erase(card)
	_fleeting[side].erase(card)
	_trojans[side].erase(card)


## A random unplayed card of each player's (`side`'s not in `except`) for a duel or a pot, or [] when
## either has none.
func _stakes(side: String, except: Array) -> Array:
	var mine: Array = _unplayed(side).filter(func(card: String) -> bool: return not except.has(card))
	var theirs := _unplayed(Ranks.opponent(side))
	if mine.is_empty() or theirs.is_empty():
		return []
	return [mine.pick_random(), theirs.pick_random()]


## Hand Swap: the two sides' unplayed cards change hands (a Trojan or a fleeting card stays one),
## except a card the other side already holds (and `except`). Returns [the cards `a` gave, took].
func _swap_hands(a: String, b: String, except: Array) -> Array:
	var give: Array = _unplayed(a).filter(func(card: String) -> bool: return not except.has(card) and not loadouts[b].has(card))
	var take: Array = _unplayed(b).filter(func(card: String) -> bool: return not loadouts[a].has(card))
	var moves: Array = []
	for pair: Array in [[a, b, give], [b, a, take]]:
		for card: String in pair[2]:
			moves.append([pair[1], card, _fleeting[pair[0]].has(card), _trojans[pair[0]].has(card)])
			_take_card(pair[0], card)
	for move: Array in moves:
		_give_card(move[0], move[1], move[2], move[3])
	return [give, take]


## The user's piece and the enemy piece from `target.piece_ids`: {mine, enemy}, or {error}.
func _own_and_enemy(side: String, target: Dictionary, message: String) -> Dictionary:
	var ids: Variant = target.get("piece_ids")
	if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String or ids[0] == ids[1]:
		return {"error": message}
	var mine := _own_piece(side, {"piece_id": ids[0]})
	if mine.is_empty():
		return {"error": "Pick one of your pieces."}
	var theirs := _enemy_piece(side, {"piece_id": ids[1]})
	if theirs.is_empty():
		return {"error": _enemy_error(side, ids[1])}
	return {"mine": mine, "enemy": theirs}


## The unit step from `from` toward `to` when they share a row or column 2 to `reach` squares apart
## with only empty, open squares between; zero otherwise.
func _line_step(from: Dictionary, to: Dictionary, reach: int) -> Vector2i:
	var delta := Vector2i(to["x"] - from["x"], to["y"] - from["y"])
	var distance := absi(delta.x) + absi(delta.y)
	if (delta.x != 0 and delta.y != 0) or distance < 2 or distance > reach:
		return Vector2i.ZERO
	var step := Vector2i(signi(delta.x), signi(delta.y))
	for i in range(1, distance):
		var cell := Vector2i(from["x"], from["y"]) + step * i
		if not piece_at(cell).is_empty() or is_blocked(cell):
			return Vector2i.ZERO
	return step


## Where `side`'s card may put an enemy piece: an empty, open square off `side`'s back row.
func _landing(side: String, cell: Vector2i) -> bool:
	return Ranks.in_bounds(cell) and cell.y != back_row(side) and piece_at(cell).is_empty() and not is_blocked(cell)


## The two middle rows (Supply Cache).
static func is_middle_row(y: int) -> bool:
	return y * 2 == Ranks.ROWS - 2 or y * 2 == Ranks.ROWS


## Effects on a piece that left the board.
func _drop_effects_on(piece_id: String) -> void:
	_effects = _effects.filter(func(e: Dictionary) -> bool: return str(e.get("piece_id", "")) != piece_id)


## `viewer` forgets everything it learned about those pieces.
func _forget(viewer: String, ids: Array) -> void:
	_revealed[viewer] = _revealed[viewer].filter(func(e: Dictionary) -> bool: return not ids.has(e["piece_id"]))


## The rank a piece fights a clash with: Resistance makes a Private a Sergeant, Adrenaline lifts a
## rank by one and Fatigue lowers it by one (each spent on use). The causes land in `tags`.
func _fighting_rank(piece: Dictionary, tags: Dictionary) -> String:
	var side: String = piece["side"]
	var rank: String = piece["rank"]
	if rank == "PVT" and not _effect("resistance", side, "", _turns[side]).is_empty():
		rank = "SGT"
		tags["resistance"] = side
	if PROMOTE.has(rank) and _consume("adrenaline", side, piece["id"]):
		rank = PROMOTE[rank]
		tags["adrenaline"] = side
	if PowerupLibrary.DEMOTE.has(rank) and _consume("fatigue", side, piece["id"]):
		rank = PowerupLibrary.DEMOTE[rank]
		tags["fatigue"] = side
	return rank


## Rally to the Colors: the defender stands next to its own Flag while its side's rally lasts.
func _rallied(defender: Dictionary) -> bool:
	var side: String = defender["side"]
	if _effect("rally_to_the_colors", side, "", _turns[side]).is_empty():
		return false
	var flag := _own_rank(side, "FLG")
	return not flag.is_empty() and absi(flag["x"] - defender["x"]) + absi(flag["y"] - defender["y"]) == 1


## Escape Tunnel: a piece about to be eliminated escapes to a random empty, open square of its back
## row instead. True if it did.
func _escape(piece: Dictionary) -> bool:
	var side: String = piece["side"]
	var row := back_row(side)
	var room: Array = range(Ranks.COLS).filter(func(x: int) -> bool: return piece_at(Vector2i(x, row)).is_empty() and not is_blocked(Vector2i(x, row)))
	if room.is_empty() or not _consume("escape_tunnel", side, piece["id"]):
		return false
	_place(piece, Vector2i(room.pick_random(), row))
	return true


## Double Cross: the attacking Spy is called off and joins the defender's army on its square with a
## new id; its old side is told what it is.
func _turn_coat(spy: Dictionary, defender: Dictionary) -> Array:
	var side: String = defender["side"]
	var cell := Vector2i(spy["x"], spy["y"])
	pieces.erase(spy["id"])
	_drop_effects_on(spy["id"])
	_forget(side, [spy["id"]])
	var turned := _add_piece(side, "SPY", cell)
	_reveal(Ranks.opponent(side), {"piece_id": turned["id"], "rank": "SPY", "source": "double_cross"})
	return [{"defender_id": defender["id"], "outcome": "defender", "eliminated": [spy["id"]], "double_cross": side,
		"piece": {"id": turned["id"], "x": cell.x, "y": cell.y}}, []]


## After a clash: a baited defender sticks its surviving attacker, Double or Nothing pays or costs
## cards, Spoils of War pays a card for a fallen defender, and a traced piece that survived tells its
## rank. The clash keys to report.
func _clash_rewards(attacker: Dictionary, defender: Dictionary, outcome: String, defender_fell: bool) -> Dictionary:
	var attacker_side: String = attacker["side"]
	var defender_side: String = defender["side"]
	var report := {}
	if _consume("bait", defender_side, defender["id"]):
		report["bait"] = defender_side
		if pieces.has(attacker["id"]):
			var next: int = _turns[attacker_side] + 1
			_add_effect("freeze", attacker_side, defender_side, {"piece_id": attacker["id"], "from_turn": next, "to_turn": next + PowerupLibrary.BAIT_FREEZE - 1})
	if _consume("double_or_nothing", attacker_side):
		var result: String = {"attacker": "won", "defender": "lost", "both": "tie"}[outcome]
		report["double_or_nothing"] = {"side": attacker_side, "result": result}
		if result == "won":
			_draw(attacker_side, PowerupLibrary.DOUBLE_OR_NOTHING_CARDS)
		elif result == "lost" and not _unplayed(attacker_side).is_empty():
			_take_card(attacker_side, _unplayed(attacker_side).pick_random())
	var spoils := _effect("spoils_of_war", attacker_side, "", _turns[attacker_side]) if defender_fell else {}
	if not spoils.is_empty():
		_draw(attacker_side, 1)
		if int(spoils["left"]) > 1:
			spoils["left"] = int(spoils["left"]) - 1
		else:
			_effects.erase(spoils)
		report["spoils"] = attacker_side
	for fighter: Dictionary in [attacker, defender]:
		var tracer := _effect("tracer", fighter["side"], fighter["id"]) if pieces.has(fighter["id"]) else {}
		if not tracer.is_empty():
			_effects.erase(tracer)
			_reveal(tracer["by"], {"piece_id": fighter["id"], "rank": _apparent_rank(pieces[fighter["id"]]), "source": "tracer"})
	return report


## Ice: a plain step that ends on an Ice Patch slides one square further the same way, if that square
## is empty and open. The square the piece ends on.
func _slide(piece: Dictionary, from: Vector2i, to: Vector2i) -> Vector2i:
	var delta := to - from
	var iced := _effects.any(func(e: Dictionary) -> bool: return e["type"] == "ice" and e["x"] == to.x and e["y"] == to.y)
	var further := to + Vector2i(signi(delta.x), signi(delta.y))
	if not iced or (delta.x != 0 and delta.y != 0 and absi(delta.x) != absi(delta.y)) \
			or not Ranks.in_bounds(further) or not piece_at(further).is_empty() or is_blocked(further):
		return to
	_place(piece, further)
	return further


## After a move: Hit and Run springs a winning attacker back, an Escort follows its Captain, sleepers
## next to the mover wake, Spotters see who stops beside them, and a Supply Cache goes to the side
## whose piece now stands on it. The result keys to add.
func _after_move(side: String, piece_id: String, from: Vector2i, landed: Vector2i, clash: Variant) -> Dictionary:
	var extras := {}
	var mover: Dictionary = pieces.get(piece_id, {})
	var t: int = _turns[side]
	if clash != null and not mover.is_empty() and Vector2i(mover["x"], mover["y"]) == landed and piece_at(from).is_empty() \
			and not is_blocked(from) and not _effect("hit_and_run", side, "", t).is_empty():
		_consume("hit_and_run", side)
		_place(mover, from)
		extras["hit_and_run"] = {"piece_id": piece_id, "to": {"x": from.x, "y": from.y}}
	var escort := _effect("escort", side, "", t)
	var follower: Dictionary = pieces.get(str(escort.get("piece_id", "")), {})
	if not escort.is_empty() and escort["leader"] == piece_id and not mover.is_empty() and Vector2i(mover["x"], mover["y"]) != from \
			and not follower.is_empty() and piece_at(from).is_empty() and not is_frozen(side, follower["id"]) \
			and absi(follower["x"] - from.x) + absi(follower["y"] - from.y) == 1:
		_effects.erase(escort)
		extras["escort"] = {"piece_id": follower["id"], "from": {"x": follower["x"], "y": follower["y"]}, "to": {"x": from.x, "y": from.y}}
		_place(follower, from)
	var woke: Array = []
	if not mover.is_empty():
		var near := func(other: Dictionary) -> bool: return absi(other["x"] - mover["x"]) + absi(other["y"] - mover["y"]) == 1
		for e: Dictionary in _effects.duplicate():
			var sleeper: Dictionary = pieces.get(str(e.get("piece_id", "")), {}) if e["type"] == "lullaby" and e["by"] == side else {}
			if not sleeper.is_empty() and near.call(sleeper):
				_effects.erase(e)
				woke.append(sleeper["id"])
			var spotter: Dictionary = pieces.get(str(e.get("piece_id", "")), {}) if e["type"] == "spotter" and e["side"] != side else {}
			if not spotter.is_empty() and near.call(spotter):
				_note_group(e["side"], mover, "spotter")
	if not woke.is_empty():
		extras["woke"] = woke
	for e: Dictionary in _effects.duplicate():
		var standing := piece_at(Vector2i(e["x"], e["y"])) if e["type"] == "supply_cache" else {}
		if not standing.is_empty() and standing["side"] == side:
			_effects.erase(e)
			_draw(side, PowerupLibrary.CACHE_CARDS)
			extras["cache"] = {"x": e["x"], "y": e["y"], "side": side}
	return extras


## `side`'s turn ends: Mirror Clock caps the opponent's mirrored turn at the seconds this one took (a
## few at least), Chess Clock carries the seconds left over to `side`'s next turn and a Speed Bet pays
## or costs seconds on it.
func _settle_clocks(side: String) -> void:
	var at := now()
	var took := ceili(at - _turn_started)
	var left := 0 if turn_paused or turn_deadline <= 0.0 else maxi(0, floori(turn_deadline) - floori(at))
	var next: int = _turns[side] + 1
	for e: Dictionary in _effects.duplicate():
		if e["by"] != side or e.has("seconds"):
			continue
		match e["type"]:
			"mirror_clock":
				e["seconds"] = maxi(PowerupLibrary.MIRROR_CLOCK_MIN, took)
			"chess_clock":
				if mini(PowerupLibrary.CHESS_CLOCK_MAX, left) > 0:
					e.merge({"from_turn": next, "to_turn": next, "seconds": mini(PowerupLibrary.CHESS_CLOCK_MAX, left)}, true)
				else:
					_effects.erase(e)
			"speed_bet":
				var fast := floori(at) - int(e["at"]) <= PowerupLibrary.SPEED_BET_WINDOW
				e.merge({"from_turn": next, "to_turn": next, "seconds": PowerupLibrary.SPEED_BET_WIN if fast else -PowerupLibrary.SPEED_BET_LOSS}, true)


## What happens when `side`'s turn starts: Sleeper Agents wake, Investments pay out, Barrages land,
## fires spread and a Reserve card joins an empty hand.
func _start_of_turn(side: String) -> void:
	_wake_sleepers(side)
	var t: int = _turns[side]
	for e: Dictionary in _effects.duplicate():
		if e["side"] != side or int(e.get("from_turn", t + 1)) > t:
			continue
		if e["type"] == "investment":
			_effects.erase(e)
			_draw(side, PowerupLibrary.INVESTMENT_CARDS)
		elif e["type"] == "barrage":
			_effects.erase(e)
			_land_barrage(e)
	_spread_fires(side)
	_release_reserve(side)


## Barrage: every piece in the 3x3 area is frozen for its owner's next turn (the barrage's owner is
## starting its turn, so its own pieces lose this one).
func _land_barrage(barrage: Dictionary) -> void:
	var owner: String = barrage["by"]
	for p: Dictionary in pieces.values():
		if absi(p["x"] - int(barrage["x"])) > 1 or absi(p["y"] - int(barrage["y"])) > 1:
			continue
		var from: int = _turns[p["side"]] if p["side"] == owner else _turns[p["side"]] + 1
		_add_effect("freeze", p["side"], owner, {"piece_id": p["id"], "from_turn": from, "to_turn": from + PowerupLibrary.BARRAGE_TURNS - 1})


## Wildfire: at the start of the burning side's turn each fire spreads to a random empty, open square
## next to one of its squares.
func _spread_fires(side: String) -> void:
	var fires := {}
	for e: Dictionary in _effects:
		if e["type"] == "wildfire" and e["side"] == side:
			if not fires.has(e["fire"]):
				fires[e["fire"]] = []
			fires[e["fire"]].append(e)
	for fire: Variant in fires:
		var squares: Array = fires[fire]
		var spots := {}
		for square: Dictionary in squares:
			for dir: Vector2i in DIRECTIONS:
				var cell := Vector2i(square["x"], square["y"]) + dir
				if Ranks.in_bounds(cell) and piece_at(cell).is_empty() and not is_blocked(cell):
					spots[cell] = true
		if spots.is_empty():
			continue
		var spread: Vector2i = spots.keys().pick_random()
		var first: Dictionary = squares[0]
		_add_effect("wildfire", side, first["by"], {"x": spread.x, "y": spread.y, "fire": first["fire"], "from_turn": first["from_turn"], "to_turn": first["to_turn"]})


## Reserve: its card joins the hand once `side` has no other unplayed card.
func _release_reserve(side: String) -> void:
	var reserve := _effect("reserve", side)
	if reserve.is_empty() or not _unplayed(side).is_empty():
		return
	_effects.erase(reserve)
	if loadouts[side].has(reserve["card"]):
		_draw(side, 1)
	else:
		_give_card(side, reserve["card"])


## A turn-window effect: Time Extension, Time Squeeze, Quick Step, Sabotage.
func _window(type: String, side: String, by: String, from: int, turns: int, seconds := 0, row := -1) -> Dictionary:
	var extra := {"from_turn": from, "to_turn": from + turns - 1}
	var info := {"turns": turns}
	if seconds != 0:
		extra["seconds"] = seconds
		info["seconds"] = seconds
	if row >= 0:
		extra["y"] = row
		info["y"] = row
	_add_effect(type, side, by, extra)
	return {"private": info, "public": info}


func _add_effect(type: String, side: String, by: String, extra: Dictionary) -> void:
	_seq += 1
	var effect := {"seq": _seq, "type": type, "side": side, "by": by}
	effect.merge(extra)
	_effects.append(effect)


## The first matching effect; with `at_turn` >= 0 a window effect only counts when that turn of its
## side falls inside the window.
func _effect(type: String, side: String, piece_id := "", at_turn := -1) -> Dictionary:
	for e: Dictionary in _effects:
		if e["type"] != type or e["side"] != side:
			continue
		if piece_id != "" and e.get("piece_id", "") != piece_id:
			continue
		if at_turn >= 0 and (at_turn < int(e.get("from_turn", -999999)) or at_turn > int(e.get("to_turn", 999999))):
			continue
		return e
	return {}


## Uses up a one-shot effect (Fortify, Second Chance, Rally Cry). True if there was one.
func _consume(type: String, side: String, piece_id := "") -> bool:
	var e := _effect(type, side, piece_id)
	if e.is_empty():
		return false
	_effects.erase(e)
	return true


## Turns of the effect's side still covered, counting the running turn if it is that side's.
func _turns_left(effect: Dictionary) -> Variant:
	if not effect.has("to_turn"):
		return null
	var side: String = effect["side"]
	var current: int = _turns[side] if turn == side else _turns[side] + 1
	return maxi(0, int(effect["to_turn"]) - maxi(int(effect.get("from_turn", current)), current) + 1)


## `mine`: effects the viewer created (secrets included); `opponent`: the opponent's effects the
## viewer may see. Plus armed Smoke/Chaos, an active fog, a Double March and Jammers.
func _effects_view(viewer: String) -> Dictionary:
	var enemy := Ranks.opponent(viewer)
	var mine: Array = []
	var theirs: Array = []
	for e: Dictionary in _effects:
		var shown := {"type": e["type"], "side": e["side"]}
		for key: String in ["piece_id", "seconds", "x", "y", "left", "card", "leader", "cards"]:
			if e.has(key):
				shown[key] = e[key]
		if e.has("to_turn"):
			shown["turns_left"] = _turns_left(e)
		if e["by"] == viewer:
			if e.has("fake_rank"):
				shown["fake_rank"] = e["fake_rank"]
			mine.append(shown)
		elif e["type"] in VISIBLE_EFFECTS:
			theirs.append(shown)
	var armed := {"smoke_screen": _smoke, "chaos_order": Ranks.opponent(_chaos) if _chaos != "" else ""}
	for type: String in armed:
		var by: String = armed[type]
		if by == viewer:
			mine.append({"type": type, "side": enemy if type == "chaos_order" else viewer, "armed": true})
		elif by == enemy:
			theirs.append({"type": type, "side": viewer if type == "chaos_order" else enemy, "armed": true})
	if fog_against(enemy):
		mine.append({"type": "smoke_screen", "side": viewer, "active": true})
	elif fog_against(viewer):
		theirs.append({"type": "smoke_screen", "side": enemy, "active": true})
	if not _march.is_empty() and _march["side"] == viewer:
		mine.append({"type": "double_march", "side": viewer, "first_piece_id": _march["first"] if _march["first"] != "" else null})
	elif not _march.is_empty() and _march["side"] == enemy:
		theirs.append({"type": "double_march", "side": enemy, "moves_left": 2 if _march["first"] == "" else 1})
	if jammed(enemy):
		mine.append({"type": "jammer", "side": enemy, "until": _iso(_jammed_until[enemy])})
	if jammed(viewer):
		theirs.append({"type": "jammer", "side": viewer, "until": _iso(_jammed_until[viewer])})
	return {"mine": mine, "opponent": theirs}


## Whether Wildcard, Echo and Copycat may replay a card: no target, keeps the turn, not a hand-changer.
static func replayable(card: String) -> bool:
	return PowerupLibrary.has(card) and PowerupLibrary.info(card)["target"] == PowerupLibrary.TARGET_NONE \
		and not PowerupLibrary.consumes_turn(card) and not card in PowerupLibrary.NOT_REPLAYABLE


## Another card's effect played for `side`: {played, result} in the private and public parts.
func _replay(card: String, side: String) -> Dictionary:
	var inner := _apply_powerup(card, side, {})
	if inner.has("error"):
		return inner
	return {"private": {"played": card, "result": inner.get("private", {})},
		"public": {"played": card, "result": inner.get("public", {})}, "forget": inner.get("forget", [])}


## Random cards `side` doesn't hold join its hand, unplayed (fleeting ones only until its turn ends),
## the first one Foresight's if it set one aside. Fewer when the library runs out.
func _draw(side: String, count: int, except: Array = [], fleeting := false) -> Array:
	var drawn: Array = []
	for i in count:
		var pool: Array = PowerupLibrary.ids().filter(func(card: String) -> bool: return not loadouts[side].has(card) and not except.has(card))
		var foreseen: String = _next_draw[side]
		_next_draw[side] = ""
		if pool.is_empty():
			break
		# Foresight picked this draw already (unless the side came to hold it meanwhile).
		var card: String = foreseen if pool.has(foreseen) else pool.pick_random()
		_give_card(side, card, fleeting)
		drawn.append(card)
	return drawn


## Mulligan and Reshuffle: each of `cards` in `side`'s hand becomes a random card it didn't hold
## before, so none of the old hand comes back and no new card comes twice. The new cards.
func _redeal(side: String, cards: Array) -> Array:
	var held: Array = loadouts[side].duplicate()
	var drawn: Array = []
	for card: String in cards:
		var pool: Array = PowerupLibrary.ids().filter(func(other: String) -> bool: return not held.has(other))
		if pool.is_empty():
			break
		var fresh: String = pool.pick_random()
		_replace_slot(side, card, fresh)
		held.append(fresh)
		drawn.append(fresh)
	return drawn


## An unplayed card in the hand becomes another (Mulligan, Card Swap, Reshuffle); a fleeting slot stays
## fleeting, a Trojan becomes a real card.
func _replace_slot(side: String, card: String, with: String) -> void:
	loadouts[side][loadouts[side].find(card)] = with
	_trojans[side].erase(card)
	_trojans[side].erase(with)
	if _fleeting[side].has(card):
		_fleeting[side].erase(card)
		_fleeting[side].append(with)


## Ranks (as intel reports them) of up to `count` random enemy pieces `viewer` hasn't identified.
func _spy_on(viewer: String, count: int, source: String) -> Array:
	var hidden := _unidentified(viewer)
	hidden.shuffle()
	var report: Array = []
	for spied: Dictionary in hidden.slice(0, count):
		var rank := _apparent_rank(spied)
		_reveal(viewer, {"piece_id": spied["id"], "rank": rank, "source": source})
		report.append({"piece_id": spied["id"], "rank": rank})
	return report


## The opponent learns the rank (as their intel reports it) of one random piece of `side`'s they
## haven't identified: {piece_id, rank}, or null when they know them all.
func _leak(side: String, source: String) -> Variant:
	var pool := _unidentified(Ranks.opponent(side))
	if pool.is_empty():
		return null
	var piece: Dictionary = pool.pick_random()
	var rank := _apparent_rank(piece)
	_reveal(Ranks.opponent(side), {"piece_id": piece["id"], "rank": rank, "source": source})
	return {"piece_id": piece["id"], "rank": rank}


## Notes the rank group (as intel reports it) of one enemy piece for `viewer`.
func _note_group(viewer: String, piece: Dictionary, source: String) -> Dictionary:
	var group := PowerupLibrary.group_of(_apparent_rank(piece))
	_reveal(viewer, {"piece_id": piece["id"], "group": group, "source": source})
	return {"piece_id": piece["id"], "group": group}


## Showdown for one viewer: groups of a few random pieces of the other side it has no group for,
## never the Flag.
func _glimpse(viewer: String) -> Array:
	var pool: Array = _side_pieces(Ranks.opponent(viewer)).filter(func(p: Dictionary) -> bool:
		return p["rank"] != "FLG" and not _knows_group(viewer, p["id"]))
	pool.shuffle()
	return pool.slice(0, PowerupLibrary.SHOWDOWN_REVEALS).map(func(p: Dictionary) -> Dictionary: return _note_group(viewer, p, "showdown"))


## Endgame cards: both armies are down to `limit` pieces.
func _endgame(limit: int) -> bool:
	return _side_pieces(Ranks.WHITE).size() <= limit and _side_pieces(Ranks.BLACK).size() <= limit


## Lockbox: `side`'s hand can't be stolen, swapped, padlocked or read.
func _lockbox(side: String) -> bool:
	return not _effect("lockbox", side).is_empty()


## A card spent against a Lockbox: no effect, and both players learn of the Lockbox.
func _lockboxed() -> Dictionary:
	return {"private": {"lockbox": true}, "public": {"lockbox": true}}


## Tariff: a card played this turn costs `side` seconds off its running clock (never below a few
## seconds left). The seconds taken, or 0.
func _tariff(side: String, ends_turn: bool) -> int:
	var tax := _effect("tariff", side, "", _turns[side])
	if tax.is_empty() or ends_turn or turn_paused or turn_deadline <= 0.0:
		return 0
	_cut_clock(int(tax["seconds"]))
	return int(tax["seconds"])


## Momentum: more seconds on `side`'s next turn.
func _momentum_bonus(side: String) -> void:
	var next: int = _turns[side] + 1
	var bonus := _effect("momentum_bonus", side, "", next)
	if bonus.is_empty():
		_add_effect("momentum_bonus", side, side, {"from_turn": next, "to_turn": next, "seconds": PowerupLibrary.MOMENTUM_SECONDS})
	else:
		bonus["seconds"] = int(bonus["seconds"]) + PowerupLibrary.MOMENTUM_SECONDS


## Pieces just eliminated: a Bounty on one pays its hunter cards; an Ante pot goes to the side that
## took it; a Dead Man's Switch freezes the enemy pieces on and around the square it fell on; a fallen
## 5-star General under Chain of Command hands its rank to its side's 4-star General. The clash keys
## to report.
func _after_losses(removed: Array) -> Dictionary:
	var report := {}
	for gone: Dictionary in removed:
		var bounty := _effect("bounty", gone["side"], gone["id"])
		if not bounty.is_empty():
			_effects.erase(bounty)
			_draw(bounty["by"], PowerupLibrary.BOUNTY_CARDS)
			report["bounty"] = bounty["by"]
		# Ante: the first side to eliminate an enemy piece takes the pot.
		for e: Dictionary in _effects.duplicate():
			if e["type"] != "ante":
				continue
			_effects.erase(e)
			var taker := Ranks.opponent(gone["side"])
			for card: String in e["cards"]:
				if not loadouts[taker].has(card):
					_give_card(taker, card)
			report["ante"] = taker
		if _consume("dead_mans_switch", gone["side"]):
			report["dead_mans_switch"] = gone["side"]
			var foe := Ranks.opponent(gone["side"])
			var after: int = _turns[foe] + 1
			for near: Dictionary in _side_pieces(foe):
				if absi(near["x"] - gone["x"]) + absi(near["y"] - gone["y"]) <= 1:
					_add_effect("freeze", foe, gone["side"], {"piece_id": near["id"], "from_turn": after, "to_turn": after + PowerupLibrary.DEAD_MANS_SWITCH_FREEZE - 1})
		if gone["rank"] != "G5" or not _consume("chain_of_command", gone["side"]):
			continue
		var heir := _own_rank(gone["side"], "G4")
		if not heir.is_empty():
			heir["rank"] = "G5"
			_revealed[Ranks.opponent(gone["side"])] = _revealed[Ranks.opponent(gone["side"])].filter(func(e: Dictionary) -> bool: return e["piece_id"] != heir["id"])
			report["chain_of_command"] = gone["side"]
	return report


## How many pieces `side` has fewer than its opponent (comeback cards).
func _behind(side: String) -> int:
	return _side_pieces(Ranks.opponent(side)).size() - _side_pieces(side).size()


func _behind_error(margin: int) -> String:
	return "Only when you have fewer pieces than your opponent." if margin == 1 \
		else Lang.t("Only when you have at least %d fewer pieces than your opponent.") % margin


## The first of `side`'s pieces of that rank on the board, or {}.
func _own_rank(side: String, rank: String) -> Dictionary:
	for p: Dictionary in _side_pieces(side):
		if p["rank"] == rank:
			return p
	return {}


func _unplayed(side: String) -> Array:
	return loadouts[side].filter(func(card: String) -> bool: return not used[side].has(card))


## Enemy pieces whose rank `viewer` doesn't know yet.
func _unidentified(viewer: String) -> Array:
	return _side_pieces(Ranks.opponent(viewer)).filter(func(p: Dictionary) -> bool: return known_rank(viewer, p["id"]) == "")


## The enemy Flag where `viewer` sees it (behind a smoke screen, where it stood before), or {}.
func _seen_flag(viewer: String) -> Dictionary:
	var flag := {}
	for p: Dictionary in _side_pieces(Ranks.opponent(viewer)):
		if p["rank"] == "FLG":
			flag = p
	if flag.is_empty():
		return flag
	for seen: Dictionary in _enemies_seen_by(viewer):
		if seen["id"] == flag["id"]:
			flag = seen
	return flag


## Where a piece stops going straight up or down the board (`step` = ±1) over at most `squares`
## empty, open squares.
func _straight(piece: Dictionary, step: int, squares: int) -> Vector2i:
	var cell := Vector2i(piece["x"], piece["y"])
	for i in squares:
		var further := cell + Vector2i(0, step)
		if not Ranks.in_bounds(further) or not piece_at(further).is_empty() or is_blocked(further):
			break
		cell = further
	return cell


## Moves a piece by powerup and reports it to both players. Traps only go off on normal moves.
func _relocate(piece: Dictionary, cell: Vector2i) -> Dictionary:
	var info := {"piece_id": piece["id"], "from": {"x": piece["x"], "y": piece["y"]}, "to": {"x": cell.x, "y": cell.y}}
	_place(piece, cell)
	_drop_pending_flag([piece["id"]])
	return {"private": info, "public": info}


## A hidden trap of this kind on an empty square of `side`'s half: Mine Field, Quicksand, Tripwire.
func _bury(side: String, target: Dictionary, now_turn: int, kind: String, turns: int) -> Dictionary:
	var cell := _cell(target)
	if cell == Vector2i(-1, -1):
		return {"error": "Pick a square on the board."}
	if not _trap_spot(side, cell):
		return {"error": "Pick an empty square on your half of the board."}
	_mines[side].append({"x": cell.x, "y": cell.y, "from_turn": now_turn + 1, "until_turn": now_turn + turns, "kind": kind})
	return {"private": {"x": cell.x, "y": cell.y, "turns": turns}}


## Whether `owner` has a hidden trap on that square.
func has_trap(owner: String, cell: Vector2i) -> bool:
	return _mine_index(owner, cell) >= 0


func _trap_spot(side: String, cell: Vector2i) -> bool:
	return is_own_half(side, cell) and piece_at(cell).is_empty() and _mine_index(side, cell) < 0 and not is_blocked(cell)


## Overwatch: an enemy piece of `side` that ends its move next to a watched piece is stuck (frozen)
## for its owner's next turns. Returns {x, y, piece_id, turns} or {}.
func _overwatch(side: String, piece_id: String) -> Dictionary:
	var mover: Dictionary = pieces.get(piece_id, {})
	if mover.is_empty():
		return {}
	for e: Dictionary in _effects:
		var watcher: Dictionary = pieces.get(str(e.get("piece_id", "")), {}) if e["type"] == "overwatch" and e["side"] != side else {}
		if watcher.is_empty() or absi(watcher["x"] - mover["x"]) + absi(watcher["y"] - mover["y"]) != 1:
			continue
		var next: int = _turns[side] + 1
		_effects.erase(e)
		_add_effect("freeze", side, Ranks.opponent(side), {"piece_id": piece_id, "from_turn": next, "to_turn": next + PowerupLibrary.OVERWATCH_STUCK_TURNS - 1})
		return {"x": mover["x"], "y": mover["y"], "piece_id": piece_id, "turns": PowerupLibrary.OVERWATCH_STUCK_TURNS}
	return {}


## Wiretap: while `side` is tapped, its next moving pieces tell the tapper their rank.
func _wiretap(side: String, piece_id: String) -> void:
	var tap := _effect("wiretap", side, "", _turns[side])
	if tap.is_empty() or not pieces.has(piece_id):
		return
	_reveal(tap["by"], {"piece_id": piece_id, "rank": _apparent_rank(pieces[piece_id]), "source": "wiretap"})
	if int(tap["left"]) > 1:
		tap["left"] = int(tap["left"]) - 1
	else:
		_effects.erase(tap)


func _reveal(viewer: String, entry: Dictionary) -> void:
	entry["move_number"] = move_number
	_revealed[viewer].append(entry)


func _knows_group(viewer: String, piece_id: String) -> bool:
	for entry: Dictionary in _revealed[viewer]:
		if entry["piece_id"] == piece_id and (entry.has("rank") or entry.has("group")):
			return true
	return false


## What enemy intel reports for a piece: the truth, Static's noise, its Decoy's lie (a fresh lie if a
## Shuffle turned the old one into the truth), or a Spy under Deep Cover passing for a Private. Clear
## Signal always hears the truth.
func _apparent_rank(piece: Dictionary) -> String:
	var viewer := Ranks.opponent(piece["side"])
	if not _effect("clear_signal", viewer, "", _turns[viewer]).is_empty():
		return piece["rank"]
	if not _effect("static", viewer, "", _turns[viewer]).is_empty():
		return _fake_rank(piece)
	var decoy := _effect("decoy", piece["side"], piece["id"])
	if decoy.is_empty():
		return "PVT" if piece["rank"] == "SPY" and not _effect("deep_cover", piece["side"]).is_empty() else piece["rank"]
	if decoy["fake_rank"] == piece["rank"]:
		decoy["fake_rank"] = _fake_rank(piece)
	return decoy["fake_rank"]


func _fake_rank(piece: Dictionary) -> String:
	var options: Array = []
	for p: Dictionary in _side_pieces(piece["side"]):
		if p["rank"] != piece["rank"] and not options.has(p["rank"]):
			options.append(p["rank"])
	if options.is_empty():
		options = Ranks.INFO.keys().filter(func(code: String) -> bool: return code != piece["rank"])
	return options.pick_random()


# --- Internals ----------------------------------------------------------------------------------

func _fail(message: String) -> Dictionary:
	return {"ok": false, "error": message, "result": {}, "event": {}, "ends_turn": false, "forget": []}


func _add_piece(side: String, rank: String, cell: Vector2i) -> Dictionary:
	var id := "p%02d" % _next_id
	_next_id += 1
	pieces[id] = {"id": id, "side": side, "rank": rank, "x": cell.x, "y": cell.y}
	return pieces[id]


func _place(piece: Dictionary, cell: Vector2i) -> void:
	piece["x"] = cell.x
	piece["y"] = cell.y


func _side_pieces(side: String) -> Array:
	return pieces.values().filter(func(p: Dictionary) -> bool: return p["side"] == side)


## The enemy army as `viewer` sees it: as it stood before a smoke-screened move while the fog lasts.
func _enemies_seen_by(viewer: String) -> Array:
	if fog_against(viewer) and not is_over():
		return _fog["pieces"]
	return _side_pieces(Ranks.opponent(viewer))


func _march_first(side: String) -> String:
	return str(_march["first"]) if not _march.is_empty() and _march["side"] == side else ""


## Resolve an attack. Fortify bounces it; Double Cross turns an attacking Spy; Resistance, Adrenaline
## and Fatigue change the ranks that fight; Royal Guard beats a Spy attacking the 5-star General and
## Rally to the Colors wins for a defender next to its Flag; Battle Plan calls off a Major's losing
## attack; a Trench wins the defender a tie; Morale Boost wins the attacker one; Rally Cry turns a tie
## into a win; a Booby Trap takes a winning attacker down with the defender; Second Chance saves a
## piece that would fall where it stood, an Escape Tunnel sends it to its back row (the attacker
## only advances onto a square that emptied). Then Vengeance, Momentum, Valor, Bait, Double or
## Nothing, Spoils of War, Tracers, Bounties, Antes, Dead Man's Switches and Chain of Command.
## Returns [clash payload, removed pieces].
func _clash(attacker: Dictionary, defender: Dictionary, to: Vector2i) -> Array:
	var attacker_side: String = attacker["side"]
	var defender_side: String = defender["side"]
	if _consume("fortify", defender_side, defender["id"]):
		return [{"defender_id": defender["id"], "outcome": "bounce", "eliminated": []}, []]
	# Double Cross: a Spy attacking turns coat instead.
	if attacker["rank"] == "SPY" and _consume("double_cross", defender_side):
		return _turn_coat(attacker, defender)
	# Resistance, Adrenaline and Fatigue change the ranks the two fight with.
	var tags := {}
	var attack_rank := _fighting_rank(attacker, tags)
	var defend_rank := _fighting_rank(defender, tags)
	var guarded: bool = attack_rank == "SPY" and defend_rank == "G5" and not _effect("royal_guard", defender_side).is_empty()
	var colors: bool = not guarded and defender["rank"] != "FLG" and _rallied(defender)
	var outcome := "defender" if guarded or colors else Ranks.resolve_clash(attack_rank, defend_rank)
	# Battle Plan: the Major's losing attack is called off and names the defender.
	if outcome == "defender" and attacker["rank"] == "MAJ" and _consume("battle_plan", attacker_side):
		_reveal(attacker_side, {"piece_id": defender["id"], "rank": _apparent_rank(defender), "source": "battle_plan"})
		var called_off := {"defender_id": defender["id"], "outcome": "bounce", "eliminated": [], "battle_plan": attacker_side}
		called_off.merge(tags)
		return [called_off, []]
	var rally := ""
	var trench := false
	var morale := false
	var booby := false
	if outcome == "both" and _consume("trench", defender_side, defender["id"]):
		outcome = "defender"
		trench = true
	var tie := ""
	if outcome == "both":
		var won := _tie_breaker(attacker, defender)
		if not won.is_empty():
			outcome = won[0]
			tie = won[1]
	if outcome == "both" and not _effect("morale_boost", attacker_side, "", _turns[attacker_side]).is_empty():
		outcome = "attacker"
		morale = true
	if outcome == "both" and not _effect("last_stand", attacker_side).is_empty():
		outcome = "attacker"
		tie = "last_stand"
	elif outcome == "both" and not _effect("last_stand", defender_side).is_empty():
		outcome = "defender"
		tie = "last_stand"
	if outcome == "both":
		var attacker_rally := _consume("rally_cry", attacker_side)
		var defender_rally := _consume("rally_cry", defender_side)
		if attacker_rally != defender_rally:
			rally = attacker_side if attacker_rally else defender_side
			outcome = "attacker" if attacker_rally else "defender"
	if outcome == "both":
		var attacker_coin := _consume("lucky_coin", attacker_side)
		var defender_coin := _consume("lucky_coin", defender_side)
		if attacker_coin or defender_coin:
			outcome = "attacker" if randi() % 2 == 1 else "defender"
			tie = "lucky_coin"
	if outcome == "attacker" and _consume("booby_trap", defender_side, defender["id"]):
		outcome = "both"
		booby = true
	var doomed: Array = {"attacker": [defender], "defender": [attacker], "both": [defender, attacker]}[outcome]
	var removed: Array = []
	var saved: Array = []
	var escaped: Array = []
	for piece: Dictionary in doomed:
		if _consume("second_chance", piece["side"]):
			saved.append(piece["id"])
		elif _escape(piece):
			escaped.append(piece["id"])
		else:
			pieces.erase(piece["id"])
			removed.append(piece.duplicate())
	# The attacker advances onto the square it won, if it emptied (a saved defender stays put).
	if outcome == "attacker" and piece_at(to).is_empty() and pieces.has(attacker["id"]):
		_place(attacker, to)
	# Vengeance: the piece that beat one of the avenger's pieces is stuck.
	var loser: Dictionary = {"attacker": defender, "defender": attacker}.get(outcome, {})
	var winner: Dictionary = {"attacker": attacker, "defender": defender}.get(outcome, {})
	var avenged := not loser.is_empty() and not pieces.has(loser["id"]) and pieces.has(winner["id"]) and _consume("vengeance", loser["side"])
	if avenged:
		var next: int = _turns[winner["side"]] + 1
		_add_effect("freeze", winner["side"], loser["side"], {"piece_id": winner["id"], "from_turn": next, "to_turn": next + PowerupLibrary.VENGEANCE_STUCK_TURNS - 1})
	# Momentum and Valor reward an attack that took its defender down.
	var defender_fell := removed.any(func(p: Dictionary) -> bool: return p["id"] == defender["id"])
	var momentum := defender_fell and not _effect("momentum", attacker_side, "", _turns[attacker_side]).is_empty()
	if momentum:
		_momentum_bonus(attacker_side)
	var promoted := ""
	if outcome == "attacker" and defender_fell and pieces.has(attacker["id"]):
		promoted = "SGT" if attacker["rank"] == "PVT" else str(PowerupLibrary.COMMISSION.get(attacker["rank"], ""))
	var valor := promoted != "" and _consume("valor", attacker_side)
	if valor:
		pieces[attacker["id"]]["rank"] = promoted
		_revealed[defender_side] = _revealed[defender_side].filter(func(e: Dictionary) -> bool: return e["piece_id"] != attacker["id"])
	var rewards := _clash_rewards(attacker, defender, outcome, defender_fell)
	clash_log.append({
		"move_number": move_number, "outcome": outcome,
		"attacker": {"id": attacker["id"], "side": attacker_side, "rank": attacker["rank"]},
		"defender": {"id": defender["id"], "side": defender_side, "rank": defender["rank"]},
	})
	var clash := {"defender_id": defender["id"], "outcome": outcome, "eliminated": removed.map(func(p: Dictionary) -> String: return p["id"])}
	if not saved.is_empty():
		clash["saved"] = saved
	if rally != "":
		clash["rally"] = rally
	if trench:
		clash["trench"] = defender_side
	if morale:
		clash["morale"] = attacker_side
	if booby:
		clash["booby_trap"] = defender_side
	if tie != "":
		clash["tie_won"] = tie
	if avenged:
		clash["vengeance"] = loser["side"]
	if guarded:
		clash["royal_guard"] = defender_side
	if momentum:
		clash["momentum"] = attacker_side
	if valor:
		clash["valor"] = attacker_side
	if colors:
		clash["colors"] = defender_side
	if not escaped.is_empty():
		clash["escaped"] = escaped
	clash.merge(tags)
	clash.merge(rewards)
	clash.merge(_after_losses(removed))
	return [clash, removed]


## Who wins a tie by position: a defender's Shield Wall row, a defender next to its side's 5-star
## General under General's Presence, then High Ground (attacker's square, then defender's).
## Returns [outcome, cause] or [].
func _tie_breaker(attacker: Dictionary, defender: Dictionary) -> Array:
	var attacker_side: String = attacker["side"]
	var defender_side: String = defender["side"]
	for e: Dictionary in _effects:
		if e["type"] == "shield_wall" and e["side"] == attacker_side and e["y"] == defender["y"]:
			return ["defender", "shield_wall"]
	if not _effect("generals_presence", attacker_side).is_empty():
		for p: Dictionary in _side_pieces(defender_side):
			if p["rank"] == "G5" and absi(p["x"] - defender["x"]) + absi(p["y"] - defender["y"]) == 1:
				return ["defender", "generals_presence"]
	for pair: Array in [[attacker, "attacker"], [defender, "defender"]]:
		for e: Dictionary in _effects:
			if e["type"] == "high_ground" and e["side"] == pair[0]["side"] and e["x"] == pair[0]["x"] and e["y"] == pair[0]["y"]:
				return [pair[1], "high_ground"]
	return []


## A piece that ended its step on an enemy Mine Field square is eliminated (a clash with outcome
## "mine"), unless Second Chance saves it. Quicksand instead sticks it (frozen) for its owner's next
## turns; a Tripwire tells its owner the piece's rank. Returns [clash, removed, report] where report
## is {quicksand: {x, y, piece_id, turns}}, {tripwire: {x, y, piece_id}} or {}.
func _trip_mine(side: String, piece_id: String, cell: Vector2i, clash: Variant, removed: Array, from := Vector2i(-1, -1)) -> Array:
	var piece: Dictionary = pieces.get(piece_id, {})
	var enemy := Ranks.opponent(side)
	if piece.is_empty() or Vector2i(piece["x"], piece["y"]) != cell or _mine_index(enemy, cell) < 0 \
			or not _effect("mine_boots", side, piece_id).is_empty():
		return [clash, removed, {}]
	var trap: Dictionary = _mines[enemy][_mine_index(enemy, cell)]
	_mines[enemy].remove_at(_mine_index(enemy, cell))
	if trap.get("kind", "mine") == "quicksand":
		var next: int = _turns[side] + 1
		_add_effect("freeze", side, enemy, {"piece_id": piece_id, "from_turn": next, "to_turn": next + PowerupLibrary.QUICKSAND_STUCK_TURNS - 1})
		return [clash, removed, {"quicksand": {"x": cell.x, "y": cell.y, "piece_id": piece_id, "turns": PowerupLibrary.QUICKSAND_STUCK_TURNS}}]
	if trap.get("kind", "mine") == "tripwire":
		_reveal(enemy, {"piece_id": piece_id, "rank": _apparent_rank(piece), "source": "tripwire"})
		return [clash, removed, {"tripwire": {"x": cell.x, "y": cell.y, "piece_id": piece_id}}]
	if trap.get("kind", "mine") == "spring":
		var back := from if Ranks.in_bounds(from) and piece_at(from).is_empty() else cell
		_place(piece, back)
		return [clash, removed, {"spring": {"x": cell.x, "y": cell.y, "piece_id": piece_id, "to": {"x": back.x, "y": back.y}}}]
	if trap.get("kind", "mine") == "pit":
		var row := back_row(side)
		var room: Array = range(Ranks.COLS).filter(func(x: int) -> bool: return piece_at(Vector2i(x, row)).is_empty() and not is_blocked(Vector2i(x, row)))
		var home := Vector2i(room.pick_random(), row) if not room.is_empty() else cell
		_place(piece, home)
		return [clash, removed, {"pit": {"x": cell.x, "y": cell.y, "piece_id": piece_id, "to": {"x": home.x, "y": home.y}}}]
	if clash == null:
		clash = {"defender_id": null, "outcome": "mine", "eliminated": []}
	clash["mine"] = {"x": cell.x, "y": cell.y}
	if _consume("second_chance", side):
		clash["saved"] = clash.get("saved", []) + [piece_id]
	elif _escape(piece):
		clash["escaped"] = clash.get("escaped", []) + [piece_id]
	else:
		pieces.erase(piece_id)
		removed.append(piece.duplicate())
		clash["eliminated"].append(piece_id)
		clash.merge(_after_losses([piece]))
	return [clash, removed, {}]


## Whether the step that just happened ends the game at once. A Flag that reaches the back row next
## to an enemy is held back until the reply (settled in _end_turn).
func _victory(side: String, moved_id: String, removed: Array) -> void:
	for gone: Dictionary in removed:
		if gone["rank"] == "FLG":
			_finish(Ranks.opponent(gone["side"]), "flag_captured")
			return
	var flag: Dictionary = pieces.get(moved_id, {})
	if flag.is_empty() or flag["rank"] != "FLG" or flag["y"] != Ranks.goal_row(side):
		return
	if _enemy_adjacent(Vector2i(flag["x"], flag["y"]), side):
		_pending_flag = {"id": moved_id, "side": side}
	else:
		_finish(side, "flag_reached")


## The side's turn is over: a Flag still waiting on its back row after this reply wins, fog that
## lasted for this turn lifts, the opponent's turn starts. Returns whether fog lifted.
func _end_turn(side: String) -> bool:
	_march = {}
	if not _pending_flag.is_empty() and _pending_flag["side"] != side:
		var pending := _pending_flag
		_pending_flag = {}
		if pieces.has(pending["id"]):
			_finish(pending["side"], "flag_reached")
			return false
	_settle_clocks(side)
	for card: String in _fleeting[side]:
		if not used[side].has(card):
			loadouts[side].erase(card)
			_trojans[side].erase(card)
	_fleeting[side] = []
	var lifted := false
	if not _fog.is_empty() and _fog["side"] != side and _turns[side] >= int(_fog["until_turn"]):
		_fog = {}
		lifted = true
	turn = Ranks.opponent(side)
	if _stuck(turn):
		_finish(side, "no_moves")  # Offline shortcut: nothing could ever move again.
	else:
		_begin_turn(turn)
	return lifted


## True when `side` has no piece with anywhere to go, frozen or not.
func _stuck(side: String) -> bool:
	for p: Dictionary in pieces.values():
		if p["side"] != side:
			continue
		for to in Ranks.neighbors(Vector2i(p["x"], p["y"])):
			var other := piece_at(to)
			if other.is_empty() or other["side"] != side:
				return false
	return true


## Count the new turn, drop expired effects and mines, and set the clock: the base allotment
## adjusted by the clock effects (Time Extension, Squeeze, Thief, Bank...), halved by Blitz, doubled
## by Overclock and capped by Hurry Up, Sudden Death and Mirror Clock; a Quick Step turn shows no clock.
func _begin_turn(side: String) -> void:
	_turns[side] += 1
	var t: int = _turns[side]
	_effects = _effects.filter(func(e: Dictionary) -> bool:
		return e["side"] != side or not e.has("to_turn") or int(e["to_turn"]) >= t)
	_mines[side] = _mines[side].filter(func(m: Dictionary) -> bool: return int(m["until_turn"]) >= t)
	_start_of_turn(side)
	_turn_started = now()
	if turn_seconds <= 0 or is_over():
		turn_deadline = 0.0
		turn_paused = false
		turn_allotment = 0
		return
	var seconds := turn_seconds
	for type: String in CLOCK_EFFECTS:
		seconds += int(_effect(type, side, "", t).get("seconds", 0))
	if not _effect("blitz", side, "", t).is_empty():
		seconds = ceili(seconds / 2.0)
	if not _effect("overclock", side, "", t).is_empty():
		seconds *= 2
	for type: String in CAP_EFFECTS:
		var cap := _effect(type, side, "", t)
		if cap.has("seconds"):
			seconds = mini(seconds, int(cap["seconds"]))
	if seconds < turn_seconds:
		seconds = maxi(mini(turn_seconds, PowerupLibrary.MIN_TURN_SECONDS), seconds)
	turn_paused = not _effect("quick_step", side, "", t).is_empty()
	turn_allotment = seconds
	turn_deadline = now() + (QUICK_STEP_MAX if turn_paused else float(seconds))


## Sleeper Agents due at the start of this turn of `side` report their pieces' ranks.
func _wake_sleepers(side: String) -> void:
	for e: Dictionary in _effects.duplicate():
		if e["type"] != "sleeper_agent" or e["side"] != side or int(e["from_turn"]) > _turns[side]:
			continue
		_effects.erase(e)
		var piece: Dictionary = pieces.get(str(e["piece_id"]), {})
		if not piece.is_empty() and piece["side"] != side:
			_reveal(side, {"piece_id": piece["id"], "rank": _apparent_rank(piece), "source": "sleeper_agent"})


func _start_fog(side: String) -> void:
	if _fog.get("side", "") == side:
		return
	var enemy := Ranks.opponent(side)
	var lost := 0
	for gone: Dictionary in _eliminated:
		if gone["side"] == side:
			lost += 1
	var snapshot: Array = []
	for p: Dictionary in _side_pieces(side):
		snapshot.append(p.duplicate())
	_fog = {"side": side, "pieces": snapshot, "eliminated": lost, "until_turn": _turns[enemy] + 1}


func _drop_pending_flag(moved: Array) -> void:
	if not _pending_flag.is_empty() and moved.has(_pending_flag["id"]):
		_pending_flag = {}


func _finish(side: String, reason: String) -> void:
	if winner == "":
		winner = side
		end_reason = reason
		turn = ""
		turn_deadline = 0.0


func _enemy_adjacent(cell: Vector2i, side: String) -> bool:
	for n in Ranks.neighbors(cell):
		var p := piece_at(n)
		if not p.is_empty() and p["side"] != side:
			return true
	return false


func _mine_index(owner: String, cell: Vector2i) -> int:
	for i in _mines[owner].size():
		var m: Dictionary = _mines[owner][i]
		if m["x"] == cell.x and m["y"] == cell.y:
			return i
	return -1


func _own_piece(side: String, target: Dictionary) -> Dictionary:
	var piece: Dictionary = pieces.get(str(target.get("piece_id", "")), {})
	return piece if not piece.is_empty() and piece["side"] == side else {}


## The enemy piece a powerup targets, or {} when it isn't one (or Camouflage hides it, or a Firewall
## keeps `side`'s cards off the enemy's pieces).
func _enemy_piece(side: String, target: Dictionary) -> Dictionary:
	var piece: Dictionary = pieces.get(str(target.get("piece_id", "")), {})
	if piece.is_empty() or piece["side"] == side or not _effect("camouflage", piece["side"], piece["id"]).is_empty() \
			or not _effect("firewall", side, "", _turns[side]).is_empty():
		return {}
	return piece


## Why _enemy_piece() refused `piece_id`.
func _enemy_error(side: String, piece_id: Variant) -> String:
	var piece: Dictionary = pieces.get(str(piece_id), {})
	if not piece.is_empty() and piece["side"] != side and _effect("camouflage", piece["side"], piece["id"]).is_empty() \
			and not _effect("firewall", side, "", _turns[side]).is_empty():
		return "Firewall: your cards can't target their pieces this turn."
	if not piece.is_empty() and piece["side"] != side:
		return "That piece is camouflaged."
	return "Pick one of the enemy's pieces."


func _cell(target: Dictionary) -> Vector2i:
	var x: Variant = target.get("x")
	var y: Variant = target.get("y")
	if not (x is int or x is float) or not (y is int or y is float):
		return Vector2i(-1, -1)
	var cell := Vector2i(int(x), int(y))
	return cell if Ranks.in_bounds(cell) else Vector2i(-1, -1)


static func _iso(unix: float) -> String:
	var whole := floori(unix)
	return "%s.%03dZ" % [Time.get_datetime_string_from_unix_time(whole), int((unix - whole) * 1000.0)]
