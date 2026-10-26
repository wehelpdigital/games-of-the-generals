class_name GifView
extends Control
## An animated GIF from a URL (GIPHY renditions in chat and the GIF picker). Downloads once,
## decodes one frame per tick with GifDecoder (so the web build never stalls), plays with the
## GIF's own delays and pauses while it's off screen or hidden. Decoded GIFs are shared by every
## view of the same URL and the least recently used ones are dropped past CACHE_SIZE.
##
##     row.add_child(GifView.new(gif["url"], Vector2(200, 150)))

signal tapped

const CACHE_SIZE := 24
const MAX_FRAMES := 40

static var _cache: Dictionary = {}  # url -> {textures, delays, decoder, state: loading|decoding|ready|failed}
static var _order: Array[String] = []

var url := ""
var still := false  ## Only the first frame (the picker's previews).

var _entry: Dictionary = {}
var _frame := 0
var _clock := 0.0
var _shimmer := 0.0


func _init(gif_url := "", display_size := Vector2(160, 120), first_frame_only := false) -> void:
	url = gif_url
	still = first_frame_only
	custom_minimum_size = display_size
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true


func _ready() -> void:
	_entry = GifView._load(url, 1 if still else MAX_FRAMES)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()


func _process(delta: float) -> void:
	if _entry.is_empty() or not is_visible_in_tree():
		return
	GifView._pump(_entry)
	var textures: Array = _entry["textures"]
	if textures.is_empty():
		_shimmer += delta
		queue_redraw()
		return
	if not get_global_rect().intersects(SafeArea.display_rect(self)):
		return  # Off screen: paused.
	if still or textures.size() == 1:
		if _frame != 0:
			_frame = 0
		queue_redraw()
		return
	_clock += delta
	var delays: PackedFloat32Array = _entry["delays"]
	var guard := 0
	while _clock >= delays[_frame] and guard < 8:
		_clock -= delays[_frame]
		_frame += 1
		if _frame >= textures.size():
			_frame = 0 if _entry["state"] == "ready" else textures.size() - 1
		guard += 1
	queue_redraw()


func _draw() -> void:
	var textures: Array = _entry.get("textures", []) if not _entry.is_empty() else []
	if textures.is_empty():
		# Loading: a soft pulsing tile (or a muted cross when it failed).
		var failed: bool = not _entry.is_empty() and _entry["state"] == "failed"
		var pulse := 0.10 + 0.05 * sin(_shimmer * 4.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(AppTheme.INK, 0.06 if failed else pulse))
		return
	var texture: Texture2D = textures[mini(_frame, textures.size() - 1)]
	var tex_size := texture.get_size()
	var scale := minf(size.x / tex_size.x, size.y / tex_size.y)
	var draw_size := tex_size * scale
	draw_texture_rect(texture, Rect2((size - draw_size) / 2.0, draw_size), false)


## True once at least one frame is showing.
func is_ready() -> bool:
	return not _entry.is_empty() and not (_entry["textures"] as Array).is_empty()


# --- Shared cache ------------------------------------------------------------------------------

static func _load(gif_url: String, frame_cap: int) -> Dictionary:
	var key := "%s|%d" % [gif_url, frame_cap]
	if _cache.has(key):
		_order.erase(key)
		_order.append(key)
		return _cache[key]
	var entry := {"textures": [], "delays": PackedFloat32Array(), "decoder": null, "state": "loading", "cap": frame_cap,
		"pumped": -1}
	_cache[key] = entry
	_order.append(key)
	while _order.size() > CACHE_SIZE:
		_cache.erase(_order.pop_front())
	if gif_url == "":
		entry["state"] = "failed"
		return entry
	var http := HTTPRequest.new()
	http.timeout = 20.0
	http.accept_gzip = not OS.has_feature("web")  # The browser un-gzips for us (see ApiManager).
	ApiManager.add_child(http)
	http.request_completed.connect(func(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		var decoder := GifDecoder.new()
		if result == HTTPRequest.RESULT_SUCCESS and status == 200 and decoder.open(body, int(entry["cap"])):
			entry["decoder"] = decoder
			entry["state"] = "decoding"
		else:
			entry["state"] = "failed")
	if http.request(gif_url) != OK:
		http.queue_free()
		entry["state"] = "failed"
	return entry


## Decodes one more frame of a GIF, at most once per engine frame whoever asks.
static func _pump(entry: Dictionary) -> void:
	if entry["state"] != "decoding":
		return
	var now := Engine.get_process_frames()
	if int(entry["pumped"]) == now:
		return
	entry["pumped"] = now
	var decoder: GifDecoder = entry["decoder"]
	var more := decoder.decode_next()
	var textures: Array = entry["textures"]
	var delays: PackedFloat32Array = entry["delays"]  # A packed array is copied: store it back.
	while textures.size() < decoder.frames.size():
		var frame: Dictionary = decoder.frames[textures.size()]
		textures.append(ImageTexture.create_from_image(frame["image"]))
		delays.append(float(frame["delay"]))
	entry["delays"] = delays
	if not more:
		entry["decoder"] = null  # Frees the decoder's buffers; the textures stay.
		entry["state"] = "ready" if not (entry["textures"] as Array).is_empty() else "failed"
