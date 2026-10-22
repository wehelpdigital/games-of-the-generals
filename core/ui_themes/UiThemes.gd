class_name UiThemes
extends RefCounted
## Interface themes: whole-UI looks the player picks in Settings (saved as ui/ui_theme). Each one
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
##   text moves down to look centred on the face; measured by tests/UiThemeShots).
##   Fonts are OFL (assets/fonts/themes/<family>/OFL.txt and SOURCE.txt).
## - shape: button style (candy: chunky with a bottom lip; flat; chamfer: cut corners; skew:
##   slanted with a glow; pixel: square with a blocky lip; ink: hand-cut corners with a printed
##   shadow), radii, borders and shadows of cards, rows, bars, fields, pills and tooltips.
## - dashboard: a tint in DashboardThemes' format for the home screen.
## - shop info (the "ui_theme" cosmetic category, see CosmeticCatalog): name, desc, rarity (its
##   price), collection (its shelf on the shop's Themes tab) and swatch. Cartoon Candy is free; the
##   rest are bought in the shop and worn through Loadout's "ui_theme" slot.
##
## Content surfaces stay light with dark ink in every theme, so text coloured in code (AppTheme.INK
## on cards, light wells, white rows) stays readable; the darker themes carry their mood in the
## buttons, borders, fonts and a dark backdrop glow.

const DEFAULT := "candy"
const ORDER := ["candy", "tactical", "royal", "minimal", "neon", "pixel", "ink", "wood"]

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
			"heading": {"path": FONTS + "kaushanscript/KaushanScript-Regular.ttf", "spacing": [-5, -4]},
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
		"dashboard": {
			"label": "Wood & Brass", "deco": "leaves",
			"tint_top": Color("2a1a0c"), "tint_top_a": 0.55, "tint_bottom": Color("5c3a1e"), "tint_bottom_a": 0.5,
			"accent": Color("c9a24a"), "accent2": Color("7a2e1a"), "card": Color("f3e7cc"),
		},
	},
}


static func has(id: String) -> bool:
	return THEMES.has(id)


## The theme with this id, or Cartoon Candy for an unknown one.
static func get_spec(id: String) -> Dictionary:
	return THEMES.get(id, THEMES[DEFAULT])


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
