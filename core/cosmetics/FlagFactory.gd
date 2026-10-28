class_name FlagFactory
extends RefCounted
## Custom cloths for table toppers. A cloth design is a small dictionary (the loadout's
## `toppers.slots[i].flag`):
##   {shape, color, color2, pattern, emblem, image_media_id, use_guild_logo, country?, local_image?}
## Every topper flies one cloth form (ToppersLibrary): "flag" (a waving flag on a pole), "banner" (a
## portrait banner hanging from an arm), "feather" (a tall feather flag on a bent pole) or "country"
## (a national flag from CountryFlags). Each form has its own shapes; the design's shape says which
## form it is. Designs are drawn as SVG (shape clip, pattern, emblem, ink border) and rasterised by
## ThorVG, so they stay crisp; an uploaded picture or a guild logo is composited into the shape. The
## cloth is a subdivided plane waved by a vertex shader and readable from both sides.

const INK := "#1d1736"
const VIEW_W := 168.0  ## SVG viewBox of a "flag": the 160×100 flag plus a 4-unit margin for the border.
const VIEW_H := 108.0
const TEX_W := 336
const TEX_H := 216
const CLOTH_SIZE := Vector2(0.9, 0.58)
const MARGIN := 4.0  ## Design units around the shape, for the ink border.
const TEX_SCALE := 2.0  ## Texture pixels per design unit.

## The cloth forms: the design box (hoist at x = 0; banners hang from y = 0), the cloth's size on
## the board and the shape a new design starts with.
const FORMS := {
	"flag": {"box": Vector2(160, 100), "cloth": Vector2(0.9, 0.58), "default": "swallowtail"},
	"banner": {"box": Vector2(100, 150), "cloth": Vector2(0.5, 0.75), "default": "banner_tails"},
	"feather": {"box": Vector2(64, 180), "cloth": Vector2(0.34, 0.96), "default": "feather"},
	"country": {"box": Vector2(160, 120), "cloth": Vector2(0.8, 0.6), "default": "country"},
}

const DEFAULT_DESIGN := {
	"shape": "swallowtail", "color": "#e8344e", "color2": "#ffd23f", "pattern": "stripes_h",
	"emblem": "star", "image_media_id": null, "use_guild_logo": false,
}

## Paths in their form's box (hoist at x = 0). `at`/`size`: where the emblem or logo goes. Shapes
## without a "form" are flags.
const SHAPES := {
	"rectangle": {"name": "Classic", "path": "M0 0H160V100H0Z", "at": Vector2(72, 50), "size": 56.0},
	"swallowtail": {"name": "Swallowtail", "path": "M0 0H160L122 50L160 100H0Z", "at": Vector2(64, 50), "size": 54.0},
	"pennant": {"name": "Pennant", "path": "M0 0L160 50L0 100Z", "at": Vector2(42, 50), "size": 40.0},
	"guidon": {"name": "Guidon", "path": "M0 0H116Q160 0 160 50Q160 100 116 100H0Z", "at": Vector2(70, 50), "size": 56.0},
	"banner": {"name": "Dovetail", "path": "M0 0H160L138 25L160 50L138 75L160 100H0Z", "at": Vector2(68, 50), "size": 56.0},
	"burgee": {"name": "Burgee", "path": "M0 0L160 32L122 50L160 68L0 100Z", "at": Vector2(46, 50), "size": 42.0},
	"wave": {"name": "Wave", "path": "M0 0H146C164 20 130 34 148 50C166 66 132 80 150 100H0Z", "at": Vector2(70, 50), "size": 56.0},
	"banner_tails": {"form": "banner", "name": "Tails", "path": "M0 0H100V150L83.3 131L66.7 150L50 131L33.3 150L16.7 131L0 150Z", "at": Vector2(50, 64), "size": 58.0},
	"banner_straight": {"form": "banner", "name": "Straight", "path": "M0 0H100V150H0Z", "at": Vector2(50, 70), "size": 62.0},
	"banner_point": {"form": "banner", "name": "Point", "path": "M0 0H100V120L50 150L0 120Z", "at": Vector2(50, 64), "size": 58.0},
	"banner_notch": {"form": "banner", "name": "Notch", "path": "M0 0H100V150L50 124L0 150Z", "at": Vector2(50, 62), "size": 56.0},
	"banner_arch": {"form": "banner", "name": "Arch", "path": "M0 0H100V108Q100 150 50 150Q0 150 0 108Z", "at": Vector2(50, 66), "size": 58.0},
	"feather": {"form": "feather", "name": "Feather", "path": "M0 0C34 0 64 14 64 46V180H0Z", "at": Vector2(32, 96), "size": 46.0},
	"feather_slant": {"form": "feather", "name": "Slant", "path": "M0 0C34 0 64 14 64 46V160L0 180Z", "at": Vector2(32, 94), "size": 46.0},
	"feather_wave": {"form": "feather", "name": "Wave", "path": "M0 0C34 0 64 14 64 46C54 82 72 118 60 150L64 180H0Z", "at": Vector2(30, 96), "size": 44.0},
	"country": {"form": "country", "name": "National", "path": "M0 0H160V120H0Z", "at": Vector2(80, 60), "size": 60.0},
}

const PATTERNS := {
	"solid": "Solid", "stripes_h": "Stripes", "stripes_v": "Bars", "diagonal": "Diagonal",
	"quartered": "Quarters", "cross": "Cross", "border": "Border", "sunburst": "Sunburst", "hoist": "Hoist",
}

## Emblems drawn in a 100×100 box. Glyph emblems come from assets/icons/flag_emblems.json
## (game-icons.net, CC BY 3.0) and are 512×512.
const EMBLEMS := {
	"none": {"name": "None"},
	"star": {"name": "Star", "svg": "<polygon points='50,4 61,37 96,37 68,58 79,92 50,71 21,92 32,58 4,37 39,37'/>"},
	"sun": {"name": "Sun", "svg": "<polygon points='50,2 56,26 72,8 68,32 90,22 76,42 98,50 76,58 90,78 68,68 72,92 56,74 50,98 44,74 28,92 32,68 10,78 24,58 2,50 24,42 10,22 32,32 28,8 44,26'/><circle cx='50' cy='50' r='17'/>"},
	"skull": {"name": "Skull", "svg": "<path d='M50 8C27 8 13 24 13 44C13 57 20 66 29 71V88H71V71C80 66 87 57 87 44C87 24 73 8 50 8Z'/><circle cx='35' cy='46' r='10' fill='#1d1736'/><circle cx='65' cy='46' r='10' fill='#1d1736'/><path d='M50 58L44 68H56Z' fill='#1d1736'/><path d='M40 88V78M50 88V78M60 88V78' fill='none'/>"},
	"crown": {"name": "Crown", "svg": "<path d='M10 76L16 26L34 48L50 16L66 48L84 26L90 76Z'/><rect x='10' y='76' width='80' height='14' rx='3'/>"},
	"heart": {"name": "Heart", "svg": "<path d='M50 90C20 66 6 50 12 32C18 14 42 12 50 30C58 12 82 14 88 32C94 50 80 66 50 90Z'/>"},
	"bolt": {"name": "Bolt", "svg": "<path d='M60 4L18 56H46L36 96L84 40H56Z'/>"},
	"eye": {"name": "Eye", "svg": "<path d='M4 50Q50 2 96 50Q50 98 4 50Z'/><circle cx='50' cy='50' r='19' fill='#1d1736'/><circle cx='57' cy='43' r='6'/>"},
	"anchor": {"name": "Anchor", "svg": "<circle cx='50' cy='16' r='10' fill='none' stroke-width='9'/><path d='M50 26V88M30 40H70M14 58Q18 88 50 88Q82 88 86 58' fill='none' stroke-width='10'/>"},
	"raven": {"name": "Raven", "glyph": "raven"},
	"dragon": {"name": "Dragon", "glyph": "dragon"},
	"helmet": {"name": "Helmet", "glyph": "helmet"},
	"hammer": {"name": "Hammer", "glyph": "hammer"},
	"fist": {"name": "Fist", "glyph": "fist"},
	"comet": {"name": "Comet", "glyph": "comet"},
	"ghost": {"name": "Ghost", "glyph": "ghost"},
	"moon": {"name": "Moon", "glyph": "moon"},
}

const PALETTE := [
	"#e8344e", "#ff7a3d", "#ffd23f", "#27c98f", "#1f7a55", "#3d8bff", "#1b3f8f", "#8b5cf6",
	"#ff4f8b", "#fff8ec", "#b9c2d6", "#6b3e22", "#1d1736", "#22f2ff", "#c8342d", "#e0a520",
]

static var _textures: Dictionary = {}
static var _glyphs: Dictionary = {}
static var _cloth_shader: Shader


## Which cloth form a shape belongs to.
static func shape_form(shape: String) -> String:
	return str(SHAPES.get(shape, {}).get("form", "flag"))


## The shapes a form offers, in order.
static func shapes(form: String) -> Array:
	return SHAPES.keys().filter(func(key: String) -> bool: return shape_form(key) == form)


## A complete design with every key valid (unknown values fall back to defaults). With `form`, the
## shape is one of that form's (a design moved to another kind of topper gets the form's default).
static func normalize(design: Variant, form := "") -> Dictionary:
	var d := DEFAULT_DESIGN.duplicate()
	if design is Dictionary:
		for key: String in DEFAULT_DESIGN:
			if design.has(key):
				d[key] = design[key]
		if str(design.get("local_image", "")) != "":
			d["local_image"] = str(design["local_image"])  # A picture kept only on this device.
	if FORMS.has(form):
		if not SHAPES.has(str(d["shape"])) or shape_form(str(d["shape"])) != form:
			d["shape"] = FORMS[form]["default"]
	elif not SHAPES.has(str(d["shape"])):
		d["shape"] = DEFAULT_DESIGN["shape"]
	if not PATTERNS.has(str(d["pattern"])):
		d["pattern"] = DEFAULT_DESIGN["pattern"]
	if not EMBLEMS.has(str(d["emblem"])):
		d["emblem"] = "none"
	for key: String in ["color", "color2"]:
		if not Color.html_is_valid(str(d[key])):
			d[key] = DEFAULT_DESIGN[key]
		d[key] = "#" + Color.html(str(d[key])).to_html(false)
	d["use_guild_logo"] = bool(d["use_guild_logo"])
	var media: Variant = d["image_media_id"]
	d["image_media_id"] = int(media) if (media is int or media is float or (media is String and str(media).is_valid_int())) and int(media) > 0 else null
	# National flags carry their country; other cloths never do.
	if shape_form(str(d["shape"])) == "country":
		var country := str(design.get("country", "")).to_lower() if design is Dictionary else ""
		d["country"] = country if CountryFlags.has(country) else CountryFlags.DEFAULT
	return d


## A random design (practice opponents, Randomize) for a form.
static func random_design(form := "flag") -> Dictionary:
	var d := DEFAULT_DESIGN.duplicate()
	d["shape"] = shapes(form if FORMS.has(form) else "flag").pick_random()
	d["pattern"] = PATTERNS.keys().pick_random()
	d["emblem"] = EMBLEMS.keys().pick_random()
	d["color"] = PALETTE.pick_random()
	d["color2"] = PALETTE.pick_random()
	while d["color2"] == d["color"]:
		d["color2"] = PALETTE.pick_random()
	if form == "country":
		d["country"] = CountryFlags.codes().filter(CountryFlags.is_sold).pick_random()
	return d


## The cloth's size on the board for a design (or a form).
static func cloth_size(design_or_form: Variant) -> Vector2:
	var form := str(design_or_form) if design_or_form is String else shape_form(str(normalize(design_or_form)["shape"]))
	return FORMS.get(form, FORMS["flag"])["cloth"]


## The cloth as a texture. `picture` (optional) is an uploaded photo that fills the cloth
## (mode "photo") or a guild logo placed like an emblem (mode "logo"). `mirror` flips the picture
## and emblem (not the shape), for the side of the cloth where the hoist is on the viewer's right.
## National flags ignore the picture and are never mirrored (a real flag's back is its mirror image).
static func texture(design: Dictionary, picture: Image = null, mode := "photo", scale := 1.0, picture_key := "", mirror := false) -> Texture2D:
	var d := normalize(design)
	if shape_form(str(d["shape"])) == "country":
		picture = null
		mirror = false
	if picture != null and picture_key == "":
		picture_key = str(picture.get_instance_id())
	var key := "%s|%s|%s|%s|%s" % [JSON.stringify(d), picture_key if picture else "", mode, scale, mirror]
	if _textures.has(key):
		return _textures[key]
	if _textures.size() > 64:
		_textures.clear()
	var image := _render(d, picture, mode, scale, mirror)
	image.generate_mipmaps()
	var tex := ImageTexture.create_from_image(image)
	_textures[key] = tex
	return tex


## Waving cloth material. `back` is what the back face shows (defaults to `front`). The hoist is
## at UV x = 0, or at x = 1 with `pole_at_end`. `hang`: the cloth hangs from its top edge (banners)
## and swings from there instead of waving from the hoist. `wave` scales the ripple.
static func cloth_material(front: Texture2D, back: Texture2D = null, pole_at_end := false, hang := false, wave := 1.0) -> ShaderMaterial:
	if _cloth_shader == null:
		_cloth_shader = Shader.new()
		_cloth_shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cloth_back : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float pole_at_end = 0.0;
uniform float hang = 0.0;
uniform float wave = 1.0;
uniform float phase = 0.0;

void vertex() {
	// 0 where the cloth is held (the hoist, or the top edge when hanging), 1 at its free end.
	float t = mix(mix(UV.x, 1.0 - UV.x, pole_at_end), UV.y, hang);
	float k = TIME * mix(3.2, 1.7, hang) + phase - t * mix(7.0, 4.0, hang) + mix(UV.y * 1.2, UV.x * 2.0, hang);
	float amp = mix(0.055, 0.03, hang) * wave;
	VERTEX.z += sin(k) * amp * t;
	VERTEX.y -= t * t * 0.035 * wave * (1.0 - hang);
	float slope = cos(k) * amp * t * 7.0;
	NORMAL = normalize(hang > 0.5 ? vec3(0.0, slope, 1.0) : vec3(slope * (pole_at_end > 0.5 ? -1.0 : 1.0), 0.0, 1.0));
}

void fragment() {
	vec2 uv = vec2(mix(UV.x, 1.0 - UV.x, pole_at_end), UV.y);  // The hoist is always at the pole.
	vec4 c = FRONT_FACING ? texture(cloth, uv) : texture(cloth_back, uv);
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _cloth_shader
	m.set_shader_parameter("cloth", front)
	m.set_shader_parameter("cloth_back", back if back != null else front)
	m.set_shader_parameter("pole_at_end", 1.0 if pole_at_end else 0.0)
	m.set_shader_parameter("hang", 1.0 if hang else 0.0)
	m.set_shader_parameter("wave", wave)
	m.set_shader_parameter("phase", randf() * TAU)
	return m


## The cloth plane for a form, subdivided along the directions it ripples.
static func cloth_mesh(form := "flag") -> PlaneMesh:
	var m := PlaneMesh.new()
	m.size = FORMS.get(form, FORMS["flag"])["cloth"]
	m.orientation = PlaneMesh.FACE_Z
	match form:
		"banner":
			m.subdivide_width = 8
			m.subdivide_depth = 14
		"feather":
			m.subdivide_width = 6
			m.subdivide_depth = 16
		_:
			m.subdivide_width = 18
			m.subdivide_depth = 8
	return m


# --- Rendering ---------------------------------------------------------------------------------

static func _render(d: Dictionary, picture: Image, mode: String, scale: float, mirror: bool) -> Image:
	var shape: Dictionary = SHAPES[d["shape"]]
	var form := shape_form(str(d["shape"]))
	var size := _tex_size(form, scale)
	var w := size.x
	var h := size.y
	if form == "country":
		return _render_country(str(d["country"]), shape, form, scale)
	if picture == null:
		return _svg_image(_svg(d, shape, form, true, true, true, mirror), size, scale)
	var mask := _svg_image(_svg_open(form) + "<path d='%s' fill='#ffffff'/></svg>" % shape["path"], size, scale)
	var result: Image
	if mode == "logo":
		result = _svg_image(_svg(d, shape, form, false, false, false, mirror), size, scale)
		var layer := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
		var logo := picture.duplicate() as Image
		logo.convert(Image.FORMAT_RGBA8)
		if mirror:
			logo.flip_x()
		var unit := TEX_SCALE * scale
		var box := float(shape["size"]) * 1.15 * unit
		var fit := minf(box / logo.get_width(), box / logo.get_height())
		logo.resize(maxi(1, int(logo.get_width() * fit)), maxi(1, int(logo.get_height() * fit)), Image.INTERPOLATE_LANCZOS)
		var center: Vector2 = (shape["at"] + Vector2(MARGIN, MARGIN)) * unit
		layer.blend_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), Vector2i(center) - logo.get_size() / 2)
		result.blend_rect_mask(layer, mask, Rect2i(0, 0, w, h), Vector2i.ZERO)
	else:
		result = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
		var photo := _cover(picture, w, h)
		if mirror:
			photo.flip_x()
		result.blend_rect_mask(photo, mask, Rect2i(0, 0, w, h), Vector2i.ZERO)
	result.blend_rect(_border(shape, form, size, scale), Rect2i(0, 0, w, h), Vector2i.ZERO)
	return result


## A national flag stretched over the cloth's 4:3 shape, with the ink border (none for flags that
## aren't rectangles, like Nepal's, whose picture is cut out already).
static func _render_country(code: String, shape: Dictionary, form: String, scale: float) -> Image:
	var size := _tex_size(form, scale)
	var result := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var flag := CountryFlags.image(code)
	if flag == null:
		return result
	var unit := TEX_SCALE * scale
	var inner := Vector2i((FORMS[form]["box"] as Vector2) * unit)
	var picture := flag.duplicate() as Image
	picture.resize(inner.x, inner.y, Image.INTERPOLATE_LANCZOS)
	var offset := Vector2i(int(MARGIN * unit), int(MARGIN * unit))
	result.blend_rect(picture, Rect2i(Vector2i.ZERO, inner), offset)
	var cut_out := flag.get_pixel(flag.get_width() - 1, 0).a < 0.5 or flag.get_pixel(flag.get_width() - 1, flag.get_height() - 1).a < 0.5
	if not cut_out:
		result.blend_rect(_border(shape, form, size, scale), Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	return result


## A photo cover-cropped (centred) to w × h.
static func _cover(picture: Image, w: int, h: int) -> Image:
	var photo := picture.duplicate() as Image
	if photo.is_compressed():
		photo.decompress()
	photo.convert(Image.FORMAT_RGBA8)
	var aspect := float(w) / h
	var pw := photo.get_width()
	var ph := photo.get_height()
	var crop := Rect2i(0, 0, pw, ph)
	if float(pw) / ph > aspect:
		crop = Rect2i(int((pw - ph * aspect) / 2.0), 0, int(ph * aspect), ph)
	else:
		crop = Rect2i(0, int((ph - pw / aspect) / 2.0), pw, int(pw / aspect))
	photo = photo.get_region(crop)
	photo.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return photo


static func _border(shape: Dictionary, form: String, size: Vector2i, scale: float) -> Image:
	return _svg_image(_svg_open(form) + "<path d='%s' fill='none' stroke='%s' stroke-width='5' stroke-linejoin='round'/></svg>" % [shape["path"], INK], size, scale)


## Texture size in pixels for a form at `scale`.
static func _tex_size(form: String, scale: float) -> Vector2i:
	var box: Vector2 = FORMS[form]["box"]
	return Vector2i(int((box.x + MARGIN * 2.0) * TEX_SCALE * scale), int((box.y + MARGIN * 2.0) * TEX_SCALE * scale))


static func _svg_open(form := "flag") -> String:
	var box: Vector2 = FORMS[form]["box"]
	var view := box + Vector2(MARGIN, MARGIN) * 2.0
	return "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='-%d -%d %d %d'>" % [
		int(view.x * TEX_SCALE), int(view.y * TEX_SCALE), int(MARGIN), int(MARGIN), int(view.x), int(view.y)]


static func _svg(d: Dictionary, shape: Dictionary, form: String, with_pattern_accent: bool, with_emblem: bool, with_border: bool, mirror := false) -> String:
	var c1: String = d["color"]
	var c2: String = d["color2"]
	var svg := _svg_open(form)
	svg += "<defs><clipPath id='c'><path d='%s'/></clipPath></defs><g clip-path='url(#c)'>" % shape["path"]
	svg += _pattern(str(d["pattern"]) if with_pattern_accent else "solid", c1, c2, form)
	if with_emblem and d["emblem"] != "none":
		var fill := c2 if d["pattern"] == "solid" else "#ffffff"
		var emblem := _emblem(str(d["emblem"]), shape["at"], shape["size"], fill)
		if mirror:
			emblem = "<g transform='matrix(-1 0 0 1 %.2f 0)'>%s</g>" % [shape["at"].x * 2.0, emblem]
		svg += emblem
	svg += "</g>"
	if with_border:
		svg += "<path d='%s' fill='none' stroke='%s' stroke-width='5' stroke-linejoin='round'/>" % [shape["path"], INK]
	return svg + "</svg>"


## A pattern filling the form's box. Flags keep their original proportions (a Nordic cross, a
## sunburst near the hoist); portrait cloths centre theirs, and a banner's hoist band runs along its
## top, where it hangs.
static func _pattern(pattern: String, c1: String, c2: String, form := "flag") -> String:
	var box: Vector2 = FORMS.get(form, FORMS["flag"])["box"]
	var w := box.x
	var h := box.y
	var flag := form == "flag"
	var bg := "<rect x='-2' y='-2' width='%.1f' height='%.1f' fill='%s'/>" % [w + 4, h + 4, c1]
	match pattern:
		"stripes_h":
			return bg + "<rect x='-2' y='%.1f' width='%.1f' height='%.1f' fill='%s'/><rect x='-2' y='%.1f' width='%.1f' height='%.1f' fill='%s'/>" % [
				h * 0.2, w + 4, h * 0.2, c2, h * 0.6, w + 4, h * 0.2, c2]
		"stripes_v":
			return bg + "<rect x='%.1f' y='-2' width='%.1f' height='%.1f' fill='%s'/><rect x='%.1f' y='-2' width='%.1f' height='%.1f' fill='%s'/>" % [
				w * 0.2125, w * 0.1875, h + 4, c2, w * 0.6125, w * 0.1875, h + 4, c2]
		"diagonal":
			return bg + "<polygon points='-2,%.1f %.1f,-2 %.1f,%.1f' fill='%s'/>" % [h + 2, w + 2, w + 2, h + 2, c2]
		"quartered":
			return bg + "<rect x='-2' y='-2' width='%.1f' height='%.1f' fill='%s'/><rect x='%.1f' y='%.1f' width='%.1f' height='%.1f' fill='%s'/>" % [
				w * 0.5 + 2, h * 0.5 + 2, c2, w * 0.5, h * 0.5, w * 0.5 + 2, h * 0.5 + 2, c2]
		"cross":
			var bar := minf(w, h) * 0.22
			var cx := w * 0.25 if flag else (w - bar) * 0.5
			var cy := (h - bar) * 0.5 if form != "banner" else h * 0.36
			return bg + "<rect x='%.1f' y='-2' width='%.1f' height='%.1f' fill='%s'/><rect x='-2' y='%.1f' width='%.1f' height='%.1f' fill='%s'/>" % [
				cx, bar, h + 4, c2, cy, w + 4, bar, c2]
		"border":
			var inset := minf(w, h) * 0.12
			return "<rect x='-2' y='-2' width='%.1f' height='%.1f' fill='%s'/><rect x='%.1f' y='%.1f' width='%.1f' height='%.1f' fill='%s'/>" % [
				w + 4, h + 4, c2, inset, inset, w - inset * 2.0, h - inset * 2.0, c1]
		"sunburst":
			var center := Vector2(w * 0.375, h * 0.5) if flag else Vector2(w * 0.5, h * (0.43 if form == "banner" else 0.5))
			var reach := maxf(w, h) * 2.0
			var rays := ""
			for i in 12:
				var a0 := TAU * i / 12.0
				var a1 := TAU * (i + 0.5) / 12.0
				rays += "<polygon points='%.1f,%.1f %.1f,%.1f %.1f,%.1f'/>" % [center.x, center.y,
					center.x + cos(a0) * reach, center.y + sin(a0) * reach, center.x + cos(a1) * reach, center.y + sin(a1) * reach]
			return bg + "<g fill='%s'>%s</g>" % [c2, rays]
		"hoist":
			if form == "banner":
				return bg + "<rect x='-2' y='-2' width='%.1f' height='%.1f' fill='%s'/>" % [w + 4, h * 0.26 + 2, c2]
			return bg + "<rect x='-2' y='-2' width='%.1f' height='%.1f' fill='%s'/>" % [w * 0.275 + 2, h + 4, c2]
	return bg


static func _emblem(key: String, at: Vector2, size: float, fill: String) -> String:
	var info: Dictionary = EMBLEMS.get(key, {})
	var origin := at - Vector2(size, size) * 0.5
	if info.has("glyph"):
		var d := _glyph(str(info["glyph"]))
		if d == "":
			return ""
		var s := size / 512.0
		return "<g transform='translate(%.2f %.2f) scale(%.4f)'><path d='%s' fill='%s' stroke='%s' stroke-width='22' stroke-linejoin='round'/><path d='%s' fill='%s'/></g>" % [origin.x, origin.y, s, d, fill, INK, d, fill]
	if not info.has("svg"):
		return ""
	return "<g transform='translate(%.2f %.2f) scale(%.4f)' fill='%s' stroke='%s' stroke-width='5' stroke-linejoin='round'>%s</g>" % [origin.x, origin.y, size / 100.0, fill, INK, info["svg"]]


static func _glyph(key: String) -> String:
	if _glyphs.is_empty():
		var res: Variant = load("res://assets/icons/flag_emblems.json")
		_glyphs = res.data if res is JSON and res.data is Dictionary else {"_": ""}
	return str(_glyphs.get(key, ""))


static func _svg_image(svg: String, size: Vector2i, scale: float) -> Image:
	var w := int(size.x)
	var h := int(size.y)
	var image := Image.new()
	if image.load_svg_from_string(svg, scale) != OK:
		image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	image.convert(Image.FORMAT_RGBA8)
	if image.get_width() != w or image.get_height() != h:
		image.resize(w, h, Image.INTERPOLATE_BILINEAR)
	return image
