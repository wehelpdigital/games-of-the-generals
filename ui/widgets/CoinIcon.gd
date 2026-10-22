class_name CoinIcon
extends Control
## A chunky gold credit coin (drawn, no texture): ink rim, inner ring and a star. texture() gives
## the same coin as a picture, for button icons and rich text.

static var _textures := {}


func _init(diameter := 28.0) -> void:
	custom_minimum_size = Vector2(diameter, diameter)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var d := minf(size.x, size.y)
	var c := size / 2.0
	var r := d / 2.0
	draw_circle(c + Vector2(0, r * 0.08), r, AppTheme.INK, true, -1.0, true)
	draw_circle(c, r, AppTheme.INK, true, -1.0, true)
	draw_circle(c, r * 0.86, AppTheme.GOLD, true, -1.0, true)
	draw_circle(c, r * 0.64, Color("ffd25e"), true, -1.0, true)
	draw_arc(c, r * 0.64, 0.0, TAU, 32, Color(AppTheme.INK, 0.35), maxf(1.0, d * 0.05), true)
	var star := PackedVector2Array()
	for i in 10:
		var radius := r * (0.42 if i % 2 == 0 else 0.19)
		star.append(c + Vector2.from_angle(-PI / 2.0 + TAU * i / 10.0) * radius)
	draw_colored_polygon(star, Color("fff3c4"))
	draw_polyline(star + PackedVector2Array([star[0]]), Color(AppTheme.INK, 0.5), maxf(1.0, d * 0.035), true)


## The coin as a picture `side` pixels across, made once per size and ink colour. Ask for about
## twice the size it shows at, so it stays sharp where the UI is scaled up.
static func texture(side := 48) -> Texture2D:
	var key := "%d:%s" % [side, AppTheme.INK.to_html(false)]
	if _textures.has(key):
		return _textures[key]
	var star := PackedStringArray()
	for i in 10:  # The drawn coin's star, in a 100-unit box with the coin's centre at (50, 48).
		var at := Vector2(50, 48) + Vector2.from_angle(-PI / 2.0 + TAU * i / 10.0) * (20.2 if i % 2 == 0 else 9.1)
		star.append("%.1f,%.1f" % [at.x, at.y])
	var ink := "#" + AppTheme.INK.to_html(false)
	var svg := ("<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100' viewBox='0 0 100 100'>"
		+ "<circle cx='50' cy='52' r='48' fill='{ink}'/><circle cx='50' cy='48' r='48' fill='{ink}'/>"
		+ "<circle cx='50' cy='48' r='41.3' fill='#{gold}'/>"
		+ "<circle cx='50' cy='48' r='30.7' fill='#ffd25e' stroke='{ink}' stroke-opacity='0.35' stroke-width='4.8'/>"
		+ "<polygon points='{star}' fill='#fff3c4' stroke='{ink}' stroke-opacity='0.5' stroke-width='3.4' stroke-linejoin='round'/>"
		+ "</svg>").format({"ink": ink, "gold": AppTheme.GOLD.to_html(false), "star": " ".join(star)})
	var image := Image.new()
	if image.load_svg_from_string(svg, side / 100.0) != OK:
		image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
		image.fill(AppTheme.GOLD)
	var picture := ImageTexture.create_from_image(image)
	_textures[key] = picture
	return picture
