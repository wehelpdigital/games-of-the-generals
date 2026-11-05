class_name CosmeticCatalog
extends RefCounted
## Every cosmetic category the shop sells, and where each category's items are defined. Each item
## is {name, rarity, swatch: [Color], desc?}. Item lists are read from their owning libraries at
## runtime, so each library stays the single source of truth for its own items.

const CATEGORIES := [
	{"key": "ui_theme", "label": "Interface", "blurb": "The look of the whole game outside the board: menus, buttons, cards, fonts and colours. Only you see it."},
	{"key": "arena", "label": "Arenas", "blurb": "The world around the board. Opponents still on the default arena see yours too."},
	{"key": "board", "label": "Boards", "blurb": "The board itself. Opponents still on the default board see yours too."},
	{"key": "territory", "label": "Territory", "blurb": "How your half of the board looks. Your opponent sees it too."},
	{"key": "chip", "label": "Chips", "blurb": "The material and colours of your pieces."},
	{"key": "shape", "label": "Chip Shapes", "blurb": "The shape of your pieces: orbs, coins, dice and more. Your opponent sees it too."},
	{"key": "icons", "label": "Icon packs", "blurb": "The rank symbols on your pieces."},
	{"key": "aura", "label": "Auras", "blurb": "An effect around your pieces. Your opponent sees it too."},
	{"key": "glow", "label": "Board glow", "blurb": "A glow along your half of the board. Your opponent sees it too."},
	{"key": "move", "label": "Move Styles", "blurb": "How your pieces travel: hop, slide, flip, teleport and more. Your opponent sees it too."},
	{"key": "trail", "label": "Move trails", "blurb": "Left behind when your pieces move."},
	{"key": "kill", "label": "Kill effects", "blurb": "Plays when one of your pieces wins a clash. The action ones are performed by your winning chip."},
	{"key": "entrance", "label": "Deploy Entrances", "blurb": "How your army arrives when a match starts: dropping in, parachuting, beaming down and more. Your opponent sees it too."},
	{"key": "finale", "label": "Victory Finales", "blurb": "The celebration on your half when you win: fireworks, confetti, a trophy and more. Both players see it."},
	{"key": "clip", "label": "Battle Clips", "blurb": "The VS clip when your piece wins a clash: your badge blasts, zaps or bonks the loser's. Both players see it."},
	{"key": "ambience", "label": "Ambience", "blurb": "Animated scenery over your half of the board: weather, sky shows, creatures and little people. Your opponent sees it too."},
	{"key": "topper", "label": "Toppers", "blurb": "Up to nine toys, plants or flags along the rims of your half of the board. Your opponent sees them too."},
	{"key": "decor", "label": "Table Decors", "blurb": "Things you set out on the table around your side: lamps, mugs, books, plants, toys and more. Place them in My Board. Your opponent sees them too."},
	{"key": "taunt", "label": "Taunts", "blurb": "Throw these at your opponent's side during a match. Tap Throw! to try one."},
]

## Category key -> [script path, constant name], or [script path, constant name, static method] when the
## library builds some items at runtime (the method returns them all).
const SOURCES := {
	"ui_theme": ["res://core/ui_themes/UiThemes.gd", "THEMES"],
	"arena": ["res://core/cosmetics/ArenaLibrary.gd", "ARENAS"],
	"board": ["res://core/CosmeticLibrary.gd", "BOARD_THEMES"],
	"territory": ["res://core/CosmeticLibrary.gd", "TERRITORIES"],
	"chip": ["res://core/CosmeticLibrary.gd", "PIECE_SKINS"],
	"shape": ["res://core/cosmetics/ChipShapes.gd", "STYLES"],
	"icons": ["res://core/PieceIcons.gd", "PACKS"],
	"aura": ["res://core/cosmetics/AuraFX.gd", "STYLES"],
	"glow": ["res://core/cosmetics/BoardGlowFX.gd", "STYLES"],
	"move": ["res://core/cosmetics/MoveStyles.gd", "STYLES"],
	"trail": ["res://core/cosmetics/TrailFX.gd", "STYLES"],
	"kill": ["res://core/cosmetics/KillFX.gd", "STYLES"],
	"clip": ["res://core/cosmetics/ClipStyles.gd", "STYLES"],
	"finale": ["res://core/cosmetics/FinaleFX.gd", "STYLES"],
	"entrance": ["res://core/cosmetics/EntranceStyles.gd", "STYLES"],
	"ambience": ["res://core/cosmetics/AmbienceFX.gd", "STYLES"],
	"topper": ["res://core/cosmetics/ToppersLibrary.gd", "STYLES", "styles"],
	"decor": ["res://core/cosmetics/DecorLibrary.gd", "STYLES"],
	"taunt": ["res://core/cosmetics/TauntFX.gd", "STYLES"],
}

const RARITY_ORDER := {"common": 0, "rare": 1, "epic": 2, "legendary": 3}

## Real-money prices in US cents, by quality: the basic items are free (is_free()); the rest cost
## $1 to $5 by rarity, and the standout legendaries of the showpiece categories (whole-board looks:
## arenas, boards, chips, ambience, finales, entrances, interface themes) cost PREMIUM_CENTS. An
## item may carry its own "price_cents". This is the one source of truth: tests/ShopShots.gd
## --catalog exports it to the server (docs/cosmetics_catalog.json), whose admins can override a
## price; Loadout.price_cents() reads the server's. Cosmetics are never sold for credits.
const RARITY_CENTS := {"common": 100, "rare": 200, "epic": 300, "legendary": 400}
const PREMIUM_CENTS := 500
const PREMIUM_CATEGORIES := ["arena", "board", "chip", "ambience", "finale", "entrance", "ui_theme"]
const MIN_CENTS := 100
const MAX_CENTS := 500
## Free starter items every player owns besides the defaults (Loadout.DEFAULTS); the server's
## config('admin.default_items') lists the same. The Philippine Flag is free for everyone: the
## Philippine flag may not be sold on merchandise (RA 8491).
const STARTER := {"taunt": ["cream_pie", "egg", "banana_peel"], "topper": ["topper_flag_philippines"]}

static var _cache: Dictionary = {}
static var _sorted: Dictionary = {}  # category -> its slugs in display order (slugs() is called a lot).
static var _seasons: Dictionary = {}  # holiday -> its [category, slug] pairs (of_season()).


## slug -> item info for a category (empty if the library isn't there).
static func items(category: String) -> Dictionary:
	if _cache.has(category):
		return _cache[category]
	var found: Dictionary = {}
	var source: Array = SOURCES.get(category, [])
	if source.size() >= 2 and ResourceLoader.exists(source[0]):
		var script: Script = load(source[0])
		var value: Variant = script.call(source[2]) if source.size() > 2 else script.get_script_constant_map().get(source[1])
		if value is Dictionary:
			found = value
	_cache[category] = found
	return found


## Slugs ordered for display: cheapest rarity first, then by name.
static func slugs(category: String) -> Array:
	if not _sorted.has(category):
		var all := items(category)
		var keys: Array = all.keys()
		keys.sort_custom(func(a: String, b: String) -> bool:
			var ra: int = RARITY_ORDER.get(str(all[a].get("rarity", "common")), 0)
			var rb: int = RARITY_ORDER.get(str(all[b].get("rarity", "common")), 0)
			return ra < rb if ra != rb else str(all[a].get("name", a)) < str(all[b].get("name", b)))
		_sorted[category] = keys
	return (_sorted[category] as Array).duplicate()


## A holiday's items as [category, slug] pairs, whether on sale or not. Worked out once: the shop's
## front page asks about every holiday.
static func of_season(occasion: String) -> Array:
	if _seasons.is_empty():
		for entry: Dictionary in CATEGORIES:
			var category: String = entry["key"]
			for slug: String in slugs(category):
				var season := season_of(category, slug)
				if season != "":
					if not _seasons.has(season):
						_seasons[season] = []
					(_seasons[season] as Array).append([category, slug])
		_seasons[""] = []  # Worked out, even with no holiday items at all.
	return _seasons.get(occasion, [])


static func info(category: String, slug: String) -> Dictionary:
	return items(category).get(slug, {})


## Some items name the cosmetics they look best with ("pair": {"chip": "pieces_..."}, e.g. pumpkin
## shapes with the jack-o'-lantern skin). Previews and shop pictures wear the pair wherever the look
## still has that category's default, so the item shows the way it was designed.
static func dress_with_pair(look: Dictionary, category: String, slug: String) -> Dictionary:
	var pair: Variant = info(category, slug).get("pair")
	if pair is Dictionary:
		for key: String in pair:
			if look.get(key) == Loadout.DEFAULTS.get(key):
				look[key] = pair[key]
	return look


## The occasion an item belongs to (Seasons.OCCASIONS), or "" for the all-year catalogue.
static func season_of(category: String, slug: String) -> String:
	return str(info(category, slug).get("season", ""))


## The shop theme an item belongs to (Collections): its "collection", else its holiday, else
## "classics".
static func collection_of(category: String, slug: String) -> String:
	var item := info(category, slug)
	for key: String in ["collection", "season"]:
		if str(item.get(key, "")) != "":
			return str(item[key])
	return "classics"


## The basic items: each category's default and the starter items. Free and owned by everyone.
static func is_free(category: String, slug: String) -> bool:
	return slug == Loadout.DEFAULTS.get(category) or (STARTER.get(category, []) as Array).has(slug)


## Items no longer sold ("retired": true, e.g. the country flags with religious writing): the shop
## hides them and the server refuses orders, but players who own one keep it and can still use it.
static func is_retired(category: String, slug: String) -> bool:
	return bool(info(category, slug).get("retired", false))


## The catalogue price in US cents (0 for the basic items). See RARITY_CENTS.
static func price_cents(category: String, slug: String) -> int:
	if is_free(category, slug):
		return 0
	var item := info(category, slug)
	if item.has("price_cents"):
		return clampi(int(item["price_cents"]), MIN_CENTS, MAX_CENTS)
	var rarity := str(item.get("rarity", "common"))
	if rarity == "legendary" and category in PREMIUM_CATEGORIES:
		return PREMIUM_CENTS
	return int(RARITY_CENTS.get(rarity, RARITY_CENTS["common"]))


## "$3.00" for 300 cents.
static func usd(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]


static func label(category: String) -> String:
	for c: Dictionary in CATEGORIES:
		if c["key"] == category:
			return c["label"]
	return category.capitalize()


static func count() -> int:
	var total := 0
	for c: Dictionary in CATEGORIES:
		total += items(c["key"]).size()
	return total
