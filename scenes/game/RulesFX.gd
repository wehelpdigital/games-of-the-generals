class_name RulesFX
extends Node3D
## Board-side visuals for turn timers and powerups, plus the board picking that targeted powerups
## need. Lives under Board3D (see Game3D.rules_fx()) and only reads GameSession, so it never changes
## the rules: intel markers over enemy pieces you identified, your secret Fortify shields, Decoys,
## Booby Traps, lookouts, camouflage and hidden traps (mines, quicksand, tripwires, pits), everyone's
## bunkers, roadblocks, barbed wire, floods, fires, ice patches, barrages, supply caches, Keep Out
## signs and bounties, ice on frozen pieces, sleepers, bait and provoked pieces, Smoke Screen fog,
## what the enemy knows about your pieces, and pop-ups for bounces, mines, saves, rally cries, trips,
## promotions, rank boosts, wagers, hidden and forced moves.

signal target_picked(target: Dictionary)
signal targeting_changed(prompt: String)  ## "" when targeting ends.

const MARK_Y := 1.0
const GROUP_COLORS := {"general": Color("ff5a5f"), "officer": Color("ffb703"), "enlisted": Color("27c98f"),
	"spy": Color("8b5cf6"), "flag": Color("ff4f8b")}
const PICK_PROMPTS := {
	"own_piece": "Tap one of your pieces", "enemy_piece": "Tap an enemy piece",
	"home_cell": "Tap an empty square in your 3 home rows", "half_cell": "Tap an empty square on your half",
	"back_cell": "Tap an empty square on your back row", "empty_cell": "Tap any empty square",
	"any_cell": "Tap the centre of the area to sweep",
	"column": "Tap any square of the column to flood",
	"diagonal_cell": "Tap an empty square diagonally next to it",
	"leap_cell": "Tap the empty square to jump to",
	"step_cell": "Tap an empty square next to it",
	"sprint_cell": "Tap where your Flag sprints to",
	"front_cell": "Tap an empty square on their half",
	"middle_cell": "Tap an empty square in the two middle rows",
}
## Prompts that fit one card better than its pick's.
const CARD_PROMPTS := {
	"hot_or_cold": {"any_cell": "Tap a square: is their Flag within 2 steps?"},
	"searchlight": {"column": "Tap any square of the column to light up"},
	"line_up": {"enemy_piece": "Tap two enemy pieces: the attacker first"},
	"keep_out_sign": {"half_cell": "Tap an empty square on your half for the sign"},
	"second_front": {"own_piece": "Tap the piece to send behind their lines"},
	"bounty": {"enemy_piece": "Tap the enemy piece to put a price on"},
	"demotion": {"enemy_piece": "Tap the enemy piece to demote"},
	"gauge": {"enemy_piece": "Tap the enemy piece to measure"},
	"compass": {"enemy_piece": "Tap an enemy piece to take a bearing from"},
	"tracer": {"enemy_piece": "Tap the enemy piece to tag"},
	"fatigue": {"enemy_piece": "Tap the enemy piece to wear down"},
	"lullaby": {"enemy_piece": "Tap the enemy piece to put to sleep"},
	"provoke": {"enemy_piece": "Tap an enemy piece next to one of yours"},
	"spotter": {"own_piece": "Tap the piece to post as a lookout"},
	"escort": {"own_piece": "Tap the piece next to your Captain"},
	"bait": {"own_piece": "Tap the piece to use as bait"},
	"adrenaline": {"own_piece": "Tap the piece to pump up"},
	"escape_tunnel": {"own_piece": "Tap the piece to dig a tunnel for"},
	"shove": {"own_piece": "Tap the piece that shoves", "enemy_piece": "Tap the enemy piece next to it"},
	"grappling_hook": {"own_piece": "Tap the piece that throws the hook", "enemy_piece": "Tap an enemy piece 2 to 4 squares away in line"},
	"sapper": {"own_piece": "Tap your Private to blow up", "enemy_piece": "Tap the enemy piece next to it"},
	"sharpshooter": {"own_piece": "Tap your shooter", "enemy_piece": "Tap an enemy piece 2 or 3 squares away in line"},
	"shockwave": {"any_cell": "Tap the square the shockwave starts from"},
	"barrage": {"any_cell": "Tap the centre of the area to shell"},
	"ice_patch": {"empty_cell": "Tap an empty square to ice"},
	"wildfire": {"empty_cell": "Tap an empty square to set on fire"},
	"pitfall": {"half_cell": "Tap an empty square on your half to dig the pit"},
}
## Pop-up words for a tie a card decided (clash `tie_won`).
const TIE_WORDS := {"shield_wall": "SHIELD WALL!", "generals_presence": "HOLD FAST!", "high_ground": "HIGH GROUND!",
	"last_stand": "LAST STAND!", "lucky_coin": "COIN FLIP!"}
## Pop-ups for the fifth wave's clash extras: [words, colour].
const CLASH_WORDS := {"royal_guard": ["ROYAL GUARD!", "ffbf2e"], "momentum": ["MOMENTUM! +15 s", "27c98f"],
	"valor": ["PROMOTED!", "ffbf2e"], "bounty": ["BOUNTY PAID!", "ffbf2e"], "chain_of_command": ["NEW COMMANDER!", "ffbf2e"],
	"resistance": ["RESISTANCE!", "ffbf2e"], "adrenaline": ["ADRENALINE!", "ff8a3d"], "fatigue": ["FATIGUED!", "a29bc4"],
	"colors": ["TO THE COLORS!", "ffbf2e"], "battle_plan": ["CALLED OFF!", "3ad0ff"], "bait": ["BAITED!", "ffbf2e"],
	"spoils": ["SPOILS! +1 CARD", "27c98f"], "ante": ["POT WON!", "ffbf2e"], "dead_mans_switch": ["DEAD MAN'S SWITCH!", "ff5a5f"],
	"double_cross": ["DOUBLE CROSS!", "8b5cf6"], "escaped": ["ESCAPED!", "27c98f"], "slid": ["WHEEE!", "9fe3ff"], "pit": ["PITFALL!", "c9a26b"],
	"hit_and_run": ["HIT AND RUN!", "27c98f"], "escort": ["ESCORTED!", "27c98f"], "woke": ["AWAKE!", "ffbf2e"], "cache": ["SUPPLIES!", "ffbf2e"]}
## Marks for effects on one piece, by effect type.
const PIECE_EFFECTS := ["fortify", "decoy", "freeze", "trench", "booby_trap", "overwatch", "camouflage", "bunker", "sleeper_agent",
	"bounty", "drill_sergeant", "mine_boots", "lullaby", "bait", "provoke", "tracer", "fatigue", "adrenaline", "spotter",
	"escape_tunnel", "escort"]
## War Game verdicts as tags over the enemy piece.
const WARGAME_TAGS := {"win": "WINS", "lose": "LOSES", "tie": "TIES"}

static var _rim: ImageTexture

var board: Board3D

var _fog: FogOverlay
var _mines: Dictionary = {}  # "x,y" -> Node3D (your Mine Fields and Quicksand)
var _barriers: Dictionary = {}  # "type:x,y" -> Node3D (everyone's roadblocks, barbed wire, floods)
var _targeting: Dictionary = {}  # {id, picks, step, chosen: [...]}
var _valid: Array[Vector2i] = []
var _target_marks: Array[MeshInstance3D] = []
var _target_material: StandardMaterial3D
var _chosen_material: StandardMaterial3D
var _time := 0.0
var _refresh_queued := false


func setup(game_board: Board3D) -> void:
	board = game_board
	_fog = FogOverlay.new()
	add_child(_fog)
	_target_material = _flat_material(Color(1.0, 0.8, 0.2, 0.9))
	_chosen_material = _flat_material(Color(0.3, 1.0, 0.65, 1.0))
	GameSession.rules_changed.connect(queue_refresh)
	GameSession.match_loaded.connect(func(_view: Dictionary) -> void: queue_refresh())
	GameSession.turn_changed.connect(_on_turn_changed)
	GameSession.rule_event.connect(_on_rule_event)
	GameSession.powerup_used.connect(_on_powerup_used)
	GameSession.powerup_result.connect(_on_powerup_result)
	board.animations_idle.connect(queue_refresh)
	queue_refresh()


func _process(delta: float) -> void:
	_time += delta
	var pulse := 0.6 + 0.4 * sin(_time * 5.0)
	_target_material.albedo_color.a = 0.55 + 0.45 * pulse
	for mark in _target_marks:
		var halo := mark.get_node_or_null("Halo") as Sprite3D
		if halo:
			halo.position.y = 1.0 + 0.08 * sin(_time * 4.0)
			halo.modulate.a = 0.6 + 0.4 * pulse
	for mine: Node3D in _mines.values():
		var light := mine.get_node_or_null("Light") as MeshInstance3D
		if light:
			light.visible = fmod(_time, 1.2) < 0.6


func queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


# --- Persistent markers -----------------------------------------------------------------------

func _refresh() -> void:
	_refresh_queued = false
	if board == null:
		return
	var live := GameSession.has_match() and GameSession.status() == "active"
	_fog.set_fog(live and GameSession.has_fog(), Ranks.opponent(GameSession.my_side()))
	if board.is_animating():
		return  # Pieces are mid-flight; animations_idle brings us back.
	var marks := {}  # piece id -> [{kind, ...}]
	if live:
		for entry: Dictionary in GameSession.revealed():
			_add_mark(marks, str(entry.get("piece_id")), entry)
		var fx := GameSession.effects()
		for list_name: String in ["mine", "opponent"]:
			for e: Variant in fx.get(list_name, []):
				if e is Dictionary and e.get("piece_id") != null and e.get("type") in PIECE_EFFECTS:
					_add_mark(marks, str(e["piece_id"]), {"effect": e["type"], "turns_left": e.get("turns_left")})
		var latest := {}
		for entry: Variant in GameSession.intel():
			if not entry is Dictionary:
				continue
			latest[str(entry.get("type"))] = entry
			if entry.get("type") == "wargame":
				_add_mark(marks, str(entry.get("piece_id")), {"wargame": entry.get("outcome"), "with": entry.get("rank")})
			elif entry.get("type") == "gauge":
				_add_mark(marks, str(entry.get("piece_id")), {"gauge": entry.get("higher")})
		# Your own pieces the enemy has read: the latest Counter-Surveillance, and Double Agent's names.
		if latest.has("counter_surveillance"):
			for known: Variant in latest["counter_surveillance"].get("pieces", []):
				if known is Dictionary:
					_add_mark(marks, str(known.get("piece_id")), {"exposed": _belief(known)})
		for entry: Variant in GameSession.intel():
			if entry is Dictionary and entry.get("type") == "double_agent":
				for exposed_id: Variant in entry.get("piece_ids", []):
					_add_mark(marks, str(exposed_id), {"exposed": "?"})
	for piece: Piece3D in board.pieces.values():
		_apply_marks(piece, marks.get(piece.piece_id, []))
	_refresh_mines(GameSession.my_mines() if live else [])
	_refresh_barriers(_barrier_cells() if live else {})


## What the enemy believes about one of your pieces, as a short tag word.
func _belief(known: Dictionary) -> String:
	if known.get("rank") != null:
		return Ranks.INFO.get(str(known["rank"]), {}).get("label", str(known["rank"]))
	if known.get("group") != null:
		return PowerupLibrary.GROUP_NAMES.get(str(known["group"]), "?").to_upper()
	return "FLAG?" if known.get("is_flag", false) else "NOT FLAG"


func _add_mark(marks: Dictionary, piece_id: String, mark: Dictionary) -> void:
	if not marks.has(piece_id):
		marks[piece_id] = []
	marks[piece_id].append(mark)


## Rebuilds a piece's marker node only when what it should show changed.
func _apply_marks(piece: Piece3D, list: Array) -> void:
	var signature := JSON.stringify(list)
	var holder := piece.get_node_or_null("RulesMarks") as Node3D
	if holder != null and holder.get_meta("signature", "") == signature:
		return
	if holder != null:
		holder.free()
	if list.is_empty():
		return
	holder = Node3D.new()
	holder.name = "RulesMarks"
	holder.set_meta("signature", signature)
	piece.add_child(holder)
	var rank := ""
	var group := ""
	var flag_hint: Variant = null
	var verdict := ""
	var gauge: Variant = null
	var exposed := ""
	var low_tag := 0.62  # Small tags stack upward from here.
	for mark: Dictionary in list:
		if mark.has("rank"):
			rank = str(mark["rank"])
		elif mark.has("group"):
			group = str(mark["group"])
		elif mark.has("is_flag"):
			flag_hint = bool(mark["is_flag"])
		elif mark.has("wargame"):
			verdict = "%s %s" % [str(mark.get("with", "")), WARGAME_TAGS.get(str(mark["wargame"]), "?")]
		elif mark.has("gauge"):
			gauge = bool(mark["gauge"])
		elif mark.has("exposed"):
			exposed = str(mark["exposed"]) if exposed in ["", "?"] else exposed
		var tag_text := ""
		var tag_color := AppTheme.PURPLE
		match mark.get("effect", ""):
			"fortify":
				holder.add_child(_shield())
			"freeze":
				holder.add_child(_ice())
			"decoy":
				tag_text = "DECOY"
			"trench":
				holder.add_child(_sandbags())
			"bunker":
				holder.add_child(_bunker())
			"booby_trap":
				tag_text = "RIGGED"
				tag_color = AppTheme.RED
			"overwatch":
				tag_text = "LOOKOUT"
				tag_color = AppTheme.BLUE
			"camouflage":
				tag_text = "CAMO"
				tag_color = AppTheme.MINT
			"sleeper_agent":
				tag_text = "SLEEPER"
				tag_color = AppTheme.PURPLE
			"bounty":
				tag_text = "BOUNTY"
				tag_color = AppTheme.GOLD
			"drill_sergeant":
				tag_text = "PINNED"
				tag_color = AppTheme.RED
			"mine_boots":
				tag_text = "BOOTS"
				tag_color = AppTheme.MINT
			"lullaby":
				tag_text = "ASLEEP"
				tag_color = AppTheme.BLUE
			"bait":
				tag_text = "BAIT"
				tag_color = AppTheme.GOLD
			"provoke":
				tag_text = "PROVOKED"
				tag_color = AppTheme.RED
			"tracer":
				tag_text = "TRACED"
				tag_color = AppTheme.PURPLE
			"fatigue":
				tag_text = "TIRED"
				tag_color = AppTheme.PURPLE
			"adrenaline":
				tag_text = "PUMPED"
				tag_color = AppTheme.BRONZE
			"spotter":
				tag_text = "SPOTTER"
				tag_color = AppTheme.BLUE
			"escape_tunnel":
				tag_text = "TUNNEL"
				tag_color = AppTheme.MINT
			"escort":
				tag_text = "ESCORT"
				tag_color = AppTheme.MINT
		if tag_text != "":
			holder.add_child(_tag(tag_text, tag_color, low_tag))
			low_tag += 0.2
	if rank != "":
		holder.add_child(_badge(rank))
	elif group != "":
		holder.add_child(_tag(PowerupLibrary.GROUP_NAMES.get(group, group).to_upper(), GROUP_COLORS.get(group, AppTheme.BLUE), MARK_Y))
	elif flag_hint != null:
		holder.add_child(_tag("FLAG!" if flag_hint else "NOT FLAG", AppTheme.PINK if flag_hint else AppTheme.MUTED, MARK_Y))
	if verdict != "" and rank == "":
		holder.add_child(_tag(verdict, {"WINS": AppTheme.MINT, "LOSES": AppTheme.RED}.get(verdict.get_slice(" ", 1), AppTheme.GOLD), MARK_Y + 0.28))
	if gauge != null and rank == "" and group == "":
		holder.add_child(_tag("> CPT" if gauge else "<= CPT", AppTheme.GOLD if gauge else AppTheme.MUTED, MARK_Y + (0.28 if flag_hint != null else 0.0)))
	if exposed != "":
		holder.add_child(_tag("THEY KNOW" if exposed == "?" else Lang.t("THEY SEE %s") % exposed, AppTheme.RED, MARK_Y + 0.1))


func _refresh_mines(list: Array) -> void:
	var wanted := {}
	for m: Variant in list:
		if m is Dictionary:
			wanted["%d,%d,%s" % [int(m["x"]), int(m["y"]), str(m.get("kind", "mine"))]] = Vector2i(int(m["x"]), int(m["y"]))
	for key: String in _mines.keys():
		if not wanted.has(key):
			_mines[key].queue_free()
			_mines.erase(key)
	for key: String in wanted:
		if not _mines.has(key):
			var trap := _quicksand_model() if key.ends_with("quicksand") else _tripwire_model() if key.ends_with("tripwire") \
				else _spring_model() if key.ends_with("spring") else _pit_model() if key.ends_with("pit") else _mine_model()
			trap.position = Board3D.cell_to_local(wanted[key]) + Vector3(0.0, 0.03, 0.0)
			add_child(trap)
			_mines[key] = trap


## Everyone's terrain: "type:x,y" -> cell. Barred squares (a flood covers its whole column, fires
## burn), high ground, ice, supply caches, barrage marks, and the rows a Shield Wall or Hold the Line
## covers.
func _barrier_cells() -> Dictionary:
	var cells := {}
	var fx := GameSession.effects()
	for list_name: String in ["mine", "opponent"]:
		for e: Variant in fx.get(list_name, []):
			if not e is Dictionary or not e.get("type") in ["roadblock", "barbed_wire", "flood", "high_ground", "shield_wall", "hold_the_line", "keep_out",
					"wildfire", "ice", "supply_cache", "barrage"]:
				continue
			var row_wide: bool = e["type"] in ["shield_wall", "hold_the_line"]
			var xs: Array = range(Ranks.COLS) if row_wide else [int(e.get("x", -1))]
			var ys: Array = range(Ranks.ROWS) if e["type"] == "flood" else [int(e.get("y", -1))]
			for x: int in xs:
				for y: int in ys:
					cells["%s:%d,%d" % [e["type"], x, y]] = Vector2i(x, y)
	return cells


func _refresh_barriers(wanted: Dictionary) -> void:
	for key: String in _barriers.keys():
		if not wanted.has(key):
			_barriers[key].queue_free()
			_barriers.erase(key)
	for key: String in wanted:
		if not _barriers.has(key):
			var model: Node3D
			match key.get_slice(":", 0):
				"barbed_wire":
					model = _wire_model()
				"flood":
					model = _water_model()
				"high_ground":
					model = _hill_model()
				"shield_wall":
					model = _strip_model(Color(0.3, 0.6, 1.0, 0.55))
				"hold_the_line":
					model = _strip_model(Color(1.0, 0.35, 0.3, 0.55))
				"keep_out":
					model = _sign_model()
				"wildfire":
					model = _fire_model()
				"ice":
					model = _ice_patch_model()
				"supply_cache":
					model = _crate_model()
				"barrage":
					model = _target_model()
				_:
					model = _barricade_model()
			model.position = Board3D.cell_to_local(wanted[key])
			add_child(model)
			_barriers[key] = model


# --- Targeting --------------------------------------------------------------------------------

func is_targeting() -> bool:
	return not _targeting.is_empty()


## Starts picking the targets powerup `id` needs. target_picked fires with the finished target.
func begin_targeting(id: String) -> void:
	cancel_targeting(false)
	var picks: Array = PowerupLibrary.picks(id)
	if picks.is_empty():
		target_picked.emit({})
		return
	_targeting = {"id": id, "picks": picks, "step": 0, "chosen": []}
	_show_step()


func cancel_targeting(announce := true) -> void:
	_targeting = {}
	_clear_target_marks()
	if announce:
		targeting_changed.emit("")


func _show_step() -> void:
	_clear_target_marks()
	var kind: String = _targeting["picks"][_targeting["step"]]
	_valid = _valid_cells(kind)
	for cell in _valid:
		var mark := _cell_mark(cell, _target_material)
		if kind.ends_with("piece"):
			mark.add_child(_halo())  # Pieces hide most of their square: float a ring above them too.
		_target_marks.append(mark)
	for chosen: Dictionary in _targeting["chosen"]:
		_target_marks.append(_cell_mark(chosen["cell"], _chosen_material))
	var prompt: String = CARD_PROMPTS.get(_targeting["id"], {}).get(kind, PICK_PROMPTS.get(kind, "Pick a target"))
	if _targeting["picks"].size() > 1:
		prompt += " (%d/%d)" % [_targeting["step"] + 1, _targeting["picks"].size()]
	targeting_changed.emit(prompt if not _valid.is_empty() else "Nothing to target right now")


func _valid_cells(kind: String) -> Array[Vector2i]:
	var side := GameSession.my_side()
	var cells: Array[Vector2i] = []
	var frozen := {}
	for e: Variant in GameSession.effects().get("opponent", []):
		if e is Dictionary and e.get("type") == "freeze" and e.get("piece_id") != null:
			frozen[str(e["piece_id"])] = true
	var taken := {}
	for chosen: Dictionary in _targeting.get("chosen", []):
		taken[chosen["cell"]] = true
	var id: String = _targeting.get("id", "")
	var moves_pieces: bool = id in ["swap", "teleport", "retreat", "flank", "charge", "leapfrog", "switcheroo", "colonels_command", "second_front",
		"escort"]
	# Firewall: the opponent's cards can't target an enemy piece of theirs this turn.
	var firewalled: bool = GameSession.effects().get("opponent", []).any(func(e: Variant) -> bool:
		return e is Dictionary and e.get("type") == "firewall" and str(e.get("side")) == side)
	var blocked: Array = GameSession.step_rules()["blocked"]
	var first: Piece3D = board.piece_at(_targeting["chosen"][0]["cell"]) if not _targeting.get("chosen", []).is_empty() else null
	match kind:
		"own_piece", "enemy_piece":
			for piece: Piece3D in board.pieces.values():
				var mine := piece.side == side
				if mine != (kind == "own_piece") or taken.has(piece.cell):
					continue
				if not mine and firewalled:
					continue
				if moves_pieces and frozen.has(piece.piece_id):
					continue
				if not _fits(id, piece, first, side):
					continue
				cells.append(piece.cell)
		"any_cell", "column":
			for y in Ranks.ROWS:
				for x in Ranks.COLS:
					cells.append(Vector2i(x, y))
		"step_cell":
			if first != null:
				for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var cell := first.cell + step
					if Ranks.in_bounds(cell) and board.piece_at(cell) == null and not blocked.has(cell) \
							and not (first.rank == "FLG" and cell.y == Ranks.goal_row(side)):
						cells.append(cell)
		"sprint_cell":
			var flag: Piece3D = null
			for piece: Piece3D in board.pieces.values():
				if piece.side == side and piece.rank == "FLG":
					flag = piece
			if flag != null:
				for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					for reach: int in [1, 2]:
						var cell := flag.cell + step * reach
						if not Ranks.in_bounds(cell) or board.piece_at(cell) != null or blocked.has(cell):
							break
						if cell.y != Ranks.goal_row(side):
							cells.append(cell)
		"diagonal_cell", "leap_cell":
			if first != null:
				var steps: Array = [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)] if kind == "diagonal_cell" \
					else [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]
				for step: Vector2i in steps:
					var cell := first.cell + step
					if not Ranks.in_bounds(cell) or board.piece_at(cell) != null or blocked.has(cell):
						continue
					if kind == "leap_cell" and board.piece_at(first.cell + step / 2) == null:
						continue  # Leapfrog needs a piece to jump over.
					if first.rank == "FLG" and cell.y == Ranks.goal_row(side):
						continue
					cells.append(cell)
		"front_cell":
			for y in Ranks.ROWS:
				for x in Ranks.COLS:
					var cell := Vector2i(x, y)
					if LocalArbiter.is_own_half(Ranks.opponent(side), cell) and y != Ranks.goal_row(side) and board.piece_at(cell) == null \
							and not blocked.has(cell):
						cells.append(cell)
		_:
			var mines := {}
			for m: Variant in GameSession.my_mines():
				if m is Dictionary:
					mines[Vector2i(int(m["x"]), int(m["y"]))] = true
			for y in Ranks.ROWS:
				for x in Ranks.COLS:
					var cell := Vector2i(x, y)
					if board.piece_at(cell) != null or taken.has(cell) or blocked.has(cell):
						continue
					var ok := false
					match kind:
						"empty_cell":
							ok = true
						"home_cell":
							ok = Ranks.is_home_cell(side, cell)
						"half_cell":
							# A Keep Out sign may stand over your own trap; a new trap may not.
							ok = LocalArbiter.is_own_half(side, cell) and (id == "keep_out_sign" or not mines.has(cell)) \
								and not (id == "keep_out_sign" and _signed(cell))
						"back_cell":
							ok = y == LocalArbiter.back_row(side)
						"middle_cell":
							ok = LocalArbiter.is_middle_row(y) and not _cached(cell)
					if ok:
						cells.append(cell)
	return cells


## Whether a Supply Cache already sits on that square.
func _cached(cell: Vector2i) -> bool:
	var fx := GameSession.effects()
	return (fx.get("mine", []) + fx.get("opponent", [])).any(func(e: Variant) -> bool:
		return e is Dictionary and e.get("type") == "supply_cache" and int(e.get("x", -1)) == cell.x and int(e.get("y", -1)) == cell.y)


## Whether a Keep Out sign already stands on that square.
func _signed(cell: Vector2i) -> bool:
	return GameSession.effects().get("mine", []).any(func(e: Variant) -> bool:
		return e is Dictionary and e.get("type") == "keep_out" and int(e.get("x", -1)) == cell.x and int(e.get("y", -1)) == cell.y)


## Whether `piece` is a sensible pick for card `id` (`first` is the piece picked before, if any).
func _fits(id: String, piece: Piece3D, first: Piece3D, side: String) -> bool:
	match id:
		"second_front":
			return piece.rank != "FLG"
		"bounty":
			return not GameSession.effects().get("mine", []).any(func(e: Variant) -> bool:
				return e is Dictionary and e.get("type") == "bounty" and str(e.get("piece_id")) == piece.piece_id)
		"promotion":
			return piece.rank == "PVT"  # Only Privates can be promoted.
		"commission":
			return PowerupLibrary.COMMISSION.has(piece.rank)
		"decoy_flag", "charge":
			return piece.rank != "FLG"
		"interrogation":
			return _touches_mine(piece.cell, side)  # Only enemies standing next to one of yours.
		"flank", "leapfrog":
			return first != null or _has_hop(piece, id == "leapfrog")
		"gambit":
			return piece.rank == "PVT" and _touches(piece.cell, Ranks.opponent(side))
		"colonels_command":
			if first == null:
				return board.pieces.values().any(func(other: Piece3D) -> bool:
					return other.side == side and other.rank == "COL" and (other.cell - piece.cell).abs().x + (other.cell - piece.cell).abs().y == 1)
		"switcheroo":
			if piece.cell.y in [0, Ranks.ROWS - 1]:
				return false  # Off the back rows.
			return first == null or (first.cell - piece.cell).abs().x + (first.cell - piece.cell).abs().y == 1
		"tornado":
			if piece.cell.y in [0, Ranks.ROWS - 1]:
				return false  # Off the back rows.
			return first == null or (first.cell - piece.cell).abs().x + (first.cell - piece.cell).abs().y == 1
		"shell_game":
			return first == null or ((first.cell - piece.cell).abs().x + (first.cell - piece.cell).abs().y == 1 and first.rank != piece.rank)
		"provoke":
			return _touches_mine(piece.cell, side)  # Only enemies standing next to one of yours.
		"escort":
			return piece.rank != "FLG" and _touches_rank(piece.cell, side, "CPT")
		"adrenaline":
			return not piece.rank in ["SPY", "FLG"]
		"shove":
			if first == null:
				return _touches(piece.cell, Ranks.opponent(side))
			return _steps_apart(first.cell, piece.cell) == 1 and _open_landing(piece.cell * 2 - first.cell, side)
		"sapper":
			if first == null:
				return piece.rank == "PVT" and _touches(piece.cell, Ranks.opponent(side))
			return _steps_apart(first.cell, piece.cell) == 1
		"grappling_hook", "sharpshooter":
			if first == null:
				return true
			var reach := PowerupLibrary.GRAPPLE_RANGE if id == "grappling_hook" else PowerupLibrary.SHARPSHOOTER_RANGE
			var step := _clear_line(first.cell, piece.cell, reach)
			return step != Vector2i.ZERO and (id == "sharpshooter" or _open_landing(first.cell + step, side))
	return true


func _steps_apart(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## The unit step from `from` toward `to` when they share a row or column 2 to `reach` squares apart
## with only empty, open squares between (Grappling Hook, Sharpshooter); zero otherwise.
func _clear_line(from: Vector2i, to: Vector2i, reach: int) -> Vector2i:
	var delta := to - from
	var distance := absi(delta.x) + absi(delta.y)
	if (delta.x != 0 and delta.y != 0) or distance < 2 or distance > reach:
		return Vector2i.ZERO
	var step := Vector2i(signi(delta.x), signi(delta.y))
	var blocked: Array = GameSession.step_rules()["blocked"]
	for i in range(1, distance):
		if board.piece_at(from + step * i) != null or blocked.has(from + step * i):
			return Vector2i.ZERO
	return step


## Where your card may put an enemy piece (Shove, Grappling Hook): an empty, open square off your back
## row.
func _open_landing(cell: Vector2i, side: String) -> bool:
	return Ranks.in_bounds(cell) and cell.y != LocalArbiter.back_row(side) and board.piece_at(cell) == null \
		and not GameSession.step_rules()["blocked"].has(cell)


func _touches_rank(cell: Vector2i, side: String, rank: String) -> bool:
	for n in Ranks.neighbors(cell):
		var piece := board.piece_at(n)
		if piece != null and piece.side == side and piece.rank == rank:
			return true
	return false


## Whether Flank (diagonal) or Leapfrog (over a neighbour) has somewhere to take this piece.
func _has_hop(piece: Piece3D, leap: bool) -> bool:
	var blocked: Array = GameSession.step_rules()["blocked"]
	var steps: Array = [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)] if leap \
		else [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	for step: Vector2i in steps:
		var cell := piece.cell + step
		if Ranks.in_bounds(cell) and board.piece_at(cell) == null and not blocked.has(cell) \
				and (not leap or board.piece_at(piece.cell + step / 2) != null):
			return true
	return false


func _touches(cell: Vector2i, side: String) -> bool:
	return _touches_mine(cell, side)


func _touches_mine(cell: Vector2i, side: String) -> bool:
	for n in Ranks.neighbors(cell):
		var piece := board.piece_at(n)
		if piece != null and piece.side == side:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _targeting.is_empty():
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		cancel_targeting()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		if event.button_index == MOUSE_BUTTON_RIGHT:
			cancel_targeting()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_pick(_cell_under(event.position))


func _pick(cell: Vector2i) -> void:
	if not cell in _valid:
		return
	var piece := board.piece_at(cell)
	_targeting["chosen"].append({"cell": cell, "piece_id": piece.piece_id if piece else ""})
	_targeting["step"] += 1
	if _targeting["step"] < _targeting["picks"].size():
		_show_step()
		return
	var target := {}
	var chosen: Array = _targeting["chosen"]
	match str(_targeting["id"]):
		"swap", "wargame", "tornado", "shell_game", "switcheroo", "line_up", "shove", "grappling_hook", "sapper", "sharpshooter":
			target = {"piece_ids": [chosen[0]["piece_id"], chosen[1]["piece_id"]]}
		"teleport", "flank", "leapfrog", "colonels_command", "second_front":
			target = {"piece_id": chosen[0]["piece_id"], "x": chosen[1]["cell"].x, "y": chosen[1]["cell"].y}
		_:
			var last: Dictionary = chosen[0]
			var wants_cell: bool = _targeting["picks"][0].ends_with("cell")
			target = {"x": last["cell"].x, "y": last["cell"].y} if wants_cell or last["piece_id"] == "" else {"piece_id": last["piece_id"]}
	cancel_targeting()
	target_picked.emit(target)


## The board square under the pointer: a piece's plaque first (it stands above its square), then
## the board plane.
func _cell_under(screen_pos: Vector2) -> Vector2i:
	var cam := board.camera if board.camera != null else get_viewport().get_camera_3d()
	if cam == null:
		return Board3D.NO_CELL
	var from := cam.project_ray_origin(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(from, from + cam.project_ray_normal(screen_pos) * 200.0, Piece3D.PICK_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit["collider"] != null and hit["collider"].has_meta("piece"):
		var piece: Piece3D = hit["collider"].get_meta("piece")
		if is_instance_valid(piece) and board.pieces.has(piece.piece_id):
			return piece.cell
	var inverse := board.global_transform.affine_inverse()
	var origin := inverse * from
	var direction := (inverse.basis * cam.project_ray_normal(screen_pos)).normalized()
	var point: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
	if point == null:
		return Board3D.NO_CELL
	var cell := Board3D.local_to_cell(point)
	return cell if Ranks.in_bounds(cell) else Board3D.NO_CELL


func _clear_target_marks() -> void:
	for mark in _target_marks:
		mark.queue_free()
	_target_marks.clear()
	_valid.clear()


func _on_turn_changed() -> void:
	if not GameSession.is_my_turn() and is_targeting():
		cancel_targeting()


# --- One-off moments --------------------------------------------------------------------------

func _on_rule_event(event: Dictionary) -> void:
	await _after_board()
	if board == null:
		return
	var cell := _cell_of(event.get("cell"))
	match str(event.get("kind")):
		"bounce":
			_ring_burst(cell, Color(0.4, 0.9, 1.0))
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.1, 0), "BLOCKED!", Color("3ad0ff"))
		"mine":
			_explosion(cell)
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.2, 0), "SAVED!" if event.get("saved") else "BOOM!", AppTheme.RED)
			board.clash_impact.emit(0.9)
		"saved":
			for id: Variant in event.get("piece_ids", []):
				var piece: Piece3D = board.pieces.get(str(id))
				if piece:
					_ring_burst(piece.cell, Color(1.0, 0.95, 0.5))
					_pop(piece.position + Vector3(0, 1.2, 0), "SECOND CHANCE!", AppTheme.MINT)
		"rally":
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.3, 0) if cell != Board3D.NO_CELL else Vector3(0, 1.4, 0), "RALLY CRY!", AppTheme.GOLD)
		"trench":
			_ring_burst(cell, Color("c9a26b"))
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.3, 0) if cell != Board3D.NO_CELL else Vector3(0, 1.4, 0), "DUG IN!", Color("e3c08a"))
		"quicksand":
			_ring_burst(cell, Color("d9b26a"))
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.2, 0), "STUCK!", Color("f0c674"))
		"tripwire":
			_ring_burst(cell, AppTheme.PURPLE)
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.2, 0), "SPOTTED!", AppTheme.PURPLE)
		"spring":
			_ring_burst(cell, AppTheme.MINT)
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.2, 0), "BOING!", AppTheme.MINT)
		"tie_won":
			_ring_burst(cell, AppTheme.GOLD)
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.3, 0) if cell != Board3D.NO_CELL else Vector3(0, 1.4, 0),
				TIE_WORDS.get(str(event.get("cause")), "TIE WON!"), AppTheme.GOLD)
		"vengeance":
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.5, 0) if cell != Board3D.NO_CELL else Vector3(0, 1.4, 0), "VENGEANCE!", AppTheme.RED)
		"royal_guard", "momentum", "valor", "bounty", "chain_of_command", "resistance", "adrenaline", "fatigue", "colors", "battle_plan", "bait", "spoils", "ante", "dead_mans_switch", "double_cross", "slid", "pit", "hit_and_run", "escort", "cache":
			var words: Array = CLASH_WORDS[str(event["kind"])]
			_ring_burst(cell, Color(words[1]))
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.6, 0) if cell != Board3D.NO_CELL else Vector3(0, 1.4, 0), words[0], Color(words[1]))
		"double_or_nothing":
			var won := str(event.get("result")) == "won"
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.6, 0) if cell != Board3D.NO_CELL else Vector3(0, 1.4, 0),
				{"won": "DOUBLE! +2 CARDS", "lost": "NOTHING! -1 CARD"}.get(str(event.get("result")), "PUSH!"), AppTheme.MINT if won else AppTheme.RED)
		"escaped", "woke":
			var words: Array = CLASH_WORDS[str(event["kind"])]
			for id: Variant in event.get("piece_ids", []):
				var piece: Piece3D = board.pieces.get(str(id))
				if piece:
					_ring_burst(piece.cell, Color(words[1]))
					_pop(piece.position + Vector3(0, 1.2, 0), words[0], Color(words[1]))
		"overwatch":
			_ring_burst(cell, AppTheme.BLUE)
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.2, 0) if cell != Board3D.NO_CELL else Vector3(0, 1.4, 0), "CAUGHT!", Color("5fc8ff"))
		"morale":
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.3, 0) if cell != Board3D.NO_CELL else Vector3(0, 1.4, 0), "MORALE!", AppTheme.GOLD)
		"booby_trap":
			if cell != Board3D.NO_CELL:
				_explosion(cell)
			_pop(Board3D.cell_to_local(cell) + Vector3(0, 1.3, 0) if cell != Board3D.NO_CELL else Vector3(0, 1.4, 0), "BOOBY TRAP!", AppTheme.RED)
			board.clash_impact.emit(0.8)
		"hidden":
			_smoke_puff(Ranks.opponent(GameSession.my_side()) if str(event.get("side")) != GameSession.my_side() else GameSession.my_side())
			_pop(Vector3(0, 1.4, 0), "HIDDEN MOVE", AppTheme.PURPLE)
		"auto":
			if event.get("last_second", false):
				_pop(Vector3(0, 1.4, 0), "LAST SECOND!", AppTheme.MINT)
			else:
				_pop(Vector3(0, 1.4, 0), "CHAOS!" if event.get("chaos") else "TIME UP!", AppTheme.PURPLE if event.get("chaos") else AppTheme.RED)
		"pass":
			_pop(Vector3(0, 1.4, 0), "TURN PASSED", AppTheme.MUTED)


func _on_powerup_used(event: Dictionary) -> void:
	if board == null:
		return
	var side := str(event.get("side", ""))
	var near := Board3D.cell_to_local(Vector2i(4, 1 if side == Ranks.WHITE else Ranks.ROWS - 2))
	if event.get("countered", false):
		_pop(near + Vector3(0, 1.5, 0), "COUNTERED!", AppTheme.PINK)
	var icon := Sprite3D.new()
	icon.texture = PowerupLibrary.icon(str(event.get("id", "")))
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.render_priority = 10
	icon.pixel_size = 1.1 / PowerupLibrary.ICON_SIZE
	icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.position = near + Vector3(0, 0.8, 0)
	icon.scale = Vector3.ONE * 0.2
	add_child(icon)
	var t := icon.create_tween()
	t.tween_property(icon, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(icon, "position:y", near.y + 1.6, 1.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(icon, "modulate:a", 0.0, 0.4)
	t.tween_callback(icon.queue_free)
	# Board-changing powerups land after the board catches up.
	var public: Dictionary = event.get("public", {}) if event.get("public") is Dictionary else {}
	var spots := _public_spots(str(event.get("id")), public)
	if not spots.is_empty():
		await _after_board()
		for spot: Vector2i in spots:
			_ring_burst(spot, PowerupLibrary.color(str(event["id"])))
	if str(event.get("id")) == "earthquake" or str(public.get("played", "")) == "earthquake":
		board.clash_impact.emit(1.0)
		_pop(Vector3(0, 1.4, 0), "EARTHQUAKE!", AppTheme.BRONZE)


## The squares a public powerup result points at (where pieces moved, what got barred).
func _public_spots(id: String, public: Dictionary) -> Array[Vector2i]:
	var spots: Array = []
	match id:
		"freeze", "bunker", "bounty", "demotion", "lullaby", "provoke", "bait", "rally_to_the_colors", "escort", "sharpshooter":
			var piece: Piece3D = board.pieces.get(str(public.get("piece_id", "")))
			if piece:
				spots.append(piece.cell)
		"shove", "grappling_hook":
			spots.append(_cell_of(public.get("to")))
		"supply_cache", "ice_patch", "barrage", "wildfire":
			spots.append(_cell_of(public))
		"pincer":
			for frozen_id: Variant in public.get("piece_ids", []):
				var frozen: Piece3D = board.pieces.get(str(frozen_id))
				if frozen:
					spots.append(frozen.cell)
		"teleport", "retreat", "flank", "charge", "leapfrog", "rewind", "flag_sprint", "colonels_command", "second_front":
			spots.append(_cell_of(public.get("to")))
		"high_ground", "demolition", "minesweeper", "keep_out_sign":
			spots.append(_cell_of(public))
		"blizzard", "drill_sergeant", "last_gasp", "high_stakes", "double_agent":
			for frozen_id: Variant in public.get("piece_ids", []):
				var frozen: Piece3D = board.pieces.get(str(frozen_id))
				if frozen:
					spots.append(frozen.cell)
		"rally_the_fallen", "prisoner_exchange":
			for entry: Variant in public.get("pieces", []):
				spots.append(_cell_of(entry))
		"searchlight":
			# The column of the player's half that was lit (their half is the far side for the viewer).
			for y in Ranks.ROWS:
				if not LocalArbiter.is_own_half(GameSession.my_side(), Vector2i(int(public.get("x", -1)), y)):
					spots.append(Vector2i(int(public.get("x", -1)), y))
		"reinforcement", "field_medic", "mutiny":
			spots.append(_cell_of(public.get("piece")))
		"roadblock":
			spots.append(_cell_of(public))
		"swap", "tornado", "formation", "switcheroo", "human_wave", "shockwave":
			for entry: Variant in public.get("pieces", []):
				if entry is Dictionary:
					spots.append(_cell_of(entry.get("to", entry)))
		"barbed_wire":
			for entry: Variant in public.get("cells", []):
				spots.append(_cell_of(entry))
		"flood":
			for y in Ranks.ROWS:
				spots.append(Vector2i(int(public.get("x", -1)), y))
		"wildcard", "echo", "copycat":
			var inner: Dictionary = public.get("result", {}) if public.get("result") is Dictionary else {}
			return _public_spots(str(public.get("played", "")), inner)
	var valid: Array[Vector2i] = []
	for cell: Vector2i in spots:
		if cell != Board3D.NO_CELL and Ranks.in_bounds(cell):
			valid.append(cell)
	return valid


func _on_powerup_result(result: Dictionary) -> void:
	var private: Dictionary = result.get("private", {}) if result.get("private") is Dictionary else {}
	var spots: Array = []
	if private.get("piece_id") != null:
		spots.append(str(private["piece_id"]))
	for entry: Variant in private.get("pieces", []):
		if entry is Dictionary:
			spots.append(str(entry.get("piece_id", entry.get("id", ""))))
	for piece_id: Variant in private.get("piece_ids", []):
		spots.append(str(piece_id))
	await _after_board()
	if board == null:
		return
	for id: String in spots:
		var piece: Piece3D = board.pieces.get(id)
		if piece:
			_ring_burst(piece.cell, PowerupLibrary.color(str(result.get("id", ""))))
	if private.get("x") != null and str(result.get("id")) == "flag_hunter":
		var x := int(private["x"])
		for y in Ranks.ROWS:
			if not LocalArbiter.is_own_half(GameSession.my_side(), Vector2i(x, y)):
				_ring_burst(Vector2i(x, y), AppTheme.PINK)
	if str(result.get("id")) in ["satellite_scan", "radar_sweep"] and private.get("x") != null:
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				_ring_burst(Vector2i(int(private["x"]) + dx, int(private["y"]) + dy), PowerupLibrary.color(str(result["id"])))
	for mine: Variant in private.get("mines", []):
		_ring_burst(_cell_of(mine), AppTheme.RED)
	if str(result.get("id")) == "hot_or_cold" and private.get("x") != null:
		var centre := Vector2i(int(private["x"]), int(private["y"]))
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				if absi(dx) + absi(dy) <= PowerupLibrary.HOT_OR_COLD_RANGE:
					_ring_burst(centre + Vector2i(dx, dy), AppTheme.RED if private.get("hot", false) else AppTheme.BLUE)
	if str(result.get("id")) == "searchlight" and private.get("x") != null:
		for y in Ranks.ROWS:
			if LocalArbiter.is_own_half(GameSession.my_side(), Vector2i(int(private["x"]), y)):
				_ring_burst(Vector2i(int(private["x"]), y), AppTheme.YELLOW)
	if str(result.get("id")) == "keep_out_sign" and private.get("x") != null:
		_ring_burst(_cell_of(private), AppTheme.YELLOW)
	queue_refresh()


func _after_board() -> void:
	await get_tree().process_frame
	if board != null and board.is_animating():
		await board.animations_idle


# --- Little 3D builders -----------------------------------------------------------------------

func _badge(rank: String) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = PieceIcons.badge_or_mystery(rank)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.render_priority = 6
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.pixel_size = 0.5 / float(sprite.texture.get_width()) if sprite.texture else 0.002
	sprite.position.y = MARK_Y
	var bob := sprite.create_tween().set_loops()
	bob.tween_property(sprite, "position:y", MARK_Y + 0.08, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(sprite, "position:y", MARK_Y, 0.9).set_trans(Tween.TRANS_SINE)
	return sprite


func _tag(text: String, color: Color, height: float) -> Label3D:
	var label := _label(text, color, 34)
	label.position.y = height
	return label


func _label(text: String, color: Color, size: int) -> Label3D:
	var label := Label3D.new()
	label.text = text
	if PowerupLibrary.GROUP_NAMES.values().any(func(group: String) -> bool: return group.to_upper() == text):
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # A rank group stays English, as in the cards' words.
	label.font = AppTheme.heading_font()
	label.font_size = size
	label.outline_size = 12
	label.modulate = color
	label.outline_modulate = AppTheme.INK
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 7
	label.outline_render_priority = 6
	return label


func _shield() -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 0.55
	sphere.height = 0.9
	sphere.radial_segments = 24
	sphere.rings = 12
	var bubble := MeshInstance3D.new()
	bubble.mesh = sphere
	bubble.position.y = 0.3
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.35, 0.85, 1.0, 0.4)
	m.rim_enabled = false
	m.cull_mode = BaseMaterial3D.CULL_BACK
	bubble.material_override = m
	var t := bubble.create_tween().set_loops()
	t.tween_property(m, "albedo_color:a", 0.6, 0.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(m, "albedo_color:a", 0.35, 0.8).set_trans(Tween.TRANS_SINE)
	return bubble


func _ice() -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 0.62, 0.9)
	var ice := MeshInstance3D.new()
	ice.mesh = box
	ice.position.y = 0.3
	ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72, 0.92, 1.0, 0.45)
	ice.material_override = m
	var flakes := _label("ICE", Color(0.85, 0.97, 1.0), 40)
	flakes.position.y = 0.72
	ice.add_child(flakes)
	return ice


func _mine_model() -> Node3D:
	var root := Node3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.2
	disc.bottom_radius = 0.24
	disc.height = 0.08
	var body := MeshInstance3D.new()
	body.mesh = disc
	body.position.y = 0.04
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("2b2840")
	dark.roughness = 0.6
	body.material_override = dark
	root.add_child(body)
	var bulb := SphereMesh.new()
	bulb.radius = 0.06
	bulb.height = 0.12
	var light := MeshInstance3D.new()
	light.name = "Light"
	light.mesh = bulb
	light.position.y = 0.1
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(1.0, 0.2, 0.25)
	light.material_override = red
	root.add_child(light)
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.8, 0.8)
	ring.mesh = plane
	ring.position.y = 0.012
	ring.material_override = FxTextures.decal_material("glow_ring", Color(0.95, 0.15, 0.2, 0.85), false)
	root.add_child(ring)
	var tag := _label("MINE", AppTheme.RED, 26)
	tag.position.y = 0.45
	root.add_child(tag)
	return root


## Quicksand: a swirl of golden sand only its owner sees.
func _quicksand_model() -> Node3D:
	var root := Node3D.new()
	var pit := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.9, 0.9)
	pit.mesh = plane
	pit.position.y = 0.012
	pit.material_override = FxTextures.decal_material("glow_ring", Color(0.95, 0.75, 0.35, 0.9), false)
	root.add_child(pit)
	var sand := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.34
	disc.bottom_radius = 0.36
	disc.height = 0.02
	sand.mesh = disc
	sand.position.y = 0.02
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d9b26a")
	m.roughness = 1.0
	sand.material_override = m
	root.add_child(sand)
	var spin := sand.create_tween().set_loops()
	spin.tween_property(sand, "rotation:y", TAU, 3.0).from(0.0)
	var tag := _label("SAND", Color("f0c674"), 26)
	tag.position.y = 0.45
	root.add_child(tag)
	return root


## Roadblock: striped barrier planks on two posts; both players see it.
func _barricade_model() -> Node3D:
	var root := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("8a5a35")
	var stripe := StandardMaterial3D.new()
	stripe.albedo_color = Color("ff5a5f")
	for side_x: float in [-0.32, 0.32]:
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.08, 0.5, 0.08)
		post.mesh = post_mesh
		post.material_override = wood
		post.position = Vector3(side_x, 0.25, 0.0)
		root.add_child(post)
	for i in 2:
		var plank := MeshInstance3D.new()
		var plank_mesh := BoxMesh.new()
		plank_mesh.size = Vector3(0.82, 0.1, 0.05)
		plank.mesh = plank_mesh
		plank.material_override = stripe if i == 0 else wood
		plank.position = Vector3(0.0, 0.22 + i * 0.18, 0.0)
		plank.rotation.z = 0.12 if i == 0 else -0.12
		root.add_child(plank)
	for child in root.get_children():
		(child as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## Trench: a ring of sandbags around a dug-in piece.
func _sandbags() -> Node3D:
	var ring := Node3D.new()
	var burlap := StandardMaterial3D.new()
	burlap.albedo_color = Color("c9a26b")
	burlap.roughness = 1.0
	for i in 8:
		var bag := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.07
		capsule.height = 0.26
		bag.mesh = capsule
		bag.material_override = burlap
		var angle := TAU * i / 8.0
		bag.position = Vector3(cos(angle) * 0.46, 0.06, sin(angle) * 0.46)
		bag.rotation = Vector3(0.0, -angle, PI / 2.0)
		bag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.add_child(bag)
	return ring


## Bunker: a low concrete dome over the piece; both players see it.
func _bunker() -> Node3D:
	var root := Node3D.new()
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color("9aa0a6")
	concrete.roughness = 0.95
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 0.5
	sphere.is_hemisphere = true
	dome.mesh = sphere
	dome.scale = Vector3(1.0, 0.9, 1.0)
	var glass := concrete.duplicate() as StandardMaterial3D
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.62, 0.65, 0.68, 0.45)
	dome.material_override = glass
	root.add_child(dome)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.54
	ring.mesh = torus
	ring.material_override = concrete
	ring.position.y = 0.04
	root.add_child(ring)
	for child in root.get_children():
		(child as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tag := _label("BUNKER", Color("d6dbe0"), 24)
	tag.position.y = 0.78
	root.add_child(tag)
	return root


## Tripwire: a thin wire strung between two pegs, only its owner sees it.
func _tripwire_model() -> Node3D:
	var root := Node3D.new()
	var peg_material := StandardMaterial3D.new()
	peg_material.albedo_color = Color("6b4a2f")
	for side_x: float in [-0.3, 0.3]:
		var peg := MeshInstance3D.new()
		var post := CylinderMesh.new()
		post.top_radius = 0.025
		post.bottom_radius = 0.03
		post.height = 0.16
		peg.mesh = post
		peg.material_override = peg_material
		peg.position = Vector3(side_x, 0.08, 0.0)
		root.add_child(peg)
	var wire := MeshInstance3D.new()
	var line := BoxMesh.new()
	line.size = Vector3(0.6, 0.012, 0.012)
	wire.mesh = line
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color("d9c9ff")
	wire.material_override = shine
	wire.position.y = 0.12
	root.add_child(wire)
	var glow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.8, 0.8)
	glow.mesh = plane
	glow.position.y = 0.012
	glow.material_override = FxTextures.decal_material("glow_ring", Color(0.7, 0.45, 1.0, 0.8), false)
	root.add_child(glow)
	var tag := _label("WIRE", AppTheme.PURPLE, 26)
	tag.position.y = 0.45
	root.add_child(tag)
	return root


## Barbed Wire: two short posts with coils of wire between them; both players see it.
func _wire_model() -> Node3D:
	var root := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("aab3bd")
	steel.metallic = 0.5
	steel.roughness = 0.35
	for side_x: float in [-0.36, 0.36]:
		var post := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.07, 0.5, 0.07)
		post.mesh = box
		post.material_override = steel
		post.position = Vector3(side_x, 0.25, 0.0)
		root.add_child(post)
	for i in 4:
		var coil := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.13
		torus.outer_radius = 0.17
		coil.mesh = torus
		coil.material_override = steel
		coil.position = Vector3(-0.27 + i * 0.18, 0.24, 0.0)
		coil.rotation = Vector3(0.0, 0.0, PI / 2.0)
		root.add_child(coil)
	for child in root.get_children():
		(child as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## Spring Trap: a coiled spring on a plate, only its owner sees it.
func _spring_model() -> Node3D:
	var root := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("9be7c4")
	steel.metallic = 0.4
	steel.roughness = 0.3
	for i in 4:
		var coil := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.12
		torus.outer_radius = 0.16
		coil.mesh = torus
		coil.material_override = steel
		coil.position.y = 0.05 + i * 0.06
		coil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(coil)
	var tag := _label("SPRING", AppTheme.MINT, 26)
	tag.position.y = 0.5
	root.add_child(tag)
	return root


## High Ground: a grassy mound with a pennant; both players see it.
func _hill_model() -> Node3D:
	var root := Node3D.new()
	var mound := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.42
	sphere.height = 0.24
	sphere.is_hemisphere = true
	mound.mesh = sphere
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.45, 0.78, 0.38, 0.75)
	grass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mound.material_override = grass
	mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mound)
	var pole := MeshInstance3D.new()
	var stick := BoxMesh.new()
	stick.size = Vector3(0.03, 0.5, 0.03)
	pole.mesh = stick
	pole.position = Vector3(0.36, 0.25, -0.36)
	root.add_child(pole)
	var pennant := MeshInstance3D.new()
	var cloth := BoxMesh.new()
	cloth.size = Vector3(0.18, 0.12, 0.01)
	pennant.mesh = cloth
	pennant.position = Vector3(0.45, 0.44, -0.36)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("ffcf3f")
	pennant.material_override = red
	root.add_child(pennant)
	return root


## Keep Out sign: a little post with a yellow board; both players see it (and wonder what's under it).
func _sign_model() -> Node3D:
	var root := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("7a5232")
	var post := MeshInstance3D.new()
	var stick := BoxMesh.new()
	stick.size = Vector3(0.05, 0.42, 0.05)
	post.mesh = stick
	post.material_override = wood
	post.position = Vector3(0.0, 0.21, 0.28)
	root.add_child(post)
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(0.46, 0.24, 0.03)
	var plate := MeshInstance3D.new()
	plate.mesh = board_mesh
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color("ffcf3f")
	plate.material_override = yellow
	plate.position = Vector3(0.0, 0.42, 0.28)
	root.add_child(plate)
	for child in root.get_children():
		(child as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var words := _label("KEEP OUT", AppTheme.INK, 22)
	words.modulate = Color("ffcf3f")
	words.position = Vector3(0.0, 0.66, 0.28)
	root.add_child(words)
	return root


## Pitfall: a dark hole only its owner sees.
func _pit_model() -> Node3D:
	var root := Node3D.new()
	var hole := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.3
	disc.bottom_radius = 0.3
	disc.height = 0.01
	hole.mesh = disc
	hole.position.y = 0.015
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0.12, 0.08, 0.05, 0.85)
	hole.material_override = dark
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hole)
	var tag := _label("PIT", Color("c9a26b"), 26)
	tag.position.y = 0.45
	root.add_child(tag)
	return root


## Wildfire: a flickering flame on a burning square; both players see it.
func _fire_model() -> Node3D:
	var root := Node3D.new()
	var flame := CPUParticles3D.new()
	flame.amount = 18
	flame.lifetime = 0.7
	var quad := QuadMesh.new()
	quad.material = FxTextures.particle_material("puff")
	flame.mesh = quad
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flame.emission_box_extents = Vector3(0.3, 0.02, 0.3)
	flame.direction = Vector3.UP
	flame.spread = 12.0
	flame.initial_velocity_min = 0.5
	flame.initial_velocity_max = 1.0
	flame.gravity = Vector3.ZERO
	flame.scale_amount_min = 0.25
	flame.scale_amount_max = 0.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.85, 0.3, 0.9))
	ramp.add_point(0.4, Color(1.0, 0.4, 0.12, 0.8))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.35, 0.3, 0.3, 0.0))
	flame.color_ramp = ramp
	root.add_child(flame)
	root.add_child(_strip_model(Color(1.0, 0.45, 0.15, 0.5)))
	return root


## Ice Patch: a pale sheen over the square; both players see it.
func _ice_patch_model() -> Node3D:
	var sheet := _strip_model(Color(0.72, 0.92, 1.0, 0.6))
	var words := _label("ICE", Color(0.85, 0.97, 1.0), 26)
	words.position.y = 0.3
	sheet.add_child(words)
	return sheet


## Supply Cache: a little crate; both players see it.
func _crate_model() -> Node3D:
	var root := Node3D.new()
	var crate := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.42, 0.3, 0.42)
	crate.mesh = box
	crate.position.y = 0.15
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("b07a45")
	crate.material_override = wood
	crate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(crate)
	var words := _label("CACHE", AppTheme.GOLD, 24)
	words.position.y = 0.55
	root.add_child(words)
	return root


## Barrage: a red target over the 3x3 area where the shells will land; both players see it.
func _target_model() -> Node3D:
	var root := Node3D.new()
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(Board3D.TILE * 2.8, Board3D.TILE * 2.8)
	ring.mesh = plane
	ring.position.y = 0.05
	ring.material_override = FxTextures.decal_material("glow_ring", Color(1.0, 0.25, 0.2, 0.95), false)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	var area := _strip_model(Color(1.0, 0.25, 0.2, 0.28))
	area.scale = Vector3(3.0, 1.0, 3.0)
	root.add_child(area)
	var words := _label("BARRAGE", AppTheme.RED, 26)
	words.position.y = 0.9
	root.add_child(words)
	return root


## Shield Wall and Hold the Line: a tinted strip along each square of the row; both players see it.
func _strip_model(color: Color) -> Node3D:
	var strip := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(Board3D.TILE, Board3D.TILE * 0.9)
	strip.mesh = plane
	strip.position.y = 0.03
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	strip.material_override = m
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return strip


## Flood: a sheet of rippling water over the square; both players see it.
func _water_model() -> Node3D:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(Board3D.TILE, Board3D.TILE)
	water.mesh = plane
	water.position.y = 0.035
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.25, 0.6, 1.0, 0.45)
	water.material_override = m
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t := water.create_tween().set_loops()
	t.tween_property(m, "albedo_color:a", 0.62, 1.1).set_trans(Tween.TRANS_SINE)
	t.tween_property(m, "albedo_color:a", 0.4, 1.1).set_trans(Tween.TRANS_SINE)
	return water


func _cell_mark(cell: Vector2i, material: StandardMaterial3D) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(Board3D.TILE - Board3D.TILE_GAP + 0.04, Board3D.TILE - Board3D.TILE_GAP + 0.04)
	var mark := MeshInstance3D.new()
	mark.mesh = plane
	mark.material_override = material
	mark.position = Board3D.cell_to_local(cell) + Vector3(0, 0.02, 0)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	return mark


func _flat_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _rim_texture()
	m.albedo_color = color
	m.render_priority = 2
	return m


## Rounded-square highlight like the board's move markers: a bright rim around a light fill.
static func _rim_texture() -> ImageTexture:
	if _rim != null:
		return _rim
	const SIZE := 128
	const RADIUS := 26.0
	const RIM := 12.0
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var half := SIZE * 0.5
	var box := half - 3.0 - RADIUS
	for y in SIZE:
		for x in SIZE:
			var q := Vector2(absf(x + 0.5 - half) - box, absf(y + 0.5 - half) - box)
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - RADIUS
			var alpha := lerpf(0.25, 1.0, smoothstep(-RIM - 2.0, -RIM + 1.0, d)) * (1.0 - smoothstep(-1.5, 0.5, d))
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	image.generate_mipmaps()
	_rim = ImageTexture.create_from_image(image)
	return _rim


func _halo() -> Sprite3D:
	var halo := Sprite3D.new()
	halo.name = "Halo"
	halo.texture = FxTextures.texture("glow_ring")
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.no_depth_test = true
	halo.render_priority = 8
	halo.pixel_size = 0.55 / FxTextures.SIZE
	halo.modulate = Color(1.0, 0.85, 0.2)
	halo.position.y = 1.0
	return halo


func _pop(at: Vector3, text: String, color: Color) -> void:
	var label := _label(text, color, 56)
	label.position = at
	label.scale = Vector3.ONE * 0.3
	add_child(label)
	var t := label.create_tween()
	t.tween_property(label, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.9)
	t.tween_property(label, "position:y", at.y + 0.5, 0.45)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.45)
	t.tween_callback(label.queue_free)


func _ring_burst(cell: Vector2i, color: Color) -> void:
	if cell == Board3D.NO_CELL:
		return
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.0, 1.0)
	ring.mesh = plane
	ring.material_override = FxTextures.decal_material("glow_ring", Color(color, 0.9))
	ring.position = Board3D.cell_to_local(cell) + Vector3(0, 0.05, 0)
	ring.scale = Vector3.ONE * 0.4
	add_child(ring)
	var t := ring.create_tween()
	t.tween_property(ring, "scale", Vector3.ONE * 1.8, 0.6).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(ring.material_override, "albedo_color:a", 0.0, 0.6)
	t.tween_callback(ring.queue_free)


func _explosion(cell: Vector2i) -> void:
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = 40
	burst.lifetime = 0.9
	var quad := QuadMesh.new()
	quad.material = FxTextures.particle_material("puff")
	burst.mesh = quad
	burst.direction = Vector3.UP
	burst.spread = 75.0
	burst.initial_velocity_min = 1.5
	burst.initial_velocity_max = 3.5
	burst.gravity = Vector3(0, -3.0, 0)
	burst.scale_amount_min = 0.3
	burst.scale_amount_max = 0.7
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.85, 0.3))
	ramp.add_point(0.35, Color(1.0, 0.4, 0.15))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.3, 0.28, 0.35, 0.0))
	burst.color_ramp = ramp
	burst.position = Board3D.cell_to_local(cell) + Vector3(0, 0.3, 0)
	add_child(burst)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)
	_ring_burst(cell, Color(1.0, 0.5, 0.2))


func _smoke_puff(side: String) -> void:
	var cloud := CPUParticles3D.new()
	cloud.one_shot = true
	cloud.explosiveness = 0.8
	cloud.amount = 24
	cloud.lifetime = 1.6
	var quad := QuadMesh.new()
	quad.material = FxTextures.particle_material("puff")
	cloud.mesh = quad
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(Ranks.COLS * 0.45, 0.2, Ranks.ROWS * 0.22)
	cloud.direction = Vector3.UP
	cloud.initial_velocity_min = 0.2
	cloud.initial_velocity_max = 0.6
	cloud.gravity = Vector3.ZERO
	cloud.scale_amount_min = 0.8
	cloud.scale_amount_max = 1.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(FogOverlay.TINT, 0.0))
	ramp.add_point(0.25, Color(FogOverlay.TINT, 0.8))
	ramp.set_color(ramp.get_point_count() - 1, Color(FogOverlay.TINT, 0.0))
	cloud.color_ramp = ramp
	var row := 1 if side == Ranks.WHITE else Ranks.ROWS - 2
	cloud.position = Board3D.cell_to_local(Vector2i(4, row)) + Vector3(0, 0.6, 0.5 if side == Ranks.WHITE else -0.5)
	add_child(cloud)
	cloud.emitting = true
	cloud.finished.connect(cloud.queue_free)


func _cell_of(value: Variant) -> Vector2i:
	if value is Dictionary and value.get("x") != null and value.get("y") != null:
		return Vector2i(int(value["x"]), int(value["y"]))
	return Board3D.NO_CELL
