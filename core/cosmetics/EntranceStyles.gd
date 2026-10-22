class_name EntranceStyles
extends RefCounted
## Deploy entrances: how a side's army appears on the board when a match starts (dropping in,
## rising from the ground, parachuting, beaming down, marching in...). Both players see each
## side's own entrance. The pieces arrive one after another in a short wave (about 1.4 s in all);
## the board waits for them before it takes input, so nobody grabs a piece mid-air. An entrance
## only moves pieces into their places and adds dust or sparkles; enemy pieces stay blank.
## Reduced effects (AmbienceFX.reduced) use fewer particles.

const DEFAULT := "entrance_drop"
const STAGGER := 0.8  ## From the first piece's start to the last one's.
const PIECE_TIME := 0.55  ## Each piece's own arrival.

const STYLES := {
	"entrance_drop": {"name": "Drop In", "rarity": "common", "collection": "classics", "kind": "drop",
		"desc": "Your pieces drop onto the board one by one with a happy squash.",
		"swatch": [Color("e9e4f5"), Color("c9c2dd"), Color("8f88a6")]},
	"entrance_rise": {"name": "Rise Up", "rarity": "common", "collection": "nature_garden", "kind": "rise",
		"desc": "Your army sprouts up out of the board in a puff of dust.",
		"swatch": [Color("c9b38a"), Color("8a6a3e"), Color("5fbf5a")],
		"land": {"shape": "puff", "colors": [Color("f0e2c4"), Color("c4a878", 0.6)], "amount": 5, "size": 0.24, "speed": 0.6, "gravity": 0.4, "flat": true}},
	"entrance_party": {"name": "Pop-Out Party", "rarity": "common", "collection": "toys_fun", "kind": "pop",
		"desc": "Pop, pop, pop! Each piece bursts in with a sprinkle of confetti.",
		"swatch": [Color("ff4f8b"), Color("ffd23f"), Color("3d8bff")],
		"land": {"shape": "square", "colors": [Color.WHITE, Color.WHITE], "amount": 8, "size": 0.1, "speed": 1.6, "gravity": -2.5, "rainbow": true}},
	"entrance_march": {"name": "March In", "rarity": "rare", "collection": "military_classic", "kind": "march",
		"desc": "Left, right! Your army marches in from the back of the board.",
		"swatch": [Color("6f8f4e"), Color("3c4a2e"), Color("ffd23f")]},
	"entrance_spin": {"name": "Spin In", "rarity": "rare", "collection": "anime_power", "kind": "spin",
		"desc": "Each piece twirls down from the sky and lands with a sparkle.",
		"swatch": [Color("ffffff"), Color("7fd6ff"), Color("3d8bff")],
		"land": {"shape": "sparkle", "colors": [Color("ffffff"), Color("bfeaff"), Color("3d8bff")], "amount": 5, "size": 0.16, "speed": 0.9, "gravity": -0.5}},
	"entrance_parachute": {"name": "Parachute Drop", "rarity": "rare", "collection": "sky_weather", "kind": "parachute",
		"desc": "Your army floats down under little parachutes.",
		"swatch": [Color("ffffff"), Color("ff5a5f"), Color("3d8bff")]},
	"entrance_dig": {"name": "Dig Out", "rarity": "rare", "collection": "kaiju_attack", "kind": "dig",
		"desc": "The ground cracks and your pieces burrow out of it.",
		"swatch": [Color("8a6a3e"), Color("5a3a24"), Color("c9b38a")],
		"start": {"shape": "puff", "colors": [Color("c4a878"), Color("8a6a3e", 0.7), Color("5a3a24", 0.3)], "amount": 7, "size": 0.26, "speed": 1.2, "gravity": -1.0}},
	"entrance_stamp": {"name": "Comic Stamp", "rarity": "rare", "collection": "comic_hero", "kind": "stamp",
		"desc": "WHAM! Each piece slams down with a comic starburst.",
		"swatch": [Color("ffe14d"), Color("ff5a5f"), Color("1d1736")],
		"land": {"shape": "star", "colors": [Color("fff6c8"), Color("ffd24a"), Color("ff8a1f")], "amount": 6, "size": 0.2, "speed": 1.4, "gravity": -0.6, "flat": true}},
	"entrance_beam": {"name": "Beam Down", "rarity": "epic", "collection": "space_opera", "kind": "beam",
		"desc": "A teleporter beam drops each piece into place.",
		"swatch": [Color("1b1440"), Color("6fd3ff"), Color("ffffff")],
		"land": {"shape": "sparkle", "colors": [Color("ffffff"), Color("bfeaff"), Color("6fd3ff")], "amount": 6, "size": 0.16, "speed": 0.8, "gravity": 0.4}},
	"entrance_warp": {"name": "Warp In", "rarity": "epic", "collection": "cyber_neon", "kind": "warp",
		"desc": "Neon rings flash and each piece glitches into being.",
		"swatch": [Color("1b1440"), Color("3ad6ff"), Color("ff2bd6")],
		"start": {"shape": "ring", "colors": [Color("e8fbff"), Color("3ad6ff"), Color("ff2bd6", 0.3)], "amount": 2, "size": 0.7, "speed": 0.0, "gravity": 0.0, "flat": true}},
	"entrance_comet": {"name": "Meteor Landing", "rarity": "legendary", "collection": "space_opera", "kind": "meteor",
		"desc": "Your army streaks down like falling stars and lands in a burst of stardust.",
		"swatch": [Color("1b1440"), Color("ffd24a"), Color("a58bff")],
		"stream": "trail_stardust",
		"land": {"shape": "star", "colors": [Color("ffffff"), Color("ffd24a"), Color("a58bff")], "amount": 8, "size": 0.2, "speed": 1.6, "gravity": -0.4, "flat": true}},
	"entrance_snow": {"name": "Snow Drift", "rarity": "rare", "season": "christmas", "kind": "drift",
		"desc": "Your pieces drift down with the first snow of the season.",
		"swatch": [Color("ffffff"), Color("d9f2ff"), Color("e63946")],
		"land": {"shape": "snowflake", "colors": [Color("ffffff"), Color("e6f6ff"), Color("bfe3ff", 0.5)], "amount": 5, "size": 0.16, "speed": 0.6, "gravity": 0.2}},
	"entrance_bats": {"name": "Bat Swarm", "rarity": "rare", "season": "halloween", "kind": "pop",
		"desc": "A flutter of bats, and there's your army. Spooky!",
		"swatch": [Color("2b1740"), Color("8b5cf6"), Color("ff7a12")],
		"start": {"shape": "bat", "colors": [Color("4a2a6e"), Color("2b1740"), Color("1d1030")], "amount": 4, "size": 0.26, "speed": 1.4, "gravity": 0.8}},
	"entrance_hearts": {"name": "Love Drop", "rarity": "rare", "season": "valentines", "kind": "drift",
		"desc": "Your pieces float down on a shower of hearts.",
		"swatch": [Color("ffd1e1"), Color("ff6f9f"), Color("ff3b6e")],
		"land": {"shape": "heart", "colors": [Color("ffc2d8"), Color("ff6f9f"), Color("ff3b6e")], "amount": 5, "size": 0.18, "speed": 0.8, "gravity": 0.7}},
	"entrance_lanterns": {"name": "Lantern Rise", "rarity": "rare", "season": "lunar_new_year", "kind": "rise",
		"desc": "Your army rises up in a warm glow of lucky sparks.",
		"swatch": [Color("ffcf3f"), Color("d62828"), Color("8a1c1c")],
		"land": {"shape": "sparkle", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d62828")], "amount": 6, "size": 0.16, "speed": 0.9, "gravity": 0.6}},
}


static func has(slug: String) -> bool:
	return STYLES.has(slug)


## How long a whole army takes to arrive.
static func duration() -> float:
	return STAGGER + PIECE_TIME + 0.05


## Brings `pieces` (one side's whole army, already standing on their cells) in with `slug`. They
## are hidden at once and arrive in a wave from the front row back. Returns how long it takes.
static func play(board: Node3D, pieces: Array, slug: String) -> float:
	var style: Dictionary = STYLES.get(slug, STYLES[DEFAULT])
	var army: Array = pieces.filter(func(p: Piece3D) -> bool: return is_instance_valid(p))
	if army.is_empty():
		return 0.0
	# Front row first (nearest the middle of the board), then outward along each row.
	army.sort_custom(func(a: Piece3D, b: Piece3D) -> bool:
		if absf(a.position.z) != absf(b.position.z):
			return absf(a.position.z) < absf(b.position.z)
		return absf(a.position.x) < absf(b.position.x))
	for i in army.size():
		var delay := STAGGER * i / maxf(army.size() - 1, 1.0)
		_arrive(board, army[i], delay, style, i)
	return duration()


static func _arrive(board: Node3D, piece: Piece3D, delay: float, style: Dictionary, index: int) -> void:
	var rig := piece.rig()
	var kind := str(style["kind"])
	var home := Vector3(piece.position.x, 0.0, piece.position.z)
	var back := 1.0 if piece.side == Ranks.WHITE else -1.0  # Toward the owner's edge of the board.
	var bursts := not AmbienceFX.reduced or index % 2 == 0
	var t := piece.create_tween()
	var finish := func() -> void:
		if is_instance_valid(piece):
			piece.position = home
			rig.position = Vector3.ZERO
			rig.scale = Vector3.ONE
			rig.rotation = Vector3.ZERO
			piece.visible = true
	# Hidden (or out of place) until its turn.
	match kind:
		"march":
			piece.visible = false
		_:
			rig.scale = Vector3.ONE * 0.001
	t.tween_interval(delay)
	if style.has("start") and bursts:
		t.tween_callback(func() -> void: MoveStyles.burst(board, home, style["start"]))
	var time := PIECE_TIME
	match kind:
		"drop", "drift", "stamp", "spin", "meteor", "parachute":
			var height := {"drop": 1.4, "drift": 2.2, "stamp": 2.0, "spin": 2.0, "meteor": 3.2, "parachute": 2.6}[kind] as float
			t.tween_callback(func() -> void:
				rig.position.y = height
				rig.scale = Vector3.ONE
				if kind == "meteor":
					rig.position.z = 0.9  # Slanting in from behind its owner's side.
				if kind == "parachute":
					_canopy(rig)
				if style.has("stream"):
					TrailFX.emit(rig, str(style["stream"]), time * 0.8))
			var easing := Tween.EASE_IN if kind in ["drop", "stamp", "meteor"] else Tween.EASE_IN_OUT
			var trans := Tween.TRANS_QUAD if kind != "drift" and kind != "parachute" else Tween.TRANS_SINE
			var fall := time * (0.75 if kind in ["drift", "parachute"] else 0.62)
			t.tween_property(rig, "position", Vector3.ZERO, fall).set_trans(trans).set_ease(easing)
			if kind == "spin":
				t.parallel().tween_property(rig, "rotation:y", TAU * 2.0, fall).from(0.0)
			if kind == "drift":
				t.parallel().tween_property(rig, "rotation:z", 0.25, fall * 0.5).set_trans(Tween.TRANS_SINE)
				t.parallel().tween_property(rig, "rotation:z", 0.0, fall * 0.5).set_delay(fall * 0.5)
			var squash := 0.22 if kind in ["stamp", "meteor"] else 0.12
			t.tween_property(rig, "scale", Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6), 0.05)
			t.tween_property(rig, "scale", Vector3.ONE, time - fall - 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"rise", "dig":
			t.tween_callback(func() -> void:
				rig.position.y = -0.7
				rig.scale = Vector3.ONE)
			t.tween_property(rig, "position:y", 0.12, time * 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if kind == "dig":
				t.parallel().tween_property(rig, "rotation:z", 0.2, time * 0.25)
				t.parallel().tween_property(rig, "rotation:z", -0.15, time * 0.2).set_delay(time * 0.25)
			t.tween_property(rig, "position:y", 0.0, time * 0.2)
			t.parallel().tween_property(rig, "rotation:z", 0.0, time * 0.2)
			t.tween_property(rig, "scale", Vector3(1.08, 0.9, 1.08), 0.05)
			t.tween_property(rig, "scale", Vector3.ONE, time * 0.2 - 0.05).set_trans(Tween.TRANS_BACK)
		"pop", "warp", "beam":
			if kind == "beam":
				t.tween_callback(func() -> void: _beam(board, home, PIECE_TIME))
			var grow := time * (0.5 if kind != "beam" else 0.65)
			t.tween_property(rig, "scale", Vector3.ONE * 1.18, grow).from(Vector3.ONE * 0.001).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if kind == "warp":
				t.parallel().tween_property(rig, "rotation:y", TAU, grow).from(0.0)
			t.tween_property(rig, "scale", Vector3.ONE, time - grow).set_trans(Tween.TRANS_SINE)
		"march":
			t.tween_callback(func() -> void:
				piece.visible = true
				piece.position = home + Vector3(0.0, 0.0, 2.4 * back))
			t.tween_property(piece, "position", home, time).set_trans(Tween.TRANS_LINEAR)
			for k in 3:
				t.parallel().tween_property(rig, "position:y", 0.16, time / 6.0).set_delay(k * time / 3.0).set_ease(Tween.EASE_OUT)
				t.parallel().tween_property(rig, "position:y", 0.0, time / 6.0).set_delay(k * time / 3.0 + time / 6.0).set_ease(Tween.EASE_IN)
				t.parallel().tween_property(rig, "rotation:z", 0.12 * (1.0 if k % 2 == 0 else -1.0), time / 6.0).set_delay(k * time / 3.0)
	if style.has("land") and bursts:
		t.tween_callback(func() -> void: MoveStyles.burst(board, home, style["land"]))
	t.tween_callback(finish)


## A little parachute over a piece's rig; it lets go and shrinks away on landing.
static func _canopy(rig: Node3D) -> void:
	var chute := PropKit.model("entrance_parachute", [
		PropKit.pt("ff5a5f", ShapeKit.lathe(PackedVector2Array([Vector2(0.42, 0.0), Vector2(0.36, 0.14), Vector2(0.22, 0.24), Vector2(0.0, 0.28)]), 16), Vector3.ZERO),
		PropKit.pt("ffffff", ShapeKit.cylinder(0.006, 0.006, 0.5, 4), Vector3(-0.3, -0.22, 0), Vector3(0, 0, -0.55), 0.0),
		PropKit.pt("ffffff", ShapeKit.cylinder(0.006, 0.006, 0.5, 4), Vector3(0.3, -0.22, 0), Vector3(0, 0, 0.55), 0.0),
	])
	chute.position = Vector3(0.0, 0.95, 0.0)
	rig.add_child(chute)
	var t := chute.create_tween()
	t.tween_interval(PIECE_TIME * 0.72)
	t.tween_property(chute, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(chute.queue_free)


## A teleporter beam: a glowing column over `at` that fades out.
static func _beam(board: Node3D, at: Vector3, time: float) -> void:
	if board == null or not board.is_inside_tree():
		return
	var beam := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 3.2)
	beam.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_texture = FxTextures.texture("beam")
	m.albedo_color = Color("9fe6ff")
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = at + Vector3(0.0, 1.6, 0.0)
	board.add_child(beam)
	var t := beam.create_tween()
	t.tween_property(m, "albedo_color:a", 0.0, time).from(1.0)
	t.tween_callback(beam.queue_free)
