class_name TileIcon
extends Control
## Small vector icons for tiles, buttons and bars (no emoji: web builds have no emoji font),
## drawn in a unit box scaled to the control, in the interface theme's icon style
## (UiThemes.icon_style): its fill, outline colour and weight, accent colours, corners (round;
## chamfer: cut corners and octagonal dots; pixel: an 8-bit grid; wobble: brush-drawn edges) and,
## from 30 px up, a plate behind the glyph (circle, glowing ring, hex, crest, stamp, square,
## burst). Themes in an icon family draw their own versions of the most visible glyphs
## (UiThemes.ICON_VARIANTS: a rocket for play in space themes, a cauldron shop at Halloween,
## a jeepney in the Filipino themes...); every other name falls back to the base glyph.
##
## Names: cart, bolt, trophy, shield, person, ranks, share, logout, swords, users, robot, globe,
## pin, camera, lock, check, crown, star, gear, board, center, gift, chat, expand, contract, close, eye, eye_off, and one per cosmetic
## category (category_icon()).

const GRID := 16  ## Cells across in the pixel style.
const PLATE_MIN := 30.0  ## Smaller icons skip the plate so the glyph keeps its size.
## Plate -> [glyph scale, glyph centre] inside it.
const PLATE_INNER := {"circle": [0.72, Vector2(0.5, 0.5)], "ring": [0.68, Vector2(0.5, 0.5)],
	"hex": [0.7, Vector2(0.5, 0.5)], "crest": [0.64, Vector2(0.5, 0.44)], "stamp": [0.7, Vector2(0.5, 0.5)],
	"square": [0.76, Vector2(0.5, 0.5)], "burst": [0.62, Vector2(0.5, 0.5)]}
## Every glyph this draws: the base set, the shop categories' and the icon families' versions.
const GLYPHS := ["cart", "bolt", "trophy", "shield", "person", "ranks", "share", "gear", "logout", "swords", "users",
	"robot", "globe", "pin", "camera", "lock", "check", "crown", "star", "center", "board", "gift", "chat", "alert", "megaphone",
	"expand", "contract", "close", "eye", "eye_off",
	"arena", "territory", "chip", "shape", "icons", "aura", "glow", "trail", "kill", "clip", "ambience", "topper", "taunt",
	"move", "entrance", "finale", "ui_theme", "decor", "crate", "rocket", "planet", "satellite", "sack", "stocking", "candy_gear", "bell", "cauldron", "bats", "pumpkin",
	"witch_hat", "jeepney", "sari_sari", "banderitas", "hearts", "heart_bag", "cute_trophy", "cute_star", "basket", "pie",
	"lantern", "red_envelope", "egg", "flower"]
## Shop categories -> glyph (My Board's category toggles, the shop rail).
const CATEGORY_ICONS := {"arena": "arena", "board": "board", "territory": "territory", "chip": "chip",
	"shape": "shape", "icons": "icons", "aura": "aura", "glow": "glow", "trail": "trail", "kill": "kill",
	"clip": "clip", "ambience": "ambience", "topper": "topper", "decor": "decor", "taunt": "taunt", "move": "move",
	"entrance": "entrance", "finale": "finale", "ui_theme": "ui_theme"}

var icon := ""
var fill := Color(0, 0, 0, 0)  ## The glyph's main colour; transparent: the theme's.
var ink := Color(0, 0, 0, 0)  ## Outlines; transparent: the theme's.

var _style: Dictionary
var _box_o := Vector2.ZERO  # The square drawing box on screen.
var _box_s := 1.0
var _gi_o := Vector2.ZERO  # Where the glyph's unit box sits in the drawing box (inside a plate).
var _gi_s := 1.0
var _lw := 2.0
var _pixel := false
var _on_plate := false  # Drawing the glyph over a plate (dark plates change some colours).
var _cells := {}  # Pixel style: Vector2i -> Color.


func _init(icon_name := "", icon_size := Vector2(40, 40)) -> void:
	icon = icon_name
	custom_minimum_size = icon_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The glyph for a shop category ("arena", "topper"...), drawn in the active theme's style.
static func category_icon(category: String) -> String:
	return str(CATEGORY_ICONS.get(category, "star"))


func set_icon(icon_name: String) -> void:
	icon = icon_name
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()  # The interface theme changed: new colours and shapes.


func _draw() -> void:
	_style = UiThemes.icon_style(AppTheme.theme_id)
	var side := minf(size.x, size.y)
	_box_o = (size - Vector2(side, side)) / 2.0
	_box_s = side
	_pixel = _style["corners"] == "pixel"
	_cells.clear()
	_gi_o = Vector2.ZERO
	_gi_s = 1.0
	_lw = maxf(1.5, side * float(_style["line"]))
	var plate: String = _style["plate"] if side >= PLATE_MIN else ""
	_on_plate = false
	if plate != "":
		_plate(plate)
		_on_plate = true
		var inner: Array = PLATE_INNER[plate]
		_gi_s = inner[0]
		_gi_o = (inner[1] as Vector2) - Vector2(_gi_s, _gi_s) / 2.0
		_lw = maxf(1.5, side * _gi_s * float(_style["line"]))
	_glyph(UiThemes.icon_name(AppTheme.theme_id, icon))
	if _pixel:
		_flush_cells()


func _glyph(glyph: String) -> void:
	match glyph:
		"cart":
			_poly([Vector2(0.14, 0.24), Vector2(0.9, 0.24), Vector2(0.8, 0.62), Vector2(0.26, 0.62)])
			_line([Vector2(0.02, 0.12), Vector2(0.14, 0.12), Vector2(0.26, 0.62)])
			_disc(Vector2(0.32, 0.8), 0.09)
			_disc(Vector2(0.74, 0.8), 0.09)
		"bolt":
			_poly([Vector2(0.58, 0.04), Vector2(0.18, 0.56), Vector2(0.46, 0.56), Vector2(0.36, 0.96),
				Vector2(0.84, 0.4), Vector2(0.56, 0.4), Vector2(0.7, 0.04)])
		"trophy", "cute_trophy":
			_arc(Vector2(0.22, 0.32), 0.14)
			_arc(Vector2(0.78, 0.32), 0.14)
			_poly([Vector2(0.24, 0.1), Vector2(0.76, 0.1), Vector2(0.72, 0.42), Vector2(0.58, 0.56), Vector2(0.56, 0.7),
				Vector2(0.7, 0.78), Vector2(0.7, 0.92), Vector2(0.3, 0.92), Vector2(0.3, 0.78), Vector2(0.44, 0.7),
				Vector2(0.42, 0.56), Vector2(0.28, 0.42)])
			if glyph == "cute_trophy":
				_heart(Vector2(0.5, 0.32), 0.15, "pink", 0.7)
		"shield":
			_poly([Vector2(0.5, 0.04), Vector2(0.88, 0.17), Vector2(0.84, 0.56), Vector2(0.5, 0.96),
				Vector2(0.16, 0.56), Vector2(0.12, 0.17)])
			_poly(_star(Vector2(0.5, 0.46), 0.2, 0.09, 5), "gold", 0.6)
		"person":
			_poly(_ellipse(Vector2(0.5, 0.92), Vector2(0.34, 0.34), PI, TAU, _steps()))
			_disc(Vector2(0.5, 0.32), 0.19)
		"ranks":
			for i in 3:
				var y := 0.22 + i * 0.24
				_poly([Vector2(0.14, y), Vector2(0.5, y + 0.2), Vector2(0.86, y), Vector2(0.86, y + 0.12),
					Vector2(0.5, y + 0.32), Vector2(0.14, y + 0.12)])
		"share":
			_line([Vector2(0.72, 0.2), Vector2(0.28, 0.5), Vector2(0.72, 0.8)], 1.4)
			_disc(Vector2(0.72, 0.2), 0.15)
			_disc(Vector2(0.28, 0.5), 0.15)
			_disc(Vector2(0.72, 0.8), 0.15)
		"gear", "candy_gear":
			var teeth: Array = []
			for i in 16:
				var a := TAU * (i + 0.5) / 16.0 - PI / 2.0
				teeth.append(Vector2(0.5, 0.5) + Vector2.from_angle(a) * (0.46 if i % 2 == 0 else 0.34))
			_poly(teeth)
			if glyph == "candy_gear":  # Candy-cane stripes on every other tooth.
				for i in range(0, 16, 4):
					var a := TAU * (i + 0.5) / 16.0 - PI / 2.0
					_poly([Vector2(0.5, 0.5) + Vector2.from_angle(a - 0.2) * 0.32, Vector2(0.5, 0.5) + Vector2.from_angle(a - 0.12) * 0.46,
						Vector2(0.5, 0.5) + Vector2.from_angle(a + 0.12) * 0.46, Vector2(0.5, 0.5) + Vector2.from_angle(a + 0.2) * 0.32],
						Color("d62f3a"), 0.0)
				_disc(Vector2(0.5, 0.5), 0.13, Color("2f8f4e"))
			else:
				_disc(Vector2(0.5, 0.5), 0.13, "yellow")
		"logout":
			_poly([Vector2(0.12, 0.1), Vector2(0.56, 0.1), Vector2(0.56, 0.9), Vector2(0.12, 0.9)])
			_poly([Vector2(0.42, 0.42), Vector2(0.7, 0.42), Vector2(0.7, 0.28), Vector2(0.94, 0.5), Vector2(0.7, 0.72),
				Vector2(0.7, 0.58), Vector2(0.42, 0.58)], "yellow")
		"swords":
			for flip: float in [1.0, -1.0]:
				_blade(Vector2(0.5 - 0.36 * flip, 0.1), Vector2(0.5 + 0.3 * flip, 0.82))
		"users":
			_poly(_ellipse(Vector2(0.66, 0.9), Vector2(0.28, 0.28), PI, TAU, _steps()), "silver")
			_disc(Vector2(0.66, 0.38), 0.15, "silver")
			_poly(_ellipse(Vector2(0.36, 0.94), Vector2(0.3, 0.3), PI, TAU, _steps()))
			_disc(Vector2(0.36, 0.42), 0.16)
		"robot":
			_line([Vector2(0.5, 0.2), Vector2(0.5, 0.08)])
			_disc(Vector2(0.5, 0.07), 0.06, "red", 0.8)
			_poly([Vector2(0.16, 0.22), Vector2(0.84, 0.22), Vector2(0.84, 0.74), Vector2(0.16, 0.74)])
			_disc(Vector2(0.36, 0.46), 0.08, "blue", 0.6)
			_disc(Vector2(0.64, 0.46), 0.08, "blue", 0.6)
			_poly([Vector2(0.3, 0.8), Vector2(0.7, 0.8), Vector2(0.7, 0.94), Vector2(0.3, 0.94)])
		"globe":
			_disc(Vector2(0.5, 0.5), 0.42, "sky")
			_line(_ellipse(Vector2(0.5, 0.5), Vector2(0.18, 0.42), 0.0, TAU, _steps()) + [Vector2(0.68, 0.5)], 0.8)
			_line([Vector2(0.08, 0.5), Vector2(0.92, 0.5)], 0.8)
		"pin":
			_poly([Vector2(0.5, 0.96)] + _ellipse(Vector2(0.5, 0.38), Vector2(0.32, 0.32), PI * 0.8, PI * 2.2, _steps()), "red")
			_disc(Vector2(0.5, 0.38), 0.12, "fill", 0.6)
		"camera":
			_poly([Vector2(0.08, 0.3), Vector2(0.3, 0.3), Vector2(0.38, 0.16), Vector2(0.62, 0.16), Vector2(0.7, 0.3),
				Vector2(0.92, 0.3), Vector2(0.92, 0.84), Vector2(0.08, 0.84)])
			_disc(Vector2(0.5, 0.56), 0.18, "blue")
		"lock":
			_arc(Vector2(0.5, 0.42), 0.2, 1.6, PI, TAU)
			_poly([Vector2(0.18, 0.42), Vector2(0.82, 0.42), Vector2(0.82, 0.92), Vector2(0.18, 0.92)], "gold")
		"check":
			_poly([Vector2(0.08, 0.52), Vector2(0.24, 0.36), Vector2(0.4, 0.54), Vector2(0.78, 0.14), Vector2(0.94, 0.3),
				Vector2(0.4, 0.86)])
		"crown":
			_poly([Vector2(0.08, 0.3), Vector2(0.3, 0.52), Vector2(0.5, 0.18), Vector2(0.7, 0.52), Vector2(0.92, 0.3),
				Vector2(0.84, 0.82), Vector2(0.16, 0.82)], "gold")
		"star":
			_poly(_star(Vector2(0.5, 0.54), 0.46, 0.2, 5), "gold")
		"center":  # Centre the view: a target ring with four ticks and a dot.
			_disc(Vector2(0.5, 0.5), 0.3)
			for tick: Array in [[Vector2(0.5, 0.02), Vector2(0.5, 0.2)], [Vector2(0.5, 0.8), Vector2(0.5, 0.98)],
					[Vector2(0.02, 0.5), Vector2(0.2, 0.5)], [Vector2(0.8, 0.5), Vector2(0.98, 0.5)]]:
				_line(tick, 1.4)
			_disc(Vector2(0.5, 0.5), 0.11, "blue")
		"close":  # Close a window: an X.
			_line([Vector2(0.2, 0.2), Vector2(0.8, 0.8)], 2.4)
			_line([Vector2(0.8, 0.2), Vector2(0.2, 0.8)], 2.4)
		"eye", "eye_off":  # Show a password (an open eye), or hide it again (the eye struck through).
			_oval(Vector2(0.5, 0.5), Vector2(0.46, 0.28))
			_disc(Vector2(0.5, 0.5), 0.17, "blue")
			_disc(Vector2(0.5, 0.5), 0.07, "ink", 0.0)
			if glyph == "eye_off":
				_line([Vector2(0.12, 0.88), Vector2(0.88, 0.12)], 1.8)
		"expand", "contract":  # Make a window bigger (arrows out to the corners) or smaller (arrows in).
			var out := glyph == "expand"
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var tip := Vector2(0.5, 0.5) + corner * (0.44 if out else 0.08)  # Where the arrow points.
				var back := -corner * 0.3 if out else corner * 0.3  # Its head's two sides run back from the tip.
				_line([Vector2(0.5, 0.5) + corner * (0.12 if out else 0.44), tip + back * 0.5], 1.3)
				_poly([tip, tip + Vector2(back.x, 0.0), tip + Vector2(0.0, back.y)])
		"board":
			_poly([Vector2(0.08, 0.12), Vector2(0.92, 0.12), Vector2(0.92, 0.88), Vector2(0.08, 0.88)])
			for x: float in [0.36, 0.64]:  # A 3x3 grid of squares.
				_line([Vector2(x, 0.12), Vector2(x, 0.88)], 0.7)
			for y: float in [0.373, 0.627]:
				_line([Vector2(0.08, y), Vector2(0.92, y)], 0.7)
			_disc(Vector2(0.22, 0.75), 0.1, "pink")
			_disc(Vector2(0.78, 0.25), 0.1, "blue")
		"gift":  # A present with a bow.
			_poly([Vector2(0.14, 0.44), Vector2(0.86, 0.44), Vector2(0.86, 0.92), Vector2(0.14, 0.92)], "pink")
			_poly([Vector2(0.08, 0.3), Vector2(0.92, 0.3), Vector2(0.92, 0.46), Vector2(0.08, 0.46)], "pink")
			_poly([Vector2(0.43, 0.3), Vector2(0.57, 0.3), Vector2(0.57, 0.92), Vector2(0.43, 0.92)], "gold", 0.7)
			_oval(Vector2(0.36, 0.2), Vector2(0.13, 0.09), "gold", 0.8)
			_oval(Vector2(0.64, 0.2), Vector2(0.13, 0.09), "gold", 0.8)
		"chat":  # A speech bubble with three dots.
			_poly([Vector2(0.26, 0.72), Vector2(0.16, 0.94), Vector2(0.46, 0.76)])
			_oval(Vector2(0.5, 0.44), Vector2(0.44, 0.34))
			for x: float in [0.32, 0.5, 0.68]:
				_disc(Vector2(x, 0.44), 0.055, "ink", 0.0)
		"alert":  # Notifications: a bell with its clapper and a knob on top.
			_disc(Vector2(0.5, 0.12), 0.07, "fill", 0.8)
			_poly([Vector2(0.5, 0.16), Vector2(0.7, 0.24), Vector2(0.76, 0.46), Vector2(0.8, 0.66), Vector2(0.92, 0.76),
				Vector2(0.08, 0.76), Vector2(0.2, 0.66), Vector2(0.24, 0.46), Vector2(0.3, 0.24)], "gold")
			_disc(Vector2(0.5, 0.86), 0.09, "gold", 0.8)
		"megaphone":  # Announcements: a horn calling out, with sound lines.
			_poly([Vector2(0.08, 0.4), Vector2(0.28, 0.4), Vector2(0.72, 0.16), Vector2(0.72, 0.84), Vector2(0.28, 0.6),
				Vector2(0.08, 0.6)], "red")
			_oval(Vector2(0.73, 0.5), Vector2(0.07, 0.34), "yellow", 0.8)
			_poly([Vector2(0.24, 0.6), Vector2(0.36, 0.64), Vector2(0.32, 0.84), Vector2(0.2, 0.84)], "fill", 0.7)
			_line([Vector2(0.86, 0.32), Vector2(0.96, 0.24)], 0.9)
			_line([Vector2(0.88, 0.5), Vector2(0.98, 0.5)], 0.9)
			_line([Vector2(0.86, 0.68), Vector2(0.96, 0.76)], 0.9)
		# --- Shop categories ------------------------------------------------------------------
		"arena":  # Hills under a sun.
			_disc(Vector2(0.74, 0.24), 0.13, "yellow")
			_poly([Vector2(0.04, 0.88), Vector2(0.32, 0.38), Vector2(0.5, 0.62), Vector2(0.66, 0.34), Vector2(0.96, 0.88)], "green")
		"territory":  # A folded map with a half coloured in.
			_poly([Vector2(0.08, 0.18), Vector2(0.36, 0.08), Vector2(0.64, 0.18), Vector2(0.92, 0.08), Vector2(0.92, 0.82),
				Vector2(0.64, 0.92), Vector2(0.36, 0.82), Vector2(0.08, 0.92)])
			_poly([Vector2(0.08, 0.18), Vector2(0.36, 0.08), Vector2(0.36, 0.82), Vector2(0.08, 0.92)], "sky", 0.0)
			_line([Vector2(0.36, 0.08), Vector2(0.36, 0.82)], 0.7)
			_line([Vector2(0.64, 0.18), Vector2(0.64, 0.92)], 0.7)
		"chip":  # A game chip.
			_disc(Vector2(0.5, 0.5), 0.42, "gold")
			_disc(Vector2(0.5, 0.5), 0.26, "fill", 0.8)
			_poly(_star(Vector2(0.5, 0.52), 0.15, 0.07, 5), "gold", 0.5)
		"shape":  # A die.
			_poly([Vector2(0.14, 0.14), Vector2(0.86, 0.14), Vector2(0.86, 0.86), Vector2(0.14, 0.86)])
			for pip: Vector2 in [Vector2(0.32, 0.32), Vector2(0.68, 0.32), Vector2(0.5, 0.5), Vector2(0.32, 0.68), Vector2(0.68, 0.68)]:
				_disc(pip, 0.075, "ink", 0.0)
		"icons":  # A rank badge.
			_disc(Vector2(0.5, 0.5), 0.42, "blue")
			_poly([Vector2(0.24, 0.42), Vector2(0.5, 0.58), Vector2(0.76, 0.42), Vector2(0.76, 0.56), Vector2(0.5, 0.72),
				Vector2(0.24, 0.56)])
		"aura":  # A sparkle in a halo.
			_arc(Vector2(0.5, 0.5), 0.4, 1.2)
			_poly([Vector2(0.5, 0.1), Vector2(0.58, 0.42), Vector2(0.9, 0.5), Vector2(0.58, 0.58), Vector2(0.5, 0.9),
				Vector2(0.42, 0.58), Vector2(0.1, 0.5), Vector2(0.42, 0.42)], "yellow")
		"glow":  # A sun with rays.
			for i in 8:
				var a := TAU * i / 8.0
				_line([Vector2(0.5, 0.5) + Vector2.from_angle(a) * 0.3, Vector2(0.5, 0.5) + Vector2.from_angle(a) * 0.46], 1.3)
			_disc(Vector2(0.5, 0.5), 0.22, "yellow")
		"trail":  # A piece speeding along.
			for y: float in [0.34, 0.5, 0.66]:
				_line([Vector2(0.06 + absf(y - 0.5) * 0.4, y), Vector2(0.5, y)], 1.2)
			_disc(Vector2(0.7, 0.5), 0.2)
		"kill":  # A burst.
			_poly(_star(Vector2(0.5, 0.5), 0.47, 0.26, 9), "yellow")
			_poly(_star(Vector2(0.5, 0.5), 0.24, 0.13, 7), "red", 0.6)
		"clip":  # A clapperboard.
			_poly([Vector2(0.1, 0.4), Vector2(0.9, 0.4), Vector2(0.9, 0.9), Vector2(0.1, 0.9)])
			_poly([Vector2(0.1, 0.24), Vector2(0.86, 0.08), Vector2(0.9, 0.24), Vector2(0.14, 0.4)], "gold")
			_line([Vector2(0.1, 0.56), Vector2(0.9, 0.56)], 0.7)
		"ambience":  # A cloud.
			var cloud: Array = _ellipse(Vector2(0.3, 0.6), Vector2(0.17, 0.17), PI * 0.5, PI * 1.5, 8) \
				+ _ellipse(Vector2(0.52, 0.46), Vector2(0.24, 0.24), PI * 1.1, PI * 1.95, 10) \
				+ _ellipse(Vector2(0.74, 0.6), Vector2(0.17, 0.17), PI * 1.5, PI * 2.5, 8)
			_poly(cloud)
		"topper":  # A flag on a pole.
			_line([Vector2(0.24, 0.06), Vector2(0.24, 0.94)], 1.3)
			_poly([Vector2(0.26, 0.1), Vector2(0.86, 0.24), Vector2(0.26, 0.5)], "red")
			_oval(Vector2(0.24, 0.92), Vector2(0.16, 0.05), "fill", 0.8)
		"decor":  # A table lamp beside a mug.
			_poly([Vector2(0.18, 0.16), Vector2(0.5, 0.16), Vector2(0.62, 0.46), Vector2(0.06, 0.46)], "gold")
			_line([Vector2(0.34, 0.46), Vector2(0.34, 0.82)], 1.2)
			_oval(Vector2(0.34, 0.86), Vector2(0.18, 0.06), "fill", 0.8)
			_poly([Vector2(0.62, 0.56), Vector2(0.9, 0.56), Vector2(0.87, 0.9), Vector2(0.65, 0.9)], "red")
			_line([Vector2(0.9, 0.62), Vector2(0.97, 0.7), Vector2(0.89, 0.8)], 0.8)
		"taunt":  # A cream pie with a cherry.
			_poly([Vector2(0.1, 0.56), Vector2(0.9, 0.56), Vector2(0.8, 0.86), Vector2(0.2, 0.86)], "gold")
			_poly(_ellipse(Vector2(0.5, 0.58), Vector2(0.38, 0.28), PI, TAU, _steps()))
			_disc(Vector2(0.5, 0.26), 0.08, "red")
		"move":  # A dashed path ending in an arrow.
			_disc(Vector2(0.18, 0.8), 0.1)
			for dash: Array in [[Vector2(0.28, 0.7), Vector2(0.38, 0.6)], [Vector2(0.46, 0.52), Vector2(0.56, 0.42)]]:
				_line(dash, 1.4)
			_poly([Vector2(0.58, 0.24), Vector2(0.92, 0.08), Vector2(0.76, 0.42)], "yellow")
		"entrance":  # A piece floating down under a parachute.
			for x: float in [0.12, 0.36, 0.64, 0.88]:
				_line([Vector2(x, 0.4), Vector2(0.5, 0.74)], 0.6)
			_poly(_ellipse(Vector2(0.5, 0.42), Vector2(0.42, 0.32), PI, TAU, _steps()), "red")
			_line([Vector2(0.36, 0.42), Vector2(0.4, 0.12)], 0.5)
			_line([Vector2(0.64, 0.42), Vector2(0.6, 0.12)], 0.5)
			_disc(Vector2(0.5, 0.82), 0.12)
		"finale":  # Fireworks: a burst of rays with coloured tips.
			var tips := ["red", "yellow", "blue", "green", "pink", "gold", "sky", "red"]
			for i in 8:
				var a := TAU * i / 8.0 - PI / 2.0
				_line([Vector2(0.5, 0.46) + Vector2.from_angle(a) * 0.14, Vector2(0.5, 0.46) + Vector2.from_angle(a) * 0.36], 1.1)
				_disc(Vector2(0.5, 0.46) + Vector2.from_angle(a) * 0.4, 0.06, tips[i], 0.6)
			_poly(_star(Vector2(0.5, 0.46), 0.13, 0.06, 5), "gold", 0.6)
			_line([Vector2(0.5, 0.62), Vector2(0.46, 0.8), Vector2(0.52, 0.96)], 0.7)
		"ui_theme":  # A painter's palette.
			_oval(Vector2(0.5, 0.52), Vector2(0.44, 0.36))
			_arc(Vector2(0.66, 0.7), 0.07, 0.8)
			for dab: Array in [[Vector2(0.3, 0.42), "pink"], [Vector2(0.48, 0.3), "blue"], [Vector2(0.68, 0.36), "yellow"],
					[Vector2(0.3, 0.64), "green"]]:
				_disc(dab[0], 0.08, dab[1], 0.6)
		# --- Family versions --------------------------------------------------------------------
		"crate":  # Space shop: a holo crate.
			_poly([Vector2(0.12, 0.24), Vector2(0.88, 0.24), Vector2(0.88, 0.88), Vector2(0.12, 0.88)])
			_poly([Vector2(0.12, 0.5), Vector2(0.88, 0.5), Vector2(0.88, 0.62), Vector2(0.12, 0.62)], "sky", 0.6)
			_line([Vector2(0.12, 0.24), Vector2(0.5, 0.1), Vector2(0.88, 0.24)], 0.8)
			_disc(Vector2(0.5, 0.75), 0.06, "gold", 0.6)
		"rocket":  # Space play.
			_poly([Vector2(0.32, 0.52), Vector2(0.14, 0.74), Vector2(0.32, 0.72)], "red")
			_poly([Vector2(0.68, 0.52), Vector2(0.86, 0.74), Vector2(0.68, 0.72)], "red")
			_poly([Vector2(0.38, 0.72), Vector2(0.62, 0.72), Vector2(0.5, 0.97)], "yellow", 0.7)
			_poly([Vector2(0.5, 0.04), Vector2(0.68, 0.3), Vector2(0.68, 0.72), Vector2(0.32, 0.72), Vector2(0.32, 0.3)])
			_disc(Vector2(0.5, 0.36), 0.09, "sky", 0.7)
		"planet":  # Space rankings: a ringed planet.
			_line(_ellipse(Vector2(0.5, 0.52), Vector2(0.46, 0.13), PI, TAU, 16), 1.3)
			_disc(Vector2(0.5, 0.5), 0.3, "pink")
			_line(_ellipse(Vector2(0.5, 0.52), Vector2(0.46, 0.13), 0.0, PI, 16), 1.3)
		"satellite":
			_poly([Vector2(0.04, 0.42), Vector2(0.3, 0.42), Vector2(0.3, 0.58), Vector2(0.04, 0.58)], "blue")
			_poly([Vector2(0.7, 0.42), Vector2(0.96, 0.42), Vector2(0.96, 0.58), Vector2(0.7, 0.58)], "blue")
			_poly([Vector2(0.5, 0.3), Vector2(0.7, 0.5), Vector2(0.5, 0.7), Vector2(0.3, 0.5)])
			_line([Vector2(0.5, 0.3), Vector2(0.5, 0.12)])
			_disc(Vector2(0.5, 0.1), 0.06, "red", 0.8)
		"sack":  # Christmas shop: a gift sack.
			_poly([Vector2(0.36, 0.24), Vector2(0.5, 0.06), Vector2(0.64, 0.24)], Color("d62f3a"))
			_poly([Vector2(0.3, 0.3), Vector2(0.7, 0.3), Vector2(0.88, 0.7), Vector2(0.78, 0.92), Vector2(0.22, 0.92),
				Vector2(0.12, 0.7)], Color("d62f3a"))
			_poly([Vector2(0.32, 0.22), Vector2(0.68, 0.22), Vector2(0.68, 0.32), Vector2(0.32, 0.32)], "gold", 0.8)
		"stocking":  # Christmas gift.
			_poly([Vector2(0.34, 0.2), Vector2(0.66, 0.2), Vector2(0.66, 0.58), Vector2(0.88, 0.7), Vector2(0.86, 0.88),
				Vector2(0.6, 0.92), Vector2(0.36, 0.78)], Color("d62f3a"))
			_poly([Vector2(0.28, 0.06), Vector2(0.72, 0.06), Vector2(0.72, 0.24), Vector2(0.28, 0.24)])
		"bell":  # Christmas awards.
			_disc(Vector2(0.5, 0.12), 0.07, "gold", 0.8)
			_poly([Vector2(0.32, 0.26), Vector2(0.68, 0.26), Vector2(0.74, 0.62), Vector2(0.88, 0.78), Vector2(0.12, 0.78),
				Vector2(0.26, 0.62)], "gold")
			_disc(Vector2(0.5, 0.86), 0.08, "gold", 0.8)
			_poly([Vector2(0.32, 0.2), Vector2(0.5, 0.3), Vector2(0.68, 0.2), Vector2(0.62, 0.34), Vector2(0.38, 0.34)], Color("d62f3a"), 0.6)
		"cauldron":  # Halloween shop.
			for bubble: Array in [[Vector2(0.36, 0.28), 0.08], [Vector2(0.56, 0.2), 0.1], [Vector2(0.7, 0.32), 0.06]]:
				_disc(bubble[0], bubble[1], Color("7bd84e"), 0.7)
			_poly([Vector2(0.86, 0.42)] + _ellipse(Vector2(0.5, 0.6), Vector2(0.38, 0.32), 0.0, PI, _steps()) + [Vector2(0.14, 0.42)], "dark")
			_poly([Vector2(0.08, 0.36), Vector2(0.92, 0.36), Vector2(0.92, 0.46), Vector2(0.08, 0.46)], "dark")
			_poly([Vector2(0.14, 0.46), Vector2(0.86, 0.46), Vector2(0.86, 0.5), Vector2(0.14, 0.5)], Color("7bd84e"), 0.0)
		"bats":  # Halloween friends.
			_bat(Vector2(0.36, 0.6), 0.34)
			_bat(Vector2(0.7, 0.3), 0.24)
		"pumpkin":  # Halloween gift.
			_poly([Vector2(0.46, 0.26), Vector2(0.54, 0.26), Vector2(0.6, 0.08), Vector2(0.5, 0.06)], Color("3f8f3a"), 0.8)
			_oval(Vector2(0.3, 0.6), Vector2(0.22, 0.32), Color("ff8a1f"))
			_oval(Vector2(0.7, 0.6), Vector2(0.22, 0.32), Color("ff8a1f"))
			_oval(Vector2(0.5, 0.6), Vector2(0.24, 0.34), Color("ff9a33"))
			_poly([Vector2(0.38, 0.5), Vector2(0.46, 0.5), Vector2(0.42, 0.42)], "ink", 0.0)
			_poly([Vector2(0.54, 0.5), Vector2(0.62, 0.5), Vector2(0.58, 0.42)], "ink", 0.0)
			_poly([Vector2(0.36, 0.66), Vector2(0.64, 0.66), Vector2(0.56, 0.74), Vector2(0.44, 0.74)], "ink", 0.0)
		"witch_hat":  # Halloween awards.
			_oval(Vector2(0.5, 0.82), Vector2(0.46, 0.11), "dark")
			_poly([Vector2(0.26, 0.82), Vector2(0.74, 0.82), Vector2(0.62, 0.42), Vector2(0.7, 0.08), Vector2(0.42, 0.36)], "dark")
			_poly([Vector2(0.29, 0.74), Vector2(0.71, 0.74), Vector2(0.68, 0.64), Vector2(0.32, 0.64)], Color("ff8a1f"), 0.7)
		"jeepney":  # Filipino play: a jeepney side on.
			_poly([Vector2(0.16, 0.2), Vector2(0.92, 0.2), Vector2(0.92, 0.27), Vector2(0.16, 0.27)], "silver", 0.7)
			_poly([Vector2(0.04, 0.72), Vector2(0.04, 0.46), Vector2(0.14, 0.44), Vector2(0.2, 0.27), Vector2(0.9, 0.27),
				Vector2(0.96, 0.44), Vector2(0.96, 0.72)], "red")
			for x: float in [0.28, 0.48, 0.68]:
				_poly([Vector2(x, 0.32), Vector2(x + 0.15, 0.32), Vector2(x + 0.15, 0.44), Vector2(x, 0.44)], "sky", 0.6)
			_line([Vector2(0.06, 0.56), Vector2(0.94, 0.56)], 0.7, "gold")
			_disc(Vector2(0.26, 0.74), 0.12, "dark")
			_disc(Vector2(0.74, 0.74), 0.12, "dark")
			_disc(Vector2(0.26, 0.74), 0.05, "silver", 0.0)
			_disc(Vector2(0.74, 0.74), 0.05, "silver", 0.0)
		"sari_sari":  # Filipino shop: a corner store with an awning.
			_poly([Vector2(0.12, 0.36), Vector2(0.88, 0.36), Vector2(0.88, 0.92), Vector2(0.12, 0.92)])
			_poly([Vector2(0.22, 0.46), Vector2(0.78, 0.46), Vector2(0.78, 0.72), Vector2(0.22, 0.72)], "dark", 0.7)
			for item: Array in [[0.34, "gold"], [0.5, "red"], [0.66, "green"]]:
				_disc(Vector2(item[0], 0.66), 0.055, item[1], 0.5)
			_poly([Vector2(0.06, 0.36), Vector2(0.94, 0.36), Vector2(0.84, 0.12), Vector2(0.16, 0.12)], "fill")
			for x: float in [0.2, 0.44, 0.68]:
				_poly([Vector2(x, 0.12), Vector2(x + 0.12, 0.12), Vector2(x + 0.1, 0.36), Vector2(x - 0.04, 0.36)], "red", 0.0)
			_line([Vector2(0.06, 0.36), Vector2(0.94, 0.36), Vector2(0.84, 0.12), Vector2(0.16, 0.12), Vector2(0.06, 0.36)])
		"banderitas":  # Filipino awards: a crown under a string of little flags.
			_line([Vector2(0.02, 0.1), Vector2(0.5, 0.2), Vector2(0.98, 0.1)], 0.6)
			for flag: Array in [[0.14, "red"], [0.32, "blue"], [0.5, "yellow"], [0.68, "green"], [0.86, "pink"]]:
				var x: float = flag[0]
				var y := 0.12 + (0.08 - absf(x - 0.5) * 0.2)
				_poly([Vector2(x - 0.07, y), Vector2(x + 0.07, y), Vector2(x, y + 0.14)], flag[1], 0.5)
			_poly([Vector2(0.12, 0.44), Vector2(0.32, 0.62), Vector2(0.5, 0.36), Vector2(0.68, 0.62), Vector2(0.88, 0.44),
				Vector2(0.8, 0.92), Vector2(0.2, 0.92)], "gold")
		"hearts":  # Cute friends.
			_heart(Vector2(0.38, 0.58), 0.3, "pink")
			_heart(Vector2(0.68, 0.36), 0.22, "red")
		"heart_bag":  # Cute shop.
			_arc(Vector2(0.5, 0.34), 0.17, 1.3, PI, TAU)
			_poly([Vector2(0.16, 0.34), Vector2(0.84, 0.34), Vector2(0.9, 0.92), Vector2(0.1, 0.92)], "pink")
			_heart(Vector2(0.5, 0.62), 0.18, "fill", 0.7)
		"cute_star":  # Cute awards: a chubby star with a face.
			_poly(_star(Vector2(0.5, 0.54), 0.47, 0.28, 5), "gold", 1.1)
			_disc(Vector2(0.41, 0.52), 0.04, "ink", 0.0)
			_disc(Vector2(0.59, 0.52), 0.04, "ink", 0.0)
			_line(_ellipse(Vector2(0.5, 0.58), Vector2(0.07, 0.05), 0.2, PI - 0.2, 6), 0.6)
		"basket":  # Harvest shop.
			_arc(Vector2(0.5, 0.46), 0.3, 1.4, PI, TAU)
			_disc(Vector2(0.38, 0.42), 0.11, "red")
			_disc(Vector2(0.6, 0.4), 0.12, Color("ff8a1f"))
			_poly([Vector2(0.1, 0.46), Vector2(0.9, 0.46), Vector2(0.78, 0.9), Vector2(0.22, 0.9)], Color("c8963e"))
			_line([Vector2(0.14, 0.62), Vector2(0.86, 0.62)], 0.6)
			_line([Vector2(0.18, 0.76), Vector2(0.82, 0.76)], 0.6)
		"pie":  # Harvest gift.
			_oval(Vector2(0.5, 0.64), Vector2(0.44, 0.22), Color("c8963e"))
			_oval(Vector2(0.5, 0.56), Vector2(0.4, 0.18), Color("e8b05a"))
			for x: float in [0.36, 0.5, 0.64]:
				_line([Vector2(x - 0.06, 0.44), Vector2(x + 0.06, 0.68)], 0.6)
			_line([Vector2(0.4, 0.3), Vector2(0.44, 0.18), Vector2(0.4, 0.08)], 0.7)
			_line([Vector2(0.6, 0.3), Vector2(0.64, 0.18), Vector2(0.6, 0.08)], 0.7)
		"lantern":  # Lunar shop.
			_line([Vector2(0.5, 0.02), Vector2(0.5, 0.12)])
			_poly([Vector2(0.36, 0.12), Vector2(0.64, 0.12), Vector2(0.64, 0.2), Vector2(0.36, 0.2)], "gold", 0.8)
			_oval(Vector2(0.5, 0.52), Vector2(0.36, 0.32), Color("d62828"))
			_line(_ellipse(Vector2(0.5, 0.52), Vector2(0.14, 0.32), -PI / 2.0, PI / 2.0, 10), 0.6)
			_line(_ellipse(Vector2(0.5, 0.52), Vector2(0.14, 0.32), PI / 2.0, PI * 1.5, 10), 0.6)
			_poly([Vector2(0.38, 0.84), Vector2(0.62, 0.84), Vector2(0.62, 0.9), Vector2(0.38, 0.9)], "gold", 0.8)
			_line([Vector2(0.5, 0.9), Vector2(0.5, 0.99)], 1.2, "gold")
		"red_envelope":  # Lunar gift.
			_poly([Vector2(0.2, 0.08), Vector2(0.8, 0.08), Vector2(0.8, 0.92), Vector2(0.2, 0.92)], Color("d62828"))
			_poly([Vector2(0.2, 0.08), Vector2(0.8, 0.08), Vector2(0.8, 0.28), Vector2(0.5, 0.42), Vector2(0.2, 0.28)], Color("b01e1e"), 0.8)
			_disc(Vector2(0.5, 0.42), 0.11, "gold", 0.8)
		"egg":  # Spring gift.
			var egg: Array = []
			for i in 20:
				var a := TAU * i / 20.0
				var p := Vector2(cos(a) * 0.32, sin(a) * 0.42)
				if p.y < 0.0:
					p.x *= 0.84  # Narrower at the top.
				egg.append(Vector2(0.5, 0.54) + p)
			_poly(egg, "pink")
			_line([Vector2(0.2, 0.56), Vector2(0.3, 0.48), Vector2(0.4, 0.56), Vector2(0.5, 0.48), Vector2(0.6, 0.56),
				Vector2(0.7, 0.48), Vector2(0.8, 0.56)], 0.8)
			_disc(Vector2(0.38, 0.72), 0.05, "yellow", 0.5)
			_disc(Vector2(0.62, 0.72), 0.05, "yellow", 0.5)
			_disc(Vector2(0.5, 0.3), 0.05, "yellow", 0.5)
		"flower":  # Spring star: a blossom.
			for i in 5:
				_disc(Vector2(0.5, 0.5) + Vector2.from_angle(-PI / 2.0 + TAU * i / 5.0) * 0.24, 0.17, "pink")
			_disc(Vector2(0.5, 0.5), 0.13, "yellow")
		_:
			if glyph != icon:
				_glyph(icon)  # A family name without its own drawing: the base glyph.


# --- Plates --------------------------------------------------------------------------------------

func _plate(kind: String) -> void:
	var pf: Color = _style["plate_fill"]
	var pl: Color = _style["plate_line"]
	var c := Vector2(0.5, 0.5)
	match kind:
		"circle":
			_poly(_ellipse(c, Vector2(0.48, 0.48), 0.0, TAU, _steps()), pf, 1.0, pl)
		"ring":  # A glowing ring (vector styles); a plain circle in pixels.
			if not _pixel:
				for i in range(4, 0, -1):
					draw_arc(_to_screen(c), _box_s * (0.44 + i * 0.012), 0.0, TAU, 48, Color(pl, 0.12 * (5 - i)), _lw * 1.4, true)
			_poly(_ellipse(c, Vector2(0.44, 0.44), 0.0, TAU, _steps()), pf, 1.3, pl)
		"hex":
			var hexagon: Array = []
			for i in 6:
				hexagon.append(c + Vector2.from_angle(-PI / 2.0 + TAU * i / 6.0) * 0.49)
			_poly(hexagon, pf, 1.0, pl)
		"crest":
			_poly([Vector2(0.08, 0.04), Vector2(0.92, 0.04), Vector2(0.92, 0.48), Vector2(0.5, 0.97), Vector2(0.08, 0.48)], pf, 1.0, pl)
		"stamp":  # A seal with a rough edge, whatever the corners.
			var seal := _wobble(_ellipse(c, Vector2(0.47, 0.47), 0.0, TAU, 28), true)
			_poly(seal, pf, 1.2, pl, false)
		"square":
			_poly([Vector2(0.05, 0.05), Vector2(0.95, 0.05), Vector2(0.95, 0.95), Vector2(0.05, 0.95)], pf, 1.0, pl)
		"burst":
			_poly(_star(c, 0.5, 0.38, 12), pf, 1.0, pl)


# --- Drawing -------------------------------------------------------------------------------------

## A filled shape (glyph units) with an outline `w` times the line weight (0: none). `role` is a
## colour or a style colour name ("fill", "gold", "sky"...).
func _poly(points: Array, role: Variant = "fill", w := 1.0, line_role: Variant = "ink", corners := true) -> void:
	var pts := _corners(points) if corners else points
	if _pixel:
		var box := PackedVector2Array()
		for p: Vector2 in pts:
			box.append(_to_box(p))
		_px_fill(box, _col(role))
		if w > 0.0:
			_px_edge(box, true, w, _col(line_role))
		return
	var poly := PackedVector2Array()
	for p: Vector2 in pts:
		poly.append(_to_screen(p))
	draw_colored_polygon(poly, _col(role))
	if w > 0.0:
		_outline(poly, true, w, line_role)


## An open line through `points` (glyph units).
func _line(points: Array, w := 1.0, role: Variant = "ink") -> void:
	var pts := _wobble(points, false) if _style["corners"] == "wobble" else points
	if _pixel:
		var box := PackedVector2Array()
		for p: Vector2 in pts:
			box.append(_to_box(p))
		_px_edge(box, false, w, _col(role))
		return
	var poly := PackedVector2Array()
	for p: Vector2 in pts:
		poly.append(_to_screen(p))
	_outline(poly, false, w, role)


func _outline(poly: PackedVector2Array, closed: bool, w: float, role: Variant) -> void:
	var path := poly.duplicate()
	if closed:
		path.append(poly[0])
	draw_polyline(path, _col(role), _lw * w, true)
	if _style["corners"] == "wobble":  # A second, thinner pass: the edge reads as a brush stroke.
		var nudge := Vector2(0.7, 0.5) * maxf(1.0, _lw * 0.35)
		var echo := PackedVector2Array()
		for p: Vector2 in path:
			echo.append(p + nudge)
		draw_polyline(echo, Color(_col(role), 0.5), _lw * w * 0.45, true)


func _disc(center: Vector2, radius: float, role: Variant = "fill", w := 1.0) -> void:
	_poly(_ellipse(center, Vector2(radius, radius), 0.0, TAU, _steps()), role, w)


func _oval(center: Vector2, radius: Vector2, role: Variant = "fill", w := 1.0) -> void:
	_poly(_ellipse(center, radius, 0.0, TAU, _steps()), role, w)


func _arc(center: Vector2, radius: float, w := 1.0, from := 0.0, to := TAU) -> void:
	var points := _ellipse(center, Vector2(radius, radius), from, to, _steps())
	if absf(to - from - TAU) < 0.001:
		points.append(points[0])  # A whole ring closes.
	_line(points, w)


func _heart(center: Vector2, radius: float, role: Variant = "pink", w := 1.0) -> void:
	var points: Array = []
	for i in 24:
		var t := TAU * i / 24.0
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		points.append(center + Vector2(x, -y - 2.0) / 17.0 * radius)
	_poly(points, role, w, "ink", false)


func _bat(center: Vector2, radius: float) -> void:
	var wing := [Vector2(-1.0, 0.0), Vector2(-0.62, -0.38), Vector2(-0.46, -0.1), Vector2(-0.22, -0.32), Vector2(0.0, -0.06),
		Vector2(0.22, -0.32), Vector2(0.46, -0.1), Vector2(0.62, -0.38), Vector2(1.0, 0.0), Vector2(0.62, 0.06),
		Vector2(0.38, 0.32), Vector2(0.16, 0.12), Vector2(0.0, 0.26), Vector2(-0.16, 0.12), Vector2(-0.38, 0.32), Vector2(-0.62, 0.06)]
	_poly(wing.map(func(p: Vector2) -> Vector2: return center + p * radius), "dark")


func _blade(a: Vector2, b: Vector2) -> void:
	var dir := (b - a).normalized()
	var normal := Vector2(-dir.y, dir.x)
	_poly([a, a + dir * 0.6 + normal * 0.06, a + dir * 0.6 - normal * 0.06])
	var guard := a + dir * 0.62
	_line([guard + normal * 0.14, guard - normal * 0.14], 1.6)
	_line([guard, b], 1.6)


func _col(role: Variant) -> Color:
	if role is Color:
		return role
	match role:
		"fill":
			return fill if fill.a > 0.0 else _style["fill"]
		"ink":
			if ink.a > 0.0:
				return ink
			return _style["plate_ink"] if _on_plate and _style.has("plate_ink") else _style["ink"]
	if _on_plate and _style.has("plate_" + str(role)):
		return _style["plate_" + str(role)]
	return _style.get(role, Color.MAGENTA)


func _to_box(p: Vector2) -> Vector2:
	return _gi_o + p * _gi_s


func _to_screen(p: Vector2) -> Vector2:
	return _box_o + _to_box(p) * _box_s


func _steps() -> int:
	return 8 if _style.get("corners", "") == "chamfer" else 20


## The theme's corner treatment on a shape's points.
func _corners(points: Array) -> Array:
	match _style["corners"]:
		"chamfer":
			return _bevel(points) if points.size() <= 12 else points
		"wobble":
			return _wobble(points, true)
	return points


func _bevel(points: Array) -> Array:
	var out: Array = []
	var n := points.size()
	for i in n:
		var v: Vector2 = points[i]
		var a: Vector2 = points[(i - 1 + n) % n]
		var b: Vector2 = points[(i + 1) % n]
		var cut := minf(0.05, minf(v.distance_to(a), v.distance_to(b)) * 0.3)
		out.append(v + (a - v).normalized() * cut)
		out.append(v + (b - v).normalized() * cut)
	return out


## Edges broken into short steps nudged along their normal: a hand-drawn line.
func _wobble(points: Array, closed: bool) -> Array:
	var out: Array = []
	var n := points.size()
	for i in (n if closed else n - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % n]
		var steps := maxi(1, int(a.distance_to(b) / 0.1))
		var normal := (b - a).orthogonal().normalized()
		for k in steps:
			var p := a.lerp(b, k / float(steps))
			out.append(p + normal * (sin(p.x * 37.1 + p.y * 17.3) * 0.7 + sin(p.x * 11.7 - p.y * 29.9) * 0.3) * 0.014)
	if not closed:
		out.append(points[n - 1])
	return out


# --- Pixel style ---------------------------------------------------------------------------------

func _px_fill(poly: PackedVector2Array, color: Color) -> void:
	for y in GRID:
		for x in GRID:
			if Geometry2D.is_point_in_polygon((Vector2(x, y) + Vector2(0.5, 0.5)) / GRID, poly):
				_cells[Vector2i(x, y)] = color


func _px_edge(path: PackedVector2Array, closed: bool, w: float, color: Color) -> void:
	var reach := maxf(0.5, w * 0.55) / GRID
	var n := path.size()
	for y in GRID:
		for x in GRID:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / GRID
			for i in (n if closed else n - 1):
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[i], path[(i + 1) % n])) <= reach:
					_cells[Vector2i(x, y)] = color
					break


func _flush_cells() -> void:
	var cell := _box_s / GRID
	for key: Vector2i in _cells:
		var a := (_box_o + Vector2(key) * cell).floor()
		var b := (_box_o + Vector2(key + Vector2i.ONE) * cell).floor()
		draw_rect(Rect2(a, b - a), _cells[key])


static func _ellipse(center: Vector2, radius: Vector2, from: float, to: float, steps := 20) -> Array:
	var out := []
	var full := absf(to - from - TAU) < 0.001  # A closed circle must not repeat its first point.
	for i in (steps if full else steps + 1):
		var a := lerpf(from, to, i / float(steps))
		out.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	return out


static func _star(center: Vector2, outer: float, inner: float, points: int) -> Array:
	var out := []
	for i in points * 2:
		var r := outer if i % 2 == 0 else inner
		out.append(center + Vector2.from_angle(-PI / 2.0 + PI * i / points) * r)
	return out
