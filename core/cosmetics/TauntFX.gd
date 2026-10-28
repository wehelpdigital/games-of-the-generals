class_name TauntFX
extends Node3D
## Taunts: cheeky things a player lobs into the opponent's half of the board (a cream pie, a
## rotten tomato, a cartoon poo...). A shop product. Each taunt is built from simple meshes in
## code, flies a lively arc from high behind the thrower's back row, lands on a random tile of the
## other half and splats: a flat cartoon splat on the board, a burst of bits and a comic word. It
## lingers a few seconds, then fades and frees itself. No physics bodies are added, so piece
## picking keeps working, and at most MAX_PER_BOARD taunts exist per board (oldest goes first).
##
##     TauntFX.throw(board, Ranks.WHITE, "cream_pie")

const INK := Color("1d1736")
const MAX_PER_BOARD := 3
const FLIGHT_TIME := 1.0
const LINGER := 3.2
const FADE := 0.6
const DECAL_Y := 0.03
const FONT_PATH := "res://assets/fonts/LilitaOne-Regular.ttf"

const STYLES := {
	"cream_pie": {"name": "Cream Pie", "rarity": "common", "collection": "toys_fun", "desc": "A classic pie to the face of their army.",
		"swatch": [Color("fff8ec"), Color("d9a25f"), Color("e8243c")]},
	"rotten_tomato": {"name": "Rotten Tomato", "rarity": "common", "collection": "toys_fun", "desc": "Boo! Get off the board!",
		"swatch": [Color("e04a32"), Color("9bb84a"), Color("ffd23f")]},
	"egg": {"name": "Egg Toss", "rarity": "common", "collection": "toys_fun", "desc": "Crack! Yolk all over their side.",
		"swatch": [Color("fffaf0"), Color("ffc21a"), Color("e8d9b8")]},
	"snowball": {"name": "Snowball", "rarity": "common", "collection": "ice_snow", "desc": "A cold, fluffy POOF.",
		"swatch": [Color("f4fbff"), Color("bfe3ff"), Color("6fb6ff")]},
	"water_balloon": {"name": "Water Balloon", "rarity": "common", "collection": "ocean_water", "desc": "Sploosh! Everybody gets wet.",
		"swatch": [Color("4fb8ff"), Color("bfe8ff"), Color("2f7fd8")]},
	"mud_ball": {"name": "Mud Ball", "rarity": "common", "collection": "nature_garden", "desc": "A big, sloppy SPLUT of mud.",
		"swatch": [Color("6b4a2b"), Color("8a6440"), Color("3f2a17")]},
	"banana_peel": {"name": "Banana Peel", "rarity": "common", "collection": "toys_fun", "desc": "Mind your step, General.",
		"swatch": [Color("ffe14d"), Color("c99a2e"), Color("6b4a2b")]},
	"poop": {"name": "Cartoon Poo", "rarity": "rare", "collection": "toys_fun", "desc": "PLOP. It has googly eyes. Flies included.",
		"swatch": [Color("8a5530"), Color("5a3218"), Color("9be15d")]},
	"slime": {"name": "Slime Blob", "rarity": "rare", "collection": "zombie_outbreak", "desc": "A jiggly green blob that stares back.",
		"swatch": [Color("7dff5a"), Color("3fbf2a"), Color("d8ffc8")]},
	"rubber_chicken": {"name": "Rubber Chicken", "rarity": "rare", "collection": "toys_fun", "desc": "SQUAWK! Feathers everywhere.",
		"swatch": [Color("ffd23f"), Color("ff3b3b"), Color("ff9f1c")]},
	"paint_bomb": {"name": "Paint Bomb", "rarity": "rare", "collection": "street_graffiti", "desc": "KA-SPLASH! Three colours of paint.",
		"swatch": [Color("ff4f8b"), Color("3d8bff"), Color("ffd23f"), Color("2d2a44")]},
	"stink_cloud": {"name": "Stink Cloud", "rarity": "rare", "collection": "zombie_outbreak", "desc": "A lingering green PEE-YEW.",
		"swatch": [Color("9be15d"), Color("cfff9a"), Color("5a8a2a")]},
	"kiss": {"name": "Blown Kiss", "rarity": "rare", "collection": "cute_candy", "desc": "MWAH! A lipstick kiss and floating hearts.",
		"swatch": [Color("ff3b6b"), Color("ff9ec7"), Color("e8243c")]},
	"confetti_cannon": {"name": "Confetti Popper", "rarity": "epic", "collection": "toys_fun", "desc": "TA-DA! Celebrate a little too early.",
		"swatch": [Color("ff4f8b"), Color("ffd23f"), Color("3d8bff"), Color("27c98f")]},
	"honk": {"name": "Clown Horn", "rarity": "epic", "collection": "toys_fun", "desc": "HONK! HONK! Right in their ear.",
		"swatch": [Color("ff3b3b"), Color("ffc93c"), Color("1d1736")]},
	"glitter_bomb": {"name": "Glitter Bomb", "rarity": "legendary", "collection": "magical_sparkle", "desc": "A gift box that explodes into glitter. BLING!",
		"swatch": [Color("ff8ec0"), Color("ffd23f"), Color("b05cff"), Color("6fe3ff")]},
	# Holidays.
	"candy_corn": {"name": "Candy Corn", "rarity": "common", "season": "halloween", "desc": "A handful of candy corn rains on their side. CRUNCH!",
		"swatch": [Color("ffffff"), Color("ff8a1f"), Color("ffd23f")]},
	"fruitcake": {"name": "Fruitcake", "rarity": "rare", "season": "christmas", "desc": "Nobody wants it. Now they have it. THUD.",
		"swatch": [Color("8a4a1e"), Color("e8344e"), Color("2f8f4e"), Color("fff6e8")]},
	"torotot": {"name": "Torotot", "rarity": "common", "season": "new_year", "desc": "A New Year party horn that won't stop tooting.",
		"swatch": [Color("ff3d7f"), Color("ffcf3f"), Color("3d8bff")]},
	"love_letter": {"name": "Love Letter", "rarity": "common", "season": "valentines", "desc": "A pink envelope sealed with a heart. XOXO!",
		"swatch": [Color("fff6f8"), Color("ff7aa0"), Color("ff2f5f")]},
	"red_envelope": {"name": "Red Envelope", "rarity": "rare", "season": "lunar_new_year", "desc": "A lucky red envelope that bursts into gold coins.",
		"swatch": [Color("e8282e"), Color("ffcf3f"), Color("7a0f0f")]},
	"pumpkin_pie": {"name": "Pumpkin Pie", "rarity": "common", "season": "thanksgiving", "desc": "A spiced pumpkin pie with a dollop of cream, straight to the face.",
		"swatch": [Color("e8892a"), Color("d9a25f"), Color("fff8ec")]},
	"beach_ball": {"name": "Beach Ball", "rarity": "common", "season": "summer", "desc": "BOING! A big striped beach ball bounces onto their side.",
		"swatch": [Color("ff4f5a"), Color("ffcf3f"), Color("3d8bff"), Color("ffffff")]},
	"palayok": {"name": "Palayok", "rarity": "rare", "season": "fiesta", "desc": "The fiesta clay pot breaks open and sweets spill everywhere.",
		"swatch": [Color("c8643a"), Color("8a3a1e"), Color("ff8ec0"), Color("ffcf3f")]},
	# Themed collections.
	"wave_splash": {"name": "Wave Splash", "rarity": "rare", "collection": "great_wave", "desc": "A curl of sea water crashes down. Foam everywhere!",
		"swatch": [Color("3f6aae"), Color("ffffff"), Color("8fc6ff")]},
	"cannonball": {"name": "Cannonball", "rarity": "epic", "collection": "treasure_seas", "desc": "An iron ball with a lit fuse. KA-THOOM! Scorch marks and smoke.",
		"swatch": [Color("2a2d40"), Color("ffb020"), Color("c9c2b0")]},
	"smoke_bomb": {"name": "Smoke Bomb", "rarity": "rare", "collection": "ninja_clan", "desc": "POOF! A purple cloud swallows the spot and throwing stars scatter.",
		"swatch": [Color("2a2350"), Color("8a7aa8"), Color("c9d2de")]},
	# The big batch: floods, missiles, drones and other nonsense. All cartoon, all harmless.
	"flash_flood": {"name": "Flash Flood", "rarity": "epic", "collection": "sky_weather", "desc": "A rain cloud parks over their side and floods it. A rubber duck floats by.",
		"swatch": [Color("6fd0ff"), Color("8a94a6"), Color("ffd23f")]},
	"mega_missile": {"name": "Mega Missile", "rarity": "legendary", "collection": "military_classic", "desc": "A chunky cartoon missile and a big orange KA-BOOM puff.",
		"swatch": [Color("f2f2f2"), Color("e63946"), Color("ffb020")]},
	"drone_drop": {"name": "Drone Drop", "rarity": "epic", "collection": "cyber_neon", "desc": "A toy drone hovers over their side, drops a paint bomb and zips off.",
		"swatch": [Color("2a2d40"), Color("2ef6ff"), Color("ff4f8b")]},
	"bird_drop": {"name": "Bird Drop", "rarity": "common", "collection": "nature_garden", "desc": "Something white falls from the sky. A feather drifts down after it.",
		"swatch": [Color("f7f7f2"), Color("8a9a6a"), Color("d8dde6")]},
	"tomato_volley": {"name": "Tomato Volley", "rarity": "rare", "collection": "toys_fun", "desc": "Not one tomato. Three.",
		"swatch": [Color("e04a32"), Color("ff6a4a"), Color("9bb84a")]},
	"egg_dozen": {"name": "Dozen Eggs", "rarity": "rare", "collection": "toys_fun", "desc": "A whole carton, cracked all over their side.",
		"swatch": [Color("c8b48a"), Color("fffaf0"), Color("ffc21a")]},
	"paper_airplane": {"name": "Paper Airplane", "rarity": "common", "collection": "classics", "desc": "A folded note glides in. It just says HA.",
		"swatch": [Color("fbfbff"), Color("e9eef7"), Color("3d8bff")]},
	"spitball": {"name": "Spitball", "rarity": "common", "collection": "classics", "desc": "PTOO! Small, soggy and very rude.",
		"swatch": [Color("eef3f7"), Color("cfe0ee"), Color("9fb4c8")]},
	"foghorn": {"name": "Foghorn", "rarity": "rare", "collection": "treasure_seas", "desc": "BWAAAMP! A brass horn blasts rings of noise across their side.",
		"swatch": [Color("e8b850"), Color("e63946"), Color("ffb020")]},
	"whoopee_cushion": {"name": "Whoopee Cushion", "rarity": "rare", "collection": "toys_fun", "desc": "It lands, it deflates, and everyone hears it.",
		"swatch": [Color("ff8ec0"), Color("ff6fa8"), Color("cfff9a")]},
	"duck_shower": {"name": "Duck Shower", "rarity": "epic", "collection": "toys_fun", "desc": "It's raining rubber ducks. QUACK!",
		"swatch": [Color("ffd23f"), Color("ff8a1f"), Color("6fd0ff")]},
	"fish_slap": {"name": "Fish Slap", "rarity": "rare", "collection": "ocean_water", "desc": "A wet fish lands with a SLAP and flops about.",
		"swatch": [Color("6c8ba8"), Color("4f6a88"), Color("8fc6ff")]},
	"ink_pot": {"name": "Ink Pot", "rarity": "rare", "collection": "samurai_ronin", "desc": "A pot of calligraphy ink, spilled all over their side.",
		"swatch": [Color("1d1736"), Color("2a2350"), Color("8a5a2a")]},
	"lightning_zap": {"name": "Lightning Zap", "rarity": "epic", "collection": "sky_weather", "desc": "A grumpy little cloud zaps their side. Twice.",
		"swatch": [Color("5a5f74"), Color("ffe066"), Color("ffffff")]},
	"anvil_drop": {"name": "Anvil Drop", "rarity": "epic", "collection": "classics", "desc": "The classic. CLANG!",
		"swatch": [Color("4a4f5e"), Color("3a3f4e"), Color("ffe14d")]},
	"piano_drop": {"name": "Piano Drop", "rarity": "legendary", "collection": "concert_stage", "desc": "An upright piano lands on their side. PLONK! Notes everywhere.",
		"swatch": [Color("5a3218"), Color("fbfbf5"), Color("1d1736")]},
	"ufo_beam": {"name": "UFO Beam", "rarity": "epic", "collection": "space_opera", "desc": "A saucer beams down, leaves a crop circle and zooms off.",
		"swatch": [Color("c9d2de"), Color("4dffb0"), Color("ffcf3f")]},
	"tiny_tornado": {"name": "Tiny Tornado", "rarity": "rare", "collection": "sky_weather", "desc": "A pocket-sized twister spins around their side.",
		"swatch": [Color("dff3ff"), Color("b9c2d6"), Color("8ac44a")]},
	"bee_swarm": {"name": "Bee Swarm", "rarity": "rare", "collection": "nature_garden", "desc": "A beehive lands. The bees are not happy about it. BZZZ!",
		"swatch": [Color("e8b850"), Color("ffd23f"), Color("1d1736")]},
	"slime_bucket": {"name": "Slime Bucket", "rarity": "epic", "collection": "zombie_outbreak", "desc": "A whole bucket of green slime, tipped out upside down.",
		"swatch": [Color("7dff5a"), Color("8a94a6"), Color("3fbf2a")]},
	"gum_splat": {"name": "Bubble Gum", "rarity": "common", "collection": "cute_candy", "desc": "A pink bubble grows, and grows, and POPS.",
		"swatch": [Color("ff8ec0"), Color("ffc0dc"), Color("ff4f8b")]},
	"jelly_wobble": {"name": "Jelly Cube", "rarity": "rare", "collection": "cute_candy", "desc": "A wobbly jelly that won't stop wobbling.",
		"swatch": [Color("ff5a80"), Color("ffc0d0"), Color("ffffff")]},
	"popcorn_pop": {"name": "Popcorn Party", "rarity": "common", "collection": "toys_fun", "desc": "A tub of popcorn tips over and keeps popping.",
		"swatch": [Color("fbfbf5"), Color("e63946"), Color("ffd23f")]},
	# Content wave 3: Pinoy favourites, weather, critters and toys, a few big shows.
	"tsinelas": {"name": "Flying Tsinelas", "rarity": "common", "collection": "pinoy_life", "desc": "A rubber slipper lands with a PAK! Then its pair follows.",
		"swatch": [Color("2f6bd8"), Color("ffffff"), Color("e8344e")]},
	"jeepney_joyride": {"name": "Jeepney Joyride", "rarity": "legendary", "collection": "pinoy_life", "desc": "A mini jeepney lands on their side and does laps, honking, until... Para!",
		"swatch": [Color("dde1e8"), Color("e8344e"), Color("2f6bd8"), Color("ffd23f")]},
	"halo_halo": {"name": "Halo-Halo Spill", "rarity": "rare", "collection": "pinoy_life", "desc": "A tall glass of halo-halo tips over: shaved ice, ube, leche flan and all.",
		"swatch": [Color("f4fbff"), Color("8a4ac8"), Color("ffe680"), Color("e8344e")]},
	"tabo_splash": {"name": "Tabo Splash", "rarity": "common", "collection": "pinoy_life", "desc": "The trusty water dipper lands upside down. SPLISH.",
		"swatch": [Color("3d8bff"), Color("6fd0ff"), Color("ffffff")]},
	"hailstorm": {"name": "Hailstorm", "rarity": "rare", "collection": "sky_weather", "desc": "A grumpy cloud pelts their side with hailstones that bounce everywhere.",
		"swatch": [Color("6a7488"), Color("f4fbff"), Color("bfe3ff")]},
	"pocket_volcano": {"name": "Pocket Volcano", "rarity": "epic", "collection": "lava_fire", "desc": "A little volcano lands on their side and erupts. And erupts again.",
		"swatch": [Color("8a5a3a"), Color("ff7a1a"), Color("ffd23f")]},
	"meteor_shower": {"name": "Meteor Shower", "rarity": "epic", "collection": "space_opera", "desc": "A flaming rock, then two more: three smoking craters on their side.",
		"swatch": [Color("5a4a4a"), Color("ff8a1f"), Color("fff36b")]},
	"whack_a_mole": {"name": "Whack-a-Mole", "rarity": "epic", "collection": "toys_fun", "desc": "Three holes, cheeky moles popping in and out. Nyah nyah, can't catch us.",
		"swatch": [Color("8a6440"), Color("ff8ec0"), Color("6b4a2b")]},
	"crab_scuttle": {"name": "Crab Scuttle", "rarity": "common", "collection": "ocean_water", "desc": "A red crab scuttles back and forth across their side, snapping its claws.",
		"swatch": [Color("e8443a"), Color("ff8a6a"), Color("8fc6ff")]},
	"spaghetti": {"name": "Spaghetti Splat", "rarity": "common", "collection": "toys_fun", "desc": "A whole plate of spaghetti and meatballs, upside down. SPLOOT.",
		"swatch": [Color("f2c94c"), Color("d63a2a"), Color("7a3a1e")]},
	"alarm_clock": {"name": "Alarm Clock", "rarity": "common", "collection": "classics", "desc": "A twin-bell alarm clock lands and won't stop ringing. Wake up!",
		"swatch": [Color("e8344e"), Color("ffcf3f"), Color("fbfbf5")]},
	"kaiju_stomp": {"name": "Kaiju Stomp", "rarity": "epic", "collection": "kaiju_attack", "desc": "A giant clawed foot stomps their side, leaves a print, and lifts away.",
		"swatch": [Color("5a8a3a"), Color("f4ead2"), Color("7a7a7a")]},
	"message_bottle": {"name": "Message in a Bottle", "rarity": "common", "collection": "treasure_seas", "desc": "A bottle washes up on their side. The cork pops, the note unrolls: HA HA!",
		"swatch": [Color("66cc8c"), Color("f2e6c8"), Color("c8a070")]},
	"disco_ball": {"name": "Disco Ball", "rarity": "legendary", "collection": "concert_stage", "desc": "A disco ball drops in over their side and spins, throwing dancing lights.",
		"swatch": [Color("c9d2de"), Color("ff8ec0"), Color("9cf6ff"), Color("ffe066")]},
	"spray_tag": {"name": "Spray Tag", "rarity": "rare", "collection": "street_graffiti", "desc": "A spray can lands and tags their side with a dripping neon crown.",
		"swatch": [Color("ff3bd6"), Color("4dffb0"), Color("1d1736")]},
	"windup_robot": {"name": "Wind-Up Robot", "rarity": "rare", "collection": "giant_robots", "desc": "A tin robot lands, its key turning, and marches a lap of their side.",
		"swatch": [Color("c9d2de"), Color("3d8bff"), Color("e8344e")]},
	"tumbleweed": {"name": "Tumbleweed", "rarity": "common", "collection": "wild_west", "desc": "A tumbleweed bounces across their side. Awkward silence.",
		"swatch": [Color("c8a066"), Color("8a6a3a"), Color("e8d0a0")]},
	"cuckoo_bomb": {"name": "Cuckoo Bomb", "rarity": "epic", "collection": "steampunk", "desc": "A brass clock bomb lands. Tick... tock... CUCKOO! A bird pops out on a spring.",
		"swatch": [Color("c8943a"), Color("fbfbf5"), Color("ffd23f")]},
	"tp_prank": {"name": "TP Prank", "rarity": "rare", "collection": "toys_fun", "desc": "A roll of toilet paper unrolls streamers all over their side.",
		"swatch": [Color("fbfbf5"), Color("c8a070"), Color("eef0f4")]},
	"rubber_stamp": {"name": "Rubber Stamp", "rarity": "rare", "collection": "military_classic", "desc": "A big rubber stamp thumps down and leaves a red DENIED mark.",
		"swatch": [Color("e8344e"), Color("a8743a"), Color("2a2d40")]},
	"zombie_wave": {"name": "Zombie Wave", "rarity": "rare", "collection": "zombie_outbreak", "desc": "A clod of earth lands and a zombie hand pops up to wave hello.",
		"swatch": [Color("7aa83a"), Color("6a4a7a"), Color("6a4a3a")]},
	"pot_of_gold": {"name": "Pot of Gold", "rarity": "epic", "collection": "magical_sparkle", "desc": "A pot of gold lands, coins hop out, and a rainbow rises from it.",
		"swatch": [Color("2a2830"), Color("ffcf3f"), Color("ff4d6d"), Color("3d8bff")]},
	"pixel_bomb": {"name": "8-Bit Bomb", "rarity": "rare", "collection": "arcade_8bit", "desc": "A blocky bomb blows into chunky pixels. +100 points!",
		"swatch": [Color("2a2830"), Color("ffb020"), Color("ff4d6d")]},
	"mushroom_ring": {"name": "Mushroom Potion", "rarity": "rare", "collection": "fantasy_kingdom", "desc": "A potion bottle shatters and a fairy ring of toadstools sprouts.",
		"swatch": [Color("b07ae0"), Color("e8344e"), Color("fbf3e0")]},
	"paratrooper": {"name": "Paratrooper", "rarity": "legendary", "collection": "military_classic", "desc": "A toy soldier parachutes onto their side, plants a flag and salutes.",
		"swatch": [Color("6f8a3a"), Color("f2f2f2"), Color("e8344e")]},
	"chocolate_box": {"name": "Box of Chocolates", "rarity": "rare", "season": "valentines", "desc": "A heart-shaped box lands, the lid pops, and chocolates roll out.",
		"swatch": [Color("e8344e"), Color("5a3218"), Color("ffcf3f")]},
	"sandcastle": {"name": "Sandcastle", "rarity": "common", "season": "summer", "desc": "A sand bucket lands upside down, lifts, and leaves a sandcastle behind.",
		"swatch": [Color("ffcf3f"), Color("f2d79a"), Color("e8344e")]},
	"snowman": {"name": "Snowman", "rarity": "rare", "season": "christmas", "desc": "A snowball lands and builds itself into a snowman, scarf and all.",
		"swatch": [Color("f7fbff"), Color("e8344e"), Color("ff8a1f")]},
	"haunted_pumpkin": {"name": "Haunted Pumpkin", "rarity": "rare", "season": "halloween", "desc": "A glowing jack-o'-lantern lands, giggles, and lets the bats out.",
		"swatch": [Color("ff7a12"), Color("ffd23f"), Color("2a1f3a")]},
	"firecracker_string": {"name": "Firecracker String", "rarity": "rare", "season": "lunar_new_year", "desc": "A string of firecrackers lands and they hop and pop one by one.",
		"swatch": [Color("e8282e"), Color("ffcf3f"), Color("fff36b")]},
	# World Cultures (WorldCultures).
	"dragon_dance": {"name": "Dancing Dragon", "rarity": "epic", "collection": "world_china", "desc": "A dancing dragon in red and gold lands on their side and weaves through their pieces, rippling from head to tail. ROAR!",
		"swatch": [Color("d82a2a"), Color("f0c030"), Color("2a9a5a")]},
	"hat_frisbee": {"name": "Hat Frisbee", "rarity": "rare", "collection": "world_vietnam", "desc": "A conical leaf hat sails in spinning like a frisbee, skids across their side and wobbles to a stop. WHOOSH!",
		"swatch": [Color("f0dca0"), Color("c8a868"), Color("e83a6a")]},
	"elephant_splash": {"name": "Trunk Spray", "rarity": "epic", "collection": "world_thailand", "desc": "A little elephant lands on their side and sprays a fountain of water from its trunk, for the water festival. SPLOOSH!",
		"swatch": [Color("8a90a8"), Color("4ac8f0"), Color("ff8ab8")]},
	"ddakji_flip": {"name": "Ddakji Flip", "rarity": "rare", "collection": "world_korea", "desc": "A folded paper tile slams down on their side so hard it flips right over. TTAK!",
		"swatch": [Color("2a5ab8"), Color("e8342c"), Color("fbf7ee")]},
	"hot_chili": {"name": "Hot Chili", "rarity": "rare", "collection": "world_mexico", "desc": "A fiery red chili lands on their side, steams, puffs flames and hops about. ¡PICA!",
		"swatch": [Color("e8242e"), Color("3f8a3a"), Color("ff8a1f")]},
	"holi_colours": {"name": "Colour Splash", "rarity": "epic", "collection": "world_india", "desc": "A bag of festival colour powder lands and bursts into clouds of pink, yellow, green and blue all over their side.",
		"swatch": [Color("ff3d8a"), Color("ffd23f"), Color("27b86a"), Color("2f8ae8")]},
	"gamelan_gong": {"name": "Gong Strike", "rarity": "epic", "collection": "world_indonesia", "desc": "A bronze gong in its carved frame lands on their side and gets a mighty strike. GONNNG!",
		"swatch": [Color("c8902a"), Color("b8282e"), Color("e8b43a")]},
	"takraw_kick": {"name": "Sepak Takraw", "rarity": "rare", "collection": "world_malaysia", "desc": "A woven rattan ball comes in off a flying overhead kick and bounces about their side. SEPAK!",
		"swatch": [Color("d8b060"), Color("c89a48"), Color("e8243e")]},
	"matryoshka_pop": {"name": "Matryoshka Pop", "rarity": "epic", "collection": "world_russia", "desc": "A nesting doll lands and opens: out hops a smaller one, and a smaller one, and a tiny one. POP! POP! POP!",
		"swatch": [Color("d8342c"), Color("f0b830"), Color("2f6bd8"), Color("2fa86a")]},
	"football_volley": {"name": "Football Volley", "rarity": "epic", "collection": "world_brazil", "desc": "A football bounces onto their side, keepy-uppy, keepy-uppy... and into a goal that pops up behind it. GOOOL!",
		"swatch": [Color("ffffff"), Color("1d1a22"), Color("12a05a"), Color("ffcf1f")]},
	"taiko_drum": {"name": "Taiko Drum", "rarity": "rare", "collection": "world_japan", "desc": "A festival drum thumps down on their side. DON! DON! DON! Cherry petals fly with every beat.",
		"swatch": [Color("b8402a"), Color("f4e8cc"), Color("ffc2da")]},
	"gelato_drop": {"name": "Gelato Drop", "rarity": "rare", "collection": "world_italy", "desc": "A three-scoop gelato cone tumbles in and lands scoops-first on their side: pistachio, strawberry and lemon everywhere. SPLAT!",
		"swatch": [Color("a8d878"), Color("ff8aa8"), Color("e0a860")]},
	"baguette_bonk": {"name": "Baguette Bonk", "rarity": "rare", "collection": "world_france", "desc": "A long crusty baguette spins in and bonks down on their side, bouncing twice in a puff of crumbs and flour. BONK!",
		"swatch": [Color("d8964a"), Color("f2d8a0"), Color("fff6e0")]},
	"fan_snap": {"name": "Fan Snap", "rarity": "rare", "collection": "world_spain", "desc": "A folded fan sails in spinning, lands on their side and snaps open in red and black with a flourish of petals. SNAP!",
		"swatch": [Color("c8102e"), Color("1d1a22"), Color("e8c060")]},
	"bowled_out": {"name": "Bowled Out", "rarity": "rare", "collection": "world_uk", "desc": "A red cricket ball bounces in and knocks their stumps flying, the bails spinning up into the air. HOWZAT!",
		"swatch": [Color("b81c2a"), Color("f0d8a0"), Color("7ab84a")]},
	"pretzel_bounce": {"name": "Pretzel Bounce", "rarity": "rare", "collection": "world_germany", "desc": "A giant salted pretzel flips in, lands flat on their side and bounces three times, scattering salt everywhere. BOING!",
		"swatch": [Color("c8843a"), Color("fbfbf6"), Color("8a4a1e")]},
	"clog_clomp": {"name": "Clog Clomp", "rarity": "rare", "collection": "world_netherlands", "desc": "A big yellow wooden clog lands on their side and stomps three times, shaking tulip petals loose. KLOMP!",
		"swatch": [Color("f2c03a"), Color("5a3a24"), Color("e8243a")]},
	"hurley_whack": {"name": "Hurley Whack", "rarity": "rare", "collection": "world_ireland", "desc": "A leather ball drops onto their side and a hurley swings in from nowhere and whacks it away across the board. WHACK!",
		"swatch": [Color("f2ece0"), Color("c8a068"), Color("1f7a4a")]},
	"simit_toss": {"name": "Simit Toss", "rarity": "rare", "collection": "world_turkey", "desc": "A sesame bread ring lands on its edge on their side and settles like a dropped coin, whirling round faster and faster until it lies flat, scattering sesame. SIMIT!",
		"swatch": [Color("c8843a"), Color("f6e6b8"), Color("8a4a1e")]},
	"yarn_bomb": {"name": "Yarn Bomb", "rarity": "rare", "collection": "world_peru", "desc": "A big ball of alpaca yarn bounces onto their side and rolls away, unwinding a woven stripe across the squares and shedding pompoms. YARN BOMB!",
		"swatch": [Color("c8306a"), Color("f2b42a"), Color("1a8a8a")]},
	"empanada_toss": {"name": "Empanada Toss", "rarity": "rare", "collection": "world_argentina", "desc": "A golden empanada with a crimped edge lands on their side, bounces twice and lets off a puff of steam, scattering crumbs. YUM!",
		"swatch": [Color("d8964a"), Color("c07a34"), Color("fbf8f0")]},
	"fastball": {"name": "Fastball", "rarity": "rare", "collection": "world_usa", "desc": "A baseball comes whizzing in and a big leather catcher's mitt pops up on their side and snaps it out of the air in a puff of dust. STRIKE!",
		"swatch": [Color("fbf8f0"), Color("c8302a"), Color("a8642a")]},
	"slapshot": {"name": "Slapshot", "rarity": "rare", "collection": "world_canada", "desc": "A hockey puck smacks down on their side and shoots across the squares, spinning, scraping a white streak of ice behind it in a spray of ice chips. SLAPSHOT!",
		"swatch": [Color("1d1a22"), Color("eaf6ff"), Color("b8301e")]},
	"coconut_crack": {"name": "Coconut Crack", "rarity": "rare", "collection": "world_caribbean", "desc": "A hairy brown coconut thumps down on their side and cracks clean in two, the white halves rocking apart in a splash of coconut water. CRACK!",
		"swatch": [Color("6a4a2a"), Color("fbf8f0"), Color("bfe8ff")]},
	"sausage_sizzle": {"name": "Sausage Sizzle", "rarity": "rare", "collection": "world_australia", "desc": "A sausage on a slice of bread with fried onions and a zigzag of red sauce slaps down on their side, sizzling, in little puffs of barbecue smoke. SIZZLE!",
		"swatch": [Color("8a3a20"), Color("fbf4e0"), Color("d8202a")]},
	"gumboot_toss": {"name": "Gumboot Toss", "rarity": "rare", "collection": "world_nz", "desc": "A muddy black gumboot comes tumbling over and lands on their side with a squelch, bouncing over in a splat of mud. GUMBOOT!",
		"swatch": [Color("1d1a22"), Color("6a5040"), Color("4a9a3a")]},
	"pineapple_plop": {"name": "Pineapple Plop", "rarity": "rare", "collection": "world_polynesia", "desc": "A spiky-topped pineapple plonks down on their side, wobbles, and splashes sweet juice about as its leaves fly off. PLONK!",
		"swatch": [Color("e8a830"), Color("3a8a3a"), Color("fbe070")]},
	"tagine_pop": {"name": "Tagine Pop", "rarity": "rare", "collection": "world_morocco", "desc": "A glazed tagine lands on their side and its tall lid pops off in a puff of steam, olives and lemon flying. POP!",
		"swatch": [Color("c8643a"), Color("1f7a6a"), Color("f6d040")]},
	"ostrich_egg": {"name": "Ostrich Egg", "rarity": "rare", "collection": "world_kenya", "desc": "A huge cream egg thumps down on their side, wobbles and cracks, and a fluffy ostrich chick pops its head out. PEEP!",
		"swatch": [Color("f6ecd8"), Color("8a7a6a"), Color("f2b830")]},
	"jollof_splat": {"name": "Jollof Splat", "rarity": "rare", "collection": "world_nigeria", "desc": "A pot of party jollof rice lands with a bang and sends hot orange rice and plantain flying across their side. SPLAT!",
		"swatch": [Color("e0602a"), Color("2a2628"), Color("e89a2a")]},
	"stadium_horn": {"name": "Stadium Horn", "rarity": "rare", "collection": "world_south_africa", "desc": "A long plastic stadium horn lands on their side and lets out a mighty blast, sending rings of sound and confetti everywhere. BWAAA!",
		"swatch": [Color("f6d020"), Color("2aa860"), Color("ffffff")]},
	"cocoa_crack": {"name": "Cocoa Crack", "rarity": "rare", "collection": "world_ghana", "desc": "A big golden cocoa pod thumps down on their side and cracks open, the two halves rocking apart to show white pulp, and beans bounce everywhere. CRACK!",
		"swatch": [Color("f2b420"), Color("fbf6ea"), Color("6a3a22")]},
	"injera_flop": {"name": "Injera Flop", "rarity": "rare", "collection": "world_ethiopia", "desc": "A huge round injera sails over and flops down on their side like a blanket, wobbling, while dollops of red stew splash out. FLOP!",
		"swatch": [Color("d8b888"), Color("a8301e"), Color("e8a830")]},
	"color_shift": {"name": "Color Shift", "rarity": "rare", "collection": "world_madagascar", "desc": "A chameleon lands on their side, rolls its turret eyes, flashes through every colour and zaps its long tongue out. THWIP!",
		"swatch": [Color("3aa860"), Color("2ab8b0"), Color("f08a2a")]},
	"falcon_swoop": {"name": "Falcon Swoop", "rarity": "rare", "collection": "world_arabia", "desc": "A falcon swoops down on their side with wings spread wide, lands flapping in a flurry of feathers and takes off again. SWOOP!",
		"swatch": [Color("8a6a4a"), Color("f2e6d0"), Color("f0c030")]},
}

## What each taunt shouts when it lands: [word, fill colour].
const WORDS := {
	"cream_pie": ["SPLAT!", Color("fff8ec")], "rotten_tomato": ["SPLAT!", Color("ff5a3c")],
	"egg": ["CRACK!", Color("ffd23f")], "snowball": ["POOF!", Color("cfeeff")],
	"water_balloon": ["SPLOOSH!", Color("6fd0ff")], "mud_ball": ["SPLUT!", Color("b07a48")],
	"banana_peel": ["SLIP!", Color("ffe14d")], "poop": ["PLOP!", Color("c08050")],
	"slime": ["SPLORCH!", Color("8dff6a")], "rubber_chicken": ["SQUAWK!", Color("ffd23f")],
	"paint_bomb": ["KA-SPLASH!", Color("ff4f8b")], "stink_cloud": ["PEE-YEW!", Color("b6f06a")],
	"kiss": ["MWAH!", Color("ff6f9f")], "confetti_cannon": ["TA-DA!", Color("ffd23f")],
	"honk": ["HONK!", Color("ffc93c")], "glitter_bomb": ["BLING!", Color("ffe066")],
	"candy_corn": ["CRUNCH!", Color("ff8a1f")], "fruitcake": ["THUD!", Color("c8803f")],
	"torotot": ["TOOOT!", Color("ff3d7f")], "love_letter": ["XOXO!", Color("ff7aa0")],
	"red_envelope": ["LUCKY!", Color("ffcf3f")], "pumpkin_pie": ["SPLAT!", Color("e8892a")],
	"beach_ball": ["BOING!", Color("3d8bff")], "palayok": ["CRASH!", Color("e07a4a")],
	"wave_splash": ["SPLASH!", Color("8fc6ff")], "cannonball": ["KA-THOOM!", Color("ffb020")], "smoke_bomb": ["POOF!", Color("b8a8ff")],
	"flash_flood": ["FLOOD!", Color("6fd0ff")], "mega_missile": ["KA-BOOM!", Color("ffb020")],
	"drone_drop": ["BOMBS AWAY!", Color("2ef6ff")], "bird_drop": ["SPLOT!", Color("ffffff")],
	"tomato_volley": ["SPLAT x3!", Color("ff5a3c")], "egg_dozen": ["CRACK x12!", Color("ffd23f")],
	"paper_airplane": ["SWOOSH!", Color("ffffff")], "spitball": ["PTOO!", Color("dff1ff")],
	"foghorn": ["BWAAAMP!", Color("ffb020")], "whoopee_cushion": ["PFFFT!", Color("ff8ec0")],
	"duck_shower": ["QUACK!", Color("ffd23f")], "fish_slap": ["SLAP!", Color("8fc6ff")],
	"ink_pot": ["SPLOTCH!", Color("c9d2de")], "lightning_zap": ["ZAP!", Color("ffe066")],
	"anvil_drop": ["CLANG!", Color("c9d2de")], "piano_drop": ["PLONK!", Color("ffffff")],
	"ufo_beam": ["BEEP BOOP!", Color("4dffb0")], "tiny_tornado": ["WHOOSH!", Color("dff3ff")],
	"bee_swarm": ["BZZZ!", Color("ffd23f")], "slime_bucket": ["GLORP!", Color("8dff6a")],
	"gum_splat": ["POP!", Color("ff8ec0")], "jelly_wobble": ["WOBBLE!", Color("ff6f9f")],
	"popcorn_pop": ["POP POP!", Color("fff6c8")],
	"tsinelas": ["PAK!", Color("ffd23f")],
	"jeepney_joyride": ["BEEP BEEP!", Color("ffd23f")],
	"halo_halo": ["SPLOSH!", Color("c9a8ff")],
	"tabo_splash": ["SPLISH!", Color("6fd0ff")],
	"hailstorm": ["CLATTER!", Color("dff3ff")],
	"pocket_volcano": ["ERUPT!", Color("ff8a1f")],
	"meteor_shower": ["KRAKOOM!", Color("ffb020")],
	"whack_a_mole": ["NYAH NYAH!", Color("c8a070")],
	"crab_scuttle": ["SNIP SNIP!", Color("ff6a4a")],
	"spaghetti": ["SPLOOT!", Color("f2c94c")],
	"alarm_clock": ["RIIING!", Color("ffd23f")],
	"kaiju_stomp": ["STOMP!", Color("7dbf4a")],
	"message_bottle": ["BLOOP!", Color("8fc6ff")],
	"disco_ball": ["GROOVY!", Color("ff8ec0")],
	"spray_tag": ["TAGGED!", Color("ff3bd6")],
	"windup_robot": ["CLANK!", Color("c9d2de")],
	"tumbleweed": ["...CRICKETS.", Color("e8c890")],
	"cuckoo_bomb": ["TICK TOCK...", Color("e8b850")],
	"tp_prank": ["TP'D!", Color("ffffff")],
	"rubber_stamp": ["DENIED!", Color("ff4f5a")],
	"zombie_wave": ["BRAAAINS!", Color("9be15d")],
	"pot_of_gold": ["LUCKY!", Color("ffd23f")],
	"pixel_bomb": ["BOOM!", Color("ff4d6d")],
	"mushroom_ring": ["SHROOM!", Color("b05cff")],
	"paratrooper": ["TOUCHDOWN!", Color("9bb84a")],
	"chocolate_box": ["SWEET!", Color("ff7aa0")],
	"sandcastle": ["BEACH DAY!", Color("f2d79a")],
	"snowman": ["BRRR!", Color("dff3ff")],
	"haunted_pumpkin": ["MWAHAHA!", Color("ff8a1f")],
	"firecracker_string": ["BANG BANG!", Color("ff4f5a")],
	"taiko_drum": ["DON!", Color("ff6a4a")],
	"football_volley": ["BOING!", Color("ffffff")],
	"matryoshka_pop": ["POP!", Color("f0b830")],
	"takraw_kick": ["SEPAK!", Color("ffcf3f")],
	"gamelan_gong": ["GONNNG!", Color("ffcf3f")],
	"holi_colours": ["HOLI HAI!", Color("ffd23f")],
	"hot_chili": ["¡PICA!", Color("ff6a1a")],
	"ddakji_flip": ["TTAK!", Color("ffffff")],
	"elephant_splash": ["SPLOOSH!", Color("6fd0ff")],
	"hat_frisbee": ["WHOOSH!", Color("f0dca0")],
	"dragon_dance": ["ROAR!", Color("f0c030")],
	"gelato_drop": ["SPLAT!", Color("ff8aa8")],
	"baguette_bonk": ["BONK!", Color("f2c070")],
	"fan_snap": ["SNAP!", Color("ff4a5a")],
	"bowled_out": ["HOWZAT!", Color("ffffff")],
	"pretzel_bounce": ["BOING!", Color("f0c060")],
	"clog_clomp": ["KLOMP!", Color("f2c03a")],
	"hurley_whack": ["WHACK!", Color("ffffff")],
	"simit_toss": ["SIMIT!", Color("f0c060")],
	"yarn_bomb": ["YARN BOMB!", Color("ff6aa8")],
	"empanada_toss": ["YUM!", Color("f2c070")],
	"fastball": ["STRIKE!", Color("ffffff")],
	"slapshot": ["SLAPSHOT!", Color("eaf6ff")],
	"coconut_crack": ["CRACK!", Color("fbf0d8")],
	"sausage_sizzle": ["SIZZLE!", Color("ffb05a")],
	"gumboot_toss": ["GUMBOOT!", Color("8ad870")],
	"pineapple_plop": ["PLONK!", Color("fbe070")],
	"tagine_pop": ["POP!", Color("f6d040")],
	"ostrich_egg": ["PEEP!", Color("fff0b0")],
	"jollof_splat": ["SPLAT!", Color("ffb050")],
	"stadium_horn": ["BWAAA!", Color("f6d020")],
	"cocoa_crack": ["CRACK!", Color("f2b420")],
	"injera_flop": ["FLOP!", Color("f6d090")],
	"color_shift": ["THWIP!", Color("8af0b0")],
	"falcon_swoop": ["SWOOP!", Color("f6e0a0")],
}

## Taunts that fly in level instead of tumbling (a parachute, a disco ball, a cloud).
const STEADY := ["paratrooper", "disco_ball", "hailstorm"]
const PARTY := [Color("ff4f8b"), Color("ffd23f"), Color("3d8bff"), Color("27c98f"), Color("b05cff"), Color("ff9f1c")]

var target_local := Vector3.ZERO  ## Landing point (board-local); handy for tests and cameras.
var style := ""

var _rng := RandomNumberGenerator.new()
var _start := Vector3.ZERO
var _apex := 2.0
var _spin_axis := Vector3.RIGHT
var _spins := 1.5
var _proj: Node3D
var _shadow: MeshInstance3D
var _shadow_mat: StandardMaterial3D
var _fade_mats: Array[StandardMaterial3D] = []
var _keep: Array[Node3D] = []  # Things left on the board that shrink away at the end.

static var _font: Font
static var _meshes: Dictionary = {}
static var _toons: Dictionary = {}
static var _hull: StandardMaterial3D


## Throws taunt `slug` from `from_side`'s end of the board into the other side's half.
static func throw(board: Node3D, from_side: String, slug: String, rng_seed := -1) -> void:
	if board == null or not is_instance_valid(board) or not board.is_inside_tree():
		return
	var live: Array = board.get_children().filter(func(c: Node) -> bool: return c is TauntFX and not c.is_queued_for_deletion())
	while live.size() >= MAX_PER_BOARD:
		(live.pop_front() as Node).queue_free()
	var fx := TauntFX.new()
	fx.name = "Taunt"
	if rng_seed >= 0:
		fx._rng.seed = rng_seed
	else:
		fx._rng.randomize()
	board.add_child(fx)
	fx._launch(from_side, slug if STYLES.has(slug) else "cream_pie")


# --- Flight -----------------------------------------------------------------------------------

func _launch(from_side: String, slug: String) -> void:
	style = slug
	var white := from_side == Ranks.WHITE
	var cell := _pick_target(white)
	target_local = Board3D.cell_to_local(cell) + Vector3(_rng.randf_range(-0.15, 0.15), 0.0, _rng.randf_range(-0.15, 0.15))
	_start = Vector3(_rng.randf_range(-2.5, 2.5), 3.4, 7.2 if white else -7.2)
	_apex = _rng.randf_range(1.5, 2.3)
	_spin_axis = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-1.0, 1.0))
	_spin_axis = _spin_axis.normalized() if _spin_axis.length() > 0.1 else Vector3.RIGHT
	_spins = _rng.randf_range(1.0, 2.0)
	if slug in STEADY:
		_spins = 0.0

	_proj = _build_projectile(slug)
	add_child(_proj)
	_shadow_mat = _flat(Color(INK, 0.35), 0)
	_shadow = _mesh_node(_disc_mesh(), _shadow_mat)
	add_child(_shadow)
	_fly(0.0)
	var t := create_tween()
	t.tween_method(_fly, 0.0, 1.0, FLIGHT_TIME)
	t.tween_callback(_land)


## A random tile in the other side's half, preferring empty ones so the splat isn't hidden under
## a piece (uses the board's read-only `piece_at` lookup when it has one).
func _pick_target(thrown_by_white: bool) -> Vector2i:
	var half := int(Ranks.ROWS * 0.5)
	var rows := range(half, Ranks.ROWS) if thrown_by_white else range(0, half)
	var all: Array[Vector2i] = []
	var empty: Array[Vector2i] = []
	var board := get_parent()
	for y: int in rows:
		for x in Ranks.COLS:
			var cell := Vector2i(x, y)
			all.append(cell)
			if not board.has_method("piece_at") or board.call("piece_at", cell) == null:
				empty.append(cell)
	var pool := empty if not empty.is_empty() else all
	return pool[_rng.randi_range(0, pool.size() - 1)]


func _fly(t: float) -> void:
	var p := _start.lerp(target_local + Vector3(0.0, 0.14, 0.0), t)
	p.y += sin(PI * t) * _apex
	_proj.position = p
	var stretch := 1.0 + 0.2 * sin(PI * t)
	var squash := 1.0 / sqrt(stretch)
	_proj.basis = Basis(_spin_axis, t * _spins * TAU) * Basis.from_scale(Vector3(squash, stretch, squash))
	var height := clampf(p.y / 4.0, 0.0, 1.0)
	_shadow.position = Vector3(p.x, 0.02, p.z)
	_shadow.scale = Vector3.ONE * lerpf(1.0, 0.4, height)
	_shadow_mat.albedo_color.a = lerpf(0.4, 0.1, height)


func _land() -> void:
	_shadow.queue_free()
	_word(WORDS[style][0], WORDS[style][1])
	match style:
		"cream_pie": _splat_cream_pie()
		"rotten_tomato": _splat_tomato()
		"egg": _splat_egg()
		"snowball": _splat_snowball()
		"water_balloon": _splat_water()
		"mud_ball": _splat_mud()
		"banana_peel": _splat_banana()
		"poop": _splat_poop()
		"slime": _splat_slime()
		"rubber_chicken": _splat_chicken()
		"paint_bomb": _splat_paint()
		"stink_cloud": _splat_stink()
		"kiss": _splat_kiss()
		"confetti_cannon": _splat_confetti()
		"honk": _splat_honk()
		"glitter_bomb": _splat_glitter()
		"candy_corn": _splat_candy_corn()
		"fruitcake": _splat_fruitcake()
		"torotot": _splat_torotot()
		"love_letter": _splat_love_letter()
		"red_envelope": _splat_red_envelope()
		"pumpkin_pie": _splat_pumpkin_pie()
		"beach_ball": _splat_beach_ball()
		"palayok": _splat_palayok()
		"wave_splash": _splat_wave()
		"cannonball": _splat_cannonball()
		"smoke_bomb": _splat_smoke_bomb()
		"flash_flood": _splat_flash_flood()
		"mega_missile": _splat_mega_missile()
		"drone_drop": _splat_drone_drop()
		"bird_drop": _splat_bird_drop()
		"tomato_volley": _splat_tomato_volley()
		"egg_dozen": _splat_egg_dozen()
		"paper_airplane": _splat_paper_airplane()
		"spitball": _splat_spitball()
		"foghorn": _splat_foghorn()
		"whoopee_cushion": _splat_whoopee()
		"duck_shower": _splat_duck_shower()
		"fish_slap": _splat_fish_slap()
		"ink_pot": _splat_ink_pot()
		"lightning_zap": _splat_lightning_zap()
		"anvil_drop": _splat_anvil()
		"piano_drop": _splat_piano()
		"ufo_beam": _splat_ufo()
		"tiny_tornado": _splat_tornado()
		"bee_swarm": _splat_bees()
		"slime_bucket": _splat_slime_bucket()
		"gum_splat": _splat_gum()
		"jelly_wobble": _splat_jelly()
		"popcorn_pop": _splat_popcorn()
		"tsinelas": _splat_tsinelas()
		"jeepney_joyride": _splat_jeepney()
		"halo_halo": _splat_halo_halo()
		"tabo_splash": _splat_tabo()
		"hailstorm": _splat_hailstorm()
		"pocket_volcano": _splat_volcano()
		"meteor_shower": _splat_meteors()
		"whack_a_mole": _splat_moles()
		"crab_scuttle": _splat_crab()
		"spaghetti": _splat_spaghetti()
		"alarm_clock": _splat_alarm()
		"kaiju_stomp": _splat_kaiju()
		"message_bottle": _splat_bottle()
		"disco_ball": _splat_disco()
		"spray_tag": _splat_spray_tag()
		"windup_robot": _splat_robot()
		"tumbleweed": _splat_tumbleweed()
		"cuckoo_bomb": _splat_cuckoo()
		"tp_prank": _splat_tp()
		"rubber_stamp": _splat_stamp()
		"zombie_wave": _splat_zombie()
		"pot_of_gold": _splat_pot_of_gold()
		"pixel_bomb": _splat_pixel_bomb()
		"mushroom_ring": _splat_mushrooms()
		"paratrooper": _splat_paratrooper()
		"chocolate_box": _splat_chocolates()
		"sandcastle": _splat_sandcastle()
		"snowman": _splat_snowman()
		"haunted_pumpkin": _splat_pumpkin()
		"firecracker_string": _splat_firecrackers()
		"taiko_drum": _splat_taiko()
		"football_volley": _splat_football()
		"matryoshka_pop": _splat_matryoshka()
		"takraw_kick": _splat_takraw()
		"gamelan_gong": _splat_gong()
		"holi_colours": _splat_holi()
		"hot_chili": _splat_chili()
		"ddakji_flip": _splat_ddakji()
		"elephant_splash": _splat_elephant()
		"hat_frisbee": _splat_hat()
		"dragon_dance": _splat_dragon_dance()
		"simit_toss": _splat_simit()
		"pineapple_plop": _splat_pineapple()
		"tagine_pop": _splat_tagine()
		"ostrich_egg": _splat_ostrich_egg()
		"jollof_splat": _splat_jollof()
		"stadium_horn": _splat_stadium_horn()
		"cocoa_crack": _splat_cocoa()
		"injera_flop": _splat_injera()
		"color_shift": _splat_chameleon()
		"falcon_swoop": _splat_falcon()
		"gumboot_toss": _splat_gumboot()
		"sausage_sizzle": _splat_sizzle()
		"coconut_crack": _splat_coconut()
		"slapshot": _splat_slapshot()
		"fastball": _splat_fastball()
		"empanada_toss": _splat_empanada()
		"yarn_bomb": _splat_yarn()
		"hurley_whack": _splat_hurley()
		"clog_clomp": _splat_clog()
		"pretzel_bounce": _splat_pretzel()
		"bowled_out": _splat_bowled()
		"fan_snap": _splat_fan()
		"baguette_bonk": _splat_baguette()
		"gelato_drop": _splat_gelato()
	var t := create_tween()
	t.tween_interval(LINGER)
	t.tween_callback(_fade_out)


func _fade_out() -> void:
	var t := create_tween().set_parallel(true)
	for m in _fade_mats:
		t.tween_property(m, "albedo_color:a", 0.0, FADE)
	for node in _keep:
		if is_instance_valid(node):
			t.tween_property(node, "scale", Vector3.ONE * 0.01, FADE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(queue_free)


## The projectile stops flying and rests on the board as an object (peel, chicken, horn...).
func _rest_projectile(rest: Basis, lift := 0.08, size := 1.0) -> void:
	_proj.basis = rest
	_proj.scale = Vector3.ONE * size
	_proj.position = target_local + Vector3(0.0, lift, 0.0)
	_keep.append(_proj)
	var t := create_tween()
	t.tween_property(_proj, "position:y", lift + 0.22, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_proj, "position:y", lift, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _drop_projectile() -> void:
	_proj.queue_free()
	_proj = null


# --- Splats -----------------------------------------------------------------------------------

func _splat_cream_pie() -> void:
	_drop_projectile()
	_decal(Color("fff8ec"), 0.44, 9, 6, 0.18)
	_dots(Color("d9a25f"), 7, 0.36, Vector2(0.025, 0.045))
	var cherry := Node3D.new()
	_part(cherry, _sphere(0.065), Color("e8243c"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.18, 0.8)
	_part(cherry, _cyl(0.008, 0.008, 0.1), Color("5a7a2a"), Vector3(0.02, 0.08, 0.0), Vector3(0.0, 0.0, -0.4), Vector3.ONE, 0.0)
	cherry.position = target_local + Vector3(0.05, 0.09, -0.03)
	add_child(cherry)
	_keep.append(cherry)
	_particles(target_local, 18, _circle_mesh(0.05), [Color("fff8ec"), Color("ffe8c8")], Vector2(1.8, 3.4))


func _splat_tomato() -> void:
	_drop_projectile()
	_decal(Color("e04a32"), 0.42, 8, 7, 0.2)
	_dots(Color("ffd23f"), 9, 0.3, Vector2(0.018, 0.028))
	_dots(Color("9bb84a"), 4, 0.3, Vector2(0.03, 0.05))
	_particles(target_local, 16, _circle_mesh(0.045), [Color("e04a32"), Color("ff6a4a"), Color("9bb84a")], Vector2(1.8, 3.6))


func _splat_egg() -> void:
	_drop_projectile()
	_decal(Color(1.0, 1.0, 0.95, 0.9), 0.4, 5, 3, 0.14)
	_decal(Color("ffc21a"), 0.15, 6, 0, 0.03, Vector3(0.05, 0.004, -0.03), true, true)
	_particles(target_local, 10, _shard_mesh(), [Color("fffaf0"), Color("efe2c4")], Vector2(1.5, 3.2), {"spin": 360.0})


func _splat_snowball() -> void:
	_drop_projectile()
	_decal(Color("f4fbff"), 0.38, 10, 5, 0.16)
	var pile := Node3D.new()
	_part(pile, _sphere(0.16), Color("f7fbff"), Vector3.ZERO, Vector3.ZERO, Vector3(1.2, 0.45, 1.1), 1.08, 0.3)
	_part(pile, _sphere(0.08), Color("f7fbff"), Vector3(0.12, 0.02, 0.06), Vector3.ZERO, Vector3(1.0, 0.6, 1.0), 1.12, 0.3)
	pile.position = target_local + Vector3(0.0, 0.03, 0.0)
	add_child(pile)
	_keep.append(pile)
	_particles(target_local, 20, _circle_mesh(0.04), [Color.WHITE, Color("dff1ff")], Vector2(1.2, 2.6), {"gravity": Vector3(0.0, -4.0, 0.0), "lifetime": 1.2})


func _splat_water() -> void:
	_drop_projectile()
	_decal(Color(0.35, 0.75, 1.0, 0.6), 0.52, 8, 8, 0.2)
	_decal(Color(0.75, 0.92, 1.0, 0.55), 0.2, 5, 0, 0.12, Vector3(-0.08, 0.004, -0.06), false, false)
	_particles(target_local, 24, _circle_mesh(0.04), [Color("6fd0ff"), Color("bfe8ff"), Color("2f9ff0")], Vector2(2.0, 4.2), {"spread": 55.0})
	_particles(target_local, 6, _shard_mesh(), [Color("2f9ff0")], Vector2(1.0, 2.0), {"spin": 360.0})


func _splat_mud() -> void:
	_drop_projectile()
	_decal(Color("6b4a2b"), 0.46, 10, 8, 0.26)
	_dots(Color("3f2a17"), 8, 0.35, Vector2(0.03, 0.06))
	_particles(target_local, 16, _circle_mesh(0.05), [Color("6b4a2b"), Color("8a6440")], Vector2(1.6, 3.2))


func _splat_banana() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.05, 1.7)
	_particles(target_local + Vector3(0.0, 0.45, 0.0), 5, _star_mesh(0.07), [Color("ffe14d"), Color.WHITE], Vector2(0.4, 0.8),
		{"gravity": Vector3.ZERO, "lifetime": 1.4, "spin": 180.0})


func _splat_poop() -> void:
	_drop_projectile()
	_decal(Color("7a4a28"), 0.36, 6, 5, 0.22)
	var mini := _build_projectile("poop")
	mini.scale = Vector3.ONE * 0.95
	mini.position = target_local + Vector3(0.0, 0.06, 0.0)
	mini.rotation.y = PI if target_local.z < 0.0 else 0.0  # Googly eyes stare at the victim (their camera side).
	add_child(mini)
	_keep.append(mini)
	_flies(target_local + Vector3(0.0, 0.42, 0.0))
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 8, _circle_mesh(0.07), [Color(0.6, 0.88, 0.36, 0.7)], Vector2(0.3, 0.7),
		{"gravity": Vector3(0.0, 0.6, 0.0), "lifetime": 1.8, "explosiveness": 0.3})


func _splat_slime() -> void:
	_drop_projectile()
	_decal(Color(0.49, 1.0, 0.35, 0.75), 0.46, 7, 6, 0.24)
	# A pair of googly eyes left floating in the puddle.
	var eyes := Node3D.new()
	for x in [-0.08, 0.08]:
		_part(eyes, _sphere(0.06), Color.WHITE, Vector3(x, 0.0, 0.0), Vector3.ZERO, Vector3(1.0, 0.5, 1.0), 1.12, 0.6)
		_part(eyes, _sphere(0.03), INK, Vector3(x + _rng.randf_range(-0.015, 0.015), 0.025, 0.02), Vector3.ZERO, Vector3(1.0, 0.5, 1.0), 0.0, 0.0)
	eyes.position = target_local + Vector3(0.0, 0.05, 0.0)
	add_child(eyes)
	_keep.append(eyes)
	for i in 3:
		var bubble := _mesh_node(_sphere(0.04), _toon(Color(0.78, 1.0, 0.7, 0.8), 0.8))
		bubble.position = target_local + Vector3(_rng.randf_range(-0.25, 0.25), 0.04, _rng.randf_range(-0.25, 0.25))
		add_child(bubble)
		_keep.append(bubble)
		var t := create_tween().set_loops(4)
		t.tween_property(bubble, "scale", Vector3.ONE * 1.4, 0.35 + i * 0.1)
		t.tween_property(bubble, "scale", Vector3.ONE * 0.8, 0.35 + i * 0.1)
	_particles(target_local, 16, _circle_mesh(0.045), [Color("7dff5a"), Color("3fbf2a")], Vector2(1.6, 3.4))


func _splat_chicken() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5), 0.13, 1.4)
	_decal(Color(0.85, 0.82, 0.75, 0.35), 0.26, 6, 0, 0.12, Vector3.ZERO, false, false)
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 12, _feather_mesh(), [Color.WHITE, Color("ffe066")], Vector2(1.0, 2.2),
		{"gravity": Vector3(0.0, -1.2, 0.0), "lifetime": 1.8, "spin": 240.0, "damping": 1.5})


func _splat_paint() -> void:
	_drop_projectile()
	var colors := [Color("ff4f8b"), Color("3d8bff"), Color("ffd23f")]
	for i in 3:
		var a := TAU * i / 3.0 + _rng.randf() * 0.6
		_decal(colors[i], 0.28, 7, 4, 0.22, Vector3(cos(a) * 0.15, 0.002 * i, sin(a) * 0.15))
	_particles(target_local, 24, _circle_mesh(0.045), colors, Vector2(2.0, 3.8))


func _splat_stink() -> void:
	_drop_projectile()
	_decal(Color(0.6, 0.88, 0.36, 0.35), 0.46, 6, 3, 0.2, Vector3.ZERO, false, false)
	var cloud := Node3D.new()
	for i in 4:
		var a := TAU * i / 4.0
		var puff := _mesh_node(_sphere(0.16 + 0.03 * (i % 2)), _toon(Color(0.62, 0.9, 0.38, 0.55), 0.2))
		puff.position = Vector3(cos(a) * 0.14, 0.2 + 0.05 * (i % 2), sin(a) * 0.14)
		cloud.add_child(puff)
	cloud.position = target_local
	add_child(cloud)
	_keep.append(cloud)
	var wobble := create_tween().set_loops(5)
	wobble.tween_property(cloud, "scale", Vector3(1.1, 0.9, 1.1), 0.35).set_trans(Tween.TRANS_SINE)
	wobble.tween_property(cloud, "scale", Vector3(0.95, 1.08, 0.95), 0.35).set_trans(Tween.TRANS_SINE)
	_flies(target_local + Vector3(0.0, 0.55, 0.0))
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 10, _wave_mesh(), [Color("9be15d"), Color("cfff9a")], Vector2(0.3, 0.6),
		{"gravity": Vector3(0.0, 0.8, 0.0), "lifetime": 2.0, "explosiveness": 0.2, "spread": 40.0})


func _splat_kiss() -> void:
	_drop_projectile()
	# A lipstick mark: cupid's-bow upper lip, fuller lower lip, upright for the victim's camera.
	var up := 1.0 if target_local.z < 0.0 else -1.0
	var lips := _smooth(PackedVector2Array([Vector2(-0.5, 0.0), Vector2(-0.32, 0.2), Vector2(-0.14, 0.25), Vector2(0.0, 0.13),
		Vector2(0.14, 0.25), Vector2(0.32, 0.2), Vector2(0.5, 0.0), Vector2(0.32, -0.17), Vector2(0.0, -0.26), Vector2(-0.32, -0.17)]), 2)
	var mouth := PackedVector2Array()
	for i in 9:
		var x := -0.44 + 0.88 * i / 8.0
		mouth.append(Vector2(x, 0.015 - 0.04 * (1.0 - pow(x / 0.44, 2.0))))
	for i in range(8, -1, -1):
		var x := -0.44 + 0.88 * i / 8.0
		mouth.append(Vector2(x, -0.015 - 0.04 * (1.0 - pow(x / 0.44, 2.0))))
	var at := target_local + Vector3(0.0, DECAL_Y, 0.0)
	_decal_node(_poly_xz(lips, 0.55, up, 0.035), INK, at + Vector3(0.0, -0.004, 0.0), 1, Vector3.ONE, 0.0)
	_decal_node(_poly_xz(lips, 0.55, up), Color("e8243c"), at, 2, Vector3.ONE, 0.0)
	_decal_node(_poly_xz(mouth, 0.55, up), Color("8f0f26"), at + Vector3(0.0, 0.003, 0.0), 3, Vector3.ONE, 0.0)
	var shine := _smooth(PackedVector2Array([Vector2(-0.12, -0.12), Vector2(0.06, -0.1), Vector2(0.12, -0.15), Vector2(-0.06, -0.17)]), 2)
	_decal_node(_poly_xz(shine, 0.55, up), Color(1.0, 0.7, 0.75, 0.85), at + Vector3(0.0, 0.004, 0.0), 4, Vector3.ONE, 0.0)
	_particles(target_local + Vector3(0.0, 0.15, 0.0), 10, _heart_mesh(0.09), [Color("ff3b6b"), Color("ff9ec7"), Color("ff6f9f")], Vector2(0.6, 1.2),
		{"gravity": Vector3(0.0, 0.7, 0.0), "lifetime": 1.8, "explosiveness": 0.5})


func _splat_confetti() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.42), 0.16, 1.4)
	for i in 3:
		var streamer := _mesh_node(_box(Vector3(0.62, 0.012, 0.07)), _flat(PARTY[i], 2))
		streamer.position = target_local + Vector3(_rng.randf_range(-0.12, 0.12), DECAL_Y + 0.006 * i, _rng.randf_range(-0.2, 0.2))
		streamer.rotation.y = _rng.randf() * TAU
		add_child(streamer)
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 36, _confetti_mesh(), PARTY, Vector2(2.4, 4.4),
		{"gravity": Vector3(0.0, -2.5, 0.0), "lifetime": 2.0, "spin": 540.0, "spread": 35.0, "damping": 1.2})


func _splat_honk() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.2, 1.5)
	_word("HONK!", WORDS["honk"][1], 0.75, target_local + Vector3(0.35, 0.15, 0.0))
	for delay in [0.0, 0.75]:
		var ring := _mesh_node(_torus(0.2, 0.24), _flat(Color(1.0, 0.86, 0.3, 0.9), 3))
		ring.position = target_local + Vector3(0.0, 0.12, 0.0)
		ring.scale = Vector3.ONE * 0.3
		add_child(ring)
		var mat: StandardMaterial3D = ring.material_override
		var t := create_tween()
		t.tween_interval(delay)
		t.tween_property(ring, "scale", Vector3(2.4, 1.0, 2.4), 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.45)
		t.tween_callback(ring.queue_free)
		var squeeze := create_tween()
		squeeze.tween_interval(delay)
		squeeze.tween_property(_proj, "scale", Vector3(1.25, 0.8, 1.25) * 1.5, 0.08)
		squeeze.tween_property(_proj, "scale", Vector3.ONE * 1.5, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _splat_glitter() -> void:
	_drop_projectile()
	_decal(Color(1.0, 0.56, 0.75, 0.45), 0.4, 8, 4, 0.18, Vector3.ZERO, false, false)
	for c in PARTY:
		_dots(c, 4, 0.4, Vector2(0.015, 0.025))
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 36, _star_mesh(0.06), [Color("ffe066"), Color("ff8ec0"), Color("b05cff"), Color("6fe3ff"), Color.WHITE],
		Vector2(1.5, 3.6), {"gravity": Vector3(0.0, -1.5, 0.0), "lifetime": 1.8, "spin": 360.0, "spread": 80.0})


# --- Projectiles ------------------------------------------------------------------------------

func _build_projectile(slug: String) -> Node3D:
	var root := Node3D.new()
	match slug:
		"cream_pie":
			_part(root, _cyl(0.27, 0.21, 0.12), Color("d9a25f"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07)
			_part(root, _sphere(0.25), Color("fff8ec"), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3(1.0, 0.45, 1.0), 1.05, 0.3)
			for i in 6:
				var a := TAU * i / 6.0
				_part(root, _sphere(0.06), Color("fff8ec"), Vector3(cos(a) * 0.19, 0.11, sin(a) * 0.19), Vector3.ZERO, Vector3.ONE, 1.15, 0.3)
			_part(root, _sphere(0.06), Color("e8243c"), Vector3(0.0, 0.2, 0.0), Vector3.ZERO, Vector3.ONE, 1.18, 0.8)
		"rotten_tomato":
			_part(root, _sphere(0.2), Color("e04a32"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.85, 1.0), 1.07, 0.6)
			for i in 5:
				var a := TAU * i / 5.0
				_part(root, _sphere(0.07), Color("5f7a2a"), Vector3(cos(a) * 0.07, 0.16, sin(a) * 0.07), Vector3(0.0, -a, 0.3),
					Vector3(1.6, 0.3, 0.6), 1.1)
			for d in [Vector3(0.7, 0.3, 0.6), Vector3(-0.6, -0.2, 0.75), Vector3(0.1, -0.5, -0.85)]:
				_part(root, _sphere(0.05), Color("9bb84a"), d.normalized() * 0.18, Vector3.ZERO, Vector3(1.0, 1.0, 0.4), 0.0)
		"egg":
			_part(root, _sphere(0.13), Color("fffaf0"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.35, 1.0), 1.08, 0.6)
		"snowball":
			_part(root, _sphere(0.17), Color("f7fbff"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.3)
			_part(root, _sphere(0.08), Color("f7fbff"), Vector3(0.11, 0.08, 0.05), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
		"water_balloon":
			_part(root, _sphere(0.2), Color(0.31, 0.72, 1.0, 0.82), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.12, 1.0), 1.06, 0.9)
			_part(root, _cyl(0.0, 0.045, 0.07), Color("2f7fd8"), Vector3(0.0, -0.25, 0.0), Vector3(PI, 0.0, 0.0), Vector3.ONE, 1.15)
			_part(root, _sphere(0.028), Color("2f7fd8"), Vector3(0.0, -0.3, 0.0), Vector3.ZERO, Vector3.ONE, 1.15)
		"mud_ball":
			for lump in [[Vector3.ZERO, 0.17], [Vector3(0.1, 0.07, 0.04), 0.1], [Vector3(-0.09, -0.04, 0.08), 0.11], [Vector3(0.02, -0.1, -0.09), 0.09]]:
				_part(root, _sphere(lump[1]), Color("6b4a2b"), lump[0], Vector3.ZERO, Vector3.ONE, 1.08, 0.2)
			_part(root, _sphere(0.06), Color("8a6440"), Vector3(-0.05, 0.12, -0.04), Vector3.ZERO, Vector3.ONE, 1.12, 0.2)
		"banana_peel":
			_part(root, _cyl(0.035, 0.045, 0.09), Color("c99a2e"), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3.ONE, 1.12)
			for i in 3:
				var a := TAU * i / 3.0
				var flap := Node3D.new()
				flap.rotation = Vector3(0.0, a, 0.0)
				root.add_child(flap)
				_part(flap, _capsule(0.06, 0.36), Color("ffe14d"), Vector3(0.16, -0.01, 0.0), Vector3(0.0, 0.0, PI * 0.5 - 0.25),
					Vector3(1.0, 1.0, 0.45), 1.08, 0.5)
				_part(flap, _sphere(0.035), Color("6b4a2b"), Vector3(0.31, -0.05, 0.0), Vector3.ZERO, Vector3.ONE, 0.0)
		"poop":
			_part(root, _cyl(0.17, 0.2, 0.16), Color("8a5530"), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.5)
			_part(root, _torus(0.07, 0.23), Color("8a5530"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.05, 0.5)
			_part(root, _torus(0.055, 0.175), Color("8a5530"), Vector3(0.0, 0.09, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.5)
			_part(root, _torus(0.04, 0.12), Color("8a5530"), Vector3(0.0, 0.17, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.5)
			_part(root, _cyl(0.0, 0.075, 0.13), Color("8a5530"), Vector3(0.02, 0.25, 0.0), Vector3(0.0, 0.0, -0.35), Vector3.ONE, 1.1, 0.5)
			for x in [-0.06, 0.06]:
				_part(root, _sphere(0.055), Color.WHITE, Vector3(x, 0.11, 0.165), Vector3.ZERO, Vector3.ONE, 1.12, 0.6)
				_part(root, _sphere(0.027), INK, Vector3(x * 1.1, 0.105, 0.215), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
		"slime":
			_part(root, _sphere(0.19), Color(0.49, 1.0, 0.35, 0.8), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.0), 1.06, 0.9)
			for x in [-0.07, 0.07]:
				_part(root, _sphere(0.05), Color.WHITE, Vector3(x, 0.05, 0.16), Vector3.ZERO, Vector3.ONE, 1.12, 0.6)
				_part(root, _sphere(0.025), INK, Vector3(x, 0.05, 0.205), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
			_part(root, _cyl(0.0, 0.05, 0.1), Color(0.49, 1.0, 0.35, 0.8), Vector3(0.05, -0.2, 0.0), Vector3(PI, 0.0, 0.0), Vector3.ONE, 1.1, 0.9)
		"rubber_chicken":
			_part(root, _capsule(0.085, 0.42), Color("ffd23f"), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, 1.07, 0.5)
			_part(root, _sphere(0.075), Color("ffd23f"), Vector3(0.24, 0.08, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.5)
			for i in 3:
				_part(root, _sphere(0.03), Color("ff3b3b"), Vector3(0.21 + i * 0.03, 0.16, 0.0), Vector3.ZERO, Vector3.ONE, 1.15, 0.5)
			_part(root, _cyl(0.0, 0.032, 0.09), Color("ff9f1c"), Vector3(0.34, 0.07, 0.0), Vector3(0.0, 0.0, -PI * 0.5), Vector3.ONE, 1.12)
			for z in [-0.04, 0.04]:
				_part(root, _sphere(0.014), INK, Vector3(0.28, 0.11, z * 1.4), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
				_part(root, _cyl(0.012, 0.012, 0.14), Color("ff9f1c"), Vector3(-0.02, -0.13, z), Vector3.ZERO, Vector3.ONE, 1.2)
			_part(root, _cyl(0.0, 0.06, 0.12), Color("ffd23f"), Vector3(-0.26, 0.05, 0.0), Vector3(0.0, 0.0, PI * 0.5 + 0.5), Vector3.ONE, 1.1)
		"paint_bomb":
			_part(root, _sphere(0.18), Color("2d2a44"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.7)
			_part(root, _torus(0.17, 0.19), Color("ffd23f"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 0.0, 0.5)
			var drips := [[Vector3(0.6, 0.5, 0.6), Color("ff4f8b")], [Vector3(-0.7, 0.3, 0.6), Color("3d8bff")], [Vector3(0.1, 0.6, -0.8), Color("ffd23f")]]
			for d in drips:
				_part(root, _sphere(0.055), d[1], (d[0] as Vector3).normalized() * 0.17, Vector3.ZERO, Vector3(1.0, 1.0, 0.5), 0.0, 0.6)
			_part(root, _cyl(0.016, 0.016, 0.14), Color("8a6440"), Vector3(0.03, 0.22, 0.0), Vector3(0.0, 0.0, -0.4), Vector3.ONE, 1.2)
			_part(root, _sphere(0.04), Color(1.6, 1.2, 0.4), Vector3(0.07, 0.3, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
		"stink_cloud":
			for i in 5:
				var a := TAU * i / 5.0
				_part(root, _sphere(0.1 + 0.02 * (i % 2)), Color(0.62, 0.9, 0.38, 0.88), Vector3(cos(a) * 0.11, 0.04 * (i % 2), sin(a) * 0.11),
					Vector3.ZERO, Vector3.ONE, 1.08, 0.2)
			_part(root, _sphere(0.13), Color(0.62, 0.9, 0.38, 0.88), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.2)
		"kiss":
			_part(root, _sphere(0.115), Color("ff3b6b"), Vector3(-0.085, 0.05, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.6), 1.08, 0.8)
			_part(root, _sphere(0.115), Color("ff3b6b"), Vector3(0.085, 0.05, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.6), 1.08, 0.8)
			_part(root, _cyl(0.185, 0.0, 0.24), Color("ff3b6b"), Vector3(0.0, -0.09, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.6), 1.07, 0.8)
		"confetti_cannon":
			var bands := [Color("ff4f8b"), Color("ffd23f"), Color("3d8bff")]
			for i in 3:
				var r0 := 0.03 + i * 0.04
				_part(root, _cyl(r0 + 0.04, r0, 0.11), bands[i], Vector3(0.0, -0.11 + i * 0.11, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.4)
			for i in 4:
				var a := TAU * i / 4.0
				_part(root, _box(Vector3(0.05, 0.08, 0.012)), PARTY[i + 1], Vector3(cos(a) * 0.07, 0.2, sin(a) * 0.07), Vector3(0.3, a, 0.2), Vector3.ONE, 0.0)
		"honk":
			_part(root, _sphere(0.11), Color("ff3b3b"), Vector3(-0.2, 0.0, 0.0), Vector3.ZERO, Vector3(1.0, 1.1, 1.0), 1.08, 0.7)
			_part(root, _cyl(0.03, 0.03, 0.16), Color("ffc93c"), Vector3(-0.06, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, 1.15, 0.9)
			_part(root, _cyl(0.14, 0.035, 0.2), Color("ffc93c"), Vector3(0.11, 0.0, 0.0), Vector3(0.0, 0.0, -PI * 0.5), Vector3.ONE, 1.06, 0.9)
		"glitter_bomb":
			_part(root, _box(Vector3(0.28, 0.28, 0.28)), Color("ff8ec0"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.4)
			_part(root, _box(Vector3(0.295, 0.295, 0.07)), Color("ffd23f"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.7)
			_part(root, _box(Vector3(0.07, 0.295, 0.295)), Color("ffd23f"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.7)
			for s in [-1.0, 1.0]:
				_part(root, _sphere(0.065), Color("ffd23f"), Vector3(0.06 * s, 0.17, 0.0), Vector3(0.0, 0.0, -0.5 * s), Vector3(1.3, 0.75, 0.8), 1.12, 0.7)
		"candy_corn":
			_part(root, _cyl(0.0, 0.07, 0.08), Color("ffffff"), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.4)
			_part(root, _cyl(0.07, 0.11, 0.08), Color("ff8a1f"), Vector3(0.0, 0.02, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.4)
			_part(root, _cyl(0.11, 0.13, 0.07), Color("ffd23f"), Vector3(0.0, -0.06, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.4)
		"fruitcake":
			_part(root, _box(Vector3(0.36, 0.17, 0.2)), Color("8a4a1e"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.3)
			_part(root, _box(Vector3(0.37, 0.04, 0.21)), Color("fff6e8"), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
			for bit in [[Vector3(-0.1, 0.02, 0.105), Color("e8344e")], [Vector3(0.06, -0.04, 0.105), Color("2f8f4e")], [Vector3(0.13, 0.03, 0.105), Color("e8344e")],
					[Vector3(-0.04, -0.05, -0.105), Color("2f8f4e")], [Vector3(0.0, 0.13, 0.03), Color("e8344e")]]:
				_part(root, _sphere(0.025), bit[1], bit[0], Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
		"torotot":
			var bands := [Color("ff3d7f"), Color("ffcf3f"), Color("3d8bff"), Color("27c98f")]
			for i in 4:
				var r0 := 0.025 + i * 0.03
				_part(root, _cyl(r0 + 0.03, r0, 0.09), bands[i], Vector3(0.0, -0.13 + i * 0.09, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.5)
			_part(root, _cyl(0.025, 0.025, 0.08), Color("ffffff"), Vector3(0.0, -0.21, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
		"love_letter":
			_part(root, _box(Vector3(0.36, 0.03, 0.24)), Color("fff6f8"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.3)
			_part(root, _box(Vector3(0.25, 0.012, 0.25)), Color("ffd6e4"), Vector3(0.0, 0.02, -0.03), Vector3(0.0, PI / 4.0, 0.0), Vector3(1.0, 1.0, 0.6), 0.0, 0.3)
			_part(root, _heart_mesh(0.06), Color("ff2f5f"), Vector3(0.0, 0.03, 0.0), Vector3(-PI / 2.0, 0.0, 0.0), Vector3.ONE, 0.0, 0.6)
		"red_envelope":
			_part(root, _box(Vector3(0.22, 0.03, 0.34)), Color("e8282e"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.5)
			_part(root, _box(Vector3(0.23, 0.035, 0.03)), Color("ffcf3f"), Vector3(0.0, 0.0, 0.1), Vector3.ZERO, Vector3.ONE, 0.0, 0.8)
			_part(root, _cyl(0.05, 0.05, 0.02), Color("ffcf3f"), Vector3(0.0, 0.02, -0.03), Vector3.ZERO, Vector3.ONE, 0.0, 0.8)
		"pumpkin_pie":
			_part(root, _cyl(0.27, 0.21, 0.12), Color("d9a25f"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07)
			_part(root, _cyl(0.24, 0.24, 0.04), Color("e8892a"), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.5)
			_part(root, _sphere(0.08), Color("fff8ec"), Vector3(0.0, 0.11, 0.0), Vector3.ZERO, Vector3(1.0, 0.7, 1.0), 1.12, 0.3)
		"beach_ball":
			_part(root, _sphere(0.22), Color("ffffff"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.6)
			var stripes := [Color("ff4f5a"), Color("ffcf3f"), Color("3d8bff")]
			for i in 3:
				_part(root, _sphere(0.222), stripes[i], Vector3.ZERO, Vector3(0.0, TAU * i / 3.0, 0.0), Vector3(0.35, 1.0, 1.0), 0.0, 0.6)
			_part(root, _sphere(0.05), Color("ffffff"), Vector3(0.0, 0.2, 0.0), Vector3.ZERO, Vector3(1.0, 0.5, 1.0), 0.0, 0.6)
		"palayok":
			_part(root, _sphere(0.2), Color("c8643a"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.85, 1.0), 1.06, 0.3)
			_part(root, _torus(0.08, 0.12), Color("8a3a1e"), Vector3(0.0, 0.16, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
			for i in 6:
				var a := TAU * i / 6.0
				_part(root, _box(Vector3(0.05, 0.02, 0.02)), Color("ffffff"), Vector3(cos(a) * 0.2, 0.0, sin(a) * 0.2), Vector3(0.0, -a, 0.0), Vector3.ONE, 0.0, 0.2)
		"wave_splash":
			_part(root, _sphere(0.2), Color("3f6aae"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.0), 1.07, 0.8)
			_part(root, _torus(0.12, 0.17), Color("ffffff"), Vector3(0.0, 0.1, 0.0), Vector3(0.3, 0.0, 0.0), Vector3.ONE, 1.1, 0.3)
			for i in 4:
				var a := TAU * i / 4.0
				_part(root, _sphere(0.05), Color("ffffff"), Vector3(cos(a) * 0.15, 0.16, sin(a) * 0.15), Vector3.ZERO, Vector3.ONE, 1.15, 0.3)
		"cannonball":
			_part(root, _sphere(0.18), Color("2a2d40"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.8)
			_part(root, _cyl(0.016, 0.016, 0.12), Color("c8a070"), Vector3(0.02, 0.22, 0.0), Vector3(0.0, 0.0, -0.3), Vector3.ONE, 1.2)
			_part(root, _sphere(0.035), Color(1.8, 1.2, 0.3), Vector3(0.04, 0.29, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
		"smoke_bomb":
			_part(root, _sphere(0.15), Color("2a2350"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.6)
			_part(root, _torus(0.14, 0.16), Color("8a7aa8"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 0.0, 0.4)
			_part(root, _cyl(0.014, 0.014, 0.1), Color("c8a070"), Vector3(0.0, 0.18, 0.0), Vector3.ZERO, Vector3.ONE, 1.2)
			_part(root, _sphere(0.03), Color(1.8, 1.2, 0.3), Vector3(0.0, 0.24, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
		"flash_flood":
			_cloud(root, Color("8a94a6"))
		"mega_missile":
			_part(root, _capsule(0.09, 0.42), Color("f2f2f2"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.5)
			_part(root, _cyl(0.0, 0.088, 0.14), Color("e63946"), Vector3(0.0, 0.27, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.6)
			_part(root, _cyl(0.092, 0.092, 0.035), Color("ffcf3f"), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
			for i in 4:
				var fin := Node3D.new()
				fin.rotation.y = TAU * i / 4.0
				root.add_child(fin)
				_part(fin, _box(Vector3(0.12, 0.12, 0.02)), Color("e63946"), Vector3(0.1, -0.15, 0.0), Vector3(0.0, 0.0, -0.3), Vector3.ONE, 1.1)
		"drone_drop":
			_part(root, _box(Vector3(0.16, 0.06, 0.16)), Color("2a2d40"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.6)
			_part(root, _sphere(0.035), Color(0.3, 1.6, 1.8), Vector3(0.0, 0.0, 0.085), Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
			for i in 4:
				var a := TAU * i / 4.0 + PI * 0.25
				var tip := Vector3(cos(a), 0.0, sin(a)) * 0.17
				_part(root, _box(Vector3(0.17, 0.02, 0.025)), Color("4a4f5e"), tip * 0.5, Vector3(0.0, -a, 0.0), Vector3.ONE, 0.0)
				_part(root, _cyl(0.012, 0.012, 0.04), Color("4a4f5e"), tip + Vector3(0.0, 0.02, 0.0), Vector3.ZERO, Vector3.ONE, 0.0)
				_part(root, _cyl(0.075, 0.075, 0.008), Color(0.18, 0.95, 1.0, 0.55), tip + Vector3(0.0, 0.045, 0.0), Vector3.ZERO, Vector3.ONE, 0.0)
			var bomb := _part(root, _sphere(0.05), Color("ff4f8b"), Vector3(0.0, -0.09, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.6)
			bomb.name = "Bomb"
		"bird_drop":
			_part(root, _sphere(0.1), Color("f7f7f2"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.3, 1.0), 1.08, 0.7)
			_part(root, _sphere(0.045), Color("8a9a6a"), Vector3(0.03, -0.02, 0.07), Vector3.ZERO, Vector3.ONE, 0.0)
		"tomato_volley":
			for i in 3:
				var a := TAU * i / 3.0
				var at := Vector3(cos(a) * 0.12, 0.0, sin(a) * 0.12)
				_part(root, _sphere(0.12), Color("e04a32"), at, Vector3.ZERO, Vector3(1.0, 0.85, 1.0), 1.07, 0.6)
				_part(root, _sphere(0.04), Color("5f7a2a"), at + Vector3(0.0, 0.1, 0.0), Vector3.ZERO, Vector3(1.4, 0.4, 1.4), 1.1)
		"egg_dozen":
			_part(root, _box(Vector3(0.44, 0.08, 0.22)), Color("c8b48a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.2)
			for i in 6:
				var at := Vector3(-0.14 + (i % 3) * 0.14, 0.06, -0.05 + int(i / 3.0) * 0.1)
				_part(root, _sphere(0.05), Color("fffaf0"), at, Vector3.ZERO, Vector3(1.0, 1.3, 1.0), 1.1, 0.6)
		"paper_airplane":
			for side in [1.0, -1.0]:
				_part(root, _box(Vector3(0.36, 0.01, 0.13)), Color("fbfbff"), Vector3(0.0, 0.02, 0.065 * side), Vector3(0.25 * side, 0.0, 0.0), Vector3.ONE, 1.12, 0.2)
			_part(root, _box(Vector3(0.36, 0.07, 0.012)), Color("e9eef7"), Vector3(0.0, -0.02, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.2)
		"spitball":
			_part(root, _sphere(0.065), Color("eef3f7"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.15), 1.12, 0.8)
		"foghorn":
			_part(root, _cyl(0.14, 0.03, 0.3), Color("e8b850"), Vector3(0.0, 0.08, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.8)
			_part(root, _sphere(0.09), Color("e63946"), Vector3(0.0, -0.13, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.6)
		"whoopee_cushion":
			_part(root, _sphere(0.2), Color("ff8ec0"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.35, 1.0), 1.07, 0.6)
			_part(root, _cyl(0.035, 0.05, 0.1), Color("ff6fa8"), Vector3(0.22, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, 1.1)
		"duck_shower":
			_duck(root, Vector3.ZERO, 1.0)
		"fish_slap":
			_part(root, _capsule(0.07, 0.34), Color("6c8ba8"), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), Vector3(1.0, 1.0, 0.6), 1.08, 0.8)
			_part(root, _cyl(0.0, 0.08, 0.1), Color("4f6a88"), Vector3(-0.21, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5), Vector3(1.0, 1.0, 0.35), 1.1)
			_part(root, _sphere(0.02), INK, Vector3(0.11, 0.025, 0.035), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
		"ink_pot":
			_part(root, _cyl(0.08, 0.1, 0.14), Color("2a2350"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.9)
			_part(root, _cyl(0.04, 0.04, 0.05), Color("8a5a2a"), Vector3(0.0, 0.09, 0.0), Vector3.ZERO, Vector3.ONE, 1.12)
		"lightning_zap":
			_cloud(root, Color("5a5f74"))
		"anvil_drop":
			_part(root, _box(Vector3(0.36, 0.1, 0.16)), Color("4a4f5e"), Vector3(0.0, 0.08, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.7)
			_part(root, _box(Vector3(0.14, 0.1, 0.1)), Color("4a4f5e"), Vector3(0.0, -0.02, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.7)
			_part(root, _box(Vector3(0.26, 0.05, 0.16)), Color("3a3f4e"), Vector3(0.0, -0.09, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.7)
			_part(root, _cyl(0.0, 0.05, 0.14), Color("4a4f5e"), Vector3(0.24, 0.08, 0.0), Vector3(0.0, 0.0, -PI * 0.5), Vector3(1.0, 1.0, 0.6), 1.06, 0.7)
		"piano_drop":
			_part(root, _box(Vector3(0.44, 0.38, 0.2)), Color("5a3218"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.05, 0.6)
			_part(root, _box(Vector3(0.46, 0.04, 0.22)), Color("4a2810"), Vector3(0.0, 0.2, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.6)
			_part(root, _box(Vector3(0.4, 0.04, 0.1)), Color("fbfbf5"), Vector3(0.0, -0.04, 0.14), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
			for i in 5:
				_part(root, _box(Vector3(0.025, 0.02, 0.06)), INK, Vector3(-0.16 + i * 0.08, -0.012, 0.15), Vector3.ZERO, Vector3.ONE, 0.0)
		"ufo_beam":
			_part(root, _sphere(0.22), Color("c9d2de"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.28, 1.0), 1.07, 0.9)
			_part(root, _sphere(0.1), Color(0.6, 1.0, 0.8, 0.85), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3(1.0, 0.8, 1.0), 1.1, 0.9)
			for i in 6:
				var a := TAU * i / 6.0
				_part(root, _sphere(0.022), Color(1.6, 1.4, 0.4), Vector3(cos(a) * 0.19, -0.012, sin(a) * 0.19), Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
		"tiny_tornado":
			for i in 5:
				var r := 0.06 + i * 0.03
				_part(root, _torus(r - 0.025, r + 0.02), Color(0.86, 0.9, 0.96, 0.9), Vector3(0.0, -0.13 + i * 0.07, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
		"bee_swarm":
			for i in 4:
				var r := 0.12 - i * 0.022
				_part(root, _torus(r - 0.04, r + 0.035), Color("e8b850"), Vector3(0.0, -0.09 + i * 0.06, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.4)
			_part(root, _sphere(0.035), INK, Vector3(0.0, -0.06, 0.12), Vector3.ZERO, Vector3(1.0, 0.8, 0.5), 0.0, 0.0)
		"slime_bucket":
			_part(root, _cyl(0.13, 0.1, 0.2), Color("8a94a6"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.7)
			_part(root, _cyl(0.12, 0.12, 0.02), Color("7dff5a"), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
			_part(root, _torus(0.12, 0.14), Color("6a7488"), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
		"gum_splat":
			_part(root, _sphere(0.1), Color("ff8ec0"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.9)
		"jelly_wobble":
			_part(root, _box(Vector3(0.26, 0.22, 0.26)), Color(1.0, 0.35, 0.5, 0.82), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.95)
			_part(root, _box(Vector3(0.08, 0.05, 0.02)), Color(1.0, 0.85, 0.9, 0.9), Vector3(-0.06, 0.06, 0.135), Vector3.ZERO, Vector3.ONE, 0.0, 0.9)
		"popcorn_pop":
			_part(root, _cyl(0.14, 0.1, 0.24), Color("fbfbf5"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.4)
			for i in 6:
				var a := TAU * i / 6.0
				_part(root, _box(Vector3(0.04, 0.24, 0.012)), Color("e63946"), Vector3(cos(a) * 0.121, 0.0, sin(a) * 0.121), Vector3(0.0, PI * 0.5 - a, 0.0), Vector3(1.0, 1.0, 1.0), 0.0, 0.4)
			for i in 5:
				var a := TAU * i / 5.0
				_part(root, _sphere(0.05), Color("fff6c8"), Vector3(cos(a) * 0.07, 0.14, sin(a) * 0.07), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
		_:
			_build_more(root, slug)
	return root


# --- Effects helpers --------------------------------------------------------------------------

## A flat cartoon splat on the board around the landing point, with an ink rim and a wet highlight.
func _decal(color: Color, radius: float, lumps: int, drops: int, wobble: float, offset := Vector3.ZERO,
		ink := true, highlight := true, stretch := Vector3.ONE, rot := -1.0) -> void:
	var shape := _splat_shape(radius, lumps, drops, wobble)
	var base := target_local + offset
	var spin := _rng.randf() * TAU if rot < 0.0 else rot
	if ink:
		_decal_node(_splat_mesh(shape, 0.035), Color(INK, color.a), base + Vector3(0.0, DECAL_Y - 0.004, 0.0), 1, stretch, spin)
	_decal_node(_splat_mesh(shape, 0.0), color, base + Vector3(0.0, DECAL_Y, 0.0), 2, stretch, spin)
	if highlight:
		var shine := Color(color.lightened(0.45), color.a * 0.8)
		var node := _decal_node(_splat_mesh(shape, 0.0), shine, base + Vector3(-radius * 0.22, DECAL_Y + 0.003, -radius * 0.2), 3, stretch * 0.38, spin)
		node.scale.y = 1.0


## A sprinkle of tiny flat dots (seeds, crumbs, glitter) inside the splat.
func _dots(color: Color, count: int, spread: float, size_range: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * spread
		_add_circle(st, Vector2(cos(a), sin(a)) * d, _rng.randf_range(size_range.x, size_range.y), 10)
	_decal_node(st.commit(), color, target_local + Vector3(0.0, DECAL_Y + 0.006, 0.0), 4, Vector3.ONE, 0.0)


func _decal_node(mesh: Mesh, color: Color, at: Vector3, priority: int, stretch: Vector3, spin: float) -> MeshInstance3D:
	var node := _mesh_node(mesh, _flat(color, priority))
	node.position = at
	node.rotation.y = spin
	node.scale = Vector3(stretch.x, 1.0, stretch.z)
	add_child(node)
	return node


func _splat_shape(radius: float, lumps: int, drops: int, wobble: float) -> Dictionary:
	var p1 := _rng.randf() * TAU
	var p2 := _rng.randf() * TAU
	var outline := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var r := radius * (1.0 + wobble * sin(lumps * a + p1) + wobble * 0.45 * sin((lumps + 3) * a + p2))
		outline.append(Vector2(cos(a), sin(a)) * r)
	var blobs: Array = []
	for i in drops:
		var a := _rng.randf() * TAU
		blobs.append([Vector2(cos(a), sin(a)) * radius * _rng.randf_range(1.15, 1.7), radius * _rng.randf_range(0.07, 0.15)])
	return {"outline": outline, "drops": blobs}


func _splat_mesh(shape: Dictionary, grow: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline: PackedVector2Array = shape["outline"]
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		_add_tri(st, Vector2.ZERO, a + a.normalized() * grow, b + b.normalized() * grow)
	for drop: Array in shape["drops"]:
		_add_circle(st, drop[0], drop[1] + grow, 12)
	return st.commit()


## A flat polygon on the board (2D y maps to ±Z by `up`), fanned from its centroid; `grow` pushes
## the outline outwards for an ink rim.
func _poly_xz(points: PackedVector2Array, size: float, up: float, grow := 0.0) -> ArrayMesh:
	var center := Vector2.ZERO
	for p in points:
		center += p
	center /= points.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		a = (a + (a - center).normalized() * grow / size) * size
		b = (b + (b - center).normalized() * grow / size) * size
		var c := center * size
		_add_tri(st, Vector2(c.x, c.y * up), Vector2(a.x, a.y * up), Vector2(b.x, b.y * up))
	return st.commit()


## Chaikin corner cutting: rounds a rough outline into a soft cartoon shape.
static func _smooth(points: PackedVector2Array, iterations: int) -> PackedVector2Array:
	var p := points
	for it in iterations:
		var q := PackedVector2Array()
		for i in p.size():
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			q.append(a.lerp(b, 0.25))
			q.append(a.lerp(b, 0.75))
		p = q
	return p


func _add_circle(st: SurfaceTool, center: Vector2, radius: float, segments: int) -> void:
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		_add_tri(st, center, center + Vector2(cos(a0), sin(a0)) * radius, center + Vector2(cos(a1), sin(a1)) * radius)


func _add_tri(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2) -> void:
	for p in [a, b, c]:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(p.x, 0.0, p.y))


func _particles(at: Vector3, count: int, mesh: Mesh, colors: Array, speed: Vector2, opts := {}) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = opts.get("explosiveness", 0.92)
	p.amount = count
	p.lifetime = opts.get("lifetime", 0.9)
	p.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true  # Without it, unspawned particles draw as squares and size curves are ignored.
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 5
	p.material_override = m
	p.direction = Vector3.UP
	p.spread = opts.get("spread", 65.0)
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = opts.get("gravity", Vector3(0.0, -9.0, 0.0))
	p.damping_min = opts.get("damping", 0.0)
	p.damping_max = opts.get("damping", 0.0)
	var spin: float = opts.get("spin", 0.0)
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.75, 0.85))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var ramp_colors := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / colors.size())
		ramp_colors.append(colors[i])
	ramp.offsets = offsets
	ramp.colors = ramp_colors
	p.color_initial_ramp = ramp
	p.position = at
	p.emitting = true
	add_child(p)


## Three cartoon flies circling a spot.
func _flies(at: Vector3) -> void:
	var swarm := Node3D.new()
	swarm.position = at
	add_child(swarm)
	_keep.append(swarm)
	for i in 3:
		var a := TAU * i / 3.0
		var fly := Node3D.new()
		fly.position = Vector3(cos(a) * 0.2, 0.04 * i, sin(a) * 0.2)
		swarm.add_child(fly)
		_part(fly, _sphere(0.022), INK, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
		_part(fly, _sphere(0.02), Color(1.0, 1.0, 1.0, 0.85), Vector3(0.0, 0.02, 0.0), Vector3.ZERO, Vector3(1.4, 0.4, 0.8), 0.0, 0.0)
	var t := create_tween().set_loops(8)
	t.tween_property(swarm, "rotation:y", TAU, 0.6).from(0.0)
	var bob := create_tween().set_loops(10)
	bob.tween_property(swarm, "position:y", at.y + 0.08, 0.22).set_trans(Tween.TRANS_SINE)
	bob.tween_property(swarm, "position:y", at.y - 0.04, 0.22).set_trans(Tween.TRANS_SINE)


func _word(text: String, color: Color, delay := 0.0, at := Vector3.INF) -> void:
	var spot := target_local if at == Vector3.INF else at
	var l := Label3D.new()
	l.text = text
	if _font == null:
		_font = load(FONT_PATH)
	l.font = _font
	l.font_size = 120
	l.outline_size = 34
	l.pixel_size = 0.0028
	l.modulate = color
	l.outline_modulate = INK
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 20
	l.outline_render_priority = 19
	l.position = spot + Vector3(0.0, 0.75, 0.0)
	l.scale = Vector3.ONE * 0.01
	add_child(l)
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(l, "scale", Vector3.ONE * 1.18, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "scale", Vector3.ONE, 0.1)
	t.tween_property(l, "position:y", l.position.y + 0.3, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.3)
	t.tween_callback(l.queue_free)


# --- Building blocks --------------------------------------------------------------------------

## A toon-shaded part with an optional inverted-hull ink outline (hull = scale factor, 0 = none).
func _part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3, scl: Vector3, hull := 1.08,
		shine := 0.4, glow := false) -> MeshInstance3D:
	var material: StandardMaterial3D
	if glow:
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color
	else:
		material = _toon(color, shine)
	var mi := _mesh_node(mesh, material)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	if hull > 0.0:
		var outline := _mesh_node(mesh, _ink_hull())
		outline.scale = Vector3.ONE * hull
		mi.add_child(outline)
	return mi


static func _mesh_node(mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _toon(color: Color, shine: float) -> StandardMaterial3D:
	var key := "%s/%s" % [color.to_html(), shine]
	if not _toons.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_TOON
		m.roughness = lerpf(0.5, 0.18, shine)
		m.rim_enabled = true
		m.rim = lerpf(0.1, 0.35, shine)
		m.rim_tint = 0.5
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_toons[key] = m
	return _toons[key]


static func _ink_hull() -> StandardMaterial3D:
	if _hull == null:
		_hull = StandardMaterial3D.new()
		_hull.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hull.cull_mode = BaseMaterial3D.CULL_FRONT
		_hull.albedo_color = INK
	return _hull


## Unshaded, fadeable, double-sided material for flat splats. One per use so it can fade alone.
func _flat(color: Color, priority: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	m.render_priority = priority
	_fade_mats.append(m)
	return m


static func _sphere(r: float) -> SphereMesh:
	var key := "sphere/%s" % r
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 16
		m.rings = 8
		_meshes[key] = m
	return _meshes[key]


static func _cyl(top: float, bottom: float, height: float) -> CylinderMesh:
	var key := "cyl/%s/%s/%s" % [top, bottom, height]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = height
		m.radial_segments = 16
		m.rings = 1
		_meshes[key] = m
	return _meshes[key]


static func _torus(inner: float, outer: float) -> TorusMesh:
	var key := "torus/%s/%s" % [inner, outer]
	if not _meshes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 20
		m.ring_segments = 10
		_meshes[key] = m
	return _meshes[key]


static func _capsule(r: float, h: float) -> CapsuleMesh:
	var key := "capsule/%s/%s" % [r, h]
	if not _meshes.has(key):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 12
		m.rings = 4
		_meshes[key] = m
	return _meshes[key]


static func _box(size: Vector3) -> BoxMesh:
	var key := "box/%s" % size
	if not _meshes.has(key):
		var m := BoxMesh.new()
		m.size = size
		_meshes[key] = m
	return _meshes[key]


## Flat shapes in the XY plane for billboard particles.
static func _flat_mesh(key: String, points: PackedVector2Array) -> ArrayMesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var center := Vector2.ZERO
		for p in points:
			center += p
		center /= points.size()
		for i in points.size():
			for v in [center, points[i], points[(i + 1) % points.size()]]:
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(v.x, v.y, 0.0))
		_meshes[key] = st.commit()
	return _meshes[key]


static func _circle_mesh(r: float) -> ArrayMesh:
	var pts := PackedVector2Array()
	for i in 12:
		pts.append(Vector2(cos(TAU * i / 12.0), sin(TAU * i / 12.0)) * r)
	return _flat_mesh("circle/%s" % r, pts)


static func _star_mesh(r: float) -> ArrayMesh:
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * i / 8.0
		pts.append(Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.28))
	return _flat_mesh("star/%s" % r, pts)


static func _heart_mesh(r: float) -> ArrayMesh:
	var pts := PackedVector2Array()
	for i in 28:
		var t := TAU * i / 28.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		pts.append(Vector2(x, y + 2.0) * (r / 16.0))
	return _flat_mesh("heart/%s" % r, pts)


static func _shard_mesh() -> ArrayMesh:
	return _flat_mesh("shard", PackedVector2Array([Vector2(-0.03, -0.035), Vector2(0.04, -0.02), Vector2(0.015, 0.04)]))


static func _feather_mesh() -> ArrayMesh:
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(Vector2(cos(a) * 0.025, sin(a) * 0.075))
	return _flat_mesh("feather", pts)


static func _confetti_mesh() -> ArrayMesh:
	return _flat_mesh("confetti", PackedVector2Array([Vector2(-0.035, -0.018), Vector2(0.035, -0.018), Vector2(0.035, 0.018), Vector2(-0.035, 0.018)]))


## A little "~" stink wiggle.
static func _wave_mesh() -> ArrayMesh:
	if not _meshes.has("wave"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev_top := Vector2.ZERO
		var prev_bottom := Vector2.ZERO
		for i in 13:
			var x := -0.09 + 0.18 * i / 12.0
			var y := sin(i / 12.0 * TAU * 1.5) * 0.025
			var top := Vector2(x, y + 0.01)
			var bottom := Vector2(x, y - 0.01)
			if i > 0:
				for v in [prev_top, prev_bottom, top, top, prev_bottom, bottom]:
					st.set_normal(Vector3.BACK)
					st.add_vertex(Vector3(v.x, v.y, 0.0))
			prev_top = top
			prev_bottom = bottom
		_meshes["wave"] = st.commit()
	return _meshes["wave"]


## Soft round shadow under the projectile, in the XZ plane.
static func _disc_mesh() -> ArrayMesh:
	if not _meshes.has("disc"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 20:
			var a0 := TAU * i / 20.0
			var a1 := TAU * (i + 1) / 20.0
			for p in [Vector2.ZERO, Vector2(cos(a0), sin(a0)) * 0.26, Vector2(cos(a1), sin(a1)) * 0.26]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x, 0.0, p.y))
		_meshes["disc"] = st.commit()
	return _meshes["disc"]


# --- Holiday splats -------------------------------------------------------------------------------

func _splat_candy_corn() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5), 0.1, 1.3)
	for i in 6:
		var corn := Node3D.new()
		_part(corn, _cyl(0.0, 0.035, 0.04), Color("ffffff"), Vector3(0.0, 0.045, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.4)
		_part(corn, _cyl(0.035, 0.055, 0.045), Color("ff8a1f"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.1, 0.4)
		_part(corn, _cyl(0.055, 0.065, 0.035), Color("ffd23f"), Vector3(0.0, -0.04, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.4)
		var a := TAU * i / 6.0 + _rng.randf() * 0.5
		corn.position = target_local + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.18, 0.36) + Vector3(0.0, 0.04, 0.0)
		corn.rotation = Vector3(PI * 0.5, _rng.randf() * TAU, 0.0)
		add_child(corn)
		_keep.append(corn)
	_particles(target_local, 16, _cyl(0.0, 0.03, 0.05), [Color("ffffff"), Color("ff8a1f"), Color("ffd23f")], Vector2(1.6, 3.0), {"spin": 360.0})


func _splat_fruitcake() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.09, 1.25)
	_decal(Color(0.55, 0.36, 0.2, 0.35), 0.34, 6, 0, 0.1, Vector3.ZERO, false, false)
	_dots(Color("8a4a1e"), 8, 0.36, Vector2(0.02, 0.035))
	_dots(Color("e8344e"), 3, 0.3, Vector2(0.015, 0.025))
	_particles(target_local, 14, _circle_mesh(0.035), [Color("8a4a1e"), Color("a8642a")], Vector2(1.0, 2.2))


func _splat_torotot() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5), 0.13, 1.5)
	_word("TOOOT!", WORDS["torotot"][1], 0.7, target_local + Vector3(0.35, 0.15, 0.0))
	for delay in [0.0, 0.7]:
		var ring := _mesh_node(_torus(0.2, 0.24), _flat(Color(1.0, 0.4, 0.6, 0.9), 3))
		ring.position = target_local + Vector3(0.0, 0.12, 0.0)
		ring.scale = Vector3.ONE * 0.3
		add_child(ring)
		var mat: StandardMaterial3D = ring.material_override
		var t := create_tween()
		t.tween_interval(delay)
		t.tween_property(ring, "scale", Vector3(2.4, 1.0, 2.4), 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.45)
		t.tween_callback(ring.queue_free)
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 24, _confetti_mesh(), PARTY, Vector2(1.6, 3.2),
		{"gravity": Vector3(0.0, -2.5, 0.0), "lifetime": 1.6, "spin": 540.0, "spread": 45.0, "damping": 1.2})


func _splat_love_letter() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf_range(-0.4, 0.4)), 0.03, 1.4)
	_particles(target_local + Vector3(0.0, 0.15, 0.0), 14, _heart_mesh(0.09), [Color("ff2f5f"), Color("ff9ec7"), Color("ff6f9f")], Vector2(0.6, 1.3),
		{"gravity": Vector3(0.0, 0.7, 0.0), "lifetime": 1.8, "explosiveness": 0.5})


func _splat_red_envelope() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.03, 1.4)
	for c in [Color("ffcf3f"), Color("ffe680")]:
		_dots(c, 6, 0.38, Vector2(0.025, 0.04))
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 22, _circle_mesh(0.05), [Color("ffcf3f"), Color("ffe680"), Color("d4a017")], Vector2(1.8, 3.4),
		{"spin": 360.0, "lifetime": 1.2})


func _splat_pumpkin_pie() -> void:
	_drop_projectile()
	_decal(Color("e8892a"), 0.44, 9, 6, 0.18)
	_decal(Color("fff8ec"), 0.14, 6, 0, 0.06, Vector3(0.04, 0.004, -0.03), true, true)
	_dots(Color("d9a25f"), 7, 0.36, Vector2(0.025, 0.045))
	_particles(target_local, 18, _circle_mesh(0.05), [Color("e8892a"), Color("f0a050"), Color("fff8ec")], Vector2(1.8, 3.4))


func _splat_beach_ball() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.22, 1.5)
	var bounce := create_tween()
	for h in [0.55, 0.3, 0.12]:
		bounce.tween_property(_proj, "position:y", 0.22 + h, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		bounce.tween_property(_proj, "position:y", 0.22, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_decal(Color(0.95, 0.85, 0.6, 0.4), 0.3, 6, 0, 0.1, Vector3.ZERO, false, false)
	_particles(target_local, 12, _circle_mesh(0.035), [Color("f2d79a"), Color("e6c27f")], Vector2(1.0, 2.0))


func _splat_palayok() -> void:
	_drop_projectile()
	_decal(Color(0.78, 0.39, 0.23, 0.45), 0.36, 7, 3, 0.18, Vector3.ZERO, false, false)
	_particles(target_local, 16, _shard_mesh(), [Color("c8643a"), Color("8a3a1e"), Color("e07a4a")], Vector2(1.6, 3.4), {"spin": 360.0})
	var sweets := [Color("ff8ec0"), Color("ffcf3f"), Color("27c98f"), Color("3d8bff"), Color("ffffff")]
	for i in 9:
		var candy := _mesh_node(_sphere(0.035 + _rng.randf() * 0.015), _toon(sweets[i % sweets.size()], 0.6))
		var a := TAU * i / 9.0 + _rng.randf() * 0.4
		candy.position = target_local + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.08, 0.32) + Vector3(0.0, 0.04, 0.0)
		add_child(candy)
		_keep.append(candy)
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 14, _circle_mesh(0.035), sweets, Vector2(1.5, 3.0))


# --- Themed collections -----------------------------------------------------------------------

func _splat_wave() -> void:
	_drop_projectile()
	_decal(Color(0.25, 0.42, 0.75, 0.75), 0.5, 9, 7, 0.2)
	_decal(Color(1.0, 1.0, 1.0, 0.85), 0.2, 7, 0, 0.16, Vector3(0.1, 0.004, -0.06), false, false)
	_dots(Color("ffffff"), 9, 0.42, Vector2(0.025, 0.045))
	_particles(target_local, 28, _circle_mesh(0.045), [Color("ffffff"), Color("8fc6ff"), Color("3f6aae")], Vector2(2.2, 4.4), {"spread": 50.0})
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 8, _wave_mesh(), [Color("ffffff"), Color("dff3ff")], Vector2(0.6, 1.2),
		{"gravity": Vector3(0.0, -1.0, 0.0), "lifetime": 1.3, "spin": 120.0})


func _splat_cannonball() -> void:
	_rest_projectile(Basis.IDENTITY, 0.18, 1.3)
	_decal(Color(0.12, 0.1, 0.12, 0.7), 0.46, 11, 6, 0.28, Vector3.ZERO, false, false)
	_particles(target_local + Vector3(0.0, 0.15, 0.0), 22, _circle_mesh(0.04), [Color("fff6c8"), Color("ffb020"), Color("ff6a1a")], Vector2(2.0, 4.0),
		{"spread": 80.0, "lifetime": 0.7})
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 12, _circle_mesh(0.12), [Color(0.85, 0.82, 0.78, 0.8), Color(0.6, 0.58, 0.56, 0.7)], Vector2(0.4, 0.9),
		{"gravity": Vector3(0.0, 0.6, 0.0), "lifetime": 1.8, "explosiveness": 0.6, "spread": 70.0})


func _splat_smoke_bomb() -> void:
	_drop_projectile()
	_decal(Color(0.35, 0.3, 0.45, 0.45), 0.44, 8, 3, 0.2, Vector3.ZERO, false, false)
	var smoke := Color(0.55, 0.5, 0.68, 0.6)
	var cloud := Node3D.new()
	for i in 5:
		var a := TAU * i / 5.0
		var puff := _mesh_node(_sphere(0.17 + 0.03 * (i % 2)), _toon(smoke, 0.2))
		puff.position = Vector3(cos(a) * 0.16, 0.18 + 0.06 * (i % 2), sin(a) * 0.16)
		cloud.add_child(puff)
	var top := _mesh_node(_sphere(0.2), _toon(smoke, 0.2))
	top.position = Vector3(0.0, 0.32, 0.0)
	cloud.add_child(top)
	cloud.position = target_local
	cloud.scale = Vector3.ONE * 0.3
	add_child(cloud)
	_keep.append(cloud)
	var t := create_tween()
	t.tween_property(cloud, "scale", Vector3.ONE * 1.15, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(cloud, "scale", Vector3.ONE, 0.3)
	_particles(target_local + Vector3(0.0, 0.25, 0.0), 8, _star_mesh(0.07), [Color("c9d2de"), Color("8a94a6")], Vector2(1.5, 2.6),
		{"spin": 720.0, "spread": 80.0, "lifetime": 1.0})
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 14, _circle_mesh(0.1), [Color(0.6, 0.55, 0.75, 0.7), Color(0.45, 0.4, 0.6, 0.6)], Vector2(0.4, 1.0),
		{"gravity": Vector3(0.0, 0.5, 0.0), "lifetime": 1.6, "explosiveness": 0.7, "spread": 90.0})


# --- The big batch --------------------------------------------------------------------------------

## The projectile stops and hovers over the landing spot (clouds, drones, saucers).
func _hover_projectile(height: float, size: float) -> void:
	_proj.basis = Basis.IDENTITY
	_proj.scale = Vector3.ONE * size
	var t := create_tween()
	t.tween_property(_proj, "position", target_local + Vector3(0.0, height, 0.0), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var bob := create_tween().set_loops(8)
	bob.tween_property(_proj, "position:y", target_local.y + height + 0.05, 0.25).set_trans(Tween.TRANS_SINE).set_delay(0.2)
	bob.tween_property(_proj, "position:y", target_local.y + height - 0.03, 0.25).set_trans(Tween.TRANS_SINE)


## Flies the hovering projectile up and away after `delay`.
func _leave(delay: float) -> void:
	var proj := _proj
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(proj, "position", proj.position + Vector3(_rng.randf_range(-1.5, 1.5), 3.0, 0.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(proj, "scale", Vector3.ONE * 0.05, 0.45)
	t.tween_callback(proj.hide)


func _splat_flash_flood() -> void:
	_hover_projectile(0.9, 1.4)
	_keep.append(_proj)
	_rain(target_local + Vector3(0.0, 0.8, 0.0), 1.6)
	var shape := _splat_shape(0.62, 9, 0, 0.08)
	var pool: Array[MeshInstance3D] = [
		_decal_node(_splat_mesh(shape, 0.035), Color(INK, 0.6), target_local + Vector3(0.0, DECAL_Y - 0.004, 0.0), 1, Vector3.ONE, 0.0),
		_decal_node(_splat_mesh(shape, 0.0), Color(0.3, 0.62, 0.98, 0.72), target_local + Vector3(0.0, DECAL_Y, 0.0), 2, Vector3.ONE, 0.0),
	]
	for node in pool:
		node.scale = Vector3(0.15, 1.0, 0.15)
		create_tween().tween_property(node, "scale", Vector3.ONE, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for delay in [0.3, 0.8, 1.3]:
		_ripple(target_local + Vector3(_rng.randf_range(-0.2, 0.2), DECAL_Y + 0.008, _rng.randf_range(-0.2, 0.2)), Color(0.85, 0.95, 1.0, 0.9), delay)
	var duck := Node3D.new()
	add_child(duck)
	_duck(duck, Vector3.ZERO, 0.9)
	duck.position = target_local + Vector3(0.25, 0.06, 0.1)
	duck.scale = Vector3.ONE * 0.01
	_keep.append(duck)
	var t := create_tween()
	t.tween_interval(0.9)
	t.tween_property(duck, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(duck, "position", target_local + Vector3(-0.25, 0.06, -0.12), 1.6).set_trans(Tween.TRANS_SINE)


func _splat_mega_missile() -> void:
	_drop_projectile()
	_decal(Color(0.12, 0.1, 0.12, 0.7), 0.62, 12, 8, 0.3, Vector3.ZERO, false, false)
	var cloud := Node3D.new()
	cloud.position = target_local
	add_child(cloud)
	_keep.append(cloud)
	_part(cloud, _cyl(0.1, 0.17, 0.6), Color("ff8a1f"), Vector3(0.0, 0.3, 0.0), Vector3.ZERO, Vector3.ONE, 1.05, 0.2)
	for i in 7:
		var a := TAU * i / 7.0
		_part(cloud, _sphere(0.17), Color("ffb020") if i % 2 == 0 else Color("ff8a1f"), Vector3(cos(a) * 0.22, 0.68, sin(a) * 0.22), Vector3.ZERO, Vector3.ONE, 1.06, 0.2)
	_part(cloud, _sphere(0.26), Color("ffcf3f"), Vector3(0.0, 0.78, 0.0), Vector3.ZERO, Vector3(1.0, 0.8, 1.0), 1.05, 0.2)
	for i in 6:
		var a := TAU * i / 6.0
		_part(cloud, _sphere(0.11), Color("c9c2b0"), Vector3(cos(a) * 0.24, 0.06, sin(a) * 0.24), Vector3.ZERO, Vector3.ONE, 1.08, 0.2)
	cloud.scale = Vector3(0.25, 0.05, 0.25)
	create_tween().tween_property(cloud, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var ring := _mesh_node(_torus(0.2, 0.26), _flat(Color(1.0, 0.85, 0.5, 0.9), 3))
	ring.position = target_local + Vector3(0.0, 0.05, 0.0)
	add_child(ring)
	var mat: StandardMaterial3D = ring.material_override
	var t := create_tween()
	t.tween_property(ring, "scale", Vector3(5.0, 1.0, 5.0), 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.55)
	t.tween_callback(ring.queue_free)
	_flash_light(Color("ffb020"), 4.0)
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 30, _circle_mesh(0.05), [Color("fff6c8"), Color("ffb020"), Color("ff6a1a")], Vector2(2.4, 4.8), {"spread": 80.0, "lifetime": 0.8})
	_particles(target_local + Vector3(0.0, 0.9, 0.0), 12, _circle_mesh(0.12), [Color(0.9, 0.86, 0.8, 0.8), Color(0.7, 0.66, 0.62, 0.7)], Vector2(0.3, 0.8),
		{"gravity": Vector3(0.0, 0.5, 0.0), "lifetime": 2.0, "explosiveness": 0.5, "spread": 90.0})


func _splat_drone_drop() -> void:
	_hover_projectile(0.85, 1.3)
	create_tween().set_loops(6).tween_property(_proj, "rotation:y", TAU, 0.4).from(0.0)
	var bomb_spot := target_local + Vector3(0.0, 0.7, 0.0)
	var t := create_tween()
	t.tween_interval(0.45)
	t.tween_callback(func() -> void:
		var carried := _proj.get_node_or_null("Bomb")
		if carried:
			carried.visible = false
		var bomb := Node3D.new()
		add_child(bomb)
		_part(bomb, _sphere(0.065), Color("ff4f8b"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.1, 0.6)
		bomb.position = bomb_spot
		var fall := create_tween()
		fall.tween_property(bomb, "position", target_local + Vector3(0.0, 0.06, 0.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_callback(bomb.queue_free)
		fall.tween_callback(_paint_pop))
	_leave(1.0)


func _paint_pop() -> void:
	_decal(Color("ff4f8b"), 0.34, 8, 6, 0.22)
	_decal(Color("2ef6ff"), 0.16, 6, 3, 0.2, Vector3(0.1, 0.004, -0.06), true, false)
	_particles(target_local, 22, _circle_mesh(0.045), [Color("ff4f8b"), Color("2ef6ff"), Color("ffffff")], Vector2(2.0, 3.8))
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 20, _confetti_mesh(), PARTY, Vector2(1.6, 3.2), {"gravity": Vector3(0.0, -2.5, 0.0), "lifetime": 1.6, "spin": 540.0, "damping": 1.2})


func _splat_bird_drop() -> void:
	_drop_projectile()
	_decal(Color("f7f7f2"), 0.3, 7, 6, 0.24)
	_decal(Color("8a9a6a"), 0.08, 5, 0, 0.2, Vector3(0.03, 0.004, 0.02), false, false)
	_particles(target_local, 10, _circle_mesh(0.03), [Color("f7f7f2")], Vector2(1.2, 2.4))
	_particles(target_local + Vector3(0.0, 1.0, 0.0), 3, _feather_mesh(), [Color.WHITE, Color("d8dde6")], Vector2(0.1, 0.3),
		{"gravity": Vector3(0.0, -0.6, 0.0), "lifetime": 2.6, "spin": 120.0, "damping": 0.5, "spread": 60.0})


func _splat_tomato_volley() -> void:
	_drop_projectile()
	for i in 3:
		var a := TAU * i / 3.0 + _rng.randf() * 0.5
		_decal(Color("e04a32"), 0.24, 7, 5, 0.22, Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.2, 0.32) + Vector3(0.0, 0.001 * i, 0.0))
	_dots(Color("ffd23f"), 14, 0.5, Vector2(0.016, 0.026))
	_dots(Color("9bb84a"), 6, 0.45, Vector2(0.03, 0.05))
	_particles(target_local, 26, _circle_mesh(0.045), [Color("e04a32"), Color("ff6a4a"), Color("9bb84a")], Vector2(1.8, 3.8))


func _splat_egg_dozen() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.05, 1.2)
	for i in 5:
		var a := TAU * i / 5.0 + _rng.randf() * 0.4
		var off := Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.3, 0.44)
		_decal(Color(1.0, 1.0, 0.95, 0.9), 0.16, 5, 2, 0.14, off + Vector3(0.0, 0.001 * i, 0.0), true, false)
		_decal(Color("ffc21a"), 0.06, 6, 0, 0.03, off + Vector3(0.0, 0.006, 0.0), true, true)
	_particles(target_local, 18, _shard_mesh(), [Color("fffaf0"), Color("efe2c4")], Vector2(1.5, 3.2), {"spin": 360.0})


func _splat_paper_airplane() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, 0.15), 0.06, 1.4)
	_particles(target_local + Vector3(0.0, 0.25, 0.0), 6, _star_mesh(0.06), [Color.WHITE, Color("cfe8ff")], Vector2(0.3, 0.7),
		{"gravity": Vector3.ZERO, "lifetime": 1.2, "spin": 180.0})


func _splat_spitball() -> void:
	_drop_projectile()
	_decal(Color(0.9, 0.95, 1.0, 0.75), 0.2, 6, 5, 0.25)
	_dots(Color(1.0, 1.0, 1.0, 0.9), 6, 0.22, Vector2(0.012, 0.022))
	_particles(target_local, 10, _circle_mesh(0.025), [Color("dff1ff"), Color("eef3f7")], Vector2(1.0, 2.2))


func _splat_foghorn() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5), 0.12, 1.5)
	for delay in [0.0, 0.35, 0.7]:
		_ripple(target_local + Vector3(0.0, 0.14, 0.0), Color(1.0, 0.72, 0.3, 0.9), delay, 3.0)
	var shake := create_tween().set_loops(10)
	shake.tween_property(_proj, "position:x", target_local.x + 0.02, 0.04)
	shake.tween_property(_proj, "position:x", target_local.x - 0.02, 0.04)


func _splat_whoopee() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.05, 1.5)
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_property(_proj, "scale", Vector3(1.75, 0.55, 1.75), 0.7).set_trans(Tween.TRANS_SINE)
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 10, _wave_mesh(), [Color("ffc0dc"), Color("cfff9a")], Vector2(0.4, 0.9),
		{"gravity": Vector3(0.0, 0.6, 0.0), "lifetime": 1.6, "explosiveness": 0.2, "spread": 50.0})


func _splat_duck_shower() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.1, 1.3)
	for i in 6:
		var a := TAU * i / 6.0 + _rng.randf() * 0.5
		var spot := target_local + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.25, 0.5) + Vector3(0.0, 0.08, 0.0)
		var duck := Node3D.new()
		add_child(duck)
		_duck(duck, Vector3.ZERO, 0.8)
		duck.position = spot + Vector3(0.0, 2.4, 0.0)
		duck.rotation.y = _rng.randf() * TAU
		duck.visible = false
		_keep.append(duck)
		var t := create_tween()
		t.tween_interval(0.12 + i * 0.12)
		t.tween_callback(duck.show)
		t.tween_property(duck, "position", spot, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_particles(target_local, 12, _circle_mesh(0.035), [Color("bfe8ff"), Color("6fd0ff")], Vector2(1.0, 2.0))


func _splat_fish_slap() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.07, 1.5)
	_decal(Color(0.35, 0.75, 1.0, 0.5), 0.3, 7, 5, 0.2, Vector3.ZERO, false, true)
	var flop := create_tween().set_loops(6)
	flop.tween_property(_proj, "rotation:z", 0.45, 0.12).set_delay(0.3)
	flop.tween_property(_proj, "rotation:z", -0.45, 0.12)
	_particles(target_local, 16, _circle_mesh(0.035), [Color("8fc6ff"), Color("dff3ff")], Vector2(1.4, 2.8))


func _splat_ink_pot() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5), 0.1, 1.2)
	_decal(Color("1d1736"), 0.5, 10, 9, 0.3, Vector3(0.12, 0.0, 0.0), false, true)
	_dots(Color("3a3560"), 6, 0.4, Vector2(0.03, 0.05))
	_particles(target_local, 18, _circle_mesh(0.04), [Color("1d1736"), Color("2a2350")], Vector2(1.6, 3.2))


func _splat_lightning_zap() -> void:
	_hover_projectile(1.0, 1.3)
	_keep.append(_proj)
	for delay in [0.25, 0.7]:
		_zap(target_local + Vector3(0.0, 0.92, 0.0), target_local + Vector3(_rng.randf_range(-0.12, 0.12), 0.02, _rng.randf_range(-0.12, 0.12)), delay)
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_callback(func() -> void:
		_decal(Color(0.12, 0.1, 0.12, 0.65), 0.3, 11, 4, 0.3, Vector3.ZERO, false, false)
		_particles(target_local + Vector3(0.0, 0.1, 0.0), 16, _star_mesh(0.06), [Color("ffe066"), Color.WHITE], Vector2(1.5, 3.0), {"spin": 360.0, "lifetime": 0.6})
		_flash_light(Color("ffe066"), 3.0))


func _splat_anvil() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.12, 1.4)
	_decal(Color(0.15, 0.12, 0.1, 0.55), 0.38, 13, 0, 0.35, Vector3.ZERO, false, false)
	_particles(target_local + Vector3(0.0, 0.55, 0.0), 6, _star_mesh(0.08), [Color("ffe14d"), Color.WHITE], Vector2(0.3, 0.6),
		{"gravity": Vector3.ZERO, "lifetime": 1.6, "spin": 180.0})
	_particles(target_local + Vector3(0.0, 0.05, 0.0), 14, _circle_mesh(0.08), [Color(0.82, 0.78, 0.72, 0.8), Color(0.66, 0.62, 0.58, 0.7)], Vector2(0.8, 1.6),
		{"gravity": Vector3(0.0, -0.5, 0.0), "lifetime": 1.2, "spread": 85.0})


func _splat_piano() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, 0.2), 0.2, 1.3)
	_decal(Color(0.15, 0.12, 0.1, 0.45), 0.42, 12, 0, 0.3, Vector3.ZERO, false, false)
	_particles(target_local + Vector3(0.0, 0.5, 0.0), 10, _note_mesh(), [Color.WHITE, Color("ffe066"), Color("ff8ec0")], Vector2(0.5, 1.1),
		{"gravity": Vector3(0.0, 0.5, 0.0), "lifetime": 2.0, "explosiveness": 0.6, "spin": 90.0})
	_particles(target_local + Vector3(0.0, 0.05, 0.0), 14, _circle_mesh(0.08), [Color(0.82, 0.78, 0.72, 0.8)], Vector2(0.8, 1.6),
		{"gravity": Vector3(0.0, -0.5, 0.0), "lifetime": 1.2, "spread": 85.0})


func _splat_ufo() -> void:
	_hover_projectile(1.05, 1.4)
	var beam := _mesh_node(_cyl(0.12, 0.42, 0.98), _flat(Color(0.55, 1.0, 0.75, 0.0), 3))
	beam.position = target_local + Vector3(0.0, 0.52, 0.0)
	add_child(beam)
	var mat: StandardMaterial3D = beam.material_override
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_property(mat, "albedo_color:a", 0.38, 0.12)
	t.tween_interval(1.1)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.15)
	for ring: Array in [[0.44, Color(0.92, 0.95, 0.6, 0.55)], [0.31, Color(0.55, 0.75, 0.3, 0.55)], [0.16, Color(0.92, 0.95, 0.6, 0.6)]]:
		_decal(ring[1], ring[0], 0, 0, 0.0, Vector3(0.0, 0.002 * (0.5 - ring[0]), 0.0), false, false, Vector3.ONE, 0.0)
	_particles(target_local + Vector3(0.0, 0.05, 0.0), 16, _star_mesh(0.05), [Color("4dffb0"), Color.WHITE], Vector2(0.6, 1.2),
		{"gravity": Vector3(0.0, 1.2, 0.0), "lifetime": 1.4, "explosiveness": 0.3, "spread": 15.0})
	_leave(1.5)


func _splat_tornado() -> void:
	_rest_projectile(Basis.IDENTITY, 0.2, 1.4)
	create_tween().set_loops(12).tween_property(_proj, "rotation:y", TAU, 0.25).from(0.0)
	var wander := create_tween()
	for i in 3:
		wander.tween_property(_proj, "position:x", target_local.x + _rng.randf_range(-0.25, 0.25), 0.5).set_trans(Tween.TRANS_SINE)
		wander.parallel().tween_property(_proj, "position:z", target_local.z + _rng.randf_range(-0.25, 0.25), 0.5).set_trans(Tween.TRANS_SINE)
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 16, _feather_mesh(), [Color("8ac44a"), Color("d9a35c"), Color("c9d2de")], Vector2(1.0, 2.0),
		{"gravity": Vector3(0.0, -1.0, 0.0), "lifetime": 1.6, "spin": 360.0, "damping": 0.6})


func _splat_bees() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.14, 1.3)
	var swarm := Node3D.new()
	swarm.position = target_local + Vector3(0.0, 0.4, 0.0)
	add_child(swarm)
	_keep.append(swarm)
	for i in 5:
		var a := TAU * i / 5.0
		var bee := Node3D.new()
		bee.position = Vector3(cos(a) * (0.22 + 0.06 * (i % 2)), 0.05 * (i % 3), sin(a) * (0.22 + 0.06 * (i % 2)))
		swarm.add_child(bee)
		_part(bee, _sphere(0.03), Color("ffd23f"), Vector3.ZERO, Vector3.ZERO, Vector3(1.3, 1.0, 1.0), 1.15, 0.4)
		_part(bee, _box(Vector3(0.012, 0.05, 0.05)), INK, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
		_part(bee, _sphere(0.022), Color(1.0, 1.0, 1.0, 0.85), Vector3(0.0, 0.03, 0.0), Vector3.ZERO, Vector3(1.4, 0.4, 0.8), 0.0, 0.0)
	create_tween().set_loops(8).tween_property(swarm, "rotation:y", TAU, 0.5).from(0.0)
	var bob := create_tween().set_loops(10)
	bob.tween_property(swarm, "position:y", swarm.position.y + 0.08, 0.2).set_trans(Tween.TRANS_SINE)
	bob.tween_property(swarm, "position:y", swarm.position.y - 0.04, 0.2).set_trans(Tween.TRANS_SINE)


func _splat_slime_bucket() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, PI), 0.13, 1.3)
	_decal(Color(0.49, 1.0, 0.35, 0.8), 0.56, 9, 9, 0.28)
	for i in 3:
		var bubble := _mesh_node(_sphere(0.045), _toon(Color(0.78, 1.0, 0.7, 0.8), 0.8))
		bubble.position = target_local + Vector3(_rng.randf_range(-0.35, 0.35), 0.04, _rng.randf_range(-0.35, 0.35))
		add_child(bubble)
		_keep.append(bubble)
		var t := create_tween().set_loops(4)
		t.tween_property(bubble, "scale", Vector3.ONE * 1.4, 0.3 + i * 0.1)
		t.tween_property(bubble, "scale", Vector3.ONE * 0.8, 0.3 + i * 0.1)
	_particles(target_local, 20, _circle_mesh(0.05), [Color("7dff5a"), Color("3fbf2a")], Vector2(1.6, 3.4))


func _splat_gum() -> void:
	_drop_projectile()
	var bubble := _mesh_node(_sphere(0.2), _toon(Color(1.0, 0.56, 0.75, 0.75), 0.9))
	bubble.position = target_local + Vector3(0.0, 0.2, 0.0)
	bubble.scale = Vector3.ONE * 0.2
	add_child(bubble)
	var t := create_tween()
	t.tween_property(bubble, "scale", Vector3.ONE * 1.6, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(bubble.queue_free)
	t.tween_callback(func() -> void:
		_decal(Color("ff8ec0"), 0.36, 8, 7, 0.22)
		_particles(target_local + Vector3(0.0, 0.2, 0.0), 18, _shard_mesh(), [Color("ff8ec0"), Color("ffc0dc")], Vector2(1.6, 3.0), {"spin": 360.0}))


func _splat_jelly() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.13, 1.3)
	_decal(Color(1.0, 0.35, 0.5, 0.35), 0.3, 6, 0, 0.1, Vector3.ZERO, false, false)
	var wobble := create_tween().set_loops(6)
	wobble.tween_property(_proj, "scale", Vector3(1.5, 1.1, 1.5), 0.14).set_trans(Tween.TRANS_SINE).set_delay(0.3)
	wobble.tween_property(_proj, "scale", Vector3(1.15, 1.45, 1.15), 0.14).set_trans(Tween.TRANS_SINE)


func _splat_popcorn() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, 1.2), 0.12, 1.2)
	for i in 14:
		var a := _rng.randf() * TAU
		var kernel := _mesh_node(_sphere(0.035 + _rng.randf() * 0.015), _toon(Color("fff6c8"), 0.3))
		kernel.position = target_local + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.12, 0.45) + Vector3(0.0, 0.03, 0.0)
		kernel.scale = Vector3.ONE * 0.01
		add_child(kernel)
		_keep.append(kernel)
		var t := create_tween()
		t.tween_interval(0.1 + i * 0.12)
		t.tween_property(kernel, "scale", Vector3(1.2, 0.9, 1.1), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 16, _circle_mesh(0.035), [Color("fff6c8"), Color("ffe680")], Vector2(1.4, 2.8),
		{"explosiveness": 0.15, "lifetime": 0.8})


# --- Big batch helpers ----------------------------------------------------------------------------

## A puffy cartoon cloud (rain and zap clouds).
func _cloud(root: Node3D, color: Color) -> void:
	for lump: Array in [[Vector3.ZERO, 0.17], [Vector3(0.17, -0.02, 0.0), 0.12], [Vector3(-0.17, -0.02, 0.02), 0.13], [Vector3(0.05, 0.1, -0.03), 0.12]]:
		_part(root, _sphere(lump[1]), color, lump[0], Vector3.ZERO, Vector3(1.0, 0.85, 1.0), 1.06, 0.2)


## A rubber duck.
func _duck(parent: Node3D, pos: Vector3, size: float) -> Node3D:
	var d := Node3D.new()
	d.position = pos
	d.scale = Vector3.ONE * size
	parent.add_child(d)
	_part(d, _sphere(0.12), Color("ffd23f"), Vector3.ZERO, Vector3.ZERO, Vector3(1.25, 0.85, 1.0), 1.07, 0.7)
	_part(d, _sphere(0.075), Color("ffd23f"), Vector3(0.08, 0.12, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.7)
	_part(d, _cyl(0.0, 0.03, 0.06), Color("ff8a1f"), Vector3(0.17, 0.11, 0.0), Vector3(0.0, 0.0, -PI * 0.5), Vector3(1.0, 1.0, 0.6), 1.12)
	for z in [-0.035, 0.035]:
		_part(d, _sphere(0.014), INK, Vector3(0.13, 0.15, z), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	return d


## Rain falling from a cloud over the landing spot for `length` seconds.
func _rain(at: Vector3, length: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.5
	p.mesh = _drop_mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 5
	p.material_override = m
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.28, 0.02, 0.28)
	p.direction = Vector3.DOWN
	p.spread = 4.0
	p.gravity = Vector3(0.0, -6.0, 0.0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.0
	p.color = Color(0.55, 0.82, 1.0, 0.9)
	p.position = at
	p.emitting = true
	add_child(p)
	var t := create_tween()
	t.tween_interval(length)
	t.tween_callback(func() -> void: p.emitting = false)


## A ring of water (or sound) spreading out from `at`.
func _ripple(at: Vector3, color: Color, delay: float, reach := 2.2) -> void:
	var ring := _mesh_node(_torus(0.2, 0.235), _flat(color, 3))
	ring.position = at
	ring.scale = Vector3(0.3, 0.2, 0.3)
	ring.visible = false
	add_child(ring)
	var mat: StandardMaterial3D = ring.material_override
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_callback(ring.show)
	t.tween_property(ring, "scale", Vector3(reach, 0.2, reach), 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.6)
	t.tween_callback(ring.queue_free)


## A zigzag bolt of light from `from` to `to` that flickers twice.
func _zap(from: Vector3, to: Vector3, delay: float) -> void:
	var bolt := Node3D.new()
	bolt.visible = false
	add_child(bolt)
	var points: Array[Vector3] = [from]
	for i in range(1, 5):
		points.append(from.lerp(to, i / 5.0) + Vector3(_rng.randf_range(-0.09, 0.09), 0.0, _rng.randf_range(-0.09, 0.09)))
	points.append(to)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.8, 1.7, 0.9)
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var seg := _mesh_node(_box(Vector3(0.03, 1.0, 0.03)), glow)
		seg.position = (a + b) * 0.5
		var axis := (b - a).normalized()
		var side := axis.cross(Vector3.FORWARD)
		if side.length() < 0.01:
			side = Vector3.RIGHT
		side = side.normalized()
		seg.basis = Basis(side, axis * (b - a).length(), side.cross(axis).normalized())
		bolt.add_child(seg)
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_callback(bolt.show)
	t.tween_interval(0.06)
	t.tween_callback(bolt.hide)
	t.tween_interval(0.05)
	t.tween_callback(bolt.show)
	t.tween_interval(0.12)
	t.tween_callback(bolt.queue_free)


## A quick burst of light on the landing spot.
func _flash_light(color: Color, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 3.0
	light.position = target_local + Vector3(0.0, 0.5, 0.0)
	add_child(light)
	var t := create_tween()
	t.tween_property(light, "light_energy", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(light.queue_free)


## A raindrop for billboard particles.
static func _drop_mesh() -> ArrayMesh:
	return _flat_mesh("drop", PackedVector2Array([Vector2(0.0, 0.05), Vector2(0.012, 0.0), Vector2(0.0, -0.02), Vector2(-0.012, 0.0)]))


## A music note (head and stem) for billboard particles.
static func _note_mesh() -> ArrayMesh:
	if not _meshes.has("note"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var verts: Array[Vector2] = []
		for i in 12:
			var a0 := TAU * i / 12.0
			var a1 := TAU * (i + 1) / 12.0
			verts.append_array([Vector2.ZERO, Vector2(cos(a0) * 0.04, sin(a0) * 0.03), Vector2(cos(a1) * 0.04, sin(a1) * 0.03)])
		for quad: Array in [[Vector2(0.028, 0.0), Vector2(0.04, 0.0), Vector2(0.04, 0.12), Vector2(0.028, 0.12)],
				[Vector2(0.04, 0.12), Vector2(0.075, 0.09), Vector2(0.075, 0.07), Vector2(0.04, 0.1)]]:
			verts.append_array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]])
		for v in verts:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(v.x, v.y, 0.0))
		_meshes["note"] = st.commit()
	return _meshes["note"]


# --- Content wave 3 -------------------------------------------------------------------------------

## Projectiles for the newer taunts (see _build_projectile).
func _build_more(root: Node3D, slug: String) -> void:
	match slug:
		"tsinelas":
			_slipper(root)
		"jeepney_joyride":
			var jeep := EntranceStyles._jeepney()
			jeep.scale = Vector3.ONE * 0.42
			jeep.position = Vector3(0.0, -0.16, 0.0)
			root.add_child(jeep)
		"halo_halo":
			_part(root, _cyl(0.12, 0.1, 0.3), Color(0.85, 0.95, 1.0, 0.55), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.9)
			_part(root, _cyl(0.095, 0.09, 0.08), Color("8a4ac8"), Vector3(0.0, -0.09, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
			_part(root, _cyl(0.105, 0.095, 0.07), Color("e8344e"), Vector3(0.0, -0.015, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
			_part(root, _cyl(0.112, 0.105, 0.06), Color("ffe680"), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
			_part(root, _sphere(0.13), Color("f4fbff"), Vector3(0.0, 0.15, 0.0), Vector3.ZERO, Vector3(1.0, 0.7, 1.0), 1.06, 0.3)
			_part(root, _box(Vector3(0.09, 0.05, 0.09)), Color("ffb020"), Vector3(0.02, 0.24, 0.0), Vector3(0.0, 0.4, 0.0), Vector3.ONE, 1.1, 0.6)
			_part(root, _sphere(0.05), Color("b07ae0"), Vector3(-0.05, 0.23, 0.03), Vector3.ZERO, Vector3.ONE, 1.12, 0.4)
			_part(root, _capsule(0.012, 0.36), Color("e8344e"), Vector3(0.06, 0.2, -0.03), Vector3(0.0, 0.0, -0.35), Vector3.ONE, 1.2, 0.6)
		"tabo_splash":
			_part(root, _cyl(0.12, 0.1, 0.18), Color("3d8bff"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.7)
			_part(root, _torus(0.11, 0.13), Color("6fb6ff"), Vector3(0.0, 0.09, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.7)
			_part(root, _cyl(0.1, 0.1, 0.01), Color(0.55, 0.85, 1.0, 0.85), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.9)
			_part(root, _capsule(0.026, 0.22), Color("3d8bff"), Vector3(0.2, 0.05, 0.0), Vector3(0.0, 0.0, PI * 0.5 + 0.25), Vector3.ONE, 1.1, 0.7)
		"hailstorm":
			_cloud(root, Color("6a7488"))
		"pocket_volcano":
			_part(root, _cyl(0.07, 0.24, 0.26), Color("8a5a3a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.2)
			_part(root, _cyl(0.072, 0.072, 0.02), Color(1.8, 0.75, 0.2), Vector3(0.0, 0.13, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
			for i in 3:
				var a := TAU * i / 3.0
				_part(root, _capsule(0.022, 0.12), Color(1.6, 0.9, 0.25), Vector3(cos(a) * 0.1, 0.06, sin(a) * 0.1), Vector3(sin(a) * 0.6, 0.0, -cos(a) * 0.6), Vector3.ONE, 0.0, 0.0, true)
		"meteor_shower":
			_meteor_rock(root, 1.0)
			root.add_child(_fire_trail(0.18))
		"whack_a_mole":
			_part(root, _sphere(0.15), Color("8a6440"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.0), 1.07, 0.3)
			_part(root, _sphere(0.035), Color("ff8ec0"), Vector3(0.0, 0.02, 0.15), Vector3.ZERO, Vector3.ONE, 1.15, 0.6)
			for x in [-0.05, 0.05]:
				_part(root, _sphere(0.018), INK, Vector3(x, 0.07, 0.125), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
		"crab_scuttle":
			_crab(root)
		"spaghetti":
			_part(root, _cyl(0.24, 0.2, 0.03), Color("fbfbf5"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.6)
			_part(root, _sphere(0.17), Color("f2c94c"), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3(1.0, 0.5, 1.0), 1.06, 0.3)
			_part(root, _sphere(0.1), Color("d63a2a"), Vector3(0.0, 0.11, 0.0), Vector3.ZERO, Vector3(1.0, 0.45, 1.0), 0.0, 0.6)
			for p: Vector3 in [Vector3(0.04, 0.14, 0.02), Vector3(-0.06, 0.12, -0.04)]:
				_part(root, _sphere(0.04), Color("7a3a1e"), p, Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
		"alarm_clock":
			_alarm_clock(root)
		"kaiju_stomp":
			_part(root, _box(Vector3(0.3, 0.12, 0.36)), Color("5a8a3a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.3)
			_part(root, _cyl(0.12, 0.14, 0.26), Color("5a8a3a"), Vector3(0.0, 0.18, 0.05), Vector3.ZERO, Vector3.ONE, 1.06, 0.3)
			for x in [-0.1, 0.0, 0.1]:
				_part(root, _cyl(0.0, 0.035, 0.1), Color("f4ead2"), Vector3(x, -0.02, -0.22), Vector3(-PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.12, 0.6)
		"message_bottle":
			_part(root, _cyl(0.08, 0.08, 0.22), Color(0.4, 0.8, 0.55, 0.7), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.9)
			_part(root, _cyl(0.035, 0.07, 0.08), Color(0.4, 0.8, 0.55, 0.7), Vector3(0.0, 0.15, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.9)
			var cork := _part(root, _cyl(0.033, 0.028, 0.06), Color("c8a070"), Vector3(0.0, 0.21, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
			cork.name = "Cork"
			_part(root, _cyl(0.04, 0.04, 0.16), Color("f2e6c8"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
		"disco_ball":
			_part(root, _cyl(0.006, 0.006, 0.5), Color("c9d2de"), Vector3(0.0, 0.4, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
			_part(root, _cyl(0.04, 0.05, 0.05), Color("8a8f9e"), Vector3(0.0, 0.17, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.8)
			_part(root, _sphere(0.16), Color("c9d2de"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 1.0)
			var tiles := [Color(1.6, 1.6, 1.8), Color(0.6, 1.4, 1.8), Color(1.8, 0.7, 1.4), Color(1.7, 1.5, 0.6)]
			for i in 14:
				var d := Vector3(cos(i * 2.4), (i % 7) / 3.5 - 0.85, sin(i * 2.4)).normalized()
				var tile := _part(root, _box(Vector3(0.05, 0.05, 0.012)), tiles[i % tiles.size()], d * 0.158, Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
				tile.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.FORWARD)
		"spray_tag":
			_part(root, _cyl(0.07, 0.07, 0.26), Color("ff3bd6"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.7)
			_part(root, _cyl(0.072, 0.072, 0.04), Color("1d1736"), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
			_part(root, _sphere(0.068), Color("ffffff"), Vector3(0.0, 0.14, 0.0), Vector3.ZERO, Vector3(1.0, 0.7, 1.0), 1.1, 0.6)
			_part(root, _box(Vector3(0.03, 0.03, 0.04)), Color("4dffb0"), Vector3(0.0, 0.18, 0.03), Vector3.ZERO, Vector3.ONE, 1.15, 0.4)
		"windup_robot":
			_robot(root)
		"tumbleweed":
			_part(root, _sphere(0.1), Color("8a6a3a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.1)
			for i in 5:
				var ring := _part(root, _torus(0.15, 0.17), Color("c8a066"), Vector3.ZERO, Vector3(i * 0.7, i * 1.25, i * 0.45), Vector3.ONE, 1.08, 0.1)
				ring.name = "Weed%d" % i
		"cuckoo_bomb":
			_part(root, _sphere(0.15), Color("c8943a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.8)
			_part(root, _cyl(0.09, 0.09, 0.02), Color("fbfbf5"), Vector3(0.0, 0.0, 0.14), Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.1, 0.4)
			_part(root, _box(Vector3(0.012, 0.07, 0.01)), INK, Vector3(0.0, 0.03, 0.155), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
			_part(root, _box(Vector3(0.05, 0.012, 0.01)), INK, Vector3(0.02, 0.0, 0.155), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
			_part(root, _cyl(0.035, 0.04, 0.05), Color("e8b850"), Vector3(0.0, 0.17, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.8)
			_part(root, _torus(0.03, 0.05), Color("e8b850"), Vector3(0.0, 0.22, 0.0), Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.12, 0.8)
		"tp_prank":
			_part(root, _cyl(0.1, 0.1, 0.16), Color("fbfbf5"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.06, 0.2)
			_part(root, _cyl(0.04, 0.04, 0.165), Color("c8a070"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 0.0, 0.2)
			_part(root, _box(Vector3(0.14, 0.006, 0.4)), Color("fbfbf5"), Vector3(0.0, -0.1, 0.2), Vector3(0.3, 0.0, 0.0), Vector3.ONE, 1.15, 0.2)
		"rubber_stamp":
			_part(root, _box(Vector3(0.3, 0.06, 0.2)), Color("e8344e"), Vector3(0.0, -0.1, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.4)
			_part(root, _box(Vector3(0.28, 0.06, 0.18)), Color("a8743a"), Vector3(0.0, -0.04, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.3)
			_part(root, _cyl(0.03, 0.04, 0.16), Color("a8743a"), Vector3(0.0, 0.07, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
			_part(root, _sphere(0.07), Color("2a2d40"), Vector3(0.0, 0.17, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.7)
		"zombie_wave":
			_part(root, _sphere(0.14), Color("6a4a3a"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.85, 1.0), 1.07, 0.1)
			_part(root, _sphere(0.06), Color("7aa83a"), Vector3(0.06, 0.09, 0.05), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
		"pot_of_gold":
			_part(root, _sphere(0.16), Color("2a2830"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.85, 1.0), 1.06, 0.7)
			_part(root, _torus(0.12, 0.155), Color("3a3842"), Vector3(0.0, 0.11, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.7)
			for i in 6:
				var a := TAU * i / 6.0
				_part(root, _cyl(0.04, 0.04, 0.012), Color("ffcf3f"), Vector3(cos(a) * 0.06, 0.15 + 0.02 * (i % 2), sin(a) * 0.06), Vector3(0.3 * sin(a), 0.0, 0.3 * cos(a)), Vector3.ONE, 1.15, 0.9)
			_part(root, _sphere(0.05), Color("ffcf3f"), Vector3(0.0, 0.16, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.9)
		"pixel_bomb":
			_part(root, _box(Vector3(0.24, 0.24, 0.24)), Color("2a2830"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.3)
			_part(root, _box(Vector3(0.08, 0.06, 0.08)), Color("8a8f9e"), Vector3(0.0, 0.15, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
			_part(root, _box(Vector3(0.05, 0.05, 0.05)), Color(1.8, 1.0, 0.3), Vector3(0.03, 0.21, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
			_part(root, _box(Vector3(0.05, 0.05, 0.02)), Color("ffffff"), Vector3(-0.06, 0.06, 0.12), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
		"mushroom_ring":
			_part(root, _sphere(0.13), Color(0.7, 0.4, 1.0, 0.8), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.9)
			_part(root, _cyl(0.035, 0.04, 0.1), Color(0.7, 0.4, 1.0, 0.8), Vector3(0.0, 0.15, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.9)
			_part(root, _cyl(0.04, 0.035, 0.05), Color("c8a070"), Vector3(0.0, 0.22, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
			_part(root, _sphere(0.06), Color(1.4, 0.9, 1.8), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
		"paratrooper":
			_soldier(root)
			var chute := Node3D.new()
			chute.name = "Chute"
			root.add_child(chute)
			_part(chute, _sphere(0.26), Color("f2f2f2"), Vector3(0.0, 0.5, 0.0), Vector3.ZERO, Vector3(1.0, 0.5, 1.0), 1.05, 0.3)
			for i in 4:
				var a := TAU * i / 4.0 + PI * 0.25
				_part(chute, _sphere(0.1), Color("e8344e"), Vector3(cos(a) * 0.17, 0.53, sin(a) * 0.17), Vector3.ZERO, Vector3(1.0, 0.45, 1.0), 0.0, 0.3)
				_part(chute, _cyl(0.004, 0.004, 0.32), Color("c9d2de"), Vector3(cos(a) * 0.11, 0.32, sin(a) * 0.11), Vector3(sin(a) * 0.4, 0.0, -cos(a) * 0.4), Vector3.ONE, 0.0, 0.2)
		"chocolate_box":
			_heart_box(root, Color("e8344e"))
		"sandcastle":
			_part(root, _cyl(0.15, 0.12, 0.2), Color("ffcf3f"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.6)
			_part(root, _torus(0.14, 0.16), Color("e8344e"), Vector3(0.0, 0.1, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
			_part(root, _torus(0.12, 0.13), Color("e8344e"), Vector3(0.0, 0.12, 0.0), Vector3(PI * 0.5, 0.0, 0.0), Vector3(1.0, 1.0, 1.4), 1.15, 0.6)
		"snowman":
			_part(root, _sphere(0.17), Color("f7fbff"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.3)
			_part(root, _sphere(0.07), Color("f7fbff"), Vector3(0.1, 0.1, 0.05), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
		"haunted_pumpkin":
			_pumpkin(root)
		"firecracker_string":
			for i in 6:
				var p := Vector3((i - 2.5) * 0.07, sin(i * 1.3) * 0.03, 0.0)
				_part(root, _cyl(0.026, 0.026, 0.12), Color("e8282e"), p, Vector3(0.0, 0.0, 0.25 * sin(i * 2.0)), Vector3.ONE, 1.12, 0.6)
				_part(root, _cyl(0.028, 0.028, 0.02), Color("ffcf3f"), p + Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
			_part(root, _capsule(0.006, 0.44), Color("ffcf3f"), Vector3(0.0, 0.07, 0.0), Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, 0.0, 0.3)
		"taiko_drum":
			_taiko(root)
		"football_volley":
			_football(root)
		"matryoshka_pop":
			_doll(root, 1.0, Color("d8342c"), Color("2fa86a"))
		"takraw_kick":
			_takraw(root)
		"gamelan_gong":
			_gong_frame(root)
		"gelato_drop":
			_gelato_cone(root)
		"baguette_bonk":
			_baguette(root)
		"fan_snap":
			_part(root, _box(Vector3(0.07, 0.42, 0.05)), Color("c8102e"), Vector3(0.0, 0.08, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.5)
			_part(root, _box(Vector3(0.075, 0.09, 0.056)), Color("1d1a22"), Vector3(0.0, -0.16, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.4)
			_part(root, _sphere(0.032), Color("e8c060"), Vector3(0.0, -0.22, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.6)
		"bowled_out":
			_part(root, _sphere(0.12), Color("b81c2a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.8)
			_part(root, _torus(0.115, 0.13), Color("fbf8f0"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.3), Vector3.ONE, 0.0, 0.4)
		"pretzel_bounce":
			_pretzel(root)
		"clog_clomp":
			# A wooden clog: a deep yellow shoe with a raised, pointed toe and a dark opening at the heel.
			_part(root, _box(Vector3(0.4, 0.17, 0.22)), Color("f2c03a"), Vector3(-0.04, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, 1.05, 0.5)
			_part(root, _sphere(0.11), Color("f2c03a"), Vector3(0.17, 0.0, 0.0), Vector3.ZERO, Vector3(1.0, 0.78, 1.0), 1.06, 0.5)
			_part(root, _cyl(0.0, 0.07, 0.14), Color("f2c03a"), Vector3(0.3, 0.03, 0.0), Vector3(0.0, 0.0, -1.35), Vector3.ONE, 1.08, 0.5)
			_part(root, _sphere(0.11), Color("f2c03a"), Vector3(-0.24, 0.0, 0.0), Vector3.ZERO, Vector3(0.6, 0.78, 1.0), 1.06, 0.5)
			_part(root, _sphere(0.08), Color("4a2a18"), Vector3(-0.13, 0.085, 0.0), Vector3.ZERO, Vector3(1.5, 0.22, 1.0), 0.0, 0.2)
			_part(root, _box(Vector3(0.42, 0.035, 0.23)), Color("c8942a"), Vector3(-0.03, -0.075, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
			for k in 5:
				var ang := TAU * k / 5.0
				_part(root, _sphere(0.022), Color("e8243a"), Vector3(0.12 + cos(ang) * 0.03, 0.07 + sin(ang) * 0.03, 0.105), Vector3.ZERO, Vector3(1.0, 1.0, 0.4), 0.0, 0.3)
			_part(root, _sphere(0.016), Color("2a5ab0"), Vector3(0.12, 0.07, 0.11), Vector3.ZERO, Vector3(1.0, 1.0, 0.4), 0.0, 0.3)
		"hurley_whack":
			_part(root, _sphere(0.11), Color("f2ece0"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.5)
			_part(root, _torus(0.105, 0.125), Color("c8402a"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3(1.0, 1.0, 0.6), 0.0, 0.4)
			_part(root, _torus(0.105, 0.125), Color("c8402a"), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), Vector3(1.0, 1.0, 0.6), 0.0, 0.4)
		"simit_toss":
			# A simit: a bread ring, deep golden brown and crusted all over with sesame.
			_part(root, _torus(0.13, 0.27), Color("c07a34"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.3, 1.0), 1.06, 0.6)
			for face: float in [1.0, -1.0]:
				for k in 22:
					var ang := TAU * k / 22.0 + face * 0.1
					var d: float = [-0.034, 0.0, 0.034][k % 3]
					var y := face * (0.091 * sqrt(1.0 - (d / 0.07) * (d / 0.07)) + 0.002)
					_part(root, _box(Vector3(0.028, 0.008, 0.014)), Color("f6e6b8"), Vector3(cos(ang) * (0.2 + d), y, sin(ang) * (0.2 + d)), Vector3(0.0, -ang + k * 0.9, 0.0), Vector3.ONE, 0.0, 0.2)
		"yarn_bomb":
			# A ball of magenta yarn wound round and round, its loose end trailing.
			_part(root, _sphere(0.2), Color("c8306a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.3)
			for k in 7:
				_part(root, _torus(0.19, 0.205), Color("e8508a"), Vector3.ZERO, Vector3(k * 0.45, k * 0.9, 0.3 + k * 0.2), Vector3.ONE, 0.0, 0.3)
			_part(root, _capsule(0.018, 0.2), Color("c8306a"), Vector3(0.12, -0.16, 0.0), Vector3(0.0, 0.0, 1.1), Vector3.ONE, 1.15, 0.3)
		"empanada_toss":
			_empanada(root)
		"fastball":
			# A baseball: white leather with two loops of red stitching.
			_part(root, _sphere(0.12), Color("fbf8f0"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.5)
			_part(root, _torus(0.112, 0.124), Color("d02a3a"), Vector3(0.0, 0.0, 0.0), Vector3(PI * 0.5, 0.0, 0.5), Vector3(1.0, 1.0, 0.55), 0.0, 0.4)
			_part(root, _torus(0.112, 0.124), Color("d02a3a"), Vector3(0.0, 0.0, 0.0), Vector3(0.4, 0.0, PI * 0.5), Vector3(1.0, 1.0, 0.55), 0.0, 0.4)
		"slapshot":
			# A hockey puck: a squat black disc with a ribbed edge.
			_part(root, _cyl(0.17, 0.17, 0.1), Color("1d1a22"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.6)
			_part(root, _cyl(0.172, 0.172, 0.03), Color("3a3640"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
		"coconut_crack":
			# A coconut: a hairy brown ball with three dark eyes.
			_part(root, _sphere(0.18), Color("6a4a2a"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.1, 1.0), 1.07, 0.3)
			for k in 14:
				var ang := TAU * k / 14.0
				_part(root, _box(Vector3(0.03, 0.12, 0.012)), Color("4a3018"), Vector3(cos(ang) * 0.17, sin(k * 1.7) * 0.08, sin(ang) * 0.17), Vector3(0.0, -ang, 0.3 * sin(k)), Vector3.ONE, 0.0, 0.2)
			for k in 3:
				_part(root, _sphere(0.025), Color("2a1a10"), Vector3(cos(k * 2.1) * 0.05, 0.19, sin(k * 2.1) * 0.05), Vector3.ZERO, Vector3.ONE, 0.0, 0.2)
		"sausage_sizzle":
			# A sausage on a slice of white bread with fried onions and a zigzag of red sauce.
			_part(root, _box(Vector3(0.36, 0.05, 0.34)), Color("c8904a"), Vector3(0.0, -0.01, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.3)
			_part(root, _box(Vector3(0.32, 0.052, 0.3)), Color("fbf4e0"), Vector3(0.0, -0.008, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.2)
			_part(root, _capsule(0.055, 0.44), Color("8a3a20"), Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.6, PI * 0.5), Vector3.ONE, 1.08, 0.6)
			for k in 5:
				_part(root, _torus(0.02, 0.034), Color("e8b860"), Vector3(-0.12 + k * 0.06, 0.03, 0.09 - (k % 2) * 0.18), Vector3(0.3, k, 0.2), Vector3.ONE, 0.0, 0.3)
			for k in 6:
				_part(root, _box(Vector3(0.09, 0.014, 0.022)), Color("d8202a"), Vector3(-0.15 + k * 0.06, 0.1, 0.03 * (1.0 if k % 2 == 0 else -1.0)), Vector3(0.0, 0.6 + (0.5 if k % 2 == 0 else -0.5), 0.0), Vector3.ONE, 0.0, 0.4)
		"gumboot_toss":
			# A black rubber gumboot: a tall shaft over a chunky foot with a ridged sole and a muddy toe.
			_part(root, _cyl(0.1, 0.11, 0.4), Color("1d1a22"), Vector3(-0.06, 0.12, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.9), 1.06, 0.7)
			_part(root, _capsule(0.1, 0.36), Color("1d1a22"), Vector3(0.04, -0.1, 0.0), Vector3(0.0, 0.0, PI * 0.5), Vector3(1.0, 1.0, 0.9), 1.06, 0.7)
			_part(root, _box(Vector3(0.38, 0.04, 0.18)), Color("4a4448"), Vector3(0.04, -0.2, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.3)
			_part(root, _torus(0.095, 0.115), Color("3a3640"), Vector3(-0.06, 0.32, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.9), 0.0, 0.6)
			_part(root, _sphere(0.08), Color("6a5040"), Vector3(0.19, -0.13, 0.0), Vector3.ZERO, Vector3(0.8, 0.6, 1.1), 0.0, 0.2)
		"falcon_swoop":
			# A falcon with its wings spread, a cream chest and a hooked beak.
			_part(root, _sphere(0.11), Color("8a6a4a"), Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 0.8, 1.6), 1.07, 0.4)
			_part(root, _sphere(0.08), Color("f2e6d0"), Vector3(0.0, -0.03, 0.04), Vector3.ZERO, Vector3(0.9, 0.7, 1.4), 0.0, 0.3)
			_part(root, _sphere(0.08), Color("8a6a4a"), Vector3(0.0, 0.05, 0.2), Vector3.ZERO, Vector3.ONE, 1.08, 0.4)
			_part(root, _cyl(0.0, 0.03, 0.06), Color("2a2428"), Vector3(0.0, 0.03, 0.29), Vector3(PI / 2.0 + 0.4, 0.0, 0.0), Vector3.ONE, 1.1, 0.4)
			for side in [-1.0, 1.0]:
				var wing := Node3D.new()
				wing.name = "Wing%d" % (0 if side < 0.0 else 1)
				wing.position = Vector3(side * 0.08, 0.03, 0.0)
				root.add_child(wing)
				_part(wing, _box(Vector3(0.36, 0.03, 0.18)), Color("6a4a30"), Vector3(side * 0.2, 0.0, 0.0), Vector3(0.0, 0.0, side * 0.1), Vector3.ONE, 1.08, 0.4)
				_part(wing, _sphere(0.02), Color("1d1736"), Vector3(side * 0.06, 0.03, 0.27), Vector3.ZERO, Vector3.ONE, 0.0, 0.5)
			_part(root, _box(Vector3(0.12, 0.03, 0.18)), Color("6a4a30"), Vector3(0.0, 0.0, -0.22), Vector3.ZERO, Vector3.ONE, 1.08, 0.4)
		"color_shift":
			# A chameleon curled up: a deep green body with a crested head and a coiled tail.
			var skin := _part(root, _sphere(0.16), Color("3aa860"), Vector3.ZERO, Vector3.ZERO, Vector3(1.4, 1.0, 0.75), 1.06, 0.5)
			skin.name = "Skin"
			var head := _part(root, _sphere(0.11), Color("3aa860"), Vector3(0.0, 0.04, 0.24), Vector3.ZERO, Vector3(0.8, 1.0, 1.3), 1.07, 0.5)
			head.name = "Head"
			_part(root, _cyl(0.0, 0.08, 0.14), Color("2a9850"), Vector3(0.0, 0.16, 0.2), Vector3(-0.4, 0.0, 0.0), Vector3(0.5, 1.0, 1.0), 1.1, 0.4)
			for side in [-1.0, 1.0]:
				_part(root, _sphere(0.05), Color("3aa860"), Vector3(side * 0.08, 0.09, 0.28), Vector3.ZERO, Vector3.ONE, 1.1, 0.5)
				_part(root, _sphere(0.022), Color("1d1736"), Vector3(side * 0.12, 0.1, 0.3), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
			_part(root, _torus(0.06, 0.11), Color("2a9850"), Vector3(0.0, -0.02, -0.24), Vector3(0.0, 0.0, PI / 2.0), Vector3.ONE, 1.08, 0.4)
			for k in 3:
				_part(root, _box(Vector3(0.05, 0.24, 0.24)), Color("f08a2a") if k == 1 else Color("2ab8b0"), Vector3(0.0, 0.0, -0.1 + k * 0.1), Vector3.ZERO, Vector3(1.0, 0.85, 0.5), 0.0, 0.4)
		"injera_flop":
			# A big round spongy injera, folded a little, its top dotted with tiny holes.
			_part(root, _cyl(0.32, 0.32, 0.03), Color("d8b888"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.05, 0.2)
			for k in 18:
				var ang := k * 2.4
				var r := 0.04 + fposmod(k * 0.37, 1.0) * 0.26
				_part(root, _cyl(0.014, 0.014, 0.034), Color("b8945e"), Vector3(cos(ang) * r, 0.0, sin(ang) * r), Vector3.ZERO, Vector3.ONE, 0.0, 0.1)
			_part(root, _sphere(0.08), Color("a8301e"), Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3(1.0, 0.45, 1.0), 1.1, 0.5)
		"cocoa_crack":
			# A big ridged cocoa pod.
			_part(root, _sphere(0.15), Color("f2b420"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.9), 1.06, 0.5)
			for k in 6:
				var ang := TAU * k / 6.0
				_part(root, _capsule(0.018, 0.5), Color("d88a1a"), Vector3(cos(ang) * 0.135, sin(ang) * 0.135, 0.0), Vector3(PI / 2.0, 0.0, 0.0), Vector3.ONE, 0.0, 0.4)
			_part(root, _cyl(0.025, 0.035, 0.08), Color("5a7a3a"), Vector3(0.0, 0.0, -0.3), Vector3(PI / 2.0, 0.0, 0.0), Vector3.ONE, 1.1, 0.3)
		"stadium_horn":
			# A long plastic horn: a slim mouthpiece tube flaring out into a wide bell.
			_part(root, _cyl(0.035, 0.05, 0.5), Color("f6d020"), Vector3(0.0, 0.0, -0.1), Vector3(PI / 2.0, 0.0, 0.0), Vector3.ONE, 1.1, 0.5)
			_part(root, _cyl(0.05, 0.17, 0.26), Color("f6d020"), Vector3(0.0, 0.0, 0.27), Vector3(PI / 2.0, 0.0, 0.0), Vector3.ONE, 1.07, 0.5)
			_part(root, _torus(0.15, 0.18), Color("2aa860"), Vector3(0.0, 0.0, 0.4), Vector3(PI / 2.0, 0.0, 0.0), Vector3.ONE, 1.08, 0.5)
			_part(root, _cyl(0.04, 0.04, 0.05), Color("2aa860"), Vector3(0.0, 0.0, -0.36), Vector3(PI / 2.0, 0.0, 0.0), Vector3.ONE, 1.1, 0.5)
		"jollof_splat":
			# A black iron pot heaped with orange-red rice, two little handles.
			_part(root, _cyl(0.22, 0.17, 0.18), Color("2a2628"), Vector3(0.0, -0.05, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.5)
			_part(root, _sphere(0.21), Color("e0602a"), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, Vector3(1.0, 0.5, 1.0), 1.05, 0.3)
			for side in [-1.0, 1.0]:
				_part(root, _torus(0.03, 0.05), Color("2a2628"), Vector3(side * 0.23, 0.0, 0.0), Vector3(PI / 2.0, 0.0, 0.0), Vector3.ONE, 1.1, 0.4)
			for k in 5:
				var ang := TAU * k / 5.0
				_part(root, _cyl(0.025, 0.025, 0.012), Color("e89a2a"), Vector3(cos(ang) * 0.1, 0.13, sin(ang) * 0.1), Vector3(0.3, 0.0, 0.2), Vector3.ONE, 1.15, 0.4)
		"ostrich_egg":
			# A big cream egg, finely pitted.
			_part(root, _sphere(0.2), Color("f6ecd8"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.25, 1.0), 1.06, 0.5)
			for k in 10:
				var ang := TAU * k / 10.0
				_part(root, _sphere(0.012), Color("e0d0b0"), Vector3(cos(ang) * 0.19, -0.06 + (k % 3) * 0.08, sin(ang) * 0.19), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
		"tagine_pop":
			# A tagine: a glazed green dish under a tall terracotta cone of a lid with a knob.
			_part(root, _cyl(0.24, 0.17, 0.08), Color("1f7a6a"), Vector3(0.0, -0.1, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.6)
			var lid := Node3D.new()
			lid.name = "Lid"
			root.add_child(lid)
			_part(lid, _cyl(0.0, 0.21, 0.34), Color("c8643a"), Vector3(0.0, 0.11, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.5)
			_part(lid, _torus(0.15, 0.175), Color("f6ecd8"), Vector3(0.0, 0.02, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
			_part(lid, _torus(0.07, 0.09), Color("1f7a6a"), Vector3(0.0, 0.16, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
			_part(lid, _sphere(0.045), Color("1f7a6a"), Vector3(0.0, 0.3, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.6)
		"pineapple_plop":
			# A pineapple: a golden diamond-patterned body under a crown of spiky leaves.
			_part(root, _sphere(0.16), Color("e8a830"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.35, 1.0), 1.06, 0.4)
			for k in 18:
				var ang := TAU * k / 6.0 + (k / 6) * 0.5
				_part(root, _sphere(0.022), Color("a8701e"), Vector3(cos(ang) * 0.15, -0.1 + (k / 6) * 0.1, sin(ang) * 0.15), Vector3.ZERO, Vector3.ONE, 0.0, 0.2)
			for k in 7:
				var ang := TAU * k / 7.0
				_part(root, _cyl(0.0, 0.035, 0.22), Color("3a8a3a"), Vector3(cos(ang) * 0.03, 0.3, sin(ang) * 0.03), Vector3(sin(ang) * 0.4, 0.0, -cos(ang) * 0.4), Vector3(1.0, 1.0, 0.4), 1.12, 0.3)
		"dragon_dance":
			_dragon_head(root)
		"hat_frisbee":
			_part(root, _cyl(0.0, 0.3, 0.17), Color("e0b45a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.09, 0.3)
			_part(root, _torus(0.28, 0.31), Color("8a5a2a"), Vector3(0.0, -0.085, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
			_part(root, _torus(0.16, 0.18), Color("e83a6a"), Vector3(0.0, -0.035, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
			_part(root, _torus(0.08, 0.095), Color("a8783a"), Vector3(0.0, 0.03, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
		"elephant_splash":
			var toy := ToppersLibrary.create("topper_elephant")
			toy.position = Vector3(0.0, -0.18, 0.0)
			toy.scale = Vector3.ONE * 0.9
			root.add_child(toy)
		"ddakji_flip":
			_part(root, _box(Vector3(0.34, 0.05, 0.34)), Color("2a5ab8"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.3)
			_part(root, _box(Vector3(0.24, 0.055, 0.04)), Color("1d3a8a"), Vector3(0.0, 0.002, 0.0), Vector3(0.0, PI / 4.0, 0.0), Vector3.ONE, 0.0, 0.3)
			_part(root, _box(Vector3(0.24, 0.055, 0.04)), Color("1d3a8a"), Vector3(0.0, 0.002, 0.0), Vector3(0.0, -PI / 4.0, 0.0), Vector3.ONE, 0.0, 0.3)
			_part(root, _box(Vector3(0.34, 0.05, 0.34)), Color("e8342c"), Vector3(0.0, -0.05, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.3)
		"hot_chili":
			_part(root, _capsule(0.07, 0.36), Color("e8242e"), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5 - 0.3), Vector3.ONE, 1.08, 0.8)
			_part(root, _cyl(0.05, 0.075, 0.05), Color("3f8a3a"), Vector3(-0.17, 0.06, 0.0), Vector3(0.0, 0.0, PI * 0.5 - 0.3), Vector3.ONE, 1.12, 0.4)
			_part(root, _cyl(0.015, 0.02, 0.08), Color("3f8a3a"), Vector3(-0.23, 0.08, 0.0), Vector3(0.0, 0.0, 0.6), Vector3.ONE, 1.15, 0.4)
			_part(root, _sphere(0.03), Color(1.0, 1.0, 1.0, 0.85), Vector3(0.03, 0.06, 0.04), Vector3.ZERO, Vector3(1.6, 0.6, 0.8), 0.0, 0.3)
		"holi_colours":
			_part(root, _sphere(0.17), Color("ff3d8a"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.0), 1.07, 0.3)
			_part(root, _cyl(0.06, 0.09, 0.08), Color("ff3d8a"), Vector3(0.0, 0.17, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
			_part(root, _torus(0.05, 0.075), Color("ffd23f"), Vector3(0.0, 0.13, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.5)
			_part(root, _sphere(0.06), Color("ffd23f"), Vector3(0.0, 0.22, 0.0), Vector3.ZERO, Vector3(1.0, 0.6, 1.0), 0.0, 0.3)


# --- Models shared by projectiles and splats ------------------------------------------------------

## A rubber slipper lying flat: blue sole, white footbed, red V strap (toe toward -Z).
func _slipper(root: Node3D) -> void:
	_part(root, _sphere(0.1), Color("2f6bd8"), Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.22, 2.2), 1.06, 0.5)
	_part(root, _sphere(0.1), Color("ffffff"), Vector3(0.0, 0.012, 0.0), Vector3.ZERO, Vector3(0.78, 0.14, 2.0), 0.0, 0.3)
	_part(root, _sphere(0.02), Color("e8344e"), Vector3(0.0, 0.035, -0.11), Vector3.ZERO, Vector3.ONE, 1.15, 0.5)
	for side: float in [-1.0, 1.0]:
		_part(root, _capsule(0.014, 0.17), Color("e8344e"), Vector3(0.034 * side, 0.04, -0.04), Vector3(PI * 0.5, 0.42 * side, 0.0), Vector3.ONE, 1.15, 0.5)


func _meteor_rock(root: Node3D, size: float) -> void:
	_part(root, _sphere(0.13 * size), Color("5a4a4a"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.85, 1.1), 1.07, 0.2)
	_part(root, _sphere(0.07 * size), Color("4a3a3a"), Vector3(0.08, 0.06, 0.04) * size, Vector3.ZERO, Vector3.ONE, 1.1, 0.2)
	_part(root, _sphere(0.025 * size), Color(1.8, 0.8, 0.2), Vector3(-0.09, 0.05, 0.08) * size, Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
	_part(root, _sphere(0.02 * size), Color(1.8, 1.0, 0.3), Vector3(0.05, -0.08, 0.09) * size, Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)


## Flames streaming behind something flying (left in world space).
func _fire_trail(size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = 0.4
	p.mesh = _circle_mesh(size * 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 5
	p.material_override = m
	p.local_coords = false
	p.spread = 180.0
	p.initial_velocity_max = 0.2
	p.gravity = Vector3(0.0, 0.6, 0.0)
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	p.color_ramp = FxTextures.gradient([Color("fff36b"), Color("ff8a1f"), Color("c8341c")])
	p.emitting = true
	return p


func _crab(root: Node3D) -> void:
	var red := Color("e8443a")
	_part(root, _sphere(0.13), red, Vector3.ZERO, Vector3.ZERO, Vector3(1.3, 0.55, 1.0), 1.07, 0.6)
	for x in [-0.045, 0.045]:
		_part(root, _cyl(0.01, 0.01, 0.07), red, Vector3(x, 0.08, 0.08), Vector3.ZERO, Vector3.ONE, 1.2, 0.4)
		_part(root, _sphere(0.025), Color.WHITE, Vector3(x, 0.12, 0.08), Vector3.ZERO, Vector3.ONE, 1.15, 0.6)
		_part(root, _sphere(0.012), INK, Vector3(x, 0.125, 0.1), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		var claw := Node3D.new()
		claw.name = "Claw%d" % int(side)
		claw.position = Vector3(0.17 * side, 0.03, 0.1)
		root.add_child(claw)
		_part(claw, _capsule(0.022, 0.1), red, Vector3(-0.02 * side, 0.0, -0.03), Vector3(PI * 0.5, -0.6 * side, 0.0), Vector3.ONE, 1.12, 0.6)
		_part(claw, _sphere(0.05), red, Vector3(0.0, 0.0, 0.05), Vector3.ZERO, Vector3(1.0, 0.8, 1.2), 1.1, 0.6)
		_part(claw, _cyl(0.0, 0.025, 0.06), Color("ff8a6a"), Vector3(0.015 * side, 0.0, 0.1), Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.12, 0.6)
		for k in 3:
			_part(root, _capsule(0.012, 0.12), red, Vector3(0.15 * side, -0.02, -0.05 + k * 0.05), Vector3(0.0, 0.0, 0.9 * side), Vector3.ONE, 1.15, 0.4)


func _alarm_clock(root: Node3D) -> void:
	_part(root, _cyl(0.13, 0.13, 0.08), Color("e8344e"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.06, 0.8)
	_part(root, _cyl(0.105, 0.105, 0.01), Color("fbfbf5"), Vector3(0.0, 0.0, 0.042), Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 0.0, 0.3)
	_part(root, _box(Vector3(0.012, 0.07, 0.01)), INK, Vector3(0.0, 0.03, 0.05), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	_part(root, _box(Vector3(0.05, 0.012, 0.01)), INK, Vector3(0.02, 0.0, 0.05), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		_part(root, _sphere(0.06), Color("ffcf3f"), Vector3(0.08 * side, 0.13, 0.0), Vector3(0.0, 0.0, -0.4 * side), Vector3(1.0, 0.7, 1.0), 1.1, 0.9)
		_part(root, _cyl(0.008, 0.008, 0.08), Color("8a8f9e"), Vector3(0.09 * side, -0.13, 0.0), Vector3(0.0, 0.0, 0.4 * side), Vector3.ONE, 1.2, 0.5)
	_part(root, _cyl(0.008, 0.008, 0.05), Color("8a8f9e"), Vector3(0.0, 0.15, 0.0), Vector3.ZERO, Vector3.ONE, 1.2, 0.5)
	_part(root, _sphere(0.02), Color("8a8f9e"), Vector3(0.0, 0.18, 0.0), Vector3.ZERO, Vector3.ONE, 1.15, 0.5)


func _robot(root: Node3D) -> void:
	var tin := Color("c9d2de")
	_part(root, _box(Vector3(0.2, 0.2, 0.14)), tin, Vector3(0.0, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.9)
	_part(root, _box(Vector3(0.16, 0.12, 0.13)), tin, Vector3(0.0, 0.17, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.9)
	for x in [-0.04, 0.04]:
		_part(root, _sphere(0.022), Color(1.8, 1.5, 0.4), Vector3(x, 0.18, 0.066), Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
	_part(root, _box(Vector3(0.08, 0.015, 0.01)), INK, Vector3(0.0, 0.135, 0.066), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	_part(root, _cyl(0.008, 0.008, 0.08), Color("8a8f9e"), Vector3(0.0, 0.27, 0.0), Vector3.ZERO, Vector3.ONE, 1.2, 0.5)
	_part(root, _sphere(0.025), Color("e8344e"), Vector3(0.0, 0.32, 0.0), Vector3.ZERO, Vector3.ONE, 1.15, 0.6)
	_part(root, _box(Vector3(0.12, 0.08, 0.01)), Color("3d8bff"), Vector3(0.0, 0.02, 0.071), Vector3.ZERO, Vector3.ONE, 0.0, 0.5)
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "Arm%d" % int(side)
		arm.position = Vector3(0.12 * side, 0.06, 0.0)
		root.add_child(arm)
		_part(arm, _capsule(0.025, 0.16), tin, Vector3(0.0, -0.06, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.9)
		_part(root, _box(Vector3(0.06, 0.08, 0.08)), Color("8a8f9e"), Vector3(0.05 * side, -0.14, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.7)
	var key := Node3D.new()
	key.name = "Key"
	key.position = Vector3(0.0, 0.03, -0.09)
	root.add_child(key)
	_part(key, _cyl(0.01, 0.01, 0.06), Color("e8b850"), Vector3(0.0, 0.0, -0.02), Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.2, 0.8)
	_part(key, _torus(0.02, 0.045), Color("e8b850"), Vector3(0.035, 0.0, -0.06), Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, 1.15, 0.8)
	_part(key, _torus(0.02, 0.045), Color("e8b850"), Vector3(-0.035, 0.0, -0.06), Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, 1.15, 0.8)


## A green toy soldier standing at attention (base on y -0.12).
func _soldier(root: Node3D) -> void:
	var olive := Color("6f8a3a")
	_part(root, _cyl(0.06, 0.07, 0.02), olive, Vector3(0.0, -0.12, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.4)
	_part(root, _capsule(0.05, 0.2), olive, Vector3(0.0, -0.02, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.4)
	_part(root, _sphere(0.045), Color("ffd6b0"), Vector3(0.0, 0.11, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
	_part(root, _sphere(0.05), olive, Vector3(0.0, 0.135, 0.0), Vector3.ZERO, Vector3(1.0, 0.6, 1.0), 1.1, 0.4)
	for x in [-0.016, 0.016]:
		_part(root, _sphere(0.008), INK, Vector3(x, 0.11, 0.04), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	var arm := Node3D.new()
	arm.name = "Arm"
	arm.position = Vector3(0.055, 0.04, 0.0)
	root.add_child(arm)
	_part(arm, _capsule(0.016, 0.1), olive, Vector3(0.0, -0.04, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.4)
	_part(root, _capsule(0.016, 0.1), olive, Vector3(-0.055, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.4)


func _heart_box(root: Node3D, color: Color) -> void:
	for x in [-0.08, 0.08]:
		_part(root, _cyl(0.1, 0.1, 0.08), color, Vector3(x, 0.0, 0.03), Vector3.ZERO, Vector3.ONE, 1.07, 0.6)
	_part(root, _box(Vector3(0.2, 0.08, 0.2)), color, Vector3(0.0, 0.0, -0.05), Vector3(0.0, PI * 0.25, 0.0), Vector3.ONE, 1.07, 0.6)
	_part(root, _box(Vector3(0.03, 0.085, 0.3)), Color("ffcf3f"), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.8)
	_part(root, _sphere(0.045), Color("ffcf3f"), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3(1.6, 0.7, 1.0), 1.12, 0.8)


func _pumpkin(root: Node3D) -> void:
	_part(root, _sphere(0.18), Color("ff7a12"), Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 0.85, 1.0), 1.06, 0.4)
	for i in 4:
		_part(root, _sphere(0.18), Color("e86a0a"), Vector3.ZERO, Vector3(0.0, i * PI * 0.25, 0.0), Vector3(0.32, 0.86, 1.02), 0.0, 0.4)
	_part(root, _cyl(0.02, 0.03, 0.07), Color("4a7a2a"), Vector3(0.0, 0.17, 0.0), Vector3(0.0, 0.0, 0.3), Vector3.ONE, 1.12, 0.3)
	var glow := Color(1.9, 1.3, 0.3)
	for x in [-0.07, 0.07]:
		_part(root, _cyl(0.0, 0.035, 0.03), glow, Vector3(x, 0.04, 0.165), Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 0.0, 0.0, true)
	_part(root, _box(Vector3(0.14, 0.03, 0.02)), glow, Vector3(0.0, -0.05, 0.168), Vector3.ZERO, Vector3.ONE, 0.0, 0.0, true)
	for x in [-0.045, 0.0, 0.045]:
		_part(root, _box(Vector3(0.022, 0.022, 0.02)), glow, Vector3(x, -0.03 + (0.0 if x == 0.0 else -0.01), 0.17), Vector3(0.0, 0.0, PI * 0.25), Vector3.ONE, 0.0, 0.0, true)


## A toadstool (stem at the origin, cap on top).
func _toadstool(parent: Node3D, pos: Vector3, size: float) -> Node3D:
	var m := Node3D.new()
	m.position = pos
	m.scale = Vector3.ONE * size
	parent.add_child(m)
	_part(m, _cyl(0.025, 0.032, 0.09), Color("fbf3e0"), Vector3(0.0, 0.045, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
	_part(m, _sphere(0.07), Color("e8344e"), Vector3(0.0, 0.09, 0.0), Vector3.ZERO, Vector3(1.0, 0.6, 1.0), 1.08, 0.6)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		_part(m, _sphere(0.013), Color.WHITE, Vector3(cos(a) * 0.045, 0.115, sin(a) * 0.045), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
	return m


## A flat ribbon on the board from `a` to `b` (board-local, y ignored): paint strokes, streamers.
func _strip(a: Vector3, b: Vector3, width: float, color: Color, priority := 3) -> MeshInstance3D:
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var strip := _mesh_node(_box(Vector3(1.0, 0.004, 1.0)), _flat(color, priority))
	strip.position = Vector3((a.x + b.x) * 0.5, DECAL_Y + 0.004 * priority, (a.z + b.z) * 0.5)
	strip.rotation.y = atan2(-d.z, d.x)
	strip.scale = Vector3(d.length() + width * 0.5, 1.0, width)
	add_child(strip)
	return strip


## Pops `node` from nothing to `size` after `delay`.
func _pop_up(node: Node3D, delay: float, size := Vector3.ONE) -> void:
	node.scale = Vector3.ONE * 0.01
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(node, "scale", size, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The direction from the landing spot toward the victim's camera end of the board.
func _victim_facing() -> float:
	return PI if target_local.z < 0.0 else 0.0


# --- Splats for the newer taunts -------------------------------------------------------------------

func _splat_tsinelas() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.04, 1.9)
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 10, _star_mesh(0.06), [Color("ffd23f"), Color.WHITE], Vector2(1.0, 2.2), {"spin": 360.0, "lifetime": 0.8})
	# ...and the other one, a beat later.
	var second := Node3D.new()
	_slipper(second)
	add_child(second)
	var spot := target_local + Vector3(_rng.randf_range(0.26, 0.36), 0.04, _rng.randf_range(-0.25, 0.25))
	second.rotation.y = _rng.randf() * TAU
	second.position = spot + Vector3(0.0, 1.6, 0.0)
	second.scale = Vector3.ONE * 1.9
	second.visible = false
	_keep.append(second)
	var t := create_tween()
	t.tween_interval(1.15)  # As the first PAK! fades.
	t.tween_callback(second.show)
	t.tween_property(second, "position", spot, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(second, "rotation:y", second.rotation.y + TAU * 1.5, 0.25)
	t.tween_callback(func() -> void:
		_word("PAK!", WORDS["tsinelas"][1], 0.0, spot)
		_particles(spot + Vector3(0.0, 0.05, 0.0), 8, _circle_mesh(0.04), [Color(0.9, 0.85, 0.75, 0.8)], Vector2(0.6, 1.4), {"spread": 80.0}))


func _splat_jeepney() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.0, 1.0)
	(_proj.get_child(0) as Node3D).position = Vector3.ZERO
	var exhaust := FxTextures.particles("puff", false, 14, 0.6, 0.6)
	exhaust.local_coords = false
	exhaust.position = Vector3(-1.08, 0.24, 0.2)
	exhaust.direction = Vector3(-1.0, 0.4, 0.0)
	exhaust.spread = 25.0
	exhaust.initial_velocity_max = 0.6
	exhaust.gravity = Vector3(0.0, 0.5, 0.0)
	exhaust.color_ramp = FxTextures.gradient([Color("eeeae2", 0.85), Color("bdb5ac", 0.5)])
	exhaust.emitting = true
	(_proj.get_child(0) as Node3D).add_child(exhaust)
	# Round and round their side, honking, then a sudden stop.
	var center := target_local + Vector3(-0.55, 0.0, 0.0)
	var jeep := _proj
	var drive := func(a: float) -> void:
		var pos := center + Vector3(cos(a), 0.0, sin(a)) * 0.55
		jeep.position = pos + Vector3(0.0, absf(sin(a * 9.0)) * 0.025, 0.0)
		jeep.basis = Basis.looking_at(Vector3(-sin(a), 0.0, cos(a)), Vector3.UP) * Basis(Vector3.UP, PI * 0.5)
	var t := create_tween()
	t.tween_interval(0.35)
	t.tween_method(drive, 0.0, TAU * 1.25, 2.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void: exhaust.emitting = false)
	_word("BEEP BEEP!", WORDS["jeepney_joyride"][1], 1.3, target_local + Vector3(-0.4, 0.2, 0.0))
	_word("PARA!", Color("ff4f5a"), 2.7, target_local + Vector3(-0.4, 0.2, 0.0))
	_decal(Color(0.3, 0.28, 0.3, 0.3), 0.66, 8, 0, 0.06, Vector3(-0.55, 0.0, 0.0), false, false)


func _splat_halo_halo() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5), 0.16, 1.6)
	_decal(Color(0.96, 0.98, 1.0, 0.95), 0.5, 9, 7, 0.22)
	_decal(Color("9a5ad8"), 0.18, 7, 3, 0.2, Vector3(0.12, 0.003, 0.05), true, true)
	_decal(Color("ffe680"), 0.12, 6, 0, 0.15, Vector3(-0.1, 0.004, -0.08), true, true)
	for c in [Color("e8344e"), Color("27c98f"), Color("ffcf3f"), Color("ff8ec0")]:
		_dots(c, 5, 0.4, Vector2(0.018, 0.032))
	_particles(target_local, 22, _circle_mesh(0.04), [Color.WHITE, Color("dff3ff"), Color("b07ae0"), Color("ffe680")], Vector2(1.6, 3.2))


func _splat_tabo() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, PI), 0.13, 1.7)
	_decal(Color(0.35, 0.75, 1.0, 0.6), 0.52, 9, 9, 0.22)
	_decal(Color(0.85, 0.95, 1.0, 0.6), 0.18, 5, 0, 0.1, Vector3(-0.1, 0.004, -0.08), false, false)
	for delay in [0.15, 0.6, 1.1]:
		_ripple(target_local + Vector3(_rng.randf_range(-0.2, 0.2), DECAL_Y + 0.008, _rng.randf_range(-0.2, 0.2)), Color(0.85, 0.95, 1.0, 0.9), delay)
	_particles(target_local, 26, _drop_mesh(), [Color("6fd0ff"), Color("bfe8ff"), Color("2f9ff0")], Vector2(2.0, 3.8), {"spread": 50.0})


func _splat_hailstorm() -> void:
	_hover_projectile(1.0, 1.4)
	_keep.append(_proj)
	var hail := CPUParticles3D.new()
	hail.amount = 30
	hail.lifetime = 0.45
	hail.mesh = _circle_mesh(0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 5
	hail.material_override = m
	hail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	hail.emission_box_extents = Vector3(0.3, 0.02, 0.3)
	hail.direction = Vector3.DOWN
	hail.spread = 6.0
	hail.initial_velocity_min = 1.0
	hail.initial_velocity_max = 1.4
	hail.gravity = Vector3(0.0, -6.0, 0.0)
	hail.color = Color("f4fbff")
	hail.position = target_local + Vector3(0.0, 0.85, 0.0)
	hail.emitting = true
	add_child(hail)
	var t := create_tween()
	t.tween_interval(1.7)
	t.tween_callback(func() -> void: hail.emitting = false)
	# Hailstones pile up and bounce on the tiles.
	for i in 16:
		var stone := _mesh_node(_sphere(0.028 + _rng.randf() * 0.012), _toon(Color("eef6ff"), 0.8))
		var a := _rng.randf() * TAU
		stone.position = target_local + Vector3(cos(a), 0.0, sin(a)) * sqrt(_rng.randf()) * 0.4 + Vector3(0.0, 0.03, 0.0)
		add_child(stone)
		_keep.append(stone)
		_pop_up(stone, 0.15 + i * 0.1)
		var hop := create_tween()
		hop.tween_interval(0.15 + i * 0.1)
		hop.tween_property(stone, "position:y", 0.1, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.tween_property(stone, "position:y", 0.03, 0.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_leave(2.2)


func _splat_volcano() -> void:
	_rest_projectile(Basis.IDENTITY, 0.17, 1.75)
	_decal(Color("ff7a1a"), 0.2, 7, 0, 0.15, Vector3.ZERO, true, true)
	var crust := _decal_node(_splat_mesh(_splat_shape(0.42, 9, 5, 0.2), 0.0), Color(0.25, 0.15, 0.1, 0.6), target_local + Vector3(0.0, DECAL_Y - 0.002, 0.0), 1, Vector3.ONE, 0.0)
	crust.scale = Vector3(0.2, 1.0, 0.2)
	create_tween().tween_property(crust, "scale", Vector3.ONE, 2.0)
	for k in 3:
		var t := create_tween()
		t.tween_interval(0.15 + k * 0.8)
		t.tween_callback(func() -> void:
			_particles(target_local + Vector3(0.0, 0.42, 0.0), 18, _circle_mesh(0.045), [Color("fff36b"), Color("ffb020"), Color("ff4a1a")], Vector2(1.8, 3.2),
				{"spread": 30.0, "lifetime": 0.9})
			_particles(target_local + Vector3(0.0, 0.5, 0.0), 6, _circle_mesh(0.12), [Color(0.5, 0.48, 0.5, 0.8), Color(0.35, 0.33, 0.36, 0.7)], Vector2(0.4, 0.8),
				{"gravity": Vector3(0.0, 0.5, 0.0), "lifetime": 1.6, "explosiveness": 0.4, "spread": 25.0})
			var shake := create_tween()
			for s in 4:
				shake.tween_property(_proj, "rotation:z", 0.08 * (1.0 if s % 2 == 0 else -1.0), 0.04)
			shake.tween_property(_proj, "rotation:z", 0.0, 0.04))
		if k > 0:
			_word("ERUPT!", WORDS["pocket_volcano"][1], 0.15 + k * 0.8, target_local + Vector3(0.0, 0.25, 0.0))


func _splat_meteors() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.02, 1.2)
	_crater(target_local, 0.42)
	for k in 2:
		var spot := target_local + Vector3(_rng.randf_range(0.3, 0.5) * (1.0 if k == 0 else -1.0), 0.0, _rng.randf_range(-0.3, 0.3))
		var rock := Node3D.new()
		_meteor_rock(rock, 0.6)
		rock.add_child(_fire_trail(0.12))
		add_child(rock)
		var from := spot + Vector3(_rng.randf_range(-1.5, 1.5), 3.0, 0.0)
		rock.position = from
		rock.visible = false
		_keep.append(rock)
		var t := create_tween()
		t.tween_interval(0.45 + k * 0.45)
		t.tween_callback(rock.show)
		t.tween_property(rock, "position", spot + Vector3(0.0, 0.03, 0.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(_crater.bind(spot, 0.26))
		t.tween_callback(func() -> void: (rock.get_child(rock.get_child_count() - 1) as CPUParticles3D).emitting = false)
	(_proj.get_child(_proj.get_child_count() - 1) as CPUParticles3D).emitting = false


## A smoking scorch crater with a burst of sparks.
func _crater(at: Vector3, radius: float) -> void:
	var saved := target_local
	target_local = at
	_decal(Color(0.15, 0.12, 0.12, 0.8), radius, 11, 5, 0.25, Vector3.ZERO, true, false)
	_decal(Color(0.45, 0.32, 0.25, 0.7), radius * 0.45, 7, 0, 0.15, Vector3(0.0, 0.003, 0.0), false, false)
	_particles(at + Vector3(0.0, 0.1, 0.0), 14, _circle_mesh(0.035), [Color("fff6c8"), Color("ffb020"), Color("ff6a1a")], Vector2(1.6, 3.0), {"spread": 70.0, "lifetime": 0.6})
	_particles(at + Vector3(0.0, 0.15, 0.0), 6, _circle_mesh(0.09), [Color(0.6, 0.56, 0.55, 0.8), Color(0.45, 0.42, 0.42, 0.6)], Vector2(0.3, 0.7),
		{"gravity": Vector3(0.0, 0.5, 0.0), "lifetime": 1.5, "explosiveness": 0.5, "spread": 50.0})
	target_local = saved


func _splat_moles() -> void:
	_drop_projectile()
	var holes: Array[Vector3] = []
	for k in 3:
		var a := TAU * k / 3.0 + _rng.randf() * 0.5
		holes.append(target_local + Vector3(cos(a), 0.0, sin(a)) * 0.36)
	for hole in holes:
		_decal_node(_splat_mesh(_splat_shape(0.19, 7, 0, 0.12), 0.0), Color(0.42, 0.28, 0.16, 0.95), hole + Vector3(0.0, DECAL_Y, 0.0), 1, Vector3(1.0, 1.0, 0.8), 0.0)
		_decal_node(_splat_mesh(_splat_shape(0.12, 6, 0, 0.08), 0.0), Color(0.08, 0.05, 0.04, 0.95), hole + Vector3(0.0, DECAL_Y + 0.003, 0.0), 2, Vector3(1.0, 1.0, 0.8), 0.0)
	# Moles pop up out of the holes in turn: nyah nyah, can't catch us.
	var order := [0, 1, 2, 1, 0, 2, 1]
	for i in order.size():
		var mole := Node3D.new()
		add_child(mole)
		_part(mole, _capsule(0.07, 0.24), Color("8a6440"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.08, 0.3)
		_part(mole, _sphere(0.05), Color("c8a070"), Vector3(0.0, 0.06, 0.055), Vector3.ZERO, Vector3(1.0, 0.8, 0.6), 0.0, 0.3)
		_part(mole, _sphere(0.022), Color("ff8ec0"), Vector3(0.0, 0.08, 0.075), Vector3.ZERO, Vector3.ONE, 1.15, 0.6)
		for x in [-0.03, 0.03]:
			_part(mole, _sphere(0.012), INK, Vector3(x, 0.11, 0.058), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
		_part(mole, _box(Vector3(0.03, 0.02, 0.01)), Color.WHITE, Vector3(0.0, 0.045, 0.072), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
		var hole: Vector3 = holes[order[i]]
		mole.rotation.y = _victim_facing()
		mole.scale = Vector3.ONE * 1.6
		mole.position = hole + Vector3(0.0, -0.45, 0.0)
		var t := create_tween()
		t.tween_interval(0.1 + i * 0.4)
		t.tween_property(mole, "position:y", 0.14, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(mole, "rotation:z", 0.25, 0.08)
		t.tween_property(mole, "rotation:z", -0.25, 0.08)
		t.tween_property(mole, "rotation:z", 0.0, 0.06)
		t.tween_property(mole, "position:y", -0.45, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(mole.queue_free)
		_particles(hole + Vector3(0.0, 0.05, 0.0), 5, _circle_mesh(0.03), [Color("8a6440"), Color("6b4a2b")], Vector2(0.6, 1.2), {"spread": 50.0, "lifetime": 0.5})


func _splat_crab() -> void:
	_rest_projectile(Basis(Vector3.UP, _victim_facing()), 0.08, 1.75)
	_decal(Color(0.35, 0.75, 1.0, 0.4), 0.32, 6, 4, 0.2, Vector3.ZERO, false, false)
	var side := Basis(Vector3.UP, _victim_facing()) * Vector3.RIGHT
	var crab := _proj
	var scuttle := create_tween()
	scuttle.tween_interval(0.35)
	for k in 4:
		scuttle.tween_property(crab, "position", target_local + side * (0.3 if k % 2 == 0 else -0.3) + Vector3(0.0, 0.08, 0.0), 0.45).set_trans(Tween.TRANS_SINE)
	var bob := create_tween().set_loops(16)
	bob.tween_property(crab, "rotation:z", 0.08, 0.06)
	bob.tween_property(crab, "rotation:z", -0.08, 0.06)
	for side_name in ["Claw-1", "Claw1"]:
		var claw := crab.get_node_or_null(side_name) as Node3D
		if claw:
			var snip := create_tween().set_loops(8)
			snip.tween_property(claw, "scale", Vector3(1.0, 1.4, 1.0), 0.1).set_delay(0.12)
			snip.tween_property(claw, "scale", Vector3.ONE, 0.08)
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 8, _circle_mesh(0.03), [Color("dff3ff"), Color("8fc6ff")], Vector2(0.3, 0.7),
		{"gravity": Vector3(0.0, 0.6, 0.0), "lifetime": 1.4, "explosiveness": 0.2})


func _splat_spaghetti() -> void:
	_drop_projectile()
	_decal(Color("c8341c"), 0.46, 9, 7, 0.24)
	var heap := Node3D.new()
	heap.position = target_local + Vector3(0.0, 0.03, 0.0)
	add_child(heap)
	_keep.append(heap)
	_part(heap, _sphere(0.2), Color("f2c94c"), Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 0.42, 1.0), 1.06, 0.3)
	_part(heap, _sphere(0.11), Color("d63a2a"), Vector3(0.02, 0.06, 0.0), Vector3.ZERO, Vector3(1.0, 0.45, 1.0), 0.0, 0.6)
	for p: Vector3 in [Vector3(0.06, 0.1, 0.03), Vector3(-0.06, 0.09, -0.05), Vector3(-0.02, 0.1, 0.08)]:
		_part(heap, _sphere(0.045), Color("7a3a1e"), p, Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
	_pop_up(heap, 0.0, Vector3.ONE * 1.4)
	var plate := Node3D.new()
	_part(plate, _cyl(0.24, 0.2, 0.03), Color("fbfbf5"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.6)
	_part(plate, _torus(0.18, 0.21), Color("3d8bff"), Vector3(0.0, 0.017, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
	var a0 := _rng.randf() * TAU
	plate.position = target_local + Vector3(cos(a0), 0.0, sin(a0)) * 0.5 + Vector3(0.0, 0.06, 0.0)
	plate.rotation = Vector3(0.0, _rng.randf() * TAU, 0.35)
	plate.scale = Vector3.ONE * 1.3
	add_child(plate)
	_keep.append(plate)
	_pop_up(plate, 0.1, Vector3.ONE * 1.3)
	# Noodles everywhere: loose yellow loops lying round the heap.
	for i in 10:
		var a := _rng.randf() * TAU
		var loop := Node3D.new()
		loop.position = target_local + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.28, 0.5) + Vector3(0.0, 0.03, 0.0)
		loop.rotation.y = _rng.randf() * TAU
		loop.scale = Vector3(_rng.randf_range(0.7, 1.3), 1.0, _rng.randf_range(0.3, 0.7))
		add_child(loop)
		_keep.append(loop)
		_part(loop, _torus(0.1, 0.118), Color("f2c94c"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.15, 0.4)
	_particles(target_local, 18, _circle_mesh(0.04), [Color("d63a2a"), Color("f2c94c")], Vector2(1.6, 3.2))


func _splat_alarm() -> void:
	_rest_projectile(Basis(Vector3.UP, _victim_facing()), 0.2, 1.8)
	var clock := _proj
	var ring := create_tween().set_loops(18)
	ring.tween_property(clock, "rotation:z", 0.16, 0.035).set_delay(0.2)
	ring.tween_property(clock, "rotation:z", -0.16, 0.035)
	var hop := create_tween().set_loops(5)
	hop.tween_property(clock, "position:y", 0.3, 0.1).set_delay(0.35)
	hop.tween_property(clock, "position:y", 0.2, 0.1)
	for delay in [0.3, 1.0, 1.7]:
		_ripple(target_local + Vector3(0.0, 0.2, 0.0), Color(1.0, 0.85, 0.3, 0.9), delay, 2.6)
	_word("RIIING!", WORDS["alarm_clock"][1], 1.2, target_local + Vector3(0.3, 0.2, 0.0))
	_word("RIIING!", WORDS["alarm_clock"][1], 2.1, target_local + Vector3(-0.3, 0.3, 0.0))


func _splat_kaiju() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.11, 1.9)
	var foot := _proj
	var aim := Basis(Vector3.UP, foot.rotation.y)
	var heel := aim * Vector3(0.0, 0.0, 0.1)
	_decal_node(_splat_mesh(_splat_shape(0.3, 6, 0, 0.1), 0.0), Color(0.22, 0.2, 0.16, 0.85), target_local + heel + Vector3(0.0, DECAL_Y, 0.0), 2, Vector3(1.1, 1.0, 1.25), foot.rotation.y)
	for x in [-0.19, 0.0, 0.19]:
		var toe := aim * Vector3(x, 0.0, -0.42 - (0.05 if x == 0.0 else 0.0))
		_decal_node(_splat_mesh(_splat_shape(0.09, 5, 0, 0.1), 0.0), Color(0.22, 0.2, 0.16, 0.85), target_local + toe + Vector3(0.0, DECAL_Y, 0.0), 2, Vector3(0.8, 1.0, 1.4), foot.rotation.y)
	_particles(target_local + Vector3(0.0, 0.05, 0.0), 22, _shard_mesh(), [Color("a8a8a8"), Color("7a7a7a"), Color("5a5a5a")], Vector2(1.4, 2.8), {"spin": 360.0, "spread": 80.0})
	_particles(target_local + Vector3(0.0, 0.08, 0.0), 12, _circle_mesh(0.1), [Color(0.82, 0.78, 0.72, 0.8), Color(0.66, 0.62, 0.58, 0.7)], Vector2(0.8, 1.6),
		{"gravity": Vector3(0.0, -0.5, 0.0), "lifetime": 1.2, "spread": 85.0})
	# The foot lifts back up into the sky.
	var t := create_tween()
	t.tween_interval(0.9)
	t.tween_property(foot, "position:y", 3.5, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(foot.hide)


func _splat_bottle() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5), 0.11, 1.8)
	_decal(Color(0.35, 0.75, 1.0, 0.45), 0.36, 7, 5, 0.2, Vector3.ZERO, false, true)
	var cork := _proj.get_node_or_null("Cork") as Node3D
	if cork:
		var pop := create_tween()
		pop.tween_interval(0.5)
		pop.tween_property(cork, "position", cork.position + Vector3(0.0, 0.6, 0.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		pop.parallel().tween_property(cork, "rotation:x", TAU * 2.0, 0.3)
		pop.tween_property(cork, "scale", Vector3.ONE * 0.01, 0.15)
	# A note unrolls on the board beside it.
	var paper := Node3D.new()
	paper.position = target_local + Vector3(0.3, DECAL_Y + 0.01, 0.16)
	paper.rotation.y = _rng.randf_range(-0.4, 0.4)
	add_child(paper)
	var sheet := _mesh_node(_box(Vector3(0.36, 0.01, 0.24)), _flat(Color("f2e6c8"), 3))
	sheet.position = Vector3(0.18, 0.0, 0.0)
	paper.add_child(sheet)
	for row in 3:
		var scribble := _mesh_node(_box(Vector3(0.22 - row * 0.05, 0.012, 0.018)), _flat(Color("5a4a3a"), 4))
		scribble.position = Vector3(0.16, 0.002, -0.06 + row * 0.06)
		paper.add_child(scribble)
	paper.scale = Vector3(0.01, 1.0, 1.4)
	var t := create_tween()
	t.tween_interval(0.7)
	t.tween_property(paper, "scale", Vector3.ONE * 1.4, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_word("HA HA!", Color("f2e6c8"), 1.1, paper.position + Vector3(0.18, 0.1, 0.0))
	_particles(target_local, 12, _circle_mesh(0.035), [Color("dff3ff"), Color("8fc6ff")], Vector2(1.0, 2.2))


func _splat_disco() -> void:
	_hover_projectile(1.15, 1.4)
	_keep.append(_proj)
	create_tween().tween_property(_proj, "rotation:y", TAU * 3.0, 2.8)
	# Coloured light spots dance round their side.
	var colors := [Color(1.0, 0.35, 0.7, 0.7), Color(0.3, 0.85, 1.0, 0.7), Color(1.0, 0.85, 0.3, 0.7), Color(0.6, 1.0, 0.4, 0.7), Color(0.75, 0.5, 1.0, 0.7)]
	var spots: Array[MeshInstance3D] = []
	for i in colors.size():
		var spot := _decal_node(_circle_flat(0.11), colors[i], target_local + Vector3(0.0, DECAL_Y + 0.004, 0.0), 3, Vector3.ONE, 0.0)
		spots.append(spot)
	var dance := func(t: float) -> void:
		for i in spots.size():
			var a := t * (2.2 + i * 0.3) + i * TAU / spots.size()
			var r := 0.3 + 0.15 * sin(t * 3.0 + i)
			spots[i].position = target_local + Vector3(cos(a) * r, DECAL_Y + 0.004, sin(a) * r)
	create_tween().tween_method(dance, 0.0, 3.2, 3.2)
	_particles(target_local + Vector3(0.0, 0.9, 0.0), 18, _star_mesh(0.05), [Color.WHITE, Color("ffe066"), Color("9cf6ff")], Vector2(0.4, 1.2),
		{"gravity": Vector3(0.0, -0.3, 0.0), "lifetime": 1.6, "explosiveness": 0.1, "spread": 180.0, "spin": 180.0})
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 8, _note_mesh(), [Color("ff8ec0"), Color("9cf6ff"), Color("ffe066")], Vector2(0.4, 0.9),
		{"gravity": Vector3(0.0, 0.4, 0.0), "lifetime": 2.0, "explosiveness": 0.2})
	_leave(2.9)


## A flat disc on the board for light spots (shared).
static func _circle_flat(r: float) -> ArrayMesh:
	var key := "circle_flat/%s" % r
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 20:
			var a0 := TAU * i / 20.0
			var a1 := TAU * (i + 1) / 20.0
			for p in [Vector2.ZERO, Vector2(cos(a0), sin(a0)) * r, Vector2(cos(a1), sin(a1)) * r]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x, 0.0, p.y))
		_meshes[key] = st.commit()
	return _meshes[key]


func _splat_spray_tag() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5), 0.1, 1.5)
	# A crown tag, sprayed stroke by stroke.
	var up := 1.0 if target_local.z < 0.0 else -1.0  # Upright for the victim's camera.
	var pts := [Vector2(-0.4, -0.16), Vector2(-0.46, 0.22), Vector2(-0.22, 0.03), Vector2(0.0, 0.3), Vector2(0.22, 0.03), Vector2(0.46, 0.22), Vector2(0.4, -0.16), Vector2(-0.4, -0.16)]
	var origin := target_local + Vector3(0.0, 0.0, 0.05 * up)
	for i in pts.size() - 1:
		var a := origin + Vector3(pts[i].x, 0.0, pts[i].y * up)
		var b := origin + Vector3(pts[i + 1].x, 0.0, pts[i + 1].y * up)
		var stroke := _strip(a, b, 0.07, Color("ff3bd6"), 3)
		var full := stroke.scale
		stroke.scale = Vector3(0.01, 1.0, full.z)
		var t := create_tween()
		t.tween_interval(0.1 + i * 0.09)
		t.tween_property(stroke, "scale", full, 0.08)
	for x in [-0.3, 0.02, 0.32]:
		var drip := _strip(origin + Vector3(x, 0.0, -0.16 * up), origin + Vector3(x, 0.0, -(0.16 + _rng.randf_range(0.08, 0.18)) * up), 0.04, Color("ff3bd6"), 3)
		var full := drip.scale
		drip.scale = Vector3(0.01, 1.0, full.z)
		create_tween().tween_property(drip, "scale", full, 0.4).set_delay(0.8)
	for c in [Color("4dffb0"), Color("ffd23f")]:
		_dots(c, 5, 0.42, Vector2(0.012, 0.022))
	_particles(target_local + Vector3(0.0, 0.15, 0.0), 14, _circle_mesh(0.06), [Color(1.0, 0.23, 0.84, 0.6), Color(0.3, 1.0, 0.7, 0.5)], Vector2(0.3, 0.8),
		{"gravity": Vector3(0.0, 0.3, 0.0), "lifetime": 1.4, "explosiveness": 0.3})


func _splat_robot() -> void:
	_rest_projectile(Basis(Vector3.UP, _victim_facing()), 0.26, 1.85)
	var robot := _proj
	var key := robot.get_node_or_null("Key") as Node3D
	if key:
		create_tween().tween_property(key, "rotation:z", TAU * 4.0, 2.8)
	for name in ["Arm-1", "Arm1"]:
		var arm := robot.get_node_or_null(name) as Node3D
		if arm:
			var swing := create_tween().set_loops(10)
			swing.tween_property(arm, "rotation:x", 0.6 if name == "Arm1" else -0.6, 0.14)
			swing.tween_property(arm, "rotation:x", -0.6 if name == "Arm1" else 0.6, 0.14)
	var center := target_local + Vector3(0.0, 0.26, 0.0)
	var walk := func(a: float) -> void:
		robot.position = center + Vector3(cos(a) - 1.0, 0.0, sin(a)) * 0.28 + Vector3(0.0, absf(sin(a * 7.0)) * 0.03, 0.0)
		robot.basis = Basis.looking_at(Vector3(-sin(a), 0.0, cos(a)), Vector3.UP).scaled(Vector3.ONE * 1.85)
	var t := create_tween()
	t.tween_interval(0.4)
	t.tween_method(walk, 0.0, TAU, 2.4)
	_word("BEEP BOOP!", Color("9cf6ff"), 1.4, target_local + Vector3(0.0, 0.3, 0.0))
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 8, _star_mesh(0.05), [Color("ffe066"), Color.WHITE], Vector2(0.8, 1.6), {"spin": 360.0, "lifetime": 0.6})


func _splat_tumbleweed() -> void:
	_rest_projectile(Basis.IDENTITY, 0.24, 1.7)
	var weed := _proj
	var away := Vector3(1.0 if target_local.x < 0.0 else -1.0, 0.0, 0.0)
	var roll := func(k: float) -> void:
		weed.position = target_local + away * k * 1.6 + Vector3(0.0, 0.24 + absf(sin(k * 9.0)) * 0.2, 0.0)
		weed.rotation = Vector3(0.0, 0.0, -away.x * k * 12.0)
	var t := create_tween()
	t.tween_interval(0.2)
	t.tween_method(roll, 0.0, 1.0, 2.6)
	_particles(target_local + Vector3(0.0, 0.08, 0.0), 10, _circle_mesh(0.07), [Color(0.91, 0.78, 0.56, 0.7), Color(0.78, 0.63, 0.4, 0.5)], Vector2(0.4, 0.9),
		{"gravity": Vector3(0.0, 0.2, 0.0), "lifetime": 1.4, "explosiveness": 0.3, "spread": 70.0})
	var dust := _particles_trail(weed)
	dust.emitting = true


## Dust kicked up behind something rolling along the board.
func _particles_trail(node: Node3D) -> CPUParticles3D:
	var p := FxTextures.particles("puff", false, 16, 0.7, 0.3)
	p.local_coords = false
	p.spread = 60.0
	p.initial_velocity_max = 0.3
	p.gravity = Vector3(0.0, 0.3, 0.0)
	p.color_ramp = FxTextures.gradient([Color("e8d0a0", 0.7), Color("c8a878", 0.4)])
	add_child(p)
	var follow := func(_v: float) -> void:
		if is_instance_valid(node):
			p.position = node.position + Vector3(0.0, -0.12, 0.0)
	create_tween().tween_method(follow, 0.0, 1.0, 3.0)
	return p


func _splat_cuckoo() -> void:
	_rest_projectile(Basis(Vector3.UP, _victim_facing()), 0.2, 1.7)
	var bomb := _proj
	var tick := create_tween().set_loops(6)
	tick.tween_property(bomb, "rotation:z", 0.06, 0.1)
	tick.tween_property(bomb, "rotation:z", -0.06, 0.1)
	# ...and out pops a cuckoo on a spring. No boom at all.
	var bird := Node3D.new()
	var spring := Node3D.new()
	bird.add_child(spring)
	for i in 4:
		_part(spring, _torus(0.02, 0.035), Color("c9d2de"), Vector3(0.0, i * 0.04, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.8)
	var head := Node3D.new()
	head.position = Vector3(0.0, 0.18, 0.0)
	bird.add_child(head)
	_part(head, _sphere(0.06), Color("ffd23f"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.1), 1.1, 0.6)
	_part(head, _cyl(0.0, 0.025, 0.06), Color("ff8a1f"), Vector3(0.0, 0.0, 0.08), Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.15, 0.6)
	_part(head, _sphere(0.012), INK, Vector3(0.03, 0.025, 0.045), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	_part(head, _sphere(0.012), INK, Vector3(-0.03, 0.025, 0.045), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	_part(head, _sphere(0.035), Color("3d8bff"), Vector3(0.0, 0.0, -0.06), Vector3.ZERO, Vector3(0.6, 0.6, 1.4), 1.12, 0.6)
	bird.position = target_local + Vector3(0.0, 0.42, 0.0)
	bird.rotation.y = _victim_facing()
	bird.scale = Vector3(1.0, 0.01, 1.0)
	bird.visible = false
	add_child(bird)
	_keep.append(bird)
	var t := create_tween()
	t.tween_interval(1.4)
	t.tween_callback(bird.show)
	for k in 2:
		t.tween_property(bird, "scale", Vector3(1.7, 1.85, 1.7), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(bird, "scale", Vector3(1.7, 1.2, 1.7), 0.12)
	t.tween_property(bird, "scale", Vector3(1.7, 1.65, 1.7), 0.1)
	_word("CUCKOO!", Color("ffd23f"), 1.45, target_local + Vector3(0.0, 0.45, 0.0))
	_particles(target_local + Vector3(0.0, 0.5, 0.0), 14, _confetti_mesh(), PARTY, Vector2(0.8, 1.6), {"gravity": Vector3(0.0, -1.5, 0.0), "lifetime": 1.4, "spin": 360.0})


func _splat_tp() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.14, 1.75)
	# Streamers of paper draped all over their side.
	for s in 4:
		var a := TAU * s / 4.0 + _rng.randf() * 0.6
		var from := target_local
		var steps := 4
		for i in steps:
			var wiggle := Vector3(-sin(a), 0.0, cos(a)) * 0.1 * (1.0 if i % 2 == 0 else -1.0)
			var to := target_local + Vector3(cos(a), 0.0, sin(a)) * (0.15 * (i + 1)) + wiggle
			var paper := _strip(from, to, 0.1, Color("fbfbf5"), 2 + (s % 2))
			var full := paper.scale
			paper.scale = Vector3(0.01, 1.0, full.z)
			create_tween().tween_property(paper, "scale", full, 0.08).set_delay(0.05 + s * 0.1 + i * 0.06)
			from = to
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 10, _confetti_mesh(), [Color("fbfbf5"), Color("eef0f4")], Vector2(0.6, 1.4),
		{"gravity": Vector3(0.0, -1.0, 0.0), "lifetime": 1.8, "spin": 360.0, "damping": 0.8})


func _splat_stamp() -> void:
	_rest_projectile(Basis(Vector3.UP, 0.0), 0.17, 1.7)
	var stamp := _proj
	# Lift the stamp off to show the mark: a red frame with a big X.
	var up := 1.0 if target_local.z < 0.0 else -1.0
	var red := Color(0.9, 0.18, 0.22, 0.92)
	var w := 0.32
	var h := 0.2
	var corners := [Vector3(-w, 0.0, -h), Vector3(w, 0.0, -h), Vector3(w, 0.0, h), Vector3(-w, 0.0, h)]
	var marks: Array[MeshInstance3D] = []
	for i in 4:
		marks.append(_strip(target_local + corners[i], target_local + corners[(i + 1) % 4], 0.035, red, 3))
	marks.append(_strip(target_local + Vector3(-w * 0.7, 0.0, -h * 0.6 * up), target_local + Vector3(w * 0.7, 0.0, h * 0.6 * up), 0.05, red, 4))
	marks.append(_strip(target_local + Vector3(-w * 0.7, 0.0, h * 0.6 * up), target_local + Vector3(w * 0.7, 0.0, -h * 0.6 * up), 0.05, red, 4))
	for mark in marks:
		mark.visible = false
	var t := create_tween()
	t.tween_interval(0.35)
	t.tween_callback(func() -> void:
		for mark in marks:
			mark.show())
	t.tween_property(stamp, "position", target_local + Vector3(0.45, 0.55, 0.0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(stamp, "position", target_local + Vector3(0.58, 0.17, 0.2), 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_particles(target_local + Vector3(0.0, 0.05, 0.0), 10, _circle_mesh(0.03), [Color("e8344e")], Vector2(0.6, 1.4), {"spread": 80.0})


func _splat_zombie() -> void:
	_drop_projectile()
	_decal(Color(0.24, 0.16, 0.1, 0.9), 0.28, 8, 5, 0.25)
	_decal(Color(0.12, 0.08, 0.05, 0.9), 0.12, 6, 0, 0.15, Vector3(0.0, 0.003, 0.0), false, false)
	var hand := Node3D.new()
	add_child(hand)
	_part(hand, _cyl(0.05, 0.06, 0.32), Color("6a4a7a"), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.2)
	_part(hand, _box(Vector3(0.14, 0.14, 0.05)), Color("7aa83a"), Vector3(0.0, 0.22, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.3)
	for i in 4:
		_part(hand, _capsule(0.018, 0.1), Color("7aa83a"), Vector3(-0.05 + i * 0.033, 0.33, 0.0), Vector3(0.0, 0.0, 0.08 * (i - 1.5)), Vector3.ONE, 1.12, 0.3)
	_part(hand, _capsule(0.018, 0.08), Color("7aa83a"), Vector3(0.09, 0.22, 0.0), Vector3(0.0, 0.0, -0.9), Vector3.ONE, 1.12, 0.3)
	hand.position = target_local + Vector3(0.0, -0.7, 0.0)
	hand.rotation.y = _victim_facing()
	hand.scale = Vector3.ONE * 1.75
	_keep.append(hand)
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_property(hand, "position:y", -0.02, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 4:
		t.tween_property(hand, "rotation:z", 0.4, 0.18).set_trans(Tween.TRANS_SINE)
		t.tween_property(hand, "rotation:z", -0.4, 0.18).set_trans(Tween.TRANS_SINE)
	t.tween_property(hand, "rotation:z", 0.0, 0.1)
	t.tween_property(hand, "position:y", -0.75, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_particles(target_local + Vector3(0.0, 0.05, 0.0), 14, _circle_mesh(0.04), [Color("6b4a2b"), Color("8a6440")], Vector2(1.0, 2.0), {"spread": 50.0})
	_word("HELLO!", Color("9be15d"), 1.5, target_local + Vector3(0.3, 0.25, 0.0))


func _splat_pot_of_gold() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.12, 1.3)
	# A rainbow rises out of the pot (its lower half stays hidden under the board).
	var colors := [Color("ff4d6d"), Color("ff9f1c"), Color("ffd23f"), Color("4dd16a"), Color("3d8bff"), Color("9b5cff")]
	var arc := Node3D.new()
	add_child(arc)
	for i in colors.size():
		var r := 0.62 - i * 0.05
		_part(arc, _torus(r - 0.024, r + 0.024), colors[i], Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 0.0, 0.5)
	arc.position = target_local + Vector3(0.6, -0.9, 0.0)
	arc.rotation.y = 0.0
	_keep.append(arc)
	var t := create_tween()
	t.tween_interval(0.3)
	t.tween_property(arc, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 7:
		var coin := Node3D.new()
		_part(coin, _cyl(0.05, 0.05, 0.015), Color("ffcf3f"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.15, 0.9)
		var a := TAU * i / 7.0 + _rng.randf() * 0.4
		var spot := target_local + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.22, 0.4) + Vector3(0.0, 0.03, 0.0)
		coin.position = target_local + Vector3(0.0, 0.25, 0.0)
		coin.rotation = Vector3(PI * 0.5, _rng.randf() * TAU, 0.0)
		coin.visible = false
		add_child(coin)
		_keep.append(coin)
		var hop := create_tween()
		hop.tween_interval(0.2 + i * 0.12)
		hop.tween_callback(coin.show)
		var from := coin.position
		hop.tween_method(func(k: float) -> void: coin.position = from.lerp(spot, k) + Vector3(0.0, sin(k * PI) * 0.35, 0.0), 0.0, 1.0, 0.35)
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 18, _star_mesh(0.05), [Color.WHITE, Color("ffe066"), Color("ffcf3f")], Vector2(0.6, 1.4),
		{"gravity": Vector3(0.0, -0.4, 0.0), "lifetime": 1.6, "explosiveness": 0.3, "spin": 180.0})


func _splat_pixel_bomb() -> void:
	_drop_projectile()
	# A blocky blast: chunky squares fly out and a stepped scorch is left behind.
	var squares := _flat_mesh("pixel", PackedVector2Array([Vector2(-0.04, -0.04), Vector2(0.04, -0.04), Vector2(0.04, 0.04), Vector2(-0.04, 0.04)]))
	_particles(target_local + Vector3(0.0, 0.15, 0.0), 36, squares, [Color("fff36b"), Color("ffb020"), Color("ff4d6d"), Color.WHITE], Vector2(2.0, 4.0), {"spread": 80.0, "lifetime": 0.9})
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 10, _flat_mesh("pixel_big", PackedVector2Array([Vector2(-0.09, -0.09), Vector2(0.09, -0.09), Vector2(0.09, 0.09), Vector2(-0.09, 0.09)])),
		[Color(0.35, 0.32, 0.36, 0.85), Color(0.2, 0.18, 0.22, 0.8)], Vector2(0.4, 0.9), {"gravity": Vector3(0.0, 0.4, 0.0), "lifetime": 1.6, "explosiveness": 0.6})
	var cells := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2),
		Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(2, 1), Vector2i(-2, -1)]
	for c: Vector2i in cells:
		var block := _mesh_node(_box(Vector3(0.09, 0.004, 0.09)), _flat(Color(0.12, 0.1, 0.14, 0.88), 2))
		block.position = target_local + Vector3(c.x * 0.09, DECAL_Y, c.y * 0.09)
		add_child(block)
	for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		var ember := _mesh_node(_box(Vector3(0.05, 0.005, 0.05)), _flat(Color(1.0, 0.55, 0.15, 0.95), 3))
		ember.position = target_local + Vector3(c.x * 0.09, DECAL_Y + 0.004, c.y * 0.09)
		add_child(ember)
	_word("+100", Color("4dffb0"), 1.2, target_local + Vector3(0.3, 0.1, 0.0))


func _splat_mushrooms() -> void:
	_drop_projectile()
	_decal(Color(0.6, 0.35, 0.9, 0.4), 0.42, 8, 3, 0.18, Vector3.ZERO, false, false)
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 14, _shard_mesh(), [Color(0.8, 0.6, 1.0, 0.8), Color.WHITE], Vector2(1.4, 2.8), {"spin": 360.0})
	_particles(target_local + Vector3(0.0, 0.25, 0.0), 12, _circle_mesh(0.11), [Color(0.7, 0.45, 1.0, 0.65), Color(0.5, 0.3, 0.8, 0.5)], Vector2(0.4, 0.9),
		{"gravity": Vector3(0.0, 0.5, 0.0), "lifetime": 1.6, "explosiveness": 0.7, "spread": 90.0})
	# A fairy ring of toadstools sprouts, one by one.
	for i in 7:
		var a := TAU * i / 7.0
		var m := _toadstool(self, target_local + Vector3(cos(a), 0.0, sin(a)) * 0.34, 1.0)
		_keep.append(m)
		_pop_up(m, 0.35 + i * 0.12, Vector3.ONE * _rng.randf_range(1.1, 1.5))
	_particles(target_local + Vector3(0.0, 0.15, 0.0), 16, _star_mesh(0.05), [Color.WHITE, Color("e0c0ff"), Color("ffe066")], Vector2(0.3, 0.8),
		{"gravity": Vector3(0.0, 0.3, 0.0), "lifetime": 2.0, "explosiveness": 0.1, "spin": 180.0})


func _splat_paratrooper() -> void:
	_rest_projectile(Basis(Vector3.UP, _victim_facing()), 0.17, 1.9)
	var trooper := _proj
	var chute := trooper.get_node_or_null("Chute") as Node3D
	if chute:
		var fold := create_tween()
		fold.tween_property(chute, "position", Vector3(-0.3, -0.2, -0.1), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fold.parallel().tween_property(chute, "scale", Vector3(1.2, 0.2, 1.2), 0.5)
		fold.parallel().tween_property(chute, "rotation:z", 1.2, 0.5)
	# He plants a little flag and salutes.
	var flag := Node3D.new()
	_part(flag, _cyl(0.008, 0.008, 0.36), Color("8a5a2a"), Vector3(0.0, 0.18, 0.0), Vector3.ZERO, Vector3.ONE, 1.2, 0.3)
	_part(flag, _box(Vector3(0.16, 0.1, 0.01)), Color("fbfbf5"), Vector3(0.08, 0.3, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
	_part(flag, _box(Vector3(0.05, 0.05, 0.012)), Color("e8344e"), Vector3(0.08, 0.3, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
	flag.position = target_local + Basis(Vector3.UP, _victim_facing()) * Vector3(0.26, 0.0, -0.06)
	flag.rotation.y = _victim_facing()
	add_child(flag)
	_keep.append(flag)
	_pop_up(flag, 0.6, Vector3.ONE * 1.7)
	var arm := trooper.get_node_or_null("Arm") as Node3D
	if arm:
		var salute := create_tween()
		salute.tween_interval(1.0)
		salute.tween_property(arm, "rotation", Vector3(0.0, 0.0, 2.5), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		salute.tween_interval(1.4)
		salute.tween_property(arm, "rotation", Vector3.ZERO, 0.2)
	_word("SALUTE!", Color("9bb84a"), 1.5, target_local + Vector3(0.0, 0.4, 0.0))
	_particles(target_local, 10, _circle_mesh(0.05), [Color(0.85, 0.82, 0.75, 0.8)], Vector2(0.6, 1.2), {"spread": 80.0})


func _splat_chocolates() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.06, 1.8)
	var lid := Node3D.new()
	_heart_box(lid, Color("ff5a80"))
	lid.position = target_local + Vector3(0.0, 0.14, 0.0)
	lid.rotation.y = _proj.rotation.y
	lid.scale = Vector3(1.85, 0.5, 1.85)
	add_child(lid)
	_keep.append(lid)
	var t := create_tween()
	t.tween_interval(0.3)
	t.tween_property(lid, "position", target_local + Vector3(0.45, 0.06, -0.26), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(lid, "rotation:z", 1.2, 0.3)
	for i in 7:
		var bonbon := _mesh_node(_sphere(0.05), _toon([Color("5a3218"), Color("7a4a28"), Color("3a2010")][i % 3], 0.7))
		var a := TAU * i / 7.0 + _rng.randf() * 0.4
		bonbon.position = target_local + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.26, 0.46) + Vector3(0.0, 0.04, 0.0)
		bonbon.scale = Vector3(1.0, 0.75, 1.0)
		add_child(bonbon)
		_keep.append(bonbon)
		_pop_up(bonbon, 0.35 + i * 0.05, Vector3(1.0, 0.75, 1.0))
	_particles(target_local + Vector3(0.0, 0.15, 0.0), 12, _heart_mesh(0.08), [Color("ff2f5f"), Color("ff9ec7"), Color.WHITE], Vector2(0.6, 1.2),
		{"gravity": Vector3(0.0, 0.6, 0.0), "lifetime": 1.6, "explosiveness": 0.5})


func _splat_sandcastle() -> void:
	_rest_projectile(Basis(Vector3.UP, 0.0) * Basis(Vector3.RIGHT, PI), 0.13, 1.7)
	var bucket := _proj
	# The bucket lifts away: a sandcastle, with a flag on top.
	var castle := Node3D.new()
	var sand := Color("f2d79a")
	_part(castle, _cyl(0.15, 0.17, 0.12), sand, Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, 1.06, 0.2)
	_part(castle, _cyl(0.1, 0.12, 0.1), sand, Vector3(0.0, 0.17, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.2)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		_part(castle, _cyl(0.035, 0.04, 0.12), Color("e6c27f"), Vector3(cos(a) * 0.15, 0.13, sin(a) * 0.15), Vector3.ZERO, Vector3.ONE, 1.1, 0.2)
		_part(castle, _cyl(0.0, 0.04, 0.05), Color("e6c27f"), Vector3(cos(a) * 0.15, 0.215, sin(a) * 0.15), Vector3.ZERO, Vector3.ONE, 1.12, 0.2)
	_part(castle, _cyl(0.006, 0.006, 0.14), Color("8a5a2a"), Vector3(0.0, 0.29, 0.0), Vector3.ZERO, Vector3.ONE, 1.2, 0.3)
	_part(castle, _box(Vector3(0.07, 0.045, 0.008)), Color("e8344e"), Vector3(0.035, 0.34, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
	castle.position = target_local
	castle.scale = Vector3.ONE * 1.8
	castle.rotation.y = _victim_facing()
	castle.visible = false
	add_child(castle)
	_keep.append(castle)
	var t := create_tween()
	t.tween_interval(0.5)
	t.tween_callback(castle.show)
	t.tween_property(bucket, "position", target_local + Vector3(0.5, 0.45, 0.12), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(bucket, "rotation:z", 2.0, 0.25)
	t.tween_property(bucket, "position:y", 0.16, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_decal(Color(0.95, 0.85, 0.6, 0.5), 0.36, 7, 4, 0.18, Vector3.ZERO, false, false)
	_particles(target_local, 14, _circle_mesh(0.03), [Color("f2d79a"), Color("e6c27f")], Vector2(1.0, 2.0))
	_word("TA-DA!", Color("ffd23f"), 1.4, target_local + Vector3(0.0, 0.45, 0.0))


func _splat_snowman() -> void:
	_drop_projectile()
	_decal(Color("f4fbff"), 0.36, 9, 5, 0.16)
	var man := Node3D.new()
	man.position = target_local
	man.rotation.y = _victim_facing()
	add_child(man)
	_keep.append(man)
	var parts: Array[Node3D] = []
	for spec: Array in [[0.15, 0.13], [0.11, 0.34], [0.08, 0.5]]:
		var ball := Node3D.new()
		_part(ball, _sphere(spec[0]), Color("f7fbff"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.3)
		ball.position = Vector3(0.0, spec[1], 0.0)
		man.add_child(ball)
		parts.append(ball)
	var face := parts[2]
	for x in [-0.03, 0.03]:
		_part(face, _sphere(0.012), INK, Vector3(x, 0.02, 0.07), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	_part(face, _cyl(0.0, 0.018, 0.08), Color("ff8a1f"), Vector3(0.0, 0.0, 0.11), Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.15, 0.5)
	_part(face, _cyl(0.06, 0.06, 0.08), INK, Vector3(0.0, 0.1, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
	_part(face, _cyl(0.09, 0.09, 0.012), INK, Vector3(0.0, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
	_part(parts[1], _torus(0.08, 0.11), Color("e8344e"), Vector3(0.0, 0.07, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.4)
	for y in [-0.02, 0.04]:
		_part(parts[1], _sphere(0.012), INK, Vector3(0.0, y, 0.105), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
	# Built ball by ball: each drops on and squashes a little.
	for i in parts.size():
		var ball := parts[i]
		var home := ball.position
		ball.position = home + Vector3(0.0, 0.6, 0.0)
		ball.visible = false
		var t := create_tween()
		t.tween_interval(0.1 + i * 0.3)
		t.tween_callback(ball.show)
		t.tween_property(ball, "position", home, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(ball, "scale", Vector3(1.15, 0.85, 1.15), 0.06)
		t.tween_property(ball, "scale", Vector3.ONE, 0.1)
	man.scale = Vector3.ONE * 1.3
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 18, _circle_mesh(0.03), [Color.WHITE, Color("dff1ff")], Vector2(0.3, 0.8),
		{"gravity": Vector3(0.0, -0.4, 0.0), "lifetime": 2.2, "explosiveness": 0.1, "spread": 180.0})


func _splat_pumpkin() -> void:
	_rest_projectile(Basis(Vector3.UP, _victim_facing()), 0.17, 1.6)
	var pumpkin := _proj
	var bob := create_tween().set_loops(6)
	bob.tween_property(pumpkin, "position:y", 0.27, 0.16).set_trans(Tween.TRANS_SINE).set_delay(0.2)
	bob.tween_property(pumpkin, "position:y", 0.17, 0.16).set_trans(Tween.TRANS_SINE)
	var giggle := create_tween().set_loops(6)
	giggle.tween_property(pumpkin, "rotation:z", 0.12, 0.08).set_delay(0.2)
	giggle.tween_property(pumpkin, "rotation:z", -0.12, 0.08)
	_word("HEE HEE!", Color("b05cff"), 1.4, target_local + Vector3(0.3, 0.25, 0.0))
	var bats := FxTextures.particles("bat", false, 10, 1.4, 0.18)
	bats.position = target_local + Vector3(0.0, 0.3, 0.0)
	bats.one_shot = true
	bats.explosiveness = 0.6
	bats.direction = Vector3.UP
	bats.spread = 55.0
	bats.initial_velocity_min = 0.8
	bats.initial_velocity_max = 1.5
	bats.gravity = Vector3(0.0, 0.3, 0.0)
	bats.color_ramp = FxTextures.gradient([Color("2a1f3a"), Color("4a3a6a")])
	bats.emitting = true
	add_child(bats)
	_decal(Color(1.0, 0.55, 0.1, 0.3), 0.32, 6, 0, 0.1, Vector3.ZERO, false, false)
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 10, _circle_mesh(0.09), [Color(0.55, 0.35, 0.8, 0.6), Color(0.35, 0.22, 0.55, 0.5)], Vector2(0.3, 0.7),
		{"gravity": Vector3(0.0, 0.3, 0.0), "lifetime": 2.0, "explosiveness": 0.3, "spread": 90.0})


func _splat_firecrackers() -> void:
	_drop_projectile()
	_decal(Color(0.2, 0.15, 0.15, 0.5), 0.4, 10, 6, 0.25, Vector3.ZERO, false, false)
	# They hop about and pop one after another.
	for i in 6:
		var cracker := Node3D.new()
		_part(cracker, _cyl(0.026, 0.026, 0.12), Color("e8282e"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.12, 0.6)
		_part(cracker, _cyl(0.028, 0.028, 0.02), Color("ffcf3f"), Vector3(0.0, 0.0, 0.04), Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 0.0, 0.6)
		var a := _rng.randf() * TAU
		var spot := target_local + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.05, 0.35) + Vector3(0.0, 0.03, 0.0)
		cracker.position = spot
		cracker.rotation.y = _rng.randf() * TAU
		cracker.scale = Vector3.ONE * 1.7
		add_child(cracker)
		var t := create_tween()
		t.tween_interval(0.15 + i * 0.25)
		t.tween_property(cracker, "position:y", 0.2, 0.06)
		t.tween_callback(func() -> void:
			_particles(cracker.position, 12, _star_mesh(0.05), [Color("fff36b"), Color("ffb020"), Color.WHITE], Vector2(1.0, 2.2), {"spin": 360.0, "lifetime": 0.5})
			_particles(cracker.position, 8, _confetti_mesh(), [Color("e8282e"), Color("ffcf3f")], Vector2(0.8, 1.8),
				{"gravity": Vector3(0.0, -2.0, 0.0), "lifetime": 1.4, "spin": 540.0})
			if i == 5:
				_word("BANG!", Color("ffcf3f"), 0.15))  # The last one, once BANG BANG! has gone.
		t.tween_callback(cracker.queue_free)


# --- World Cultures taunts (WorldCultures) ----------------------------------------------------------

## A taiko drum: a barrel body in red lacquer, pale skins and rows of gold studs.
func _taiko(root: Node3D) -> void:
	_part(root, _sphere(0.2), Color("b8402a"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.82, 1.0), 1.06, 0.5)
	for y: float in [-0.12, 0.12]:
		_part(root, _cyl(0.15, 0.15, 0.03), Color("f4e8cc"), Vector3(0.0, y, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.3)
		for i in 10:
			var a := TAU * i / 10.0
			_part(root, _sphere(0.016), Color("ffcf3f"), Vector3(cos(a) * 0.16, y * 0.82, sin(a) * 0.16), Vector3.ZERO, Vector3.ONE, 0.0, 0.8)
	_part(root, _torus(0.18, 0.205), Color("2b2326"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.3)


static func _petal_mesh() -> ArrayMesh:
	return _flat_mesh("petal", PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.028, -0.02), Vector2(0.024, 0.03), Vector2(0.006, 0.05),
		Vector2(0.0, 0.04), Vector2(-0.006, 0.05), Vector2(-0.024, 0.03), Vector2(-0.028, -0.02)]))


func _splat_taiko() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.2, 1.6)
	var petals := [Color("ffd6e6"), Color("ffb3cf"), Color("ff8fb8"), Color("fff4f8")]
	# Two drumsticks beat out DON, DON, DON!
	var sticks: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var stick := Node3D.new()
		stick.position = target_local + Vector3(side * 0.16, 0.95, 0.0)
		_part(stick, _cyl(0.022, 0.026, 0.42), Color("e8c890"), Vector3(0.0, 0.21, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.4)
		stick.rotation.z = -side * 0.5
		add_child(stick)
		_keep.append(stick)
		sticks.append(stick)
	for beat in 3:
		var at := 0.12 + beat * 0.42
		var stick: Node3D = sticks[beat % 2]
		var swing := create_tween()
		swing.tween_interval(at)
		swing.tween_property(stick, "rotation:x", -1.1, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		swing.tween_property(stick, "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var thump := create_tween()
		thump.tween_interval(at + 0.08)
		thump.tween_property(_proj, "scale", Vector3(1.22, 0.8, 1.22) * 1.6, 0.06)
		thump.tween_property(_proj, "scale", Vector3.ONE * 1.6, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		var ring := _mesh_node(_torus(0.22, 0.26), _flat(Color(1.0, 0.55, 0.45, 0.85), 3))
		ring.position = target_local + Vector3(0.0, 0.06, 0.0)
		ring.scale = Vector3.ONE * 0.4
		add_child(ring)
		var mat: StandardMaterial3D = ring.material_override
		var wave := create_tween()
		wave.tween_interval(at + 0.08)
		wave.tween_property(ring, "scale", Vector3(2.8, 1.0, 2.8), 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		wave.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.5)
		wave.tween_callback(ring.queue_free)
		get_tree().create_timer(at + 0.08).timeout.connect(func() -> void:
			if is_inside_tree():
				_particles(target_local + Vector3(0.0, 0.35, 0.0), 14, _petal_mesh(), petals, Vector2(1.2, 2.4),
					{"gravity": Vector3(0.0, -1.2, 0.0), "lifetime": 1.6, "spin": 240.0, "spread": 80.0}))
		if beat > 0:
			_word("DON!", WORDS["taiko_drum"][1], at + 0.08, target_local + Vector3(-0.72 if beat == 1 else 0.72, 0.5, 0.0))
	_decal(Color(1.0, 0.75, 0.82, 0.35), 0.36, 9, 0, 0.12, Vector3.ZERO, false, false)


## A football: white with black patches round it.
func _football(root: Node3D) -> void:
	_part(root, _sphere(0.2), Color("ffffff"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.6)
	var dirs := [Vector3.UP, Vector3.DOWN, Vector3(0.89, 0.45, 0.0), Vector3(-0.89, 0.45, 0.0), Vector3(0.0, 0.45, 0.89), Vector3(0.0, 0.45, -0.89),
		Vector3(0.63, -0.45, 0.63), Vector3(-0.63, -0.45, -0.63), Vector3(0.63, -0.45, -0.63), Vector3(-0.63, -0.45, 0.63)]
	for d: Vector3 in dirs:
		var n := d.normalized()
		var patch := _part(root, _cyl(0.06, 0.06, 0.02), Color("1d1a22"), n * 0.195, Vector3.ZERO, Vector3.ONE, 0.0, 0.4)
		patch.basis = Basis(Quaternion(Vector3.UP, n))


func _splat_football() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.2, 1.4)
	var bounce := create_tween()
	for h in [0.7, 0.55, 0.45]:
		bounce.tween_property(_proj, "position:y", 0.2 + h, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		bounce.tween_property(_proj, "position:y", 0.2, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# The goal pops up behind the ball (away from the thrower), and in it goes.
	var away := 1.0 if target_local.z < 0.0 else -1.0
	var goal := Node3D.new()
	goal.position = target_local + Vector3(0.0, 0.0, 0.75 * away)
	goal.rotation.y = 0.0 if away < 0.0 else PI
	var white := Color("ffffff")
	for x: float in [-0.42, 0.42]:
		_part(goal, _cyl(0.025, 0.025, 0.4), white, Vector3(x, 0.2, 0.0), Vector3.ZERO, Vector3.ONE, 1.15, 0.5)
		_part(goal, _cyl(0.015, 0.015, 0.36), white, Vector3(x, 0.17, -0.16), Vector3(0.5, 0.0, 0.0), Vector3.ONE, 0.0, 0.5)
	_part(goal, _cyl(0.025, 0.025, 0.86), white, Vector3(0.0, 0.4, 0.0), Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, 1.12, 0.5)
	_part(goal, _box(Vector3(0.84, 0.38, 0.3)), Color(1.0, 1.0, 1.0, 0.35), Vector3(0.0, 0.2, -0.15), Vector3.ZERO, Vector3.ONE, 0.0, 0.2)
	goal.scale = Vector3.ONE * 0.01
	add_child(goal)
	_keep.append(goal)
	var pop := create_tween()
	pop.tween_interval(0.9)
	pop.tween_property(goal, "scale", Vector3.ONE * 1.3, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var shot := create_tween()
	shot.tween_interval(1.25)
	shot.tween_property(_proj, "position", goal.position + Vector3(0.0, 0.2, 0.18 * away), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shot.tween_callback(func() -> void:
		_word("GOOOL!", Color("ffcf1f"), 0.0, goal.position + Vector3(0.0, 0.3, 0.0))
		_particles(goal.position + Vector3(0.0, 0.5, 0.0), 28, _confetti_mesh(), [Color("12a05a"), Color("ffcf1f"), Color("1f6fd8"), Color("ffffff")], Vector2(1.4, 2.8),
			{"gravity": Vector3(0.0, -2.0, 0.0), "lifetime": 1.6, "spin": 540.0}))
	_decal(Color(0.3, 0.7, 0.35, 0.35), 0.3, 6, 0, 0.1, Vector3.ZERO, false, false)


## A nesting doll (`size` 1 is about 0.36 tall), built on `root` with its base at -0.17 * size.
func _doll(root: Node3D, size: float, body: Color, scarf: Color) -> void:
	_part(root, _sphere(0.15 * size), body, Vector3(0.0, -0.06 * size, 0.0), Vector3.ZERO, Vector3(1.0, 0.85, 1.0), 1.06, 0.6)
	_part(root, _sphere(0.11 * size), scarf, Vector3(0.0, 0.1 * size, 0.0), Vector3.ZERO, Vector3.ONE, 1.07, 0.5)
	_part(root, _sphere(0.075 * size), Color("ffe8d8"), Vector3(0.0, 0.1 * size, 0.085 * size), Vector3.ZERO, Vector3(1.0, 1.0, 0.6), 0.0, 0.3)
	for side: float in [-1.0, 1.0]:
		_part(root, _sphere(0.012 * size), INK, Vector3(side * 0.025 * size, 0.11 * size, 0.125 * size), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
		_part(root, _sphere(0.016 * size), Color("ff7a7a"), Vector3(side * 0.04 * size, 0.085 * size, 0.12 * size), Vector3.ZERO, Vector3(1.0, 0.7, 0.5), 0.0, 0.0)
	_part(root, _sphere(0.09 * size), Color("fff4dc"), Vector3(0.0, -0.06 * size, 0.125 * size), Vector3.ZERO, Vector3(1.0, 1.1, 0.5), 0.0, 0.3)
	_part(root, _sphere(0.035 * size), Color("e8342c"), Vector3(0.0, -0.05 * size, 0.17 * size), Vector3.ZERO, Vector3.ONE, 0.0, 0.5)


func _splat_matryoshka() -> void:
	_drop_projectile()
	var looks := [[Color("d8342c"), Color("2fa86a")], [Color("2f6bd8"), Color("f0b830")], [Color("2fa86a"), Color("d8342c")], [Color("f0b830"), Color("2f6bd8")]]
	var dir := Vector3(1.0 if target_local.x < 0.0 else -1.0, 0.0, 0.0)
	for i in 4:
		var size := 1.6 - i * 0.32
		var doll := Node3D.new()
		_doll(doll, size, looks[i][0], looks[i][1])
		var rest := target_local + dir * (i * 0.3) + Vector3(0.0, 0.17 * size, 0.0)
		doll.position = rest
		doll.scale = Vector3.ONE * 0.01
		add_child(doll)
		_keep.append(doll)
		var t := create_tween()
		t.tween_interval(i * 0.38)
		t.tween_property(doll, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(doll, "position:y", rest.y + 0.3, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(doll, "position:y", rest.y, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		var wobble := create_tween().set_loops(4)
		wobble.tween_interval(0.0 if i == 0 else 0.0)
		wobble.tween_property(doll, "rotation:z", 0.18, 0.18).set_trans(Tween.TRANS_SINE)
		wobble.tween_property(doll, "rotation:z", -0.18, 0.18).set_trans(Tween.TRANS_SINE)
		if i > 0:
			_word("POP!", Color("f0b830"), i * 0.38, rest + Vector3(0.0, 0.2 + i * 0.1, 0.0))
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 16, _confetti_mesh(), [Color("d8342c"), Color("f0b830"), Color("2f6bd8"), Color("2fa86a")], Vector2(1.0, 2.2),
		{"gravity": Vector3(0.0, -2.2, 0.0), "lifetime": 1.4, "spin": 540.0})
	_decal(Color(0.85, 0.2, 0.18, 0.3), 0.32, 7, 0, 0.12, Vector3.ZERO, false, false)


## A sepak takraw ball: woven rattan, its weave picked out in rings.
func _takraw(root: Node3D) -> void:
	_part(root, _sphere(0.17), Color("c89a48"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.3)
	for rot: Vector3 in [Vector3(PI * 0.5, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5), Vector3(PI * 0.5, PI * 0.25, 0.0), Vector3(PI * 0.5, -PI * 0.25, 0.0), Vector3.ZERO]:
		_part(root, _torus(0.16, 0.185), Color("e8c878"), Vector3.ZERO, rot, Vector3.ONE, 0.0, 0.3)


func _splat_takraw() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.18, 1.5)
	var hop := create_tween()
	var spot := target_local
	for k in 4:
		var next := spot + Vector3(_rng.randf_range(-0.3, 0.3), 0.0, _rng.randf_range(-0.3, 0.3))
		hop.tween_property(_proj, "position", next + Vector3(0.0, 0.18 + 0.5 / (k + 1), 0.0), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.parallel().tween_property(_proj, "rotation:x", _proj.rotation.x + PI, 0.34)
		hop.tween_property(_proj, "position", next + Vector3(0.0, 0.18, 0.0), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		spot = next
	_particles(target_local, 12, _circle_mesh(0.03), [Color("e8c878"), Color("c89a48")], Vector2(1.0, 2.0))
	_decal(Color(0.85, 0.7, 0.4, 0.35), 0.3, 6, 0, 0.1, Vector3.ZERO, false, false)


## A gong hanging in a carved red-and-gold frame.
func _gong_frame(root: Node3D) -> void:
	for x: float in [-0.2, 0.2]:
		_part(root, _cyl(0.025, 0.025, 0.42), Color("b8282e"), Vector3(x, 0.0, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.4)
	_part(root, _box(Vector3(0.5, 0.05, 0.06)), Color("b8282e"), Vector3(0.0, 0.2, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.4)
	_part(root, _box(Vector3(0.52, 0.03, 0.08)), Color("e8b43a"), Vector3(0.0, 0.235, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.7)
	_part(root, _box(Vector3(0.46, 0.05, 0.1)), Color("6a3a20"), Vector3(0.0, -0.21, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
	var gong := Node3D.new()
	gong.name = "Gong"
	gong.position = Vector3(0.0, 0.02, 0.0)
	root.add_child(gong)
	_part(gong, _cyl(0.15, 0.15, 0.04), Color("c8902a"), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0), Vector3.ONE, 1.08, 0.9)
	_part(gong, _sphere(0.045), Color("e8b43a"), Vector3(0.0, 0.0, 0.025), Vector3.ZERO, Vector3.ONE, 1.1, 0.9)


func _splat_gong() -> void:
	_rest_projectile(Basis(Vector3.UP, 0.0 if target_local.z > 0.0 else PI), 0.24, 1.6)
	var gong: Node3D = _proj.get_node_or_null("Gong")
	var mallet := Node3D.new()
	mallet.position = target_local + Vector3(0.45, 0.5, 0.0)
	_part(mallet, _cyl(0.015, 0.015, 0.4), Color("6a3a20"), Vector3(0.0, 0.2, 0.0), Vector3.ZERO, Vector3.ONE, 1.15, 0.3)
	_part(mallet, _sphere(0.06), Color("d8342c"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.3, 1.0), 1.1, 0.4)
	mallet.rotation.z = 0.6
	add_child(mallet)
	_keep.append(mallet)
	var strike := create_tween()
	strike.tween_interval(0.25)
	strike.tween_property(mallet, "rotation:z", -0.2, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	strike.tween_property(mallet, "rotation:z", 0.7, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if gong != null:
		var shake := create_tween()
		shake.tween_interval(0.37)
		for k in 6:
			shake.tween_property(gong, "rotation:z", 0.1 * (1.0 if k % 2 == 0 else -1.0) * (1.0 - k * 0.15), 0.08)
		shake.tween_property(gong, "rotation:z", 0.0, 0.1)
	for k in 3:
		var ring := _mesh_node(_torus(0.22, 0.26), _flat(Color(1.0, 0.82, 0.35, 0.85), 3))
		ring.position = target_local + Vector3(0.0, 0.35, 0.0)
		ring.rotation.x = PI * 0.5
		ring.scale = Vector3.ONE * 0.4
		add_child(ring)
		var mat: StandardMaterial3D = ring.material_override
		var wave := create_tween()
		wave.tween_interval(0.37 + k * 0.22)
		wave.tween_property(ring, "scale", Vector3(3.2, 3.2, 1.0), 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		wave.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.6)
		wave.tween_callback(ring.queue_free)
	_particles(target_local + Vector3(0.0, 0.4, 0.0), 14, _star_mesh(0.05), [Color("fff36b"), Color("ffcf3f"), Color.WHITE], Vector2(1.0, 2.0), {"spin": 360.0, "lifetime": 0.7})
	_decal(Color(0.9, 0.7, 0.3, 0.3), 0.34, 8, 0, 0.12, Vector3.ZERO, false, false)


func _splat_holi() -> void:
	_drop_projectile()
	var colours := [Color("ff3d8a"), Color("ffd23f"), Color("27b86a"), Color("2f8ae8"), Color("8a4ad6"), Color("ff8a1f")]
	for k in 5:
		var off := Vector3(cos(k * 1.26), 0.0, sin(k * 1.26)) * 0.22 * (1 if k > 0 else 0)
		_decal(Color(colours[k], 0.7), 0.24 + _rng.randf() * 0.1, 7, 2, 0.2, off, false, false)
	for k in 4:
		var delay := k * 0.18
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if is_inside_tree():
				_particles(target_local + Vector3(0.0, 0.15, 0.0), 26, _circle_mesh(0.07), [colours[k], colours[(k + 2) % colours.size()], Color(colours[k], 0.6)], Vector2(0.6, 1.8),
					{"gravity": Vector3(0.0, -0.4, 0.0), "lifetime": 1.8, "damping": 1.2, "spread": 80.0, "explosiveness": 0.8}))


func _splat_chili() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.1, 1.5)
	var hop := create_tween()
	for k in 3:
		hop.tween_interval(0.2)
		hop.tween_property(_proj, "position:y", 0.38, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.parallel().tween_property(_proj, "rotation:y", _proj.rotation.y + 1.2, 0.24)
		hop.tween_property(_proj, "position:y", 0.1, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for k in 3:
		get_tree().create_timer(0.3 + k * 0.44).timeout.connect(func() -> void:
			if is_inside_tree():
				_particles(target_local + Vector3(0.0, 0.25, 0.0), 10, _circle_mesh(0.05), [Color("ffd23f"), Color("ff8a1f"), Color("e8242e")], Vector2(0.8, 1.6),
					{"gravity": Vector3(0.0, 1.2, 0.0), "lifetime": 0.6, "spread": 30.0})
				_particles(target_local + Vector3(0.0, 0.3, 0.0), 6, _circle_mesh(0.07), [Color(1, 1, 1, 0.7), Color(0.9, 0.9, 0.9, 0.5)], Vector2(0.4, 0.8),
					{"gravity": Vector3(0.0, 0.8, 0.0), "lifetime": 1.0, "spread": 40.0}))
	_decal(Color(1.0, 0.45, 0.1, 0.3), 0.3, 7, 0, 0.12, Vector3.ZERO, false, false)


func _splat_ddakji() -> void:
	_rest_projectile(Basis.IDENTITY, 0.06, 1.5)
	var flip := create_tween()
	flip.tween_property(_proj, "scale", Vector3(1.7, 0.6, 1.7), 0.06)
	flip.tween_property(_proj, "scale", Vector3.ONE * 1.5, 0.12)
	flip.tween_property(_proj, "position:y", 0.55, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flip.parallel().tween_property(_proj, "rotation:x", PI, 0.36)
	flip.tween_property(_proj, "position:y", 0.06, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var ring := _mesh_node(_torus(0.22, 0.26), _flat(Color(1.0, 1.0, 1.0, 0.8), 3))
	ring.position = target_local + Vector3(0.0, 0.05, 0.0)
	ring.scale = Vector3.ONE * 0.5
	add_child(ring)
	var mat: StandardMaterial3D = ring.material_override
	var wave := create_tween()
	wave.tween_property(ring, "scale", Vector3(2.6, 1.0, 2.6), 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	wave.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
	wave.tween_callback(ring.queue_free)
	_particles(target_local + Vector3(0.0, 0.08, 0.0), 12, _circle_mesh(0.03), [Color("fbf7ee"), Color("d8d0c0")], Vector2(1.0, 2.0), {"spread": 80.0})


func _splat_elephant() -> void:
	_rest_projectile(Basis(Vector3.UP, PI * 0.5 if target_local.z > 0.0 else -PI * 0.5), 0.18, 1.5)
	# The trunk's tip (the Elephant topper is built turned three-quarters), raised a little.
	var spout := target_local + Vector3(0.0, 0.45, 0.0) + _proj.basis * (Vector3(0.2, 0.0, 0.18) * 1.35)
	for k in 3:
		get_tree().create_timer(0.2 + k * 0.4).timeout.connect(func() -> void:
			if is_inside_tree():
				_particles(spout, 34, _circle_mesh(0.06), [Color("bfeeff"), Color("6fd0ff"), Color("ffffff")], Vector2(1.8, 2.8),
					{"gravity": Vector3(0.0, -6.0, 0.0), "lifetime": 0.9, "spread": 22.0}))
	_decal(Color(0.45, 0.8, 1.0, 0.5), 0.36, 8, 5, 0.2, Vector3(0.0, 0.0, 0.5 if target_local.z < 0.0 else -0.5), false, true)


func _splat_hat() -> void:
	_rest_projectile(Basis.IDENTITY, 0.24, 1.6)
	var dir := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized()
	var skid := create_tween()
	skid.tween_property(_proj, "position", target_local + dir * 0.5 + Vector3(0.0, 0.24, 0.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	skid.parallel().tween_property(_proj, "rotation:y", TAU * 2.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for k in 4:
		skid.tween_property(_proj, "rotation:z", 0.25 * (1.0 if k % 2 == 0 else -1.0) * (1.0 - k * 0.22), 0.1)
	skid.tween_property(_proj, "rotation:z", 0.0, 0.1)
	_particles(target_local + Vector3(0.0, 0.05, 0.0), 10, _circle_mesh(0.04), [Color("e8dcc0"), Color("c8b898")], Vector2(0.6, 1.2), {"spread": 70.0})
	_decal(Color(0.85, 0.78, 0.6, 0.3), 0.3, 6, 0, 0.1, dir * 0.25, false, false, Vector3(1.6, 1.0, 0.7), atan2(dir.x, dir.z))


## A dancing dragon's head: red with a gold snout and jaw, white eyes, horns and green whiskers.
func _dragon_head(root: Node3D) -> void:
	_part(root, _sphere(0.16), Color("d82a2a"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.2), 1.06, 0.5)
	_part(root, _box(Vector3(0.18, 0.1, 0.16)), Color("f0c030"), Vector3(0.0, -0.03, 0.17), Vector3.ZERO, Vector3.ONE, 1.08, 0.6)
	_part(root, _box(Vector3(0.16, 0.04, 0.14)), Color("d82a2a"), Vector3(0.0, -0.1, 0.15), Vector3(0.3, 0.0, 0.0), Vector3.ONE, 1.1, 0.5)
	for side: float in [-1.0, 1.0]:
		_part(root, _sphere(0.045), Color("ffffff"), Vector3(side * 0.07, 0.07, 0.12), Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
		_part(root, _sphere(0.022), INK, Vector3(side * 0.075, 0.075, 0.155), Vector3.ZERO, Vector3.ONE, 0.0, 0.0)
		_part(root, _cyl(0.0, 0.03, 0.14), Color("f0c030"), Vector3(side * 0.07, 0.17, -0.03), Vector3(-0.5, 0.0, side * -0.4), Vector3.ONE, 1.12, 0.6)
		_part(root, _cyl(0.008, 0.008, 0.2), Color("2a9a5a"), Vector3(side * 0.12, -0.04, 0.2), Vector3(0.0, 0.0, side * 1.2), Vector3.ONE, 0.0, 0.3)


func _splat_dragon_dance() -> void:
	_rest_projectile(Basis.IDENTITY, 0.35, 1.3)
	var segs: Array[Node3D] = []
	var head_dir := Vector3(1.0 if target_local.x < 0.0 else -1.0, 0.0, 0.0)
	for i in 6:
		var seg := Node3D.new()
		var colour := Color("d82a2a") if i % 2 == 0 else Color("f0c030")
		_part(seg, _sphere(0.13), colour, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.0), 1.07, 0.5)
		_part(seg, _cyl(0.0, 0.05, 0.12), Color("2a9a5a"), Vector3(0.0, 0.13, 0.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.4)
		seg.position = target_local - head_dir * (0.3 + i * 0.24) + Vector3(0.0, 0.3, 0.0)
		seg.scale = Vector3.ONE * 0.01
		add_child(seg)
		_keep.append(seg)
		segs.append(seg)
		var pop := create_tween()
		pop.tween_interval(0.05 * i)
		pop.tween_property(seg, "scale", Vector3.ONE * (1.25 - i * 0.07), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_proj.rotation.y = atan2(head_dir.x, head_dir.z)
	var parts: Array[Node3D] = [_proj]
	parts.append_array(segs)
	for i in parts.size():
		var node := parts[i]
		var base_y := node.position.y
		var wave := create_tween().set_loops(5)
		wave.tween_interval(0.06 * i)
		wave.tween_property(node, "position:y", base_y + 0.22, 0.2).set_trans(Tween.TRANS_SINE)
		wave.tween_property(node, "position:y", base_y, 0.2).set_trans(Tween.TRANS_SINE)
	_particles(target_local + Vector3(0.0, 0.4, 0.0), 18, _confetti_mesh(), [Color("d82a2a"), Color("f0c030"), Color("ffffff")], Vector2(1.0, 2.2),
		{"gravity": Vector3(0.0, -2.0, 0.0), "lifetime": 1.4, "spin": 540.0})


## A waffle cone with three scoops on top: pistachio, strawberry and lemon.
func _gelato_cone(root: Node3D) -> void:
	_part(root, _cyl(0.11, 0.0, 0.3), Color("e0a860"), Vector3(0.0, -0.12, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.3)
	_part(root, _cyl(0.115, 0.11, 0.04), Color("c8884a"), Vector3(0.0, 0.03, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
	var scoops := [[Color("a8d878"), Vector3(0.0, 0.1, 0.0)], [Color("ff8aa8"), Vector3(0.0, 0.2, 0.0)], [Color("fff08a"), Vector3(0.0, 0.3, 0.0)]]
	for scoop: Array in scoops:
		_part(root, _sphere(0.105), scoop[0], scoop[1], Vector3.ZERO, Vector3(1.0, 0.82, 1.0), 1.07, 0.4)


func _splat_gelato() -> void:
	_rest_projectile(Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, _rng.randf() * TAU), 0.5, 1.4)
	var tones := [Color("a8d878"), Color("ff8aa8"), Color("fff08a")]
	for k in 3:
		var ang := TAU * k / 3.0 + _rng.randf()
		_decal(Color(tones[k], 0.95), 0.2 + 0.04 * k, 7, 3, 0.18, Vector3(cos(ang), 0.0, sin(ang)) * 0.17, true, true)
	_dots(Color("fbf6ea"), 14, 0.36, Vector2(0.012, 0.022))
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 20, _circle_mesh(0.045), [tones[0], tones[1], tones[2], Color("fbf6ea")], Vector2(1.0, 2.2), {"spread": 75.0})
	var squash := create_tween()
	squash.tween_interval(0.3)
	for k in 3:
		squash.tween_property(_proj, "scale", Vector3(1.55, 1.25, 1.55), 0.1)
		squash.tween_property(_proj, "scale", Vector3.ONE * 1.4, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A long baguette with pale slashes along its golden crust.
func _baguette(root: Node3D) -> void:
	_part(root, _capsule(0.07, 0.64), Color("d8964a"), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), Vector3(1.0, 1.0, 0.85), 1.07, 0.4)
	for k in 4:
		_part(root, _capsule(0.018, 0.12), Color("f2d8a0"), Vector3(-0.18 + k * 0.12, 0.052, 0.0), Vector3(0.0, 0.0, PI * 0.5 - 0.5), Vector3(1.0, 1.0, 0.6), 0.0, 0.2)


func _splat_baguette() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.08, 1.5)
	var bounce := create_tween()
	for k in 2:
		bounce.tween_property(_proj, "position:y", 0.44 - k * 0.2, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		bounce.parallel().tween_property(_proj, "rotation:z", 0.3 * (1.0 if k == 0 else -1.0), 0.14)
		bounce.tween_property(_proj, "position:y", 0.08, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		bounce.parallel().tween_property(_proj, "rotation:z", 0.0, 0.14)
	_decal(Color(1.0, 0.97, 0.9, 0.6), 0.34, 9, 4, 0.2, Vector3.ZERO, false, false)
	for k in 3:
		get_tree().create_timer(0.02 + k * 0.28).timeout.connect(func() -> void:
			if is_inside_tree():
				_particles(target_local + Vector3(0.0, 0.12, 0.0), 14, _circle_mesh(0.03), [Color("f2d8a0"), Color("d8964a"), Color("fff6e0")], Vector2(0.8, 1.8),
					{"spread": 80.0, "lifetime": 0.8}))


## The fan opens where it lands: red and black slats spring apart from the pivot, then it flutters.
func _splat_fan() -> void:
	_drop_projectile()
	var fan := Node3D.new()
	fan.position = target_local + Vector3(0.0, 0.06, 0.0)
	fan.rotation.y = _victim_facing()
	add_child(fan)
	_keep.append(fan)
	var slats := 13
	for k in slats:
		var slat := Node3D.new()
		slat.position = Vector3(0.0, 0.0, -0.02 + k * 0.003)
		fan.add_child(slat)
		var colour := Color("c8102e") if k % 2 == 0 else Color("1d1a22")
		_part(slat, _box(Vector3(0.1, 0.62, 0.012)), colour, Vector3(0.0, 0.36, 0.0), Vector3.ZERO, Vector3.ONE, 1.04, 0.4)
		if k % 3 == 1:
			_part(slat, _sphere(0.04), Color("fbf6ea"), Vector3(0.0, 0.52, 0.012), Vector3.ZERO, Vector3(1.0, 1.0, 0.4), 0.0, 0.3)
		var t := create_tween()
		t.tween_interval(0.04)
		t.tween_property(slat, "rotation:z", lerpf(-1.25, 1.25, k / float(slats - 1)), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_part(fan, _sphere(0.05), Color("e8c060"), Vector3(0.0, 0.0, 0.03), Vector3.ZERO, Vector3.ONE, 1.12, 0.6)
	_pop_up(fan, 0.0, Vector3.ONE * 1.15)
	var flutter := create_tween()
	flutter.tween_interval(0.35)
	for k in 4:
		flutter.tween_property(fan, "rotation:z", 0.14 * (1.0 if k % 2 == 0 else -1.0), 0.16).set_trans(Tween.TRANS_SINE)
	flutter.tween_property(fan, "rotation:z", 0.0, 0.16)
	_particles(target_local + Vector3(0.0, 0.6, 0.0), 20, _petal_mesh(), [Color("e8102e"), Color("ff6a8a"), Color("fbf6ea")], Vector2(1.0, 2.2),
		{"gravity": Vector3(0.0, -1.4, 0.0), "lifetime": 1.5, "spin": 260.0, "spread": 80.0})


## Bowled out: the ball bounces once and knocks a set of stumps over; the bails spin up and away.
func _splat_bowled() -> void:
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var dir := Vector3(side, 0.0, _rng.randf_range(-0.25, 0.25)).normalized()
	var stumps := Node3D.new()
	stumps.position = target_local + dir * 0.4
	add_child(stumps)
	_keep.append(stumps)
	for x: float in [-0.1, 0.0, 0.1]:
		_part(stumps, _cyl(0.035, 0.03, 0.72), Color("f0d8a0"), Vector3(x, 0.36, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.4)
	var bails: Array[Node3D] = []
	for x: float in [-0.06, 0.06]:
		var bail := Node3D.new()
		bail.position = stumps.position + Vector3(x * 1.25, 0.92, 0.0)
		add_child(bail)
		_keep.append(bail)
		_part(bail, _capsule(0.022, 0.12), Color("f0d8a0"), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5), Vector3.ONE, 1.12, 0.4)
		bails.append(bail)
	_pop_up(stumps, 0.0, Vector3.ONE * 1.25)
	# The ball skips on into the stumps and knocks them over sideways; the bails spin up and away.
	_rest_projectile(Basis.IDENTITY, 0.12, 1.4)
	var stop := target_local + dir * 0.2
	var roll := create_tween()
	roll.tween_property(_proj, "position:x", stop.x, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	roll.parallel().tween_property(_proj, "position:z", stop.z, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var knock := create_tween()
	knock.tween_interval(0.16)
	knock.tween_property(stumps, "rotation:z", -side * 0.6, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in bails.size():
		var bail: Node3D = bails[i]
		var fly := create_tween()
		fly.tween_interval(0.16)
		fly.tween_property(bail, "position", bail.position + dir * 0.55 + Vector3(0.0, 0.5, (i - 0.5) * 0.5), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(bail, "rotation:x", TAU * 1.5, 0.6)
		fly.tween_property(bail, "position:y", 0.06, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_particles(target_local + dir * 0.3 + Vector3(0.0, 0.1, 0.0), 14, _circle_mesh(0.03), [Color("7ab84a"), Color("a8d878"), Color("c8b070")], Vector2(0.8, 1.6), {"spread": 75.0})


## A big salted pretzel lying flat: a thick round belly, two loops and arms crossed in the middle.
func _pretzel(root: Node3D) -> void:
	var dough := Color("c8843a")
	_part(root, _torus(0.11, 0.17), dough, Vector3(0.0, 0.0, 0.06), Vector3.ZERO, Vector3(1.0, 1.0, 0.75), 1.06, 0.6)
	for side: float in [-1.0, 1.0]:
		_part(root, _torus(0.05, 0.1), dough, Vector3(side * 0.08, 0.0, -0.1), Vector3.ZERO, Vector3.ONE, 1.08, 0.6)
		_part(root, _capsule(0.03, 0.26), dough, Vector3(side * 0.03, 0.0, -0.02), Vector3(PI * 0.5, side * 0.7, 0.0), Vector3.ONE, 1.08, 0.6)
	for k in 10:
		var ang := TAU * k / 10.0
		_part(root, _box(Vector3(0.025, 0.025, 0.025)), Color("fbfbf6"), Vector3(cos(ang) * 0.14, 0.04, 0.06 + sin(ang) * 0.1), Vector3(k * 0.7, k * 0.3, 0.0), Vector3.ONE, 0.0, 0.3)


func _splat_pretzel() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.06, 1.5)
	var bounce := create_tween()
	for k in 3:
		var top := 0.5 - k * 0.15
		bounce.tween_property(_proj, "position:y", top, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		bounce.parallel().tween_property(_proj, "rotation:y", _proj.rotation.y + 0.9 * (k + 1), 0.28)
		bounce.tween_property(_proj, "position:y", 0.06, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		bounce.tween_property(_proj, "scale", Vector3(1.7, 1.2, 1.7), 0.05)
		bounce.tween_property(_proj, "scale", Vector3.ONE * 1.5, 0.08)
	for k in 3:
		get_tree().create_timer(0.02 + k * 0.41).timeout.connect(func() -> void:
			if is_inside_tree():
				_particles(target_local + Vector3(0.0, 0.08, 0.0), 14, _box(Vector3(0.03, 0.03, 0.03)), [Color("fbfbf6"), Color("e8e8e0")], Vector2(0.8, 1.7),
					{"spread": 80.0, "lifetime": 0.7, "spin": 300.0}))
	_decal(Color(0.55, 0.3, 0.12, 0.25), 0.3, 8, 0, 0.12, Vector3.ZERO, false, false)


func _splat_clog() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.14, 1.4)
	var stomp := create_tween()
	for k in 3:
		stomp.tween_property(_proj, "position:y", 0.5, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		stomp.tween_property(_proj, "position:y", 0.14, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		stomp.tween_property(_proj, "scale", Vector3(1.6, 1.1, 1.6), 0.05)
		stomp.tween_property(_proj, "scale", Vector3.ONE * 1.4, 0.1)
	var petals := [Color("e8243a"), Color("ffd23f"), Color("ff7ab0"), Color("fbfaf6")]
	for k in 3:
		var when := 0.24 + k * 0.38
		get_tree().create_timer(when).timeout.connect(func() -> void:
			if is_inside_tree():
				_particles(target_local + Vector3(0.0, 0.15, 0.0), 14, _petal_mesh(), petals, Vector2(1.0, 2.0), {"gravity": Vector3(0.0, -2.0, 0.0), "lifetime": 1.0, "spin": 260.0, "spread": 80.0})
				var ring := _mesh_node(_torus(0.22, 0.26), _flat(Color(1.0, 0.85, 0.3, 0.8), 3))
				ring.position = target_local + Vector3(0.0, 0.05, 0.0)
				ring.scale = Vector3.ONE * 0.5
				add_child(ring)
				var mat: StandardMaterial3D = ring.material_override
				var wave := create_tween()
				wave.tween_property(ring, "scale", Vector3(2.6, 1.0, 2.6), 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				wave.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
				wave.tween_callback(ring.queue_free))


## Hurley whack: the ball lands, a hurley swings in from the side and whacks it rolling away.
func _splat_hurley() -> void:
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	_rest_projectile(Basis.IDENTITY, 0.16, 1.4)
	var pivot := Node3D.new()
	pivot.position = target_local + Vector3(side * 0.55, 1.05, 0.0)
	add_child(pivot)
	_keep.append(pivot)
	var stick := Node3D.new()
	pivot.add_child(stick)
	_part(stick, _cyl(0.025, 0.03, 0.62), Color("d8b07a"), Vector3(0.0, -0.31, 0.0), Vector3.ZERO, Vector3.ONE, 1.08, 0.4)
	_part(stick, _box(Vector3(0.05, 0.08, 0.04)), Color("1f7a4a"), Vector3(0.0, -0.05, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.4)
	_part(stick, _sphere(0.12), Color("d8b07a"), Vector3(-side * 0.06, -0.72, 0.0), Vector3.ZERO, Vector3(1.4, 0.95, 0.35), 1.06, 0.4)
	_part(stick, _box(Vector3(0.26, 0.03, 0.05)), Color("c8402a"), Vector3(-side * 0.06, -0.66, 0.0), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
	pivot.rotation.z = side * 1.1
	_pop_up(pivot, 0.0)
	var swing := create_tween()
	swing.tween_interval(0.2)
	swing.tween_property(pivot, "rotation:z", -side * 0.7, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	swing.tween_property(pivot, "rotation:z", -side * 0.45, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var away := target_local + Vector3(-side * 1.2, 0.16, _rng.randf_range(-0.3, 0.3))
	var roll := create_tween()
	roll.tween_interval(0.33)
	roll.tween_property(_proj, "position:x", away.x, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	roll.parallel().tween_property(_proj, "position:z", away.z, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	roll.parallel().tween_property(_proj, "rotation:z", side * TAU * 1.5, 0.45)
	get_tree().create_timer(0.34).timeout.connect(func() -> void:
		if is_inside_tree():
			_particles(target_local + Vector3(0.0, 0.2, 0.0), 16, _star_mesh(0.06), [Color("ffffff"), Color("ffd23f")], Vector2(1.0, 2.2), {"spin": 360.0, "lifetime": 0.7})
			_particles(target_local + Vector3(0.0, 0.08, 0.0), 12, _circle_mesh(0.03), [Color("5aa84a"), Color("8ac85a"), Color("a88a5a")], Vector2(0.8, 1.6), {"spread": 75.0}))


## Simit: the ring lands on its edge and settles like a dropped coin, leaning lower and whirling round
## faster and faster until it lies flat, scattering sesame.
func _splat_simit() -> void:
	_keep.append(_proj)
	var size := 1.5
	var start := _rng.randf() * TAU
	var settle := func(u: float) -> void:
		if not is_instance_valid(_proj):
			return
		var lean := 1.2 * pow(1.0 - u, 1.3)
		var turn := start + TAU * 3.0 * pow(u, 1.6)
		var lift := 0.2 * size * sin(lean) + lerpf(0.091, 0.07, sin(lean)) * size
		_proj.transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3.ONE * size), target_local + Vector3(0.0, lift, 0.0))
	settle.call(0.0)
	var t := create_tween()
	t.tween_method(settle, 0.0, 1.0, 1.5)
	t.tween_property(_proj, "scale", Vector3(size * 1.12, size * 0.8, size * 1.12), 0.06)
	t.tween_property(_proj, "scale", Vector3.ONE * size, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_particles(target_local + Vector3(0.0, 0.15, 0.0), 20, _box(Vector3(0.025, 0.01, 0.014)), [Color("f6e6b8"), Color("e8d090")], Vector2(0.8, 1.6), {"spread": 80.0, "spin": 400.0, "lifetime": 0.8})
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if is_inside_tree():
			_particles(target_local + Vector3(0.0, 0.08, 0.0), 16, _box(Vector3(0.025, 0.01, 0.014)), [Color("f6e6b8"), Color("e8d090")], Vector2(0.6, 1.2), {"spread": 85.0, "spin": 400.0, "lifetime": 0.7}))
	_dots(Color("f6e6b8"), 14, 0.42, Vector2(0.012, 0.022))


## Yarn bomb: the ball bounces, then rolls away across their side unwinding a woven stripe behind it,
## and pops out pompoms in the market colours.
func _splat_yarn() -> void:
	_rest_projectile(Basis.IDENTITY, 0.27, 1.3)
	var ang := _rng.randf() * TAU
	var dir := Vector3(cos(ang), 0.0, sin(ang))
	var side := Vector3(-dir.z, 0.0, dir.x)
	var end := target_local + dir * 1.3
	var roll := create_tween()
	roll.tween_interval(0.3)
	roll.tween_property(_proj, "position", end + Vector3(0.0, 0.25, 0.0), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	roll.parallel().tween_property(_proj, "scale", Vector3.ONE * 1.05, 1.0)
	var spin := create_tween()
	spin.tween_interval(0.3)
	spin.tween_property(_proj, "rotation", _proj.rotation + side * 6.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# The unwound yarn: a woven stripe laid down behind the ball as it goes.
	var colours := [Color("c8306a"), Color("f2b42a"), Color("1a8a8a"), Color("f2b42a")]
	for k in 12:
		var u := (k + 0.5) / 12.0
		var at := target_local + dir * (1.3 * u) + side * 0.06 * sin(u * 9.0)
		var seg := Node3D.new()
		seg.position = at + Vector3(0.0, 0.03, 0.0)
		seg.rotation.y = atan2(dir.x, dir.z)
		add_child(seg)
		_keep.append(seg)
		_part(seg, _box(Vector3(0.14, 0.02, 0.13)), colours[k % colours.size()], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.12, 0.3)
		_pop_up(seg, 0.3 + u * 0.85)
	get_tree().create_timer(1.3).timeout.connect(func() -> void:
		if is_inside_tree():
			_particles(end + Vector3(0.0, 0.25, 0.0), 18, _circle_mesh(0.05), [Color("c8306a"), Color("f2b42a"), Color("1a8a8a"), Color("f07a2a")], Vector2(1.0, 2.2), {"spread": 75.0}))
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 12, _circle_mesh(0.04), [Color("c8306a"), Color("f2b42a")], Vector2(0.8, 1.6), {"spread": 70.0})


## An empanada: a puffy golden half-moon pastry with a twisted, crimped edge, lying flat.
func _empanada(root: Node3D) -> void:
	var pie := Node3D.new()
	pie.rotation.x = -PI * 0.5
	root.add_child(pie)
	var moon := PackedVector2Array()
	for k in 17:
		var ang := PI * k / 16.0
		moon.append(Vector2(cos(ang) * 0.24, sin(ang) * 0.17 - 0.06))
	_part(pie, InsigniaFactory.beveled_prism(moon, 0.11, 0.045, 0.0, true), Color("dca05a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.06, 0.5)
	for k in 13:
		var ang := PI * (k + 0.5) / 13.0
		_part(pie, _sphere(0.03), Color("c07a34"), Vector3(cos(ang) * 0.235, sin(ang) * 0.165 - 0.06, 0.0), Vector3(0.0, 0.0, ang + 0.6), Vector3(1.5, 0.75, 1.1), 1.1, 0.5)
	_part(pie, _sphere(0.07), Color("f2c880"), Vector3(-0.04, 0.0, 0.05), Vector3.ZERO, Vector3(1.4, 0.7, 0.2), 0.0, 0.8)


## Empanada: it bounces twice, lets off a puff of steam and scatters crumbs.
func _splat_empanada() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.08, 1.6)
	var bounce := create_tween()
	bounce.tween_interval(0.3)
	for k in 2:
		bounce.tween_property(_proj, "position:y", 0.34 - k * 0.14, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		bounce.tween_property(_proj, "position:y", 0.08, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		bounce.tween_property(_proj, "scale", Vector3(1.8, 1.3, 1.8), 0.05)
		bounce.tween_property(_proj, "scale", Vector3.ONE * 1.6, 0.1)
	for k in 3:
		get_tree().create_timer(0.85 + k * 0.25).timeout.connect(func() -> void:
			if is_inside_tree():
				_particles(target_local + Vector3(0.0, 0.2, 0.0), 5, _circle_mesh(0.07), [Color(1.0, 1.0, 1.0, 0.75)], Vector2(0.3, 0.6),
					{"gravity": Vector3(0.0, 0.7, 0.0), "spread": 20.0, "lifetime": 1.0, "explosiveness": 0.4}))
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 16, _circle_mesh(0.03), [Color("f0c070"), Color("d8964a"), Color("fbf0d8")], Vector2(0.8, 1.8), {"spread": 80.0, "lifetime": 0.8})
	_dots(Color("e8b060"), 12, 0.38, Vector2(0.012, 0.024))


## Fastball: a catcher's mitt pops up on their side and snaps the ball out of the air.
func _splat_fastball() -> void:
	var mitt := Node3D.new()
	mitt.position = target_local + Vector3(0.0, 0.34, 0.0)
	mitt.rotation.y = _victim_facing()
	add_child(mitt)
	_keep.append(mitt)
	var leather := Color("a8642a")
	_part(mitt, _sphere(0.26), leather, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.05, 0.45), 1.06, 0.5)
	_part(mitt, _sphere(0.17), Color("c8844a"), Vector3(0.0, -0.02, 0.07), Vector3.ZERO, Vector3(1.0, 1.0, 0.35), 0.0, 0.4)
	for k in 4:
		_part(mitt, _capsule(0.055, 0.22), leather, Vector3(-0.15 + k * 0.1, 0.27, -0.01), Vector3(0.0, 0.0, (k - 1.5) * -0.12), Vector3(1.0, 1.0, 0.7), 1.08, 0.5)
	_part(mitt, _capsule(0.06, 0.24), leather, Vector3(0.27, 0.0, 0.0), Vector3(0.0, 0.0, -0.9), Vector3(1.0, 1.0, 0.7), 1.08, 0.5)
	_part(mitt, _box(Vector3(0.22, 0.06, 0.06)), Color("6a3a1a"), Vector3(0.0, -0.27, 0.0), Vector3.ZERO, Vector3.ONE, 1.1, 0.4)
	for k in 5:
		_part(mitt, _box(Vector3(0.02, 0.06, 0.02)), Color("e8d0a0"), Vector3(-0.15 + k * 0.1, 0.13, 0.05), Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
	_pop_up(mitt, 0.0, Vector3.ONE * 1.15)
	_keep.append(_proj)
	var pocket := Vector3(sin(mitt.rotation.y), 0.0, cos(mitt.rotation.y))
	_proj.position = target_local + Vector3(0.0, 0.32, 0.0) + pocket * 0.12
	_proj.scale = Vector3.ONE * 1.25
	var snap := create_tween()
	snap.tween_interval(0.18)
	snap.tween_property(mitt, "scale", Vector3(1.3, 0.95, 1.15), 0.06)
	snap.tween_property(mitt, "scale", Vector3.ONE * 1.15, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	snap.parallel().tween_property(_proj, "position", target_local + Vector3(0.0, 0.3, 0.0) + pocket * 0.1, 0.14)
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 16, _circle_mesh(0.05), [Color("d8c0a0"), Color("c8ac88"), Color("e8d8c0")], Vector2(0.6, 1.4), {"spread": 85.0, "lifetime": 0.8, "gravity": Vector3(0.0, -2.0, 0.0)})
	_particles(target_local + Vector3(0.0, 0.5, 0.0), 10, _star_mesh(0.06), [Color("ffffff"), Color("ffd23f")], Vector2(1.0, 2.0), {"spin": 360.0, "lifetime": 0.7})


## Slapshot: the puck slides away across their side, spinning, scraping a white streak of ice.
func _splat_slapshot() -> void:
	_rest_projectile(Basis.IDENTITY, 0.06, 1.4)
	var ang := _rng.randf() * TAU
	var dir := Vector3(cos(ang), 0.0, sin(ang))
	var end := target_local + dir * 1.4
	var slide := create_tween()
	slide.tween_interval(0.3)
	slide.tween_property(_proj, "position", end + Vector3(0.0, 0.06, 0.0), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	slide.parallel().tween_property(_proj, "rotation:y", _proj.rotation.y + TAU * 2.5, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for k in 10:
		var u := (k + 0.5) / 10.0
		var mark := _mesh_node(_box(Vector3(0.2, 0.004, 0.15)), _flat(Color(0.94, 0.98, 1.0, 0.9 - u * 0.4), 3))
		mark.position = target_local + dir * (1.4 * u) + Vector3(0.0, DECAL_Y + 0.004, 0.0)
		mark.rotation.y = atan2(dir.x, dir.z)
		add_child(mark)
		_keep.append(mark)
		mark.scale = Vector3.ONE * 0.01
		var show := create_tween()
		show.tween_interval(0.3 + u * 0.55)
		show.tween_property(mark, "scale", Vector3.ONE, 0.08)
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 14, _box(Vector3(0.04, 0.04, 0.04)), [Color("eaf6ff"), Color("ffffff"), Color("bfe3ff")], Vector2(0.8, 1.8), {"spread": 80.0, "spin": 300.0, "lifetime": 0.7})
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if is_inside_tree():
			_particles(end + Vector3(0.0, 0.1, 0.0), 16, _box(Vector3(0.035, 0.035, 0.035)), [Color("eaf6ff"), Color("ffffff"), Color("bfe3ff")], Vector2(0.8, 1.6), {"spread": 70.0, "spin": 300.0, "lifetime": 0.7}))


## Coconut: it cracks in two and the white-lined halves rock apart in a splash of coconut water.
func _splat_coconut() -> void:
	var at := target_local + Vector3(0.0, 0.2, 0.0)
	_proj.position = at
	_keep.append(_proj)
	var squash := create_tween()
	squash.tween_property(_proj, "scale", Vector3(1.6, 1.0, 1.6), 0.06)
	squash.tween_property(_proj, "scale", Vector3.ONE * 1.4, 0.08)
	squash.tween_callback(func() -> void:
		if is_instance_valid(_proj):
			_proj.visible = false)
	var spin := _rng.randf() * TAU
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = at
		half.rotation.y = spin
		add_child(half)
		_keep.append(half)
		var shell := SphereMesh.new()
		shell.radius = 0.18
		shell.height = 0.36
		shell.radial_segments = 16
		shell.rings = 8
		shell.is_hemisphere = true
		var cup := Node3D.new()
		cup.rotation.z = side * PI * 0.5
		half.add_child(cup)
		_part(cup, shell, Color("6a4a2a"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 1.07, 0.3)
		_part(cup, _cyl(0.17, 0.17, 0.02), Color("fbf8f0"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.3)
		_part(cup, _cyl(0.1, 0.1, 0.022), Color("e8f0d8"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 0.0, 0.5)
		half.scale = Vector3.ONE * 0.01
		var open := create_tween()
		open.tween_interval(0.14)
		open.tween_property(half, "scale", Vector3.ONE * 1.4, 0.06)
		open.tween_property(half, "position", at + Basis(Vector3.UP, spin) * Vector3(side * 0.22, -0.02, 0.0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		open.parallel().tween_property(cup, "rotation:z", side * PI * 0.62, 0.25)
		for k in 3:
			open.tween_property(cup, "rotation:z", side * (PI * 0.5 + (0.18 if k % 2 == 0 else -0.08)), 0.18).set_trans(Tween.TRANS_SINE)
	_decal(Color(0.85, 0.95, 1.0, 0.75), 0.36, 9, 6, 0.2, Vector3.ZERO, true, true)
	_particles(target_local + Vector3(0.0, 0.25, 0.0), 22, _drop_mesh(), [Color("e8f8ff"), Color("bfe8ff"), Color("ffffff")], Vector2(1.0, 2.2), {"spread": 75.0})


## Sausage sizzle: it slaps down and sizzles in little puffs of smoke, sauce spattering about.
func _splat_sizzle() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.06, 1.5)
	_decal(Color(0.85, 0.15, 0.15, 0.85), 0.3, 8, 7, 0.22, Vector3(0.1, 0.0, 0.08), true, true)
	var sizzle := create_tween()
	sizzle.tween_interval(0.3)
	for k in 6:
		sizzle.tween_property(_proj, "position:y", 0.09, 0.05)
		sizzle.tween_property(_proj, "position:y", 0.06, 0.05)
	for k in 4:
		get_tree().create_timer(0.3 + k * 0.32).timeout.connect(func() -> void:
			if is_inside_tree():
				_particles(target_local + Vector3(_rng.randf_range(-0.1, 0.1), 0.2, _rng.randf_range(-0.1, 0.1)), 4, _circle_mesh(0.06), [Color(0.72, 0.7, 0.68, 0.7), Color(0.85, 0.84, 0.82, 0.6)], Vector2(0.3, 0.5),
					{"gravity": Vector3(0.0, 0.6, 0.0), "spread": 20.0, "lifetime": 1.0, "explosiveness": 0.5}))
	_particles(target_local + Vector3(0.0, 0.15, 0.0), 14, _circle_mesh(0.03), [Color("d8202a"), Color("e8b860"), Color("ffd890")], Vector2(0.8, 1.6), {"spread": 80.0, "lifetime": 0.7})


## Gumboot: it lands with a squelch in a splat of mud and flops over onto its side.
func _splat_gumboot() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.25, 1.4)
	_decal(Color("6a5040"), 0.42, 9, 7, 0.22)
	_dots(Color("4a3428"), 10, 0.45, Vector2(0.02, 0.04))
	var flop := create_tween()
	flop.tween_interval(0.3)
	flop.tween_property(_proj, "position:y", 0.45, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flop.parallel().tween_property(_proj, "rotation:x", 0.8, 0.12)
	flop.tween_property(_proj, "position:y", 0.2, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	flop.parallel().tween_property(_proj, "rotation:x", PI * 0.5, 0.16)
	_particles(target_local + Vector3(0.0, 0.12, 0.0), 18, _circle_mesh(0.05), [Color("6a5040"), Color("4a3428"), Color("8a7060")], Vector2(1.0, 2.0), {"spread": 75.0})


## Pineapple: it plonks down, wobbles on its base and splashes juice while its leaves fly off.
func _splat_pineapple() -> void:
	_rest_projectile(Basis.IDENTITY, 0.22, 1.4)
	var wobble := create_tween()
	wobble.tween_interval(0.3)
	for k in 4:
		wobble.tween_property(_proj, "rotation:z", 0.25 * (1.0 if k % 2 == 0 else -1.0) * (1.0 - k * 0.2), 0.13).set_trans(Tween.TRANS_SINE)
	wobble.tween_property(_proj, "rotation:z", 0.0, 0.12)
	_decal(Color(0.98, 0.88, 0.45, 0.8), 0.34, 9, 7, 0.2, Vector3.ZERO, true, true)
	_particles(target_local + Vector3(0.0, 0.55, 0.0), 12, _leaf_bit(), [Color("3a8a3a"), Color("5aaa44")], Vector2(1.0, 2.0), {"spin": 360.0, "spread": 70.0, "lifetime": 1.1})
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 18, _drop_mesh(), [Color("fbe070"), Color("f8d040"), Color("fff4c0")], Vector2(1.0, 2.0), {"spread": 75.0})


static func _leaf_bit() -> ArrayMesh:
	return _flat_mesh("pineapple_leaf", PackedVector2Array([Vector2(0.0, 0.08), Vector2(0.018, 0.0), Vector2(0.0, -0.05), Vector2(-0.018, 0.0)]))


## Tagine: it lands, its lid pops off spinning in a puff of steam, and olives and lemon fly out.
func _splat_tagine() -> void:
	_rest_projectile(Basis.IDENTITY, 0.2, 1.4)
	var lid: Node3D = _proj.get_node_or_null("Lid")
	if lid != null:
		var pop := create_tween()
		pop.tween_interval(0.32)
		pop.tween_property(lid, "position", Vector3(0.12, 0.34, 0.0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		pop.parallel().tween_property(lid, "rotation:z", -0.9, 0.22)
		pop.tween_property(lid, "position", Vector3(0.16, 0.0, 0.05), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		pop.parallel().tween_property(lid, "rotation:z", -1.3, 0.2)
	_decal(Color(0.85, 0.45, 0.2, 0.8), 0.32, 9, 6, 0.2, Vector3.ZERO, true, true)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_inside_tree():
			_particles(target_local + Vector3(0.0, 0.3, 0.0), 8, _circle_mesh(0.08), [Color(1.0, 1.0, 1.0, 0.75), Color(0.95, 0.95, 0.95, 0.6)], Vector2(0.4, 0.8),
				{"gravity": Vector3(0.0, 0.8, 0.0), "spread": 25.0, "lifetime": 1.1, "explosiveness": 0.6})
			_particles(target_local + Vector3(0.0, 0.25, 0.0), 14, _sphere(0.035), [Color("4a5a2a"), Color("2a2420"), Color("f6d040")], Vector2(1.0, 2.0), {"spread": 70.0, "lifetime": 0.9}))
	_dots(Color("e0a040"), 10, 0.36, Vector2(0.012, 0.022))


## Ostrich egg: it thumps down, wobbles, cracks open and a fluffy chick pops its head out.
func _splat_ostrich_egg() -> void:
	_rest_projectile(Basis.IDENTITY, 0.33, 1.35)
	var wobble := create_tween()
	wobble.tween_interval(0.3)
	for k in 3:
		wobble.tween_property(_proj, "rotation:z", 0.2 * (1.0 if k % 2 == 0 else -1.0), 0.1).set_trans(Tween.TRANS_SINE)
	wobble.tween_property(_proj, "rotation:z", 0.0, 0.08)
	wobble.tween_callback(func() -> void:
		if is_instance_valid(_proj):
			_proj.visible = false)
	# The bottom of the shell stays, the chick pops up out of it.
	var nest := Node3D.new()
	nest.position = target_local + Vector3(0.0, 0.0, 0.0)
	nest.rotation.y = _victim_facing()
	add_child(nest)
	_keep.append(nest)
	var cup := SphereMesh.new()
	cup.radius = 0.27
	cup.height = 0.54
	cup.radial_segments = 16
	cup.rings = 8
	cup.is_hemisphere = true
	_part(nest, cup, Color("f6ecd8"), Vector3(0.0, 0.28, 0.0), Vector3(PI, 0.0, 0.0), Vector3(1.0, 1.0, 1.0), 1.05, 0.5)
	for k in 7:
		var ang := TAU * k / 7.0
		_part(nest, _cyl(0.0, 0.06, 0.1), Color("f6ecd8"), Vector3(cos(ang) * 0.24, 0.29, sin(ang) * 0.24), Vector3.ZERO, Vector3.ONE, 1.12, 0.4)
	var chick := Node3D.new()
	chick.position = Vector3(0.0, 0.3, 0.0)
	nest.add_child(chick)
	_part(chick, _sphere(0.17), Color("9a8a78"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.9, 1.0), 1.08, 0.2)
	for k in 8:
		var ang := TAU * k / 8.0
		_part(chick, _cyl(0.0, 0.035, 0.1), Color("6a5a4a"), Vector3(cos(ang) * 0.12, 0.08, sin(ang) * 0.12), Vector3(sin(ang) * 0.9, 0.0, -cos(ang) * 0.9), Vector3.ONE, 0.0, 0.2)
	_part(chick, _cyl(0.04, 0.05, 0.22), Color("c8b8a0"), Vector3(0.0, 0.2, 0.04), Vector3(0.2, 0.0, 0.0), Vector3.ONE, 1.1, 0.3)
	_part(chick, _sphere(0.08), Color("c8b8a0"), Vector3(0.0, 0.33, 0.08), Vector3.ZERO, Vector3.ONE, 1.1, 0.3)
	_part(chick, _cyl(0.0, 0.03, 0.08), Color("e8a040"), Vector3(0.0, 0.32, 0.18), Vector3(PI / 2.0, 0.0, 0.0), Vector3(1.4, 1.0, 0.7), 1.12, 0.5)
	for side: float in [-1.0, 1.0]:
		_part(chick, _sphere(0.022), Color("1d1736"), Vector3(side * 0.05, 0.35, 0.14), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
	_pop_up(nest, 0.62, Vector3.ONE * 1.1)
	var peek := create_tween()
	peek.tween_interval(0.85)
	for k in 3:
		peek.tween_property(chick, "rotation:y", 0.5 * (1.0 if k % 2 == 0 else -1.0), 0.18).set_trans(Tween.TRANS_SINE)
	peek.tween_property(chick, "rotation:y", 0.0, 0.15)
	get_tree().create_timer(0.62).timeout.connect(func() -> void:
		if is_inside_tree():
			_particles(target_local + Vector3(0.0, 0.45, 0.0), 14, _shard_mesh(), [Color("f6ecd8"), Color("e8dcc0")], Vector2(1.0, 2.0), {"spin": 500.0, "spread": 70.0, "lifetime": 0.9})
			_particles(target_local + Vector3(0.0, 0.4, 0.0), 10, _circle_mesh(0.03), [Color("9a8a78"), Color("c8b8a0")], Vector2(0.4, 1.0), {"spread": 80.0, "lifetime": 1.0, "gravity": Vector3(0.0, -1.5, 0.0)}))


## Jollof: the pot thumps down and hot orange rice and plantain slices fly out in a splash.
func _splat_jollof() -> void:
	_rest_projectile(Basis.IDENTITY, 0.14, 1.4)
	var thump := create_tween()
	thump.tween_property(_proj, "scale", Vector3(1.7, 1.1, 1.7), 0.06)
	thump.tween_property(_proj, "scale", Vector3.ONE * 1.4, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_decal(Color(0.88, 0.38, 0.16, 0.9), 0.42, 10, 9, 0.22, Vector3.ZERO, true, true)
	_dots(Color("f6a050"), 26, 0.45, Vector2(0.01, 0.018))
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 30, _capsule(0.012, 0.04), [Color("f07a3a"), Color("e0602a"), Color("d84a1a")], Vector2(1.2, 2.4), {"spread": 75.0, "spin": 400.0, "lifetime": 0.9})
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 8, _cyl(0.04, 0.04, 0.015), [Color("e89a2a"), Color("f0b040")], Vector2(1.0, 2.0), {"spread": 70.0, "spin": 300.0, "lifetime": 1.0})
	_particles(target_local + Vector3(0.0, 0.35, 0.0), 6, _circle_mesh(0.08), [Color(1.0, 1.0, 1.0, 0.7)], Vector2(0.3, 0.6), {"gravity": Vector3(0.0, 0.8, 0.0), "spread": 25.0, "lifetime": 1.1, "explosiveness": 0.5})


## Stadium horn: it lands, rears up bell-first and blasts rings of sound and confetti.
func _splat_stadium_horn() -> void:
	_rest_projectile(Basis(Vector3.UP, _victim_facing() + PI), 0.12, 1.4)
	var rear := create_tween()
	rear.tween_interval(0.25)
	rear.tween_property(_proj, "rotation:x", -0.5, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 3:
		rear.tween_property(_proj, "scale", Vector3(1.4, 1.4, 1.6), 0.08)
		rear.tween_property(_proj, "scale", Vector3.ONE * 1.4, 0.16)
	var bell := Basis(Vector3.UP, _victim_facing() + PI) * Vector3(0.0, 0.0, 0.55)
	for k in 3:
		get_tree().create_timer(0.42 + k * 0.24).timeout.connect(func() -> void:
			if is_inside_tree():
				_ripple(target_local + bell + Vector3(0.0, 0.05, 0.0), Color(1.0, 0.95, 0.5, 0.8), 0.0, 1.2)
				_particles(target_local + bell + Vector3(0.0, 0.35, 0.0), 10, _confetti_mesh(), [Color("f6d020"), Color("2aa860"), Color("e8343a"), Color("2a6ad8"), Color("ffffff")], Vector2(1.2, 2.2), {"spin": 500.0, "spread": 60.0, "lifetime": 1.0}))


## Cocoa pod: it lands, cracks along its length and the two halves rock apart showing white pulp and
## beans, more beans bouncing out.
func _splat_cocoa() -> void:
	var at := target_local + Vector3(0.0, 0.2, 0.0)
	_proj.position = at
	_proj.basis = Basis(Vector3.UP, _rng.randf() * TAU)
	_keep.append(_proj)
	var squash := create_tween()
	squash.tween_property(_proj, "scale", Vector3(1.6, 1.1, 1.6), 0.06)
	squash.tween_property(_proj, "scale", Vector3.ONE * 1.4, 0.08)
	squash.tween_callback(func() -> void:
		if is_instance_valid(_proj):
			_proj.visible = false)
	var spin := _proj.rotation.y
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = at
		half.rotation.y = spin
		add_child(half)
		_keep.append(half)
		var shell := SphereMesh.new()
		shell.radius = 0.15
		shell.height = 0.3
		shell.radial_segments = 16
		shell.rings = 8
		shell.is_hemisphere = true
		var cup := Node3D.new()
		cup.rotation.z = side * PI * 0.5
		half.add_child(cup)
		_part(cup, shell, Color("f2b420"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.9), 1.07, 0.4)
		_part(cup, _cyl(0.14, 0.14, 0.02), Color("fbf6ea"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.9), 0.0, 0.3)
		for k in 5:
			_part(cup, _sphere(0.035), Color("6a3a22"), Vector3(0.0, 0.015, -0.2 + k * 0.1), Vector3.ZERO, Vector3(1.0, 0.6, 1.4), 1.1, 0.4)
		half.scale = Vector3.ONE * 0.01
		var open := create_tween()
		open.tween_interval(0.14)
		open.tween_property(half, "scale", Vector3.ONE * 1.4, 0.06)
		open.tween_property(half, "position", at + Basis(Vector3.UP, spin) * Vector3(side * 0.24, -0.04, 0.0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		open.parallel().tween_property(cup, "rotation:z", side * PI * 0.62, 0.25)
		for k in 3:
			open.tween_property(cup, "rotation:z", side * (PI * 0.5 + (0.18 if k % 2 == 0 else -0.08)), 0.18).set_trans(Tween.TRANS_SINE)
	_particles(target_local + Vector3(0.0, 0.25, 0.0), 16, _sphere(0.03), [Color("6a3a22"), Color("8a4a2a"), Color("4a2a18")], Vector2(1.0, 2.2), {"spread": 75.0, "lifetime": 1.0})
	_dots(Color("fbf6ea"), 10, 0.34, Vector2(0.014, 0.024))


## Injera: it flops down over their side like a blanket and wobbles while stew splashes out.
func _splat_injera() -> void:
	_rest_projectile(Basis(Vector3.UP, _rng.randf() * TAU), 0.06, 1.6)
	var flop := create_tween()
	flop.tween_property(_proj, "scale", Vector3(1.9, 1.0, 1.9), 0.08)
	flop.tween_property(_proj, "scale", Vector3.ONE * 1.6, 0.12)
	for k in 4:
		flop.tween_property(_proj, "rotation:x", 0.12 * (1.0 if k % 2 == 0 else -1.0) * (1.0 - k * 0.2), 0.14).set_trans(Tween.TRANS_SINE)
		flop.parallel().tween_property(_proj, "rotation:z", 0.1 * (1.0 if k % 2 == 1 else -1.0) * (1.0 - k * 0.2), 0.14).set_trans(Tween.TRANS_SINE)
	flop.tween_property(_proj, "rotation", Vector3(0.0, _proj.rotation.y, 0.0), 0.1)
	_decal(Color(0.66, 0.2, 0.12, 0.85), 0.26, 8, 8, 0.24, Vector3(0.28, 0.0, 0.1), true, true)
	_decal(Color(0.9, 0.66, 0.2, 0.85), 0.2, 7, 6, 0.24, Vector3(-0.3, 0.0, -0.12), true, true)
	_particles(target_local + Vector3(0.0, 0.2, 0.0), 16, _sphere(0.03), [Color("a8301e"), Color("e8a830"), Color("4a8a3a")], Vector2(1.0, 2.0), {"spread": 70.0, "lifetime": 0.9})
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 10, _circle_mesh(0.06), [Color(0.95, 0.9, 0.82, 0.8)], Vector2(0.5, 1.0), {"spread": 85.0, "lifetime": 0.6, "gravity": Vector3(0.0, -1.0, 0.0)})


## Chameleon: it lands, flashes through colours one after another, then zaps its tongue out and
## reels it back in.
func _splat_chameleon() -> void:
	_rest_projectile(Basis(Vector3.UP, _victim_facing()), 0.18, 1.4)
	var skin: MeshInstance3D = _proj.get_node_or_null("Skin")
	if skin != null:
		var mat := skin.material_override as StandardMaterial3D
		if mat != null:
			mat = mat.duplicate()
			skin.material_override = mat
			var head: MeshInstance3D = _proj.get_node_or_null("Head")
			if head != null:
				head.material_override = mat
			var flash := create_tween()
			flash.tween_interval(0.25)
			for col: Color in [Color("f08a2a"), Color("2ab8b0"), Color("e8c830"), Color("d84a8a"), Color("3aa860")]:
				flash.tween_property(mat, "albedo_color", col, 0.16)
	var tongue := Node3D.new()
	tongue.position = target_local + Basis(Vector3.UP, _victim_facing()) * Vector3(0.0, 0.26, 0.5)
	tongue.rotation.y = _victim_facing()
	add_child(tongue)
	_keep.append(tongue)
	_part(tongue, _cyl(0.02, 0.02, 1.0), Color("f08aa8"), Vector3(0.0, 0.0, 0.5), Vector3(PI / 2.0, 0.0, 0.0), Vector3.ONE, 1.15, 0.4)
	_part(tongue, _sphere(0.06), Color("f06a90"), Vector3(0.0, 0.0, 1.0), Vector3.ZERO, Vector3.ONE, 1.12, 0.5)
	tongue.scale = Vector3(1.0, 1.0, 0.01)
	var zap := create_tween()
	zap.tween_interval(1.1)
	zap.tween_property(tongue, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	zap.tween_interval(0.12)
	zap.tween_property(tongue, "scale", Vector3(1.0, 1.0, 0.01), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_inside_tree():
			_particles(tongue.position + Basis(Vector3.UP, _victim_facing()) * Vector3(0.0, 0.0, 1.0), 10, _star_mesh(0.05), [Color("ffffff"), Color("8af0b0")], Vector2(1.0, 1.8), {"spin": 360.0, "lifetime": 0.6}))
	_particles(target_local + Vector3(0.0, 0.1, 0.0), 12, _leaf_bit(), [Color("3aa860"), Color("5ab848")], Vector2(0.6, 1.4), {"spin": 300.0, "spread": 75.0, "lifetime": 0.9})


## Falcon: it swoops down, lands flapping in a flurry of feathers, then takes off again.
func _splat_falcon() -> void:
	_rest_projectile(Basis(Vector3.UP, _victim_facing()), 0.22, 1.5)
	var wings: Array[Node3D] = []
	for k in 2:
		var wing: Node3D = _proj.get_node_or_null("Wing%d" % k)
		if wing != null:
			wings.append(wing)
	for k in wings.size():
		var side := -1.0 if k == 0 else 1.0
		var flap := create_tween()
		for n in 6:
			flap.tween_property(wings[k], "rotation:z", side * 0.8, 0.09)
			flap.tween_property(wings[k], "rotation:z", -side * 0.3, 0.09)
		flap.tween_property(wings[k], "rotation:z", 0.0, 0.1)
	var away := create_tween()
	away.tween_interval(1.3)
	away.tween_property(_proj, "position", target_local + Vector3(0.0, 2.6, 0.0) + Basis(Vector3.UP, _victim_facing()) * Vector3(0.0, 0.0, 1.4), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	away.parallel().tween_property(_proj, "scale", Vector3.ONE * 0.6, 0.7)
	_particles(target_local + Vector3(0.0, 0.3, 0.0), 16, _feather_mesh(), [Color("8a6a4a"), Color("f2e6d0"), Color("6a4a30")], Vector2(1.0, 2.0), {"spin": 300.0, "spread": 80.0, "lifetime": 1.3, "gravity": Vector3(0.0, -2.0, 0.0)})
	_particles(target_local + Vector3(0.0, 0.05, 0.0), 12, _circle_mesh(0.05), [Color(0.9, 0.8, 0.6, 0.7)], Vector2(0.5, 1.0), {"spread": 85.0, "lifetime": 0.6})
