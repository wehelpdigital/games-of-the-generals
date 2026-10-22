class_name FinaleFX
extends Node3D
## Victory finales: a short celebration on the winner's half when a match ends (about 2.6 s), the
## winner's equipped finale, seen by both players. The winner's pieces dance and the half fills
## with confetti, fireworks, balloons... A tap anywhere skips it (`skip()`), and `finished` fires
## either way, so the game-over card waits for it at most DURATION. It only moves pieces in place
## and puts the board back as it was; reduced effects (AmbienceFX.reduced) use fewer particles.
##
##     var fx := FinaleFX.play(board, Ranks.WHITE, "finale_fireworks")
##     await fx.finished

signal finished

const DEFAULT := "finale_jump"
const DURATION := 2.6

const STYLES := {
	"finale_jump": {"name": "Victory Hop", "rarity": "common", "collection": "classics", "act": "jump",
		"desc": "Your army jumps for joy in a happy wave.",
		"swatch": [Color("ffe58a"), Color("ffcf3f"), Color("ff8a1f")]},
	"finale_confetti": {"name": "Confetti Cannons", "rarity": "common", "collection": "toys_fun", "act": "confetti",
		"desc": "Two cannons blast confetti over your half. Pop!",
		"swatch": [Color("ff4f8b"), Color("ffd23f"), Color("3d8bff")]},
	"finale_balloons": {"name": "Balloon Release", "rarity": "common", "collection": "cute_candy", "act": "balloons",
		"desc": "A bunch of bright balloons floats up from your pieces.",
		"swatch": [Color("ff5a5f"), Color("ffd23f"), Color("27c98f")]},
	"finale_fireworks": {"name": "Fireworks", "rarity": "rare", "collection": "sky_weather", "act": "fireworks",
		"desc": "Rockets whistle up behind your army and burst in colour.",
		"swatch": [Color("1b1440"), Color("ff4f8b"), Color("ffd23f")]},
	"finale_conga": {"name": "Conga Line", "rarity": "rare", "collection": "concert_stage", "act": "conga",
		"desc": "Hips left, hips right! Your pieces dance to the beat.",
		"swatch": [Color("ff2bd6"), Color("b84dff"), Color("3ad6ff")]},
	"finale_wave": {"name": "Stadium Wave", "rarity": "rare", "collection": "concert_stage", "act": "wave",
		"desc": "A roaring wave rolls across your army, twice.",
		"swatch": [Color("3d8bff"), Color("ffffff"), Color("ff5a5f")], "pair": {"arena": "concert_arena", "board": "board_stage_lights"}},
	"finale_parade": {"name": "Victory Parade", "rarity": "rare", "collection": "military_classic", "act": "parade",
		"desc": "Your army marches in place under falling streamers.",
		"swatch": [Color("6f8f4e"), Color("ffd23f"), Color("e8344e")]},
	"finale_fizz": {"name": "Sparkle Fizz", "rarity": "rare", "collection": "royal_gold", "act": "fizz",
		"desc": "Golden sparkle fountains bubble up from every piece.",
		"swatch": [Color("fff6c8"), Color("ffd24a"), Color("e0a520")], "pair": {"arena": "deep_space", "board": "board_midnight_gold"}},
	"finale_trophy": {"name": "Trophy Rise", "rarity": "epic", "collection": "royal_gold", "act": "trophy",
		"desc": "A giant gold trophy rises from your half in a shower of glitter.",
		"swatch": [Color("ffd54a"), Color("e0a520"), Color("4a2a1a")]},
	"finale_rainbow": {"name": "Rainbow Arc", "rarity": "epic", "collection": "magical_sparkle", "act": "rainbow",
		"desc": "A sparkling rainbow arches over your victorious army.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("6f8bff")]},
	"finale_supernova": {"name": "Supernova", "rarity": "legendary", "collection": "space_opera", "act": "supernova",
		"desc": "Your army floats up as a starburst explodes over the board.",
		"swatch": [Color("1b1440"), Color("ffd24a"), Color("a58bff")]},
	"finale_dragon_dance": {"name": "Dragon Dance", "rarity": "epic", "season": "lunar_new_year", "act": "dragon",
		"desc": "A red and gold dance dragon weaves over your half, firecrackers popping.",
		"swatch": [Color("d62828"), Color("ffcf3f"), Color("8a1c1c")]},
	"finale_gift_pop": {"name": "Gift Pop", "rarity": "rare", "season": "christmas", "act": "gifts",
		"desc": "Presents pop out of your pieces in a flurry of snow.",
		"swatch": [Color("e63946"), Color("ffffff"), Color("2f8f4e")], "pair": {"arena": "moonlit_rooftops", "board": "board_moonlit_roof"}},
	"finale_ghost_parade": {"name": "Ghost Parade", "rarity": "rare", "season": "halloween", "act": "ghosts",
		"desc": "Friendly ghosts and bats swirl up from your army.",
		"swatch": [Color("2b1740"), Color("ffffff"), Color("ff7a12")]},
	"finale_love_rain": {"name": "Love Rain", "rarity": "rare", "season": "valentines", "act": "hearts",
		"desc": "It rains hearts on your half while your pieces sway.",
		"swatch": [Color("ffd1e1"), Color("ff6f9f"), Color("ff3b6e")]},
	"finale_midnight": {"name": "Midnight Countdown", "rarity": "rare", "season": "new_year", "act": "gold_fireworks",
		"desc": "Gold and silver fireworks to ring in the win.",
		"swatch": [Color("1b1440"), Color("ffcf3f"), Color("ffffff")]},
	"finale_banderitas": {"name": "Banderitas", "rarity": "rare", "season": "fiesta", "act": "fiesta",
		"desc": "Fiesta time! Colourful buntings flutter down while your army dances.",
		"swatch": [Color("ff4f8b"), Color("ffd23f"), Color("27c98f"), Color("3d8bff")]},
}

## Particles are seen from the match camera, high above the board: sizes are scaled up by this.
const PARTICLE_SCALE := 1.7
const PARTY := [Color("ff4f8b"), Color("ffd23f"), Color("3d8bff"), Color("27c98f"), Color("8b5cf6"), Color("ff8a1f")]

var side := Ranks.WHITE
var slug := DEFAULT
var _board: Board3D
var _pieces: Array = []  # The winner's pieces, left to right.
var _done := false
var _skippable := false
var _center := Vector3.ZERO  # Middle of the winner's half (board space).
var _back := 1.0  # +1 when the winner's back edge is toward +z (white), -1 for black.
var _tweens: Array[Tween] = []


static func has(style: String) -> bool:
	return STYLES.has(style)


## Starts `style` for `winner` on `board`. The finale removes itself after it has finished.
static func play(board: Board3D, winner: String, style: String) -> FinaleFX:
	var fx := FinaleFX.new()
	fx.name = "Finale"
	fx.side = winner
	fx.slug = style if STYLES.has(style) else DEFAULT
	fx._board = board
	board.add_child(fx)
	fx._start()
	return fx


func is_running() -> bool:
	return not _done


## Ends the finale now: pieces back in place, effects fading out.
func skip() -> void:
	_end()


func _start() -> void:
	_back = 1.0 if side == Ranks.WHITE else -1.0
	_center = Vector3(0.0, 0.0, 2.0 * _back)
	_pieces = _board.pieces.values().filter(func(p: Piece3D) -> bool: return is_instance_valid(p) and p.side == side)
	_pieces.sort_custom(func(a: Piece3D, b: Piece3D) -> bool: return a.position.x < b.position.x or (a.position.x == b.position.x and a.position.z < b.position.z))
	call("_act_" + str(STYLES[slug]["act"]))
	get_tree().create_timer(DURATION).timeout.connect(_end)
	get_tree().create_timer(0.25).timeout.connect(func() -> void: _skippable = true)  # Not the click that ended the game.


func _unhandled_input(event: InputEvent) -> void:
	if _done or not _skippable:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		skip()


func _end() -> void:
	if _done:
		return
	_done = true
	for t: Tween in _tweens:
		if t.is_valid():
			t.kill()
	_tweens.clear()
	for piece: Piece3D in _pieces:
		if is_instance_valid(piece):
			var rig := piece.rig()
			rig.position = Vector3.ZERO
			rig.scale = Vector3.ONE
			rig.rotation = Vector3.ZERO
	for child in find_children("*", "CPUParticles3D", true, false):
		(child as CPUParticles3D).emitting = false
	var props := get_children().filter(func(c: Node) -> bool: return c is Node3D and not c is CPUParticles3D)
	if not props.is_empty():
		var fade := create_tween().set_parallel(true)
		for prop: Node3D in props:
			fade.tween_property(prop, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	finished.emit()
	get_tree().create_timer(1.6).timeout.connect(queue_free)


# --- Helpers ---------------------------------------------------------------------------------------

## A tween owned by this finale (killed when it ends or is skipped).
func _tween() -> Tween:
	var t := create_tween()
	_tweens.append(t)
	return t


func _after(seconds: float, callable: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if not _done and is_inside_tree():
			callable.call())


func _amount(n: int) -> int:
	return maxi(3, n / 2) if AmbienceFX.reduced else n


## One hop of a piece's rig: up `height`, squash on landing.
func _hop(piece: Piece3D, delay: float, height := 0.45, time := 0.42) -> void:
	if not is_instance_valid(piece):
		return
	var rig := piece.rig()
	var t := _tween()
	t.tween_interval(delay)
	t.tween_property(rig, "scale", Vector3(1.08, 0.88, 1.08), 0.06)
	t.tween_property(rig, "position:y", height, time * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(rig, "scale", Vector3(0.94, 1.1, 0.94), time * 0.3)
	t.tween_property(rig, "position:y", 0.0, time * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(rig, "scale", Vector3.ONE, time * 0.3)
	t.tween_property(rig, "scale", Vector3(1.1, 0.86, 1.1), 0.05)
	t.tween_property(rig, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A side-to-side sway (dance), `beats` times, each `beat` seconds.
func _sway(piece: Piece3D, delay: float, beats: int, beat: float, angle := 0.22, bounce := 0.12) -> void:
	if not is_instance_valid(piece):
		return
	var rig := piece.rig()
	var t := _tween()
	t.tween_interval(delay)
	for i in beats:
		var dir := 1.0 if i % 2 == 0 else -1.0
		t.tween_property(rig, "rotation:z", angle * dir, beat * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(rig, "position:y", bounce, beat * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(rig, "position:y", 0.0, beat * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(rig, "rotation:z", 0.0, beat * 0.4)


func _particles(shape: String, amount: int, lifetime: float, size: float, colors: Array, at: Vector3) -> CPUParticles3D:
	var p := FxTextures.particles(shape, false, _amount(amount), lifetime, size * PARTICLE_SCALE)
	p.local_coords = false
	p.position = at
	FxTextures.random_angle(p, shape)
	p.color_ramp = FxTextures.gradient(colors)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	add_child(p)
	return p


## A one-shot burst of `shape` at `at`: speed, gravity (positive drifts up), spread.
func _burst(shape: String, at: Vector3, amount: int, colors: Array, speed := 2.0, gravity := -2.0, lifetime := 1.1, size := 0.18, spread := 180.0, rainbow := false) -> CPUParticles3D:
	var p := _particles(shape, amount, lifetime, size, colors, at)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, gravity, 0.0)
	p.damping_min = 0.5
	p.damping_max = 1.5
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.5), Vector2(0.15, 1.0), Vector2(0.8, 0.9), Vector2(1.0, 0.0)])
	if rainbow:
		p.color_initial_ramp = FxTextures.rainbow()
	p.emitting = true
	return p


## A shower falling over the winner's half for `time` seconds.
func _rain(shape: String, amount: int, colors: Array, time: float, size := 0.16, rainbow := false, fall := -1.6) -> CPUParticles3D:
	var p := _particles(shape, amount, 2.0, size, colors, _center + Vector3(0.0, 3.4, 0.0))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.4, 0.2, 1.9)
	p.direction = Vector3.DOWN
	p.spread = 25.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.0, fall, 0.0)
	p.angular_velocity_min = -240.0
	p.angular_velocity_max = 240.0
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(0.85, 1.0), Vector2(1.0, 0.0)])
	if rainbow:
		p.color_initial_ramp = FxTextures.rainbow()
	p.emitting = true
	_after(time, func() -> void: p.emitting = false)
	return p


## A firework: a rocket streaks up from behind the half and bursts at `top`.
func _firework(delay: float, x: float, top: float, colors: Array) -> void:
	_after(delay, func() -> void:
		var start := Vector3(x, 0.3, _center.z + 1.6 * _back)
		var rocket := Node3D.new()
		rocket.position = start
		add_child(rocket)
		var tail := FxTextures.particles("sparkle", false, _amount(18), 0.35, 0.12 * PARTICLE_SCALE)
		tail.local_coords = false
		tail.color_ramp = FxTextures.gradient([Color("fff6c8"), Color("ffcf3f"), Color("ff8a1f", 0.0)])
		tail.gravity = Vector3(0.0, -1.0, 0.0)
		tail.emitting = true
		rocket.add_child(tail)
		var peak := Vector3(x + randf_range(-0.4, 0.4), top, _center.z + randf_range(-0.6, 0.6))
		var t := _tween()
		t.tween_property(rocket, "position", peak, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_callback(func() -> void:
			tail.emitting = false
			_burst("sparkle", peak, 60, colors, 3.6, -1.2, 1.2, 0.24)
			_burst("dot", peak, 30, [Color.WHITE, colors[0]], 2.6, -1.6, 0.9, 0.14)
			_burst("glow_ring", peak, 1, [Color.WHITE, Color(colors[1], 0.4)], 0.0, 0.0, 0.5, 1.6)))


func _prop(key: String, parts: Array) -> Node3D:
	var node := PropKit.model(key, parts)
	add_child(node)
	return node


# --- Acts ----------------------------------------------------------------------------------------

func _act_jump() -> void:
	for i in _pieces.size():
		_hop(_pieces[i], i * 0.05, 0.5)
		_hop(_pieces[i], 1.05 + i * 0.05, 0.4)
	_burst("star", _center + Vector3(0.0, 0.6, 0.0), 18, [Color("ffffff"), Color("ffe58a"), Color("ffcf3f")], 3.0, -2.0, 1.0, 0.2)


func _act_confetti() -> void:
	for x: float in [-4.6, 4.6]:
		var cannon := _prop("finale_cannon", [
			PropKit.pt("8b5cf6", ShapeKit.cylinder(0.16, 0.2, 0.7, 16), Vector3(0, 0.35, 0)),
			PropKit.pt("ffd23f", ShapeKit.torus(0.13, 0.2, 16, 6), Vector3(0, 0.7, 0), Vector3.ZERO, 0.0),
			PropKit.pt("3d8bff", ShapeKit.cylinder(0.28, 0.32, 0.18, 16), Vector3(0, 0.0, 0)),
		])
		cannon.position = Vector3(x, 0.0, _center.z + 1.3 * _back)
		cannon.rotation = Vector3(-0.5 * _back, 0.0, 0.55 * signf(x))
		cannon.scale = Vector3.ONE * 0.01
		var t := _tween()
		t.tween_property(cannon, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for k in 3:
			var when := 0.3 + k * 0.6
			_after(when, func() -> void:
				var mouth := cannon.position + Vector3(-0.35 * signf(x), 0.75, -0.2 * _back)
				var p := _burst("square", mouth, 70, [Color.WHITE, Color.WHITE], 5.0, -3.5, 1.8, 0.14, 25.0, true)
				p.direction = Vector3(-signf(x) * 0.8, 1.0, -0.4 * _back).normalized()
				var kick := _tween()
				kick.tween_property(cannon, "scale", Vector3(1.15, 0.85, 1.15), 0.05)
				kick.tween_property(cannon, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK))
	_rain("square", 70, [Color.WHITE, Color.WHITE], 2.0, 0.12, true)
	for i in _pieces.size():
		_hop(_pieces[i], 0.35 + i * 0.04, 0.4)


func _act_balloons() -> void:
	var picked := _pieces.slice(0, 12)
	for i in picked.size():
		var piece: Piece3D = picked[i]
		var color: Color = PARTY[i % PARTY.size()]
		var balloon := _prop("finale_balloon_%s" % color.to_html(false), [
			PropKit.pt(color.to_html(false), ShapeKit.sphere(0.22, 0.3), Vector3(0, 0.0, 0)),
			PropKit.pt(color.darkened(0.2).to_html(false), ShapeKit.cone(0.05, 0.07, 8), Vector3(0, -0.18, 0), Vector3(PI, 0, 0), 0.0),
			PropKit.pt("ffffff", ShapeKit.cylinder(0.006, 0.006, 0.55, 4), Vector3(0, -0.47, 0), Vector3.ZERO, 0.0),
		])
		var from := Vector3(piece.position.x, 0.8, piece.position.z)
		balloon.position = from
		balloon.scale = Vector3.ONE * 0.01
		var delay := randf_range(0.0, 0.5)
		var t := _tween()
		t.tween_interval(delay)
		t.tween_property(balloon, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(balloon, "position", from + Vector3(randf_range(-0.6, 0.6), 3.4, randf_range(-0.4, 0.4)), 1.9 - delay) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(balloon, "rotation:z", randf_range(-0.3, 0.3), 1.0)
		_hop(piece, delay + 0.1, 0.25, 0.35)


func _act_fireworks() -> void:
	_fireworks(PARTY)


func _act_gold_fireworks() -> void:
	_fireworks([Color("ffcf3f"), Color("ffffff"), Color("fff1b0"), Color("c0c8d8")])
	_rain("sparkle", 30, [Color("ffffff"), Color("ffe58a")], 2.2, 0.12, false, -0.6)


func _fireworks(palette: Array) -> void:
	for k in 6:
		var color: Color = palette[k % palette.size()]
		_firework(0.1 + k * 0.33, randf_range(-3.5, 3.5), randf_range(2.6, 3.6), [Color.WHITE, color, color.darkened(0.3)])
	for piece: Piece3D in _pieces:
		var t := _tween()
		var rig := piece.rig()
		t.tween_interval(randf_range(0.1, 0.4))
		t.tween_property(rig, "rotation:x", 0.35 * _back, 0.3)  # Looking up at the sky.
		t.tween_interval(1.4)
		t.tween_property(rig, "rotation:x", 0.0, 0.3)


func _act_conga() -> void:
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.04, 6, 0.36)
	_rain("note", 26, [Color("ff2bd6"), Color("b84dff"), Color("3ad6ff")], 2.2, 0.3, false, 0.6)


func _act_fiesta() -> void:
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.04, 6, 0.36, 0.18, 0.16)
	_rain("square", 60, [Color.WHITE, Color.WHITE], 2.2, 0.16, true, -1.0)
	for k in 3:
		_after(0.2 + k * 0.7, func() -> void:
			_burst("square", _center + Vector3(randf_range(-3.0, 3.0), 0.6, 0.0), 26, [Color.WHITE], 3.2, -3.5, 1.4, 0.14, 50.0, true))


func _act_wave() -> void:
	for pass_index in 2:
		for piece: Piece3D in _pieces:
			var column := piece.position.x + 4.0
			var delay := pass_index * 1.1 + column * 0.08
			var rig := piece.rig()
			var t := _tween()
			t.tween_interval(delay)
			t.tween_property(rig, "position:y", 0.55, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "scale", Vector3(0.92, 1.18, 0.92), 0.18)
			t.tween_property(rig, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(rig, "scale", Vector3.ONE, 0.22)
		for column in 9:
			_after(pass_index * 1.1 + column * 0.08 + 0.12, func() -> void:
				_burst("sparkle", Vector3(column - 4.0, 1.0, _center.z), 5, [Color.WHITE, Color("bfeaff")], 1.2, -1.0, 0.6, 0.14))


func _act_parade() -> void:
	for piece: Piece3D in _pieces:
		var rig := piece.rig()
		var t := _tween()
		for beat in 6:
			var dir := 1.0 if beat % 2 == 0 else -1.0
			t.tween_property(rig, "rotation:z", 0.14 * dir, 0.12)
			t.parallel().tween_property(rig, "position:y", 0.14, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(rig, "rotation:z", 0.0, 0.12)
	_rain("streak", 40, [Color("e8344e"), Color("ffd23f"), Color("3d8bff")], 2.2, 0.3, false, -1.2)


func _act_fizz() -> void:
	for piece: Piece3D in _pieces.slice(0, 14):
		var fountain := _particles("sparkle", 22, 0.9, 0.18, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")],
			Vector3(piece.position.x, 0.7, piece.position.z))
		fountain.direction = Vector3.UP
		fountain.spread = 18.0
		fountain.initial_velocity_min = 2.0
		fountain.initial_velocity_max = 3.2
		fountain.gravity = Vector3(0.0, -3.0, 0.0)
		fountain.emitting = true
		_after(1.9, func() -> void: fountain.emitting = false)
		_sway(piece, randf_range(0.0, 0.3), 4, 0.5, 0.1, 0.06)
	_rain("bubble", 20, [Color("ffffff"), Color("fff6c8")], 2.0, 0.12, false, 0.8)


func _act_trophy() -> void:
	var trophy := ToppersLibrary.create("topper_trophy")
	add_child(trophy)
	# In front of the army (toward the middle of the board), big enough to tower over it.
	var rest := _center + Vector3(0.0, 0.55, -1.3 * _back)
	trophy.position = rest - Vector3(0.0, 1.8, 0.0)
	trophy.scale = Vector3.ONE * 3.6
	var t := _tween()
	t.tween_property(trophy, "position", rest, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(trophy, "rotation:y", TAU * 1.5, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_after(0.5, func() -> void:
		_burst("sparkle", rest + Vector3(0.0, 0.6, 0.0), 40, [Color("ffffff"), Color("ffe58a"), Color("ffcf3f")], 3.0, -1.0, 1.4, 0.2)
		var ring := _burst("ring", rest, 3, [Color("fff6c8"), Color("ffcf3f", 0.4)], 0.0, 0.0, 0.8, 1.6)
		ring.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.2), Vector2(1.0, 1.6)]))
	_rain("sparkle", 30, [Color("ffffff"), Color("ffe58a"), Color("ffcf3f")], 2.2, 0.14, false, -0.8)
	for i in _pieces.size():
		_hop(_pieces[i], 0.6 + i * 0.04, 0.45)


func _act_rainbow() -> void:
	var bands := [Color("ff4d6d"), Color("ff8a1f"), Color("ffd23f"), Color("4dd67a"), Color("3d8bff"), Color("8b5cf6")]
	var arch := Node3D.new()
	arch.position = _center + Vector3(0.0, 0.0, -0.4 * _back)
	add_child(arch)
	for b in bands.size():
		var band := MeshInstance3D.new()
		band.mesh = _arch(3.3 - b * 0.18, 3.3 - (b + 1) * 0.18)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = bands[b]
		band.material_override = m
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arch.add_child(band)
	# It grows up out of the board, then sparkles.
	arch.scale = Vector3(1.0, 0.01, 1.0)
	var t := _tween()
	t.tween_property(arch, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_after(0.6, func() -> void:
		for k in 5:
			var a := PI * (0.1 + 0.2 * k)
			_burst("sparkle", arch.position + Vector3(cos(a) * 3.2, sin(a) * 3.2, 0.0), 8, [Color.WHITE, Color("fff6c8")], 1.0, -0.5, 0.9, 0.18))
	_rain("sparkle", 24, [Color("ffffff"), Color("ffc2e0"), Color("bfeaff")], 2.2, 0.14, false, -0.4)
	for i in _pieces.size():
		_sway(_pieces[i], 0.2 + i * 0.03, 4, 0.5, 0.12, 0.1)


## A flat half-ring standing on the board (upright, facing the viewer): from `outer` to `inner`.
func _arch(outer: float, inner: float, segments := 40) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		var a0 := PI * i / float(segments)
		var a1 := PI * (i + 1) / float(segments)
		var o0 := Vector3(cos(a0) * outer, sin(a0) * outer, 0.0)
		var o1 := Vector3(cos(a1) * outer, sin(a1) * outer, 0.0)
		var n0 := Vector3(cos(a0) * inner, sin(a0) * inner, 0.0)
		var n1 := Vector3(cos(a1) * inner, sin(a1) * inner, 0.0)
		for v: Vector3 in [o0, o1, n1, o0, n1, n0]:
			st.add_vertex(v)
	return st.commit()


func _act_supernova() -> void:
	var core := _center + Vector3(0.0, 2.2, 0.0)
	_burst("glow_ring", core, 2, [Color("ffffff"), Color("ffd24a", 0.5)], 0.0, 0.0, 0.9, 2.4)
	_after(0.25, func() -> void:
		_burst("star", core, 60, [Color("ffffff"), Color("ffd24a"), Color("a58bff")], 5.0, -0.6, 1.6, 0.24)
		_burst("sparkle", core, 30, [Color("ffffff"), Color("c9b8ff")], 3.0, -0.4, 1.4, 0.16))
	_rain("star", 28, [Color("ffffff"), Color("ffd24a"), Color("a58bff")], 2.2, 0.16, false, -0.5)
	for i in _pieces.size():
		var rig := (_pieces[i] as Piece3D).rig()
		var t := _tween()
		t.tween_interval(0.15 + i * 0.03)
		t.tween_property(rig, "position:y", 0.7, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(rig, "rotation:y", TAU, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_interval(0.5)
		t.tween_property(rig, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(rig, "rotation:y", 0.0, 0.01)


func _act_dragon() -> void:
	var head := _prop("finale_dragon_head", [
		PropKit.pt("d62828", ShapeKit.sphere(0.3, 0.42), Vector3(0, 0, 0)),
		PropKit.pt("ffcf3f", ShapeKit.cone(0.1, 0.3, 10), Vector3(-0.15, 0.3, 0), Vector3(0, 0, 0.4)),
		PropKit.pt("ffcf3f", ShapeKit.cone(0.1, 0.3, 10), Vector3(0.15, 0.3, 0), Vector3(0, 0, -0.4)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.07), Vector3(-0.12, 0.08, 0.26), Vector3.ZERO, 0.0),
		PropKit.pt("ffffff", ShapeKit.sphere(0.07), Vector3(0.12, 0.08, 0.26), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.035), Vector3(-0.12, 0.08, 0.31), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.035), Vector3(0.12, 0.08, 0.31), Vector3.ZERO, 0.0),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.36, 0.08, 0.24), 0.03), Vector3(0, -0.12, 0.2)),
	])
	var body: Array[Node3D] = [head]
	for i in (9 if not AmbienceFX.reduced else 6):
		var seg := _prop("finale_dragon_seg_%d" % (i % 2), [
			PropKit.pt("d62828" if i % 2 == 0 else "ffcf3f", ShapeKit.sphere(0.22, 0.3), Vector3.ZERO),
		])
		body.append(seg)
	var path := func(u: float) -> Vector3:
		var x := lerpf(-5.2, 5.2, u)
		return Vector3(x, 0.9 + 0.25 * sin(u * TAU * 2.0), _center.z + 0.8 * sin(u * TAU * 1.5))
	var weave := func(u: float) -> void:
		for k in body.size():
			var node := body[k]
			if not is_instance_valid(node):
				continue
			var at: Vector3 = path.call(clampf(u - k * 0.045, 0.0, 1.0))
			var ahead: Vector3 = path.call(clampf(u - k * 0.045 + 0.01, 0.0, 1.0))
			node.position = at
			if k == 0 and ahead.distance_to(at) > 0.001:
				node.look_at(global_transform * ahead, Vector3.UP, true)
	var t := _tween()
	t.tween_method(weave, 0.0, 1.25, DURATION - 0.1)
	for k in 5:
		_after(0.3 + k * 0.4, func() -> void:
			_burst("sparkle", Vector3(randf_range(-3.5, 3.5), 0.4, _center.z + randf_range(-1.0, 1.0)), 14,
				[Color("ffffff"), Color("ffcf3f"), Color("d62828")], 2.4, -2.5, 0.7, 0.14))
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.03, 5, 0.42, 0.15, 0.1)


func _act_gifts() -> void:
	for piece: Piece3D in _pieces.slice(0, 12):
		_after(randf_range(0.1, 0.8), func() -> void:
			if is_instance_valid(piece):
				_burst("gift", Vector3(piece.position.x, 0.8, piece.position.z), 3, [Color("ffffff"), Color("ffffff")], 2.6, -4.0, 1.2, 0.36, 40.0, true)
				_burst("square", Vector3(piece.position.x, 0.8, piece.position.z), 12, [Color.WHITE], 2.0, -3.0, 0.9, 0.1, 60.0, true)
				_hop(piece, 0.0, 0.35, 0.36))
	_rain("snowflake", 40, [Color("ffffff"), Color("e6f6ff")], 2.2, 0.14, false, -0.8)


func _act_ghosts() -> void:
	for piece: Piece3D in _pieces.slice(0, 10):
		_after(randf_range(0.0, 0.7), func() -> void:
			if is_instance_valid(piece):
				var g := _burst("ghost", Vector3(piece.position.x, 0.6, piece.position.z), 3, [Color("ffffff"), Color("ffffff", 0.6)], 0.6, 1.4, 1.6, 0.5, 20.0)
				g.angular_velocity_min = 0.0
				g.angular_velocity_max = 0.0)
		_sway(piece, randf_range(0.0, 0.3), 5, 0.4, 0.2, 0.08)
	var bats := _particles("bat", 18, 1.6, 0.26, [Color("4a2a6e"), Color("2b1740")], _center + Vector3(0.0, 1.0, 0.0))
	bats.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bats.emission_box_extents = Vector3(3.5, 0.3, 1.5)
	bats.direction = Vector3.UP
	bats.spread = 60.0
	bats.initial_velocity_min = 1.0
	bats.initial_velocity_max = 2.0
	bats.gravity = Vector3(0.0, 0.5, 0.0)
	bats.emitting = true
	_after(1.8, func() -> void: bats.emitting = false)


func _act_hearts() -> void:
	_rain("heart", 50, [Color("ffc2d8"), Color("ff6f9f"), Color("ff3b6e")], 2.2, 0.22, false, -1.0)
	for i in _pieces.size():
		_sway(_pieces[i], i * 0.03, 4, 0.5, 0.15, 0.1)
		if i % 3 == 0:
			var piece: Piece3D = _pieces[i]
			_after(0.3 + i * 0.05, func() -> void:
				if is_instance_valid(piece):
					_burst("heart", Vector3(piece.position.x, 0.8, piece.position.z), 6, [Color("ffc2d8"), Color("ff3b6e")], 1.4, 1.0, 1.0, 0.2, 50.0))
