class_name ChipShapes
extends RefCounted
## Chip shapes: the geometry of a player's pieces (the chip skin still decides their colours and
## materials). Every shape keeps the same contract as the classic plaque:
## - the rank face (badge + label) sits on `face`, pointing at the owner or straight up;
## - the opponent only ever sees an identical neutral side (`back`, or the blank top of face-up
##   tokens with the same emblem), and enemy pieces are built without a rank anyway, so no shape
##   can leak a rank;
## - roles map surfaces to materials: "body"/"base" from the chip skin, "accent" in the skin's ink,
##   and a few shape-owned materials (the Wish Orb's crystal and stars, drum heads, lantern paper,
##   screens, gold trim, jewels, magma...).
## Geometry is baked once per shape (ShapeKit) and shared by every piece.

const DEFAULT := "shape_classic"
## Simple view's flat card (Game3D.simple_view). Not a shop item, so it isn't in STYLES.
const SIMPLE_CARD := "shape_simple_card"

const STYLES := {
	"shape_classic": {"name": "Classic Plaque", "rarity": "common", "collection": "classics", "desc": "The original toy plaque on a stand.",
		"swatch": [Color("fff0cf"), Color("3fa9ff"), Color("3d3760")]},
	"shape_wish_orb": {"name": "Wish Orbs", "rarity": "legendary", "collection": "magical_sparkle", "desc": "Glowing amber crystal orbs with red stars floating inside. Gather your army and make a wish.",
		"swatch": [Color("ffd27a"), Color("ff9a1f"), Color("e8341c"), Color("fff3c4")]},
	"shape_coin": {"name": "Commander's Coin", "rarity": "rare", "collection": "military_classic", "desc": "Chunky challenge coins with a raised rim, rank stamped on top.",
		"swatch": [Color("ffd54a"), Color("e0a520"), Color("8a5a12")]},
	"shape_hex": {"name": "Hex Tokens", "rarity": "common", "collection": "toys_fun", "desc": "Two-tone hexagon tokens, board-game style.",
		"swatch": [Color("7fd6ff"), Color("3d8bff"), Color("1d1736")]},
	"shape_shield": {"name": "Shield Crest", "rarity": "rare", "collection": "fantasy_kingdom", "desc": "Heater shields standing proud on a plinth.",
		"swatch": [Color("e8344e"), Color("ffd23f"), Color("2a2350")]},
	"shape_gem": {"name": "Cut Gems", "rarity": "epic", "collection": "royal_gold", "desc": "Faceted gems set in a crown mount. Shine on.",
		"swatch": [Color("b8f3ff"), Color("ff8ae0"), Color("8b5cf6"), Color("ffffff")]},
	"shape_dice": {"name": "Lucky Dice", "rarity": "common", "collection": "toys_fun", "desc": "Rounded dice with the rank on top. Roll with it.",
		"swatch": [Color("ffffff"), Color("1d1736"), Color("ff5a5f")]},
	"shape_poker_chip": {"name": "High Roller Chips", "rarity": "rare", "collection": "toys_fun", "desc": "A little stack of two casino-style chips with striped edges.",
		"swatch": [Color("e8344e"), Color("ffffff"), Color("1f7a55"), Color("1d1736")]},
	"shape_mahjong": {"name": "Tile Rack", "rarity": "rare", "collection": "toys_fun", "desc": "Chunky two-tone tiles leaning on a rack, parlour style.",
		"swatch": [Color("fff4dc"), Color("27c98f"), Color("6b3e22")]},
	"shape_dog_tag": {"name": "Dog Tags", "rarity": "rare", "collection": "military_classic", "desc": "Stamped metal tags hanging from a bead chain.",
		"swatch": [Color("dde1e8"), Color("9aa3b5"), Color("4f5a74")]},
	"shape_tent_card": {"name": "Field Cards", "rarity": "common", "collection": "military_classic", "desc": "Folded A-frame cards, like a briefing on the map table.",
		"swatch": [Color("fff8ec"), Color("ffcf3f"), Color("6e678c")]},
	"shape_bottle_cap": {"name": "Bottle Caps", "rarity": "common", "collection": "toys_fun", "desc": "Crimped caps you'd flick across a table.",
		"swatch": [Color("ff5a5f"), Color("ffffff"), Color("b9c2d6")]},
	"shape_drum": {"name": "War Drums", "rarity": "epic", "collection": "military_classic", "desc": "Little marching drums with laced cords. Boom.",
		"swatch": [Color("c8342d"), Color("fff6e0"), Color("ffd23f"), Color("6b3e22")]},
	"shape_lantern": {"name": "Paper Lanterns", "rarity": "epic", "collection": "sakura_blossom", "desc": "Festival lanterns that glow softly and sway in the breeze.",
		"swatch": [Color("ff7a3d"), Color("ffd27a"), Color("c8342d"), Color("1d1736")]},
	"shape_mochi": {"name": "Jelly Mochi", "rarity": "epic", "collection": "cute_candy", "desc": "Squishy, wobbly mochi blobs that never stop jiggling.",
		"swatch": [Color("ffd1ea"), Color("c9f5e8"), Color("fff4fa"), Color("78c46b")]},
	"shape_pumpkin": {"name": "Pumpkins", "rarity": "epic", "season": "halloween", "desc": "Plump, ribbed pumpkins with a curly stem. The skin picks the colour.",
		"swatch": [Color("ff8a1f"), Color("e0701a"), Color("4a6b2a")], "pair": {"chip": "pieces_jack_o_lantern"}},
	"shape_ornament": {"name": "Ornament Baubles", "rarity": "epic", "season": "christmas", "desc": "Shiny Christmas baubles with a little cap and hook.",
		"swatch": [Color("d62f3a"), Color("ffcf3f"), Color("2f8f4e")], "pair": {"chip": "pieces_brass_gold"}},
	"shape_gingerbread": {"name": "Gingerbread Folks", "rarity": "rare", "season": "christmas", "desc": "Little cookie people with iced cuffs, standing to attention.",
		"swatch": [Color("c8803f"), Color("ffffff"), Color("e63946")], "pair": {"chip": "pieces_gingerbread"}},
	"shape_heart": {"name": "Hearts", "rarity": "epic", "season": "valentines", "desc": "Chunky candy hearts on a little stand.",
		"swatch": [Color("ff4f7b"), Color("ffc9da"), Color("a8244f")], "pair": {"chip": "pieces_sweetheart"}},
	"shape_lucky_coin": {"name": "Lucky Coins", "rarity": "epic", "season": "lunar_new_year", "desc": "Fortune coins with a square frame around the rank.",
		"swatch": [Color("ffcf3f"), Color("d4a017"), Color("d62828")], "pair": {"chip": "pieces_brass_gold"}},
	"shape_easter_egg": {"name": "Painted Eggs", "rarity": "rare", "season": "summer", "desc": "Striped spring eggs in little cups.",
		"swatch": [Color("8fd8ff"), Color("ff8ec0"), Color("ffe38a")], "pair": {"chip": "pieces_pastel_easter"}},	# --- Wave 1 ---
	"shape_banig": {"name": "Banig Tiles", "rarity": "common", "collection": "pinoy_life", "desc": "Square tiles like a woven banig mat, with a two-tone diamond border.",
		"swatch": [Color("f0d48a"), Color("e8344e"), Color("27a06a")], "pair": {"chip": "pieces_fiesta"}},
	"shape_guitar_pick": {"name": "Guitar Picks", "rarity": "common", "collection": "concert_stage", "desc": "Chunky guitar picks with a two-tone edge, ready to rock.",
		"swatch": [Color("9a3ad6"), Color("ff6ac1"), Color("1d1736")]},
	"shape_macaron": {"name": "Macarons", "rarity": "common", "collection": "cute_candy", "desc": "Two dainty shells with a creamy filling and frilly feet.",
		"swatch": [Color("ffb3d1"), Color("fff4fa"), Color("c9f5e8")], "pair": {"chip": "pieces_candy"}},
	"shape_speech_bubble": {"name": "Speech Bubbles", "rarity": "common", "collection": "comic_hero", "desc": "Comic speech bubbles with a two-tone rim. Your rank says it all.",
		"swatch": [Color("ffffff"), Color("e8b21a"), Color("1d1736")], "pair": {"chip": "pieces_hero_primary"}},
	"shape_salakot": {"name": "Salakot Hats", "rarity": "rare", "collection": "pinoy_life", "desc": "Wide woven salakot hats with a flat crown and a rim cord.",
		"swatch": [Color("e8c98a"), Color("b8863e"), Color("6b3e22")], "pair": {"chip": "pieces_harvest"}},
	"shape_shuriken": {"name": "Shuriken", "rarity": "rare", "collection": "ninja_clan", "desc": "Four-bladed throwing stars around a raised hub.",
		"swatch": [Color("6e678c"), Color("3a3350"), Color("e8344e")], "pair": {"chip": "pieces_shadow_cloth"}},
	"shape_cassette": {"name": "Mixtapes", "rarity": "rare", "collection": "synthwave", "desc": "Little cassette tapes on a stand, rank on the label. Rewind!",
		"swatch": [Color("2a1650"), Color("e83a9a"), Color("3ad6ff")]},
	"shape_sheriff_star": {"name": "Sheriff Stars", "rarity": "rare", "collection": "wild_west", "desc": "Six-point lawman badges with ball tips, pinned up proud.",
		"swatch": [Color("d9dde6"), Color("a8b0c0"), Color("c0641e")], "pair": {"chip": "pieces_sheriff_tin"}},
	"shape_gear": {"name": "Cog Gears", "rarity": "rare", "collection": "steampunk", "desc": "Toothed brass cogs with a riveted hub.",
		"swatch": [Color("e8c06a"), Color("a8742a"), Color("5a3a1a")], "pair": {"chip": "pieces_brass_walnut"}},
	"shape_rune_stone": {"name": "Rune Stones", "rarity": "rare", "collection": "norse_vikings", "desc": "Rough standing stones with a carved band, set among the rocks.",
		"swatch": [Color("8a95a8"), Color("5a6478"), Color("3f6a8a")], "pair": {"chip": "pieces_iron_fur"}},
	"shape_column": {"name": "Marble Columns", "rarity": "rare", "collection": "greek_gods", "desc": "Fluted column stubs with scrolled capitals, rank on top.",
		"swatch": [Color("f4f1ea"), Color("d6d0c4"), Color("4a8ad6")], "pair": {"chip": "pieces_marble_laurel"}},
	"shape_tombstone": {"name": "Tombstones", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Cracked old headstones on a grassy mound. Something stirs...",
		"swatch": [Color("a8b0a0"), Color("6a9a2a"), Color("3a2f4a")], "pair": {"chip": "pieces_undead"}},
	"shape_paint_can": {"name": "Paint Cans", "rarity": "rare", "collection": "street_graffiti", "desc": "Open paint cans dripping down the sides, rank floating on the paint.",
		"swatch": [Color("dde1e8"), Color("ee5a1a"), Color("3ad6ff")], "pair": {"chip": "pieces_street_art"}},
	"shape_microchip": {"name": "Microchips", "rarity": "rare", "collection": "cyber_neon", "desc": "Square chips on rows of little legs, rank etched on the die.",
		"swatch": [Color("1b1440"), Color("3ad6ff"), Color("c0c8d8")], "pair": {"chip": "pieces_neon_wireframe"}},
	"shape_seashell": {"name": "Scallop Shells", "rarity": "rare", "collection": "ocean_water", "desc": "Fan-shaped scallop shells with ribbed, wavy edges.",
		"swatch": [Color("ffe3d6"), Color("ff9e8a"), Color("1fa0c8")], "pair": {"chip": "pieces_pearl"}},
	"shape_snowflake": {"name": "Snowflakes", "rarity": "rare", "collection": "ice_snow", "desc": "Six-armed snowflakes, branched and crisp, rank in the middle.",
		"swatch": [Color("ffffff"), Color("bfeaff"), Color("4f9ae8")], "pair": {"chip": "pieces_ice_crystal"}},
	"shape_cloud": {"name": "Cloud Puffs", "rarity": "rare", "collection": "sky_weather", "desc": "Fluffy little clouds that drift and sway in the breeze.",
		"swatch": [Color("ffffff"), Color("dff3ff"), Color("9ed8ff")]},
	"shape_star_charm": {"name": "Star Charms", "rarity": "rare", "collection": "magical_sparkle", "desc": "Puffy five-point stars with twinkles around them.",
		"swatch": [Color("fff6c8"), Color("ffc2e0"), Color("b84dff")], "pair": {"chip": "pieces_pastel_gem"}},
	"shape_lava_rock": {"name": "Lava Rocks", "rarity": "rare", "collection": "lava_fire", "desc": "Craggy volcanic rocks with molten cracks glowing through.",
		"swatch": [Color("3a2a2a"), Color("ff7a1a"), Color("ffe14d")], "pair": {"chip": "pieces_lava_rock"}},
	"shape_red_envelope": {"name": "Lucky Envelopes", "rarity": "rare", "season": "lunar_new_year", "desc": "Red envelopes with a gold seal on the flap. Lucky you!",
		"swatch": [Color("d62828"), Color("ffcf3f"), Color("8a1c1c")], "pair": {"chip": "pieces_red_gold"}},
	"shape_sun_medallion": {"name": "Sun Medallions", "rarity": "rare", "season": "kalayaan", "desc": "Eight-rayed suns with three little rays each, rank at the heart.",
		"swatch": [Color("ffcf3f"), Color("0038a8"), Color("ce1126")], "pair": {"chip": "pieces_kalayaan"}},
	"shape_acorn": {"name": "Acorns", "rarity": "rare", "season": "thanksgiving", "desc": "Plump acorns in a dotted cap, rank on top, tipped back for a look at the board.",
		"swatch": [Color("c8803f"), Color("8a5a2a"), Color("5a3a1a")], "pair": {"chip": "pieces_harvest"}},
	"shape_bahay_kubo": {"name": "Bahay Kubo", "rarity": "epic", "collection": "pinoy_life", "desc": "Little nipa huts on stilts with a steep thatched roof and a ladder to the door.",
		"swatch": [Color("e8c98a"), Color("b8863e"), Color("5a8a2a")], "pair": {"chip": "pieces_harvest"}},
	"shape_arcade": {"name": "Arcade Cabinets", "rarity": "epic", "collection": "arcade_8bit", "desc": "Tiny upright cabinets with a glowing marquee, a joystick and your rank on the screen.",
		"swatch": [Color("1fae6a"), Color("1d1736"), Color("ffe14d")], "pair": {"chip": "pieces_arcade"}},
	"shape_pocket_watch": {"name": "Pocket Watches", "rarity": "epic", "collection": "steampunk", "desc": "Polished pocket watches standing on their stand, rank on the dial.",
		"swatch": [Color("e8c06a"), Color("fff6e0"), Color("5a3a1a")], "pair": {"chip": "pieces_brass_walnut"}},
	"shape_pyramid": {"name": "Pyramids", "rarity": "epic", "collection": "ancient_egypt", "desc": "Sloping pyramids with a gold capstone, rank carved on the front.",
		"swatch": [Color("f0d48a"), Color("d49a1a"), Color("2a6ab0")], "pair": {"chip": "pieces_pharaoh"}},
	"shape_castle_turret": {"name": "Castle Turrets", "rarity": "epic", "collection": "fantasy_kingdom", "desc": "Round turrets with battlements, a door and a pennant flying at the back.",
		"swatch": [Color("c0c8d8"), Color("6a4ad6"), Color("ffd23f")], "pair": {"chip": "pieces_knights_steel"}},
	"shape_planet": {"name": "Ringed Planets", "rarity": "epic", "collection": "space_opera", "desc": "Little ringed planets with a moon in tow, on a launch stand.",
		"swatch": [Color("a58bff"), Color("ffd24a"), Color("1b1440")], "pair": {"chip": "pieces_galaxy"}},
	"shape_robot_head": {"name": "Robot Heads", "rarity": "epic", "collection": "giant_robots", "desc": "Boxy robot heads with a visor, ear bolts and twin antennae.",
		"swatch": [Color("dde1e8"), Color("2f6bd8"), Color("ff8a1f")], "pair": {"chip": "pieces_chrome"}},
	"shape_mushroom": {"name": "Toadstools", "rarity": "epic", "collection": "nature_garden", "desc": "Bouncy spotted toadstools that wobble when nobody's looking.",
		"swatch": [Color("e8344e"), Color("fff6e0"), Color("c9b38a")]},
	"shape_toy_tank": {"name": "Toy Tanks", "rarity": "epic", "collection": "military_classic", "desc": "Chunky little toy tanks on rubber tracks, rank on the turret.",
		"swatch": [Color("6f8f4e"), Color("3c4a2e"), Color("ffd23f")], "pair": {"chip": "pieces_armor_plate"}},
	"shape_ghost": {"name": "Sheet Ghosts", "rarity": "epic", "collection": "spooky", "desc": "Friendly little sheet ghosts with big eyes, swaying gently. Boo!",
		"swatch": [Color("ffffff"), Color("e3d6ff"), Color("2b1740")]},
	"shape_snowman": {"name": "Snowmen", "rarity": "epic", "season": "christmas", "desc": "Snowmen with a top hat, a scarf and a carrot nose.",
		"swatch": [Color("ffffff"), Color("e63946"), Color("1d1736")], "pair": {"chip": "pieces_pearl"}},
	"shape_parol": {"name": "Parol Stars", "rarity": "legendary", "collection": "pinoy_life", "desc": "Glowing parol star lanterns with a hoop and two swishing tails, lit from inside.",
		"swatch": [Color("fff1b0"), Color("ffcf3f"), Color("e8344e"), Color("2f6bd8")], "pair": {"chip": "pieces_capiz"}},
	"shape_crown": {"name": "Royal Crowns", "rarity": "legendary", "collection": "royal_gold", "desc": "Jewelled crowns with gold-tipped points, rank resting on a velvet cushion inside.",
		"swatch": [Color("ffd54a"), Color("c8941a"), Color("e8344e"), Color("6a1a3a")], "pair": {"chip": "pieces_royal_gold"}},
}

const ORB_AMBER := Color("ff8a1c")
const ORB_CORE := Color("ffd65a")
const ORB_STAR := Color("e8141c")

static var _geometry: Dictionary = {}  # slug -> baked geometry
static var _materials: Dictionary = {}


static func exists(slug: String) -> bool:
	return STYLES.has(slug)


static func slug_or_default(slug: String) -> String:
	return slug if STYLES.has(slug) or slug == SIMPLE_CARD else DEFAULT


## Baked, shared geometry for a shape: {mesh, roles, hull, face: Transform3D, back: Transform3D or
## null (face-up tokens show the neutral emblem on the face while the rank is unknown),
## emblem: bool, pick: [size, centre], idle: "" | "wobble" | "sway"}.
static func geometry(slug: String) -> Dictionary:
	slug = slug_or_default(slug)
	if _geometry.has(slug):
		return _geometry[slug]
	var spec: Dictionary = _spec(slug)
	var baked := ShapeKit.bake(spec["parts"])
	baked["face"] = spec["face"]
	baked["back"] = spec.get("back")
	baked["emblem"] = spec.get("emblem", true)
	baked["pick"] = spec.get("pick", [Vector3(0.84, 0.7, 0.84), Vector3(0, 0.35, 0)])
	baked["idle"] = spec.get("idle", "")
	_geometry[slug] = baked
	return baked


## Material for one surface role of a piece wearing `skin` on `side`.
static func material(role: String, skin: String, side: String) -> Material:
	match role:
		"body", "base":
			return CosmeticLibrary.piece_material(skin, side, role)
		"accent":
			return CosmeticLibrary.piece_material(skin, side, "insignia")
		"paper":
			return _paper_material(skin, side)
		"orb":
			return _orb_material()
		"orb_star":
			return _solid("orb_star", ORB_STAR, 0.6, ORB_STAR, 1.1)
		"head":
			return _solid("head", Color("fff6e0"), 0.2)
		"leaf":
			return _solid("leaf", Color("5fbf5a"), 0.4)
		"gem":
			return _gem_material(skin, side)
		"screen":
			return _solid("screen", Color("1d1736"), 0.6, Color("2a2f8a"), 0.5)
		"marquee":
			return _solid("marquee", Color("ffe14d"), 0.3, Color("ffb02e"), 0.9)
		"gold":
			return _solid("gold", Color("ffcf3f"), 0.9)
		"jewel":
			return _solid("jewel", Color("e8344e"), 1.0, Color("e8344e"), 0.35)
		"magma":
			return _solid("magma", Color("ff7a1a"), 0.3, Color("ff5a1a"), 1.4)
		"carrot":
			return _solid("carrot", Color("ff8a1f"), 0.3)
		"ink":
			return _solid("ink", CosmeticLibrary.INK, 0.4)
	return CosmeticLibrary.piece_material(skin, side, "body")


# --- Shapes ------------------------------------------------------------------------------------

static func _spec(slug: String) -> Dictionary:
	match slug:
		"shape_wish_orb":
			return _wish_orb()
		"shape_coin":
			return _coin()
		"shape_hex":
			return _hex()
		"shape_shield":
			return _shield()
		"shape_gem":
			return _gem()
		"shape_dice":
			return _dice()
		"shape_poker_chip":
			return _poker_chip()
		"shape_mahjong":
			return _mahjong()
		"shape_dog_tag":
			return _dog_tag()
		"shape_tent_card":
			return _tent_card()
		"shape_bottle_cap":
			return _bottle_cap()
		"shape_drum":
			return _drum()
		"shape_lantern":
			return _lantern()
		"shape_mochi":
			return _mochi()
		"shape_pumpkin":
			return _pumpkin()
		"shape_ornament":
			return _ornament()
		"shape_gingerbread":
			return _gingerbread()
		"shape_heart":
			return _heart()
		"shape_lucky_coin":
			return _lucky_coin()
		"shape_easter_egg":
			return _easter_egg()
		"shape_banig":
			return _banig()
		"shape_guitar_pick":
			return _guitar_pick()
		"shape_macaron":
			return _macaron()
		"shape_speech_bubble":
			return _speech_bubble()
		"shape_salakot":
			return _salakot()
		"shape_shuriken":
			return _shuriken()
		"shape_cassette":
			return _cassette()
		"shape_sheriff_star":
			return _sheriff_star()
		"shape_gear":
			return _gear()
		"shape_rune_stone":
			return _rune_stone()
		"shape_column":
			return _column()
		"shape_tombstone":
			return _tombstone()
		"shape_paint_can":
			return _paint_can()
		"shape_microchip":
			return _microchip()
		"shape_seashell":
			return _seashell()
		"shape_snowflake":
			return _snowflake()
		"shape_cloud":
			return _cloud()
		"shape_star_charm":
			return _star_charm()
		"shape_lava_rock":
			return _lava_rock()
		"shape_red_envelope":
			return _red_envelope()
		"shape_sun_medallion":
			return _sun_medallion()
		"shape_acorn":
			return _acorn()
		"shape_bahay_kubo":
			return _bahay_kubo()
		"shape_arcade":
			return _arcade()
		"shape_pocket_watch":
			return _pocket_watch()
		"shape_pyramid":
			return _pyramid()
		"shape_castle_turret":
			return _castle_turret()
		"shape_planet":
			return _planet()
		"shape_robot_head":
			return _robot_head()
		"shape_mushroom":
			return _mushroom()
		"shape_toy_tank":
			return _toy_tank()
		"shape_ghost":
			return _ghost()
		"shape_snowman":
			return _snowman()
		"shape_parol":
			return _parol()
		"shape_crown":
			return _crown()
		SIMPLE_CARD:
			return _simple_card()
	return _classic()


## A face lying flat on top at `height`, its "up" pointing away from the owner.
static func _face_up(height: float, scale: float) -> Transform3D:
	return Transform3D(ShapeKit.FLAT.scaled(Vector3.ONE * scale), Vector3(0, height, 0))


## A face leaning back by `tilt` radians at `pos`.
static func _face_tilted(pos: Vector3, tilt: float, scale: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, tilt).scaled(Vector3.ONE * scale), pos)


## The neutral back emblem: same placement rules as the classic plaque.
static func _back(xf: Transform3D, scale := 0.34) -> Transform3D:
	return xf * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * scale), Vector3.ZERO)


static func _classic() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.52), Vector3(0, 0.06, 0))
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.box(Vector3(0.74, 0.62, 0.16), 0.14, 0.05), pivot * ShapeKit.at(Vector3(0, 0.31, 0))),
			ShapeKit.part("base", ShapeKit.box(Vector3(0.86, 0.48, 0.1), 0.13, 0.035), ShapeKit.at(Vector3(0, 0.05, 0), ShapeKit.FLAT)),
		],
		"face": pivot * ShapeKit.at(Vector3(0, 0.31, 0.08)),
		"back": _back(pivot * ShapeKit.at(Vector3(0, 0.3224, -0.08))),
		"pick": [Vector3(0.88, 0.82, 0.54), Vector3(0, 0.41, 0)],
	}


## Simple view: a flat card lying on its square, rank face up, over a slightly larger plate in the
## skin's base colour that reads as the team border from above.
static func _simple_card() -> Dictionary:
	return {
		"parts": [
			ShapeKit.part("base", ShapeKit.box(Vector3(0.84, 0.86, 0.05), 0.12, 0.015), ShapeKit.at(Vector3(0, 0.025, 0), ShapeKit.FLAT)),
			ShapeKit.part("body", ShapeKit.box(Vector3(0.75, 0.77, 0.04), 0.09, 0.012), ShapeKit.at(Vector3(0, 0.07, 0), ShapeKit.FLAT)),
		],
		"face": _face_up(0.092, 1.0),
		"back": null,
		"pick": [Vector3(0.84, 0.3, 0.84), Vector3(0, 0.15, 0)],
	}


static func _wish_orb() -> Dictionary:
	var center := Vector3(0, 0.4, 0)
	# The player's camera looks down at ~58°: the badge sits where the orb faces it, and five stars
	# float in a ring around it, so they show on every orb (the enemy sees the same ring).
	var toward_camera := Basis(Vector3.RIGHT, -1.0)
	var screen_up := toward_camera * Vector3.UP
	var parts := [
		ShapeKit.part("base", ShapeKit.cylinder(0.24, 0.29, 0.07, 32), ShapeKit.at(Vector3(0, 0.035, 0))),
		ShapeKit.part("base", ShapeKit.torus(0.15, 0.25, 32, 10), ShapeKit.at(Vector3(0, 0.085, 0)), 0.02),
		ShapeKit.part("orb", ShapeKit.sphere(0.33, -1.0, 40), ShapeKit.at(center), 0.0),
	]
	var star := ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.5, 0.22), 0.3, 0.06)
	for i in 5:
		var a := PI / 2.0 + TAU * i / 5.0
		var offset := Vector3.RIGHT * cos(a) * 0.2 + screen_up * sin(a) * 0.2
		var xf := Transform3D((toward_camera * Basis(Vector3.BACK, a)).scaled(Vector3.ONE * 0.12), center + offset)
		parts.append(ShapeKit.part("orb_star", star, xf, 0.0))
	return {
		"parts": parts,
		"face": Transform3D(toward_camera.scaled(Vector3.ONE * 0.46), center + toward_camera * Vector3.BACK * 0.335),
		"back": null,
		"emblem": false,  # The star ring is the orb's neutral side.
		"pick": [Vector3(0.74, 0.8, 0.74), Vector3(0, 0.4, 0)],
	}


static func _coin() -> Dictionary:
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.cylinder(0.385, 0.385, 0.11, 40), ShapeKit.at(Vector3(0, 0.055, 0))),
			ShapeKit.part("base", ShapeKit.torus(0.335, 0.405, 40, 10), ShapeKit.at(Vector3(0, 0.112, 0)), 0.02),
		],
		"face": _face_up(0.114, 0.9),
		"back": null,
		"pick": [Vector3(0.84, 0.36, 0.84), Vector3(0, 0.18, 0)],
	}


static func _hex() -> Dictionary:
	var lower := InsigniaFactory.regular_polygon(6, 0.43, PI / 6.0)
	var upper := InsigniaFactory.regular_polygon(6, 0.37, PI / 6.0)
	return {
		"parts": [
			ShapeKit.part("base", ShapeKit.prism(lower, 0.08, 0.02), ShapeKit.at(Vector3(0, 0.04, 0), ShapeKit.FLAT)),
			ShapeKit.part("body", ShapeKit.prism(upper, 0.08, 0.025), ShapeKit.at(Vector3(0, 0.115, 0), ShapeKit.FLAT)),
		],
		"face": _face_up(0.156, 0.84),
		"back": null,
		"pick": [Vector3(0.84, 0.4, 0.84), Vector3(0, 0.2, 0)],
	}


static func _shield() -> Dictionary:
	var raw := PackedVector2Array([Vector2(-0.31, 0.36), Vector2(0.31, 0.36), Vector2(0.31, 0.04)])
	for i in range(1, 13):
		var t := i / 12.0
		raw.append(_bezier(Vector2(0.31, 0.04), Vector2(0.3, -0.24), Vector2(0.0, -0.38), t))
	for i in range(1, 13):
		var t := i / 12.0
		raw.append(_bezier(Vector2(0.0, -0.38), Vector2(-0.3, -0.24), Vector2(-0.31, 0.04), t))
	var outline := InsigniaFactory.offset(InsigniaFactory.offset(raw, -0.05), 0.05)
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.07, 0.02))
	var center := pivot * ShapeKit.at(Vector3(0, 0.39, 0))
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.prism(outline, 0.13, 0.035, true), center),
			ShapeKit.part("base", ShapeKit.box(Vector3(0.66, 0.42, 0.1), 0.12, 0.035), ShapeKit.at(Vector3(0, 0.05, 0), ShapeKit.FLAT)),
		],
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.86), Vector3(0, 0.04, 0.065)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0.05, -0.065))),
		"pick": [Vector3(0.8, 0.86, 0.56), Vector3(0, 0.43, 0)],
	}


static func _gem() -> Dictionary:
	return {
		"parts": [
			ShapeKit.part("base", ShapeKit.frustum(8, 0.2, 0.34, 0.1, PI / 8.0), ShapeKit.at(Vector3(0, 0.05, 0))),
			ShapeKit.part("gem", ShapeKit.frustum(8, 0.38, 0.38, 0.035, 0.0), ShapeKit.at(Vector3(0, 0.1175, 0))),
			ShapeKit.part("gem", ShapeKit.frustum(8, 0.38, 0.29, 0.1, 0.0), ShapeKit.at(Vector3(0, 0.185, 0))),
			ShapeKit.part("gem", ShapeKit.frustum(8, 0.3, 0.2, 0.09, PI / 8.0), ShapeKit.at(Vector3(0, 0.28, 0))),
		],
		"face": _face_up(0.327, 0.56),
		"back": null,
		"pick": [Vector3(0.84, 0.46, 0.84), Vector3(0, 0.23, 0)],
	}


static func _dice() -> Dictionary:
	const SIZE := 0.58
	var half := SIZE * 0.5
	var parts := [ShapeKit.part("body", ShapeKit.box(Vector3(SIZE, SIZE, SIZE), 0.13, 0.08), ShapeKit.at(Vector3(0, half, 0)))]
	# Pips on the four sides (the top carries the rank), the same on every die.
	var pip := ShapeKit.cylinder(0.05, 0.05, 0.02, 14)
	var sides := [
		[Vector3.BACK, [Vector2(-0.13, 0.13), Vector2(0, 0), Vector2(0.13, -0.13)]],
		[Vector3.FORWARD, [Vector2(-0.13, 0.13), Vector2(0.13, 0.13), Vector2(-0.13, -0.13), Vector2(0.13, -0.13)]],
		[Vector3.RIGHT, [Vector2(-0.12, 0.12), Vector2(0.12, -0.12)]],
		[Vector3.LEFT, [Vector2(-0.13, 0.13), Vector2(0.13, 0.13), Vector2(0, 0), Vector2(-0.13, -0.13), Vector2(0.13, -0.13)]],
	]
	for side: Array in sides:
		var normal: Vector3 = side[0]
		var right := Vector3.UP.cross(normal).normalized()
		var basis := Basis(right, normal, right.cross(normal))  # Cylinder axis (Y) along the normal.
		for spot: Vector2 in side[1]:
			var pos := Vector3(0, half, 0) + normal * (half - 0.004) + right * spot.x + Vector3.UP * spot.y
			parts.append(ShapeKit.part("accent", pip, Transform3D(basis, pos), 0.0))
	return {
		"parts": parts,
		"face": _face_up(SIZE + 0.002, 0.74),
		"back": null,
		"pick": [Vector3(0.7, 0.66, 0.7), Vector3(0, 0.33, 0)],
	}


static func _poker_chip() -> Dictionary:
	var parts := [
		ShapeKit.part("base", ShapeKit.cylinder(0.375, 0.375, 0.075, 40), ShapeKit.at(Vector3(0, 0.0375, 0))),
		ShapeKit.part("body", ShapeKit.cylinder(0.375, 0.375, 0.075, 40), ShapeKit.at(Vector3(0.025, 0.115, -0.02))),
		ShapeKit.part("base", ShapeKit.torus(0.262, 0.292, 40, 6), ShapeKit.at(Vector3(0.025, 0.153, -0.02)), 0.0),
	]
	# Edge spots: base colour on the top chip, body colour on the bottom one.
	var spot := ShapeKit.box(Vector3(0.1, 0.066, 0.03), 0.015, 0.008)
	for i in 8:
		var a := TAU * i / 8.0
		var dir := Vector3(cos(a), 0, sin(a))
		var basis := Basis(dir.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, dir)
		parts.append(ShapeKit.part("base", spot, Transform3D(basis, Vector3(0.025, 0.115, -0.02) + dir * 0.37), 0.0))
		var b := Basis(Vector3.UP, TAU / 16.0) * basis
		parts.append(ShapeKit.part("body", spot, Transform3D(b, Vector3(0, 0.0375, 0) + Basis(Vector3.UP, TAU / 16.0) * dir * 0.37), 0.0))
	return {
		"parts": parts,
		"face": Transform3D(ShapeKit.FLAT.scaled(Vector3.ONE * 0.8), Vector3(0.025, 0.155, -0.02)),
		"back": null,
		"pick": [Vector3(0.84, 0.4, 0.84), Vector3(0, 0.2, 0)],
	}


static func _mahjong() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(0, 0.11, 0.0))
	var tile := pivot * ShapeKit.at(Vector3(0, 0.31, 0))
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.box(Vector3(0.58, 0.62, 0.18), 0.09, 0.045), tile),
			ShapeKit.part("base", ShapeKit.box(Vector3(0.58, 0.62, 0.1), 0.09, 0.03), tile * ShapeKit.at(Vector3(0, 0, -0.14))),
			ShapeKit.part("accent", ShapeKit.box(Vector3(0.8, 0.13, 0.12), 0.05, 0.03), ShapeKit.at(Vector3(0, 0.065, 0.2))),
		],
		"face": tile * Transform3D(Basis().scaled(Vector3.ONE * 0.84), Vector3(0, 0.01, 0.09)),
		"back": _back(tile * ShapeKit.at(Vector3(0, 0.02, -0.19))),
		"pick": [Vector3(0.84, 0.8, 0.6), Vector3(0, 0.4, 0)],
	}


static func _dog_tag() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.07, 0.02))
	var tag := pivot * ShapeKit.at(Vector3(0, 0.37, 0))
	var outline := InsigniaFactory.rounded_rect(Vector2(0.54, 0.68), 0.16, 6)
	var parts := [
		ShapeKit.part("body", ShapeKit.prism(outline, 0.06, 0.02, true), tag),
		ShapeKit.part("base", ShapeKit.torus(0.035, 0.065, 20, 8), tag * ShapeKit.at(Vector3(0, 0.25, 0), Basis(Vector3.RIGHT, PI / 2.0)), 0.015),
		ShapeKit.part("base", ShapeKit.box(Vector3(0.7, 0.4, 0.09), 0.12, 0.03), ShapeKit.at(Vector3(0, 0.045, 0), ShapeKit.FLAT)),
	]
	# A bead chain loops from the hole down behind the tag into the stand.
	var bead := ShapeKit.sphere(0.024, -1.0, 10)
	for i in 15:
		var t := i / 14.0
		var p := Vector3(lerpf(-0.04, -0.3, t) + 0.05 * sin(t * PI), 0.25 - t * 0.5, -0.06 - 0.06 * sin(t * PI))
		parts.append(ShapeKit.part("accent", bead, tag * ShapeKit.at(p), 0.0))
	return {
		"parts": parts,
		"face": tag * Transform3D(Basis().scaled(Vector3.ONE * 0.8), Vector3(0, -0.03, 0.032)),
		"back": _back(tag * ShapeKit.at(Vector3(0, -0.01, -0.032)), 0.3),
		"pick": [Vector3(0.84, 0.82, 0.56), Vector3(0, 0.41, 0)],
	}


static func _tent_card() -> Dictionary:
	const HEIGHT := 0.66
	const LEAN := 0.42
	var foot := sin(LEAN) * HEIGHT
	var front := Transform3D(Basis(Vector3.RIGHT, -LEAN), Vector3(0, 0, foot)) * ShapeKit.at(Vector3(0, HEIGHT * 0.5, 0))
	var back := Transform3D(Basis(Vector3.RIGHT, LEAN), Vector3(0, 0, -foot)) * ShapeKit.at(Vector3(0, HEIGHT * 0.5, 0))
	var ridge := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, cos(LEAN) * HEIGHT, 0))
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.box(Vector3(0.76, HEIGHT, 0.035), 0.06, 0.012), front),
			ShapeKit.part("body", ShapeKit.box(Vector3(0.76, HEIGHT, 0.035), 0.06, 0.012), back),
			ShapeKit.part("base", ShapeKit.cylinder(0.035, 0.035, 0.8, 16), ridge, 0.02),
		],
		"face": front * Transform3D(Basis().scaled(Vector3.ONE * 0.9), Vector3(0, -0.02, 0.019)),
		"back": _back(back * ShapeKit.at(Vector3(0, 0.0, -0.019))),
		"pick": [Vector3(0.84, 0.66, 0.66), Vector3(0, 0.33, 0)],
	}


static func _bottle_cap() -> Dictionary:
	var crimp := InsigniaFactory.star_polygon(21, 0.39, 0.355)
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.prism(crimp, 0.13, 0.025), ShapeKit.at(Vector3(0, 0.065, 0), ShapeKit.FLAT)),
			ShapeKit.part("base", ShapeKit.cylinder(0.3, 0.3, 0.012, 36), ShapeKit.at(Vector3(0, 0.133, 0)), 0.0),
		],
		"face": _face_up(0.141, 0.8),
		"back": null,
		"pick": [Vector3(0.84, 0.4, 0.84), Vector3(0, 0.2, 0)],
	}


static func _drum() -> Dictionary:
	var shell := PackedVector2Array([Vector2(0.31, 0.03), Vector2(0.34, 0.2), Vector2(0.31, 0.37)])
	var parts := [
		ShapeKit.part("body", ShapeKit.lathe(shell, 28), Transform3D.IDENTITY),
		ShapeKit.part("base", ShapeKit.torus(0.29, 0.355, 32, 8), ShapeKit.at(Vector3(0, 0.035, 0)), 0.02),
		ShapeKit.part("base", ShapeKit.torus(0.29, 0.355, 32, 8), ShapeKit.at(Vector3(0, 0.37, 0)), 0.02),
		ShapeKit.part("head", ShapeKit.cylinder(0.3, 0.3, 0.012, 32), ShapeKit.at(Vector3(0, 0.375, 0)), 0.0),
	]
	# Laced cords zig-zag between the hoops.
	var cord := ShapeKit.cylinder(0.012, 0.012, 1.0, 6)
	for i in 10:
		var a0 := TAU * i / 10.0
		var a1 := TAU * (i + 0.5) / 10.0
		var p0 := Vector3(cos(a0) * 0.335, 0.06, sin(a0) * 0.335)
		var p1 := Vector3(cos(a1) * 0.345, 0.345, sin(a1) * 0.345)
		for pair: Array in [[p0, p1], [p1, Vector3(cos(a0 + TAU / 10.0) * 0.335, 0.06, sin(a0 + TAU / 10.0) * 0.335)]]:
			var a: Vector3 = pair[0]
			var b: Vector3 = pair[1]
			var up := (b - a).normalized()
			var side := up.cross(Vector3((a + b).x, 0, (a + b).z).normalized()).normalized()
			var basis := Basis(side, up * (b - a).length(), side.cross(up))
			parts.append(ShapeKit.part("accent", cord, Transform3D(basis, (a + b) * 0.5 + Vector3((a + b).x, 0, (a + b).z).normalized() * 0.012), 0.0))
	return {
		"parts": parts,
		"face": _face_up(0.383, 0.76),
		"back": null,
		"pick": [Vector3(0.78, 0.44, 0.78), Vector3(0, 0.22, 0)],
	}


static func _lantern() -> Dictionary:
	var center := Vector3(0, 0.36, 0)
	var parts := [
		ShapeKit.part("paper", ShapeKit.sphere(0.32, 0.54, 28), ShapeKit.at(center)),
		ShapeKit.part("base", ShapeKit.cylinder(0.15, 0.17, 0.07, 20), ShapeKit.at(Vector3(0, 0.07, 0))),
		ShapeKit.part("base", ShapeKit.cylinder(0.12, 0.15, 0.06, 20), ShapeKit.at(Vector3(0, 0.64, 0))),
		ShapeKit.part("base", ShapeKit.torus(0.04, 0.07, 16, 6), ShapeKit.at(Vector3(0, 0.7, 0), Basis(Vector3.RIGHT, PI / 2.0)), 0.015),
	]
	for y: float in [-0.14, 0.0, 0.14]:
		var r := 0.32 * sqrt(1.0 - pow(y / 0.27, 2.0)) + 0.004
		parts.append(ShapeKit.part("accent", ShapeKit.torus(r - 0.012, r + 0.008, 32, 6), ShapeKit.at(center + Vector3(0, y, 0)), 0.0))
	return {
		"parts": parts,
		"face": _face_tilted(Vector3(0, 0.44, 0.318), -0.5, 0.62),
		"back": _back(ShapeKit.at(Vector3(0, 0.38, -0.335)) * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3.ZERO), 0.28),
		"pick": [Vector3(0.7, 0.76, 0.7), Vector3(0, 0.38, 0)],
		"idle": "sway",
	}


static func _mochi() -> Dictionary:
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.sphere(0.38, 0.46, 32), ShapeKit.at(Vector3(0, 0.23, 0))),
			ShapeKit.part("leaf", ShapeKit.sphere(0.1, 0.035, 12), ShapeKit.at(Vector3(0.21, 0.4, -0.18), Basis(Vector3(1, 0, 1).normalized(), 0.55)), 0.015),
		],
		"face": _face_up(0.47, 0.72),
		"back": null,
		"pick": [Vector3(0.8, 0.5, 0.8), Vector3(0, 0.25, 0)],
		"idle": "wobble",
	}


static func _pumpkin() -> Dictionary:
	var center := Vector3(0, 0.27, 0)
	var parts := [ShapeKit.part("body", ShapeKit.sphere(0.3, 0.46, 24), ShapeKit.at(center), 0.0)]
	for i in 8:
		var a := TAU * i / 8.0
		parts.append(ShapeKit.part("body", ShapeKit.sphere(0.19, 0.48, 16), ShapeKit.at(center + Vector3(cos(a), 0, sin(a)) * 0.17)))
	parts.append(ShapeKit.part("leaf", ShapeKit.cylinder(0.035, 0.05, 0.16, 8), ShapeKit.at(Vector3(0.02, 0.55, 0), Basis(Vector3.BACK, -0.25)), 0.015))
	parts.append(ShapeKit.part("leaf", ShapeKit.torus(0.03, 0.05, 12, 5), ShapeKit.at(Vector3(0.08, 0.6, 0), Basis(Vector3.RIGHT, PI / 2.0)), 0.01))
	return {
		"parts": parts,
		"face": _face_tilted(Vector3(0, 0.33, 0.36), -0.45, 0.5),
		"back": _back(ShapeKit.at(Vector3(0, 0.31, -0.37)) * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3.ZERO), 0.26),
		"pick": [Vector3(0.78, 0.66, 0.78), Vector3(0, 0.3, 0)],
	}


static func _ornament() -> Dictionary:
	var center := Vector3(0, 0.34, 0)
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.sphere(0.31, -1.0, 32), ShapeKit.at(center)),
			ShapeKit.part("base", ShapeKit.torus(0.3, 0.33, 40, 6), ShapeKit.at(center), 0.0),
			ShapeKit.part("accent", ShapeKit.cylinder(0.08, 0.09, 0.08, 16), ShapeKit.at(Vector3(0, 0.67, 0))),
			ShapeKit.part("accent", ShapeKit.torus(0.03, 0.05, 14, 5), ShapeKit.at(Vector3(0, 0.74, 0), Basis(Vector3.RIGHT, PI / 2.0)), 0.012),
			ShapeKit.part("base", ShapeKit.cylinder(0.14, 0.17, 0.05, 20), ShapeKit.at(Vector3(0, 0.025, 0))),
		],
		"face": _face_tilted(Vector3(0, 0.4, 0.29), -0.5, 0.56),
		"back": _back(ShapeKit.at(Vector3(0, 0.36, -0.32)) * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3.ZERO), 0.26),
		"pick": [Vector3(0.7, 0.8, 0.7), Vector3(0, 0.38, 0)],
		"idle": "sway",
	}


static func _gingerbread() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0, 0.08, 0))
	var t := 0.1
	var parts := [
		ShapeKit.part("base", ShapeKit.box(Vector3(0.72, 0.42, 0.08), 0.13, 0.03), ShapeKit.at(Vector3(0, 0.04, 0), ShapeKit.FLAT)),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.34, 0.36, t), 0.12, 0.03), pivot * ShapeKit.at(Vector3(0, 0.3, 0))),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.27, 0.27, t), 0.13, 0.03), pivot * ShapeKit.at(Vector3(0, 0.6, 0))),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.34, 0.12, t), 0.06, 0.02), pivot * ShapeKit.at(Vector3(0.26, 0.4, 0), Basis(Vector3.BACK, 0.35))),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.34, 0.12, t), 0.06, 0.02), pivot * ShapeKit.at(Vector3(-0.26, 0.4, 0), Basis(Vector3.BACK, -0.35))),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.13, 0.3, t), 0.06, 0.02), pivot * ShapeKit.at(Vector3(0.1, 0.1, 0), Basis(Vector3.BACK, 0.15))),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.13, 0.3, t), 0.06, 0.02), pivot * ShapeKit.at(Vector3(-0.1, 0.1, 0), Basis(Vector3.BACK, -0.15))),
	]
	# Iced cuffs on wrists and ankles.
	for spot: Vector3 in [Vector3(0.37, 0.44, 0.0), Vector3(-0.37, 0.44, 0.0), Vector3(0.12, 0.0, 0.0), Vector3(-0.12, 0.0, 0.0)]:
		parts.append(ShapeKit.part("head", ShapeKit.box(Vector3(0.04, 0.13, t + 0.02), 0.015, 0.006), pivot * ShapeKit.at(spot, Basis(Vector3.BACK, 0.35 if spot.x > 0.2 else (-0.35 if spot.x < -0.2 else 0.0))), 0.0))
	return {
		"parts": parts,
		"face": pivot * Transform3D(Basis().scaled(Vector3.ONE * 0.6), Vector3(0, 0.3, t * 0.5 + 0.006)),
		"back": _back(pivot * ShapeKit.at(Vector3(0, 0.32, -t * 0.5 - 0.006)), 0.24),
		"pick": [Vector3(0.84, 0.8, 0.5), Vector3(0, 0.4, 0)],
	}


static func _heart() -> Dictionary:
	# Two round lobes and a point (convex pieces triangulate cleanly), standing tilted toward its
	# owner like the plaque.
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.06, 0))
	var lobe := ShapeKit.prism(InsigniaFactory.regular_polygon(28, 0.2), 0.16, 0.05, true)
	var point := ShapeKit.prism(PackedVector2Array([Vector2(-0.355, 0.1), Vector2(0.0, -0.36), Vector2(0.355, 0.1)]), 0.16, 0.05)
	return {
		"parts": [
			ShapeKit.part("body", lobe, pivot * ShapeKit.at(Vector3(-0.165, 0.46, 0))),
			ShapeKit.part("body", lobe, pivot * ShapeKit.at(Vector3(0.165, 0.46, 0))),
			ShapeKit.part("body", point, pivot * ShapeKit.at(Vector3(0, 0.39, 0))),
			ShapeKit.part("base", ShapeKit.box(Vector3(0.7, 0.44, 0.1), 0.18, 0.035), ShapeKit.at(Vector3(0, 0.05, 0), ShapeKit.FLAT)),
		],
		"face": pivot * Transform3D(Basis().scaled(Vector3.ONE * 0.8), Vector3(0, 0.4, 0.085)),
		"back": _back(pivot * ShapeKit.at(Vector3(0, 0.4, -0.085)), 0.3),
		"pick": [Vector3(0.84, 0.86, 0.54), Vector3(0, 0.42, 0)],
	}


static func _lucky_coin() -> Dictionary:
	# A thick gold coin; a raised square frame (the coin's "hole") holds the rank badge.
	var parts := [
		ShapeKit.part("body", ShapeKit.cylinder(0.39, 0.39, 0.12, 40), ShapeKit.at(Vector3(0, 0.06, 0))),
		ShapeKit.part("base", ShapeKit.torus(0.34, 0.41, 40, 10), ShapeKit.at(Vector3(0, 0.122, 0)), 0.02),
	]
	for i in 4:
		var a := TAU * i / 4.0
		var along := Vector3(cos(a), 0, sin(a))
		parts.append(ShapeKit.part("accent", ShapeKit.box(Vector3(0.36, 0.05, 0.035), 0.012, 0.008),
			Transform3D(Basis(Vector3.UP, -a + PI / 2.0) * ShapeKit.FLAT, along * 0.19 + Vector3(0, 0.135, 0)), 0.0))
		parts.append(ShapeKit.part("accent", ShapeKit.sphere(0.035, 0.03, 10), ShapeKit.at(Vector3(cos(a + PI / 4.0), 0, sin(a + PI / 4.0)) * 0.29 + Vector3(0, 0.125, 0)), 0.0))
	return {
		"parts": parts,
		"face": _face_up(0.124, 0.62),
		"back": null,
		"pick": [Vector3(0.84, 0.36, 0.84), Vector3(0, 0.18, 0)],
	}


static func _easter_egg() -> Dictionary:
	var center := Vector3(0, 0.38, 0)
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.sphere(0.27, 0.66, 32), ShapeKit.at(center)),
			ShapeKit.part("accent", ShapeKit.torus(0.255, 0.285, 36, 5), ShapeKit.at(center + Vector3(0, -0.12, 0)), 0.0),
			ShapeKit.part("accent", ShapeKit.torus(0.235, 0.265, 36, 5), ShapeKit.at(center + Vector3(0, 0.16, 0)), 0.0),
			ShapeKit.part("base", ShapeKit.cylinder(0.2, 0.15, 0.14, 24), ShapeKit.at(Vector3(0, 0.07, 0))),
		],
		"face": _face_tilted(Vector3(0, 0.42, 0.25), -0.5, 0.5),
		"back": _back(ShapeKit.at(Vector3(0, 0.4, -0.27)) * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3.ZERO), 0.24),
		"pick": [Vector3(0.64, 0.8, 0.64), Vector3(0, 0.38, 0)],
		"idle": "sway",
	}


# --- Wave 1 shapes -------------------------------------------------------------------------------

## The low base slab most standing shapes sit on.
static func _stand(width := 0.62, depth := 0.38) -> Dictionary:
	return ShapeKit.part("base", ShapeKit.box(Vector3(width, depth, 0.08), 0.12, 0.03), ShapeKit.at(Vector3(0, 0.04, 0), ShapeKit.FLAT))


## Turns a part made along +Y (cylinders, tori lying flat) to face +Z instead.
const FACING := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))


## Carved dashes along the edges of `poly` inset by `inset`, on the front of a slab (local z).
static func _band(xf: Transform3D, poly: PackedVector2Array, inset: float, z: float, role: String, width := 0.024) -> Array:
	var parts: Array = []
	var ring := InsigniaFactory.offset(poly, -inset)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var length := a.distance_to(b)
		if length < 0.05:
			continue
		var mid := (a + b) * 0.5
		var angle := (b - a).angle()
		parts.append(ShapeKit.part(role, ShapeKit.box(Vector3(length * 0.78, width, 0.014), 0.008, 0.004),
			xf * Transform3D(Basis(Vector3.BACK, angle), Vector3(mid.x, mid.y, z)), 0.0))
	return parts


## A small part lying on a curved surface whose outward normal is `normal`.
static func _on_surface(normal: Vector3) -> Basis:
	var n := normal.normalized()
	var axis := Vector3.UP.cross(n)
	if axis.length() < 0.001:
		return Basis.IDENTITY
	return Basis(axis.normalized(), Vector3.UP.angle_to(n))


static func _parol() -> Dictionary:
	# A Filipino star lantern: a glowing five-point star with a hoop round its middle, standing on
	# its lower points, two tails hanging between them.
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.07, 0.03))
	var center := pivot * ShapeKit.at(Vector3(0, 0.37, 0))
	var parts := [
		_stand(0.62, 0.36),
		ShapeKit.part("paper", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.41, 0.215), 0.12, 0.04), center),
		ShapeKit.part("accent", ShapeKit.torus(0.192, 0.222, 40, 6), center * Transform3D(FACING, Vector3(0, 0, 0.062)), 0.0),
		ShapeKit.part("accent", ShapeKit.torus(0.192, 0.222, 40, 6), center * Transform3D(FACING, Vector3(0, 0, -0.062)), 0.0),
	]
	for side: float in [-1.0, 1.0]:
		var tail := center * Transform3D(Basis(Vector3.BACK, side * 0.16), Vector3(side * 0.05, -0.27, 0.0))
		parts.append(ShapeKit.part("base", ShapeKit.box(Vector3(0.035, 0.18, 0.014), 0.012, 0.005), tail, 0.012))
		parts.append(ShapeKit.part("accent", ShapeKit.sphere(0.03, -1.0, 10), tail * ShapeKit.at(Vector3(0, -0.1, 0)), 0.01))
	return {
		"parts": parts,
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.5), Vector3(0, 0.0, 0.066)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0, -0.066)), 0.28),
		"pick": [Vector3(0.84, 0.8, 0.52), Vector3(0, 0.4, 0)],
		"idle": "sway",
	}


static func _salakot() -> Dictionary:
	var hat := PackedVector2Array([Vector2(0.41, 0.03), Vector2(0.23, 0.245), Vector2(0.22, 0.252), Vector2(0.0, 0.255)])
	var parts := [
		ShapeKit.part("base", ShapeKit.cylinder(0.26, 0.28, 0.03, 28), ShapeKit.at(Vector3(0, 0.015, 0)), 0.0),
		ShapeKit.part("body", ShapeKit.lathe(hat, 36), Transform3D.IDENTITY),
		ShapeKit.part("base", ShapeKit.torus(0.385, 0.43, 40, 8), ShapeKit.at(Vector3(0, 0.04, 0)), 0.02),
		ShapeKit.part("base", ShapeKit.torus(0.21, 0.235, 32, 6), ShapeKit.at(Vector3(0, 0.25, 0)), 0.0),
	]
	# Woven bands round the cone.
	for y: float in [0.11, 0.18]:
		var r := lerpf(0.41, 0.23, (y - 0.03) / 0.215)
		parts.append(ShapeKit.part("accent", ShapeKit.torus(r - 0.006, r + 0.012, 40, 5), ShapeKit.at(Vector3(0, y, 0)), 0.0))
	return {
		"parts": parts,
		"face": _face_up(0.258, 0.56),
		"back": null,
		"pick": [Vector3(0.84, 0.32, 0.84), Vector3(0, 0.16, 0)],
	}


static func _bahay_kubo() -> Dictionary:
	# A nipa hut on stilts. The steep thatched roof faces the owner and carries the rank.
	var parts: Array = []
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.15, 0.15]:
			parts.append(ShapeKit.part("base", ShapeKit.cylinder(0.03, 0.034, 0.14, 8), ShapeKit.at(Vector3(x, 0.07, z)), 0.015))
	parts.append(ShapeKit.part("base", ShapeKit.box(Vector3(0.64, 0.44, 0.04), 0.04, 0.015), ShapeKit.at(Vector3(0, 0.15, 0), ShapeKit.FLAT)))
	parts.append(ShapeKit.part("base", ShapeKit.box(Vector3(0.54, 0.22, 0.34), 0.03, 0.015), ShapeKit.at(Vector3(0, 0.28, 0))))
	parts.append(ShapeKit.part("accent", ShapeKit.box(Vector3(0.12, 0.16, 0.02), 0.03, 0.008), ShapeKit.at(Vector3(0.12, 0.25, 0.175)), 0.0))
	# A little ladder up to the door.
	for x: float in [0.07, 0.17]:
		parts.append(ShapeKit.part("base", ShapeKit.box(Vector3(0.022, 0.2, 0.02), 0.008, 0.004), ShapeKit.at(Vector3(x, 0.08, 0.27), Basis(Vector3.RIGHT, -0.45)), 0.01))
	for y: float in [0.04, 0.1]:
		parts.append(ShapeKit.part("accent", ShapeKit.box(Vector3(0.12, 0.018, 0.018), 0.006, 0.003), ShapeKit.at(Vector3(0.12, y, 0.285 - y * 0.45)), 0.0))
	var front := Transform3D(Basis(Vector3.RIGHT, -0.82), Vector3(0, 0.5, 0.15))
	var back := Transform3D(Basis(Vector3.RIGHT, 0.82), Vector3(0, 0.5, -0.15))
	for slab: Transform3D in [front, back]:
		var under := -0.04 if slab == front else 0.04
		parts.append(ShapeKit.part("base", ShapeKit.box(Vector3(0.88, 0.56, 0.04), 0.03, 0.015), slab * ShapeKit.at(Vector3(0, -0.02, under))))
		parts.append(ShapeKit.part("body", ShapeKit.box(Vector3(0.8, 0.48, 0.06), 0.04, 0.02), slab))
		# Thatch bands near the eave and the ridge.
		for y: float in [-0.215, 0.2]:
			var z := 0.031 if slab == front else -0.031
			parts.append(ShapeKit.part("accent", ShapeKit.box(Vector3(0.78, 0.022, 0.012), 0.006, 0.003), slab * ShapeKit.at(Vector3(0, y, z)), 0.0))
	parts.append(ShapeKit.part("base", ShapeKit.cylinder(0.045, 0.045, 0.86, 12), ShapeKit.at(Vector3(0, 0.665, 0), Basis(Vector3.BACK, PI / 2.0)), 0.018))
	var gable := ShapeKit.prism(PackedVector2Array([Vector2(-0.27, 0.0), Vector2(0.27, 0.0), Vector2(0.0, 0.27)]), 0.03, 0.01)
	var across := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
	for x: float in [-0.26, 0.26]:
		parts.append(ShapeKit.part("base", gable, Transform3D(across, Vector3(x, 0.38, 0))))
		for tilt: float in [-0.5, 0.5]:
			parts.append(ShapeKit.part("accent", ShapeKit.cylinder(0.014, 0.014, 0.2, 6), ShapeKit.at(Vector3(x * 1.55, 0.72, tilt * 0.06), Basis(Vector3.RIGHT, tilt)), 0.0))
	return {
		"parts": parts,
		"face": front * Transform3D(Basis().scaled(Vector3.ONE * 0.6), Vector3(0, 0.0, 0.033)),
		"back": _back(back * ShapeKit.at(Vector3(0, 0.0, -0.033)), 0.3),
		"pick": [Vector3(0.84, 0.74, 0.72), Vector3(0, 0.37, 0)],
	}


static func _banig() -> Dictionary:
	var parts := [
		ShapeKit.part("base", ShapeKit.box(Vector3(0.8, 0.8, 0.05), 0.06, 0.015), ShapeKit.at(Vector3(0, 0.025, 0), ShapeKit.FLAT)),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.7, 0.7, 0.05), 0.04, 0.012), ShapeKit.at(Vector3(0, 0.07, 0), ShapeKit.FLAT)),
	]
	# Woven diamonds round the border, alternating colours like a banig mat.
	var diamond := ShapeKit.prism(InsigniaFactory.regular_polygon(4, 0.045), 0.02, 0.006)
	var k := 0
	for i in 6:
		var t := lerpf(-0.25, 0.25, i / 5.0)
		for spot: Vector2 in [Vector2(t, 0.3), Vector2(-t, -0.3), Vector2(0.3, -t), Vector2(-0.3, t)]:
			parts.append(ShapeKit.part("accent" if k % 2 == 0 else "base", diamond, ShapeKit.at(Vector3(spot.x, 0.097, spot.y), ShapeKit.FLAT), 0.0))
			k += 1
	return {
		"parts": parts,
		"face": _face_up(0.098, 0.74),
		"back": null,
		"pick": [Vector3(0.84, 0.24, 0.84), Vector3(0, 0.12, 0)],
	}


static func _shuriken() -> Dictionary:
	var blades := PackedVector2Array()
	for p: Vector2 in InsigniaFactory.star_polygon(4, 0.44, 0.16):
		blades.append(p.rotated(PI / 4.0))
	return {
		"parts": [
			ShapeKit.part("body", ShapeKit.prism(blades, 0.06, 0.02), ShapeKit.at(Vector3(0, 0.04, 0), ShapeKit.FLAT)),
			ShapeKit.part("base", ShapeKit.cylinder(0.2, 0.21, 0.05, 32), ShapeKit.at(Vector3(0, 0.085, 0))),
			ShapeKit.part("accent", ShapeKit.torus(0.185, 0.215, 36, 6), ShapeKit.at(Vector3(0, 0.11, 0)), 0.0),
		],
		"face": _face_up(0.112, 0.52),
		"back": null,
		"pick": [Vector3(0.84, 0.26, 0.84), Vector3(0, 0.13, 0)],
	}


static func _arcade() -> Dictionary:
	# Side profile (z, y), extruded across: control panel, a screen leaning back, the marquee.
	var profile := PackedVector2Array([Vector2(-0.2, 0.0), Vector2(0.22, 0.0), Vector2(0.22, 0.24), Vector2(0.3, 0.28),
		Vector2(0.29, 0.32), Vector2(0.22, 0.34), Vector2(0.04, 0.64), Vector2(0.09, 0.66), Vector2(0.09, 0.77), Vector2(-0.2, 0.77)])
	var across := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))  # Outline x -> z, thickness -> x.
	var screen := Transform3D(Basis(Vector3.RIGHT, -0.54), Vector3(0, 0.49, 0.134))
	var parts := [
		ShapeKit.part("base", ShapeKit.prism(profile, 0.5, 0.01), Transform3D(across, Vector3.ZERO)),
		ShapeKit.part("body", ShapeKit.prism(profile, 0.05, 0.015), Transform3D(across, Vector3(0.275, 0, 0))),
		ShapeKit.part("body", ShapeKit.prism(profile, 0.05, 0.015), Transform3D(across, Vector3(-0.275, 0, 0))),
		ShapeKit.part("screen", ShapeKit.box(Vector3(0.48, 0.34, 0.02), 0.03, 0.008), screen, 0.0),
		ShapeKit.part("marquee", ShapeKit.box(Vector3(0.48, 0.08, 0.02), 0.02, 0.006), ShapeKit.at(Vector3(0, 0.715, 0.092)), 0.0),
		ShapeKit.part("accent", ShapeKit.cylinder(0.012, 0.012, 0.08, 6), ShapeKit.at(Vector3(-0.12, 0.35, 0.26), Basis(Vector3.RIGHT, -0.3)), 0.0),
		ShapeKit.part("accent", ShapeKit.sphere(0.03, -1.0, 10), ShapeKit.at(Vector3(-0.12, 0.39, 0.272)), 0.01),
	]
	for x: float in [0.04, 0.13]:
		parts.append(ShapeKit.part("accent", ShapeKit.cylinder(0.025, 0.025, 0.02, 12), ShapeKit.at(Vector3(x, 0.333, 0.265), Basis(Vector3.RIGHT, -0.4)), 0.0))
	return {
		"parts": parts,
		"face": screen * Transform3D(Basis().scaled(Vector3.ONE * 0.52), Vector3(0, 0.0, 0.012)),
		"back": _back(ShapeKit.at(Vector3(0, 0.44, -0.202)), 0.3),
		"pick": [Vector3(0.66, 0.8, 0.6), Vector3(0, 0.4, 0)],
	}


static func _cassette() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.07, 0.03))
	var center := pivot * ShapeKit.at(Vector3(0, 0.28, 0))
	var parts := [
		_stand(0.66, 0.36),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.8, 0.54, 0.1), 0.05, 0.025), center),
		ShapeKit.part("base", ShapeKit.box(Vector3(0.66, 0.3, 0.012), 0.04, 0.004), center * ShapeKit.at(Vector3(0, 0.08, 0.052)), 0.0),
		ShapeKit.part("base", ShapeKit.prism(PackedVector2Array([Vector2(-0.24, -0.27), Vector2(0.24, -0.27), Vector2(0.19, -0.19), Vector2(-0.19, -0.19)]), 0.02, 0.006),
			center * ShapeKit.at(Vector3(0, 0, 0.052)), 0.0),
	]
	for x: float in [-0.17, 0.17]:
		parts.append(ShapeKit.part("accent", ShapeKit.torus(0.035, 0.06, 20, 6), center * Transform3D(FACING, Vector3(x, -0.115, 0.052)), 0.0))
	for spot: Vector2 in [Vector2(-0.35, 0.22), Vector2(0.35, 0.22), Vector2(-0.35, -0.22), Vector2(0.35, -0.22)]:
		parts.append(ShapeKit.part("accent", ShapeKit.sphere(0.016, -1.0, 8), center * ShapeKit.at(Vector3(spot.x, spot.y, 0.05)), 0.0))
	return {
		"parts": parts,
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.5), Vector3(0, 0.075, 0.06)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0.02, -0.052)), 0.3),
		"pick": [Vector3(0.84, 0.6, 0.5), Vector3(0, 0.3, 0)],
	}


static func _sheriff_star() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(0, 0.07, 0.03))
	var center := pivot * ShapeKit.at(Vector3(0, 0.38, 0))
	var parts := [
		_stand(0.6, 0.38),
		ShapeKit.part("body", ShapeKit.prism(InsigniaFactory.star_polygon(6, 0.37, 0.25), 0.08, 0.025), center),
		ShapeKit.part("base", ShapeKit.cylinder(0.215, 0.215, 0.03, 36), center * Transform3D(FACING, Vector3(0, 0, 0.045)), 0.0),
		ShapeKit.part("accent", ShapeKit.torus(0.2, 0.225, 36, 5), center * Transform3D(FACING, Vector3(0, 0, 0.06)), 0.0),
	]
	for i in 6:
		var a := PI / 2.0 + TAU * i / 6.0
		parts.append(ShapeKit.part("base", ShapeKit.sphere(0.045, -1.0, 12), center * ShapeKit.at(Vector3(cos(a), sin(a), 0) * 0.375), 0.012))
	return {
		"parts": parts,
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.54), Vector3(0, -0.005, 0.064)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0, -0.042)), 0.3),
		"pick": [Vector3(0.84, 0.8, 0.56), Vector3(0, 0.4, 0)],
	}


static func _gear() -> Dictionary:
	var cog := PackedVector2Array()
	const TEETH := 10
	for i in TEETH:
		var a := TAU * i / TEETH
		var w := TAU / TEETH
		for step: Array in [[0.0, 0.345], [0.16, 0.345], [0.27, 0.42], [0.6, 0.42], [0.71, 0.345]]:
			cog.append(Vector2.from_angle(a + w * float(step[0])) * float(step[1]))
	var parts := [
		ShapeKit.part("body", ShapeKit.prism(cog, 0.12, 0.012), ShapeKit.at(Vector3(0, 0.06, 0), ShapeKit.FLAT)),
		ShapeKit.part("base", ShapeKit.torus(0.205, 0.255, 36, 8), ShapeKit.at(Vector3(0, 0.125, 0)), 0.015),
	]
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		parts.append(ShapeKit.part("accent", ShapeKit.sphere(0.028, 0.03, 10), ShapeKit.at(Vector3(cos(a) * 0.3, 0.122, sin(a) * 0.3)), 0.0))
	return {
		"parts": parts,
		"face": _face_up(0.123, 0.6),
		"back": null,
		"pick": [Vector3(0.84, 0.3, 0.84), Vector3(0, 0.15, 0)],
	}


static func _pocket_watch() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.07, 0.03))
	var center := pivot * ShapeKit.at(Vector3(0, 0.33, 0))
	var parts := [
		_stand(0.56, 0.36),
		ShapeKit.part("body", ShapeKit.cylinder(0.3, 0.3, 0.12, 40), center * Transform3D(FACING, Vector3.ZERO)),
		ShapeKit.part("base", ShapeKit.torus(0.275, 0.325, 40, 8), center * Transform3D(FACING, Vector3(0, 0, 0.055)), 0.015),
		ShapeKit.part("head", ShapeKit.cylinder(0.278, 0.278, 0.012, 40), center * Transform3D(FACING, Vector3(0, 0, 0.058)), 0.0),
		ShapeKit.part("base", ShapeKit.cylinder(0.035, 0.035, 0.07, 12), center * ShapeKit.at(Vector3(0, 0.33, 0)), 0.012),
		ShapeKit.part("base", ShapeKit.cylinder(0.06, 0.06, 0.045, 16), center * ShapeKit.at(Vector3(0, 0.37, 0)), 0.012),
		ShapeKit.part("accent", ShapeKit.torus(0.045, 0.075, 20, 6), center * Transform3D(FACING, Vector3(0, 0.44, 0)), 0.012),
	]
	for i in 12:
		var a := TAU * i / 12.0
		var long := i % 3 == 0
		parts.append(ShapeKit.part("accent", ShapeKit.box(Vector3(0.016, 0.05 if long else 0.028, 0.01), 0.004, 0.002),
			center * Transform3D(Basis(Vector3.BACK, a - PI / 2.0), Vector3(cos(a), sin(a), 0) * (0.24 if long else 0.25) + Vector3(0, 0, 0.066)), 0.0))
	return {
		"parts": parts,
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.54), Vector3(0, -0.01, 0.07)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0, -0.062)), 0.3),
		"pick": [Vector3(0.7, 0.78, 0.5), Vector3(0, 0.39, 0)],
	}


static func _rune_stone() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0, 0.06, 0.03))
	var center := pivot * ShapeKit.at(Vector3(0, 0.34, 0))
	var stone := PackedVector2Array([Vector2(-0.3, -0.33), Vector2(0.31, -0.33), Vector2(0.33, 0.04), Vector2(0.28, 0.22),
		Vector2(0.15, 0.33), Vector2(-0.05, 0.36), Vector2(-0.22, 0.29), Vector2(-0.32, 0.11)])
	var parts := [
		ShapeKit.part("base", ShapeKit.box(Vector3(0.74, 0.4, 0.06), 0.16, 0.02), ShapeKit.at(Vector3(0, 0.03, 0), ShapeKit.FLAT)),
		ShapeKit.part("body", ShapeKit.prism(stone, 0.16, 0.045), center),
		ShapeKit.part("base", ShapeKit.sphere(0.11, 0.12, 10), ShapeKit.at(Vector3(-0.3, 0.07, 0.12)), 0.015),
		ShapeKit.part("base", ShapeKit.sphere(0.08, 0.09, 10), ShapeKit.at(Vector3(0.31, 0.06, 0.14)), 0.015),
	]
	parts.append_array(_band(center, stone, 0.045, 0.081, "accent"))
	return {
		"parts": parts,
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.54), Vector3(0, -0.01, 0.083)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0, -0.082)), 0.3),
		"pick": [Vector3(0.84, 0.76, 0.56), Vector3(0, 0.38, 0)],
	}


static func _pyramid() -> Dictionary:
	# Slopes rise at about 58 degrees, so the front slope faces the owner's camera almost head-on.
	const SLOPE := 0.562  # Lean of each face from upright (radians).
	var corner := sqrt(2.0)
	var normal := Vector3(0, sin(SLOPE), cos(SLOPE))
	var spot := Vector3(0, 0.05 + 0.46 * 0.4, 0.38 - 0.29 * 0.4)
	return {
		"parts": [
			ShapeKit.part("base", ShapeKit.box(Vector3(0.82, 0.82, 0.05), 0.05, 0.015), ShapeKit.at(Vector3(0, 0.025, 0), ShapeKit.FLAT)),
			ShapeKit.part("body", ShapeKit.frustum(4, 0.38 * corner, 0.09 * corner, 0.46, PI / 4.0), ShapeKit.at(Vector3(0, 0.28, 0))),
			ShapeKit.part("gold", ShapeKit.frustum(4, 0.09 * corner, 0.0, 0.11, PI / 4.0), ShapeKit.at(Vector3(0, 0.565, 0))),
		],
		"face": Transform3D(Basis(Vector3.RIGHT, -SLOPE).scaled(Vector3.ONE * 0.55), spot + normal * 0.004),
		"back": _back(Transform3D(Basis(Vector3.RIGHT, SLOPE), Vector3(0, spot.y, -spot.z) - Vector3(0, -normal.y, normal.z) * 0.004), 0.3),
		"pick": [Vector3(0.84, 0.62, 0.84), Vector3(0, 0.31, 0)],
	}


static func _column() -> Dictionary:
	var parts := [
		ShapeKit.part("base", ShapeKit.box(Vector3(0.68, 0.68, 0.06), 0.04, 0.015), ShapeKit.at(Vector3(0, 0.03, 0), ShapeKit.FLAT)),
		ShapeKit.part("base", ShapeKit.torus(0.2, 0.3, 32, 8), ShapeKit.at(Vector3(0, 0.08, 0)), 0.015),
		ShapeKit.part("body", ShapeKit.frustum(14, 0.25, 0.225, 0.3, 0.0), ShapeKit.at(Vector3(0, 0.24, 0))),
		ShapeKit.part("base", ShapeKit.cylinder(0.3, 0.23, 0.06, 28), ShapeKit.at(Vector3(0, 0.42, 0))),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.66, 0.66, 0.06), 0.03, 0.015), ShapeKit.at(Vector3(0, 0.48, 0), ShapeKit.FLAT)),
	]
	# Scrolled volutes on either side of the capital.
	for x: float in [-0.31, 0.31]:
		parts.append(ShapeKit.part("accent", ShapeKit.torus(0.025, 0.065, 20, 6), ShapeKit.at(Vector3(x, 0.41, 0.0), Basis(Vector3.BACK, PI / 2.0)), 0.012))
	return {
		"parts": parts,
		"face": _face_up(0.512, 0.7),
		"back": null,
		"pick": [Vector3(0.74, 0.56, 0.74), Vector3(0, 0.28, 0)],
	}


static func _tombstone() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0, 0.07, 0.03))
	var center := pivot * ShapeKit.at(Vector3(0, 0.32, 0))
	var outline := PackedVector2Array([Vector2(-0.28, -0.3), Vector2(0.28, -0.3)])
	for i in 17:
		var a := PI * i / 16.0
		outline.append(Vector2(cos(a) * 0.28, 0.06 + sin(a) * 0.28))
	outline.remove_at(outline.size() - 1)
	outline.append(Vector2(-0.28, 0.06))
	var parts := [
		ShapeKit.part("base", ShapeKit.sphere(0.4, 0.16, 24), ShapeKit.at(Vector3(0, 0.04, 0.02)), 0.02),
		ShapeKit.part("body", ShapeKit.prism(outline, 0.14, 0.035, true), center),
		ShapeKit.part("accent", ShapeKit.box(Vector3(0.012, 0.11, 0.012), 0.004, 0.002), center * Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0.2, 0.2, 0.071)), 0.0),
		ShapeKit.part("accent", ShapeKit.box(Vector3(0.012, 0.07, 0.012), 0.004, 0.002), center * Transform3D(Basis(Vector3.BACK, -0.4), Vector3(0.235, 0.135, 0.071)), 0.0),
	]
	for spot: Vector3 in [Vector3(-0.3, 0.06, 0.16), Vector3(-0.22, 0.07, 0.22), Vector3(0.27, 0.06, 0.18), Vector3(0.33, 0.05, 0.05), Vector3(-0.34, 0.05, -0.02)]:
		parts.append(ShapeKit.part("leaf", ShapeKit.cone(0.03, 0.1, 6), ShapeKit.at(spot + Vector3(0, 0.03, 0), Basis(Vector3.BACK, spot.x * 0.6)), 0.01))
	return {
		"parts": parts,
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.54), Vector3(0, -0.02, 0.072)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0, -0.072)), 0.3),
		"pick": [Vector3(0.8, 0.74, 0.6), Vector3(0, 0.37, 0)],
	}


static func _speech_bubble() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.07, 0.03))
	var center := pivot * ShapeKit.at(Vector3(0, 0.42, 0))
	var bubble := PackedVector2Array()
	for i in 36:
		var a := TAU * i / 36.0
		bubble.append(Vector2(cos(a) * 0.38, sin(a) * 0.28))
	var tail := PackedVector2Array([Vector2(-0.2, -0.17), Vector2(-0.02, -0.24), Vector2(-0.27, -0.4)])
	return {
		"parts": [
			_stand(0.56, 0.34),
			ShapeKit.part("base", ShapeKit.prism(InsigniaFactory.offset(bubble, 0.035), 0.06, 0.02, true), center * ShapeKit.at(Vector3(0, 0, -0.03))),
			ShapeKit.part("base", ShapeKit.prism(InsigniaFactory.offset(tail, 0.03), 0.06, 0.02), center * ShapeKit.at(Vector3(0, 0, -0.03))),
			ShapeKit.part("body", ShapeKit.prism(bubble, 0.08, 0.025, true), center),
			ShapeKit.part("body", ShapeKit.prism(tail, 0.08, 0.025), center),
		],
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.58), Vector3(0, 0.0, 0.043)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0, -0.062)), 0.3),
		"pick": [Vector3(0.84, 0.74, 0.52), Vector3(0, 0.37, 0)],
	}


static func _paint_can() -> Dictionary:
	var parts := [
		ShapeKit.part("body", ShapeKit.cylinder(0.3, 0.3, 0.38, 36), ShapeKit.at(Vector3(0, 0.2, 0))),
		ShapeKit.part("base", ShapeKit.torus(0.27, 0.32, 40, 8), ShapeKit.at(Vector3(0, 0.39, 0)), 0.015),
		ShapeKit.part("base", ShapeKit.torus(0.28, 0.315, 40, 6), ShapeKit.at(Vector3(0, 0.03, 0)), 0.0),
		ShapeKit.part("accent", ShapeKit.cylinder(0.275, 0.275, 0.012, 36), ShapeKit.at(Vector3(0, 0.392, 0)), 0.0),
	]
	# Paint running down over the rim.
	for drip: Array in [[0.55, 0.16], [1.1, 0.1], [1.75, 0.2], [2.4, 0.12], [3.3, 0.14], [4.2, 0.18], [5.2, 0.09]]:
		var a: float = drip[0]
		var length: float = drip[1]
		var out := Vector3(sin(a), 0, cos(a))
		parts.append(ShapeKit.part("accent", ShapeKit.capsule(0.032, length + 0.064, 8), ShapeKit.at(out * 0.305 + Vector3(0, 0.4 - length * 0.5, 0)), 0.0))
	for x: float in [-0.315, 0.315]:
		parts.append(ShapeKit.part("base", ShapeKit.cylinder(0.035, 0.035, 0.04, 10), ShapeKit.at(Vector3(x, 0.33, 0), Basis(Vector3.BACK, PI / 2.0)), 0.012))
	return {
		"parts": parts,
		"face": _face_up(0.4, 0.64),
		"back": null,
		"pick": [Vector3(0.7, 0.48, 0.7), Vector3(0, 0.24, 0)],
	}


static func _castle_turret() -> Dictionary:
	var parts := [
		ShapeKit.part("body", ShapeKit.cylinder(0.3, 0.33, 0.36, 32), ShapeKit.at(Vector3(0, 0.18, 0))),
		ShapeKit.part("base", ShapeKit.cylinder(0.35, 0.31, 0.06, 32), ShapeKit.at(Vector3(0, 0.38, 0))),
		ShapeKit.part("accent", ShapeKit.box(Vector3(0.14, 0.2, 0.03), 0.065, 0.01), ShapeKit.at(Vector3(0, 0.1, 0.325), Basis(Vector3.RIGHT, -0.05)), 0.0),
		ShapeKit.part("accent", ShapeKit.cylinder(0.012, 0.012, 0.36, 6), ShapeKit.at(Vector3(0.0, 0.58, -0.25)), 0.0),
		ShapeKit.part("base", ShapeKit.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.2, -0.05), Vector2(0, -0.1)]), 0.015, 0.004),
			ShapeKit.at(Vector3(0.0, 0.76, -0.25)), 0.012),
	]
	for x: float in [-0.17, 0.17]:
		parts.append(ShapeKit.part("accent", ShapeKit.box(Vector3(0.035, 0.1, 0.02), 0.015, 0.005), ShapeKit.at(Vector3(x, 0.24, 0.27), Basis(Vector3.UP, x * 1.7)), 0.0))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var out := Vector3(sin(a), 0, cos(a))
		parts.append(ShapeKit.part("base", ShapeKit.box(Vector3(0.12, 0.1, 0.07), 0.015, 0.01), Transform3D(Basis(Vector3.UP, a), out * 0.305 + Vector3(0, 0.46, 0)), 0.015))
	return {
		"parts": parts,
		"face": _face_up(0.413, 0.6),
		"back": null,
		"pick": [Vector3(0.72, 0.6, 0.72), Vector3(0, 0.3, 0)],
	}


static func _planet() -> Dictionary:
	var center := Vector3(0, 0.37, 0)
	var normal := Vector3(0, sin(0.66), cos(0.66))
	return {
		"parts": [
			ShapeKit.part("base", ShapeKit.cylinder(0.12, 0.17, 0.06, 24), ShapeKit.at(Vector3(0, 0.03, 0))),
			ShapeKit.part("base", ShapeKit.cylinder(0.03, 0.03, 0.1, 8), ShapeKit.at(Vector3(0, 0.1, 0)), 0.012),
			ShapeKit.part("body", ShapeKit.sphere(0.27, -1.0, 32), ShapeKit.at(center)),
			ShapeKit.part("base", ShapeKit.torus(0.34, 0.42, 48, 8), Transform3D(Basis(Vector3.BACK, 0.28) * Basis().scaled(Vector3(1.0, 0.28, 1.0)), center), 0.015),
			ShapeKit.part("accent", ShapeKit.sphere(0.055, -1.0, 12), ShapeKit.at(center + Vector3(-0.3, 0.24, -0.14)), 0.012),
		],
		"face": Transform3D(Basis(Vector3.RIGHT, -0.66).scaled(Vector3.ONE * 0.46), center + normal * 0.272),
		"back": _back(ShapeKit.at(center + Vector3(0, 0.08, -0.27)) * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3.ZERO), 0.26),
		"pick": [Vector3(0.84, 0.72, 0.84), Vector3(0, 0.36, 0)],
	}


static func _robot_head() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.12, 0.02))
	var head := pivot * ShapeKit.at(Vector3(0, 0.25, 0))
	var parts := [
		ShapeKit.part("base", ShapeKit.box(Vector3(0.66, 0.36, 0.08), 0.12, 0.03), ShapeKit.at(Vector3(0, 0.04, 0), ShapeKit.FLAT)),
		ShapeKit.part("base", ShapeKit.cylinder(0.1, 0.12, 0.1, 16), ShapeKit.at(Vector3(0, 0.12, 0))),
		ShapeKit.part("body", ShapeKit.box(Vector3(0.6, 0.46, 0.44), 0.1, 0.04), head),
		ShapeKit.part("screen", ShapeKit.box(Vector3(0.5, 0.34, 0.02), 0.06, 0.008), head * ShapeKit.at(Vector3(0, 0.0, 0.225)), 0.0),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(ShapeKit.part("accent", ShapeKit.cylinder(0.07, 0.07, 0.06, 16), head * ShapeKit.at(Vector3(side * 0.32, 0.0, 0), Basis(Vector3.BACK, PI / 2.0)), 0.015))
		parts.append(ShapeKit.part("accent", ShapeKit.cylinder(0.014, 0.014, 0.16, 6), head * ShapeKit.at(Vector3(side * 0.17, 0.3, -0.05), Basis(Vector3.BACK, -side * 0.2)), 0.0))
		parts.append(ShapeKit.part("base", ShapeKit.sphere(0.04, -1.0, 10), head * ShapeKit.at(Vector3(side * 0.186, 0.39, -0.05)), 0.012))
	return {
		"parts": parts,
		"face": head * Transform3D(Basis().scaled(Vector3.ONE * 0.54), Vector3(0, 0.0, 0.237)),
		"back": _back(head * ShapeKit.at(Vector3(0, 0, -0.222)), 0.3),
		"pick": [Vector3(0.8, 0.8, 0.6), Vector3(0, 0.4, 0)],
	}


static func _microchip() -> Dictionary:
	var parts := [
		ShapeKit.part("body", ShapeKit.box(Vector3(0.58, 0.58, 0.1), 0.04, 0.02), ShapeKit.at(Vector3(0, 0.1, 0), ShapeKit.FLAT)),
		ShapeKit.part("base", ShapeKit.box(Vector3(0.42, 0.42, 0.02), 0.03, 0.006), ShapeKit.at(Vector3(0, 0.155, 0), ShapeKit.FLAT), 0.0),
		ShapeKit.part("accent", ShapeKit.cylinder(0.025, 0.025, 0.01, 12), ShapeKit.at(Vector3(-0.235, 0.152, 0.235)), 0.0),
	]
	# Five bent legs on each side.
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		for i in 5:
			var t := lerpf(-0.2, 0.2, i / 4.0)
			parts.append(ShapeKit.part("accent", ShapeKit.box(Vector3(0.05, 0.1, 0.022), 0.008, 0.004), Transform3D(turn * ShapeKit.FLAT, turn * Vector3(t, 0.075, 0.32)), 0.01))
			parts.append(ShapeKit.part("accent", ShapeKit.box(Vector3(0.05, 0.075, 0.022), 0.008, 0.004), Transform3D(turn, turn * Vector3(t, 0.045, 0.365)), 0.01))
	return {
		"parts": parts,
		"face": _face_up(0.168, 0.6),
		"back": null,
		"pick": [Vector3(0.82, 0.3, 0.82), Vector3(0, 0.15, 0)],
	}


static func _seashell() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.06, 0.06))
	var hinge := pivot * ShapeKit.at(Vector3(0, 0.07, 0))
	var fan := PackedVector2Array([Vector2(0.0, -0.02)])
	const LOBES := 9
	for i in 73:
		var t := i / 72.0
		var a := lerpf(deg_to_rad(20.0), deg_to_rad(160.0), t)
		var r := 0.425 + 0.025 * sin(fmod(t * LOBES, 1.0) * PI)
		fan.append(Vector2(cos(a), sin(a)) * r)
	var parts := [
		_stand(0.5, 0.32),
		ShapeKit.part("body", ShapeKit.prism(fan, 0.09, 0.03, true), hinge),
	]
	for side: float in [-1.0, 1.0]:
		var ear := PackedVector2Array([Vector2(0, -0.02), Vector2(side * 0.13, -0.02), Vector2(side * 0.12, 0.07), Vector2(side * 0.02, 0.1)])
		parts.append(ShapeKit.part("body", ShapeKit.prism(ear, 0.07, 0.02), hinge))
	for i in LOBES - 1:
		var a := lerpf(deg_to_rad(20.0), deg_to_rad(160.0), (i + 1.0) / LOBES)
		var dir := Vector2(cos(a), sin(a))
		parts.append(ShapeKit.part("base", ShapeKit.box(Vector3(0.016, 0.3, 0.012), 0.006, 0.003),
			hinge * Transform3D(Basis(Vector3.BACK, a - PI / 2.0), Vector3(dir.x, dir.y, 0) * 0.26 + Vector3(0, 0, 0.046)), 0.0))
	return {
		"parts": parts,
		"face": hinge * Transform3D(Basis().scaled(Vector3.ONE * 0.54), Vector3(0, 0.25, 0.054)),
		"back": _back(hinge * ShapeKit.at(Vector3(0, 0.24, -0.046)), 0.28),
		"pick": [Vector3(0.84, 0.56, 0.5), Vector3(0, 0.28, 0)],
	}


static func _snowflake() -> Dictionary:
	var parts := [
		ShapeKit.part("base", ShapeKit.cylinder(0.24, 0.26, 0.04, 30), ShapeKit.at(Vector3(0, 0.02, 0))),
		ShapeKit.part("body", ShapeKit.prism(InsigniaFactory.regular_polygon(6, 0.235, PI / 6.0), 0.08, 0.025), ShapeKit.at(Vector3(0, 0.08, 0), ShapeKit.FLAT)),
	]
	for i in 6:
		var a := TAU * i / 6.0
		var dir := Vector3(cos(a), 0, sin(a))
		var along := Basis(Vector3.UP, -(a + PI / 2.0)) * ShapeKit.FLAT
		parts.append(ShapeKit.part("body", ShapeKit.box(Vector3(0.06, 0.24, 0.05), 0.028, 0.012), Transform3D(along, dir * 0.3 + Vector3(0, 0.06, 0))))
		parts.append(ShapeKit.part("body", ShapeKit.prism(InsigniaFactory.regular_polygon(6, 0.045), 0.05, 0.012), Transform3D(along, dir * 0.42 + Vector3(0, 0.06, 0))))
		for side: float in [-1.0, 1.0]:
			var branch := Basis(Vector3.UP, -(a + PI / 2.0) + side * 0.8) * ShapeKit.FLAT
			parts.append(ShapeKit.part("body", ShapeKit.box(Vector3(0.04, 0.12, 0.04), 0.018, 0.008),
				Transform3D(branch, dir * 0.27 + Basis(Vector3.UP, side * 0.8) * dir * 0.06 + Vector3(0, 0.06, 0))))
	return {
		"parts": parts,
		"face": _face_up(0.122, 0.54),
		"back": null,
		"pick": [Vector3(0.84, 0.26, 0.84), Vector3(0, 0.13, 0)],
	}


static func _mushroom() -> Dictionary:
	var cap := PackedVector2Array([Vector2(0.12, 0.22), Vector2(0.36, 0.25), Vector2(0.43, 0.3), Vector2(0.42, 0.36),
		Vector2(0.33, 0.43), Vector2(0.2, 0.465), Vector2(0.0, 0.47)])
	var parts := [
		ShapeKit.part("base", ShapeKit.lathe(PackedVector2Array([Vector2(0.16, 0.0), Vector2(0.13, 0.08), Vector2(0.12, 0.18), Vector2(0.14, 0.24)]), 20), Transform3D.IDENTITY),
		ShapeKit.part("body", ShapeKit.lathe(cap, 36), Transform3D.IDENTITY),
	]
	for i in 7:
		var a := TAU * (i + 0.25) / 7.0
		var normal := Vector3(cos(a) * sin(0.85), cos(0.85), sin(a) * sin(0.85))
		parts.append(ShapeKit.part("base", ShapeKit.sphere(0.065, 0.03, 12), Transform3D(_on_surface(normal), Vector3(cos(a) * 0.385, 0.385, sin(a) * 0.385)), 0.0))
	return {
		"parts": parts,
		"face": _face_up(0.474, 0.56),
		"back": null,
		"pick": [Vector3(0.84, 0.5, 0.84), Vector3(0, 0.25, 0)],
		"idle": "wobble",
	}


static func _macaron() -> Dictionary:
	var shell := ShapeKit.lathe(PackedVector2Array([Vector2(0.33, 0.0), Vector2(0.355, 0.025), Vector2(0.345, 0.07), Vector2(0.25, 0.12), Vector2(0.0, 0.135)]), 36)
	var feet := ShapeKit.torus(0.315, 0.37, 40, 6)
	return {
		"parts": [
			ShapeKit.part("body", shell, Transform3D(Basis().scaled(Vector3(1, -1, 1)), Vector3(0, 0.155, 0))),
			ShapeKit.part("body", feet, ShapeKit.at(Vector3(0, 0.15, 0)), 0.0),
			ShapeKit.part("base", ShapeKit.cylinder(0.315, 0.315, 0.06, 36), ShapeKit.at(Vector3(0, 0.185, 0))),
			ShapeKit.part("body", feet, ShapeKit.at(Vector3(0, 0.22, 0)), 0.0),
			ShapeKit.part("body", shell, ShapeKit.at(Vector3(0, 0.215, 0))),
		],
		"face": _face_up(0.352, 0.64),
		"back": null,
		"pick": [Vector3(0.78, 0.36, 0.78), Vector3(0, 0.18, 0)],
	}


static func _toy_tank() -> Dictionary:
	var parts := [
		ShapeKit.part("base", ShapeKit.box(Vector3(0.6, 0.46, 0.14), 0.08, 0.035), ShapeKit.at(Vector3(0, 0.14, 0), ShapeKit.FLAT)),
		ShapeKit.part("body", ShapeKit.cylinder(0.21, 0.24, 0.12, 28), ShapeKit.at(Vector3(0, 0.27, 0))),
		ShapeKit.part("body", ShapeKit.cylinder(0.04, 0.04, 0.22, 12), ShapeKit.at(Vector3(0, 0.27, -0.3), Basis(Vector3.RIGHT, PI / 2.0))),
		ShapeKit.part("base", ShapeKit.cylinder(0.055, 0.055, 0.05, 12), ShapeKit.at(Vector3(0, 0.27, -0.4), Basis(Vector3.RIGHT, PI / 2.0))),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(ShapeKit.part("accent", ShapeKit.capsule(0.085, 0.56, 12), ShapeKit.at(Vector3(side * 0.33, 0.085, 0), Basis(Vector3.RIGHT, PI / 2.0))))
		for z: float in [-0.17, 0.0, 0.17]:
			parts.append(ShapeKit.part("base", ShapeKit.cylinder(0.05, 0.05, 0.02, 12), ShapeKit.at(Vector3(side * 0.42, 0.085, z), Basis(Vector3.BACK, PI / 2.0)), 0.0))
	return {
		"parts": parts,
		"face": _face_up(0.332, 0.52),
		"back": null,
		"pick": [Vector3(0.84, 0.4, 0.84), Vector3(0, 0.2, 0)],
	}


static func _crown() -> Dictionary:
	var band := PackedVector2Array([Vector2(0.3, 0.02), Vector2(0.32, 0.22), Vector2(0.32, 0.22), Vector2(0.28, 0.22), Vector2(0.27, 0.06)])
	var parts := [
		ShapeKit.part("body", ShapeKit.lathe(band, 40), Transform3D.IDENTITY),
		ShapeKit.part("base", ShapeKit.sphere(0.26, 0.16, 28), ShapeKit.at(Vector3(0, 0.112, 0)), 0.0),
		ShapeKit.part("base", ShapeKit.torus(0.3, 0.335, 40, 6), ShapeKit.at(Vector3(0, 0.04, 0)), 0.015),
	]
	var point := ShapeKit.prism(PackedVector2Array([Vector2(-0.1, 0.0), Vector2(0.1, 0.0), Vector2(0.0, 0.17)]), 0.03, 0.01)
	for i in 5:
		var a := PI * 1.5 + TAU * i / 5.0  # One point at the back, none straight in front.
		var out := Vector3(cos(a), 0, sin(a))
		var facing := Basis(Vector3.UP, PI / 2.0 - a)
		parts.append(ShapeKit.part("body", point, Transform3D(facing * Basis(Vector3.RIGHT, 0.12), out * 0.3 + Vector3(0, 0.21, 0))))
		parts.append(ShapeKit.part("gold", ShapeKit.sphere(0.035, -1.0, 12), ShapeKit.at(out * 0.32 + Vector3(0, 0.4, 0)), 0.012))
		var jewel := Vector3(cos(a + TAU / 10.0), 0, sin(a + TAU / 10.0))
		parts.append(ShapeKit.part("jewel", ShapeKit.sphere(0.04, 0.05, 12), Transform3D(_on_surface(jewel), jewel * 0.322 + Vector3(0, 0.12, 0)), 0.01))
	return {
		"parts": parts,
		"face": _face_up(0.194, 0.52),
		"back": null,
		"pick": [Vector3(0.74, 0.46, 0.74), Vector3(0, 0.23, 0)],
	}


static func _lava_rock() -> Dictionary:
	var parts := [
		ShapeKit.part("body", ShapeKit.frustum(7, 0.41, 0.37, 0.2, 0.3), ShapeKit.at(Vector3(0, 0.1, 0))),
		ShapeKit.part("body", ShapeKit.frustum(7, 0.37, 0.28, 0.12, 0.75), ShapeKit.at(Vector3(0, 0.26, 0))),
		ShapeKit.part("body", ShapeKit.frustum(5, 0.12, 0.07, 0.1, 0.4), ShapeKit.at(Vector3(0.36, 0.05, 0.12), Basis(Vector3.BACK, -0.3)), 0.015),
		ShapeKit.part("body", ShapeKit.frustum(5, 0.1, 0.06, 0.08, 1.1), ShapeKit.at(Vector3(-0.35, 0.04, 0.16), Basis(Vector3.BACK, 0.3)), 0.015),
		ShapeKit.part("magma", ShapeKit.torus(0.215, 0.255, 7, 6), ShapeKit.at(Vector3(0, 0.318, 0), Basis(Vector3.UP, 0.75 + PI / 7.0)), 0.0),
	]
	# Molten cracks zigzagging down the sides.
	for k: int in [0, 2, 3, 5]:
		var a := 0.3 + TAU * (k + 0.5) / 7.0  # The middle of a face of the lower rock.
		var out := Vector3(cos(a), 0, sin(a))
		var facing := Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, -0.2)
		parts.append(ShapeKit.part("magma", ShapeKit.box(Vector3(0.04, 0.15, 0.02), 0.012, 0.004), Transform3D(facing * Basis(Vector3.BACK, 0.35), out * 0.342 + Vector3(0, 0.15, 0)), 0.0))
		parts.append(ShapeKit.part("magma", ShapeKit.box(Vector3(0.034, 0.1, 0.02), 0.012, 0.004), Transform3D(facing * Basis(Vector3.BACK, -0.45), out * 0.36 + Vector3(0, 0.055, 0) + facing * Vector3(0.03, 0, 0)), 0.0))
	return {
		"parts": parts,
		"face": _face_up(0.322, 0.52),
		"back": null,
		"pick": [Vector3(0.84, 0.4, 0.84), Vector3(0, 0.2, 0)],
	}


static func _ghost() -> Dictionary:
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0.03, 0.02))
	var sheet := PackedVector2Array([Vector2(0.32, 0.03), Vector2(0.3, 0.14), Vector2(0.28, 0.3), Vector2(0.25, 0.44), Vector2(0.18, 0.56), Vector2(0.08, 0.62), Vector2(0.0, 0.635)])
	var parts := [ShapeKit.part("body", ShapeKit.lathe(sheet, 32), lean)]
	# A wavy hem and two little arms.
	for i in 9:
		var a := TAU * i / 9.0
		parts.append(ShapeKit.part("body", ShapeKit.sphere(0.075, 0.1, 12), lean * ShapeKit.at(Vector3(cos(a) * 0.3, 0.045, sin(a) * 0.3))))
	for side: float in [-1.0, 1.0]:
		parts.append(ShapeKit.part("body", ShapeKit.sphere(0.07, 0.1, 12), lean * ShapeKit.at(Vector3(side * 0.29, 0.3, 0.05), Basis(Vector3.BACK, side * 0.5))))
		parts.append(ShapeKit.part("ink", ShapeKit.sphere(0.04, 0.08, 12), lean * ShapeKit.at(Vector3(side * 0.08, 0.5, 0.212)), 0.0))
	return {
		"parts": parts,
		"face": lean * Transform3D(Basis(Vector3.RIGHT, -0.28).scaled(Vector3.ONE * 0.48), Vector3(0, 0.27, 0.287)),
		"back": _back(lean * ShapeKit.at(Vector3(0, 0.3, -0.29)) * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3.ZERO), 0.26),
		"pick": [Vector3(0.8, 0.72, 0.8), Vector3(0, 0.36, 0)],
		"idle": "sway",
	}


static func _snowman() -> Dictionary:
	# The head sits back a little so the rank on the belly stays in view from above.
	var belly := Vector3(0, 0.25, 0.02)
	var normal := Vector3(0, sin(0.6), cos(0.6))
	var head := Vector3(0, 0.55, -0.1)
	var parts := [
		ShapeKit.part("body", ShapeKit.sphere(0.27, -1.0, 28), ShapeKit.at(belly)),
		ShapeKit.part("body", ShapeKit.sphere(0.15, -1.0, 24), ShapeKit.at(head)),
		ShapeKit.part("base", ShapeKit.torus(0.11, 0.17, 24, 8), ShapeKit.at(head + Vector3(0, -0.12, 0.01), Basis(Vector3.RIGHT, 0.2)), 0.015),
		ShapeKit.part("base", ShapeKit.box(Vector3(0.06, 0.15, 0.03), 0.02, 0.008), ShapeKit.at(head + Vector3(0.14, -0.2, 0.06), Basis(Vector3.BACK, 0.3)), 0.012),
		ShapeKit.part("ink", ShapeKit.cylinder(0.14, 0.14, 0.025, 20), ShapeKit.at(head + Vector3(0, 0.13, -0.01)), 0.012),
		ShapeKit.part("ink", ShapeKit.cylinder(0.095, 0.1, 0.12, 20), ShapeKit.at(head + Vector3(0, 0.2, -0.01)), 0.015),
		ShapeKit.part("base", ShapeKit.cylinder(0.102, 0.102, 0.03, 20), ShapeKit.at(head + Vector3(0, 0.16, -0.01)), 0.0),
		ShapeKit.part("carrot", ShapeKit.cone(0.03, 0.12, 8), ShapeKit.at(head + Vector3(0, -0.01, 0.2), Basis(Vector3.RIGHT, PI / 2.0)), 0.01),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(ShapeKit.part("ink", ShapeKit.sphere(0.022, -1.0, 8), ShapeKit.at(head + Vector3(side * 0.06, 0.05, 0.135)), 0.0))
	return {
		"parts": parts,
		"face": Transform3D(Basis(Vector3.RIGHT, -0.6).scaled(Vector3.ONE * 0.46), belly + normal * 0.272),
		"back": _back(ShapeKit.at(belly + Vector3(0, 0.03, -0.27)) * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3.ZERO), 0.24),
		"pick": [Vector3(0.62, 0.86, 0.62), Vector3(0, 0.43, 0)],
	}


static func _red_envelope() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.07, 0.03))
	var center := pivot * ShapeKit.at(Vector3(0, 0.36, 0))
	return {
		"parts": [
			_stand(0.58, 0.36),
			ShapeKit.part("body", ShapeKit.box(Vector3(0.56, 0.7, 0.06), 0.04, 0.015), center),
			ShapeKit.part("base", ShapeKit.prism(PackedVector2Array([Vector2(-0.27, 0.34), Vector2(0.27, 0.34), Vector2(0, 0.12)]), 0.02, 0.006),
				center * ShapeKit.at(Vector3(0, 0, 0.036)), 0.0),
			ShapeKit.part("gold", ShapeKit.cylinder(0.065, 0.065, 0.02, 20), center * Transform3D(FACING, Vector3(0, 0.135, 0.05)), 0.01),
		],
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.54), Vector3(0, -0.12, 0.034)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0, -0.034)), 0.3),
		"pick": [Vector3(0.62, 0.72, 0.5), Vector3(0, 0.36, 0)],
	}


static func _sun_medallion() -> Dictionary:
	var ray := ShapeKit.prism(PackedVector2Array([Vector2(-0.06, 0.0), Vector2(0.06, 0.0), Vector2(0.0, 0.17)]), 0.04, 0.012)
	var small := ShapeKit.prism(PackedVector2Array([Vector2(-0.025, 0.0), Vector2(0.025, 0.0), Vector2(0.0, 0.1)]), 0.035, 0.01)
	var parts := [
		ShapeKit.part("base", ShapeKit.cylinder(0.27, 0.28, 0.05, 32), ShapeKit.at(Vector3(0, 0.025, 0))),
		ShapeKit.part("body", ShapeKit.cylinder(0.25, 0.25, 0.07, 36), ShapeKit.at(Vector3(0, 0.075, 0))),
		ShapeKit.part("accent", ShapeKit.torus(0.225, 0.255, 36, 5), ShapeKit.at(Vector3(0, 0.11, 0)), 0.0),
	]
	for i in 8:
		var a := TAU * i / 8.0
		for k: float in [-1.0, 0.0, 1.0]:
			var b := a + k * 0.2
			var out := Vector3(cos(b), 0, sin(b))
			var flat := Basis(Vector3.UP, -(b + PI / 2.0)) * ShapeKit.FLAT
			parts.append(ShapeKit.part("base", ray if k == 0.0 else small, Transform3D(flat, out * 0.235 + Vector3(0, 0.07, 0)), 0.012))
	return {
		"parts": parts,
		"face": _face_up(0.111, 0.6),
		"back": null,
		"pick": [Vector3(0.84, 0.24, 0.84), Vector3(0, 0.12, 0)],
	}


static func _acorn() -> Dictionary:
	var lean := Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(0, 0.03, -0.02))  # Tipped toward its owner.
	var nut := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.02), Vector2(0.22, 0.1), Vector2(0.29, 0.22), Vector2(0.3, 0.32), Vector2(0.28, 0.38)])
	var cap := PackedVector2Array([Vector2(0.3, 0.34), Vector2(0.325, 0.38), Vector2(0.31, 0.44), Vector2(0.24, 0.5), Vector2(0.22, 0.512), Vector2(0.0, 0.516)])
	var parts := [
		ShapeKit.part("body", ShapeKit.lathe(nut, 32), lean),
		ShapeKit.part("base", ShapeKit.lathe(cap, 32), lean),
		ShapeKit.part("base", ShapeKit.cylinder(0.025, 0.035, 0.09, 8), lean * ShapeKit.at(Vector3(0.0, 0.53, -0.25), Basis(Vector3.RIGHT, -0.5)), 0.012),
	]
	for i in 10:
		var a := TAU * i / 10.0
		var normal := Vector3(cos(a) * 0.8, 0.6, sin(a) * 0.8)
		parts.append(ShapeKit.part("accent", ShapeKit.sphere(0.022, 0.014, 8), lean * Transform3D(_on_surface(normal), Vector3(cos(a) * 0.29, 0.455, sin(a) * 0.29)), 0.0))
	return {
		"parts": parts,
		"face": lean * Transform3D(ShapeKit.FLAT.scaled(Vector3.ONE * 0.54), Vector3(0, 0.518, 0)),
		"back": null,
		"pick": [Vector3(0.66, 0.66, 0.66), Vector3(0, 0.33, 0)],
	}


static func _cloud() -> Dictionary:
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0, 0.07, 0.03))
	var squish := Basis().scaled(Vector3(1.0, 1.0, 0.55))
	var parts: Array = [_stand(0.56, 0.34)]
	for puff: Array in [[Vector3(0, 0.37, 0), 0.24], [Vector3(-0.22, 0.28, 0), 0.18], [Vector3(0.23, 0.3, 0), 0.19],
			[Vector3(-0.33, 0.16, 0), 0.11], [Vector3(0.34, 0.17, 0), 0.11], [Vector3(-0.12, 0.14, 0), 0.15], [Vector3(0.13, 0.15, 0), 0.15]]:
		parts.append(ShapeKit.part("body", ShapeKit.sphere(puff[1], -1.0, 20), lean * Transform3D(squish, puff[0])))
	return {
		"parts": parts,
		"face": lean * Transform3D(Basis().scaled(Vector3.ONE * 0.5), Vector3(0, 0.27, 0.142)),
		"back": _back(lean * ShapeKit.at(Vector3(0, 0.3, -0.135)), 0.28),
		"pick": [Vector3(0.84, 0.64, 0.5), Vector3(0, 0.32, 0)],
		"idle": "sway",
	}


static func _star_charm() -> Dictionary:
	var pivot := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.07, 0.03))
	var center := pivot * ShapeKit.at(Vector3(0, 0.39, 0))
	var twinkle := ShapeKit.prism(InsigniaFactory.star_polygon(4, 0.07, 0.022), 0.025, 0.008)
	return {
		"parts": [
			ShapeKit.part("base", ShapeKit.cylinder(0.2, 0.24, 0.07, 28), ShapeKit.at(Vector3(0, 0.035, 0))),
			ShapeKit.part("body", ShapeKit.prism(InsigniaFactory.star_polygon(5, 0.41, 0.235), 0.16, 0.05, true), center),
			ShapeKit.part("accent", twinkle, center * ShapeKit.at(Vector3(-0.38, 0.22, 0.0)), 0.01),
			ShapeKit.part("accent", twinkle, center * ShapeKit.at(Vector3(0.39, 0.25, 0.0), Basis(Vector3.BACK, 0.4)), 0.01),
			ShapeKit.part("accent", twinkle, center * Transform3D(Basis().scaled(Vector3.ONE * 0.7), Vector3(0.33, -0.12, 0.0)), 0.01),
		],
		"face": center * Transform3D(Basis().scaled(Vector3.ONE * 0.52), Vector3(0, -0.015, 0.082)),
		"back": _back(center * ShapeKit.at(Vector3(0, 0, -0.082)), 0.28),
		"pick": [Vector3(0.84, 0.8, 0.52), Vector3(0, 0.4, 0)],
		"idle": "sway",
	}


static func _guitar_pick() -> Dictionary:
	var pick := PackedVector2Array()
	for i in 16:
		var a := lerpf(deg_to_rad(12.0), deg_to_rad(168.0), i / 15.0)
		pick.append(Vector2(cos(a) * 0.37, 0.02 + sin(a) * 0.3))
	for i in 7:
		var a := lerpf(deg_to_rad(215.0), deg_to_rad(325.0), i / 6.0)
		pick.append(Vector2(cos(a) * 0.08, -0.3 + sin(a) * 0.06))
	return {
		"parts": [
			ShapeKit.part("base", ShapeKit.prism(InsigniaFactory.offset(pick, 0.03), 0.05, 0.015, true), ShapeKit.at(Vector3(0, 0.025, 0), ShapeKit.FLAT)),
			ShapeKit.part("body", ShapeKit.prism(pick, 0.07, 0.025, true), ShapeKit.at(Vector3(0, 0.07, 0), ShapeKit.FLAT)),
		],
		"face": Transform3D(ShapeKit.FLAT.scaled(Vector3.ONE * 0.66), Vector3(0, 0.106, -0.05)),
		"back": null,
		"pick": [Vector3(0.84, 0.24, 0.84), Vector3(0, 0.12, 0)],
	}


static func _bezier(a: Vector2, control: Vector2, b: Vector2, t: float) -> Vector2:
	return a.lerp(control, t).lerp(control.lerp(b, t), t)


# --- Shape-owned materials ---------------------------------------------------------------------

static func _solid(key: String, color: Color, shine: float, glow := Color(0, 0, 0, 0), energy := 0.0) -> Material:
	if not _materials.has(key):
		var m := CosmeticLibrary.toon(color, shine)
		if glow.a > 0.0:
			m.emission_enabled = true
			m.emission = glow
			m.emission_energy_multiplier = energy
		_materials[key] = m
	return _materials[key]


## Cut gem: the skin's body colour with a hard glint and rim so each facet reads.
static func _gem_material(skin: String, side: String) -> Material:
	var key := "gem/%s/%s" % [skin, side]
	if not _materials.has(key):
		var colors: Dictionary = CosmeticLibrary.piece_skin(skin)[side]
		var m := CosmeticLibrary.toon(colors["body"], 1.0)
		m.rim = 0.5
		var glow: Variant = colors.get("glow")
		if glow is Color:
			m.emission_enabled = true
			m.emission = glow
			m.emission_energy_multiplier = 0.5
		_materials[key] = m
	return _materials[key]


## Lantern paper: the skin's body colour, lit from inside.
static func _paper_material(skin: String, side: String) -> Material:
	var key := "paper/%s/%s" % [skin, side]
	if not _materials.has(key):
		var colors: Dictionary = CosmeticLibrary.piece_skin(skin)[side]
		var body: Color = colors["body"]
		var m := CosmeticLibrary.toon(body, 0.2)
		m.emission_enabled = true
		m.emission = body.lerp(Color("ffd27a"), 0.35)
		m.emission_energy_multiplier = 0.45
		_materials[key] = m
	return _materials[key]


## Translucent amber crystal with an ink rim (fresnel), a hot core and a toon glint.
static func _orb_material() -> Material:
	if not _materials.has("orb"):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon;

uniform vec3 core_color : source_color;
uniform vec3 edge_color : source_color;
uniform vec3 ink : source_color;
uniform float opacity = 0.58;

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 base = mix(core_color, edge_color, smoothstep(0.05, 0.6, rim));
	float outline = smoothstep(0.66, 0.72, rim);
	ALBEDO = mix(base, ink, outline);
	EMISSION = base * 0.42 * (1.0 - outline);
	ALPHA = mix(opacity, 1.0, max(outline, smoothstep(0.35, 0.66, rim) * 0.55));
	ROUGHNESS = 0.12;
	SPECULAR = 0.9;
}
"""
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("core_color", ORB_CORE)
		m.set_shader_parameter("edge_color", ORB_AMBER)
		m.set_shader_parameter("ink", CosmeticLibrary.INK)
		_materials["orb"] = m
	return _materials["orb"]
