extends SceneTree
## Renders SVGs to PNGs at any width with Godot's own SVG renderer (ThorVG), so the store art gets
## the logo and the icon sharp at every size without a browser. tools/store/build.py runs it:
##   godot --headless --path . --script res://tools/store/render_svg.gd -- <in.svg>=<out.png>@<width> ...
## Paths are res:// or absolute; the height follows the SVG's aspect ratio. The PNG keeps the alpha.


func _init() -> void:
	var failed := 0
	for arg in OS.get_cmdline_user_args():
		if not arg.contains("=") or not arg.contains("@"):
			continue
		var source := arg.get_slice("=", 0)
		var target := arg.get_slice("=", 1).get_slice("@", 0)
		var width := int(arg.get_slice("@", 1))
		var svg := FileAccess.get_file_as_string(source)
		if svg == "":
			push_error("Can't read " + source)
			failed += 1
			continue
		var natural := _natural_width(svg)
		var image := Image.new()
		var err := image.load_svg_from_string(svg, float(width) / natural)
		if err != OK:
			push_error("Can't render %s (error %d)" % [source, err])
			failed += 1
			continue
		if image.get_width() != width:
			image.resize(width, roundi(image.get_height() * float(width) / image.get_width()), Image.INTERPOLATE_LANCZOS)
		image.save_png(target)
		print("%s -> %s (%dx%d)" % [source, target, image.get_width(), image.get_height()])
	quit(1 if failed > 0 else 0)


## The width the SVG draws at scale 1: its width attribute, else its viewBox.
func _natural_width(svg: String) -> float:
	var head := svg.get_slice(">", 0)
	var regex := RegEx.create_from_string("width=\"([0-9.]+)")
	var found := regex.search(head)
	if found:
		return float(found.get_string(1))
	regex = RegEx.create_from_string("viewBox=\"[-0-9.]+ [-0-9.]+ ([0-9.]+)")
	found = regex.search(head)
	return float(found.get_string(1)) if found else 1000.0
