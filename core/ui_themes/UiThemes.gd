class_name UiThemes
extends RefCounted
## Interface themes: whole-UI looks the player tries, buys and uses in the shop (saved as ui/ui_theme). Each one
## sets the palette, the fonts and the shapes AppTheme builds its Theme from:
##
## - colors: ink (text and outlines), paper (cards), surface (rows and fields), muted (secondary
##   text), line (panel borders), outline (text outlines), yellow / red (the theme's warning and
##   error hues), focus (caret and focused field), glow (the title backdrop), title (big titles),
##   page (full-screen pages such as the shop; paper a shade darker when missing).
## - buttons: background and text colour of each button kind.
## - fonts: {path, wght, spacing [top, bottom]} for "heading" (bold UI text: pills, tiles, chips,
##   AppTheme.heading_font()), "body" and optionally "display", a wider showpiece face for buttons,
##   headings and titles (the heading font when missing). The display font also has scale (theme
##   text sizes are multiplied by it, as wide faces run long) and nudge (px at 24 px that button
##   text moves up, or down when negative, to sit centred on the face; measured by
##   tests/UiThemeShots --centring and set by tools/ui/calibrate_nudges.py). Spacing trims
##   (or adds) px above and below each line; it must leave the letters inside their line box at
##   small sizes too (script faces' swashes and tails), or one line runs into the next and labels
##   that clip cut letters: UiThemeTest checks every face at 16 and 24 px.
##   Fonts are OFL (assets/fonts/themes/<family>/OFL.txt and SOURCE.txt).
## - shape: button style (candy: chunky with a bottom lip; flat; chamfer: cut corners; skew:
##   slanted with a glow; pixel: square with a blocky lip; ink: hand-cut corners with a printed
##   shadow), radii, borders and shadows of cards, rows, bars, fields, pills and tooltips;
##   button_glow (buttons glow in their own colour), card_edge (a thick left edge on cards).
## - dashboard: a tint in DashboardThemes' format for the home screen.
## - icons: how TileIcon draws the UI's icons (see icon_style): fill, line (outline weight),
##   corners (round, chamfer, pixel, wobble), a plate behind the glyph (circle, ring, hex, crest,
##   stamp, square, burst; plate_fill, plate_line) and a family, whose ICON_VARIANTS swap the most
##   visible glyphs (a rocket for play in space themes, a cauldron shop at Halloween...).
## - shop info (the "ui_theme" cosmetic category, see CosmeticCatalog): name, desc, rarity (its
##   price), collection (its shelf on the shop's Themes tab) or season (a holiday from Seasons: on
##   sale only then, kept all year by owners) and swatch. Cartoon Candy is free; the rest are bought
##   in the shop and worn through Loadout's "ui_theme" slot.
##
## Every look is our own: no franchise names, logos, insignia or signature screen layouts.
##
## Content surfaces stay light with dark ink in every theme, so text coloured in code (AppTheme.INK
## on cards, light wells, white rows) stays readable; the darker themes carry their mood in the
## buttons, borders, fonts and a dark backdrop glow.

const DEFAULT := "candy"
## Settings shows the themes in these groups (each theme in exactly one).
const GROUPS := [
	{"key": "classic", "label": "Classic", "themes": ["candy", "minimal", "pixel", "ink", "wood", "royal", "tactical"]},
	{"key": "space", "label": "Space", "themes": ["neon", "deep_space", "starship", "starfighter"]},
	{"key": "cute", "label": "Cute", "themes": ["bubblegum", "kawaii", "strawberry"]},
	{"key": "seasonal", "label": "Seasonal", "themes": ["holly_jolly", "spooky_night", "harvest_table", "sweetheart", "red_lantern", "spring_bloom"]},
	{"key": "filipino", "label": "Filipino", "themes": ["fiesta", "jeepney", "capiz_narra", "sampaguita", "pinoy_pop", "bahay_kubo"]},
	{"key": "world", "label": "World", "themes": ["shrine_vermilion", "carnaval", "gzhel_winter", "kampung", "batik", "rangoli", "talavera", "dancheong", "gold_leaf", "hoi_an",
		"plum_ink", "tuscan_sun", "belle_epoque", "orange_blossom", "teatime", "fachwerk", "delft_blue", "emerald_isle", "iznik", "andean_loom", "filete", "diner_days", "maple_lodge", "calypso", "outback_sun", "fern_fjord", "plumeria", "zellige", "savanna_gold", "indigo_dye", "protea_pink", "highlife", "highland_brew", "baobab_dusk", "desert_rose"]},
	{"key": "more", "label": "More", "themes": ["comic", "chalkboard", "blueprint", "ocean_breeze", "frost"]},
]
const ORDER := ["candy", "tactical", "royal", "minimal", "neon", "pixel", "ink", "wood",
	"deep_space", "starship", "starfighter", "bubblegum", "kawaii", "strawberry",
	"holly_jolly", "spooky_night", "harvest_table", "sweetheart", "red_lantern", "spring_bloom",
	"fiesta", "jeepney", "capiz_narra", "sampaguita", "pinoy_pop", "bahay_kubo",
	"comic", "chalkboard", "blueprint", "ocean_breeze", "frost",
	"shrine_vermilion", "carnaval", "gzhel_winter", "kampung", "batik", "rangoli", "talavera", "dancheong", "gold_leaf", "hoi_an", "plum_ink", "tuscan_sun", "belle_epoque", "orange_blossom", "teatime", "fachwerk", "delft_blue", "emerald_isle", "iznik", "andean_loom", "filete", "diner_days", "maple_lodge", "calypso", "outback_sun", "fern_fjord", "plumeria", "zellige", "savanna_gold", "indigo_dye", "protea_pink", "highlife", "highland_brew", "baobab_dusk", "desert_rose"]

const FONTS := "res://assets/fonts/themes/"

const THEMES := {
	"candy": {
		"name": "Cartoon Candy",
		"blurb": "Bright, bouncy and chunky.",
		"desc": "The original look: bright candy buttons, cream cards and chunky cartoon lettering.",
		"rarity": "common", "collection": "cute_candy", "swatch": [Color("ff4f8b"), Color("fff8ec"), Color("3d8bff")],
		"colors": {
			"ink": Color("1d1736"), "paper": Color("fff8ec"), "surface": Color("ffffff"), "muted": Color("6e678c"),
			"line": Color("1d1736"), "outline": Color("1d1736"), "yellow": Color("ffcf3f"), "red": Color("ff5a5f"),
			"silver": Color("b9c2d6"), "focus": Color("ff4f8b"), "glow": Color("fff8ec"), "title": Color("ffffff"),
			"disabled": Color("c9c4d9"), "page": Color("f6e8d4"),
		},
		"buttons": {
			"Primary": [Color("ff4f8b"), Color.WHITE], "Secondary": [Color("3d8bff"), Color.WHITE],
			"Accent": [Color("ffcf3f"), Color("1d1736")], "Success": [Color("27c98f"), Color.WHITE],
			"Danger": [Color("ff5a5f"), Color.WHITE], "Ghost": [Color("fff8ec"), Color("1d1736")],
		},
		"fonts": {
			"heading": {"path": "res://assets/fonts/LilitaOne-Regular.ttf"},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "candy", "button_radius": 18, "button_border": 3, "lip": 7, "text_outline": 6,
			"card_radius": 28, "card_border": 4, "card_shadow": [0.35, Vector2(0, 8), 2],
			"row_radius": 18, "row_border": 3, "bar_radius": 22, "bar_border": 3,
			"field_radius": 16, "field_border": 3, "pill_radius": 999, "pill_border": 3, "tip_radius": 12,
			"title_outline": 16, "title_shadow": [0.6, 6],
		},
		"icons": {},
		"dashboard": {
			"label": "Cartoon Candy", "deco": "confetti",
			"tint_top": Color("fff8ec"), "tint_top_a": 0.0, "tint_bottom": Color("fff8ec"), "tint_bottom_a": 0.7,
			"accent": Color("ff4f8b"), "accent2": Color("3d8bff"), "card": Color("fff8ec"),
		},
	},
	"tactical": {
		"name": "Tactical Ops",
		"blurb": "Olive drab, stencil type, cut corners.",
		"desc": "Olive drab and sand, stencil lettering and cut-corner buttons, like a field operations console.",
		"rarity": "epic", "collection": "military_classic", "swatch": [Color("d9741c"), Color("e9e5d3"), Color("4b5a2a")],
		"colors": {
			"ink": Color("1b2013"), "paper": Color("e9e5d3"), "surface": Color("f4f1e6"), "muted": Color("545b45"),
			"line": Color("2b3320"), "outline": Color("141810"), "yellow": Color("c9a227"), "red": Color("a3271c"),
			"silver": Color("a7ab9c"), "focus": Color("d9741c"), "glow": Color("1b2013"), "title": Color("f1ecd8"),
		},
		"buttons": {
			"Primary": [Color("d9741c"), Color("141810")], "Secondary": [Color("4b5a2a"), Color("f1ecd8")],
			"Accent": [Color("c9a227"), Color("141810")], "Success": [Color("356b30"), Color("f1ecd8")],
			"Danger": [Color("a3271c"), Color("f1ecd8")], "Ghost": [Color("e9e5d3"), Color("1b2013")],
		},
		"fonts": {
			"display": {"path": FONTS + "blackopsone/BlackOpsOne-Regular.ttf", "scale": 0.88, "nudge": -1.0},
			"heading": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
			"body": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
		},
		"shape": {
			"button": "chamfer", "button_radius": 10, "button_border": 2, "lip": 6, "text_outline": 0,
			"card_radius": 16, "card_border": 3, "card_shadow": [0.5, Vector2(0, 6), 1], "chamfer": true,
			"row_radius": 8, "row_border": 2, "bar_radius": 10, "bar_border": 2,
			"field_radius": 6, "field_border": 2, "pill_radius": 4, "pill_border": 2, "tip_radius": 4,
			"title_outline": 12, "title_shadow": [0.7, 5],
		},
		"icons": {"fill": Color("e9e5d3"), "plate": "hex", "plate_fill": Color("2b3320"), "plate_line": Color("141810"), "corners": "chamfer", "line": 0.08},
		"dashboard": {
			"label": "Tactical Ops", "deco": "fireflies",
			"tint_top": Color("141a0c"), "tint_top_a": 0.6, "tint_bottom": Color("2b3320"), "tint_bottom_a": 0.55,
			"accent": Color("d9741c"), "accent2": Color("c9a227"), "card": Color("e9e5d3"),
		},
	},
	"royal": {
		"name": "Midnight Royal",
		"blurb": "Midnight blue, ivory and gold leaf.",
		"desc": "Midnight blue and ivory with gold trim and engraved capitals, fit for a palace war room.",
		"rarity": "legendary", "collection": "royal_gold", "swatch": [Color("1f2a66"), Color("f7f2e6"), Color("d4a843")],
		"colors": {
			"ink": Color("151b3d"), "paper": Color("f7f2e6"), "surface": Color("fffcf5"), "muted": Color("545a7a"),
			"line": Color("a8842f"), "outline": Color("0d1230"), "yellow": Color("d4a843"), "red": Color("9e1b2f"),
			"silver": Color("c0c4d6"), "focus": Color("a8842f"), "glow": Color("151b3d"), "title": Color("f7e7b4"),
		},
		"buttons": {
			"Primary": [Color("1f2a66"), Color("f7e7b4")], "Secondary": [Color("6b1f3a"), Color("f7e7b4")],
			"Accent": [Color("d4a843"), Color("151b3d")], "Success": [Color("1d6b52"), Color("f7f2e6")],
			"Danger": [Color("9e1b2f"), Color("f7f2e6")], "Ghost": [Color("f7f2e6"), Color("151b3d")],
		},
		"fonts": {
			"display": {"path": FONTS + "cinzel/Cinzel-Variable.ttf", "wght": 800, "scale": 0.86, "spacing": [-2, -2], "nudge": -1.0},
			"heading": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 700, "spacing": [-1, -1]},
			"body": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 500, "spacing": [-1, -1]},
		},
		"shape": {
			"button": "flat", "button_radius": 12, "button_border": 2, "button_line": Color("d4a843"), "lip": 0,
			"text_outline": 0, "button_shadow": [0.35, Vector2(0, 3), 4],
			"card_radius": 16, "card_border": 3, "card_shadow": [0.45, Vector2(0, 8), 3],
			"row_radius": 10, "row_border": 2, "row_line": Color("d6c08a"), "bar_radius": 14, "bar_border": 2,
			"field_radius": 10, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 10,
			"title_outline": 12, "title_shadow": [0.7, 5],
		},
		"icons": {"fill": Color("f7e7b4"), "plate": "crest", "plate_fill": Color("1f2a66"), "plate_line": Color("d4a843"), "line": 0.06},
		"dashboard": {
			"label": "Midnight Royal", "deco": "fireflies",
			"tint_top": Color("0d1230"), "tint_top_a": 0.7, "tint_bottom": Color("1f2a66"), "tint_bottom_a": 0.55,
			"accent": Color("d4a843"), "accent2": Color("6b1f3a"), "card": Color("f7f2e6"),
		},
	},
	"minimal": {
		"name": "Sleek Minimal",
		"blurb": "Clean white, crisp type, one blue.",
		"desc": "Clean white cards, crisp modern type and one calm blue. Nothing in the way.",
		"rarity": "rare", "collection": "classics", "swatch": [Color("2563eb"), Color("ffffff"), Color("16181d")],
		"colors": {
			"ink": Color("16181d"), "paper": Color("ffffff"), "surface": Color("f4f5f7"), "muted": Color("5b616e"),
			"line": Color("dfe2e8"), "outline": Color("16181d"), "yellow": Color("f5b301"), "red": Color("dc2626"),
			"silver": Color("c3c8d1"), "focus": Color("2563eb"), "glow": Color("ffffff"), "title": Color("ffffff"),
		},
		"buttons": {
			"Primary": [Color("2563eb"), Color.WHITE], "Secondary": [Color("16181d"), Color.WHITE],
			"Accent": [Color("f5b301"), Color("16181d")], "Success": [Color("0a7f57"), Color.WHITE],
			"Danger": [Color("dc2626"), Color.WHITE], "Ghost": [Color("f4f5f7"), Color("16181d")],
		},
		"fonts": {
			"heading": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 800, "spacing": [-3, -2]},
			"display": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 800, "scale": 0.94, "spacing": [-3, -2]},
			"body": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 600, "spacing": [-2, -2]},
		},
		"shape": {
			"button": "flat", "button_radius": 12, "button_border": 0, "lip": 0, "text_outline": 0,
			"button_shadow": [0.14, Vector2(0, 3), 6], "ghost_border": 1,
			"card_radius": 20, "card_border": 1, "card_shadow": [0.16, Vector2(0, 10), 18],
			"row_radius": 12, "row_border": 1, "bar_radius": 16, "bar_border": 1,
			"field_radius": 10, "field_border": 1, "field_line": Color("c5cad3"), "pill_radius": 999, "pill_border": 0,
			"tip_radius": 8, "title_outline": 0, "title_shadow": [0.45, 3],
		},
		"icons": {"fill": Color("ffffff"), "line": 0.05},
		"dashboard": {
			"label": "Sleek Minimal", "deco": "fireflies",
			"tint_top": Color("ffffff"), "tint_top_a": 0.2, "tint_bottom": Color("eef0f4"), "tint_bottom_a": 0.78,
			"accent": Color("2563eb"), "accent2": Color("16181d"), "card": Color("ffffff"),
		},
	},
	"neon": {
		"name": "Neon Cyber",
		"blurb": "Glowing edges on a midnight grid.",
		"desc": "Glowing magenta and cyan, slanted buttons and futuristic type on a midnight grid.",
		"rarity": "legendary", "collection": "cyber_neon", "swatch": [Color("ff2bd6"), Color("0e0a24"), Color("00d8ff")],
		"colors": {
			"ink": Color("0e0a24"), "paper": Color("f0eefc"), "surface": Color("fbfaff"), "muted": Color("4b4670"),
			"line": Color("6c3cff"), "outline": Color("0e0a24"), "yellow": Color("e8ff2b"), "red": Color("d4143c"),
			"silver": Color("c3c0dc"), "focus": Color("ff2bd6"), "glow": Color("0e0a24"), "title": Color("f0fbff"),
		},
		"buttons": {
			"Primary": [Color("ff2bd6"), Color("0e0a24")], "Secondary": [Color("00d8ff"), Color("0e0a24")],
			"Accent": [Color("e8ff2b"), Color("0e0a24")], "Success": [Color("2bff9a"), Color("0e0a24")],
			"Danger": [Color("ff3355"), Color("0e0a24")], "Ghost": [Color("f0eefc"), Color("0e0a24")],
		},
		"fonts": {
			"display": {"path": FONTS + "orbitron/Orbitron-Variable.ttf", "wght": 800, "scale": 0.8},
			"heading": {"path": FONTS + "exo2/Exo2-Variable.ttf", "wght": 700},
			"body": {"path": FONTS + "exo2/Exo2-Variable.ttf", "wght": 600},
		},
		"shape": {
			"button": "skew", "button_radius": 4, "button_border": 2, "button_line": Color("0e0a24"), "lip": 0,
			"text_outline": 0, "skew": 0.18,
			"card_radius": 18, "card_border": 2, "card_shadow": [0.5, Vector2.ZERO, 14], "shadow_color": Color("6c3cff"),
			"chamfer": "diagonal", "row_radius": 8, "row_border": 2, "row_line": Color("c9c1ff"), "bar_radius": 12, "bar_border": 2,
			"field_radius": 8, "field_border": 2, "pill_radius": 4, "pill_border": 2, "tip_radius": 4,
			"title_outline": 10, "title_shadow": [0.95, 4], "title_shadow_color": Color("ff2bd6"),
		},
		"icons": {"family": "space", "fill": Color("f0fbff"), "plate": "ring", "plate_fill": Color("0e0a24"), "plate_line": Color("ff2bd6"), "line": 0.06},
		"dashboard": {
			"label": "Neon Cyber", "deco": "neon",
			"tint_top": Color("0c0626"), "tint_top_a": 0.8, "tint_bottom": Color("2a0b4a"), "tint_bottom_a": 0.66,
			"accent": Color("ff2bd6"), "accent2": Color("00d8ff"), "card": Color("f0eefc"),
		},
	},
	"pixel": {
		"name": "Retro Pixel",
		"blurb": "Square corners and 8-bit type.",
		"desc": "Square corners, blocky shadows and 8-bit lettering straight out of an arcade cabinet.",
		"rarity": "rare", "collection": "toys_fun", "swatch": [Color("e43b44"), Color("f2eee3"), Color("0076b8")],
		"colors": {
			"ink": Color("181425"), "paper": Color("f2eee3"), "surface": Color("fffdf6"), "muted": Color("5a5368"),
			"line": Color("181425"), "outline": Color("181425"), "yellow": Color("feae34"), "red": Color("a22633"),
			"silver": Color("c0cbdc"), "focus": Color("0099db"), "glow": Color("f2eee3"), "title": Color("ffffff"),
		},
		"buttons": {
			"Primary": [Color("e43b44"), Color.WHITE], "Secondary": [Color("0076b8"), Color.WHITE],
			"Accent": [Color("feae34"), Color("181425")], "Success": [Color("3e8948"), Color.WHITE],
			"Danger": [Color("a22633"), Color.WHITE], "Ghost": [Color("f2eee3"), Color("181425")],
		},
		"fonts": {
			"heading": {"path": FONTS + "pixelifysans/PixelifySans-Variable.ttf", "wght": 700},
			"body": {"path": FONTS + "pixelifysans/PixelifySans-Variable.ttf", "wght": 500},
		},
		"shape": {
			"button": "pixel", "button_radius": 0, "button_border": 3, "lip": 7, "text_outline": 4, "pixel": true,
			"card_radius": 0, "card_border": 4, "card_shadow": [1.0, Vector2(6, 6), 1],
			"row_radius": 0, "row_border": 3, "bar_radius": 0, "bar_border": 3,
			"field_radius": 0, "field_border": 3, "pill_radius": 0, "pill_border": 3, "tip_radius": 0,
			"title_outline": 10, "title_shadow": [1.0, 6],
		},
		"icons": {"fill": Color("ffffff"), "corners": "pixel"},
		"dashboard": {
			"label": "Retro Pixel", "deco": "confetti",
			"tint_top": Color("181425"), "tint_top_a": 0.25, "tint_bottom": Color("f2eee3"), "tint_bottom_a": 0.7,
			"accent": Color("e43b44"), "accent2": Color("0076b8"), "card": Color("f2eee3"),
		},
	},
	"ink": {
		"name": "Ink & Paper",
		"blurb": "Brush lettering on warm parchment.",
		"desc": "Brush lettering on warm parchment, hand-cut corners and a printed shadow.",
		"rarity": "rare", "collection": "great_wave", "swatch": [Color("b3261e"), Color("f3ecdc"), Color("1f3a5f")],
		"colors": {
			"ink": Color("1e1a17"), "paper": Color("f3ecdc"), "surface": Color("faf6ec"), "muted": Color("5e5549"),
			"line": Color("1e1a17"), "outline": Color("1e1a17"), "yellow": Color("d9a441"), "red": Color("a3241a"),
			"silver": Color("b8b2a6"), "focus": Color("b3261e"), "glow": Color("f3ecdc"), "title": Color("1e1a17"),
			"title_outline": Color("f3ecdc"),
		},
		"buttons": {
			"Primary": [Color("b3261e"), Color("faf6ec")], "Secondary": [Color("1f3a5f"), Color("faf6ec")],
			"Accent": [Color("d9a441"), Color("1e1a17")], "Success": [Color("3d6b45"), Color("faf6ec")],
			"Danger": [Color("8c1c13"), Color("faf6ec")], "Ghost": [Color("f3ecdc"), Color("1e1a17")],
		},
		"fonts": {
			"heading": {"path": FONTS + "kaushanscript/KaushanScript-Regular.ttf", "spacing": [-3, -1], "nudge": -1.0},
			"body": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 600, "spacing": [-1, -1]},
		},
		"shape": {
			"button": "ink", "button_radius": 10, "button_border": 2, "lip": 0, "text_outline": 0,
			"button_shadow": [0.85, Vector2(3, 3), 1],
			"card_radius": 18, "card_border": 3, "card_shadow": [0.8, Vector2(5, 6), 1], "hand_cut": true,
			"row_radius": 12, "row_border": 2, "bar_radius": 14, "bar_border": 2,
			"field_radius": 8, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 8,
			"title_outline": 12, "title_shadow": [0.0, 0],
		},
		"icons": {"fill": Color("faf6ec"), "corners": "wobble", "plate": "stamp", "plate_fill": Color("faf6ec"), "plate_line": Color("b3261e")},
		"dashboard": {
			"label": "Ink & Paper", "deco": "petals",
			"tint_top": Color("f3ecdc"), "tint_top_a": 0.3, "tint_bottom": Color("f3ecdc"), "tint_bottom_a": 0.78,
			"accent": Color("b3261e"), "accent2": Color("1f3a5f"), "card": Color("f3ecdc"),
		},
	},
	"wood": {
		"name": "Wood & Brass",
		"blurb": "Walnut, polished brass and parchment.",
		"desc": "Walnut and polished brass with slab-serif lettering, like an old officers' club.",
		"rarity": "epic", "collection": "steampunk", "swatch": [Color("7a2e1a"), Color("f3e7cc"), Color("c9a24a")],
		"colors": {
			"ink": Color("2a1a0c"), "paper": Color("f3e7cc"), "surface": Color("fbf4e2"), "muted": Color("6a5238"),
			"line": Color("8a6424"), "outline": Color("1e1208"), "yellow": Color("c9a24a"), "red": Color("9b2a1c"),
			"silver": Color("c2b8a3"), "focus": Color("8a6424"), "glow": Color("2a1a0c"), "title": Color("f6e7c1"),
		},
		"buttons": {
			"Primary": [Color("7a2e1a"), Color("f6e7c1")], "Secondary": [Color("5c3a1e"), Color("f6e7c1")],
			"Accent": [Color("c9a24a"), Color("2a1a0c")], "Success": [Color("2f5d43"), Color("f6e7c1")],
			"Danger": [Color("9b2a1c"), Color("f6e7c1")], "Ghost": [Color("f3e7cc"), Color("2a1a0c")],
		},
		"fonts": {
			"display": {"path": FONTS + "alfaslabone/AlfaSlabOne-Regular.ttf", "scale": 0.86, "spacing": [-2, -2], "nudge": -1.0},
			"heading": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 800},
			"body": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 10, "button_border": 3, "button_line": Color("9a7430"), "lip": 7,
			"text_outline": 0,
			"card_radius": 12, "card_border": 4, "card_shadow": [0.5, Vector2(0, 8), 3],
			"row_radius": 8, "row_border": 2, "row_line": Color("b89a62"), "bar_radius": 10, "bar_border": 3,
			"field_radius": 8, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 8,
			"title_outline": 14, "title_shadow": [0.6, 6],
		},
		"icons": {"fill": Color("f6e7c1"), "plate": "circle", "plate_fill": Color("5c3a1e"), "plate_line": Color("c9a24a")},
		"dashboard": {
			"label": "Wood & Brass", "deco": "leaves",
			"tint_top": Color("2a1a0c"), "tint_top_a": 0.55, "tint_bottom": Color("5c3a1e"), "tint_bottom_a": 0.5,
			"accent": Color("c9a24a"), "accent2": Color("7a2e1a"), "card": Color("f3e7cc"),
		},
	},
	"deep_space": {
		"name": "Deep Space",
		"blurb": "Starfield navy with a holo-cyan glow.",
		"desc": "Starfield navy, holo-cyan glow and sleek rounded panels, like the bridge of a far-flung explorer.",
		"rarity": "legendary", "collection": "space_opera", "swatch": [Color("1fb6d6"), Color("0b1530"), Color("ffd166")],
		"colors": {
			"ink": Color("0b1530"), "paper": Color("eef4fb"), "surface": Color("f8fbff"),
			"muted": Color("4a5875"), "line": Color("2a6f97"), "outline": Color("0b1530"),
			"yellow": Color("ffd166"), "red": Color("c0263d"), "silver": Color("b8c4d6"),
			"focus": Color("1a9fbd"), "glow": Color("0b1530"), "title": Color("e8fbff"),
		},
		"buttons": {
			"Primary": [Color("1fb6d6"), Color("0b1530")], "Secondary": [Color("25407a"), Color("eef4fb")],
			"Accent": [Color("ffd166"), Color("0b1530")], "Success": [Color("2fbf8f"), Color("0b1530")],
			"Danger": [Color("e5484d"), Color("0b1530")], "Ghost": [Color("eef4fb"), Color("0b1530")],
		},
		"fonts": {
			"display": {"path": FONTS + "orbitron/Orbitron-Variable.ttf", "wght": 700, "scale": 0.8},
			"heading": {"path": FONTS + "exo2/Exo2-Variable.ttf", "wght": 700},
			"body": {"path": FONTS + "exo2/Exo2-Variable.ttf", "wght": 500},
		},
		"shape": {
			"button": "flat", "button_radius": 16, "button_border": 1, "button_line": Color("8fd6e6"),
			"lip": 0, "text_outline": 0, "button_glow": true, "card_radius": 20, "card_border": 2,
			"card_shadow": [0.4, Vector2.ZERO, 12], "shadow_color": Color("1fb6d6"), "row_radius": 12,
			"row_border": 1, "row_line": Color("b9d6e6"), "bar_radius": 16, "bar_border": 1,
			"field_radius": 12, "field_border": 1, "pill_radius": 999, "pill_border": 1, "tip_radius": 10,
			"title_outline": 10, "title_shadow": [0.9, 3], "title_shadow_color": Color("1fb6d6"),
		},
		"icons": {"family": "space", "fill": Color("e8fbff"), "plate": "ring", "plate_fill": Color("0b1530"), "plate_line": Color("1fb6d6"), "line": 0.06},
		"dashboard": {
			"label": "Deep Space", "deco": "stars",
			"tint_top": Color("050a1a"), "tint_top_a": 0.78, "tint_bottom": Color("12305a"),
			"tint_bottom_a": 0.6, "accent": Color("1fb6d6"), "accent2": Color("7b5cd6"),
			"card": Color("eef4fb"),
		},
	},
	"starship": {
		"name": "Star Cruiser",
		"blurb": "Teal, coral and slate, cut-corner panels.",
		"desc": "Cut-corner panels in teal and coral on deep slate with crisp terminal lettering, from a star cruiser of our own.",
		"rarity": "epic", "collection": "space_opera", "swatch": [Color("2fc4b2"), Color("ff7a5c"), Color("1c2a33")],
		"colors": {
			"ink": Color("16202a"), "paper": Color("e8f0f2"), "surface": Color("f5f9fa"),
			"muted": Color("4a5a66"), "line": Color("4f6470"), "outline": Color("16202a"),
			"yellow": Color("e8b04a"), "red": Color("b8322a"), "silver": Color("b4c2c9"),
			"focus": Color("1f9e92"), "glow": Color("16202a"), "title": Color("2fd3c4"),
		},
		"buttons": {
			"Primary": [Color("2fc4b2"), Color("10202a")], "Secondary": [Color("ff7a5c"), Color("10202a")],
			"Accent": [Color("f2c45a"), Color("10202a")], "Success": [Color("5fbf8a"), Color("10202a")],
			"Danger": [Color("e8584a"), Color("10202a")], "Ghost": [Color("e8f0f2"), Color("10202a")],
		},
		"fonts": {
			"display": {"path": FONTS + "sharetechmono/ShareTechMono-Regular.ttf", "scale": 0.88, "nudge": -1.3},
			"heading": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
			"body": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
		},
		"shape": {
			"button": "chamfer", "button_radius": 10, "button_border": 0, "lip": 0, "text_outline": 0,
			"ghost_border": 2, "chamfer": true, "card_radius": 14, "card_border": 2,
			"card_shadow": [0.35, Vector2(0, 6), 4], "row_radius": 8, "row_border": 2, "bar_radius": 8,
			"bar_border": 2, "field_radius": 6, "field_border": 2, "pill_radius": 8, "pill_border": 0,
			"tip_radius": 6, "title_outline": 10, "title_shadow": [0.6, 4],
		},
		"icons": {"family": "space", "fill": Color("e8f0f2"), "plate": "hex", "plate_fill": Color("16202a"), "plate_line": Color("2fc4b2"), "corners": "chamfer", "line": 0.06},
		"dashboard": {
			"label": "Star Cruiser", "deco": "stars",
			"tint_top": Color("101a22"), "tint_top_a": 0.75, "tint_bottom": Color("1c3a40"),
			"tint_bottom_a": 0.6, "accent": Color("2fc4b2"), "accent2": Color("ff7a5c"),
			"card": Color("e8f0f2"),
		},
	},
	"starfighter": {
		"name": "Starfighter Ace",
		"blurb": "Pilot orange and white, stencil type.",
		"desc": "Flight-suit white and pilot orange with stencil lettering and angled panels, ready to scramble.",
		"rarity": "epic", "collection": "space_opera", "swatch": [Color("ff6a13"), Color("f5f3ef"), Color("3b4a5c")],
		"colors": {
			"ink": Color("1c1f24"), "paper": Color("f5f3ef"), "surface": Color("ffffff"),
			"muted": Color("545a63"), "line": Color("1c1f24"), "outline": Color("1c1f24"),
			"yellow": Color("ffc23d"), "red": Color("b42318"), "silver": Color("b8bec7"),
			"focus": Color("e85d0c"), "glow": Color("1c1f24"), "title": Color("ffffff"),
		},
		"buttons": {
			"Primary": [Color("ff6a13"), Color("1c1f24")], "Secondary": [Color("3b4a5c"), Color("ffffff")],
			"Accent": [Color("ffc23d"), Color("1c1f24")], "Success": [Color("3a8a4a"), Color("ffffff")],
			"Danger": [Color("b42318"), Color("ffffff")], "Ghost": [Color("f5f3ef"), Color("1c1f24")],
		},
		"fonts": {
			"display": {"path": FONTS + "blackopsone/BlackOpsOne-Regular.ttf", "scale": 0.88, "nudge": -1.0},
			"heading": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
			"body": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
		},
		"shape": {
			"button": "chamfer", "button_radius": 10, "button_border": 2, "lip": 6, "text_outline": 0,
			"chamfer": "diagonal", "card_radius": 16, "card_border": 3,
			"card_shadow": [0.5, Vector2(0, 6), 1], "row_radius": 8, "row_border": 2, "bar_radius": 10,
			"bar_border": 2, "field_radius": 6, "field_border": 2, "pill_radius": 4, "pill_border": 2,
			"tip_radius": 4, "title_outline": 12, "title_shadow": [0.7, 5],
		},
		"icons": {"family": "space", "fill": Color("ffffff"), "plate": "hex", "plate_fill": Color("3b4a5c"), "plate_line": Color("1c1f24"), "corners": "chamfer"},
		"dashboard": {
			"label": "Starfighter Ace", "deco": "stars",
			"tint_top": Color("1c1f24"), "tint_top_a": 0.55, "tint_bottom": Color("3b4a5c"),
			"tint_bottom_a": 0.5, "accent": Color("ff6a13"), "accent2": Color("ffc23d"),
			"card": Color("f5f3ef"),
		},
	},
	"bubblegum": {
		"name": "Bubblegum Pink",
		"blurb": "Pink, white and cherry, extra chunky.",
		"desc": "Pink, white and cherry with extra chunky, extra round buttons. Pop!",
		"rarity": "rare", "collection": "cute_candy", "swatch": [Color("ff4fa3"), Color("fff0f6"), Color("c2185b")],
		"colors": {
			"ink": Color("3a1030"), "paper": Color("fff0f6"), "surface": Color("ffffff"),
			"muted": Color("7a4466"), "line": Color("3a1030"), "outline": Color("3a1030"),
			"yellow": Color("ffd166"), "red": Color("b0144f"), "silver": Color("e3c6d6"),
			"focus": Color("ff4fa3"), "glow": Color("ffe3f0"), "title": Color("ffffff"),
		},
		"buttons": {
			"Primary": [Color("ff4fa3"), Color("ffffff")], "Secondary": [Color("c2185b"), Color("ffffff")],
			"Accent": [Color("ffd166"), Color("3a1030")], "Success": [Color("3cc9a3"), Color("ffffff")],
			"Danger": [Color("e0245e"), Color("ffffff")], "Ghost": [Color("fff0f6"), Color("3a1030")],
		},
		"fonts": {
			"heading": {"path": "res://assets/fonts/LilitaOne-Regular.ttf"},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "candy", "button_radius": 26, "button_border": 3, "lip": 7, "text_outline": 6,
			"card_radius": 34, "card_border": 4, "card_shadow": [0.35, Vector2(0, 8), 2], "row_radius": 22,
			"row_border": 3, "bar_radius": 26, "bar_border": 3, "field_radius": 22, "field_border": 3,
			"pill_radius": 999, "pill_border": 3, "tip_radius": 16, "title_outline": 16,
			"title_shadow": [0.6, 6],
		},
		"icons": {"family": "cute", "plate": "circle", "plate_fill": Color("fff0f6"), "plate_line": Color("3a1030"), "line": 0.08},
		"dashboard": {
			"label": "Bubblegum Pink", "deco": "confetti",
			"tint_top": Color("ffc4dc"), "tint_top_a": 0.4, "tint_bottom": Color("fff0f6"),
			"tint_bottom_a": 0.75, "accent": Color("ff4fa3"), "accent2": Color("c2185b"),
			"card": Color("fff0f6"),
		},
	},
	"kawaii": {
		"name": "Kawaii Pastel",
		"blurb": "Lavender, mint and peach, very round.",
		"desc": "Lavender, mint and peach in soft, very round shapes with bouncy lettering.",
		"rarity": "rare", "collection": "magical_sparkle", "swatch": [Color("c9b3f5"), Color("9fe3c9"), Color("ffc9a8")],
		"colors": {
			"ink": Color("3b2f57"), "paper": Color("f7f2ff"), "surface": Color("fffdff"),
			"muted": Color("655986"), "line": Color("8f7fbf"), "outline": Color("3b2f57"),
			"yellow": Color("ffe08a"), "red": Color("a8264d"), "silver": Color("d6cfe6"),
			"focus": Color("8f6fd0"), "glow": Color("f7f2ff"), "title": Color("ffffff"),
		},
		"buttons": {
			"Primary": [Color("c9b3f5"), Color("3b2f57")], "Secondary": [Color("9fe3c9"), Color("3b2f57")],
			"Accent": [Color("ffc9a8"), Color("3b2f57")], "Success": [Color("8fd9b6"), Color("3b2f57")],
			"Danger": [Color("f28ba8"), Color("3b2f57")], "Ghost": [Color("f7f2ff"), Color("3b2f57")],
		},
		"fonts": {
			"display": {"path": FONTS + "sniglet/Sniglet-ExtraBold.ttf", "scale": 0.82},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "candy", "button_radius": 999, "button_border": 2, "button_line": Color("8f7fbf"),
			"lip": 6, "text_outline": 0, "card_radius": 36, "card_border": 2,
			"card_shadow": [0.3, Vector2(0, 8), 6], "shadow_color": Color("a58bd9"), "row_radius": 24,
			"row_border": 2, "bar_radius": 28, "bar_border": 2, "field_radius": 24, "field_border": 2,
			"pill_radius": 999, "pill_border": 2, "tip_radius": 18, "title_outline": 12,
			"title_shadow": [0.4, 4],
		},
		"icons": {"family": "cute", "plate": "circle", "plate_fill": Color("f7f2ff"), "plate_line": Color("8f7fbf"), "line": 0.06},
		"dashboard": {
			"label": "Kawaii Pastel", "deco": "petals",
			"tint_top": Color("e6dcff"), "tint_top_a": 0.4, "tint_bottom": Color("f7f2ff"),
			"tint_bottom_a": 0.75, "accent": Color("c9b3f5"), "accent2": Color("5fb894"),
			"card": Color("f7f2ff"),
		},
	},
	"strawberry": {
		"name": "Strawberry Milk",
		"blurb": "Milky pink, strawberry red, leaf green.",
		"desc": "Milky pink with strawberry red and a sprig of leaf green, finished in a sweet script.",
		"rarity": "rare", "collection": "cute_candy", "swatch": [Color("e5485f"), Color("fff5f3"), Color("5aa65a")],
		"colors": {
			"ink": Color("3d1a24"), "paper": Color("fff5f3"), "surface": Color("ffffff"),
			"muted": Color("74505b"), "line": Color("c9707f"), "outline": Color("3d1a24"),
			"yellow": Color("ffe0a3"), "red": Color("b3203a"), "silver": Color("ecd3d6"),
			"focus": Color("e5485f"), "glow": Color("fff5f3"), "title": Color("ffffff"),
			"title_outline": Color("b3203a"),
		},
		"buttons": {
			"Primary": [Color("e5485f"), Color("ffffff")], "Secondary": [Color("5aa65a"), Color("3d1a24")],
			"Accent": [Color("ffe0a3"), Color("3d1a24")], "Success": [Color("3f8f5c"), Color("ffffff")],
			"Danger": [Color("b3203a"), Color("ffffff")], "Ghost": [Color("fff5f3"), Color("3d1a24")],
		},
		"fonts": {
			"display": {"path": FONTS + "pacifico/Pacifico-Regular.ttf", "scale": 0.86, "spacing": [-6, -3], "nudge": 1.3},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "candy", "button_radius": 20, "button_border": 2, "button_line": Color("9c2a3c"),
			"lip": 6, "text_outline": 0, "card_radius": 26, "card_border": 3,
			"card_shadow": [0.25, Vector2(0, 8), 6], "shadow_color": Color("e5485f"), "row_radius": 18,
			"row_border": 2, "bar_radius": 22, "bar_border": 2, "field_radius": 18, "field_border": 2,
			"pill_radius": 999, "pill_border": 2, "tip_radius": 14, "title_outline": 10,
			"title_shadow": [0.35, 4],
		},
		"icons": {"family": "cute", "plate": "circle", "plate_fill": Color("fff5f3"), "plate_line": Color("c9707f")},
		"dashboard": {
			"label": "Strawberry Milk", "deco": "petals",
			"tint_top": Color("ffd1da"), "tint_top_a": 0.4, "tint_bottom": Color("fff5f3"),
			"tint_bottom_a": 0.75, "accent": Color("e5485f"), "accent2": Color("5aa65a"),
			"card": Color("fff5f3"),
		},
	},
	"holly_jolly": {
		"name": "Holly Jolly",
		"blurb": "Red, green and gold, with snow.",
		"desc": "Berry red, pine green and gold trim with swashy lettering and falling snow. Maligayang Pasko!",
		"rarity": "epic", "season": "christmas", "swatch": [Color("c8102e"), Color("1e6b3a"), Color("f2c14e")],
		"colors": {
			"ink": Color("1f2a1c"), "paper": Color("fbf7ee"), "surface": Color("ffffff"),
			"muted": Color("565b4e"), "line": Color("b8862b"), "outline": Color("1a1410"),
			"yellow": Color("f2c14e"), "red": Color("b3121f"), "silver": Color("c8cdc4"),
			"focus": Color("c8102e"), "glow": Color("fbf7ee"), "title": Color("ffffff"),
			"title_outline": Color("7a0d16"),
		},
		"buttons": {
			"Primary": [Color("c8102e"), Color("ffffff")], "Secondary": [Color("1e6b3a"), Color("ffffff")],
			"Accent": [Color("f2c14e"), Color("1f2a1c")], "Success": [Color("2f7f48"), Color("ffffff")],
			"Danger": [Color("8e0c1a"), Color("ffffff")], "Ghost": [Color("fbf7ee"), Color("1f2a1c")],
		},
		"fonts": {
			"display": {"path": FONTS + "berkshireswash/BerkshireSwash-Regular.ttf", "scale": 0.92, "nudge": 0.5},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "candy", "button_radius": 14, "button_border": 3, "button_line": Color("b8862b"),
			"lip": 7, "text_outline": 0, "card_radius": 20, "card_border": 4,
			"card_shadow": [0.4, Vector2(0, 8), 3], "row_radius": 14, "row_border": 2,
			"row_line": Color("d9c9a3"), "bar_radius": 18, "bar_border": 3, "field_radius": 14,
			"field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 12, "title_outline": 14,
			"title_shadow": [0.5, 5],
		},
		"icons": {"family": "christmas", "plate": "circle", "plate_fill": Color("fbf7ee"), "plate_line": Color("b8862b")},
		"dashboard": {
			"label": "Holly Jolly", "deco": "snow",
			"tint_top": Color("7a0d16"), "tint_top_a": 0.35, "tint_bottom": Color("1e6b3a"),
			"tint_bottom_a": 0.4, "accent": Color("c8102e"), "accent2": Color("1e6b3a"),
			"card": Color("fbf7ee"),
		},
	},
	"spooky_night": {
		"name": "Spooky Night",
		"blurb": "Midnight purple and pumpkin orange.",
		"desc": "Midnight purple and pumpkin orange with wobbly corners, dripping lettering and bats. For Halloween and Undas.",
		"rarity": "epic", "season": "halloween", "swatch": [Color("ff7a12"), Color("1d1230"), Color("9b5de5")],
		"colors": {
			"ink": Color("1d1230"), "paper": Color("f4eefa"), "surface": Color("fdfbff"),
			"muted": Color("5a4d70"), "line": Color("3a2263"), "outline": Color("120a20"),
			"yellow": Color("ffb547"), "red": Color("a8102a"), "silver": Color("c9c0d8"),
			"focus": Color("e86a0a"), "glow": Color("1d1230"), "title": Color("ffb547"),
			"title_outline": Color("120a20"),
		},
		"buttons": {
			"Primary": [Color("ff7a12"), Color("1d1230")], "Secondary": [Color("5a2d91"), Color("f4eefa")],
			"Accent": [Color("ffb547"), Color("1d1230")], "Success": [Color("4fa36b"), Color("1d1230")],
			"Danger": [Color("c21f3a"), Color("ffffff")], "Ghost": [Color("f4eefa"), Color("1d1230")],
		},
		"fonts": {
			"display": {"path": FONTS + "creepster/Creepster-Regular.ttf", "scale": 1.04},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "ink", "button_radius": 10, "button_border": 2, "lip": 0, "text_outline": 0,
			"button_shadow": [0.7, Vector2(3, 3), 1], "card_radius": 18, "card_border": 3,
			"card_shadow": [0.7, Vector2(5, 6), 1], "hand_cut": true, "row_radius": 12, "row_border": 2,
			"bar_radius": 14, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 8, "title_outline": 12, "title_shadow": [0.7, 5],
			"title_shadow_color": Color("5a2d91"),
		},
		"icons": {"family": "halloween", "corners": "wobble", "plate": "circle", "plate_fill": Color("fff1c2"), "plate_line": Color("3a2263")},
		"dashboard": {
			"label": "Spooky Night", "deco": "bats",
			"tint_top": Color("120a20"), "tint_top_a": 0.75, "tint_bottom": Color("3a2263"),
			"tint_bottom_a": 0.6, "accent": Color("ff7a12"), "accent2": Color("9b5de5"),
			"card": Color("f4eefa"),
		},
	},
	"harvest_table": {
		"name": "Harvest Table",
		"blurb": "Amber, maple and falling leaves.",
		"desc": "Warm amber and maple with swashy lettering and falling leaves, set for a harvest feast.",
		"rarity": "rare", "season": "thanksgiving", "swatch": [Color("c8641e"), Color("fbf1e2"), Color("7a3b12")],
		"colors": {
			"ink": Color("2e1a0e"), "paper": Color("fbf1e2"), "surface": Color("fffaf2"),
			"muted": Color("6b4f36"), "line": Color("7a4a1f"), "outline": Color("241307"),
			"yellow": Color("f0b13b"), "red": Color("a3301c"), "silver": Color("cdbfa8"),
			"focus": Color("c8641e"), "glow": Color("fbf1e2"), "title": Color("fff4dc"),
			"title_outline": Color("5a2e12"),
		},
		"buttons": {
			"Primary": [Color("c8641e"), Color("ffffff")], "Secondary": [Color("7a3b12"), Color("fff4dc")],
			"Accent": [Color("f0b13b"), Color("2e1a0e")], "Success": [Color("5a7a2a"), Color("ffffff")],
			"Danger": [Color("a3301c"), Color("ffffff")], "Ghost": [Color("fbf1e2"), Color("2e1a0e")],
		},
		"fonts": {
			"display": {"path": FONTS + "berkshireswash/BerkshireSwash-Regular.ttf", "scale": 0.92, "nudge": 0.5},
			"heading": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 800},
			"body": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 12, "button_border": 3, "button_line": Color("7a4a1f"),
			"lip": 7, "text_outline": 0, "card_radius": 16, "card_border": 3,
			"card_shadow": [0.45, Vector2(0, 8), 3], "row_radius": 10, "row_border": 2,
			"row_line": Color("d6b58a"), "bar_radius": 12, "bar_border": 3, "field_radius": 10,
			"field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 10, "title_outline": 14,
			"title_shadow": [0.6, 6],
		},
		"icons": {"family": "harvest", "plate": "circle", "plate_fill": Color("fbf1e2"), "plate_line": Color("7a4a1f")},
		"dashboard": {
			"label": "Harvest Table", "deco": "autumn",
			"tint_top": Color("c8641e"), "tint_top_a": 0.3, "tint_bottom": Color("7a3b12"),
			"tint_bottom_a": 0.45, "accent": Color("c8641e"), "accent2": Color("b07a1e"),
			"card": Color("fbf1e2"),
		},
	},
	"sweetheart": {
		"name": "Sweetheart",
		"blurb": "Rose pink and wine red, with hearts.",
		"desc": "Rose pink and wine red with a love-letter script and hearts floating up. Happy Valentine's!",
		"rarity": "rare", "season": "valentines", "swatch": [Color("e8326a"), Color("fff3f6"), Color("8c1d40")],
		"colors": {
			"ink": Color("3b0d1f"), "paper": Color("fff3f6"), "surface": Color("ffffff"),
			"muted": Color("744759"), "line": Color("8c1d40"), "outline": Color("3b0d1f"),
			"yellow": Color("ffd6a5"), "red": Color("b0103a"), "silver": Color("e8c9d3"),
			"focus": Color("e8326a"), "glow": Color("fff3f6"), "title": Color("ffffff"),
			"title_outline": Color("8c1d40"),
		},
		"buttons": {
			"Primary": [Color("e8326a"), Color("ffffff")], "Secondary": [Color("8c1d40"), Color("ffffff")],
			"Accent": [Color("ffd6a5"), Color("3b0d1f")], "Success": [Color("23896d"), Color("ffffff")],
			"Danger": [Color("b0103a"), Color("ffffff")], "Ghost": [Color("fff3f6"), Color("3b0d1f")],
		},
		"fonts": {
			"display": {"path": FONTS + "pacifico/Pacifico-Regular.ttf", "scale": 0.86, "spacing": [-6, -3], "nudge": 1.3},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "candy", "button_radius": 26, "button_border": 2, "button_line": Color("8c1d40"),
			"lip": 6, "text_outline": 0, "card_radius": 30, "card_border": 3,
			"card_shadow": [0.3, Vector2(0, 8), 6], "shadow_color": Color("e8326a"), "row_radius": 20,
			"row_border": 2, "row_line": Color("e8b3c3"), "bar_radius": 24, "bar_border": 2,
			"field_radius": 20, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 14,
			"title_outline": 10, "title_shadow": [0.35, 4], "title_shadow_color": Color("e8326a"),
		},
		"icons": {"family": "cute", "plate": "circle", "plate_fill": Color("fff3f6"), "plate_line": Color("8c1d40")},
		"dashboard": {
			"label": "Sweetheart", "deco": "hearts",
			"tint_top": Color("ffb3c8"), "tint_top_a": 0.45, "tint_bottom": Color("fff3f6"),
			"tint_bottom_a": 0.75, "accent": Color("e8326a"), "accent2": Color("8c1d40"),
			"card": Color("fff3f6"),
		},
	},
	"red_lantern": {
		"name": "Red Lantern",
		"blurb": "Lantern red and gold, brush lettering.",
		"desc": "Lantern red and lucky gold with brush lettering and glowing lanterns, for the Lunar New Year.",
		"rarity": "epic", "season": "lunar_new_year", "swatch": [Color("c81e1e"), Color("fdf3e3"), Color("e8b43a")],
		"colors": {
			"ink": Color("2a0a0a"), "paper": Color("fdf3e3"), "surface": Color("fffaf0"),
			"muted": Color("6e4a3a"), "line": Color("b8862b"), "outline": Color("2a0a0a"),
			"yellow": Color("f2c14e"), "red": Color("a8201a"), "silver": Color("d8c7a8"),
			"focus": Color("c81e1e"), "glow": Color("5a0e0e"), "title": Color("ffd76a"),
			"title_outline": Color("5a0e0e"),
		},
		"buttons": {
			"Primary": [Color("c81e1e"), Color("ffe6a0")], "Secondary": [Color("7a1010"), Color("ffe6a0")],
			"Accent": [Color("e8b43a"), Color("2a0a0a")], "Success": [Color("2e7d4f"), Color("ffffff")],
			"Danger": [Color("8a0f0f"), Color("ffffff")], "Ghost": [Color("fdf3e3"), Color("2a0a0a")],
		},
		"fonts": {
			"display": {"path": FONTS + "kaushanscript/KaushanScript-Regular.ttf", "spacing": [-3, -1], "nudge": -1.0},
			"heading": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 700, "spacing": [-1, -1]},
			"body": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 600, "spacing": [-1, -1]},
		},
		"shape": {
			"button": "candy", "button_radius": 10, "button_border": 3, "button_line": Color("b8862b"),
			"lip": 7, "text_outline": 0, "card_radius": 14, "card_border": 4,
			"card_shadow": [0.5, Vector2(0, 8), 3], "row_radius": 10, "row_border": 2,
			"row_line": Color("e3c78a"), "bar_radius": 12, "bar_border": 3, "field_radius": 10,
			"field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 10, "title_outline": 12,
			"title_shadow": [0.6, 5],
		},
		"icons": {"family": "lunar", "fill": Color("ffe6a0"), "plate": "circle", "plate_fill": Color("c81e1e"), "plate_line": Color("e8b43a")},
		"dashboard": {
			"label": "Red Lantern", "deco": "lanterns",
			"tint_top": Color("5a0e0e"), "tint_top_a": 0.55, "tint_bottom": Color("c81e1e"),
			"tint_bottom_a": 0.35, "accent": Color("c81e1e"), "accent2": Color("b8862b"),
			"card": Color("fdf3e3"),
		},
	},
	"spring_bloom": {
		"name": "Spring Bloom",
		"blurb": "Blossom pink and fresh leaf green.",
		"desc": "Blossom pink and fresh leaf green with petals on the breeze. For Easter and the start of summer.",
		"rarity": "rare", "season": "summer", "swatch": [Color("f28cb1"), Color("f8fbef"), Color("7fbf5a")],
		"colors": {
			"ink": Color("25311f"), "paper": Color("f8fbef"), "surface": Color("ffffff"),
			"muted": Color("53604a"), "line": Color("5f8f4e"), "outline": Color("25311f"),
			"yellow": Color("ffe066"), "red": Color("a82a37"), "silver": Color("cfd8c4"),
			"focus": Color("d9608c"), "glow": Color("f8fbef"), "title": Color("ffffff"),
			"title_outline": Color("4a6b3a"),
		},
		"buttons": {
			"Primary": [Color("f28cb1"), Color("25311f")], "Secondary": [Color("7fbf5a"), Color("25311f")],
			"Accent": [Color("ffe066"), Color("25311f")], "Success": [Color("3f8a3a"), Color("ffffff")],
			"Danger": [Color("d9475a"), Color("25311f")], "Ghost": [Color("f8fbef"), Color("25311f")],
		},
		"fonts": {
			"display": {"path": FONTS + "sniglet/Sniglet-ExtraBold.ttf", "scale": 0.82},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "candy", "button_radius": 999, "button_border": 2, "button_line": Color("5f8f4e"),
			"lip": 6, "text_outline": 0, "card_radius": 28, "card_border": 3,
			"card_shadow": [0.25, Vector2(0, 8), 4], "shadow_color": Color("5f8f4e"), "row_radius": 20,
			"row_border": 2, "row_line": Color("b9d3a3"), "bar_radius": 22, "bar_border": 2,
			"field_radius": 20, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 14,
			"title_outline": 12, "title_shadow": [0.4, 4],
		},
		"icons": {"family": "spring", "plate": "circle", "plate_fill": Color("f8fbef"), "plate_line": Color("5f8f4e")},
		"dashboard": {
			"label": "Spring Bloom", "deco": "petals",
			"tint_top": Color("ffd6e5"), "tint_top_a": 0.35, "tint_bottom": Color("f8fbef"),
			"tint_bottom_a": 0.7, "accent": Color("f28cb1"), "accent2": Color("7fbf5a"),
			"card": Color("f8fbef"),
		},
	},
	"fiesta": {
		"name": "Fiesta",
		"blurb": "Banderitas colours and a festive script.",
		"desc": "Banderitas pink, teal and sunshine yellow with a festive script and bunting overhead. Mabuhay ang fiesta!",
		"rarity": "rare", "collection": "philippine_myths", "swatch": [Color("ff3d7f"), Color("00a6a6"), Color("ffcf3f")],
		"colors": {
			"ink": Color("21183a"), "paper": Color("fff8ea"), "surface": Color("ffffff"),
			"muted": Color("5e5677"), "line": Color("21183a"), "outline": Color("21183a"),
			"yellow": Color("ffcf3f"), "red": Color("c21d4b"), "silver": Color("d5cde6"),
			"focus": Color("ff3d7f"), "glow": Color("fff8ea"), "title": Color("ffffff"),
		},
		"buttons": {
			"Primary": [Color("ff3d7f"), Color("ffffff")], "Secondary": [Color("00a6a6"), Color("ffffff")],
			"Accent": [Color("ffcf3f"), Color("21183a")], "Success": [Color("27a35a"), Color("ffffff")],
			"Danger": [Color("c21d4b"), Color("ffffff")], "Ghost": [Color("fff8ea"), Color("21183a")],
		},
		"fonts": {
			"display": {"path": FONTS + "pacifico/Pacifico-Regular.ttf", "scale": 0.86, "spacing": [-6, -3], "nudge": 1.3},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "candy", "button_radius": 16, "button_border": 3, "lip": 7, "text_outline": 5,
			"card_radius": 22, "card_border": 4, "card_shadow": [0.35, Vector2(0, 8), 2], "row_radius": 16,
			"row_border": 3, "bar_radius": 20, "bar_border": 3, "field_radius": 14, "field_border": 3,
			"pill_radius": 999, "pill_border": 3, "tip_radius": 12, "title_outline": 14,
			"title_shadow": [0.6, 6],
		},
		"icons": {"family": "filipino", "line": 0.08},
		"dashboard": {
			"label": "Fiesta", "deco": "bunting",
			"tint_top": Color("fff1c7"), "tint_top_a": 0.3, "tint_bottom": Color("fff8ea"),
			"tint_bottom_a": 0.7, "accent": Color("ff3d7f"), "accent2": Color("00a6a6"),
			"card": Color("fff8ea"),
		},
	},
	"jeepney": {
		"name": "Jeepney",
		"blurb": "Chrome trim, bold paint, sign lettering.",
		"desc": "Chrome trim, bold paint and hand-sign lettering, straight off the King of the Road.",
		"rarity": "epic", "collection": "philippine_myths", "swatch": [Color("e11d48"), Color("c0c7d0"), Color("1d4ed8")],
		"colors": {
			"ink": Color("14181f"), "paper": Color("eef1f4"), "surface": Color("fbfcfd"),
			"muted": Color("4b5563"), "line": Color("14181f"), "outline": Color("14181f"),
			"yellow": Color("ffd23f"), "red": Color("b91c1c"), "silver": Color("c0c7d0"),
			"focus": Color("e11d48"), "glow": Color("eef1f4"), "title": Color("ffd23f"),
		},
		"buttons": {
			"Primary": [Color("e11d48"), Color("ffffff")], "Secondary": [Color("1d4ed8"), Color("ffffff")],
			"Accent": [Color("ffd23f"), Color("14181f")], "Success": [Color("15803d"), Color("ffffff")],
			"Danger": [Color("991b1b"), Color("ffffff")], "Ghost": [Color("eef1f4"), Color("14181f")],
		},
		"fonts": {
			"display": {"path": FONTS + "bungee/Bungee-Regular.ttf", "scale": 0.78, "nudge": -0.4},
			"heading": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
			"body": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
		},
		"shape": {
			"button": "candy", "button_radius": 12, "button_border": 3, "button_line": Color("9aa3ae"),
			"lip": 7, "text_outline": 0, "card_radius": 14, "card_border": 4,
			"card_shadow": [0.45, Vector2(0, 8), 2], "row_radius": 10, "row_border": 2, "bar_radius": 12,
			"bar_border": 3, "field_radius": 10, "field_border": 2, "pill_radius": 999, "pill_border": 2,
			"tip_radius": 10, "title_outline": 12, "title_shadow": [0.7, 5],
			"title_shadow_color": Color("e11d48"),
		},
		"icons": {"family": "filipino", "plate": "circle", "plate_fill": Color("c0c7d0"), "plate_line": Color("14181f")},
		"dashboard": {
			"label": "Jeepney", "deco": "sun",
			"tint_top": Color("1d4ed8"), "tint_top_a": 0.25, "tint_bottom": Color("eef1f4"),
			"tint_bottom_a": 0.7, "accent": Color("e11d48"), "accent2": Color("1d4ed8"),
			"card": Color("eef1f4"),
		},
	},
	"capiz_narra": {
		"name": "Capiz & Narra",
		"blurb": "Narra wood and pearly capiz panels.",
		"desc": "Warm narra wood and pearly capiz-shell panels with engraved capitals, like a grand old ancestral house.",
		"rarity": "legendary", "collection": "philippine_myths", "swatch": [Color("8a4b22"), Color("f6f1ea"), Color("e0b25a")],
		"colors": {
			"ink": Color("2b170c"), "paper": Color("f6f1ea"), "surface": Color("fffdfa"),
			"muted": Color("6b5444"), "line": Color("b08a6a"), "outline": Color("2b170c"),
			"yellow": Color("e0b25a"), "red": Color("9b2a1c"), "silver": Color("d8d0c6"),
			"focus": Color("a0673a"), "glow": Color("3d1f0e"), "title": Color("f6f1ea"),
			"title_outline": Color("3d1f0e"),
		},
		"buttons": {
			"Primary": [Color("8a4b22"), Color("f6f1ea")], "Secondary": [Color("5c3218"), Color("f6f1ea")],
			"Accent": [Color("e0b25a"), Color("2b170c")], "Success": [Color("3f6b47"), Color("f6f1ea")],
			"Danger": [Color("9b2a1c"), Color("f6f1ea")], "Ghost": [Color("f6f1ea"), Color("2b170c")],
		},
		"fonts": {
			"display": {"path": FONTS + "cinzel/Cinzel-Variable.ttf", "wght": 800, "scale": 0.86, "spacing": [-2, -2], "nudge": -1.0},
			"heading": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 700, "spacing": [-1, -1]},
			"body": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 500, "spacing": [-1, -1]},
		},
		"shape": {
			"button": "candy", "button_radius": 10, "button_border": 2, "button_line": Color("5c3218"),
			"lip": 6, "text_outline": 0, "card_radius": 14, "card_border": 2,
			"card_shadow": [0.3, Vector2(0, 6), 10], "row_radius": 10, "row_border": 1,
			"row_line": Color("d9cdbf"), "bar_radius": 12, "bar_border": 2, "field_radius": 10,
			"field_border": 1, "field_line": Color("b08a6a"), "pill_radius": 999, "pill_border": 1,
			"tip_radius": 10, "title_outline": 12, "title_shadow": [0.6, 5],
		},
		"icons": {"family": "filipino", "fill": Color("fffdfa"), "plate": "circle", "plate_fill": Color("f6f1ea"), "plate_line": Color("a0673a")},
		"dashboard": {
			"label": "Capiz & Narra", "deco": "fireflies",
			"tint_top": Color("3d1f0e"), "tint_top_a": 0.6, "tint_bottom": Color("8a4b22"),
			"tint_bottom_a": 0.35, "accent": Color("8a4b22"), "accent2": Color("a87d34"),
			"card": Color("f6f1ea"),
		},
	},
	"sampaguita": {
		"name": "Sampaguita",
		"blurb": "Jasmine white and leaf green.",
		"desc": "Jasmine white and soft leaf green with gentle rounded lettering. Calm, fresh and fragrant.",
		"rarity": "rare", "collection": "philippine_myths", "swatch": [Color("2f7d43"), Color("fbfdf8"), Color("f3df8a")],
		"colors": {
			"ink": Color("1f3324"), "paper": Color("fbfdf8"), "surface": Color("ffffff"),
			"muted": Color("4d5f4c"), "line": Color("b9d3ae"), "outline": Color("1f3324"),
			"yellow": Color("f3df8a"), "red": Color("a8323e"), "silver": Color("d5ddd0"),
			"focus": Color("3f8a4a"), "glow": Color("fbfdf8"), "title": Color("ffffff"),
			"title_outline": Color("2f6b3a"),
		},
		"buttons": {
			"Primary": [Color("2f7d43"), Color("ffffff")], "Secondary": [Color("6aa86f"), Color("1f3324")],
			"Accent": [Color("f3df8a"), Color("1f3324")], "Success": [Color("3a8a4c"), Color("ffffff")],
			"Danger": [Color("a8323e"), Color("ffffff")], "Ghost": [Color("f4f8f0"), Color("1f3324")],
		},
		"fonts": {
			"display": {"path": FONTS + "comfortaa/Comfortaa-Variable.ttf", "wght": 700, "scale": 0.86, "nudge": -1.3},
			"heading": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 800, "spacing": [-3, -2]},
			"body": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 600, "spacing": [-2, -2]},
		},
		"shape": {
			"button": "flat", "button_radius": 18, "button_border": 0, "lip": 0, "text_outline": 0,
			"button_shadow": [0.12, Vector2(0, 3), 6], "ghost_border": 1, "card_radius": 24,
			"card_border": 1, "card_shadow": [0.14, Vector2(0, 10), 16], "row_radius": 14, "row_border": 1,
			"bar_radius": 18, "bar_border": 1, "field_radius": 12, "field_border": 1,
			"field_line": Color("a9c49c"), "pill_radius": 999, "pill_border": 0, "tip_radius": 10,
			"title_outline": 8, "title_shadow": [0.3, 3],
		},
		"icons": {"family": "filipino", "line": 0.05},
		"dashboard": {
			"label": "Sampaguita", "deco": "fireflies",
			"tint_top": Color("eef6e9"), "tint_top_a": 0.3, "tint_bottom": Color("fbfdf8"),
			"tint_bottom_a": 0.75, "accent": Color("2f7d43"), "accent2": Color("5f9a64"),
			"card": Color("fbfdf8"),
		},
	},
	"pinoy_pop": {
		"name": "Pinoy Pop",
		"blurb": "Bold blue, red and sunshine yellow.",
		"desc": "Bold blue, red and sunshine yellow with chunky lettering, as loud and proud as a street party.",
		"rarity": "rare", "collection": "philippine_myths", "swatch": [Color("0038a8"), Color("ce1126"), Color("ffd400")],
		"colors": {
			"ink": Color("15122b"), "paper": Color("fffaf0"), "surface": Color("ffffff"),
			"muted": Color("554e6e"), "line": Color("15122b"), "outline": Color("15122b"),
			"yellow": Color("ffd400"), "red": Color("b80f22"), "silver": Color("d8d4e6"),
			"focus": Color("0038a8"), "glow": Color("fffaf0"), "title": Color("ffd400"),
		},
		"buttons": {
			"Primary": [Color("0038a8"), Color("ffffff")], "Secondary": [Color("ce1126"), Color("ffffff")],
			"Accent": [Color("ffd400"), Color("15122b")], "Success": [Color("00a676"), Color("15122b")],
			"Danger": [Color("9e0b1f"), Color("ffffff")], "Ghost": [Color("fffaf0"), Color("15122b")],
		},
		"fonts": {
			"heading": {"path": "res://assets/fonts/LilitaOne-Regular.ttf"},
			"body": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
		},
		"shape": {
			"button": "flat", "button_radius": 10, "button_border": 3, "lip": 0, "text_outline": 0,
			"button_shadow": [1.0, Vector2(4, 4), 1], "card_radius": 14, "card_border": 3,
			"card_shadow": [1.0, Vector2(6, 6), 1], "row_radius": 10, "row_border": 3, "bar_radius": 12,
			"bar_border": 3, "field_radius": 10, "field_border": 3, "pill_radius": 999, "pill_border": 3,
			"tip_radius": 10, "title_outline": 14, "title_shadow": [1.0, 6],
		},
		"icons": {"family": "filipino", "line": 0.09},
		"dashboard": {
			"label": "Pinoy Pop", "deco": "confetti",
			"tint_top": Color("0038a8"), "tint_top_a": 0.2, "tint_bottom": Color("fffaf0"),
			"tint_bottom_a": 0.7, "accent": Color("0038a8"), "accent2": Color("ce1126"),
			"card": Color("fffaf0"),
		},
	},
	"bahay_kubo": {
		"name": "Bahay Kubo",
		"blurb": "Bamboo green and nipa straw.",
		"desc": "Bamboo green and nipa straw with woven, hand-cut corners, as homey as a little house in the field.",
		"rarity": "rare", "collection": "philippine_myths", "swatch": [Color("6b8e23"), Color("f7f0d8"), Color("8a6a2a")],
		"colors": {
			"ink": Color("2a2410"), "paper": Color("f7f0d8"), "surface": Color("fffbea"),
			"muted": Color("5e5636"), "line": Color("8a7a3a"), "outline": Color("2a2410"),
			"yellow": Color("e6c35c"), "red": Color("a0311d"), "silver": Color("d6cfae"),
			"focus": Color("5f7f1f"), "glow": Color("f7f0d8"), "title": Color("fffbea"),
			"title_outline": Color("4a4018"),
		},
		"buttons": {
			"Primary": [Color("5f7f1f"), Color("ffffff")], "Secondary": [Color("8a6a2a"), Color("fffbea")],
			"Accent": [Color("e6c35c"), Color("2a2410")], "Success": [Color("4f7a2a"), Color("ffffff")],
			"Danger": [Color("a0311d"), Color("ffffff")], "Ghost": [Color("f7f0d8"), Color("2a2410")],
		},
		"fonts": {
			"heading": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 800, "nudge": -0.6},
			"body": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 500},
		},
		"shape": {
			"button": "ink", "button_radius": 10, "button_border": 2, "lip": 0, "text_outline": 0,
			"button_shadow": [0.6, Vector2(3, 3), 1], "card_radius": 16, "card_border": 3,
			"card_shadow": [0.55, Vector2(5, 6), 1], "hand_cut": true, "row_radius": 12, "row_border": 2,
			"bar_radius": 14, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 8, "title_outline": 12, "title_shadow": [0.5, 4],
		},
		"icons": {"family": "filipino", "corners": "wobble"},
		"dashboard": {
			"label": "Bahay Kubo", "deco": "leaves",
			"tint_top": Color("6b8e23"), "tint_top_a": 0.3, "tint_bottom": Color("f7f0d8"),
			"tint_bottom_a": 0.7, "accent": Color("6b8e23"), "accent2": Color("9a7a2a"),
			"card": Color("f7f0d8"),
		},
	},
	"comic": {
		"name": "Comic Book",
		"blurb": "Bold ink, primary colours, KAPOW.",
		"desc": "Thick ink outlines, primary colours, hard drop shadows and punchy lettering. KAPOW!",
		"rarity": "epic", "collection": "comic_hero", "swatch": [Color("ff2e2e"), Color("ffe500"), Color("0066ff")],
		"colors": {
			"ink": Color("111111"), "paper": Color("fffdf2"), "surface": Color("ffffff"),
			"muted": Color("4a4a4a"), "line": Color("111111"), "outline": Color("111111"),
			"yellow": Color("ffe500"), "red": Color("c4001a"), "silver": Color("d0d0d0"),
			"focus": Color("0066ff"), "glow": Color("fffdf2"), "title": Color("ffe500"),
		},
		"buttons": {
			"Primary": [Color("ff2e2e"), Color("ffffff")], "Secondary": [Color("0066ff"), Color("ffffff")],
			"Accent": [Color("ffe500"), Color("111111")], "Success": [Color("00a046"), Color("ffffff")],
			"Danger": [Color("c4001a"), Color("ffffff")], "Ghost": [Color("fffdf2"), Color("111111")],
		},
		"fonts": {
			"display": {"path": FONTS + "bangers/Bangers-Regular.ttf", "scale": 1.12, "nudge": -0.5},
			"heading": {"path": FONTS + "bangers/Bangers-Regular.ttf"},
			"body": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
		},
		"shape": {
			"button": "flat", "button_radius": 4, "button_border": 3, "lip": 0, "text_outline": 5,
			"button_shadow": [1.0, Vector2(4, 4), 1], "card_radius": 4, "card_border": 4,
			"card_shadow": [1.0, Vector2(7, 7), 1], "row_radius": 4, "row_border": 3, "bar_radius": 4,
			"bar_border": 3, "field_radius": 4, "field_border": 3, "pill_radius": 4, "pill_border": 3,
			"tip_radius": 4, "title_outline": 14, "title_shadow": [1.0, 7],
		},
		"icons": {"plate": "burst", "plate_fill": Color("ffe500"), "plate_line": Color("111111"), "line": 0.1},
		"dashboard": {
			"label": "Comic Book", "deco": "stars",
			"tint_top": Color("ffe500"), "tint_top_a": 0.2, "tint_bottom": Color("fffdf2"),
			"tint_bottom_a": 0.7, "accent": Color("ff2e2e"), "accent2": Color("0066ff"),
			"card": Color("fffdf2"),
		},
	},
	"chalkboard": {
		"name": "Chalkboard",
		"blurb": "Board green, chalk white, hand lettering.",
		"desc": "Board green and slate with chalk-white hand lettering and notes pinned up in class.",
		"rarity": "rare", "collection": "classics", "swatch": [Color("2f5d48"), Color("eef1e8"), Color("f4e27a")],
		"colors": {
			"ink": Color("1e2b24"), "paper": Color("eef1e8"), "surface": Color("f8faf4"),
			"muted": Color("4b5951"), "line": Color("2f4a3c"), "outline": Color("13201a"),
			"yellow": Color("f4e27a"), "red": Color("a0303b"), "silver": Color("c9d1c6"),
			"focus": Color("2f6b4f"), "glow": Color("1f3b2e"), "title": Color("f4f4ec"),
			"title_outline": Color("1f3b2e"),
		},
		"buttons": {
			"Primary": [Color("2f5d48"), Color("f4f4ec")], "Secondary": [Color("4a5560"), Color("f4f4ec")],
			"Accent": [Color("f4e27a"), Color("1e2b24")], "Success": [Color("3a7553"), Color("ffffff")],
			"Danger": [Color("a0303b"), Color("ffffff")], "Ghost": [Color("eef1e8"), Color("1e2b24")],
		},
		"fonts": {
			"display": {"path": FONTS + "gochihand/GochiHand-Regular.ttf", "scale": 1.1, "nudge": -0.3},
			"heading": {"path": FONTS + "gochihand/GochiHand-Regular.ttf"},
			"body": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
		},
		"shape": {
			"button": "ink", "button_radius": 8, "button_border": 2, "lip": 0, "text_outline": 0,
			"button_shadow": [0.35, Vector2(2, 3), 1], "card_radius": 12, "card_border": 2,
			"card_shadow": [0.35, Vector2(0, 6), 4], "hand_cut": true, "row_radius": 10, "row_border": 2,
			"bar_radius": 12, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 8, "title_outline": 12, "title_shadow": [0.4, 4],
		},
		"icons": {"fill": Color("f4f4ec"), "corners": "wobble"},
		"dashboard": {
			"label": "Chalkboard", "deco": "fireflies",
			"tint_top": Color("1f3b2e"), "tint_top_a": 0.75, "tint_bottom": Color("2f5d48"),
			"tint_bottom_a": 0.6, "accent": Color("f4e27a"), "accent2": Color("2f5d48"),
			"card": Color("eef1e8"),
		},
	},
	"blueprint": {
		"name": "Blueprint",
		"blurb": "Drafting blue and architect lettering.",
		"desc": "Drafting-table blues, crisp edges and architect lettering over a glowing grid.",
		"rarity": "rare", "collection": "classics", "swatch": [Color("1f5fbf"), Color("eaf2fb"), Color("0d2547")],
		"colors": {
			"ink": Color("0d2547"), "paper": Color("eaf2fb"), "surface": Color("f7fbff"),
			"muted": Color("3f5878"), "line": Color("2f5d94"), "outline": Color("0d2547"),
			"yellow": Color("ffd166"), "red": Color("b3261e"), "silver": Color("bfcde0"),
			"focus": Color("1f6fd1"), "glow": Color("123a6b"), "title": Color("ffffff"),
			"title_outline": Color("0d2547"),
		},
		"buttons": {
			"Primary": [Color("1f5fbf"), Color("ffffff")], "Secondary": [Color("0d2547"), Color("ffffff")],
			"Accent": [Color("ffd166"), Color("0d2547")], "Success": [Color("2a7f50"), Color("ffffff")],
			"Danger": [Color("b3261e"), Color("ffffff")], "Ghost": [Color("eaf2fb"), Color("0d2547")],
		},
		"fonts": {
			"display": {"path": FONTS + "architectsdaughter/ArchitectsDaughter-Regular.ttf", "spacing": [-2, -2], "nudge": -1.2},
			"heading": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
			"body": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
		},
		"shape": {
			"button": "flat", "button_radius": 4, "button_border": 2, "button_line": Color("0d2547"),
			"lip": 0, "text_outline": 0, "button_shadow": [0.25, Vector2(0, 3), 4], "card_radius": 6,
			"card_border": 2, "card_shadow": [0.3, Vector2(0, 4), 6], "row_radius": 4, "row_border": 1,
			"bar_radius": 6, "bar_border": 2, "field_radius": 4, "field_border": 2, "pill_radius": 4,
			"pill_border": 1, "tip_radius": 4, "title_outline": 10, "title_shadow": [0.4, 3],
		},
		"icons": {"fill": Color("eaf2fb"), "line": 0.05},
		"dashboard": {
			"label": "Blueprint", "deco": "neon",
			"tint_top": Color("123a6b"), "tint_top_a": 0.75, "tint_bottom": Color("1f5fbf"),
			"tint_bottom_a": 0.5, "accent": Color("1f5fbf"), "accent2": Color("2f5d94"),
			"card": Color("eaf2fb"),
		},
	},
	"ocean_breeze": {
		"name": "Ocean Breeze",
		"blurb": "Lagoon teal and warm sand.",
		"desc": "Lagoon teal and warm sand with smooth pebble buttons and rounded lettering. Beach day!",
		"rarity": "rare", "collection": "ocean_water", "swatch": [Color("128a9e"), Color("f2fbfb"), Color("ffd98a")],
		"colors": {
			"ink": Color("0f2e3a"), "paper": Color("f2fbfb"), "surface": Color("ffffff"),
			"muted": Color("466270"), "line": Color("3a9aa8"), "outline": Color("0f2e3a"),
			"yellow": Color("ffd98a"), "red": Color("a82838"), "silver": Color("c4d8dc"),
			"focus": Color("128a9e"), "glow": Color("e3f6f7"), "title": Color("ffffff"),
			"title_outline": Color("0f4d5c"),
		},
		"buttons": {
			"Primary": [Color("128a9e"), Color("ffffff")], "Secondary": [Color("0f4d5c"), Color("ffffff")],
			"Accent": [Color("ffd98a"), Color("0f2e3a")], "Success": [Color("23866a"), Color("ffffff")],
			"Danger": [Color("d9534f"), Color("0f2e3a")], "Ghost": [Color("f2fbfb"), Color("0f2e3a")],
		},
		"fonts": {
			"display": {"path": FONTS + "comfortaa/Comfortaa-Variable.ttf", "wght": 700, "scale": 0.86, "nudge": -1.3},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
		},
		"shape": {
			"button": "flat", "button_radius": 24, "button_border": 0, "lip": 0, "text_outline": 0,
			"button_shadow": [0.2, Vector2(0, 4), 8], "ghost_border": 2, "card_radius": 26,
			"card_border": 2, "card_shadow": [0.18, Vector2(0, 10), 14], "row_radius": 18, "row_border": 1,
			"bar_radius": 22, "bar_border": 2, "field_radius": 18, "field_border": 2, "pill_radius": 999,
			"pill_border": 0, "tip_radius": 14, "title_outline": 10, "title_shadow": [0.3, 3],
		},
		"icons": {"plate": "circle", "plate_fill": Color("f2fbfb"), "plate_line": Color("3a9aa8")},
		"dashboard": {
			"label": "Ocean Breeze", "deco": "fireflies",
			"tint_top": Color("1aa3b8"), "tint_top_a": 0.3, "tint_bottom": Color("f2fbfb"),
			"tint_bottom_a": 0.7, "accent": Color("128a9e"), "accent2": Color("c98a3a"),
			"card": Color("f2fbfb"),
		},
	},
	"frost": {
		"name": "Frost",
		"blurb": "Icy blue, white and crystal edges.",
		"desc": "Icy blue and snow white with crystal-cut edges and crisp lettering, cool all winter long.",
		"rarity": "rare", "collection": "ice_snow", "swatch": [Color("2f78c4"), Color("f3f8fd"), Color("9cc3e6")],
		"colors": {
			"ink": Color("132a40"), "paper": Color("f3f8fd"), "surface": Color("ffffff"),
			"muted": Color("46607a"), "line": Color("7fa8cf"), "outline": Color("132a40"),
			"yellow": Color("ffe9a8"), "red": Color("b3263c"), "silver": Color("c9d6e3"),
			"focus": Color("2f78c4"), "glow": Color("eaf3fb"), "title": Color("ffffff"),
			"title_outline": Color("1f4f7a"),
		},
		"buttons": {
			"Primary": [Color("2f78c4"), Color("ffffff")], "Secondary": [Color("7fb3e6"), Color("132a40")],
			"Accent": [Color("ffe9a8"), Color("132a40")], "Success": [Color("2f8a7a"), Color("ffffff")],
			"Danger": [Color("c23b52"), Color("ffffff")], "Ghost": [Color("f3f8fd"), Color("132a40")],
		},
		"fonts": {
			"display": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 800, "scale": 0.94, "spacing": [-3, -2]},
			"heading": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 800, "spacing": [-3, -2]},
			"body": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 600, "spacing": [-2, -2]},
		},
		"shape": {
			"button": "chamfer", "button_radius": 8, "button_border": 2, "button_line": Color("5f8fbf"),
			"lip": 6, "text_outline": 0, "card_radius": 14, "card_border": 2,
			"card_shadow": [0.2, Vector2(0, 8), 12], "shadow_color": Color("4f9ae8"), "chamfer": true,
			"row_radius": 8, "row_border": 1, "bar_radius": 10, "bar_border": 2, "field_radius": 8,
			"field_border": 2, "pill_radius": 999, "pill_border": 1, "tip_radius": 8, "title_outline": 10,
			"title_shadow": [0.3, 3],
		},
		"icons": {"corners": "chamfer", "plate": "hex", "plate_fill": Color("f3f8fd"), "plate_line": Color("7fa8cf")},
		"dashboard": {
			"label": "Frost", "deco": "snow",
			"tint_top": Color("cfe6fb"), "tint_top_a": 0.4, "tint_bottom": Color("f3f8fd"),
			"tint_bottom_a": 0.75, "accent": Color("2f78c4"), "accent2": Color("5f8fbf"),
			"card": Color("f3f8fd"),
		},
	},
	# --- World Cultures (WorldCultures): one theme per country ---
	"shrine_vermilion": {
		"name": "Shrine Red",
		"blurb": "Vermilion lacquer, washi cream and gold.",
		"desc": "Vermilion lacquer and washi-paper cream with gold studs and brush-flared lettering, like a shrine gate in spring.",
		"rarity": "legendary", "collection": "world_japan", "swatch": [Color("d8402e"), Color("fbf3e6"), Color("2b2326")],
		"colors": {
			"ink": Color("2a1a18"), "paper": Color("fbf3e6"), "surface": Color("fffaf2"), "muted": Color("6a5048"),
			"line": Color("2a1a18"), "outline": Color("2a1a18"), "yellow": Color("e8b43a"), "red": Color("b8281e"),
			"silver": Color("d8ccc0"), "focus": Color("d8402e"), "glow": Color("fbf3e6"), "title": Color("fff6ea"),
			"title_outline": Color("8a1f14"), "page": Color("f2e4d0"),
		},
		"buttons": {
			"Primary": [Color("d8402e"), Color("ffffff")], "Secondary": [Color("2b2326"), Color("fff6ea")],
			"Accent": [Color("e8b43a"), Color("2a1a18")], "Success": [Color("3f7a4a"), Color("ffffff")],
			"Danger": [Color("9e1f16"), Color("ffffff")], "Ghost": [Color("fbf3e6"), Color("2a1a18")],
		},
		"fonts": {
			"display": {"path": FONTS + "reggaeone/ReggaeOne-Regular.ttf", "scale": 0.88},
			"heading": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 800, "spacing": [-3, -2]},
			"body": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 600, "spacing": [-2, -2]},
		},
		"shape": {
			"button": "candy", "button_radius": 8, "button_border": 3, "button_line": Color("2a1a18"), "lip": 6,
			"text_outline": 0, "card_radius": 10, "card_border": 3, "card_shadow": [0.45, Vector2(0, 6), 1],
			"row_radius": 8, "row_border": 2, "row_line": Color("e6cdb8"), "bar_radius": 10, "bar_border": 3,
			"field_radius": 8, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 8,
			"title_outline": 12, "title_shadow": [0.5, 5],
		},
		"icons": {"fill": Color("fff6ea"), "plate": "circle", "plate_fill": Color("d8402e"), "plate_line": Color("2a1a18")},
		"dashboard": {
			"label": "Shrine Red", "deco": "petals",
			"tint_top": Color("ffd6e2"), "tint_top_a": 0.35, "tint_bottom": Color("fbf3e6"),
			"tint_bottom_a": 0.72, "accent": Color("d8402e"), "accent2": Color("2b2326"),
			"card": Color("fbf3e6"),
		},
	},
	"carnaval": {
		"name": "Carnaval",
		"blurb": "Samba green, sunshine yellow and party pink.",
		"desc": "Samba-school green, sunshine yellow and party pink with chunky bouncing buttons and a big, bold, swinging script. Let the parade begin!",
		"rarity": "legendary", "collection": "world_brazil", "swatch": [Color("0e8a4a"), Color("ffcf1f"), Color("e8246e")],
		"colors": {
			"ink": Color("1d1236"), "paper": Color("fffaf0"), "surface": Color("ffffff"), "muted": Color("5a4e6e"),
			"line": Color("1d1236"), "outline": Color("1d1236"), "yellow": Color("ffcf1f"), "red": Color("c4103a"),
			"silver": Color("dcd6e6"), "focus": Color("e8246e"), "glow": Color("fffaf0"), "title": Color("ffe14a"),
			"title_outline": Color("0a5030"), "page": Color("f4f0dc"),
		},
		"buttons": {
			"Primary": [Color("0e8a4a"), Color("ffffff")], "Secondary": [Color("1f4fc8"), Color("ffffff")],
			"Accent": [Color("ffcf1f"), Color("1d1236")], "Success": [Color("0a7a3e"), Color("ffffff")],
			"Danger": [Color("b0102c"), Color("ffffff")], "Ghost": [Color("fffaf0"), Color("1d1236")],
		},
		"fonts": {
			"display": {"path": FONTS + "shrikhand/Shrikhand-Regular.ttf", "scale": 0.82, "spacing": [-4, -2], "nudge": -2.3},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 20, "button_border": 3, "lip": 7, "text_outline": 5,
			"card_radius": 24, "card_border": 4, "card_shadow": [0.35, Vector2(0, 8), 2], "shadow_color": Color("0e7a42"),
			"row_radius": 16, "row_border": 3, "bar_radius": 20, "bar_border": 3, "field_radius": 14, "field_border": 3,
			"pill_radius": 999, "pill_border": 3, "tip_radius": 12, "title_outline": 14, "title_shadow": [0.6, 6],
			"title_shadow_color": Color("e8246e"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "burst", "plate_fill": Color("ffcf1f"), "plate_line": Color("1d1236"), "line": 0.08},
		"dashboard": {
			"label": "Carnaval", "deco": "confetti",
			"tint_top": Color("0e8a4a"), "tint_top_a": 0.3, "tint_bottom": Color("fffaf0"),
			"tint_bottom_a": 0.7, "accent": Color("e8246e"), "accent2": Color("0e8a4a"),
			"card": Color("fffaf0"),
		},
	},
	"gzhel_winter": {
		"name": "Gzhel & Gold",
		"blurb": "Cobalt-blue porcelain, snow white and gold.",
		"desc": "Snow-white porcelain painted in cobalt blue, trimmed in gold, with fairy-tale lettering out of an old storybook. Cosy as a winter evening.",
		"rarity": "legendary", "collection": "world_russia", "swatch": [Color("1f4fa8"), Color("f8fafe"), Color("e8b43a")],
		"colors": {
			"ink": Color("14214a"), "paper": Color("f8fafe"), "surface": Color("ffffff"), "muted": Color("4a5578"),
			"line": Color("1f4fa8"), "outline": Color("14214a"), "yellow": Color("e8b43a"), "red": Color("b8202e"),
			"silver": Color("c8d0e0"), "focus": Color("1f4fa8"), "glow": Color("eaf0fb"), "title": Color("ffffff"),
			"title_outline": Color("1f4fa8"), "page": Color("e6edf8"),
		},
		"buttons": {
			"Primary": [Color("1f4fa8"), Color("ffffff")], "Secondary": [Color("c8342d"), Color("ffffff")],
			"Accent": [Color("e8b43a"), Color("14214a")], "Success": [Color("2a7a4a"), Color("ffffff")],
			"Danger": [Color("9e1a2a"), Color("ffffff")], "Ghost": [Color("f8fafe"), Color("14214a")],
		},
		"fonts": {
			"display": {"path": FONTS + "ruslandisplay/RuslanDisplay-Regular.ttf", "scale": 0.92, "nudge": 2.2},
			"heading": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 700, "spacing": [-1, -1]},
			"body": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 600, "spacing": [-1, -1]},
		},
		"shape": {
			"button": "flat", "button_radius": 14, "button_border": 2, "button_line": Color("e8b43a"), "lip": 0,
			"text_outline": 0, "button_shadow": [0.35, Vector2(0, 3), 4],
			"card_radius": 22, "card_border": 3, "card_shadow": [0.25, Vector2(0, 8), 10], "shadow_color": Color("1f4fa8"),
			"row_radius": 14, "row_border": 2, "row_line": Color("c8d6f0"), "bar_radius": 16, "bar_border": 2,
			"field_radius": 12, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 12,
			"title_outline": 12, "title_shadow": [0.5, 5],
		},
		"icons": {"fill": Color("ffffff"), "plate": "circle", "plate_fill": Color("1f4fa8"), "plate_line": Color("e8b43a")},
		"dashboard": {
			"label": "Gzhel & Gold", "deco": "snow",
			"tint_top": Color("1f4fa8"), "tint_top_a": 0.28, "tint_bottom": Color("f8fafe"),
			"tint_bottom_a": 0.72, "accent": Color("1f4fa8"), "accent2": Color("e8b43a"),
			"card": Color("f8fafe"),
		},
	},
	"kampung": {
		"name": "Kampung Gold",
		"blurb": "Songket maroon, woven gold and hibiscus red.",
		"desc": "Deep songket maroon woven with gold, river teal and hibiscus red, with round, friendly hand-painted lettering. Selamat datang!",
		"rarity": "legendary", "collection": "world_malaysia", "swatch": [Color("8a1a2e"), Color("fdf6e8"), Color("d8a83a")],
		"colors": {
			"ink": Color("2a1018"), "paper": Color("fdf6e8"), "surface": Color("fffbf2"), "muted": Color("6a4a50"),
			"line": Color("8a1a2e"), "outline": Color("2a1018"), "yellow": Color("e8b43a"), "red": Color("b0182e"),
			"silver": Color("e0d4c8"), "focus": Color("1f8a82"), "glow": Color("fdf6e8"), "title": Color("ffe08a"),
			"title_outline": Color("6a1222"), "page": Color("f2e6d2"),
		},
		"buttons": {
			"Primary": [Color("8a1a2e"), Color("ffe8a8")], "Secondary": [Color("1f7a74"), Color("ffffff")],
			"Accent": [Color("e8b43a"), Color("2a1018")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("c8182e"), Color("ffffff")], "Ghost": [Color("fdf6e8"), Color("2a1018")],
		},
		"fonts": {
			"display": {"path": FONTS + "kavoon/Kavoon-Regular.ttf", "scale": 0.84, "spacing": [-3, -2], "nudge": -1.6},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 16, "button_border": 3, "button_line": Color("d8a83a"), "lip": 6,
			"text_outline": 0, "card_radius": 20, "card_border": 3, "card_shadow": [0.4, Vector2(0, 7), 2],
			"shadow_color": Color("6a1222"), "row_radius": 14, "row_border": 2, "row_line": Color("e8cfa0"),
			"bar_radius": 16, "bar_border": 3, "field_radius": 12, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 10, "title_outline": 12, "title_shadow": [0.6, 5],
		},
		"icons": {"fill": Color("ffe8a8"), "plate": "circle", "plate_fill": Color("8a1a2e"), "plate_line": Color("d8a83a")},
		"dashboard": {
			"label": "Kampung Gold", "deco": "leaves",
			"tint_top": Color("1f7a74"), "tint_top_a": 0.3, "tint_bottom": Color("fdf6e8"),
			"tint_bottom_a": 0.72, "accent": Color("8a1a2e"), "accent2": Color("d8a83a"),
			"card": Color("fdf6e8"),
		},
	},
	"batik": {
		"name": "Batik Sogan",
		"blurb": "Sogan brown, indigo and wax-cream batik.",
		"desc": "Warm sogan brown and deep indigo on wax-cream cloth, hand-drawn corners with a printed shadow and graceful curling lettering.",
		"rarity": "legendary", "collection": "world_indonesia", "swatch": [Color("7a4422"), Color("fbf3e4"), Color("26406e")],
		"colors": {
			"ink": Color("2a1a0e"), "paper": Color("fbf3e4"), "surface": Color("fffaf0"), "muted": Color("6a5440"),
			"line": Color("6a4022"), "outline": Color("2a1a0e"), "yellow": Color("d8a43a"), "red": Color("a8281e"),
			"silver": Color("d8ccb8"), "focus": Color("26406e"), "glow": Color("fbf3e4"), "title": Color("fbf3e4"),
			"title_outline": Color("5a3418"), "page": Color("efe2c8"),
		},
		"buttons": {
			"Primary": [Color("7a4422"), Color("fff3d8")], "Secondary": [Color("26406e"), Color("ffffff")],
			"Accent": [Color("d8a43a"), Color("2a1a0e")], "Success": [Color("4a6a2a"), Color("ffffff")],
			"Danger": [Color("a8281e"), Color("ffffff")], "Ghost": [Color("fbf3e4"), Color("2a1a0e")],
		},
		"fonts": {
			"display": {"path": FONTS + "amarante/Amarante-Regular.ttf", "scale": 0.9, "spacing": [-2, -2]},
			"heading": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 800},
			"body": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 600},
		},
		"shape": {
			"button": "ink", "button_radius": 10, "button_border": 2, "lip": 0, "text_outline": 0,
			"button_shadow": [0.7, Vector2(3, 3), 1], "card_radius": 16, "card_border": 3,
			"card_shadow": [0.6, Vector2(5, 6), 1], "hand_cut": true, "row_radius": 12, "row_border": 2,
			"bar_radius": 14, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 8, "title_outline": 12, "title_shadow": [0.5, 4],
		},
		"icons": {"fill": Color("fff3d8"), "corners": "wobble", "plate": "stamp", "plate_fill": Color("fbf3e4"), "plate_line": Color("7a4422")},
		"dashboard": {
			"label": "Batik Sogan", "deco": "fireflies",
			"tint_top": Color("7a4422"), "tint_top_a": 0.35, "tint_bottom": Color("fbf3e4"),
			"tint_bottom_a": 0.72, "accent": Color("7a4422"), "accent2": Color("26406e"),
			"card": Color("fbf3e4"),
		},
	},
	"rangoli": {
		"name": "Rangoli",
		"blurb": "Marigold saffron, festival pink and peacock teal.",
		"desc": "Marigold saffron, festival pink and peacock teal with lamp-gold trim and lettering hung from a headline bar. Bright as the festival of lights.",
		"rarity": "legendary", "collection": "world_india", "swatch": [Color("e8701a"), Color("fff6e6"), Color("d81b72")],
		"colors": {
			"ink": Color("2a1028"), "paper": Color("fff6e6"), "surface": Color("fffbf2"), "muted": Color("664a58"),
			"line": Color("2a1028"), "outline": Color("2a1028"), "yellow": Color("ffc23a"), "red": Color("c0142e"),
			"silver": Color("e6d6d0"), "focus": Color("d81b72"), "glow": Color("fff6e6"), "title": Color("ffd84a"),
			"title_outline": Color("8a1048"), "page": Color("f8e6d0"),
		},
		"buttons": {
			"Primary": [Color("d81b72"), Color("ffffff")], "Secondary": [Color("0f7a82"), Color("ffffff")],
			"Accent": [Color("ffc23a"), Color("2a1028")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("b0102a"), Color("ffffff")], "Ghost": [Color("fff6e6"), Color("2a1028")],
		},
		"fonts": {
			"display": {"path": FONTS + "yatraone/YatraOne-Regular.ttf", "scale": 0.86, "spacing": [-3, -2], "nudge": -2.6},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 14, "button_border": 3, "button_line": Color("2a1028"), "lip": 6,
			"text_outline": 0, "card_radius": 20, "card_border": 3, "card_shadow": [0.4, Vector2(0, 7), 2],
			"shadow_color": Color("e8701a"), "row_radius": 14, "row_border": 2, "row_line": Color("f0c8a8"),
			"bar_radius": 16, "bar_border": 3, "field_radius": 12, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 10, "title_outline": 12, "title_shadow": [0.6, 5],
		},
		"icons": {"fill": Color("ffffff"), "plate": "burst", "plate_fill": Color("e8701a"), "plate_line": Color("2a1028")},
		"dashboard": {
			"label": "Rangoli", "deco": "lights",
			"tint_top": Color("d81b72"), "tint_top_a": 0.25, "tint_bottom": Color("fff6e6"),
			"tint_bottom_a": 0.72, "accent": Color("e8701a"), "accent2": Color("0f7a82"),
			"card": Color("fff6e6"),
		},
	},
	"talavera": {
		"name": "Talavera",
		"blurb": "Cobalt tiles, marigold orange and fiesta pink.",
		"desc": "Glazed white tiles painted cobalt blue, marigold orange and fiesta pink, with a big swashy sign-painter's script. ¡Viva la fiesta!",
		"rarity": "legendary", "collection": "world_mexico", "swatch": [Color("1f4ac0"), Color("fffaf0"), Color("ff8a1f")],
		"colors": {
			"ink": Color("1a1a3a"), "paper": Color("fffaf0"), "surface": Color("ffffff"), "muted": Color("4e5070"),
			"line": Color("1f4ac0"), "outline": Color("1a1a3a"), "yellow": Color("ffc83a"), "red": Color("c41a3a"),
			"silver": Color("d6dae8"), "focus": Color("e8246e"), "glow": Color("fffaf0"), "title": Color("ffc83a"),
			"title_outline": Color("1f3a9a"), "page": Color("f4ecdc"),
		},
		"buttons": {
			"Primary": [Color("1f4ac0"), Color("ffffff")], "Secondary": [Color("d81b6a"), Color("ffffff")],
			"Accent": [Color("ffc83a"), Color("1a1a3a")], "Success": [Color("16804f"), Color("ffffff")],
			"Danger": [Color("b0102a"), Color("ffffff")], "Ghost": [Color("fffaf0"), Color("1a1a3a")],
		},
		"fonts": {
			"display": {"path": FONTS + "sansitaswashed/SansitaSwashed-ExtraBold.ttf", "scale": 0.86, "spacing": [-3, -2], "nudge": 2.3},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 14, "button_border": 3, "lip": 6, "text_outline": 0,
			"card_radius": 16, "card_border": 4, "card_shadow": [0.35, Vector2(0, 7), 2], "shadow_color": Color("1f4ac0"),
			"row_radius": 12, "row_border": 3, "row_line": Color("c8d4f4"), "bar_radius": 14, "bar_border": 3,
			"field_radius": 12, "field_border": 3, "pill_radius": 999, "pill_border": 3, "tip_radius": 10,
			"title_outline": 14, "title_shadow": [0.6, 6], "title_shadow_color": Color("ff3d8a"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "circle", "plate_fill": Color("1f4ac0"), "plate_line": Color("ffc83a")},
		"dashboard": {
			"label": "Talavera", "deco": "bunting",
			"tint_top": Color("1f4ac0"), "tint_top_a": 0.25, "tint_bottom": Color("fffaf0"),
			"tint_bottom_a": 0.72, "accent": Color("ff8a1f"), "accent2": Color("1f4ac0"),
			"card": Color("fffaf0"),
		},
	},
	"dancheong": {
		"name": "Dancheong",
		"blurb": "Palace green, vermilion and five bright colours.",
		"desc": "Painted-eave green and vermilion with bands of blue, yellow and white, crisp geometric lettering and hanji-paper cards.",
		"rarity": "legendary", "collection": "world_korea", "swatch": [Color("1f7a5e"), Color("fbf7ee"), Color("c8302a")],
		"colors": {
			"ink": Color("1a2420"), "paper": Color("fbf7ee"), "surface": Color("ffffff"), "muted": Color("4a5a54"),
			"line": Color("1f7a5e"), "outline": Color("1a2420"), "yellow": Color("f0c030"), "red": Color("b8282a"),
			"silver": Color("d4dcd6"), "focus": Color("2a5ab8"), "glow": Color("fbf7ee"), "title": Color("fbf7ee"),
			"title_outline": Color("1f5a46"), "page": Color("ece6d6"),
		},
		"buttons": {
			"Primary": [Color("1f7a5e"), Color("ffffff")], "Secondary": [Color("c8302a"), Color("ffffff")],
			"Accent": [Color("f0c030"), Color("1a2420")], "Success": [Color("2a6a3a"), Color("ffffff")],
			"Danger": [Color("a01a22"), Color("ffffff")], "Ghost": [Color("fbf7ee"), Color("1a2420")],
		},
		"fonts": {
			"display": {"path": FONTS + "gugi/Gugi-Regular.ttf", "scale": 0.86},
			"heading": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
			"body": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 600, "spacing": [-2, -2]},
		},
		"shape": {
			"button": "chamfer", "button_radius": 8, "button_border": 2, "button_line": Color("f0c030"), "lip": 6,
			"text_outline": 0, "card_radius": 12, "card_border": 3, "card_shadow": [0.35, Vector2(0, 6), 2],
			"shadow_color": Color("1f5a46"), "chamfer": true, "row_radius": 8, "row_border": 2, "row_line": Color("cfe0d6"),
			"bar_radius": 10, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999, "pill_border": 2,
			"tip_radius": 8, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("c8302a"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "hex", "plate_fill": Color("1f7a5e"), "plate_line": Color("f0c030"), "corners": "chamfer"},
		"dashboard": {
			"label": "Dancheong", "deco": "leaves",
			"tint_top": Color("1f7a5e"), "tint_top_a": 0.3, "tint_bottom": Color("fbf7ee"),
			"tint_bottom_a": 0.72, "accent": Color("c8302a"), "accent2": Color("1f7a5e"),
			"card": Color("fbf7ee"),
		},
	},
	"gold_leaf": {
		"name": "Gold Leaf",
		"blurb": "Black lacquer, gold leaf and temple red.",
		"desc": "Black lacquer buttons laid with gold leaf, temple red and green, ivory cards and an elegant flared serif with a hint of the temple roof.",
		"rarity": "legendary", "collection": "world_thailand", "swatch": [Color("1a1410"), Color("fbf6e6"), Color("e0b030")],
		"colors": {
			"ink": Color("1a1410"), "paper": Color("fbf6e6"), "surface": Color("fffcf2"), "muted": Color("5a4c3c"),
			"line": Color("1a1410"), "outline": Color("1a1410"), "yellow": Color("e0b030"), "red": Color("b0202a"),
			"silver": Color("ddd4c0"), "focus": Color("b0202a"), "glow": Color("1a1410"), "title": Color("f6d872"),
			"title_outline": Color("1a1410"), "page": Color("f0e6cc"),
		},
		"buttons": {
			"Primary": [Color("1a1410"), Color("f6d872")], "Secondary": [Color("b0202a"), Color("ffffff")],
			"Accent": [Color("e0b030"), Color("1a1410")], "Success": [Color("1f6a4a"), Color("ffffff")],
			"Danger": [Color("8a1018"), Color("ffffff")], "Ghost": [Color("fbf6e6"), Color("1a1410")],
		},
		"fonts": {
			"display": {"path": FONTS + "chonburi/Chonburi-Regular.ttf", "scale": 0.84, "spacing": [-3, -2]},
			"heading": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 700, "spacing": [-1, -1]},
			"body": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 600, "spacing": [-1, -1]},
		},
		"shape": {
			"button": "flat", "button_radius": 10, "button_border": 2, "button_line": Color("e0b030"), "lip": 0,
			"text_outline": 0, "button_shadow": [0.4, Vector2(0, 3), 4], "card_radius": 14, "card_border": 3,
			"card_shadow": [0.45, Vector2(0, 8), 3], "row_radius": 10, "row_border": 2, "row_line": Color("e8d4a0"),
			"bar_radius": 12, "bar_border": 2, "field_radius": 10, "field_border": 2, "pill_radius": 999, "pill_border": 2,
			"tip_radius": 10, "title_outline": 12, "title_shadow": [0.7, 5],
		},
		"icons": {"fill": Color("f6d872"), "plate": "crest", "plate_fill": Color("1a1410"), "plate_line": Color("e0b030"), "line": 0.06},
		"dashboard": {
			"label": "Gold Leaf", "deco": "lanterns",
			"tint_top": Color("1a1410"), "tint_top_a": 0.55, "tint_bottom": Color("3a2a10"),
			"tint_bottom_a": 0.4, "accent": Color("e0b030"), "accent2": Color("b0202a"),
			"card": Color("fbf6e6"),
		},
	},
	"hoi_an": {
		"name": "Lantern Town",
		"blurb": "Ochre walls, silk-lantern red and river jade.",
		"desc": "Sunny ochre walls, silk-lantern red, river jade and deep indigo with bold condensed signboard lettering from an old riverside town.",
		"rarity": "legendary", "collection": "world_vietnam", "swatch": [Color("e8a830"), Color("fff8e6"), Color("c8302a")],
		"colors": {
			"ink": Color("221a14"), "paper": Color("fff8e6"), "surface": Color("fffcf2"), "muted": Color("5e5040"),
			"line": Color("221a14"), "outline": Color("221a14"), "yellow": Color("f0c050"), "red": Color("b8202a"),
			"silver": Color("e0d6c4"), "focus": Color("1f7a6a"), "glow": Color("fff8e6"), "title": Color("ffd25a"),
			"title_outline": Color("8a1a18"), "page": Color("f6e4b8"),
		},
		"buttons": {
			"Primary": [Color("c8302a"), Color("fff6dc")], "Secondary": [Color("1f6a5e"), Color("ffffff")],
			"Accent": [Color("f0c050"), Color("221a14")], "Success": [Color("2a6a3a"), Color("ffffff")],
			"Danger": [Color("8a1a18"), Color("ffffff")], "Ghost": [Color("fff8e6"), Color("221a14")],
		},
		"fonts": {
			"display": {"path": FONTS + "phudu/Phudu-ExtraBold.ttf", "scale": 0.96, "nudge": 1.5},
			"heading": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
			"body": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
		},
		"shape": {
			"button": "candy", "button_radius": 12, "button_border": 3, "button_line": Color("221a14"), "lip": 6,
			"text_outline": 0, "card_radius": 14, "card_border": 3, "card_shadow": [0.4, Vector2(0, 7), 2],
			"shadow_color": Color("8a1a18"), "row_radius": 10, "row_border": 2, "row_line": Color("f0d8a0"),
			"bar_radius": 12, "bar_border": 3, "field_radius": 10, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 10, "title_outline": 12, "title_shadow": [0.6, 5],
		},
		"icons": {"family": "lunar", "fill": Color("fff6dc"), "plate": "circle", "plate_fill": Color("c8302a"), "plate_line": Color("221a14")},
		"dashboard": {
			"label": "Lantern Town", "deco": "lanterns",
			"tint_top": Color("c8302a"), "tint_top_a": 0.3, "tint_bottom": Color("fff8e6"),
			"tint_bottom_a": 0.72, "accent": Color("c8302a"), "accent2": Color("1f6a5e"),
			"card": Color("fff8e6"),
		},
	},
	"plum_ink": {
		"name": "Plum & Ink",
		"blurb": "Rice paper, brush ink and plum-blossom red.",
		"desc": "Rice-paper cream, brush-ink black and plum-blossom red with a seal-stamp finish, jade accents and free-flowing brush lettering.",
		"rarity": "legendary", "collection": "world_china", "swatch": [Color("b01c2e"), Color("fbf6ea"), Color("1c1a1a")],
		"colors": {
			"ink": Color("1c1a1a"), "paper": Color("fbf6ea"), "surface": Color("fffcf4"), "muted": Color("5a5250"),
			"line": Color("1c1a1a"), "outline": Color("1c1a1a"), "yellow": Color("e0b040"), "red": Color("b01c2e"),
			"silver": Color("dcd6cc"), "focus": Color("b01c2e"), "glow": Color("fbf6ea"), "title": Color("1c1a1a"),
			"title_outline": Color("fbf6ea"), "page": Color("f0e8d6"),
		},
		"buttons": {
			"Primary": [Color("b01c2e"), Color("ffffff")], "Secondary": [Color("2a2626"), Color("fbf6ea")],
			"Accent": [Color("e0b040"), Color("1c1a1a")], "Success": [Color("2a6a52"), Color("ffffff")],
			"Danger": [Color("8a1020"), Color("ffffff")], "Ghost": [Color("fbf6ea"), Color("1c1a1a")],
		},
		"fonts": {
			"display": {"path": FONTS + "mashanzheng/MaShanZheng-Regular.ttf", "scale": 1.03, "spacing": [-2, 5], "nudge": -2.8},
			"heading": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 660, "spacing": [-1, -1]},
			"body": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 600, "spacing": [-1, -1]},
		},
		"shape": {
			"button": "ink", "button_radius": 10, "button_border": 2, "lip": 0, "text_outline": 0,
			"button_shadow": [0.85, Vector2(3, 3), 1], "card_radius": 16, "card_border": 3,
			"card_shadow": [0.75, Vector2(5, 6), 1], "hand_cut": true, "row_radius": 12, "row_border": 2,
			"bar_radius": 14, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 8, "title_outline": 12, "title_shadow": [0.0, 0],
		},
		"icons": {"fill": Color("fbf6ea"), "corners": "wobble", "plate": "stamp", "plate_fill": Color("fbf6ea"), "plate_line": Color("b01c2e")},
		"dashboard": {
			"label": "Plum & Ink", "deco": "petals",
			"tint_top": Color("fbf6ea"), "tint_top_a": 0.3, "tint_bottom": Color("fbf6ea"),
			"tint_bottom_a": 0.78, "accent": Color("b01c2e"), "accent2": Color("1c1a1a"),
			"card": Color("fbf6ea"),
		},
	},
	"tuscan_sun": {
		"name": "Tuscan Sun",
		"blurb": "Terracotta, lemon yellow and cypress green.",
		"desc": "Sun-warmed terracotta and plaster cream with lemon yellow, cypress green and canal teal, and a crisp high-contrast Bodoni for headlines.",
		"rarity": "legendary", "collection": "world_italy", "swatch": [Color("c4502a"), Color("fdf6e8"), Color("f2b42a")],
		"colors": {
			"ink": Color("2a1a12"), "paper": Color("fdf6e8"), "surface": Color("fffbf2"), "muted": Color("6a5040"),
			"line": Color("2a1a12"), "outline": Color("2a1a12"), "yellow": Color("f2b42a"), "red": Color("b0341e"),
			"silver": Color("e0d4c4"), "focus": Color("2a6a7a"), "glow": Color("fdf6e8"), "title": Color("fff6e0"),
			"title_outline": Color("a83a1e"), "page": Color("f4e6cc"),
		},
		"buttons": {
			"Primary": [Color("c4502a"), Color("ffffff")], "Secondary": [Color("3f5a2a"), Color("ffffff")],
			"Accent": [Color("f2b42a"), Color("2a1a12")], "Success": [Color("2f7a4a"), Color("ffffff")],
			"Danger": [Color("9e2a1a"), Color("ffffff")], "Ghost": [Color("fdf6e8"), Color("2a1a12")],
		},
		"fonts": {
			"display": {"path": FONTS + "bodonimoda/BodoniModa-ExtraBold.ttf", "scale": 0.86},
			"heading": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 700, "spacing": [-1, -1]},
			"body": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 600, "spacing": [-1, -1]},
		},
		"shape": {
			"button": "candy", "button_radius": 12, "button_border": 3, "button_line": Color("2a1a12"), "lip": 6,
			"text_outline": 0, "card_radius": 18, "card_border": 3, "card_shadow": [0.4, Vector2(0, 7), 2],
			"shadow_color": Color("a83a1e"), "row_radius": 12, "row_border": 2, "row_line": Color("ecd4b0"),
			"bar_radius": 14, "bar_border": 3, "field_radius": 10, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 10, "title_outline": 12, "title_shadow": [0.5, 5],
		},
		"icons": {"fill": Color("fff6e6"), "plate": "circle", "plate_fill": Color("c4502a"), "plate_line": Color("f2b42a")},
		"dashboard": {
			"label": "Tuscan Sun", "deco": "sun",
			"tint_top": Color("f2b42a"), "tint_top_a": 0.3, "tint_bottom": Color("fdf6e8"),
			"tint_bottom_a": 0.72, "accent": Color("c4502a"), "accent2": Color("3f5a2a"),
			"card": Color("fdf6e8"),
		},
	},
	"belle_epoque": {
		"name": "Belle Époque",
		"blurb": "Lavender, zinc grey and gilded café signs.",
		"desc": "Lavender and zinc grey with cream paper, bistro red and gilded trim, cut-corner Art Deco buttons and a poster-style display face from the café boulevards.",
		"rarity": "legendary", "collection": "world_france", "swatch": [Color("6a4ab8"), Color("fbf7f0"), Color("e8c060")],
		"colors": {
			"ink": Color("1e1a2e"), "paper": Color("fbf7f0"), "surface": Color("fffdf8"), "muted": Color("5a5468"),
			"line": Color("1e1a2e"), "outline": Color("1e1a2e"), "yellow": Color("e8c060"), "red": Color("b02838"),
			"silver": Color("d8d4dc"), "focus": Color("6a4ab8"), "glow": Color("fbf7f0"), "title": Color("fbf7f0"),
			"title_outline": Color("3a2a6a"), "page": Color("efe8f2"),
		},
		"buttons": {
			"Primary": [Color("6a4ab8"), Color("ffffff")], "Secondary": [Color("4a5a6e"), Color("ffffff")],
			"Accent": [Color("e8c060"), Color("1e1a2e")], "Success": [Color("2f6a4a"), Color("ffffff")],
			"Danger": [Color("a82030"), Color("ffffff")], "Ghost": [Color("fbf7f0"), Color("1e1a2e")],
		},
		"fonts": {
			"display": {"path": FONTS + "limelight/Limelight-Regular.ttf", "scale": 0.86, "nudge": -1.0},
			"heading": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
			"body": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 600, "spacing": [-2, -2]},
		},
		"shape": {
			"button": "chamfer", "button_radius": 8, "button_border": 2, "button_line": Color("e8c060"), "lip": 5,
			"text_outline": 0, "card_radius": 12, "card_border": 3, "card_shadow": [0.35, Vector2(0, 6), 2],
			"shadow_color": Color("3a2a6a"), "chamfer": true, "row_radius": 8, "row_border": 2, "row_line": Color("ddd2ea"),
			"bar_radius": 10, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999, "pill_border": 2,
			"tip_radius": 8, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("e8c060"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "hex", "plate_fill": Color("6a4ab8"), "plate_line": Color("e8c060"), "corners": "chamfer"},
		"dashboard": {
			"label": "Belle Époque", "deco": "lights",
			"tint_top": Color("6a4ab8"), "tint_top_a": 0.25, "tint_bottom": Color("fbf7f0"),
			"tint_bottom_a": 0.72, "accent": Color("6a4ab8"), "accent2": Color("e8c060"),
			"card": Color("fbf7f0"),
		},
	},
	"orange_blossom": {
		"name": "Orange Blossom",
		"blurb": "Whitewash, tile blue, saffron and geranium red.",
		"desc": "Whitewashed cream with patio-tile cobalt, saffron yellow, orange-tree orange and geranium red, and a flowing old-world calligraphic display face.",
		"rarity": "legendary", "collection": "world_spain", "swatch": [Color("d8601a"), Color("fdfaf2"), Color("1a4a8a")],
		"colors": {
			"ink": Color("1c2230"), "paper": Color("fdfaf2"), "surface": Color("ffffff"), "muted": Color("55607a"),
			"line": Color("1c2230"), "outline": Color("1c2230"), "yellow": Color("f2b627"), "red": Color("b8202a"),
			"silver": Color("dcdcd4"), "focus": Color("1f6a8a"), "glow": Color("fdfaf2"), "title": Color("ffd25a"),
			"title_outline": Color("1a3a7a"), "page": Color("f2ecdc"),
		},
		"buttons": {
			"Primary": [Color("d8601a"), Color("ffffff")], "Secondary": [Color("1a4a8a"), Color("ffffff")],
			"Accent": [Color("f2b627"), Color("1c2230")], "Success": [Color("1f7a5a"), Color("ffffff")],
			"Danger": [Color("b0182a"), Color("ffffff")], "Ghost": [Color("fdfaf2"), Color("1c2230")],
		},
		"fonts": {
			"display": {"path": FONTS + "almendra/Almendra-Bold.ttf", "scale": 0.98, "nudge": -1.1},
			"heading": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 800},
			"body": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 600},
		},
		"shape": {
			"button": "flat", "button_radius": 12, "button_border": 2, "button_line": Color("1a3a7a"), "lip": 0,
			"text_outline": 0, "button_shadow": [0.35, Vector2(0, 3), 4], "card_radius": 16, "card_border": 3,
			"card_shadow": [0.3, Vector2(0, 7), 3], "shadow_color": Color("1a4a8a"), "row_radius": 12, "row_border": 2,
			"row_line": Color("d4dcec"), "bar_radius": 14, "bar_border": 2, "field_radius": 10, "field_border": 2,
			"pill_radius": 999, "pill_border": 2, "tip_radius": 10, "title_outline": 12, "title_shadow": [0.6, 5],
			"title_shadow_color": Color("d8601a"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "circle", "plate_fill": Color("1f7a5a"), "plate_line": Color("f2b627")},
		"dashboard": {
			"label": "Orange Blossom", "deco": "petals",
			"tint_top": Color("1a4a8a"), "tint_top_a": 0.25, "tint_bottom": Color("fdfaf2"),
			"tint_bottom_a": 0.72, "accent": Color("d8601a"), "accent2": Color("1f7a5a"),
			"card": Color("fdfaf2"),
		},
	},
	"teatime": {
		"name": "Teatime",
		"blurb": "Hedge green, rose pink and bone-china cream.",
		"desc": "Bone-china cream and hedge green with rose pink, navy and a touch of gold, letterpress-style buttons and a bold Victorian fat-face for headlines.",
		"rarity": "legendary", "collection": "world_uk", "swatch": [Color("2f6a44"), Color("fbf8f0"), Color("e86a8a")],
		"colors": {
			"ink": Color("1e2a24"), "paper": Color("fbf8f0"), "surface": Color("ffffff"), "muted": Color("4e5a52"),
			"line": Color("1e2a24"), "outline": Color("1e2a24"), "yellow": Color("e8b84a"), "red": Color("a82838"),
			"silver": Color("d8dcd4"), "focus": Color("26365a"), "glow": Color("fbf8f0"), "title": Color("fbf8f0"),
			"title_outline": Color("2f5a3a"), "page": Color("eef0e4"),
		},
		"buttons": {
			"Primary": [Color("2f6a44"), Color("ffffff")], "Secondary": [Color("26365a"), Color("ffffff")],
			"Accent": [Color("e8b84a"), Color("1e2a24")], "Success": [Color("2a7a4a"), Color("ffffff")],
			"Danger": [Color("a82030"), Color("ffffff")], "Ghost": [Color("fbf8f0"), Color("1e2a24")],
		},
		"fonts": {
			"display": {"path": FONTS + "abrilfatface/AbrilFatface-Regular.ttf", "scale": 0.92},
			"heading": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 700, "spacing": [-1, -1]},
			"body": {"path": FONTS + "lora/Lora-Variable.ttf", "wght": 600, "spacing": [-1, -1]},
		},
		"shape": {
			"button": "ink", "button_radius": 10, "button_border": 2, "lip": 0, "text_outline": 0,
			"button_shadow": [0.8, Vector2(3, 3), 1], "card_radius": 14, "card_border": 3,
			"card_shadow": [0.7, Vector2(5, 6), 1], "hand_cut": true, "row_radius": 12, "row_border": 2,
			"bar_radius": 14, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 8, "title_outline": 12, "title_shadow": [0.5, 4],
		},
		"icons": {"fill": Color("ffffff"), "plate": "ring", "plate_fill": Color("2f6a44"), "plate_line": Color("e86a8a")},
		"dashboard": {
			"label": "Teatime", "deco": "bunting",
			"tint_top": Color("2f6a44"), "tint_top_a": 0.28, "tint_bottom": Color("fbf8f0"),
			"tint_bottom_a": 0.72, "accent": Color("e86a8a"), "accent2": Color("2f6a44"),
			"card": Color("fbf8f0"),
		},
	},
	"fachwerk": {
		"name": "Fachwerk",
		"blurb": "Timber brown, geranium red and fir green.",
		"desc": "Dark timber brown on white plaster with geranium red, fir green and a pretzel-gold accent, chunky wooden buttons and a storybook face with a hint of old lettering.",
		"rarity": "legendary", "collection": "world_germany", "swatch": [Color("8a3a1e"), Color("fbf6ec"), Color("2a5a3a")],
		"colors": {
			"ink": Color("24180f"), "paper": Color("fbf6ec"), "surface": Color("fffdf6"), "muted": Color("5e4a3a"),
			"line": Color("24180f"), "outline": Color("24180f"), "yellow": Color("f0b830"), "red": Color("b8202a"),
			"silver": Color("ddd4c8"), "focus": Color("2a5a3a"), "glow": Color("fbf6ec"), "title": Color("fbf6ec"),
			"title_outline": Color("5a2a14"), "page": Color("efe6d4"),
		},
		"buttons": {
			"Primary": [Color("8a3a1e"), Color("ffffff")], "Secondary": [Color("2a5a3a"), Color("ffffff")],
			"Accent": [Color("f0b830"), Color("24180f")], "Success": [Color("2f7a3a"), Color("ffffff")],
			"Danger": [Color("a8182a"), Color("ffffff")], "Ghost": [Color("fbf6ec"), Color("24180f")],
		},
		"fonts": {
			"display": {"path": FONTS + "grenze/Grenze-ExtraBold.ttf", "scale": 1.0},
			"heading": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 800},
			"body": {"path": FONTS + "bitter/Bitter-Variable.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 8, "button_border": 3, "button_line": Color("24180f"), "lip": 6,
			"text_outline": 0, "card_radius": 12, "card_border": 3, "card_shadow": [0.45, Vector2(0, 7), 2],
			"shadow_color": Color("5a2a14"), "row_radius": 10, "row_border": 2, "row_line": Color("e6d6bc"),
			"bar_radius": 12, "bar_border": 3, "field_radius": 8, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 8, "title_outline": 12, "title_shadow": [0.5, 5],
		},
		"icons": {"fill": Color("fff6e6"), "plate": "circle", "plate_fill": Color("2a5a3a"), "plate_line": Color("f0b830")},
		"dashboard": {
			"label": "Fachwerk", "deco": "leaves",
			"tint_top": Color("2a5a3a"), "tint_top_a": 0.3, "tint_bottom": Color("fbf6ec"),
			"tint_bottom_a": 0.72, "accent": Color("8a3a1e"), "accent2": Color("2a5a3a"),
			"card": Color("fbf6ec"),
		},
	},
	"delft_blue": {
		"name": "Delft Blue",
		"blurb": "Delft blue, tulip red and polder green.",
		"desc": "Hand-painted Delft blue on glazed white with tulip red, cheese gold and polder green, rounded friendly buttons and a soft, chunky storybook serif.",
		"rarity": "legendary", "collection": "world_netherlands", "swatch": [Color("26449a"), Color("fbfaf6"), Color("d8283e")],
		"colors": {
			"ink": Color("141e3a"), "paper": Color("fbfaf6"), "surface": Color("ffffff"), "muted": Color("4a5470"),
			"line": Color("141e3a"), "outline": Color("141e3a"), "yellow": Color("f2b82a"), "red": Color("c8203a"),
			"silver": Color("d8dce6"), "focus": Color("26449a"), "glow": Color("fbfaf6"), "title": Color("fbfaf6"),
			"title_outline": Color("26449a"), "page": Color("eef0f6"),
		},
		"buttons": {
			"Primary": [Color("d8283e"), Color("ffffff")], "Secondary": [Color("26449a"), Color("ffffff")],
			"Accent": [Color("f2b82a"), Color("141e3a")], "Success": [Color("2f7a3a"), Color("ffffff")],
			"Danger": [Color("8a1020"), Color("ffffff")], "Ghost": [Color("fbfaf6"), Color("141e3a")],
		},
		"fonts": {
			"display": {"path": FONTS + "fraunces/Fraunces-SoftBlack.ttf", "scale": 0.9},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 16, "button_border": 3, "button_line": Color("141e3a"), "lip": 6,
			"text_outline": 0, "card_radius": 20, "card_border": 3, "card_shadow": [0.35, Vector2(0, 7), 2],
			"shadow_color": Color("26449a"), "row_radius": 14, "row_border": 2, "row_line": Color("d4dcf0"),
			"bar_radius": 16, "bar_border": 3, "field_radius": 12, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 10, "title_outline": 12, "title_shadow": [0.6, 5], "title_shadow_color": Color("d8283e"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "circle", "plate_fill": Color("26449a"), "plate_line": Color("f2b82a")},
		"dashboard": {
			"label": "Delft Blue", "deco": "petals",
			"tint_top": Color("26449a"), "tint_top_a": 0.25, "tint_bottom": Color("fbfaf6"),
			"tint_bottom_a": 0.72, "accent": Color("d8283e"), "accent2": Color("26449a"),
			"card": Color("fbfaf6"),
		},
	},
	"emerald_isle": {
		"name": "Emerald Isle",
		"blurb": "Emerald green, heather and whitewash.",
		"desc": "Field green and whitewash cream with heather purple, a red half-door and a gleam of gold, and an old rounded uncial hand for headlines.",
		"rarity": "legendary", "collection": "world_ireland", "swatch": [Color("1f7a4a"), Color("fbf9ef"), Color("6a3a7a")],
		"colors": {
			"ink": Color("13261c"), "paper": Color("fbf9ef"), "surface": Color("ffffff"), "muted": Color("4a5a50"),
			"line": Color("13261c"), "outline": Color("13261c"), "yellow": Color("e8b84a"), "red": Color("b8302a"),
			"silver": Color("d4dcd2"), "focus": Color("1f7a4a"), "glow": Color("fbf9ef"), "title": Color("fbf9ef"),
			"title_outline": Color("1a5a38"), "page": Color("eaf0e2"),
		},
		"buttons": {
			"Primary": [Color("1f7a4a"), Color("ffffff")], "Secondary": [Color("6a3a7a"), Color("ffffff")],
			"Accent": [Color("e8b84a"), Color("13261c")], "Success": [Color("2f8a5a"), Color("ffffff")],
			"Danger": [Color("a8202a"), Color("ffffff")], "Ghost": [Color("fbf9ef"), Color("13261c")],
		},
		"fonts": {
			"display": {"path": FONTS + "uncialantiqua/UncialAntiqua-Regular.ttf", "scale": 0.86, "nudge": -1.2},
			"heading": {"path": FONTS + "barlow/Barlow-SemiBold.ttf"},
			"body": {"path": FONTS + "manrope/Manrope-Variable.ttf", "wght": 600, "spacing": [-2, -2]},
		},
		"shape": {
			"button": "flat", "button_radius": 14, "button_border": 2, "button_line": Color("e8b84a"), "lip": 0,
			"text_outline": 0, "button_shadow": [0.35, Vector2(0, 3), 4],
			"card_radius": 20, "card_border": 3, "card_shadow": [0.3, Vector2(0, 8), 8], "shadow_color": Color("1a5a38"),
			"row_radius": 14, "row_border": 2, "row_line": Color("cfe0cc"), "bar_radius": 16, "bar_border": 2,
			"field_radius": 12, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 12,
			"title_outline": 12, "title_shadow": [0.5, 5],
		},
		"icons": {"fill": Color("ffffff"), "plate": "ring", "plate_fill": Color("1f7a4a"), "plate_line": Color("e8b84a")},
		"dashboard": {
			"label": "Emerald Isle", "deco": "leaves",
			"tint_top": Color("1f7a4a"), "tint_top_a": 0.3, "tint_bottom": Color("fbf9ef"),
			"tint_bottom_a": 0.72, "accent": Color("1f7a4a"), "accent2": Color("6a3a7a"),
			"card": Color("fbf9ef"),
		},
	},
	"iznik": {
		"name": "Iznik",
		"blurb": "Turquoise, cobalt and tomato red on white.",
		"desc": "Glazed white with turquoise, cobalt and the deep tomato red of old tiles, brass gold accents and a lively curved display face.",
		"rarity": "legendary", "collection": "world_turkey", "swatch": [Color("17868c"), Color("fdfaf2"), Color("c02a2a")],
		"colors": {
			"ink": Color("16203a"), "paper": Color("fdfaf2"), "surface": Color("ffffff"), "muted": Color("4a5468"),
			"line": Color("16203a"), "outline": Color("16203a"), "yellow": Color("f0b42a"), "red": Color("c02a2a"),
			"silver": Color("dcdcd8"), "focus": Color("17868c"), "glow": Color("fdfaf2"), "title": Color("fdfaf2"),
			"title_outline": Color("1f3a8a"), "page": Color("eef4f2"),
		},
		"buttons": {
			"Primary": [Color("17868c"), Color("ffffff")], "Secondary": [Color("1f3a8a"), Color("ffffff")],
			"Accent": [Color("f0b42a"), Color("16203a")], "Success": [Color("2a7a4a"), Color("ffffff")],
			"Danger": [Color("a81e24"), Color("ffffff")], "Ghost": [Color("fdfaf2"), Color("16203a")],
		},
		"fonts": {
			"display": {"path": FONTS + "marhey/Marhey-Bold.ttf", "scale": 0.86, "nudge": -3.7},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 14, "button_border": 3, "button_line": Color("16203a"), "lip": 6,
			"text_outline": 0, "card_radius": 18, "card_border": 3, "card_shadow": [0.35, Vector2(0, 7), 2],
			"shadow_color": Color("1f3a8a"), "row_radius": 12, "row_border": 2, "row_line": Color("cde4e4"),
			"bar_radius": 14, "bar_border": 3, "field_radius": 12, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 10, "title_outline": 12, "title_shadow": [0.6, 5], "title_shadow_color": Color("c02a2a"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "hex", "plate_fill": Color("17868c"), "plate_line": Color("f0b42a")},
		"dashboard": {
			"label": "Iznik", "deco": "lanterns",
			"tint_top": Color("17868c"), "tint_top_a": 0.28, "tint_bottom": Color("fdfaf2"),
			"tint_bottom_a": 0.72, "accent": Color("c02a2a"), "accent2": Color("1f3a8a"),
			"card": Color("fdfaf2"),
		},
	},
	"andean_loom": {
		"name": "Andean Loom",
		"blurb": "Woven magenta, saffron and turquoise.",
		"desc": "Market-blanket magenta and red with saffron gold, turquoise and cream, cut-corner buttons like woven diamonds and a friendly rounded display face.",
		"rarity": "legendary", "collection": "world_peru", "swatch": [Color("c8306a"), Color("fdf6ea"), Color("1a8a8a")],
		"colors": {
			"ink": Color("2a1420"), "paper": Color("fdf6ea"), "surface": Color("ffffff"), "muted": Color("5a4652"),
			"line": Color("2a1420"), "outline": Color("2a1420"), "yellow": Color("f2b42a"), "red": Color("b8202e"),
			"silver": Color("e0d8d4"), "focus": Color("c8306a"), "glow": Color("fdf6ea"), "title": Color("fdf6ea"),
			"title_outline": Color("8a1a42"), "page": Color("f6ece2"),
		},
		"buttons": {
			"Primary": [Color("c8306a"), Color("ffffff")], "Secondary": [Color("17787a"), Color("ffffff")],
			"Accent": [Color("f2b42a"), Color("2a1420")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("a81e2a"), Color("ffffff")], "Ghost": [Color("fdf6ea"), Color("2a1420")],
		},
		"fonts": {
			"display": {"path": FONTS + "galindo/Galindo-Regular.ttf", "scale": 0.86, "nudge": -2.7},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "chamfer", "button_radius": 8, "button_border": 2, "button_line": Color("2a1420"), "lip": 6,
			"text_outline": 0, "card_radius": 12, "card_border": 3, "card_shadow": [0.35, Vector2(0, 6), 2],
			"shadow_color": Color("8a1a42"), "chamfer": true, "row_radius": 8, "row_border": 2, "row_line": Color("ecd8d4"),
			"bar_radius": 10, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999, "pill_border": 2,
			"tip_radius": 8, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("f2b42a"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "hex", "plate_fill": Color("c8306a"), "plate_line": Color("f2b42a"), "corners": "chamfer"},
		"dashboard": {
			"label": "Andean Loom", "deco": "confetti",
			"tint_top": Color("c8306a"), "tint_top_a": 0.26, "tint_bottom": Color("fdf6ea"),
			"tint_bottom_a": 0.72, "accent": Color("1a8a8a"), "accent2": Color("f2b42a"),
			"card": Color("fdf6ea"),
		},
	},
	"filete": {
		"name": "Filete",
		"blurb": "Painted-sign red, gold and green on cream.",
		"desc": "Cream like an old shop sign, painted in tango red, sky blue, leaf green and gold with crisp black lines and printed shadows, and a hand-lettered script from a Buenos Aires type foundry.",
		"rarity": "legendary", "collection": "world_argentina", "swatch": [Color("c8102e"), Color("fbf4e6"), Color("f2c230")],
		"colors": {
			"ink": Color("1d1a1a"), "paper": Color("fbf4e6"), "surface": Color("ffffff"), "muted": Color("4e4846"),
			"line": Color("1d1a1a"), "outline": Color("1d1a1a"), "yellow": Color("f2c230"), "red": Color("b80e28"),
			"silver": Color("dcd8d0"), "focus": Color("c8102e"), "glow": Color("fbf4e6"), "title": Color("f2c230"),
			"title_outline": Color("1d1a1a"), "page": Color("f2eadc"),
		},
		"buttons": {
			"Primary": [Color("c8102e"), Color("ffffff")], "Secondary": [Color("1f5fa8"), Color("ffffff")],
			"Accent": [Color("f2c230"), Color("1d1a1a")], "Success": [Color("1f7a3a"), Color("ffffff")],
			"Danger": [Color("8a1420"), Color("ffffff")], "Ghost": [Color("fbf4e6"), Color("1d1a1a")],
		},
		"fonts": {
			"display": {"path": FONTS + "oleoscript/OleoScript-Bold.ttf", "scale": 0.96, "nudge": 2.1},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "ink", "button_radius": 10, "button_border": 2, "lip": 0, "text_outline": 0,
			"button_shadow": [0.85, Vector2(3, 3), 1], "card_radius": 16, "card_border": 3,
			"card_shadow": [0.8, Vector2(5, 6), 1], "hand_cut": true, "row_radius": 12, "row_border": 2,
			"bar_radius": 14, "bar_border": 2, "field_radius": 8, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 8, "title_outline": 12, "title_shadow": [0.7, 5],
			"title_shadow_color": Color("c8102e"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "crest", "plate_fill": Color("1d1a1a"), "plate_line": Color("f2c230")},
		"dashboard": {
			"label": "Filete", "deco": "lights",
			"tint_top": Color("1f5fa8"), "tint_top_a": 0.24, "tint_bottom": Color("fbf4e6"),
			"tint_bottom_a": 0.74, "accent": Color("c8102e"), "accent2": Color("f2c230"),
			"card": Color("fbf4e6"),
		},
	},
	"diner_days": {
		"name": "Diner Days",
		"blurb": "Cherry red, mint and chrome.",
		"desc": "A roadside diner in the fifties: cherry-red buttons trimmed in chrome, seafoam mint and butter yellow on cream, and a rounded retro display face.",
		"rarity": "legendary", "collection": "world_usa", "swatch": [Color("d02a3a"), Color("fbf8f0"), Color("1aa8a0")],
		"colors": {
			"ink": Color("1a1d2a"), "paper": Color("fbf8f0"), "surface": Color("ffffff"), "muted": Color("4a5060"),
			"line": Color("1a1d2a"), "outline": Color("1a1d2a"), "yellow": Color("f6c02a"), "red": Color("c41e30"),
			"silver": Color("d8dde4"), "focus": Color("d02a3a"), "glow": Color("fbf8f0"), "title": Color("ffffff"),
			"title_outline": Color("c41e30"), "page": Color("eaf4f2"),
		},
		"buttons": {
			"Primary": [Color("d02a3a"), Color("ffffff")], "Secondary": [Color("12807a"), Color("ffffff")],
			"Accent": [Color("f6c02a"), Color("1a1d2a")], "Success": [Color("1f7a3a"), Color("ffffff")],
			"Danger": [Color("9a1424"), Color("ffffff")], "Ghost": [Color("fbf8f0"), Color("1a1d2a")],
		},
		"fonts": {
			"display": {"path": FONTS + "righteous/Righteous-Regular.ttf", "scale": 0.94},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 18, "button_border": 3, "button_line": Color("8a96a4"), "lip": 6,
			"text_outline": 0, "card_radius": 22, "card_border": 3, "card_shadow": [0.3, Vector2(0, 7), 2],
			"shadow_color": Color("12807a"), "row_radius": 14, "row_border": 2, "row_line": Color("cfe6e2"),
			"bar_radius": 16, "bar_border": 3, "field_radius": 14, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 12, "title_outline": 12, "title_shadow": [0.6, 5], "title_shadow_color": Color("1aa8a0"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "circle", "plate_fill": Color("d02a3a"), "plate_line": Color("d8dde4")},
		"dashboard": {
			"label": "Diner Days", "deco": "stars",
			"tint_top": Color("1aa8a0"), "tint_top_a": 0.26, "tint_bottom": Color("fbf8f0"),
			"tint_bottom_a": 0.72, "accent": Color("d02a3a"), "accent2": Color("f6c02a"),
			"card": Color("fbf8f0"),
		},
	},
	"maple_lodge": {
		"name": "Maple Lodge",
		"blurb": "Maple red, spruce green and birch.",
		"desc": "A lakeside lodge in autumn: maple red and amber, deep spruce green and birch-bark cream, solid printed shadows, and a sturdy, friendly slab display face.",
		"rarity": "legendary", "collection": "world_canada", "swatch": [Color("b8401e"), Color("fbf6ec"), Color("1f5a3a")],
		"colors": {
			"ink": Color("1f1a16"), "paper": Color("fbf6ec"), "surface": Color("ffffff"), "muted": Color("4e4640"),
			"line": Color("1f1a16"), "outline": Color("1f1a16"), "yellow": Color("f2b030"), "red": Color("b0281e"),
			"silver": Color("ddd6cc"), "focus": Color("b8401e"), "glow": Color("fbf6ec"), "title": Color("fbf6ec"),
			"title_outline": Color("1f3a2a"), "page": Color("f2ece0"),
		},
		"buttons": {
			"Primary": [Color("b8401e"), Color("ffffff")], "Secondary": [Color("1f5a3a"), Color("ffffff")],
			"Accent": [Color("f2b030"), Color("1f1a16")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("8a1a1a"), Color("ffffff")], "Ghost": [Color("fbf6ec"), Color("1f1a16")],
		},
		"fonts": {
			"display": {"path": FONTS + "patuaone/PatuaOne-Regular.ttf", "scale": 0.96},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "flat", "button_radius": 10, "button_border": 2, "button_line": Color("1f1a16"), "lip": 0,
			"text_outline": 0, "button_shadow": [0.9, Vector2(0, 4), 0],
			"card_radius": 14, "card_border": 3, "card_shadow": [0.85, Vector2(0, 7), 0], "shadow_color": Color("1f3a2a"),
			"row_radius": 10, "row_border": 2, "row_line": Color("e0d6c8"), "bar_radius": 12, "bar_border": 2,
			"field_radius": 10, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 10,
			"title_outline": 12, "title_shadow": [0.6, 5], "title_shadow_color": Color("b8401e"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "stamp", "plate_fill": Color("1f5a3a"), "plate_line": Color("f2b030")},
		"dashboard": {
			"label": "Maple Lodge", "deco": "autumn",
			"tint_top": Color("b8401e"), "tint_top_a": 0.26, "tint_bottom": Color("fbf6ec"),
			"tint_bottom_a": 0.72, "accent": Color("1f5a3a"), "accent2": Color("f2b030"),
			"card": Color("fbf6ec"),
		},
	},
	"calypso": {
		"name": "Calypso",
		"blurb": "Coral, turquoise and sunshine yellow.",
		"desc": "Carnival-bright coral and turquoise with sunshine yellow and palm green on shell white, sunburst icons and a bouncy hand-lettered display face.",
		"rarity": "legendary", "collection": "world_caribbean", "swatch": [Color("e04a3a"), Color("fff9ee"), Color("18a8b0")],
		"colors": {
			"ink": Color("1a2230"), "paper": Color("fff9ee"), "surface": Color("ffffff"), "muted": Color("4a5262"),
			"line": Color("1a2230"), "outline": Color("1a2230"), "yellow": Color("f8c830"), "red": Color("c42838"),
			"silver": Color("dde6e8"), "focus": Color("e04a3a"), "glow": Color("fff9ee"), "title": Color("fff9ee"),
			"title_outline": Color("0f6e72"), "page": Color("eaf8f6"),
		},
		"buttons": {
			"Primary": [Color("e04a3a"), Color("ffffff")], "Secondary": [Color("0f7e80"), Color("ffffff")],
			"Accent": [Color("f8c830"), Color("1a2230")], "Success": [Color("1f7a3a"), Color("ffffff")],
			"Danger": [Color("a01e2a"), Color("ffffff")], "Ghost": [Color("fff9ee"), Color("1a2230")],
		},
		"fonts": {
			"display": {"path": FONTS + "spicyrice/SpicyRice-Regular.ttf", "scale": 0.94, "nudge": -1.1},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 16, "button_border": 3, "button_line": Color("1a2230"), "lip": 6,
			"text_outline": 0, "card_radius": 20, "card_border": 3, "card_shadow": [0.35, Vector2(0, 7), 2],
			"shadow_color": Color("0f6e72"), "row_radius": 12, "row_border": 2, "row_line": Color("cfece8"),
			"bar_radius": 14, "bar_border": 3, "field_radius": 12, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 10, "title_outline": 12, "title_shadow": [0.6, 5], "title_shadow_color": Color("f8c830"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "burst", "plate_fill": Color("e04a3a"), "plate_line": Color("f8c830")},
		"dashboard": {
			"label": "Calypso", "deco": "sun",
			"tint_top": Color("18a8b0"), "tint_top_a": 0.28, "tint_bottom": Color("fff9ee"),
			"tint_bottom_a": 0.72, "accent": Color("e04a3a"), "accent2": Color("f8c830"),
			"card": Color("fff9ee"),
		},
	},
	"outback_sun": {
		"name": "Outback Sun",
		"blurb": "Red earth, gum green and wattle gold.",
		"desc": "Red-earth ochre and gum-leaf green with wattle gold and big-sky blue on sand, and a broad, sturdy small-caps display face like a roadhouse sign.",
		"rarity": "legendary", "collection": "world_australia", "swatch": [Color("b8501e"), Color("fdf5e8"), Color("4a7a6a")],
		"colors": {
			"ink": Color("2a1a14"), "paper": Color("fdf5e8"), "surface": Color("ffffff"), "muted": Color("5a4a40"),
			"line": Color("2a1a14"), "outline": Color("2a1a14"), "yellow": Color("f4b82a"), "red": Color("b0341a"),
			"silver": Color("e0d6c8"), "focus": Color("b8501e"), "glow": Color("fdf5e8"), "title": Color("fdf5e8"),
			"title_outline": Color("8a3a1a"), "page": Color("f6ebdc"),
		},
		"buttons": {
			"Primary": [Color("b0461a"), Color("ffffff")], "Secondary": [Color("3e6e5e"), Color("ffffff")],
			"Accent": [Color("f4b82a"), Color("2a1a14")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("8a1a14"), Color("ffffff")], "Ghost": [Color("fdf5e8"), Color("2a1a14")],
		},
		"fonts": {
			"display": {"path": FONTS + "bowlbyonesc/BowlbyOneSC-Regular.ttf", "scale": 0.74, "nudge": -1.1},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 10, "button_border": 3, "button_line": Color("2a1a14"), "lip": 5,
			"text_outline": 0, "card_radius": 14, "card_border": 3, "card_shadow": [0.4, Vector2(0, 7), 2],
			"shadow_color": Color("8a3a1a"), "row_radius": 10, "row_border": 2, "row_line": Color("ecdcc8"),
			"bar_radius": 12, "bar_border": 3, "field_radius": 10, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 10, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("f4b82a"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "ring", "plate_fill": Color("b0461a"), "plate_line": Color("f4b82a")},
		"dashboard": {
			"label": "Outback Sun", "deco": "sun",
			"tint_top": Color("c8642a"), "tint_top_a": 0.28, "tint_bottom": Color("fdf5e8"),
			"tint_bottom_a": 0.72, "accent": Color("3e6e5e"), "accent2": Color("f4b82a"),
			"card": Color("fdf5e8"),
		},
	},
	"fern_fjord": {
		"name": "Fern & Fjord",
		"blurb": "Fern green, glacier blue and crimson.",
		"desc": "Fern green and glacier blue with crimson blossom and sunny gold on cool white, soft shadows and a cheerful, chunky display face.",
		"rarity": "legendary", "collection": "world_nz", "swatch": [Color("1a7a6a"), Color("f8faf4"), Color("c8202e")],
		"colors": {
			"ink": Color("13221c"), "paper": Color("f8faf4"), "surface": Color("ffffff"), "muted": Color("4a5a52"),
			"line": Color("13221c"), "outline": Color("13221c"), "yellow": Color("f0c040"), "red": Color("b8202a"),
			"silver": Color("d8e2dc"), "focus": Color("1a7a6a"), "glow": Color("f8faf4"), "title": Color("f8faf4"),
			"title_outline": Color("0f4a40"), "page": Color("eaf2ec"),
		},
		"buttons": {
			"Primary": [Color("1a7a6a"), Color("ffffff")], "Secondary": [Color("c8202e"), Color("ffffff")],
			"Accent": [Color("f0c040"), Color("13221c")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("8a1a1a"), Color("ffffff")], "Ghost": [Color("f8faf4"), Color("13221c")],
		},
		"fonts": {
			"display": {"path": FONTS + "grandstander/Grandstander-ExtraBold.ttf", "scale": 0.9, "nudge": -2.2},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "flat", "button_radius": 16, "button_border": 2, "button_line": Color("13221c"), "lip": 0,
			"text_outline": 0, "button_shadow": [0.35, Vector2(0, 4), 4],
			"card_radius": 22, "card_border": 3, "card_shadow": [0.3, Vector2(0, 8), 8], "shadow_color": Color("0f4a40"),
			"row_radius": 14, "row_border": 2, "row_line": Color("d0e4d8"), "bar_radius": 16, "bar_border": 2,
			"field_radius": 12, "field_border": 2, "pill_radius": 999, "pill_border": 2, "tip_radius": 12,
			"title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("c8202e"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "circle", "plate_fill": Color("1a7a6a"), "plate_line": Color("c8202e")},
		"dashboard": {
			"label": "Fern & Fjord", "deco": "leaves",
			"tint_top": Color("1a7a6a"), "tint_top_a": 0.28, "tint_bottom": Color("f8faf4"),
			"tint_bottom_a": 0.72, "accent": Color("c8202e"), "accent2": Color("f0c040"),
			"card": Color("f8faf4"),
		},
	},
	"plumeria": {
		"name": "Plumeria",
		"blurb": "Lagoon turquoise, sea blue and blossom.",
		"desc": "Lagoon turquoise and deep sea blue with plumeria cream, blossom pink and sunny gold on white sand, round shapes and an easy-going surf-style display face.",
		"rarity": "legendary", "collection": "world_polynesia", "swatch": [Color("13808e"), Color("fbfaf2"), Color("e8507a")],
		"colors": {
			"ink": Color("102a36"), "paper": Color("fbfaf2"), "surface": Color("ffffff"), "muted": Color("465a64"),
			"line": Color("102a36"), "outline": Color("102a36"), "yellow": Color("f6c84a"), "red": Color("c42a44"),
			"silver": Color("d8e6e8"), "focus": Color("13808e"), "glow": Color("fbfaf2"), "title": Color("fbfaf2"),
			"title_outline": Color("0e5a6a"), "page": Color("e8f6f4"),
		},
		"buttons": {
			"Primary": [Color("13808e"), Color("ffffff")], "Secondary": [Color("d8406c"), Color("ffffff")],
			"Accent": [Color("f6c84a"), Color("102a36")], "Success": [Color("1f7a3a"), Color("ffffff")],
			"Danger": [Color("9a1a2a"), Color("ffffff")], "Ghost": [Color("fbfaf2"), Color("102a36")],
		},
		"fonts": {
			"display": {"path": FONTS + "originalsurfer/OriginalSurfer-Regular.ttf", "scale": 0.92},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 999, "button_border": 3, "button_line": Color("102a36"), "lip": 5,
			"text_outline": 0, "card_radius": 24, "card_border": 3, "card_shadow": [0.3, Vector2(0, 7), 6],
			"shadow_color": Color("0e5a6a"), "row_radius": 16, "row_border": 2, "row_line": Color("cfeae6"),
			"bar_radius": 999, "bar_border": 3, "field_radius": 16, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 14, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("e8507a"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "circle", "plate_fill": Color("13808e"), "plate_line": Color("f6c84a")},
		"dashboard": {
			"label": "Plumeria", "deco": "petals",
			"tint_top": Color("13808e"), "tint_top_a": 0.28, "tint_bottom": Color("fbfaf2"),
			"tint_bottom_a": 0.72, "accent": Color("e8507a"), "accent2": Color("f6c84a"),
			"card": Color("fbfaf2"),
		},
	},
	"zellige": {
		"name": "Zellige",
		"blurb": "Glazed green, cobalt and saffron tiles.",
		"desc": "Glazed zellige green and cobalt with saffron, terracotta and warm plaster cream, cut-corner buttons like mosaic pieces, star-shaped badges and a graceful, curving display face.",
		"rarity": "legendary", "collection": "world_morocco", "swatch": [Color("1a7a62"), Color("fbf5ea"), Color("2a4aa8")],
		"colors": {
			"ink": Color("1c2430"), "paper": Color("fbf5ea"), "surface": Color("ffffff"), "muted": Color("4e5560"),
			"line": Color("1c2430"), "outline": Color("1c2430"), "yellow": Color("f2b830"), "red": Color("b0322a"),
			"silver": Color("e2dcd2"), "focus": Color("1a7a62"), "glow": Color("fbf5ea"), "title": Color("fbf5ea"),
			"title_outline": Color("14584a"), "page": Color("f4ebdd"),
		},
		"buttons": {
			"Primary": [Color("1a7a62"), Color("ffffff")], "Secondary": [Color("2a4aa8"), Color("ffffff")],
			"Accent": [Color("f2b830"), Color("1c2430")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("9a2a22"), Color("ffffff")], "Ghost": [Color("fbf5ea"), Color("1c2430")],
		},
		"fonts": {
			"display": {"path": FONTS + "yesevaone/YesevaOne-Regular.ttf", "scale": 0.86},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "chamfer", "button_radius": 10, "button_border": 2, "button_line": Color("1c2430"), "lip": 5,
			"text_outline": 0, "card_radius": 14, "card_border": 3, "card_shadow": [0.35, Vector2(0, 6), 2],
			"shadow_color": Color("14584a"), "chamfer": true, "row_radius": 10, "row_border": 2, "row_line": Color("e8ddca"),
			"bar_radius": 10, "bar_border": 2, "field_radius": 10, "field_border": 2, "pill_radius": 999, "pill_border": 2,
			"tip_radius": 10, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("c8643a"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "burst", "plate_fill": Color("1a7a62"), "plate_line": Color("f2b830"), "corners": "chamfer"},
		"dashboard": {
			"label": "Zellige", "deco": "lanterns",
			"tint_top": Color("1a7a62"), "tint_top_a": 0.26, "tint_bottom": Color("fbf5ea"),
			"tint_bottom_a": 0.72, "accent": Color("2a4aa8"), "accent2": Color("f2b830"),
			"card": Color("fbf5ea"),
		},
	},
	"savanna_gold": {
		"name": "Savanna Gold",
		"blurb": "Golden grass, acacia green and sunset.",
		"desc": "Golden savanna grass and acacia green with sunset orange and earth brown on canvas cream, plank-straight buttons and a sturdy slab display face like a safari camp sign.",
		"rarity": "legendary", "collection": "world_kenya", "swatch": [Color("c05a1a"), Color("fdf6e6"), Color("3a6a3a")],
		"colors": {
			"ink": Color("2a1c10"), "paper": Color("fdf6e6"), "surface": Color("ffffff"), "muted": Color("5a4a38"),
			"line": Color("2a1c10"), "outline": Color("2a1c10"), "yellow": Color("f2b830"), "red": Color("b0401a"),
			"silver": Color("e4dac8"), "focus": Color("c05a1a"), "glow": Color("fdf6e6"), "title": Color("fdf6e6"),
			"title_outline": Color("6a3410"), "page": Color("f6ecd6"),
		},
		"buttons": {
			"Primary": [Color("b8521a"), Color("ffffff")], "Secondary": [Color("3a6a3a"), Color("ffffff")],
			"Accent": [Color("f2b830"), Color("2a1c10")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("8a1a14"), Color("ffffff")], "Ghost": [Color("fdf6e6"), Color("2a1c10")],
		},
		"fonts": {
			"display": {"path": FONTS + "bevan/Bevan-Regular.ttf", "scale": 0.8, "nudge": -1.1},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "flat", "button_radius": 6, "button_border": 3, "button_line": Color("2a1c10"), "lip": 5,
			"text_outline": 0, "card_radius": 10, "card_border": 3, "card_shadow": [0.4, Vector2(0, 7), 2],
			"shadow_color": Color("6a3410"), "row_radius": 8, "row_border": 2, "row_line": Color("ecdcc0"),
			"bar_radius": 8, "bar_border": 3, "field_radius": 8, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 8, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("f2b830"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "stamp", "plate_fill": Color("b8521a"), "plate_line": Color("f2b830")},
		"dashboard": {
			"label": "Savanna Gold", "deco": "sun",
			"tint_top": Color("d8742a"), "tint_top_a": 0.28, "tint_bottom": Color("fdf6e6"),
			"tint_bottom_a": 0.72, "accent": Color("3a6a3a"), "accent2": Color("f2b830"),
			"card": Color("fdf6e6"),
		},
	},
	"indigo_dye": {
		"name": "Indigo Dye",
		"blurb": "Deep indigo, resist white and sunny gold.",
		"desc": "Deep and mid indigo with resist-dye white, minibus yellow and palm green, round friendly buttons and a bold, swinging display face.",
		"rarity": "legendary", "collection": "world_nigeria", "swatch": [Color("1e2a6a"), Color("f7f5ee"), Color("f6c81e")],
		"colors": {
			"ink": Color("141a38"), "paper": Color("f7f5ee"), "surface": Color("ffffff"), "muted": Color("4a5068"),
			"line": Color("141a38"), "outline": Color("141a38"), "yellow": Color("f6c81e"), "red": Color("b8302a"),
			"silver": Color("dfe0e6"), "focus": Color("2e4aa0"), "glow": Color("f7f5ee"), "title": Color("f7f5ee"),
			"title_outline": Color("1e2a6a"), "page": Color("eceef4"),
		},
		"buttons": {
			"Primary": [Color("2e4aa0"), Color("ffffff")], "Secondary": [Color("1e7a46"), Color("ffffff")],
			"Accent": [Color("f6c81e"), Color("141a38")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("9a2420"), Color("ffffff")], "Ghost": [Color("f7f5ee"), Color("141a38")],
		},
		"fonts": {
			"display": {"path": FONTS + "agbalumo/Agbalumo-Regular.ttf", "scale": 0.9, "nudge": 1.8},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 16, "button_border": 3, "button_line": Color("141a38"), "lip": 5,
			"text_outline": 0, "card_radius": 18, "card_border": 3, "card_shadow": [0.35, Vector2(0, 7), 4],
			"shadow_color": Color("1e2a6a"), "row_radius": 12, "row_border": 2, "row_line": Color("dcdfea"),
			"bar_radius": 999, "bar_border": 3, "field_radius": 12, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 12, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("f6c81e"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "circle", "plate_fill": Color("2e4aa0"), "plate_line": Color("f6c81e")},
		"dashboard": {
			"label": "Indigo Dye", "deco": "confetti",
			"tint_top": Color("1e2a6a"), "tint_top_a": 0.3, "tint_bottom": Color("f7f5ee"),
			"tint_bottom_a": 0.72, "accent": Color("f6c81e"), "accent2": Color("1e7a46"),
			"card": Color("f7f5ee"),
		},
	},
	"protea_pink": {
		"name": "Protea Pink",
		"blurb": "Protea pink, fynbos green and sunny gold.",
		"desc": "Protea pink and deep rose with fynbos green, sunny gold and ocean blue on whitewash, plump rounded buttons and a big, bold, sunny display face.",
		"rarity": "legendary", "collection": "world_south_africa", "swatch": [Color("c8386a"), Color("fdf6f0"), Color("2e6e52")],
		"colors": {
			"ink": Color("2a1420"), "paper": Color("fdf6f0"), "surface": Color("ffffff"), "muted": Color("5a4650"),
			"line": Color("2a1420"), "outline": Color("2a1420"), "yellow": Color("f2b030"), "red": Color("b02a3a"),
			"silver": Color("e6dad8"), "focus": Color("c8386a"), "glow": Color("fdf6f0"), "title": Color("fdf6f0"),
			"title_outline": Color("8a1e44"), "page": Color("f8ece8"),
		},
		"buttons": {
			"Primary": [Color("c8386a"), Color("ffffff")], "Secondary": [Color("2e6e52"), Color("ffffff")],
			"Accent": [Color("f2b030"), Color("2a1420")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("8a1a24"), Color("ffffff")], "Ghost": [Color("fdf6f0"), Color("2a1420")],
		},
		"fonts": {
			"display": {"path": FONTS + "rammettoone/RammettoOne-Regular.ttf", "scale": 0.72, "nudge": -1.3},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 14, "button_border": 3, "button_line": Color("2a1420"), "lip": 6,
			"text_outline": 0, "card_radius": 20, "card_border": 3, "card_shadow": [0.35, Vector2(0, 7), 4],
			"shadow_color": Color("8a1e44"), "row_radius": 14, "row_border": 2, "row_line": Color("f0dcdc"),
			"bar_radius": 999, "bar_border": 3, "field_radius": 14, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 14, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("f2b030"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "ring", "plate_fill": Color("c8386a"), "plate_line": Color("f2b030")},
		"dashboard": {
			"label": "Protea Pink", "deco": "petals",
			"tint_top": Color("c8386a"), "tint_top_a": 0.26, "tint_bottom": Color("fdf6f0"),
			"tint_bottom_a": 0.72, "accent": Color("2e6e52"), "accent2": Color("f2b030"),
			"card": Color("fdf6f0"),
		},
	},
	"highlife": {
		"name": "Highlife",
		"blurb": "Ocean teal, cocoa brown and gold.",
		"desc": "Ocean teal and cocoa brown with golden yellow, coral and cream like a painted canoe, chunky rounded buttons and a warm, soft-edged retro display face.",
		"rarity": "legendary", "collection": "world_ghana", "swatch": [Color("1a7a7a"), Color("fcf6e8"), Color("f2b420")],
		"colors": {
			"ink": Color("241810"), "paper": Color("fcf6e8"), "surface": Color("ffffff"), "muted": Color("54463a"),
			"line": Color("241810"), "outline": Color("241810"), "yellow": Color("f2b420"), "red": Color("b8341e"),
			"silver": Color("e4dccc"), "focus": Color("1a7a7a"), "glow": Color("fcf6e8"), "title": Color("fcf6e8"),
			"title_outline": Color("6a3a1e"), "page": Color("f4ecd8"),
		},
		"buttons": {
			"Primary": [Color("1a7a7a"), Color("ffffff")], "Secondary": [Color("7a4a24"), Color("ffffff")],
			"Accent": [Color("f2b420"), Color("241810")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("9a2418"), Color("ffffff")], "Ghost": [Color("fcf6e8"), Color("241810")],
		},
		"fonts": {
			"display": {"path": FONTS + "caprasimo/Caprasimo-Regular.ttf", "scale": 0.86},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 12, "button_border": 3, "button_line": Color("241810"), "lip": 6,
			"text_outline": 0, "card_radius": 16, "card_border": 3, "card_shadow": [0.4, Vector2(0, 7), 3],
			"shadow_color": Color("6a3a1e"), "row_radius": 12, "row_border": 2, "row_line": Color("ecdcc4"),
			"bar_radius": 12, "bar_border": 3, "field_radius": 12, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 12, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("f2b420"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "hex", "plate_fill": Color("1a7a7a"), "plate_line": Color("f2b420")},
		"dashboard": {
			"label": "Highlife", "deco": "confetti",
			"tint_top": Color("1a7a7a"), "tint_top_a": 0.26, "tint_bottom": Color("fcf6e8"),
			"tint_bottom_a": 0.72, "accent": Color("7a4a24"), "accent2": Color("f2b420"),
			"card": Color("fcf6e8"),
		},
	},
	"highland_brew": {
		"name": "Highland Brew",
		"blurb": "Coffee brown, basket magenta and saffron.",
		"desc": "Roasted coffee brown with woven-basket magenta, saffron and highland green on cream, round pill buttons and a warm, rounded serif display face.",
		"rarity": "legendary", "collection": "world_ethiopia", "swatch": [Color("5a3420"), Color("fbf4ea"), Color("a82a6a")],
		"colors": {
			"ink": Color("22140e"), "paper": Color("fbf4ea"), "surface": Color("ffffff"), "muted": Color("54443a"),
			"line": Color("22140e"), "outline": Color("22140e"), "yellow": Color("f0b030"), "red": Color("b0302a"),
			"silver": Color("e2d8cc"), "focus": Color("a82a6a"), "glow": Color("fbf4ea"), "title": Color("fbf4ea"),
			"title_outline": Color("4a2a18"), "page": Color("f4eadc"),
		},
		"buttons": {
			"Primary": [Color("5a3420"), Color("ffffff")], "Secondary": [Color("a82a6a"), Color("ffffff")],
			"Accent": [Color("f0b030"), Color("22140e")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("8a1e1a"), Color("ffffff")], "Ghost": [Color("fbf4ea"), Color("22140e")],
		},
		"fonts": {
			"display": {"path": FONTS + "corben/Corben-Bold.ttf", "scale": 0.68},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 999, "button_border": 3, "button_line": Color("22140e"), "lip": 5,
			"text_outline": 0, "card_radius": 22, "card_border": 3, "card_shadow": [0.35, Vector2(0, 7), 5],
			"shadow_color": Color("4a2a18"), "row_radius": 16, "row_border": 2, "row_line": Color("ecdccc"),
			"bar_radius": 999, "bar_border": 3, "field_radius": 16, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 14, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("a82a6a"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "ring", "plate_fill": Color("5a3420"), "plate_line": Color("f0b030")},
		"dashboard": {
			"label": "Highland Brew", "deco": "leaves",
			"tint_top": Color("5a3420"), "tint_top_a": 0.26, "tint_bottom": Color("fbf4ea"),
			"tint_bottom_a": 0.72, "accent": Color("a82a6a"), "accent2": Color("f0b030"),
			"card": Color("fbf4ea"),
		},
	},
	"baobab_dusk": {
		"name": "Baobab Dusk",
		"blurb": "Sunset orange, red earth and leaf green.",
		"desc": "Sunset orange and red earth with chameleon green, warm gold and lemur grey on soft cream, plump rounded buttons and a chunky, playful display face.",
		"rarity": "legendary", "collection": "world_madagascar", "swatch": [Color("c8582a"), Color("fdf3e8"), Color("1e8a5a")],
		"colors": {
			"ink": Color("26140e"), "paper": Color("fdf3e8"), "surface": Color("ffffff"), "muted": Color("5a463a"),
			"line": Color("26140e"), "outline": Color("26140e"), "yellow": Color("f6c040"), "red": Color("b03a24"),
			"silver": Color("e6d8cc"), "focus": Color("c8582a"), "glow": Color("fdf3e8"), "title": Color("fdf3e8"),
			"title_outline": Color("7a2e16"), "page": Color("f6e8da"),
		},
		"buttons": {
			"Primary": [Color("c0522a"), Color("ffffff")], "Secondary": [Color("1e7a50"), Color("ffffff")],
			"Accent": [Color("f6c040"), Color("26140e")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("8a1e16"), Color("ffffff")], "Ghost": [Color("fdf3e8"), Color("26140e")],
		},
		"fonts": {
			"display": {"path": FONTS + "bagelfatone/BagelFatOne-Regular.ttf", "scale": 0.86, "nudge": 1.3},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 18, "button_border": 3, "button_line": Color("26140e"), "lip": 6,
			"text_outline": 0, "card_radius": 22, "card_border": 3, "card_shadow": [0.35, Vector2(0, 7), 5],
			"shadow_color": Color("7a2e16"), "row_radius": 16, "row_border": 2, "row_line": Color("f0dccc"),
			"bar_radius": 999, "bar_border": 3, "field_radius": 16, "field_border": 2, "pill_radius": 999,
			"pill_border": 2, "tip_radius": 14, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("f6c040"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "circle", "plate_fill": Color("c0522a"), "plate_line": Color("f6c040")},
		"dashboard": {
			"label": "Baobab Dusk", "deco": "fireflies",
			"tint_top": Color("d8642a"), "tint_top_a": 0.3, "tint_bottom": Color("fdf3e8"),
			"tint_bottom_a": 0.72, "accent": Color("1e7a50"), "accent2": Color("f6c040"),
			"card": Color("fdf3e8"),
		},
	},
	"desert_rose": {
		"name": "Desert Rose",
		"blurb": "Sea turquoise, dune gold and rose.",
		"desc": "Creek turquoise and dune gold with desert rose, brass and date brown on warm cream, crisp rounded buttons and a sharp, elegant serif display face.",
		"rarity": "legendary", "collection": "world_arabia", "swatch": [Color("0e7480"), Color("fbf6ec"), Color("e8b840")],
		"colors": {
			"ink": Color("22180f"), "paper": Color("fbf6ec"), "surface": Color("ffffff"), "muted": Color("56483a"),
			"line": Color("22180f"), "outline": Color("22180f"), "yellow": Color("e8b840"), "red": Color("b03a2a"),
			"silver": Color("e2dace"), "focus": Color("0e7480"), "glow": Color("fbf6ec"), "title": Color("fbf6ec"),
			"title_outline": Color("0a5058"), "page": Color("f4ecde"),
		},
		"buttons": {
			"Primary": [Color("0e7480"), Color("ffffff")], "Secondary": [Color("a8504a"), Color("ffffff")],
			"Accent": [Color("e8b840"), Color("22180f")], "Success": [Color("2a7a3a"), Color("ffffff")],
			"Danger": [Color("8a1e16"), Color("ffffff")], "Ghost": [Color("fbf6ec"), Color("22180f")],
		},
		"fonts": {
			"display": {"path": FONTS + "gloock/Gloock-Regular.ttf", "scale": 0.92},
			"heading": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 650},
			"body": {"path": "res://assets/fonts/Fredoka.ttf", "wght": 600},
		},
		"shape": {
			"button": "candy", "button_radius": 10, "button_border": 2, "button_line": Color("22180f"), "lip": 5,
			"text_outline": 0, "card_radius": 14, "card_border": 3, "card_shadow": [0.35, Vector2(0, 6), 2],
			"shadow_color": Color("0a5058"), "row_radius": 10, "row_border": 2, "row_line": Color("ecdfca"),
			"bar_radius": 10, "bar_border": 2, "field_radius": 10, "field_border": 2, "pill_radius": 999, "pill_border": 2,
			"tip_radius": 10, "title_outline": 12, "title_shadow": [0.5, 5], "title_shadow_color": Color("e8b840"),
		},
		"icons": {"fill": Color("ffffff"), "plate": "crest", "plate_fill": Color("0e7480"), "plate_line": Color("e8b840")},
		"dashboard": {
			"label": "Desert Rose", "deco": "stars",
			"tint_top": Color("0e7480"), "tint_top_a": 0.26, "tint_bottom": Color("fbf6ec"),
			"tint_bottom_a": 0.72, "accent": Color("a8504a"), "accent2": Color("e8b840"),
			"card": Color("fbf6ec"),
		},
	},
}


## Icon families: glyph name -> the family's own version (TileIcon draws both).
const ICON_VARIANTS := {
	"space": {"cart": "crate", "swords": "rocket", "trophy": "planet", "globe": "satellite", "entrance": "rocket"},
	"christmas": {"cart": "sack", "gift": "stocking", "gear": "candy_gear", "crown": "bell", "finale": "bell", "alert": "bell"},
	"halloween": {"cart": "cauldron", "users": "bats", "gift": "pumpkin", "crown": "witch_hat", "entrance": "bats",
		"finale": "pumpkin"},
	"filipino": {"swords": "jeepney", "cart": "sari_sari", "crown": "banderitas", "finale": "banderitas"},
	"cute": {"users": "hearts", "cart": "heart_bag", "trophy": "cute_trophy", "crown": "cute_star", "star": "cute_star",
		"finale": "hearts"},
	"harvest": {"cart": "basket", "gift": "pie"},
	"lunar": {"cart": "lantern", "gift": "red_envelope", "finale": "lantern"},
	"spring": {"gift": "egg", "star": "flower", "finale": "flower"},
}

static var _icon_styles := {}


static func has(id: String) -> bool:
	return THEMES.has(id)


## The theme with this id, or Cartoon Candy for an unknown one.
static func get_spec(id: String) -> Dictionary:
	return THEMES.get(id, THEMES[DEFAULT])


## How TileIcon draws icons in a theme: {fill, ink, line, corners, plate, plate_fill, plate_line,
## family} plus accent colours (gold, yellow, blue, red, pink, silver, sky, green, dark) from the
## theme's palette (Cartoon Candy keeps the original icon colours).
static func icon_style(id: String) -> Dictionary:
	if _icon_styles.has(id):
		return _icon_styles[id]
	var spec := get_spec(id)
	var c: Dictionary = spec["colors"]
	var b: Dictionary = spec["buttons"]
	var i: Dictionary = spec.get("icons", {})
	var original := id == DEFAULT or not THEMES.has(id)
	var style := {
		"fill": i.get("fill", Color.WHITE), "ink": i.get("ink", c["outline"]), "line": float(i.get("line", 0.07)),
		"corners": str(i.get("corners", "round")), "plate": str(i.get("plate", "")),
		"plate_fill": i.get("plate_fill", c["paper"]), "plate_line": i.get("plate_line", c["outline"]),
		"family": str(i.get("family", "")),
		"gold": AppTheme.GOLD if original else c["yellow"], "yellow": Color("ffcf3f") if original else c["yellow"],
		"blue": AppTheme.BLUE if original else b["Secondary"][0], "red": Color("ff5a5f") if original else b["Danger"][0],
		"pink": AppTheme.PINK if original else b["Primary"][0], "silver": Color("b9c2d6") if original else c["silver"],
		"sky": Color("7fd3ff") if original else (b["Secondary"][0] as Color).lightened(0.45),
		"green": AppTheme.MINT if original else b["Success"][0],
	}
	style["dark"] = (style["ink"] as Color).lerp(Color("4a3d6b"), 0.35)
	# On a dark plate glyphs are outlined in the plate's rim colour and dark accents lighten.
	if style["plate"] != "" and (style["plate_fill"] as Color).get_luminance() < 0.35:
		var rim: Color = style["plate_line"]
		# A light rim outlines the glyph; with a dark rim a mid tone reads on both plate and fill.
		style["plate_ink"] = rim if rim.get_luminance() > 0.35 else (style["fill"] as Color).lerp(style["ink"], 0.55)
		for key: String in ["gold", "yellow", "blue", "red", "pink", "silver", "sky", "green"]:
			if (style[key] as Color).get_luminance() < 0.45:
				style["plate_" + key] = (style[key] as Color).lightened(0.45)
	_icon_styles[id] = style
	return style


## The glyph to draw for `icon` in a theme: its family's version when it has one.
static func icon_name(id: String, icon: String) -> String:
	var family := str(get_spec(id).get("icons", {}).get("family", ""))
	return ICON_VARIANTS.get(family, {}).get(icon, icon)


## The Settings group (GROUPS) a theme is in.
static func group_of(id: String) -> String:
	for group: Dictionary in GROUPS:
		if id in group["themes"]:
			return group["key"]
	return GROUPS[0]["key"]


static func display_name(id: String) -> String:
	return str(get_spec(id)["name"])


## The active theme's home-screen tint, in DashboardThemes' format (tint_top, accent, card...).
static func dashboard() -> Dictionary:
	return get_spec(AppTheme.theme_id)["dashboard"]


## WCAG contrast ratio between two opaque colours (1 to 21).
static func contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(c: Color) -> float:
	var lin := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * lin.call(c.r) + 0.7152 * lin.call(c.g) + 0.0722 * lin.call(c.b)
