class_name MoveStyles
extends RefCounted
## Move styles: how a side's pieces travel when they move on the board (hop, slide, flip, teleport
## poof...). Both players see the mover's style. A style only moves the piece and adds a little
## dust or sparkle around it; it never shows anything about the piece, so fog of war is unchanged.
##
## Every style fits inside the time of the classic hop for the same distance (budget()), so play
## stays as snappy as before. A style is a "kind" (the motion, see _pose) plus its look: the
## particle bursts it drops ("start", "land" and "mid" bursts) and an optional trail that rides
## with the piece ("stream", a TrailFX style). Graphics "low" and reduced effects use fewer
## particles (AmbienceFX.reduced).

const DEFAULT := "move_hop"
const LAND_TIME := 0.35  ## The classic landing: drop, squash and settle.
const LIFT_TIME := 0.12

const STYLES := {
	"move_hop": {"name": "Hop", "rarity": "common", "collection": "classics", "kind": "hop",
		"desc": "The classic: up, over and down with a little squash.",
		"swatch": [Color("e9e4f5"), Color("c9c2dd"), Color("8f88a6")]},
	"move_slide": {"name": "Slide", "rarity": "common", "collection": "classics", "kind": "slide",
		"desc": "Leans in and slides across the board like a puck.",
		"swatch": [Color("fff1d6"), Color("d9b98a"), Color("9a7a4e")],
		"start": {"shape": "puff", "colors": [Color("fff4e0"), Color("e3d3b8", 0.7)], "amount": 6, "size": 0.26, "speed": 0.5, "gravity": 0.4}},
	"move_bounce": {"name": "Bounce", "rarity": "common", "collection": "toys_fun", "kind": "bounce",
		"desc": "Two springy bounces to get there. Boing, boing!",
		"swatch": [Color("ffe14d"), Color("ff8a1f"), Color("ff4f8b")]},
	"move_tiptoe": {"name": "Tiptoe Sneak", "rarity": "common", "collection": "ninja_clan", "kind": "tiptoe",
		"desc": "Three tiny, very quiet steps. Shh.",
		"swatch": [Color("3a3350"), Color("6e678c"), Color("c9c2dd")]},
	"move_march": {"name": "Quick March", "rarity": "common", "collection": "military_classic", "kind": "march",
		"desc": "Left, right! Two smart steps on parade.",
		"swatch": [Color("6f8f4e"), Color("3c4a2e"), Color("ffd23f")],
		"land": {"shape": "puff", "colors": [Color("efe6cf"), Color("cbbd9a", 0.6)], "amount": 6, "size": 0.2, "speed": 0.6, "gravity": 0.3}},
	"move_stomp": {"name": "Stomp", "rarity": "rare", "collection": "kaiju_attack", "kind": "stomp",
		"desc": "Up high, then down with a THUD and a ring of dust.",
		"swatch": [Color("c9b38a"), Color("8a6a3e"), Color("4a3a2a")],
		"land": {"shape": "puff", "colors": [Color("f0e2c4"), Color("c4a878", 0.7), Color("8a6a3e", 0.3)], "amount": 16, "size": 0.34, "speed": 1.6, "gravity": 0.6, "flat": true}},
	"move_spin": {"name": "Spin Jump", "rarity": "rare", "collection": "anime_power", "kind": "spin",
		"desc": "A full twirl in mid-air.",
		"swatch": [Color("ffffff"), Color("7fd6ff"), Color("3d8bff")],
		"land": {"shape": "sparkle", "colors": [Color("ffffff"), Color("bfeaff"), Color("3d8bff")], "amount": 8, "size": 0.18, "speed": 1.0, "gravity": -0.5}},
	"move_flip": {"name": "Front Flip", "rarity": "rare", "collection": "comic_hero", "kind": "flip",
		"desc": "A show-off somersault. Sticks the landing every time.",
		"swatch": [Color("ffe14d"), Color("ff5a5f"), Color("3d8bff")],
		"land": {"shape": "star", "colors": [Color("fff6c8"), Color("ffd24a"), Color("ff8a1f")], "amount": 8, "size": 0.2, "speed": 1.2, "gravity": -0.6}},
	"move_glide": {"name": "Feather Glide", "rarity": "rare", "collection": "sky_weather", "kind": "glide",
		"desc": "Floats over on a breeze, swaying gently.",
		"swatch": [Color("ffffff"), Color("dff3ff"), Color("9ed8ff")],
		"stream": "trail_smoke"},
	"move_skate": {"name": "Ice Skate", "rarity": "rare", "collection": "ice_snow", "kind": "skate",
		"desc": "Carves a graceful S across the ice.",
		"swatch": [Color("ffffff"), Color("bfeaff"), Color("6fb8ff")],
		"start": {"shape": "snowflake", "colors": [Color("ffffff"), Color("d9f2ff"), Color("9fd6ff", 0.5)], "amount": 8, "size": 0.16, "speed": 0.7, "gravity": 0.2},
		"land": {"shape": "snowflake", "colors": [Color("ffffff"), Color("d9f2ff"), Color("9fd6ff", 0.5)], "amount": 10, "size": 0.16, "speed": 0.9, "gravity": 0.2}},
	"move_jelly": {"name": "Jelly Wobble", "rarity": "rare", "collection": "cute_candy", "kind": "jelly",
		"desc": "Squish, stretch, squish! A wobbly gummy jump.",
		"swatch": [Color("ffb3d1"), Color("7ddc8f"), Color("6fb8ff")]},
	"move_zigzag": {"name": "Zigzag", "rarity": "rare", "collection": "arcade_8bit", "kind": "zigzag",
		"desc": "Dodges left and right on the way, just in case.",
		"swatch": [Color("ff4d6d"), Color("4dffb0"), Color("6f8bff")],
		"stream": "trail_pixels"},
	"move_swirl": {"name": "Swirl", "rarity": "rare", "collection": "magical_sparkle", "kind": "swirl",
		"desc": "Spirals over in a twinkle of stars.",
		"swatch": [Color("ffffff"), Color("ffc2e0"), Color("b84dff")],
		"stream": "trail_ribbon_stars"},
	"move_teleport": {"name": "Teleport Poof", "rarity": "epic", "collection": "magical_sparkle", "kind": "teleport",
		"desc": "Poof! Gone... and poof! Already there.",
		"swatch": [Color("ffffff"), Color("d9c8ff"), Color("8b5cf6")],
		"start": {"shape": "puff", "colors": [Color("ffffff"), Color("e3d6ff"), Color("b49bff", 0.4)], "amount": 14, "size": 0.38, "speed": 1.0, "gravity": 0.6},
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("e3d6ff"), Color("b49bff", 0.4)], "amount": 14, "size": 0.38, "speed": 1.0, "gravity": 0.6},
		"mid": {"shape": "sparkle", "colors": [Color("ffffff"), Color("ffe58a"), Color("b49bff")], "amount": 10, "size": 0.18, "speed": 1.3, "gravity": -0.3}},
	"move_rocket": {"name": "Rocket Boost", "rarity": "epic", "collection": "space_opera", "kind": "rocket",
		"desc": "Fires up the boosters and lands on a puff of smoke.",
		"swatch": [Color("ffffff"), Color("ff8a1f"), Color("3d8bff")],
		"stream": "trail_thruster",
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("d9d4e8", 0.7), Color("a49dba", 0.3)], "amount": 12, "size": 0.34, "speed": 1.2, "gravity": 0.5, "flat": true}},
	"move_ninja": {"name": "Ninja Dash", "rarity": "epic", "collection": "ninja_clan", "kind": "ninja",
		"desc": "Vanishes in smoke, streaks across, reappears in smoke.",
		"swatch": [Color("1d1736"), Color("6e678c"), Color("e8344e")],
		"stream": "trail_speed_lines",
		"start": {"shape": "puff", "colors": [Color("f4f1ff"), Color("a49dba"), Color("4a4560", 0.4)], "amount": 12, "size": 0.36, "speed": 0.9, "gravity": 0.4},
		"land": {"shape": "puff", "colors": [Color("f4f1ff"), Color("a49dba"), Color("4a4560", 0.4)], "amount": 12, "size": 0.36, "speed": 0.9, "gravity": 0.4}},
	"move_zip": {"name": "Cartoon Zip", "rarity": "epic", "collection": "comic_hero", "kind": "zip",
		"desc": "Winds up, ZIPS over and skids to a stop.",
		"swatch": [Color("ffffff"), Color("ffe14d"), Color("1d1736")],
		"stream": "trail_speed_lines",
		"land": {"shape": "puff", "colors": [Color("fff4e0"), Color("e3d3b8", 0.6)], "amount": 8, "size": 0.26, "speed": 0.8, "gravity": 0.3, "flat": true}},
	"move_hover": {"name": "Hover Disc", "rarity": "epic", "collection": "cyber_neon", "kind": "hover",
		"desc": "Rides a humming hover-field over the board.",
		"swatch": [Color("1b1440"), Color("3ad6ff"), Color("ff2bd6")],
		"stream": "trail_light_sticks",
		"start": {"shape": "ring", "colors": [Color("e8fbff"), Color("3ad6ff"), Color("ff2bd6", 0.3)], "amount": 4, "size": 0.7, "speed": 0.0, "gravity": 0.0, "flat": true},
		"land": {"shape": "ring", "colors": [Color("e8fbff"), Color("3ad6ff"), Color("ff2bd6", 0.3)], "amount": 4, "size": 0.7, "speed": 0.0, "gravity": 0.0, "flat": true}},
	"move_comet": {"name": "Comet Leap", "rarity": "legendary", "collection": "space_opera", "kind": "comet",
		"desc": "A huge arcing leap with a tail of stardust and a starburst landing.",
		"swatch": [Color("1b1440"), Color("ffd24a"), Color("a58bff")],
		"stream": "trail_stardust",
		"land": {"shape": "star", "colors": [Color("ffffff"), Color("ffd24a"), Color("a58bff")], "amount": 16, "size": 0.24, "speed": 1.8, "gravity": -0.4}},
	"move_sleigh": {"name": "Sleigh Ride", "rarity": "rare", "season": "christmas", "kind": "sleigh",
		"desc": "Glides over on a jingling sleigh run, scattering snow.",
		"swatch": [Color("e63946"), Color("ffffff"), Color("2f8f4e")],
		"stream": "trail_frost_runes",
		"land": {"shape": "snowflake", "colors": [Color("ffffff"), Color("e6f6ff"), Color("bfe3ff", 0.5)], "amount": 10, "size": 0.18, "speed": 0.9, "gravity": 0.3}},
	"move_broom": {"name": "Broomstick", "rarity": "rare", "season": "halloween", "kind": "broom",
		"desc": "Swoops over on a wobbly broom with a sprinkle of magic.",
		"swatch": [Color("2b1740"), Color("8b5cf6"), Color("ff7a12")],
		"stream": "trail_bat_swarm",
		"land": {"shape": "sparkle", "colors": [Color("ffffff"), Color("c9a6ff"), Color("ff7a12")], "amount": 10, "size": 0.2, "speed": 1.0, "gravity": -0.4}},
	"move_heart": {"name": "Heart Float", "rarity": "rare", "season": "valentines", "kind": "float",
		"desc": "Floats up on a cloud of hearts and drifts down softly.",
		"swatch": [Color("ffd1e1"), Color("ff6f9f"), Color("ff3b6e")],
		"start": {"shape": "heart", "colors": [Color("ffc2d8"), Color("ff6f9f"), Color("ff3b6e")], "amount": 10, "size": 0.22, "speed": 0.9, "gravity": 0.7},
		"land": {"shape": "heart", "colors": [Color("ffc2d8"), Color("ff6f9f"), Color("ff3b6e")], "amount": 8, "size": 0.2, "speed": 0.8, "gravity": 0.7}},
	"move_firecracker": {"name": "Firecracker Hop", "rarity": "rare", "season": "new_year", "kind": "hop_burst",
		"desc": "A hop that lands with a crackle of colourful sparks.",
		"swatch": [Color("ffffff"), Color("ffcf3f"), Color("ff4f8b")],
		"land": {"shape": "sparkle", "colors": [Color("ffffff"), Color("ffcf3f"), Color("ff4f8b")], "amount": 18, "size": 0.18, "speed": 2.0, "gravity": -1.2, "rainbow": true}},
	"move_lantern": {"name": "Lantern Drift", "rarity": "rare", "season": "lunar_new_year", "kind": "float",
		"desc": "Rises like a paper lantern and settles with lucky sparks.",
		"swatch": [Color("ffcf3f"), Color("d62828"), Color("8a1c1c")],
		"start": {"shape": "sparkle", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d62828")], "amount": 8, "size": 0.18, "speed": 0.8, "gravity": -0.6},
		"land": {"shape": "coin", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], "amount": 8, "size": 0.2, "speed": 1.0, "gravity": -1.5}},
}

## How long each kind takes, as a share of the classic hop's time for the same distance.
const PACE := {
	"slide": 0.78, "bounce": 0.95, "tiptoe": 0.9, "march": 0.92, "stomp": 1.0, "spin": 0.95, "flip": 0.95,
	"glide": 1.0, "skate": 0.92, "jelly": 0.95, "zigzag": 0.9, "swirl": 1.0, "teleport": 0.85, "rocket": 1.0,
	"ninja": 0.6, "zip": 0.85, "hover": 0.95, "comet": 1.0, "sleigh": 0.95, "broom": 1.0, "float": 1.0,
	"hop_burst": 1.0,
}


static func has(slug: String) -> bool:
	return STYLES.has(slug)


## The classic hop's time for a move of `distance` tiles (lift unless already in the air, glide,
## land): every style fits inside it.
static func budget(distance: float, lifted: bool) -> float:
	return (0.0 if lifted else LIFT_TIME) + glide_time(distance) + LAND_TIME


static func glide_time(distance: float) -> float:
	return clampf(0.16 + distance * 0.14, 0.18, 0.5)


## How high `slug` lifts a piece on a one-tile move (tiles), for framing pictures of it.
static func peak(slug: String) -> float:
	if slug == DEFAULT or not STYLES.has(slug):
		return Piece3D.LIFT_HEIGHT
	var top := 0.0
	for i in 21:
		top = maxf(top, float(_pose(str(STYLES[slug]["kind"]), i / 20.0, 1.0)["y"]))
	return top


## How long `slug` takes for a move of `distance` tiles.
static func duration(slug: String, distance: float, lifted: bool) -> float:
	var kind := str(STYLES.get(slug, {}).get("kind", "hop"))
	return budget(distance, lifted) * float(PACE.get(kind, 1.0))


## Plays `slug` on a piece going to `target` (board-local, on the board plane): appends the motion
## to `t` and drops the style's bursts. `rig` is the piece's lifting node (Piece3D._rig). Returns
## how long it takes.
static func animate(piece: Node3D, rig: Node3D, t: Tween, target: Vector3, slug: String) -> float:
	var style: Dictionary = STYLES.get(slug, STYLES[DEFAULT])
	var kind := str(style["kind"])
	var start := Vector3(piece.position.x, 0.0, piece.position.z)
	var finish := Vector3(target.x, 0.0, target.z)
	var travel := finish - start
	var distance := Vector2(travel.x, travel.z).length()
	var lifted := rig.position.y > Piece3D.LIFT_HEIGHT * 0.5
	var time := duration(slug, distance, lifted)
	var dir := travel / maxf(distance, 0.001)
	var side := Vector3(-dir.z, 0.0, dir.x)  # Left of the travel direction, on the board.
	# Lean axis in the rig's own frame (the piece root turns its face toward its owner).
	var local := dir.rotated(Vector3.UP, -piece.rotation.y)
	var lean := Vector3(local.z, 0.0, -local.x)
	var sideways := absf(local.x) > absf(local.z)  # Stretches along the travel: swap x and z.
	var from_y := rig.position.y
	var from_scale := rig.scale
	var pose := func(u: float) -> void:
		var p := _pose(kind, u, distance)
		piece.position = start + dir * distance * float(p["along"]) + side * float(p["aside"])
		rig.position.y = from_y * (1.0 - _smooth(minf(u * 2.5, 1.0))) + float(p["y"])
		var squash: Vector3 = p["scale"]
		if sideways:
			squash = Vector3(squash.z, squash.y, squash.x)
		rig.scale = from_scale.lerp(Vector3.ONE, minf(u * 4.0, 1.0)) * squash
		rig.rotation = lean * float(p["lean"]) + Vector3(0.0, float(p["spin"]), 0.0)
	t.tween_method(pose, 0.0, 1.0, time)
	# Bursts and the riding trail run alongside the motion (each joins the step above).
	if style.has("start"):
		_burst_later(t, piece, start, style["start"], 0.0)
	if style.has("mid"):
		_burst_later(t, piece, finish, style["mid"], time * 0.45)
	if style.has("land"):
		_burst_later(t, piece, finish, style["land"], time * float(_LANDS_AT.get(kind, 0.72)))
	if style.has("stream"):
		var stream: String = style["stream"]
		var ride := time * float(_STREAM_SHARE.get(kind, 0.7))
		t.parallel().tween_callback(func() -> void:
			if is_instance_valid(rig):
				TrailFX.emit(rig, stream, ride)).set_delay(time * 0.08)
	t.tween_callback(func() -> void:
		piece.position = finish
		rig.position = Vector3.ZERO
		rig.scale = Vector3.ONE
		rig.rotation = Vector3.ZERO)
	return time


## When each kind touches down (share of its time), for the landing burst.
const _LANDS_AT := {
	"slide": 0.7, "bounce": 0.88, "tiptoe": 0.85, "march": 0.8, "stomp": 0.62, "spin": 0.7, "flip": 0.72,
	"glide": 0.8, "skate": 0.75, "jelly": 0.75, "zigzag": 0.75, "swirl": 0.75, "teleport": 0.55, "rocket": 0.74,
	"ninja": 0.7, "zip": 0.62, "hover": 0.8, "comet": 0.72, "sleigh": 0.78, "broom": 0.78, "float": 0.8,
	"hop_burst": 0.68,
}
## How long a riding trail lasts, as a share of the move.
const _STREAM_SHARE := {"ninja": 0.55, "zip": 0.45, "rocket": 0.7, "comet": 0.7}


## Where the piece is `u` of the way through a `kind` move of `distance` tiles: how far along
## (0 to 1) and aside (tiles, to the left), how high the rig is, its squash (z runs along the
## travel), lean (radians, toward the travel direction) and spin (radians around its up axis).
static func _pose(kind: String, u: float, distance: float) -> Dictionary:
	var along := _smooth(u)
	var aside := 0.0
	var y := 0.0
	var squash := Vector3.ONE
	var lean := 0.0
	var spin := 0.0
	match kind:
		"slide":
			along = _ease_out(minf(u / 0.7, 1.0))
			lean = 0.22 * sin(minf(u / 0.7, 1.0) * PI) - 0.1 * _settle(u, 0.7)
			squash = _land_squash(u, 0.7, 0.06)
		"bounce":
			along = clampf(u / 0.88, 0.0, 1.0)
			var hops := 2.0
			var k := minf(u / 0.88, 0.999) * hops
			var arc := sin(fmod(k, 1.0) * PI)
			y = arc * (0.5 if k < 1.0 else 0.32)
			squash = _contact_squash(arc, 0.1) * _land_squash(u, 0.88, 0.1)
		"tiptoe":
			along = clampf(u / 0.85, 0.0, 1.0)
			var k := minf(u / 0.85, 0.999) * 3.0
			y = sin(fmod(k, 1.0) * PI) * 0.1
			lean = 0.12
			spin = sin(k * PI) * 0.12
			squash = _land_squash(u, 0.85, 0.04)
		"march":
			along = clampf(u / 0.8, 0.0, 1.0)
			var k := minf(u / 0.8, 0.999) * 2.0
			y = sin(fmod(k, 1.0) * PI) * 0.22
			lean = -0.05
			spin = (0.18 if k < 1.0 else -0.18) * sin(fmod(k, 1.0) * PI)
			squash = _land_squash(u, 0.8, 0.07)
		"stomp":
			along = _smooth(minf(u / 0.62, 1.0))
			if u < 0.45:
				y = 0.8 * _ease_out(u / 0.45)
			elif u < 0.62:
				y = 0.8 * (1.0 - pow((u - 0.45) / 0.17, 2.0))
			squash = Vector3(1.0, 1.0 + 0.12 * sin(minf(u / 0.45, 1.0) * PI), 1.0) * _land_squash(u, 0.62, 0.2)
		"spin":
			along = _smooth(minf(u / 0.7, 1.0))
			y = sin(minf(u / 0.7, 1.0) * PI) * 0.6
			spin = TAU * _smooth(minf(u / 0.7, 1.0))
			squash = _land_squash(u, 0.7, 0.1)
		"flip":
			along = _smooth(minf(u / 0.72, 1.0))
			y = sin(minf(u / 0.72, 1.0) * PI) * 0.7
			lean = TAU * _smooth(minf(u / 0.72, 1.0))
			squash = _land_squash(u, 0.72, 0.1)
		"glide":
			along = _sine(minf(u / 0.8, 1.0))
			y = sin(minf(u / 0.8, 1.0) * PI) * 0.5
			lean = 0.1 * sin(minf(u / 0.8, 1.0) * PI)
			spin = 0.18 * sin(minf(u / 0.8, 1.0) * TAU)
			squash = _land_squash(u, 0.8, 0.05)
		"skate":
			var k := minf(u / 0.75, 1.0)
			along = _sine(k)
			aside = sin(k * TAU) * 0.22 * minf(distance, 1.5)
			lean = 0.06
			spin = -cos(k * TAU) * 0.35 * sin(k * PI)
			squash = _land_squash(u, 0.75, 0.05)
		"jelly":
			var k := minf(u / 0.75, 1.0)
			along = _smooth(k)
			y = sin(k * PI) * 0.4
			var wob := sin(u * TAU * 2.2) * (1.0 - u) * 0.28
			squash = Vector3(1.0 - wob * 0.6, 1.0 + wob, 1.0 - wob * 0.6)
		"zigzag":
			var k := minf(u / 0.75, 1.0)
			along = k
			aside = _triangle(k * 2.0) * 0.3
			y = sin(k * PI) * 0.22
			spin = _triangle(k * 2.0) * 0.4
			squash = _land_squash(u, 0.75, 0.07)
		"swirl":
			var k := minf(u / 0.75, 1.0)
			along = _smooth(k)
			aside = sin(k * TAU) * 0.28 * sin(k * PI)
			y = sin(k * PI) * 0.45
			spin = TAU * _smooth(k)
			squash = _land_squash(u, 0.75, 0.08)
		"teleport":
			# Shrinks away where it stands, then pops up already at the target.
			if u < 0.42:
				along = 0.0
				var k := u / 0.42
				var s := maxf(0.0, 1.0 - _ease_in(k))
				squash = Vector3(s, s * (1.0 + 0.3 * k), s)
				y = 0.15 * k
				spin = PI * k
			else:
				along = 1.0
				var k := minf((u - 0.42) / 0.3, 1.0)
				var s := _back_out(k)
				squash = Vector3(s, s, s)
				y = 0.15 * (1.0 - k)
		"rocket":
			var k := minf(u / 0.74, 1.0)
			along = _smooth(k)
			y = sin(k * PI) * 0.85
			lean = 0.3 * cos(k * PI)
			squash = Vector3(1.0, 1.0 + 0.1 * sin(k * PI), 1.0) * _land_squash(u, 0.74, 0.12)
		"ninja":
			var k := minf(u / 0.7, 1.0)
			along = _ease_in_out_fast(k)
			y = 0.08 * sin(k * PI)
			lean = 0.4 * sin(k * PI)
			var streak := sin(k * PI)
			squash = Vector3(1.0 - 0.25 * streak, 1.0 - 0.15 * streak, 1.0 + 0.5 * streak) * _land_squash(u, 0.7, 0.06)
		"zip":
			# Wind-up (backs off a little), ZIP past the target, skid back onto it.
			if u < 0.28:
				var k := u / 0.28
				along = -0.18 * _ease_out(k) / maxf(distance, 0.5)
				lean = -0.25 * k
				squash = Vector3(1.0 + 0.1 * k, 1.0 - 0.15 * k, 1.0 + 0.1 * k)
			elif u < 0.62:
				var k := (u - 0.28) / 0.34
				along = lerpf(-0.18 / maxf(distance, 0.5), 1.0 + 0.14 / maxf(distance, 0.5), _ease_out(k))
				lean = lerpf(0.35, -0.2, k)
				squash = Vector3(0.85, 0.95, 1.35).lerp(Vector3.ONE, k)
				y = 0.1 * sin(k * PI)
			else:
				var k := minf((u - 0.62) / 0.3, 1.0)
				along = lerpf(1.0 + 0.14 / maxf(distance, 0.5), 1.0, _smooth(k))
				lean = -0.2 * (1.0 - k)
				squash = _land_squash(u, 0.62, 0.08)
		"hover":
			var k := minf(u / 0.8, 1.0)
			along = _sine(k)
			y = 0.42 * sin(k * PI) + 0.04 * sin(u * TAU * 3.0) * sin(k * PI)
			spin = TAU * 0.5 * _smooth(k)
			squash = _land_squash(u, 0.8, 0.04)
		"comet":
			var k := minf(u / 0.72, 1.0)
			along = _smooth(k)
			y = sin(k * PI) * 1.25
			lean = 0.5 * cos(k * PI)
			spin = PI * _smooth(k)
			squash = _land_squash(u, 0.72, 0.16)
		"sleigh":
			var k := minf(u / 0.78, 1.0)
			along = _sine(k)
			y = 0.18 * sin(k * PI) + 0.05 * sin(u * TAU * 2.0) * sin(k * PI)
			lean = 0.12 * sin(u * TAU * 2.0) * sin(k * PI)
			squash = _land_squash(u, 0.78, 0.05)
		"broom":
			var k := minf(u / 0.78, 1.0)
			along = _smooth(k)
			y = sin(k * PI) * 0.62
			lean = 0.18
			spin = 0.25 * sin(u * TAU * 1.5) * sin(k * PI)
			squash = _land_squash(u, 0.78, 0.06)
		"float":
			var k := minf(u / 0.8, 1.0)
			along = _sine(k)
			y = sin(k * PI) * 0.72
			spin = 0.2 * sin(k * TAU)
			squash = _land_squash(u, 0.8, 0.05)
		"hop_burst":
			var k := minf(u / 0.68, 1.0)
			along = _smooth(k)
			y = sin(k * PI) * 0.55
			squash = _land_squash(u, 0.68, 0.14)
		_:
			var k := minf(u / 0.7, 1.0)
			along = _smooth(k)
			y = sin(k * PI) * 0.4
			squash = _land_squash(u, 0.7, 0.1)
	return {"along": along, "aside": aside, "y": y, "scale": squash, "lean": lean, "spin": spin}


## The squash-and-settle after touching down at `at` (share of the move): flattens by `amount`,
## then springs back to round by the end.
static func _land_squash(u: float, at: float, amount: float) -> Vector3:
	if u < at:
		return Vector3.ONE
	var k := clampf((u - at) / maxf(1.0 - at, 0.01), 0.0, 1.0)
	var s := amount * sin(k * PI) * (1.0 - k * 0.4)
	return Vector3(1.0 + s * 0.6, 1.0 - s, 1.0 + s * 0.6)


## A little flattening while touching the board mid-bounce (`arc` near 0).
static func _contact_squash(arc: float, amount: float) -> Vector3:
	var s := amount * maxf(0.0, 1.0 - arc * 4.0)
	return Vector3(1.0 + s * 0.6, 1.0 - s, 1.0 + s * 0.6)


static func _settle(u: float, at: float) -> float:
	if u < at:
		return 0.0
	var k := (u - at) / maxf(1.0 - at, 0.01)
	return sin(k * PI) * (1.0 - k)


static func _smooth(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _sine(x: float) -> float:
	return 0.5 - 0.5 * cos(clampf(x, 0.0, 1.0) * PI)


static func _ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


static func _ease_in(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * x


static func _ease_in_out_fast(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 0.5 - 0.5 * cos(PI * pow(x, 0.7))


static func _back_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c := 1.9
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


## 0 → 1 → -1 → 0 over each whole unit of x (a zigzag that starts and ends centred).
static func _triangle(x: float) -> float:
	var f := fmod(x, 1.0)
	if f < 0.25:
		return f * 4.0
	if f < 0.75:
		return 2.0 - f * 4.0
	return f * 4.0 - 4.0


# --- Bursts --------------------------------------------------------------------------------------

static func _burst_later(t: Tween, piece: Node3D, at: Vector3, spec: Dictionary, delay: float) -> void:
	t.parallel().tween_callback(func() -> void:
		if not is_instance_valid(piece) or not piece.is_inside_tree():
			return
		# On the board itself, beside the pieces (the board counts its pieces' nodes).
		var pieces := piece.get_parent() as Node3D
		var board := pieces.get_parent() as Node3D if pieces else null
		if board != null:
			burst(board, board.to_local(pieces.to_global(at)), spec)).set_delay(maxf(delay, 0.0))


## A one-off spray of particles at `at` (local to `parent`, the board): {shape, colors,
## amount, size, speed, gravity, flat (spreads along the board), rainbow}.
static func burst(parent: Node3D, at: Vector3, spec: Dictionary) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var amount := int(spec.get("amount", 10))
	if AmbienceFX.reduced:
		amount = maxi(3, amount / 2)
	var lifetime := float(spec.get("lifetime", 0.6))
	var shape := str(spec.get("shape", "puff"))
	var p := FxTextures.particles(shape, false, amount, lifetime, float(spec.get("size", 0.2)))
	p.one_shot = true
	p.explosiveness = 0.92
	p.local_coords = false
	p.position = at + Vector3(0.0, 0.12, 0.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.14
	var flat := bool(spec.get("flat", false))
	p.direction = Vector3.UP
	p.spread = 90.0 if flat else 70.0
	p.flatness = 0.85 if flat else 0.0
	var speed := float(spec.get("speed", 1.0))
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, float(spec.get("gravity", 0.0)), 0.0)  # Positive drifts up (smoke, hearts).
	p.damping_min = 1.0
	p.damping_max = 2.5
	FxTextures.random_angle(p, shape)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	if shape == "ring":
		p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.3), Vector2(1.0, 1.4)])
	else:
		p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.6), Vector2(0.25, 1.0), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient(spec.get("colors", [Color.WHITE]))
	if bool(spec.get("rainbow", false)):
		p.color_initial_ramp = FxTextures.rainbow()
	p.emitting = true
	parent.add_child(p)
	var id := p.get_instance_id()
	parent.get_tree().create_timer(lifetime + 0.4).timeout.connect(func() -> void:
		var node := instance_from_id(id) as Node
		if node != null:
			node.queue_free())
