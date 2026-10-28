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
		"desc": "Glides over the board on a shimmering hover-field.",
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
	# --- Wave 1 ---
	"move_pogo": {"name": "Pogo Stick", "rarity": "common", "collection": "toys_fun", "kind": "pogo",
		"desc": "Three tall, springy pogo hops. Stretch, squash, sproing!",
		"swatch": [Color("ff5a5f"), Color("ffd23f"), Color("3d8bff")],
		"land": {"shape": "star", "colors": [Color("ffffff"), Color("ffe58a"), Color("ff8a1f")], "amount": 6, "size": 0.16, "speed": 1.0, "gravity": -0.8}},
	"move_pixel_steps": {"name": "8-Bit Steps", "rarity": "common", "collection": "arcade_8bit", "kind": "pixel_step",
		"desc": "Moves in chunky, frame-by-frame pixel steps, like a sprite from an old arcade cabinet.",
		"swatch": [Color("1fae6a"), Color("ffd23f"), Color("1d1736")],
		"stream": "trail_pixels",
		"land": {"shape": "square", "colors": [Color("ffffff"), Color("4dffb0"), Color("1fae6a")], "amount": 8, "size": 0.14, "speed": 1.2, "gravity": -1.4}},
	"move_hot_foot": {"name": "Hot Foot", "rarity": "common", "collection": "lava_fire", "kind": "hotfoot",
		"desc": "Ow, ow, ow! Four frantic little hops across a board that's far too hot.",
		"swatch": [Color("ffe14d"), Color("ff7a1a"), Color("e8341c")],
		"start": {"shape": "flame", "colors": [Color("ffe14d"), Color("ff8a1f"), Color("e8341c", 0.4)], "amount": 6, "size": 0.2, "speed": 0.6, "gravity": 1.6},
		"land": {"shape": "puff", "colors": [Color("ffffff", 0.9), Color("bdb5cc", 0.6), Color("6e678c", 0.2)], "amount": 8, "size": 0.26, "speed": 0.6, "gravity": 1.0}},
	"move_frog_leap": {"name": "Frog Leap", "rarity": "common", "collection": "nature_garden", "kind": "frog",
		"desc": "Crouches way down, then one big froggy leap and a splat of a landing.",
		"swatch": [Color("7ddc8f"), Color("3fa85a"), Color("1f6a3a")],
		"land": {"shape": "leaf", "colors": [Color("b8f0a0"), Color("5fbf5a"), Color("2f8f4e")], "amount": 8, "size": 0.2, "speed": 1.1, "gravity": -1.2, "flat": true}},
	"move_waddle": {"name": "Penguin Waddle", "rarity": "common", "collection": "ice_snow", "kind": "waddle",
		"desc": "Rocks side to side in four short, proud penguin steps.",
		"swatch": [Color("1d1736"), Color("ffffff"), Color("ffb02e")],
		"land": {"shape": "snowflake", "colors": [Color("ffffff"), Color("d9f2ff"), Color("9fd6ff", 0.5)], "amount": 6, "size": 0.14, "speed": 0.6, "gravity": 0.2}},
	"move_tumbleweed": {"name": "Tumbleweed Roll", "rarity": "common", "collection": "wild_west", "kind": "tumble",
		"desc": "Rolls end over end across the board like a tumbleweed in a dusty breeze.",
		"swatch": [Color("e8c98a"), Color("c0641e"), Color("6b3e22")],
		"stream": "trail_dust_kick",
		"land": {"shape": "puff", "colors": [Color("f6e7c8"), Color("d9b98a", 0.7), Color("9a7a4e", 0.3)], "amount": 8, "size": 0.26, "speed": 0.8, "gravity": 0.3, "flat": true}},
	"move_gallop": {"name": "Knight's Gallop", "rarity": "common", "collection": "fantasy_kingdom", "kind": "gallop",
		"desc": "Three rocking canter bounds, like a knight's charger on parade.",
		"swatch": [Color("6a4ad6"), Color("ffd23f"), Color("e8344e")],
		"land": {"shape": "puff", "colors": [Color("efe6cf"), Color("cbbd9a", 0.6)], "amount": 6, "size": 0.22, "speed": 0.7, "gravity": 0.3, "flat": true}},
	"move_jeepney": {"name": "Jeepney Ride", "rarity": "rare", "collection": "pinoy_life", "kind": "jeepney",
		"desc": "A bumpy, swaying jeepney ride across the board, then a sudden \"Para po!\" stop.",
		"swatch": [Color("e8344e"), Color("ffd23f"), Color("2f6bd8"), Color("dde1e8")],
		"start": {"shape": "puff", "colors": [Color("d9d4e8", 0.9), Color("8f88a6", 0.6), Color("4a4560", 0.2)], "amount": 6, "size": 0.24, "speed": 0.5, "gravity": 0.6},
		"along": {"spec": {"shape": "puff", "colors": [Color("f6e7c8"), Color("d9b98a", 0.5)], "amount": 3, "size": 0.18, "speed": 0.4, "gravity": 0.3, "flat": true}, "count": 3, "from": 0.15, "to": 0.7},
		"land": {"shape": "puff", "colors": [Color("f6e7c8"), Color("d9b98a", 0.7), Color("9a7a4e", 0.3)], "amount": 8, "size": 0.24, "speed": 1.0, "gravity": 0.3, "flat": true}},
	"move_tinikling": {"name": "Tinikling Steps", "rarity": "rare", "collection": "pinoy_life", "kind": "tinikling",
		"desc": "Quick, light dance steps: in, out, in! Like hopping between clapping bamboo poles.",
		"swatch": [Color("e8c98a"), Color("5fbf5a"), Color("e8344e")],
		"land": {"shape": "flower", "colors": [Color("ffffff"), Color("fff6d6"), Color("ffe08a")], "amount": 7, "size": 0.18, "speed": 0.9, "gravity": -0.6}},
	"move_mole": {"name": "Mole Burrow", "rarity": "rare", "collection": "nature_garden", "kind": "burrow",
		"desc": "Digs down, tunnels under the board in a trail of dirt and pops up on the far side.",
		"swatch": [Color("c9b38a"), Color("8a6a3e"), Color("5fbf5a")],
		"start": {"shape": "puff", "colors": [Color("c4a878"), Color("8a6a3e", 0.7), Color("5a3a24", 0.3)], "amount": 8, "size": 0.26, "speed": 1.0, "gravity": -1.0},
		"along": {"spec": {"shape": "puff", "colors": [Color("c4a878"), Color("8a6a3e", 0.6)], "amount": 4, "size": 0.2, "speed": 0.8, "gravity": -1.6}, "count": 3, "from": 0.3, "to": 0.62},
		"land": {"shape": "puff", "colors": [Color("c4a878"), Color("8a6a3e", 0.7), Color("5a3a24", 0.3)], "amount": 10, "size": 0.28, "speed": 1.3, "gravity": -1.2}},
	"move_wind_up": {"name": "Wind-Up Walk", "rarity": "rare", "collection": "steampunk", "kind": "windup",
		"desc": "Click, click, click: winds itself up, then totters over like a clockwork toy.",
		"swatch": [Color("e8c06a"), Color("a8742a"), Color("5a3a1a")],
		"stream": "trail_cogs",
		"land": {"shape": "gear", "colors": [Color("fff1b0"), Color("e8c06a"), Color("a8742a")], "amount": 5, "size": 0.2, "speed": 0.9, "gravity": -1.2}},
	"move_pole_vault": {"name": "Pole Vault", "rarity": "rare", "collection": "greek_gods", "kind": "vault",
		"desc": "A short run-up, a plant, and an Olympian vault over to the next square.",
		"swatch": [Color("ffffff"), Color("4a8ad6"), Color("ffd23f")],
		"land": {"shape": "leaf", "colors": [Color("e8f5c8"), Color("9ccc65"), Color("5a8a2a")], "amount": 8, "size": 0.18, "speed": 1.0, "gravity": -0.8}},
	"move_shamble": {"name": "Zombie Shamble", "rarity": "rare", "collection": "zombie_outbreak", "kind": "shamble",
		"desc": "Lurch... drag... lurch. Two crooked zombie steps in a whiff of green fog.",
		"swatch": [Color("9acd5a"), Color("6a9a2a"), Color("3a2f4a")],
		"stream": "trail_ooze",
		"land": {"shape": "puff", "colors": [Color("d4f5a0", 0.8), Color("9acd5a", 0.5), Color("4a6a2a", 0.2)], "amount": 8, "size": 0.3, "speed": 0.5, "gravity": 0.4, "flat": true}},
	"move_ollie": {"name": "Skate Ollie", "rarity": "rare", "collection": "street_graffiti", "kind": "ollie",
		"desc": "Rolls up, pops an ollie with a full spin and lands it clean.",
		"swatch": [Color("ee5a1a"), Color("3ad6ff"), Color("1d1736")],
		"stream": "trail_spray_paint",
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("e3e0ea", 0.6)], "amount": 6, "size": 0.22, "speed": 0.8, "gravity": 0.2, "flat": true}},
	"move_neon_drift": {"name": "Neon Drift", "rarity": "rare", "collection": "synthwave", "kind": "drift",
		"desc": "Swings out sideways in a slick racing drift and straightens up on the square.",
		"swatch": [Color("e83a9a"), Color("3ad6ff"), Color("2a1650")],
		"stream": "trail_neon_streak",
		"land": {"shape": "ring", "colors": [Color("ffffff"), Color("ff6ac1"), Color("3ad6ff", 0.3)], "amount": 2, "size": 0.7, "speed": 0.0, "gravity": 0.0, "flat": true}},
	"move_blossom_breeze": {"name": "Blossom Breeze", "rarity": "rare", "collection": "sakura_blossom", "kind": "leaf_fall",
		"desc": "Caught by a spring breeze: up it goes, then it sways down like a falling petal.",
		"swatch": [Color("ffe3ee"), Color("ff9ec7"), Color("8a5a6a")],
		"stream": "trail_petals",
		"land": {"shape": "petal", "colors": [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")], "amount": 8, "size": 0.18, "speed": 0.8, "gravity": -0.4}},
	"move_balloon": {"name": "Balloon Float", "rarity": "rare", "collection": "cute_candy", "kind": "balloon",
		"desc": "Puffs up round as a balloon, bobs over and lets the air out to land.",
		"swatch": [Color("ffb3d1"), Color("ff6fa8"), Color("fff4fa")],
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("ffd1ea", 0.7)], "amount": 8, "size": 0.24, "speed": 1.0, "gravity": 0.4}},
	"move_commando": {"name": "Commando Crawl", "rarity": "rare", "collection": "military_classic", "kind": "crawl",
		"desc": "Hits the dirt, crawls over on its elbows and springs back up. Stay low!",
		"swatch": [Color("6f8f4e"), Color("8a7a4e"), Color("3c4a2e")],
		"along": {"spec": {"shape": "puff", "colors": [Color("efe6cf"), Color("cbbd9a", 0.5)], "amount": 3, "size": 0.18, "speed": 0.4, "gravity": 0.3, "flat": true}, "count": 3, "from": 0.25, "to": 0.7},
		"land": {"shape": "puff", "colors": [Color("efe6cf"), Color("cbbd9a", 0.6)], "amount": 6, "size": 0.22, "speed": 0.7, "gravity": 0.3, "flat": true}},
	"move_firefly": {"name": "Firefly Flit", "rarity": "rare", "collection": "philippine_myths", "kind": "flit",
		"desc": "Darts this way and that like a firefly over the rice fields at dusk.",
		"swatch": [Color("1d2a3a"), Color("e8ff7a"), Color("7ad6a0")],
		"stream": "trail_firefly",
		"land": {"shape": "dot", "colors": [Color("ffffff"), Color("f0ff9a"), Color("a8e05a", 0.0)], "amount": 8, "size": 0.12, "speed": 0.8, "gravity": 0.4}},
	"move_sandstorm": {"name": "Sandstorm Spin", "rarity": "rare", "collection": "ancient_egypt", "kind": "tornado",
		"desc": "Whirls up into a little desert twister, crosses the sand and spins down.",
		"swatch": [Color("f0d48a"), Color("d49a1a"), Color("2a6ab0")],
		"stream": "trail_golden_sand",
		"land": {"shape": "puff", "colors": [Color("fbe8b0"), Color("e8c06a", 0.6), Color("b88a3a", 0.2)], "amount": 8, "size": 0.26, "speed": 1.0, "gravity": 0.2, "flat": true}},
	"move_royal_bow": {"name": "Royal Bow", "rarity": "rare", "collection": "royal_gold", "kind": "bow",
		"desc": "Glides over with great dignity and finishes with a deep courtly bow.",
		"swatch": [Color("ffd54a"), Color("c8941a"), Color("6a1a3a")],
		"stream": "trail_royal_sparkle"},
	"move_cannon": {"name": "Cannon Shot", "rarity": "epic", "collection": "treasure_seas", "kind": "cannon",
		"desc": "Boom! Fired from a cannon, it tumbles over in a flat arc and thumps down in smoke.",
		"swatch": [Color("3a3350"), Color("ff8a1f"), Color("1f7fae")],
		"start": {"shape": "puff", "colors": [Color("ffffff"), Color("d9d4e8", 0.8), Color("8f88a6", 0.3)], "amount": 10, "size": 0.34, "speed": 1.2, "gravity": 0.6},
		"stream": "trail_smoke",
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("d9d4e8", 0.7), Color("a49dba", 0.3)], "amount": 12, "size": 0.32, "speed": 1.4, "gravity": 0.5, "flat": true}},
	"move_jump_jets": {"name": "Jump Jets", "rarity": "epic", "collection": "giant_robots", "kind": "jumpjet",
		"desc": "Crouches, blasts straight up on its jets, cruises over and touches down on thrust.",
		"swatch": [Color("2f6bd8"), Color("dde1e8"), Color("ff8a1f")],
		"stream": "trail_thruster",
		"land": {"shape": "puff", "colors": [Color("ffffff"), Color("d9d4e8", 0.7), Color("a49dba", 0.3)], "amount": 12, "size": 0.32, "speed": 1.4, "gravity": 0.5, "flat": true}},
	"move_loop": {"name": "Loop-the-Loop", "rarity": "epic", "collection": "sky_weather", "kind": "loop",
		"desc": "Flies a full stunt-plane loop on the way, writing it in the sky with smoke.",
		"swatch": [Color("ffffff"), Color("3d6bd6"), Color("ff5a5f")],
		"stream": "trail_smoke",
		"land": {"shape": "star", "colors": [Color("ffffff"), Color("bfeaff"), Color("3d6bd6")], "amount": 8, "size": 0.18, "speed": 1.0, "gravity": -0.4}},
	"move_quickdraw": {"name": "Quickdraw Dash", "rarity": "epic", "collection": "samurai_ronin", "kind": "iaido",
		"desc": "Holds its stance... then crosses in a single blink, scattering red maple leaves.",
		"swatch": [Color("1d1736"), Color("b8282e"), Color("f4ead2")],
		"stream": "trail_speed_lines",
		"mid": {"shape": "leaf", "colors": [Color("ffb08a"), Color("e8401c"), Color("b8282e")], "amount": 10, "size": 0.2, "speed": 1.4, "gravity": -0.6}},
	"move_hero_flight": {"name": "Hero Flight", "rarity": "epic", "collection": "comic_hero", "kind": "hero",
		"desc": "Launches off, soars across flat out, then lands in a heroic crouch.",
		"swatch": [Color("e8b21a"), Color("e8344e"), Color("2f6bd8")],
		"stream": "trail_speed_lines",
		"land": {"shape": "star", "colors": [Color("fff6c8"), Color("ffd24a"), Color("ff8a1f")], "amount": 10, "size": 0.22, "speed": 1.6, "gravity": -0.6, "flat": true}},
	"move_moonwalk": {"name": "Backslide Spin", "rarity": "epic", "collection": "concert_stage", "kind": "moonwalk",
		"desc": "Slides over backwards on smooth little steps, then finishes with a twirl.",
		"swatch": [Color("1d1736"), Color("ffffff"), Color("9a3ad6")],
		"land": {"shape": "note", "colors": [Color("ffffff"), Color("ff6ac1"), Color("9a3ad6")], "amount": 6, "size": 0.24, "speed": 1.0, "gravity": 0.8}},
	"move_glitch": {"name": "Glitch Step", "rarity": "epic", "collection": "cyber_neon", "kind": "glitch",
		"desc": "Stutters across in corrupted jumps: here, there, back, there. Signal lost... found.",
		"swatch": [Color("1b1440"), Color("3ad6ff"), Color("ff2bd6")],
		"stream": "trail_data_stream",
		"start": {"shape": "square", "colors": [Color("e8fbff"), Color("3ad6ff"), Color("ff2bd6", 0.3)], "amount": 8, "size": 0.12, "speed": 0.8, "gravity": 0.0},
		"land": {"shape": "square", "colors": [Color("e8fbff"), Color("3ad6ff"), Color("ff2bd6", 0.3)], "amount": 10, "size": 0.12, "speed": 1.0, "gravity": 0.0}},
	"move_koi_leap": {"name": "Koi Leap", "rarity": "epic", "collection": "great_wave", "kind": "koi",
		"desc": "Leaps from the water like a koi up a waterfall, wriggling, with a splash at each end.",
		"swatch": [Color("ff8a3d"), Color("ffffff"), Color("2a4a8a")],
		"stream": "trail_koi",
		"start": {"shape": "bubble", "colors": [Color("ffffff"), Color("c8f2ff"), Color("6fb8ff", 0.4)], "amount": 8, "size": 0.18, "speed": 1.2, "gravity": -2.0},
		"land": {"shape": "bubble", "colors": [Color("ffffff"), Color("c8f2ff"), Color("6fb8ff", 0.4)], "amount": 10, "size": 0.2, "speed": 1.4, "gravity": -2.0}},
	"move_power_up": {"name": "Power-Up Leap", "rarity": "epic", "collection": "anime_power", "kind": "charge",
		"desc": "Shakes as it charges up in a ring of light, then blasts over in one huge leap.",
		"swatch": [Color("fff6c8"), Color("ffd23f"), Color("e8402c")],
		"start": {"shape": "glow_ring", "colors": [Color("ffffff"), Color("ffe58a"), Color("ff8a1f", 0.3)], "amount": 2, "size": 0.8, "speed": 0.0, "gravity": 0.0, "flat": true},
		"stream": "trail_lightning",
		"land": {"shape": "star", "colors": [Color("ffffff"), Color("ffe58a"), Color("ff8a1f")], "amount": 12, "size": 0.22, "speed": 1.8, "gravity": -0.5, "flat": true}},
	"move_phoenix": {"name": "Phoenix Dive", "rarity": "legendary", "collection": "lava_fire", "kind": "phoenix",
		"desc": "Bursts into flame, soars high in a fiery spin and dives down onto the square in a ring of fire.",
		"swatch": [Color("ffe14d"), Color("ff7a1a"), Color("b8121c")],
		"start": {"shape": "flame", "colors": [Color("fff3a8"), Color("ff8a1f"), Color("e8341c", 0.4)], "amount": 10, "size": 0.3, "speed": 1.0, "gravity": 1.8},
		"stream": "trail_fire",
		"land": {"shape": "flame", "colors": [Color("fff3a8"), Color("ff8a1f"), Color("e8341c", 0.3)], "amount": 16, "size": 0.3, "speed": 1.8, "gravity": 1.2, "flat": true}},
	"move_black_hole": {"name": "Black Hole", "rarity": "legendary", "collection": "space_opera", "kind": "vortex",
		"desc": "Spirals down into a tiny black hole and spins back out of a white one on the far square.",
		"swatch": [Color("0d0a24"), Color("8b5cf6"), Color("ffd24a")],
		"start": {"shape": "glow_ring", "colors": [Color("ffffff"), Color("b49bff"), Color("4a2a8a", 0.3)], "amount": 2, "size": 0.8, "speed": 0.0, "gravity": 0.0, "flat": true},
		"mid": {"shape": "glow_ring", "colors": [Color("ffffff"), Color("ffe58a"), Color("8b5cf6", 0.3)], "amount": 2, "size": 0.8, "speed": 0.0, "gravity": 0.0, "flat": true},
		"land": {"shape": "star", "colors": [Color("ffffff"), Color("ffd24a"), Color("8b5cf6")], "amount": 14, "size": 0.2, "speed": 1.6, "gravity": -0.3}},
	"move_thunder": {"name": "Thunder Strike", "rarity": "legendary", "collection": "norse_vikings", "kind": "thunder",
		"desc": "Rises spinning into the storm, then comes down on the square like a bolt of thunder.",
		"swatch": [Color("1d2a4a"), Color("bfeaff"), Color("ffe14d")],
		"stream": "trail_lightning",
		"land": {"shape": "bolt", "colors": [Color("ffffff"), Color("fffbd1"), Color("6fd3ff")], "amount": 6, "size": 0.5, "speed": 1.4, "gravity": 0.0, "flat": true},
		"land2": {"shape": "puff", "colors": [Color("ffffff"), Color("d9e8ff", 0.7), Color("8fa8d6", 0.3)], "amount": 12, "size": 0.32, "speed": 1.6, "gravity": 0.4, "flat": true}},
	"move_snowball": {"name": "Snowball Roll", "rarity": "rare", "season": "christmas", "kind": "snowball",
		"desc": "Rolls over, gathering snow and growing as it goes, then shakes it all off.",
		"swatch": [Color("ffffff"), Color("d9f2ff"), Color("e63946")],
		"land": {"shape": "snowflake", "colors": [Color("ffffff"), Color("e6f6ff"), Color("bfe3ff", 0.5)], "amount": 14, "size": 0.2, "speed": 1.4, "gravity": -0.4}},
	"move_cupid_arrow": {"name": "Cupid's Arrow", "rarity": "rare", "season": "valentines", "kind": "arrow",
		"desc": "Flies straight and true like an arrow from Cupid's bow and lands with a wobbly thwang.",
		"swatch": [Color("ffd1e1"), Color("ff3b6e"), Color("ffd23f")],
		"stream": "trail_hearts",
		"land": {"shape": "heart", "colors": [Color("ffc2d8"), Color("ff6f9f"), Color("ff3b6e")], "amount": 8, "size": 0.2, "speed": 1.0, "gravity": 0.8}},
	"move_lion_dance": {"name": "Lion Dance", "rarity": "rare", "season": "lunar_new_year", "kind": "lion_dance",
		"desc": "A bold lion-dance leap, then a proud shake of the mane for luck.",
		"swatch": [Color("d62828"), Color("ffcf3f"), Color("ffffff")],
		"land": {"shape": "sparkle", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d62828")], "amount": 12, "size": 0.18, "speed": 1.4, "gravity": -1.0}},
	"move_ghost_drift": {"name": "Ghost Drift", "rarity": "rare", "season": "halloween", "kind": "ghost",
		"desc": "Wafts over, wavy and wobbly, like a little sheet ghost. Boo!",
		"swatch": [Color("ffffff"), Color("c9a6ff"), Color("2b1740")],
		"start": {"shape": "ghost", "colors": [Color("ffffff"), Color("ffffff", 0.6)], "amount": 3, "size": 0.26, "speed": 0.4, "gravity": 0.8},
		"land": {"shape": "puff", "colors": [Color("ffffff", 0.9), Color("e3d6ff", 0.6), Color("8b5cf6", 0.2)], "amount": 8, "size": 0.26, "speed": 0.6, "gravity": 0.6}},
	"move_surf": {"name": "Surf's Up", "rarity": "rare", "season": "summer", "kind": "surf",
		"desc": "Catches a wave and carves an S across the board in a spray of sea foam.",
		"swatch": [Color("1fa0c8"), Color("ffe38a"), Color("ff6f5f")],
		"stream": "trail_sea_foam",
		"land": {"shape": "bubble", "colors": [Color("ffffff"), Color("c8f2ff"), Color("6fb8ff", 0.4)], "amount": 10, "size": 0.2, "speed": 1.2, "gravity": -1.6}},
}

## How long each kind takes, as a share of the classic hop's time for the same distance.
const PACE := {
	"slide": 0.78, "bounce": 0.95, "tiptoe": 0.9, "march": 0.92, "stomp": 1.0, "spin": 0.95, "flip": 0.95,
	"glide": 1.0, "skate": 0.92, "jelly": 0.95, "zigzag": 0.9, "swirl": 1.0, "teleport": 0.85, "rocket": 1.0,
	"ninja": 0.6, "zip": 0.85, "hover": 0.95, "comet": 1.0, "sleigh": 0.95, "broom": 1.0, "float": 1.0,
	"hop_burst": 1.0,
	"pogo": 0.95, "pixel_step": 0.9, "hotfoot": 0.95, "frog": 1.0, "waddle": 0.92, "tumble": 0.95, "gallop": 0.95,
	"jeepney": 0.95, "tinikling": 0.92, "burrow": 1.0, "windup": 1.0, "vault": 1.0, "shamble": 1.0, "ollie": 0.95,
	"drift": 0.9, "leaf_fall": 1.0, "balloon": 1.0, "crawl": 1.0, "flit": 1.0, "tornado": 1.0, "bow": 1.0,
	"cannon": 0.9, "jumpjet": 1.0, "loop": 1.0, "iaido": 0.95, "hero": 1.0, "moonwalk": 1.0, "glitch": 0.9,
	"koi": 1.0, "charge": 1.0, "phoenix": 1.0, "vortex": 1.0, "thunder": 1.0, "snowball": 1.0, "arrow": 0.9,
	"lion_dance": 1.0, "ghost": 1.0, "surf": 1.0,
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
	var roll_axis := Vector3(local.x, 0.0, local.z).normalized()  # Barrel rolls turn around the travel itself.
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
		rig.rotation = lean * float(p["lean"]) + Vector3(0.0, float(p["spin"]), 0.0) + roll_axis * float(p["roll"])
	t.tween_method(pose, 0.0, 1.0, time)
	# Bursts and the riding trail run alongside the motion (each joins the step above).
	if style.has("start"):
		_burst_later(t, piece, start, style["start"], 0.0)
	if style.has("mid"):
		_burst_later(t, piece, finish, style["mid"], time * 0.45)
	for key: String in ["land", "land2"]:
		if style.has(key):
			_burst_later(t, piece, finish, style[key], time * float(_LANDS_AT.get(kind, 0.72)))
	if style.has("along"):
		# Puffs dropped along the way (dust kicked up, a tunnel's dirt).
		var along: Dictionary = style["along"]
		var count := int(along.get("count", 3))
		for i in count:
			var share := lerpf(float(along.get("from", 0.2)), float(along.get("to", 0.7)), i / maxf(count - 1, 1.0))
			var at := start.lerp(finish, float(_pose(kind, share, distance)["along"]))
			_burst_later(t, piece, at, along["spec"], time * share)
	if style.has("stream"):
		var stream: String = style["stream"]
		var ride := time * float(_STREAM_SHARE.get(kind, 0.7))
		t.parallel().tween_callback(func() -> void:
			if is_instance_valid(rig):
				TrailFX.emit(rig, stream, ride)).set_delay(time * float(_STREAM_AT.get(kind, 0.08)))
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
	"pogo": 0.86, "pixel_step": 0.8, "hotfoot": 0.85, "frog": 0.72, "waddle": 0.85, "tumble": 0.8, "gallop": 0.85,
	"jeepney": 0.82, "tinikling": 0.85, "burrow": 0.66, "windup": 0.86, "vault": 0.8, "shamble": 0.85, "ollie": 0.72,
	"drift": 0.8, "leaf_fall": 0.84, "balloon": 0.86, "crawl": 0.9, "flit": 0.86, "tornado": 0.82, "bow": 0.62,
	"cannon": 0.62, "jumpjet": 0.84, "loop": 0.82, "iaido": 0.52, "hero": 0.74, "moonwalk": 0.88, "glitch": 0.84,
	"koi": 0.72, "charge": 0.76, "phoenix": 0.72, "vortex": 0.62, "thunder": 0.62, "snowball": 0.76, "arrow": 0.5,
	"lion_dance": 0.55, "ghost": 0.84, "surf": 0.8,
}
## How long a riding trail lasts, as a share of the move.
const _STREAM_SHARE := {"ninja": 0.55, "zip": 0.45, "rocket": 0.7, "comet": 0.7, "iaido": 0.3, "cannon": 0.5,
	"jumpjet": 0.72, "arrow": 0.42, "hero": 0.6, "phoenix": 0.62, "thunder": 0.55, "glitch": 0.75}
## When a riding trail starts, as a share of the move (else early on).
const _STREAM_AT := {"iaido": 0.4, "cannon": 0.14, "jumpjet": 0.14, "hero": 0.12, "charge": 0.4,
	"phoenix": 0.05, "loop": 0.12, "ollie": 0.0}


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
	var roll := 0.0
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
			var extra := _pose_more(kind, u, distance)
			if not extra.is_empty():
				return extra
			var k := minf(u / 0.7, 1.0)
			along = _smooth(k)
			y = sin(k * PI) * 0.4
			squash = _land_squash(u, 0.7, 0.1)
	return {"along": along, "aside": aside, "y": y, "scale": squash, "lean": lean, "spin": spin, "roll": roll}


## The newer kinds (see _pose); {} for an unknown kind. Same fields as _pose, plus "roll" (radians
## around the travel direction itself, a barrel roll; positive tips the top to the left).
static func _pose_more(kind: String, u: float, distance: float) -> Dictionary:
	var along := _smooth(u)
	var aside := 0.0
	var y := 0.0
	var squash := Vector3.ONE
	var lean := 0.0
	var spin := 0.0
	var roll := 0.0
	var d := maxf(distance, 0.5)
	match kind:
		"pogo":
			# Three tall hops: stretched in the air, squashed on each touch.
			var k := minf(u / 0.86, 1.0)
			var arc := sin(fmod(minf(k, 0.999) * 3.0, 1.0) * PI)
			along = k
			y = arc * (0.3 if k > 0.667 else 0.44)
			var stretch := 0.22 * arc
			squash = Vector3(1.0 - stretch * 0.5, 1.0 + stretch, 1.0 - stretch * 0.5) * _contact_squash(arc, 0.24) * _land_squash(u, 0.86, 0.14)
			lean = 0.08
		"pixel_step":
			# Four blocky steps: pop up in place, then snap forward and down (no in-betweens).
			var k := minf(u / 0.8, 1.0)
			var step := minf(floorf(k * 4.0), 3.0)
			var f := k * 4.0 - step
			along = (step + (1.0 if f >= 0.5 else 0.0)) / 4.0
			y = 0.16 if f < 0.5 else 0.0
			if f >= 0.5 and f < 0.68:
				squash = Vector3(1.1, 0.86, 1.1)
		"hotfoot":
			var k := minf(u / 0.85, 1.0)
			var arc := sin(fmod(minf(k, 0.999) * 4.0, 1.0) * PI)
			along = k
			y = arc * 0.2
			aside = 0.05 * sin(k * PI * 8.0)
			spin = 0.35 * sin(k * TAU * 2.0)
			roll = 0.12 * sin(k * TAU * 4.0)
			squash = _contact_squash(arc, 0.14) * _land_squash(u, 0.85, 0.08)
		"frog":
			if u < 0.25:
				var c := _smooth(u / 0.25)
				along = 0.0
				squash = Vector3(1.0 + 0.22 * c, 1.0 - 0.38 * c, 1.0 + 0.22 * c)
				lean = -0.1 * c
			else:
				var k := minf((u - 0.25) / 0.47, 1.0)
				along = _sine(k)
				y = sin(k * PI) * 0.75
				var s := maxf(0.0, 1.0 - k * 2.0)
				squash = Vector3(1.0 - 0.15 * s, 1.0 + 0.3 * s, 1.0 - 0.15 * s) * _land_squash(u, 0.72, 0.24)
				lean = 0.25 * sin(k * PI)
		"waddle":
			var k := minf(u / 0.85, 1.0)
			var w := sin(k * TAU * 2.0)
			along = k
			roll = 0.24 * w
			y = 0.06 * absf(w)
			spin = 0.1 * w
			squash = _land_squash(u, 0.85, 0.06)
		"tumble":
			# End over end, turning about its middle, with little bounces.
			var k := minf(u / 0.8, 1.0)
			var turn := TAU * 2.0 * _smooth(k)
			var centre := _about_center(turn, 0.3)
			along = k * 0.6 + _smooth(k) * 0.4 + centre.x / d
			y = centre.y + 0.22 * sin(k * PI) + 0.08 * absf(sin(k * PI * 3.0))
			lean = turn
			roll = 0.1 * sin(k * TAU)
			squash = _land_squash(u, 0.8, 0.1)
		"gallop":
			var k := minf(u / 0.85, 1.0)
			var b := fmod(minf(k, 0.999) * 3.0, 1.0)
			along = k
			y = 0.24 * sin(b * PI)
			lean = 0.22 * sin(b * TAU)
			squash = _contact_squash(sin(b * PI), 0.08) * _land_squash(u, 0.85, 0.08)
		"jeepney":
			# Pulls away leaning back, rattles over the bumps, lurches forward on the stop.
			var k := minf(u / 0.82, 1.0)
			along = _smooth(k)
			y = 0.07 * absf(sin(k * PI * 5.0)) * (1.0 - k * 0.5)
			lean = -0.14 * sin(minf(k / 0.35, 1.0) * PI) + 0.3 * sin(clampf((k - 0.7) / 0.3, 0.0, 1.0) * PI) - 0.12 * _settle(u, 0.82)
			roll = 0.07 * sin(k * PI * 5.0)
			squash = _land_squash(u, 0.82, 0.05)
		"tinikling":
			# In, out, in: three quick steps to either side of the line, on the beat.
			var k := minf(u / 0.85, 1.0)
			var n := mini(int(k * 3.0), 2)
			var f := minf((k * 3.0 - n) / 0.7, 1.0)
			var e := _smooth(f)
			var spots := [0.0, 0.16, -0.16, 0.0]
			along = (n + e) / 3.0
			aside = lerpf(spots[n], spots[n + 1], e)
			y = 0.2 * sin(f * PI)
			spin = 0.2 * (1.0 if n % 2 == 0 else -1.0) * sin(f * PI)
			squash = _contact_squash(sin(f * PI), 0.1) * _land_squash(u, 0.85, 0.06)
		"burrow":
			# Drills down, tunnels across under the board, bursts up on the far side.
			if u < 0.28:
				var c := u / 0.28
				along = 0.0
				y = 0.12 * sin(minf(c * 2.0, 1.0) * PI) - 0.85 * _ease_in(c)
				spin = TAU * _smooth(c)
				squash = Vector3(1.0 - 0.15 * c, 1.0 + 0.1 * c, 1.0 - 0.15 * c)
			elif u < 0.56:
				along = _smooth((u - 0.28) / 0.28)
				y = -0.85
				spin = TAU
				squash = Vector3(0.85, 1.1, 0.85)
			else:
				var c := minf((u - 0.56) / 0.2, 1.0)
				along = 1.0
				y = -0.85 + 0.95 * _back_out(c) - 0.1 * _smooth((u - 0.76) / 0.24)
				spin = TAU + TAU * _smooth(c)
				squash = Vector3(0.85, 1.1, 0.85).lerp(Vector3.ONE, c) * _land_squash(u, 0.76, 0.12)
		"windup":
			if u < 0.32:
				# Four clicks of the key...
				var c := u / 0.32
				var n := floorf(c * 4.0)
				var f := c * 4.0 - n
				spin = -TAU * (n + _smooth(minf(f / 0.5, 1.0))) / 4.0
				squash = Vector3(1.0, 1.0 - 0.07 * sin(f * PI), 1.0)
				along = 0.0
			else:
				# ...then a jerky clockwork totter.
				var k := minf((u - 0.32) / 0.54, 1.0)
				along = k
				spin = -TAU + 0.15 * sin(k * TAU * 3.0)
				y = 0.06 * absf(sin(k * PI * 6.0))
				roll = 0.12 * sin(k * PI * 6.0)
				squash = _land_squash(u, 0.86, 0.06)
		"vault":
			if u < 0.3:
				var c := u / 0.3
				along = 0.22 * c
				y = 0.05 * absf(sin(c * PI * 3.0))
				lean = 0.18 * c
			elif u < 0.4:
				var c := (u - 0.3) / 0.1
				along = 0.22 + 0.04 * c
				squash = Vector3.ONE.lerp(Vector3(1.12, 0.82, 1.12), sin(c * PI))
				lean = 0.18 - 0.5 * c
			else:
				var k := minf((u - 0.4) / 0.4, 1.0)
				along = lerpf(0.26, 1.0, _sine(k))
				y = sin(k * PI) * 1.0
				lean = -0.32 * (1.0 - k) + 0.3 * sin(k * PI) * k
				squash = _land_squash(u, 0.8, 0.12)
		"shamble":
			# Lurch... drag... lurch, hunched over and lolling side to side.
			var k := minf(u / 0.85, 1.0)
			var n := minf(floorf(k * 2.0), 1.0)
			var f := k * 2.0 - n
			var lurch := minf(f / 0.6, 1.0)
			along = (n + _ease_out(lurch)) / 2.0
			y = (0.14 if n == 0.0 else 0.08) * sin(lurch * PI)
			roll = (0.22 if n == 0.0 else -0.22) * sin(f * PI)
			lean = 0.18 * sin(k * PI)
			spin = 0.2 * sin(k * TAU)
			squash = _land_squash(u, 0.85, 0.06)
		"ollie":
			if u < 0.3:
				along = 0.3 * (u / 0.3)
				lean = -0.06
			elif u < 0.72:
				var k := (u - 0.3) / 0.42
				along = lerpf(0.3, 0.88, k)
				y = 0.5 * sin(k * PI)
				spin = TAU * _smooth(k)
				lean = -0.25 * sin(k * TAU)
				squash = Vector3(1.0, 1.0 + 0.1 * sin(k * PI), 1.0)
			else:
				var c := minf((u - 0.72) / 0.2, 1.0)
				along = lerpf(0.88, 1.0, _ease_out(c))
				spin = TAU
				squash = _land_squash(u, 0.72, 0.12)
		"drift":
			# Swings its tail out sideways round the corner, then straightens.
			var k := minf(u / 0.8, 1.0)
			along = _smooth(k)
			aside = 0.28 * sin(k * PI) * minf(d, 1.5)
			spin = PI * 0.5 * sin(k * PI)
			roll = -0.12 * sin(k * PI)
			y = 0.04 * sin(k * PI)
			squash = _land_squash(u, 0.8, 0.05)
		"leaf_fall":
			if u < 0.25:
				var c := _ease_out(u / 0.25)
				along = 0.12 * c
				y = 0.95 * c
				spin = 0.5 * c
			else:
				var k := minf((u - 0.25) / 0.59, 1.0)
				along = lerpf(0.12, 1.0, _sine(k))
				y = 0.95 * (1.0 - k)
				aside = 0.25 * sin(k * TAU * 1.5) * (1.0 - k)
				roll = 0.45 * cos(k * TAU * 1.5) * (1.0 - k) * minf(k * 6.0, 1.0)
				spin = 0.5 * (1.0 - k)
				squash = _land_squash(u, 0.84, 0.06)
		"balloon":
			if u < 0.22:
				var c := _smooth(u / 0.22)
				squash = Vector3(1.0 + 0.4 * c, 1.0 + 0.2 * c, 1.0 + 0.4 * c)
				y = 0.25 * c
				along = 0.0
			elif u < 0.7:
				var k := (u - 0.22) / 0.48
				along = _sine(k)
				y = 0.25 + 0.45 * sin(k * PI)
				roll = 0.15 * sin(k * TAU)
				squash = Vector3(1.4, 1.2, 1.4) * (1.0 + 0.04 * sin(k * TAU * 3.0))
			else:
				# The air rushes out: it spins and shrinks back down.
				var c := minf((u - 0.7) / 0.16, 1.0)
				var s := 1.0 - c
				along = 1.0
				y = 0.25 * (1.0 - _ease_in(c))
				spin = TAU * _smooth(c)
				squash = Vector3(1.0 + 0.4 * s, 1.0 + 0.2 * s, 1.0 + 0.4 * s) * (1.0 + 0.08 * sin(c * TAU * 3.0) * s) * _land_squash(u, 0.86, 0.1)
		"crawl":
			const PRONE := 1.25
			if u < 0.2:
				var c := _smooth(u / 0.2)
				lean = PRONE * c
				y = 0.08 * sin(c * PI)
				along = 0.05 * c
			elif u < 0.74:
				var k := (u - 0.2) / 0.54
				lean = PRONE
				along = lerpf(0.05, 0.9, k - sin(k * TAU * 3.0) / (TAU * 3.0))
				roll = 0.12 * sin(k * TAU * 3.0)
				y = 0.03 * absf(sin(k * PI * 3.0))
			else:
				var c := minf((u - 0.74) / 0.16, 1.0)
				lean = PRONE * (1.0 - _back_out(c))
				along = lerpf(0.9, 1.0, _smooth(c))
				y = 0.15 * sin(c * PI)
				squash = _land_squash(u, 0.9, 0.08)
		"flit":
			# Four darts, each quick then hovering, wandering to either side.
			var k := minf(u / 0.86, 1.0)
			var stops := [0.0, 0.32, 0.22, 0.7, 1.0]
			var sides := [0.0, 0.22, -0.18, 0.12, 0.0]
			var n := mini(int(k * 4.0), 3)
			var e := _ease_out(minf((k * 4.0 - n) / 0.45, 1.0))
			along = lerpf(stops[n], stops[n + 1], e)
			aside = lerpf(sides[n], sides[n + 1], e) * minf(d, 1.5)
			y = 0.42 * sin(k * PI) + 0.05 * sin(u * TAU * 5.0) * sin(k * PI)
			spin = 0.3 * sin(k * TAU * 2.0)
			squash = _land_squash(u, 0.86, 0.05)
		"tornado":
			var k := minf(u / 0.82, 1.0)
			var w := sin(k * PI)
			along = _smooth(k)
			y = 0.35 * w
			spin = TAU * 3.0 * _smooth(k)
			aside = 0.08 * sin(k * TAU * 2.0)
			roll = 0.12 * w * sin(u * TAU * 4.0)
			squash = Vector3(1.0 - 0.22 * w, 1.0 + 0.25 * w, 1.0 - 0.22 * w) * _land_squash(u, 0.82, 0.08)
		"bow":
			if u < 0.62:
				var k := u / 0.62
				along = _sine(k)
				y = 0.22 * sin(k * PI)
			else:
				along = 1.0
				lean = 0.55 * sin((u - 0.62) / 0.38 * PI)
				squash = _land_squash(u, 0.62, 0.05)
		"cannon":
			if u < 0.14:
				var c := u / 0.14
				along = 0.0
				squash = Vector3(1.0 + 0.15 * c, 1.0 - 0.22 * c, 1.0 + 0.15 * c)
				lean = -0.25 * c
			else:
				# Two tumbles in a flat, fast arc, about its middle.
				var k := minf((u - 0.14) / 0.48, 1.0)
				var turn := TAU * 2.0 * k
				var centre := _about_center(turn, 0.3)
				along = 1.0 - pow(1.0 - k, 1.4) + centre.x / d
				y = 0.55 * sin(k * PI) + centre.y
				lean = turn - 0.25 * (1.0 - minf(k * 4.0, 1.0))
				squash = _land_squash(u, 0.62, 0.22)
		"jumpjet":
			if u < 0.16:
				var c := u / 0.16
				along = 0.0
				squash = Vector3(1.0 + 0.12 * c, 1.0 - 0.2 * c, 1.0 + 0.12 * c)
				aside = 0.02 * sin(c * PI * 9.0)
			elif u < 0.36:
				var c := (u - 0.16) / 0.2
				along = 0.0
				y = 0.95 * _ease_out(c)
				squash = Vector3(0.9, 1.15, 0.9).lerp(Vector3.ONE, c)
			elif u < 0.62:
				var c := (u - 0.36) / 0.26
				along = _smooth(c)
				y = 0.95 + 0.04 * sin(c * TAU)
				lean = 0.22 * sin(c * PI)
			else:
				# Down on thrust: fast at first, gentle at the bottom.
				var c := minf((u - 0.62) / 0.22, 1.0)
				along = 1.0
				y = 0.95 * (1.0 - _ease_out(c))
				squash = _land_squash(u, 0.84, 0.14)
		"loop":
			# A vertical loop mid-flight: up the front, upside down over the top, down the back,
			# nose following the circle, turning about its middle.
			var k := minf(u / 0.82, 1.0)
			var r := 0.42
			var theta := TAU * _smooth(clampf((k - 0.12) / 0.76, 0.0, 1.0))
			var centre := _about_center(-theta, 0.3)
			along = k + (r * sin(theta) + centre.x) / d
			y = r * (1.0 - cos(theta)) + centre.y + 0.14 * sin(k * PI)
			lean = -theta
			squash = _land_squash(u, 0.82, 0.1)
		"iaido":
			if u < 0.42:
				# Still, low and ready...
				var c := _smooth(u / 0.42)
				along = 0.0
				lean = -0.18 * c
				squash = Vector3(1.0 + 0.08 * c, 1.0 - 0.12 * c, 1.0 + 0.08 * c)
			elif u < 0.5:
				# ...one blink across...
				var c := (u - 0.42) / 0.08
				along = _ease_out(c)
				lean = lerpf(-0.18, 0.45, c)
				squash = Vector3(0.75, 0.9, 1.7)
			else:
				# ...and a short skid as it follows through.
				var c := minf((u - 0.5) / 0.4, 1.0)
				along = 1.0 + (0.08 / d) * sin(c * PI) * (1.0 - c)
				lean = 0.45 * (1.0 - _smooth(c))
				squash = Vector3(0.75, 0.9, 1.7).lerp(Vector3.ONE, minf(c * 3.0, 1.0))
		"hero":
			if u < 0.12:
				var c := u / 0.12
				along = 0.0
				squash = Vector3(1.0 + 0.1 * c, 1.0 - 0.16 * c, 1.0 + 0.1 * c)
			elif u < 0.74:
				# Flat out, fist first.
				var k := (u - 0.12) / 0.62
				along = _smooth(k)
				y = 0.65 * sin(k * PI)
				lean = 1.15 * sqrt(sin(k * PI))
				squash = Vector3(1.0, 1.0 + 0.12 * sin(k * PI), 1.0)
			else:
				along = 1.0
				squash = _land_squash(u, 0.74, 0.24)
		"moonwalk":
			if u < 0.62:
				var k := u / 0.62
				along = _sine(k)
				lean = -0.2 * minf(k * 4.0, 1.0)
				y = 0.035 * absf(sin(k * PI * 4.0))
				roll = 0.06 * sin(k * PI * 4.0)
			elif u < 0.88:
				var c := (u - 0.62) / 0.26
				along = 1.0
				lean = -0.2 * (1.0 - c)
				spin = TAU * _ease_out(c)
				y = 0.1 * sin(c * PI)
				squash = Vector3.ONE.lerp(Vector3(0.92, 1.1, 0.92), sin(c * PI))
			else:
				along = 1.0
				spin = TAU
				lean = 0.12 * sin((u - 0.88) / 0.12 * PI)
		"glitch":
			# Six corrupted jumps, each snapping to a wrong-ish spot, smeared while it jumps.
			var k := minf(u / 0.84, 1.0)
			var stops := [0.0, 0.42, 0.18, 0.66, 0.5, 0.92, 1.0]
			var sides := [0.0, 0.14, -0.12, 0.08, -0.16, 0.06, 0.0]
			var n := mini(int(k * 6.0), 5)
			var snap := minf((k * 6.0 - n) / 0.15, 1.0)
			var smear := 1.0 - snap
			along = lerpf(stops[n], stops[n + 1], snap)
			aside = lerpf(sides[n], sides[n + 1], snap)
			y = 0.05 * smear
			squash = Vector3(1.0 + 0.5 * smear, 1.0 - 0.45 * smear, 1.0 - 0.2 * smear)
		"koi":
			var k := minf(u / 0.72, 1.0)
			along = _smooth(k)
			y = 0.8 * sin(k * PI)
			lean = -0.6 * sin(k * TAU)
			spin = 0.45 * sin(k * TAU * 3.0) * sin(k * PI)
			squash = _land_squash(u, 0.72, 0.12)
		"charge":
			if u < 0.4:
				# Shaking as it powers up.
				var c := u / 0.4
				along = 0.0
				aside = 0.035 * sin(c * PI * 26.0) * c
				y = 0.08 * c
				squash = Vector3(1.0 + 0.1 * c, 1.0 - 0.14 * c, 1.0 + 0.1 * c) * (1.0 + 0.05 * sin(c * PI * 9.0) * c)
			else:
				var k := minf((u - 0.4) / 0.36, 1.0)
				along = _ease_out(k)
				y = 0.08 * (1.0 - k) + 0.65 * sin(k * PI)
				lean = 0.35 * sin(k * PI)
				squash = Vector3(0.88, 1.18, 0.88).lerp(Vector3.ONE, k) * _land_squash(u, 0.76, 0.16)
		"phoenix":
			if u < 0.4:
				var c := _ease_out(u / 0.4)
				along = 0.15 * c
				y = 1.3 * c
				spin = TAU * c
				squash = Vector3(1.0 - 0.1 * c, 1.0 + 0.15 * c, 1.0 - 0.1 * c)
			else:
				# The dive: steep and nose-down, pulling up just before the square.
				var k := minf((u - 0.4) / 0.32, 1.0)
				along = lerpf(0.15, 1.0, k)
				y = 1.3 * (1.0 - k * k)
				lean = 0.9 * sin(k * PI)
				spin = TAU
				squash = Vector3(0.9, 1.15, 0.9).lerp(Vector3.ONE, k) * _land_squash(u, 0.72, 0.2)
		"vortex":
			if u < 0.4:
				# Sucked into a point, spinning ever faster.
				var c := u / 0.4
				var s := maxf(0.02, 1.0 - _ease_in(c))
				along = 0.0
				squash = Vector3(s, s * (1.0 + 0.6 * c), s)
				spin = TAU * 3.0 * _ease_in(c)
				y = 0.2 * sin(c * PI * 0.5)
			elif u < 0.48:
				along = 1.0
				squash = Vector3.ONE * 0.02
				y = 0.2
			else:
				var c := minf((u - 0.48) / 0.14, 1.0)
				var s := maxf(0.02, _back_out(c))
				along = 1.0
				squash = Vector3(s, s, s) * _land_squash(u, 0.62, 0.12)
				spin = -TAU * 2.0 * (1.0 - _ease_out(c))
				y = 0.2 * (1.0 - c)
		"thunder":
			if u < 0.45:
				var c := _ease_out(u / 0.45)
				along = 0.5 * c
				y = 1.15 * c
				spin = TAU * 2.0 * c
				squash = Vector3(1.0 - 0.08 * c, 1.0 + 0.1 * c, 1.0 - 0.08 * c)
			elif u < 0.52:
				along = 0.5 + 0.5 * _smooth((u - 0.45) / 0.07)
				y = 1.15
				spin = TAU * 2.0
				squash = Vector3(0.92, 1.1, 0.92)
			else:
				# The strike: straight down, fast.
				var c := minf((u - 0.52) / 0.1, 1.0)
				along = 1.0
				y = 1.15 * (1.0 - c * c)
				spin = TAU * 2.0
				squash = Vector3(0.85, 1.3, 0.85).lerp(Vector3.ONE, c) * _land_squash(u, 0.62, 0.26)
		"snowball":
			var k := minf(u / 0.76, 1.0)
			var grow := 1.0 + 0.4 * k
			if u > 0.76:
				# Shakes the snow off and springs back to size.
				grow = 1.4 - 0.4 * _back_out(minf((u - 0.76) / 0.15, 1.0))
			var turn := TAU * 2.0 * _sine(k)
			var centre := _about_center(turn, 0.3 * grow)
			along = _sine(k) + centre.x / d
			y = centre.y + 0.05 * sin(k * PI)
			lean = turn
			squash = Vector3.ONE * grow
		"arrow":
			if u < 0.5:
				var k := u / 0.5
				along = k
				y = 0.35 * sin(k * PI)
				lean = -0.55 * cos(k * PI) * minf(k * 6.0, 1.0)
				squash = Vector3(0.9, 1.0, 1.25)
			else:
				# Thwang: it sticks in at a slant and quivers upright.
				var c := (u - 0.5) / 0.5
				along = 1.0
				lean = 0.55 * (1.0 - c) * cos(c * TAU * 3.0)
		"lion_dance":
			if u < 0.55:
				var k := u / 0.55
				along = _smooth(k)
				y = 0.55 * sin(k * PI)
				lean = -0.3 * sin(k * TAU)
			else:
				var c := (u - 0.55) / 0.45
				along = 1.0
				spin = 0.4 * sin(c * TAU * 3.0) * (1.0 - c)
				roll = 0.15 * sin(c * TAU * 3.0) * (1.0 - c)
				lean = 0.25 * sin(c * PI)
				squash = _land_squash(u, 0.55, 0.14)
		"ghost":
			var k := minf(u / 0.84, 1.0)
			var w := sin(u * TAU * 3.0)
			along = _sine(k)
			y = 0.5 * sin(k * PI) + 0.06 * sin(k * TAU * 3.0)
			aside = 0.12 * sin(k * TAU * 1.5) * sin(k * PI)
			roll = 0.15 * sin(k * TAU * 1.5)
			squash = Vector3(1.0 + 0.08 * w, 1.0 + 0.1 * sin(k * PI) - 0.05 * w, 1.0 + 0.08 * w) * _land_squash(u, 0.84, 0.06)
		"surf":
			var k := minf(u / 0.8, 1.0)
			along = _sine(k)
			y = 0.32 * sin(k * PI)
			aside = 0.2 * sin(k * TAU) * minf(d, 1.5)
			roll = 0.3 * sin(k * TAU)
			lean = -0.12 * sin(k * PI)
			spin = 0.3 * cos(k * TAU) * sin(k * PI)
			squash = _land_squash(u, 0.8, 0.06)
		_:
			return {}
	return {"along": along, "aside": aside, "y": y, "scale": squash, "lean": lean, "spin": spin, "roll": roll}


## Turning by `angle` about the base (where the rig pivots) as if about a middle `height` up: how
## far to shift it along the travel (tiles, x) and up (y).
static func _about_center(angle: float, height: float) -> Vector2:
	return Vector2(-height * sin(angle), height * (1.0 - cos(angle)))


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
