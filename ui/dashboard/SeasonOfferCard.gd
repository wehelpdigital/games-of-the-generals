class_name SeasonOfferCard
extends PanelContainer
## Home banner for the running season's shop offer (ServerConfig "season"): a badge in the
## season's colour, its name, how long it lasts, a strip of its items and a button into the shop's
## Seasonal shelf. On a landscape phone the collection plays as a little film instead (SeasonReel),
## a square beside the badge as big as the home's column has room for, the button under the name. Sits above the side panel (the Shop Spotlight), as wide as it; on narrow cards the button drops
## under the pictures. Hidden when no season is live.

const PEEK := 5  # Item pictures shown on the card.
const NARROW := 520.0  # Below this card width the button goes under the pictures.
## Twemoji code points for each occasion's badge (assets/emoji).
const BADGES := {"lunar_new_year": "1f9e7", "valentines": "1f498", "summer": "1f3d6", "fiesta": "1f38a",
	"kalayaan": "1f1f5-1f1ed", "halloween": "1f383", "thanksgiving": "1f983", "christmas": "1f384",
	"new_year": "1f386"}

var _ui: UIRoot
var _theme: Dictionary = {}
var _slug := ""
var _badge: PanelContainer
var _badge_icon: TextureRect
var _eyebrow: Label
var _title: Label
var _blurb: Label
var _top: HBoxContainer
var _peek: HBoxContainer
var _foot: HBoxContainer
var _count: Label
var _button: Button
var _compact := false
var _peek_height := 72.0
var _peek_set := false  # set_film() decides: the film (or nothing), never the strip.
var _reel: SeasonReel
var _words: VBoxContainer
var _film_side := 0.0  # The film's square, 0 while it's off.


func _init() -> void:
	visible = false
	var box := AppTheme.vbox(12)
	add_child(box)
	_top = AppTheme.hbox(14)
	box.add_child(_top)
	_badge = PanelContainer.new()
	_badge.custom_minimum_size = Vector2(68, 68)
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_icon = TextureRect.new()
	_badge_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_badge_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_badge_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_badge_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_child(_badge_icon)
	_top.add_child(_badge)
	var words := AppTheme.vbox(2)
	_words = words
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_eyebrow = ProfileUi.eyebrow("Season offer")
	words.add_child(_eyebrow)
	_title = AppTheme.label("", "HeadingLabel", 28)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_title)
	_blurb = ProfileUi.wrap("", 15, AppTheme.MUTED)
	words.add_child(_blurb)
	_top.add_child(words)
	_peek = AppTheme.hbox(8)
	box.add_child(_peek)
	_reel = SeasonReel.new()
	_reel.visible = false
	_reel.tapped = _open_shop
	_reel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_reel)  # Beside the badge (set_film).
	_foot = AppTheme.hbox(10)
	_count = AppTheme.label("", "MutedLabel", 15)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_foot.add_child(_count)
	box.add_child(_foot)
	_button = ProfileUi.colored_button("Shop the collection", AppTheme.PINK, Color.WHITE, _open_shop, 48)
	_button.add_theme_font_size_override("font_size", 18)
	_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_button)
	resized.connect(_reflow)


func setup(ui_root: UIRoot) -> void:
	_ui = ui_root


## `theme`: the home's DashboardThemes look (card colour); the season tints it.
func set_colors(theme: Dictionary) -> void:
	_theme = theme
	_paint()


func refresh() -> void:
	var season: Variant = ServerConfig.get_value("season")
	_slug = str(season.get("slug", "")) if season is Dictionary else ""
	visible = _slug != "" and ApiManager.is_logged_in()
	if not visible:
		return
	_title.text = str(season.get("name", "Season"))
	var about: Variant = season.get("description")
	_blurb.text = str(about) if about != null and str(about) != "" else str(Seasons.OCCASIONS.get(_slug, {}).get("blurb", ""))
	_blurb.visible = _blurb.text != "" and not _compact
	var left := EconomyUi.time_left(str(season.get("ends_at", "")) if season.get("ends_at") != null else "")
	_eyebrow.text = (Lang.t("SEASON OFFER  ·  %s LEFT") % left.to_upper()) if left != "" else Lang.t("SEASON OFFER")
	AppTheme.fit_label(_eyebrow, 10)  # Long languages step down instead of widening the card.
	_badge_icon.texture = EmojiPicker.texture(BADGES.get(_slug, "1f389"))
	var items := _season_items(_slug)
	_count.text = Lang.t("%d items in the collection") % items.size() if not items.is_empty() else ""
	ProfileUi.clear(_peek)
	for item: Array in items.slice(0, PEEK):
		# ThumbView: shop pictures come from the website, loading (with a shimmer) once on screen.
		var picture := ThumbView.new(item[0], item[1], _peek_height)
		picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picture.tooltip_text = str(CosmeticCatalog.info(item[0], item[1]).get("name", item[1]))
		_peek.add_child(picture)
	_peek.visible = _peek.get_child_count() > 0 and _peek_wanted() and not _peek_set
	_reel.set_items(items)
	if _peek_set:
		set_film(_film_side)
	_paint()
	_reflow()


## The card in the home's style, washed with the season's colour: a tinted face, a border, badge
## and button in the season colour, and the title darkened from it until it reads.
func _paint() -> void:
	if _theme.is_empty():
		return
	var tint := Seasons.color_of(_slug) if _slug != "" else Color(_theme["accent"])
	var style := DashboardThemes.card_style(_theme)
	style.bg_color = Color(_theme["card"]).lerp(tint, 0.1)
	style.border_color = tint.darkened(0.35)
	add_theme_stylebox_override("panel", style)
	var badge := ProfileUi.box(tint, 999, 3)
	badge.set_content_margin_all(12)
	_badge.add_theme_stylebox_override("panel", badge)
	ProfileUi.paint_button(_button, tint)
	var fg := AppTheme.readable_on(tint)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_button.add_theme_color_override(state, fg)
	_button.add_theme_constant_override("outline_size", 6 if fg == Color.WHITE else 0)
	var title := tint
	for i in 8:  # Large text: 3:1 on the card is enough.
		if UiThemes.contrast(title, style.bg_color) >= 3.0:
			break
		title = title.darkened(0.12)
	_title.add_theme_color_override("font_color", title)


## Short screens (a 720 px desktop): just the badge, name and button, so the panel under it keeps
## its room. The blurb and the pictures come back when there's height for them.
func set_compact(compact: bool) -> void:
	_compact = compact
	_blurb.visible = not compact and _blurb.text != ""
	_peek.visible = _peek.get_child_count() > 0 and _peek_wanted() and not _peek_set
	_reflow()


## Landscape phones: the collection's film as a `side` square beside the badge, the name and the
## button stacked beside it (0: no film, the card as one compact row). The home picks the side so
## the card and play fill its column (DashboardScreen._fill_column).
func set_film(side: float) -> void:
	_peek_set = true
	_peek.visible = false
	_film_side = maxf(side, 0.0)
	var on := _film_side > 0.0 and _peek.get_child_count() > 0
	_reel.visible = on
	_reel.custom_minimum_size = Vector2(_film_side, _film_side) if on else Vector2.ZERO
	_top.move_child(_reel, _badge.get_index() + 1)  # Right beside the badge.
	var home: Control = _words if on else _top
	if _button.get_parent() != home:
		_button.reparent(home, false)
	_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if on else Control.SIZE_SHRINK_END  # Across to the card's edge.
	if on:
		_words.add_theme_constant_override("separation", 6)
		_title.autowrap_mode = TextServer.AUTOWRAP_OFF
		AppTheme.fit_label(_title, 18)  # One line beside the film: its height is known.
	else:
		_words.remove_theme_constant_override("separation")
		_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reflow()


## How tall the name and the button stand stacked beside a film, and the card's own padding: the
## least a film square can be (smaller and the card would outgrow its room).
func film_words_height() -> float:
	var height := 0.0
	var parts := 0
	for part: Control in [_eyebrow, _title, _button]:
		if part.visible:
			height += _title_line() if part == _title else part.get_combined_minimum_size().y
			parts += 1
	return height + 6.0 * maxf(parts - 1, 0)


## True while the film shows (set_film).
func has_film() -> bool:
	return _reel.visible


## The name's height beside a film: one line, as the film's layout shows it. Not its height now:
## without the film it wraps to two lines, and a measure that followed that turned the film off,
## then on again once the name was back on one line, every frame until the game crashed (a phone
## browser's toolbar taking a 667x375 screen to 667x325).
func _title_line() -> float:
	return _title.get_line_height() + _title.get_theme_stylebox("normal").get_minimum_size().y


func card_padding() -> Vector2:
	var style := get_theme_stylebox("panel")
	return style.get_minimum_size() if style else Vector2.ZERO


## The pictures: none once set_film() decides (the film instead), else when the card isn't compact.
func _peek_wanted() -> bool:
	return _peek_height > 0.0 if _peek_set else not _compact


## Wide cards: the button beside the name. Narrow ones: under the pictures, full width.
func _reflow() -> void:
	if _peek_set and _film_side > 0.0:  # The film's layout (set_film).
		_count.visible = false
		_foot.visible = false
		return
	var narrow := size.x > 0.0 and size.x < NARROW
	var home: Control = _foot if narrow else _top
	if _button.get_parent() != home:
		_button.reparent(home, false)
	_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_SHRINK_END
	_count.visible = not narrow and _count.text != "" and not _compact
	_foot.visible = narrow or (_count.text != "" and not _compact)


## [category, slug] of every cosmetic tagged with this season, in catalogue order.
func _season_items(slug: String) -> Array:
	var found := []
	for category: Dictionary in CosmeticCatalog.CATEGORIES:
		var key := str(category["key"])
		for item_slug: String in CosmeticCatalog.slugs(key):
			if CosmeticCatalog.season_of(key, item_slug) == slug:
				found.append([key, item_slug])
	return found


func _open_shop() -> void:
	if _ui:
		_ui.show_screen("shop", {"category": "seasonal"})
