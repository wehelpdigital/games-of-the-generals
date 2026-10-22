extends SceneTree
## GifDecoder checks against frames rendered by Pillow (tests/fixtures/gif): full and partial
## frames with local colour tables, transparency with "restore to background" disposal, and an
## interlaced image; plus frame delays and the frame cap. Optionally times real GIFs:
##   godot --headless --path . --script res://tests/GifDecoderTest.gd -- [--time=<dir of .gif files>]

const DIR := "res://tests/fixtures/gif/"

var failures := 0


func _init() -> void:
	_check_fixture("basic", 3, [0.05, 0.1, 0.15])
	_check_fixture("transparent", 3, [0.08, 0.08, 0.08])
	_check_fixture("interlaced", 1, [0.1])
	var capped := _decode(FileAccess.get_file_as_bytes(DIR + "basic.gif"), 2)
	_check(capped.frames.size() == 2 and capped.done, "the frame cap stops decoding")
	var junk := GifDecoder.new()
	_check(not junk.open("not a gif".to_utf8_buffer()) and junk.error != "", "non-GIF data is refused")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--time="):
			_time_dir(arg.trim_prefix("--time="))
	print("\n%s (%d failure%s)" % ["PASS" if failures == 0 else "FAIL", failures, "" if failures == 1 else "s"])
	quit(0 if failures == 0 else 1)


func _check_fixture(name: String, count: int, delays: Array) -> void:
	var gif := _decode(FileAccess.get_file_as_bytes(DIR + name + ".gif"))
	_check(gif.error == "", "%s decodes (%s)" % [name, gif.error])
	_check(gif.frames.size() == count, "%s has %d frames (got %d)" % [name, count, gif.frames.size()])
	for i in mini(count, gif.frames.size()):
		var expected := Image.load_from_file(DIR + "%s_%d.png" % [name, i])
		expected.convert(Image.FORMAT_RGBA8)
		var got: Image = gif.frames[i]["image"]
		_check(_same(got, expected), "%s frame %d matches Pillow's" % [name, i])
		_check(absf(float(gif.frames[i]["delay"]) - float(delays[i])) < 0.001, "%s frame %d delay %.2f s" % [name, i, delays[i]])


func _decode(bytes: PackedByteArray, cap := 40) -> GifDecoder:
	var gif := GifDecoder.new()
	if gif.open(bytes, cap):
		while gif.decode_next():
			pass
	return gif


## Pixels match where either is opaque; fully transparent pixels only need to be transparent.
func _same(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size():
		return false
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if p.a < 0.5 and q.a < 0.5:
				continue
			if absf(p.r - q.r) > 0.01 or absf(p.g - q.g) > 0.01 or absf(p.b - q.b) > 0.01 or absf(p.a - q.a) > 0.01:
				print("    first difference at %d,%d: %s vs %s" % [x, y, p, q])
				return false
	return true


func _time_dir(dir: String) -> void:
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".gif"):
			continue
		var bytes := FileAccess.get_file_as_bytes(dir.path_join(file))
		var start := Time.get_ticks_usec()
		var gif := _decode(bytes)
		var ms := (Time.get_ticks_usec() - start) / 1000.0
		print("  time  %s: %dx%d, %d frames in %.0f ms (%.1f ms a frame) %s" % [file, gif.width, gif.height, gif.frames.size(), ms, ms / maxf(1, gif.frames.size()), gif.error])


func _check(condition: bool, what: String) -> void:
	print(("  ok    " if condition else "  FAIL  ") + what)
	if not condition:
		failures += 1
