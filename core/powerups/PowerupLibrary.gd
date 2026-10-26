class_name PowerupLibrary
extends RefCounted
## Every powerup a player can bring into a match: 222 cards. Every player owns the free STARTER set;
## the rest are bought with credits (PRICES by rarity, never money: GameSession.powerups.buy). Before
## each game the players choose powerups off, Select (their own 5 picks, from cards they own) or
## Random (5 dealt from the cards they own; guests practising offline get 5 from all of them); each
## is usable once per match, on their own turn.
## Mirrors config/powerups.php on the server, which referees online matches; LocalArbiter applies
## the same rules offline. Cards show a type (category) and rarity (PowerupCard draws them, with
## art from assets/powerups/art). Small icons are composed at runtime around game-icons.net glyphs
## (CC BY 3.0, see core/powerups/CREDITS.md).

## What the player picks on the board after tapping a powerup (the server's `target` field):
const TARGET_NONE := "none"
const TARGET_OWN_PIECE := "own_piece"
const TARGET_ENEMY_PIECE := "enemy_piece"
const TARGET_TWO_OWN := "two_own_pieces"
const TARGET_EMPTY_OWN_CELL := "empty_own_cell"
const TARGET_OWN_PIECE_AND_HOME_CELL := "own_piece_and_home_cell"
const TARGET_EMPTY_BACK_CELL := "empty_back_cell"
const TARGET_EMPTY_CELL := "empty_cell"
const TARGET_ANY_CELL := "any_cell"
const TARGET_COLUMN := "column"
const TARGET_OWN_PIECE_AND_DIAGONAL_CELL := "own_piece_and_diagonal_cell"
const TARGET_OWN_PIECE_AND_LEAP_CELL := "own_piece_and_leap_cell"
const TARGET_OWN_AND_ENEMY := "own_and_enemy_piece"
const TARGET_TWO_ADJACENT_OWN := "two_adjacent_own_pieces"
const TARGET_TWO_ADJACENT_ENEMY := "two_adjacent_enemy_pieces"
const TARGET_FLAG_SPRINT_CELL := "flag_sprint_cell"
const TARGET_OWN_PIECE_AND_STEP_CELL := "own_piece_and_step_cell"
const TARGET_OWN_AND_ADJACENT_ENEMY := "own_and_adjacent_enemy_piece"
const TARGET_TWO_ENEMY := "two_enemy_pieces"
const TARGET_OWN_PIECE_AND_FRONT_CELL := "own_piece_and_front_cell"
const TARGET_EMPTY_MIDDLE_CELL := "empty_middle_cell"

const MAX_SLOTS := 5
const MAX_PER_TURN := 2
const DEFAULT_LOADOUT: Array[String] = ["time_extension", "spy_card", "insight", "intel_leak", "quick_step"]
## The free starter set every player owns (config/powerups.php `starter` on the server, which decides).
const STARTER: Array[String] = [
	"time_extension", "spy_card", "insight", "intel_leak", "quick_step",
	"time_squeeze", "time_bank",
	"sonar_ping", "heat_map",
	"retreat", "flank", "coin_flip", "dig_in",
	"roadblock", "barbed_wire", "tripwire",
	"camouflage", "supply_drop", "demolition", "mulligan",
]
## Credits for a card outside the starter set, by rarity (the server's `prices`).
const PRICES := {"common": 300, "rare": 600, "epic": 1200, "legendary": 3000}

## Powerup modes, chosen before every game (MatchView `powerup_mode`).
const MODE_OFF := "off"
const MODE_SELECT := "select"
const MODE_RANDOM := "random"
const MODES := [MODE_OFF, MODE_SELECT, MODE_RANDOM]

## Tunables shared with LocalArbiter (config/powerups.php `tuning` on the server).
const TIME_BONUS := 20          ## time_extension: seconds added to each of your next 3 turns.
const TIME_PENALTY := 15        ## time_squeeze: seconds removed from the opponent's next 3 turns.
const MIN_TURN_SECONDS := 10
const BUFF_TURNS := 3
const JAM_SECONDS := 120
const FREEZE_TURNS := 2
const FORTIFY_TURNS := 6
const MINE_TURNS := 10
const SABOTAGE_TURNS := 3
const SCOUT_COUNT := 3
const TRENCH_TURNS := 6
const ROADBLOCK_TURNS := 3
const QUICKSAND_TURNS := 10
const QUICKSAND_STUCK_TURNS := 2
const BLITZ_TURNS := 2
const STEAL_SECONDS := 10
const STEAL_TURNS := 2
const RETREAT_SQUARES := 2
const CEASEFIRE_TURNS := 1
const OVERCLOCK_TURNS := 2
const HURRY_UP_SECONDS := 15
const TIME_BANK_SECONDS := 15
const TIME_BANK_TURNS := 3
const LAST_SECOND_TURNS := 3
const EAGLE_EYE_PIECES := 2
const WIRETAP_TURNS := 3
const WIRETAP_PIECES := 2
const CHARGE_SQUARES := 3
const MORALE_BOOST_TURNS := 2
const BOOBY_TRAP_TURNS := 6
const OVERWATCH_TURNS := 6
const OVERWATCH_STUCK_TURNS := 2
const BARBED_WIRE_TURNS := 2
const FLOOD_TURNS := 1
const TRIPWIRE_TURNS := 10
const MINE_CLUSTER_TURNS := 8
const RADIO_SILENCE_TURNS := 3
const CAMOUFLAGE_TURNS := 6
const BUNKER_TURNS := 2
## Commission: the rank one step up for each officer it can promote.
const COMMISSION := {"SGT": "2LT", "2LT": "1LT", "1LT": "CPT", "CPT": "MAJ", "MAJ": "LTC", "LTC": "COL"}
const TIME_LOAN_SECONDS := 30
const TIME_LOAN_COST := 15
const TIME_LOAN_TURNS := 2
const SECOND_WIND_SECONDS := 30
const SECOND_WIND_TURNS := 3
const SLEEPER_AGENT_TURNS := 3
const UNDERDOG_MARGIN := 3
const UNDERDOG_PIECES := 3
const STATIC_TURNS := 3
const LAST_STAND_TURNS := 3
const RED_TAPE_TURNS := 3
const RAPID_FIRE_EXTRA := 2
const BLIZZARD_TURNS := 1
const VENGEANCE_TURNS := 6
const VENGEANCE_STUCK_TURNS := 2
const GENERALS_PRESENCE_TURNS := 3
const SHIELD_WALL_TURNS := 1
const HOLD_THE_LINE_TURNS := 1
const HIGH_GROUND_TURNS := 6
const SPRING_TRAP_TURNS := 10
const RALLY_MARGIN := 3
const RALLY_PRIVATES := 2
const CLOCK_ROULETTE_WIN := 30
const CLOCK_ROULETTE_LOSS := 15
const SUDDEN_DEATH_PIECES := 8
const SUDDEN_DEATH_SECONDS := 15
const MOMENTUM_TURNS := 3
const MOMENTUM_SECONDS := 15
const MIRROR_CLOCK_MIN := 10
const TARIFF_SECONDS := 10
const TARIFF_TURNS := 3
const TARIFF_FLOOR := 5
const HOT_OR_COLD_RANGE := 2
const INFORMANT_PIECES := 2
const SENTRY_REPORT_PIECES := 2
const LANTERN_RANGE := 2
const CALL_THE_BLUFF_TURNS := 1
const CLEAR_SIGNAL_TURNS := 3
const DOUBLE_AGENT_PIECES := 3
const SHOWDOWN_PIECES := 8
const SHOWDOWN_REVEALS := 3
const LUCKY_WHEEL_SECONDS := 30
const SECOND_FRONT_MARGIN := 3
const DRILL_SERGEANT_TURNS := 1
const BOUNTY_CARDS := 2
const PADLOCK_TURNS := 3
const EMBARGO_TURNS := 3
const KEEP_OUT_TURNS := 10
const LAST_GASP_PIECES := 5
const LAST_GASP_TURNS := 2
const WAR_BONDS_TURN := 8
const WAR_BONDS_CARDS := 2
const LATE_BLOOMER_MAX := 3
const LOCKBOX_TURNS := 6
const LEND_LEASE_CARDS := 2
const MINE_BOOTS_TURNS := 6
const FIREWALL_TURNS := 2
const DEEP_COVER_TURNS := 6
const ROYAL_GUARD_TURNS := 6
const OVERTIME_SECONDS := 10
const OVERTIME_MAX := 60
const CHESS_CLOCK_MAX := 60
const PRESSURE_COOKER_SECONDS := 5
const PRESSURE_COOKER_MAX := 25
const PRESSURE_COOKER_TURNS := 2
const SPEED_BET_WINDOW := 10
const SPEED_BET_WIN := 20
const SPEED_BET_LOSS := 10
const TRACER_TURNS := 6
const SPOTTER_TURNS := 3
const GRAPPLE_RANGE := 4
const SHARPSHOOTER_RANGE := 3
const DIG_IN_EXTRA := 2
const DOUBLE_OR_NOTHING_TURNS := 6
const DOUBLE_OR_NOTHING_CARDS := 2
const RESISTANCE_MARGIN := 3
const RESISTANCE_TURNS := 3
const CACHE_CARDS := 2
const CACHE_TURNS := 10
const SPOILS_TURNS := 3
const SPOILS_CARDS := 2
const ICE_TURNS := 10
const BARRAGE_TURNS := 1
const NO_RETREAT_TURNS := 2
const PITFALL_TURNS := 10
const FATIGUE_TURNS := 6
const DEAD_MANS_SWITCH_TURNS := 6
const DEAD_MANS_SWITCH_FREEZE := 1
const LULLABY_TURNS := 3
const INTERCEPT_TURNS := 3
const TROJAN_SECONDS := 20
const SPY_PATROL_TURNS := 2
const BAIT_TURNS := 6
const BAIT_FREEZE := 2
const WILDFIRE_SPREADS := 3
const DOUBLE_CROSS_TURNS := 6
const ADRENALINE_TURNS := 6
const BATTLE_PLAN_TURNS := 3
const DEFLECTOR_TURNS := 6
const INVESTMENT_TURNS := 4
const INVESTMENT_CARDS := 2
const ESCAPE_TUNNEL_TURNS := 6
const COLORS_TURNS := 3
const GLIMPSE_CARDS := 2
const TOLL_BOOTH_TURNS := 2
const BACKFIRE_TURNS := 3
const MIMICRY_TURNS := 3
## Demotion: the rank one step down.
const DEMOTE := {"G5": "G4", "G4": "G3", "G3": "G2", "G2": "G1", "G1": "COL", "COL": "LTC", "LTC": "MAJ", "MAJ": "CPT",
	"CPT": "1LT", "1LT": "2LT", "2LT": "SGT", "SGT": "PVT"}
## Lucky Wheel: its six outcomes.
const WHEEL := ["time", "card", "intel", "exposed", "lost", "nothing"]
## Embargo: the cards it stops, those that bring new cards into a hand.
const GAINERS := [
	"borrow", "card_duel", "investment", "reserve", "hand_swap",
	"supply_drop", "pickpocket", "mulligan", "card_swap", "war_bonds", "late_bloomer", "salvage",
	"lend_lease", "quick_draw", "care_package",
]
## Purge: the boosts it ends (those that add time end only while they add some).
const PURGEABLE := [
	"chess_clock", "speed_bet", "lunge", "knight_hop", "hit_and_run", "escort", "dig_in", "resistance",
	"spoils_of_war", "pontoon", "rally_to_the_colors",
	"time_extension", "time_steal", "overclock", "time_bank", "second_wind", "last_second", "quick_step",
	"haste", "morale_boost", "last_stand", "rapid_fire", "shield_wall", "high_ground", "firewall",
	"momentum", "momentum_bonus", "clock_roulette", "lucky_wheel",
]
## What Wildcard, Echo and Copycat never replay: cards that reshuffle hands, replay other cards or do nothing.
const NOT_REPLAYABLE := [
	"borrow", "card_duel", "ante", "reshuffle", "hand_swap", "investment", "reserve",
	"wildcard", "recall", "supply_drop", "echo", "copycat", "bluff", "mulligan", "card_swap", "pickpocket",
	"rapid_fire", "dispel",
	"war_bonds", "late_bloomer", "salvage", "lend_lease", "quick_draw", "care_package", "lucky_wheel",
]
## What a Bluff may pretend to be: cards whose use shows the opponent nothing but their name.
const BLUFF_POOL := [
	"spy_card", "insight", "intel_leak", "sonar_ping", "spy_alarm", "recon_drone", "code_breaker",
	"interrogation", "flag_hunter", "radar_sweep", "mine_field", "quicksand", "counterspell", "fortify",
	"trench", "decoy", "second_chance", "rally_cry", "shuffle", "promotion", "eagle_eye", "wiretap",
	"heat_map", "wargame", "flag_sense", "census", "satellite_scan", "lie_detector", "spy_catcher",
	"debrief", "booby_trap", "overwatch", "tripwire", "mine_cluster", "decoy_flag", "shell_game",
	"camouflage", "commission", "supply_drop", "hunch", "sleeper_agent", "spy_network", "underdog", "static",
	"vengeance", "spring_trap", "generals_presence",
	"gauge", "hot_or_cold", "sentry_report", "counter_surveillance", "lantern", "clear_signal",
	"graveyard_shift", "line_up", "roll_call", "card_counter", "quick_draw", "lucky_coin", "lockbox",
	"insurance", "mine_boots", "valor", "chain_of_command", "deep_cover", "royal_guard",
	"compass", "survey", "tracer", "spotter", "double_or_nothing", "fatigue", "dead_mans_switch",
	"intercept", "double_cross", "adrenaline", "battle_plan", "deflector", "investment", "escape_tunnel",
	"reserve", "glimpse", "foresight", "backfire", "mimicry",
]
## What can't Backfire (or be Mimicked): cards on the running clock or the move, replays and the
## traps themselves.
const NOT_REVERSIBLE := [
	"fresh_clock", "time_loan", "overtime", "chess_clock", "speed_bet", "double_march", "haste", "lunge",
	"knight_hop", "hit_and_run", "pontoon", "rapid_fire", "echo", "bluff", "backfire", "mimicry", "dig_in",
]

## `pick` is what the targeting UI asks for, in order: "own_piece", "enemy_piece", "home_cell"
## (empty, your 3 home rows), "half_cell" (empty, your half of the board), "back_cell" (empty,
## your back row), "empty_cell" (any empty square), "any_cell" (any square), "column" (any square
## of a column), "diagonal_cell" (empty, diagonally next to the piece picked first), "leap_cell"
## (empty, just beyond a piece next to the piece picked first), "step_cell" (empty, next to the piece
## picked first), "sprint_cell" (empty, 1 or 2 squares straight from your Flag), "front_cell"
## (empty, the enemy's half off their back row), "middle_cell" (empty, the two middle rows). `kind`
## is the card type: clock,
## intel, tactics, trap or support. `rarity`: common, rare, epic, legendary.
const POWERUPS := {
	# Clock
	"time_extension": {"name": "Time Extension", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "common",
		"desc": "Your next 3 turns get +20 seconds on the clock."},
	"time_squeeze": {"name": "Time Squeeze", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "common",
		"desc": "Your opponent's next 3 turns are 15 seconds shorter (never under 10 s)."},
	"quick_step": {"name": "Quick Step", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "No clock on your next turn. Take all the time you need."},
	"blitz": {"name": "Blitz", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "Lightning round! Both players' next 2 turns get half the time."},
	"time_steal": {"name": "Time Thief", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "epic",
		"desc": "Steal 10 seconds from each of your opponent's next 2 turns and add them to yours."},
	"overclock": {"name": "Overclock", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "Overclock the clock: your next 2 turns run on double time."},
	"fresh_clock": {"name": "Fresh Clock", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "common",
		"desc": "Restart this turn's clock from the top and wipe your timeout strikes."},
	"hurry_up": {"name": "Hurry Up", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "Hurry up! Your opponent's next turn lasts 15 seconds at most."},
	"time_bank": {"name": "Time Bank", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "common",
		"desc": "Bank it: your next turn is 15 s shorter, then the 3 turns after it get +15 s each."},
	"last_second": {"name": "Last Second", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "epic",
		"desc": "For 3 turns, running out of time just passes your turn: no random move, no strike."},
	"time_loan": {"name": "Time Loan", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "common",
		"desc": "+30 s on this turn's clock, then your next 2 turns are 15 s shorter."},
	"second_wind": {"name": "Second Wind", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "Only when you're behind on pieces: your next 3 turns get +30 seconds."},
	"clock_roulette": {"name": "Clock Roulette", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "common",
		"desc": "Spin it: your next turn gets +30 s or -15 s, at random."},
	"sudden_death": {"name": "Sudden Death", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "epic",
		"desc": "Endgame only (8 or fewer pieces each): every turn, both sides, lasts 15 s at most."},
	"momentum": {"name": "Momentum", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "For 3 turns, each enemy piece your attacks take adds 15 s to your next turn."},
	"mirror_clock": {"name": "Mirror Clock", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "Their next turn lasts only as long as you take for this one (10 s at least)."},
	"tariff": {"name": "Tariff", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "For their next 3 turns, each card they play costs them 10 s of clock."},
	"overtime": {"name": "Overtime", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "common",
		"desc": "+10 s on this turn for every card you've played so far (60 s at most)."},
	"chess_clock": {"name": "Chess Clock", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "The time you don't use this turn carries over to your next (60 s at most)."},
	"pressure_cooker": {"name": "Pressure Cooker", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "rare",
		"desc": "Only when behind: their next 2 turns lose 5 s per piece they're ahead (25 s at most)."},
	"speed_bet": {"name": "Speed Bet", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "clock", "rarity": "common",
		"desc": "End this turn within 10 s: +20 s next turn. Slower: -10 s."},
	# Intel
	"spy_card": {"name": "Spy Card", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Reveals the rank of one random enemy piece you haven't identified. Only you see it."},
	"insight": {"name": "Insight", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Tells you how many enemy officers (Sergeant up to 5-star General) are still alive."},
	"intel_leak": {"name": "Intel Leak", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Reveals the rank of the enemy piece that moved last."},
	"sonar_ping": {"name": "Sonar Ping", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Ping! Learn how many enemy pieces have crossed onto your half of the board."},
	"spy_alarm": {"name": "Spy Alarm", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Learn whether an enemy Spy is standing right next to one of your pieces."},
	"recon_drone": {"name": "Recon Drone", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "intel", "rarity": "rare",
		"desc": "Fly over one enemy piece: is it their Flag?"},
	"scout_report": {"name": "Scout Report", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Learn the rank group (General, Officer, Enlisted, Spy or Flag) of 3 random enemy pieces."},
	"radar_sweep": {"name": "Radar Sweep", "target": TARGET_ANY_CELL, "consumes_turn": false, "pick": ["any_cell"], "kind": "intel", "rarity": "rare",
		"desc": "Sweep the 3x3 area around any square: is an enemy General hiding there?"},
	"code_breaker": {"name": "Code Breaker", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Crack their codes: see every powerup card your opponent hasn't played yet."},
	"interrogation": {"name": "Interrogation", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "intel", "rarity": "epic",
		"desc": "Reveals the rank of an enemy piece standing next to one of yours. Only you see it."},
	"flag_hunter": {"name": "Flag Hunter", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "legendary",
		"desc": "Learn which column the enemy Flag stands in."},
	"eagle_eye": {"name": "Eagle Eye", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "epic",
		"desc": "Reveals the ranks of 2 random enemy pieces you haven't identified. Only you see them."},
	"wiretap": {"name": "Wiretap", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "During their next 3 turns, the first 2 enemy pieces to move reveal their ranks to you."},
	"heat_map": {"name": "Heat Map", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Learn how many enemy officers stand in the left, middle and right thirds of the board."},
	"wargame": {"name": "War Game", "target": TARGET_OWN_AND_ENEMY, "consumes_turn": false, "pick": ["own_piece", "enemy_piece"], "kind": "intel", "rarity": "rare",
		"desc": "Pick your piece and an enemy piece: learn who would win if yours attacked."},
	"flag_sense": {"name": "Flag Sense", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Learn how many steps the enemy Flag is from your closest piece."},
	"census": {"name": "Census", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Count the enemy Privates still on the board."},
	"satellite_scan": {"name": "Satellite Scan", "target": TARGET_ANY_CELL, "consumes_turn": false, "pick": ["any_cell"], "kind": "intel", "rarity": "legendary",
		"desc": "Scan the 3x3 area around any square: learn the rank group of every enemy piece in it."},
	"lie_detector": {"name": "Lie Detector", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "intel", "rarity": "common",
		"desc": "Test one enemy piece: is a Decoy feeding you false intel about it? A Decoy found is destroyed."},
	"spy_catcher": {"name": "Spy Catcher", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "epic",
		"desc": "Unmask a hidden enemy Spy: its rank is revealed to you, if one is left."},
	"debrief": {"name": "Debrief", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Reveals the rank of the last enemy piece that beat one of yours, if it's still standing."},
	"hunch": {"name": "Hunch", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "intel", "rarity": "common",
		"desc": "Ask about one enemy piece: is it a General (1 to 5 stars)?"},
	"sleeper_agent": {"name": "Sleeper Agent", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "intel", "rarity": "common",
		"desc": "Plant a sleeper on an enemy piece: its rank is revealed to you 3 turns from now."},
	"spy_network": {"name": "Spy Network", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Needs a Spy of yours on the board: reveals every enemy piece standing next to your Spies."},
	"underdog": {"name": "Underdog", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Only when you're 3+ pieces behind: reveals the ranks of 3 enemy pieces you haven't identified."},
	"static": {"name": "Static", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "epic",
		"desc": "Secret: for their next 3 turns, any rank their intel learns about your pieces is a fake."},
	"gauge": {"name": "Gauge", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "intel", "rarity": "common",
		"desc": "Measure one enemy piece: does it outrank a Captain?"},
	"hot_or_cold": {"name": "Hot or Cold", "target": TARGET_ANY_CELL, "consumes_turn": false, "pick": ["any_cell"], "kind": "intel", "rarity": "rare",
		"desc": "Pick any square: is the enemy Flag within 2 steps of it?"},
	"informant": {"name": "Informant", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Learn 2 enemy ranks; your opponent learns one of yours."},
	"searchlight": {"name": "Searchlight", "target": TARGET_COLUMN, "consumes_turn": false, "pick": ["column"], "kind": "intel", "rarity": "rare",
		"desc": "Light up a column of your half: the rank group of every enemy piece in it."},
	"sentry_report": {"name": "Sentry Report", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Learn the rank group of the 2 enemy pieces closest to your Flag."},
	"counter_surveillance": {"name": "Counter-Surveillance", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "See which of your pieces they've identified, and what they think each is."},
	"lantern": {"name": "Lantern", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Needs your Lieutenant: the rank groups of enemy pieces within 2 steps of it."},
	"call_the_bluff": {"name": "Call the Bluff", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "See the real card they played last. Caught bluffing? No cards for them next turn."},
	"clear_signal": {"name": "Clear Signal", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Secret: for 3 turns your intel sees through Decoys and Static."},
	"double_agent": {"name": "Double Agent", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Learn 3 enemy ranks, but they're told which 3."},
	"graveyard_shift": {"name": "Graveyard Shift", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Learn the rank of every enemy piece eliminated so far."},
	"line_up": {"name": "Line-Up", "target": TARGET_TWO_ENEMY, "consumes_turn": false, "pick": ["enemy_piece", "enemy_piece"], "kind": "intel", "rarity": "common",
		"desc": "Pick two enemy pieces: who wins if the first attacks the second?"},
	"roll_call": {"name": "Roll Call", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "Count their Generals, officers, enlisted and Spies still standing."},
	"card_counter": {"name": "Card Counter", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Learn how many unplayed cards of each type they hold."},
	"high_stakes": {"name": "High Stakes", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "epic",
		"desc": "Both players learn where the other's 5-star General stands."},
	"showdown": {"name": "Showdown", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "epic",
		"desc": "Endgame only: each side learns the groups of 3 of the other's pieces (never the Flag)."},
	"compass": {"name": "Compass", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "intel", "rarity": "rare",
		"desc": "Pick an enemy piece: is their Flag in its row, its column, both or neither?"},
	"survey": {"name": "Survey", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Count their hidden traps in the left, middle and right thirds."},
	"tracer": {"name": "Tracer", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "intel", "rarity": "rare",
		"desc": "Secret: tag an enemy piece: if it survives its next clash, you learn its rank."},
	"spotter": {"name": "Spotter", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "intel", "rarity": "rare",
		"desc": "Secret: for 3 turns, enemy pieces stopping next to it show you their rank group."},
	"cards_on_the_table": {"name": "Cards on the Table", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "Both players see each other's unplayed cards."},
	"glimpse": {"name": "Glimpse", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "common",
		"desc": "See 2 random unplayed cards in their hand."},
	"foresight": {"name": "Foresight", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "intel", "rarity": "rare",
		"desc": "See the next card they'll draw: their next draw is that card."},
	# Tactics
	"retreat": {"name": "Tactical Retreat", "target": TARGET_OWN_PIECE, "consumes_turn": true, "pick": ["own_piece"], "kind": "tactics", "rarity": "common",
		"desc": "One of your pieces falls back up to 2 squares toward your back row. Uses your turn."},
	"swap": {"name": "Swap", "target": TARGET_TWO_OWN, "consumes_turn": true, "pick": ["own_piece", "own_piece"], "kind": "tactics", "rarity": "rare",
		"desc": "Two of your pieces trade places. Uses your turn."},
	"rally_cry": {"name": "Rally Cry", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Your next clash that would end in a tie is a win for you instead."},
	"haste": {"name": "Haste", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "epic",
		"desc": "This turn one of your pieces may dash 2 squares in a straight line (no jumping over pieces)."},
	"smoke_screen": {"name": "Smoke Screen", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "epic",
		"desc": "Your next move is hidden: your opponent sees your army as it stood, under smoke, until their turn ends."},
	"double_march": {"name": "Double March", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "epic",
		"desc": "Move two different pieces this turn. The second move can't be an attack."},
	"teleport": {"name": "Teleport", "target": TARGET_OWN_PIECE_AND_HOME_CELL, "consumes_turn": true, "pick": ["own_piece", "home_cell"], "kind": "tactics", "rarity": "epic",
		"desc": "Beam one of your pieces to any empty square in your 3 home rows. Uses your turn."},
	"flank": {"name": "Flank", "target": TARGET_OWN_PIECE_AND_DIAGONAL_CELL, "consumes_turn": true, "pick": ["own_piece", "diagonal_cell"], "kind": "tactics", "rarity": "common",
		"desc": "Slip one of your pieces one square diagonally onto an empty square. Uses your turn."},
	"charge": {"name": "Charge", "target": TARGET_OWN_PIECE, "consumes_turn": true, "pick": ["own_piece"], "kind": "tactics", "rarity": "rare",
		"desc": "Charge! One of your pieces runs up to 3 empty squares straight at the enemy. Uses your turn."},
	"leapfrog": {"name": "Leapfrog", "target": TARGET_OWN_PIECE_AND_LEAP_CELL, "consumes_turn": true, "pick": ["own_piece", "leap_cell"], "kind": "tactics", "rarity": "rare",
		"desc": "Jump one of your pieces over its neighbour onto the empty square beyond. Uses your turn."},
	"formation": {"name": "Formation", "target": TARGET_OWN_PIECE, "consumes_turn": true, "pick": ["own_piece"], "kind": "tactics", "rarity": "epic",
		"desc": "Every piece in the row you pick steps forward where it can. The Flag holds. Uses your turn."},
	"tornado": {"name": "Tornado", "target": TARGET_TWO_ADJACENT_ENEMY, "consumes_turn": false, "pick": ["enemy_piece", "enemy_piece"], "kind": "tactics", "rarity": "epic",
		"desc": "A twister swaps two enemy pieces standing side by side (off the back rows)."},
	"wildcard": {"name": "Wildcard", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Plays a random powerup from the whole library that needs no target and doesn't use your turn."},
	"coin_flip": {"name": "Coin Flip", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "common",
		"desc": "Heads: learn the rank of a random enemy piece. Tails: your opponent learns one of yours."},
	"morale_boost": {"name": "Morale Boost", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "This turn and your next, any clash you start that would be a tie is a win for you."},
	"earthquake": {"name": "Earthquake", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "epic",
		"desc": "Barriers, bunkers and ice fall and every hidden trap breaks, on both sides."},
	"rewind": {"name": "Rewind", "target": TARGET_NONE, "consumes_turn": true, "pick": [], "kind": "tactics", "rarity": "epic",
		"desc": "The enemy piece that just moved goes back where it came from. Uses your turn."},
	"flag_sprint": {"name": "Flag Sprint", "target": TARGET_FLAG_SPRINT_CELL, "consumes_turn": true, "pick": ["sprint_cell"], "kind": "tactics", "rarity": "epic",
		"desc": "Your Flag dashes up to 2 squares, not onto their back row. Reveals it's your Flag. Uses your turn."},
	"colonels_command": {"name": "Colonel's Command", "target": TARGET_OWN_PIECE_AND_STEP_CELL, "consumes_turn": false, "pick": ["own_piece", "step_cell"], "kind": "tactics", "rarity": "rare",
		"desc": "Needs your Colonel: a piece next to it steps onto an empty square. Doesn't use your turn."},
	"echo": {"name": "Echo", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "epic",
		"desc": "Plays again the card you played just before this one this turn."},
	"last_stand": {"name": "Last Stand", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "epic",
		"desc": "Only when you're behind on pieces: for 3 turns, every tie your pieces are in is a win."},
	"switcheroo": {"name": "Switcheroo", "target": TARGET_OWN_AND_ADJACENT_ENEMY, "consumes_turn": true, "pick": ["own_piece", "enemy_piece"], "kind": "tactics", "rarity": "rare",
		"desc": "One of your pieces trades places with an enemy piece next to it. Uses your turn."},
	"rapid_fire": {"name": "Rapid Fire", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "legendary",
		"desc": "This turn you may play 2 more powerups than usual."},
	"copycat": {"name": "Copycat", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Plays the card your opponent played last, for you."},
	"gambit": {"name": "Gambit", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "tactics", "rarity": "common",
		"desc": "Sacrifice one of your Privates: every enemy piece next to it reveals its rank to you."},
	"card_swap": {"name": "Card Swap", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Swap a random unplayed card of yours with a random one of theirs."},
	"quick_draw": {"name": "Quick Draw", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "common",
		"desc": "Draw a random card: play it this turn or lose it."},
	"party_popper": {"name": "Party Popper", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "common",
		"desc": "Pop! Each player learns the rank of one random piece of the other."},
	"lucky_coin": {"name": "Lucky Coin", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "common",
		"desc": "Secret: your next tie is settled by a coin flip."},
	"lucky_wheel": {"name": "Lucky Wheel", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Spin: +30 s, a card, an enemy rank... or a rank exposed, a lost card, or nothing."},
	"second_front": {"name": "Second Front", "target": TARGET_OWN_PIECE_AND_FRONT_CELL, "consumes_turn": true, "pick": ["own_piece", "front_cell"], "kind": "tactics", "rarity": "epic",
		"desc": "Only when 3+ behind: drop a piece onto their half (off their back row). Uses your turn."},
	"human_wave": {"name": "Human Wave", "target": TARGET_NONE, "consumes_turn": true, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "All your Privates step forward where they can, revealed as Privates. Uses your turn."},
	"drill_sergeant": {"name": "Drill Sergeant", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Needs your Sergeant: enemy pieces next to it can't attack next turn."},
	"bounty": {"name": "Bounty", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "tactics", "rarity": "rare",
		"desc": "Put a price on an enemy piece: take it down for 2 random cards."},
	"lunge": {"name": "Lunge", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "This turn one of your pieces may step or attack diagonally."},
	"knight_hop": {"name": "Knight Hop", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "This turn one piece may jump in an L onto an empty square (never the Flag)."},
	"shove": {"name": "Shove", "target": TARGET_OWN_AND_ADJACENT_ENEMY, "consumes_turn": false, "pick": ["own_piece", "enemy_piece"], "kind": "tactics", "rarity": "common",
		"desc": "Your piece shoves an enemy piece next to it one square away."},
	"grappling_hook": {"name": "Grappling Hook", "target": TARGET_OWN_AND_ENEMY, "consumes_turn": true, "pick": ["own_piece", "enemy_piece"], "kind": "tactics", "rarity": "rare",
		"desc": "Pull an enemy piece in a straight line (2 to 4 squares) up next to yours. Uses your turn."},
	"shockwave": {"name": "Shockwave", "target": TARGET_ANY_CELL, "consumes_turn": false, "pick": ["any_cell"], "kind": "tactics", "rarity": "epic",
		"desc": "Every piece in that square's row is pushed one square away from it."},
	"pincer": {"name": "Pincer", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Enemy pieces caught between two of yours freeze for 2 turns."},
	"hit_and_run": {"name": "Hit and Run", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "common",
		"desc": "This turn, a winning attacker springs back to where it came from."},
	"escort": {"name": "Escort", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "tactics", "rarity": "rare",
		"desc": "Needs your Captain: a piece next to it follows when the Captain moves this turn."},
	"dig_in": {"name": "Dig In", "target": TARGET_NONE, "consumes_turn": true, "pick": [], "kind": "tactics", "rarity": "common",
		"desc": "Pass this turn; play 2 more cards next turn."},
	"double_or_nothing": {"name": "Double or Nothing", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Secret: your next attack wins you 2 cards, or loses you one."},
	"resistance": {"name": "Resistance", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "epic",
		"desc": "Only when 3+ behind: for 3 turns your Privates fight as Sergeants."},
	"sapper": {"name": "Sapper", "target": TARGET_OWN_AND_ADJACENT_ENEMY, "consumes_turn": true, "pick": ["own_piece", "enemy_piece"], "kind": "tactics", "rarity": "legendary",
		"desc": "Your Private blows up with the enemy piece next to it. Uses your turn."},
	"sharpshooter": {"name": "Sharpshooter", "target": TARGET_OWN_AND_ENEMY, "consumes_turn": false, "pick": ["own_piece", "enemy_piece"], "kind": "tactics", "rarity": "rare",
		"desc": "Shoot an enemy piece 2-3 squares away in a line: a Private falls; anything else, a miss."},
	"provoke": {"name": "Provoke", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "tactics", "rarity": "rare",
		"desc": "An enemy piece next to yours may only attack on its next turn."},
	"supply_cache": {"name": "Supply Cache", "target": TARGET_EMPTY_MIDDLE_CELL, "consumes_turn": false, "pick": ["middle_cell"], "kind": "tactics", "rarity": "rare",
		"desc": "Drop a cache in the middle rows: the first to step on it gets 2 cards."},
	"spoils_of_war": {"name": "Spoils of War", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "For 3 turns, each enemy piece your attacks take gives you a card (2 at most)."},
	"borrow": {"name": "Borrow", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Copy a random card from their hand for this turn only."},
	"card_duel": {"name": "Card Duel", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Both reveal a random card: the rarer one takes the other."},
	"ante": {"name": "Ante", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "tactics", "rarity": "rare",
		"desc": "Both put a random card in a pot: the next to take a piece wins both."},
	# Traps
	"jammer": {"name": "Jammer", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "common",
		"desc": "Your opponent can't chat or taunt for 2 minutes."},
	"roadblock": {"name": "Roadblock", "target": TARGET_EMPTY_CELL, "consumes_turn": false, "pick": ["empty_cell"], "kind": "trap", "rarity": "common",
		"desc": "Barricade an empty square: no piece can enter it until your opponent's next 3 turns have passed."},
	"freeze": {"name": "Freeze", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "trap", "rarity": "rare",
		"desc": "Freeze one enemy piece in ice: it can't move for its owner's next 2 turns."},
	"quicksand": {"name": "Quicksand", "target": TARGET_EMPTY_OWN_CELL, "consumes_turn": false, "pick": ["half_cell"], "kind": "trap", "rarity": "rare",
		"desc": "Hide quicksand on an empty square of your half. The first enemy piece to step in is stuck for 2 turns."},
	"chaos_order": {"name": "Chaos Order", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "epic",
		"desc": "Your opponent's next move is picked at random and played the moment their turn starts."},
	"sabotage": {"name": "Sabotage", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "epic",
		"desc": "Your opponent can't use powerups during their next 3 turns."},
	"mine_field": {"name": "Mine Field", "target": TARGET_EMPTY_OWN_CELL, "consumes_turn": false, "pick": ["half_cell"], "kind": "trap", "rarity": "epic",
		"desc": "Bury a hidden mine on an empty square of your half. The first enemy piece to step on it is out. Lasts 10 of your turns."},
	"counterspell": {"name": "Counterspell", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "legendary",
		"desc": "Set a secret counter: the next powerup your opponent plays fizzles and is lost."},
	"booby_trap": {"name": "Booby Trap", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "trap", "rarity": "rare",
		"desc": "Secretly rig a piece: if an enemy beats it in an attack, the attacker blows up too."},
	"overwatch": {"name": "Overwatch", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "trap", "rarity": "epic",
		"desc": "Secret lookout on your piece: the first enemy to stop next to it is stuck for 2 turns."},
	"barbed_wire": {"name": "Barbed Wire", "target": TARGET_EMPTY_CELL, "consumes_turn": false, "pick": ["empty_cell"], "kind": "trap", "rarity": "common",
		"desc": "Wire off 3 empty squares in a row until your opponent's next 2 turns have passed."},
	"flood": {"name": "Flood", "target": TARGET_COLUMN, "consumes_turn": false, "pick": ["column"], "kind": "trap", "rarity": "epic",
		"desc": "Flood a column: no piece can enter it until your opponent's next turn is over."},
	"tripwire": {"name": "Tripwire", "target": TARGET_EMPTY_OWN_CELL, "consumes_turn": false, "pick": ["half_cell"], "kind": "trap", "rarity": "common",
		"desc": "Hide a tripwire on your half. The first enemy piece to step on it reveals its rank to you."},
	"mine_cluster": {"name": "Mine Cluster", "target": TARGET_EMPTY_OWN_CELL, "consumes_turn": false, "pick": ["half_cell"], "kind": "trap", "rarity": "legendary",
		"desc": "Bury 2 hidden mines side by side on your half. Lasts 8 of your turns."},
	"mutiny": {"name": "Mutiny", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "trap", "rarity": "legendary",
		"desc": "If the enemy piece you pick is a Private, it switches to your side on the spot."},
	"radio_silence": {"name": "Radio Silence", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Your opponent can't play intel powerups during their next 3 turns."},
	"spring_trap": {"name": "Spring Trap", "target": TARGET_EMPTY_OWN_CELL, "consumes_turn": false, "pick": ["half_cell"], "kind": "trap", "rarity": "common",
		"desc": "Hide a spring on your half: the first enemy piece to step on it is flung back where it came from."},
	"red_tape": {"name": "Red Tape", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "common",
		"desc": "Your opponent can play only one powerup per turn for their next 3 turns."},
	"bluff": {"name": "Bluff", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Does nothing, but your opponent is told you played a random secret card."},
	"blizzard": {"name": "Blizzard", "target": TARGET_ANY_CELL, "consumes_turn": false, "pick": ["any_cell"], "kind": "trap", "rarity": "epic",
		"desc": "Every enemy piece in a 3x3 area is frozen for its owner's next turn."},
	"vengeance": {"name": "Vengeance", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Secret: the next enemy piece to beat one of yours in a clash is stuck for 2 turns."},
	"pickpocket": {"name": "Pickpocket", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "legendary",
		"desc": "Steal a random unplayed card from your opponent's hand."},
	"padlock": {"name": "Padlock", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Lock a random card in their hand for their next 3 turns."},
	"embargo": {"name": "Embargo", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "common",
		"desc": "For their next 3 turns, they can't play cards that add cards to a hand."},
	"purge": {"name": "Purge", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Ends their boosts: extra time, Haste, Last Stand, Rapid Fire, High Ground..."},
	"keep_out_sign": {"name": "Keep Out Sign", "target": TARGET_EMPTY_OWN_CELL, "consumes_turn": false, "pick": ["half_cell"], "kind": "trap", "rarity": "common",
		"desc": "Plant a warning sign on your half. It does nothing... or does it?"},
	"demotion": {"name": "Demotion", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "trap", "rarity": "legendary",
		"desc": "One enemy piece drops a rank. Privates, Spies and the Flag shrug it off."},
	"last_gasp": {"name": "Last Gasp", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "legendary",
		"desc": "Only with 5 or fewer pieces: enemy pieces next to yours freeze for 2 turns."},
	"ice_patch": {"name": "Ice Patch", "target": TARGET_EMPTY_CELL, "consumes_turn": false, "pick": ["empty_cell"], "kind": "trap", "rarity": "common",
		"desc": "Ice a square: a piece that steps on it slides one more square."},
	"barrage": {"name": "Barrage", "target": TARGET_ANY_CELL, "consumes_turn": false, "pick": ["any_cell"], "kind": "trap", "rarity": "epic",
		"desc": "Mark an area: when your next turn starts, every piece there freezes."},
	"no_retreat": {"name": "No Retreat", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "For their next 2 turns, their pieces on your half can't step back."},
	"pitfall": {"name": "Pitfall", "target": TARGET_EMPTY_OWN_CELL, "consumes_turn": false, "pick": ["half_cell"], "kind": "trap", "rarity": "rare",
		"desc": "Hide a pit: the first enemy piece in it goes back to its back row."},
	"fatigue": {"name": "Fatigue", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "trap", "rarity": "rare",
		"desc": "Secret: an enemy piece fights one rank lower in its next clash."},
	"dead_mans_switch": {"name": "Dead Man's Switch", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Secret: when your next piece falls, the enemy pieces on and around it freeze."},
	"lullaby": {"name": "Lullaby", "target": TARGET_ENEMY_PIECE, "consumes_turn": false, "pick": ["enemy_piece"], "kind": "trap", "rarity": "common",
		"desc": "An enemy piece sleeps for 3 turns, unless one of yours comes next to it."},
	"intercept": {"name": "Intercept", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Secret: their next card is copied into your hand."},
	"trojan_horse": {"name": "Trojan Horse", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "epic",
		"desc": "Slip them a fake card: playing it costs them 20 s and does nothing."},
	"spy_patrol": {"name": "Spy Patrol", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "For their next 2 turns, their Spies can't attack."},
	"arson": {"name": "Arson", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Burn a random unplayed card in their hand."},
	"bait": {"name": "Bait", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "trap", "rarity": "common",
		"desc": "Mark a piece as bait: the first piece to attack it freezes for 2 turns."},
	"wildfire": {"name": "Wildfire", "target": TARGET_EMPTY_CELL, "consumes_turn": false, "pick": ["empty_cell"], "kind": "trap", "rarity": "epic",
		"desc": "Start a fire that spreads for 3 turns. Nobody can enter burning squares."},
	"hand_swap": {"name": "Hand Swap", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "legendary",
		"desc": "Trade your unplayed cards for theirs."},
	"double_cross": {"name": "Double Cross", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "epic",
		"desc": "Secret: for 6 turns, a Spy attacking you defects to your side."},
	"toll_booth": {"name": "Toll Booth", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "For their next 2 turns, their first card each turn ends their turn."},
	"reshuffle": {"name": "Reshuffle", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Replace every unplayed card in their hand with a random one."},
	"backfire": {"name": "Backfire", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "epic",
		"desc": "Secret: their next card works for you instead, or fizzles."},
	"mimicry": {"name": "Mimicry", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "trap", "rarity": "rare",
		"desc": "Secret: their next card also works for you."},
	# Support
	"fortify": {"name": "Fortify", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "rare",
		"desc": "A hidden shield on one of your pieces. The next attack on it bounces off. Lasts 6 of your turns."},
	"trench": {"name": "Trench", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "rare",
		"desc": "Dig one of your pieces in: the next tie it suffers while defending is a win instead."},
	"decoy": {"name": "Decoy", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "rare",
		"desc": "Disguise one of your pieces: enemy spies, leaks, drones and scouts get a convincing fake answer."},
	"ceasefire": {"name": "Ceasefire", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "White flags up! Your opponent can't attack on their next turn."},
	"reinforcement": {"name": "Reinforcement", "target": TARGET_EMPTY_BACK_CELL, "consumes_turn": true, "pick": ["back_cell"], "kind": "support", "rarity": "rare",
		"desc": "Bring back one of your fallen Privates on an empty square of your back row. Uses your turn. The enemy knows it's a Private."},
	"second_chance": {"name": "Second Chance", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "epic",
		"desc": "The next time one of your pieces would be eliminated (clash or mine), it survives instead."},
	"shuffle": {"name": "Shuffle", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "epic",
		"desc": "Two of your pieces the enemy hasn't identified secretly trade ranks, wiping what they knew about them."},
	"counter_intel": {"name": "Counter-Intel", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "epic",
		"desc": "Burn the files! The enemy forgets every rank and scan they learned about your pieces."},
	"promotion": {"name": "Field Promotion", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "legendary",
		"desc": "Secretly promote one of your Privates to Sergeant. The enemy forgets anything they knew about it."},
	"recall": {"name": "Recall", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "legendary",
		"desc": "Take back the last powerup you played: it returns to your hand, ready to use again."},
	"decoy_flag": {"name": "Decoy Flag", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "rare",
		"desc": "Dress one of your pieces up as the Flag: enemy spies, drones and scouts say it IS the Flag."},
	"shell_game": {"name": "Shell Game", "target": TARGET_TWO_ADJACENT_OWN, "consumes_turn": false, "pick": ["own_piece", "own_piece"], "kind": "support", "rarity": "epic",
		"desc": "Two of your pieces side by side secretly trade ranks. The enemy forgets both."},
	"camouflage": {"name": "Camouflage", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "common",
		"desc": "Hide one of your pieces from enemy powerups: for 6 of your turns they can't target it."},
	"bunker": {"name": "Bunker", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "rare",
		"desc": "No attacks on one of your pieces until your opponent's next 2 turns have passed."},
	"field_medic": {"name": "Field Medic", "target": TARGET_EMPTY_BACK_CELL, "consumes_turn": true, "pick": ["back_cell"], "kind": "support", "rarity": "legendary",
		"desc": "Revive your latest fallen piece on your back row. The enemy learns its rank. Uses your turn."},
	"commission": {"name": "Commission", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "epic",
		"desc": "Secretly promote one of your officers by one rank (up to Colonel). The enemy forgets it."},
	"supply_drop": {"name": "Supply Drop", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "A random powerup you don't hold yet drops into your hand."},
	"generals_presence": {"name": "General's Presence", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "epic",
		"desc": "Needs your 5-star General: for 3 turns, your pieces next to it win ties when attacked."},
	"shield_wall": {"name": "Shield Wall", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "rare",
		"desc": "Your pieces in the row you pick win ties when attacked during their next turn."},
	"hold_the_line": {"name": "Hold the Line", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "epic",
		"desc": "No enemy piece may move onto your back row during their next turn."},
	"high_ground": {"name": "High Ground", "target": TARGET_EMPTY_CELL, "consumes_turn": false, "pick": ["empty_cell"], "kind": "support", "rarity": "rare",
		"desc": "Claim a square: for 6 turns, your piece standing there wins its ties."},
	"cleanse": {"name": "Cleanse", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "Ends every effect your opponent put on you: freezes, clock cuts, Ceasefire, silences."},
	"demolition": {"name": "Demolition", "target": TARGET_ANY_CELL, "consumes_turn": false, "pick": ["any_cell"], "kind": "support", "rarity": "common",
		"desc": "Blow up the barrier on a square (Roadblock, Barbed Wire, Flood) or a Bunker."},
	"minesweeper": {"name": "Minesweeper", "target": TARGET_ANY_CELL, "consumes_turn": false, "pick": ["any_cell"], "kind": "support", "rarity": "rare",
		"desc": "Sweep a 3x3 area: every enemy hidden trap there is destroyed."},
	"mulligan": {"name": "Mulligan", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "Every other unplayed card in your hand is replaced by a random new one."},
	"rally_the_fallen": {"name": "Rally the Fallen", "target": TARGET_NONE, "consumes_turn": true, "pick": [], "kind": "support", "rarity": "legendary",
		"desc": "Only when you're 3+ pieces behind: up to 2 fallen Privates return on your back row. Uses your turn."},
	"dispel": {"name": "Dispel", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "Can't be countered: destroys a hidden Counterspell waiting for you, if there is one."},
	"war_bonds": {"name": "War Bonds", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "From your 8th turn on: 2 random cards join your hand."},
	"late_bloomer": {"name": "Late Bloomer", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "Played fewer cards than them? Draw one per card behind (3 at most)."},
	"lockbox": {"name": "Lockbox", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "Secret: for 6 turns your hand can't be stolen, swapped, locked or read."},
	"insurance": {"name": "Insurance", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "Secret: the next card of yours that gets countered comes back."},
	"care_package": {"name": "Care Package", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "Both players get the same random new card."},
	"lend_lease": {"name": "Lend-Lease", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "Give them a random card of yours; draw 2 random cards."},
	"salvage": {"name": "Salvage", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "A random card they've already played joins your hand."},
	"bug_sweep": {"name": "Bug Sweep", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "Removes their Wiretaps, Sleeper Agents and Static on you."},
	"mine_boots": {"name": "Mine Boots", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "common",
		"desc": "Secret: for 6 turns, enemy traps don't go off under that piece."},
	"firewall": {"name": "Firewall", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "For their next 2 turns, their cards can't target your pieces."},
	"valor": {"name": "Valor", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "Secret: your next piece to win an attack goes up a rank (up to Colonel)."},
	"chain_of_command": {"name": "Chain of Command", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "epic",
		"desc": "Secret: if your 5-star General falls, your 4-star takes its place."},
	"prisoner_exchange": {"name": "Prisoner Exchange", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "Both sides get their latest fallen piece back on their back row. Both ranks are told."},
	"deep_cover": {"name": "Deep Cover", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "Secret: for 6 turns, enemy intel calls your Spies Privates."},
	"royal_guard": {"name": "Royal Guard", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "epic",
		"desc": "Needs your 5-star General. Secret: for 6 turns, a Spy that attacks it loses."},
	"scramble": {"name": "Scramble", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "Shuffle the ranks they know for your pieces among those pieces."},
	"adrenaline": {"name": "Adrenaline", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "rare",
		"desc": "Secret: one of your pieces fights one rank higher in its next clash."},
	"battle_plan": {"name": "Battle Plan", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "rare",
		"desc": "Needs your Major. Secret: a losing Major attack bounces and names the defender."},
	"deflector": {"name": "Deflector", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "epic",
		"desc": "Secret: the next enemy card aimed at your pieces fizzles, and you get a copy."},
	"investment": {"name": "Investment", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "Secret: 2 random cards join your hand in 4 turns."},
	"body_double": {"name": "Body Double", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "legendary",
		"desc": "Enemy next to your Flag? It secretly trades ranks with another piece."},
	"escape_tunnel": {"name": "Escape Tunnel", "target": TARGET_OWN_PIECE, "consumes_turn": false, "pick": ["own_piece"], "kind": "support", "rarity": "rare",
		"desc": "Secret: the next time that piece would fall, it escapes to your back row."},
	"pontoon": {"name": "Pontoon", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "This turn your steps ignore Roadblocks, wire, Floods and fires."},
	"reserve": {"name": "Reserve", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "common",
		"desc": "Secret: a spare card joins your hand once your hand is empty."},
	"rally_to_the_colors": {"name": "Rally to the Colors", "target": TARGET_NONE, "consumes_turn": false, "pick": [], "kind": "support", "rarity": "epic",
		"desc": "Reveal your Flag: for 3 turns, your pieces next to it win when attacked."},
}

## Card types: [light, dark] frame colours, the label, and an emblem glyph for icons without their own.
const KIND_COLORS := {
	"clock": [Color("2ee6a8"), Color("0f8a63")],
	"intel": [Color("5aa8ff"), Color("2453c4")],
	"tactics": [Color("b18cff"), Color("6237d0")],
	"trap": [Color("ff6f93"), Color("c8204f")],
	"support": [Color("ffd04a"), Color("d8800f")],
}
const KIND_LABELS := {"clock": "Clock", "intel": "Intel", "tactics": "Tactics", "trap": "Trap", "support": "Support"}
const KINDS := ["clock", "intel", "tactics", "trap", "support"]
const KIND_FALLBACK_GLYPH := {"clock": "time_extension", "intel": "insight", "tactics": "double_march", "trap": "mine_field", "support": "fortify"}

const RARITIES := ["common", "rare", "epic", "legendary"]
const RARITY_LABELS := {"common": "Common", "rare": "Rare", "epic": "Epic", "legendary": "Legendary"}
const RARITY_COLORS := {"common": Color("c9ced9"), "rare": Color("4fb3ff"), "epic": Color("b56cff"), "legendary": Color("ffbf2e")}

## Rank groups reported by Scout Report.
const GROUPS := {
	"general": ["G5", "G4", "G3", "G2", "G1"],
	"officer": ["COL", "LTC", "MAJ", "CPT", "1LT", "2LT"],
	"enlisted": ["SGT", "PVT"],
	"spy": ["SPY"],
	"flag": ["FLG"],
}
const GROUP_NAMES := {"general": "General", "officer": "Officer", "enlisted": "Enlisted", "spy": "Spy", "flag": "Flag"}
## Insight counts these (Sergeant up to General of the Army).
const OFFICER_RANKS := ["G5", "G4", "G3", "G2", "G1", "COL", "LTC", "MAJ", "CPT", "1LT", "2LT", "SGT"]

const ICON_SIZE := 192.0

static var _glyphs: Dictionary = {}
static var _icons: Dictionary = {}


static func ids() -> Array[String]:
	var list: Array[String] = []
	for id: String in POWERUPS:
		list.append(id)
	return list


static func has(id: String) -> bool:
	return POWERUPS.has(id)


static func info(id: String) -> Dictionary:
	return POWERUPS.get(id, {})


static func display_name(id: String) -> String:
	return str(POWERUPS[id]["name"]) if POWERUPS.has(id) else id.capitalize()


static func consumes_turn(id: String) -> bool:
	return bool(POWERUPS.get(id, {}).get("consumes_turn", false))


static func picks(id: String) -> Array:
	return POWERUPS.get(id, {}).get("pick", [])


static func kind(id: String) -> String:
	return str(POWERUPS.get(id, {}).get("kind", "intel"))


static func rarity(id: String) -> String:
	return str(POWERUPS.get(id, {}).get("rarity", "common"))


static func color(id: String) -> Color:
	return KIND_COLORS[kind(id)][0]


static func dark_color(id: String) -> Color:
	return KIND_COLORS[kind(id)][1]


## A card's price in credits (0 for the starter set).
static func price(id: String) -> int:
	return 0 if STARTER.has(id) or not has(id) else int(PRICES.get(rarity(id), PRICES["common"]))


## A hand of MAX_SLOTS distinct powerups dealt at random from `from` (the whole library when empty;
## Random mode, which the server deals from the cards each player owns).
static func deal(rng: RandomNumberGenerator = null, from: Array = []) -> Array[String]:
	var pool: Array[String] = []
	for id: Variant in (from if not from.is_empty() else ids()):
		if id is String and has(id) and not pool.has(id):
			pool.append(id)
	var hand: Array[String] = []
	while not pool.is_empty() and hand.size() < MAX_SLOTS:
		var i := rng.randi_range(0, pool.size() - 1) if rng else randi_range(0, pool.size() - 1)
		hand.append(pool[i])
		pool.remove_at(i)
	return hand


## "Off" / "Select" / "Random" for a mode id.
static func mode_name(mode: String) -> String:
	return {"off": "Powerups off", "select": "Select", "random": "Random"}.get(mode, "Select")


static func group_of(rank: String) -> String:
	for group: String in GROUPS:
		if rank in GROUPS[group]:
			return group
	return ""


## Card orders for the binder and the picker: by type (the library's order), A to Z, or by rarity
## (legendary first).
const SORTS := ["type", "name", "rarity"]
const SORT_LABELS := {"type": "By type", "name": "A to Z", "rarity": "By rarity"}


## `cards` in that order (SORTS); ties keep the library's order.
static func sorted(cards: Array, by: String) -> Array:
	var order := {}
	var all := ids()
	for i in all.size():
		order[all[i]] = i
	var list := cards.duplicate()
	list.sort_custom(func(a: String, b: String) -> bool:
		match by:
			"name":
				if display_name(a) != display_name(b):
					return display_name(a).naturalnocasecmp_to(display_name(b)) < 0
			"rarity":
				if rarity(a) != rarity(b):
					return RARITIES.find(rarity(a)) > RARITIES.find(rarity(b))
		return order.get(a, 0) < order.get(b, 0))
	return list


## Whether card `id` matches a search (every word, in its name, rules text, type or rarity).
static func matches(id: String, query: String) -> bool:
	if query.strip_edges() == "":
		return true
	var card := info(id)
	var text := ("%s %s %s %s" % [card.get("name", ""), card.get("desc", ""), KIND_LABELS.get(card.get("kind"), ""), card.get("rarity", "")]).to_lower()
	for word in query.to_lower().split(" ", false):
		if not text.contains(word):
			return false
	return true


## Keeps up to MAX_SLOTS distinct known ids, in order.
static func sanitize(slots: Array) -> Array[String]:
	var clean: Array[String] = []
	for id: Variant in slots:
		if id is String and POWERUPS.has(id) and not clean.has(id) and clean.size() < MAX_SLOTS:
			clean.append(id)
	return clean


## The powerup's small icon: a candy tile in its type's colour with the white glyph and ink outline
## (toasts, banners). Cards use PowerupCard with the full art.
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = _rasterise(_icon_svg(id))
	return _icons[id]


static func _icon_svg(id: String) -> String:
	if _glyphs.is_empty():
		var res: Variant = load("res://core/powerups/powerup_glyphs.json")
		_glyphs = res.data if res is JSON and res.data is Dictionary else {}
	var colors: Array = KIND_COLORS[kind(id)]
	var glyph: Dictionary = _glyphs.get(id, _glyphs.get(KIND_FALLBACK_GLYPH[kind(id)], {}))
	var paths: Array = glyph.get("paths", [])
	var outline := ""
	var shade := ""
	var fill := ""
	for d: String in paths:
		outline += '<path d="%s" fill="#1d1736" stroke="#1d1736" stroke-width="44" stroke-linejoin="round"/>' % d
		shade += '<path d="%s" fill="#1d1736" fill-opacity="0.28"/>' % d
		fill += '<path d="%s" fill="#ffffff"/>' % d
	return ('<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
		+ '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">'
		+ '<stop offset="0" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>' % [colors[0].to_html(false), colors[1].to_html(false)]
		+ '<rect x="5" y="9" width="118" height="116" rx="30" fill="#1d1736"/>'
		+ '<rect x="5" y="4" width="118" height="114" rx="30" fill="url(#g)" stroke="#1d1736" stroke-width="6"/>'
		+ '<path d="M18 30 Q18 13 35 13 L93 13 Q110 13 110 30 L110 34 Q64 52 18 34 Z" fill="#ffffff" fill-opacity="0.22"/>'
		+ '<g transform="translate(23 22) scale(0.16)">' + outline + '</g>'
		+ '<g transform="translate(23 26) scale(0.16)">' + shade + '</g>'
		+ '<g transform="translate(23 22) scale(0.16)">' + fill + '</g>'
		+ '</svg>')


static func _rasterise(svg: String) -> ImageTexture:
	var image := Image.new()
	if image.load_svg_from_string(svg, ICON_SIZE / 128.0) != OK:
		image = Image.create_empty(int(ICON_SIZE), int(ICON_SIZE), false, Image.FORMAT_RGBA8)
	image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
