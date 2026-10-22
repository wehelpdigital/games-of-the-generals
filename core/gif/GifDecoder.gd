class_name GifDecoder
extends RefCounted
## Decodes GIF87a / GIF89a files into RGBA frames, for GIFs in chat (Godot can't load GIFs).
## Written for the game from the GIF89a specification: LZW image data, global and local colour
## tables, transparency, frame delays, interlacing and the three disposal methods.
##
## Resumable, so a GIF never stalls a frame on the web build: open() reads the header, then each
## decode_next() call composes one frame.
##
##     var gif := GifDecoder.new()
##     if gif.open(bytes):
##         while gif.decode_next():
##             await get_tree().process_frame
##     # gif.frames: [{image: Image, delay: float}]

const MAX_SIDE := 512  ## Bigger GIFs are refused (chat uses ~100 px renditions).
const MIN_DELAY := 0.02  ## Browsers treat shorter delays as 0.1 s; so do we.

var width := 0
var height := 0
var frames: Array[Dictionary] = []
var done := false
var error := ""
var max_frames := 40

var _data: PackedByteArray
var _pos := 0
var _global: PackedByteArray  # RGB triples
var _canvas: PackedByteArray  # RGBA, width * height * 4
var _delay := 0.1
var _transparent := -1
var _disposal := 0


## Reads the header and global colour table. False (with `error`) when it isn't a usable GIF.
func open(data: PackedByteArray, frame_cap := 40) -> bool:
	_data = data
	_pos = 0
	max_frames = frame_cap
	frames.clear()
	done = false
	if data.size() < 13 or data.slice(0, 3).get_string_from_ascii() != "GIF":
		return _fail("not a GIF")
	width = _u16(6)
	height = _u16(8)
	if width <= 0 or height <= 0 or width > MAX_SIDE or height > MAX_SIDE:
		return _fail("unsupported size %dx%d" % [width, height])
	var packed := data[10]
	_pos = 13
	if packed & 0x80:
		var count := 1 << ((packed & 7) + 1)
		if _pos + count * 3 > data.size():
			return _fail("truncated colour table")
		_global = data.slice(_pos, _pos + count * 3)
		_pos += count * 3
	_canvas = PackedByteArray()
	_canvas.resize(width * height * 4)  # Starts fully transparent.
	return true


## Decodes the next frame into `frames`. True while more may follow.
func decode_next() -> bool:
	if done:
		return false
	while _pos < _data.size():
		var block := _data[_pos]
		_pos += 1
		match block:
			0x21:  # Extension.
				if _pos >= _data.size():
					break
				var label := _data[_pos]
				_pos += 1
				if label == 0xF9:
					_read_control()
				else:
					_skip_blocks()
			0x2C:  # Image.
				if not _read_image():
					done = true
					return false
				if frames.size() >= max_frames:
					done = true
					return false
				return true
			0x3B:  # Trailer.
				done = true
				return false
			_:
				error = "bad block %d" % block
				done = true
				return false
	done = true
	return false


func _read_control() -> void:
	# Block size (4), packed, delay (1/100 s), transparent index, terminator.
	if _pos + 6 > _data.size():
		_pos = _data.size()
		return
	var packed := _data[_pos + 1]
	_disposal = (packed >> 2) & 7
	var hundredths := _data[_pos + 2] | (_data[_pos + 3] << 8)
	_delay = hundredths / 100.0
	if _delay < MIN_DELAY:
		_delay = 0.1
	_transparent = _data[_pos + 4] if packed & 1 else -1
	_pos += 5
	_skip_blocks()


func _read_image() -> bool:
	if _pos + 9 > _data.size():
		return _fail("truncated image")
	var left := _u16(_pos)
	var top := _u16(_pos + 2)
	var w := _u16(_pos + 4)
	var h := _u16(_pos + 6)
	var packed := _data[_pos + 8]
	_pos += 9
	var palette := _global
	if packed & 0x80:
		var count := 1 << ((packed & 7) + 1)
		palette = _data.slice(_pos, _pos + count * 3)
		_pos += count * 3
	var interlaced := (packed & 0x40) != 0
	if _pos >= _data.size():
		return _fail("truncated image data")
	var min_size := _data[_pos]
	_pos += 1
	var indices := _lzw(min_size, _collect_blocks(), w * h)
	var previous := _canvas.duplicate() if _disposal == 3 else PackedByteArray()
	_paint(indices, palette, left, top, w, h, interlaced)
	var image := Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, _canvas)
	frames.append({"image": image, "delay": _delay})
	# Disposal before the next frame: 2 clears the frame's area, 3 restores what was there.
	if _disposal == 2:
		_clear(left, top, w, h)
	elif _disposal == 3:
		_canvas = previous
	_delay = 0.1
	_transparent = -1
	_disposal = 0
	return true


func _paint(indices: PackedByteArray, palette: PackedByteArray, left: int, top: int, w: int, h: int, interlaced: bool) -> void:
	var colors := palette.size() / 3
	var rows := _row_order(h, interlaced)
	var i := 0
	for r in h:
		var y := top + rows[r]
		if y >= height:
			i += w
			continue
		var base := y * width
		for x in w:
			if i >= indices.size():
				return
			var index := indices[i]
			i += 1
			var cx := left + x
			if index == _transparent or index >= colors or cx >= width:
				continue
			var o := (base + cx) * 4
			var p := index * 3
			_canvas[o] = palette[p]
			_canvas[o + 1] = palette[p + 1]
			_canvas[o + 2] = palette[p + 2]
			_canvas[o + 3] = 255


## Interlaced images store rows 0, 8, 16... then 4, 12..., then 2, 6..., then 1, 3...
static func _row_order(h: int, interlaced: bool) -> PackedInt32Array:
	var order := PackedInt32Array()
	if not interlaced:
		for y in h:
			order.append(y)
		return order
	for pass_spec: Array in [[0, 8], [4, 8], [2, 4], [1, 2]]:
		var y: int = pass_spec[0]
		while y < h:
			order.append(y)
			y += int(pass_spec[1])
	return order


func _clear(left: int, top: int, w: int, h: int) -> void:
	for y in range(top, mini(top + h, height)):
		for x in range(left, mini(left + w, width)):
			var o := (y * width + x) * 4
			_canvas[o + 3] = 0


## The LZW-compressed image data: the sub-blocks after the minimum code size, joined.
func _collect_blocks() -> PackedByteArray:
	var out := PackedByteArray()
	while _pos < _data.size():
		var length := _data[_pos]
		_pos += 1
		if length == 0:
			break
		out.append_array(_data.slice(_pos, _pos + length))
		_pos += length
	return out


func _skip_blocks() -> void:
	while _pos < _data.size():
		var length := _data[_pos]
		_pos += 1
		if length == 0:
			return
		_pos += length


## Variable-width LZW decoding to colour indices (at most `pixels` of them).
static func _lzw(min_size: int, data: PackedByteArray, pixels: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(pixels)
	if min_size < 2 or min_size > 8:
		return out
	var clear := 1 << min_size
	var eoi := clear + 1
	var code_size := min_size + 1
	var next_code := eoi + 1
	var prefix := PackedInt32Array()
	prefix.resize(4096)
	var suffix := PackedByteArray()
	suffix.resize(4096)
	for c in clear:
		suffix[c] = c
	var stack := PackedByteArray()
	stack.resize(4097)
	var out_pos := 0
	var prev := -1
	var first := 0
	var bits := 0
	var buffer := 0
	var i := 0
	var n := data.size()
	while out_pos < pixels:
		while bits < code_size and i < n:
			buffer |= data[i] << bits
			bits += 8
			i += 1
		if bits < code_size:
			break
		var code := buffer & ((1 << code_size) - 1)
		buffer >>= code_size
		bits -= code_size
		if code == clear:
			code_size = min_size + 1
			next_code = eoi + 1
			prev = -1
			continue
		if code == eoi:
			break
		if prev == -1:
			if code >= clear:
				break  # Corrupt data.
			out[out_pos] = code
			out_pos += 1
			prev = code
			first = code
			continue
		var in_code := code
		var sp := 0
		if code >= next_code:  # The "KwKwK" case: the code being defined right now.
			stack[sp] = first
			sp += 1
			code = prev
		while code >= clear:
			if code >= 4096 or sp >= 4096:
				return out
			stack[sp] = suffix[code]
			sp += 1
			code = prefix[code]
		first = code
		stack[sp] = first
		sp += 1
		while sp > 0 and out_pos < pixels:
			sp -= 1
			out[out_pos] = stack[sp]
			out_pos += 1
		if next_code < 4096:
			prefix[next_code] = prev
			suffix[next_code] = first
			next_code += 1
			if next_code >= (1 << code_size) and code_size < 12:
				code_size += 1
		prev = in_code
	return out


func _u16(at: int) -> int:
	return _data[at] | (_data[at + 1] << 8)


func _fail(why: String) -> bool:
	error = why
	done = true
	return false
