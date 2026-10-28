class_name WorldPatterns
extends RefCounted
## The World Cultures motifs (WorldCultures) for boards, territories and chip skins: traditional
## patterns of each country drawn our own way. LookPatterns draws and caches them like its own
## (same three kinds, same colour slots: 0 the surface, 1-5 the item's pattern_colors, 6 ink,
## 7 white), so items name them the same way ("tile_pattern": "asanoha").

const F := preload("res://core/cosmetics/FxSprites.gd")
const L := preload("res://core/cosmetics/LookPatterns.gd")

## Tile motifs (one picture per board tile), all-over scatters and pixel patterns, as in LookPatterns.
const TILE := ["asanoha", "pitch", "gzhel", "songket", "kawung", "blockprint", "rangoli", "talavera", "calavera", "dancheong", "lattice", "lai_thai", "lacquer_pearl",
	"cloud_scroll", "majolica", "toile", "star_azulejo", "folk_flowers", "delft", "aran", "iznik", "llama_weave", "filete", "atomic", "autumn_maple", "fretwork", "wattle_gum", "hot_springs", "island_blooms", "zellige_star", "kanga_print", "adire_squares", "protea_tiles", "canoe_paint", "basket_lids", "baobab_tiles", "carved_screen"]
const SCATTER := ["koi_pond", "plumes", "khokhloma", "hibiscus", "parang", "mirrorwork", "marigold", "celadon", "lotus", "benjarong", "karst_bay", "silk_lanterns",
	"plum", "olive_branch", "lavender", "provence_print", "oranges", "manton", "chintz", "china_sprig", "firs", "tulips", "jacaranda", "palm_fronds", "fern_fronds", "island_print", "mint_roses", "acacia_dusk", "wax_print", "painted_houses", "cocoa_grove", "coffee_cherry", "vanilla_vine"]
const PIXEL := ["kintsugi", "calcada", "cinnabar", "millefiori", "plaid", "chip_carving", "waffle", "stone_fields", "serpentine", "kilim", "hammered", "manta", "fleece", "painted_tin", "pie_lattice", "denim", "birch_bark", "buffalo_check", "conch", "red_sand", "opal", "kiwifruit", "turtle_shell", "mosaic_glaze", "zebra", "aso_oke", "aloe_spots", "strip_weave", "coffee_beans", "chameleon_skin", "dune_ripples", "pearl_nacre"]
const HALF: Array = []


static func has(pattern: String) -> bool:
	return pattern in TILE or pattern in SCATTER or pattern in PIXEL


static func all() -> Array:
	return TILE + SCATTER + PIXEL


# --- Japan ----------------------------------------------------------------------------------------

# Asanoha: the hemp-leaf star, a six-pointed flower of fine lines, gold studs at its points.
static func _tile_asanoha(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var o := Vector2(64, 64)
	var r := 46.0
	var pts: Array = []
	for k in 6:
		pts.append(L._polar(o, r, -90.0 + k * 60.0))
	var d := ""
	for k in 6:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % 6]
		var g := (o + a + b) / 3.0
		d += L._seg(o, a) + L._seg(a, g) + L._seg(b, g) + L._seg(o, g)
	s += F.line(F.poly(pts), c[2], 3.4) + F.line(d, c[1], 2.4)
	for p: Vector2 in pts:
		s += F.circle(p, 3.2, c[3], 1.2)
	s += F.circle(o, 6.0, c[3], 1.4) + F.circle(o, 2.4, c[1])
	for corner: Vector2 in [Vector2(10, 10), Vector2(118, 10), Vector2(10, 118), Vector2(118, 118)]:
		var leaf := ""
		for k in 4:
			leaf += L._seg(corner, corner + Vector2(cos(deg_to_rad(45.0 + k * 90.0)), sin(deg_to_rad(45.0 + k * 90.0))) * 9.0)
		s += F.line(leaf, c[1], 1.6, "stroke-opacity=\"0.6\"")
	if (cx + cy) % 2 == 1:
		s += F.line(F.poly([Vector2(5, 5), Vector2(123, 5), Vector2(123, 123), Vector2(5, 123)]), c[2], 1.6, "stroke-opacity=\"0.5\"")
	return s


# Koi pond: teal water with ripples, lily pads and koi in orange, white and gold.
static func _svg_koi_pond(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(4, 13, 0.9):
		for k in 3:
			s += L._place("<circle cx=\"0\" cy=\"0\" r=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"1.8\" stroke-opacity=\"%s\"/>" % [
				F.f(8.0 + k * 9.0), c[7], F.f(0.32 - k * 0.09)], p[0], p[1], 30)
	for p: Array in L._scatter(3, 31, 0.8):
		var r := 13.0 + 7.0 * float(p[2])
		var pad := "<path d=\"M0 0 L%s %s A%s %s 0 1 1 %s %s Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.8\" stroke-linejoin=\"round\"/>" % [
			F.f(cos(0.35) * r), F.f(sin(0.35) * r), F.f(r), F.f(r), F.f(cos(-0.35) * r), F.f(sin(-0.35) * r), c[1], F.INK]
		var veins := ""
		for k in 5:
			veins += L._seg(Vector2.ZERO, L._polar(Vector2.ZERO, r * 0.8, 60.0 + k * 55.0))
		pad += F.line(veins, c[2], 1.1, "stroke-opacity=\"0.7\"")
		s += L._place(pad, p[0], p[1], r + 3, float(p[2]) * 360.0)
	var looks := [[c[3], c[7]], [c[7], c[3]], [c[4], c[3]], [c[3], c[6]]]
	for p: Array in L._scatter(3, 7, 0.95):
		var look: Array = looks[int(float(p[2]) * 40.0) % looks.size()]
		var fish := "<path d=\"M-22 0 C -18 -9, 4 -10, 14 -3 L 24 -9 C 22 -3, 22 3, 24 9 L 14 3 C 4 10, -18 9, -22 0 Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.8\" stroke-linejoin=\"round\"/>" % [look[0], F.INK]
		fish += F.ellipse(Vector2(-4, -1), Vector2(6, 4), look[1], 0.0, 15.0)
		fish += F.ellipse(Vector2(6, 2), Vector2(3.5, 2.5), look[1], 0.0, -10.0)
		fish += "<path d=\"M-6 -7 L -2 -13 L 2 -7 Z M-6 7 L -2 13 L 2 7 Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.2\" stroke-linejoin=\"round\"/>" % [look[0], F.INK]
		fish += F.circle(Vector2(-16, -2.5), 1.6, F.INK)
		s += L._place(fish, p[0], p[1], 28, float(p[2]) * 360.0)
	return s


# Kintsugi: glazed ceramic mended along its cracks with gold.
static func _px_kintsugi(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 3, 31, 0.9)
	var edge := L._vd2 - L._vd1
	var wobble := 0.02 * (L._fbm(u, v, 9, 2, 5) - 0.5)
	if edge + wobble < 0.07:
		if edge + wobble < 0.055:
			return L._px(1, 1.1 + 0.2 * (1.0 - edge / 0.055))
		return L._px(6, 1.0)  # An ink rim keeps the gold seam crisp.
	L._voronoi(u, v, 7, 9, 0.85)
	if L._vd2 - L._vd1 < 0.03 and L._h(L._vid, 5) < 0.4:
		return L._px(1, 1.0)
	var glaze := L._fbm(u, v, 4, 3, 17)
	return L._px(0, 0.9 + 0.12 * glaze)


# --- Brazil ---------------------------------------------------------------------------------------

# Football pitch: mown stripes in two greens, blades of grass and chalk marks (a corner arc, a
# spot or a line) that change from tile to tile. No club or federation marks.
static func _tile_pitch(c: PackedStringArray, cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var light := L._mix(cols, 0, 7, 0.14)
	for k in 4:
		if k % 2 == 1:
			s += F.rect(k * 32.0, 0, 32, 128, 0, light)
	for k in 26:
		var x := 6.0 + L._h(k, cx * 3 + cy) * 116.0
		var y := 8.0 + L._h(cy * 5 + 1, k + 9) * 112.0
		s += F.line("M%s %s l2 -6" % [F.f(x), F.f(y)], c[1], 1.6, "stroke-opacity=\"0.55\"")
	var chalk := "stroke-opacity=\"0.9\""
	match cx + cy * 2:
		0:
			s += F.line(L._arc(Vector2(10, 10), 22, 0.0, 90.0), c[7], 3.5, chalk)
		1:
			s += F.circle(Vector2(64, 64), 5.0, c[7], 0.0, "fill-opacity=\"0.9\"")
		2:
			s += F.line("M64 10 V118", c[7], 3.5, chalk)
		3:
			s += F.line(L._arc(Vector2(64, 64), 26, 0.0, 359.0), c[7], 3.5, chalk)
	return s


# Plumes: carnival feathers fanning every way, with gold sequins between them.
static func _svg_plumes(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var fills := [c[1], c[2], c[3], c[4]]
	for p: Array in L._scatter(5, 19, 0.9):
		var col: String = fills[int(float(p[2]) * 97.0) % fills.size()]
		var feather := "<path d=\"M0 18 C 10 6, 12 -18, 0 -34 C -12 -18, -10 6, 0 18 Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"2\" stroke-linejoin=\"round\"/>" % [col, F.INK]
		feather += F.line("M0 24 L0 -26", c[7], 1.8, "stroke-opacity=\"0.85\"")
		for k in 4:
			var y := -20.0 + k * 9.0
			feather += F.line("M0 %s l7 -5 M0 %s l-7 -5" % [F.f(y), F.f(y)], c[7], 1.0, "stroke-opacity=\"0.5\"")
		s += L._place(feather, p[0], p[1], 36, float(p[2]) * 360.0)
	for p: Array in L._scatter(9, 41, 0.95):
		s += L._place(F.circle(Vector2.ZERO, 3.4, c[5], 1.0) + F.circle(Vector2(-1, -1), 1.1, c[7]), p[0], p[1], 5)
	return s


# Calçada: the black-and-white wave mosaic of a seaside promenade, laid in little stones.
static func _px_calcada(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 24, 3, 0.75)
	var edge := L._vd2 - L._vd1
	var cu := u - L._voff.x / 24.0
	var cv := v - L._voff.y / 24.0
	var dark := fposmod(cv * 4.0 + 0.36 * sin(cu * TAU * 2.0), 1.0) < 0.5
	if edge < 0.07:
		return L._px(L._code(0, 6, 2), 0.85)
	var shade := 0.9 + 0.12 * L._h(L._vid, 7)
	return L._px(1 if dark else 0, shade)


# --- Russia ---------------------------------------------------------------------------------------

# Gzhel: cobalt-blue brushwork on white porcelain, a full-blown rose with leaves and curling tendrils.
static func _tile_gzhel(c: PackedStringArray, cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var blue := c[1]
	var pale := L._mix(cols, 1, 0, 0.55)
	var o := Vector2(64, 62)
	var flip := -1.0 if (cx + cy) % 2 == 1 else 1.0
	# Leaves and tendrils round the flower.
	for k in 4:
		var ang := 30.0 + k * 90.0
		var at := L._polar(o, 34, ang)
		s += F.ellipse(at, Vector2(14, 6), blue, 0.0, ang + 90.0 * flip)
		s += F.line(L._seg(L._polar(o, 22, ang), L._polar(o, 44, ang)), pale, 1.6)
		s += F.line("M%s %s q %s %s %s %s" % [F.f(at.x), F.f(at.y), F.f(8.0 * flip), F.f(-10.0), F.f(16.0 * flip), F.f(-4.0)], blue, 1.8)
	# The rose: big brushstroke petals, darker towards the heart.
	for k in 6:
		var ang := k * 60.0
		s += F.ellipse(L._polar(o, 15, ang), Vector2(13, 9), pale, 0.0, ang)
	for k in 5:
		var ang := 18.0 + k * 72.0
		s += F.ellipse(L._polar(o, 9, ang), Vector2(9, 6.5), blue, 0.0, ang)
	s += F.circle(o, 6.5, c[0]) + F.line(L._arc(o, 5.0, 200.0, 520.0), blue, 2.4)
	# A ring of dots and a fine border, as painted on a plate.
	for k in 12:
		s += F.circle(L._polar(o, 52, k * 30.0 + 15.0), 2.2, blue)
	s += F.line(F.poly([Vector2(6, 6), Vector2(122, 6), Vector2(122, 122), Vector2(6, 122)]), blue, 2.2)
	return s


# Khokhloma: golden vines with curling leaves and clusters of red berries on black lacquer.
static func _svg_khokhloma(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(3, 23, 0.7):
		var vine := F.line("M-46 16 C -26 -18, 6 30, 26 -4 S 48 -20, 52 4", c[1], 4.0)
		for k in 5:
			var t := -36.0 + k * 20.0
			var y := 4.0 + 12.0 * sin(t * 0.08)
			vine += "<path d=\"M%s %s c 6 -12, 16 -12, 18 -4 c -6 4, -12 6, -18 4 Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.2\"/>" % [F.f(t), F.f(y), c[1], F.INK]
			vine += F.line("M%s %s q -4 -10 4 -16" % [F.f(t + 4.0), F.f(y + 10.0)], c[2], 1.6)
		s += L._place(vine, p[0], p[1], 56, float(p[2]) * 360.0)
	for p: Array in L._scatter(4, 7, 0.85):
		var bunch := ""
		for k in 6:
			var at := L._polar(Vector2.ZERO, 6.0 + (k % 2) * 4.0, k * 60.0)
			bunch += F.circle(at, 5.2, c[3], 1.4) + F.circle(at + Vector2(-1.5, -1.5), 1.4, c[7], 0.0, "fill-opacity=\"0.8\"")
		s += L._place(bunch, p[0], p[1], 16)
	return s


# --- Malaysia -------------------------------------------------------------------------------------

# Songket: gold thread woven into deep maroon: a border of bamboo-shoot triangles and an eight-point
# flower in the middle, with gold flecks between.
static func _tile_songket(c: PackedStringArray, cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var gold := c[1]
	var pale := L._mix(cols, 1, 7, 0.35)
	# Woven ground: fine diagonal gold flecks.
	for j in 8:
		for i in 8:
			if (i + j) % 2 == 0:
				s += F.rect(8 + i * 14.5, 8 + j * 14.5, 3, 3, 0, gold, 0.0, "fill-opacity=\"0.35\"")
	# Bamboo-shoot triangles along two edges (alternating per tile).
	var tri := ""
	for k in 6:
		var x := 9.0 + k * 18.5
		tri += F.path(F.poly([Vector2(x, 122), Vector2(x + 18.5, 122), Vector2(x + 9.25, 100)]), gold, 1.4)
		tri += F.path(F.poly([Vector2(x + 4.5, 120), Vector2(x + 14, 120), Vector2(x + 9.25, 108)]), c[0])
	if (cx + cy) % 2 == 1:
		tri = "<g transform=\"rotate(180 64 64)\">%s</g>" % tri
	s += tri
	# The flower: eight gold petals round a star.
	var o := Vector2(64, 56)
	for k in 8:
		s += F.path(F.poly([o, L._polar(o, 30, k * 45.0 - 10.0), L._polar(o, 34, k * 45.0), L._polar(o, 30, k * 45.0 + 10.0)]), gold, 1.4)
	s += L._star(o, 16, 0.5, 8, pale, 1.4, -90.0) + F.circle(o, 5, c[2], 1.2)
	s += F.line(F.poly([Vector2(5, 5), Vector2(123, 5), Vector2(123, 123), Vector2(5, 123)]), gold, 2.0)
	return s


# Hibiscus batik: big red flowers with long stamens and leaves on teal, outlined in pale wax lines.
static func _svg_hibiscus(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(5, 29, 0.9):
		var leaf := "<path d=\"M0 0 C 8 -10, 24 -10, 30 0 C 24 10, 8 10, 0 0 Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.6\"/>" % [c[3], c[7]]
		leaf += F.line("M2 0 L28 0", c[7], 1.0, "stroke-opacity=\"0.7\"")
		s += L._place(leaf, p[0], p[1], 32, float(p[2]) * 360.0)
	for p: Array in L._scatter(3, 13, 0.75):
		var flower := ""
		for k in 5:
			var ang := k * 72.0 - 90.0
			var at := L._polar(Vector2.ZERO, 13, ang)
			flower += "<ellipse cx=\"%s\" cy=\"%s\" rx=\"14\" ry=\"11\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.8\" transform=\"rotate(%s %s %s)\"/>" % [
				F.f(at.x), F.f(at.y), c[1], c[7], F.f(ang), F.f(at.x), F.f(at.y)]
			flower += F.line(L._seg(Vector2.ZERO, L._polar(Vector2.ZERO, 18, ang)), c[2], 1.4, "stroke-opacity=\"0.8\"")
		flower += F.circle(Vector2.ZERO, 6, c[2])
		flower += F.line("M0 0 L 16 -20", c[4], 2.4) + F.circle(Vector2(16, -20), 3.2, c[4], 1.0)
		s += L._place(flower, p[0], p[1], 32, float(p[2]) * 360.0)
	for p: Array in L._scatter(7, 51, 0.9):
		s += L._place(F.circle(Vector2.ZERO, 2.2, c[7], 0.0, "fill-opacity=\"0.7\""), p[0], p[1], 4)
	return s


# --- Indonesia ------------------------------------------------------------------------------------

# Kawung: four oval petals meeting in a cross, each with a seed, on a ground of fine dots; the
# corners join the neighbouring tiles' petals into the classic all-over batik.
static func _tile_kawung(c: PackedStringArray, cols: Array, _cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for j in 9:
		for i in 9:
			s += F.circle(Vector2(8 + i * 14, 8 + j * 14), 1.1, c[2], 0.0, "fill-opacity=\"0.45\"")
	var o := Vector2(64, 64)
	var petal := L._mix(cols, 1, 0, 0.0)
	for k in 4:
		var ang := 45.0 + k * 90.0
		var at := L._polar(o, 26, ang)
		s += "<ellipse cx=\"%s\" cy=\"%s\" rx=\"25\" ry=\"14\" fill=\"%s\" stroke=\"%s\" stroke-width=\"3\" transform=\"rotate(%s %s %s)\"/>" % [
			F.f(at.x), F.f(at.y), petal, c[2], F.f(ang), F.f(at.x), F.f(at.y)]
		s += "<ellipse cx=\"%s\" cy=\"%s\" rx=\"9\" ry=\"5\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.6\" transform=\"rotate(%s %s %s)\"/>" % [
			F.f(L._polar(o, 30, ang).x), F.f(L._polar(o, 30, ang).y), c[0], c[2], F.f(ang), F.f(L._polar(o, 30, ang).x), F.f(L._polar(o, 30, ang).y)]
		s += F.circle(L._polar(o, 30, ang), 2.2, c[3])
	# Quarter petals at the corners, so tiles join up.
	for corner: Vector2 in [Vector2(0, 0), Vector2(128, 0), Vector2(0, 128), Vector2(128, 128)]:
		var ang := rad_to_deg((o - corner).angle())
		var at := corner + (o - corner).normalized() * 18.0
		s += "<ellipse cx=\"%s\" cy=\"%s\" rx=\"20\" ry=\"11\" fill=\"%s\" stroke=\"%s\" stroke-width=\"3\" transform=\"rotate(%s %s %s)\"/>" % [
			F.f(at.x), F.f(at.y), petal, c[2], F.f(ang), F.f(at.x), F.f(at.y)]
	s += L._star(o, 7, 0.45, 4, c[3], 1.6, 45.0) + F.circle(o, 2.2, c[2])
	return s


# Parang: diagonal bands of flowing blade-like curls, each band edged with a dotted line.
static func _svg_parang(c: PackedStringArray, _cols: Array) -> String:
	var spacing := 256.0 / sqrt(2.0) / 4.0
	var period := 256.0 / sqrt(2.0) / 5.0
	var body := ""
	for band in range(-7, 8):
		var v := band * spacing
		var fill := c[0] if posmod(band, 2) == 0 else c[4]
		body += F.rect(-400, v - spacing * 0.5, 800, spacing, 0, fill)
		body += F.line("M-400 %s H400" % F.f(v + spacing * 0.5), c[2], 2.6)
		for k in range(-13, 14):
			var u := k * period
			body += "<g transform=\"translate(%s %s)\">" % [F.f(u), F.f(v)]
			body += F.path("M-14 8 C -16 -6, -2 -16, 10 -12 C 2 -8, -4 -2, -2 8 Z", c[1], 1.6)
			body += F.path("M14 -8 C 16 6, 2 16, -10 12 C -2 8, 4 2, 2 -8 Z", c[3], 1.6)
			body += F.circle(Vector2(0, 0), 2.4, c[2])
			body += "</g>"
		for k in range(-26, 27):
			body += F.circle(Vector2(k * period * 0.5, v + spacing * 0.5), 1.4, c[7], 0.0, "fill-opacity=\"0.8\"")
	return "<g transform=\"rotate(45 128 128) translate(128 128)\">%s</g>" % body


# --- India ----------------------------------------------------------------------------------------

# Block print: a paisley stamped in indigo and madder red on cream, little flowers round it and a
# border of dots, as if pressed by a carved wooden block.
static func _tile_blockprint(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for k in 15:
		var t := 8.0 + k * 8.0
		for p: Vector2 in [Vector2(t, 7), Vector2(t, 121), Vector2(7, t), Vector2(121, t)]:
			s += F.circle(p, 1.8, c[2])
	var flip := (cx + cy) % 2 == 1
	var paisley := "<path d=\"M0 30 C -24 30, -30 2, -12 -12 C 0 -22, 16 -26, 20 -44 C 32 -18, 28 30, 0 30 Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"2.4\"/>" % [c[1], F.INK]
	paisley += "<path d=\"M0 20 C -14 20, -18 4, -8 -4 C 0 -10, 10 -12, 13 -24 C 20 -8, 16 20, 0 20 Z\" fill=\"%s\"/>" % c[0]
	paisley += F.circle(Vector2(-2, 6), 7, c[2], 1.6) + F.circle(Vector2(-2, 6), 2.6, c[3])
	for k in 6:
		paisley += F.circle(L._polar(Vector2(-2, 6), 11, k * 60.0), 2.0, c[2])
	s += "<g transform=\"translate(64 64) rotate(%s) scale(1.15)\">%s</g>" % ["25" if flip else "-25", paisley]
	for corner: Vector2 in [Vector2(22, 22), Vector2(106, 22), Vector2(22, 106), Vector2(106, 106)]:
		for k in 5:
			s += F.ellipse(L._polar(corner, 5, k * 72.0), Vector2(3, 5), c[2], 0.0, k * 72.0 + 90.0)
		s += F.circle(corner, 2.2, c[3])
	return s


# Rangoli: a round flower in powder colours, rings of petals and a ring of white dots.
static func _tile_rangoli(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var o := Vector2(64, 64)
	var turn := 0.0 if (cx + cy) % 2 == 0 else 22.5
	for k in 8:
		var ang := k * 45.0 + turn
		s += F.ellipse(L._polar(o, 40, ang), Vector2(9, 15), c[1], 1.4, ang + 90.0)
	for k in 8:
		var ang := k * 45.0 + 22.5 + turn
		s += F.ellipse(L._polar(o, 28, ang), Vector2(8, 13), c[2], 1.4, ang + 90.0)
	s += F.circle(o, 19, c[3], 1.4)
	for k in 6:
		s += F.ellipse(L._polar(o, 10, k * 60.0), Vector2(4.5, 8), c[4], 0.0, k * 60.0 + 90.0)
	s += F.circle(o, 4.5, c[1], 1.2)
	for k in 16:
		s += F.circle(L._polar(o, 52, k * 22.5), 2.2, c[7])
	return s


# Mirror work: little round mirrors stitched on with bright thread, embroidered petals between.
static func _svg_mirrorwork(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(4, 37, 0.25):
		var m := ""
		for k in 8:
			m += F.ellipse(L._polar(Vector2.ZERO, 17, k * 45.0), Vector2(4, 7), c[3], 0.0, k * 45.0 + 90.0)
		m += F.circle(Vector2.ZERO, 12.5, c[1]) + F.circle(Vector2.ZERO, 12.5, "none", 0.0, "stroke=\"%s\" stroke-width=\"2\" stroke-dasharray=\"3 2\"" % c[2])
		m += F.circle(Vector2.ZERO, 8.5, c[7], 1.4) + F.ellipse(Vector2(-2.5, -3), Vector2(3, 1.6), "#ffffff", 0.0, -35.0, "fill-opacity=\"0.9\"")
		s += L._place(m, p[0], p[1], 24)
	for p: Array in L._scatter(4, 59, 0.3):
		s += L._place(L._star(Vector2.ZERO, 7, 0.4, 4, c[2], 1.2, 45.0) + F.circle(Vector2.ZERO, 2, c[7]), p[0] + 32.0, p[1] + 32.0, 9)
	return s


# --- Mexico ---------------------------------------------------------------------------------------

# Talavera: a glazed white tile with a cobalt flower medallion, yellow heart and corner quarter
# circles that join into rings across the board.
static func _tile_talavera(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for corner: Vector2 in [Vector2(0, 0), Vector2(128, 0), Vector2(0, 128), Vector2(128, 128)]:
		s += F.circle(corner, 30, c[1]) + F.circle(corner, 22, c[0]) + F.circle(corner, 14, c[3], 1.6)
	var o := Vector2(64, 64)
	for k in 8:
		var ang := k * 45.0 + (22.5 if (cx + cy) % 2 == 1 else 0.0)
		s += F.path("M%s %s Q %s %s %s %s Q %s %s %s %s Z" % [F.f(o.x), F.f(o.y), F.f(L._polar(o, 30, ang - 18.0).x), F.f(L._polar(o, 30, ang - 18.0).y),
			F.f(L._polar(o, 36, ang).x), F.f(L._polar(o, 36, ang).y), F.f(L._polar(o, 30, ang + 18.0).x), F.f(L._polar(o, 30, ang + 18.0).y), F.f(o.x), F.f(o.y)], c[1], 1.4)
	s += F.circle(o, 12, c[2], 1.6) + F.circle(o, 5, c[3], 1.2)
	for k in 8:
		s += F.circle(L._polar(o, 44, k * 45.0 + 22.5), 2.6, c[1])
	return s


# Calavera: a smiling sugar-skull pattern on every tile: flower eyes, a heart nose, a row of teeth
# and swirls and petals painted in candy colours.
static func _tile_calavera(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for k in 6:
		s += F.circle(L._polar(Vector2(64, 64), 56, 30.0 + k * 60.0), 3.0, c[4])
	var skull := "M64 22 C 92 22, 102 44, 98 62 C 96 72, 90 76, 86 80 L 84 94 C 84 100, 44 100, 44 94 L 42 80 C 38 76, 32 72, 30 62 C 26 44, 36 22, 64 22 Z"
	s += F.path(skull, c[7], 2.6)
	var petal_col := c[1] if (cx + cy) % 2 == 0 else c[3]
	for eye: Vector2 in [Vector2(50, 60), Vector2(78, 60)]:
		for k in 6:
			s += F.ellipse(L._polar(eye, 7, k * 60.0), Vector2(4.5, 6.5), petal_col, 1.2, k * 60.0 + 90.0)
		s += F.circle(eye, 5, c[6]) + F.circle(eye + Vector2(-1.5, -1.5), 1.4, c[7])
	s += F.path("M64 80 C 60 74, 56 76, 58 79 L 64 84 L 70 79 C 72 76, 68 74, 64 80 Z", c[2], 1.2)
	s += F.rect(50, 88, 28, 6, 2, c[7], 1.2) + F.line("M55 88 V94 M60 88 V94 M64 88 V94 M68 88 V94 M73 88 V94", c[6], 1.0)
	for k in 5:
		s += F.ellipse(L._polar(Vector2(64, 36), 6, k * 72.0 - 90.0), Vector2(3.5, 5.5), c[2], 1.0, k * 72.0)
	s += F.circle(Vector2(64, 36), 3, c[3])
	s += F.line("M36 66 q 6 -6 10 2 q -4 4 -8 0", c[4], 1.8) + F.line("M92 66 q -6 -6 -10 2 q 4 4 8 0", c[4], 1.8)
	return s


# Marigolds: round orange pompom flowers with ruffled petals and fresh leaves.
static func _svg_marigold(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(5, 41, 0.9):
		var leaf := "<path d=\"M0 0 C 6 -8, 18 -8, 24 0 C 18 8, 6 8, 0 0 Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.6\"/>" % [c[3], F.INK]
		s += L._place(leaf, p[0], p[1], 26, float(p[2]) * 360.0)
	for p: Array in L._scatter(4, 17, 0.7):
		var r := 15.0 + 5.0 * float(p[2])
		var flower := ""
		for ring in 3:
			var rr := r * (1.0 - ring * 0.3)
			var col: String = [c[1], c[2], c[1]][ring]
			var bumps := ""
			for k in 12:
				bumps += F.circle(L._polar(Vector2.ZERO, rr * 0.82, k * 30.0 + ring * 15.0), rr * 0.32, col)
			flower += bumps + F.circle(Vector2.ZERO, rr * 0.82, col)
		flower = F.circle(Vector2.ZERO, r * 1.1, F.INK) + flower + F.circle(Vector2.ZERO, r * 0.18, c[4])
		s += L._place(flower, p[0], p[1], r + 6)
	return s


# --- South Korea ----------------------------------------------------------------------------------

# Dancheong: the painted medallion of palace eaves in the five traditional colours, petals edged
# in white, on deep green.
static func _tile_dancheong(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var o := Vector2(64, 64)
	var turn := 0.0 if (cx + cy) % 2 == 0 else 22.5
	s += F.circle(o, 50, c[1], 2.0)
	for k in 16:
		var ang := k * 22.5 + turn
		s += F.ellipse(L._polar(o, 40, ang), Vector2(7, 11), c[7], 1.2, ang + 90.0)
		s += F.ellipse(L._polar(o, 40, ang), Vector2(4, 7), c[2] if k % 2 == 0 else c[3], 0.0, ang + 90.0)
	for k in 8:
		var ang := k * 45.0 + 22.5 + turn
		s += F.ellipse(L._polar(o, 24, ang), Vector2(8, 13), c[4], 1.4, ang + 90.0)
		s += F.ellipse(L._polar(o, 24, ang), Vector2(4, 8), c[7], 0.0, ang + 90.0)
	s += F.circle(o, 13, c[2], 1.6) + F.circle(o, 7, c[3], 1.2) + F.circle(o, 3, c[7])
	for corner: Vector2 in [Vector2(0, 0), Vector2(128, 0), Vector2(0, 128), Vector2(128, 128)]:
		s += F.circle(corner, 14, c[3], 1.4) + F.circle(corner, 8, c[7]) + F.circle(corner, 4, c[2])
	return s


# Window lattice: pale paper behind a wooden lattice of squares crossed by a diamond.
static func _tile_lattice(c: PackedStringArray, cols: Array, _cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var wood := c[1]
	var d := ""
	for k in 5:
		var t := 8.0 + k * 28.0
		d += "M%s 8 V120 M8 %s H120 " % [F.f(t), F.f(t)]
	s += F.line(d, L._mix(cols, 1, 6, 0.4), 6.0) + F.line(d, wood, 3.6)
	var diamond := "M64 14 L114 64 L64 114 L14 64 Z M64 36 L92 64 L64 92 L36 64 Z"
	s += F.line(diamond, L._mix(cols, 1, 6, 0.4), 5.0) + F.line(diamond, wood, 2.8)
	s += F.circle(Vector2(64, 64), 5, c[2], 1.4)
	return s


# Celadon: jade-green crackled glaze inlaid with white cranes and clouds, outlined in black.
static func _svg_celadon(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(6, 61, 0.9):
		s += L._place(F.line("M-14 -6 L -2 2 L 8 -4 L 16 6", c[1], 0.9, "stroke-opacity=\"0.45\""), p[0], p[1], 18, float(p[2]) * 360.0)
	for p: Array in L._scatter(3, 23, 0.7):
		var crane := F.path("M0 0 C 8 -2, 14 -8, 22 -10 C 14 -4, 10 2, 2 4 Z", c[7], 1.2)
		crane += F.path("M0 0 C -8 -10, -18 -14, -30 -12 C -20 -6, -10 0, 0 0 Z", c[7], 1.2)
		crane += F.path("M2 2 C -4 8, -14 12, -24 18 C -14 10, -6 4, 0 0 Z", c[7], 1.2)
		crane += F.line("M22 -10 L 30 -6", c[6], 1.6) + F.circle(Vector2(22, -10), 1.6, c[2])
		s += L._place(crane, p[0], p[1], 34, float(p[2]) * 60.0 - 30.0)
	for p: Array in L._scatter(3, 71, 0.6):
		var cloud := F.line("M-16 4 C -16 -6, -4 -6, -4 0 C -4 -10, 10 -10, 10 0 C 10 -6, 20 -4, 18 4 Z", c[7], 2.0)
		s += L._place(cloud, p[0] + 40.0, p[1] + 42.0, 22)
	return s


# --- Thailand -------------------------------------------------------------------------------------

# Lai Thai: gold leaf on black lacquer: a four-petal flower in a diamond, flame-tipped scrolls curling
# from the corners and a fine gold border.
static func _tile_lai_thai(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var gold := c[1]
	var o := Vector2(64, 64)
	s += F.path(F.poly([Vector2(64, 20), Vector2(108, 64), Vector2(64, 108), Vector2(20, 64)]), "none", 0.0, "stroke=\"%s\" stroke-width=\"2.4\"" % gold)
	for k in 4:
		var ang := k * 90.0 - 90.0
		var tip := L._polar(o, 28, ang)
		s += F.path("M%s %s Q %s %s %s %s Q %s %s %s %s Z" % [F.f(o.x), F.f(o.y), F.f(L._polar(o, 20, ang - 30.0).x), F.f(L._polar(o, 20, ang - 30.0).y),
			F.f(tip.x), F.f(tip.y), F.f(L._polar(o, 20, ang + 30.0).x), F.f(L._polar(o, 20, ang + 30.0).y), F.f(o.x), F.f(o.y)], gold, 0.0)
	s += F.circle(o, 7, c[0]) + F.circle(o, 4, c[2])
	var flip := 1.0 if (cx + cy) % 2 == 0 else -1.0
	for corner: Vector2 in [Vector2(10, 10), Vector2(118, 10), Vector2(10, 118), Vector2(118, 118)]:
		var inward := (o - corner).normalized()
		var side := Vector2(-inward.y, inward.x) * flip
		var p0 := corner + inward * 6.0
		var p1 := corner + inward * 22.0 + side * 8.0
		var p2 := corner + inward * 26.0 - side * 4.0
		s += F.line("M%s %s Q %s %s %s %s" % [F.f(p0.x), F.f(p0.y), F.f(p1.x), F.f(p1.y), F.f(p2.x), F.f(p2.y)], gold, 3.0)
		s += F.circle(p2, 3.2, gold)
		s += F.path(F.poly([p1 + side * 2.0, p1 + side * 9.0 + inward * 4.0, p1 + inward * 6.0]), gold, 0.0)
	s += F.line(F.poly([Vector2(5, 5), Vector2(123, 5), Vector2(123, 123), Vector2(5, 123)]), gold, 1.6)
	return s


# Lotus pond: pink lotus flowers with pointed petals, buds and round pads on clear teal water.
static func _svg_lotus(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(4, 47, 0.9):
		var r := 15.0 + 8.0 * float(p[2])
		var pad := "<path d=\"M0 0 L%s %s A%s %s 0 1 1 %s %s Z\" fill=\"%s\" stroke=\"%s\" stroke-width=\"1.8\" stroke-linejoin=\"round\"/>" % [
			F.f(cos(0.3) * r), F.f(sin(0.3) * r), F.f(r), F.f(r), F.f(cos(-0.3) * r), F.f(sin(-0.3) * r), c[3], F.INK]
		s += L._place(pad, p[0], p[1], r + 3, float(p[2]) * 360.0)
	for p: Array in L._scatter(3, 19, 0.8):
		var flower := ""
		for k in 7:
			var ang := lerpf(-150.0, -30.0, k / 6.0)
			var tip := L._polar(Vector2.ZERO, 22, ang)
			flower += F.path("M0 0 Q %s %s %s %s Q %s %s 0 0 Z" % [F.f(L._polar(Vector2.ZERO, 14, ang - 16.0).x), F.f(L._polar(Vector2.ZERO, 14, ang - 16.0).y),
				F.f(tip.x), F.f(tip.y), F.f(L._polar(Vector2.ZERO, 14, ang + 16.0).x), F.f(L._polar(Vector2.ZERO, 14, ang + 16.0).y)], c[1] if k % 2 == 0 else c[2], 1.4)
		flower += F.ellipse(Vector2(0, -4), Vector2(6, 4), c[4], 1.2)
		s += L._place(flower, p[0], p[1], 26)
	for p: Array in L._scatter(3, 83, 0.9):
		s += L._place(F.path("M0 10 Q -7 0 0 -12 Q 7 0 0 10 Z", c[1], 1.4) + F.line("M0 10 L0 20", c[3], 2.0), p[0] + 40.0, p[1] + 40.0, 22)
	return s


# Benjarong: five-colour enamel porcelain: little flower medallions outlined in gold on teal.
static func _svg_benjarong(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for j in 4:
		for i in 4:
			var at := Vector2(32 + i * 64 + (32 if j % 2 == 1 else 0), 32 + j * 64)
			var m := ""
			for k in 8:
				m += F.ellipse(L._polar(Vector2.ZERO, 13, k * 45.0), Vector2(5, 9), c[1] if k % 2 == 0 else c[2], 0.0, k * 45.0 + 90.0, "stroke=\"%s\" stroke-width=\"1.4\"" % c[4])
			m += F.circle(Vector2.ZERO, 6, c[3], 0.0, "stroke=\"%s\" stroke-width=\"1.4\"" % c[4])
			m += F.circle(Vector2.ZERO, 22, "none", 0.0, "stroke=\"%s\" stroke-width=\"1.6\"" % c[4])
			s += L._place(m, at.x, at.y, 24)
			s += L._place(L._star(Vector2.ZERO, 5, 0.4, 4, c[4], 0.0, 45.0), at.x + 32.0, at.y, 6)
	return s


# --- Vietnam --------------------------------------------------------------------------------------

# Lacquer and pearl: deep red-brown lacquer inlaid with pearly flowers and a bamboo sprig, framed
# in a fine gold line.
static func _tile_lacquer_pearl(c: PackedStringArray, cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var pearl := c[1]
	var sheen := L._mix(cols, 1, 2, 0.5)
	var o := Vector2(64, 64)
	if (cx + cy) % 2 == 0:
		for k in 5:
			var ang := k * 72.0 - 90.0
			s += F.ellipse(L._polar(o, 15, ang), Vector2(9, 15), pearl if k % 2 == 0 else sheen, 1.2, ang + 90.0)
		s += F.circle(o, 6, c[3], 1.2)
		s += F.line("M64 86 Q 60 100 70 114", c[3], 2.2)
	else:
		s += F.line("M30 110 Q 44 70 40 22", c[3], 3.2) + F.line("M40 60 L 70 52 M42 40 L 66 30 M36 84 L 60 80", c[3], 2.0)
		for leaf: Array in [[Vector2(78, 50), -20.0], [Vector2(74, 28), -35.0], [Vector2(66, 78), -10.0], [Vector2(56, 98), 15.0]]:
			s += F.ellipse(leaf[0], Vector2(13, 4.5), pearl if int(leaf[1]) % 2 == 0 else sheen, 1.0, leaf[1])
	s += F.line(F.poly([Vector2(6, 6), Vector2(122, 6), Vector2(122, 122), Vector2(6, 122)]), c[3], 1.6)
	return s


# Karst bay: jade water, rounded limestone islands crowned with green, wave lines and red-sailed junks.
static func _svg_karst_bay(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(6, 5, 0.9):
		s += L._place(F.line("M-14 0 q 7 -6 14 0 q 7 6 14 0", c[7], 1.6, "stroke-opacity=\"0.55\""), p[0], p[1], 16)
	for p: Array in L._scatter(3, 37, 0.7):
		var h := 26.0 + 14.0 * float(p[2])
		var rock := F.path("M-18 10 C -20 -10, -12 -%s, -2 -%s C 8 -%s, 16 -10, 18 10 Z" % [F.f(h), F.f(h), F.f(h * 0.9)], c[1], 2.0)
		rock += F.path("M-14 -%s C -8 -%s, 6 -%s, 10 -%s C 4 -%s, -6 -%s, -14 -%s Z" % [F.f(h * 0.62), F.f(h + 4.0), F.f(h + 3.0), F.f(h * 0.7), F.f(h * 0.8), F.f(h * 0.85), F.f(h * 0.62)], c[2], 1.6)
		rock += F.line("M-20 12 q 10 -4 20 0 q 10 4 20 0", c[7], 1.8)
		s += L._place(rock, p[0], p[1], h + 8)
	for p: Array in L._scatter(2, 91, 0.6):
		var junk := F.path("M-14 6 L 14 6 L 10 12 L -10 12 Z", c[4], 1.4)
		junk += F.path("M-2 6 L -2 -18 L 10 -14 L 12 4 Z", c[3], 1.4) + F.line("M-2 -12 L 11 -9 M-2 -6 L 11.5 -3", c[6], 1.0)
		s += L._place(junk, p[0] + 64.0, p[1] + 64.0, 22)
	return s


# Silk lanterns: rows of glowing lanterns in many colours, each ribbed with gold and tasselled.
static func _svg_silk_lanterns(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var fills := [c[1], c[2], c[3], c[4], c[5]]
	for j in 4:
		for i in 4:
			var at := Vector2(32 + i * 64 + (32 if j % 2 == 1 else 0), 32 + j * 64)
			var col: String = fills[(i + j * 2) % fills.size()]
			var lantern := F.line("M0 -26 V -18", c[6], 1.6) + F.rect(-6, -19, 12, 4, 1, c[7], 1.0)
			lantern += F.path("M0 -15 C 18 -12, 18 12, 0 15 C -18 12, -18 -12, 0 -15 Z", col, 1.8)
			lantern += F.line("M0 -15 C 8 -8, 8 8, 0 15 M0 -15 C -8 -8, -8 8, 0 15", c[7], 1.2, "stroke-opacity=\"0.8\"")
			lantern += F.rect(-5, 14, 10, 3, 1, c[7], 1.0) + F.line("M0 17 V 26", col, 2.2)
			s += L._place(lantern, at.x, at.y, 30)
	return s


# --- China ----------------------------------------------------------------------------------------

# Blue and white: a porcelain plate's double ring, curling cloud scrolls inside and lotus leaves in
# the corners, all in cobalt on white.
static func _tile_cloud_scroll(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var blue := c[1]
	var o := Vector2(64, 64)
	s += F.circle(o, 52, "none", 0.0, "stroke=\"%s\" stroke-width=\"3\"" % blue) + F.circle(o, 46, "none", 0.0, "stroke=\"%s\" stroke-width=\"1.4\"" % blue)
	var flip := 1.0 if (cx + cy) % 2 == 0 else -1.0
	var cloud := "M-22 6 C -30 6, -30 -8, -20 -8 C -20 -18, -6 -18, -6 -8 C -2 -16, 12 -14, 10 -4 C 20 -6, 24 6, 14 8 Z"
	s += "<g transform=\"translate(64 60) scale(%s 1)\">%s%s%s</g>" % [F.f(flip * 1.25), F.path(cloud, c[2], 2.4),
		F.line("M-18 -2 c 4 -6, 10 -2, 6 2 M-2 -8 c 4 -4, 8 0, 4 4", blue, 2.0), F.line("M-10 10 q 10 8 24 0", blue, 2.0)]
	for k in 3:
		s += F.circle(L._polar(o, 30, 120.0 + k * 30.0), 2.4, blue)
	for corner: Vector2 in [Vector2(0, 0), Vector2(128, 0), Vector2(0, 128), Vector2(128, 128)]:
		var inward := (o - corner).normalized()
		var ang := rad_to_deg(inward.angle())
		s += F.ellipse(corner + inward * 10.0, Vector2(12, 6), blue, 0.0, ang)
		s += F.ellipse(corner + inward * 10.0, Vector2(6, 2.5), c[0], 0.0, ang)
	return s


# Plum blossom: dark ink branches with five-petalled red and pink blossoms and buds on rice paper.
static func _svg_plum(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(2, 29, 0.6):
		var branch := F.line("M-60 30 L -30 10 L -10 16 L 20 -10 L 46 -16 M-30 10 L -24 -16 M20 -10 L 26 8", c[1], 5.0)
		branch += F.line("M-60 30 L -30 10 L -10 16 L 20 -10 L 46 -16", c[1], 2.0, "stroke-opacity=\"0.6\"")
		s += L._place(branch, p[0], p[1], 66, float(p[2]) * 360.0)
	for p: Array in L._scatter(5, 53, 0.9):
		var col := c[2] if float(p[2]) < 0.6 else c[4]
		var bloom := ""
		for k in 5:
			bloom += F.circle(L._polar(Vector2.ZERO, 5.5, k * 72.0 - 90.0), 5.2, col, 1.2)
		bloom += F.circle(Vector2.ZERO, 3.2, c[3])
		for k in 5:
			bloom += F.line(L._seg(Vector2.ZERO, L._polar(Vector2.ZERO, 6.5, k * 72.0 - 54.0)), c[1], 0.8)
		s += L._place(bloom, p[0], p[1], 12, float(p[2]) * 72.0)
	for p: Array in L._scatter(4, 77, 0.9):
		s += L._place(F.circle(Vector2.ZERO, 3.4, c[2], 1.0), p[0] + 20.0, p[1] + 12.0, 5)
	return s


# Carved cinnabar: red lacquer carved in deep concentric swirls, lit from the top left.
static func _px_cinnabar(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 4, 19, 0.6)
	var ring := fposmod(L._vd1 * 9.0 + L._h(L._vid, 3) * 0.5, 1.0)
	var lit := L._voff.normalized().dot(L.LIGHT)
	if ring < 0.22:
		return L._px(1, 0.75 + 0.15 * lit)
	if L._vd2 - L._vd1 < 0.03:
		return L._px(1, 0.7)
	return L._px(0, 0.95 + 0.1 * lit * (1.0 - ring))


# --- Italy ----------------------------------------------------------------------------------------

# Lemon majolica: a tin-glazed white tile in a cobalt frame with a scroll at each corner and a sprig
# of lemons and leaves in the middle, turning from tile to tile.
static func _tile_majolica(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(10, 10, 108, 108, 12, "none", 0.0, "stroke=\"%s\" stroke-width=\"5\"" % c[1])
	s += F.rect(17, 17, 94, 94, 9, "none", 0.0, "stroke=\"%s\" stroke-width=\"1.6\"" % c[1])
	for corner: Vector2 in [Vector2(17, 17), Vector2(111, 17), Vector2(17, 111), Vector2(111, 111)]:
		var inward := (Vector2(64, 64) - corner).normalized()
		var ang := rad_to_deg(inward.angle())
		s += F.line(L._arc(corner + inward * 9.0, 6.0, ang - 150.0, ang + 110.0), c[1], 2.4)
		s += F.circle(corner + inward * 9.0, 2.0, c[4])
	for k in 4:
		var mid: Vector2 = [Vector2(64, 13.5), Vector2(114.5, 64), Vector2(64, 114.5), Vector2(13.5, 64)][k]
		s += F.circle(mid, 2.2, c[7])
	var sprig := F.line("M-30 26 C -14 12, 2 2, 26 -20", c[5], 3.2)
	sprig += F.ellipse(Vector2(-14, -6), Vector2(15, 6), c[3], 1.6, -50.0) + F.line("M-24 4 L -4 -16", c[7], 1.0, "stroke-opacity=\"0.5\"")
	sprig += F.ellipse(Vector2(18, 12), Vector2(14, 5.5), c[3], 1.6, 28.0) + F.line("M6 6 L 30 18", c[7], 1.0, "stroke-opacity=\"0.5\"")
	sprig += F.ellipse(Vector2(-22, 16), Vector2(11, 4.5), c[3], 1.4, 70.0)
	for lemon: Array in [[Vector2(-6, 16), -25.0], [Vector2(12, -8), 20.0]]:
		var at: Vector2 = lemon[0]
		var rot: float = lemon[1]
		var tip := at + Vector2(cos(deg_to_rad(rot)), sin(deg_to_rad(rot))) * 16.0
		sprig += F.circle(tip, 3.0, c[2], 1.6)
		sprig += F.ellipse(at, Vector2(15, 11), c[2], 2.0, rot)
		sprig += F.ellipse(at + Vector2(3, 4), Vector2(10, 5), c[4], 0.0, rot, "fill-opacity=\"0.35\"")
		sprig += F.ellipse(at + Vector2(-5, -4), Vector2(5, 2.6), c[7], 0.0, rot, "fill-opacity=\"0.8\"")
	s += "<g transform=\"translate(64 64) rotate(%s)\">%s</g>" % [F.f(90.0 * ((cx + cy * 2) % 4)), sprig]
	return s


# Olive grove: silvery olive sprigs hung with green and black olives on a pale sage ground.
static func _svg_olive_branch(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(4, 23, 0.85):
		var sprig := F.line("M-36 10 C -14 4, 8 -2, 36 -10", c[1], 3.0)
		for k in 7:
			var t := 0.1 + k * 0.13
			var at := Vector2(lerpf(-36.0, 36.0, t), lerpf(10.0, -10.0, t))
			var up := 1.0 if k % 2 == 0 else -1.0
			sprig += F.ellipse(at + Vector2(3, -7 * up), Vector2(11, 3.4), c[2] if k % 3 != 1 else c[3], 1.4, -20.0 - 35.0 * up)
		for k in 3:
			var at := Vector2(-18.0 + k * 16.0, 13.0 - k * 5.0)
			sprig += F.line("M%s %s l0 -6" % [F.f(at.x), F.f(at.y - 4.0)], c[1], 1.4)
			sprig += F.ellipse(at, Vector2(4.6, 6.0), c[4] if (k + int(float(p[2]) * 10.0)) % 2 == 0 else c[5], 1.4, 15.0)
			sprig += F.circle(at + Vector2(-1.5, -2.0), 1.3, c[7], 0.0, "fill-opacity=\"0.7\"")
		s += L._place(sprig, p[0], p[1], 42, float(p[2]) * 360.0)
	return s


# Millefiori: glass canes cut across, each a little flower of petals and coloured rings set in the
# glass, with a sheen from the top left.
static func _px_millefiori(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 4, 47, 0.45)
	var d := L._vd1
	var gap := L._vd2 - L._vd1
	var lit := L._voff.normalized().dot(L.LIGHT)
	var pick := int(L._h(L._vid, 11) * 6.0)
	var petal := 2 + pick % 3
	var ring := 1 if pick % 2 == 0 else 5
	var ang := atan2(L._voff.y, L._voff.x)
	if gap < 0.04:
		return L._px(6, 0.9)
	if d < 0.09:
		return L._px(3 if petal != 3 else 1, 1.12)
	if d < 0.27 + 0.08 * cos(ang * 6.0 + L._h(L._vid, 3) * TAU):
		return L._px(petal, 1.0 + 0.1 * lit)
	if d < 0.38:
		return L._px(7, 1.0)
	if d < 0.47:
		return L._px(ring, 0.95 + 0.1 * lit)
	return L._px(0, 0.95 + 0.1 * maxf(lit, 0.0))


# --- France ---------------------------------------------------------------------------------------

# Toile: little pastoral pictures printed in one colour on cream, a different one on each tile: a
# cottage under a tree, a songbird on a branch, a basket of flowers and a sheep under a tree.
static func _tile_toile(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var ink := c[1]
	var tint := c[2]
	var outline := "stroke=\"%s\" stroke-width=\"1.8\"" % ink
	var pic := ""
	match (cx + cy * 2) % 4:
		0:
			pic += F.line("M18 98 C 44 92, 84 92, 110 98", ink, 2.2)
			pic += F.path("M38 96 L38 70 L56 56 L74 70 L74 96 Z", tint) + F.line("M38 96 L38 70 L56 56 L74 70 L74 96", ink, 2.2)
			pic += F.line("M33 73 L56 52 L79 73", ink, 3.0) + F.line("M64 62 L64 50 L70 50 L70 66", ink, 2.0)
			pic += F.rect(52, 80, 8, 16, 1, ink) + F.rect(42, 74, 7, 7, 1, "none", 0.0, outline) + F.rect(63, 74, 7, 7, 1, "none", 0.0, outline)
			pic += F.line("M92 97 L92 68 M92 78 L86 70 M92 74 L98 66", ink, 2.6)
			for blob: Vector3 in [Vector3(92, 56, 11), Vector3(83, 63, 8), Vector3(101, 63, 8), Vector3(92, 46, 7)]:
				pic += F.circle(Vector2(blob.x, blob.y), blob.z, tint, 0.0, outline)
			pic += F.line("M24 102 l2 -5 M30 103 l1 -5 M98 103 l2 -5 M104 102 l1 -4", ink, 1.4)
		1:
			pic += F.line("M16 86 C 40 78, 70 82, 112 66", ink, 3.0)
			for leaf: Vector3 in [Vector3(30, 78, -40.0), Vector3(48, 86, 30.0), Vector3(92, 66, -30.0), Vector3(104, 76, 40.0)]:
				pic += F.ellipse(Vector2(leaf.x, leaf.y), Vector2(9, 4), tint, 0.0, leaf.z, outline)
			for berry: Vector2 in [Vector2(40, 90), Vector2(44, 93), Vector2(98, 80)]:
				pic += F.circle(berry, 2.6, ink)
			pic += F.path("M48 66 L28 72 L34 62 Z", tint) + F.line("M48 66 L28 72 L34 62 Z", ink, 1.8)
			pic += F.ellipse(Vector2(60, 64), Vector2(16, 10), tint, 0.0, -12.0, outline)
			pic += F.circle(Vector2(75, 55), 7.0, tint, 0.0, outline) + F.circle(Vector2(77, 54), 1.6, ink)
			pic += F.path("M81 54 L90 56 L81 58 Z", ink) + F.line("M52 60 C 58 66, 66 66, 70 62", ink, 1.6)
			pic += F.line("M58 74 L56 82 M64 74 L64 82", ink, 1.6)
		2:
			pic += F.line(L._arc(Vector2(64, 84), 24, 180.0, 360.0), ink, 2.6)
			for flower: Vector3 in [Vector3(50, 74, 7), Vector3(64, 66, 8), Vector3(78, 74, 7), Vector3(57, 80, 5), Vector3(72, 80, 5)]:
				for k in 5:
					pic += F.circle(L._polar(Vector2(flower.x, flower.y), flower.z * 0.6, k * 72.0), flower.z * 0.5, tint, 0.0, "stroke=\"%s\" stroke-width=\"1.2\"" % ink)
				pic += F.circle(Vector2(flower.x, flower.y), flower.z * 0.35, ink)
			pic += F.ellipse(Vector2(40, 82), Vector2(8, 3.4), tint, 0.0, -30.0, outline) + F.ellipse(Vector2(88, 82), Vector2(8, 3.4), tint, 0.0, 30.0, outline)
			pic += F.path("M38 84 L90 84 L84 106 L44 106 Z", tint) + F.line("M38 84 L90 84 L84 106 L44 106 Z", ink, 2.0)
			pic += F.line("M41 91 L87 91 M43 98 L85 98 M52 84 L54 106 M64 84 L64 106 M76 84 L74 106", ink, 1.2)
		_:
			pic += F.line("M16 98 C 44 94, 84 94, 112 98", ink, 2.2)
			pic += F.line("M34 97 L34 64 M34 76 L28 68", ink, 2.6)
			for blob: Vector3 in [Vector3(34, 54, 11), Vector3(25, 62, 8), Vector3(43, 62, 8)]:
				pic += F.circle(Vector2(blob.x, blob.y), blob.z, tint, 0.0, outline)
			pic += F.line("M66 86 L66 96 M74 87 L74 96 M86 87 L86 96 M94 86 L94 96", ink, 2.0)
			for wool: Vector3 in [Vector3(68, 80, 7), Vector3(78, 76, 8), Vector3(88, 78, 7), Vector3(73, 85, 6), Vector3(85, 85, 6), Vector3(94, 82, 5)]:
				pic += F.circle(Vector2(wool.x, wool.y), wool.z, tint, 0.0, "stroke=\"%s\" stroke-width=\"1.4\"" % ink)
			pic += F.ellipse(Vector2(102, 76), Vector2(6, 4.5), ink, 0.0, -20.0) + F.line("M98 72 l-3 -4", ink, 1.6)
	s += pic
	s += F.rect(12, 12, 104, 104, 6, "none", 0.0, "stroke=\"%s\" stroke-width=\"1.2\" stroke-opacity=\"0.45\"" % ink)
	return s


# Lavender linen: bunches of lavender tied with a ribbon and loose buds on undyed linen.
static func _svg_lavender(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for k in 16:
		s += F.line("M0 %s H256" % F.f(k * 16.0 + 4.0), c[5], 1.0, "stroke-opacity=\"0.25\"")
		s += F.line("M%s 0 V256" % F.f(k * 16.0 + 10.0), c[5], 1.0, "stroke-opacity=\"0.18\"")
	for p: Array in L._scatter(3, 37, 0.8):
		var bunch := ""
		var root := Vector2(0, 22)
		for k in 5:
			var ang := -30.0 + k * 15.0
			var tip := L._polar(root, 46.0, -90.0 + ang)
			bunch += F.line(L._seg(root, tip), c[2], 2.2)
			for n in 6:
				var at := root.lerp(tip, 0.55 + n * 0.08)
				bunch += F.ellipse(at, Vector2(3.0, 4.6), c[1] if n % 2 == 0 else c[3], 1.0, ang)
		bunch += F.line("M0 22 C -10 28, -14 36, -8 42 M0 22 C 10 28, 12 36, 6 44", c[4], 2.6)
		bunch += F.ellipse(root, Vector2(7, 4), c[4], 1.4)
		s += L._place(bunch, p[0], p[1], 58, float(p[2]) * 360.0)
	for p: Array in L._scatter(6, 61, 0.9):
		s += L._place(F.ellipse(Vector2.ZERO, Vector2(2.4, 3.8), c[1], 0.8, float(p[2]) * 180.0), p[0], p[1], 5)
	return s


# Provence print: a small all-over print of flower medallions, leafy sprigs and dots, like a printed
# cotton tablecloth.
static func _svg_provence_print(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(6, 17, 0.3):
		var m := ""
		for k in 8:
			m += F.ellipse(L._polar(Vector2.ZERO, 7.0, k * 45.0), Vector2(5.0, 2.6), c[1], 1.0, k * 45.0)
		m += F.circle(Vector2.ZERO, 4.2, c[2], 1.0) + F.circle(Vector2.ZERO, 1.7, c[4])
		s += L._place(m, p[0], p[1], 14, float(p[2]) * 45.0)
	for p: Array in L._scatter(6, 43, 0.4):
		var sprig := F.line("M-8 6 Q 0 0, 8 -6", c[3], 1.6) + F.ellipse(Vector2(-3, 1), Vector2(3.8, 1.9), c[3], 0.0, -40.0) + F.ellipse(Vector2(4, -3), Vector2(3.8, 1.9), c[3], 0.0, -40.0)
		s += L._place(sprig, p[0] + 21.0, p[1] + 21.0, 12, float(p[2]) * 360.0)
	for p: Array in L._scatter(12, 71, 0.6):
		s += L._place(F.circle(Vector2.ZERO, 1.8, c[5]), p[0], p[1], 3)
	return s


# --- Spain ----------------------------------------------------------------------------------------

# Star azulejos: Andalusian tiles with an eight-pointed star in a cobalt octagon, a small green star
# and rosette in its heart and quarter stars in the corners (whole stars where four tiles meet), all
# between dark raised lines.
static func _tile_star_azulejo(c: PackedStringArray, _cols: Array, _cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var o := Vector2(64, 64)
	var lines := "stroke=\"%s\" stroke-width=\"2.4\" stroke-linejoin=\"round\"" % c[5]
	for corner: Vector2 in [Vector2(0, 0), Vector2(128, 0), Vector2(0, 128), Vector2(128, 128)]:
		s += F.path(F.poly(F.star_points(corner, 30.0, 0.62, 8, 22.5)), c[3], 0.0, lines)
		s += F.circle(corner, 10.0, c[2], 0.0, lines)
	for k in 4:
		var mid: Vector2 = [Vector2(64, 0), Vector2(128, 64), Vector2(64, 128), Vector2(0, 64)][k]
		s += F.path(F.poly([mid + Vector2(-9, 0).rotated(k * PI / 2.0), mid + Vector2(0, 9).rotated(k * PI / 2.0), mid + Vector2(9, 0).rotated(k * PI / 2.0)]), c[1], 0.0, lines)
	var octagon: Array = []
	for k in 8:
		octagon.append(L._polar(o, 42.0, 22.5 + k * 45.0))
	s += F.path(F.poly(octagon), c[1], 0.0, lines)
	s += F.path(F.poly(F.star_points(o, 36.0, 0.6, 8, 22.5)), c[2], 0.0, lines)
	s += F.path(F.poly(F.star_points(o, 19.0, 0.55, 8, 0.0)), c[3], 0.0, lines)
	s += F.circle(o, 7.0, c[0], 0.0, lines) + F.circle(o, 2.6, c[4])
	return s


# Orange grove: oranges among glossy leaves and white orange blossom on warm cream.
static func _svg_oranges(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(4, 29, 0.85):
		var g := ""
		for k in 4:
			var ang := 30.0 + k * 90.0 + float(p[2]) * 40.0
			var at := L._polar(Vector2.ZERO, 17.0, ang)
			g += F.ellipse(at, Vector2(14, 6), c[2], 1.6, ang) + F.line(L._seg(L._polar(at, 10.0, ang + 180.0), L._polar(at, 10.0, ang)), c[7], 1.0, "stroke-opacity=\"0.4\"")
		g += F.circle(Vector2(-4, 4), 13.0, c[1], 2.0) + F.circle(Vector2(-8, -1), 3.5, c[7], 0.0, "fill-opacity=\"0.55\"")
		g += F.circle(Vector2(12, 11), 10.0, c[1], 2.0) + F.circle(Vector2(9, 8), 2.6, c[7], 0.0, "fill-opacity=\"0.55\"")
		g += F.circle(Vector2(-4, -8), 2.2, c[2]) + F.circle(Vector2(12, 1.5), 1.8, c[2])
		for k in 5:
			g += F.circle(L._polar(Vector2(15, -15), 4.2, k * 72.0), 3.4, c[3], 1.0)
		g += F.circle(Vector2(15, -15), 2.2, c[4])
		s += L._place(g, p[0], p[1], 36, float(p[2]) * 360.0)
	for p: Array in L._scatter(5, 83, 0.9):
		var bloom := ""
		for k in 5:
			bloom += F.circle(L._polar(Vector2.ZERO, 3.4, k * 72.0), 2.8, c[3], 0.8)
		s += L._place(bloom + F.circle(Vector2.ZERO, 1.6, c[4]), p[0] + 25.0, p[1] + 25.0, 8)
	return s


# Silk shawl: big embroidered roses, buds and leaves on silk with a soft sheen running across it.
static func _svg_manton(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for k in 9:
		s += F.line("M%s -10 L %s 266" % [F.f(k * 32.0 - 40.0), F.f(k * 32.0 + 30.0)], c[7], 7.0, "stroke-opacity=\"0.07\"")
	for p: Array in L._scatter(3, 53, 0.7):
		var g := ""
		for k in 3:
			var ang := 200.0 + k * 70.0 + float(p[2]) * 60.0
			g += F.ellipse(L._polar(Vector2.ZERO, 26.0, ang), Vector2(13, 5.5), c[4], 1.4, ang)
		g += F.circle(Vector2.ZERO, 19.0, c[1], 1.8)
		for k in 6:
			g += F.line(L._arc(Vector2.ZERO, 13.0 - (k % 3) * 3.5, k * 60.0, k * 60.0 + 80.0), c[2], 2.4)
		g += F.circle(Vector2.ZERO, 5.0, c[2]) + F.line(L._arc(Vector2(-2, -2), 9.0, 200.0, 300.0), c[3], 2.0)
		g += F.circle(L._polar(Vector2.ZERO, 31.0, 30.0 + float(p[2]) * 60.0), 6.5, c[3], 1.4)
		s += L._place(g, p[0], p[1], 40, float(p[2]) * 360.0)
	for p: Array in L._scatter(5, 19, 0.8):
		var bloom := ""
		for k in 5:
			bloom += F.circle(L._polar(Vector2.ZERO, 3.6, k * 72.0), 3.0, c[5], 0.8)
		s += L._place(bloom + F.circle(Vector2.ZERO, 1.6, c[3]), p[0] + 25.0, p[1] + 25.0, 8)
	return s


# --- United Kingdom -------------------------------------------------------------------------------

# Highland plaid: a woven check of broad and narrow bands crossing at right angles, mirrored about
# each pivot, with the twill's fine diagonal where the warp and weft colours mix.
static func _px_plaid(u: float, v: float, x: int, y: int) -> int:
	var su := _plaid_band(u)
	var sv := _plaid_band(v)
	if su == sv:
		return L._px(su, 1.0)
	var twill := ((x + y) / 3) % 2 == 0
	return L._px(su if twill else sv, 0.94 if twill else 1.03)


## The sett: which colour slot runs at `t` (0..1) across the texture (two mirrored repeats).
static func _plaid_band(t: float) -> int:
	var p := fposmod(t * 2.0, 1.0)
	var m := p if p < 0.5 else 1.0 - p
	if m < 0.025:
		return 4
	if m < 0.16:
		return 2
	if m < 0.19:
		return 0
	if m < 0.29:
		return 3
	if m < 0.305:
		return 7
	if m < 0.44:
		return 0
	if m < 0.46:
		return 1
	return 0


# Chintz: big cabbage roses in pinks with leaves and little blue flowers on cream.
static func _svg_chintz(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(3, 67, 0.75):
		var g := ""
		for k in 4:
			var ang := 20.0 + k * 90.0 + float(p[2]) * 50.0
			g += F.ellipse(L._polar(Vector2.ZERO, 27.0, ang), Vector2(14, 6), c[4], 1.4, ang) + F.line(L._seg(L._polar(Vector2.ZERO, 18.0, ang), L._polar(Vector2.ZERO, 37.0, ang)), c[0], 1.0, "stroke-opacity=\"0.5\"")
		g += F.circle(Vector2.ZERO, 20.0, c[1], 1.8)
		for k in 7:
			g += F.line(L._arc(Vector2(0, 2), 15.0 - (k % 3) * 4.0, k * 52.0, k * 52.0 + 70.0), c[2], 2.6)
		g += F.circle(Vector2(0, 1), 5.5, c[2]) + F.line(L._arc(Vector2(-3, -3), 11.0, 200.0, 290.0), c[7], 2.0, "stroke-opacity=\"0.7\"")
		g += F.circle(L._polar(Vector2.ZERO, 30.0, 300.0 + float(p[2]) * 40.0), 7.0, c[1], 1.4) + F.circle(L._polar(Vector2.ZERO, 30.0, 300.0 + float(p[2]) * 40.0), 3.0, c[2])
		s += L._place(g, p[0], p[1], 42, float(p[2]) * 360.0)
	for p: Array in L._scatter(5, 7, 0.8):
		var bloom := ""
		for k in 5:
			bloom += F.circle(L._polar(Vector2.ZERO, 3.6, k * 72.0), 3.0, c[3], 0.8)
		s += L._place(bloom + F.circle(Vector2.ZERO, 1.6, c[5]), p[0] + 25.0, p[1] + 25.0, 8)
	return s


# China sprig: little sprays of rosebuds, leaves and forget-me-nots scattered on white bone china.
static func _svg_china_sprig(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(4, 101, 0.7):
		var g := F.line("M-14 10 C -6 4, 2 -2, 12 -10", c[2], 1.8)
		g += F.ellipse(Vector2(-6, 2), Vector2(6, 2.6), c[2], 0.0, -40.0) + F.ellipse(Vector2(4, -2), Vector2(6, 2.6), c[2], 0.0, 30.0)
		g += F.circle(Vector2(12, -10), 6.0, c[1], 1.2) + F.line(L._arc(Vector2(12, -9), 3.0, 180.0, 330.0), c[4], 1.4)
		g += F.circle(Vector2(-12, 12), 3.2, c[3], 0.8) + F.circle(Vector2(-12, 12), 1.2, c[5])
		s += L._place(g, p[0], p[1], 22, float(p[2]) * 360.0)
	for p: Array in L._scatter(6, 31, 0.9):
		s += L._place(F.circle(Vector2.ZERO, 1.6, c[5]), p[0] + 21.0, p[1] + 21.0, 3)
	return s


# --- Germany --------------------------------------------------------------------------------------

# Folk flowers: painted-furniture flowers on cream: a red tulip or a round rose between green leaves,
# little blue flowers and white dots, in a painted frame with dotted corners.
static func _tile_folk_flowers(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(15, 15, 98, 98, 14, "none", 0.0, "stroke=\"%s\" stroke-width=\"3\"" % c[1])
	for corner: Vector2 in [Vector2(22, 22), Vector2(106, 22), Vector2(22, 106), Vector2(106, 106)]:
		s += F.circle(corner, 3.2, c[5], 1.0)
	var o := Vector2(64, 66)
	s += F.line("M64 104 C 62 90, 66 80, 64 70", c[3], 3.0)
	for side: float in [-1.0, 1.0]:
		s += F.path("M64 98 C %s 92, %s 78, %s 70 C %s 82, %s 92, 64 98 Z" % [F.f(64 + side * 14), F.f(64 + side * 30), F.f(64 + side * 28),
			F.f(64 + side * 18), F.f(64 + side * 8)], c[3], 1.6)
		for k in 3:
			var at := Vector2(64 + side * (30 + k * 3), 46 + k * 18)
			for n in 5:
				s += F.circle(L._polar(at, 3.2, n * 72.0), 2.6, c[4], 0.8)
			s += F.circle(at, 1.4, c[7])
	if (cx + cy) % 2 == 0:
		s += F.path("M50 46 C 50 62, 56 72, 64 72 C 72 72, 78 62, 78 46 L 71 54 L 64 40 L 57 54 Z", c[2], 2.0)
		s += F.line("M58 60 C 60 66, 68 66, 70 60", c[7], 1.6, "stroke-opacity=\"0.7\"")
	else:
		s += F.circle(Vector2(64, 56), 15.0, c[2], 2.0)
		for k in 3:
			s += F.line(L._arc(Vector2(64, 57), 11.0 - k * 3.5, 150.0 + k * 40.0, 330.0 + k * 40.0), c[7], 1.6, "stroke-opacity=\"0.6\"")
		s += F.circle(Vector2(64, 56), 3.5, c[5])
	for p: Vector2 in [Vector2(40, 30), Vector2(88, 30), Vector2(64, 24), Vector2(38, 96), Vector2(90, 96)]:
		s += F.circle(p, 1.8, c[7], 0.6)
	return s


# Fir forest: little fir trees of stacked green tiers with pine cones and moss dots on dark moss.
static func _svg_firs(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(5, 93, 0.85):
		var t := ""
		t += F.rect(-2.5, 10, 5, 8, 1, c[4], 1.0)
		for k in 3:
			var w := 16.0 - k * 4.0
			var y := 12.0 - k * 9.0
			t += F.path("M%s %s L 0 %s L %s %s Z" % [F.f(-w), F.f(y), F.f(y - 14.0), F.f(w), F.f(y)], c[1] if k % 2 == 0 else c[2], 1.6)
		s += L._place(t, p[0], p[1], 26, (float(p[2]) - 0.5) * 30.0, 0.9 + float(p[2]) * 0.3)
	for p: Array in L._scatter(6, 37, 0.9):
		var cone := F.ellipse(Vector2.ZERO, Vector2(3.4, 5.0), c[4], 1.0) + F.line("M-2 -2 L 2 0 M-2 1 L 2 3", c[5], 0.8)
		s += L._place(cone, p[0] + 21.0, p[1] + 21.0, 7, float(p[2]) * 90.0)
	for p: Array in L._scatter(9, 59, 0.9):
		s += L._place(F.circle(Vector2.ZERO, 1.6, c[3]), p[0], p[1], 3)
	return s


# Chip carving: rosettes of little triangular facets cut into pale lime wood, each facet lit or in
# shade by the way it faces, between plain wood with a fine grain.
static func _px_chip_carving(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 5, 61, 0.3)
	var d := L._vd1
	var grain := 0.95 + 0.06 * L._fbm(u, v, 6, 2, 13)
	if d > 0.44:
		return L._px(0, grain)
	if d > 0.4:
		return L._px(6, 0.6)
	var ang := atan2(L._voff.y, L._voff.x)
	var sector := floorf((ang + PI) / (TAU / 6.0))
	var mid := -PI + (sector + 0.5) * TAU / 6.0
	var lit := Vector2(cos(mid), sin(mid)).dot(L.LIGHT)
	var border := TAU / 12.0 - absf(fposmod(ang + PI, TAU / 6.0) - TAU / 12.0)
	if border * d < 0.012 or d < 0.03:
		return L._px(1, 1.08)
	var depth := 1.0 - d / 0.4
	return L._px(0, 0.84 + 0.38 * lit * (0.35 + depth))


# --- Netherlands ----------------------------------------------------------------------------------

# Delft tiles: white tiles painted in blue with a little picture in a double ring (a windmill, a
# sailing ship, a tulip or a gabled house by a bridge) and a curl in each corner.
static func _tile_delft(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var blue := c[1]
	var wash := c[2]
	var o := Vector2(64, 64)
	s += F.circle(o, 40, "none", 0.0, "stroke=\"%s\" stroke-width=\"2.6\"" % blue) + F.circle(o, 36, "none", 0.0, "stroke=\"%s\" stroke-width=\"1\"" % blue)
	for corner: Vector2 in [Vector2(0, 0), Vector2(128, 0), Vector2(0, 128), Vector2(128, 128)]:
		var inward := (o - corner).normalized()
		var ang := rad_to_deg(inward.angle())
		s += F.line(L._arc(corner + inward * 18.0, 7.0, ang + 60.0, ang + 300.0), blue, 2.4)
		s += F.circle(corner + inward * 18.0, 2.2, blue)
		s += F.line(L._seg(corner + inward * 6.0, corner + inward * 11.0), blue, 2.0)
	var pic := ""
	match (cx + cy * 2) % 4:
		0:
			pic += F.path("M56 86 L59 56 L69 56 L72 86 Z", wash) + F.line("M56 86 L59 56 L69 56 L72 86 Z", blue, 2.0)
			pic += F.path("M57 56 Q 64 48, 71 56 Z", blue)
			for k in 4:
				var ang := 45.0 + k * 90.0
				var tip := L._polar(Vector2(64, 54), 22.0, ang)
				pic += F.line(L._seg(Vector2(64, 54), tip), blue, 2.2)
				pic += F.path(F.poly([L._polar(Vector2(64, 54), 8.0, ang - 8.0), L._polar(Vector2(64, 54), 21.0, ang - 6.0), L._polar(Vector2(64, 54), 21.0, ang + 10.0), L._polar(Vector2(64, 54), 8.0, ang + 14.0)]), wash) + F.line(F.poly([L._polar(Vector2(64, 54), 8.0, ang - 8.0), L._polar(Vector2(64, 54), 21.0, ang - 6.0), L._polar(Vector2(64, 54), 21.0, ang + 10.0), L._polar(Vector2(64, 54), 8.0, ang + 14.0)]), blue, 1.2)
			pic += F.line("M36 88 C 50 84, 78 84, 92 88", blue, 2.0) + F.rect(62, 76, 5, 10, 1, blue)
		1:
			pic += F.line("M32 82 C 44 78, 54 86, 64 82 C 74 78, 84 86, 96 82", blue, 2.0)
			pic += F.path("M42 72 L86 72 L80 80 L48 80 Z", wash) + F.line("M42 72 L86 72 L80 80 L48 80 Z", blue, 2.0)
			pic += F.line("M64 72 L64 36 M54 72 L54 46", blue, 2.0)
			pic += F.path("M66 38 Q 80 50, 66 68 Z", wash) + F.line("M66 38 Q 80 50, 66 68 Z", blue, 1.6)
			pic += F.path("M56 48 Q 44 58, 56 68 Z", wash) + F.line("M56 48 Q 44 58, 56 68 Z", blue, 1.6)
			pic += F.path("M64 36 L72 39 L64 42 Z", blue)
		2:
			pic += F.line("M64 92 C 63 80, 65 70, 64 60", blue, 2.4)
			pic += F.path("M64 88 C 50 82, 46 70, 50 62 C 56 70, 60 80, 64 88 Z", wash) + F.line("M64 88 C 50 82, 46 70, 50 62 C 56 70, 60 80, 64 88 Z", blue, 1.6)
			pic += F.path("M64 84 C 78 78, 82 68, 80 60 C 72 68, 68 76, 64 84 Z", wash) + F.line("M64 84 C 78 78, 82 68, 80 60 C 72 68, 68 76, 64 84 Z", blue, 1.6)
			pic += F.path("M52 46 L58 54 L64 42 L70 54 L76 46 C 78 62, 70 66, 64 66 C 58 66, 50 62, 52 46 Z", wash) + F.line("M52 46 L58 54 L64 42 L70 54 L76 46 C 78 62, 70 66, 64 66 C 58 66, 50 62, 52 46 Z", blue, 2.0)
		_:
			pic += F.path("M44 84 L44 58 L52 50 L60 58 L60 84 Z", wash) + F.line("M44 84 L44 58 L52 50 L60 58 L60 84 Z", blue, 2.0)
			pic += F.rect(49, 74, 6, 10, 1, blue) + F.rect(48, 62, 3.5, 5, 0.5, blue) + F.rect(53, 62, 3.5, 5, 0.5, blue)
			pic += F.line("M60 84 C 68 74, 80 74, 88 84 M60 84 L92 84", blue, 2.2)
			pic += F.line("M30 90 C 46 88, 82 88, 98 90", blue, 1.6)
	s += pic
	return s


# Tulip fields: rows of tulips in bands of red, yellow, pink and purple, with green leaves between.
static func _svg_tulips(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var colours := [c[1], c[2], c[3], c[5]]
	for row in 8:
		var y := 16.0 + row * 32.0
		var col: String = colours[(row / 2) % colours.size()]
		for k in 9:
			var x := k * 32.0 + (16.0 if row % 2 == 1 else 0.0) + (L._h(row, k) - 0.5) * 6.0
			var t := F.line("M0 10 L0 -2", c[4], 2.2) + F.ellipse(Vector2(-5, 6), Vector2(6, 2.4), c[4], 0.0, -60.0) + F.ellipse(Vector2(5, 7), Vector2(6, 2.4), c[4], 0.0, 60.0)
			t += F.path("M-6 -12 L-3 -7 L0 -13 L3 -7 L6 -12 C 7 -3, 3 0, 0 0 C -3 0, -7 -3, -6 -12 Z", col, 1.4)
			s += L._place(t, x, y, 16)
	return s


# Stroopwafel: a pressed waffle of little raised diamonds between grooves, a lighter sheen on each.
static func _px_waffle(u: float, v: float, _x: int, _y: int) -> int:
	var a := (u + v) * 9.0
	var b := (u - v) * 9.0
	var fa := fposmod(a, 1.0)
	var fb := fposmod(b, 1.0)
	var groove := minf(minf(fa, 1.0 - fa), minf(fb, 1.0 - fb))
	if groove < 0.1:
		return L._px(1, 0.85 + groove * 2.0)
	var lit := (0.5 - fa) * 0.35 + (0.5 - fb) * 0.1
	return L._px(0, 0.98 + lit)


# --- Ireland --------------------------------------------------------------------------------------

# Aran knit: cream wool with a twisted rope cable down the middle (or a diamond with bobbles inside),
# honeycomb columns either side and purl ribs, shaded like raised stitches.
static func _tile_aran(c: PackedStringArray, _cols: Array, cx: int, _cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var shade := c[1]
	var light := c[2]
	var yarn := c[3]
	for x: float in [20.0, 108.0]:
		s += F.line("M%s 6 V122" % F.f(x), shade, 3.0, "stroke-opacity=\"0.55\"")
	for side: float in [-1.0, 1.0]:
		var cx0 := 64.0 + side * 30.0
		for k in 7:
			var y := 10.0 + k * 18.0
			var d := "M%s %s L %s %s L %s %s L %s %s Z" % [F.f(cx0), F.f(y - 9.0), F.f(cx0 + 7.0), F.f(y), F.f(cx0), F.f(y + 9.0), F.f(cx0 - 7.0), F.f(y)]
			s += F.path(d, yarn) + F.line(d, shade, 1.6)
			s += F.circle(Vector2(cx0 - 1.5, y - 2.0), 1.6, light)
	if cx % 2 == 0:
		for k in 8:
			var y := 6.0 + k * 16.0
			s += F.ellipse(Vector2(64, y), Vector2(13, 7.5), yarn, 0.0, -35.0, "stroke=\"%s\" stroke-width=\"2\"" % shade)
			s += F.ellipse(Vector2(60, y - 2), Vector2(6, 2.2), light, 0.0, -35.0, "fill-opacity=\"0.8\"")
	else:
		var d := "M64 10 L 82 40 L 64 70 L 46 40 Z M64 70 L 82 100 L 64 130 L 46 100 Z"
		s += F.line(d, shade, 8.0) + F.line(d, yarn, 5.0)
		for p: Vector2 in [Vector2(64, 40), Vector2(64, 100)]:
			s += F.circle(p, 6.0, yarn, 0.0, "stroke=\"%s\" stroke-width=\"2\"" % shade) + F.circle(p + Vector2(-2, -2), 2.0, light)
	return s


# Green patchwork: fields in different greens (and one of barley) seen from above, divided by grey
# dry-stone walls, with white sheep dotted about.
static func _px_stone_fields(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 4, 83, 0.85)
	var gap := L._vd2 - L._vd1
	if gap < 0.045:
		var stone := L._h(int(u * 90.0), int(v * 90.0))
		return L._px(3, 0.85 + 0.3 * stone)
	if gap < 0.06:
		return L._px(6, 0.7)
	var field := int(L._h(L._vid, 5) * 7.0)
	var slot: int = [0, 1, 2, 0, 1, 4, 2][field]
	var sheep_at := Vector2(L._h(L._vid, 9) - 0.5, L._h(L._vid, 13) - 0.5) * 0.5
	if L._h(L._vid, 21) < 0.6 and (L._voff - sheep_at).length() < 0.06:
		return L._px(7, 1.0)
	var furrow := 0.96 + 0.06 * sin((u * cos(L._vid * 1.3) + v * sin(L._vid * 1.3)) * 140.0)
	return L._px(slot, furrow)


# Green marble: serpentine stone with soft cloudy greens and dark winding veins.
static func _px_serpentine(u: float, v: float, _x: int, _y: int) -> int:
	var warp := L._fbm(u, v, 3, 4, 31)
	var band := fposmod((u * 0.7 + v * 0.3) * 4.0 + warp * 3.0, 1.0)
	var cloud := L._fbm(u, v, 5, 3, 7)
	if absf(band - 0.5) < 0.035:
		return L._px(1, 0.95 + 0.1 * cloud)
	if absf(band - 0.2) < 0.012:
		return L._px(1, 1.1)
	if cloud > 0.6:
		return L._px(2, 0.95 + 0.1 * cloud)
	return L._px(0, 0.92 + 0.16 * cloud)


# --- Türkiye --------------------------------------------------------------------------------------

# Iznik tiles: glazed white tiles with a red tulip between curling serrated leaves, cobalt carnation
# fans and turquoise blossoms, in a cobalt border dotted with turquoise; the spray mirrors from tile
# to tile.
static func _tile_iznik(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(9, 9, 110, 110, 8, "none", 0.0, "stroke=\"%s\" stroke-width=\"6\"" % c[1])
	for k in 12:
		var t := (k + 0.5) / 12.0
		for p: Vector2 in [Vector2(9 + t * 110, 9), Vector2(9 + t * 110, 119), Vector2(9, 9 + t * 110), Vector2(119, 9 + t * 110)]:
			s += F.circle(p, 1.5, c[2])
	var flip := -1.0 if (cx + cy) % 2 == 1 else 1.0
	var g := ""
	g += F.line("M0 46 C 2 30, -2 18, 0 6", c[4], 3.0)
	for side: float in [-1.0, 1.0]:
		var leaf := "M0 40 C %s 30, %s 8, %s -14 C %s 4, %s 22, 0 40 Z" % [F.f(side * 10.0), F.f(side * 26.0), F.f(side * 30.0), F.f(side * 18.0), F.f(side * 8.0)]
		g += F.path(leaf, c[4], 1.6)
		g += F.line("M%s 30 l%s -3 M%s 18 l%s -3 M%s 6 l%s -3" % [F.f(side * 12.0), F.f(side * 4.0), F.f(side * 19.0), F.f(side * 4.0), F.f(side * 24.0), F.f(side * 4.0)], c[0], 1.4)
		var fan := ""
		for k in 5:
			var ang := -60.0 + k * 30.0
			fan += F.ellipse(L._polar(Vector2.ZERO, 7.0, ang - 90.0), Vector2(3.0, 7.0), c[1], 1.0, ang)
		g += "<g transform=\"translate(%s 18) rotate(%s)\">%s%s</g>" % [F.f(side * 34.0), F.f(side * 30.0), fan, F.circle(Vector2(0, 2), 3.0, c[3], 1.0)]
		for k in 5:
			g += F.circle(L._polar(Vector2(side * 22.0, 40.0), 4.0, k * 72.0), 3.2, c[2], 0.8)
		g += F.circle(Vector2(side * 22.0, 40.0), 2.0, c[3])
	g += F.path("M-12 -2 C -14 -18, -8 -28, 0 -32 C 8 -28, 14 -18, 12 -2 C 6 2, -6 2, -12 -2 Z", c[3], 2.0)
	g += F.line("M-4 -26 C -6 -16, -4 -8, 0 -2 M4 -26 C 6 -16, 4 -8, 0 -2", c[0], 1.2, "stroke-opacity=\"0.6\"")
	s += "<g transform=\"translate(64 66) scale(%s 1)\">%s</g>" % [F.f(flip), g]
	return s


# Kilim: a flat-woven rug of stepped diamonds in madder red, cream, indigo and ochre with dark
# outlines, rows offset, zigzag bands between them.
static func _px_kilim(u: float, v: float, _x: int, _y: int) -> int:
	var cols := 4.0
	var rows := 4.0
	var gx := u * cols
	var gy := v * rows
	var row := floorf(gy)
	var lx := fposmod(gx + (0.5 if int(row) % 2 == 1 else 0.0), 1.0) - 0.5
	var ly := fposmod(gy, 1.0) - 0.5
	var step := 0.0625
	var d := floorf(absf(lx) / step) * step + floorf(absf(ly) / step) * step
	if absf(ly) > 0.42:
		var zig := absf(fposmod(u * 32.0, 2.0) - 1.0) * 0.06
		return L._px(3 if absf(absf(ly) - 0.46) < zig else 0, 1.0)
	if d < 0.08:
		return L._px(3, 1.0)
	if d < 0.16:
		return L._px(4, 1.0)
	if d < 0.2:
		return L._px(1, 1.0)
	if d < 0.3:
		return L._px(2, 1.0)
	if d < 0.34:
		return L._px(4, 1.0)
	if d < 0.4:
		return L._px(1, 1.0)
	return L._px(0, 0.96 + 0.06 * L._h(int(u * 128.0), int(v * 128.0)))


# Hammered copper: a metal sheet beaten into little round dimples, each catching the light on its
# far side, with a fine engraved band now and then.
static func _px_hammered(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 9, 71, 0.8)
	var lit := -L._voff.normalized().dot(L.LIGHT) * clampf(L._vd1 * 2.2, 0.0, 1.0)
	var rim := L._vd2 - L._vd1
	if absf(fposmod(v * 3.0, 1.0) - 0.5) < 0.012:
		return L._px(1, 0.8)
	if rim < 0.05:
		return L._px(0, 1.12)
	return L._px(0, 0.95 + 0.22 * lit)


# --- Peru -----------------------------------------------------------------------------------------

# Llama weave: a tile woven like a market blanket: a striped band of little diamonds along the top
# and the bottom, and between them a coloured panel with a cream llama in a saddle blanket and ear
# tassels, facing the other way on the next tile.
static func _tile_llama_weave(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for top: float in [8.0, 100.0]:
		s += F.rect(8, top, 112, 4, 0, c[4])
		s += F.rect(8, top + 16, 112, 4, 0, c[4])
		for k in 7:
			var o := Vector2(16.0 + k * 16.0, top + 10.0)
			s += F.path(F.poly([o + Vector2(0, -5), o + Vector2(6, 0), o + Vector2(0, 5), o + Vector2(-6, 0)]), c[2] if k % 2 == 0 else c[1], 1.2)
			s += F.circle(o, 1.6, c[5])
	var flip := -1.0 if (cx + cy) % 2 == 1 else 1.0
	s += F.rect(8, 30, 112, 68, 0, c[1] if (cx + cy) % 2 == 0 else c[3])
	for p: Vector2 in [Vector2(20, 42), Vector2(108, 42), Vector2(20, 86), Vector2(108, 86)]:
		s += F.path(F.poly([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), c[2], 1.0)
		s += F.path(F.poly([p + Vector2(0, -2.5), p + Vector2(2.5, 0), p + Vector2(0, 2.5), p + Vector2(-2.5, 0)]), c[5])
	# The llama: blocky like a woven figure, drawn once in ink a little fatter, then in wool.
	var shapes := [[-30.0, -6.0, 8.0, 9.0, 4.0], [-26.0, -10.0, 40.0, 20.0, 9.0], [6.0, -32.0, 10.0, 30.0, 4.0], [6.0, -38.0, 20.0, 10.0, 5.0],
		[8.0, -46.0, 4.0, 10.0, 2.0], [14.0, -45.0, 4.0, 9.0, 2.0], [-22.0, 4.0, 6.0, 24.0, 2.0], [-12.0, 4.0, 6.0, 24.0, 2.0], [2.0, 4.0, 6.0, 24.0, 2.0],
		[10.0, 4.0, 6.0, 24.0, 2.0]]
	var g := ""
	for r: Array in shapes:
		g += F.rect(r[0], r[1], r[2], r[3], r[4], F.INK, 5.0)
	for r: Array in shapes:
		g += F.rect(r[0], r[1], r[2], r[3], r[4], c[7])
	g += F.rect(-17, -13, 24, 12, 3, c[2], 1.6)
	g += F.line("M-14 -7 l4 -3 l4 3 l4 -3 l4 3 l4 -3", c[4], 1.8)
	g += F.circle(Vector2(10, -47), 3.6, c[4], 1.2) + F.circle(Vector2(16, -46), 3.6, c[2], 1.2)
	g += F.circle(Vector2(20, -34), 1.9, F.INK)
	s += "<g transform=\"translate(64 70) scale(%s 0.85)\">%s</g>" % [F.f(0.85 * flip), g]
	return s


# Manta stripes: a hand-woven market blanket: broad bands of colour between fine stripes, a row of
# little diamonds and a zigzag, with the over-and-under grain of the weave.
static func _px_manta(u: float, v: float, x: int, y: int) -> int:
	var t := fposmod(v * 4.0, 1.0)
	var weave := 0.95 + 0.07 * float(((x >> 1) + (y >> 1)) % 2)
	if t < 0.22:
		return L._px(0, weave)
	if t < 0.25:
		return L._px(1, weave)
	if t < 0.28:
		return L._px(2, weave)
	if t < 0.44:
		var lx := fposmod(u * 16.0, 1.0) - 0.5
		var ly := (t - 0.36) / 0.16
		var d := absf(lx) + absf(ly)
		if d < 0.14:
			return L._px(7, weave)
		if d < 0.34:
			return L._px(2, weave)
		return L._px(3, weave)
	if t < 0.47:
		return L._px(2, weave)
	if t < 0.5:
		return L._px(1, weave)
	if t < 0.66:
		var zig := absf(fposmod(u * 24.0, 2.0) - 1.0)
		var line := absf((t - 0.5) / 0.16 - (0.2 + 0.6 * zig))
		return L._px(5 if line < 0.18 else 4, weave)
	if t < 0.69:
		return L._px(7, weave)
	if t < 0.86:
		return L._px(1, weave)
	if t < 0.89:
		return L._px(2, weave)
	var dots := fposmod(u * 32.0, 1.0)
	return L._px(7 if absf(dots - 0.5) < 0.2 and absf(t - 0.945) < 0.02 else 3, weave)


# Alpaca fleece: soft curly wool, each little curl lit on one side, with deeper creases between.
static func _px_fleece(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 11, 53, 0.9)
	var lit := -L._voff.normalized().dot(L.LIGHT) * clampf(L._vd1 * 3.2, 0.0, 1.0)
	var rim := L._vd2 - L._vd1
	if rim < 0.03:
		return L._px(1, 0.8 + rim * 6.0)
	var curl := sin(atan2(L._voff.y, L._voff.x) * 2.0 + L._vd1 * 60.0)
	if curl > 0.75 and L._vd1 > 0.02:
		return L._px(1, 1.05)
	return L._px(0, 0.9 + 0.24 * lit)


# --- Argentina ------------------------------------------------------------------------------------

# Filete: black tiles painted like an old sign: a gold border with a fine line inside it, a curling
# leaf scroll in each corner, shaded with a white highlight, and a little flower in the middle; the
# scrolls swap red and green from tile to tile.
static func _tile_filete(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(12, 12, 104, 104, 8, "none", 0.0, "stroke=\"%s\" stroke-width=\"4\"" % c[2])
	s += F.rect(19, 19, 90, 90, 5, "none", 0.0, "stroke=\"%s\" stroke-width=\"1.4\" stroke-opacity=\"0.7\"" % c[7])
	var swap := (cx + cy) % 2 == 1
	var scroll := "M-6 -6 C 14 -10, 32 2, 30 18 C 29 30, 17 33, 13 25 C 10 19, 16 14, 21 17"
	var leaf := "M-4 -2 C 4 8, 6 16, 1 25"
	var corners := [Vector2(25, 25), Vector2(103, 25), Vector2(103, 103), Vector2(25, 103)]
	for k in 4:
		var corner: Vector2 = corners[k]
		var main := c[1] if (k % 2 == 0) != swap else c[3]
		var g := F.inked(leaf, c[4], 4.5, 1.6)
		g += F.inked(scroll, main, 7.0, 2.0)
		g += F.line(scroll, c[7], 1.5, "stroke-opacity=\"0.8\"")
		g += F.circle(Vector2(21, 17), 2.6, c[2], 1.2)
		s += "<g transform=\"translate(%s %s) rotate(%s)\">%s</g>" % [F.f(corner.x), F.f(corner.y), F.f(k * 90.0), g]
	for p: Vector2 in [Vector2(64, 19), Vector2(109, 64), Vector2(64, 109), Vector2(19, 64)]:
		s += F.path(F.poly([p + Vector2(0, -4), p + Vector2(4, 0), p + Vector2(0, 4), p + Vector2(-4, 0)]), c[2], 1.0)
	var o := Vector2(64, 64)
	for k in 6:
		s += F.ellipse(L._polar(o, 9.0, k * 60.0), Vector2(8.0, 4.6), c[5] if swap else c[2], 1.4, k * 60.0)
	s += F.circle(o, 5.0, c[3] if swap else c[1], 1.4)
	s += F.circle(o, 1.8, c[7])
	return s


# Jacaranda: clusters of violet trumpet flowers with white throats and feathery green leaves over a
# soft lilac ground strewn with fallen petals.
static func _svg_jacaranda(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(9, 41, 0.95):
		s += L._place(F.ellipse(Vector2.ZERO, Vector2(4.6, 2.6), c[2], 1.0), p[0], p[1], 6, float(p[2]) * 360.0)
	for p: Array in L._scatter(3, 77, 0.9):
		var leaf := F.line("M-27 0 L27 0", c[3], 2.2)
		for k in 7:
			var x := -22.0 + k * 7.2
			leaf += F.ellipse(Vector2(x, -5), Vector2(4.6, 2.2), c[3], 1.0, -30.0) + F.ellipse(Vector2(x, 5), Vector2(4.6, 2.2), c[3], 1.0, 30.0)
		s += L._place(leaf, p[0], p[1], 30, float(p[2]) * 360.0)
	for p: Array in L._scatter(4, 13, 0.85):
		var cluster := ""
		for k in 7:
			var at := L._polar(Vector2.ZERO, 0.0 if k == 0 else 11.5, k * 60.0)
			cluster += F.ellipse(at, Vector2(7.6, 6.2), c[1] if k % 2 == 0 else c[4], 1.5)
			cluster += F.circle(at + Vector2(1.6, -1.2), 2.2, c[7])
		s += L._place(cluster, p[0], p[1], 22, float(p[2]) * 360.0)
	return s


# Painted tin: corrugated sheets nailed up in patches of every colour, like a port house: ribbed,
# with dark seams between the sheets and rivet heads along them.
static func _px_painted_tin(u: float, v: float, _x: int, _y: int) -> int:
	var col := int(floorf(u * 5.0))
	var lv := v + L._h(col, 3) * 0.6
	var row := int(floorf(lv * 3.0)) % 3
	var lu := fposmod(u * 5.0, 1.0)
	var lr := fposmod(lv * 3.0, 1.0)
	if lu < 0.03 or lu > 0.97 or lr < 0.025:
		return L._px(6, 1.0)
	if (lr > 0.93 or lr < 0.07) and absf(fposmod(lu * 6.0, 1.0) - 0.5) < 0.1:
		return L._px(7, 0.92)
	var slot := 1 + int(L._h(col + 11, row + 5) * 5.0) % 5
	return L._px(slot, 0.9 + 0.14 * (0.5 + 0.5 * sin(u * TAU * 40.0)))


# --- United States --------------------------------------------------------------------------------

# Atomic formica: diner tabletop laminate in mint, pink, butter yellow or sky blue, a chrome-white
# edge, and the old space-age print: boomerangs, little starbursts and dots.
static func _tile_atomic(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var tones := [c[1], c[2], c[3], c[4]]
	var s := F.rect(0, 0, 128, 128, 0, tones[(cx + cy * 2) % 4])
	s += F.rect(10, 10, 108, 108, 12, "none", 0.0, "stroke=\"%s\" stroke-width=\"5\"" % c[7])
	s += F.rect(10, 10, 108, 108, 12, "none", 0.0, "stroke=\"%s\" stroke-width=\"1.2\" stroke-opacity=\"0.5\"" % c[5])
	var boomerang := "M-20 7 C -12 -13, 12 -13, 20 7 C 11 -3, -11 -3, -20 7 Z"
	var spots := [[Vector2(40, 38), -20.0, c[5]], [Vector2(88, 50), 35.0, c[6]], [Vector2(50, 90), 160.0, c[5]]]
	if (cx + cy) % 2 == 1:
		spots = [[Vector2(84, 36), 25.0, c[5]], [Vector2(40, 64), -150.0, c[6]], [Vector2(86, 92), 80.0, c[5]]]
	for sp: Array in spots:
		var p: Vector2 = sp[0]
		s += "<g transform=\"translate(%s %s) rotate(%s)\">%s</g>" % [F.f(p.x), F.f(p.y), F.f(sp[1]), F.path(boomerang, sp[2], 1.2)]
	for p: Vector2 in [Vector2(30, 70), Vector2(72, 26), Vector2(98, 78), Vector2(66, 104)]:
		s += L._star(p, 8.0, 0.22, 4, c[7], 1.0, 45.0 * float((cx + cy) % 2))
	for k in 9:
		var p := Vector2(20.0 + L._h(k, cx * 7 + cy) * 88.0, 20.0 + L._h(k + 17, cy * 5 + cx) * 88.0)
		s += F.circle(p, 1.8, c[6], 0.0, "fill-opacity=\"0.6\"")
	return s


# Pie lattice: golden crust strips woven over and under across cherry filling, the strips rounded
# and sugared, plump cherries showing between them.
static func _px_pie_lattice(u: float, v: float, _x: int, _y: int) -> int:
	var pa := (u + v) * 4.0
	var pb := (u - v) * 4.0
	var ta := fposmod(pa, 1.0)
	var tb := fposmod(pb, 1.0)
	var on_a := ta < 0.34
	var on_b := tb < 0.34
	if on_a or on_b:
		var top_a := on_a
		if on_a and on_b:
			top_a = posmod(int(floorf(pa)) + int(floorf(pb)), 2) == 0
		var t := (ta if top_a else tb) / 0.34
		var shade := 0.82 + 0.3 * sin(t * PI)
		if L._h(int(u * 256.0), int(v * 256.0)) > 0.985:
			return L._px(7, 1.0)
		if t < 0.08 or t > 0.92:
			return L._px(3, 0.95)
		return L._px(1, shade)
	L._voronoi(u, v, 12, 29, 0.7)
	if L._vd1 < 0.05:
		var lit := -L._voff.normalized().dot(L.LIGHT) * (L._vd1 / 0.05)
		return L._px(2, 0.95 + 0.3 * lit) if lit < 0.6 else L._px(7, 0.9)
	return L._px(0, 0.92 + 0.1 * L._fbm(u, v, 6, 2, 5))


# Denim: a right-hand twill of dark and pale threads with a washed-out fade, and a stitched seam in
# orange thread across the middle.
static func _px_denim(u: float, v: float, x: int, y: int) -> int:
	var fade := 0.9 + 0.16 * L._fbm(u, v, 5, 3, 21)
	if absf(v - 0.5) < 0.035:
		if absf(absf(v - 0.5) - 0.025) < 0.006 and fposmod(u * 24.0, 1.0) < 0.6:
			return L._px(2, 1.0)
		return L._px(1, fade * 0.85)
	var twill := posmod(x + y, 3)
	if twill == 0:
		return L._px(1, fade)
	if L._h(x, y) > 0.9:
		return L._px(7, 0.85)
	return L._px(0, fade)


# --- Canada ---------------------------------------------------------------------------------------

## A maple leaf's outline for SVG (y down), about `s` across, centred.
static func _maple_svg(s: float) -> Array:
	var out: Array = []
	for p in WorldArenas.maple_leaf_outline(s):
		out.append(Vector2(p.x, -p.y))
	return out


# Autumn maple: warm wood tiles, each with a maple leaf turning amber, orange, gold or crimson and a
# smaller one tucked beside it, veined, at a slant; the grain runs across the wood.
static func _tile_autumn_maple(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for k in 7:
		var y := 14.0 + k * 16.0 + L._h(k, cx + cy * 3) * 6.0
		s += F.line("M8 %s C 40 %s, 80 %s, 120 %s" % [F.f(y), F.f(y - 4.0), F.f(y + 5.0), F.f(y)], c[5], 1.4, "stroke-opacity=\"0.35\"")
	s += F.rect(9, 9, 110, 110, 10, "none", 0.0, "stroke=\"%s\" stroke-width=\"2\" stroke-opacity=\"0.5\"" % c[5])
	var tones := [c[1], c[2], c[3], c[4]]
	var n := cx + cy * 2
	var leaves := [[Vector2(96, 98), 34.0, 40.0 - n * 20.0, tones[(n + 2) % 4]], [Vector2(58, 58), 70.0, -18.0 + n * 14.0, tones[n % 4]]]
	for leaf: Array in leaves:
		var p: Vector2 = leaf[0]
		var r: float = leaf[1]
		var g := F.path(F.poly(_maple_svg(r)), leaf[3], 2.0)
		g += F.line("M0 %s L0 %s" % [F.f(r * 0.1), F.f(r * 0.42)], F.INK, 2.4)
		var veins := ""
		for ang: float in [-90.0, -35.0, -145.0, 15.0, 165.0]:
			veins += L._seg(Vector2(0, r * 0.12), L._polar(Vector2(0, r * 0.12), r * 0.38, ang))
		g += F.line(veins, c[7], 1.3, "stroke-opacity=\"0.55\"")
		s += "<g transform=\"translate(%s %s) rotate(%s)\">%s</g>" % [F.f(p.x), F.f(p.y), F.f(leaf[2]), g]
	return s


# Birch bark: creamy white bark with dark lenticel dashes running across, grey patches and curls of
# peeling bark catching the light.
static func _px_birch_bark(u: float, v: float, x: int, _y: int) -> int:
	var band := int(floorf(v * 22.0))
	var lv := fposmod(v * 22.0, 1.0)
	var off := L._h(band, 7) * 3.0
	var dash := fposmod(u * 3.0 + off, 1.0)
	var len := 0.3 + 0.4 * L._h(band, int(floorf(u * 3.0 + off)))
	if lv > 0.42 and lv < 0.58 and dash < len and L._h(band, 31) > 0.25:
		return L._px(1, 0.9 + 0.2 * absf(lv - 0.5) * 6.0)
	var patch := L._fbm(u, v, 6, 3, 41)
	if patch > 0.7:
		return L._px(2, 0.95 + 0.1 * L._h(x, band))
	if patch < 0.24 and lv < 0.2:
		return L._px(7, 1.05)
	return L._px(0, 0.95 + 0.08 * L._fbm(u * 4.0, v, 8, 2, 9))


# Buffalo check: big woven squares of two colours, darkest where the stripes cross, with the fuzzy
# grain of brushed flannel.
static func _px_buffalo_check(u: float, v: float, x: int, y: int) -> int:
	var cu := fposmod(u * 4.0, 1.0) < 0.5
	var cv := fposmod(v * 4.0, 1.0) < 0.5
	var fuzz := 0.94 + 0.1 * L._h(x, y)
	if cu and cv:
		return L._px(1, fuzz * 0.85)
	if cu or cv:
		return L._px(L._code(0, 1, 2), fuzz) if (x + y) % 2 == 0 else L._px(L._code(0, 1, 2), fuzz * 0.95)
	if absf(fposmod(u * 4.0, 1.0) - 0.75) < 0.02 or absf(fposmod(v * 4.0, 1.0) - 0.75) < 0.02:
		return L._px(2, fuzz)
	return L._px(0, fuzz)


# --- Caribbean ------------------------------------------------------------------------------------

# Fretwork: painted wooden panels in pastel pink, mint, lemon or lilac, edged in white gingerbread
# trim with scallops and little round holes, and a fretwork flower in the middle.
static func _tile_fretwork(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var tones := [c[1], c[2], c[3], c[4]]
	var tone: String = tones[(cx + cy * 2) % 4]
	var s := F.rect(0, 0, 128, 128, 0, tone)
	for k in 7:
		var y := 22.0 + k * 14.0
		s += F.line("M14 %s L114 %s" % [F.f(y), F.f(y)], c[5], 1.2, "stroke-opacity=\"0.3\"")
	s += F.rect(9, 9, 110, 110, 6, "none", 0.0, "stroke=\"%s\" stroke-width=\"5\"" % c[7])
	for k in 9:
		var t := 16.0 + k * 12.0
		for p: Vector2 in [Vector2(t, 15), Vector2(t, 113), Vector2(15, t), Vector2(113, t)]:
			s += F.circle(p, 4.6, c[7])
			s += F.circle(p, 1.6, tone)
	var o := Vector2(64, 64)
	for k in 8:
		var p := L._polar(o, 15.0, k * 45.0)
		s += F.ellipse(p, Vector2(10.0, 5.2), c[7], 1.2, k * 45.0)
		s += F.circle(p, 1.8, tone)
	s += F.circle(o, 7.5, c[6] if (cx + cy) % 2 == 0 else c[5], 1.2)
	s += F.circle(o, 3.0, c[7])
	return s


# Palm fronds: feathery palm leaves in two greens over warm sand, with little pink shells.
static func _svg_palm_fronds(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(6, 23, 0.95):
		var shell := F.path("M-5 4 C -6 -2, -2 -6, 0 -6 C 2 -6, 6 -2, 5 4 Z", c[4], 1.0)
		shell += F.line("M0 4 L0 -5 M-2.5 4 L-2 -3 M2.5 4 L2 -3", c[5], 0.8, "stroke-opacity=\"0.6\"")
		s += L._place(shell, p[0], p[1], 8, float(p[2]) * 360.0)
	for p: Array in L._scatter(3, 61, 0.85):
		var green := c[1] if float(p[2]) < 0.5 else c[2]
		var frond := F.line("M-46 0 C -20 -6, 20 -6, 46 0", c[3], 3.0)
		for k in 13:
			var x := -40.0 + k * 6.6
			var curve := -4.0 * (1.0 - pow(x / 46.0, 2.0))
			var size := 16.0 - absf(x) * 0.18
			for side: float in [-1.0, 1.0]:
				frond += F.ellipse(Vector2(x + 3.0, curve + side * size * 0.55), Vector2(size * 0.6, 2.6), green, 1.0, side * 55.0)
		s += L._place(frond, p[0], p[1], 52, float(p[2]) * 360.0)
	return s


# Pink conch: the glossy inside of a conch shell, pink fading to cream in whorls with fine ridges
# and a pearly sheen.
static func _px_conch(u: float, v: float, x: int, y: int) -> int:
	var cu := fposmod(u * 2.0, 1.0) - 0.35
	var cv := fposmod(v * 2.0, 1.0) - 0.4
	var d := sqrt(cu * cu + cv * cv * 1.6)
	var a := atan2(cv, cu)
	var whorl := fposmod(d * 8.0 - a / TAU, 1.0)
	if whorl < 0.07:
		return L._px(1, 0.92)
	if L._h(x, y) > 0.993:
		return L._px(7, 1.1)
	var sheen := 0.96 + 0.1 * sin(d * 30.0 + a * 2.0)
	return L._px(0 if whorl < 0.55 else 2, sheen)


# --- Australia ------------------------------------------------------------------------------------

# Wattle and gum: cream tiles with a sprig of golden wattle puffs on a fine stem, grey-green
# sickle-shaped gum leaves and a fluffy red gum blossom, mirrored from tile to tile.
static func _tile_wattle_gum(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(10, 10, 108, 108, 10, "none", 0.0, "stroke=\"%s\" stroke-width=\"2.4\" stroke-opacity=\"0.55\"" % c[3])
	var flip := -1.0 if (cx + cy) % 2 == 1 else 1.0
	var g := ""
	# Gum leaves: long sickles curving off a twig.
	g += F.line("M-40 34 C -20 20, 0 6, 30 -30", c[5], 3.0)
	for leaf: Array in [[Vector2(-30, 28), -30.0], [Vector2(-8, 10), 35.0], [Vector2(10, -8), -60.0], [Vector2(-18, 18), 150.0]]:
		var p: Vector2 = leaf[0]
		var body := "M0 0 C 12 -10, 38 -10, 54 3 C 34 0, 14 5, 0 0 Z"
		g += "<g transform=\"translate(%s %s) rotate(%s)\">%s</g>" % [F.f(p.x), F.f(p.y), F.f(leaf[1]), F.path(body, c[3], 1.8)]
	# A sprig of wattle: golden puff-balls along a thin stem.
	g += F.line("M-34 -38 C -12 -26, 10 -16, 38 -6", c[5], 2.0)
	for k in 6:
		var t := k / 5.0
		var p := Vector2(lerpf(-30.0, 36.0, t), lerpf(-36.0, -8.0, t))
		g += F.line(L._seg(p, p + Vector2(-2, -9)) + L._seg(p, p + Vector2(4, 8)), c[5], 1.4)
		g += F.circle(p + Vector2(-2, -10), 7.5, c[1], 1.4) + F.circle(p + Vector2(4, 9), 6.0, c[2], 1.2)
		g += F.circle(p + Vector2(-4, -12), 2.2, c[7], 0.0, "fill-opacity=\"0.7\"")
	# A red gum blossom: a ring of fine stamens round a cap.
	var o := Vector2(26, 30)
	for k in 14:
		g += F.line(L._seg(o, L._polar(o, 11.0, k * 360.0 / 14.0)), c[4], 2.0)
	g += F.circle(o, 4.0, c[2], 1.2)
	s += "<g transform=\"translate(64 64) scale(%s 1)\">%s</g>" % [F.f(flip), g]
	return s


# Red sand: rippled red desert sand, ridges lit on one side, with pebbles and spiky tufts of
# spinifex here and there.
static func _px_red_sand(u: float, v: float, x: int, y: int) -> int:
	var tufts := L._fbm(u, v, 5, 2, 63)
	L._voronoi(u, v, 6, 17, 0.8)
	if L._vd1 < 0.035 and L._h(L._vid, 3) > 0.55:
		var ang := atan2(L._voff.y, L._voff.x)
		var spike := absf(sin(ang * 7.0))
		if L._vd1 < 0.035 * (0.45 + 0.55 * spike):
			return L._px(2 if spike > 0.6 else 3, 0.95 + 0.15 * spike)
	var ripple := sin((v * 28.0 + sin(u * TAU * 2.0) * 0.6 + tufts * 1.2) * TAU)
	if L._h(x / 3, y / 3) > 0.985:
		return L._px(1, 0.85)
	if ripple > 0.82:
		return L._px(0, 1.12)
	if ripple < -0.7:
		return L._px(1, 0.95)
	return L._px(0, 0.97 + 0.04 * ripple)


# Opal: milky or black stone with patches of fire, green, blue and violet flashing through it.
static func _px_opal(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 9, 87, 0.95)
	var id := L._vid
	var pick := L._h(id, 11)
	var glow := 1.0 - clampf(L._vd1 * 5.5, 0.0, 1.0)
	var wave := L._fbm(u, v, 7, 3, 5)
	if pick < 0.3 and wave < 0.55:
		return L._px(0, 0.95 + 0.1 * wave)
	var slot := 1 + int(L._h(id, 29) * 5.0) % 5
	if L._vd2 - L._vd1 < 0.025:
		return L._px(L._code(slot, 0, 2), 1.0)
	return L._px(slot, 0.9 + 0.35 * glow)


# --- New Zealand ----------------------------------------------------------------------------------

# Hot springs: each tile a little geothermal pool seen from above: milky turquoise water ringed with
# white sinter and orange mineral stains, bubbles rising and a curl of steam.
static func _tile_hot_springs(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for k in 10:
		var p := Vector2(14.0 + L._h(k, cx + cy * 5) * 100.0, 14.0 + L._h(k + 11, cy + cx * 3) * 100.0)
		s += F.circle(p, 3.0 + L._h(k, 7) * 5.0, c[4], 0.0, "fill-opacity=\"0.5\"")
	var o := Vector2(64, 64) + Vector2((cx - 0.5) * 6.0, (cy - 0.5) * 4.0)
	var rim := PackedVector2Array()
	for k in 14:
		var ang := TAU * k / 14.0
		rim.append(o + Vector2(cos(ang), sin(ang)) * (44.0 + 5.0 * sin(ang * 3.0 + cx)))
	s += F.path(F.poly(Array(rim)), c[5], 2.2)
	var pool := PackedVector2Array()
	for k in 14:
		var ang := TAU * k / 14.0
		pool.append(o + Vector2(cos(ang), sin(ang)) * (35.0 + 4.0 * sin(ang * 3.0 + cx)))
	s += F.path(F.poly(Array(pool)), c[1], 2.0)
	s += F.circle(o + Vector2(-4, -3), 20.0, c[2], 0.0, "fill-opacity=\"0.85\"")
	s += F.circle(o + Vector2(-6, -5), 9.0, c[3], 0.0, "fill-opacity=\"0.8\"")
	for k in 6:
		var p := o + L._polar(Vector2.ZERO, 8.0 + k * 3.5, k * 75.0 + cx * 30.0)
		s += F.circle(p, 2.2 + (k % 3), "none", 0.0, "stroke=\"%s\" stroke-width=\"1.4\" stroke-opacity=\"0.85\"" % c[7])
	s += F.line("M%s %s c -8 -10, 8 -14, 0 -24 c -6 -8, 6 -12, 2 -20" % [F.f(o.x + 12.0), F.f(o.y + 6.0)], c[7], 3.0, "stroke-opacity=\"0.8\"")
	return s


# Fern fronds: pinnate fern fronds in fresh and deep greens over the dark forest floor.
static func _svg_fern_fronds(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(8, 19, 0.95):
		s += L._place(F.circle(Vector2.ZERO, 2.4, c[4], 0.0, "fill-opacity=\"0.7\""), p[0], p[1], 4, 0.0)
	for p: Array in L._scatter(3, 47, 0.85):
		var green := c[1] if float(p[2]) < 0.5 else c[2]
		var frond := F.line("M-50 6 C -20 -4, 20 -6, 50 2", c[3], 2.6)
		for k in 15:
			var x := -44.0 + k * 6.4
			var spine := -1.0 - 3.0 * (1.0 - pow(x / 50.0, 2.0)) + 2.0
			var size := 13.0 - absf(x + 6.0) * 0.17
			for side: float in [-1.0, 1.0]:
				var tip := Vector2(x + 4.0, spine + side * size)
				frond += F.path("M%s %s Q %s %s %s %s Q %s %s %s %s Z" % [F.f(x), F.f(spine), F.f(x + 5.0), F.f(spine + side * size * 0.4), F.f(tip.x), F.f(tip.y),
					F.f(x + 1.0), F.f(spine + side * size * 0.6), F.f(x), F.f(spine)], green, 0.9)
		s += L._place(frond, p[0], p[1], 56, float(p[2]) * 360.0)
	return s


# Kiwifruit: slices of kiwifruit packed close: a pale core, a ring of tiny dark seeds, rays of flesh
# fanning out and a thin fuzzy skin at the rim.
static func _px_kiwifruit(u: float, v: float, x: int, y: int) -> int:
	var lu := fposmod(u * 2.0, 1.0) - 0.5
	var lv := fposmod(v * 2.0, 1.0) - 0.5
	var d := sqrt(lu * lu + lv * lv)
	var a := atan2(lv, lu)
	if d > 0.47:
		return L._px(0, 0.9 + 0.12 * L._h(x, y))
	if d > 0.43:
		return L._px(0, 0.75)
	if d < 0.09:
		return L._px(2, 1.0)
	var rays := absf(sin(a * 22.0))
	if d > 0.15 and d < 0.22 and rays > 0.8 and posmod(int(a * 30.0), 2) == 0:
		return L._px(3, 1.0)
	if d < 0.15:
		return L._px(L._code(2, 1, 2), 1.0)
	return L._px(1, 0.92 + 0.12 * rays * (d - 0.15) * 3.0)


# --- Polynesia ------------------------------------------------------------------------------------

## A plumeria flower (SVG): five overlapping rounded petals with a warm heart, `r` across.
static func _plumeria(o: Vector2, r: float, rot: float, petal: String, heart: String, ink := 1.4) -> String:
	var g := ""
	for k in 5:
		var ang := rot + k * 72.0
		var p := L._polar(o, r * 0.42, ang)
		g += F.ellipse(p, Vector2(r * 0.5, r * 0.3), petal, ink, ang + 25.0)
	for k in 5:
		var ang := rot + k * 72.0
		g += F.ellipse(L._polar(o, r * 0.2, ang), Vector2(r * 0.22, r * 0.12), heart, 0.0, ang + 25.0, "fill-opacity=\"0.85\"")
	return g + F.circle(o, r * 0.1, heart)


# Island blooms: lagoon-blue or sand tiles, each with a big plumeria flower in white, pink or
# yellow over a glossy green leaf, turned a little from tile to tile.
static func _tile_island_blooms(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var n := cx + cy * 2
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(10, 10, 108, 108, 12, "none", 0.0, "stroke=\"%s\" stroke-width=\"2.2\" stroke-opacity=\"0.5\"" % c[7])
	var leaf := "M0 0 C 18 -14, 46 -12, 58 0 C 46 12, 18 14, 0 0 Z"
	s += "<g transform=\"translate(%s %s) rotate(%s)\">%s%s</g>" % [F.f(54.0), F.f(70.0), F.f(-30.0 + n * 25.0), F.path(leaf, c[3], 1.6), F.line("M4 0 L54 0", c[4], 1.4, "stroke-opacity=\"0.7\"")]
	var petals := [c[7], c[1], c[2], c[7]]
	s += _plumeria(Vector2(62, 58), 46.0, n * 17.0, petals[n % 4], c[2] if n % 4 != 2 else c[1], 1.8)
	s += _plumeria(Vector2(100, 100), 20.0, 30.0 + n * 11.0, petals[(n + 1) % 4], c[2], 1.2)
	return s


# Island print: a breezy print of big split leaves, palm fronds and plumeria on deep sea blue.
static func _svg_island_print(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(3, 71, 0.85):
		var leaf := F.path("M0 -34 C 26 -30, 36 0, 20 26 C 10 36, -10 36, -20 26 C -36 0, -26 -30, 0 -34 Z", c[3], 1.8)
		for k in 4:
			var y := -20.0 + k * 13.0
			leaf += F.line("M%s %s L%s %s" % [F.f(-28.0 + k * 2.0), F.f(y + 4.0), F.f(-12.0), F.f(y)], c[0], 3.0)
			leaf += F.line("M%s %s L%s %s" % [F.f(28.0 - k * 2.0), F.f(y + 4.0), F.f(12.0), F.f(y)], c[0], 3.0)
		leaf += F.line("M0 -30 L0 32", c[4], 1.6)
		s += L._place(leaf, p[0], p[1], 40, float(p[2]) * 360.0)
	for p: Array in L._scatter(4, 23, 0.9):
		s += L._place(_plumeria(Vector2.ZERO, 22.0, float(p[2]) * 72.0, c[7] if float(p[2]) < 0.6 else c[1], c[2], 1.2), p[0], p[1], 14, 0.0)
	for p: Array in L._scatter(6, 5, 0.95):
		s += L._place(F.circle(Vector2.ZERO, 2.0, c[5], 0.0, "fill-opacity=\"0.7\""), p[0], p[1], 3, 0.0)
	return s


# Turtle shell: the plates of a sea turtle's shell, amber streaked with dark brown radiating from
# each plate's edge, with glossy seams between them.
static func _px_turtle_shell(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 3, 41, 0.55)
	var rim := L._vd2 - L._vd1
	if rim < 0.035:
		return L._px(L._code(0, 7, 2), 1.05)
	var edge := 1.0 - clampf(rim / 0.4, 0.0, 1.0)
	var ang := atan2(L._voff.y, L._voff.x)
	var flame := absf(sin(ang * 3.0 + L._h(L._vid, 3) * 6.0 + sin(L._vd1 * 9.0 + ang * 2.0) * 0.6))
	if flame > 1.0 - 0.5 * edge * edge:
		return L._px(2, 0.95 + 0.1 * (1.0 - edge))
	if flame > 1.0 - 0.85 * edge:
		return L._px(1, 0.95 + 0.1 * (1.0 - edge))
	return L._px(0, 0.92 + 0.22 * (1.0 - edge))


# --- Morocco --------------------------------------------------------------------------------------

## A rose (SVG): rounded petals in two rings round a tight spiral heart, `r` across.
static func _rose(o: Vector2, r: float, rot: float, petal: String, deep: String, ink := 1.4) -> String:
	var g := ""
	for k in 5:
		var ang := rot + k * 72.0
		g += F.ellipse(L._polar(o, r * 0.5, ang), Vector2(r * 0.5, r * 0.42), petal, ink, ang)
	for k in 4:
		var ang := rot + 36.0 + k * 90.0
		g += F.ellipse(L._polar(o, r * 0.26, ang), Vector2(r * 0.34, r * 0.28), deep, ink * 0.8, ang)
	g += F.circle(o, r * 0.22, petal, ink * 0.8)
	g += F.line(L._arc(o, r * 0.12, rot, rot + 270.0), deep, 1.6)
	return g


# Zellige star: a star-and-cross mosaic of glazed pieces set in white grout: an eight-pointed star in
# the middle of every tile and a quarter star in each corner, the crosses between them in the tile's
# own colour, each star holding a small white rosette; the stars change colour from tile to tile.
static func _tile_zellige_star(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var n := cx + cy * 2
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var grout := "stroke=\"%s\" stroke-width=\"2.6\" stroke-linejoin=\"round\"" % c[7]
	var stars := [c[1], c[2], c[3], c[2]]
	var corner_fill: String = stars[(n + 1) % 4]
	for corner: Vector2 in [Vector2(0, 0), Vector2(128, 0), Vector2(0, 128), Vector2(128, 128)]:
		s += F.path(F.poly(F.star_points(corner, 50.0, 0.765, 8, 22.5)), corner_fill, 0.0, grout)
		s += F.path(F.poly(F.star_points(corner, 20.0, 0.62, 8, 0.0)), c[7], 0.0, grout)
	var o := Vector2(64, 64)
	s += F.path(F.poly(F.star_points(o, 50.0, 0.765, 8, 22.5)), stars[n % 4], 0.0, grout)
	# The rosette: eight kite petals round a small star.
	for k in 8:
		var ang := 22.5 + k * 45.0
		var tip := L._polar(o, 32.0, ang)
		var side_a := L._polar(o, 15.0, ang - 22.5)
		var side_b := L._polar(o, 15.0, ang + 22.5)
		s += F.path(F.poly([L._polar(o, 9.0, ang), side_a, tip, side_b]), c[7] if k % 2 == 0 else c[4], 0.0, grout)
	s += F.path(F.poly(F.star_points(o, 12.0, 0.6, 8, 0.0)), c[3] if n % 4 != 2 else c[1], 0.0, grout)
	s += F.circle(o, 3.2, c[7])
	# A gleam of glaze on the big star.
	s += F.ellipse(Vector2(48, 40), Vector2(9, 4), c[7], 0.0, -35.0, "fill-opacity=\"0.45\"")
	return s


# Mint and roses: pink garden roses with their leaves and sprigs of mint, little eight-pointed stars
# between them, on warm terracotta.
static func _svg_mint_roses(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(4, 37, 0.85):
		var sprig := F.line("M0 18 C 2 6, -2 -6, 0 -20", c[4], 2.2)
		for k in 4:
			var y := 12.0 - k * 9.0
			sprig += F.ellipse(Vector2(-6, y), Vector2(7, 4), c[3] if k % 2 == 0 else c[4], 1.4, -30.0)
			sprig += F.ellipse(Vector2(6, y - 3), Vector2(7, 4), c[4] if k % 2 == 0 else c[3], 1.4, 30.0)
		s += L._place(sprig, p[0], p[1], 24, float(p[2]) * 360.0)
	for p: Array in L._scatter(3, 11, 0.8):
		var rose := ""
		for k in 3:
			var ang := float(p[2]) * 360.0 + k * 120.0
			rose += F.ellipse(L._polar(Vector2.ZERO, 20.0, ang), Vector2(10, 5), c[3], 1.4, ang)
		rose += _rose(Vector2.ZERO, 18.0, float(p[2]) * 72.0, c[1], c[2], 1.6)
		s += L._place(rose, p[0], p[1], 34, 0.0)
	for p: Array in L._scatter(5, 23, 0.9):
		s += L._place(F.path(F.poly(F.star_points(Vector2.ZERO, 5.0, 0.55, 8, 0.0)), c[5], 0.0, "fill-opacity=\"0.75\""), p[0], p[1], 6, 0.0)
	return s


# Mosaic glaze: small hand-cut glazed tiles set in pale grout, each a slightly different shade of the
# chip's colour with a gleam of glaze toward the light; now and then a tile of the accent colour.
static func _px_mosaic_glaze(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 6, 53, 0.55)
	var rim := L._vd2 - L._vd1
	if rim < 0.022:
		return L._px(2, 1.0)
	if rim < 0.034:
		return L._px(L._code(0, 2, 2), 0.95)
	var pick := L._h(L._vid, 7)
	var slot := 0 if pick < 0.78 else 1
	var shade := 0.88 + 0.2 * L._h(L._vid, 3)
	var lit := L._voff.dot(Vector2(-0.7071, -0.7071))
	if lit > 0.035 and lit < 0.06 and L._vd1 < 0.07:
		return L._px(L._code(slot, 7, 2), 1.15)
	return L._px(slot, shade - 0.08 * clampf(L._vd1 * 9.0, 0.0, 1.0))


# --- Kenya ----------------------------------------------------------------------------------------

# Kanga print: every tile a little printed cloth with a bold border of dots and a centre motif of
# our own, a seed pod, a sunburst, nested diamonds or a spray of leaves, turning from tile to tile.
static func _tile_kanga_print(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var n := cx + cy * 2
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(8, 8, 112, 112, 6, c[1], 1.6)
	for k in 9:
		var t := 14.0 + k * 12.5
		for at: Vector2 in [Vector2(t, 14), Vector2(t, 114), Vector2(14, t), Vector2(114, t)]:
			s += F.circle(at, 2.8, c[7])
	s += F.rect(22, 22, 84, 84, 4, c[2], 1.6)
	var o := Vector2(64, 64)
	match n % 4:
		0:
			var pod := "M0 -30 C 22 -30, 26 2, 8 18 C -2 26, -18 22, -16 8 C -14 -4, -2 -2, -4 -14 C -6 -22, -8 -30, 0 -30 Z"
			s += "<g transform=\"translate(64 64) rotate(20)\">%s%s</g>" % [F.path(pod, c[3], 1.8), F.line("M2 -20 C 14 -18, 16 2, 4 12 C -2 16, -10 12, -8 6", c[1], 3.0)]
			for k in 5:
				s += F.circle(L._polar(o, 30.0, -60.0 + k * 40.0), 3.2, c[3], 1.2)
		1:
			for k in 12:
				var ang := k * 30.0
				s += F.path(F.poly([L._polar(o, 12.0, ang - 12.0), L._polar(o, 34.0, ang), L._polar(o, 12.0, ang + 12.0)]), c[3] if k % 2 == 0 else c[4], 1.4)
			s += F.circle(o, 13.0, c[1], 1.6) + F.circle(o, 6.0, c[3])
		2:
			for k in 3:
				var r := 34.0 - k * 11.0
				s += F.path(F.poly([o + Vector2(0, -r), o + Vector2(r, 0), o + Vector2(0, r), o + Vector2(-r, 0)]), [c[3], c[1], c[4]][k], 1.6)
			s += F.circle(o, 4.0, c[7])
		3:
			s += F.line("M44 92 C 56 70, 70 52, 90 34", c[1], 3.0)
			for k in 5:
				var at := Vector2(46, 90).lerp(Vector2(88, 36), k / 4.0)
				s += F.ellipse(at + Vector2(-8, -4), Vector2(11, 5), c[3], 1.4, -50.0)
				s += F.ellipse(at + Vector2(7, 4), Vector2(11, 5), c[4], 1.4, -10.0)
	return s


# Acacia dusk: flat-topped acacias and giraffes in silhouette against a sunset sky, with low suns and
# tufts of grass.
static func _svg_acacia_dusk(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(2, 41, 0.7):
		s += L._place(F.circle(Vector2.ZERO, 22.0, c[3], 0.0, "fill-opacity=\"0.85\""), p[0], p[1], 24, 0.0)
	for p: Array in L._scatter(3, 17, 0.8):
		var tree := F.line("M0 26 C 1 14, -2 4, 0 -6 M0 -2 L-14 -12 M0 -4 L12 -13", c[1], 3.2)
		tree += F.ellipse(Vector2(0, -16), Vector2(28, 6), c[1]) + F.ellipse(Vector2(-12, -19), Vector2(12, 4), c[1]) + F.ellipse(Vector2(13, -19), Vector2(11, 4), c[1])
		s += L._place(tree, p[0], p[1], 32, 0.0)
	for p: Array in L._scatter(2, 29, 0.9):
		var g := "M-14 22 L-12 4 L-14 -2 C -8 -6, 6 -6, 12 -2 L14 22 L11 22 L9 6 L-8 6 L-10 22 Z"
		g += " M8 -2 L20 -30 L24 -30 L26 -34 L28 -30 L30 -28 L22 -26 L12 0 Z"
		s += L._place(F.path(g, c[1]), p[0], p[1], 36, 0.0, 0.9 + float(p[2]) * 0.3)
	for p: Array in L._scatter(5, 7, 0.9):
		s += L._place(F.line("M-6 4 L-3 -4 M0 4 L0 -6 M6 4 L3 -4", c[2], 1.8), p[0], p[1], 8, 0.0)
	return s


# Zebra: bold black stripes that wave, fork and taper across white, never quite the same twice.
static func _px_zebra(u: float, v: float, _x: int, _y: int) -> int:
	var warp := (L._fbm(u, v, 3, 3, 61) - 0.5) * 2.4
	var t := u * 6.0 + warp + 0.3 * sin(v * TAU * 2.0 + u * TAU)
	var band := absf(fposmod(t, 1.0) - 0.5) * 2.0
	var width := 0.46 + 0.3 * (L._fbm(u, v, 5, 2, 17) - 0.5)
	var edge := (width - band) * 14.0
	return L._px(L._aa(0, 1, clampf(edge + 0.5, 0.0, 1.0)), 1.0 if edge < 0.0 else 0.96)


# --- Nigeria --------------------------------------------------------------------------------------

# Adire squares: indigo cloth with white resist marks of our own, a different one on each tile:
# tied rings in a grid, a spiral, stitched lines crossed with dots, or a comb of leaves.
static func _tile_adire_squares(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var n := cx + cy * 2
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var mark := c[1]
	var faint := "stroke-opacity=\"0.55\""
	match n % 4:
		0:
			for j in 3:
				for i in 3:
					var o := Vector2(26 + i * 38, 26 + j * 38)
					s += L._ring(o, 12.0, mark, 3.0, false) + L._ring(o, 5.5, mark, 2.4, false) + F.circle(o, 1.8, mark)
		1:
			var d := "M64 64"
			for k in 46:
				var ang := k * 0.42
				var r := 2.0 + k * 1.05
				d += " L%s %s" % [F.f(64.0 + cos(ang) * r), F.f(64.0 + sin(ang) * r)]
			s += F.line(d, mark, 4.0)
			for k in 4:
				s += F.circle(Vector2(12 + (k % 2) * 104, 12 + (k / 2) * 104), 4.0, mark)
		2:
			for k in 5:
				var x := 16.0 + k * 24.0
				s += F.line("M%s 8 V120" % F.f(x), mark, 2.2, "stroke-dasharray=\"6 4\"")
				s += F.line("M8 %s H120" % F.f(x), mark, 2.2, "stroke-dasharray=\"6 4\" " + faint)
			for j in 4:
				for i in 4:
					s += F.circle(Vector2(28 + i * 24, 28 + j * 24), 3.4, mark)
		3:
			for row in 2:
				var y := 36.0 + row * 56.0
				s += F.line("M10 %s H118" % F.f(y), mark, 3.0)
				for k in 7:
					var x := 18.0 + k * 15.5
					s += F.ellipse(Vector2(x, y - 12), Vector2(4.5, 10), mark, 0.0, 0.0)
					s += F.ellipse(Vector2(x + 7, y + 12), Vector2(4.5, 10), mark, 0.0, 0.0, faint.replace("stroke", "fill"))
	return s


# Wax print: a bold cloth print of our own: big ringed circles, half-moon leaves and clusters of dots
# in orange, teal, gold and fuchsia on deep blue.
static func _svg_wax_print(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(3, 19, 0.7):
		var g := F.circle(Vector2.ZERO, 30.0, c[1], 2.0) + F.circle(Vector2.ZERO, 22.0, c[2], 1.6) + F.circle(Vector2.ZERO, 13.0, c[3], 1.6)
		for k in 8:
			g += F.circle(L._polar(Vector2.ZERO, 26.0, k * 45.0), 2.4, c[7])
		g += F.circle(Vector2.ZERO, 5.0, c[7])
		s += L._place(g, p[0], p[1], 32, 0.0)
	for p: Array in L._scatter(3, 53, 0.9):
		var leaf := F.path("M-22 0 A 22 22 0 0 1 22 0 Z", c[4], 1.8) + F.line("M-16 -2 L16 -2", c[0], 2.0)
		for k in 3:
			leaf += F.line("M%s -3 L%s -14" % [F.f(-10.0 + k * 10.0), F.f(-12.0 + k * 12.0)], c[0], 1.6)
		s += L._place(leaf, p[0], p[1], 24, float(p[2]) * 360.0)
	for p: Array in L._scatter(4, 7, 0.9):
		var dots := ""
		for k in 5:
			dots += F.circle(L._polar(Vector2.ZERO, 6.0, k * 72.0 + float(p[2]) * 60.0), 3.0, c[3])
		s += L._place(dots, p[0], p[1], 10, 0.0)
	return s


# Aso oke: narrow hand-woven strips sewn side by side, each striped along its length with fine warp
# threads, every other strip flecked with little woven floats.
static func _px_aso_oke(u: float, v: float, x: int, _y: int) -> int:
	var strips := 8.0
	var su := fposmod(u * strips, 1.0)
	var strip := int(u * strips)
	if su < 0.03 or su > 0.97:
		return L._px(6, 0.8)
	var warp := fposmod(su * 11.0, 1.0)
	var pin := warp < 0.18
	if strip % 2 == 1:
		var fv := fposmod(v * 24.0, 1.0)
		var fu := absf(su - 0.5)
		if fu < 0.3 and fv < 0.36 and (int(v * 24.0) + strip) % 2 == 0:
			return L._px(2, 1.05 + 0.1 * (1.0 - fv))
		return L._px(1 if pin else 0, 0.95 + 0.06 * L._h(x / 3, strip))
	return L._px(1 if pin else 0, 0.97 + 0.05 * L._h(strip, 9))


# --- South Africa ---------------------------------------------------------------------------------

## A king protea (SVG): a crown of pointed bracts in two rings round a soft dotted cone, `r` across.
static func _protea(o: Vector2, r: float, bract: String, deep: String, cone: String, ink := 1.6) -> String:
	var g := ""
	for k in 11:
		var ang := 180.0 + k * 18.0
		var tip := L._polar(o, r, ang)
		g += F.path(F.poly([L._polar(o, r * 0.3, ang - 9.0), tip, L._polar(o, r * 0.3, ang + 9.0)]), deep, ink)
	for k in 9:
		var ang := 198.0 + k * 18.0
		var tip := L._polar(o, r * 0.82, ang)
		g += F.path(F.poly([L._polar(o, r * 0.2, ang - 10.0), tip, L._polar(o, r * 0.2, ang + 10.0)]), bract, ink)
	g += F.ellipse(o + Vector2(0, -r * 0.08), Vector2(r * 0.42, r * 0.34), cone, ink)
	for k in 7:
		g += F.circle(o + Vector2(-r * 0.24 + k * r * 0.08, -r * 0.12 + (k % 2) * r * 0.1), r * 0.035, deep)
	return g


# Protea tiles: a big king protea on every tile over grey-green leaves, its crown of bracts in pink,
# cream, coral or deep rose, or a pincushion bloom of orange pins.
static func _tile_protea_tiles(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var n := cx + cy * 2
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	for k in 3:
		var ang := 30.0 + k * 50.0 + n * 20.0
		s += "<g transform=\"translate(64 76) rotate(%s)\">%s</g>" % [F.f(ang), F.path("M0 0 C 14 -10, 40 -10, 52 0 C 40 10, 14 10, 0 0 Z", c[4], 1.6)]
	if n % 4 == 3:
		var o := Vector2(64, 62)
		for k in 18:
			var ang := k * 20.0
			s += F.line(L._seg(o, L._polar(o, 40.0, ang)), c[3], 3.0) + F.circle(L._polar(o, 40.0, ang), 4.0, c[2], 1.2)
		s += F.circle(o, 18.0, c[3], 1.6) + F.circle(o, 8.0, c[2])
		return s
	var looks := [[c[1], c[2]], [c[7], c[1]], [c[3], c[1]], [c[1], c[2]]]
	var look: Array = looks[n % 4]
	s += _protea(Vector2(64, 74), 48.0, look[0], look[1], c[5])
	return s


# Painted houses: terraces of little flat-roofed houses in bright paint, pink, lime, turquoise,
# yellow and violet, with white-framed windows, dark doors and stepped parapets.
static func _svg_painted_houses(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	var paints := [c[1], c[2], c[3], c[4], c[5]]
	for row in 4:
		var y := row * 64.0
		for k in 4:
			var x := k * 64.0
			var h := 44.0 + 10.0 * L._h(k, row + 3)
			var paint: String = paints[(k + row * 2) % paints.size()]
			var top := y + 60.0 - h
			s += F.rect(x + 2, top, 60, h, 0, paint, 1.6)
			s += F.rect(x + 22, top - 6, 20, 6, 0, paint, 1.4)
			s += F.rect(x + 2, top - 2, 60, 3, 0, c[7])
			s += F.rect(x + 8, y + 36, 12, 24, 1, c[6] if (k + row) % 2 == 0 else c[0], 1.2)
			for w in 2:
				s += F.rect(x + 26 + w * 18, top + 10, 12, 14, 1, c[7], 1.2)
				s += F.line("M%s %s V%s" % [F.f(x + 32 + w * 18), F.f(top + 10), F.f(top + 24)], c[6], 1.0)
	return s


# Aloe spots: blue-green aloe leaf with rows of little white dashes and a darker vein.
static func _px_aloe_spots(u: float, v: float, _x: int, _y: int) -> int:
	var row := v * 12.0
	var rv := fposmod(row, 1.0)
	var shift := 0.5 if int(row) % 2 == 1 else 0.0
	var du := fposmod(u * 9.0 + shift + 0.15 * sin(v * TAU), 1.0)
	if absf(du - 0.5) < 0.2 and absf(rv - 0.5) < 0.12:
		return L._px(1, 1.0 + 0.1 * (0.12 - absf(rv - 0.5)) * 8.0)
	var mottle := L._fbm(u, v, 6, 3, 23)
	return L._px(L._aa(0, 2, clampf((mottle - 0.55) * 4.0, 0.0, 0.6)), 0.94 + 0.12 * mottle)


# --- Ghana ----------------------------------------------------------------------------------------

# Canoe paint: tiles painted like the sides of fishing canoes, in bold bands of colour with rows of
# diamonds, a big ringed circle, a zigzag or rolling waves.
static func _tile_canoe_paint(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var n := cx + cy * 2
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(0, 10, 128, 16, 0, c[1], 1.6) + F.rect(0, 102, 128, 16, 0, c[2], 1.6)
	s += F.rect(0, 28, 128, 6, 0, c[7]) + F.rect(0, 94, 128, 6, 0, c[7])
	match n % 4:
		0:
			for k in 5:
				var x := 13.0 + k * 25.5
				s += F.path(F.poly([Vector2(x, 44), Vector2(x + 11, 64), Vector2(x, 84), Vector2(x - 11, 64)]), c[3] if k % 2 == 0 else c[1], 1.6)
				s += F.circle(Vector2(x, 64), 3.0, c[7])
		1:
			for k in 4:
				s += F.circle(Vector2(64, 64), 28.0 - k * 7.0, [c[1], c[7], c[3], c[2]][k], 1.6)
			for side: float in [-1.0, 1.0]:
				s += F.rect(64 + side * 40 - 8, 56, 16, 16, 3, c[4], 1.4)
		2:
			var d := "M0 64"
			for k in 9:
				d += " L%s %s" % [F.f(8.0 + k * 15.0), F.f(46.0 if k % 2 == 0 else 82.0)]
			s += F.line(d, c[6], 12.0) + F.line(d, c[3], 7.0)
			for k in 4:
				s += F.circle(Vector2(23 + k * 30, 54 + (k % 2) * 20), 4.0, c[4], 1.2)
		3:
			for row in 2:
				var y := 52.0 + row * 24.0
				var d := "M0 %s" % F.f(y)
				for k in 4:
					d += " q16 -14 32 0" if k % 2 == 0 else " q16 14 32 0"
				s += F.line(d, c[6], 9.0) + F.line(d, [c[4], c[3]][row], 5.0)
	return s


# Cocoa grove: ridged cocoa pods in gold, orange and maroon among glossy leaves, with little white
# flowers, on deep green.
static func _svg_cocoa_grove(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(4, 47, 0.9):
		var leaf := F.path("M0 0 C 10 -12, 34 -12, 46 0 C 34 12, 10 12, 0 0 Z", c[4], 1.6) + F.line("M4 0 L42 0", c[0], 1.4)
		s += L._place(leaf, p[0], p[1], 46, float(p[2]) * 360.0)
	var pods := [c[1], c[2], c[3]]
	for p: Array in L._scatter(3, 13, 0.8):
		var col: String = pods[int(float(p[2]) * 30.0) % 3]
		var pod := F.ellipse(Vector2.ZERO, Vector2(13, 24), col, 2.0)
		for k in 3:
			pod += F.line("M%s -20 C %s -8, %s 8, %s 20" % [F.f(-6.0 + k * 6.0), F.f(-8.0 + k * 8.0), F.f(-8.0 + k * 8.0), F.f(-6.0 + k * 6.0)], c[6], 1.4, "stroke-opacity=\"0.45\"")
		pod += F.ellipse(Vector2(-5, -8), Vector2(3, 7), c[7], 0.0, 0.0, "fill-opacity=\"0.4\"")
		pod += F.rect(-2.5, -30, 5, 8, 2, c[5], 1.2)
		s += L._place(pod, p[0], p[1], 32, -30.0 + float(p[2]) * 60.0)
	for p: Array in L._scatter(5, 3, 0.95):
		var flower := ""
		for k in 5:
			flower += F.circle(L._polar(Vector2.ZERO, 3.2, k * 72.0), 2.2, c[7])
		s += L._place(flower + F.circle(Vector2.ZERO, 1.6, c[2]), p[0], p[1], 6, 0.0)
	return s


# Strip weave: narrow woven strips sewn side by side, each running through blocks of our own: plain
# warp stripes, bars, little steps and checks, the blocks staggered from strip to strip.
static func _px_strip_weave(u: float, v: float, _x: int, _y: int) -> int:
	var strips := 6.0
	var su := fposmod(u * strips, 1.0)
	var strip := int(u * strips)
	if su < 0.025 or su > 0.975:
		return L._px(6, 0.85)
	var blocks := 6.0
	var bv := fposmod(v * blocks + strip * 0.5, 1.0)
	var block := int(v * blocks + strip * 0.5)
	var kind := (block + strip * 2) % 4
	match kind:
		0:
			return L._px(1 if fposmod(su * 7.0, 1.0) < 0.4 else 0, 0.98)
		1:
			var bar := fposmod(bv * 5.0, 1.0) < 0.5
			return L._px(2 if bar else 0, 1.0)
		2:
			var step := absf(su - 0.5) * 2.0
			var tri := fposmod(bv * 2.0, 1.0)
			return L._px(1 if step < tri else 2, 1.0)
		_:
			var check := (int(su * 4.0) + int(bv * 4.0)) % 2 == 0
			return L._px(0 if check else 1, 1.02)


# --- Ethiopia -------------------------------------------------------------------------------------

# Basket lids: the top of a coiled woven basket on every tile, rings of straw banded with zigzags,
# triangles and checks in magenta, saffron, purple and green round a little knob, the colours
# turning from tile to tile.
static func _tile_basket_lids(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var n := cx + cy * 2
	var o := Vector2(64, 64)
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.circle(o, 56.0, c[5], 2.0)
	var bands := [c[1], c[2], c[3], c[4]]
	for ring in 4:
		var r1 := 54.0 - ring * 12.0
		var r0 := r1 - 10.0
		var col: String = bands[(ring + n) % 4]
		var count := 18 - ring * 3
		match (ring + n) % 3:
			0:
				for k in count:
					var a0 := k * 360.0 / count
					var a1 := (k + 0.5) * 360.0 / count
					var a2 := (k + 1) * 360.0 / count
					s += F.path(F.poly([L._polar(o, r0, a0), L._polar(o, r1, a1), L._polar(o, r0, a2)]), col, 0.0)
			1:
				for k in count:
					var a := (k + 0.5) * 360.0 / count
					s += F.path(F.poly([L._polar(o, r0, a - 6.0), L._polar(o, r1, a - 6.0), L._polar(o, r1, a + 6.0), L._polar(o, r0, a + 6.0)]), col, 0.0)
			_:
				s += F.line(L._arc(o, (r0 + r1) * 0.5, 0.0, 359.9), col, 6.0)
		s += F.line(L._arc(o, r0, 0.0, 359.9), c[6], 1.0, "stroke-opacity=\"0.35\"")
	s += F.circle(o, 9.0, bands[n % 4], 1.6) + F.circle(o, 3.0, c[5])
	return s


# Coffee cherry: sprigs of glossy coffee leaves with clusters of red and golden cherries and little
# white starry flowers, on deep green.
static func _svg_coffee_cherry(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(3, 61, 0.85):
		var g := F.line("M-34 0 L34 0", c[5], 3.0)
		for k in 4:
			var x := -26.0 + k * 17.0
			g += F.path("M%s 0 C %s -10, %s -22, %s -26 C %s -18, %s -8, %s 0 Z" % [F.f(x), F.f(x - 2.0), F.f(x + 6.0), F.f(x + 14.0), F.f(x + 14.0), F.f(x + 8.0), F.f(x)], c[3], 1.5)
			g += F.path("M%s 0 C %s 10, %s 22, %s 26 C %s 18, %s 8, %s 0 Z" % [F.f(x), F.f(x - 2.0), F.f(x + 6.0), F.f(x + 14.0), F.f(x + 14.0), F.f(x + 8.0), F.f(x)], c[4], 1.5)
		for k in 3:
			var at := Vector2(-20.0 + k * 17.0, 0.0)
			for m in 3:
				g += F.circle(at + Vector2(-4.0 + m * 4.0, (m % 2) * 5.0 - 2.0), 4.6, c[1] if (k + m) % 3 != 0 else c[2], 1.3)
		s += L._place(g, p[0], p[1], 40, float(p[2]) * 360.0)
	for p: Array in L._scatter(5, 9, 0.95):
		s += L._place(F.path(F.poly(F.star_points(Vector2.ZERO, 5.0, 0.45, 5)), c[7], 0.0, "fill-opacity=\"0.85\""), p[0], p[1], 6, float(p[2]) * 72.0)
	return s


# Coffee beans: a heap of roasted beans, each a glossy oval with a dark crease down its middle,
# turned every which way.
static func _px_coffee_beans(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 7, 71, 0.6)
	var rim := L._vd2 - L._vd1
	if rim < 0.028:
		return L._px(2, 0.7)
	var ang := L._h(L._vid, 5) * PI
	var axis := Vector2(cos(ang), sin(ang))
	var across := L._voff.dot(Vector2(-axis.y, axis.x))
	if absf(across) < 0.006 and L._vd1 < 0.045:
		return L._px(2, 0.8)
	var along := L._voff.dot(axis)
	var lit := clampf(1.0 - L._vd1 * 14.0, 0.0, 1.0)
	var shade := 0.88 + 0.16 * L._h(L._vid, 9) + 0.12 * lit * (1.0 if across < 0.0 else 0.3)
	if across < -0.01 and across > -0.022 and absf(along) < 0.03:
		return L._px(L._code(0, 7, 1), 1.12)
	return L._px(0 if L._h(L._vid, 13) < 0.7 else 1, shade)


# --- Madagascar -----------------------------------------------------------------------------------

## A baobab (SVG) standing on the ground at `o`: a fat bottle trunk and a few stubby branches with
## tufts of leaves, `h` tall.
static func _baobab(o: Vector2, h: float, trunk: String, leaf: String) -> String:
	var w := h * 0.2
	var d := "M%s %s C %s %s, %s %s, %s %s L %s %s C %s %s, %s %s, %s %s Z" % [F.f(o.x - w), F.f(o.y), F.f(o.x - w * 1.25), F.f(o.y - h * 0.5), F.f(o.x - w * 0.7), F.f(o.y - h * 0.75),
		F.f(o.x - w * 0.55), F.f(o.y - h * 0.8), F.f(o.x + w * 0.55), F.f(o.y - h * 0.8), F.f(o.x + w * 0.7), F.f(o.y - h * 0.75), F.f(o.x + w * 1.25), F.f(o.y - h * 0.5), F.f(o.x + w), F.f(o.y)]
	var g := ""
	for k in 5:
		var ang := -150.0 + k * 30.0
		var root := Vector2(o.x + (k - 2) * w * 0.25, o.y - h * 0.78)
		var tip := L._polar(root, h * 0.22, ang)
		g += F.inked("M%s %s L%s %s" % [F.f(root.x), F.f(root.y), F.f(tip.x), F.f(tip.y)], trunk, h * 0.035, 1.2)
		g += F.ellipse(tip, Vector2(h * 0.1, h * 0.05), leaf, 1.2, ang + 90.0)
	return F.path(d, trunk, 1.6) + g


# Baobab tiles: giant baobabs against a sunset, a low sun or a rising moon behind them over red
# earth, one or two to a tile.
static func _tile_baobab_tiles(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var n := cx + cy * 2
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	s += F.rect(0, 70, 128, 22, 0, c[2], 0.0, "fill-opacity=\"0.45\"")
	s += F.circle(Vector2(40 + n * 16, 62), 18.0 if n % 2 == 0 else 12.0, c[3] if n % 2 == 0 else c[7], 1.4)
	s += F.rect(0, 104, 128, 24, 0, c[1], 1.6)
	if n % 2 == 0:
		s += _baobab(Vector2(70, 108), 82.0, c[6], c[4])
	else:
		s += _baobab(Vector2(38, 108), 64.0, c[6], c[4]) + _baobab(Vector2(94, 108), 76.0, c[6], c[4])
	return s


# Vanilla vine: climbing vanilla with pale green-gold orchid flowers, long dark pods and glossy
# leaves, on cream.
static func _svg_vanilla_vine(c: PackedStringArray, _cols: Array) -> String:
	var s := F.rect(0, 0, 256, 256, 0, c[0])
	for p: Array in L._scatter(3, 31, 0.8):
		var vine := F.line("M-30 20 C -12 10, 8 14, 30 -20", c[4], 3.0)
		vine += F.path("M-14 12 C -10 2, 0 -2, 6 -4 C 2 6, -6 12, -14 12 Z", c[3], 1.4)
		vine += F.path("M10 -4 C 18 -12, 26 -12, 30 -8 C 24 0, 16 0, 10 -4 Z", c[3], 1.4)
		for k in 3:
			vine += F.line("M%s %s q4 18 -2 32" % [F.f(-20.0 + k * 9.0), F.f(16.0 - k * 4.0)], c[6], 4.5)
			vine += F.line("M%s %s q4 18 -2 32" % [F.f(-20.0 + k * 9.0), F.f(16.0 - k * 4.0)], c[2], 3.0)
		s += L._place(vine, p[0], p[1], 46, float(p[2]) * 360.0)
	for p: Array in L._scatter(4, 11, 0.85):
		var flower := ""
		for k in 5:
			var ang := k * 72.0 + float(p[2]) * 40.0
			flower += F.ellipse(L._polar(Vector2.ZERO, 8.0, ang), Vector2(8, 3.6), c[1], 1.2, ang)
		flower += F.circle(Vector2.ZERO, 5.0, c[5], 1.2) + F.circle(Vector2(1, 1), 2.0, c[7])
		s += L._place(flower, p[0], p[1], 18, 0.0)
	return s


# Chameleon skin: fine pebbled scales in bands of colour that shift along the body, with a pale
# stripe and spots here and there.
static func _px_chameleon_skin(u: float, v: float, _x: int, _y: int) -> int:
	L._voronoi(u, v, 22, 83, 0.7)
	var rim := L._vd2 - L._vd1
	var band := sin(v * TAU * 3.0 + (L._fbm(u, v, 3, 2, 29) - 0.5) * 4.0)
	var slot := 0 if band < 0.35 else 1
	if absf(fposmod(u * 2.0 + 0.1 * sin(v * TAU), 1.0) - 0.5) < 0.04:
		slot = 2
	var shade := 0.92 + 0.14 * clampf(1.0 - L._vd1 * 30.0, 0.0, 1.0)
	if rim < 0.006:
		return L._px(L._code(slot, 6, 1), 0.85)
	return L._px(slot, shade)


# --- Arabian Peninsula ----------------------------------------------------------------------------

# Carved screen: a lattice of turned wooden beads and spindles of our own, diamond openings between
# them showing the light behind, a round rosette of petals in the middle of every tile.
static func _tile_carved_screen(c: PackedStringArray, _cols: Array, cx: int, cy: int) -> String:
	var n := cx + cy * 2
	var s := F.rect(0, 0, 128, 128, 0, c[0])
	var wood := c[1]
	var step := 21.333
	for k in 7:
		var t := k * step
		s += F.line("M%s 0 V128" % F.f(t), c[6], 7.0) + F.line("M0 %s H128" % F.f(t), c[6], 7.0)
		s += F.line("M%s 0 V128" % F.f(t), wood, 4.4) + F.line("M0 %s H128" % F.f(t), wood, 4.4)
	for j in 7:
		for i in 7:
			var at := Vector2(i * step, j * step)
			if (i + j) % 2 == 0:
				s += F.circle(at, 5.2, c[2], 1.4)
			else:
				s += F.path(F.poly([at + Vector2(0, -5.5), at + Vector2(5.5, 0), at + Vector2(0, 5.5), at + Vector2(-5.5, 0)]), wood, 1.4)
	var o := Vector2(64, 64)
	s += F.circle(o, 24.0, wood, 2.0)
	for k in 8:
		var ang := k * 45.0 + (22.5 if n % 2 == 1 else 0.0)
		s += F.ellipse(L._polar(o, 13.0, ang), Vector2(9, 4.5), c[3] if k % 2 == 0 else c[4], 1.4, ang)
	s += F.circle(o, 5.0, c[2], 1.4)
	return s


# Dune ripples: wind-rippled sand over long dune ridges, lit on one side and shaded on the other.
static func _px_dune_ripples(u: float, v: float, _x: int, _y: int) -> int:
	var ridge := sin((u + 0.35 * sin(v * TAU) + 0.08 * sin(v * TAU * 3.0)) * TAU * 2.0)
	var ripple := sin((v + 0.05 * sin(u * TAU * 2.0)) * TAU * 14.0 + (L._fbm(u, v, 4, 2, 37) - 0.5) * 3.0)
	if ridge > 0.92:
		return L._px(2, 1.15)
	var slot := 0 if ridge > -0.1 else 1
	var shade := 1.0 + 0.06 * ripple + (0.08 if ridge > 0.5 else 0.0)
	if ripple > 0.8:
		return L._px(L._code(slot, 2, 1), shade)
	return L._px(slot, shade)


# Pearl nacre: the inside of a pearl shell, soft swirling bands that shimmer pink, sea-green and gold
# over a milky ground.
static func _px_pearl_nacre(u: float, v: float, _x: int, _y: int) -> int:
	var swirl := L._fbm(u, v, 3, 3, 59)
	var t := fposmod((swirl * 3.0 + u * 0.5 + v * 0.25) * 2.0, 1.0)
	var slot := 0
	if t < 0.18:
		slot = 1
	elif t > 0.5 and t < 0.62:
		slot = 2
	var glow := 0.95 + 0.25 * pow(clampf(1.0 - absf(t - 0.35) * 4.0, 0.0, 1.0), 2.0)
	if slot != 0:
		return L._px(L._code(0, slot, 2), glow)
	return L._px(0, glow)
