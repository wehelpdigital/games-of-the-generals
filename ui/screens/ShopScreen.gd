extends Screen
## The cosmetics shop: a full-screen catalogue for browsing and buying. Equipping lives on
## My Board (`my_board`), so the shop stays simple: a category rail (a swipeable tab row on
## phones), a Featured page (the season on sale, the Featured Boards carousel, the theme of the
## day and today's picks), a Themes tab that shelves every item by theme (Collections), roomy item
## cards with a picture or clip and a Buy button, and a detail sheet with Preview on board and Try
## on My Board. Featured Boards (FeaturedBoards) are whole looks: preview them, try them on, wear
## the pieces you own or buy the set as one bundle.
## Prices, ownership and purchases come from the server through Loadout; in test mode everything
## is free. Guests are sent to sign up.
##
## Preview on board: the page steps aside and the board shows the item on your side (not
## equipped) with a camera shot that suits it, under a floating bar to page through the category,
## search every item, buy it, and go back to the same spot in the shop.

const FEATURED := "featured"
const THEMES := "themes"
const LOOK := "look"  # Preview mode showing a Featured Board's whole look.
const SEASONAL := "seasonal"
const EXTRAS := "extras"
const PAGE_COLOR := Color("f6e8d4")
const WIDE := 900.0  # From this width (UI pixels) the categories sit in a rail on the left.

var _frame: Control  # Everything; scaled up on portrait phones (ProfileUi.fit).
var _page: Control  # The catalogue (hidden while previewing on the board).
var _header: HBoxContainer
var _title: Label
var _wallet: PanelContainer
var _board_wide: Button  # "My Board" with its name; phones get the icon-only one.
var _board_icon: Button
var _shop_search: LineEdit
var _search_slot: Control  # Phones: the search field gets its own row under the header.
var _rail_scroll: ScrollContainer
var _rail: VBoxContainer
var _tab_scroll: ScrollContainer
var _tab_row: HBoxContainer
var _scroll: ScrollContainer
var _content: VBoxContainer
var _rail_buttons: Dictionary = {}
var _tab_buttons: Dictionary = {}
var _category := FEATURED
var _columns := 4
var _card_width := 200.0
var _thumb_height := 120.0
var _wide := true
var _buying := false
var _sheet_key := ""  # "category/slug" of the open detail sheet, refreshed after a purchase.
var _theme := ""  # The theme shelf open on the Themes tab ("" lists every theme).
var _carousel := -1  # Featured page: which Featured Board the carousel shows.
var _carousel_box: VBoxContainer
# Preview mode.
var _preview_bar: PanelContainer
var _preview_slug := ""
var _preview_category := ""
var _bar_head: BoxContainer
var _preview_title: Label
var _preview_badges: HBoxContainer
var _preview_actions: HFlowContainer
var _search: LineEdit
var _results: HFlowContainer


func _ready() -> void:
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)

	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.add_child(_page)
	var bg := ColorRect.new()
	bg.color = PAGE_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.name = "Margin"
	_page.add_child(margin)
	var column := AppTheme.vbox(12)
	margin.add_child(column)

	_header = AppTheme.hbox(10)
	var back := AppTheme.button("Back", "Ghost", func() -> void: ui.home(), 46)
	back.add_theme_font_size_override("font_size", 18)
	_header.add_child(back)
	_title = AppTheme.label("Shop", "HeadingLabel", 34)
	_header.add_child(_title)
	_header.add_child(AppTheme.spacer())
	_shop_search = AppTheme.field("Search: orb, lava, kraken, snow...")
	_shop_search.custom_minimum_size = Vector2(280, 46)
	_shop_search.clear_button_enabled = true
	_shop_search.text_changed.connect(func(_text: String) -> void: _refresh())
	_header.add_child(_shop_search)
	_wallet = AppTheme.pill("", AppTheme.GOLD, AppTheme.INK, 16)
	_wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header.add_child(_wallet)
	_board_wide = ProfileUi.colored_button("My Board", AppTheme.PURPLE, Color.WHITE, func() -> void: ui.show_screen("my_board"), 46)
	_board_wide.add_theme_font_size_override("font_size", 18)
	_header.add_child(_board_wide)
	_board_icon = ProfileUi.colored_button("", AppTheme.PURPLE, Color.WHITE, func() -> void: ui.show_screen("my_board"), 46)
	_board_icon.custom_minimum_size.x = 54
	_board_icon.tooltip_text = "My Board"
	var glyph := TileIcon.new("board", Vector2(26, 26))
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glyph.offset_left = 13
	glyph.offset_right = -13
	glyph.offset_top = 8
	glyph.offset_bottom = -12  # Above the button's thicker bottom lip.
	_board_icon.add_child(glyph)
	_header.add_child(_board_icon)
	column.add_child(_header)

	_search_slot = MarginContainer.new()
	column.add_child(_search_slot)

	_tab_scroll = ScrollContainer.new()
	_tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_tab_row = AppTheme.hbox(8)
	_tab_scroll.add_child(_tab_row)
	column.add_child(_tab_scroll)

	var body := AppTheme.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	_rail_scroll = ScrollContainer.new()
	_rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rail_scroll.custom_minimum_size.x = 214
	_rail = AppTheme.vbox(6)
	_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rail_scroll.add_child(_rail)
	body.add_child(_rail_scroll)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content = AppTheme.vbox(18)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	body.add_child(_scroll)

	for entry: Dictionary in _sections():
		_rail_buttons[entry["key"]] = _rail_button(entry)
		_rail.add_child(_rail_buttons[entry["key"]])
		var tab := AppTheme.button(entry["label"], "Ghost", _switch.bind(entry["key"]), 44)
		tab.add_theme_font_size_override("font_size", 16)
		_tab_buttons[entry["key"]] = tab
		_tab_row.add_child(tab)

	_build_preview_bar()
	get_viewport().size_changed.connect(_on_resized)
	Loadout.changed.connect(func(_category: String, _slug: String) -> void: _refresh_preview_actions())
	Loadout.shop_updated.connect(_on_shop_updated)
	ApiManager.user_updated.connect(func(_user: Dictionary) -> void: _update_wallet())


func open(args: Dictionary) -> void:
	if not ApiManager.is_logged_in():
		ui.show_screen.call_deferred("auth", {"next": "shop", "mode": "register"})  # The shop is for players.
		return
	_hide_preview()
	ui.game.visible = false  # The catalogue covers the screen; the 3D world rests underneath.
	if args.has("category"):
		_category = str(args["category"])
	var tag := str(args.get("theme", _theme if _category == THEMES else ""))
	if args.has("theme"):
		_category = THEMES
	_layout()
	_switch(_category, tag if Collections.exists(tag) else "")
	_update_wallet()
	AppTheme.pop_in(_content)
	Loadout.refresh_shop()  # Prices and ownership; the cards refresh when it answers.


func close() -> void:
	ui.close_dialog()
	_hide_preview()
	ShopThumbs.clear()
	ui.game.visible = true
	ui.game.show_attract()


# --- Layout --------------------------------------------------------------------------------------

func _on_resized() -> void:
	if visible:
		_layout()
		_refresh()


## Wide screens: the categories in a rail on the left and the search in the header. Phones and
## narrow windows: a swipeable tab row and the search on its own line.
func _layout() -> void:
	ProfileUi.fit(_frame, get_viewport().get_visible_rect().size)
	var view := _frame.size
	_wide = view.x >= WIDE
	var narrow := view.x < ProfileUi.NARROW
	var pad := 12 if narrow else 24
	var margin: MarginContainer = _page.get_node("Margin")
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, pad)
	margin.add_theme_constant_override("margin_top", 12 if narrow else 18)
	margin.add_theme_constant_override("margin_bottom", 8)
	_title.add_theme_font_size_override("font_size", 28 if narrow else 34)
	_header.add_theme_constant_override("separation", 6 if narrow else 10)  # Phones: the wallet's credits fit beside the title.
	_board_wide.visible = not narrow
	_board_icon.visible = narrow
	_rail_scroll.visible = _wide
	_tab_scroll.visible = not _wide
	var search_up := view.x >= 700.0  # Room for the search in the header (landscape phones too).
	if search_up and _shop_search.get_parent() != _header:
		_shop_search.reparent(_header, false)
		_header.move_child(_shop_search, 3)
	elif not search_up and _shop_search.get_parent() != _search_slot:
		_shop_search.reparent(_search_slot, false)
	_search_slot.visible = not search_up
	_shop_search.custom_minimum_size.x = 260.0 if search_up else 0.0
	_update_wallet()
	# Cards: as many ~210 px columns as fit (2 on phones, up to 5).
	var content_width := view.x - pad * 2 - (214.0 + 18.0 if _wide else 0.0) - 16.0
	_columns = clampi(int(content_width / 210.0), 2, 5)
	_card_width = (content_width - (_columns - 1) * 14.0) / _columns
	# Pictures follow the card width, but stay short on short screens (landscape phones).
	_thumb_height = roundf(clampf(minf(_card_width * 0.6, view.y * 0.3), 90.0, 170.0))
	_layout_preview()


func _sections() -> Array:
	var entries: Array = [{"key": FEATURED, "label": "Featured"}, {"key": THEMES, "label": "Themes"}, {"key": SEASONAL, "label": "Seasonal"}]
	entries.append_array(CosmeticCatalog.CATEGORIES)
	entries.append({"key": EXTRAS, "label": "More"})
	return entries


## A rail entry: an icon (a real item's picture for item categories) and the name.
func _rail_button(entry: Dictionary) -> Button:
	var key: String = entry["key"]
	var b := AppTheme.button("", "Ghost", _switch.bind(key), 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := AppTheme.hbox(10)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -8
	row.offset_bottom = -4
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph: Control
	match key:
		FEATURED:
			glyph = TileIcon.new("star", Vector2(30, 30))
		THEMES:
			glyph = TileIcon.new("board", Vector2(30, 30))
		SEASONAL:
			glyph = TileIcon.new("crown", Vector2(30, 30))
		EXTRAS:
			glyph = TileIcon.new("bolt", Vector2(30, 30))
		_:
			var picture := TextureRect.new()
			var sample := _sample_slug(key)
			ShopThumbs.when_ready(key, sample, func() -> void:
				if is_instance_valid(picture):
					picture.texture = ShopThumbs.icon(key, sample, 44))
			picture.custom_minimum_size = Vector2(46, 32)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			glyph = picture
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)
	var name_label := AppTheme.label(entry["label"], "", 17)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	row.add_child(name_label)
	b.add_child(row)
	return b


## A recognisable item of the category for its rail icon (not the plain default).
func _sample_slug(category: String) -> String:
	var all := CosmeticCatalog.slugs(category)
	for slug: String in all:
		if slug != Loadout.DEFAULTS.get(category, "") and str(CosmeticCatalog.info(category, slug).get("season", "")) == "":
			return slug
	return all[0] if not all.is_empty() else ""


func _update_wallet() -> void:
	var short := _frame != null and _frame.size.x < 700.0  # Phones: keep the header on one line.
	if Loadout.test_mode():
		AppTheme.set_pill(_wallet, "ALL FREE" if short else "TEST MODE · ALL FREE", AppTheme.MINT)
	else:
		var credits := AppTheme.num(ApiManager.user.get("credits", 0))
		AppTheme.set_pill(_wallet, ("%s cr" if short else "%s credits") % credits, AppTheme.GOLD, AppTheme.INK)


func _on_shop_updated() -> void:
	Collections.refresh()  # The server's theme tags may differ from the built-in ones.
	_update_wallet()
	if visible:
		_refresh()
		_refresh_sheet()
	_refresh_preview_actions()


# --- Pages ---------------------------------------------------------------------------------------

func _switch(key: String, tag := "") -> void:
	if _shop_search.text != "":
		_shop_search.text = ""  # Picking a category ends the search.
	ShopThumbs.clear()  # Only the page on screen keeps its pictures decoded.
	_category = key
	_theme = tag
	for k: String in _rail_buttons:
		var on := k == key
		(_rail_buttons[k] as Button).theme_type_variation = "AccentButton" if on else "GhostButton"
		(_tab_buttons[k] as Button).theme_type_variation = "AccentButton" if on else "GhostButton"
	if _tab_buttons.has(key):
		_tab_scroll.ensure_control_visible.call_deferred(_tab_buttons[key])
	_refresh()
	_scroll.scroll_vertical = 0


func _refresh() -> void:
	if _content == null:
		return
	ProfileUi.clear(_content)
	if _search_query() != "":
		_build_search_results()
		return
	match _category:
		FEATURED:
			_build_featured()
		THEMES:
			if _theme != "":
				_build_theme(_theme)
			else:
				_build_themes()
		SEASONAL:
			_build_seasonal()
		EXTRAS:
			_build_extras()
		_:
			_build_category(_category)


func _search_query() -> String:
	return _shop_search.text.strip_edges().to_lower()


## Off-season holiday items, sets and shelves stay out of the shop until their holiday comes round
## (or an admin puts it on sale; the server marks the rest unavailable). Test mode too. My Board
## still shows what you own.
func _shown(category: String, slug: String) -> bool:
	return Loadout.season_of(category, slug) == "" or Loadout.available(category, slug)


func _shown_slugs(category: String) -> Array:
	return CosmeticCatalog.slugs(category).filter(func(slug: String) -> bool: return _shown(category, slug))


func _board_shown(slug: String) -> bool:
	return FeaturedBoards.season_of(slug) == "" or FeaturedBoards.available(slug)


## A theme's items the shop shows (all of them, unless it is an off-season holiday).
func _theme_items(tag: String) -> Array:
	return Collections.items(tag).filter(func(pair: Array) -> bool: return _shown(pair[0], pair[1]))


## Themes worth a tile: every collection and style, and the holidays on sale now.
func _theme_shown(tag: String) -> bool:
	return not _theme_items(tag).is_empty()


func _section_title(text: String, note := "") -> Control:
	var box := AppTheme.vbox(2)
	var title := AppTheme.label(text, "HeadingLabel", 26)
	box.add_child(title)
	if note != "":
		var line := AppTheme.label(note, "MutedLabel", 16)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(line)
	return box


func _grid_of(pairs: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = _columns
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair: Array in pairs:
		grid.add_child(_card(pair[0], pair[1]))
	return grid


## The landing page: the occasion on sale now, the Featured Boards, the theme of the day, then
## today's picks.
func _build_featured() -> void:
	var today := Time.get_date_dict_from_system()
	for occasion: String in Seasons.ORDER:
		if not _season_items(occasion).is_empty():  # On sale now.
			_content.add_child(_season_banner(occasion, true))
	_content.add_child(_section_title("Featured Boards", "Complete looks, from the arena to the toppers. Buy the set for about 20% off, or wear the pieces you own."))
	_carousel_box = AppTheme.vbox(10)
	_content.add_child(_carousel_box)
	_fill_carousel()
	var spotlight := Collections.spotlight(today)
	if spotlight != "":
		_content.add_child(_section_title("Theme of the day"))
		_content.add_child(_theme_banner(spotlight, true))
	_content.add_child(_section_title("Featured today", "Hand-picked looks, new every day."))
	_content.add_child(_grid_of(_featured_items()))
	_content.add_child(_section_title("Browse", "Every kind of look, one tap away."))
	var shortcuts := HFlowContainer.new()
	shortcuts.add_theme_constant_override("h_separation", 8)
	shortcuts.add_theme_constant_override("v_separation", 8)
	for entry: Dictionary in [{"key": THEMES, "label": "Themes"}] + CosmeticCatalog.CATEGORIES:
		var b := AppTheme.button(entry["label"], "Ghost", _switch.bind(entry["key"]), 44)
		b.add_theme_font_size_override("font_size", 16)
		shortcuts.add_child(b)
	_content.add_child(shortcuts)


## Items the admin featured, topped up with a daily pick of epic and legendary looks on sale.
func _featured_items() -> Array:
	var picked: Array = []
	for key: String in Loadout.shop_items:
		var info: Dictionary = Loadout.shop_items[key]
		var parts := key.split("/")
		if parts.size() == 2 and info.get("featured", false) and not CosmeticCatalog.info(parts[0], parts[1]).is_empty() \
				and _shown(parts[0], parts[1]):
			picked.append([parts[0], parts[1]])
	var pool: Array = []
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category: String = entry["key"]
		for slug: String in CosmeticCatalog.slugs(category):
			var item := CosmeticCatalog.info(category, slug)
			if str(item.get("rarity", "")) in ["epic", "legendary"] and Loadout.available(category, slug):
				pool.append([category, slug])
	var rng := RandomNumberGenerator.new()
	var date := Time.get_date_dict_from_system()
	rng.seed = date["year"] * 1000 + date["month"] * 40 + date["day"]
	for i in range(pool.size() - 1, 0, -1):  # Shuffle with today's seed: the same picks all day.
		var j := rng.randi_range(0, i)
		var swap: Array = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	for pair: Array in pool:
		if picked.size() >= _columns * 2:
			break
		if not picked.any(func(p: Array) -> bool: return p[0] == pair[0] and p[1] == pair[1]):
			picked.append(pair)
	return picked


func _build_category(category: String) -> void:
	var blurb := ""
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		if entry["key"] == category:
			blurb = entry["blurb"]
	if category == "icons":
		# CC BY 3.0 attribution for the third-party glyphs (see assets/icons/CREDITS.md).
		blurb += "\nSome icon art by Lorc and Delapouite, game-icons.net, CC BY 3.0."
	_content.add_child(_section_title(CosmeticCatalog.label(category), blurb))
	var pairs: Array = []
	for slug: String in _shown_slugs(category):
		pairs.append([category, slug])
	if pairs.is_empty():
		_content.add_child(AppTheme.label("Coming soon.", "MutedLabel"))
		return
	_content.add_child(_grid_of(pairs))


## Every item, in any category, whose name, category or description matches the search.
func _build_search_results() -> void:
	var query := _search_query()
	var themes := Collections.listed().filter(func(t: String) -> bool: return Collections.name_of(t).to_lower().contains(query) and _theme_shown(t))
	if not themes.is_empty():
		_content.add_child(_section_title("Themes"))
		_content.add_child(_theme_grid(themes.slice(0, 8)))
	var pairs: Array = []
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category: String = entry["key"]
		var label := str(entry["label"]).to_lower()
		for slug: String in _shown_slugs(category):
			var item := CosmeticCatalog.info(category, slug)
			if str(item.get("name", slug)).to_lower().contains(query) or label.contains(query) or str(item.get("desc", "")).to_lower().contains(query) \
					or Collections.name_of(Collections.theme_of(category, slug)).to_lower().contains(query):
				pairs.append([category, slug])
			if pairs.size() >= 40:
				break
		if pairs.size() >= 40:
			break
	_content.add_child(_section_title("%d item%s match \"%s\"" % [pairs.size(), "" if pairs.size() == 1 else "s", _shop_search.text.strip_edges()]))
	if not pairs.is_empty():
		_content.add_child(_grid_of(pairs))


## The Themes tab: a tile for every theme (pop-culture sets, styles, holidays); tap one for its shelf.
func _build_themes() -> void:
	_content.add_child(_section_title("Themes", "Every item in the shop, grouped by look. Each theme has a Featured Board: the whole look, ready to try on."))
	var listed := Collections.listed().filter(_theme_shown)  # Holidays only while they are on.
	for group: Array in [["Pop-culture sets", Collections.ORDER], ["Styles", Collections.STYLES], ["Holidays", Seasons.ORDER]]:
		var slugs: Array = (group[1] as Array).filter(func(t: String) -> bool: return t in listed)
		if not slugs.is_empty():
			_content.add_child(_section_title(group[0]))
			_content.add_child(_theme_grid(slugs))


## One theme's shelf: its banner, its Featured Board(s), then every item.
func _build_theme(tag: String) -> void:
	if not _theme_shown(tag):  # An off-season holiday (an old link): the theme list instead.
		_theme = ""
		_build_themes()
		return
	var back := AppTheme.button("< All themes", "Ghost", _switch.bind(THEMES), 44)
	back.add_theme_font_size_override("font_size", 16)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_content.add_child(back)
	_content.add_child(_theme_banner(tag, false))
	for board: String in FeaturedBoards.of_theme(tag).filter(_board_shown):
		_content.add_child(_board_showcase(board))
	var pairs := _theme_items(tag)
	var owned := pairs.filter(func(pair: Array) -> bool: return Loadout.owns(pair[0], pair[1])).size()
	_content.add_child(_section_title("All %d items" % pairs.size(), "You own %d of them." % owned if not Loadout.test_mode() else ""))
	_content.add_child(_grid_of(pairs))


func _open_theme(tag: String) -> void:
	_switch(THEMES, tag)


func _theme_grid(themes: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = clampi(_columns - 1, 2, 4)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for tag: String in themes:
		grid.add_child(_theme_tile(tag))
	return grid


## A theme's tile: its Featured Board's picture (or its cover item), name and item count.
func _theme_tile(tag: String) -> PanelContainer:
	var card := PanelContainer.new()
	var style := ProfileUi.box(Collections.color_of(tag), 20, 3)
	style.set_content_margin_all(8)
	style.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_on_tap(card, _open_theme.bind(tag))
	var box := AppTheme.vbox(4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	box.add_child(_theme_picture(tag, _thumb_height))
	var title := _outlined(Collections.name_of(tag), 20)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	box.add_child(title)
	box.add_child(_outlined("%d items" % _theme_items(tag).size(), 14))
	return card


## White text with an ink outline, for coloured banners and tiles.
func _outlined(text: String, size: int) -> Label:
	var label := AppTheme.label(text, "", size, Color.WHITE)
	if size >= 20:
		label.add_theme_font_override("font", AppTheme.heading_font())
	label.add_theme_color_override("font_outline_color", AppTheme.INK)
	label.add_theme_constant_override("outline_size", 8 if size >= 20 else 5)
	return label


func _theme_picture(tag: String, height: float) -> ThumbView:
	var boards := FeaturedBoards.of_theme(tag)
	if not boards.is_empty() and ShopThumbs.exists("featured", boards[0]):
		return ThumbView.new("featured", boards[0], height, [Collections.color_of(tag)])
	var cover := Collections.cover(tag)
	if cover.is_empty():
		return ThumbView.new("", "", height, [Collections.color_of(tag)])
	return ThumbView.new(cover[0], cover[1], height, CosmeticCatalog.info(cover[0], cover[1]).get("swatch", []))


## A theme's banner: name, blurb and counts, with its picture beside them on wide screens. Linked
## (Featured page) it opens the theme; on the theme's own shelf it offers the whole look.
func _theme_banner(tag: String, linked: bool) -> PanelContainer:
	var card := PanelContainer.new()
	var style := ProfileUi.box(Collections.color_of(tag), 22, 4)
	style.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel", style)
	var row := ProfileUi.flex(16)
	card.add_child(row)
	if not ProfileUi.narrow:
		var picture := _theme_picture(tag, 120.0)
		picture.custom_minimum_size.x = 240.0
		row.add_child(picture)
	var words := AppTheme.vbox(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := _outlined(Collections.name_of(tag), 30)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(title)
	var blurb := _outlined(Collections.blurb_of(tag), 16)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(blurb)
	var line := "%d items" % _theme_items(tag).size()
	if Collections.is_holiday(tag):
		line += "  ·  On sale now"  # Off-season holidays are not in the shop.
	words.add_child(_outlined(line, 15))
	row.add_child(words)
	var boards := FeaturedBoards.of_theme(tag).filter(_board_shown)
	var go: Button
	if linked:
		go = ProfileUi.colored_button("Shop the theme", AppTheme.PAPER, AppTheme.INK, _open_theme.bind(tag), 50)
	elif not boards.is_empty():
		go = ProfileUi.colored_button("Try the whole look", AppTheme.PAPER, AppTheme.INK, _open_preview.bind(LOOK, boards[0]), 50)
	if go != null:
		go.add_theme_font_size_override("font_size", 18)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(go)
	return card


# --- Featured Boards -----------------------------------------------------------------------------

## The carousel: one big showcase card at a time (all-year sets and the holiday sets on sale),
## starting on today's pick.
func _fill_carousel() -> void:
	ProfileUi.clear(_carousel_box)
	var boards := _carousel_boards()
	if boards.is_empty():
		return
	if _carousel < 0:
		_carousel = int(Time.get_unix_time_from_system() / 86400.0)
	_carousel = posmod(_carousel, boards.size())
	_carousel_box.add_child(_board_showcase(boards[_carousel]))
	var nav := AppTheme.hbox(10)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_child(AppTheme.button("<", "Ghost", _step_carousel.bind(-1), 44))
	nav.add_child(AppTheme.label("%d / %d" % [_carousel + 1, boards.size()], "MutedLabel", 16))
	nav.add_child(AppTheme.button(">", "Ghost", _step_carousel.bind(1), 44))
	_carousel_box.add_child(nav)


func _carousel_boards() -> Array:
	return FeaturedBoards.all().filter(_board_shown)


func _step_carousel(step: int) -> void:
	_carousel += step
	ShopThumbs.clear()
	_fill_carousel()


## A Featured Board's showcase: the whole-board picture, its name, theme and price, and the
## actions (preview, try on My Board, buy the set or wear what you own).
func _board_showcase(slug: String) -> PanelContainer:
	var tag := FeaturedBoards.theme_of(slug)
	var card := PanelContainer.new()
	var style := ProfileUi.box(AppTheme.PAPER, 22, 4)
	style.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := ProfileUi.flex(16)
	card.add_child(row)
	var width := _frame.size.x - (214.0 + 18.0 if _wide else 0.0) - 80.0
	var picture := ThumbView.new("featured", slug, clampf(width * (0.27 if not ProfileUi.narrow else 0.5), 140.0, 300.0), [Collections.color_of(tag)])
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picture.size_flags_stretch_ratio = 1.15
	row.add_child(picture)
	var info := AppTheme.vbox(8)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 6)
	tags.add_theme_constant_override("v_separation", 6)
	tags.add_child(AppTheme.pill("FEATURED BOARD", AppTheme.PINK, Color.WHITE, 13))
	tags.add_child(AppTheme.pill(Collections.name_of(tag).to_upper(), Collections.color_of(tag), Color.WHITE, 13))
	info.add_child(tags)
	var title := AppTheme.label(FeaturedBoards.name_of(slug), "HeadingLabel", 30)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	info.add_child(ProfileUi.wrap(FeaturedBoards.blurb(slug), 16))
	info.add_child(ProfileUi.wrap(_set_price_text(slug), 16, AppTheme.INK))
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	for b: Button in _board_actions(slug, 46, true):
		actions.add_child(b)
	info.add_child(actions)
	row.add_child(info)
	return card


func _set_price_text(slug: String) -> String:
	var count := FeaturedBoards.items(slug).size()
	if Loadout.test_mode():
		return "%d items. Test mode: the whole set is free." % count
	if FeaturedBoards.owns_all(slug):
		return "%d items. You own the whole set." % count
	var text := "Set price %s cr (%s cr one by one)" % [AppTheme.num(FeaturedBoards.set_price(slug)), AppTheme.num(FeaturedBoards.items_value(slug, true))]
	var owned := FeaturedBoards.owned_count(slug)
	return text + (".  You own %d of %d." % [owned, count] if owned > 0 else ".  %d items." % count)


## The set's buttons: Preview (on cards), Try on My Board, then Buy the set, Wear the set or
## Wear what I own.
func _board_actions(slug: String, height: float, with_preview: bool) -> Array:
	var list: Array = []
	var main: Button
	if FeaturedBoards.owns_all(slug):
		main = AppTheme.button("Wear the set", "Success", _wear_set.bind(slug), height)
	elif not ApiManager.is_logged_in():
		main = AppTheme.button("Log in to buy", "Secondary", func() -> void: ui.require_login("shop"), height)
	elif not FeaturedBoards.available(slug):
		main = AppTheme.button("Returns %s" % Seasons.returns_text(FeaturedBoards.season_of(slug)), "Ghost", Callable(), height)
		main.disabled = true
	else:
		main = AppTheme.button("Buy the set · %s" % AppTheme.num(FeaturedBoards.set_price(slug)), "Primary", _buy_set.bind(slug), height)
		main.disabled = _buying
	list.append(main)
	if not FeaturedBoards.owns_all(slug) and FeaturedBoards.owned_count(slug) > 0:
		list.append(AppTheme.button("Wear what I own", "Ghost", _wear_set.bind(slug), height))
	if with_preview:
		list.append(AppTheme.button("Preview this board", "Secondary", _open_preview.bind(LOOK, slug), height))
	list.append(AppTheme.button("Try on My Board", "Accent", _try_board.bind(slug), height))
	for b: Button in list:
		b.add_theme_font_size_override("font_size", 17)
	return list


func _buy_set(slug: String) -> void:
	if _buying:
		return
	_buying = true
	_refresh()
	_refresh_preview_actions()
	var res: Dictionary = await Loadout.buy("bundle", slug)
	_buying = false
	if res.ok:
		ui.toast("Unlocked the %s set! Tap Wear the set to put it on." % FeaturedBoards.name_of(slug), AppTheme.MINT)
	elif res.status == 401:
		ui.require_login("shop")
	else:
		ui.toast(str(res.get("error", "")) if str(res.get("error", "")) != "" else "Not enough credits.", AppTheme.RED)
	_refresh()
	_refresh_preview_actions()


## Puts on every piece of the set you own, then shows it on My Board.
func _wear_set(slug: String) -> void:
	var worn := FeaturedBoards.wear_owned(slug)
	ui.toast("Wearing %d pieces of %s." % [worn, FeaturedBoards.name_of(slug)] if worn > 0 else "You don't own any of this set yet.", AppTheme.MINT if worn > 0 else AppTheme.PURPLE)
	if worn > 0:
		ui.show_screen("my_board")


func _try_board(slug: String) -> void:
	ui.close_dialog()
	ui.show_screen("my_board", {"try_look": slug})


## The holiday collections on sale now. Off-season ones come back by themselves with their holiday.
func _build_seasonal() -> void:
	var shown := 0
	for occasion: String in Seasons.ORDER:
		var found := _season_items(occasion)
		if found.is_empty():
			continue
		_content.add_child(_season_banner(occasion, false))
		_content.add_child(_grid_of(found))
		shown += 1
	if shown == 0:
		_content.add_child(_section_title("Seasonal", "No holiday collection is on sale right now. Holiday items show up here while their holiday is on."))


## The occasion's items on sale now (none while it is off-season).
func _season_items(occasion: String) -> Array:
	var found: Array = []
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category: String = entry["key"]
		for slug: String in CosmeticCatalog.slugs(category):
			if str(CosmeticCatalog.info(category, slug).get("season", "")) == occasion and _shown(category, slug):
				found.append([category, slug])
	return found


## A big coloured banner for an occasion; on the Featured page it links to the collection.
func _season_banner(occasion: String, linked: bool) -> PanelContainer:
	var card := PanelContainer.new()
	var style := ProfileUi.box(Seasons.color_of(occasion), 22, 4)
	style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", style)
	var row := ProfileUi.flex(14)
	card.add_child(row)
	var words := AppTheme.vbox(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := AppTheme.label(Seasons.name_of(occasion), "", 30, Color.WHITE)
	title.add_theme_font_override("font", AppTheme.heading_font())
	title.add_theme_color_override("font_outline_color", AppTheme.INK)
	title.add_theme_constant_override("outline_size", 8)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(title)
	var line := "%s  ·  %d items  ·  On sale now" % [Seasons.window_text(occasion), _season_items(occasion).size()]
	var sub := AppTheme.label(line, "", 16, Color.WHITE)
	sub.add_theme_color_override("font_outline_color", AppTheme.INK)
	sub.add_theme_constant_override("outline_size", 5)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(sub)
	row.add_child(words)
	if linked:
		var go := ProfileUi.colored_button("Shop the collection", AppTheme.PAPER, AppTheme.INK, _switch.bind(SEASONAL), 50)
		go.add_theme_font_size_override("font_size", 18)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(go)
	return card


func _build_extras() -> void:
	_content.add_child(_section_title("More", "Things you buy for the moment, not for your board."))
	var charter: Array = Loadout.server_items_of("guild_charter")
	var charter_price := " · %s credits" % AppTheme.num(charter[0].get("price", 0)) if not charter.is_empty() and not Loadout.test_mode() else ""
	var grid := GridContainer.new()
	grid.columns = 1 if ProfileUi.narrow else mini(_columns, 2)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.add_child(_extra_card("Shoutouts", "Put your message on everyone's screen as an animated marquee, in a theme of your choice.",
		AppTheme.PINK, "Send a shoutout", "shoutout"))
	grid.add_child(_extra_card("Guild Charter", "Found your own guild (Major rank and up): upload a logo, recruit members, climb the guild rankings%s." % charter_price,
		AppTheme.PURPLE, "Guilds", "guilds"))
	_content.add_child(grid)


func _extra_card(title: String, desc: String, color: Color, action: String, screen_name: String) -> PanelContainer:
	var card := PanelContainer.new()
	var style := ProfileUi.box(AppTheme.PAPER, 20, 3)
	style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := AppTheme.vbox(10)
	card.add_child(box)
	var stripe := ColorRect.new()
	stripe.color = color
	stripe.custom_minimum_size.y = 10
	box.add_child(stripe)
	box.add_child(AppTheme.label(title, "HeadingLabel", 24))
	var text := AppTheme.label(desc, "MutedLabel", 16)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	box.add_child(AppTheme.button(action, "Primary", _open_extra.bind(screen_name), 48))
	return card


func _open_extra(screen_name: String) -> void:
	if ui.has_screen(screen_name):
		ui.require_login(screen_name)
	else:
		ui.toast("Coming soon!", AppTheme.PURPLE)


# --- Item cards ----------------------------------------------------------------------------------

## A roomy card: picture (or clip), name, rarity, price or Owned, and one main button. Tapping the
## card anywhere else opens its detail sheet.
func _card(category: String, slug: String) -> PanelContainer:
	var item := CosmeticCatalog.info(category, slug)
	var card := PanelContainer.new()
	var style := ProfileUi.box(AppTheme.PAPER, 20, 3)
	style.set_content_margin_all(10)
	style.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_on_tap(card, _open_sheet.bind(category, slug))
	var box := AppTheme.vbox(8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	box.add_child(ThumbView.new(category, slug, _thumb_height, item.get("swatch", [])))
	var name_label := AppTheme.label(str(item.get("name", slug.capitalize())), "", 18)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	box.add_child(name_label)
	if _category != THEMES:
		var tag := Collections.theme_of(category, slug)
		var theme_label := AppTheme.label(Collections.name_of(tag), "", 14, Collections.color_of(tag).darkened(0.25))
		theme_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		theme_label.clip_text = true
		box.add_child(theme_label)
	var line := AppTheme.hbox(6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rarity := str(item.get("rarity", "common"))
	line.add_child(_dot(_rarity_color(rarity)))
	var rarity_label := AppTheme.label(rarity.capitalize(), "", 14, _rarity_color(rarity).darkened(0.15))
	rarity_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rarity_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # Narrow phone cards: "Legend…" beside "3,000 cr".
	rarity_label.clip_text = true
	line.add_child(rarity_label)
	line.add_child(_price_label(category, slug))
	box.add_child(line)
	var action := _action(category, slug, 44)
	box.add_child(action)
	return card


func _dot(color: Color) -> Control:
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(12, 12)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", ProfileUi.box(color, 6, 2))
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


## "900", "Owned", "Free" or "Oct 15" (back on sale), to the right of the rarity.
func _price_label(category: String, slug: String) -> Label:
	var text := ""
	var color := AppTheme.INK
	if Loadout.owns(category, slug):
		text = "Owned"
		color = AppTheme.MINT.darkened(0.25)
	elif not Loadout.available(category, slug):
		text = "Back %s" % Loadout.returns_text(category, slug)
		color = AppTheme.MUTED
	else:
		text = "%s cr" % AppTheme.num(Loadout.price(category, slug))
	var label := AppTheme.label(text, "", 15, color)
	label.add_theme_font_override("font", AppTheme.heading_font())
	return label


## The main button: Buy, Owned (opens My Board), Returns on a date, or Log in to buy.
func _action(category: String, slug: String, height: float) -> Button:
	var b: Button
	if Loadout.owns(category, slug):
		# Owned: a quiet button, so a page of things you have doesn't shout.
		b = AppTheme.button("Wear it" if category != "taunt" else "Owned", "Ghost", _use_on_board.bind(category, slug), height)
		b.disabled = category == "taunt"
	elif not ApiManager.is_logged_in():
		b = AppTheme.button("Log in to buy", "Secondary", func() -> void: ui.require_login("shop"), height)
	elif not Loadout.available(category, slug):
		b = AppTheme.button("Returns %s" % Loadout.returns_text(category, slug), "Ghost", Callable(), height)
		b.disabled = true
	else:
		var buy_text := "Buy" if ProfileUi.narrow and height < 50.0 else "Buy · %s" % AppTheme.num(Loadout.price(category, slug))
		b = AppTheme.button(buy_text, "Primary", _buy.bind(category, slug), height)
		b.disabled = _buying
	b.add_theme_font_size_override("font_size", 17)
	return b


## Calls `action` on a tap (press and release without dragging), so swiping through a scrolling
## page never opens anything.
func _on_tap(control: Control, action: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_PASS
	control.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				control.set_meta("press_at", event.global_position)
			elif control.has_meta("press_at") and (control.get_meta("press_at") as Vector2).distance_to(event.global_position) < 12.0:
				control.remove_meta("press_at")
				action.call())


func _buy(category: String, slug: String) -> void:
	if _buying:
		return
	_buying = true
	_refresh()
	var res: Dictionary = await Loadout.buy(category, slug)
	_buying = false
	var item := CosmeticCatalog.info(category, slug)
	if res.ok:
		ui.toast("Unlocked %s! Wear it on My Board." % str(item.get("name", slug)), AppTheme.MINT)
	elif res.status == 401:
		ui.require_login("shop")
	else:
		ui.toast(str(res.get("error", "")) if str(res.get("error", "")) != "" else "Not enough credits.", AppTheme.RED)
	_refresh()
	_refresh_sheet()


## Owned: equip it and see it on My Board (taunts aren't equipped: all of them are in the match's
## Taunt menu).
func _use_on_board(category: String, slug: String) -> void:
	ui.close_dialog()
	if category != "topper":
		Loadout.equip(category, slug)
	ui.show_screen("my_board", {"category": category, "place": slug if category == "topper" else ""})


func _rarity_color(rarity: String) -> Color:
	return {"common": AppTheme.MUTED, "rare": AppTheme.BLUE, "epic": AppTheme.PURPLE, "legendary": AppTheme.PINK}.get(rarity, AppTheme.MUTED)


# --- Detail sheet --------------------------------------------------------------------------------

func _open_sheet(category: String, slug: String) -> void:
	_sheet_key = "%s/%s" % [category, slug]
	var item := CosmeticCatalog.info(category, slug)
	var card := AppTheme.card()
	var box := AppTheme.vbox(12)
	card.add_child(box)
	var top := AppTheme.hbox(8)
	var name_label := AppTheme.label(str(item.get("name", slug.capitalize())), "HeadingLabel", 30)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	var close := AppTheme.button("Close", "Ghost", _close_sheet, 44)
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(close)
	box.add_child(top)
	box.add_child(ThumbView.new(category, slug, roundf(clampf(_frame.size.y * 0.3, 120.0, 230.0)), item.get("swatch", [])))
	var badges := HFlowContainer.new()
	badges.add_theme_constant_override("h_separation", 6)
	badges.add_theme_constant_override("v_separation", 6)
	var rarity := str(item.get("rarity", "common"))
	badges.add_child(AppTheme.pill(CosmeticCatalog.label(category).to_upper(), AppTheme.INK, Color.WHITE, 14))
	badges.add_child(AppTheme.pill(rarity.to_upper(), _rarity_color(rarity), Color.WHITE, 14))
	var occasion := Loadout.season_of(category, slug)
	if occasion != "":
		badges.add_child(AppTheme.pill(Seasons.name_of(occasion).to_upper(), Seasons.color_of(occasion), Color.WHITE, 14))
	var tag := Collections.theme_of(category, slug)
	if tag != occasion:
		badges.add_child(AppTheme.pill(Collections.name_of(tag).to_upper(), Collections.color_of(tag), Color.WHITE, 14))
	if Loadout.shop_info(category, slug).get("featured", false):
		badges.add_child(AppTheme.pill("FEATURED", AppTheme.PINK, Color.WHITE, 14))
	box.add_child(badges)
	if item.has("desc"):
		box.add_child(ProfileUi.wrap(str(item["desc"]), 18))
	for blurb: Dictionary in CosmeticCatalog.CATEGORIES:
		if blurb["key"] == category:
			box.add_child(ProfileUi.note(blurb["blurb"], 15))
	var main := _action(category, slug, 56)
	main.add_theme_font_size_override("font_size", 21)
	box.add_child(main)
	var row := ProfileUi.flex(10)  # Side by side; stacked on phones.
	var preview := AppTheme.button("Preview on board", "Secondary", _open_preview.bind(category, slug), 50)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.add_theme_font_size_override("font_size", 17)
	row.add_child(preview)
	if category != "taunt":
		var try := AppTheme.button("Try on My Board", "Accent", _try_on_board.bind(category, slug), 50)
		try.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		try.add_theme_font_size_override("font_size", 17)
		row.add_child(try)
	box.add_child(row)
	var more := AppTheme.button("More from %s" % Collections.name_of(tag), "Ghost", func() -> void:
		_close_sheet()
		_open_theme(tag), 46)
	more.add_theme_font_size_override("font_size", 16)
	box.add_child(more)
	var shade := ColorRect.new()  # Catches taps beside the sheet (the overlay already dims).
	shade.color = Color(0, 0, 0, 0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_on_tap(shade, _close_sheet)
	ProfileUi.overlay(ui, card, 560.0, shade)


func _close_sheet() -> void:
	_sheet_key = ""
	ui.close_dialog()


## After a purchase the open sheet shows the new state.
func _refresh_sheet() -> void:
	if _sheet_key == "" or not visible:
		return
	var parts := _sheet_key.split("/")
	_open_sheet(parts[0], parts[1])


func _try_on_board(category: String, slug: String) -> void:
	_close_sheet()
	ui.show_screen("my_board", {"try_category": category, "try_slug": slug})


# --- Preview mode --------------------------------------------------------------------------------

func _build_preview_bar() -> void:
	_preview_bar = AppTheme.card()
	_preview_bar.visible = false
	_frame.add_child(_preview_bar)
	var box := AppTheme.vbox(8)
	_preview_bar.add_child(box)

	_bar_head = BoxContainer.new()
	_bar_head.add_theme_constant_override("separation", 8)
	box.add_child(_bar_head)
	var nav := AppTheme.hbox(8)
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(AppTheme.button("<", "Ghost", _step_preview.bind(-1), 44))
	var info := AppTheme.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_title = AppTheme.label("", "", 22)
	_preview_title.add_theme_font_override("font", AppTheme.heading_font())
	_preview_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(_preview_title)
	_preview_badges = AppTheme.hbox(4)
	info.add_child(_preview_badges)
	nav.add_child(info)
	nav.add_child(AppTheme.button(">", "Ghost", _step_preview.bind(1), 44))
	_bar_head.add_child(nav)
	_preview_actions = HFlowContainer.new()  # Wraps on phones (Buy / Replay / Back to shop).
	_preview_actions.add_theme_constant_override("h_separation", 6)
	_preview_actions.add_theme_constant_override("v_separation", 6)
	_bar_head.add_child(_preview_actions)

	_search = AppTheme.field("Search every item: orbs, lava, dragon, snow...")
	_search.custom_minimum_size.y = 42
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text: String) -> void: _fill_results())
	box.add_child(_search)
	var scroll := ScrollContainer.new()
	scroll.name = "Results"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_results = HFlowContainer.new()
	_results.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_results.add_theme_constant_override("h_separation", 6)
	_results.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_results)
	box.add_child(scroll)


## Landscape: a bar across the top, the board fills the rest. Portrait: the lower part.
func _layout_preview() -> void:
	if _preview_bar == null:
		return
	var view := _frame.size
	var portrait := view.y > view.x
	_bar_head.vertical = portrait or view.x < 900.0
	AppTheme.set_card_padding(_preview_bar, view.x < ProfileUi.NARROW)
	if portrait:
		_preview_bar.custom_minimum_size.x = 0.0
		_preview_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 10)
		_preview_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		_preview_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
		_preview_bar.custom_minimum_size.x = minf(view.x - 24.0, 1040.0)
		_preview_bar.offset_left = -_preview_bar.custom_minimum_size.x / 2.0
		_preview_bar.offset_right = _preview_bar.custom_minimum_size.x / 2.0
		_preview_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _open_preview(category: String, slug: String) -> void:
	ui.close_dialog()
	_sheet_key = ""
	_preview_category = category
	_preview_slug = slug
	_page.visible = false
	ui.game.visible = true
	_preview_bar.visible = true
	_layout_preview()
	_show_preview_item()
	_fill_results()
	AppTheme.pop_in(_preview_bar)


func _close_preview() -> void:
	if not _preview_bar.visible:
		return
	_hide_preview()
	ui.game.visible = false
	_page.visible = true
	# Back where the shop was, scroll position and all.


func _hide_preview() -> void:
	if _preview_bar == null or not _preview_bar.visible:
		return
	_preview_bar.visible = false
	_page.visible = true
	ui.game.end_preview()
	_preview_slug = ""


func _show_preview_item() -> void:
	if _preview_category == LOOK:
		_show_preview_look()
		return
	var item := CosmeticCatalog.info(_preview_category, _preview_slug)
	_preview_title.text = str(item.get("name", _preview_slug.capitalize()))
	for child in _preview_badges.get_children():
		child.queue_free()
	var rarity := str(item.get("rarity", "common"))
	_preview_badges.add_child(AppTheme.pill(CosmeticCatalog.label(_preview_category).to_upper(), AppTheme.INK, Color.WHITE, 13))
	_preview_badges.add_child(AppTheme.pill(rarity.to_upper(), _rarity_color(rarity), Color.WHITE, 13))
	if item.has("desc"):
		_preview_title.tooltip_text = str(item["desc"])
	_refresh_preview_actions()
	if not ProfileUi.narrow:
		var tag := Collections.theme_of(_preview_category, _preview_slug)
		_preview_badges.add_child(AppTheme.pill(Collections.name_of(tag).to_upper(), Collections.color_of(tag), Color.WHITE, 13))
	ui.game.preview_item(_preview_category, _preview_slug)
	if _preview_category in ["aura", "glow", "topper"]:
		Audio.play_item(_preview_category, _preview_slug)
	_play_preview_effect()
	_mark_results()


## A Featured Board on the board: the whole look on your side, seen whole.
func _show_preview_look() -> void:
	var tag := FeaturedBoards.theme_of(_preview_slug)
	_preview_title.text = FeaturedBoards.name_of(_preview_slug)
	_preview_title.tooltip_text = FeaturedBoards.blurb(_preview_slug)
	for child in _preview_badges.get_children():
		child.queue_free()
	if not ProfileUi.narrow:
		_preview_badges.add_child(AppTheme.pill("FEATURED BOARD", AppTheme.PINK, Color.WHITE, 13))
	_preview_badges.add_child(AppTheme.pill(Collections.name_of(tag).to_upper(), Collections.color_of(tag), Color.WHITE, 13))
	_refresh_preview_actions()
	ui.game.preview_look(FeaturedBoards.look(_preview_slug))
	_mark_results()


func _refresh_preview_actions() -> void:
	if _preview_bar == null or not _preview_bar.visible or _preview_slug == "":
		return
	for child in _preview_actions.get_children():
		child.queue_free()
	if _preview_category == LOOK:
		for b: Button in _board_actions(_preview_slug, 42, false):
			_preview_actions.add_child(b)
		var back := AppTheme.button("Back to shop", "Ghost", _close_preview, 42)
		back.add_theme_font_size_override("font_size", 17)
		_preview_actions.add_child(back)
		return
	_preview_actions.add_child(_action(_preview_category, _preview_slug, 42))
	if _preview_category in ["trail", "kill", "taunt", "clip"]:
		_preview_actions.add_child(AppTheme.button("Replay", "Accent", _play_preview_effect, 42))
	_preview_actions.add_child(AppTheme.button("Back to shop", "Ghost", _close_preview, 42))


## Effects that only show during play get a demo: a move (trail), a knockout (kill), a throw
## (taunt), a sample clash played with the Battle Clip (clip).
func _play_preview_effect() -> void:
	var slug := _preview_slug
	match _preview_category:
		"trail", "kill":
			await get_tree().create_timer(0.35).timeout
			if _preview_bar.visible and _preview_slug == slug:
				ui.game.preview_effect(_preview_category)
				if _preview_category == "trail":
					Audio.play_item("trail", slug)
		"taunt":
			ui.game.throw_taunt(Ranks.BLACK, slug)
		"clip":
			await get_tree().create_timer(0.3).timeout
			if _preview_bar.visible and _preview_slug == slug:
				ClashCutIn.demo(ui, slug)


func _step_preview(direction: int) -> void:
	var all := FeaturedBoards.all().filter(_board_shown) if _preview_category == LOOK else _shown_slugs(_preview_category)
	if all.is_empty():
		return
	var index := all.find(_preview_slug)
	_preview_slug = all[posmod(index + direction, all.size())]
	_show_preview_item()


## Search results: every item whose name or category matches; with no search, this category.
func _fill_results() -> void:
	for child in _results.get_children():
		child.queue_free()
	var query := _search.text.strip_edges().to_lower()
	# One row of this category's items while browsing; more room once you search.
	(_results.get_parent() as Control).custom_minimum_size.y = 80.0 if query != "" else 40.0
	var found := 0
	if query == "" and _preview_category == LOOK:
		for slug: String in FeaturedBoards.all().filter(_board_shown):
			var b := AppTheme.button(FeaturedBoards.name_of(slug), "Ghost", _open_preview.bind(LOOK, slug), 34)
			b.add_theme_font_size_override("font_size", 14)
			_icon_when_ready(b, "featured", slug)
			b.set_meta("item", "%s/%s" % [LOOK, slug])
			_results.add_child(b)
		_mark_results()
		return
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category: String = entry["key"]
		if query == "" and category != _preview_category:
			continue
		var label := str(entry["label"])
		for slug: String in _shown_slugs(category):
			var name_text := str(CosmeticCatalog.info(category, slug).get("name", slug))
			if query != "" and not (name_text.to_lower().contains(query) or label.to_lower().contains(query)):
				continue
			var text := name_text if query == "" else "%s · %s" % [name_text, label]
			var b := AppTheme.button(text, "Ghost", _open_preview.bind(category, slug), 34)
			b.add_theme_font_size_override("font_size", 14)
			_icon_when_ready(b, category, slug)
			b.set_meta("item", "%s/%s" % [category, slug])
			_results.add_child(b)
			found += 1
			if found >= 60:
				return
	if found == 0:
		_results.add_child(AppTheme.label("Nothing matches \"%s\"." % _search.text.strip_edges(), "MutedLabel", 15))
	_mark_results()


## A result button's little picture, once it has loaded.
func _icon_when_ready(button: Button, category: String, slug: String) -> void:
	ShopThumbs.when_ready(category, slug, func() -> void:
		if is_instance_valid(button):
			button.icon = ShopThumbs.icon(category, slug, 44))


func _mark_results() -> void:
	var current := "%s/%s" % [_preview_category, _preview_slug]
	for child in _results.get_children():
		if child is Button:
			(child as Button).theme_type_variation = "AccentButton" if child.get_meta("item", "") == current else "GhostButton"


func _unhandled_input(event: InputEvent) -> void:
	if _preview_bar != null and _preview_bar.visible and event.is_action_pressed("ui_cancel"):
		_close_preview()
		get_viewport().set_input_as_handled()
