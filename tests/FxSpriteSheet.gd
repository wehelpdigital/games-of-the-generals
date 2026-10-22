extends SceneTree
## Draws every FxSprites picture (sprites, ground patterns and board-glow tiles) into one contact
## sheet PNG on a checker, to check the art. Works headless:
##   godot --headless --path . -s res://tests/FxSpriteSheet.gd -- --out=<file.png> [--only=sprites|patterns|tiles]

const CELL := 136


func _init() -> void:
	var out := "user://fx_sprites.png"
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	var names: Array = []
	if only in ["", "sprites"]:
		names += FxSprites.SPRITES
	if only in ["", "patterns"]:
		names += FxSprites.PATTERNS
	if only in ["", "tiles"]:
		names += BoardTiles.TILES.keys()
	var columns := 8
	var rows := ceili(names.size() / float(columns))
	var sheet := Image.create_empty(CELL * columns, CELL * maxi(rows, 1), false, Image.FORMAT_RGBA8)
	for y in sheet.get_height():
		for x in sheet.get_width():
			var light := ((x / 8) + (y / 8)) % 2 == 0
			sheet.set_pixel(x, y, Color("8a849c") if light else Color("6f6984"))
	var failures := 0
	for i in names.size():
		var tex := FxSprites.texture(names[i])
		var img := tex.get_image() if tex else null
		if img == null or img.is_empty():
			print("  FAIL  %s did not draw" % names[i])
			failures += 1
			continue
		img = img.duplicate() as Image
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		var fit := minf((CELL - 8.0) / img.get_width(), (CELL - 8.0) / img.get_height())
		img.resize(maxi(1, int(img.get_width() * fit)), maxi(1, int(img.get_height() * fit)), Image.INTERPOLATE_LANCZOS)
		var at := Vector2i((i % columns) * CELL + (CELL - img.get_width()) / 2, (i / columns) * CELL + (CELL - img.get_height()) / 2)
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)
		var used := img.get_used_rect()
		if used.size.x < 4:
			print("  FAIL  %s is empty" % names[i])
			failures += 1
	sheet.save_png(out)
	print("%s: %d pictures, %d failures -> %s" % ["PASS" if failures == 0 else "FAIL", names.size(), failures, out])
	quit(0 if failures == 0 else 1)
