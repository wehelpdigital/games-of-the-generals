extends Screen
## The privacy policy and the terms of use, read in the game instead of a browser (`args.page`:
## "privacy" or "terms"; `args.back`: the screen to go back to, Settings). The words are the studio
## website's: the server's GET /api/legal/<page> turns its page into a title, the date and blocks
## (headings "h2"/"h3", paragraphs "p", list items "li" with their depth), each a list of runs of
## text, bold or a link (App\Support\LegalText). The copy last read stays in user://legal_<page>.json,
## so the page opens at once and reads offline too. The title bar's "On the web" opens the page in
## the browser. Links to the other legal page open here; others (support, delete account, email)
## open outside.

const PAGES := {"privacy": "Privacy policy", "terms": "Terms of use"}
const CACHE := "user://legal_%s.json"
const TEXT_SIZE := 16

var _page: Dictionary
var _body: VBoxContainer
var _back_to := ""
var _which := "privacy"
var _doc: Dictionary = {}
var _load_run := 0
static var _normal: Font
static var _bold: Font
static var _fonts_of: Font


func _ready() -> void:
	_page = ProfileUi.page(self, PAGES["privacy"], _back, 820)
	_body = _page["body"]
	ProfileUi.page_action(_page, ProfileUi.small_button("On the web", "Ghost", _open_web, 44))
	get_viewport().size_changed.connect(_layout)


func open(args: Dictionary) -> void:
	_back_to = str(args.get("back", ""))
	var which := str(args.get("page", "privacy"))
	_which = which if PAGES.has(which) else "privacy"
	(_page["title"] as Label).text = PAGES[_which]
	_layout()
	AppTheme.pop_in(_page["card"])
	_load()


func _layout() -> void:
	ProfileUi.fit_page(_page, SafeArea.size(self))


func _back() -> void:
	if _back_to != "" and ui.has_screen(_back_to):
		ui.show_screen(_back_to)
	else:
		ui.home()


## Coroutine: the copy kept from last time straight away (if any), then the server's.
func _load() -> void:
	_load_run += 1
	var run := _load_run
	var which := _which
	_doc = _read_cache(which)
	if _doc.is_empty():
		ProfileUi.clear(_body)
		_body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
		_body.add_child(ProfileUi.note("Loading...", 17))
	else:
		_render()
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/legal/" + which, null, false)
	if run != _load_run or not is_inside_tree():
		return
	if res.ok and res.data is Dictionary and (res.data as Dictionary).get("blocks") is Array:
		_doc = res.data
		_write_cache(which, _doc)
		_render()
	elif _doc.is_empty():
		_show_error()


func _show_error() -> void:
	ProfileUi.clear(_body)
	_body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
	_body.add_child(ProfileUi.note(Lang.t("Couldn't load the %s. Check your internet connection and try again.") % Lang.t(PAGES[_which]).to_lower(), 17))
	var row := AppTheme.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(AppTheme.button("Try again", "Primary", _load, 48))
	row.add_child(AppTheme.button("Open on the web", "Ghost", _open_web, 48))
	_body.add_child(row)


func _render() -> void:
	ProfileUi.clear(_body)
	_body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # The website's English text, as it is.
	if str(_doc.get("title", "")) != "":
		(_page["title"] as Label).text = str(_doc["title"])
	if str(_doc.get("updated", "")) != "":
		_body.add_child(ProfileUi.wrap(str(_doc["updated"]), 15, AppTheme.MUTED))
	for block: Variant in _doc.get("blocks", []):
		if block is Dictionary:
			_body.add_child(_block(block))


func _block(block: Dictionary) -> Control:
	var runs: Array = block.get("runs", []) if block.get("runs") is Array else []
	var depth := maxi(0, int(block.get("depth", 0)))
	match str(block.get("type", "p")):
		"h2", "h3":
			var words := PackedStringArray()
			for run: Variant in runs:
				words.append(str((run as Dictionary).get("text", "")) if run is Dictionary else "")
			var h := AppTheme.label("".join(words), "", 21 if str(block["type"]) == "h2" else 18, AppTheme.INK)
			h.add_theme_font_override("font", AppTheme.heading_font())
			h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			h.custom_minimum_size.x = 80
			var gap := MarginContainer.new()  # A little air above a new section.
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gap.add_theme_constant_override("margin_top", 8)
			gap.add_child(h)
			return gap
		"li":
			var row := AppTheme.hbox(8)
			row.add_child(_indent(depth - 1))
			var dot := AppTheme.label("•" if depth <= 1 else "–", "", TEXT_SIZE, AppTheme.MUTED)  # (Every theme font has both.)
			dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(dot)
			row.add_child(_rich(runs))
			return row
	if depth > 0:  # More of a list item, after its own sub-list.
		var more := AppTheme.hbox(0)
		more.add_child(_indent(depth))
		more.add_child(_rich(runs))
		return more
	return _rich(runs)


func _indent(steps: int) -> Control:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.x = 22.0 * maxi(0, steps)
	return gap


## A paragraph: plain, bold and linked runs, wrapping to the page.
func _rich(runs: Array) -> RichTextLabel:
	var rich := RichTextLabel.new()
	rich.fit_content = true
	rich.scroll_active = false
	rich.bbcode_enabled = false
	rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rich.custom_minimum_size.x = 80
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size := TEXT_SIZE + AppTheme.text_boost_for(TEXT_SIZE)
	var fonts := _fonts()
	rich.add_theme_font_override("normal_font", fonts[0])
	rich.add_theme_font_override("bold_font", fonts[1])
	rich.add_theme_font_size_override("normal_font_size", size)
	rich.add_theme_font_size_override("bold_font_size", size)
	rich.add_theme_color_override("default_color", AppTheme.INK)
	for run: Variant in runs:
		if not run is Dictionary:
			continue
		var text := str((run as Dictionary).get("text", ""))
		var link := str((run as Dictionary).get("link", ""))
		var bold := bool((run as Dictionary).get("bold", false))
		if link != "":
			rich.mouse_filter = Control.MOUSE_FILTER_PASS  # Taps reach the link; drags still scroll (TouchScroll).
			rich.push_meta(link)
			rich.push_color(AppTheme.BLUE.darkened(0.2))
		if bold:
			rich.push_bold()
		rich.add_text(text)
		if bold:
			rich.pop()
		if link != "":
			rich.pop()
			rich.pop()
	rich.meta_clicked.connect(_on_link)
	return rich


## The text face and its bold, made from the theme's body font. A variable font (Fredoka) gets two
## weights apart: lighter text, so long pages read easily, and a clearly heavier bold. (A
## FontVariation on top of the body's own FontVariation would drop its weight, so both are built
## from the font file underneath.) Other fonts keep their face, with a synthetic bold.
static func _fonts() -> Array[Font]:
	var body := AppTheme.body_font()
	if _fonts_of == body and _normal != null:
		return [_normal, _bold]
	_fonts_of = body
	var file: Font = body
	var axes := {}
	if body is FontVariation and (body as FontVariation).base_font != null:
		file = (body as FontVariation).base_font
		axes = (body as FontVariation).variation_opentype.duplicate()
	var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
	var supported: Dictionary = file.get_supported_variation_list()
	if supported.has(wght):
		var span: Vector3i = supported[wght]  # (min, max, default)
		var weight := int(axes.get(wght, span.z))
		_normal = _variant(body, file, axes, wght, clampi(weight - 150, span.x, span.y), 0.0)
		_bold = _variant(body, file, axes, wght, clampi(weight + 100, span.x, span.y), 0.0)
	else:
		_normal = body
		_bold = _variant(body, file, axes, -1, 0, 0.7)
	return [_normal, _bold]


static func _variant(body: Font, file: Font, axes: Dictionary, wght: int, weight: int, embolden: float) -> Font:
	var font := FontVariation.new()
	font.base_font = file
	var own := axes.duplicate()
	if wght >= 0:
		own[wght] = weight
	font.variation_opentype = own
	font.variation_embolden = embolden
	if body is FontVariation:
		font.spacing_top = (body as FontVariation).spacing_top
		font.spacing_bottom = (body as FontVariation).spacing_bottom
	font.fallbacks = body.fallbacks  # The peso sign and emoji.
	return font


func _on_link(meta: Variant) -> void:
	var link := str(meta)
	for page: String in PAGES:
		if link.trim_suffix("/").ends_with("/" + page):
			ui.show_screen("legal", {"page": page, "back": _back_to})
			return
	OS.shell_open(link)


func _open_web() -> void:
	var url := str(_doc.get("url", ""))
	OS.shell_open(url if url.begins_with("https://") else ApiManager.base_url + "/" + _which)


static func _read_cache(which: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(CACHE % which)
	var data: Variant = JSON.parse_string(text) if text != "" else null
	return data if data is Dictionary and (data as Dictionary).get("blocks") is Array else {}


static func _write_cache(which: String, doc: Dictionary) -> void:
	var file := FileAccess.open(CACHE % which, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(doc))
