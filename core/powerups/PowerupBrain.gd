class_name PowerupBrain
extends RefCounted
## How the practice AI plays its 5 powerups: a few rules of thumb, at most one per turn, decided
## before it moves. It only looks at what its side may know (observation, its own rules view and
## its rank beliefs). Rookie keeps it simple: intel only, and only now and then.

## Powerups the AI can make use of. Clock ones that only help the clock are pointless for a bot
## that answers in a second, the multi-step board tricks (swap, teleport, double march, haste, flank,
## leapfrog, formation, tornado, shell game) are left to humans, and so is intel the AI's beliefs
## can't use (sonar, radar, spy alarm, codes, heat map, census, flag sense).
const POOL := ["spy_card", "intel_leak", "recon_drone", "fortify", "scout_report", "smoke_screen", "jammer",
	"freeze", "decoy", "chaos_order", "flag_hunter", "second_chance", "sabotage", "mine_field", "rally_cry",
	"reinforcement", "shuffle", "time_squeeze", "time_steal", "interrogation", "retreat", "roadblock",
	"quicksand", "counterspell", "trench", "ceasefire", "counter_intel", "promotion", "recall",
	"hurry_up", "eagle_eye", "wiretap", "wargame", "satellite_scan", "lie_detector", "spy_catcher", "debrief",
	"charge", "wildcard", "coin_flip", "morale_boost", "earthquake", "rewind", "booby_trap", "overwatch",
	"barbed_wire", "flood", "tripwire", "mine_cluster", "mutiny", "radio_silence", "decoy_flag", "camouflage",
	"bunker", "field_medic", "commission", "supply_drop", "second_wind", "hunch", "sleeper_agent", "spy_network",
	"underdog", "static", "last_stand", "rapid_fire", "copycat", "gambit", "card_swap", "spring_trap", "red_tape",
	"bluff", "blizzard", "vengeance", "pickpocket", "generals_presence", "shield_wall", "hold_the_line", "high_ground",
	"cleanse", "mulligan", "rally_the_fallen", "dispel", "demolition", "minesweeper", "sudden_death", "mirror_clock", "tariff",
	"gauge", "informant", "searchlight", "sentry_report", "lantern", "call_the_bluff", "double_agent", "showdown",
	"quick_draw", "party_popper", "lucky_coin", "lucky_wheel", "second_front", "human_wave", "drill_sergeant", "bounty",
	"padlock", "embargo", "purge", "keep_out_sign", "demotion", "last_gasp", "war_bonds", "late_bloomer", "lockbox",
	"insurance", "care_package", "lend_lease", "salvage", "mine_boots", "firewall", "valor", "chain_of_command",
	"prisoner_exchange", "deep_cover", "royal_guard",
	"pressure_cooker", "tracer", "spotter", "pincer", "double_or_nothing", "resistance", "sapper", "sharpshooter",
	"supply_cache", "spoils_of_war", "borrow", "card_duel", "ante", "barrage", "no_retreat", "pitfall", "fatigue",
	"dead_mans_switch", "lullaby", "intercept", "trojan_horse", "arson", "bait", "wildfire", "double_cross", "toll_booth",
	"reshuffle", "backfire", "mimicry", "adrenaline", "battle_plan", "deflector", "investment", "body_double",
	"escape_tunnel", "reserve"]
## What a Rookie may be dealt: the simple common cards.
const ROOKIE_POOL := ["time_extension", "time_squeeze", "spy_card", "insight", "intel_leak", "sonar_ping",
	"spy_alarm", "jammer", "roadblock", "retreat", "census", "heat_map", "coin_flip", "barbed_wire",
	"tripwire", "camouflage", "hunch", "sleeper_agent", "red_tape", "spring_trap", "mulligan", "dispel", "gauge",
	"sentry_report", "party_popper", "lucky_coin", "keep_out_sign", "care_package", "embargo"]

const HIGH_RANKS := ["G5", "G4", "G3", "G2", "G1", "COL", "SPY"]
const ROOKIE_CHANCE := 0.2  ## Rookie only reaches for a powerup on about one turn in five.


## The practice AI's hand of 5: Rookie is dealt simple common cards, the Officer and General draw
## from the pool above.
static func pick_loadout(rookie := false) -> Array[String]:
	var pool := (ROOKIE_POOL if rookie else POOL).duplicate()
	pool.shuffle()
	var picked: Array[String] = []
	for id: String in pool.slice(0, PowerupLibrary.MAX_SLOTS):
		picked.append(id)
	return picked


## {id, target} to use this turn, or {} to just move.
static func choose(arbiter: LocalArbiter, side: String, ai: SalpakanAI) -> Dictionary:
	var available: Array = arbiter.loadouts[side].filter(func(id: String) -> bool: return arbiter.can_use_powerup(side, id))
	if available.is_empty():
		return {}
	if ai != null and ai.difficulty == SalpakanAI.Difficulty.EASY and randf() > ROOKIE_CHANCE:
		return {}
	available.shuffle()
	var seen := arbiter.observation(side)
	var mine: Array = seen["mine"]
	var enemy: Array = seen["enemy"]
	var flag := {}
	for p: Dictionary in mine:
		if p["rank"] == "FLG":
			flag = p
	var turn := arbiter.move_number
	for id: String in available:
		var plan := _plan(id, arbiter, side, ai, mine, enemy, flag, turn)
		if not plan.is_empty():
			return plan
	return {}


static func _plan(id: String, arbiter: LocalArbiter, side: String, ai: SalpakanAI, mine: Array, enemy: Array,
		flag: Dictionary, turn: int) -> Dictionary:
	match id:
		"decoy":
			if not flag.is_empty():
				return {"id": id, "target": {"piece_id": flag["id"]}}
		"second_chance", "rally_cry":
			if turn >= 4 and randf() < 0.35:
				return {"id": id}
		"time_squeeze":
			if turn >= 2 and randf() < 0.3:
				return {"id": id}
		"jammer":
			if turn >= 6 and randf() < 0.15:
				return {"id": id}
		"spy_card", "intel_leak":
			if turn >= 6 and randf() < 0.3:
				return {"id": id}
		"scout_report":
			if turn >= 8 and randf() < 0.3:
				return {"id": id}
		"flag_hunter":
			if turn >= 12 and randf() < 0.3:
				return {"id": id}
		"smoke_screen", "chaos_order":
			if turn >= 8 and randf() < 0.2:
				return {"id": id}
		"sabotage":
			if turn >= 4 and randf() < 0.25:
				return {"id": id}
		"shuffle":
			if turn >= 10 and randf() < 0.2:
				return {"id": id}
		"recon_drone":
			# Probe an unmoved piece on their back row that could still be the flag.
			if turn >= 10 and randf() < 0.4:
				var back := LocalArbiter.back_row(Ranks.opponent(side))
				var suspects := enemy.filter(func(e: Dictionary) -> bool:
					return e["y"] == back and not ai.has_moved(e["id"]) and ai.enemy_mask(e["id"]) & SalpakanAI.FLAG_BIT)
				if not suspects.is_empty():
					return {"id": id, "target": {"piece_id": suspects.pick_random()["id"]}}
		"fortify":
			# Shield a valuable piece (or the flag) that an enemy is touching.
			for p: Dictionary in mine:
				if (p["rank"] in HIGH_RANKS or p["rank"] == "FLG") and _touching(p, enemy):
					return {"id": id, "target": {"piece_id": p["id"]}}
		"freeze":
			# Ice the enemy piece closest to our flag once it gets near.
			if not flag.is_empty():
				for e: Dictionary in enemy:
					if absi(e["x"] - flag["x"]) + absi(e["y"] - flag["y"]) <= 2:
						return {"id": id, "target": {"piece_id": e["id"]}}
		"mine_field":
			# Bury a mine on an empty square next to our flag.
			if turn >= 4 and not flag.is_empty() and randf() < 0.4:
				for cell in Ranks.neighbors(Vector2i(flag["x"], flag["y"])):
					if LocalArbiter.is_own_half(side, cell) and arbiter.piece_at(cell).is_empty() and not arbiter.has_trap(side, cell) \
							and not arbiter.is_blocked(cell):
						return {"id": id, "target": {"x": cell.x, "y": cell.y}}
		"time_steal":
			if turn >= 2 and randf() < 0.3:
				return {"id": id}
		"counterspell":
			if turn >= 3 and randf() < 0.3:
				return {"id": id}
		"interrogation":
			# Question an unidentified enemy piece standing next to one of ours.
			for e: Dictionary in enemy:
				if _touching(e, mine) and _bits(ai.enemy_mask(e["id"])) > 1:
					return {"id": id, "target": {"piece_id": e["id"]}}
		"trench":
			for p: Dictionary in mine:
				if (p["rank"] in HIGH_RANKS or p["rank"] == "FLG") and _touching(p, enemy):
					return {"id": id, "target": {"piece_id": p["id"]}}
		"retreat":
			# Pull a valuable piece back out of reach.
			for p: Dictionary in mine:
				if p["rank"] in HIGH_RANKS and _touching(p, enemy) and randf() < 0.5:
					return {"id": id, "target": {"piece_id": p["id"]}}
		"ceasefire":
			if not flag.is_empty() and _touching(flag, enemy):
				return {"id": id}
			for p: Dictionary in mine:
				if p["rank"] in ["G5", "G4", "SPY"] and _touching(p, enemy) and randf() < 0.5:
					return {"id": id}
		"roadblock", "quicksand":
			# Bar (or bog down) an empty square next to our flag.
			if turn >= 4 and not flag.is_empty() and randf() < 0.4:
				for cell in Ranks.neighbors(Vector2i(flag["x"], flag["y"])):
					var own_half := LocalArbiter.is_own_half(side, cell) and not arbiter.has_trap(side, cell)
					if arbiter.piece_at(cell).is_empty() and not arbiter.is_blocked(cell) and (id == "roadblock" or own_half):
						return {"id": id, "target": {"x": cell.x, "y": cell.y}}
		"counter_intel":
			var known: Array = arbiter.rules_view(Ranks.opponent(side))["revealed"]
			if known.size() >= 2:
				return {"id": id}
		"promotion":
			if turn >= 6 and randf() < 0.3:
				var privates := mine.filter(func(p: Dictionary) -> bool: return p["rank"] == "PVT")
				if not privates.is_empty():
					return {"id": id, "target": {"piece_id": privates.pick_random()["id"]}}
		"recall":
			if randf() < 0.4:
				for card: String in arbiter.used[side]:
					if card in ["fortify", "freeze", "spy_card", "second_chance", "mine_field", "chaos_order"]:
						return {"id": id}
		"reinforcement":
			if randf() < 0.3:
				var row := LocalArbiter.back_row(side)
				for x in Ranks.COLS:
					if arbiter.piece_at(Vector2i(x, row)).is_empty():
						var plan := {"id": id, "target": {"x": x, "y": row}}
						return plan if _fallen_private(arbiter, side) else {}
		"hurry_up":
			if turn >= 4 and randf() < 0.25:
				return {"id": id}
		"census", "heat_map", "coin_flip", "wildcard", "radio_silence", "supply_drop":
			# Rookie flavour and gambles: now and then.
			if turn >= 4 and randf() < 0.2:
				return {"id": id}
		"eagle_eye", "wiretap", "spy_catcher":
			if turn >= 6 and randf() < 0.3:
				return {"id": id}
		"debrief":
			# Name the piece that just beat one of ours.
			if arbiter.clash_log.any(func(c: Dictionary) -> bool:
					return (c["outcome"] == "attacker" and c["defender"]["side"] == side) or (c["outcome"] == "defender" and c["attacker"]["side"] == side)) \
					and randf() < 0.5:
				return {"id": id}
		"wargame":
			# Before a fight: would our piece beat the unknown enemy it is touching?
			for e: Dictionary in enemy:
				for p: Dictionary in mine:
					if p["rank"] != "FLG" and _touching(p, [e]) and _bits(ai.enemy_mask(e["id"])) > 2 and randf() < 0.5:
						return {"id": id, "target": {"piece_ids": [p["id"], e["id"]]}}
		"satellite_scan":
			# Scan the crowd around the enemy's back rows.
			if turn >= 8 and randf() < 0.3:
				var row := 1 if side == Ranks.BLACK else Ranks.ROWS - 2
				return {"id": id, "target": {"x": randi_range(1, Ranks.COLS - 2), "y": row}}
		"lie_detector":
			# Check a piece our intel calls a big shot.
			for entry: Dictionary in arbiter.rules_view(side)["revealed"]:
				if str(entry.get("rank", "")) in HIGH_RANKS + ["FLG"] and randf() < 0.5:
					return {"id": id, "target": {"piece_id": entry["piece_id"]}}
		"charge":
			# Send a Private ahead to scout.
			if turn >= 6 and randf() < 0.25:
				for p: Dictionary in mine:
					if p["rank"] == "PVT" and arbiter.piece_at(Vector2i(p["x"], p["y"] + (1 if side == Ranks.WHITE else -1))).is_empty():
						return {"id": id, "target": {"piece_id": p["id"]}}
		"morale_boost":
			# About to attack a piece that might match ours.
			if turn >= 6 and randf() < 0.3:
				for p: Dictionary in mine:
					if p["rank"] in HIGH_RANKS and _touching(p, enemy):
						return {"id": id}
		"earthquake":
			# Free our own frozen pieces (or clear the enemy's barricades).
			if not arbiter.observation(side)["frozen"].is_empty() or not arbiter.blocked_cells().is_empty() and randf() < 0.3:
				return {"id": id}
		"rewind":
			# Undo an enemy step toward our flag.
			if not flag.is_empty() and not arbiter.last_move().is_empty() and arbiter.last_move()["side"] != side:
				var to: Dictionary = arbiter.last_move()["to"]
				if absi(int(to["x"]) - flag["x"]) + absi(int(to["y"]) - flag["y"]) <= 2:
					return {"id": id}
		"booby_trap", "bunker":
			for p: Dictionary in mine:
				if (p["rank"] in HIGH_RANKS or p["rank"] == "FLG") and _touching(p, enemy):
					return {"id": id, "target": {"piece_id": p["id"]}}
		"overwatch", "camouflage":
			# Watch over (or hide) the flag.
			if not flag.is_empty() and turn >= 4 and randf() < 0.4:
				return {"id": id, "target": {"piece_id": flag["id"]}}
		"decoy_flag":
			# Dress up a back-row piece as the flag.
			if turn >= 2 and randf() < 0.4:
				var row := LocalArbiter.back_row(side)
				var stand_ins := mine.filter(func(p: Dictionary) -> bool: return p["y"] == row and p["rank"] != "FLG")
				if not stand_ins.is_empty():
					return {"id": id, "target": {"piece_id": stand_ins.pick_random()["id"]}}
		"barbed_wire", "tripwire", "mine_cluster", "spring_trap":
			# Wire, rig or mine the approach to our flag.
			if turn >= 4 and not flag.is_empty() and randf() < 0.4:
				for cell in Ranks.neighbors(Vector2i(flag["x"], flag["y"])):
					var trap_ok := id == "barbed_wire" or (LocalArbiter.is_own_half(side, cell) and not arbiter.has_trap(side, cell))
					if arbiter.piece_at(cell).is_empty() and not arbiter.is_blocked(cell) and trap_ok:
						return {"id": id, "target": {"x": cell.x, "y": cell.y}}
		"flood":
			# Flood the flag's column when an enemy closes in on it.
			if not flag.is_empty():
				for e: Dictionary in enemy:
					if absi(e["x"] - flag["x"]) + absi(e["y"] - flag["y"]) <= 2:
						return {"id": id, "target": {"x": flag["x"], "y": flag["y"]}}
		"mutiny":
			# Try an enemy that could well be a Private.
			if turn >= 6 and randf() < 0.3:
				var private_bit := 1 << SalpakanAI._rank_index("PVT")
				for e: Dictionary in enemy:
					if ai.enemy_mask(e["id"]) & private_bit and _bits(ai.enemy_mask(e["id"])) <= 6:
						return {"id": id, "target": {"piece_id": e["id"]}}
		"field_medic":
			if randf() < 0.4 and _fallen_any(arbiter, side):
				var row := LocalArbiter.back_row(side)
				for x in Ranks.COLS:
					if arbiter.piece_at(Vector2i(x, row)).is_empty() and not arbiter.is_blocked(Vector2i(x, row)):
						return {"id": id, "target": {"x": x, "y": row}}
		"commission":
			if turn >= 4 and randf() < 0.3:
				var officers := mine.filter(func(p: Dictionary) -> bool: return PowerupLibrary.COMMISSION.has(p["rank"]))
				if not officers.is_empty():
					return {"id": id, "target": {"piece_id": officers.pick_random()["id"]}}
		"second_wind", "underdog", "last_stand", "rally_the_fallen":
			# Comebacks: only when they're allowed (behind on pieces).
			var behind := enemy.size() - mine.size()
			var need := 1 if id in ["second_wind", "last_stand"] else 3
			var touching := mine.any(func(p: Dictionary) -> bool: return _touching(p, enemy))
			if behind >= need and (id != "last_stand" or touching) and (id != "rally_the_fallen" or _fallen_private(arbiter, side)) and randf() < 0.5:
				return {"id": id}
		"hunch", "sleeper_agent":
			# Ask about the most dangerous-looking unknown piece near our flag (or anywhere).
			if turn >= 4 and randf() < 0.35:
				var suspects := enemy.filter(func(e: Dictionary) -> bool: return _bits(ai.enemy_mask(e["id"])) > 3)
				if not suspects.is_empty():
					if not flag.is_empty():
						suspects.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
							return absi(x["x"] - flag["x"]) + absi(x["y"] - flag["y"]) < absi(y["x"] - flag["x"]) + absi(y["y"] - flag["y"]))
					return {"id": id, "target": {"piece_id": suspects[0]["id"]}}
		"spy_network":
			for p: Dictionary in mine:
				if p["rank"] == "SPY" and _touching(p, enemy):
					return {"id": id}
		"static", "vengeance", "red_tape", "rapid_fire", "copycat", "bluff", "card_swap", "pickpocket":
			if turn >= 4 and randf() < 0.2:
				return {"id": id}
		"mulligan":
			# Redraw cards it can't make use of (handed over by Card Swap, Pickpocket...).
			var dead: Array = arbiter.loadouts[side].filter(func(card: String) -> bool:
				return card != id and not arbiter.used[side].has(card) and not POOL.has(card))
			if not dead.is_empty() or (turn >= 8 and randf() < 0.1):
				return {"id": id}
		"dispel":
			# They showed a Counterspell: clear it before playing something that matters.
			if arbiter.shown_used(Ranks.opponent(side)).has("counterspell") and randf() < 0.5:
				return {"id": id}
		"demolition":
			# Blow up the opponent's barrier or bunker right in front of our pieces.
			for e: Dictionary in arbiter.rules_view(side)["effects"]["opponent"]:
				var spots: Array = []
				match str(e.get("type")):
					"roadblock", "barbed_wire":
						spots = [Vector2i(int(e["x"]), int(e["y"]))]
					"flood":
						spots = range(Ranks.ROWS).map(func(y: int) -> Vector2i: return Vector2i(int(e["x"]), y))
					"bunker":
						var shelter: Dictionary = arbiter.pieces.get(str(e.get("piece_id")), {})
						spots = [] if shelter.is_empty() else [Vector2i(shelter["x"], shelter["y"])]
				for spot: Vector2i in spots:
					if mine.any(func(p: Dictionary) -> bool: return absi(p["x"] - spot.x) + absi(p["y"] - spot.y) == 1):
						return {"id": id, "target": {"x": spot.x, "y": spot.y}}
		"minesweeper":
			# Sweep ahead of our most advanced piece once it nears their half.
			if turn >= 6 and randf() < 0.35:
				var forward := 1 if side == Ranks.WHITE else -1
				var lead := {}
				for p: Dictionary in mine:
					if p["rank"] != "FLG" and (lead.is_empty() or p["y"] * forward > lead["y"] * forward):
						lead = p
				var ahead: int = lead.get("y", -9) + forward * 2
				if not lead.is_empty() and Ranks.in_bounds(Vector2i(lead["x"], ahead)) and not LocalArbiter.is_own_half(side, Vector2i(lead["x"], ahead)):
					return {"id": id, "target": {"x": lead["x"], "y": ahead}}
		"gambit":
			# Trade a Private for two enemy ranks.
			for p: Dictionary in mine:
				if p["rank"] == "PVT" and enemy.filter(func(e: Dictionary) -> bool: return _touching(e, [p])).size() >= 2:
					return {"id": id, "target": {"piece_id": p["id"]}}
		"blizzard":
			# Freeze the crowd closing in on our flag.
			if not flag.is_empty():
				for e: Dictionary in enemy:
					if absi(e["x"] - flag["x"]) + absi(e["y"] - flag["y"]) <= 2:
						return {"id": id, "target": {"x": e["x"], "y": e["y"]}}
		"generals_presence":
			for p: Dictionary in mine:
				if p["rank"] == "G5" and _touching(p, enemy):
					return {"id": id}
		"shield_wall":
			for p: Dictionary in mine:
				if p["rank"] in HIGH_RANKS and _touching(p, enemy):
					return {"id": id, "target": {"piece_id": p["id"]}}
		"hold_the_line":
			# An enemy is one step from our back row.
			var home := LocalArbiter.back_row(side)
			if enemy.any(func(e: Dictionary) -> bool: return absi(e["y"] - home) == 1):
				return {"id": id}
		"high_ground":
			# Claim the square in front of the flag.
			if turn >= 4 and not flag.is_empty() and randf() < 0.3:
				for cell in Ranks.neighbors(Vector2i(flag["x"], flag["y"])):
					if arbiter.piece_at(cell).is_empty() and not arbiter.is_blocked(cell):
						return {"id": id, "target": {"x": cell.x, "y": cell.y}}
		"cleanse":
			# Thaw our pieces or shake off the opponent's clock cuts and silences.
			var on_us: Array = arbiter.rules_view(side)["effects"]["opponent"].filter(func(e: Dictionary) -> bool:
				return str(e.get("side")) == side and str(e.get("type")) in LocalArbiter.CLEANSABLE)
			if not arbiter.observation(side)["frozen"].is_empty() or on_us.size() >= 2:
				return {"id": id}
		"sudden_death", "showdown":
			# The endgame: short turns suit a quick bot, and a last look at their army.
			if mine.size() <= PowerupLibrary.SUDDEN_DEATH_PIECES and enemy.size() <= PowerupLibrary.SUDDEN_DEATH_PIECES and randf() < 0.5:
				return {"id": id}
		"mirror_clock", "tariff", "embargo", "lockbox", "firewall", "insurance", "quick_draw", "lucky_wheel", "care_package":
			if turn >= 4 and randf() < 0.15:
				return {"id": id}
		"lucky_coin", "valor":
			if turn >= 4 and randf() < 0.25:
				return {"id": id}
		"informant", "double_agent", "party_popper":
			if turn >= 6 and randf() < 0.3 and arbiter.rules_view(side)["revealed"].size() < enemy.size():
				return {"id": id}
		"gauge", "bounty":
			# Measure (or put a price on) an unknown enemy piece touching ours.
			for e: Dictionary in enemy:
				if _touching(e, mine) and _bits(ai.enemy_mask(e["id"])) > 2 and randf() < 0.5:
					return {"id": id, "target": {"piece_id": e["id"]}}
		"searchlight":
			# Light up the column of an intruder on our half.
			for e: Dictionary in enemy:
				if LocalArbiter.is_own_half(side, Vector2i(e["x"], e["y"])) and randf() < 0.6:
					return {"id": id, "target": {"x": e["x"], "y": e["y"]}}
		"sentry_report":
			if not flag.is_empty() and enemy.any(func(e: Dictionary) -> bool: return absi(e["x"] - flag["x"]) + absi(e["y"] - flag["y"]) <= 3):
				return {"id": id}
		"lantern":
			for p: Dictionary in mine:
				if p["rank"] in ["1LT", "2LT"] and enemy.any(func(e: Dictionary) -> bool: return absi(e["x"] - p["x"]) + absi(e["y"] - p["y"]) <= PowerupLibrary.LANTERN_RANGE):
					return {"id": id}
		"call_the_bluff":
			if not arbiter.shown_used(Ranks.opponent(side)).is_empty() and randf() < 0.3:
				return {"id": id}
		"salvage":
			if arbiter.shown_used(Ranks.opponent(side)).any(func(card: String) -> bool: return not arbiter.loadouts[side].has(card)) and randf() < 0.4:
				return {"id": id}
		"padlock":
			if turn >= 4 and arbiter.shown_used(Ranks.opponent(side)).size() < arbiter.loadouts[Ranks.opponent(side)].size() and randf() < 0.25:
				return {"id": id}
		"lend_lease":
			var spare: Array = arbiter.loadouts[side].filter(func(card: String) -> bool:
				return card != id and not arbiter.used[side].has(card) and not arbiter.loadouts[Ranks.opponent(side)].has(card))
			if not spare.is_empty() and turn >= 4 and randf() < 0.15:
				return {"id": id}
		"war_bonds":
			if int(arbiter.rules_view(side)["powerups"]["turn_number"]) >= PowerupLibrary.WAR_BONDS_TURN:
				return {"id": id}
		"late_bloomer":
			if arbiter.played_count(Ranks.opponent(side)) > arbiter.played_count(side):
				return {"id": id}
		"second_front":
			# Far behind: drop a strong piece behind their lines.
			if enemy.size() - mine.size() >= PowerupLibrary.SECOND_FRONT_MARGIN and randf() < 0.5:
				var frozen: Array = arbiter.observation(side)["frozen"]
				var raiders := mine.filter(func(p: Dictionary) -> bool: return p["rank"] != "FLG" and not frozen.has(p["id"]))
				raiders.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(Ranks.INFO[a["rank"]]["power"]) > int(Ranks.INFO[b["rank"]]["power"]))
				var drops: Array = []
				for y in Ranks.ROWS:
					for x in Ranks.COLS:
						var cell := Vector2i(x, y)
						if LocalArbiter.is_own_half(Ranks.opponent(side), cell) and y != Ranks.goal_row(side) and arbiter.piece_at(cell).is_empty() \
								and not arbiter.is_blocked(cell):
							drops.append(cell)
				if not raiders.is_empty() and not drops.is_empty():
					var drop: Vector2i = drops.pick_random()
					return {"id": id, "target": {"piece_id": raiders[0]["id"], "x": drop.x, "y": drop.y}}
		"human_wave":
			# A wall of Privates, when at least two can step up.
			var step := 1 if side == Ranks.WHITE else -1
			var ready := mine.filter(func(p: Dictionary) -> bool:
				var ahead := Vector2i(p["x"], p["y"] + step)
				return p["rank"] == "PVT" and Ranks.in_bounds(ahead) and arbiter.piece_at(ahead).is_empty() and not arbiter.is_blocked(ahead))
			if ready.size() >= 2 and turn >= 4 and randf() < 0.2:
				return {"id": id}
		"drill_sergeant":
			for p: Dictionary in mine:
				if p["rank"] == "SGT" and _touching(p, enemy):
					return {"id": id}
		"purge":
			var boosts: Array = arbiter.rules_view(side)["effects"]["opponent"].filter(func(e: Dictionary) -> bool:
				return str(e.get("type")) in PowerupLibrary.PURGEABLE and int(e.get("seconds", 1)) > 0)
			if not boosts.is_empty():
				return {"id": id}
		"keep_out_sign":
			# A sign by the flag: maybe a trap, maybe not.
			if turn >= 2 and not flag.is_empty() and randf() < 0.4:
				var signs: Array = arbiter.rules_view(side)["effects"]["mine"].filter(func(e: Dictionary) -> bool: return e.get("type") == "keep_out") \
					.map(func(e: Dictionary) -> Vector2i: return Vector2i(int(e["x"]), int(e["y"])))
				for cell in Ranks.neighbors(Vector2i(flag["x"], flag["y"])):
					if LocalArbiter.is_own_half(side, cell) and arbiter.piece_at(cell).is_empty() and not arbiter.is_blocked(cell) and not signs.has(cell):
						return {"id": id, "target": {"x": cell.x, "y": cell.y}}
		"demotion":
			# Knock down a big piece we've identified (a Spy would shrug it off).
			for entry: Dictionary in arbiter.rules_view(side)["revealed"]:
				if str(entry.get("rank", "")) in ["G5", "G4", "G3", "G2", "G1", "COL"] and arbiter.pieces.has(str(entry["piece_id"])):
					return {"id": id, "target": {"piece_id": entry["piece_id"]}}
		"last_gasp":
			if mine.size() <= PowerupLibrary.LAST_GASP_PIECES and mine.any(func(p: Dictionary) -> bool: return _touching(p, enemy)):
				return {"id": id}
		"mine_boots":
			# Boots for our piece walking into their half.
			if turn >= 6 and randf() < 0.3:
				for p: Dictionary in mine:
					if p["rank"] != "FLG" and not LocalArbiter.is_own_half(side, Vector2i(p["x"], p["y"])):
						return {"id": id, "target": {"piece_id": p["id"]}}
		"chain_of_command":
			if turn >= 4 and mine.any(func(p: Dictionary) -> bool: return p["rank"] == "G5") and mine.any(func(p: Dictionary) -> bool: return p["rank"] == "G4") \
					and randf() < 0.3:
				return {"id": id}
		"prisoner_exchange":
			# Worth it when our latest loss outranks theirs.
			var ours: Array = arbiter.fallen(side).filter(func(p: Dictionary) -> bool: return p["rank"] != "FLG")
			var theirs: Array = arbiter.fallen(Ranks.opponent(side)).filter(func(p: Dictionary) -> bool: return p["rank"] != "FLG")
			if not ours.is_empty() and not theirs.is_empty() and _back_room(arbiter, side) and _back_room(arbiter, Ranks.opponent(side)) \
					and int(Ranks.INFO[ours[-1]["rank"]]["power"]) >= int(Ranks.INFO[theirs[-1]["rank"]]["power"]):
				return {"id": id}
		"deep_cover":
			if turn >= 4 and mine.any(func(p: Dictionary) -> bool: return p["rank"] == "SPY") and randf() < 0.25:
				return {"id": id}
		"royal_guard":
			for p: Dictionary in mine:
				if p["rank"] == "G5" and _touching(p, enemy):
					return {"id": id}
		"pressure_cooker":
			if enemy.size() > mine.size() and randf() < 0.5:
				return {"id": id}
		"resistance":
			if enemy.size() - mine.size() >= PowerupLibrary.RESISTANCE_MARGIN and mine.any(func(p: Dictionary) -> bool: return p["rank"] == "PVT"):
				return {"id": id}
		"tracer", "fatigue":
			# Tag (or wear down) an unknown enemy piece touching ours: it is about to fight.
			for e: Dictionary in enemy:
				if _touching(e, mine) and _bits(ai.enemy_mask(e["id"])) > 2 and randf() < 0.5:
					return {"id": id, "target": {"piece_id": e["id"]}}
		"lullaby":
			# Put to sleep an enemy piece closing in on our flag.
			if not flag.is_empty():
				for e: Dictionary in enemy:
					if absi(e["x"] - flag["x"]) + absi(e["y"] - flag["y"]) <= 3:
						return {"id": id, "target": {"piece_id": e["id"]}}
		"spotter", "bait", "escape_tunnel", "adrenaline":
			# Our piece in the thick of it: a lookout, a bait, a tunnel or a boost for it.
			for p: Dictionary in mine:
				var fits: bool = p["rank"] != "FLG" and (id != "adrenaline" or p["rank"] != "SPY") and (id != "bait" or p["rank"] in ["PVT", "SGT"]) \
					and (id != "escape_tunnel" or p["rank"] in HIGH_RANKS)
				if fits and _touching(p, enemy) and randf() < 0.5:
					return {"id": id, "target": {"piece_id": p["id"]}}
		"battle_plan":
			for p: Dictionary in mine:
				if p["rank"] == "MAJ" and _touching(p, enemy):
					return {"id": id}
		"body_double":
			if not flag.is_empty() and _touching(flag, enemy):
				return {"id": id}
		"pincer":
			# An enemy piece caught between two of ours, left and right or front and back.
			var ours := {}
			for p: Dictionary in mine:
				ours[Vector2i(p["x"], p["y"])] = true
			for e: Dictionary in enemy:
				var at := Vector2i(e["x"], e["y"])
				if (ours.has(at + Vector2i.LEFT) and ours.has(at + Vector2i.RIGHT)) or (ours.has(at + Vector2i.UP) and ours.has(at + Vector2i.DOWN)):
					return {"id": id}
		"sapper":
			# Trade a Private for a piece that could be big (or their flag).
			for p: Dictionary in mine:
				if p["rank"] != "PVT":
					continue
				for e: Dictionary in enemy:
					var mask := ai.enemy_mask(e["id"])
					if absi(e["x"] - p["x"]) + absi(e["y"] - p["y"]) == 1 and (mask & SalpakanAI.FLAG_BIT != 0 or _bits(mask) <= 6) and randf() < 0.5:
						return {"id": id, "target": {"piece_ids": [p["id"], e["id"]]}}
		"sharpshooter":
			# A clear shot at a piece that may well be a Private.
			for p: Dictionary in mine:
				for e: Dictionary in enemy:
					if _clear_line(arbiter, Vector2i(p["x"], p["y"]), Vector2i(e["x"], e["y"]), PowerupLibrary.SHARPSHOOTER_RANGE) and randf() < 0.4:
						return {"id": id, "target": {"piece_ids": [p["id"], e["id"]]}}
		"supply_cache":
			# A cache in the middle rows, on the side our pieces will reach first.
			if turn >= 2 and randf() < 0.4:
				var spots: Array = []
				for y in Ranks.ROWS:
					for x in Ranks.COLS:
						var cell := Vector2i(x, y)
						if LocalArbiter.is_middle_row(y) and arbiter.piece_at(cell).is_empty() and not arbiter.is_blocked(cell) \
								and mine.any(func(p: Dictionary) -> bool: return absi(p["x"] - x) + absi(p["y"] - y) <= 2):
							spots.append(cell)
				if not spots.is_empty():
					var spot: Vector2i = spots.pick_random()
					return {"id": id, "target": {"x": spot.x, "y": spot.y}}
		"barrage":
			# Shell an area with at least two of theirs and none of ours.
			for e: Dictionary in enemy:
				var c := Vector2i(e["x"], e["y"])
				var near := func(p: Dictionary) -> bool: return absi(p["x"] - c.x) <= 1 and absi(p["y"] - c.y) <= 1
				if enemy.filter(near).size() >= 2 and not mine.any(near) and randf() < 0.5:
					return {"id": id, "target": {"x": c.x, "y": c.y}}
		"wildfire":
			# A fire in the path of an intruder on our half.
			for e: Dictionary in enemy:
				if LocalArbiter.is_own_half(side, Vector2i(e["x"], e["y"])):
					for cell in Ranks.neighbors(Vector2i(e["x"], e["y"])):
						if arbiter.piece_at(cell).is_empty() and not arbiter.is_blocked(cell) and randf() < 0.5:
							return {"id": id, "target": {"x": cell.x, "y": cell.y}}
		"no_retreat":
			if enemy.any(func(e: Dictionary) -> bool: return LocalArbiter.is_own_half(side, Vector2i(e["x"], e["y"]))) and randf() < 0.4:
				return {"id": id}
		"pitfall":
			# A pit on an empty square next to our flag.
			if turn >= 4 and not flag.is_empty() and randf() < 0.4:
				for cell in Ranks.neighbors(Vector2i(flag["x"], flag["y"])):
					if LocalArbiter.is_own_half(side, cell) and arbiter.piece_at(cell).is_empty() and not arbiter.has_trap(side, cell) \
							and not arbiter.is_blocked(cell):
						return {"id": id, "target": {"x": cell.x, "y": cell.y}}
		"double_or_nothing", "spoils_of_war":
			if mine.any(func(p: Dictionary) -> bool: return p["rank"] in HIGH_RANKS and _touching(p, enemy)) and randf() < 0.5:
				return {"id": id}
		"dead_mans_switch", "double_cross", "deflector", "intercept", "backfire", "mimicry", "toll_booth", "investment", "reserve", "trojan_horse":
			if turn >= 4 and randf() < 0.2:
				return {"id": id}
		"arson", "reshuffle", "borrow":
			var foe := Ranks.opponent(side)
			var held: Array = arbiter.loadouts[foe].filter(func(card: String) -> bool:
				return not arbiter.used[foe].has(card) and (id != "borrow" or not arbiter.loadouts[side].has(card)))
			if not held.is_empty() and turn >= 4 and randf() < 0.25:
				return {"id": id}
		"card_duel", "ante":
			var foe := Ranks.opponent(side)
			var spare: Array = arbiter.loadouts[side].filter(func(card: String) -> bool: return card != id and not arbiter.used[side].has(card))
			var theirs: Array = arbiter.loadouts[foe].filter(func(card: String) -> bool: return not arbiter.used[foe].has(card))
			if not spare.is_empty() and not theirs.is_empty() and turn >= 4 and randf() < 0.2:
				return {"id": id}
	return {}


## Whether `to` is 2 to `reach` squares straight from `from` with only empty, open squares between.
static func _clear_line(arbiter: LocalArbiter, from: Vector2i, to: Vector2i, reach: int) -> bool:
	var delta := to - from
	var distance := absi(delta.x) + absi(delta.y)
	if (delta.x != 0 and delta.y != 0) or distance < 2 or distance > reach:
		return false
	var step := Vector2i(signi(delta.x), signi(delta.y))
	for i in range(1, distance):
		if not arbiter.piece_at(from + step * i).is_empty() or arbiter.is_blocked(from + step * i):
			return false
	return true


static func _bits(mask: int) -> int:
	var count := 0
	while mask != 0:
		count += mask & 1
		mask >>= 1
	return count


static func _touching(piece: Dictionary, enemy: Array) -> bool:
	for e: Dictionary in enemy:
		if absi(e["x"] - piece["x"]) + absi(e["y"] - piece["y"]) == 1:
			return true
	return false


static func _fallen_any(arbiter: LocalArbiter, side: String) -> bool:
	return arbiter.fallen(side).any(func(p: Dictionary) -> bool: return p["rank"] != "FLG")


## An empty, open square on `side`'s back row.
static func _back_room(arbiter: LocalArbiter, side: String) -> bool:
	var row := LocalArbiter.back_row(side)
	return range(Ranks.COLS).any(func(x: int) -> bool: return arbiter.piece_at(Vector2i(x, row)).is_empty() and not arbiter.is_blocked(Vector2i(x, row)))


static func _fallen_private(arbiter: LocalArbiter, side: String) -> bool:
	var alive := 0
	for p: Dictionary in arbiter.pieces.values():
		if p["side"] == side and p["rank"] == "PVT":
			alive += 1
	return alive < int(Ranks.INFO["PVT"]["count"])
