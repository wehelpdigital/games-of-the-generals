class_name BoardGlowFX
extends RefCounted
## Board glow: an effect running along the frame edge of one player's HALF of the board (white =
## rows 0–3 side, black = rows 4–7 side), visible to both players, so each half can glow its own
## way. A glow is one flared ribbon mesh around the half's three outer edges, drawn by a small
## shader (flame tongues, mist, neon tube, rainbow...), and/or a ribbon of edge tiles (BoardTiles:
## fences, bulbs, bunting, icicles hanging down the frame's side...) animated by the tile shader,
## plus at most ~50 particles along the edge. Every style shares four shaders in all (ribbon and
## tiles, mixed or added), so the web build compiles each once.
##
## Style keys: base / tip (ribbon colours bottom → top), height, flare, blend ("mix"/"add"; mix keeps
## its colour on light arenas, add only reads on dark ones),
## tongues (flame-shape amount), freq, speed, pulse, rainbow, band (neon tube), boost (HDR),
## falloff, under (a second soft ribbon with these keys, e.g. under edge tiles), tile (edge tiles,
## see the section below), and the particle set: shape, colors, additive, amount, lifetime, size,
## rise, gravity, spin, flicker, upright, rainbow_particles.

const NONE := "none"
const HALF_X := 5.0     ## Frame half-width (Ranks.COLS * TILE / 2 + Board3D.SLAB_MARGIN).
const HALF_Z := 4.5     ## Frame half-depth (Ranks.ROWS * TILE / 2 + Board3D.SLAB_MARGIN).
const CORNER := 0.5     ## Frame corner radius.

const STYLES := {
	"none": {"name": "No glow", "rarity": "common", "collection": "classics", "desc": "A plain board edge.",
		"swatch": [Color("e9e4f5"), Color("c9c2dd")]},
	"glow_fire": {"name": "Inferno Edge", "rarity": "rare", "collection": "lava_fire", "desc": "Flames flicker along your side of the board.",
		"swatch": [Color("ffe14d"), Color("ff7a1a"), Color("e8341c")],
		"base": Color("e8341c"), "tip": Color("ffd23f"), "height": 0.95, "flare": 0.12, "blend": "mix",
		"tongues": 1.0, "freq": 7.0, "speed": 3.2, "falloff": 0.45,
		"shape": "flame", "colors": [Color("fff36b"), Color("ffa21f"), Color("ff3d1f")], "additive": false,
		"amount": 46, "lifetime": 0.8, "size": 0.32, "rise": Vector2(0.4, 0.9), "gravity": 0.6},
	"glow_ghostly": {"name": "Ghostly Mist", "rarity": "epic", "collection": "spooky", "desc": "Pale, cold mist rises from your edge.",
		"swatch": [Color("eef6ff"), Color("b8d4ff"), Color("7f9cd6")],
		"base": Color("b4ceff", 0.8), "tip": Color("eef6ff", 0.0), "height": 0.9, "flare": 0.5, "blend": "mix",
		"tongues": 0.55, "freq": 2.5, "speed": 0.7, "falloff": 1.4, "pulse": 0.6,
		"shape": "puff", "colors": [Color("f2f8ff", 0.0), Color("cfe0ff", 0.6), Color("9ab6ea", 0.0)], "additive": false,
		"amount": 34, "lifetime": 2.6, "size": 0.55, "rise": Vector2(0.1, 0.3), "gravity": 0.05, "spin": 20.0},
	"glow_neon": {"name": "Neon Tube", "rarity": "epic", "collection": "cyber_neon", "desc": "A buzzing neon tube traces your edge.",
		"swatch": [Color("2ef6ff"), Color("ff2bd6"), Color("1a0f33")],
		"base": Color("2ef6ff"), "tip": Color("ff2bd6", 0.0), "height": 0.35, "flare": 0.05, "blend": "mix",
		"band": 0.16, "boost": 2.2, "falloff": 2.2, "pulse": 0.25,
		"shape": "sparkle", "colors": [Color("aef9ff"), Color("2ef6ff"), Color("ff2bd6")], "additive": false,
		"amount": 10, "lifetime": 0.5, "size": 0.14, "rise": Vector2(0.0, 0.1), "gravity": 0.0, "flicker": true},
	"glow_frost": {"name": "Frostbound", "rarity": "rare", "collection": "ice_snow", "desc": "Ice crystals crown your side.",
		"swatch": [Color("ffffff"), Color("9ee6ff"), Color("3aa7e6")],
		"base": Color("8fd8ff"), "tip": Color("ffffff"), "height": 0.45, "flare": 0.2, "blend": "mix",
		"tongues": 0.9, "freq": 14.0, "speed": 0.0, "falloff": 0.4,
		"shape": "snowflake", "colors": [Color("ffffff"), Color("c8f2ff"), Color("8fd8ff")], "additive": false,
		"amount": 26, "lifetime": 2.4, "size": 0.16, "rise": Vector2(0.05, 0.25), "gravity": -0.06, "spin": 90.0},
	"glow_electric": {"name": "Electric Fence", "rarity": "epic", "collection": "sky_weather", "desc": "Lightning crackles along your edge.",
		"swatch": [Color("fffbd1"), Color("6fd3ff"), Color("3a5bff")],
		"base": Color("4fa8ff"), "tip": Color("aee9ff", 0.0), "height": 0.4, "flare": 0.1, "blend": "mix",
		"band": 0.08, "boost": 1.8, "falloff": 2.5, "pulse": 0.9, "speed": 9.0,
		"shape": "bolt", "colors": [Color("e8fbff"), Color("6fd3ff"), Color("3a5bff")], "additive": false,
		"amount": 18, "lifetime": 0.2, "size": 0.45, "rise": Vector2(0.0, 0.05), "gravity": 0.0, "flicker": true},
	"glow_golden_halo": {"name": "Golden Halo", "rarity": "legendary", "collection": "greek_gods", "desc": "A warm golden radiance with drifting sparkles.",
		"swatch": [Color("fffbe6"), Color("ffe58a"), Color("ffc93c")],
		"base": Color("ffc93c", 0.9), "tip": Color("fff1b0", 0.0), "height": 0.6, "flare": 0.35, "blend": "mix",
		"boost": 1.3, "falloff": 1.6, "pulse": 0.4,
		"shape": "sparkle", "colors": [Color("fff1b0"), Color("ffd24a"), Color("ffa21f")], "additive": false,
		"amount": 30, "lifetime": 1.8, "size": 0.18, "rise": Vector2(0.15, 0.4), "gravity": 0.0},
	"glow_toxic": {"name": "Toxic Ooze", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Glowing green goo bubbles over your edge.",
		"swatch": [Color("d4ff3a"), Color("7ddc3a"), Color("3a8a1f")],
		"base": Color("5fc41a"), "tip": Color("d4ff3a"), "height": 0.4, "flare": 0.15, "blend": "mix",
		"tongues": 0.6, "freq": 4.0, "speed": 0.8, "falloff": 0.5,
		"shape": "bubble", "colors": [Color("eaff9a"), Color("9cff3a"), Color("4fc41a")], "additive": false,
		"amount": 28, "lifetime": 1.4, "size": 0.2, "rise": Vector2(0.2, 0.45), "gravity": 0.1},
	"glow_rainbow": {"name": "Rainbow Rim", "rarity": "legendary", "collection": "cute_candy", "desc": "A rainbow that flows around your side.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("6f8bff")],
		"base": Color("ffffff"), "tip": Color("ffffff", 0.0), "height": 0.4, "flare": 0.2, "blend": "mix",
		"rainbow": 1.0, "boost": 1.4, "falloff": 1.4, "band": 0.12,
		"shape": "dot", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")], "additive": false,
		"amount": 30, "lifetime": 1.0, "size": 0.16, "rise": Vector2(0.1, 0.3), "gravity": 0.0, "rainbow_particles": true},
	"glow_starlight": {"name": "Starlight", "rarity": "epic", "collection": "space_opera", "desc": "Twinkling stars along a midnight-blue rim.",
		"swatch": [Color("1b1440"), Color("6f8bff"), Color("ffffff")],
		"base": Color("3b4dff", 0.9), "tip": Color("8a6bff", 0.0), "height": 0.45, "flare": 0.3, "blend": "mix",
		"boost": 1.1, "falloff": 1.8, "pulse": 0.3,
		"shape": "star", "colors": [Color("ffffff"), Color("c9b8ff"), Color("6f8bff")], "additive": false,
		"amount": 34, "lifetime": 1.6, "size": 0.16, "rise": Vector2(0.0, 0.15), "gravity": 0.0, "spin": 90.0},
	"glow_lava": {"name": "Lava Flow", "rarity": "legendary", "collection": "lava_fire", "desc": "Molten rock oozes along your side, spitting embers.",
		"swatch": [Color("2b2121"), Color("ff5a1f"), Color("ffb020")],
		"base": Color("c8240f"), "tip": Color("ff9a1f"), "height": 0.3, "flare": 0.3, "blend": "mix",
		"tongues": 0.7, "freq": 3.0, "speed": 0.6, "falloff": 0.3, "boost": 1.4,
		"shape": "dot", "colors": [Color("ffe14d"), Color("ff8a1f"), Color("e8341c")], "additive": false,
		"amount": 40, "lifetime": 1.1, "size": 0.12, "rise": Vector2(0.6, 1.4), "gravity": -1.2},
	"glow_shadow": {"name": "Shadow Veil", "rarity": "epic", "collection": "ninja_clan", "desc": "Dark smoke curls around your edge.",
		"swatch": [Color("120e1a"), Color("3b2a5a"), Color("8b5cff")],
		"base": Color("1d1530", 0.9), "tip": Color("3b2a5a", 0.0), "height": 0.7, "flare": 0.4, "blend": "mix",
		"tongues": 0.6, "freq": 3.0, "speed": 0.9, "falloff": 1.0,
		"shape": "puff", "colors": [Color("4a3a66", 0.7), Color("2a2236", 0.55), Color("120e1a", 0.0)], "additive": false,
		"amount": 30, "lifetime": 2.0, "size": 0.5, "rise": Vector2(0.1, 0.3), "gravity": 0.05, "spin": 30.0},
	"glow_sakura": {"name": "Sakura Breeze", "rarity": "rare", "collection": "sakura_blossom", "desc": "Blossoms drift along your side of the board.",
		"swatch": [Color("ffe3ee"), Color("ff9ec7"), Color("78c46b")],
		"base": Color("ff9ec7", 0.85), "tip": Color("ffe3ee", 0.0), "height": 0.4, "flare": 0.3, "blend": "mix",
		"falloff": 1.6, "pulse": 0.3,
		"shape": "petal", "colors": [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")], "additive": false,
		"amount": 30, "lifetime": 2.2, "size": 0.15, "rise": Vector2(0.1, 0.35), "gravity": -0.1, "spin": 200.0},
	"glow_christmas_lights": {"name": "Christmas Lights", "rarity": "epic", "season": "christmas", "desc": "A string of twinkling coloured bulbs along your edge.",
		"swatch": [Color("ff4f5a"), Color("ffcf3f"), Color("3ddc84"), Color("3d8bff")],
		"base": Color("1f6b3a"), "tip": Color("2f8f4e", 0.0), "height": 0.25, "flare": 0.05, "blend": "mix",
		"band": 0.12, "boost": 1.2, "falloff": 2.2, "pulse": 0.2,
		"shape": "dot", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")], "additive": false,
		"amount": 34, "lifetime": 0.9, "size": 0.2, "rise": Vector2(0.0, 0.05), "gravity": 0.0, "rainbow_particles": true, "flicker": true},
	"glow_new_year_gold": {"name": "Golden Countdown", "rarity": "epic", "season": "new_year", "desc": "A warm gold rim showering little stars.",
		"swatch": [Color("fff6c8"), Color("ffcf3f"), Color("1d1736")],
		"base": Color("ffcf3f", 0.9), "tip": Color("fff1b0", 0.0), "height": 0.5, "flare": 0.3, "blend": "mix",
		"boost": 1.4, "falloff": 1.6, "pulse": 0.5,
		"shape": "star", "colors": [Color("fff6c8"), Color("ffd24a"), Color("ffa21f")], "additive": false,
		"amount": 34, "lifetime": 1.2, "size": 0.18, "rise": Vector2(0.2, 0.5), "gravity": 0.0, "spin": 180.0},
	"glow_valentine_hearts": {"name": "Heartbeat", "rarity": "rare", "season": "valentines", "desc": "A pink glow that beats, with hearts floating up.",
		"swatch": [Color("ffe3ec"), Color("ff7aa0"), Color("ff2f5f")],
		"base": Color("ff4f7b", 0.9), "tip": Color("ffc9da", 0.0), "height": 0.5, "flare": 0.3, "blend": "mix",
		"falloff": 1.4, "pulse": 0.7,
		"shape": "heart", "colors": [Color("ffe3ec"), Color("ff7aa0"), Color("ff2f5f")], "additive": false,
		"amount": 28, "lifetime": 1.6, "size": 0.22, "rise": Vector2(0.15, 0.35), "gravity": 0.0},
	"glow_lucky_red": {"name": "Lucky Fire", "rarity": "epic", "season": "lunar_new_year", "desc": "Red flames along your edge spitting gold coins.",
		"swatch": [Color("d62828"), Color("ffcf3f"), Color("7a0f0f")],
		"base": Color("d62828"), "tip": Color("ffcf3f"), "height": 0.55, "flare": 0.15, "blend": "mix",
		"tongues": 0.7, "freq": 5.0, "speed": 1.6, "falloff": 0.6,
		"shape": "coin", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], "additive": false,
		"amount": 24, "lifetime": 1.0, "size": 0.2, "rise": Vector2(0.4, 0.8), "gravity": -0.6, "spin": 260.0},
	"glow_kalayaan": {"name": "Bayanihan Rim", "rarity": "epic", "season": "kalayaan", "desc": "A blue and red ribbon with golden stars rising.",
		"swatch": [Color("0038a8"), Color("ce1126"), Color("fcd116")],
		"base": Color("0038a8"), "tip": Color("ce1126", 0.0), "height": 0.4, "flare": 0.1, "blend": "mix",
		"band": 0.14, "boost": 1.2, "falloff": 1.8,
		"shape": "star", "colors": [Color("ffffff"), Color("fcd116"), Color("fcd116")], "additive": false,
		"amount": 26, "lifetime": 1.4, "size": 0.18, "rise": Vector2(0.1, 0.3), "gravity": 0.0, "spin": 120.0},
	"glow_fiesta_confetti": {"name": "Fiesta Lights", "rarity": "rare", "season": "fiesta", "desc": "A rainbow of fiesta lights and tumbling confetti.",
		"swatch": [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff")],
		"base": Color("ffffff"), "tip": Color("ffffff", 0.0), "height": 0.35, "flare": 0.15, "blend": "mix",
		"rainbow": 1.0, "boost": 1.3, "falloff": 1.6, "band": 0.1,
		"shape": "square", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")], "additive": false,
		"amount": 30, "lifetime": 1.0, "size": 0.12, "rise": Vector2(0.2, 0.5), "gravity": -0.4, "spin": 360.0, "rainbow_particles": true},
	"glow_rolling_surf": {"name": "Rolling Surf", "rarity": "epic", "collection": "great_wave", "desc": "Curling surf and foam roll along your edge.",
		"swatch": [Color("ffffff"), Color("c8f2ff"), Color("2a6ad6")],
		"base": Color("2a6ad6"), "tip": Color("ffffff"), "height": 0.55, "flare": 0.3, "blend": "mix",
		"tongues": 0.8, "freq": 5.0, "speed": 1.6, "falloff": 0.6,
		"shape": "bubble", "colors": [Color("ffffff"), Color("c8f2ff"), Color("7fc8ef")], "additive": false,
		"amount": 30, "lifetime": 1.2, "size": 0.16, "rise": Vector2(0.2, 0.5), "gravity": 0.3},
	"glow_treasure_gold": {"name": "Gilded Rail", "rarity": "rare", "collection": "treasure_seas", "desc": "A gold rail with doubloons spilling over.",
		"swatch": [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")],
		"base": Color("d4a017"), "tip": Color("fff1b0", 0.0), "height": 0.3, "flare": 0.1, "blend": "mix",
		"band": 0.14, "boost": 1.6, "falloff": 1.6, "pulse": 0.3,
		"shape": "coin", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], "additive": false,
		"amount": 14, "lifetime": 1.2, "size": 0.14, "rise": Vector2(0.1, 0.3), "gravity": 0.4, "spin": 180.0},
	"glow_thruster": {"name": "Thruster Row", "rarity": "epic", "collection": "giant_robots", "desc": "Blue jet thrusters roar along your edge.",
		"swatch": [Color("ffffff"), Color("aef9ff"), Color("3a8aff")],
		"base": Color("3a8aff"), "tip": Color("ffffff", 0.0), "height": 0.6, "flare": 0.1, "blend": "add",
		"tongues": 1.0, "freq": 9.0, "speed": 4.0, "falloff": 0.5,
		"shape": "flame", "colors": [Color("ffffff"), Color("aef9ff"), Color("3a8aff")], "additive": true,
		"amount": 40, "lifetime": 0.5, "size": 0.22, "rise": Vector2(0.4, 0.8), "gravity": 0.4},
	"glow_warp_field": {"name": "Warp Field", "rarity": "epic", "collection": "space_opera", "desc": "A violet energy field hums along your edge.",
		"swatch": [Color("ffffff"), Color("6a3cff"), Color("3ad6ff")],
		"base": Color("6a3cff"), "tip": Color("3ad6ff", 0.0), "height": 0.4, "flare": 0.1, "blend": "mix",
		"band": 0.14, "boost": 2.2, "falloff": 2.0, "pulse": 0.35,
		"shape": "sparkle", "colors": [Color("ffffff"), Color("c8d8ff"), Color("6a3cff")], "additive": false,
		"amount": 16, "lifetime": 0.8, "size": 0.14, "rise": Vector2(0.1, 0.3), "gravity": 0.0, "flicker": true},
	"glow_sunset_laser": {"name": "Sunset Laser", "rarity": "epic", "collection": "synthwave", "desc": "A hot-pink laser line with sunset sparks.",
		"swatch": [Color("ffb020"), Color("ff4fa8"), Color("2a1048")],
		"base": Color("ff4fa8"), "tip": Color("ffb020", 0.0), "height": 0.35, "flare": 0.05, "blend": "mix",
		"band": 0.16, "boost": 2.4, "falloff": 2.0, "pulse": 0.2,
		"shape": "sparkle", "colors": [Color("ffffff"), Color("ffb020"), Color("ff4fa8")], "additive": false,
		"amount": 12, "lifetime": 0.6, "size": 0.14, "rise": Vector2(0.0, 0.15), "gravity": 0.0, "flicker": true},
	"glow_steam_vent": {"name": "Steam Vents", "rarity": "rare", "collection": "steampunk", "desc": "Puffs of steam hiss up along your edge.",
		"swatch": [Color("ffffff"), Color("f2ece2"), Color("c8a070")],
		"base": Color("e8e2d8", 0.8), "tip": Color("ffffff", 0.0), "height": 0.9, "flare": 0.5, "blend": "mix",
		"tongues": 0.4, "freq": 4.0, "speed": 1.0, "falloff": 0.6,
		"shape": "puff", "colors": [Color("ffffff", 0.0), Color("f2ece2", 0.8), Color("d8d0c4", 0.0)], "additive": false,
		"amount": 24, "lifetime": 1.4, "size": 0.4, "rise": Vector2(0.3, 0.6), "gravity": 0.2, "spin": 40.0},
	"glow_golden_sands": {"name": "Golden Sands", "rarity": "rare", "collection": "ancient_egypt", "desc": "Glittering desert sand drifts along your edge.",
		"swatch": [Color("fff1b0"), Color("e8c078"), Color("c8944a")],
		"base": Color("e8c078"), "tip": Color("fff1b0", 0.0), "height": 0.45, "flare": 0.3, "blend": "mix",
		"tongues": 0.5, "freq": 6.0, "speed": 1.2, "falloff": 0.7,
		"shape": "dot", "colors": [Color("fff1b0"), Color("e8c078"), Color("c8944a")], "additive": false,
		"amount": 40, "lifetime": 1.2, "size": 0.08, "rise": Vector2(0.2, 0.5), "gravity": 0.1},
	"glow_divine": {"name": "Halo Rim", "rarity": "epic", "collection": "greek_gods", "desc": "A soft golden halo lines your side.",
		"swatch": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")],
		"base": Color("ffe9a0"), "tip": Color("ffffff", 0.0), "height": 0.5, "flare": 0.2, "blend": "add",
		"band": 0.2, "boost": 1.8, "falloff": 1.2, "pulse": 0.25,
		"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "additive": true,
		"amount": 18, "lifetime": 1.2, "size": 0.16, "rise": Vector2(0.2, 0.5), "gravity": 0.0},
	"glow_firefly_edge": {"name": "Firefly Edge", "rarity": "rare", "collection": "philippine_myths", "desc": "Fireflies blink along a mossy edge.",
		"swatch": [Color("e8ffa0"), Color("9be15d"), Color("2a5a2a")],
		"base": Color("2f6a2a"), "tip": Color("9be15d", 0.0), "height": 0.3, "flare": 0.3, "blend": "mix",
		"tongues": 0.3, "freq": 5.0, "speed": 0.6, "falloff": 0.8,
		"shape": "dot", "colors": [Color("ffffff"), Color("e8ffa0"), Color("9be15d")], "additive": true,
		"amount": 26, "lifetime": 2.0, "size": 0.12, "rise": Vector2(0.05, 0.25), "gravity": 0.0, "flicker": true},
	"glow_toxic_ooze": {"name": "Bubbling Goo", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Green goo bubbles along your edge.",
		"swatch": [Color("d4ff3a"), Color("7ddc3a"), Color("3a8a1f")],
		"base": Color("5a9a2a"), "tip": Color("d4ff3a"), "height": 0.4, "flare": 0.3, "blend": "mix",
		"tongues": 0.7, "freq": 8.0, "speed": 0.8, "falloff": 0.5,
		"shape": "bubble", "colors": [Color("e8ff9a"), Color("9be15d"), Color("5a9a2a")], "additive": false,
		"amount": 24, "lifetime": 1.0, "size": 0.16, "rise": Vector2(0.1, 0.35), "gravity": 0.1},
	"glow_stage_neon": {"name": "Stage Neon", "rarity": "epic", "collection": "concert_stage", "desc": "A magenta neon strip pulsing to the music.",
		"swatch": [Color("ff2bd6"), Color("3ad6ff"), Color("1d1736")],
		"base": Color("ff2bd6"), "tip": Color("3ad6ff", 0.0), "height": 0.35, "flare": 0.05, "blend": "mix",
		"band": 0.16, "boost": 2.4, "falloff": 2.2, "pulse": 0.5,
		"shape": "note", "colors": [Color("ffffff"), Color("ff8ff0"), Color("3ad6ff")], "additive": false,
		"amount": 10, "lifetime": 1.0, "size": 0.16, "rise": Vector2(0.2, 0.4), "gravity": 0.0},
	"glow_pastel_ribbon": {"name": "Pastel Ribbon", "rarity": "epic", "collection": "magical_sparkle", "desc": "A pink ribbon of light with floating hearts.",
		"swatch": [Color("ffffff"), Color("ffc2e0"), Color("b84dff")],
		"base": Color("ff8ec0"), "tip": Color("ffffff", 0.0), "height": 0.4, "flare": 0.2, "blend": "mix",
		"band": 0.14, "boost": 1.6, "falloff": 1.4, "pulse": 0.3,
		"shape": "heart", "colors": [Color("ffffff"), Color("ffc2e0"), Color("ff8ec0")], "additive": false,
		"amount": 14, "lifetime": 1.4, "size": 0.14, "rise": Vector2(0.2, 0.4), "gravity": 0.0},
	# --- Wave 2: edge tiles (BoardTiles) repeated along the edge, animated by the tile shader ------
	"glow_marquee": {"name": "Marquee Lights", "rarity": "rare", "collection": "concert_stage", "desc": "A row of theatre bulbs chases round your side of the board.",
		"swatch": [Color("ffd23f"), Color("fff1c8"), Color("2a1f40")],
		"tile": {"name": "bulb", "len": 0.3, "height": 0.24, "flare": 0.06, "palette": [Color("ffd23f"), Color("fff1c8")], "chase": 3.0,
			"chase_speed": 6.0, "dim": 0.45, "boost": 1.2},
		"under": {"base": Color("ffcf3f", 0.45), "tip": Color("fff1c8", 0.0), "height": 0.4, "flare": 0.2, "blend": "mix", "falloff": 1.8, "pulse": 0.3}},
	"glow_parol_lights": {"name": "Parol Lights", "rarity": "epic", "season": "christmas", "desc": "A string of twinkling parol stars hangs along your edge.",
		"swatch": [Color("e8344e"), Color("ffcf3f"), Color("3ddc84"), Color("3d8bff")],
		"tile": {"name": "parol_light", "len": 0.5, "height": 0.4, "flare": 0.08, "twinkle": 0.35, "twinkle_color": Color("fffbe6"), "boost": 1.1,
			"palette": [Color("e8344e"), Color("ffcf3f"), Color("3ddc84"), Color("3d8bff"), Color("ff8ec0")]},
		"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "amount": 18, "lifetime": 1.0, "size": 0.1,
		"rise": Vector2(0.05, 0.15), "gravity": 0.0, "flicker": true},
	"glow_banderitas": {"name": "Fiesta Banderitas", "rarity": "rare", "season": "fiesta", "desc": "Strings of bright banderitas flutter between bamboo poles.",
		"swatch": [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff")],
		"tile": {"name": "bunting", "len": 0.62, "height": 0.3, "flare": 0.05, "cells": 2.0, "wave": 0.025,
			"palette": [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff"), Color("ff8a1f"), Color("b84dff")]}},
	"glow_picket": {"name": "Picket Fence", "rarity": "common", "collection": "classics", "desc": "A white picket fence around your side, with butterflies.",
		"swatch": [Color("ffffff"), Color("e2deee"), Color("ff8ec0")],
		"tile": {"name": "picket", "len": 0.2, "height": 0.3},
		"shape": "butterfly", "colors": [Color.WHITE, Color.WHITE, Color.WHITE], "amount": 6, "lifetime": 2.6, "size": 0.14,
		"rise": Vector2(0.05, 0.2), "gravity": 0.0, "spin": 30.0, "upright": true},
	"glow_graveyard": {"name": "Graveyard Gate", "rarity": "rare", "collection": "spooky", "desc": "A wrought-iron fence rises from a creeping graveyard mist.",
		"swatch": [Color("2a2236"), Color("9ab8a0"), Color("5a4a7a")],
		"tile": {"name": "iron_fence", "len": 0.18, "height": 0.4},
		"under": {"base": Color("9ab8a0", 0.6), "tip": Color("c8d8cc", 0.0), "height": 0.35, "flare": 0.4, "tongues": 0.5, "freq": 2.5, "speed": 0.6,
			"falloff": 1.2, "blend": "mix"},
		"shape": "puff", "colors": [Color("d8e8d8", 0.0), Color("b8ccbc", 0.5), Color("8aa090", 0.0)], "amount": 16, "lifetime": 2.4, "size": 0.5,
		"rise": Vector2(0.05, 0.15), "gravity": 0.0, "spin": 20.0},
	"glow_bamboo": {"name": "Bamboo Fence", "rarity": "rare", "collection": "samurai_ronin", "desc": "A rope-tied bamboo fence, with leaves drifting by.",
		"swatch": [Color("9fd86a"), Color("6fae3f"), Color("b8864a")],
		"tile": {"name": "bamboo", "len": 0.26, "height": 0.42},
		"shape": "leaf", "colors": [Color("9be15d"), Color("7ab85a"), Color("5a8a2a")], "amount": 8, "lifetime": 2.0, "size": 0.12,
		"rise": Vector2(0.05, 0.2), "gravity": -0.15, "spin": 160.0},
	"glow_battlements": {"name": "Castle Battlements", "rarity": "epic", "collection": "fantasy_kingdom", "desc": "Stone battlements guard your side, lit by torches.",
		"swatch": [Color("d8d4e6"), Color("bcb8cc"), Color("ff8a1f")],
		"tile": {"name": "battlement", "len": 0.5, "height": 0.3},
		"shape": "flame", "colors": [Color("fff36b"), Color("ffa21f"), Color("ff3d1f")], "amount": 10, "lifetime": 0.6, "size": 0.13,
		"rise": Vector2(0.2, 0.35), "gravity": 0.4},
	"glow_caution": {"name": "Caution Tape", "rarity": "common", "collection": "kaiju_attack", "desc": "Do not cross! Your side is taped off.",
		"swatch": [Color("ffd23f"), Color("1d1736"), Color("8a8698")],
		"tile": {"name": "caution", "len": 0.75, "height": 0.34, "wave": 0.015}},
	"glow_candy_rail": {"name": "Candy Cane Rail", "rarity": "rare", "collection": "cute_candy", "desc": "A peppermint-striped rail runs round your side, stripes swirling.",
		"swatch": [Color("ffffff"), Color("e8344e"), Color("ffc2d8")],
		"tile": {"name": "candy_rail", "len": 0.3, "height": 0.1, "out": 0.06, "scroll": 0.6},
		"shape": "sparkle", "colors": [Color("ffffff"), Color("ffe3ee"), Color("ff8ec0")], "amount": 10, "lifetime": 0.8, "size": 0.1,
		"rise": Vector2(0.05, 0.2), "gravity": 0.0, "flicker": true},
	"glow_piano": {"name": "Piano Keys", "rarity": "epic", "collection": "concert_stage", "desc": "A keyboard lies round your side, its keys lighting up as music plays.",
		"swatch": [Color("ffffff"), Color("1d1736"), Color("ffe14d")],
		"tile": {"name": "piano", "len": 0.84, "height": 0.05, "flare": 0.32, "cells": 7.0, "twinkle": 0.18, "twinkle_color": Color("ffe14d")},
		"shape": "note", "colors": [Color("ffffff"), Color("e8d8ff"), Color("b84dff")], "amount": 10, "lifetime": 1.4, "size": 0.16,
		"rise": Vector2(0.2, 0.4), "gravity": 0.0},
	"glow_equalizer": {"name": "Equalizer", "rarity": "epic", "collection": "synthwave", "desc": "Equaliser bars bounce to the beat all along your edge.",
		"swatch": [Color("3ddc84"), Color("ffd23f"), Color("ff4f5a")],
		"tile": {"name": "eq_bar", "len": 0.16, "height": 0.5, "flare": 0.04, "level": 1.0, "level_speed": 5.0, "level_steps": 10.0, "level_min": 0.15},
		"under": {"base": Color("ff4fa8", 0.5), "tip": Color("8a2bd6", 0.0), "height": 0.5, "flare": 0.2, "falloff": 2.0, "blend": "mix", "pulse": 0.4}},
	"glow_lit_fuse": {"name": "Lit Fuse", "rarity": "epic", "season": "new_year", "desc": "A fizzing spark races along a fuse round your side. Countdown!",
		"swatch": [Color("c8925a"), Color("fff1b0"), Color("ffcf3f")],
		"tile": {"name": "fuse", "len": 0.4, "height": 0.12, "flare": 0.08, "runner_gap": 6.0, "runner_speed": 1.3, "burn": 2.0, "runner_color": Color("fff1b0")},
		"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "additive": true, "amount": 26, "lifetime": 0.4,
		"size": 0.15, "rise": Vector2(0.2, 0.6), "gravity": -1.0, "flicker": true},
	"glow_circuit": {"name": "Circuit Trace", "rarity": "rare", "collection": "cyber_neon", "desc": "Pulses of light race along circuit traces round your side.",
		"swatch": [Color("13203a"), Color("2ef6ff"), Color("ffffff")],
		"tile": {"name": "circuit", "len": 0.9, "height": 0.26, "flare": 0.12, "runner_gap": 2.5, "runner_speed": 2.6, "runner_color": Color("ffffff"),
			"boost": 1.15}},
	"glow_paint_drips": {"name": "Paint Drips", "rarity": "rare", "collection": "street_graffiti", "desc": "Rainbow paint drips down the side of the board.",
		"swatch": [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff")],
		"tile": {"name": "drips", "hang": true, "len": 0.32, "height": 0.3, "level": 1.0, "level_speed": 0.7, "level_min": 0.55,
			"palette": [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff"), Color("b84dff"), Color("ff8a1f")]}},
	"glow_icicles": {"name": "Icicles", "rarity": "rare", "collection": "ice_snow", "desc": "Glinting icicles hang from your side under a cap of snow.",
		"swatch": [Color("ffffff"), Color("bfefff"), Color("5cc6e6")],
		"tile": {"name": "icicles", "hang": true, "len": 0.3, "height": 0.3, "twinkle": 0.15, "twinkle_color": Color("ffffff")},
		"shape": "snowflake", "colors": [Color("ffffff"), Color("dff6ff"), Color("bfefff")], "amount": 14, "lifetime": 2.0, "size": 0.1,
		"rise": Vector2(0.05, 0.2), "gravity": -0.1, "spin": 90.0},
	"glow_balete_vines": {"name": "Balete Vines", "rarity": "rare", "collection": "philippine_myths", "desc": "Vines from the old balete tree hang over your side, with fireflies.",
		"swatch": [Color("3f8a3a"), Color("5cbf4a"), Color("e8ffa0")],
		"tile": {"name": "vines", "hang": true, "len": 0.48, "height": 0.32, "lean": 0.08, "lean_rate": 1.0},
		"shape": "dot", "colors": [Color("ffffff"), Color("e8ffa0"), Color("9be15d")], "additive": true, "amount": 16, "lifetime": 2.0, "size": 0.07,
		"rise": Vector2(0.05, 0.2), "gravity": 0.0, "flicker": true},
	"glow_searchlights": {"name": "Searchlights", "rarity": "epic", "collection": "military_classic", "desc": "Searchlight beams sweep the sky over your side.",
		"swatch": [Color("ffffff"), Color("e8eef8"), Color("4a4a5a")],
		"tile": {"name": "beam", "len": 1.7, "height": 1.5, "lean": 0.45, "lean_rate": 0.8, "alpha": 0.9}},
	"glow_meadow": {"name": "Meadow Grass", "rarity": "common", "collection": "nature_garden", "desc": "Tall grass and little flowers sway along your edge.",
		"swatch": [Color("5cbf4a"), Color("3fa04a"), Color("ffffff")],
		"tile": {"name": "grass", "len": 0.32, "height": 0.18, "lean": 0.12, "lean_rate": 1.6},
		"shape": "butterfly", "colors": [Color.WHITE, Color.WHITE, Color.WHITE], "amount": 5, "lifetime": 2.6, "size": 0.12,
		"rise": Vector2(0.05, 0.2), "gravity": 0.0, "spin": 30.0, "upright": true},
	"glow_aurora": {"name": "Aurora Curtain", "rarity": "legendary", "collection": "ice_snow", "desc": "Curtains of northern lights ripple up from your side.",
		"swatch": [Color("3ddc84"), Color("3ddcb0"), Color("b84dff")],
		"tile": {"name": "aurora", "len": 0.7, "height": 0.95, "flare": 0.3, "lean": 0.25, "lean_rate": 0.6, "scroll": 0.12, "wave": 0.06, "boost": 1.15,
			"alpha": 0.8},
		"shape": "star", "colors": [Color("ffffff"), Color("e9f8ff"), Color("b8f0d8")], "amount": 10, "lifetime": 1.6, "size": 0.08,
		"rise": Vector2(0.1, 0.4), "gravity": 0.0, "flicker": true},
	"glow_pixel_blaze": {"name": "8-Bit Blaze", "rarity": "rare", "collection": "arcade_8bit", "desc": "Chunky pixel flames flicker along your edge.",
		"swatch": [Color("ffe14d"), Color("ff8a1f"), Color("e8341c")],
		"tile": {"name": "pixel_flame", "len": 0.14, "height": 0.4, "level": 1.0, "level_speed": 9.0, "level_steps": 8.0, "level_min": 0.35},
		"shape": "square", "colors": [Color("ffe14d"), Color("ff8a1f"), Color("e8341c")], "amount": 16, "lifetime": 0.6, "size": 0.05,
		"rise": Vector2(0.3, 0.6), "gravity": 0.3},
	"glow_snowbank": {"name": "Snowbank", "rarity": "common", "season": "christmas", "desc": "A bank of sparkling snow with sprigs of holly, and snow falling.",
		"swatch": [Color("ffffff"), Color("dceaf8"), Color("e8344e")],
		"tile": {"name": "snowbank", "len": 0.8, "height": 0.26, "flare": 0.08, "twinkle": 0.12, "twinkle_color": Color("ffffff")},
		"shape": "snowflake", "colors": [Color("ffffff"), Color("ffffff"), Color("dff6ff")], "amount": 20, "lifetime": 2.0, "size": 0.09,
		"rise": Vector2(0.4, 0.7), "gravity": -0.6, "spin": 90.0},
	"glow_halftone": {"name": "Halftone Pop", "rarity": "rare", "collection": "comic_hero", "desc": "A comic-book halftone band rolls round your side. POW!",
		"swatch": [Color("ffd23f"), Color("ff4f5a"), Color("1d1736")],
		"tile": {"name": "halftone", "len": 0.36, "height": 0.3, "flare": 0.1, "scroll": 0.5},
		"shape": "star", "colors": [Color("ffffff"), Color("ffe14d"), Color("ff9f1c")], "amount": 8, "lifetime": 0.9, "size": 0.12,
		"rise": Vector2(0.3, 0.5), "gravity": 0.0, "spin": 180.0},
	"glow_banig": {"name": "Banig Weave", "rarity": "rare", "collection": "pinoy_life", "desc": "A border of colourful woven banig mat lines your side.",
		"swatch": [Color("e83a9a"), Color("2fae6a"), Color("ffcf3f"), Color("8a4ad6")],
		"tile": {"name": "banig", "len": 0.4, "height": 0.04, "flare": 0.24},
		"shape": "petal_white", "colors": [Color("ffffff"), Color("ffffff"), Color("f2f6e0")], "amount": 8, "lifetime": 2.0, "size": 0.07,
		"rise": Vector2(0.05, 0.15), "gravity": -0.05, "spin": 120.0},
	"glow_jeepney_chrome": {"name": "Jeepney Chrome", "rarity": "epic", "collection": "pinoy_life", "desc": "A gleaming chrome rail with blinking coloured lights, jeepney style.",
		"swatch": [Color("ffffff"), Color("c8ccd8"), Color("ff4f5a"), Color("3d8bff")],
		"tile": {"name": "chrome_rail", "len": 0.8, "height": 0.2, "flare": 0.08, "cells": 4.0, "chase": 2.0, "chase_speed": 3.0, "chase_lights": true,
			"dim": 0.25, "shine": 0.25},
		"shape": "sparkle", "colors": [Color("ffffff"), Color("ffffff"), Color("e8eef8")], "amount": 10, "lifetime": 0.6, "size": 0.1,
		"rise": Vector2(0.0, 0.1), "gravity": 0.0, "flicker": true},
	"glow_greek_key": {"name": "Greek Key", "rarity": "rare", "collection": "greek_gods", "desc": "A marble border with a golden meander, glinting in the sun.",
		"swatch": [Color("f4f0e8"), Color("d4a017"), Color("8ab84a")],
		"tile": {"name": "meander", "len": 0.3, "height": 0.05, "flare": 0.2, "shine": 0.2},
		"shape": "leaf", "colors": [Color("c8e88a"), Color("8ab84a"), Color("5a8a2a")], "amount": 8, "lifetime": 2.0, "size": 0.12,
		"rise": Vector2(0.05, 0.2), "gravity": -0.1, "spin": 160.0},
	"glow_hex_shield": {"name": "Hex Shield", "rarity": "epic", "collection": "giant_robots", "desc": "A wall of hexagon force field flickers up from your edge.",
		"swatch": [Color("3ad6ff"), Color("3a8aff"), Color("ffffff")],
		"tile": {"name": "hexwall", "len": 0.3, "height": 0.62, "cells": 2.0, "twinkle": 0.25, "twinkle_color": Color("ffffff"), "boost": 1.2},
		"under": {"base": Color("3a8aff", 0.5), "tip": Color("3ad6ff", 0.0), "height": 0.5, "flare": 0.1, "falloff": 1.6, "band": 0.1, "boost": 1.6,
			"blend": "mix"}},
	"glow_lucky_lanterns": {"name": "Lucky Lanterns", "rarity": "epic", "season": "lunar_new_year", "desc": "Red paper lanterns glow along your edge for a lucky new year.",
		"swatch": [Color("e8283c"), Color("ffcf3f"), Color("ff6a3a")],
		"tile": {"name": "lantern_string", "len": 0.45, "height": 0.4, "flare": 0.06, "twinkle": 0.3, "twinkle_color": Color("ffe6a0"), "wave": 0.02},
		"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "amount": 12, "lifetime": 1.0, "size": 0.1,
		"rise": Vector2(0.1, 0.3), "gravity": 0.0, "flicker": true},
	"glow_ships_rope": {"name": "Ship's Rope", "rarity": "common", "collection": "treasure_seas", "desc": "A thick rope slung between wooden posts, like a ship's deck rail.",
		"swatch": [Color("d8b070"), Color("a8783a"), Color("8a5a3a")],
		"tile": {"name": "rope_post", "len": 0.9, "height": 0.22}},
}

static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}
static var _shaders: Dictionary = {}  # "glow/mix", "tile/add"... -> Shader, shared by every style


## The glow for `side`'s half (board-local, child of the board), or null for "none".
static func create(side: String, style: String, frame_top: float) -> Node3D:
	if style == NONE or not STYLES.has(style):
		return null
	var s: Dictionary = STYLES[style]
	var root := Node3D.new()
	root.name = "BoardGlow_%s" % side
	var path := _path(side)

	if s.has("base") or not s.has("tile"):
		root.add_child(_ribbon_node(_ribbon(side, s.get("height", 0.4), s.get("flare", 0.2), frame_top), _material(style, s)))
	if s.has("under"):
		var under: Dictionary = s["under"]
		root.add_child(_ribbon_node(_ribbon(side, under.get("height", 0.4), under.get("flare", 0.2), frame_top), _material(style + "/under", under)))
	if s.has("tile"):
		var t: Dictionary = s["tile"]
		var h: float = t.get("height", 0.3)
		var mesh := _ribbon(side, -h if t.get("hang", false) else h, t.get("flare", 0.0), frame_top, t.get("out", 0.04))
		root.add_child(_ribbon_node(mesh, _tile_material(style)))
	if not s.has("shape"):
		return root

	var p := FxSprites.particles(s["shape"], s.get("additive", false), s.get("amount", 30), s.get("lifetime", 1.0), s.get("size", 0.18))
	p.local_coords = true
	p.preprocess = s.get("lifetime", 1.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	var points := PackedVector3Array()
	for i in range(0, path.size(), 3):
		var at: Vector2 = path[i][0] + path[i][1] * 0.1
		points.append(Vector3(at.x, frame_top + 0.05, at.y))
	p.emission_points = points
	p.direction = Vector3.UP
	p.spread = 25.0
	var rise: Vector2 = s.get("rise", Vector2(0.2, 0.4))
	p.initial_velocity_min = rise.x
	p.initial_velocity_max = rise.y
	p.gravity = Vector3(0.0, s.get("gravity", 0.0), 0.0)
	if s.get("upright", false):
		p.angle_min = -12.0
		p.angle_max = 12.0
	else:
		FxTextures.random_angle(p, s["shape"])
	var spin: float = s.get("spin", 0.0)
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.3), Vector2(0.2, 1.0), Vector2(0.8, 0.9), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient(s["colors"])
	if s.get("rainbow_particles", false):
		p.color_initial_ramp = FxTextures.rainbow()
	if s.get("flicker", false):
		p.randomness = 1.0
		p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(1.0, 0.7)])
	root.add_child(p)
	return root


static func _ribbon_node(mesh: ArrayMesh, material: ShaderMaterial) -> MeshInstance3D:
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = mesh
	ribbon.material_override = material
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ribbon


## Points along the outside of the frame for one half: [[position (x, z), outward normal, distance]].
static func _path(side: String) -> Array:
	var key := "path/" + side
	if _meshes.has(key):
		return _meshes[key]
	var flip := 1.0 if side == Ranks.WHITE else -1.0
	var pts: Array = []
	var step := 0.1
	var add := func(at: Vector2, normal: Vector2) -> void:
		pts.append([Vector2(at.x, at.y * flip), Vector2(normal.x, normal.y * flip)])
	# Left edge, from the centre line out to the corner.
	var z := 0.0
	while z < HALF_Z - CORNER:
		add.call(Vector2(-HALF_X, z), Vector2(-1, 0))
		z += step
	for i in 9:
		var a := PI - (PI / 2.0) * i / 8.0
		var n := Vector2(cos(a), sin(a))
		add.call(Vector2(-HALF_X + CORNER, HALF_Z - CORNER) + n * CORNER, n)
	var x := -HALF_X + CORNER + step
	while x < HALF_X - CORNER:
		add.call(Vector2(x, HALF_Z), Vector2(0, 1))
		x += step
	for i in 9:
		var a := PI / 2.0 - (PI / 2.0) * i / 8.0
		var n := Vector2(cos(a), sin(a))
		add.call(Vector2(HALF_X - CORNER, HALF_Z - CORNER) + n * CORNER, n)
	z = HALF_Z - CORNER - step
	while z >= 0.0:
		add.call(Vector2(HALF_X, z), Vector2(1, 0))
		z -= step
	# Running distance for the shader's U coordinate.
	var dist := 0.0
	for i in pts.size():
		if i > 0:
			dist += (pts[i][0] - pts[i - 1][0]).length()
		pts[i].append(dist)
	_meshes[key] = pts
	return pts


## A ribbon standing on the frame edge (`out` outside it) and flaring outward, so it reads from
## above too; a negative height hangs it down the frame's side instead.
static func _ribbon(side: String, height: float, flare: float, frame_top: float, out := 0.04) -> ArrayMesh:
	var key := "ribbon/%s/%s/%s/%s/%s" % [side, height, flare, frame_top, out]
	if _meshes.has(key):
		return _meshes[key]
	var path := _path(side)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size() - 1:
		var a: Array = path[i]
		var b: Array = path[i + 1]
		var a0 := Vector3(a[0].x, frame_top, a[0].y) + Vector3(a[1].x, 0, a[1].y) * out
		var b0 := Vector3(b[0].x, frame_top, b[0].y) + Vector3(b[1].x, 0, b[1].y) * out
		var a1 := a0 + Vector3(a[1].x * flare, height, a[1].y * flare)
		var b1 := b0 + Vector3(b[1].x * flare, height, b[1].y * flare)
		var ua: float = a[2]
		var ub: float = b[2]
		for v: Array in [[a0, Vector2(ua, 0)], [b0, Vector2(ub, 0)], [b1, Vector2(ub, 1)],
				[a0, Vector2(ua, 0)], [b1, Vector2(ub, 1)], [a1, Vector2(ua, 1)]]:
			st.set_uv(v[1])
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh


## The flame / mist / tube ribbon shader, one per blend mode for every style.
static func _glow_shader(mix: bool) -> Shader:
	var key := "glow/%s" % mix
	if not _shaders.has(key):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, %s, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 tip_color : source_color = vec4(1.0);
uniform float tongues = 0.0;
uniform float freq = 6.0;
uniform float speed = 1.5;
uniform float pulse = 0.0;
uniform float rainbow = 0.0;
uniform float band = 0.0;
uniform float boost = 1.0;
uniform float falloff = 1.5;
vec3 hue(float h) { return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0); }
float wave(float x) { return sin(x) * 0.5 + 0.5; }
void fragment() {
	float x = UV.x;
	float y = UV.y;
	// Flame / mist tongues: how high the effect reaches at this point of the edge.
	float reach = wave(x * freq + TIME * speed) * 0.6 + wave(x * freq * 2.3 - TIME * speed * 1.7) * 0.4;
	reach = mix(1.0, 0.25 + 0.75 * reach, tongues);
	float h = clamp(y / max(reach, 0.05), 0.0, 1.0);
	float a = pow(1.0 - h, falloff) * step(y, reach + 0.001);
	a *= 1.0 - pulse * 0.45 * (0.5 + 0.5 * sin(TIME * 3.0 + x * 2.0));
	vec3 c = mix(base_color.rgb, tip_color.rgb, h);
	c = mix(c, hue(fract(x * 0.12 - TIME * 0.25)), rainbow);
	float tube = band > 0.0 ? 1.0 - smoothstep(band * 0.35, band, abs(y - band * 0.6)) : 0.0;
	ALBEDO = mix(c * boost, base_color.rgb * boost + vec3(0.35), tube);
	ALPHA = clamp(a * mix(base_color.a, tip_color.a, h) + tube * 0.9, 0.0, 1.0);
}
""" % ("blend_mix" if mix else "blend_add")
		_shaders[key] = shader
	return _shaders[key]


static func _material(key: String, s: Dictionary) -> ShaderMaterial:
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = _glow_shader(s.get("blend", "add") == "mix")
	m.set_shader_parameter("base_color", s.get("base", Color.WHITE))
	m.set_shader_parameter("tip_color", s.get("tip", Color.WHITE))
	m.set_shader_parameter("tongues", s.get("tongues", 0.0))
	m.set_shader_parameter("freq", s.get("freq", 6.0))
	m.set_shader_parameter("speed", s.get("speed", 1.5))
	m.set_shader_parameter("pulse", s.get("pulse", 0.0))
	m.set_shader_parameter("rainbow", s.get("rainbow", 0.0))
	m.set_shader_parameter("band", s.get("band", 0.0))
	m.set_shader_parameter("boost", s.get("boost", 1.0))
	m.set_shader_parameter("falloff", s.get("falloff", 1.5))
	m.render_priority = 1
	_materials[key] = m
	return m


# --- Edge tiles ----------------------------------------------------------------------------------
# A BoardTiles picture repeated along the ribbon, animated by one shared shader.
# Tile keys: name (BoardTiles), len (world length of one tile), height, flare, out, hang (down the
# frame's side), blend, scroll (tiles/s), wave (bob), lean / lean_rate (sway), palette (tints the
# whites and greys, one colour per cell), cells (per tile), chase / chase_speed / chase_lights
# (marquee bulbs: one cell in every `chase` goes dark in turn, or only the coloured lights), dim, twinkle (chance a
# cell lights up) / twinkle_color, level / level_speed / level_steps / level_min (each cell's
# height bounces, like an equaliser), runner_gap / runner_speed / runner_color / burn (sparks
# running along, charring what they passed), shine (a chrome glint sweeping along), boost, alpha.

static func _tile_shader(mix: bool) -> Shader:
	var key := "tile/%s" % mix
	if not _shaders.has(key):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, %s, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tile_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float tile_len = 0.5;
uniform float hang = 0.0;
uniform float scroll = 0.0;
uniform float wave = 0.0;
uniform float lean = 0.0;
uniform float lean_rate = 1.2;
uniform vec4 pal0 : source_color = vec4(1.0);
uniform vec4 pal1 : source_color = vec4(1.0);
uniform vec4 pal2 : source_color = vec4(1.0);
uniform vec4 pal3 : source_color = vec4(1.0);
uniform vec4 pal4 : source_color = vec4(1.0);
uniform vec4 pal5 : source_color = vec4(1.0);
uniform float pal_count = 0.0;
uniform float cells = 1.0;
uniform float chase = 0.0;
uniform float chase_speed = 4.0;
uniform float chase_lights = 0.0;
uniform float dim = 0.3;
uniform float twinkle = 0.0;
uniform vec4 twinkle_color : source_color = vec4(1.0);
uniform float level = 0.0;
uniform float level_speed = 3.0;
uniform float level_steps = 0.0;
uniform float level_min = 0.25;
uniform float runner_gap = 0.0;
uniform float runner_speed = 1.5;
uniform vec4 runner_color : source_color = vec4(1.0, 0.9, 0.4, 1.0);
uniform float burn = 0.0;
uniform float shine = 0.0;
uniform float boost = 1.0;
uniform float alpha = 1.0;

float hash(float n) { return fract(sin(n * 127.1 + 11.3) * 43758.5453); }
vec3 palette(float i) {
	int k = int(mod(i, max(pal_count, 1.0)));
	return k == 0 ? pal0.rgb : k == 1 ? pal1.rgb : k == 2 ? pal2.rgb : k == 3 ? pal3.rgb : k == 4 ? pal4.rgb : pal5.rgb;
}
void vertex() {
	VERTEX.y += wave * sin(UV.x * 2.6 + TIME * 2.4) * UV.y;
}
void fragment() {
	float along = UV.x / tile_len - TIME * scroll;
	float v = hang > 0.5 ? UV.y : 1.0 - UV.y;
	float reach = UV.y;  // 0 at the frame, 1 at the ribbon's far end
	float tile_i = floor(along);
	along += lean * reach * sin(TIME * lean_rate + tile_i * 1.7);
	float cell = floor(along * cells);
	vec4 t = texture(tile_tex, vec2(along, v));
	vec3 c = t.rgb;
	float a = t.a;
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	float plain = 1.0 - smoothstep(0.08, 0.22, sat);
	float lum = max(t.r, max(t.g, t.b));
	if (pal_count > 0.0) {
		c = mix(c, c * palette(cell), plain);
	}
	if (chase > 0.0) {
		float lit = mod(cell - floor(TIME * chase_speed), chase) < chase - 1.0 ? 1.0 : 0.0;
		float m = chase_lights > 0.5 ? smoothstep(0.2, 0.35, sat) : 1.0;
		c *= mix(1.0, mix(dim, 1.0, lit), m);
		a *= mix(1.0, mix(0.55, 1.0, lit), m * (1.0 - step(0.9, a)));
	}
	if (twinkle > 0.0) {
		float on = step(1.0 - twinkle, hash(cell * 7.0 + floor(TIME * 2.5 + hash(cell) * 4.0)));
		c = mix(c, twinkle_color.rgb * 1.25, on * smoothstep(0.7, 0.95, lum) * plain);
	}
	if (level > 0.0) {
		float f = 0.5 + 0.5 * sin(TIME * level_speed * (0.6 + hash(cell + 3.0)) + hash(cell) * 6.2832);
		float top = mix(level_min, 1.0, f);
		if (level_steps > 0.0) {
			top = ceil(top * level_steps) / level_steps;
		}
		a *= step(reach, top);
	}
	if (runner_gap > 0.0) {
		float behind = fract((TIME * runner_speed - UV.x) / runner_gap) * runner_gap;
		float spark = exp(-behind * 9.0) + exp(-(runner_gap - behind) * 40.0);
		if (burn > 0.0) {
			c = mix(c, c * 0.22, step(behind, burn) * (1.0 - spark));
			a = max(a, spark * runner_color.a * (1.0 - smoothstep(0.2, 0.5, abs(v - 0.5))));
			c += runner_color.rgb * spark * 1.6;
		} else {
			c += runner_color.rgb * spark * 1.4 * smoothstep(0.45, 0.8, lum);
		}
	}
	if (shine > 0.0) {
		float sweep = fract(along * 0.2 - TIME * shine);
		c += vec3(0.75) * exp(-pow((sweep - 0.5) * 14.0, 2.0)) * plain;
	}
	ALBEDO = c * boost;
	ALPHA = clamp(a * alpha, 0.0, 1.0);
}
""" % ("blend_mix" if mix else "blend_add")
		_shaders[key] = shader
	return _shaders[key]


static func _tile_material(style: String) -> ShaderMaterial:
	var key := "%s/tile" % style
	if _materials.has(key):
		return _materials[key]
	var t: Dictionary = STYLES[style]["tile"]
	var m := ShaderMaterial.new()
	m.shader = _tile_shader(t.get("blend", "mix") == "mix")
	m.set_shader_parameter("tile_tex", FxSprites.texture(str(t["name"])))
	m.set_shader_parameter("tile_len", t.get("len", 0.5))
	m.set_shader_parameter("hang", 1.0 if t.get("hang", false) else 0.0)
	var palette: Array = t.get("palette", [])
	m.set_shader_parameter("pal_count", float(mini(palette.size(), 6)))
	for i in mini(palette.size(), 6):
		m.set_shader_parameter("pal%d" % i, palette[i])
	for param: String in ["scroll", "wave", "lean", "lean_rate", "cells", "chase", "chase_speed", "dim", "twinkle", "level",
			"level_speed", "level_steps", "level_min", "runner_gap", "runner_speed", "burn", "shine", "boost", "alpha"]:
		if t.has(param):
			m.set_shader_parameter(param, float(t[param]))
	m.set_shader_parameter("chase_lights", 1.0 if t.get("chase_lights", false) else 0.0)
	for param: String in ["twinkle_color", "runner_color"]:
		if t.has(param):
			m.set_shader_parameter(param, t[param])
	m.render_priority = 1
	_materials[key] = m
	return m
