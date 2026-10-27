class_name FxSprites
extends RefCounted
## More effect sprites for auras, move trails and board glows, drawn as small inline SVGs (flat
## colours with ink outlines, like the rest of the toon look) and rasterised once on first use.
## FxTextures draws white tint masks pixel by pixel; these carry real colours and outlines where
## that reads better (a bee, a parol, a paw print), and white masks where the item tints them.
## Any name FxTextures knows falls through to it, so callers can mix both sets.
##
## Three kinds of art: sprites (64-unit view box, billboards and stamps), ground patterns (256,
## decals under a piece) and edge tiles (repeated along the board-glow ribbon, any aspect).

const INK := "#1d1736"
const SPRITE_PX := 128
const PATTERN_PX := 256

## Sprites drawn here (64-unit view box).
const SPRITES := ["moon", "shuriken", "bee", "crane", "parol", "sampaguita", "cloud", "drop", "feather",
	"zee", "question", "lantern", "die", "crown", "serpent_head", "card", "paw", "boot", "horseshoe",
	"kaiju_print", "tread", "slime", "satin", "glowband", "chalk_dash", "chalk_arrow", "ink_stroke",
	"scorch", "pennant", "blossom", "star_stamp", "petal_white", "bolt_ring", "splash", "orb", "koi_fish", "glowline", "butterfly",
	"frangipani"]
## Ground patterns (256-unit view box) for decals under a piece.
const PATTERNS := ["magic_circle", "compass", "radar", "burst", "rays", "halo", "lotus", "hexes"]

static var _textures: Dictionary = {}
static var _materials: Dictionary = {}
static var _planes: Dictionary = {}


static func has(name: String) -> bool:
	return name in SPRITES or name in PATTERNS or BoardTiles.has(name)


## The texture for `name`: one of ours, else FxTextures'.
static func texture(name: String) -> Texture2D:
	if not has(name):
		return FxTextures.texture(name)
	if not _textures.has(name):
		_textures[name] = _rasterise(name)
	return _textures[name]


## Billboard particle material, like FxTextures.particle_material (same flags, so the same shader).
static func particle_material(name: String, additive := false) -> StandardMaterial3D:
	if not has(name):
		return FxTextures.particle_material(name, additive)
	var key := "bb/%s/%s" % [name, additive]
	if not _materials.has(key):
		var m := FxTextures.particle_material("dot", additive).duplicate() as StandardMaterial3D
		m.albedo_texture = texture(name)
		_materials[key] = m
	return _materials[key]


## Material for sprites lying flat on the board or standing as stamps: no billboard, tinted by
## vertex (particle or instance) colour.
static func flat_material(name: String, additive := false) -> StandardMaterial3D:
	var key := "flat/%s/%s" % [name, additive]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = texture(name)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.render_priority = 2
		if additive:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_materials[key] = m
	return _materials[key]


## Like FxTextures.particles, for any sprite name.
static func particles(name: String, additive: bool, amount: int, lifetime: float, size: float) -> CPUParticles3D:
	var p := FxTextures.particles("dot", additive, amount, lifetime, size)
	p.material_override = particle_material(name, additive)
	return p


## Particles lying flat on the ground (ripples, scorch marks): a horizontal quad per particle,
## turned at random about the vertical axis.
static func flat_particles(name: String, additive: bool, amount: int, lifetime: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = flat_plane(size)
	p.material_override = flat_material(name, additive)
	p.amount = maxi(amount, 1)
	p.lifetime = lifetime
	p.particle_flag_rotate_y = true
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## A horizontal size × size quad facing up, shared.
static func flat_plane(size: float) -> PlaneMesh:
	if not _planes.has(size):
		var m := PlaneMesh.new()
		m.size = Vector2.ONE * size
		_planes[size] = m
	return _planes[size]


# --- Rasterising --------------------------------------------------------------------------------

static func _rasterise(name: String) -> ImageTexture:
	var view := Vector2(64, 64)
	var px := float(SPRITE_PX)
	var body := ""
	if name in PATTERNS:
		view = Vector2(256, 256)
		px = PATTERN_PX
		body = _pattern(name)
	elif name in SPRITES:
		body = _sprite(name)
	else:
		var tile: Array = BoardTiles.svg(name)  # [view size, body]
		view = tile[0]
		px = view.x * 2.0
		body = tile[1]
	var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\">%s</svg>" % [view.x, view.y, view.x, view.y, body]
	var image := Image.new()
	if image.load_svg_from_string(svg, px / view.x) != OK:
		push_error("FxSprites: could not draw '%s'" % name)
		image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


# --- SVG helpers --------------------------------------------------------------------------------

static func f(x: float) -> String:
	return str(snappedf(x, 0.01))


## A closed polygon path.
static func poly(points: Array) -> String:
	var d := "M"
	for i in points.size():
		d += ("%s %s" if i == 0 else " L%s %s") % [f(points[i].x), f(points[i].y)]
	return d + " Z"


static func star_points(c: Vector2, r: float, inner: float, n: int, start_deg := -90.0) -> Array:
	var pts: Array = []
	for i in n * 2:
		var a := deg_to_rad(start_deg + i * 180.0 / n)
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * inner))
	return pts


static func path(d: String, fill: String, stroke_w := 0.0, extra := "") -> String:
	var s := "<path d=\"%s\" fill=\"%s\"" % [d, fill]
	if stroke_w > 0.0:
		s += " stroke=\"%s\" stroke-width=\"%s\" stroke-linejoin=\"round\" stroke-linecap=\"round\"" % [INK, f(stroke_w)]
	return s + " %s/>" % extra


static func line(d: String, color: String, width: float, extra := "") -> String:
	return "<path d=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"%s\" stroke-linejoin=\"round\" stroke-linecap=\"round\" %s/>" % [d, color, f(width), extra]


## An inked stroke: a wider ink line under the coloured one.
static func inked(d: String, color: String, width: float, ink_extra := 3.0) -> String:
	return line(d, INK, width + ink_extra * 2.0) + line(d, color, width)


static func circle(c: Vector2, r: float, fill: String, stroke_w := 0.0, extra := "") -> String:
	var s := "<circle cx=\"%s\" cy=\"%s\" r=\"%s\" fill=\"%s\"" % [f(c.x), f(c.y), f(r), fill]
	if stroke_w > 0.0:
		s += " stroke=\"%s\" stroke-width=\"%s\"" % [INK, f(stroke_w)]
	return s + " %s/>" % extra


static func ellipse(c: Vector2, r: Vector2, fill: String, stroke_w := 0.0, rot := 0.0, extra := "") -> String:
	var s := "<ellipse cx=\"%s\" cy=\"%s\" rx=\"%s\" ry=\"%s\" fill=\"%s\"" % [f(c.x), f(c.y), f(r.x), f(r.y), fill]
	if stroke_w > 0.0:
		s += " stroke=\"%s\" stroke-width=\"%s\"" % [INK, f(stroke_w)]
	if rot != 0.0:
		s += " transform=\"rotate(%s %s %s)\"" % [f(rot), f(c.x), f(c.y)]
	return s + " %s/>" % extra


static func rect(x: float, y: float, w: float, h: float, rx: float, fill: String, stroke_w := 0.0, extra := "") -> String:
	var s := "<rect x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" rx=\"%s\" fill=\"%s\"" % [f(x), f(y), f(w), f(h), f(rx), fill]
	if stroke_w > 0.0:
		s += " stroke=\"%s\" stroke-width=\"%s\"" % [INK, f(stroke_w)]
	return s + " %s/>" % extra


static func vgrad(id: String, stops: Array) -> String:
	var s := "<linearGradient id=\"%s\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"1\">" % id
	for st: Array in stops:
		s += "<stop offset=\"%s\" stop-color=\"%s\" stop-opacity=\"%s\"/>" % [f(st[0]), st[1], f(st[2] if st.size() > 2 else 1.0)]
	return s + "</linearGradient>"


# --- Sprites (64 × 64) --------------------------------------------------------------------------

static func _sprite(name: String) -> String:
	var c := Vector2(32, 32)
	match name:
		"moon":
			return path("M33.2 8 A24 24 0 1 0 53.7 42.2 A20 20 0 1 1 33.2 8 Z", "#fff3b8", 3.5) + \
				circle(Vector2(20, 40), 3.5, "#efd77a") + circle(Vector2(28, 50), 2.5, "#efd77a") + circle(Vector2(17, 28), 2.0, "#efd77a")
		"shuriken":
			var pts := star_points(c, 29, 0.31, 4)
			var s := path(poly(pts), "#eef1f8", 3.5)
			for i in 4:
				s += path(poly([c, pts[i * 2], pts[i * 2 + 1]]), "#a9b2c8")
			return s + path(poly(pts), "none", 3.5) + circle(c, 5.5, "#3a3550", 2.5)
		"bee":
			var clip := "<clipPath id=\"b\"><ellipse cx=\"30\" cy=\"38\" rx=\"20\" ry=\"14\"/></clipPath>"
			return ellipse(Vector2(25, 20), Vector2(8, 12), "#ffffff", 2.5, -22.0, "fill-opacity=\"0.92\"") + \
				ellipse(Vector2(36, 19), Vector2(7, 11), "#ffffff", 2.5, 22.0, "fill-opacity=\"0.92\"") + \
				path("M12 35 L3 38 L12 41 Z", INK) + \
				"<defs>%s</defs>" % clip + ellipse(Vector2(30, 38), Vector2(20, 14), "#ffd23f") + \
				"<g clip-path=\"url(#b)\">%s%s</g>" % [rect(18, 20, 6, 36, 0, INK), rect(30, 20, 6, 36, 0, INK)] + \
				ellipse(Vector2(30, 38), Vector2(20, 14), "none", 3.5) + circle(Vector2(43, 34), 2.6, INK) + \
				circle(Vector2(43.8, 33.2), 0.9, "#ffffff") + line("M44 26 Q46 16 53 14", INK, 2.5) + circle(Vector2(53, 14), 2.4, INK)
		"crane":
			return path("M22 42 L4 22 L27 37 Z", "#ffe3ee", 2.5) + 				path("M16 42 L34 31 L50 42 L34 50 Z", "#ffffff", 2.5) + path("M34 31 L50 42 L34 50 Z", "#f2d6e6") + 				path("M16 42 L34 31 L50 42 L34 50 Z", "none", 2.5) + 				path("M22 38 L40 3 L46 38 Z", "#ffffff", 2.5) + path("M40 3 L36 38 L46 38 Z", "#f2d6e6") + 				path("M22 38 L40 3 L46 38 Z", "none", 2.5) + 				path("M46 42 L55 16 L59 19 L52 43 Z", "#ffffff", 2.5) + path("M55 16 L63 22 L59 19 Z", "#ff6f9f", 2.0)
		"parol":
			var sc := Vector2(32, 27)
			return inked("M25 45 Q21 54 25 62", "#ff9a2e", 4.0, 1.8) + inked("M39 45 Q43 54 39 62", "#ffd23f", 4.0, 1.8) + \
				inked("M32 47 Q32 55 32 61", "#e8344e", 3.6, 1.8) + \
				circle(sc, 21, "none", 0.0, "stroke=\"%s\" stroke-width=\"8\"" % INK) + circle(sc, 21, "none", 0.0, "stroke=\"#e8344e\" stroke-width=\"4.5\"") + \
				path(poly(star_points(sc, 19, 0.44, 5)), "#ffd23f", 3.0) + \
				path(poly(star_points(sc, 10, 0.44, 5)), "#fff3b8") + circle(sc, 3.2, "#ffffff")
		"sampaguita":
			var s := ""
			for k in 8:
				var a := k * 45.0 + 22.5
				var at := c + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 13.0
				s += ellipse(at, Vector2(5.5, 12.0), "#eeeaf6", 2.0, a + 90.0)
			for k in 8:
				var a := k * 45.0
				var at := c + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 12.0
				s += ellipse(at, Vector2(5.5, 12.5), "#ffffff", 2.0, a + 90.0)
			return s + circle(c, 6.5, "#e6efa0", 2.0) + circle(c, 2.5, "#c8d870")
		"cloud":
			var blobs := [[Vector2(20, 38), 11.0], [Vector2(32, 29), 15.0], [Vector2(45, 36), 11.0], [Vector2(33, 41), 11.0]]
			var s := ""
			for b: Array in blobs:
				s += circle(b[0], b[1] + 3.0, INK)
			s += rect(11, 36, 43, 15, 7.5, INK)
			for b: Array in blobs:
				s += circle(b[0], b[1], "#ffffff")
			s += rect(14, 39, 37, 9, 4.5, "#ffffff")
			return s + ellipse(Vector2(33, 45), Vector2(16, 3.5), "#d8e4f6") + ellipse(Vector2(26, 25), Vector2(5, 3), "#ffffff")
		"drop":
			return path("M32 5 C32 5 49 29 49 40 A17 17 0 0 1 15 40 C15 29 32 5 32 5 Z", "#ffffff", 3.0) + \
				ellipse(Vector2(25, 40), Vector2(3.5, 7), "#ffffff", 0.0, 20.0) + ellipse(Vector2(37, 47), Vector2(7, 3), "#e6eef8")
		"feather":
			return path("M32 4 C46 16 45 40 34 55 L30 55 C19 40 18 16 32 4 Z", "#ffffff", 2.5) + \
				line("M32 10 L32 62", INK, 2.5) + line("M32 22 L24 16 M32 30 L22 25 M32 38 L24 34 M32 24 L40 18 M32 33 L42 28 M32 42 L40 38", "#c9c2dd", 1.6)
		"zee":
			return path("M14 12 H50 V21 L27 43 H50 V52 H14 V43 L37 21 H14 Z", "#ffffff", 3.5)
		"question":
			return inked("M20 22 C20 7 44 7 44 22 C44 33 32 32 32 43", "#ffffff", 8.0, 3.0) + circle(Vector2(32, 55), 5.5, "#ffffff", 3.0)
		"lantern":
			return line("M32 3 L32 14", INK, 2.5) + ellipse(Vector2(32, 34), Vector2(21, 17), "#e8283c", 3.0) + \
				ellipse(Vector2(28, 30), Vector2(10, 8), "#ff6a5a", 0.0, 0.0, "fill-opacity=\"0.55\"") + \
				ellipse(Vector2(32, 34), Vector2(10, 17), "none", 0.0, 0.0, "stroke=\"#a8141f\" stroke-width=\"2.2\"") + \
				line("M32 17 L32 51", "#a8141f", 2.2) + rect(21, 13, 22, 6, 2, "#ffcf3f", 2.5) + rect(21, 49, 22, 6, 2, "#ffcf3f", 2.5) + \
				rect(30, 55, 4, 8, 1.5, "#ffcf3f", 1.5)
		"die":
			var s := rect(8, 8, 48, 48, 11, "#ffffff", 3.5) + rect(12, 44, 40, 8, 4, "#e8e4f2")
			for p: Vector2 in [Vector2(20, 20), Vector2(44, 20), Vector2(32, 32), Vector2(20, 44), Vector2(44, 44)]:
				s += circle(p, 5.0, "#e8344e" if p == c else INK)
			return s
		"crown":
			return path("M10 46 L7 17 L21 31 L32 10 L43 31 L57 17 L54 46 Z", "#ffcf3f", 3.5) + \
				path("M21 31 L32 10 L32 44 L21 44 Z", "#ffe680") + path("M10 46 L7 17 L21 31 L32 10 L43 31 L57 17 L54 46 Z", "none", 3.5) + \
				rect(9, 43, 46, 11, 3, "#ef9f0f", 3.0) + circle(Vector2(32, 48.5), 3.5, "#e8344e", 2.0) + \
				circle(Vector2(19, 48.5), 2.5, "#3d8bff", 1.5) + circle(Vector2(45, 48.5), 2.5, "#3d8bff", 1.5) + \
				circle(Vector2(7, 17), 4, "#ffe680", 2.5) + circle(Vector2(32, 10), 4.5, "#ffe680", 2.5) + circle(Vector2(57, 17), 4, "#ffe680", 2.5)
		"serpent_head":
			return path("M30 22 Q26 8 38 4 Q34 12 38 20 Z", "#ffe680", 2.5) + \
				path("M14 30 L3 20 L18 25 Z", "#ffffff", 2.5) + \
				path("M6 40 C6 24 28 17 44 23 L60 30 C62 34 60 39 55 41 L44 45 C30 51 6 54 6 40 Z", "#ffffff", 3.0) + \
				path("M44 38 L58 35", "none", 2.0) + circle(Vector2(40, 30), 4.0, "#ffe680", 2.0) + circle(Vector2(41, 30), 2.0, INK) + \
				line("M52 40 Q58 50 52 58", "#ffe680", 2.2)
		"card":
			var heart := "M32 41 C22 34 21 26 26 23 C29 21 32 23 32 26 C32 23 35 21 38 23 C43 26 42 34 32 41 Z"
			return rect(14, 6, 36, 52, 5, "#ffffff", 3.0) + rect(18, 10, 28, 44, 3, "none", 0.0, "stroke=\"#e8e4f2\" stroke-width=\"2\"") + \
				path(heart, "#e8344e", 2.0) + circle(Vector2(20, 14), 2.2, "#e8344e") + circle(Vector2(44, 50), 2.2, "#e8344e")
		"paw":
			var s := path("M32 34 C42 34 47 42 46 48 C45 54 38 54 32 52 C26 54 19 54 18 48 C17 42 22 34 32 34 Z", "#ffffff")
			for t: Array in [[Vector2(16, 28), -28.0], [Vector2(26, 19), -9.0], [Vector2(38, 19), 9.0], [Vector2(48, 28), 28.0]]:
				s += ellipse(t[0], Vector2(5.2, 7.2), "#ffffff", 0.0, t[1])
			return s
		"boot":
			var s := path("M32 5 C44 5 46 17 45 27 C44 35 40 39 40 43 L41 57 C41 61 23 61 23 57 L24 43 C24 39 20 35 19 27 C18 17 20 5 32 5 Z", "#ffffff")
			for y in [13, 20, 27, 34]:
				s += rect(23 - (2 if y > 30 else 0), y, 18 + (4 if y > 30 else 0), 3, 1.5, "#9a96a8")
			return s + rect(27, 47, 10, 3, 1.5, "#9a96a8") + rect(27, 53, 10, 3, 1.5, "#9a96a8")
		"horseshoe":
			return line("M18 56 L18 31 A14 14 0 0 1 46 31 L46 56", "#ffffff", 10.0, "stroke-linecap=\"butt\"") + \
				circle(Vector2(18, 34), 1.8, "#9a96a8") + circle(Vector2(18, 46), 1.8, "#9a96a8") + \
				circle(Vector2(46, 34), 1.8, "#9a96a8") + circle(Vector2(46, 46), 1.8, "#9a96a8") + \
				circle(Vector2(25, 22), 1.8, "#9a96a8") + circle(Vector2(39, 22), 1.8, "#9a96a8")
		"kaiju_print":
			var s := ellipse(Vector2(32, 47), Vector2(15, 13), "#ffffff")
			for a in [-32.0, 0.0, 32.0]:
				var dir := Vector2(sin(deg_to_rad(a)), -cos(deg_to_rad(a)))
				var base := Vector2(32, 40)
				s += line("M%s %s L%s %s" % [f(base.x), f(base.y), f(base.x + dir.x * 22), f(base.y + dir.y * 22)], "#ffffff", 11.0)
				var tip := base + dir * 27.0
				var side := Vector2(-dir.y, dir.x) * 5.0
				s += path(poly([tip + dir * 7.0, tip + side, tip - side]), "#ffffff")
			return s
		"tread":
			var s := ""
			for x in [7.0, 43.0]:
				s += rect(x, 0, 14, 64, 0, "#ffffff")
				for y in range(-8, 72, 16):
					s += line("M%s %s L%s %s L%s %s" % [f(x + 1), f(y + 10), f(x + 7), f(y + 4), f(x + 13), f(y + 10)], "#8a8698", 3.0)
			return s
		"slime":
			return "<defs>%s</defs>" % vgrad("s", [[0, "#ffffff", 0.0], [0.12, "#d0d0d0", 0.9], [0.5, "#d8d8d8", 0.95], [0.88, "#d0d0d0", 0.9], [1, "#ffffff", 0.0]]) + \
				rect(10, 0, 44, 64, 0, "url(#s)") + rect(20, 0, 6, 64, 3, "#ffffff", 0.0, "fill-opacity=\"0.85\"") + \
				circle(Vector2(40, 18), 3.0, "#ffffff") + circle(Vector2(36, 46), 2.0, "#ffffff")
		"satin":
			return rect(0, 22, 64, 20, 0, "#ffffff") + rect(0, 27, 64, 5, 0, "#ffffff") + rect(0, 34, 64, 4, 0, "#e4e0ee") + \
				line("M0 22 H64 M0 42 H64", INK, 2.5)
		"glowband":
			return "<defs>%s</defs>" % vgrad("g", [[0, "#ffffff", 0.0], [0.3, "#ffffff", 0.55], [0.5, "#ffffff", 1.0], [0.7, "#ffffff", 0.55], [1, "#ffffff", 0.0]]) + \
				rect(0, 0, 64, 64, 0, "url(#g)")
		"butterfly":
			return ellipse(Vector2(20, 22), Vector2(14, 12), "#ff8ec0", 2.5, -25.0) + ellipse(Vector2(44, 22), Vector2(14, 12), "#ff8ec0", 2.5, 25.0) + 				ellipse(Vector2(22, 42), Vector2(10, 8), "#ffd23f", 2.5, 20.0) + ellipse(Vector2(42, 42), Vector2(10, 8), "#ffd23f", 2.5, -20.0) + 				circle(Vector2(18, 21), 4.0, "#ffffff") + circle(Vector2(46, 21), 4.0, "#ffffff") + 				ellipse(Vector2(32, 32), Vector2(3.5, 16), INK) + line("M30 17 Q26 8 22 6 M34 17 Q38 8 42 6", INK, 2.0)
		"glowline":
			return "<defs><linearGradient id=\"l\" x1=\"0\" y1=\"0\" x2=\"1\" y2=\"0\"><stop offset=\"0\" stop-color=\"#ffffff\" stop-opacity=\"0\"/>" + 				"<stop offset=\"0.3\" stop-color=\"#ffffff\" stop-opacity=\"0.5\"/><stop offset=\"0.42\" stop-color=\"#ffffff\"/><stop offset=\"0.58\" stop-color=\"#ffffff\"/>" + 				"<stop offset=\"0.7\" stop-color=\"#ffffff\" stop-opacity=\"0.5\"/><stop offset=\"1\" stop-color=\"#ffffff\" stop-opacity=\"0\"/></linearGradient></defs>" + 				rect(0, 0, 64, 64, 0, "url(#l)") + rect(29, 0, 6, 64, 0, "#ffffff")
		"chalk_dash":
			var s := path("M27 7 L38 6 L39 57 L26 58 Z", "#ffffff", 0.0, "fill-opacity=\"0.92\"")
			for p: Vector2 in [Vector2(30, 14), Vector2(35, 26), Vector2(29, 37), Vector2(34, 49), Vector2(31, 54)]:
				s += circle(p, 1.4, "#c8c4d4")
			return s
		"chalk_arrow":
			return line("M10 36 L32 10 L54 36", "#ffffff", 8.0) + line("M32 12 L32 60", "#ffffff", 8.0)
		"ink_stroke":
			return path("M17 -2 C13 20 20 40 15 66 L49 66 C45 44 51 22 46 -2 Z", "#1d1736", 0.0, "fill-opacity=\"0.92\"") + \
				line("M24 4 L22 30 M40 30 L42 60 M31 10 L31 22", "#4a4566", 2.0)
		"scorch":
			var pts: Array = []
			for i in 18:
				var a := TAU * i / 18.0
				pts.append(c + Vector2(cos(a), sin(a)) * (27.0 if i % 2 == 0 else 19.0 + 4.0 * sin(i * 2.1)))
			return path(poly(pts), "#2a1a14", 0.0, "fill-opacity=\"0.82\"") + circle(c, 13, "#3a2418") + \
				circle(Vector2(27, 29), 2.6, "#ff8a1f") + circle(Vector2(38, 35), 2.0, "#ffd23f") + circle(Vector2(31, 40), 1.8, "#ff5a1f")
		"pennant":
			return line("M-2 9 Q32 17 66 9", INK, 2.5) + path("M10 13.5 L54 13.5 L32 54 Z", "#ffffff", 2.5) + \
				path("M32 13.5 L54 13.5 L32 54 Z", "#e4e0ee") + path("M10 13.5 L54 13.5 L32 54 Z", "none", 2.5)
		"blossom":
			var s := inked("M32 63 Q30 50 32 36", "#3fa04a", 4.0, 1.6) + ellipse(Vector2(24, 52), Vector2(7, 3.5), "#5cbf4a", 2.0, -30.0)
			for k in 5:
				var a := k * 72.0 - 90.0
				s += ellipse(Vector2(32, 24) + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 9.0, Vector2(6.5, 9.0), "#ff8ec0", 2.2, a + 90.0)
			return s + circle(Vector2(32, 24), 5.5, "#ffd23f", 2.0)
		"star_stamp":
			var pts := star_points(c, 28, 0.45, 5)
			var s := path(poly(pts), "#ffcf3f", 3.5)
			for i in 5:
				s += path(poly([c, pts[i * 2], pts[(i * 2 + 1) % 10]]), "#ef9f0f")
			return s + path(poly(pts), "none", 3.5) + path(poly(star_points(c, 9, 0.45, 5)), "#ffe680")
		"frangipani":
			var s := ""
			for k in 5:
				var a := k * 72.0 - 90.0
				var tip := c + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 24.0
				s += ellipse(c.lerp(tip, 0.55), Vector2(9.5, 14.0), "#fffaf0", 2.2, a + 90.0 + 25.0)
			for k in 5:
				var a := k * 72.0 - 90.0
				s += ellipse(c + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 7.0, Vector2(3.5, 7.0), "#ffd04a", 0.0, a + 90.0)
			return s + circle(c, 4.0, "#ffb020")
		"petal_white":
			return path("M32 6 C46 18 46 40 32 58 C18 40 18 18 32 6 Z", "#ffffff", 2.0) + line("M32 14 L32 46", "#e8e4f2", 2.0)
		"bolt_ring":
			return circle(c, 26, "none", 0.0, "stroke=\"#ffffff\" stroke-width=\"5\" stroke-dasharray=\"10 6\"")
		"orb":
			return circle(c, 26, "#ffffff", 4.0) + ellipse(Vector2(32, 44), Vector2(17, 8), "#d8d4e6") + 				ellipse(Vector2(24, 22), Vector2(8, 5), "#ffffff", 0.0, -30.0) + circle(c, 26, "none", 4.0)
		"koi_fish":
			# Seen from above, swimming right: body, fanned tail, side fins and orange patches.
			return path("M14 32 L2 20 Q8 32 2 44 Z", "#ffffff", 2.5) + 				ellipse(Vector2(30, 24), Vector2(6, 3), "#ffffff", 2.0, -35.0) + ellipse(Vector2(30, 40), Vector2(6, 3), "#ffffff", 2.0, 35.0) + 				path("M12 32 C20 22 40 20 54 26 C61 29 61 35 54 38 C40 44 20 42 12 32 Z", "#ffffff", 3.0) + 				path("M30 25 C38 23 46 26 46 31 C40 33 34 30 30 25 Z", "#ff7a2a") + path("M20 36 C24 34 30 35 32 38 C26 40 22 39 20 36 Z", "#ff7a2a") + 				path("M48 27 C52 27 55 30 52 33 C50 31 49 29 48 27 Z", "#ff7a2a") + 				path("M12 32 C20 22 40 20 54 26 C61 29 61 35 54 38 C40 44 20 42 12 32 Z", "none", 3.0)
		"splash":
			var s := ""
			for i in 7:
				var a := TAU * i / 7.0 + 0.3
				s += circle(c + Vector2(cos(a), sin(a)) * (20.0 + 5.0 * sin(i * 2.7)), 3.0 + 1.5 * cos(i * 1.9), "#ffffff")
			return s + circle(c, 9, "#ffffff")
	return ""


# --- Ground patterns (256 × 256), centred, for decals under a piece -----------------------------

static func _pattern(name: String) -> String:
	var c := Vector2(128, 128)
	match name:
		"magic_circle":
			var s := circle(c, 118, "none", 0.0, "stroke=\"#ffffff\" stroke-width=\"7\"") + \
				circle(c, 101, "none", 0.0, "stroke=\"#ffffff\" stroke-width=\"3.5\"")
			for tri in 2:
				s += path(poly(star_points(c, 101, 0.0001, 3, -90.0 + tri * 60.0).filter(func(p: Vector2) -> bool: return p.distance_to(c) > 1.0)), "none", 0.0,
					"stroke=\"#ffffff\" stroke-width=\"4\"")
			for i in 24:
				var a := TAU * i / 24.0
				var at := c + Vector2(cos(a), sin(a)) * 109.5
				if i % 3 == 0:
					s += circle(at, 4.0, "#ffffff")
				else:
					var t := Vector2(-sin(a), cos(a)) * 4.0
					var n := Vector2(cos(a), sin(a)) * 4.5
					s += line("M%s %s L%s %s L%s %s" % [f(at.x - t.x - n.x), f(at.y - t.y - n.y), f(at.x + n.x), f(at.y + n.y), f(at.x + t.x - n.x), f(at.y + t.y - n.y)], "#ffffff", 2.6)
			return s
		"compass":
			var s := circle(c, 118, "none", 0.0, "stroke=\"%s\" stroke-width=\"9\"" % INK) + circle(c, 118, "none", 0.0, "stroke=\"#ffcf3f\" stroke-width=\"5\"")
			for i in 32:
				var a := TAU * i / 32.0
				var r0 := 100.0 if i % 4 == 0 else 106.0
				s += line("M%s %s L%s %s" % [f(c.x + cos(a) * r0), f(c.y + sin(a) * r0), f(c.x + cos(a) * 112), f(c.y + sin(a) * 112)], INK, 3.0)
			var long := star_points(c, 124, 0.16, 4, -90.0)
			var short := star_points(c, 82, 0.2, 4, -45.0)
			for i in 4:
				var tip: Vector2 = short[i * 2]
				s += path(poly([c, tip, short[(i * 2 + 1) % 8]]), "#3a62b0") + path(poly([c, short[(i * 2 + 7) % 8], tip]), "#1f3d7a")
			s += path(poly(short), "none", 4.0)
			for i in 4:
				var tip: Vector2 = long[i * 2]
				var light := "#e8344e" if i == 0 else "#ffe680"
				var dark := "#a8141f" if i == 0 else "#ef9f0f"
				s += path(poly([c, tip, long[(i * 2 + 1) % 8]]), light) + path(poly([c, long[(i * 2 + 7) % 8], tip]), dark)
			return s + path(poly(long), "none", 5.0) + circle(c, 14, "#ffcf3f", 4.0)
		"radar":
			var s := ""
			for r in [118.0, 88.0, 58.0]:
				s += circle(c, r, "none", 0.0, "stroke=\"#ffffff\" stroke-width=\"4.5\" stroke-opacity=\"0.85\"")
			s += line("M10 128 H246 M128 10 V246", "#ffffff", 3.0, "stroke-opacity=\"0.6\"")
			for k in 10:
				var a0 := deg_to_rad(-90.0 - k * 6.0)
				var a1 := deg_to_rad(-90.0 - (k + 1) * 6.0)
				s += path(poly([c, c + Vector2(cos(a0), sin(a0)) * 122.0, c + Vector2(cos(a1), sin(a1)) * 122.0]), "#ffffff", 0.0,
					"fill-opacity=\"%s\"" % f(0.9 * pow(1.0 - k / 10.0, 1.3)))
			s += line("M128 128 L128 6", "#ffffff", 5.0)
			return s + circle(Vector2(170, 64), 6, "#ffffff") + circle(Vector2(70, 190), 5, "#ffffff", 0.0, "fill-opacity=\"0.6\"")
		"burst":
			return path(poly(star_points(c, 126, 0.78, 16, -90.0)), "#ff5a3a", 6.0) + \
				path(poly(star_points(c, 104, 0.8, 16, -78.75)), "#ffd23f", 5.0) + circle(c, 66, "#fff3b8", 4.0)
		"rays":
			var s := ""
			for i in 16:
				var a := TAU * i / 16.0
				var w := 0.09
				s += path(poly([c + Vector2(cos(a - w), sin(a - w)) * 54.0, c + Vector2(cos(a), sin(a)) * 126.0, c + Vector2(cos(a + w), sin(a + w)) * 54.0]), "#ffffff", 0.0,
					"fill-opacity=\"%s\"" % ("1" if i % 2 == 0 else "0.55"))
			return s
		"halo":
			return circle(c, 98, "none", 0.0, "stroke=\"%s\" stroke-width=\"34\"" % INK) + circle(c, 98, "none", 0.0, "stroke=\"#ffcf3f\" stroke-width=\"24\"") + \
				line("M54 74 A98 98 0 0 1 150 32", "#fff3b8", 8.0) + line("M200 186 A98 98 0 0 1 150 222", "#ef9f0f", 7.0)
		"lotus":
			var s := ""
			for i in 12:
				var a := 360.0 * i / 12.0
				var at := c + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 92.0
				s += ellipse(at, Vector2(15, 32), "#ffffff", 0.0, a + 90.0, "fill-opacity=\"0.85\"")
			return s + circle(c, 112, "none", 0.0, "stroke=\"#ffffff\" stroke-width=\"4\"")
		"hexes":
			var s := ""
			for i in 12:
				var a := TAU * i / 12.0
				var at := c + Vector2(cos(a), sin(a)) * 104.0
				var hex: Array = []
				for k in 6:
					hex.append(at + Vector2(cos(k * TAU / 6.0 + a), sin(k * TAU / 6.0 + a)) * 21.0)
				s += path(poly(hex), "#ffffff", 0.0, "fill-opacity=\"0.25\" stroke=\"#ffffff\" stroke-width=\"4\"")
			return s
	return ""
