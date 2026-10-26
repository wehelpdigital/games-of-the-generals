extends SceneTree
## Makes the Android launcher icons and the Play Store icon from the app icon (res://icon.svg, which
## tools/brand/generate_logo.js draws): the shield-and-star emblem, its night-purple tile and a
## one-colour silhouette for themed icons. Run it after changing the logo:
##   godot --headless --path . --script res://tools/android/make_icons.gd
## Writes assets/brand/android/ (git-tracked; a .gdignore keeps Godot from importing the files, so
## they stay out of the game's .pck: the Android export reads them straight from disk):
##   icon_192.png             legacy launcher icon (Android 7 before adaptive icons), the rounded tile
##   adaptive_foreground.png  432x432 (108 dp): the emblem inside the 66 dp safe circle, transparent
##   adaptive_background.png  432x432: the tile's purple gradient, full bleed (the launcher masks it)
##   adaptive_monochrome.png  432x432: the shield with the star cut out, for Android 13+ themed icons
##   play_store_512.png       512x512 Play Console listing icon (square; Play rounds the corners)
##   feature_graphic.png      1024x500 Play Store feature graphic: the logo on the tile's purple
##   *.svg                    the sources of the above

const OUT := "res://assets/brand/android"
const SIZE := 432.0  # Adaptive icon layers: 108 dp at 4x.
## The emblem is drawn in icon.svg's 256 px frame; this moves the shield's centre (128, 125) to the
## middle of the 432 px canvas. At scale 1 its farthest point (the top corners with their rim) is
## about 127 px from the centre, inside the 132 px (66 dp) circle every launcher mask keeps.
const EMBLEM_SHIFT := Vector2(88, 91)
const TILE_TOP := "#4a35a6"
const TILE_BOTTOM := "#1d1736"
## icon.svg's shield and star outlines (the same numbers generate_logo.js uses).
const SHIELD := "M 128 26 C 162 26 192 36 217 51 Q 224 55 224 64 L 224 118 C 224 170 185 203 128 224 C 71 203 32 170 32 118 L 32 64 Q 32 55 39 51 C 64 36 94 26 128 26 Z"


func _init() -> void:
	var icon := FileAccess.get_file_as_string("res://icon.svg")
	if icon == "":
		push_error("res://icon.svg not found")
		quit(1)
		return
	var defs := icon.get_slice("<defs>", 1).get_slice("</defs>", 0)
	var body := PackedStringArray()
	for line in icon.get_slice("</defs>", 1).split("\n"):
		var t := line.strip_edges()
		if t == "" or t.begins_with("<rect") or t.begins_with("</svg") or t.begins_with("<!--"):
			continue  # The tile and its rim are the background layer's job.
		body.append(t)
	var emblem := "\n".join(body)
	var star := _star_points(icon)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if not FileAccess.file_exists(OUT + "/.gdignore"):
		FileAccess.open(OUT + "/.gdignore", FileAccess.WRITE).store_string("")

	var foreground := _svg(SIZE, "<defs>%s</defs>\n<g transform=\"translate(%d %d)\">\n%s\n</g>" % [defs, EMBLEM_SHIFT.x, EMBLEM_SHIFT.y, emblem])
	var background := _svg(SIZE, _tile_defs() + "<rect x=\"0\" y=\"0\" width=\"432\" height=\"432\" fill=\"url(#bg)\"/>\n"
		+ "<circle cx=\"216\" cy=\"200\" r=\"190\" fill=\"url(#glow)\"/>")
	# Themed icons only use the alpha channel: the shield, with the star as a hole (even-odd fill).
	var monochrome := _svg(SIZE, "<g transform=\"translate(%d %d)\"><path d=\"%s M %s Z\" fill=\"#ffffff\" fill-rule=\"evenodd\" stroke=\"#ffffff\" stroke-width=\"12\" stroke-linejoin=\"round\"/></g>"
		% [EMBLEM_SHIFT.x, EMBLEM_SHIFT.y, SHIELD, star])
	var play := _svg(512.0, "<g transform=\"scale(%f)\">%s<rect x=\"0\" y=\"0\" width=\"432\" height=\"432\" fill=\"url(#bg)\"/>"
		% [512.0 / SIZE, _tile_defs()] + "<circle cx=\"216\" cy=\"200\" r=\"190\" fill=\"url(#glow)\"/>"
		+ "<defs>%s</defs><g transform=\"translate(216 216) scale(1.22) translate(-128 -125)\">%s</g></g>" % [defs, emblem])

	var ok := true
	ok = _write("adaptive_foreground", foreground, 1.0) and ok
	ok = _write("adaptive_background", background, 1.0) and ok
	ok = _write("adaptive_monochrome", monochrome, 1.0) and ok
	ok = _write("play_store_512", play, 1.0) and ok
	ok = _write_png("icon_192", icon, 0.75) and ok
	ok = _feature_graphic() and ok
	print("Android icons in ", ProjectSettings.globalize_path(OUT) if ok else "FAILED")
	quit(0 if ok else 1)


## The logo (assets/brand/src/logo.png, from tools/brand) centred on the purple, without alpha as
## Play asks; nothing important near the edges, which some layouts crop.
func _feature_graphic() -> bool:
	var size := Vector2i(1024, 500)
	var svg := ("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"1024\" height=\"500\" viewBox=\"0 0 1024 500\">"
		+ "<defs><linearGradient id=\"bg\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"500\" gradientUnits=\"userSpaceOnUse\">"
		+ "<stop offset=\"0\" stop-color=\"%s\"/><stop offset=\"1\" stop-color=\"%s\"/></linearGradient>"
		+ "<radialGradient id=\"glow\" cx=\"512\" cy=\"240\" r=\"420\" gradientUnits=\"userSpaceOnUse\">"
		+ "<stop offset=\"0\" stop-color=\"#8f7bff\" stop-opacity=\"0.5\"/><stop offset=\"1\" stop-color=\"#8f7bff\" stop-opacity=\"0\"/>"
		+ "</radialGradient></defs><rect width=\"1024\" height=\"500\" fill=\"url(#bg)\"/>"
		+ "<circle cx=\"512\" cy=\"240\" r=\"420\" fill=\"url(#glow)\"/></svg>") % [TILE_TOP, TILE_BOTTOM]
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK:
		push_error("feature graphic: background render failed")
		return false
	var logo := Image.load_from_file(ProjectSettings.globalize_path("res://assets/brand/src/logo.png"))
	if logo == null or logo.is_empty():
		push_error("feature graphic: assets/brand/src/logo.png missing")
		return false
	var height := 430
	var width := roundi(float(logo.get_width()) * height / logo.get_height())
	logo.resize(width, height, Image.INTERPOLATE_LANCZOS)
	image.convert(Image.FORMAT_RGBA8)
	logo.convert(Image.FORMAT_RGBA8)
	image.blend_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), Vector2i((size.x - width) / 2, (size.y - height) / 2))
	image.convert(Image.FORMAT_RGB8)
	var err := image.save_png(ProjectSettings.globalize_path(OUT + "/feature_graphic.png"))
	print("  feature_graphic.png %dx%d" % [image.get_width(), image.get_height()])
	return err == OK


func _tile_defs() -> String:
	return ("<defs><linearGradient id=\"bg\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"432\" gradientUnits=\"userSpaceOnUse\">"
		+ "<stop offset=\"0\" stop-color=\"%s\"/><stop offset=\"1\" stop-color=\"%s\"/></linearGradient>"
		+ "<radialGradient id=\"glow\" cx=\"216\" cy=\"200\" r=\"190\" gradientUnits=\"userSpaceOnUse\">"
		+ "<stop offset=\"0\" stop-color=\"#8f7bff\" stop-opacity=\"0.45\"/><stop offset=\"1\" stop-color=\"#8f7bff\" stop-opacity=\"0\"/>"
		+ "</radialGradient></defs>\n") % [TILE_TOP, TILE_BOTTOM]


## The star outline's points from icon.svg (the polygon drawn with the ink stroke), as path data.
func _star_points(icon: String) -> String:
	for line in icon.split("\n"):
		var t := line.strip_edges()
		if t.begins_with("<polygon points=\"") and t.contains("fill=\"none\""):
			var pts := t.get_slice("points=\"", 1).get_slice("\"", 0).split(" ")
			return " L ".join(pts).replace(",", " ")
	return ""


func _svg(size: float, inner: String) -> String:
	return "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\">\n%s\n</svg>\n" \
		% [size, size, size, size, inner]


func _write(file: String, svg: String, scale: float) -> bool:
	var f := FileAccess.open("%s/%s.svg" % [OUT, file], FileAccess.WRITE)
	f.store_string(svg)
	f.close()
	return _write_png(file, svg, scale)


func _write_png(file: String, svg: String, scale: float) -> bool:
	var image := Image.new()
	var err := image.load_svg_from_string(svg, scale)
	if err != OK:
		push_error("%s: SVG render failed (%d)" % [file, err])
		return false
	err = image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT, file]))
	print("  %s.png %dx%d" % [file, image.get_width(), image.get_height()])
	return err == OK
