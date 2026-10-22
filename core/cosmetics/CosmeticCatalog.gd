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

static var _cache: Dictionary = {}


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
	var all := items(category)
	var keys: Array = all.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = RARITY_ORDER.get(str(all[a].get("rarity", "common")), 0)
		var rb: int = RARITY_ORDER.get(str(all[b].get("rarity", "common")), 0)
		return ra < rb if ra != rb else str(all[a].get("name", a)) < str(all[b].get("name", b)))
	return keys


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
