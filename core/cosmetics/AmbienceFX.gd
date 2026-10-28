class_name AmbienceFX
extends Node3D
## Ambience: animated scenery over one player's half of the board: weather, sky shows, creatures
## and little people. The opponent sees it too. Everything is built in "side space": x runs across
## the board, +Z points toward the owner (their half spans z 0 → 4, the frame rim is z 4–4.5) and
## y is up from the tiles. The node is turned half a turn for black. CPU particles, billboards and
## tiny toon models only (WebGL 2 safe); nothing is bigger or more opaque than it needs to be, so the
## pieces stay readable.

const NONE := "none"
const HALF_X := 4.5    ## Half the playing area's width.
const RIM_X := 4.74    ## Middle of the frame rim along the board's sides.
const RIM_Z := 4.24    ## Middle of the frame rim on the owner's edge.
const RIM_Y := Board3D.FRAME_TOP
const PEOPLE_SCALE := 1.7
## Walkers follow a U around the owner's half on the frame rim: up the left side from the centre
## line, along the owner's edge, back up the right side. Its corners and total length:
const RIM_PATH := [Vector2(-RIM_X, 0.15), Vector2(-RIM_X, RIM_Z), Vector2(RIM_X, RIM_Z), Vector2(RIM_X, 0.15)]

## Device setting "Reduce ambience": fewer particles and fewer fly-bys.
static var reduced := false

const STYLES := {
	"none": {"name": "No ambience", "rarity": "common", "collection": "classics", "desc": "A calm, clear sky.",
		"swatch": [Color("e9e4f5"), Color("c9c2dd")]},
	# Weather.
	"ambience_snowfall": {"name": "Gentle Snowfall", "rarity": "common", "collection": "ice_snow", "desc": "Soft snowflakes drift over your side.",
		"swatch": [Color("ffffff"), Color("dff3ff"), Color("9ccfff")]},
	"ambience_blizzard": {"name": "Blizzard", "rarity": "epic", "collection": "ice_snow", "desc": "A howling snowstorm sweeps across your half.",
		"swatch": [Color("ffffff"), Color("bfe3ff"), Color("6c8fb5")]},
	"ambience_rain": {"name": "Rain Shower", "rarity": "common", "collection": "sky_weather", "desc": "Steady rain with tiny splashes on your tiles.",
		"swatch": [Color("dff0ff"), Color("7fb8ff"), Color("3a6bb5")]},
	"ambience_thunderstorm": {"name": "Thunderstorm", "rarity": "epic", "collection": "sky_weather", "desc": "Dark clouds, pouring rain and lightning flashes.",
		"swatch": [Color("3a3f5a"), Color("7fb8ff"), Color("fffbd1")]},
	"ambience_fog": {"name": "Rolling Fog", "rarity": "rare", "collection": "sky_weather", "desc": "Low mist creeps between your pieces.",
		"swatch": [Color("f2f4f8"), Color("c9d2de"), Color("9aa6b8")]},
	"ambience_sandstorm": {"name": "Sandstorm", "rarity": "rare", "collection": "ancient_egypt", "desc": "Gusts of desert sand blow across your half.",
		"swatch": [Color("f6dfa8"), Color("e0b46a"), Color("a8783a")]},
	"ambience_clouds": {"name": "Drifting Clouds", "rarity": "common", "collection": "sky_weather", "desc": "Fluffy clouds float by, their shadows gliding over the board.",
		"swatch": [Color("ffffff"), Color("e6f2ff"), Color("8fb8e6")]},
	# Sky shows.
	"ambience_meteors": {"name": "Meteor Shower", "rarity": "epic", "collection": "space_opera", "desc": "Blazing meteors streak across your sky.",
		"swatch": [Color("fff3a8"), Color("ff8a1f"), Color("3a1f5a")]},
	"ambience_aurora": {"name": "Aurora Lights", "rarity": "legendary", "collection": "ice_snow", "desc": "Shimmering northern lights ripple above your side.",
		"swatch": [Color("4dffb0"), Color("3ad6ff"), Color("b05cff")]},
	"ambience_fireworks": {"name": "Fireworks Night", "rarity": "epic", "collection": "toys_fun", "desc": "Rockets launch from behind you and burst overhead.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("6f8bff")]},
	"ambience_ufo": {"name": "UFO Fly-by", "rarity": "legendary", "collection": "space_opera", "desc": "A flying saucer drops by to scan your army, then zips away.",
		"swatch": [Color("c9d2de"), Color("4dffb0"), Color("6a3cff")]},
	"ambience_balloons": {"name": "Hot-Air Balloons", "rarity": "rare", "collection": "sky_weather", "desc": "Striped balloons rise lazily beside your side.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("3d8bff")]},
	"ambience_paper_planes": {"name": "Paper Planes", "rarity": "common", "collection": "sky_weather", "desc": "Paper planes loop and glide over your half.",
		"swatch": [Color("ffffff"), Color("e8eef8"), Color("9aa6b8")]},
	# Creatures.
	"ambience_birds": {"name": "Bird Flock", "rarity": "rare", "collection": "nature_garden", "desc": "A flock of birds flaps across in a V.",
		"swatch": [Color("3a3150"), Color("ffb020"), Color("9ccfff")]},
	"ambience_butterflies": {"name": "Butterflies", "rarity": "common", "collection": "nature_garden", "desc": "Colourful butterflies flutter around your pieces.",
		"swatch": [Color("ff7ab8"), Color("ffd23f"), Color("6fc3ff")]},
	"ambience_fireflies": {"name": "Fireflies", "rarity": "rare", "collection": "philippine_myths", "desc": "Warm little lights wander over your tiles.",
		"swatch": [Color("fffbb0"), Color("d4ff6a"), Color("1d2a1a")]},
	"ambience_bats": {"name": "Bat Swarm", "rarity": "rare", "collection": "spooky", "desc": "Bats flit across your side at dusk.",
		"swatch": [Color("2a1f3a"), Color("6a3cff"), Color("ff8a1f")]},
	"ambience_ghosts": {"name": "Friendly Ghosts", "rarity": "epic", "collection": "spooky", "desc": "Little ghosts float and peek around your pieces.",
		"swatch": [Color("ffffff"), Color("d6dcff"), Color("6a5acd")]},
	# Little people.
	"ambience_villagers": {"name": "Village Stroll", "rarity": "epic", "collection": "toys_fun", "desc": "Tiny villagers stroll along the edge of your board.",
		"swatch": [Color("ff8a5a"), Color("3d8bff"), Color("ffd23f")]},
	"ambience_army_march": {"name": "Toy Army March", "rarity": "legendary", "collection": "military_classic", "desc": "A column of toy soldiers marches along your edge, drum and all.",
		"swatch": [Color("e8341c"), Color("1d1736"), Color("ffd23f")]},
	"ambience_parade": {"name": "Tiny Parade", "rarity": "legendary", "collection": "toys_fun", "desc": "A float, a band and confetti parade past your side.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("b05cff")]},
	# Seasonal.
	"ambience_cherry_blossoms": {"name": "Cherry Blossoms", "rarity": "rare", "collection": "sakura_blossom", "desc": "Pink petals tumble softly over your half.",
		"swatch": [Color("ffe3ee"), Color("ffb3d1"), Color("ff7ab0")]},
	"ambience_autumn_leaves": {"name": "Autumn Leaves", "rarity": "common", "collection": "nature_garden", "desc": "Red and gold leaves twirl down over your side.",
		"swatch": [Color("ffb020"), Color("ff6a1a"), Color("c8341c")]},
	"ambience_confetti": {"name": "Confetti Rain", "rarity": "rare", "collection": "toys_fun", "desc": "A never-ending party of falling confetti.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dffb0"), Color("6f8bff")]},
	"ambience_bubbles": {"name": "Bubble Breeze", "rarity": "common", "collection": "ocean_water", "desc": "Soap bubbles float up from your tiles and pop.",
		"swatch": [Color("ffffff"), Color("b8ecff"), Color("ffb3ec")]},
	# Holidays.
	"ambience_haunted_night": {"name": "Haunted Night", "rarity": "epic", "season": "halloween", "desc": "Jack-o'-lantern lights float through purple mist while bats flit overhead.",
		"swatch": [Color("2a1d3e"), Color("ff8a1f"), Color("8b5cf6")]},
	"ambience_santa_sleigh": {"name": "Santa's Sleigh", "rarity": "legendary", "season": "christmas", "desc": "A sleigh and four reindeer fly over your half in a trail of sparkles, through gentle snow.",
		"swatch": [Color("d62f3a"), Color("8a5a2a"), Color("ffcf3f"), Color("ffffff")]},
	"ambience_midnight_fireworks": {"name": "Midnight Countdown", "rarity": "epic", "season": "new_year", "desc": "Gold and silver fireworks and a shower of golden sparkles.",
		"swatch": [Color("1d1736"), Color("ffcf3f"), Color("e8eef8")]},
	"ambience_heart_balloons": {"name": "Heart Balloons", "rarity": "rare", "season": "valentines", "desc": "Heart-shaped balloons float up from your side.",
		"swatch": [Color("ff2f5f"), Color("ff7aa0"), Color("ffb3d1")]},
	"ambience_red_lanterns": {"name": "Lantern Festival", "rarity": "epic", "season": "lunar_new_year", "desc": "Strings of glowing red lanterns sway above your half.",
		"swatch": [Color("e8282e"), Color("ffcf3f"), Color("5a3a24")]},
	"ambience_harvest_breeze": {"name": "Harvest Breeze", "rarity": "common", "season": "thanksgiving", "desc": "A gusty autumn wind full of red and gold leaves.",
		"swatch": [Color("ffc93c"), Color("ff8a1f"), Color("c8341c")]},
	"ambience_seaside_gulls": {"name": "Seaside Gulls", "rarity": "rare", "season": "summer", "desc": "Seagulls glide past while the sun glints over your side.",
		"swatch": [Color("ffffff"), Color("12b8c4"), Color("fff1b0")]},
	"ambience_kalayaan_fireworks": {"name": "Kalayaan Sky", "rarity": "epic", "season": "kalayaan", "desc": "Blue, red and gold fireworks with golden stars drifting down.",
		"swatch": [Color("0038a8"), Color("ce1126"), Color("fcd116")]},
	"ambience_banderitas": {"name": "Banderitas", "rarity": "rare", "season": "fiesta", "desc": "Strings of colourful fiesta bunting flutter over your half.",
		"swatch": [Color("ff3d7f"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff")]},
	# Themed collections.
	"ambience_wave_spray": {"name": "Wave Spray", "rarity": "epic", "collection": "great_wave", "desc": "Sea spray bursts up beside the board and drifts over your half as foam mist.",
		"swatch": [Color("ffffff"), Color("8fc6ff"), Color("2a4a8a")]},
	"ambience_broadside": {"name": "Broadside", "rarity": "legendary", "collection": "treasure_seas", "desc": "Distant cannons flash and boom; cannonballs arc overhead and splash down.",
		"swatch": [Color("2a2d40"), Color("ffb020"), Color("f2ece2")]},
	"ambience_maple_wind": {"name": "Maple Wind", "rarity": "rare", "collection": "samurai_ronin", "desc": "Crimson maple leaves swept along by a strong wind.",
		"swatch": [Color("ff6a3a"), Color("e8341c"), Color("7a1010")]},
	"ambience_smoke_bombs": {"name": "Smoke Bombs", "rarity": "epic", "collection": "ninja_clan", "desc": "Smoke bombs pop along your rim and throwing stars whistle past.",
		"swatch": [Color("8a7aa8"), Color("3a2d55"), Color("c9d2de")]},
	"ambience_neon_drones": {"name": "Drone Patrol", "rarity": "epic", "collection": "cyber_neon", "desc": "Neon drones hum over your half, sweeping scan beams through a light neon drizzle.",
		"swatch": [Color("2ef6ff"), Color("ff2bd6"), Color("1b2447")]},
	"ambience_searchlights": {"name": "Hangar Searchlights", "rarity": "rare", "collection": "giant_robots", "desc": "Big searchlights sweep the sky on both sides of the board.",
		"swatch": [Color("fff6c8"), Color("4a5060"), Color("2f6bd8")]},
	"ambience_choppers": {"name": "Chopper Patrol", "rarity": "epic", "collection": "kaiju_attack", "desc": "Helicopters circle overhead, their spotlights hunting for something big.",
		"swatch": [Color("e8eef8"), Color("ffb020"), Color("2a2d40")]},
	"ambience_starfighters": {"name": "Starfighter Chase", "rarity": "legendary", "collection": "space_opera", "desc": "Three starfighters loop and chase each other above your half.",
		"swatch": [Color("e8eef8"), Color("3ad6ff"), Color("2a2d40")]},
	"ambience_laser_horizon": {"name": "Laser Horizon", "rarity": "epic", "collection": "synthwave", "desc": "Pink and cyan lasers fan out across the sky under twinkling stars.",
		"swatch": [Color("ff4fa8"), Color("3ad6ff"), Color("2a1048")]},
	"ambience_pixel_weather": {"name": "Pixel Weather", "rarity": "rare", "collection": "arcade_8bit", "desc": "Blocky clouds drift by, dropping pixel rain and the odd gold coin.",
		"swatch": [Color("ffffff"), Color("3d8bff"), Color("ffcf3f")]},
	"ambience_tumbleweeds": {"name": "Tumbleweed Breeze", "rarity": "common", "collection": "wild_west", "desc": "Tumbleweeds bounce past in a dusty breeze while vultures circle.",
		"swatch": [Color("c8a066"), Color("e8c890"), Color("4a3a2e")]},
	"ambience_steam_works": {"name": "Steam Works", "rarity": "rare", "collection": "steampunk", "desc": "Brass vents on your rim hiss steam while little gears float up.",
		"swatch": [Color("e8b850"), Color("c8743a"), Color("f2ece2")]},
	"ambience_raven_watch": {"name": "Raven Watch", "rarity": "rare", "collection": "norse_vikings", "desc": "Ravens cross a cold sky dusted with light snow.",
		"swatch": [Color("1d1a2a"), Color("ffffff"), Color("7fd6ff")]},
	"ambience_heavenly_rays": {"name": "Heavenly Rays", "rarity": "legendary", "collection": "greek_gods", "desc": "Golden sunbeams break through the clouds and glitter drifts down.",
		"swatch": [Color("fff6c8"), Color("ffd24a"), Color("ffffff")]},
	"ambience_sound_effects": {"name": "Sound Effects", "rarity": "epic", "collection": "comic_hero", "desc": "POW! ZAP! BAM! Comic sound effects pop up all around your half.",
		"swatch": [Color("fff36b"), Color("ff5a3a"), Color("3d8bff")]},
	"ambience_toxic_mist": {"name": "Toxic Mist", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Green mist creeps over your tiles while bubbles rise and pop.",
		"swatch": [Color("b8ff6a"), Color("7ad04a"), Color("2a3a1a")]},
	"ambience_twinkle_dust": {"name": "Twinkle Dust", "rarity": "rare", "collection": "magical_sparkle", "desc": "Pastel stars float up while sparkles and little hearts drift down.",
		"swatch": [Color("ffb3ec"), Color("c9a8ff"), Color("ffffff")]},
	"ambience_stage_lights": {"name": "Stage Lights", "rarity": "legendary", "collection": "concert_stage", "desc": "Coloured spotlights sweep your half and confetti cannons fire.",
		"swatch": [Color("ff4fa8"), Color("3ad6ff"), Color("ffd23f")]},
	"ambience_street_beats": {"name": "Street Beats", "rarity": "rare", "collection": "street_graffiti", "desc": "Music notes bounce up and spray-paint clouds puff on your rim.",
		"swatch": [Color("ff3bd6"), Color("4dffb0"), Color("ffd23f")]},
	"ambience_dragon_flyover": {"name": "Dragon Flyover", "rarity": "legendary", "collection": "fantasy_kingdom", "desc": "A dragon sweeps across the sky and lets out a burst of fire.",
		"swatch": [Color("2f8a5a"), Color("c8342d"), Color("ffb020")]},
	# Content wave 3.
	"ambience_jeepney_traffic": {"name": "Jeepney Traffic", "rarity": "legendary", "collection": "pinoy_life", "desc": "Chrome jeepneys do laps of your rim, rocking on their springs and honking BEEP BEEP!",
		"swatch": [Color("dde1e8"), Color("e8344e"), Color("2f6bd8"), Color("ffd23f")]},
	"ambience_santelmo": {"name": "Santelmo", "rarity": "epic", "collection": "philippine_myths", "desc": "Wandering fire spirits weave and flicker over your half.",
		"swatch": [Color("fff6c8"), Color("ffb020"), Color("ff4a1a")]},
	"ambience_sky_koi": {"name": "Sky Koi", "rarity": "rare", "collection": "great_wave", "desc": "Koi swim lazy circles through the air above your pieces.",
		"swatch": [Color("ffffff"), Color("ff5a1f"), Color("ffcf3f"), Color("8fc6ff")]},
	"ambience_jellyfish": {"name": "Jellyfish Drift", "rarity": "epic", "collection": "ocean_water", "desc": "See-through jellyfish pulse and drift over your half among rising bubbles.",
		"swatch": [Color("ff8ec0"), Color("b05cff"), Color("6fd0ff")]},
	"ambience_constellations": {"name": "Constellations", "rarity": "epic", "collection": "greek_gods", "desc": "Star pictures draw themselves across your sky, one after another.",
		"swatch": [Color("1d1736"), Color("fff6c8"), Color("b3d4ff")]},
	"ambience_planets": {"name": "Toy Solar System", "rarity": "rare", "collection": "space_opera", "desc": "A little sun and its planets turn in their orbits over your half.",
		"swatch": [Color("ffd23f"), Color("3d8bff"), Color("ff8a4a"), Color("9b5cff")]},
	"ambience_dandelions": {"name": "Dandelion Seeds", "rarity": "common", "collection": "nature_garden", "desc": "Fluffy dandelion seeds float across on the breeze.",
		"swatch": [Color("ffffff"), Color("e8e2d8"), Color("8ad06a")]},
	"ambience_sky_lanterns": {"name": "Sky Lanterns", "rarity": "rare", "collection": "sakura_blossom", "desc": "Glowing paper lanterns rise slowly while blossom petals fall.",
		"swatch": [Color("ffcf6a"), Color("ff8a1f"), Color("ffc2db")]},
	"ambience_rainbow_bridge": {"name": "Rainbow Bridge", "rarity": "rare", "collection": "magical_sparkle", "desc": "A rainbow bridges two little clouds over your half and rains glitter.",
		"swatch": [Color("ff4d6d"), Color("ffd23f"), Color("4dd16a"), Color("3d8bff")]},
	"ambience_candy_rain": {"name": "Candy Rain", "rarity": "common", "collection": "cute_candy", "desc": "Wrapped sweets tumble down over your side.",
		"swatch": [Color("ff8ec0"), Color("8fe8c8"), Color("ffe066")]},
	"ambience_airship": {"name": "Brass Airship", "rarity": "epic", "collection": "steampunk", "desc": "A brass airship cruises across your sky, propeller whirring, puffing steam.",
		"swatch": [Color("c8743a"), Color("e8b850"), Color("5a3a24")]},
	"ambience_holo_billboards": {"name": "Holo Billboards", "rarity": "epic", "collection": "cyber_neon", "desc": "Glitchy hologram signs flicker in the air beside your half through a neon drizzle.",
		"swatch": [Color("2ef6ff"), Color("ff2bd6"), Color("1b2447")]},
	"ambience_penguin_parade": {"name": "Penguin Parade", "rarity": "epic", "collection": "ice_snow", "desc": "Penguins in scarves and bobble hats waddle round your rim.",
		"swatch": [Color("2a2d40"), Color("ffffff"), Color("ffb020"), Color("e8344e")]},
	"ambience_ant_trail": {"name": "Ant Trail", "rarity": "common", "collection": "nature_garden", "desc": "A line of ants marches round your rim, each one carrying a big leaf.",
		"swatch": [Color("7a2e1c"), Color("5fc84a"), Color("8ad06a")]},
	"ambience_witch_flyby": {"name": "Witch Fly-by", "rarity": "epic", "season": "halloween", "desc": "A witch zooms over on her broom past a pale moon, cackling, with bats.",
		"swatch": [Color("3a2a5a"), Color("7dd06a"), Color("ff7a12"), Color("fff1b0")]},
	"ambience_parol_lights": {"name": "Parol Lights", "rarity": "epic", "season": "christmas", "desc": "Glowing star lanterns hang over your half in gently falling snow.",
		"swatch": [Color("ffd23f"), Color("e8344e"), Color("2f8f4e")]},
	"ambience_dragon_dance": {"name": "Dragon Dance", "rarity": "legendary", "season": "lunar_new_year", "desc": "A festival dragon held up on poles dances round your rim, its body rolling like a wave.",
		"swatch": [Color("e8282e"), Color("ffcf3f"), Color("ffffff")]},
	"ambience_love_doves": {"name": "Love Doves", "rarity": "rare", "season": "valentines", "desc": "White doves fly heart-shaped loops, trailing little hearts.",
		"swatch": [Color("ffffff"), Color("ff9ec7"), Color("ff6f9f")]},
	"ambience_saranggola": {"name": "Saranggola Kites", "rarity": "rare", "season": "summer", "desc": "Bright diamond kites dance high over your half on long strings while gulls glide by.",
		"swatch": [Color("ff3d7f"), Color("3d8bff"), Color("27c98f"), Color("ffcf3f")]},
	"ambience_higantes": {"name": "Higantes Parade", "rarity": "legendary", "season": "fiesta", "desc": "Giant papier-mache puppets parade round your rim behind a drummer, in a shower of confetti.",
		"swatch": [Color("e8344e"), Color("3d8bff"), Color("27c98f"), Color("e8c890")]},
	"ambience_turkey_stroll": {"name": "Turkey Stroll", "rarity": "common", "season": "thanksgiving", "desc": "Turkeys strut round your rim, pecking as they go, under falling leaves.",
		"swatch": [Color("8a5a2a"), Color("c8341c"), Color("ffcf3f")]},
	# World Cultures (WorldCultures).
	"ambience_plum_snow": {"name": "Plum Snow", "rarity": "epic", "collection": "world_china",
		"desc": "Red and pink plum petals twirl down through light snow, the first flowers of the year.",
		"swatch": [Color("e83a5a"), Color("ff9ab8"), Color("ffffff")]},
	"ambience_lantern_town": {"name": "Pole Lanterns", "rarity": "epic", "collection": "world_vietnam",
		"desc": "Silk lanterns in red, yellow, green and violet sway from bamboo poles at your corners and along a string across your half while fireflies wander between them.",
		"swatch": [Color("ff4a3a"), Color("ffc83a"), Color("4ad87a"), Color("b85aff")]},
	"ambience_krathong_glow": {"name": "Krathong Glow", "rarity": "epic", "collection": "world_thailand",
		"desc": "Flower lanterns with flickering candles float slowly round your rim while fireflies and little sky lanterns rise into the night.",
		"swatch": [Color("ffd27a"), Color("ff8ab8"), Color("3f8a3a")]},
	"ambience_silk_lanterns": {"name": "Silk Lights", "rarity": "epic", "collection": "world_korea",
		"desc": "Blue-and-red silk lanterns float softly over your half, bobbing on the evening air while maple leaves drift down.",
		"swatch": [Color("4a7aff"), Color("ff4a3a"), Color("f0c030")]},
	"ambience_papel_picado": {"name": "Papel Picado", "rarity": "epic", "collection": "world_mexico",
		"desc": "Strings of cut-paper banners in every colour flutter over your half while marigold petals drift down.",
		"swatch": [Color("ff3d8a"), Color("ff8a1f"), Color("2f8ae8"), Color("27c98f")]},
	"ambience_diya_lights": {"name": "Diya Lights", "rarity": "epic", "collection": "world_india",
		"desc": "Little clay lamps flicker all along your rim under a garland of marigolds and lamps, golden sparks drift up into the evening and marigold petals float down.",
		"swatch": [Color("ffc04a"), Color("b8583a"), Color("ff8a1f")]},
	"ambience_frangipani": {"name": "Frangipani", "rarity": "epic", "collection": "world_indonesia",
		"desc": "White-and-gold frangipani blossoms twirl down over your half while butterflies flit between your pieces.",
		"swatch": [Color("fffaf0"), Color("ffcf3f"), Color("3f8a3a")]},
	"ambience_wau_kites": {"name": "Wau Kites", "rarity": "epic", "collection": "world_malaysia",
		"desc": "Three moon kites in bold layered colours ride the wind over your half, their tails swishing, as hibiscus petals blow past.",
		"swatch": [Color("1d3a8a"), Color("ffcf3f"), Color("e8243e"), Color("3ac8b8")]},
	"ambience_troika_bells": {"name": "Troika Bells", "rarity": "epic", "collection": "world_russia",
		"desc": "A little troika sleigh dashes round your rim behind three horses, bells jingling, while snow falls softly.",
		"swatch": [Color("d8342c"), Color("f0b830"), Color("f6fbff"), Color("8a5a3a")]},
	"ambience_carnaval_plumes": {"name": "Feather Rain", "rarity": "epic", "collection": "world_brazil",
		"desc": "Bright carnival feathers float down over your half, glitter twinkles and confetti cannons pop from the sidelines.",
		"swatch": [Color("ff3d8a"), Color("ffcf1f"), Color("12a05a"), Color("1f6fd8")]},
	"ambience_paper_cranes": {"name": "Crane Flight", "rarity": "epic", "collection": "world_japan",
		"desc": "Folded paper cranes in pink, red, white and gold circle over your half, flapping their wings through falling cherry petals.",
		"swatch": [Color("ff8fb8"), Color("e0442e"), Color("fff4e6"), Color("e8b43a")]},
	"ambience_gondola_glide": {"name": "Gondola Glide", "rarity": "epic", "collection": "world_italy",
		"desc": "Little gondolas glide round the edge of your half past striped mooring poles with gold caps, while the sun glints on the water.",
		"swatch": [Color("1d1a22"), Color("2a4ab0"), Color("fbf6ea")]},
	"ambience_cafe_lights": {"name": "Café Lights", "rarity": "epic", "collection": "world_france",
		"desc": "Strings of warm café bulbs swing between iron lamp posts over your half while lavender petals drift past.",
		"swatch": [Color("ffe0a0"), Color("2a4a3a"), Color("a486e0")]},
	"ambience_feria_lanterns": {"name": "Feria Lanterns", "rarity": "epic", "collection": "world_spain",
		"desc": "Strings of round paper lanterns, white with coloured spots and coloured with white spots, sway over your half while orange blossom drifts down.",
		"swatch": [Color("fbf6ea"), Color("e8243e"), Color("2fa86a"), Color("ffd23f")]},
	"ambience_cottage_garden": {"name": "Cottage Garden", "rarity": "epic", "collection": "world_uk",
		"desc": "Rose bushes bloom at the corners of your half while plump bumblebees buzz from flower to flower and rose petals blow past.",
		"swatch": [Color("ff7aa0"), Color("3a7a3a"), Color("f0c030")]},
	"ambience_toy_railway": {"name": "Toy Railway", "rarity": "epic", "collection": "world_germany",
		"desc": "A little wind-up steam train chugs round the rim of your half, puffing smoke, with a wagon of logs and a wagon of toy blocks in tow.",
		"swatch": [Color("c8302a"), Color("2a6a3a"), Color("f0c030")]},
	"ambience_windmill_breeze": {"name": "Windmill Breeze", "rarity": "epic", "collection": "world_netherlands",
		"desc": "Little windmills at the corners of your half turn their sails in the breeze while tulip petals in every colour blow across.",
		"swatch": [Color("6a6a62"), Color("e8e2d4"), Color("e8243a"), Color("ffd23f")]},
	"ambience_sheep_stroll": {"name": "Sheep Stroll", "rarity": "epic", "collection": "world_ireland",
		"desc": "Woolly sheep with black faces wander round the edge of your half, stopping to graze, while clover leaves blow past.",
		"swatch": [Color("f6f2e6"), Color("2a2428"), Color("5aa84a")]},
	"ambience_bazaar_lamps": {"name": "Bazaar Lamps", "rarity": "epic", "collection": "world_turkey",
		"desc": "Mosaic glass lamps in every colour glow and sway over your half, hung from brass posts and strung across it, while sparks of light drift up.",
		"swatch": [Color("ff4a3a"), Color("4a8aff"), Color("4ad87a"), Color("e0b040")]},
	"ambience_llama_trek": {"name": "Llama Trek", "rarity": "epic", "collection": "world_peru",
		"desc": "Llamas in coloured ear tassels and striped packs amble round the edge of your half, stopping now and then to look about, while panpipe notes drift up.",
		"swatch": [Color("f4ecdc"), Color("8a5a3a"), Color("c8306a"), Color("1a8a8a")]},
	"ambience_colectivos": {"name": "Colectivos", "rarity": "epic", "collection": "world_argentina",
		"desc": "Little city buses painted in bright colours with golden scrollwork trundle round the edge of your half, headlights on, while violet jacaranda petals drift down.",
		"swatch": [Color("d8302a"), Color("f2c230"), Color("2a74c0"), Color("a07ae0")]},
	"ambience_hayride": {"name": "Hayride", "rarity": "epic", "collection": "world_usa",
		"desc": "A little red tractor puffs round the edge of your half pulling a wagon of hay bales and sunflowers, while bits of straw drift on the summer breeze.",
		"swatch": [Color("c8302a"), Color("e8c86a"), Color("f8c824"), Color("2a2428")]},
	"ambience_moose_wander": {"name": "Moose Wander", "rarity": "epic", "collection": "world_canada",
		"desc": "A moose and her calf amble round the edge of your half, stopping to look about, while red, orange and gold maple leaves drift gently down.",
		"swatch": [Color("4a3426"), Color("d8c8a8"), Color("d8342a"), Color("f6b62a")]},
	"ambience_hummingbirds": {"name": "Hummingbirds", "rarity": "epic", "collection": "world_caribbean",
		"desc": "Hibiscus bushes bloom at the corners of your half and tiny jewel-bright hummingbirds whirr from flower to flower, while red and pink petals drift by.",
		"swatch": [Color("2ab07a"), Color("e82a3a"), Color("2a6ac8"), Color("ffd23f")]},
	"ambience_kangaroo_hop": {"name": "Kangaroo Hop", "rarity": "epic", "collection": "world_australia",
		"desc": "Kangaroos bound round the edge of your half in big springy hops, tails out behind, while gum leaves and puffs of red dust drift by.",
		"swatch": [Color("b87a52"), Color("f0dcc0"), Color("c8643a"), Color("7a9a7a")]},
	"ambience_kiwi_trot": {"name": "Kiwi Trot", "rarity": "epic", "collection": "world_nz",
		"desc": "Round brown kiwi birds trot round the edge of your half, stopping to poke their long beaks into the ground, while crimson blossom drifts down.",
		"swatch": [Color("8a6a4a"), Color("e8d0a0"), Color("d81e2e"), Color("4a9a3a")]},
	"ambience_sea_turtles": {"name": "Sea Turtles", "rarity": "epic", "collection": "world_polynesia",
		"desc": "Green sea turtles paddle slowly round the edge of your half, rising and dipping as they swim, while bubbles drift up through the warm light.",
		"swatch": [Color("4a8a5a"), Color("c8a060"), Color("38d0c8"), Color("e8fcff")]},
	"ambience_market_donkeys": {"name": "Market Donkeys", "rarity": "epic", "collection": "world_morocco",
		"desc": "Two little donkeys plod round the edge of your half under striped saddle cloths, their baskets piled with oranges and mint, while rose petals drift down.",
		"swatch": [Color("8a8490"), Color("c83a2a"), Color("f08a2a"), Color("f06a9a")]},
	"ambience_zebra_trot": {"name": "Zebra Trot", "rarity": "epic", "collection": "world_kenya",
		"desc": "A little herd of zebras trots round the edge of your half, black and white stripes bobbing, while golden grass seeds drift on the warm breeze.",
		"swatch": [Color("f8f6f0"), Color("1e1c20"), Color("d8b450"), Color("e8a040")]},
	"ambience_danfo_dash": {"name": "Danfo Dash", "rarity": "epic", "collection": "world_nigeria",
		"desc": "Yellow minibuses with black stripes and roof racks piled high dash round the edge of your half one after the other, puffing exhaust, while dust drifts by.",
		"swatch": [Color("f6c81e"), Color("1e1c20"), Color("c83a2a"), Color("2a5ab8")]},
	"ambience_meerkat_watch": {"name": "Meerkat Watch", "rarity": "epic", "collection": "world_south_africa",
		"desc": "Meerkats pop up out of their burrows round your half, stand tall on watch and look about, then duck back down, while protea petals drift by.",
		"swatch": [Color("c8a070"), Color("4a3428"), Color("e8d0a8"), Color("f070a0")]},
	"ambience_guinea_fowl": {"name": "Guinea Fowl Run", "rarity": "epic", "collection": "world_ghana",
		"desc": "Speckled guinea fowl scurry round the edge of your half in quick little runs, their blue heads bobbing, while cocoa blossom drifts by.",
		"swatch": [Color("3a3a44"), Color("fbfaf4"), Color("a8c8e8"), Color("d83a2a")]},
	"ambience_gelada_troop": {"name": "Gelada Troop", "rarity": "epic", "collection": "world_ethiopia",
		"desc": "A troop of geladas lopes round the edge of your half on all fours, long golden manes swaying and red chest patches flashing, while grass seeds drift on the highland breeze.",
		"swatch": [Color("a87a48"), Color("c8985a"), Color("e83a3a"), Color("8ab850")]},
	"ambience_lemur_leap": {"name": "Lemur Leap", "rarity": "epic", "collection": "world_madagascar",
		"desc": "Ring-tailed lemurs bound round the edge of your half in springy leaps, their long black-and-white tails held high, while golden fireflies drift in the sunset.",
		"swatch": [Color("9a948e"), Color("1e1c20"), Color("fbfaf6"), Color("f6a020")]},
	"ambience_camel_caravan": {"name": "Camel Caravan", "rarity": "epic", "collection": "world_arabia",
		"desc": "A caravan of camels in tasselled saddle cloths sways slowly round the edge of your half, one behind the other, while golden sand drifts on the breeze.",
		"swatch": [Color("d0a068"), Color("b0302a"), Color("f0c040"), Color("e8c080")]},
}


var style := NONE
var _actors: Array[Dictionary] = []  # {node, tick: Callable(actor, t, delta)}
var _spawners: Array[Dictionary] = []  # {every: Vector2, next: float, spawn: Callable}
var _time := 0.0
var _firework_palette: Array = []  # Themed shows (New Year gold, Kalayaan blue/red/gold); empty = any hue.


## A ready node for `side`'s half, or null for "none". Add it under the board.
static func create(side: String, slug: String) -> AmbienceFX:
	if slug == NONE or not STYLES.has(slug):
		return null
	var fx := AmbienceFX.new()
	fx.name = "Ambience_%s" % side
	fx.style = slug
	fx.rotation.y = 0.0 if side == Ranks.WHITE else PI
	return fx


func _ready() -> void:
	match style:
		"ambience_snowfall":
			_fall("snowflake", false, 80, 0.2, [Color("ffffff"), Color("e2f2ff"), Color("b8dcff")], 0.6, Vector3(0.25, 0.0, 0.0), 120.0)
		"ambience_blizzard":
			var snow := _fall("snowflake", false, 130, 0.18, [Color("ffffff"), Color("e2f2ff"), Color("b8dcff")], 1.6, Vector3(4.5, 0.0, 0.0), 300.0)
			snow.position.x -= 3.0
			var streaks := _fall("streak", false, 60, 0.5, [Color("ffffff", 0.0), Color("e8f4ff", 0.85), Color("b8dcff", 0.0)], 2.2, Vector3(6.0, 0.0, 0.0), 0.0, Vector2(0.08, 0.55))
			streaks.position.x -= 4.0
			_fog(12, [Color("f2f8ff", 0.0), Color("dceaff", 0.38), Color("c8daf2", 0.0)], 2.2)
		"ambience_rain":
			_rain(90)
		"ambience_thunderstorm":
			_rain(120)
			_storm_clouds()
			_every(Vector2(3.5, 7.0), _lightning)
		"ambience_fog":
			_fog(22, [Color("f6f8fb", 0.0), Color("e2e8f0", 0.3), Color("cfd8e3", 0.0)], 0.35)
		"ambience_sandstorm":
			var sand := _fall("dot", false, 150, 0.11, [Color("e8c078"), Color("c8944a"), Color("a8783a")], 0.25, Vector3(5.0, 0.0, 0.0), 0.0)
			sand.position = Vector3(-4.5, 1.0, 2.2)
			sand.emission_box_extents = Vector3(3.0, 1.0, 2.2)
			_fog(14, [Color("f0d098", 0.0), Color("d8b070", 0.42), Color("b8884a", 0.0)], 2.6)
		"ambience_clouds":
			for i in 3:
				_cloud(i)
		"ambience_meteors":
			_every(Vector2(0.7, 1.6), _meteor)
		"ambience_aurora":
			_aurora()
		"ambience_fireworks":
			_every(Vector2(0.6, 1.4), _firework)
		"ambience_ufo":
			_ufo()
		"ambience_balloons":
			for i in 3:
				_balloon(i)
		"ambience_paper_planes":
			for i in 3:
				_paper_plane(i)
		"ambience_birds":
			_flock("bird")
		"ambience_butterflies":
			for i in (3 if reduced else 5):
				_butterfly(i)
		"ambience_fireflies":
			_fireflies()
		"ambience_bats":
			_flock("bat")
		"ambience_ghosts":
			for i in 3:
				_ghost(i)
		"ambience_villagers":
			for i in (3 if reduced else 5):
				_villager(i)
		"ambience_army_march":
			_army()
		"ambience_parade":
			_parade()
		"ambience_cherry_blossoms":
			var petals := _fall("petal", false, 50, 0.24, [Color("ffe3ee"), Color("ffc2db"), Color("ff9ec7")], 0.5, Vector3(0.6, 0.0, 0.0), 220.0)
			petals.tangential_accel_min = -0.6
			petals.tangential_accel_max = 0.6
		"ambience_autumn_leaves":
			var leaves := _fall("leaf", false, 38, 0.3, [Color("ffc93c"), Color("ff8a1f"), Color("d6401c")], 0.55, Vector3(0.5, 0.0, 0.0), 260.0)
			leaves.color_initial_ramp = FxTextures.gradient([Color("ffd23f"), Color("ff8a1f"), Color("d6401c"), Color("a8341c")], false)
		"ambience_confetti":
			var confetti := _fall("square", false, 80, 0.13, [Color.WHITE, Color.WHITE, Color.WHITE], 0.7, Vector3(0.2, 0.0, 0.0), 540.0)
			confetti.color_initial_ramp = FxTextures.rainbow()
		"ambience_bubbles":
			_bubbles()
		"ambience_haunted_night":
			_fog(12, [Color("6a4a9a", 0.0), Color("5a3a8a", 0.32), Color("3a2a5a", 0.0)], 0.35)
			_pumpkin_lights()
			_flock("bat")
		"ambience_santa_sleigh":
			_fall("snowflake", false, 40, 0.16, [Color("ffffff"), Color("e2f2ff"), Color("b8dcff")], 0.5, Vector3(0.2, 0.0, 0.0), 120.0)
			_sleigh()
		"ambience_midnight_fireworks":
			_firework_palette = [Color("ffcf3f"), Color("fff1b0"), Color("e8eef8"), Color("ffb020")]
			_every(Vector2(0.5, 1.1), _firework)
			_fall("sparkle", false, 36, 0.16, [Color("fff6c8"), Color("ffd24a"), Color("ffa21f")], 0.4, Vector3.ZERO, 180.0)
		"ambience_heart_balloons":
			_heart_balloons()
			_fall("heart", false, 18, 0.18, [Color("ffe3ec"), Color("ff7aa0"), Color("ff2f5f")], 0.35, Vector3(0.2, 0.0, 0.0), 60.0)
		"ambience_red_lanterns":
			_lantern_strings()
			_fall("coin", false, 14, 0.16, [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], 0.45, Vector3.ZERO, 260.0)
		"ambience_harvest_breeze":
			var gust := _fall("leaf", false, 46, 0.3, [Color("ffc93c"), Color("ff8a1f"), Color("d6401c")], 0.7, Vector3(2.6, 0.0, 0.0), 300.0)
			gust.position.x -= 2.5
			gust.color_initial_ramp = FxTextures.gradient([Color("ffd23f"), Color("ff8a1f"), Color("d6401c"), Color("8a4a1e")], false)
		"ambience_seaside_gulls":
			_flock("gull")
			_glints()
		"ambience_kalayaan_fireworks":
			_firework_palette = [Color("3d6bff"), Color("ff3d4a"), Color("fcd116"), Color("ffffff")]
			_every(Vector2(0.6, 1.3), _firework)
			_fall("star", false, 22, 0.2, [Color("fff6c8"), Color("fcd116"), Color("ffb020")], 0.35, Vector3.ZERO, 120.0)
		"ambience_banderitas":
			_banderitas()
			_fall("square", false, 24, 0.1, [Color.WHITE, Color.WHITE, Color.WHITE], 0.6, Vector3(0.3, 0.0, 0.0), 540.0).color_initial_ramp = FxTextures.rainbow()
		"ambience_wave_spray":
			_every(Vector2(0.7, 1.4), _spray_burst)
			_fog(10, [Color("ffffff", 0.0), Color("e8f4ff", 0.3), Color("c8e0ff", 0.0)], 0.5)
		"ambience_broadside":
			_every(Vector2(1.6, 3.0), _cannon_shot)
			_flock("gull")
		"ambience_maple_wind":
			var maple := _fall("leaf", false, 44, 0.28, [Color("ff6a3a"), Color("e8341c"), Color("b81c1c")], 0.6, Vector3(2.0, 0.0, 0.0), 300.0)
			maple.position.x -= 2.0
			maple.color_initial_ramp = FxTextures.gradient([Color("ff7a3a"), Color("e8341c"), Color("b81c1c"), Color("7a1010")], false)
			_fog(8, [Color("fff4ec", 0.0), Color("f2e2d8", 0.22), Color("e0ccc0", 0.0)], 0.6)
		"ambience_smoke_bombs":
			_every(Vector2(0.8, 1.8), _smoke_pop)
			_every(Vector2(2.4, 4.0), _shuriken_throw)
			_fall("leaf", false, 16, 0.22, [Color("8ad06a"), Color("5fa84a"), Color("3a7a3a")], 0.5, Vector3(1.4, 0.0, 0.0), 260.0)
		"ambience_neon_drones":
			for i in 3:
				_drone(i)
			_fall("streak", false, 50, 0.5, [Color("ff2bd6", 0.0), Color("2ef6ff", 0.7), Color("ff2bd6", 0.0)], 5.0, Vector3(0.4, -2.0, 0.0), 0.0, Vector2(0.05, 0.6))
		"ambience_searchlights":
			for i in 4:
				var x: float = [-HALF_X - 2.4, -HALF_X - 4.2, HALF_X + 2.4, HALF_X + 4.2][i]
				var light := _beam(Vector3(x, Board3D.GROUND_Y, -1.0 + (i % 2) * 3.0), Vector3(PI, 0.0, 0.0), 16.0, Vector2(0.2, 1.2), Color(1.0, 0.96, 0.78, 0.13))
				light.add_child(PropKit.model("searchlight", [
					PropKit.pt("4a5060", ShapeKit.cylinder(0.3, 0.26, 0.4, 16), Vector3.ZERO),
					PropKit.pt("fff6c8|g2.0", ShapeKit.cylinder(0.27, 0.27, 0.02, 16), Vector3(0.0, -0.21, 0.0), Vector3.ZERO, 0.0),
				]))
				_actor(light, _tick_sweep, {"base": Vector3(PI, 0.0, 0.0), "swing": Vector2(0.6, 0.3), "phase": i * 1.9, "speed": 0.45})
		"ambience_choppers":
			for i in 2:
				_chopper(i)
		"ambience_starfighters":
			for i in 3:
				_starfighter(i)
			_twinkle(30, 0.22, [Color("ffffff"), Color("c8e0ff"), Color("9cf6ff")], Vector3(0.0, 4.8, 0.0), Vector3(HALF_X + 3.0, 1.0, 3.0))
		"ambience_laser_horizon":
			for i in 6:
				var color := Color("ff4fa8") if i % 2 == 0 else Color("3ad6ff")
				var laser := _beam(Vector3(-5.0 + i * 2.0, Board3D.GROUND_Y, -7.0), Vector3(PI + 0.55, 0.0, 0.0), 18.0, Vector2(0.03, 0.16), Color(color, 0.4))
				_actor(laser, _tick_sweep, {"base": Vector3(PI + 0.55, 0.0, 0.0), "swing": Vector2(0.7, 0.15), "phase": i * 0.9, "speed": 0.7})
			_twinkle(30, 0.2, [Color("ffffff"), Color("ffd1f0"), Color("9cf6ff")], Vector3(0.0, 5.0, -1.0), Vector3(HALF_X + 3.0, 1.0, 3.0))
		"ambience_pixel_weather":
			for i in 3:
				_cloud(i, true)
			_fall("square", false, 44, 0.1, [Color("9cdcff"), Color("3d8bff"), Color("2f3fbf")], 2.2, Vector3.ZERO, 0.0)
			_fall("coin", false, 8, 0.22, [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], 0.8, Vector3.ZERO, 200.0)
		"ambience_tumbleweeds":
			for i in 3:
				_tumbleweed(i)
			var dust := _fall("dot", false, 40, 0.1, [Color("e8c890"), Color("c8a066"), Color("a8804a")], 0.3, Vector3(2.4, 0.0, 0.0), 0.0)
			dust.position = Vector3(-4.0, 0.9, 2.2)
			dust.emission_box_extents = Vector3(3.0, 0.8, 2.2)
			_flock("vulture")
		"ambience_steam_works":
			_steam_vents()
			_rising("gear", 12, 0.3, [Color("e8b850"), Color("c8743a"), Color("d8a03a")], 0.3, 60.0)
		"ambience_raven_watch":
			_flock("raven")
			_fall("snowflake", false, 30, 0.16, [Color("ffffff"), Color("e2f2ff"), Color("b8dcff")], 0.4, Vector3(0.4, 0.0, 0.0), 100.0)
		"ambience_heavenly_rays":
			_cloud(0)
			_cloud(2)
			for i in 4:
				var ray := _beam(Vector3(-3.3 + i * 2.2, 8.0, 0.4 + (i % 2) * 2.0), Vector3(-0.15, 0.0, 0.18 - i * 0.12), 9.5, Vector2(0.4, 1.1), Color(1.0, 0.9, 0.6, 0.06))
				_actor(ray, _tick_ray, {"mat": (ray.get_child(0) as MeshInstance3D).material_override, "alpha": 0.075, "phase": i * 1.7})
			_fall("sparkle", false, 30, 0.14, [Color("fff6c8"), Color("ffd24a"), Color("ffa21f")], 0.35, Vector3.ZERO, 150.0)
		"ambience_sound_effects":
			_every(Vector2(0.9, 1.8), _comic_pop)
		"ambience_toxic_mist":
			_fog(16, [Color("b8ff6a", 0.0), Color("7ad04a", 0.3), Color("4a8a2a", 0.0)], 0.3)
			_rising("bubble", 18, 0.26, [Color("d4ff3a"), Color("8ad04a"), Color("b8ff6a")], 0.4)
		"ambience_twinkle_dust":
			_rising("star", 18, 0.22, [Color("ffb3ec"), Color("c9a8ff"), Color("ffffff")], 0.35, 90.0)
			_fall("sparkle", false, 26, 0.14, [Color("ffffff"), Color("ffd1f0"), Color("c9a8ff")], 0.3, Vector3.ZERO, 150.0)
			_fall("heart", false, 10, 0.16, [Color("ffe3ec"), Color("ff8ec0"), Color("ff5aa0")], 0.35, Vector3(0.2, 0.0, 0.0), 60.0)
		"ambience_stage_lights":
			var spots := [Color("ff4fa8"), Color("3ad6ff"), Color("b84dff"), Color("ffd23f")]
			for i in 4:
				var spot := _beam(Vector3(-3.6 + i * 2.4, 6.4, -1.0), Vector3(-0.4, 0.0, 0.0), 8.5, Vector2(0.1, 1.1), Color(spots[i], 0.08))
				_actor(spot, _tick_sweep, {"base": Vector3(-0.4, 0.0, 0.0), "swing": Vector2(0.4, 0.15), "phase": i * 1.4, "speed": 0.9})
			_every(Vector2(2.5, 4.5), _confetti_cannon)
			_rising("note", 10, 0.28, [Color("ff4fa8"), Color("3ad6ff"), Color("ffd23f")], 0.45)
		"ambience_street_beats":
			_rising("note", 16, 0.3, [Color("ff3bd6"), Color("4dffb0"), Color("ffd23f"), Color("3ad6ff")], 0.5)
			_every(Vector2(1.2, 2.4), _paint_puff)
		"ambience_dragon_flyover":
			_dragon()
		"ambience_jeepney_traffic":
			_jeepney_traffic()
		"ambience_santelmo":
			_santelmo()
		"ambience_sky_koi":
			_sky_koi()
		"ambience_jellyfish":
			_jellyfish()
		"ambience_constellations":
			_constellations()
		"ambience_planets":
			_planets()
		"ambience_dandelions":
			_dandelions()
		"ambience_sky_lanterns":
			_sky_lanterns()
		"ambience_rainbow_bridge":
			_rainbow_bridge()
		"ambience_candy_rain":
			_candy_rain()
		"ambience_airship":
			_airship()
		"ambience_holo_billboards":
			_holo_billboards()
		"ambience_penguin_parade":
			_penguins()
		"ambience_ant_trail":
			_ant_trail()
		"ambience_witch_flyby":
			_witch_moon()
		"ambience_parol_lights":
			_parol_lights()
		"ambience_dragon_dance":
			_dragon_dance()
		"ambience_love_doves":
			_love_doves()
		"ambience_saranggola":
			_kites()
		"ambience_higantes":
			_higantes()
		"ambience_turkey_stroll":
			_turkey_stroll()
		"ambience_gondola_glide":
			_gondola_glide()
		"ambience_cafe_lights":
			_cafe_lights()
		"ambience_feria_lanterns":
			_feria_lanterns()
		"ambience_cottage_garden":
			_cottage_garden()
		"ambience_toy_railway":
			_toy_railway()
		"ambience_windmill_breeze":
			_windmill_breeze()
		"ambience_sheep_stroll":
			_sheep_stroll()
		"ambience_bazaar_lamps":
			_bazaar_lamps()
		"ambience_sea_turtles":
			_sea_turtles()
		"ambience_market_donkeys":
			_market_donkeys()
		"ambience_zebra_trot":
			_zebra_trot()
		"ambience_danfo_dash":
			_danfo_dash()
		"ambience_meerkat_watch":
			_meerkat_watch()
		"ambience_guinea_fowl":
			_guinea_fowl()
		"ambience_gelada_troop":
			_gelada_troop()
		"ambience_lemur_leap":
			_lemur_leap()
		"ambience_camel_caravan":
			_camel_caravan()
		"ambience_kiwi_trot":
			_kiwi_trot()
		"ambience_kangaroo_hop":
			_kangaroo_hop()
		"ambience_hummingbirds":
			_hummingbirds()
		"ambience_moose_wander":
			_moose_wander()
		"ambience_hayride":
			_hayride()
		"ambience_colectivos":
			_colectivos()
		"ambience_llama_trek":
			_llama_trek()
		"ambience_plum_snow":
			var plum := _fall("petal", false, 40, 0.24, [Color("ffd6e2"), Color("ff7a9a"), Color("e83a5a")], 0.5, Vector3(0.5, 0.0, 0.0), 220.0)
			plum.tangential_accel_min = -0.5
			plum.tangential_accel_max = 0.5
			_fall("snowflake", false, 40, 0.16, [Color("ffffff"), Color("eef4ff"), Color("d8e4f4")], 0.55, Vector3(0.3, 0.0, 0.0), 120.0)
		"ambience_lantern_town":
			_lantern_town()
		"ambience_krathong_glow":
			for i in (3 if reduced else 5):
				var holder := Node3D.new()
				holder.add_child(ToppersLibrary.create("topper_krathong"))
				_actor(holder, _tick_krathong, {"offset": i * 3.1, "speed": 0.25})
			# Paper sky lanterns rising slowly over the half.
			for i in (3 if reduced else 6):
				var lantern := PropKit.model("sky_lantern", [
					PropKit.pt("ffb860|g1.6", ShapeKit.cylinder(0.13, 0.1, 0.3, 10), Vector3(0, 0.15, 0)),
					PropKit.pt("ffd27a|g1.2", ShapeKit.cylinder(0.13, 0.13, 0.02, 10), Vector3(0, 0.3, 0), Vector3.ZERO, 0.0),
					PropKit.pt("fff2b0|g2.4", ShapeKit.sphere(0.04, -1.0, 6), Vector3(0, 0.02, 0), Vector3.ZERO, 0.0),
				])
				_actor(lantern, _tick_sky_lantern, {"x": -3.6 + i * 1.45, "z": 0.8 + (i % 3) * 1.2, "phase": i * 0.9})
			_fireflies()
			_rising("dot", 10, 0.3, [Color("ffd27a"), Color("ffb860"), Color("ff9a4a")], 0.35)
		"ambience_silk_lanterns":
			for i in (4 if reduced else 6):
				var lantern := PropKit.model("silk_lantern", [
					PropKit.pt("f0c030", ShapeKit.cylinder(0.08, 0.08, 0.03, 12), Vector3(0, 0.12, 0)),
					PropKit.pt("4a7aff|g0.9", ShapeKit.cylinder(0.12, 0.15, 0.12, 14), Vector3(0, 0.05, 0)),
					PropKit.pt("ff4a3a|g0.9", ShapeKit.cylinder(0.15, 0.12, 0.22, 14), Vector3(0, -0.12, 0)),
					PropKit.pt("f0c030", ShapeKit.cylinder(0.1, 0.1, 0.03, 12), Vector3(0, -0.24, 0)),
					PropKit.pt("ff4a3a", ShapeKit.cone(0.04, 0.12, 8), Vector3(0, -0.33, 0), Vector3(PI, 0, 0)),
				])
				var home := Vector3(-3.6 + i * 1.45, 2.6 + (i % 2) * 0.5, 0.9 + (i % 3) * 1.2)
				_actor(lantern, _tick_hover, {"center": home, "radius": Vector2(0.35, 0.25), "speed": 0.45, "phase": i * 1.1})
			var maple := _fall("leaf", false, 26, 0.26, [Color("ff6a3a"), Color("e8341c"), Color("f0b030")], 0.55, Vector3(1.2, 0.0, 0.0), 260.0)
			maple.color_initial_ramp = FxTextures.gradient([Color("ff7a3a"), Color("e8341c"), Color("f0b030"), Color("b81c1c")], false)
		"ambience_papel_picado":
			_papel_picado()
		"ambience_diya_lights":
			_diya_lights()
		"ambience_frangipani":
			var blooms := _fall("dot", false, 30, 0.32, [Color.WHITE, Color.WHITE, Color.WHITE], 0.4, Vector3(0.6, 0.0, 0.0), 160.0)
			blooms.material_override = FxSprites.particle_material("frangipani")
			for i in (2 if reduced else 3):
				_butterfly(i)
		"ambience_wau_kites":
			_wau_kites()
		"ambience_troika_bells":
			_fall("snowflake", false, 60, 0.18, [Color("ffffff"), Color("e2f2ff"), Color("b8dcff")], 0.5, Vector3(0.3, 0.0, 0.0), 120.0)
			_troika()
		"ambience_carnaval_plumes":
			_carnaval_plumes()
		"ambience_paper_cranes":
			for i in (3 if reduced else 5):
				_paper_crane(i)
			var petals := _fall("petal", false, 36, 0.24, [Color("fff4f8"), Color("ffc2db"), Color("ff9ec7")], 0.45, Vector3(0.7, 0.0, 0.0), 220.0)
			petals.tangential_accel_min = -0.5
			petals.tangential_accel_max = 0.5


func _process(delta: float) -> void:
	_time += delta
	for actor: Dictionary in _actors:
		if is_instance_valid(actor["node"]):
			(actor["tick"] as Callable).call(actor, _time, delta)
	for spawner: Dictionary in _spawners:
		if _time >= spawner["next"]:
			var every: Vector2 = spawner["every"]
			spawner["next"] = _time + randf_range(every.x, every.y) * (2.0 if reduced else 1.0)
			(spawner["spawn"] as Callable).call()


func _scaled(amount: int) -> int:
	return maxi(4, int(amount * (0.5 if reduced else 1.0)))


func _every(range_seconds: Vector2, spawn: Callable) -> void:
	_spawners.append({"every": range_seconds, "next": randf_range(0.1, 0.6), "spawn": spawn})


func _actor(node: Node3D, tick: Callable, extra := {}) -> Dictionary:
	add_child(node)
	var actor := {"node": node, "tick": tick}
	actor.merge(extra)
	_actors.append(actor)
	return actor


# --- Particle weather ----------------------------------------------------------------------------

## Things falling over the half: snow, petals, leaves, confetti... `wind` pushes them sideways.
func _fall(shape: String, additive: bool, amount: int, size: float, colors: Array, speed: float,
		wind: Vector3, spin: float, stretch := Vector2.ZERO) -> CPUParticles3D:
	var height := 4.6
	var lifetime := height / maxf(speed, 0.2) + 0.6
	var p := FxTextures.particles(shape, additive, _scaled(amount), lifetime, size)
	if stretch != Vector2.ZERO:
		var q := QuadMesh.new()
		q.size = stretch
		p.mesh = q
	p.local_coords = true
	p.preprocess = lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = Vector3(0.0, height, 2.0)
	p.emission_box_extents = Vector3(HALF_X + 0.4, 0.2, 2.3)
	p.direction = Vector3.DOWN
	p.spread = 8.0
	p.initial_velocity_min = speed * 0.8
	p.initial_velocity_max = speed * 1.2
	p.gravity = wind
	if spin > 0.0:
		FxTextures.random_angle(p, shape)
		p.angular_velocity_min = -spin
		p.angular_velocity_max = spin
	else:
		p.angle_min = 0.0
		p.angle_max = 0.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.4), Vector2(0.1, 1.0), Vector2(0.85, 1.0), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient(colors)
	p.emitting = false
	add_child(p)
	# Start at the end of the frame: callers still tint, move and resize the fall, and the
	# preprocessed particles (most of what shows at first) should come out with those settings.
	p.set_deferred("emitting", true)
	return p


func _rain(amount: int) -> void:
	_fall("streak", false, amount, 0.6, [Color("d8ecff", 0.0), Color("7fb2f0", 0.9), Color("4f86d0", 0.0)], 5.5, Vector3(0.6, -2.0, 0.0), 0.0, Vector2(0.065, 0.75))
	# Tiny splashes hopping off the tiles.
	var splash := FxTextures.particles("dot", false, _scaled(40), 0.35, 0.1)
	splash.local_coords = true
	splash.preprocess = 0.35
	splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	splash.position = Vector3(0.0, 0.04, 2.0)
	splash.emission_box_extents = Vector3(HALF_X, 0.01, 2.0)
	splash.direction = Vector3.UP
	splash.spread = 50.0
	splash.initial_velocity_min = 0.6
	splash.initial_velocity_max = 1.1
	splash.gravity = Vector3(0.0, -7.0, 0.0)
	splash.color_ramp = FxTextures.gradient([Color("e8f4ff", 0.95), Color("7fb2f0", 0.7)])
	splash.emitting = true
	add_child(splash)


## Low drifting mist (fog, blizzard and sandstorm haze). `drift` is its sideways speed.
func _fog(amount: int, colors: Array, drift: float) -> void:
	var p := FxTextures.particles("puff", false, _scaled(amount), 7.0, 2.2)
	p.local_coords = true
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = Vector3(-1.0, 0.45, 2.0)
	p.emission_box_extents = Vector3(HALF_X, 0.2, 2.0)
	p.direction = Vector3.RIGHT
	p.spread = 15.0
	p.initial_velocity_min = drift * 0.6
	p.initial_velocity_max = drift
	p.gravity = Vector3.ZERO
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -10.0
	p.angular_velocity_max = 10.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.4
	p.color_ramp = FxTextures.gradient(colors, false)
	p.emitting = true
	add_child(p)


func _storm_clouds() -> void:
	# Two dark banks over the board's sides, so the rain and lightning have a source without the
	# clouds covering the pieces.
	for dir: float in [-1.0, 1.0]:
		var p := FxTextures.particles("puff", false, _scaled(9), 9.0, 2.0)
		p.local_coords = true
		p.preprocess = 9.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.position = Vector3(dir * (HALF_X + 1.4), 3.6, 2.0)
		p.emission_box_extents = Vector3(0.9, 0.4, 2.2)
		p.direction = Vector3(0.0, 0.0, -1.0)
		p.spread = 30.0
		p.initial_velocity_min = 0.05
		p.initial_velocity_max = 0.15
		p.gravity = Vector3.ZERO
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.color_ramp = FxTextures.gradient([Color("4a4f6a", 0.0), Color("3a3f5a", 0.7), Color("2a2d40", 0.65), Color("2a2d40", 0.0)], false)
		p.emitting = true
		add_child(p)


func _lightning() -> void:
	var bolt := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 4.4)
	bolt.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_texture = FxTextures.texture("bolt")
	m.albedo_color = Color("e8f6ff")
	m.render_priority = 3
	bolt.material_override = m
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.position = Vector3(randf_range(-HALF_X, HALF_X), 2.6, randf_range(0.4, 3.4))
	add_child(bolt)
	var light := OmniLight3D.new()
	light.light_color = Color("d8ecff")
	light.light_energy = 3.0
	light.omni_range = 9.0
	light.position = bolt.position + Vector3(0.0, 1.5, 0.0)
	add_child(light)
	var t := create_tween()
	for k in 3:
		t.tween_property(m, "albedo_color:a", 0.1, 0.04)
		t.tween_property(m, "albedo_color:a", 1.0, 0.04)
	t.tween_property(m, "albedo_color:a", 0.0, 0.2)
	t.parallel().tween_property(light, "light_energy", 0.0, 0.3)
	t.tween_callback(bolt.queue_free)
	t.tween_callback(light.queue_free)


func _fireflies() -> void:
	var p := FxTextures.particles("sparkle", false, _scaled(30), 3.2, 0.3)
	p.local_coords = true
	p.preprocess = 3.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = Vector3(0.0, 1.0, 2.0)
	p.emission_box_extents = Vector3(HALF_X, 0.6, 2.0)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.35
	p.gravity = Vector3.ZERO
	p.tangential_accel_min = -0.4
	p.tangential_accel_max = 0.4
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.0), Vector2(0.15, 1.0), Vector2(0.35, 0.35), Vector2(0.55, 1.0), Vector2(0.8, 0.5), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient([Color("ffe600"), Color("c8f000"), Color("8ad000")])
	p.emitting = true
	add_child(p)
	var glow := FxTextures.particles("dot", true, _scaled(28), 3.2, 0.5)
	glow.local_coords = true
	glow.preprocess = 3.2
	glow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	glow.position = p.position
	glow.emission_box_extents = p.emission_box_extents
	glow.direction = Vector3.UP
	glow.spread = 180.0
	glow.initial_velocity_min = 0.1
	glow.initial_velocity_max = 0.35
	glow.gravity = Vector3.ZERO
	glow.scale_amount_curve = p.scale_amount_curve
	glow.color_ramp = FxTextures.gradient([Color("fffbb0", 0.5), Color("e6ff7a", 0.4), Color("b8ff4a", 0.3)])
	glow.emitting = true
	add_child(glow)


func _bubbles() -> void:
	var p := FxTextures.particles("bubble", false, _scaled(30), 3.6, 0.36)
	p.local_coords = true
	p.preprocess = 3.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = Vector3(0.0, 0.25, 2.0)
	p.emission_box_extents = Vector3(HALF_X, 0.1, 2.0)
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.7
	p.gravity = Vector3(0.15, 0.0, 0.0)
	p.angle_min = 0.0
	p.angle_max = 0.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.2), Vector2(0.2, 1.0), Vector2(0.92, 1.05), Vector2(0.96, 1.4), Vector2(1.0, 0.0)])
	p.color_initial_ramp = FxTextures.gradient([Color("ffffff", 1.0), Color("8fdcff", 1.0), Color("ff9ee6", 1.0)], false)
	p.emitting = true
	add_child(p)


# --- Sky shows -----------------------------------------------------------------------------------

func _meteor() -> void:
	var root := Node3D.new()
	var start := Vector3(randf_range(-HALF_X - 2.0, HALF_X - 1.0), 6.2, randf_range(-0.5, 1.5))
	var end := start + Vector3(randf_range(2.5, 4.0), -3.8, randf_range(2.0, 3.0))
	root.position = start
	add_child(root)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.4
	sphere.radial_segments = 12
	sphere.rings = 6
	head.mesh = sphere
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(2.2, 1.4, 0.6)
	head.material_override = m
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(head)
	var trail := FxTextures.particles("flame", false, 34, 0.55, 0.5)
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.06
	trail.spread = 180.0
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 0.2
	trail.gravity = Vector3.ZERO
	trail.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	trail.color_ramp = FxTextures.gradient([Color("fff3a8"), Color("ff8a1f"), Color("c8341c")])
	trail.emitting = true
	root.add_child(trail)
	var t := create_tween()
	t.tween_property(root, "position", end, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(head, "scale", Vector3.ONE * 0.2, 0.25).set_delay(0.65)
	t.tween_callback(func() -> void: trail.emitting = false)
	t.tween_interval(0.6)
	t.tween_callback(root.queue_free)


func _firework() -> void:
	var launch := Vector3(randf_range(-HALF_X, HALF_X), 0.0, 5.0)
	var burst_at := Vector3(launch.x + randf_range(-1.0, 1.0), randf_range(3.6, 4.8), randf_range(1.0, 2.6))
	var rocket := FxTextures.particles("sparkle", true, 18, 0.35, 0.16)
	rocket.local_coords = false
	rocket.spread = 180.0
	rocket.initial_velocity_min = 0.0
	rocket.initial_velocity_max = 0.3
	rocket.gravity = Vector3(0.0, -1.0, 0.0)
	rocket.color_ramp = FxTextures.gradient([Color("ffffff"), Color("fff1b0"), Color("ffb020")])
	rocket.emitting = true
	rocket.position = launch
	add_child(rocket)
	var t := create_tween()
	t.tween_property(rocket, "position", burst_at, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		rocket.emitting = false
		_firework_burst(burst_at))
	t.tween_interval(0.5)
	t.tween_callback(rocket.queue_free)


func _firework_burst(at: Vector3) -> void:
	var hue := randf()
	var base := Color.from_hsv(hue, 0.75, 1.0)
	if not _firework_palette.is_empty():
		base = _firework_palette.pick_random()
		hue = base.h
	var p := FxTextures.particles("star" if randf() < 0.5 else "sparkle", false, _scaled(50), 1.3, 0.3)
	p.local_coords = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.position = at
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 2.8
	p.gravity = Vector3(0.0, -1.2, 0.0)
	p.damping_min = 0.8
	p.damping_max = 1.2
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(0.7, 0.8), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient([Color("ffffff"), base, Color.from_hsv(fposmod(hue + 0.1, 1.0), 0.8, 0.9)])
	p.emitting = true
	add_child(p)
	var light := OmniLight3D.new()
	light.light_color = base
	light.light_energy = 1.6
	light.omni_range = 6.0
	light.position = at
	add_child(light)
	var t := create_tween()
	t.tween_property(light, "light_energy", 0.0, 0.6)
	t.tween_callback(light.queue_free)
	t.tween_interval(1.0)
	t.tween_callback(p.queue_free)


func _aurora() -> void:
	var ribbon := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(13.0, 1.6)
	plane.subdivide_width = 48
	plane.orientation = PlaneMesh.FACE_Z
	ribbon.mesh = plane
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float speed = 0.35;
void vertex() {
	VERTEX.z += sin(VERTEX.x * 0.7 + TIME * speed * 2.0) * 0.6 + sin(VERTEX.x * 1.9 - TIME * speed * 3.1) * 0.2;
	VERTEX.y += sin(VERTEX.x * 1.1 + TIME * speed) * 0.25;
}
void fragment() {
	float band = UV.x * 3.0 + TIME * speed * 0.6;
	vec3 green = vec3(0.25, 1.0, 0.65);
	vec3 teal = vec3(0.2, 0.75, 1.0);
	vec3 violet = vec3(0.7, 0.35, 1.0);
	vec3 col = mix(mix(green, teal, 0.5 + 0.5 * sin(band)), violet, 0.5 + 0.5 * sin(band * 0.7 + 1.3));
	float curtain = 0.55 + 0.45 * sin(UV.x * 40.0 + sin(UV.x * 7.0 + TIME) * 3.0);
	float vertical = smoothstep(0.0, 0.35, 1.0 - UV.y) * smoothstep(0.0, 0.12, UV.y);
	float ends = smoothstep(0.0, 0.12, UV.x) * smoothstep(0.0, 0.12, 1.0 - UV.x);
	ALBEDO = col;
	ALPHA = curtain * vertical * ends * 0.55;
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	ribbon.material_override = m
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ribbon.position = Vector3(0.0, 4.6, 0.2)
	ribbon.rotation.x = deg_to_rad(-12.0)
	add_child(ribbon)
	var sparkle := FxTextures.particles("sparkle", true, _scaled(16), 2.0, 0.12)
	sparkle.local_coords = true
	sparkle.preprocess = 2.0
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparkle.position = Vector3(0.0, 4.2, 0.8)
	sparkle.emission_box_extents = Vector3(5.5, 0.8, 0.4)
	sparkle.gravity = Vector3.ZERO
	sparkle.initial_velocity_max = 0.05
	sparkle.color_ramp = FxTextures.gradient([Color("ffffff"), Color("aaffdd"), Color("b05cff")])
	sparkle.emitting = true
	add_child(sparkle)


# --- Models --------------------------------------------------------------------------------------

## Two flapping wings around a body; returns {root, left, right} pivots.
func _winged(key: String, body: Array, wing: Array, span: float) -> Dictionary:
	var root := PropKit.model(key + "/body", body)
	var left := Node3D.new()
	left.position = Vector3(-span, 0.0, 0.0)
	left.add_child(PropKit.model(key + "/wing", wing))
	root.add_child(left)
	var right := Node3D.new()
	right.position = Vector3(span, 0.0, 0.0)
	right.scale = Vector3(-1.0, 1.0, 1.0)
	right.add_child(PropKit.model(key + "/wing", wing))
	root.add_child(right)
	return {"root": root, "left": left, "right": right}


func _flap(actor: Dictionary, t: float, rate: float, amount: float) -> void:
	var a := sin(t * rate + float(actor.get("phase", 0.0))) * amount
	(actor["left"] as Node3D).rotation.z = a
	(actor["right"] as Node3D).rotation.z = a


# --- Fly-bys -------------------------------------------------------------------------------------

## A flock crossing the sky: "bird", "bat", "gull", "raven" or "vulture".
func _flock(kind: String) -> void:
	var bats := kind == "bat"
	var count := 4 if reduced else (6 if bats else (3 if kind == "vulture" else 7))
	var key := kind
	var body_color: String = {"bat": "2a1f3a", "gull": "ffffff", "raven": "1d1a2a", "vulture": "4a3a2e"}.get(kind, "3a3150")
	var body := [
		PropKit.pt(body_color, ShapeKit.capsule(0.045, 0.2), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt(body_color, ShapeKit.sphere(0.045), Vector3(0.0, 0.03, -0.1)),
	]
	if not bats:
		var beak: String = {"raven": "3a3a48", "vulture": "e8d0a0"}.get(kind, "ffb020")
		body.append(PropKit.pt(beak, ShapeKit.cone(0.02, 0.06, 8), Vector3(0.0, 0.03, -0.16), Vector3(-PI / 2.0, 0.0, 0.0), 0.0))
	var wing_poly := PackedVector2Array([Vector2(0.0, 0.03), Vector2(-0.2, 0.0), Vector2(-0.26, -0.05), Vector2(-0.12, -0.04), Vector2(0.0, -0.05)]) if bats \
		else PackedVector2Array([Vector2(0.0, 0.04), Vector2(-0.22, 0.01), Vector2(-0.18, -0.03), Vector2(0.0, -0.04)])
	var wing_color: String = {"bat": "4a3a6a", "gull": "dfe6ee", "raven": "2a2640", "vulture": "5a4636"}.get(kind, "5a4f78")
	var wing := [PropKit.pt(wing_color, ShapeKit.prism(wing_poly, 0.012, 0.004), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, 0.0), 0.01)]
	for i in count:
		var parts := _winged(key, body, wing, 0.04)
		var root: Node3D = parts["root"]
		var row := int((i + 1) / 2.0)
		var offset := Vector3(row * 0.7 * (1.0 if i % 2 == 0 else -1.0), randf_range(-0.2, 0.2), row * 0.9)
		root.scale = Vector3.ONE * (2.0 if bats else (2.7 if kind == "vulture" else 2.2))
		_actor(root, _tick_flock, {"left": parts["left"], "right": parts["right"], "offset": offset,
			"phase": randf() * TAU, "bats": bats, "last": i == count - 1})
	_flock_reset()


var _flock_from := Vector3.ZERO
var _flock_to := Vector3.ZERO
var _flock_start := 0.0
var _flock_time := 6.0


func _flock_reset() -> void:
	var y := randf_range(2.2, 3.2)
	var z := randf_range(0.8, 3.0)
	var dir := 1.0 if randf() < 0.5 else -1.0
	_flock_from = Vector3(-8.0 * dir, y, z)
	_flock_to = Vector3(8.0 * dir, y + randf_range(-0.5, 0.5), z + randf_range(-1.0, 1.0))
	_flock_start = _time + randf_range(0.0, 2.5) * (2.0 if reduced else 1.0)
	_flock_time = randf_range(5.0, 7.0)


func _tick_flock(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var k := (t - _flock_start) / _flock_time
	if k > 1.0 and actor["last"]:
		_flock_reset()
	node.visible = k >= 0.0 and k <= 1.0
	if not node.visible:
		return
	var heading := (_flock_to - _flock_from).normalized()
	var offset: Vector3 = actor["offset"]
	var side := heading.cross(Vector3.UP).normalized()
	var pos := _flock_from.lerp(_flock_to, k) + side * offset.x - heading * offset.z + Vector3(0.0, offset.y, 0.0)
	var bats: bool = actor["bats"]
	if bats:
		pos.y += sin(t * 5.0 + float(actor["phase"])) * 0.18
	node.position = pos
	node.look_at(to_global(pos + heading), Vector3.UP)
	_flap(actor, t, 22.0 if bats else 13.0, 0.9 if bats else 0.6)


func _butterfly(i: int) -> void:
	var colors := ["ff7ab8", "ffd23f", "6fc3ff", "b05cff", "4dffb0"]
	var color: String = colors[i % colors.size()]
	var body := [PropKit.pt("2a1f3a", ShapeKit.capsule(0.015, 0.1), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.0)]
	var wing_poly := PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.08, 0.07), Vector2(-0.12, 0.02), Vector2(-0.07, -0.05), Vector2(0.0, -0.03)])
	var wing := [PropKit.pt(color, ShapeKit.prism(wing_poly, 0.006, 0.002), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, 0.0), 0.008)]
	var parts := _winged("butterfly_" + color, body, wing, 0.012)
	var root: Node3D = parts["root"]
	root.scale = Vector3.ONE * 2.8
	var center := Vector3(randf_range(-HALF_X + 0.8, HALF_X - 0.8), randf_range(1.0, 1.6), randf_range(0.6, 3.4))
	_actor(root, _tick_butterfly, {"left": parts["left"], "right": parts["right"], "center": center,
		"phase": randf() * TAU, "radius": Vector2(randf_range(0.6, 1.4), randf_range(0.4, 0.9))})


func _tick_butterfly(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var c: Vector3 = actor["center"]
	var r: Vector2 = actor["radius"]
	var ph: float = actor["phase"]
	var pos := c + Vector3(sin(t * 0.7 + ph) * r.x, sin(t * 2.3 + ph) * 0.18, sin(t * 1.1 + ph * 1.7) * r.y)
	var ahead := c + Vector3(sin((t + 0.1) * 0.7 + ph) * r.x, pos.y - c.y, sin((t + 0.1) * 1.1 + ph * 1.7) * r.y)
	node.position = pos
	if not ahead.is_equal_approx(pos):
		node.look_at(to_global(ahead), Vector3.UP)
	_flap(actor, t, 24.0, 1.1)


func _paper_plane(i: int) -> void:
	var poly := PackedVector2Array([Vector2(0.0, -0.22), Vector2(0.13, 0.12), Vector2(0.0, 0.07), Vector2(-0.13, 0.12)])
	var plane := PropKit.model("paper_plane", [
		PropKit.pt("ffffff", ShapeKit.prism(poly, 0.012, 0.003), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, 0.0), 0.012),
		PropKit.pt("dde4f0", ShapeKit.prism(PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.015, 0.1), Vector2(-0.015, 0.1)]), 0.05, 0.002), Vector3(0.0, -0.025, 0.0), Vector3(-PI / 2.0, 0.0, 0.0), 0.0),
	])
	plane.scale = Vector3.ONE * 2.0
	var center := Vector3(randf_range(-2.0, 2.0), 2.2 + i * 0.35, randf_range(1.2, 2.8))
	_actor(plane, _tick_plane, {"center": center, "phase": i * TAU / 3.0, "radius": Vector2(randf_range(2.4, 3.6), randf_range(1.0, 1.6)),
		"speed": randf_range(0.35, 0.5)})


func _tick_plane(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var c: Vector3 = actor["center"]
	var r: Vector2 = actor["radius"]
	var a := t * float(actor["speed"]) + float(actor["phase"])
	var pos := c + Vector3(cos(a) * r.x, sin(a * 2.0) * 0.25, sin(a) * r.y)
	var ahead := c + Vector3(cos(a + 0.05) * r.x, sin((a + 0.05) * 2.0) * 0.25, sin(a + 0.05) * r.y)
	node.position = pos
	node.look_at(to_global(ahead), Vector3.UP)
	node.rotate_object_local(Vector3.FORWARD, -0.45)  # Bank into the turn.


func _ufo() -> void:
	var saucer := PropKit.model("ufo", [
		PropKit.pt("c9d2de", ShapeKit.sphere(0.5, 0.18, 28), Vector3.ZERO),
		PropKit.pt("9aa6b8", ShapeKit.torus(0.42, 0.55, 28, 6), Vector3(0.0, -0.01, 0.0)),
		PropKit.pt("9cf6ff|a0.7", ShapeKit.sphere(0.2, 0.26, 20), Vector3(0.0, 0.09, 0.0)),
		PropKit.pt("4dffb0|g2.0", ShapeKit.sphere(0.04), Vector3(0.38, -0.02, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ff5cd6|g2.0", ShapeKit.sphere(0.04), Vector3(-0.38, -0.02, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ffd23f|g2.0", ShapeKit.sphere(0.04), Vector3(0.0, -0.02, 0.38), Vector3.ZERO, 0.0),
		PropKit.pt("6f8bff|g2.0", ShapeKit.sphere(0.04), Vector3(0.0, -0.02, -0.38), Vector3.ZERO, 0.0),
	])
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.12
	cone.bottom_radius = 0.75
	cone.height = 2.6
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
	beam.position = Vector3(0.0, -1.35, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	saucer.add_child(beam)
	saucer.visible = false
	_actor(saucer, _tick_ufo, {"beam": m, "cycle": 9.0, "start": 0.5})


func _tick_ufo(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var cycle: float = float(actor["cycle"]) * (1.6 if reduced else 1.0)
	var k := fposmod(t - float(actor["start"]), cycle)
	var hover := Vector3(sin(t * 0.3) * 1.5, 2.9, 2.0)
	var beam: StandardMaterial3D = actor["beam"]
	node.visible = k < 6.0
	if k < 1.4:
		var e := ease(k / 1.4, 0.3)
		node.position = Vector3(-9.0, 4.5, 0.5).lerp(hover, e)
		beam.albedo_color.a = 0.0
	elif k < 4.4:
		node.position = hover + Vector3(0.0, sin(t * 2.0) * 0.08, 0.0)
		beam.albedo_color.a = 0.22 * clampf(minf(k - 1.6, 4.2 - k) * 3.0, 0.0, 1.0)
	elif k < 6.0:
		var e := ease((k - 4.4) / 1.6, 2.5)
		node.position = hover.lerp(Vector3(9.0, 5.5, 0.0), e)
		beam.albedo_color.a = 0.0
	node.rotation.y = t * 3.0


func _balloon(i: int) -> void:
	var colors := [["ff4d6d", "ffd23f"], ["3d8bff", "ffffff"], ["4dffb0", "b05cff"]]
	var pair: Array = colors[i % colors.size()]
	var parts := [
		PropKit.pt(pair[0], ShapeKit.sphere(0.32, 0.72, 20), Vector3(0.0, 0.62, 0.0)),
		PropKit.pt(pair[1], ShapeKit.torus(0.27, 0.33, 24, 6), Vector3(0.0, 0.62, 0.0)),
		PropKit.pt("8a5a2a", ShapeKit.box(Vector3(0.16, 0.12, 0.16), 0.02, 0.01), Vector3(0.0, 0.08, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("5a3a24", ShapeKit.cylinder(0.006, 0.006, 0.36, 4), Vector3(0.07, 0.3, 0.0), Vector3(0.0, 0.0, 0.18), 0.0),
		PropKit.pt("5a3a24", ShapeKit.cylinder(0.006, 0.006, 0.36, 4), Vector3(-0.07, 0.3, 0.0), Vector3(0.0, 0.0, -0.18), 0.0),
	]
	var balloon := PropKit.model("balloon_%d" % (i % colors.size()), parts)
	var x: float = [-HALF_X - 0.9, HALF_X + 0.9, 0.0][i % 3]
	var z: float = [1.2, 2.6, -0.4][i % 3]
	_actor(balloon, _tick_balloon, {"x": x, "z": z, "phase": i * 7.0, "period": randf_range(18.0, 24.0)})


func _tick_balloon(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var period: float = actor["period"]
	var k := fposmod(t + float(actor["phase"]), period) / period
	node.position = Vector3(float(actor["x"]) + sin(t * 0.4 + float(actor["phase"])) * 0.3, lerpf(-0.6, 6.5, k), float(actor["z"]))
	node.scale = Vector3.ONE * 1.4 * clampf(minf(k * 8.0, (1.0 - k) * 6.0), 0.0, 1.0)
	node.rotation.y = sin(t * 0.3 + float(actor["phase"])) * 0.4


func _cloud(i: int, pixel := false) -> void:
	var cloud: Node3D
	if pixel:
		cloud = PropKit.model("pixel_cloud", [
			PropKit.pt("ffffff", _cube(Vector3(1.6, 0.4, 0.8)), Vector3.ZERO, Vector3.ZERO, 0.03),
			PropKit.pt("ffffff", _cube(Vector3(0.8, 0.4, 0.8)), Vector3(-0.2, 0.4, 0.0), Vector3.ZERO, 0.03),
			PropKit.pt("eef4ff", _cube(Vector3(0.4, 0.4, 0.8)), Vector3(0.4, 0.32, 0.0), Vector3.ZERO, 0.03),
		])
	else:
		cloud = PropKit.model("cloud", [
			PropKit.pt("ffffff", ShapeKit.sphere(0.55, 0.6, 16), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt("ffffff", ShapeKit.sphere(0.42, 0.48, 16), Vector3(0.55, -0.05, 0.1), Vector3.ZERO, 0.0),
			PropKit.pt("ffffff", ShapeKit.sphere(0.45, 0.5, 16), Vector3(-0.55, -0.04, -0.05), Vector3.ZERO, 0.0),
			PropKit.pt("eef4ff", ShapeKit.sphere(0.36, 0.4, 16), Vector3(0.2, 0.22, -0.1), Vector3.ZERO, 0.0),
		])
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.6, 1.6)
	shadow.mesh = plane
	shadow.material_override = FxTextures.decal_material("dot", Color(0.1, 0.1, 0.2, 0.22), false)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	var z := 0.6 + i * 1.3
	_actor(cloud, _tick_cloud, {"shadow": shadow, "z": z, "y": 4.4 + i * 0.3, "speed": randf_range(0.25, 0.4), "offset": i * 4.5})


func _tick_cloud(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var span := 16.0
	var x := fposmod(t * float(actor["speed"]) + float(actor["offset"]), span) - span / 2.0
	node.position = Vector3(x, float(actor["y"]), float(actor["z"]))
	var shadow: MeshInstance3D = actor["shadow"]
	shadow.position = Vector3(x + 0.6, 0.03, float(actor["z"]))
	shadow.visible = absf(x + 0.6) < HALF_X + 0.6


func _ghost(i: int) -> void:
	var ghost := MeshInstance3D.new()
	ghost.mesh = FxTextures.quad(0.95)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = FxTextures.texture("ghost")
	m.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	m.render_priority = 2
	ghost.material_override = m
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_actor(ghost, _tick_ghost, {"mat": m, "phase": i * 2.4, "center": Vector3(-3.0 + i * 3.0, 1.3, 1.0 + i)})


func _tick_ghost(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	var c: Vector3 = actor["center"]
	node.position = c + Vector3(sin(t * 0.5 + ph) * 1.4, sin(t * 1.8 + ph) * 0.15, sin(t * 0.35 + ph) * 1.0)
	var cycle := fposmod(t * 0.25 + ph, 1.0)
	(actor["mat"] as StandardMaterial3D).albedo_color.a = 0.75 * clampf(minf(cycle * 5.0, (1.0 - cycle) * 5.0), 0.0, 1.0)


# --- Little people on the rim --------------------------------------------------------------------

func _person(key: String, coat: String, head: String, hat: Array, extra: Array = []) -> Node3D:
	var parts := [
		PropKit.pt(coat, ShapeKit.capsule(0.075, 0.22), Vector3(0.0, 0.13, 0.0)),
		PropKit.pt(head, ShapeKit.sphere(0.065), Vector3(0.0, 0.3, 0.0)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.012), Vector3(-0.022, 0.31, -0.058), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.012), Vector3(0.022, 0.31, -0.058), Vector3.ZERO, 0.0),
	]
	parts.append_array(hat)
	parts.append_array(extra)
	return PropKit.model(key, parts)


func _villager(i: int) -> void:
	var coats := ["ff8a5a", "3d8bff", "4dbf6a", "b05cff", "ffd23f"]
	var hats := [
		[PropKit.pt("8a5a2a", ShapeKit.cylinder(0.11, 0.11, 0.015, 16), Vector3(0.0, 0.36, 0.0)), PropKit.pt("8a5a2a", ShapeKit.cylinder(0.05, 0.06, 0.07, 12), Vector3(0.0, 0.4, 0.0))],
		[PropKit.pt("ff4d6d", ShapeKit.cone(0.07, 0.12, 12), Vector3(0.0, 0.42, 0.0))],
		[PropKit.pt("ffffff", ShapeKit.sphere(0.07, 0.07, 12), Vector3(0.0, 0.36, 0.0))],
	]
	var person := _person("villager_%d" % i, coats[i % coats.size()], "ffd6b0", hats[i % hats.size()])
	_actor(person, _tick_villager, {"forward": i % 2 == 0, "speed": randf_range(0.35, 0.55), "offset": i * 3.7})


func _tick_villager(actor: Dictionary, t: float, _delta: float) -> void:
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length)
	if not actor["forward"]:
		along = length - along
	_place_on_rim(actor["node"], along, actor["forward"], t * 8.0 + float(actor["offset"]))


func _army() -> void:
	var soldier := [
		PropKit.pt("1d1736", ShapeKit.cylinder(0.065, 0.06, 0.16, 14), Vector3(0.0, 0.44, 0.0)),
		PropKit.pt("ffd23f", ShapeKit.sphere(0.018), Vector3(0.0, 0.4, -0.06), Vector3.ZERO, 0.0),
		PropKit.pt("8a8f9e", ShapeKit.cylinder(0.01, 0.01, 0.3, 6), Vector3(0.09, 0.27, 0.0), Vector3.ZERO, 0.008),
	]
	var count := 5 if reduced else 8
	for i in count:
		var extra: Array = soldier.duplicate()
		var key := "soldier"
		if i == 0:
			# The drummer leads.
			extra = [soldier[0], soldier[1], PropKit.pt("ffffff", ShapeKit.cylinder(0.07, 0.07, 0.08, 14), Vector3(0.0, 0.14, -0.09), Vector3(PI / 2.0, 0.0, 0.0)),
				PropKit.pt("e8341c", ShapeKit.torus(0.06, 0.075, 14, 4), Vector3(0.0, 0.14, -0.09), Vector3(PI / 2.0, 0.0, 0.0), 0.0)]
			key = "drummer"
		var person := _person(key, "e8341c", "ffd6b0", [], extra)
		_actor(person, _tick_column, {"index": i, "count": count, "gap": 0.42, "speed": 0.5, "step_rate": 6.0})


func _parade() -> void:
	var float_parts := [
		PropKit.pt("ff4d6d", ShapeKit.box(Vector3(0.62, 0.3, 0.12), 0.04, 0.015), Vector3(0.0, 0.1, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ffd23f", ShapeKit.box(Vector3(0.66, 0.34, 0.03), 0.05, 0.01), Vector3(0.0, 0.17, 0.0), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("1d1736", ShapeKit.cylinder(0.05, 0.05, 0.03, 12), Vector3(-0.2, 0.04, -0.17), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("1d1736", ShapeKit.cylinder(0.05, 0.05, 0.03, 12), Vector3(0.2, 0.04, -0.17), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("8a8f9e", ShapeKit.cylinder(0.008, 0.008, 0.4, 6), Vector3(0.0, 0.38, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("4dffb0", ShapeKit.sphere(0.14, 0.17, 16), Vector3(0.0, 0.64, 0.0)),
		PropKit.pt("b05cff", ShapeKit.sphere(0.1, 0.12, 16), Vector3(0.18, 0.54, 0.0)),
	]
	var parade_float := PropKit.model("parade_float", float_parts)
	var band := 2 if reduced else 4
	_actor(parade_float, _tick_column, {"index": 0, "count": band + 1, "gap": 0.5, "speed": 0.42, "step_rate": 0.0, "lead_gap": 0.6})
	var trumpet := [PropKit.pt("ffd23f|g0.4", ShapeKit.cone(0.035, 0.12, 10), Vector3(0.0, 0.3, -0.12), Vector3(-PI / 2.0, 0.0, 0.0), 0.008)]
	for i in band:
		var hat := [PropKit.pt("ffd23f", ShapeKit.cylinder(0.06, 0.065, 0.06, 12), Vector3(0.0, 0.38, 0.0)), PropKit.pt("ffffff", ShapeKit.sphere(0.025), Vector3(0.0, 0.43, 0.0), Vector3.ZERO, 0.0)]
		var player := _person("bandsman", "3d8bff", "ffd6b0", hat, trumpet)
		_actor(player, _tick_column, {"index": i + 1, "count": band + 1, "gap": 0.5, "speed": 0.42, "step_rate": 7.0, "lead_gap": 0.6})
	var confetti := FxTextures.particles("square", false, _scaled(30), 1.4, 0.06)
	confetti.local_coords = true
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	confetti.emission_sphere_radius = 0.2
	confetti.direction = Vector3.UP
	confetti.spread = 40.0
	confetti.initial_velocity_min = 1.0
	confetti.initial_velocity_max = 1.6
	confetti.gravity = Vector3(0.0, -2.2, 0.0)
	confetti.color_initial_ramp = FxTextures.rainbow()
	confetti.angular_velocity_min = -400.0
	confetti.angular_velocity_max = 400.0
	confetti.emitting = true
	parade_float.add_child(confetti)
	confetti.position = Vector3(0.0, 0.8, 0.0)


## A column (army, parade) marching the rim path; member `index` walks `gap` behind the leader.
func _tick_column(actor: Dictionary, t: float, _delta: float) -> void:
	var length := _rim_length()
	var gap: float = actor["gap"]
	var tail := float(actor["count"]) * gap + 1.0
	var lead := fposmod(t * float(actor["speed"]), length + tail)
	var along := lead - float(actor["index"]) * gap - (float(actor.get("lead_gap", 0.0)) if int(actor["index"]) > 0 else 0.0)
	var rate: float = actor["step_rate"]
	_place_on_rim(actor["node"], along, true, t * rate if rate > 0.0 else 0.0)


static func _rim_length() -> float:
	var total := 0.0
	for i in RIM_PATH.size() - 1:
		total += (RIM_PATH[i + 1] - RIM_PATH[i]).length()
	return total


## Puts a walker `along` the rim path, facing its direction of travel. Walkers pop in and out at
## the path's ends (the centre line), and hide while off the path.
func _place_on_rim(node: Node3D, along: float, forward: bool, step: float) -> void:
	var length := _rim_length()
	var fade := clampf(minf(along, length - along) * 3.0, 0.0, 1.0)
	node.visible = fade > 0.01
	if not node.visible:
		return
	var at := Vector2.ZERO
	var heading := Vector2.RIGHT
	var left := along
	for i in RIM_PATH.size() - 1:
		var a: Vector2 = RIM_PATH[i]
		var b: Vector2 = RIM_PATH[i + 1]
		var seg := (b - a).length()
		if left <= seg or i == RIM_PATH.size() - 2:
			at = a + (b - a) * clampf(left / seg, 0.0, 1.0)
			heading = (b - a).normalized()
			break
		left -= seg
	if not forward:
		heading = -heading
	node.scale = Vector3.ONE * PEOPLE_SCALE * fade
	node.position = Vector3(at.x, RIM_Y + absf(sin(step)) * 0.035, at.y)
	node.rotation = Vector3(0.0, atan2(-heading.x, -heading.y), sin(step) * 0.08)


# --- Holiday ambience ----------------------------------------------------------------------------

## Floating jack-o'-lantern lights drifting over the tiles.
func _pumpkin_lights() -> void:
	var p := FxTextures.particles("pumpkin", false, _scaled(14), 4.0, 0.3)
	p.local_coords = true
	p.preprocess = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = Vector3(0.0, 1.5, 2.0)
	p.emission_box_extents = Vector3(HALF_X, 0.5, 2.0)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.08
	p.initial_velocity_max = 0.25
	p.gravity = Vector3.ZERO
	p.angle_min = -15.0
	p.angle_max = 15.0
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.0), Vector2(0.2, 1.0), Vector2(0.8, 1.0), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient([Color("ffb04a"), Color("ff8a1f"), Color("ff7a12")])
	p.emitting = true
	add_child(p)


## Santa's sleigh and four reindeer cross the sky every few seconds, trailing sparkles.
func _sleigh() -> void:
	var team := Node3D.new()
	var parts := [
		PropKit.pt("d62f3a", ShapeKit.box(Vector3(0.5, 0.22, 0.3), 0.05, 0.02), Vector3(0, 0.15, 0)),
		PropKit.pt("d62f3a", ShapeKit.box(Vector3(0.12, 0.34, 0.3), 0.05, 0.02), Vector3(0.24, 0.2, 0)),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.62, 0.025, 0.025), 0.008, 0.004), Vector3(0.02, 0.0, 0.13)),
		PropKit.pt("ffcf3f", ShapeKit.box(Vector3(0.62, 0.025, 0.025), 0.008, 0.004), Vector3(0.02, 0.0, -0.13)),
		PropKit.pt("ffcf3f", ShapeKit.torus(0.05, 0.07, 12, 4), Vector3(0.34, 0.06, 0.13), Vector3(PI / 2.0, 0, 0), 0.0),
		PropKit.pt("ffcf3f", ShapeKit.torus(0.05, 0.07, 12, 4), Vector3(0.34, 0.06, -0.13), Vector3(PI / 2.0, 0, 0), 0.0),
		PropKit.pt("8a5a2a", ShapeKit.sphere(0.13, 0.22, 12), Vector3(-0.17, 0.33, 0)),
		PropKit.pt("d62f3a", ShapeKit.capsule(0.08, 0.2, 12), Vector3(0.02, 0.36, 0)),
		PropKit.pt("ffd6b0", ShapeKit.sphere(0.06, -1.0, 12), Vector3(0.02, 0.52, 0)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.06, 0.08, 10), Vector3(0.06, 0.48, 0), Vector3.ZERO, 0.0),
		PropKit.pt("d62f3a", ShapeKit.cone(0.06, 0.12, 10), Vector3(0.0, 0.61, 0), Vector3(0, 0, 0.4)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.025, -1.0, 8), Vector3(-0.05, 0.66, 0), Vector3.ZERO, 0.0),
	]
	team.add_child(PropKit.model("sleigh", parts))
	for i in 4:
		var deer := [
			PropKit.pt("8a5a2a", ShapeKit.capsule(0.055, 0.26, 10), Vector3(0, 0.0, 0), Vector3(0, 0, PI / 2.0)),
			PropKit.pt("8a5a2a", ShapeKit.sphere(0.05, -1.0, 10), Vector3(0.15, 0.08, 0)),
			PropKit.pt("c8a070", ShapeKit.cone(0.015, 0.09, 6), Vector3(0.13, 0.15, 0.025), Vector3(0.3, 0, -0.3), 0.0),
			PropKit.pt("c8a070", ShapeKit.cone(0.015, 0.09, 6), Vector3(0.13, 0.15, -0.025), Vector3(-0.3, 0, -0.3), 0.0),
			PropKit.pt("6a4020", ShapeKit.cylinder(0.012, 0.012, 0.12, 5), Vector3(0.08, -0.08, 0.03), Vector3(0, 0, 0.6), 0.0),
			PropKit.pt("6a4020", ShapeKit.cylinder(0.012, 0.012, 0.12, 5), Vector3(-0.08, -0.08, -0.03), Vector3(0, 0, -0.6), 0.0),
		]
		if i == 0:
			deer.append(PropKit.pt("ff3d3d|g2.0", ShapeKit.sphere(0.02, -1.0, 8), Vector3(0.2, 0.08, 0), Vector3.ZERO, 0.0))
		var reindeer := PropKit.model("reindeer_lead" if i == 0 else "reindeer", deer)
		reindeer.position = Vector3(0.62 + floori(i / 2.0) * 0.38, 0.22, 0.12 if i % 2 == 0 else -0.12)
		team.add_child(reindeer)
	var trail := FxTextures.particles("sparkle", false, _scaled(30), 0.9, 0.16)
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.1
	trail.spread = 180.0
	trail.initial_velocity_max = 0.15
	trail.gravity = Vector3(0, -0.4, 0)
	trail.color_ramp = FxTextures.gradient([Color("ffffff"), Color("fff1b0"), Color("ffcf3f")])
	trail.position = Vector3(-0.3, 0.1, 0)
	trail.emitting = true
	team.add_child(trail)
	team.scale = Vector3.ONE * 1.6
	_actor(team, _tick_sleigh, {"trail": trail, "cycle": 10.0})


func _tick_sleigh(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var cycle: float = float(actor["cycle"]) * (1.6 if reduced else 1.0)
	var k := fposmod(t + 1.0, cycle) / 5.5
	node.visible = k <= 1.0
	(actor["trail"] as CPUParticles3D).emitting = node.visible
	if not node.visible:
		return
	node.position = Vector3(lerpf(-9.0, 9.0, k), 3.3 + sin(k * PI) * 0.6 + sin(t * 4.0) * 0.06, lerpf(1.0, 2.6, k))
	node.rotation = Vector3(0.0, 0.0, cos(k * PI) * 0.12)


## Heart-shaped balloons drifting up from the tiles on ribbons.
func _heart_balloons() -> void:
	var colors := ["ff2f5f", "ff7aa0", "e8344e", "ffb3d1"]
	for i in (4 if reduced else 7):
		var color: String = colors[i % colors.size()]
		var balloon := PropKit.model("heart_balloon_" + color, [
			PropKit.pt(color, ShapeKit.sphere(0.11, -1.0, 14), Vector3(-0.075, 0.05, 0)),
			PropKit.pt(color, ShapeKit.sphere(0.11, -1.0, 14), Vector3(0.075, 0.05, 0)),
			PropKit.pt(color, ShapeKit.cone(0.155, 0.2, 14), Vector3(0, -0.09, 0), Vector3(PI, 0, 0)),
			PropKit.pt("ffffff", ShapeKit.sphere(0.025, -1.0, 6), Vector3(-0.09, 0.1, 0.09), Vector3.ZERO, 0.0),
			PropKit.pt("c8c0b0", ShapeKit.cylinder(0.004, 0.004, 0.5, 4), Vector3(0, -0.44, 0), Vector3.ZERO, 0.0),
		])
		balloon.scale = Vector3.ONE * 1.5
		_actor(balloon, _tick_heart_balloon, {"x": randf_range(-HALF_X, HALF_X), "z": randf_range(0.5, 3.6),
			"phase": i * 2.3, "period": randf_range(11.0, 15.0)})


func _tick_heart_balloon(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var period: float = actor["period"]
	var ph: float = actor["phase"]
	var k := fposmod(t + ph, period) / period
	node.position = Vector3(float(actor["x"]) + sin(t * 0.6 + ph) * 0.35, lerpf(1.2, 6.5, k), float(actor["z"]))
	node.scale = Vector3.ONE * 1.5 * clampf(minf(k * 10.0, (1.0 - k) * 6.0), 0.0, 1.0)
	node.rotation.z = sin(t * 1.2 + ph) * 0.15


## Strings of glowing red lanterns across your half.
func _lantern_strings() -> void:
	for row in 2:
		var z := 1.0 + row * 2.0
		var cord := []
		for i in 10:
			var x0 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, i / 10.0)
			var x1 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, (i + 1) / 10.0)
			var a := Vector3(x0, _sag(x0), z)
			var b := Vector3(x1, _sag(x1), z)
			cord.append(PropKit.pt("5a3a24", ShapeKit.cylinder(0.008, 0.008, (b - a).length(), 4), (a + b) * 0.5,
				Vector3(0, 0, atan2(b.y - a.y, b.x - a.x) - PI / 2.0), 0.0))
		add_child(PropKit.model("lantern_cord_%d" % row, cord))
		for i in 5:
			var x := lerpf(-3.6, 3.6, i / 4.0) + (0.4 if row == 1 else 0.0)
			var lantern := PropKit.model("hanging_lantern", [
				PropKit.pt("ffcf3f", ShapeKit.cylinder(0.06, 0.07, 0.04, 12), Vector3(0, -0.08, 0)),
				PropKit.pt("e8282e|g0.8", ShapeKit.sphere(0.13, 0.22, 16), Vector3(0, -0.22, 0)),
				PropKit.pt("ffcf3f", ShapeKit.cylinder(0.07, 0.06, 0.04, 12), Vector3(0, -0.35, 0)),
				PropKit.pt("ffcf3f", ShapeKit.cylinder(0.006, 0.006, 0.08, 5), Vector3(0, -0.41, 0), Vector3.ZERO, 0.0),
				PropKit.pt("e8282e", ShapeKit.cone(0.03, 0.1, 8), Vector3(0, -0.49, 0), Vector3(PI, 0, 0)),
			])
			lantern.position = Vector3(x, _sag(x), z)
			lantern.scale = Vector3.ONE * 1.3
			_actor(lantern, _tick_hanging, {"phase": i * 1.3 + row, "amount": 0.08})


func _sag(x: float) -> float:
	var u := x / (HALF_X + 0.6)
	return 3.2 - 0.45 * (1.0 - u * u)


func _tick_hanging(actor: Dictionary, t: float, _delta: float) -> void:
	(actor["node"] as Node3D).rotation.z = sin(t * 1.4 + float(actor["phase"])) * float(actor["amount"])


## Fiesta banderitas: strings of little triangle flags fluttering over your half.
func _banderitas() -> void:
	var colors := ["ff3d7f", "ffcf3f", "27c98f", "3d8bff", "ff8a1f", "b05cff", "ffffff"]
	var flag := PackedVector2Array([Vector2(-0.13, 0.0), Vector2(0.13, 0.0), Vector2(0.0, -0.24)])
	for row in (2 if reduced else 3):
		var z := 0.7 + row * 1.3
		var cord := []
		for i in 10:
			var x0 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, i / 10.0)
			var x1 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, (i + 1) / 10.0)
			var a := Vector3(x0, _sag(x0) - 0.4, z)
			var b := Vector3(x1, _sag(x1) - 0.4, z)
			cord.append(PropKit.pt("f6efe0", ShapeKit.cylinder(0.006, 0.006, (b - a).length(), 4), (a + b) * 0.5,
				Vector3(0, 0, atan2(b.y - a.y, b.x - a.x) - PI / 2.0), 0.0))
		add_child(PropKit.model("bunting_cord_%d" % row, cord))
		var count := 16
		for i in count:
			var x := lerpf(-HALF_X - 0.3, HALF_X + 0.3, (i + 0.5) / count)
			var color: String = colors[(i + row * 3) % colors.size()]
			var pennant := PropKit.model("banderita_" + color, [PropKit.pt(color, ShapeKit.prism(flag, 0.01, 0.002), Vector3.ZERO, Vector3.ZERO, 0.01)])
			pennant.position = Vector3(x, _sag(x) - 0.4, z)
			pennant.scale = Vector3.ONE * 1.4
			_actor(pennant, _tick_pennant, {"phase": i * 0.7 + row * 1.9})


func _tick_pennant(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	node.rotation = Vector3(sin(t * 3.0 + ph) * 0.35, 0.0, sin(t * 1.7 + ph) * 0.06)


## Sun glints twinkling over the half (beach days).
func _glints() -> void:
	var p := FxTextures.particles("sparkle", false, _scaled(18), 1.2, 0.22)
	p.local_coords = true
	p.preprocess = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = Vector3(0.0, 0.5, 2.0)
	p.emission_box_extents = Vector3(HALF_X, 0.4, 2.0)
	p.gravity = Vector3.ZERO
	p.initial_velocity_max = 0.05
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient([Color("ffffff"), Color("fff6c8"), Color("fff1b0")])
	p.emitting = true
	add_child(p)

# --- Themed collections --------------------------------------------------------------------------

## A one-shot puff of particles at `at` that cleans itself up.
func _burst_at(shape: String, additive: bool, at: Vector3, amount: int, lifetime: float, size: float, colors: Array,
		speed: Vector2, gravity := Vector3.ZERO, dir := Vector3.UP, spread := 180.0) -> CPUParticles3D:
	var p := FxTextures.particles(shape, additive, _scaled(amount), lifetime, size)
	p.one_shot = true
	p.explosiveness = 0.85
	p.local_coords = true
	p.position = at
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = gravity
	FxTextures.random_angle(p, shape)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.4), Vector2(0.2, 1.0), Vector2(1.0, 0.85)])
	p.color_ramp = FxTextures.gradient(colors)
	p.emitting = true
	add_child(p)
	create_tween().tween_callback(p.queue_free).set_delay(lifetime + 0.3)
	return p


## Things drifting up from the tiles: notes, bubbles, stars, gears.
func _rising(shape: String, amount: int, size: float, colors: Array, speed: float, spin := 0.0) -> CPUParticles3D:
	var lifetime := 3.8
	var p := FxTextures.particles(shape, false, _scaled(amount), lifetime, size)
	p.local_coords = true
	p.preprocess = lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = Vector3(0.0, 0.5, 2.0)
	p.emission_box_extents = Vector3(HALF_X, 0.3, 2.0)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = speed * 0.7
	p.initial_velocity_max = speed * 1.3
	p.gravity = Vector3(0.1, 0.0, 0.0)
	if spin > 0.0:
		FxTextures.random_angle(p, shape)
		p.angular_velocity_min = -spin
		p.angular_velocity_max = spin
	else:
		p.angle_min = -12.0
		p.angle_max = 12.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.0), Vector2(0.15, 1.0), Vector2(0.85, 1.0), Vector2(1.0, 0.0)])
	p.color_initial_ramp = FxTextures.gradient(colors, false)
	p.emitting = true
	add_child(p)
	return p


## Stars twinkling in place inside a box (sky shows).
func _twinkle(amount: int, size: float, colors: Array, center: Vector3, extents: Vector3) -> void:
	var p := FxTextures.particles("sparkle", true, _scaled(amount), 1.6, size)
	p.local_coords = true
	p.preprocess = 1.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = center
	p.emission_box_extents = extents
	p.gravity = Vector3.ZERO
	p.initial_velocity_max = 0.03
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient(colors)
	p.emitting = true
	add_child(p)


## A soft additive light cone from the pivot's origin along its -Y (searchlights, stage lights,
## sun rays). Turn the returned pivot to aim it.
func _beam(at: Vector3, rot: Vector3, length: float, width: Vector2, color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	pivot.rotation = rot
	var cone := CylinderMesh.new()
	cone.top_radius = width.x
	cone.bottom_radius = width.y
	cone.height = length
	cone.radial_segments = 18
	cone.cap_top = false
	cone.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.material_override = m
	beam.position = Vector3(0.0, -length * 0.5, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(beam)
	return pivot


## Swings a beam pivot around its resting aim.
func _tick_sweep(actor: Dictionary, t: float, _delta: float) -> void:
	var base: Vector3 = actor["base"]
	var swing: Vector2 = actor["swing"]
	var ph: float = actor["phase"]
	var speed: float = actor["speed"]
	(actor["node"] as Node3D).rotation = base + Vector3(sin(t * speed * 0.7 + ph) * swing.y, 0.0, sin(t * speed + ph) * swing.x)


## Fades a beam's glow in and out.
func _tick_ray(actor: Dictionary, t: float, _delta: float) -> void:
	var m: StandardMaterial3D = actor["mat"]
	m.albedo_color.a = float(actor["alpha"]) * (0.55 + 0.45 * sin(t * 0.6 + float(actor["phase"])))


## Something hovering in a slow loop over the half, facing where it goes (drones, helicopters).
## A "rotor" child spins.
func _tick_hover(actor: Dictionary, t: float, delta: float) -> void:
	var node: Node3D = actor["node"]
	var c: Vector3 = actor["center"]
	var r: Vector2 = actor["radius"]
	var a := t * float(actor["speed"]) + float(actor["phase"])
	var pos := c + Vector3(cos(a) * r.x, sin(a * 1.7) * 0.15, sin(a) * r.y)
	var ahead := c + Vector3(cos(a + 0.05) * r.x, pos.y - c.y, sin(a + 0.05) * r.y)
	node.position = pos
	if not ahead.is_equal_approx(pos):
		node.look_at(to_global(ahead), Vector3.UP)
	if actor.has("rotor"):
		(actor["rotor"] as Node3D).rotate_y(delta * 26.0)


## A spot on the frame rim around the owner's half.
func _rim_spot() -> Vector3:
	var along := randf() * _rim_length()
	for i in RIM_PATH.size() - 1:
		var a: Vector2 = RIM_PATH[i]
		var b: Vector2 = RIM_PATH[i + 1]
		var seg := (b - a).length()
		if along <= seg:
			var at := a + (b - a) * (along / seg)
			return Vector3(at.x, RIM_Y, at.y)
		along -= seg
	return Vector3(RIM_X, RIM_Y, RIM_Z)


# Great Wave: spray bursting up from the sea beside the board.
func _spray_burst() -> void:
	var side := -1.0 if randf() < 0.5 else 1.0
	var at := Vector3(side * randf_range(HALF_X + 0.9, HALF_X + 2.0), -0.2, randf_range(-0.5, 4.2))
	_burst_at("dot", false, at, 34, 1.4, 0.18, [Color("ffffff"), Color("dff3ff"), Color("8fc6ff")],
		Vector2(2.4, 3.6), Vector3(-side * 0.6, -4.5, 0.0), Vector3(-side * 0.35, 1.0, 0.0), 22.0)
	_burst_at("puff", false, at + Vector3(0.0, 0.3, 0.0), 6, 1.6, 0.9, [Color("ffffff", 0.7), Color("e8f4ff", 0.45), Color("c8e0ff", 0.0)],
		Vector2(0.3, 0.8), Vector3.ZERO, Vector3.UP, 50.0)


# Treasure Seas: distant cannon fire, a ball arcing overhead and a splash.
func _cannon_shot() -> void:
	var side := -1.0 if randf() < 0.5 else 1.0
	var from := Vector3(side * randf_range(HALF_X + 3.5, HALF_X + 6.0), 0.4, randf_range(-3.0, 1.5))
	var to := Vector3(-side * randf_range(HALF_X + 3.0, HALF_X + 6.0), -0.3, randf_range(-5.0, -1.0))
	_burst_at("dot", true, from, 14, 0.35, 0.3, [Color("fff6c8"), Color("ffb020"), Color("ff6a1a")], Vector2(1.0, 2.2), Vector3.ZERO, Vector3(-side, 0.4, 0.0), 35.0)
	_burst_at("puff", false, from, 10, 2.2, 1.0, [Color("f2ece2", 0.85), Color("c9c2b0", 0.55), Color("a8a090", 0.0)], Vector2(0.3, 0.9), Vector3(0.0, 0.25, 0.0))
	var ball := PropKit.model("cannonball", [PropKit.pt("2a2d40", ShapeKit.sphere(0.14, -1.0, 12), Vector3.ZERO)])
	ball.scale = Vector3.ONE * 1.4
	ball.position = from
	add_child(ball)
	var fly := func(k: float) -> void:
		ball.position = from.lerp(to, k) + Vector3(0.0, sin(k * PI) * 5.0, 0.0)
	var t := create_tween()
	t.tween_method(fly, 0.0, 1.0, 1.7)
	t.tween_callback(func() -> void:
		_burst_at("dot", false, to, 20, 1.0, 0.13, [Color("ffffff"), Color("dff3ff"), Color("8fc6ff")], Vector2(1.6, 2.6), Vector3(0.0, -5.0, 0.0), Vector3.UP, 25.0))
	t.tween_callback(ball.queue_free)


# Ninja Clan: smoke bombs popping on the rim; now and then a throwing star whizzes past.
func _smoke_pop(colors: Array = [Color("8a7aa8", 0.85), Color("5a4a78", 0.6), Color("3a2d55", 0.0)]) -> void:
	var at := _rim_spot() + Vector3(0.0, 0.25, 0.0)
	_burst_at("puff", false, at, 9, 1.5, 0.8, colors, Vector2(0.3, 0.9), Vector3(0.0, 0.3, 0.0))


# Street Graffiti: a cloud of spray paint.
func _paint_puff() -> void:
	var c: Color = [Color("ff3bd6"), Color("4dffb0"), Color("ffd23f"), Color("3ad6ff")].pick_random()
	_smoke_pop([Color(c, 0.8), Color(c, 0.5), Color(c, 0.0)])


func _shuriken_throw() -> void:
	var star := PropKit.model("shuriken", [
		PropKit.pt("c9d2de", ShapeKit.prism(InsigniaFactory.star_polygon(4, 0.2, 0.06), 0.02, 0.005), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, 0.0), 0.012),
		PropKit.pt("2a2350", ShapeKit.cylinder(0.04, 0.04, 0.03, 12), Vector3.ZERO, Vector3.ZERO, 0.0),
	])
	star.scale = Vector3.ONE * 1.5
	var dir := 1.0 if randf() < 0.5 else -1.0
	var y := randf_range(1.4, 2.2)
	var z := randf_range(0.6, 3.4)
	star.position = Vector3(-8.0 * dir, y, z)
	add_child(star)
	var t := create_tween()
	t.tween_property(star, "position", Vector3(8.0 * dir, y - 0.4, z + randf_range(-0.6, 0.6)), 0.9)
	t.parallel().tween_property(star, "rotation:y", 30.0 * dir, 0.9)
	t.tween_callback(star.queue_free)


# Neon drones, helicopters and starfighters.
func _drone(i: int) -> void:
	var glow: String = ["2ef6ff", "ff2bd6", "b84dff"][i % 3]
	var parts := [
		PropKit.pt("1b2447", ShapeKit.box(Vector3(0.26, 0.26, 0.08), 0.06, 0.015), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt(glow + "|g2.0", ShapeKit.sphere(0.045, -1.0, 10), Vector3(0.0, -0.04, -0.12), Vector3.ZERO, 0.0),
	]
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var arm := Vector3(cos(a), 0.0, sin(a)) * 0.22
		parts.append(PropKit.pt("2a2d40", ShapeKit.cylinder(0.014, 0.014, 0.22, 6), arm * 0.5, Vector3(0.0, -a, PI / 2.0), 0.0))
		parts.append(PropKit.pt(glow + "|a0.5", ShapeKit.cylinder(0.1, 0.1, 0.012, 16), arm + Vector3(0.0, 0.035, 0.0), Vector3.ZERO, 0.0))
		parts.append(PropKit.pt(glow + "|g1.6", ShapeKit.sphere(0.022, -1.0, 8), arm + Vector3(0.0, -0.02, 0.0), Vector3.ZERO, 0.0))
	var drone := PropKit.model("drone_" + glow, parts)
	drone.scale = Vector3.ONE * 1.5
	drone.add_child(_beam(Vector3(0.0, -0.05, 0.0), Vector3.ZERO, 1.7, Vector2(0.03, 0.42), Color(Color(glow), 0.1)))
	_actor(drone, _tick_hover, {"center": Vector3(-2.6 + i * 2.6, 2.5 + i * 0.25, 2.0), "radius": Vector2(1.6, 1.2),
		"speed": 0.45 + i * 0.08, "phase": i * 2.1})


func _chopper(i: int) -> void:
	var paint: String = ["e8eef8", "ffb020"][i % 2]
	var body := [
		PropKit.pt(paint, ShapeKit.sphere(0.2, 0.32, 16), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("9cf6ff|a0.8", ShapeKit.sphere(0.14, 0.2, 14), Vector3(0.0, 0.03, -0.12)),
		PropKit.pt(paint, ShapeKit.cylinder(0.03, 0.06, 0.5, 8), Vector3(0.0, 0.04, 0.38), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("e8341c", ShapeKit.box(Vector3(0.02, 0.14, 0.1), 0.01, 0.004), Vector3(0.0, 0.1, 0.6), Vector3(0.0, PI / 2.0, 0.0)),
		PropKit.pt("2a2d40", ShapeKit.cylinder(0.012, 0.012, 0.44, 6), Vector3(0.12, -0.2, 0.0), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("2a2d40", ShapeKit.cylinder(0.012, 0.012, 0.44, 6), Vector3(-0.12, -0.2, 0.0), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("2a2d40", ShapeKit.cylinder(0.02, 0.02, 0.1, 6), Vector3(0.0, 0.18, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("ff3d4a|g2.0", ShapeKit.sphere(0.02, -1.0, 6), Vector3(0.0, -0.17, 0.0), Vector3.ZERO, 0.0),
	]
	var chopper := PropKit.model("chopper_" + paint, body)
	var rotor := PropKit.model("chopper_rotor", [
		PropKit.pt("2a2d40", ShapeKit.box(Vector3(0.9, 0.035, 0.012), 0.01, 0.004), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("2a2d40", ShapeKit.box(Vector3(0.9, 0.035, 0.012), 0.01, 0.004), Vector3.ZERO, Vector3(PI / 2.0, PI / 2.0, 0.0), 0.0),
	])
	rotor.position = Vector3(0.0, 0.23, 0.0)
	chopper.add_child(rotor)
	chopper.add_child(_beam(Vector3(0.0, -0.18, -0.1), Vector3(0.3, 0.0, 0.0), 2.4, Vector2(0.04, 0.55), Color(1.0, 0.96, 0.8, 0.11)))
	chopper.scale = Vector3.ONE * 1.6
	_actor(chopper, _tick_hover, {"rotor": rotor, "center": Vector3(0.0, 3.0 + i * 0.4, 1.8), "radius": Vector2(3.4, 1.6),
		"speed": 0.32, "phase": i * PI})


func _starfighter(i: int) -> void:
	var paint: String = ["e8eef8", "c9d2de", "ffb020"][i % 3]
	var wing := PackedVector2Array([Vector2(0.0, 0.32), Vector2(-0.28, -0.2), Vector2(0.0, -0.1), Vector2(0.28, -0.2)])
	var fighter := PropKit.model("starfighter_" + paint, [
		PropKit.pt(paint, ShapeKit.prism(wing, 0.03, 0.008), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, 0.0), 0.014),
		PropKit.pt("2a2d40", ShapeKit.capsule(0.05, 0.36), Vector3(0.0, 0.03, -0.02), Vector3(PI / 2.0, 0.0, 0.0), 0.012),
		PropKit.pt("9cf6ff|a0.85", ShapeKit.sphere(0.04, 0.05, 10), Vector3(0.0, 0.07, -0.08), Vector3.ZERO, 0.0),
		PropKit.pt("3ad6ff|g2.5", ShapeKit.cylinder(0.035, 0.035, 0.02, 10), Vector3(0.0, 0.03, 0.17), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
	])
	fighter.scale = Vector3.ONE * 1.8
	var trail := FxTextures.particles("dot", true, _scaled(24), 0.5, 0.14)
	trail.local_coords = false
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_max = 0.05
	trail.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	trail.color_ramp = FxTextures.gradient([Color("ffffff"), Color("3ad6ff"), Color("2a5aff")])
	trail.position = Vector3(0.0, 0.03, 0.19)
	trail.emitting = true
	fighter.add_child(trail)
	_actor(fighter, _tick_plane, {"center": Vector3(0.0, 3.4, 1.8), "phase": -i * 0.45, "radius": Vector2(4.2, 1.8), "speed": 0.55})


# Arcade: blocky clouds.
static func _cube(size: Vector3) -> Callable:
	return func(grow: float) -> Mesh:
		var m := BoxMesh.new()
		m.size = size + Vector3.ONE * grow * 2.0
		return m


# Wild West: tumbleweeds bouncing past beside the board.
func _tumbleweed(i: int) -> void:
	var parts := [PropKit.pt("8a6a3a", ShapeKit.sphere(0.13, -1.0, 10), Vector3.ZERO, Vector3.ZERO, 0.0)]
	for k in 5:
		parts.append(PropKit.pt("c8a066", ShapeKit.torus(0.2, 0.23, 16, 4), Vector3.ZERO, Vector3(k * 0.7, k * 1.25, k * 0.45), 0.012))
	var weed := PropKit.model("tumbleweed", parts)
	weed.scale = Vector3.ONE * 1.6
	_actor(weed, _tick_tumbleweed, {"lane": i % 3, "speed": randf_range(1.3, 1.9), "offset": i * 6.0})


func _tick_tumbleweed(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var span := 24.0
	var u := fposmod(t * float(actor["speed"]) + float(actor["offset"]), span) - span / 2.0
	var hop := absf(sin(t * 3.4 + float(actor["offset"]))) * 0.45
	var y := Board3D.GROUND_Y + 0.37 + hop
	match int(actor["lane"]):
		0:
			node.position = Vector3(u, y, -6.4)
			node.rotation = Vector3(0.0, 0.0, -u / 0.37)
		1:
			node.position = Vector3(-HALF_X - 1.6, y, -u)
			node.rotation = Vector3(-u / 0.37, 0.0, 0.0)
		_:
			node.position = Vector3(HALF_X + 1.6, y, u)
			node.rotation = Vector3(u / 0.37, 0.0, 0.0)


# Steampunk: brass vents puffing steam on the rim corners.
func _steam_vents() -> void:
	var vent := [
		PropKit.pt("c8743a", ShapeKit.cylinder(0.07, 0.09, 0.22, 12), Vector3(0.0, 0.11, 0.0)),
		PropKit.pt("e8b850", ShapeKit.torus(0.06, 0.1, 14, 4), Vector3(0.0, 0.22, 0.0), Vector3.ZERO, 0.012),
		PropKit.pt("e8b850", ShapeKit.cylinder(0.025, 0.025, 0.1, 8), Vector3(0.1, 0.12, 0.0), Vector3(0.0, 0.0, PI / 2.0), 0.01),
		PropKit.pt("c8342d", ShapeKit.cylinder(0.035, 0.035, 0.02, 10), Vector3(0.15, 0.12, 0.0), Vector3(0.0, 0.0, PI / 2.0), 0.0),
	]
	for spot: Vector2 in [Vector2(-RIM_X, RIM_Z), Vector2(RIM_X, RIM_Z), Vector2(-RIM_X, 2.1), Vector2(RIM_X, 2.1)]:
		var pipe := PropKit.model("steam_vent", vent)
		pipe.position = Vector3(spot.x, RIM_Y, spot.y)
		pipe.scale = Vector3.ONE * 1.5
		add_child(pipe)
		var steam := FxTextures.particles("puff", false, _scaled(10), 1.8, 0.6)
		steam.local_coords = true
		steam.preprocess = 1.8
		steam.position = pipe.position + Vector3(0.0, 0.38, 0.0)
		steam.direction = Vector3.UP
		steam.spread = 12.0
		steam.initial_velocity_min = 0.7
		steam.initial_velocity_max = 1.1
		steam.gravity = Vector3(0.25, 0.2, 0.0)
		steam.angle_min = -180.0
		steam.angle_max = 180.0
		steam.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.3), Vector2(0.4, 1.0), Vector2(1.0, 1.6)])
		steam.color_ramp = FxTextures.gradient([Color("ffffff", 0.75), Color("f2ece2", 0.45), Color("e8e0d4", 0.0)])
		steam.emitting = true
		add_child(steam)


# Fantasy Kingdom: a dragon crosses the sky and breathes a puff of fire on the way.
func _dragon() -> void:
	var scales := "2f8a5a"
	var body := [
		PropKit.pt(scales, ShapeKit.capsule(0.11, 0.5, 12), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ffcf6a", ShapeKit.capsule(0.07, 0.36, 10), Vector3(0.0, -0.05, -0.02), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt(scales, ShapeKit.capsule(0.06, 0.26, 10), Vector3(0.0, 0.1, -0.3), Vector3(-(PI / 2.0 - 0.6), 0.0, 0.0)),
		PropKit.pt(scales, ShapeKit.sphere(0.09, 0.14, 12), Vector3(0.0, 0.18, -0.44)),
		PropKit.pt(scales, ShapeKit.capsule(0.045, 0.14, 8), Vector3(0.0, 0.16, -0.52), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("fff4dc", ShapeKit.cone(0.02, 0.09, 6), Vector3(0.04, 0.26, -0.41), Vector3(0.5, 0.0, -0.3), 0.0),
		PropKit.pt("fff4dc", ShapeKit.cone(0.02, 0.09, 6), Vector3(-0.04, 0.26, -0.41), Vector3(0.5, 0.0, 0.3), 0.0),
		PropKit.pt("ffd23f|g1.5", ShapeKit.sphere(0.016, -1.0, 6), Vector3(0.05, 0.2, -0.5), Vector3.ZERO, 0.0),
		PropKit.pt("ffd23f|g1.5", ShapeKit.sphere(0.016, -1.0, 6), Vector3(-0.05, 0.2, -0.5), Vector3.ZERO, 0.0),
		PropKit.pt(scales, ShapeKit.cone(0.08, 0.5, 10), Vector3(0.0, -0.02, 0.48), Vector3(PI / 2.0 - 0.15, 0.0, 0.0)),
		PropKit.pt("c8342d", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, -0.08), Vector2(-0.06, -0.08)]), 0.01, 0.002), Vector3(0.0, 0.02, 0.73), Vector3(-PI / 2.0, 0.0, 0.0), 0.0),
	]
	var wing_poly := PackedVector2Array([Vector2(0.0, 0.12), Vector2(-0.3, 0.16), Vector2(-0.62, 0.06), Vector2(-0.5, -0.06),
		Vector2(-0.36, 0.0), Vector2(-0.24, -0.1), Vector2(-0.12, -0.02), Vector2(0.0, -0.12)])
	var wing := [PropKit.pt("c8342d", ShapeKit.prism(wing_poly, 0.016, 0.004), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, 0.0), 0.014)]
	var parts := _winged("dragon", body, wing, 0.08)
	var root: Node3D = parts["root"]
	root.scale = Vector3.ONE * 2.4
	root.visible = false
	_actor(root, _tick_dragon, {"left": parts["left"], "right": parts["right"], "phase": 0.0, "cycle": 11.0, "fired": -1})


func _tick_dragon(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var cycle: float = float(actor["cycle"]) * (1.5 if reduced else 1.0)
	var lap := floori((t + 2.0) / cycle)
	var k := fposmod(t + 2.0, cycle) / 6.5
	node.visible = k <= 1.0
	if not node.visible:
		return
	var dir := 1.0 if lap % 2 == 0 else -1.0
	var from := Vector3(-10.0 * dir, 3.4, 0.2)
	var to := Vector3(10.0 * dir, 3.9, 2.8)
	var pos := from.lerp(to, k) + Vector3(0.0, sin(k * PI) * 0.7 + sin(t * 2.2) * 0.12, 0.0)
	node.position = pos
	node.look_at(to_global(pos + (to - from).normalized()), Vector3.UP)
	_flap(actor, t, 5.5, 0.55)
	if k > 0.45 and int(actor["fired"]) != lap:
		actor["fired"] = lap
		var mouth := pos + (to - from).normalized() * 1.4 + Vector3(0.0, 0.3, 0.0)
		_burst_at("flame", true, mouth, 22, 0.8, 0.5, [Color("fff6c8"), Color("ffb020"), Color("ff4a1a"), Color("8a1010")],
			Vector2(2.5, 4.0), Vector3(0.0, 0.6, 0.0), (to - from).normalized() + Vector3(0.0, -0.25, 0.0), 14.0)


# Comic Hero: sound effects pop up around the edges of the half.
const COMIC_WORDS := ["POW!", "ZAP!", "BAM!", "WHAM!", "BOOM!", "KAPOW!", "THWACK!", "ZOK!"]
const COMIC_COLORS := ["fff36b", "ff5a3a", "3d8bff", "4dffb0", "ff4fa8"]


func _comic_pop() -> void:
	var side := -1.0 if randf() < 0.5 else 1.0
	var at := Vector3(side * randf_range(HALF_X - 0.5, HALF_X + 1.6), randf_range(1.8, 2.9), randf_range(0.3, 3.6))
	if randf() < 0.3:
		at = Vector3(randf_range(-HALF_X + 1.0, HALF_X - 1.0), randf_range(3.0, 3.6), randf_range(-0.6, 0.6))
	var pop := Node3D.new()
	pop.position = at
	add_child(pop)
	var burst := MeshInstance3D.new()
	burst.mesh = FxTextures.quad(1.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = FxTextures.texture("star")
	m.albedo_color = Color(COMIC_COLORS[randi() % COMIC_COLORS.size()])
	m.render_priority = 2
	burst.material_override = m
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pop.add_child(burst)
	var label := Label3D.new()
	label.text = COMIC_WORDS[randi() % COMIC_WORDS.size()]
	label.font = load(KillFX.WORD_FONT)
	label.font_size = 80
	label.pixel_size = 0.004
	label.modulate = Color("ffffff")
	label.outline_modulate = Color("1d1736")
	label.outline_size = 22
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 4
	pop.add_child(label)
	pop.scale = Vector3.ONE * 0.2
	var t := create_tween()
	t.tween_property(pop, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.7)
	t.tween_property(m, "albedo_color:a", 0.0, 0.3)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.3)
	t.tween_callback(pop.queue_free)


# Concert Stage: a confetti cannon fires from one side.
func _confetti_cannon() -> void:
	var side := -1.0 if randf() < 0.5 else 1.0
	var at := Vector3(side * (HALF_X + 0.8), 0.4, randf_range(0.5, 3.5))
	var p := _burst_at("square", false, at, 40, 2.2, 0.1, [Color.WHITE, Color.WHITE, Color.WHITE], Vector2(3.0, 5.0),
		Vector3(0.0, -2.0, 0.0), Vector3(-side * 0.6, 1.0, 0.0), 25.0)
	p.color_initial_ramp = FxTextures.rainbow()
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0


# --- Content wave 3 -------------------------------------------------------------------------------

## A few sprites only these scenes use, drawn as SVG once (64-unit view box) on the shared particle
## shader. They are drawn in colour, so their particles stay white.
const SPRITE_SVG := {
	"seed": "<path d='M32 60 L32 30' stroke='#9a90b0' stroke-width='5' stroke-linecap='round'/>" + \
		"<path d='M32 30 L10 14 M32 30 L16 8 M32 30 L24 4 M32 30 L32 2 M32 30 L40 4 M32 30 L48 8 M32 30 L54 14 M32 30 L6 22 M32 30 L58 22' stroke='#9a90b0' stroke-width='4.5' stroke-linecap='round'/>" + \
		"<path d='M32 60 L32 30' stroke='#e8e2d8' stroke-width='2.5' stroke-linecap='round'/>" + \
		"<path d='M32 30 L10 14 M32 30 L16 8 M32 30 L24 4 M32 30 L32 2 M32 30 L40 4 M32 30 L48 8 M32 30 L54 14 M32 30 L6 22 M32 30 L58 22' stroke='#ffffff' stroke-width='2.2' stroke-linecap='round'/>" + \
		"<circle cx='32' cy='30' r='3.5' fill='#ffffff' stroke='#9a90b0' stroke-width='1.5'/><ellipse cx='32' cy='60' rx='3' ry='4' fill='#b8a07a'/>",
	"sky_lantern": "<path d='M14 10 L50 10 L44 52 L20 52 Z' fill='#ffcf6a' stroke='#8a4a1e' stroke-width='3' stroke-linejoin='round'/>" + \
		"<path d='M18 14 L46 14 L42 48 L22 48 Z' fill='#ffe9a8'/><ellipse cx='32' cy='42' rx='7' ry='9' fill='#ff8a1f'/><ellipse cx='32' cy='45' rx='3.5' ry='4.5' fill='#fff6c8'/>" + \
		"<path d='M20 52 L26 60 L38 60 L44 52' fill='none' stroke='#8a4a1e' stroke-width='2.5'/>",
	"candy": "<path d='M16 32 L3 21 L6 32 L3 43 Z M48 32 L61 21 L58 32 L61 43 Z' fill='#ffffff' stroke='#1d1736' stroke-width='3' stroke-linejoin='round'/>" + \
		"<circle cx='32' cy='32' r='17' fill='#ffffff' stroke='#1d1736' stroke-width='3.5'/>" + \
		"<path d='M21 23 Q32 31 43 23 M18 34 Q32 42 46 34' fill='none' stroke='#cfc8e0' stroke-width='4'/><circle cx='25' cy='25' r='4' fill='#ffffff'/>",
}
static var _sprite_textures: Dictionary = {}
static var _sprite_materials: Dictionary = {}


static func _sprite_material(name: String, additive := false) -> StandardMaterial3D:
	var key := "%s/%s" % [name, additive]
	if not _sprite_materials.has(key):
		if not _sprite_textures.has(name):
			var image := Image.new()
			var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\" viewBox=\"0 0 64 64\">%s</svg>" % SPRITE_SVG[name]
			if image.load_svg_from_string(svg, 2.0) != OK:
				push_error("AmbienceFX: could not draw '%s'" % name)
				image = Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
			image.convert(Image.FORMAT_RGBA8)
			image.fix_alpha_edges()
			image.generate_mipmaps()
			_sprite_textures[name] = ImageTexture.create_from_image(image)
		# Same flags as every particle material, so no new shader.
		var m := FxTextures.particle_material("dot", additive).duplicate() as StandardMaterial3D
		m.albedo_texture = _sprite_textures[name]
		_sprite_materials[key] = m
	return _sprite_materials[key]


## A comic word popping up over the scenery (a honk, a cackle...).
func _pop_word(text: String, color: Color, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = load(KillFX.WORD_FONT)
	label.font_size = 72
	label.pixel_size = 0.004
	label.modulate = color
	label.outline_modulate = Color("1d1736")
	label.outline_size = 20
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 4
	label.position = at
	label.scale = Vector3.ONE * 0.2
	add_child(label)
	var t := create_tween()
	t.tween_property(label, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(label, "position:y", at.y + 0.25, 0.8)
	t.tween_property(label, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.3)
	t.tween_callback(label.queue_free)


## Like _actor, for a node already placed under another one.
func _actor_in(node: Node3D, tick: Callable, extra := {}) -> Dictionary:
	var actor := {"node": node, "tick": tick}
	actor.merge(extra)
	_actors.append(actor)
	return actor


## Turns a flier to face along `dir` without ever looking straight up or down.
static func _face_along(node: Node3D, dir: Vector3, max_pitch := 0.7) -> void:
	var flat := Vector2(dir.x, dir.z)
	if flat.length() < 0.0001:
		return
	node.rotation = Vector3(clampf(atan2(dir.y, flat.length()), -max_pitch, max_pitch), atan2(-dir.x, -dir.z), node.rotation.z)


# Buhay Pinoy: jeepneys doing laps of your rim, rocking on their springs and honking at you.
func _jeepney_traffic() -> void:
	for i in (1 if reduced else 2):
		var holder := Node3D.new()
		var jeep := EntranceStyles._jeepney()
		jeep.scale = Vector3.ONE * (0.56 / PEOPLE_SCALE)
		jeep.rotation.y = PI * 0.5  # It drives toward +x; walkers face -z.
		holder.add_child(jeep)
		var exhaust := FxTextures.particles("puff", false, _scaled(12), 0.8, 0.3)
		exhaust.local_coords = false
		exhaust.position = Vector3(-1.08, 0.24, 0.2)
		exhaust.direction = Vector3(-1.0, 0.4, 0.0)
		exhaust.spread = 25.0
		exhaust.initial_velocity_max = 0.4
		exhaust.gravity = Vector3(0.0, 0.4, 0.0)
		exhaust.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.5), Vector2(1.0, 1.4)])
		exhaust.color_ramp = FxTextures.gradient([Color("eeeae2", 0.8), Color("bdb5ac", 0.4)])
		exhaust.emitting = true
		jeep.add_child(exhaust)
		_actor(holder, _tick_jeepney, {"exhaust": exhaust, "offset": i * 10.5 - 3.1, "speed": 0.8, "lap": -1})


func _tick_jeepney(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var span := length + 2.0
	var run := t * float(actor["speed"]) + float(actor["offset"])
	var along := fposmod(run, span) - 1.0
	_place_on_rim(node, along, true, t * 10.0)
	(actor["exhaust"] as CPUParticles3D).emitting = node.visible
	var lap := floori(run / span)
	if node.visible and along > length * 0.5 and int(actor["lap"]) != lap:
		actor["lap"] = lap
		_pop_word("BEEP BEEP!", Color("ffd23f"), node.position + Vector3(0.0, 0.85, 0.0))


# Mitolohiya: santelmo, wandering fire spirits, weaving over your half.
func _santelmo() -> void:
	for i in (3 if reduced else 4):
		var orb := Node3D.new()
		# A glowing ball of fire with a shy little face, flames licking up and trailing behind.
		var core := PropKit.model("santelmo_core", [
			PropKit.pt("ffb020|g1.6", ShapeKit.sphere(0.11, -1.0, 14), Vector3.ZERO, Vector3.ZERO, 0.014),
			PropKit.pt("fff6c8|g2.0", ShapeKit.sphere(0.06, 0.05, 10), Vector3(-0.03, 0.04, 0.07), Vector3.ZERO, 0.0),
			PropKit.pt("7a2a10", ShapeKit.sphere(0.016), Vector3(-0.035, 0.0, 0.1), Vector3.ZERO, 0.0),
			PropKit.pt("7a2a10", ShapeKit.sphere(0.016), Vector3(0.035, 0.0, 0.1), Vector3.ZERO, 0.0),
		])
		orb.add_child(core)
		var halo := FxTextures.particles("dot", true, 4, 0.5, 0.6)
		halo.local_coords = true
		halo.gravity = Vector3.ZERO
		halo.initial_velocity_max = 0.0
		halo.color_ramp = FxTextures.gradient([Color(1.0, 0.65, 0.25, 0.55), Color(1.0, 0.45, 0.15, 0.3)])
		halo.emitting = true
		orb.add_child(halo)
		var trail := FxTextures.particles("flame", false, _scaled(22), 0.7, 0.32)
		trail.local_coords = false
		trail.spread = 180.0
		trail.initial_velocity_max = 0.12
		trail.gravity = Vector3(0.0, 0.6, 0.0)
		trail.scale_amount_curve = FxTextures.curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
		trail.color_ramp = FxTextures.gradient([Color("fff1a0"), Color("ffa21f"), Color("ff4a1a")])
		trail.emitting = true
		orb.add_child(trail)
		orb.scale = Vector3.ONE * 1.4
		_actor(orb, _tick_santelmo, {"core": core, "phase": i * 1.7,
			"center": Vector3(-2.6 + i * 1.75, 1.35 + 0.3 * (i % 2), 1.5 + (i % 2) * 1.3)})
	_twinkle(16, 0.12, [Color("fff6c8"), Color("ffd27a"), Color("ff9a3a")], Vector3(0.0, 1.4, 2.2), Vector3(HALF_X, 0.6, 1.8))


func _tick_santelmo(actor: Dictionary, t: float, _delta: float) -> void:
	var ph: float = actor["phase"]
	var c: Vector3 = actor["center"]
	(actor["node"] as Node3D).position = c + Vector3(sin(t * 0.55 + ph) * 1.5, sin(t * 1.3 + ph * 2.0) * 0.3, sin(t * 0.9 + ph) * 0.9)
	(actor["core"] as Node3D).scale = Vector3.ONE * (1.0 + 0.2 * sin(t * 13.0 + ph * 3.0))


# Great Wave: koi swimming through the air over your half.
const KOI_LOOKS := [["ffffff", "ff5a1f"], ["ffcf3f", "ff8a1f"], ["ffffff", "1d1736"], ["ff7a2a", "ffffff"]]


func _sky_koi() -> void:
	for i in (3 if reduced else 5):
		var look: Array = KOI_LOOKS[i % KOI_LOOKS.size()]
		var body: String = look[0]
		var patch: String = look[1]
		var koi := PropKit.model("sky_koi_%d" % (i % KOI_LOOKS.size()), [
			PropKit.pt(body, ShapeKit.capsule(0.075, 0.36, 14), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5)),
			PropKit.pt(patch, ShapeKit.sphere(0.05, 0.03, 10), Vector3(0.06, 0.06, 0.0), Vector3(0.0, 0.0, -0.3), 0.0),
			PropKit.pt(patch, ShapeKit.sphere(0.04, 0.025, 10), Vector3(-0.07, 0.055, 0.015), Vector3(0.0, 0.0, 0.2), 0.0),
			PropKit.pt(patch if i % 2 == 0 else body, ShapeKit.sphere(0.035, 0.02, 10), Vector3(0.14, 0.04, 0.0), Vector3(0.0, 0.0, -0.6), 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.013), Vector3(0.15, 0.025, 0.045), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.013), Vector3(0.15, 0.025, -0.045), Vector3.ZERO, 0.0),
			PropKit.pt(body, ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.06, 0.1), Vector2(-0.09, 0.08), Vector2(-0.05, 0.0)]), 0.01, 0.0),
				Vector3(0.08, -0.02, 0.06), Vector3(-PI * 0.5, 0.0, 0.0), 0.008),
			PropKit.pt(body, ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.05, 0.0), Vector2(-0.09, -0.08), Vector2(-0.06, -0.1)]), 0.01, 0.0),
				Vector3(0.08, -0.02, -0.06), Vector3(-PI * 0.5, 0.0, 0.0), 0.008),
		])
		var tail := Node3D.new()
		tail.position = Vector3(-0.2, 0.0, 0.0)
		tail.add_child(PropKit.model("sky_koi_tail_" + body, [
			PropKit.pt(body, ShapeKit.prism(PackedVector2Array([Vector2(0.02, 0.0), Vector2(-0.16, 0.11), Vector2(-0.12, 0.0), Vector2(-0.16, -0.11)]), 0.012, 0.0),
				Vector3.ZERO, Vector3(-PI * 0.5, 0.0, 0.0), 0.01),
		]))
		koi.add_child(tail)
		koi.scale = Vector3.ONE * 1.8
		var shadow := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(0.9, 0.4)
		shadow.mesh = plane
		shadow.material_override = FxTextures.decal_material("dot", Color(0.1, 0.15, 0.3, 0.16), false)
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shadow)
		_actor(koi, _tick_koi, {"tail": tail, "shadow": shadow, "phase": i * TAU / 5.0,
			"radius": Vector2(randf_range(2.2, 3.3), randf_range(0.8, 1.3)), "center": Vector3(randf_range(-0.5, 0.5), 1.3 + i * 0.16, 2.2),
			"speed": randf_range(0.28, 0.38) * (1.0 if i % 2 == 0 else -1.0)})
	_rising("bubble", 10, 0.18, [Color("ffffff"), Color("bfe8ff"), Color("8fc6ff")], 0.3)


func _tick_koi(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var c: Vector3 = actor["center"]
	var r: Vector2 = actor["radius"]
	var speed: float = actor["speed"]
	var a := t * speed + float(actor["phase"])
	var pos := c + Vector3(cos(a) * r.x, sin(a * 2.0) * 0.18, sin(a) * r.y)
	var dir := Vector3(-sin(a) * r.x, cos(a * 2.0) * 0.36, cos(a) * r.y) * signf(speed)
	node.position = pos
	# The model swims toward +x: face the travel, with a swimmer's sway.
	node.rotation = Vector3(0.0, atan2(-dir.z, dir.x) + sin(t * 6.0 + float(actor["phase"])) * 0.12, clampf(dir.y * 0.4, -0.3, 0.3))
	(actor["tail"] as Node3D).rotation.y = sin(t * 6.0 + float(actor["phase"]) - 1.0) * 0.5
	(actor["shadow"] as Node3D).position = Vector3(pos.x, 0.03, pos.z)
	(actor["shadow"] as Node3D).rotation.y = node.rotation.y


# Ocean: jellyfish drifting and pulsing over your half, see-through bells and glowing hearts.
const JELLY_LOOKS := [["ff8ec0", "ffd6ec"], ["b05cff", "e6ccff"], ["6fd0ff", "d6f4ff"], ["ffb04a", "ffe6b8"]]


func _jellyfish() -> void:
	for i in (3 if reduced else 4):
		var look: Array = JELLY_LOOKS[i % JELLY_LOOKS.size()]
		var bell: String = look[0]
		var light: String = look[1]
		var parts := [
			PropKit.pt(bell + "|a0.55", ShapeKit.lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.29, 0.1), Vector2(0.22, 0.22), Vector2(0.1, 0.29), Vector2(0.0, 0.3)]), 20), Vector3.ZERO, Vector3.ZERO, 0.0),
			PropKit.pt(light + "|g0.8", ShapeKit.sphere(0.11, 0.13, 12), Vector3(0.0, 0.11, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt(bell, ShapeKit.torus(0.27, 0.32, 24, 5), Vector3(0.0, 0.01, 0.0), Vector3.ZERO, 0.01),
			PropKit.pt("1d1736", ShapeKit.sphere(0.018), Vector3(0.07, 0.2, -0.22), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.018), Vector3(-0.07, 0.2, -0.22), Vector3.ZERO, 0.0),
		]
		for k in 6:
			var a := TAU * k / 6.0
			parts.append(PropKit.pt(light, ShapeKit.capsule(0.02, 0.46 + 0.1 * (k % 3), 6), Vector3(cos(a) * 0.17, -0.24, sin(a) * 0.17),
				Vector3(sin(a) * 0.12, 0.0, -cos(a) * 0.12), 0.006))
		var jelly := PropKit.model("jelly_" + bell, parts)
		_actor(jelly, _tick_jelly, {"phase": i * 1.9, "x": -3.0 + i * 2.0 + randf_range(-0.3, 0.3), "z": 1.2 + (i % 2) * 1.6})
	_rising("bubble", 14, 0.2, [Color("ffffff"), Color("bfe8ff"), Color("ff9ee6")], 0.35)


func _tick_jelly(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	var pulse := sin(t * 2.4 + ph)
	node.position = Vector3(float(actor["x"]) + sin(t * 0.3 + ph) * 0.6, 1.7 + sin(t * 0.45 + ph) * 0.45 + maxf(pulse, 0.0) * 0.1,
		float(actor["z"]) + cos(t * 0.25 + ph) * 0.4)
	node.scale = Vector3(1.0 + 0.1 * pulse, 1.0 - 0.12 * pulse, 1.0 + 0.1 * pulse) * 1.45
	node.rotation.z = sin(t * 0.5 + ph) * 0.15


# Greek Gods: star pictures drawing themselves in the sky, one after another.
const CONSTELLATIONS := [
	# A bow and arrow, the great square, a swan, a crown.
	[Vector2(-1.1, -0.3), Vector2(-0.4, 0.5), Vector2(0.3, 0.6), Vector2(0.9, 0.2), Vector2(1.1, -0.4), Vector2(0.3, 0.6)],
	[Vector2(-0.9, -0.5), Vector2(-0.9, 0.4), Vector2(0.6, 0.5), Vector2(0.7, -0.45), Vector2(-0.9, -0.5), Vector2(-1.4, -0.9)],
	[Vector2(0.0, -0.7), Vector2(0.0, 0.0), Vector2(-1.0, 0.25), Vector2(0.0, 0.0), Vector2(1.0, 0.25), Vector2(0.0, 0.0), Vector2(0.0, 0.7)],
	[Vector2(-1.0, 0.1), Vector2(-0.6, -0.3), Vector2(-0.15, -0.45), Vector2(0.3, -0.42), Vector2(0.75, -0.2), Vector2(1.0, 0.2)],
]
const CONSTELLATION_CYCLE := 6.5


func _constellations() -> void:
	_twinkle(30, 0.2, [Color("ffffff"), Color("fff6c8"), Color("c8e0ff")], Vector3(0.0, 3.4, 2.2), Vector3(HALF_X + 1.0, 0.8, 1.6))
	_fall("star", false, 14, 0.15, [Color("fff6c8"), Color("ffd24a"), Color("ffa21f")], 0.25, Vector3.ZERO, 60.0)
	var sky := Node3D.new()
	sky.rotation.x = -0.6  # Leaning back to face the camera above.
	_actor(sky, _tick_constellation, {"shown": -1, "lines": [], "stars": []})


func _tick_constellation(actor: Dictionary, t: float, _delta: float) -> void:
	var sky: Node3D = actor["node"]
	var index := floori(t / CONSTELLATION_CYCLE)
	var k := fposmod(t, CONSTELLATION_CYCLE)
	if int(actor["shown"]) != index:
		actor["shown"] = index
		for n: Node in sky.get_children():
			n.queue_free()
		var shape: Array = CONSTELLATIONS[posmod(index, CONSTELLATIONS.size())]
		sky.position = Vector3([-2.2, 1.8, -0.2, 2.4][posmod(index, 4)], 2.8 + 0.2 * (index % 2), 2.7 + 0.3 * (index % 3))
		var star_shape := InsigniaFactory.star_polygon(5, 0.12, 0.055)
		var stars: Array = []
		var lines: Array = []
		var seen := {}
		for i in shape.size():
			var p: Vector2 = shape[i]
			var at := Vector3(p.x, p.y, 0.0) * 1.1
			if not seen.has(p):
				seen[p] = true
				var star := PropKit.model("constellation_star", [PropKit.pt("fff3a8|g1.2", ShapeKit.prism(star_shape, 0.03, 0.0), Vector3.ZERO, Vector3.ZERO, 0.012)])
				star.position = at
				star.scale = Vector3.ONE * 0.01
				sky.add_child(star)
				stars.append(star)
			if i > 0:
				var from: Vector2 = shape[i - 1]
				lines.append(_star_line(sky, Vector3(from.x, from.y, 0.0) * 1.1, at))
		actor["stars"] = stars
		actor["lines"] = lines
	# Stars pop in one by one, the lines draw from star to star, then it all folds away.
	var fade := clampf((CONSTELLATION_CYCLE - 0.6 - k) / 0.8, 0.0, 1.0)
	var stars: Array = actor["stars"]
	for i in stars.size():
		var on := clampf((k - i * 0.14) / 0.2, 0.0, 1.0)
		var star: Node3D = stars[i]
		star.scale = Vector3.ONE * maxf(on * fade * (1.0 + 0.12 * sin(t * 6.0 + i * 1.3)), 0.01)
		star.rotation.z = sin(t * 1.5 + i) * 0.3
	var lines: Array = actor["lines"]
	for i in lines.size():
		var grow := minf(clampf((k - 1.0 - i * 0.3) / 0.3, 0.0, 1.0), fade)
		var line: Node3D = lines[i]
		line.scale = Vector3(1.0, maxf(grow, 0.001), 1.0)
		line.visible = grow > 0.0


## A glowing line from one star to the next (grows along its pivot's Y).
func _star_line(parent: Node3D, from: Vector3, to: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = from
	var dir := to - from
	var axis := dir.normalized()
	var side := axis.cross(Vector3.BACK)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	pivot.basis = Basis(side, axis, side.cross(axis).normalized())
	var bar := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.016
	cyl.bottom_radius = 0.016
	cyl.height = dir.length()
	cyl.radial_segments = 6
	cyl.rings = 1
	bar.mesh = cyl
	bar.material_override = PropKit.material("9cc8ff|g1.0")
	bar.position = Vector3(0.0, dir.length() * 0.5, 0.0)
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(bar)
	pivot.visible = false
	parent.add_child(pivot)
	return pivot


# Space Opera: a toy solar system turning over your half.
func _planets() -> void:
	var system := Node3D.new()
	system.position = Vector3(0.0, 2.7, 2.4)
	system.rotation = Vector3(0.35, 0.0, 0.08)
	system.scale = Vector3.ONE * 1.3
	add_child(system)
	system.add_child(PropKit.model("toy_sun", [
		PropKit.pt("ffd23f|g1.4", ShapeKit.sphere(0.26, -1.0, 18), Vector3.ZERO, Vector3.ZERO, 0.016),
		PropKit.pt("ff9f1c|g1.0", ShapeKit.torus(0.27, 0.34, 24, 5), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), 0.0),
	]))
	var orbit := [0.85, 1.3, 1.8]
	for r: float in orbit:
		system.add_child(PropKit.model("orbit_%d" % int(r * 100.0), [PropKit.pt("ffffff|a0.3", ShapeKit.torus(r - 0.008, r + 0.008, 48, 3), Vector3.ZERO, Vector3.ZERO, 0.0)]))
	var worlds := [
		PropKit.model("planet_blue", [
			PropKit.pt("3d8bff", ShapeKit.sphere(0.13, -1.0, 16), Vector3.ZERO, Vector3.ZERO, 0.012),
			PropKit.pt("4dd16a", ShapeKit.sphere(0.07, 0.06, 8), Vector3(0.07, 0.07, 0.06), Vector3(0.6, 0.0, -0.6), 0.0),
			PropKit.pt("4dd16a", ShapeKit.sphere(0.06, 0.05, 8), Vector3(-0.08, -0.03, 0.08), Vector3(-0.4, 0.0, 0.7), 0.0),
		]),
		PropKit.model("planet_ringed", [
			PropKit.pt("ff8a4a", ShapeKit.sphere(0.17, -1.0, 16), Vector3.ZERO, Vector3.ZERO, 0.012),
			PropKit.pt("e8603a", ShapeKit.torus(0.165, 0.175, 20, 3), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt("ffd28a", ShapeKit.torus(0.23, 0.31, 28, 4), Vector3.ZERO, Vector3(0.4, 0.0, 0.25), 0.01),
		]),
		PropKit.model("planet_purple", [
			PropKit.pt("9b5cff", ShapeKit.sphere(0.14, -1.0, 16), Vector3.ZERO, Vector3.ZERO, 0.012),
			PropKit.pt("c9a8ff", ShapeKit.torus(0.135, 0.15, 20, 3), Vector3(0.0, 0.03, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt("e8e4f0", ShapeKit.sphere(0.05, -1.0, 10), Vector3(0.3, 0.05, 0.0), Vector3.ZERO, 0.01),
		]),
	]
	for i in worlds.size():
		var planet: Node3D = worlds[i]
		system.add_child(planet)
		_actor_in(planet, _tick_orbit, {"radius": orbit[i], "speed": [0.55, 0.32, 0.22][i], "phase": i * 2.1})
	_actor_in(system, _tick_bob, {"base": system.position, "phase": 0.0, "amount": 0.08})
	_twinkle(26, 0.18, [Color("ffffff"), Color("fff6c8"), Color("c8e0ff")], Vector3(0.0, 4.0, 1.8), Vector3(HALF_X + 2.0, 1.0, 2.0))


func _tick_orbit(actor: Dictionary, t: float, _delta: float) -> void:
	var a := t * float(actor["speed"]) + float(actor["phase"])
	var node: Node3D = actor["node"]
	node.position = Vector3(cos(a), 0.0, sin(a)) * float(actor["radius"])
	node.rotation.y = t * 0.8


func _tick_bob(actor: Dictionary, t: float, _delta: float) -> void:
	(actor["node"] as Node3D).position = (actor["base"] as Vector3) + Vector3(0.0, sin(t * 1.3 + float(actor["phase"])) * float(actor["amount"]), 0.0)


# Nature: dandelion seeds drifting across on the breeze.
func _dandelions() -> void:
	var p := FxTextures.particles("dot", false, _scaled(40), 6.0, 0.34)
	p.material_override = _sprite_material("seed")
	p.local_coords = true
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = Vector3(-HALF_X - 1.0, 1.3, 2.0)
	p.emission_box_extents = Vector3(1.0, 0.9, 2.3)
	p.direction = Vector3(1.0, 0.15, 0.0)
	p.spread = 15.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0.0, 0.06, 0.0)
	p.tangential_accel_min = -0.3
	p.tangential_accel_max = 0.3
	p.angle_min = -25.0
	p.angle_max = 25.0
	p.angular_velocity_min = -30.0
	p.angular_velocity_max = 30.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.2
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.0), Vector2(0.1, 1.0), Vector2(0.9, 1.0), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient([Color.WHITE, Color.WHITE], false)
	p.emitting = true
	add_child(p)
	_fall("leaf", false, 8, 0.22, [Color("8ad06a"), Color("5fa84a"), Color("3a7a3a")], 0.4, Vector3(0.8, 0.0, 0.0), 200.0)


# Cherry Blossom: paper sky lanterns rising slowly into the evening as petals fall.
func _sky_lanterns() -> void:
	var p := FxTextures.particles("dot", false, _scaled(16), 7.0, 0.62)
	p.material_override = _sprite_material("sky_lantern")
	p.local_coords = true
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.position = Vector3(0.0, 0.7, 2.2)
	p.emission_box_extents = Vector3(HALF_X + 0.5, 0.2, 2.0)
	p.direction = Vector3.UP
	p.spread = 10.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.75
	p.gravity = Vector3(0.1, 0.0, 0.0)
	p.angle_min = -8.0
	p.angle_max = 8.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.25
	p.scale_amount_curve = FxTextures.curve([Vector2(0.0, 0.0), Vector2(0.12, 1.0), Vector2(0.8, 0.85), Vector2(1.0, 0.0)])
	p.color_ramp = FxTextures.gradient([Color.WHITE, Color.WHITE], false)
	p.emitting = true
	add_child(p)
	_fall("petal", false, 16, 0.2, [Color("ffe3ee"), Color("ffc2db"), Color("ff9ec7")], 0.4, Vector3(0.4, 0.0, 0.0), 200.0)


# Magical Sparkle: a rainbow bridging two little clouds over your half, glitter falling from it.
func _rainbow_bridge() -> void:
	var colors := ["ff4d6d", "ff9f1c", "ffd23f", "4dd16a", "3d8bff", "9b5cff"]
	var parts: Array = []
	for i in colors.size():
		var outer := 3.4 - i * 0.12
		# See-through, so the pieces it arches over still read.
		parts.append(PropKit.pt(colors[i] + "|a0.78", ShapeKit.prism(_arch(outer - 0.12, outer, 40), 0.08, 0.0), Vector3.ZERO, Vector3.ZERO, 0.0))
	var bow := PropKit.model("rainbow_bridge", parts)
	bow.position = Vector3(0.0, 1.4, 2.4)
	bow.scale = Vector3(1.0, 0.72, 1.0)
	add_child(bow)
	for x: float in [-3.05, 3.05]:
		var cloud := PropKit.model("rainbow_cloud", [
			PropKit.pt("ffffff", ShapeKit.sphere(0.32, -1.0, 14), Vector3.ZERO, Vector3.ZERO, 0.014),
			PropKit.pt("ffffff", ShapeKit.sphere(0.24, -1.0, 12), Vector3(0.3, -0.06, 0.05), Vector3.ZERO, 0.014),
			PropKit.pt("ffffff", ShapeKit.sphere(0.24, -1.0, 12), Vector3(-0.3, -0.06, -0.04), Vector3.ZERO, 0.014),
			PropKit.pt("eef4ff", ShapeKit.sphere(0.2, -1.0, 12), Vector3(0.05, 0.2, 0.12), Vector3.ZERO, 0.014),
		])
		cloud.position = Vector3(x, 1.45, 2.45)
		cloud.scale = Vector3.ONE * 1.25
		_actor(cloud, _tick_bob, {"base": cloud.position, "phase": x, "amount": 0.05})
	var glitter := FxTextures.particles("star", false, _scaled(30), 2.2, 0.16)
	glitter.local_coords = true
	glitter.preprocess = 2.2
	glitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	glitter.position = Vector3(0.0, 3.3, 2.4)
	glitter.emission_box_extents = Vector3(2.0, 0.2, 0.1)
	glitter.direction = Vector3.DOWN
	glitter.spread = 30.0
	glitter.initial_velocity_min = 0.2
	glitter.initial_velocity_max = 0.5
	glitter.gravity = Vector3(0.0, -0.5, 0.0)
	glitter.angular_velocity_min = -90.0
	glitter.angular_velocity_max = 90.0
	glitter.color_initial_ramp = FxTextures.rainbow()
	glitter.color_ramp = FxTextures.gradient([Color.WHITE, Color.WHITE])
	glitter.emitting = true
	add_child(glitter)


## A half ring (an arch on XY, feet on y = 0) between two radii.
static func _arch(inner: float, outer: float, segments: int) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for i in segments + 1:
		var a := PI * i / segments
		poly.append(Vector2(cos(a), sin(a)) * outer)
	for i in segments + 1:
		var a := PI * (segments - i) / segments
		poly.append(Vector2(cos(a), sin(a)) * inner)
	return poly


# Cute & Candy: wrapped sweets raining down.
func _candy_rain() -> void:
	var p := _fall("dot", false, 40, 0.4, [Color.WHITE, Color.WHITE], 0.75, Vector3(0.2, 0.0, 0.0), 260.0)
	p.material_override = _sprite_material("candy")
	p.color_initial_ramp = FxTextures.gradient([Color("ff4fa0"), Color("2fd6a0"), Color("ffc81f"), Color("4d9bff"), Color("ff7a2a"), Color("b05cff")], false)
	# Solid colours all the way down, fading only at the very end.
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.85, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	p.color_ramp = fade
	_fall("sparkle", false, 16, 0.14, [Color("ffffff"), Color("ffd1f0"), Color("fff1b0")], 0.4, Vector3.ZERO, 150.0)


# Steampunk: a brass airship cruising across, propeller turning and puffing steam.
func _airship() -> void:
	var fin := PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.45, 0.4), Vector2(-0.45, 0.0)])
	var ship := PropKit.model("airship", [
		PropKit.pt("c8743a", ShapeKit.capsule(0.42, 2.0, 18), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5)),
		PropKit.pt("e8b850", ShapeKit.torus(0.39, 0.45, 24, 5), Vector3(0.45, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5)),
		PropKit.pt("e8b850", ShapeKit.torus(0.39, 0.45, 24, 5), Vector3(-0.35, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5)),
		PropKit.pt("a85a2a", ShapeKit.prism(fin, 0.04, 0.006), Vector3(-0.8, 0.16, 0.0)),
		PropKit.pt("a85a2a", ShapeKit.prism(fin, 0.04, 0.006), Vector3(-0.8, 0.0, 0.16), Vector3(PI * 0.5, 0.0, 0.0)),
		PropKit.pt("a85a2a", ShapeKit.prism(fin, 0.04, 0.006), Vector3(-0.8, 0.0, -0.16), Vector3(-PI * 0.5, 0.0, 0.0)),
		PropKit.pt("5a3a24", ShapeKit.box(Vector3(0.7, 0.2, 0.26), 0.05, 0.015), Vector3(0.05, -0.62, 0.0)),
		PropKit.pt("ffd23f|g1.0", ShapeKit.box(Vector3(0.5, 0.07, 0.28), 0.02, 0.008), Vector3(0.05, -0.6, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("8a8f9e", ShapeKit.cylinder(0.012, 0.012, 0.3, 4), Vector3(-0.2, -0.4, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("8a8f9e", ShapeKit.cylinder(0.012, 0.012, 0.3, 4), Vector3(0.3, -0.4, 0.0), Vector3.ZERO, 0.0),
		PropKit.pt("e8b850", ShapeKit.cylinder(0.05, 0.05, 0.14, 10), Vector3(-0.36, -0.62, 0.0), Vector3(0.0, 0.0, PI * 0.5)),
		PropKit.pt("e8b850", ShapeKit.sphere(0.14, -1.0, 14), Vector3(0.96, 0.0, 0.0)),
		PropKit.pt("e8b850", ShapeKit.torus(0.41, 0.45, 24, 5), Vector3(0.05, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5), 0.0),
		PropKit.pt("9cf6ff", ShapeKit.sphere(0.045, -1.0, 10), Vector3(-0.15, -0.6, 0.13), Vector3.ZERO, 0.008),
		PropKit.pt("9cf6ff", ShapeKit.sphere(0.045, -1.0, 10), Vector3(0.05, -0.6, 0.13), Vector3.ZERO, 0.008),
		PropKit.pt("9cf6ff", ShapeKit.sphere(0.045, -1.0, 10), Vector3(0.25, -0.6, 0.13), Vector3.ZERO, 0.008),
		PropKit.pt("e8344e", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 0.16), Vector2(-0.24, 0.08)]), 0.01, 0.0), Vector3(-1.25, 0.32, 0.0), Vector3.ZERO, 0.01),
		PropKit.pt("8a8f9e", ShapeKit.cylinder(0.008, 0.008, 0.3, 4), Vector3(-1.25, 0.3, 0.0), Vector3.ZERO, 0.0),
	])
	var prop := PropKit.model("airship_prop", [
		PropKit.pt("4a3a2a", ShapeKit.box(Vector3(0.04, 0.42, 0.03), 0.01, 0.004), Vector3.ZERO, Vector3.ZERO, 0.006),
		PropKit.pt("4a3a2a", ShapeKit.box(Vector3(0.04, 0.42, 0.03), 0.01, 0.004), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), 0.006),
	])
	prop.position = Vector3(-0.45, -0.62, 0.0)
	ship.add_child(prop)
	var steam := FxTextures.particles("puff", false, _scaled(14), 1.2, 0.45)
	steam.local_coords = false
	steam.position = Vector3(-1.2, 0.0, 0.0)
	steam.direction = Vector3(-1.0, 0.3, 0.0)
	steam.spread = 20.0
	steam.initial_velocity_max = 0.4
	steam.gravity = Vector3(0.0, 0.3, 0.0)
	steam.color_ramp = FxTextures.gradient([Color("ffffff", 0.8), Color("f2ece2", 0.4)])
	steam.emitting = true
	ship.add_child(steam)
	ship.visible = false
	_actor(ship, _tick_airship, {"prop": prop, "steam": steam})


func _tick_airship(actor: Dictionary, t: float, delta: float) -> void:
	var node: Node3D = actor["node"]
	var cycle := 30.0 if reduced else 20.0
	var lap := floori((t + 3.0) / cycle)
	var k := fposmod(t + 3.0, cycle) / 9.0
	node.visible = k <= 1.0
	(actor["steam"] as CPUParticles3D).emitting = node.visible
	if not node.visible:
		return
	var dir := 1.0 if lap % 2 == 0 else -1.0
	node.position = Vector3(lerpf(-9.0, 9.0, k) * dir, 3.2 + sin(t * 0.8) * 0.12, 2.8)
	node.basis = Basis(Vector3.UP, 0.0 if dir > 0.0 else PI).scaled(Vector3.ONE * 1.1)
	node.rotation.z = sin(t * 0.6) * 0.04
	(actor["prop"] as Node3D).rotate_x(delta * 16.0)


# Neon City: holographic billboards flickering in the air beside your half.
func _holo_billboards() -> void:
	var specs := [[Vector3(-HALF_X - 0.85, 1.9, 1.2), 0.5], [Vector3(HALF_X + 0.85, 2.3, 2.6), -0.5], [Vector3(-HALF_X - 0.75, 2.6, 3.4), 0.7], [Vector3(HALF_X + 0.8, 1.6, 0.6), -0.4]]
	for i in (2 if reduced else 4):
		var glow: String = ["2ef6ff", "ff2bd6", "b84dff", "4dffb0"][i]
		var parts := [
			PropKit.pt("1b2447|a0.6", ShapeKit.box(Vector3(1.1, 0.7, 0.02), 0.04, 0.005), Vector3.ZERO, Vector3.ZERO, 0.0),
			PropKit.pt(glow + "|g1.8", ShapeKit.box(Vector3(1.16, 0.04, 0.03), 0.01, 0.004), Vector3(0.0, 0.37, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt(glow + "|g1.8", ShapeKit.box(Vector3(1.16, 0.04, 0.03), 0.01, 0.004), Vector3(0.0, -0.37, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt(glow + "|g1.8", ShapeKit.box(Vector3(0.04, 0.74, 0.03), 0.01, 0.004), Vector3(0.57, 0.0, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt(glow + "|g1.8", ShapeKit.box(Vector3(0.04, 0.74, 0.03), 0.01, 0.004), Vector3(-0.57, 0.0, 0.0), Vector3.ZERO, 0.0),
		]
		# A different picture on each: rising bars, a star and text lines, a row of dots, a ring and a dash.
		match i:
			0:
				for b in 4:
					parts.append(PropKit.pt("ff2bd6|g1.4", ShapeKit.box(Vector3(0.14, 0.12 + b * 0.1, 0.03), 0.01, 0.004), Vector3(-0.3 + b * 0.2, -0.22 + b * 0.05, 0.0), Vector3.ZERO, 0.0))
			1:
				parts.append(PropKit.pt("2ef6ff|g1.4", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.22, 0.1), 0.03, 0.0), Vector3(-0.25, 0.0, 0.0), Vector3.ZERO, 0.0))
				parts.append(PropKit.pt("ffffff|g1.0", ShapeKit.box(Vector3(0.4, 0.06, 0.03), 0.01, 0.004), Vector3(0.22, 0.1, 0.0), Vector3.ZERO, 0.0))
				parts.append(PropKit.pt("ffffff|g1.0", ShapeKit.box(Vector3(0.3, 0.06, 0.03), 0.01, 0.004), Vector3(0.17, -0.06, 0.0), Vector3.ZERO, 0.0))
			2:
				for b in 5:
					parts.append(PropKit.pt("4dffb0|g1.4", ShapeKit.sphere(0.065, -1.0, 8), Vector3(-0.36 + b * 0.18, 0.06 * sin(b * 1.7), 0.0), Vector3.ZERO, 0.0))
			3:
				parts.append(PropKit.pt("ffd23f|g1.4", ShapeKit.torus(0.12, 0.2, 20, 4), Vector3(-0.22, 0.0, 0.0), Vector3(PI * 0.5, 0.0, 0.0), 0.0))
				parts.append(PropKit.pt("ff2bd6|g1.4", ShapeKit.box(Vector3(0.36, 0.08, 0.03), 0.01, 0.004), Vector3(0.2, 0.0, 0.0), Vector3.ZERO, 0.0))
		var panel := PropKit.model("holo_panel_%d" % i, parts)
		panel.position = specs[i][0]
		panel.rotation.y = specs[i][1]
		panel.scale = Vector3.ONE * 1.35
		_actor(panel, _tick_holo, {"base": specs[i][0], "phase": i * 1.7, "yaw": specs[i][1]})
	_fall("streak", false, 30, 0.5, [Color("2ef6ff", 0.0), Color("ff2bd6", 0.5), Color("2ef6ff", 0.0)], 4.5, Vector3(0.3, -2.0, 0.0), 0.0, Vector2(0.04, 0.5))


func _tick_holo(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	var glitch := fposmod(t * 0.7 + ph, 3.1) < 0.14
	node.visible = not (glitch and fposmod(t * 30.0, 1.0) < 0.5)
	node.position = (actor["base"] as Vector3) + Vector3(0.05 * sin(t * 90.0) if glitch else 0.0, sin(t * 0.9 + ph) * 0.08, 0.0)
	node.rotation.y = float(actor["yaw"]) + sin(t * 0.4 + ph) * 0.12


# Ice & Snow: a line of penguins waddling round your rim, scarves and bobble hats on.
func _penguins() -> void:
	var count := 4 if reduced else 6
	for i in count:
		var extra: Array = []
		if i % 3 == 1:
			extra.append(PropKit.pt("e8344e", ShapeKit.torus(0.05, 0.085, 14, 5), Vector3(0.0, 0.215, 0.0), Vector3.ZERO, 0.008))
			extra.append(PropKit.pt("e8344e", ShapeKit.box(Vector3(0.04, 0.1, 0.02), 0.01, 0.004), Vector3(0.05, 0.16, 0.075), Vector3(0.0, 0.0, 0.2), 0.006))
		elif i % 3 == 2:
			extra.append(PropKit.pt("3d8bff", ShapeKit.sphere(0.075, 0.08, 12), Vector3(0.0, 0.33, 0.0), Vector3.ZERO, 0.008))
			extra.append(PropKit.pt("ffffff", ShapeKit.sphere(0.028), Vector3(0.0, 0.39, 0.0), Vector3.ZERO, 0.006))
		var parts := [
			PropKit.pt("2a2d40", ShapeKit.capsule(0.09, 0.32), Vector3(0.0, 0.16, 0.0)),
			PropKit.pt("ffffff", ShapeKit.sphere(0.075, 0.22, 12), Vector3(0.0, 0.14, -0.04), Vector3.ZERO, 0.0),
			PropKit.pt("ffb020", ShapeKit.cone(0.024, 0.06, 6), Vector3(0.0, 0.26, -0.1), Vector3(-PI * 0.5, 0.0, 0.0), 0.006),
			PropKit.pt("ffffff", ShapeKit.sphere(0.02), Vector3(-0.03, 0.29, -0.075), Vector3.ZERO, 0.0),
			PropKit.pt("ffffff", ShapeKit.sphere(0.02), Vector3(0.03, 0.29, -0.075), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.011), Vector3(-0.03, 0.29, -0.092), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.011), Vector3(0.03, 0.29, -0.092), Vector3.ZERO, 0.0),
			PropKit.pt("ffb020", ShapeKit.sphere(0.035, 0.016, 6), Vector3(-0.04, 0.006, -0.03), Vector3.ZERO, 0.006),
			PropKit.pt("ffb020", ShapeKit.sphere(0.035, 0.016, 6), Vector3(0.04, 0.006, -0.03), Vector3.ZERO, 0.006),
			PropKit.pt("2a2d40", ShapeKit.capsule(0.02, 0.13, 6), Vector3(0.095, 0.16, 0.0), Vector3(0.0, 0.0, 0.35), 0.008),
			PropKit.pt("2a2d40", ShapeKit.capsule(0.02, 0.13, 6), Vector3(-0.095, 0.16, 0.0), Vector3(0.0, 0.0, -0.35), 0.008),
		]
		parts.append_array(extra)
		var penguin := PropKit.model("penguin_%d" % (i % 3), parts)
		_actor(penguin, _tick_waddle, {"index": i, "count": count, "gap": 0.42, "speed": 0.32, "step_rate": 7.0, "waddle": 0.22})
	_fall("snowflake", false, 30, 0.15, [Color("ffffff"), Color("e2f2ff"), Color("b8dcff")], 0.45, Vector3(0.2, 0.0, 0.0), 100.0)


## A column walker with a side-to-side waddle on top of its step.
func _tick_waddle(actor: Dictionary, t: float, delta: float) -> void:
	_tick_column(actor, t, delta)
	(actor["node"] as Node3D).rotation.z = sin(t * float(actor["step_rate"]) * 0.5 + float(actor["index"])) * float(actor["waddle"])


# Nature: an ant trail marching round your rim, each ant carrying a leaf twice its size.
func _ant_trail() -> void:
	var count := 5 if reduced else 8
	var leaf := PackedVector2Array([Vector2(0.0, -0.1), Vector2(0.06, -0.03), Vector2(0.05, 0.05), Vector2(0.0, 0.11), Vector2(-0.05, 0.05), Vector2(-0.06, -0.03)])
	for i in count:
		var parts := [
			PropKit.pt("7a2e1c", ShapeKit.sphere(0.045, 0.04, 10), Vector3(0.0, 0.06, -0.075), Vector3.ZERO, 0.01),
			PropKit.pt("7a2e1c", ShapeKit.sphere(0.035, 0.03, 10), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, 0.01),
			PropKit.pt("7a2e1c", ShapeKit.sphere(0.06, 0.05, 10), Vector3(0.0, 0.065, 0.09), Vector3.ZERO, 0.01),
			PropKit.pt("ffffff", ShapeKit.sphere(0.014), Vector3(0.022, 0.075, -0.11), Vector3.ZERO, 0.0),
			PropKit.pt("ffffff", ShapeKit.sphere(0.014), Vector3(-0.022, 0.075, -0.11), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.cylinder(0.005, 0.005, 0.08, 4), Vector3(0.02, 0.1, -0.11), Vector3(-0.8, 0.0, -0.3), 0.0),
			PropKit.pt("1d1736", ShapeKit.cylinder(0.005, 0.005, 0.08, 4), Vector3(-0.02, 0.1, -0.11), Vector3(-0.8, 0.0, 0.3), 0.0),
		]
		for side: float in [-1.0, 1.0]:
			for k in 3:
				parts.append(PropKit.pt("1d1736", ShapeKit.cylinder(0.006, 0.006, 0.1, 4), Vector3(0.045 * side, 0.03, -0.04 + k * 0.04), Vector3(0.0, 0.0, 1.0 * side), 0.0))
		var key := "ant"
		if i > 0:
			key = "ant_leaf_%d" % (i % 2)
			parts.append(PropKit.pt("5fc84a" if i % 2 == 0 else "8ad06a", ShapeKit.prism(leaf, 0.012, 0.0), Vector3(0.0, 0.2, -0.03), Vector3(-0.5, 0.0, 0.3), 0.008))
			parts.append(PropKit.pt("3a7a3a", ShapeKit.cylinder(0.006, 0.006, 0.09, 4), Vector3(0.0, 0.11, -0.07), Vector3(0.4, 0.0, 0.0), 0.0))
		var holder := Node3D.new()
		var ant := PropKit.model(key, parts)
		ant.scale = Vector3.ONE * 1.35
		holder.add_child(ant)
		_actor(holder, _tick_column, {"index": i, "count": count, "gap": 0.48, "speed": 0.34, "step_rate": 16.0})


# Halloween: a witch on her broom zooms over your half past a pale moon, cackling, with bats.
func _witch_moon() -> void:
	var moon := PropKit.model("halloween_moon", [
		PropKit.pt("fff1b0|g0.6", ShapeKit.cylinder(0.6, 0.6, 0.04, 36), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), 0.016),
		PropKit.pt("efd77a|g0.4", ShapeKit.cylinder(0.12, 0.12, 0.05, 16), Vector3(-0.2, 0.18, 0.0), Vector3(PI * 0.5, 0.0, 0.0), 0.0),
		PropKit.pt("efd77a|g0.4", ShapeKit.cylinder(0.08, 0.08, 0.05, 14), Vector3(0.2, -0.22, 0.0), Vector3(PI * 0.5, 0.0, 0.0), 0.0),
		PropKit.pt("efd77a|g0.4", ShapeKit.cylinder(0.06, 0.06, 0.05, 12), Vector3(0.26, 0.15, 0.0), Vector3(PI * 0.5, 0.0, 0.0), 0.0),
	])
	moon.position = Vector3(-HALF_X - 1.7, 2.9, 1.2)
	moon.rotation = Vector3(-0.45, 0.35, 0.0)  # Facing up at the camera.
	add_child(moon)
	var witch := PropKit.model("broom_witch", [
		PropKit.pt("8a5a2a", ShapeKit.cylinder(0.018, 0.018, 1.0, 6), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5)),
		PropKit.pt("c8a066", ShapeKit.cone(0.1, 0.3, 10), Vector3(-0.6, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5)),
		PropKit.pt("e8a020", ShapeKit.torus(0.035, 0.05, 10, 4), Vector3(-0.47, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5), 0.0),
		PropKit.pt("3a2a5a", ShapeKit.cone(0.14, 0.36, 12), Vector3(0.0, 0.2, 0.0), Vector3(0.0, 0.0, 0.15)),
		PropKit.pt("7dd06a", ShapeKit.sphere(0.075, -1.0, 12), Vector3(0.04, 0.43, 0.0)),
		PropKit.pt("1d1736", ShapeKit.sphere(0.014), Vector3(0.1, 0.45, 0.035), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.014), Vector3(0.1, 0.45, -0.035), Vector3.ZERO, 0.0),
		PropKit.pt("7dd06a", ShapeKit.cone(0.02, 0.07, 6), Vector3(0.12, 0.42, 0.0), Vector3(0.0, 0.0, -PI * 0.5), 0.006),
		PropKit.pt("3a2a5a", ShapeKit.cylinder(0.16, 0.16, 0.015, 16), Vector3(0.03, 0.48, 0.0)),
		PropKit.pt("3a2a5a", ShapeKit.cone(0.075, 0.26, 10), Vector3(-0.03, 0.62, 0.0), Vector3(0.0, 0.0, 0.5)),
		PropKit.pt("ff7a12", ShapeKit.torus(0.065, 0.08, 12, 4), Vector3(0.03, 0.5, 0.0), Vector3.ZERO, 0.0),
	])
	var sparks := FxTextures.particles("sparkle", false, _scaled(20), 0.9, 0.16)
	sparks.local_coords = false
	sparks.position = Vector3(-0.7, 0.0, 0.0)
	sparks.spread = 180.0
	sparks.initial_velocity_max = 0.2
	sparks.gravity = Vector3(0.0, -0.4, 0.0)
	sparks.color_ramp = FxTextures.gradient([Color("b05cff"), Color("7dff5a"), Color("ff7a12")])
	sparks.emitting = true
	witch.add_child(sparks)
	witch.visible = false
	_actor(witch, _tick_witch, {"trail": sparks, "laughed": -1})
	_flock("bat")
	_fog(8, [Color("6a4a9a", 0.0), Color("5a3a8a", 0.25), Color("3a2a5a", 0.0)], 0.3)


func _tick_witch(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var cycle := 14.0 if reduced else 9.0
	var lap := floori(t / cycle)
	var k := fposmod(t, cycle) / 5.0
	node.visible = k <= 1.0
	(actor["trail"] as CPUParticles3D).emitting = node.visible
	if not node.visible:
		return
	var dir := 1.0 if lap % 2 == 0 else -1.0
	node.position = Vector3(lerpf(-8.0, 8.0, k) * dir, 3.0 + sin(k * TAU) * 0.35, 2.4)
	node.basis = Basis(Vector3.UP, 0.0 if dir > 0.0 else PI).scaled(Vector3.ONE * 1.5)
	node.rotation.z = cos(k * TAU) * 0.15
	if k > 0.42 and int(actor["laughed"]) != lap:
		actor["laughed"] = lap
		_pop_word("HEE HEE HEE!", Color("b05cff"), node.position + Vector3(0.0, 0.9, 0.0))


# Pasko: glowing parols hanging on strings over your half, and gentle snow.
func _parol_lights() -> void:
	var star := InsigniaFactory.star_polygon(5, 0.2, 0.09)
	var core := InsigniaFactory.star_polygon(5, 0.1, 0.045)
	for row in 2:
		var z := 1.0 + row * 2.0
		var cord := []
		for i in 10:
			var x0 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, i / 10.0)
			var x1 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, (i + 1) / 10.0)
			var a := Vector3(x0, _sag(x0), z)
			var b := Vector3(x1, _sag(x1), z)
			cord.append(PropKit.pt("2f8f4e", ShapeKit.cylinder(0.01, 0.01, (b - a).length(), 4), (a + b) * 0.5,
				Vector3(0, 0, atan2(b.y - a.y, b.x - a.x) - PI / 2.0), 0.0))
		add_child(PropKit.model("parol_cord_%d" % row, cord))
		for i in 5:
			var x := lerpf(-3.6, 3.6, i / 4.0) + (0.4 if row == 1 else 0.0)
			var tone: String = ["e8344e", "2f6bd8", "27a85a", "ff8a1f", "b05cff"][(i + row * 2) % 5]
			var parol := PropKit.model("parol_" + tone, [
				PropKit.pt("ffd23f", ShapeKit.cylinder(0.008, 0.008, 0.12, 4), Vector3(0.0, -0.06, 0.0), Vector3.ZERO, 0.0),
				PropKit.pt(tone + "|g0.5", ShapeKit.torus(0.2, 0.235, 28, 5), Vector3(0.0, -0.33, 0.0), Vector3(PI * 0.5, 0.0, 0.0), 0.01),
				PropKit.pt("ffd23f|g0.9", ShapeKit.prism(star, 0.06, 0.008), Vector3(0.0, -0.33, 0.0), Vector3.ZERO, 0.012),
				PropKit.pt("fff6c8|g1.4", ShapeKit.prism(core, 0.075, 0.0), Vector3(0.0, -0.33, 0.0), Vector3.ZERO, 0.0),
				PropKit.pt(tone, ShapeKit.capsule(0.012, 0.2, 5), Vector3(-0.07, -0.62, 0.0), Vector3(0.0, 0.0, -0.15), 0.006),
				PropKit.pt("ffd23f", ShapeKit.capsule(0.012, 0.24, 5), Vector3(0.0, -0.64, 0.0), Vector3.ZERO, 0.006),
				PropKit.pt(tone, ShapeKit.capsule(0.012, 0.2, 5), Vector3(0.07, -0.62, 0.0), Vector3(0.0, 0.0, 0.15), 0.006),
			])
			parol.position = Vector3(x, _sag(x), z)
			parol.rotation.x = -0.6  # Leaning back to face the camera above.
			parol.scale = Vector3.ONE * 1.25
			_actor(parol, _tick_hanging, {"phase": i * 1.3 + row, "amount": 0.08})
	_twinkle(24, 0.16, [Color("ffffff"), Color("fff1b0"), Color("ffcf3f")], Vector3(0.0, 2.6, 2.0), Vector3(HALF_X, 0.6, 2.0))
	_fall("snowflake", false, 36, 0.15, [Color("ffffff"), Color("e2f2ff"), Color("b8dcff")], 0.45, Vector3(0.15, 0.0, 0.0), 100.0)


# Lunar New Year: a festival dragon held up on poles, dancing round your rim.
func _dragon_dance() -> void:
	var count := 6 if reduced else 9
	var red := "e8282e"
	for i in count:
		var holder := Node3D.new()
		var carrier := _person("dragon_carrier_%d" % (i % 2), "ffcf3f" if i % 2 == 0 else red, "ffd6b0", [
			PropKit.pt("1d1736", ShapeKit.sphere(0.065, 0.05, 10), Vector3(0.0, 0.345, 0.01)),
		], [PropKit.pt("8a5a2a", ShapeKit.cylinder(0.01, 0.01, 0.42, 5), Vector3(0.06, 0.42, -0.02), Vector3.ZERO, 0.0)])
		holder.add_child(carrier)
		var segment: Node3D
		if i == 0:
			segment = PropKit.model("dance_dragon_head", [
				PropKit.pt(red, ShapeKit.sphere(0.13, 0.2, 16), Vector3.ZERO),
				PropKit.pt(red, ShapeKit.box(Vector3(0.14, 0.09, 0.18), 0.04, 0.02), Vector3(0.0, -0.02, -0.14)),
				PropKit.pt("ffcf3f", ShapeKit.cone(0.025, 0.14, 6), Vector3(0.05, 0.12, 0.04), Vector3(0.6, 0.0, -0.2)),
				PropKit.pt("ffcf3f", ShapeKit.cone(0.025, 0.14, 6), Vector3(-0.05, 0.12, 0.04), Vector3(0.6, 0.0, 0.2)),
				PropKit.pt("ffffff", ShapeKit.sphere(0.035), Vector3(0.06, 0.05, -0.09), Vector3.ZERO, 0.008),
				PropKit.pt("ffffff", ShapeKit.sphere(0.035), Vector3(-0.06, 0.05, -0.09), Vector3.ZERO, 0.008),
				PropKit.pt("1d1736", ShapeKit.sphere(0.016), Vector3(0.065, 0.055, -0.12), Vector3.ZERO, 0.0),
				PropKit.pt("1d1736", ShapeKit.sphere(0.016), Vector3(-0.065, 0.055, -0.12), Vector3.ZERO, 0.0),
				PropKit.pt("ffffff", ShapeKit.sphere(0.06, 0.04, 10), Vector3(0.0, -0.08, -0.12), Vector3.ZERO, 0.008),
				PropKit.pt("ffcf3f", ShapeKit.torus(0.1, 0.14, 16, 4), Vector3(0.0, 0.0, 0.06), Vector3(PI * 0.5, 0.0, 0.0), 0.0),
				PropKit.pt("27a85a", ShapeKit.capsule(0.012, 0.12, 5), Vector3(0.06, -0.06, -0.2), Vector3(-1.2, 0.0, -0.4), 0.0),
				PropKit.pt("27a85a", ShapeKit.capsule(0.012, 0.12, 5), Vector3(-0.06, -0.06, -0.2), Vector3(-1.2, 0.0, 0.4), 0.0),
			])
		else:
			var main := red if i % 2 == 1 else "ffcf3f"
			var trim := "ffcf3f" if i % 2 == 1 else red
			var body := [
				PropKit.pt(main, ShapeKit.sphere(0.1, 0.16, 14), Vector3.ZERO),
				PropKit.pt(trim, ShapeKit.cone(0.03, 0.09, 6), Vector3(0.0, 0.1, 0.0), Vector3(0.3, 0.0, 0.0)),
				PropKit.pt("ffffff", ShapeKit.torus(0.09, 0.105, 14, 3), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), 0.0),
			]
			if i == count - 1:
				body.append(PropKit.pt(trim, ShapeKit.cone(0.07, 0.18, 8), Vector3(0.0, 0.03, 0.14), Vector3(PI * 0.6, 0.0, 0.0)))
			segment = PropKit.model("dance_dragon_body_%s%s" % [main, "_tail" if i == count - 1 else ""], body)
		segment.position = Vector3(0.06, 0.66, -0.02)
		holder.add_child(segment)
		_actor(holder, _tick_dance, {"index": i, "count": count, "gap": 0.32, "speed": 0.42, "step_rate": 9.0, "segment": segment})
	_fall("coin", false, 10, 0.16, [Color("fff1b0"), Color("ffcf3f"), Color("d4a017")], 0.45, Vector3.ZERO, 260.0)


func _tick_dance(actor: Dictionary, t: float, delta: float) -> void:
	_tick_column(actor, t, delta)
	var i := float(actor["index"])
	var segment: Node3D = actor["segment"]
	segment.position.y = 0.62 + sin(t * 4.0 - i * 0.8) * 0.12
	segment.rotation.x = cos(t * 4.0 - i * 0.8) * 0.3


# Valentine's: pairs of doves flying heart-shaped loops, trailing little hearts.
func _love_doves() -> void:
	var body := [
		PropKit.pt("ffffff", ShapeKit.capsule(0.05, 0.22), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("ffffff", ShapeKit.sphere(0.05), Vector3(0.0, 0.04, -0.11)),
		PropKit.pt("ff9ec7", ShapeKit.cone(0.018, 0.05, 6), Vector3(0.0, 0.04, -0.17), Vector3(-PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.01), Vector3(0.03, 0.06, -0.14), Vector3.ZERO, 0.0),
		PropKit.pt("1d1736", ShapeKit.sphere(0.01), Vector3(-0.03, 0.06, -0.14), Vector3.ZERO, 0.0),
		PropKit.pt("ffffff", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.12), Vector2(-0.06, 0.12)]), 0.01, 0.0), Vector3(0.0, 0.0, 0.1), Vector3(-PI / 2.0, 0.0, 0.0), 0.01),
	]
	var wing := [PropKit.pt("f2eef8", ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.05), Vector2(-0.24, 0.02), Vector2(-0.2, -0.04), Vector2(0.0, -0.05)]), 0.012, 0.002), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, 0.0), 0.01)]
	for i in (2 if reduced else 4):
		var parts := _winged("dove", body, wing, 0.045)
		var root: Node3D = parts["root"]
		root.scale = Vector3.ONE * 2.8
		var hearts := FxTextures.particles("heart", false, _scaled(10), 1.2, 0.14)
		hearts.local_coords = false
		hearts.spread = 180.0
		hearts.initial_velocity_max = 0.15
		hearts.gravity = Vector3(0.0, -0.3, 0.0)
		hearts.color_ramp = FxTextures.gradient([Color("ff6f9f"), Color("ff9ec7"), Color("ffd6e6")])
		hearts.emitting = true
		root.add_child(hearts)
		var pair := floori(i / 2.0)
		_actor(root, _tick_dove, {"left": parts["left"], "right": parts["right"], "phase": (i % 2) * 0.35 + pair * PI,
			"center": Vector3(-1.7 + pair * 3.4, 2.4, 1.8 + pair * 0.6)})


func _tick_dove(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var u := t * 0.55 + float(actor["phase"])
	var pos := _heart_path(u, actor["center"])
	node.position = pos
	_face_along(node, _heart_path(u + 0.03, actor["center"]) - pos)
	_flap(actor, t, 16.0, 0.7)


static func _heart_path(u: float, center: Vector3) -> Vector3:
	var x := 16.0 * pow(sin(u), 3.0)
	var y := 13.0 * cos(u) - 5.0 * cos(2.0 * u) - 2.0 * cos(3.0 * u) - cos(4.0 * u)
	return center + Vector3(x * 0.08, y * 0.055, sin(u) * 0.4)


# Summer: saranggola kites flying high over your half, tails dancing, strings down to your rim.
func _kites() -> void:
	var looks := [["ff3d7f", "ffcf3f"], ["3d8bff", "ffffff"], ["27c98f", "ff8a1f"]]
	for i in (2 if reduced else 3):
		var look: Array = looks[i]
		var kite := PropKit.model("saranggola_%d" % i, [
			PropKit.pt(look[0], ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.42), Vector2(0.0, 0.0), Vector2(0.3, 0.06)]), 0.015, 0.0), Vector3.ZERO),
			PropKit.pt(look[1], ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.42), Vector2(-0.3, 0.06), Vector2(0.0, 0.0)]), 0.015, 0.0), Vector3.ZERO),
			PropKit.pt(look[1], ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, -0.36), Vector2(0.3, 0.06)]), 0.015, 0.0), Vector3.ZERO),
			PropKit.pt(look[0], ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.3, 0.06), Vector2(0.0, -0.36)]), 0.015, 0.0), Vector3.ZERO),
			PropKit.pt("8a5a2a", ShapeKit.cylinder(0.008, 0.008, 0.78, 4), Vector3(0.0, 0.03, 0.012), Vector3.ZERO, 0.0),
			PropKit.pt("8a5a2a", ShapeKit.cylinder(0.008, 0.008, 0.6, 4), Vector3(0.0, 0.06, 0.012), Vector3(0.0, 0.0, PI * 0.5), 0.0),
		])
		var anchor := Vector3([-3.8, 0.6, 3.8][i], RIM_Y, RIM_Z)
		var home := Vector3([-3.4, 0.2, 3.5][i], [3.0, 3.6, 3.2][i], [2.6, 3.1, 2.4][i])
		var tail: Array = []
		for k in 6:
			var bow := PropKit.model("kite_bow_" + look[1], [
				PropKit.pt(look[1], ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.035), Vector2(0.06, -0.035)]), 0.01, 0.0), Vector3.ZERO, Vector3.ZERO, 0.008),
				PropKit.pt(look[1], ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.06, -0.035), Vector2(-0.06, 0.035)]), 0.01, 0.0), Vector3.ZERO, Vector3.ZERO, 0.008),
			])
			bow.scale = Vector3.ONE * 1.3
			add_child(bow)
			tail.append(bow)
		var line := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.008
		cyl.bottom_radius = 0.008
		cyl.height = 1.0
		cyl.radial_segments = 4
		cyl.rings = 1
		line.mesh = cyl
		line.material_override = PropKit.material("f6efe0")
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		kite.scale = Vector3.ONE * 1.3
		_actor(kite, _tick_kite, {"home": home, "anchor": anchor, "tail": tail, "line": line, "phase": i * 2.2})
	_flock("gull")


func _tick_kite(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	var pos: Vector3 = (actor["home"] as Vector3) + Vector3(sin(t * 0.35 + ph) * 0.9, sin(t * 0.9 + ph) * 0.22, sin(t * 0.27 + ph) * 0.3)
	node.position = pos
	node.rotation = Vector3(-0.4, 0.0, sin(t * 0.7 + ph) * 0.3)
	var tail: Array = actor["tail"]
	var bottom := pos + node.basis * Vector3(0.0, -0.36, 0.0)
	for k in tail.size():
		var bow: Node3D = tail[k]
		bow.position = bottom + Vector3(sin(t * 3.0 - k * 0.7 + ph) * 0.04 * (k + 1), -0.16 - k * 0.16, 0.05 * k)
		bow.rotation.z = sin(t * 3.0 - k * 0.7) * 0.5
	var anchor: Vector3 = actor["anchor"]
	var line: MeshInstance3D = actor["line"]
	var d := anchor - pos
	var axis := d.normalized()
	var side := axis.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	line.position = (anchor + pos) * 0.5
	line.basis = Basis(side, axis * d.length(), side.cross(axis).normalized())


# Town Fiesta: higantes, giant papier-mache puppets, parading round your rim behind a drummer.
func _higantes() -> void:
	var looks := [["e8344e", "ffcf3f", "1d1736"], ["3d8bff", "ffffff", "5a3a24"], ["27c98f", "ff8ec0", "1d1736"]]
	var count := 2 if reduced else 3
	var drum := [PropKit.pt("ffffff", ShapeKit.cylinder(0.07, 0.07, 0.08, 14), Vector3(0.0, 0.14, -0.09), Vector3(PI / 2.0, 0.0, 0.0)),
		PropKit.pt("e8344e", ShapeKit.torus(0.06, 0.075, 14, 4), Vector3(0.0, 0.14, -0.09), Vector3(PI / 2.0, 0.0, 0.0), 0.0)]
	var drummer := _person("fiesta_drummer", "ffcf3f", "c8946a", [PropKit.pt("e8c890", ShapeKit.cone(0.11, 0.06, 14), Vector3(0.0, 0.38, 0.0))], drum)
	_actor(drummer, _tick_column, {"index": 0, "count": count + 1, "gap": 0.75, "speed": 0.34, "step_rate": 8.0})
	for i in count:
		var look: Array = looks[i]
		var giant := PropKit.model("higante_%d" % i, [
			PropKit.pt(look[0], ShapeKit.cone(0.17, 0.4, 16), Vector3(0.0, 0.2, 0.0)),
			PropKit.pt(look[1], ShapeKit.torus(0.12, 0.16, 16, 4), Vector3(0.0, 0.08, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt(look[1], ShapeKit.torus(0.06, 0.09, 14, 4), Vector3(0.0, 0.3, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt(look[0], ShapeKit.capsule(0.06, 0.16, 10), Vector3(0.0, 0.38, 0.0)),
			PropKit.pt("c8946a", ShapeKit.capsule(0.022, 0.2, 6), Vector3(0.09, 0.32, -0.01), Vector3(0.0, 0.0, -0.9)),
			PropKit.pt("c8946a", ShapeKit.capsule(0.022, 0.2, 6), Vector3(-0.09, 0.32, -0.01), Vector3(0.0, 0.0, 0.9)),
			PropKit.pt("e8b890", ShapeKit.sphere(0.14, -1.0, 16), Vector3(0.0, 0.58, 0.0)),
			PropKit.pt(look[2], ShapeKit.sphere(0.145, 0.13, 14), Vector3(0.0, 0.64, 0.025), Vector3.ZERO, 0.0),
			PropKit.pt("ffffff", ShapeKit.sphere(0.03), Vector3(0.05, 0.6, -0.12), Vector3.ZERO, 0.0),
			PropKit.pt("ffffff", ShapeKit.sphere(0.03), Vector3(-0.05, 0.6, -0.12), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.016), Vector3(0.05, 0.6, -0.145), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.016), Vector3(-0.05, 0.6, -0.145), Vector3.ZERO, 0.0),
			PropKit.pt("ff6f6f", ShapeKit.sphere(0.024), Vector3(0.085, 0.545, -0.11), Vector3.ZERO, 0.0),
			PropKit.pt("ff6f6f", ShapeKit.sphere(0.024), Vector3(-0.085, 0.545, -0.11), Vector3.ZERO, 0.0),
			PropKit.pt("c8341c", ShapeKit.capsule(0.012, 0.07, 6), Vector3(0.0, 0.53, -0.135), Vector3(0.0, 0.0, PI * 0.5), 0.0),
			PropKit.pt("e8c890", ShapeKit.cylinder(0.22, 0.22, 0.02, 20), Vector3(0.0, 0.73, 0.0)),
			PropKit.pt("e8c890", ShapeKit.cone(0.13, 0.1, 16), Vector3(0.0, 0.79, 0.0)),
			PropKit.pt(look[1], ShapeKit.torus(0.12, 0.14, 16, 3), Vector3(0.0, 0.75, 0.0), Vector3.ZERO, 0.0),
		])
		var holder := Node3D.new()
		giant.scale = Vector3.ONE * 0.95
		holder.add_child(giant)
		_actor(holder, _tick_waddle, {"index": i + 1, "count": count + 1, "gap": 0.75, "speed": 0.34, "step_rate": 5.0, "waddle": 0.12})
	var confetti := FxTextures.particles("square", false, _scaled(24), 1.4, 0.06)
	confetti.local_coords = false
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	confetti.emission_sphere_radius = 0.2
	confetti.direction = Vector3.UP
	confetti.spread = 40.0
	confetti.initial_velocity_min = 1.0
	confetti.initial_velocity_max = 1.6
	confetti.gravity = Vector3(0.0, -2.0, 0.0)
	confetti.color_initial_ramp = FxTextures.rainbow()
	confetti.angular_velocity_min = -400.0
	confetti.angular_velocity_max = 400.0
	confetti.position = Vector3(0.0, 0.5, 0.0)
	confetti.emitting = true
	drummer.add_child(confetti)
	_fall("square", false, 20, 0.1, [Color.WHITE, Color.WHITE, Color.WHITE], 0.6, Vector3(0.3, 0.0, 0.0), 540.0).color_initial_ramp = FxTextures.rainbow()


# Harvest: turkeys strolling round your rim, pecking as they go, under falling leaves.
func _turkey_stroll() -> void:
	var feather := PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.04, 0.05), Vector2(0.045, 0.15), Vector2(0.0, 0.22), Vector2(-0.045, 0.15), Vector2(-0.04, 0.05)])
	var parts: Array = [
		PropKit.pt("8a5a2a", ShapeKit.sphere(0.15, 0.24, 14), Vector3(0.0, 0.2, 0.02)),
		PropKit.pt("6a4020", ShapeKit.sphere(0.1, 0.12, 10), Vector3(0.0, 0.2, 0.08), Vector3.ZERO, 0.0),
		PropKit.pt("ffb020", ShapeKit.cylinder(0.012, 0.012, 0.1, 6), Vector3(0.05, 0.05, 0.0), Vector3.ZERO, 0.006),
		PropKit.pt("ffb020", ShapeKit.cylinder(0.012, 0.012, 0.1, 6), Vector3(-0.05, 0.05, 0.0), Vector3.ZERO, 0.006),
	]
	var colors := ["c8341c", "ff8a1f", "ffcf3f", "8a5a2a", "ffcf3f", "ff8a1f", "c8341c"]
	for k in colors.size():
		var a := lerpf(-1.25, 1.25, k / 6.0)
		parts.append(PropKit.pt(colors[k], ShapeKit.prism(feather, 0.018, 0.0), Vector3(sin(a) * 0.12, 0.22 + cos(a) * 0.12, 0.14 + 0.004 * k), Vector3(0.0, 0.0, -a), 0.01))
	var count := 2 if reduced else 4
	for i in count:
		var holder := Node3D.new()
		holder.add_child(PropKit.model("stroll_turkey", parts))
		var neck := Node3D.new()
		neck.position = Vector3(0.0, 0.27, -0.08)
		holder.add_child(neck)
		neck.add_child(PropKit.model("stroll_turkey_head", [
			PropKit.pt("a87048", ShapeKit.capsule(0.04, 0.16, 8), Vector3(0.0, 0.06, -0.02), Vector3(-0.3, 0.0, 0.0)),
			PropKit.pt("e8d0c0", ShapeKit.sphere(0.055), Vector3(0.0, 0.15, -0.05)),
			PropKit.pt("ffcf3f", ShapeKit.cone(0.022, 0.06, 6), Vector3(0.0, 0.15, -0.12), Vector3(-PI / 2.0, 0.0, 0.0), 0.006),
			PropKit.pt("e8344e", ShapeKit.capsule(0.016, 0.07, 6), Vector3(0.0, 0.1, -0.1), Vector3.ZERO, 0.006),
			PropKit.pt("1d1736", ShapeKit.sphere(0.012), Vector3(0.03, 0.17, -0.09), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.012), Vector3(-0.03, 0.17, -0.09), Vector3.ZERO, 0.0),
		]))
		_actor(holder, _tick_turkey, {"index": i, "count": count, "gap": 0.75, "speed": 0.3, "step_rate": 7.0, "neck": neck})
	_fall("leaf", false, 18, 0.26, [Color("ffc93c"), Color("ff8a1f"), Color("d6401c")], 0.55, Vector3(0.6, 0.0, 0.0), 240.0)


func _tick_turkey(actor: Dictionary, t: float, delta: float) -> void:
	_tick_column(actor, t, delta)
	var k := fposmod(t * 0.9 + float(actor["index"]) * 1.3, 2.0)
	(actor["neck"] as Node3D).rotation.x = (sin((k - 1.4) / 0.6 * PI) * 0.9) if k > 1.4 else 0.0


# --- World Cultures ambiences (WorldCultures) --------------------------------------------------------

## A folded paper crane circling over the half: a faceted body, a pointed neck and tail and two
## wings that flap slowly, in one of four papers.
func _paper_crane(i: int) -> void:
	var papers := [["ff8fb8", "ffc2d8"], ["e0442e", "ff8a6a"], ["fff4e6", "e8dccb"], ["e8b43a", "ffe08a"]]
	var paper: Array = papers[i % papers.size()]
	var body := [
		PropKit.pt(paper[0], ShapeKit.prism(PackedVector2Array([Vector2(-0.16, 0.0), Vector2(0.0, 0.05), Vector2(0.16, 0.0), Vector2(0.0, -0.035)]), 0.07, 0.004), Vector3.ZERO),
		PropKit.pt(paper[1], ShapeKit.prism(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.27, 0.16), Vector2(0.25, 0.17), Vector2(0.12, 0.03)]), 0.02, 0.003), Vector3.ZERO),
		PropKit.pt(paper[0], ShapeKit.prism(PackedVector2Array([Vector2(0.25, 0.17), Vector2(0.32, 0.13), Vector2(0.27, 0.15)]), 0.02, 0.003), Vector3.ZERO),
		PropKit.pt(paper[1], ShapeKit.prism(PackedVector2Array([Vector2(-0.1, 0.0), Vector2(-0.28, 0.12), Vector2(-0.12, 0.03)]), 0.02, 0.003), Vector3.ZERO),
	]
	# Built along x (head at +x), then turned so it flies nose first.
	var wing_poly := PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.0, 0.08), Vector2(-0.26, 0.02)])
	var wing := [PropKit.pt(paper[1], ShapeKit.prism(wing_poly, 0.008, 0.002), Vector3.ZERO, Vector3(-PI / 2.0, 0.0, PI / 2.0), 0.01)]
	var holder := Node3D.new()
	var parts := _winged("paper_crane_%d" % (i % papers.size()), body, wing, 0.03)
	var root: Node3D = parts["root"]
	root.rotation.y = PI / 2.0
	holder.add_child(root)
	holder.scale = Vector3.ONE * 1.5
	var center := Vector3(randf_range(-1.2, 1.2), randf_range(2.2, 2.9), randf_range(1.4, 2.6))
	_actor(holder, _tick_crane, {"left": parts["left"], "right": parts["right"], "center": center, "phase": i * TAU / 5.0 + randf() * 0.5,
		"radius": randf_range(2.0, 3.2), "speed": randf_range(0.35, 0.5) * (1.0 if i % 2 == 0 else -1.0)})


func _tick_crane(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var c: Vector3 = actor["center"]
	var r: float = actor["radius"]
	var speed: float = actor["speed"]
	var a: float = t * speed + float(actor["phase"])
	var pos := c + Vector3(cos(a) * r, sin(t * 1.3 + float(actor["phase"])) * 0.25, sin(a) * r * 0.55)
	var b := a + 0.05 * signf(speed)
	var ahead := c + Vector3(cos(b) * r, pos.y - c.y, sin(b) * r * 0.55)
	node.position = pos
	_face_along(node, ahead - pos, 0.4)
	_flap(actor, t, 5.0, 0.7)


## Carnaval Plumes: feathers in carnival colours drifting down and spinning, a twinkle of glitter
## and a confetti cannon now and then.
func _carnaval_plumes() -> void:
	var plumes := _fall("dot", false, 26, 0.42, [Color.WHITE, Color.WHITE, Color.WHITE], 0.35, Vector3(0.5, 0.0, 0.0), 140.0)
	plumes.material_override = FxSprites.particle_material("feather")
	plumes.color_initial_ramp = FxTextures.gradient([Color("ff3d8a"), Color("ffcf1f"), Color("12a05a"), Color("1f6fd8"), Color("ff8a1f"), Color("b04aff")], false)
	_twinkle(26, 0.18, [Color("ffffff"), Color("ffe58a"), Color("ff9ed6")], Vector3(0.0, 2.2, 2.0), Vector3(HALF_X, 1.2, 2.2))
	_every(Vector2(2.6, 4.6), _confetti_cannon)


## Troika Bells: a sleigh drawn by three horses running laps of the rim, its bell arch jingling.
func _troika() -> void:
	var parts: Array = []
	var hides := ["f4ece0", "8a5a3a", "f4ece0"]
	for k in 3:
		var x := (k - 1) * 0.1
		var hide: String = hides[k]
		parts.append(PropKit.pt(hide, ShapeKit.capsule(0.035, 0.16, 10), Vector3(x, 0.12, -0.26), Vector3(PI / 2.0, 0.0, 0.0)))
		for z: float in [-0.31, -0.21]:
			for sx: float in [-0.018, 0.018]:
				parts.append(PropKit.pt(hide, ShapeKit.cylinder(0.008, 0.009, 0.1, 5), Vector3(x + sx, 0.05, z), Vector3.ZERO, 0.008))
		parts.append(PropKit.pt(hide, ShapeKit.capsule(0.018, 0.09, 8), Vector3(x, 0.17, -0.33), Vector3(0.7, 0.0, 0.0)))
		parts.append(PropKit.pt(hide, ShapeKit.box(Vector3(0.03, 0.03, 0.06), 0.008, 0.003), Vector3(x, 0.2, -0.37), Vector3(0.4, 0.0, 0.0)))
		parts.append(PropKit.pt("3a2a22", ShapeKit.box(Vector3(0.008, 0.03, 0.07), 0.003, 0.001), Vector3(x, 0.19, -0.32), Vector3(0.7, 0.0, 0.0), 0.0))
		parts.append(PropKit.pt("d8342c" if k == 1 else "2f6bd8", ShapeKit.box(Vector3(0.06, 0.02, 0.07), 0.005, 0.002), Vector3(x, 0.155, -0.26), Vector3.ZERO, 0.006))
	parts.append(PropKit.pt("d8342c", ShapeKit.torus(0.05, 0.065, 16, 4), Vector3(0.0, 0.2, -0.24), Vector3(0.0, 0.0, 0.0), 0.006))
	parts.append(PropKit.pt("f0b830|g0.5", ShapeKit.sphere(0.016, -1.0, 8), Vector3(0.0, 0.265, -0.24)))
	# The sleigh: a red body with a curled front and gold runners.
	parts.append(PropKit.pt("d8342c", ShapeKit.box(Vector3(0.16, 0.07, 0.15), 0.02, 0.008), Vector3(0.0, 0.09, -0.03)))
	parts.append(PropKit.pt("f0b830", ShapeKit.box(Vector3(0.17, 0.015, 0.16), 0.006, 0.002), Vector3(0.0, 0.13, -0.03), Vector3.ZERO, 0.006))
	parts.append(PropKit.pt("d8342c", ShapeKit.box(Vector3(0.16, 0.08, 0.04), 0.015, 0.006), Vector3(0.0, 0.14, 0.04)))
	for sx: float in [-0.07, 0.07]:
		parts.append(PropKit.pt("f0b830", ShapeKit.box(Vector3(0.012, 0.012, 0.22), 0.004, 0.001), Vector3(sx, 0.025, -0.03), Vector3.ZERO, 0.006))
		parts.append(PropKit.pt("f0b830", ShapeKit.torus(0.02, 0.03, 10, 3), Vector3(sx, 0.05, -0.14), Vector3(0.0, 0.0, PI / 2.0), 0.0))
	for i in (1 if reduced else 2):
		var holder := Node3D.new()
		var sleigh := PropKit.model("troika", parts)
		sleigh.scale = Vector3.ONE * (1.0 / PEOPLE_SCALE) * 1.25
		holder.add_child(sleigh)
		_actor(holder, _tick_troika, {"offset": i * 10.5, "speed": 1.0, "lap": -1})


func _tick_troika(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var span := length + 2.0
	var run := t * float(actor["speed"]) + float(actor["offset"])
	var along := fposmod(run, span) - 1.0
	_place_on_rim(node, along, true, t * 14.0)
	var lap := floori(run / span)
	if node.visible and along > length * 0.4 and int(actor["lap"]) != lap:
		actor["lap"] = lap
		_pop_word("DING DING!", Color("f0b830"), node.position + Vector3(0.0, 0.8, 0.0))


## Wau Kites: moon kites on long strings from the rim, swaying in the wind (the kite tick of the
## Saranggola Kites), with hibiscus petals blowing across.
func _wau_kites() -> void:
	var looks := [["1d3a8a", "ffcf3f", "e8243e", "fff6e4"], ["8a1a2e", "3ac8b8", "ffcf3f", "fff6e4"], ["1f6a3a", "ff8a1f", "ffcf3f", "e8243e"]]
	for i in (2 if reduced else 3):
		var look: Array = looks[i]
		var parts: Array = []
		for k in 4:
			parts.append(PropKit.pt(look[k], ShapeKit.prism(WorldProps.wau_outline(0.3 * (1.0 - k * 0.2)), 0.012, 0.003), Vector3(0.0, 0.0, 0.006 * k), Vector3.ZERO, 0.01 if k == 0 else 0.0))
		parts.append(PropKit.pt("c8a070", ShapeKit.cylinder(0.006, 0.006, 0.5, 4), Vector3(0.0, 0.04, -0.006), Vector3.ZERO, 0.0))
		var kite := PropKit.model("wau_%d" % i, parts)
		var anchor := Vector3([-3.8, 0.6, 3.8][i], RIM_Y, RIM_Z)
		var home := Vector3([-3.2, 0.3, 3.3][i], [2.6, 3.0, 2.7][i], [2.4, 3.0, 2.2][i])
		var tail: Array = []
		for k in 5:
			var bow := PropKit.model("wau_tail_" + look[2], [PropKit.pt(look[2], ShapeKit.prism(PackedVector2Array([Vector2(0.0, 0.04), Vector2(0.03, -0.04), Vector2(-0.03, -0.04)]), 0.01, 0.0),
				Vector3.ZERO, Vector3.ZERO, 0.008)])
			bow.scale = Vector3.ONE * 1.3
			add_child(bow)
			tail.append(bow)
		var line := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.008
		cyl.bottom_radius = 0.008
		cyl.height = 1.0
		cyl.radial_segments = 4
		cyl.rings = 1
		line.mesh = cyl
		line.material_override = PropKit.material("f6efe0")
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		kite.scale = Vector3.ONE * 1.3
		_actor(kite, _tick_kite, {"home": home, "anchor": anchor, "tail": tail, "line": line, "phase": i * 2.2})
	var petals := _fall("petal", false, 24, 0.24, [Color("ff6a7a"), Color("e8243e"), Color("c81a30")], 0.6, Vector3(2.0, 0.0, 0.0), 260.0)
	petals.position.x -= 2.0


## Festival of Lights: clay lamps all along the rim, each with a flickering flame, golden sparks
## rising and marigold petals falling.
func _diya_lights() -> void:
	var diya := [PropKit.pt("b8583a", ShapeKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.012), Vector2(0.075, 0.045), Vector2(0.0, 0.04)]), 10), Vector3.ZERO),
		PropKit.pt("ffe08a|g0.5", ShapeKit.torus(0.05, 0.075, 12, 3), Vector3(0.0, 0.044, 0.0), Vector3.ZERO, 0.0)]
	var spots: Array = []
	var length := _rim_length()
	for k in (10 if reduced else 16):
		spots.append(length * (k + 0.5) / (10 if reduced else 16))
	for along: float in spots:
		var holder := Node3D.new()
		holder.add_child(PropKit.model("diya", diya))
		var flame := PropKit.model("diya_flame", [PropKit.pt("ffcf3f|g2.2", ShapeKit.sphere(0.022, 0.07, 8), Vector3(0.0, 0.08, 0.0), Vector3.ZERO, 0.0)])
		holder.add_child(flame)
		_place_on_rim(holder, along, true, 0.0)
		holder.scale = Vector3.ONE * 2.4
		_actor(holder, _tick_flame, {"phase": along, "flame": flame})
	# A garland of marigolds and little glowing lamps strung across the half.
	var garland: Array = []
	var count := 25
	var prev := Vector3.ZERO
	for i in count:
		var x := lerpf(-HALF_X - 0.5, HALF_X + 0.5, i / float(count - 1))
		var at := Vector3(x, _sag(x) - 0.1, 2.2)
		if i > 0:
			garland.append(PropKit.pt("6a4a2a", ShapeKit.cylinder(0.008, 0.008, (at - prev).length(), 4), (at + prev) * 0.5,
				Vector3(0, 0, atan2(at.y - prev.y, at.x - prev.x) - PI / 2.0), 0.0))
		if i % 2 == 0:
			garland.append(PropKit.pt("ffcf3f|g1.8" if i % 4 == 0 else "ff9a3a|g1.5", ShapeKit.sphere(0.065, 0.09, 8), at - Vector3(0, 0.06, 0), Vector3.ZERO, 0.0))
		else:
			garland.append(PropKit.pt("ff8a1f" if i % 3 else "ffc81f", ShapeKit.sphere(0.085, -1.0, 8), at, Vector3.ZERO, 0.01))
		prev = at
	add_child(PropKit.model("diya_garland", garland))
	_rising("sparkle", 22, 0.16, [Color("fff6c8"), Color("ffcf3f"), Color("ff8a1f")], 0.45, 120.0)
	var petals := _fall("petal", false, 22, 0.2, [Color("ffb020"), Color("ff8a1f"), Color("ffc81f")], 0.5, Vector3(0.4, 0.0, 0.0), 220.0)
	petals.position.y = 4.0


func _tick_flame(actor: Dictionary, t: float, _delta: float) -> void:
	var f := 1.0 + 0.18 * sin(t * 11.0 + float(actor["phase"])) * sin(t * 4.1 + 1.0)
	(actor["flame"] as Node3D).scale = Vector3(2.0 - f, f, 2.0 - f)


## Papel Picado: rows of cut-paper banners across the half, each flag fluttering, with marigold
## petals falling.
func _papel_picado() -> void:
	var colours := ["ff3d8a", "ff8a1f", "ffd23f", "27c98f", "2f8ae8", "9a4ad6"]
	for row in 2:
		var z := 1.0 + row * 2.0
		var cord := []
		for i in 10:
			var x0 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, i / 10.0)
			var x1 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, (i + 1) / 10.0)
			var a := Vector3(x0, _sag(x0), z)
			var b := Vector3(x1, _sag(x1), z)
			cord.append(PropKit.pt("6a4a2a", ShapeKit.cylinder(0.008, 0.008, (b - a).length(), 4), (a + b) * 0.5, Vector3(0, 0, atan2(b.y - a.y, b.x - a.x) - PI / 2.0), 0.0))
		add_child(PropKit.model("papel_cord_%d" % row, cord))
		for i in 8:
			var x := lerpf(-4.0, 4.0, i / 7.0) + (0.3 if row == 1 else 0.0)
			var colour: String = colours[(i + row * 3) % colours.size()]
			var flag := PropKit.model("papel_flag_" + colour, [
				PropKit.pt(colour, ShapeKit.box(Vector3(0.42, 0.52, 0.01), 0.01, 0.002), Vector3(0, -0.28, 0), Vector3.ZERO, 0.006),
				PropKit.pt("fff8ec", ShapeKit.box(Vector3(0.08, 0.08, 0.016), 0.006, 0.001), Vector3(0, -0.22, 0), Vector3(0, 0, PI / 4.0), 0.0),
				PropKit.pt("fff8ec", ShapeKit.box(Vector3(0.3, 0.03, 0.016), 0.004, 0.001), Vector3(0, -0.44, 0), Vector3.ZERO, 0.0),
				PropKit.pt("fff8ec", ShapeKit.box(Vector3(0.03, 0.03, 0.016), 0.004, 0.001), Vector3(-0.12, -0.12, 0), Vector3.ZERO, 0.0),
				PropKit.pt("fff8ec", ShapeKit.box(Vector3(0.03, 0.03, 0.016), 0.004, 0.001), Vector3(0.12, -0.12, 0), Vector3.ZERO, 0.0),
			])
			flag.position = Vector3(x, _sag(x), z)
			_actor(flag, _tick_pennant, {"phase": i * 0.9 + row * 1.7})
	var petals := _fall("petal", false, 26, 0.22, [Color("ffb020"), Color("ff8a1f"), Color("ffc81f")], 0.5, Vector3(0.4, 0.0, 0.0), 220.0)
	petals.position.y = 4.0


func _tick_krathong(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, 0.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (1.5 / PEOPLE_SCALE)
	node.position.y += 0.03 * sin(t * 1.5 + float(actor["offset"]))


## A sky lantern rising from low over the half to high above it, swaying, then starting again.
func _tick_sky_lantern(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var u := fposmod(t * 0.07 + float(actor["phase"]) * 0.17, 1.0)
	node.position = Vector3(float(actor["x"]) + sin(t * 0.6 + float(actor["phase"])) * 0.3, 1.2 + u * 3.6, float(actor["z"]))
	node.scale = Vector3.ONE * (1.3 * clampf(minf(u, 1.0 - u) * 6.0, 0.0, 1.0))


## Lantern Town: a bamboo pole at each corner of the half, hung with silk lanterns that sway, and
## fireflies.
func _lantern_town() -> void:
	var colours := ["ff4a3a", "ffc83a", "4ad87a", "4a8aff", "b85aff", "ff6ab8"]
	var spots := [Vector2(-RIM_X - 0.35, 0.6), Vector2(RIM_X + 0.35, 0.6), Vector2(-RIM_X - 0.35, RIM_Z + 0.1), Vector2(RIM_X + 0.35, RIM_Z + 0.1)]
	for n in spots.size():
		var at: Vector2 = spots[n]
		add_child(PropKit.model("lantern_pole", [PropKit.pt("7ab84a", ShapeKit.cylinder(0.04, 0.05, 3.2, 6), Vector3(at.x, Board3D.GROUND_Y + 1.6, at.y)),
			PropKit.pt("7ab84a", ShapeKit.cylinder(0.03, 0.03, 0.8, 6), Vector3(at.x * 0.93, 2.85 + Board3D.GROUND_Y, at.y), Vector3(0, 0, PI / 2.0))]))
		for k in 2:
			var colour: String = colours[(n * 2 + k) % colours.size()]
			var lantern := PropKit.model("silk_lantern_" + colour, [
				PropKit.pt("1d1736", ShapeKit.cylinder(0.004, 0.004, 0.1, 4), Vector3(0, -0.05, 0), Vector3.ZERO, 0.0),
				PropKit.pt("e8b43a", ShapeKit.cylinder(0.05, 0.05, 0.03, 10), Vector3(0, -0.11, 0)),
				PropKit.pt(colour + "|g0.9", ShapeKit.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.12, 0.06), Vector2(0.14, 0.14), Vector2(0.12, 0.22), Vector2(0.05, 0.28)]), 8),
					Vector3(0, -0.41, 0)),
				PropKit.pt("e8b43a", ShapeKit.cylinder(0.05, 0.05, 0.03, 10), Vector3(0, -0.42, 0)),
				PropKit.pt(colour, ShapeKit.cylinder(0.006, 0.03, 0.14, 6), Vector3(0, -0.52, 0), Vector3.ZERO, 0.0),
			])
			lantern.position = Vector3(at.x * (0.88 + k * 0.06), 2.85 + Board3D.GROUND_Y, at.y)
			lantern.scale = Vector3.ONE * 1.3
			_actor(lantern, _tick_hanging, {"phase": n * 1.3 + k, "amount": 0.08})
	# A string of little lanterns across the half between the far poles.
	var cord: Array = []
	var prev := Vector3.ZERO
	for i in 19:
		var x := lerpf(-RIM_X - 0.35, RIM_X + 0.35, i / 18.0)
		var at := Vector3(x, _sag(x) - 0.2, 0.6)
		if i > 0:
			cord.append(PropKit.pt("3a2a22", ShapeKit.cylinder(0.008, 0.008, (at - prev).length(), 4), (at + prev) * 0.5,
				Vector3(0, 0, atan2(at.y - prev.y, at.x - prev.x) - PI / 2.0), 0.0))
		if i % 2 == 1:
			cord.append(PropKit.pt(colours[(i / 2) % colours.size()] + "|g1.0", ShapeKit.lathe(PackedVector2Array([Vector2(0.04, 0.0), Vector2(0.1, 0.05),
				Vector2(0.11, 0.11), Vector2(0.1, 0.17), Vector2(0.04, 0.22)]), 8), at - Vector3(0, 0.3, 0), Vector3.ZERO, 0.01))
			cord.append(PropKit.pt("e8b43a", ShapeKit.cylinder(0.04, 0.04, 0.02, 8), at - Vector3(0, 0.07, 0), Vector3.ZERO, 0.0))
		prev = at
	add_child(PropKit.model("lantern_string", cord))
	_fireflies()


## Gondola Glide: striped mooring poles at the corners of your half and two little gondolas gliding
## round its edges, with sun glints on the water.
func _gondola_glide() -> void:
	var spots := [Vector2(-RIM_X - 0.35, 0.5), Vector2(RIM_X + 0.35, 0.5), Vector2(-RIM_X - 0.35, RIM_Z + 0.2), Vector2(RIM_X + 0.35, RIM_Z + 0.2)]
	var poles: Array = []
	for n in spots.size():
		var at: Vector2 = spots[n]
		var stripe := "2a4ab0" if n % 2 == 0 else "c8302a"
		poles.append(PropKit.pt("fbf6ea", ShapeKit.cylinder(0.05, 0.055, 2.2, 10), Vector3(at.x, Board3D.GROUND_Y + 1.1, at.y)))
		for k in 4:
			poles.append(PropKit.pt(stripe, ShapeKit.cylinder(0.058, 0.058, 0.22, 10), Vector3(at.x, Board3D.GROUND_Y + 0.45 + k * 0.45, at.y), Vector3.ZERO, 0.0))
		poles.append(PropKit.pt("e8b43a", ShapeKit.sphere(0.09, -1.0, 10), Vector3(at.x, Board3D.GROUND_Y + 2.25, at.y)))
	add_child(PropKit.model("gondola_poles", poles))
	var boat := [
		ShapeKit.part("1d1a22", ShapeKit.lathe(PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.018, -0.17), Vector2(0.034, -0.08), Vector2(0.036, 0.03), Vector2(0.026, 0.13),
			Vector2(0.012, 0.19), Vector2(0.0, 0.21)]), 12), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.6)), Vector3(0, 0.02, 0)), 0.014),
		PropKit.pt("1d1a22", ShapeKit.cylinder(0.008, 0.011, 0.07, 6), Vector3(0, 0.05, -0.21), Vector3(-0.6, 0, 0), 0.01),
		PropKit.pt("dfe4ee", ShapeKit.box(Vector3(0.006, 0.06, 0.03), 0.004, 0.001), Vector3(0, 0.1, -0.235), Vector3.ZERO, 0.006),
		PropKit.pt("1d1a22", ShapeKit.cylinder(0.006, 0.01, 0.06, 6), Vector3(0, 0.045, 0.2), Vector3(0.5, 0, 0), 0.01),
		PropKit.pt("b8182a", ShapeKit.box(Vector3(0.04, 0.02, 0.07), 0.006, 0.002), Vector3(0, 0.045, 0.03), Vector3.ZERO, 0.008),
		# The gondolier at the stern in a striped shirt and straw hat, leaning on the long oar.
		PropKit.pt("1d1a22", ShapeKit.capsule(0.012, 0.05, 8), Vector3(0, 0.07, 0.13), Vector3.ZERO, 0.006),
		PropKit.pt("fbf6ea", ShapeKit.cylinder(0.015, 0.017, 0.042, 10), Vector3(0, 0.108, 0.13), Vector3.ZERO, 0.006),
		PropKit.pt("2a4ab0", ShapeKit.cylinder(0.0175, 0.0175, 0.009, 10), Vector3(0, 0.108, 0.13), Vector3.ZERO, 0.0),
		PropKit.pt("e8b48a", ShapeKit.sphere(0.013, -1.0, 10), Vector3(0, 0.142, 0.13), Vector3.ZERO, 0.005),
		PropKit.pt("f0d890", ShapeKit.cylinder(0.023, 0.023, 0.004, 12), Vector3(0, 0.153, 0.13), Vector3.ZERO, 0.004),
		PropKit.pt("f0d890", ShapeKit.cylinder(0.012, 0.013, 0.012, 10), Vector3(0, 0.161, 0.13), Vector3.ZERO, 0.004),
		PropKit.pt("c8302a", ShapeKit.cylinder(0.0135, 0.0135, 0.004, 10), Vector3(0, 0.158, 0.13), Vector3.ZERO, 0.0),
		ShapeKit.part("8a5a30", ShapeKit.cylinder(0.003, 0.003, 0.2, 5), Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0.045, -0.12, 0.12).normalized())), Vector3(0.03, 0.06, 0.19)), 0.004),
	]
	for i in 2:
		var gondola := PropKit.model("glide_gondola_rowed", boat)
		_actor(gondola, _tick_gondola, {"speed": 0.3, "offset": 1.3 + i * 12.0})
	_glints()


func _tick_gondola(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, 0.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.6 / PEOPLE_SCALE)
	node.position.y += 0.025 * sin(t * 1.4 + float(actor["offset"]))
	node.rotation.z = 0.05 * sin(t * 1.1 + float(actor["offset"]))


## Café Lights: iron lamp posts at the corners of your half with strings of warm bulbs swagged
## between them, swaying a little, while lavender petals drift by.
func _cafe_lights() -> void:
	var posts: Array = []
	for z: float in [0.4, 2.6]:
		for side: float in [-1.0, 1.0]:
			var x := side * (RIM_X + 0.35)
			posts.append_array([
				PropKit.pt("2a4a3a", ShapeKit.cylinder(0.045, 0.065, 3.1, 10), Vector3(x, Board3D.GROUND_Y + 1.55, z)),
				PropKit.pt("2a4a3a", ShapeKit.cylinder(0.12, 0.16, 0.3, 10), Vector3(x, Board3D.GROUND_Y + 0.15, z)),
				PropKit.pt("ffe8a8|g1.4", ShapeKit.frustum(4, 0.08, 0.12, 0.22, PI / 4.0), Vector3(x, Board3D.GROUND_Y + 3.2, z)),
				PropKit.pt("2a4a3a", ShapeKit.frustum(4, 0.16, 0.0, 0.12, PI / 4.0), Vector3(x, Board3D.GROUND_Y + 3.37, z)),
			])
	add_child(PropKit.model("cafe_light_posts", posts))
	for row in 2:
		var z := 0.4 + row * 2.2
		var cord: Array = []
		var prev := Vector3.ZERO
		for i in 21:
			var x := lerpf(-RIM_X - 0.35, RIM_X + 0.35, i / 20.0)
			var at := Vector3(x, _sag(x) - 0.2 - row * 0.15, z)
			if i > 0:
				cord.append(PropKit.pt("2a2630", ShapeKit.cylinder(0.008, 0.008, (at - prev).length(), 4), (at + prev) * 0.5,
					Vector3(0, 0, atan2(at.y - prev.y, at.x - prev.x) - PI / 2.0), 0.0))
			if i % 2 == 1:
				cord.append(PropKit.pt("2a2630", ShapeKit.cylinder(0.026, 0.026, 0.06, 6), at - Vector3(0, 0.045, 0), Vector3.ZERO, 0.0))
				cord.append(PropKit.pt("ffc850|g2.4" if (i / 2) % 3 != 1 else "ff9a40|g2.2", ShapeKit.sphere(0.08, 0.12, 10), at - Vector3(0, 0.13, 0), Vector3.ZERO, 0.01))
			prev = at
		var string := PropKit.model("cafe_light_string_%d" % row, cord)
		_actor(string, _tick_swag, {"phase": row * 1.3})
	var petals := _fall("petal", false, 24, 0.16, [Color("b89ae8"), Color("8a6ad0"), Color("e0d0f8")], 0.45, Vector3(0.5, 0.0, 0.0), 200.0)
	petals.position.y = 4.0


func _tick_swag(actor: Dictionary, t: float, _delta: float) -> void:
	(actor["node"] as Node3D).rotation.x = sin(t * 1.1 + float(actor["phase"])) * 0.03


## Feria Lanterns: strings of round paper lanterns, white with coloured spots or coloured with white
## spots, criss-crossing your half and swaying, while orange blossom drifts down.
func _feria_lanterns() -> void:
	var looks := [["fbf6ea", "e8243e"], ["e8243e", "fbf6ea"], ["2fa86a", "fbf6ea"], ["fbf6ea", "2f6ad8"], ["ffd23f", "e8243e"], ["fbf6ea", "2fa86a"]]
	for row in 3:
		var z := 0.5 + row * 1.5
		var cord := []
		for i in 10:
			var x0 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, i / 10.0)
			var x1 := lerpf(-HALF_X - 0.6, HALF_X + 0.6, (i + 1) / 10.0)
			var a := Vector3(x0, _sag(x0) - 0.25, z)
			var b := Vector3(x1, _sag(x1) - 0.25, z)
			cord.append(PropKit.pt("2a2630", ShapeKit.cylinder(0.008, 0.008, (b - a).length(), 4), (a + b) * 0.5, Vector3(0, 0, atan2(b.y - a.y, b.x - a.x) - PI / 2.0), 0.0))
		add_child(PropKit.model("feria_cord_%d" % row, cord))
		for i in 7:
			var x := lerpf(-4.0, 4.0, i / 6.0) + (0.55 if row == 1 else 0.0)
			var look: Array = looks[(i + row * 2) % looks.size()]
			var parts := [PropKit.pt("2a2630", ShapeKit.cylinder(0.004, 0.004, 0.08, 4), Vector3(0, -0.04, 0), Vector3.ZERO, 0.0),
				PropKit.pt(look[0], ShapeKit.sphere(0.17, 0.3, 14), Vector3(0, -0.24, 0), Vector3.ZERO, 0.012),
				PropKit.pt("e8c060", ShapeKit.cylinder(0.05, 0.05, 0.03, 10), Vector3(0, -0.095, 0), Vector3.ZERO, 0.008)]
			for k in 12:
				var lon := TAU * k / 6.0 + (0.5 if k >= 6 else 0.0)
				var lat := -0.35 if k < 6 else 0.3
				parts.append(PropKit.pt(look[1], ShapeKit.sphere(0.034, -1.0, 6), Vector3(cos(lon) * 0.155 * cos(lat), -0.24 + 0.135 * sin(lat), sin(lon) * 0.155 * cos(lat)), Vector3.ZERO, 0.0))
			var lantern := PropKit.model("feria_lantern_%s_%s" % [look[0], look[1]], parts)
			lantern.position = Vector3(x, _sag(x) - 0.25, z)
			lantern.scale = Vector3.ONE * 1.25
			_actor(lantern, _tick_hanging, {"phase": i * 1.1 + row * 0.8, "amount": 0.1})
	var blossom := _fall("petal", false, 22, 0.15, [Color("fffaf0"), Color("fff2d0"), Color("ffe08a")], 0.45, Vector3(0.4, 0.0, 0.0), 200.0)
	blossom.position.y = 4.0


## Cottage Garden: rose bushes at the corners of your half and bumblebees bumbling from one to the
## next, with rose petals on the breeze.
func _cottage_garden() -> void:
	var spots := [Vector2(-RIM_X - 0.45, 0.5), Vector2(RIM_X + 0.45, 0.5), Vector2(-RIM_X - 0.45, RIM_Z + 0.2), Vector2(RIM_X + 0.45, RIM_Z + 0.2)]
	var bushes: Array = []
	for n in spots.size():
		var at: Vector2 = spots[n]
		var base := Vector3(at.x, Board3D.GROUND_Y, at.y)
		for k in 4:
			var ang := TAU * k / 4.0 + n
			bushes.append(PropKit.pt("3a7a3a", ShapeKit.sphere(0.34, 0.5, 10), base + Vector3(cos(ang) * 0.22, 0.42 + (k % 2) * 0.2, sin(ang) * 0.22)))
		for k in 7:
			var ang := TAU * k / 7.0 + n * 0.7
			bushes.append(PropKit.pt("ff7aa0" if (k + n) % 3 != 0 else "d8243e", ShapeKit.sphere(0.1, 0.12, 8), base + Vector3(cos(ang) * 0.4, 0.55 + (k % 3) * 0.15, sin(ang) * 0.4), Vector3.ZERO, 0.01))
	add_child(PropKit.model("cottage_roses", bushes))
	var bee := [
		PropKit.pt("f0c030", ShapeKit.sphere(0.07, 0.09, 10), Vector3.ZERO, Vector3(PI / 2.0, 0.0, 0.0), 0.01),
		PropKit.pt("1d1a22", ShapeKit.torus(0.05, 0.072, 10, 4), Vector3(0, 0, 0.012), Vector3(PI / 2.0, 0.0, 0.0), 0.0),
		PropKit.pt("1d1a22", ShapeKit.sphere(0.04, -1.0, 8), Vector3(0, 0.01, -0.07), Vector3.ZERO, 0.008),
		PropKit.pt("e8f4ff|a0.7", ShapeKit.sphere(0.05, 0.016, 8), Vector3(0.045, 0.06, 0.0), Vector3(0, 0, 0.4), 0.006),
		PropKit.pt("e8f4ff|a0.7", ShapeKit.sphere(0.05, 0.016, 8), Vector3(-0.045, 0.06, 0.0), Vector3(0, 0, -0.4), 0.006),
	]
	for i in 4:
		var node := PropKit.model("bumblebee", bee)
		node.scale = Vector3.ONE * 2.4
		var from: Vector2 = spots[i]
		var to: Vector2 = spots[(i + 1) % spots.size()]
		_actor(node, _tick_bumblebee, {"from": Vector3(from.x, 1.0, from.y), "to": Vector3(to.x, 1.0, to.y), "phase": i * 1.7})
	var petals := _fall("petal", false, 22, 0.17, [Color("ffb0c8"), Color("ff7aa0"), Color("d8243e")], 0.45, Vector3(0.5, 0.0, 0.0), 220.0)
	petals.position.y = 4.0


func _tick_bumblebee(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	# Out to a bush and back in a lazy loop, with a bumbling wobble.
	var u := 0.5 - 0.5 * cos(t * 0.45 + ph)
	var from: Vector3 = actor["from"]
	var to: Vector3 = actor["to"]
	var pos := from.lerp(to, u) + Vector3(sin(t * 1.7 + ph) * 0.5, 0.35 * sin(t * 2.3 + ph) + 0.6 * sin(u * PI), cos(t * 1.3 + ph) * 0.5)
	var ahead := from.lerp(to, minf(u + 0.01, 1.0))
	node.position = pos
	node.rotation = Vector3(0.0, atan2(ahead.x - pos.x, ahead.z - pos.z), sin(t * 9.0 + ph) * 0.15)


## Toy Railway: a wind-up steam engine runs round the rim of your half puffing smoke, with a wagon of
## logs and a wagon of toy blocks behind it.
func _toy_railway() -> void:
	var wheels := func(parts: Array, length: float) -> void:
		for z: float in [-length * 0.3, length * 0.3]:
			for x: float in [-0.1, 0.1]:
				parts.append(PropKit.pt("2a2630", ShapeKit.cylinder(0.055, 0.055, 0.03, 12), Vector3(x, 0.055, z), Vector3(0, 0, PI / 2.0), 0.01))
				parts.append(PropKit.pt("e8b43a", ShapeKit.cylinder(0.02, 0.02, 0.035, 8), Vector3(x, 0.055, z), Vector3(0, 0, PI / 2.0), 0.0))
	var engine := [
		PropKit.pt("2a2630", ShapeKit.box(Vector3(0.2, 0.04, 0.42), 0.01, 0.004), Vector3(0, 0.08, 0)),
		PropKit.pt("2a6a3a", ShapeKit.cylinder(0.075, 0.075, 0.24, 14), Vector3(0, 0.17, -0.06), Vector3(PI / 2.0, 0, 0)),
		PropKit.pt("e8b43a", ShapeKit.torus(0.07, 0.082, 14, 4), Vector3(0, 0.17, -0.12), Vector3(PI / 2.0, 0, 0), 0.0),
		PropKit.pt("e8b43a", ShapeKit.torus(0.07, 0.082, 14, 4), Vector3(0, 0.17, 0.0), Vector3(PI / 2.0, 0, 0), 0.0),
		PropKit.pt("2a2630", ShapeKit.cylinder(0.045, 0.03, 0.1, 10), Vector3(0, 0.29, -0.14)),
		PropKit.pt("c8302a", ShapeKit.box(Vector3(0.19, 0.17, 0.13), 0.01, 0.004), Vector3(0, 0.185, 0.12)),
		PropKit.pt("2a2630", ShapeKit.box(Vector3(0.22, 0.025, 0.16), 0.008, 0.002), Vector3(0, 0.28, 0.12)),
		PropKit.pt("fff0b0", ShapeKit.box(Vector3(0.06, 0.06, 0.135), 0.008, 0.002), Vector3(-0.07, 0.2, 0.12), Vector3.ZERO, 0.0),
		PropKit.pt("fff0b0", ShapeKit.box(Vector3(0.06, 0.06, 0.135), 0.008, 0.002), Vector3(0.07, 0.2, 0.12), Vector3.ZERO, 0.0),
		PropKit.pt("e8b43a", ShapeKit.sphere(0.035, -1.0, 10), Vector3(0, 0.25, -0.02)),
		PropKit.pt("c8302a", ShapeKit.cylinder(0.0, 0.1, 0.08, 4), Vector3(0, 0.07, -0.23), Vector3(-PI / 2.0, 0, 0)),
	]
	wheels.call(engine, 0.42)
	var logs := [PropKit.pt("2a5ab0", ShapeKit.box(Vector3(0.2, 0.09, 0.32), 0.01, 0.004), Vector3(0, 0.12, 0))]
	for k in 3:
		logs.append(PropKit.pt("8a5a34", ShapeKit.cylinder(0.035, 0.035, 0.3, 8), Vector3(-0.05 + k * 0.05, 0.19 + (k % 2) * 0.03, 0), Vector3(PI / 2.0, 0, 0)))
	wheels.call(logs, 0.32)
	var blocks := [PropKit.pt("f0c030", ShapeKit.box(Vector3(0.2, 0.09, 0.32), 0.01, 0.004), Vector3(0, 0.12, 0))]
	var colours := ["c8302a", "2a5ab0", "2a8a4a", "ff8a2a"]
	for k in 4:
		blocks.append(PropKit.pt(colours[k], ShapeKit.box(Vector3(0.07, 0.07, 0.07), 0.01, 0.004), Vector3(-0.045 + (k % 2) * 0.09, 0.2, -0.07 + (k / 2) * 0.12), Vector3(0, k * 0.4, 0)))
	wheels.call(blocks, 0.32)
	var cars := [["toy_engine", engine, 0.0], ["toy_wagon_logs", logs, 0.78], ["toy_wagon_blocks", blocks, 1.46]]
	for car: Array in cars:
		var node := PropKit.model(car[0], car[1])
		var actor := _actor(node, _tick_train, {"speed": 0.5, "offset": -1.6 - float(car[2])})
		if car[0] == "toy_engine":
			var smoke := FxTextures.particles("puff", false, _scaled(14), 1.4, 0.22)
			smoke.local_coords = false
			smoke.position = Vector3(0, 0.36, -0.14)
			smoke.direction = Vector3.UP
			smoke.spread = 20.0
			smoke.initial_velocity_min = 0.4
			smoke.initial_velocity_max = 0.7
			smoke.gravity = Vector3(0, 0.3, 0)
			smoke.color_ramp = FxTextures.gradient([Color(1, 1, 1, 0.85), Color("e8e4e0", 0.6), Color("d8d4d0", 0.0)])
			smoke.emitting = true
			node.add_child(smoke)
			actor["smoke"] = smoke


func _tick_train(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 3.0) - 1.5
	_place_on_rim(node, along, true, 0.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (1.7 / PEOPLE_SCALE)
	node.position.y += 0.008 * sin(t * 18.0)
	if actor.has("smoke"):
		(actor["smoke"] as CPUParticles3D).emitting = node.visible


## Windmill Breeze: little windmills at the corners of your half turning their sails, with tulip
## petals in every colour blowing across.
func _windmill_breeze() -> void:
	var spots := [Vector2(-RIM_X - 0.5, 0.4), Vector2(RIM_X + 0.5, 0.4), Vector2(-RIM_X - 0.5, RIM_Z + 0.25), Vector2(RIM_X + 0.5, RIM_Z + 0.25)]
	for n in spots.size():
		var at: Vector2 = spots[n]
		var mill := ToppersLibrary.create("topper_polder_mill")
		mill.position = Vector3(at.x, Board3D.GROUND_Y, at.y)
		mill.rotation.y = -signf(at.x) * 0.5
		mill.scale = Vector3.ONE * 2.6
		var anims: Array = []
		for node: Node in mill.find_children("*", "Node3D", true, false):
			if node.has_meta("anim"):
				anims.append([node, node.get_meta("anim"), (node as Node3D).transform])
		_actor(mill, _tick_topper_anims, {"anims": anims, "phase": n * 0.7})
	var petals := _fall("petal", false, 40, 0.18, [Color("e8243a"), Color("ffd23f"), Color("ff7ab0"), Color("fbfaf6"), Color("8a4ad6")], 0.5, Vector3(1.2, 0.0, 0.0), 260.0)
	petals.position.y = 4.0
	petals.position.x -= 1.5


## Plays a topper's own moving parts (sails, pendulums) the way Toppers3D does on the table.
func _tick_topper_anims(actor: Dictionary, t: float, _delta: float) -> void:
	for entry: Array in actor["anims"]:
		(entry[0] as Node3D).transform = (entry[2] as Transform3D) * Toppers3D.pose(entry[1], t + float(actor["phase"]))


## Sheep Stroll: woolly black-faced sheep wander round the rim of your half, now and then stopping to
## graze, with clover leaves on the breeze.
func _sheep_stroll() -> void:
	var sheep := [
		PropKit.pt("f6f2e6", ShapeKit.sphere(0.13, 0.2, 14), Vector3(0, 0.2, 0.02), Vector3.ZERO, 0.012),
		PropKit.pt("f6f2e6", ShapeKit.sphere(0.07, -1.0, 10), Vector3(0.07, 0.27, 0.06), Vector3.ZERO, 0.01),
		PropKit.pt("f6f2e6", ShapeKit.sphere(0.07, -1.0, 10), Vector3(-0.06, 0.27, -0.03), Vector3.ZERO, 0.01),
		PropKit.pt("2a2428", ShapeKit.sphere(0.055, 0.085, 10), Vector3(0, 0.25, -0.15), Vector3(-0.5, 0, 0), 0.01),
		PropKit.pt("2a2428", ShapeKit.sphere(0.022, 0.014, 8), Vector3(0.06, 0.28, -0.13), Vector3(0, 0, 0.5), 0.006),
		PropKit.pt("2a2428", ShapeKit.sphere(0.022, 0.014, 8), Vector3(-0.06, 0.28, -0.13), Vector3(0, 0, -0.5), 0.006),
		PropKit.pt("3a6ad8", ShapeKit.sphere(0.05, 0.016, 8), Vector3(0, 0.3, 0.05), Vector3.ZERO, 0.0),
	]
	for k in 4:
		sheep.append(PropKit.pt("2a2428", ShapeKit.cylinder(0.016, 0.016, 0.14, 5), Vector3((k % 2 - 0.5) * 0.12, 0.07, (k / 2 - 0.5) * 0.16), Vector3.ZERO, 0.006))
	for i in 4:
		var node := PropKit.model("stroll_sheep", sheep)
		_actor(node, _tick_sheep, {"speed": 0.22, "offset": 3.2 - i * 1.3, "phase": i * 1.7})
	var clover := _fall("leaf", false, 18, 0.16, [Color("5aa84a"), Color("3a8a3a"), Color("8ac85a")], 0.4, Vector3(0.6, 0.0, 0.0), 160.0)
	clover.position.y = 4.0


func _tick_sheep(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	# Amble on, stop to graze, amble on.
	var walk := t * float(actor["speed"]) - 0.35 * maxf(0.0, sin(t * 0.5 + ph))
	var length := _rim_length()
	var along := fposmod(walk + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, t * 7.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.0 / PEOPLE_SCALE)


## Bazaar Lamps: mosaic glass lamps glowing in every colour, hung from brass posts at the corners of
## your half and strung across it, swaying, with sparks of light drifting up.
func _bazaar_lamps() -> void:
	# Each lamp glows in its own colour through bands of glass pieces: amber, cobalt or ruby.
	var looks := [["c8601a", ["ff3a2a", "ffc83a"], ["3a7aff"], ["ff3a2a", "3ad87a", "3a7aff", "ffc83a"]],
		["1a44c0", ["3ad8d0", "fff2c8"], ["ffc83a"], ["3ad8d0", "ff4a8a", "fff2c8", "3ad87a"]],
		["b8201a", ["ffc83a", "3ad87a"], ["ff9a3a"], ["ffc83a", "3a7aff", "3ad87a", "ff9a3a"]]]
	var lamp_for := func(n: int, drop: float) -> Node3D:
		var look: Array = looks[n % looks.size()]
		var mid := Vector3(0, -0.18 - drop, 0)
		var parts := [PropKit.pt("3a2a22", ShapeKit.cylinder(0.006, 0.006, drop + 0.03, 4), Vector3(0, -(drop + 0.03) * 0.5, 0), Vector3.ZERO, 0.0),
			PropKit.pt("e0b040", ShapeKit.cylinder(0.045, 0.075, 0.05, 10), mid + Vector3(0, 0.145, 0)),
			PropKit.pt(look[0] + "|g0.6", ShapeKit.sphere(0.13, -1.0, 14), mid, Vector3.ZERO, 0.012),
			PropKit.pt("e0b040", ShapeKit.cylinder(0.065, 0.035, 0.04, 10), mid - Vector3(0, 0.13, 0)),
			PropKit.pt("e0b040", ShapeKit.cone(0.016, 0.05, 6), mid - Vector3(0, 0.17, 0), Vector3(PI, 0, 0), 0.004),
			PropKit.pt("c8302a", ShapeKit.sphere(0.018, -1.0, 6), mid - Vector3(0, 0.205, 0), Vector3.ZERO, 0.004)]
		for ring in 5:
			var lat := -0.9 + ring * 0.45
			var count := roundi(13.0 * cos(lat))
			var band: Array = look[[1, 2, 3, 2, 1][ring]]
			for k in count:
				var lon := TAU * k / count + ring * 0.3
				var dir := Vector3(cos(lon) * cos(lat), sin(lat), sin(lon) * cos(lat))
				parts.append(ShapeKit.part(str(band[k % band.size()]) + "|g1.4", ShapeKit.sphere(0.026, 0.012, 8), Transform3D(Basis(Quaternion(Vector3.UP, dir)), mid + dir * 0.127), 0.0))
		return PropKit.model("bazaar_lamp_%d_%d" % [n % looks.size(), roundi(drop * 100.0)], parts)
	# Brass posts at the corners of your half, a cord across the far edge and one down each side.
	var top := _sag(RIM_X + 0.4) - 0.4
	var posts: Array = []
	for side: float in [-1.0, 1.0]:
		var x := side * (RIM_X + 0.4)
		for z: float in [0.4, RIM_Z + 0.2]:
			var h := top - Board3D.GROUND_Y
			posts.append_array([PropKit.pt("e0b040", ShapeKit.cylinder(0.04, 0.06, h, 10), Vector3(x, Board3D.GROUND_Y + h * 0.5, z)),
				PropKit.pt("8a5a2a", ShapeKit.cylinder(0.12, 0.15, 0.24, 10), Vector3(x, Board3D.GROUND_Y + 0.12, z)),
				PropKit.pt("e0b040", ShapeKit.sphere(0.075, -1.0, 8), Vector3(x, top + 0.06, z))])
	add_child(PropKit.model("bazaar_lamp_posts", posts))
	var cord: Array = []
	var cord_at := func(i: int) -> Vector3:
		return Vector3(lerpf(-RIM_X - 0.4, RIM_X + 0.4, i / 18.0), _sag(lerpf(-RIM_X - 0.4, RIM_X + 0.4, i / 18.0)) - 0.4, 0.4)
	for i in range(1, 19):
		var a: Vector3 = cord_at.call(i - 1)
		var b: Vector3 = cord_at.call(i)
		cord.append(PropKit.pt("3a2a22", ShapeKit.cylinder(0.008, 0.008, (b - a).length(), 4), (a + b) * 0.5, Vector3(0, 0, atan2(b.y - a.y, b.x - a.x) - PI / 2.0), 0.0))
	var side_at := func(side: float, u: float) -> Vector3:
		return Vector3(side * (RIM_X + 0.4), top - 0.22 * sin(u * PI), lerpf(0.4, RIM_Z + 0.2, u))
	for side: float in [-1.0, 1.0]:
		for i in range(1, 11):
			var a: Vector3 = side_at.call(side, (i - 1) / 10.0)
			var b: Vector3 = side_at.call(side, i / 10.0)
			cord.append(PropKit.pt("3a2a22", ShapeKit.cylinder(0.008, 0.008, (b - a).length(), 4), (a + b) * 0.5, Vector3(atan2(b.z - a.z, b.y - a.y), 0, 0), 0.0))
	add_child(PropKit.model("bazaar_lamp_cord", cord))
	var n := 0
	var drops := [0.0, 0.12, 0.04]
	for i in 7:
		var x := lerpf(-3.9, 3.9, i / 6.0)
		var lamp: Node3D = lamp_for.call(n, drops[i % drops.size()])
		lamp.position = Vector3(x, _sag(x) - 0.4, 0.4)
		lamp.scale = Vector3.ONE * 1.8
		_actor(lamp, _tick_hanging, {"phase": i * 1.2, "amount": 0.08})
		n += 1
	for side: float in [-1.0, 1.0]:
		for u: float in [1.0 / 3.0, 2.0 / 3.0]:
			var lamp: Node3D = lamp_for.call(n, 0.08 if u < 0.5 else 0.0)
			lamp.position = side_at.call(side, u)
			lamp.scale = Vector3.ONE * 1.7
			_actor(lamp, _tick_hanging, {"phase": u * 4.0 + side, "amount": 0.07})
			n += 1
	_rising("sparkle", 18, 0.14, [Color("fff2b0"), Color("ffc83a"), Color("ff8a4a")], 0.35, 90.0)


## Llama Trek: llamas in ear tassels with striped packs amble round the rim of your half, stopping now
## and then to look about, while panpipe notes drift up.
func _llama_trek() -> void:
	var looks := [["f4ecdc", "c8306a", "f2b42a"], ["8a5a3a", "1a8a8a", "f2b42a"], ["fbfaf6", "e8502a", "1a8a8a"], ["4a3428", "f2b42a", "c8306a"]]
	for i in 4:
		var look: Array = looks[i]
		var wool: String = look[0]
		var parts := [
			PropKit.pt(wool, ShapeKit.capsule(0.07, 0.24, 12), Vector3(0, 0.24, 0.0), Vector3(PI / 2.0, 0, 0), 0.012),
			PropKit.pt(wool, ShapeKit.capsule(0.034, 0.2, 10), Vector3(0, 0.36, -0.1), Vector3(-0.15, 0, 0), 0.01),
			PropKit.pt(wool, ShapeKit.sphere(0.042, 0.05, 10), Vector3(0, 0.46, -0.125), Vector3.ZERO, 0.01),
			PropKit.pt(wool, ShapeKit.sphere(0.026, 0.03, 8), Vector3(0, 0.448, -0.165), Vector3.ZERO, 0.008),
			PropKit.pt("2a2428", ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.026, 0.47, -0.145), Vector3.ZERO, 0.0),
			PropKit.pt("2a2428", ShapeKit.sphere(0.008, -1.0, 6), Vector3(-0.026, 0.47, -0.145), Vector3.ZERO, 0.0),
			PropKit.pt(wool, ShapeKit.sphere(0.03, -1.0, 8), Vector3(0, 0.28, 0.14), Vector3.ZERO, 0.008),
			PropKit.pt(look[1], ShapeKit.box(Vector3(0.17, 0.022, 0.13), 0.006, 0.002), Vector3(0, 0.315, 0.0), Vector3.ZERO, 0.008),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt(wool, ShapeKit.cone(0.012, 0.05, 6), Vector3(side * 0.02, 0.51, -0.115), Vector3.ZERO, 0.006))
			parts.append(PropKit.pt(look[2], ShapeKit.sphere(0.016, -1.0, 8), Vector3(side * 0.024, 0.54, -0.115), Vector3.ZERO, 0.005))
			parts.append(PropKit.pt(look[1], ShapeKit.box(Vector3(0.026, 0.08, 0.1), 0.006, 0.002), Vector3(side * 0.085, 0.25, 0.0), Vector3.ZERO, 0.008))
			parts.append(PropKit.pt(look[2], ShapeKit.box(Vector3(0.028, 0.016, 0.102), 0.004, 0.001), Vector3(side * 0.085, 0.24, 0.0), Vector3.ZERO, 0.0))
		for k in 4:
			parts.append(PropKit.pt(wool, ShapeKit.cylinder(0.014, 0.012, 0.17, 6), Vector3((k % 2 - 0.5) * 0.08, 0.085, (k / 2 - 0.5) * 0.16), Vector3.ZERO, 0.006))
		var node := PropKit.model("trek_llama_%d" % i, parts)
		_actor(node, _tick_sheep, {"speed": 0.22, "offset": 3.4 - i * 1.4, "phase": i * 1.9})
	_rising("note", 10, 0.16, [Color("c8306a"), Color("1a8a8a"), Color("f2b42a")], 0.3)


## Colectivos: little city buses in bright colours with golden scrollwork trundle round the rim of your
## half with their headlights on, while violet jacaranda petals drift down.
func _colectivos() -> void:
	var looks := [["d8302a", "f2c230"], ["2a74c0", "fbf8f0"], ["2a9a5a", "f2c230"]]
	for i in looks.size():
		var body: String = looks[i][0]
		var trim: String = looks[i][1]
		var parts := [
			PropKit.pt(body, ShapeKit.box(Vector3(0.2, 0.15, 0.5), 0.03, 0.01), Vector3(0, 0.14, 0), Vector3.ZERO, 0.012),
			PropKit.pt("fbf8f0", ShapeKit.box(Vector3(0.205, 0.035, 0.49), 0.015, 0.006), Vector3(0, 0.23, 0), Vector3.ZERO, 0.01),
			PropKit.pt("2a2630", ShapeKit.box(Vector3(0.16, 0.06, 0.01), 0.01, 0.002), Vector3(0, 0.18, -0.252), Vector3.ZERO, 0.0),
			PropKit.pt("ffe8a0|g2.0", ShapeKit.sphere(0.018, -1.0, 8), Vector3(0.065, 0.1, -0.252), Vector3.ZERO, 0.004),
			PropKit.pt("ffe8a0|g2.0", ShapeKit.sphere(0.018, -1.0, 8), Vector3(-0.065, 0.1, -0.252), Vector3.ZERO, 0.004),
			PropKit.pt("1d1a22", ShapeKit.box(Vector3(0.21, 0.03, 0.01), 0.008, 0.002), Vector3(0, 0.07, -0.252), Vector3.ZERO, 0.004),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("2a2630", ShapeKit.box(Vector3(0.01, 0.055, 0.36), 0.01, 0.002), Vector3(side * 0.102, 0.18, 0.02), Vector3.ZERO, 0.0))
			parts.append(PropKit.pt(trim, ShapeKit.box(Vector3(0.01, 0.014, 0.46), 0.004, 0.001), Vector3(side * 0.103, 0.115, 0.0), Vector3.ZERO, 0.0))
			for k in 4:
				parts.append(PropKit.pt(["f2c230", "d8302a", "2a9a5a", "fbf8f0"][(k + i) % 4], ShapeKit.sphere(0.012, -1.0, 6), Vector3(side * 0.104, 0.095, -0.15 + k * 0.1), Vector3.ZERO, 0.0))
			for z: float in [-0.15, 0.15]:
				parts.append(PropKit.pt("1d1a22", ShapeKit.cylinder(0.04, 0.04, 0.03, 12), Vector3(side * 0.09, 0.045, z), Vector3(0, 0, PI / 2.0), 0.008))
		var bus := PropKit.model("colectivo_%d" % i, parts)
		_actor(bus, _tick_colectivo, {"speed": 0.42, "offset": 1.4 - i * 3.0})
	var petals := _fall("petal", false, 22, 0.16, [Color("a07ae0"), Color("8a62d0"), Color("c8a8f0")], 0.45, Vector3(0.5, 0.0, 0.0), 220.0)
	petals.position.y = 4.0


func _tick_colectivo(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 3.0) - 1.5
	_place_on_rim(node, along, true, 0.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.1 / PEOPLE_SCALE)
	node.position.y += 0.012 * absf(sin(t * 9.0 + float(actor["offset"])))


## Hayride: a little red tractor puffs round the rim of your half pulling a wagon of hay bales and
## sunflowers, while bits of straw drift by.
func _hayride() -> void:
	var tractor := [
		PropKit.pt("c8302a", ShapeKit.box(Vector3(0.12, 0.1, 0.22), 0.02, 0.006), Vector3(0, 0.13, -0.06), Vector3.ZERO, 0.01),
		PropKit.pt("c8302a", ShapeKit.box(Vector3(0.16, 0.06, 0.12), 0.015, 0.005), Vector3(0, 0.12, 0.09), Vector3.ZERO, 0.01),
		PropKit.pt("2a2428", ShapeKit.box(Vector3(0.06, 0.06, 0.06), 0.01, 0.003), Vector3(0, 0.2, 0.08), Vector3.ZERO, 0.008),
		PropKit.pt("2a2428", ShapeKit.cylinder(0.012, 0.012, 0.1, 6), Vector3(0.03, 0.22, -0.12), Vector3.ZERO, 0.005),
		PropKit.pt("fbf8f0", ShapeKit.box(Vector3(0.1, 0.03, 0.01), 0.008, 0.002), Vector3(0, 0.15, -0.172), Vector3.ZERO, 0.004),
		PropKit.pt("ffe8a0|g1.8", ShapeKit.sphere(0.014, -1.0, 8), Vector3(0.04, 0.12, -0.175), Vector3.ZERO, 0.004),
		PropKit.pt("ffe8a0|g1.8", ShapeKit.sphere(0.014, -1.0, 8), Vector3(-0.04, 0.12, -0.175), Vector3.ZERO, 0.004),
	]
	for side: float in [-1.0, 1.0]:
		tractor.append(PropKit.pt("2a2428", ShapeKit.cylinder(0.085, 0.085, 0.045, 14), Vector3(side * 0.1, 0.085, 0.09), Vector3(0, 0, PI / 2.0), 0.01))
		tractor.append(PropKit.pt("f6c02a", ShapeKit.cylinder(0.045, 0.045, 0.05, 12), Vector3(side * 0.1, 0.085, 0.09), Vector3(0, 0, PI / 2.0), 0.0))
		tractor.append(PropKit.pt("2a2428", ShapeKit.cylinder(0.045, 0.045, 0.03, 12), Vector3(side * 0.07, 0.045, -0.12), Vector3(0, 0, PI / 2.0), 0.008))
		tractor.append(PropKit.pt("f6c02a", ShapeKit.cylinder(0.022, 0.022, 0.034, 10), Vector3(side * 0.07, 0.045, -0.12), Vector3(0, 0, PI / 2.0), 0.0))
	var wagon := [
		PropKit.pt("8a5a3a", ShapeKit.box(Vector3(0.2, 0.025, 0.3), 0.006, 0.002), Vector3(0, 0.08, 0), Vector3.ZERO, 0.008),
		PropKit.pt("8a5a3a", ShapeKit.cylinder(0.006, 0.006, 0.12, 4), Vector3(0, 0.07, -0.19), Vector3(PI / 2.0, 0, 0), 0.004),
	]
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.09, 0.09]:
			wagon.append(PropKit.pt("2a2428", ShapeKit.cylinder(0.04, 0.04, 0.025, 12), Vector3(side * 0.1, 0.04, z), Vector3(0, 0, PI / 2.0), 0.008))
		wagon.append(PropKit.pt("c8302a", ShapeKit.box(Vector3(0.012, 0.05, 0.3), 0.004, 0.001), Vector3(side * 0.1, 0.115, 0), Vector3.ZERO, 0.006))
	for k in 4:
		wagon.append(PropKit.pt("e8c86a", ShapeKit.box(Vector3(0.085, 0.055, 0.12), 0.01, 0.004), Vector3((k % 2 - 0.5) * 0.09, 0.12, (k / 2 - 0.5) * 0.13), Vector3.ZERO, 0.008))
	wagon.append(PropKit.pt("e8c86a", ShapeKit.box(Vector3(0.085, 0.055, 0.12), 0.01, 0.004), Vector3(0, 0.175, 0.0), Vector3(0, 0.3, 0), 0.008))
	for k in 3:
		wagon.append(PropKit.pt("4a8a3a", ShapeKit.cylinder(0.004, 0.004, 0.12, 4), Vector3(-0.06 + k * 0.06, 0.2, 0.12), Vector3.ZERO, 0.0))
		wagon.append(PropKit.pt("f8c824", ShapeKit.cylinder(0.026, 0.026, 0.008, 10), Vector3(-0.06 + k * 0.06, 0.265, 0.12), Vector3(PI / 2.0, 0, 0), 0.004))
		wagon.append(PropKit.pt("6a4020", ShapeKit.cylinder(0.012, 0.012, 0.01, 8), Vector3(-0.06 + k * 0.06, 0.265, 0.124), Vector3(PI / 2.0, 0, 0), 0.0))
	var cars := [["hayride_tractor", tractor, 0.0], ["hayride_wagon", wagon, 0.5]]
	for car: Array in cars:
		var node := PropKit.model(car[0], car[1])
		var actor := _actor(node, _tick_hay, {"speed": 0.32, "offset": 2.6 - float(car[2])})
		if car[0] == "hayride_tractor":
			var smoke := FxTextures.particles("puff", false, _scaled(10), 1.2, 0.16)
			smoke.local_coords = false
			smoke.position = Vector3(0.03, 0.28, -0.12)
			smoke.direction = Vector3.UP
			smoke.spread = 15.0
			smoke.initial_velocity_min = 0.3
			smoke.initial_velocity_max = 0.5
			smoke.gravity = Vector3(0, 0.2, 0)
			smoke.color_ramp = FxTextures.gradient([Color(0.6, 0.6, 0.62, 0.6), Color(0.7, 0.7, 0.72, 0.3), Color(0.8, 0.8, 0.82, 0.0)])
			smoke.emitting = true
			node.add_child(smoke)
			actor["smoke"] = smoke
	var straw := _fall("leaf", false, 16, 0.12, [Color("e8c86a"), Color("d8b050"), Color("f6dc8a")], 0.4, Vector3(0.8, 0.0, 0.0), 260.0)
	straw.position.y = 4.0


func _tick_hay(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 3.0) - 1.5
	_place_on_rim(node, along, true, 0.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.4 / PEOPLE_SCALE)
	node.position.y += 0.01 * absf(sin(t * 7.0 + float(actor["offset"])))
	if actor.has("smoke"):
		(actor["smoke"] as CPUParticles3D).emitting = node.visible


## Moose Wander: a moose and her calf amble round the rim of your half, stopping to look about, while
## maple leaves drift gently down.
func _moose_wander() -> void:
	for i in 2:
		var calf := i == 1
		var parts := [
			PropKit.pt("4a3426", ShapeKit.capsule(0.08, 0.28, 12), Vector3(0, 0.3, 0.02), Vector3(PI / 2.0, 0, 0), 0.012),
			PropKit.pt("4a3426", ShapeKit.sphere(0.075, -1.0, 10), Vector3(0, 0.35, -0.07), Vector3.ZERO, 0.01),
			PropKit.pt("4a3426", ShapeKit.capsule(0.04, 0.16, 10), Vector3(0, 0.36, -0.16), Vector3(-1.1, 0, 0), 0.01),
			PropKit.pt("3a281c", ShapeKit.sphere(0.045, 0.05, 8), Vector3(0, 0.315, -0.225), Vector3.ZERO, 0.008),
			PropKit.pt("1d1736", ShapeKit.sphere(0.009, -1.0, 6), Vector3(0.032, 0.38, -0.17), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.009, -1.0, 6), Vector3(-0.032, 0.38, -0.17), Vector3.ZERO, 0.0),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("4a3426", ShapeKit.sphere(0.018, 0.03, 8), Vector3(side * 0.04, 0.42, -0.13), Vector3(0, 0, side * 0.6), 0.005))
			if not calf:
				parts.append(PropKit.pt("d8c8a8", ShapeKit.box(Vector3(0.09, 0.012, 0.06), 0.02, 0.004), Vector3(side * 0.08, 0.45, -0.13), Vector3(0, 0, side * 0.45), 0.006))
				for k in 3:
					parts.append(PropKit.pt("d8c8a8", ShapeKit.cone(0.008, 0.035, 5), Vector3(side * (0.06 + k * 0.025), 0.47 + k * 0.01, -0.13 + (k - 1) * 0.015), Vector3.ZERO, 0.004))
		for k in 4:
			parts.append(PropKit.pt("8a7a68", ShapeKit.cylinder(0.016, 0.013, 0.24, 6), Vector3((k % 2 - 0.5) * 0.1, 0.12, (k / 2 - 0.5) * 0.2), Vector3.ZERO, 0.006))
		var node := PropKit.model("wander_moose_%d" % i, parts)
		_actor(node, _tick_moose, {"speed": 0.2, "offset": 3.0 - i * 0.75, "phase": 0.3, "size": 1.6 if calf else 2.2})
	var leaves := _fall("leaf", false, 20, 0.2, [Color("d8342a"), Color("f0702a"), Color("f6b62a")], 0.35, Vector3(0.3, 0.0, 0.0), 120.0)
	leaves.position.y = 4.0


func _tick_moose(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var walk := t * float(actor["speed"]) - 0.4 * maxf(0.0, sin(t * 0.45 + float(actor["phase"])))
	var length := _rim_length()
	var along := fposmod(walk + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, t * 5.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (float(actor["size"]) / PEOPLE_SCALE)


## Hummingbirds: hibiscus bushes at the corners of your half, and tiny bright hummingbirds whirring
## from flower to flower while petals drift by.
func _hummingbirds() -> void:
	var spots := [Vector2(-RIM_X - 0.45, 0.5), Vector2(RIM_X + 0.45, 0.5), Vector2(-RIM_X - 0.45, RIM_Z + 0.2), Vector2(RIM_X + 0.45, RIM_Z + 0.2)]
	var bushes: Array = []
	for n in spots.size():
		var at: Vector2 = spots[n]
		var base := Vector3(at.x, Board3D.GROUND_Y, at.y)
		for k in 4:
			var ang := TAU * k / 4.0 + n
			bushes.append(PropKit.pt("2a8a3a", ShapeKit.sphere(0.34, 0.5, 10), base + Vector3(cos(ang) * 0.22, 0.42 + (k % 2) * 0.2, sin(ang) * 0.22)))
		for k in 6:
			var ang := TAU * k / 6.0 + n * 0.7
			var flower := base + Vector3(cos(ang) * 0.42, 0.6 + (k % 3) * 0.15, sin(ang) * 0.42)
			var colour: String = ["e82a3a", "ff6aa0", "ffd23f"][(k + n) % 3]
			for p in 5:
				var pa := TAU * p / 5.0
				bushes.append(PropKit.pt(colour, ShapeKit.sphere(0.06, 0.03, 8), flower + Vector3(cos(pa) * 0.06, 0.0, sin(pa) * 0.06), Vector3.ZERO, 0.008))
			bushes.append(PropKit.pt("ffd23f", ShapeKit.cylinder(0.008, 0.008, 0.1, 4), flower + Vector3(0, 0.05, 0), Vector3.ZERO, 0.0))
	add_child(PropKit.model("hibiscus_bushes", bushes))
	var looks := [["2ab07a", "e82a3a"], ["2a6ac8", "a83ad8"], ["1aa890", "ff8a2a"]]
	for i in 4:
		var look: Array = looks[i % looks.size()]
		# Built beak first along +z, the way _tick_bumblebee points it.
		var bird := [
			PropKit.pt(look[0], ShapeKit.capsule(0.03, 0.12, 10), Vector3(0, 0, 0.0), Vector3(-(PI / 2.0 - 0.4), 0.0, 0.0), 0.008),
			PropKit.pt(look[0], ShapeKit.sphere(0.028, -1.0, 10), Vector3(0, 0.035, 0.055), Vector3.ZERO, 0.008),
			PropKit.pt(look[1], ShapeKit.sphere(0.022, 0.03, 8), Vector3(0, 0.018, 0.06), Vector3.ZERO, 0.0),
			PropKit.pt("2a2428", ShapeKit.cylinder(0.003, 0.005, 0.09, 5), Vector3(0, 0.03, 0.12), Vector3(-(PI / 2.0 - 0.1), 0, 0), 0.003),
			PropKit.pt("2a2428", ShapeKit.box(Vector3(0.03, 0.006, 0.05), 0.003, 0.001), Vector3(0, -0.04, -0.06), Vector3(0.6, 0, 0), 0.004),
			PropKit.pt("1d1736", ShapeKit.sphere(0.006, -1.0, 6), Vector3(0.02, 0.045, 0.07), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.006, -1.0, 6), Vector3(-0.02, 0.045, 0.07), Vector3.ZERO, 0.0),
			PropKit.pt("e8f4ff|a0.6", ShapeKit.sphere(0.06, 0.012, 8), Vector3(0.06, 0.03, 0.0), Vector3(0, 0, 0.5), 0.005),
			PropKit.pt("e8f4ff|a0.6", ShapeKit.sphere(0.06, 0.012, 8), Vector3(-0.06, 0.03, 0.0), Vector3(0, 0, -0.5), 0.005),
		]
		var node := PropKit.model("hummingbird_%d" % (i % looks.size()), bird)
		node.scale = Vector3.ONE * 4.0
		var from: Vector2 = spots[i]
		var to: Vector2 = spots[(i + 1) % spots.size()]
		_actor(node, _tick_bumblebee, {"from": Vector3(from.x, 1.0, from.y), "to": Vector3(to.x, 1.0, to.y), "phase": i * 1.7})
	var petals := _fall("petal", false, 18, 0.17, [Color("e82a3a"), Color("ff6aa0"), Color("ffd23f")], 0.45, Vector3(0.5, 0.0, 0.0), 220.0)
	petals.position.y = 4.0


## Kangaroo Hop: kangaroos bound round the rim of your half in big springy hops, while gum leaves
## drift by.
func _kangaroo_hop() -> void:
	for i in 3:
		var fur := "b87a52" if i != 1 else "9a7a6a"
		var parts := [
			PropKit.pt(fur, ShapeKit.sphere(0.075, 0.1, 12), Vector3(0, 0.13, 0.03), Vector3.ZERO, 0.01),
			PropKit.pt(fur, ShapeKit.capsule(0.06, 0.2, 10), Vector3(0, 0.24, -0.04), Vector3(-0.6, 0, 0), 0.01),
			PropKit.pt("f0dcc0", ShapeKit.sphere(0.045, 0.09, 8), Vector3(0, 0.22, -0.09), Vector3(-0.5, 0, 0), 0.006),
			PropKit.pt(fur, ShapeKit.sphere(0.04, 0.05, 10), Vector3(0, 0.36, -0.13), Vector3.ZERO, 0.008),
			PropKit.pt(fur, ShapeKit.capsule(0.022, 0.07, 8), Vector3(0, 0.35, -0.17), Vector3(-PI / 2.0 - 0.15, 0, 0), 0.006),
			PropKit.pt("2a1e1a", ShapeKit.sphere(0.008, -1.0, 6), Vector3(0, 0.355, -0.205), Vector3.ZERO, 0.0),
			PropKit.pt(fur, ShapeKit.capsule(0.025, 0.24, 8), Vector3(0, 0.1, 0.17), Vector3(PI / 2.0 - 0.35, 0, 0), 0.008),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt(fur, ShapeKit.sphere(0.016, 0.06, 8), Vector3(side * 0.022, 0.41, -0.12), Vector3(0.2, 0, side * 0.25), 0.005))
			parts.append(PropKit.pt(fur, ShapeKit.capsule(0.02, 0.13, 8), Vector3(side * 0.04, 0.03, -0.01), Vector3(PI / 2.0, 0, 0), 0.006))
			parts.append(PropKit.pt(fur, ShapeKit.capsule(0.01, 0.06, 6), Vector3(side * 0.03, 0.22, -0.11), Vector3(-0.8, 0, 0), 0.004))
		var node := PropKit.model("hop_kangaroo_%d" % i, parts)
		_actor(node, _tick_roo, {"speed": 0.55, "offset": 3.6 - i * 2.2, "phase": i * 0.9})
	var leaves := _fall("leaf", false, 14, 0.18, [Color("7a9a7a"), Color("8aa888"), Color("c8643a")], 0.35, Vector3(0.6, 0.0, 0.0), 140.0)
	leaves.position.y = 4.0


func _tick_roo(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var hop := fposmod(t * 1.6 + float(actor["phase"]), 1.0)
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, 0.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.3 / PEOPLE_SCALE)
	node.position.y += 0.32 * sin(hop * PI)
	node.rotation.x = 0.25 * cos(hop * PI)


## Kiwi Trot: round brown kiwi birds trot round the rim of your half, now and then stopping to poke
## their long beaks into the ground, while crimson blossom drifts down.
func _kiwi_trot() -> void:
	for i in 4:
		var parts := [
			PropKit.pt("8a6a4a", ShapeKit.sphere(0.11, 0.15, 14), Vector3(0, 0.15, 0.02), Vector3.ZERO, 0.01),
			PropKit.pt("7a5a3a", ShapeKit.sphere(0.06, 0.05, 8), Vector3(0.05, 0.2, 0.08), Vector3.ZERO, 0.0),
			PropKit.pt("7a5a3a", ShapeKit.sphere(0.06, 0.05, 8), Vector3(-0.05, 0.19, 0.06), Vector3.ZERO, 0.0),
			PropKit.pt("8a6a4a", ShapeKit.sphere(0.05, 0.055, 10), Vector3(0, 0.2, -0.1), Vector3.ZERO, 0.008),
			PropKit.pt("e8d0a0", ShapeKit.cylinder(0.004, 0.01, 0.16, 6), Vector3(0, 0.15, -0.19), Vector3(-1.15, 0, 0), 0.004),
			PropKit.pt("1d1736", ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.03, 0.215, -0.13), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.008, -1.0, 6), Vector3(-0.03, 0.215, -0.13), Vector3.ZERO, 0.0),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("c8a070", ShapeKit.cylinder(0.012, 0.012, 0.09, 6), Vector3(side * 0.04, 0.045, 0.0), Vector3.ZERO, 0.005))
			parts.append(PropKit.pt("c8a070", ShapeKit.box(Vector3(0.03, 0.01, 0.05), 0.004, 0.001), Vector3(side * 0.04, 0.005, -0.015), Vector3.ZERO, 0.004))
		var node := PropKit.model("trot_kiwi_%d" % (i % 2), parts)
		_actor(node, _tick_kiwi, {"speed": 0.24, "offset": 3.3 - i * 1.15, "phase": i * 1.3})
	var blossom := _fall("dot", false, 22, 0.12, [Color("d81e2e"), Color("ff3a4a"), Color("b8101e")], 0.4, Vector3(0.4, 0.0, 0.0), 0.0)
	blossom.position.y = 4.0


func _tick_kiwi(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	var peck := maxf(0.0, sin(t * 0.7 + ph))
	var walk := t * float(actor["speed"]) - 0.5 * peck
	var length := _rim_length()
	var along := fposmod(walk + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, t * 12.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.4 / PEOPLE_SCALE)
	node.rotation.x = -0.5 * pow(peck, 3.0) * absf(sin(t * 9.0))


## Sea Turtles: green sea turtles paddle slowly round the rim of your half, rising and dipping, while
## bubbles drift up.
func _sea_turtles() -> void:
	var shell := ["8a6a3a", "6a5a30", "9a7a4a"]
	for i in 3:
		var parts := [
			PropKit.pt(shell[i], ShapeKit.sphere(0.16, 0.1, 14), Vector3(0, 0.1, 0.0), Vector3.ZERO, 0.01),
			PropKit.pt("e8d0a0", ShapeKit.sphere(0.15, 0.04, 12), Vector3(0, 0.07, 0.0), Vector3.ZERO, 0.0),
			PropKit.pt("6a9a6a", ShapeKit.sphere(0.05, 0.05, 10), Vector3(0, 0.11, -0.19), Vector3.ZERO, 0.008),
			PropKit.pt("1d1736", ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.03, 0.125, -0.21), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.008, -1.0, 6), Vector3(-0.03, 0.125, -0.21), Vector3.ZERO, 0.0),
		]
		for k in 5:
			var ang := TAU * k / 5.0 + 0.3
			parts.append(PropKit.pt("c8a060", ShapeKit.sphere(0.045, 0.012, 8), Vector3(cos(ang) * 0.07, 0.148, sin(ang) * 0.08), Vector3.ZERO, 0.0))
		parts.append(PropKit.pt("c8a060", ShapeKit.sphere(0.04, 0.012, 8), Vector3(0, 0.153, 0.0), Vector3.ZERO, 0.0))
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("6a9a6a", ShapeKit.box(Vector3(0.2, 0.06, 0.016), 0.028, 0.004), Vector3(side * 0.2, 0.08, -0.06), Vector3(PI / 2.0, side * -0.45, 0), 0.006))
			parts.append(PropKit.pt("6a9a6a", ShapeKit.box(Vector3(0.09, 0.05, 0.014), 0.022, 0.003), Vector3(side * 0.13, 0.07, 0.15), Vector3(PI / 2.0, side * 0.8, 0), 0.006))
		var node := PropKit.model("swim_turtle_%d" % i, parts)
		_actor(node, _tick_turtle, {"speed": 0.2, "offset": 3.2 - i * 1.9, "phase": i * 1.4})
	_rising("bubble", 16, 0.12, [Color("e8fcff"), Color("bfeef0"), Color("ffffff")], 0.35)


func _tick_turtle(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, 0.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.6 / PEOPLE_SCALE)
	node.position.y += 0.06 + 0.05 * sin(t * 1.6 + ph)
	node.rotation.z = 0.12 * sin(t * 1.6 + ph)


## Market Donkeys: two little grey donkeys plod round the rim of your half under striped saddle
## cloths, baskets of oranges and mint either side, while rose petals drift down.
func _market_donkeys() -> void:
	for i in 2:
		var coat := "8a8490" if i == 0 else "a8968a"
		var parts := [
			PropKit.pt(coat, ShapeKit.capsule(0.075, 0.27, 12), Vector3(0, 0.23, 0.02), Vector3(PI / 2.0, 0, 0), 0.01),
			PropKit.pt("ece8e0", ShapeKit.sphere(0.06, 0.07, 10), Vector3(0, 0.19, 0.02), Vector3.ZERO, 0.0),
			PropKit.pt(coat, ShapeKit.capsule(0.042, 0.16, 10), Vector3(0, 0.3, -0.11), Vector3(-0.75, 0, 0), 0.01),
			PropKit.pt(coat, ShapeKit.capsule(0.042, 0.15, 10), Vector3(0, 0.335, -0.2), Vector3(-1.85, 0, 0), 0.01),
			PropKit.pt("ece8e0", ShapeKit.sphere(0.038, 0.042, 10), Vector3(0, 0.3, -0.255), Vector3.ZERO, 0.006),
			PropKit.pt("2a2428", ShapeKit.sphere(0.008, -1.0, 6), Vector3(0.016, 0.3, -0.29), Vector3.ZERO, 0.0),
			PropKit.pt("2a2428", ShapeKit.sphere(0.008, -1.0, 6), Vector3(-0.016, 0.3, -0.29), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.009, -1.0, 6), Vector3(0.036, 0.36, -0.205), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.009, -1.0, 6), Vector3(-0.036, 0.36, -0.205), Vector3.ZERO, 0.0),
			PropKit.pt("3a3034", ShapeKit.box(Vector3(0.02, 0.05, 0.16), 0.008, 0.003), Vector3(0, 0.36, -0.1), Vector3(-0.75, 0, 0), 0.005),
			PropKit.pt(coat, ShapeKit.cylinder(0.008, 0.008, 0.12, 5), Vector3(0, 0.22, 0.2), Vector3(0.5, 0, 0), 0.004),
			PropKit.pt("3a3034", ShapeKit.sphere(0.018, 0.04, 6), Vector3(0, 0.17, 0.235), Vector3.ZERO, 0.004),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt(coat, ShapeKit.capsule(0.016, 0.11, 8), Vector3(side * 0.03, 0.42, -0.17), Vector3(0.35, 0, side * 0.35), 0.006))
			parts.append(PropKit.pt("3a3034", ShapeKit.sphere(0.012, 0.03, 6), Vector3(side * 0.045, 0.47, -0.155), Vector3(0.35, 0, side * 0.35), 0.0))
		for k in 4:
			var at := Vector3((k % 2 - 0.5) * 0.09, 0.08, (k / 2 - 0.5) * 0.2 + 0.02)
			parts.append(PropKit.pt(coat, ShapeKit.cylinder(0.017, 0.014, 0.17, 6), at, Vector3.ZERO, 0.006))
			parts.append(PropKit.pt("2a2428", ShapeKit.cylinder(0.016, 0.018, 0.025, 6), at + Vector3(0, -0.075, 0), Vector3.ZERO, 0.004))
		# A striped saddle cloth and two baskets heaped with oranges and mint.
		var stripes := ["c83a2a", "f0b830", "1f8a6a", "c83a2a", "f0b830"]
		for k in stripes.size():
			parts.append(PropKit.pt(stripes[k], ShapeKit.box(Vector3(0.2, 0.012, 0.035), 0.004, 0.002), Vector3(0, 0.304, -0.05 + k * 0.035), Vector3(0, 0, 0), 0.004 if k == 0 or k == stripes.size() - 1 else 0.0))
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("c8a060", ShapeKit.cylinder(0.05, 0.04, 0.09, 12), Vector3(side * 0.11, 0.24, 0.03), Vector3.ZERO, 0.008))
			parts.append(PropKit.pt("a8803a", ShapeKit.torus(0.044, 0.054, 12, 3), Vector3(side * 0.11, 0.285, 0.03), Vector3.ZERO, 0.0))
			for k in 4:
				var ang := TAU * k / 4.0
				var fill := "f08a2a" if side < 0.0 else "3aa040"
				parts.append(PropKit.pt(fill, ShapeKit.sphere(0.022, -1.0, 8), Vector3(side * 0.11 + cos(ang) * 0.022, 0.295, 0.03 + sin(ang) * 0.022), Vector3.ZERO, 0.004))
		var node := PropKit.model("plod_donkey_%d" % i, parts)
		_actor(node, _tick_donkey, {"speed": 0.22, "offset": 3.1 - i * 0.9, "phase": i * 1.1})
	var petals := _fall("petal", false, 22, 0.17, [Color("f06a9a"), Color("f8a8c0"), Color("d83a5a")], 0.4, Vector3(0.4, 0.0, 0.0), 200.0)
	petals.position.y = 4.0


func _tick_donkey(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	var walk := t * float(actor["speed"]) - 0.3 * maxf(0.0, sin(t * 0.5 + ph))
	var length := _rim_length()
	var along := fposmod(walk + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, t * 6.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.3 / PEOPLE_SCALE)
	node.rotation.x = 0.04 * sin(t * 6.0 + ph)


## Zebra Trot: zebras trot round the rim of your half, stripes bobbing, while grass seeds drift by.
func _zebra_trot() -> void:
	for i in 3:
		var parts := [
			PropKit.pt("f8f6f0", ShapeKit.capsule(0.075, 0.27, 12), Vector3(0, 0.25, 0.02), Vector3(PI / 2.0, 0, 0), 0.01),
			PropKit.pt("f8f6f0", ShapeKit.capsule(0.045, 0.16, 10), Vector3(0, 0.33, -0.12), Vector3(-0.8, 0, 0), 0.01),
			PropKit.pt("f8f6f0", ShapeKit.capsule(0.04, 0.15, 10), Vector3(0, 0.36, -0.21), Vector3(-1.9, 0, 0), 0.01),
			PropKit.pt("1e1c20", ShapeKit.sphere(0.036, 0.04, 8), Vector3(0, 0.32, -0.27), Vector3.ZERO, 0.006),
			PropKit.pt("1d1736", ShapeKit.sphere(0.009, -1.0, 6), Vector3(0.036, 0.385, -0.215), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.009, -1.0, 6), Vector3(-0.036, 0.385, -0.215), Vector3.ZERO, 0.0),
			PropKit.pt("1e1c20", ShapeKit.box(Vector3(0.018, 0.17, 0.05), 0.008, 0.003), Vector3(0, 0.365, -0.09), Vector3(-0.8, 0, 0), 0.004),
			PropKit.pt("f8f6f0", ShapeKit.cylinder(0.008, 0.008, 0.12, 5), Vector3(0, 0.24, 0.2), Vector3(0.5, 0, 0), 0.004),
			PropKit.pt("1e1c20", ShapeKit.sphere(0.016, 0.04, 6), Vector3(0, 0.19, 0.235), Vector3.ZERO, 0.004),
		]
		# Black stripes ringing the body and neck.
		for k in 6:
			var z := -0.1 + k * 0.045
			var f := sqrt(maxf(0.0, 1.0 - pow(z / 0.21, 2.0)))
			parts.append(PropKit.pt("1e1c20", ShapeKit.torus(0.072 * maxf(f, 0.7), 0.081 * maxf(f, 0.7), 14, 3), Vector3(0, 0.25, 0.02 + z), Vector3(PI / 2.0, 0, 0), 0.0))
		for k in 3:
			parts.append(PropKit.pt("1e1c20", ShapeKit.torus(0.041, 0.05, 12, 3), Vector3(0, 0.33, -0.12) + Vector3(0, 0.7, -0.72) * (-0.05 + k * 0.045), Vector3(-0.8, 0, 0), 0.0))
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("f8f6f0", ShapeKit.capsule(0.014, 0.07, 8), Vector3(side * 0.03, 0.43, -0.18), Vector3(0.3, 0, side * 0.3), 0.005))
		for k in 4:
			var at := Vector3((k % 2 - 0.5) * 0.09, 0.09, (k / 2 - 0.5) * 0.2 + 0.02)
			parts.append(PropKit.pt("f8f6f0", ShapeKit.cylinder(0.016, 0.014, 0.19, 6), at, Vector3.ZERO, 0.006))
			for n in 2:
				parts.append(PropKit.pt("1e1c20", ShapeKit.cylinder(0.0175, 0.0175, 0.02, 6), at + Vector3(0, -0.02 + n * 0.05, 0), Vector3.ZERO, 0.0))
			parts.append(PropKit.pt("1e1c20", ShapeKit.cylinder(0.016, 0.018, 0.022, 6), at + Vector3(0, -0.085, 0), Vector3.ZERO, 0.004))
		var node := PropKit.model("trot_zebra_%d" % (i % 2), parts)
		_actor(node, _tick_zebra, {"speed": 0.3, "offset": 3.4 - i * 0.85, "phase": i * 0.8})
	var seeds := _fall("dot", false, 22, 0.1, [Color("f0d070"), Color("d8b450"), Color("fff0b0")], 0.3, Vector3(0.8, 0.0, 0.0), 0.0)
	seeds.position.y = 4.0


func _tick_zebra(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, t * 9.0 + float(actor["phase"]))
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.3 / PEOPLE_SCALE)
	node.position.y += 0.03 * absf(sin(t * 9.0 + float(actor["phase"])))


## Danfo Dash: yellow minibuses with black stripes and loaded roof racks dash round the rim of your
## half, puffing exhaust, while dust drifts by.
func _danfo_dash() -> void:
	var cargo := ["c83a2a", "2a5ab8", "f0e8d0", "3a8a4a"]
	for i in 2:
		var bus := [
			PropKit.pt("f6c81e", ShapeKit.box(Vector3(0.2, 0.17, 0.36), 0.02, 0.006), Vector3(0, 0.175, 0.04), Vector3.ZERO, 0.01),
			PropKit.pt("f6c81e", ShapeKit.box(Vector3(0.2, 0.1, 0.1), 0.02, 0.006), Vector3(0, 0.14, -0.18), Vector3.ZERO, 0.01),
			PropKit.pt("2a3440", ShapeKit.box(Vector3(0.206, 0.06, 0.3), 0.01, 0.002), Vector3(0, 0.215, 0.04), Vector3.ZERO, 0.0),
			PropKit.pt("2a3440", ShapeKit.box(Vector3(0.17, 0.06, 0.01), 0.01, 0.002), Vector3(0, 0.215, -0.135), Vector3(0.35, 0, 0), 0.0),
			PropKit.pt("1e1c20", ShapeKit.box(Vector3(0.207, 0.016, 0.46), 0.004, 0.001), Vector3(0, 0.158, -0.005), Vector3.ZERO, 0.0),
			PropKit.pt("1e1c20", ShapeKit.box(Vector3(0.207, 0.016, 0.46), 0.004, 0.001), Vector3(0, 0.128, -0.005), Vector3.ZERO, 0.0),
			PropKit.pt("1e1c20", ShapeKit.box(Vector3(0.18, 0.02, 0.02), 0.004, 0.001), Vector3(0, 0.1, -0.235), Vector3.ZERO, 0.004),
			PropKit.pt("ffe8a0|g1.8", ShapeKit.sphere(0.014, -1.0, 8), Vector3(0.065, 0.15, -0.232), Vector3.ZERO, 0.004),
			PropKit.pt("ffe8a0|g1.8", ShapeKit.sphere(0.014, -1.0, 8), Vector3(-0.065, 0.15, -0.232), Vector3.ZERO, 0.004),
			PropKit.pt("4a4a50", ShapeKit.box(Vector3(0.18, 0.012, 0.3), 0.004, 0.001), Vector3(0, 0.266, 0.03), Vector3.ZERO, 0.004),
		]
		for side: float in [-1.0, 1.0]:
			for z: float in [-0.13, 0.13]:
				bus.append(PropKit.pt("1e1c20", ShapeKit.cylinder(0.05, 0.05, 0.03, 12), Vector3(side * 0.1, 0.05, z), Vector3(0, 0, PI / 2.0), 0.008))
				bus.append(PropKit.pt("b8bcc4", ShapeKit.cylinder(0.024, 0.024, 0.034, 10), Vector3(side * 0.1, 0.05, z), Vector3(0, 0, PI / 2.0), 0.0))
		for k in 3:
			bus.append(PropKit.pt(cargo[(k + i) % cargo.size()], ShapeKit.box(Vector3(0.07, 0.05, 0.07), 0.012, 0.004), Vector3((k % 2 - 0.5) * 0.08, 0.298, -0.06 + k * 0.08), Vector3(0, k * 0.4, 0), 0.006))
		var node := PropKit.model("dash_danfo_%d" % i, bus)
		var actor := _actor(node, _tick_danfo, {"speed": 0.42, "offset": 2.4 - i * 1.6})
		var smoke := FxTextures.particles("puff", false, _scaled(10), 1.1, 0.14)
		smoke.local_coords = false
		smoke.position = Vector3(0.06, 0.08, 0.24)
		smoke.direction = Vector3.UP
		smoke.spread = 20.0
		smoke.initial_velocity_min = 0.2
		smoke.initial_velocity_max = 0.4
		smoke.gravity = Vector3(0, 0.2, 0)
		smoke.color_ramp = FxTextures.gradient([Color(0.62, 0.6, 0.6, 0.55), Color(0.72, 0.7, 0.7, 0.3), Color(0.82, 0.8, 0.8, 0.0)])
		smoke.emitting = true
		node.add_child(smoke)
		actor["smoke"] = smoke
	var dust := _fall("dot", false, 18, 0.08, [Color("d8c098"), Color("c8aa86"), Color("e8d8b8")], 0.25, Vector3(1.0, 0.0, 0.0), 0.0)
	dust.position.y = 4.0


func _tick_danfo(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 3.0) - 1.5
	_place_on_rim(node, along, true, 0.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.4 / PEOPLE_SCALE)
	node.position.y += 0.012 * absf(sin(t * 9.0 + float(actor["offset"])))
	(actor["smoke"] as CPUParticles3D).emitting = node.visible


## Meerkat Watch: meerkats pop up out of burrows round your half, stand on watch looking about, then
## duck back down; protea petals drift by.
func _meerkat_watch() -> void:
	var spots := [Vector2(-RIM_X - 0.55, 0.9), Vector2(-RIM_X - 0.6, 3.1), Vector2(RIM_X + 0.55, 1.4), Vector2(RIM_X + 0.6, 3.5), Vector2(-1.6, RIM_Z + 0.6), Vector2(2.2, RIM_Z + 0.6)]
	var mounds: Array = []
	for at: Vector2 in spots:
		mounds.append(PropKit.pt("c8a070", ShapeKit.cylinder(0.16, 0.34, 0.14, 12), Vector3(at.x, Board3D.GROUND_Y + 0.07, at.y), Vector3.ZERO, 0.01))
		mounds.append(PropKit.pt("3a2a20", ShapeKit.cylinder(0.11, 0.11, 0.02, 12), Vector3(at.x, Board3D.GROUND_Y + 0.14, at.y), Vector3.ZERO, 0.0))
	add_child(PropKit.model("meerkat_mounds", mounds))
	for i in spots.size():
		var parts := [
			PropKit.pt("c8a070", ShapeKit.capsule(0.055, 0.26, 12), Vector3(0, 0.13, 0), Vector3.ZERO, 0.01),
			PropKit.pt("e8d0a8", ShapeKit.capsule(0.04, 0.2, 10), Vector3(0, 0.13, 0.025), Vector3.ZERO, 0.0),
			PropKit.pt("c8a070", ShapeKit.sphere(0.045, 0.05, 10), Vector3(0, 0.29, 0.01), Vector3.ZERO, 0.008),
			PropKit.pt("c8a070", ShapeKit.cone(0.024, 0.06, 8), Vector3(0, 0.282, 0.06), Vector3(PI / 2.0, 0, 0), 0.006),
			PropKit.pt("2a2020", ShapeKit.sphere(0.008, -1.0, 6), Vector3(0, 0.285, 0.09), Vector3.ZERO, 0.0),
			PropKit.pt("4a3428", ShapeKit.sphere(0.016, 0.02, 6), Vector3(0.022, 0.3, 0.03), Vector3.ZERO, 0.0),
			PropKit.pt("4a3428", ShapeKit.sphere(0.016, 0.02, 6), Vector3(-0.022, 0.3, 0.03), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.007, -1.0, 6), Vector3(0.022, 0.302, 0.042), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.007, -1.0, 6), Vector3(-0.022, 0.302, 0.042), Vector3.ZERO, 0.0),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("c8a070", ShapeKit.capsule(0.012, 0.07, 6), Vector3(side * 0.035, 0.2, 0.04), Vector3(0.4, 0, side * 0.2), 0.005))
			parts.append(PropKit.pt("4a3428", ShapeKit.sphere(0.012, -1.0, 6), Vector3(side * 0.04, 0.315, -0.005), Vector3.ZERO, 0.004))
		var at: Vector2 = spots[i]
		var node := PropKit.model("watch_meerkat", parts)
		node.position = Vector3(at.x, Board3D.GROUND_Y + 0.14, at.y)
		node.scale = Vector3.ONE * 2.6
		_actor(node, _tick_meerkat, {"phase": i * 2.3, "base": node.position.y, "face": atan2(-at.x, -at.y + 2.0)})
	var petals := _fall("petal", false, 16, 0.16, [Color("f070a0"), Color("f6c0d0"), Color("f08a6a")], 0.4, Vector3(0.4, 0.0, 0.0), 200.0)
	petals.position.y = 4.0


func _tick_meerkat(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	# Up for a while, a quick duck down, then up again: the body rises out of the burrow.
	var cycle := fposmod(t * 0.18 + ph * 0.1, 1.0)
	var up := clampf(minf(cycle * 8.0, (0.82 - cycle) * 10.0), 0.0, 1.0)
	node.position.y = float(actor["base"]) - 0.75 * (1.0 - up)
	node.visible = up > 0.02
	node.rotation.y = float(actor["face"]) + 0.6 * sin(t * 0.9 + ph) * up


## Guinea Fowl Run: speckled guinea fowl scurry round the rim of your half in quick little runs,
## heads bobbing, while cocoa blossom drifts by.
func _guinea_fowl() -> void:
	for i in 4:
		var parts := [
			PropKit.pt("3a3a44", ShapeKit.sphere(0.12, 0.16, 14), Vector3(0, 0.17, 0.02), Vector3(0.25, 0, 0), 0.01),
			PropKit.pt("3a3a44", ShapeKit.sphere(0.08, 0.1, 10), Vector3(0, 0.19, 0.12), Vector3(0.6, 0, 0), 0.008),
			PropKit.pt("2a2a32", ShapeKit.cylinder(0.025, 0.03, 0.08, 6), Vector3(0, 0.26, -0.09), Vector3(-0.5, 0, 0), 0.006),
			PropKit.pt("a8c8e8", ShapeKit.sphere(0.035, 0.04, 10), Vector3(0, 0.3, -0.12), Vector3.ZERO, 0.006),
			PropKit.pt("c8a060", ShapeKit.cone(0.015, 0.045, 6), Vector3(0, 0.34, -0.115), Vector3(0.3, 0, 0), 0.004),
			PropKit.pt("e8c890", ShapeKit.cone(0.012, 0.03, 6), Vector3(0, 0.29, -0.16), Vector3(-PI / 2.0, 0, 0), 0.003),
			PropKit.pt("d83a2a", ShapeKit.sphere(0.012, 0.022, 6), Vector3(0, 0.27, -0.14), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.007, -1.0, 6), Vector3(0.025, 0.31, -0.135), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.007, -1.0, 6), Vector3(-0.025, 0.31, -0.135), Vector3.ZERO, 0.0),
		]
		for k in 22:
			var ang := k * 2.399
			var y := 0.11 + _bit(k) * 0.12
			var r := sqrt(maxf(0.0, 1.0 - pow((y - 0.17) / 0.085, 2.0))) * 0.118
			parts.append(PropKit.pt("fbfaf4", ShapeKit.sphere(0.009, -1.0, 4), Vector3(cos(ang) * r, y, 0.02 + sin(ang) * r * 1.05), Vector3.ZERO, 0.0))
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("8a8a90", ShapeKit.cylinder(0.008, 0.008, 0.1, 5), Vector3(side * 0.035, 0.05, 0.0), Vector3.ZERO, 0.004))
			parts.append(PropKit.pt("8a8a90", ShapeKit.box(Vector3(0.03, 0.008, 0.04), 0.004, 0.001), Vector3(side * 0.035, 0.004, -0.015), Vector3.ZERO, 0.003))
		var node := PropKit.model("run_guinea_fowl", parts)
		_actor(node, _tick_fowl, {"speed": 0.42, "offset": 0.9 - i * 0.55, "phase": i * 1.7})
	var blossom := _fall("dot", false, 18, 0.09, [Color("fbfaf4"), Color("f6e0e8"), Color("f2b420")], 0.35, Vector3(0.4, 0.0, 0.0), 0.0)
	blossom.position.y = 4.0


## A cheap repeatable 0..1 hash for scattering little dots on actors.
static func _bit(k: int) -> float:
	return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)


func _tick_fowl(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	# Quick runs with little stops.
	var walk := t * float(actor["speed"]) - 0.35 * maxf(0.0, sin(t * 0.9 + ph))
	var length := _rim_length()
	var along := fposmod(walk + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, t * 16.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (3.0 / PEOPLE_SCALE)
	node.rotation.x = -0.15 * absf(sin(t * 8.0 + ph))


## Gelada Troop: geladas lope round the rim of your half on all fours, manes swaying, while grass
## seeds drift by.
func _gelada_troop() -> void:
	for i in 3:
		var parts := [
			PropKit.pt("a87a48", ShapeKit.capsule(0.07, 0.24, 12), Vector3(0, 0.2, 0.04), Vector3(PI / 2.0 - 0.25, 0, 0), 0.01),
			PropKit.pt("c8985a", ShapeKit.sphere(0.1, 0.13, 12), Vector3(0, 0.25, -0.06), Vector3(0.3, 0, 0), 0.01),
			PropKit.pt("e83a3a", ShapeKit.sphere(0.036, 0.05, 8), Vector3(0, 0.2, -0.12), Vector3(0.4, 0, 0), 0.0),
			PropKit.pt("c8985a", ShapeKit.sphere(0.06, -1.0, 10), Vector3(0, 0.3, -0.14), Vector3.ZERO, 0.008),
			PropKit.pt("3a2a24", ShapeKit.sphere(0.04, 0.05, 10), Vector3(0, 0.29, -0.185), Vector3.ZERO, 0.006),
			PropKit.pt("5a4034", ShapeKit.sphere(0.022, 0.02, 8), Vector3(0, 0.275, -0.215), Vector3.ZERO, 0.0),
			PropKit.pt("fbfaf4", ShapeKit.sphere(0.009, -1.0, 6), Vector3(0.016, 0.305, -0.215), Vector3.ZERO, 0.0),
			PropKit.pt("fbfaf4", ShapeKit.sphere(0.009, -1.0, 6), Vector3(-0.016, 0.305, -0.215), Vector3.ZERO, 0.0),
			PropKit.pt("a87a48", ShapeKit.capsule(0.014, 0.22, 6), Vector3(0, 0.16, 0.24), Vector3(1.0, 0, 0), 0.005),
			PropKit.pt("6a4a2a", ShapeKit.sphere(0.02, 0.05, 6), Vector3(0, 0.07, 0.31), Vector3.ZERO, 0.004),
		]
		for k in 4:
			var at := Vector3((k % 2 - 0.5) * 0.1, 0.08, (k / 2 - 0.5) * 0.22 + 0.01)
			parts.append(PropKit.pt("a87a48", ShapeKit.cylinder(0.018, 0.016, 0.17, 6), at, Vector3.ZERO, 0.006))
			parts.append(PropKit.pt("3a2a24", ShapeKit.sphere(0.02, 0.016, 6), at + Vector3(0, -0.08, -0.008), Vector3.ZERO, 0.0))
		var node := PropKit.model("lope_gelada", parts)
		_actor(node, _tick_gelada, {"speed": 0.32, "offset": 1.6 - i * 0.9, "phase": i * 1.4})
	var seeds := _fall("dot", false, 20, 0.09, [Color("e0c060"), Color("f6d040"), Color("8ab850")], 0.3, Vector3(0.6, 0.0, 0.0), 0.0)
	seeds.position.y = 4.0


func _tick_gelada(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var ph: float = actor["phase"]
	var walk := t * float(actor["speed"]) - 0.4 * maxf(0.0, sin(t * 0.6 + ph))
	var length := _rim_length()
	var along := fposmod(walk + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, t * 7.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.4 / PEOPLE_SCALE)
	node.rotation.x = 0.06 * sin(t * 7.0 + ph)


## Lemur Leap: ring-tailed lemurs bound round the rim of your half, tails held high, while golden
## fireflies drift in the sunset.
func _lemur_leap() -> void:
	for i in 3:
		var parts := [
			PropKit.pt("9a948e", ShapeKit.capsule(0.06, 0.22, 12), Vector3(0, 0.18, 0.0), Vector3(PI / 2.0 - 0.3, 0, 0), 0.01),
			PropKit.pt("fbfaf6", ShapeKit.sphere(0.045, 0.12, 10), Vector3(0, 0.16, -0.03), Vector3(PI / 2.0 - 0.3, 0, 0), 0.0),
			PropKit.pt("9a948e", ShapeKit.sphere(0.055, -1.0, 12), Vector3(0, 0.27, -0.12), Vector3.ZERO, 0.008),
			PropKit.pt("fbfaf6", ShapeKit.sphere(0.045, 0.05, 10), Vector3(0, 0.265, -0.15), Vector3.ZERO, 0.0),
			PropKit.pt("9a948e", ShapeKit.cone(0.025, 0.05, 8), Vector3(0, 0.26, -0.19), Vector3(-PI / 2.0, 0, 0), 0.006),
			PropKit.pt("1e1c20", ShapeKit.sphere(0.012, -1.0, 6), Vector3(0, 0.262, -0.215), Vector3.ZERO, 0.0),
			PropKit.pt("1e1c20", ShapeKit.sphere(0.017, 0.018, 6), Vector3(0.022, 0.28, -0.16), Vector3.ZERO, 0.0),
			PropKit.pt("1e1c20", ShapeKit.sphere(0.017, 0.018, 6), Vector3(-0.022, 0.28, -0.16), Vector3.ZERO, 0.0),
			PropKit.pt("f6a020", ShapeKit.sphere(0.009, -1.0, 6), Vector3(0.022, 0.282, -0.172), Vector3.ZERO, 0.0),
			PropKit.pt("f6a020", ShapeKit.sphere(0.009, -1.0, 6), Vector3(-0.022, 0.282, -0.172), Vector3.ZERO, 0.0),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("9a948e", ShapeKit.cone(0.02, 0.04, 5), Vector3(side * 0.04, 0.32, -0.11), Vector3(0, 0, -side * 0.4), 0.005))
			parts.append(PropKit.pt("9a948e", ShapeKit.capsule(0.016, 0.14, 6), Vector3(side * 0.045, 0.08, 0.05), Vector3(-0.4, 0, 0), 0.006))
			parts.append(PropKit.pt("9a948e", ShapeKit.capsule(0.012, 0.12, 6), Vector3(side * 0.04, 0.09, -0.08), Vector3(0.4, 0, 0), 0.005))
		# The ringed tail, curving up and over.
		var prev := Vector3(0, 0.2, 0.12)
		for k in 12:
			var t := (k + 1) / 12.0
			var at := Vector3(0, 0.2 + sin(t * PI * 0.8) * 0.42, 0.12 + t * 0.2 - t * t * 0.12)
			var mid := (prev + at) * 0.5
			var dir := at - prev
			parts.append(PropKit.pt("1e1c20" if k % 2 == 0 else "fbfaf6", ShapeKit.cylinder(0.022, 0.022, dir.length() + 0.004, 8), mid, Vector3(atan2(dir.z, dir.y), 0, 0), 0.006))
			prev = at
		var node := PropKit.model("leap_lemur_%d" % (i % 2), parts)
		_actor(node, _tick_lemur, {"speed": 0.48, "offset": 0.8 - i * 0.9, "phase": i * 0.8})
	var flies := _fall("sparkle", true, 16, 0.1, [Color("ffd870"), Color("ffb850"), Color("fff0b0")], 0.2, Vector3(0.3, 0.0, 0.0), 0.0)
	flies.position.y = 3.0


func _tick_lemur(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var hop := fposmod(t * 1.5 + float(actor["phase"]), 1.0)
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, 0.0)
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.4 / PEOPLE_SCALE)
	node.position.y += 0.28 * sin(hop * PI)
	node.rotation.x = 0.2 * cos(hop * PI)


## Camel Caravan: camels in tasselled saddle cloths sway slowly round the rim of your half in a line,
## while golden sand drifts by.
func _camel_caravan() -> void:
	for i in 3:
		var parts := [
			PropKit.pt("d0a068", ShapeKit.capsule(0.08, 0.32, 12), Vector3(0, 0.36, 0.02), Vector3(PI / 2.0, 0, 0), 0.01),
			PropKit.pt("d0a068", ShapeKit.sphere(0.09, 0.12, 12), Vector3(0, 0.44, 0.03), Vector3.ZERO, 0.01),
			PropKit.pt("b0302a", ShapeKit.sphere(0.1, 0.06, 12), Vector3(0, 0.48, 0.03), Vector3.ZERO, 0.006),
			PropKit.pt("d0a068", ShapeKit.capsule(0.04, 0.24, 10), Vector3(0, 0.44, -0.2), Vector3(-0.5, 0, 0), 0.01),
			PropKit.pt("d0a068", ShapeKit.capsule(0.04, 0.13, 10), Vector3(0, 0.55, -0.28), Vector3(-1.6, 0, 0), 0.01),
			PropKit.pt("1d1736", ShapeKit.sphere(0.009, -1.0, 6), Vector3(0.032, 0.575, -0.27), Vector3.ZERO, 0.0),
			PropKit.pt("1d1736", ShapeKit.sphere(0.009, -1.0, 6), Vector3(-0.032, 0.575, -0.27), Vector3.ZERO, 0.0),
			PropKit.pt("f0c040", ShapeKit.torus(0.035, 0.045, 10, 3), Vector3(0, 0.54, -0.31), Vector3(-1.6, 0, 0), 0.0),
			PropKit.pt("d0a068", ShapeKit.cylinder(0.01, 0.01, 0.16, 5), Vector3(0, 0.33, 0.21), Vector3(0.4, 0, 0), 0.004),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(PropKit.pt("b0302a", ShapeKit.box(Vector3(0.012, 0.09, 0.18), 0.006, 0.002), Vector3(side * 0.085, 0.4, 0.03), Vector3.ZERO, 0.004))
			for k in 4:
				parts.append(PropKit.pt("f0c040", ShapeKit.sphere(0.01, 0.022, 6), Vector3(side * 0.088, 0.35, -0.03 + k * 0.04), Vector3.ZERO, 0.0))
			parts.append(PropKit.pt("d0a068", ShapeKit.cone(0.012, 0.03, 4), Vector3(side * 0.025, 0.6, -0.25), Vector3.ZERO, 0.004))
		for k in 4:
			var at := Vector3((k % 2 - 0.5) * 0.1, 0.15, (k / 2 - 0.5) * 0.26 + 0.02)
			parts.append(PropKit.pt("d0a068", ShapeKit.cylinder(0.016, 0.014, 0.3, 6), at, Vector3.ZERO, 0.006))
			parts.append(PropKit.pt("8a6a4a", ShapeKit.sphere(0.02, 0.014, 6), at + Vector3(0, -0.15, -0.005), Vector3.ZERO, 0.0))
		var node := PropKit.model("caravan_camel", parts)
		_actor(node, _tick_camel, {"speed": 0.2, "offset": 3.0 - i * 0.8, "phase": i * 0.7})
	var sand := _fall("dot", false, 22, 0.08, [Color("e8c080"), Color("f6dca0"), Color("dcb070")], 0.25, Vector3(1.2, 0.0, 0.0), 0.0)
	sand.position.y = 4.0


func _tick_camel(actor: Dictionary, t: float, _delta: float) -> void:
	var node: Node3D = actor["node"]
	var length := _rim_length()
	var along := fposmod(t * float(actor["speed"]) + float(actor["offset"]), length + 2.0) - 1.0
	_place_on_rim(node, along, true, t * 4.0 + float(actor["phase"]))
	if node.visible:  # Off the rim it keeps its last scale; don't keep growing it.
		node.scale = node.scale * (2.2 / PEOPLE_SCALE)
	node.rotation.z = 0.06 * sin(t * 2.0 + float(actor["phase"]))
