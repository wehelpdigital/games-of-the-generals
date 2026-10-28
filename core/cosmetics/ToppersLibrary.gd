class_name ToppersLibrary
extends RefCounted
## Table toppers: little toys, plants and flags a player puts beside their half of the board (up to
## nine; see Toppers3D). Each stands anywhere along a rim of that half (RIMS: left, back, right),
## saved as {zone, t} with t from 0 to 1 along the rim, at least MIN_GAP from the others. Older
## loadouts named one of nine fixed SPOTS; those map to their old places. The opponent sees them too. Every toy is built from primitives (ShapeKit)
## in flat toon colours with an ink outline, baked once and shared; moving parts are separate nodes
## tagged with an "anim" meta that Toppers3D plays (sway, spin, bob, wave...).
##
## Flag items are poles; the cloth is the player's own design (FlagFactory) stored in the loadout.
## A flag item's "cloth" says which kind of cloth it flies: a waving flag (the default), a portrait
## banner hanging from an arm, a tall feather flag, or a country's flag (CountryFlags; "country"
## fixes which one).
##
## Besides STYLES there is a flag for every country (styles() builds them from CountryFlags):
## "topper_country_<code>" ("gb-sct" as "gb_sct"), each always flying its own country. The
## Philippines keeps its own item, the Philippine Flag, free for every player (CosmeticCatalog's
## STARTER): the Philippine flag may not be sold on merchandise. Flags with religious writing
## (CountryFlags.NOT_SOLD) are "retired": no longer sold, kept by those who own them.

const STYLES := {
	"topper_flag_wood": {"name": "Field Flag", "rarity": "common", "collection": "military_classic", "kind": "flag", "desc": "A wooden pole for a flag you design yourself: shape, colours, emblem or your own picture.",
		"swatch": [Color("b77a45"), Color("e8344e"), Color("ffd23f")]},
	"topper_flag_steel": {"name": "Steel Standard", "rarity": "rare", "collection": "military_classic", "kind": "flag", "desc": "A polished steel standard with a spear tip. Fly your own design.",
		"swatch": [Color("c7d0db"), Color("3d8bff"), Color("1d1736")]},
	"topper_flag_gold": {"name": "Golden Banner", "rarity": "epic", "collection": "royal_gold", "kind": "flag", "desc": "A gold pole crowned with a star, for a flag worth saluting.",
		"swatch": [Color("ffd54a"), Color("e0a520"), Color("8b5cf6")]},
	"topper_flag_philippines": {"name": "Philippine Flag", "rarity": "common", "collection": "country_flags", "kind": "flag", "cloth": "country", "country": "ph", "region": "Asia", "tags": "Philippines Pilipinas Pinas ph", "desc": "The sun and three stars, flying proud on a white pole crowned with a golden sun. Free for every player.",
		"swatch": [Color("0038a8"), Color("ce1126"), Color("fcd116"), Color("ffffff")]},
	"topper_flag_world": {"name": "World Flags", "rarity": "rare", "collection": "country_flags", "kind": "flag", "cloth": "country", "tags": "country countries nation world", "desc": "Fly any country's flag: pick from 254 nations and territories, and switch whenever you like.",
		"swatch": [Color("3d8bff"), Color("e8344e"), Color("ffd23f"), Color("27c98f")]},
	"topper_banner_hall": {"name": "Hall Banner", "rarity": "rare", "collection": "royal_gold", "kind": "flag", "cloth": "banner", "desc": "A tall portrait banner hanging from a golden arm. Upload your own picture, or design it: shape, colours, emblem.",
		"swatch": [Color("8b5cf6"), Color("ffcf3f"), Color("1d1736")]},
	"topper_feather_flag": {"name": "Feather Flag", "rarity": "rare", "collection": "classics", "kind": "flag", "cloth": "feather", "desc": "A tall curved feather flag, like at a fiesta or a race track. Upload your own picture, or design it.",
		"swatch": [Color("ff4f8b"), Color("3d8bff"), Color("ffffff")]},
	"topper_cactus": {"name": "Potted Cactus", "rarity": "common", "collection": "wild_west", "kind": "object", "desc": "A prickly little buddy with a pink flower.",
		"swatch": [Color("5fbf5a"), Color("e07a4a"), Color("ff8fbf")]},
	"topper_succulent": {"name": "Succulent", "rarity": "common", "collection": "nature_garden", "kind": "object", "desc": "A chubby rosette in a pastel pot. Low maintenance, high vibes.",
		"swatch": [Color("8fd8a8"), Color("bfe9ff"), Color("ff9ec7")]},
	"topper_bonsai": {"name": "Bonsai", "rarity": "rare", "collection": "nature_garden", "kind": "object", "desc": "A patient little tree for a patient strategist.",
		"swatch": [Color("4fae58"), Color("7a4a2a"), Color("2f5d9e")]},
	"topper_sunflower": {"name": "Sunflower", "rarity": "common", "collection": "nature_garden", "kind": "object", "desc": "Always faces the sunny side of the board.",
		"swatch": [Color("ffd23f"), Color("6b3e22"), Color("5fbf5a")]},
	"topper_rubber_duck": {"name": "Rubber Duck", "rarity": "common", "collection": "toys_fun", "kind": "object", "desc": "Your loyal debugging partner, now a battle advisor.",
		"swatch": [Color("ffd23f"), Color("ff8a1f"), Color("1d1736")]},
	"topper_toy_robot": {"name": "Toy Robot", "rarity": "rare", "collection": "toys_fun", "kind": "object", "desc": "Beep boop. Scans the board with glowing eyes.",
		"swatch": [Color("7fd6ff"), Color("c7d0db"), Color("ff5a5f")]},
	"topper_teddy": {"name": "Teddy Bear", "rarity": "rare", "collection": "cute_candy", "kind": "object", "desc": "A soft general with a dapper bow tie.",
		"swatch": [Color("b77a45"), Color("f3d7a6"), Color("e8344e")]},
	"topper_toy_tank": {"name": "Toy Tank", "rarity": "rare", "collection": "military_classic", "kind": "object", "desc": "A wind-up tank whose turret keeps watch.",
		"swatch": [Color("6f8f4e"), Color("3c4a2e"), Color("ffd23f")]},
	"topper_rocket": {"name": "Toy Rocket", "rarity": "epic", "collection": "space_opera", "kind": "object", "desc": "Hovers on a flickering flame, ready for lift-off.",
		"swatch": [Color("ffffff"), Color("e8344e"), Color("3d8bff"), Color("ffb020")]},
	"topper_dino": {"name": "Dino Buddy", "rarity": "epic", "collection": "toys_fun", "kind": "object", "desc": "A tiny dinosaur nodding along to your every move.",
		"swatch": [Color("6fd06a"), Color("ffd23f"), Color("2c7a3a")]},
	"topper_trophy": {"name": "Champion Trophy", "rarity": "epic", "collection": "royal_gold", "kind": "object", "desc": "A slowly spinning gold cup. Remind them who won last time.",
		"swatch": [Color("ffd54a"), Color("e0a520"), Color("4a2a1a")]},
	"topper_lucky_cat": {"name": "Lucky Cat", "rarity": "rare", "collection": "toys_fun", "kind": "object", "desc": "Waves its paw to beckon good fortune your way.",
		"swatch": [Color("ffffff"), Color("e8344e"), Color("ffd54a")]},
	"topper_snow_globe": {"name": "Snow Globe", "rarity": "epic", "collection": "ice_snow", "kind": "object", "desc": "A tiny winter forest with snow that never stops falling.",
		"swatch": [Color("dff4ff"), Color("2f8f4a"), Color("c8342d")]},
	"topper_lava_lamp": {"name": "Groovy Lamp", "rarity": "epic", "collection": "synthwave", "kind": "object", "desc": "Glowing wax blobs drift up and down. Very chill. Very strategic.",
		"swatch": [Color("ff6a1a"), Color("8b5cf6"), Color("c7d0db")]},
	"topper_coffee_mug": {"name": "Coffee Mug", "rarity": "common", "collection": "classics", "kind": "object", "desc": "Steaming hot fuel for long matches.",
		"swatch": [Color("27c98f"), Color("6b3e22"), Color("ffffff")]},
	"topper_mini_fan": {"name": "Mini Fan", "rarity": "rare", "collection": "classics", "kind": "object", "desc": "Keeps your cool when the game heats up.",
		"swatch": [Color("7fd6ff"), Color("ffffff"), Color("1d1736")]},
	"topper_piggy_bank": {"name": "Piggy Bank", "rarity": "common", "collection": "toys_fun", "kind": "object", "desc": "Saving up credits for the next legendary.",
		"swatch": [Color("ff9ec7"), Color("ff6f9f"), Color("1d1736")]},
	"topper_crystal_ball": {"name": "Crystal Ball", "rarity": "legendary", "collection": "magical_sparkle", "kind": "object", "desc": "Swirling with visions of your opponent's next move (probably).",
		"swatch": [Color("b05cff"), Color("2ef6ff"), Color("1b1440")]},
	"topper_tombstone": {"name": "Tombstone", "rarity": "rare", "kind": "object", "season": "halloween", "desc": "A mossy old grave with a shy little ghost floating above.",
		"swatch": [Color("9a94b0"), Color("5fa85a"), Color("ffffff")]},
	"topper_jack_o_lantern": {"name": "Jack-o'-Lantern", "rarity": "epic", "kind": "object", "season": "halloween", "desc": "A carved pumpkin with a flickering, glowing grin.",
		"swatch": [Color("ff8a1f"), Color("ffcf3f"), Color("4a6b2a")]},
	"topper_cauldron": {"name": "Witch's Cauldron", "rarity": "epic", "kind": "object", "season": "halloween", "desc": "Bubbling green brew over a little fire. Double, double...",
		"swatch": [Color("2a2d40"), Color("7dff5a"), Color("ff8a1f")]},
	"topper_parol": {"name": "Parol", "rarity": "epic", "kind": "object", "season": "christmas", "desc": "A glowing Filipino star lantern with ribbon tails, swaying on its stand.",
		"swatch": [Color("ffcf3f"), Color("e8344e"), Color("3d8bff")]},
	"topper_christmas_tree": {"name": "Christmas Tree", "rarity": "rare", "kind": "object", "season": "christmas", "desc": "A little pine with glowing baubles and a turning star.",
		"swatch": [Color("2f8f4e"), Color("ff4f5a"), Color("ffcf3f")]},
	"topper_twelve_fruits": {"name": "Twelve Round Fruits", "rarity": "rare", "kind": "object", "season": "new_year", "desc": "Twelve round fruits for twelve lucky months.",
		"swatch": [Color("ff9a1f"), Color("e8344e"), Color("8bd14a"), Color("8b5cf6")]},
	"topper_rose_bouquet": {"name": "Rose Bouquet", "rarity": "rare", "kind": "object", "season": "valentines", "desc": "Red roses in a glass vase, for your favourite opponent.",
		"swatch": [Color("e8344e"), Color("5fbf5a"), Color("bfe9ff")]},
	"topper_red_lantern": {"name": "Red Lantern", "rarity": "rare", "kind": "object", "season": "lunar_new_year", "desc": "A glowing red lantern with gold caps and a tassel.",
		"swatch": [Color("e8282e"), Color("ffcf3f"), Color("7a0f0f")]},
	"topper_turkey": {"name": "Proud Turkey", "rarity": "rare", "kind": "object", "season": "thanksgiving", "desc": "Fans its tail and nods along to every move.",
		"swatch": [Color("8a5a2a"), Color("e8a33a"), Color("e8344e")]},
	"topper_cornucopia": {"name": "Cornucopia", "rarity": "epic", "kind": "object", "season": "thanksgiving", "desc": "A horn of plenty spilling over with the harvest.",
		"swatch": [Color("c8944a"), Color("e8344e"), Color("ff9a1f"), Color("6a2a8a")]},
	"topper_sandcastle": {"name": "Sandcastle", "rarity": "common", "kind": "object", "season": "summer", "desc": "Four towers, a keep and a flag. And a bucket, of course.",
		"swatch": [Color("eccf8a"), Color("3d8bff"), Color("ff4f5a")]},
	"topper_bunny": {"name": "Egg Bunny", "rarity": "rare", "kind": "object", "season": "summer", "desc": "A fluffy bunny hugging a painted egg. Its ears never stop twitching.",
		"swatch": [Color("fff6f8"), Color("ffb3d1"), Color("8fd8ff")]},
	"topper_sun_standard": {"name": "Sun & Stars Standard", "rarity": "epic", "kind": "object", "season": "kalayaan", "desc": "A golden sun with three stars turning above blue, red and white ribbons.",
		"swatch": [Color("0038a8"), Color("ce1126"), Color("fcd116"), Color("fffdf5")]},
	"topper_lechon": {"name": "Lechon", "rarity": "epic", "kind": "object", "season": "fiesta", "desc": "The star of every fiesta: crispy, shiny, apple in its mouth.",
		"swatch": [Color("c8641e"), Color("e8344e"), Color("5fbf5a")]},
	"topper_jeepney": {"name": "Jeepney", "rarity": "legendary", "kind": "object", "season": "fiesta", "desc": "A chrome-horsed, rainbow-striped jeepney idling by your side.",
		"swatch": [Color("ff3d7f"), Color("ffd23f"), Color("27c98f"), Color("c7d0db")]},
	"topper_koi_bowl": {"name": "Koi Bowl", "rarity": "rare", "kind": "object", "collection": "great_wave", "desc": "A porcelain bowl where two koi chase each other round and round.",
		"swatch": [Color("f4f8ff"), Color("ff8a3a"), Color("2a4a8a")]},
	"topper_paper_lantern": {"name": "Paper Lantern", "rarity": "rare", "kind": "object", "collection": "great_wave", "desc": "A round paper lantern glowing warm under its little roof.",
		"swatch": [Color("fff4dc"), Color("e8341c"), Color("1d1736")]},
	"topper_parrot": {"name": "Ship's Parrot", "rarity": "epic", "kind": "object", "collection": "treasure_seas", "desc": "A loud red parrot on its perch, nodding at every bold move.",
		"swatch": [Color("e8282e"), Color("ffcf3f"), Color("3d8bff")]},
	"topper_treasure_chest": {"name": "Treasure Chest", "rarity": "epic", "kind": "object", "collection": "treasure_seas", "desc": "An open chest spilling gold coins and one fat ruby.",
		"swatch": [Color("8a5a2a"), Color("ffcf3f"), Color("e8282e")]},
	"topper_stone_lantern": {"name": "Stone Lantern", "rarity": "rare", "kind": "object", "collection": "samurai_ronin", "desc": "A mossy garden lantern with a candle glowing inside.",
		"swatch": [Color("a8a8a0"), Color("ffd58a"), Color("5a5a52")]},
	"topper_training_dummy": {"name": "Training Dummy", "rarity": "common", "kind": "object", "collection": "ninja_clan", "desc": "A wooden practice post that wobbles after every hit.",
		"swatch": [Color("b77a45"), Color("d8c48a"), Color("2a2350")]},
	"topper_holo_cat": {"name": "Holo Cat", "rarity": "epic", "kind": "object", "collection": "cyber_neon", "desc": "A see-through hologram cat hovering over its projector.",
		"swatch": [Color("6ff6ff"), Color("ff2bd6"), Color("1b2447")]},
	"topper_mini_mecha": {"name": "Mini Mecha", "rarity": "epic", "kind": "object", "collection": "giant_robots", "desc": "A pocket-sized battle robot that scans the board, left and right.",
		"swatch": [Color("ff8a2a"), Color("4a505c"), Color("2fd25a")]},
	"topper_kaiju_plush": {"name": "Kaiju Plush", "rarity": "rare", "kind": "object", "collection": "kaiju_attack", "desc": "A soft purple monster with tiny horns. It rocks when it's happy.",
		"swatch": [Color("8a5cff"), Color("ffd1ea"), Color("fff4dc")]},
	"topper_ringed_planet": {"name": "Ringed Planet", "rarity": "rare", "kind": "object", "collection": "space_opera", "desc": "A desk model of a far-off world, turning on its stand.",
		"swatch": [Color("ffb04a"), Color("c8d8ff"), Color("e8541c")]},
	"topper_boombox": {"name": "Boombox", "rarity": "rare", "kind": "object", "collection": "synthwave", "desc": "Twin speakers thumping to a beat only the board can hear.",
		"swatch": [Color("2a1048"), Color("ff4fa8"), Color("3ad6ff")]},
	"topper_arcade_cabinet": {"name": "Arcade Cabinet", "rarity": "epic", "kind": "object", "collection": "arcade_8bit", "desc": "A tiny upright cabinet with a glowing screen and a stick.",
		"swatch": [Color("2f3fbf"), Color("4dffb0"), Color("ffd23f")]},
	"topper_cowboy_hat": {"name": "Cowboy Hat", "rarity": "common", "kind": "object", "collection": "wild_west", "desc": "A wide-brim hat with a star on the band, hung on a post.",
		"swatch": [Color("a8643a"), Color("4a2410"), Color("ffcf3f")]},
	"topper_mini_airship": {"name": "Mini Airship", "rarity": "epic", "kind": "object", "collection": "steampunk", "desc": "A brass-banded airship rocking gently at its mooring.",
		"swatch": [Color("c8a070"), Color("d8a03a"), Color("6b3e22")]},
	"topper_rune_stone": {"name": "Rune Stone", "rarity": "rare", "kind": "object", "collection": "norse_vikings", "desc": "An old standing stone with runes that glow and fade.",
		"swatch": [Color("8a909a"), Color("7fd6ff"), Color("6a7488")]},
	"topper_cat_statue": {"name": "Cat Statue", "rarity": "epic", "kind": "object", "collection": "ancient_egypt", "desc": "A sleek black cat with a gold collar, sitting very still.",
		"swatch": [Color("2a2d40"), Color("ffcf3f"), Color("1f6bd6")]},
	"topper_amphora": {"name": "Amphora", "rarity": "rare", "kind": "object", "collection": "greek_gods", "desc": "A painted clay jar with two handles and a laurel ring.",
		"swatch": [Color("d8743a"), Color("1d1736"), Color("6aa84a")]},
	"topper_kapre_tree": {"name": "Kapre Tree", "rarity": "epic", "kind": "object", "collection": "philippine_myths", "desc": "A big old tree. Something lives inside, and its eyes are open.",
		"swatch": [Color("2f6a3a"), Color("6b5a3a"), Color("ffd23f")]},
	"topper_tikbalang": {"name": "Tikbalang", "rarity": "legendary", "kind": "object", "collection": "philippine_myths", "desc": "The tall horse-headed trickster of the forest, nodding at you.",
		"swatch": [Color("6b4a2a"), Color("1d1736"), Color("ffd23f")]},
	"topper_comic_burst": {"name": "Comic Burst", "rarity": "rare", "kind": "object", "collection": "comic_hero", "desc": "A spiky POW! panel that pulses like a sound effect.",
		"swatch": [Color("ff5a3a"), Color("fff36b"), Color("3d8bff")]},
	"topper_zombie_hand": {"name": "Grave Hand", "rarity": "rare", "kind": "object", "collection": "zombie_outbreak", "desc": "A green hand pokes out of the dirt and waves hello.",
		"swatch": [Color("7aa83a"), Color("5a4a2e"), Color("6a4a3a")]},
	"topper_magic_wand": {"name": "Magic Wand", "rarity": "rare", "kind": "object", "collection": "magical_sparkle", "desc": "A star-tipped wand spinning slowly over a glowing pad.",
		"swatch": [Color("ff8ec0"), Color("ffffff"), Color("b84dff")]},
	"topper_light_stick": {"name": "Light Stick", "rarity": "rare", "kind": "object", "collection": "concert_stage", "desc": "A glowing fan light stick waving to the beat.",
		"swatch": [Color("b84dff"), Color("1d1736"), Color("ffffff")]},
	"topper_spray_can": {"name": "Spray Can", "rarity": "common", "kind": "object", "collection": "street_graffiti", "desc": "A pink paint can with a fresh drip at its feet.",
		"swatch": [Color("ff3bd6"), Color("4dffb0"), Color("c9d2de")]},
	"topper_skateboard": {"name": "Skateboard", "rarity": "rare", "kind": "object", "collection": "street_graffiti", "desc": "A board on a stand, popping an endless ollie.",
		"swatch": [Color("ff6a1a"), Color("3ad6ff"), Color("f4f4f4")]},
	"topper_castle_tower": {"name": "Castle Tower", "rarity": "epic", "kind": "object", "collection": "fantasy_kingdom", "desc": "A round stone tower with a blue spire and a red pennant.",
		"swatch": [Color("c4c9d6"), Color("2f4fae"), Color("c8342d")]},
	# World Cultures (WorldCultures; WorldProps builds these).
	"topper_pagoda": {"name": "Pagoda", "rarity": "epic", "kind": "object", "collection": "world_japan", "desc": "Five red storeys under sweeping tiled roofs, topped with a golden spire of rings.",
		"swatch": [Color("e0442e"), Color("4a4e5e"), Color("e8b43a")]},
	"topper_torii": {"name": "Torii Gate", "rarity": "rare", "kind": "object", "collection": "world_japan", "desc": "A little vermilion gate with a straw rope and paper streamers fluttering underneath.",
		"swatch": [Color("e0442e"), Color("2b2326"), Color("ffffff")]},
	"topper_koinobori": {"name": "Carp Streamers", "rarity": "rare", "kind": "object", "collection": "world_japan", "desc": "Three carp kites swim in the wind from a tall pole, its wheel spinning on top.",
		"swatch": [Color("2b2326"), Color("e8402a"), Color("2f6bd8")]},
	"topper_toucan": {"name": "Toucan", "rarity": "rare", "kind": "object", "collection": "world_brazil", "desc": "A toucan on its perch with a huge orange beak, nodding along to every move.",
		"swatch": [Color("1d1a22"), Color("ff9a1f"), Color("ffe24a")]},
	"topper_samba_drum": {"name": "Samba Drum", "rarity": "rare", "kind": "object", "collection": "world_brazil", "desc": "A big chrome drum on its stand, thumping out the samba beat.",
		"swatch": [Color("dfe4ee"), Color("ff3d8a"), Color("12a05a")]},
	"topper_carnival_mask": {"name": "Carnival Mask", "rarity": "epic", "kind": "object", "collection": "world_brazil", "desc": "A sequinned purple mask crowned with bright plumes, swaying on a golden stick.",
		"swatch": [Color("7a2ad6"), Color("ffcf1f"), Color("ff3d8a")]},
	"topper_matryoshka": {"name": "Matryoshka", "rarity": "epic", "kind": "object", "collection": "world_russia", "desc": "A painted nesting doll. Every so often her top half lifts to show the little one inside.",
		"swatch": [Color("d8342c"), Color("2fa86a"), Color("2f6bd8")]},
	"topper_samovar": {"name": "Samovar", "rarity": "rare", "kind": "object", "collection": "world_russia", "desc": "A gleaming brass tea urn, steaming away with a painted teapot on top.",
		"swatch": [Color("d8a03a"), Color("d8342c"), Color("ffffff")]},
	"topper_onion_tower": {"name": "Dome Tower", "rarity": "rare", "kind": "object", "collection": "world_russia", "desc": "A little white tower under a starry blue onion dome and a golden spire.",
		"swatch": [Color("f6f0e6"), Color("2f6bd8"), Color("f0b830")]},
	"topper_wau_kite": {"name": "Wau Kite", "rarity": "epic", "kind": "object", "collection": "world_malaysia", "desc": "A moon kite in layered navy, gold and red, swaying on its pole as if it wants to fly.",
		"swatch": [Color("1d3a8a"), Color("ffcf3f"), Color("e8243e")]},
	"topper_takraw_ball": {"name": "Takraw Ball", "rarity": "common", "kind": "object", "collection": "world_malaysia", "desc": "A woven rattan ball spinning on its little stand, ready for a high kick.",
		"swatch": [Color("c89a48"), Color("e8c878"), Color("e8243e")]},
	"topper_hibiscus": {"name": "Hibiscus Pot", "rarity": "rare", "kind": "object", "collection": "world_malaysia", "desc": "A potted hibiscus with one big red bloom nodding in the breeze.",
		"swatch": [Color("e8243e"), Color("2f8a3a"), Color("d8784a")]},
	"topper_gunungan": {"name": "Gunungan", "rarity": "epic", "kind": "object", "collection": "world_indonesia", "desc": "The leaf-shaped puppet that opens a shadow play, gold and red with a tree of life inside, twirling on its handle.",
		"swatch": [Color("e8b43a"), Color("b8282e"), Color("1f3a6a")]},
	"topper_komodo": {"name": "Komodo Dragon", "rarity": "epic", "kind": "object", "collection": "world_indonesia", "desc": "A big friendly monitor lizard on a sandy rock, turning its head and flicking its tongue.",
		"swatch": [Color("8a7a5a"), Color("5a4e3a"), Color("ff6a6a")]},
	"topper_gamelan_gong": {"name": "Gamelan Gong", "rarity": "rare", "kind": "object", "collection": "world_indonesia", "desc": "A bronze gong hanging in a carved red-and-gold frame, still humming from its last strike.",
		"swatch": [Color("c8902a"), Color("b8282e"), Color("e8b43a")]},
	"topper_elephant": {"name": "Elephant", "rarity": "epic", "kind": "object", "collection": "world_india", "desc": "A little elephant dressed in red and gold with a painted face, swinging its trunk.",
		"swatch": [Color("8a90a8"), Color("c8202e"), Color("f0b830")]},
	"topper_diya_stand": {"name": "Diya Stand", "rarity": "rare", "kind": "object", "collection": "world_india", "desc": "A brass lamp stand holding five clay lamps, every flame flickering.",
		"swatch": [Color("e0a83a"), Color("c8643a"), Color("ffcf3f")]},
	"topper_auto_rickshaw": {"name": "Auto Rickshaw", "rarity": "rare", "kind": "object", "collection": "world_india", "desc": "A green-and-yellow three-wheeler with its motor running, ready for the next fare.",
		"swatch": [Color("2fa86a"), Color("ffd23f"), Color("1d1a22")]},
	"topper_pinata": {"name": "Star Piñata", "rarity": "epic", "kind": "object", "collection": "world_mexico", "desc": "A seven-point star piñata in every colour, swinging from its post, waiting for a whack.",
		"swatch": [Color("ff3d8a"), Color("ff8a1f"), Color("2f8ae8")]},
	"topper_talavera_vase": {"name": "Talavera Vase", "rarity": "rare", "kind": "object", "collection": "world_mexico", "desc": "A glazed vase painted cobalt and yellow, full of nodding marigolds.",
		"swatch": [Color("fff8ec"), Color("2a5ad8"), Color("ff8a1f")]},
	"topper_papel_banner": {"name": "Paper Banner", "rarity": "rare", "kind": "object", "collection": "world_mexico", "desc": "A little string of cut-paper flags between two posts, fluttering in the breeze.",
		"swatch": [Color("ff3d8a"), Color("ffd23f"), Color("2f8ae8")]},
	"topper_jeongja": {"name": "Pond Pavilion", "rarity": "epic", "kind": "object", "collection": "world_korea", "desc": "A little pavilion on stone stilts with red pillars, painted eaves and a curved tiled roof.",
		"swatch": [Color("c8302a"), Color("2a8a6a"), Color("4a4e5a")]},
	"topper_silk_lantern": {"name": "Silk Lantern", "rarity": "rare", "kind": "object", "collection": "world_korea", "desc": "A glowing lantern with a blue top and red skirt, swaying from its post.",
		"swatch": [Color("4a7aff"), Color("ff4a3a"), Color("f0c030")]},
	"topper_janggu": {"name": "Janggu Drum", "rarity": "rare", "kind": "object", "collection": "world_korea", "desc": "An hourglass drum on its stand, laced in gold and thrumming to the beat.",
		"swatch": [Color("c8302a"), Color("fbf7ee"), Color("2a5ab8")]},
	"topper_krathong": {"name": "Krathong", "rarity": "rare", "kind": "object", "collection": "world_thailand", "desc": "A floating flower lantern of banana leaves and lotus petals, its candle flickering.",
		"swatch": [Color("3f8a3a"), Color("ff8ab8"), Color("ffcf3f")]},
	"topper_longtail_boat": {"name": "Long-tail Boat", "rarity": "epic", "kind": "object", "collection": "world_thailand", "desc": "A slim wooden boat with garlands on its tall prow and a long propeller shaft, rocking on the water.",
		"swatch": [Color("8a5030"), Color("ff3d8a"), Color("2a6ad8")]},
	"topper_lotus_bowl": {"name": "Lotus Bowl", "rarity": "common", "kind": "object", "collection": "world_thailand", "desc": "A pink lotus standing tall from a white-and-gold water bowl.",
		"swatch": [Color("ff8ab8"), Color("f6f2ea"), Color("f0b830")]},
	"topper_hoi_an_lantern": {"name": "Lantern Post", "rarity": "rare", "kind": "object", "collection": "world_vietnam", "desc": "A ribbed red silk lantern with gold caps and a tassel, swaying from its post.",
		"swatch": [Color("ff4a3a"), Color("e8b43a"), Color("6a4428")]},
	"topper_conical_hat": {"name": "Conical Hat", "rarity": "common", "kind": "object", "collection": "world_vietnam", "desc": "A woven leaf hat with a pink ribbon, turning on its stand.",
		"swatch": [Color("f0dca0"), Color("c8a868"), Color("e83a6a")]},
	"topper_junk": {"name": "Junk Boat", "rarity": "epic", "kind": "object", "collection": "world_vietnam", "desc": "A little wooden junk under three ribbed red sails, rocking at anchor.",
		"swatch": [Color("5a3420"), Color("c8402a"), Color("3a6a8a")]},
	"topper_moon_gate": {"name": "Moon Gate", "rarity": "rare", "kind": "object", "collection": "world_china", "desc": "A little white garden wall with a round moon gate, a tiled cap and a sprig of plum blossom.",
		"swatch": [Color("f6f2ea"), Color("3a3e48"), Color("e83a5a")]},
	"topper_porcelain_vase": {"name": "Porcelain Vase", "rarity": "rare", "kind": "object", "collection": "world_china", "desc": "A tall blue-and-white vase painted with bands and lotus petals, on a carved wooden stand.",
		"swatch": [Color("f8f8ff"), Color("1f4aa8"), Color("8a4a2a")]},
	"topper_octagon_pagoda": {"name": "Octagon Pagoda", "rarity": "epic", "kind": "object", "collection": "world_china", "desc": "Six white storeys with red doors under flared grey eaves, crowned with a golden spire.",
		"swatch": [Color("f6f2ea"), Color("3a3e48"), Color("e8b43a")]},
	"topper_gondola": {"name": "Gondola", "rarity": "epic", "kind": "object", "collection": "world_italy", "desc": "A black gondola with a silver prow comb and a red velvet seat, rocking between two striped mooring poles.",
		"swatch": [Color("1d1a22"), Color("2a4ab0"), Color("e8b43a")]},
	"topper_pizza_oven": {"name": "Pizza Oven", "rarity": "rare", "kind": "object", "collection": "world_italy", "desc": "A wood-fired dome oven glowing inside, logs stacked below and a fresh pizza on the peel.",
		"swatch": [Color("f0e6d4"), Color("c8643a"), Color("ff9a3a")]},
	"topper_tuscan_tower": {"name": "Tuscan Tower", "rarity": "rare", "kind": "object", "collection": "world_italy", "desc": "A tall stone tower on a green hill with a little ochre house and two dark cypress trees.",
		"swatch": [Color("d8c49a"), Color("f0c070"), Color("2f5a32")]},
	"topper_cafe_table": {"name": "Café Table", "rarity": "rare", "kind": "object", "collection": "world_france", "desc": "A marble-topped bistro table and two rattan chairs under a red-and-white parasol, a coffee and a croissant waiting.",
		"swatch": [Color("c8302a"), Color("f6f2ea"), Color("d8b070")]},
	"topper_boulevard_lamp": {"name": "Boulevard Lamp", "rarity": "rare", "kind": "object", "collection": "world_france", "desc": "A green cast-iron street lamp with a glowing lantern and a little hanging basket of geraniums.",
		"swatch": [Color("2a4a3a"), Color("ffe8a8"), Color("e8344a")]},
	"topper_carousel": {"name": "Carousel", "rarity": "epic", "kind": "object", "collection": "world_france", "desc": "An old-fashioned merry-go-round: four painted horses on gold poles turn under a striped canopy.",
		"swatch": [Color("c8302a"), Color("fbf4e4"), Color("e8c060")]},
	"topper_orange_tree": {"name": "Orange Tree", "rarity": "rare", "kind": "object", "collection": "world_spain", "desc": "A little orange tree heavy with fruit and blossom, in a whitewashed planter set with blue and yellow tiles.",
		"swatch": [Color("2f7a3a"), Color("f08a1a"), Color("1f4ab0")]},
	"topper_patio_fountain": {"name": "Patio Fountain", "rarity": "rare", "kind": "object", "collection": "world_spain", "desc": "A star-shaped tiled fountain with two blue bowls, its little jet bubbling and splashing.",
		"swatch": [Color("1f4ab0"), Color("fbf8f0"), Color("5ab8d0")]},
	"topper_spanish_guitar": {"name": "Spanish Guitar", "rarity": "epic", "kind": "object", "collection": "world_spain", "desc": "A honey-coloured guitar with an inlaid rosette on a wooden stand, a red carnation tucked in its strings.",
		"swatch": [Color("d8a058"), Color("4a2410"), Color("e8102e")]},
	"topper_thatch_cottage": {"name": "Thatch Cottage", "rarity": "epic", "kind": "object", "collection": "world_uk", "desc": "A little white cottage under a deep golden thatch, roses round the red door, a picket fence and a smoking chimney.",
		"swatch": [Color("f6f0e2"), Color("c8a060"), Color("c8302a")]},
	"topper_cake_stand": {"name": "Cake Stand", "rarity": "rare", "kind": "object", "collection": "world_uk", "desc": "Three tiers of gold-rimmed china: little sandwiches, scones with jam and cream, and pink cakes with strawberries on top.",
		"swatch": [Color("fbf8f2"), Color("e8c060"), Color("ff9ac0")]},
	"topper_cricket_set": {"name": "Cricket Set", "rarity": "rare", "kind": "object", "collection": "world_uk", "desc": "Three stumps and their bails on a patch of pitch, a willow bat leaning on them and a red ball in the grass.",
		"swatch": [Color("f0d8a0"), Color("b81c2a"), Color("7ab84a")]},
	"topper_cuckoo_clock": {"name": "Cuckoo Clock", "rarity": "epic", "kind": "object", "collection": "world_germany", "desc": "A carved wooden cuckoo clock on a plank wall: leaves and a bird on the roof, pine-cone weights and a swinging pendulum, and a cuckoo peeking from its door.",
		"swatch": [Color("6a3a20"), Color("3a6a2a"), Color("f6eedc")]},
	"topper_timber_house": {"name": "Timber House", "rarity": "rare", "kind": "object", "collection": "world_germany", "desc": "A little half-timbered house, each storey jutting over the last, red geraniums at every window under a steep red roof.",
		"swatch": [Color("f6f0e2"), Color("4a2a18"), Color("b84a32")]},
	"topper_pretzel_sign": {"name": "Pretzel Sign", "rarity": "rare", "kind": "object", "collection": "world_germany", "desc": "A wrought-iron bakery bracket with a big golden pretzel swinging from it.",
		"swatch": [Color("2a2630"), Color("c8843a"), Color("e8b43a")]},
	"topper_polder_mill": {"name": "Polder Mill", "rarity": "epic", "kind": "object", "collection": "world_netherlands", "desc": "A thatched windmill on a brick base with a gallery round it, its four lattice sails turning, tulips at its foot.",
		"swatch": [Color("6a6a62"), Color("e8e2d4"), Color("c8302a")]},
	"topper_canal_house": {"name": "Canal House", "rarity": "rare", "kind": "object", "collection": "world_netherlands", "desc": "A tall, narrow brick canal house with a white bell gable, a hoisting beam at the top and a bicycle by the door.",
		"swatch": [Color("a84a32"), Color("fbfaf6"), Color("1f4a3a")]},
	"topper_wooden_clogs": {"name": "Wooden Clogs", "rarity": "rare", "kind": "object", "collection": "world_netherlands", "desc": "A pair of yellow painted clogs on a little bench, planted with red, yellow, pink and white tulips.",
		"swatch": [Color("f2c03a"), Color("e8243a"), Color("4a9a3a")]},
	"topper_white_cottage": {"name": "White Cottage", "rarity": "epic", "kind": "object", "collection": "world_ireland", "desc": "A long, low whitewashed cottage under a roped thatch, a red half-door, a turf stack, a little stone wall and smoke from the chimney.",
		"swatch": [Color("f8f6ee"), Color("c8a060"), Color("c8302a")]},
	"topper_woolly_sheep": {"name": "Woolly Sheep", "rarity": "rare", "kind": "object", "collection": "world_ireland", "desc": "A fluffy black-faced sheep with a blue mark on its fleece, grazing on a mossy rock.",
		"swatch": [Color("f6f2e6"), Color("2a2428"), Color("3a6ad8")]},
	"topper_lighthouse": {"name": "Lighthouse", "rarity": "rare", "kind": "object", "collection": "world_ireland", "desc": "A white lighthouse with red bands on a rock in the sea, its lamp glowing behind a little iron gallery.",
		"swatch": [Color("fbfaf6"), Color("c8302a"), Color("3a7ab8")]},
	"topper_mosaic_lamp": {"name": "Mosaic Lamp", "rarity": "epic", "kind": "object", "collection": "world_turkey", "desc": "A globe of coloured glass pieces glowing between brass caps, swinging gently from a brass stand.",
		"swatch": [Color("ff4a3a"), Color("4a8aff"), Color("e0b040")]},
	"topper_fairy_chimney": {"name": "Fairy Chimney", "rarity": "rare", "kind": "object", "collection": "world_turkey", "desc": "Two cones of soft rock under dark cap stones, with cave windows and a door, and a little hot-air balloon floating beside them.",
		"swatch": [Color("e6caa4"), Color("8a6a5a"), Color("e8342c")]},
	"topper_spice_cones": {"name": "Spice Cones", "rarity": "rare", "kind": "object", "collection": "world_turkey", "desc": "Tall cones of paprika, turmeric, saffron, mint and sumac in brass bowls on a little stall under a striped awning.",
		"swatch": [Color("d8341e"), Color("f0c020"), Color("e0b040")]},
	"topper_alpaca": {"name": "Alpaca", "rarity": "epic", "kind": "object", "collection": "world_peru", "desc": "A fluffy cream alpaca in a striped woven blanket, with coloured tassels on its ears, nodding hello.",
		"swatch": [Color("f4ecdc"), Color("c8306a"), Color("f2b42a")]},
	"topper_reed_boat": {"name": "Reed Boat", "rarity": "rare", "kind": "object", "collection": "world_peru", "desc": "A boat of bound reeds with high curled ends and a reed-mat sail, bobbing on a blue lake by the rushes.",
		"swatch": [Color("d8b860"), Color("3a8ac8"), Color("c8306a")]},
	"topper_panpipes": {"name": "Panpipes", "rarity": "rare", "kind": "object", "collection": "world_peru", "desc": "Two rows of cane pipes tied with a woven band, standing in a wooden block with pompom tassels swinging below.",
		"swatch": [Color("e8cc80"), Color("c8306a"), Color("1a8a8a")]},
	"topper_tin_house": {"name": "Tin House", "rarity": "epic", "kind": "object", "collection": "world_argentina", "desc": "A little port house of corrugated tin in patches of red, yellow, blue and green, with a balcony, an outside stair and a painted sign swinging by the door.",
		"swatch": [Color("d8302a"), Color("f2c230"), Color("2a74c0")]},
	"topper_bandoneon": {"name": "Bandoneón", "rarity": "rare", "kind": "object", "collection": "world_argentina", "desc": "A bandoneón with pearl buttons and a red-edged bellows, rocking to a tango on a bentwood café chair.",
		"swatch": [Color("1d1a22"), Color("c8102e"), Color("e8c060")]},
	"topper_jacaranda": {"name": "Jacaranda Tree", "rarity": "rare", "kind": "object", "collection": "world_argentina", "desc": "A dark, twisting tree under a wide crown of violet blossom, with fallen petals around its roots.",
		"swatch": [Color("a07ae0"), Color("8a62d0"), Color("4a3a34")]},
	"topper_red_barn": {"name": "Red Barn", "rarity": "epic", "kind": "object", "collection": "world_usa", "desc": "A red barn with white cross-braced doors, a gambrel roof and a cupola whose weathervane swings in the breeze, with a silo and a hay bale beside it.",
		"swatch": [Color("c8302a"), Color("fbf8f0"), Color("8aa4b8")]},
	"topper_ferris_wheel": {"name": "Ferris Wheel", "rarity": "rare", "kind": "object", "collection": "world_usa", "desc": "A little fairground wheel ringed with glowing bulbs, its bubble cars in every colour slowly turning.",
		"swatch": [Color("d02a3a"), Color("f6c02a"), Color("1aa8a0")]},
	"topper_jukebox": {"name": "Jukebox", "rarity": "rare", "kind": "object", "collection": "world_usa", "desc": "An arched jukebox in wood and chrome with glowing bubble tubes, a record behind the glass and a row of buttons, on a checkered floor.",
		"swatch": [Color("8a3a2a"), Color("ff5a8a"), Color("7affe0")]},
	"topper_moose": {"name": "Moose", "rarity": "epic", "kind": "object", "collection": "world_canada", "desc": "A big moose with broad flat antlers and a shaggy beard, turning its head to look about, among fallen maple leaves.",
		"swatch": [Color("4a3426"), Color("d8c8a8"), Color("d8342a")]},
	"topper_canoe": {"name": "Canoe", "rarity": "rare", "kind": "object", "collection": "world_canada", "desc": "A red canoe with two paddles rocking on a blue lake by a little rock island with a spruce.",
		"swatch": [Color("d0302a"), Color("3a7aa8"), Color("2a5a3a")]},
	"topper_log_cabin": {"name": "Log Cabin", "rarity": "rare", "kind": "object", "collection": "world_canada", "desc": "A cabin of round logs with a red door, a warm lit window and a stone chimney puffing smoke, and firewood stacked by the wall.",
		"swatch": [Color("a8703a"), Color("4a4a50"), Color("b8301e")]},
	"topper_steel_pan": {"name": "Steel Pan", "rarity": "epic", "kind": "object", "collection": "world_caribbean", "desc": "A painted steel pan on its stand, its silver top hammered into notes, with two sticks tapping out a calypso.",
		"swatch": [Color("f0604a"), Color("d8dce4"), Color("f8c830")]},
	"topper_pastel_cottage": {"name": "Pastel Cottage", "rarity": "rare", "kind": "object", "collection": "world_caribbean", "desc": "A pink gingerbread cottage with a white fretwork porch, teal shutters and a tin roof, a palm swaying beside it.",
		"swatch": [Color("f8b0c0"), Color("fbfaf6"), Color("18a8b0")]},
	"topper_palm_hammock": {"name": "Palm Hammock", "rarity": "rare", "kind": "object", "collection": "world_caribbean", "desc": "A striped hammock swinging between two palms on a little island of sand in turquoise water.",
		"swatch": [Color("3a9a4a"), Color("f0604a"), Color("4ad0d0")]},
	"topper_kangaroo": {"name": "Kangaroo", "rarity": "epic", "kind": "object", "collection": "world_australia", "desc": "A kangaroo sitting up on its big feet and tail with a joey peeking out of the pouch, turning its head to listen.",
		"swatch": [Color("b87a52"), Color("f0dcc0"), Color("c8643a")]},
	"topper_koala": {"name": "Koala", "rarity": "rare", "kind": "object", "collection": "world_australia", "desc": "A fluffy grey koala hugging a pale gum tree, looking about under swaying gum leaves.",
		"swatch": [Color("9a9aa2"), Color("e8e0d0"), Color("7a9a7a")]},
	"topper_queenslander": {"name": "Queenslander", "rarity": "rare", "kind": "object", "collection": "world_australia", "desc": "A timber house up on stumps with a white-railed verandah and a corrugated iron roof, and a water tank on its stand.",
		"swatch": [Color("f4ead8"), Color("a8b0b4"), Color("c8643a")]},
	"topper_kiwi_bird": {"name": "Kiwi Bird", "rarity": "epic", "kind": "object", "collection": "world_nz", "desc": "A round brown kiwi on stout legs, poking about with its long thin beak among fern fronds and a fallen crimson blossom.",
		"swatch": [Color("8a6a4a"), Color("e8d0a0"), Color("4a9a3a")]},
	"topper_tree_fern": {"name": "Tree Fern", "rarity": "rare", "kind": "object", "collection": "world_nz", "desc": "A tree fern with a shaggy trunk and a crown of long arching fronds swaying gently, over little ferns at its foot.",
		"swatch": [Color("4a3424"), Color("4a9a3a"), Color("5aaa44")]},
	"topper_geyser": {"name": "Geyser", "rarity": "rare", "kind": "object", "collection": "world_nz", "desc": "A stepped mound of white and orange sinter with a jet of water surging up from it, and a hot pool at its foot.",
		"swatch": [Color("eef8fc"), Color("f2ece0"), Color("e8a048")]},
	"topper_outrigger": {"name": "Outrigger", "rarity": "epic", "kind": "object", "collection": "world_polynesia", "desc": "A red outrigger canoe with its float on two booms and a crab-claw sail of woven leaves, rocking on the lagoon.",
		"swatch": [Color("c8402a"), Color("e8cc90"), Color("38d0c8")]},
	"topper_overwater_hut": {"name": "Overwater Hut", "rarity": "rare", "kind": "object", "collection": "world_polynesia", "desc": "A thatched hut up on stilts over turquoise water, with a railed deck, a ladder down to the lagoon and a flower by the door.",
		"swatch": [Color("d8a850"), Color("b08a5a"), Color("38d0c8")]},
	"topper_ukulele": {"name": "Ukulele", "rarity": "rare", "kind": "object", "collection": "world_polynesia", "desc": "A little ukulele leaning on its stand, with a garland of plumeria swinging from the top.",
		"swatch": [Color("c8843a"), Color("fbf6ee"), Color("ff9ab0")]},
	"topper_brass_lantern": {"name": "Brass Lantern", "rarity": "epic", "kind": "object", "collection": "world_morocco", "desc": "A six-sided brass lantern glowing through red, green, gold and blue panes, little stars of light shining through its pierced dome.",
		"swatch": [Color("e0b040"), Color("e8343a"), Color("2aa86a")]},
	"topper_argan_goats": {"name": "Argan Goats", "rarity": "epic", "kind": "object", "collection": "world_morocco", "desc": "A gnarled argan tree with three goats perched up in its branches, white, black and brown, looking about from among the leaves.",
		"swatch": [Color("3a6a34"), Color("f6f2ea"), Color("2a2628")]},
	"topper_souk_stall": {"name": "Souk Stall", "rarity": "rare", "kind": "object", "collection": "world_morocco", "desc": "A little market stall under a striped awning: glazed tagines on the counter, a rug at the back, leather slippers and a swinging brass lantern.",
		"swatch": [Color("c83a2a"), Color("1f8a6a"), Color("f6c83a")]},
	"topper_giraffe": {"name": "Giraffe", "rarity": "epic", "kind": "object", "collection": "world_kenya", "desc": "A tall giraffe in big brown patches on a tuft of golden grass, swaying its long neck as it looks about.",
		"swatch": [Color("e8b860"), Color("9a5428"), Color("d8b450")]},
	"topper_safari_tent": {"name": "Safari Tent", "rarity": "rare", "kind": "object", "collection": "world_kenya", "desc": "A canvas tent on a wooden deck under its fly sheet, door flaps rolled up, two camp chairs, a glowing lantern and an acacia behind.",
		"swatch": [Color("d8c8a0"), Color("8a8a5a"), Color("9a6a3e")]},
	"topper_weaver_tree": {"name": "Weaver Tree", "rarity": "rare", "kind": "object", "collection": "world_kenya", "desc": "A flat-topped acacia hung with woven grass nests that swing in the breeze, bright yellow weaver birds bobbing on its crown.",
		"swatch": [Color("5a8a3a"), Color("f6d020"), Color("c8a868")]},
	"topper_talking_drum": {"name": "Talking Drum", "rarity": "epic", "kind": "object", "collection": "world_nigeria", "desc": "An hourglass talking drum laced from head to head with cords, tilted on a carved cradle, its hooked beater tapping away.",
		"swatch": [Color("a8683a"), Color("f0dcb0"), Color("c8302a")]},
	"topper_danfo_bus": {"name": "Danfo Bus", "rarity": "rare", "kind": "object", "collection": "world_nigeria", "desc": "A yellow minibus with two black stripes along its sides and a roof rack piled with bundles and a basket of yams, idling on the road.",
		"swatch": [Color("f6c81e"), Color("1e1c20"), Color("c83a2a")]},
	"topper_yam_mortar": {"name": "Yam Mortar", "rarity": "rare", "kind": "object", "collection": "world_nigeria", "desc": "A tall wooden mortar of soft pounded yam with two long pestles pounding in turn, yams and a calabash bowl beside it.",
		"swatch": [Color("9a5a2a"), Color("f6f2e8"), Color("c89060")]},
	"topper_penguin_rock": {"name": "Penguin Rock", "rarity": "epic", "kind": "object", "collection": "world_south_africa", "desc": "Little African penguins on a granite boulder by the sea, black and white with pink eye patches, a fluffy brown chick beside them and one waddling about.",
		"swatch": [Color("1e1c22"), Color("fbfaf6"), Color("a8a4a0")]},
	"topper_gable_farmhouse": {"name": "Gable Farmhouse", "rarity": "rare", "kind": "object", "collection": "world_south_africa", "desc": "A whitewashed thatched farmhouse with a curving gable over the door, green shutters, an oak beside it and an aloe in flower.",
		"swatch": [Color("fbfaf4"), Color("b08a50"), Color("2a6a4a")]},
	"topper_king_protea": {"name": "King Protea", "rarity": "rare", "kind": "object", "collection": "world_south_africa", "desc": "A huge king protea in a terracotta pot, its crown of pointed pink bracts round a pale silky cone, nodding on a leafy stem.",
		"swatch": [Color("e8507a"), Color("f8e8e0"), Color("6a8a5a")]},
	"topper_painted_canoe": {"name": "Painted Canoe", "rarity": "epic", "kind": "object", "collection": "world_ghana", "desc": "A dugout fishing canoe painted in bands of gold, red and white with diamonds along its sides, rocking in the surf by a palm, a paddle and a net hung out to dry.",
		"swatch": [Color("8a5a34"), Color("f6c020"), Color("d8342a")]},
	"topper_cocoa_tree": {"name": "Cocoa Tree", "rarity": "rare", "kind": "object", "collection": "world_ghana", "desc": "A little cocoa tree with glossy leaves and big ridged pods in gold, orange and maroon growing straight from its trunk, beans drying on a mat at its foot.",
		"swatch": [Color("2f7a3a"), Color("f2b420"), Color("8a2a3a")]},
	"topper_gourd_xylophone": {"name": "Gourd Xylophone", "rarity": "rare", "kind": "object", "collection": "world_ghana", "desc": "A wooden xylophone with a gourd hanging under every key, its two mallets bouncing up and down the keys.",
		"swatch": [Color("c8843a"), Color("d8a848"), Color("8a5a2a")]},
	"topper_gelada": {"name": "Gelada", "rarity": "epic", "kind": "object", "collection": "world_ethiopia", "desc": "A gelada sitting on a mossy rock with a stalk of grass, its long golden mane over its shoulders and the bright red patch on its chest, looking about.",
		"swatch": [Color("a87a48"), Color("c8985a"), Color("e83a3a")]},
	"topper_mesob_basket": {"name": "Mesob Basket", "rarity": "rare", "kind": "object", "collection": "world_ethiopia", "desc": "A tall woven basket with a pointed lid, coiled in straw and banded with zigzags in magenta, saffron, purple and green.",
		"swatch": [Color("e0c080"), Color("a82a6a"), Color("f0b030")]},
	"topper_highland_hut": {"name": "Highland Hut", "rarity": "rare", "kind": "object", "collection": "world_ethiopia", "desc": "A round earth house with a painted band under a tall cone of thatch, a stick fence round its yard, a eucalyptus beside it and a clay coffee pot by the door.",
		"swatch": [Color("c8885a"), Color("c8a060"), Color("a82a6a")]},
	"topper_ringtail_lemur": {"name": "Ringtail Lemur", "rarity": "epic", "kind": "object", "collection": "world_madagascar", "desc": "A ring-tailed lemur sitting on a stump with its amber eyes and white mask, its long black-and-white tail curling up high behind it.",
		"swatch": [Color("9a948e"), Color("1e1c20"), Color("fbfaf6")]},
	"topper_baobab_tree": {"name": "Baobab Tree", "rarity": "rare", "kind": "object", "collection": "world_madagascar", "desc": "A fat-trunked baobab with a crown of stubby branches and leaf tufts on red earth, a little humped zebu grazing at its foot.",
		"swatch": [Color("9a7a68"), Color("5a8a3a"), Color("c8603a")]},
	"topper_chameleon": {"name": "Chameleon", "rarity": "rare", "kind": "object", "collection": "world_madagascar", "desc": "A crested chameleon in bands of green, turquoise and orange gripping a curving branch, its tail coiled and one turret eye rolling about.",
		"swatch": [Color("3aa860"), Color("2ab8b0"), Color("f08a2a")]},
	"topper_falcon_perch": {"name": "Falcon Perch", "rarity": "epic", "kind": "object", "collection": "world_arabia", "desc": "A falcon standing on its padded perch, brown speckled wings folded and a cream streaked chest, turning its head to keep watch.",
		"swatch": [Color("8a6a4a"), Color("f2e6d0"), Color("2a7a6a")]},
	"topper_dhow": {"name": "Dhow", "rarity": "rare", "kind": "object", "collection": "world_arabia", "desc": "A wooden dhow with a high stern and a great lateen sail on its long sloping yard, rocking on green-blue water with sacks on deck.",
		"swatch": [Color("8a5a34"), Color("f2ead6"), Color("2a9aa0")]},
	"topper_desert_camel": {"name": "Desert Camel", "rarity": "rare", "kind": "object", "collection": "world_arabia", "desc": "A dromedary standing on a golden dune in a red saddle cloth with a fringe of tassels and a bright bridle, swaying its head.",
		"swatch": [Color("d0a068"), Color("b0302a"), Color("f0c040")]},
}

const MAX_SLOTS := 9
## The rims a topper can stand along, in white's frame (+Z toward white's camera): [from, to] at
## t = 0 and t = 1. The left and right rims run from near the middle line to the back corner; the
## back edge runs behind the back row, left to right.
const RIMS := {
	"L": [Vector3(-5.62, 0, 0.6), Vector3(-5.62, 0, 4.6)],
	"B": [Vector3(-4.6, 0, 5.62), Vector3(4.6, 0, 5.62)],
	"R": [Vector3(5.62, 0, 0.6), Vector3(5.62, 0, 4.6)],
}
## Path order for nudging along all three rims: up the left rim, along the back, down the right.
const RIM_PATH := ["L", "B", "R"]
const MIN_GAP := 1.0  ## Least distance between two toppers' centres (their pedestals don't touch).
## The nine fixed spots of older loadouts, and where new toppers go first.
const SPOTS := {
	"L1": Vector3(-5.62, 0, 4.5), "L2": Vector3(-5.62, 0, 3.0), "L3": Vector3(-5.62, 0, 1.5),
	"R1": Vector3(5.62, 0, 4.5), "R2": Vector3(5.62, 0, 3.0), "R3": Vector3(5.62, 0, 1.5),
	"B1": Vector3(-3.36, 0, 5.62), "B2": Vector3(0.0, 0, 5.62), "B3": Vector3(3.36, 0, 5.62),
}
## Slots without a spot (older loadouts) take the free spots in this order; the first three are
## where the old three toppers stood.
const SPOT_ORDER := ["L2", "R2", "R3", "L3", "B2", "L1", "R1", "B1", "B3"]
const SPOT_NAMES := {"L": "Left", "R": "Right", "B": "Back"}
const COUNTRY_PREFIX := "topper_country_"
## Regions the country flags are grouped by (CountryFlags' regions; Antarctica counts as Other).
const REGIONS := ["Asia", "Europe", "Africa", "Americas", "Oceania", "Other"]
const BANNER_ARM_X := 0.36  ## Hall Banner: where the banner hangs along the arm, and the arm's height.
const BANNER_ARM_Y := 1.5
const FEATHER_TOP := 1.47  ## Feather Flag: the height of the cloth's top corner beside the pole.
const OUTLINE := 0.022
const INK := Color("1d1736")

static var _baked: Dictionary = {}     # "slug/index" -> ShapeKit.bake result
static var _all: Dictionary = {}       # STYLES plus the country flags (styles())
static var _materials: Dictionary = {}


## Every topper: STYLES, then a flag for each country (the shop's catalogue reads this).
static func styles() -> Dictionary:
	if _all.is_empty():
		_all = STYLES.duplicate()
		for code: String in CountryFlags.codes():
			if code == STYLES["topper_flag_philippines"]["country"]:
				continue
			var name := CountryFlags.name_of(code)
			var region := region_of_country(code)
			_all[country_slug(code)] = {"name": "%s Flag" % name, "rarity": "common", "collection": "country_flags",
				"kind": "flag", "cloth": "country", "country": code, "region": region,
				"tags": "%s %s %s" % [CountryFlags.aliases_of(code), region, code],
				"desc": "The flag of %s, flying on a white pole with a golden ball on top." % name,
				"swatch": CountryFlags.colors_of(code)}
			if not CountryFlags.is_sold(code):
				_all[country_slug(code)]["retired"] = true
	return _all


## The country flag item for a country code ("gb-sct" -> "topper_country_gb_sct").
static func country_slug(code: String) -> String:
	return COUNTRY_PREFIX + code.replace("-", "_")


## A flag that always flies one country (the country flag items and the Philippine Flag).
static func is_country_item(slug: String) -> bool:
	return country_of(slug) != ""


## The shop and My Board region a country is grouped under.
static func region_of_country(code: String) -> String:
	var region := CountryFlags.region_of(code)
	return region if region in REGIONS else "Other"


static func exists(slug: String) -> bool:
	return styles().has(slug)


static func kind_of(slug: String) -> String:
	return str(styles().get(slug, {}).get("kind", "object"))


## The cloth a flag item flies: "flag", "banner", "feather" or "country" (see FlagFactory.FORMS).
static func form_of(slug: String) -> String:
	return str(styles().get(slug, {}).get("cloth", "flag"))


## The country a flag item always flies ("" when the player picks, or for other cloths).
static func country_of(slug: String) -> String:
	return str(styles().get(slug, {}).get("country", ""))


## A flag slot's design made valid for its topper: a shape of the topper's cloth, and its fixed
## country if it has one.
static func flag_design(slug: String, design: Variant) -> Dictionary:
	var d := FlagFactory.normalize(design, form_of(slug))
	if country_of(slug) != "":
		d["country"] = country_of(slug)
	return d


## Flag items, without the country flags unless `countries`.
static func flag_slugs(countries := false) -> Array:
	return styles().keys().filter(func(s: String) -> bool: return kind_of(s) == "flag" and (countries or not s.begins_with(COUNTRY_PREFIX)))


static func object_slugs() -> Array:
	return STYLES.keys().filter(func(s: String) -> bool: return kind_of(s) == "object")


## A valid `toppers` loadout value: {slots: [{kind, slug, zone, t, flag?}]} with at most nine known
## items, each at its own place on the rims, MIN_GAP apart (an older loadout's `spot` becomes that
## spot's place; unplaced ones take the free spots in SPOT_ORDER), flag designs normalised.
static func sanitize(config: Variant) -> Dictionary:
	var slots: Array = []
	var raw_slots: Variant = config.get("slots") if config is Dictionary else null
	if raw_slots is Array:
		for raw: Variant in raw_slots:
			if slots.size() >= MAX_SLOTS:
				break
			if not raw is Dictionary or not exists(str(raw.get("slug", ""))):
				continue
			var slug := str(raw["slug"])
			var slot := {"kind": kind_of(slug), "slug": slug}
			var zone := str(raw.get("zone", ""))
			var t: Variant = raw.get("t")
			if RIMS.has(zone) and (t is float or t is int):
				slot["zone"] = zone
				slot["t"] = clampf(float(t), 0.0, 1.0)
			elif SPOTS.has(str(raw.get("spot", ""))):  # An older loadout: its spot's place.
				var at: Array = spot_place(str(raw["spot"]))
				slot["zone"] = at[0]
				slot["t"] = at[1]
			if slot["kind"] == "flag":
				slot["flag"] = flag_design(slug, raw.get("flag", {}))
			slots.append(slot)
	# Placed ones keep their place unless it crowds an earlier one; unplaced ones take the free spots.
	var placed: Array = []
	for slot: Dictionary in slots:
		if slot.has("zone"):
			var at := settle(placed, slot["zone"], slot["t"])
			slot["zone"] = at[0]
			slot["t"] = at[1]
			placed.append(slot)
	for slot: Dictionary in slots:
		if not slot.has("zone"):
			var at := free_place(placed)
			slot["zone"] = at[0]
			slot["t"] = at[1]
			placed.append(slot)
	return {"slots": slots}


## A rim place as a point beside white's half.
static func rim_point(zone: String, t: float) -> Vector3:
	var rim: Array = RIMS.get(zone, RIMS["L"])
	return (rim[0] as Vector3).lerp(rim[1], clampf(t, 0.0, 1.0))


static func slot_point(slot: Dictionary) -> Vector3:
	return rim_point(str(slot.get("zone", "L")), float(slot.get("t", 0.5)))


## An older loadout's fixed spot as [zone, t].
static func spot_place(spot: String) -> Array:
	return nearest_rim(SPOTS.get(spot, SPOTS["L2"]))


## The rim place nearest a point (e.g. under the pointer while dragging): [zone, t].
static func nearest_rim(point: Vector3) -> Array:
	var best := ["L", 0.5]
	var best_d := INF
	for zone: String in RIMS:
		var a: Vector3 = RIMS[zone][0]
		var b: Vector3 = RIMS[zone][1]
		var ab := b - a
		var t := clampf((point - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := Vector2(point.x, point.z).distance_to(Vector2(a.x + ab.x * t, a.z + ab.z * t))
		if d < best_d:
			best_d = d
			best = [zone, t]
	return best


## Whether a place keeps MIN_GAP from every slot in `others`.
static func is_free(others: Array, zone: String, t: float) -> bool:
	var p := rim_point(zone, t)
	for other: Dictionary in others:
		if Vector2(p.x, p.z).distance_to(Vector2(slot_point(other).x, slot_point(other).z)) < MIN_GAP - 0.001:
			return false
	return true


## The free place nearest [zone, t] given `others` (sliding along that rim, then the other rims).
static func settle(others: Array, zone: String, t: float) -> Array:
	if is_free(others, zone, t):
		return [zone, t]
	var length := (rim_point(zone, 1.0) - rim_point(zone, 0.0)).length()
	var step := 0.05 / length
	for i in range(1, int(1.0 / step) + 2):
		for dir: float in [1.0, -1.0]:
			var tt := t + dir * step * i
			if tt >= 0.0 and tt <= 1.0 and is_free(others, zone, tt):
				return [zone, tt]
	return free_place(others, [zone, t])


## Where a new topper goes: the first free spot in SPOT_ORDER, else any free place along the rims.
static func free_place(others: Array, fallback := ["L", 0.5]) -> Array:
	for spot: String in SPOT_ORDER:
		var at := spot_place(spot)
		if is_free(others, at[0], at[1]):
			return at
	for zone: String in RIM_PATH:
		for i in 21:
			if is_free(others, zone, i / 20.0):
				return [zone, i / 20.0]
	return fallback


## A place as a distance along the whole path (left rim up, back edge across, right rim down), and
## back: for nudging with arrow keys and buttons. A rim's end and the next rim's start share one
## distance, so a nudge hops round the corner.
static func path_length() -> float:
	var total := 0.0
	for zone: String in RIM_PATH:
		total += (rim_point(zone, 1.0) - rim_point(zone, 0.0)).length()
	return total


static func to_path(zone: String, t: float) -> float:
	var s := 0.0
	for z: String in RIM_PATH:
		var length := (rim_point(z, 1.0) - rim_point(z, 0.0)).length()
		if z == zone:
			return s + (t if zone != "R" else 1.0 - t) * length
		s += length
	return s


static func from_path(s: float) -> Array:
	s = clampf(s, 0.0, path_length())
	for z: String in RIM_PATH:
		var length := (rim_point(z, 1.0) - rim_point(z, 0.0)).length()
		if s <= length + 0.0001 or z == RIM_PATH[-1]:
			var t := clampf(s / length, 0.0, 1.0)
			return [z, t if z != "R" else 1.0 - t]
		s -= length
	return ["R", 0.0]


## "Left rim", "Back edge"...
static func zone_name(zone: String) -> String:
	return {"L": "Left rim", "R": "Right rim", "B": "Back edge"}.get(zone, zone)


## Behind the back row (Toppers3D shrinks these when they'd hide your pieces).
static func is_back_zone(zone: String) -> bool:
	return zone == "B"


## One to four random toppers (practice opponents, Randomize): a few spots, never all nine.
static func random_config() -> Dictionary:
	var slots: Array = []
	for i in randi_range(1, 4):
		if randf() < 0.35:
			var flag: String = flag_slugs(randf() < 0.4).pick_random()
			slots.append({"kind": "flag", "slug": flag, "flag": flag_design(flag, FlagFactory.random_design(form_of(flag)))})
		else:
			slots.append({"kind": "object", "slug": object_slugs().pick_random()})
	return {"slots": slots}


## A ready-to-place toy (for flags: the pole only; Toppers3D adds the cloth). The node's local
## +Z faces its owner; it stands on y = 0. Moving parts carry meta "anim".
static func create(slug: String) -> Node3D:
	return build(slug, _spec(slug))


## A model from a spec ({parts, anims?, anim?}), its meshes baked once per `key` and its materials
## shared (DecorLibrary builds its items with this too).
static func build(key: String, spec: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = key.get_file()
	var slug := key
	_add_baked(root, "%s/0" % slug, spec["parts"])
	var anims: Array = spec.get("anims", [])
	for i in anims.size():
		var a: Dictionary = anims[i]
		var node := Node3D.new()
		node.position = a.get("at", Vector3.ZERO)
		if a.has("parts"):
			_add_baked(node, "%s/%d" % [slug, i + 1], a["parts"])
		if a.has("mesh"):
			var raw := MeshInstance3D.new()
			raw.mesh = a["mesh"]
			raw.material_override = a["material"]
			raw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(raw)
		node.set_meta("anim", a["anim"])
		if a.get("holder", false):
			node.set_meta("cloth_holder", true)  # Toppers3D hangs the cloth on this (moving) part.
		root.add_child(node)
	if spec.has("anim"):
		root.set_meta("anim", spec["anim"])
	return root


## Where a flag's cloth hangs from, in the topper's local space: the top of the pole for flags (the
## cloth's top corner at the hoist), the top corner beside the pole for feather flags, and the
## middle of the top edge for banners (on the swinging holder, so relative to it).
static func flag_mount(slug: String) -> Vector3:
	match form_of(slug):
		"banner":
			return Vector3(0.0, -0.035, 0.0)
		"feather":
			return Vector3(0.035, FEATHER_TOP + 0.04, 0.0)  # Just under the pole's bend.
	return Vector3(0.02, 1.22, 0.0)


static func _add_baked(node: Node3D, key: String, parts: Array) -> void:
	if parts.is_empty():
		return
	if not _baked.has(key):
		_baked[key] = ShapeKit.bake(parts)
	var baked: Dictionary = _baked[key]
	var mesh := MeshInstance3D.new()
	mesh.mesh = baked["mesh"]
	var roles: Array = baked["roles"]
	for i in roles.size():
		mesh.set_surface_override_material(i, _material(roles[i]))
	node.add_child(mesh)
	if baked["hull"] != null:
		var hull := MeshInstance3D.new()
		hull.mesh = baked["hull"]
		hull.material_override = CosmeticLibrary.outline_material(INK)
		hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(hull)


## Part helpers: colour, maker, position, optional basis, outline width.
static func _p(color: Variant, maker: Callable, pos: Vector3, basis := Basis.IDENTITY, hull := OUTLINE) -> Dictionary:
	var role: Dictionary = color if color is Dictionary else {"color": Color(str(color)), "shine": 0.25, "glow": 0.0, "alpha": 1.0}
	return ShapeKit.part(role, maker, Transform3D(basis, pos), hull)


static func _c(hex: String, shine := 0.25, glow := 0.0, alpha := 1.0) -> Dictionary:
	return {"color": Color(hex), "shine": shine, "glow": glow, "alpha": alpha}


static func _material(role: Variant) -> Material:
	var key := str(role)
	if _materials.has(key):
		return _materials[key]
	var r: Dictionary = role
	var m := CosmeticLibrary.toon(r["color"], r["shine"])
	if r["glow"] > 0.0:
		m.emission_enabled = true
		m.emission = r["color"]
		m.emission_energy_multiplier = r["glow"]
	if r["alpha"] < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = r["alpha"]
		m.rim_enabled = true
		m.rim = 0.6
	_materials[key] = m
	return m


static func _tilt(axis: Vector3, angle: float) -> Basis:
	return Basis(axis.normalized(), angle)


## A terracotta-style pot: [parts], top of the soil at y = height.
static func _pot(color: String, radius := 0.2, height := 0.26, soil := "5a3a24") -> Array:
	var r := radius
	var profile := PackedVector2Array([Vector2(r * 0.75, 0), Vector2(r * 0.95, height * 0.78),
		Vector2(r * 0.95, height * 0.78), Vector2(r * 1.12, height * 0.78), Vector2(r * 1.12, height), Vector2(r * 0.98, height)])
	return [
		_p(color, ShapeKit.lathe(profile, 24), Vector3.ZERO),
		_p(soil, ShapeKit.cylinder(r * 0.95, r * 0.95, 0.02, 20), Vector3(0, height - 0.012, 0), Basis.IDENTITY, 0.0),
	]


# --- Toys ----------------------------------------------------------------------------------------

static func _spec(slug: String) -> Dictionary:
	if slug.begins_with(COUNTRY_PREFIX):
		return _country_pole(slug)
	match slug:
		"topper_flag_wood", "topper_flag_steel", "topper_flag_gold":
			return _flag_pole(slug)
		"topper_flag_philippines", "topper_flag_world":
			return _country_pole(slug)
		"topper_banner_hall":
			return _banner_stand()
		"topper_feather_flag":
			return _feather_pole()
		"topper_cactus":
			return _cactus()
		"topper_succulent":
			return _succulent()
		"topper_bonsai":
			return _bonsai()
		"topper_sunflower":
			return _sunflower()
		"topper_rubber_duck":
			return _duck()
		"topper_toy_robot":
			return _robot()
		"topper_teddy":
			return _teddy()
		"topper_toy_tank":
			return _tank()
		"topper_rocket":
			return _rocket()
		"topper_dino":
			return _dino()
		"topper_trophy":
			return _trophy()
		"topper_lucky_cat":
			return _lucky_cat()
		"topper_snow_globe":
			return _snow_globe()
		"topper_lava_lamp":
			return _lava_lamp()
		"topper_coffee_mug":
			return _mug()
		"topper_mini_fan":
			return _fan()
		"topper_piggy_bank":
			return _piggy()
		"topper_crystal_ball":
			return _crystal_ball()
		"topper_tombstone":
			return _tombstone()
		"topper_jack_o_lantern":
			return _jack_o_lantern()
		"topper_cauldron":
			return _cauldron()
		"topper_parol":
			return _parol()
		"topper_christmas_tree":
			return _christmas_tree()
		"topper_twelve_fruits":
			return _twelve_fruits()
		"topper_rose_bouquet":
			return _rose_bouquet()
		"topper_red_lantern":
			return _red_lantern()
		"topper_turkey":
			return _turkey()
		"topper_cornucopia":
			return _cornucopia()
		"topper_sandcastle":
			return _sandcastle()
		"topper_bunny":
			return _bunny()
		"topper_sun_standard":
			return _sun_standard()
		"topper_lechon":
			return _lechon()
		"topper_jeepney":
			return _jeepney()
		"topper_koi_bowl":
			return _koi_bowl()
		"topper_paper_lantern":
			return _paper_lantern()
		"topper_parrot":
			return _parrot()
		"topper_treasure_chest":
			return _treasure_chest()
		"topper_stone_lantern":
			return _stone_lantern()
		"topper_training_dummy":
			return _training_dummy()
		"topper_holo_cat":
			return _holo_cat()
		"topper_mini_mecha":
			return _mini_mecha()
		"topper_kaiju_plush":
			return _kaiju_plush()
		"topper_ringed_planet":
			return _ringed_planet()
		"topper_boombox":
			return _boombox()
		"topper_arcade_cabinet":
			return _arcade_cabinet()
		"topper_cowboy_hat":
			return _cowboy_hat()
		"topper_mini_airship":
			return _mini_airship()
		"topper_rune_stone":
			return _rune_stone()
		"topper_cat_statue":
			return _cat_statue()
		"topper_amphora":
			return _amphora()
		"topper_kapre_tree":
			return _kapre_tree()
		"topper_tikbalang":
			return _tikbalang()
		"topper_comic_burst":
			return _speech_bubble()
		"topper_zombie_hand":
			return _zombie_hand()
		"topper_magic_wand":
			return _magic_wand()
		"topper_light_stick":
			return _light_stick()
		"topper_spray_can":
			return _spray_can()
		"topper_skateboard":
			return _skateboard_stand()
		"topper_castle_tower":
			return _castle_tower()
	if WorldProps.has_topper(slug):  # The World Cultures toys.
		return WorldProps.topper(slug)
	return _cactus()


static func _flag_pole(slug: String) -> Dictionary:
	var pole := {"topper_flag_wood": _c("b77a45", 0.2), "topper_flag_steel": _c("c7d0db", 0.9), "topper_flag_gold": _c("ffcf3f", 0.9)}[slug] as Dictionary
	var base := {"topper_flag_wood": "6b3e22", "topper_flag_steel": "4f5a74", "topper_flag_gold": "8a2245"}[slug] as String
	var parts := [
		_p(base, ShapeKit.cylinder(0.13, 0.16, 0.08, 20), Vector3(0, 0.04, 0)),
		_p(pole, ShapeKit.cylinder(0.025, 0.03, 1.25, 12), Vector3(0, 0.66, 0)),
	]
	match slug:
		"topper_flag_wood":
			parts.append(_p(_c("ffd23f", 0.5), ShapeKit.sphere(0.05, -1.0, 14), Vector3(0, 1.31, 0)))
		"topper_flag_steel":
			parts.append(_p(pole, ShapeKit.cone(0.05, 0.14, 12), Vector3(0, 1.35, 0)))
		"topper_flag_gold":
			var star := ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.5, 0.22), 0.25, 0.05)
			parts.append(_p(pole, star, Vector3(0, 1.38, 0), Basis().scaled(Vector3.ONE * 0.16)))
	return {"parts": parts}


## A white flagpole for national flags: a gold ball on World Flags, a golden sun on the Philippine one.
static func _country_pole(slug: String) -> Dictionary:
	var gold := _c("ffcf3f", 0.9)
	var parts := [
		_p("1b3f8f" if slug == "topper_flag_world" else "0038a8", ShapeKit.cylinder(0.13, 0.16, 0.08, 20), Vector3(0, 0.04, 0)),
		_p(gold, ShapeKit.cylinder(0.05, 0.06, 0.05, 16), Vector3(0, 0.1, 0)),
		_p(_c("f4f6fb", 0.6), ShapeKit.cylinder(0.024, 0.03, 1.25, 12), Vector3(0, 0.66, 0)),
	]
	if slug == "topper_flag_philippines":
		var sun := ShapeKit.prism(InsigniaFactory.star_polygon(8, 0.5, 0.3), 0.22, 0.04)
		parts.append(_p(gold, sun, Vector3(0, 1.38, 0), Basis().scaled(Vector3.ONE * 0.17)))
	else:
		parts.append(_p(gold, ShapeKit.sphere(0.055, -1.0, 14), Vector3(0, 1.32, 0)))
	return {"parts": parts}


## Hall Banner: a gold post with an arm reaching outward; the banner hangs under the arm from a rod
## that swings gently (the "holder" part, which carries the cloth).
static func _banner_stand() -> Dictionary:
	var gold := _c("ffcf3f", 0.9)
	var x := BANNER_ARM_X
	var parts := [
		_p("8a2245", ShapeKit.cylinder(0.14, 0.17, 0.08, 20), Vector3(0, 0.04, 0)),
		_p(gold, ShapeKit.cylinder(0.026, 0.032, 1.56, 12), Vector3(0, 0.8, 0)),
		_p(gold, ShapeKit.sphere(0.05, -1.0, 14), Vector3(0, 1.61, 0)),
		_p(gold, ShapeKit.cylinder(0.02, 0.02, x * 2.0 + 0.04, 10), Vector3(x, BANNER_ARM_Y, 0), Basis(Vector3.BACK, -PI / 2.0)),
		_p(gold, ShapeKit.sphere(0.038, -1.0, 12), Vector3(x * 2.0 + 0.03, BANNER_ARM_Y, 0)),
		_p(gold, ShapeKit.cylinder(0.012, 0.012, 0.3, 8), Vector3(0.1, BANNER_ARM_Y - 0.1, 0), Basis(Vector3.BACK, -PI / 4.0)),
	]
	var half := (FlagFactory.FORMS["banner"]["cloth"] as Vector2).x * 0.5
	var rod := [
		_p(gold, ShapeKit.cylinder(0.016, 0.016, half * 2.0 + 0.08, 10), Vector3(0, -0.03, 0), Basis(Vector3.BACK, -PI / 2.0)),
		_p(gold, ShapeKit.sphere(0.024, -1.0, 10), Vector3(-half - 0.05, -0.03, 0)),
		_p(gold, ShapeKit.sphere(0.024, -1.0, 10), Vector3(half + 0.05, -0.03, 0)),
		_p(gold, ShapeKit.cylinder(0.008, 0.008, 0.05, 6), Vector3(-half * 0.6, -0.005, 0)),
		_p(gold, ShapeKit.cylinder(0.008, 0.008, 0.05, 6), Vector3(half * 0.6, -0.005, 0)),
	]
	return {"parts": parts, "anims": [{"at": Vector3(x, BANNER_ARM_Y - 0.02, 0), "parts": rod, "holder": true,
		"anim": {"kind": "nod", "amount": 0.05, "speed": 1.3}}]}


## Feather Flag: a grey pole that bends over the top of the cloth, on a weighted cross base.
static func _feather_pole() -> Dictionary:
	var pole := _c("5a6378", 0.5)
	var cloth: Vector2 = FlagFactory.FORMS["feather"]["cloth"]
	var parts := [
		_p("2a2d40", ShapeKit.box(Vector3(0.36, 0.05, 0.08), 0.02, 0.01), Vector3(0, 0.03, 0)),
		_p("2a2d40", ShapeKit.box(Vector3(0.08, 0.05, 0.36), 0.02, 0.01), Vector3(0, 0.03, 0)),
		_p("2a2d40", ShapeKit.cylinder(0.04, 0.05, 0.08, 12), Vector3(0, 0.08, 0)),
		_p(pole, ShapeKit.cylinder(0.018, 0.022, FEATHER_TOP, 10), Vector3(0, FEATHER_TOP * 0.5 + 0.05, 0)),
		_p(pole, ShapeKit.sphere(0.022, -1.0, 10), Vector3(0, FEATHER_TOP + 0.05, 0)),
	]
	# The bend follows the cloth's curved top edge (FlagFactory's "feather" shape: C34 0 64 14 64 46
	# in a 64 × 180 box).
	var ctrl := [Vector2(0, 0), Vector2(34, 0), Vector2(64, 14), Vector2(64, 46)]
	var at := func(t: float) -> Vector3:
		var u := 1.0 - t
		var b: Vector2 = ctrl[0] * u * u * u + ctrl[1] * 3.0 * u * u * t + ctrl[2] * 3.0 * u * t * t + ctrl[3] * t * t * t
		return Vector3(0.035 + b.x / 64.0 * cloth.x, FEATHER_TOP + 0.05 - b.y / 180.0 * cloth.y, 0)
	var prev: Vector3 = Vector3(0, FEATHER_TOP + 0.05, 0)
	for i in range(1, 9):
		var next: Vector3 = at.call(i / 8.0)
		var dir := next - prev
		var up := dir.normalized()
		var side := up.cross(Vector3.BACK).normalized()
		parts.append(_p(pole, ShapeKit.cylinder(0.016, 0.016, dir.length() + 0.012, 8), (prev + next) * 0.5,
			Basis(side, up, side.cross(up)), 0.018))
		prev = next
	return {"parts": parts}


static func _cactus() -> Dictionary:
	var green := _c("5fbf5a", 0.3)
	var plant := [
		_p(green, ShapeKit.capsule(0.095, 0.46, 16), Vector3(0, 0.2, 0)),
		_p(green, ShapeKit.capsule(0.055, 0.2, 12), Vector3(0.15, 0.24, 0)),
		_p(green, ShapeKit.capsule(0.05, 0.13, 12), Vector3(0.09, 0.15, 0), _tilt(Vector3.BACK, PI / 2.0)),
		_p(green, ShapeKit.capsule(0.05, 0.17, 12), Vector3(-0.14, 0.16, 0)),
		_p(green, ShapeKit.capsule(0.045, 0.12, 12), Vector3(-0.085, 0.09, 0), _tilt(Vector3.BACK, PI / 2.0)),
		_p("ff8fbf", ShapeKit.sphere(0.06, 0.05, 12), Vector3(0, 0.45, 0)),
		_p("ffd23f", ShapeKit.sphere(0.025, -1.0, 8), Vector3(0, 0.475, 0), Basis.IDENTITY, 0.0),
	]
	for p: Vector3 in [Vector3(0.04, 0.3, 0.09), Vector3(-0.05, 0.12, 0.09), Vector3(0.06, 0.05, 0.08), Vector3(-0.03, 0.36, 0.09)]:
		plant.append(_p("f6ffe8", ShapeKit.sphere(0.012, -1.0, 6), p, Basis.IDENTITY, 0.0))
	return {"parts": _pot("e07a4a"), "anims": [{"at": Vector3(0, 0.25, 0), "parts": plant, "anim": {"kind": "sway", "amount": 0.06, "speed": 1.6}}]}


static func _succulent() -> Dictionary:
	var leaves: Array = []
	for ring in 3:
		var count := 7 - ring
		var tilt := 1.1 - ring * 0.35
		for i in count:
			var a := TAU * (i + ring * 0.5) / count
			var dir := Vector3(cos(a), 0, sin(a))
			var basis := Basis(dir.cross(Vector3.UP).normalized(), -tilt) * Basis(Vector3.UP, -a)
			var color := _c("8fd8a8" if ring < 2 else "b4ecc4", 0.35)
			leaves.append(_p(color, ShapeKit.sphere(0.06, 0.2, 12), dir * (0.08 - ring * 0.025) + Vector3(0, 0.05 + ring * 0.035, 0), basis, 0.015))
	leaves.append(_p("ff9ec7", ShapeKit.sphere(0.035, -1.0, 10), Vector3(0, 0.16, 0), Basis.IDENTITY, 0.012))
	return {"parts": _pot("bfe9ff", 0.19, 0.22), "anims": [{"at": Vector3(0, 0.22, 0), "parts": leaves, "anim": {"kind": "pulse", "amount": 0.03, "speed": 1.4}}]}


static func _bonsai() -> Dictionary:
	var tray := [
		_p("2f5d9e", ShapeKit.box(Vector3(0.62, 0.36, 0.1), 0.08, 0.025), Vector3(0, 0.05, 0), ShapeKit.FLAT),
		_p("5a3a24", ShapeKit.box(Vector3(0.54, 0.28, 0.02), 0.06, 0.005), Vector3(0, 0.1, 0), ShapeKit.FLAT, 0.0),
	]
	var bark := _c("7a4a2a", 0.15)
	var leaf := _c("4fae58", 0.3)
	var tree := [
		_p(bark, ShapeKit.capsule(0.045, 0.3, 10), Vector3(0.03, 0.12, 0), _tilt(Vector3.BACK, -0.35)),
		_p(bark, ShapeKit.capsule(0.035, 0.28, 10), Vector3(-0.04, 0.32, 0), _tilt(Vector3.BACK, 0.6)),
		_p(bark, ShapeKit.capsule(0.03, 0.2, 10), Vector3(0.1, 0.3, 0), _tilt(Vector3.BACK, -0.9)),
		_p(leaf, ShapeKit.sphere(0.16, 0.13, 16), Vector3(-0.12, 0.44, 0)),
		_p(leaf, ShapeKit.sphere(0.13, 0.11, 16), Vector3(0.18, 0.37, 0.02)),
		_p(_c("6cc96e", 0.3), ShapeKit.sphere(0.12, 0.1, 16), Vector3(0.02, 0.52, -0.03)),
	]
	return {"parts": tray, "anims": [{"at": Vector3(0, 0.1, 0), "parts": tree, "anim": {"kind": "sway", "amount": 0.035, "speed": 1.1}}]}


static func _sunflower() -> Dictionary:
	var stem := _c("4fae58", 0.25)
	var plant := [
		_p(stem, ShapeKit.cylinder(0.022, 0.026, 0.5, 8), Vector3(0, 0.25, 0)),
		_p(stem, ShapeKit.sphere(0.07, 0.025, 10), Vector3(0.07, 0.2, 0), _tilt(Vector3.BACK, 0.5)),
		_p(stem, ShapeKit.sphere(0.06, 0.022, 10), Vector3(-0.06, 0.32, 0), _tilt(Vector3.BACK, -0.5)),
	]
	var head := [_p("6b3e22", ShapeKit.cylinder(0.085, 0.085, 0.04, 20), Vector3.ZERO, _tilt(Vector3.RIGHT, PI / 2.0))]
	for i in 12:
		var a := TAU * i / 12.0
		var dir := Vector3(cos(a), sin(a), 0)
		head.append(_p(_c("ffd23f", 0.35), ShapeKit.sphere(0.04, 0.13, 10), dir * 0.13, Basis(Vector3.BACK, a - PI / 2.0), 0.012))
	return {"parts": _pot("e07a4a", 0.17, 0.22), "anims": [
		{"at": Vector3(0, 0.22, 0), "parts": plant, "anim": {"kind": "sway", "amount": 0.05, "speed": 1.3}},
		{"at": Vector3(0, 0.74, 0.02), "parts": head, "anim": {"kind": "turn", "amount": 0.35, "speed": 0.6}},
	]}


static func _duck() -> Dictionary:
	var yellow := _c("ffd23f", 0.45)
	var duck := [
		_p(yellow, ShapeKit.sphere(0.21, 0.3, 20), Vector3(0, 0.15, -0.02)),
		_p(yellow, ShapeKit.sphere(0.06, 0.12, 10), Vector3(0, 0.25, -0.2), _tilt(Vector3.RIGHT, -0.8)),
		_p(yellow, ShapeKit.sphere(0.13, -1.0, 18), Vector3(0, 0.38, 0.08)),
		_p(_c("ff8a1f", 0.4), ShapeKit.sphere(0.07, 0.04, 12), Vector3(0, 0.36, 0.21)),
		_p("1d1736", ShapeKit.sphere(0.02, -1.0, 8), Vector3(0.06, 0.42, 0.18), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.02, -1.0, 8), Vector3(-0.06, 0.42, 0.18), Basis.IDENTITY, 0.0),
		_p(_c("ffc21f", 0.4), ShapeKit.sphere(0.09, 0.05, 12), Vector3(0.18, 0.17, 0.0), _tilt(Vector3.BACK, 0.4)),
		_p(_c("ffc21f", 0.4), ShapeKit.sphere(0.09, 0.05, 12), Vector3(-0.18, 0.17, 0.0), _tilt(Vector3.BACK, -0.4)),
	]
	return {"parts": [], "anims": [{"parts": duck, "anim": {"kind": "rock", "amount": 0.08, "speed": 1.8}}]}


static func _robot() -> Dictionary:
	var shell := _c("7fd6ff", 0.6)
	var metal := _c("c7d0db", 0.8)
	var body := [
		_p(metal, ShapeKit.box(Vector3(0.09, 0.14, 0.1), 0.02, 0.01), Vector3(0.07, 0.07, 0)),
		_p(metal, ShapeKit.box(Vector3(0.09, 0.14, 0.1), 0.02, 0.01), Vector3(-0.07, 0.07, 0)),
		_p(shell, ShapeKit.box(Vector3(0.3, 0.26, 0.2), 0.05, 0.02), Vector3(0, 0.27, 0)),
		_p(_c("ffd23f", 0.4, 0.6), ShapeKit.cylinder(0.04, 0.04, 0.02, 12), Vector3(0, 0.29, 0.105), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
		_p(metal, ShapeKit.capsule(0.035, 0.2, 10), Vector3(0.19, 0.25, 0), _tilt(Vector3.BACK, 0.25)),
		_p(metal, ShapeKit.capsule(0.035, 0.2, 10), Vector3(-0.19, 0.25, 0), _tilt(Vector3.BACK, -0.25)),
	]
	var head := [
		_p(metal, ShapeKit.box(Vector3(0.26, 0.18, 0.2), 0.05, 0.02), Vector3(0, 0.09, 0)),
		_p(_c("22f2ff", 0.5, 1.6), ShapeKit.sphere(0.03, -1.0, 10), Vector3(0.06, 0.1, 0.1), Basis.IDENTITY, 0.01),
		_p(_c("22f2ff", 0.5, 1.6), ShapeKit.sphere(0.03, -1.0, 10), Vector3(-0.06, 0.1, 0.1), Basis.IDENTITY, 0.01),
		_p(metal, ShapeKit.cylinder(0.01, 0.01, 0.12, 6), Vector3(0, 0.24, 0), Basis.IDENTITY, 0.008),
		_p(_c("ff5a5f", 0.5, 1.2), ShapeKit.sphere(0.035, -1.0, 10), Vector3(0, 0.31, 0), Basis.IDENTITY, 0.012),
	]
	return {"parts": body, "anims": [{"at": Vector3(0, 0.4, 0), "parts": head, "anim": {"kind": "turn", "amount": 0.5, "speed": 0.9}}]}


static func _teddy() -> Dictionary:
	var fur := _c("b77a45", 0.15)
	var light := _c("f3d7a6", 0.15)
	var bear := [
		_p(fur, ShapeKit.sphere(0.17, 0.26, 18), Vector3(0, 0.15, 0)),
		_p(light, ShapeKit.sphere(0.1, 0.14, 14), Vector3(0, 0.15, 0.1)),
		_p(fur, ShapeKit.sphere(0.065, -1.0, 12), Vector3(0.11, 0.04, 0.09)),
		_p(fur, ShapeKit.sphere(0.065, -1.0, 12), Vector3(-0.11, 0.04, 0.09)),
		_p(fur, ShapeKit.capsule(0.05, 0.16, 10), Vector3(0.16, 0.18, 0.03), _tilt(Vector3.BACK, 0.7)),
		_p(fur, ShapeKit.capsule(0.05, 0.16, 10), Vector3(-0.16, 0.18, 0.03), _tilt(Vector3.BACK, -0.7)),
		_p(fur, ShapeKit.sphere(0.14, -1.0, 18), Vector3(0, 0.38, 0)),
		_p(fur, ShapeKit.sphere(0.05, -1.0, 10), Vector3(0.1, 0.5, -0.01)),
		_p(fur, ShapeKit.sphere(0.05, -1.0, 10), Vector3(-0.1, 0.5, -0.01)),
		_p(light, ShapeKit.sphere(0.06, 0.05, 12), Vector3(0, 0.35, 0.12)),
		_p("1d1736", ShapeKit.sphere(0.022, -1.0, 8), Vector3(0, 0.37, 0.175), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.017, -1.0, 8), Vector3(0.05, 0.42, 0.12), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.017, -1.0, 8), Vector3(-0.05, 0.42, 0.12), Basis.IDENTITY, 0.0),
		_p("e8344e", ShapeKit.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0.04), Vector2(0.07, -0.04)]), 0.03, 0.008), Vector3(0.0, 0.26, 0.12)),
		_p("e8344e", ShapeKit.prism(PackedVector2Array([Vector2(0, 0), Vector2(-0.07, -0.04), Vector2(-0.07, 0.04)]), 0.03, 0.008), Vector3(0.0, 0.26, 0.12)),
	]
	return {"parts": [], "anims": [{"parts": bear, "anim": {"kind": "rock", "amount": 0.05, "speed": 1.1}}]}


static func _tank() -> Dictionary:
	var olive := _c("6f8f4e", 0.25)
	var dark := _c("3c4a2e", 0.2)
	var hull := [
		_p(dark, ShapeKit.capsule(0.06, 0.46, 12), Vector3(0.14, 0.06, 0), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p(dark, ShapeKit.capsule(0.06, 0.46, 12), Vector3(-0.14, 0.06, 0), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p(olive, ShapeKit.box(Vector3(0.3, 0.4, 0.1), 0.05, 0.025), Vector3(0, 0.12, 0), ShapeKit.FLAT),
		_p("ffd23f", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.5, 0.22), 0.1, 0.02), Vector3(0, 0.176, 0.12), ShapeKit.FLAT.scaled(Vector3.ONE * 0.09), 0.0),
	]
	var turret := [
		_p(olive, ShapeKit.sphere(0.12, 0.12, 16), Vector3.ZERO),
		_p(olive, ShapeKit.cylinder(0.022, 0.026, 0.26, 10), Vector3(0, 0.01, 0.16), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p(dark, ShapeKit.cylinder(0.035, 0.035, 0.02, 10), Vector3(0, 0.06, -0.02), Basis.IDENTITY, 0.01),
	]
	return {"parts": hull, "anims": [{"at": Vector3(0, 0.19, -0.02), "parts": turret, "anim": {"kind": "turn", "amount": 0.7, "speed": 0.5}}]}


static func _rocket() -> Dictionary:
	var white := _c("ffffff", 0.5)
	var red := _c("e8344e", 0.45)
	var body := PackedVector2Array([Vector2(0.07, 0), Vector2(0.1, 0.08), Vector2(0.11, 0.25), Vector2(0.1, 0.4)])
	var rocket := [
		_p(white, ShapeKit.lathe(body, 20), Vector3.ZERO),
		_p(red, ShapeKit.cone(0.1, 0.18, 20), Vector3(0, 0.49, 0)),
		_p(_c("3d8bff", 0.8), ShapeKit.cylinder(0.045, 0.045, 0.02, 14), Vector3(0, 0.27, 0.105), _tilt(Vector3.RIGHT, PI / 2.0), 0.012),
	]
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		var fin := PackedVector2Array([Vector2(0, 0), Vector2(0.12, -0.02), Vector2(0, 0.16)])
		rocket.append(_p(red, ShapeKit.prism(fin, 0.025, 0.006), Vector3(cos(a) * 0.08, 0.02, sin(a) * 0.08), Basis(Vector3.UP, -a)))
	var flame := [_p(_c("ffb020", 0.2, 2.2), ShapeKit.cone(0.06, 0.16, 12), Vector3.ZERO, _tilt(Vector3.RIGHT, PI), 0.0)]
	return {"parts": [_p("4f5a74", ShapeKit.cylinder(0.12, 0.14, 0.04, 16), Vector3(0, 0.02, 0))],
		"anims": [
			{"at": Vector3(0, 0.16, 0), "parts": rocket, "anim": {"kind": "bob", "amount": 0.03, "speed": 2.0}},
			{"at": Vector3(0, 0.1, 0), "parts": flame, "anim": {"kind": "flicker", "amount": 0.3, "speed": 9.0}},
		]}


static func _dino() -> Dictionary:
	var green := _c("6fd06a", 0.3)
	var belly := _c("d9f7a8", 0.2)
	var body := [
		_p(green, ShapeKit.sphere(0.16, 0.24, 18), Vector3(0, 0.2, -0.02), _tilt(Vector3.RIGHT, 0.3)),
		_p(belly, ShapeKit.sphere(0.1, 0.16, 14), Vector3(0, 0.2, 0.08)),
		_p(green, ShapeKit.cone(0.1, 0.3, 14), Vector3(0, 0.12, -0.22), _tilt(Vector3.RIGHT, -1.9)),
		_p(green, ShapeKit.capsule(0.05, 0.14, 10), Vector3(0.09, 0.06, 0.02)),
		_p(green, ShapeKit.capsule(0.05, 0.14, 10), Vector3(-0.09, 0.06, 0.02)),
	]
	for i in 4:
		body.append(_p("ffd23f", ShapeKit.cone(0.035, 0.07, 8), Vector3(0, 0.33 - i * 0.06, -0.08 - i * 0.06), _tilt(Vector3.RIGHT, -0.5 - i * 0.25), 0.012))
	var head := [
		_p(green, ShapeKit.capsule(0.055, 0.2, 10), Vector3(0, 0.06, 0)),
		_p(green, ShapeKit.sphere(0.1, 0.09, 14), Vector3(0, 0.16, 0.05)),
		_p("1d1736", ShapeKit.sphere(0.018, -1.0, 8), Vector3(0.05, 0.19, 0.12), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.018, -1.0, 8), Vector3(-0.05, 0.19, 0.12), Basis.IDENTITY, 0.0),
	]
	return {"parts": body, "anims": [{"at": Vector3(0, 0.28, 0.06), "parts": head, "anim": {"kind": "nod", "amount": 0.18, "speed": 2.2}}]}


static func _trophy() -> Dictionary:
	var gold := _c("ffcf3f", 0.95)
	var cup := PackedVector2Array([Vector2(0.02, 0), Vector2(0.03, 0.12), Vector2(0.06, 0.16), Vector2(0.15, 0.26), Vector2(0.17, 0.36)])
	var trophy := [
		_p(gold, ShapeKit.lathe(cup, 24), Vector3.ZERO),
		_p(gold, ShapeKit.cylinder(0.08, 0.1, 0.03, 18), Vector3(0, 0.015, 0)),
		_p(gold, ShapeKit.torus(0.05, 0.075, 16, 6), Vector3(0.17, 0.26, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.012),
		_p(gold, ShapeKit.torus(0.05, 0.075, 16, 6), Vector3(-0.17, 0.26, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.012),
		_p(_c("e8344e", 0.6), ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.5, 0.22), 0.15, 0.03), Vector3(0, 0.22, 0.11), Basis().scaled(Vector3.ONE * 0.12), 0.012),
	]
	return {"parts": [_p("4a2a1a", ShapeKit.box(Vector3(0.3, 0.3, 0.12), 0.04, 0.02), Vector3(0, 0.06, 0), ShapeKit.FLAT)],
		"anims": [{"at": Vector3(0, 0.12, 0), "parts": trophy, "anim": {"kind": "spin", "speed": 0.6}}]}


static func _lucky_cat() -> Dictionary:
	var white := _c("ffffff", 0.35)
	var cat := [
		_p(white, ShapeKit.sphere(0.16, 0.26, 18), Vector3(0, 0.14, 0)),
		_p(white, ShapeKit.sphere(0.15, 0.14 * 2.0, 18), Vector3(0, 0.38, 0)),
		_p(white, ShapeKit.cone(0.05, 0.08, 8), Vector3(0.09, 0.5, -0.01), _tilt(Vector3.BACK, -0.35)),
		_p(white, ShapeKit.cone(0.05, 0.08, 8), Vector3(-0.09, 0.5, -0.01), _tilt(Vector3.BACK, 0.35)),
		_p("1d1736", ShapeKit.capsule(0.012, 0.05, 6), Vector3(0.055, 0.4, 0.135), _tilt(Vector3.BACK, PI / 2.0), 0.0),
		_p("1d1736", ShapeKit.capsule(0.012, 0.05, 6), Vector3(-0.055, 0.4, 0.135), _tilt(Vector3.BACK, PI / 2.0), 0.0),
		_p("ff8fbf", ShapeKit.sphere(0.018, -1.0, 8), Vector3(0, 0.36, 0.15), Basis.IDENTITY, 0.0),
		_p(_c("e8344e", 0.4), ShapeKit.torus(0.1, 0.13, 20, 6), Vector3(0, 0.26, 0.01)),
		_p(_c("ffcf3f", 0.9), ShapeKit.sphere(0.035, -1.0, 10), Vector3(0, 0.23, 0.13), Basis.IDENTITY, 0.012),
		_p(white, ShapeKit.capsule(0.045, 0.12, 10), Vector3(-0.11, 0.16, 0.1), _tilt(Vector3.RIGHT, 0.6)),
		_p(_c("ffcf3f", 0.9), ShapeKit.cylinder(0.05, 0.05, 0.015, 14), Vector3(-0.1, 0.12, 0.14), _tilt(Vector3.RIGHT, 1.1), 0.01),
	]
	var paw := [_p(white, ShapeKit.capsule(0.045, 0.16, 10), Vector3(0, 0.07, 0)), _p("ff8fbf", ShapeKit.sphere(0.02, -1.0, 8), Vector3(0, 0.13, 0.035), Basis.IDENTITY, 0.0)]
	return {"parts": cat, "anims": [{"at": Vector3(0.13, 0.28, 0.06), "parts": paw, "anim": {"kind": "wave", "amount": 0.55, "speed": 3.5}}]}


static func _snow_globe() -> Dictionary:
	var base := PackedVector2Array([Vector2(0.18, 0), Vector2(0.2, 0.06), Vector2(0.16, 0.12)])
	var parts := [
		_p("c8342d", ShapeKit.lathe(base, 24), Vector3.ZERO),
		_p("ffffff", ShapeKit.sphere(0.14, 0.05, 18), Vector3(0, 0.13, 0), Basis.IDENTITY, 0.0),
		_p("2f8f4a", ShapeKit.cone(0.07, 0.16, 10), Vector3(0, 0.22, 0), Basis.IDENTITY, 0.0),
		_p("2f8f4a", ShapeKit.cone(0.05, 0.1, 10), Vector3(0, 0.29, 0), Basis.IDENTITY, 0.0),
		_p(_c("dff4ff", 0.9, 0.0, 0.3), ShapeKit.sphere(0.19, -1.0, 28), Vector3(0, 0.29, 0), Basis.IDENTITY, 0.0),
	]
	var flakes: Array = []
	for i in 9:
		var a := TAU * i / 9.0
		flakes.append(_p(_c("ffffff", 0.2, 0.4), ShapeKit.sphere(0.012, -1.0, 6), Vector3(cos(a) * (0.06 + (i % 3) * 0.035), (i % 4) * 0.05 - 0.07, sin(a) * 0.1), Basis.IDENTITY, 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.29, 0), "parts": flakes, "anim": {"kind": "spin", "speed": 0.8}}]}


static func _lava_lamp() -> Dictionary:
	var metal := _c("c7d0db", 0.85)
	var base := PackedVector2Array([Vector2(0.15, 0), Vector2(0.09, 0.16)])
	var glass := PackedVector2Array([Vector2(0.085, 0.16), Vector2(0.11, 0.3), Vector2(0.075, 0.56)])
	var parts := [
		_p(metal, ShapeKit.lathe(base, 20), Vector3.ZERO),
		_p(_c("8b5cf6", 0.6, 0.35, 0.55), ShapeKit.lathe(glass, 20), Vector3.ZERO, Basis.IDENTITY, 0.0),
		_p(metal, ShapeKit.cone(0.075, 0.12, 20), Vector3(0, 0.62, 0)),
	]
	var anims: Array = []
	for i in 3:
		anims.append({"at": Vector3(0.01 * (i - 1), 0.3, 0), "parts": [_p(_c("ff6a1a", 0.3, 1.4), ShapeKit.sphere(0.045 - i * 0.008, 0.06 - i * 0.01, 12), Vector3.ZERO, Basis.IDENTITY, 0.0)],
			"anim": {"kind": "float", "amount": 0.12, "speed": 0.5 + i * 0.17, "phase": i * 2.1}})
	return {"parts": parts, "anims": anims}


static func _mug() -> Dictionary:
	var mug := PackedVector2Array([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.13, 0), Vector2(0.135, 0.24), Vector2(0.135, 0.24), Vector2(0.11, 0.24)])
	var parts := [
		_p(_c("27c98f", 0.45), ShapeKit.lathe(mug, 24), Vector3.ZERO),
		_p(_c("6b3e22", 0.6), ShapeKit.cylinder(0.11, 0.11, 0.01, 20), Vector3(0, 0.215, 0), Basis.IDENTITY, 0.0),
		_p(_c("27c98f", 0.45), ShapeKit.torus(0.05, 0.075, 16, 8), Vector3(0.14, 0.12, 0), _tilt(Vector3.RIGHT, PI / 2.0), 0.015),
		_p("ffffff", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.5, 0.22), 0.05, 0.01), Vector3(0, 0.13, 0.13), Basis().scaled(Vector3.ONE * 0.09), 0.0),
	]
	var steam: Array = []
	for i in 3:
		steam.append({"at": Vector3(0.02 * (i - 1), 0.25, 0), "parts": [_p(_c("ffffff", 0.0, 0.3, 0.7), ShapeKit.sphere(0.04, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)],
			"anim": {"kind": "steam", "speed": 0.45, "phase": i / 3.0, "amount": 0.28}})
	return {"parts": parts, "anims": steam}


static func _fan() -> Dictionary:
	var light := _c("7fd6ff", 0.5)
	var parts := [
		_p(light, ShapeKit.cylinder(0.12, 0.15, 0.05, 20), Vector3(0, 0.025, 0)),
		_p("ffffff", ShapeKit.cylinder(0.02, 0.025, 0.36, 8), Vector3(0, 0.2, 0)),
		_p(light, ShapeKit.sphere(0.06, 0.08, 12), Vector3(0, 0.42, -0.04), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p("ffffff", ShapeKit.torus(0.17, 0.19, 32, 6), Vector3(0, 0.42, 0.03), _tilt(Vector3.RIGHT, PI / 2.0), 0.012),
	]
	var blades: Array = [_p("1d1736", ShapeKit.sphere(0.03, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)]
	for i in 3:
		var a := TAU * i / 3.0
		blades.append(_p(_c("ffffff", 0.4, 0.0, 0.9), ShapeKit.sphere(0.055, 0.28, 10), Vector3(cos(a), sin(a), 0) * 0.09, Basis(Vector3.BACK, a - PI / 2.0) * Basis(Vector3.UP, 0.4), 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.42, 0.03), "parts": blades, "anim": {"kind": "spin_z", "speed": 14.0}}]}


static func _piggy() -> Dictionary:
	var pink := _c("ff9ec7", 0.4)
	var pig := [
		_p(pink, ShapeKit.sphere(0.18, 0.26, 20), Vector3(0, 0.19, 0), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p(_c("ff6f9f", 0.4), ShapeKit.cylinder(0.06, 0.065, 0.06, 14), Vector3(0, 0.19, 0.2), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p("1d1736", ShapeKit.sphere(0.012, -1.0, 6), Vector3(0.022, 0.19, 0.232), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.012, -1.0, 6), Vector3(-0.022, 0.19, 0.232), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.018, -1.0, 8), Vector3(0.07, 0.26, 0.13), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.018, -1.0, 8), Vector3(-0.07, 0.26, 0.13), Basis.IDENTITY, 0.0),
		_p(pink, ShapeKit.cone(0.05, 0.08, 8), Vector3(0.09, 0.34, 0.05), _tilt(Vector3(1, 0, 1), -0.4)),
		_p(pink, ShapeKit.cone(0.05, 0.08, 8), Vector3(-0.09, 0.34, 0.05), _tilt(Vector3(-1, 0, 1), 0.4)),
		_p("1d1736", ShapeKit.box(Vector3(0.1, 0.02, 0.03), 0.008, 0.004), Vector3(0, 0.375, -0.02), ShapeKit.FLAT, 0.0),
		_p(_c("ffcf3f", 0.9), ShapeKit.cylinder(0.04, 0.04, 0.012, 14), Vector3(0, 0.39, -0.02), _tilt(Vector3.RIGHT, PI / 2.0), 0.008),
	]
	for x: float in [0.1, -0.1]:
		for z: float in [0.09, -0.09]:
			pig.append(_p(pink, ShapeKit.cylinder(0.04, 0.04, 0.08, 10), Vector3(x, 0.04, z)))
	return {"parts": [], "anims": [{"parts": pig, "anim": {"kind": "rock", "amount": 0.04, "speed": 1.4}}]}


static func _crystal_ball() -> Dictionary:
	var stand := PackedVector2Array([Vector2(0.16, 0), Vector2(0.17, 0.04), Vector2(0.1, 0.08), Vector2(0.12, 0.13)])
	var parts := [
		_p(_c("ffcf3f", 0.9), ShapeKit.lathe(stand, 24), Vector3.ZERO),
		_p(_c("1b1440", 0.4), ShapeKit.torus(0.1, 0.135, 24, 6), Vector3(0, 0.13, 0), Basis.IDENTITY, 0.012),
	]
	var ball := SphereMesh.new()
	ball.radius = 0.17
	ball.height = 0.34
	ball.radial_segments = 32
	ball.rings = 16
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.29, 0), "mesh": ball, "material": _crystal_material(), "anim": {"kind": "pulse", "amount": 0.02, "speed": 2.0}}]}


static func _crystal_material() -> ShaderMaterial:
	if _materials.has("crystal"):
		return _materials["crystal"]
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec2 p = UV * vec2(6.2832, 3.1416);
	float swirl = sin(p.x * 2.0 + TIME * 1.4 + sin(p.y * 3.0 - TIME * 0.9) * 2.0) * 0.5 + 0.5;
	vec3 col = mix(vec3(0.42, 0.18, 0.85), vec3(0.18, 0.95, 1.0), swirl * 0.8);
	col = mix(col, vec3(1.0), pow(1.0 - rim, 5.0) * 0.55);
	col = mix(col, vec3(0.11, 0.09, 0.21), smoothstep(0.72, 0.8, rim));
	ALBEDO = col;
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	_materials["crystal"] = m
	return m

# --- Holiday toppers -----------------------------------------------------------------------------

static func _tombstone() -> Dictionary:
	var stone := _c("9a94b0", 0.1)
	var parts := [
		_p("5fa85a", ShapeKit.sphere(0.26, 0.1, 18), Vector3(0, 0.02, 0)),
		_p(stone, ShapeKit.box(Vector3(0.36, 0.4, 0.12), 0.03, 0.02), Vector3(0, 0.25, 0)),
		_p(stone, ShapeKit.cylinder(0.18, 0.18, 0.12, 20), Vector3(0, 0.45, 0), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p("5a5470", ShapeKit.box(Vector3(0.03, 0.17, 0.02), 0.008, 0.004), Vector3(0, 0.34, 0.062), Basis.IDENTITY, 0.0),
		_p("5a5470", ShapeKit.box(Vector3(0.11, 0.03, 0.02), 0.008, 0.004), Vector3(0, 0.38, 0.062), Basis.IDENTITY, 0.0),
		_p("6aa86a", ShapeKit.sphere(0.04, 0.03, 8), Vector3(-0.13, 0.12, 0.07), Basis.IDENTITY, 0.0),
		_p("6aa86a", ShapeKit.sphere(0.03, 0.025, 8), Vector3(0.12, 0.2, 0.065), Basis.IDENTITY, 0.0),
	]
	var ghost := [
		_p(_c("ffffff", 0.2, 0.3, 0.85), ShapeKit.sphere(0.08, 0.14, 14), Vector3.ZERO),
		_p(_c("ffffff", 0.2, 0.3, 0.85), ShapeKit.cone(0.07, 0.1, 10), Vector3(0, -0.09, 0), _tilt(Vector3.RIGHT, PI)),
		_p("1d1736", ShapeKit.sphere(0.014, -1.0, 6), Vector3(-0.025, 0.02, 0.07), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.014, -1.0, 6), Vector3(0.025, 0.02, 0.07), Basis.IDENTITY, 0.0),
	]
	return {"parts": parts, "anims": [{"at": Vector3(0.12, 0.72, 0.02), "parts": ghost, "anim": {"kind": "bob", "amount": 0.05, "speed": 2.0}}]}


static func _jack_o_lantern() -> Dictionary:
	var orange := _c("ff8a1f", 0.3)
	var center := Vector3(0, 0.2, 0)
	var parts := [_p(orange, ShapeKit.sphere(0.21, 0.33, 22), center)]
	for i in 8:
		var a := TAU * i / 8.0
		parts.append(_p(orange, ShapeKit.sphere(0.12, 0.32, 14), center + Vector3(cos(a), 0, sin(a)) * 0.11, Basis.IDENTITY, 0.015))
	parts.append(_p("4a6b2a", ShapeKit.cylinder(0.025, 0.035, 0.1, 8), Vector3(0.01, 0.4, 0), _tilt(Vector3.BACK, -0.25)))
	parts.append(_p("5fbf5a", ShapeKit.sphere(0.05, 0.015, 8), Vector3(0.07, 0.38, 0.02), _tilt(Vector3.BACK, 0.4)))
	var lit := _c("ffcf3f", 0.0, 2.2)
	var tri := PackedVector2Array([Vector2(-0.04, -0.03), Vector2(0.04, -0.03), Vector2(0.0, 0.04)])
	var mouth := PackedVector2Array([Vector2(-0.11, 0.02), Vector2(-0.06, -0.01), Vector2(-0.03, 0.02), Vector2(0.0, -0.01),
		Vector2(0.03, 0.02), Vector2(0.06, -0.01), Vector2(0.11, 0.02), Vector2(0.07, -0.06), Vector2(-0.07, -0.06)])
	var face := [
		_p(lit, ShapeKit.prism(tri, 0.02, 0.004), Vector3(-0.075, 0.05, 0.0), Basis.IDENTITY, 0.0),
		_p(lit, ShapeKit.prism(tri, 0.02, 0.004), Vector3(0.075, 0.05, 0.0), Basis.IDENTITY, 0.0),
		_p(lit, ShapeKit.prism(mouth, 0.02, 0.004), Vector3(0.0, -0.05, 0.0), Basis.IDENTITY, 0.0),
	]
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.22, 0.205), "parts": face, "anim": {"kind": "pulse", "amount": 0.06, "speed": 9.0}}]}


static func _cauldron() -> Dictionary:
	var iron := _c("2a2d40", 0.5)
	var parts := [
		_p(iron, ShapeKit.sphere(0.2, 0.3, 20), Vector3(0, 0.19, 0)),
		_p(iron, ShapeKit.torus(0.15, 0.2, 22, 6), Vector3(0, 0.31, 0)),
		_p(_c("7dff5a", 0.2, 1.4), ShapeKit.cylinder(0.155, 0.155, 0.02, 20), Vector3(0, 0.305, 0), Basis.IDENTITY, 0.0),
		_p("ff8a1f", ShapeKit.cone(0.06, 0.12, 8), Vector3(-0.06, 0.04, 0.05), Basis.IDENTITY, 0.0),
		_p("ffcf3f", ShapeKit.cone(0.045, 0.1, 8), Vector3(0.05, 0.035, 0.06), Basis.IDENTITY, 0.0),
	]
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		parts.append(_p(iron, ShapeKit.cylinder(0.02, 0.025, 0.1, 6), Vector3(cos(a) * 0.13, 0.04, sin(a) * 0.13)))
	var anims: Array = []
	for i in 3:
		var a := TAU * i / 3.0
		anims.append({"at": Vector3(cos(a) * 0.07, 0.33, sin(a) * 0.07),
			"parts": [_p(_c("b8ff8a", 0.6, 0.6, 0.85), ShapeKit.sphere(0.035, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)],
			"anim": {"kind": "steam", "amount": 0.18, "speed": 0.9, "phase": i * 0.33}})
	anims.append({"at": Vector3(0, 0.42, 0), "parts": [_p(_c("9cff7a", 0.0, 0.4, 0.45), ShapeKit.sphere(0.08, 0.1, 12), Vector3.ZERO, Basis.IDENTITY, 0.0)],
		"anim": {"kind": "steam", "amount": 0.3, "speed": 0.5}})
	return {"parts": parts, "anims": anims}


static func _hanging_stand(base_color: String, pole_color: String, reach: float) -> Array:
	return [
		_p(base_color, ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0)),
		_p(pole_color, ShapeKit.cylinder(0.022, 0.026, 1.02, 10), Vector3(0, 0.54, 0)),
		_p(pole_color, ShapeKit.cylinder(0.016, 0.016, reach, 8), Vector3(reach * 0.5, 1.04, 0), _tilt(Vector3.BACK, PI / 2.0)),
		_p(pole_color, ShapeKit.sphere(0.03, -1.0, 10), Vector3(0, 1.06, 0)),
	]


static func _parol() -> Dictionary:
	var star := InsigniaFactory.star_polygon(5, 0.5, 0.24)
	var lantern := [
		_p("c8c0b0", ShapeKit.cylinder(0.005, 0.005, 0.12, 4), Vector3(0, -0.06, 0), Basis.IDENTITY, 0.0),
		_p(_c("ffcf3f", 0.2, 1.2), ShapeKit.prism(star, 0.32, 0.06), Vector3(0, -0.3, 0), Basis().scaled(Vector3.ONE * 0.38)),
		_p(_c("e8344e", 0.2, 1.4), ShapeKit.prism(star, 0.25, 0.04), Vector3(0, -0.3, 0.055), Basis().scaled(Vector3.ONE * 0.2), 0.0),
		_p(_c("ffffff", 0.0, 1.6), ShapeKit.sphere(0.03, -1.0, 8), Vector3(0, -0.3, 0.075), Basis.IDENTITY, 0.0),
		_p("e8344e", ShapeKit.box(Vector3(0.025, 0.26, 0.012), 0.008, 0.003), Vector3(-0.05, -0.6, 0), _tilt(Vector3.BACK, 0.12)),
		_p("ffffff", ShapeKit.box(Vector3(0.025, 0.24, 0.012), 0.008, 0.003), Vector3(0.0, -0.6, 0)),
		_p("3d8bff", ShapeKit.box(Vector3(0.025, 0.26, 0.012), 0.008, 0.003), Vector3(0.05, -0.6, 0), _tilt(Vector3.BACK, -0.12)),
	]
	return {"parts": _hanging_stand("8a2245", "b77a45", 0.3), "anims": [{"at": Vector3(0.28, 1.03, 0), "parts": lantern, "anim": {"kind": "sway", "amount": 0.08, "speed": 1.4}}]}


static func _christmas_tree() -> Dictionary:
	var green := _c("2f8f4e", 0.2)
	var parts := [
		_p("c8342d", ShapeKit.cylinder(0.12, 0.1, 0.12, 16), Vector3(0, 0.06, 0)),
		_p("6b3e22", ShapeKit.cylinder(0.04, 0.04, 0.1, 8), Vector3(0, 0.16, 0)),
	]
	var tiers := [[0.26, 0.28, 0.24], [0.2, 0.25, 0.38], [0.14, 0.22, 0.5]]
	for tier: Array in tiers:
		parts.append(_p(green, ShapeKit.cone(tier[0], tier[1], 18), Vector3(0, tier[2], 0)))
	var baubles := ["ff4f5a", "ffcf3f", "5fa8ff", "ff8ec0", "ffffff"]
	for i in 9:
		var tier: Array = tiers[i % 3]
		var a := TAU * i / 9.0 + 0.3
		var r: float = tier[0] * 0.62
		parts.append(_p(_c(baubles[i % baubles.size()], 0.6, 0.8), ShapeKit.sphere(0.032, -1.0, 10),
			Vector3(cos(a) * r, float(tier[2]) - 0.05, sin(a) * r), Basis.IDENTITY, 0.01))
	var star := [_p(_c("ffcf3f", 0.3, 1.4), ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.5, 0.22), 0.3, 0.06), Vector3.ZERO, Basis().scaled(Vector3.ONE * 0.16))]
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.66, 0), "parts": star, "anim": {"kind": "turn", "amount": 0.6, "speed": 1.2}}]}


static func _twelve_fruits() -> Dictionary:
	var parts := [
		_p("fff6e8", ShapeKit.cylinder(0.25, 0.15, 0.12, 22), Vector3(0, 0.06, 0)),
		_p(_c("ffcf3f", 0.8), ShapeKit.torus(0.235, 0.26, 26, 5), Vector3(0, 0.12, 0)),
	]
	var fruit := [["ff9a1f", 0.075], ["e8344e", 0.07], ["ffd23f", 0.065], ["8bd14a", 0.06], ["8b5cf6", 0.055], ["ff8ec0", 0.06],
		["ff9a1f", 0.07], ["e8344e", 0.065], ["c8e05a", 0.06], ["ffb020", 0.065], ["6a2a8a", 0.05], ["f4f0a0", 0.06]]
	for i in 12:
		var ring := 0 if i < 7 else (1 if i < 11 else 2)
		var in_ring: int = [7, 4, 1][ring]
		var k: int = i - int([0, 7, 11][ring])
		var a := TAU * k / in_ring + ring * 0.6
		var r: float = [0.15, 0.08, 0.0][ring]
		var info: Array = fruit[i]
		parts.append(_p(_c(info[0], 0.5), ShapeKit.sphere(info[1], -1.0, 12), Vector3(cos(a) * r, 0.17 + ring * 0.08, sin(a) * r), Basis.IDENTITY, 0.012))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.42, 0), "parts": [_p(_c("fff1b0", 0.0, 1.4), ShapeKit.prism(InsigniaFactory.star_polygon(4, 0.5, 0.15), 0.1, 0.02), Vector3.ZERO, Basis().scaled(Vector3.ONE * 0.12), 0.0)],
		"anim": {"kind": "pulse", "amount": 0.4, "speed": 4.0}}]}


static func _rose_bouquet() -> Dictionary:
	var parts := [
		_p(_c("bfe9ff", 0.8, 0.0, 0.7), ShapeKit.cylinder(0.1, 0.075, 0.26, 18), Vector3(0, 0.13, 0)),
		_p("ff9ec7", ShapeKit.torus(0.095, 0.115, 18, 5), Vector3(0, 0.2, 0)),
	]
	var flowers: Array = []
	var stem := _c("3f9a4a", 0.2)
	for i in 5:
		var a := TAU * i / 5.0
		var top := Vector3(cos(a) * 0.08, 0.27 + (0.04 if i % 2 == 0 else 0.0), sin(a) * 0.08)
		flowers.append(_p(stem, ShapeKit.cylinder(0.008, 0.008, 0.26, 5), top * Vector3(0.5, 1.0, 0.5) - Vector3(0, 0.13, 0), _tilt(Vector3(sin(a), 0, -cos(a)), 0.25), 0.0))
		flowers.append(_p(_c("e8344e", 0.4), ShapeKit.sphere(0.06, 0.08, 14), top))
		flowers.append(_p(_c("b81f3a", 0.4), ShapeKit.sphere(0.035, 0.05, 10), top + Vector3(0, 0.03, 0), Basis.IDENTITY, 0.0))
		flowers.append(_p(_c("5fbf5a", 0.3), ShapeKit.sphere(0.045, 0.015, 8), top * Vector3(1.4, 0.8, 1.4) + Vector3(0, -0.02, 0), _tilt(Vector3(sin(a), 0, -cos(a)), 0.6), 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.12, 0), "parts": flowers, "anim": {"kind": "sway", "amount": 0.05, "speed": 1.3}}]}


static func _turkey() -> Dictionary:
	var brown := _c("8a5a2a", 0.3)
	var parts := [
		_p(brown, ShapeKit.sphere(0.17, 0.26, 18), Vector3(0, 0.2, 0)),
		_p("ff9a1f", ShapeKit.cylinder(0.015, 0.015, 0.1, 6), Vector3(-0.05, 0.05, 0.02)),
		_p("ff9a1f", ShapeKit.cylinder(0.015, 0.015, 0.1, 6), Vector3(0.05, 0.05, 0.02)),
	]
	var tail: Array = []
	var feathers := ["c8641e", "e8a33a", "8a4a1e", "ffd23f", "c8641e", "e8a33a", "8a4a1e"]
	for i in 7:
		var a := lerpf(-1.25, 1.25, i / 6.0)
		var dir := Vector3(sin(a), cos(a), 0)
		tail.append(_p(_c(feathers[i], 0.3), ShapeKit.sphere(0.07, 0.3, 12), dir * 0.17, Basis(Vector3.BACK, -a), 0.015))
	var head := [
		_p(_c("c8956a", 0.3), ShapeKit.capsule(0.045, 0.16, 10), Vector3(0, 0.05, 0)),
		_p("ff9a1f", ShapeKit.cone(0.02, 0.05, 8), Vector3(0, 0.1, 0.05), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p("e8344e", ShapeKit.sphere(0.022, 0.05, 8), Vector3(0, 0.06, 0.05), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.012, -1.0, 6), Vector3(-0.025, 0.12, 0.035), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.012, -1.0, 6), Vector3(0.025, 0.12, 0.035), Basis.IDENTITY, 0.0),
	]
	return {"parts": parts, "anims": [
		{"at": Vector3(0, 0.24, -0.1), "parts": tail, "anim": {"kind": "pulse", "amount": 0.05, "speed": 2.2}},
		{"at": Vector3(0, 0.3, 0.12), "parts": head, "anim": {"kind": "nod", "amount": 0.25, "speed": 3.0}},
	]}


static func _cornucopia() -> Dictionary:
	var wicker := _c("c8944a", 0.2)
	var parts: Array = []
	var points: Array[Vector3] = []
	for i in 7:
		var t := i / 6.0
		points.append(Vector3(lerpf(0.16, -0.22, t), 0.16 + 0.12 * t * t + 0.02 * sin(t * PI), lerpf(0.04, -0.06, t)))
	for i in 6:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var axis := (b - a).normalized()
		var r_a := lerpf(0.15, 0.025, i / 6.0)
		var r_b := lerpf(0.15, 0.025, (i + 1) / 6.0)
		parts.append(_p(wicker, ShapeKit.cylinder(r_b, r_a, (b - a).length() + 0.02, 16), (a + b) * 0.5, Basis(Quaternion(Vector3.UP, axis))))
	parts.append(_p(_c("a8783a", 0.2), ShapeKit.torus(0.13, 0.16, 20, 5), points[0] + Vector3(0.01, 0, 0), _tilt(Vector3.BACK, PI / 2.0 + 0.2)))
	var spill := [["e8344e", Vector3(0.24, 0.07, 0.05), 0.06], ["ff9a1f", Vector3(0.3, 0.06, -0.06), 0.065], ["ffd23f", Vector3(0.2, 0.06, 0.13), 0.05],
		["6a2a8a", Vector3(0.33, 0.05, 0.08), 0.035], ["6a2a8a", Vector3(0.35, 0.05, 0.04), 0.035], ["6a2a8a", Vector3(0.36, 0.08, 0.07), 0.035],
		["8bd14a", Vector3(0.16, 0.12, -0.02), 0.05], ["ff8a1f", Vector3(0.13, 0.2, 0.06), 0.06]]
	for f: Array in spill:
		parts.append(_p(_c(f[0], 0.4), ShapeKit.sphere(f[2], -1.0, 12), f[1], Basis.IDENTITY, 0.012))
	parts.append(_p(_c("ffd23f", 0.3), ShapeKit.capsule(0.03, 0.16, 10), Vector3(0.24, 0.045, -0.12), _tilt(Vector3.BACK, PI / 2.0 - 0.3)))
	return {"parts": parts}


static func _sandcastle() -> Dictionary:
	var sand := _c("eccf8a", 0.1)
	var parts := [_p(sand, ShapeKit.box(Vector3(0.48, 0.4, 0.12), 0.05, 0.02), Vector3(0, 0.06, 0), ShapeKit.FLAT)]
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var at := Vector3(cos(a) * 0.19, 0, sin(a) * 0.16)
		parts.append(_p(sand, ShapeKit.cylinder(0.06, 0.07, 0.24, 12), at + Vector3(0, 0.24, 0)))
		parts.append(_p(_c("e0b86a", 0.1), ShapeKit.cone(0.07, 0.1, 12), at + Vector3(0, 0.41, 0)))
	parts.append(_p(sand, ShapeKit.cylinder(0.1, 0.11, 0.3, 14), Vector3(0, 0.27, 0)))
	for k in 6:
		var a := TAU * k / 6.0
		parts.append(_p(sand, ShapeKit.box(Vector3(0.04, 0.05, 0.04), 0.01, 0.005), Vector3(cos(a) * 0.085, 0.445, sin(a) * 0.085), Basis.IDENTITY, 0.012))
	parts.append(_p("3d8bff", ShapeKit.cylinder(0.06, 0.05, 0.1, 14), Vector3(0.3, 0.05, 0.12)))
	parts.append(_p("3d8bff", ShapeKit.torus(0.05, 0.06, 14, 4), Vector3(0.3, 0.11, 0.12), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	var flag := [
		_p("fff6e8", ShapeKit.cylinder(0.006, 0.006, 0.18, 5), Vector3(0, 0.09, 0), Basis.IDENTITY, 0.0),
		_p("ff4f5a", ShapeKit.prism(PackedVector2Array([Vector2(0, 0.04), Vector2(0.1, 0.0), Vector2(0, -0.04)]), 0.01, 0.002), Vector3(0, 0.15, 0), Basis.IDENTITY, 0.008),
	]
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.45, 0), "parts": flag, "anim": {"kind": "turn", "amount": 0.4, "speed": 2.0}}]}


static func _bunny() -> Dictionary:
	var fur := _c("fff6f8", 0.2)
	var parts := [
		_p(fur, ShapeKit.sphere(0.15, 0.24, 18), Vector3(0, 0.15, 0)),
		_p(fur, ShapeKit.sphere(0.11, -1.0, 16), Vector3(0, 0.34, 0.04)),
		_p(fur, ShapeKit.sphere(0.05, -1.0, 10), Vector3(0, 0.1, -0.15), Basis.IDENTITY, 0.012),
		_p("1d1736", ShapeKit.sphere(0.015, -1.0, 6), Vector3(-0.04, 0.37, 0.13), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.015, -1.0, 6), Vector3(0.04, 0.37, 0.13), Basis.IDENTITY, 0.0),
		_p("ff8ec0", ShapeKit.sphere(0.018, -1.0, 6), Vector3(0, 0.33, 0.145), Basis.IDENTITY, 0.0),
		_p(_c("8fd8ff", 0.4), ShapeKit.sphere(0.055, 0.14, 12), Vector3(0, 0.15, 0.15), Basis.IDENTITY, 0.012),
		_p(_c("ff8ec0", 0.4), ShapeKit.torus(0.05, 0.058, 14, 4), Vector3(0, 0.15, 0.15), Basis.IDENTITY, 0.0),
	]
	var ear := func(x: float) -> Array:
		return [_p(fur, ShapeKit.capsule(0.035, 0.22, 10), Vector3(0, 0.1, 0)),
			_p("ffb3d1", ShapeKit.capsule(0.018, 0.15, 8), Vector3(0, 0.1, 0.022), Basis.IDENTITY, 0.0)]
	return {"parts": parts, "anims": [
		{"at": Vector3(-0.05, 0.42, 0.02), "parts": ear.call(-0.05), "anim": {"kind": "sway", "amount": 0.18, "speed": 2.0}},
		{"at": Vector3(0.05, 0.42, 0.02), "parts": ear.call(0.05), "anim": {"kind": "sway", "amount": 0.18, "speed": 2.0, "phase": 1.7}},
	]}


static func _lechon() -> Dictionary:
	var skin := _c("c8641e", 0.8)
	var parts := [
		_p("5fbf5a", ShapeKit.sphere(0.36, 0.03, 20), Vector3(0, 0.015, 0), Basis().scaled(Vector3(1.0, 1.0, 0.7)), 0.0),
		_p(skin, ShapeKit.capsule(0.12, 0.46, 16), Vector3(-0.02, 0.13, 0), _tilt(Vector3.BACK, PI / 2.0)),
		_p(skin, ShapeKit.sphere(0.1, -1.0, 14), Vector3(0.24, 0.15, 0)),
		_p(skin, ShapeKit.cylinder(0.045, 0.055, 0.08, 12), Vector3(0.33, 0.14, 0), _tilt(Vector3.BACK, PI / 2.0)),
		_p(_c("e8344e", 0.6), ShapeKit.sphere(0.045, -1.0, 12), Vector3(0.39, 0.13, 0)),
		_p(skin, ShapeKit.cone(0.035, 0.07, 8), Vector3(0.22, 0.25, 0.05), _tilt(Vector3.RIGHT, 0.3)),
		_p(skin, ShapeKit.cone(0.035, 0.07, 8), Vector3(0.22, 0.25, -0.05), _tilt(Vector3.RIGHT, -0.3)),
		_p("1d1736", ShapeKit.sphere(0.012, -1.0, 6), Vector3(0.3, 0.19, 0.06), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.012, -1.0, 6), Vector3(0.3, 0.19, -0.06), Basis.IDENTITY, 0.0),
	]
	for leg: Vector3 in [Vector3(0.12, 0.05, 0.08), Vector3(0.12, 0.05, -0.08), Vector3(-0.16, 0.05, 0.08), Vector3(-0.16, 0.05, -0.08)]:
		parts.append(_p(skin, ShapeKit.capsule(0.03, 0.1, 8), leg, _tilt(Vector3.BACK, PI / 2.0), 0.012))
	var steam: Array = []
	for i in 2:
		steam.append({"at": Vector3(-0.06 + i * 0.12, 0.28, 0),
			"parts": [_p(_c("ffffff", 0.0, 0.0, 0.55), ShapeKit.sphere(0.04, -1.0, 10), Vector3.ZERO, Basis.IDENTITY, 0.0)],
			"anim": {"kind": "steam", "amount": 0.22, "speed": 0.7, "phase": i * 0.5}})
	return {"parts": parts, "anims": steam}


static func _jeepney() -> Dictionary:
	var body := [
		_p("ff3d7f", ShapeKit.box(Vector3(0.5, 0.22, 0.26), 0.04, 0.015), Vector3(-0.04, 0.17, 0)),
		_p("ff3d7f", ShapeKit.box(Vector3(0.18, 0.14, 0.24), 0.03, 0.012), Vector3(0.28, 0.13, 0)),
		_p("ffffff", ShapeKit.box(Vector3(0.56, 0.035, 0.29), 0.012, 0.006), Vector3(-0.03, 0.3, 0)),
		_p("ffd23f", ShapeKit.box(Vector3(0.5, 0.03, 0.27), 0.01, 0.005), Vector3(-0.04, 0.12, 0), Basis.IDENTITY, 0.0),
		_p("27c98f", ShapeKit.box(Vector3(0.5, 0.02, 0.27), 0.008, 0.004), Vector3(-0.04, 0.095, 0), Basis.IDENTITY, 0.0),
		_p("3a3f5a", ShapeKit.box(Vector3(0.36, 0.08, 0.265), 0.015, 0.006), Vector3(-0.08, 0.23, 0), Basis.IDENTITY, 0.0),
		_p("3a3f5a", ShapeKit.box(Vector3(0.02, 0.08, 0.2), 0.008, 0.004), Vector3(0.19, 0.23, 0), Basis.IDENTITY, 0.0),
		_p(_c("c7d0db", 0.9), ShapeKit.box(Vector3(0.02, 0.08, 0.2), 0.008, 0.004), Vector3(0.375, 0.12, 0), Basis.IDENTITY, 0.0),
		_p(_c("fff1b0", 0.0, 1.6), ShapeKit.sphere(0.022, -1.0, 8), Vector3(0.375, 0.16, 0.08), Basis.IDENTITY, 0.0),
		_p(_c("fff1b0", 0.0, 1.6), ShapeKit.sphere(0.022, -1.0, 8), Vector3(0.375, 0.16, -0.08), Basis.IDENTITY, 0.0),
		_p(_c("c7d0db", 0.9), ShapeKit.cone(0.02, 0.07, 6), Vector3(0.3, 0.23, 0.05), Basis.IDENTITY, 0.008),
		_p(_c("c7d0db", 0.9), ShapeKit.cone(0.02, 0.07, 6), Vector3(0.3, 0.23, -0.05), Basis.IDENTITY, 0.008),
		_p("8b5cf6", ShapeKit.box(Vector3(0.14, 0.05, 0.02), 0.01, 0.004), Vector3(0.18, 0.345, 0), Basis.IDENTITY, 0.008),
	]
	for wheel: Vector3 in [Vector3(0.22, 0.05, 0.13), Vector3(0.22, 0.05, -0.13), Vector3(-0.19, 0.05, 0.13), Vector3(-0.19, 0.05, -0.13)]:
		body.append(_p("1d1736", ShapeKit.cylinder(0.05, 0.05, 0.035, 14), wheel, _tilt(Vector3.RIGHT, PI / 2.0)))
	return {"parts": [], "anims": [{"at": Vector3.ZERO, "parts": body, "anim": {"kind": "bob", "amount": 0.006, "speed": 14.0}}]}


static func _red_lantern() -> Dictionary:
	var lantern := [
		_p("c8c0b0", ShapeKit.cylinder(0.005, 0.005, 0.1, 4), Vector3(0, -0.05, 0), Basis.IDENTITY, 0.0),
		_p(_c("ffcf3f", 0.7), ShapeKit.cylinder(0.07, 0.08, 0.04, 14), Vector3(0, -0.12, 0)),
		_p(_c("e8282e", 0.3, 0.7), ShapeKit.sphere(0.15, 0.26, 18), Vector3(0, -0.27, 0)),
		_p(_c("ffcf3f", 0.7), ShapeKit.cylinder(0.08, 0.07, 0.04, 14), Vector3(0, -0.42, 0)),
		_p(_c("ffcf3f", 0.6), ShapeKit.cylinder(0.008, 0.008, 0.08, 5), Vector3(0, -0.48, 0), Basis.IDENTITY, 0.0),
		_p("e8282e", ShapeKit.cone(0.035, 0.12, 8), Vector3(0, -0.57, 0), _tilt(Vector3.RIGHT, PI)),
	]
	for i in 4:
		var a := TAU * i / 4.0
		lantern.append(_p(_c("ffcf3f", 0.6), ShapeKit.torus(0.145, 0.155, 18, 3), Vector3(0, -0.27, 0), Basis(Vector3.UP, a) * _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	return {"parts": _hanging_stand("7a0f0f", "b77a45", 0.3), "anims": [{"at": Vector3(0.28, 1.03, 0), "parts": lantern, "anim": {"kind": "sway", "amount": 0.07, "speed": 1.2}}]}


static func _sun_standard() -> Dictionary:
	var parts := [
		_p("0038a8", ShapeKit.cylinder(0.13, 0.16, 0.08, 20), Vector3(0, 0.04, 0)),
		_p(_c("ffcf3f", 0.8), ShapeKit.cylinder(0.022, 0.026, 1.0, 10), Vector3(0, 0.56, 0)),
	]
	var ribbons := [
		_p("0038a8", ShapeKit.box(Vector3(0.04, 0.34, 0.012), 0.012, 0.004), Vector3(-0.03, -0.17, 0), _tilt(Vector3.BACK, 0.1)),
		_p("ce1126", ShapeKit.box(Vector3(0.04, 0.3, 0.012), 0.012, 0.004), Vector3(0.03, -0.15, 0), _tilt(Vector3.BACK, -0.1)),
		_p("fffdf5", ShapeKit.box(Vector3(0.03, 0.24, 0.012), 0.01, 0.004), Vector3(0.0, -0.12, 0.004)),
	]
	var sun := [_p(_c("fcd116", 0.5, 0.8), ShapeKit.cylinder(0.075, 0.075, 0.035, 20), Vector3.ZERO, _tilt(Vector3.RIGHT, PI / 2.0))]
	for i in 8:
		var a := TAU * i / 8.0
		sun.append(_p(_c("fcd116", 0.5, 0.8), ShapeKit.prism(PackedVector2Array([Vector2(-0.025, 0.0), Vector2(0.025, 0.0), Vector2(0.0, 0.08)]), 0.03, 0.006),
			Vector3(cos(a + PI / 2.0), sin(a + PI / 2.0), 0) * 0.08, Basis(Vector3.BACK, a), 0.01))
	for i in 3:
		var a := PI / 2.0 + TAU * i / 3.0
		sun.append(_p(_c("fcd116", 0.5, 0.8), ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.5, 0.22), 0.25, 0.05), Vector3(cos(a), sin(a), 0) * 0.2, Basis().scaled(Vector3.ONE * 0.09), 0.01))
	return {"parts": parts, "anims": [
		{"at": Vector3(0, 1.08, 0), "parts": sun, "anim": {"kind": "spin_z", "speed": 0.4}},
		{"at": Vector3(0, 0.98, 0.03), "parts": ribbons, "anim": {"kind": "sway", "amount": 0.12, "speed": 1.6}},
	]}

# --- Themed collections ------------------------------------------------------------------------

static func _paper_lantern() -> Dictionary:
	var lantern := [
		_p("c8c0b0", ShapeKit.cylinder(0.005, 0.005, 0.1, 4), Vector3(0, -0.05, 0), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.cylinder(0.08, 0.08, 0.035, 14), Vector3(0, -0.12, 0)),
		_p(_c("fff4dc", 0.2, 0.9), ShapeKit.cylinder(0.13, 0.13, 0.3, 18), Vector3(0, -0.29, 0)),
		_p(_c("e8341c", 0.2, 0.5), ShapeKit.cylinder(0.132, 0.132, 0.04, 18), Vector3(0, -0.23, 0), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.cylinder(0.08, 0.08, 0.035, 14), Vector3(0, -0.46, 0)),
	]
	return {"parts": _hanging_stand("2a2350", "6b3e22", 0.3), "anims": [{"at": Vector3(0.28, 1.03, 0), "parts": lantern, "anim": {"kind": "sway", "amount": 0.08, "speed": 1.1}}]}


static func _koi_bowl() -> Dictionary:
	var profile := PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.26, 0.1), Vector2(0.3, 0.22), Vector2(0.3, 0.22), Vector2(0.27, 0.22)])
	var bowl := [
		_p(_c("f4f8ff", 0.5), ShapeKit.lathe(profile, 28), Vector3.ZERO),
		_p(_c("2a4a8a", 0.4), ShapeKit.torus(0.27, 0.305, 28, 4), Vector3(0, 0.15, 0), Basis.IDENTITY, 0.0),
		_p(_c("3f8ad6", 0.6), ShapeKit.cylinder(0.272, 0.272, 0.012, 24), Vector3(0, 0.222, 0), Basis.IDENTITY, 0.0),
	]
	var fish := [
		_p(_c("ff8a3a", 0.5), ShapeKit.capsule(0.03, 0.14, 8), Vector3(0.12, 0.0, 0), _tilt(Vector3.BACK, PI / 2.0), 0.008),
		_p(_c("ffffff", 0.5), ShapeKit.capsule(0.03, 0.14, 8), Vector3(-0.12, 0.0, 0), _tilt(Vector3.BACK, PI / 2.0), 0.008),
		_p(_c("ff8a3a", 0.5), ShapeKit.cone(0.03, 0.05, 6), Vector3(0.12, 0.0, 0.08), _tilt(Vector3.RIGHT, -PI / 2.0), 0.0),
		_p(_c("ffffff", 0.5), ShapeKit.cone(0.03, 0.05, 6), Vector3(-0.12, 0.0, -0.08), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
	]
	return {"parts": bowl, "anims": [{"at": Vector3(0, 0.245, 0), "parts": fish, "anim": {"kind": "spin", "speed": 0.9}}]}


static func _parrot() -> Dictionary:
	var stand := [
		_p("6b3e22", ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0)),
		_p("8a5a2a", ShapeKit.cylinder(0.02, 0.025, 0.6, 8), Vector3(0, 0.33, 0)),
		_p("8a5a2a", ShapeKit.cylinder(0.018, 0.018, 0.34, 8), Vector3(0, 0.63, 0), _tilt(Vector3.BACK, PI / 2.0)),
	]
	var bird := [
		_p(_c("e8282e", 0.4), ShapeKit.sphere(0.09, 0.2, 16), Vector3(0, 0.1, 0)),
		_p(_c("e8282e", 0.4), ShapeKit.sphere(0.07, -1.0, 14), Vector3(0, 0.23, 0.02)),
		_p(_c("ffcf3f", 0.4), ShapeKit.sphere(0.05, 0.15, 10), Vector3(0.08, 0.1, -0.01), _tilt(Vector3.BACK, 0.3)),
		_p(_c("ffcf3f", 0.4), ShapeKit.sphere(0.05, 0.15, 10), Vector3(-0.08, 0.1, -0.01), _tilt(Vector3.BACK, -0.3)),
		_p(_c("3d8bff", 0.4), ShapeKit.box(Vector3(0.06, 0.18, 0.02), 0.01, 0.004), Vector3(0, -0.05, -0.07), _tilt(Vector3.RIGHT, 0.4)),
		_p("2a2d40", ShapeKit.cone(0.025, 0.06, 8), Vector3(0, 0.22, 0.09), _tilt(Vector3.RIGHT, PI / 2.0 + 0.4)),
		_p("ffffff", ShapeKit.sphere(0.018, -1.0, 8), Vector3(0.04, 0.26, 0.05), Basis.IDENTITY, 0.0),
		_p("ffffff", ShapeKit.sphere(0.018, -1.0, 8), Vector3(-0.04, 0.26, 0.05), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.01, -1.0, 6), Vector3(0.045, 0.26, 0.065), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.01, -1.0, 6), Vector3(-0.045, 0.26, 0.065), Basis.IDENTITY, 0.0),
	]
	return {"parts": stand, "anims": [{"at": Vector3(0.1, 0.65, 0), "parts": bird, "anim": {"kind": "nod", "amount": 0.18, "speed": 2.2}}]}


static func _treasure_chest() -> Dictionary:
	var wood := _c("8a5a2a", 0.3)
	var gold := _c("ffcf3f", 0.9)
	var chest := [
		_p(wood, ShapeKit.box(Vector3(0.42, 0.24, 0.28), 0.03, 0.01), Vector3(0, 0.12, 0)),
		_p(gold, ShapeKit.box(Vector3(0.44, 0.04, 0.3), 0.01, 0.005), Vector3(0, 0.06, 0)),
		_p(gold, ShapeKit.box(Vector3(0.04, 0.25, 0.3), 0.01, 0.005), Vector3(0.14, 0.12, 0)),
		_p(gold, ShapeKit.box(Vector3(0.04, 0.25, 0.3), 0.01, 0.005), Vector3(-0.14, 0.12, 0)),
		_p(gold, ShapeKit.box(Vector3(0.06, 0.07, 0.03), 0.01, 0.005), Vector3(0, 0.2, 0.15)),
		_p(wood, ShapeKit.box(Vector3(0.42, 0.26, 0.05), 0.03, 0.01), Vector3(0, 0.36, -0.17), _tilt(Vector3.RIGHT, -0.35)),
	]
	var hoard := []
	for i in 9:
		var a := TAU * i / 9.0
		hoard.append(_p(_c("ffd54a", 0.9, 0.6), ShapeKit.cylinder(0.045, 0.045, 0.012, 12), Vector3(cos(a) * 0.1, 0.0 + (i % 3) * 0.02, sin(a) * 0.06), _tilt(Vector3.RIGHT, 0.4 * sin(a)), 0.006))
	hoard.append(_p(_c("e8282e", 0.9, 0.8), ShapeKit.sphere(0.04, -1.0, 10), Vector3(0.05, 0.04, 0.0), Basis.IDENTITY, 0.008))
	return {"parts": chest, "anims": [{"at": Vector3(0, 0.25, 0), "parts": hoard, "anim": {"kind": "pulse", "amount": 0.05, "speed": 3.0}}]}


static func _stone_lantern() -> Dictionary:
	var stone := _c("a8a8a0", 0.1)
	var parts := [
		_p(stone, ShapeKit.cylinder(0.16, 0.18, 0.06, 6), Vector3(0, 0.03, 0)),
		_p(stone, ShapeKit.cylinder(0.05, 0.06, 0.34, 8), Vector3(0, 0.23, 0)),
		_p(stone, ShapeKit.box(Vector3(0.24, 0.05, 0.24), 0.02, 0.008), Vector3(0, 0.42, 0)),
		_p(_c("ffd58a", 0.2, 1.8), ShapeKit.box(Vector3(0.14, 0.14, 0.14), 0.02, 0.006), Vector3(0, 0.52, 0), Basis.IDENTITY, 0.01),
		_p(stone, ShapeKit.frustum(6, 0.24, 0.02, 0.14), Vector3(0, 0.66, 0)),
		_p(stone, ShapeKit.sphere(0.035, -1.0, 8), Vector3(0, 0.75, 0)),
	]
	return {"parts": parts}


static func _training_dummy() -> Dictionary:
	var wood := _c("b77a45", 0.2)
	var dummy := [
		_p(wood, ShapeKit.cylinder(0.07, 0.08, 0.7, 12), Vector3(0, 0.35, 0)),
		_p(wood, ShapeKit.cylinder(0.025, 0.025, 0.26, 8), Vector3(0.12, 0.5, 0.0), _tilt(Vector3.BACK, PI / 2.0 - 0.3)),
		_p(wood, ShapeKit.cylinder(0.025, 0.025, 0.26, 8), Vector3(-0.12, 0.42, 0.0), _tilt(Vector3.BACK, -PI / 2.0 + 0.3)),
		_p(wood, ShapeKit.cylinder(0.025, 0.025, 0.2, 8), Vector3(0.0, 0.3, 0.1), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p(_c("d8c48a", 0.1), ShapeKit.torus(0.07, 0.1, 14, 5), Vector3(0, 0.62, 0)),
		_p(_c("2a2350", 0.2), ShapeKit.torus(0.075, 0.09, 14, 4), Vector3(0, 0.66, 0), Basis.IDENTITY, 0.0),
	]
	return {"parts": [_p("4a4570", ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0))],
		"anims": [{"at": Vector3(0, 0.06, 0), "parts": dummy, "anim": {"kind": "rock", "amount": 0.07, "speed": 2.0}}]}


static func _holo_cat() -> Dictionary:
	var holo := _c("6ff6ff", 0.2, 1.4, 0.6)
	var base := [
		_p("1b2447", ShapeKit.cylinder(0.14, 0.16, 0.06, 20), Vector3(0, 0.03, 0)),
		_p(_c("2ef6ff", 0.2, 2.0), ShapeKit.torus(0.1, 0.12, 20, 4), Vector3(0, 0.065, 0), Basis.IDENTITY, 0.0),
	]
	var cat := [
		_p(holo, ShapeKit.sphere(0.1, 0.16, 14), Vector3(0, 0.08, 0), Basis.IDENTITY, 0.0),
		_p(holo, ShapeKit.sphere(0.08, -1.0, 14), Vector3(0, 0.22, 0.02), Basis.IDENTITY, 0.0),
		_p(holo, ShapeKit.cone(0.03, 0.06, 6), Vector3(0.05, 0.3, 0.02), Basis.IDENTITY, 0.0),
		_p(holo, ShapeKit.cone(0.03, 0.06, 6), Vector3(-0.05, 0.3, 0.02), Basis.IDENTITY, 0.0),
		_p(holo, ShapeKit.capsule(0.018, 0.16, 6), Vector3(0, 0.12, -0.11), _tilt(Vector3.RIGHT, 0.7), 0.0),
		_p(_c("ff2bd6", 0.2, 2.0), ShapeKit.sphere(0.014, -1.0, 6), Vector3(0.03, 0.23, 0.09), Basis.IDENTITY, 0.0),
		_p(_c("ff2bd6", 0.2, 2.0), ShapeKit.sphere(0.014, -1.0, 6), Vector3(-0.03, 0.23, 0.09), Basis.IDENTITY, 0.0),
	]
	return {"parts": base, "anims": [{"at": Vector3(0, 0.12, 0), "parts": cat, "anim": {"kind": "float", "amount": 0.03, "speed": 2.0}}]}


## Orange and graphite, with a green visor, a green chest light and a round-tipped antenna.
static func _mini_mecha() -> Dictionary:
	var orange := _c("ff8a2a", 0.5)
	var graphite := _c("4a505c", 0.4)
	var body := [
		_p(graphite, ShapeKit.box(Vector3(0.08, 0.18, 0.1), 0.02, 0.008), Vector3(0.06, 0.09, 0)),
		_p(graphite, ShapeKit.box(Vector3(0.08, 0.18, 0.1), 0.02, 0.008), Vector3(-0.06, 0.09, 0)),
		_p(orange, ShapeKit.box(Vector3(0.26, 0.2, 0.16), 0.03, 0.01), Vector3(0, 0.28, 0)),
		_p(_c("2fd25a", 0.3, 0.7), ShapeKit.cylinder(0.032, 0.032, 0.02, 14), Vector3(0, 0.29, 0.085), _tilt(Vector3.RIGHT, PI / 2.0), 0.0),
		_p(graphite, ShapeKit.box(Vector3(0.1, 0.1, 0.12), 0.02, 0.008), Vector3(0.18, 0.34, 0)),
		_p(graphite, ShapeKit.box(Vector3(0.1, 0.1, 0.12), 0.02, 0.008), Vector3(-0.18, 0.34, 0)),
		_p(orange, ShapeKit.box(Vector3(0.06, 0.16, 0.06), 0.02, 0.008), Vector3(0.18, 0.22, 0)),
		_p(orange, ShapeKit.box(Vector3(0.06, 0.16, 0.06), 0.02, 0.008), Vector3(-0.18, 0.22, 0)),
	]
	var head := [
		_p(orange, ShapeKit.box(Vector3(0.12, 0.1, 0.12), 0.03, 0.008), Vector3(0, 0.05, 0)),
		_p(_c("2fd25a", 0.3, 0.8), ShapeKit.box(Vector3(0.09, 0.025, 0.02), 0.005, 0.002), Vector3(0, 0.06, 0.06), Basis.IDENTITY, 0.0),
		_p(graphite, ShapeKit.cylinder(0.008, 0.008, 0.06, 6), Vector3(0, 0.13, 0.0)),
		_p(_c("2fd25a", 0.3, 0.7), ShapeKit.sphere(0.02, -1.0, 10), Vector3(0, 0.17, 0.0)),
	]
	return {"parts": body, "anims": [{"at": Vector3(0, 0.38, 0), "parts": head, "anim": {"kind": "turn", "amount": 0.6, "speed": 0.8}}]}


static func _kaiju_plush() -> Dictionary:
	var purple := _c("8a5cff", 0.2)
	var body := [
		_p(purple, ShapeKit.sphere(0.17, 0.3, 18), Vector3(0, 0.16, 0)),
		_p(_c("ffd1ea", 0.2), ShapeKit.sphere(0.11, 0.2, 14), Vector3(0, 0.15, 0.08)),
		_p(purple, ShapeKit.sphere(0.12, -1.0, 16), Vector3(0, 0.36, 0.02)),
		_p(_c("fff4dc", 0.3), ShapeKit.cone(0.03, 0.09, 8), Vector3(0.07, 0.47, 0.0), _tilt(Vector3.BACK, -0.4)),
		_p(_c("fff4dc", 0.3), ShapeKit.cone(0.03, 0.09, 8), Vector3(-0.07, 0.47, 0.0), _tilt(Vector3.BACK, 0.4)),
		_p("1d1736", ShapeKit.sphere(0.02, -1.0, 8), Vector3(0.04, 0.38, 0.11), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.sphere(0.02, -1.0, 8), Vector3(-0.04, 0.38, 0.11), Basis.IDENTITY, 0.0),
		_p(purple, ShapeKit.capsule(0.035, 0.1, 8), Vector3(0.15, 0.22, 0.04), _tilt(Vector3.BACK, -0.9)),
		_p(purple, ShapeKit.capsule(0.035, 0.1, 8), Vector3(-0.15, 0.22, 0.04), _tilt(Vector3.BACK, 0.9)),
		_p(purple, ShapeKit.cone(0.06, 0.16, 8), Vector3(0, 0.1, -0.18), _tilt(Vector3.RIGHT, -1.2)),
	]
	return {"parts": [], "anims": [{"parts": body, "anim": {"kind": "rock", "amount": 0.09, "speed": 1.6}}]}


static func _ringed_planet() -> Dictionary:
	var stand := [
		_p("2a2d40", ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0)),
		_p("8a94a6", ShapeKit.cylinder(0.015, 0.015, 0.3, 8), Vector3(0, 0.2, 0)),
	]
	var planet := [
		_p(_c("ffb04a", 0.5), ShapeKit.sphere(0.13, -1.0, 20), Vector3.ZERO),
		_p(_c("e8541c", 0.4), ShapeKit.torus(0.128, 0.134, 20, 3), Vector3(0, 0.04, 0), Basis.IDENTITY, 0.0),
		_p(_c("c8d8ff", 0.6), ShapeKit.torus(0.17, 0.24, 28, 6), Vector3.ZERO, _tilt(Vector3.BACK, 0.4) * Basis().scaled(Vector3(1, 0.3, 1)), 0.006),
	]
	return {"parts": stand, "anims": [{"at": Vector3(0, 0.46, 0), "parts": planet, "anim": {"kind": "spin", "speed": 0.7}}]}


static func _boombox() -> Dictionary:
	var parts := [
		_p(_c("2a1048", 0.5), ShapeKit.box(Vector3(0.44, 0.24, 0.14), 0.03, 0.01), Vector3(0, 0.12, 0)),
		_p(_c("c9d2de", 0.8), ShapeKit.cylinder(0.008, 0.008, 0.3, 6), Vector3(0, 0.3, 0), _tilt(Vector3.BACK, PI / 2.0)),
		_p(_c("c9d2de", 0.8), ShapeKit.cylinder(0.008, 0.008, 0.06, 6), Vector3(0.15, 0.27, 0)),
		_p(_c("c9d2de", 0.8), ShapeKit.cylinder(0.008, 0.008, 0.06, 6), Vector3(-0.15, 0.27, 0)),
		_p(_c("3ad6ff", 0.4, 1.2), ShapeKit.box(Vector3(0.1, 0.05, 0.02), 0.01, 0.004), Vector3(0, 0.18, 0.07), Basis.IDENTITY, 0.0),
	]
	var speakers := []
	for side: float in [-1.0, 1.0]:
		speakers.append(_p(_c("1d1736", 0.3), ShapeKit.cylinder(0.075, 0.075, 0.02, 18), Vector3(side * 0.13, 0.0, 0.0), _tilt(Vector3.RIGHT, PI / 2.0)))
		speakers.append(_p(_c("ff4fa8", 0.4, 1.6), ShapeKit.torus(0.06, 0.075, 18, 4), Vector3(side * 0.13, 0.0, 0.01), _tilt(Vector3.RIGHT, PI / 2.0), 0.0))
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.1, 0.07), "parts": speakers, "anim": {"kind": "pulse", "amount": 0.06, "speed": 8.0}}]}


static func _arcade_cabinet() -> Dictionary:
	var shell := _c("2f3fbf", 0.4)
	var parts := [
		_p(shell, ShapeKit.box(Vector3(0.26, 0.6, 0.24), 0.02, 0.008), Vector3(0, 0.3, 0)),
		_p(_c("1d1736", 0.3), ShapeKit.box(Vector3(0.2, 0.16, 0.02), 0.01, 0.004), Vector3(0, 0.44, 0.12)),
		_p(_c("4dffb0", 0.3, 1.6), ShapeKit.box(Vector3(0.16, 0.12, 0.02), 0.01, 0.004), Vector3(0, 0.44, 0.125), Basis.IDENTITY, 0.0),
		_p(shell, ShapeKit.box(Vector3(0.26, 0.04, 0.12), 0.01, 0.005), Vector3(0, 0.3, 0.16), _tilt(Vector3.RIGHT, 0.3)),
		_p(_c("ff4d6d", 0.5), ShapeKit.sphere(0.022, -1.0, 8), Vector3(-0.06, 0.34, 0.18), Basis.IDENTITY, 0.006),
		_p("1d1736", ShapeKit.cylinder(0.006, 0.006, 0.05, 6), Vector3(-0.06, 0.32, 0.18), Basis.IDENTITY, 0.0),
		_p(_c("ffd23f", 0.5), ShapeKit.cylinder(0.018, 0.018, 0.012, 10), Vector3(0.04, 0.33, 0.18), Basis.IDENTITY, 0.0),
		_p(_c("4dffb0", 0.5), ShapeKit.cylinder(0.018, 0.018, 0.012, 10), Vector3(0.09, 0.33, 0.17), Basis.IDENTITY, 0.0),
		_p(_c("ffd23f", 0.4, 1.0), ShapeKit.box(Vector3(0.26, 0.06, 0.04), 0.01, 0.004), Vector3(0, 0.62, 0.1)),
	]
	return {"parts": parts}


static func _cowboy_hat() -> Dictionary:
	var post := [
		_p("6b3e22", ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0)),
		_p("8a5a2a", ShapeKit.cylinder(0.02, 0.025, 0.5, 8), Vector3(0, 0.28, 0)),
	]
	var brown := _c("a8643a", 0.3)
	var hat := [
		_p(brown, ShapeKit.cylinder(0.2, 0.2, 0.02, 24), Vector3.ZERO, _tilt(Vector3.BACK, 0.12)),
		_p(brown, ShapeKit.cylinder(0.09, 0.11, 0.12, 18), Vector3(0, 0.07, 0)),
		_p(_c("4a2410", 0.3), ShapeKit.cylinder(0.112, 0.112, 0.025, 18), Vector3(0, 0.025, 0), Basis.IDENTITY, 0.0),
		_p(_c("ffcf3f", 0.9), ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.035, 0.015), 0.01, 0.002), Vector3(0, 0.04, 0.113), Basis.IDENTITY, 0.0),
	]
	return {"parts": post, "anims": [{"at": Vector3(0, 0.55, 0), "parts": hat, "anim": {"kind": "sway", "amount": 0.05, "speed": 1.3}}]}


static func _mini_airship() -> Dictionary:
	var stand := [
		_p("4a4048", ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0)),
		_p(_c("d8a03a", 0.8), ShapeKit.cylinder(0.012, 0.012, 0.46, 8), Vector3(0, 0.26, 0)),
	]
	var brass := _c("d8a03a", 0.8)
	var ship := [
		_p(_c("c8a070", 0.3), ShapeKit.sphere(0.1, 0.38, 18), Vector3.ZERO, _tilt(Vector3.BACK, PI / 2.0)),
		_p(brass, ShapeKit.torus(0.088, 0.1, 18, 4), Vector3(0.08, 0, 0), _tilt(Vector3.BACK, PI / 2.0), 0.0),
		_p(brass, ShapeKit.torus(0.088, 0.1, 18, 4), Vector3(-0.08, 0, 0), _tilt(Vector3.BACK, PI / 2.0), 0.0),
		_p(_c("6b3e22", 0.3), ShapeKit.box(Vector3(0.14, 0.05, 0.07), 0.015, 0.006), Vector3(0, -0.12, 0)),
		_p(_c("c8743a", 0.5), ShapeKit.prism(PackedVector2Array([Vector2(0, 0), Vector2(-0.08, 0.07), Vector2(-0.08, -0.07)]), 0.012, 0.003), Vector3(-0.17, 0, 0)),
		_p(brass, ShapeKit.cylinder(0.008, 0.008, 0.05, 6), Vector3(0, 0.12, 0), Basis.IDENTITY, 0.0),
		_p(brass, ShapeKit.box(Vector3(0.16, 0.012, 0.03), 0.005, 0.002), Vector3(0, 0.15, 0), _tilt(Vector3.UP, 0.6), 0.008),
		_p(brass, ShapeKit.box(Vector3(0.16, 0.012, 0.03), 0.005, 0.002), Vector3(0, 0.15, 0), _tilt(Vector3.UP, -0.9), 0.008),
	]
	return {"parts": stand, "anims": [{"at": Vector3(0, 0.6, 0), "parts": ship, "anim": {"kind": "rock", "amount": 0.06, "speed": 1.2}}]}


static func _rune_stone() -> Dictionary:
	var stone := _c("8a909a", 0.1)
	var parts := [
		_p("6a7488", ShapeKit.sphere(0.2, 0.08, 16), Vector3(0, 0.02, 0)),
		_p(stone, ShapeKit.box(Vector3(0.22, 0.5, 0.1), 0.06, 0.02), Vector3(0, 0.27, 0)),
	]
	var glow := _c("7fd6ff", 0.2, 2.0)
	var runes := [
		_p(glow, ShapeKit.box(Vector3(0.015, 0.22, 0.01), 0.004, 0.001), Vector3(-0.02, 0.0, 0), Basis.IDENTITY, 0.0),
		_p(glow, ShapeKit.box(Vector3(0.015, 0.1, 0.01), 0.004, 0.001), Vector3(0.025, 0.05, 0), _tilt(Vector3.BACK, -0.7), 0.0),
		_p(glow, ShapeKit.box(Vector3(0.015, 0.1, 0.01), 0.004, 0.001), Vector3(0.025, -0.04, 0), _tilt(Vector3.BACK, -0.7), 0.0),
	]
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.3, 0.052), "parts": runes, "anim": {"kind": "pulse", "amount": 0.08, "speed": 2.0}}]}


static func _cat_statue() -> Dictionary:
	var black := _c("2a2d40", 0.7)
	var gold := _c("ffcf3f", 0.9)
	var parts := [
		_p(gold, ShapeKit.box(Vector3(0.24, 0.06, 0.24), 0.02, 0.008), Vector3(0, 0.03, 0)),
		_p(black, ShapeKit.sphere(0.1, 0.26, 16), Vector3(0, 0.18, 0)),
		_p(black, ShapeKit.sphere(0.07, -1.0, 14), Vector3(0, 0.36, 0.02)),
		_p(black, ShapeKit.cone(0.03, 0.09, 6), Vector3(0.04, 0.45, 0.01)),
		_p(black, ShapeKit.cone(0.03, 0.09, 6), Vector3(-0.04, 0.45, 0.01)),
		_p(gold, ShapeKit.torus(0.06, 0.08, 16, 4), Vector3(0, 0.29, 0.01)),
		_p(_c("1f6bd6", 0.6), ShapeKit.sphere(0.018, -1.0, 8), Vector3(0, 0.28, 0.08), Basis.IDENTITY, 0.0),
		_p(black, ShapeKit.capsule(0.02, 0.18, 6), Vector3(0.09, 0.1, -0.06), _tilt(Vector3.RIGHT, 1.3), 0.008),
		_p(_c("ffcf3f", 0.5, 1.2), ShapeKit.sphere(0.012, -1.0, 6), Vector3(0.025, 0.37, 0.085), Basis.IDENTITY, 0.0),
		_p(_c("ffcf3f", 0.5, 1.2), ShapeKit.sphere(0.012, -1.0, 6), Vector3(-0.025, 0.37, 0.085), Basis.IDENTITY, 0.0),
	]
	return {"parts": parts}


static func _amphora() -> Dictionary:
	var profile := PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.06, 0.04), Vector2(0.14, 0.14), Vector2(0.16, 0.24),
		Vector2(0.12, 0.36), Vector2(0.06, 0.42), Vector2(0.05, 0.5), Vector2(0.07, 0.53)])
	var clay := _c("d8743a", 0.3)
	var parts := [
		_p(clay, ShapeKit.lathe(profile, 24), Vector3.ZERO),
		_p("1d1736", ShapeKit.torus(0.15, 0.162, 24, 3), Vector3(0, 0.2, 0), Basis.IDENTITY, 0.0),
		_p("1d1736", ShapeKit.torus(0.14, 0.152, 24, 3), Vector3(0, 0.28, 0), Basis.IDENTITY, 0.0),
		_p(clay, ShapeKit.torus(0.03, 0.045, 10, 4), Vector3(0.09, 0.43, 0), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p(clay, ShapeKit.torus(0.03, 0.045, 10, 4), Vector3(-0.09, 0.43, 0), _tilt(Vector3.RIGHT, PI / 2.0)),
		_p(_c("6aa84a", 0.3), ShapeKit.torus(0.06, 0.075, 14, 4), Vector3(0, 0.52, 0), Basis.IDENTITY, 0.006),
	]
	return {"parts": parts}


static func _kapre_tree() -> Dictionary:
	var bark := _c("6b5a3a", 0.1)
	var parts := [
		_p(bark, ShapeKit.cylinder(0.08, 0.14, 0.5, 10), Vector3(0, 0.25, 0)),
		_p(bark, ShapeKit.cylinder(0.02, 0.05, 0.22, 6), Vector3(0.1, 0.06, 0.05), _tilt(Vector3.BACK, -1.1)),
		_p(bark, ShapeKit.cylinder(0.02, 0.05, 0.22, 6), Vector3(-0.1, 0.06, -0.04), _tilt(Vector3.BACK, 1.1)),
		_p("1d1736", ShapeKit.sphere(0.06, 0.1, 12), Vector3(0, 0.28, 0.07), Basis.IDENTITY, 0.0),
		_p(_c("2f6a3a", 0.1), ShapeKit.sphere(0.26, 0.3, 18), Vector3(0, 0.62, 0)),
		_p(_c("3f8a4a", 0.1), ShapeKit.sphere(0.16, 0.2, 14), Vector3(0.14, 0.72, 0.05)),
	]
	var eyes := [
		_p(_c("ffd23f", 0.2, 2.4), ShapeKit.sphere(0.016, -1.0, 8), Vector3(0.025, 0.0, 0), Basis.IDENTITY, 0.0),
		_p(_c("ffd23f", 0.2, 2.4), ShapeKit.sphere(0.016, -1.0, 8), Vector3(-0.025, 0.0, 0), Basis.IDENTITY, 0.0),
	]
	return {"parts": parts, "anims": [{"at": Vector3(0, 0.29, 0.12), "parts": eyes, "anim": {"kind": "flicker", "amount": 0.4, "speed": 3.0}}]}


static func _tikbalang() -> Dictionary:
	var hide := _c("6b4a2a", 0.2)
	var body := [
		_p(hide, ShapeKit.capsule(0.06, 0.34, 10), Vector3(0, 0.2, 0)),
		_p(hide, ShapeKit.capsule(0.025, 0.2, 6), Vector3(0.08, 0.24, 0.02), _tilt(Vector3.BACK, -0.5)),
		_p(hide, ShapeKit.capsule(0.025, 0.2, 6), Vector3(-0.08, 0.24, 0.02), _tilt(Vector3.BACK, 0.5)),
		_p(_c("1d1736", 0.2), ShapeKit.capsule(0.02, 0.06, 6), Vector3(0, 0.38, -0.03), Basis.IDENTITY, 0.0),
	]
	var head := [
		_p(hide, ShapeKit.capsule(0.05, 0.18, 10), Vector3(0, 0.02, 0.05), _tilt(Vector3.RIGHT, 1.2)),
		_p(hide, ShapeKit.cone(0.02, 0.06, 6), Vector3(0.03, 0.09, -0.01)),
		_p(hide, ShapeKit.cone(0.02, 0.06, 6), Vector3(-0.03, 0.09, -0.01)),
		_p(_c("1d1736", 0.2), ShapeKit.box(Vector3(0.02, 0.1, 0.1), 0.005, 0.002), Vector3(0, 0.07, -0.04), _tilt(Vector3.RIGHT, 0.3)),
		_p(_c("ffd23f", 0.2, 1.8), ShapeKit.sphere(0.012, -1.0, 6), Vector3(0.035, 0.04, 0.07), Basis.IDENTITY, 0.0),
		_p(_c("ffd23f", 0.2, 1.8), ShapeKit.sphere(0.012, -1.0, 6), Vector3(-0.035, 0.04, 0.07), Basis.IDENTITY, 0.0),
	]
	return {"parts": [_p("3a6a32", ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0))] + body,
		"anims": [{"at": Vector3(0, 0.42, 0.0), "parts": head, "anim": {"kind": "nod", "amount": 0.15, "speed": 1.6}}]}


static func _speech_bubble() -> Dictionary:
	var stand := [
		_p("1d1736", ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0)),
		_p("1d1736", ShapeKit.cylinder(0.015, 0.015, 0.3, 8), Vector3(0, 0.2, 0)),
	]
	var burst := [
		_p(_c("ff5a3a", 0.3), ShapeKit.prism(InsigniaFactory.star_polygon(12, 0.24, 0.16), 0.04, 0.01), Vector3.ZERO),
		_p(_c("fff36b", 0.3), ShapeKit.prism(InsigniaFactory.star_polygon(12, 0.17, 0.12), 0.05, 0.01), Vector3(0, 0, 0.005), Basis.IDENTITY, 0.0),
		_p(_c("3d8bff", 0.3), ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.08, 0.035), 0.06, 0.008), Vector3(0, 0, 0.01), Basis.IDENTITY, 0.0),
	]
	return {"parts": stand, "anims": [{"at": Vector3(0, 0.55, 0), "parts": burst, "anim": {"kind": "pulse", "amount": 0.08, "speed": 4.0}}]}


static func _zombie_hand() -> Dictionary:
	var green := _c("7aa83a", 0.2)
	var mound := [_p("5a4a2e", ShapeKit.sphere(0.2, 0.12, 16), Vector3(0, 0.02, 0)), _p("3a3a2a", ShapeKit.box(Vector3(0.06, 0.04, 0.04), 0.01, 0.005), Vector3(0.12, 0.05, 0.06))]
	var hand := [
		_p(green, ShapeKit.cylinder(0.04, 0.05, 0.2, 8), Vector3(0, 0.1, 0)),
		_p(_c("6a4a3a", 0.2), ShapeKit.cylinder(0.055, 0.055, 0.05, 8), Vector3(0, 0.04, 0)),
		_p(green, ShapeKit.box(Vector3(0.12, 0.12, 0.05), 0.02, 0.008), Vector3(0, 0.25, 0)),
		_p(green, ShapeKit.capsule(0.018, 0.09, 6), Vector3(-0.04, 0.35, 0)),
		_p(green, ShapeKit.capsule(0.018, 0.1, 6), Vector3(0.0, 0.36, 0)),
		_p(green, ShapeKit.capsule(0.018, 0.09, 6), Vector3(0.04, 0.35, 0)),
		_p(green, ShapeKit.capsule(0.018, 0.08, 6), Vector3(0.075, 0.28, 0), _tilt(Vector3.BACK, -0.8)),
	]
	return {"parts": mound, "anims": [{"at": Vector3(0, 0.05, 0), "parts": hand, "anim": {"kind": "sway", "amount": 0.25, "speed": 2.6}}]}


static func _magic_wand() -> Dictionary:
	var stand := [
		_p(_c("c9a8ff", 0.4), ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0)),
		_p(_c("ffffff", 0.3, 0.6, 0.5), ShapeKit.cylinder(0.1, 0.1, 0.01, 18), Vector3(0, 0.07, 0), Basis.IDENTITY, 0.0),
	]
	var wand := [
		_p(_c("ffffff", 0.6), ShapeKit.cylinder(0.012, 0.016, 0.34, 8), Vector3(0, 0.0, 0)),
		_p(_c("ff8ec0", 0.4, 1.6), ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.08, 0.035), 0.03, 0.006), Vector3(0, 0.2, 0)),
		_p(_c("b84dff", 0.4), ShapeKit.torus(0.014, 0.026, 10, 4), Vector3(0, -0.1, 0)),
	]
	return {"parts": stand, "anims": [{"at": Vector3(0, 0.36, 0), "parts": wand, "anim": {"kind": "spin", "speed": 1.2}}]}


static func _light_stick() -> Dictionary:
	var stick := [
		_p("1d1736", ShapeKit.cylinder(0.03, 0.035, 0.2, 10), Vector3(0, 0.1, 0)),
		_p(_c("c9d2de", 0.8), ShapeKit.torus(0.03, 0.045, 12, 4), Vector3(0, 0.21, 0)),
		_p(_c("b84dff", 0.2, 2.2, 0.85), ShapeKit.sphere(0.08, 0.16, 16), Vector3(0, 0.29, 0), Basis.IDENTITY, 0.0),
		_p(_c("ffffff", 0.2, 2.4), ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.035, 0.015), 0.02, 0.004), Vector3(0, 0.29, 0.0), Basis.IDENTITY, 0.0),
	]
	return {"parts": [_p("2a2350", ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0))],
		"anims": [{"at": Vector3(0, 0.06, 0), "parts": stick, "anim": {"kind": "sway", "amount": 0.28, "speed": 3.0}}]}


static func _spray_can() -> Dictionary:
	var parts := [
		_p(_c("ff3bd6", 0.6), ShapeKit.cylinder(0.08, 0.08, 0.3, 18), Vector3(0, 0.15, 0)),
		_p(_c("c9d2de", 0.8), ShapeKit.cylinder(0.05, 0.08, 0.06, 18), Vector3(0, 0.33, 0)),
		_p(_c("1d1736", 0.4), ShapeKit.cylinder(0.02, 0.02, 0.04, 10), Vector3(0, 0.38, 0)),
		_p(_c("4dffb0", 0.4), ShapeKit.cylinder(0.083, 0.083, 0.06, 18), Vector3(0, 0.16, 0), Basis.IDENTITY, 0.0),
		_p(_c("ff3bd6", 0.6), ShapeKit.sphere(0.06, 0.03, 12), Vector3(0.14, 0.01, 0.05), Basis.IDENTITY, 0.0),
	]
	return {"parts": parts}


static func _skateboard_stand() -> Dictionary:
	var board := [
		_p(_c("ff6a1a", 0.4), ShapeKit.box(Vector3(0.12, 0.02, 0.44), 0.05, 0.008), Vector3(0, 0.0, 0)),
		_p(_c("3ad6ff", 0.4), ShapeKit.box(Vector3(0.08, 0.022, 0.18), 0.03, 0.004), Vector3(0, 0.0, 0), Basis.IDENTITY, 0.0),
		_p("f4f4f4", ShapeKit.cylinder(0.025, 0.025, 0.03, 10), Vector3(0.05, -0.03, 0.15), _tilt(Vector3.BACK, PI / 2.0)),
		_p("f4f4f4", ShapeKit.cylinder(0.025, 0.025, 0.03, 10), Vector3(-0.05, -0.03, 0.15), _tilt(Vector3.BACK, PI / 2.0)),
		_p("f4f4f4", ShapeKit.cylinder(0.025, 0.025, 0.03, 10), Vector3(0.05, -0.03, -0.15), _tilt(Vector3.BACK, PI / 2.0)),
		_p("f4f4f4", ShapeKit.cylinder(0.025, 0.025, 0.03, 10), Vector3(-0.05, -0.03, -0.15), _tilt(Vector3.BACK, PI / 2.0)),
	]
	var stand := [
		_p("8a8f9a", ShapeKit.cylinder(0.12, 0.15, 0.06, 18), Vector3(0, 0.03, 0)),
		_p("8a8f9a", ShapeKit.cylinder(0.015, 0.015, 0.22, 8), Vector3(0, 0.16, 0)),
	]
	return {"parts": stand, "anims": [{"at": Vector3(0, 0.3, 0), "parts": board, "anim": {"kind": "nod", "amount": 0.3, "speed": 1.8}}]}


static func _castle_tower() -> Dictionary:
	var stone := _c("c4c9d6", 0.1)
	var parts := [
		_p(stone, ShapeKit.cylinder(0.12, 0.14, 0.42, 16), Vector3(0, 0.21, 0)),
		_p("5a6070", ShapeKit.box(Vector3(0.06, 0.1, 0.02), 0.01, 0.004), Vector3(0, 0.08, 0.135), Basis.IDENTITY, 0.0),
		_p(_c("ffd58a", 0.2, 1.6), ShapeKit.box(Vector3(0.04, 0.06, 0.02), 0.01, 0.004), Vector3(0, 0.3, 0.125), Basis.IDENTITY, 0.0),
		_p(_c("2f4fae", 0.3), ShapeKit.cone(0.16, 0.24, 16), Vector3(0, 0.54, 0)),
		_p("8a5a2a", ShapeKit.cylinder(0.008, 0.008, 0.18, 6), Vector3(0, 0.74, 0), Basis.IDENTITY, 0.0),
	]
	var pennant := [_p(_c("c8342d", 0.2), ShapeKit.prism(PackedVector2Array([Vector2(0, 0.04), Vector2(0.14, 0.0), Vector2(0, -0.04)]), 0.01, 0.002), Vector3(0, 0, 0))]
	return {"parts": parts, "anims": [{"at": Vector3(0.005, 0.8, 0), "parts": pennant, "anim": {"kind": "sway", "amount": 0.2, "speed": 3.0}}]}
