class_name GifPicker
extends PanelContainer
## GIF search for chat (global, match and direct messages), through the server's GIPHY proxy:
## trending GIFs when it opens, a search box, still previews in a grid (tap one to send it) and
## "More" for the next page. GIPHY's terms ask for the "Powered by GIPHY" mark in the search UI,
## so it sits small along the bottom. Hidden by its owners when the server has no GIPHY key
## (Social.gifs_enabled()).
##
##     var gifs := GifPicker.new()
##     gifs.picked.connect(func(gif: Dictionary) -> void: Social.send_global_gif(gif))

signal picked(gif: Dictionary)

const COLUMNS := 3
const TILE := Vector2(104, 78)
const SEARCH_DELAY := 0.45

var _field: LineEdit
var _grid: GridContainer
var _scroll: ScrollContainer
var _note: Label
var _more: Button
var _query := ""
var _next: Variant = null
var _loading := false
var _debounce: Timer
var _loaded_once := false


func _init() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(18)
	style.set_border_width_all(3)
	style.border_color = AppTheme.INK
	style.set_content_margin_all(10)
	style.shadow_color = Color(AppTheme.INK, 0.25)
	style.shadow_offset = Vector2(0, 4)
	style.shadow_size = 2
	add_theme_stylebox_override("panel", style)
	var box := AppTheme.vbox(8)
	add_child(box)
	_field = AppTheme.field("Search GIFs")
	_field.max_length = 50
	_field.custom_minimum_size.y = 42
	_field.text_changed.connect(func(_text: String) -> void: _debounce.start())
	_field.text_submitted.connect(func(_text: String) -> void: _search())
	box.add_child(_field)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size.y = TILE.y * 2 + 24
	var column := AppTheme.vbox(6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(column)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	center.add_child(_grid)
	column.add_child(center)
	_note = ProfileUi.note("", 15)
	column.add_child(_note)
	_more = ProfileUi.small_button("More", "Ghost", _load_more, 38)
	_more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_more.visible = false
	column.add_child(_more)
	box.add_child(_scroll)
	var mark := AppTheme.label("Powered by GIPHY", "MutedLabel", 12)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(mark)
	_debounce = Timer.new()
	_debounce.one_shot = true
	_debounce.wait_time = SEARCH_DELAY
	_debounce.timeout.connect(_search)
	add_child(_debounce)
	visibility_changed.connect(func() -> void:
		if visible and not _loaded_once:
			_loaded_once = true
			_search())


## Narrow spots (a landscape phone's side pane) take two columns of previews instead of three.
func set_columns(count: int) -> void:
	_grid.columns = clampi(count, 1, COLUMNS)


## How tall the GIF list is (two rows of tiles by default); short screens give it less.
func set_list_height(height := TILE.y * 2 + 24) -> void:
	_scroll.custom_minimum_size.y = height


## The picker's height without its list: the search box, the GIPHY mark and padding.
func height_around_list() -> float:
	return get_combined_minimum_size().y - _scroll.custom_minimum_size.y


## Shows trending (empty box) or results for the box's text.
func _search() -> void:
	_query = _field.text.strip_edges()
	_next = null
	ProfileUi.clear(_grid)
	await _fetch(0)


func _load_more() -> void:
	if _next != null:
		await _fetch(int(_next))


func _fetch(offset: int) -> void:
	if _loading:
		return
	_loading = true
	_more.visible = false
	_note.text = "Loading GIFs..."
	_note.visible = true
	var query := _query
	var res: Dictionary
	if query != "":
		res = await Social.search_gifs(query, offset)
	else:
		res = await Social.trending_gifs(offset)
	_loading = false
	if query != _query:
		return  # The search changed while this page was loading.
	if not res.ok:
		_note.text = res.error if res.error != "" else "GIFs aren't loading right now."
		return
	var items: Array = res.data.get("data", []) if res.data.get("data") is Array else []
	for item: Variant in items:
		if item is Dictionary:
			_grid.add_child(_tile(item))
	_next = res.data.get("next")
	_more.visible = _next != null
	_note.visible = _grid.get_child_count() == 0
	_note.text = "No GIFs found. Try another word." if query != "" else "No GIFs right now."


func _tile(gif: Dictionary) -> Control:
	var preview_url := str(gif.get("still", "")) if gif.get("still") != null else ""
	var tile := GifView.new(preview_url if preview_url != "" else str(gif.get("url", "")), TILE, preview_url != "")
	tile.tooltip_text = str(gif.get("title", ""))
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.tapped.connect(func() -> void:
		picked.emit({"id": gif.get("id", ""), "url": gif.get("url", ""), "width": gif.get("width", 100),
			"height": gif.get("height", 100), "title": gif.get("title", "")}))
	return tile
