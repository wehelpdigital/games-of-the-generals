class_name BoardTiles
extends RefCounted
## Edge tiles for the board glows: small SVG pictures repeated along the glow ribbon around a half
## of the board (a picket, a pennant on its string, a light bulb, an icicle...), drawn here and
## rasterised by FxSprites. The top of a tile is the ribbon's top (or, for hanging tiles, the edge
## they hang from); pure whites and greys take the glow's palette colour, coloured parts keep
## their own.

const INK := "#1d1736"

## name -> view-box size. The art is in svg().
const TILES := {
	"bulb": Vector2(64, 64), "parol_light": Vector2(64, 80), "bunting": Vector2(128, 56), "picket": Vector2(40, 72),
	"iron_fence": Vector2(40, 84), "bamboo": Vector2(48, 80), "battlement": Vector2(96, 72), "caution": Vector2(128, 64),
	"candy_rail": Vector2(64, 24), "piano": Vector2(168, 64), "eq_bar": Vector2(32, 96), "fuse": Vector2(64, 20),
	"circuit": Vector2(128, 48), "drips": Vector2(64, 80), "icicles": Vector2(64, 72), "vines": Vector2(96, 80),
	"beam": Vector2(64, 128), "grass": Vector2(64, 48), "aurora": Vector2(64, 128), "pixel_flame": Vector2(32, 64),
	"snowbank": Vector2(96, 40), "halftone": Vector2(48, 48), "banig": Vector2(64, 32), "chrome_rail": Vector2(128, 40),
	"meander": Vector2(64, 32), "hexwall": Vector2(48, 84), "lantern_string": Vector2(64, 80), "rope_post": Vector2(192, 48),
}


static func has(name: String) -> bool:
	return TILES.has(name)


## [view-box size, SVG body] of a tile.
static func svg(name: String) -> Array:
	return [TILES.get(name, Vector2(64, 64)), _body(name)]


static func _body(name: String) -> String:
	var F := FxSprites
	match name:
		"bulb":
			return F.circle(Vector2(32, 27), 27, "#ffffff", 0.0, "fill-opacity=\"0.16\"") + F.circle(Vector2(32, 27), 19, "#ffffff", 0.0, "fill-opacity=\"0.28\"") + \
				F.line("M-2 50 H66", INK, 3.0) + F.rect(26, 38, 12, 14, 2, "#6a667e", 2.5) + F.circle(Vector2(32, 27), 12, "#ffffff", 3.0) + \
				F.ellipse(Vector2(28, 23), Vector2(4, 3), "#ffffff")
		"parol_light":
			var c := Vector2(32, 40)
			return F.line("M-2 6 Q32 15 66 6", INK, 2.5) + F.line("M32 10 L32 22", INK, 2.0) + \
				F.circle(c, 27, "#ffffff", 0.0, "fill-opacity=\"0.2\"") + \
				F.inked("M27 56 Q24 64 26 74", "#ffffff", 3.0, 1.5) + F.inked("M37 56 Q40 64 38 74", "#ffffff", 3.0, 1.5) + \
				F.circle(c, 17, "none", 0.0, "stroke=\"%s\" stroke-width=\"7\"" % INK) + F.circle(c, 17, "none", 0.0, "stroke=\"#ffffff\" stroke-width=\"4\"") + \
				F.path(F.poly(F.star_points(c, 15, 0.44, 5)), "#ffffff", 2.5) + F.path(F.poly(F.star_points(c, 7, 0.44, 5)), "#f4f0ff")
		"bunting":
			var s := F.rect(0, 2, 6, 56, 2, "#c8964a", 2.0) + F.line("M3 6 Q66 24 131 6", INK, 2.5)
			for x0 in [16.0, 78.0]:
				var y0 := 13.0 if x0 < 50 else 13.0
				s += F.path(F.poly([Vector2(x0, y0), Vector2(x0 + 36, y0), Vector2(x0 + 18, 50)]), "#ffffff", 2.5) + \
					F.path(F.poly([Vector2(x0 + 18, y0), Vector2(x0 + 36, y0), Vector2(x0 + 18, 50)]), "#e2deee") + \
					F.path(F.poly([Vector2(x0, y0), Vector2(x0 + 36, y0), Vector2(x0 + 18, 50)]), "none", 2.5)
			return s
		"picket":
			return F.rect(0, 20, 40, 8, 0, "#f4f2fa") + F.rect(0, 50, 40, 8, 0, "#f4f2fa") + \
				F.line("M-2 20 H42 M-2 28 H42 M-2 50 H42 M-2 58 H42", INK, 2.0) + \
				F.path("M10 74 V12 L20 2 L30 12 V74 Z", "#ffffff", 2.5) + F.rect(25, 13, 4, 60, 0, "#e2deee")
		"iron_fence":
			return F.line("M-2 30 H42 M-2 74 H42", "#2a2236", 4.0) + F.rect(17, 11, 6, 75, 0, "#2a2236") + \
				F.path("M20 0 L27 13 L13 13 Z", "#2a2236") + F.circle(Vector2(20, 52), 6, "none", 0.0, "stroke=\"#2a2236\" stroke-width=\"2.5\"") + \
				F.line("M19 16 V70", "#5a4a7a", 1.5)
		"bamboo":
			var s := F.rect(0, 37, 48, 6, 0, "#b8864a") + F.line("M-2 37 H50 M-2 43 H50", INK, 1.6)
			for pole: Array in [[4.0, 8.0], [26.0, 18.0]]:
				var x: float = pole[0]
				var top: float = pole[1]
				s += F.rect(x, top, 18, 84 - top, 0, "#6fae3f", 2.5) + F.rect(x + 3, top + 2, 4, 80 - top, 0, "#9fd86a")
				for y in [top + 22.0, top + 48.0]:
					s += F.rect(x, y, 18, 3, 0, "#3f7a22")
				s += F.ellipse(Vector2(x + 9, top), Vector2(9, 3), "#d8f0a0", 2.0)
			return s + F.line("M8 35 L18 45 M18 35 L8 45 M30 35 L40 45 M40 35 L30 45", "#6a4422", 2.0)
		"battlement":
			var stone := "#bcb8cc"
			var s := F.rect(0, 22, 96, 50, 0, stone) + F.rect(0, 0, 48, 24, 0, stone) + F.rect(0, 0, 48, 4, 0, "#d8d4e6") + F.rect(48, 22, 48, 4, 0, "#d8d4e6")
			var joints := "M0 12 H48 M24 0 V12 M12 12 V24 M36 12 V24 M0 36 H96 M24 24 V36 M72 24 V36 M0 48 H96 M0 36 V48 M48 36 V48 " + \
				"M0 60 H96 M24 48 V60 M72 48 V60 M48 60 V72"
			s += F.line(joints, "#8a86a0", 2.0)
			return s + F.line("M0 24 V1 H48 V23 H97", INK, 3.0)
		"caution":
			var stripes := ""
			for x in range(-16, 136, 16):
				stripes += F.path(F.poly([Vector2(x, 24), Vector2(x + 8, 8), Vector2(x + 16, 8), Vector2(x + 8, 24)]), INK)
			return "<defs><clipPath id=\"t\"><rect x=\"0\" y=\"8\" width=\"128\" height=\"16\"/></clipPath></defs>" + \
				F.rect(0, 8, 128, 16, 0, "#ffd23f") + "<g clip-path=\"url(#t)\">%s</g>" % stripes + F.line("M-2 8 H130 M-2 24 H130", INK, 2.0) + \
				F.rect(0, 4, 6, 60, 2, "#8a8698", 2.0) + F.rect(-3, 58, 12, 6, 2, "#5a566e", 1.5)
		"candy_rail":
			var stripes := ""
			for x in range(-24, 72, 16):
				stripes += F.path(F.poly([Vector2(x, 21), Vector2(x + 12, 3), Vector2(x + 20, 3), Vector2(x + 8, 21)]), "#e8344e")
			return "<defs><clipPath id=\"c\"><rect x=\"0\" y=\"3\" width=\"64\" height=\"18\"/></clipPath></defs>" + \
				F.rect(0, 3, 64, 18, 0, "#fff6f8") + "<g clip-path=\"url(#c)\">%s</g>" % stripes + \
				F.rect(0, 6, 64, 3, 0, "#ffffff", 0.0, "fill-opacity=\"0.7\"") + F.rect(0, 16, 64, 5, 0, "#1d1736", 0.0, "fill-opacity=\"0.14\"") + \
				F.line("M-2 3 H66 M-2 21 H66", INK, 2.0)
		"piano":
			var s := F.rect(0, 0, 168, 64, 0, "#ffffff") + F.rect(0, 52, 168, 12, 0, "#ece8f6")
			for i in 8:
				s += F.line("M%d 0 V64" % (i * 24), INK, 2.0)
			for k in [0, 1, 3, 4, 5]:
				var x: float = (k + 1) * 24 - 7
				s += F.rect(x, -2, 14, 40, 2, "#1d1736") + F.rect(x + 3, 0, 3, 32, 1, "#4a4566")
			return s + F.line("M-2 1 H170 M-2 63 H170", INK, 2.5)
		"eq_bar":
			var s := ""
			for i in 10:
				var color := "#3ddc84" if i < 5 else ("#ffd23f" if i < 8 else "#ff4f5a")
				s += F.rect(4, 96 - (i + 1) * 9.4 + 1.5, 24, 7, 2, color, 1.5)
			return s
		"fuse":
			var s := F.rect(0, 2, 64, 16, 0, "#6a4a32")
			for x in range(-8, 72, 8):
				s += F.line("M%d 18 L%d 2" % [x, x + 8], "#b07a4a", 2.5)
			return s + F.line("M-2 2 H66 M-2 18 H66", INK, 2.5)
		"circuit":
			var trace := "#2ef6ff"
			return F.rect(0, 4, 128, 40, 0, "#13203a") + \
				F.line("M-2 12 H34 L42 20 H86 L94 12 H130", trace, 2.5) + F.line("M-2 24 H130", trace, 2.5) + \
				F.line("M-2 36 H22 L30 28 H58 L66 36 H130", trace, 2.5) + \
				F.circle(Vector2(42, 20), 3.2, trace) + F.circle(Vector2(86, 20), 3.2, trace) + F.circle(Vector2(30, 28), 3.2, trace) + \
				F.circle(Vector2(66, 36), 3.2, trace) + F.circle(Vector2(108, 24), 4.0, "#13203a", 0.0, "stroke=\"%s\" stroke-width=\"2.5\"" % trace) + \
				F.line("M-2 4 H130 M-2 44 H130", INK, 2.0)
		"drips":
			var shape := "M-2 0 H66 V12 H60 V50 A3 3 0 0 1 54 50 V12 H50 V28 A6 6 0 0 1 38 28 V12 H30 V62 A4 4 0 0 1 22 62 V12 H16 V38 A5 5 0 0 1 6 38 V12 H-2 Z"
			return F.path(shape, "none", 0.0, "stroke=\"%s\" stroke-width=\"5\" stroke-linejoin=\"round\"" % INK) + F.path(shape, "#ffffff") + \
				F.circle(Vector2(11, 40), 6.5, "#ffffff", 2.5) + F.circle(Vector2(26, 64), 5.5, "#ffffff", 2.5) + F.circle(Vector2(44, 30), 7.0, "#ffffff", 2.5) + \
				F.circle(Vector2(57, 51), 4.5, "#ffffff", 2.5) + F.rect(-2, 0, 68, 12, 0, "#ffffff") + \
				F.line("M9 16 V30 M42 14 V22", "#e2deee", 2.0)
		"icicles":
			var s := ""
			for ice: Array in [[6.0, 18.0, 62.0], [21.0, 30.0, 34.0], [34.0, 48.0, 70.0], [50.0, 60.0, 44.0]]:
				var a: float = ice[0]
				var b: float = ice[1]
				var tip := Vector2((a + b) * 0.5, ice[2])
				s += F.path(F.poly([Vector2(a, 6), tip, Vector2(b, 6)]), "#bfefff", 2.0) + F.line("M%s 10 L%s %s" % [F.f(a + 3), F.f(tip.x - 1), F.f(tip.y * 0.6)], "#ffffff", 1.6)
			return s + F.path("M-2 0 H66 V8 Q56 15 48 9 Q40 16 32 9 Q24 15 16 9 Q8 16 -2 8 Z", "#ffffff") + \
				F.line("M-2 8 Q8 16 16 9 Q24 15 32 9 Q40 16 48 9 Q56 15 66 8", INK, 2.0)
		"vines":
			var s := ""
			var vines := ["M12 6 C8 24 18 36 12 56", "M40 6 C46 20 34 40 42 74", "M70 6 C64 22 76 30 70 44", "M86 6 C90 30 80 46 86 62"]
			for v: String in vines:
				s += F.inked(v, "#3f7a2a", 3.0, 1.5)
			for leaf: Array in [[Vector2(14, 24), 30.0], [Vector2(10, 46), -30.0], [Vector2(42, 22), -30.0], [Vector2(36, 44), 40.0],
					[Vector2(43, 64), -20.0], [Vector2(68, 20), 30.0], [Vector2(73, 36), -40.0], [Vector2(87, 28), 30.0], [Vector2(83, 50), -30.0]]:
				s += F.ellipse(leaf[0], Vector2(6, 3.2), "#5cbf4a", 1.5, leaf[1])
			s += F.circle(Vector2(42, 74), 3.5, "#ffffff", 1.5) + F.circle(Vector2(12, 56), 3.0, "#ffe680", 1.5)
			return s + F.path("M-2 0 H98 V7 Q88 13 78 8 Q66 13 56 8 Q44 13 34 8 Q22 13 12 8 Q4 12 -2 7 Z", "#3f8a3a", 0.0) + \
				F.line("M-2 7 Q4 12 12 8 Q22 13 34 8 Q44 13 56 8 Q66 13 78 8 Q88 13 98 7", INK, 1.8)
		"beam":
			return "<defs>%s</defs>" % F.vgrad("b", [[0, "#ffffff", 0.0], [0.5, "#ffffff", 0.22], [0.92, "#ffffff", 0.6], [1, "#ffffff", 0.7]]) + \
				F.path("M4 0 H60 L40 119 H24 Z", "url(#b)") + F.rect(21, 117, 22, 11, 3, "#4a4a5a", 2.0) + F.ellipse(Vector2(32, 118), Vector2(9, 2.5), "#ffffff")
		"grass":
			var s := ""
			var tips := [[0.0, 18.0], [8.0, 6.0], [16.0, 24.0], [24.0, 10.0], [32.0, 26.0], [40.0, 4.0], [48.0, 20.0], [56.0, 12.0]]
			for i in tips.size():
				var x: float = tips[i][0]
				s += F.path(F.poly([Vector2(x - 2, 48), Vector2(x + 5, tips[i][1]), Vector2(x + 10, 48)]), "#5cbf4a" if i % 2 == 0 else "#3fa04a", 1.4)
			return s + F.circle(Vector2(29, 12), 3.6, "#ffffff", 1.4) + F.circle(Vector2(29, 12), 1.4, "#ffd23f") + \
				F.circle(Vector2(61, 14), 3.0, "#ff8ec0", 1.4) + F.rect(-2, 44, 68, 4, 0, "#3f8a3a")
		"aurora":
			var s := "<defs>%s</defs>" % F.vgrad("a", [[0, "#b84dff", 0.0], [0.25, "#b84dff", 0.55], [0.55, "#3ddcb0", 0.8], [0.88, "#3ddc84", 0.6], [1, "#3ddc84", 0.0]])
			for band: Array in [[3.0, 11.0, 0.9], [17.0, 4.0, 0.6], [25.0, 14.0, 0.85], [43.0, 5.0, 0.55], [52.0, 10.0, 0.75]]:
				s += F.rect(band[0], 0, band[1], 128, band[1] * 0.5, "url(#a)", 0.0, "opacity=\"%s\"" % F.f(band[2]))
			return s
		"pixel_flame":
			var red := [6, 9, 12, 14, 13, 11, 8, 5]
			var orange := [3, 6, 9, 11, 10, 8, 5, 2]
			var yellow := [1, 3, 5, 7, 6, 4, 2, 0]
			var s := ""
			for col in 8:
				for layer: Array in [[red, "#e8341c"], [orange, "#ff8a1f"], [yellow, "#ffe14d"]]:
					var h: int = layer[0][col]
					if h > 0:
						s += F.rect(col * 4, 64 - h * 4, 4, h * 4, 0, layer[1])
			return s
		"snowbank":
			var top := "M-2 22 Q12 8 24 18 Q36 4 52 16 Q66 6 80 18 Q90 10 98 22"
			return F.path(top + " V40 H-2 Z", "#ffffff") + F.ellipse(Vector2(30, 34), Vector2(22, 5), "#dceaf8") + F.ellipse(Vector2(76, 34), Vector2(18, 4), "#dceaf8") + \
				F.line(top, INK, 2.0) + F.ellipse(Vector2(46, 11), Vector2(7, 3.5), "#2f8f4e", 1.6, -25.0) + F.ellipse(Vector2(58, 11), Vector2(7, 3.5), "#2f8f4e", 1.6, 25.0) + \
				F.circle(Vector2(50, 9), 2.6, "#e8344e", 1.2) + F.circle(Vector2(54, 7), 2.6, "#e8344e", 1.2) + F.circle(Vector2(53, 12), 2.6, "#e8344e", 1.2)
		"halftone":
			var s := F.rect(0, 14, 48, 34, 0, "#ffd23f")
			for row in 5:
				for col in 6:
					var r := 0.9 + row * 0.6
					s += F.circle(Vector2(4 + col * 8 + (4 if row % 2 == 1 else 0), 18 + row * 7), r, "#ff4f5a")
			return s + F.line("M-2 14 H50", INK, 2.5)
		"banig":
			var s := F.rect(0, 0, 64, 32, 0, "#e8c890")
			for k in range(-4, 12):
				s += F.line("M%d 32 L%d 0" % [k * 8, k * 8 + 32], "#c8a870", 1.0) + F.line("M%d 0 L%d 32" % [k * 8, k * 8 + 32], "#c8a870", 1.0)
			var colors := ["#e83a9a", "#2fae6a", "#ffcf3f", "#8a4ad6"]
			for k in 4:
				var c := Vector2(8 + k * 16, 16)
				s += F.path(F.poly([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), colors[k], 1.2)
			for k in 5:
				s += F.path(F.poly([Vector2(k * 16, 5), Vector2(k * 16 + 3, 8), Vector2(k * 16, 11), Vector2(k * 16 - 3, 8)]), "#c8203a") + \
					F.path(F.poly([Vector2(k * 16, 21), Vector2(k * 16 + 3, 24), Vector2(k * 16, 27), Vector2(k * 16 - 3, 24)]), "#c8203a")
			return s + F.rect(0, 0, 64, 3, 0, "#c8203a") + F.rect(0, 29, 64, 3, 0, "#c8203a") + F.line("M-2 0.5 H66 M-2 31.5 H66", INK, 1.6)
		"chrome_rail":
			var s := "<defs>%s</defs>" % F.vgrad("m", [[0, "#ffffff"], [0.35, "#c8ccd8"], [0.5, "#8a8ea0"], [0.65, "#d8dce6"], [1, "#ffffff"]])
			s += F.rect(0, 8, 128, 24, 0, "url(#m)") + F.line("M-2 8 H130 M-2 32 H130", INK, 2.0)
			var lights := ["#ff4f5a", "#ffd23f", "#3ddc84", "#3d8bff"]
			for k in 4:
				s += F.circle(Vector2(16 + k * 32, 20), 7.5, "#3a3a4a", 2.0) + F.circle(Vector2(16 + k * 32, 20), 4.6, lights[k]) + \
					F.circle(Vector2(14.5 + k * 32, 18.5), 1.5, "#ffffff", 0.0, "fill-opacity=\"0.8\"")
			return s
		"meander":
			var s := F.rect(0, 0, 64, 32, 0, "#f4f0e8") + F.line("M-2 28 H66", "#d4a017", 3.0)
			for x in [0, 32]:
				s += F.line("M%d 28 V5 H%d V22 H%d V12 H%d" % [x + 4, x + 28, x + 12, x + 20], "#d4a017", 3.0)
			return s + F.line("M-2 1 H66 M-2 31 H66", INK, 2.0)
		"hexwall":
			var s := ""
			var r := 13.86
			for row in 4:
				var y := 84.0 - 12.0 - row * 20.8
				var opacity: float = [0.9, 0.65, 0.42, 0.22][row]
				for col in range(-1, 3):
					var cx := col * 24.0 + (12.0 if row % 2 == 1 else 0.0) + 12.0
					var hex: Array = []
					for k in 6:
						var a := deg_to_rad(-90.0 + k * 60.0)
						hex.append(Vector2(cx, y) + Vector2(cos(a), sin(a)) * (r - 1.5))
					s += F.path(F.poly(hex), "#3ad6ff", 0.0, "fill-opacity=\"%s\" stroke=\"#3ad6ff\" stroke-width=\"2.4\" stroke-opacity=\"%s\"" % [F.f(opacity * 0.18), F.f(opacity)])
			return s
		"lantern_string":
			return F.line("M-2 6 Q32 15 66 6", INK, 2.5) + F.line("M32 10 L32 22", INK, 2.0) + \
				F.circle(Vector2(32, 39), 28, "#ff6a3a", 0.0, "fill-opacity=\"0.18\"") + \
				F.ellipse(Vector2(32, 39), Vector2(17, 15), "#e8283c", 2.5) + F.ellipse(Vector2(28, 35), Vector2(8, 6), "#ff6a5a", 0.0, 0.0, "fill-opacity=\"0.6\"") + \
				F.ellipse(Vector2(32, 39), Vector2(8, 15), "none", 0.0, 0.0, "stroke=\"#a8141f\" stroke-width=\"2\"") + \
				F.rect(23, 21, 18, 5, 2, "#ffcf3f", 2.0) + F.rect(23, 52, 18, 5, 2, "#ffcf3f", 2.0) + F.rect(30, 57, 4, 12, 1.5, "#ffcf3f", 1.5)
		"rope_post":
			return F.line("M12 16 Q100 46 194 16", INK, 8.0) + F.line("M12 16 Q100 46 194 16", "#d8b070", 4.5) + \
				F.line("M12 16 Q100 46 194 16", "#a8783a", 4.5, "stroke-dasharray=\"3 5\"") + \
				F.rect(0, 8, 14, 42, 3, "#8a5a3a", 2.5) + F.ellipse(Vector2(7, 8), Vector2(7, 3), "#b8864a", 2.0) + F.rect(3, 12, 3, 34, 1, "#a8784a")
	return ""
