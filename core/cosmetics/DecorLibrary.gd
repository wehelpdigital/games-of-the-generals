class_name DecorLibrary
extends RefCounted
## Table decors: things a player sets out on the table around their side of the board (lamps,
## mugs, books, plants, toys, a field radio, a sari-sari store...). Unlike toppers they aren't
## bolted to the board: each stands on the ground beside it, in one of two ZONES left and right of
## the player's half, kept clear of the board, its toppers, the camera's line of sight to the
## player's pieces and the arena's own props (Arena3D.keep_out()). Up to MAX_ITEMS a player; the
## opponent sees them too, on the far side.
##
## A loadout's `decors` value is {items: [{slug, zone, u, v}]}: u runs across the zone from the
## board outward and v along it from the middle line back, both 0 to 1. A place that clashes (an
## arena prop, another decor) settles to the nearest free one, or the decor stays away.
##
## Every item is built from primitives (ShapeKit, through ToppersLibrary.build) in flat toon colours
## with an ink outline, baked once and shared; moving parts carry an "anim" meta (Toppers3D.pose).

const MAX_ITEMS := 6
const SCALE := 2.0  ## Items are modelled small and stood up at this scale.
const GAP := 0.12  ## Least space between two decors' footprints.
## Where decors stand, in white's frame (x across, y = z toward white's camera): beside the board,
## past the toppers' pedestals and outside the camera's view of white's pieces.
const ZONES := {
	"L": Rect2(Vector2(-11.0, 0.9), Vector2(4.3, 7.8)),
	"R": Rect2(Vector2(6.7, 0.9), Vector2(4.3, 7.8)),
}
## Where new decors go first: [zone, u, v].
const FIRST_PLACES := [["L", 0.2, 0.45], ["R", 0.2, 0.45], ["L", 0.25, 0.8], ["R", 0.25, 0.8],
	["L", 0.6, 0.25], ["R", 0.6, 0.25], ["L", 0.65, 0.65], ["R", 0.65, 0.65]]
const OUTLINE := 0.02

static var _built: Dictionary = {}  # slug -> recipe (parts, anims), made once

## slug -> {name, rarity, collection | season, desc, swatch, r (footprint radius, unscaled)}
const STYLES := {
	# Desk and study
	"decor_desk_lamp": {"name": "Desk Lamp", "rarity": "common", "collection": "classics", "r": 0.32,
		"desc": "A bendy lamp that keeps your side of the table bright.", "swatch": [Color("e8344e"), Color("ffe9a8"), Color("1d1736")]},
	"decor_bankers_lamp": {"name": "Banker's Lamp", "rarity": "rare", "collection": "royal_gold", "r": 0.34,
		"desc": "A brass lamp under a green glass shade, for late-night strategy.", "swatch": [Color("1f7a55"), Color("d8a03a"), Color("ffe9a8")]},
	"decor_book_stack": {"name": "Stack of Books", "rarity": "common", "collection": "classics", "r": 0.36,
		"desc": "Field manuals, mostly. One is a comic.", "swatch": [Color("3d8bff"), Color("e8344e"), Color("ffcf3f")]},
	"decor_bookends": {"name": "Bookends", "rarity": "common", "collection": "classics", "r": 0.42,
		"desc": "A neat row of books held by two little brass bookends.", "swatch": [Color("8b5cf6"), Color("27c98f"), Color("d8a03a")]},
	"decor_open_book": {"name": "Open Book", "rarity": "common", "collection": "classics", "r": 0.36,
		"desc": "Left open at the chapter on flanking moves.", "swatch": [Color("fff8ec"), Color("b77a45"), Color("1d1736")]},
	"decor_globe": {"name": "Desk Globe", "rarity": "rare", "collection": "classics", "r": 0.34,
		"desc": "A spinning globe on a stand. Plan your world tour.", "swatch": [Color("3d8bff"), Color("27c98f"), Color("d8a03a")]},
	"decor_antique_globe": {"name": "Antique Globe", "rarity": "epic", "collection": "royal_gold", "r": 0.38,
		"desc": "Sepia seas and a brass meridian, turning slowly.", "swatch": [Color("e8c98a"), Color("b07a3a"), Color("d8a03a")]},
	"decor_pencil_cup": {"name": "Pencil Cup", "rarity": "common", "collection": "classics", "r": 0.24,
		"desc": "Sharpened and ready to sketch battle plans.", "swatch": [Color("27c98f"), Color("ffcf3f"), Color("e8344e")]},
	"decor_hourglass": {"name": "Hourglass", "rarity": "rare", "collection": "classics", "r": 0.26,
		"desc": "The sand never quite runs out.", "swatch": [Color("b77a45"), Color("ffe2a0"), Color("cfeaff")]},
	"decor_alarm_clock": {"name": "Alarm Clock", "rarity": "common", "collection": "classics", "r": 0.28,
		"desc": "Two bells on top, hands ticking round.", "swatch": [Color("e8344e"), Color("fff8ec"), Color("1d1736")]},
	"decor_chess_clock": {"name": "Chess Clock", "rarity": "rare", "collection": "classics", "r": 0.36,
		"desc": "Two faces, two buttons, one very serious match.", "swatch": [Color("6b3e22"), Color("fff8ec"), Color("e8344e")]},
	"decor_inkwell": {"name": "Inkwell & Quill", "rarity": "common", "collection": "classics", "r": 0.24,
		"desc": "For signing peace treaties. Or not.", "swatch": [Color("1d1736"), Color("fff8ec"), Color("8b5cf6")]},
	"decor_magnifier": {"name": "Magnifying Glass", "rarity": "common", "collection": "classics", "r": 0.32,
		"desc": "For reading tiny clues about enemy ranks.", "swatch": [Color("d8a03a"), Color("cfeaff"), Color("6b3e22")]},
	"decor_typewriter": {"name": "Typewriter", "rarity": "rare", "collection": "classics", "r": 0.4,
		"desc": "Click-clack. Dispatches from the front.", "swatch": [Color("27c98f"), Color("1d1736"), Color("fff8ec")]},
	"decor_old_camera": {"name": "Vintage Camera", "rarity": "rare", "collection": "classics", "r": 0.3,
		"desc": "Snap the moment your Spy takes down a General.", "swatch": [Color("1d1736"), Color("c7d0db"), Color("e8344e")]},
	# Gadgets
	"decor_laptop": {"name": "Laptop", "rarity": "rare", "collection": "cyber_neon", "r": 0.42,
		"desc": "Glowing screen, open on the match stats.", "swatch": [Color("c7d0db"), Color("3ad6ff"), Color("1d1736")]},
	"decor_retro_tv": {"name": "Old TV", "rarity": "rare", "collection": "synthwave", "r": 0.4,
		"desc": "Rabbit-ear antennas and a glowing screen.", "swatch": [Color("b77a45"), Color("8fe0ff"), Color("1d1736")]},
	"decor_retro_radio": {"name": "Retro Radio", "rarity": "common", "collection": "classics", "r": 0.34,
		"desc": "Plays the oldies between matches.", "swatch": [Color("ff9a3a"), Color("fff0d0"), Color("6b3e22")]},
	"decor_game_console": {"name": "Retro Console", "rarity": "rare", "collection": "arcade_8bit", "r": 0.42,
		"desc": "A boxy console and two controllers. Player two, ready?", "swatch": [Color("c7d0db"), Color("8b5cf6"), Color("e8344e")]},
	"decor_headphones": {"name": "Headphones", "rarity": "common", "collection": "concert_stage", "r": 0.26,
		"desc": "Big cosy headphones on their stand.", "swatch": [Color("ff4f8b"), Color("1d1736"), Color("c7d0db")]},
	"decor_desk_fan": {"name": "Electric Fan", "rarity": "common", "collection": "classics", "r": 0.32,
		"desc": "Whirring away to keep the generals cool.", "swatch": [Color("7fd6ff"), Color("fff8ec"), Color("1d1736")]},
	"decor_record_player": {"name": "Record Player", "rarity": "rare", "collection": "concert_stage", "r": 0.42,
		"desc": "A vinyl spinning a victory tune.", "swatch": [Color("b77a45"), Color("1d1736"), Color("e8344e")]},
	"decor_microphone": {"name": "Stage Microphone", "rarity": "rare", "collection": "concert_stage", "r": 0.26,
		"desc": "For the post-match speech.", "swatch": [Color("c7d0db"), Color("1d1736"), Color("ff4f8b")]},
	"decor_synth": {"name": "Little Synth", "rarity": "epic", "collection": "synthwave", "r": 0.46,
		"desc": "Keys that glow along with every move.", "swatch": [Color("2a1048"), Color("ff4fa8"), Color("3ad6ff")]},
	"decor_neon_sign": {"name": "Neon Sign", "rarity": "rare", "collection": "cyber_neon", "r": 0.36,
		"desc": "A buzzing lightning bolt in pink and blue.", "swatch": [Color("ff2bd6"), Color("6ff6ff"), Color("1b2447")]},
	"decor_arcade_stick": {"name": "Arcade Stick", "rarity": "rare", "collection": "arcade_8bit", "r": 0.36,
		"desc": "A stick and six bright buttons. Combo time.", "swatch": [Color("2f3fbf"), Color("e8344e"), Color("ffd23f")]},
	# Command post
	"decor_field_radio": {"name": "Field Radio", "rarity": "common", "collection": "military_classic", "r": 0.36,
		"desc": "Static, then orders. Tall antenna included.", "swatch": [Color("6f8f4e"), Color("3c4a2e"), Color("ffd23f")]},
	"decor_pin_map": {"name": "Map with Pins", "rarity": "rare", "collection": "military_classic", "r": 0.5,
		"desc": "Red pins for them, blue pins for us.", "swatch": [Color("e8d9a8"), Color("e8344e"), Color("3d8bff")]},
	"decor_compass": {"name": "Brass Compass", "rarity": "common", "collection": "military_classic", "r": 0.24,
		"desc": "Its needle always swings back to the enemy Flag.", "swatch": [Color("d8a03a"), Color("fff8ec"), Color("e8344e")]},
	"decor_binoculars": {"name": "Binoculars", "rarity": "common", "collection": "military_classic", "r": 0.28,
		"desc": "Fog of war? Not with these. (Still fog of war.)", "swatch": [Color("3c4a2e"), Color("1d1736"), Color("8fe0ff")]},
	"decor_supply_crate": {"name": "Supply Crate", "rarity": "common", "collection": "military_classic", "r": 0.38,
		"desc": "Rations, spare flags and a lot of snacks.", "swatch": [Color("b77a45"), Color("6b3e22"), Color("1d1736")]},
	"decor_sandbags": {"name": "Sandbag Wall", "rarity": "common", "collection": "military_classic", "r": 0.46,
		"desc": "A little wall of sandbags to dig in behind.", "swatch": [Color("d8c48a"), Color("b0a070"), Color("6b5a3a")]},
	"decor_toy_soldiers": {"name": "Toy Soldier Squad", "rarity": "rare", "collection": "military_classic", "r": 0.42,
		"desc": "Three tin soldiers standing guard.", "swatch": [Color("e8344e"), Color("1b3f8f"), Color("ffcf3f")]},
	"decor_jerrycan": {"name": "Jerrycan", "rarity": "common", "collection": "military_classic", "r": 0.26,
		"desc": "Fuel for the long campaign.", "swatch": [Color("6f8f4e"), Color("3c4a2e"), Color("c7d0db")]},
	"decor_field_phone": {"name": "Field Telephone", "rarity": "common", "collection": "military_classic", "r": 0.3,
		"desc": "Crank it up to call HQ.", "swatch": [Color("6f8f4e"), Color("1d1736"), Color("b77a45")]},
	"decor_helmet_crate": {"name": "Helmet on a Crate", "rarity": "common", "collection": "military_classic", "r": 0.36,
		"desc": "Someone took a break. Probably the Sergeant.", "swatch": [Color("5f7a3e"), Color("b77a45"), Color("3c4a2e")]},
	"decor_periscope": {"name": "Periscope", "rarity": "rare", "collection": "military_classic", "r": 0.26,
		"desc": "Peeks over the trench at the enemy lines.", "swatch": [Color("4f5a74"), Color("8fe0ff"), Color("1d1736")]},
	"decor_signal_lamp": {"name": "Signal Lantern", "rarity": "rare", "collection": "military_classic", "r": 0.28,
		"desc": "Blinks a coded message: you're next.", "swatch": [Color("3c4a2e"), Color("ffe066"), Color("1d1736")]},
	"decor_medal_case": {"name": "Medal Case", "rarity": "epic", "collection": "military_classic", "r": 0.4,
		"desc": "Velvet-lined, with three hard-won medals.", "swatch": [Color("8a2245"), Color("ffcf3f"), Color("c7d0db")]},
	"decor_trophy_shelf": {"name": "Trophy Shelf", "rarity": "epic", "collection": "royal_gold", "r": 0.46,
		"desc": "A little shelf of shining trophies.", "swatch": [Color("b77a45"), Color("ffcf3f"), Color("c7d0db")]},
	"decor_marching_drum": {"name": "Marching Drum", "rarity": "rare", "collection": "military_classic", "r": 0.3,
		"desc": "Rat-a-tat. The army moves on the beat.", "swatch": [Color("e8344e"), Color("fff8ec"), Color("ffcf3f")]},
	# Snacks and drinks
	"decor_coffee_mug": {"name": "Morning Coffee", "rarity": "common", "collection": "classics", "r": 0.24,
		"desc": "A steaming mug. Strategy runs on coffee.", "swatch": [Color("e8344e"), Color("6b3e22"), Color("fff8ec")]},
	"decor_tea_set": {"name": "Tea Cup & Saucer", "rarity": "common", "collection": "classics", "r": 0.28,
		"desc": "A dainty cup of tea, steaming gently.", "swatch": [Color("fff8ec"), Color("3d8bff"), Color("c8944a")]},
	"decor_cocoa_mug": {"name": "Cocoa with Marshmallows", "rarity": "common", "collection": "ice_snow", "r": 0.24,
		"desc": "Hot cocoa piled with tiny marshmallows.", "swatch": [Color("8fd8ff"), Color("6b3e22"), Color("fff8ec")]},
	"decor_soda_can": {"name": "Fizzy Soda", "rarity": "common", "collection": "toys_fun", "r": 0.16,
		"desc": "Ice cold, with a bendy straw.", "swatch": [Color("e8344e"), Color("c7d0db"), Color("ffffff")]},
	"decor_milkshake": {"name": "Milkshake", "rarity": "common", "collection": "cute_candy", "r": 0.2,
		"desc": "Strawberry, whipped cream and a cherry on top.", "swatch": [Color("ff9ec7"), Color("fff8ec"), Color("e8344e")]},
	"decor_fruit_bowl": {"name": "Fruit Bowl", "rarity": "common", "collection": "nature_garden", "r": 0.36,
		"desc": "Apples, oranges and a bunch of grapes.", "swatch": [Color("e8344e"), Color("ff9a1f"), Color("8b5cf6")]},
	"decor_cookie_plate": {"name": "Cookie Plate", "rarity": "common", "collection": "cute_candy", "r": 0.32,
		"desc": "Chocolate chip cookies, still warm.", "swatch": [Color("e0a860"), Color("6b3e22"), Color("fff8ec")]},
	"decor_donut_box": {"name": "Box of Donuts", "rarity": "rare", "collection": "cute_candy", "r": 0.42,
		"desc": "Sprinkles, glaze, chocolate. Share with your army.", "swatch": [Color("ff9ec7"), Color("e0a860"), Color("fff8ec")]},
	"decor_pizza_box": {"name": "Pizza Night", "rarity": "rare", "collection": "toys_fun", "r": 0.46,
		"desc": "An open box with a cheesy pizza, one slice missing.", "swatch": [Color("ffd23f"), Color("e8344e"), Color("d9b98a")]},
	"decor_popcorn": {"name": "Popcorn Bucket", "rarity": "common", "collection": "toys_fun", "r": 0.22,
		"desc": "Striped bucket, buttery popcorn. Enjoy the show.", "swatch": [Color("e8344e"), Color("fff8ec"), Color("ffe08a")]},
	"decor_cupcake_stand": {"name": "Cupcake Stand", "rarity": "rare", "collection": "cute_candy", "r": 0.32,
		"desc": "Two tiers of frosted cupcakes.", "swatch": [Color("ff9ec7"), Color("8fd8ff"), Color("fff8ec")]},
	"decor_sushi_board": {"name": "Sushi Board", "rarity": "rare", "collection": "great_wave", "r": 0.42,
		"desc": "Maki rolls and nigiri on a wooden board.", "swatch": [Color("b77a45"), Color("ff7a5a"), Color("1d1736")]},
	"decor_ramen_bowl": {"name": "Ramen Bowl", "rarity": "rare", "collection": "samurai_ronin", "r": 0.3,
		"desc": "Noodles, egg and steam, with chopsticks.", "swatch": [Color("e8344e"), Color("ffe08a"), Color("fff8ec")]},
	"decor_bubble_tea": {"name": "Bubble Tea", "rarity": "common", "collection": "cute_candy", "r": 0.18,
		"desc": "Milk tea with chewy pearls and a fat straw.", "swatch": [Color("e8c8a0"), Color("3a2a2a"), Color("ff9ec7")]},
	"decor_birthday_cake": {"name": "Birthday Cake", "rarity": "epic", "collection": "toys_fun", "r": 0.34,
		"desc": "Three layers and candles that flicker. Make a wish.", "swatch": [Color("ff9ec7"), Color("fff8ec"), Color("ffd23f")]},
	# Buhay Pinoy
	"decor_pandesal_basket": {"name": "Pandesal Basket", "rarity": "common", "collection": "pinoy_life", "r": 0.34,
		"desc": "Warm pandesal in a woven basket, fresh from the bakery.", "swatch": [Color("c8944a"), Color("e0b070"), Color("8a5a2a")]},
	"decor_taho_cup": {"name": "Taho Cup", "rarity": "common", "collection": "pinoy_life", "r": 0.18,
		"desc": "Silken tofu, arnibal and sago. Tahooo!", "swatch": [Color("fff4e0"), Color("8a4a1a"), Color("3a2a2a")]},
	"decor_halo_halo": {"name": "Halo-Halo", "rarity": "rare", "collection": "pinoy_life", "r": 0.22,
		"desc": "Shaved ice, ube, leche flan and everything in between.", "swatch": [Color("8b5cf6"), Color("fff8ec"), Color("ffd23f")]},
	"decor_banig_mat": {"name": "Banig Mat", "rarity": "common", "collection": "pinoy_life", "r": 0.52,
		"desc": "A woven mat in bright stripes, rolled at one end.", "swatch": [Color("e8344e"), Color("27c98f"), Color("ffd23f")]},
	"decor_capiz_lamp": {"name": "Capiz Lamp", "rarity": "epic", "collection": "pinoy_life", "r": 0.3,
		"desc": "Glowing capiz-shell panels in a wooden frame.", "swatch": [Color("fff4dc"), Color("ffe08a"), Color("8a5a2a")]},
	"decor_sari_sari": {"name": "Sari-Sari Store", "rarity": "legendary", "collection": "pinoy_life", "r": 0.52,
		"desc": "A tiny neighbourhood store with a striped awning and candy jars.", "swatch": [Color("27c98f"), Color("ffcf3f"), Color("e8344e")]},
	"decor_jeepney_diecast": {"name": "Jeepney Diecast", "rarity": "epic", "collection": "pinoy_life", "r": 0.46,
		"desc": "A shiny little jeepney with stripes and a chrome horse.", "swatch": [Color("ff3d7f"), Color("ffd23f"), Color("c7d0db")]},
	"decor_bahay_kubo": {"name": "Bahay Kubo", "rarity": "epic", "collection": "pinoy_life", "r": 0.46,
		"desc": "A nipa hut on stilts, with a ladder and a thatched roof.", "swatch": [Color("c8944a"), Color("8a6a2a"), Color("5fbf5a")]},
	"decor_sorbetes_cart": {"name": "Sorbetes Cart", "rarity": "rare", "collection": "pinoy_life", "r": 0.42,
		"desc": "The dirty ice cream cart, bell and all.", "swatch": [Color("ff4f8b"), Color("27c98f"), Color("ffd23f")]},
	"decor_tricycle_toy": {"name": "Tricycle Toy", "rarity": "rare", "collection": "pinoy_life", "r": 0.4,
		"desc": "A motorbike with a sidecar, ready for a short trip.", "swatch": [Color("3d8bff"), Color("e8344e"), Color("c7d0db")]},
	"decor_kalesa_toy": {"name": "Kalesa", "rarity": "epic", "collection": "pinoy_life", "r": 0.5,
		"desc": "A horse-drawn carriage with red wheels.", "swatch": [Color("8a5a2a"), Color("e8344e"), Color("fff8ec")]},
	"decor_buko_juice": {"name": "Buko Juice", "rarity": "common", "collection": "pinoy_life", "r": 0.2,
		"desc": "A fresh young coconut with a straw.", "swatch": [Color("5fbf5a"), Color("fff8ec"), Color("8a6a2a")]},
	"decor_turon_plate": {"name": "Turon Plate", "rarity": "common", "collection": "pinoy_life", "r": 0.3,
		"desc": "Crispy banana rolls, caramel-glazed.", "swatch": [Color("e0a050"), Color("8a4a1a"), Color("fff8ec")]},
	"decor_bilao_kakanin": {"name": "Bilao of Kakanin", "rarity": "rare", "collection": "pinoy_life", "r": 0.46,
		"desc": "Puto, sapin-sapin and kutsinta on a woven tray.", "swatch": [Color("c8944a"), Color("8b5cf6"), Color("ffcf3f")]},
	"decor_sungka": {"name": "Sungka Board", "rarity": "rare", "collection": "pinoy_life", "r": 0.5,
		"desc": "A wooden board of pits and shells. Another game for later.", "swatch": [Color("8a5a2a"), Color("fff8ec"), Color("c8944a")]},
	"decor_salakot": {"name": "Salakot on a Stand", "rarity": "rare", "collection": "pinoy_life", "r": 0.34,
		"desc": "A wide woven hat for the noon sun.", "swatch": [Color("d8b070"), Color("8a6a2a"), Color("6b3e22")]},
	# Plants
	"decor_potted_fern": {"name": "Potted Fern", "rarity": "common", "collection": "nature_garden", "r": 0.32,
		"desc": "Lush green fronds in a clay pot.", "swatch": [Color("3fae58"), Color("e07a4a"), Color("2c7a3a")]},
	"decor_cactus_trio": {"name": "Cactus Trio", "rarity": "common", "collection": "wild_west", "r": 0.36,
		"desc": "Three little cacti in matching pots.", "swatch": [Color("5fbf5a"), Color("e07a4a"), Color("ff8fbf")]},
	"decor_pine_bonsai": {"name": "Pine Bonsai", "rarity": "rare", "collection": "nature_garden", "r": 0.36,
		"desc": "A windswept little pine in a shallow tray.", "swatch": [Color("2f6a3a"), Color("6b3e22"), Color("2f4fae")]},
	"decor_succulent_tray": {"name": "Succulent Tray", "rarity": "common", "collection": "nature_garden", "r": 0.36,
		"desc": "A wooden tray of plump succulents.", "swatch": [Color("8fd8a8"), Color("b77a45"), Color("ff9ec7")]},
	"decor_sunflower_vase": {"name": "Sunflower Vase", "rarity": "common", "collection": "nature_garden", "r": 0.24,
		"desc": "Three sunflowers in a blue vase.", "swatch": [Color("ffd23f"), Color("3d8bff"), Color("6b3e22")]},
	"decor_orchid": {"name": "Orchid", "rarity": "rare", "collection": "nature_garden", "r": 0.24,
		"desc": "Elegant purple blooms on a long stem.", "swatch": [Color("b05cff"), Color("fff8ec"), Color("3fae58")]},
	"decor_lucky_bamboo": {"name": "Lucky Bamboo", "rarity": "common", "collection": "nature_garden", "r": 0.2,
		"desc": "Green stalks in a glass of pebbles.", "swatch": [Color("5fbf5a"), Color("cfeaff"), Color("c7d0db")]},
	"decor_terrarium": {"name": "Terrarium", "rarity": "rare", "collection": "nature_garden", "r": 0.3,
		"desc": "A tiny forest under a glass dome.", "swatch": [Color("cfeaff"), Color("3fae58"), Color("8a6a2a")]},
	"decor_tulips": {"name": "Tulips", "rarity": "common", "collection": "nature_garden", "r": 0.22,
		"desc": "A bunch of red and yellow tulips.", "swatch": [Color("e8344e"), Color("ffd23f"), Color("3fae58")]},
	"decor_mushroom_log": {"name": "Mushroom Log", "rarity": "rare", "collection": "nature_garden", "r": 0.42,
		"desc": "A mossy log sprouting spotted mushrooms.", "swatch": [Color("8a5a2a"), Color("e8344e"), Color("5fbf5a")]},
	# Pets
	"decor_napping_cat": {"name": "Napping Cat", "rarity": "rare", "collection": "cute_candy", "r": 0.34,
		"desc": "Curled up and purring. Do not disturb.", "swatch": [Color("ff9a3a"), Color("fff8ec"), Color("1d1736")]},
	"decor_napping_dog": {"name": "Napping Dog", "rarity": "rare", "collection": "toys_fun", "r": 0.38,
		"desc": "A good boy, dreaming of fetch.", "swatch": [Color("c8944a"), Color("fff8ec"), Color("6b3e22")]},
	"decor_goldfish_bowl": {"name": "Goldfish Bowl", "rarity": "rare", "collection": "ocean_water", "r": 0.28,
		"desc": "One goldfish doing laps.", "swatch": [Color("cfeaff"), Color("ff8a1f"), Color("3d8bff")]},
	"decor_hamster_wheel": {"name": "Hamster Wheel", "rarity": "rare", "collection": "toys_fun", "r": 0.3,
		"desc": "A little wheel, spinning for no reason at all.", "swatch": [Color("ffcf3f"), Color("c7d0db"), Color("e0a860")]},
	"decor_turtle_tank": {"name": "Turtle Tank", "rarity": "rare", "collection": "ocean_water", "r": 0.4,
		"desc": "A glass tank with a rock, water and one slow turtle.", "swatch": [Color("cfeaff"), Color("3fae58"), Color("8a6a2a")]},
	# Toys and games
	"decor_dice_tower": {"name": "Dice Tower", "rarity": "rare", "collection": "toys_fun", "r": 0.32,
		"desc": "Drop a die in the top, watch it tumble out.", "swatch": [Color("8a5a2a"), Color("fff8ec"), Color("e8344e")]},
	"decor_puzzle_cube": {"name": "Puzzle Cube", "rarity": "common", "collection": "toys_fun", "r": 0.2,
		"desc": "Almost solved. Almost.", "swatch": [Color("e8344e"), Color("27c98f"), Color("3d8bff")]},
	"decor_spinning_top": {"name": "Spinning Top", "rarity": "common", "collection": "toys_fun", "r": 0.2,
		"desc": "A striped top that never stops spinning.", "swatch": [Color("e8344e"), Color("ffd23f"), Color("3d8bff")]},
	"decor_robot_kit": {"name": "Robot Kit", "rarity": "epic", "collection": "giant_robots", "r": 0.36,
		"desc": "A half-built robot that waves anyway.", "swatch": [Color("e8eef8"), Color("2f6bd8"), Color("ff3d4a")]},
	"decor_rc_car": {"name": "RC Car", "rarity": "rare", "collection": "toys_fun", "r": 0.36,
		"desc": "A chunky remote-control racer.", "swatch": [Color("ff3d4a"), Color("1d1736"), Color("ffd23f")]},
	"decor_building_blocks": {"name": "Building Blocks", "rarity": "common", "collection": "toys_fun", "r": 0.36,
		"desc": "A wobbly tower of chunky blocks.", "swatch": [Color("e8344e"), Color("ffd23f"), Color("3d8bff")]},
	"decor_pinwheel": {"name": "Pinwheel", "rarity": "common", "collection": "toys_fun", "r": 0.22,
		"desc": "A paper pinwheel in a little stand, spinning in the breeze.", "swatch": [Color("ff4f8b"), Color("3d8bff"), Color("ffd23f")]},
	"decor_toy_train": {"name": "Toy Train", "rarity": "epic", "collection": "toys_fun", "r": 0.5,
		"desc": "A little engine with a puffing chimney.", "swatch": [Color("e8344e"), Color("1d1736"), Color("ffd23f")]},
	"decor_paper_boat": {"name": "Paper Boat", "rarity": "common", "collection": "ocean_water", "r": 0.28,
		"desc": "Folded from an old battle plan.", "swatch": [Color("fff8ec"), Color("3d8bff"), Color("c7d0db")]},
	"decor_comic_stack": {"name": "Comic Stack", "rarity": "common", "collection": "comic_hero", "r": 0.32,
		"desc": "Issues one to twelve, mint condition.", "swatch": [Color("ffd23f"), Color("e8344e"), Color("3d8bff")]},
	# Space and science fiction
	"decor_orrery": {"name": "Solar System Model", "rarity": "epic", "collection": "space_opera", "r": 0.42,
		"desc": "Planets on brass arms, circling a little sun.", "swatch": [Color("ffb020"), Color("3d8bff"), Color("d8a03a")]},
	"decor_shuttle_model": {"name": "Space Shuttle Model", "rarity": "rare", "collection": "space_opera", "r": 0.32,
		"desc": "Standing on its launch pad, ready to go.", "swatch": [Color("ffffff"), Color("1d1736"), Color("ff8a1f")]},
	"decor_astronaut": {"name": "Astronaut Figure", "rarity": "rare", "collection": "space_opera", "r": 0.26,
		"desc": "A little astronaut planting a flag.", "swatch": [Color("fff8ec"), Color("ffcf3f"), Color("3d8bff")]},
	"decor_ufo_lamp": {"name": "UFO Lamp", "rarity": "rare", "collection": "space_opera", "r": 0.34,
		"desc": "A saucer with a glowing beam. Take me to your General.", "swatch": [Color("c7d0db"), Color("8fffd8"), Color("8b5cf6")]},
	"decor_mecha_bust": {"name": "Mecha Bust", "rarity": "epic", "collection": "giant_robots", "r": 0.34,
		"desc": "An orange robot helmet with a swept fin and a green visor, on a plinth.", "swatch": [Color("ff8a2a"), Color("4a505c"), Color("2fd25a")]},
	# Lights
	"decor_oil_lantern": {"name": "Oil Lantern", "rarity": "common", "collection": "classics", "r": 0.24,
		"desc": "A warm flame in a glass chimney.", "swatch": [Color("b77a45"), Color("ffcf3f"), Color("1d1736")]},
	"decor_candle_trio": {"name": "Candle Trio", "rarity": "common", "collection": "classics", "r": 0.3,
		"desc": "Three candles of different heights, flickering.", "swatch": [Color("fff4dc"), Color("ffcf3f"), Color("e8344e")]},
	"decor_candelabra": {"name": "Candelabra", "rarity": "rare", "collection": "royal_gold", "r": 0.32,
		"desc": "A golden five-arm candelabra.", "swatch": [Color("ffcf3f"), Color("fff4dc"), Color("e0a520")]},
	"decor_firefly_jar": {"name": "Firefly Jar", "rarity": "rare", "collection": "magical_sparkle", "r": 0.22,
		"desc": "A jar of glowing fireflies drifting about.", "swatch": [Color("cfeaff"), Color("ffe066"), Color("8b5cf6")]},
	"decor_crystal_cluster": {"name": "Crystal Cluster", "rarity": "epic", "collection": "magical_sparkle", "r": 0.34,
		"desc": "Glowing crystals growing from a rock.", "swatch": [Color("b05cff"), Color("2ef6ff"), Color("4a3a6a")]},
	# Themes from around the world
	"decor_treasure_scroll": {"name": "Treasure Map Scroll", "rarity": "rare", "collection": "treasure_seas", "r": 0.4,
		"desc": "Half unrolled. X marks the spot.", "swatch": [Color("e8d9a8"), Color("e8344e"), Color("8a5a2a")]},
	"decor_ship_bottle": {"name": "Ship in a Bottle", "rarity": "epic", "collection": "treasure_seas", "r": 0.38,
		"desc": "A tall ship sailing inside a glass bottle.", "swatch": [Color("cfeaff"), Color("8a5a2a"), Color("fff8ec")]},
	"decor_kabuto_stand": {"name": "Helmet Stand", "rarity": "epic", "collection": "samurai_ronin", "r": 0.34,
		"desc": "A crested warrior's helmet on a lacquered stand.", "swatch": [Color("b8282e"), Color("1d1736"), Color("ffcf3f")]},
	"decor_shuriken_board": {"name": "Shuriken Board", "rarity": "rare", "collection": "ninja_clan", "r": 0.34,
		"desc": "A target board with three throwing stars in it.", "swatch": [Color("b77a45"), Color("c7d0db"), Color("e8344e")]},
	"decor_drinking_horn": {"name": "Drinking Horn", "rarity": "rare", "collection": "norse_vikings", "r": 0.32,
		"desc": "A curved horn on an iron stand. Skål!", "swatch": [Color("e8d9b8"), Color("6a7488"), Color("8a5a2a")]},
	"decor_mini_sphinx": {"name": "Mini Sphinx", "rarity": "epic", "collection": "ancient_egypt", "r": 0.42,
		"desc": "A sandstone sphinx keeping watch over your side.", "swatch": [Color("e8c98a"), Color("1f6bd6"), Color("ffcf3f")]},
	"decor_broken_column": {"name": "Broken Column", "rarity": "rare", "collection": "greek_gods", "r": 0.3,
		"desc": "A fluted marble column with a laurel wreath.", "swatch": [Color("f4f0e8"), Color("6aa84a"), Color("c7c0b0")]},
	"decor_gear_clock": {"name": "Gear Clock", "rarity": "epic", "collection": "steampunk", "r": 0.36,
		"desc": "Brass gears turning behind a clock face.", "swatch": [Color("d8a03a"), Color("6b3e22"), Color("fff0d0")]},
	"decor_cowboy_boots": {"name": "Cowboy Boots", "rarity": "common", "collection": "wild_west", "r": 0.32,
		"desc": "A pair of boots with silver spurs.", "swatch": [Color("8a4a1a"), Color("c7d0db"), Color("e0a860")]},
	"decor_specimen_jar": {"name": "Specimen Jar", "rarity": "rare", "collection": "zombie_outbreak", "r": 0.24,
		"desc": "Something green floats in there. It blinked.", "swatch": [Color("7dff5a"), Color("cfeaff"), Color("4a5a3a")]},
	"decor_castle_model": {"name": "Castle Model", "rarity": "epic", "collection": "fantasy_kingdom", "r": 0.46,
		"desc": "A tiny castle with turrets and a drawbridge.", "swatch": [Color("c4c9d6"), Color("2f4fae"), Color("c8342d")]},
	"decor_spellbook": {"name": "Spellbook", "rarity": "rare", "collection": "magical_sparkle", "r": 0.34,
		"desc": "Open on a glowing page of runes.", "swatch": [Color("8b5cf6"), Color("ffcf3f"), Color("2ef6ff")]},
	# Holidays
	"decor_pumpkin_candles": {"name": "Pumpkin & Candles", "rarity": "rare", "season": "halloween", "r": 0.38,
		"desc": "A carved pumpkin between two dripping candles.", "swatch": [Color("ff8a1f"), Color("ffcf3f"), Color("4a6b2a")]},
	"decor_candy_bucket": {"name": "Trick-or-Treat Bucket", "rarity": "common", "season": "halloween", "r": 0.28,
		"desc": "A pumpkin bucket overflowing with candy.", "swatch": [Color("ff8a1f"), Color("8b5cf6"), Color("27c98f")]},
	"decor_skull_candle": {"name": "Skull Candle", "rarity": "rare", "season": "halloween", "r": 0.24,
		"desc": "A grinning skull with a candle on its head.", "swatch": [Color("f4f0e8"), Color("ffcf3f"), Color("1d1736")]},
	"decor_tabletop_tree": {"name": "Tabletop Christmas Tree", "rarity": "rare", "season": "christmas", "r": 0.34,
		"desc": "A little tree with baubles and a star.", "swatch": [Color("2f8f4e"), Color("ff4f5a"), Color("ffcf3f")]},
	"decor_gift_stack": {"name": "Gift Stack", "rarity": "common", "season": "christmas", "r": 0.36,
		"desc": "Three wrapped presents with big bows.", "swatch": [Color("e63946"), Color("2f8f4e"), Color("ffcf3f")]},
	"decor_gingerbread_house": {"name": "Gingerbread House", "rarity": "epic", "season": "christmas", "r": 0.42,
		"desc": "Iced roof, candy door, gumdrop chimney.", "swatch": [Color("c8803f"), Color("ffffff"), Color("e63946")]},
	"decor_heart_box": {"name": "Heart Box of Chocolates", "rarity": "rare", "season": "valentines", "r": 0.34,
		"desc": "A red heart-shaped box with a bow.", "swatch": [Color("e8344e"), Color("ff9ec7"), Color("6b3e22")]},
	"decor_love_letters": {"name": "Love Letters", "rarity": "common", "season": "valentines", "r": 0.32,
		"desc": "A little stack of letters sealed with hearts.", "swatch": [Color("fff4f0"), Color("e8344e"), Color("ff9ec7")]},
	"decor_lantern_pair": {"name": "Red Lantern Pair", "rarity": "rare", "season": "lunar_new_year", "r": 0.4,
		"desc": "Two red lanterns on a little stand, gently swaying.", "swatch": [Color("e8282e"), Color("ffcf3f"), Color("7a0f0f")]},
	"decor_tangerines": {"name": "Lucky Tangerines", "rarity": "common", "season": "lunar_new_year", "r": 0.3,
		"desc": "A plate of tangerines with green leaves.", "swatch": [Color("ff9a1f"), Color("3fae58"), Color("e8282e")]},
	"decor_harvest_pie": {"name": "Harvest Pie", "rarity": "common", "season": "thanksgiving", "r": 0.32,
		"desc": "A lattice-top pie, cooling on the table.", "swatch": [Color("e0a050"), Color("c8642a"), Color("fff8ec")]},
	"decor_corn_basket": {"name": "Corn Basket", "rarity": "common", "season": "thanksgiving", "r": 0.34,
		"desc": "Golden corn cobs in a harvest basket.", "swatch": [Color("ffcf3f"), Color("c8944a"), Color("5fbf5a")]},
	"decor_sand_bucket": {"name": "Sand Bucket", "rarity": "common", "season": "summer", "r": 0.3,
		"desc": "A bucket, a spade and a little sandcastle.", "swatch": [Color("3d8bff"), Color("eccf8a"), Color("ff4f5a")]},
	"decor_seashell_jar": {"name": "Seashell Jar", "rarity": "common", "season": "summer", "r": 0.22,
		"desc": "Shells and a starfish from the beach.", "swatch": [Color("cfeaff"), Color("ffb0a0"), Color("fff4dc")]},
	"decor_party_hats": {"name": "Party Hats", "rarity": "common", "season": "new_year", "r": 0.32,
		"desc": "Pointy hats and a noisemaker for midnight.", "swatch": [Color("8b5cf6"), Color("ffd23f"), Color("27c98f")]},
	"decor_countdown_clock": {"name": "Countdown Clock", "rarity": "rare", "season": "new_year", "r": 0.3,
		"desc": "A golden clock a minute to midnight.", "swatch": [Color("ffcf3f"), Color("1d1736"), Color("fff8ec")]},
	"decor_banderitas_post": {"name": "Banderitas Post", "rarity": "rare", "season": "fiesta", "r": 0.42,
		"desc": "Two posts strung with colourful fiesta flags.", "swatch": [Color("e8344e"), Color("ffd23f"), Color("3d8bff")]},
	"decor_flag_cup": {"name": "Kalayaan Flag Cup", "rarity": "common", "season": "kalayaan", "r": 0.2,
		"desc": "Little flags in blue, red, white and gold in a cup.", "swatch": [Color("0038a8"), Color("ce1126"), Color("fcd116")]},
	# World Cultures (WorldCultures; WorldProps builds these).
	"decor_matcha_set": {"name": "Matcha Set", "rarity": "common", "collection": "world_japan", "r": 0.3,
		"desc": "A steaming bowl of frothy green tea, a bamboo whisk, a lacquer caddy and a blossom sweet.", "swatch": [Color("7ab83a"), Color("3a2a24"), Color("ffb3cc")]},
	"decor_wind_chime": {"name": "Wind Chime", "rarity": "rare", "collection": "world_japan", "r": 0.24,
		"desc": "A painted glass bell on a little stand. Its paper strip catches every breeze.", "swatch": [Color("dff6ff"), Color("e8402a"), Color("8a5a2a")]},
	"decor_acai_bowl": {"name": "Açaí Bowl", "rarity": "common", "collection": "world_brazil", "r": 0.28,
		"desc": "A cold purple açaí bowl topped with banana, granola, a strawberry and a mint leaf.", "swatch": [Color("5a2a6a"), Color("fff2b0"), Color("e8243e")]},
	"decor_pandeiro": {"name": "Pandeiro", "rarity": "rare", "collection": "world_brazil", "r": 0.22,
		"desc": "A samba tambourine on a little stand, its gold jingles shaking to the beat.", "swatch": [Color("c8843a"), Color("f6ead0"), Color("ffcf1f")]},
	"decor_tea_glass": {"name": "Glass of Tea", "rarity": "common", "collection": "world_russia", "r": 0.24,
		"desc": "Hot tea in a glass with a silver holder, and a stack of little bread rings to dunk.", "swatch": [Color("c8642a"), Color("c8ccd6"), Color("d8a050")]},
	"decor_balalaika": {"name": "Balalaika", "rarity": "rare", "collection": "world_russia", "r": 0.24,
		"desc": "A three-stringed triangle of a guitar, leaning on its stand and ready to strum.", "swatch": [Color("c8843a"), Color("d8342c"), Color("e8b878")]},
	"decor_teh_tarik": {"name": "Teh Tarik", "rarity": "common", "collection": "world_malaysia", "r": 0.3,
		"desc": "Frothy pulled tea poured from mug to mug in a long stream, with roti and a little bowl of curry.", "swatch": [Color("d8a46a"), Color("c8ccd6"), Color("f0c060")]},
	"decor_stilt_house": {"name": "Stilt House", "rarity": "epic", "collection": "world_malaysia", "r": 0.3,
		"desc": "A little teal kampung house up on stilts, with a carved gable, a veranda and its own steps.", "swatch": [Color("3aa89a"), Color("5a3220"), Color("fff6e4")]},
	"decor_tumpeng": {"name": "Tumpeng", "rarity": "common", "collection": "world_indonesia", "r": 0.26,
		"desc": "A festive cone of golden rice on a woven tray, ringed with little side dishes. Share it after a big win.", "swatch": [Color("ffd04a"), Color("3f8a3a"), Color("c8a060")]},
	"decor_bonang": {"name": "Bonang", "rarity": "rare", "collection": "world_indonesia", "r": 0.3,
		"desc": "Two rows of little bronze kettle gongs in a red-and-gold frame, with a padded mallet.", "swatch": [Color("c8902a"), Color("b8282e"), Color("e8b43a")]},
	"decor_chai_set": {"name": "Chai Set", "rarity": "common", "collection": "world_india", "r": 0.28,
		"desc": "A steel kettle of spiced milky tea, three little glasses poured and a plate of biscuits.", "swatch": [Color("c8945a"), Color("c8ccd6"), Color("e8b85a")]},
	"decor_mithai_box": {"name": "Box of Sweets", "rarity": "rare", "collection": "world_india", "r": 0.26,
		"desc": "A pink-and-gold box of festival sweets: round golden laddoos and silver-topped diamonds.", "swatch": [Color("ff3d8a"), Color("ffa020"), Color("f6e8c8")]},
	"decor_churros": {"name": "Churros", "rarity": "common", "collection": "world_mexico", "r": 0.26,
		"desc": "Sugary churros and a steaming cup of thick hot chocolate for dipping.", "swatch": [Color("d8943a"), Color("5a2a14"), Color("2a5ad8")]},
	"decor_molcajete": {"name": "Molcajete", "rarity": "rare", "collection": "world_mexico", "r": 0.26,
		"desc": "Fresh guacamole in a three-legged stone bowl, with a pile of crunchy chips.", "swatch": [Color("8ac04a"), Color("4a4440"), Color("ffc83a")]},
	"decor_dolsot_bowl": {"name": "Bibimbap", "rarity": "common", "collection": "world_korea", "r": 0.24,
		"desc": "A sizzling stone pot of rice topped with bright vegetables and a sunny egg.", "swatch": [Color("3a3438"), Color("e8402a"), Color("3fa04a")]},
	"decor_hand_fan": {"name": "Silk Fan", "rarity": "rare", "collection": "world_korea", "r": 0.22,
		"desc": "A folding fan in pink, jade, yellow and blue, open on its little stand.", "swatch": [Color("ff6a9a"), Color("2ab08a"), Color("f0c030")]},
	"decor_mango_sticky_rice": {"name": "Mango Rice", "rarity": "common", "collection": "world_thailand", "r": 0.22,
		"desc": "Sweet sticky rice with coconut cream and slices of ripe golden mango on a leaf.", "swatch": [Color("ffc23a"), Color("fffbf2"), Color("3f8a3a")]},
	"decor_benjarong_bowl": {"name": "Benjarong Bowl", "rarity": "rare", "collection": "world_thailand", "r": 0.2,
		"desc": "A lidded jade porcelain bowl dotted with painted flowers and trimmed in gold.", "swatch": [Color("1f8a8a"), Color("f0b830"), Color("ff8ab8")]},
	"decor_phin_coffee": {"name": "Phin Coffee", "rarity": "common", "collection": "world_vietnam", "r": 0.18,
		"desc": "Strong coffee dripping through a little steel filter onto sweet condensed milk.", "swatch": [Color("3a2214"), Color("c8ccd6"), Color("fff2d8")]},
	"decor_lacquer_box": {"name": "Lacquer Box", "rarity": "rare", "collection": "world_vietnam", "r": 0.22,
		"desc": "A glossy red lacquer box with a pearly flower inlaid on its gold-trimmed lid.", "swatch": [Color("7a1a14"), Color("f4f0f8"), Color("e8b43a")]},
	"decor_dim_sum": {"name": "Dim Sum Basket", "rarity": "common", "collection": "world_china", "r": 0.26,
		"desc": "A steaming bamboo basket of dumplings, a dish of soy sauce and a pair of red chopsticks.", "swatch": [Color("d8b878"), Color("fffaf2"), Color("b82a2a")]},
	"decor_gaiwan_tea": {"name": "Gaiwan Tea Set", "rarity": "rare", "collection": "world_china", "r": 0.26,
		"desc": "A lidded blue-and-white tea bowl, a little clay teapot and two tiny cups on a wooden tray.", "swatch": [Color("f8f8ff"), Color("1f4aa8"), Color("8a4a2a")]},
	"decor_espresso_set": {"name": "Espresso Set", "rarity": "common", "collection": "world_italy", "r": 0.24,
		"desc": "Two little cups of espresso on their saucers and a plate of almond biscotti.", "swatch": [Color("fbf8f2"), Color("4a2a18"), Color("e0b070")]},
	"decor_fresh_pasta": {"name": "Fresh Pasta", "rarity": "rare", "collection": "world_italy", "r": 0.27,
		"desc": "Nests of fresh tagliatelle, a well of flour with an egg, a rolling pin, tomatoes and basil on a wooden board.", "swatch": [Color("f2d878"), Color("c89a5a"), Color("e8342c")]},
	"decor_croissants": {"name": "Croissants", "rarity": "common", "collection": "world_france", "r": 0.24,
		"desc": "Two flaky croissants on a plate, a bowl of café au lait and a little pot of strawberry jam.", "swatch": [Color("d8984a"), Color("fbf8f2"), Color("3a5ab0")]},
	"decor_accordion": {"name": "Accordion", "rarity": "rare", "collection": "world_france", "r": 0.24,
		"desc": "A red accordion with pearl buttons, its bellows breathing in and out, a page of music and a rose.", "swatch": [Color("c8302a"), Color("1d1a22"), Color("fbf6ee")]},
	"decor_paella_pan": {"name": "Paella Pan", "rarity": "common", "collection": "world_spain", "r": 0.27,
		"desc": "A wide pan of saffron rice with prawns, mussels, peas, red pepper and lemon wedges, still steaming.", "swatch": [Color("f2c040"), Color("f0805a"), Color("3a3a42")]},
	"decor_tapas_plates": {"name": "Tapas Plates", "rarity": "rare", "collection": "world_spain", "r": 0.27,
		"desc": "Little clay dishes of olives, garlic prawns and sausage, a wedge of potato omelette, bread with tomato and a wedge of cheese.", "swatch": [Color("c8704a"), Color("f2c860"), Color("7a9a2a")]},
	"decor_tea_for_two": {"name": "Tea for Two", "rarity": "rare", "collection": "world_uk", "r": 0.25,
		"desc": "A rose-painted teapot with a gold rim, two cups of tea on their saucers and a little jug of milk.", "swatch": [Color("fbf8f2"), Color("ff7aa0"), Color("e8c060")]},
	"decor_fish_chips": {"name": "Fish & Chips", "rarity": "common", "collection": "world_uk", "r": 0.25,
		"desc": "Golden battered fish and a heap of chips on plain paper, with a lemon wedge, a pot of mushy peas and a little wooden fork.", "swatch": [Color("e8a040"), Color("f2c860"), Color("6ab040")]},
	"decor_cherry_cake": {"name": "Cherry Cake", "rarity": "common", "collection": "world_germany", "r": 0.25,
		"desc": "A chocolate layer cake with cream and cherries, chocolate curls on top and a slice on its own plate.", "swatch": [Color("4a2418"), Color("fbf6ee"), Color("c8102e")]},
	"decor_garden_gnome": {"name": "Garden Gnome", "rarity": "rare", "collection": "world_germany", "r": 0.16,
		"desc": "A cheerful garden gnome in a red pointed hat and blue coat, with a white beard and a little spade.", "swatch": [Color("d8242e"), Color("2a5ab0"), Color("fbfbf6")]},
	"decor_cheese_wheels": {"name": "Cheese Wheels", "rarity": "common", "collection": "world_netherlands", "r": 0.27,
		"desc": "Two waxed cheese wheels stacked on a board, a round red cheese, a cut wedge and a cheese slicer.", "swatch": [Color("f2b830"), Color("fbe08a"), Color("d8302a")]},
	"decor_delft_vase": {"name": "Delft Vase", "rarity": "rare", "collection": "world_netherlands", "r": 0.2,
		"desc": "A tiered blue-and-white tulip vase with a spout at every corner, each holding a tulip.", "swatch": [Color("fbfaf6"), Color("26449a"), Color("e8243a")]},
	"decor_turf_fire": {"name": "Turf Fire", "rarity": "common", "collection": "world_ireland", "r": 0.24,
		"desc": "Bricks of turf glowing in a ring of stones, a black kettle steaming on an iron tripod and a stack of spare turf beside.", "swatch": [Color("4a3424"), Color("ff8a2a"), Color("2a2630")]},
	"decor_bodhran": {"name": "Bodhrán", "rarity": "rare", "collection": "world_ireland", "r": 0.2,
		"desc": "A frame drum with a green ring painted on its skin, leaning on a block, and its little double-headed beater.", "swatch": [Color("f2e6c8"), Color("a8743a"), Color("1f7a4a")]},
	"decor_tulip_tea": {"name": "Tulip Tea", "rarity": "common", "collection": "world_turkey", "r": 0.24,
		"desc": "Two tulip-shaped glasses of red tea on gold-rimmed saucers, a double teapot and a dish of sugar cubes.", "swatch": [Color("b8341e"), Color("c8ccd6"), Color("c8302a")]},
	"decor_turkish_delight": {"name": "Turkish Delight", "rarity": "rare", "collection": "world_turkey", "r": 0.22,
		"desc": "A box of rose, lemon and pistachio delights dusted with sugar, with a couple left out.", "swatch": [Color("ffb0c8"), Color("b8e090"), Color("c89a5a")]},
	"decor_chicha_morada": {"name": "Chicha Morada", "rarity": "common", "collection": "world_peru", "r": 0.24,
		"desc": "A jug and two glasses of deep purple corn drink on a woven cloth, a cob of purple corn, cinnamon and a slice of lime.", "swatch": [Color("5a1a4a"), Color("c8306a"), Color("8ac040")]},
	"decor_picarones": {"name": "Picarones", "rarity": "rare", "collection": "world_peru", "r": 0.22,
		"desc": "Golden sweet-potato doughnut rings on a plate, drizzled with dark syrup, with the syrup jug alongside.", "swatch": [Color("c8843a"), Color("6a2e14"), Color("1a8a8a")]},
	"decor_mate_gourd": {"name": "Mate Gourd", "rarity": "common", "collection": "world_argentina", "r": 0.24,
		"desc": "A gourd of mate with a silver rim and straw, a flask of hot water and a plate of alfajores.", "swatch": [Color("6a3a1a"), Color("6a9a3a"), Color("d8dce4")]},
	"decor_asado_grill": {"name": "Asado Grill", "rarity": "rare", "collection": "world_argentina", "r": 0.24,
		"desc": "A little iron grill over glowing coals with chorizos, a steak and a red pepper sizzling, and a bowl of chimichurri.", "swatch": [Color("2a2630"), Color("ff6a2a"), Color("9a2a1e")]},
	"decor_burger_fries": {"name": "Burger & Fries", "rarity": "common", "collection": "world_usa", "r": 0.24,
		"desc": "A cheeseburger with lettuce and tomato in a sesame bun and fries in a red carton, in a basket lined with checked paper, with a pot of ketchup.", "swatch": [Color("e0a058"), Color("d02a3a"), Color("f8d060")]},
	"decor_banana_split": {"name": "Banana Split", "rarity": "rare", "collection": "world_usa", "r": 0.24,
		"desc": "A long glass dish of banana halves and three scoops, vanilla, strawberry and chocolate, each with whipped cream, a cherry and sprinkles.", "swatch": [Color("f6dc70"), Color("ff9ab0"), Color("7a4a2a")]},
	"decor_maple_syrup": {"name": "Maple Syrup", "rarity": "common", "collection": "world_canada", "r": 0.22,
		"desc": "A glass jug of amber maple syrup with an orange leaf on its paper label and maple-leaf sugar candies, on a checked cloth.", "swatch": [Color("c8701e"), Color("b8301e"), Color("e8a850")]},
	"decor_nanaimo_bars": {"name": "Nanaimo Bars", "rarity": "rare", "collection": "world_canada", "r": 0.22,
		"desc": "A plate of layered squares: a chocolate crumb base, sweet custard filling and a glossy chocolate top.", "swatch": [Color("4a2a16"), Color("f6dc80"), Color("3a2010")]},
	"decor_coconut_water": {"name": "Coconut Water", "rarity": "common", "collection": "world_caribbean", "r": 0.22,
		"desc": "A green coconut opened at the top with a pink straw and a little paper parasol, and a brown one cracked in half.", "swatch": [Color("5a9a3a"), Color("fbf6e6"), Color("ff6aa0")]},
	"decor_tropical_fruit": {"name": "Tropical Fruit", "rarity": "rare", "collection": "world_caribbean", "r": 0.24,
		"desc": "A platter of pineapple, a mango cut like a hedgehog, half a papaya with its seeds, bananas and star fruit.", "swatch": [Color("e8a830"), Color("f8902a"), Color("f86a3a")]},
	"decor_lamingtons": {"name": "Lamingtons", "rarity": "common", "collection": "world_australia", "r": 0.22,
		"desc": "Squares of sponge dipped in chocolate and rolled in coconut, one cut to show a line of jam.", "swatch": [Color("4a2a1a"), Color("fbf8f0"), Color("f6dc90")]},
	"decor_pavlova": {"name": "Pavlova", "rarity": "rare", "collection": "world_australia", "r": 0.24,
		"desc": "A crisp meringue nest piled with cream, strawberries, kiwi slices and passionfruit.", "swatch": [Color("fbf6ee"), Color("e8243a"), Color("6ab83a")]},
	"decor_hokey_pokey": {"name": "Hokey Pokey", "rarity": "common", "collection": "world_nz", "r": 0.22,
		"desc": "Two cones of vanilla ice cream studded with golden honeycomb toffee in a wire stand, with broken slabs of honeycomb beside them.", "swatch": [Color("fbf2dc"), Color("f0b03a"), Color("d8a060")]},
	"decor_green_mussels": {"name": "Green Mussels", "rarity": "rare", "collection": "world_nz", "r": 0.22,
		"desc": "A black pot of steamed green-lipped mussels, shells open on golden flesh, with lemon wedges.", "swatch": [Color("2a3a2a"), Color("5ac04a"), Color("f8e050")]},
	"decor_flower_lei": {"name": "Flower Lei", "rarity": "common", "collection": "world_polynesia", "r": 0.22,
		"desc": "A woven basket heaped with plumeria in white, pink and gold, and a flower garland draped over its rim.", "swatch": [Color("fbf6ee"), Color("ff9ab0"), Color("f8d040")]},
	"decor_poke_bowl": {"name": "Poke Bowl", "rarity": "rare", "collection": "world_polynesia", "r": 0.22,
		"desc": "A blue bowl of rice topped with cubes of fish and mango, avocado slices, seaweed salad, edamame and sesame, with chopsticks on a rest.", "swatch": [Color("e8504a"), Color("a8d070"), Color("2a6aa8")]},
	"decor_mint_tea_tray": {"name": "Mint Tea Tray", "rarity": "rare", "collection": "world_morocco", "r": 0.2,
		"desc": "A silver teapot with a long curved spout on an engraved brass tray, painted glasses of steaming mint tea, a sprig of mint and a bowl of sugar.", "swatch": [Color("dfe2ea"), Color("e0b040"), Color("2a8a6a")]},
	"decor_tagine": {"name": "Tagine", "rarity": "common", "collection": "world_morocco", "r": 0.2,
		"desc": "A glazed green dish under a tall painted terracotta lid, steam curling from its knob, with round bread, olives and preserved lemon beside it.", "swatch": [Color("c8643a"), Color("1f7a6a"), Color("d8a050")]},
	"decor_chai_mandazi": {"name": "Chai & Mandazi", "rarity": "rare", "collection": "world_kenya", "r": 0.18,
		"desc": "A white enamel mug of steaming milky chai with a blue rim and a plate of golden mandazi, on a striped cloth.", "swatch": [Color("f6f4ee"), Color("d8963a"), Color("2a5ab8")]},
	"decor_sisal_basket": {"name": "Sisal Basket", "rarity": "common", "collection": "world_kenya", "r": 0.13,
		"desc": "A woven sisal basket in bands of natural, red, orange, black and teal, with a leather rim and handles and a folded printed cloth on top.", "swatch": [Color("d8c090"), Color("c83a2a"), Color("7a4a26")]},
	"decor_jollof_pot": {"name": "Jollof Pot", "rarity": "rare", "collection": "world_nigeria", "r": 0.2,
		"desc": "A black iron pot heaped with steaming orange-red jollof rice, fried plantain slices round the plate, a tomato and a yellow pepper.", "swatch": [Color("e0602a"), Color("2a2628"), Color("e89a2a")]},
	"decor_suya_skewers": {"name": "Suya Skewers", "rarity": "common", "collection": "world_nigeria", "r": 0.17,
		"desc": "Three skewers of grilled spiced meat on a sheet of paper, with onion rings, tomato slices and a little heap of ground spice.", "swatch": [Color("8a3a1a"), Color("c8642a"), Color("f4ece8")]},
	"decor_rooibos_rusks": {"name": "Rooibos & Rusks", "rarity": "rare", "collection": "world_south_africa", "r": 0.17,
		"desc": "A glass mug of steaming red rooibos with a slice of lemon, crunchy rusks on the plate and a little pot of honey.", "swatch": [Color("c84a1a"), Color("d8a868"), Color("f6c838")]},
	"decor_koeksisters": {"name": "Koeksisters", "rarity": "common", "collection": "world_south_africa", "r": 0.16,
		"desc": "A plate of twisted, syrup-glazed plaits of fried dough with a little jug of syrup and a scatter of coconut.", "swatch": [Color("c8781e"), Color("f6f2ea"), Color("2a6a4a")]},
	"decor_kelewele": {"name": "Kelewele", "rarity": "common", "collection": "world_ghana", "r": 0.16,
		"desc": "A bowl heaped with cubes of spicy fried plantain, roasted peanuts on the side and a toothpick for picking.", "swatch": [Color("d8701e"), Color("f6f0e2"), Color("c8a070")]},
	"decor_fufu_soup": {"name": "Fufu & Soup", "rarity": "rare", "collection": "world_ghana", "r": 0.18,
		"desc": "A bowl of steaming red-orange light soup with a smooth white ball of fufu, fish and garden eggs, a pepper beside it.", "swatch": [Color("d8501e"), Color("fbf6ea"), Color("2a6a8a")]},
	"decor_coffee_ceremony": {"name": "Coffee Ceremony", "rarity": "rare", "collection": "world_ethiopia", "r": 0.18,
		"desc": "A clay coffee pot on a little brazier of glowing coals, six small cups on a low table and a basket of popcorn, all on fresh green grass.", "swatch": [Color("2a2220"), Color("fbfaf4"), Color("5aa040")]},
	"decor_injera_platter": {"name": "Injera Platter", "rarity": "common", "collection": "world_ethiopia", "r": 0.17,
		"desc": "A round platter of spongy injera topped with dollops of red, golden, green and brown stews, more injera rolled up at the side.", "swatch": [Color("d8b888"), Color("a8301e"), Color("e8a830")]},
	"decor_vanilla_pods": {"name": "Vanilla Pods", "rarity": "rare", "collection": "world_madagascar", "r": 0.16,
		"desc": "A bundle of long dark vanilla pods tied with raffia on a woven mat, a pale vanilla orchid and a leaf beside them.", "swatch": [Color("3a2418"), Color("e8ecb0"), Color("d8b878")]},
	"decor_lychee_bowl": {"name": "Lychee Bowl", "rarity": "common", "collection": "world_madagascar", "r": 0.16,
		"desc": "A woven bowl heaped with bumpy red lychees, two peeled ones beside it and a sprig of leaves.", "swatch": [Color("d8303a"), Color("f6f2ea"), Color("d8b878")]},
	"decor_dallah_dates": {"name": "Dallah & Dates", "rarity": "rare", "collection": "world_arabia", "r": 0.17,
		"desc": "A brass coffee pot with a long beak of a spout, steaming, three small cups and a plate of glossy dates.", "swatch": [Color("e0b040"), Color("6a2a14"), Color("fbfaf4")]},
	"decor_spice_sacks": {"name": "Spice Sacks", "rarity": "common", "collection": "world_arabia", "r": 0.15,
		"desc": "Three little open sacks of saffron red, turmeric gold and green cardamom, a wooden scoop and a few cinnamon sticks.", "swatch": [Color("e0402a"), Color("f0c020"), Color("7aa040")]},
}

static func exists(slug: String) -> bool:
	return STYLES.has(slug)


## The footprint radius once stood up (spacing and keep-out checks).
static func radius(slug: String) -> float:
	return float(STYLES.get(slug, {}).get("r", 0.35)) * SCALE


# --- Places -----------------------------------------------------------------------------------

## A place in a zone as a point on the ground beside white's half (y = 0).
static func point(zone: String, u: float, v: float) -> Vector3:
	var rect: Rect2 = ZONES.get(zone, ZONES["L"])
	var x := rect.end.x - u * rect.size.x if zone == "L" else rect.position.x + u * rect.size.x
	return Vector3(x, 0.0, rect.position.y + v * rect.size.y)


## The place nearest a point (e.g. under the pointer while dragging): [zone, u, v], clamped in.
static func place_of(p: Vector3) -> Array:
	var zone := "L" if p.x < 0.0 else "R"
	var rect: Rect2 = ZONES[zone]
	var u := (rect.end.x - p.x) / rect.size.x if zone == "L" else (p.x - rect.position.x) / rect.size.x
	return [zone, clampf(u, 0.0, 1.0), clampf((p.z - rect.position.y) / rect.size.y, 0.0, 1.0)]


static func item_point(item: Dictionary) -> Vector3:
	return point(str(item.get("zone", "L")), float(item.get("u", 0.5)), float(item.get("v", 0.5)))


## Whether `slug` can stand at `p`: inside its zone, clear of the keep-out rects (XZ, this side's
## frame) and at least GAP from the decors in `others` ({slug, zone, u, v} each).
static func fits(slug: String, p: Vector3, others: Array, keep_out: Array) -> bool:
	var r := radius(slug)
	var rect: Rect2 = ZONES["L" if p.x < 0.0 else "R"]
	var inner := rect.grow(-r)
	var c := Vector2(p.x, p.z)
	if not inner.has_point(c):
		return false
	for box: Rect2 in keep_out:
		var nearest := Vector2(clampf(c.x, box.position.x, box.end.x), clampf(c.y, box.position.y, box.end.y))
		if nearest.distance_to(c) < r:
			return false
	for other: Dictionary in others:
		var q := item_point(other)
		if Vector2(q.x, q.z).distance_to(c) < r + radius(str(other["slug"])) + GAP:
			return false
	return true


## The free place nearest the one asked for, searching a grid over both zones; [] when there's no
## room at all (a crowded arena).
static func settle(slug: String, zone: String, u: float, v: float, others: Array, keep_out: Array) -> Array:
	var wanted := point(zone, u, v)
	if fits(slug, wanted, others, keep_out):
		return [zone, u, v]
	var best: Array = []
	var best_d := INF
	for z: String in ZONES:
		var rect: Rect2 = ZONES[z]
		var x := rect.position.x + 0.1
		while x < rect.end.x:
			var y := rect.position.y + 0.1
			while y < rect.end.y:
				var p := Vector3(x, 0.0, y)
				var d := p.distance_squared_to(wanted)
				if d < best_d and fits(slug, p, others, keep_out):
					best_d = d
					best = place_of(p)
				y += 0.3
			x += 0.3
	return best


## Where a new decor goes: the first free place in FIRST_PLACES, else anywhere free ([] if none).
static func free_place(slug: String, others: Array, keep_out: Array) -> Array:
	for at: Array in FIRST_PLACES:
		if fits(slug, point(at[0], at[1], at[2]), others, keep_out):
			return at.duplicate()
	return settle(slug, FIRST_PLACES[0][0], FIRST_PLACES[0][1], FIRST_PLACES[0][2], others, keep_out)


## A valid `decors` loadout value: {items: [{slug, zone, u, v}]}, at most MAX_ITEMS known items.
## With `keep_out` (the arena's props, this side's frame) clashing ones settle somewhere free, or
## stay away if there's no room.
static func sanitize(config: Variant, keep_out := []) -> Dictionary:
	var items: Array = []
	var raw_items: Variant = config.get("items") if config is Dictionary else null
	if raw_items is Array:
		for raw: Variant in raw_items:
			if items.size() >= MAX_ITEMS:
				break
			if not raw is Dictionary or not exists(str(raw.get("slug", ""))):
				continue
			var slug := str(raw["slug"])
			var zone := str(raw.get("zone", ""))
			var u: Variant = raw.get("u")
			var v: Variant = raw.get("v")
			var at: Array
			if ZONES.has(zone) and (u is float or u is int) and (v is float or v is int):
				at = settle(slug, zone, clampf(float(u), 0.0, 1.0), clampf(float(v), 0.0, 1.0), items, keep_out)
			else:
				at = free_place(slug, items, keep_out)
			if at.is_empty():
				continue
			items.append({"slug": slug, "zone": at[0], "u": snappedf(at[1], 0.0001), "v": snappedf(at[2], 0.0001)})
	return {"items": items}


## One to three random decors (practice opponents, the menu's showcase). `owned` filters them.
static func random_config(owned := Callable()) -> Dictionary:
	var pool: Array = STYLES.keys().filter(func(slug: String) -> bool:
		return (not owned.is_valid() or owned.call(slug)) and str(STYLES[slug].get("season", "")) == "")
	var items: Array = []
	for i in randi_range(1, 3):
		if pool.is_empty():
			break
		var slug: String = pool.pick_random()
		pool.erase(slug)
		var at := free_place(slug, items, [])
		if not at.is_empty():
			items.append({"slug": slug, "zone": at[0], "u": at[1], "v": at[2]})
	return {"items": items}


static func zone_name(zone: String) -> String:
	return "Left of the board" if zone == "L" else "Right of the board"


# --- Models -----------------------------------------------------------------------------------

## A ready-to-place decor, modelled small (Decors3D stands it up at SCALE). Faces +Z (toward its
## owner); stands on y = 0. Moving parts carry meta "anim".
static func create(slug: String) -> Node3D:
	return ToppersLibrary.build("decor/" + slug, _spec(slug))


static func _p(color: Variant, maker: Callable, pos: Vector3, basis := Basis.IDENTITY, hull := OUTLINE) -> Dictionary:
	return ToppersLibrary._p(color, maker, pos, basis, hull)


static func _c(hex: String, shine := 0.25, glow := 0.0, alpha := 1.0) -> Dictionary:
	return ToppersLibrary._c(hex, shine, glow, alpha)


static func _rot(axis: Vector3, angle: float) -> Basis:
	return Basis(axis.normalized(), angle)


## Part makers with the base (or the centre, for balls, capsules and rings) at `at`.
static func _cyl(color: Variant, r: float, h: float, at: Vector3, seg := 20, basis := Basis.IDENTITY, hull := OUTLINE) -> Dictionary:
	return _p(color, ShapeKit.cylinder(r, r, h, seg), at + basis * Vector3(0, h * 0.5, 0), basis, hull)


static func _tube(color: Variant, top: float, bottom: float, h: float, at: Vector3, seg := 20, basis := Basis.IDENTITY) -> Dictionary:
	return _p(color, ShapeKit.cylinder(top, bottom, h, seg), at + basis * Vector3(0, h * 0.5, 0), basis)


static func _box(color: Variant, size: Vector3, at: Vector3, basis := Basis.IDENTITY, corner := 0.03, hull := OUTLINE) -> Dictionary:
	return _p(color, ShapeKit.box(size, corner, corner * 0.5), at + basis * Vector3(0, size.y * 0.5, 0), basis, hull)


static func _ball(color: Variant, r: float, at: Vector3, height := -1.0, hull := OUTLINE) -> Dictionary:
	return _p(color, ShapeKit.sphere(r, height, 14), at, Basis.IDENTITY, hull)


static func _cone(color: Variant, r: float, h: float, at: Vector3, basis := Basis.IDENTITY) -> Dictionary:
	return _p(color, ShapeKit.cone(r, h, 16), at + basis * Vector3(0, h * 0.5, 0), basis)


static func _ring(color: Variant, inner: float, outer: float, at: Vector3, basis := Basis.IDENTITY) -> Dictionary:
	return _p(color, ShapeKit.torus(inner, outer, 24, 8), at, basis)


static func _cap(color: Variant, r: float, h: float, at: Vector3, basis := Basis.IDENTITY) -> Dictionary:
	return _p(color, ShapeKit.capsule(r, h, 12), at, basis)


static func _disc(color: Variant, r: float, h: float, at: Vector3) -> Dictionary:
	return _cyl(color, r, h, at, 24)


## Steam rising off something hot: a wisp of three small puffs above `at`, one after another, so it
## never reads as a ball floating over the dish. `size` shrinks it for small cups.
static func _steam(at: Vector3, size := 1.0) -> Array:
	var puff := _c("ffffff", 0.0, 0.0, 0.6)
	var wisp := []
	for k in 3:
		wisp.append({"at": at + Vector3(0.012 * (k - 1), 0, 0.008 * (k % 2)) * size, "parts": [_ball(puff, (0.03 - k * 0.004) * size, Vector3.ZERO, -1.0, 0.0)],
			"anim": {"kind": "steam", "speed": 0.5, "amount": 0.3 * size, "phase": k / 3.0}})
	return wisp


## A flickering flame with its base at `at`.
static func _flame(at: Vector3, size := 1.0) -> Dictionary:
	return {"at": at, "parts": [_p(_c("ffcf3f", 0.0, 2.2), ShapeKit.sphere(0.035 * size, 0.08 * size, 10), Vector3(0, 0.03 * size, 0), Basis.IDENTITY, 0.0)],
		"anim": {"kind": "flicker", "speed": 9.0, "amount": 0.18}}


## A glowing part (lamps, screens, neon).
static func _glow(hex: String, energy := 1.6) -> Dictionary:
	return _c(hex, 0.0, energy)


# --- Item recipes -----------------------------------------------------------------------------
# One static function per item, named after its slug without "decor_" (decor_desk_lamp ->
# _desk_lamp), returning {parts, anims?}. Units: about a toy's size; Decors3D scales them by SCALE.

static func _spec(slug: String) -> Dictionary:
	if not _built.has(slug):
		var script: Script = load("res://core/cosmetics/DecorLibrary.gd")
		var spec: Variant = null
		if exists(slug):
			spec = WorldProps.decor(slug) if WorldProps.has_decor(slug) else script.call("_" + slug.trim_prefix("decor_"))  # World Cultures toys live there.
		_built[slug] = spec if spec is Dictionary else {"parts": [_box("c8944a", Vector3(0.4, 0.3, 0.4), Vector3.ZERO)]}
	return _built[slug]


# Desk and study

static func _desk_lamp() -> Dictionary:
	var red := _c("e8344e", 0.4)
	var arm := _c("1d1736", 0.3)
	return {"parts": [
		_disc(red, 0.22, 0.06, Vector3.ZERO),
		_cap(arm, 0.025, 0.42, Vector3(0.0, 0.25, -0.04), _rot(Vector3.RIGHT, -0.35)),
		_ball(arm, 0.04, Vector3(0.0, 0.44, -0.11)),
		_cap(arm, 0.025, 0.36, Vector3(0.0, 0.55, 0.0), _rot(Vector3.RIGHT, 1.0)),
		_tube(red, 0.07, 0.17, 0.18, Vector3(0.0, 0.5, 0.15), 20, _rot(Vector3.RIGHT, 0.5)),
		_ball(_glow("ffe9a8", 2.0), 0.06, Vector3(0.0, 0.5, 0.2), -1.0, 0.0),
	]}


static func _bankers_lamp() -> Dictionary:
	var brass := _c("d8a03a", 0.8)
	return {"parts": [
		_tube(brass, 0.08, 0.2, 0.08, Vector3.ZERO),
		_cyl(brass, 0.025, 0.36, Vector3(0, 0.08, 0)),
		_p(_c("1f7a55", 0.6), ShapeKit.cylinder(0.12, 0.12, 0.4, 20), Vector3(0, 0.46, 0), _rot(Vector3.BACK, PI / 2.0)),
		_box(_glow("ffe9a8", 1.4), Vector3(0.34, 0.02, 0.14), Vector3(0, 0.38, 0), Basis.IDENTITY, 0.01, 0.0),
		_ball(brass, 0.03, Vector3(0.12, 0.3, 0.08)),
	]}


static func _book(color: String, size: Vector3, at: Vector3, yaw := 0.0) -> Array:
	var b := _rot(Vector3.UP, yaw)
	return [_box(color, size, at, b, 0.02), _box("fff8ec", Vector3(size.x - 0.03, size.y - 0.03, size.z + 0.005), at + Vector3(0, 0.015, 0), b, 0.01, 0.0)]


static func _book_stack() -> Dictionary:
	var parts: Array = []
	parts.append_array(_book("3d8bff", Vector3(0.5, 0.1, 0.36), Vector3.ZERO, 0.1))
	parts.append_array(_book("e8344e", Vector3(0.44, 0.09, 0.32), Vector3(0, 0.1, 0), -0.15))
	parts.append_array(_book("ffcf3f", Vector3(0.38, 0.08, 0.28), Vector3(0, 0.19, 0), 0.25))
	parts.append(_cyl(_c("e8344e", 0.4), 0.06, 0.06, Vector3(0.05, 0.27, 0.02)))
	return {"parts": parts}


static func _bookends() -> Dictionary:
	var brass := _c("d8a03a", 0.8)
	var parts: Array = [_box(brass, Vector3(0.05, 0.36, 0.26), Vector3(-0.36, 0, 0)), _box(brass, Vector3(0.05, 0.36, 0.26), Vector3(0.36, 0, 0))]
	var colors := ["8b5cf6", "27c98f", "e8344e", "3d8bff", "ffcf3f", "ff8a1f"]
	for i in 6:
		var h := 0.26 + 0.04 * sin(i * 1.7)
		parts.append(_box(colors[i], Vector3(0.09, h, 0.24), Vector3(-0.27 + i * 0.105, 0, 0), _rot(Vector3.BACK, 0.12 if i == 5 else 0.0), 0.015))
	return {"parts": parts}


static func _open_book() -> Dictionary:
	return {"parts": [
		_box("b77a45", Vector3(0.6, 0.03, 0.4), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_box("fff8ec", Vector3(0.28, 0.04, 0.36), Vector3(-0.145, 0.03, 0), _rot(Vector3.BACK, 0.12), 0.01),
		_box("fff8ec", Vector3(0.28, 0.04, 0.36), Vector3(0.145, 0.03, 0), _rot(Vector3.BACK, -0.12), 0.01),
		_box("1d1736", Vector3(0.18, 0.005, 0.02), Vector3(-0.15, 0.085, -0.06), _rot(Vector3.BACK, 0.12), 0.0, 0.0),
		_box("1d1736", Vector3(0.18, 0.005, 0.02), Vector3(-0.15, 0.085, 0.02), _rot(Vector3.BACK, 0.12), 0.0, 0.0),
		_box("e8344e", Vector3(0.03, 0.005, 0.2), Vector3(0.0, 0.07, 0.18), Basis.IDENTITY, 0.0, 0.0),
	]}


static func _globe() -> Dictionary:
	var stand := _c("d8a03a", 0.7)
	return {"parts": [_tube(stand, 0.06, 0.16, 0.06, Vector3.ZERO), _cyl(stand, 0.02, 0.18, Vector3(0, 0.06, 0)),
		_ring(stand, 0.22, 0.245, Vector3(0, 0.46, 0), _rot(Vector3.BACK, 0.4) * _rot(Vector3.RIGHT, PI / 2.0))],
		"anims": [{"at": Vector3(0, 0.46, 0), "parts": [
			_ball(_c("3d8bff", 0.4), 0.2, Vector3.ZERO),
			_ball("27c98f", 0.09, Vector3(0.09, 0.08, 0.1), 0.1),
			_ball("27c98f", 0.08, Vector3(-0.1, -0.05, 0.08), 0.1),
		], "anim": {"kind": "spin", "speed": 0.4}}]}


static func _antique_globe() -> Dictionary:
	var wood := _c("8a5a2a", 0.3)
	var brass := _c("d8a03a", 0.8)
	var parts: Array = [_disc(wood, 0.24, 0.05, Vector3.ZERO)]
	for i in 3:
		var a := TAU * i / 3.0
		parts.append(_cap(wood, 0.025, 0.3, Vector3(cos(a) * 0.12, 0.17, sin(a) * 0.12), _rot(Vector3(-sin(a), 0, cos(a)), 0.25)))
	parts.append(_ring(wood, 0.25, 0.29, Vector3(0, 0.32, 0)))
	parts.append(_ring(brass, 0.25, 0.27, Vector3(0, 0.55, 0), _rot(Vector3.RIGHT, PI / 2.0)))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.55, 0), "parts": [
		_ball(_c("e8c98a", 0.3), 0.23, Vector3.ZERO),
		_ball("b07a3a", 0.1, Vector3(0.1, 0.1, 0.12), 0.12),
		_ball("b07a3a", 0.09, Vector3(-0.12, -0.06, 0.1), 0.1),
	], "anim": {"kind": "spin", "speed": 0.25}}]}


static func _pencil_cup() -> Dictionary:
	var parts: Array = [_tube(_c("27c98f", 0.3), 0.12, 0.11, 0.24, Vector3.ZERO)]
	var colors := ["ffcf3f", "e8344e", "3d8bff", "ff8a1f"]
	for i in 4:
		var a := TAU * i / 4.0 + 0.3
		parts.append(_cyl(colors[i], 0.022, 0.34, Vector3(cos(a) * 0.05, 0.08, sin(a) * 0.05), 6, _rot(Vector3(-sin(a), 0, cos(a)), 0.15)))
	return {"parts": parts}


static func _hourglass() -> Dictionary:
	var wood := _c("b77a45", 0.3)
	var glass := _c("cfeaff", 0.6, 0.0, 0.45)
	var parts: Array = [_disc(wood, 0.17, 0.05, Vector3.ZERO), _disc(wood, 0.17, 0.05, Vector3(0, 0.5, 0))]
	for i in 3:
		var a := TAU * i / 3.0
		parts.append(_cyl(wood, 0.018, 0.45, Vector3(cos(a) * 0.14, 0.05, sin(a) * 0.14), 8))
	parts.append(_tube(glass, 0.02, 0.12, 0.22, Vector3(0, 0.05, 0)))
	parts.append(_tube(glass, 0.12, 0.02, 0.22, Vector3(0, 0.27, 0)))
	parts.append(_tube("ffe2a0", 0.07, 0.11, 0.09, Vector3(0, 0.05, 0)))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.38, 0), "parts": [_tube("ffe2a0", 0.015, 0.06, 0.06, Vector3.ZERO)],
		"anim": {"kind": "pulse", "speed": 1.5, "amount": 0.2}}]}


static func _alarm_clock() -> Dictionary:
	var red := _c("e8344e", 0.5)
	var face_basis := _rot(Vector3.RIGHT, PI / 2.0)
	return {"parts": [
		_p(red, ShapeKit.cylinder(0.18, 0.18, 0.1, 24), Vector3(0, 0.24, 0), face_basis),
		_p("fff8ec", ShapeKit.cylinder(0.15, 0.15, 0.02, 24), Vector3(0, 0.24, 0.052), face_basis, 0.0),
		_ball(red, 0.06, Vector3(-0.12, 0.42, 0), 0.07), _ball(red, 0.06, Vector3(0.12, 0.42, 0), 0.07),
		_cyl("1d1736", 0.02, 0.08, Vector3(-0.1, 0.0, 0)), _cyl("1d1736", 0.02, 0.08, Vector3(0.1, 0.0, 0)),
	], "anims": [{"at": Vector3(0, 0.24, 0.065), "parts": [_box("1d1736", Vector3(0.016, 0.12, 0.01), Vector3.ZERO, Basis.IDENTITY, 0.0, 0.0)],
		"anim": {"kind": "spin_z", "speed": -1.2}}]}


static func _chess_clock() -> Dictionary:
	var wood := _c("6b3e22", 0.3)
	var face := _rot(Vector3.RIGHT, PI / 2.0)
	return {"parts": [
		_box(wood, Vector3(0.6, 0.26, 0.2), Vector3.ZERO),
		_p("fff8ec", ShapeKit.cylinder(0.09, 0.09, 0.02, 20), Vector3(-0.14, 0.13, 0.105), face, 0.0),
		_p("fff8ec", ShapeKit.cylinder(0.09, 0.09, 0.02, 20), Vector3(0.14, 0.13, 0.105), face, 0.0),
		_box("1d1736", Vector3(0.01, 0.07, 0.005), Vector3(-0.14, 0.13, 0.117), Basis.IDENTITY, 0.0, 0.0),
		_box("1d1736", Vector3(0.01, 0.07, 0.005), Vector3(0.14, 0.13, 0.117), _rot(Vector3.BACK, 1.1), 0.0, 0.0),
		_cyl(_c("e8344e", 0.4), 0.04, 0.06, Vector3(-0.16, 0.26, 0)), _cyl(_c("1d1736", 0.4), 0.04, 0.03, Vector3(0.16, 0.26, 0)),
	]}


static func _inkwell() -> Dictionary:
	return {"parts": [
		_tube(_c("1d1736", 0.7), 0.06, 0.13, 0.14, Vector3.ZERO),
		_cyl("1d1736", 0.05, 0.04, Vector3(0, 0.14, 0)),
		_p("fff8ec", ShapeKit.prism(PackedVector2Array([Vector2(0, -0.22), Vector2(0.05, -0.05), Vector2(0.045, 0.16), Vector2(0, 0.24), Vector2(-0.035, 0.16), Vector2(-0.05, -0.05)]), 0.02, 0.005),
			Vector3(0.04, 0.38, 0), _rot(Vector3.BACK, -0.35)),
	]}


static func _magnifier() -> Dictionary:
	var brass := _c("d8a03a", 0.8)
	var tilt := _rot(Vector3.RIGHT, -1.2)
	return {"parts": [
		_disc("6b3e22", 0.2, 0.04, Vector3(0.05, 0, 0)),
		_ring(brass, 0.13, 0.16, Vector3(0, 0.2, -0.02), tilt),
		_p(_c("cfeaff", 0.8, 0.0, 0.5), ShapeKit.cylinder(0.135, 0.135, 0.015, 24), Vector3(0, 0.2, -0.02), tilt, 0.0),
		_cyl("6b3e22", 0.028, 0.24, Vector3(0.0, 0.04, 0.16), 10, _rot(Vector3.RIGHT, 1.2)),
	]}


static func _typewriter() -> Dictionary:
	var body := _c("27c98f", 0.4)
	var parts: Array = [
		_box(body, Vector3(0.62, 0.18, 0.46), Vector3.ZERO),
		_box(body, Vector3(0.62, 0.12, 0.2), Vector3(0, 0.18, -0.1)),
		_cyl("1d1736", 0.05, 0.7, Vector3(-0.35, 0.33, -0.12), 12, _rot(Vector3.BACK, -PI / 2.0)),
		_box("fff8ec", Vector3(0.36, 0.26, 0.01), Vector3(0, 0.33, -0.14), _rot(Vector3.RIGHT, -0.2), 0.0),
	]
	for row in 3:
		for k in 6:
			parts.append(_cyl("1d1736", 0.022, 0.03, Vector3(-0.2 + k * 0.08, 0.18, 0.06 + row * 0.06 - 0.04), 8))
	return {"parts": parts}


static func _old_camera() -> Dictionary:
	var face := _rot(Vector3.RIGHT, PI / 2.0)
	return {"parts": [
		_box(_c("1d1736", 0.3), Vector3(0.44, 0.26, 0.2), Vector3.ZERO),
		_box(_c("c7d0db", 0.8), Vector3(0.44, 0.06, 0.2), Vector3(0, 0.26, 0)),
		_p(_c("1d1736", 0.5), ShapeKit.cylinder(0.1, 0.11, 0.12, 20), Vector3(0, 0.13, 0.15), face),
		_p(_c("8fe0ff", 0.9), ShapeKit.cylinder(0.075, 0.075, 0.02, 20), Vector3(0, 0.13, 0.215), face, 0.0),
		_cyl(_c("e8344e", 0.4), 0.03, 0.04, Vector3(0.14, 0.32, 0)),
		_box(_c("c7d0db", 0.8), Vector3(0.1, 0.06, 0.06), Vector3(-0.12, 0.32, 0)),
	]}


# Gadgets

static func _laptop() -> Dictionary:
	var shell := _c("c7d0db", 0.7)
	var lid := _rot(Vector3.RIGHT, -0.3)
	return {"parts": [
		_box(shell, Vector3(0.64, 0.035, 0.44), Vector3(0, 0, 0.06)),
		_box("1d1736", Vector3(0.56, 0.006, 0.22), Vector3(0, 0.035, 0.1), Basis.IDENTITY, 0.0, 0.0),
		_box(shell, Vector3(0.64, 0.42, 0.03), Vector3(0, 0.02, -0.16), lid),
		_box(_glow("3ad6ff", 1.2), Vector3(0.56, 0.34, 0.006), Vector3(0, 0.06, -0.14), lid, 0.0, 0.0),
	]}


static func _retro_tv() -> Dictionary:
	var wood := _c("b77a45", 0.3)
	var face := _rot(Vector3.RIGHT, PI / 2.0)
	return {"parts": [
		_cyl("1d1736", 0.025, 0.14, Vector3(-0.2, 0, 0.1), 8), _cyl("1d1736", 0.025, 0.14, Vector3(0.2, 0, 0.1), 8),
		_cyl("1d1736", 0.025, 0.14, Vector3(-0.2, 0, -0.1), 8), _cyl("1d1736", 0.025, 0.14, Vector3(0.2, 0, -0.1), 8),
		_box(wood, Vector3(0.62, 0.46, 0.4), Vector3(0, 0.12, 0)),
		_box(_glow("8fe0ff", 1.3), Vector3(0.42, 0.32, 0.02), Vector3(-0.06, 0.19, 0.2), Basis.IDENTITY, 0.06, 0.0),
		_p("1d1736", ShapeKit.cylinder(0.03, 0.03, 0.03, 12), Vector3(0.23, 0.42, 0.205), face),
		_p("1d1736", ShapeKit.cylinder(0.03, 0.03, 0.03, 12), Vector3(0.23, 0.32, 0.205), face),
		_cyl(_c("c7d0db", 0.8), 0.01, 0.34, Vector3(-0.04, 0.58, 0), 6, _rot(Vector3.BACK, 0.5)),
		_cyl(_c("c7d0db", 0.8), 0.01, 0.34, Vector3(0.04, 0.58, 0), 6, _rot(Vector3.BACK, -0.5)),
	]}


static func _retro_radio() -> Dictionary:
	var body := _c("ff9a3a", 0.4)
	var face := _rot(Vector3.RIGHT, PI / 2.0)
	var parts: Array = [
		_box(body, Vector3(0.58, 0.36, 0.24), Vector3.ZERO, Basis.IDENTITY, 0.08),
		_box("fff0d0", Vector3(0.26, 0.22, 0.02), Vector3(-0.1, 0.07, 0.12), Basis.IDENTITY, 0.04, 0.0),
		_p("6b3e22", ShapeKit.cylinder(0.06, 0.06, 0.03, 16), Vector3(0.16, 0.22, 0.125), face),
		_p("6b3e22", ShapeKit.cylinder(0.04, 0.04, 0.03, 16), Vector3(0.16, 0.08, 0.125), face),
		_box("6b3e22", Vector3(0.4, 0.03, 0.03), Vector3(0, 0.36, 0), Basis.IDENTITY, 0.01),
	]
	for i in 4:
		parts.append(_box("c8642a", Vector3(0.22, 0.012, 0.01), Vector3(-0.1, 0.11 + i * 0.045, 0.132), Basis.IDENTITY, 0.0, 0.0))
	return {"parts": parts}


static func _controller(at: Vector3, color: String, yaw: float) -> Array:
	var b := _rot(Vector3.UP, yaw)
	return [_box(color, Vector3(0.24, 0.05, 0.12), at, b, 0.04), _cyl("e8344e", 0.02, 0.02, at + b * Vector3(0.06, 0.05, 0.0), 8),
		_box("1d1736", Vector3(0.06, 0.01, 0.02), at + b * Vector3(-0.06, 0.05, 0), b, 0.0, 0.0)]


static func _game_console() -> Dictionary:
	var parts: Array = [
		_box(_c("c7d0db", 0.4), Vector3(0.46, 0.12, 0.3), Vector3(0, 0, -0.08)),
		_box("8b5cf6", Vector3(0.18, 0.04, 0.12), Vector3(-0.06, 0.12, -0.08), Basis.IDENTITY, 0.01),
		_cyl("e8344e", 0.025, 0.02, Vector3(0.14, 0.12, -0.02), 10),
	]
	parts.append_array(_controller(Vector3(-0.16, 0, 0.2), "8b5cf6", 0.3))
	parts.append_array(_controller(Vector3(0.18, 0, 0.22), "8b5cf6", -0.4))
	return {"parts": parts}


static func _headphones() -> Dictionary:
	var pink := _c("ff4f8b", 0.5)
	return {"parts": [
		_disc("1d1736", 0.14, 0.04, Vector3.ZERO), _cyl(_c("c7d0db", 0.8), 0.02, 0.36, Vector3(0, 0.04, 0), 8),
		_ring(pink, 0.13, 0.16, Vector3(0, 0.4, 0), _rot(Vector3.RIGHT, PI / 2.0)),
		_p(pink, ShapeKit.cylinder(0.08, 0.08, 0.06, 18), Vector3(-0.15, 0.3, 0), _rot(Vector3.BACK, PI / 2.0)),
		_p(pink, ShapeKit.cylinder(0.08, 0.08, 0.06, 18), Vector3(0.15, 0.3, 0), _rot(Vector3.BACK, PI / 2.0)),
	]}


static func _desk_fan() -> Dictionary:
	var blue := _c("7fd6ff", 0.4)
	var face := _rot(Vector3.RIGHT, PI / 2.0)
	var blades: Array = [_ball("fff8ec", 0.04, Vector3.ZERO)]
	for i in 4:
		var a := TAU * i / 4.0
		blades.append(_box(_c("fff8ec", 0.2), Vector3(0.06, 0.16, 0.012), Vector3(cos(a) * 0.08, sin(a) * 0.08 - 0.08, 0), _rot(Vector3.BACK, a - PI / 2.0), 0.02))
	return {"parts": [
		_disc(blue, 0.18, 0.05, Vector3.ZERO), _cyl(blue, 0.03, 0.3, Vector3(0, 0.05, 0), 10),
		_p(_c("c7d0db", 0.7), ShapeKit.torus(0.18, 0.2, 24, 6), Vector3(0, 0.46, 0.02), face, 0.01),
		_cyl("1d1736", 0.06, 0.08, Vector3(0, 0.46, -0.1), 14, _rot(Vector3.RIGHT, PI / 2.0)),
	], "anims": [{"at": Vector3(0, 0.46, 0.03), "parts": blades, "anim": {"kind": "spin_z", "speed": 9.0}}]}


static func _record_player() -> Dictionary:
	var wood := _c("b77a45", 0.3)
	return {"parts": [
		_box(wood, Vector3(0.62, 0.12, 0.5), Vector3.ZERO),
		_cyl(_c("c7d0db", 0.8), 0.02, 0.06, Vector3(0.24, 0.12, -0.16), 8),
		_box(_c("c7d0db", 0.8), Vector3(0.03, 0.02, 0.3), Vector3(0.2, 0.17, -0.04), _rot(Vector3.UP, 0.4), 0.01),
		_cyl("1d1736", 0.03, 0.03, Vector3(0.24, 0.12, 0.18), 10),
	], "anims": [{"at": Vector3(-0.06, 0.12, 0.0), "parts": [
		_disc(_c("1d1736", 0.7), 0.21, 0.02, Vector3.ZERO), _disc("e8344e", 0.07, 0.025, Vector3.ZERO),
		_box("fff8ec", Vector3(0.03, 0.005, 0.03), Vector3(0.05, 0.025, 0), Basis.IDENTITY, 0.0, 0.0),
	], "anim": {"kind": "spin", "speed": 3.5}}]}


static func _microphone() -> Dictionary:
	var metal := _c("c7d0db", 0.8)
	return {"parts": [
		_disc("1d1736", 0.18, 0.04, Vector3.ZERO), _cyl(metal, 0.02, 0.62, Vector3(0, 0.04, 0), 8),
		_cyl(metal, 0.016, 0.2, Vector3(0, 0.62, 0), 8, _rot(Vector3.RIGHT, 0.7)),
		_ball(_c("1d1736", 0.5), 0.07, Vector3(0, 0.78, 0.14), 0.12),
		_ring("ff4f8b", 0.05, 0.07, Vector3(0, 0.72, 0.1), _rot(Vector3.RIGHT, 0.7)),
	]}


static func _synth() -> Dictionary:
	var parts: Array = [
		_box(_c("2a1048", 0.4), Vector3(0.84, 0.08, 0.32), Vector3.ZERO, _rot(Vector3.RIGHT, -0.08)),
		_box(_c("2a1048", 0.4), Vector3(0.84, 0.1, 0.1), Vector3(0, 0.06, -0.12)),
	]
	for k in 10:
		parts.append(_box(_c("fff8ec", 0.3), Vector3(0.07, 0.03, 0.16), Vector3(-0.36 + k * 0.08, 0.08, 0.04), Basis.IDENTITY, 0.008, 0.0))
	for k in 4:
		parts.append(_cyl(_glow("ff4fa8" if k % 2 == 0 else "3ad6ff", 1.6), 0.025, 0.04, Vector3(-0.18 + k * 0.12, 0.16, -0.12), 10))
	return {"parts": parts}


static func _neon_sign() -> Dictionary:
	var bolt := PackedVector2Array([Vector2(0.06, 0.32), Vector2(-0.12, 0.0), Vector2(0.0, 0.0), Vector2(-0.08, -0.3), Vector2(0.12, 0.04), Vector2(0.0, 0.04)])
	return {"parts": [
		_box("1b2447", Vector3(0.6, 0.06, 0.2), Vector3.ZERO),
		_box(_c("1b2447", 0.5, 0.0, 0.8), Vector3(0.56, 0.62, 0.03), Vector3(0, 0.06, -0.06), Basis.IDENTITY, 0.03),
		_p(_glow("ff2bd6", 2.2), ShapeKit.prism(bolt, 0.03, 0.01), Vector3(-0.12, 0.38, -0.03)),
		_ring(_glow("6ff6ff", 2.0), 0.1, 0.125, Vector3(0.14, 0.38, -0.03), _rot(Vector3.RIGHT, PI / 2.0)),
	]}


static func _arcade_stick() -> Dictionary:
	var parts: Array = [
		_box(_c("2f3fbf", 0.4), Vector3(0.6, 0.12, 0.34), Vector3.ZERO, _rot(Vector3.RIGHT, -0.06)),
		_cyl("1d1736", 0.02, 0.16, Vector3(-0.16, 0.12, 0.02), 8), _ball(_c("e8344e", 0.6), 0.06, Vector3(-0.16, 0.3, 0.02)),
	]
	var colors := ["ffd23f", "e8344e", "27c98f", "3d8bff", "ff8a1f", "8b5cf6"]
	for i in 6:
		parts.append(_cyl(_c(colors[i], 0.5), 0.035, 0.03, Vector3(0.04 + (i % 3) * 0.09, 0.12, -0.04 + int(i / 3.0) * 0.1), 12))
	return {"parts": parts}


# Command post

static func _field_radio() -> Dictionary:
	var olive := _c("6f8f4e", 0.3)
	var face := _rot(Vector3.RIGHT, PI / 2.0)
	return {"parts": [
		_box(olive, Vector3(0.5, 0.36, 0.28), Vector3.ZERO, Basis.IDENTITY, 0.04),
		_box("3c4a2e", Vector3(0.44, 0.22, 0.02), Vector3(0, 0.08, 0.14), Basis.IDENTITY, 0.02),
		_p("1d1736", ShapeKit.cylinder(0.05, 0.05, 0.03, 16), Vector3(-0.12, 0.2, 0.16), face),
		_p(_glow("ffd23f", 1.4), ShapeKit.cylinder(0.025, 0.025, 0.03, 10), Vector3(0.0, 0.22, 0.16), face, 0.0),
		_p("1d1736", ShapeKit.cylinder(0.04, 0.04, 0.03, 16), Vector3(0.12, 0.2, 0.16), face),
		_cyl("1d1736", 0.012, 0.7, Vector3(0.18, 0.36, -0.06), 6, _rot(Vector3.BACK, -0.15)),
		_ball("1d1736", 0.025, Vector3(0.29, 1.05, -0.06)),
		_cap("1d1736", 0.04, 0.2, Vector3(-0.26, 0.2, 0.0)),
	]}


static func _pin_map() -> Dictionary:
	var parts: Array = [
		_box("8a5a2a", Vector3(0.9, 0.06, 0.66), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_box("e8d9a8", Vector3(0.82, 0.02, 0.58), Vector3(0, 0.06, 0), Basis.IDENTITY, 0.0, 0.0),
		_box("8fd8a8", Vector3(0.3, 0.005, 0.24), Vector3(-0.18, 0.08, -0.08), _rot(Vector3.UP, 0.3), 0.0, 0.0),
		_box("8fd8ff", Vector3(0.22, 0.005, 0.5), Vector3(0.24, 0.08, 0.02), Basis.IDENTITY, 0.0, 0.0),
	]
	var pins := [[-0.2, -0.1, "e8344e"], [-0.08, 0.12, "e8344e"], [0.1, -0.18, "3d8bff"], [0.22, 0.1, "3d8bff"], [-0.3, 0.16, "e8344e"]]
	for pin: Array in pins:
		parts.append(_cyl(_c("c7d0db", 0.8), 0.006, 0.08, Vector3(pin[0], 0.08, pin[1]), 6))
		parts.append(_ball(_c(pin[2], 0.5), 0.03, Vector3(pin[0], 0.17, pin[1])))
	return {"parts": parts}


static func _compass() -> Dictionary:
	var brass := _c("d8a03a", 0.8)
	return {"parts": [
		_disc(brass, 0.2, 0.08, Vector3.ZERO), _disc("fff8ec", 0.17, 0.085, Vector3.ZERO),
		_ring(brass, 0.04, 0.06, Vector3(0, 0.08, -0.22), _rot(Vector3.RIGHT, PI / 2.0)),
	], "anims": [{"at": Vector3(0, 0.09, 0), "parts": [
		_p(_c("e8344e", 0.4), ShapeKit.prism(PackedVector2Array([Vector2(0, 0.15), Vector2(0.03, 0), Vector2(-0.03, 0)]), 0.01, 0.003), Vector3.ZERO, _rot(Vector3.RIGHT, -PI / 2.0), 0.0),
		_p("1d1736", ShapeKit.prism(PackedVector2Array([Vector2(0, -0.15), Vector2(-0.03, 0), Vector2(0.03, 0)]), 0.01, 0.003), Vector3.ZERO, _rot(Vector3.RIGHT, -PI / 2.0), 0.0),
	], "anim": {"kind": "turn", "speed": 0.7, "amount": 0.5}}]}


static func _binoculars() -> Dictionary:
	var body := _c("3c4a2e", 0.3)
	var lens := _c("8fe0ff", 0.9)
	var lie := _rot(Vector3.RIGHT, PI / 2.0)
	return {"parts": [
		_p(body, ShapeKit.cylinder(0.07, 0.07, 0.32, 16), Vector3(-0.09, 0.08, 0), lie),
		_p(body, ShapeKit.cylinder(0.07, 0.07, 0.32, 16), Vector3(0.09, 0.08, 0), lie),
		_p(lens, ShapeKit.cylinder(0.055, 0.055, 0.01, 16), Vector3(-0.09, 0.08, 0.165), lie, 0.0),
		_p(lens, ShapeKit.cylinder(0.055, 0.055, 0.01, 16), Vector3(0.09, 0.08, 0.165), lie, 0.0),
		_box("1d1736", Vector3(0.12, 0.05, 0.1), Vector3(0, 0.07, -0.02)),
		_ring("1d1736", 0.2, 0.215, Vector3(0, 0.0, -0.12), Basis.IDENTITY),
	]}


static func _supply_crate() -> Dictionary:
	var wood := _c("b77a45", 0.2)
	var dark := _c("6b3e22", 0.2)
	var parts: Array = [_box(wood, Vector3(0.62, 0.44, 0.48), Vector3.ZERO, Basis.IDENTITY, 0.02)]
	for x: float in [-0.3, 0.3]:
		parts.append(_box(dark, Vector3(0.04, 0.46, 0.5), Vector3(x, -0.01, 0), Basis.IDENTITY, 0.01))
	parts.append(_box(dark, Vector3(0.66, 0.05, 0.05), Vector3(0, 0.2, 0.245), _rot(Vector3.BACK, 0.55), 0.01))
	parts.append(_box("1d1736", Vector3(0.18, 0.06, 0.005), Vector3(0, 0.3, 0.243), Basis.IDENTITY, 0.0, 0.0))
	return {"parts": parts}


static func _sandbags() -> Dictionary:
	var sand := _c("d8c48a", 0.1)
	var parts: Array = []
	for row in 3:
		var count := 3 - row
		for i in count:
			var x := (i - (count - 1) / 2.0) * 0.3
			parts.append(_p(sand, ShapeKit.capsule(0.09, 0.32, 12), Vector3(x, 0.08 + row * 0.15, 0), _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts}


static func _tin_soldier(at: Vector3, coat: String) -> Array:
	return [
		_cyl("1d1736", 0.07, 0.04, at, 14),
		_tube("1b3f8f", 0.05, 0.06, 0.16, at + Vector3(0, 0.04, 0), 12),
		_tube(coat, 0.06, 0.07, 0.16, at + Vector3(0, 0.2, 0), 12),
		_ball("ffd9b0", 0.05, at + Vector3(0, 0.42, 0)),
		_tube("1d1736", 0.045, 0.05, 0.12, at + Vector3(0, 0.45, 0), 12),
		_cyl(_c("c7d0db", 0.8), 0.008, 0.3, at + Vector3(0.08, 0.22, 0), 6),
	]


static func _toy_soldiers() -> Dictionary:
	var parts: Array = [_box("6f8f4e", Vector3(0.7, 0.03, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.01)]
	for i in 3:
		parts.append_array(_tin_soldier(Vector3(-0.22 + i * 0.22, 0.03, 0.0), "e8344e"))
	return {"parts": parts}


static func _jerrycan() -> Dictionary:
	var olive := _c("6f8f4e", 0.3)
	return {"parts": [
		_box(olive, Vector3(0.18, 0.42, 0.34), Vector3.ZERO, Basis.IDENTITY, 0.03),
		_box("3c4a2e", Vector3(0.19, 0.04, 0.3), Vector3(0, 0.2, 0), _rot(Vector3.RIGHT, 0.6), 0.01),
		_cyl(_c("c7d0db", 0.7), 0.035, 0.06, Vector3(0, 0.42, 0.1), 10),
		_box(olive, Vector3(0.06, 0.06, 0.16), Vector3(0, 0.42, -0.08), Basis.IDENTITY, 0.02),
	]}


static func _field_phone() -> Dictionary:
	var olive := _c("6f8f4e", 0.3)
	return {"parts": [
		_box(olive, Vector3(0.4, 0.22, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.03),
		_cap("1d1736", 0.035, 0.32, Vector3(0, 0.27, 0.0), _rot(Vector3.BACK, PI / 2.0)),
		_ball("1d1736", 0.05, Vector3(-0.15, 0.27, 0)), _ball("1d1736", 0.05, Vector3(0.15, 0.27, 0)),
		_cyl(_c("b77a45", 0.3), 0.02, 0.12, Vector3(0.2, 0.08, 0.1), 8, _rot(Vector3.BACK, -PI / 2.0)),
		_ball("b77a45", 0.03, Vector3(0.33, 0.08, 0.1)),
	]}


static func _helmet_crate() -> Dictionary:
	var parts: Array = _supply_crate()["parts"]
	parts.append(_ball(_c("5f7a3e", 0.3), 0.2, Vector3(0, 0.46, 0), 0.24))
	parts.append(_ring("3c4a2e", 0.19, 0.22, Vector3(0, 0.46, 0)))
	return {"parts": parts}


static func _periscope() -> Dictionary:
	var steel := _c("4f5a74", 0.6)
	return {"parts": [
		_disc("3c4a2e", 0.16, 0.05, Vector3.ZERO),
		_box(steel, Vector3(0.12, 0.62, 0.12), Vector3(0, 0.05, 0), Basis.IDENTITY, 0.02),
		_box(steel, Vector3(0.12, 0.12, 0.2), Vector3(0, 0.6, 0.04), Basis.IDENTITY, 0.02),
		_box(_c("8fe0ff", 0.9), Vector3(0.09, 0.08, 0.01), Vector3(0, 0.62, 0.145), Basis.IDENTITY, 0.0, 0.0),
		_box(steel, Vector3(0.12, 0.1, 0.16), Vector3(0, 0.08, -0.08), Basis.IDENTITY, 0.02),
	]}


static func _signal_lamp() -> Dictionary:
	var body := _c("3c4a2e", 0.4)
	var face := _rot(Vector3.RIGHT, PI / 2.0)
	return {"parts": [
		_disc(body, 0.15, 0.05, Vector3.ZERO), _cyl(body, 0.03, 0.2, Vector3(0, 0.05, 0), 8),
		_p(body, ShapeKit.cylinder(0.14, 0.12, 0.24, 18), Vector3(0, 0.38, -0.02), face),
		_box(body, Vector3(0.02, 0.2, 0.02), Vector3(0, 0.5, -0.02), Basis.IDENTITY, 0.0),
	], "anims": [{"at": Vector3(0, 0.38, 0.11), "parts": [
		_p(_glow("ffe066", 2.4), ShapeKit.cylinder(0.11, 0.11, 0.02, 18), Vector3.ZERO, face, 0.0)],
		"anim": {"kind": "pulse", "speed": 4.0, "amount": 0.25}}]}


static func _medal(at: Vector3, ribbon: String, metal: String) -> Array:
	return [_box(ribbon, Vector3(0.06, 0.1, 0.01), at + Vector3(0, 0.05, 0), Basis.IDENTITY, 0.0, 0.0),
		_p(_c(metal, 0.9), ShapeKit.cylinder(0.04, 0.04, 0.012, 16), at, _rot(Vector3.RIGHT, PI / 2.0), 0.01)]


static func _medal_case() -> Dictionary:
	var lid := _rot(Vector3.RIGHT, -0.4)
	var parts: Array = [
		_box(_c("8a2245", 0.3), Vector3(0.6, 0.08, 0.36), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_box(_c("8a2245", 0.3), Vector3(0.6, 0.36, 0.04), Vector3(0, 0.06, -0.18), lid, 0.02),
		_box(_c("2a1048", 0.1), Vector3(0.54, 0.3, 0.01), Vector3(0, 0.08, -0.155), lid, 0.0, 0.0),
	]
	var colors := [["e8344e", "ffcf3f"], ["3d8bff", "c7d0db"], ["27c98f", "e08e45"]]
	for i in 3:
		for p: Dictionary in _medal(Vector3(-0.16 + i * 0.16, 0.2, -0.12), colors[i][0], colors[i][1]):
			parts.append(p)
	return {"parts": parts}


static func _trophy_cup(at: Vector3, scale: float, metal: String) -> Array:
	var m := _c(metal, 0.9)
	return [_box("1d1736", Vector3(0.12, 0.05, 0.12) * scale, at), _cyl(m, 0.02 * scale, 0.08 * scale, at + Vector3(0, 0.05 * scale, 0), 8),
		_tube(m, 0.08 * scale, 0.03 * scale, 0.14 * scale, at + Vector3(0, 0.13 * scale, 0), 16)]


static func _trophy_shelf() -> Dictionary:
	var wood := _c("b77a45", 0.3)
	var parts: Array = [_box(wood, Vector3(0.84, 0.04, 0.26), Vector3.ZERO), _box(wood, Vector3(0.84, 0.04, 0.26), Vector3(0, 0.42, 0)),
		_box(wood, Vector3(0.04, 0.46, 0.26), Vector3(-0.4, 0, 0)), _box(wood, Vector3(0.04, 0.46, 0.26), Vector3(0.4, 0, 0)),
		_box(wood, Vector3(0.84, 0.46, 0.02), Vector3(0, 0, -0.12))]
	parts.append_array(_trophy_cup(Vector3(-0.24, 0.04, 0), 1.0, "c7d0db"))
	parts.append_array(_trophy_cup(Vector3(0, 0.04, 0), 1.4, "ffcf3f"))
	parts.append_array(_trophy_cup(Vector3(0.24, 0.04, 0), 1.0, "e08e45"))
	parts.append_array(_trophy_cup(Vector3(-0.15, 0.46, 0), 0.9, "ffcf3f"))
	return {"parts": parts}


static func _marching_drum() -> Dictionary:
	var red := _c("e8344e", 0.4)
	var parts: Array = [_cyl(red, 0.24, 0.3, Vector3(0, 0.02, 0), 24), _cyl("fff8ec", 0.245, 0.03, Vector3(0, 0.32, 0), 24),
		_cyl(_c("ffcf3f", 0.6), 0.25, 0.04, Vector3(0, 0.0, 0), 24), _cyl(_c("ffcf3f", 0.6), 0.25, 0.04, Vector3(0, 0.29, 0), 24)]
	for i in 8:
		var a := TAU * i / 8.0
		parts.append(_cyl("fff8ec", 0.008, 0.28, Vector3(cos(a) * 0.245, 0.03, sin(a) * 0.245), 4, _rot(Vector3(-sin(a), 0, cos(a)), 0.4 if i % 2 == 0 else -0.4)))
	parts.append(_cyl("b77a45", 0.015, 0.36, Vector3(-0.1, 0.34, 0.05), 8, _rot(Vector3.BACK, 1.2)))
	parts.append(_cyl("b77a45", 0.015, 0.36, Vector3(0.1, 0.34, -0.05), 8, _rot(Vector3.BACK, -1.1)))
	return {"parts": parts}


# Snacks and drinks

static func _mug(body: String, drink: String, steam := true) -> Dictionary:
	var spec := {"parts": [
		_tube(_c(body, 0.4), 0.13, 0.12, 0.26, Vector3.ZERO),
		_cyl(drink, 0.11, 0.01, Vector3(0, 0.24, 0), 20),
		_ring(_c(body, 0.4), 0.05, 0.075, Vector3(0.14, 0.13, 0), _rot(Vector3.RIGHT, PI / 2.0)),
	]}
	if steam:
		spec["anims"] = _steam(Vector3(0, 0.32, 0))
	return spec


static func _coffee_mug() -> Dictionary:
	return _mug("e8344e", "6b3e22")


static func _tea_set() -> Dictionary:
	var china := _c("fff8ec", 0.6)
	return {"parts": [
		_disc(china, 0.2, 0.025, Vector3.ZERO), _ring("3d8bff", 0.16, 0.18, Vector3(0, 0.026, 0)),
		_tube(china, 0.12, 0.07, 0.12, Vector3(0, 0.025, 0)), _cyl("c8944a", 0.105, 0.01, Vector3(0, 0.13, 0), 20),
		_ring(china, 0.035, 0.05, Vector3(0.13, 0.09, 0), _rot(Vector3.RIGHT, PI / 2.0)),
		_box(_c("e8d9a8", 0.2), Vector3(0.04, 0.05, 0.005), Vector3(-0.1, 0.06, 0.12), Basis.IDENTITY, 0.0, 0.0),
	], "anims": _steam(Vector3(0, 0.2, 0))}


static func _cocoa_mug() -> Dictionary:
	var spec := _mug("8fd8ff", "6b3e22")
	for i in 5:
		var a := TAU * i / 5.0
		spec["parts"].append(_box("fff8ec", Vector3(0.05, 0.04, 0.05), Vector3(cos(a) * 0.06, 0.24, sin(a) * 0.06), _rot(Vector3.UP, a), 0.015))
	return spec


static func _soda_can() -> Dictionary:
	var red := _c("e8344e", 0.6)
	return {"parts": [
		_cyl(red, 0.09, 0.3, Vector3.ZERO, 18), _cyl(_c("c7d0db", 0.8), 0.085, 0.02, Vector3(0, 0.3, 0), 18),
		_box("ffffff", Vector3(0.02, 0.16, 0.005), Vector3(0, 0.08, 0.09), _rot(Vector3.BACK, 0.5), 0.0, 0.0),
		_cyl("ffffff", 0.012, 0.22, Vector3(0.02, 0.28, 0), 6, _rot(Vector3.BACK, -0.3)),
	]}


static func _milkshake() -> Dictionary:
	var glass := _c("ff9ec7", 0.5)
	return {"parts": [
		_disc(_c("cfeaff", 0.6, 0.0, 0.6), 0.09, 0.03, Vector3.ZERO), _cyl(_c("cfeaff", 0.6), 0.02, 0.06, Vector3(0, 0.03, 0), 8),
		_tube(glass, 0.13, 0.07, 0.3, Vector3(0, 0.09, 0)),
		_ball("fff8ec", 0.11, Vector3(0, 0.42, 0), 0.12), _ball(_c("e8344e", 0.6), 0.04, Vector3(0, 0.5, 0)),
		_cyl("ff4f8b", 0.015, 0.3, Vector3(0.04, 0.36, 0), 6, _rot(Vector3.BACK, -0.25)),
	]}


static func _fruit_bowl() -> Dictionary:
	var parts: Array = [_tube(_c("fff8ec", 0.5), 0.3, 0.16, 0.14, Vector3.ZERO)]
	var fruit := [[-0.1, 0.0, "e8344e", 0.09], [0.1, 0.03, "ff9a1f", 0.09], [0.0, -0.1, "ffd23f", 0.08], [0.0, 0.1, "e8344e", 0.08]]
	for f: Array in fruit:
		parts.append(_ball(_c(f[2], 0.4), f[3], Vector3(f[0], 0.17, f[1])))
	for i in 5:
		parts.append(_ball(_c("8b5cf6", 0.5), 0.035, Vector3(-0.05 + (i % 3) * 0.04, 0.24 + int(i / 3.0) * 0.04, 0.02)))
	return {"parts": parts}


static func _cookie_plate() -> Dictionary:
	var parts: Array = [_disc(_c("fff8ec", 0.5), 0.26, 0.03, Vector3.ZERO)]
	var spots := [[-0.08, -0.05, 0.0], [0.09, -0.02, 0.0], [0.0, 0.09, 0.0], [0.01, 0.0, 0.04]]
	for s: Array in spots:
		parts.append(_cyl("e0a860", 0.09, 0.03, Vector3(s[0], 0.03 + s[2], s[1]), 16))
		for k in 3:
			parts.append(_ball("6b3e22", 0.014, Vector3(s[0] + cos(k * 2.1) * 0.04, 0.06 + s[2], s[1] + sin(k * 2.1) * 0.04), -1.0, 0.0))
	return {"parts": parts}


static func _donut(at: Vector3, icing: String) -> Array:
	return [_ring("e0a860", 0.03, 0.08, at), _ring(icing, 0.03, 0.075, at + Vector3(0, 0.02, 0))]


static func _donut_box() -> Dictionary:
	var parts: Array = [_box(_c("fff8ec", 0.3), Vector3(0.6, 0.08, 0.42), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_box(_c("ff9ec7", 0.3), Vector3(0.6, 0.02, 0.42), Vector3(0, 0.06, -0.3), _rot(Vector3.RIGHT, -1.3), 0.01)]
	var icings := ["ff9ec7", "6b3e22", "fff8ec", "ffd23f", "8b5cf6", "27c98f"]
	for i in 6:
		parts.append_array(_donut(Vector3(-0.19 + (i % 3) * 0.19, 0.1, -0.09 + int(i / 3.0) * 0.18), icings[i]))
	return {"parts": parts}


static func _pizza_box() -> Dictionary:
	var parts: Array = [_box(_c("d9b98a", 0.2), Vector3(0.7, 0.05, 0.7), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_box(_c("d9b98a", 0.2), Vector3(0.7, 0.02, 0.7), Vector3(0, 0.04, -0.36), _rot(Vector3.RIGHT, -1.4), 0.01),
		_cyl(_c("e0a050", 0.2), 0.3, 0.03, Vector3(0, 0.05, 0), 28), _cyl(_c("ffd23f", 0.3), 0.26, 0.02, Vector3(0, 0.07, 0), 28)]
	for i in 7:
		var a := TAU * i / 7.0
		parts.append(_cyl(_c("e8344e", 0.3), 0.04, 0.012, Vector3(cos(a) * 0.15, 0.085, sin(a) * 0.15), 12))
	parts.append(_box(_c("d9b98a", 0.2), Vector3(0.18, 0.04, 0.3), Vector3(0.12, 0.05, 0.15), _rot(Vector3.UP, 0.5), 0.0, 0.0))
	return {"parts": parts}


static func _popcorn() -> Dictionary:
	var parts: Array = [_tube("fff8ec", 0.17, 0.12, 0.32, Vector3.ZERO)]
	for i in 4:
		var a := TAU * i / 4.0
		parts.append(_tube(_c("e8344e", 0.3), 0.04, 0.03, 0.32, Vector3(cos(a) * 0.13, 0.0, sin(a) * 0.13), 8))
	for i in 9:
		var a := TAU * i / 9.0
		parts.append(_ball("ffe08a", 0.05, Vector3(cos(a) * 0.09, 0.34 + (i % 3) * 0.02, sin(a) * 0.09), -1.0, 0.012))
	parts.append(_ball("ffe08a", 0.06, Vector3(0, 0.39, 0), -1.0, 0.012))
	return {"parts": parts}


static func _cupcake(at: Vector3, frosting: String) -> Array:
	return [_tube("8fd8ff", 0.07, 0.05, 0.07, at, 12), _ball(frosting, 0.07, at + Vector3(0, 0.09, 0), 0.09), _ball(_c("e8344e", 0.5), 0.018, at + Vector3(0, 0.14, 0))]


static func _cupcake_stand() -> Dictionary:
	var china := _c("fff8ec", 0.6)
	var parts: Array = [_disc(china, 0.12, 0.03, Vector3.ZERO), _cyl(china, 0.025, 0.42, Vector3(0, 0.03, 0), 8),
		_disc(china, 0.3, 0.02, Vector3(0, 0.12, 0)), _disc(china, 0.2, 0.02, Vector3(0, 0.36, 0))]
	for i in 5:
		var a := TAU * i / 5.0
		parts.append_array(_cupcake(Vector3(cos(a) * 0.2, 0.14, sin(a) * 0.2), "ff9ec7" if i % 2 == 0 else "fff8ec"))
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		parts.append_array(_cupcake(Vector3(cos(a) * 0.11, 0.38, sin(a) * 0.11), "8fd8ff"))
	return {"parts": parts}


static func _sushi_board() -> Dictionary:
	var parts: Array = [_box(_c("b77a45", 0.2), Vector3(0.74, 0.05, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.01)]
	for i in 3:
		var at := Vector3(-0.24 + i * 0.12, 0.05, 0.02)
		parts.append(_cyl("1d1736", 0.05, 0.08, at, 14))
		parts.append(_cyl("fff8ec", 0.04, 0.081, at, 14))
		parts.append(_cyl(_c("ff7a5a", 0.4), 0.02, 0.082, at, 10))
	for i in 2:
		var at := Vector3(0.12 + i * 0.16, 0.05, 0.0)
		parts.append(_box("fff8ec", Vector3(0.12, 0.05, 0.07), at, Basis.IDENTITY, 0.02))
		parts.append(_box(_c("ff7a5a", 0.5), Vector3(0.13, 0.025, 0.08), at + Vector3(0, 0.05, 0), Basis.IDENTITY, 0.012))
	parts.append(_cyl("8a5a2a", 0.008, 0.42, Vector3(0.0, 0.06, 0.13), 6, _rot(Vector3.BACK, PI / 2.0) * _rot(Vector3.RIGHT, 0.1)))
	return {"parts": parts}


static func _ramen_bowl() -> Dictionary:
	var red := _c("e8344e", 0.4)
	return {"parts": [
		_tube(red, 0.24, 0.12, 0.2, Vector3.ZERO), _cyl(_c("ffe08a", 0.3), 0.22, 0.01, Vector3(0, 0.18, 0), 24),
		_ball("fff8ec", 0.06, Vector3(0.06, 0.2, 0.03), 0.06), _ball(_c("ffb020", 0.4), 0.03, Vector3(0.06, 0.22, 0.03)),
		_box(_c("3fae58", 0.3), Vector3(0.08, 0.01, 0.06), Vector3(-0.08, 0.19, -0.04), Basis.IDENTITY, 0.0),
		_cyl("8a5a2a", 0.01, 0.42, Vector3(-0.05, 0.22, 0.0), 6, _rot(Vector3.BACK, 1.3)),
		_cyl("8a5a2a", 0.01, 0.42, Vector3(-0.05, 0.24, 0.04), 6, _rot(Vector3.BACK, 1.3)),
	], "anims": _steam(Vector3(0, 0.28, 0))}


static func _bubble_tea() -> Dictionary:
	var cup := _c("e8c8a0", 0.5, 0.0, 0.85)
	var parts: Array = [_tube(cup, 0.1, 0.08, 0.32, Vector3.ZERO), _ball(_c("cfeaff", 0.7, 0.0, 0.6), 0.1, Vector3(0, 0.32, 0), 0.08),
		_cyl(_c("ff9ec7", 0.4), 0.02, 0.36, Vector3(0.02, 0.24, 0), 8, _rot(Vector3.BACK, -0.15))]
	for i in 7:
		var a := TAU * i / 7.0
		parts.append(_ball("3a2a2a", 0.025, Vector3(cos(a) * 0.05, 0.04, sin(a) * 0.05), -1.0, 0.0))
	return {"parts": parts}


static func _birthday_cake() -> Dictionary:
	var parts: Array = [_disc(_c("fff8ec", 0.5), 0.28, 0.02, Vector3.ZERO),
		_cyl(_c("ff9ec7", 0.3), 0.24, 0.14, Vector3(0, 0.02, 0), 28), _cyl(_c("fff8ec", 0.3), 0.18, 0.12, Vector3(0, 0.16, 0), 28),
		_cyl(_c("ff9ec7", 0.3), 0.12, 0.1, Vector3(0, 0.28, 0), 24)]
	var anims: Array = []
	for i in 3:
		var a := TAU * i / 3.0
		var at := Vector3(cos(a) * 0.06, 0.38, sin(a) * 0.06)
		parts.append(_cyl(_c(["3d8bff", "ffd23f", "27c98f"][i], 0.3), 0.012, 0.1, at, 6))
		anims.append(_flame(at + Vector3(0, 0.1, 0), 0.8))
	return {"parts": parts, "anims": anims}


# Buhay Pinoy

static func _basket(r: float, h: float, color := "c8944a") -> Array:
	var weave := _c(color, 0.1)
	var parts: Array = [_tube(weave, r, r * 0.8, h, Vector3.ZERO)]
	for k in 3:
		parts.append(_ring("8a5a2a", r * 0.8 + (r * 0.2) * (k + 1) / 3.0 - 0.01, r * 0.8 + (r * 0.2) * (k + 1) / 3.0 + 0.01, Vector3(0, h * (k + 1) / 3.5, 0)))
	return parts


static func _pandesal_basket() -> Dictionary:
	var parts := _basket(0.3, 0.16)
	for i in 7:
		var a := TAU * i / 7.0
		var r := 0.0 if i == 6 else 0.15
		parts.append(_ball(_c("e0b070", 0.2), 0.08, Vector3(cos(a) * r, 0.18 + (0.04 if i == 6 else 0.0), sin(a) * r), 0.09))
	return {"parts": parts}


static func _taho_cup() -> Dictionary:
	var cup := _c("fff8ec", 0.5, 0.0, 0.85)
	var parts: Array = [_tube(cup, 0.11, 0.09, 0.26, Vector3.ZERO), _cyl(_c("fff4e0", 0.3), 0.1, 0.18, Vector3(0, 0.02, 0), 16),
		_cyl(_c("8a4a1a", 0.6), 0.1, 0.05, Vector3(0, 0.2, 0), 16)]
	for i in 6:
		var a := TAU * i / 6.0
		parts.append(_ball(_c("3a2a2a", 0.6, 0.0, 0.8), 0.022, Vector3(cos(a) * 0.05, 0.24, sin(a) * 0.05), -1.0, 0.0))
	parts.append(_cyl("fff8ec", 0.02, 0.24, Vector3(0.04, 0.2, 0), 6, _rot(Vector3.BACK, -0.25)))
	return {"parts": parts}


static func _halo_halo() -> Dictionary:
	var glass := _c("cfeaff", 0.7, 0.0, 0.55)
	return {"parts": [
		_disc(glass, 0.08, 0.03, Vector3.ZERO), _cyl(glass, 0.02, 0.06, Vector3(0, 0.03, 0), 8),
		_tube(glass, 0.14, 0.08, 0.26, Vector3(0, 0.09, 0)),
		_tube(_c("8b5cf6", 0.3), 0.1, 0.075, 0.08, Vector3(0, 0.1, 0)), _tube(_c("ffd23f", 0.3), 0.12, 0.1, 0.08, Vector3(0, 0.18, 0)),
		_ball("fff8ec", 0.14, Vector3(0, 0.36, 0), 0.16), _ball(_c("8b5cf6", 0.4), 0.06, Vector3(0, 0.46, 0)),
		_box(_c("ffcf3f", 0.6), Vector3(0.08, 0.04, 0.08), Vector3(0.06, 0.42, 0.04), _rot(Vector3.UP, 0.4), 0.02),
		_cyl(_c("c7d0db", 0.8), 0.01, 0.4, Vector3(-0.06, 0.3, 0.0), 6, _rot(Vector3.BACK, 0.4)),
	]}


static func _banig_mat() -> Dictionary:
	var parts: Array = []
	var colors := ["e8344e", "ffd23f", "27c98f", "3d8bff", "8b5cf6", "ff8a1f"]
	for i in 6:
		parts.append(_box(colors[i], Vector3(0.88, 0.02, 0.1), Vector3(0, 0, -0.27 + i * 0.1), Basis.IDENTITY, 0.0, 0.0))
	for i in 5:
		parts.append(_box("fff8ec", Vector3(0.03, 0.022, 0.6), Vector3(-0.36 + i * 0.18, 0, 0.0), Basis.IDENTITY, 0.0, 0.0))
	parts.append(_p(_c("d8b070", 0.2), ShapeKit.cylinder(0.08, 0.08, 0.9, 16), Vector3(0, 0.08, -0.36), _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts}


static func _capiz_lamp() -> Dictionary:
	var wood := _c("8a5a2a", 0.3)
	var shell := _glow("fff4dc", 1.1)
	var parts: Array = [_disc(wood, 0.14, 0.04, Vector3.ZERO), _cyl(wood, 0.02, 0.18, Vector3(0, 0.04, 0), 8)]
	for i in 4:
		var a := TAU * i / 4.0
		parts.append(_box(shell, Vector3(0.18, 0.34, 0.012), Vector3(cos(a) * 0.1, 0.2, sin(a) * 0.1), _rot(Vector3.UP, -a + PI / 2.0), 0.01))
	parts.append(_tube(wood, 0.04, 0.16, 0.06, Vector3(0, 0.54, 0)))
	parts.append(_ball(_c("ffe08a", 0.0, 2.0), 0.06, Vector3(0, 0.37, 0), -1.0, 0.0))
	return {"parts": parts}


static func _sari_sari() -> Dictionary:
	var wall := _c("27c98f", 0.2)
	var parts: Array = [
		_box(wall, Vector3(0.92, 0.6, 0.62), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_box(_c("1d1736", 0.1), Vector3(0.66, 0.3, 0.02), Vector3(0, 0.22, 0.31), Basis.IDENTITY, 0.0),
		_box(_c("b77a45", 0.2), Vector3(0.7, 0.04, 0.1), Vector3(0, 0.2, 0.34), Basis.IDENTITY, 0.01),
		_box("8a6a2a", Vector3(1.0, 0.06, 0.74), Vector3(0, 0.6, -0.02), Basis.IDENTITY, 0.01),
	]
	for i in 7:
		parts.append(_box("e8344e" if i % 2 == 0 else "fff8ec", Vector3(0.14, 0.02, 0.3), Vector3(-0.42 + i * 0.14, 0.52, 0.42), _rot(Vector3.RIGHT, 0.45), 0.0, 0.0))
	var jar := _c("cfeaff", 0.7, 0.0, 0.55)
	for i in 3:
		parts.append(_cyl(jar, 0.06, 0.12, Vector3(-0.2 + i * 0.2, 0.24, 0.34), 12))
		parts.append(_ball(_c(["e8344e", "ffcf3f", "8b5cf6"][i], 0.4), 0.045, Vector3(-0.2 + i * 0.2, 0.28, 0.34)))
	parts.append(_box("ffcf3f", Vector3(0.4, 0.1, 0.02), Vector3(0, 0.62, 0.36), Basis.IDENTITY, 0.01))
	return {"parts": parts}


static func _jeepney_diecast() -> Dictionary:
	var body := _c("c7d0db", 0.9)
	var parts: Array = [
		_box(body, Vector3(0.36, 0.22, 0.86), Vector3(0, 0.08, 0), Basis.IDENTITY, 0.04),
		_box(body, Vector3(0.38, 0.03, 0.88), Vector3(0, 0.36, 0), Basis.IDENTITY, 0.01),
		_box(_c("ff3d7f", 0.4), Vector3(0.37, 0.05, 0.86), Vector3(0, 0.16, 0), Basis.IDENTITY, 0.0),
		_box(_c("ffd23f", 0.4), Vector3(0.37, 0.03, 0.86), Vector3(0, 0.22, 0), Basis.IDENTITY, 0.0),
		_box(_c("8fe0ff", 0.9), Vector3(0.3, 0.06, 0.01), Vector3(0, 0.28, 0.43), Basis.IDENTITY, 0.0),
		_box(body, Vector3(0.32, 0.12, 0.16), Vector3(0, 0.08, 0.5), Basis.IDENTITY, 0.03),
		_p(_c("ffcf3f", 0.9), ShapeKit.cylinder(0.02, 0.02, 0.12, 8), Vector3(0, 0.44, 0.38), Basis.IDENTITY),
		_ball(_c("ffcf3f", 0.9), 0.04, Vector3(0, 0.52, 0.38)),
	]
	for x: float in [-0.17, 0.17]:
		for z: float in [-0.28, 0.32]:
			parts.append(_p("1d1736", ShapeKit.cylinder(0.07, 0.07, 0.05, 14), Vector3(x, 0.07, z), _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts}


static func _bahay_kubo() -> Dictionary:
	var bamboo := _c("c8944a", 0.2)
	var parts: Array = []
	for x: float in [-0.24, 0.24]:
		for z: float in [-0.2, 0.2]:
			parts.append(_cyl(bamboo, 0.025, 0.2, Vector3(x, 0, z), 8))
	parts.append(_box(bamboo, Vector3(0.6, 0.05, 0.5), Vector3(0, 0.2, 0), Basis.IDENTITY, 0.01))
	parts.append(_box(_c("d8b070", 0.2), Vector3(0.52, 0.3, 0.42), Vector3(0, 0.25, 0), Basis.IDENTITY, 0.01))
	parts.append(_box("1d1736", Vector3(0.12, 0.18, 0.01), Vector3(0, 0.27, 0.215), Basis.IDENTITY, 0.0))
	var roof := PackedVector2Array([Vector2(-0.42, 0), Vector2(0.42, 0), Vector2(0, 0.38)])
	parts.append(_p(_c("8a6a2a", 0.1), ShapeKit.prism(roof, 0.62, 0.02), Vector3(0, 0.55, 0)))
	for i in 3:
		parts.append(_box(bamboo, Vector3(0.18, 0.015, 0.03), Vector3(0, 0.05 + i * 0.06, 0.36 - i * 0.04), Basis.IDENTITY, 0.0))
	parts.append(_box(bamboo, Vector3(0.02, 0.22, 0.02), Vector3(-0.09, 0.0, 0.36), _rot(Vector3.RIGHT, 0.5), 0.0))
	parts.append(_box(bamboo, Vector3(0.02, 0.22, 0.02), Vector3(0.09, 0.0, 0.36), _rot(Vector3.RIGHT, 0.5), 0.0))
	return {"parts": parts}


static func _sorbetes_cart() -> Dictionary:
	var parts: Array = [
		_box(_c("ff4f8b", 0.3), Vector3(0.6, 0.3, 0.34), Vector3(0, 0.14, 0), Basis.IDENTITY, 0.04),
		_cyl(_c("27c98f", 0.3), 0.08, 0.16, Vector3(-0.16, 0.44, 0), 14), _cyl(_c("ffd23f", 0.3), 0.08, 0.16, Vector3(0.0, 0.44, 0), 14),
		_cyl(_c("8b5cf6", 0.3), 0.08, 0.16, Vector3(0.16, 0.44, 0), 14),
		_ball(_c("ffcf3f", 0.9), 0.03, Vector3(0.26, 0.5, 0.12)),
		_cyl("8a5a2a", 0.015, 0.34, Vector3(0.32, 0.3, 0), 6, _rot(Vector3.BACK, -1.0)),
	]
	for x: float in [-0.22, 0.22]:
		parts.append(_p("1d1736", ShapeKit.cylinder(0.1, 0.1, 0.04, 16), Vector3(x, 0.1, 0.19), _rot(Vector3.RIGHT, PI / 2.0)))
	return {"parts": parts}


static func _tricycle_toy() -> Dictionary:
	var blue := _c("3d8bff", 0.5)
	var parts: Array = [
		_box(blue, Vector3(0.12, 0.12, 0.42), Vector3(-0.14, 0.1, 0), Basis.IDENTITY, 0.04),
		_box(_c("e8344e", 0.4), Vector3(0.3, 0.3, 0.36), Vector3(0.14, 0.06, 0), Basis.IDENTITY, 0.05),
		_box("1d1736", Vector3(0.26, 0.14, 0.01), Vector3(0.14, 0.18, 0.181), Basis.IDENTITY, 0.0),
		_box(_c("e8344e", 0.4), Vector3(0.34, 0.04, 0.42), Vector3(0.14, 0.36, 0), Basis.IDENTITY, 0.01),
		_cyl(_c("c7d0db", 0.8), 0.012, 0.16, Vector3(-0.14, 0.22, 0.18), 6),
		_box(_c("c7d0db", 0.8), Vector3(0.16, 0.015, 0.015), Vector3(-0.14, 0.38, 0.18), Basis.IDENTITY, 0.0),
	]
	for at: Vector3 in [Vector3(-0.14, 0.07, 0.2), Vector3(-0.14, 0.07, -0.18), Vector3(0.3, 0.07, -0.04)]:
		parts.append(_p("1d1736", ShapeKit.cylinder(0.07, 0.07, 0.04, 14), at, _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts}


static func _kalesa_toy() -> Dictionary:
	var wood := _c("8a5a2a", 0.3)
	var red := _c("e8344e", 0.4)
	var parts: Array = [
		_box(wood, Vector3(0.34, 0.2, 0.36), Vector3(0, 0.16, -0.16), Basis.IDENTITY, 0.03),
		_box("fff8ec", Vector3(0.36, 0.03, 0.4), Vector3(0, 0.5, -0.16), Basis.IDENTITY, 0.01),
		_cyl(wood, 0.012, 0.16, Vector3(-0.15, 0.34, -0.02), 6), _cyl(wood, 0.012, 0.16, Vector3(0.15, 0.34, -0.02), 6),
		_cyl(wood, 0.012, 0.42, Vector3(-0.08, 0.16, 0.0), 6, _rot(Vector3.RIGHT, PI / 2.0 - 0.15)),
		_cyl(wood, 0.012, 0.42, Vector3(0.08, 0.16, 0.0), 6, _rot(Vector3.RIGHT, PI / 2.0 - 0.15)),
		# The horse
		_cap(_c("6b3e22", 0.3), 0.08, 0.32, Vector3(0, 0.26, 0.34), _rot(Vector3.RIGHT, PI / 2.0)),
		_cap(_c("6b3e22", 0.3), 0.05, 0.2, Vector3(0, 0.4, 0.48), _rot(Vector3.RIGHT, 0.6)),
		_box(_c("1d1736", 0.2), Vector3(0.03, 0.12, 0.1), Vector3(0, 0.38, 0.42), Basis.IDENTITY, 0.01),
	]
	for at: Vector3 in [Vector3(-0.05, 0.0, 0.26), Vector3(0.05, 0.0, 0.26), Vector3(-0.05, 0.0, 0.42), Vector3(0.05, 0.0, 0.42)]:
		parts.append(_cyl(_c("6b3e22", 0.3), 0.022, 0.24, at, 6))
	for x: float in [-0.19, 0.19]:
		parts.append(_p(red, ShapeKit.torus(0.12, 0.15, 20, 6), Vector3(x, 0.15, -0.16), _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts}


static func _buko_juice() -> Dictionary:
	return {"parts": [
		_ball(_c("5fbf5a", 0.4), 0.17, Vector3(0, 0.17, 0), 0.32),
		_cyl("fff8ec", 0.06, 0.02, Vector3(0, 0.31, 0), 14),
		_cyl(_c("ff9ec7", 0.3), 0.015, 0.28, Vector3(0.03, 0.3, 0), 6, _rot(Vector3.BACK, -0.25)),
		_ball(_c("e8344e", 0.4), 0.025, Vector3(-0.1, 0.33, 0.05)),
	]}


static func _turon_plate() -> Dictionary:
	var parts: Array = [_disc(_c("fff8ec", 0.5), 0.26, 0.03, Vector3.ZERO)]
	for i in 3:
		parts.append(_p(_c("e0a050", 0.6), ShapeKit.capsule(0.045, 0.24, 10), Vector3(-0.1 + i * 0.1, 0.075, 0.0), _rot(Vector3.RIGHT, PI / 2.0) * _rot(Vector3.UP, 0.2 * i)))
	return {"parts": parts}


static func _bilao_kakanin() -> Dictionary:
	var parts: Array = [_tube(_c("c8944a", 0.1), 0.42, 0.38, 0.06, Vector3.ZERO), _ring("8a5a2a", 0.38, 0.42, Vector3(0, 0.06, 0))]
	var cakes := [["fff8ec", -0.2, -0.06], ["fff8ec", -0.12, 0.14], ["8b5cf6", 0.1, -0.12], ["ffcf3f", 0.2, 0.08], ["c8642a", 0.0, 0.0], ["c8642a", -0.02, 0.2]]
	for cake: Array in cakes:
		parts.append(_cyl(_c(cake[0], 0.2), 0.07, 0.06, Vector3(cake[1], 0.06, cake[2]), 14))
	parts.append(_box(_c("3fae58", 0.2), Vector3(0.3, 0.01, 0.3), Vector3(0.1, 0.055, -0.12), _rot(Vector3.UP, 0.4), 0.0, 0.0))
	return {"parts": parts}


static func _sungka() -> Dictionary:
	var wood := _c("8a5a2a", 0.3)
	var parts: Array = [_box(wood, Vector3(0.96, 0.1, 0.36), Vector3.ZERO, Basis.IDENTITY, 0.05)]
	for side in 2:
		for i in 7:
			var at := Vector3(-0.3 + i * 0.1, 0.1, -0.07 + side * 0.14)
			parts.append(_cyl(_c("3a2410", 0.2), 0.035, 0.006, at, 12))
			parts.append(_ball("fff8ec", 0.014, at + Vector3(0.01, 0.01, 0), -1.0, 0.0))
	for x: float in [-0.42, 0.42]:
		parts.append(_cyl(_c("3a2410", 0.2), 0.06, 0.006, Vector3(x, 0.1, 0), 14))
	return {"parts": parts}


static func _salakot() -> Dictionary:
	var straw := _c("d8b070", 0.2)
	return {"parts": [
		_disc("6b3e22", 0.14, 0.04, Vector3.ZERO), _cyl("6b3e22", 0.02, 0.24, Vector3(0, 0.04, 0), 8),
		_p(straw, ShapeKit.cylinder(0.02, 0.32, 0.16, 24), Vector3(0, 0.36, 0)),
		_ring("8a6a2a", 0.3, 0.33, Vector3(0, 0.29, 0)),
		_ball("8a6a2a", 0.03, Vector3(0, 0.45, 0)),
	]}


# Plants

static func _pot(color: String, r := 0.15, h := 0.2, at := Vector3.ZERO) -> Array:
	return [_tube(_c(color, 0.2), r, r * 0.78, h, at, 18), _ring(_c(color, 0.2), r * 0.92, r * 1.08, at + Vector3(0, h, 0)),
		_cyl("5a3a24", r * 0.9, 0.02, at + Vector3(0, h - 0.02, 0), 18, Basis.IDENTITY, 0.0)]


static func _potted_fern() -> Dictionary:
	var parts := _pot("e07a4a", 0.17, 0.22)
	var leaf := _c("3fae58", 0.2)
	for i in 8:
		var a := TAU * i / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		parts.append(_p(leaf, ShapeKit.capsule(0.04, 0.34, 8), Vector3(0, 0.3, 0) + out * 0.12, _rot(out.cross(Vector3.UP), -0.9) * Basis().scaled(Vector3(1.6, 1, 0.5))))
	parts.append(_p(leaf, ShapeKit.capsule(0.04, 0.3, 8), Vector3(0, 0.38, 0), Basis().scaled(Vector3(1.6, 1, 0.5))))
	return {"parts": parts, "anim": {"kind": "sway", "speed": 1.0, "amount": 0.03}}


static func _mini_cactus(at: Vector3, pot: String, h: float) -> Array:
	var green := _c("5fbf5a", 0.3)
	var parts := _pot(pot, 0.09, 0.12, at)
	parts.append(_cap(green, 0.055, h, at + Vector3(0, 0.12 + h * 0.5, 0)))
	parts.append(_cap(green, 0.03, h * 0.4, at + Vector3(0.06, 0.12 + h * 0.55, 0), _rot(Vector3.BACK, -0.6)))
	return parts


static func _cactus_trio() -> Dictionary:
	var parts: Array = []
	parts.append_array(_mini_cactus(Vector3(-0.2, 0, 0.0), "e07a4a", 0.22))
	parts.append_array(_mini_cactus(Vector3(0.0, 0, -0.06), "3d8bff", 0.32))
	parts.append_array(_mini_cactus(Vector3(0.2, 0, 0.04), "ff8fbf", 0.18))
	parts.append(_ball(_c("ff8fbf", 0.3), 0.03, Vector3(0.0, 0.47, -0.06)))
	return {"parts": parts}


static func _pine_bonsai() -> Dictionary:
	var parts: Array = [_box(_c("2f4fae", 0.4), Vector3(0.5, 0.08, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.03),
		_cap(_c("6b3e22", 0.2), 0.04, 0.3, Vector3(-0.02, 0.22, 0), _rot(Vector3.BACK, 0.4)),
		_cap(_c("6b3e22", 0.2), 0.03, 0.26, Vector3(-0.1, 0.38, 0), _rot(Vector3.BACK, 1.2))]
	var needles := _c("2f6a3a", 0.2)
	for f: Vector3 in [Vector3(-0.2, 0.42, 0), Vector3(0.06, 0.48, 0.02), Vector3(-0.04, 0.58, -0.02)]:
		parts.append(_p(needles, ShapeKit.sphere(0.13, 0.12, 12), f))
	return {"parts": parts}


static func _succulent_tray() -> Dictionary:
	var parts: Array = [_box(_c("b77a45", 0.2), Vector3(0.6, 0.1, 0.36), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_box("5a3a24", Vector3(0.54, 0.01, 0.3), Vector3(0, 0.1, 0), Basis.IDENTITY, 0.0, 0.0)]
	var colors := ["8fd8a8", "6fbf9a", "b8e0a0", "8fd8a8", "a0c8e8"]
	for i in 5:
		var at := Vector3(-0.22 + i * 0.11, 0.1, -0.05 + (i % 2) * 0.1)
		for k in 5:
			var a := TAU * k / 5.0
			parts.append(_ball(_c(colors[i], 0.3), 0.035, at + Vector3(cos(a) * 0.035, 0.03, sin(a) * 0.035), 0.05))
		parts.append(_ball(_c("ff9ec7" if i == 2 else colors[i], 0.3), 0.03, at + Vector3(0, 0.05, 0)))
	return {"parts": parts}


static func _flower(at: Vector3, petals: String, center: String, h: float, lean := 0.0) -> Array:
	var stem := _rot(Vector3.BACK, lean)
	var head := at + stem * Vector3(0, h, 0)
	var parts: Array = [_cyl(_c("3fae58", 0.2), 0.012, h, at, 6, stem)]
	for k in 6:
		var a := TAU * k / 6.0
		parts.append(_ball(_c(petals, 0.3), 0.04, head + Vector3(cos(a) * 0.05, 0, sin(a) * 0.05), 0.03))
	parts.append(_ball(_c(center, 0.3), 0.035, head + Vector3(0, 0.01, 0), 0.04))
	return parts


static func _sunflower_vase() -> Dictionary:
	var parts: Array = [_tube(_c("3d8bff", 0.5), 0.07, 0.11, 0.26, Vector3.ZERO, 16)]
	parts.append_array(_flower(Vector3(0, 0.2, 0), "ffd23f", "6b3e22", 0.34, 0.0))
	parts.append_array(_flower(Vector3(0, 0.2, 0), "ffd23f", "6b3e22", 0.26, 0.4))
	parts.append_array(_flower(Vector3(0, 0.2, 0), "ffd23f", "6b3e22", 0.28, -0.4))
	return {"parts": parts}


static func _orchid() -> Dictionary:
	var parts := _pot("fff8ec", 0.12, 0.16)
	parts.append(_cyl(_c("3fae58", 0.2), 0.01, 0.5, Vector3(0, 0.16, 0), 6, _rot(Vector3.BACK, 0.1)))
	for i in 4:
		parts.append(_ball(_c("b05cff", 0.3), 0.045, Vector3(0.05 + i * 0.04, 0.6 - i * 0.07, 0.02), 0.03))
	for k in 2:
		parts.append(_p(_c("3fae58", 0.2), ShapeKit.capsule(0.03, 0.22, 8), Vector3(-0.08 + k * 0.16, 0.2, 0.0), _rot(Vector3.BACK, -1.2 + k * 2.4) * Basis().scaled(Vector3(1.6, 1, 0.5))))
	return {"parts": parts}


static func _lucky_bamboo() -> Dictionary:
	var parts: Array = [_cyl(_c("cfeaff", 0.7, 0.0, 0.55), 0.1, 0.2, Vector3.ZERO, 16)]
	for i in 6:
		var a := TAU * i / 6.0
		parts.append(_ball(_c("c7d0db", 0.3), 0.025, Vector3(cos(a) * 0.05, 0.03, sin(a) * 0.05), -1.0, 0.0))
	for i in 3:
		var at := Vector3(-0.04 + i * 0.04, 0.0, 0.0)
		var h := 0.42 + i * 0.12
		parts.append(_cyl(_c("5fbf5a", 0.3), 0.02, h, at, 8))
		parts.append(_p(_c("3fae58", 0.2), ShapeKit.capsule(0.02, 0.12, 6), at + Vector3(0.04, h - 0.04, 0), _rot(Vector3.BACK, -0.8)))
	return {"parts": parts}


static func _terrarium() -> Dictionary:
	return {"parts": [
		_disc(_c("8a6a2a", 0.3), 0.22, 0.05, Vector3.ZERO),
		_cyl("5a3a24", 0.19, 0.04, Vector3(0, 0.05, 0), 20),
		_ball(_c("3fae58", 0.2), 0.08, Vector3(-0.06, 0.12, 0), 0.12), _ball(_c("5fbf5a", 0.2), 0.06, Vector3(0.07, 0.11, 0.04), 0.1),
		_ball(_c("e8344e", 0.3), 0.025, Vector3(0.07, 0.15, 0.04)),
		_ball(_c("cfeaff", 0.8, 0.0, 0.3), 0.2, Vector3(0, 0.25, 0), 0.4, 0.01),
		_ball(_c("8a6a2a", 0.3), 0.03, Vector3(0, 0.46, 0)),
	]}


static func _tulips() -> Dictionary:
	var parts: Array = [_tube(_c("fff8ec", 0.5), 0.08, 0.1, 0.2, Vector3.ZERO, 14)]
	var colors := ["e8344e", "ffd23f", "e8344e", "ff9ec7"]
	for i in 4:
		var lean := -0.35 + i * 0.23
		var stem := _rot(Vector3.BACK, lean)
		parts.append(_cyl(_c("3fae58", 0.2), 0.012, 0.3, Vector3(0, 0.15, 0), 6, stem))
		parts.append(_p(_c(colors[i], 0.3), ShapeKit.sphere(0.05, 0.11, 10), Vector3(0, 0.15, 0) + stem * Vector3(0, 0.33, 0)))
	return {"parts": parts}


static func _mushroom_log() -> Dictionary:
	var parts: Array = [_p(_c("8a5a2a", 0.2), ShapeKit.cylinder(0.12, 0.13, 0.7, 16), Vector3(0, 0.12, 0), _rot(Vector3.BACK, PI / 2.0)),
		_p(_c("c8944a", 0.2), ShapeKit.cylinder(0.1, 0.1, 0.71, 16), Vector3(0, 0.12, 0), _rot(Vector3.BACK, PI / 2.0), 0.0),
		_ball(_c("5fbf5a", 0.1), 0.08, Vector3(-0.1, 0.22, -0.02), 0.06)]
	for m: Array in [[-0.18, 0.24, 0.07], [0.04, 0.24, 0.1], [0.2, 0.24, 0.06]]:
		parts.append(_cyl("fff8ec", 0.025, m[2], Vector3(m[0], m[1], 0.04), 8))
		parts.append(_ball(_c("e8344e", 0.4), 0.06, Vector3(m[0], m[1] + m[2], 0.04), 0.06))
		parts.append(_ball("fff8ec", 0.012, Vector3(m[0] + 0.02, m[1] + m[2] + 0.025, 0.06), -1.0, 0.0))
	return {"parts": parts}


# Pets

static func _napping_cat() -> Dictionary:
	var fur := _c("ff9a3a", 0.2)
	return {"parts": [
		_disc(_c("8b5cf6", 0.1), 0.3, 0.04, Vector3.ZERO),
		_ring(fur, 0.02, 0.13, Vector3(0.05, 0.16, 0.0), _rot(Vector3.UP, 0.3) * Basis().scaled(Vector3(1, 0.55, 1))),
		_cap(fur, 0.035, 0.26, Vector3(0.0, 0.08, 0.15), _rot(Vector3.BACK, PI / 2.0)),
	], "anims": [{"at": Vector3(-0.1, 0.12, 0.08), "parts": [
		_ball(fur, 0.08, Vector3.ZERO),
		_cone(fur, 0.035, 0.06, Vector3(-0.04, 0.06, 0), _rot(Vector3.BACK, 0.3)), _cone(fur, 0.035, 0.06, Vector3(0.04, 0.06, 0), _rot(Vector3.BACK, -0.3)),
		_box("1d1736", Vector3(0.03, 0.006, 0.006), Vector3(-0.03, 0.01, 0.075), Basis.IDENTITY, 0.0, 0.0),
		_box("1d1736", Vector3(0.03, 0.006, 0.006), Vector3(0.03, 0.01, 0.075), Basis.IDENTITY, 0.0, 0.0),
	], "anim": {"kind": "pulse", "speed": 1.6, "amount": 0.03}}]}


static func _napping_dog() -> Dictionary:
	var fur := _c("c8944a", 0.2)
	return {"parts": [
		_disc(_c("3d8bff", 0.1), 0.34, 0.05, Vector3.ZERO),
		_cap(fur, 0.12, 0.4, Vector3(0.02, 0.15, 0.0), _rot(Vector3.BACK, PI / 2.0)),
		_cap(fur, 0.04, 0.16, Vector3(0.22, 0.12, 0.06), _rot(Vector3.BACK, 1.0)),
	], "anims": [{"at": Vector3(-0.2, 0.16, 0.08), "parts": [
		_ball(fur, 0.1, Vector3.ZERO), _ball(_c("fff8ec", 0.2), 0.05, Vector3(0, -0.02, 0.08)),
		_ball("1d1736", 0.02, Vector3(0, 0.0, 0.13)),
		_p(_c("6b3e22", 0.2), ShapeKit.capsule(0.035, 0.14, 8), Vector3(-0.08, -0.02, 0), _rot(Vector3.BACK, 0.3)),
		_p(_c("6b3e22", 0.2), ShapeKit.capsule(0.035, 0.14, 8), Vector3(0.08, -0.02, 0), _rot(Vector3.BACK, -0.3)),
	], "anim": {"kind": "pulse", "speed": 1.2, "amount": 0.03}}]}


static func _goldfish_bowl() -> Dictionary:
	return {"parts": [
		_cyl(_c("8fd8ff", 0.2), 0.12, 0.03, Vector3.ZERO, 16),
		_ball(_c("8fd8ff", 0.5, 0.0, 0.4), 0.18, Vector3(0, 0.19, 0), 0.32, 0.01),
		_ring(_c("cfeaff", 0.8), 0.1, 0.12, Vector3(0, 0.34, 0)),
		_ball(_c("3fae58", 0.2), 0.04, Vector3(-0.07, 0.08, 0.02), 0.08),
	], "anims": [{"at": Vector3(0, 0.18, 0), "parts": [
		_ball(_c("ff8a1f", 0.5), 0.04, Vector3(0.08, 0, 0), 0.05),
		_cone(_c("ff8a1f", 0.5), 0.03, 0.04, Vector3(0.08, 0, -0.06), _rot(Vector3.RIGHT, -PI / 2.0)),
	], "anim": {"kind": "spin", "speed": 0.8}}]}


static func _hamster_wheel() -> Dictionary:
	var face := _rot(Vector3.BACK, PI / 2.0)
	var wheel: Array = [_p(_c("ffcf3f", 0.5), ShapeKit.torus(0.2, 0.23, 24, 6), Vector3.ZERO, _rot(Vector3.RIGHT, PI / 2.0) * face)]
	for i in 6:
		var a := TAU * i / 6.0
		wheel.append(_cyl(_c("c7d0db", 0.7), 0.008, 0.2, Vector3(0, 0, 0), 4, _rot(Vector3.BACK, a)))
	return {"parts": [
		_box("e0a860", Vector3(0.5, 0.04, 0.32), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_cyl(_c("c7d0db", 0.7), 0.015, 0.26, Vector3(0, 0.04, -0.06), 6),
		_ball(_c("e0a860", 0.2), 0.06, Vector3(0.16, 0.1, 0.08), 0.08),
	], "anims": [{"at": Vector3(0, 0.27, 0.0), "parts": wheel, "anim": {"kind": "spin_z", "speed": 4.0}}]}


static func _turtle_tank() -> Dictionary:
	var glass := _c("cfeaff", 0.7, 0.0, 0.35)
	return {"parts": [
		_box(_c("8a6a2a", 0.2), Vector3(0.62, 0.04, 0.4), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_box(_c("8fd8ff", 0.3, 0.0, 0.6), Vector3(0.58, 0.12, 0.36), Vector3(0, 0.04, 0), Basis.IDENTITY, 0.0, 0.0),
		_box(glass, Vector3(0.62, 0.3, 0.4), Vector3(0, 0.0, 0), Basis.IDENTITY, 0.01),
		_ball(_c("8a909a", 0.2), 0.1, Vector3(-0.16, 0.14, 0.0), 0.12),
		_ball(_c("3fae58", 0.3), 0.08, Vector3(0.1, 0.18, 0.04), 0.07),
		_ball(_c("5fbf5a", 0.3), 0.035, Vector3(0.1, 0.18, 0.14)),
	]}


# Toys and games

static func _dice_tower() -> Dictionary:
	var wood := _c("8a5a2a", 0.3)
	return {"parts": [
		_box(wood, Vector3(0.36, 0.04, 0.36), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_box(wood, Vector3(0.24, 0.6, 0.22), Vector3(0, 0.04, -0.06), Basis.IDENTITY, 0.02),
		_box("1d1736", Vector3(0.16, 0.12, 0.01), Vector3(0, 0.06, 0.055), Basis.IDENTITY, 0.0),
		_box(_c("e8344e", 0.5), Vector3(0.08, 0.08, 0.08), Vector3(0.06, 0.04, 0.12), _rot(Vector3.UP, 0.4), 0.015),
		_box(_c("fff8ec", 0.5), Vector3(0.07, 0.07, 0.07), Vector3(-0.07, 0.04, 0.14), _rot(Vector3.UP, -0.3), 0.015),
	]}


static func _puzzle_cube() -> Dictionary:
	var parts: Array = [_box("1d1736", Vector3(0.3, 0.3, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.03)]
	var front := ["e8344e", "27c98f", "3d8bff", "ffd23f", "e8344e", "ff8a1f", "fff8ec", "27c98f", "3d8bff"]
	for i in 9:
		var x := -0.095 + (i % 3) * 0.095
		var y := 0.055 + int(i / 3.0) * 0.095
		parts.append(_box(front[i], Vector3(0.08, 0.08, 0.01), Vector3(x, y - 0.04, 0.152), Basis.IDENTITY, 0.01, 0.0))
		parts.append(_box(front[(i + 4) % 9], Vector3(0.08, 0.01, 0.08), Vector3(x, 0.3, -0.095 + int(i / 3.0) * 0.095), Basis.IDENTITY, 0.01, 0.0))
	return {"parts": parts}


static func _spinning_top() -> Dictionary:
	return {"parts": [], "anims": [{"at": Vector3.ZERO, "parts": [
		_cone(_c("e8344e", 0.4), 0.13, 0.16, Vector3(0, 0.16, 0), _rot(Vector3.RIGHT, PI)),
		_cyl(_c("ffd23f", 0.4), 0.13, 0.04, Vector3(0, 0.16, 0), 18), _tube(_c("3d8bff", 0.4), 0.04, 0.12, 0.06, Vector3(0, 0.2, 0)),
		_cyl("1d1736", 0.015, 0.1, Vector3(0, 0.26, 0), 6),
	], "anim": {"kind": "spin", "speed": 12.0}}]}


static func _robot_kit() -> Dictionary:
	var white := _c("e8eef8", 0.5)
	var blue := _c("2f6bd8", 0.5)
	return {"parts": [
		_box("1d1736", Vector3(0.4, 0.04, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_box(blue, Vector3(0.08, 0.16, 0.08), Vector3(-0.07, 0.04, 0)), _box(blue, Vector3(0.08, 0.16, 0.08), Vector3(0.07, 0.04, 0)),
		_box(white, Vector3(0.26, 0.2, 0.16), Vector3(0, 0.2, 0), Basis.IDENTITY, 0.04),
		_box(white, Vector3(0.16, 0.12, 0.14), Vector3(0, 0.42, 0), Basis.IDENTITY, 0.04),
		_box(_glow("3ad6ff", 1.6), Vector3(0.12, 0.03, 0.01), Vector3(0, 0.46, 0.07), Basis.IDENTITY, 0.0, 0.0),
		_box(_c("ff3d4a", 0.5), Vector3(0.06, 0.06, 0.02), Vector3(0, 0.26, 0.08), Basis.IDENTITY, 0.01),
		_cap(blue, 0.035, 0.16, Vector3(-0.17, 0.24, 0), _rot(Vector3.BACK, 0.2)),
		_cyl(_c("c7d0db", 0.8), 0.01, 0.1, Vector3(0, 0.54, 0), 6), _ball(_c("ff3d4a", 0.4), 0.02, Vector3(0, 0.65, 0)),
	], "anims": [{"at": Vector3(0.15, 0.32, 0), "parts": [_cap(blue, 0.035, 0.16, Vector3(0.0, 0.06, 0), _rot(Vector3.BACK, -0.4))],
		"anim": {"kind": "sway", "speed": 3.0, "amount": 0.5}}]}


static func _rc_car() -> Dictionary:
	var red := _c("ff3d4a", 0.5)
	var parts: Array = [
		_box(red, Vector3(0.3, 0.1, 0.5), Vector3(0, 0.07, 0), Basis.IDENTITY, 0.04),
		_box(_c("1d1736", 0.4), Vector3(0.22, 0.08, 0.2), Vector3(0, 0.17, -0.02), Basis.IDENTITY, 0.04),
		_box(red, Vector3(0.32, 0.02, 0.08), Vector3(0, 0.26, -0.22), Basis.IDENTITY, 0.01),
		_cyl(_c("c7d0db", 0.8), 0.008, 0.22, Vector3(0.12, 0.17, -0.16), 4),
		_ball(_c("ffd23f", 0.4), 0.02, Vector3(-0.08, 0.18, 0.26)), _ball(_c("ffd23f", 0.4), 0.02, Vector3(0.08, 0.18, 0.26)),
	]
	for x: float in [-0.17, 0.17]:
		for z: float in [-0.16, 0.16]:
			parts.append(_p("1d1736", ShapeKit.cylinder(0.08, 0.08, 0.07, 14), Vector3(x, 0.08, z), _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts}


static func _building_blocks() -> Dictionary:
	var parts: Array = []
	var stack := [[0.0, 0.0, 0.0, "e8344e", 0.0], [0.02, 0.18, 0.0, "ffd23f", 0.3], [-0.01, 0.36, 0.0, "3d8bff", -0.2], [0.03, 0.54, 0.0, "27c98f", 0.5]]
	for b: Array in stack:
		parts.append(_box(_c(b[3], 0.4), Vector3(0.18, 0.18, 0.18), Vector3(b[0], b[1], b[2]), _rot(Vector3.UP, b[4]), 0.02))
	parts.append(_box(_c("8b5cf6", 0.4), Vector3(0.18, 0.18, 0.18), Vector3(0.22, 0, 0.1), _rot(Vector3.UP, 0.6), 0.02))
	parts.append(_box(_c("ff8a1f", 0.4), Vector3(0.18, 0.18, 0.18), Vector3(-0.2, 0, 0.12), _rot(Vector3.UP, -0.4), 0.02))
	return {"parts": parts}


static func _pinwheel() -> Dictionary:
	var vanes: Array = []
	var colors := ["ff4f8b", "3d8bff", "ffd23f", "27c98f"]
	for i in 4:
		var a := TAU * i / 4.0
		vanes.append(_p(_c(colors[i], 0.2), ShapeKit.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.16, 0.02), Vector2(0.02, 0.16)]), 0.01, 0.003), Vector3.ZERO, _rot(Vector3.BACK, a)))
	vanes.append(_ball("fff8ec", 0.025, Vector3(0, 0, 0.01)))
	return {"parts": [_disc(_c("b77a45", 0.3), 0.12, 0.05, Vector3.ZERO), _cyl(_c("b77a45", 0.3), 0.015, 0.5, Vector3(0, 0.05, 0), 6)],
		"anims": [{"at": Vector3(0, 0.55, 0.03), "parts": vanes, "anim": {"kind": "spin_z", "speed": 3.0}}]}


static func _toy_train() -> Dictionary:
	var red := _c("e8344e", 0.5)
	var parts: Array = [
		_box("8a5a2a", Vector3(0.18, 0.02, 0.9), Vector3.ZERO, Basis.IDENTITY, 0.0),
		_box(red, Vector3(0.22, 0.14, 0.36), Vector3(0, 0.08, 0.12), Basis.IDENTITY, 0.03),
		_p(_c("1d1736", 0.4), ShapeKit.cylinder(0.1, 0.1, 0.26, 16), Vector3(0, 0.26, 0.2), _rot(Vector3.RIGHT, PI / 2.0)),
		_box(red, Vector3(0.24, 0.24, 0.16), Vector3(0, 0.22, -0.02), Basis.IDENTITY, 0.03),
		_box(_c("ffd23f", 0.4), Vector3(0.26, 0.03, 0.2), Vector3(0, 0.46, -0.02), Basis.IDENTITY, 0.01),
		_tube("1d1736", 0.05, 0.035, 0.12, Vector3(0, 0.36, 0.28), 10),
		_box(_c("3d8bff", 0.4), Vector3(0.2, 0.14, 0.24), Vector3(0, 0.08, -0.3), Basis.IDENTITY, 0.03),
	]
	for z: float in [0.22, 0.02, -0.24, -0.38]:
		for x: float in [-0.11, 0.11]:
			parts.append(_p("1d1736", ShapeKit.cylinder(0.05, 0.05, 0.03, 12), Vector3(x, 0.07, z), _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts, "anims": _steam(Vector3(0, 0.52, 0.28))}


static func _paper_boat() -> Dictionary:
	var paper := _c("fff8ec", 0.2)
	var hull := PackedVector2Array([Vector2(-0.24, 0.1), Vector2(0.24, 0.1), Vector2(0.16, 0.0), Vector2(-0.16, 0.0)])
	var sail := PackedVector2Array([Vector2(-0.12, 0.1), Vector2(0.12, 0.1), Vector2(0.0, 0.32)])
	return {"parts": [
		_disc(_c("8fd8ff", 0.3, 0.0, 0.7), 0.28, 0.02, Vector3.ZERO),
		_p(paper, ShapeKit.prism(hull, 0.14, 0.01), Vector3(0, 0.02, 0)),
		_p(paper, ShapeKit.prism(sail, 0.02, 0.005), Vector3(0, 0.02, 0)),
		_box("3d8bff", Vector3(0.1, 0.003, 0.003), Vector3(-0.02, 0.2, 0.012), Basis.IDENTITY, 0.0, 0.0),
	], "anim": {"kind": "rock", "speed": 1.4, "amount": 0.06}}


static func _comic_stack() -> Dictionary:
	var parts: Array = []
	var covers := ["ffd23f", "e8344e", "3d8bff", "27c98f", "ff8a1f"]
	for i in 5:
		parts.append(_box(_c(covers[i], 0.3), Vector3(0.38, 0.03, 0.5), Vector3(0, i * 0.03, 0), _rot(Vector3.UP, 0.08 * sin(i * 2.0)), 0.005))
	parts.append(_p(_c("fff8ec", 0.2), ShapeKit.prism(PackedVector2Array([Vector2(0, 0.1), Vector2(0.04, 0.03), Vector2(0.1, 0.04), Vector2(0.05, -0.01), Vector2(0.07, -0.08), Vector2(0, -0.03), Vector2(-0.07, -0.08), Vector2(-0.05, -0.01), Vector2(-0.1, 0.04), Vector2(-0.04, 0.03)]), 0.006, 0.002),
		Vector3(0.0, 0.155, 0.04), _rot(Vector3.RIGHT, -PI / 2.0), 0.0))
	return {"parts": parts}


# Space and science fiction

static func _orrery() -> Dictionary:
	var brass := _c("d8a03a", 0.8)
	var arms: Array = []
	var planets := [[0.16, "3d8bff", 0.035], [0.24, "e8541c", 0.03], [0.32, "27c98f", 0.045]]
	for i in 3:
		var a := TAU * i / 3.0
		var p: Array = planets[i]
		arms.append(_cyl(brass, 0.006, p[0], Vector3.ZERO, 4, _rot(Vector3(-sin(a), 0, cos(a)), PI / 2.0)))
		arms.append(_ball(_c(p[1], 0.4), p[2], Vector3(cos(a) * p[0], 0.0, sin(a) * p[0])))
	return {"parts": [
		_disc(_c("1d1736", 0.4), 0.2, 0.05, Vector3.ZERO), _cyl(brass, 0.015, 0.36, Vector3(0, 0.05, 0), 8),
		_ball(_glow("ffb020", 1.6), 0.07, Vector3(0, 0.44, 0), -1.0, 0.01),
	], "anims": [{"at": Vector3(0, 0.42, 0), "parts": arms, "anim": {"kind": "spin", "speed": 0.5}}]}


static func _shuttle_model() -> Dictionary:
	var white := _c("ffffff", 0.4)
	return {"parts": [
		_box(_c("8a909a", 0.3), Vector3(0.36, 0.06, 0.36), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_cyl(_c("ff8a1f", 0.3), 0.07, 0.56, Vector3(0, 0.06, -0.06), 16), _cone(_c("ff8a1f", 0.3), 0.07, 0.1, Vector3(0, 0.62, -0.06)),
		_cyl(white, 0.06, 0.48, Vector3(0, 0.08, 0.06), 14), _cone(_c("1d1736", 0.3), 0.06, 0.1, Vector3(0, 0.56, 0.06)),
		_p(white, ShapeKit.prism(PackedVector2Array([Vector2(-0.18, 0), Vector2(0.18, 0), Vector2(0, 0.24)]), 0.02, 0.005), Vector3(0, 0.1, 0.06)),
	]}


static func _astronaut() -> Dictionary:
	var suit := _c("fff8ec", 0.4)
	return {"parts": [
		_disc(_c("8a909a", 0.2), 0.2, 0.04, Vector3.ZERO),
		_cap(suit, 0.04, 0.14, Vector3(-0.04, 0.12, 0)), _cap(suit, 0.04, 0.14, Vector3(0.04, 0.12, 0)),
		_box(suit, Vector3(0.16, 0.16, 0.12), Vector3(0, 0.18, 0), Basis.IDENTITY, 0.04),
		_box(_c("c7d0db", 0.4), Vector3(0.12, 0.14, 0.06), Vector3(0, 0.18, -0.09), Basis.IDENTITY, 0.02),
		_ball(suit, 0.08, Vector3(0, 0.42, 0)),
		_ball(_c("ffcf3f", 0.9), 0.055, Vector3(0, 0.43, 0.04), 0.07),
		_cap(suit, 0.03, 0.12, Vector3(-0.12, 0.28, 0), _rot(Vector3.BACK, 0.4)),
		_cyl(_c("c7d0db", 0.8), 0.008, 0.46, Vector3(0.14, 0.04, 0.02), 4),
		_box(_c("3d8bff", 0.3), Vector3(0.14, 0.09, 0.005), Vector3(0.21, 0.38, 0.02), Basis.IDENTITY, 0.0, 0.0),
	]}


static func _ufo_lamp() -> Dictionary:
	return {"parts": [
		_disc(_c("8b5cf6", 0.3), 0.2, 0.04, Vector3.ZERO),
		_tube(_c("8fffd8", 0.0, 1.0, 0.45), 0.06, 0.16, 0.4, Vector3(0, 0.04, 0), 18),
	], "anims": [{"at": Vector3(0, 0.5, 0), "parts": [
		_p(_c("c7d0db", 0.8), ShapeKit.sphere(0.26, 0.1, 20), Vector3.ZERO),
		_ball(_c("8fffd8", 0.6, 0.6, 0.7), 0.1, Vector3(0, 0.05, 0), 0.12),
		_ball(_glow("ffd23f", 2.0), 0.02, Vector3(0.2, -0.01, 0.0), -1.0, 0.0),
		_ball(_glow("ff4f8b", 2.0), 0.02, Vector3(-0.2, -0.01, 0.0), -1.0, 0.0),
	], "anim": {"kind": "bob", "speed": 1.4, "amount": 0.03}}]}


## Our own robot: an orange helmet with a green visor in a graphite band, round ear pods and one
## swept-back fin on top, over a graphite collar.
static func _mecha_bust() -> Dictionary:
	var orange := _c("ff8a2a", 0.5)
	var graphite := _c("4a505c", 0.4)
	var fin := PackedVector2Array([Vector2(0.09, 0.0), Vector2(-0.07, 0.0), Vector2(-0.13, 0.14), Vector2(-0.02, 0.06)])
	return {"parts": [
		_box(_c("2a2d36", 0.3), Vector3(0.3, 0.12, 0.3), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_box(graphite, Vector3(0.36, 0.14, 0.24), Vector3(0, 0.12, 0), Basis.IDENTITY, 0.04),
		_box(orange, Vector3(0.22, 0.2, 0.22), Vector3(0, 0.26, 0), Basis.IDENTITY, 0.07),
		_box(graphite, Vector3(0.2, 0.08, 0.02), Vector3(0, 0.3, 0.105), Basis.IDENTITY, 0.02),
		_box(_glow("2fd25a", 0.8), Vector3(0.16, 0.04, 0.01), Vector3(0, 0.32, 0.117), Basis.IDENTITY, 0.0, 0.0),
		_p(graphite, ShapeKit.cylinder(0.045, 0.045, 0.04, 14), Vector3(0.125, 0.35, 0), _rot(Vector3.BACK, PI / 2.0)),
		_p(graphite, ShapeKit.cylinder(0.045, 0.045, 0.04, 14), Vector3(-0.125, 0.35, 0), _rot(Vector3.BACK, PI / 2.0)),
		_p(_c("d9541a", 0.6), ShapeKit.prism(fin, 0.02, 0.005), Vector3(0, 0.455, 0), _rot(Vector3.UP, -PI / 2.0)),
	]}


# Lights

static func _oil_lantern() -> Dictionary:
	var metal := _c("b77a45", 0.6)
	return {"parts": [
		_disc(metal, 0.12, 0.05, Vector3.ZERO), _tube(_c("cfeaff", 0.7, 0.0, 0.4), 0.07, 0.09, 0.22, Vector3(0, 0.05, 0), 16),
		_tube(metal, 0.04, 0.1, 0.06, Vector3(0, 0.27, 0), 16), _ring(metal, 0.06, 0.075, Vector3(0, 0.38, 0), _rot(Vector3.RIGHT, PI / 2.0)),
	], "anims": [_flame(Vector3(0, 0.1, 0), 1.4)]}


static func _candle_trio() -> Dictionary:
	var wax := _c("fff4dc", 0.3)
	var parts: Array = [_disc(_c("e8344e", 0.4), 0.24, 0.03, Vector3.ZERO)]
	var anims: Array = []
	for c: Array in [[-0.1, 0.0, 0.3], [0.08, -0.04, 0.22], [0.02, 0.1, 0.16]]:
		parts.append(_cyl(wax, 0.05, c[2], Vector3(c[0], 0.03, c[1]), 12))
		anims.append(_flame(Vector3(c[0], 0.03 + c[2], c[1])))
	return {"parts": parts, "anims": anims}


static func _candelabra() -> Dictionary:
	var gold := _c("ffcf3f", 0.9)
	var parts: Array = [_tube(gold, 0.04, 0.14, 0.08, Vector3.ZERO), _cyl(gold, 0.02, 0.36, Vector3(0, 0.08, 0), 8)]
	var anims: Array = []
	for i in 5:
		var x := (i - 2) * 0.1
		var y := 0.44 if i == 2 else 0.38
		if i != 2:
			parts.append(_cyl(gold, 0.012, absf(x), Vector3(0, 0.36, 0), 6, _rot(Vector3.BACK, -signf(x) * PI / 2.0)))
			parts.append(_cyl(gold, 0.012, 0.04, Vector3(x, 0.34, 0), 6))
		parts.append(_cyl(_c("fff4dc", 0.3), 0.022, 0.12, Vector3(x, y, 0), 8))
		anims.append(_flame(Vector3(x, y + 0.12, 0), 0.8))
	return {"parts": parts, "anims": anims}


static func _firefly_jar() -> Dictionary:
	var anims: Array = []
	for i in 4:
		anims.append({"at": Vector3(cos(i * 1.6) * 0.04, 0.12 + i * 0.05, sin(i * 1.6) * 0.04), "parts": [_ball(_glow("ffe066", 3.0), 0.016, Vector3.ZERO, -1.0, 0.0)],
			"anim": {"kind": "float", "speed": 1.6 + i * 0.3, "amount": 0.04, "phase": i * 1.3}})
	return {"parts": [
		_cyl(_c("cfeaff", 0.7, 0.0, 0.35), 0.12, 0.34, Vector3.ZERO, 16, Basis.IDENTITY, 0.01),
		_cyl(_c("b77a45", 0.5), 0.1, 0.04, Vector3(0, 0.34, 0), 16),
		_ring(_c("8b5cf6", 0.3), 0.09, 0.105, Vector3(0, 0.32, 0)),
	], "anims": anims}


static func _crystal_cluster() -> Dictionary:
	var rock := _c("4a3a6a", 0.2)
	var parts: Array = [_ball(rock, 0.2, Vector3(0, 0.04, 0), 0.16)]
	var shards := [[0.0, 0.0, 0.0, 0.42, "b05cff"], [0.1, 0.02, 0.5, 0.3, "2ef6ff"], [-0.1, -0.02, -0.5, 0.32, "b05cff"], [0.04, -0.1, -0.3, 0.24, "2ef6ff"], [-0.04, 0.1, 0.3, 0.22, "ff8ec0"]]
	for s: Array in shards:
		parts.append(_p(_c(s[4], 0.8, 0.9, 0.85), ShapeKit.frustum(6, 0.05, 0.0, s[3], 0.0), Vector3(s[0], 0.1 + s[3] * 0.45, s[1]), _rot(Vector3(1, 0, 0.4), s[2])))
	return {"parts": parts}


# From around the world

static func _treasure_scroll() -> Dictionary:
	var paper := _c("e8d9a8", 0.2)
	return {"parts": [
		_box(paper, Vector3(0.5, 0.01, 0.36), Vector3(0.06, 0, 0), Basis.IDENTITY, 0.0),
		_p(paper, ShapeKit.cylinder(0.05, 0.05, 0.38, 14), Vector3(-0.2, 0.05, 0), _rot(Vector3.RIGHT, PI / 2.0)),
		_box(_c("e8344e", 0.3), Vector3(0.06, 0.004, 0.012), Vector3(0.18, 0.012, 0.06), _rot(Vector3.UP, 0.8), 0.0, 0.0),
		_box(_c("e8344e", 0.3), Vector3(0.06, 0.004, 0.012), Vector3(0.18, 0.012, 0.06), _rot(Vector3.UP, -0.8), 0.0, 0.0),
		_box(_c("8a5a2a", 0.2), Vector3(0.24, 0.004, 0.008), Vector3(0.0, 0.012, -0.02), _rot(Vector3.UP, 0.3), 0.0, 0.0),
		_box(_c("3fae58", 0.2), Vector3(0.1, 0.004, 0.08), Vector3(0.06, 0.012, -0.08), Basis.IDENTITY, 0.0, 0.0),
	]}


static func _ship_bottle() -> Dictionary:
	var lie := _rot(Vector3.BACK, PI / 2.0)
	return {"parts": [
		_box(_c("8a5a2a", 0.3), Vector3(0.08, 0.1, 0.3), Vector3(-0.2, 0, 0), Basis.IDENTITY, 0.01),
		_box(_c("8a5a2a", 0.3), Vector3(0.08, 0.1, 0.3), Vector3(0.2, 0, 0), Basis.IDENTITY, 0.01),
		_p(_c("cfeaff", 0.8, 0.0, 0.35), ShapeKit.cylinder(0.12, 0.12, 0.56, 18), Vector3(0, 0.2, 0), lie, 0.01),
		_p(_c("cfeaff", 0.8, 0.0, 0.35), ShapeKit.cylinder(0.04, 0.12, 0.12, 14), Vector3(0.34, 0.2, 0), lie, 0.01),
		_p(_c("b77a45", 0.2), ShapeKit.cylinder(0.04, 0.04, 0.06, 10), Vector3(0.42, 0.2, 0), lie),
		_box(_c("8a5a2a", 0.3), Vector3(0.28, 0.05, 0.08), Vector3(-0.02, 0.1, 0), Basis.IDENTITY, 0.02),
		_box("fff8ec", Vector3(0.1, 0.12, 0.005), Vector3(-0.06, 0.15, 0), Basis.IDENTITY, 0.0),
		_box("fff8ec", Vector3(0.08, 0.1, 0.005), Vector3(0.06, 0.15, 0), Basis.IDENTITY, 0.0),
	]}


static func _kabuto_stand() -> Dictionary:
	var lacquer := _c("1d1736", 0.6)
	return {"parts": [
		_box(lacquer, Vector3(0.44, 0.14, 0.36), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_box(_c("b8282e", 0.5), Vector3(0.4, 0.02, 0.32), Vector3(0, 0.14, 0), Basis.IDENTITY, 0.01),
		_ball(_c("1d1736", 0.7), 0.17, Vector3(0, 0.3, 0), 0.24),
		_tube(_c("b8282e", 0.5), 0.18, 0.24, 0.1, Vector3(0, 0.16, 0), 20),
		_p(_c("ffcf3f", 0.9), ShapeKit.prism(PackedVector2Array([Vector2(-0.2, 0.18), Vector2(-0.04, 0), Vector2(0.04, 0), Vector2(0.2, 0.18), Vector2(0.03, 0.04), Vector2(-0.03, 0.04)]), 0.02, 0.005), Vector3(0, 0.38, 0.12)),
	]}


static func _shuriken_board() -> Dictionary:
	var parts: Array = [_disc("1d1736", 0.12, 0.04, Vector3.ZERO), _box(_c("b77a45", 0.2), Vector3(0.06, 0.24, 0.06), Vector3(0, 0.04, -0.02)),
		_p(_c("b77a45", 0.2), ShapeKit.cylinder(0.24, 0.24, 0.05, 24), Vector3(0, 0.42, 0), _rot(Vector3.RIGHT, PI / 2.0))]
	parts.append(_ring(_c("e8344e", 0.3), 0.14, 0.16, Vector3(0, 0.42, 0.027), _rot(Vector3.RIGHT, PI / 2.0)))
	parts.append(_p(_c("e8344e", 0.3), ShapeKit.cylinder(0.05, 0.05, 0.006, 16), Vector3(0, 0.42, 0.028), _rot(Vector3.RIGHT, PI / 2.0), 0.0))
	var star := PackedVector2Array([Vector2(0, 0.06), Vector2(0.015, 0.015), Vector2(0.06, 0), Vector2(0.015, -0.015), Vector2(0, -0.06), Vector2(-0.015, -0.015), Vector2(-0.06, 0), Vector2(-0.015, 0.015)])
	for at: Vector3 in [Vector3(-0.08, 0.5, 0.04), Vector3(0.1, 0.38, 0.04), Vector3(0.0, 0.3, 0.04)]:
		parts.append(_p(_c("c7d0db", 0.9), ShapeKit.prism(star, 0.01, 0.003), at, _rot(Vector3.BACK, at.x * 4.0)))
	return {"parts": parts}


static func _drinking_horn() -> Dictionary:
	var iron := _c("6a7488", 0.6)
	var horn := _c("e8d9b8", 0.4)
	var parts: Array = [_disc(iron, 0.14, 0.04, Vector3.ZERO), _cyl(iron, 0.02, 0.2, Vector3(0, 0.04, 0), 8)]
	for i in 5:
		var t := i / 4.0
		parts.append(_ball(horn, 0.06 - t * 0.045, Vector3(-0.18 + t * 0.36, 0.26 + sin(t * PI) * 0.1 - t * 0.04, 0), -1.0, 0.012))
	parts.append(_ring(_c("ffcf3f", 0.8), 0.05, 0.065, Vector3(-0.18, 0.26, 0), _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts}


static func _mini_sphinx() -> Dictionary:
	var stone := _c("e8c98a", 0.1)
	return {"parts": [
		_box(stone, Vector3(0.36, 0.08, 0.64), Vector3(0, 0, -0.04), Basis.IDENTITY, 0.02),
		_cap(stone, 0.11, 0.42, Vector3(0, 0.18, -0.08), _rot(Vector3.RIGHT, PI / 2.0)),
		_box(stone, Vector3(0.08, 0.06, 0.24), Vector3(-0.08, 0.08, 0.2), Basis.IDENTITY, 0.02),
		_box(stone, Vector3(0.08, 0.06, 0.24), Vector3(0.08, 0.08, 0.2), Basis.IDENTITY, 0.02),
		_box(stone, Vector3(0.14, 0.18, 0.12), Vector3(0, 0.24, 0.14), Basis.IDENTITY, 0.03),
		_p(_c("1f6bd6", 0.4), ShapeKit.prism(PackedVector2Array([Vector2(-0.12, -0.12), Vector2(0.12, -0.12), Vector2(0.08, 0.06), Vector2(-0.08, 0.06)]), 0.12, 0.01), Vector3(0, 0.38, 0.12)),
		_box(_c("ffcf3f", 0.7), Vector3(0.16, 0.02, 0.13), Vector3(0, 0.37, 0.12), Basis.IDENTITY, 0.0),
	]}


static func _broken_column() -> Dictionary:
	var marble := _c("f4f0e8", 0.4)
	var parts: Array = [_box(marble, Vector3(0.36, 0.06, 0.36), Vector3.ZERO, Basis.IDENTITY, 0.01), _cyl(marble, 0.15, 0.42, Vector3(0, 0.06, 0), 16)]
	for i in 8:
		var a := TAU * i / 8.0
		parts.append(_cyl(_c("c7c0b0", 0.2), 0.012, 0.42, Vector3(cos(a) * 0.148, 0.06, sin(a) * 0.148), 4, Basis.IDENTITY, 0.0))
	parts.append(_ring(_c("6aa84a", 0.2), 0.13, 0.17, Vector3(0, 0.49, 0)))
	return {"parts": parts}


static func _gear(radius: float, teeth: int, color: Dictionary) -> Array:
	var parts: Array = [_p(color, ShapeKit.cylinder(radius, radius, 0.03, 20), Vector3.ZERO, _rot(Vector3.RIGHT, PI / 2.0))]
	for i in teeth:
		var a := TAU * i / teeth
		parts.append(_box(color, Vector3(0.03, 0.04, 0.03), Vector3(cos(a), sin(a), 0) * radius, _rot(Vector3.BACK, a - PI / 2.0), 0.005))
	return parts


static func _gear_clock() -> Dictionary:
	var brass := _c("d8a03a", 0.8)
	var copper := _c("c8642a", 0.7)
	return {"parts": [
		_box(_c("6b3e22", 0.3), Vector3(0.6, 0.06, 0.24), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_box(_c("6b3e22", 0.3), Vector3(0.06, 0.5, 0.06), Vector3(0, 0.06, -0.08), Basis.IDENTITY, 0.01),
		_p("fff0d0", ShapeKit.cylinder(0.12, 0.12, 0.02, 24), Vector3(0, 0.5, -0.02), _rot(Vector3.RIGHT, PI / 2.0)),
		_ring(brass, 0.12, 0.14, Vector3(0, 0.5, -0.02), _rot(Vector3.RIGHT, PI / 2.0)),
	], "anims": [
		{"at": Vector3(-0.18, 0.28, 0.0), "parts": _gear(0.09, 9, brass), "anim": {"kind": "spin_z", "speed": 1.2}},
		{"at": Vector3(0.14, 0.24, 0.0), "parts": _gear(0.07, 7, copper), "anim": {"kind": "spin_z", "speed": -1.6}},
		{"at": Vector3(0, 0.5, 0.0), "parts": [_box("1d1736", Vector3(0.012, 0.09, 0.01), Vector3(0, 0.0, 0), Basis.IDENTITY, 0.0, 0.0)], "anim": {"kind": "spin_z", "speed": -0.6}},
	]}


static func _cowboy_boots() -> Dictionary:
	var leather := _c("8a4a1a", 0.4)
	var parts: Array = []
	for x: float in [-0.1, 0.1]:
		parts.append(_box(leather, Vector3(0.12, 0.08, 0.32), Vector3(x, 0, 0.04), Basis.IDENTITY, 0.04))
		parts.append(_box(leather, Vector3(0.12, 0.34, 0.14), Vector3(x, 0.05, -0.04), Basis.IDENTITY, 0.03))
		parts.append(_box(_c("e0a860", 0.3), Vector3(0.13, 0.04, 0.15), Vector3(x, 0.35, -0.04), Basis.IDENTITY, 0.01))
		parts.append(_ring(_c("c7d0db", 0.9), 0.02, 0.035, Vector3(x, 0.05, -0.13), _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts}


static func _specimen_jar() -> Dictionary:
	return {"parts": [
		_cyl(_c("7dff5a", 0.3, 0.5, 0.55), 0.13, 0.34, Vector3.ZERO, 16, Basis.IDENTITY, 0.01),
		_cyl(_c("4a5a3a", 0.5), 0.14, 0.05, Vector3(0, 0.34, 0), 16),
	], "anims": [{"at": Vector3(0, 0.17, 0), "parts": [
		_ball(_c("fff8ec", 0.3), 0.05, Vector3.ZERO), _ball(_c("1d1736", 0.3), 0.025, Vector3(0, 0, 0.04)),
	], "anim": {"kind": "float", "speed": 0.8, "amount": 0.03}}]}


static func _castle_model() -> Dictionary:
	var stone := _c("c4c9d6", 0.2)
	var roof := _c("2f4fae", 0.3)
	var parts: Array = [_box(_c("6aa84a", 0.2), Vector3(0.7, 0.04, 0.6), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_box(stone, Vector3(0.4, 0.28, 0.3), Vector3(0, 0.04, -0.04), Basis.IDENTITY, 0.01),
		_box("6b3e22", Vector3(0.1, 0.14, 0.01), Vector3(0, 0.04, 0.115), Basis.IDENTITY, 0.0)]
	for at: Vector3 in [Vector3(-0.22, 0.04, 0.1), Vector3(0.22, 0.04, 0.1), Vector3(-0.22, 0.04, -0.18), Vector3(0.22, 0.04, -0.18)]:
		parts.append(_cyl(stone, 0.07, 0.38, at, 12))
		parts.append(_cone(roof, 0.09, 0.16, at + Vector3(0, 0.38, 0)))
	parts.append(_cyl("1d1736", 0.006, 0.12, Vector3(0.22, 0.58, 0.1), 4))
	parts.append(_box(_c("c8342d", 0.3), Vector3(0.06, 0.04, 0.005), Vector3(0.25, 0.65, 0.1), Basis.IDENTITY, 0.0, 0.0))
	return {"parts": parts}


static func _spellbook() -> Dictionary:
	var cover := _c("8b5cf6", 0.4)
	return {"parts": [
		_box(cover, Vector3(0.6, 0.04, 0.42), Vector3.ZERO, Basis.IDENTITY, 0.01),
		_box("fff4dc", Vector3(0.28, 0.05, 0.38), Vector3(-0.14, 0.04, 0), _rot(Vector3.BACK, 0.1), 0.01),
		_box("fff4dc", Vector3(0.28, 0.05, 0.38), Vector3(0.14, 0.04, 0), _rot(Vector3.BACK, -0.1), 0.01),
		_ring(_glow("2ef6ff", 2.0), 0.05, 0.065, Vector3(0.14, 0.11, 0)),
		_box(_glow("ffcf3f", 1.6), Vector3(0.16, 0.004, 0.02), Vector3(-0.14, 0.11, -0.06), _rot(Vector3.BACK, 0.1), 0.0, 0.0),
		_box(_glow("ffcf3f", 1.6), Vector3(0.12, 0.004, 0.02), Vector3(-0.14, 0.11, 0.04), _rot(Vector3.BACK, 0.1), 0.0, 0.0),
	], "anims": [{"at": Vector3(0.14, 0.2, 0), "parts": [_ball(_glow("2ef6ff", 2.4), 0.025, Vector3.ZERO, -1.0, 0.0)], "anim": {"kind": "float", "speed": 1.4, "amount": 0.04}}]}


# Holidays

static func _pumpkin(at: Vector3, r: float) -> Array:
	var orange := _c("ff8a1f", 0.3)
	var parts: Array = []
	for i in 5:
		var a := TAU * i / 5.0
		parts.append(_ball(orange, r * 0.6, at + Vector3(cos(a) * r * 0.4, r * 0.85, sin(a) * r * 0.4), r * 1.6))
	parts.append(_cyl(_c("4a6b2a", 0.2), r * 0.12, r * 0.4, at + Vector3(0, r * 1.6, 0), 6))
	parts.append(_p(_glow("ffcf3f", 1.8), ShapeKit.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, 0.06)]), 0.02, 0.0), at + Vector3(-r * 0.3, r, r * 0.95), Basis.IDENTITY, 0.0))
	parts.append(_p(_glow("ffcf3f", 1.8), ShapeKit.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, 0.06)]), 0.02, 0.0), at + Vector3(r * 0.3, r, r * 0.95), Basis.IDENTITY, 0.0))
	parts.append(_box(_glow("ffcf3f", 1.8), Vector3(r * 0.9, r * 0.12, 0.02), at + Vector3(0, r * 0.55, r * 0.95), Basis.IDENTITY, 0.0, 0.0))
	return parts


static func _pumpkin_candles() -> Dictionary:
	var parts := _pumpkin(Vector3(0, 0, 0), 0.2)
	var anims: Array = []
	for c: Array in [[-0.3, 0.26], [0.3, 0.18]]:
		parts.append(_cyl(_c("fff4dc", 0.3), 0.05, c[1], Vector3(c[0], 0, 0.04), 12))
		parts.append(_cyl(_c("8b5cf6", 0.3), 0.07, 0.02, Vector3(c[0], 0, 0.04), 12))
		anims.append(_flame(Vector3(c[0], c[1], 0.04)))
	return {"parts": parts, "anims": anims}


static func _candy_bucket() -> Dictionary:
	var parts := _pumpkin(Vector3.ZERO, 0.16)
	parts.append(_ring("1d1736", 0.15, 0.165, Vector3(0, 0.3, 0), _rot(Vector3.BACK, PI / 2.0)))
	var colors := ["8b5cf6", "27c98f", "e8344e", "ffd23f"]
	for i in 6:
		var a := TAU * i / 6.0
		parts.append(_box(_c(colors[i % 4], 0.5), Vector3(0.08, 0.04, 0.04), Vector3(cos(a) * 0.07, 0.3, sin(a) * 0.07), _rot(Vector3.UP, a), 0.015))
	return {"parts": parts}


static func _skull_candle() -> Dictionary:
	var bone := _c("f4f0e8", 0.3)
	return {"parts": [
		_disc(_c("1d1736", 0.3), 0.16, 0.03, Vector3.ZERO),
		_ball(bone, 0.13, Vector3(0, 0.16, 0), 0.24), _box(bone, Vector3(0.12, 0.08, 0.1), Vector3(0, 0.03, 0.03), Basis.IDENTITY, 0.03),
		_ball("1d1736", 0.035, Vector3(-0.045, 0.17, 0.11), -1.0, 0.0), _ball("1d1736", 0.035, Vector3(0.045, 0.17, 0.11), -1.0, 0.0),
		_cyl(_c("fff4dc", 0.3), 0.04, 0.12, Vector3(0, 0.28, 0), 10),
		_cyl(_c("fff4dc", 0.3), 0.012, 0.08, Vector3(0.05, 0.22, 0.06), 6),
	], "anims": [_flame(Vector3(0, 0.4, 0))]}


static func _tabletop_tree() -> Dictionary:
	var green := _c("2f8f4e", 0.2)
	var parts: Array = [_box(_c("e63946", 0.4), Vector3(0.18, 0.12, 0.18), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_cyl("6b3e22", 0.03, 0.08, Vector3(0, 0.12, 0), 8)]
	for tier in 3:
		parts.append(_cone(green, 0.24 - tier * 0.06, 0.24, Vector3(0, 0.16 + tier * 0.14, 0)))
	var baubles := [["ff4f5a", 0.14, 0.24], ["ffcf3f", -0.12, 0.3], ["3d8bff", 0.08, 0.42], ["ff4f5a", -0.06, 0.5]]
	for b: Array in baubles:
		parts.append(_ball(_c(b[0], 0.7), 0.03, Vector3(b[1], b[2], 0.12 - abs(b[1]) * 0.3)))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.62, 0), "parts": [
		_p(_glow("ffcf3f", 1.8), ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.06, 0.025), 0.02, 0.004), Vector3.ZERO)],
		"anim": {"kind": "turn", "speed": 1.0, "amount": 0.6}}]}


static func _present(at: Vector3, size: Vector3, wrap: String, ribbon: String, yaw := 0.0) -> Array:
	var b := _rot(Vector3.UP, yaw)
	return [_box(_c(wrap, 0.3), size, at, b, 0.02), _box(_c(ribbon, 0.5), Vector3(size.x + 0.01, size.y + 0.01, 0.04), at, b, 0.005, 0.0),
		_box(_c(ribbon, 0.5), Vector3(0.04, size.y + 0.01, size.z + 0.01), at, b, 0.005, 0.0),
		_ring(_c(ribbon, 0.5), 0.02, 0.04, at + Vector3(0, size.y + 0.02, 0), b * _rot(Vector3.RIGHT, PI / 2.0))]


static func _gift_stack() -> Dictionary:
	var parts: Array = []
	parts.append_array(_present(Vector3(0, 0, 0), Vector3(0.36, 0.24, 0.3), "e63946", "ffcf3f", 0.1))
	parts.append_array(_present(Vector3(0.02, 0.24, 0), Vector3(0.24, 0.18, 0.2), "2f8f4e", "fff8ec", -0.3))
	parts.append_array(_present(Vector3(0.0, 0.42, 0), Vector3(0.14, 0.12, 0.12), "ffcf3f", "e63946", 0.4))
	return {"parts": parts}


static func _gingerbread_house() -> Dictionary:
	var cookie := _c("c8803f", 0.2)
	var icing := _c("ffffff", 0.3)
	var roof := PackedVector2Array([Vector2(-0.3, 0), Vector2(0.3, 0), Vector2(0, 0.26)])
	var parts: Array = [_box(cookie, Vector3(0.46, 0.3, 0.4), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_p(icing, ShapeKit.prism(roof, 0.48, 0.02), Vector3(0, 0.3, 0)),
		_p(cookie, ShapeKit.prism(PackedVector2Array([Vector2(-0.26, 0.0), Vector2(0.26, 0.0), Vector2(0, 0.22)]), 0.5, 0.01), Vector3(0, 0.3, 0), Basis.IDENTITY, 0.0),
		_box(_c("e63946", 0.4), Vector3(0.1, 0.16, 0.01), Vector3(0, 0.0, 0.2), Basis.IDENTITY, 0.01),
		_box(icing, Vector3(0.08, 0.08, 0.01), Vector3(-0.14, 0.14, 0.2), Basis.IDENTITY, 0.01),
		_box(icing, Vector3(0.08, 0.08, 0.01), Vector3(0.14, 0.14, 0.2), Basis.IDENTITY, 0.01),
		_cyl(cookie, 0.04, 0.12, Vector3(0.14, 0.44, -0.06), 10)]
	var gumdrops := ["e63946", "27c98f", "ffcf3f", "8b5cf6"]
	for i in 4:
		parts.append(_ball(_c(gumdrops[i], 0.5), 0.03, Vector3(-0.15 + i * 0.1, 0.33, 0.22), 0.04))
	return {"parts": parts}


static func _heart_box() -> Dictionary:
	var heart := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		heart.append(Vector2(16.0 * pow(sin(t), 3), 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)) * 0.018)
	var flat := ShapeKit.FLAT
	return {"parts": [
		_p(_c("e8344e", 0.5), ShapeKit.prism(heart, 0.12, 0.02, true), Vector3(0, 0.06, 0), flat),
		_p(_c("ff9ec7", 0.5), ShapeKit.prism(heart, 0.03, 0.01, true), Vector3(0, 0.13, 0), flat),
		_ring(_c("ffcf3f", 0.6), 0.03, 0.05, Vector3(0.0, 0.15, 0.0), _rot(Vector3.RIGHT, PI / 2.0)),
		_ball(_c("6b3e22", 0.5), 0.04, Vector3(0.22, 0.04, 0.24)), _ball(_c("6b3e22", 0.5), 0.04, Vector3(0.3, 0.04, 0.12)),
	]}


static func _love_letters() -> Dictionary:
	var parts: Array = []
	for i in 3:
		var at := Vector3(-0.04 + i * 0.03, i * 0.025, 0.02 * i)
		var b := _rot(Vector3.UP, -0.2 + i * 0.25)
		parts.append(_box(_c("fff4f0", 0.2), Vector3(0.36, 0.025, 0.24), at, b, 0.005))
		parts.append(_ball(_c("e8344e", 0.5), 0.03, at + Vector3(0, 0.03, 0), 0.02))
	parts.append(_box(_c("ff9ec7", 0.3), Vector3(0.38, 0.01, 0.03), Vector3(0.0, 0.08, 0.04), _rot(Vector3.UP, 0.3), 0.0, 0.0))
	return {"parts": parts}


static func _lantern_pair() -> Dictionary:
	var wood := _c("7a0f0f", 0.4)
	var parts: Array = [_box(wood, Vector3(0.7, 0.04, 0.14), Vector3.ZERO), _cyl(wood, 0.02, 0.6, Vector3(-0.3, 0.04, 0), 8), _cyl(wood, 0.02, 0.6, Vector3(0.3, 0.04, 0), 8),
		_cyl(wood, 0.02, 0.64, Vector3(-0.32, 0.64, 0), 8, _rot(Vector3.BACK, -PI / 2.0))]
	var anims: Array = []
	for x: float in [-0.14, 0.14]:
		anims.append({"at": Vector3(x, 0.62, 0), "parts": [
			_cyl(_c("ffcf3f", 0.5), 0.004, 0.06, Vector3(0, -0.06, 0), 4),
			_ball(_c("e8282e", 0.3, 0.6), 0.1, Vector3(0, -0.16, 0), 0.16),
			_cyl(_c("ffcf3f", 0.8), 0.05, 0.02, Vector3(0, -0.24, 0), 12), _cyl(_c("ffcf3f", 0.8), 0.05, 0.02, Vector3(0, -0.1, 0), 12),
			_cyl(_c("e8282e", 0.3), 0.01, 0.08, Vector3(0, -0.32, 0), 4),
		], "anim": {"kind": "nod", "speed": 1.4, "amount": 0.08, "phase": x * 3.0}})
	return {"parts": parts, "anims": anims}


static func _tangerines() -> Dictionary:
	var parts: Array = [_disc(_c("e8282e", 0.4), 0.26, 0.03, Vector3.ZERO), _ring(_c("ffcf3f", 0.6), 0.23, 0.26, Vector3(0, 0.03, 0))]
	for t: Array in [[-0.08, -0.05], [0.09, -0.04], [0.0, 0.09], [0.0, 0.0, 0.08]]:
		var y: float = 0.1 + (float(t[2]) if t.size() > 2 else 0.0)
		parts.append(_ball(_c("ff9a1f", 0.4), 0.075, Vector3(t[0], y, t[1])))
		parts.append(_p(_c("3fae58", 0.2), ShapeKit.capsule(0.015, 0.06, 6), Vector3(t[0] + 0.02, y + 0.075, t[1]), _rot(Vector3.BACK, -1.0)))
	return {"parts": parts}


static func _harvest_pie() -> Dictionary:
	var crust := _c("e0a050", 0.3)
	var parts: Array = [_disc(_c("fff8ec", 0.5), 0.3, 0.02, Vector3.ZERO), _tube(crust, 0.25, 0.21, 0.08, Vector3(0, 0.02, 0)),
		_cyl(_c("c8642a", 0.3), 0.23, 0.005, Vector3(0, 0.095, 0), 24, Basis.IDENTITY, 0.0), _ring(crust, 0.22, 0.26, Vector3(0, 0.1, 0))]
	for i in 4:
		var d := -0.15 + i * 0.1
		parts.append(_box(crust, Vector3(0.44, 0.012, 0.03), Vector3(0, 0.1, d), Basis.IDENTITY, 0.005))
		parts.append(_box(crust, Vector3(0.03, 0.014, 0.44), Vector3(d, 0.1, 0), Basis.IDENTITY, 0.005))
	return {"parts": parts, "anims": _steam(Vector3(0, 0.16, 0))}


static func _corn_basket() -> Dictionary:
	var parts := _basket(0.26, 0.18, "c8944a")
	for i in 5:
		var a := TAU * i / 5.0
		var lean := _rot(Vector3(-sin(a), 0, cos(a)), 0.4)
		parts.append(_p(_c("ffcf3f", 0.3), ShapeKit.capsule(0.045, 0.3, 10), Vector3(cos(a) * 0.08, 0.3, sin(a) * 0.08), lean))
		parts.append(_p(_c("5fbf5a", 0.2), ShapeKit.capsule(0.03, 0.22, 8), Vector3(cos(a) * 0.1, 0.24, sin(a) * 0.1), _rot(Vector3(-sin(a), 0, cos(a)), 0.7)))
	return {"parts": parts}


static func _sand_bucket() -> Dictionary:
	var parts: Array = [_disc(_c("eccf8a", 0.1), 0.3, 0.03, Vector3.ZERO), _tube(_c("3d8bff", 0.4), 0.12, 0.1, 0.22, Vector3(-0.1, 0.03, 0), 16),
		_ring("1d1736", 0.12, 0.13, Vector3(-0.1, 0.22, 0), _rot(Vector3.BACK, 1.2)),
		_tube(_c("eccf8a", 0.1), 0.06, 0.09, 0.12, Vector3(0.14, 0.03, 0.04), 12), _cone(_c("eccf8a", 0.1), 0.05, 0.08, Vector3(0.14, 0.15, 0.04)),
		_cyl("1d1736", 0.005, 0.1, Vector3(0.14, 0.2, 0.04), 4), _box(_c("ff4f5a", 0.3), Vector3(0.05, 0.03, 0.005), Vector3(0.165, 0.27, 0.04), Basis.IDENTITY, 0.0, 0.0),
		_box(_c("ff4f5a", 0.4), Vector3(0.06, 0.02, 0.22), Vector3(0.05, 0.05, -0.16), _rot(Vector3.UP, 0.6), 0.01)]
	return {"parts": parts}


static func _seashell_jar() -> Dictionary:
	var parts: Array = [_cyl(_c("cfeaff", 0.7, 0.0, 0.35), 0.11, 0.3, Vector3.ZERO, 16, Basis.IDENTITY, 0.01), _cyl(_c("b77a45", 0.4), 0.09, 0.05, Vector3(0, 0.3, 0), 14)]
	for i in 5:
		var a := TAU * i / 5.0
		parts.append(_ball(_c(["ffb0a0", "fff4dc", "ffcf9a"][i % 3], 0.4), 0.04, Vector3(cos(a) * 0.05, 0.05 + (i % 2) * 0.06, sin(a) * 0.05), 0.04))
	parts.append(_p(_c("ff8a1f", 0.4), ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.07, 0.03), 0.02, 0.005), Vector3(0.18, 0.02, 0.1), ShapeKit.FLAT))
	return {"parts": parts}


static func _party_hats() -> Dictionary:
	var parts: Array = []
	var hats := [[-0.14, 0.0, "8b5cf6", "ffd23f"], [0.1, 0.06, "27c98f", "ff4f8b"], [0.0, -0.12, "ffd23f", "3d8bff"]]
	for h: Array in hats:
		parts.append(_cone(_c(h[2], 0.4), 0.08, 0.24, Vector3(h[0], 0, h[1])))
		parts.append(_ball(_c(h[3], 0.4), 0.025, Vector3(h[0], 0.25, h[1])))
		parts.append(_ring(_c(h[3], 0.4), 0.05, 0.065, Vector3(h[0], 0.08, h[1])))
	parts.append(_cyl(_c("ff4f8b", 0.4), 0.02, 0.2, Vector3(0.18, 0.02, -0.08), 8, _rot(Vector3.BACK, PI / 2.0)))
	return {"parts": parts}


static func _countdown_clock() -> Dictionary:
	var gold := _c("ffcf3f", 0.9)
	var face := _rot(Vector3.RIGHT, PI / 2.0)
	return {"parts": [
		_box(_c("1d1736", 0.4), Vector3(0.34, 0.06, 0.2), Vector3.ZERO, Basis.IDENTITY, 0.02),
		_p(gold, ShapeKit.cylinder(0.18, 0.18, 0.06, 28), Vector3(0, 0.26, 0), face),
		_p("fff8ec", ShapeKit.cylinder(0.15, 0.15, 0.02, 28), Vector3(0, 0.26, 0.035), face, 0.0),
		_box("1d1736", Vector3(0.016, 0.12, 0.01), Vector3(0, 0.26, 0.05), Basis.IDENTITY, 0.0, 0.0),
		_box("1d1736", Vector3(0.016, 0.1, 0.01), Vector3(-0.004, 0.26, 0.052), _rot(Vector3.BACK, -0.1), 0.0, 0.0),
		_ball(gold, 0.03, Vector3(0, 0.46, 0)),
	]}


static func _banderitas_post() -> Dictionary:
	var wood := _c("b77a45", 0.3)
	var parts: Array = [_disc(wood, 0.08, 0.04, Vector3(-0.36, 0, 0)), _disc(wood, 0.08, 0.04, Vector3(0.36, 0, 0)),
		_cyl(wood, 0.018, 0.6, Vector3(-0.36, 0.04, 0), 8), _cyl(wood, 0.018, 0.6, Vector3(0.36, 0.04, 0), 8)]
	var colors := ["e8344e", "ffd23f", "3d8bff", "27c98f", "ff8a1f", "8b5cf6"]
	var anims: Array = []
	for i in 6:
		var x := -0.28 + i * 0.112
		var y := 0.62 - 0.08 * sin(PI * (i + 0.5) / 6.0)
		anims.append({"at": Vector3(x, y, 0), "parts": [_p(_c(colors[i], 0.2), ShapeKit.prism(PackedVector2Array([Vector2(-0.045, 0), Vector2(0.045, 0), Vector2(0, -0.1)]), 0.005, 0.0), Vector3.ZERO)],
			"anim": {"kind": "sway", "speed": 2.0, "amount": 0.15, "phase": i * 0.7}})
	return {"parts": parts, "anims": anims}


static func _flag_cup() -> Dictionary:
	var parts: Array = [_tube(_c("fff8ec", 0.4), 0.1, 0.08, 0.18, Vector3.ZERO, 16)]
	var flags := [["0038a8", -0.3], ["ce1126", 0.0], ["fcd116", 0.3]]
	for f: Array in flags:
		var stick := _rot(Vector3.BACK, f[1])
		parts.append(_cyl("6b3e22", 0.008, 0.4, Vector3(0, 0.08, 0), 4, stick))
		parts.append(_box(_c(f[0], 0.2), Vector3(0.14, 0.09, 0.006), Vector3(0, 0.08, 0) + stick * Vector3(0.07, 0.3, 0), stick, 0.0))
	return {"parts": parts}
