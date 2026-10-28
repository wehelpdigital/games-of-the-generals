class_name ClipStyles
extends RefCounted
## Battle Clips (shop category "clip"): how the VS clash cut-in plays out when your piece wins.
## The winner's badge does something to the loser's badge (fires a bazooka, casts a fireball,
## calls a kraken...), then the loser gets its X as usual. The winner's equipped style plays for
## both players; ties keep the classic clip. Each style's animation is ClipDirector.act_<act>.
##
## Item fields: name, rarity, desc, swatch, act, sound (SoundIndex name), lead (seconds the sound
## starts before the hit), and optional charge (a sound as the act begins: powering up) and
## season / collection for the shop's shelves.
##
## The Anime Power set is generic power moves from the genre (charged beams, energy orbs, spinning
## kicks, rapid barrages) with names and looks of our own: no move, character or show is copied.

const CLASSIC := "clip_classic"

const STYLES := {
	"clip_classic": {"name": "Classic Clash", "rarity": "common", "act": "", "sound": "clash_hit", "lead": 0.0,
		"desc": "The original VS clash: badges collide and the loser gets the X.", "swatch": [Color("ffcf3f"), Color("ff4f8b")]},
	# Firepower
	"clip_bazooka": {"name": "Bazooka Blast", "rarity": "rare", "act": "bazooka", "sound": "kill_bazooka", "lead": 0.45,
		"desc": "Your badge shoulders a bazooka. KA-BOOM!", "swatch": [Color("5d8a3a"), Color("ff7a12")], "collection": "military_classic"},
	"clip_cannon_barrage": {"name": "Cannon Barrage", "rarity": "rare", "act": "cannon_barrage", "sound": "kill_pirate_cannon", "lead": 0.4,
		"desc": "Three cannonballs, no mercy.", "swatch": [Color("3a3f52"), Color("d9a35c")], "collection": "treasure_seas"},
	"clip_airstrike": {"name": "Airstrike", "rarity": "epic", "act": "airstrike", "sound": "kill_airstrike", "lead": 0.5,
		"desc": "A toy jet swoops over and drops a whistling bomb.", "swatch": [Color("b9c2d6"), Color("e63946")], "collection": "military_classic"},
	"clip_orbital_laser": {"name": "Orbital Laser", "rarity": "legendary", "act": "orbital_laser", "sound": "kill_orbital_laser", "lead": 0.35,
		"desc": "A satellite takes aim from orbit. Zzzap!", "swatch": [Color("3d8bff"), Color("9fe3ff")], "collection": "space_opera"},
	"clip_missile_lock": {"name": "Missile Lock", "rarity": "epic", "act": "missile_lock", "sound": "kill_bazooka", "lead": 0.45,
		"desc": "Target acquired. A homing rocket does the rest.", "swatch": [Color("e9e4f0"), Color("ff4f8b")], "collection": "military_classic"},
	"clip_grenade_toss": {"name": "Grenade Toss", "rarity": "common", "act": "grenade_toss", "sound": "kill_ka_boom", "lead": 0.4,
		"desc": "Lob, bounce, BOOM.", "swatch": [Color("5d8a3a"), Color("ffcf3f")], "collection": "military_classic"},
	# Magic
	"clip_wizard_fireball": {"name": "Wizard Fireball", "rarity": "rare", "act": "wizard_fireball", "sound": "kill_wizard_fireball", "lead": 0.45,
		"desc": "A pointy hat, a twirl of the wand and a roaring fireball.", "swatch": [Color("8b5cf6"), Color("ff7a12")], "collection": "fantasy_kingdom"},
	"clip_lightning_spell": {"name": "Lightning Spell", "rarity": "rare", "act": "lightning_spell", "sound": "kill_lightning_strike", "lead": 0.05,
		"desc": "Storm clouds gather over the loser. CRACK!", "swatch": [Color("6e678c"), Color("ffcf3f")], "collection": "greek_gods"},
	"clip_ice_spell": {"name": "Ice Spell", "rarity": "rare", "act": "ice_spell", "sound": "kill_freeze_ray", "lead": 0.4,
		"desc": "Frozen solid, then shattered.", "swatch": [Color("9fe3ff"), Color("3d8bff")], "collection": "ice_snow"},
	"clip_earth_shaman": {"name": "Earth Shaman", "rarity": "epic", "act": "earth_shaman", "sound": "kill_earth_shaman", "lead": 0.45,
		"desc": "The ground cracks open and the loser drops right in.", "swatch": [Color("8a5a2b"), Color("27c98f")], "collection": "nature_garden"},
	"clip_black_hole": {"name": "Black Hole", "rarity": "legendary", "act": "black_hole", "sound": "kill_black_hole", "lead": 0.1,
		"desc": "A tiny black hole opens and swallows the loser whole.", "swatch": [Color("1d1736"), Color("8b5cf6")], "collection": "space_opera"},
	"clip_shrink_ray": {"name": "Shrink Ray", "rarity": "epic", "act": "shrink_ray", "sound": "kill_freeze_ray", "lead": 0.4,
		"desc": "Zap! The loser is now pocket-sized.", "swatch": [Color("27c98f"), Color("ff4f8b")], "collection": "comic_hero"},
	"clip_hypnosis": {"name": "Hypnosis", "rarity": "epic", "act": "hypnosis", "sound": "kill_wand_twinkle", "lead": 0.3,
		"desc": "You are getting very sleepy... and very eliminated.", "swatch": [Color("fff8ec"), Color("8b5cf6")], "collection": "magical_sparkle"},
	# Martial
	"clip_ninja_slash": {"name": "Ninja Slash", "rarity": "rare", "act": "ninja_slash", "sound": "kill_ninja_slash", "lead": 0.35,
		"desc": "A blur, a flash of steel, and the loser falls in two.", "swatch": [Color("1d1736"), Color("e63946")], "collection": "ninja_clan"},
	"clip_sumo_shove": {"name": "Sumo Shove", "rarity": "common", "act": "sumo_shove", "sound": "kill_giant_stomp", "lead": 0.3,
		"desc": "Stomp, stomp, SHOVE! Right out of the ring.", "swatch": [Color("ffcf3f"), Color("c46a2f")]},
	"clip_boxing_ko": {"name": "Boxing K.O.", "rarity": "common", "act": "boxing_ko", "sound": "kill_boxing_glove", "lead": 0.4,
		"desc": "One big glove, one big K.O.", "swatch": [Color("e63946"), Color("fff8ec")], "collection": "comic_hero"},
	"clip_samurai_duel": {"name": "Samurai Duel", "rarity": "epic", "act": "samurai_duel", "sound": "kill_katana_draw", "lead": 0.4,
		"desc": "They pass each other in silence. Then the loser falls.", "swatch": [Color("e9eef7"), Color("e63946")], "collection": "samurai_ronin"},
	"clip_kung_fu_kick": {"name": "Kung Fu Kick", "rarity": "rare", "act": "kung_fu_kick", "sound": "kill_boxing_glove", "lead": 0.35,
		"desc": "A flying kick with a headband flourish. HI-YAH!", "swatch": [Color("e63946"), Color("ffcf3f")]},
	# Creatures
	"clip_kraken_drag": {"name": "Kraken Drag", "rarity": "legendary", "act": "kraken_drag", "sound": "kill_kraken", "lead": 0.45,
		"desc": "Water churns, tentacles rise and drag the loser under.", "swatch": [Color("2a63d8"), Color("8b5cf6")], "collection": "treasure_seas"},
	"clip_dragon_breath": {"name": "Dragon Breath", "rarity": "legendary", "act": "dragon_breath", "sound": "kill_dragon_breath", "lead": 0.4,
		"desc": "A little dragon pops out and toasts the loser.", "swatch": [Color("27c98f"), Color("ff7a12")], "collection": "fantasy_kingdom"},
	"clip_shark_bite": {"name": "Shark Bite", "rarity": "epic", "act": "shark_bite", "sound": "kill_wave_crash", "lead": 0.3,
		"desc": "A fin circles closer... closer... CHOMP!", "swatch": [Color("6c8ba8"), Color("2a63d8")], "collection": "ocean_water"},
	"clip_dino_stomp": {"name": "Dino Stomp", "rarity": "epic", "act": "dino_stomp", "sound": "kill_giant_stomp", "lead": 0.3,
		"desc": "A giant claw foot comes down from the sky. STOMP!", "swatch": [Color("27c98f"), Color("8a5a2b")], "collection": "kaiju_attack"},
	# Silly
	"clip_giant_anvil": {"name": "Giant Anvil", "rarity": "rare", "act": "giant_anvil", "sound": "kill_anvil_drop", "lead": 0.45,
		"desc": "Look up. Too late. CLANG!", "swatch": [Color("4a4f64"), Color("b9c2d6")], "collection": "toys_fun"},
	"clip_banana_slip": {"name": "Banana Slip", "rarity": "common", "act": "banana_slip", "sound": "taunt_banana_peel", "lead": 0.4,
		"desc": "A banana peel, a slip, a spin and a splat.", "swatch": [Color("ffcf3f"), Color("8a5a2b")], "collection": "toys_fun"},
	"clip_pie_splat": {"name": "Pie Splat", "rarity": "common", "act": "pie_splat", "sound": "taunt_cream_pie", "lead": 0.4,
		"desc": "Cream pie, straight to the badge.", "swatch": [Color("fff8ec"), Color("e0a060")], "collection": "cute_candy"},
	"clip_rubber_chicken": {"name": "Rubber Chicken", "rarity": "rare", "act": "rubber_chicken", "sound": "taunt_rubber_chicken", "lead": 0.3,
		"desc": "BWAAAK! Defeated by poultry.", "swatch": [Color("ffcf3f"), Color("e63946")], "collection": "toys_fun"},
	"clip_hammer_bonk": {"name": "Hammer Bonk", "rarity": "common", "act": "hammer_bonk", "sound": "kill_anvil_drop", "lead": 0.4,
		"desc": "A cartoon mallet and a very flat badge.", "swatch": [Color("c46a2f"), Color("d9a35c")], "collection": "toys_fun"},
	# Sci-fi
	"clip_ufo_abduction": {"name": "UFO Abduction", "rarity": "epic", "act": "ufo_abduction", "sound": "kill_ufo_abduction", "lead": 0.45,
		"desc": "A saucer hums overhead and beams the loser up.", "swatch": [Color("b9c2d6"), Color("27c98f")], "collection": "space_opera"},
	"clip_mech_punch": {"name": "Mech Punch", "rarity": "epic", "act": "mech_punch", "sound": "kill_rocket_punch", "lead": 0.4,
		"desc": "A rocket-powered robot fist. Ka-CHUNK!", "swatch": [Color("8a94ad"), Color("ff7a12")], "collection": "giant_robots"},
	# Collections
	"clip_wave_wipeout": {"name": "Wave Wipeout", "rarity": "epic", "act": "wave_wipeout", "sound": "kill_wave_crash", "lead": 0.4,
		"desc": "A woodblock-print wave curls over and sweeps the loser away.", "swatch": [Color("2a63d8"), Color("fff8ec")], "collection": "great_wave"},
	"clip_lasso_yank": {"name": "Lasso Yank", "rarity": "rare", "act": "lasso_yank", "sound": "kill_quick_draw", "lead": 0.35,
		"desc": "Yee-haw! Roped and yanked right off the screen.", "swatch": [Color("d9a35c"), Color("8a5a2b")], "collection": "wild_west"},
	"clip_glitch_out": {"name": "Glitch Out", "rarity": "epic", "act": "glitch_out", "sound": "kill_glitch_out", "lead": 0.2,
		"desc": "The loser's badge fragments into corrupted pixels.", "swatch": [Color("ff2fb9"), Color("12d8f0")], "collection": "cyber_neon"},
	"clip_game_over": {"name": "Game Over", "rarity": "rare", "act": "game_over", "sound": "kill_game_over", "lead": 0.2,
		"desc": "Pixel explosion, insert coin.", "swatch": [Color("3d8bff"), Color("ffcf3f")], "collection": "arcade_8bit"},
	"clip_thunder_hammer": {"name": "Thunder Hammer", "rarity": "epic", "act": "thunder_hammer", "sound": "kill_thunder_hammer", "lead": 0.35,
		"desc": "A rune hammer comes down with the thunder.", "swatch": [Color("9aa4bd"), Color("3d8bff")], "collection": "norse_vikings"},
	# Holidays
	"clip_pumpkin_smash": {"name": "Pumpkin Smash", "rarity": "epic", "act": "pumpkin_smash", "sound": "kill_ghost_pop", "lead": 0.35,
		"desc": "A grinning jack-o'-lantern lands with a spooky splat.", "swatch": [Color("ff7a12"), Color("1d1736")], "season": "halloween"},
	"clip_gift_surprise": {"name": "Gift Box Surprise", "rarity": "epic", "act": "gift_surprise", "sound": "kill_gift_box", "lead": 0.4,
		"desc": "A present for the loser! It's a ribbon explosion.", "swatch": [Color("e63946"), Color("ffcf3f")], "season": "christmas"},
	"clip_firework_finale": {"name": "Firework Finale", "rarity": "epic", "act": "firework_finale", "sound": "kill_firecracker", "lead": 0.35,
		"desc": "Light the fuse and ring in the new year.", "swatch": [Color("3d8bff"), Color("ffcf3f")], "season": "new_year"},
	"clip_cupid_arrow": {"name": "Cupid's Arrow", "rarity": "epic", "act": "cupid_arrow", "sound": "kill_cupid_arrow", "lead": 0.4,
		"desc": "Struck by love. Out of the game, but happy.", "swatch": [Color("ff4f8b"), Color("fff5f8")], "season": "valentines"},
	"clip_lion_dance": {"name": "Lion Dance", "rarity": "epic", "act": "lion_dance", "sound": "kill_lion_dance", "lead": 0.4,
		"desc": "Drums, a bobbing lion head and a shower of gold.", "swatch": [Color("e63946"), Color("ffcf3f")], "season": "lunar_new_year"},
	"clip_hay_bale_roll": {"name": "Hay Bale Roll", "rarity": "epic", "act": "hay_bale_roll", "sound": "kill_catapult", "lead": 0.4,
		"desc": "Harvest time: a hay bale rolls the loser flat.", "swatch": [Color("e8c15a"), Color("c79a2e")], "season": "thanksgiving"},
	"clip_beach_ball_bonk": {"name": "Beach Ball Bonk", "rarity": "epic", "act": "beach_ball_bonk", "sound": "taunt_beach_ball", "lead": 0.3,
		"desc": "Summer volley! Bonk, bounce, out.", "swatch": [Color("3d8bff"), Color("ffcf3f")], "season": "summer"},
	"clip_palayok_smash": {"name": "Palayok Smash", "rarity": "epic", "act": "palayok_smash", "sound": "taunt_palayok", "lead": 0.3,
		"desc": "Fiesta time! The pot breaks and candy goes everywhere.", "swatch": [Color("c46a2f"), Color("ff4f8b")], "season": "fiesta"},
	# Anime Power
	"clip_overdrive_beam": {"name": "Overdrive Beam", "rarity": "legendary", "act": "overdrive_beam", "sound": "kill_orbital_laser", "lead": 0.5,
		"charge": "kill_generic_windup", "desc": "Charge up, then let rip: a beam big enough to blast the loser right off the screen.",
		"swatch": [Color("e63946"), Color("ff9f1c")], "collection": "anime_power"},
	"clip_solar_orb": {"name": "Solar Orb", "rarity": "legendary", "act": "solar_orb", "sound": "kill_meteor_call", "lead": 0.39,
		"charge": "aura_holy", "desc": "A blazing orb gathered overhead, then slammed straight down.",
		"swatch": [Color("ff7a12"), Color("fff3b0")], "collection": "anime_power"},
	"clip_tempest_orb": {"name": "Tempest Orb", "rarity": "epic", "act": "tempest_orb", "sound": "kill_pocket_wormhole", "lead": 0.49,
		"charge": "aura_electric", "desc": "A howling, swirling orb, ground right into the loser.",
		"swatch": [Color("8b5cf6"), Color("b8fff0")], "collection": "anime_power"},
	"clip_blaze_uppercut": {"name": "Blaze Uppercut", "rarity": "rare", "act": "blaze_uppercut", "sound": "kill_rocket_punch", "lead": 0.53,
		"charge": "aura_fire", "desc": "Your badge catches fire and launches the loser sky-high.",
		"swatch": [Color("e63946"), Color("ffcf3f")], "collection": "anime_power"},
	"clip_shadow_swarm": {"name": "Shadow Swarm", "rarity": "epic", "act": "shadow_swarm", "sound": "kill_giant_stomp", "lead": 0.5,
		"desc": "Poof! Six shadow copies of your badge dogpile the loser.", "swatch": [Color("3a2f6a"), Color("b9c2d6")], "collection": "anime_power"},
	"clip_cyclone_kick": {"name": "Cyclone Kick", "rarity": "rare", "act": "cyclone_kick", "sound": "kill_tornado", "lead": 0.5,
		"desc": "A spinning whirlwind of hits. Round and round and OUT.", "swatch": [Color("2f6bd8"), Color("9fe3ff")], "collection": "anime_power"},
	"clip_energy_disc": {"name": "Energy Disc", "rarity": "epic", "act": "energy_disc", "sound": "kill_laser_disc", "lead": 0.5,
		"desc": "A spinning saw of pure energy that slices clean through.", "swatch": [Color("ff4f8b"), Color("ffd1e3")], "collection": "anime_power"},
	"clip_storm_strike": {"name": "Storm Strike", "rarity": "epic", "act": "storm_strike", "sound": "kill_plasma_blade", "lead": 0.5,
		"charge": "trail_electric", "desc": "Crackling power gathered in one strike, straight through the loser.",
		"swatch": [Color("8b5cf6"), Color("fff3b0")], "collection": "anime_power"},
	"clip_inferno_spiral": {"name": "Inferno Spiral", "rarity": "legendary", "act": "inferno_spiral", "sound": "kill_dragon_breath", "lead": 0.5,
		"charge": "aura_fire", "desc": "A rising spiral of flame carries your badge up through the loser.",
		"swatch": [Color("ff7a12"), Color("e63946")], "collection": "anime_power"},
	"clip_rapid_barrage": {"name": "Rapid Barrage", "rarity": "epic", "act": "rapid_barrage", "sound": "kill_boxing_glove", "lead": 0.45,
		"desc": "A blur of a hundred hits in a heartbeat. The last one counts.", "swatch": [Color("e9eef7"), Color("e63946")], "collection": "anime_power"},
	"clip_power_up_aura": {"name": "Power-Up Aura", "rarity": "rare", "act": "power_up_aura", "sound": "kill_fire_explosion", "lead": 0.47,
		"charge": "aura_fire", "desc": "Your badge powers up in a blazing aura, then strikes like a comet.",
		"swatch": [Color("ffb703"), Color("ff7a12")], "collection": "anime_power"},
	# Content wave 3: one new prop and way of winning each, in the badge-vs-badge staging.
	"clip_tsinelas": {"name": "Tsinelas Throw", "rarity": "common", "act": "tsinelas", "sound": "kill_boxing_glove", "lead": 0.37,
		"desc": "A flying rubber slipper that never misses. PAK!", "swatch": [Color("2f6bd8"), Color("e8344e")], "collection": "pinoy_life"},
	"clip_jeepney_rush": {"name": "Jeepney Rush", "rarity": "legendary", "act": "jeepney_rush", "sound": "kill_rocket_punch", "lead": 0.49,
		"desc": "Beep beep! A jeepney hops clean over your badge and bumps the loser off the screen. Para!", "swatch": [Color("dde1e8"), Color("e8344e")], "collection": "pinoy_life"},
	"clip_tinikling": {"name": "Tinikling Clap", "rarity": "rare", "act": "tinikling", "sound": "kill_lion_dance", "lead": 0.5,
		"desc": "Bamboo poles tap twice on the beat, then clap shut on the loser.", "swatch": [Color("8fbf4a"), Color("ff3d7f")], "season": "fiesta"},
	"clip_bowling": {"name": "Bowling Strike", "rarity": "rare", "act": "bowling", "sound": "kill_skate_ollie", "lead": 0.4,
		"desc": "The pins pop up, the ball rolls, and it's a STRIKE.", "swatch": [Color("3a2fb8"), Color("f6f4ee")], "collection": "classics"},
	"clip_snap_trap": {"name": "Snap Trap", "rarity": "epic", "act": "snap_trap", "sound": "kill_balete_roots", "lead": 0.55,
		"desc": "A giant snapping plant opens wide under the loser... CHOMP.", "swatch": [Color("4caf50"), Color("ff6f9f")], "collection": "nature_garden"},
	"clip_volcano": {"name": "Volcano Pop", "rarity": "legendary", "act": "volcano", "sound": "kill_earth_shaman", "lead": 0.35,
		"desc": "A volcano pushes up under the loser, rumbles, and erupts it sky-high.", "swatch": [Color("8a5a3a"), Color("ff7a12")], "collection": "lava_fire"},
	"clip_laser_drone": {"name": "Laser Grid", "rarity": "epic", "act": "laser_drone", "sound": "kill_plasma_blade", "lead": 0.32,
		"desc": "A security drone fans red lasers over the loser, then one beam slices through.", "swatch": [Color("2a2d40"), Color("ff2bd6")], "collection": "cyber_neon"},
	"clip_tesla_coil": {"name": "Tesla Coil", "rarity": "rare", "act": "tesla_coil", "sound": "kill_storm_caller", "lead": 0.55,
		"desc": "A brass coil crackles and arcs lightning into the loser.", "swatch": [Color("c8743a"), Color("9cf6ff")], "collection": "steampunk"},
	"clip_dynamite": {"name": "Dynamite Fuse", "rarity": "epic", "act": "dynamite", "sound": "kill_steam_cannon", "lead": 0.5,
		"desc": "Plunger down, the fuse fizzes along, and... KABOOM!", "swatch": [Color("d62f3a"), Color("a8743a")], "collection": "wild_west"},
	"clip_stone_gaze": {"name": "Stone Gaze", "rarity": "epic", "act": "stone_gaze", "sound": "kill_freeze_ray", "lead": 0.5,
		"desc": "A glint off a polished shield turns the loser to stone. It crumbles.", "swatch": [Color("c8943a"), Color("a39e94")], "collection": "greek_gods"},
	"clip_bakunawa": {"name": "Bakunawa Rise", "rarity": "legendary", "act": "bakunawa", "sound": "kill_wave_crash", "lead": 0.55,
		"desc": "The moon-eating sea serpent leaps from the water and swallows the loser whole.", "swatch": [Color("3d6bb8"), Color("ffcf3f")], "collection": "philippine_myths"},
	"clip_rainbow_beam": {"name": "Rainbow Beam", "rarity": "rare", "act": "rainbow_beam", "sound": "kill_wand_twinkle", "lead": 0.45,
		"desc": "A rainbow arches over to the loser and a star slides down it. Twinkle!", "swatch": [Color("ff4d6d"), Color("3d8bff")], "collection": "magical_sparkle"},
	"clip_speaker_blast": {"name": "Speaker Blast", "rarity": "rare", "act": "speaker_blast", "sound": "kill_mic_drop", "lead": 0.5,
		"desc": "The speaker thumps three times. The bass drop does the rest.", "swatch": [Color("2a2d40"), Color("ff4fa8")], "collection": "concert_stage"},
	"clip_gold_rush": {"name": "Gold Rush", "rarity": "legendary", "act": "gold_rush", "sound": "kill_star_shower", "lead": 0.5,
		"desc": "Coins rain from the sky and bury the loser in treasure. JACKPOT!", "swatch": [Color("ffcf3f"), Color("c88a1a")], "collection": "royal_gold"},
	"clip_cotton_candy": {"name": "Cotton Candy Cloud", "rarity": "common", "act": "cotton_candy", "sound": "kill_bubble_trap", "lead": 0.45,
		"desc": "A fluffy pink-and-blue cloud floats the loser away. Pop!", "swatch": [Color("ffb3d9"), Color("a8dcff")], "collection": "cute_candy"},
	"clip_fan_gust": {"name": "Paper Fan Gust", "rarity": "common", "act": "fan_gust", "sound": "kill_sakura_burst", "lead": 0.3,
		"desc": "Two waves of a paper fan and a gust of petals. Whoosh!", "swatch": [Color("ffd6e6"), Color("ff6f9f")], "collection": "sakura_blossom"},
	"clip_whirlpool": {"name": "Whirlpool", "rarity": "epic", "act": "whirlpool", "sound": "kill_kraken", "lead": 0.47,
		"desc": "The floor turns to swirling water and the loser spins down the drain.", "swatch": [Color("2a63d8"), Color("8fd0ff")], "collection": "ocean_water"},
	"clip_magnifier": {"name": "Sunny Magnifier", "rarity": "rare", "act": "magnifier", "sound": "kill_wizard_fireball", "lead": 0.55,
		"desc": "A magnifying glass focuses the sunshine into one hot spot. Sizzle!", "swatch": [Color("e8b850"), Color("ff7a12")], "collection": "sky_weather"},
	"clip_coffin_snap": {"name": "Coffin Snap", "rarity": "epic", "act": "coffin_snap", "sound": "kill_grave_grab", "lead": 0.24,
		"desc": "A coffin rises, its lid creaks open, the loser is gone... SLAM.", "swatch": [Color("5a3a4a"), Color("c9b8ff")], "collection": "spooky"},
	"clip_jack_in_box": {"name": "Jack-in-the-Box", "rarity": "common", "act": "jack_in_box", "sound": "kill_gift_box", "lead": 0.5,
		"desc": "Crank, crank... BOING! A spring-loaded clown bonks the loser flat.", "swatch": [Color("e8344e"), Color("3d8bff")], "collection": "toys_fun"},
	"clip_witch_hex": {"name": "Witch's Hex", "rarity": "epic", "act": "witch_hex", "sound": "kill_ghost_pop", "lead": 0.45,
		"desc": "A pointy hat, a green spell, and the loser is a frog. Ribbit!", "swatch": [Color("3a2a5a"), Color("7dff5a")], "season": "halloween"},
	"clip_lump_of_coal": {"name": "Lump of Coal", "rarity": "rare", "act": "lump_of_coal", "sound": "kill_anvil_drop", "lead": 0.5,
		"desc": "Someone's on the naughty list. THUD.", "swatch": [Color("2a2830"), Color("e8344e")], "season": "christmas"},
	"clip_party_horn": {"name": "Party Horn", "rarity": "common", "act": "party_horn", "sound": "kill_confetti", "lead": 0.18,
		"desc": "A party horn unrolls at full blast and toots the loser away.", "swatch": [Color("ff3d7f"), Color("ffcf3f")], "season": "new_year"},
	"clip_heartbreaker": {"name": "Heartbreaker", "rarity": "epic", "act": "heartbreaker", "sound": "kill_cupid_arrow", "lead": 0.35,
		"desc": "A big red heart beats twice over the loser, then cracks in two.", "swatch": [Color("ff2f5f"), Color("ffffff")], "season": "valentines"},
	"clip_water_blaster": {"name": "Water Blaster", "rarity": "common", "act": "water_blaster", "sound": "kill_toxic_splat", "lead": 0.05,
		"desc": "A toy water blaster soaks the loser right off the screen. Sploosh!", "swatch": [Color("27c98f"), Color("6fd0ff")], "season": "summer"},
	"clip_turkey_peck": {"name": "Turkey Peck", "rarity": "rare", "act": "turkey_peck", "sound": "kill_boxing_glove", "lead": 0.32,
		"desc": "A turkey struts in, gobbles, and pecks the loser out of the picture.", "swatch": [Color("8a5a2a"), Color("c8341c")], "season": "thanksgiving"},
}


static func has(slug: String) -> bool:
	return STYLES.has(slug)


## The animation name a style plays (ClipDirector.act_<name>); "" for the classic clip.
static func act_of(slug: String) -> String:
	return str(STYLES.get(slug, {}).get("act", ""))


## The style's sound (a SoundIndex name) and how long before the hit it starts.
static func sound_of(slug: String) -> String:
	return str(STYLES.get(slug, {}).get("sound", "clash_hit"))


static func lead_of(slug: String) -> float:
	return float(STYLES.get(slug, {}).get("lead", 0.4))


## A powering-up sound played as the act begins ("" for none).
static func charge_of(slug: String) -> String:
	return str(STYLES.get(slug, {}).get("charge", ""))
