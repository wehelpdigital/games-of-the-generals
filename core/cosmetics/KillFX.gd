class_name KillFX
extends Node3D
## Kill effects: what plays where a piece is eliminated, in the style of the side that won the
## clash. "classic" is the comic burst (ClashFX). Every effect is built from FxTextures sprites,
## simple meshes, CPUParticles3D and tweens (WebGL 2 safe), and frees itself when done.

const LIFETIME := 1.6
const WORD_FONT := "res://assets/fonts/LilitaOne-Regular.ttf"

const STYLES := {
	"classic": {"name": "Comic Burst", "rarity": "common", "collection": "classics", "desc": "The classic POW! burst.",
		"swatch": [Color("ffe066"), Color("ffffff"), Color("1d1736")]},
	"kill_fire_explosion": {"name": "Fire Explosion", "rarity": "rare", "collection": "lava_fire", "desc": "A fireball and a puff of smoke.",
		"swatch": [Color("fff3a8"), Color("ff7a1a"), Color("e8341c"), Color("4a3a3a")]},
	"kill_ice_shatter": {"name": "Ice Shatter", "rarity": "rare", "collection": "ice_snow", "desc": "The loser freezes and shatters into shards.",
		"swatch": [Color("ffffff"), Color("9ee6ff"), Color("3aa7e6")]},
	"kill_pixel_burst": {"name": "8-Bit Burst", "rarity": "common", "collection": "arcade_8bit", "desc": "Retro pixels explode everywhere.",
		"swatch": [Color("ff4d6d"), Color("4dffb0"), Color("6f8bff"), Color("ffd23f")]},
	"kill_confetti": {"name": "Party Confetti", "rarity": "common", "collection": "toys_fun", "desc": "Celebrate with a confetti cannon.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("b05cff")]},
	"kill_lightning_strike": {"name": "Lightning Strike", "rarity": "epic", "collection": "greek_gods", "desc": "A bolt from the sky.",
		"swatch": [Color("fffbd1"), Color("6fd3ff"), Color("3a5bff")]},
	"kill_black_hole": {"name": "Black Hole", "rarity": "legendary", "collection": "space_opera", "desc": "Sucked into a swirling void.",
		"swatch": [Color("0d0a18"), Color("6a3cff"), Color("ff5cd6")]},
	"kill_sakura_burst": {"name": "Sakura Storm", "rarity": "epic", "collection": "sakura_blossom", "desc": "A whirl of cherry-blossom petals.",
		"swatch": [Color("ffe3ee"), Color("ff9ec7"), Color("ff6f9f")]},
	"kill_ghost": {"name": "Spooky Ghost", "rarity": "rare", "collection": "spooky", "desc": "The fallen piece floats away as a ghost.",
		"swatch": [Color("ffffff"), Color("b8c6ff"), Color("6a5acd")]},
	"kill_toxic_splat": {"name": "Toxic Splat", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Splash of bubbling green goo.",
		"swatch": [Color("d4ff3a"), Color("7ddc3a"), Color("3a8a1f")]},
	"kill_star_shower": {"name": "Star Shower", "rarity": "epic", "collection": "magical_sparkle", "desc": "A fountain of golden stars.",
		"swatch": [Color("fff1b0"), Color("ffc93c"), Color("ff9f1c")]},
	# Action kills: your winning chip does the deed (see ACTIONS).
	"kill_bazooka": {"name": "Bazooka Blast", "rarity": "epic", "collection": "giant_robots", "desc": "Your chip pulls out a bazooka. One rocket, one less enemy.",
		"swatch": [Color("4f6a3a"), Color("e8341c"), Color("ffb020")]},
	"kill_wizard_fireball": {"name": "Wizard's Fireball", "rarity": "epic", "collection": "fantasy_kingdom", "desc": "A wizard hat pops on and a fireball arcs over.",
		"swatch": [Color("6a3cff"), Color("ffd23f"), Color("ff7a1a")]},
	"kill_earth_shaman": {"name": "Earth Shaman", "rarity": "legendary", "collection": "nature_garden", "desc": "The ground rumbles, cracks open and swallows the loser whole.",
		"swatch": [Color("8a5a2a"), Color("27c98f"), Color("ffd23f")]},
	"kill_airstrike": {"name": "Airstrike", "rarity": "legendary", "collection": "military_classic", "desc": "A toy jet swoops in and drops a whistling bomb.",
		"swatch": [Color("9aa6b8"), Color("2a2d40"), Color("ffb020")]},
	"kill_ninja_slash": {"name": "Ninja Slash", "rarity": "epic", "collection": "ninja_clan", "desc": "A blur, a flash of steel, and the loser falls in two.",
		"swatch": [Color("1d1736"), Color("e8341c"), Color("e8f6ff")]},
	"kill_storm_caller": {"name": "Storm Caller", "rarity": "epic", "collection": "norse_vikings", "desc": "A dark cloud gathers over the loser. Then: lightning.",
		"swatch": [Color("3a3f5a"), Color("6fd3ff"), Color("fffbd1")]},
	"kill_orbital_laser": {"name": "Orbital Laser", "rarity": "legendary", "collection": "space_opera", "desc": "A target locks on, and a beam from orbit leaves a crater.",
		"swatch": [Color("ff3d5a"), Color("9cf6ff"), Color("ffffff")]},
	"kill_anvil_drop": {"name": "Anvil Drop", "rarity": "rare", "collection": "comic_hero", "desc": "Look up! A cartoon anvil flattens the loser.",
		"swatch": [Color("4a4f5e"), Color("8a8f9e"), Color("ffd24a")]},
	"kill_pocket_wormhole": {"name": "Pocket Wormhole", "rarity": "legendary", "collection": "space_opera", "desc": "Your chip tosses a tiny wormhole that swallows the loser.",
		"swatch": [Color("0d0a18"), Color("8a5cff"), Color("ff5cd6")]},
	"kill_freeze_ray": {"name": "Freeze Ray", "rarity": "rare", "collection": "ice_snow", "desc": "Zap! The loser freezes solid, then shatters.",
		"swatch": [Color("27c9b8"), Color("9cf6ff"), Color("ffffff")]},
	"kill_catapult": {"name": "Catapult", "rarity": "rare", "collection": "fantasy_kingdom", "desc": "A pocket catapult lobs a boulder right on target.",
		"swatch": [Color("8a5a2a"), Color("8a8f9e"), Color("d8c8a8")]},
	"kill_pirate_cannon": {"name": "Pirate Cannon", "rarity": "rare", "collection": "treasure_seas", "desc": "Fire in the hole! A cannonball and a puff of smoke.",
		"swatch": [Color("2a2d40"), Color("8a5a2a"), Color("ff7a1a")]},
	"kill_tornado": {"name": "Twister", "rarity": "epic", "collection": "sky_weather", "desc": "A little tornado whisks the loser off into the sky.",
		"swatch": [Color("c9d2de"), Color("9aa6b8"), Color("d8c4a0")]},
	"kill_ufo_abduction": {"name": "UFO Abduction", "rarity": "legendary", "collection": "space_opera", "desc": "A saucer swoops down and beams the loser up.",
		"swatch": [Color("c9d2de"), Color("4dffb0"), Color("6a3cff")]},
	"kill_kraken": {"name": "Kraken Grab", "rarity": "legendary", "collection": "treasure_seas", "desc": "Churning water opens under the loser, and kraken tentacles drag it down.",
		"swatch": [Color("8a3cb8"), Color("3d8bff"), Color("e0b0ff")]},
	"kill_boxing_glove": {"name": "Spring Punch", "rarity": "rare", "collection": "comic_hero", "desc": "A spring-loaded glove knocks the loser clean off the table.",
		"swatch": [Color("e8341c"), Color("ffffff"), Color("c9d2de")]},
	"kill_dragon_breath": {"name": "Dragon Breath", "rarity": "legendary", "collection": "fantasy_kingdom", "desc": "A little dragon pops up and breathes a stream of fire.",
		"swatch": [Color("27c98f"), Color("ffa21f"), Color("ff3d1f")]},
	"kill_bubble_trap": {"name": "Bubble Trap", "rarity": "rare", "collection": "magical_sparkle", "desc": "The loser is trapped in a bubble and floats away. Pop!",
		"swatch": [Color("bfefff"), Color("ffb3ec"), Color("ffffff")]},
	"kill_meteor_call": {"name": "Meteor Call", "rarity": "epic", "collection": "space_opera", "desc": "Your chip calls down a meteor from the sky.",
		"swatch": [Color("ff8a1f"), Color("fff36b"), Color("4a3a3a")]},
	# Holiday action kills.
	"kill_ghost_pop": {"name": "BOO!", "rarity": "epic", "season": "halloween", "desc": "A cheeky ghost swoops out and spooks the loser right off the board.",
		"swatch": [Color("ffffff"), Color("b8c6ff"), Color("8b5cf6")]},
	"kill_gift_box": {"name": "Surprise Present", "rarity": "epic", "season": "christmas", "desc": "A present drops on the loser. Pop goes the lid: ribbons and confetti!",
		"swatch": [Color("d62f3a"), Color("ffcf3f"), Color("2f8f4e")]},
	"kill_firecracker": {"name": "Firecracker String", "rarity": "rare", "season": "new_year", "desc": "Your chip tosses a string of firecrackers. Pop-pop-pop-BANG!",
		"swatch": [Color("e8282e"), Color("ffcf3f"), Color("e6e6e6")]},
	"kill_cupid_arrow": {"name": "Cupid's Arrow", "rarity": "rare", "season": "valentines", "desc": "One arrow, and the loser floats away lovestruck.",
		"swatch": [Color("ffcf3f"), Color("ff2f5f"), Color("ffe3ec")]},
	"kill_lion_dance": {"name": "Lion Dance", "rarity": "legendary", "season": "lunar_new_year", "desc": "A lion-dance head bounds over, chomps twice and sends the loser flying in a shower of coins.",
		"swatch": [Color("e8282e"), Color("ffcf3f"), Color("27c98f")]},
	"kill_wave_crash": {"name": "Wave Crash", "rarity": "legendary", "collection": "great_wave", "desc": "A towering woodblock wave curls in and crashes down on the loser.",
		"swatch": [Color("2a4a8a"), Color("f4ead2"), Color("3f6aae")]},
	"kill_katana_draw": {"name": "Katana Draw", "rarity": "epic", "collection": "samurai_ronin", "desc": "One swift draw, one clean cut, and a flurry of red maple leaves.",
		"swatch": [Color("eef4ff"), Color("c8303a"), Color("ffcf3f")]},
	"kill_shuriken": {"name": "Shuriken Volley", "rarity": "rare", "collection": "ninja_clan", "desc": "Three throwing stars whistle out of the shadows.",
		"swatch": [Color("c9d2de"), Color("2a2350"), Color("8b5cf6")]},
	"kill_glitch_out": {"name": "Glitch Out", "rarity": "epic", "collection": "cyber_neon", "desc": "Scanlines, flicker, then the loser breaks into glowing pixels.",
		"swatch": [Color("2ef6ff"), Color("ff2bd6"), Color("141a33")]},
	"kill_rocket_punch": {"name": "Jet Fist", "rarity": "legendary", "collection": "giant_robots", "desc": "A metal fist blasts off on jet flames. Direct hit!",
		"swatch": [Color("e8eef8"), Color("2f6bd8"), Color("3a8aff")]},
	"kill_giant_stomp": {"name": "Giant Stomp", "rarity": "legendary", "collection": "kaiju_attack", "desc": "A huge clawed foot comes down from the sky. STOMP.",
		"swatch": [Color("5a8a3a"), Color("f4ead2"), Color("7a7a7a")]},
	"kill_plasma_blade": {"name": "Plasma Blade", "rarity": "epic", "collection": "space_opera", "desc": "A curved crystal sabre in magenta and gold chops down once, bright as a star.",
		"swatch": [Color("ff4fc8"), Color("ffc23d"), Color("5a2a7a")]},
	"kill_laser_disc": {"name": "Laser Disc", "rarity": "rare", "collection": "synthwave", "desc": "A chrome disc with a pink neon rim spins across the board.",
		"swatch": [Color("e8ecf5"), Color("ff4fa8"), Color("3ad6ff")]},
	"kill_game_over": {"name": "Game Over", "rarity": "epic", "collection": "arcade_8bit", "desc": "The loser bursts into pixels under a big GAME OVER.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0")]},
	"kill_quick_draw": {"name": "Quick Draw", "rarity": "epic", "collection": "wild_west", "desc": "High noon: a revolver, a BANG! and a puff of smoke.",
		"swatch": [Color("8a94a6"), Color("8a5a2a"), Color("ffcf3f")]},
	"kill_steam_cannon": {"name": "Steam Cannon", "rarity": "epic", "collection": "steampunk", "desc": "A brass cannon hisses and fires a ball wrapped in steam.",
		"swatch": [Color("c8743a"), Color("e8b850"), Color("f2ece2")]},
	"kill_thunder_hammer": {"name": "Thunder Hammer", "rarity": "legendary", "collection": "norse_vikings", "desc": "A flared, rune-carved war hammer on a long haft swings and calls lightning down.",
		"swatch": [Color("8a909a"), Color("7fd6ff"), Color("8a5a2a")]},
	"kill_mummy_wrap": {"name": "Mummy Wrap", "rarity": "epic", "collection": "ancient_egypt", "desc": "Bandages spiral up and whisk the loser away in a puff of sand.",
		"swatch": [Color("f4ead2"), Color("e8c078"), Color("ffcf3f")]},
	"kill_balete_roots": {"name": "Balete Roots", "rarity": "legendary", "collection": "philippine_myths", "desc": "The ground cracks and old balete roots pull the loser under.",
		"swatch": [Color("6b5a3a"), Color("5a8a3a"), Color("e8ffa0")]},
	"kill_ka_boom": {"name": "KA-BOOM!", "rarity": "rare", "collection": "comic_hero", "desc": "A full-page comic explosion with the words to match.",
		"swatch": [Color("fff36b"), Color("ff5a3a"), Color("1d1736")]},
	"kill_grave_grab": {"name": "Grave Grab", "rarity": "epic", "collection": "zombie_outbreak", "desc": "Green hands burst from the ground and drag the loser down.",
		"swatch": [Color("7aa83a"), Color("6a4a3a"), Color("d4ff3a")]},
	"kill_wand_twinkle": {"name": "Wand Twinkle", "rarity": "rare", "collection": "magical_sparkle", "desc": "A wave of the wand, a twinkling star, and poof: hearts everywhere.",
		"swatch": [Color("ff8ec0"), Color("ffffff"), Color("b84dff")]},
	"kill_mic_drop": {"name": "Mic Drop", "rarity": "epic", "collection": "concert_stage", "desc": "The mic drops from the rafters. Confetti. The crowd goes wild.",
		"swatch": [Color("c9d2de"), Color("1d1736"), Color("ff2bd6")]},
	"kill_skate_ollie": {"name": "Skate Ollie", "rarity": "rare", "collection": "street_graffiti", "desc": "A flying skateboard and a splash of spray paint.",
		"swatch": [Color("ff6a1a"), Color("3ad6ff"), Color("4dffb0")]},
	# Anime Power: generic power moves with looks of our own (the Battle Clips set has the same).
	"kill_overdrive_beam": {"name": "Overdrive Beam", "rarity": "legendary", "collection": "anime_power", "desc": "Your chip charges up, then fires a beam that blasts the loser away.",
		"swatch": [Color("fff3b0"), Color("ff9f1c"), Color("e63946")]},
	"kill_solar_orb": {"name": "Solar Orb", "rarity": "legendary", "collection": "anime_power", "desc": "A blazing orb swells over your chip, then slams down on the loser.",
		"swatch": [Color("fff3b0"), Color("ff7a12"), Color("e8401c")]},
	"kill_energy_disc": {"name": "Energy Disc", "rarity": "epic", "collection": "anime_power", "desc": "A spinning saw of energy that slices clean through.",
		"swatch": [Color("ffffff"), Color("ff4f8b"), Color("ffd1e3")]},
	"kill_rapid_barrage": {"name": "Rapid Barrage", "rarity": "epic", "collection": "anime_power", "desc": "A blur of energy blasts, a hundred in a heartbeat. The last one counts.",
		"swatch": [Color("ffffff"), Color("ffcf3f"), Color("e63946")]},
	# Content wave 3: more action kills, one new prop and way of winning each.
	"kill_tsinelas": {"name": "Tsinelas Throw", "rarity": "common", "collection": "pinoy_life", "desc": "A flying rubber slipper that never misses. PAK!",
		"swatch": [Color("2f6bd8"), Color("ffffff"), Color("e8344e")]},
	"kill_jeepney_rush": {"name": "Jeepney Rush", "rarity": "legendary", "collection": "pinoy_life", "desc": "Beep beep! A jeepney swerves round your chip and bumps the loser right off the board. Para!",
		"swatch": [Color("dde1e8"), Color("e8344e"), Color("2f6bd8"), Color("ffd23f")]},
	"kill_tinikling": {"name": "Tinikling Clap", "rarity": "rare", "season": "fiesta", "desc": "Two bamboo poles tap twice on the beat, then clap shut on the loser.",
		"swatch": [Color("8fbf4a"), Color("5f8a2a"), Color("ff3d7f")]},
	"kill_bowling": {"name": "Bowling Strike", "rarity": "rare", "collection": "classics", "desc": "Pins pop up behind the loser and your chip bowls a perfect strike.",
		"swatch": [Color("3a2fb8"), Color("f6f4ee"), Color("e8344e")]},
	"kill_snap_trap": {"name": "Snap Trap", "rarity": "epic", "collection": "nature_garden", "desc": "A giant snapping plant bursts out of the floor and gulps the loser down.",
		"swatch": [Color("4caf50"), Color("ff6f9f"), Color("ffffff")]},
	"kill_scarab_swarm": {"name": "Scarab Swarm", "rarity": "rare", "collection": "ancient_egypt", "desc": "Gold-and-jade scarabs scuttle over, swirl round the loser and carry it off.",
		"swatch": [Color("1f8a7a"), Color("e8b850"), Color("f0d098")]},
	"kill_volcano_pop": {"name": "Volcano Pop", "rarity": "epic", "collection": "lava_fire", "desc": "A little volcano pushes up under the loser, rumbles, and erupts.",
		"swatch": [Color("8a5a3a"), Color("ff7a1a"), Color("ffd23f")]},
	"kill_snowball_roll": {"name": "Snowball Roll", "rarity": "common", "collection": "ice_snow", "desc": "A snowball rolls from your chip, growing all the way, and lands with a POOF.",
		"swatch": [Color("f4fbff"), Color("dceeff"), Color("9ccfff")]},
	"kill_laser_grid": {"name": "Laser Grid", "rarity": "epic", "collection": "cyber_neon", "desc": "A security drone boxes the loser in with red laser beams, then one bright beam slices through.",
		"swatch": [Color("2a2d40"), Color("2ef6ff"), Color("ff2bd6")]},
	"kill_tesla_coil": {"name": "Tesla Coil", "rarity": "rare", "collection": "steampunk", "desc": "A brass coil crackles to life and arcs lightning into the loser.",
		"swatch": [Color("c8743a"), Color("e8b850"), Color("9cf6ff")]},
	"kill_dynamite": {"name": "Dynamite Fuse", "rarity": "epic", "collection": "wild_west", "desc": "Plunger down: the fuse fizzes across the floor to a bundle of dynamite. KABOOM!",
		"swatch": [Color("d62f3a"), Color("a8743a"), Color("ffd23f")]},
	"kill_stone_gaze": {"name": "Stone Gaze", "rarity": "epic", "collection": "greek_gods", "desc": "A glint off a polished shield turns the loser to stone, and it crumbles.",
		"swatch": [Color("c8943a"), Color("a39e94"), Color("eef4ff")]},
	"kill_bakunawa": {"name": "Bakunawa Rise", "rarity": "legendary", "collection": "philippine_myths", "desc": "The moon-eating sea serpent leaps out of the board and swallows the loser whole.",
		"swatch": [Color("3d6bb8"), Color("ffcf3f"), Color("8fd0ff")]},
	"kill_rainbow_beam": {"name": "Rainbow Beam", "rarity": "rare", "collection": "magical_sparkle", "desc": "A rainbow arches from your chip to the loser, and a star slides down it. Twinkle!",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("3d8bff"), Color("9b5cff")]},
	"kill_speaker_blast": {"name": "Speaker Blast", "rarity": "rare", "collection": "concert_stage", "desc": "A speaker stack thumps three times and the bass drop blows the loser away.",
		"swatch": [Color("2a2d40"), Color("ff4fa8"), Color("3ad6ff")]},
	"kill_gold_rush": {"name": "Gold Rush", "rarity": "legendary", "collection": "royal_gold", "desc": "Coins rain down and pile up until the loser is buried in treasure. Jackpot!",
		"swatch": [Color("ffcf3f"), Color("ffe680"), Color("e8344e")]},
	"kill_cotton_candy": {"name": "Cotton Candy Cloud", "rarity": "common", "collection": "cute_candy", "desc": "A fluffy pink-and-blue cloud swirls up and floats the loser away. Pop!",
		"swatch": [Color("ffb3d9"), Color("a8dcff"), Color("fff0f8")]},
	"kill_fan_gust": {"name": "Paper Fan Gust", "rarity": "common", "collection": "sakura_blossom", "desc": "One wave of a paper fan, and a gust of petals blows the loser away.",
		"swatch": [Color("ffd6e6"), Color("ff6f9f"), Color("c8743a")]},
	"kill_whirlpool": {"name": "Whirlpool", "rarity": "epic", "collection": "ocean_water", "desc": "The floor turns to swirling water and the loser goes round and down the drain.",
		"swatch": [Color("2a63d8"), Color("8fd0ff"), Color("ffffff")]},
	"kill_magnifier": {"name": "Sunny Magnifier", "rarity": "rare", "collection": "sky_weather", "desc": "A magnifying glass focuses the sunshine into one very hot spot. Sizzle!",
		"swatch": [Color("e8b850"), Color("bfefff"), Color("ff8a1f")]},
	"kill_coffin_snap": {"name": "Coffin Snap", "rarity": "epic", "collection": "spooky", "desc": "A coffin lid under the loser creaks, drops open, and slams shut.",
		"swatch": [Color("6a4a5e"), Color("120c1e"), Color("c9b8ff")]},
	"kill_jack_in_box": {"name": "Jack-in-the-Box", "rarity": "common", "collection": "toys_fun", "desc": "Crank, crank... BOING! A spring-loaded clown bonks the loser flat.",
		"swatch": [Color("e8344e"), Color("ffd23f"), Color("3d8bff")]},
	"kill_cork_gun": {"name": "Cork Pop Gun", "rarity": "common", "collection": "toys_fun", "desc": "A toy pop gun fires a cork on a string. POP!",
		"swatch": [Color("ffd23f"), Color("e8344e"), Color("c8a070")]},
	"kill_witch_hex": {"name": "Witch's Hex", "rarity": "epic", "season": "halloween", "desc": "A pointy hat, a green spell, and the loser is a frog. Ribbit!",
		"swatch": [Color("3a2a5a"), Color("7dff5a"), Color("ff7a12")]},
	"kill_lump_of_coal": {"name": "Lump of Coal", "rarity": "rare", "season": "christmas", "desc": "Somebody's on the naughty list: a lump of coal drops on the loser.",
		"swatch": [Color("2a2830"), Color("2f8f4e"), Color("e8344e")]},
	"kill_party_horn": {"name": "Party Horn", "rarity": "common", "season": "new_year", "desc": "A party horn unrolls at full blast and toots the loser away.",
		"swatch": [Color("ff3d7f"), Color("ffcf3f"), Color("3d8bff")]},
	"kill_heartbreaker": {"name": "Heartbreaker", "rarity": "epic", "season": "valentines", "desc": "A big red heart beats twice over the loser, then cracks in two.",
		"swatch": [Color("ff2f5f"), Color("ff8fb0"), Color("ffffff")]},
	"kill_water_blaster": {"name": "Water Blaster", "rarity": "common", "season": "summer", "desc": "A toy water blaster soaks the loser right off the board. Sploosh!",
		"swatch": [Color("27c98f"), Color("ff8a1f"), Color("6fd0ff")]},
	"kill_turkey_peck": {"name": "Turkey Peck", "rarity": "rare", "season": "thanksgiving", "desc": "A turkey struts over, gobbles, and pecks the loser right off its square.",
		"swatch": [Color("8a5a2a"), Color("c8341c"), Color("ffcf3f")]},
}

## Action kills: `impact` is when the loser goes down (seconds after the effect starts), `death`
## how it leaves the board (Piece3D.eliminate). Each stays under ACTION_LIFETIME.
const ACTIONS := {
	"kill_bazooka": {"impact": 0.45, "death": "burn"},
	"kill_wizard_fireball": {"impact": 0.55, "death": "burn"},
	"kill_earth_shaman": {"impact": 0.35, "death": "sink"},
	"kill_airstrike": {"impact": 0.75, "death": "burn"},
	"kill_ninja_slash": {"impact": 0.3, "death": "split"},
	"kill_storm_caller": {"impact": 0.55, "death": "burn"},
	"kill_orbital_laser": {"impact": 0.5, "death": "burn"},
	"kill_anvil_drop": {"impact": 0.45, "death": "squash"},
	"kill_pocket_wormhole": {"impact": 0.4, "death": "vanish"},
	"kill_freeze_ray": {"impact": 0.5, "death": "shatter"},
	"kill_catapult": {"impact": 0.6, "death": "squash"},
	"kill_pirate_cannon": {"impact": 0.4, "death": "burn"},
	"kill_tornado": {"impact": 0.4, "death": "lift"},
	"kill_ufo_abduction": {"impact": 0.45, "death": "lift"},
	"kill_kraken": {"impact": 0.47, "death": "sink"},
	"kill_boxing_glove": {"impact": 0.3, "death": "fly"},
	"kill_dragon_breath": {"impact": 0.5, "death": "burn"},
	"kill_bubble_trap": {"impact": 0.35, "death": "lift"},
	"kill_meteor_call": {"impact": 0.6, "death": "burn"},
	"kill_ghost_pop": {"impact": 0.45, "death": "vanish"},
	"kill_gift_box": {"impact": 0.4, "death": "shatter"},
	"kill_firecracker": {"impact": 0.55, "death": "burn"},
	"kill_cupid_arrow": {"impact": 0.35, "death": "lift"},
	"kill_lion_dance": {"impact": 0.5, "death": "fly"},
	"kill_wave_crash": {"impact": 0.55, "death": "sink"},
	"kill_katana_draw": {"impact": 0.32, "death": "split"},
	"kill_shuriken": {"impact": 0.45, "death": "fly"},
	"kill_glitch_out": {"impact": 0.3, "death": "vanish"},
	"kill_rocket_punch": {"impact": 0.45, "death": "fly"},
	"kill_giant_stomp": {"impact": 0.5, "death": "squash"},
	"kill_plasma_blade": {"impact": 0.32, "death": "split"},
	"kill_laser_disc": {"impact": 0.45, "death": "fly"},
	"kill_game_over": {"impact": 0.22, "death": "vanish"},
	"kill_quick_draw": {"impact": 0.4, "death": "fly"},
	"kill_steam_cannon": {"impact": 0.5, "death": "burn"},
	"kill_thunder_hammer": {"impact": 0.55, "death": "burn"},
	"kill_mummy_wrap": {"impact": 0.6, "death": "vanish"},
	"kill_balete_roots": {"impact": 0.55, "death": "sink"},
	"kill_ka_boom": {"impact": 0.25, "death": "burn"},
	"kill_grave_grab": {"impact": 0.5, "death": "sink"},
	"kill_wand_twinkle": {"impact": 0.45, "death": "vanish"},
	"kill_mic_drop": {"impact": 0.5, "death": "squash"},
	"kill_skate_ollie": {"impact": 0.4, "death": "fly"},
	"kill_overdrive_beam": {"impact": 0.55, "death": "fly"},
	"kill_solar_orb": {"impact": 0.7, "death": "burn"},
	"kill_energy_disc": {"impact": 0.5, "death": "split"},
	"kill_rapid_barrage": {"impact": 0.6, "death": "fly"},
	"kill_tsinelas": {"impact": 0.3, "death": "fly"},
	"kill_jeepney_rush": {"impact": 0.45, "death": "fly"},
	"kill_tinikling": {"impact": 0.5, "death": "squash"},
	"kill_bowling": {"impact": 0.4, "death": "fly"},
	"kill_snap_trap": {"impact": 0.55, "death": "sink"},
	"kill_scarab_swarm": {"impact": 0.6, "death": "vanish"},
	"kill_volcano_pop": {"impact": 0.38, "death": "burn"},
	"kill_snowball_roll": {"impact": 0.5, "death": "fly"},
	"kill_laser_grid": {"impact": 0.32, "death": "split"},
	"kill_tesla_coil": {"impact": 0.55, "death": "burn"},
	"kill_dynamite": {"impact": 0.5, "death": "burn"},
	"kill_stone_gaze": {"impact": 0.5, "death": "shatter"},
	"kill_bakunawa": {"impact": 0.55, "death": "sink"},
	"kill_rainbow_beam": {"impact": 0.45, "death": "vanish"},
	"kill_speaker_blast": {"impact": 0.5, "death": "fly"},
	"kill_gold_rush": {"impact": 0.5, "death": "sink"},
	"kill_cotton_candy": {"impact": 0.38, "death": "lift"},
	"kill_fan_gust": {"impact": 0.35, "death": "fly"},
	"kill_whirlpool": {"impact": 0.47, "death": "sink"},
	"kill_magnifier": {"impact": 0.55, "death": "burn"},
	"kill_coffin_snap": {"impact": 0.45, "death": "sink"},
	"kill_jack_in_box": {"impact": 0.55, "death": "squash"},
	"kill_cork_gun": {"impact": 0.45, "death": "fly"},
	"kill_witch_hex": {"impact": 0.45, "death": "vanish"},
	"kill_lump_of_coal": {"impact": 0.45, "death": "squash"},
	"kill_party_horn": {"impact": 0.32, "death": "fly"},
	"kill_heartbreaker": {"impact": 0.5, "death": "split"},
	"kill_water_blaster": {"impact": 0.3, "death": "fly"},
	"kill_turkey_peck": {"impact": 0.62, "death": "fly"},
}
const ACTION_LIFETIME := 1.8
const PROP_SCALE := 1.7  ## Action props are drawn bigger than life so they read from the play camera.
const LIFT := 1.5        ## ...and float higher above the winner.

var _strength := 1.0
var _src := Vector3.ZERO  ## Action kills: from the loser (this node) to the winner.


## Plays `style` at board-local `at` under `parent`. `color` tints the classic burst.
static func play(parent: Node3D, at: Vector3, style: String, color := Color(1.0, 0.7, 0.25), strength := 1.0) -> void:
	if style == "classic" or not STYLES.has(style):
		ClashFX.burst(parent, at, color, strength)
		return
	var fx := KillFX.new()
	parent.add_child(fx)
	fx.position = at
	fx._strength = strength
	match style:
		"kill_fire_explosion":
			fx._fire()
		"kill_ice_shatter":
			fx._ice()
		"kill_pixel_burst":
			fx._pixels()
		"kill_confetti":
			fx._confetti()
		"kill_lightning_strike":
			fx._lightning()
		"kill_black_hole":
			fx._black_hole()
		"kill_sakura_burst":
			fx._sakura()
		"kill_ghost":
			fx._ghost()
		"kill_toxic_splat":
			fx._toxic()
		"kill_star_shower":
			fx._stars()
	fx.get_tree().create_timer(LIFETIME).timeout.connect(fx.queue_free)


static func is_action(style: String) -> bool:
	return ACTIONS.has(style)


## How the loser leaves the board for `style` ("" = the usual pop).
static func death_of(style: String) -> String:
	return str(ACTIONS.get(style, {}).get("death", ""))


## Plays an action kill: the winner at `from` takes down the loser at `to` (board-local, both at
## piece height). Returns the seconds until impact, when the caller should eliminate the loser.
static func play_action(parent: Node3D, from: Vector3, to: Vector3, style: String, strength := 1.0) -> float:
	var fx := KillFX.new()
	parent.add_child(fx)
	fx.position = to
	fx._strength = strength
	fx._src = from - to
	fx._act(style)
	fx.get_tree().create_timer(ACTION_LIFETIME).timeout.connect(fx.queue_free)
	return float(ACTIONS[style]["impact"])


# --- Styles -----------------------------------------------------------------------------------

func _fire() -> void:
	var ball := _sphere(Color("ff5a1a"), 0.3)
	var t := create_tween().set_parallel(true)
	t.tween_property(ball, "scale", Vector3.ONE * 2.2 * _strength, 0.35).from(Vector3.ONE * 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(ball.material_override, "albedo_color:a", 0.0, 0.45).set_delay(0.08)
	var core := _sphere(Color("ffc23a"), 0.2)
	t.tween_property(core, "scale", Vector3.ONE * 1.6, 0.25).from(Vector3.ONE * 0.2)
	t.tween_property(core.material_override, "albedo_color:a", 0.0, 0.3).set_delay(0.05)
	_burst("flame", false, 26, 0.7, 0.34, [Color("ffe14d"), Color("ff8a1f"), Color("e8341c")], 2.5, 4.5, Vector3(0, 2.0, 0))
	# Smoke fades in, so it rises out of the fireball instead of sitting in front of it.
	var smoke := _burst("puff", false, 10, 1.3, 0.45, [Color("6a5a5a", 0.0), Color("6a5a5a", 0.8), Color("4a3a3a", 0.5), Color("2a2222", 0.0)], 0.6, 1.4, Vector3(0, 1.0, 0))
	smoke.position.y = 0.2
	_flash(Color("ff9a3a"), 2.5)
	_ground_ring(Color("ff6a1a"), 2.4)


func _ice() -> void:
	var block := _sphere(Color("bfefff"), 0.32, false)
	var t := create_tween()
	t.tween_property(block, "scale", Vector3.ONE * 1.2, 0.12).from(Vector3.ONE * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.08)
	t.tween_property(block, "scale", Vector3.ONE * 0.01, 0.06)
	var shards := _burst("shard", false, 24, 1.1, 0.24, [Color("ffffff"), Color("c8f2ff"), Color("6fc3ff")], 2.0, 4.5, Vector3(0, -9.0, 0), 0.18)
	shards.angular_velocity_min = -540.0
	shards.angular_velocity_max = 540.0
	_burst("snowflake", true, 10, 1.0, 0.16, [Color("ffffff"), Color("aee9ff"), Color("6fc3ff")], 0.8, 1.8, Vector3(0, -0.5, 0), 0.18)
	_flash(Color("aee9ff"), 1.5)
	_ground_ring(Color("5fc8ff"), 2.8)


func _pixels() -> void:
	var p := _burst("square", false, 40, 1.0, 0.16, [Color.WHITE, Color.WHITE, Color.WHITE], 2.5, 5.0, Vector3(0, -8.0, 0), 0.12)
	var palette := Gradient.new()
	palette.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	palette.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	palette.colors = PackedColorArray([Color("ff4d6d"), Color("4dffb0"), Color("6f8bff"), Color("ffd23f"), Color("ffffff")])
	p.color_initial_ramp = palette
	p.angle_min = 0.0
	p.angle_max = 0.0
	var big := _burst("square", false, 8, 0.6, 0.26, [Color("ffffff"), Color("ffd23f"), Color("ff4d6d")], 1.5, 2.5, Vector3.ZERO, 0.05)
	big.angle_min = 0.0
	big.angle_max = 0.0
	_flash(Color("ffffff"), 3.0)


func _confetti() -> void:
	var p := _burst("square", false, 46, 1.5, 0.14, [Color.WHITE, Color.WHITE, Color.WHITE], 2.5, 5.0, Vector3(0, -4.0, 0), 0.1)
	p.color_initial_ramp = FxTextures.rainbow()
	p.direction = Vector3.UP
	p.spread = 70.0
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(0.8, 1.0), Vector2(1.0, 0.0)])
	_burst("sparkle", true, 12, 0.7, 0.2, [Color("ffffff"), Color("fff1b0"), Color("ffc93c")], 1.0, 2.5, Vector3.ZERO, 0.1)
	_flash(Color("fff1b0"), 2.5)


func _lightning() -> void:
	# Two crossed billboard bolts from the sky down to the piece, flickering, then a spark shower.
	for i in 2:
		var bolt := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 5.0)
		bolt.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.albedo_texture = FxTextures.texture("bolt")
		m.albedo_color = Color("dff6ff") if i == 0 else Color("6fb8ff")
		m.render_priority = 3
		bolt.material_override = m
		bolt.position = Vector3(0.0, 2.4, 0.0)
		bolt.scale = Vector3(1.0 + i * 0.4, 1.0, 1.0)
		bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bolt)
		var t := create_tween()
		for k in 4:
			t.tween_property(m, "albedo_color:a", 0.15, 0.04)
			t.tween_property(m, "albedo_color:a", 1.0, 0.04)
		t.tween_property(m, "albedo_color:a", 0.0, 0.25)
	_burst("sparkle", true, 26, 0.6, 0.2, [Color("ffffff"), Color("aee9ff"), Color("4fa8ff")], 2.5, 5.0, Vector3(0, -6.0, 0), 0.1)
	_flash(Color("cfefff"), 3.0)
	_ground_ring(Color("4fa8ff"), 2.2)


func _black_hole() -> void:
	var hole := _sphere(Color("0d0a18"), 0.28, false)
	hole.material_override.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.56
	torus.rings = 40
	torus.ring_segments = 8
	ring.mesh = torus
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(1.6, 0.6, 2.2, 1.0)
	ring.material_override = rm
	ring.rotation.x = 0.35
	add_child(ring)
	var t := create_tween().set_parallel(true)
	t.tween_property(hole, "scale", Vector3.ONE * 1.6, 0.3).from(Vector3.ONE * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(ring, "scale", Vector3.ONE * 1.8, 0.3).from(Vector3.ONE * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(ring, "rotation:y", TAU * 2.0, 1.2)
	t.chain().tween_property(hole, "scale", Vector3.ONE * 0.01, 0.25).set_delay(0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(ring, "scale", Vector3.ONE * 0.01, 0.25).set_delay(0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(rm, "albedo_color:a", 0.0, 0.25).set_delay(0.6)
	# Debris spiralling inward.
	var suck := FxTextures.particles("star", true, 30, 0.8, 0.14)
	suck.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	suck.emission_sphere_radius = 1.4
	suck.initial_velocity_min = 0.0
	suck.initial_velocity_max = 0.0
	suck.radial_accel_min = -6.0
	suck.radial_accel_max = -4.0
	suck.tangential_accel_min = 3.0
	suck.tangential_accel_max = 5.0
	suck.gravity = Vector3.ZERO
	suck.color_ramp = FxTextures.gradient([Color("ffffff"), Color("ff5cd6"), Color("6a3cff")])
	suck.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(1.0, 0.1)])
	suck.lifetime = 0.8
	suck.one_shot = false
	suck.emitting = true
	add_child(suck)
	get_tree().create_timer(0.7).timeout.connect(_stop_emitting.bind(suck.get_instance_id()))
	_flash(Color("8a5cff"), 3.0)


func _sakura() -> void:
	var p := _burst("petal", false, 34, 1.5, 0.22, [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")], 1.5, 3.5, Vector3(0, -1.2, 0), 0.15)
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.damping_min = 1.5
	p.damping_max = 2.5
	p.tangential_accel_min = 2.0
	p.tangential_accel_max = 4.0
	_burst("sparkle", true, 10, 0.8, 0.16, [Color("ffffff"), Color("ffd6e6"), Color("ff9ec7")], 0.8, 1.6, Vector3.ZERO, 0.1)
	_flash(Color("ffb3d1"), 2.0)
	_ground_ring(Color("ff9ec7"), 2.2)


func _ghost() -> void:
	var ghost := MeshInstance3D.new()
	ghost.mesh = FxTextures.quad(0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = FxTextures.texture("ghost")
	m.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	m.render_priority = 3
	ghost.material_override = m
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)
	var t := create_tween().set_parallel(true)
	t.tween_property(m, "albedo_color:a", 0.92, 0.2)
	t.tween_property(ghost, "position:y", 1.5, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(m, "albedo_color:a", 0.0, 0.4).set_delay(1.0)
	var wobble := create_tween().set_loops(3)
	wobble.tween_property(ghost, "position:x", 0.18, 0.22).set_trans(Tween.TRANS_SINE)
	wobble.tween_property(ghost, "position:x", -0.18, 0.22).set_trans(Tween.TRANS_SINE)
	var wisps := _burst("dot", true, 16, 1.0, 0.14, [Color("e6ecff"), Color("b8c6ff"), Color("6a5acd")], 0.3, 0.9, Vector3(0, 0.8, 0), 0.25)
	wisps.explosiveness = 0.4
	_flash(Color("b8c6ff"), 1.5)


func _toxic() -> void:
	var splash := _burst("dot", false, 30, 0.9, 0.22, [Color("eaff9a"), Color("8be03a"), Color("3a8a1f")], 2.0, 3.8, Vector3(0, -9.0, 0), 0.12)
	splash.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(0.7, 0.8), Vector2(1.0, 0.2)])
	_burst("bubble", true, 12, 1.4, 0.2, [Color("eaff9a"), Color("9cff3a"), Color("4fc41a")], 0.3, 0.9, Vector3(0, 0.6, 0), 0.3)
	var puddle := _ground_ring(Color("7ddc3a"), 2.0, "puff", false)
	puddle.material_override.albedo_color = Color("6fc42e", 0.9)
	_flash(Color("b6ff3a"), 2.5)


func _stars() -> void:
	var p := _burst("star", false, 30, 1.3, 0.28, [Color("fff1b0"), Color("ffd24a"), Color("ff9f1c")], 2.5, 4.5, Vector3(0, -6.0, 0), 0.1)
	p.direction = Vector3.UP
	p.spread = 35.0
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	_burst("sparkle", true, 12, 0.6, 0.3, [Color("ffffff"), Color("fff1b0"), Color("ffc93c")], 0.5, 1.5, Vector3.ZERO, 0.05)
	_flash(Color("ffe066"), 3.5)
	_ground_ring(Color("ffc93c"), 2.4)


# --- Action kills ------------------------------------------------------------------------------
# Performed by the winning chip: a prop pops up on it (a bazooka, a wizard hat, a catapult...) and
# takes the loser down. The node sits on the loser; `_src` points from the loser to the winner.

func _act(style: String) -> void:
	match style:
		"kill_bazooka":
			_bazooka()
		"kill_wizard_fireball":
			_wizard_fireball()
		"kill_earth_shaman":
			_earth_shaman()
		"kill_airstrike":
			_airstrike()
		"kill_ninja_slash":
			_ninja_slash()
		"kill_storm_caller":
			_storm_caller()
		"kill_orbital_laser":
			_orbital_laser()
		"kill_anvil_drop":
			_anvil_drop()
		"kill_pocket_wormhole":
			_pocket_wormhole()
		"kill_freeze_ray":
			_freeze_ray()
		"kill_catapult":
			_catapult()
		"kill_pirate_cannon":
			_pirate_cannon()
		"kill_tornado":
			_tornado()
		"kill_ufo_abduction":
			_ufo_abduction()
		"kill_kraken":
			_kraken()
		"kill_boxing_glove":
			_boxing_glove()
		"kill_dragon_breath":
			_dragon_breath()
		"kill_bubble_trap":
			_bubble_trap()
		"kill_meteor_call":
			_meteor_call()
		"kill_ghost_pop":
			_ghost_pop()
		"kill_gift_box":
			_gift_box()
		"kill_firecracker":
			_firecracker()
		"kill_cupid_arrow":
			_cupid_arrow()
		"kill_lion_dance":
			_lion_dance()
		"kill_wave_crash":
			_wave_crash()
		"kill_katana_draw":
			_katana_draw()
		"kill_shuriken":
			_shuriken()
		"kill_glitch_out":
			_glitch_out()
		"kill_rocket_punch":
			_rocket_punch()
		"kill_giant_stomp":
			_giant_stomp()
		"kill_plasma_blade":
			_plasma_blade()
		"kill_laser_disc":
			_laser_disc()
		"kill_game_over":
			_game_over()
		"kill_quick_draw":
			_quick_draw()
		"kill_steam_cannon":
			_steam_cannon()
		"kill_thunder_hammer":
			_thunder_hammer()
		"kill_mummy_wrap":
			_mummy_wrap()
		"kill_balete_roots":
			_balete_roots()
		"kill_ka_boom":
			_ka_boom()
		"kill_grave_grab":
			_grave_grab()
		"kill_wand_twinkle":
			_wand_twinkle()
		"kill_mic_drop":
			_mic_drop()
		"kill_skate_ollie":
			_skate_ollie()
		"kill_overdrive_beam":
			_overdrive_beam()
		"kill_solar_orb":
			_solar_orb()
		"kill_energy_disc":
			_energy_disc()
		"kill_rapid_barrage":
			_rapid_barrage()
		"kill_tsinelas":
			_tsinelas()
		"kill_jeepney_rush":
			_jeepney_rush()
		"kill_tinikling":
			_tinikling()
		"kill_bowling":
			_bowling()
		"kill_snap_trap":
			_snap_trap()
		"kill_scarab_swarm":
			_scarab_swarm()
		"kill_volcano_pop":
			_volcano_pop()
		"kill_snowball_roll":
			_snowball_roll()
		"kill_laser_grid":
			_laser_grid()
		"kill_tesla_coil":
			_tesla_coil()
		"kill_dynamite":
			_dynamite()
		"kill_stone_gaze":
			_stone_gaze()
		"kill_bakunawa":
			_bakunawa()
		"kill_rainbow_beam":
			_rainbow_beam()
		"kill_speaker_blast":
			_speaker_blast()
		"kill_gold_rush":
			_gold_rush()
		"kill_cotton_candy":
			_cotton_candy()
		"kill_fan_gust":
			_fan_gust()
		"kill_whirlpool":
			_whirlpool()
		"kill_magnifier":
			_magnifier()
		"kill_coffin_snap":
			_coffin_snap()
		"kill_jack_in_box":
			_jack_in_box()
		"kill_cork_gun":
			_cork_gun()
		"kill_witch_hex":
			_witch_hex()
		"kill_lump_of_coal":
			_lump_of_coal()
		"kill_party_horn":
			_party_horn()
		"kill_heartbreaker":
			_heartbreaker()
		"kill_water_blaster":
			_water_blaster()
		"kill_turkey_peck":
			_turkey_peck()


func _bazooka() -> void:
	var muzzle := _src + Vector3(0.0, 0.63, 0.0)
	var gun := _prop_on_winner("bazooka", [
		PropKit.pt("4f6a3a", ShapeKit.cylinder(0.07, 0.07, 0.6, 14), Vector3(0.0, 0.0, -0.05), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("2f3f24", ShapeKit.torus(0.06, 0.09, 14, 5), Vector3(0.0, 0.0, -0.35), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("2f3f24", ShapeKit.box(Vector3(0.05, 0.14, 0.06), 0.015, 0.008), Vector3(0.0, -0.1, 0.05)),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.03, 0.06, 0.03), 0.01, 0.005), Vector3(0.0, 0.09, -0.1)),
	], 0.42, 0.95)
	_recoil(gun, 0.12)
	var rocket := PropKit.model("rocket", [
		PropKit.pt("e8341c", ShapeKit.cylinder(0.045, 0.045, 0.22, 12), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ffffff", ShapeKit.cone(0.045, 0.1, 12), Vector3(0.0, 0.0, -0.16), Vector3(-PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.14, 0.05, 0.01), 0.005, 0.003), Vector3(0.0, 0.0, 0.09)),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.01, 0.05, 0.14), 0.005, 0.003), Vector3(0.0, 0.0, 0.09), Vector3(0.0, 0.0, PI / 2.0)),
	])
	add_child(rocket)
	rocket.scale = Vector3.ONE * PROP_SCALE
	rocket.visible = false
	_after(0.12, func() -> void: rocket.visible = true)
	_trail_puffs(rocket, Color("d8d0c8"), 0.12)
	_fly(rocket, muzzle + _toward() * 0.5, Vector3.ZERO, 0.33, 0.15, 0.12)
	_after(0.45, func() -> void:
		rocket.queue_free()
		_fire())


func _wizard_fireball() -> void:
	_prop_on_winner("wizard_hat", [
		PropKit.pt("6a3cff", ShapeKit.cone(0.2, 0.42, 18), Vector3(0.0, 0.21, 0.0)),
		PropKit.pt("4a2ab8", ShapeKit.cylinder(0.3, 0.3, 0.03, 22), Vector3(0.0, 0.0, 0.0)),
		PropKit.pt("ffd23f|g0.6", ShapeKit.torus(0.15, 0.19, 18, 5), Vector3(0.0, 0.07, 0.0)),
		PropKit.pt("ffd23f|g0.8", ShapeKit.sphere(0.045), Vector3(0.0, 0.2, -0.13), Vector3.ZERO, 0.0),
	], 0.36, 1.0)
	var sparkles := _burst("sparkle", true, 14, 0.6, 0.18, [Color("ffffff"), Color("d6c2ff"), Color("8a5cff")], 0.5, 1.2, Vector3.ZERO, 0.25)
	sparkles.position = _src + Vector3(0.0, 0.75, 0.0)
	var ball := _glow_ball(Color("ff7a1a"), 0.22)
	ball.visible = false
	_after(0.18, func() -> void: ball.visible = true)
	_trail_flames(ball)
	_fly(ball, _src + Vector3(0.0, 0.82, 0.0), Vector3.ZERO, 0.37, 0.7, 0.18)
	_after(0.55, func() -> void:
		ball.queue_free()
		_fire()
		_burst("sparkle", true, 16, 0.7, 0.2, [Color("ffffff"), Color("d6c2ff"), Color("8a5cff")], 1.5, 3.0, Vector3(0, -2.0, 0), 0.15))


func _earth_shaman() -> void:
	_prop_on_winner("shaman_headdress", [
		PropKit.pt("8a5a2a", ShapeKit.torus(0.2, 0.25, 20, 5), Vector3.ZERO),
		PropKit.pt("e8341c", ShapeKit.cone(0.035, 0.24, 8), Vector3(0.0, 0.14, -0.2), Vector3(-0.3, 0.0, 0.0)),
		PropKit.pt("ffd23f", ShapeKit.cone(0.035, 0.24, 8), Vector3(0.14, 0.14, -0.15), Vector3(-0.25, 0.0, -0.3)),
		PropKit.pt("ffd23f", ShapeKit.cone(0.035, 0.24, 8), Vector3(-0.14, 0.14, -0.15), Vector3(-0.25, 0.0, 0.3)),
		PropKit.pt("27c98f", ShapeKit.cone(0.035, 0.22, 8), Vector3(0.22, 0.12, -0.02), Vector3(0.0, 0.0, -0.45)),
		PropKit.pt("27c98f", ShapeKit.cone(0.035, 0.22, 8), Vector3(-0.22, 0.12, -0.02), Vector3(0.0, 0.0, 0.45)),
	], 0.36, 1.1)
	# A rumble runs along the ground to the loser, then the earth cracks open under it.
	var ground := Vector3(0.0, -position.y + 0.04, 0.0)
	for i in 5:
		var k := (i + 1) / 6.0
		_after(0.05 + k * 0.28, _dust_puff.bind(_src.lerp(Vector3.ZERO, k) + ground, 0.5))
	var crack := _decal("crack", Color(0.18, 0.11, 0.06, 0.95), ground)
	crack.scale = Vector3(0.1, 1.0, 0.1)
	var t := create_tween()
	t.tween_interval(0.3)
	t.tween_property(crack, "scale", Vector3(1.9, 1.0, 1.9), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.7)
	t.tween_property(crack, "scale", Vector3(0.05, 1.0, 0.05), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_after(0.32, func() -> void:
		var rocks := _burst("square", false, 18, 0.8, 0.12, [Color("8a6a4a"), Color("6a4a2a"), Color("4a3a2a")], 1.5, 3.0, Vector3(0, -9.0, 0), 0.3)
		rocks.position = ground
		_dust_puff(ground, 1.2))


func _airstrike() -> void:
	var across := _toward().cross(Vector3.UP).normalized()
	if across == Vector3.ZERO:
		across = Vector3.RIGHT
	var jet := PropKit.model("toy_jet", [
		PropKit.pt("9aa6b8", ShapeKit.capsule(0.09, 0.6, 14), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("7f8aa0", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.12), Vector2(0.42, -0.12), Vector2(-0.42, -0.12)]), 0.025, 0.006), Vector3(0.0, 0.0, 0.02), Vector3(-PI / 2.0, 0.0, 0.0)),
		PropKit.pt("7f8aa0", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 0.16), Vector2(-0.12, 0.0)]), 0.02, 0.005), Vector3(0.0, 0.05, 0.25), Vector3(0.0, PI / 2.0, 0.0)),
		PropKit.pt("6fc3ff|g0.3", ShapeKit.sphere(0.06, 0.1, 12), Vector3(0.0, 0.07, -0.12)),
		PropKit.pt("e8341c", ShapeKit.sphere(0.03), Vector3(0.0, 0.0, -0.3), Vector3.ZERO, 0.0),
	])
	jet.scale = Vector3.ONE * 2.0
	add_child(jet)
	var a := -across * 7.0 + Vector3(0.0, 3.4, 0.0)
	var b := across * 7.0 + Vector3(0.0, 3.6, 0.0)
	jet.basis = Basis.looking_at(b - a, Vector3.UP).scaled(Vector3.ONE * 2.0)
	var t := create_tween()
	t.tween_method(_jet_step.bind(jet, a, b), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var bomb := PropKit.model("bomb", [
		PropKit.pt("2a2d40", ShapeKit.sphere(0.1, 0.24, 14), Vector3.ZERO),
		PropKit.pt("e8341c", ShapeKit.box(Vector3(0.16, 0.06, 0.01), 0.005, 0.003), Vector3(0.0, 0.13, 0.0)),
		PropKit.pt("e8341c", ShapeKit.box(Vector3(0.01, 0.06, 0.16), 0.005, 0.003), Vector3(0.0, 0.13, 0.0), Vector3(0.0, 0.0, PI / 2.0)),
	])
	add_child(bomb)
	bomb.scale = Vector3.ONE * PROP_SCALE
	bomb.visible = false
	var shadow := _decal("dot", Color(0.0, 0.0, 0.0, 0.35), Vector3(0.0, -position.y + 0.03, 0.0))
	shadow.scale = Vector3(0.1, 1.0, 0.1)
	create_tween().tween_property(shadow, "scale", Vector3(0.9, 1.0, 0.9), 0.75)
	_after(0.4, func() -> void:
		bomb.visible = true
		bomb.position = Vector3(0.0, 3.4, 0.0)
		var drop := create_tween()
		drop.tween_property(bomb, "position", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN))
	_after(0.75, func() -> void:
		bomb.queue_free()
		shadow.queue_free()
		_strength *= 1.3
		_fire()
		_ground_ring(Color("ffb020"), 3.2))


func _jet_step(k: float, jet: Node3D, a: Vector3, b: Vector3) -> void:
	jet.position = a.lerp(b, k) + Vector3(0.0, -1.0 * sin(k * PI), 0.0)


func _ninja_slash() -> void:
	_prop_on_winner("ninja_band", [
		PropKit.pt("e8341c", ShapeKit.torus(0.2, 0.25, 22, 5), Vector3.ZERO),
		PropKit.pt("e8341c", ShapeKit.box(Vector3(0.05, 0.2, 0.02), 0.01, 0.005), Vector3(0.05, -0.06, 0.24), Vector3(0.4, 0.0, 0.3)),
		PropKit.pt("e8341c", ShapeKit.box(Vector3(0.05, 0.2, 0.02), 0.01, 0.005), Vector3(-0.05, -0.08, 0.24), Vector3(0.5, 0.0, -0.2)),
	], 0.22, 0.6)
	# A white dash line from the winner through the loser, then a crossing slash.
	var dash := _streak(_src + Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.1, 0.0) - _src * 0.3, 0.16, Color(1.0, 1.0, 1.0, 0.95))
	dash.visible = false
	_after(0.12, func() -> void: dash.visible = true)
	var across := _toward().cross(Vector3.UP).normalized()
	var slash := _streak(-across * 0.55 + Vector3(0.0, 0.45, 0.0), across * 0.55 + Vector3(0.0, -0.2, 0.0), 0.1, Color("e8f6ff"), 0.5)
	slash.visible = false
	_after(0.28, func() -> void:
		slash.visible = true
		_burst("sparkle", true, 12, 0.4, 0.2, [Color("ffffff"), Color("e8f6ff"), Color("9ccfff")], 2.0, 3.5, Vector3.ZERO, 0.05)
		_flash(Color("e8f6ff"), 2.0))


func _storm_caller() -> void:
	var cloud := FxTextures.particles("puff", false, 14, 1.4, 0.9)
	cloud.local_coords = true
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = 0.5
	cloud.position = Vector3(0.0, 2.3, 0.0)
	cloud.gravity = Vector3.ZERO
	cloud.initial_velocity_max = 0.15
	cloud.angle_min = -180.0
	cloud.angle_max = 180.0
	cloud.color_ramp = FxTextures.gradient([Color("4a4f6a", 0.0), Color("3a3f5a", 0.9), Color("2a2d40", 0.8), Color("2a2d40", 0.0)], false)
	cloud.emitting = true
	add_child(cloud)
	_after(0.9, func() -> void: cloud.emitting = false)
	_after(0.55, _lightning)


func _orbital_laser() -> void:
	var reticle := _decal("glow_ring", Color("ff3d5a"), Vector3(0.0, -position.y + 0.05, 0.0))
	reticle.scale = Vector3(2.4, 1.0, 2.4)
	var t := create_tween()
	t.tween_property(reticle, "scale", Vector3(0.7, 1.0, 0.7), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(reticle, "rotation:y", PI, 0.45)
	t.tween_callback(reticle.queue_free)
	_after(0.5, func() -> void:
		var beam := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.75, 9.0)
		beam.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.albedo_texture = FxTextures.texture("beam")
		m.albedo_color = Color(0.6, 1.4, 1.8, 1.0)
		m.render_priority = 3
		beam.material_override = m
		beam.position = Vector3(0.0, 4.0, 0.0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		var bt := create_tween()
		bt.tween_property(beam, "scale:x", 1.3, 0.08)
		bt.tween_property(beam, "scale:x", 0.0, 0.35).set_delay(0.15)
		_burst("sparkle", true, 22, 0.5, 0.22, [Color("ffffff"), Color("9cf6ff"), Color("3ad6ff")], 2.0, 4.0, Vector3(0, -5.0, 0), 0.1)
		var scorch := _decal("crack", Color(0.1, 0.08, 0.12, 0.85), Vector3(0.0, -position.y + 0.04, 0.0))
		scorch.scale = Vector3(1.4, 1.0, 1.4)
		_flash(Color("9cf6ff"), 3.0))


func _anvil_drop() -> void:
	var anvil := PropKit.model("anvil", [
		PropKit.pt("4a4f5e", ShapeKit.box(Vector3(0.34, 0.12, 0.24), 0.02, 0.01), Vector3(0.0, -0.12, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("4a4f5e", ShapeKit.box(Vector3(0.16, 0.12, 0.14), 0.02, 0.01), Vector3(0.0, 0.0, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("5a6070", ShapeKit.box(Vector3(0.5, 0.1, 0.22), 0.02, 0.01), Vector3(0.0, 0.1, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("5a6070", ShapeKit.cone(0.06, 0.22, 10), Vector3(0.34, 0.1, 0.0), Vector3(0.0, 0.0, -PI / 2.0)),
	])
	anvil.scale = Vector3.ONE * 2.0
	add_child(anvil)
	anvil.position = Vector3(0.0, 4.0, 0.0)
	var shadow := _decal("dot", Color(0.0, 0.0, 0.0, 0.4), Vector3(0.0, -position.y + 0.03, 0.0))
	shadow.scale = Vector3(0.1, 1.0, 0.1)
	create_tween().tween_property(shadow, "scale", Vector3(0.9, 1.0, 0.9), 0.45)
	var t := create_tween()
	t.tween_property(anvil, "position", Vector3(0.0, 0.05, 0.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_dust_puff(Vector3(0.0, -position.y + 0.05, 0.0), 1.4)
		_burst("star", false, 8, 0.9, 0.16, [Color("fff1b0"), Color("ffd24a"), Color("ff9f1c")], 0.8, 1.4, Vector3(0, -1.0, 0), 0.2))
	t.tween_property(anvil, "position:y", 0.25, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(anvil, "position:y", 0.05, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(0.35)
	t.tween_property(anvil, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(shadow, "scale", Vector3(0.01, 1.0, 0.01), 0.2)


func _pocket_wormhole() -> void:
	var orb := _glow_ball(Color("8a5cff"), 0.16)
	orb.visible = false
	_after(0.08, func() -> void: orb.visible = true)
	_fly(orb, _src + Vector3(0.0, 0.75, 0.0), Vector3.ZERO, 0.3, 0.6, 0.08)
	_after(0.38, func() -> void:
		orb.queue_free()
		_black_hole())


func _freeze_ray() -> void:
	_prop_on_winner("ray_gun", [
		PropKit.pt("27c9b8", ShapeKit.capsule(0.07, 0.24, 12), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("9aa6b8", ShapeKit.cylinder(0.03, 0.03, 0.2, 10), Vector3(0.0, 0.0, -0.2), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("9cf6ff|g0.6", ShapeKit.torus(0.05, 0.09, 14, 5), Vector3(0.0, 0.0, -0.3), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("1d1736", ShapeKit.box(Vector3(0.04, 0.12, 0.05), 0.01, 0.005), Vector3(0.0, -0.1, 0.05)),
	], 0.42, 1.0)
	var ray := _streak(_src + Vector3(0.0, 0.63, 0.0) + _toward() * 0.6, Vector3.ZERO, 0.14, Color(0.6, 1.0, 1.4, 0.9), 0.45)
	ray.visible = false
	_after(0.15, func() -> void: ray.visible = true)
	_after(0.45, func() -> void: ray.queue_free())
	var block := PropKit.model("ice_block", [PropKit.pt("bfefff|a0.55", ShapeKit.box(Vector3(0.62, 0.62, 0.62), 0.08, 0.02), Vector3.ZERO, Vector3.ZERO, 0.0)])
	add_child(block)
	block.scale = Vector3.ONE * 0.05
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_property(block, "scale", Vector3.ONE * 1.1, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.05)
	t.tween_callback(func() -> void:
		block.queue_free()
		_ice())


func _catapult() -> void:
	var base := _prop_on_winner("catapult", [
		PropKit.pt("8a5a2a", ShapeKit.box(Vector3(0.36, 0.06, 0.22), 0.02, 0.01), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("5a3a24", ShapeKit.cylinder(0.05, 0.05, 0.03, 12), Vector3(0.15, -0.03, 0.12), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("5a3a24", ShapeKit.cylinder(0.05, 0.05, 0.03, 12), Vector3(-0.15, -0.03, 0.12), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("8a5a2a", ShapeKit.box(Vector3(0.04, 0.16, 0.04), 0.01, 0.005), Vector3(0.0, 0.1, 0.06)),
	], 0.3, 1.1)
	var arm := PropKit.model("catapult_arm", [
		PropKit.pt("a8783a", ShapeKit.box(Vector3(0.04, 0.4, 0.03), 0.01, 0.005), Vector3(0.0, 0.2, 0.0)),
		PropKit.pt("5a3a24", ShapeKit.cylinder(0.07, 0.05, 0.05, 12), Vector3(0.0, 0.4, 0.0)),
	])
	arm.position = Vector3(0.0, 0.16, 0.06)
	arm.rotation.x = 1.2
	base.add_child(arm)
	var t := create_tween()
	t.tween_interval(0.08)
	t.tween_property(arm, "rotation:x", -0.5, 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var boulder := PropKit.model("boulder", [
		PropKit.pt("8a8f9e", ShapeKit.sphere(0.12, 0.22, 8), Vector3.ZERO),
		PropKit.pt("6a6f7e", ShapeKit.sphere(0.06, 0.1, 6), Vector3(0.07, 0.04, -0.05)),
	])
	add_child(boulder)
	boulder.scale = Vector3.ONE * PROP_SCALE
	boulder.visible = false
	_after(0.15, func() -> void: boulder.visible = true)
	_fly(boulder, _src + Vector3(0.0, 0.95, 0.0), Vector3(0.0, 0.05, 0.0), 0.45, 1.6, 0.15, true)
	_after(0.6, func() -> void:
		boulder.queue_free()
		_dust_puff(Vector3(0.0, -position.y + 0.05, 0.0), 1.4)
		var chips := _burst("square", false, 16, 0.8, 0.1, [Color("a8adbb"), Color("8a8f9e"), Color("6a6f7e")], 1.5, 3.0, Vector3(0, -9.0, 0), 0.2)
		chips.position.y = -0.2)


func _pirate_cannon() -> void:
	var cannon := _prop_on_winner("pirate_cannon", [
		PropKit.pt("2a2d40", ShapeKit.cylinder(0.09, 0.06, 0.42, 14), Vector3(0.0, 0.06, -0.05), Vector3(PI / 2.0 + 0.15, 0.0, 0.0)),
		PropKit.pt("1d1736", ShapeKit.torus(0.05, 0.08, 14, 5), Vector3(0.0, 0.09, -0.26), Vector3(PI / 2.0 + 0.15, 0.0, 0.0)),
		PropKit.pt("8a5a2a", ShapeKit.box(Vector3(0.18, 0.08, 0.3), 0.02, 0.01), Vector3(0.0, -0.04, 0.02), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("5a3a24", ShapeKit.cylinder(0.07, 0.07, 0.03, 12), Vector3(0.1, -0.06, 0.08), Vector3(0.0, 0.0, PI / 2.0)),
		PropKit.pt("5a3a24", ShapeKit.cylinder(0.07, 0.07, 0.03, 12), Vector3(-0.1, -0.06, 0.08), Vector3(0.0, 0.0, PI / 2.0)),
	], 0.36, 1.0)
	_recoil(cannon, 0.1)
	_after(0.1, func() -> void:
		var puff := _burst("puff", false, 10, 0.8, 0.35, [Color("f2f2f2", 0.0), Color("e6e6e6", 0.9), Color("c8c8c8", 0.0)], 0.4, 1.0, Vector3(0, 0.6, 0), 0.08)
		puff.position = _src + Vector3(0.0, 0.63, 0.0) + _toward() * 0.6)
	var ball := PropKit.model("cannonball", [PropKit.pt("2a2d40", ShapeKit.sphere(0.08, 0.16, 12), Vector3.ZERO)])
	add_child(ball)
	ball.scale = Vector3.ONE * PROP_SCALE
	ball.visible = false
	_after(0.1, func() -> void: ball.visible = true)
	_fly(ball, _src + Vector3(0.0, 0.68, 0.0) + _toward() * 0.6, Vector3.ZERO, 0.3, 0.35, 0.1)
	_after(0.4, func() -> void:
		ball.queue_free()
		_fire())


func _tornado() -> void:
	var twister := Node3D.new()
	add_child(twister)
	for i in 5:
		var ring := PropKit.model("twister_ring", [PropKit.pt("c9d2de|a0.6", ShapeKit.torus(0.12, 0.2, 18, 5), Vector3.ZERO, Vector3.ZERO, 0.0)])
		ring.position = Vector3(0.0, -0.4 + i * 0.28, 0.0)
		ring.scale = Vector3.ONE * (0.8 + i * 0.45)
		twister.add_child(ring)
	twister.position = _src
	twister.scale = Vector3.ONE * 0.3
	var dust := _burst("puff", false, 12, 1.2, 0.4, [Color("e0d0b0", 0.0), Color("d8c4a0", 0.7), Color("c8b080", 0.0)], 0.3, 0.8, Vector3(0, 0.4, 0), 0.4)
	dust.one_shot = false
	dust.position.y = -0.35
	var t := create_tween().set_parallel(true)
	t.tween_property(twister, "scale", Vector3.ONE * 1.5, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(twister, "position", Vector3.ZERO, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(twister, "rotation:y", TAU * 5.0, 1.4)
	t.chain().tween_property(twister, "position:y", 2.5, 0.7).set_delay(0.3)
	t.parallel().tween_property(twister, "scale", Vector3.ONE * 0.01, 0.4).set_delay(0.6)
	_after(0.8, func() -> void: dust.emitting = false)


func _ufo_abduction() -> void:
	var saucer := PropKit.model("kill_ufo", [
		PropKit.pt("c9d2de", ShapeKit.sphere(0.5, 0.18, 28), Vector3.ZERO),
		PropKit.pt("9aa6b8", ShapeKit.torus(0.42, 0.55, 28, 6), Vector3(0.0, -0.01, 0.0)),
		PropKit.pt("9cf6ff|a0.7", ShapeKit.sphere(0.2, 0.26, 20), Vector3(0.0, 0.09, 0.0)),
		PropKit.pt("4dffb0|g2.0", ShapeKit.sphere(0.04), Vector3(0.38, -0.02, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ff5cd6|g2.0", ShapeKit.sphere(0.04), Vector3(-0.38, -0.02, 0.0), Vector3.ZERO, 0.0),
	])
	add_child(saucer)
	saucer.position = Vector3(-2.5, 4.0, 0.0)
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.15
	cone.bottom_radius = 0.6
	cone.height = 2.4
	cone.radial_segments = 20
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = cone
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.3, 1.0, 0.7, 0.0)
	beam.material_override = m
	beam.position = Vector3(0.0, -1.3, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	saucer.add_child(beam)
	create_tween().tween_property(saucer, "rotation:y", TAU * 2.0, 1.5)
	var t := create_tween()
	t.tween_property(saucer, "position", Vector3(0.0, 2.3, 0.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "albedo_color:a", 0.35, 0.12)
	t.tween_interval(0.75)
	t.tween_property(m, "albedo_color:a", 0.0, 0.1)
	t.tween_property(saucer, "position", Vector3(3.0, 4.5, 0.0), 0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)


func _kraken() -> void:
	# 0.00 churning water opens on the loser's square · 0.10 three tentacles rise out of it
	# 0.30 they curl around the chip · 0.45 impact: dragged under with a splash · 1.25 the water closes.
	var ground := Vector3(0.0, -position.y + 0.035, 0.0)
	var water := _water_disc()
	water.position = ground
	water.scale = Vector3(0.05, 1.0, 0.05)
	var wt := create_tween()
	wt.tween_property(water, "scale", Vector3(1.15, 1.0, 1.15), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	wt.tween_interval(1.0)
	wt.tween_property(water, "scale", Vector3(0.01, 1.0, 0.01), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	var foam := _decal("ring", Color(0.92, 0.97, 1.0, 0.9), ground + Vector3(0.0, 0.004, 0.0))
	foam.scale = Vector3(0.4, 1.0, 0.4)
	var ft := create_tween().set_parallel(true)
	ft.tween_property(foam, "scale", Vector3(1.5, 1.0, 1.5), 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ft.tween_property(foam.material_override, "albedo_color:a", 0.0, 0.4).set_delay(0.2)

	var group := Node3D.new()
	group.position = ground
	add_child(group)
	var arms: Array[Array] = []
	for k in 3:
		var base := Node3D.new()
		var angle := k * TAU / 3.0 + 0.4
		base.position = Vector3(cos(angle), 0.0, sin(angle)) * 0.4 + Vector3(0.0, -1.25, 0.0)
		group.add_child(base)
		base.basis = Basis.looking_at(-Vector3(cos(angle), 0.0, sin(angle)), Vector3.UP).scaled(Vector3.ONE * 1.25)  # -Z faces the chip.
		arms.append(_tentacle(base, k))
	var rise := create_tween()
	rise.tween_interval(0.08)
	for child in group.get_children():
		rise.parallel().tween_property(child, "position:y", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var curl := create_tween()
	curl.tween_method(_curl_tentacles.bind(arms), 0.0, 1.0, 0.2).set_delay(0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	curl.tween_method(_curl_tentacles.bind(arms), 1.0, 1.15, 0.08)
	var drag := create_tween()
	drag.tween_interval(0.47)
	drag.tween_property(group, "position:y", ground.y - 1.3, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	drag.tween_callback(group.queue_free)

	_after(0.45, func() -> void:
		var splash := _burst("dot", false, 26, 0.75, 0.13, [Color("ffffff"), Color("aee0ff"), Color("3d8bff")], 2.0, 3.6, Vector3(0, -8.5, 0), 0.35)
		splash.position = ground
		var spray := _burst("puff", false, 8, 0.6, 0.4, [Color("ffffff", 0.0), Color("e6f6ff", 0.8), Color("b8e0ff", 0.0)], 0.4, 0.9, Vector3(0, 0.5, 0), 0.3)
		spray.position = ground)
	var bubbles := FxTextures.particles("bubble", false, 18, 0.9, 0.16)
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.35
	bubbles.direction = Vector3.UP
	bubbles.spread = 25.0
	bubbles.initial_velocity_min = 0.6
	bubbles.initial_velocity_max = 1.1
	bubbles.gravity = Vector3.ZERO
	bubbles.color_ramp = FxTextures.gradient([Color("ffffff"), Color("cfeeff"), Color("8fcaff")])
	bubbles.position = ground
	bubbles.emitting = false
	add_child(bubbles)
	_after(0.5, func() -> void: bubbles.emitting = true)
	_after(1.15, func() -> void: bubbles.emitting = false)
	_after(1.42, func() -> void:
		var close := _burst("dot", false, 10, 0.4, 0.08, [Color("ffffff"), Color("aee0ff"), Color("3d8bff")], 0.8, 1.4, Vector3(0, -6.0, 0), 0.1)
		close.position = ground)


## One tentacle: a chain of tapering segments (each a child of the last, so bending every joint a
## little curls the whole arm), purple with pale suckers on the side facing the chip.
func _tentacle(base: Node3D, index: int) -> Array:
	var joints: Array = []
	var parent := base
	for i in 8:
		var r := 0.12 - i * 0.011
		var joint := Node3D.new()
		joint.position = Vector3(0.0, 0.0 if i == 0 else 0.15, 0.0)
		parent.add_child(joint)
		var seg := PropKit.model("kraken_seg_%d" % i, [
			PropKit.pt("7a2ca8", ShapeKit.capsule(r, 0.3, 12), Vector3(0.0, 0.08, 0.0)),
			PropKit.pt("f0c8ff", ShapeKit.sphere(r * 0.38, r * 0.5, 8), Vector3(0.0, 0.07, -r * 0.82), Vector3.ZERO, 0.0),
		])
		joint.add_child(seg)
		joints.append(joint)
		parent = joint
	joints[0].set_meta("sway", index * 1.7)
	return joints


## t 0 → 1: from standing straight up to wrapped around the chip (tip curling in over the top).
func _curl_tentacles(t: float, arms: Array[Array]) -> void:
	for joints: Array in arms:
		var sway: float = (joints[0] as Node3D).get_meta("sway", 0.0)
		for i in joints.size():
			var bend := lerpf(0.05, 0.42 + i * 0.03, t) + sin(sway + i * 0.6 + t * 6.0) * 0.06 * (1.0 - t)
			(joints[i] as Node3D).rotation = Vector3(-bend if i > 0 else -0.15 * t, 0.0, 0.0)


## A disc of churning water with swirling foam bands and a white foam rim.
func _water_disc() -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	disc.mesh = plane
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float swirl = sin(a * 3.0 + r * 11.0 - TIME * 9.0);
	vec3 deep = vec3(0.04, 0.16, 0.42);
	vec3 shallow = vec3(0.16, 0.52, 0.92);
	vec3 col = mix(deep, shallow, smoothstep(0.0, 0.9, r));
	float foam = smoothstep(0.6, 0.95, swirl) * smoothstep(0.2, 0.65, r);
	float rim = smoothstep(0.76, 0.88, r) * (1.0 - smoothstep(0.93, 1.0, r));
	col = mix(col, vec3(0.94, 0.98, 1.0), clamp(foam * 0.75 + rim, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = 1.0 - smoothstep(0.96, 1.0, r);
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.render_priority = 1
	disc.material_override = m
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	return disc


func _boxing_glove() -> void:
	var start := _src + Vector3(0.0, 0.25, 0.0)
	var glove := PropKit.model("boxing_glove", [
		PropKit.pt("e8341c", ShapeKit.sphere(0.15, 0.3, 16), Vector3.ZERO),
		PropKit.pt("e8341c", ShapeKit.sphere(0.06), Vector3(0.12, 0.05, 0.02)),
		PropKit.pt("ffffff", ShapeKit.cylinder(0.09, 0.09, 0.08, 14), Vector3(0.0, 0.0, 0.16), Vector3(PI / 2.0, 0.0, 0.0)),
	])
	add_child(glove)
	glove.scale = Vector3.ONE * PROP_SCALE
	var coils: Array[Node3D] = []
	for i in 6:
		var coil := PropKit.model("spring_coil", [PropKit.pt("c9d2de", ShapeKit.torus(0.04, 0.06, 12, 4), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.008)])
		add_child(coil)
		coils.append(coil)
	var aim := Basis.looking_at(-_src, Vector3.UP)
	glove.basis = aim.scaled(Vector3.ONE * PROP_SCALE)
	for coil in coils:
		coil.basis = aim.scaled(Vector3.ONE * PROP_SCALE)
	var t := create_tween()
	t.tween_method(_spring_step.bind(glove, coils, start, Vector3(0.0, 0.0, 0.0)), 0.0, 1.0, 0.25).set_delay(0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		ClashFX.burst(get_parent(), position, Color("ffd23f"), 0.8))
	t.tween_interval(0.2)
	t.tween_method(_spring_step.bind(glove, coils, start, Vector3(0.0, 0.0, 0.0)), 1.0, 0.0, 0.25)
	t.tween_callback(func() -> void:
		glove.visible = false
		for coil in coils:
			coil.visible = false)


func _spring_step(k: float, glove: Node3D, coils: Array[Node3D], from: Vector3, to: Vector3) -> void:
	var tip := from.lerp(to, k)
	glove.position = tip
	for i in coils.size():
		coils[i].position = from.lerp(tip, (i + 0.5) / coils.size())
		coils[i].visible = k > 0.02


func _dragon_breath() -> void:
	var head := _prop_on_winner("dragon_head", [
		PropKit.pt("27c98f", ShapeKit.box(Vector3(0.26, 0.2, 0.36), 0.06, 0.02), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("1fa878", ShapeKit.box(Vector3(0.2, 0.12, 0.24), 0.04, 0.015), Vector3(0.0, -0.04, -0.26), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.05), Vector3(0.08, 0.1, -0.1)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.05), Vector3(-0.08, 0.1, -0.1)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.022), Vector3(0.09, 0.11, -0.145), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.022), Vector3(-0.09, 0.11, -0.145), Vector3.ZERO, 0.0),
		PropKit.pt("fff1b0", ShapeKit.cone(0.035, 0.16, 8), Vector3(0.08, 0.17, 0.08), Vector3(0.5, 0.0, -0.2)),
		PropKit.pt("fff1b0", ShapeKit.cone(0.035, 0.16, 8), Vector3(-0.08, 0.17, 0.08), Vector3(0.5, 0.0, 0.2)),
	], 0.42, 1.05)
	var breath := FxTextures.particles("flame", false, 46, 0.4, 0.3)
	breath.local_coords = false
	breath.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	breath.emission_sphere_radius = 0.05
	breath.direction = Vector3.FORWARD
	breath.spread = 14.0
	var reach := _src.length()
	breath.initial_velocity_min = reach * 2.2
	breath.initial_velocity_max = reach * 2.8
	breath.gravity = Vector3.ZERO
	breath.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.4), Vector2(0.5, 1.2), Vector2(1.0, 0.6)])
	breath.color_ramp = FxTextures.gradient([Color("fff36b"), Color("ffa21f"), Color("ff3d1f")])
	breath.position = Vector3(0.0, -0.04, -0.4)
	breath.emitting = false
	head.add_child(breath)
	_after(0.15, func() -> void: breath.emitting = true)
	_after(0.65, func() -> void: breath.emitting = false)
	_after(0.5, _fire)


func _bubble_trap() -> void:
	var bubble := PropKit.model("trap_bubble", [PropKit.pt("bfefff|a0.3", ShapeKit.sphere(0.5, 1.0, 24), Vector3.ZERO, Vector3.ZERO, 0.0)])
	add_child(bubble)
	var shine := MeshInstance3D.new()
	shine.mesh = FxTextures.quad(1.05)
	shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_texture = FxTextures.texture("bubble")
	sm.albedo_color = Color(1.0, 1.0, 1.0, 0.9)
	shine.material_override = sm
	bubble.add_child(shine)
	bubble.scale = Vector3.ONE * 0.25
	var t := create_tween()
	t.tween_method(_fly_step.bind(bubble, _src + Vector3(0.0, 0.4, 0.0), Vector3.ZERO, 0.3, false), 0.0, 1.0, 0.35)
	t.parallel().tween_property(bubble, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(bubble, "position:y", 3.2, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(bubble, "scale", Vector3.ONE * 0.6, 0.9)
	t.tween_callback(func() -> void:
		bubble.visible = false
		var pop := _burst("dot", false, 12, 0.4, 0.1, [Color("ffffff"), Color("bfefff"), Color("ffb3ec")], 1.0, 2.0, Vector3.ZERO, 0.2)
		pop.position = Vector3(0.0, 3.2, 0.0))


func _meteor_call() -> void:
	var from := Vector3(-1.8, 5.0, -1.2)
	var head := _glow_ball(Color("ff8a1f"), 0.3)
	_trail_flames(head)
	_fly(head, from, Vector3.ZERO, 0.6, 0.0, 0.0)
	_after(0.6, func() -> void:
		head.queue_free()
		_strength *= 1.2
		_fire()
		var crater := _decal("crack", Color(0.15, 0.1, 0.08, 0.9), Vector3(0.0, -position.y + 0.04, 0.0))
		crater.scale = Vector3(1.5, 1.0, 1.5))


# --- Holiday action kills --------------------------------------------------------------------------

func _ghost_pop() -> void:
	var ghost := PropKit.model("boo_ghost", [
		PropKit.pt("ffffff|a0.9", ShapeKit.sphere(0.16, 0.26, 18), Vector3(0, 0.05, 0)),
		PropKit.pt("ffffff|a0.9", ShapeKit.cone(0.16, 0.16, 16), Vector3(0, -0.13, 0), Vector3(PI, 0, 0)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.03, 0.04, 8), Vector3(-0.055, 0.08, -0.14), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.03, 0.04, 8), Vector3(0.055, 0.08, -0.14), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.04, 0.05, 8), Vector3(0, -0.01, -0.15), Vector3.ZERO, 0.0),
	])
	add_child(ghost)
	ghost.scale = Vector3.ONE * 0.05
	ghost.position = _src + Vector3(0.0, 0.3, 0.0)
	ghost.basis = Basis.looking_at(_toward(), Vector3.UP)
	var t := create_tween()
	t.tween_method(_scale_basis.bind(ghost, ghost.basis), 0.05, 1.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_fly(ghost, _src + Vector3(0.0, 0.75, 0.0), Vector3(0.0, 0.3, 0.0), 0.3, 0.6, 0.15)
	_after(0.45, func() -> void:
		_burst("dot", true, 18, 0.7, 0.16, [Color("e6ecff"), Color("b8c6ff"), Color("8b5cf6")], 1.2, 2.4, Vector3(0, 0.6, 0), 0.2)
		_ground_ring(Color("8b5cf6"), 2.4)
		_flash(Color("b8c6ff"), 2.0)
		var rise := create_tween()
		rise.tween_property(ghost, "position:y", 2.4, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		rise.parallel().tween_method(_scale_basis.bind(ghost, ghost.basis.orthonormalized()), 1.0, 0.01, 0.9).set_delay(0.3))


func _gift_box() -> void:
	var box := PropKit.model("gift_box", [
		PropKit.pt("d62f3a", ShapeKit.box(Vector3(0.62, 0.5, 0.62), 0.04, 0.02), Vector3.ZERO),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.1, 0.52, 0.64), 0.02, 0.01), Vector3.ZERO, Vector3.ZERO, 0.0),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.64, 0.52, 0.1), 0.02, 0.01), Vector3.ZERO, Vector3.ZERO, 0.0),
	])
	var lid := PropKit.model("gift_lid", [
		PropKit.pt("e8443e", ShapeKit.box(Vector3(0.68, 0.68, 0.1), 0.04, 0.02), Vector3.ZERO, Vector3(PI / 2.0, 0, 0)),
		PropKit.pt("ffcf3f", ShapeKit.sphere(0.09, 0.07, 12), Vector3(-0.08, 0.08, 0), Vector3(0, 0, 0.5)),
		PropKit.pt("ffcf3f", ShapeKit.sphere(0.09, 0.07, 12), Vector3(0.08, 0.08, 0), Vector3(0, 0, -0.5)),
	])
	add_child(box)
	box.add_child(lid)
	lid.position = Vector3(0, 0.3, 0)
	box.position = Vector3(0.0, 3.2, 0.0)
	var t := create_tween()
	t.tween_property(box, "position", Vector3(0.0, -0.18, 0.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(box, "scale", Vector3(1.15, 0.85, 1.15), 0.05)
	t.tween_property(box, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_after(0.38, _dust_puff.bind(Vector3(0.0, -position.y + 0.05, 0.0), 1.2))
	_after(0.5, func() -> void:
		var pop := create_tween().set_parallel(true)
		pop.tween_property(lid, "position", Vector3(0.3, 1.4, 0.0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		pop.tween_property(lid, "rotation", Vector3(1.5, 0.6, 2.4), 0.4)
		var confetti := _burst("square", false, 40, 1.2, 0.12, [Color.WHITE, Color.WHITE, Color.WHITE], 2.5, 4.5, Vector3(0, -4.0, 0), 0.15)
		confetti.color_initial_ramp = FxTextures.rainbow()
		confetti.direction = Vector3.UP
		confetti.spread = 40.0
		confetti.position.y = 0.1
		var ribbons := _burst("streak", false, 10, 0.9, 0.3, [Color("ffcf3f"), Color("ff4f5a"), Color("2f8f4e")], 2.0, 3.5, Vector3(0, -3.0, 0), 0.1)
		ribbons.position.y = 0.1
		_flash(Color("fff1b0"), 2.0))
	var gone := create_tween()
	gone.tween_interval(1.05)
	gone.tween_property(box, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


func _firecracker() -> void:
	var string := Node3D.new()
	add_child(string)
	for i in 6:
		var cracker := PropKit.model("firecracker", [
			PropKit.pt("e8282e", ShapeKit.cylinder(0.035, 0.035, 0.14, 10), Vector3.ZERO),
			PropKit.pt("ffcf3f", ShapeKit.torus(0.03, 0.04, 10, 4), Vector3(0, 0.05, 0), Vector3.ZERO, 0.0),
			PropKit.pt("8a5a2a", ShapeKit.cylinder(0.006, 0.006, 0.06, 4), Vector3(0, 0.1, 0), Vector3.ZERO, 0.0),
		])
		var a := TAU * i / 6.0
		cracker.position = Vector3(cos(a) * 0.32, -0.3, sin(a) * 0.32)
		cracker.rotation = Vector3(0, 0, PI / 2.0 + randf_range(-0.3, 0.3))
		string.add_child(cracker)
	string.scale = Vector3.ONE * PROP_SCALE * 0.8
	_fly(string, _src + Vector3(0.0, 0.6, 0.0), Vector3.ZERO, 0.3, 0.8, 0.0, true)
	for i in 6:
		var when := 0.32 + i * 0.045
		_after(when, _crack.bind(string.get_child(i)))
	_after(0.55, func() -> void:
		_strength *= 0.9
		_fire()
		var paper := _burst("square", false, 20, 1.0, 0.08, [Color("ff3d3d"), Color("e8282e"), Color("ffcf3f")], 1.5, 3.0, Vector3(0, -3.0, 0), 0.3)
		paper.position.y = -0.2)


func _crack(cracker: Node3D) -> void:
	if not is_instance_valid(cracker):
		return
	var at := cracker.global_position - global_position
	cracker.visible = false
	var spark := _burst("sparkle", true, 8, 0.3, 0.14, [Color("ffffff"), Color("fff1b0"), Color("ffb020")], 1.0, 2.0, Vector3.ZERO, 0.05)
	spark.position = at
	var puff := _burst("puff", false, 4, 0.6, 0.18, [Color("e6e6e6", 0.0), Color("d8d8d8", 0.8), Color("c8c8c8", 0.0)], 0.2, 0.5, Vector3(0, 0.5, 0), 0.05)
	puff.position = at


func _cupid_arrow() -> void:
	var bow := _prop_on_winner("cupid_bow", [
		PropKit.pt("ffcf3f", ShapeKit.torus(0.2, 0.23, 24, 5), Vector3(0, 0, 0.06), Vector3(0, PI / 2.0, 0)),
		PropKit.pt("ffffff", ShapeKit.cylinder(0.004, 0.004, 0.42, 4), Vector3(0, 0, 0.18), Vector3.ZERO, 0.0),
		PropKit.pt("ff7aa0", ShapeKit.sphere(0.035, -1.0, 8), Vector3(0, 0.21, 0.06), Vector3.ZERO, 0.0),
		PropKit.pt("ff7aa0", ShapeKit.sphere(0.035, -1.0, 8), Vector3(0, -0.21, 0.06), Vector3.ZERO, 0.0),
	], 0.42, 0.8)
	_recoil(bow, 0.12)
	var arrow := PropKit.model("cupid_arrow", [
		PropKit.pt("c8956a", ShapeKit.cylinder(0.012, 0.012, 0.42, 6), Vector3.ZERO, Vector3(PI / 2.0, 0, 0)),
		PropKit.pt("ff2f5f", ShapeKit.sphere(0.04, 0.05, 10), Vector3(-0.03, 0.0, -0.22)),
		PropKit.pt("ff2f5f", ShapeKit.sphere(0.04, 0.05, 10), Vector3(0.03, 0.0, -0.22)),
		PropKit.pt("ff2f5f", ShapeKit.cone(0.055, 0.07, 10), Vector3(0, 0.0, -0.27), Vector3(-PI / 2.0, 0, 0)),
		PropKit.pt("ffffff", ShapeKit.box(Vector3(0.08, 0.05, 0.01), 0.01, 0.003), Vector3(0, 0, 0.2), Vector3(0, PI / 2.0, 0), 0.0),
	])
	add_child(arrow)
	arrow.scale = Vector3.ONE * PROP_SCALE
	arrow.visible = false
	_after(0.12, func() -> void: arrow.visible = true)
	_fly(arrow, _src + Vector3(0.0, 0.63, 0.0) + _toward() * 0.4, Vector3(0.0, 0.1, 0.0), 0.23, 0.2, 0.12)
	_after(0.35, func() -> void:
		arrow.queue_free()
		_burst("heart", false, 22, 1.2, 0.26, [Color("ffe3ec"), Color("ff7aa0"), Color("ff2f5f")], 1.0, 2.2, Vector3(0, 0.8, 0), 0.2)
		_ground_ring(Color("ff4f7b"), 2.2)
		_flash(Color("ff9ec0"), 2.2))


func _lion_dance() -> void:
	var lion := PropKit.model("lion_head", [
		PropKit.pt("e8282e", ShapeKit.sphere(0.24, 0.36, 18), Vector3.ZERO),
		PropKit.pt("ffcf3f", ShapeKit.torus(0.2, 0.26, 24, 6), Vector3(0, 0.02, 0.02), Vector3(PI / 2.0, 0, 0)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.07, -1.0, 12), Vector3(-0.09, 0.1, -0.2)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.07, -1.0, 12), Vector3(0.09, 0.1, -0.2)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.035, -1.0, 8), Vector3(-0.09, 0.1, -0.265), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.035, -1.0, 8), Vector3(0.09, 0.1, -0.265), Vector3.ZERO, 0.0),
		PropKit.pt("27c98f", ShapeKit.sphere(0.04, -1.0, 8), Vector3(0, 0.27, -0.06)),
		PropKit.pt("ffcf3f", ShapeKit.cone(0.04, 0.12, 8), Vector3(0, 0.3, 0.02)),
		PropKit.pt("ffffff", ShapeKit.box(Vector3(0.24, 0.05, 0.06), 0.02, 0.01), Vector3(0, -0.1, -0.21), Vector3.ZERO, 0.0),
	])
	var jaw := PropKit.model("lion_jaw", [PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.3, 0.06, 0.22), 0.03, 0.01), Vector3(0, 0, -0.1), Vector3(PI / 2.0, 0, 0))])
	lion.add_child(jaw)
	jaw.position = Vector3(0, -0.17, -0.02)
	var cloth := PropKit.model("lion_cloth", [PropKit.pt("ff3d3d", ShapeKit.capsule(0.16, 0.5, 12), Vector3(0, -0.05, 0.28), Vector3(PI / 2.0, 0, 0))])
	lion.add_child(cloth)
	add_child(lion)
	lion.basis = Basis.looking_at(_toward(), Vector3.UP).scaled(Vector3.ONE * 1.4)
	var hop1 := _src.lerp(Vector3.ZERO, 0.45) + Vector3(0.0, 0.2, 0.0)
	_fly(lion, _src + Vector3(0.0, 0.4, 0.0), hop1, 0.22, 0.5, 0.0)
	_fly(lion, hop1, Vector3(0.0, 0.2, 0.0), 0.22, 0.6, 0.23)
	var chomp := create_tween()
	chomp.tween_interval(0.42)
	chomp.tween_property(jaw, "rotation:x", 0.7, 0.06)
	chomp.tween_property(jaw, "rotation:x", 0.0, 0.08)
	chomp.tween_property(jaw, "rotation:x", 0.7, 0.06)
	chomp.tween_property(jaw, "rotation:x", 0.0, 0.08)
	_after(0.5, func() -> void:
		_burst("coin", false, 18, 1.0, 0.2, [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], 1.8, 3.2, Vector3(0, -6.0, 0), 0.2)
		_burst("sparkle", true, 14, 0.5, 0.18, [Color("ffffff"), Color("fff1b0"), Color("ff3d3d")], 1.5, 3.0, Vector3.ZERO, 0.1)
		_flash(Color("ffcf3f"), 2.2))
	var leave := create_tween()
	leave.tween_interval(1.1)
	leave.tween_property(lion, "scale", Vector3.ONE * 0.01, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


# --- Action building blocks ---------------------------------------------------------------------

## Horizontal unit vector from the winner toward the loser.
# --- Themed collections ------------------------------------------------------------------------

func _wave_crash() -> void:
	# A curling woodblock wave rolls in from the winner's side and crashes down on the loser.
	var hook := [Vector3(0, 0.08, 0.42), Vector3(0, 0.26, 0.3), Vector3(0, 0.45, 0.15), Vector3(0, 0.6, -0.02),
		Vector3(0, 0.64, -0.2), Vector3(0, 0.54, -0.34), Vector3(0, 0.38, -0.4)]
	var radii := [0.17, 0.16, 0.15, 0.13, 0.11, 0.09, 0.07]
	var parts := []
	for i in hook.size():
		parts.append(PropKit.pt("2a4a8a" if i % 2 == 0 else "3f6aae", ShapeKit.capsule(radii[i], 0.8, 12), hook[i], Vector3(0, 0, PI / 2.0)))
	for i in range(3, hook.size()):
		parts.append(PropKit.pt("f4ead2", ShapeKit.capsule(radii[i] * 0.55, 0.86, 10), hook[i] + Vector3(0, radii[i] * 0.85, 0.0), Vector3(0, 0, PI / 2.0), 0.0))
	var wave := PropKit.model("wave_crash", parts)
	add_child(wave)
	var aim := Basis.looking_at(_toward(), Vector3.UP)
	wave.position = _src * 0.8 + Vector3(0.0, -0.3, 0.0)
	wave.basis = aim.scaled(Vector3.ONE * 0.3)
	var t := create_tween().set_parallel(true)
	t.tween_property(wave, "position", Vector3(0.0, -0.3, 0.0) - _toward() * 0.25, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_method(_scale_basis.bind(wave, aim), 0.3 / PROP_SCALE, 1.3 / PROP_SCALE, 0.5)
	var ground := Vector3(0.0, -position.y + 0.035, 0.0)
	_after(0.55, func() -> void:
		var drop := create_tween().set_parallel(true)
		drop.tween_property(wave, "scale", Vector3(1.6, 0.05, 1.6), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		drop.tween_callback(wave.queue_free).set_delay(0.2)
		var water := _water_disc()
		water.position = ground
		water.scale = Vector3(0.05, 1.0, 0.05)
		var wt := create_tween()
		wt.tween_property(water, "scale", Vector3(1.3, 1.0, 1.3), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		wt.tween_interval(0.6)
		wt.tween_property(water, "scale", Vector3(0.01, 1.0, 0.01), 0.25)
		var splash := _burst("dot", false, 30, 0.8, 0.14, [Color("ffffff"), Color("f4ead2"), Color("3f6aae")], 2.2, 4.0, Vector3(0, -8.5, 0), 0.4)
		splash.position = ground
		var spray := _burst("puff", false, 10, 0.7, 0.45, [Color("ffffff", 0.0), Color("f4ead2", 0.85), Color("dfe6ea", 0.0)], 0.5, 1.2, Vector3(0, 0.4, 0), 0.4)
		spray.position = ground
		_flash(Color("9fd8ff"), 1.6))


func _katana_draw() -> void:
	var sword := _prop_on_winner("katana", [
		PropKit.pt("eef4ff|g0.3", ShapeKit.box(Vector3(0.025, 0.045, 0.66), 0.01, 0.004), Vector3(0.0, 0.0, -0.34)),
		PropKit.pt("ffcf3f", ShapeKit.cylinder(0.075, 0.075, 0.02, 16), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("1d1416", ShapeKit.box(Vector3(0.04, 0.05, 0.22), 0.01, 0.004), Vector3(0.0, 0.0, 0.12)),
		PropKit.pt("c8303a", ShapeKit.box(Vector3(0.045, 0.055, 0.04), 0.01, 0.004), Vector3(0.0, 0.0, 0.2)),
	], 0.32, 0.55)
	_after(0.16, func() -> void:
		create_tween().tween_property(sword, "rotation:y", sword.rotation.y + 1.5, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT))
	var across := _toward().cross(Vector3.UP).normalized()
	_after(0.3, func() -> void:
		_streak(-across * 0.65 + Vector3(0.0, 0.32, 0.0), across * 0.65 + Vector3(0.0, 0.18, 0.0), 0.12, Color(1.0, 1.0, 1.0, 0.95), 0.35)
		_flash(Color("fff4e8"), 2.2)
		_burst("leaf", false, 16, 1.0, 0.24, [Color("ff6a3a"), Color("e8341c"), Color("a81f1a")], 1.0, 2.2, Vector3(0, -1.2, 0), 0.2)
		_burst("sparkle", true, 10, 0.4, 0.2, [Color("ffffff"), Color("fff4e8"), Color("ffd8a0")], 2.0, 3.0, Vector3.ZERO, 0.05))


func _shuriken() -> void:
	_prop_on_winner("ninja_hood", [
		PropKit.pt("2a2350", ShapeKit.torus(0.2, 0.25, 22, 5), Vector3.ZERO),
		PropKit.pt("8b5cf6", ShapeKit.box(Vector3(0.05, 0.18, 0.02), 0.01, 0.005), Vector3(0.05, -0.06, 0.24), Vector3(0.4, 0.0, 0.3)),
	], 0.22, 0.7)
	var star := ShapeKit.prism(InsigniaFactory.star_polygon(4, 0.13, 0.035), 0.02, 0.004)
	for i in 3:
		var blade := PropKit.model("shuriken", [
			PropKit.pt("c9d2de", star, Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.012),
			PropKit.pt("2a2d40", ShapeKit.cylinder(0.025, 0.025, 0.025, 10), Vector3.ZERO),
		])
		add_child(blade)
		blade.scale = Vector3.ONE * PROP_SCALE
		blade.visible = false
		var delay := 0.05 + i * 0.1
		var offset := _toward().cross(Vector3.UP).normalized() * (i - 1) * 0.12
		_after(delay, func() -> void: blade.visible = true)
		_fly(blade, _src + Vector3(0.0, 0.62, 0.0), Vector3(0.0, 0.2, 0.0) + offset, 0.3, 0.12, delay, true)
		_after(delay + 0.3, func() -> void:
			blade.queue_free()
			_burst("sparkle", true, 8, 0.35, 0.16, [Color("ffffff"), Color("d6c2ff"), Color("8b5cf6")], 1.5, 3.0, Vector3.ZERO, 0.05))


func _glitch_out() -> void:
	var across := _toward().cross(Vector3.UP).normalized()
	for i in 5:
		var y := 0.05 + i * 0.1
		var color := Color("2ef6ff") if i % 2 == 0 else Color("ff2bd6")
		_after(i * 0.055, func() -> void:
			_streak(-across * 0.7 + Vector3(0.0, y, 0.0), across * 0.7 + Vector3(0.0, y, 0.0), 0.07, color, 0.06))
	_after(0.12, func() -> void:
		_burst("square", true, 14, 0.25, 0.1, [Color("2ef6ff"), Color("ff2bd6"), Color("ffffff")], 0.4, 0.9, Vector3.ZERO, 0.25))
	_after(0.3, func() -> void:
		_burst("square", true, 34, 0.7, 0.13, [Color("ffffff"), Color("2ef6ff"), Color("ff2bd6")], 1.6, 3.2, Vector3(0, -2.0, 0), 0.25)
		_flash(Color("2ef6ff"), 2.4)
		_word("GLITCH", Color("2ef6ff"), Vector3(0.0, 0.95, 0.0), 80))


func _rocket_punch() -> void:
	var fist := PropKit.model("rocket_fist", [
		PropKit.pt("e8eef8", ShapeKit.box(Vector3(0.24, 0.2, 0.18), 0.04, 0.015), Vector3(0.0, 0.0, -0.02)),
		PropKit.pt("c9d2de", ShapeKit.box(Vector3(0.22, 0.07, 0.07), 0.025, 0.01), Vector3(0.0, 0.06, -0.12)),
		PropKit.pt("c9d2de", ShapeKit.box(Vector3(0.22, 0.07, 0.07), 0.025, 0.01), Vector3(0.0, -0.02, -0.12)),
		PropKit.pt("2f6bd8", ShapeKit.cylinder(0.08, 0.1, 0.18, 14), Vector3(0.0, 0.0, 0.16), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ff3d4a", ShapeKit.box(Vector3(0.06, 0.06, 0.06), 0.015, 0.006), Vector3(0.0, 0.1, 0.0)),
	])
	add_child(fist)
	fist.scale = Vector3.ONE * PROP_SCALE
	fist.visible = false
	_after(0.1, func() -> void: fist.visible = true)
	var thrust := FxTextures.particles("flame", true, 30, 0.35, 0.3)
	thrust.local_coords = false
	thrust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	thrust.emission_sphere_radius = 0.05
	thrust.spread = 180.0
	thrust.initial_velocity_max = 0.2
	thrust.gravity = Vector3.ZERO
	thrust.color_ramp = FxTextures.gradient([Color("ffffff"), Color("aef9ff"), Color("3a8aff")])
	thrust.position = Vector3(0.0, 0.0, 0.28)
	thrust.emitting = true
	fist.add_child(thrust)
	_fly(fist, _src + Vector3(0.0, 0.62, 0.0), Vector3(0.0, 0.15, 0.0), 0.33, 0.2, 0.1)
	_after(0.45, func() -> void:
		fist.queue_free()
		_fire()
		_burst("star", false, 10, 0.8, 0.18, [Color("fff1b0"), Color("ffd24a"), Color("ff9f1c")], 1.2, 2.4, Vector3(0, -2.0, 0), 0.2)
		_flash(Color("aef9ff"), 2.2))


func _giant_stomp() -> void:
	var foot := PropKit.model("kaiju_foot", [
		PropKit.pt("5a8a3a", ShapeKit.box(Vector3(0.62, 0.22, 0.8), 0.1, 0.03), Vector3.ZERO),
		PropKit.pt("5a8a3a", ShapeKit.cylinder(0.24, 0.3, 0.6, 14), Vector3(0.0, 0.38, 0.12)),
		PropKit.pt("f4ead2", ShapeKit.cone(0.06, 0.18, 8), Vector3(0.18, -0.05, -0.44), Vector3(-PI / 2.0, 0.0, 0.0)),
		PropKit.pt("f4ead2", ShapeKit.cone(0.06, 0.18, 8), Vector3(0.0, -0.05, -0.46), Vector3(-PI / 2.0, 0.0, 0.0)),
		PropKit.pt("f4ead2", ShapeKit.cone(0.06, 0.18, 8), Vector3(-0.18, -0.05, -0.44), Vector3(-PI / 2.0, 0.0, 0.0)),
	])
	add_child(foot)
	foot.scale = Vector3.ONE * 2.0
	foot.basis = Basis.looking_at(_toward(), Vector3.UP).scaled(Vector3.ONE * 2.0)
	foot.position = Vector3(0.0, 5.0, 0.0)
	var ground := Vector3(0.0, -position.y + 0.03, 0.0)
	var shadow := _decal("dot", Color(0.0, 0.0, 0.0, 0.45), ground)
	shadow.scale = Vector3(0.1, 1.0, 0.1)
	create_tween().tween_property(shadow, "scale", Vector3(1.8, 1.0, 1.8), 0.5)
	var t := create_tween()
	t.tween_property(foot, "position", Vector3(0.0, 0.1, 0.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_dust_puff(ground, 2.0)
		var rubble := _burst("square", false, 22, 0.9, 0.12, [Color("a8a8a8"), Color("7a7a7a"), Color("5a5a5a")], 1.6, 3.2, Vector3(0, -9.0, 0), 0.4)
		rubble.position = ground
		_ground_ring(Color("8a6a4a"), 3.0, "glow_ring")
		var crack := _decal("crack", Color(0.15, 0.12, 0.1, 0.9), ground + Vector3(0.0, 0.005, 0.0))
		crack.scale = Vector3(2.0, 1.0, 2.0))
	t.tween_interval(0.45)
	t.tween_property(foot, "position:y", 5.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(shadow, "scale", Vector3(0.01, 1.0, 0.01), 0.35)


## A curved, faceted crystal sabre in magenta with a winged gold crossguard, a wrapped grip and a
## gem pommel: it chops down once and leaves a pink slash.
func _plasma_blade() -> void:
	# The blade's outline runs from the guard (y = 0) to the tip, curving towards +x; it stands on
	# edge (thickness across the prop's x) and points at the loser (-z).
	var outline := PackedVector2Array([Vector2(-0.04, 0.0), Vector2(-0.048, 0.2), Vector2(-0.046, 0.42), Vector2(-0.03, 0.6),
		Vector2(0.0, 0.7), Vector2(0.04, 0.78), Vector2(0.032, 0.66), Vector2(0.05, 0.48), Vector2(0.054, 0.26), Vector2(0.044, 0.0)])
	var on_edge := Basis(Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(-1.0, 0.0, 0.0))
	var guard := PackedVector2Array([Vector2(-0.17, 0.02), Vector2(-0.12, 0.05), Vector2(0.0, 0.03), Vector2(0.12, 0.05), Vector2(0.17, 0.02),
		Vector2(0.12, -0.035), Vector2(0.0, -0.025), Vector2(-0.12, -0.035)])
	var blade := _prop_on_winner("plasma_blade", [
		ShapeKit.part("ff4fc8|g1.4", ShapeKit.prism(outline, 0.036, 0.014), Transform3D(on_edge, Vector3(0.0, 0.0, -0.03)), 0.018),
		PropKit.pt("ffc23d", ShapeKit.prism(guard, 0.05, 0.012), Vector3(0.0, 0.0, -0.01)),
		PropKit.pt("5a2a7a", ShapeKit.cylinder(0.026, 0.03, 0.17, 10), Vector3(0.0, 0.0, 0.1), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ffc23d", ShapeKit.torus(0.026, 0.038, 10, 4), Vector3(0.0, 0.0, 0.06), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("ff4fc8|g1.2", ShapeKit.sphere(0.038, -1.0, 10), Vector3(0.0, 0.0, 0.2)),
	], 0.34, 0.6)
	_after(0.16, func() -> void:
		create_tween().tween_property(blade, "rotation:x", blade.rotation.x - 1.4, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT))
	var across := _toward().cross(Vector3.UP).normalized()
	_after(0.32, func() -> void:
		_streak(-across * 0.6 + Vector3(0.0, 0.55, 0.0), across * 0.6 + Vector3(0.0, -0.05, 0.0), 0.14, Color("ff8fd8"), 0.35)
		_flash(Color("ff6fd0"), 2.4)
		_burst("sparkle", true, 18, 0.5, 0.2, [Color("ffffff"), Color("ffd6f0"), Color("ffc23d")], 2.0, 3.5, Vector3(0, -3.0, 0), 0.05))


func _laser_disc() -> void:
	var disc := PropKit.model("laser_disc", [
		PropKit.pt("e8ecf5", ShapeKit.cylinder(0.16, 0.16, 0.02, 24), Vector3.ZERO),
		PropKit.pt("ff4fa8|g2.0", ShapeKit.torus(0.15, 0.18, 24, 5), Vector3.ZERO, Vector3.ZERO, 0.0),
		PropKit.pt("3ad6ff|g1.6", ShapeKit.cylinder(0.04, 0.04, 0.025, 12), Vector3.ZERO, Vector3.ZERO, 0.0),
	])
	add_child(disc)
	disc.scale = Vector3.ONE * PROP_SCALE
	disc.visible = false
	_after(0.1, func() -> void: disc.visible = true)
	_trail_puffs(disc, Color("ff4fa8"), 0.1)
	_fly(disc, _src + Vector3(0.0, 0.62, 0.0), Vector3(0.0, 0.2, 0.0), 0.35, 0.3, 0.1, true)
	_after(0.45, func() -> void:
		disc.queue_free()
		_burst("sparkle", true, 22, 0.6, 0.2, [Color("ffffff"), Color("ff8fd0"), Color("3ad6ff")], 1.6, 3.4, Vector3(0, -2.0, 0), 0.1)
		_ground_ring(Color("ff4fa8"), 2.2, "glow_ring", true)
		_flash(Color("ff4fa8"), 2.2))


func _game_over() -> void:
	_after(0.22, func() -> void:
		_pixels()
		_burst("square", false, 24, 0.8, 0.14, [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0")], 1.4, 2.8, Vector3(0, -4.0, 0), 0.2)
		_word("GAME OVER", Color("ff4d6d"), Vector3(0.0, 1.0, 0.0), 72))


func _quick_draw() -> void:
	var gun := _prop_on_winner("revolver", [
		PropKit.pt("8a94a6", ShapeKit.cylinder(0.035, 0.035, 0.3, 12), Vector3(0.0, 0.03, -0.14), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("6a7488", ShapeKit.cylinder(0.07, 0.07, 0.1, 12), Vector3(0.0, 0.03, 0.04), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("8a5a2a", ShapeKit.box(Vector3(0.06, 0.18, 0.08), 0.02, 0.008), Vector3(0.0, -0.08, 0.12), Vector3(-0.35, 0.0, 0.0)),
		PropKit.pt("4a4f5e", ShapeKit.box(Vector3(0.05, 0.05, 0.14), 0.015, 0.006), Vector3(0.0, 0.06, 0.08)),
	], 0.34, 0.65)
	_recoil(gun, 0.28)
	var muzzle := _src + Vector3(0.0, 0.62, 0.0) + _toward() * 0.6
	_after(0.28, func() -> void:
		var bang := _glow_ball(Color("ffd23f"), 0.12)
		bang.position = muzzle
		create_tween().tween_property(bang, "scale", Vector3.ONE * 0.01, 0.15).set_delay(0.05)
		var smoke := _burst("puff", false, 8, 0.7, 0.3, [Color("f2f2f2", 0.0), Color("e6e6e6", 0.85), Color("c8c8c8", 0.0)], 0.3, 0.7, Vector3(0, 0.5, 0), 0.05)
		smoke.position = muzzle
		_streak(muzzle, Vector3(0.0, 0.25, 0.0), 0.05, Color("fff1b0"), 0.08)
		_word("BANG!", Color("ffcf3f"), muzzle + Vector3(0.0, 0.45, 0.0), 80))
	_after(0.4, func() -> void:
		_burst("sparkle", true, 12, 0.4, 0.18, [Color("ffffff"), Color("fff1b0"), Color("ffb020")], 1.5, 3.0, Vector3.ZERO, 0.05)
		_dust_puff(Vector3(0.0, -position.y + 0.05, 0.0), 1.0))


func _steam_cannon() -> void:
	var cannon := _prop_on_winner("steam_cannon", [
		PropKit.pt("c8743a", ShapeKit.cylinder(0.1, 0.08, 0.44, 16), Vector3(0.0, 0.06, -0.06), Vector3(PI / 2.0 + 0.15, 0.0, 0.0)),
		PropKit.pt("e8b850", ShapeKit.torus(0.08, 0.12, 16, 5), Vector3(0.0, 0.08, -0.22), Vector3(PI / 2.0 + 0.15, 0.0, 0.0)),
		PropKit.pt("e8b850", ShapeKit.torus(0.09, 0.13, 16, 5), Vector3(0.0, 0.05, 0.06), Vector3(PI / 2.0 + 0.15, 0.0, 0.0)),
		PropKit.pt("4a2a1a", ShapeKit.box(Vector3(0.2, 0.08, 0.3), 0.02, 0.01), Vector3(0.0, -0.05, 0.02)),
		PropKit.pt("e8b850", ShapeKit.cylinder(0.03, 0.03, 0.14, 8), Vector3(0.0, 0.18, 0.08)),
	], 0.36, 1.0)
	_recoil(cannon, 0.12)
	var mouth := _src + Vector3(0.0, 0.66, 0.0) + _toward() * 0.6
	_after(0.12, func() -> void:
		var steam := _burst("puff", false, 12, 0.9, 0.38, [Color("ffffff", 0.0), Color("f2ece2", 0.9), Color("d8d0c4", 0.0)], 0.4, 1.0, Vector3(0, 0.8, 0), 0.08)
		steam.position = mouth)
	var ball := PropKit.model("brass_ball", [PropKit.pt("e8b850", ShapeKit.sphere(0.08, 0.16, 12), Vector3.ZERO)])
	add_child(ball)
	ball.scale = Vector3.ONE * PROP_SCALE
	ball.visible = false
	_after(0.12, func() -> void: ball.visible = true)
	_trail_puffs(ball, Color("f2ece2"), 0.12)
	_fly(ball, mouth, Vector3.ZERO, 0.36, 0.4, 0.12)
	_after(0.5, func() -> void:
		ball.queue_free()
		_fire()
		_burst("gear", false, 10, 0.9, 0.2, [Color("ffe0a0"), Color("e8b850"), Color("a8742a")], 1.2, 2.6, Vector3(0, -4.0, 0), 0.2))


func _thunder_hammer() -> void:
	# A Norse war hammer: the iron head flares out to broad faces, with carved bronze bands and a
	# glowing rune in the waist, on a long haft with a leather grip and a knob at the end.
	var head := PackedVector2Array([Vector2(-0.17, -0.1), Vector2(-0.06, -0.055), Vector2(0.06, -0.055), Vector2(0.17, -0.1),
		Vector2(0.17, 0.1), Vector2(0.06, 0.055), Vector2(-0.06, 0.055), Vector2(-0.17, 0.1)])
	var hammer := _prop_on_winner("thunder_hammer", [
		PropKit.pt("8a909a", ShapeKit.prism(head, 0.13, 0.02), Vector3(0.0, 0.34, 0.0)),
		PropKit.pt("c8893a", ShapeKit.box(Vector3(0.022, 0.17, 0.142), 0.006, 0.003), Vector3(0.11, 0.34, 0.0)),
		PropKit.pt("c8893a", ShapeKit.box(Vector3(0.022, 0.17, 0.142), 0.006, 0.003), Vector3(-0.11, 0.34, 0.0)),
		PropKit.pt("7fd6ff|g1.8", ShapeKit.box(Vector3(0.03, 0.08, 0.136), 0.005, 0.002), Vector3(0.0, 0.34, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("8a5a2a", ShapeKit.cylinder(0.024, 0.028, 0.54, 10), Vector3(0.0, 0.05, 0.0)),
		PropKit.pt("4a2e1a", ShapeKit.cylinder(0.032, 0.032, 0.16, 10), Vector3(0.0, -0.12, 0.0)),
		PropKit.pt("c8893a", ShapeKit.sphere(0.036, -1.0, 10), Vector3(0.0, -0.23, 0.0)),
	], 0.32, 0.8)
	_after(0.2, func() -> void:
		create_tween().tween_property(hammer, "rotation:x", hammer.rotation.x - 1.6, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN))
	_after(0.42, _lightning)
	_after(0.55, func() -> void:
		_burst("rune", true, 10, 0.9, 0.22, [Color("ffffff"), Color("c8f2ff"), Color("7fc8ef")], 1.0, 2.0, Vector3(0, 1.0, 0), 0.3))


func _mummy_wrap() -> void:
	var group := Node3D.new()
	add_child(group)
	for k in 5:
		var ring := PropKit.model("bandage", [PropKit.pt("f4ead2", ShapeKit.torus(0.2, 0.25, 22, 4), Vector3.ZERO, Vector3.ZERO, 0.01)])
		group.add_child(ring)
		ring.position = Vector3(0.0, -0.25 + k * 0.14, 0.0)
		ring.rotation = Vector3(0.18 * (1 if k % 2 == 0 else -1), 0.0, 0.12)
		ring.scale = Vector3.ONE * 0.01
		var t := create_tween()
		t.tween_interval(0.05 + k * 0.07)
		t.tween_property(ring, "scale", Vector3.ONE * 1.4, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(ring, "scale", Vector3.ONE * 0.85, 0.2)
	create_tween().tween_property(group, "rotation:y", TAU * 1.5, 0.9)
	_after(0.6, func() -> void:
		var t := create_tween().set_parallel(true)
		t.tween_property(group, "position:y", 1.4, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(group, "scale", Vector3.ONE * 0.2, 0.4)
		_burst("dot", false, 26, 0.9, 0.08, [Color("fff1b0"), Color("e8c078"), Color("c8944a")], 1.0, 2.2, Vector3(0, -3.0, 0), 0.3)
		_burst("sparkle", true, 10, 0.6, 0.18, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], 1.0, 2.0, Vector3.ZERO, 0.2))
	_after(1.05, group.queue_free)


func _balete_roots() -> void:
	var ground := Vector3(0.0, -position.y + 0.04, 0.0)
	var crack := _decal("crack", Color(0.2, 0.15, 0.08, 0.95), ground)
	crack.scale = Vector3(0.1, 1.0, 0.1)
	var ct := create_tween()
	ct.tween_property(crack, "scale", Vector3(1.8, 1.0, 1.8), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ct.tween_interval(0.9)
	ct.tween_property(crack, "scale", Vector3(0.05, 1.0, 0.05), 0.25)
	var group := Node3D.new()
	group.position = ground + Vector3(0.0, -1.0, 0.0)
	add_child(group)
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var root := PropKit.model("balete_root", [
			PropKit.pt("6b5a3a", ShapeKit.cylinder(0.02, 0.07, 0.8, 8), Vector3(0.0, 0.4, 0.0)),
			PropKit.pt("5a8a3a", ShapeKit.sphere(0.04), Vector3(0.0, 0.78, 0.0), Vector3.ZERO, 0.0),
		])
		group.add_child(root)
		root.position = Vector3(cos(a), 0.0, sin(a)) * 0.42
		root.basis = Basis(Vector3(sin(a), 0.0, -cos(a)), 0.55).scaled(Vector3.ONE * 1.3)
	var t := create_tween()
	t.tween_interval(0.12)
	t.tween_property(group, "position:y", ground.y, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.15)
	t.tween_property(group, "position:y", ground.y - 1.2, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(group.queue_free)
	_after(0.5, func() -> void:
		var flies := _burst("dot", true, 16, 1.2, 0.12, [Color("ffffff"), Color("e8ffa0"), Color("9be15d")], 0.4, 1.0, Vector3(0, 0.4, 0), 0.4)
		flies.position = ground + Vector3(0.0, 0.3, 0.0)
		_dust_puff(ground, 1.0))


func _ka_boom() -> void:
	_after(0.25, func() -> void:
		_fire()
		_burst("star", false, 14, 0.9, 0.24, [Color("fff36b"), Color("ffd23f"), Color("ff5a3a")], 1.4, 2.8, Vector3(0, -2.0, 0), 0.2)
		_ground_ring(Color("ffd23f"), 2.6)
		_word("KA-BOOM!", Color("ffe14d"), Vector3(0.0, 1.0, 0.0), 96))


func _grave_grab() -> void:
	var ground := Vector3(0.0, -position.y + 0.04, 0.0)
	var dirt := _decal("crack", Color(0.12, 0.16, 0.08, 0.95), ground)
	dirt.scale = Vector3(1.6, 1.0, 1.6)
	var across := _toward().cross(Vector3.UP).normalized()
	var group := Node3D.new()
	group.position = ground + Vector3(0.0, -0.9, 0.0)
	add_child(group)
	for side: float in [-1.0, 1.0]:
		var hand := PropKit.model("zombie_hand", [
			PropKit.pt("7aa83a", ShapeKit.box(Vector3(0.16, 0.18, 0.06), 0.03, 0.01), Vector3(0.0, 0.42, 0.0)),
			PropKit.pt("7aa83a", ShapeKit.cylinder(0.05, 0.06, 0.34, 8), Vector3(0.0, 0.18, 0.0)),
			PropKit.pt("7aa83a", ShapeKit.capsule(0.022, 0.13, 6), Vector3(-0.05, 0.56, 0.0)),
			PropKit.pt("7aa83a", ShapeKit.capsule(0.022, 0.15, 6), Vector3(0.0, 0.57, 0.0)),
			PropKit.pt("7aa83a", ShapeKit.capsule(0.022, 0.13, 6), Vector3(0.05, 0.56, 0.0)),
			PropKit.pt("6a4a3a", ShapeKit.cylinder(0.07, 0.07, 0.08, 8), Vector3(0.0, 0.05, 0.0)),
		])
		group.add_child(hand)
		hand.position = across * side * 0.3
		hand.basis = Basis(_toward(), side * 0.4).scaled(Vector3.ONE * 1.4)
	var t := create_tween()
	t.tween_interval(0.08)
	t.tween_property(group, "position:y", ground.y - 0.05, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.12)
	t.tween_property(group, "position:y", ground.y - 1.1, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(group.queue_free)
	_after(0.45, func() -> void:
		var goo := _burst("bubble", false, 16, 0.8, 0.14, [Color("d4ff3a"), Color("9be15d"), Color("3a8a1f")], 1.0, 2.0, Vector3(0, -3.0, 0), 0.3)
		goo.position = ground
		_dust_puff(ground, 1.0))
	create_tween().tween_property(dirt.material_override, "albedo_color:a", 0.0, 0.4).set_delay(1.1)


func _wand_twinkle() -> void:
	var star := ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.08, 0.035), 0.03, 0.006)
	_prop_on_winner("magic_wand", [
		PropKit.pt("ffffff", ShapeKit.cylinder(0.015, 0.015, 0.4, 8), Vector3(0.0, 0.0, 0.0), Vector3(-0.5, 0.0, 0.0)),
		PropKit.pt("ff8ec0|g1.4", star, Vector3(0.0, 0.19, -0.1), Vector3.ZERO, 0.012),
		PropKit.pt("b84dff", ShapeKit.torus(0.015, 0.03, 10, 4), Vector3(0.0, -0.1, 0.05), Vector3(-0.5, 0.0, 0.0)),
	], 0.36, 0.8)
	var orb := _glow_ball(Color("ff8ec0"), 0.12)
	orb.visible = false
	_after(0.15, func() -> void: orb.visible = true)
	var trail := FxTextures.particles("star", false, 24, 0.5, 0.16)
	trail.local_coords = false
	trail.color_ramp = FxTextures.gradient([Color("ffffff"), Color("ffc2e0"), Color("b84dff")])
	trail.initial_velocity_max = 0.2
	trail.gravity = Vector3(0.0, -0.5, 0.0)
	trail.emitting = true
	orb.add_child(trail)
	_fly(orb, _src + Vector3(0.0, 0.85, 0.0), Vector3(0.0, 0.2, 0.0), 0.3, 0.4, 0.15)
	_after(0.45, func() -> void:
		orb.queue_free()
		_burst("heart", false, 14, 0.9, 0.2, [Color("ffffff"), Color("ffc2e0"), Color("ff8ec0")], 1.0, 2.2, Vector3(0, 0.6, 0), 0.2)
		_burst("star", true, 16, 0.7, 0.18, [Color("ffffff"), Color("fff1b0"), Color("c9a8ff")], 1.4, 2.8, Vector3.ZERO, 0.1)
		_flash(Color("ff8ec0"), 2.0))


func _mic_drop() -> void:
	var mic := PropKit.model("microphone", [
		PropKit.pt("c9d2de", ShapeKit.sphere(0.12, 0.24, 16), Vector3(0.0, 0.32, 0.0)),
		PropKit.pt("8a94a6", ShapeKit.torus(0.1, 0.13, 16, 5), Vector3(0.0, 0.26, 0.0)),
		PropKit.pt("1d1736", ShapeKit.cylinder(0.05, 0.035, 0.42, 12), Vector3(0.0, 0.02, 0.0)),
		PropKit.pt("ff2bd6|g1.4", ShapeKit.torus(0.035, 0.055, 12, 4), Vector3(0.0, -0.08, 0.0), Vector3.ZERO, 0.0),
	])
	mic.scale = Vector3.ONE * 2.0
	add_child(mic)
	mic.position = Vector3(0.0, 4.5, 0.0)
	mic.rotation = Vector3(0.3, 0.0, 0.2)
	var ground := Vector3(0.0, -position.y + 0.03, 0.0)
	var spot := _decal("glow_ring", Color("ff8ff0"), ground)
	spot.scale = Vector3(1.6, 1.0, 1.6)
	var t := create_tween()
	t.tween_property(mic, "position", Vector3(0.0, -0.1, 0.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_confetti()
		_dust_puff(ground, 1.2)
		_word("MIC DROP!", Color("ff8ff0"), Vector3(0.0, 1.1, 0.0), 80))
	t.tween_property(mic, "rotation:z", 1.4, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.4)
	t.tween_property(mic, "scale", Vector3.ONE * 0.01, 0.2)
	create_tween().tween_property(spot.material_override, "albedo_color:a", 0.0, 0.5).set_delay(1.0)


func _skate_ollie() -> void:
	var board := PropKit.model("skateboard", [
		PropKit.pt("ff6a1a", ShapeKit.box(Vector3(0.16, 0.025, 0.46), 0.07, 0.01), Vector3.ZERO),
		PropKit.pt("3ad6ff", ShapeKit.box(Vector3(0.1, 0.027, 0.2), 0.04, 0.005), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("f4f4f4", ShapeKit.sphere(0.03), Vector3(0.06, -0.035, 0.15)),
		PropKit.pt("f4f4f4", ShapeKit.sphere(0.03), Vector3(-0.06, -0.035, 0.15)),
		PropKit.pt("f4f4f4", ShapeKit.sphere(0.03), Vector3(0.06, -0.035, -0.15)),
		PropKit.pt("f4f4f4", ShapeKit.sphere(0.03), Vector3(-0.06, -0.035, -0.15)),
	])
	add_child(board)
	board.scale = Vector3.ONE * PROP_SCALE
	board.visible = false
	_after(0.08, func() -> void: board.visible = true)
	_fly(board, _src + Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.15, 0.0), 0.32, 0.55, 0.08, true)
	var ground := Vector3(0.0, -position.y + 0.035, 0.0)
	_after(0.4, func() -> void:
		board.queue_free()
		var paint := _burst("dot", false, 28, 0.8, 0.14, [Color.WHITE, Color.WHITE, Color.WHITE], 1.4, 2.8, Vector3(0, -5.0, 0), 0.25)
		paint.color_initial_ramp = FxTextures.rainbow()
		var colors := [Color("ff3bd6"), Color("4dffb0"), Color("3ad6ff"), Color("ffd23f")]
		for k in 4:
			var a := TAU * k / 4.0 + 0.4
			var splat := _decal("dot", colors[k], ground + Vector3(cos(a), 0.0, sin(a)) * 0.35)
			splat.scale = Vector3.ONE * randf_range(0.35, 0.6)
			create_tween().tween_property(splat.material_override, "albedo_color:a", 0.0, 0.4).set_delay(1.0)
		_dust_puff(ground, 0.8))


# --- Anime Power action kills ----------------------------------------------------------------------

func _overdrive_beam() -> void:
	var hand := _src + Vector3(0.0, 0.62, 0.0) + _toward() * 0.35
	var ball := _power_charge(hand, Color("ff9f1c"), 0.16, 0.5)
	_after(0.5, func() -> void:
		ball.queue_free()
		var past := Vector3(0.0, 0.3, 0.0) + _toward() * 1.6
		_streak(hand, past, 0.62, Color("ff7a12"), 0.3)
		_streak(hand, past, 0.3, Color("fff3b0"), 0.3)
		_burst("sparkle", true, 18, 0.4, 0.2, [Color("ffffff"), Color("fff3b0"), Color("ff9f1c")], 2.5, 4.5, Vector3.ZERO, 0.1)
		_flash(Color("ff9f1c"), 3.0))
	_after(0.56, func() -> void:
		_fire()
		_word("BLAST OFF!", Color("ff7a12"), Vector3(0.0, 1.0, 0.0), 70))


func _solar_orb() -> void:
	var above := _src + Vector3(0.0, 1.7, 0.0)
	var ball := _power_charge(above, Color("ff7a12"), 0.34, 0.55)
	_fly(ball, above, Vector3(0.0, 0.1, 0.0), 0.15, 0.0, 0.55)
	_trail_flames(ball)
	_after(0.7, func() -> void:
		ball.queue_free()
		_strength *= 1.25
		_fire()
		_ground_ring(Color("ff7a12"), 3.0, "glow_ring")
		var scorch := _decal("crack", Color(0.15, 0.1, 0.08, 0.9), Vector3(0.0, -position.y + 0.04, 0.0))
		scorch.scale = Vector3(1.6, 1.0, 1.6)
		_word("SOLAR SLAM!", Color("ff7a12"), Vector3(0.0, 1.1, 0.0), 70))


func _energy_disc() -> void:
	var disc := PropKit.model("energy_disc", [
		PropKit.pt("ff4f8b|g2.2", ShapeKit.cylinder(0.17, 0.17, 0.018, 24), Vector3.ZERO, Vector3.ZERO, 0.0),
		PropKit.pt("ffffff|g2.0", ShapeKit.cylinder(0.08, 0.08, 0.022, 16), Vector3.ZERO, Vector3.ZERO, 0.0),
		PropKit.pt("ffd1e3|g1.6", ShapeKit.torus(0.16, 0.19, 24, 5), Vector3.ZERO, Vector3.ZERO, 0.0),
	])
	add_child(disc)
	disc.scale = Vector3.ONE * PROP_SCALE
	disc.position = _src + Vector3(0.0, 0.95, 0.0)
	disc.visible = false
	_after(0.06, func() -> void: disc.visible = true)
	create_tween().tween_property(disc, "rotation:y", TAU * 6.0, 1.0)
	_fly(disc, _src + Vector3(0.0, 0.95, 0.0), Vector3(0.0, 0.3, 0.0), 0.2, 0.15, 0.3)
	_after(0.5, func() -> void:
		var across := _toward().cross(Vector3.UP).normalized()
		_streak(-across * 0.55 + Vector3(0.0, 0.3, 0.0), across * 0.55 + Vector3(0.0, 0.3, 0.0), 0.16, Color("ff4f8b"), 0.3)
		_burst("sparkle", true, 20, 0.5, 0.2, [Color("ffffff"), Color("ffd1e3"), Color("ff4f8b")], 1.8, 3.6, Vector3(0, -2.0, 0), 0.1)
		_flash(Color("ff4f8b"), 2.4)
		_word("SLICE!", Color("ff4f8b"), Vector3(0.0, 1.0, 0.0), 72)
		_fly(disc, Vector3(0.0, 0.3, 0.0), Vector3(0.0, 0.6, 0.0) + _toward() * 2.4, 0.3, 0.1)
		_after(0.3, disc.queue_free))


func _rapid_barrage() -> void:
	var hand := _src + Vector3(0.0, 0.62, 0.0) + _toward() * 0.25
	for i in 10:
		_after(0.1 + i * 0.045, _barrage_shot.bind(hand, i))
	_after(0.6, func() -> void:
		_fire()
		_word("x100!", Color("e63946"), Vector3(0.0, 1.0, 0.0), 78))


func _barrage_shot(hand: Vector3, index: int) -> void:
	var shot := _glow_ball(Color("ffcf3f") if index % 2 == 0 else Color("ffffff"), 0.07)
	var hit := Vector3(randf_range(-0.2, 0.2), randf_range(0.15, 0.55), randf_range(-0.2, 0.2))
	_fly(shot, hand, hit, 0.1, 0.05)
	_after(0.1, func() -> void:
		shot.queue_free()
		var pop := _burst("star", false, 5, 0.3, 0.12, [Color("ffffff"), Color("ffcf3f")], 0.8, 1.6, Vector3.ZERO, 0.04)
		pop.position = hit)


## Power gathering at `at`: a glowing orb swells to `radius` over `grow` seconds while sparks are
## drawn in and a ring closes on it. Returns the orb.
func _power_charge(at: Vector3, color: Color, radius: float, grow: float) -> MeshInstance3D:
	var ball := _glow_ball(color, radius)
	ball.position = at
	ball.scale = Vector3.ONE * 0.05
	create_tween().tween_property(ball, "scale", Vector3.ONE, grow).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var sparks := FxTextures.particles("sparkle", true, 26, grow * 0.6, 0.12)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	sparks.emission_sphere_radius = 0.7
	sparks.gravity = Vector3.ZERO
	sparks.radial_accel_min = -2.0 * 0.7 / pow(grow * 0.6, 2.0)
	sparks.radial_accel_max = sparks.radial_accel_min * 0.9
	sparks.color_ramp = FxTextures.gradient([Color("ffffff"), color])
	sparks.position = at
	sparks.emitting = true
	add_child(sparks)
	_after(grow * 0.5, func() -> void: sparks.emitting = false)
	var ring := MeshInstance3D.new()
	ring.mesh = FxTextures.quad(1.0)
	var m := FxTextures.particle_material("glow_ring", true).duplicate() as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(color, 0.9)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = at
	ring.scale = Vector3.ONE * 2.2
	add_child(ring)
	var t := create_tween()
	t.tween_property(ring, "scale", Vector3.ONE * 0.2, grow).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(ring.queue_free)
	_flash(color, 1.2)
	return ball


## A comic word that pops up over the effect (BANG!, KA-BOOM!...), always on top, then fades.
func _word(text: String, color: Color, at: Vector3, size := 80) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = load(WORD_FONT)
	label.font_size = size
	label.pixel_size = 0.004
	label.modulate = color
	label.outline_modulate = Color("1d1736")
	label.outline_size = 22
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 4
	label.position = at
	add_child(label)
	label.scale = Vector3.ONE * 0.2
	var t := create_tween()
	t.tween_property(label, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.6)
	t.tween_property(label, "modulate:a", 0.0, 0.25)
	t.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.25)  # The ink goes too.
	return label


func _toward() -> Vector3:
	var flat := Vector3(-_src.x, 0.0, -_src.z)
	return flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD


## A prop that pops up above the winner (`height` in prop units), aimed at the loser, and pops
## away after `stay`.
func _prop_on_winner(key: String, parts: Array, height: float, stay: float) -> Node3D:
	var prop := PropKit.model(key, parts)
	add_child(prop)
	prop.position = _src + Vector3(0.0, height * LIFT, 0.0)
	prop.basis = Basis.looking_at(_toward(), Vector3.UP)
	var aim := prop.basis
	prop.scale = Vector3.ONE * 0.01
	var t := create_tween()
	t.tween_method(_scale_basis.bind(prop, aim), 0.01, 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(stay)
	t.tween_method(_scale_basis.bind(prop, aim), 1.0, 0.01, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(prop.hide)
	return prop


func _scale_basis(s: float, node: Node3D, aim: Basis) -> void:
	node.basis = aim.scaled(Vector3.ONE * maxf(s, 0.01) * PROP_SCALE)


## Kicks a prop backwards (away from the loser) at `when`, then settles.
func _recoil(prop: Node3D, when: float) -> void:
	var home := prop.position
	var t := create_tween()
	t.tween_interval(when)
	t.tween_property(prop, "position", home - _toward() * 0.12, 0.05)
	t.tween_property(prop, "position", home, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Moves `node` from `a` to `b` along an arc of height `arc`, nose first, starting after `delay`.
func _fly(node: Node3D, a: Vector3, b: Vector3, duration: float, arc: float, delay := 0.0, tumble := false) -> void:
	node.position = a
	var t := create_tween()
	if delay > 0.0:
		t.tween_interval(delay)
	t.tween_method(_fly_step.bind(node, a, b, arc, not tumble), 0.0, 1.0, duration)
	if tumble:
		create_tween().tween_property(node, "rotation", Vector3(TAU * 1.5, TAU, 0.0), duration + delay)


func _fly_step(k: float, node: Node3D, a: Vector3, b: Vector3, arc: float, face: bool) -> void:
	node.position = a.lerp(b, k) + Vector3.UP * arc * 4.0 * k * (1.0 - k)
	if face:
		var tangent := (b - a) + Vector3.UP * arc * 4.0 * (1.0 - 2.0 * k)
		if tangent.length() > 0.001 and absf(tangent.normalized().dot(Vector3.UP)) < 0.98:
			node.basis = Basis.looking_at(tangent.normalized(), Vector3.UP).scaled(node.basis.get_scale())


## A small glowing ball (fireballs, wormhole orbs, meteors).
func _glow_ball(color: Color, radius: float) -> MeshInstance3D:
	var ball := _sphere(color, radius)
	ball.material_override.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	ball.material_override.albedo_color = Color(color.r * 1.8, color.g * 1.8, color.b * 1.8)
	return ball


func _trail_flames(node: Node3D) -> void:
	var trail := FxTextures.particles("flame", false, 30, 0.4, 0.3)
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.05
	trail.spread = 180.0
	trail.initial_velocity_max = 0.2
	trail.gravity = Vector3(0.0, 0.8, 0.0)
	trail.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	trail.color_ramp = FxTextures.gradient([Color("fff36b"), Color("ff8a1f"), Color("c8341c")])
	trail.emitting = true
	node.add_child(trail)


func _trail_puffs(node: Node3D, color: Color, delay: float) -> void:
	var trail := FxTextures.particles("puff", false, 24, 0.6, 0.24)
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.04
	trail.spread = 180.0
	trail.initial_velocity_max = 0.1
	trail.gravity = Vector3(0.0, 0.3, 0.0)
	trail.color_ramp = FxTextures.gradient([Color(color, 0.9), Color(color, 0.6)])
	trail.emitting = false
	node.add_child(trail)
	_after(delay, func() -> void: trail.emitting = true)


## A flat decal on the board under the effect (cracks, rings, shadows). `at` is effect-local.
func _decal(shape: String, color: Color, at: Vector3) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	d.mesh = plane
	d.material_override = FxTextures.decal_material(shape, color, false)
	d.position = at
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(d)
	return d


func _dust_puff(at: Vector3, size: float) -> void:
	var p := _burst("puff", false, 8, 0.7, 0.35 * size, [Color("e8dcc8", 0.0), Color("d8c8a8", 0.85), Color("c8b088", 0.0)], 0.4, 0.9, Vector3(0, 0.3, 0), 0.1)
	p.position = at


## A bright line from `a` to `b` (dashes, slashes, rays), fading out quickly once shown.
func _streak(a: Vector3, b: Vector3, width: float, color: Color, hold := 0.3) -> MeshInstance3D:
	var line := MeshInstance3D.new()
	var q := QuadMesh.new()
	var length := (b - a).length()
	q.size = Vector2(width, maxf(length, 0.01))
	line.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = FxTextures.texture("streak")
	m.albedo_color = color
	m.render_priority = 3
	line.material_override = m
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	# Lay the quad's long (Y) axis along a→b, facing up so it reads from the play camera.
	var axis := (b - a).normalized() if length > 0.001 else Vector3.FORWARD
	var side := axis.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var normal := side.cross(axis).normalized()
	line.basis = Basis(side, axis, normal)
	line.position = (a + b) * 0.5
	var t := create_tween()
	t.tween_interval(hold)
	t.tween_property(m, "albedo_color:a", 0.0, 0.2)
	return line


func _after(seconds: float, callback: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(callback)


## Quickly fades words already said (a build-up word giving way to the punchline).
func _hush(words: Array) -> void:
	for word: Variant in words:
		if is_instance_valid(word):
			var t := create_tween().set_parallel()
			t.tween_property(word, "modulate:a", 0.0, 0.08)
			t.tween_property(word, "outline_modulate:a", 0.0, 0.08)


# --- More action kills (content wave 3) ---------------------------------------------------------
# Each has its own prop and its own way of taking the loser down. They build from PropKit toons,
# FxTextures particles, decals and streaks only (the shaders the kills already use), add no lights,
# and finish inside ACTION_LIFETIME.

func _tsinelas() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var slipper := PropKit.model("kill_tsinelas", _tsinelas_parts())
	slipper.scale = Vector3.ONE * PROP_SCALE
	holder.add_child(slipper)
	holder.visible = false
	_after(0.06, func() -> void: holder.visible = true)
	_fly(holder, _src + Vector3(0.0, 0.55, 0.0), Vector3(0.0, 0.1, 0.0), 0.24, 0.45, 0.06)
	create_tween().tween_property(slipper, "rotation:y", -TAU * 2.5, 0.3)
	_after(0.3, func() -> void:
		_word("PAK!", Color("ffd23f"), Vector3(0.0, 0.92, 0.0), 100)
		_burst("star", false, 12, 0.6, 0.2, [Color("fff1b0"), Color("ffd24a"), Color("ff9f1c")], 1.5, 3.0, Vector3(0, -3.0, 0), 0.1)
		_ground_ring(Color("ff9f1c"), 1.8)
		# The slipper bounces back toward its thrower, still spinning.
		var t := create_tween()
		t.tween_property(holder, "position", _src * 0.3 + Vector3(0.0, 1.25, 0.0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(slipper, "rotation", Vector3(TAU * 1.5, -TAU * 4.0, 0.0), 0.4)
		t.tween_property(holder, "scale", Vector3.ONE * 0.01, 0.15))


## A rubber slipper: a blue sole with a white footbed and a red V strap, toe forward (-Z).
static func _tsinelas_parts() -> Array:
	var flat := Vector3(PI / 2.0, 0.0, 0.0)
	var parts := [
		PropKit.pt("2f6bd8", ShapeKit.box(Vector3(0.15, 0.36, 0.035), 0.07, 0.012), Vector3.ZERO, flat),
		PropKit.pt("ffffff", ShapeKit.box(Vector3(0.125, 0.33, 0.012), 0.06, 0.004), Vector3(0.0, 0.022, 0.0), flat, 0.0),
		PropKit.pt("e8344e", ShapeKit.sphere(0.02), Vector3(0.0, 0.04, -0.1), Vector3.ZERO, 0.008),
	]
	for side: float in [-1.0, 1.0]:
		var d := Vector3(0.065 * side, 0.0, 0.14)
		parts.append(PropKit.pt("e8344e", ShapeKit.capsule(0.017, d.length() + 0.03, 8), Vector3(0.0325 * side, 0.048, -0.03),
			Vector3(PI / 2.0, atan2(d.x, d.z), 0.0), 0.008))
	return parts


func _jeepney_rush() -> void:
	var jeep := EntranceStyles._jeepney()
	add_child(jeep)
	jeep.visible = false
	var toward := _toward()
	var g := Vector3(0.0, -position.y + 0.02, 0.0)
	var back := Vector3(_src.x, 0.0, _src.z)
	# Along the floor from behind the winner, a hop clean over it, a bump into the loser, then away.
	var path := [back - toward * 2.4 + g, back - toward * 0.6 + g, -toward * 0.32 + g, toward * 3.0 + g]
	var exhaust := FxTextures.particles("puff", false, 18, 0.5, 0.55)
	exhaust.local_coords = false
	exhaust.position = Vector3(-1.08, 0.24, 0.2)
	exhaust.direction = Vector3(-1.0, 0.4, 0.0)
	exhaust.spread = 25.0
	exhaust.initial_velocity_min = 0.3
	exhaust.initial_velocity_max = 0.7
	exhaust.gravity = Vector3(0.0, 0.6, 0.0)
	exhaust.color_ramp = FxTextures.gradient([Color("eeeae2", 0.9), Color("bdb5ac", 0.6)])
	exhaust.emitting = true
	jeep.add_child(exhaust)
	var t := create_tween()
	t.tween_callback(jeep.show)
	t.tween_method(_drive_step.bind(jeep, path), 0.0, 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_method(_drive_step.bind(jeep, path), 1.0, 2.0, 0.2)
	t.tween_method(_drive_step.bind(jeep, path), 2.0, 3.0, 0.5)
	t.tween_callback(jeep.hide)
	var beep := _word("BEEP BEEP!", Color("ffd23f"), back + Vector3(0.0, 0.85, 0.0), 64)
	_after(0.45, func() -> void:
		_hush([beep])  # The honk gives way to the stop.
		_word("PARA!", Color("ff4f5a"), Vector3(0.0, 0.92, 0.0), 96)
		_burst("star", false, 12, 0.7, 0.2, [Color("fff1b0"), Color("ffd24a"), Color("ff9f1c")], 1.4, 2.8, Vector3(0, -3.0, 0), 0.15)
		_dust_puff(g, 1.3)
		_ground_ring(Color("ffd23f"), 2.2))


## Drives a jeepney along `path`: u 0..1 along the floor, 1..2 a hop over the winner, 2..3 on and away.
func _drive_step(u: float, node: Node3D, path: Array) -> void:
	var leg := clampi(int(u), 0, 2)
	var k := u - leg
	var a: Vector3 = path[leg]
	var b: Vector3 = path[leg + 1]
	var pos := a.lerp(b, k)
	var dir := b - a
	if leg == 1:
		pos.y += 0.95 * 4.0 * k * (1.0 - k)
		dir.y = 0.95 * 4.0 * (1.0 - 2.0 * k) * 0.45
	else:
		dir.y = 0.0
		pos.y += absf(sin(u * 26.0)) * 0.025
	var size := 0.46 * clampf((3.0 - u) * 4.0, 0.01, 1.0)
	node.position = pos
	if dir.length() > 0.001:
		node.basis = (_look(dir.normalized()) * Basis(Vector3.UP, PI / 2.0)).scaled(Vector3.ONE * size)


func _tinikling() -> void:
	var across := _across()
	var g := -position.y + 0.06
	for side: float in [-1.0, 1.0]:
		var pole := PropKit.model("kill_bamboo_pole", _bamboo_parts())
		add_child(pole)
		pole.basis = Basis.looking_at(_toward(), Vector3.UP)
		var apart := across * side * 0.62 + Vector3(0.0, g, 0.0)
		pole.position = apart
		_pop_in(pole, 0.0, Vector3.ONE, 0.1)
		# Tap... tap... CLAP! on the drum beats (0, 0.25, 0.5).
		var t := create_tween()
		t.tween_interval(0.12)
		t.tween_property(pole, "position:y", g + 0.14, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(pole, "position:y", g, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_interval(0.05)
		t.tween_property(pole, "position", across * side * 0.5 + Vector3(0.0, g + 0.22, 0.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(pole, "position", across * side * 0.07 + Vector3(0.0, g + 0.22, 0.0), 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		t.tween_interval(0.22)
		t.tween_property(pole, "position", apart + across * side * 0.1, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(pole, "scale", Vector3.ONE * 0.01, 0.16).set_delay(0.12)
		for beat: float in [0.0, 0.25]:
			_after(beat + 0.01, _dust_puff.bind(apart + Vector3(0.0, -0.03, 0.0), 0.6))
	_after(0.5, func() -> void:
		_word("CLAP!", Color("ffd23f"), Vector3(0.0, 0.92, 0.0), 96)
		var notes := _burst("note", false, 10, 1.1, 0.24, [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f")], 0.8, 1.6, Vector3(0, 0.6, 0), 0.2)
		notes.color_initial_ramp = FxTextures.gradient([Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff")], false)
		_burst("square", false, 14, 0.7, 0.08, [Color("c8d880"), Color("8fbf4a"), Color("5f8a2a")], 1.0, 2.2, Vector3(0, -6.0, 0), 0.1))


## A bamboo pole along -Z with darker nodes.
static func _bamboo_parts() -> Array:
	var along := Vector3(PI / 2.0, 0.0, 0.0)
	var parts := [PropKit.pt("8fbf4a", ShapeKit.cylinder(0.045, 0.045, 1.8, 12), Vector3.ZERO, along, 0.012)]
	for z: float in [-0.66, -0.22, 0.22, 0.66]:
		parts.append(PropKit.pt("5f8a2a", ShapeKit.torus(0.04, 0.055, 12, 4), Vector3(0.0, 0.0, z), along, 0.0))
	return parts


func _bowling() -> void:
	var toward := _toward()
	var across := _across()
	var g := -position.y + 0.025
	# The loser is the head pin: five more pop up in a triangle behind it.
	var spots := [toward * 0.32 + across * 0.22, toward * 0.32 - across * 0.22, toward * 0.64, toward * 0.64 + across * 0.44, toward * 0.64 - across * 0.44]
	for i in spots.size():
		var pin := PropKit.model("kill_bowling_pin", _pin_parts())
		add_child(pin)
		var spot: Vector3 = spots[i] + Vector3(0.0, g, 0.0)
		pin.position = spot
		_pop_in(pin, 0.02 + i * 0.03, Vector3.ONE * 1.35, 0.14)
		var out: Vector3 = (spots[i] as Vector3).normalized() * 1.1 + toward * 0.9
		_after(0.42 + i * 0.02, _fly.bind(pin, spot, spot + out + Vector3(0.0, -0.1, 0.0), 0.5, 0.7, 0.0, true))
		_pop_out(pin, 0.85 + i * 0.02)
	var holder := Node3D.new()
	add_child(holder)
	var side := _near_side()
	var back := Vector3(_src.x, 0.0, _src.z)
	var ball := PropKit.model("kill_bowling_ball", [
		PropKit.pt("3a2fb8", ShapeKit.sphere(0.12, -1.0, 20), Vector3.ZERO),
		PropKit.pt("6f5cff", ShapeKit.sphere(0.05, -1.0, 10), Vector3(0.05, -0.06, 0.08), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.022), Vector3(0.0, 0.07, -0.096), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.02), Vector3(-0.035, 0.1, -0.06), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.02), Vector3(0.035, 0.1, -0.06), Vector3.ZERO, 0.0),
	])
	holder.add_child(ball)
	holder.scale = Vector3.ONE * PROP_SCALE
	var radius := 0.12 * PROP_SCALE
	var up := Vector3(0.0, g + radius, 0.0)
	var lane := [back - toward * 1.5 + side * 0.62 + up, back + toward * 0.05 + side * 0.62 + up, -toward * 0.12 + side * 0.24 + up, toward * 2.2 - side * 0.2 + up]
	holder.position = lane[0]
	_pop_in(holder, 0.0, Vector3.ONE * PROP_SCALE, 0.08)
	var t := create_tween()
	t.tween_interval(0.04)
	t.tween_property(holder, "position", lane[1], 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(holder, "position", lane[2], 0.14)
	t.tween_property(holder, "position", lane[3], 0.5)
	t.parallel().tween_property(holder, "scale", Vector3.ONE * 0.01, 0.2).set_delay(0.3)
	t.tween_callback(holder.hide)
	var spin := create_tween()
	spin.tween_method(func(a: float) -> void: ball.basis = Basis(across, a), 0.0, -18.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_after(0.4, func() -> void:
		_word("STRIKE!", Color("ffd23f"), Vector3(0.0, 0.92, 0.0), 96)
		_burst("star", false, 14, 0.7, 0.2, [Color("ffffff"), Color("ffd24a"), Color("ff4f5a")], 1.5, 3.0, Vector3(0, -3.0, 0), 0.15)
		_ground_ring(Color("6f5cff"), 2.2))


## A white bowling pin with two red neck stripes.
static func _pin_parts() -> Array:
	var profile := PackedVector2Array([Vector2(0.045, 0.0), Vector2(0.068, 0.05), Vector2(0.075, 0.11), Vector2(0.056, 0.18),
		Vector2(0.032, 0.23), Vector2(0.033, 0.27), Vector2(0.045, 0.31), Vector2(0.04, 0.35), Vector2(0.0, 0.37)])
	return [
		PropKit.pt("f6f4ee", ShapeKit.lathe(profile, 16), Vector3.ZERO, Vector3.ZERO, 0.012),
		PropKit.pt("e8344e", ShapeKit.torus(0.029, 0.039, 14, 4), Vector3(0.0, 0.215, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("e8344e", ShapeKit.torus(0.031, 0.041, 14, 4), Vector3(0.0, 0.245, 0.0), Vector3.ZERO, 0.0),
	]


func _snap_trap() -> void:
	var g := -position.y + 0.03
	var toward := _toward()
	var across := _across()
	var crack := _decal("crack", Color(0.2, 0.14, 0.06, 0.9), Vector3(0.0, g + 0.005, 0.0))
	crack.scale = Vector3(1.6, 1.0, 1.6)
	_dust_puff(Vector3(0.0, g, 0.0), 1.0)
	var plant := Node3D.new()
	add_child(plant)
	plant.basis = Basis(across, Vector3.UP, -toward)  # Hinges run across, so the jaws open toward and away from the winner.
	plant.position = Vector3(0.0, g - 1.1, 0.0)
	plant.add_child(PropKit.model("kill_flytrap_base", [
		PropKit.pt("3f9a3a", ShapeKit.cylinder(0.08, 0.1, 0.5, 10), Vector3(0.0, -0.22, 0.0)),
		PropKit.pt("5fc84a", ShapeKit.sphere(0.22, 0.05, 12), Vector3(0.36, 0.0, 0.0), Vector3(0.0, 0.0, 0.0), 0.012),
		PropKit.pt("5fc84a", ShapeKit.sphere(0.22, 0.05, 12), Vector3(-0.18, 0.0, 0.31), Vector3.ZERO, 0.012),
		PropKit.pt("5fc84a", ShapeKit.sphere(0.22, 0.05, 12), Vector3(-0.18, 0.0, -0.31), Vector3.ZERO, 0.012),
	]))
	var jaws: Array[Node3D] = []
	for i in 2:
		var hinge := Node3D.new()
		hinge.rotation = Vector3(1.05, PI * i, 0.0)
		plant.add_child(hinge)
		var jaw := PropKit.model("kill_flytrap_jaw", _jaw_parts())
		jaw.position = Vector3(0.0, 0.0, 0.1)
		jaw.scale = Vector3(1.0, 1.0, 0.55)
		hinge.add_child(jaw)
		jaws.append(hinge)
	plant.scale = Vector3.ONE * 1.25
	var rise := create_tween()
	rise.tween_property(plant, "position:y", g, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_interval(0.62)
	rise.tween_property(plant, "position:y", g - 1.3, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	rise.tween_callback(plant.hide)
	for hinge: Node3D in jaws:
		var t := create_tween()
		t.tween_interval(0.22)
		for k in 2:
			t.tween_property(hinge, "rotation:x", 0.88, 0.07)
			t.tween_property(hinge, "rotation:x", 1.08, 0.07)
		t.tween_property(hinge, "rotation:x", 0.0, 0.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	var chew := create_tween()
	chew.tween_interval(0.56)
	for k in 2:
		chew.tween_property(plant, "scale", Vector3(1.4, 1.1, 1.4), 0.07)
		chew.tween_property(plant, "scale", Vector3(1.15, 1.35, 1.15), 0.07)
	chew.tween_property(plant, "scale", Vector3.ONE * 1.25, 0.06)
	_after(0.55, func() -> void:
		_word("CHOMP!", Color("7dff5a"), Vector3(0.0, 0.92, 0.0), 96)
		_burst("leaf", false, 12, 0.8, 0.18, [Color("8ad06a"), Color("5fc84a"), Color("3f9a3a")], 1.2, 2.4, Vector3(0, -4.0, 0), 0.25))
	create_tween().tween_property(crack.material_override, "albedo_color:a", 0.0, 0.3).set_delay(1.1)


## One flytrap jaw on its hinge (the origin): a green cup bulging out along +Z with a pink inside
## facing -Z and white bristles round its rim.
static func _jaw_parts() -> Array:
	var parts := [
		PropKit.pt("4caf50", ShapeKit.sphere(0.36, 0.7, 20), Vector3(0.0, 0.3, 0.06)),
		PropKit.pt("ff6f9f", ShapeKit.sphere(0.3, 0.58, 18), Vector3(0.0, 0.32, -0.04), Vector3.ZERO, 0.0),
	]
	for k in 7:
		var a := lerpf(-1.25, 1.25, k / 6.0)
		parts.append(PropKit.pt("ffffff", ShapeKit.cone(0.025, 0.14, 6), Vector3(sin(a) * 0.33, 0.3 + cos(a) * 0.33, -0.06), Vector3(-PI / 2.0 + 0.4, 0.0, -a * 0.6), 0.008))
	return parts


func _scarab_swarm() -> void:
	var g := -position.y + 0.07
	for i in 9:
		var bug := PropKit.model("kill_scarab", [
			PropKit.pt("1f8a7a", ShapeKit.sphere(0.075, 0.07, 14), Vector3.ZERO),
			PropKit.pt("e8b850", ShapeKit.box(Vector3(0.012, 0.13, 0.02), 0.005, 0.002), Vector3(0.0, 0.032, 0.0), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
			PropKit.pt("135a50", ShapeKit.sphere(0.035, 0.04, 10), Vector3(0.0, 0.005, -0.085)),
			PropKit.pt("e8b850", ShapeKit.cone(0.012, 0.05, 6), Vector3(0.025, 0.005, -0.12), Vector3(-PI / 2.0, 0.0, -0.3), 0.0),
			PropKit.pt("e8b850", ShapeKit.cone(0.012, 0.05, 6), Vector3(-0.025, 0.005, -0.12), Vector3(-PI / 2.0, 0.0, 0.3), 0.0),
		])
		add_child(bug)
		bug.scale = Vector3.ONE * 1.6
		bug.visible = false
		var start := _src + Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.35, 0.35))
		start.y = g
		var t := create_tween()
		t.tween_interval(i * 0.025)
		t.tween_callback(bug.show)
		t.tween_method(_scarab_step.bind(bug, start, TAU * i / 9.0, g), 0.0, 1.25, 1.25)
		t.tween_callback(bug.hide)
	_after(0.32, func() -> void:
		var sand := _burst("dot", false, 22, 0.8, 0.1, [Color("f0d098"), Color("d8b070"), Color("b8884a")], 0.8, 1.8, Vector3(0, -3.0, 0), 0.3)
		sand.position.y = g)
	_after(0.6, func() -> void:
		_word("SWARMED!", Color("e8b850"), Vector3(0.0, 0.92, 0.0), 80)
		_burst("sparkle", true, 14, 0.7, 0.18, [Color("fff6c8"), Color("ffd24a"), Color("e8b850")], 1.0, 2.0, Vector3.ZERO, 0.3))


## Scarab `bug` at time `s`: it scuttles over from the winner, swirls up round the loser, then
## flies off into the sky.
func _scarab_step(s: float, bug: Node3D, start: Vector3, phase: float, g: float) -> void:
	var pos := _scarab_at(s, start, phase, g)
	var ahead := _scarab_at(s + 0.02, start, phase, g)
	bug.position = pos
	var dir := ahead - pos
	if dir.length() > 0.0005 and absf(dir.normalized().dot(Vector3.UP)) < 0.97:
		bug.basis = Basis.looking_at(dir.normalized(), Vector3.UP).scaled(Vector3.ONE * 1.6 * clampf((1.25 - s) * 6.0, 0.01, 1.0))


func _scarab_at(s: float, start: Vector3, phase: float, g: float) -> Vector3:
	var ring := Vector3(cos(phase), 0.0, sin(phase))
	if s < 0.35:
		var k := s / 0.35
		return start.lerp(ring * 0.45 + Vector3(0.0, g, 0.0), k) + Vector3(0.0, sin(k * PI) * 0.12, 0.0)
	if s < 0.95:
		var k := (s - 0.35) / 0.6
		var a := phase + k * 6.0
		return Vector3(cos(a), 0.0, sin(a)) * lerpf(0.45, 0.25, k) + Vector3(0.0, g + k * 0.85, 0.0)
	var end_a := phase + 6.0
	var from := Vector3(cos(end_a), 0.0, sin(end_a)) * 0.25 + Vector3(0.0, g + 0.85, 0.0)
	var k := (s - 0.95) / 0.3
	return from + (Vector3(cos(end_a), 0.0, sin(end_a)) * 1.2 + Vector3(0.0, 1.4, 0.0)) * k


func _volcano_pop() -> void:
	var g := -position.y + 0.02
	var cone := PropKit.model("kill_volcano", [
		PropKit.pt("8a5a3a", ShapeKit.lathe(PackedVector2Array([Vector2(0.56, 0.0), Vector2(0.47, 0.09), Vector2(0.31, 0.26), Vector2(0.24, 0.34), Vector2(0.2, 0.345)]), 24), Vector3.ZERO),
		PropKit.pt("6a4430", ShapeKit.sphere(0.07, 0.08, 8), Vector3(0.4, 0.06, 0.18), Vector3.ZERO, 0.01),
		PropKit.pt("6a4430", ShapeKit.sphere(0.06, 0.07, 8), Vector3(-0.3, 0.12, -0.25), Vector3.ZERO, 0.01),
		PropKit.pt("ff7a1a|g1.6", ShapeKit.cylinder(0.205, 0.205, 0.03, 20), Vector3(0.0, 0.35, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ffb020|g1.4", ShapeKit.capsule(0.032, 0.2, 8), Vector3(0.28, 0.24, 0.0), Vector3(0.0, 0.0, 0.85), 0.0),
		PropKit.pt("ffb020|g1.4", ShapeKit.capsule(0.03, 0.16, 8), Vector3(-0.17, 0.25, 0.2), Vector3(0.75, 0.0, 0.55), 0.0),
		PropKit.pt("ffb020|g1.4", ShapeKit.capsule(0.03, 0.16, 8), Vector3(-0.12, 0.24, -0.24), Vector3(-0.8, 0.0, 0.35), 0.0),
	])
	add_child(cone)
	var home := _toward() * 0.12
	cone.scale = Vector3.ONE * 1.15
	cone.position = home + Vector3(0.0, g - 0.8, 0.0)
	var t := create_tween()
	t.tween_property(cone, "position:y", g, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 5:
		t.tween_property(cone, "position", home + Vector3(0.035 * (1.0 if k % 2 == 0 else -1.0), g, 0.0), 0.04)
	t.tween_property(cone, "position", home + Vector3(0.0, g, 0.0), 0.03)
	t.tween_property(cone, "scale", Vector3(1.3, 1.0, 1.3), 0.05)
	t.tween_property(cone, "scale", Vector3.ONE * 1.15, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.45)
	t.tween_property(cone, "position:y", g - 0.9, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(cone.hide)
	_after(0.38, func() -> void:
		_fire()
		var lava := _burst("dot", false, 22, 1.0, 0.15, [Color("fff36b"), Color("ff8a1f"), Color("e8341c"), Color("6a2a1a")], 2.8, 4.6, Vector3(0, -9.0, 0), 0.15)
		lava.spread = 32.0
		lava.position = home + Vector3(0.0, g + 0.42, 0.0)
		var column := _burst("flame", true, 18, 0.6, 0.38, [Color("fff6c8"), Color("ffb020"), Color("ff4a1a")], 2.0, 3.4, Vector3(0, 1.0, 0), 0.1)
		column.spread = 12.0
		column.position = home + Vector3(0.0, g + 0.38, 0.0)
		_word("ERUPT!", Color("ff8a1f"), Vector3(0.0, 0.92, 0.0), 96))


func _snowball_roll() -> void:
	var toward := _toward()
	var across := _across()
	var g := -position.y + 0.02
	var holder := Node3D.new()
	add_child(holder)
	var ball := PropKit.model("kill_snowball", [
		PropKit.pt("f4fbff", ShapeKit.sphere(0.2, -1.0, 18), Vector3.ZERO),
		PropKit.pt("dceeff", ShapeKit.sphere(0.075, -1.0, 10), Vector3(0.12, 0.1, 0.09), Vector3.ZERO, 0.0),
		PropKit.pt("dceeff", ShapeKit.sphere(0.06, -1.0, 10), Vector3(-0.1, -0.04, 0.14), Vector3.ZERO, 0.0),
		PropKit.pt("ffffff", ShapeKit.sphere(0.07, -1.0, 10), Vector3(0.02, 0.15, -0.12), Vector3.ZERO, 0.0),
	])
	holder.add_child(ball)
	var trail := FxTextures.particles("puff", false, 20, 0.6, 0.35)
	trail.local_coords = false
	trail.direction = Vector3.UP
	trail.spread = 60.0
	trail.initial_velocity_max = 0.4
	trail.gravity = Vector3(0.0, -0.4, 0.0)
	trail.color_ramp = FxTextures.gradient([Color("ffffff", 0.9), Color("e2f2ff", 0.6)])
	trail.position = Vector3(0.0, g, 0.0)
	trail.emitting = true
	add_child(trail)
	var side := _near_side()
	var back := Vector3(_src.x, 0.0, _src.z)
	var lane := [back - toward * 1.2 + side * 0.42, back + toward * 0.2 + side * 0.5, -toward * 0.16 + side * 0.18]
	var roll := func(k: float) -> void:
		var size := lerpf(0.75, 1.6, k)
		var radius := 0.2 * size
		var on: Vector3 = (lane[0] as Vector3) * pow(1.0 - k, 2.0) + (lane[1] as Vector3) * 2.0 * (1.0 - k) * k + (lane[2] as Vector3) * k * k
		holder.position = on + Vector3(0.0, g + radius, 0.0)
		holder.scale = Vector3.ONE * size
		ball.basis = Basis(across, -k * 9.0)
		trail.position = holder.position - toward * radius + Vector3(0.0, -radius * 0.8, 0.0)
	holder.visible = false
	var t := create_tween()
	t.tween_interval(0.04)
	t.tween_callback(holder.show)
	t.tween_method(roll, 0.0, 1.0, 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		trail.emitting = false
		holder.visible = false
		_word("POOF!", Color("dff3ff"), Vector3(0.0, 0.92, 0.0), 96)
		_burst("snowflake", false, 16, 1.0, 0.2, [Color("ffffff"), Color("e2f2ff"), Color("9ccfff")], 1.2, 2.6, Vector3(0, -2.0, 0), 0.25)
		_burst("dot", false, 26, 0.8, 0.12, [Color("ffffff"), Color("e8f4ff"), Color("c8e0ff")], 1.8, 3.2, Vector3(0, -7.0, 0), 0.25)
		var drift := _decal("puff", Color(1.0, 1.0, 1.0, 0.9), Vector3(0.0, g + 0.006, 0.0))
		drift.scale = Vector3(1.5, 1.0, 1.5)
		create_tween().tween_property(drift.material_override, "albedo_color:a", 0.0, 0.5).set_delay(0.6))


func _laser_grid() -> void:
	var g := -position.y + 0.02
	# A security drone hovers over the loser and boxes it in with laser beams, then one beam slices.
	var drone := PropKit.model("kill_laser_drone", [
		PropKit.pt("2a2d40", ShapeKit.cylinder(0.2, 0.14, 0.08, 20), Vector3.ZERO),
		PropKit.pt("2ef6ff|g1.8", ShapeKit.torus(0.17, 0.21, 24, 4), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("4a4f5e", ShapeKit.sphere(0.1, 0.12, 14), Vector3(0.0, 0.05, 0.0)),
		PropKit.pt("ff2bd6|g2.0", ShapeKit.sphere(0.05, -1.0, 12), Vector3(0.0, -0.05, 0.0), Vector3.ZERO, 0.008),
		PropKit.pt("2a2d40", ShapeKit.box(Vector3(0.36, 0.03, 0.04), 0.01, 0.004), Vector3(0.0, 0.03, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("2a2d40", ShapeKit.box(Vector3(0.04, 0.03, 0.36), 0.01, 0.004), Vector3(0.0, 0.03, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
	])
	add_child(drone)
	var eye := Vector3(0.0, 0.62, 0.0)
	drone.position = eye + Vector3(0.0, 0.08, 0.0)
	_pop_in(drone, 0.0, Vector3.ONE * 1.4, 0.1)
	var spin := create_tween()
	spin.tween_property(drone, "rotation:y", TAU * 1.5, 0.9)
	var leave := create_tween()
	leave.tween_interval(0.75)
	leave.tween_property(drone, "position", eye + Vector3(0.0, 1.6, 0.0) + _toward() * 0.6, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	leave.parallel().tween_property(drone, "scale", Vector3.ONE * 0.01, 0.3)
	leave.tween_callback(drone.hide)
	# Red beams fan down round the loser, three flashes, a little tighter each time.
	for k in 3:
		var reach := 0.62 - k * 0.1
		for b in 6:
			var a := TAU * b / 6.0 + k * 0.5
			_after(0.06 + k * 0.07, _ray.bind(eye, Vector3(cos(a) * reach, g + 0.02, sin(a) * reach), 0.05, Color("ff3d5a"), 0.06))
	# The cutting beam runs across the view and sweeps down through the loser.
	var lateral := _camera_dir().cross(Vector3.UP).normalized()
	_after(0.2, func() -> void:
		var glow := _ray(-lateral * 0.7 + Vector3(0.0, g + 0.85, 0.0), lateral * 0.7 + Vector3(0.0, g + 0.85, 0.0), 0.24, Color(1.0, 0.3, 0.85, 0.75), 0.15)
		var beam := _ray(-lateral * 0.7 + Vector3(0.0, g + 0.85, 0.0), lateral * 0.7 + Vector3(0.0, g + 0.85, 0.0), 0.09, Color("c8fbff"), 0.15)
		for line: MeshInstance3D in [glow, beam]:
			create_tween().tween_property(line, "position:y", g + 0.05, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN))
	_after(0.32, func() -> void:
		_word("SLICED!", Color("2ef6ff"), Vector3(0.0, 0.92, 0.0), 90)
		_burst("sparkle", true, 20, 0.5, 0.18, [Color("ffffff"), Color("9cf6ff"), Color("ff2bd6")], 1.8, 3.4, Vector3(0, -4.0, 0), 0.1)
		_ground_ring(Color("ff2bd6"), 2.0, "glow_ring", true))


func _tesla_coil() -> void:
	_prop_on_winner("kill_tesla_coil", [
		PropKit.pt("4a3a2a", ShapeKit.box(Vector3(0.22, 0.22, 0.06), 0.04, 0.012), Vector3(0.0, 0.03, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("c8743a", ShapeKit.cylinder(0.05, 0.065, 0.26, 14), Vector3(0.0, 0.19, 0.0)),
		PropKit.pt("e8b850", ShapeKit.torus(0.05, 0.078, 16, 4), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("e8b850", ShapeKit.torus(0.047, 0.074, 16, 4), Vector3(0.0, 0.18, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("e8b850", ShapeKit.torus(0.044, 0.07, 16, 4), Vector3(0.0, 0.26, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("e8b850", ShapeKit.cylinder(0.014, 0.014, 0.06, 8), Vector3(0.0, 0.34, 0.0)),
		PropKit.pt("dde4ee", ShapeKit.torus(0.045, 0.11, 18, 6), Vector3(0.0, 0.38, 0.0)),
		PropKit.pt("9cf6ff|g1.4", ShapeKit.sphere(0.035), Vector3(0.0, 0.4, 0.0), Vector3.ZERO, 0.0),
	], 0.22, 0.8)
	var top := _src + Vector3(0.0, 0.22 * LIFT + 0.4 * PROP_SCALE, 0.0)
	var crackle := FxTextures.particles("sparkle", true, 14, 0.25, 0.14)
	crackle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	crackle.emission_sphere_radius = 0.18
	crackle.initial_velocity_max = 0.6
	crackle.gravity = Vector3.ZERO
	crackle.color_ramp = FxTextures.gradient([Color("ffffff"), Color("9cf6ff"), Color("8b5cf6")])
	crackle.position = top
	crackle.emitting = true
	add_child(crackle)
	_after(0.7, func() -> void: crackle.emitting = false)
	for k in 4:
		_after(0.2 + k * 0.1 + (0.05 if k == 3 else 0.0), _arc.bind(top, Vector3(randf_range(-0.1, 0.1), 0.12 + k * 0.04, randf_range(-0.1, 0.1))))
	_after(0.55, func() -> void:
		_word("KRZZT!", Color("9cf6ff"), Vector3(0.0, 0.92, 0.0), 96)
		_burst("sparkle", true, 18, 0.5, 0.2, [Color("ffffff"), Color("9cf6ff"), Color("8b5cf6")], 1.6, 3.2, Vector3(0, -3.0, 0), 0.12)
		var smoke := _burst("puff", false, 8, 1.0, 0.4, [Color("6a6470", 0.0), Color("6a6470", 0.7), Color("4a4450", 0.0)], 0.4, 0.9, Vector3(0, 0.9, 0), 0.15)
		smoke.position.y = 0.1
		_ground_ring(Color("8b5cf6"), 2.0))


## A forked electric arc from `a` to `b`, flickering for a moment.
func _arc(a: Vector3, b: Vector3) -> void:
	var points: Array[Vector3] = [a]
	var side := (b - a).cross(Vector3.UP).normalized()
	for i in range(1, 5):
		points.append(a.lerp(b, i / 5.0) + side * randf_range(-0.16, 0.16) + Vector3(0.0, randf_range(-0.08, 0.08), 0.0))
	points.append(b)
	for i in points.size() - 1:
		_ray(points[i], points[i + 1], 0.22, Color(0.55, 0.8, 1.0, 0.85), 0.05)
		_ray(points[i], points[i + 1], 0.08, Color.WHITE, 0.05)


func _dynamite() -> void:
	var said: Array = []
	var toward := _toward()
	var g := -position.y + 0.02
	var box := _prop_on_winner("kill_plunger", [
		PropKit.pt("a8743a", ShapeKit.box(Vector3(0.24, 0.14, 0.18), 0.03, 0.012), Vector3(0.0, 0.07, 0.0)),
		PropKit.pt("e8344e", ShapeKit.box(Vector3(0.245, 0.04, 0.185), 0.01, 0.004), Vector3(0.0, 0.07, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.06, 0.03, 0.012), 0.008, 0.003), Vector3(0.0, 0.07, -0.096), Vector3.ZERO, 0.0),
	], 0.28, 0.8)
	var handle := PropKit.model("kill_plunger_handle", [
		PropKit.pt("8a8f9e", ShapeKit.cylinder(0.014, 0.014, 0.18, 8), Vector3(0.0, 0.09, 0.0)),
		PropKit.pt("2a2d40", ShapeKit.capsule(0.022, 0.2, 8), Vector3(0.0, 0.18, 0.0), Vector3(0.0, 0.0, PI / 2.0)),
	])
	box.add_child(handle)
	handle.position = Vector3(0.0, 0.12, 0.0)
	var push := create_tween()
	push.tween_interval(0.12)
	push.tween_property(handle, "position:y", 0.02, 0.07).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	# The fuse runs along the floor from the winner to a bundle of dynamite at the loser's feet.
	var side := _near_side()
	var stick := side * 0.44 + toward * 0.05 + Vector3(0.0, g, 0.0)
	var start := Vector3(_src.x, g, _src.z) - toward * 0.75 + side * 0.44
	var length := (start - stick).length()
	var fuse := PropKit.model("kill_fuse", [PropKit.pt("2a1f14", ShapeKit.cylinder(0.024, 0.024, 1.0, 6), Vector3(0.0, 0.0, -0.5), Vector3(PI / 2.0, 0.0, 0.0), 0.0)])
	add_child(fuse)
	fuse.basis = _look((start - stick).normalized())
	fuse.position = stick + Vector3(0.0, 0.012, 0.0)
	fuse.scale = Vector3(1.0, 1.0, length)
	var bundle := PropKit.model("kill_dynamite", [
		PropKit.pt("d62f3a", ShapeKit.cylinder(0.036, 0.036, 0.26, 12), Vector3(-0.038, 0.13, 0.0)),
		PropKit.pt("d62f3a", ShapeKit.cylinder(0.036, 0.036, 0.26, 12), Vector3(0.038, 0.13, 0.0)),
		PropKit.pt("d62f3a", ShapeKit.cylinder(0.036, 0.036, 0.26, 12), Vector3(0.0, 0.13, 0.062)),
		PropKit.pt("1d1736", ShapeKit.torus(0.07, 0.09, 16, 4), Vector3(0.0, 0.17, 0.02), Vector3.ZERO, 0.0),
		PropKit.pt("f2ece2", ShapeKit.cylinder(0.006, 0.006, 0.08, 4), Vector3(0.0, 0.3, 0.02), Vector3(0.0, 0.0, 0.4), 0.0),
	])
	add_child(bundle)
	bundle.position = stick
	_pop_in(bundle, 0.02, Vector3.ONE * 1.5, 0.14)
	var spark := _glow_ball(Color("ffd23f"), 0.07)
	var sparkle := FxTextures.particles("sparkle", true, 30, 0.3, 0.2)
	sparkle.local_coords = false
	sparkle.spread = 180.0
	sparkle.initial_velocity_min = 0.4
	sparkle.initial_velocity_max = 1.0
	sparkle.gravity = Vector3(0.0, -2.0, 0.0)
	sparkle.color_ramp = FxTextures.gradient([Color("ffffff"), Color("ffd23f"), Color("ff6a1a")])
	sparkle.emitting = true
	spark.add_child(sparkle)
	var burn := func(k: float) -> void:
		fuse.scale = Vector3(1.0, 1.0, maxf(length * (1.0 - k), 0.001))
		spark.position = stick.lerp(start, 1.0 - k) + Vector3(0.0, 0.03, 0.0)
	spark.visible = false
	var t := create_tween()
	t.tween_interval(0.16)
	t.tween_callback(spark.show)
	t.tween_method(burn, 0.0, 1.0, 0.32)
	t.tween_callback(func() -> void:
		spark.queue_free()
		fuse.hide()
		bundle.hide()
		_strength *= 1.2
		_fire()
		_hush(said)
		_word("KABOOM!", Color("ffd23f"), Vector3(0.0, 0.92, 0.0), 104)
		var scorch := _decal("crack", Color(0.15, 0.1, 0.08, 0.9), stick + Vector3(0.0, 0.006, 0.0))
		scorch.scale = Vector3(1.5, 1.0, 1.5))
	_after(0.12, func() -> void: said.append(_word("PSSST...", Color("f2ece2"), stick + Vector3(0.0, 0.85, 0.0), 56)))


func _stone_gaze() -> void:
	var g := -position.y + 0.02
	var shield := _held_prop("kill_bronze_shield", [
		PropKit.pt("c8943a", ShapeKit.cylinder(0.2, 0.2, 0.04, 28), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("e8b850", ShapeKit.torus(0.185, 0.22, 28, 5), Vector3(0.0, 0.0, -0.004), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("eef4ff|g0.5", ShapeKit.cylinder(0.115, 0.115, 0.046, 24), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("ffffff|g1.0", ShapeKit.capsule(0.014, 0.12, 6), Vector3(-0.03, 0.04, -0.026), Vector3(0.0, 0.0, -0.7), 0.0),
	], 0.36, 0.7)
	_turn_to_camera(shield, 0.7)
	var eye := _src + Vector3(0.0, 0.36 * LIFT, 0.0) + _toward() * 0.1
	_after(0.16, func() -> void:
		var glint := _burst("sparkle", true, 10, 0.4, 0.3, [Color("ffffff"), Color("fff6c8")], 0.2, 0.6, Vector3.ZERO, 0.05)
		glint.position = eye
		_ray(eye, Vector3(0.0, 0.1, 0.0), 0.24, Color(1.0, 0.95, 0.75, 0.9), 0.18)
		_ray(eye, Vector3(0.0, 0.1, 0.0), 0.08, Color.WHITE, 0.18))
	# Stone creeps up the loser from the floor, then it all crumbles.
	var shell := PropKit.model("kill_stone_shell", [
		PropKit.pt("a39e94", ShapeKit.lathe(PackedVector2Array([Vector2(0.42, 0.0), Vector2(0.44, 0.08), Vector2(0.4, 0.6), Vector2(0.32, 0.72), Vector2(0.0, 0.76)]), 16), Vector3.ZERO),
		PropKit.pt("8a857a", ShapeKit.sphere(0.1, 0.12, 8), Vector3(0.36, 0.2, 0.15), Vector3.ZERO, 0.012),
		PropKit.pt("8a857a", ShapeKit.sphere(0.09, 0.1, 8), Vector3(-0.3, 0.45, -0.22), Vector3.ZERO, 0.012),
		PropKit.pt("8a857a", ShapeKit.sphere(0.08, 0.09, 8), Vector3(-0.18, 0.12, 0.38), Vector3.ZERO, 0.012),
		PropKit.pt("bdb8ae", ShapeKit.sphere(0.07, 0.08, 8), Vector3(0.12, 0.62, 0.2), Vector3.ZERO, 0.012),
	])
	add_child(shell)
	shell.position = Vector3(0.0, g, 0.0)
	shell.scale = Vector3(1.0, 0.01, 1.0)
	var t := create_tween()
	t.tween_interval(0.24)
	t.tween_property(shell, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(shell, "scale", Vector3(1.04, 0.98, 1.04), 0.02)
	t.tween_callback(func() -> void:
		shell.hide()
		_word("CRUMBLE!", Color("e8e4dc"), Vector3(0.0, 0.92, 0.0), 88)
		var rocks := _burst("square", false, 26, 0.9, 0.14, [Color("bdb8ae"), Color("a39e94"), Color("6a665e")], 1.4, 3.0, Vector3(0, -9.0, 0), 0.35)
		rocks.position.y = g + 0.3
		_dust_puff(Vector3(0.0, g, 0.0), 1.5)
		var crack := _decal("crack", Color(0.25, 0.23, 0.2, 0.85), Vector3(0.0, g + 0.006, 0.0))
		crack.scale = Vector3(1.4, 1.0, 1.4))
	var dust := _burst("dot", false, 14, 0.6, 0.08, [Color("d8d2c6"), Color("a39e94")], 0.2, 0.6, Vector3(0, 0.6, 0), 0.4)
	dust.position.y = g + 0.1


func _bakunawa() -> void:
	var g := -position.y + 0.03
	var toward := _toward()
	var across := _across()
	var head := PropKit.model("kill_bakunawa_head", [
		PropKit.pt("3d6bb8", ShapeKit.sphere(0.13, 0.22, 16), Vector3(0.0, 0.02, 0.0)),
		PropKit.pt("3d6bb8", ShapeKit.box(Vector3(0.15, 0.09, 0.22), 0.04, 0.02), Vector3(0.0, -0.01, -0.14)),
		PropKit.pt("2a4f8a", ShapeKit.box(Vector3(0.12, 0.035, 0.18), 0.015, 0.008), Vector3(0.0, -0.075, -0.12), Vector3(0.25, 0.0, 0.0)),
		PropKit.pt("ffd23f|g0.8", ShapeKit.sphere(0.036), Vector3(0.075, 0.07, -0.06), Vector3.ZERO, 0.008),
		PropKit.pt("ffd23f|g0.8", ShapeKit.sphere(0.036), Vector3(-0.075, 0.07, -0.06), Vector3.ZERO, 0.008),
		PropKit.pt("1d1736", ShapeKit.sphere(0.017), Vector3(0.088, 0.075, -0.088), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.017), Vector3(-0.088, 0.075, -0.088), Vector3.ZERO, 0.0),
		PropKit.pt("ffcf3f", ShapeKit.cone(0.03, 0.16, 8), Vector3(0.06, 0.14, 0.08), Vector3(0.7, 0.0, -0.2)),
		PropKit.pt("ffcf3f", ShapeKit.cone(0.03, 0.16, 8), Vector3(-0.06, 0.14, 0.08), Vector3(0.7, 0.0, 0.2)),
		PropKit.pt("ffcf3f", ShapeKit.capsule(0.01, 0.2, 6), Vector3(0.1, -0.02, -0.12), Vector3(PI / 2.0 - 0.3, 0.5, 0.0), 0.0),
		PropKit.pt("ffcf3f", ShapeKit.capsule(0.01, 0.2, 6), Vector3(-0.1, -0.02, -0.12), Vector3(PI / 2.0 - 0.3, -0.5, 0.0), 0.0),
		PropKit.pt("ffffff", ShapeKit.cone(0.014, 0.04, 5), Vector3(0.05, -0.06, -0.22), Vector3(PI, 0.0, 0.0), 0.0),
		PropKit.pt("ffffff", ShapeKit.cone(0.014, 0.04, 5), Vector3(-0.05, -0.06, -0.22), Vector3(PI, 0.0, 0.0), 0.0),
	])
	var body: Array[Node3D] = [head]
	add_child(head)
	for i in 15:
		var parts := [
			PropKit.pt("3d6bb8", ShapeKit.sphere(0.12, -1.0, 14), Vector3.ZERO),
			PropKit.pt("8fd0ff", ShapeKit.sphere(0.085, 0.1, 10), Vector3(0.0, -0.065, 0.0), Vector3.ZERO, 0.0),
		]
		if i % 2 == 0:
			parts.append(PropKit.pt("ffcf3f", ShapeKit.cone(0.045, 0.13, 6), Vector3(0.0, 0.13, 0.03), Vector3(0.5, 0.0, 0.0)))
		var seg := PropKit.model("kill_bakunawa_seg%d" % (i % 2), parts)
		add_child(seg)
		body.append(seg)
	for node: Node3D in body:
		node.visible = false
	# The serpent leaps out of the water behind the loser, arcs over and dives down onto it.
	var t := create_tween()
	t.tween_method(_serpent_step.bind(body, toward, across, g), 0.0, 1.15, 1.15)
	t.tween_callback(func() -> void:
		for node: Node3D in body:
			node.hide())
	_splash(toward * 0.95 + Vector3(0.0, g, 0.0), 0.0, 0.8)
	_after(0.5, func() -> void:
		var pool := _water_disc()
		pool.position = Vector3(0.0, g + 0.004, 0.0)
		pool.scale = Vector3(0.2, 1.0, 0.2)
		var p := create_tween()
		p.tween_property(pool, "scale", Vector3(1.5, 1.0, 1.5), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		p.tween_interval(0.5)
		p.tween_property(pool, "scale", Vector3(0.05, 1.0, 0.05), 0.25)
		p.tween_callback(pool.hide))
	_splash(Vector3(0.0, g, 0.0), 0.55, 1.4)
	_after(0.55, _word.bind("GULP!", Color("8fd0ff"), Vector3(0.0, 0.95, 0.0), 96))


## Places the serpent's head and body at time `s` along its arc (each segment follows the head).
func _serpent_step(s: float, body: Array[Node3D], toward: Vector3, across: Vector3, g: float) -> void:
	var speed := 7.6
	for i in body.size():
		var a := -0.6 + s * speed - (0.0 if i == 0 else 0.1 + i * 0.12)
		var node := body[i]
		var pos := _serpent_at(a, toward, across, g)
		node.visible = a > -0.6 and a < PI + 0.75 and pos.y > g - 0.35
		if not node.visible:
			continue
		var ahead := _serpent_at(a + 0.05, toward, across, g)
		node.position = pos
		var size := 1.9 if i == 0 else 1.55 * (1.0 - i * 0.04)
		var dir := (ahead - pos).normalized()
		if absf(dir.dot(Vector3.UP)) < 0.98:
			node.basis = Basis.looking_at(dir, Vector3.UP).scaled(Vector3.ONE * size)


func _serpent_at(a: float, toward: Vector3, across: Vector3, g: float) -> Vector3:
	return toward * (0.47 + 0.48 * cos(a)) + Vector3(0.0, g + 1.12 * sin(a), 0.0) + across * 0.12 * sin(a * 2.0)


## A burst of sea water at `at` after `delay` seconds.
func _splash(at: Vector3, delay: float, size: float) -> void:
	_after(delay, func() -> void:
		var drops := _burst("dot", false, int(18 * size), 0.8, 0.12, [Color("ffffff"), Color("dff3ff"), Color("6fb6ff")], 1.6 * size, 2.8 * size, Vector3(0, -8.0, 0), 0.2)
		drops.spread = 40.0
		drops.position = at
		var ring := _decal("glow_ring", Color(0.85, 0.95, 1.0, 0.9), at + Vector3(0.0, 0.008, 0.0))
		var t := create_tween()
		t.tween_property(ring, "scale", Vector3(1.6, 1.0, 1.6) * size, 0.4).from(Vector3(0.3, 1.0, 0.3)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(ring.material_override, "albedo_color:a", 0.0, 0.45))


func _rainbow_beam() -> void:
	var g := -position.y + 0.02
	var toward := _toward()
	var span := Vector2(_src.x, _src.z).length()
	var r := span * 0.5 + 0.3
	var colors := ["ff4d6d", "ff9f1c", "ffd23f", "4dd16a", "3d8bff", "9b5cff"]
	var parts: Array = []
	for i in colors.size():
		var rr := r + 0.12 - i * 0.048
		parts.append(PropKit.pt(colors[i] + "|g0.5", ShapeKit.torus(rr - 0.026, rr + 0.026, 48, 5), Vector3.ZERO, Vector3.ZERO, 0.0))
	var arc := PropKit.model("kill_rainbow_%d" % int(round(r * 100.0)), parts)
	add_child(arc)
	# Stood up across the gap between the pieces; its lower half stays hidden under the board.
	var center := _src * 0.5 + Vector3(0.0, g - 1.0, 0.0)
	arc.basis = Basis(toward, _across(), -Vector3.UP * 2.0)
	arc.position = center
	var t := create_tween()
	t.tween_property(arc, "position:y", g, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.62)
	t.tween_property(arc, "position:y", g - 1.2, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(arc.hide)
	var star := _glow_ball(Color("fff6c8"), 0.09)
	star.visible = false
	var trail := FxTextures.particles("star", false, 26, 0.5, 0.16)
	trail.local_coords = false
	trail.initial_velocity_max = 0.2
	trail.gravity = Vector3(0.0, -0.6, 0.0)
	trail.color_initial_ramp = FxTextures.rainbow()
	trail.color_ramp = FxTextures.gradient([Color.WHITE, Color.WHITE])
	trail.emitting = true
	star.add_child(trail)
	var over := acos(clampf(span * 0.5 / r, -1.0, 1.0))  # The arc's angle right above the loser.
	var glide := func(k: float) -> void:
		var a := lerpf(PI, over, k)
		star.position = Vector3(_src.x * 0.5, g, _src.z * 0.5) + toward * r * cos(a) + Vector3(0.0, sin(a) * (r + 0.1) * 2.0, 0.0)
	var s := create_tween()
	s.tween_interval(0.14)
	s.tween_callback(star.show)
	s.tween_method(glide, 0.0, 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	s.tween_property(star, "position", Vector3(0.0, 0.1, 0.0), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	s.tween_callback(func() -> void:
		star.queue_free()
		_word("TWINKLE!", Color("ff8ec0"), Vector3(0.0, 0.92, 0.0), 88)
		var stars := _burst("star", false, 26, 0.9, 0.22, [Color.WHITE, Color.WHITE], 1.5, 3.0, Vector3(0, -2.0, 0), 0.15)
		stars.color_initial_ramp = FxTextures.rainbow()
		_burst("sparkle", true, 14, 0.6, 0.2, [Color("ffffff"), Color("fff1b0"), Color("c9a8ff")], 0.8, 1.8, Vector3.ZERO, 0.2)
		_ground_ring(Color("9b5cff"), 2.0))


func _speaker_blast() -> void:
	var speaker := _held_prop("kill_speaker", [
		PropKit.pt("2a2d40", ShapeKit.box(Vector3(0.3, 0.4, 0.2), 0.04, 0.015), Vector3.ZERO),
		PropKit.pt("4a4f5e", ShapeKit.cylinder(0.1, 0.1, 0.03, 20), Vector3(0.0, -0.06, -0.1), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("8a8f9e", ShapeKit.sphere(0.04, 0.03, 12), Vector3(0.0, -0.06, -0.115), Vector3.ZERO, 0.0),
		PropKit.pt("ff4fa8|g1.2", ShapeKit.torus(0.098, 0.118, 24, 4), Vector3(0.0, -0.06, -0.104), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("4a4f5e", ShapeKit.cylinder(0.045, 0.045, 0.03, 16), Vector3(0.0, 0.115, -0.1), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("3ad6ff|g1.2", ShapeKit.torus(0.042, 0.056, 16, 4), Vector3(0.0, 0.115, -0.104), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
	], 0.32, 0.8)
	_turn_to_camera(speaker, 0.6)
	var mouth := _src + Vector3(0.0, 0.32 * LIFT, 0.0) + _toward() * 0.3
	var cones := speaker.get_children()
	for k in 3:
		_after(0.1 + k * 0.1, _sound_ring.bind(mouth, Color("ff4fa8") if k % 2 == 0 else Color("3ad6ff"), k == 2))
		var throb := create_tween()
		throb.tween_interval(0.1 + k * 0.1)
		throb.tween_method(_throb.bind(cones), 1.0, 1.2, 0.04)
		throb.tween_method(_throb.bind(cones), 1.2, 1.0, 0.06)
	_after(0.5, func() -> void:
		_word("BASS DROP!", Color("ff4fa8"), Vector3(0.0, 0.92, 0.0), 84)
		var notes := _burst("note", false, 12, 1.0, 0.24, [Color.WHITE, Color.WHITE], 1.0, 2.0, Vector3(0, 0.4, 0), 0.2)
		notes.color_initial_ramp = FxTextures.gradient([Color("ff4fa8"), Color("3ad6ff"), Color("ffd23f")], false)
		_ground_ring(Color("3ad6ff"), 2.4))


func _throb(s: float, nodes: Array) -> void:
	for node: Node3D in nodes:
		node.scale = Vector3.ONE * s


## A ring of sound rolling from the speaker's mouth to the loser (and on past it).
func _sound_ring(from: Vector3, color: Color, big: bool) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.2
	torus.rings = 28
	torus.ring_segments = 6
	ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r * 1.4, color.g * 1.4, color.b * 1.4, 0.9)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var toward := _toward()
	ring.basis = Basis(_across(), toward, Vector3.UP)
	ring.position = from
	var to := Vector3(0.0, 0.1, 0.0) + toward * (0.5 if big else 0.1)
	var t := create_tween().set_parallel(true)
	t.tween_property(ring, "position", to, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(ring, "scale", Vector3.ONE * (3.2 if big else 2.2), 0.24).from(Vector3.ONE * 0.6)
	t.tween_property(m, "albedo_color:a", 0.0, 0.16).set_delay(0.12)
	t.chain().tween_callback(ring.queue_free)


func _gold_rush() -> void:
	var g := -position.y + 0.02
	var rain := FxTextures.particles("coin", false, 36, 0.6, 0.22)
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(0.3, 0.05, 0.3)
	rain.position = Vector3(0.0, 2.4, 0.0)
	rain.direction = Vector3.DOWN
	rain.spread = 8.0
	rain.initial_velocity_min = 2.4
	rain.initial_velocity_max = 3.4
	rain.gravity = Vector3(0.0, -6.0, 0.0)
	rain.angle_min = -180.0
	rain.angle_max = 180.0
	rain.angular_velocity_min = -300.0
	rain.angular_velocity_max = 300.0
	rain.color_ramp = FxTextures.gradient([Color("fff1b0"), Color("ffcf3f"), Color("e8a817")], false)
	rain.emitting = true
	add_child(rain)
	_after(0.42, func() -> void: rain.emitting = false)
	var parts := [PropKit.pt("c88a1a", ShapeKit.lathe(PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.43, 0.1), Vector2(0.27, 0.27), Vector2(0.1, 0.36), Vector2(0.0, 0.38)]), 20), Vector3.ZERO)]
	for k in 12:
		var a := TAU * k / 12.0 * 2.0 + 0.3 * k
		var r := 0.1 + (k % 4) * 0.1
		var y := 0.38 - r * 0.75
		parts.append(PropKit.pt("ffd23f", ShapeKit.cylinder(0.075, 0.075, 0.025, 14), Vector3(cos(a) * r, y + 0.03, sin(a) * r), Vector3(0.55 * sin(a), 0.0, -0.55 * cos(a)), 0.01))
	parts.append(PropKit.pt("e8344e|g0.4", ShapeKit.frustum(6, 0.05, 0.03, 0.06), Vector3(0.12, 0.31, -0.06), Vector3(0.3, 0.0, 0.2), 0.008))
	parts.append(PropKit.pt("3d8bff|g0.4", ShapeKit.frustum(6, 0.045, 0.028, 0.05), Vector3(-0.2, 0.22, 0.14), Vector3(-0.3, 0.0, 0.3), 0.008))
	var pile := PropKit.model("kill_coin_pile", parts)
	add_child(pile)
	pile.position = Vector3(0.0, g, 0.0)
	pile.position += _toward() * 0.1
	pile.scale = Vector3(1.3, 0.01, 1.3)
	var t := create_tween()
	t.tween_interval(0.16)
	t.tween_property(pile, "scale", Vector3(1.3, 1.6, 1.3), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.45)
	t.tween_property(pile, "scale", Vector3(1.5, 0.01, 1.5), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(pile.hide)
	_after(0.5, func() -> void:
		_word("JACKPOT!", Color("ffd23f"), Vector3(0.0, 0.92, 0.0), 96)
		var coins := _burst("coin", false, 16, 0.9, 0.2, [Color("fff1b0"), Color("ffcf3f"), Color("e8a817")], 1.5, 2.8, Vector3(0, -7.0, 0), 0.3)
		coins.spread = 60.0
		coins.position.y = g + 0.4
		_burst("sparkle", true, 18, 0.8, 0.2, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], 0.8, 2.0, Vector3.ZERO, 0.5)
		_ground_ring(Color("ffcf3f"), 2.6))


func _cotton_candy() -> void:
	var g := -position.y + 0.1
	var parts: Array = [PropKit.pt("fff0f8", ShapeKit.sphere(0.2, 0.3, 14), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, 0.012)]
	for k in 7:
		var a := TAU * k / 7.0
		parts.append(PropKit.pt("ffb3d9" if k % 2 == 0 else "a8dcff", ShapeKit.sphere(0.15 + 0.03 * (k % 3), -1.0, 14), Vector3(cos(a) * 0.3, 0.06 + 0.06 * (k % 2), sin(a) * 0.3), Vector3.ZERO, 0.012))
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		parts.append(PropKit.pt("ffd6ec" if k != 1 else "c8ecff", ShapeKit.sphere(0.13, -1.0, 12), Vector3(cos(a) * 0.15, 0.2, sin(a) * 0.15), Vector3.ZERO, 0.012))
	var cloud := PropKit.model("kill_cotton_cloud", parts)
	add_child(cloud)
	cloud.position = Vector3(0.0, g, 0.0)
	_pop_in(cloud, 0.04, Vector3.ONE * 1.45, 0.24)
	create_tween().tween_property(cloud, "rotation:y", TAU * 1.5, 1.05)
	var t := create_tween()
	t.tween_interval(0.38)
	t.tween_property(cloud, "position:y", g + 2.4, 0.66).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		cloud.hide()
		var sprinkles := _burst("square", false, 30, 0.9, 0.09, [Color.WHITE, Color.WHITE], 1.8, 3.2, Vector3(0, -4.0, 0), 0.3)
		sprinkles.color_initial_ramp = FxTextures.gradient([Color("ff8ec0"), Color("8fd8ff"), Color("ffe680"), Color("b8f0a0")], false)
		sprinkles.position = cloud.position
		_word("POP!", Color("ff8ec0"), cloud.position + Vector3(0.0, 0.5, 0.0), 80))
	_after(0.38, _word.bind("FLOOF!", Color("ffb3d9"), Vector3(0.0, 0.95, 0.0), 90))
	var sugar := _burst("sparkle", true, 12, 0.8, 0.16, [Color("ffffff"), Color("ffd6ec"), Color("c8ecff")], 0.4, 1.0, Vector3(0, 0.5, 0), 0.4)
	sugar.position.y = g + 0.2


func _fan_gust() -> void:
	var toward := _toward()
	var poly := PackedVector2Array([Vector2(0.0, -0.02)])
	for k in 13:
		var a := deg_to_rad(lerpf(28.0, 152.0, k / 12.0))
		poly.append(Vector2(cos(a), sin(a)) * 0.34)
	var band := PackedVector2Array()
	for k in 13:
		var a := deg_to_rad(lerpf(28.0, 152.0, k / 12.0))
		band.append(Vector2(cos(a), sin(a)) * 0.35)
	for k in range(12, -1, -1):
		var a := deg_to_rad(lerpf(28.0, 152.0, k / 12.0))
		band.append(Vector2(cos(a), sin(a)) * 0.27)
	var parts: Array = [
		PropKit.pt("ffd6e6", ShapeKit.prism(poly, 0.014, 0.004), Vector3.ZERO),
		PropKit.pt("ff6f9f", ShapeKit.prism(band, 0.018, 0.004), Vector3.ZERO, Vector3.ZERO, 0.0),
		PropKit.pt("8a5a2a", ShapeKit.sphere(0.025), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 0.008),
	]
	for k in 5:
		var a := deg_to_rad(lerpf(40.0, 140.0, k / 4.0))
		parts.append(PropKit.pt("c8743a", ShapeKit.box(Vector3(0.012, 0.25, 0.02), 0.004, 0.002), Vector3(cos(a), sin(a), 0.0) * 0.13, Vector3(0.0, 0.0, a - PI / 2.0), 0.0))
	parts.append(PropKit.pt("ffffff", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.05, 0.022), 0.02, 0.004), Vector3(0.0, 0.2, 0.0), Vector3.ZERO, 0.0))
	var fan := _held_prop("kill_paper_fan", parts, 0.3, 0.75)
	_turn_to_camera(fan, 0.65)
	var wave := create_tween()
	wave.tween_interval(0.06)
	wave.tween_property(fan, "rotation:z", 0.55, 0.1).set_trans(Tween.TRANS_SINE)
	wave.tween_property(fan, "rotation:z", -0.5, 0.12).set_trans(Tween.TRANS_SINE)
	wave.tween_property(fan, "rotation:z", 0.45, 0.1).set_trans(Tween.TRANS_SINE)
	wave.tween_property(fan, "rotation:z", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
	var mouth := _src + Vector3(0.0, 0.3 * LIFT + 0.2, 0.0) + toward * 0.3
	var across := _across()
	for k in 4:
		var lane := across * lerpf(-0.3, 0.3, k / 3.0) + Vector3(0.0, -0.15 + 0.1 * (k % 2), 0.0)
		_after(0.16 + k * 0.04, _ray.bind(mouth + lane, toward * 1.1 + lane + Vector3(0.0, -0.1, 0.0), 0.05, Color(1.0, 1.0, 1.0, 0.75), 0.08))
	var petals := FxTextures.particles("petal", false, 26, 0.65, 0.2)
	petals.local_coords = false
	petals.direction = toward
	petals.spread = 16.0
	petals.initial_velocity_min = 3.5
	petals.initial_velocity_max = 5.5
	petals.gravity = Vector3(0.0, -1.0, 0.0)
	petals.angle_min = -180.0
	petals.angle_max = 180.0
	petals.angular_velocity_min = -400.0
	petals.angular_velocity_max = 400.0
	petals.color_ramp = FxTextures.gradient([Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")])
	petals.position = mouth
	petals.emitting = false
	add_child(petals)
	_after(0.14, func() -> void: petals.emitting = true)
	_after(0.4, func() -> void: petals.emitting = false)
	_after(0.35, func() -> void:
		_word("WHOOSH!", Color("ffb3d1"), Vector3(0.0, 0.92, 0.0), 90)
		var swirl := _burst("petal", false, 16, 1.0, 0.2, [Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")], 1.4, 2.6, Vector3(0, -1.0, 0), 0.2)
		swirl.tangential_accel_min = 2.0
		swirl.tangential_accel_max = 4.0)


func _whirlpool() -> void:
	var g := -position.y + 0.035
	var disc := _water_disc()
	disc.position = Vector3(0.0, g, 0.0)
	disc.scale = Vector3(0.1, 1.0, 0.1)
	var t := create_tween()
	t.tween_property(disc, "scale", Vector3(1.8, 1.0, 1.8), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.7)
	t.tween_property(disc, "scale", Vector3(0.05, 1.0, 0.05), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(disc.hide)
	create_tween().tween_property(disc, "rotation:y", -TAU * 2.5, 1.25)
	for k in 4:
		var foam := _decal("glow_ring", Color(1.0, 1.0, 1.0, 0.0), Vector3(0.0, g + 0.006, 0.0))
		var f := create_tween()
		f.tween_interval(0.1 + k * 0.16)
		f.tween_property(foam.material_override, "albedo_color:a", 0.8, 0.05)
		f.parallel().tween_property(foam, "scale", Vector3(0.12, 1.0, 0.12), 0.45).from(Vector3(1.7, 1.0, 1.7)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		f.tween_property(foam.material_override, "albedo_color:a", 0.0, 0.05)
	var spray := FxTextures.particles("dot", false, 34, 0.7, 0.1)
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	spray.emission_ring_axis = Vector3.UP
	spray.emission_ring_radius = 0.85
	spray.emission_ring_inner_radius = 0.7
	spray.emission_ring_height = 0.0
	spray.initial_velocity_max = 0.0
	spray.gravity = Vector3.ZERO
	spray.radial_accel_min = -3.4
	spray.radial_accel_max = -2.6
	spray.tangential_accel_min = 5.0
	spray.tangential_accel_max = 6.0
	spray.color_ramp = FxTextures.gradient([Color("ffffff"), Color("dff3ff"), Color("6fb6ff")])
	spray.position = Vector3(0.0, g + 0.08, 0.0)
	spray.emitting = true
	add_child(spray)
	_after(0.7, func() -> void: spray.emitting = false)
	_after(0.47, _word.bind("GLUG GLUG!", Color("8fd0ff"), Vector3(0.0, 0.95, 0.0), 84))
	_after(0.95, func() -> void:
		var bubbles := _burst("bubble", false, 14, 1.0, 0.16, [Color("ffffff"), Color("bfe8ff"), Color("6fb6ff")], 0.6, 1.4, Vector3(0, 0.6, 0), 0.3)
		bubbles.position.y = g)


func _magnifier() -> void:
	var g := -position.y + 0.03
	var toward := _toward()
	var lens_y := 0.85
	var glass := PropKit.model("kill_magnifier", [
		PropKit.pt("e8b850", ShapeKit.torus(0.17, 0.205, 32, 6), Vector3.ZERO),
		PropKit.pt("bfefff|a0.45", ShapeKit.cylinder(0.172, 0.172, 0.02, 28), Vector3.ZERO, Vector3.ZERO, 0.0),
		PropKit.pt("e8b850", ShapeKit.cylinder(0.026, 0.032, 0.08, 10), Vector3(0.24, 0.0, 0.0), Vector3(0.0, 0.0, PI / 2.0)),
		PropKit.pt("8a3a1e", ShapeKit.capsule(0.03, 0.26, 10), Vector3(0.39, 0.0, 0.0), Vector3(0.0, 0.0, PI / 2.0)),
		PropKit.pt("ffffff", ShapeKit.capsule(0.014, 0.12, 6), Vector3(-0.05, 0.013, -0.07), Vector3(PI / 2.0, 0.7, 0.0), 0.0),
	])
	add_child(glass)
	var aim := Basis.looking_at(-toward, Vector3.UP) * Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.FORWARD, -0.12)
	glass.basis = aim.scaled(Vector3.ONE * 1.45)
	glass.position = _src * 0.6 + Vector3(0.0, lens_y + 0.7, 0.0)
	var t := create_tween()
	t.tween_property(glass, "position", Vector3(0.0, lens_y, 0.0), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.55)
	t.tween_property(glass, "position", _src * 0.5 + Vector3(0.0, lens_y + 1.2, 0.0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(glass, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(glass.hide)
	# Sunlight focused through the lens into one hot spot on the loser.
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.26
	cone.bottom_radius = 0.035
	cone.height = lens_y - g
	cone.radial_segments = 20
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = cone
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.9, 0.45, 0.0)
	beam.material_override = m
	beam.position = Vector3(0.0, (lens_y + g) * 0.5, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var b := create_tween()
	b.tween_interval(0.2)
	b.tween_property(m, "albedo_color:a", 0.5, 0.1)
	b.tween_interval(0.28)
	b.tween_property(m, "albedo_color:a", 0.0, 0.15)
	var spot := _decal("glow_ring", Color(1.0, 0.85, 0.3, 0.0), Vector3(0.0, g + 0.008, 0.0))
	var sp := create_tween()
	sp.tween_interval(0.2)
	sp.tween_property(spot.material_override, "albedo_color:a", 0.95, 0.06)
	sp.parallel().tween_property(spot, "scale", Vector3(0.25, 1.0, 0.25), 0.32).from(Vector3(1.2, 1.0, 1.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sp.tween_property(spot.material_override, "albedo_color:a", 0.0, 0.2)
	var smoke := FxTextures.particles("puff", false, 10, 0.9, 0.3)
	smoke.direction = Vector3.UP
	smoke.spread = 15.0
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.0
	smoke.gravity = Vector3.ZERO
	smoke.color_ramp = FxTextures.gradient([Color("8a8490", 0.0), Color("8a8490", 0.75), Color("5a5460", 0.0)], false)
	smoke.position = Vector3(0.0, 0.1, 0.0)
	smoke.emitting = false
	add_child(smoke)
	_after(0.3, func() -> void: smoke.emitting = true)
	_after(0.62, func() -> void: smoke.emitting = false)
	_after(0.55, func() -> void:
		_word("SIZZLE!", Color("ff8a1f"), Vector3(0.0, 0.92, 0.0), 90)
		var flame := _burst("flame", false, 16, 0.6, 0.3, [Color("fff36b"), Color("ff8a1f"), Color("e8341c")], 1.2, 2.2, Vector3(0, 2.0, 0), 0.12)
		flame.spread = 30.0
		_ground_ring(Color("ff8a1f"), 1.8)
		var scorch := _decal("crack", Color(0.15, 0.1, 0.08, 0.85), Vector3(0.0, g + 0.006, 0.0))
		scorch.scale = Vector3(1.0, 1.0, 1.0))


func _coffin_snap() -> void:
	var said: Array = []
	var g := -position.y + 0.035
	var outline := PackedVector2Array([Vector2(-0.13, -0.33), Vector2(0.13, -0.33), Vector2(0.2, 0.15), Vector2(0.12, 0.34), Vector2(-0.12, 0.34), Vector2(-0.2, 0.15)])
	var rim := PackedVector2Array()
	for p: Vector2 in outline:
		rim.append(p * 1.14)
	var flat := ShapeKit.FLAT.get_euler()
	var coffin := Node3D.new()
	add_child(coffin)
	coffin.position = Vector3(0.0, g, 0.0)
	coffin.basis = Basis.looking_at(_toward() if _near_side() == _across() else -_toward(), Vector3.UP)  # Hinge on the far side.
	coffin.add_child(PropKit.model("kill_coffin_pit", [
		PropKit.pt("4a3044", ShapeKit.prism(rim, 0.012, 0.003), Vector3(0.0, -0.004, 0.0), flat, 0.012),
		PropKit.pt("120c1e", ShapeKit.prism(outline, 0.012, 0.003), Vector3(0.0, 0.002, 0.0), flat, 0.0),
	]))
	var hinge := Node3D.new()
	hinge.position = Vector3(-0.2, 0.012, 0.0)
	coffin.add_child(hinge)
	var lid := PropKit.model("kill_coffin_lid", [
		PropKit.pt("7a5a72", ShapeKit.prism(outline, 0.045, 0.012), Vector3.ZERO, flat, 0.012),
		PropKit.pt("a888a8", ShapeKit.prism(PackedVector2Array(Array(outline).map(func(p: Vector2) -> Vector2: return p * 0.78)), 0.05, 0.01), Vector3(0.0, 0.004, 0.0), flat, 0.0),
		PropKit.pt("e8b850", ShapeKit.box(Vector3(0.12, 0.06, 0.012), 0.015, 0.004), Vector3(0.0, 0.032, -0.06), flat, 0.006),
	])
	lid.position = Vector3(0.2, 0.0, 0.0)
	hinge.add_child(lid)
	coffin.scale = Vector3.ONE * 0.01
	var pop := create_tween()
	pop.tween_property(coffin, "scale", Vector3.ONE * 1.75, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_interval(0.95)
	pop.tween_property(coffin, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	pop.tween_callback(coffin.hide)
	# The lid rattles, flies open, the loser drops into the dark, and the lid slams shut.
	var t := create_tween()
	t.tween_interval(0.16)
	for k in 3:
		t.tween_property(hinge, "rotation:z", 0.12, 0.04)
		t.tween_property(hinge, "rotation:z", 0.0, 0.04)
	t.tween_interval(0.02)
	t.tween_property(hinge, "rotation:z", 1.75, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(hinge, "rotation:z", 1.6, 0.06)
	t.tween_interval(0.24)
	t.tween_property(hinge, "rotation:z", 0.0, 0.07).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_after(0.2, func() -> void: said.append(_word("CREAK...", Color("c9b8ff"), Vector3(0.0, 0.95, 0.0), 60)))
	_after(0.42, func() -> void:
		var bats := _burst("bat", false, 8, 0.9, 0.24, [Color("2a1f3a"), Color("4a3a6a")], 1.4, 2.4, Vector3(0, 0.5, 0), 0.2)
		bats.spread = 40.0
		bats.position.y = g + 0.1
		var mist := _burst("puff", false, 10, 1.1, 0.5, [Color("8b5cf6", 0.0), Color("8b5cf6", 0.55), Color("3a2a5a", 0.0)], 0.3, 0.7, Vector3(0, 0.4, 0), 0.25)
		mist.position.y = g + 0.05)
	_after(0.76, func() -> void:
		_hush(said)
		_word("SLAM!", Color("c9b8ff"), Vector3(0.0, 0.9, 0.0), 96)
		_dust_puff(Vector3(0.0, g, 0.0), 1.2))


func _jack_in_box() -> void:
	var said: Array = []
	var g := -position.y + 0.02
	var side := _side_spot(0.66)
	var box := Node3D.new()
	add_child(box)
	box.position = side + Vector3(0.0, g, 0.0)
	box.basis = Basis.looking_at(-side.normalized(), Vector3.UP)
	box.add_child(PropKit.model("kill_jack_box", [
		PropKit.pt("e8344e", ShapeKit.box(Vector3(0.3, 0.28, 0.3), 0.03, 0.012), Vector3(0.0, 0.14, 0.0)),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.31, 0.03, 0.31), 0.01, 0.004), Vector3(0.0, 0.27, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.31, 0.03, 0.31), 0.01, 0.004), Vector3(0.0, 0.015, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("3d8bff", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.07, 0.03), 0.01, 0.003), Vector3(0.0, 0.14, -0.152), Vector3.ZERO, 0.0),
		PropKit.pt("8a8f9e", ShapeKit.cylinder(0.012, 0.012, 0.1, 6), Vector3(0.2, 0.15, 0.0), Vector3(0.0, 0.0, PI / 2.0)),
	]))
	var crank := PropKit.model("kill_jack_crank", [
		PropKit.pt("8a8f9e", ShapeKit.box(Vector3(0.02, 0.12, 0.02), 0.005, 0.002), Vector3(0.0, 0.05, 0.0)),
		PropKit.pt("ffd23f", ShapeKit.sphere(0.025), Vector3(0.0, 0.11, 0.0)),
	])
	crank.position = Vector3(0.25, 0.15, 0.0)
	box.add_child(crank)
	var lid := Node3D.new()
	lid.position = Vector3(0.0, 0.28, 0.15)
	box.add_child(lid)
	var lid_mesh := PropKit.model("kill_jack_lid", [PropKit.pt("e8344e", ShapeKit.box(Vector3(0.3, 0.3, 0.03), 0.03, 0.01), Vector3(0.0, 0.0, -0.15), Vector3(PI / 2.0, 0.0, 0.0))])
	lid.add_child(lid_mesh)
	# The jack: a spring and a clown head, folded down inside the box until it springs.
	var lean := Node3D.new()
	lean.position = Vector3(0.0, 0.26, 0.0)
	box.add_child(lean)
	var jack := PropKit.model("kill_jack", [
		PropKit.pt("c9d2de", ShapeKit.torus(0.035, 0.06, 12, 4), Vector3(0.0, 0.03, 0.0), Vector3.ZERO, 0.008),
		PropKit.pt("c9d2de", ShapeKit.torus(0.035, 0.06, 12, 4), Vector3(0.0, 0.09, 0.0), Vector3.ZERO, 0.008),
		PropKit.pt("c9d2de", ShapeKit.torus(0.035, 0.06, 12, 4), Vector3(0.0, 0.15, 0.0), Vector3.ZERO, 0.008),
		PropKit.pt("c9d2de", ShapeKit.torus(0.035, 0.06, 12, 4), Vector3(0.0, 0.21, 0.0), Vector3.ZERO, 0.008),
		PropKit.pt("ff9ec7", ShapeKit.torus(0.05, 0.11, 16, 6), Vector3(0.0, 0.27, 0.0)),
		PropKit.pt("ffe0c0", ShapeKit.sphere(0.11, -1.0, 16), Vector3(0.0, 0.37, 0.0)),
		PropKit.pt("e8344e", ShapeKit.sphere(0.035), Vector3(0.0, 0.36, -0.11), Vector3.ZERO, 0.008),
		PropKit.pt("1d1736", ShapeKit.sphere(0.016), Vector3(0.04, 0.4, -0.095), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.016), Vector3(-0.04, 0.4, -0.095), Vector3.ZERO, 0.0),
		PropKit.pt("3d8bff", ShapeKit.cone(0.08, 0.16, 12), Vector3(0.0, 0.53, 0.0), Vector3(0.0, 0.0, 0.15)),
		PropKit.pt("ffd23f", ShapeKit.sphere(0.03), Vector3(-0.012, 0.61, 0.0), Vector3.ZERO, 0.008),
	])
	lean.add_child(jack)
	jack.scale = Vector3(1.0, 0.01, 1.0)
	jack.visible = false
	box.scale = Vector3.ONE * 0.01
	var t := create_tween()
	t.tween_property(box, "scale", Vector3.ONE * 1.5, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.8)
	t.tween_property(box, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(box.hide)
	create_tween().tween_property(crank, "rotation:x", TAU * 2.0, 0.26).set_delay(0.12)
	var spring := create_tween()
	spring.tween_interval(0.39)
	spring.tween_callback(jack.show)
	spring.tween_property(lid, "rotation:x", 2.2, 0.06)
	spring.parallel().tween_property(jack, "scale", Vector3(1.0, 1.25, 1.0), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spring.tween_property(lean, "rotation:x", -1.15, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	spring.tween_property(lean, "rotation:x", 0.35, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	spring.tween_property(lean, "rotation:x", 0.0, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	spring.tween_property(jack, "scale", Vector3(1.0, 0.01, 1.0), 0.12)
	spring.parallel().tween_property(lid, "rotation:x", 0.0, 0.12)
	_after(0.4, func() -> void: said.append(_word("BOING!", Color("3d8bff"), side + Vector3(0.0, 0.95, 0.0), 80)))
	_after(0.55, func() -> void:
		_hush(said)
		_word("BONK!", Color("ffd23f"), Vector3(0.0, 0.92, 0.0), 96)
		_burst("star", false, 12, 0.6, 0.2, [Color("fff1b0"), Color("ffd24a"), Color("ff9f1c")], 1.2, 2.4, Vector3(0, -2.0, 0), 0.15)
		_dust_puff(Vector3(0.0, g, 0.0), 1.2))


func _cork_gun() -> void:
	var gun := _prop_on_winner("kill_pop_gun", [
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.1, 0.1, 0.22), 0.035, 0.012), Vector3(0.0, 0.0, 0.04)),
		PropKit.pt("e8344e", ShapeKit.cylinder(0.04, 0.045, 0.3, 14), Vector3(0.0, 0.02, -0.18), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ffffff", ShapeKit.torus(0.035, 0.05, 14, 4), Vector3(0.0, 0.02, -0.33), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("3d8bff", ShapeKit.box(Vector3(0.06, 0.16, 0.08), 0.02, 0.008), Vector3(0.0, -0.1, 0.1), Vector3(-0.3, 0.0, 0.0)),
		PropKit.pt("27c98f", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.04, 0.018), 0.012, 0.003), Vector3(0.056, 0.0, 0.04), Vector3(0.0, PI / 2.0, 0.0), 0.0),
	], 0.36, 0.85)
	_recoil(gun, 0.14)
	var muzzle := _src + Vector3(0.0, 0.36 * LIFT + 0.03, 0.0) + _toward() * minf(0.58, _src.length() * 0.55)
	var cork := PropKit.model("kill_cork", [
		PropKit.pt("c8a070", ShapeKit.cylinder(0.045, 0.034, 0.08, 12), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("a8804a", ShapeKit.cylinder(0.046, 0.046, 0.012, 12), Vector3(0.0, 0.0, -0.04), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
	])
	add_child(cork)
	cork.scale = Vector3.ONE * PROP_SCALE
	cork.position = muzzle
	cork.basis = _look(-_toward()).scaled(Vector3.ONE * PROP_SCALE)
	cork.visible = false
	var string := PropKit.model("kill_cork_string", [PropKit.pt("ffffff", ShapeKit.cylinder(0.008, 0.008, 1.0, 4), Vector3(0.0, 0.0, -0.5), Vector3(PI / 2.0, 0.0, 0.0), 0.0)])
	add_child(string)
	string.position = muzzle
	string.visible = false
	var pull := func(k: float) -> void:
		var hit := Vector3(0.0, 0.22, 0.0) + _toward() * 0.12
		var at := muzzle.lerp(hit, k)
		cork.position = at
		var gap := at - muzzle
		string.visible = gap.length() > 0.02
		if string.visible:
			string.basis = _look(gap.normalized()) * Basis.from_scale(Vector3(1.0, 1.0, gap.length()))
	var t := create_tween()
	t.tween_interval(0.14)
	t.tween_callback(cork.show)
	t.tween_method(pull, 0.0, 1.0, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.05)
	t.tween_method(pull, 1.0, 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(cork.hide)
	t.tween_callback(string.hide)
	_after(0.14, func() -> void:
		var puff := _burst("puff", false, 6, 0.5, 0.25, [Color("ffffff", 0.0), Color("f2f2f2", 0.85), Color("d8d8d8", 0.0)], 0.3, 0.7, Vector3(0, 0.4, 0), 0.05)
		puff.position = muzzle)
	_after(0.45, func() -> void:
		_word("POP!", Color("ffd23f"), Vector3(0.0, 0.92, 0.0), 100)
		_burst("star", false, 10, 0.6, 0.18, [Color("ffffff"), Color("ffd24a"), Color("27c98f")], 1.2, 2.4, Vector3(0, -2.0, 0), 0.12)
		_ground_ring(Color("27c98f"), 1.8))


func _witch_hex() -> void:
	_prop_on_winner("kill_witch_hat", [
		PropKit.pt("3a2a5a", ShapeKit.cylinder(0.24, 0.24, 0.02, 24), Vector3.ZERO),
		PropKit.pt("3a2a5a", ShapeKit.cylinder(0.04, 0.13, 0.26, 16), Vector3(0.0, 0.14, 0.0)),
		PropKit.pt("3a2a5a", ShapeKit.cone(0.045, 0.16, 10), Vector3(0.06, 0.32, 0.0), Vector3(0.0, 0.0, -0.9)),
		PropKit.pt("ff7a12", ShapeKit.torus(0.115, 0.14, 20, 4), Vector3(0.0, 0.04, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.05, 0.05, 0.012), 0.008, 0.003), Vector3(0.0, 0.045, -0.13), Vector3.ZERO, 0.006),
	], 0.42, 0.7)
	var hat := _src + Vector3(0.0, 0.42 * LIFT + 0.1, 0.0)
	var orb := _glow_ball(Color("7dff5a"), 0.11)
	orb.visible = false
	var swirl := FxTextures.particles("star", true, 30, 0.5, 0.14)
	swirl.local_coords = false
	swirl.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	swirl.emission_sphere_radius = 0.12
	swirl.initial_velocity_max = 0.3
	swirl.gravity = Vector3.ZERO
	swirl.color_ramp = FxTextures.gradient([Color("ffffff"), Color("7dff5a"), Color("b05cff")])
	swirl.emitting = true
	orb.add_child(swirl)
	_after(0.14, func() -> void: orb.visible = true)
	_fly(orb, hat + _toward() * 0.25, Vector3(0.0, 0.1, 0.0), 0.3, 0.5, 0.14)
	_after(0.45, func() -> void:
		orb.queue_free()
		_burst("puff", false, 12, 0.9, 0.5, [Color("9be15d", 0.0), Color("7dff5a", 0.8), Color("3fbf2a", 0.0)], 0.6, 1.2, Vector3(0, 0.6, 0), 0.25)
		_burst("star", true, 14, 0.6, 0.16, [Color("ffffff"), Color("b05cff"), Color("7dff5a")], 1.2, 2.2, Vector3.ZERO, 0.15))
	# Where the loser stood: a frog. It croaks, then hops off.
	var frog := PropKit.model("kill_frog", [
		PropKit.pt("5fc84a", ShapeKit.sphere(0.17, 0.2, 18), Vector3(0.0, 0.1, 0.0)),
		PropKit.pt("c8f08a", ShapeKit.sphere(0.12, 0.13, 14), Vector3(0.0, 0.08, -0.08), Vector3.ZERO, 0.0),
		PropKit.pt("5fc84a", ShapeKit.sphere(0.065), Vector3(0.08, 0.2, -0.05)),
		PropKit.pt("5fc84a", ShapeKit.sphere(0.065), Vector3(-0.08, 0.2, -0.05)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.048), Vector3(0.08, 0.215, -0.085), Vector3.ZERO, 0.0),
		PropKit.pt("ffffff", ShapeKit.sphere(0.048), Vector3(-0.08, 0.215, -0.085), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.024), Vector3(0.08, 0.22, -0.125), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.024), Vector3(-0.08, 0.22, -0.125), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.capsule(0.011, 0.15, 6), Vector3(0.0, 0.12, -0.155), Vector3(0.0, 0.0, PI / 2.0), 0.0),
		PropKit.pt("ff9ec7", ShapeKit.sphere(0.022), Vector3(0.11, 0.13, -0.12), Vector3.ZERO, 0.0),
		PropKit.pt("ff9ec7", ShapeKit.sphere(0.022), Vector3(-0.11, 0.13, -0.12), Vector3.ZERO, 0.0),
		PropKit.pt("4caf3a", ShapeKit.sphere(0.065, 0.035, 10), Vector3(0.13, 0.01, -0.07)),
		PropKit.pt("4caf3a", ShapeKit.sphere(0.065, 0.035, 10), Vector3(-0.13, 0.01, -0.07)),
	])
	add_child(frog)
	var g := -position.y + 0.02
	var face := _facing_camera()
	frog.position = Vector3(0.0, g, 0.0)
	frog.basis = face.scaled(Vector3.ONE * 0.01)
	frog.visible = false
	var away := _toward()
	var t := create_tween()
	t.tween_interval(0.5)
	t.tween_callback(frog.show)
	t.tween_method(func(s: float) -> void: frog.basis = face.scaled(Vector3.ONE * s), 0.01, 1.6, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(func(s: float) -> void: frog.basis = face.scaled(Vector3(1.6 + s * 0.3, 1.6 - s * 0.25, 1.6 + s * 0.3)), 0.0, 1.0, 0.08)
	t.tween_method(func(s: float) -> void: frog.basis = face.scaled(Vector3(1.6 + s * 0.3, 1.6 - s * 0.25, 1.6 + s * 0.3)), 1.0, 0.0, 0.08)
	t.tween_interval(0.12)
	t.tween_callback(func() -> void: frog.basis = Basis.looking_at(away, Vector3.UP).scaled(Vector3.ONE * 1.6))
	for k in 2:
		var from := Vector3(0.0, g, 0.0) + away * 0.55 * k
		t.tween_method(func(u: float) -> void: frog.position = from + away * 0.55 * u + Vector3(0.0, sin(u * PI) * 0.35, 0.0), 0.0, 1.0, 0.2)
	t.tween_property(frog, "scale", Vector3.ONE * 0.01, 0.12)
	t.tween_callback(frog.hide)
	_after(0.7, _word.bind("RIBBIT!", Color("7dff5a"), Vector3(0.0, 0.95, 0.0), 90))


func _lump_of_coal() -> void:
	var g := -position.y + 0.03
	var leaf := PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.025, -0.03), Vector2(0.02, 0.0), Vector2(0.03, 0.03), Vector2(0.0, 0.06), Vector2(-0.03, 0.03), Vector2(-0.02, 0.0), Vector2(-0.025, -0.03)])
	var coal := PropKit.model("kill_coal", [
		PropKit.pt("2a2830", ShapeKit.frustum(7, 0.16, 0.1, 0.18, 0.3), Vector3(0.0, 0.09, 0.0)),
		PropKit.pt("34323c", ShapeKit.frustum(6, 0.1, 0.06, 0.13, 0.7), Vector3(0.11, 0.09, 0.07), Vector3(0.4, 0.0, 0.3)),
		PropKit.pt("34323c", ShapeKit.frustum(5, 0.09, 0.05, 0.12, 0.2), Vector3(-0.1, 0.1, -0.06), Vector3(-0.3, 0.5, -0.4)),
		PropKit.pt("5a5868", ShapeKit.box(Vector3(0.04, 0.02, 0.01), 0.005, 0.002), Vector3(0.04, 0.19, -0.03), Vector3(0.4, 0.3, 0.0), 0.0),
		PropKit.pt("2f8f4e", ShapeKit.prism(leaf, 0.012, 0.003), Vector3(0.04, 0.2, 0.0), Vector3(-PI / 2.0 + 0.3, 0.0, 0.9), 0.008),
		PropKit.pt("2f8f4e", ShapeKit.prism(leaf, 0.012, 0.003), Vector3(-0.04, 0.2, 0.0), Vector3(-PI / 2.0 + 0.3, 0.0, -0.9), 0.008),
		PropKit.pt("e8344e", ShapeKit.sphere(0.022), Vector3(0.0, 0.215, 0.015), Vector3.ZERO, 0.006),
		PropKit.pt("e8344e", ShapeKit.sphere(0.022), Vector3(0.02, 0.21, -0.02), Vector3.ZERO, 0.006),
		PropKit.pt("e8344e", ShapeKit.sphere(0.022), Vector3(-0.022, 0.21, -0.015), Vector3.ZERO, 0.006),
	])
	add_child(coal)
	coal.scale = Vector3.ONE * 1.9
	coal.position = Vector3(0.0, 3.6, 0.0)
	coal.rotation = Vector3(0.3, 0.6, 0.2)
	var shadow := _decal("dot", Color(0.0, 0.0, 0.0, 0.4), Vector3(0.0, g, 0.0))
	shadow.scale = Vector3(0.1, 1.0, 0.1)
	create_tween().tween_property(shadow, "scale", Vector3(0.8, 1.0, 0.8), 0.45)
	var t := create_tween()
	t.tween_property(coal, "position", Vector3(0.0, g - 0.02, 0.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(coal, "rotation", Vector3(0.0, 0.0, 0.0), 0.45)
	t.tween_callback(func() -> void:
		_word("NAUGHTY!", Color("ff4f5a"), Vector3(0.0, 0.92, 0.0), 92)
		var soot := _burst("puff", false, 12, 0.9, 0.4, [Color("4a4850", 0.0), Color("3a3842", 0.85), Color("2a2830", 0.0)], 0.8, 1.6, Vector3(0, 0.5, 0), 0.25)
		soot.position.y = g + 0.1
		_burst("dot", false, 16, 0.6, 0.08, [Color("2a2830"), Color("4a4850")], 1.2, 2.4, Vector3(0, -7.0, 0), 0.2)
		var mark := _decal("crack", Color(0.12, 0.11, 0.13, 0.85), Vector3(0.0, g + 0.006, 0.0))
		mark.scale = Vector3(1.3, 1.0, 1.3))
	t.tween_property(coal, "position:y", g + 0.12, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(coal, "position:y", g - 0.02, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(0.4)
	t.tween_property(coal, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(shadow, "scale", Vector3(0.01, 1.0, 0.01), 0.2)


func _party_horn() -> void:
	var toward := _toward()
	var holder := Node3D.new()
	add_child(holder)
	var mouth := _src + Vector3(0.0, 0.5, 0.0)
	var tip := Vector3(0.0, 0.14, 0.0) + toward * 0.05
	holder.position = mouth
	holder.basis = _look((tip - mouth).normalized())
	var reach := (tip - mouth).length()
	holder.add_child(PropKit.model("kill_horn_mouth", [
		PropKit.pt("ffcf3f", ShapeKit.cylinder(0.035, 0.028, 0.14, 12), Vector3(0.0, 0.0, 0.07), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("3d8bff", ShapeKit.torus(0.03, 0.045, 12, 4), Vector3(0.0, 0.0, 0.0), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
	]))
	var parts: Array = []
	var stripes := ["ff3d7f", "ffffff", "3d8bff", "ffffff", "ffcf3f", "ffffff"]
	for i in stripes.size():
		parts.append(PropKit.pt(stripes[i], ShapeKit.cylinder(0.042, 0.042, 1.0 / stripes.size(), 12), Vector3(0.0, 0.0, -(i + 0.5) / stripes.size()), Vector3(PI / 2.0, 0.0, 0.0), 0.01))
	var tube := PropKit.model("kill_horn_tube", parts)
	holder.add_child(tube)
	tube.scale = Vector3(1.0, 1.0, 0.02)
	var curl := PropKit.model("kill_horn_curl", [PropKit.pt("ff3d7f", ShapeKit.torus(0.045, 0.09, 16, 6), Vector3.ZERO, Vector3(0.0, 0.0, PI / 2.0), 0.01)])
	holder.add_child(curl)
	holder.scale = Vector3.ONE * 0.01
	var unroll := func(k: float) -> void:
		tube.scale = Vector3(1.0, 1.0, maxf(k * reach, 0.02))
		curl.position = Vector3(0.0, 0.0, -k * reach)
		curl.scale = Vector3.ONE * lerpf(1.6, 0.4, k)
	unroll.call(0.0)
	var t := create_tween()
	t.tween_property(holder, "scale", Vector3.ONE * 1.6, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.06)
	t.tween_method(unroll, 0.0, 1.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.25)
	t.tween_method(unroll, 1.0, 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(holder, "scale", Vector3.ONE * 0.01, 0.14)
	t.tween_callback(holder.hide)
	_after(0.32, func() -> void:
		_word("TOOOT!", Color("ff3d7f"), Vector3(0.0, 0.92, 0.0), 96)
		var confetti := _burst("square", false, 30, 1.0, 0.1, [Color.WHITE, Color.WHITE], 1.8, 3.2, Vector3(0, -3.0, 0), 0.15)
		confetti.color_initial_ramp = FxTextures.rainbow()
		confetti.angular_velocity_min = -600.0
		confetti.angular_velocity_max = 600.0
		_burst("star", true, 10, 0.6, 0.16, [Color("ffffff"), Color("ffcf3f")], 1.0, 2.0, Vector3.ZERO, 0.1))


func _heartbreaker() -> void:
	var heart := Node3D.new()
	add_child(heart)
	var face := _facing_camera()
	heart.basis = face
	heart.position = Vector3(0.0, 0.78, 0.0)
	var halves: Array[Node3D] = []
	for side: int in [-1, 1]:
		var half := PropKit.model("kill_heart_half_%d" % side, [
			PropKit.pt("ff2f5f|g0.45", ShapeKit.prism(_heart_half(side), 0.09, 0.0), Vector3.ZERO),
			PropKit.pt("ff8fb0", ShapeKit.sphere(0.035), Vector3(0.1 * side, 0.12, -0.05), Vector3.ZERO, 0.0),
		])
		heart.add_child(half)
		halves.append(half)
	heart.scale = Vector3.ONE * 0.01
	var t := create_tween()
	t.tween_property(heart, "scale", Vector3.ONE * 1.6, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 2:
		t.tween_property(heart, "scale", Vector3.ONE * 1.85, 0.06)
		t.tween_property(heart, "scale", Vector3.ONE * 1.6, 0.08)
	t.tween_property(heart, "position:y", 0.35, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# Crack! The halves fall apart.
	for i in 2:
		var half := halves[i]
		var side := -1.0 if i == 0 else 1.0
		var f := create_tween()
		f.tween_interval(0.5)
		f.tween_property(half, "position", Vector3(side * 0.16, -0.25, 0.0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		f.parallel().tween_property(half, "rotation:z", -side * 0.8, 0.4)
		f.tween_property(half, "scale", Vector3.ONE * 0.01, 0.14)
	_after(0.5, func() -> void:
		_word("HEARTBREAK!", Color("ff6f9f"), Vector3(0.0, 0.92, 0.0), 76)
		_burst("heart", false, 14, 0.9, 0.18, [Color("ffffff"), Color("ffc2e0"), Color("ff2f5f")], 1.0, 2.2, Vector3(0, 0.4, 0), 0.25)
		_burst("shard", false, 10, 0.6, 0.12, [Color("ff2f5f"), Color("ff8fb0")], 1.2, 2.4, Vector3(0, -5.0, 0), 0.15)
		_ground_ring(Color("ff2f5f"), 2.0))


## Half a heart (side -1 left, 1 right), split down the middle along a jagged crack.
static func _heart_half(side: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 14
	for i in steps + 1:
		var a := PI * i / steps
		var t := a if side > 0 else TAU - a
		points.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * (0.22 / 16.0))
	var top := points[0]
	var bottom := points[steps]
	var crack := [Vector2(0.016, 0.0), Vector2(-0.014, 0.0), Vector2(0.018, 0.0), Vector2(-0.014, 0.0)]
	for k in crack.size():
		var p: Vector2 = bottom.lerp(top, 0.34 + 0.15 * k) + crack[k]  # Clear of the narrow tip, so the bevel stays clean.
		points.append(p)
	if side < 0:
		points.reverse()  # Both halves wound the same way, so their outlines grow the same way.
	return points


func _water_blaster() -> void:
	var toward := _toward()
	_prop_on_winner("kill_water_blaster", [
		PropKit.pt("27c98f", ShapeKit.box(Vector3(0.12, 0.1, 0.3), 0.04, 0.012), Vector3(0.0, 0.0, -0.02)),
		PropKit.pt("ff8a1f", ShapeKit.sphere(0.075, -1.0, 14), Vector3(0.0, 0.1, 0.05)),
		PropKit.pt("6fd0ff|a0.7", ShapeKit.sphere(0.05, -1.0, 10), Vector3(0.0, 0.11, 0.05), Vector3.ZERO, 0.0),
		PropKit.pt("ffd23f", ShapeKit.cylinder(0.022, 0.03, 0.14, 10), Vector3(0.0, 0.01, -0.22), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ff8a1f", ShapeKit.box(Vector3(0.06, 0.16, 0.08), 0.02, 0.008), Vector3(0.0, -0.1, 0.07), Vector3(-0.3, 0.0, 0.0)),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.05, 0.1, 0.05), 0.015, 0.006), Vector3(0.0, -0.08, -0.08), Vector3(0.2, 0.0, 0.0)),
	], 0.34, 0.75)
	var nozzle := _src + Vector3(0.0, 0.34 * LIFT + 0.02, 0.0) + toward * minf(0.52, _src.length() * 0.55)
	var stream := FxSprites.particles("drop", false, 40, 0.28, 0.13)
	stream.local_coords = false
	stream.direction = (Vector3(0.0, 0.12, 0.0) + toward * 0.15 - nozzle).normalized()
	stream.spread = 4.0
	stream.initial_velocity_min = 5.5
	stream.initial_velocity_max = 6.5
	stream.gravity = Vector3(0.0, -3.0, 0.0)
	stream.angle_min = 0.0
	stream.angle_max = 0.0
	stream.color_ramp = FxTextures.gradient([Color("dff3ff"), Color("6fd0ff"), Color("2f9ff0")], false)
	stream.position = nozzle
	stream.emitting = false
	add_child(stream)
	_after(0.05, func() -> void: stream.emitting = true)
	_after(0.42, func() -> void: stream.emitting = false)
	_after(0.2, func() -> void:
		var drip := _burst("dot", false, 14, 0.5, 0.08, [Color("ffffff"), Color("6fd0ff")], 0.8, 1.8, Vector3(0, -7.0, 0), 0.15)
		drip.position.y = 0.0)
	_after(0.3, func() -> void:
		_word("SPLOOSH!", Color("6fd0ff"), Vector3(0.0, 0.92, 0.0), 92)
		var splash := _burst("dot", false, 26, 0.7, 0.12, [Color("ffffff"), Color("bfe8ff"), Color("2f9ff0")], 1.8, 3.4, Vector3(0, -7.0, 0), 0.15)
		splash.spread = 70.0
		var pool := _decal("puff", Color(0.35, 0.72, 1.0, 0.7), Vector3(0.0, -position.y + 0.036, 0.0))
		pool.scale = Vector3(1.4, 1.0, 1.4)
		create_tween().tween_property(pool.material_override, "albedo_color:a", 0.0, 0.5).set_delay(0.7))


func _turkey_peck() -> void:
	var said: Array = []
	var g := -position.y + 0.02
	var spot := _side_spot(0.6)
	var turkey := Node3D.new()
	add_child(turkey)
	turkey.position = spot + Vector3(0.0, g, 0.0)
	turkey.basis = Basis.looking_at(-spot.normalized(), Vector3.UP)
	var feather := PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.04, 0.05), Vector2(0.045, 0.15), Vector2(0.0, 0.22), Vector2(-0.045, 0.15), Vector2(-0.04, 0.05)])
	var parts: Array = [
		PropKit.pt("8a5a2a", ShapeKit.sphere(0.15, 0.26, 16), Vector3(0.0, 0.2, 0.02)),
		PropKit.pt("ffb020", ShapeKit.cylinder(0.012, 0.012, 0.1, 6), Vector3(0.05, 0.05, 0.0), Vector3.ZERO, 0.006),
		PropKit.pt("ffb020", ShapeKit.cylinder(0.012, 0.012, 0.1, 6), Vector3(-0.05, 0.05, 0.0), Vector3.ZERO, 0.006),
		PropKit.pt("6a4420", ShapeKit.sphere(0.07, 0.12, 10), Vector3(0.12, 0.2, 0.02), Vector3(0.0, 0.0, 0.3), 0.01),
		PropKit.pt("6a4420", ShapeKit.sphere(0.07, 0.12, 10), Vector3(-0.12, 0.2, 0.02), Vector3(0.0, 0.0, -0.3), 0.01),
	]
	var colors := ["c8341c", "ff8a1f", "ffcf3f", "8a5a2a", "ffcf3f", "ff8a1f", "c8341c"]
	for k in colors.size():
		var a := lerpf(-1.25, 1.25, k / 6.0)
		parts.append(PropKit.pt(colors[k], ShapeKit.prism(feather, 0.018, 0.004), Vector3(sin(a) * 0.12, 0.22 + cos(a) * 0.12, 0.13), Vector3(0.0, 0.0, -a), 0.01))
	var tail := PropKit.model("kill_turkey_body", parts)
	turkey.add_child(tail)
	var neck := Node3D.new()
	neck.position = Vector3(0.0, 0.28, -0.08)
	turkey.add_child(neck)
	neck.add_child(PropKit.model("kill_turkey_head", [
		PropKit.pt("a87048", ShapeKit.capsule(0.04, 0.16, 8), Vector3(0.0, 0.06, -0.02), Vector3(-0.3, 0.0, 0.0)),
		PropKit.pt("e8d0c0", ShapeKit.sphere(0.055), Vector3(0.0, 0.15, -0.05)),
		PropKit.pt("ffcf3f", ShapeKit.cone(0.022, 0.06, 6), Vector3(0.0, 0.15, -0.12), Vector3(-PI / 2.0, 0.0, 0.0), 0.006),
		PropKit.pt("e8344e", ShapeKit.capsule(0.016, 0.07, 6), Vector3(0.0, 0.1, -0.1), Vector3.ZERO, 0.006),
		PropKit.pt("1d1736", ShapeKit.sphere(0.012), Vector3(0.03, 0.17, -0.09), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.012), Vector3(-0.03, 0.17, -0.09), Vector3.ZERO, 0.0),
	]))
	turkey.scale = Vector3.ONE * 0.01
	var t := create_tween()
	t.tween_property(turkey, "scale", Vector3.ONE * 1.7, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(tail, "scale", Vector3(1.15, 1.15, 1.0), 0.08)
	t.tween_property(tail, "scale", Vector3.ONE, 0.08)
	var peck := create_tween()
	peck.tween_interval(0.18)
	for k in 3:
		var big := k == 2
		peck.tween_property(neck, "rotation:x", -0.5 if not big else -0.15, 0.05)
		peck.tween_property(neck, "rotation:x", 0.9 if not big else 1.25, 0.06 if not big else 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		peck.tween_property(neck, "rotation:x", 0.0, 0.06)
	_after(0.25, func() -> void: said.append(_word("GOBBLE!", Color("ff8a1f"), spot + Vector3(0.0, 0.95, 0.0), 76)))
	_after(0.62, func() -> void:
		_hush(said)
		_word("PECK!", Color("ffcf3f"), Vector3(0.0, 0.92, 0.0), 90)
		_burst("star", false, 10, 0.6, 0.18, [Color("fff1b0"), Color("ffd24a"), Color("ff9f1c")], 1.2, 2.4, Vector3(0, -2.0, 0), 0.12)
		var fluff := _burst("leaf", false, 10, 1.0, 0.16, [Color("c8341c"), Color("ff8a1f"), Color("ffcf3f")], 0.8, 1.6, Vector3(0, -1.0, 0), 0.2)
		fluff.position = spot + Vector3(0.0, 0.2, 0.0))
	var leave := create_tween()
	leave.tween_interval(0.95)
	leave.tween_property(turkey, "position", spot * 2.2 + Vector3(0.0, g, 0.0), 0.35)
	leave.parallel().tween_property(turkey, "scale", Vector3.ONE * 0.01, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	leave.tween_callback(turkey.hide)


# --- Helpers for the newer action kills ----------------------------------------------------------

## Sideways from the winner's line of attack (right-handed with _toward()).
func _across() -> Vector3:
	var a := _toward().cross(Vector3.UP)
	return a.normalized() if a.length() > 0.01 else Vector3.RIGHT


## A bright line from `a` to `b` (arcs, lasers, gusts) turned about its length to face the camera,
## so it reads from a low view as well as from above.
func _ray(a: Vector3, b: Vector3, width: float, color: Color, hold := 0.1) -> MeshInstance3D:
	var line := _streak(a, b, width, color, hold)
	var axis := (b - a).normalized() if (b - a).length() > 0.001 else Vector3.UP
	var eye := Vector3(0.0, 4.0, 4.0)
	var viewport := get_viewport()
	var cam := viewport.get_camera_3d() if viewport else null
	if cam != null:
		eye = to_local(cam.global_position)
	var side := axis.cross(eye - (a + b) * 0.5)
	if side.length() > 0.001:
		side = side.normalized()
		line.basis = Basis(side, axis, side.cross(axis).normalized())
	return line


## The side of the line of attack nearer the camera, so what runs beside it stays in view.
func _near_side() -> Vector3:
	var across := _across()
	return across if _camera_dir().dot(across) >= 0.0 else -across


## Basis.looking_at that copes with straight up and down.
static func _look(dir: Vector3) -> Basis:
	return Basis.looking_at(dir, Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD)


## Pops `node` in to `full` scale after `delay`.
func _pop_in(node: Node3D, delay: float, full: Vector3, time := 0.16) -> void:
	node.scale = Vector3.ONE * 0.01
	var t := create_tween()
	if delay > 0.0:
		t.tween_interval(delay)
	t.tween_property(node, "scale", full, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Shrinks `node` away after `delay`.
func _pop_out(node: Node3D, delay: float, time := 0.18) -> void:
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(node, "scale", Vector3.ONE * 0.01, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(node.hide)


## Like _prop_on_winner, but returns the model inside an aimed holder, so the model can turn on
## its own (a fan waving) while the holder pops in and out.
func _held_prop(key: String, parts: Array, height: float, stay: float) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	holder.position = _src + Vector3(0.0, height * LIFT, 0.0)
	var aim := Basis.looking_at(_toward(), Vector3.UP)
	holder.basis = aim.scaled(Vector3.ONE * 0.01)
	var t := create_tween()
	t.tween_method(_scale_basis.bind(holder, aim), 0.01, 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(stay)
	t.tween_method(_scale_basis.bind(holder, aim), 1.0, 0.01, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(holder.hide)
	var model := PropKit.model(key, parts)
	holder.add_child(model)
	return model


## Across the board toward the camera that's watching (else toward the winner).
func _camera_dir() -> Vector3:
	var dir := _src
	var viewport := get_viewport()
	var cam := viewport.get_camera_3d() if viewport else null
	if cam != null:
		dir = to_local(cam.global_position)
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.01 else Vector3.BACK


## A turn about the vertical whose -Z faces the camera, for props with a front (the frog, the heart).
func _facing_camera() -> Basis:
	return Basis.looking_at(_camera_dir(), Vector3.UP)


## Turns a held prop part-way toward the camera, so a flat one (a fan, a shield) isn't seen edge-on
## when the attack runs across the view.
func _turn_to_camera(model: Node3D, amount: float) -> void:
	model.rotation.y = -amount * signf(_camera_dir().dot(_across()))


## A spot `dist` from the loser on the side away from the camera (so whatever stands there shows
## over the loser), clear of the winner.
func _side_spot(dist: float) -> Vector3:
	var cam := _camera_dir()
	var side := cam.cross(Vector3.UP).normalized()
	var winner := Vector3(_src.x, 0.0, _src.z)
	var spot := (-cam * 0.75 + side * 0.66).normalized() * dist
	if spot.distance_to(winner) < 0.75:
		spot = (-cam * 0.75 - side * 0.66).normalized() * dist
	return spot


# --- Building blocks --------------------------------------------------------------------------

## One-shot omnidirectional burst.
func _burst(shape: String, additive: bool, amount: int, lifetime: float, size: float, colors: Array,
		speed_min: float, speed_max: float, gravity: Vector3, radius := 0.1) -> CPUParticles3D:
	var p := FxTextures.particles(shape, additive, int(amount * clampf(_strength, 0.6, 1.4)), lifetime, size)
	p.one_shot = true
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed_min * _strength
	p.initial_velocity_max = speed_max * _strength
	p.gravity = gravity
	FxTextures.random_angle(p, shape)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(0.7, 0.8), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient(colors)
	p.emitting = true
	add_child(p)
	return p


func _sphere(color: Color, radius: float, glow := true) -> MeshInstance3D:
	var s := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	s.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r * (1.6 if glow else 1.0), color.g * (1.6 if glow else 1.0), color.b * (1.6 if glow else 1.0), 0.95)
	s.material_override = m
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	return s


## Expanding decal ring on the board under the effect. Alpha-blended, so it keeps its colour on
## light boards instead of washing out to white.
func _ground_ring(color: Color, reach: float, shape := "glow_ring", additive := false) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	ring.mesh = plane
	ring.material_override = FxTextures.decal_material(shape, Color(color, 0.95), additive)
	ring.position.y = -position.y + 0.03
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var t := create_tween().set_parallel(true)
	t.tween_property(ring, "scale", Vector3(reach, 1.0, reach) * _strength, 0.5).from(Vector3(0.2, 1.0, 0.2)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(ring.material_override, "albedo_color:a", 0.0, 0.6).set_delay(0.3)
	return ring


func _flash(color: Color, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy * _strength
	light.omni_range = 3.2
	add_child(light)
	create_tween().tween_property(light, "light_energy", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _stop_emitting(id: int) -> void:
	var p := instance_from_id(id) as CPUParticles3D
	if p != null:
		p.emitting = false
