class_name TrailFX
extends RefCounted
## Move trails: left behind in world space while one of a side's pieces slides to a new tile.
## Particle trails: a short-lived CPUParticles3D is parented to the moving piece's rig (so it starts
## at the piece's height) but simulates in world space, so the particles stay where they were
## dropped. Stamp trails ("stamp", see TrailStamper): prints, tracks, ribbons and pop-ups placed
## along the piece's real path and turned the way it travels, one draw call per move. A style can
## have both.
##
## Style keys: shape, colors (over life), additive, amount, lifetime, size, velocity, gravity,
## spin, rainbow, flicker, upright (keep the sprite upright), stamp (TrailStamper settings).

const NONE := "none"

const STYLES := {
	"none": {"name": "No trail", "rarity": "common", "collection": "classics", "desc": "Pieces move without a trace.",
		"swatch": [Color("e9e4f5"), Color("c9c2dd")]},
	"trail_sparkle": {"name": "Sparkle", "rarity": "common", "collection": "magical_sparkle", "desc": "A twinkle of golden sparkles.",
		"swatch": [Color("ffffff"), Color("ffe58a"), Color("ffc93c")],
		"shape": "sparkle", "colors": [Color("fff6c8"), Color("ffd24a"), Color("ffa21f")], "additive": false,
		"amount": 26, "lifetime": 0.7, "size": 0.26, "velocity": 0.3, "gravity": -0.3},
	"trail_fire": {"name": "Fire Streak", "rarity": "rare", "collection": "lava_fire", "desc": "Your pieces leave flames behind.",
		"swatch": [Color("fff3a8"), Color("ff7a1a"), Color("e8341c")],
		"shape": "flame", "colors": [Color("ffe14d"), Color("ff8a1f"), Color("e8341c")], "additive": false,
		"amount": 30, "lifetime": 0.6, "size": 0.38, "velocity": 0.25, "gravity": 1.2},
	"trail_smoke": {"name": "Smoke", "rarity": "common", "collection": "ninja_clan", "desc": "A puffy cartoon smoke trail.",
		"swatch": [Color("f4f1ff"), Color("c9c2dd"), Color("8f88a6")],
		"shape": "puff", "colors": [Color("ffffff", 0.9), Color("d9d4e8", 0.7), Color("a49dba", 0.4)], "additive": false,
		"amount": 20, "lifetime": 0.9, "size": 0.42, "velocity": 0.15, "gravity": 0.3, "spin": 60.0},
	"trail_stardust": {"name": "Stardust", "rarity": "epic", "collection": "space_opera", "desc": "Cosmic stars and blue dust.",
		"swatch": [Color("1b1440"), Color("6f8bff"), Color("c9b8ff")],
		"shape": "star", "colors": [Color("e9e2ff"), Color("a58bff"), Color("4f6bff")], "additive": false,
		"amount": 28, "lifetime": 0.9, "size": 0.22, "velocity": 0.4, "gravity": -0.2, "spin": 180.0},
	"trail_petals": {"name": "Petal Drift", "rarity": "rare", "collection": "sakura_blossom", "desc": "Cherry-blossom petals scatter behind.",
		"swatch": [Color("ffe3ee"), Color("ff9ec7"), Color("ff6f9f")],
		"shape": "petal", "colors": [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")], "additive": false,
		"amount": 22, "lifetime": 1.0, "size": 0.22, "velocity": 0.4, "gravity": -0.6, "spin": 220.0},
	"trail_bubbles": {"name": "Bubbles", "rarity": "common", "collection": "ocean_water", "desc": "A stream of soapy bubbles.",
		"swatch": [Color("e6faff"), Color("9ee6ff"), Color("ff9ec7")],
		"shape": "bubble", "colors": [Color("ffffff"), Color("c8f2ff"), Color("ffc2e0")], "additive": false,
		"amount": 18, "lifetime": 1.0, "size": 0.26, "velocity": 0.25, "gravity": 0.5},
	"trail_lightning": {"name": "Lightning Dash", "rarity": "epic", "collection": "sky_weather", "desc": "Electric bolts crackle in your wake.",
		"swatch": [Color("fffbd1"), Color("6fd3ff"), Color("3a5bff")],
		"shape": "bolt", "colors": [Color("e8fbff"), Color("6fd3ff"), Color("3a5bff")], "additive": false,
		"amount": 16, "lifetime": 0.3, "size": 0.46, "velocity": 0.1, "gravity": 0.0, "flicker": true},
	"trail_rainbow": {"name": "Rainbow Trail", "rarity": "legendary", "collection": "cute_candy", "desc": "A rainbow ribbon of glowing dots.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("6f8bff")],
		"shape": "dot", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")], "additive": false,
		"amount": 36, "lifetime": 0.8, "size": 0.26, "velocity": 0.05, "gravity": 0.0, "rainbow": true},
	"trail_hearts": {"name": "Love Trail", "rarity": "rare", "collection": "cute_candy", "desc": "Hearts pop out behind every step.",
		"swatch": [Color("ffd1e1"), Color("ff6f9f"), Color("ff3b6e")],
		"shape": "heart", "colors": [Color("ffc2d8"), Color("ff6f9f"), Color("ff3b6e")], "additive": false,
		"amount": 16, "lifetime": 0.9, "size": 0.22, "velocity": 0.35, "gravity": 0.6},
	"trail_pixels": {"name": "8-Bit Dash", "rarity": "rare", "collection": "arcade_8bit", "desc": "Retro pixels pop behind your pieces.",
		"swatch": [Color("ff4d6d"), Color("4dffb0"), Color("6f8bff"), Color("ffd23f")],
		"shape": "square", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")], "additive": false,
		"amount": 24, "lifetime": 0.6, "size": 0.14, "velocity": 0.4, "gravity": -1.5, "pixels": true},
	"trail_bat_swarm": {"name": "Bat Swarm", "rarity": "rare", "season": "halloween", "desc": "A flutter of little bats follows every move.",
		"swatch": [Color("2b1740"), Color("8b5cf6"), Color("ff7a12")],
		"shape": "bat", "colors": [Color("4a2a6e"), Color("2b1740"), Color("1d1030")], "additive": false,
		"amount": 18, "lifetime": 0.9, "size": 0.3, "velocity": 0.6, "gravity": -0.8},
	"trail_candy_cane": {"name": "Candy Canes", "rarity": "rare", "season": "christmas", "desc": "Striped candy canes tumble out behind your pieces.",
		"swatch": [Color("e63946"), Color("ffffff"), Color("2f8f4e")],
		"shape": "candy_cane", "colors": [Color("ff5a64"), Color("e63946"), Color("b81f2e")], "additive": false,
		"amount": 16, "lifetime": 0.8, "size": 0.3, "velocity": 0.35, "gravity": 0.6, "spin": 240.0},
	"trail_sparklers": {"name": "Sparklers", "rarity": "rare", "season": "new_year", "desc": "A crackle of New Year sparklers follows every move.",
		"swatch": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")],
		"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "additive": false,
		"amount": 30, "lifetime": 0.5, "size": 0.22, "velocity": 0.6, "gravity": -1.0, "flicker": true},
	"trail_gold_coins": {"name": "Gold Coins", "rarity": "rare", "season": "lunar_new_year", "desc": "Lucky coins spill out behind your pieces.",
		"swatch": [Color("fff1b0"), Color("ffcf3f"), Color("d62828")],
		"shape": "coin", "colors": [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], "additive": false,
		"amount": 16, "lifetime": 0.8, "size": 0.26, "velocity": 0.35, "gravity": -1.5, "spin": 300.0},
	"trail_rose_petals": {"name": "Rose Petals", "rarity": "rare", "season": "valentines", "desc": "Red rose petals drift down where you've been.",
		"swatch": [Color("ffc9da"), Color("ff7aa0"), Color("d6204a")],
		"shape": "petal", "colors": [Color("ffc9da"), Color("ff7aa0"), Color("d6204a")], "additive": false,
		"amount": 20, "lifetime": 0.9, "size": 0.24, "velocity": 0.3, "gravity": -0.4, "spin": 240.0},
	"trail_autumn_leaves": {"name": "Falling Leaves", "rarity": "common", "season": "thanksgiving", "desc": "Red and gold leaves swirl behind every move.",
		"swatch": [Color("ffc93c"), Color("ff8a1f"), Color("c8341c")],
		"shape": "leaf", "colors": [Color("ffc93c"), Color("ff8a1f"), Color("c8341c")], "additive": false,
		"amount": 16, "lifetime": 1.0, "size": 0.28, "velocity": 0.3, "gravity": -0.5, "spin": 200.0},
	"trail_hibiscus": {"name": "Hibiscus", "rarity": "common", "season": "summer", "desc": "Tropical flowers pop up in your wake.",
		"swatch": [Color("ff8ec0"), Color("ff4f7b"), Color("ffcf3f")],
		"shape": "flower", "colors": [Color("ff8ec0"), Color("ff4f7b"), Color("ffcf3f")], "additive": false,
		"amount": 14, "lifetime": 0.9, "size": 0.28, "velocity": 0.3, "gravity": -0.3, "spin": 120.0},
	"trail_gold_stars": {"name": "Golden Stars", "rarity": "rare", "season": "kalayaan", "desc": "Golden stars trail behind every move, bright as Independence Day.",
		"swatch": [Color("fff6c8"), Color("fcd116"), Color("0038a8")],
		"shape": "star", "colors": [Color("fff6c8"), Color("fcd116"), Color("ffb020")], "additive": false,
		"amount": 20, "lifetime": 0.8, "size": 0.24, "velocity": 0.35, "gravity": -0.2, "spin": 180.0},
	"trail_fiesta_confetti": {"name": "Fiesta Confetti", "rarity": "common", "season": "fiesta", "desc": "A burst of fiesta confetti with every step.",
		"swatch": [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff")],
		"shape": "square", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")], "additive": false,
		"amount": 26, "lifetime": 0.8, "size": 0.13, "velocity": 0.5, "gravity": -1.2, "spin": 360.0, "rainbow": true},
	"trail_koi": {"name": "Koi Swim", "rarity": "epic", "collection": "great_wave", "desc": "Little koi swim along behind every move.",
		"swatch": [Color("ffffff"), Color("ff8a3a"), Color("e8341c")],
		"shape": "koi", "colors": [Color("ffffff"), Color("ff8a3a"), Color("e8341c")], "additive": false,
		"amount": 10, "lifetime": 1.0, "size": 0.3, "velocity": 0.2, "gravity": -0.2, "spin": 40.0},
	"trail_sea_foam": {"name": "Sea Foam Wake", "rarity": "common", "collection": "treasure_seas", "desc": "A foamy wake like a ship at full sail.",
		"swatch": [Color("ffffff"), Color("dff4ff"), Color("9fd8ff")],
		"shape": "bubble", "colors": [Color("ffffff"), Color("dff4ff"), Color("9fd8ff")], "additive": false,
		"amount": 20, "lifetime": 0.8, "size": 0.2, "velocity": 0.2, "gravity": 0.4},
	"trail_maple": {"name": "Red Maple", "rarity": "rare", "collection": "samurai_ronin", "desc": "Red maple leaves swirl behind your pieces.",
		"swatch": [Color("ff6a3a"), Color("e8341c"), Color("a81f1a")],
		"shape": "leaf", "colors": [Color("ff6a3a"), Color("e8341c"), Color("a81f1a")], "additive": false,
		"amount": 14, "lifetime": 1.1, "size": 0.26, "velocity": 0.3, "gravity": -0.4, "spin": 200.0},
	"trail_smoke_bomb": {"name": "Smoke Bomb", "rarity": "rare", "collection": "ninja_clan", "desc": "Your pieces vanish in puffs of violet smoke.",
		"swatch": [Color("6a5a8a", 0.9), Color("4a4070", 0.7), Color("2a2350", 0.3)],
		"shape": "puff", "colors": [Color("6a5a8a", 0.9), Color("4a4070", 0.7), Color("2a2350", 0.3)], "additive": false,
		"amount": 22, "lifetime": 0.9, "size": 0.45, "velocity": 0.2, "gravity": 0.3, "spin": 80.0},
	"trail_data_stream": {"name": "Data Stream", "rarity": "rare", "collection": "cyber_neon", "desc": "Bits of glowing data trail behind you.",
		"swatch": [Color("aef9ff"), Color("2ef6ff"), Color("ff2bd6")],
		"shape": "square", "colors": [Color("aef9ff"), Color("2ef6ff"), Color("ff2bd6")], "additive": false,
		"amount": 26, "lifetime": 0.6, "size": 0.1, "velocity": 0.3, "gravity": -0.8, "flicker": true},
	"trail_thruster": {"name": "Thruster Burn", "rarity": "epic", "collection": "giant_robots", "desc": "Blue jet flames push every move.",
		"swatch": [Color("ffffff"), Color("aef9ff"), Color("3a8aff")],
		"shape": "flame", "colors": [Color("ffffff"), Color("aef9ff"), Color("3a8aff")], "additive": false,
		"amount": 28, "lifetime": 0.5, "size": 0.3, "velocity": 0.2, "gravity": 0.8},
	"trail_rubble": {"name": "Rubble Trail", "rarity": "common", "collection": "kaiju_attack", "desc": "Chunks of rubble kick up behind you.",
		"swatch": [Color("a8a8a8"), Color("7a7a7a"), Color("5a5a5a")],
		"shape": "square", "colors": [Color("a8a8a8"), Color("7a7a7a"), Color("5a5a5a")], "additive": false,
		"amount": 18, "lifetime": 0.8, "size": 0.12, "velocity": 0.6, "gravity": -2.5, "spin": 300.0},
	"trail_warp": {"name": "Warp Streaks", "rarity": "epic", "collection": "space_opera", "desc": "Starlight stretches into streaks at warp speed.",
		"swatch": [Color("ffffff"), Color("aef0ff"), Color("6a8aff")],
		"shape": "streak", "colors": [Color("ffffff"), Color("aef0ff"), Color("6a8aff")], "additive": false,
		"amount": 24, "lifetime": 0.5, "size": 0.4, "velocity": 0.0, "gravity": 0.0},
	"trail_neon_streak": {"name": "Neon Streak", "rarity": "rare", "collection": "synthwave", "desc": "Glowing sunset dots in your wake.",
		"swatch": [Color("ffb020"), Color("ff4fa8"), Color("8a2bd6")],
		"shape": "dot", "colors": [Color("ffb020"), Color("ff4fa8"), Color("8a2bd6")], "additive": false,
		"amount": 30, "lifetime": 0.7, "size": 0.2, "velocity": 0.05, "gravity": 0.0},
	"trail_dust_kick": {"name": "Dust Kick", "rarity": "common", "collection": "wild_west", "desc": "Boots kick up the desert dust.",
		"swatch": [Color("e8d0a0", 0.9), Color("d8b880", 0.7), Color("b8945a", 0.3)],
		"shape": "puff", "colors": [Color("e8d0a0", 0.9), Color("d8b880", 0.7), Color("b8945a", 0.3)], "additive": false,
		"amount": 16, "lifetime": 0.8, "size": 0.35, "velocity": 0.25, "gravity": 0.2, "spin": 60.0},
	"trail_cogs": {"name": "Spinning Cogs", "rarity": "rare", "collection": "steampunk", "desc": "Brass cogs tumble out behind you.",
		"swatch": [Color("ffe0a0"), Color("e8b850"), Color("a8742a")],
		"shape": "gear", "colors": [Color("ffe0a0"), Color("e8b850"), Color("a8742a")], "additive": false,
		"amount": 12, "lifetime": 0.9, "size": 0.2, "velocity": 0.3, "gravity": -0.5, "spin": 180.0},
	"trail_frost_runes": {"name": "Frost Runes", "rarity": "rare", "collection": "norse_vikings", "desc": "Glowing runes mark your path.",
		"swatch": [Color("ffffff"), Color("c8f2ff"), Color("7fc8ef")],
		"shape": "rune", "colors": [Color("ffffff"), Color("c8f2ff"), Color("7fc8ef")], "additive": false,
		"amount": 12, "lifetime": 1.0, "size": 0.2, "velocity": 0.2, "gravity": 0.3},
	"trail_golden_sand": {"name": "Golden Sand", "rarity": "common", "collection": "ancient_egypt", "desc": "A trickle of glittering desert sand.",
		"swatch": [Color("fff1b0"), Color("e8c078"), Color("c8944a")],
		"shape": "dot", "colors": [Color("fff1b0"), Color("e8c078"), Color("c8944a")], "additive": false,
		"amount": 30, "lifetime": 0.8, "size": 0.1, "velocity": 0.3, "gravity": -0.6},
	"trail_laurel": {"name": "Laurel Leaves", "rarity": "rare", "collection": "greek_gods", "desc": "Laurel leaves fall wherever you go.",
		"swatch": [Color("c8e88a"), Color("8ab84a"), Color("5a8a2a")],
		"shape": "leaf", "colors": [Color("c8e88a"), Color("8ab84a"), Color("5a8a2a")], "additive": false,
		"amount": 14, "lifetime": 1.0, "size": 0.22, "velocity": 0.3, "gravity": -0.3, "spin": 160.0},
	"trail_firefly": {"name": "Firefly Path", "rarity": "rare", "collection": "philippine_myths", "desc": "Fireflies follow your pieces.",
		"swatch": [Color("ffffff"), Color("e8ffa0"), Color("9be15d")],
		"shape": "dot", "colors": [Color("ffffff"), Color("e8ffa0"), Color("9be15d")], "additive": false,
		"amount": 16, "lifetime": 1.4, "size": 0.14, "velocity": 0.2, "gravity": 0.15, "flicker": true},
	"trail_speed_lines": {"name": "Speed Lines", "rarity": "common", "collection": "comic_hero", "desc": "WHOOSH! Comic speed lines.",
		"swatch": [Color("ffffff"), Color("ffe14d"), Color("ffffff")],
		"shape": "streak", "colors": [Color("ffffff"), Color("ffe14d"), Color("ffffff")], "additive": false,
		"amount": 22, "lifetime": 0.4, "size": 0.35, "velocity": 0.0, "gravity": 0.0},
	"trail_ooze": {"name": "Ooze Drip", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Drips of green ooze.",
		"swatch": [Color("d4ff3a"), Color("7ddc3a"), Color("3a8a1f")],
		"shape": "bubble", "colors": [Color("d4ff3a"), Color("7ddc3a"), Color("3a8a1f")], "additive": false,
		"amount": 18, "lifetime": 0.9, "size": 0.2, "velocity": 0.1, "gravity": -0.5},
	"trail_ribbon_stars": {"name": "Twinkle Path", "rarity": "rare", "collection": "magical_sparkle", "desc": "Pastel stars sparkle behind you.",
		"swatch": [Color("ffffff"), Color("ffc2e0"), Color("b84dff")],
		"shape": "star", "colors": [Color("ffffff"), Color("ffc2e0"), Color("b84dff")], "additive": false,
		"amount": 20, "lifetime": 0.9, "size": 0.2, "velocity": 0.3, "gravity": -0.2, "spin": 180.0},
	"trail_light_sticks": {"name": "Light Stick Wave", "rarity": "rare", "collection": "concert_stage", "desc": "Glowing light-stick streaks follow the beat.",
		"swatch": [Color("ff2bd6"), Color("b84dff"), Color("3ad6ff")],
		"shape": "streak", "colors": [Color("ff2bd6"), Color("b84dff"), Color("3ad6ff")], "additive": false,
		"amount": 20, "lifetime": 0.6, "size": 0.3, "velocity": 0.0, "gravity": 0.0},
	"trail_spray_paint": {"name": "Spray Paint", "rarity": "rare", "collection": "street_graffiti", "desc": "A rainbow spray of paint behind you.",
		"swatch": [Color("ffffff"), Color("ffffff"), Color("ffffff")],
		"shape": "dot", "colors": [Color("ffffff"), Color("ffffff"), Color("ffffff")], "additive": false,
		"amount": 30, "lifetime": 0.7, "size": 0.14, "velocity": 0.35, "gravity": -0.6, "rainbow": true},
	"trail_royal_sparkle": {"name": "Royal Sparkle", "rarity": "rare", "collection": "fantasy_kingdom", "desc": "Gold and royal blue sparkles.",
		"swatch": [Color("ffffff"), Color("ffcf3f"), Color("2f4fae")],
		"shape": "sparkle", "colors": [Color("ffffff"), Color("ffcf3f"), Color("2f4fae")], "additive": false,
		"amount": 22, "lifetime": 0.8, "size": 0.2, "velocity": 0.3, "gravity": -0.3},
	# --- Wave 2: stamps along the path (prints, tracks, ribbons, pop-ups) and new sprites ---------
	"trail_paw_prints": {"name": "Paw Prints", "rarity": "common", "collection": "cute_candy", "desc": "Little paw prints patter along behind your pieces.",
		"swatch": [Color("ffd1e1"), Color("a8744a"), Color("7a4a2a")],
		"stamp": {"sprite": "paw", "size": Vector2(0.2, 0.2), "stride": 0.2, "side": 0.08, "life": 1.5, "jitter": 6.0, "pop": 0.3,
			"colors": [Color("8a5a3a", 0.85)]}},
	"trail_boot_prints": {"name": "Boot Prints", "rarity": "common", "collection": "military_classic", "desc": "Left, right, left: boot prints march along your path.",
		"swatch": [Color("8a8a6a"), Color("5a5a44"), Color("3a3a2a")],
		"stamp": {"sprite": "boot", "size": Vector2(0.15, 0.3), "stride": 0.24, "side": 0.07, "life": 1.6, "jitter": 4.0,
			"colors": [Color("4a4a38", 0.8)]},
		"shape": "puff", "colors": [Color("e8dcc0", 0.7), Color("d8c8a0", 0.45), Color("b8a880", 0.0)], "amount": 6, "lifetime": 0.6,
		"size": 0.16, "velocity": 0.15, "gravity": 0.2},
	"trail_kaiju_tracks": {"name": "Kaiju Tracks", "rarity": "rare", "collection": "kaiju_attack", "desc": "Huge clawed footprints stomp into the board, kicking up rubble.",
		"swatch": [Color("a89878"), Color("5a4a3a"), Color("2a2a2a")],
		"stamp": {"sprite": "kaiju_print", "size": Vector2(0.36, 0.36), "stride": 0.42, "side": 0.11, "life": 1.9, "pop": 0.35,
			"colors": [Color("3a2a22", 0.85)]},
		"shape": "square", "colors": [Color("b8a888"), Color("8a7a5a"), Color("5a4a3a")], "amount": 12, "lifetime": 0.6, "size": 0.07,
		"velocity": 0.7, "gravity": -2.5, "spin": 300.0},
	"trail_jeepney_tracks": {"name": "Jeepney Tracks", "rarity": "rare", "collection": "pinoy_life", "desc": "Tyre tracks and a puff of exhaust, like a jeepney on its route. Para po!",
		"swatch": [Color("c8c8d0"), Color("3a3a44"), Color("e8344e")],
		"stamp": {"sprite": "tread", "size": Vector2(0.46, 0.24), "stride": 0.22, "life": 1.5, "colors": [Color("33333d", 0.75)]},
		"shape": "puff", "colors": [Color("c8c8d0", 0.8), Color("9a9aa6", 0.55), Color("7a7a86", 0.0)], "amount": 10, "lifetime": 0.9,
		"size": 0.2, "velocity": 0.2, "gravity": 0.45, "spin": 60.0},
	"trail_slime": {"name": "Slime Trail", "rarity": "rare", "collection": "zombie_outbreak", "desc": "A glistening trail of green slime. Eww.",
		"swatch": [Color("d4ff3a"), Color("8adc3a"), Color("3a8a1f")],
		"stamp": {"sprite": "slime", "size": Vector2(0.3, 0.17), "stride": 0.09, "life": 1.9, "wobble": 0.25, "colors": [Color("8adc3a", 0.9)]},
		"shape": "bubble", "colors": [Color("eaff9a"), Color("9cff3a"), Color("4fc41a")], "amount": 8, "lifetime": 0.8, "size": 0.1,
		"velocity": 0.15, "gravity": 0.3},
	"trail_ribbon": {"name": "Gymnast Ribbon", "rarity": "legendary", "collection": "magical_sparkle", "desc": "A rainbow satin ribbon swirls along behind every move.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("6f8bff")],
		"stamp": {"sprite": "satin", "mode": "upright", "follow": true, "height": 0.34, "size": Vector2(0.1, 0.17), "stride": 0.08, "life": 0.9,
			"wave": 0.07, "rainbow": true, "colors": [Color(1, 1, 1, 0.95)], "grow": Vector2(1.0, 0.5)}},
	"trail_comet": {"name": "Comet Tail", "rarity": "epic", "collection": "space_opera", "desc": "A glowing comet tail streams out behind your pieces.",
		"swatch": [Color("ffffff"), Color("aef0ff"), Color("3a6aff")],
		"stamp": {"sprite": "glowband", "mode": "upright", "follow": true, "height": 0.34, "size": Vector2(0.09, 0.34), "stride": 0.07, "life": 0.55,
			"additive": true, "colors": [Color("8ae6ff", 0.9)], "grow": Vector2(1.0, 0.2)},
		"shape": "star", "colors": [Color("ffffff"), Color("c8f2ff"), Color("6f8bff")], "additive": true, "amount": 12, "lifetime": 0.7,
		"size": 0.1, "velocity": 0.25, "gravity": 0.0, "spin": 200.0},
	"trail_light_paint": {"name": "Light Painting", "rarity": "epic", "collection": "synthwave", "desc": "Your path is drawn on the board in a line of neon light.",
		"swatch": [Color("ff4fa8"), Color("ffb020"), Color("3ad6ff")],
		"stamp": {"sprite": "glowline", "size": Vector2(0.16, 0.11), "stride": 0.07, "life": 1.7, "cycle": 24.0,
			"colors": [Color("ff3fa0"), Color("ffa21f"), Color("2ad0ff")]}},
	"trail_puddle_splash": {"name": "Puddle Splash", "rarity": "common", "collection": "ocean_water", "desc": "Splish, splash: every step ripples like a puddle.",
		"swatch": [Color("ffffff"), Color("9fd8ff"), Color("3a8ad6")],
		"stamp": {"sprite": "ring", "size": Vector2(0.5, 0.5), "stride": 0.32, "life": 1.0, "grow": Vector2(0.25, 1.25), "spin": true,
			"colors": [Color("3a9ae6", 0.9)]},
		"shape": "drop", "colors": [Color("dff4ff"), Color("9fd8ff"), Color("6fb8ef")], "amount": 10, "lifetime": 0.5, "size": 0.07,
		"velocity": 0.8, "gravity": -3.0, "upright": true},
	"trail_scorched": {"name": "Scorched Earth", "rarity": "rare", "collection": "lava_fire", "desc": "Every step leaves a smouldering scorch mark and a flurry of embers.",
		"swatch": [Color("2a1a14"), Color("ff8a1f"), Color("ffd23f")],
		"stamp": {"sprite": "scorch", "size": Vector2(0.34, 0.34), "stride": 0.24, "life": 2.0, "spin": true, "pop": 0.2, "colors": [Color.WHITE]},
		"shape": "dot", "colors": [Color("ffe14d"), Color("ff8a1f"), Color("e8341c")], "additive": true, "amount": 14, "lifetime": 0.8,
		"size": 0.06, "velocity": 0.3, "gravity": 0.7},
	"trail_flower_path": {"name": "Flower Path", "rarity": "rare", "collection": "nature_garden", "desc": "Flowers sprout up wherever your pieces walk.",
		"swatch": [Color("ff8ec0"), Color("ffd23f"), Color("3fa04a")],
		"stamp": {"sprite": "blossom", "mode": "standing", "size": Vector2(0.24, 0.24), "stride": 0.2, "side": 0.13, "life": 1.7, "pop": 0.35,
			"colors": [Color.WHITE]}},
	"trail_sampaguita": {"name": "Sampaguita Path", "rarity": "rare", "collection": "pinoy_life", "desc": "Sweet white sampaguita blooms open along your path.",
		"swatch": [Color("ffffff"), Color("e6efa0"), Color("7fbf5a")],
		"stamp": {"sprite": "sampaguita", "size": Vector2(0.17, 0.17), "stride": 0.14, "side": 0.1, "life": 1.8, "pop": 0.3, "spin": true,
			"colors": [Color.WHITE]},
		"shape": "petal_white", "colors": [Color("ffffff"), Color("ffffff"), Color("f2f6e0")], "amount": 6, "lifetime": 1.0, "size": 0.07,
		"velocity": 0.3, "gravity": -0.4, "spin": 200.0},
	"trail_banderitas": {"name": "Banderitas", "rarity": "rare", "season": "fiesta", "desc": "A string of fiesta banderitas flutters along behind every move.",
		"swatch": [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff")],
		"stamp": {"sprite": "pennant", "mode": "upright", "follow": true, "height": 0.42, "size": Vector2(0.19, 0.19), "stride": 0.18, "life": 1.3,
			"wave": 0.025, "pop": 0.2, "colors": [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff"), Color("ff8a1f")]}},
	"trail_battle_plan": {"name": "Battle Plan", "rarity": "rare", "collection": "military_classic", "desc": "Your move is marked on the board like a general's battle plan, arrow and all.",
		"swatch": [Color("ffffff"), Color("2a3a7a"), Color("e8344e")],
		"stamp": {"sprite": "chalk_dash", "size": Vector2(0.1, 0.18), "stride": 0.22, "life": 1.9, "jitter": 3.0, "end": "chalk_arrow",
			"end_size": 0.34, "colors": [Color("23306a", 0.92)]}},
	"trail_ink_stroke": {"name": "Ink Stroke", "rarity": "epic", "collection": "samurai_ronin", "desc": "One bold stroke of the brush follows every move, flecked with ink.",
		"swatch": [Color("1d1736"), Color("4a4566"), Color("f4ecd8")],
		"stamp": {"sprite": "ink_stroke", "size": Vector2(0.2, 0.12), "stride": 0.07, "life": 1.8, "wobble": 0.3, "colors": [Color.WHITE]},
		"shape": "dot", "colors": [Color("1d1736"), Color("1d1736"), Color("2a2350")], "amount": 8, "lifetime": 0.5, "size": 0.05,
		"velocity": 0.6, "gravity": -2.5},
	"trail_horseshoes": {"name": "Horseshoe Prints", "rarity": "common", "collection": "wild_west", "desc": "Clip-clop: horseshoe prints and a little dust.",
		"swatch": [Color("e8d0a0"), Color("8a6a4a"), Color("5a4a3a")],
		"stamp": {"sprite": "horseshoe", "size": Vector2(0.17, 0.19), "stride": 0.18, "side": 0.07, "life": 1.5, "colors": [Color("5a4430", 0.85)]},
		"shape": "puff", "colors": [Color("e8d0a0", 0.8), Color("d8b880", 0.5), Color("b8945a", 0.0)], "amount": 6, "lifetime": 0.7,
		"size": 0.18, "velocity": 0.2, "gravity": 0.2, "spin": 60.0},
	"trail_afterimage": {"name": "Afterimage", "rarity": "epic", "collection": "cyber_neon", "desc": "Glowing copies of your piece flicker along behind it.",
		"swatch": [Color("2ef6ff"), Color("ff2bd6"), Color("1a0f33")],
		"stamp": {"ghost": true, "stride": 0.42, "life": 0.5, "additive": false, "colors": [Color("2ef6ff", 0.5), Color("ff2bd6", 0.5)]}},
	"trail_card_shuffle": {"name": "Card Shuffle", "rarity": "rare", "collection": "royal_gold", "desc": "Playing cards flutter out of every move.",
		"swatch": [Color("ffffff"), Color("e8344e"), Color("1d1736")],
		"shape": "card", "colors": [Color.WHITE, Color.WHITE, Color.WHITE], "amount": 10, "lifetime": 0.9, "size": 0.17, "velocity": 0.6,
		"gravity": -1.2, "spin": 420.0},
	"trail_haunted": {"name": "Haunted Path", "rarity": "common", "collection": "spooky", "desc": "Little ghosts rise from your footsteps. Boo!",
		"swatch": [Color("ffffff"), Color("d8d4f0"), Color("5a3a9a")],
		"shape": "ghost", "colors": [Color("ffffff", 0.95), Color("eeeaff", 0.8), Color("c9c2f0")], "amount": 7, "lifetime": 1.2, "size": 0.27,
		"velocity": 0.2, "gravity": 0.55, "upright": true},
	"trail_feathers": {"name": "Feather Fall", "rarity": "rare", "collection": "magical_sparkle", "desc": "Soft white feathers drift down where you've been.",
		"swatch": [Color("ffffff"), Color("f2eefa"), Color("c9c2dd")],
		"shape": "feather", "colors": [Color.WHITE, Color.WHITE, Color("f2eefa")], "amount": 10, "lifetime": 1.5, "size": 0.21, "velocity": 0.4,
		"gravity": -0.35, "spin": 140.0},
	"trail_sky_lanterns": {"name": "Sky Lanterns", "rarity": "rare", "season": "lunar_new_year", "desc": "Glowing red lanterns float up from every move.",
		"swatch": [Color("e8283c"), Color("ffcf3f"), Color("7a0f0f")],
		"shape": "lantern", "colors": [Color.WHITE, Color.WHITE, Color.WHITE], "amount": 6, "lifetime": 1.8, "size": 0.21, "velocity": 0.12,
		"gravity": 0.45, "upright": true},
	"trail_star_steps": {"name": "Star Steps", "rarity": "rare", "collection": "concert_stage", "desc": "A gold star lands on every step, like a walk of stars.",
		"swatch": [Color("ffe680"), Color("ffcf3f"), Color("ef9f0f")],
		"stamp": {"sprite": "star_stamp", "size": Vector2(0.19, 0.19), "stride": 0.2, "side": 0.08, "life": 1.5, "pop": 0.4, "colors": [Color.WHITE]},
		"shape": "sparkle", "colors": [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], "additive": true, "amount": 10, "lifetime": 0.6,
		"size": 0.12, "velocity": 0.3, "gravity": 0.2},
	"trail_fresh_snow": {"name": "Fresh Snow", "rarity": "common", "collection": "ice_snow", "desc": "Your pieces plough a path through fresh snow.",
		"swatch": [Color("ffffff"), Color("dff4ff"), Color("9fc8ef")],
		"stamp": {"sprite": "slime", "size": Vector2(0.34, 0.17), "stride": 0.09, "life": 1.8, "wobble": 0.2, "colors": [Color("f4fbff", 0.95)]},
		"shape": "puff", "colors": [Color("ffffff", 0.9), Color("f4fbff", 0.7), Color("dff4ff", 0.0)], "amount": 12, "lifetime": 0.6, "size": 0.14,
		"velocity": 0.7, "gravity": -1.6},
}


## Starts a trail on `parent` (a moving piece's rig) for `duration` seconds.
static func emit(parent: Node3D, style: String, duration: float) -> void:
	if style == NONE or not STYLES.has(style) or not parent.is_inside_tree():
		return
	var s: Dictionary = STYLES[style]
	if s.has("stamp"):
		TrailStamper.start(parent, s["stamp"], duration, style)
	if not s.has("shape"):
		return
	var lifetime: float = s.get("lifetime", 0.7)
	var p := FxSprites.particles(s["shape"], s.get("additive", false), s.get("amount", 20), lifetime, s.get("size", 0.15))
	p.local_coords = false
	p.position.y = 0.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = s.get("velocity", 0.3)
	p.gravity = Vector3(0.0, s.get("gravity", 0.0), 0.0)
	p.damping_min = 0.5
	p.damping_max = 1.5
	if s.get("upright", false):
		p.angle_min = -12.0
		p.angle_max = 12.0
	else:
		FxTextures.random_angle(p, s["shape"])
	var spin: float = s.get("spin", 0.0)
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(0.6, 0.85), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient(s["colors"])
	if s.get("rainbow", false):
		p.color_initial_ramp = FxTextures.rainbow()
	if s.get("pixels", false):
		var palette := Gradient.new()
		palette.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		palette.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
		palette.colors = PackedColorArray([Color("ff4d6d"), Color("4dffb0"), Color("6f8bff"), Color("ffd23f")])
		p.color_initial_ramp = palette
		p.angle_min = 0.0
		p.angle_max = 0.0
	if s.get("flicker", false):
		p.randomness = 1.0
	p.emitting = true
	parent.add_child(p)
	var tree := parent.get_tree()
	# Bind the instance id, not the node: the piece (and its trail) may be freed first.
	var id := p.get_instance_id()
	tree.create_timer(maxf(duration, 0.1)).timeout.connect(_stop.bind(id))
	tree.create_timer(maxf(duration, 0.1) + lifetime + 0.2).timeout.connect(_free.bind(id))


static func _stop(id: int) -> void:
	var p := instance_from_id(id) as CPUParticles3D
	if p != null:
		p.emitting = false


static func _free(id: int) -> void:
	var p := instance_from_id(id) as CPUParticles3D
	if p != null:
		p.queue_free()
