class_name CosmeticLibrary
extends RefCounted
## Client-side definitions of the material cosmetics: chip designs (piece skins), board themes and
## territories (how each player's half of the board looks), in the game's cel-shaded toy style.
## Every look is a set of toon StandardMaterial3Ds (hard light bands, toon highlights, rim light,
## optional procedural patterns) plus flat ink-outline materials, so swapping is just reassigning
## materials. Materials are cached and shared between all pieces and tiles.
##
## Every catalog entry carries shop info: {name, rarity, swatch: [Color], desc}. Auras, move trails
## and kill effects live in core/cosmetics/ (AuraFX, TrailFX, KillFX); icon packs in PieceIcons.

const DEFAULT_BOARD := "board_mahogany"
const DEFAULT_PIECES := "pieces_classic_wood"
const DEFAULT_TERRITORY := "default"
const INK := Color("1d1736")  ## Outline colour: a deep plum reads softer than black.

## frame: outer platform; bed: the grid lines between tiles; divider: the centre line;
## glow: emission on bed/divider; tile_pattern / pattern_glow: optional procedural tile texture.
## Coloured patterns (LookPatterns: a jeepney panel, capiz panes, a parol...) take their colours from
## pattern_colors and may light up some of them (glow_slots, glow_energy); pattern_scale overrides
## the tiles' 0.5. frame_pattern / frame_colors / frame_scale texture the frame the same way, and
## tile_shine makes the tiles glossy.
const BOARD_THEMES := {
	"board_mahogany": {
		"name": "Mahogany Wood", "rarity": "common", "collection": "classics", "desc": "Warm toy-box wood with a sunny centre line.",
		"swatch": [Color("e0703a"), Color("ffcf8f"), Color("f4ac66"), Color("ffe066")],
		"frame": Color("e0703a"), "bed": Color("5e2a1a"), "tile_a": Color("ffcf8f"), "tile_b": Color("f4ac66"),
		"divider": Color("ffe066"), "glow": 0.0,
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_marble_slate": {
		"name": "Marble Slate", "rarity": "rare", "collection": "classics", "desc": "Cool veined marble on a periwinkle frame.",
		"swatch": [Color("7f8fd6"), Color("f4f5ff"), Color("cdd5f3"), Color("ff8fbf")],
		"frame": Color("7f8fd6"), "bed": Color("454f8f"), "tile_a": Color("f4f5ff"), "tile_b": Color("cdd5f3"),
		"divider": Color("ff8fbf"), "glow": 0.0, "tile_pattern": "veins",
		"sky_top": Color("6aa8ff"), "sky_horizon": Color("e3f4ff"), "ambient": Color("d0d6f4"),
	},
	"board_military_steel": {
		"name": "Tactical Military Steel", "rarity": "rare", "collection": "giant_robots", "desc": "Field-green plating with hazard-yellow centre.",
		"swatch": [Color("5f8a52"), Color("b9d38f"), Color("a3c27b"), Color("ffd23f")],
		"frame": Color("5f8a52"), "bed": Color("2c3b27"), "tile_a": Color("b9d38f"), "tile_b": Color("a3c27b"),
		"divider": Color("ffd23f"), "glow": 0.0, "tile_pattern": "panel",
		"sky_top": Color("2f9bff"), "sky_horizon": Color("fff1c9"), "ambient": Color("d3d9e2"),
	},
	"board_cyber_neon": {
		"name": "Cyberpunk Neon Grid", "rarity": "epic", "collection": "cyber_neon", "desc": "Midnight tiles with glowing cyan grid lines.",
		"swatch": [Color("3a2a86"), Color("221c55"), Color("22f2ff"), Color("ff3dd0")],
		"frame": Color("3a2a86"), "bed": Color("22f2ff"), "tile_a": Color("221c55"), "tile_b": Color("2b2366"),
		"divider": Color("ff3dd0"), "glow": 2.6,
		"sky_top": Color("120b3a"), "sky_horizon": Color("a53bd6"), "ambient": Color("a59cec"),
	},
	"board_obsidian": {
		"name": "Obsidian Altar", "rarity": "epic", "collection": "lava_fire", "desc": "Black volcanic glass with violet light in the seams.",
		"swatch": [Color("2a2236"), Color("1f1a2b"), Color("8b5cff"), Color("ff5cd6")],
		"frame": Color("2a2236"), "bed": Color("8b5cff"), "tile_a": Color("2c2540"), "tile_b": Color("221d33"),
		"divider": Color("ff5cd6"), "glow": 1.8, "tile_pattern": "veins",
	},
	"board_jade_temple": {
		"name": "Jade Temple", "rarity": "epic", "collection": "royal_gold", "desc": "Carved jade tiles, gold inlay, red lacquer frame.",
		"swatch": [Color("b8342d"), Color("9fe0bf"), Color("7fcfa8"), Color("d9a441")],
		"frame": Color("b8342d"), "bed": Color("d9a441"), "tile_a": Color("a6e6c6"), "tile_b": Color("84d1ac"),
		"divider": Color("ffe066"), "glow": 0.0, "tile_pattern": "veins",
	},
	"board_ice": {
		"name": "Glacier Ice", "rarity": "rare", "collection": "ice_snow", "desc": "Frosted ice slabs with a cold blue shimmer.",
		"swatch": [Color("bfe9ff"), Color("f2fbff"), Color("d6f1ff"), Color("5fb8e6")],
		"frame": Color("a9dcf7"), "bed": Color("5fb8e6"), "tile_a": Color("f2fbff"), "tile_b": Color("d6f1ff"),
		"divider": Color("ffffff"), "glow": 0.8, "tile_pattern": "veins",
	},
	"board_royal_gold": {
		"name": "Royal Gold", "rarity": "epic", "collection": "fantasy_kingdom", "desc": "Ivory and gold squares on a crimson velvet frame.",
		"swatch": [Color("7a1f3d"), Color("fff1d0"), Color("f2d68f"), Color("e0a520")],
		"frame": Color("8a2245"), "bed": Color("e0a520"), "tile_a": Color("fff1d0"), "tile_b": Color("f2d68f"),
		"divider": Color("ffd23f"), "glow": 0.0, "tile_pattern": "dapple",
	},
	"board_wooden_dojo": {
		"name": "Wooden Dojo", "rarity": "common", "collection": "samurai_ronin", "desc": "Woven tatami mats framed in dark cedar.",
		"swatch": [Color("6b3e22"), Color("e8d39a"), Color("d9c07e"), Color("c8342d")],
		"frame": Color("6b3e22"), "bed": Color("3a2414"), "tile_a": Color("ecd8a0"), "tile_b": Color("dcc382"),
		"divider": Color("d23a2f"), "glow": 0.0, "tile_pattern": "weave",
	},
	"board_scifi_panel": {
		"name": "Starship Deck", "rarity": "rare", "collection": "space_opera", "desc": "Riveted hull panels with orange running lights.",
		"swatch": [Color("4a5566"), Color("c7d0db"), Color("ff8a1f"), Color("2ef6ff")],
		"frame": Color("4a5566"), "bed": Color("ff8a1f"), "tile_a": Color("c7d0db"), "tile_b": Color("b3bdc9"),
		"divider": Color("2ef6ff"), "glow": 1.6, "tile_pattern": "panel",
	},
	"board_candy": {
		"name": "Sweet Squares", "rarity": "common", "collection": "cute_candy", "desc": "Bubblegum and mint squares, lemon centre stripe.",
		"swatch": [Color("ff7ab6"), Color("ffd1ea"), Color("c9f5e8"), Color("ffe14d")],
		"frame": Color("ff7ab6"), "bed": Color("ffffff"), "tile_a": Color("ffd6ec"), "tile_b": Color("c9f5e8"),
		"divider": Color("ffe14d"), "glow": 0.0,
	},
	"board_coral_reef": {
		"name": "Coral Reef", "rarity": "rare", "collection": "ocean_water", "desc": "Lagoon-blue tiles rippling around a coral frame.",
		"swatch": [Color("ff7f6b"), Color("7fe0d6"), Color("5cc9c0"), Color("1f6f8b")],
		"frame": Color("ff7f6b"), "bed": Color("1f6f8b"), "tile_a": Color("86e3d9"), "tile_b": Color("62cdc3"),
		"divider": Color("ffd6a5"), "glow": 0.0, "tile_pattern": "waves",
	},
	"board_lava_forge": {
		"name": "Lava Forge", "rarity": "legendary", "collection": "lava_fire", "desc": "Cracked basalt with molten light in every seam.",
		"swatch": [Color("2b2121"), Color("3a2f2e"), Color("ff5a1f"), Color("ffb020")],
		"frame": Color("2b2121"), "bed": Color("ff5a1f"), "tile_a": Color("3d3130"), "tile_b": Color("302625"),
		"divider": Color("ffb020"), "glow": 2.2, "tile_pattern": "cracks", "pattern_glow": Color("ff6a1a"),
	},
	"board_pumpkin_patch": {
		"name": "Pumpkin Patch", "rarity": "rare", "season": "halloween", "desc": "Pumpkin-orange frame on a midnight bed.",
		"swatch": [Color("ff7a12"), Color("ffd8a8"), Color("f4a85e"), Color("8b5cf6")],
		"frame": Color("ff7a12"), "bed": Color("2b1740"), "tile_a": Color("ffd8a8"), "tile_b": Color("f4a85e"),
		"divider": Color("8b5cf6"), "glow": 0.6, "tile_pattern": "dapple",
		"sky_top": Color("2a1d3e"), "sky_horizon": Color("ff9a5a"), "ambient": Color("e0c8f0"),
	},
	"board_candy_cane": {
		"name": "Candy Cane Lane", "rarity": "rare", "season": "christmas", "desc": "Red and white stripes with an evergreen centre line.",
		"swatch": [Color("d62f3a"), Color("fff6f6"), Color("ffdede"), Color("2f8f4e")],
		"frame": Color("d62f3a"), "bed": Color("7a1520"), "tile_a": Color("fff6f6"), "tile_b": Color("ffdede"),
		"divider": Color("2f8f4e"), "glow": 0.0, "tile_pattern": "candy",
		"sky_top": Color("6f9fe0"), "sky_horizon": Color("fff0f0"), "ambient": Color("f0e0e8"),
	},
	"board_midnight_gold": {
		"name": "Midnight Gold", "rarity": "epic", "season": "new_year", "desc": "Midnight-blue tiles flecked with gold, ready for the countdown.",
		"swatch": [Color("1d1736"), Color("2a2848"), Color("222040"), Color("ffcf3f")],
		"frame": Color("1d1736"), "bed": Color("0d0a18"), "tile_a": Color("2c2a4c"), "tile_b": Color("232144"),
		"divider": Color("ffcf3f"), "glow": 1.2, "tile_pattern": "specks", "pattern_glow": Color("ffd86a"),
		"sky_top": Color("0d0a2a"), "sky_horizon": Color("4a3a8a"), "ambient": Color("c8c0f0"),
	},
	"board_sweetheart": {
		"name": "Sweetheart", "rarity": "rare", "season": "valentines", "desc": "Blush-pink tiles stamped with little hearts.",
		"swatch": [Color("ff4f7b"), Color("ffe3ec"), Color("ffc9da"), Color("ffffff")],
		"frame": Color("ff4f7b"), "bed": Color("a8244f"), "tile_a": Color("ffe3ec"), "tile_b": Color("ffc9da"),
		"divider": Color("ffffff"), "glow": 0.0, "tile_pattern": "hearts",
		"sky_top": Color("ff9ec0"), "sky_horizon": Color("fff0f5"), "ambient": Color("f4dce8"),
	},
	"board_jade_dragon": {
		"name": "Lucky Dragon", "rarity": "epic", "season": "lunar_new_year", "desc": "Lacquer red with gold dragon scales.",
		"swatch": [Color("d62828"), Color("ffe6b8"), Color("f5cf8a"), Color("ffcf3f")],
		"frame": Color("d62828"), "bed": Color("7a0f0f"), "tile_a": Color("ffe6b8"), "tile_b": Color("f5cf8a"),
		"divider": Color("ffcf3f"), "glow": 0.6, "tile_pattern": "scales",
		"sky_top": Color("ff7a5a"), "sky_horizon": Color("ffe8c8"), "ambient": Color("f4dcc8"),
	},
	"board_harvest": {
		"name": "Harvest Table", "rarity": "rare", "season": "thanksgiving", "desc": "Woven straw tiles on a warm pumpkin frame.",
		"swatch": [Color("c8641e"), Color("f5d89a"), Color("e8c078"), Color("8a4a1e")],
		"frame": Color("c8641e"), "bed": Color("5a3218"), "tile_a": Color("f5d89a"), "tile_b": Color("e8c078"),
		"divider": Color("8a4a1e"), "glow": 0.0, "tile_pattern": "weave",
		"sky_top": Color("ff9a5a"), "sky_horizon": Color("ffe8c0"), "ambient": Color("eedcc4"),
	},
	"board_seaside": {
		"name": "Seaside", "rarity": "rare", "season": "summer", "desc": "Sandy tiles, sea-blue frame and a coral centre line.",
		"swatch": [Color("12b8c4"), Color("fff2d0"), Color("f5e2b0"), Color("ff8a5a")],
		"frame": Color("12b8c4"), "bed": Color("0a6a78"), "tile_a": Color("fff2d0"), "tile_b": Color("f5e2b0"),
		"divider": Color("ff8a5a"), "glow": 0.0, "tile_pattern": "waves",
		"sky_top": Color("2fb8ff"), "sky_horizon": Color("e8fbff"), "ambient": Color("d6eef2"),
	},
	"board_kalayaan": {
		"name": "Araw ng Kalayaan", "rarity": "epic", "season": "kalayaan", "desc": "Blue frame, red grid and a golden centre line for Independence Day.",
		"swatch": [Color("0038a8"), Color("fffdf5"), Color("ce1126"), Color("fcd116")],
		"frame": Color("0038a8"), "bed": Color("ce1126"), "tile_a": Color("fffdf5"), "tile_b": Color("f2efe4"),
		"divider": Color("fcd116"), "glow": 0.4,
		"sky_top": Color("3f8cff"), "sky_horizon": Color("fff6d8"), "ambient": Color("dcdcf0"),
	},
	"board_fiesta": {
		"name": "Fiesta", "rarity": "rare", "season": "fiesta", "desc": "A woven banig mat with festive pink and green trim.",
		"swatch": [Color("ff3d7f"), Color("fff1c9"), Color("ffe0a0"), Color("27c98f")],
		"frame": Color("ff3d7f"), "bed": Color("6a1f8a"), "tile_a": Color("fff1c9"), "tile_b": Color("ffe0a0"),
		"divider": Color("27c98f"), "glow": 0.0, "tile_pattern": "weave",
		"sky_top": Color("4fb8ff"), "sky_horizon": Color("fff2d8"), "ambient": Color("eedcec"),
	},
	"board_woodblock_sea": {
		"name": "Woodblock Sea", "rarity": "epic", "collection": "great_wave", "desc": "Indigo and cream, printed with rolling waves and a red seal line.",
		"swatch": [Color("2a4a8a"), Color("f4ead2"), Color("dfe6ea"), Color("e8341c")],
		"frame": Color("2a4a8a"), "bed": Color("1d2f5a"), "tile_a": Color("f4ead2"), "tile_b": Color("dfe6ea"),
		"divider": Color("e8341c"), "glow": 0.0, "tile_pattern": "seigaiha",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_treasure_map": {
		"name": "Treasure Map", "rarity": "rare", "collection": "treasure_seas", "desc": "Old parchment with dotted routes. X marks the spot.",
		"swatch": [Color("8a5a2a"), Color("f2dfb0"), Color("e6cc94"), Color("c8342d")],
		"frame": Color("8a5a2a"), "bed": Color("4a2a14"), "tile_a": Color("f2dfb0"), "tile_b": Color("e6cc94"),
		"divider": Color("c8342d"), "glow": 0.0, "tile_pattern": "map",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_tatami_dojo": {
		"name": "Tatami Dojo", "rarity": "rare", "collection": "samurai_ronin", "desc": "Woven straw mats on a black lacquer frame.",
		"swatch": [Color("2a1a14"), Color("dcd18c"), Color("cbc078"), Color("b8282e")],
		"frame": Color("2a1a14"), "bed": Color("1a100c"), "tile_a": Color("dcd18c"), "tile_b": Color("cbc078"),
		"divider": Color("b8282e"), "glow": 0.0, "tile_pattern": "weave",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_moonlit_roof": {
		"name": "Moonlit Roof", "rarity": "rare", "collection": "ninja_clan", "desc": "Dark roof tiles under a violet moon.",
		"swatch": [Color("2a2350"), Color("504a7a"), Color("423c6a"), Color("8b5cf6")],
		"frame": Color("2a2350"), "bed": Color("120f24"), "tile_a": Color("504a7a"), "tile_b": Color("423c6a"),
		"divider": Color("8b5cf6"), "glow": 0.8, "tile_pattern": "scales",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_circuit": {
		"name": "Circuit Board", "rarity": "epic", "collection": "cyber_neon", "desc": "Glowing cyan traces on midnight panels.",
		"swatch": [Color("141a33"), Color("1b2447"), Color("141c3a"), Color("ff2bd6")],
		"frame": Color("141a33"), "bed": Color("0a0f22"), "tile_a": Color("1b2447"), "tile_b": Color("141c3a"),
		"divider": Color("ff2bd6"), "glow": 1.8, "tile_pattern": "circuit", "pattern_glow": Color("2ef6ff"),
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_hazard_hangar": {
		"name": "Hangar Plate", "rarity": "rare", "collection": "giant_robots", "desc": "Riveted steel plates with a hazard-stripe centre.",
		"swatch": [Color("4f5a74"), Color("c7d0db"), Color("aeb8c6"), Color("ffb020")],
		"frame": Color("4f5a74"), "bed": Color("2a2f40"), "tile_a": Color("c7d0db"), "tile_b": Color("aeb8c6"),
		"divider": Color("ffb020"), "glow": 0.0, "tile_pattern": "panel",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_city_block": {
		"name": "Smashed City", "rarity": "epic", "collection": "kaiju_attack", "desc": "Cracked asphalt with fire glowing through.",
		"swatch": [Color("3a3f4a"), Color("6a707e"), Color("5a6070"), Color("ffd23f")],
		"frame": Color("3a3f4a"), "bed": Color("1d2028"), "tile_a": Color("6a707e"), "tile_b": Color("5a6070"),
		"divider": Color("ffd23f"), "glow": 1.2, "tile_pattern": "cracks", "pattern_glow": Color("ff6a1a"),
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_starship_bridge": {
		"name": "Starship Bridge", "rarity": "epic", "collection": "space_opera", "desc": "Clean white deck panels lit in blue.",
		"swatch": [Color("e8eef8"), Color("f4f7fc"), Color("dfe6f2"), Color("3ad6ff")],
		"frame": Color("e8eef8"), "bed": Color("3a4a6a"), "tile_a": Color("f4f7fc"), "tile_b": Color("dfe6f2"),
		"divider": Color("3ad6ff"), "glow": 1.6, "tile_pattern": "panel",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_chrome_sunset": {
		"name": "Chrome Sunset", "rarity": "epic", "collection": "synthwave", "desc": "A violet grid glowing pink, with a sunset-orange line.",
		"swatch": [Color("ff4fa8"), Color("3a1a5a"), Color("2a1048"), Color("ffb020")],
		"frame": Color("ff4fa8"), "bed": Color("1a0b2e"), "tile_a": Color("3a1a5a"), "tile_b": Color("2a1048"),
		"divider": Color("ffb020"), "glow": 1.8, "tile_pattern": "panel_glow", "pattern_glow": Color("ff4fa8"),
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_pixel_arcade": {
		"name": "Pixel Field", "rarity": "rare", "collection": "arcade_8bit", "desc": "Chunky green pixels on an arcade-blue frame.",
		"swatch": [Color("2f3fbf"), Color("7fe08a"), Color("62c86e"), Color("ffd23f")],
		"frame": Color("2f3fbf"), "bed": Color("101a5a"), "tile_a": Color("7fe08a"), "tile_b": Color("62c86e"),
		"divider": Color("ffd23f"), "glow": 0.0, "tile_pattern": "pixel",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_saloon_floor": {
		"name": "Saloon Floor", "rarity": "rare", "collection": "wild_west", "desc": "Dusty plank floors from the frontier.",
		"swatch": [Color("8a4a1e"), Color("d8a868"), Color("c8945a"), Color("ffcf3f")],
		"frame": Color("8a4a1e"), "bed": Color("4a2410"), "tile_a": Color("d8a868"), "tile_b": Color("c8945a"),
		"divider": Color("ffcf3f"), "glow": 0.0, "tile_pattern": "planks",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_brass_gears": {
		"name": "Brass Workshop", "rarity": "epic", "collection": "steampunk", "desc": "Riveted brass plates with a verdigris line.",
		"swatch": [Color("b8862e"), Color("e8c890"), Color("d8b070"), Color("3fbfa0")],
		"frame": Color("b8862e"), "bed": Color("4a2a14"), "tile_a": Color("e8c890"), "tile_b": Color("d8b070"),
		"divider": Color("3fbfa0"), "glow": 0.0, "tile_pattern": "panel",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_runestone": {
		"name": "Runestone", "rarity": "rare", "collection": "norse_vikings", "desc": "Grey stone carved with runes that glow ice-blue.",
		"swatch": [Color("5a6070"), Color("c9cfd6"), Color("b4bcc6"), Color("7fd6ff")],
		"frame": Color("5a6070"), "bed": Color("2a2f3a"), "tile_a": Color("c9cfd6"), "tile_b": Color("b4bcc6"),
		"divider": Color("7fd6ff"), "glow": 0.8, "tile_pattern": "glyphs",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_sandstone_glyphs": {
		"name": "Temple Sandstone", "rarity": "epic", "collection": "ancient_egypt", "desc": "Carved sandstone on a lapis and gold frame.",
		"swatch": [Color("d49a1a"), Color("f2d8a0"), Color("e6c484"), Color("1f6bd6")],
		"frame": Color("d49a1a"), "bed": Color("1f3a8a"), "tile_a": Color("f2d8a0"), "tile_b": Color("e6c484"),
		"divider": Color("1f6bd6"), "glow": 0.0, "tile_pattern": "glyphs",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_olympus_marble": {
		"name": "Olympus Marble", "rarity": "epic", "collection": "greek_gods", "desc": "White marble trimmed with gold.",
		"swatch": [Color("f4f5ff"), Color("ffffff"), Color("e8ecf5"), Color("ffcf3f")],
		"frame": Color("f4f5ff"), "bed": Color("c9a24a"), "tile_a": Color("ffffff"), "tile_b": Color("e8ecf5"),
		"divider": Color("ffcf3f"), "glow": 0.8, "tile_pattern": "veins",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_balete_wood": {
		"name": "Enchanted Grove", "rarity": "rare", "collection": "philippine_myths", "desc": "Mossy wood and a line of firefly light.",
		"swatch": [Color("5a3a24"), Color("7a9a4a"), Color("6a8a3e"), Color("c8ff6a")],
		"frame": Color("5a3a24"), "bed": Color("2a1a10"), "tile_a": Color("7a9a4a"), "tile_b": Color("6a8a3e"),
		"divider": Color("c8ff6a"), "glow": 1.2, "tile_pattern": "dapple",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_halftone_pop": {
		"name": "Halftone Pop", "rarity": "rare", "collection": "comic_hero", "desc": "Bright comic-page yellow, dotted like a print.",
		"swatch": [Color("e8341c"), Color("fff36b"), Color("ffe14d"), Color("3d8bff")],
		"frame": Color("e8341c"), "bed": Color("1d1736"), "tile_a": Color("fff36b"), "tile_b": Color("ffe14d"),
		"divider": Color("3d8bff"), "glow": 0.0, "tile_pattern": "halftone",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_quarantine": {
		"name": "Quarantine Zone", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Rusty plates, green cracks and hazard tape.",
		"swatch": [Color("6a6f5a"), Color("9aa07a"), Color("8a906a"), Color("ffd23f")],
		"frame": Color("6a6f5a"), "bed": Color("2a2d24"), "tile_a": Color("9aa07a"), "tile_b": Color("8a906a"),
		"divider": Color("ffd23f"), "glow": 0.0, "tile_pattern": "cracks", "pattern_glow": Color("9be15d"),
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_pastel_ribbon": {
		"name": "Pastel Sparkle", "rarity": "rare", "collection": "magical_sparkle", "desc": "Pink and cream with twinkling stars.",
		"swatch": [Color("ff8ec0"), Color("fff0fa"), Color("ffe0f2"), Color("ffd23f")],
		"frame": Color("ff8ec0"), "bed": Color("8a5cff"), "tile_a": Color("fff0fa"), "tile_b": Color("ffe0f2"),
		"divider": Color("ffd23f"), "glow": 0.8, "tile_pattern": "specks", "pattern_glow": Color("ffffff"),
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_stage_lights": {
		"name": "Stage Lights", "rarity": "epic", "collection": "concert_stage", "desc": "A glossy black stage with violet LED panels.",
		"swatch": [Color("1d1736"), Color("2a2350"), Color("221c44"), Color("ff2bd6")],
		"frame": Color("1d1736"), "bed": Color("0a0814"), "tile_a": Color("2a2350"), "tile_b": Color("221c44"),
		"divider": Color("ff2bd6"), "glow": 2.0, "tile_pattern": "panel_glow", "pattern_glow": Color("b84dff"),
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_brick_wall": {
		"name": "Brick Wall", "rarity": "rare", "collection": "street_graffiti", "desc": "City brickwork with a mint spray-paint line.",
		"swatch": [Color("3a3f4a"), Color("c8644a"), Color("b8563e"), Color("4dffb0")],
		"frame": Color("3a3f4a"), "bed": Color("2a2a2a"), "tile_a": Color("c8644a"), "tile_b": Color("b8563e"),
		"divider": Color("4dffb0"), "glow": 0.0, "tile_pattern": "bricks",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	"board_castle_stone": {
		"name": "Castle Stone", "rarity": "epic", "collection": "fantasy_kingdom", "desc": "Grey castle stone with a royal blue and gold frame.",
		"swatch": [Color("2f4fae"), Color("d8dbe6"), Color("c4c9d6"), Color("ffcf3f")],
		"frame": Color("2f4fae"), "bed": Color("1d2a6a"), "tile_a": Color("d8dbe6"), "tile_b": Color("c4c9d6"),
		"divider": Color("ffcf3f"), "glow": 0.0, "tile_pattern": "bricks",
		"sky_top": Color("3f8cff"), "sky_horizon": Color("ffe1c4"), "ambient": Color("dccfee"),
	},
	# --- Wave 4: coloured pattern boards (LookPatterns) ---
	"board_jeepney": {
		"name": "Jeepney Art", "rarity": "legendary", "collection": "pinoy_life", "desc": "Mirror-chrome trim, racing stripes and stars, straight off a jeepney's side.",
		"swatch": [Color("c8d0dc"), Color("e8342c"), Color("ffcf3f"), Color("2f6bd8")],
		"frame": Color("c8d0dc"), "bed": Color("a8201c"), "tile_a": Color("fff6e6"), "tile_b": Color("dff0ff"),
		"divider": Color("ffcf3f"), "glow": 0.0, "tile_pattern": "jeepney",
		"pattern_colors": [Color("e8342c"), Color("ffcf3f"), Color("2f6bd8"), Color("ff8a1f"), Color("c9d2dc")],
		"frame_pattern": "chrome", "frame_colors": [Color("3a7ad6"), Color("e8f2ff"), Color("2a2a3a"), Color("8a6a4a")], "frame_scale": 1.8,
	},
	"board_capiz": {
		"name": "Capiz Windows", "rarity": "epic", "collection": "pinoy_life", "desc": "Pearly capiz-shell panes in a carved narra lattice, softly lit like a window at dusk.",
		"swatch": [Color("6b4226"), Color("fff4e2"), Color("f6e8d0"), Color("ffcf6a")],
		"frame": Color("6b4226"), "bed": Color("3a2414"), "tile_a": Color("ead8bc"), "tile_b": Color("e4d2b8"),
		"divider": Color("ffcf6a"), "glow": 0.5, "tile_pattern": "capiz",
		"pattern_colors": [Color("6b4226"), Color("c89a90"), Color("d9a441")], "glow_slots": [0], "glow_energy": 0.12,
		"frame_pattern": "woodgrain", "frame_colors": [Color("4a2a14")],
	},
	"board_baldosa": {
		"name": "Baldosa Tiles", "rarity": "rare", "collection": "pinoy_life", "desc": "Old-house cement tiles: rust-red flowers and charcoal rings that join up across the floor.",
		"swatch": [Color("f2e6cc"), Color("b8442e"), Color("2e2a2a"), Color("3f7a5a")],
		"frame": Color("8a3a2a"), "bed": Color("2e2a2a"), "tile_a": Color("f2e6cc"), "tile_b": Color("ece0c4"),
		"divider": Color("d9a441"), "glow": 0.0, "tile_pattern": "baldosa",
		"pattern_colors": [Color("b8442e"), Color("2e2a2a"), Color("3f7a5a")],
	},
	"board_halo_halo": {
		"name": "Halo-Halo", "rarity": "common", "collection": "pinoy_life", "desc": "Shaved ice piled with ube, red beans, leche flan and jelly cubes.",
		"swatch": [Color("8a4ad6"), Color("f4f8ff"), Color("ffcf3f"), Color("4fc06a")],
		"frame": Color("8a4ad6"), "bed": Color("5a2a8a"), "tile_a": Color("f4f8ff"), "tile_b": Color("e8f0ff"),
		"divider": Color("ffcf3f"), "glow": 0.0, "tile_pattern": "halo",
		"pattern_colors": [Color("8a4ad6"), Color("8a1f2a"), Color("ffcf3f"), Color("4fc06a"), Color("c8742a")],
	},
	"board_parol": {
		"name": "Parol Lights", "rarity": "epic", "season": "christmas", "desc": "A glowing star lantern in every square, in gold and teal across the board.",
		"swatch": [Color("1a1640"), Color("ffcf3f"), Color("ff3d7f"), Color("4dffd6")],
		"frame": Color("2a1f5a"), "bed": Color("120c2a"), "tile_a": Color("1e1846"), "tile_b": Color("1a1640"),
		"divider": Color("ffcf3f"), "glow": 1.2, "tile_pattern": "parol",
		"pattern_colors": [Color("ffcf3f"), Color("ff3d7f"), Color("ffd27a"), Color("4dffd6"), Color("ff7a3d")],
		"glow_slots": [1, 2, 3, 4, 5, 7], "glow_energy": 1.3,
	},
	"board_fireworks": {
		"name": "Fireworks Night", "rarity": "epic", "season": "new_year", "desc": "Midnight squares, every one bursting with a firework.",
		"swatch": [Color("141236"), Color("ff4f7b"), Color("ffcf3f"), Color("4dd6ff")],
		"frame": Color("2a2a3a"), "bed": Color("0d0a1c"), "tile_a": Color("18163a"), "tile_b": Color("141236"),
		"divider": Color("ff4f7b"), "glow": 1.4, "tile_pattern": "burst",
		"pattern_colors": [Color("ff4f7b"), Color("ffcf3f"), Color("4dd6ff"), Color("8cff6a")], "glow_slots": [1, 2, 3, 4, 7], "glow_energy": 1.5,
	},
	"board_chocolate_box": {
		"name": "Chocolate Box", "rarity": "rare", "season": "valentines", "desc": "A box of truffles in fluted cups, dark and milk, with pink drizzle.",
		"swatch": [Color("b81d3a"), Color("4a2a1a"), Color("e8c890"), Color("ff9ec7")],
		"frame": Color("b81d3a"), "bed": Color("5a0f1e"), "tile_a": Color("e8c890"), "tile_b": Color("dcb878"),
		"divider": Color("ffcf3f"), "glow": 0.0, "tile_pattern": "truffle",
		"pattern_colors": [Color("4a2a1a"), Color("ff9ec7"), Color("d62f3a"), Color("a8683a")],
	},
	"board_lucky_coins": {
		"name": "Lucky Coins", "rarity": "rare", "season": "lunar_new_year", "desc": "Gold coins with square holes on red lacquer, for a prosperous year.",
		"swatch": [Color("d49a1a"), Color("c8241e"), Color("ffcf3f"), Color("7a0f0f")],
		"frame": Color("d49a1a"), "bed": Color("7a0f0f"), "tile_a": Color("c8241e"), "tile_b": Color("b81d1d"),
		"divider": Color("ffe08a"), "glow": 0.0, "tile_pattern": "coin",
		"pattern_colors": [Color("ffcf3f"), Color("b8861a")],
	},
	"board_banderitas": {
		"name": "Banderitas", "rarity": "rare", "season": "fiesta", "desc": "Strings of paper flags flutter over every square for the town fiesta.",
		"swatch": [Color("2fb8ff"), Color("fff3d6"), Color("ff3d7f"), Color("ffcf3f")],
		"frame": Color("2fb8ff"), "bed": Color("1a5a8a"), "tile_a": Color("fff3d6"), "tile_b": Color("fffaea"),
		"divider": Color("ff3d7f"), "glow": 0.0, "tile_pattern": "banderitas",
		"pattern_colors": [Color("ff3d7f"), Color("ffcf3f"), Color("2fb8ff"), Color("27c98f")],
	},
	"board_war_table": {
		"name": "War Table", "rarity": "rare", "collection": "military_classic", "desc": "A general's map table: contour lines, lakes, a grid to plan by and a red front line.",
		"swatch": [Color("5a4a2a"), Color("e8dcae"), Color("8ab8d8"), Color("c8342d")],
		"frame": Color("6a5030"), "bed": Color("2a2414"), "tile_a": Color("e8dcae"), "tile_b": Color("e0d4a4"),
		"divider": Color("c8342d"), "glow": 0.0, "tile_pattern": "topo",
		"pattern_colors": [Color("8a5a2a"), Color("c8b07a"), Color("7a8a9a"), Color("8ab8d8")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("3e2c16")],
	},
	"board_rose_window": {
		"name": "Rose Window", "rarity": "legendary", "collection": "fantasy_kingdom", "desc": "Glowing stained-glass rose windows set in carved grey stone.",
		"swatch": [Color("6a6470"), Color("d62f3a"), Color("2f5fd6"), Color("ffcf3f")],
		"frame": Color("6a6470"), "bed": Color("2a2830"), "tile_a": Color("b8b2a8"), "tile_b": Color("aaa49a"),
		"divider": Color("ffcf3f"), "glow": 0.6, "tile_pattern": "rose",
		"pattern_colors": [Color("d62f3a"), Color("2f5fd6"), Color("27a86a"), Color("ffcf3f"), Color("a24ad6")],
		"glow_slots": [1, 2, 3, 4, 5, 7], "glow_energy": 1.0,
	},
	"board_honeycomb": {
		"name": "Honeycomb", "rarity": "rare", "collection": "nature_garden", "desc": "Glossy golden honey in waxy cells, some of them capped.",
		"swatch": [Color("8a5a1a"), Color("e8a020"), Color("ffe08a"), Color("ffd060")],
		"frame": Color("8a5a1a"), "bed": Color("4a2e0a"), "tile_a": Color("e8a020"), "tile_b": Color("dc9418"),
		"divider": Color("ffe08a"), "glow": 0.0, "tile_pattern": "honeycomb", "tile_shine": 0.45,
		"pattern_colors": [Color("ffe08a"), Color("ffd060")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("5a3a10")],
	},
	"board_grand_piano": {
		"name": "Grand Piano", "rarity": "epic", "collection": "concert_stage", "desc": "Ivory and ebony keys on a glossy black lid, with a red felt centre line.",
		"swatch": [Color("15121c"), Color("fffaf0"), Color("1d1736"), Color("b8282e")],
		"frame": Color("15121c"), "bed": Color("0a080e"), "tile_a": Color("fffaf0"), "tile_b": Color("f4efe4"),
		"divider": Color("b8282e"), "glow": 0.0, "tile_pattern": "piano", "tile_shine": 0.4,
		"pattern_colors": [Color("1d1736"), Color("5a5470"), Color("b8282e")],
	},
	"board_arcade_carpet": {
		"name": "Arcade Carpet", "rarity": "epic", "collection": "arcade_8bit", "desc": "Dark arcade carpet scattered with glowing neon squiggles, rings and bolts.",
		"swatch": [Color("1a1238"), Color("ff3dd0"), Color("2ef6ff"), Color("ffd23f")],
		"frame": Color("2f2a6a"), "bed": Color("0e0a22"), "tile_a": Color("1a1238"), "tile_b": Color("160f30"),
		"divider": Color("ff3dd0"), "glow": 1.6, "tile_pattern": "carpet",
		"pattern_colors": [Color("ff3dd0"), Color("2ef6ff"), Color("ffd23f"), Color("7dff5a")], "glow_slots": [1, 2, 3, 4], "glow_energy": 1.2,
	},
	"board_kapow": {
		"name": "Kapow Burst", "rarity": "rare", "collection": "comic_hero", "desc": "Every square goes off like a comic panel: rays, a burst and a bang!",
		"swatch": [Color("3d8bff"), Color("ffe14d"), Color("e8341c"), Color("ffb020")],
		"frame": Color("3d8bff"), "bed": Color("1d1736"), "tile_a": Color("ffe14d"), "tile_b": Color("fff36b"),
		"divider": Color("e8341c"), "glow": 0.0, "tile_pattern": "sunburst",
		"pattern_colors": [Color("ffb020"), Color("e8341c"), Color("fff6a8")],
	},
	"board_clockwork": {
		"name": "Clockwork", "rarity": "legendary", "collection": "steampunk", "desc": "Brass and copper gears on dark iron plates, framed in walnut.",
		"swatch": [Color("8a5a2a"), Color("3a2e2a"), Color("d8a03a"), Color("3fbfa0")],
		"frame": Color("7a4a24"), "bed": Color("1a120e"), "tile_a": Color("3a2e2a"), "tile_b": Color("33282a"),
		"divider": Color("3fbfa0"), "glow": 0.6, "tile_pattern": "gears",
		"pattern_colors": [Color("d8a03a"), Color("a8742a"), Color("c8743a")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("4a2a12")],
	},
	"board_ooze_lab": {
		"name": "Ooze Lab", "rarity": "epic", "collection": "zombie_outbreak", "desc": "White lab tiles splattered with glowing green ooze. Don't step in it.",
		"swatch": [Color("4a5a4a"), Color("eef2f0"), Color("8cff3a"), Color("9be15d")],
		"frame": Color("4a5a4a"), "bed": Color("2a302a"), "tile_a": Color("eef2f0"), "tile_b": Color("e2e8e4"),
		"divider": Color("9be15d"), "glow": 1.0, "tile_pattern": "splat",
		"pattern_colors": [Color("8cff3a"), Color("b8c4c0")], "glow_slots": [1], "glow_energy": 0.9,
	},
	"board_toy_bricks": {
		"name": "Toy Bricks", "rarity": "common", "collection": "toys_fun", "desc": "Shiny studded plastic bricks in red and yellow.",
		"swatch": [Color("2f6bd8"), Color("e8342c"), Color("ffcf1f"), Color("ffffff")],
		"frame": Color("2f6bd8"), "bed": Color("1d3a8a"), "tile_a": Color("e8342c"), "tile_b": Color("ffcf1f"),
		"divider": Color("ffffff"), "glow": 0.0, "tile_pattern": "studs", "tile_shine": 0.35,
	},
	"board_cloud_nine": {
		"name": "Cloud Nine", "rarity": "common", "collection": "sky_weather", "desc": "Puffy clouds drifting across a bright blue sky.",
		"swatch": [Color("8fd0ff"), Color("7ec8ff"), Color("ffffff"), Color("ffcf3f")],
		"frame": Color("eef6ff"), "bed": Color("3a8ad8"), "tile_a": Color("7ec8ff"), "tile_b": Color("6ab8f4"),
		"divider": Color("ffcf3f"), "glow": 0.0, "tile_pattern": "clouds",
		"pattern_colors": [Color("ffffff"), Color("cfe0f2")],
	},
	"board_snowflake": {
		"name": "Snowflake Lace", "rarity": "rare", "collection": "ice_snow", "desc": "A crisp snowflake on every icy square.",
		"swatch": [Color("eaf6ff"), Color("8fd0f4"), Color("ffffff"), Color("4a8ac8")],
		"frame": Color("eaf6ff"), "bed": Color("4a8ac8"), "tile_a": Color("8fd0f4"), "tile_b": Color("7fc4ee"),
		"divider": Color("ffffff"), "glow": 0.4, "tile_pattern": "snowflake",
		"pattern_colors": [Color("ffffff"), Color("bfe9ff")],
	},
	"board_blossom_path": {
		"name": "Blossom Path", "rarity": "rare", "collection": "sakura_blossom", "desc": "Cream stones strewn with cherry blossoms, framed in dark cherry wood.",
		"swatch": [Color("7a4a3a"), Color("fff2e8"), Color("ffb3d1"), Color("ff6f9f")],
		"frame": Color("7a4a3a"), "bed": Color("4a2a22"), "tile_a": Color("fff2e8"), "tile_b": Color("ffe8dc"),
		"divider": Color("ff6f9f"), "glow": 0.0, "tile_pattern": "blossoms",
		"pattern_colors": [Color("ffb3d1"), Color("ff6f9f"), Color("ffd23f")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("5a3022")],
	},
	"board_parquet": {
		"name": "Chevron Parquet", "rarity": "common", "collection": "classics", "desc": "Warm oak slats laid in a chevron floor, in a walnut frame.",
		"swatch": [Color("6b3e22"), Color("d8a060"), Color("c89050"), Color("ffe066")],
		"frame": Color("6b3e22"), "bed": Color("3a2414"), "tile_a": Color("d8a060"), "tile_b": Color("c89050"),
		"divider": Color("ffe066"), "glow": 0.0, "tile_pattern": "chevron",
		"pattern_colors": [Color("5a3a22"), Color("b07a40")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("4a2a14")],
	},
	"board_spider_web": {
		"name": "Spider Web", "rarity": "rare", "collection": "spooky", "desc": "Silvery cobwebs over dark stone, and somebody with orange eyes waiting in them.",
		"swatch": [Color("3a2a50"), Color("2a1f3e"), Color("d8d4ea"), Color("ff8a2a")],
		"frame": Color("3a2a50"), "bed": Color("120c1e"), "tile_a": Color("2a1f3e"), "tile_b": Color("251b38"),
		"divider": Color("ff8a2a"), "glow": 0.8, "tile_pattern": "web",
		"pattern_colors": [Color("d8d4ea"), Color("ff8a2a")], "glow_slots": [2], "glow_energy": 2.0,
	},
	"board_aurora": {
		"name": "Northern Lights", "rarity": "epic", "collection": "ice_snow", "desc": "Curtains of green, teal and violet light over a starry night.",
		"swatch": [Color("1d2a4a"), Color("4dff9a"), Color("3ad6ff"), Color("b84dff")],
		"frame": Color("1d2a4a"), "bed": Color("0a1024"), "tile_a": Color("0f1636"), "tile_b": Color("0c1230"),
		"divider": Color("4dff9a"), "glow": 1.0, "tile_pattern": "aurora",
		"pattern_colors": [Color("4dff9a"), Color("3ad6ff"), Color("b84dff")], "glow_slots": [1, 2, 3, 7], "glow_energy": 1.1, "pattern_scale": 0.25,
	},
	"board_graffiti": {
		"name": "Graffiti Wall", "rarity": "epic", "collection": "street_graffiti", "desc": "A concrete wall tagged with bubbly spray paint, drips and all.",
		"swatch": [Color("2a2a2a"), Color("c9ccd2"), Color("ff3bd6"), Color("4dffb0")],
		"frame": Color("2a2a2a"), "bed": Color("1a1a1a"), "tile_a": Color("c9ccd2"), "tile_b": Color("bcc0c8"),
		"divider": Color("4dffb0"), "glow": 0.0, "tile_pattern": "graffiti",
		"pattern_colors": [Color("ff3bd6"), Color("b0b4bc"), Color("4dffb0"), Color("ffd23f")],
	},
	"board_rattan": {
		"name": "Rattan Cane", "rarity": "rare", "collection": "classics", "desc": "Woven cane webbing, like a grandparent's favourite rattan chair.",
		"swatch": [Color("8a5a2a"), Color("e8c888"), Color("4a3420"), Color("c8342d")],
		"frame": Color("8a5a2a"), "bed": Color("2a1a0e"), "tile_a": Color("e8c888"), "tile_b": Color("dcbb78"),
		"divider": Color("c8342d"), "glow": 0.0, "tile_pattern": "rattan",
		"pattern_colors": [Color("4a3420")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("5a3a1a")],
	},
	# --- World Cultures (WorldCultures) ---
	"board_shrine_gate": {
		"name": "Shrine Gate", "rarity": "epic", "collection": "world_japan", "desc": "Vermilion lacquer round ivory tiles, each printed with a hemp-leaf star in red and gold.",
		"swatch": [Color("d8402e"), Color("f8f0e0"), Color("e8b43a"), Color("2b2326")],
		"frame": Color("d8402e"), "bed": Color("2b2326"), "tile_a": Color("f8f0e0"), "tile_b": Color("f2e7d4"),
		"divider": Color("e8b43a"), "glow": 0.0, "tile_pattern": "asanoha", "tile_shine": 0.2,
		"pattern_colors": [Color("d8402e"), Color("f0b0a0"), Color("e8b43a")],
		"sky_top": Color("7cc0f0"), "sky_horizon": Color("ffe8f0"), "ambient": Color("f6eaf0"),
	},
	"board_football_pitch": {
		"name": "Football Pitch", "rarity": "epic", "collection": "world_brazil", "desc": "Fresh-mown stripes, chalk-white lines between the squares and a halfway line down the middle. Kick-off!",
		"swatch": [Color("1f8a4a"), Color("4fb84a"), Color("ffffff"), Color("ffcf1f")],
		"frame": Color("1f8a4a"), "bed": Color("f6f6ee"), "tile_a": Color("4fb84a"), "tile_b": Color("46ac44"),
		"divider": Color("ffffff"), "glow": 0.0, "tile_pattern": "pitch",
		"pattern_colors": [Color("2f8a3a")],
		"sky_top": Color("3aa8ff"), "sky_horizon": Color("fff6d8"), "ambient": Color("eef4e8"),
	},
	"board_gzhel": {
		"name": "Gzhel Porcelain", "rarity": "epic", "collection": "world_russia", "desc": "Snow-white porcelain tiles brushed with cobalt-blue roses, on a deep blue frame with a gold line.",
		"swatch": [Color("1f4fa8"), Color("f8fafe"), Color("2f5fc0"), Color("e8b43a")],
		"frame": Color("1f4fa8"), "bed": Color("14214a"), "tile_a": Color("f8fafe"), "tile_b": Color("eef3fc"),
		"divider": Color("e8b43a"), "glow": 0.0, "tile_pattern": "gzhel", "tile_shine": 0.4,
		"pattern_colors": [Color("2a5ac0")],
		"sky_top": Color("8ab8e8"), "sky_horizon": Color("f4e8f0"), "ambient": Color("e6ecf8"),
	},
	"board_songket": {
		"name": "Songket", "rarity": "epic", "collection": "world_malaysia", "desc": "Deep maroon squares woven with gold thread: bamboo-shoot borders and an eight-petal flower on each.",
		"swatch": [Color("8a1a2e"), Color("d8a83a"), Color("4a0e1a"), Color("ffe08a")],
		"frame": Color("d8a83a"), "bed": Color("4a0e1a"), "tile_a": Color("8a1a2e"), "tile_b": Color("7a1628"),
		"divider": Color("ffe08a"), "glow": 0.0, "tile_pattern": "songket",
		"pattern_colors": [Color("e8b84a"), Color("fff0b0")], "glow_slots": [1], "glow_energy": 0.15,
		"sky_top": Color("4aa8ff"), "sky_horizon": Color("fff4dc"), "ambient": Color("f2ece0"),
	},
	"board_kawung": {
		"name": "Kawung Batik", "rarity": "epic", "collection": "world_indonesia", "desc": "Wax-cream squares printed in sogan brown with the four-petal kawung that joins up across the board.",
		"swatch": [Color("4a2a14"), Color("f6ead2"), Color("9a5a2a"), Color("d8a43a")],
		"frame": Color("4a2a14"), "bed": Color("2a1a0c"), "tile_a": Color("f6ead2"), "tile_b": Color("efe0c4"),
		"divider": Color("d8a43a"), "glow": 0.0, "tile_pattern": "kawung",
		"pattern_colors": [Color("9a5a2a"), Color("3a2210"), Color("d8a43a")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("2a1a0c")],
		"sky_top": Color("4aa0f0"), "sky_horizon": Color("ffe8c8"), "ambient": Color("f2e8dc"),
	},
	"board_block_print": {
		"name": "Block Print", "rarity": "epic", "collection": "world_india", "desc": "Cream cotton squares stamped by hand with indigo paisleys, madder-red flowers and borders of dots.",
		"swatch": [Color("2a3a7a"), Color("faf0dc"), Color("b8322a"), Color("e8a83a")],
		"frame": Color("2a3a7a"), "bed": Color("16204a"), "tile_a": Color("faf0dc"), "tile_b": Color("f2e6cc"),
		"divider": Color("e8a83a"), "glow": 0.0, "tile_pattern": "blockprint",
		"pattern_colors": [Color("2a3a7a"), Color("b8322a"), Color("e8a83a")],
		"sky_top": Color("3a2a6a"), "sky_horizon": Color("ff9a5a"), "ambient": Color("f0dcd0"),
	},
	"board_talavera": {
		"name": "Talavera Tiles", "rarity": "epic", "collection": "world_mexico", "desc": "Glazed white tiles painted with cobalt flowers and sunny yellow hearts; their corners join into rings.",
		"swatch": [Color("1f4ac0"), Color("fffaf0"), Color("ffc83a"), Color("ff8a1f")],
		"frame": Color("1f4ac0"), "bed": Color("12286a"), "tile_a": Color("fffaf0"), "tile_b": Color("f6f0e2"),
		"divider": Color("ffc83a"), "glow": 0.0, "tile_pattern": "talavera", "tile_shine": 0.45,
		"pattern_colors": [Color("1f4ac0"), Color("ffc83a"), Color("ff8a1f")],
		"sky_top": Color("2a4aa8"), "sky_horizon": Color("ff9a5a"), "ambient": Color("f4e4d8"),
	},
	"board_dancheong": {
		"name": "Painted Eaves", "rarity": "epic", "collection": "world_korea", "desc": "Palace-eave green tiles painted with lotus medallions in blue, red, yellow and white.",
		"swatch": [Color("1f6a52"), Color("c8302a"), Color("2a5ab8"), Color("f0c030")],
		"frame": Color("c8302a"), "bed": Color("1a2420"), "tile_a": Color("1f6a52"), "tile_b": Color("1c6049"),
		"divider": Color("f0c030"), "glow": 0.0, "tile_pattern": "dancheong",
		"pattern_colors": [Color("2a8a6a"), Color("c8302a"), Color("f0c030"), Color("2a5ab8")],
		"sky_top": Color("5a98d8"), "sky_horizon": Color("f6ecd8"), "ambient": Color("ecece0"),
	},
	"board_lai_thai": {
		"name": "Gold Lacquer", "rarity": "epic", "collection": "world_thailand", "desc": "Black lacquer squares laid with gold leaf: four-petal flowers in diamonds and flame-tipped scrolls.",
		"swatch": [Color("1a1410"), Color("e0b030"), Color("b0202a"), Color("f6d872")],
		"frame": Color("b0202a"), "bed": Color("0e0a08"), "tile_a": Color("1e1814"), "tile_b": Color("181210"),
		"divider": Color("f6d872"), "glow": 0.0, "tile_pattern": "lai_thai",
		"pattern_colors": [Color("e8b838"), Color("b0202a")], "glow_slots": [1], "glow_energy": 0.25,
		"sky_top": Color("1a1a40"), "sky_horizon": Color("ff9a5a"), "ambient": Color("e8dcd0"),
	},
	"board_lacquer_pearl": {
		"name": "Pearl Lacquer", "rarity": "epic", "collection": "world_vietnam", "desc": "Deep red-brown lacquer inlaid with pearly blossoms and bamboo sprigs, framed in gold.",
		"swatch": [Color("5a1a14"), Color("f4f0f8"), Color("e8b43a"), Color("2a0a08")],
		"frame": Color("2a0a08"), "bed": Color("1a0604"), "tile_a": Color("5a1a14"), "tile_b": Color("501610"),
		"divider": Color("e8b43a"), "glow": 0.0, "tile_pattern": "lacquer_pearl",
		"pattern_colors": [Color("f4f0f8"), Color("c8d8f0"), Color("e8b43a")], "glow_slots": [1], "glow_energy": 0.15,
		"sky_top": Color("3a3070"), "sky_horizon": Color("ffa868"), "ambient": Color("eadcd4"),
	},
	"board_blue_white": {
		"name": "Blue & White", "rarity": "epic", "collection": "world_china", "desc": "Porcelain-white squares painted in cobalt with cloud scrolls and lotus leaves inside a double ring.",
		"swatch": [Color("1f4aa8"), Color("f8f8ff"), Color("8a4a2a"), Color("e0b040")],
		"frame": Color("1f4aa8"), "bed": Color("142e6a"), "tile_a": Color("f8f8ff"), "tile_b": Color("eef0fa"),
		"divider": Color("e0b040"), "glow": 0.0, "tile_pattern": "cloud_scroll", "tile_shine": 0.5,
		"pattern_colors": [Color("1f4aa8"), Color("c8d4f0")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("0e1e4a")],
		"sky_top": Color("8ab0d0"), "sky_horizon": Color("f4ece0"), "ambient": Color("eceae4"),
	},
	"board_majolica": {
		"name": "Lemon Majolica", "rarity": "epic", "collection": "world_italy", "desc": "Tin-glazed white tiles in cobalt frames with corner scrolls, each painted with a sprig of lemons and leaves.",
		"swatch": [Color("2a4ab0"), Color("fbf6e8"), Color("f8d030"), Color("3a8a3a")],
		"frame": Color("2a4ab0"), "bed": Color("1a2e72"), "tile_a": Color("fbf6e8"), "tile_b": Color("f6efdc"),
		"divider": Color("f8d030"), "glow": 0.0, "tile_pattern": "majolica", "tile_shine": 0.5,
		"pattern_colors": [Color("2a4ab0"), Color("f8d030"), Color("3a8a3a"), Color("f08a20"), Color("6a5030")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("1a2e72")],
		"sky_top": Color("6ab0e8"), "sky_horizon": Color("fff0d0"), "ambient": Color("f4ece0"),
	},
	"board_toile": {
		"name": "Rose Toile", "rarity": "epic", "collection": "world_france", "desc": "Cream tiles printed in rose red with little country pictures: a cottage, a songbird, a flower basket and a sheep.",
		"swatch": [Color("a8304a"), Color("f8f0e2"), Color("e8c060"), Color("8a2034")],
		"frame": Color("8a2034"), "bed": Color("5a1424"), "tile_a": Color("f8f0e2"), "tile_b": Color("f2e8d6"),
		"divider": Color("e8c060"), "glow": 0.0, "tile_pattern": "toile", "tile_shine": 0.2,
		"pattern_colors": [Color("a8304a"), Color("f4d4d8")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("5a1424")],
		"sky_top": Color("7ab4e8"), "sky_horizon": Color("fbe8d8"), "ambient": Color("f2ecf4"),
	},
	"board_star_azulejo": {
		"name": "Star Azulejos", "rarity": "epic", "collection": "world_spain", "desc": "Andalusian tiles: an eight-pointed star in a cobalt octagon, a green star at its heart and quarter stars in the corners that meet as whole stars.",
		"swatch": [Color("1f4ab0"), Color("fbf6ea"), Color("e8a820"), Color("2a8a5a")],
		"frame": Color("1f6a4a"), "bed": Color("124a32"), "tile_a": Color("fbf6ea"), "tile_b": Color("f4eedf"),
		"divider": Color("e8a820"), "glow": 0.0, "tile_pattern": "star_azulejo", "tile_shine": 0.45,
		"pattern_colors": [Color("1f4ab0"), Color("e8a820"), Color("2a8a5a"), Color("c8302a"), Color("4a2a1a")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("124a32")],
		"sky_top": Color("5aa8ec"), "sky_horizon": Color("fff2d8"), "ambient": Color("f6f0e4"),
	},
	"board_highland_plaid": {
		"name": "Highland Plaid", "rarity": "epic", "collection": "world_uk", "desc": "A woven red plaid with broad green and navy bands and fine yellow and white lines, on a green-black frame.",
		"swatch": [Color("b8202a"), Color("1f4a32"), Color("1a2a5a"), Color("e8c040")],
		"frame": Color("1f3a2a"), "bed": Color("12261a"), "tile_a": Color("b8202a"), "tile_b": Color("a81c26"),
		"divider": Color("e8c040"), "glow": 0.0, "tile_pattern": "plaid", "tile_shine": 0.0,
		"pattern_colors": [Color("1a1a2a"), Color("1f4a32"), Color("1a2a5a"), Color("e8c040")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("12261a")],
		"sky_top": Color("7ab0e0"), "sky_horizon": Color("eef4e8"), "ambient": Color("eef0e8"),
	},
	"board_folk_flowers": {
		"name": "Folk Flowers", "rarity": "epic", "collection": "world_germany", "desc": "Cream tiles painted like folk furniture: red tulips and roses between green leaves, little blue flowers and white dots in a teal frame.",
		"swatch": [Color("2a7a7a"), Color("fbf2dc"), Color("d8302a"), Color("3a8a3a")],
		"frame": Color("2a6a6a"), "bed": Color("1a4a4a"), "tile_a": Color("fbf2dc"), "tile_b": Color("f4e8cc"),
		"divider": Color("e8b43a"), "glow": 0.0, "tile_pattern": "folk_flowers", "tile_shine": 0.25,
		"pattern_colors": [Color("2a7a7a"), Color("d8302a"), Color("3a8a3a"), Color("3a6ad8"), Color("e8b43a")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("1a4a4a")],
		"sky_top": Color("6aa8e0"), "sky_horizon": Color("f2f0e0"), "ambient": Color("eef0e6"),
	},
	"board_delft_tiles": {
		"name": "Delft Tiles", "rarity": "epic", "collection": "world_netherlands", "desc": "Glazed white tiles painted in blue with a little picture in a double ring: a windmill, a sailing ship, a tulip or a house by a bridge.",
		"swatch": [Color("26449a"), Color("fbfaf6"), Color("b8c8ec")],
		"frame": Color("26449a"), "bed": Color("16285e"), "tile_a": Color("fbfaf6"), "tile_b": Color("f2f4fa"),
		"divider": Color("f2b82a"), "glow": 0.0, "tile_pattern": "delft", "tile_shine": 0.55,
		"pattern_colors": [Color("26449a"), Color("c8d4f0")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("16285e")],
		"sky_top": Color("6aa0e0"), "sky_horizon": Color("eef4fa"), "ambient": Color("eef0f4"),
	},
	"board_aran_knit": {
		"name": "Aran Knit", "rarity": "epic", "collection": "world_ireland", "desc": "Cream wool knitted with rope cables, diamonds with bobbles, honeycomb columns and purl ribs, on a mossy tweed frame.",
		"swatch": [Color("f2ead6"), Color("c8b894"), Color("4a6a4a")],
		"frame": Color("4a6a4a"), "bed": Color("2a3a2a"), "tile_a": Color("f2ead6"), "tile_b": Color("ece2cc"),
		"divider": Color("e8b84a"), "glow": 0.0, "tile_pattern": "aran", "tile_shine": 0.0,
		"pattern_colors": [Color("a08a62"), Color("fffcf4"), Color("f8f2e4")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("2a3a2a")],
		"sky_top": Color("7aaad8"), "sky_horizon": Color("eef2e8"), "ambient": Color("eef2ea"),
	},
	"board_iznik": {
		"name": "Iznik Tiles", "rarity": "epic", "collection": "world_turkey", "desc": "Glazed white tiles with a red tulip between serrated leaves, cobalt carnations and turquoise blossoms in a dotted cobalt border.",
		"swatch": [Color("1f3a8a"), Color("fdfaf2"), Color("17a0a6"), Color("c02a2a")],
		"frame": Color("17868c"), "bed": Color("0e5a5e"), "tile_a": Color("fdfaf2"), "tile_b": Color("f6f4ec"),
		"divider": Color("e0b040"), "glow": 0.0, "tile_pattern": "iznik", "tile_shine": 0.5,
		"pattern_colors": [Color("1f3a8a"), Color("17a0a6"), Color("c02a2a"), Color("2a8a4a")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("0e5a5e")],
		"sky_top": Color("6aa8e0"), "sky_horizon": Color("ffe8c8"), "ambient": Color("f6eee4"),
	},
	"board_llama_weave": {
		"name": "Llama Weave", "rarity": "epic", "collection": "world_peru", "desc": "Woven squares like a market blanket: bands of little diamonds above and below, and a cream llama with ear tassels on a magenta or turquoise panel.",
		"swatch": [Color("c8306a"), Color("fdf6ea"), Color("1a8a8a"), Color("f2b42a")],
		"frame": Color("8a1a42"), "bed": Color("4a1a2a"), "tile_a": Color("fdf6ea"), "tile_b": Color("f8f0e2"),
		"divider": Color("f2b42a"), "glow": 0.0, "tile_pattern": "llama_weave", "tile_shine": 0.2,
		"pattern_colors": [Color("c8306a"), Color("f2b42a"), Color("1a8a8a"), Color("e8502a"), Color("4a2a20")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("5a1430")],
		"sky_top": Color("4a8ae0"), "sky_horizon": Color("e0f0ff"), "ambient": Color("f4f0ea"),
	},
	"board_filete_scroll": {
		"name": "Filete Scroll", "rarity": "epic", "collection": "world_argentina", "desc": "Black squares painted like an old shop sign: a gold border, curling leaf scrolls in red and green with white highlights, and a little flower in the middle.",
		"swatch": [Color("1d1a1a"), Color("f2c230"), Color("c8102e"), Color("2a9a5a")],
		"frame": Color("c8102e"), "bed": Color("1d1a1a"), "tile_a": Color("1d1a1a"), "tile_b": Color("231e1e"),
		"divider": Color("f2c230"), "glow": 0.0, "tile_pattern": "filete", "tile_shine": 0.45,
		"pattern_colors": [Color("d8202e"), Color("f2c230"), Color("2a9a5a"), Color("3a8ad8"), Color("f08aa8")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("8a0a1e")],
		"sky_top": Color("6aa8e8"), "sky_horizon": Color("ffe8d0"), "ambient": Color("f6eee6"),
	},
	"board_atomic_formica": {
		"name": "Atomic Formica", "rarity": "epic", "collection": "world_usa", "desc": "Diner tabletop squares in mint, pink, butter yellow and sky blue, edged in chrome and printed with boomerangs, starbursts and dots.",
		"swatch": [Color("9ad8c8"), Color("f4b0c0"), Color("f6dc80"), Color("d02a3a")],
		"frame": Color("d02a3a"), "bed": Color("1a1d2a"), "tile_a": Color("9ad8c8"), "tile_b": Color("f4b0c0"),
		"divider": Color("d8dde4"), "glow": 0.0, "tile_pattern": "atomic", "tile_shine": 0.55,
		"pattern_colors": [Color("9ad8c8"), Color("f4b0c0"), Color("f6dc80"), Color("a8d0f0"), Color("2a3a4a")],
		"frame_pattern": "chrome", "frame_colors": [Color("8a1420")],
		"sky_top": Color("5a9ae8"), "sky_horizon": Color("e8f4ff"), "ambient": Color("f4f2ee"),
	},
	"board_autumn_maple": {
		"name": "Autumn Maple", "rarity": "epic", "collection": "world_canada", "desc": "Warm wooden squares, each with a maple leaf turning amber, orange, gold or crimson and a smaller one beside it.",
		"swatch": [Color("d8a868"), Color("f0702a"), Color("d8342a"), Color("f6b62a")],
		"frame": Color("1f5a3a"), "bed": Color("2a1a10"), "tile_a": Color("e0b478"), "tile_b": Color("d8aa6c"),
		"divider": Color("f2b030"), "glow": 0.0, "tile_pattern": "autumn_maple", "tile_shine": 0.35,
		"pattern_colors": [Color("e8902a"), Color("f0642a"), Color("f6b62a"), Color("c8282a"), Color("8a5a30")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("143a26")],
		"sky_top": Color("5a98d8"), "sky_horizon": Color("fff0dc"), "ambient": Color("f6f0e6"),
	},
	"board_pastel_fretwork": {
		"name": "Pastel Fretwork", "rarity": "epic", "collection": "world_caribbean", "desc": "Painted wooden squares in pink, mint, lemon and lilac, trimmed with white gingerbread fretwork and a fretwork flower in the middle.",
		"swatch": [Color("f8b0c0"), Color("a8e0c8"), Color("f8e090"), Color("fbfaf6")],
		"frame": Color("18a8b0"), "bed": Color("0f4a50"), "tile_a": Color("f8b0c0"), "tile_b": Color("a8e0c8"),
		"divider": Color("f8c830"), "glow": 0.0, "tile_pattern": "fretwork", "tile_shine": 0.3,
		"pattern_colors": [Color("f8b0c0"), Color("a8e0c8"), Color("f8e090"), Color("c8b0e8"), Color("4a5262")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("0f6e72")],
		"sky_top": Color("3aa0e8"), "sky_horizon": Color("e8f8ff"), "ambient": Color("f4f6f2"),
	},
	"board_wattle_gum": {
		"name": "Wattle & Gum", "rarity": "epic", "collection": "world_australia", "desc": "Cream squares with a sprig of golden wattle puffs, grey-green gum leaves and a fluffy red gum blossom.",
		"swatch": [Color("fdf3dc"), Color("f4c020"), Color("7a9a7a"), Color("d8302a")],
		"frame": Color("b0461a"), "bed": Color("3a2014"), "tile_a": Color("fdf3dc"), "tile_b": Color("f8ecd2"),
		"divider": Color("f4b82a"), "glow": 0.0, "tile_pattern": "wattle_gum", "tile_shine": 0.2,
		"pattern_colors": [Color("f4c020"), Color("e8a818"), Color("7a9a7a"), Color("d8302a"), Color("6a5040")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("6a2a10")],
		"sky_top": Color("3a8ae0"), "sky_horizon": Color("ffe8c8"), "ambient": Color("f8eee2"),
	},
	"board_hot_springs": {
		"name": "Hot Springs", "rarity": "epic", "collection": "world_nz", "desc": "Each square a little geothermal pool: milky turquoise water ringed with white sinter and orange stains, bubbles rising and a curl of steam.",
		"swatch": [Color("4ac0c8"), Color("f2ece0"), Color("e8a048"), Color("8a7a6a")],
		"frame": Color("1a7a6a"), "bed": Color("2a3a34"), "tile_a": Color("c8b8a4"), "tile_b": Color("c0b09c"),
		"divider": Color("f0c040"), "glow": 0.0, "tile_pattern": "hot_springs", "tile_shine": 0.55,
		"pattern_colors": [Color("4ac0c8"), Color("7ad8dc"), Color("c8f0ec"), Color("e8a048"), Color("f2ece0")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("0f4a40")],
		"sky_top": Color("4a9ae0"), "sky_horizon": Color("e8f4f8"), "ambient": Color("f2f6f2"),
	},
	"board_island_blooms": {
		"name": "Island Blooms", "rarity": "epic", "collection": "world_polynesia", "desc": "Lagoon-blue and sand squares, each with a big plumeria flower in white, pink or gold over a glossy green leaf.",
		"swatch": [Color("38c0c8"), Color("fbf6ee"), Color("ff9ab0"), Color("3a8a44")],
		"frame": Color("13808e"), "bed": Color("0e3a4a"), "tile_a": Color("6ad0d0"), "tile_b": Color("f4e8cc"),
		"divider": Color("f6c84a"), "glow": 0.0, "tile_pattern": "island_blooms", "tile_shine": 0.3,
		"pattern_colors": [Color("ff9ab0"), Color("f8c840"), Color("3a8a44"), Color("8ac870"), Color("f4e8cc")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("0e5a6a")],
		"sky_top": Color("3aa0e8"), "sky_horizon": Color("e8f8ff"), "ambient": Color("f4f6f2"),
	},
	"board_zellige_star": {
		"name": "Zellige Stars", "rarity": "epic", "collection": "world_morocco", "desc": "A star-and-cross mosaic of glazed pieces in white grout: green, cobalt and saffron stars with little white rosettes, on cream and green squares.",
		"swatch": [Color("1f8a6a"), Color("2a4aa8"), Color("f2b830"), Color("f6ecd8")],
		"frame": Color("c8643a"), "bed": Color("3a2420"), "tile_a": Color("f2e8d4"), "tile_b": Color("1a7a62"),
		"divider": Color("f2b830"), "glow": 0.0, "tile_pattern": "zellige_star", "tile_shine": 0.35,
		"pattern_colors": [Color("1f8a6a"), Color("2a4aa8"), Color("f2b830"), Color("c8643a"), Color("f6ecd8")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("8a3a22")],
		"sky_top": Color("4a9ae0"), "sky_horizon": Color("fbeedc"), "ambient": Color("f6f0e8"),
	},
	"board_kanga_print": {
		"name": "Kanga Print", "rarity": "epic", "collection": "world_kenya", "desc": "Every square a little printed cloth with a bold dotted border and a motif of its own: a seed pod, a sunburst, nested diamonds or a spray of leaves.",
		"swatch": [Color("c8302a"), Color("1e1c20"), Color("f2b830"), Color("1a8a8a")],
		"frame": Color("6a3a1a"), "bed": Color("2a1c10"), "tile_a": Color("fbf4e2"), "tile_b": Color("f2b830"),
		"divider": Color("1e1c20"), "glow": 0.0, "tile_pattern": "kanga_print", "tile_shine": 0.2,
		"pattern_colors": [Color("c8302a"), Color("1e1c20"), Color("f2b830"), Color("1a8a8a"), Color("f8f2e0")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("4a2a12")],
		"sky_top": Color("4a9ad8"), "sky_horizon": Color("fbe8c8"), "ambient": Color("f8f0e0"),
	},
	"board_adire_squares": {
		"name": "Adire Squares", "rarity": "epic", "collection": "world_nigeria", "desc": "Indigo cloth in deep and mid blue, each square with white resist marks of its own: tied rings, a spiral, stitched lines with dots or a comb of leaves.",
		"swatch": [Color("1e2a6a"), Color("2e4aa0"), Color("e8ecf6")],
		"frame": Color("f6c81e"), "bed": Color("141a38"), "tile_a": Color("1e2a6a"), "tile_b": Color("34509e"),
		"divider": Color("f6c81e"), "glow": 0.0, "tile_pattern": "adire_squares", "tile_shine": 0.15,
		"pattern_colors": [Color("e8ecf6"), Color("8aa0d8"), Color("f6c81e"), Color("2a8a4a"), Color("f7f5ee")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("c89a10")],
		"sky_top": Color("4a9ad8"), "sky_horizon": Color("f6ecd8"), "ambient": Color("f2f2f6"),
	},
	"board_protea_tiles": {
		"name": "Protea Tiles", "rarity": "epic", "collection": "world_south_africa", "desc": "A big king protea on every tile over grey-green leaves, its crown of bracts in pink, cream or coral, and here and there a pincushion bloom of orange pins.",
		"swatch": [Color("e8507a"), Color("f6e6d0"), Color("f07a2a"), Color("6a8a6a")],
		"frame": Color("2e6e52"), "bed": Color("1e3a2e"), "tile_a": Color("f8efe4"), "tile_b": Color("d8ecdc"),
		"divider": Color("f2b030"), "glow": 0.0, "tile_pattern": "protea_tiles", "tile_shine": 0.25,
		"pattern_colors": [Color("e8507a"), Color("a82a5a"), Color("f07a2a"), Color("6a8a6a"), Color("f8e4d8")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("1e4a38")],
		"sky_top": Color("3a8ad8"), "sky_horizon": Color("f0f4ff"), "ambient": Color("f6f4f2"),
	},
	"board_canoe_paint": {
		"name": "Canoe Paint", "rarity": "epic", "collection": "world_ghana", "desc": "Squares painted like the sides of fishing canoes in bold bands of colour, with rows of diamonds, a ringed circle, a zigzag or rolling waves.",
		"swatch": [Color("f6c020"), Color("d8342a"), Color("2a5ac8"), Color("1e8a4a")],
		"frame": Color("8a5a34"), "bed": Color("2a1c14"), "tile_a": Color("fbf4e2"), "tile_b": Color("5ab0d8"),
		"divider": Color("f2b420"), "glow": 0.0, "tile_pattern": "canoe_paint", "tile_shine": 0.3,
		"pattern_colors": [Color("d8342a"), Color("2a5ac8"), Color("f6c020"), Color("1e8a4a"), Color("fbfaf4")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("5a3a22")],
		"sky_top": Color("3a98d8"), "sky_horizon": Color("eef6ff"), "ambient": Color("f6f4f0"),
	},
	"board_basket_lids": {
		"name": "Basket Lids", "rarity": "epic", "collection": "world_ethiopia", "desc": "The lid of a coiled woven basket on every square, rings of straw banded with zigzags, bars and stripes in magenta, saffron, purple and green.",
		"swatch": [Color("e0c080"), Color("a82a6a"), Color("f0b030"), Color("5a2a7a")],
		"frame": Color("5a3420"), "bed": Color("22140e"), "tile_a": Color("f6ead0"), "tile_b": Color("e8d4a8"),
		"divider": Color("f0b030"), "glow": 0.0, "tile_pattern": "basket_lids", "tile_shine": 0.15,
		"pattern_colors": [Color("a82a6a"), Color("f0b030"), Color("5a2a7a"), Color("2a8a4a"), Color("e0c080")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("3a2214")],
		"sky_top": Color("3a8ad8"), "sky_horizon": Color("eef4ff"), "ambient": Color("f6f4f0"),
	},
	"board_baobab_tiles": {
		"name": "Baobab Tiles", "rarity": "epic", "collection": "world_madagascar", "desc": "Giant baobabs against the sunset on every square, one or two to a tile, a low golden sun or a pale moon behind them over red earth.",
		"swatch": [Color("f08a4a"), Color("8a3a2a"), Color("f6c040"), Color("3a2a2a")],
		"frame": Color("8a3a22"), "bed": Color("26140e"), "tile_a": Color("f6a060"), "tile_b": Color("e87a5a"),
		"divider": Color("f6c040"), "glow": 0.0, "tile_pattern": "baobab_tiles", "tile_shine": 0.2,
		"pattern_colors": [Color("a8482a"), Color("d86a6a"), Color("f6d060"), Color("5a8a3a"), Color("fbf0d8")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("5a2414")],
		"sky_top": Color("6a6ab8"), "sky_horizon": Color("ffc890"), "ambient": Color("f8eee6"),
	},
	"board_carved_screen": {
		"name": "Carved Screen", "rarity": "epic", "collection": "world_arabia", "desc": "A lattice of turned wooden beads and spindles of our own over warm light, diamond openings between them and a rosette of petals in every square.",
		"swatch": [Color("7a4e2e"), Color("f6dca0"), Color("2a9aa0")],
		"frame": Color("7a4e2e"), "bed": Color("22180f"), "tile_a": Color("f6dca0"), "tile_b": Color("9ad8d4"),
		"divider": Color("e8b840"), "glow": 0.0, "tile_pattern": "carved_screen", "tile_shine": 0.2,
		"pattern_colors": [Color("8a5a34"), Color("e8b840"), Color("b0584e"), Color("2a9aa0"), Color("f2e6c8")],
		"frame_pattern": "woodgrain", "frame_colors": [Color("4a2e1a")],
		"sky_top": Color("3a8ad8"), "sky_horizon": Color("fbf0dc"), "ambient": Color("f8f2e8"),
	},
}

## How one player's half of the board looks (rows 0–3 for white, 4–7 for black). Both players see
## both halves. "default" keeps the board theme's own tiles. Coloured patterns work as on boards
## (pattern_colors, glow_slots, glow_energy, pattern_scale).
const TERRITORIES := {
	"default": {
		"name": "Board default", "rarity": "common", "collection": "classics", "desc": "Your half matches the board theme.",
		"swatch": [Color("ffcf8f"), Color("f4ac66")],
	},
	"territory_ember": {
		"name": "Ember Ground", "rarity": "epic", "collection": "lava_fire", "desc": "Scorched earth with embers glowing in the cracks.",
		"swatch": [Color("5a2a22"), Color("4a221c"), Color("ff6a1a")],
		"tile_a": Color("62302a"), "tile_b": Color("50251f"), "pattern": "cracks", "pattern_glow": Color("ff6a1a"),
	},
	"territory_frost": {
		"name": "Frostbite", "rarity": "rare", "collection": "ice_snow", "desc": "Frozen tiles laced with ice.",
		"swatch": [Color("dff4ff"), Color("c4e8ff"), Color("7fc8ef")],
		"tile_a": Color("e6f7ff"), "tile_b": Color("c9eaff"), "pattern": "veins",
	},
	"territory_meadow": {
		"name": "Spring Meadow", "rarity": "common", "collection": "nature_garden", "desc": "Fresh green grass for your army to stand on.",
		"swatch": [Color("9fdc6a"), Color("86c955")],
		"tile_a": Color("a5e070"), "tile_b": Color("8ccd5c"), "pattern": "dapple",
	},
	"territory_royal_gold": {
		"name": "Gilded Court", "rarity": "epic", "collection": "fantasy_kingdom", "desc": "Polished gold squares fit for a five-star general.",
		"swatch": [Color("ffe9a8"), Color("f2cf6a"), Color("d9a441")],
		"tile_a": Color("ffe7a0"), "tile_b": Color("f0c95e"), "pattern": "dapple", "shine": 0.6,
	},
	"territory_neon_grid": {
		"name": "Neon Grid", "rarity": "epic", "collection": "cyber_neon", "desc": "Dark panels with a glowing cyan circuit grid.",
		"swatch": [Color("141a33"), Color("1b2244"), Color("2ef6ff")],
		"tile_a": Color("19213d"), "tile_b": Color("141a33"), "pattern": "panel_glow", "pattern_glow": Color("2ef6ff"),
	},
	"territory_sakura": {
		"name": "Sakura Garden", "rarity": "rare", "collection": "sakura_blossom", "desc": "Blossom-pink stones dappled with petals.",
		"swatch": [Color("ffd6e6"), Color("ffc2da"), Color("ff8fb8")],
		"tile_a": Color("ffdbe9"), "tile_b": Color("ffc4dc"), "pattern": "dapple",
	},
	"territory_ocean": {
		"name": "Ocean Tide", "rarity": "rare", "collection": "ocean_water", "desc": "Rippling blue water under your pieces.",
		"swatch": [Color("5fc3e4"), Color("49aed3"), Color("2a7fb0")],
		"tile_a": Color("62c6e6"), "tile_b": Color("48add2"), "pattern": "waves",
	},
	"territory_starfield": {
		"name": "Starfield", "rarity": "legendary", "collection": "space_opera", "desc": "Deep space with twinkling stars.",
		"swatch": [Color("141433"), Color("1b1a40"), Color("ffffff")],
		"tile_a": Color("1a1a40"), "tile_b": Color("131332"), "pattern": "specks", "pattern_glow": Color("ffffff"),
	},
	"territory_toxic": {
		"name": "Toxic Spill", "rarity": "epic", "collection": "zombie_outbreak", "desc": "Bubbling green sludge with glowing seams.",
		"swatch": [Color("7ddc3a"), Color("66c42e"), Color("d4ff3a")],
		"tile_a": Color("5fa82b"), "tile_b": Color("4f9423"), "pattern": "cracks", "pattern_glow": Color("c8ff2e"),
	},
	"territory_desert": {
		"name": "Desert Dunes", "rarity": "common", "collection": "ancient_egypt", "desc": "Wind-rippled sand.",
		"swatch": [Color("f3d79a"), Color("e8c785")],
		"tile_a": Color("f5da9d"), "tile_b": Color("e6c27f"), "pattern": "waves",
	},
	"territory_candy": {
		"name": "Cotton Candy", "rarity": "common", "collection": "cute_candy", "desc": "Pastel pink and sky-blue squares.",
		"swatch": [Color("ffe0f0"), Color("d8f0ff")],
		"tile_a": Color("ffe0f0"), "tile_b": Color("d4efff"),
	},
	"territory_graveyard": {
		"name": "Graveyard Soil", "rarity": "rare", "season": "halloween", "desc": "Dark cracked soil glowing an eerie green.",
		"swatch": [Color("4a3f5e"), Color("3d3350"), Color("7dff9a")],
		"tile_a": Color("4a3f5e"), "tile_b": Color("3d3350"), "pattern": "cracks", "pattern_glow": Color("7dff9a"),
	},
	"territory_fresh_snow": {
		"name": "Fresh Snow", "rarity": "common", "season": "christmas", "desc": "Soft, sparkly new snow on your half.",
		"swatch": [Color("f7fbff"), Color("e2eef9"), Color("bfe3ff")],
		"tile_a": Color("f7fbff"), "tile_b": Color("e2eef9"), "pattern": "dapple",
	},
	"territory_midnight": {
		"name": "Countdown Night", "rarity": "rare", "season": "new_year", "desc": "Your half becomes a starry midnight sky.",
		"swatch": [Color("1f1d3a"), Color("18162f"), Color("ffcf3f")],
		"tile_a": Color("26244a"), "tile_b": Color("1e1c3c"), "pattern": "specks", "pattern_glow": Color("ffd86a"),
	},
	"territory_rose_petals": {
		"name": "Love Letters", "rarity": "common", "season": "valentines", "desc": "Soft pink tiles covered in hearts.",
		"swatch": [Color("ffd6e4"), Color("ffc0d4"), Color("ff4f7b")],
		"tile_a": Color("ffd6e4"), "tile_b": Color("ffc0d4"), "pattern": "hearts",
	},
	"territory_red_scales": {
		"name": "Dragon Scales", "rarity": "rare", "season": "lunar_new_year", "desc": "Your half wears lucky red dragon scales.",
		"swatch": [Color("e8443a"), Color("d6302a"), Color("ffcf3f")],
		"tile_a": Color("e8443a"), "tile_b": Color("d6302a"), "pattern": "scales",
	},
	"territory_wheat_field": {
		"name": "Wheat Field", "rarity": "common", "season": "thanksgiving", "desc": "Golden wheat stubble after the harvest.",
		"swatch": [Color("f2d27a"), Color("e6c05a"), Color("c8941e")],
		"tile_a": Color("f2d27a"), "tile_b": Color("e6c05a"), "pattern": "dapple",
	},
	"territory_beach_sand": {
		"name": "Beach Sand", "rarity": "common", "season": "summer", "desc": "Warm sand rippled by the tide.",
		"swatch": [Color("fbe8b8"), Color("f2d79a"), Color("12b8c4")],
		"tile_a": Color("fbe8b8"), "tile_b": Color("f2d79a"), "pattern": "waves",
	},
	"territory_sunrise": {
		"name": "Golden Sunrise", "rarity": "rare", "season": "kalayaan", "desc": "Warm golden tiles, bright as the morning sun.",
		"swatch": [Color("fff3c0"), Color("ffe68a"), Color("fcd116")],
		"tile_a": Color("fff3c0"), "tile_b": Color("ffe68a"), "pattern": "dapple",
	},
	"territory_banig": {
		"name": "Banig Mat", "rarity": "common", "season": "fiesta", "desc": "A hand-woven sleeping mat in fiesta colours.",
		"swatch": [Color("f5d79e"), Color("e8b870"), Color("ff3d7f")],
		"tile_a": Color("f5d79e"), "tile_b": Color("e8b870"), "pattern": "weave",
	},
	"territory_indigo_waves": {
		"name": "Indigo Waves", "rarity": "rare", "collection": "great_wave", "desc": "Rolling woodblock waves in indigo.",
		"swatch": [Color("5a7abe"), Color("4a6aae")],
		"tile_a": Color("5a7abe"), "tile_b": Color("4a6aae"), "pattern": "seigaiha",
	},
	"territory_ship_planks": {
		"name": "Ship Planks", "rarity": "common", "collection": "treasure_seas", "desc": "The deck of a sturdy ship.",
		"swatch": [Color("b77a45"), Color("a86c3a")],
		"tile_a": Color("b77a45"), "tile_b": Color("a86c3a"), "pattern": "planks",
	},
	"territory_raked_gravel": {
		"name": "Raked Gravel", "rarity": "common", "collection": "samurai_ronin", "desc": "A calm zen garden, freshly raked.",
		"swatch": [Color("e2e2da"), Color("d2d2c8")],
		"tile_a": Color("e2e2da"), "tile_b": Color("d2d2c8"), "pattern": "waves",
	},
	"territory_night_tiles": {
		"name": "Night Tiles", "rarity": "rare", "collection": "ninja_clan", "desc": "Rooftop tiles in the dead of night.",
		"swatch": [Color("48437a"), Color("3e3a6c")],
		"tile_a": Color("48437a"), "tile_b": Color("3e3a6c"), "pattern": "scales",
	},
	"territory_hangar_deck": {
		"name": "Hangar Deck", "rarity": "common", "collection": "giant_robots", "desc": "Riveted deck plating.",
		"swatch": [Color("8a94a6"), Color("7a8496")],
		"tile_a": Color("8a94a6"), "tile_b": Color("7a8496"), "pattern": "panel",
	},
	"territory_scorched_city": {
		"name": "Scorched Street", "rarity": "epic", "collection": "kaiju_attack", "desc": "Cracked asphalt with fire below.",
		"swatch": [Color("4a4f5a"), Color("3f444e"), Color("ff6a1a")],
		"tile_a": Color("4a4f5a"), "tile_b": Color("3f444e"), "pattern": "cracks", "pattern_glow": Color("ff6a1a"),
	},
	"territory_hull_plating": {
		"name": "Hull Plating", "rarity": "rare", "collection": "space_opera", "desc": "White starship hull panels.",
		"swatch": [Color("e2e8f4"), Color("d2dae8")],
		"tile_a": Color("e2e8f4"), "tile_b": Color("d2dae8"), "pattern": "panel",
	},
	"territory_pink_grid": {
		"name": "Sunset Grid", "rarity": "epic", "collection": "synthwave", "desc": "A pink neon grid on violet.",
		"swatch": [Color("2a1048"), Color("22093c"), Color("ff4fa8")],
		"tile_a": Color("2a1048"), "tile_b": Color("22093c"), "pattern": "panel_glow", "pattern_glow": Color("ff4fa8"),
	},
	"territory_pixel_grass": {
		"name": "Pixel Grass", "rarity": "common", "collection": "arcade_8bit", "desc": "Blocky green grass.",
		"swatch": [Color("6fd06a"), Color("5fc05a")],
		"tile_a": Color("6fd06a"), "tile_b": Color("5fc05a"), "pattern": "pixel",
	},
	"territory_dusty_planks": {
		"name": "Dusty Boardwalk", "rarity": "common", "collection": "wild_west", "desc": "A sun-bleached boardwalk.",
		"swatch": [Color("d8b070"), Color("c8a060")],
		"tile_a": Color("d8b070"), "tile_b": Color("c8a060"), "pattern": "planks",
	},
	"territory_copper_plates": {
		"name": "Copper Plates", "rarity": "rare", "collection": "steampunk", "desc": "Riveted copper sheets.",
		"swatch": [Color("c87a3a"), Color("b86c30")],
		"tile_a": Color("c87a3a"), "tile_b": Color("b86c30"), "pattern": "panel",
	},
	"territory_frost_runes": {
		"name": "Frost Runes", "rarity": "rare", "collection": "norse_vikings", "desc": "Frozen stone carved with runes.",
		"swatch": [Color("dfe8f0"), Color("cfdce8")],
		"tile_a": Color("dfe8f0"), "tile_b": Color("cfdce8"), "pattern": "glyphs",
	},
	"territory_lapis_gold": {
		"name": "Lapis & Gold", "rarity": "epic", "collection": "ancient_egypt", "desc": "Deep blue lapis flecked with gold.",
		"swatch": [Color("2f5fbf"), Color("2a54ab"), Color("f2c14e")],
		"tile_a": Color("2f5fbf"), "tile_b": Color("2a54ab"), "pattern": "specks", "pattern_glow": Color("f2c14e"),
	},
	"territory_cloud_marble": {
		"name": "Cloud Marble", "rarity": "rare", "collection": "greek_gods", "desc": "Soft white marble, light as a cloud.",
		"swatch": [Color("f6f8ff"), Color("e6ecf8")],
		"tile_a": Color("f6f8ff"), "tile_b": Color("e6ecf8"), "pattern": "veins",
	},
	"territory_moss_fireflies": {
		"name": "Firefly Moss", "rarity": "epic", "collection": "philippine_myths", "desc": "Forest moss twinkling with fireflies.",
		"swatch": [Color("5a8a3a"), Color("4f7f32"), Color("c8ff6a")],
		"tile_a": Color("5a8a3a"), "tile_b": Color("4f7f32"), "pattern": "specks", "pattern_glow": Color("c8ff6a"),
	},
	"territory_comic_panels": {
		"name": "Comic Panels", "rarity": "common", "collection": "comic_hero", "desc": "Clean comic-book dots.",
		"swatch": [Color("ffffff"), Color("f0f0f0")],
		"tile_a": Color("ffffff"), "tile_b": Color("f0f0f0"), "pattern": "halftone",
	},
	"territory_stardust_lilac": {
		"name": "Stardust Lilac", "rarity": "rare", "collection": "magical_sparkle", "desc": "Lilac stone full of sparkles.",
		"swatch": [Color("e6d4ff"), Color("dcc6ff"), Color("ffffff")],
		"tile_a": Color("e6d4ff"), "tile_b": Color("dcc6ff"), "pattern": "specks", "pattern_glow": Color("ffffff"),
	},
	"territory_led_floor": {
		"name": "LED Floor", "rarity": "epic", "collection": "concert_stage", "desc": "A stage floor of cyan LED squares.",
		"swatch": [Color("221c44"), Color("1a1438"), Color("3ad6ff")],
		"tile_a": Color("221c44"), "tile_b": Color("1a1438"), "pattern": "panel_glow", "pattern_glow": Color("3ad6ff"),
	},
	"territory_skate_concrete": {
		"name": "Skate Concrete", "rarity": "common", "collection": "street_graffiti", "desc": "Smooth skate-park concrete.",
		"swatch": [Color("c9ccd2"), Color("bcc0c8")],
		"tile_a": Color("c9ccd2"), "tile_b": Color("bcc0c8"), "pattern": "dapple",
	},
	# --- Wave 4: coloured pattern territories (LookPatterns) ---
	"territory_banig_diamonds": {
		"name": "Banig Diamonds", "rarity": "rare", "collection": "pinoy_life", "desc": "A woven sleeping mat with dyed strips stepping into diamonds on every square.",
		"swatch": [Color("f2d8a0"), Color("e8344e"), Color("27a86a"), Color("6a2ad6")],
		"tile_a": Color("f2d8a0"), "tile_b": Color("ecd29a"), "pattern": "banig",
		"pattern_colors": [Color("e8344e"), Color("27a86a"), Color("6a2ad6")],
	},
	"territory_sawali": {
		"name": "Sawali Weave", "rarity": "common", "collection": "pinoy_life", "desc": "Light and dark bamboo strips woven like a bahay kubo's walls.",
		"swatch": [Color("e8cf98"), Color("b89458")],
		"tile_a": Color("e8cf98"), "tile_b": Color("e2c890"), "pattern": "sawali",
		"pattern_colors": [Color("b89458")],
	},
	"territory_malong": {
		"name": "Malong Plaid", "rarity": "rare", "collection": "pinoy_life", "desc": "A bright woven malong: bold bands of colour crossing in a fine twill.",
		"swatch": [Color("2a3a8a"), Color("e8344e"), Color("ffcf3f"), Color("27a86a")],
		"tile_a": Color("2a3a8a"), "tile_b": Color("2a3a8a"), "pattern": "plaid",
		"pattern_colors": [Color("e8344e"), Color("ffcf3f"), Color("ffffff"), Color("27a86a")],
	},
	"territory_rice_paddies": {
		"name": "Rice Paddies", "rarity": "epic", "collection": "pinoy_life", "desc": "Terraced paddies following the hillside: rows of rice, earthen dikes and flooded fields catching the sky.",
		"swatch": [Color("5fae3a"), Color("8fd85a"), Color("9ac8d8"), Color("8a6a3a")],
		"tile_a": Color("5fae3a"), "tile_b": Color("5fae3a"), "pattern": "paddies",
		"pattern_colors": [Color("8a6a3a"), Color("4a8a2a"), Color("8fd85a"), Color("9ac8d8")],
	},
	"territory_sampaguita": {
		"name": "Sampaguita", "rarity": "rare", "collection": "pinoy_life", "desc": "Little white jasmine flowers and buds among dark leaves.",
		"swatch": [Color("2f5a2a"), Color("ffffff"), Color("5a9a42"), Color("fff2a8")],
		"tile_a": Color("2f5a2a"), "tile_b": Color("2a5226"), "pattern": "jasmine",
		"pattern_colors": [Color("ffffff"), Color("3f7a32"), Color("5a9a42"), Color("fff2a8")],
	},
	"territory_sandbags": {
		"name": "Sandbag Wall", "rarity": "common", "collection": "military_classic", "desc": "Stuffed sandbags stacked in rows, stitched and tied.",
		"swatch": [Color("c8b080"), Color("8a7450"), Color("4a3e2a")],
		"tile_a": Color("c8b080"), "tile_b": Color("c0a878"), "pattern": "sandbags",
		"pattern_colors": [Color("8a7450"), Color("4a3e2a"), Color("7a6a4a")],
	},
	"territory_tread_plate": {
		"name": "Tread Plate", "rarity": "common", "collection": "giant_robots", "desc": "Brushed steel with raised non-slip diamonds.",
		"swatch": [Color("9aa4b4"), Color("5a6474")],
		"tile_a": Color("9aa4b4"), "tile_b": Color("929cac"), "pattern": "treadplate", "shine": 0.35,
		"pattern_colors": [Color("5a6474")],
	},
	"territory_lily_pond": {
		"name": "Lily Pond", "rarity": "rare", "collection": "nature_garden", "desc": "Lily pads and pink water lilies floating on a calm pond.",
		"swatch": [Color("3f8aa8"), Color("5fae4a"), Color("ff9ec7")],
		"tile_a": Color("3f8aa8"), "tile_b": Color("3a84a2"), "pattern": "lily",
		"pattern_colors": [Color("5fae4a"), Color("3f7a32"), Color("ff9ec7"), Color("ffd23f")],
	},
	"territory_sea_glass": {
		"name": "Sea Glass", "rarity": "rare", "collection": "ocean_water", "desc": "Frosted pebbles of sea glass bedded in pale sand.",
		"swatch": [Color("e8d8b0"), Color("7fe0d6"), Color("3f7ad6"), Color("e8b860")],
		"tile_a": Color("e8d8b0"), "tile_b": Color("e2d0a6"), "pattern": "pebbles", "shine": 0.3,
		"pattern_colors": [Color("7fe0d6"), Color("a8e8b8"), Color("3f7ad6"), Color("e8b860")],
	},
	"territory_hex_grid": {
		"name": "Hex Grid", "rarity": "epic", "collection": "cyber_neon", "desc": "Dark panels laced with a glowing hexagon grid, a few cells lit.",
		"swatch": [Color("10162e"), Color("2ef6ff"), Color("ffffff")],
		"tile_a": Color("10162e"), "tile_b": Color("0e1428"), "pattern": "hexgrid",
		"pattern_colors": [Color("2ef6ff"), Color("ffffff"), Color("3ad6ff")], "glow_slots": [1, 2, 3], "glow_energy": 1.4,
	},
	"territory_witch_brew": {
		"name": "Witch's Brew", "rarity": "rare", "season": "halloween", "desc": "A bubbling green cauldron brew with purple swirls.",
		"swatch": [Color("3a6a2a"), Color("a8ff5a"), Color("8a3ad6")],
		"tile_a": Color("3a6a2a"), "tile_b": Color("345f26"), "pattern": "bubbles",
		"pattern_colors": [Color("a8ff5a"), Color("4f8a3a"), Color("8a3ad6")], "glow_slots": [1, 7], "glow_energy": 0.8,
	},
	"territory_gift_wrap": {
		"name": "Gift Wrap", "rarity": "common", "season": "christmas", "desc": "Dotted wrapping paper with a ribbon and bow on every square.",
		"swatch": [Color("2f8f4e"), Color("d62f3a"), Color("ffcf3f")],
		"tile_a": Color("2f8f4e"), "tile_b": Color("2a8446"), "pattern": "giftwrap",
		"pattern_colors": [Color("d62f3a"), Color("8fd06b"), Color("ffcf3f"), Color("ffffff")],
	},
	"territory_patchwork": {
		"name": "Patchwork Quilt", "rarity": "rare", "season": "thanksgiving", "desc": "Pinwheel quilt blocks in autumn fabrics, stitched by hand.",
		"swatch": [Color("f6e6c8"), Color("c8641e"), Color("7a8a3a"), Color("a8341c")],
		"tile_a": Color("f6e6c8"), "tile_b": Color("f2dfbe"), "pattern": "quilt",
		"pattern_colors": [Color("c8641e"), Color("d8b46a"), Color("7a8a3a"), Color("a8341c"), Color("3f6a8a")],
	},
	"territory_watermelon": {
		"name": "Watermelon", "rarity": "common", "season": "summer", "desc": "Juicy watermelon, seeds and all.",
		"swatch": [Color("ff5a6a"), Color("1d1736"), Color("ff8a96")],
		"tile_a": Color("ff5a6a"), "tile_b": Color("f85464"), "pattern": "seeds",
		"pattern_colors": [Color("1d1736"), Color("ff8a96"), Color("f6e8c8")],
	},
	"territory_eight_rays": {
		"name": "Eight Rays", "rarity": "rare", "season": "kalayaan", "desc": "Blue and red squares, each with a golden eight-rayed sun and little stars.",
		"swatch": [Color("0038a8"), Color("ce1126"), Color("fcd116")],
		"tile_a": Color("0038a8"), "tile_b": Color("ce1126"), "pattern": "sun8",
		"pattern_colors": [Color("fcd116"), Color("ffe98a"), Color("fffdf5")],
	},
	"territory_terrazzo": {
		"name": "Terrazzo", "rarity": "common", "collection": "classics", "desc": "Polished terrazzo: stone chips of every size and colour set in pale cement.",
		"swatch": [Color("ece8e0"), Color("c8644a"), Color("3a5a8a"), Color("e8b84a")],
		"tile_a": Color("ece8e0"), "tile_b": Color("e4e0d6"), "pattern": "terrazzo", "shine": 0.25,
		"pattern_colors": [Color("c8644a"), Color("3a5a8a"), Color("e8b84a"), Color("5a7a5a"), Color("2a2a2a")],
	},
	"territory_greek_key": {
		"name": "Greek Key", "rarity": "rare", "collection": "greek_gods", "desc": "Terracotta and cream squares painted with a black running meander.",
		"swatch": [Color("d8743a"), Color("e8dcc4"), Color("1d1736")],
		"tile_a": Color("d8743a"), "tile_b": Color("e8dcc4"), "pattern": "meander",
		"pattern_colors": [Color("1d1736")],
	},
	"territory_fallen_leaves": {
		"name": "Fallen Leaves", "rarity": "common", "collection": "nature_garden", "desc": "Red, orange and gold leaves scattered over the forest floor.",
		"swatch": [Color("5a3e2a"), Color("d8341c"), Color("ff8a1f"), Color("ffcf3f")],
		"tile_a": Color("5a3e2a"), "tile_b": Color("54392a"), "pattern": "leaves",
		"pattern_colors": [Color("d8341c"), Color("ff8a1f"), Color("ffcf3f"), Color("8a4a1e"), Color("3a2a1a")],
	},
	"territory_treasure_hoard": {
		"name": "Treasure Hoard", "rarity": "legendary", "collection": "royal_gold", "desc": "Your half is a heap of gold coins with rubies and emeralds in it.",
		"swatch": [Color("a8741a"), Color("ffcf3f"), Color("e8344e"), Color("27c98f")],
		"tile_a": Color("a8741a"), "tile_b": Color("a06e18"), "pattern": "hoard", "shine": 0.5,
		"pattern_colors": [Color("ffcf3f"), Color("d49a1a"), Color("e8344e"), Color("27c98f")],
	},
	"territory_dry_riverbed": {
		"name": "Dry Riverbed", "rarity": "common", "collection": "wild_west", "desc": "Sun-baked mud cracked into curling plates.",
		"swatch": [Color("c8a070"), Color("6a4a2a")],
		"tile_a": Color("c8a070"), "tile_b": Color("c09868"), "pattern": "mudcracks",
		"pattern_colors": [Color("6a4a2a")],
	},
	"territory_chainmail": {
		"name": "Chain Mail", "rarity": "rare", "collection": "fantasy_kingdom", "desc": "Interlocking steel rings, polished to a shine.",
		"swatch": [Color("2a2d38"), Color("b8c0cc")],
		"tile_a": Color("2a2d38"), "tile_b": Color("262934"), "pattern": "chainmail", "shine": 0.4,
		"pattern_colors": [Color("b8c0cc")],
	},
	"territory_valentine_lace": {
		"name": "Valentine Lace", "rarity": "rare", "season": "valentines", "desc": "Paper-lace doilies on red and pink, with a heart or a flower in each.",
		"swatch": [Color("c8243e"), Color("e8607a"), Color("fff6f0")],
		"tile_a": Color("c8243e"), "tile_b": Color("e8607a"), "pattern": "doily",
		"pattern_colors": [Color("fff6f0"), Color("ff4f7b"), Color("ffcf3f")],
	},
	"territory_cobblestone": {
		"name": "Cobblestone", "rarity": "common", "collection": "classics", "desc": "Rounded old cobblestones with moss in the cracks.",
		"swatch": [Color("a8a4a0"), Color("8a8680"), Color("5a8a3a")],
		"tile_a": Color("a8a4a0"), "tile_b": Color("a09c98"), "pattern": "cobbles",
		"pattern_colors": [Color("8a8680"), Color("4a4440"), Color("5a8a3a")],
	},
	"territory_snow_tracks": {
		"name": "Snow Tracks", "rarity": "common", "collection": "ice_snow", "desc": "Fresh snow with boot prints and paw prints wandering across it.",
		"swatch": [Color("f6fbff"), Color("a8c8e8")],
		"tile_a": Color("eef6ff"), "tile_b": Color("e6f0fc"), "pattern": "tracks",
		"pattern_colors": [Color("7f9fcf"), Color("c8daf0")],
	},
	"territory_storm_front": {
		"name": "Storm Front", "rarity": "epic", "collection": "sky_weather", "desc": "Billowing storm clouds over your half, with lightning crackling through.",
		"swatch": [Color("3a3f5a"), Color("6a7090"), Color("fff36b")],
		"tile_a": Color("3a3f5a"), "tile_b": Color("363b55"), "pattern": "bolts",
		"pattern_colors": [Color("5a6080"), Color("fff36b"), Color("ffd23f")], "glow_slots": [2, 3], "glow_energy": 1.3,
	},
	# --- World Cultures (WorldCultures) ---
	"territory_koi_pond": {
		"name": "Koi Waters", "rarity": "rare", "collection": "world_japan", "desc": "Cool green water where koi glide between the lily pads.",
		"swatch": [Color("4fb0bc"), Color("ff7a2a"), Color("5aa84a")],
		"tile_a": Color("4fb0bc"), "tile_b": Color("48a8b6"), "pattern": "koi_pond",
		"pattern_colors": [Color("5aa84a"), Color("2f6a3a"), Color("ff7a2a"), Color("ffcf3f")],
	},
	"territory_calcadao": {
		"name": "Wave Promenade", "rarity": "rare", "collection": "world_brazil", "desc": "Black and white stones laid in rolling waves, like a seaside promenade.",
		"swatch": [Color("f4f0e6"), Color("2a2a30")],
		"tile_a": Color("f4f0e6"), "tile_b": Color("eee8dc"), "pattern": "calcada",
		"pattern_colors": [Color("2a2a30")],
	},
	"territory_khokhloma": {
		"name": "Khokhloma", "rarity": "rare", "collection": "world_russia", "desc": "Golden vines and clusters of red berries painted on black lacquer.",
		"swatch": [Color("1d1a1e"), Color("e8b43a"), Color("d8342c")],
		"tile_a": Color("1d1a1e"), "tile_b": Color("231e22"), "pattern": "khokhloma",
		"pattern_colors": [Color("e8b43a"), Color("f0d070"), Color("d8342c")],
	},
	"territory_bunga_raya": {
		"name": "Hibiscus Batik", "rarity": "rare", "collection": "world_malaysia", "desc": "Big red hibiscus flowers and leaves drawn in wax lines on a cool teal cloth.",
		"swatch": [Color("1f8a82"), Color("e8243e"), Color("2f8a3a")],
		"tile_a": Color("1f8a82"), "tile_b": Color("1a7e78"), "pattern": "hibiscus",
		"pattern_colors": [Color("e8243e"), Color("8a0a1e"), Color("3fa04a"), Color("ffcf3f")],
	},
	"territory_parang": {
		"name": "Parang Batik", "rarity": "rare", "collection": "world_indonesia", "desc": "Diagonal bands of flowing parang curls in brown, indigo and cream.",
		"swatch": [Color("f2e4c8"), Color("7a4422"), Color("26406e")],
		"tile_a": Color("f2e4c8"), "tile_b": Color("ecdcbc"), "pattern": "parang",
		"pattern_colors": [Color("7a4422"), Color("2a1a0e"), Color("26406e"), Color("e6d2a8")],
	},
	"territory_rangoli": {
		"name": "Rangoli Tiles", "rarity": "rare", "collection": "world_india", "desc": "A round flower of coloured powder on every square, ringed with white dots.",
		"swatch": [Color("f6e6d0"), Color("ff3d8a"), Color("ff8a1f"), Color("27b86a")],
		"tile_a": Color("f6e6d0"), "tile_b": Color("f0dcc4"), "pattern": "rangoli",
		"pattern_colors": [Color("ff3d8a"), Color("ff8a1f"), Color("ffd23f"), Color("27b86a")],
	},
	"territory_calavera": {
		"name": "Sugar Skulls", "rarity": "rare", "collection": "world_mexico", "desc": "A smiling sugar-skull pattern painted on every square, with flower eyes and a heart nose, in candy colours.",
		"swatch": [Color("6a3ab8"), Color("fff8f0"), Color("ff3d8a"), Color("ffc83a")],
		"tile_a": Color("6a3ab8"), "tile_b": Color("5f34a8"), "pattern": "calavera",
		"pattern_colors": [Color("ff3d8a"), Color("e8242e"), Color("ffc83a"), Color("27c98f")],
	},
	"territory_hanji_window": {
		"name": "Hanji Window", "rarity": "rare", "collection": "world_korea", "desc": "Warm paper glowing behind a wooden window lattice of squares and diamonds.",
		"swatch": [Color("f4e4b8"), Color("5a3a24"), Color("c8302a")],
		"tile_a": Color("f4e4b8"), "tile_b": Color("eedcae"), "pattern": "lattice",
		"pattern_colors": [Color("6a4428"), Color("c8302a")],
	},
	"territory_lotus_pond": {
		"name": "Lotus Pond", "rarity": "rare", "collection": "world_thailand", "desc": "Pink lotus flowers and buds among round pads on clear teal water.",
		"swatch": [Color("3aa8a8"), Color("ff8ab8"), Color("4f9a3a")],
		"tile_a": Color("3aa8a8"), "tile_b": Color("34a0a0"), "pattern": "lotus",
		"pattern_colors": [Color("ff8ab8"), Color("ffc0d8"), Color("4f9a3a"), Color("ffd23f")],
	},
	"territory_karst_bay": {
		"name": "Karst Bay", "rarity": "rare", "collection": "world_vietnam", "desc": "Jade water, rounded limestone islands crowned in green and little red-sailed junks.",
		"swatch": [Color("4aa0a0"), Color("8a9a88"), Color("c8402a")],
		"tile_a": Color("4aa0a0"), "tile_b": Color("449898"), "pattern": "karst_bay",
		"pattern_colors": [Color("8a9a88"), Color("3a8a4a"), Color("c8402a"), Color("5a3420")],
	},
	"territory_plum_blossom": {
		"name": "Plum Blossom", "rarity": "rare", "collection": "world_china", "desc": "Ink-black branches with red and pink plum blossoms on rice paper.",
		"swatch": [Color("f6efe0"), Color("2a2222"), Color("e83a5a")],
		"tile_a": Color("f6efe0"), "tile_b": Color("f0e8d6"), "pattern": "plum",
		"pattern_colors": [Color("2a2222"), Color("e83a5a"), Color("ffd23f"), Color("ff9ab8")],
	},
	"territory_olive_grove": {
		"name": "Olive Grove", "rarity": "rare", "collection": "world_italy", "desc": "Silvery olive sprigs hung with green and black olives on pale sage.",
		"swatch": [Color("e8e6cc"), Color("6a8a4a"), Color("3a2a3a")],
		"tile_a": Color("e8e6cc"), "tile_b": Color("e0dec0"), "pattern": "olive_branch",
		"pattern_colors": [Color("6a5038"), Color("6a8a4a"), Color("a8b890"), Color("3a2a3a"), Color("8a9a3a")],
	},
	"territory_lavender_linen": {
		"name": "Lavender Linen", "rarity": "rare", "collection": "world_france", "desc": "Bunches of lavender tied with a ribbon and loose buds on undyed linen.",
		"swatch": [Color("ece4d4"), Color("8a6ad0"), Color("6a8a4a")],
		"tile_a": Color("ece4d4"), "tile_b": Color("e6dccc"), "pattern": "lavender",
		"pattern_colors": [Color("8a6ad0"), Color("6a8a4a"), Color("b89ae8"), Color("c8a050"), Color("c8baa4")],
	},
	"territory_orange_grove": {
		"name": "Orange Grove", "rarity": "rare", "collection": "world_spain", "desc": "Oranges among glossy leaves with white orange blossom, on warm cream.",
		"swatch": [Color("f6ead4"), Color("f08a1a"), Color("2f7a3a")],
		"tile_a": Color("f6ead4"), "tile_b": Color("f0e2c8"), "pattern": "oranges",
		"pattern_colors": [Color("f08a1a"), Color("2f7a3a"), Color("fffaf0"), Color("f2c83a"), Color("c8a070")],
	},
	"territory_cottage_roses": {
		"name": "Cottage Roses", "rarity": "rare", "collection": "world_uk", "desc": "Big cabbage roses in pinks with leaves and little blue flowers, like a cottage armchair's chintz.",
		"swatch": [Color("f8f0e0"), Color("ff8ab0"), Color("4a8a4a")],
		"tile_a": Color("f8f0e0"), "tile_b": Color("f2e8d4"), "pattern": "chintz",
		"pattern_colors": [Color("ff8ab0"), Color("d8406a"), Color("6a9ae8"), Color("4a8a4a"), Color("f0c040")],
	},
	"territory_fir_forest": {
		"name": "Fir Forest", "rarity": "rare", "collection": "world_germany", "desc": "Little fir trees, pine cones and moss flowers on the dark forest floor.",
		"swatch": [Color("4a6a3a"), Color("1f4a32"), Color("8a5a34")],
		"tile_a": Color("5a7a44"), "tile_b": Color("527240"), "pattern": "firs",
		"pattern_colors": [Color("1f4a32"), Color("2f6a3a"), Color("f6f0d8"), Color("6a4028"), Color("b88a5a")],
	},
	"territory_tulip_fields": {
		"name": "Tulip Fields", "rarity": "rare", "collection": "world_netherlands", "desc": "Row after row of tulips in bands of red, yellow, pink and purple, with green leaves between.",
		"swatch": [Color("e8243a"), Color("ffd23f"), Color("4a9a3a")],
		"tile_a": Color("dcecc4"), "tile_b": Color("d4e6ba"), "pattern": "tulips",
		"pattern_colors": [Color("e8243a"), Color("ffd23f"), Color("ff7ab0"), Color("4a9a3a"), Color("8a4ad6")],
	},
	"territory_green_patchwork": {
		"name": "Stone Fields", "rarity": "rare", "collection": "world_ireland", "desc": "Fields in every green, and one of barley, divided by grey dry-stone walls, with white sheep dotted about.",
		"swatch": [Color("5aa84a"), Color("9a9a92"), Color("f6f2e6")],
		"tile_a": Color("5aa84a"), "tile_b": Color("54a046"), "pattern": "stone_fields",
		"pattern_colors": [Color("3f8a3a"), Color("7ac05a"), Color("a0a098"), Color("d8c870")],
	},
	"territory_kilim": {
		"name": "Kilim Weave", "rarity": "rare", "collection": "world_turkey", "desc": "A flat-woven rug of stepped diamonds in madder red, cream, indigo and ochre, with zigzag bands between the rows.",
		"swatch": [Color("a8282a"), Color("f2e6c8"), Color("2a3a7a")],
		"tile_a": Color("a8282a"), "tile_b": Color("a02428"), "pattern": "kilim",
		"pattern_colors": [Color("f2e6c8"), Color("2a3a7a"), Color("e0a030"), Color("3a1a14")],
	},
	"territory_manta_stripes": {
		"name": "Manta Stripes", "rarity": "rare", "collection": "world_peru", "desc": "A hand-woven market blanket: bands of red, magenta, orange and turquoise between fine stripes, with rows of little diamonds and a zigzag.",
		"swatch": [Color("d8302a"), Color("c8306a"), Color("1a8a8a")],
		"tile_a": Color("d8302a"), "tile_b": Color("d02c28"), "pattern": "manta",
		"pattern_colors": [Color("c8306a"), Color("f2b42a"), Color("1a8a8a"), Color("f07a2a"), Color("3a1a14")],
	},
	"territory_jacaranda": {
		"name": "Jacaranda Bloom", "rarity": "rare", "collection": "world_argentina", "desc": "Clusters of violet trumpet flowers with white throats and feathery green leaves, with fallen petals all around.",
		"swatch": [Color("a07ae0"), Color("e8e0f4"), Color("5a9a48")],
		"tile_a": Color("e8e0f2"), "tile_b": Color("e2daee"), "pattern": "jacaranda",
		"pattern_colors": [Color("8a62d0"), Color("c0a8ec"), Color("5a9a48"), Color("a07ae0"), Color("4a3a34")],
	},
	"territory_cherry_lattice": {
		"name": "Cherry Lattice", "rarity": "rare", "collection": "world_usa", "desc": "Golden pie-crust strips woven over and under, sparkling with sugar, with plump cherries showing between them.",
		"swatch": [Color("e0a050"), Color("b81c2a"), Color("fbf8f0")],
		"tile_a": Color("b81c2a"), "tile_b": Color("ae1a28"), "pattern": "pie_lattice",
		"pattern_colors": [Color("e8a858"), Color("6a0a14"), Color("b8702a"), Color("ffffff"), Color("ffffff")],
	},
	"territory_birch_bark": {
		"name": "Birch Bark", "rarity": "rare", "collection": "world_canada", "desc": "Creamy white birch bark with dark marks running across it, grey patches and curls of peeling bark.",
		"swatch": [Color("f4f0e6"), Color("2a2624"), Color("b8b4ac")],
		"tile_a": Color("f2eee4"), "tile_b": Color("ece8de"), "pattern": "birch_bark",
		"pattern_colors": [Color("2a2624"), Color("c4beb4"), Color("8a8680"), Color("e8a860"), Color("ffffff")],
	},
	"territory_palm_fronds": {
		"name": "Palm Fronds", "rarity": "rare", "collection": "world_caribbean", "desc": "Feathery palm fronds in two greens over warm sand, with little pink shells.",
		"swatch": [Color("3a9a4a"), Color("f4e0b0"), Color("ff9ab0")],
		"tile_a": Color("f4e0b0"), "tile_b": Color("eed8a8"), "pattern": "palm_fronds",
		"pattern_colors": [Color("3a9a4a"), Color("5ab858"), Color("2a6a3a"), Color("ff9ab0"), Color("c86a7a")],
	},
	"territory_red_sand": {
		"name": "Red Sand", "rarity": "rare", "collection": "world_australia", "desc": "Rippled red desert sand with pebbles and spiky tufts of gold-green spinifex.",
		"swatch": [Color("d07a48"), Color("a8502e"), Color("c8b860")],
		"tile_a": Color("d07a48"), "tile_b": Color("c87244"), "pattern": "red_sand",
		"pattern_colors": [Color("a8502e"), Color("c8b860"), Color("8a9a4a"), Color("ffffff"), Color("ffffff")],
	},
	"territory_fern_fronds": {
		"name": "Fern Fronds", "rarity": "rare", "collection": "world_nz", "desc": "Fern fronds in fresh and deep greens over the dark forest floor.",
		"swatch": [Color("2a4a30"), Color("5aaa44"), Color("3a8a34")],
		"tile_a": Color("2f5236"), "tile_b": Color("2d4e34"), "pattern": "fern_fronds",
		"pattern_colors": [Color("6ab854"), Color("8ad064"), Color("4a7a3a"), Color("5a7a44"), Color("ffffff")],
	},
	"territory_island_print": {
		"name": "Island Print", "rarity": "rare", "collection": "world_polynesia", "desc": "A breezy print of big split leaves and plumeria flowers on deep sea blue.",
		"swatch": [Color("1a4a7a"), Color("3a9a5a"), Color("fbf6ee")],
		"tile_a": Color("1a4a7a"), "tile_b": Color("184676"), "pattern": "island_print",
		"pattern_colors": [Color("ff9ab0"), Color("f8c840"), Color("3a9a5a"), Color("8ac870"), Color("38c0c8")],
	},
	"territory_mint_roses": {
		"name": "Mint & Roses", "rarity": "rare", "collection": "world_morocco", "desc": "Pink garden roses with their leaves and sprigs of fresh mint, little stars between them, on warm terracotta.",
		"swatch": [Color("c8704a"), Color("f06a9a"), Color("3aa040")],
		"tile_a": Color("c8704a"), "tile_b": Color("c06a46"), "pattern": "mint_roses",
		"pattern_colors": [Color("f48ab0"), Color("c83a6a"), Color("3a8a3a"), Color("5ab048"), Color("f6ecd8")],
	},
	"territory_acacia_dusk": {
		"name": "Acacia Dusk", "rarity": "rare", "collection": "world_kenya", "desc": "Flat-topped acacias and giraffes in silhouette against a sunset sky, with low golden suns and tufts of grass.",
		"swatch": [Color("e8783a"), Color("3a1e14"), Color("fbd870")],
		"tile_a": Color("e8783a"), "tile_b": Color("e27236"), "pattern": "acacia_dusk",
		"pattern_colors": [Color("3a1e14"), Color("8a3a1a"), Color("fbd870"), Color("f2a040"), Color("f8f2e0")],
	},
	"territory_wax_print": {
		"name": "Wax Print", "rarity": "rare", "collection": "world_nigeria", "desc": "A bold print of our own: big ringed circles, half-moon leaves and clusters of dots in orange, teal, gold and fuchsia on deep blue.",
		"swatch": [Color("1a3a7a"), Color("f07a1a"), Color("1aa8a0")],
		"tile_a": Color("1a3a7a"), "tile_b": Color("183876"), "pattern": "wax_print",
		"pattern_colors": [Color("f07a1a"), Color("1aa8a0"), Color("f6c81e"), Color("e0408a"), Color("f7f5ee")],
	},
	"territory_painted_houses": {
		"name": "Painted Houses", "rarity": "rare", "collection": "world_south_africa", "desc": "Terraces of little flat-roofed houses painted pink, lime, turquoise, yellow and violet, with white-framed windows and dark doors.",
		"swatch": [Color("f070a0"), Color("a8d040"), Color("2ab8c0")],
		"tile_a": Color("8aa8c8"), "tile_b": Color("86a4c4"), "pattern": "painted_houses",
		"pattern_colors": [Color("f070a0"), Color("a8d040"), Color("2ab8c0"), Color("f6c830"), Color("9a6ad8")],
	},
	"territory_cocoa_grove": {
		"name": "Cocoa Grove", "rarity": "rare", "collection": "world_ghana", "desc": "Ridged cocoa pods in gold, orange and maroon among glossy leaves, with little white flowers, on deep green.",
		"swatch": [Color("1e5a34"), Color("f2b420"), Color("8a2a3a")],
		"tile_a": Color("1e5a34"), "tile_b": Color("1c5632"), "pattern": "cocoa_grove",
		"pattern_colors": [Color("f2b420"), Color("f07a1a"), Color("8a2a3a"), Color("3a8a42"), Color("6a4a2a")],
	},
	"territory_coffee_cherry": {
		"name": "Coffee Cherry", "rarity": "rare", "collection": "world_ethiopia", "desc": "Sprigs of glossy coffee leaves with clusters of red and golden cherries and little white starry flowers, on deep green.",
		"swatch": [Color("1e4a2e"), Color("d8302a"), Color("f0b030")],
		"tile_a": Color("1e4a2e"), "tile_b": Color("1c462c"), "pattern": "coffee_cherry",
		"pattern_colors": [Color("d8302a"), Color("f0b030"), Color("3a8a42"), Color("2a6a34"), Color("6a4a2a")],
	},
	"territory_vanilla_vine": {
		"name": "Vanilla Vine", "rarity": "rare", "collection": "world_madagascar", "desc": "Climbing vanilla with pale green-gold orchid flowers, long dark pods and glossy leaves, on soft cream.",
		"swatch": [Color("f6eed8"), Color("e8ecb0"), Color("3a2418")],
		"tile_a": Color("f6eed8"), "tile_b": Color("f2e8d0"), "pattern": "vanilla_vine",
		"pattern_colors": [Color("e8ecb0"), Color("4a2e1e"), Color("4a9a3a"), Color("3a7a34"), Color("f6d860")],
	},
	"territory_dune_ripples": {
		"name": "Dune Ripples", "rarity": "rare", "collection": "world_arabia", "desc": "Wind-rippled golden sand over long dune ridges, lit on one side and shaded on the other.",
		"swatch": [Color("e8c080"), Color("c89858"), Color("fbe8b8")],
		"tile_a": Color("e8c080"), "tile_b": Color("e4bc7c"), "pattern": "dune_ripples",
		"pattern_colors": [Color("c89858"), Color("fbe8b8")],
	},
}

## Each skin has a light team (white) and a dark team (black) so sides read at a glance.
## body: the plaque; base: team accent stand; ink: emblem; label / label_outline: rank text;
## shine: toon highlight strength; glow: emission on the body; pattern / pattern_glow: procedural
## texture (coloured LookPatterns ones take pattern_colors, glow_slots, glow_energy, pattern_scale);
## outline / outline_glow: coloured (neon) outline instead of ink.
const PIECE_SKINS := {
	"pieces_classic_wood": {
		"name": "Classic Wooden Tokens", "rarity": "common", "collection": "classics", "desc": "Cream and plum toy blocks.",
		"swatch": [Color("fff0cf"), Color("3fa9ff"), Color("3d3760"), Color("ff4f72")],
		"white": {"body": Color("fff0cf"), "base": Color("3fa9ff"), "ink": Color("ffa400"), "label": Color("2a2350"), "label_outline": Color("fff3d6"), "shine": 0.25},
		"black": {"body": Color("3d3760"), "base": Color("ff4f72"), "ink": Color("ffc93c"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.25},
	},
	"pieces_brass_gold": {
		"name": "Polished Brass/Gold", "rarity": "rare", "collection": "royal_gold", "desc": "Gleaming brass against gunmetal.",
		"swatch": [Color("ffcd4a"), Color("ff7a3d"), Color("4f5a74"), Color("8f6dff")],
		"white": {"body": Color("ffcd4a"), "base": Color("ff7a3d"), "ink": Color("ff3f5e"), "label": Color("6b3600"), "label_outline": Color("ffe9a8"), "shine": 0.9},
		"black": {"body": Color("4f5a74"), "base": Color("8f6dff"), "ink": Color("ffd54a"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.8},
	},
	"pieces_holo_glass": {
		"name": "Holographic Glass", "rarity": "epic", "collection": "cyber_neon", "desc": "Glowing cyan and magenta glass.",
		"swatch": [Color("7ff4ff"), Color("1b9cff"), Color("ff8ae0"), Color("b84dff")],
		"white": {"body": Color("7ff4ff"), "base": Color("1b9cff"), "ink": Color("1c47d6"), "label": Color("0b2f6b"), "label_outline": Color("e8fdff"), "shine": 0.6, "glow": Color("2ee6ff")},
		"black": {"body": Color("ff8ae0"), "base": Color("b84dff"), "ink": Color("ffffff"), "label": Color("ffffff"), "label_outline": Color("4a0f4a"), "shine": 0.6, "glow": Color("ff3bd0")},
	},
	"pieces_obsidian": {
		"name": "Obsidian & Quartz", "rarity": "epic", "collection": "royal_gold", "desc": "Veined white quartz versus glossy black glass.",
		"swatch": [Color("ece8f6"), Color("9b7bff"), Color("1c1a26"), Color("7a3cff")],
		"white": {"body": Color("ece8f6"), "base": Color("9b7bff"), "ink": Color("6a4bd6"), "label": Color("2a2350"), "label_outline": Color("ffffff"), "shine": 0.8, "pattern": "veins"},
		"black": {"body": Color("24212f"), "base": Color("7a3cff"), "ink": Color("c9b6ff"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.95, "pattern": "veins"},
	},
	"pieces_jade": {
		"name": "Imperial Jade", "rarity": "rare", "collection": "royal_gold", "desc": "Pale and deep jade with gold stands.",
		"swatch": [Color("c2f2d8"), Color("e0aa3e"), Color("1f7a55"), Color("f2c14e")],
		"white": {"body": Color("c2f2d8"), "base": Color("e0aa3e"), "ink": Color("2a8a5c"), "label": Color("1d4a33"), "label_outline": Color("f0fff6"), "shine": 0.7, "pattern": "veins"},
		"black": {"body": Color("1f7a55"), "base": Color("f2c14e"), "ink": Color("ffe28a"), "label": Color("ffffff"), "label_outline": Color("0f3324"), "shine": 0.7, "pattern": "veins"},
	},
	"pieces_candy": {
		"name": "Candy Pop", "rarity": "common", "collection": "cute_candy", "desc": "Bubblegum pink versus grape, with mint and lemon stands.",
		"swatch": [Color("ffd1ea"), Color("6fe3c7"), Color("8e4bd9"), Color("ffe14d")],
		"white": {"body": Color("ffd1ea"), "base": Color("6fe3c7"), "ink": Color("ff4f9a"), "label": Color("7a1f4f"), "label_outline": Color("fff4fa"), "shine": 0.55},
		"black": {"body": Color("8e4bd9"), "base": Color("ffe14d"), "ink": Color("ffe14d"), "label": Color("ffffff"), "label_outline": Color("3b1766"), "shine": 0.55},
	},
	"pieces_ice_crystal": {
		"name": "Ice Crystal", "rarity": "epic", "collection": "ice_snow", "desc": "Frosted crystal that glows from inside.",
		"swatch": [Color("e6faff"), Color("7fd6ff"), Color("2f5d9e"), Color("bfefff")],
		"white": {"body": Color("e6faff"), "base": Color("7fd6ff"), "ink": Color("3aa7e6"), "label": Color("0f3f66"), "label_outline": Color("ffffff"), "shine": 0.85, "glow": Color("9ef3ff"), "pattern": "veins"},
		"black": {"body": Color("2f5d9e"), "base": Color("bfefff"), "ink": Color("bfefff"), "label": Color("ffffff"), "label_outline": Color("0d2445"), "shine": 0.85, "glow": Color("3a8dff"), "pattern": "veins"},
	},
	"pieces_lava_rock": {
		"name": "Lava Rock", "rarity": "legendary", "collection": "lava_fire", "desc": "Pumice and basalt with molten cracks.",
		"swatch": [Color("cbbfb4"), Color("ff7b2e"), Color("2a2224"), Color("ff3b1f")],
		"white": {"body": Color("cbbfb4"), "base": Color("ff7b2e"), "ink": Color("ff5a1f"), "label": Color("3a2420"), "label_outline": Color("fff1e6"), "shine": 0.3, "pattern": "cracks", "pattern_glow": Color("ff7a1a")},
		"black": {"body": Color("2e2527"), "base": Color("ff3b1f"), "ink": Color("ffb020"), "label": Color("ffffff"), "label_outline": Color("1a1012"), "shine": 0.35, "pattern": "cracks", "pattern_glow": Color("ff4a14")},
	},
	"pieces_carbon_fiber": {
		"name": "Carbon Fiber", "rarity": "rare", "collection": "giant_robots", "desc": "Race-car weave: silver/red versus black/green.",
		"swatch": [Color("dde1e8"), Color("e8344e"), Color("2b2e33"), Color("3cff8f")],
		"white": {"body": Color("dde1e8"), "base": Color("e8344e"), "ink": Color("e8344e"), "label": Color("2b2e33"), "label_outline": Color("ffffff"), "shine": 0.85, "pattern": "weave"},
		"black": {"body": Color("34383e"), "base": Color("3cff8f"), "ink": Color("3cff8f"), "label": Color("ffffff"), "label_outline": Color("121417"), "shine": 0.85, "pattern": "weave"},
	},
	"pieces_pearl": {
		"name": "Pearl", "rarity": "rare", "collection": "ocean_water", "desc": "Lustrous white pearl versus black pearl.",
		"swatch": [Color("fff7f2"), Color("ff9ec7"), Color("33343f"), Color("4fd1c5")],
		"white": {"body": Color("fff7f2"), "base": Color("ff9ec7"), "ink": Color("ff7ab0"), "label": Color("5a3048"), "label_outline": Color("ffffff"), "shine": 1.0, "pattern": "dapple"},
		"black": {"body": Color("363744"), "base": Color("4fd1c5"), "ink": Color("8ef0e6"), "label": Color("ffffff"), "label_outline": Color("17181f"), "shine": 1.0, "pattern": "dapple"},
	},
	"pieces_sakura": {
		"name": "Sakura Blossom", "rarity": "rare", "collection": "sakura_blossom", "desc": "Blossom pink and plum wood on leafy stands.",
		"swatch": [Color("ffe3ee"), Color("78c46b"), Color("5a2742"), Color("ff8fb8")],
		"white": {"body": Color("ffe3ee"), "base": Color("78c46b"), "ink": Color("ff6f9f"), "label": Color("6b2445"), "label_outline": Color("fff6fa"), "shine": 0.4, "pattern": "dapple"},
		"black": {"body": Color("5a2742"), "base": Color("ff8fb8"), "ink": Color("ffc2d8"), "label": Color("ffffff"), "label_outline": Color("2a0f1f"), "shine": 0.4, "pattern": "dapple"},
	},
	"pieces_galaxy": {
		"name": "Galaxy", "rarity": "legendary", "collection": "space_opera", "desc": "Lilac nebula versus deep space, full of stars.",
		"swatch": [Color("c8b8ff"), Color("5d7bff"), Color("1b1440"), Color("b05cff")],
		"white": {"body": Color("c8b8ff"), "base": Color("5d7bff"), "ink": Color("5d3bd6"), "label": Color("241554"), "label_outline": Color("f4f0ff"), "shine": 0.6, "pattern": "specks", "pattern_glow": Color("ffffff")},
		"black": {"body": Color("221a52"), "base": Color("b05cff"), "ink": Color("e0c6ff"), "label": Color("ffffff"), "label_outline": Color("0d0a24"), "shine": 0.6, "pattern": "specks", "pattern_glow": Color("ffffff"), "glow": Color("3b2a9e")},
	},
	"pieces_neon_wireframe": {
		"name": "Neon Wireframe", "rarity": "legendary", "collection": "synthwave", "desc": "Dark chips outlined in glowing cyan or magenta neon.",
		"swatch": [Color("1a2440"), Color("2ef6ff"), Color("2a1238"), Color("ff3bd6")],
		"white": {"body": Color("1b2747"), "base": Color("123a52"), "ink": Color("2ef6ff"), "label": Color("2ef6ff"), "label_outline": Color("0a1226"), "shine": 0.5, "outline": Color("2ef6ff"), "outline_glow": 2.4, "pattern": "panel_glow", "pattern_glow": Color("2ef6ff")},
		"black": {"body": Color("2c1239"), "base": Color("4a1250"), "ink": Color("ff3bd6"), "label": Color("ff7ae6"), "label_outline": Color("17061f"), "shine": 0.5, "outline": Color("ff3bd6"), "outline_glow": 2.4, "pattern": "panel_glow", "pattern_glow": Color("ff3bd6")},
	},
	"pieces_royal_gold": {
		"name": "Royal Court", "rarity": "epic", "collection": "fantasy_kingdom", "desc": "Ivory versus royal purple, both on gold.",
		"swatch": [Color("fff4dc"), Color("e0a520"), Color("4a1e6b"), Color("f0c03a")],
		"white": {"body": Color("fff4dc"), "base": Color("e0a520"), "ink": Color("c98a12"), "label": Color("5a3a08"), "label_outline": Color("ffffff"), "shine": 0.7},
		"black": {"body": Color("4f2073"), "base": Color("f0c03a"), "ink": Color("f0c03a"), "label": Color("ffe9a8"), "label_outline": Color("24093a"), "shine": 0.7},
	},
	"pieces_jack_o_lantern": {
		"name": "Jack-o'-Lantern", "rarity": "rare", "season": "halloween", "desc": "Pumpkin orange against a witchy purple-black.",
		"swatch": [Color("ff8a1f"), Color("2b1740"), Color("2b2140"), Color("7dff9a")],
		"white": {"body": Color("ff8a1f"), "base": Color("2b1740"), "ink": Color("2b1740"), "label": Color("2b1740"), "label_outline": Color("ffe0b8"), "shine": 0.35},
		"black": {"body": Color("2b2140"), "base": Color("ff7a12"), "ink": Color("7dff9a"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.35},
	},
	"pieces_gingerbread": {
		"name": "Gingerbread", "rarity": "rare", "season": "christmas", "desc": "Fresh-baked cookies with white and green icing.",
		"swatch": [Color("c8803f"), Color("ffffff"), Color("7a4a26"), Color("2f8f4e")],
		"white": {"body": Color("c8803f"), "base": Color("ffffff"), "ink": Color("e63946"), "label": Color("4a2a12"), "label_outline": Color("fff4e0"), "shine": 0.2},
		"black": {"body": Color("7a4a26"), "base": Color("2f8f4e"), "ink": Color("ffffff"), "label": Color("ffffff"), "label_outline": Color("3a1f0a"), "shine": 0.2},
	},
	"pieces_champagne": {
		"name": "Champagne Toast", "rarity": "epic", "season": "new_year", "desc": "Bubbly gold against midnight blue.",
		"swatch": [Color("fff3c4"), Color("1d1736"), Color("ffcf3f"), Color("d4a017")],
		"white": {"body": Color("fff3c4"), "base": Color("1d1736"), "ink": Color("d4a017"), "label": Color("3a2a00"), "label_outline": Color("ffffff"), "shine": 0.9},
		"black": {"body": Color("1d1736"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("0d0a18"), "shine": 0.9},
	},
	"pieces_sweetheart": {
		"name": "Sweethearts", "rarity": "rare", "season": "valentines", "desc": "Candy-heart pink and deep rose.",
		"swatch": [Color("ffe3ec"), Color("ff4f7b"), Color("a8244f"), Color("ffc9da")],
		"white": {"body": Color("ffe3ec"), "base": Color("ff4f7b"), "ink": Color("ff2f5f"), "label": Color("6b1030"), "label_outline": Color("ffffff"), "shine": 0.6},
		"black": {"body": Color("a8244f"), "base": Color("ffc9da"), "ink": Color("ffe3ec"), "label": Color("ffffff"), "label_outline": Color("4a0a20"), "shine": 0.6},
	},
	"pieces_red_gold": {
		"name": "Red & Gold", "rarity": "rare", "season": "lunar_new_year", "desc": "Lucky red lacquer with gold trim.",
		"swatch": [Color("fff1d0"), Color("d62828"), Color("b81d1d"), Color("ffcf3f")],
		"white": {"body": Color("fff1d0"), "base": Color("d62828"), "ink": Color("d62828"), "label": Color("6a0a0a"), "label_outline": Color("ffffff"), "shine": 0.7},
		"black": {"body": Color("b81d1d"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("4a0505"), "shine": 0.8},
	},
	"pieces_harvest": {
		"name": "Harvest Basket", "rarity": "rare", "season": "thanksgiving", "desc": "Woven wicker and roasted chestnut.",
		"swatch": [Color("f8e3b0"), Color("c8641e"), Color("7a4220"), Color("f2b84a")],
		"white": {"body": Color("f8e3b0"), "base": Color("c8641e"), "ink": Color("8a4a1e"), "label": Color("4a2a10"), "label_outline": Color("fff6e0"), "shine": 0.25, "pattern": "weave"},
		"black": {"body": Color("7a4220"), "base": Color("f2b84a"), "ink": Color("f2b84a"), "label": Color("ffffff"), "label_outline": Color("2a1408"), "shine": 0.25, "pattern": "weave"},
	},
	"pieces_pastel_easter": {
		"name": "Painted Eggs", "rarity": "rare", "season": "summer", "desc": "Soft pastel shells with dappled paint.",
		"swatch": [Color("fff7fb"), Color("8fd8ff"), Color("b8a6ff"), Color("ffe38a")],
		"white": {"body": Color("fff7fb"), "base": Color("8fd8ff"), "ink": Color("ff8ec0"), "label": Color("4a3a6a"), "label_outline": Color("ffffff"), "shine": 0.5, "pattern": "dapple"},
		"black": {"body": Color("b8a6ff"), "base": Color("ffe38a"), "ink": Color("fffbe6"), "label": Color("ffffff"), "label_outline": Color("3a2a7a"), "shine": 0.5, "pattern": "dapple"},
	},
	"pieces_kalayaan": {
		"name": "Sun & Stars", "rarity": "epic", "season": "kalayaan", "desc": "White and blue with golden sun-and-star emblems.",
		"swatch": [Color("fffdf5"), Color("0038a8"), Color("ce1126"), Color("fcd116")],
		"white": {"body": Color("fffdf5"), "base": Color("0038a8"), "ink": Color("fcd116"), "label": Color("0038a8"), "label_outline": Color("ffffff"), "shine": 0.5},
		"black": {"body": Color("0038a8"), "base": Color("ce1126"), "ink": Color("fcd116"), "label": Color("ffffff"), "label_outline": Color("001a5a"), "shine": 0.5},
	},
	"pieces_fiesta": {
		"name": "Fiesta Pastillas", "rarity": "rare", "season": "fiesta", "desc": "Sweet as a town fiesta: cream, pink and violet.",
		"swatch": [Color("fff1c9"), Color("ff3d7f"), Color("6a1f8a"), Color("27c98f")],
		"white": {"body": Color("fff1c9"), "base": Color("ff3d7f"), "ink": Color("27c98f"), "label": Color("6a1f8a"), "label_outline": Color("ffffff"), "shine": 0.4},
		"black": {"body": Color("6a1f8a"), "base": Color("ffcf3f"), "ink": Color("ff3d7f"), "label": Color("ffffff"), "label_outline": Color("2a0a3a"), "shine": 0.4},
	},
	"pieces_woodblock": {
		"name": "Woodblock Print", "rarity": "rare", "collection": "great_wave", "desc": "Cream paper and indigo ink with a red seal.",
		"swatch": [Color("f4ead2"), Color("2a4a8a"), Color("2a4a8a"), Color("f4ead2")],
		"white": {"body": Color("f4ead2"), "base": Color("2a4a8a"), "ink": Color("e8341c"), "label": Color("1d2f5a"), "label_outline": Color("ffffff"), "shine": 0.3},
		"black": {"body": Color("2a4a8a"), "base": Color("f4ead2"), "ink": Color("ffffff"), "label": Color("ffffff"), "label_outline": Color("1d2f5a"), "shine": 0.3},
	},
	"pieces_doubloon": {
		"name": "Doubloons", "rarity": "epic", "collection": "treasure_seas", "desc": "Pirate gold against tar-black.",
		"swatch": [Color("ffd54a"), Color("8a5a2a"), Color("2a2d40"), Color("ffcf3f")],
		"white": {"body": Color("ffd54a"), "base": Color("8a5a2a"), "ink": Color("8a2a1a"), "label": Color("6b3600"), "label_outline": Color("ffe9a8"), "shine": 0.95},
		"black": {"body": Color("2a2d40"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.6},
	},
	"pieces_lacquer": {
		"name": "Red Lacquer", "rarity": "epic", "collection": "samurai_ronin", "desc": "Glossy vermilion and black lacquer with gold.",
		"swatch": [Color("c8303a"), Color("1d1416"), Color("1d1416"), Color("c8303a")],
		"white": {"body": Color("c8303a"), "base": Color("1d1416"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("5a0a0a"), "shine": 0.9},
		"black": {"body": Color("1d1416"), "base": Color("c8303a"), "ink": Color("ffcf3f"), "label": Color("ffcf3f"), "label_outline": Color("000000"), "shine": 0.9},
	},
	"pieces_shadow_cloth": {
		"name": "Shadow Cloth", "rarity": "rare", "collection": "ninja_clan", "desc": "Ash-grey and midnight cloth.",
		"swatch": [Color("c9c2dd"), Color("4a4570"), Color("2a2350"), Color("8b5cf6")],
		"white": {"body": Color("c9c2dd"), "base": Color("4a4570"), "ink": Color("2a2350"), "label": Color("2a2350"), "label_outline": Color("ffffff"), "shine": 0.2},
		"black": {"body": Color("2a2350"), "base": Color("8b5cf6"), "ink": Color("c9b6ff"), "label": Color("ffffff"), "label_outline": Color("120f24"), "shine": 0.2},
	},
	"pieces_armor_plate": {
		"name": "Armour Plating", "rarity": "rare", "collection": "giant_robots", "desc": "Hero white and gunmetal with warning orange.",
		"swatch": [Color("e8eef8"), Color("2f6bd8"), Color("4f5a74"), Color("ffb020")],
		"white": {"body": Color("e8eef8"), "base": Color("2f6bd8"), "ink": Color("ff3d4a"), "label": Color("1d2a4a"), "label_outline": Color("ffffff"), "shine": 0.7, "pattern": "panel"},
		"black": {"body": Color("4f5a74"), "base": Color("ffb020"), "ink": Color("ffb020"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.7, "pattern": "panel"},
	},
	"pieces_monster_scale": {
		"name": "Monster Scales", "rarity": "rare", "collection": "kaiju_attack", "desc": "Scaly green hide versus volcanic black.",
		"swatch": [Color("9be15d"), Color("3f8a2a"), Color("3f4a3a"), Color("ff6a1a")],
		"white": {"body": Color("9be15d"), "base": Color("3f8a2a"), "ink": Color("1d4a1a"), "label": Color("1d4a1a"), "label_outline": Color("e8ffd8"), "shine": 0.4, "pattern": "scales"},
		"black": {"body": Color("3f4a3a"), "base": Color("ff6a1a"), "ink": Color("ff6a1a"), "label": Color("ffffff"), "label_outline": Color("1a2014"), "shine": 0.4, "pattern": "scales"},
	},
	"pieces_star_captain": {
		"name": "Star Captain", "rarity": "rare", "collection": "space_opera", "desc": "Crisp white uniforms versus crimson.",
		"swatch": [Color("f4f7fc"), Color("3a6bd6"), Color("2a2d40"), Color("e8341c")],
		"white": {"body": Color("f4f7fc"), "base": Color("3a6bd6"), "ink": Color("ffb020"), "label": Color("1d2a4a"), "label_outline": Color("ffffff"), "shine": 0.6},
		"black": {"body": Color("2a2d40"), "base": Color("e8341c"), "ink": Color("e8341c"), "label": Color("ffffff"), "label_outline": Color("120f24"), "shine": 0.6},
	},
	"pieces_chrome": {
		"name": "Chrome '84", "rarity": "epic", "collection": "synthwave", "desc": "Mirror chrome with pink and cyan stands.",
		"swatch": [Color("e8ecf5"), Color("ff4fa8"), Color("2a1048"), Color("3ad6ff")],
		"white": {"body": Color("e8ecf5"), "base": Color("ff4fa8"), "ink": Color("3ad6ff"), "label": Color("2a1048"), "label_outline": Color("ffffff"), "shine": 1.0},
		"black": {"body": Color("2a1048"), "base": Color("3ad6ff"), "ink": Color("ff4fa8"), "label": Color("ffffff"), "label_outline": Color("120624"), "shine": 0.9},
	},
	"pieces_arcade": {
		"name": "Arcade Pixels", "rarity": "common", "collection": "arcade_8bit", "desc": "White and arcade blue, pixel-printed.",
		"swatch": [Color("ffffff"), Color("2f3fbf"), Color("2f3fbf"), Color("ffd23f")],
		"white": {"body": Color("ffffff"), "base": Color("2f3fbf"), "ink": Color("ff4d6d"), "label": Color("2f3fbf"), "label_outline": Color("ffffff"), "shine": 0.3, "pattern": "pixel"},
		"black": {"body": Color("2f3fbf"), "base": Color("ffd23f"), "ink": Color("ffd23f"), "label": Color("ffffff"), "label_outline": Color("101a5a"), "shine": 0.3, "pattern": "pixel"},
	},
	"pieces_sheriff_tin": {
		"name": "Sheriff Tin", "rarity": "rare", "collection": "wild_west", "desc": "Polished tin stars against saddle leather.",
		"swatch": [Color("d8dee8"), Color("8a4a1e"), Color("5a3a24"), Color("d8a868")],
		"white": {"body": Color("d8dee8"), "base": Color("8a4a1e"), "ink": Color("c8342d"), "label": Color("4a2410"), "label_outline": Color("ffffff"), "shine": 0.85},
		"black": {"body": Color("5a3a24"), "base": Color("d8a868"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("2a1a10"), "shine": 0.4},
	},
	"pieces_brass_walnut": {
		"name": "Brass & Walnut", "rarity": "epic", "collection": "steampunk", "desc": "Polished brass and dark walnut.",
		"swatch": [Color("e8b850"), Color("5a3a24"), Color("4a2a1a"), Color("c87a3a")],
		"white": {"body": Color("e8b850"), "base": Color("5a3a24"), "ink": Color("3fbfa0"), "label": Color("4a2a14"), "label_outline": Color("fff0c8"), "shine": 0.9},
		"black": {"body": Color("4a2a1a"), "base": Color("c87a3a"), "ink": Color("e8b850"), "label": Color("ffffff"), "label_outline": Color("1d1008"), "shine": 0.6},
	},
	"pieces_iron_fur": {
		"name": "Iron & Fur", "rarity": "rare", "collection": "norse_vikings", "desc": "Cold iron and warm fur.",
		"swatch": [Color("d8dee8"), Color("8a6a4a"), Color("4a4f5e"), Color("c8a070")],
		"white": {"body": Color("d8dee8"), "base": Color("8a6a4a"), "ink": Color("3f6a8a"), "label": Color("2a3a4a"), "label_outline": Color("ffffff"), "shine": 0.7},
		"black": {"body": Color("4a4f5e"), "base": Color("c8a070"), "ink": Color("9fd8ff"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.6},
	},
	"pieces_pharaoh": {
		"name": "Pharaoh Gold", "rarity": "epic", "collection": "ancient_egypt", "desc": "Gold and lapis fit for a pharaoh.",
		"swatch": [Color("ffd54a"), Color("1f3a8a"), Color("1f3a8a"), Color("ffd54a")],
		"white": {"body": Color("ffd54a"), "base": Color("1f3a8a"), "ink": Color("1f6bd6"), "label": Color("1f3a8a"), "label_outline": Color("fff3c4"), "shine": 0.9},
		"black": {"body": Color("1f3a8a"), "base": Color("ffd54a"), "ink": Color("ffd54a"), "label": Color("ffffff"), "label_outline": Color("0a1a4a"), "shine": 0.8},
	},
	"pieces_marble_laurel": {
		"name": "Marble & Laurel", "rarity": "rare", "collection": "greek_gods", "desc": "White marble and night marble with gold laurels.",
		"swatch": [Color("ffffff"), Color("4a8ad6"), Color("3a3f5a"), Color("ffcf3f")],
		"white": {"body": Color("ffffff"), "base": Color("4a8ad6"), "ink": Color("6aa84a"), "label": Color("2a3a5a"), "label_outline": Color("ffffff"), "shine": 0.7, "pattern": "veins"},
		"black": {"body": Color("3a3f5a"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("1d1f2e"), "shine": 0.7, "pattern": "veins"},
	},
	"pieces_capiz": {
		"name": "Capiz Shell", "rarity": "epic", "collection": "philippine_myths", "desc": "Glowing capiz shell and deep forest green.",
		"swatch": [Color("fff6ea"), Color("2a8a5a"), Color("2a5a4a"), Color("ffd27a")],
		"white": {"body": Color("fff6ea"), "base": Color("2a8a5a"), "ink": Color("ff9ec7"), "label": Color("2a5a4a"), "label_outline": Color("ffffff"), "shine": 0.9, "pattern": "veins"},
		"black": {"body": Color("2a5a4a"), "base": Color("ffd27a"), "ink": Color("ffd27a"), "label": Color("ffffff"), "label_outline": Color("0f2a20"), "shine": 0.7, "pattern": "veins"},
	},
	"pieces_hero_primary": {
		"name": "Hero Primaries", "rarity": "common", "collection": "comic_hero", "desc": "Bold red, blue and yellow, straight off the page.",
		"swatch": [Color("ffffff"), Color("e8341c"), Color("3d8bff"), Color("ffd23f")],
		"white": {"body": Color("ffffff"), "base": Color("e8341c"), "ink": Color("3d8bff"), "label": Color("1d1736"), "label_outline": Color("ffffff"), "shine": 0.5},
		"black": {"body": Color("3d8bff"), "base": Color("ffd23f"), "ink": Color("ffd23f"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.5},
	},
	"pieces_undead": {
		"name": "Undead", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Sickly green and rotten brown.",
		"swatch": [Color("b8d48a"), Color("6a4a3a"), Color("3f4a2a"), Color("9be15d")],
		"white": {"body": Color("b8d48a"), "base": Color("6a4a3a"), "ink": Color("5a1f1f"), "label": Color("3a2a1a"), "label_outline": Color("f0ffd8"), "shine": 0.2},
		"black": {"body": Color("3f4a2a"), "base": Color("9be15d"), "ink": Color("9be15d"), "label": Color("ffffff"), "label_outline": Color("1a2010"), "shine": 0.2},
	},
	"pieces_pastel_gem": {
		"name": "Pastel Charms", "rarity": "rare", "collection": "magical_sparkle", "desc": "Candy pink and lilac charms.",
		"swatch": [Color("fff0fa"), Color("ff8ec0"), Color("8a5cff"), Color("ffd1ea")],
		"white": {"body": Color("fff0fa"), "base": Color("ff8ec0"), "ink": Color("b84dff"), "label": Color("8a3a6a"), "label_outline": Color("ffffff"), "shine": 0.8},
		"black": {"body": Color("8a5cff"), "base": Color("ffd1ea"), "ink": Color("ffffff"), "label": Color("ffffff"), "label_outline": Color("3a1a6a"), "shine": 0.8},
	},
	"pieces_idol": {
		"name": "Idol Spotlight", "rarity": "epic", "collection": "concert_stage", "desc": "Stage white and night violet in the spotlight.",
		"swatch": [Color("ffffff"), Color("b84dff"), Color("2a1a4a"), Color("3ad6ff")],
		"white": {"body": Color("ffffff"), "base": Color("b84dff"), "ink": Color("ff2bd6"), "label": Color("4a1a6a"), "label_outline": Color("ffffff"), "shine": 0.9},
		"black": {"body": Color("2a1a4a"), "base": Color("3ad6ff"), "ink": Color("3ad6ff"), "label": Color("ffffff"), "label_outline": Color("120624"), "shine": 0.8},
	},
	"pieces_street_art": {
		"name": "Street Art", "rarity": "rare", "collection": "street_graffiti", "desc": "Concrete grey and asphalt, tagged in neon.",
		"swatch": [Color("f4f4f4"), Color("ff6a1a"), Color("2a2a2a"), Color("4dffb0")],
		"white": {"body": Color("f4f4f4"), "base": Color("ff6a1a"), "ink": Color("3ad6ff"), "label": Color("2a2a2a"), "label_outline": Color("ffffff"), "shine": 0.3},
		"black": {"body": Color("2a2a2a"), "base": Color("4dffb0"), "ink": Color("ff3bd6"), "label": Color("ffffff"), "label_outline": Color("000000"), "shine": 0.3},
	},
	"pieces_knights_steel": {
		"name": "Knight's Steel", "rarity": "rare", "collection": "fantasy_kingdom", "desc": "Polished plate armour with royal colours.",
		"swatch": [Color("dfe4ee"), Color("2f4fae"), Color("4a4f5e"), Color("8a1f2a")],
		"white": {"body": Color("dfe4ee"), "base": Color("2f4fae"), "ink": Color("ffcf3f"), "label": Color("1d2a6a"), "label_outline": Color("ffffff"), "shine": 0.85},
		"black": {"body": Color("4a4f5e"), "base": Color("8a1f2a"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.8},
	},
	# --- Wave 4: coloured pattern skins (LookPatterns) ---
	"pieces_jeepney_chrome": {
		"name": "Jeepney Chrome", "rarity": "epic", "collection": "pinoy_life", "desc": "Mirror chrome against candy-apple red, polished like a jeepney's hood.",
		"swatch": [Color("dfe6ee"), Color("e8342c"), Color("c8241e"), Color("ffcf3f")],
		"white": {"body": Color("dfe6ee"), "base": Color("e8342c"), "ink": Color("2f6bd8"), "label": Color("1d2a4a"), "label_outline": Color("ffffff"), "shine": 1.0,
			"pattern": "chrome", "pattern_colors": [Color("3a7ad6"), Color("e8f2ff"), Color("2a2a3a"), Color("8a6a4a")], "pattern_scale": 1.1},
		"black": {"body": Color("c8241e"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("4a0505"), "shine": 1.0,
			"pattern": "chrome", "pattern_colors": [Color("7a0a0a"), Color("ff9a8a"), Color("2a0a0a"), Color("5a1a10")], "pattern_scale": 1.1},
	},
	"pieces_barong": {
		"name": "Barong Piña", "rarity": "epic", "collection": "pinoy_life", "desc": "Sheer piña cloth with embroidered vines and eyelet lace, in cream or gold on black.",
		"swatch": [Color("f6ecd4"), Color("c8a46a"), Color("2a2420"), Color("d8b45a")],
		"white": {"body": Color("e2cfa6"), "base": Color("c8a46a"), "ink": Color("a8742a"), "label": Color("4a3a1a"), "label_outline": Color("ffffff"), "shine": 0.3,
			"pattern": "embroidery", "pattern_colors": [Color("fffcf4"), Color("a8875a")]},
		"black": {"body": Color("2a2420"), "base": Color("d8b45a"), "ink": Color("ffd27a"), "label": Color("ffffff"), "label_outline": Color("120e0a"), "shine": 0.3,
			"pattern": "embroidery", "pattern_colors": [Color("d8b45a"), Color("5a4a36")]},
	},
	"pieces_camo": {
		"name": "Camouflage", "rarity": "common", "collection": "military_classic", "desc": "Desert camo against woodland camo.",
		"swatch": [Color("d8c49a"), Color("8a6a44"), Color("6a7a4a"), Color("3a4a24")],
		"white": {"body": Color("d8c49a"), "base": Color("8a6a44"), "ink": Color("5a4a32"), "label": Color("2a2014"), "label_outline": Color("f6ecd4"), "shine": 0.15,
			"pattern": "camo", "pattern_colors": [Color("b89a6a"), Color("9a7a4e"), Color("6a5236")]},
		"black": {"body": Color("6a7a4a"), "base": Color("c8b46a"), "ink": Color("e8d8a0"), "label": Color("ffffff"), "label_outline": Color("1d1d18"), "shine": 0.15,
			"pattern": "camo", "pattern_colors": [Color("3e4e26"), Color("5a4026"), Color("1d1d18")]},
	},
	"pieces_holiday_knit": {
		"name": "Holiday Knit", "rarity": "rare", "season": "christmas", "desc": "A cosy sweater knit with snowflakes, diamonds and zigzags.",
		"swatch": [Color("fff6e6"), Color("d62f3a"), Color("2f8f4e"), Color("ffcf3f")],
		"white": {"body": Color("fff6e6"), "base": Color("d62f3a"), "ink": Color("2f8f4e"), "label": Color("6a0a14"), "label_outline": Color("ffffff"), "shine": 0.1,
			"pattern": "knit", "pattern_colors": [Color("d62f3a"), Color("2f8f4e")]},
		"black": {"body": Color("2f8f4e"), "base": Color("fff6e6"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("0f3a1e"), "shine": 0.1,
			"pattern": "knit", "pattern_colors": [Color("d62f3a"), Color("fff6e6")]},
	},
	"pieces_candy_corn": {
		"name": "Candy Corn", "rarity": "common", "season": "halloween", "desc": "Yellow, orange and white like the candy, or witchy purple and orange.",
		"swatch": [Color("ffcf3f"), Color("ff8a1f"), Color("fff6e6"), Color("5a2a8a")],
		"white": {"body": Color("ffcf3f"), "base": Color("ff7a12"), "ink": Color("ff7a12"), "label": Color("5a2a00"), "label_outline": Color("fff6e6"), "shine": 0.5,
			"pattern": "bands3", "pattern_colors": [Color("ff8a1f"), Color("fff6e6")], "pattern_scale": 1.55},
		"black": {"body": Color("5a2a8a"), "base": Color("7dff9a"), "ink": Color("7dff9a"), "label": Color("ffffff"), "label_outline": Color("1d0a2a"), "shine": 0.5,
			"pattern": "bands3", "pattern_colors": [Color("ff7a12"), Color("2a1a3a")], "pattern_scale": 1.55},
	},
	"pieces_cow_print": {
		"name": "Cow Print", "rarity": "common", "collection": "wild_west", "desc": "Black-and-white spots against brown-and-white, straight off the ranch.",
		"swatch": [Color("fffaf0"), Color("2a2224"), Color("6a3e22"), Color("f4ecd8")],
		"white": {"body": Color("fffaf0"), "base": Color("8a4a1e"), "ink": Color("c8342d"), "label": Color("2a2224"), "label_outline": Color("ffffff"), "shine": 0.2,
			"pattern": "cowhide", "pattern_colors": [Color("2a2224")]},
		"black": {"body": Color("6a3e22"), "base": Color("d8a868"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("2a1408"), "shine": 0.2,
			"pattern": "cowhide", "pattern_colors": [Color("f4ecd8")]},
	},
	"pieces_stained_glass": {
		"name": "Stained Glass", "rarity": "legendary", "collection": "fantasy_kingdom", "desc": "Jewel-bright panes of glowing glass held in dark lead.",
		"swatch": [Color("e8344e"), Color("2f6bd8"), Color("27c98f"), Color("ffcf3f")],
		"white": {"body": Color("2a2830"), "base": Color("c8c0b0"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.8,
			"pattern": "glass", "pattern_colors": [Color("ff5a6a"), Color("4a8aff"), Color("3ad88f"), Color("ffd84a"), Color("c06aff")], "glow_slots": [1, 2, 3, 4, 5], "glow_energy": 0.8},
		"black": {"body": Color("1d1a22"), "base": Color("4a4458"), "ink": Color("ff7ae6"), "label": Color("ffffff"), "label_outline": Color("0a0810"), "shine": 0.8,
			"pattern": "glass", "pattern_colors": [Color("a8142e"), Color("1a3a9a"), Color("146a3a"), Color("b8861a"), Color("5a1a8a")], "glow_slots": [1, 2, 3, 4, 5], "glow_energy": 0.9},
	},
	"pieces_mossy_stone": {
		"name": "Mossy Stone", "rarity": "common", "collection": "nature_garden", "desc": "Weathered stone with moss and lichen growing on it.",
		"swatch": [Color("b8b8b0"), Color("5a8a3a"), Color("5a5a58"), Color("8fbf5a")],
		"white": {"body": Color("b8b8b0"), "base": Color("6a6a62"), "ink": Color("3f7a32"), "label": Color("2a3a20"), "label_outline": Color("f0f4e8"), "shine": 0.1,
			"pattern": "moss", "pattern_colors": [Color("5a8a3a"), Color("8fbf5a"), Color("d8e08a")]},
		"black": {"body": Color("5a5a58"), "base": Color("8fbf5a"), "ink": Color("c8ff6a"), "label": Color("ffffff"), "label_outline": Color("1d2018"), "shine": 0.1,
			"pattern": "moss", "pattern_colors": [Color("3f6a2a"), Color("6a9a3a"), Color("c8d08a")]},
	},
	"pieces_knotwork": {
		"name": "Carved Knotwork", "rarity": "epic", "collection": "norse_vikings", "desc": "Braided knotwork carved in bone, or in dark wood picked out in gold.",
		"swatch": [Color("efe4c8"), Color("b8863a"), Color("3a2a1e"), Color("d8b45a")],
		"white": {"body": Color("efe4c8"), "base": Color("3f6a8a"), "ink": Color("3f6a8a"), "label": Color("3a2a1a"), "label_outline": Color("ffffff"), "shine": 0.4,
			"pattern": "knot", "pattern_colors": [Color("c89a4a")], "pattern_scale": 1.25},
		"black": {"body": Color("3a2a1e"), "base": Color("8a1f2a"), "ink": Color("d8b45a"), "label": Color("ffffff"), "label_outline": Color("1a120a"), "shine": 0.4,
			"pattern": "knot", "pattern_colors": [Color("d8b45a")], "pattern_scale": 1.25},
	},
	"pieces_faience": {
		"name": "Faience", "rarity": "rare", "collection": "ancient_egypt", "desc": "Glossy turquoise glaze against deep lapis, both carved with marks.",
		"swatch": [Color("4fd8c8"), Color("1f3a8a"), Color("ffd54a"), Color("0a2a4a")],
		"white": {"body": Color("4fd8c8"), "base": Color("1f3a8a"), "ink": Color("1f3a8a"), "label": Color("0a2a4a"), "label_outline": Color("e8fffa"), "shine": 0.9, "pattern": "glyphs"},
		"black": {"body": Color("1f3a8a"), "base": Color("4fd8c8"), "ink": Color("ffd54a"), "label": Color("ffffff"), "label_outline": Color("0a1a4a"), "shine": 0.9, "pattern": "glyphs"},
	},
	"pieces_circuit": {
		"name": "Circuit Chip", "rarity": "rare", "collection": "cyber_neon", "desc": "Circuit boards with glowing traces: green with gold, midnight with cyan.",
		"swatch": [Color("2a6a3a"), Color("ffd23f"), Color("141a33"), Color("2ef6ff")],
		"white": {"body": Color("2f7a42"), "base": Color("1d1d18"), "ink": Color("ffd23f"), "label": Color("ffffff"), "label_outline": Color("0a2a10"), "shine": 0.4,
			"pattern": "circuit", "pattern_glow": Color("ffd23f")},
		"black": {"body": Color("141a33"), "base": Color("2ef6ff"), "ink": Color("2ef6ff"), "label": Color("ffffff"), "label_outline": Color("0a0f22"), "shine": 0.4,
			"pattern": "circuit", "pattern_glow": Color("2ef6ff")},
	},
	"pieces_ben_day": {
		"name": "Ben-Day Dots", "rarity": "rare", "collection": "comic_hero", "desc": "Printed comic-page dots: sunny yellow against hero red.",
		"swatch": [Color("fff36b"), Color("e8341c"), Color("3d8bff"), Color("1d1736")],
		"white": {"body": Color("fff36b"), "base": Color("e8341c"), "ink": Color("e8341c"), "label": Color("1d1736"), "label_outline": Color("ffffff"), "shine": 0.3, "pattern": "halftone"},
		"black": {"body": Color("e8341c"), "base": Color("3d8bff"), "ink": Color("fff36b"), "label": Color("ffffff"), "label_outline": Color("1d1736"), "shine": 0.3, "pattern": "halftone"},
	},
	"pieces_rainbow": {
		"name": "Rainbow Swirl", "rarity": "epic", "collection": "magical_sparkle", "desc": "Rainbow bands with twinkling stars, bright or deep.",
		"swatch": [Color("ff5a6a"), Color("ffe14d"), Color("4aa8ff"), Color("8a2ad6")],
		"white": {"body": Color("ff6a7a"), "base": Color("ffffff"), "ink": Color("ff4f9a"), "label": Color("4a1a5a"), "label_outline": Color("ffffff"), "shine": 0.6,
			"pattern": "rainbow", "pattern_colors": [Color("ffa040"), Color("ffe14d"), Color("6ad86a"), Color("4aa8ff"), Color("a86aff")]},
		"black": {"body": Color("6a1fb0"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("2a0a4a"), "shine": 0.6,
			"pattern": "rainbow", "pattern_colors": [Color("2a4ac8"), Color("1f8ab0"), Color("1fa860"), Color("d8a020"), Color("d8482a")]},
	},
	"pieces_sprinkles": {
		"name": "Sprinkle Donut", "rarity": "common", "collection": "cute_candy", "desc": "Strawberry icing or chocolate glaze, covered in sprinkles.",
		"swatch": [Color("ffb3d9"), Color("e8b070"), Color("5a3220"), Color("3ad6ff")],
		"white": {"body": Color("ffb3d9"), "base": Color("e8b070"), "ink": Color("ff3d7f"), "label": Color("6a1a3a"), "label_outline": Color("ffffff"), "shine": 0.5,
			"pattern": "sprinkles", "pattern_colors": [Color("ff3d7f"), Color("3ad6ff"), Color("ffd23f"), Color("6ad86a"), Color("8a4ad6")]},
		"black": {"body": Color("5a3220"), "base": Color("e8b070"), "ink": Color("ffb3d9"), "label": Color("ffffff"), "label_outline": Color("2a140a"), "shine": 0.5,
			"pattern": "sprinkles", "pattern_colors": [Color("ff3d7f"), Color("3ad6ff"), Color("ffd23f"), Color("6ad86a"), Color("ffffff")]},
	},
	"pieces_fair_stormy": {
		"name": "Fair & Stormy", "rarity": "epic", "collection": "sky_weather", "desc": "Fair-weather clouds against a thunderstorm crackling with glowing bolts.",
		"swatch": [Color("7ec8ff"), Color("ffffff"), Color("3a3f5a"), Color("fff36b")],
		"white": {"body": Color("7ec8ff"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("1d3a6a"), "label_outline": Color("ffffff"), "shine": 0.3,
			"pattern": "clouds", "pattern_colors": [Color("ffffff"), Color("cfe0f2")]},
		"black": {"body": Color("3a3f5a"), "base": Color("fff36b"), "ink": Color("fff36b"), "label": Color("ffffff"), "label_outline": Color("1d1d2a"), "shine": 0.3,
			"pattern": "bolts", "pattern_colors": [Color("5a6080"), Color("fff36b"), Color("ffd23f")], "glow_slots": [2, 3], "glow_energy": 1.3},
	},
	"pieces_moon_rock": {
		"name": "Moon Rock", "rarity": "rare", "collection": "space_opera", "desc": "Cratered moon rock, pale highland or dark sea.",
		"swatch": [Color("d8d8dc"), Color("3a6bd6"), Color("4a4a56"), Color("ffb020")],
		"white": {"body": Color("d8d8dc"), "base": Color("3a6bd6"), "ink": Color("3a6bd6"), "label": Color("2a2a3a"), "label_outline": Color("ffffff"), "shine": 0.2,
			"pattern": "craters", "pattern_colors": [Color("9a9aa2")]},
		"black": {"body": Color("4a4a56"), "base": Color("ffb020"), "ink": Color("ffb020"), "label": Color("ffffff"), "label_outline": Color("141420"), "shine": 0.2,
			"pattern": "craters", "pattern_colors": [Color("2a2a34")]},
	},
	"pieces_argyle": {
		"name": "Argyle", "rarity": "common", "collection": "classics", "desc": "Argyle diamonds with dashed lines, like a favourite sweater vest.",
		"swatch": [Color("d8c8a8"), Color("c8342d"), Color("2a3a6a"), Color("ffcf3f")],
		"white": {"body": Color("f4ecd8"), "base": Color("2a3a6a"), "ink": Color("c8342d"), "label": Color("2a3a6a"), "label_outline": Color("ffffff"), "shine": 0.15,
			"pattern": "argyle", "pattern_colors": [Color("d8c8a8"), Color("c8342d"), Color("2a3a6a")]},
		"black": {"body": Color("2a3a6a"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("141e3a"), "shine": 0.15,
			"pattern": "argyle", "pattern_colors": [Color("3a5a9a"), Color("1d2a4a"), Color("ffcf3f")]},
	},
	"pieces_oak_walnut": {
		"name": "Oak & Walnut", "rarity": "common", "collection": "classics", "desc": "Real wood grain, knots and all: honey oak against dark walnut.",
		"swatch": [Color("d8a868"), Color("6b3e22"), Color("5a3a24"), Color("ffcf3f")],
		"white": {"body": Color("d8a868"), "base": Color("6b3e22"), "ink": Color("6b3e22"), "label": Color("3a2010"), "label_outline": Color("fff0d8"), "shine": 0.35,
			"pattern": "woodgrain", "pattern_colors": [Color("a8743a")]},
		"black": {"body": Color("5a3a24"), "base": Color("d8a868"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("1d1008"), "shine": 0.35,
			"pattern": "woodgrain", "pattern_colors": [Color("3a2214")]},
	},
	"pieces_gingham": {
		"name": "Gingham", "rarity": "common", "season": "summer", "desc": "Picnic gingham: red checks against blue.",
		"swatch": [Color("ffffff"), Color("e8344e"), Color("2f5fd6"), Color("0f2f8a")],
		"white": {"body": Color("ffffff"), "base": Color("e8344e"), "ink": Color("e8344e"), "label": Color("6a0a14"), "label_outline": Color("ffffff"), "shine": 0.1,
			"pattern": "gingham", "pattern_colors": [Color("e8344e")]},
		"black": {"body": Color("3a6ae0"), "base": Color("ffffff"), "ink": Color("ffffff"), "label": Color("ffffff"), "label_outline": Color("0a1a5a"), "shine": 0.1,
			"pattern": "gingham", "pattern_colors": [Color("12308a")]},
	},
	"pieces_confetti": {
		"name": "Confetti Pop", "rarity": "rare", "season": "new_year", "desc": "Party confetti on white, or on midnight blue.",
		"swatch": [Color("fffaf0"), Color("ff3d7f"), Color("1d1736"), Color("ffcf3f")],
		"white": {"body": Color("fffaf0"), "base": Color("ffcf3f"), "ink": Color("ff3d7f"), "label": Color("2a1a4a"), "label_outline": Color("ffffff"), "shine": 0.5,
			"pattern": "confetti", "pattern_colors": [Color("ff3d7f"), Color("ffcf3f"), Color("2fb8ff"), Color("27c98f"), Color("8a4ad6")]},
		"black": {"body": Color("1d1736"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("0d0a18"), "shine": 0.5,
			"pattern": "confetti", "pattern_colors": [Color("ff3d7f"), Color("ffcf3f"), Color("2fb8ff"), Color("27c98f"), Color("c08aff")]},
	},
	"pieces_truffle": {
		"name": "Chocolate Truffle", "rarity": "rare", "season": "valentines", "desc": "White chocolate with raspberry drizzle, dark chocolate with pink.",
		"swatch": [Color("f4dcc0"), Color("d62f5a"), Color("4a2a1a"), Color("ffd6e4")],
		"white": {"body": Color("f4dcc0"), "base": Color("d62f3a"), "ink": Color("ff4f7b"), "label": Color("5a1a2a"), "label_outline": Color("ffffff"), "shine": 0.6,
			"pattern": "drizzle", "pattern_colors": [Color("d62f5a"), Color("c8a888"), Color("ffcf3f")]},
		"black": {"body": Color("4a2a1a"), "base": Color("ff4f7b"), "ink": Color("ffd6e4"), "label": Color("ffffff"), "label_outline": Color("1d0a04"), "shine": 0.6,
			"pattern": "drizzle", "pattern_colors": [Color("ffd6e4"), Color("2a140a"), Color("ffcf3f")]},
	},
	"pieces_cut_gems": {
		"name": "Cut Gems", "rarity": "legendary", "collection": "royal_gold", "desc": "Faceted ruby against faceted sapphire, sparkling, on gold.",
		"swatch": [Color("e8344e"), Color("ffcf3f"), Color("2f5fd6"), Color("ffffff")],
		"white": {"body": Color("e8344e"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("5a0a14"), "shine": 1.0,
			"pattern": "facets", "pattern_colors": [Color("a8142e")], "glow_slots": [7], "glow_energy": 1.4},
		"black": {"body": Color("2f5fd6"), "base": Color("ffcf3f"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("0a1a5a"), "shine": 1.0,
			"pattern": "facets", "pattern_colors": [Color("1a3a9a")], "glow_slots": [7], "glow_energy": 1.4},
	},
	"pieces_modelling_clay": {
		"name": "Modelling Clay", "rarity": "common", "collection": "toys_fun", "desc": "Squished-together modelling clay, swirled in four colours.",
		"swatch": [Color("ff8a5a"), Color("4ab8ff"), Color("ffe14d"), Color("8a3ad6")],
		"white": {"body": Color("ff8a5a"), "base": Color("ffffff"), "ink": Color("2a7ad6"), "label": Color("3a1a0a"), "label_outline": Color("ffffff"), "shine": 0.05,
			"pattern": "swirl", "pattern_colors": [Color("4ab8ff"), Color("ffe14d"), Color("8ad86a")]},
		"black": {"body": Color("8a3ad6"), "base": Color("1d1736"), "ink": Color("ffe14d"), "label": Color("ffffff"), "label_outline": Color("2a0a4a"), "shine": 0.05,
			"pattern": "swirl", "pattern_colors": [Color("2a5ad6"), Color("e8344e"), Color("1d8a5a")]},
	},
	"pieces_lava_lamp": {
		"name": "Groovy Lamp", "rarity": "epic", "collection": "synthwave", "desc": "Glowing blobs drifting through coloured liquid on chrome stands.",
		"swatch": [Color("ffd23f"), Color("ff3d7f"), Color("3a1a6a"), Color("ff6ad6")],
		"white": {"body": Color("ffd23f"), "base": Color("c8ccd8"), "ink": Color("ff3d7f"), "label": Color("5a1a3a"), "label_outline": Color("ffffff"), "shine": 0.8,
			"pattern": "blobs", "pattern_colors": [Color("ff3d7f")], "glow_slots": [1], "glow_energy": 0.9},
		"black": {"body": Color("3a1a6a"), "base": Color("c8ccd8"), "ink": Color("ff6ad6"), "label": Color("ffffff"), "label_outline": Color("1a0a2a"), "shine": 0.8,
			"pattern": "blobs", "pattern_colors": [Color("ff6ad6")], "glow_slots": [1], "glow_energy": 1.2},
	},
	"pieces_hazard": {
		"name": "Hazard Stripes", "rarity": "common", "collection": "giant_robots", "desc": "Scuffed warning stripes: yellow and black, orange and black.",
		"swatch": [Color("ffcf1f"), Color("2a2a2a"), Color("ff7a1a"), Color("e8e8ec")],
		"white": {"body": Color("ffcf1f"), "base": Color("2a2a2a"), "ink": Color("2a2a2a"), "label": Color("1d1736"), "label_outline": Color("ffffff"), "shine": 0.4,
			"pattern": "stripes", "pattern_colors": [Color("2a2a2a")]},
		"black": {"body": Color("2a2a2a"), "base": Color("ff7a1a"), "ink": Color("ff7a1a"), "label": Color("ffffff"), "label_outline": Color("000000"), "shine": 0.4,
			"pattern": "stripes", "pattern_colors": [Color("ff7a1a")]},
	},
	"pieces_ink_wash": {
		"name": "Ink Wash", "rarity": "rare", "collection": "samurai_ronin", "desc": "Rice paper splashed with ink and a red seal, or black lacquer splashed with white.",
		"swatch": [Color("f4ecd8"), Color("1d1736"), Color("d8341c"), Color("1d1a22")],
		"white": {"body": Color("f4ecd8"), "base": Color("1d1736"), "ink": Color("d8341c"), "label": Color("1d1736"), "label_outline": Color("ffffff"), "shine": 0.05,
			"pattern": "ink", "pattern_colors": [Color("1d1736"), Color("d8341c")]},
		"black": {"body": Color("1d1a22"), "base": Color("d8341c"), "ink": Color("f4ecd8"), "label": Color("ffffff"), "label_outline": Color("000000"), "shine": 0.3,
			"pattern": "ink", "pattern_colors": [Color("f4ecd8"), Color("d8341c")]},
	},
	"pieces_sequins": {
		"name": "Sequins", "rarity": "epic", "collection": "concert_stage", "desc": "Rows of shimmering sequins that catch the stage lights.",
		"swatch": [Color("c8ccd8"), Color("ff9ef0"), Color("6a2ad6"), Color("3ad6ff")],
		"white": {"body": Color("c8ccd8"), "base": Color("b84dff"), "ink": Color("ff2bd6"), "label": Color("2a1a4a"), "label_outline": Color("ffffff"), "shine": 1.0,
			"pattern": "sequins", "pattern_colors": [Color("ff9ef0")], "glow_slots": [7], "glow_energy": 1.5},
		"black": {"body": Color("6a2ad6"), "base": Color("3ad6ff"), "ink": Color("3ad6ff"), "label": Color("ffffff"), "label_outline": Color("1a0a3a"), "shine": 1.0,
			"pattern": "sequins", "pattern_colors": [Color("3ad6ff")], "glow_slots": [7], "glow_energy": 1.5},
	},
	"pieces_tiger": {
		"name": "Tiger Stripes", "rarity": "rare", "season": "lunar_new_year", "desc": "White tiger against golden tiger, stripes and all.",
		"swatch": [Color("f6f0e6"), Color("2a2224"), Color("ff8a2a"), Color("d62828")],
		"white": {"body": Color("f6f0e6"), "base": Color("d62828"), "ink": Color("ffcf3f"), "label": Color("2a2224"), "label_outline": Color("ffffff"), "shine": 0.2,
			"pattern": "tiger", "pattern_colors": [Color("2a2224")]},
		"black": {"body": Color("ff8a2a"), "base": Color("ffcf3f"), "ink": Color("d62828"), "label": Color("ffffff"), "label_outline": Color("3a1a00"), "shine": 0.2,
			"pattern": "tiger", "pattern_colors": [Color("1d1736")]},
	},
	# --- World Cultures (WorldCultures) ---
	"pieces_kintsugi": {
		"name": "Kintsugi", "rarity": "epic", "collection": "world_japan", "desc": "Glazed pottery mended with seams of gold: cream porcelain, or black raku.",
		"swatch": [Color("f2ebdc"), Color("e8b43a"), Color("2e2a34"), Color("d8402e")],
		"white": {"body": Color("f2ebdc"), "base": Color("d8402e"), "ink": Color("c8902a"), "label": Color("2a2630"), "label_outline": Color("ffffff"), "shine": 0.6,
			"pattern": "kintsugi", "pattern_colors": [Color("e8b43a")], "glow_slots": [1], "glow_energy": 0.8},
		"black": {"body": Color("2e2a34"), "base": Color("e8b43a"), "ink": Color("ffd56a"), "label": Color("ffffff"), "label_outline": Color("120e16"), "shine": 0.6,
			"pattern": "kintsugi", "pattern_colors": [Color("ffc83a")], "glow_slots": [1], "glow_energy": 1.0},
	},
	"pieces_carnaval_plumes": {
		"name": "Plumes", "rarity": "epic", "collection": "world_brazil", "desc": "Feathers in every carnival colour and twinkling gold sequins, on ivory or on midnight purple.",
		"swatch": [Color("fff6e6"), Color("ff3d8a"), Color("3a1a5a"), Color("ffcf1f")],
		"white": {"body": Color("fff6e6"), "base": Color("12a05a"), "ink": Color("e8246e"), "label": Color("2a1a3a"), "label_outline": Color("ffffff"), "shine": 0.5,
			"pattern": "plumes", "pattern_colors": [Color("ff3d8a"), Color("ffcf1f"), Color("12a05a"), Color("1f6fd8"), Color("ffcf1f")], "glow_slots": [5], "glow_energy": 0.8},
		"black": {"body": Color("3a1a5a"), "base": Color("ffcf1f"), "ink": Color("ffcf1f"), "label": Color("ffffff"), "label_outline": Color("1a0a2a"), "shine": 0.5,
			"pattern": "plumes", "pattern_colors": [Color("ff3d8a"), Color("ffdf3f"), Color("2fd07a"), Color("4a8aff"), Color("ffcf1f")], "glow_slots": [5], "glow_energy": 1.0},
	},
	"pieces_khokhloma": {
		"name": "Khokhloma Gold", "rarity": "epic", "collection": "world_russia", "desc": "Painted lacquer: red berries and black vines on gold, or gold vines on black.",
		"swatch": [Color("f0c860"), Color("d8342c"), Color("1d1a1e"), Color("e8b43a")],
		"white": {"body": Color("f0c860"), "base": Color("d8342c"), "ink": Color("d8342c"), "label": Color("2a1a10"), "label_outline": Color("fff6dc"), "shine": 0.8,
			"pattern": "khokhloma", "pattern_colors": [Color("2a1a14"), Color("6a4a2a"), Color("d8342c")]},
		"black": {"body": Color("1d1a1e"), "base": Color("e8b43a"), "ink": Color("e8b43a"), "label": Color("ffffff"), "label_outline": Color("000000"), "shine": 0.8,
			"pattern": "khokhloma", "pattern_colors": [Color("e8b43a"), Color("f0d070"), Color("d8342c")]},
	},
	"pieces_bunga_raya": {
		"name": "Bunga Raya", "rarity": "epic", "collection": "world_malaysia", "desc": "Batik-painted hibiscus in bloom: red flowers on cream, or on deep river teal.",
		"swatch": [Color("fdf6e8"), Color("e8243e"), Color("14605c"), Color("ffcf3f")],
		"white": {"body": Color("fdf6e8"), "base": Color("8a1a2e"), "ink": Color("e8243e"), "label": Color("2a1018"), "label_outline": Color("ffffff"), "shine": 0.4,
			"pattern": "hibiscus", "pattern_colors": [Color("e8243e"), Color("8a0a1e"), Color("6ab86a"), Color("e8b43a")], "pattern_scale": 1.2},
		"black": {"body": Color("14605c"), "base": Color("e8b43a"), "ink": Color("ffcf3f"), "label": Color("ffffff"), "label_outline": Color("0a2a28"), "shine": 0.4,
			"pattern": "hibiscus", "pattern_colors": [Color("ff4a5a"), Color("8a0a1e"), Color("3fa04a"), Color("ffcf3f")], "pattern_scale": 1.2},
	},
	"pieces_batik_sogan": {
		"name": "Batik Brown", "rarity": "epic", "collection": "world_indonesia", "desc": "Hand-drawn parang batik: brown curls on cream, or cream curls on deep indigo.",
		"swatch": [Color("f2e4c8"), Color("7a4422"), Color("1f3460"), Color("d8a43a")],
		"white": {"body": Color("f2e4c8"), "base": Color("7a4422"), "ink": Color("7a4422"), "label": Color("2a1a0e"), "label_outline": Color("ffffff"), "shine": 0.3,
			"pattern": "parang", "pattern_colors": [Color("7a4422"), Color("2a1a0e"), Color("26406e"), Color("e6d2a8")], "pattern_scale": 1.1},
		"black": {"body": Color("1f3460"), "base": Color("d8a43a"), "ink": Color("f2e4c8"), "label": Color("ffffff"), "label_outline": Color("0a1428"), "shine": 0.3,
			"pattern": "parang", "pattern_colors": [Color("f2e4c8"), Color("0a1428"), Color("d8a43a"), Color("2a4a80")], "pattern_scale": 1.1},
	},
	"pieces_mirror_work": {
		"name": "Mirror Work", "rarity": "epic", "collection": "world_india", "desc": "Little round mirrors stitched on with bright thread that glint as your pieces move, on saffron or on deep magenta.",
		"swatch": [Color("ff9a2a"), Color("8a1048"), Color("e8eef8"), Color("27b86a")],
		"white": {"body": Color("ff9a2a"), "base": Color("8a1048"), "ink": Color("8a1048"), "label": Color("2a1028"), "label_outline": Color("ffffff"), "shine": 0.5,
			"pattern": "mirrorwork", "pattern_colors": [Color("d81b72"), Color("27b86a"), Color("ffd23f")], "glow_slots": [7], "glow_energy": 0.7},
		"black": {"body": Color("8a1048"), "base": Color("ffc23a"), "ink": Color("ffc23a"), "label": Color("ffffff"), "label_outline": Color("2a0818"), "shine": 0.5,
			"pattern": "mirrorwork", "pattern_colors": [Color("0f7a82"), Color("ffc23a"), Color("ff8a1f")], "glow_slots": [7], "glow_energy": 0.9},
	},
	"pieces_marigold": {
		"name": "Cempasúchil", "rarity": "epic", "collection": "world_mexico", "desc": "Round orange marigolds and fresh leaves, on sunny yellow or on deep violet.",
		"swatch": [Color("ffe9a8"), Color("ff8a1f"), Color("4a1e7a"), Color("27a86a")],
		"white": {"body": Color("ffe9a8"), "base": Color("1f4ac0"), "ink": Color("d81b6a"), "label": Color("3a1a10"), "label_outline": Color("ffffff"), "shine": 0.4,
			"pattern": "marigold", "pattern_colors": [Color("ff8a1f"), Color("ffb020"), Color("3f9a3a"), Color("7a3a10")], "pattern_scale": 1.1},
		"black": {"body": Color("4a1e7a"), "base": Color("ffc83a"), "ink": Color("ffc83a"), "label": Color("ffffff"), "label_outline": Color("1a0a2a"), "shine": 0.4,
			"pattern": "marigold", "pattern_colors": [Color("ff8a1f"), Color("ffc83a"), Color("27a86a"), Color("7a3a10")], "pattern_scale": 1.1},
	},
	"pieces_celadon": {
		"name": "Celadon Cranes", "rarity": "epic", "collection": "world_korea", "desc": "Jade-green crackled glaze inlaid with white cranes and clouds, or the same on deep ink blue.",
		"swatch": [Color("9ec8a8"), Color("fbf7ee"), Color("1f3a4a"), Color("f0c030")],
		"white": {"body": Color("9ec8a8"), "base": Color("c8302a"), "ink": Color("1f5a46"), "label": Color("1a2420"), "label_outline": Color("ffffff"), "shine": 0.8,
			"pattern": "celadon", "pattern_colors": [Color("6a9a7a"), Color("c8302a")], "pattern_scale": 1.1},
		"black": {"body": Color("1f3a4a"), "base": Color("f0c030"), "ink": Color("9ec8a8"), "label": Color("ffffff"), "label_outline": Color("0a141a"), "shine": 0.8,
			"pattern": "celadon", "pattern_colors": [Color("3a5a6a"), Color("f0c030")], "pattern_scale": 1.1},
	},
	"pieces_benjarong": {
		"name": "Benjarong", "rarity": "epic", "collection": "world_thailand", "desc": "Five-colour enamel porcelain: little flower medallions outlined in gold, on jade or on deep plum.",
		"swatch": [Color("1f8a8a"), Color("ff8ab8"), Color("4a1a3a"), Color("e0b030")],
		"white": {"body": Color("2aa0a0"), "base": Color("e0b030"), "ink": Color("4a1a3a"), "label": Color("102828"), "label_outline": Color("ffffff"), "shine": 0.8,
			"pattern": "benjarong", "pattern_colors": [Color("ff8ab8"), Color("ffd23f"), Color("2fa86a"), Color("e0b030")], "pattern_scale": 1.1},
		"black": {"body": Color("4a1a3a"), "base": Color("e0b030"), "ink": Color("e0b030"), "label": Color("ffffff"), "label_outline": Color("1a0a14"), "shine": 0.8,
			"pattern": "benjarong", "pattern_colors": [Color("2aa0a0"), Color("ffd23f"), Color("ff8ab8"), Color("e0b030")], "pattern_scale": 1.1},
	},
	"pieces_silk_lantern": {
		"name": "Silk Glow", "rarity": "epic", "collection": "world_vietnam", "desc": "Rows of glowing silk lanterns in every colour, on ochre or on night indigo.",
		"swatch": [Color("f0c050"), Color("ff4a3a"), Color("1a2a5a"), Color("4ad87a")],
		"white": {"body": Color("f6d27a"), "base": Color("c8302a"), "ink": Color("c8302a"), "label": Color("221a14"), "label_outline": Color("ffffff"), "shine": 0.5,
			"pattern": "silk_lanterns", "pattern_colors": [Color("ff4a3a"), Color("4ad87a"), Color("4a8aff"), Color("b85aff"), Color("ff6ab8")], "glow_slots": [1, 2, 3, 4, 5], "glow_energy": 0.25},
		"black": {"body": Color("1a2a5a"), "base": Color("f0c050"), "ink": Color("f0c050"), "label": Color("ffffff"), "label_outline": Color("0a1028"), "shine": 0.5,
			"pattern": "silk_lanterns", "pattern_colors": [Color("ff4a3a"), Color("ffc83a"), Color("4ad87a"), Color("b85aff"), Color("ff6ab8")], "glow_slots": [1, 2, 3, 4, 5], "glow_energy": 0.6},
	},
	"pieces_cinnabar": {
		"name": "Cinnabar", "rarity": "epic", "collection": "world_china", "desc": "Red lacquer carved in deep swirls, or black lacquer carved the same way, lit by the light.",
		"swatch": [Color("c83a2a"), Color("7a1a14"), Color("2a2222"), Color("e0b040")],
		"white": {"body": Color("d8483a"), "base": Color("e0b040"), "ink": Color("2a2222"), "label": Color("2a1010"), "label_outline": Color("fff4e8"), "shine": 0.7,
			"pattern": "cinnabar", "pattern_colors": [Color("8a2018")]},
		"black": {"body": Color("2e2828"), "base": Color("c83a2a"), "ink": Color("e0b040"), "label": Color("ffffff"), "label_outline": Color("000000"), "shine": 0.7,
			"pattern": "cinnabar", "pattern_colors": [Color("141010")]},
	},
	"pieces_venetian_glass": {
		"name": "Venetian Glass", "rarity": "epic", "collection": "world_italy", "desc": "Glass set with millefiori canes, little flowers of petals and coloured rings, in pale aqua or deep cobalt.",
		"swatch": [Color("dcefee"), Color("1a2a6a"), Color("ff6a8a"), Color("ffd23f")],
		"white": {"body": Color("dcefee"), "base": Color("e8b43a"), "ink": Color("1f3a8a"), "label": Color("14203a"), "label_outline": Color("ffffff"), "shine": 0.8,
			"pattern": "millefiori", "pattern_colors": [Color("2a6ad8"), Color("ffffff"), Color("ffd23f"), Color("ff6a8a"), Color("27a86a")]},
		"black": {"body": Color("1a2a6a"), "base": Color("e8b43a"), "ink": Color("ffd23f"), "label": Color("ffffff"), "label_outline": Color("0a1028"), "shine": 0.8,
			"pattern": "millefiori", "pattern_colors": [Color("ff6a8a"), Color("ffffff"), Color("ffd23f"), Color("3ab8e8"), Color("f08a20")]},
	},
	"pieces_provence_print": {
		"name": "Provence Print", "rarity": "epic", "collection": "world_france", "desc": "Printed cotton in a small all-over pattern of flower medallions and sprigs: sunny ochre, or deep Provence blue.",
		"swatch": [Color("f0b830"), Color("2a4a9a"), Color("c8302a"), Color("fbf6e8")],
		"white": {"body": Color("f0b830"), "base": Color("c8302a"), "ink": Color("2a4a9a"), "label": Color("2a1a10"), "label_outline": Color("fff6e0"), "shine": 0.35,
			"pattern": "provence_print", "pattern_colors": [Color("c8302a"), Color("fbf6e8"), Color("4a7a2a"), Color("2a4a9a"), Color("8a5a1a")]},
		"black": {"body": Color("2a4a9a"), "base": Color("f0b830"), "ink": Color("f0b830"), "label": Color("ffffff"), "label_outline": Color("0a1438"), "shine": 0.35,
			"pattern": "provence_print", "pattern_colors": [Color("fbf6e8"), Color("f0b830"), Color("8ac0e8"), Color("c8302a"), Color("8ab0e0")]},
	},
	"pieces_silk_shawl": {
		"name": "Silk Shawl", "rarity": "epic", "collection": "world_spain", "desc": "Embroidered silk like a dancer's shawl: big roses and buds on cream, or bright blooms on black.",
		"swatch": [Color("fbf2e0"), Color("1d1a22"), Color("c8102e"), Color("ff7a9a")],
		"white": {"body": Color("fbf2e0"), "base": Color("c8102e"), "ink": Color("1d1a22"), "label": Color("2a1018"), "label_outline": Color("ffffff"), "shine": 0.7,
			"pattern": "manton", "pattern_colors": [Color("c8102e"), Color("8a0820"), Color("ff7a9a"), Color("3a8a4a"), Color("e8a820")]},
		"black": {"body": Color("1d1a22"), "base": Color("e8a820"), "ink": Color("ff7a9a"), "label": Color("ffffff"), "label_outline": Color("000000"), "shine": 0.7,
			"pattern": "manton", "pattern_colors": [Color("e8304a"), Color("a81030"), Color("ffd0dc"), Color("4aa05a"), Color("f2c83a")]},
	},
	"pieces_bone_china": {
		"name": "Bone China", "rarity": "epic", "collection": "world_uk", "desc": "Fine china with a gold edge, sprigged with rosebuds and forget-me-nots, or deep navy sprigged in gold.",
		"swatch": [Color("fbf8f2"), Color("1e2a5a"), Color("ff7aa0"), Color("e8c060")],
		"white": {"body": Color("fbf8f2"), "base": Color("e8c060"), "ink": Color("2f6a44"), "label": Color("1e2a24"), "label_outline": Color("ffffff"), "shine": 0.9,
			"pattern": "china_sprig", "pattern_colors": [Color("ff7aa0"), Color("4a8a4a"), Color("6a9ae8"), Color("c8406a"), Color("e8c060")]},
		"black": {"body": Color("1e2a5a"), "base": Color("e8c060"), "ink": Color("e8c060"), "label": Color("ffffff"), "label_outline": Color("0a1028"), "shine": 0.9,
			"pattern": "china_sprig", "pattern_colors": [Color("e8c060"), Color("c8d8a8"), Color("fbf8f2"), Color("8a6a2a"), Color("e8c060")]},
	},
	"pieces_chip_carving": {
		"name": "Chip Carving", "rarity": "epic", "collection": "world_germany", "desc": "Pale lime wood or dark walnut cut with rosettes of little triangular facets, catching the light.",
		"swatch": [Color("e8c890"), Color("4a2a18"), Color("fff0d0"), Color("8a5a34")],
		"white": {"body": Color("e8c890"), "base": Color("2a5a3a"), "ink": Color("6a3a1a"), "label": Color("2a1608"), "label_outline": Color("fff6e0"), "shine": 0.3,
			"pattern": "chip_carving", "pattern_colors": [Color("fff0d0")]},
		"black": {"body": Color("5a321c"), "base": Color("e8b43a"), "ink": Color("f0c060"), "label": Color("ffffff"), "label_outline": Color("1a0c04"), "shine": 0.3,
			"pattern": "chip_carving", "pattern_colors": [Color("8a5a34")]},
	},
	"pieces_stroopwafel": {
		"name": "Stroopwafels", "rarity": "epic", "collection": "world_netherlands", "desc": "Golden pressed waffles with a grid of little diamonds, or the same dipped in dark chocolate.",
		"swatch": [Color("e0a050"), Color("8a5228"), Color("4a2418"), Color("f2b82a")],
		"white": {"body": Color("e8b060"), "base": Color("26449a"), "ink": Color("6a3418"), "label": Color("2a1608"), "label_outline": Color("fff6e0"), "shine": 0.45,
			"pattern": "waffle", "pattern_colors": [Color("a8682a")]},
		"black": {"body": Color("5a2e1c"), "base": Color("f2b82a"), "ink": Color("f2b82a"), "label": Color("ffffff"), "label_outline": Color("1a0a04"), "shine": 0.6,
			"pattern": "waffle", "pattern_colors": [Color("32180c")]},
	},
	"pieces_green_marble": {
		"name": "Green Marble", "rarity": "epic", "collection": "world_ireland", "desc": "Polished green marble with cloudy greens and winding dark veins, pale or deep.",
		"swatch": [Color("a8d0a0"), Color("1f5a38"), Color("0e2a1a"), Color("e8b84a")],
		"white": {"body": Color("b8dcb0"), "base": Color("e8b84a"), "ink": Color("1f5a38"), "label": Color("0e2a1a"), "label_outline": Color("ffffff"), "shine": 0.85,
			"pattern": "serpentine", "pattern_colors": [Color("2f6a44"), Color("8ac08a")]},
		"black": {"body": Color("1f5a38"), "base": Color("e8b84a"), "ink": Color("e8b84a"), "label": Color("ffffff"), "label_outline": Color("061a0e"), "shine": 0.85,
			"pattern": "serpentine", "pattern_colors": [Color("0a2a16"), Color("3a7a50")]},
	},
	"pieces_hammered_copper": {
		"name": "Beaten Copper", "rarity": "epic", "collection": "world_turkey", "desc": "Beaten metal with little round dimples catching the light, in tinned silver or warm copper, with a fine engraved band.",
		"swatch": [Color("dcdcd4"), Color("c8643a"), Color("e0b040"), Color("6a2a14")],
		"white": {"body": Color("dcdcd4"), "base": Color("17868c"), "ink": Color("16203a"), "label": Color("16203a"), "label_outline": Color("ffffff"), "shine": 0.95,
			"pattern": "hammered", "pattern_colors": [Color("8a8a84")]},
		"black": {"body": Color("c0603a"), "base": Color("e0b040"), "ink": Color("fff0d0"), "label": Color("ffffff"), "label_outline": Color("3a1408"), "shine": 0.95,
			"pattern": "hammered", "pattern_colors": [Color("6a2a14")]},
	},
	"pieces_alpaca_fleece": {
		"name": "Alpaca Fleece", "rarity": "epic", "collection": "world_peru", "desc": "Soft curly alpaca wool, every little curl catching the light: creamy white, or warm chocolate brown.",
		"swatch": [Color("f4ecdc"), Color("6a4a34"), Color("c8306a"), Color("f2b42a")],
		"white": {"body": Color("f4ecdc"), "base": Color("c8306a"), "ink": Color("2a1420"), "label": Color("2a1420"), "label_outline": Color("ffffff"), "shine": 0.1,
			"pattern": "fleece", "pattern_colors": [Color("b89e7a")]},
		"black": {"body": Color("6a4a34"), "base": Color("1a8a8a"), "ink": Color("fff0d8"), "label": Color("ffffff"), "label_outline": Color("2a1408"), "shine": 0.1,
			"pattern": "fleece", "pattern_colors": [Color("2e1c10")]},
	},
	"pieces_painted_tin": {
		"name": "Painted Tin", "rarity": "epic", "collection": "world_argentina", "desc": "Corrugated tin sheets nailed up in patches of colour like a port house: sunny pastels, or deep red, green and navy.",
		"swatch": [Color("f2c230"), Color("7ac0e8"), Color("d8302a"), Color("1f3a6a")],
		"white": {"body": Color("f4ecd8"), "base": Color("c8102e"), "ink": Color("1d1a1a"), "label": Color("1d1a1a"), "label_outline": Color("ffffff"), "shine": 0.5,
			"pattern": "painted_tin", "pattern_colors": [Color("f2c230"), Color("7ac0e8"), Color("f0a0b8"), Color("9ad8a8"), Color("fbf8f0")]},
		"black": {"body": Color("3a2a2a"), "base": Color("f2c230"), "ink": Color("fff0d8"), "label": Color("ffffff"), "label_outline": Color("1d1a1a"), "shine": 0.5,
			"pattern": "painted_tin", "pattern_colors": [Color("a81e24"), Color("1f6a4a"), Color("1f3a6a"), Color("8a4a1e"), Color("2a2630")]},
	},
	"pieces_blue_denim": {
		"name": "Blue Denim", "rarity": "epic", "collection": "world_usa", "desc": "Twill-woven denim with a faded wash and a stitched seam in orange thread: light stonewash, or deep raw indigo.",
		"swatch": [Color("7a9ac8"), Color("1f2e5a"), Color("e8902a")],
		"white": {"body": Color("8aa8d0"), "base": Color("d02a3a"), "ink": Color("1a1d2a"), "label": Color("1a1d2a"), "label_outline": Color("ffffff"), "shine": 0.1,
			"pattern": "denim", "pattern_colors": [Color("5a7aa8"), Color("e8902a")]},
		"black": {"body": Color("24345e"), "base": Color("f6c02a"), "ink": Color("fff0d8"), "label": Color("ffffff"), "label_outline": Color("101830"), "shine": 0.1,
			"pattern": "denim", "pattern_colors": [Color("141e3e"), Color("e8902a")]},
	},
	"pieces_lumber_check": {
		"name": "Lumber Check", "rarity": "epic", "collection": "world_canada", "desc": "Brushed flannel in big woven checks: red and cream, or the classic red and black.",
		"swatch": [Color("c8302a"), Color("1d1a1a"), Color("f2ead8")],
		"white": {"body": Color("f2ead8"), "base": Color("1f5a3a"), "ink": Color("1f1a16"), "label": Color("1f1a16"), "label_outline": Color("ffffff"), "shine": 0.05,
			"pattern": "buffalo_check", "pattern_colors": [Color("c8302a"), Color("2a2624")]},
		"black": {"body": Color("b8282a"), "base": Color("f2b030"), "ink": Color("fff0d8"), "label": Color("ffffff"), "label_outline": Color("1d1a1a"), "shine": 0.05,
			"pattern": "buffalo_check", "pattern_colors": [Color("1d1a1a"), Color("f2b030")]},
	},
	"pieces_pink_conch": {
		"name": "Pink Conch", "rarity": "epic", "collection": "world_caribbean", "desc": "The glossy inside of a conch shell, pink fading to cream in whorls with a pearly sheen: shell pink, or deep coral.",
		"swatch": [Color("f8c8c0"), Color("f08a8a"), Color("8a2a3a")],
		"white": {"body": Color("f8d0c8"), "base": Color("18a8b0"), "ink": Color("1a2230"), "label": Color("1a2230"), "label_outline": Color("ffffff"), "shine": 0.95,
			"pattern": "conch", "pattern_colors": [Color("e8908a"), Color("fbeee6")]},
		"black": {"body": Color("9a3040"), "base": Color("f8c830"), "ink": Color("fff0e8"), "label": Color("ffffff"), "label_outline": Color("3a0a14"), "shine": 0.95,
			"pattern": "conch", "pattern_colors": [Color("6a1a28"), Color("c8606a")]},
	},
	"pieces_opal": {
		"name": "Opal", "rarity": "epic", "collection": "world_australia", "desc": "Polished opal with patches of fire, green, blue and violet flashing through it: milky white, or black opal.",
		"swatch": [Color("eef2f4"), Color("2ab8a0"), Color("4a6ae8"), Color("1d1a26")],
		"white": {"body": Color("eaeef2"), "base": Color("b0461a"), "ink": Color("2a1a14"), "label": Color("2a1a14"), "label_outline": Color("ffffff"), "shine": 0.95,
			"pattern": "opal", "pattern_colors": [Color("8ad8ff"), Color("9af0b8"), Color("ffb0d8"), Color("ffd890"), Color("b8a8ff")]},
		"black": {"body": Color("1d1a26"), "base": Color("f4b82a"), "ink": Color("f0f4ff"), "label": Color("ffffff"), "label_outline": Color("0a0a12"), "shine": 0.95,
			"pattern": "opal", "pattern_colors": [Color("2a7aff"), Color("2ad8a0"), Color("ff4a8a"), Color("ff9a2a"), Color("8a4aff")]},
	},
	"pieces_kiwifruit": {
		"name": "Kiwifruit", "rarity": "epic", "collection": "world_nz", "desc": "Juicy slices of kiwifruit with a pale core and a ring of tiny seeds: golden, or bright green.",
		"swatch": [Color("f6dc60"), Color("6ab83a"), Color("5a4028")],
		"white": {"body": Color("c8a878"), "base": Color("1a7a6a"), "ink": Color("13221c"), "label": Color("13221c"), "label_outline": Color("ffffff"), "shine": 0.6,
			"pattern": "kiwifruit", "pattern_colors": [Color("f6dc60"), Color("fff8d8"), Color("3a2a1a")]},
		"black": {"body": Color("5a4028"), "base": Color("c8202e"), "ink": Color("f4fff0"), "label": Color("ffffff"), "label_outline": Color("102010"), "shine": 0.6,
			"pattern": "kiwifruit", "pattern_colors": [Color("5ab030"), Color("e8f0c8"), Color("1d1a14")]},
	},
	"pieces_turtle_shell": {
		"name": "Turtle Shell", "rarity": "epic", "collection": "world_polynesia", "desc": "Glossy plates like a sea turtle's shell, amber streaked with brown: honey gold, or deep olive brown.",
		"swatch": [Color("e8b860"), Color("6a4a20"), Color("3a3a1a")],
		"white": {"body": Color("eac078"), "base": Color("13808e"), "ink": Color("102a36"), "label": Color("102a36"), "label_outline": Color("ffffff"), "shine": 0.95,
			"pattern": "turtle_shell", "pattern_colors": [Color("a8702a"), Color("6a4a20")]},
		"black": {"body": Color("5a4a24"), "base": Color("f6c84a"), "ink": Color("fff4dc"), "label": Color("ffffff"), "label_outline": Color("1a1408"), "shine": 0.95,
			"pattern": "turtle_shell", "pattern_colors": [Color("2a2410"), Color("1a1408")]},
	},
	"pieces_mosaic_glaze": {
		"name": "Mosaic Glaze", "rarity": "epic", "collection": "world_morocco", "desc": "Little hand-cut glazed tiles set in pale grout, each a different shade with a gleam of glaze: zellige green flecked with saffron, or cobalt flecked with white.",
		"swatch": [Color("1f8a6a"), Color("2a4aa8"), Color("f2b830")],
		"white": {"body": Color("2a9a76"), "base": Color("f2b830"), "ink": Color("10302a"), "label": Color("ffffff"), "label_outline": Color("10302a"), "shine": 0.95,
			"pattern": "mosaic_glaze", "pattern_colors": [Color("f2b830"), Color("f2ead8")]},
		"black": {"body": Color("2a4aa8"), "base": Color("c8643a"), "ink": Color("f6ecd8"), "label": Color("ffffff"), "label_outline": Color("101a40"), "shine": 0.95,
			"pattern": "mosaic_glaze", "pattern_colors": [Color("f2ead8"), Color("d8d0c0")]},
	},
	"pieces_zebra_stripes": {
		"name": "Zebra Stripes", "rarity": "epic", "collection": "world_kenya", "desc": "Bold zebra stripes that wave, fork and taper: black on white, or cream on near-black.",
		"swatch": [Color("f8f6f0"), Color("1e1c20"), Color("d8b450")],
		"white": {"body": Color("f8f6f0"), "base": Color("d8b450"), "ink": Color("1e1c20"), "label": Color("1e1c20"), "label_outline": Color("ffffff"), "shine": 0.7,
			"pattern": "zebra", "pattern_colors": [Color("1e1c20")]},
		"black": {"body": Color("2a2628"), "base": Color("b8521a"), "ink": Color("fdf6e6"), "label": Color("ffffff"), "label_outline": Color("1e1c20"), "shine": 0.7,
			"pattern": "zebra", "pattern_colors": [Color("e8dcc0")]},
	},
	"pieces_aso_oke": {
		"name": "Aso Oke", "rarity": "epic", "collection": "world_nigeria", "desc": "Hand-woven strip cloth sewn edge to edge, fine warp stripes running down every strip and little woven floats on every other: cream and wine with gold, or indigo with silver.",
		"swatch": [Color("f2e6cc"), Color("8a2a3a"), Color("1e2a6a")],
		"white": {"body": Color("f2e6cc"), "base": Color("8a2a3a"), "ink": Color("3a1418"), "label": Color("3a1418"), "label_outline": Color("ffffff"), "shine": 0.6,
			"pattern": "aso_oke", "pattern_colors": [Color("8a2a3a"), Color("e0b040")]},
		"black": {"body": Color("1e2a6a"), "base": Color("f6c81e"), "ink": Color("f7f5ee"), "label": Color("ffffff"), "label_outline": Color("141a38"), "shine": 0.6,
			"pattern": "aso_oke", "pattern_colors": [Color("3a5ab8"), Color("d8dce8")]},
	},
	"pieces_aloe_spots": {
		"name": "Aloe Leaf", "rarity": "epic", "collection": "world_south_africa", "desc": "Blue-green aloe leaf freckled with rows of little white dashes, or deep bronze-green with coral flecks.",
		"swatch": [Color("6a9a8a"), Color("f2f6f0"), Color("f0702a")],
		"white": {"body": Color("7aaa9a"), "base": Color("f0702a"), "ink": Color("1e3a30"), "label": Color("ffffff"), "label_outline": Color("1e3a30"), "shine": 0.7,
			"pattern": "aloe_spots", "pattern_colors": [Color("f2f6f0"), Color("5a8a7a")]},
		"black": {"body": Color("3a5a4a"), "base": Color("c8386a"), "ink": Color("f2f6f0"), "label": Color("ffffff"), "label_outline": Color("1a2a22"), "shine": 0.7,
			"pattern": "aloe_spots", "pattern_colors": [Color("f6a080"), Color("2a4a3a")]},
	},
	"pieces_strip_weave": {
		"name": "Strip Weave", "rarity": "epic", "collection": "world_ghana", "desc": "Narrow woven strips sewn side by side, running through blocks of stripes, bars, steps and checks of our own: gold with green and black, or teal with gold and coral.",
		"swatch": [Color("f2b420"), Color("1e6a3a"), Color("1a7a7a")],
		"white": {"body": Color("f2b420"), "base": Color("1e6a3a"), "ink": Color("241810"), "label": Color("241810"), "label_outline": Color("ffffff"), "shine": 0.6,
			"pattern": "strip_weave", "pattern_colors": [Color("1e6a3a"), Color("241810")]},
		"black": {"body": Color("1a6a6a"), "base": Color("f2b420"), "ink": Color("fcf6e8"), "label": Color("ffffff"), "label_outline": Color("102a2a"), "shine": 0.6,
			"pattern": "strip_weave", "pattern_colors": [Color("f2b420"), Color("e8604a")]},
	},
	"pieces_coffee_beans": {
		"name": "Coffee Beans", "rarity": "epic", "collection": "world_ethiopia", "desc": "A heap of glossy roasted coffee beans, each with its crease: light caramel roast, or deep dark roast.",
		"swatch": [Color("b8783a"), Color("4a2a18"), Color("2a1810")],
		"white": {"body": Color("c08848"), "base": Color("a82a6a"), "ink": Color("2a1810"), "label": Color("ffffff"), "label_outline": Color("2a1810"), "shine": 0.9,
			"pattern": "coffee_beans", "pattern_colors": [Color("a87038"), Color("5a3420")]},
		"black": {"body": Color("4a2a18"), "base": Color("f0b030"), "ink": Color("fbf4ea"), "label": Color("ffffff"), "label_outline": Color("1a0e08"), "shine": 0.9,
			"pattern": "coffee_beans", "pattern_colors": [Color("3a2014"), Color("1a0e08")]},
	},
	"pieces_chameleon_skin": {
		"name": "Chameleon Skin", "rarity": "epic", "collection": "world_madagascar", "desc": "Fine pebbled chameleon scales in bands of colour with a pale stripe: leaf green and turquoise, or flame orange and plum.",
		"swatch": [Color("3aa860"), Color("2ab8b0"), Color("f08a2a")],
		"white": {"body": Color("4ab868"), "base": Color("f08a2a"), "ink": Color("10301e"), "label": Color("ffffff"), "label_outline": Color("10301e"), "shine": 0.8,
			"pattern": "chameleon_skin", "pattern_colors": [Color("2ab8b0"), Color("f6f0b0")]},
		"black": {"body": Color("d8642a"), "base": Color("1e7a50"), "ink": Color("fdf3e8"), "label": Color("ffffff"), "label_outline": Color("3a1408"), "shine": 0.8,
			"pattern": "chameleon_skin", "pattern_colors": [Color("8a2a5a"), Color("f6d060")]},
	},
	"pieces_pearl_nacre": {
		"name": "Pearl Nacre", "rarity": "epic", "collection": "world_arabia", "desc": "The shimmer inside a pearl shell, soft swirling bands of pink, sea-green and gold: milky white, or a deep dark pearl.",
		"swatch": [Color("f6f0ea"), Color("f0c8d0"), Color("2a3a40")],
		"white": {"body": Color("f6f0ea"), "base": Color("0e7480"), "ink": Color("22180f"), "label": Color("22180f"), "label_outline": Color("ffffff"), "shine": 1.0,
			"pattern": "pearl_nacre", "pattern_colors": [Color("f0c8d0"), Color("c8e8e0")]},
		"black": {"body": Color("34424a"), "base": Color("e8b840"), "ink": Color("f6f0ea"), "label": Color("ffffff"), "label_outline": Color("101820"), "shine": 1.0,
			"pattern": "pearl_nacre", "pattern_colors": [Color("6a5a7a"), Color("3a6a6a")]},
	},
}

static var _materials: Dictionary = {}
static var _font: Font


static func board_theme(slug: String) -> Dictionary:
	return BOARD_THEMES.get(slug, BOARD_THEMES[DEFAULT_BOARD])


static func piece_skin(slug: String) -> Dictionary:
	return PIECE_SKINS.get(slug, PIECE_SKINS[DEFAULT_PIECES])


static func territory(slug: String) -> Dictionary:
	return TERRITORIES.get(slug, TERRITORIES[DEFAULT_TERRITORY])


## part: frame, bed, tile_a, tile_b, divider, outline
static func board_material(slug: String, part: String) -> Material:
	var key := "board/%s/%s" % [slug, part]
	if _materials.has(key):
		return _materials[key]
	var theme := board_theme(slug)
	var m: StandardMaterial3D
	match part:
		"tile_a", "tile_b":
			m = toon(theme[part], theme.get("tile_shine", 0.0))
			if theme.get("tile_shine", 0.0) > 0.0:
				m.rim_enabled = false  # Flat tiles at a grazing angle would wash out.
			_apply_pattern(m, theme.get("tile_pattern", ""), theme.get("pattern_glow"), true, 0.5, theme[part], theme)
		"frame":
			m = toon(theme[part])
			var frame_pattern: String = theme.get("frame_pattern", "")
			if frame_pattern != "":
				_apply_pattern(m, frame_pattern, null, true, 0.5, theme[part],
					{"pattern_colors": theme.get("frame_colors", []), "pattern_scale": theme.get("frame_scale", 0.5)})
		"bed", "divider":
			m = toon(theme[part])
			if theme["glow"] > 0.0:
				m.emission_enabled = true
				m.emission = theme[part]
				m.emission_energy_multiplier = theme["glow"]
		"outline":
			m = outline_material(INK)
		_:
			m = toon(theme.get("tile_a", Color.WHITE))
	_materials[key] = m
	return m


## Tile material for one half of the board; null for "default" (use the board theme's tiles).
## part: tile_a, tile_b
static func territory_material(slug: String, part: String) -> Material:
	if slug == DEFAULT_TERRITORY or not TERRITORIES.has(slug):
		return null
	var key := "territory/%s/%s" % [slug, part]
	if _materials.has(key):
		return _materials[key]
	var info: Dictionary = TERRITORIES[slug]
	var m := toon(info[part], info.get("shine", 0.0))
	if info.get("shine", 0.0) > 0.0:
		m.rim_enabled = false  # Flat tiles at a grazing angle would wash out.
	_apply_pattern(m, info.get("pattern", ""), info.get("pattern_glow"), true, 0.5, info[part], info)
	_materials[key] = m
	return m


## part: body, base, insignia, emblem, outline
static func piece_material(slug: String, side: String, part: String) -> Material:
	var key := "piece/%s/%s/%s" % [slug, side, part]
	if _materials.has(key):
		return _materials[key]
	var skin: Dictionary = piece_skin(slug)[side]
	var glow: Variant = skin.get("glow")
	var m: StandardMaterial3D
	match part:
		"body":
			m = toon(skin["body"], skin["shine"])
			if glow is Color:
				m.emission_enabled = true
				m.emission = glow
				m.emission_energy_multiplier = 0.55
			_apply_pattern(m, skin.get("pattern", ""), skin.get("pattern_glow"), false, 1.6, skin["body"], skin)
		"base":
			m = toon(skin["base"], skin["shine"] * 0.5)
			if skin.has("outline"):
				m.emission_enabled = true
				m.emission = skin["outline"]
				m.emission_energy_multiplier = 0.35
		"insignia":
			m = toon(skin["ink"], 0.6)
			if glow is Color:
				m.emission_enabled = true
				m.emission = skin["ink"]
				m.emission_energy_multiplier = 1.4
		"emblem":
			m = toon(skin["ink"], 0.4)
			if skin.has("outline"):
				m.emission_enabled = true
				m.emission = skin["ink"]
				m.emission_energy_multiplier = 1.2
		"outline":
			if skin.has("outline"):
				var neon: Color = skin["outline"]
				var boost: float = skin.get("outline_glow", 1.0)
				m = outline_material(Color(neon.r * boost, neon.g * boost, neon.b * boost, 1.0))
			else:
				m = outline_material(INK)
	if part in ["insignia", "emblem"]:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[key] = m
	return m


## {color, outline} for the rank text on a piece face.
static func piece_label_colors(slug: String, side: String) -> Dictionary:
	var skin: Dictionary = piece_skin(slug)[side]
	return {"color": skin["label"], "outline": skin["label_outline"]}


## Deprecated: arenas own the sky and ambient now. Kept for callers that still ask.
static func board_environment(slug: String) -> Dictionary:
	var theme := board_theme(slug)
	return {"sky_top": theme.get("sky_top", Color("3f8cff")), "sky_horizon": theme.get("sky_horizon", Color("ffe1c4")),
		"ambient": theme.get("ambient", Color("dccfee"))}


## Cel-shaded material: hard terminator (toon diffuse) and, when `shine` > 0, a small crisp toon
## highlight plus a rim light so rounded pieces pop. Flat surfaces (the board) use shine 0: rim
## light on a surface seen at a grazing angle would wash it out.
static func toon(color: Color, shine := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.roughness = 0.3
	if shine <= 0.0:
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		return m
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = lerpf(0.45, 0.2, shine)
	m.metallic_specular = lerpf(0.2, 0.7, shine)
	m.rim_enabled = true
	m.rim = lerpf(0.1, 0.35, shine)
	m.rim_tint = 0.5
	return m


## Inverted-hull outline: draw only the back faces of a slightly grown copy, flat colour. Colours
## brighter than 1.0 (HDR) bloom under the environment's glow, which is how neon outlines shine.
static func outline_material(color: Color) -> StandardMaterial3D:
	var key := "outline/%s/%s/%s/%s" % [color.r, color.g, color.b, color.a]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.albedo_color = color
	_materials[key] = m
	return m


## Soft tinted blob under each piece; grounds pieces even where real shadows are cut short.
static func contact_shadow_material() -> StandardMaterial3D:
	if _materials.has("contact_shadow"):
		return _materials["contact_shadow"]
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.16, 0.1, 0.32, 0.35))
	gradient.set_color(1, Color(0.16, 0.1, 0.32, 0.0))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _radial(gradient)
	_materials["contact_shadow"] = m
	return m


## Rounded display font (Fredoka, OFL) shared by 3D labels and, if wanted, the UI.
static func display_font(weight := 650) -> Font:
	if _font == null:
		var base: Font = load("res://assets/fonts/Fredoka.ttf")
		var variation := FontVariation.new()
		variation.base_font = base
		var server := TextServerManager.get_primary_interface()
		variation.variation_opentype = {server.name_to_tag("wght"): weight}
		_font = variation
	return _font


## Unshaded ground with soft polka dots (the classic menu backdrop), for arenas that want it.
static func polka_floor_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.albedo_texture = _dots_texture()
	m.uv1_scale = Vector3(60.0, 60.0, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


# --- Procedural patterns ----------------------------------------------------------------------

## Adds a seamless procedural texture. Plain patterns tint the albedo; glowing ones (cracks,
## specks, panel_glow) add an emission map in `glow` colour. World-space triplanar mapping keeps
## board patterns continuous across tiles; pieces map in object space. Coloured patterns
## (LookPatterns) paint the surface's own colour `base` with the item's pattern_colors (`info`).
static func _apply_pattern(m: StandardMaterial3D, pattern: String, glow: Variant, world: bool, scale: float, base := Color.WHITE, info := {}) -> void:
	if pattern == "":
		return
	if LookPatterns.has(pattern):
		# Coloured patterns are drawn bigger than the grey ones: on a chip the texture spans the face.
		_apply_motif(m, pattern, base, info, world, info.get("pattern_scale", scale if world else 1.0))
		return
	var emissive := pattern in ["cracks", "specks", "panel_glow", "circuit"]
	var tex := pattern_texture(pattern)
	if emissive:
		m.emission_enabled = true
		m.emission = glow if glow is Color else Color.WHITE
		m.emission_energy_multiplier = 2.0 if pattern != "specks" else 2.6
		m.emission_texture = tex
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY  # The pattern masks the glow colour.
		if pattern == "panel_glow":
			m.albedo_texture = pattern_texture("panel")
		elif pattern == "circuit":
			m.albedo_texture = pattern_texture("circuit_board")
	else:
		m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = world
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## A coloured LookPatterns texture: the albedo carries the colours (the material's own colour goes
## white), and glow_slots light those colours up through an emission mask. Same material features
## as the grey patterns above, so no new shader to compile.
static func _apply_motif(m: StandardMaterial3D, pattern: String, base: Color, info: Dictionary, world: bool, scale: float) -> void:
	var palette: Array = info.get("pattern_colors", [])
	m.albedo_color = Color.WHITE
	m.albedo_texture = LookPatterns.texture(pattern, base, palette)
	var slots: Array = info.get("glow_slots", [])
	if not slots.is_empty():
		m.emission_enabled = true
		m.emission = Color.WHITE
		m.emission_energy_multiplier = info.get("glow_energy", 1.0)
		m.emission_texture = LookPatterns.glow_texture(pattern, base, palette, slots)
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.uv1_triplanar = true
	m.uv1_world_triplanar = world
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func pattern_texture(pattern: String) -> Texture2D:
	var key := "pattern/" + pattern
	if _materials.has(key):
		return _materials[key]
	const SIZE := 128
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var u := (x + 0.5) / SIZE
			var v := (y + 0.5) / SIZE
			var value := _pattern_value(pattern, u, v, x, y, SIZE)
			image.set_pixel(x, y, Color(value, value, value))
	image.generate_mipmaps()
	var tex := ImageTexture.create_from_image(image)
	_materials[key] = tex
	return tex


@warning_ignore("integer_division")
static func _pattern_value(pattern: String, u: float, v: float, x: int, y: int, _size: int) -> float:
	match pattern:
		"weave":
			# Basket weave: alternating cells with shading across the strand.
			var cu := floori(u * 8.0)
			var cv := floori(v * 8.0)
			var along := fposmod(u * 8.0, 1.0) if (cu + cv) % 2 == 0 else fposmod(v * 8.0, 1.0)
			return 0.78 + 0.22 * sin(along * PI)
		"veins":
			var t := 2.0 * u + v + 0.15 * sin(TAU * v * 3.0) + 0.1 * sin(TAU * u * 5.0)
			var vein := pow(1.0 - absf(sin(TAU * t * 0.5)), 10.0)
			return 1.0 - 0.32 * vein - 0.05 * sin(TAU * (u * 3.0 + v * 2.0))
		"dapple":
			return 0.9 + 0.1 * sin(TAU * (u * 3.0 + v * 2.0)) * sin(TAU * (u * 2.0 - v * 5.0))
		"waves":
			return 0.86 + 0.14 * sin(TAU * (v * 4.0 + 0.25 * sin(TAU * u * 2.0)))
		"panel":
			var gu := fposmod(u * 2.0, 1.0)
			var gv := fposmod(v * 2.0, 1.0)
			var line := minf(minf(gu, 1.0 - gu), minf(gv, 1.0 - gv))
			var rivet := minf(Vector2(gu - 0.12, gv - 0.12).length(), Vector2(gu - 0.88, gv - 0.88).length())
			return 0.72 if line < 0.025 or rivet < 0.03 else 1.0
		"panel_glow":
			var gu := fposmod(u * 2.0, 1.0)
			var gv := fposmod(v * 2.0, 1.0)
			var line := minf(minf(gu, 1.0 - gu), minf(gv, 1.0 - gv))
			return 1.0 - smoothstep(0.012, 0.04, line)
		"cracks":
			var a := sin(TAU * (u * 3.0 + 0.22 * sin(TAU * v * 2.0)))
			var b := sin(TAU * (v * 3.0 + 0.22 * sin(TAU * u * 2.0)))
			var c := sin(TAU * (u * 2.0 + v * 3.0 + 0.3 * sin(TAU * u)))
			var d := minf(minf(absf(a), absf(b)), absf(c) * 1.4)
			return 1.0 - smoothstep(0.03, 0.12, d)
		"hearts":
			# Little hearts on a diagonal lattice, a shade darker than the tile.
			var cell := Vector2(fposmod(u * 4.0 + (0.5 if fposmod(floor(v * 4.0), 2.0) > 0.5 else 0.0), 1.0), fposmod(v * 4.0, 1.0))
			var q := (cell - Vector2(0.5, 0.45)) * Vector2(2.6, -2.6)
			var f := pow(q.x * q.x + q.y * q.y - 1.0, 3.0) - q.x * q.x * q.y * q.y * q.y
			return 0.8 if f < 0.0 else 1.0
		"candy":
			# Candy-cane diagonal stripes.
			return 0.68 if fposmod((u + v) * 4.0, 1.0) < 0.5 else 1.0
		"scales":
			# Overlapping scales (dragon / koi): arcs on offset rows.
			var row := floori(v * 6.0)
			var su := fposmod(u * 6.0 + (0.5 if row % 2 == 1 else 0.0), 1.0)
			var sv := fposmod(v * 6.0, 1.0)
			var d := Vector2(su - 0.5, sv).length()
			return 0.74 if absf(d - 0.5) < 0.06 else (0.9 if d < 0.5 else 1.0)
		"seigaiha":
			# Woodblock waves: rows of fan-shaped shells, each row tucked in front of the one above.
			var su := u * 4.0
			var sv := v * 4.0
			var top := floori(sv * 2.0) + 1
			for j in range(top, top - 3, -1):  # Front rows first: the first shell that holds the point shows.
				var dx := fposmod(su - (0.5 if posmod(j, 2) == 1 else 0.0), 1.0) - 0.5
				var dy := sv - j * 0.5
				var d := Vector2(dx, dy).length()
				if dy <= 0.0 and d < 0.5:
					return 0.72 if fposmod(d * 6.0, 1.0) < 0.4 else 1.0
			return 1.0
		"planks":
			# Floor planks: rows with dark seams, staggered butt joints and a little grain.
			var row := floori(v * 5.0)
			var pv := fposmod(v * 5.0, 1.0)
			var pu := fposmod(u * 2.0 + _hash(row, 3) * 0.7, 1.0)
			if pv < 0.06 or pu < 0.015:
				return 0.62
			return 0.9 + 0.1 * sin(TAU * (u * 9.0 + pv * 0.6 + _hash(row, 9) * 3.0))
		"map":
			# Parchment with a faint grid and a dashed route curving across.
			var grid := minf(fposmod(u * 4.0, 1.0), fposmod(v * 4.0, 1.0))
			var route := absf(v - 0.5 - 0.22 * sin(TAU * u))
			var dash := fposmod(u * 16.0, 1.0) < 0.55
			if route < 0.018 and dash:
				return 0.55
			return 0.86 if grid < 0.012 else 0.95 + 0.05 * sin(TAU * (u * 3.0 + v * 5.0))
		"circuit":
			# Glow mask: traces along hashed cell edges, with pads at the joints.
			var cx := floori(u * 4.0)
			var cy := floori(v * 4.0)
			var fu := fposmod(u * 4.0, 1.0)
			var fv := fposmod(v * 4.0, 1.0)
			var lit := 0.0
			if _hash(cx, cy) > 0.45 and absf(fv - 0.5) < 0.04:
				lit = 1.0
			if _hash(cy + 31, cx + 7) > 0.5 and absf(fu - 0.5) < 0.04:
				lit = 1.0
			if Vector2(fu - 0.5, fv - 0.5).length() < 0.1 and _hash(cx + 13, cy + 5) > 0.3:
				lit = 1.0
			return lit
		"circuit_board":
			return 1.0 - 0.08 * float((floori(u * 8.0) + floori(v * 8.0)) % 2)
		"pixel":
			# Chunky pixels: an 8×8 grid of slightly different shades.
			var px := floori(u * 8.0)
			var py := floori(v * 8.0)
			var h := _hash(px + 101, py + 57)
			return 0.8 if h < 0.15 else (0.9 if h < 0.5 else 1.0)
		"bricks":
			var row := floori(v * 6.0)
			var bu := fposmod(u * 3.0 + (0.5 if row % 2 == 1 else 0.0), 1.0)
			var bv := fposmod(v * 6.0, 1.0)
			if bv < 0.1 or bu < 0.035:
				return 0.62
			return 0.88 + 0.12 * _hash(floori(u * 3.0 + (0.5 if row % 2 == 1 else 0.0)), row)
		"halftone":
			# Comic-print dots that grow toward one corner of each tile.
			var cell := Vector2(fposmod(u * 10.0, 1.0), fposmod(v * 10.0, 1.0)) - Vector2(0.5, 0.5)
			var radius := 0.12 + 0.26 * (0.5 + 0.5 * sin(TAU * (u + v)))
			return 0.72 if cell.length() < radius else 1.0
		"glyphs":
			# Carved marks: one short stroke, ring or bar per cell (hashed, so it tiles).
			var cx := floori(u * 6.0)
			var cy := floori(v * 6.0)
			var q := Vector2(fposmod(u * 6.0, 1.0), fposmod(v * 6.0, 1.0)) - Vector2(0.5, 0.5)
			var kind := int(_hash(cx + 3, cy + 17) * 4.0)
			var mark := false
			match kind:
				0:
					mark = absf(q.x) < 0.06 and absf(q.y) < 0.3
				1:
					mark = absf(q.length() - 0.2) < 0.05
				2:
					mark = absf(q.y) < 0.06 and absf(q.x) < 0.28
				_:
					mark = absf(q.x - q.y) < 0.07 and absf(q.x) < 0.25
			return 0.68 if mark else 1.0
		"specks":
			# One possible star per 8×8-pixel cell, hashed so it tiles seamlessly.
			var cx := x / 8
			var cy := y / 8
			var h := _hash(cx, cy)
			if h > 0.4:
				return 0.0
			var sx := cx * 8 + 2 + int(_hash(cy + 17, cx + 3) * 4.0)
			var sy := cy * 8 + 2 + int(_hash(cx + 29, cy + 11) * 4.0)
			var dist := Vector2(x - sx, y - sy).length()
			var radius := 0.8 + _hash(cx + 5, cy + 7) * 1.6
			return clampf(1.0 - dist / radius, 0.0, 1.0)
	return 1.0


static func _hash(a: int, b: int) -> float:
	var n := (a * 374761393 + b * 668265263) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n % 10000) / 10000.0


static func _dots_texture() -> Texture2D:
	if _materials.has("dots_texture"):
		return _materials["dots_texture"]
	const SIZE := 64
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			# Two dots per tile on a diagonal lattice.
			var d1 := Vector2(x + 0.5 - 16.0, y + 0.5 - 16.0).length()
			var d2 := Vector2(x + 0.5 - 48.0, y + 0.5 - 48.0).length()
			var dot := 1.0 - smoothstep(6.0, 7.5, minf(d1, d2))
			var v := lerpf(0.94, 1.0, dot)
			image.set_pixel(x, y, Color(v, v, v))
	image.generate_mipmaps()
	var tex := ImageTexture.create_from_image(image)
	_materials["dots_texture"] = tex
	return tex


static func _radial(gradient: Gradient) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	return tex
