class_name PieceIcons
extends RefCounted
## Rank icon packs shown on piece faces (and usable in UI). Each pack is one JSON bundle of SVG
## sources, assets/icons/packs/<pack>.json = {"G5": "<svg…>", …, "UNKNOWN": "<svg…>"}, built by
## tools/icons (generate_piece_badges.js for classic, generate_icon_packs.js and more_icon_packs.js for
## the rest, then bundle_icons.js). Every pack keeps gameplay readable: the medallion colour/shape tells the rank
## group and the number of marks counts the rank.
##
## Sharpness: icons are rasterised at runtime straight from vector at BASE px and every mip level
## is Lanczos-filtered from the level above (not box-filtered), and the art itself uses bold ink
## outlines and chunky marks, so pieces stay crisp at every camera distance.
## Memory: BASE 512 RGBA8 + mips ≈ 1.4 MB per icon, so a match (2 packs × 16 icons) ≈ 45 MB.
## Download: all 41 packs together are ~3.4 MB of SVG text (much less compressed) instead of hundreds
## of textures, and a match rasterises only the two packs in use.

const UNKNOWN := "UNKNOWN"  ## The "?" badge for a piece whose rank the viewer doesn't know.
const DEFAULT_PACK := "classic"
const BASE := 512
const SVG_SIZE := 512.0  ## Width the bundled SVGs declare.

## Shop catalogue: slug -> {name, rarity, desc, swatch}.
const PACKS := {
	"classic": {"name": "Classic Enamel", "rarity": "common", "collection": "classics", "desc": "Gold stars, suns, pips and chevrons on enamel medallions.",
		"swatch": [Color("5470e0"), Color("ec5a72"), Color("41aee6"), Color("ffc93c")]},
	"sports": {"name": "Sports Day", "rarity": "common", "collection": "toys_fun", "desc": "Trophies, medals and footballs; a whistle spy and a chequered flag.",
		"swatch": [Color("2f8a4a"), Color("2f5fb0"), Color("e86a2a"), Color("ffc93c")]},
	"knights": {"name": "Medieval Knights", "rarity": "rare", "collection": "fantasy_kingdom", "desc": "Heraldic shields with crowns, towers, swords and chevrons.",
		"swatch": [Color("7b4fd0"), Color("d1394a"), Color("3a7fe0"), Color("ffc93c")]},
	"neon": {"name": "Neon Glyphs", "rarity": "rare", "collection": "cyber_neon", "desc": "Minimal glowing glyphs on dark tiles.",
		"swatch": [Color("120e24"), Color("ffd23f"), Color("ff3fb4"), Color("22e3ff")]},
	"candy": {"name": "Candy Land", "rarity": "rare", "collection": "cute_candy", "desc": "Hearts, donuts, candy corn and candy-cane stripes.",
		"swatch": [Color("ff8ec0"), Color("7de8c8"), Color("9dbcff"), Color("ffe68a")]},
	"ocean": {"name": "Deep Sea", "rarity": "rare", "collection": "ocean_water", "desc": "Starfish, seashells, fish and waves in bubbly medallions.",
		"swatch": [Color("ff8a65"), Color("3fc5c0"), Color("4c86e6"), Color("5cbf7e")]},
	"safari": {"name": "Wild Safari", "rarity": "rare", "collection": "nature_garden", "desc": "Paw prints, leaves, feathers and claw marks on rope-rimmed badges.",
		"swatch": [Color("f6c25a"), Color("86c95a"), Color("e07a48"), Color("b89a72")]},
	"wildwest": {"name": "Wild West", "rarity": "rare", "collection": "wild_west", "desc": "Sheriff stars, horseshoes and cacti on stitched leather; a cowboy-hat spy.",
		"swatch": [Color("d9a24a"), Color("c2553a"), Color("6aa84f"), Color("8a6a4a")]},
	"vikings": {"name": "Vikings", "rarity": "rare", "collection": "norse_vikings", "desc": "Horned helmets, war hammers and round shields on planked wood; a raven spy.",
		"swatch": [Color("8a6a46"), Color("b8323a"), Color("2f6a9a"), Color("a9b4c8")]},
	"halloween": {"name": "Halloween Monsters", "rarity": "rare", "collection": "spooky", "desc": "Jack-o'-lanterns, bats, ghosts and bones; a dangling spider spy.",
		"swatch": [Color("5a3f86"), Color("ff9a2e"), Color("3fae6a"), Color("ffe48a")]},
	"dinos": {"name": "Dino Park", "rarity": "rare", "collection": "toys_fun", "desc": "Fossil footprints, dino eggs, teeth and bones on rough stone; a raptor spy.",
		"swatch": [Color("f2b84b"), Color("7ab85a"), Color("d9734a"), Color("a89a7a")]},
	"music": {"name": "Rock Stars", "rarity": "rare", "collection": "concert_stage", "desc": "Vinyl records with notes, guitars, drums and EQ bars; headphones and a mic.",
		"swatch": [Color("ff4f8b"), Color("ffcf3f"), Color("3d8bff"), Color("27c98f")]},
	"samurai": {"name": "Samurai & Ninja", "rarity": "epic", "collection": "samurai_ronin", "desc": "Lacquered mon crests with sakura, fans, diamonds and a shuriken spy.",
		"swatch": [Color("e2463c"), Color("3e5bb0"), Color("3e9a72"), Color("ffc93c")]},
	"space": {"name": "Space Fleet", "rarity": "epic", "collection": "space_opera", "desc": "Hex insignia with twinkle stars, ringed planets and delta wings.",
		"swatch": [Color("6c4ff0"), Color("e0476a"), Color("2bb3c0"), Color("3fe0ff")]},
	"pirates": {"name": "Pirate Crew", "rarity": "epic", "collection": "treasure_seas", "desc": "Gold doubloons with skulls, anchors, cutlasses and a spyglass.",
		"swatch": [Color("4a4a56"), Color("3a62b0"), Color("b23a4a"), Color("ffc93c")]},
	"fantasy": {"name": "Dragons & Wizards", "rarity": "epic", "collection": "fantasy_kingdom", "desc": "Starry medallions with gems, potions and wizard hats; a dragon flag.",
		"swatch": [Color("9b5cf0"), Color("3ec98a"), Color("4a8cf0"), Color("bfefff")]},
	"mecha": {"name": "Robots & Mecha", "rarity": "epic", "collection": "giant_robots", "desc": "Gear-edged plates with cogs, microchips, hex nuts and batteries.",
		"swatch": [Color("ffb03a"), Color("5f7fa8"), Color("38c9a0"), Color("8f97a8")]},
	"egypt": {"name": "Ancient Egypt", "rarity": "epic", "collection": "ancient_egypt", "desc": "Ankhs, scarabs and pyramids in lapis and gold; a jackal-headed spy.",
		"swatch": [Color("2f6fd0"), Color("2ea38f"), Color("d2603a"), Color("ffc93c")]},
	"zodiac": {"name": "Mystic Zodiac", "rarity": "epic", "collection": "magical_sparkle", "desc": "Moons, comets and hourglasses under the stars; a crystal-ball spy.",
		"swatch": [Color("3a3a8a"), Color("8a3ac8"), Color("2a8ab0"), Color("ffc93c")]},
	"heroes": {"name": "Super Squad", "rarity": "epic", "collection": "comic_hero", "desc": "Comic bursts with lightning bolts, fists and rockets; a masked spy.",
		"swatch": [Color("2f5fe0"), Color("e8323a"), Color("ffcf3f"), Color("27c98f")]},
	# Second set, drawn from scratch (tools/icons/more_icon_packs.js).
	"pinoy": {"name": "Buhay Pinoy", "rarity": "epic", "collection": "pinoy_life", "desc": "Sampaguita, salakot hats and mangoes on banig-woven medals; a jeepney spy and a banderitas flag.",
		"swatch": [Color("e8344e"), Color("2fae6a"), Color("3d6bd6"), Color("ffcf3f")]},
	"pasko": {"name": "Pasko Parol", "rarity": "epic", "season": "christmas", "desc": "Parol stars, Christmas trees and gifts in a holly wreath; a Santa-hat spy and a stocking flag.",
		"swatch": [Color("2f4fae"), Color("2f8f4e"), Color("e8344e"), Color("ffd23f")]},
	"chess": {"name": "Grandmaster", "rarity": "rare", "collection": "classics", "desc": "Ivory queens, bishops and rooks on checkered rims; a knight spy and a king for the flag.",
		"swatch": [Color("7b4fd0"), Color("d1394a"), Color("3a7fe0"), Color("f6eedc")]},
	"cards": {"name": "Card Sharp", "rarity": "rare", "collection": "royal_gold", "desc": "Spades, hearts and clubs on playing cards; a jester spy and a winning hand for the flag.",
		"swatch": [Color("3a3a4e"), Color("e8344e"), Color("2fae6a"), Color("fffdf6")]},
	"bugs": {"name": "Garden Bugs", "rarity": "rare", "collection": "nature_garden", "desc": "Ladybugs, bees and butterflies on petal-rimmed badges; a snail spy and a sunflower flag.",
		"swatch": [Color("3fae6a"), Color("4fb3ff"), Color("9b5cf0"), Color("ffd6ea")]},
	"weather": {"name": "Wild Weather", "rarity": "rare", "collection": "sky_weather", "desc": "Suns, storm clouds and raindrops in a ring of clouds; a twister spy and a windsock flag.",
		"swatch": [Color("e8541c"), Color("4f8fe6"), Color("7f6ad6"), Color("ffffff")]},
	"pixel": {"name": "8-Bit Quest", "rarity": "rare", "collection": "arcade_8bit", "desc": "Pixel stars, hearts and coins, and a health bar for the ranks; a bomb spy and a checkpoint flag.",
		"swatch": [Color("7b4fd0"), Color("2bb3c0"), Color("3d6bd6"), Color("ffd23f")]},
	"retro": {"name": "Retro Sunset", "rarity": "epic", "collection": "synthwave", "desc": "Striped sunsets, palm trees and cassettes over a neon grid; an aviator spy and a roller-skate flag.",
		"swatch": [Color("ffb020"), Color("ff4fa8"), Color("3ad6ff"), Color("2a0e48")]},
	"steam": {"name": "Clockwork", "rarity": "legendary", "collection": "steampunk", "desc": "Pocket watches, goggled top hats and brass keys on riveted brass; a monocle spy and an airship flag.",
		"swatch": [Color("3a6a8a"), Color("a8323a"), Color("3a7a4a"), Color("c8942a")]},
	"olympus": {"name": "Olympus", "rarity": "epic", "collection": "greek_gods", "desc": "Laurel wreaths, marble columns and amphorae ringed in gold; an owl spy and a lyre flag.",
		"swatch": [Color("3a62b0"), Color("d2603a"), Color("2ea38f"), Color("d4a017")]},
	"outbreak": {"name": "Outbreak", "rarity": "rare", "collection": "zombie_outbreak", "desc": "Brains, hazard signs and eyeballs under dripping slime; a hand-from-the-grave spy and a warning flag.",
		"swatch": [Color("6a9a2a"), Color("ffd23f"), Color("4a6aa8"), Color("8adc3a")]},
	"pets": {"name": "Pet Pals", "rarity": "common", "collection": "cute_candy", "desc": "Cats, puppies and bunnies on paw-print badges; a mouse spy and a paw pennant.",
		"swatch": [Color("ff9ec7"), Color("9dbcff"), Color("ffcf3f"), Color("3fc5a0")]},
	"frost": {"name": "Ice Age", "rarity": "rare", "collection": "ice_snow", "desc": "Snowflakes, snowmen and mittens under caps of snow; a penguin spy and an igloo flag.",
		"swatch": [Color("4fb3ff"), Color("8a6ad6"), Color("2fae9a"), Color("ffffff")]},
	"volcano": {"name": "Volcano Island", "rarity": "rare", "collection": "lava_fire", "desc": "Flames, volcanoes and obsidian on cracked lava rock; a fire-salamander spy and a torch flag.",
		"swatch": [Color("2bb3c0"), Color("3fae6a"), Color("ff9a3a"), Color("3a3030")]},
	"hearts": {"name": "Sweethearts", "rarity": "rare", "season": "valentines", "desc": "Roses, love letters and arrow-struck hearts on lace; a chocolate-box spy and a heart-balloon flag.",
		"swatch": [Color("ff8ec0"), Color("e8344e"), Color("9b5cf0"), Color("ffffff")]},
	"lunar": {"name": "Lucky Lanterns", "rarity": "epic", "season": "lunar_new_year", "desc": "Lucky coins, red lanterns and gold ingots on studded medals; a red-envelope spy and a mandarin flag.",
		"swatch": [Color("d62828"), Color("ffb020"), Color("2fae6a"), Color("ffcf3f")]},
	"harvest": {"name": "Harvest Time", "rarity": "common", "season": "thanksgiving", "desc": "Maple leaves, acorns and apples in a wicker rim; a scarecrow-hat spy and a corn flag.",
		"swatch": [Color("3a7a9a"), Color("8a3a7a"), Color("5a8a3a"), Color("ff6a2a")]},
	"fruit": {"name": "Fruit Basket", "rarity": "common", "season": "summer", "desc": "Strawberries, orange slices and cherries on citrus medals; a pineapple spy in shades and a watermelon flag.",
		"swatch": [Color("5cbf4a"), Color("4f8fe6"), Color("ffd23f"), Color("e8344e")]},
	"toys": {"name": "Toy Chest", "rarity": "common", "collection": "toys_fun", "desc": "Rubber ducks, spinning tops and yo-yos on toy blocks; a jack-in-the-box spy and a kite flag.",
		"swatch": [Color("ff4f5a"), Color("ffcf3f"), Color("2bb3c0"), Color("8a6ad6")]},
	"street": {"name": "Street Art", "rarity": "rare", "collection": "street_graffiti", "desc": "Spray cans, sneakers and dripping star tags on splattered stickers; a masked spy and a boombox flag.",
		"swatch": [Color("7b4fd0"), Color("e86a2a"), Color("e8344e"), Color("7cff4f")]},
	"crown": {"name": "Crown Jewels", "rarity": "legendary", "collection": "royal_gold", "desc": "Jewelled crowns, royal orbs and signet rings on gem-set gold; a masquerade spy and a royal banner.",
		"swatch": [Color("7b2fd0"), Color("c8203a"), Color("1f6fd0"), Color("ffcf3f")]},
}

static var _bundles: Dictionary = {}    # pack -> {RANK: svg text}
static var _textures: Dictionary = {}   # "pack/RANK" -> ImageTexture
static var _materials: Dictionary = {}  # "pack/RANK" -> StandardMaterial3D
static var _quad: QuadMesh


## `pack` if it exists, otherwise the classic pack.
static func pack_or_default(pack: String) -> String:
	return pack if PACKS.has(pack) else DEFAULT_PACK


## The badge for a rank code (G5 … FLG, or UNKNOWN) in `pack`; null for anything else.
static func icon_texture(rank: String, pack := DEFAULT_PACK) -> Texture2D:
	if not Ranks.INFO.has(rank) and rank != UNKNOWN:
		return null
	var p := pack_or_default(pack)
	var key := "%s/%s" % [p, rank]
	if not _textures.has(key):
		_textures[key] = _rasterise(_svg(p, rank))
	return _textures[key]


## Badge for `rank`, falling back to the pack's "?" badge when the rank is hidden ("").
static func badge_or_mystery(rank: String, pack := DEFAULT_PACK) -> Texture2D:
	return icon_texture(rank if Ranks.INFO.has(rank) else UNKNOWN, pack)


## Unshaded so the art keeps its colours under any light; alpha-blended for the round edge.
static func face_material(rank: String, pack := DEFAULT_PACK) -> StandardMaterial3D:
	var key := "%s/%s" % [pack_or_default(pack), rank]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = icon_texture(rank, pack)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.render_priority = 1  # After see-through (holo) piece bodies.
		_materials[key] = m
	return _materials[key]


## Coroutine: rasterises a whole pack one icon per frame so a match or shop preview doesn't
## stall (useful on single-threaded web builds). Optional; icon_texture() works without it.
static func warm_pack(pack: String) -> void:
	var p := pack_or_default(pack)
	var tree := Engine.get_main_loop() as SceneTree
	for rank: String in Ranks.INFO.keys() + [UNKNOWN]:
		if not _textures.has("%s/%s" % [p, rank]):
			icon_texture(rank, p)
			if tree:
				await tree.process_frame


## Frees a pack's textures (e.g. after leaving the shop) to keep texture memory down.
static func release_pack(pack: String) -> void:
	var prefix := pack_or_default(pack) + "/"
	for cache: Dictionary in [_textures, _materials]:
		for key: String in cache.keys():
			if key.begins_with(prefix):
				cache.erase(key)


## A unit quad facing +Z, shared by every piece face.
static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	return _quad


static func _svg(pack: String, rank: String) -> String:
	if not _bundles.has(pack):
		var res: Variant = load("res://assets/icons/packs/%s.json" % pack)
		_bundles[pack] = res.data if res is JSON and res.data is Dictionary else {}
		if (_bundles[pack] as Dictionary).is_empty():
			push_error("PieceIcons: missing or empty icon bundle for pack '%s'" % pack)
	return str(_bundles[pack].get(rank, ""))


## SVG -> BASE px raster (ThorVG's analytic anti-aliasing) -> a mip chain where each level is
## Lanczos-filtered from the one above. Box-filtered mips (the default) are what made icons look
## soft on distant pieces; Lanczos keeps edges and the rank marks crisp. ~8 ms per icon on desktop.
static func _rasterise(svg: String) -> ImageTexture:
	var level := Image.new()
	if svg == "" or level.load_svg_from_string(svg, BASE / SVG_SIZE) != OK:
		level = Image.create_empty(BASE, BASE, false, Image.FORMAT_RGBA8)
	level.convert(Image.FORMAT_RGBA8)
	if level.get_width() != BASE or level.get_height() != BASE:
		level.resize(BASE, BASE, Image.INTERPOLATE_LANCZOS)
	var data := level.get_data()
	var size := BASE >> 1
	while size >= 1:
		level = level.duplicate() as Image
		level.resize(size, size, Image.INTERPOLATE_LANCZOS)
		data.append_array(level.get_data())
		size >>= 1
	return ImageTexture.create_from_image(Image.create_from_data(BASE, BASE, true, Image.FORMAT_RGBA8, data))
