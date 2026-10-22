class_name EntranceStyles
extends RefCounted
## Deploy entrances: how a side's army appears on the board when a match starts (dropping in,
## rising from the ground, parachuting, beaming down, marching in...). Both players see each
## side's own entrance. The pieces arrive one after another in a short wave (about 1.4 s in all);
## the board waits for them before it takes input, so nobody grabs a piece mid-air. An entrance
## only moves pieces into their places and adds dust or sparkles; enemy pieces stay blank.
## Reduced effects (AmbienceFX.reduced) use fewer particles.
##
## A few entrances bring a carrier across the board (a jeepney, a flying saucer, a dragon) that drops
## each piece off as it passes; those take a little longer (duration(slug)). Nothing an entrance adds
## outlives it: props (in the PROP group) free themselves, and skip() lands every piece at once and
## clears them.

const DEFAULT := "entrance_drop"
const STAGGER := 0.8  ## From the first piece's start to the last one's.
const PIECE_TIME := 0.55  ## Each piece's own arrival.
const LEAD := 0.25  ## Carriers: when the first piece leaves the carrier...
const SWEEP := 1.0  ## ...and how much later the last one does.
const PROP := "entrance_props"  ## The group every node an entrance adds belongs to.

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
	# --- Wave 1 ---
	"entrance_bounce": {"name": "Bouncy Drop", "rarity": "common", "collection": "toys_fun", "kind": "bounce",
		"desc": "Your pieces drop in like rubber balls: boing, boing, and settle.",
		"swatch": [Color("ff5a5f"), Color("ffd23f"), Color("3d8bff")],
		"land": {"shape": "star", "colors": [Color("ffffff"), Color("ffe58a"), Color("ff8a1f")], "amount": 4, "size": 0.14, "speed": 0.8, "gravity": -0.6}},
	"entrance_pixel": {"name": "Pixel Spawn", "rarity": "common", "collection": "arcade_8bit", "kind": "pixel",
		"desc": "Each piece spawns in four chunky steps, like a sprite loading on an old screen.",
		"swatch": [Color("1fae6a"), Color("ffd23f"), Color("1d1736")],
		"start": {"shape": "square", "colors": [Color("ffffff"), Color("4dffb0"), Color("1fae6a")], "amount": 6, "size": 0.12, "speed": 0.9, "gravity": 0.0}},
	"entrance_splash": {"name": "Splash Down", "rarity": "common", "collection": "ocean_water", "kind": "splash",
		"desc": "Plop! Your pieces drop into the board like it's water and bob up.",
		"swatch": [Color("c8f2ff"), Color("1fa0c8"), Color("0f5a8a")],
		"mid": {"shape": "bubble", "colors": [Color("ffffff"), Color("c8f2ff"), Color("6fb8ff", 0.4)], "amount": 7, "size": 0.16, "speed": 1.3, "gravity": -2.2}},
	"entrance_bubble": {"name": "Bubble Float", "rarity": "common", "collection": "cute_candy", "kind": "bubble",
		"desc": "Your army floats down in soap bubbles that pop as they land.",
		"swatch": [Color("e8f8ff"), Color("ffc2e0"), Color("b8f3ff")],
		"land": {"shape": "bubble", "colors": [Color("ffffff"), Color("e8f8ff"), Color("ffc2e0", 0.4)], "amount": 7, "size": 0.16, "speed": 1.2, "gravity": 0.3}},
	"entrance_bloom": {"name": "Blossom Bloom", "rarity": "common", "collection": "sakura_blossom", "kind": "bloom",
		"desc": "Each piece unfurls like a flower bud, shaking off a few petals.",
		"swatch": [Color("ffe3ee"), Color("ff9ec7"), Color("5fbf5a")],
		"land": {"shape": "petal", "colors": [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")], "amount": 6, "size": 0.16, "speed": 0.9, "gravity": -0.4}},
	"entrance_smoke": {"name": "Smoke Bomb", "rarity": "rare", "collection": "ninja_clan", "kind": "smoke",
		"desc": "Poof! A smoke bomb on every square, and your army is already in position.",
		"swatch": [Color("f4f1ff"), Color("6e678c"), Color("1d1736")],
		"start": {"shape": "puff", "colors": [Color("ffffff"), Color("c9c2dd", 0.8), Color("6e678c", 0.3)], "amount": 9, "size": 0.36, "speed": 1.0, "gravity": 0.5}},
	"entrance_lasso": {"name": "Lasso Round-Up", "rarity": "rare", "collection": "wild_west", "kind": "yank",
		"desc": "Yee-haw! Each piece gets roped in from the side and skids into its spot.",
		"swatch": [Color("e8c98a"), Color("c0641e"), Color("6b3e22")],
		"stream": "trail_dust_kick",
		"land": {"shape": "puff", "colors": [Color("f6e7c8"), Color("d9b98a", 0.6)], "amount": 5, "size": 0.22, "speed": 0.7, "gravity": 0.3, "flat": true}},
	"entrance_clockwork": {"name": "Clockwork Wind-Up", "rarity": "rare", "collection": "steampunk", "kind": "screw",
		"desc": "Your pieces wind themselves up out of the board like brass screws.",
		"swatch": [Color("e8c06a"), Color("a8742a"), Color("5a3a1a")],
		"start": {"shape": "gear", "colors": [Color("fff1b0"), Color("e8c06a"), Color("a8742a")], "amount": 4, "size": 0.18, "speed": 0.8, "gravity": -1.0}},
	"entrance_sand": {"name": "Sand Swirl", "rarity": "rare", "collection": "ancient_egypt", "kind": "whirl",
		"desc": "A little whirl of desert sand spins each piece up out of the ground.",
		"swatch": [Color("fbe8b0"), Color("d49a1a"), Color("2a6ab0")],
		"start": {"shape": "puff", "colors": [Color("fbe8b0"), Color("e8c06a", 0.7), Color("b88a3a", 0.3)], "amount": 7, "size": 0.26, "speed": 0.9, "gravity": 0.5, "flat": true}},
	"entrance_olympus": {"name": "Cloud Descent", "rarity": "rare", "collection": "greek_gods", "kind": "cloud",
		"desc": "Down from the mountaintop, each piece rides in on its own little cloud.",
		"swatch": [Color("ffffff"), Color("dff3ff"), Color("4a8ad6")],
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("eef6ff", 0.7)], "amount": 6, "size": 0.28, "speed": 0.7, "gravity": 0.4, "flat": true}},
	"entrance_fireflies": {"name": "Firefly Gathering", "rarity": "rare", "collection": "philippine_myths", "kind": "gather",
		"desc": "Fireflies swarm together on each square and become one of your pieces.",
		"swatch": [Color("1d2a3a"), Color("e8ff7a"), Color("7ad6a0")],
		"gather": [Color("ffffff"), Color("f0ff9a"), Color("a8e05a", 0.0)],
		"land": {"shape": "dot", "colors": [Color("ffffff"), Color("f0ff9a"), Color("a8e05a", 0.0)], "amount": 6, "size": 0.12, "speed": 0.9, "gravity": 0.6}},
	"entrance_grave": {"name": "Grave Rise", "rarity": "rare", "collection": "zombie_outbreak", "kind": "lurch",
		"desc": "The ground breaks and your pieces claw their way up, crooked and jerky.",
		"swatch": [Color("9acd5a"), Color("6a9a2a"), Color("3a2f4a")],
		"start": {"shape": "puff", "colors": [Color("c4a878"), Color("8a6a3e", 0.7), Color("5a3a24", 0.3)], "amount": 6, "size": 0.24, "speed": 1.0, "gravity": -1.2},
		"land": {"shape": "puff", "colors": [Color("d4f5a0", 0.8), Color("9acd5a", 0.5), Color("4a6a2a", 0.2)], "amount": 5, "size": 0.3, "speed": 0.4, "gravity": 0.4, "flat": true}},
	"entrance_stage_lift": {"name": "Stage Lift", "rarity": "rare", "collection": "concert_stage", "kind": "lift",
		"desc": "Spotlights on! Your army rises up through the stage like rock stars.",
		"swatch": [Color("1d1736"), Color("fff1b0"), Color("9a3ad6")],
		"land": {"shape": "square", "colors": [Color.WHITE, Color.WHITE], "amount": 6, "size": 0.1, "speed": 1.4, "gravity": -2.0, "rainbow": true}},
	"entrance_skate": {"name": "Skate In", "rarity": "rare", "collection": "street_graffiti", "kind": "skate",
		"desc": "Your crew skates in from behind and ollies onto their spots.",
		"swatch": [Color("ee5a1a"), Color("3ad6ff"), Color("1d1736")],
		"stream": "trail_spray_paint",
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("e3e0ea", 0.6)], "amount": 4, "size": 0.2, "speed": 0.7, "gravity": 0.2, "flat": true}},
	"entrance_koi": {"name": "Koi Leap", "rarity": "rare", "collection": "great_wave", "kind": "leap",
		"desc": "Each piece leaps in from the side like a koi jumping from a stream.",
		"swatch": [Color("ff8a3d"), Color("ffffff"), Color("2a4a8a")],
		"start": {"shape": "bubble", "colors": [Color("ffffff"), Color("c8f2ff"), Color("6fb8ff", 0.4)], "amount": 5, "size": 0.16, "speed": 1.2, "gravity": -2.0},
		"land": {"shape": "bubble", "colors": [Color("ffffff"), Color("c8f2ff"), Color("6fb8ff", 0.4)], "amount": 6, "size": 0.16, "speed": 1.2, "gravity": -2.0}},
	"entrance_coin_toss": {"name": "Coin Toss", "rarity": "rare", "collection": "royal_gold", "kind": "coin",
		"desc": "Heads or tails? Your pieces flip down like tossed gold coins.",
		"swatch": [Color("fff1b0"), Color("ffd54a"), Color("c8941a")],
		"land": {"shape": "coin", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], "amount": 5, "size": 0.16, "speed": 1.0, "gravity": -1.6}},
	"entrance_coffin": {"name": "Coffin Rise", "rarity": "rare", "collection": "spooky", "kind": "vampire",
		"desc": "Each piece creaks up stiffly from lying flat, like something waking at midnight.",
		"swatch": [Color("2b1740"), Color("8b5cf6"), Color("e8344e")],
		"start": {"shape": "bat", "colors": [Color("4a2a6e"), Color("2b1740"), Color("1d1030")], "amount": 3, "size": 0.22, "speed": 1.2, "gravity": 0.8},
		"land": {"shape": "puff", "colors": [Color("e3d6ff", 0.8), Color("8b5cf6", 0.4), Color("2b1740", 0.2)], "amount": 5, "size": 0.26, "speed": 0.5, "gravity": 0.5, "flat": true}},
	"entrance_ice_slide": {"name": "Ice Slide", "rarity": "rare", "collection": "ice_snow", "kind": "slide",
		"desc": "Your army comes sliding in across the ice, spinning to a stop.",
		"swatch": [Color("ffffff"), Color("bfeaff"), Color("4f9ae8")],
		"start": {"shape": "snowflake", "colors": [Color("ffffff"), Color("d9f2ff"), Color("9fd6ff", 0.5)], "amount": 4, "size": 0.14, "speed": 0.6, "gravity": 0.2},
		"land": {"shape": "snowflake", "colors": [Color("ffffff"), Color("d9f2ff"), Color("9fd6ff", 0.5)], "amount": 6, "size": 0.14, "speed": 0.9, "gravity": 0.2, "flat": true}},
	"entrance_hologram": {"name": "Hologram Boot-Up", "rarity": "epic", "collection": "cyber_neon", "kind": "holo",
		"desc": "Scan lines sweep up each square and your pieces flicker on, bottom to top.",
		"swatch": [Color("1b1440"), Color("3ad6ff"), Color("ff2bd6")],
		"start": {"shape": "ring", "colors": [Color("e8fbff"), Color("3ad6ff"), Color("ff2bd6", 0.3)], "amount": 2, "size": 0.7, "speed": 0.0, "gravity": 0.0, "flat": true},
		"land": {"shape": "square", "colors": [Color("e8fbff"), Color("3ad6ff"), Color("ff2bd6", 0.3)], "amount": 5, "size": 0.1, "speed": 0.8, "gravity": 0.0}},
	"entrance_drop_pods": {"name": "Drop Pods", "rarity": "epic", "collection": "giant_robots", "kind": "retro",
		"desc": "Your army falls from orbit and fires retro-thrusters just before touchdown.",
		"swatch": [Color("2f6bd8"), Color("dde1e8"), Color("ff8a1f")],
		"stream": "trail_thruster",
		"mid": {"shape": "puff", "colors": [Color("ffffff"), Color("d9d4e8", 0.7), Color("a49dba", 0.3)], "amount": 6, "size": 0.3, "speed": 1.2, "gravity": 0.4, "flat": true}},
	"entrance_thunder": {"name": "Thunder Call", "rarity": "epic", "collection": "norse_vikings", "kind": "strike",
		"desc": "Lightning strikes every square in turn, and there stands your army.",
		"swatch": [Color("1d2a4a"), Color("bfeaff"), Color("ffe14d")],
		"flash": Color("cfeeff"),
		"start": {"shape": "bolt", "colors": [Color("ffffff"), Color("fffbd1"), Color("6fd3ff")], "amount": 3, "size": 0.45, "speed": 1.0, "gravity": 0.0},
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("d9e8ff", 0.7), Color("8fa8d6", 0.3)], "amount": 6, "size": 0.28, "speed": 1.0, "gravity": 0.4, "flat": true}},
	"entrance_magic_circle": {"name": "Magic Circle", "rarity": "epic", "collection": "magical_sparkle", "kind": "summon",
		"desc": "A glowing circle opens on each square and your pieces spin up out of it.",
		"swatch": [Color("ffffff"), Color("ffc2e0"), Color("b84dff")],
		"start": {"shape": "glow_ring", "colors": [Color("ffffff"), Color("ffc2e0"), Color("b84dff", 0.3)], "amount": 2, "size": 0.9, "speed": 0.0, "gravity": 0.0, "flat": true, "lifetime": 0.7},
		"land": {"shape": "sparkle", "colors": [Color("ffffff"), Color("ffe58a"), Color("b84dff")], "amount": 6, "size": 0.16, "speed": 1.0, "gravity": -0.4}},
	"entrance_power_surge": {"name": "Power Surge", "rarity": "epic", "collection": "anime_power", "kind": "charge",
		"desc": "Each piece appears small and shaking, charges up and bursts to full size.",
		"swatch": [Color("fff6c8"), Color("ffd23f"), Color("e8402c")],
		"mid": {"shape": "glow_ring", "colors": [Color("ffffff"), Color("ffe58a"), Color("ff8a1f", 0.3)], "amount": 2, "size": 0.8, "speed": 0.0, "gravity": 0.0, "flat": true},
		"land": {"shape": "sparkle", "colors": [Color("ffffff"), Color("ffe58a"), Color("ff8a1f")], "amount": 6, "size": 0.16, "speed": 1.4, "gravity": -0.6}},
	"entrance_blade": {"name": "Blade Flash", "rarity": "epic", "collection": "samurai_ronin", "kind": "slash",
		"desc": "One clean stroke across each square, and your pieces unfold out of the cut.",
		"swatch": [Color("1d1736"), Color("b8282e"), Color("f4ead2")],
		"start": {"shape": "streak", "colors": [Color("ffffff"), Color("ffe3d6"), Color("b8282e", 0.3)], "amount": 3, "size": 0.5, "speed": 3.0, "gravity": 0.0, "flat": true},
		"land": {"shape": "leaf", "colors": [Color("ffb08a"), Color("e8401c"), Color("b8282e")], "amount": 5, "size": 0.16, "speed": 1.0, "gravity": -0.6}},
	"entrance_rappel": {"name": "Chopper Rappel", "rarity": "epic", "collection": "military_classic", "kind": "rappel",
		"desc": "Your squad rappels down on ropes from above and hits the ground ready.",
		"swatch": [Color("6f8f4e"), Color("3c4a2e"), Color("c8a060")],
		"land": {"shape": "puff", "colors": [Color("efe6cf"), Color("cbbd9a", 0.6)], "amount": 6, "size": 0.24, "speed": 0.8, "gravity": 0.3, "flat": true}},
	"entrance_volcano": {"name": "Volcano Launch", "rarity": "epic", "collection": "lava_fire", "kind": "erupt",
		"desc": "Your pieces burst up out of the board on a jet of fire and drop into place.",
		"swatch": [Color("ffe14d"), Color("ff7a1a"), Color("3a2a2a")],
		"stream": "trail_fire",
		"start": {"shape": "flame", "colors": [Color("fff3a8"), Color("ff8a1f"), Color("e8341c", 0.4)], "amount": 7, "size": 0.28, "speed": 1.4, "gravity": 1.6},
		"land": {"shape": "puff", "colors": [Color("8a7a7a"), Color("4a3a3a", 0.6), Color("2a1a1a", 0.2)], "amount": 6, "size": 0.26, "speed": 0.9, "gravity": 0.6, "flat": true}},
	"entrance_cannon": {"name": "Cannon Volley", "rarity": "epic", "collection": "treasure_seas", "kind": "lob",
		"desc": "Boom, boom, boom! Your army is fired in from the sides, tumbling onto its squares.",
		"swatch": [Color("3a3350"), Color("ff8a1f"), Color("1f7fae")],
		"start": {"shape": "puff", "colors": [Color("ffffff"), Color("d9d4e8", 0.8), Color("8f88a6", 0.3)], "amount": 7, "size": 0.34, "speed": 1.2, "gravity": 0.6},
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("d9d4e8", 0.7), Color("a49dba", 0.3)], "amount": 6, "size": 0.28, "speed": 1.2, "gravity": 0.5, "flat": true}},
	"entrance_jeepney": {"name": "Jeepney Drop-Off", "rarity": "legendary", "collection": "pinoy_life", "kind": "hop_from", "carrier": "jeepney",
		"desc": "Beep beep! A jeepney zooms across the board and your army hops off at every stop.",
		"swatch": [Color("dde1e8"), Color("e8344e"), Color("ffd23f"), Color("2f6bd8")],
		"land": {"shape": "puff", "colors": [Color("f6e7c8"), Color("d9b98a", 0.6)], "amount": 4, "size": 0.2, "speed": 0.7, "gravity": 0.3, "flat": true}},
	"entrance_saucer": {"name": "Flying Saucer", "rarity": "legendary", "collection": "space_opera", "kind": "beam_down", "carrier": "saucer",
		"desc": "A flying saucer hums over your half and beams your army down, one by one.",
		"swatch": [Color("1b1440"), Color("9fffb0"), Color("c0c8d8")],
		"flash": Color("9fffb0"),
		"land": {"shape": "sparkle", "colors": [Color("ffffff"), Color("d6ffe0"), Color("4dffb0")], "amount": 5, "size": 0.14, "speed": 0.8, "gravity": 0.3}},
	"entrance_dragon": {"name": "Dragon Flyover", "rarity": "legendary", "collection": "fantasy_kingdom", "kind": "fall_from", "carrier": "dragon",
		"desc": "A dragon sweeps over your half breathing sparks, and your army drops from its claws.",
		"swatch": [Color("3fa85a"), Color("ffd23f"), Color("6a4ad6")],
		"land": {"shape": "sparkle", "colors": [Color("fff3a8"), Color("ffcf3f"), Color("e8401c")], "amount": 5, "size": 0.16, "speed": 1.0, "gravity": -0.6}},
	"entrance_parol": {"name": "Parol Descent", "rarity": "rare", "season": "christmas", "kind": "parol",
		"desc": "Your pieces float down under glowing parol star lanterns. Maligayang Pasko!",
		"swatch": [Color("fff1b0"), Color("ffcf3f"), Color("e8344e")],
		"land": {"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "amount": 5, "size": 0.16, "speed": 0.8, "gravity": 0.3}},
	"entrance_sunburst": {"name": "Sunburst Salute", "rarity": "rare", "season": "kalayaan", "kind": "salute",
		"desc": "Each piece pops up in a burst of sunlight and stars and gives a smart salute.",
		"swatch": [Color("ffcf3f"), Color("0038a8"), Color("ce1126")],
		"start": {"shape": "sun", "colors": [Color("fff6c8"), Color("ffcf3f"), Color("ffb02e", 0.3)], "amount": 1, "size": 0.9, "speed": 0.0, "gravity": 0.0, "flat": true},
		"land": {"shape": "star", "colors": [Color("ffffff"), Color("ffe58a"), Color("ffcf3f")], "amount": 5, "size": 0.16, "speed": 1.0, "gravity": -0.4}},
}

## Every arrival motion (a style's "kind").
const KINDS := ["drop", "drift", "stamp", "spin", "meteor", "parachute", "rise", "dig", "pop", "warp", "beam", "march",
	"bounce", "pixel", "splash", "bubble", "bloom", "smoke", "yank", "screw", "whirl", "cloud", "gather", "lurch",
	"lift", "skate", "leap", "coin", "vampire", "slide", "holo", "retro", "strike", "summon", "charge", "slash",
	"rappel", "erupt", "lob", "parol", "salute", "hop_from", "beam_down", "fall_from"]
## Kinds that travel in from somewhere else on the board: hidden until they set off.
const TRAVELLERS := ["march", "yank", "skate", "leap", "lob", "slide", "hop_from"]


static func has(slug: String) -> bool:
	return STYLES.has(slug)


## How long a whole army takes to arrive in `slug` (carriers take a little longer to cross).
static func duration(slug := "") -> float:
	var extra := LEAD + SWEEP - STAGGER if STYLES.get(slug, {}).has("carrier") else 0.0
	return STAGGER + PIECE_TIME + 0.05 + extra


## Brings `pieces` (one side's whole army, already standing on their cells) in with `slug`. They
## are hidden at once and arrive in a wave from the front row back (carriers: in the order the
## carrier passes them). Returns how long it takes.
static func play(board: Node3D, pieces: Array, slug: String) -> float:
	var style: Dictionary = STYLES.get(slug, STYLES[DEFAULT])
	var army: Array = pieces.filter(func(p: Piece3D) -> bool: return is_instance_valid(p))
	if army.is_empty():
		return 0.0
	# A carrier still crossing from this side's last entrance (a preview played again) makes way.
	var side := str((army[0] as Piece3D).side)
	for child in board.get_children():
		if child.is_in_group(PROP) and str(child.get_meta("carrier_side", "")) == side:
			child.queue_free()
	if style.has("carrier"):
		_sweep(board, army, style, side)
		return duration(slug)
	# Front row first (nearest the middle of the board), then outward along each row.
	army.sort_custom(func(a: Piece3D, b: Piece3D) -> bool:
		if absf(a.position.z) != absf(b.position.z):
			return absf(a.position.z) < absf(b.position.z)
		return absf(a.position.x) < absf(b.position.x))
	for i in army.size():
		var delay := STAGGER * i / maxf(army.size() - 1, 1.0)
		_arrive(board, army[i], delay, style, i)
	return duration(slug)


## Lands every arriving piece at once and clears the entrance's props (leaving a match mid-entrance,
## or a preview played again).
static func skip(board: Node3D) -> void:
	if board == null:
		return
	for child in board.get_children():
		if child.is_in_group(PROP):
			child.queue_free()
	var pieces: Variant = board.get("pieces")
	if pieces is Dictionary:
		for piece: Piece3D in (pieces as Dictionary).values():
			if is_instance_valid(piece) and piece.has_meta("entrance_tween"):
				_settle(piece)


## Where a piece belongs: its cell, even if it is still somewhere along an earlier entrance.
static func _home(piece: Piece3D) -> Vector3:
	if piece.cell.x >= 0:
		return Board3D.cell_to_local(piece.cell)
	return Vector3(piece.position.x, 0.0, piece.position.z)


## Stops a piece's entrance and stands it on its cell, upright, visible, with no props left on it.
static func _settle(piece: Piece3D) -> void:
	if piece.has_meta("entrance_tween"):
		var running: Variant = piece.get_meta("entrance_tween")
		if running is Tween and (running as Tween).is_valid():
			(running as Tween).kill()
		piece.remove_meta("entrance_tween")
	var rig := piece.rig()
	for child in rig.get_children():
		if child.is_in_group(PROP):
			child.queue_free()
	piece.position = _home(piece)
	rig.position = Vector3.ZERO
	rig.scale = Vector3.ONE
	rig.rotation = Vector3.ZERO
	rig.visible = true
	piece.visible = true


static func _arrive(board: Node3D, piece: Piece3D, delay: float, style: Dictionary, index: int, carrier := Vector3.ZERO) -> void:
	_settle(piece)  # A preview played again starts clean.
	var rig := piece.rig()
	var kind := str(style["kind"])
	var home := _home(piece)
	var back := 1.0 if piece.side == Ranks.WHITE else -1.0  # Toward the owner's edge of the board.
	var side := -1.0 if home.x < 0.0 else 1.0  # Toward the nearer side edge.
	var bursts := not AmbienceFX.reduced or index % 2 == 0
	var t := piece.create_tween()
	piece.set_meta("entrance_tween", t)
	var finish := func() -> void:
		if is_instance_valid(piece):
			if piece.has_meta("entrance_tween"):
				piece.remove_meta("entrance_tween")
			piece.position = home
			rig.position = Vector3.ZERO
			rig.scale = Vector3.ONE
			rig.rotation = Vector3.ZERO
			rig.visible = true
			piece.visible = true
	# Where it sets off from (start bursts go off there).
	var origin := home
	match kind:
		"yank":
			origin = home + Vector3(side * 2.8, 0.0, 0.0)
		"skate":
			origin = home + Vector3(0.0, 0.0, 2.0 * back)
		"leap":
			origin = home + Vector3(side * 1.5, 0.0, 0.0)
		"lob":
			origin = home + Vector3(side * 3.4, 0.0, 0.0)
		"slide":
			origin = home - Vector3(0.0, 0.0, 1.8 * back)
		"hop_from":
			origin = Vector3(home.x, 0.0, carrier.z)
	# Hidden (or out of place) until its turn.
	if kind in TRAVELLERS:
		piece.visible = false
	else:
		rig.scale = Vector3.ONE * 0.001
	t.tween_interval(delay)
	if style.has("start") and bursts:
		t.tween_callback(func() -> void: MoveStyles.burst(board, origin, style["start"]))
	if style.has("flash"):
		t.tween_callback(func() -> void: _beam(board, home, PIECE_TIME * 0.7, style["flash"]))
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
		_:
			_arrive_more(t, board, piece, kind, home, origin, back, side, style, bursts)
	if style.has("land") and bursts:
		t.tween_callback(func() -> void: MoveStyles.burst(board, home, style["land"]))
	t.tween_callback(finish)


## The newer arrivals (see KINDS). Each adds PIECE_TIME (0.55 s) of motion to `t`.
static func _arrive_more(t: Tween, board: Node3D, piece: Piece3D, kind: String, home: Vector3, origin: Vector3, back: float, side: float, style: Dictionary, bursts: bool) -> void:
	var rig := piece.rig()
	var lean_side := side * back  # The rig turns with its piece (black pieces face the other way).
	var mid := func() -> void:
		if bursts and style.has("mid"):
			MoveStyles.burst(board, home, style["mid"])
	var stream := func(time: float) -> void:
		if style.has("stream"):
			TrailFX.emit(rig, str(style["stream"]), time)
	match kind:
		"bounce":
			# Dropped like a rubber ball: two smaller bounces, then still.
			t.tween_callback(func() -> void:
				rig.position.y = 1.6
				rig.scale = Vector3.ONE)
			t.tween_property(rig, "position:y", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			for hop: Array in [[0.42, 0.09], [0.13, 0.045]]:
				t.tween_property(rig, "scale", Vector3(1.18, 0.8, 1.18), 0.02)
				t.tween_property(rig, "position:y", hop[0], hop[1]).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				t.parallel().tween_property(rig, "scale", Vector3(0.92, 1.1, 0.92), hop[1])
				t.tween_property(rig, "position:y", 0.0, hop[1]).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.parallel().tween_property(rig, "scale", Vector3.ONE, hop[1])
			t.tween_property(rig, "scale", Vector3(1.08, 0.9, 1.08), 0.02)
			t.tween_property(rig, "scale", Vector3.ONE, 0.02)
		"pixel":
			# Four blocky sizes, no in-betweens, the way an old sprite loads.
			for k in 4:
				var s := (k + 1) / 4.0
				t.tween_callback(func() -> void:
					rig.scale = Vector3.ONE * s
					rig.position.y = 0.12 * (1.0 - s))
				t.tween_interval(0.12)
			t.tween_property(rig, "scale", Vector3(1.1, 0.88, 1.1), 0.03)
			t.tween_property(rig, "scale", Vector3.ONE, 0.04)
		"splash":
			t.tween_callback(func() -> void:
				rig.position.y = 1.8
				rig.scale = Vector3.ONE)
			t.tween_property(rig, "position:y", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_callback(mid)
			# Bobbing up after the plunge.
			for bob: Array in [[-0.14, 0.09], [0.07, 0.09], [-0.03, 0.06], [0.0, 0.07]]:
				t.tween_property(rig, "position:y", bob[0], bob[1]).set_trans(Tween.TRANS_SINE)
		"bubble":
			t.tween_callback(func() -> void:
				rig.position.y = 2.0
				rig.scale = Vector3.ONE
				_bubble(rig))
			t.tween_property(rig, "position:y", 0.0, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.parallel().tween_property(rig, "rotation:z", 0.15, 0.22).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(rig, "rotation:z", 0.0, 0.22).set_delay(0.22).set_trans(Tween.TRANS_SINE)
			t.tween_property(rig, "scale", Vector3(1.08, 0.92, 1.08), 0.04)
			t.tween_property(rig, "scale", Vector3.ONE, 0.07)
		"bloom":
			# Unfurls: up first like a bud, then out.
			t.tween_callback(func() -> void: rig.scale = Vector3(0.25, 0.001, 0.25))
			t.tween_property(rig, "scale", Vector3(0.35, 1.2, 0.35), 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "scale", Vector3(1.18, 0.88, 1.18), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		"smoke":
			t.tween_interval(0.14)  # Hidden in the smoke...
			t.tween_callback(func() -> void: rig.scale = Vector3(1.2, 0.7, 1.2))  # ...already crouched in place.
			t.tween_property(rig, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "position:y", 0.16, 0.12).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "position:y", 0.0, 0.14).set_delay(0.12).set_ease(Tween.EASE_IN)
			t.tween_interval(0.11)
		"yank":
			# Roped in from the side, leaning back against the pull, then a skid.
			t.tween_callback(func() -> void:
				piece.visible = true
				rig.scale = Vector3.ONE
				piece.position = origin
				rig.rotation.z = -lean_side * 0.35
				stream.call(0.4))
			t.tween_property(piece, "position", home - Vector3(side * 0.18, 0.0, 0.0), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "rotation:z", lean_side * 0.2, 0.32)
			t.tween_property(piece, "position", home, 0.13).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(rig, "rotation:z", 0.0, 0.13)
			t.tween_interval(0.1)
		"screw":
			t.tween_callback(func() -> void:
				rig.position.y = -0.6
				rig.scale = Vector3.ONE)
			t.tween_property(rig, "position:y", 0.04, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "rotation:y", TAU * 3.0, 0.42).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "position:y", 0.0, 0.05)
			t.tween_property(rig, "scale", Vector3(1.08, 0.9, 1.08), 0.03)
			t.tween_property(rig, "scale", Vector3.ONE, 0.05)
		"whirl":
			t.tween_callback(func() -> void: rig.scale = Vector3(0.3, 0.001, 0.3))
			t.tween_property(rig, "scale", Vector3(0.9, 1.15, 0.9), 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "rotation:y", TAU * 3.0, 0.36).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "scale", Vector3.ONE, 0.19).set_trans(Tween.TRANS_BACK)
		"cloud":
			t.tween_callback(func() -> void:
				rig.position.y = 2.2
				rig.scale = Vector3.ONE
				_cloud(rig))
			t.tween_property(rig, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.tween_property(rig, "scale", Vector3(1.1, 0.9, 1.1), 0.05)
			t.tween_property(rig, "scale", Vector3.ONE, 0.08).set_trans(Tween.TRANS_BACK)
		"gather":
			t.tween_callback(func() -> void:
				if bursts:
					_gather(board, home, style.get("gather", [Color.WHITE])))
			t.tween_interval(0.25)
			t.tween_property(rig, "scale", Vector3.ONE * 1.2, 0.14).from(Vector3.ONE * 0.001).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_SINE)
		"lurch":
			# Three crooked heaves up out of the ground.
			t.tween_callback(func() -> void:
				rig.position.y = -0.7
				rig.scale = Vector3.ONE
				rig.rotation.z = 0.35)
			for heave: Array in [[-0.45, 0.2], [-0.2, -0.15], [0.04, 0.08]]:
				t.tween_property(rig, "position:y", heave[0], 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t.parallel().tween_property(rig, "rotation:z", heave[1], 0.11)
				t.tween_interval(0.05)
			t.tween_property(rig, "position:y", 0.0, 0.04)
			t.parallel().tween_property(rig, "rotation:z", 0.0, 0.04)
			t.tween_interval(0.03)
		"lift":
			t.tween_callback(func() -> void:
				rig.position.y = -0.65
				rig.scale = Vector3.ONE
				_beam(board, home, PIECE_TIME, Color("fff1b0")))
			t.tween_property(rig, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_LINEAR)
			t.tween_property(rig, "position:y", 0.06, 0.06).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "position:y", 0.0, 0.09).set_ease(Tween.EASE_IN)
		"skate":
			t.tween_callback(func() -> void:
				piece.visible = true
				rig.scale = Vector3.ONE
				piece.position = origin
				stream.call(0.35))
			t.tween_property(piece, "position", home + Vector3(0.0, 0.0, 0.35 * back), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			# An ollie with a spin onto the square.
			t.tween_property(piece, "position", home, 0.18)
			t.parallel().tween_property(rig, "position:y", 0.3, 0.09).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "position:y", 0.0, 0.09).set_delay(0.09).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(rig, "rotation:y", TAU, 0.18).from(0.0)
			t.tween_property(rig, "scale", Vector3(1.1, 0.88, 1.1), 0.03)
			t.tween_property(rig, "scale", Vector3.ONE, 0.04)
		"leap":
			t.tween_callback(func() -> void:
				piece.visible = true
				rig.scale = Vector3.ONE)
			t.tween_method(func(k: float) -> void:
				piece.position = origin.lerp(home, k)
				rig.position.y = -0.3 * (1.0 - k) + 0.95 * sin(k * PI)
				rig.rotation.z = lean_side * 1.4 * cos(k * PI) * sin(k * PI), 0.0, 1.0, 0.44)
			t.tween_property(rig, "scale", Vector3(1.15, 0.85, 1.15), 0.04)
			t.tween_property(rig, "scale", Vector3.ONE, 0.07)
		"coin":
			# Flipping end over end about its middle as it falls, like a tossed coin.
			t.tween_callback(func() -> void: rig.scale = Vector3.ONE)
			t.tween_method(func(k: float) -> void:
				var a := TAU * 3.0 * (1.0 - pow(1.0 - k, 3.0))
				rig.rotation.x = a
				rig.position = Vector3(0.0, 1.9 * (1.0 - k * k) + 0.3 * (1.0 - cos(a)), -0.3 * sin(a)), 0.0, 1.0, 0.42)
			t.tween_property(rig, "scale", Vector3(1.12, 0.88, 1.12), 0.04)
			t.tween_property(rig, "scale", Vector3.ONE, 0.09).set_trans(Tween.TRANS_BACK)
		"vampire":
			# Lying flat on its back, then up stiffly from the feet.
			t.tween_callback(func() -> void:
				rig.scale = Vector3.ONE
				rig.rotation.x = -1.45)
			t.tween_interval(0.08)
			t.tween_property(rig, "rotation:x", 0.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_interval(0.09)
		"slide":
			t.tween_callback(func() -> void:
				piece.visible = true
				rig.scale = Vector3.ONE
				piece.position = origin
				stream.call(0.35))
			t.tween_property(piece, "position", home + Vector3(0.0, 0.0, 0.15 * back), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "rotation:y", TAU, 0.36).from(0.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(piece, "position", home, 0.12).set_trans(Tween.TRANS_SINE)
			t.tween_interval(0.07)
		"holo":
			# Scanned in from the bottom up, then a flicker as the signal settles.
			t.tween_callback(func() -> void: rig.scale = Vector3(1.0, 0.001, 1.0))
			t.tween_property(rig, "scale:y", 1.0, 0.36).set_trans(Tween.TRANS_LINEAR)
			for blink: Array in [[false, 0.04], [true, 0.05], [false, 0.03]]:
				t.tween_callback(func() -> void: rig.visible = blink[0])
				t.tween_interval(blink[1])
			t.tween_callback(func() -> void: rig.visible = true)
			t.tween_property(rig, "scale", Vector3(1.06, 0.94, 1.06), 0.03)
			t.tween_property(rig, "scale", Vector3.ONE, 0.04)
		"retro":
			# Falls fast from orbit, then fires its thrusters and touches down gently.
			t.tween_callback(func() -> void:
				rig.position.y = 3.0
				rig.scale = Vector3.ONE
				stream.call(0.42))
			t.tween_property(rig, "position:y", 0.55, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_callback(mid)
			t.tween_property(rig, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "scale", Vector3(1.06, 0.94, 1.06), 0.25)
			t.tween_property(rig, "scale", Vector3(1.2, 0.8, 1.2), 0.04)
			t.tween_property(rig, "scale", Vector3.ONE, 0.06).set_trans(Tween.TRANS_BACK)
		"strike":
			t.tween_interval(0.1)  # The bolt first...
			t.tween_property(rig, "scale", Vector3.ONE * 1.25, 0.15).from(Vector3.ONE * 0.001).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		"summon":
			t.tween_interval(0.1)  # The circle glows first.
			t.tween_callback(func() -> void:
				rig.position.y = -0.55
				rig.scale = Vector3.ONE)
			t.tween_property(rig, "position:y", 0.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "rotation:y", TAU, 0.32).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "scale", Vector3(1.08, 0.92, 1.08), 0.05)
			t.tween_property(rig, "scale", Vector3.ONE, 0.08)
		"charge":
			# Small and shaking while it powers up, then bursts to full size.
			t.tween_callback(func() -> void: rig.scale = Vector3.ONE * 0.45)
			t.tween_method(func(k: float) -> void:
				rig.position.x = 0.035 * sin(k * 60.0) * k
				rig.scale = Vector3.ONE * lerpf(0.45, 0.75, k), 0.0, 1.0, 0.3)
			t.tween_callback(func() -> void:
				rig.position.x = 0.0
				mid.call())
			t.tween_property(rig, "scale", Vector3.ONE * 1.22, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "scale", Vector3.ONE, 0.17).set_trans(Tween.TRANS_BACK)
		"slash":
			t.tween_interval(0.08)
			t.tween_property(rig, "scale", Vector3(1.25, 1.0, 1.0), 0.12).from(Vector3(0.001, 1.0, 1.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_interval(0.15)
		"rappel":
			t.tween_callback(func() -> void:
				rig.position.y = 2.6
				rig.scale = Vector3.ONE
				_rope(rig))
			t.tween_property(rig, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "rotation:z", 0.18, 0.15).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(rig, "rotation:z", -0.12, 0.15).set_delay(0.15).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(rig, "rotation:z", 0.0, 0.1).set_delay(0.3)
			t.tween_property(rig, "scale", Vector3(1.1, 0.9, 1.1), 0.05)
			t.tween_property(rig, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK)
		"erupt":
			# Shot up out of the board on a jet of fire, spinning, then down onto the square.
			t.tween_callback(func() -> void:
				rig.position.y = -0.5
				rig.scale = Vector3.ONE
				stream.call(0.42))
			t.tween_method(func(k: float) -> void:
				if k < 0.48:
					rig.position.y = -0.5 + 2.6 * (1.0 - pow(1.0 - k / 0.48, 2.0))
				else:
					rig.position.y = 2.1 * (1.0 - pow((k - 0.48) / 0.52, 2.0))
				rig.rotation.y = TAU * k, 0.0, 1.0, 0.46)
			t.tween_property(rig, "scale", Vector3(1.16, 0.84, 1.16), 0.04)
			t.tween_property(rig, "scale", Vector3.ONE, 0.05)
		"lob":
			# Fired in from the side of the board, tumbling end over end about its middle.
			t.tween_callback(func() -> void:
				piece.visible = true
				rig.scale = Vector3.ONE)
			t.tween_method(func(k: float) -> void:
				var a := lean_side * TAU * 2.0 * k
				piece.position = origin.lerp(home, k)
				rig.rotation.z = a
				rig.position = Vector3(0.3 * sin(a), 2.0 * sin(k * PI) + 0.3 * (1.0 - cos(a)), 0.0), 0.0, 1.0, 0.46)
			t.tween_property(rig, "scale", Vector3(1.16, 0.84, 1.16), 0.04)
			t.tween_property(rig, "scale", Vector3.ONE, 0.05)
		"parol":
			t.tween_callback(func() -> void:
				rig.position.y = 2.4
				rig.scale = Vector3.ONE
				_parol(rig))
			t.tween_property(rig, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.parallel().tween_property(rig, "rotation:z", 0.14, 0.21).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(rig, "rotation:z", 0.0, 0.21).set_delay(0.21).set_trans(Tween.TRANS_SINE)
			t.tween_property(rig, "scale", Vector3(1.1, 0.9, 1.1), 0.05)
			t.tween_property(rig, "scale", Vector3.ONE, 0.08).set_trans(Tween.TRANS_BACK)
		"salute":
			# Pops up, then a crisp bow toward the other side and back to attention.
			t.tween_property(rig, "scale", Vector3.ONE * 1.1, 0.18).from(Vector3.ONE * 0.001).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "scale", Vector3.ONE, 0.07)
			t.tween_property(rig, "rotation:x", -0.35, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(rig, "rotation:x", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"hop_from":
			# Jumps off the passing jeepney and over to its square.
			t.tween_callback(func() -> void:
				piece.visible = true
				rig.scale = Vector3.ONE * 0.8)
			t.tween_method(func(k: float) -> void:
				piece.position = origin.lerp(home, k)
				rig.position.y = lerpf(0.45, 0.0, k) + 0.7 * sin(k * PI)
				rig.scale = Vector3.ONE * lerpf(0.8, 1.0, k), 0.0, 1.0, 0.44)
			t.tween_property(rig, "scale", Vector3(1.14, 0.86, 1.14), 0.04)
			t.tween_property(rig, "scale", Vector3.ONE, 0.07)
		"beam_down":
			# Lowered from the saucer in its beam, small at first and turning.
			t.tween_callback(func() -> void:
				rig.position.y = 2.0
				rig.scale = Vector3.ONE * 0.3)
			t.tween_property(rig, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(rig, "scale", Vector3.ONE, 0.42)
			t.parallel().tween_property(rig, "rotation:y", TAU, 0.42).from(0.0)
			t.tween_property(rig, "scale", Vector3(1.08, 0.92, 1.08), 0.05)
			t.tween_property(rig, "scale", Vector3.ONE, 0.08)
		"fall_from":
			# Let go by the dragon overhead: a spinning drop.
			t.tween_callback(func() -> void:
				rig.position.y = 1.9
				rig.scale = Vector3.ONE)
			t.tween_property(rig, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(rig, "rotation:y", TAU, 0.4).from(0.0)
			t.tween_property(rig, "scale", Vector3(1.16, 0.84, 1.16), 0.05)
			t.tween_property(rig, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK)
		_:
			# Unknown kind: a plain pop.
			t.tween_property(rig, "scale", Vector3.ONE, PIECE_TIME).from(Vector3.ONE * 0.001).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Carriers ------------------------------------------------------------------------------------

## A carrier crosses the board along x and drops each piece off as it passes: the first after LEAD,
## the last SWEEP later. The carrier leaves on its own and frees itself.
static func _sweep(board: Node3D, army: Array, style: Dictionary, side: String) -> void:
	army.sort_custom(func(a: Piece3D, b: Piece3D) -> bool: return a.position.x < b.position.x)
	var back := 1.0 if (army[0] as Piece3D).side == Ranks.WHITE else -1.0
	var xmin := INF
	var xmax := -INF
	var front := INF  # The row nearest the middle of the board (smallest distance from it).
	var depth := 0.0
	for p: Piece3D in army:
		var home := _home(p)
		xmin = minf(xmin, home.x)
		xmax = maxf(xmax, home.x)
		front = minf(front, absf(home.z))
		depth += absf(home.z) / army.size()
	var span := maxf(xmax - xmin, 1.0)
	var kind := str(style["carrier"])
	# The jeepney drives across in front of the army; the saucer and the dragon fly over it.
	var line := Vector3(0.0, 0.0, (front - 1.0) * back) if kind == "jeepney" else Vector3(0.0, 0.0, depth * back)
	var carrier := _carrier_prop(kind)
	carrier.name = "EntranceCarrier"
	carrier.add_to_group(PROP)
	carrier.set_meta("carrier_side", side)
	board.add_child(carrier)
	var total := LEAD + SWEEP + PIECE_TIME + 0.5  # Long enough to drive or fly off the far side.
	var place := func(time: float) -> void:
		var x := xmin + span * (time - LEAD) / SWEEP
		match kind:
			"jeepney":
				carrier.position = Vector3(x, 0.03 * absf(sin(time * 40.0)), line.z)
				carrier.rotation = Vector3(0.0, 0.0, 0.04 * sin(time * 23.0))
			"saucer":
				carrier.position = Vector3(x, 2.35 + 0.08 * sin(time * 9.0), line.z)
				carrier.rotation = Vector3(0.12 * sin(time * 7.0), time * 3.0, 0.1 * cos(time * 6.0))
			"dragon":
				_dragon_pose(carrier, x, line.z, time)
	place.call(0.0)
	var t := carrier.create_tween()
	t.tween_method(place, 0.0, total, total)
	t.tween_callback(carrier.queue_free)
	if kind == "jeepney":
		# Exhaust puffs out of the back now and then.
		for k in 4:
			t.parallel().tween_callback(func() -> void:
				if is_instance_valid(carrier):
					MoveStyles.burst(board, carrier.position + Vector3(-1.0, 0.1, 0.0),
						{"shape": "puff", "colors": [Color("d9d4e8", 0.9), Color("8f88a6", 0.5), Color("4a4560", 0.2)], "amount": 4, "size": 0.22, "speed": 0.4, "gravity": 0.6})).set_delay(0.2 + k * 0.42)
	if kind == "dragon":
		# Sparks from its mouth as it goes.
		for k in 5:
			t.parallel().tween_callback(func() -> void:
				if is_instance_valid(carrier):
					var head: Node3D = carrier.get_child(0)
					MoveStyles.burst(board, head.position + Vector3(0.35, -0.1, 0.0),
						{"shape": "flame", "colors": [Color("fff3a8"), Color("ff8a1f"), Color("e8341c", 0.3)], "amount": 6, "size": 0.26, "speed": 1.2, "gravity": -0.6})).set_delay(0.3 + k * 0.3)
	for i in army.size():
		var piece: Piece3D = army[i]
		var delay := LEAD + SWEEP * (_home(piece).x - xmin) / span
		_arrive(board, piece, delay, style, i, line)


static func _carrier_prop(kind: String) -> Node3D:
	match kind:
		"jeepney":
			return _jeepney()
		"saucer":
			return _saucer()
	return _dragon()


## A Philippine jeepney in chrome and stripes, driving toward +x.
static func _jeepney() -> Node3D:
	var across := Basis(Vector3.RIGHT, PI / 2.0)  # Cylinders turned to roll along x.
	var parts := [
		PropKit.pt("dde1e8", ShapeKit.box(Vector3(1.7, 0.3, 0.62), 0.06, 0.03), Vector3(-0.1, 0.33, 0.0)),
		PropKit.pt("e8344e", ShapeKit.box(Vector3(1.72, 0.05, 0.64), 0.02, 0.01), Vector3(-0.1, 0.27, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(1.72, 0.04, 0.64), 0.02, 0.01), Vector3(-0.1, 0.37, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("2f6bd8", ShapeKit.box(Vector3(1.32, 0.2, 0.6), 0.04, 0.02), Vector3(-0.3, 0.58, 0.0)),
		PropKit.pt("1d1736", ShapeKit.box(Vector3(1.16, 0.12, 0.62), 0.03, 0.01), Vector3(-0.3, 0.6, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("e8344e", ShapeKit.box(Vector3(1.5, 0.06, 0.68), 0.03, 0.015), Vector3(-0.22, 0.71, 0.0)),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.36, 0.11, 0.04), 0.02, 0.01), Vector3(0.38, 0.8, 0.0), Vector3(0.0, PI / 2.0, 0.0)),
		PropKit.pt("dde1e8", ShapeKit.box(Vector3(0.42, 0.18, 0.56), 0.05, 0.03), Vector3(0.88, 0.38, 0.0)),
		PropKit.pt("9aa3b5", ShapeKit.box(Vector3(0.04, 0.16, 0.44), 0.01, 0.005), Vector3(1.1, 0.38, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("9cf6ff", ShapeKit.box(Vector3(0.04, 0.17, 0.52), 0.02, 0.01), Vector3(0.6, 0.58, 0.0), Vector3(0.0, 0.0, 0.35)),
		PropKit.pt("dde1e8", ShapeKit.box(Vector3(0.07, 0.06, 0.68), 0.02, 0.01), Vector3(1.13, 0.22, 0.0)),
		PropKit.pt("dde1e8", ShapeKit.cone(0.03, 0.14, 8), Vector3(1.02, 0.52, 0.12), Vector3(0.0, 0.0, -0.5)),
		PropKit.pt("dde1e8", ShapeKit.cone(0.03, 0.14, 8), Vector3(1.02, 0.52, -0.12), Vector3(0.0, 0.0, -0.5)),
		PropKit.pt("fff1b0|g1.2", ShapeKit.cylinder(0.05, 0.05, 0.03, 12), Vector3(1.11, 0.42, 0.18), Vector3(0.0, 0.0, PI / 2.0), 0.0),
		PropKit.pt("fff1b0|g1.2", ShapeKit.cylinder(0.05, 0.05, 0.03, 12), Vector3(1.11, 0.42, -0.18), Vector3(0.0, 0.0, PI / 2.0), 0.0),
	]
	for x: float in [-0.62, 0.62]:
		for z: float in [-0.31, 0.31]:
			parts.append(PropKit.pt("1d1736", ShapeKit.cylinder(0.14, 0.14, 0.1, 16), Vector3(x, 0.14, z), across.get_euler()))
			parts.append(PropKit.pt("dde1e8", ShapeKit.cylinder(0.06, 0.06, 0.11, 12), Vector3(x, 0.14, z), across.get_euler(), 0.0))
	return PropKit.model("entrance_jeepney", parts)


## A little flying saucer with a glass dome and running lights.
static func _saucer() -> Node3D:
	var parts := [
		PropKit.pt("c0c8d8", ShapeKit.lathe(PackedVector2Array([Vector2(0.18, -0.08), Vector2(0.62, 0.0), Vector2(0.62, 0.02), Vector2(0.3, 0.1)]), 32), Vector3.ZERO),
		PropKit.pt("8b5cf6", ShapeKit.torus(0.56, 0.66, 32, 6), Vector3(0.0, 0.01, 0.0)),
		PropKit.pt("9cf6ff|a0.7", ShapeKit.sphere(0.26, 0.3, 20), Vector3(0.0, 0.12, 0.0)),
		PropKit.pt("9fffb0|g1.2", ShapeKit.cylinder(0.16, 0.2, 0.04, 20), Vector3(0.0, -0.09, 0.0), Vector3.ZERO, 0.0),
	]
	for i in 8:
		var a := TAU * i / 8.0
		parts.append(PropKit.pt("ffe14d|g1.4", ShapeKit.sphere(0.035), Vector3(cos(a) * 0.5, 0.05, sin(a) * 0.5), Vector3.ZERO, 0.0))
	return PropKit.model("entrance_saucer", parts)


## A toon dragon: a horned head and a chain of body segments that follow it along a wave.
static func _dragon() -> Node3D:
	var root := Node3D.new()
	var head := PropKit.model("entrance_dragon_head", [
		PropKit.pt("3fa85a", ShapeKit.sphere(0.24, 0.32), Vector3.ZERO),
		PropKit.pt("3fa85a", ShapeKit.box(Vector3(0.3, 0.14, 0.26), 0.06, 0.03), Vector3(0.22, -0.06, 0.0)),
		PropKit.pt("ffd23f", ShapeKit.cone(0.05, 0.22, 8), Vector3(-0.1, 0.24, 0.1), Vector3(0.3, 0.0, 0.5)),
		PropKit.pt("ffd23f", ShapeKit.cone(0.05, 0.22, 8), Vector3(-0.1, 0.24, -0.1), Vector3(-0.3, 0.0, 0.5)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.06), Vector3(0.12, 0.08, 0.15), Vector3.ZERO, 0.0),
		PropKit.pt("ffffff", ShapeKit.sphere(0.06), Vector3(0.12, 0.08, -0.15), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.03), Vector3(0.16, 0.08, 0.17), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.03), Vector3(0.16, 0.08, -0.17), Vector3.ZERO, 0.0),
	])
	root.add_child(head)
	for i in (7 if not AmbienceFX.reduced else 5):
		var seg := PropKit.model("entrance_dragon_seg_%d" % (i % 2), [
			PropKit.pt("3fa85a" if i % 2 == 0 else "6a4ad6", ShapeKit.sphere(0.19 - i * 0.015, 0.26 - i * 0.02), Vector3.ZERO),
			PropKit.pt("ffd23f", ShapeKit.cone(0.04, 0.12, 6), Vector3(0.0, 0.14, 0.0), Vector3.ZERO, 0.012),
		])
		root.add_child(seg)
	# Wings on the first body segment.
	var wings := PropKit.model("entrance_dragon_wings", [
		PropKit.pt("6a4ad6", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.05), Vector2(0.05, 0.5)]), 0.02, 0.006), Vector3(0.0, 0.05, 0.12), Vector3(-1.2, 0.0, 0.0)),
		PropKit.pt("6a4ad6", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.05), Vector2(0.05, 0.5)]), 0.02, 0.006), Vector3(0.0, 0.05, -0.12), Vector3(1.2, 0.0, 0.0)),
	])
	wings.name = "Wings"
	(root.get_child(1) as Node3D).add_child(wings)
	return root


## Head first along a gentle wave; each segment trails a little behind the one before.
static func _dragon_pose(dragon: Node3D, x: float, z: float, time: float) -> void:
	for k in dragon.get_child_count():
		var node := dragon.get_child(k) as Node3D
		var lag := k * 0.32
		var px := x - lag
		node.position = Vector3(px, 2.2 + 0.22 * sin(px * 1.3 + time * 2.0), z + 0.35 * sin(px * 0.9))
		var wings := node.get_node_or_null("Wings") as Node3D
		if wings != null:
			wings.scale = Vector3(1.0, 1.0, 1.0 + 0.45 * sin(time * 16.0))


# --- Props ---------------------------------------------------------------------------------------

## A little parachute over a piece's rig; it lets go and shrinks away on landing.
static func _canopy(rig: Node3D) -> void:
	var chute := PropKit.model("entrance_parachute", [
		PropKit.pt("ff5a5f", ShapeKit.lathe(PackedVector2Array([Vector2(0.42, 0.0), Vector2(0.36, 0.14), Vector2(0.22, 0.24), Vector2(0.0, 0.28)]), 16), Vector3.ZERO),
		PropKit.pt("ffffff", ShapeKit.cylinder(0.006, 0.006, 0.5, 4), Vector3(-0.3, -0.22, 0), Vector3(0, 0, -0.55), 0.0),
		PropKit.pt("ffffff", ShapeKit.cylinder(0.006, 0.006, 0.5, 4), Vector3(0.3, -0.22, 0), Vector3(0, 0, 0.55), 0.0),
	])
	chute.position = Vector3(0.0, 0.95, 0.0)
	_ride(rig, chute, PIECE_TIME * 0.72)


## A glowing parol star lantern over a piece's rig, in place of a parachute.
static func _parol(rig: Node3D) -> void:
	var star := InsigniaFactory.star_polygon(5, 0.3, 0.15)
	var lantern := PropKit.model("entrance_parol", [
		PropKit.pt("ffcf3f|g0.9", ShapeKit.prism(star, 0.08, 0.025), Vector3.ZERO),
		PropKit.pt("e8344e", ShapeKit.torus(0.13, 0.16, 24, 5), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("e8344e", ShapeKit.box(Vector3(0.03, 0.3, 0.012), 0.01, 0.004), Vector3(-0.05, -0.32, 0.0), Vector3(0.0, 0.0, 0.15)),
		PropKit.pt("2f6bd8", ShapeKit.box(Vector3(0.03, 0.3, 0.012), 0.01, 0.004), Vector3(0.05, -0.32, 0.0), Vector3(0.0, 0.0, -0.15)),
		PropKit.pt("fff6e0", ShapeKit.cylinder(0.006, 0.006, 0.4, 4), Vector3(0.0, -0.45, 0.0), Vector3.ZERO, 0.0),
	])
	lantern.position = Vector3(0.0, 1.15, 0.0)
	_ride(rig, lantern, PIECE_TIME * 0.72)


## A fluffy cloud under a piece's rig; it puffs away on landing.
static func _cloud(rig: Node3D) -> void:
	var cloud := PropKit.model("entrance_cloud", [
		PropKit.pt("ffffff", ShapeKit.sphere(0.24, 0.26), Vector3(0.0, 0.0, 0.0)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.18, 0.2), Vector3(-0.24, -0.03, 0.04)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.18, 0.2), Vector3(0.24, -0.03, -0.03)),
		PropKit.pt("eef6ff", ShapeKit.sphere(0.15, 0.16), Vector3(0.05, -0.04, 0.2)),
		PropKit.pt("eef6ff", ShapeKit.sphere(0.15, 0.16), Vector3(-0.05, -0.04, -0.2)),
	])
	cloud.position = Vector3(0.0, -0.06, 0.0)
	_ride(rig, cloud, PIECE_TIME * 0.76)


## A soap bubble round a piece's rig; it pops on landing.
static func _bubble(rig: Node3D) -> void:
	var bubble := PropKit.model("entrance_bubble", [
		PropKit.pt("e8f8ff|a0.3", ShapeKit.sphere(0.5, -1.0, 24), Vector3.ZERO, Vector3.ZERO, 0.0),
		PropKit.pt("ffffff|a0.8", ShapeKit.sphere(0.08, 0.05, 10), Vector3(-0.22, 0.28, 0.3), Vector3(0.0, 0.0, 0.6), 0.0),
	])
	bubble.position = Vector3(0.0, 0.36, 0.0)
	_ride(rig, bubble, PIECE_TIME * 0.8, 1.25)


## A rope from the sky to a rappelling piece; it zips back up when the piece lands.
static func _rope(rig: Node3D) -> void:
	var rope := PropKit.model("entrance_rope", [
		PropKit.pt("c8a060", ShapeKit.cylinder(0.014, 0.014, 3.2, 6), Vector3(0.0, 1.6, 0.0), Vector3.ZERO, 0.008),
		PropKit.pt("3c4a2e", ShapeKit.torus(0.02, 0.045, 12, 5), Vector3(0.0, 0.0, 0.0), Vector3(PI / 2.0, 0.0, 0.0), 0.008),
	])
	rope.position = Vector3(0.0, 0.6, 0.0)
	rig.add_child(rope)
	rope.name = "EntranceRope"
	rope.add_to_group(PROP)
	var t := rope.create_tween()
	t.tween_interval(PIECE_TIME * 0.72)
	t.tween_property(rope, "position:y", 4.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(rope.queue_free)


## Adds `prop` to a piece's rig for the ride down; it lets go after `hold` seconds and shrinks
## (or swells, `out` > 1) away.
static func _ride(rig: Node3D, prop: Node3D, hold: float, out := 0.01) -> void:
	prop.name = "EntranceRide"
	prop.add_to_group(PROP)
	rig.add_child(prop)
	var t := prop.create_tween()
	t.tween_interval(hold)
	t.tween_property(prop, "scale", Vector3.ONE * out, 0.12 if out > 1.0 else 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(prop.queue_free)


## A glowing column over `at` that fades out (a teleporter beam, a spotlight, a flash).
static func _beam(board: Node3D, at: Vector3, time: float, color := Color("9fe6ff")) -> void:
	if board == null or not board.is_inside_tree():
		return
	var beam := MeshInstance3D.new()
	beam.name = "EntranceBeam"
	beam.add_to_group(PROP)
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 3.2)
	beam.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_texture = FxTextures.texture("beam")
	m.albedo_color = color
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = at + Vector3(0.0, 1.6, 0.0)
	board.add_child(beam)
	var t := beam.create_tween()
	t.tween_property(m, "albedo_color:a", 0.0, time).from(1.0)
	t.tween_callback(beam.queue_free)


## Fireflies (or sparks) swirling in from all round and meeting on `at`.
static func _gather(board: Node3D, at: Vector3, colors: Array) -> void:
	if board == null or not board.is_inside_tree():
		return
	var amount := 14 if not AmbienceFX.reduced else 7
	var p := FxTextures.particles("dot", true, amount, 0.34, 0.12)
	p.name = "EntranceGather"
	p.add_to_group(PROP)
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.position = at + Vector3(0.0, 0.35, 0.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = 0.75
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	p.gravity = Vector3.ZERO
	p.radial_accel_min = -15.0
	p.radial_accel_max = -12.0
	p.tangential_accel_min = 3.0
	p.tangential_accel_max = 5.0
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.6), Vector2(0.7, 1.0), Vector2(1.0, 0.2)])
	p.color_ramp = FxTextures.gradient(colors, false)
	p.emitting = true
	board.add_child(p)
	var t := p.create_tween()
	t.tween_interval(0.8)
	t.tween_callback(p.queue_free)
