class_name LookPatterns
extends RefCounted
## Coloured patterns ("motifs") for boards, territories and chip skins, on top of the plain toon
## patterns in CosmeticLibrary. Each item gives its pattern a palette, so the texture carries real
## colours (a jeepney's stripes, a parol's star, a woodland camo) rather than a grey tint.
##
## Three kinds, all 256 × 256 and seamless:
##   * tile motifs: one picture per board tile, drawn as SVG (flat colours, ink lines, like the rest
##     of the toon look). At the board's pattern scale (0.5, world triplanar) the texture holds
##     2 × 2 tiles, centred where the tiles are, so every tile shows the whole motif.
##   * scatters: all-over SVG pictures (sprinkles, lily pads, sandbags...) wrapped at the edges.
##   * pixel patterns: noise, cells and weaves worked out pixel by pixel (camo, wood grain, knit,
##     stained glass...). The pixel map (a colour slot and a shade per pixel) is shared by every
##     item using the pattern; only the colouring is per item.
##
## Colour slots: 0 the surface's own colour (tile, body), 1–5 the item's `pattern_colors`, 6 ink,
## 7 white. Glowing items name the slots that light up (`glow_slots`): the emission texture keeps
## only those.
##
## Every texture feeds the same StandardMaterial3D features as the older patterns (albedo texture,
## optional emission texture, triplanar), so a new pattern never adds a shader to compile.

const SIZE := 256
const CELL := 128  ## A board tile's share of a tile motif's texture.
const INK_COLOR := Color("1d1736")
const F := preload("res://core/cosmetics/FxSprites.gd")

## Tile motifs: one picture per tile (only line up on the board, at pattern scale 0.5).
const TILE := ["capiz", "baldosa", "jeepney", "parol", "burst", "truffle", "coin", "banderitas", "rose",
	"piano", "sunburst", "gears", "studs", "snowflake", "web", "giftwrap", "quilt", "sun8", "meander", "doily"]
## All-over SVG scatters and repeats.
const SCATTER := ["carpet", "splat", "clouds", "blossoms", "aurora", "graffiti", "halo", "jasmine", "sandbags",
	"treadplate", "lily", "bubbles", "seeds", "leaves", "hoard", "chainmail", "tracks", "embroidery", "rainbow",
	"sprinkles", "bolts", "argyle", "confetti", "drizzle", "ink", "sequins"]
## All-over pixel patterns.
const PIXEL := ["chrome", "woodgrain", "topo", "honeycomb", "hexgrid", "chevron", "rattan", "banig", "sawali",
	"plaid", "paddies", "pebbles", "terrazzo", "mudcracks", "cobbles", "camo", "knit", "bands3", "cowhide", "glass",
	"moss", "knot", "craters", "gingham", "facets", "swirl", "blobs", "stripes", "tiger"]
## Pixel patterns with soft, organic shapes are worked out at half size (128 × 128): they look the
## same once minified on a chip or a tile, at a quarter of the cost.
const HALF := ["woodgrain", "topo", "paddies", "pebbles", "terrazzo", "mudcracks", "cobbles", "camo", "cowhide",
	"glass", "moss", "craters", "facets", "swirl", "blobs", "tiger"]

static var _textures: Dictionary = {}  # key -> ImageTexture
static var _maps: Dictionary = {}      # pixel pattern -> PackedByteArray [code, shade] per pixel
static var _points: Dictionary = {}    # int key -> PackedVector2Array (Voronoi sites)
static var _lattices: Dictionary = {}  # int key -> PackedFloat32Array (value-noise lattice)
static var _fields: Dictionary = {}    # int key -> PackedFloat32Array (SIZE × SIZE fractal noise)
static var _vkey := -1
static var _vpts := PackedVector2Array()
# Last Voronoi lookup (kept here so the per-pixel loops don't allocate).
static var _vd1 := 0.0
static var _vd2 := 0.0
static var _vid := 0
static var _voff := Vector2.ZERO


static func has(pattern: String) -> bool:
	return pattern in TILE or pattern in SCATTER or pattern in PIXEL or WorldPatterns.has(pattern)


static func all() -> Array:
	return TILE + SCATTER + PIXEL + WorldPatterns.all()


## The script that draws `pattern`: this one, or WorldPatterns for the World Cultures motifs.
static func _owner(pattern: String) -> Variant:
	return WorldPatterns if WorldPatterns.has(pattern) else LookPatterns


## The pattern's colour texture on a surface of colour `base`, painted with `palette`.
static func texture(pattern: String, base: Color, palette: Array) -> Texture2D:
	return _texture(pattern, _slots(base, palette), [])


## The glow mask: only `glow_slots` keep their colour, the rest is black. Feed it to an emission
## texture (multiply) with a white emission colour.
static func glow_texture(pattern: String, base: Color, palette: Array, glow_slots: Array) -> Texture2D:
	return _texture(pattern, _slots(base, palette), glow_slots)


## The 8 slot colours: base, five palette colours (missing ones are worked out from the base), ink
## and white.
static func _slots(base: Color, palette: Array) -> Array[Color]:
	var out: Array[Color] = [base]
	var fallback := [base.darkened(0.45), base.lightened(0.45), base.darkened(0.25), Color.WHITE, base.darkened(0.7)]
	for i in 5:
		out.append(palette[i] if i < palette.size() and palette[i] is Color else fallback[i])
	out.append(INK_COLOR)
	out.append(Color.WHITE)
	return out


static func _texture(pattern: String, cols: Array[Color], glow_slots: Array) -> Texture2D:
	var key := "%s|%s|%s" % [pattern, ",".join(cols.map(func(c: Color) -> String: return c.to_html(false))), glow_slots]
	if _textures.has(key):
		return _textures[key]
	var lit := cols.duplicate()
	if not glow_slots.is_empty():
		for i in lit.size():
			if not i in glow_slots:
				lit[i] = Color.BLACK
	var image: Image
	if pattern in PIXEL or pattern in WorldPatterns.PIXEL:
		image = _paint(_map(pattern), lit, _size_of(pattern))
	else:
		image = _draw_svg(pattern, lit)
	image.generate_mipmaps()
	var tex := ImageTexture.create_from_image(image)
	_textures[key] = tex
	return tex


# --- Pixel patterns -----------------------------------------------------------------------------

## Pixel code: slot a, mixed with slot b by q quarters (q 0 = pure a).
static func _code(a: int, b := 0, q := 0) -> int:
	return a | (b << 3) | (q << 6)


## Code for a coverage `t` of slot b over slot a, in quarters (a soft edge).
static func _aa(a: int, b: int, t: float) -> int:
	var q := clampi(roundi(t * 4.0), 0, 4)
	if q == 0:
		return a
	if q == 4:
		return b
	return _code(a, b, q)


## A pixel: its code and shade (1.0 = as is; up to 1.27 brighter).
static func _px(code: int, shade := 1.0) -> int:
	return code | (clampi(roundi(shade * 200.0), 0, 255) << 8)


static func _size_of(pattern: String) -> int:
	return SIZE / 2 if pattern in HALF or pattern in WorldPatterns.HALF else SIZE


static func _map(pattern: String) -> PackedByteArray:
	if _maps.has(pattern):
		return _maps[pattern]
	var fn := Callable(_owner(pattern), "_px_" + pattern)
	var res := _size_of(pattern)
	var data := PackedByteArray()
	data.resize(res * res * 2)
	var i := 0
	for y in res:
		var v := (y + 0.5) / res
		for x in res:
			var p: int = fn.call((x + 0.5) / res, v, x, y)
			data[i] = p & 255
			data[i + 1] = (p >> 8) & 255
			i += 2
	_maps[pattern] = data
	return data


static func _paint(data: PackedByteArray, cols: Array, res: int) -> Image:
	var lut := PackedFloat32Array()
	lut.resize(256 * 3)
	var known := PackedByteArray()
	known.resize(256)
	var out := PackedByteArray()
	out.resize(res * res * 3)
	for i in res * res:
		var code := data[i * 2]
		var at := code * 3
		if known[code] == 0:
			known[code] = 1
			var a: Color = cols[code & 7]
			var b: Color = cols[(code >> 3) & 7]
			var c := a.lerp(b, ((code >> 6) & 3) * 0.25)
			lut[at] = c.r * 255.0
			lut[at + 1] = c.g * 255.0
			lut[at + 2] = c.b * 255.0
		var s := data[i * 2 + 1] * 0.005
		var o := i * 3
		out[o] = mini(255, int(lut[at] * s))
		out[o + 1] = mini(255, int(lut[at + 1] * s))
		out[o + 2] = mini(255, int(lut[at + 2] * s))
	return Image.create_from_data(res, res, false, Image.FORMAT_RGB8, out)


# Tile cell of a pixel at the board's 0.5 scale: tile centres sit at u = 0, 0.5 and v = 0.25, 0.75.
# Returns q (the tile's own coordinates, its edges at ±1) and sets nothing else.
static func _tile_q(u: float, v: float) -> Vector2:
	return Vector2(fposmod(u + 0.25, 0.5) - 0.25, fposmod(v, 0.5) - 0.25) * (2.0 / 0.88)


static func _h(a: int, b: int) -> float:
	var n := (a * 374761393 + b * 668265263) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n % 10000) / 10000.0


static func _lattice(n: int, seed: int) -> PackedFloat32Array:
	var key := n * 100000 + seed
	if _lattices.has(key):
		return _lattices[key]
	var lat := PackedFloat32Array()
	lat.resize(n * n)
	for j in n:
		for i in n:
			lat[j * n + i] = _h(i + seed * 131, j + seed * 71)
	_lattices[key] = lat
	return lat


## Seamless fractal value noise over the texture (0..1, mostly 0.25..0.75): `octaves` layers from
## n cells across, worked out once (at the lowest resolution that still holds its finest layer)
## and shared. Read it with _fs().
static func _field(n: int, octaves: int, seed: int) -> PackedFloat32Array:
	var key := (n * 16 + octaves) * 100000 + seed
	if _fields.has(key):
		return _fields[key]
	var res := 32
	while res < SIZE and res < (n << (octaves - 1)) * 4:
		res *= 2
	var out := PackedFloat32Array()
	out.resize(res * res)
	var amp := 0.5
	var norm := 0.0
	var x0 := PackedInt32Array()
	var x1 := PackedInt32Array()
	var tx := PackedFloat32Array()
	x0.resize(res)
	x1.resize(res)
	tx.resize(res)
	for o in octaves:
		var cells := n << o
		var lat := _lattice(cells, seed + o * 17)
		var scale := float(cells) / res
		for x in res:
			var fx := (x + 0.5) * scale
			var ix := floori(fx)
			var t := fx - ix
			x0[x] = ix % cells
			x1[x] = (ix + 1) % cells
			tx[x] = t * t * (3.0 - 2.0 * t)
		for y in res:
			var fy := (y + 0.5) * scale
			var iy := floori(fy)
			var ty := fy - iy
			ty = ty * ty * (3.0 - 2.0 * ty)
			var r0 := (iy % cells) * cells
			var r1 := ((iy + 1) % cells) * cells
			var row := y * res
			for x in res:
				var a := lat[r0 + x0[x]]
				var b := lat[r1 + x0[x]]
				var top := a + (lat[r0 + x1[x]] - a) * tx[x]
				var bottom := b + (lat[r1 + x1[x]] - b) * tx[x]
				out[row + x] += amp * (top + (bottom - top) * ty)
		norm += amp
		amp *= 0.5
	for i in out.size():
		out[i] /= norm
	_fields[key] = out
	return out


## Bilinear sample of a field at (u, v), wrapping.
static func _fs(f: PackedFloat32Array, u: float, v: float) -> float:
	var res := 256
	match f.size():
		1024:
			res = 32
		4096:
			res = 64
		16384:
			res = 128
	var x := fposmod(u, 1.0) * res - 0.5
	var y := fposmod(v, 1.0) * res - 0.5
	var ix := floori(x)
	var iy := floori(y)
	var tx := x - ix
	var ty := y - iy
	var m := res - 1
	var x0 := ix & m
	var x1 := (ix + 1) & m
	var y0 := (iy & m) * res
	var y1 := ((iy + 1) & m) * res
	var top := f[y0 + x0] + (f[y0 + x1] - f[y0 + x0]) * tx
	var bottom := f[y1 + x0] + (f[y1 + x1] - f[y1 + x0]) * tx
	return top + (bottom - top) * ty


## Seamless value noise with n cells across the texture.
static func _vn(u: float, v: float, n: int, seed := 0) -> float:
	return _fs(_field(n, 1, seed), u, v)


## Seamless fractal noise: `octaves` layers from n cells up (0..1, mostly 0.25..0.75).
static func _fbm(u: float, v: float, n: int, octaves := 4, seed := 0) -> float:
	return _fs(_field(n, octaves, seed), u, v)


## Seamless Voronoi with n × n jittered sites. Sets _vd1, _vd2 (distances in cell units to the
## nearest and second sites), _vid (the nearest site's id) and _voff (pixel minus nearest site).
static func _voronoi(u: float, v: float, n: int, seed := 0, jitter := 0.8) -> void:
	var key := (n * 1000 + seed) * 100 + roundi(jitter * 100.0)
	if key != _vkey:
		_vkey = key
		_vpts = _points.get(key, PackedVector2Array())
		if _vpts.is_empty():
			_vpts.resize(n * n)
			for j in n:
				for i in n:
					_vpts[j * n + i] = Vector2(0.5 + (_h(i + seed, j) - 0.5) * jitter, 0.5 + (_h(j + seed + 77, i + 3) - 0.5) * jitter)
			_points[key] = _vpts
	var x := u * n
	var y := v * n
	var ix := floori(x)
	var iy := floori(y)
	_vd1 = 9.0
	_vd2 = 9.0
	for j in range(-1, 2):
		var cy := iy + j
		var wy := posmod(cy, n)
		for i in range(-1, 2):
			var cx := ix + i
			var wx := posmod(cx, n)
			var site := _vpts[wy * n + wx]
			var dx := x - (cx + site.x)
			var dy := y - (cy + site.y)
			var d := sqrt(dx * dx + dy * dy)
			if d < _vd1:
				_vd2 = _vd1
				_vd1 = d
				_vid = wy * n + wx
				_voff = Vector2(dx, dy)
			elif d < _vd2:
				_vd2 = d


## Light comes from the top left.
const LIGHT := Vector2(-0.7071, -0.7071)


# Chrome: a sky-and-ground reflection banded by height (v), for jeepney trim and chrome chips.
static func _px_chrome(u: float, v: float, _x: int, _y: int) -> int:
	var w := v + 0.035 * sin(TAU * u * 2.0) + 0.012 * sin(TAU * u * 7.0)
	w = fposmod(w, 1.0)
	if w < 0.42:
		return _px(_aa(1, 2, w / 0.42), 1.0 + 0.08 * (1.0 - w / 0.42))
	if w < 0.47:
		return _px(7, 1.1)
	if w < 0.5:
		return _px(3)
	return _px(_aa(4, 3, (w - 0.5) / 0.5), 1.05 - 0.15 * (w - 0.5))


# Wood grain: long grain along u, with late-wood lines and a knot.
static func _px_woodgrain(u: float, v: float, _x: int, _y: int) -> int:
	var warp := 0.07 * _fbm(u, v, 2, 3, 5) + 0.025 * sin(TAU * (u + _fbm(u, v, 4, 2, 9)))
	var y := v + warp
	var knot := Vector2(fposmod(u - 0.32 + 0.5, 1.0) - 0.5, fposmod(v - 0.62 + 0.5, 1.0) - 0.5) * Vector2(0.45, 1.6)
	var kd := knot.length()
	y += 0.035 * exp(-kd * 18.0) * signf(knot.y)
	var ring := fposmod(y * 9.0 + 0.6 * _fbm(u, v, 3, 2, 3), 1.0)
	var shade := 0.9 + 0.12 * ring + 0.04 * (_vn(u, v, 96, 12) - 0.5)
	if kd < 0.022:
		return _px(_aa(0, 1, clampf((0.022 - kd) / 0.008, 0.0, 1.0)), 0.85)
	if ring < 0.1:
		return _px(_aa(0, 1, 1.0 - absf(ring - 0.05) / 0.05), shade)
	return _px(0, shade)


# A field map: contour lines over shaded elevation, with a map grid and lakes.
static func _px_topo(u: float, v: float, _x: int, _y: int) -> int:
	var h := _fbm(u, v, 3, 4, 21)
	var level := h * 14.0
	var band := floori(level)
	var f := level - band
	var gu := fposmod(u * 4.0, 1.0)
	var gv := fposmod(v * 4.0, 1.0)
	if minf(minf(gu, 1.0 - gu), minf(gv, 1.0 - gv)) < 0.008:
		return _px(3, 0.95)
	if h < 0.36:
		var wave := 0.5 + 0.5 * sin(TAU * (h * 40.0))
		return _px(4, 0.95 + 0.07 * wave)
	var thick := 0.11 if band % 4 == 0 else 0.055
	if f < thick:
		return _px(1, 0.95)
	var elev := clampf((h - 0.36) / 0.32, 0.0, 1.0)
	return _px(_aa(0, 2, elev), 1.0 - 0.04 * f)


# Hex cells: 7 columns × 8 rows (pointy-top), within 1% of regular. Returns (m, cell id) with m the
# hex "radius" of the pixel (0 centre, 0.866 at the walls) and sets _voff to its offset.
static func _hex(u: float, v: float) -> Vector2:
	var x := u * 7.0 * sqrt(3.0)
	var y := v * 12.0
	var fq := (sqrt(3.0) / 3.0) * x - y / 3.0
	var fr := y * (2.0 / 3.0)
	var fs := -fq - fr
	var q := roundf(fq)
	var r := roundf(fr)
	var cs := roundf(fs)
	var dq := absf(q - fq)
	var dr := absf(r - fr)
	var ds := absf(cs - fs)
	if dq > dr and dq > ds:
		q = -r - cs
	elif dr > ds:
		r = -q - cs
	_voff = Vector2(x - sqrt(3.0) * (q + r * 0.5), y - 1.5 * r)
	var m := maxf(absf(_voff.x), 0.5 * absf(_voff.x) + 0.8660254 * absf(_voff.y))
	var ri := int(r)
	var col := int(q) + (ri - (ri & 1)) / 2
	return Vector2(m, posmod(col, 7) + posmod(ri, 8) * 7)


static func _px_honeycomb(u: float, v: float, _x: int, _y: int) -> int:
	var hx := _hex(u, v)
	var m := hx.x
	var id := int(hx.y)
	if m > 0.74:
		return _px(_aa(0, 1, clampf((m - 0.74) / 0.03, 0.0, 1.0)), 1.08 - 0.25 * (m - 0.74))
	var capped := _h(id, 3) < 0.28
	var glint := (_voff - Vector2(-0.22, -0.3)).length()
	if capped:
		return _px(2, 1.08 - 0.25 * m * m + (0.12 if glint < 0.13 else 0.0))
	if glint < 0.12:
		return _px(_code(0, 7, 2), 1.0)
	return _px(0, 0.78 + 0.42 * (m / 0.74) * (m / 0.74))


static func _px_hexgrid(u: float, v: float, _x: int, _y: int) -> int:
	var hx := _hex(u, v)
	var m := hx.x
	var id := int(hx.y)
	var k := roundf((atan2(_voff.y, _voff.x) - PI / 6.0) / (PI / 3.0))
	var a := PI / 6.0 + k * PI / 3.0
	var corner := Vector2(_voff.x - cos(a), _voff.y - sin(a)).length()
	if corner < 0.13:
		return _px(2, 1.1)
	if m > 0.82:
		return _px(_aa(0, 1, clampf((m - 0.82) / 0.03, 0.0, 1.0)), 1.0)
	var lit := _h(id, 11) < 0.16
	return _px(_code(0, 3, 1) if lit else 0, 0.9 + 0.15 * (1.0 - m))


# Chevron parquet: columns of slats leaning alternately, like a fishbone floor.
static func _px_chevron(u: float, v: float, _x: int, _y: int) -> int:
	var col := floori(u * 4.0)
	var lx := u * 4.0 - col
	var lean := 1.0 if col % 2 == 0 else -1.0
	var t := v * 8.0 + lean * (lx - 0.5) * 1.0
	var k := floori(t)
	var along := t - k
	if along < 0.055 or lx < 0.025 or lx > 0.975:
		return _px(1, 0.9)
	var hh := _h(col * 13 + 5, posmod(k, 8))
	var grain := 0.04 * sin(TAU * (lx * 5.0 + hh * 3.0 + along * 0.6))
	return _px(2 if hh < 0.22 else 0, 0.88 + 0.16 * hh + grain)


# Rattan cane webbing: horizontal, vertical and diagonal canes around octagonal holes.
static func _px_rattan(u: float, v: float, _x: int, _y: int) -> int:
	var x := u * 6.0
	var y := v * 6.0
	var fx := x - floorf(x)
	var fy := y - floorf(y)
	var d1 := absf(fposmod(x + y + 0.5, 1.0) - 0.5)
	var d2 := absf(fposmod(x - y + 0.5, 1.0) - 0.5)
	var w := 0.075
	if d1 < w:
		return _px(0, 0.92 + 0.22 * (1.0 - d1 / w) + (0.06 if posmod(floori(x - y), 2) == 0 else -0.04))
	if d2 < w:
		return _px(0, 0.88 + 0.22 * (1.0 - d2 / w))
	var hy := absf(fy - 0.5)
	var hxv := absf(fx - 0.5)
	if hy < 0.1:
		return _px(0, 0.8 + 0.25 * (1.0 - hy / 0.1))
	if hxv < 0.1:
		return _px(0, 0.76 + 0.25 * (1.0 - hxv / 0.1))
	return _px(1, 0.75 + 0.2 * minf(minf(d1, d2), minf(hy, hxv)))


# Banig: a sleeping mat woven on the diagonal, its dyed strips making stepped diamonds per tile.
static func _px_banig(u: float, v: float, _x: int, _y: int) -> int:
	var q := _tile_q(u, v)
	var k := 5.0
	var sa := (q.x + q.y) * k
	var sb := (q.x - q.y) * k
	var ia := floorf(sa)
	var ib := floorf(sb)
	var a_top := posmod(int(ia + ib), 2) == 0
	var across := (sa - ia) if a_top else (sb - ib)
	var along := (sb - ib) if a_top else (sa - ia)
	var qa := (ia + 0.5) / k
	var qb := (ib + 0.5) / k
	var centre := Vector2((qa + qb) * 0.5, (qa - qb) * 0.5)
	var m := absf(centre.x) + absf(centre.y)
	var slot := 0
	if m < 0.22:
		slot = 1
	elif m < 0.38:
		slot = 0
	elif m < 0.56:
		slot = 2
	elif m < 0.7:
		slot = 0
	elif m < 0.86:
		slot = 3
	var shade := (0.8 + 0.25 * sin(PI * across)) * (0.86 + 0.14 * sin(PI * along))
	return _px(slot, shade)


# Sawali: bamboo strips in a 2-over-2 twill, light and dark strips alternating.
static func _px_sawali(u: float, v: float, _x: int, _y: int) -> int:
	var x := u * 16.0
	var y := v * 16.0
	var i := floori(x)
	var j := floori(y)
	var fx := x - i
	var fy := y - j
	var horizontal := posmod(i + j, 4) < 2
	var across := fy if horizontal else fx
	var along := fx if horizontal else fy
	var strip := j if horizontal else i
	var slot := 0 if (posmod(strip, 2) == 0) == horizontal else 1
	var shade := (0.78 + 0.26 * sin(PI * across)) * (0.9 + 0.1 * sin(PI * clampf(along * 0.5 + (0.5 if posmod(i + j, 2) == 1 else 0.0), 0.0, 1.0)))
	shade += 0.04 * (_vn(u + strip * 0.37, v, 64, 7) - 0.5)
	return _px(slot, shade)


# Plaid (a malong's tube cloth): the same sett of bands both ways, crossing in a fine twill.
const SETT := [[0.16, 0], [0.2, 1], [0.23, 0], [0.36, 2], [0.38, 3], [0.4, 2], [0.53, 0], [0.57, 4], [0.62, 0],
	[0.79, 1], [0.815, 3], [0.84, 1], [1.0, 0]]

static func _sett(t: float) -> int:
	for band: Array in SETT:
		if t < float(band[0]):
			return int(band[1])
	return 0


static var _sett_lut := PackedByteArray()

static func _px_plaid(u: float, v: float, x: int, y: int) -> int:
	if _sett_lut.is_empty():
		_sett_lut.resize(SIZE)
		for i in SIZE:
			_sett_lut[i] = _sett((i + 0.5) / SIZE)
	var su := _sett_lut[x]
	var sv := _sett_lut[y]
	var twill := posmod(x + y, 4) < 2
	var slot := su if twill else sv
	return _px(slot, 0.94 + (0.08 if twill else 0.0))


# Rice paddies: terraced fields following the hill's contours, dikes between them, some flooded.
static func _px_paddies(u: float, v: float, _x: int, _y: int) -> int:
	var h := _fbm(u, v, 3, 3, 33)
	var level := h * 11.0
	var band := floori(level)
	var f := level - band
	if f < 0.08:
		return _px(1, 1.05 - f * 2.0)
	if f < 0.13:
		return _px(_code(0, 1, 2), 0.82)
	var kind := _h(band, 9)
	var rows := 0.5 + 0.5 * sin(TAU * f * 9.0)
	if kind < 0.3:
		var glint := 1.0 + (0.12 if _vn(u, v, 48, band) > 0.72 else 0.0)
		return _px(4, glint * (0.96 + 0.04 * rows)) if rows < 0.82 else _px(_code(4, 3, 2), 1.0)
	if kind < 0.65:
		return _px(3, 0.9 + 0.14 * rows)
	return _px(0, 0.88 + 0.14 * rows)


# Sea glass: frosted pebbles in a few glass colours, bedded in sand.
static func _px_pebbles(u: float, v: float, _x: int, _y: int) -> int:
	_voronoi(u, v, 6, 4, 0.75)
	var edge := _vd2 - _vd1
	if edge < 0.13:
		return _px(0, 0.92 + 0.12 * _vn(u, v, 96, 2))
	var slot := 1 + int(_h(_vid, 5) * 4.0)
	var lit := _voff.normalized().dot(LIGHT) * clampf(_vd1 * 3.0, 0.0, 1.0)
	if lit > 0.55 and edge > 0.3:
		return _px(_code(slot, 7, 2), 1.0)
	return _px(slot, 0.86 + 0.18 * clampf((edge - 0.13) * 3.0, 0.0, 1.0) + 0.08 * lit)


# Terrazzo: stone chips of every size set in pale cement.
static func _px_terrazzo(u: float, v: float, _x: int, _y: int) -> int:
	_voronoi(u, v, 7, 8, 0.9)
	var edge := _vd2 - _vd1
	var hh := _h(_vid, 1)
	if hh < 0.6 and edge > 0.12 + 0.28 * _h(_vid, 2):
		return _px(1 + int(_h(_vid, 3) * 4.0), 0.95 + 0.08 * _h(_vid, 4))
	_voronoi(u, v, 22, 3, 0.9)
	var small := _vd2 - _vd1
	if _h(_vid, 6) < 0.4 and small > 0.3:
		return _px(1 + int(_h(_vid, 7) * 5.0), 0.92)
	return _px(0, 0.95 + 0.06 * _vn(u, v, 64, 3))


# Dry riverbed: mud plates curled up at the cracks.
static func _px_mudcracks(u: float, v: float, _x: int, _y: int) -> int:
	_voronoi(u, v, 5, 12, 0.85)
	var edge := _vd2 - _vd1
	if edge < 0.05:
		return _px(1, 0.85)
	var curl := 1.0 + 0.14 * (1.0 - clampf((edge - 0.05) / 0.14, 0.0, 1.0))
	_voronoi(u, v, 11, 4, 0.9)
	if _vd2 - _vd1 < 0.022 and _h(_vid, 2) < 0.5:
		return _px(_code(0, 1, 2), 0.9)
	return _px(0, curl * (0.92 + 0.08 * _fbm(u, v, 8, 2, 4)))


# Cobblestones: rounded stones in two tones, dark mortar with moss in it.
static func _px_cobbles(u: float, v: float, _x: int, _y: int) -> int:
	_voronoi(u, v, 6, 14, 0.7)
	var edge := _vd2 - _vd1
	if edge < 0.09:
		return _px(3 if _fbm(u, v, 6, 2, 8) > 0.56 else 2, 0.95)
	var slot := 1 if _h(_vid, 3) < 0.3 else 0
	var dome := clampf((edge - 0.09) * 2.5, 0.0, 1.0)
	var lit := _voff.normalized().dot(LIGHT) * clampf(_vd1 * 2.0, 0.0, 1.0)
	return _px(slot, 0.78 + 0.24 * dome + 0.12 * lit + 0.05 * (_h(_vid, 9) - 0.5))


# Camouflage: three layers of organic blobs over the base.
static func _px_camo(u: float, v: float, _x: int, _y: int) -> int:
	var a := _fbm(u, v, 3, 4, 41)
	var b := _fbm(u, v, 3, 4, 57)
	var c := _fbm(u, v, 4, 3, 63)
	if c > 0.62:
		return _px(3)
	if a > 0.54:
		return _px(1)
	if b > 0.56:
		return _px(2)
	return _px(0)


# Knit: rows of V stitches, coloured by a sweater chart (snowflakes, diamonds, zigzags).
const KNIT_CHART := [
	"1111111111111111",
	"2121212121212121",
	"0000000000000000",
	"0000000000000000",
	"2002002000020000",
	"0202020000222000",
	"0022200002202200",
	"2222222022000220",
	"0022200002202200",
	"0202020000222000",
	"2002002000020000",
	"0000000000000000",
	"1000100010001000",
	"0101010101010101",
	"0010001000100010",
	"0000000000000000",
	"0002000000020000",
	"0000000000000000",
	"2121212121212121",
	"1111111111111111",
]

static func _px_knit(u: float, v: float, _x: int, _y: int) -> int:
	var cx := u * 16.0
	var cy := v * 20.0
	var i := floori(cx)
	var j := floori(cy)
	var fx := cx - i
	var fy := cy - j
	var slot := int(String(KNIT_CHART[j]).substr(i, 1))
	var side := -1.0 if fx < 0.5 else 1.0
	var lx := absf(fx - 0.5) * 2.0  # 0 at the V's middle, 1 at the cell edge
	# Each leg leans in from the top outer corner to the bottom middle.
	var d := absf(lx - (1.0 - fy) * 0.9) / 0.42
	if d > 1.0:
		return _px(slot, 0.58)
	return _px(slot, 1.06 - 0.38 * d * d + 0.04 * side * (fy - 0.5))


# Candy corn: three bands up the piece (v runs down it at scale 1).
static func _px_bands3(u: float, v: float, _x: int, _y: int) -> int:
	var w := v + 0.018 * sin(TAU * u * 3.0)
	var shade := 0.96 + 0.06 * sin(TAU * u)
	if w < 0.36:
		return _px(_aa(2, 1, clampf((w - 0.34) / 0.02, 0.0, 1.0)), shade + 0.04)
	if w < 0.66:
		return _px(_aa(1, 0, clampf((w - 0.64) / 0.02, 0.0, 1.0)), shade)
	return _px(0, shade - 0.04 * (w - 0.66))


# Cow print: ragged patches on short hair.
static func _px_cowhide(u: float, v: float, _x: int, _y: int) -> int:
	var wu := u + 0.08 * (_fbm(u, v, 4, 2, 3) - 0.5)
	var wv := v + 0.08 * (_fbm(u, v, 4, 2, 9) - 0.5)
	var f := _fbm(fposmod(wu, 1.0), fposmod(wv, 1.0), 3, 4, 71)
	var hair := 0.96 + 0.06 * (_vn(u * 2.0, v, 96, 5) - 0.5)
	if f > 0.53:
		return _px(1, hair)
	if f > 0.515:
		return _px(_code(0, 1, 2), hair)
	return _px(0, hair)


# Stained glass: jewel-coloured panes in dark lead, each pane streaked.
static func _px_glass(u: float, v: float, _x: int, _y: int) -> int:
	_voronoi(u, v, 4, 31, 0.9)
	var edge := _vd2 - _vd1
	if edge < 0.08:
		return _px(0, 0.9 + 0.3 * (1.0 if edge > 0.03 and edge < 0.05 else 0.0))
	var slot := 1 + int(_h(_vid, 2) * 5.0)
	var across := _voff.dot(Vector2(0.8, 0.6))
	var streak := 0.05 * sin(TAU * ((u + v) * 9.0 + _h(_vid, 5) * 3.0))
	return _px(slot, 0.9 + 0.22 * clampf(0.5 - across, 0.0, 1.0) + streak)


# Mossy stone: craggy grey with moss growing in patches and lichen rings.
static func _px_moss(u: float, v: float, _x: int, _y: int) -> int:
	var rock := 0.78 + 0.36 * _fbm(u, v, 4, 4, 2)
	var m := _fbm(u, v, 3, 4, 19)
	var cx := u * 10.0
	var cy := v * 10.0
	var ci := floori(cx)
	var cj := floori(cy)
	if _h(ci + 3, cj + 40) < 0.12:
		var dl := (Vector2(cx - ci, cy - cj) - Vector2(0.5, 0.5)).length()
		if absf(dl - 0.26) < 0.06:
			return _px(3, 1.0)
	if m > 0.54:
		var speck := _vn(u, v, 128, 4) > 0.7
		return _px(2 if speck else 1, 0.88 + 0.2 * (m - 0.54) * 4.0)
	if m > 0.52:
		return _px(_code(0, 1, 2), rock * 0.9)
	return _px(0, rock)


# Knotwork: three-strand plaits running across, each crossing alternating over and under.
static func _px_knot(u: float, v: float, _x: int, _y: int) -> int:
	var ly := (fposmod(v, 0.5) - 0.25) / 0.16
	var phase := TAU * u * 3.0
	var best := -9.0
	var bd := 9.0
	for k in 3:
		var a := phase + TAU * k / 3.0
		var d := absf(ly - 0.62 * sin(a))
		if d < 0.34:
			var depth := cos(a)
			if depth > best:
				best = depth
				bd = d
	if bd < 0.24:
		return _px(1, 1.12 - 0.5 * (bd / 0.24) * (bd / 0.24))
	if bd < 0.34:
		return _px(6)
	var border := absf(absf(ly) - 1.18)
	if border < 0.07:
		return _px(1, 0.95)
	return _px(0, 0.9 + 0.08 * _fbm(u, v, 8, 2, 6))


# Moon craters: regolith with dark seas and craters lit from the top left.
const CRATER_LAYERS := [[3, 0.36, 5], [6, 0.34, 9], [13, 0.3, 4]]
static var _craters: Array = []  # per layer: PackedFloat32Array of [x, y, r] per cell (r 0 = none)

static func _px_craters(u: float, v: float, _x: int, _y: int) -> int:
	if _craters.is_empty():
		for layer: Array in CRATER_LAYERS:
			var n: int = layer[0]
			var cells := PackedFloat32Array()
			cells.resize(n * n * 3)
			for z in n:
				for w in n:
					var r := 0.0 if _h(w + int(layer[2]) * 31, z) > 0.55 else float(layer[1]) * (0.55 + 0.45 * _h(w, z + 5))
					var i := (z * n + w) * 3
					cells[i] = 0.5 + (_h(w + 9, z) - 0.5) * (0.9 - 2.0 * r)
					cells[i + 1] = 0.5 + (_h(z + 4, w) - 0.5) * (0.9 - 2.0 * r)
					cells[i + 2] = r
			_craters.append(cells)
	var code := _code(0, 1, 2) if _fbm(u, v, 2, 3, 13) > 0.58 else 0
	for l in 3:
		var n: int = CRATER_LAYERS[l][0]
		var cx := u * n
		var cy := v * n
		var ci := floori(cx)
		var cj := floori(cy)
		var cells: PackedFloat32Array = _craters[l]
		var i := (posmod(cj, n) * n + posmod(ci, n)) * 3
		var r := cells[i + 2]
		if r <= 0.0:
			continue
		var ox := cx - ci - cells[i]
		var oy := cy - cj - cells[i + 1]
		var d := sqrt(ox * ox + oy * oy) / r
		if d < 1.22:
			var lit := (ox * LIGHT.x + oy * LIGHT.y) / maxf(d * r, 0.0001)
			if d < 1.0:
				return _px(code, 0.74 - 0.3 * lit * d)
			return _px(code, 1.0 + 0.2 * lit)
	return _px(code, 0.88 + 0.14 * _fbm(u, v, 8, 3, 7))


# Gingham: checks where crossing bands deepen the colour.
static func _px_gingham(u: float, v: float, x: int, y: int) -> int:
	var bu := fposmod(u * 4.0, 1.0) < 0.5
	var bv := fposmod(v * 4.0, 1.0) < 0.5
	var thread := 0.96 + (0.05 if (x + 2 * y) % 3 == 0 else 0.0)
	if bu and bv:
		return _px(1, thread)
	if bu or bv:
		return _px(_code(0, 1, 2), thread)
	return _px(0, thread)


# Cut-gem facets: flat facets in two tones with bright edges and the odd sparkle.
static func _px_facets(u: float, v: float, _x: int, _y: int) -> int:
	_voronoi(u, v, 5, 23, 1.0)
	var edge := _vd2 - _vd1
	if edge < 0.045:
		return _px(_code(0, 7, 2), 1.0)
	var hh := _h(_vid, 7)
	if hh > 0.93 and _vd1 < 0.12:
		return _px(7, 1.0)
	return _px(1 if _h(_vid, 3) < 0.35 else 0, 0.68 + 0.5 * hh)


# Marbled modelling clay: four colours folded through each other.
static func _px_swirl(u: float, v: float, _x: int, _y: int) -> int:
	var w1 := _fbm(u, v, 2, 4, 3)
	var w2 := _fbm(u, v, 3, 3, 8)
	var t := fposmod(u * 2.0 + v + 1.6 * w1 + 0.9 * w2, 1.0)
	var band := floori(t * 4.0)
	var f := t * 4.0 - band
	var slot: int = [0, 1, 2, 3][band]
	var next: int = [1, 2, 3, 0][band]
	return _px(_aa(slot, next, clampf((f - 0.92) / 0.08, 0.0, 1.0)), 0.96 + 0.05 * _vn(u, v, 32, 2))


# Groovy lamp: soft blobs rising through coloured liquid.
const BLOBS := [[0.12, 0.2, 0.055], [0.62, 0.1, 0.04], [0.4, 0.45, 0.065], [0.85, 0.55, 0.045], [0.2, 0.72, 0.05],
	[0.6, 0.8, 0.06], [0.95, 0.9, 0.035], [0.33, 0.06, 0.03], [0.75, 0.33, 0.03]]

static func _px_blobs(u: float, v: float, _x: int, _y: int) -> int:
	var field := 0.0
	for b: Array in BLOBS:
		var dx := fposmod(u - float(b[0]) + 0.5, 1.0) - 0.5
		var dy := (fposmod(v - float(b[1]) + 0.5, 1.0) - 0.5) * 0.72
		var r: float = b[2]
		field += r * r / maxf(dx * dx + dy * dy, 0.00001)
	if field > 2.6:
		return _px(_code(1, 7, 1), 1.0)
	if field > 1.0:
		return _px(1, 0.95 + 0.04 * field)
	return _px(0, 0.86 + 0.18 * (1.0 - v))


# Hazard stripes with scuffs.
static func _px_stripes(u: float, v: float, _x: int, _y: int) -> int:
	var t := fposmod((u + v) * 4.0, 1.0)
	# Signed distance into the slot-1 stripe (t below 0.5), in pixels across the stripes.
	var d := minf(t, 0.5 - t) if t < 0.5 else -minf(t - 0.5, 1.0 - t)
	var code := _aa(0, 1, clampf(0.5 + d * 256.0 / (4.0 * sqrt(2.0)), 0.0, 1.0))
	var n := _fbm(u, v, 16, 3, 9)
	return _px(code, (0.82 if n > 0.68 else 0.95) + 0.1 * (n - 0.5))


# Tiger stripes: tapering, forking dark stripes on warm fur.
static func _px_tiger(u: float, v: float, _x: int, _y: int) -> int:
	var t := u * 6.0 + 0.45 * sin(TAU * v) + 0.9 * _fbm(u, v, 3, 3, 17)
	var f := fposmod(t, 1.0)
	var width := 0.05 + 0.13 * clampf(_fbm(u, v, 4, 2, 5) * 1.6 - 0.35, 0.0, 1.0)
	var fur := 0.95 + 0.07 * (_vn(u, v, 128, 4) - 0.5)
	var d := absf(f - 0.5)
	if d < width:
		return _px(1, fur)
	if d < width + 0.012:
		return _px(_code(0, 1, 2), fur)
	return _px(0, fur + 0.05 * (1.0 - v))


# --- SVG patterns --------------------------------------------------------------------------------

static func _hex_of(c: Color) -> String:
	return "#" + c.to_html(false)


static func _draw_svg(pattern: String, cols: Array) -> Image:
	var c := PackedStringArray()
	for col: Color in cols:
		c.append(_hex_of(col))
	var body := ""
	if pattern in TILE or pattern in WorldPatterns.TILE:
		var fn := Callable(_owner(pattern), "_tile_" + pattern)
		var cells := {}
		body = "<defs><clipPath id=\"cell\"><rect x=\"0\" y=\"0\" width=\"128\" height=\"128\"/></clipPath></defs>"
		for at: Array in [[-64, 0, 0, 0], [64, 0, 1, 0], [192, 0, 0, 0], [-64, 128, 0, 1], [64, 128, 1, 1], [192, 128, 0, 1]]:
			var variant := "%d%d" % [at[2], at[3]]
			if not cells.has(variant):
				cells[variant] = fn.call(c, cols, at[2], at[3])
			body += "<g transform=\"translate(%d %d)\"><g clip-path=\"url(#cell)\">%s</g></g>" % [at[0], at[1], cells[variant]]
	else:
		body = Callable(_owner(pattern), "_svg_" + pattern).call(c, cols)
	var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"256\" height=\"256\" viewBox=\"0 0 256 256\">%s</svg>" % body
	var image := Image.new()
	if image.load_svg_from_string(svg, 1.0) != OK:
		push_error("LookPatterns: could not draw '%s'" % pattern)
		image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
		image.fill(cols[0])
	image.convert(Image.FORMAT_RGB8)
	return image


## A colour between two slot colours, as SVG hex.
static func _mix(cols: Array, a: int, b: int, t: float) -> String:
	return _hex_of((cols[a] as Color).lerp(cols[b], t))


## `body` (drawn around the origin) placed at (x, y), with wrapped copies where it crosses an edge
## of the 256 canvas, so the picture tiles.
static func _place(body: String, x: float, y: float, r: float, rot := 0.0, scale := 1.0) -> String:
	var out := ""
	for dx: float in [-256.0, 0.0, 256.0]:
		if x + dx + r < 0.0 or x + dx - r > 256.0:
			continue
		for dy: float in [-256.0, 0.0, 256.0]:
			if y + dy + r < 0.0 or y + dy - r > 256.0:
				continue
			out += "<g transform=\"translate(%s %s) rotate(%s) scale(%s)\">%s</g>" % [FxSprites.f(x + dx), FxSprites.f(y + dy), FxSprites.f(rot), FxSprites.f(scale), body]
	return out


## Jittered grid points over the canvas: [x, y, hash] for n × n cells.
static func _scatter(n: int, seed: int, jitter := 0.8) -> Array:
	var out: Array = []
	var cell := 256.0 / n
	for j in n:
		for i in n:
			var x := (i + 0.5 + (_h(i + seed, j) - 0.5) * jitter) * cell
			var y := (j + 0.5 + (_h(j + seed * 3 + 11, i) - 0.5) * jitter) * cell
			out.append([x, y, _h(i * 7 + seed, j * 13 + 5)])
	return out


# --- Tile motifs (one 128 × 128 cell; the tile itself spans about 8..120) ------------------------
# cx, cy: which of the texture's 2 × 2 cells this is, so neighbouring tiles can vary.

static func _ring(cxy: Vector2, r: float, color: String, width: float, ink := true) -> String:
	var s := ""
	if ink:
		s += "<circle cx=\"%s\" cy=\"%s\" r=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"%s\"/>" % [F.f(cxy.x), F.f(cxy.y), F.f(r), F.INK, F.f(width + 3.0)]
	return s + "<circle cx=\"%s\" cy=\"%s\" r=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"%s\"/>" % [F.f(cxy.x), F.f(cxy.y), F.f(r), color, F.f(width)]


static func _star(c: Vector2, r: float, inner: float, n: int, fill: String, stroke := 2.0, rot := -90.0) -> String:
	return F.path(F.poly(F.star_points(c, r, inner, n, rot)), fill, stroke)


static func _arc(c: Vector2, r: float, a0: float, a1: float) -> String:
	var p0 := c + Vector2(cos(deg_to_rad(a0)), sin(deg_to_rad(a0))) * r
	var p1 := c + Vector2(cos(deg_to_rad(a1)), sin(deg_to_rad(a1))) * r
	return "M%s %s A%s %s 0 %d 1 %s %s" % [F.f(p0.x), F.f(p0.y), F.f(r), F.f(r), 1 if a1 - a0 > 180.0 else 0, F.f(p1.x), F.f(p1.y)]


static func _polar(c: Vector2, r: float, deg: float) -> Vector2:
	return c + Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r


static func _seg(a: Vector2, b: Vector2) -> String:
	return "M%s %s L%s %s " % [F.f(a.x), F.f(a.y), F.f(b.x), F.f(b.y)]


# Capiz window: a 3 × 3 lattice of pearly shell panes in carved wood.
static func _tile_capiz(c: PackedStringArray, cols: Array, _cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[1])
	var pane := 30.0
	var bar := 6.0
	var x0 := 64.0 - 1.5 * pane - bar
	var hi := _mix(cols, 0, 7, 0.55)
	var carve := _mix(cols, 1, 7, 0.25)
	for k in 4:
		var at := x0 - bar * 0.5 + k * (pane + bar)
		s += F.line("M%s 6 V122" % F.f(at - 1.5), carve, 1.4) + F.line("M6 %s H122" % F.f(at - 1.5), carve, 1.4)
	for j in 3:
		for i in 3:
			var x := x0 + i * (pane + bar)
			var y := x0 + j * (pane + bar)
			s += F.rect(x, y, pane, pane, 2.0, c[0], 1.8)
			for k in 3:
				var r := 8.0 + k * 8.0
				s += F.line("M%s %s A%s %s 0 0 0 %s %s" % [F.f(x + 2.5), F.f(y + pane - r), F.f(r), F.f(r), F.f(x + r), F.f(y + pane - 2.5)], c[2], 1.2, "stroke-opacity=\"0.5\"")
			s += F.rect(x + 3.5, y + 3.5, pane * 0.42, pane * 0.18, 2.0, hi, 0.0, "fill-opacity=\"0.85\"")
	for j in 2:
		for i in 2:
			var at := Vector2(x0 + pane + bar * 0.5 + i * (pane + bar), x0 + pane + bar * 0.5 + j * (pane + bar))
			s += F.path(F.poly([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0)]), c[3], 1.4)
	return s


# Baldosa: a cement tile with a four-petal flower; the corner discs join their neighbours' into rings.
static func _tile_baldosa(c: PackedStringArray, _cols: Array, _cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for corner: Vector2 in [Vector2(8, 8), Vector2(120, 8), Vector2(8, 120), Vector2(120, 120)]:
		s += F.circle(corner, 36, c[2]) + F.circle(corner, 29, c[0]) + F.circle(corner, 22, c[1], 2.0) + F.circle(corner, 10, c[3], 1.6)
	s += F.line("M11 11 H117 V117 H11 Z", c[3], 2.5)
	for k in 8:
		s += F.circle(_polar(Vector2(64, 64), 41, 22.5 + k * 45.0), 3.2, c[2])
	for k in 4:
		s += F.ellipse(_polar(Vector2(64, 64), 27, 45.0 + k * 90.0), Vector2(5.5, 13), c[3], 1.6, 135.0 + k * 90.0)
	for k in 4:
		s += F.ellipse(_polar(Vector2(64, 64), 22, k * 90.0), Vector2(9.5, 19), c[1], 2.0, 90.0 + k * 90.0)
		s += F.ellipse(_polar(Vector2(64, 64), 24, k * 90.0), Vector2(3.5, 9), c[0], 0.0, 90.0 + k * 90.0)
	s += F.circle(Vector2(64, 64), 11, c[2], 2.0) + F.circle(Vector2(64, 64), 5, c[3])
	return s


# Jeepney side panel: swooping racing stripes, a big star and a sparkle, rivets in the corners.
static func _tile_jeepney(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var art := ""
	var stripes := [[c[1], 9.0], [c[2], 5.0], [c[3], 9.0]]
	for k in 3:
		var y := 80.0 + k * 13.0
		art += F.inked("M-6 %s C 40 %s, 76 %s, 134 %s" % [F.f(y), F.f(y), F.f(y + 2.0), F.f(y - 40.0)], stripes[k][0], stripes[k][1], 1.6)
	art += _star(Vector2(36, 38), 19, 0.45, 5, c[4], 2.6)
	art += _star(Vector2(36, 39), 7, 0.45, 5, c[7], 0.0)
	art += _star(Vector2(90, 30), 10, 0.3, 4, c[7], 1.8, 0.0)
	art += _star(Vector2(106, 50), 5, 0.3, 4, c[2], 1.2, 0.0)
	if (cx + cy) % 2 == 1:
		art = "<g transform=\"translate(128 0) scale(-1 1)\">%s</g>" % art
	s += art
	for p: Vector2 in [Vector2(15, 15), Vector2(113, 15), Vector2(15, 113), Vector2(113, 113)]:
		s += F.circle(p, 3.2, c[5], 1.2)
	return s


# Parol: a star lantern in a ring, with two tassel tails, glowing against the night.
static func _tile_parol(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for p: Vector2 in [Vector2(18, 20), Vector2(106, 16), Vector2(112, 98), Vector2(20, 104), Vector2(100, 70), Vector2(28, 62)]:
		s += F.circle(p, 1.5, c[7], 0.0, "fill-opacity=\"0.85\"")
	var even := (cx + cy) % 2 == 0
	var star := c[1] if even else c[4]
	var ring := c[2] if even else c[5]
	s += F.inked("M56 86 C 50 98, 62 106, 52 118", c[3], 3.2, 1.4) + F.inked("M72 86 C 78 98, 66 106, 76 118", c[3], 3.2, 1.4)
	s += F.circle(Vector2(52, 119), 4.2, c[3], 1.4) + F.circle(Vector2(76, 119), 4.2, c[3], 1.4)
	s += _ring(Vector2(64, 56), 34, ring, 4.5)
	var spokes := ""
	for k in 5:
		spokes += _seg(_polar(Vector2(64, 56), 22, -54.0 + k * 72.0), _polar(Vector2(64, 56), 31, -54.0 + k * 72.0))
	s += F.line(spokes, ring, 2.0)
	s += _star(Vector2(64, 56), 31, 0.42, 5, star, 3.0)
	s += _star(Vector2(64, 57), 14, 0.45, 5, ring, 1.5)
	s += F.circle(Vector2(64, 57), 4.5, c[7])
	return s


# Fireworks: a burst of streaks and sparks per tile, in four colours across the board.
static func _tile_burst(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for p: Vector2 in [Vector2(14, 18), Vector2(110, 22), Vector2(116, 110), Vector2(18, 112), Vector2(64, 120)]:
		s += F.circle(p, 1.4, c[7], 0.0, "fill-opacity=\"0.8\"")
	var col: String = [c[1], c[2], c[3], c[4]][cx + 2 * cy]
	var at := Vector2(64, 58)
	var rays := ""
	for k in 12:
		var a := k * 30.0 + 7.0 * cy
		rays += _seg(_polar(at, 13, a), _polar(at, 37, a))
		s += F.circle(_polar(at, 45, a), 3.6, col)
		s += F.circle(_polar(at, 25, a + 15.0), 2.2, c[7])
	s += F.line(rays, col, 3.6)
	s += F.circle(at, 7, c[7])
	for k in 6:
		s += F.circle(Vector2(44 + k * 8, 100 + (k % 2) * 8), 1.8, col, 0.0, "fill-opacity=\"0.8\"")
	return s


# Chocolate box: a truffle in a fluted paper cup, dark and milk in turn, with a zigzag drizzle.
static func _tile_truffle(c: PackedStringArray, cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for k in 18:
		s += F.circle(_polar(Vector2(64, 64), 46, k * 20.0), 8.5, c[3], 1.5)
	s += F.circle(Vector2(64, 64), 46, c[3])
	var pleats := ""
	for k in 18:
		pleats += _seg(_polar(Vector2(64, 64), 38, k * 20.0 + 10.0), _polar(Vector2(64, 64), 52, k * 20.0 + 10.0))
	s += F.line(pleats, _mix(cols, 3, 6, 0.35), 1.4)
	var choc := c[1] if (cx + cy) % 2 == 0 else c[4]
	s += F.circle(Vector2(64, 64), 36, choc, 2.6)
	s += F.ellipse(Vector2(51, 50), Vector2(12, 6), c[7], 0.0, -32.0, "fill-opacity=\"0.3\"")
	s += F.line("M37 60 L47 47 L57 64 L67 47 L77 64 L87 49 L93 58", c[2], 4.6)
	return s


# Lucky coin: a gold coin with a square hole on red lacquer, sparkles in the corners.
static func _tile_coin(c: PackedStringArray, _cols: Array, _cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for p: Vector2 in [Vector2(16, 16), Vector2(112, 16), Vector2(16, 112), Vector2(112, 112)]:
		s += _star(p, 7, 0.3, 4, c[2], 1.2, 0.0)
	s += F.circle(Vector2(64, 64), 45, c[1], 3.0)
	s += _ring(Vector2(64, 64), 36, c[2], 3.0, false)
	s += F.line(_arc(Vector2(64, 64), 40, 190.0, 260.0), c[7], 3.0, "stroke-opacity=\"0.55\"")
	for k in 4:
		var p := _polar(Vector2(64, 64), 26, k * 90.0 - 90.0)
		s += F.rect(p.x - 5.5, p.y - 5.5, 11, 11, 2.5, c[2], 1.5)
	s += F.rect(46, 46, 36, 36, 3, "none", 0.0, "stroke=\"%s\" stroke-width=\"2.5\"" % c[2])
	s += F.rect(51, 51, 26, 26, 2, c[0], 2.5)
	return s


# Banderitas: two strings of little triangle flags across each tile.
static func _tile_banderitas(c: PackedStringArray, _cols: Array, cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var flags := [c[1], c[2], c[3], c[4]]
	for row in 2:
		var y0 := 20.0 + row * 50.0
		var sag := 11.0
		var ts := [0.14, 0.38, 0.62, 0.86] if row == 0 else [0.02, 0.26, 0.5, 0.74, 0.98]
		for i in ts.size():
			var t: float = ts[i]
			var x := (1.0 - t) * (1.0 - t) * -4.0 + 2.0 * t * (1.0 - t) * 64.0 + t * t * 132.0
			var y := y0 + 2.0 * t * (1.0 - t) * sag * 2.0
			var col: String = flags[(i + cx * 2 + row * 3) % 4]
			s += F.path(F.poly([Vector2(x - 12, y - 1), Vector2(x + 12, y - 1), Vector2(x, y + 26)]), col, 2.0)
			s += F.path(F.poly([Vector2(x - 6, y + 2), Vector2(x + 6, y + 2), Vector2(x, y + 10)]), c[7], 0.0, "fill-opacity=\"0.4\"")
		s += F.line("M-4 %s Q 64 %s 132 %s" % [F.f(y0), F.f(y0 + sag * 2.0), F.f(y0)], F.INK, 2.2)
	return s


# Rose window: petals, a ring of panes and a gold centre in dark lead, set in stone.
static func _tile_rose(c: PackedStringArray, _cols: Array, _cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for corner: Vector2 in [Vector2(16, 16), Vector2(112, 16), Vector2(16, 112), Vector2(112, 112)]:
		for k in 4:
			s += F.circle(_polar(corner, 4.5, k * 90.0 + 45.0), 4.0, c[5], 1.4)
		s += F.circle(corner, 2.5, c[4], 1.0)
	var o := Vector2(64, 64)
	s += F.circle(o, 54, c[6])
	for k in 12:
		var a0 := k * 30.0 + 1.5
		var a1 := k * 30.0 + 28.5
		var p0 := _polar(o, 49, a0)
		var p1 := _polar(o, 49, a1)
		var p2 := _polar(o, 38, a1)
		var p3 := _polar(o, 38, a0)
		s += F.path("M%s %s A49 49 0 0 1 %s %s L%s %s A38 38 0 0 0 %s %s Z" % [F.f(p0.x), F.f(p0.y), F.f(p1.x), F.f(p1.y), F.f(p2.x), F.f(p2.y), F.f(p3.x), F.f(p3.y)],
			c[2] if k % 2 == 0 else c[3], 0.0)
	for k in 8:
		s += F.ellipse(_polar(o, 23, k * 45.0), Vector2(8.5, 14), c[1], 0.0, k * 45.0 + 90.0)
		s += F.circle(_polar(o, 33.5, k * 45.0 + 22.5), 3.4, c[5])
	s += F.circle(o, 12, c[4]) + F.circle(o, 4.5, c[7])
	return s


# Piano keys: four white keys a tile, with black keys in twos and threes.
static func _tile_piano(c: PackedStringArray, cols: Array, cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(0, 0, 128, 9, 0, c[3])
	s += F.rect(0, 110, 128, 18, 0, _mix(cols, 0, 6, 0.12))
	for k in 4:
		s += F.rect(12 + k * 28, 84, 20, 22, 3, c[7], 0.0, "fill-opacity=\"0.35\"")
	var seams := ""
	for k in range(1, 4):
		seams += "M%d 0 V128 " % (8 + k * 28)
	s += F.line(seams, F.INK, 1.6)
	var blacks := [1, 2] if cx == 0 else [1, 2, 3]
	for b: int in blacks:
		var x := 8.0 + b * 28.0
		s += F.rect(x - 9, -4, 18, 74, 3, c[1], 1.8)
		s += F.rect(x - 6, 2, 4, 60, 2, c[2])
	return s


# Comic burst: rays from the middle, a spiky burst and a "!" or a star in it.
static func _tile_sunburst(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var o := Vector2(64, 64)
	for k in 8:
		s += F.path(F.poly([o, _polar(o, 110, k * 45.0 - 11.0), _polar(o, 110, k * 45.0 + 11.0)]), c[1], 0.0)
	for k in 10:
		s += F.circle(_polar(o, 50, k * 36.0 + 18.0), 3.0, c[1], 0.0, "fill-opacity=\"0.6\"")
	s += _star(o, 38, 0.68, 12, c[2], 3.0)
	s += _star(o, 25, 0.72, 12, c[3], 0.0)
	if (cx + cy) % 2 == 0:
		s += F.rect(58.5, 44, 11, 23, 4, F.INK) + F.circle(Vector2(64, 76), 5.8, F.INK)
	else:
		s += _star(o, 13, 0.45, 5, c[7], 2.2)
	return s


static func _gear(o: Vector2, body: float, tooth: float, teeth: int) -> String:
	var pts: Array = []
	var step := 360.0 / teeth
	for k in teeth:
		var a := k * step
		pts.append(_polar(o, body, a - step * 0.5 + 1.0))
		pts.append(_polar(o, body, a - step * 0.28))
		pts.append(_polar(o, tooth, a - step * 0.18))
		pts.append(_polar(o, tooth, a + step * 0.18))
		pts.append(_polar(o, body, a + step * 0.28))
	return F.poly(pts)


# Clockwork: a big brass gear with spoke holes, a copper gear in the corner, rivets.
static func _tile_gears(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for p: Vector2 in [Vector2(15, 15), Vector2(113, 15), Vector2(113, 113)]:
		s += F.circle(p, 3.6, c[3], 1.2) + F.circle(p + Vector2(-1, -1), 1.2, c[7])
	var small := Vector2(22, 108)
	s += F.path(_gear(small, 17, 24, 8), c[3], 2.0) + F.circle(small, 6, c[0], 1.6)
	var o := Vector2(70, 58)
	var turn := 15.0 * ((cx + cy) % 2)
	s += "<g transform=\"rotate(%s %s %s)\">" % [F.f(turn), F.f(o.x), F.f(o.y)]
	s += F.path(_gear(o, 36, 46, 12), c[1], 2.6)
	s += _ring(o, 28, c[2], 3.0, false)
	for k in 5:
		s += F.circle(_polar(o, 17, k * 72.0 - 90.0), 6.5, c[0], 2.0)
	s += F.circle(o, 8.5, c[2], 2.0) + F.circle(o, 3.5, c[0])
	s += "</g>"
	s += F.line(_arc(o, 32, 200.0, 250.0), c[7], 2.5, "stroke-opacity=\"0.4\"")
	return s


# Toy bricks: a plastic brick with 2 × 2 studs, each with its shadow and shine.
static func _tile_studs(c: PackedStringArray, cols: Array, _cx: int, _cy: int) -> String:
	var dark := _hex_of((cols[0] as Color).darkened(0.2))
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(11, 11, 106, 106, 10, "none", 0.0, "stroke=\"%s\" stroke-width=\"3\"" % dark)
	for p: Vector2 in [Vector2(40, 40), Vector2(88, 40), Vector2(40, 88), Vector2(88, 88)]:
		s += F.ellipse(p + Vector2(5, 6), Vector2(17, 15), F.INK, 0.0, 0.0, "fill-opacity=\"0.22\"")
		s += F.circle(p + Vector2(0, 2.5), 16, dark, 2.0)
		s += F.circle(p + Vector2(0, -0.5), 13.5, c[0])
		s += F.line(_arc(p + Vector2(0, -0.5), 9.5, 195.0, 255.0), c[7], 3.0, "stroke-opacity=\"0.6\"")
	return s


# Snowflake: one six-armed flake per tile, inked, with a crystal centre.
static func _tile_snowflake(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for p: Vector2 in [Vector2(16, 20), Vector2(110, 18), Vector2(114, 104), Vector2(18, 110)]:
		s += _star(p, 4, 0.3, 4, c[7], 0.0, 0.0)
	var o := Vector2(64, 64)
	var turn := 30.0 * ((cx + cy) % 2)
	var lines := ""
	for k in 6:
		var a := k * 60.0 - 90.0 + turn
		lines += _seg(o, _polar(o, 44, a))
		for b: Array in [[19.0, 13.0], [32.0, 9.0]]:
			var root := _polar(o, b[0], a)
			for side: float in [-50.0, 50.0]:
				lines += _seg(root, _polar(root, b[1], a + side))
	s += F.line(lines, F.INK, 8.0) + F.line(lines, c[1], 4.6)
	for k in 6:
		s += F.circle(_polar(o, 46, k * 60.0 - 90.0 + turn), 4.0, c[1], 1.5)
	var hexa: Array = []
	for k in 6:
		hexa.append(_polar(o, 10, k * 60.0 + turn))
	s += F.path(F.poly(hexa), c[2], 2.0)
	return s


# Spider web: spokes and sagging rings; a spider waits on one tile in four, dew on the rest.
static func _tile_web(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var o := Vector2(64, 64)
	var d := ""
	for k in 8:
		d += _seg(o, _polar(o, 90, k * 45.0 + 22.5))
	for r: float in [11.0, 21.0, 32.0, 44.0, 57.0]:
		for k in 8:
			var a0 := k * 45.0 + 22.5
			var p0 := _polar(o, r, a0)
			var p1 := _polar(o, r, a0 + 45.0)
			var mid := _polar(o, r * 0.84, a0 + 22.5)
			d += "M%s %s Q%s %s %s %s " % [F.f(p0.x), F.f(p0.y), F.f(mid.x), F.f(mid.y), F.f(p1.x), F.f(p1.y)]
	s += F.line(d, c[1], 1.7)
	if cx == 0 and cy == 0:
		var at := Vector2(86, 88)
		s += F.line("M86 40 V80", c[1], 1.4)
		var legs := ""
		for side: float in [-1.0, 1.0]:
			for k in 4:
				var y := at.y - 4.0 + k * 3.5
				legs += "M%s %s q%s %s %s %s " % [F.f(at.x), F.f(y), F.f(side * 7.0), F.f(-6.0 + k * 2.0), F.f(side * 12.0), F.f(-1.0 + k * 3.0)]
		s += F.line(legs, F.INK, 2.2)
		s += F.ellipse(at + Vector2(0, 3), Vector2(6.5, 8), F.INK) + F.circle(at + Vector2(0, -6), 4.5, F.INK)
		s += F.circle(at + Vector2(-1.8, -7), 1.3, c[2]) + F.circle(at + Vector2(1.8, -7), 1.3, c[2])
	else:
		for k in 5:
			s += F.circle(_polar(o, [21.0, 32.0, 44.0, 32.0, 11.0][k], k * 73.0 + 22.5), 2.3, c[7], 0.0, "fill-opacity=\"0.9\"")
	return s


# Gift wrap: a ribbon crossing each tile with a bow, on dotted paper; ribbons alternate colour.
static func _tile_giftwrap(c: PackedStringArray, cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for j in 8:
		for i in 8:
			if (i + j) % 2 == 0:
				s += F.circle(Vector2(8 + i * 16, 8 + j * 16), 2.6, c[2])
			else:
				s += _star(Vector2(8 + i * 16, 8 + j * 16), 3.4, 0.45, 5, c[4], 0.0)
	var even := (cx + cy) % 2 == 0
	var ribbon := c[1] if even else c[3]
	var deep := _mix(cols, 1 if even else 3, 6, 0.3)
	s += F.rect(-4, 55, 136, 18, 0, ribbon, 2.0) + F.rect(55, -4, 18, 136, 0, ribbon, 2.0)
	s += F.line("M-4 64 H132 M64 -4 V132", c[7], 1.6, "stroke-opacity=\"0.55\" stroke-dasharray=\"5 4\"")
	s += F.path(F.poly([Vector2(60, 64), Vector2(48, 92), Vector2(56, 90), Vector2(60, 96)]), ribbon, 2.0)
	s += F.path(F.poly([Vector2(68, 64), Vector2(80, 92), Vector2(72, 90), Vector2(68, 96)]), ribbon, 2.0)
	s += F.ellipse(Vector2(47, 54), Vector2(17, 10), ribbon, 2.4, -25.0) + F.ellipse(Vector2(81, 54), Vector2(17, 10), ribbon, 2.4, 25.0)
	s += F.ellipse(Vector2(48, 55), Vector2(8, 4), deep, 0.0, -25.0) + F.ellipse(Vector2(80, 55), Vector2(8, 4), deep, 0.0, 25.0)
	s += F.circle(Vector2(64, 60), 8, ribbon, 2.4)
	return s


# Patchwork quilt: a pinwheel block, stitched, the blades changing fabric tile to tile.
static func _tile_quilt(c: PackedStringArray, cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for j in 14:
		for i in 14:
			if (i + j) % 2 == 0:
				s += F.circle(Vector2(6 + i * 9, 6 + j * 9), 1.3, c[2], 0.0, "fill-opacity=\"0.7\"")
	var blade: String = [c[1], c[3], c[4], c[5]][cx + 2 * cy]
	var blades := [[Vector2(8, 8), Vector2(64, 8), Vector2(64, 64)], [Vector2(120, 8), Vector2(120, 64), Vector2(64, 64)],
		[Vector2(120, 120), Vector2(64, 120), Vector2(64, 64)], [Vector2(8, 120), Vector2(8, 64), Vector2(64, 64)]]
	for b: Array in blades:
		s += F.path(F.poly(b), blade, 0.0)
	for b: Array in blades:
		var m: Vector2 = ((b[0] as Vector2) + (b[1] as Vector2) + (b[2] as Vector2)) / 3.0
		s += F.circle(m, 2.2, c[7], 0.0, "fill-opacity=\"0.45\"") + F.circle(m + Vector2(8, 4), 1.6, c[7], 0.0, "fill-opacity=\"0.45\"")
	s += F.line("M64 8 V120 M8 64 H120 M8 8 L64 64 M120 8 L64 64 M120 120 L64 64 M8 120 L64 64 M12 12 H116 V116 H12 Z", _mix(cols, 0, 6, 0.4), 1.2)
	s += F.line("M64 12 V116 M12 64 H116 M16 16 H112 V112 H16 Z", c[7], 1.4, "stroke-dasharray=\"4 3\"")
	return s


# Kalayaan sun: eight long rays with short ones between, and three little stars on every other tile.
static func _tile_sun8(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var o := Vector2(64, 64)
	for k in 8:
		var a := k * 45.0 - 90.0
		s += F.path(F.poly([_polar(o, 21, a - 9.0), _polar(o, 54, a), _polar(o, 21, a + 9.0)]), c[1], 1.8)
		for side: float in [-14.0, 14.0]:
			s += F.path(F.poly([_polar(o, 22, a + side - 3.5), _polar(o, 42, a + side), _polar(o, 22, a + side + 3.5)]), c[1], 1.4)
	s += F.circle(o, 22, c[1], 2.6) + F.circle(o, 15, c[2])
	if (cx + cy) % 2 == 0:
		for p: Vector2 in [Vector2(17, 17), Vector2(111, 17), Vector2(17, 111)]:
			s += _star(p, 8, 0.42, 5, c[3], 1.5)
	return s


# Greek key: a running meander round the tile's edge and a rosette in the middle.
static func _tile_meander(c: PackedStringArray, _cols: Array, _cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var g := 3.0
	var band := ""
	var x := 13.0
	while x < 112.0:
		band += "M%s 30 V15 H%s V24 H%s V21 " % [F.f(x), F.f(x + 4 * g), F.f(x + 2 * g)]
		x += 6 * g
	band += "M13 30 H115 M11 12 H117"
	for k in 4:
		s += "<g transform=\"rotate(%d 64 64)\"><path d=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"2.6\" stroke-linecap=\"square\"/></g>" % [k * 90, band, c[1]]
	for corner: Vector2 in [Vector2(14, 14), Vector2(114, 14), Vector2(14, 114), Vector2(114, 114)]:
		s += F.rect(corner.x - 4, corner.y - 4, 8, 8, 1, c[1])
	var o := Vector2(64, 64)
	for k in 8:
		s += F.ellipse(_polar(o, 15, k * 45.0), Vector2(4.5, 10), c[1], 0.0, k * 45.0 + 90.0)
	s += F.circle(o, 6, c[0]) + _ring(o, 6, c[1], 2.0, false)
	s += _ring(o, 28, c[1], 2.0, false)
	return s


# Lace doily: a scalloped lace circle with cut-outs, a heart or a flower in the middle.
static func _tile_doily(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var o := Vector2(64, 64)
	for k in 20:
		s += F.circle(_polar(o, 50, k * 18.0), 8.2, c[1])
	s += F.circle(o, 51, c[1])
	for k in 20:
		s += F.circle(_polar(o, 53, k * 18.0), 2.0, c[0])
	for k in 16:
		s += F.circle(_polar(o, 42, k * 22.5), 3.2, c[0])
	for k in 8:
		s += F.ellipse(_polar(o, 27, k * 45.0), Vector2(4.5, 10), c[0], 0.0, k * 45.0 + 90.0)
	s += _ring(o, 16, c[0], 2.0, false)
	if (cx + cy) % 2 == 0:
		s += F.path("M64 74 C 46 62, 50 48, 58 50 C 61 51, 63 53, 64 56 C 65 53, 67 51, 70 50 C 78 48, 82 62, 64 74 Z", c[2], 1.6)
	else:
		for k in 5:
			s += F.circle(_polar(o, 5.5, k * 72.0 - 90.0), 4.0, c[2], 1.2)
		s += F.circle(o, 3, c[3])
	return s


# --- Scatters (all over, 256 × 256, wrapped at the edges) ----------------------------------------

## Outlined blob: every part inked first (a thick ink rim), then every part filled, so overlapping
## circles read as one shape with one outline.
static func _blob(parts: Array, fill: String, rim := 3.0) -> String:
	var ink := ""
	var body := ""
	for b: Array in parts:
		ink += F.circle(Vector2(b[0], b[1]), b[2], F.INK, 0.0, "stroke=\"%s\" stroke-width=\"%s\"" % [F.INK, F.f(rim)])
		body += F.circle(Vector2(b[0], b[1]), b[2], fill)
	return ink + body


# Arcade carpet: neon squiggles, triangles, rings and bolts on dark carpet.
static func _svg_carpet(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(16, 5, 0.9):
		s += _place(F.circle(Vector2.ZERO, 1.3, c[7], 0.0, "fill-opacity=\"0.7\""), p[0], p[1], 3)
	var i := 0
	for p: Array in _scatter(6, 11, 0.85):
		var col := c[1 + i % 4]
		var art := ""
		match int(float(p[2]) * 5.0):
			0:
				art = F.line("M-15 0 C -8 -10, -2 10, 5 0 S 15 -10, 19 0", col, 3.4)
			1:
				art = F.line(F.poly([Vector2(0, -11), Vector2(10, 7), Vector2(-10, 7)]), col, 3.4)
			2:
				art = "<circle cx=\"0\" cy=\"0\" r=\"9\" fill=\"none\" stroke=\"%s\" stroke-width=\"3.4\"/>" % col
			3:
				art = F.line("M-11 -7 L1 -2 L-4 3 L11 8", col, 3.4)
			_:
				art = F.circle(Vector2(-6, 0), 3.0, col) + F.circle(Vector2(3, -4), 2.4, col) + F.circle(Vector2(5, 5), 2.0, col)
		s += _place(art, p[0], p[1], 22, float(p[2]) * 360.0)
		i += 1
	return s


# Ooze lab: white lab tiles splattered with glowing ooze that drips.
static func _svg_splat(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var grid := ""
	for k in 9:
		grid += "M%d -2 V258 M-2 %d H258 " % [k * 32, k * 32]
	s += F.line(grid, c[2], 2.2)
	var n := 0
	for p: Array in _scatter(3, 7, 0.7):
		n += 1
		if float(p[2]) > 0.8:
			continue
		var parts: Array = [[0.0, 0.0, 15.0 + 6.0 * float(p[2])]]
		for k in 7:
			var a := k * 51.0 + float(p[2]) * 90.0
			var dist := 13.0 + 8.0 * _h(k, n)
			parts.append([cos(deg_to_rad(a)) * dist, sin(deg_to_rad(a)) * dist, 5.0 + 4.0 * _h(k + 5, n)])
		for k in 5:
			var a := k * 71.0 + 20.0
			parts.append([cos(deg_to_rad(a)) * 32.0, sin(deg_to_rad(a)) * 30.0, 2.0 + 1.5 * _h(k, n + 9)])
		var drips := ""
		for k in 2:
			var x := -8.0 + k * 14.0
			drips += F.rect(x - 4, 6, 8, 22 + k * 8, 4, F.INK, 0.0, "stroke=\"%s\" stroke-width=\"3\"" % F.INK)
		var fills := ""
		for k in 2:
			var x := -8.0 + k * 14.0
			fills += F.rect(x - 4, 6, 8, 22 + k * 8, 4, c[1]) + F.circle(Vector2(x, 28 + k * 8), 5.0, c[1])
		var art := drips + _blob(parts, c[1]) + fills
		art += F.ellipse(Vector2(-6, -7), Vector2(5, 3), c[7], 0.0, -30.0, "fill-opacity=\"0.55\"")
		s += _place(art, p[0], p[1], 48)
	return s


# Cloud nine: puffy toon clouds on a sky.
static func _svg_clouds(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var puffs := [[-20.0, 5.0, 12.0], [-7.0, -6.0, 16.0], [10.0, -4.0, 14.0], [23.0, 6.0, 10.0]]
	for p: Array in _scatter(3, 19, 0.6):
		var size := 0.8 + 0.5 * float(p[2])
		var art := _blob(puffs + [[-14.0, 10.0, 8.0], [0.0, 10.0, 8.0], [14.0, 10.0, 8.0]], c[2], 3.5)
		for b: Array in puffs:
			art += F.circle(Vector2(b[0] - 1.5, b[1] - 3.0), b[2] * 0.86, c[1])
		s += _place(art, p[0], p[1], 40 * size, 0.0, size)
	for p: Array in _scatter(4, 23, 0.9):
		if float(p[2]) < 0.4:
			s += _place(_star(Vector2.ZERO, 4, 0.3, 4, c[7], 0.0, 0.0), p[0], p[1], 6)
	return s


# Blossoms: five-petal flowers with notched petals and drifting single petals.
static func _svg_blossoms(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var petal := "M0 0 C -9 -6, -10 -18, -4 -21 L 0 -17 L 4 -21 C 10 -18, 9 -6, 0 0 Z"
	var flower := ""
	for k in 5:
		flower += "<path d=\"%s\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.6\" stroke-linejoin=\"round\" transform=\"rotate(%d)\"/>" % [petal, c[1], F.INK, k * 72]
	flower += F.circle(Vector2.ZERO, 5, c[2], 1.4)
	for k in 5:
		flower += F.circle(_polar(Vector2.ZERO, 8, k * 72.0 + 36.0), 1.6, c[3])
	for p: Array in _scatter(4, 29, 0.75):
		s += _place(flower, p[0], p[1], 26, float(p[2]) * 72.0, 0.75 + 0.45 * float(p[2]))
	var single := "<path d=\"%s\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.4\"/>" % [petal, c[1], F.INK]
	for p: Array in _scatter(5, 31, 0.9):
		if float(p[2]) < 0.6:
			s += _place(single, p[0], p[1], 16, float(p[2]) * 600.0, 0.55)
	return s


# Aurora: curtains of light over a starry night.
static func _svg_aurora(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(9, 3, 0.95):
		s += _place(F.circle(Vector2.ZERO, 0.8 + float(p[2]) * 1.0, c[7], 0.0, "fill-opacity=\"0.85\""), p[0], p[1], 3)
	var defs := "<defs>"
	var bands := ""
	for k in 3:
		var col: String = [c[1], c[2], c[3]][k]
		defs += "<linearGradient id=\"aur%d\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"1\"><stop offset=\"0\" stop-color=\"%s\" stop-opacity=\"0\"/><stop offset=\"0.7\" stop-color=\"%s\" stop-opacity=\"0.85\"/><stop offset=\"1\" stop-color=\"%s\" stop-opacity=\"1\"/></linearGradient>" % [k, col, col, col]
		var base := 70.0 + k * 70.0
		var freq: float = [1.0, 2.0, 1.0][k]
		var top := ""
		var bottom := ""
		var x := -16.0
		while x <= 272.0:
			var yb := base + 14.0 * sin(TAU * freq * x / 256.0 + k * 1.7)
			var height := 40.0 + 14.0 * sin(TAU * 2.0 * x / 256.0 + k)
			top += ("M" if x == -16.0 else " L") + "%s %s" % [F.f(x), F.f(yb - height)]
			bottom = " L%s %s" % [F.f(x), F.f(yb)] + bottom
			x += 8.0
		bands += "<path d=\"%s%s Z\" fill=\"url(#aur%d)\"/>" % [top, bottom, k]
		var streaks := ""
		x = 4.0
		while x < 256.0:
			var yb := base + 14.0 * sin(TAU * freq * x / 256.0 + k * 1.7)
			streaks += "M%s %s v-%s " % [F.f(x), F.f(yb), F.f(18.0 + 14.0 * _h(int(x), k))]
			x += 8.0
		bands += F.line(streaks, c[7], 1.6, "stroke-opacity=\"0.35\"")
	return s + defs + "</defs>" + bands


# Graffiti: a wall tagged with chunky bubble letters, a spray arrow, doodled stars and drips.
static func _svg_graffiti(c: PackedStringArray, cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var mortar := ""
	for row in 8:
		var y := row * 32
		mortar += "M-2 %d H258 " % y
		var off := 0 if row % 2 == 0 else 32
		for k in 5:
			mortar += "M%d %d V%d " % [off + k * 64, y, y + 32]
	s += F.line(mortar, c[2], 2.5)
	var shade := _mix(cols, 1, 6, 0.35)
	var letters := ""
	var ink := ""
	var drips := ""
	for k in 3:
		var x := -34.0 + k * 24.0
		var tilt := -9.0 if k % 2 == 0 else 8.0
		var r := "<rect x=\"-12\" y=\"-17\" width=\"24\" height=\"34\" rx=\"10\" transform=\"translate(%s 0) rotate(%s)\"" % [F.f(x), F.f(tilt)]
		ink += r + " fill=\"%s\" stroke=\"%s\" stroke-width=\"7\"/>" % [F.INK, F.INK]
		letters += r + " fill=\"%s\"/>" % c[1]
		letters += "<rect x=\"-4\" y=\"-9\" width=\"8\" height=\"%s\" rx=\"4\" fill=\"%s\" transform=\"translate(%s 0) rotate(%s)\"/>" % [F.f(10.0 if k == 1 else 18.0), shade, F.f(x), F.f(tilt)]
		letters += F.line("M%s -12 q -6 4 -6 12" % F.f(x - 3.0), c[7], 2.6, "stroke-opacity=\"0.85\"")
		drips += F.inked("M%s 14 V%s" % [F.f(x + 2.0), F.f(24.0 + 12.0 * _h(k, 4))], c[1], 4.0, 1.5)
	var tag := "<g transform=\"translate(4 5)\" opacity=\"0.35\">%s</g>" % ink.replace(F.INK, "#000000")
	tag += drips + ink + letters
	tag += _star(Vector2(34, -16), 8, 0.45, 5, c[4], 2.0)
	for p: Array in _scatter(2, 13, 0.5):
		s += _place(tag, p[0], p[1], 60, -6.0 + float(p[2]) * 12.0)
	var arrow := "M-34 10 C -20 -16, 6 18, 22 -6"
	var head := F.poly([Vector2(16, -16), Vector2(34, -12), Vector2(24, 4)])
	var arrow_art := F.inked(arrow, c[3], 7.0, 2.0) + F.path(head, c[3], 2.0)
	for p: Array in _scatter(2, 29, 0.6):
		s += _place(arrow_art, fposmod(p[0] + 64.0, 256.0), fposmod(p[1] + 64.0, 256.0), 40, float(p[2]) * 60.0 - 30.0)
	for p: Array in _scatter(10, 41, 0.95):
		s += _place(F.circle(Vector2.ZERO, 1.0 + 1.5 * float(p[2]), c[1 + int(float(p[2]) * 4.0)]), p[0], p[1], 4)
	return s


# Halo-halo: shaved ice with ube, red beans, leche flan, jelly cubes and nata.
static func _svg_halo(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(12, 5, 0.95):
		s += _place(F.circle(Vector2.ZERO, 1.0 + 1.6 * float(p[2]), c[7], 0.0, "fill-opacity=\"0.75\""), p[0], p[1], 4)
	var bits := [
		F.rect(-8, -8, 16, 16, 3.5, c[1], 1.6) + F.rect(-5, -5, 6, 4, 2, c[7], 0.0, "fill-opacity=\"0.35\""),
		F.ellipse(Vector2.ZERO, Vector2(6, 4.5), c[2], 1.3) + F.circle(Vector2(-2, -1.5), 1.3, c[7], 0.0, "fill-opacity=\"0.6\""),
		F.rect(-11, -6, 22, 12, 3, c[3], 1.6) + F.rect(-11, -6, 22, 4.5, 2, c[5], 0.0),
		F.rect(-6, -6, 12, 12, 2.5, c[4], 1.4),
		F.rect(-6, -6, 12, 12, 2.5, c[7], 1.2, "fill-opacity=\"0.75\""),
		F.ellipse(Vector2.ZERO, Vector2(6, 4.5), c[2], 1.3) + F.ellipse(Vector2(9, 5), Vector2(5.5, 4), c[2], 1.3),
	]
	for p: Array in _scatter(6, 17, 0.85):
		s += _place(bits[mini(int(float(p[2]) * bits.size()), bits.size() - 1)], p[0], p[1], 16, float(p[2]) * 300.0)
	return s


# Sampaguita: little white jasmine flowers and buds among dark leaves.
static func _svg_jasmine(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var leaf := F.ellipse(Vector2.ZERO, Vector2(16, 6.5), c[2], 1.4) + F.line("M-14 0 H14", c[3], 1.2)
	for p: Array in _scatter(6, 3, 0.9):
		s += _place(leaf, p[0], p[1], 18, float(p[2]) * 360.0)
	var flower := ""
	for k in 8:
		flower += F.ellipse(_polar(Vector2.ZERO, 7, k * 45.0), Vector2(3.8, 7), c[1], 1.2, k * 45.0 + 90.0)
	for k in 6:
		flower += F.ellipse(_polar(Vector2.ZERO, 4, k * 60.0 + 20.0), Vector2(2.6, 4.5), c[1], 0.8, k * 60.0 + 110.0)
	flower += F.circle(Vector2.ZERO, 2.4, c[4])
	for p: Array in _scatter(4, 9, 0.8):
		s += _place(flower, p[0], p[1], 16, float(p[2]) * 45.0, 0.9 + 0.3 * float(p[2]))
	var bud := F.ellipse(Vector2.ZERO, Vector2(3, 5.5), c[1], 1.2) + F.ellipse(Vector2(6, 3), Vector2(2.6, 4.8), c[1], 1.2, 30.0)
	for p: Array in _scatter(5, 13, 0.9):
		if float(p[2]) < 0.55:
			s += _place(bud, p[0], p[1], 10, float(p[2]) * 360.0)
	return s


# Sandbags: staggered rows of stuffed sacks with stitched seams and tied ends.
static func _svg_sandbags(c: PackedStringArray, cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[2])
	var h := 256.0 / 6.0
	var w := 256.0 / 3.0
	var dark := _mix(cols, 0, 6, 0.28)
	var bag := F.rect(2.5, 2.5, w - 5.0, h - 5.0, 15, c[0], 2.2)
	bag += F.rect(6, h * 0.58, w - 12.0, h * 0.3, 10, dark, 0.0, "fill-opacity=\"0.45\"")
	bag += F.ellipse(Vector2(w * 0.32, h * 0.3), Vector2(w * 0.18, h * 0.12), c[7], 0.0, 0.0, "fill-opacity=\"0.22\"")
	bag += F.line("M12 9 H%s" % F.f(w - 18.0), c[1], 1.4, "stroke-dasharray=\"3 3\"")
	bag += F.line("M%s 8 V%s M%s 8 V%s" % [F.f(w - 14.0), F.f(h - 8.0), F.f(w - 10.0), F.f(h - 8.0)], c[3], 2.0)
	for row in 6:
		var off := 0.0 if row % 2 == 0 else w * 0.5
		for k in 4:
			s += "<g transform=\"translate(%s %s)\">%s</g>" % [F.f(off + (k - 1) * w), F.f(row * h), bag]
	return s


# Tread plate: raised lozenges in a crossing pattern on brushed steel.
static func _svg_treadplate(c: PackedStringArray, cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var brush := ""
	for k in 40:
		brush += "M0 %s H256 " % F.f(3.0 + k * 6.3)
	s += F.line(brush, c[7], 1.0, "stroke-opacity=\"0.08\"")
	var raised := _hex_of((cols[0] as Color).lightened(0.12))
	var loz := F.rect(-12, -4, 24, 8, 4, c[1], 0.0, "transform=\"translate(1.6 2)\"")
	loz += F.rect(-12, -4, 24, 8, 4, raised, 1.2)
	loz += F.line("M-8 -2 H8", c[7], 1.4, "stroke-opacity=\"0.6\"")
	for j in 8:
		for i in 8:
			var rot := 45.0 if (i + j) % 2 == 0 else -45.0
			s += "<g transform=\"translate(%d %d) rotate(%s)\">%s</g>" % [16 + i * 32, 16 + j * 32, F.f(rot), loz]
	return s


# Lily pond: pads with a notch and veins, some flowering, ripples on the water.
static func _svg_lily(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(5, 7, 0.9):
		s += _place("<circle cx=\"0\" cy=\"0\" r=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"1.6\" stroke-opacity=\"0.22\"/>" % [F.f(10.0 + 16.0 * float(p[2])), c[7]], p[0], p[1], 30)
	for p: Array in _scatter(4, 21, 0.75):
		var r := 15.0 + 8.0 * float(p[2])
		var a0 := deg_to_rad(-20.0)
		var a1 := deg_to_rad(20.0)
		var pad := "<path d=\"M0 0 L%s %s A%s %s 0 1 1 %s %s Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.8\" stroke-linejoin=\"round\"/>" % [
			F.f(cos(a1) * r), F.f(sin(a1) * r), F.f(r), F.f(r), F.f(cos(a0) * r), F.f(sin(a0) * r), c[1], F.INK]
		var veins := ""
		for k in 6:
			veins += _seg(Vector2.ZERO, _polar(Vector2.ZERO, r * 0.85, 45.0 + k * 50.0))
		pad += F.line(veins, c[2], 1.2, "stroke-opacity=\"0.7\"")
		pad += F.line(_arc(Vector2.ZERO, r * 0.7, 200.0, 260.0), c[7], 2.0, "stroke-opacity=\"0.3\"")
		if float(p[2]) < 0.4:
			for k in 8:
				pad += F.ellipse(_polar(Vector2(-3, -2), 6, k * 45.0), Vector2(3.4, 8), c[3], 1.2, k * 45.0 + 90.0)
			pad += F.circle(Vector2(-3, -2), 3.6, c[4], 1.2)
		s += _place(pad, p[0], p[1], r + 4, float(p[2]) * 360.0)
	return s


# Witch's brew: bubbling green with purple swirls.
static func _svg_bubbles(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(3, 5, 0.8):
		s += _place(F.line("M-30 0 C -20 -18, 10 -18, 14 -2 C 16 8, 4 12, -2 4", c[3], 5.0, "stroke-opacity=\"0.7\""), p[0], p[1], 34, float(p[2]) * 360.0)
	for p: Array in _scatter(6, 9, 0.85):
		var r := 5.0 + 11.0 * float(p[2])
		var b := F.circle(Vector2.ZERO, r, c[2], 0.0, "stroke=\"%s\" stroke-width=\"2.6\"" % c[1])
		b += F.circle(Vector2(-r * 0.38, -r * 0.38), r * 0.24, c[7])
		s += _place(b, p[0], p[1], r + 3)
	for p: Array in _scatter(8, 17, 0.9):
		s += _place(F.circle(Vector2.ZERO, 2.0, c[2], 0.0, "stroke=\"%s\" stroke-width=\"1.4\"" % c[1]), p[0], p[1], 4)
	return s


# Watermelon: juicy pink with black (and a few pale) teardrop seeds.
static func _svg_seeds(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(7, 3, 0.9):
		s += _place(F.ellipse(Vector2.ZERO, Vector2(12, 3), c[2], 0.0, 0.0, "fill-opacity=\"0.4\""), p[0], p[1], 14, float(p[2]) * 180.0)
	for p: Array in _scatter(6, 11, 0.6):
		var pale := float(p[2]) > 0.85
		var art := "<path d=\"M0 -7 C 4.5 -3, 4.5 4, 0 6.5 C -4.5 4, -4.5 -3, 0 -7 Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.2\"/>" % [c[3] if pale else c[1], F.INK]
		if not pale:
			art += F.ellipse(Vector2(-1.4, -2), Vector2(1, 2), c[7], 0.0, 0.0, "fill-opacity=\"0.6\"")
		s += _place(art, p[0], p[1], 9, -20.0 + float(p[2]) * 40.0)
	return s


# Fallen leaves: five-lobed autumn leaves over the forest floor.
static func _svg_leaves(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(10, 3, 0.95):
		s += _place(F.circle(Vector2.ZERO, 1.6, c[5], 0.0, "fill-opacity=\"0.5\""), p[0], p[1], 3)
	var outline: Array = []
	for k in 10:
		outline.append(_polar(Vector2.ZERO, 16.0 if k % 2 == 0 else 7.0, -90.0 + k * 36.0))
	var vein := ""
	for k in 5:
		vein += _seg(Vector2(0, 3), _polar(Vector2.ZERO, 13, -90.0 + k * 72.0))
	var layer := 0
	for grid: Array in [[4, 31], [5, 37]]:
		var i := 0
		for p: Array in _scatter(grid[0], grid[1], 0.9):
			var col := c[1 + (i + layer) % 4]
			var leaf := F.line("M0 4 L2 16", F.INK, 2.4) + F.path(F.poly(outline), col, 1.6) + F.line(vein, F.INK, 1.0, "stroke-opacity=\"0.35\"")
			s += _place(leaf, p[0], p[1], 20, float(p[2]) * 360.0, 0.85 + 0.35 * float(p[2]))
			i += 1
		layer += 1
	return s


# Treasure hoard: heaps of gold coins with a few gems.
static func _svg_hoard(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var coin := F.circle(Vector2.ZERO, 14, c[1], 1.6) + _ring(Vector2.ZERO, 10, c[2], 1.6, false) + _star(Vector2.ZERO, 4.5, 0.45, 5, c[2], 0.0)
	coin += F.line(_arc(Vector2.ZERO, 11.5, 200.0, 250.0), c[7], 2.0, "stroke-opacity=\"0.6\"")
	var tilted := "<g transform=\"scale(1 0.62)\">%s</g>" % coin
	for grid: Array in [[6, 3], [6, 7], [5, 13]]:
		for p: Array in _scatter(grid[0], grid[1], 0.9):
			s += _place(tilted if float(p[2]) < 0.35 else coin, p[0], p[1], 16, float(p[2]) * 360.0)
	for p: Array in _scatter(3, 19, 0.8):
		var col := c[3] if float(p[2]) < 0.5 else c[4]
		var gem := F.path(F.poly([Vector2(0, -8), Vector2(7, -2), Vector2(0, 9), Vector2(-7, -2)]), col, 1.6)
		gem += F.path(F.poly([Vector2(-3, -3), Vector2(0, -6), Vector2(1, -2)]), c[7], 0.0, "fill-opacity=\"0.7\"")
		s += _place(gem, p[0], p[1], 10, float(p[2]) * 40.0 - 20.0)
	return s


# Chain mail: interlocking steel rings, each row over the one above.
static func _svg_chainmail(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var ring := "<circle cx=\"0\" cy=\"0\" r=\"12\" fill=\"none\" stroke=\"%s\" stroke-width=\"8\"/>" % F.INK
	ring += "<circle cx=\"0\" cy=\"0\" r=\"12\" fill=\"none\" stroke=\"%s\" stroke-width=\"4.6\"/>" % c[1]
	ring += F.line(_arc(Vector2.ZERO, 12, 195.0, 255.0), c[7], 1.8, "stroke-opacity=\"0.7\"")
	for row in 18:
		var y := -16.0 + row * 16.0
		var off := 0.0 if row % 2 == 0 else 16.0
		for k in 10:
			s += "<g transform=\"translate(%s %s)\">%s</g>" % [F.f(off + (k - 1) * 32.0), F.f(y), ring]
	return s


# Snow tracks: boot prints and paw prints winding across fresh snow.
static func _svg_tracks(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(4, 5, 0.9):
		s += _place(F.ellipse(Vector2.ZERO, Vector2(40, 16), c[2], 0.0, 0.0, "fill-opacity=\"0.25\""), p[0], p[1], 42)
	for p: Array in _scatter(10, 9, 0.95):
		s += _place(_star(Vector2.ZERO, 2.4, 0.3, 4, c[7], 0.0, 0.0), p[0], p[1], 3)
	var boot := F.ellipse(Vector2(0, -4), Vector2(5.5, 9), c[1]) + F.ellipse(Vector2(0, 10), Vector2(4.5, 4.5), c[1])
	for k in 8:
		var y := k * 32.0 + 16.0
		var side := -9.0 if k % 2 == 0 else 9.0
		var x := 70.0 + 18.0 * sin(TAU * y / 256.0)
		var slope := rad_to_deg(atan(18.0 * TAU / 256.0 * cos(TAU * y / 256.0)))
		s += _place(boot, x + side * 1.4, y, 22, -slope, 1.45)
	var paw := F.ellipse(Vector2(0, 3), Vector2(5, 4.2), c[1])
	for k in 4:
		paw += F.circle(Vector2(-6.0 + k * 4.0, -4.0 - (2.0 if k in [1, 2] else 0.0)), 2.0, c[1])
	for k in 11:
		var y := k * 256.0 / 11.0
		var side := -6.0 if k % 2 == 0 else 6.0
		var x := 186.0 + 14.0 * sin(TAU * 2.0 * y / 256.0)
		s += _place(paw, x + side * 1.3, y, 14, 0.0, 1.35)
	return s


# Barong embroidery: vines, leaves and flowers in fine thread on sheer cloth, with eyelet lace.
static func _svg_embroidery(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var weave := ""
	for k in 64:
		weave += "M0 %d H256 " % (k * 4 + 2)
	s += F.line(weave, c[7], 1.0, "stroke-opacity=\"0.07\"")
	weave = ""
	for k in 64:
		weave += "M%d 0 V256 " % (k * 4 + 2)
	s += F.line(weave, c[6], 1.0, "stroke-opacity=\"0.05\"")
	for col_x: float in [64.0, 192.0]:
		var vine := ""
		var y := -8.0
		while y <= 264.0:
			vine += ("M" if y == -8.0 else " L") + "%s %s" % [F.f(col_x + 13.0 * sin(TAU * y / 128.0)), F.f(y)]
			y += 4.0
		s += F.line(vine, c[1], 2.2)
		for k in 8:
			var ly := k * 32.0 + 8.0
			var lx := col_x + 13.0 * sin(TAU * ly / 128.0)
			var side := 1.0 if k % 2 == 0 else -1.0
			s += F.ellipse(Vector2(lx + side * 7.0, ly - 3.0), Vector2(3.4, 8), c[1], 0.0, side * 50.0)
		for k in 2:
			var fy := 32.0 + k * 128.0
			var fx := col_x + 13.0 * sin(TAU * fy / 128.0)
			for p in 6:
				s += F.circle(_polar(Vector2(fx, fy), 5.5, p * 60.0), 3.6, c[1])
			s += F.circle(Vector2(fx, fy), 2.6, c[2])
	for k in 16:
		for col_x: float in [0.0, 128.0, 256.0]:
			var ex := col_x + (8.0 if k % 2 == 0 else -8.0)
			s += F.circle(Vector2(ex, k * 16.0 + 8.0), 3.2, c[2], 0.0, "stroke=\"%s\" stroke-width=\"1.6\"" % c[1])
	return s


# Rainbow swirl: diagonal rainbow bands with twinkling stars.
static func _svg_rainbow(c: PackedStringArray, _cols: Array) -> String:
	var s := ""
	var w := 256.0 / 6.0
	var seams := ""
	for k in range(-6, 13):
		var a := k * w
		s += F.path(F.poly([Vector2(a, 0), Vector2(a + w, 0), Vector2(a + w - 256.0, 256), Vector2(a - 256.0, 256)]), c[posmod(k, 6)], 0.0)
		seams += "M%s 0 L%s 256 " % [F.f(a), F.f(a - 256.0)]
	s += F.line(seams, c[7], 1.6, "stroke-opacity=\"0.45\"")
	for p: Array in _scatter(4, 15, 0.8):
		s += _place(_star(Vector2.ZERO, 7.0 + 4.0 * float(p[2]), 0.3, 4, c[7], 1.4, 0.0), p[0], p[1], 12)
	return s


# Sprinkles on icing.
static func _svg_sprinkles(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(4, 3, 0.9):
		s += _place(F.ellipse(Vector2.ZERO, Vector2(26, 12), c[7], 0.0, 0.0, "fill-opacity=\"0.14\""), p[0], p[1], 28, float(p[2]) * 180.0)
	var i := 0
	for p: Array in _scatter(10, 7, 0.7):
		var col: String = [c[1], c[2], c[3], c[4], c[5], c[7]][i % 6]
		s += _place(F.rect(-6.5, -2, 13, 4, 2, col, 0.9), p[0], p[1], 8, float(p[2]) * 360.0)
		i += 1
	return s


# Thunderstorm: billowing cloud with inked lightning bolts that glow.
static func _svg_bolts(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(4, 3, 0.9):
		s += _place(F.circle(Vector2.ZERO, 22.0 + 18.0 * float(p[2]), c[1], 0.0, "fill-opacity=\"0.55\""), p[0], p[1], 42)
	var bolt := F.poly([Vector2(2, -28), Vector2(-9, -2), Vector2(1, -2), Vector2(-7, 28), Vector2(12, -8), Vector2(2, -8), Vector2(10, -28)])
	for p: Array in _scatter(3, 9, 0.7):
		var art := "<path d=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"8\" stroke-opacity=\"0.55\" stroke-linejoin=\"round\"/>" % [bolt, c[3]]
		art += F.path(bolt, c[2], 2.2)
		s += _place(art, p[0], p[1], 34, -15.0 + float(p[2]) * 30.0, 0.8 + 0.3 * float(p[2]))
	return s


# Argyle: elongated diamonds in two colours with dashed lines over them.
static func _svg_argyle(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for j in range(-1, 3):
		for i in range(-1, 5):
			for second in 2:
				var at := Vector2(i * 64.0 + (32.0 if second else 0.0), j * 128.0 + (64.0 if second else 0.0))
				s += F.path(F.poly([at + Vector2(0, -64), at + Vector2(32, 0), at + Vector2(0, 64), at + Vector2(-32, 0)]), c[1] if second else c[2], 0.0)
	var lines := ""
	for k in range(-4, 9):
		var x0 := k * 64.0 + 32.0
		lines += "M%s 0 L%s 256 M%s 0 L%s 256 " % [F.f(x0), F.f(x0 + 128.0), F.f(x0), F.f(x0 - 128.0)]
	s += F.line(lines, c[3], 2.2, "stroke-dasharray=\"7 5\"")
	return s


# Confetti: squares, dots, curls and stars in party colours.
static func _svg_confetti(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var i := 0
	for p: Array in _scatter(10, 21, 0.9):
		var col := c[1 + i % 5]
		var art := ""
		match int(float(p[2]) * 4.0):
			0:
				art = F.rect(-4.5, -3, 9, 6, 1, col, 0.9)
			1:
				art = F.circle(Vector2.ZERO, 3.2, col, 0.9)
			2:
				art = F.inked("M-6 0 Q -3 -6 0 0 T 6 0", col, 2.4, 0.8)
			_:
				art = _star(Vector2.ZERO, 4.5, 0.45, 5, col, 0.9)
		s += _place(art, p[0], p[1], 8, float(p[2]) * 720.0)
		i += 1
	return s


# Chocolate drizzle with gold dust.
static func _svg_drizzle(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(3, 7, 0.9):
		s += _place(F.ellipse(Vector2.ZERO, Vector2(30, 10), c[7], 0.0, -20.0, "fill-opacity=\"0.1\""), p[0], p[1], 32)
	for k in 5:
		var y0 := 26.0 + k * 51.2
		var d := ""
		var x := -16.0
		var up := true
		while x <= 272.0:
			d += ("M" if x == -16.0 else " L") + "%s %s" % [F.f(x), F.f(y0 + (-9.0 if up else 9.0))]
			up = not up
			x += 16.0
		s += F.line(d, c[2], 6.0, "transform=\"translate(1.5 2)\"") + F.line(d, c[1], 4.4)
	for p: Array in _scatter(8, 13, 0.95):
		s += _place(F.circle(Vector2.ZERO, 1.2 + float(p[2]) * 1.2, c[3]), p[0], p[1], 3)
	return s


# Ink wash: splats, a dry brush stroke and a vermilion seal on rice paper.
static func _svg_ink(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in _scatter(9, 3, 0.95):
		s += _place(F.line("M-6 0 L6 1", c[6], 1.0, "stroke-opacity=\"0.08\""), p[0], p[1], 8, float(p[2]) * 180.0)
	for p: Array in _scatter(2, 5, 0.6):
		var splat := F.circle(Vector2.ZERO, 16.0 + 8.0 * float(p[2]), c[1])
		for k in 9:
			var a := k * 40.0 + float(p[2]) * 80.0
			var dist := 20.0 + 16.0 * _h(k, 7)
			splat += F.circle(_polar(Vector2.ZERO, dist, a), 1.8 + 3.5 * _h(k, 3), c[1])
			splat += F.ellipse(_polar(Vector2.ZERO, dist * 0.7, a + 18.0), Vector2(9, 2.2), c[1], 0.0, a + 18.0)
		s += _place(splat, p[0], p[1], 44)
	var stroke := "M 26 196 C 80 166, 150 226, 234 186"
	s += F.line(stroke, c[1], 15.0)
	s += F.line(stroke, c[0], 1.6, "stroke-dasharray=\"22 7 40 9\" transform=\"translate(0 -4)\"")
	s += F.line(stroke, c[0], 1.4, "stroke-dasharray=\"30 11 14 6\" transform=\"translate(0 4)\"")
	s += F.rect(188, 34, 26, 26, 3, c[2]) + F.line("M195 41 H207 V53 H195 Z M201 41 V53", c[0], 2.2)
	return s


# Sequins: overlapping shimmering discs, each row over the one above.
static func _svg_sequins(c: PackedStringArray, cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var light := _hex_of((cols[0] as Color).lightened(0.22))
	var dark := _hex_of((cols[0] as Color).darkened(0.22))
	for row in 22:
		var y := -12.8 + row * 12.8
		var off := 0.0 if row % 2 == 0 else 8.0
		for k in 18:
			var x := off + (k - 1) * 16.0
			var hh := _h(posmod(k - 1, 16), posmod(row - 1, 20))
			var fill := light if hh < 0.45 else (dark if hh < 0.75 else (c[1] if hh < 0.92 else c[7]))
			s += F.circle(Vector2(x, y), 9.5, fill, 0.0, "stroke=\"%s\" stroke-width=\"0.9\" stroke-opacity=\"0.5\"" % F.INK)
			s += F.circle(Vector2(x, y - 1.5), 1.3, dark)
	return s
