class_name WorldCultures
extends RefCounted
## World Cultures: a family of shop themes, one per country, each a whole look drawn from the
## country's architecture, nature, patterns, food, toys and festivals. Every design is generic and
## our own: no flags, landmarks or named buildings, brands, team marks, people or religious figures.
##
## A country is a Collections entry ("world_<country>", shown on the shop's World Cultures shelf)
## whose items carry "collection": "world_<country>" in their own libraries, as every shop item does:
##   - an interface theme (UiThemes; Settings shows it in the "World" group) with its own OFL font,
##   - an arena (ArenaLibrary entry; WorldArenas builds its world),
##   - a board and a territory (CosmeticLibrary, painted with LookPatterns motifs) and chip skins,
##   - toppers (ToppersLibrary) and table decors (DecorLibrary),
##   - an ambience (AmbienceFX), a taunt (TauntFX) and a victory finale (FinaleFX),
##   - a Featured Board (FeaturedBoards) that wears the whole look.
## tests/WorldCulturesTest checks that every country here has all of that.
##
## Adding a country: add its entry here and in Collections.LIST, give it an interface theme, add its
## items to each library tagged with the collection (an arena recipe in WorldArenas), add its
## Featured Board, then run WorldCulturesTest, bake the shop pictures and render WorldCultureShots.

## collection slug -> {country, ui_theme, arena, featured}
const COUNTRIES := {
	"world_japan": {"country": "Japan", "ui_theme": "shrine_vermilion", "arena": "temple_hill", "featured": "fb_world_japan"},
	"world_brazil": {"country": "Brazil", "ui_theme": "carnaval", "arena": "carnaval_coast", "featured": "fb_world_brazil"},
	"world_russia": {"country": "Russia", "ui_theme": "gzhel_winter", "arena": "onion_dome_square", "featured": "fb_world_russia"},
	"world_malaysia": {"country": "Malaysia", "ui_theme": "kampung", "arena": "kampung_river", "featured": "fb_world_malaysia"},
	"world_indonesia": {"country": "Indonesia", "ui_theme": "batik", "arena": "island_gates", "featured": "fb_world_indonesia"},
	"world_india": {"country": "India", "ui_theme": "rangoli", "arena": "palace_courtyard", "featured": "fb_world_india"},
	"world_mexico": {"country": "Mexico", "ui_theme": "talavera", "arena": "hacienda_fiesta", "featured": "fb_world_mexico"},
	"world_korea": {"country": "South Korea", "ui_theme": "dancheong", "arena": "hanok_palace", "featured": "fb_world_korea"},
	"world_thailand": {"country": "Thailand", "ui_theme": "gold_leaf", "arena": "golden_spires", "featured": "fb_world_thailand"},
	"world_vietnam": {"country": "Vietnam", "ui_theme": "hoi_an", "arena": "lantern_river", "featured": "fb_world_vietnam"},
	"world_china": {"country": "China", "ui_theme": "plum_ink", "arena": "moon_gate_garden", "featured": "fb_world_china"},
	"world_italy": {"country": "Italy", "ui_theme": "tuscan_sun", "arena": "canal_piazza", "featured": "fb_world_italy"},
	"world_france": {"country": "France", "ui_theme": "belle_epoque", "arena": "cafe_lavender", "featured": "fb_world_france"},
	"world_spain": {"country": "Spain", "ui_theme": "orange_blossom", "arena": "azulejo_patio", "featured": "fb_world_spain"},
	"world_uk": {"country": "United Kingdom", "ui_theme": "teatime", "arena": "village_green", "featured": "fb_world_uk"},
	"world_germany": {"country": "Germany", "ui_theme": "fachwerk", "arena": "timber_square", "featured": "fb_world_germany"},
	"world_netherlands": {"country": "Netherlands", "ui_theme": "delft_blue", "arena": "windmill_canal", "featured": "fb_world_netherlands"},
	"world_ireland": {"country": "Ireland", "ui_theme": "emerald_isle", "arena": "emerald_hills", "featured": "fb_world_ireland"},
	"world_turkey": {"country": "Türkiye", "ui_theme": "iznik", "arena": "balloon_valley", "featured": "fb_world_turkey"},
	"world_peru": {"country": "Peru", "ui_theme": "andean_loom", "arena": "andean_terraces", "featured": "fb_world_peru"},
	"world_argentina": {"country": "Argentina", "ui_theme": "filete", "arena": "tango_harbour", "featured": "fb_world_argentina"},
	"world_usa": {"country": "United States", "ui_theme": "diner_days", "arena": "county_fair", "featured": "fb_world_usa"},
	"world_canada": {"country": "Canada", "ui_theme": "maple_lodge", "arena": "maple_lake", "featured": "fb_world_canada"},
	"world_caribbean": {"country": "Caribbean", "ui_theme": "calypso", "arena": "pastel_bay", "featured": "fb_world_caribbean"},
	"world_australia": {"country": "Australia", "ui_theme": "outback_sun", "arena": "outback_station", "featured": "fb_world_australia"},
	"world_nz": {"country": "New Zealand", "ui_theme": "fern_fjord", "arena": "geyser_valley", "featured": "fb_world_nz"},
	"world_polynesia": {"country": "Polynesia", "ui_theme": "plumeria", "arena": "island_lagoon", "featured": "fb_world_polynesia"},
	"world_morocco": {"country": "Morocco", "ui_theme": "zellige", "arena": "riad_courtyard", "featured": "fb_world_morocco"},
	"world_kenya": {"country": "Kenya", "ui_theme": "savanna_gold", "arena": "safari_camp", "featured": "fb_world_kenya"},
	"world_nigeria": {"country": "Nigeria", "ui_theme": "indigo_dye", "arena": "market_street", "featured": "fb_world_nigeria"},
	"world_south_africa": {"country": "South Africa", "ui_theme": "protea_pink", "arena": "winelands_farm", "featured": "fb_world_south_africa"},
	"world_ghana": {"country": "Ghana", "ui_theme": "highlife", "arena": "canoe_beach", "featured": "fb_world_ghana"},
	"world_ethiopia": {"country": "Ethiopia", "ui_theme": "highland_brew", "arena": "highland_village", "featured": "fb_world_ethiopia"},
	"world_madagascar": {"country": "Madagascar", "ui_theme": "baobab_dusk", "arena": "baobab_avenue", "featured": "fb_world_madagascar"},
	"world_arabia": {"country": "Arabian Peninsula", "ui_theme": "desert_rose", "arena": "dhow_creek", "featured": "fb_world_arabia"},
}
## Shelf order in the shop and in Settings.
const ORDER := ["world_japan", "world_brazil", "world_russia", "world_malaysia", "world_indonesia", "world_india", "world_mexico", "world_korea", "world_thailand", "world_vietnam", "world_china", "world_italy", "world_france", "world_spain", "world_uk", "world_germany", "world_netherlands", "world_ireland", "world_turkey", "world_peru", "world_argentina", "world_usa", "world_canada", "world_caribbean", "world_australia", "world_nz", "world_polynesia", "world_morocco", "world_kenya", "world_nigeria", "world_south_africa", "world_ghana", "world_ethiopia", "world_madagascar", "world_arabia"]
## Categories every country fills with at least one item of its own.
const REQUIRED := ["ui_theme", "arena", "board", "territory", "chip", "topper", "decor", "ambience", "taunt", "finale"]


static func has(collection: String) -> bool:
	return COUNTRIES.has(collection)


static func country_of(collection: String) -> String:
	return str(COUNTRIES.get(collection, {}).get("country", ""))


## The interface themes of the family, in shelf order (Settings' "World" group).
static func ui_themes() -> Array:
	return ORDER.map(func(c: String) -> String: return str(COUNTRIES[c]["ui_theme"]))
