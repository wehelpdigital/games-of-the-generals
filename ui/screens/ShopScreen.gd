extends Screen
## The cosmetics shop: a full-screen catalogue for browsing and buying. Equipping lives on
## My Board (`my_board`), so the shop stays simple: a category rail (a swipeable tab row on
## phones), a Featured page (the season on sale, the Featured Boards carousel, the theme of the
## day and today's picks), a Themes tab that shelves every item by theme (Collections), roomy item
## cards with a picture or clip and a Buy button, and a detail sheet with Try on My Board (My Board
## shows the item on your side without equipping it, and plays the ones that move). Featured
## Boards (FeaturedBoards) are whole looks: try them on, wear the pieces you own or buy the set as
## one bundle. Interface themes (UiThemes, category "ui_theme") are tried on the whole interface
## instead (UIRoot.try_ui_theme) and used straight from the shop.
## Prices, ownership and purchases come from the server through Loadout; in test mode everything
## is free. Guests are sent to sign up.

const FEATURED := "featured"
const THEMES := "themes"
const SEASONAL := "seasonal"
const EXTRAS := "extras"
const WIDE := 900.0  # From this width (UI pixels) the categories sit in a rail on the left.
const SHORT := 520.0  ## Landscape phones: below this height the shop goes compact (slim header, narrow rail).
var _tight_header := false  # The header didn't fit at full size (_fit_header): the wallet says less.

var _frame: Control  # Everything; scaled up on portrait phones (ProfileUi.fit).
var _page: Control  # The catalogue.
var _header: HBoxContainer
var _back: Button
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
var _content_width := 800.0  # The page's width beside the rail (UI pixels).
var _wide := true
var _short := false  # A landscape phone: a slim header, a narrow rail and two-column sheets.
var _buying := false
var _sheet_key := ""  # "category/slug" of the open detail sheet, refreshed after a purchase.
var _theme := ""  # The theme shelf open on the Themes tab ("" lists every theme).
var _carousel := -1  # Featured page: which Featured Board the carousel shows.
var _carousel_box: VBoxContainer
var _open_regions: Dictionary = {}  # Country Flags regions the player expanded ("Show all").


func _ready() -> void:
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)

	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.add_child(_page)
	var bg := ColorRect.new()
	bg.color = AppTheme.PAGE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	SafeArea.bleed(bg)  # The page colour reaches the display's edges (past a camera cutout).
	_page.add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.name = "Margin"
	_page.add_child(margin)
	var column := AppTheme.vbox(12)
	margin.add_child(column)

	_header = AppTheme.hbox(10)
	_back = AppTheme.button("Back", "Ghost", func() -> void: ui.home(), 46)
	_back.add_theme_font_size_override("font_size", 18)
	_header.add_child(_back)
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
	ProfileUi.on_face(_board_icon, glyph, 13, 13)  # On the face, above any bottom lip.
	_board_icon.add_child(glyph)
	_header.add_child(_board_icon)
	column.add_child(_header)

	_search_slot = MarginContainer.new()
	column.add_child(_search_slot)

	_tab_scroll = ScrollContainer.new()
	_tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_tab_row = AppTheme.hbox(8)
	_tab_scroll.add_child(_hover_room(_tab_row, 6, 5))  # Room for a hovered tab to grow.
	column.add_child(_tab_scroll)

	var body := AppTheme.hbox(18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	_rail_scroll = ScrollContainer.new()
	_rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rail_scroll.custom_minimum_size.x = 214
	_rail = AppTheme.vbox(6)
	_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rail_scroll.add_child(_hover_room(_rail, 8, 4))  # Room for a hovered rail button to grow.
	body.add_child(_rail_scroll)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content = AppTheme.vbox(18)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	body.add_child(_scroll)

	_build_rail()
	for entry: Dictionary in _sections():
		var tab := AppTheme.button(entry["label"], "Ghost", _switch.bind(entry["key"]), 44)
		tab.add_theme_font_size_override("font_size", 16)
		_tab_buttons[entry["key"]] = tab
		_tab_row.add_child(tab)

	get_viewport().size_changed.connect(_on_resized)
	Loadout.shop_updated.connect(_on_shop_updated)
	ApiManager.user_updated.connect(func(_user: Dictionary) -> void: _update_wallet())


func open(args: Dictionary) -> void:
	if not ApiManager.is_logged_in():
		ui.show_screen.call_deferred("auth", {"next": "shop", "mode": "register"})  # The shop is for players.
		return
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
	if args.has("item") and not CosmeticCatalog.info(_category, str(args["item"])).is_empty():
		_open_sheet(_category, str(args["item"]))  # A link to one item (Settings' Get in shop).


func close() -> void:
	ui.close_dialog()
	ShopThumbs.clear()
	ui.game.visible = true
	ui.game.show_attract()


# --- Layout --------------------------------------------------------------------------------------

func _on_resized() -> void:
	if visible:
		_layout()
		_refresh()


## Wide screens: the categories in a rail on the left and the search in the header. Landscape
## phones: the same, compact (a slim header, a narrow rail). Portrait phones and narrow windows: a
## swipeable tab row and the search on its own line.
func _layout() -> void:
	ProfileUi.fit(_frame, SafeArea.size(self))
	var view := _frame.size
	var was_short := _short
	_short = view.y < SHORT and view.x > view.y
	_wide = view.x >= WIDE or _short
	var narrow := view.x < ProfileUi.NARROW
	var pad := 12 if narrow or _short else 24
	var margin: MarginContainer = _page.get_node("Margin")
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, pad)
	margin.add_theme_constant_override("margin_top", 6 if _short else (12 if narrow else 18))
	margin.add_theme_constant_override("margin_bottom", 4 if _short else 8)
	(margin.get_child(0) as VBoxContainer).add_theme_constant_override("separation", 8 if _short else 12)
	_title.add_theme_font_size_override("font_size", 24 if _short else (28 if narrow else 34))
	_header.add_theme_constant_override("separation", 6 if narrow or _short else 10)  # Phones: the wallet's credits fit beside the title.
	for b: Button in [_back, _board_wide, _board_icon]:
		b.custom_minimum_size.y = 40.0 if _short else 46.0
	_shop_search.custom_minimum_size.y = 40.0 if _short else 46.0
	_board_wide.visible = not (narrow or _short)
	_board_icon.visible = narrow or _short
	_rail_scroll.custom_minimum_size.x = _rail_width()
	if _short != was_short:
		_build_rail()
	_rail_scroll.visible = _wide
	_tab_scroll.visible = not _wide
	var search_up := view.x >= 700.0  # Room for the search in the header (landscape phones too).
	if search_up and _shop_search.get_parent() != _header:
		_shop_search.reparent(_header, false)
		_header.move_child(_shop_search, 3)
	elif not search_up and _shop_search.get_parent() != _search_slot:
		_shop_search.reparent(_search_slot, false)
	_search_slot.visible = not search_up
	_shop_search.custom_minimum_size.x = (clampf(view.x - 560.0, 160.0, 260.0) if _short else 260.0) if search_up else 0.0
	_tight_header = false
	_update_wallet()
	_fit_header(view.x - pad * 2.0)
	# Cards: as many ~210 px columns as fit (2 on phones, up to 5).
	var content_width := view.x - pad * 2 - (_rail_width() + 18.0 if _wide else 0.0) - 16.0
	_content_width = content_width
	_columns = clampi(int(content_width / 210.0), 2, 5)
	_card_width = (content_width - (_columns - 1) * 14.0) / _columns
	# Pictures follow the card width, but stay short on short screens (landscape phones).
	_thumb_height = roundf(clampf(minf(_card_width * 0.6, view.y * 0.3), 90.0, 170.0))


## Steps a header wider than `room` down until it fits: the wallet's short text, My Board as an
## icon, a narrower search box, then the search on its own line under the header.
func _fit_header(room: float) -> void:
	for step in 4:
		if _header.get_combined_minimum_size().x <= room:
			return
		match step:
			0:
				_tight_header = true
				_update_wallet()
			1:
				_board_wide.visible = false
				_board_icon.visible = true
			2:
				if _shop_search.get_parent() == _header:
					_shop_search.custom_minimum_size.x = 160.0
			3:
				if _shop_search.get_parent() == _header:
					_shop_search.reparent(_search_slot, false)
					_shop_search.custom_minimum_size.x = 0.0
					_search_slot.visible = true


func _rail_width() -> float:
	return 172.0 if _short else 214.0


## The category rail (rebuilt when a landscape phone's compact one comes or goes).
func _build_rail() -> void:
	ProfileUi.clear(_rail)
	_rail_buttons.clear()
	_rail.add_theme_constant_override("separation", 4 if _short else 6)
	for entry: Dictionary in _sections():
		var b := _rail_button(entry)
		b.theme_type_variation = "AccentButton" if entry["key"] == _category else "GhostButton"
		_rail_buttons[entry["key"]] = b
		_rail.add_child(b)


## Phones: scrolls the tab row so the open tab sits in the middle (not flush with an edge, where
## it would have no room to grow on hover).
func _center_tab(tab: Button) -> void:
	_tab_scroll.scroll_horizontal = int(tab.position.x + tab.size.x * 0.5 - _tab_scroll.size.x * 0.5)


## Wraps `box` in a margin inside its scroll box, so hovered buttons have room to grow.
func _hover_room(box: Control, sides: int, ends: int) -> MarginContainer:
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right"]:
		room.add_theme_constant_override("margin_" + side, sides)
	for side: String in ["top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, ends)
	room.add_child(box)
	return room


func _sections() -> Array:
	var entries: Array = [{"key": FEATURED, "label": "Featured"}, {"key": THEMES, "label": "Themes"}, {"key": SEASONAL, "label": "Seasonal"}]
	entries.append_array(CosmeticCatalog.CATEGORIES)
	entries.append({"key": EXTRAS, "label": "More"})
	return entries


## A rail entry: an icon (a real item's picture for item categories) and the name; slimmer on a
## landscape phone.
func _rail_button(entry: Dictionary) -> Button:
	var key: String = entry["key"]
	var b := AppTheme.button("", "Ghost", _switch.bind(key), 40 if _short else 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := AppTheme.hbox(8 if _short else 10)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8 if _short else 12
	row.offset_right = -8
	var face := AppTheme.get_theme().get_stylebox("normal", "GhostButton")  # Lit tabs share its margins.
	row.offset_top = face.content_margin_top - ProfileUi.FACE_PAD
	row.offset_bottom = -(face.content_margin_bottom - ProfileUi.FACE_PAD)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph: Control
	var side := Vector2(24, 24) if _short else Vector2(30, 30)
	match key:
		FEATURED:
			glyph = TileIcon.new("star", side)
		THEMES:
			glyph = TileIcon.new("board", side)
		SEASONAL:
			glyph = TileIcon.new("crown", side)
		EXTRAS:
			glyph = TileIcon.new("bolt", side)
		_:
			var picture := TextureRect.new()
			var sample := _sample_slug(key)
			ShopThumbs.when_ready(key, sample, func() -> void:
				if is_instance_valid(picture):
					picture.texture = ShopThumbs.icon(key, sample, 44))
			picture.custom_minimum_size = Vector2(36, 25) if _short else Vector2(46, 32)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			glyph = picture
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)
	var name_label := AppTheme.label(entry["label"], "", 15 if _short else 17)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AppTheme.fit_label(name_label, 11)  # Long names shrink to the room beside the icon (in the theme's font).
	row.add_child(name_label)
	b.add_child(row)
	return b


## A recognisable item of the category for its rail icon (not the plain default).
func _sample_slug(category: String) -> String:
	var all := CosmeticCatalog.slugs(category)
	for slug: String in all:
		if slug != Loadout.DEFAULTS.get(category, "") and str(CosmeticCatalog.info(category, slug).get("season", "")) == "" \
				and not (category == "topper" and ToppersLibrary.is_country_item(slug)):
			return slug
	return all[0] if not all.is_empty() else ""


## The wallet: the coin and your credits, or ALL FREE in test mode.
func _update_wallet() -> void:
	var short := _frame != null and (_frame.size.x < 700.0 or _short or _tight_header)  # Phones: keep the header on one line.
	var credits := int(ApiManager.user.get("credits", 0))
	if Loadout.test_mode():
		if _wallet.has_meta("coins"):
			_swap_wallet(AppTheme.pill("", AppTheme.MINT, AppTheme.INK, 16))
		AppTheme.set_pill(_wallet, "ALL FREE" if short else "TEST MODE · ALL FREE", AppTheme.MINT)
	elif _wallet.has_meta("coins"):
		EconomyUi.set_coin_pill(_wallet, credits)
	else:
		_swap_wallet(EconomyUi.coin_pill(credits))
		_wallet.set_meta("coins", true)


func _swap_wallet(pill: PanelContainer) -> void:
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var at := _wallet.get_index()
	_header.add_child(pill)
	_header.move_child(pill, at)
	_wallet.queue_free()
	_wallet = pill


func _on_shop_updated() -> void:
	Collections.refresh()  # The server's theme tags may differ from the built-in ones.
	_update_wallet()
	if visible:
		_refresh()
		_refresh_sheet()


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
		_center_tab.call_deferred(_tab_buttons[key])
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
	# The game-icons.net attribution (CC BY 3.0) is on the Credits screen.
	_content.add_child(_section_title(CosmeticCatalog.label(category), blurb))
	var pairs: Array = []
	for slug: String in _shown_slugs(category):
		pairs.append([category, slug])
	if pairs.is_empty():
		_content.add_child(AppTheme.label("Coming soon.", "MutedLabel"))
		return
	if category == "topper":  # The country flags get their own section, by region.
		var flags := pairs.filter(_is_country_pair)
		_content.add_child(_grid_of(pairs.filter(func(pair: Array) -> bool: return not _is_country_pair(pair))))
		_content.add_child(_section_title("Country Flags", "A flag for every country and territory. Each one always flies its own country."))
		_country_sections(flags)
		return
	_content.add_child(_grid_of(pairs))


func _is_country_pair(pair: Array) -> bool:
	return pair[0] == "topper" and ToppersLibrary.is_country_item(pair[1])


## Country flags grouped by region (Asia first, the Philippines first in it). A region shows two
## rows until "Show all", which adds the rest in place, so 250-odd cards are never built at once.
func _country_sections(pairs: Array) -> void:
	var by_region := {}
	for pair: Array in pairs:
		var region := str(CosmeticCatalog.info(pair[0], pair[1]).get("region", "Other"))
		if not by_region.has(region):
			by_region[region] = []
		(by_region[region] as Array).append(pair)
	for region: String in ToppersLibrary.REGIONS:
		var list: Array = by_region.get(region, [])
		if list.is_empty():
			continue
		list.sort_custom(func(a: Array, b: Array) -> bool:
			var pa := ToppersLibrary.country_of(a[1]) == "ph"
			var pb := ToppersLibrary.country_of(b[1]) == "ph"
			if pa != pb:
				return pa
			return str(CosmeticCatalog.info(a[0], a[1]).get("name", "")) < str(CosmeticCatalog.info(b[0], b[1]).get("name", "")))
		var head := AppTheme.label("%s  ·  %d" % [region, list.size()], "HeadingLabel", 22)
		_content.add_child(head)
		var limit := _columns * 2
		var open: bool = _open_regions.has(region) or list.size() <= limit
		var grid := _grid_of(list if open else list.slice(0, limit))
		_content.add_child(grid)
		if not open:
			var more := AppTheme.button("Show all %d %s flags" % [list.size(), region], "Ghost", Callable(), 46)
			more.add_theme_font_size_override("font_size", 16)
			more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			more.pressed.connect(func() -> void:
				_open_regions[region] = true
				for pair: Array in list.slice(limit):
					grid.add_child(_card(pair[0], pair[1]))
				more.queue_free())
			_content.add_child(more)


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
					or str(item.get("tags", "")).to_lower().contains(query) \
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
	if pairs.any(_is_country_pair):  # Flags of the World: the country flags by region.
		_content.add_child(_grid_of(pairs.filter(func(pair: Array) -> bool: return not _is_country_pair(pair))))
		_country_sections(pairs.filter(_is_country_pair))
		return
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
	# Inset, so the clipped title keeps its outline and first letter.
	var words_room := MarginContainer.new()
	words_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words_room.add_theme_constant_override("margin_left", 6)
	words_room.add_theme_constant_override("margin_right", 4)
	var words := AppTheme.vbox(4)
	words_room.add_child(words)
	box.add_child(words_room)
	var title := _outlined(Collections.name_of(tag), 20)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(title)
	words.add_child(_outlined("%d items" % _theme_items(tag).size(), 14))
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
	if not ProfileUi.narrow and _content_width >= 560.0:  # A small landscape phone: no room beside the words.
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
		go = ProfileUi.colored_button("Try the whole look", AppTheme.PAPER, AppTheme.INK, _try_board.bind(boards[0]), 50)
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
## actions (buy the set or wear what you own, try it on My Board).
func _board_showcase(slug: String) -> PanelContainer:
	var tag := FeaturedBoards.theme_of(slug)
	var card := PanelContainer.new()
	var style := ProfileUi.box(AppTheme.PAPER, 22, 4)
	style.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := ProfileUi.flex(16)
	card.add_child(row)
	var width := _frame.size.x - (_rail_width() + 18.0 if _wide else 0.0) - 80.0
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
	info.add_child(ProfileUi.wrap(_set_price_text(slug), 16))
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	for b: Button in _board_actions(slug, 46):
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
	var text := "Set price %s (%s one by one)" % [Store.item_price_text("bundle", slug), CosmeticCatalog.usd(FeaturedBoards.items_value_cents(slug, true))]
	var owned := FeaturedBoards.owned_count(slug)
	text += ".  You own %d of %d." % [owned, count] if owned > 0 else ".  %d items." % count
	return text if Store.native() else text + "  Sold in the Android app."


## The set's buttons: Buy the set, Wear the set or Wear what I own, then Try on My Board.
func _board_actions(slug: String, height: float) -> Array:
	var list: Array = []
	var main: Button
	if FeaturedBoards.owns_all(slug):
		main = AppTheme.button("Wear the set", "Success", _wear_set.bind(slug), height)
	elif not FeaturedBoards.available(slug):
		main = AppTheme.button("Returns %s" % Seasons.returns_text(FeaturedBoards.season_of(slug)), "Ghost", Callable(), height)
		main.disabled = true
	elif Store.native() and not ApiManager.is_logged_in():
		main = AppTheme.button("Log in to buy", "Secondary", func() -> void: ui.require_login("shop"), height)
	else:
		# The price, in the Android app a purchase; elsewhere it says where the set is sold.
		main = AppTheme.button(Store.buy_label("Buy the set", Store.item_price_text("bundle", slug)), "Primary" if Store.native() else "Secondary", _buy_set.bind(slug), height)
		main.disabled = _buying
	list.append(main)
	if not FeaturedBoards.owns_all(slug) and FeaturedBoards.owned_count(slug) > 0:
		list.append(AppTheme.button("Wear what I own", "Ghost", _wear_set.bind(slug), height))
	list.append(AppTheme.button("Try on My Board", "Accent", _try_board.bind(slug), height))
	for b: Button in list:
		b.add_theme_font_size_override("font_size", 17)
	return list


func _buy_set(slug: String) -> void:
	if _buying:
		return
	_buying = true
	_refresh()
	var res: Dictionary = await Store.buy_item(ui, "bundle", slug)  # Says itself what went wrong.
	_buying = false
	if res.ok:
		ui.toast("Unlocked the %s set! Tap Wear the set to put it on." % FeaturedBoards.name_of(slug), AppTheme.MINT)
	_refresh()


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
	var charter_price := " · %s %s" % [EconomyUi.COIN, ProfileUi.grouped(charter[0].get("price", 0))] if not charter.is_empty() and not Loadout.test_mode() else ""
	var grid := GridContainer.new()
	grid.columns = 1 if ProfileUi.narrow else mini(_columns, 2)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.add_child(_extra_card("Shoutouts", "Put your message on everyone's screen as an animated marquee, in a theme of your choice.",
		AppTheme.PINK, "Send a shoutout", "shoutout"))
	grid.add_child(_extra_card("Guild Charter", "Found your own guild (Major level and up): upload a logo, recruit members, climb the guild rankings%s." % charter_price,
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
	if desc.contains(EconomyUi.COIN):  # A price: the coin.
		box.add_child(EconomyUi.coin_text_like(text, desc))
		text.free()
	else:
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
	# The words sit a little in from the picture's edge, so clipped labels don't shave the first
	# letter (heading and script fonts lean past their left edge).
	var words_room := MarginContainer.new()
	words_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words_room.add_theme_constant_override("margin_left", 6)
	words_room.add_theme_constant_override("margin_right", 4)
	var words := AppTheme.vbox(8)
	words_room.add_child(words)
	box.add_child(words_room)
	var name_label := AppTheme.label(str(item.get("name", slug.capitalize())), "", 18)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(name_label)
	if _category != THEMES:
		var tag := Collections.theme_of(category, slug)
		var theme_label := AppTheme.label(Collections.name_of(tag), "", 14, AppTheme.readable_text(Collections.color_of(tag).darkened(0.25)))
		theme_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(theme_label)
	var line := AppTheme.hbox(6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rarity := str(item.get("rarity", "common"))
	line.add_child(_dot(_rarity_color(rarity)))
	var rarity_label := AppTheme.label(rarity.capitalize(), "", 14, AppTheme.readable_text(_rarity_color(rarity).darkened(0.15)))
	rarity_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rarity_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # Narrow phone cards: "Legend…" beside the price.
	line.add_child(rarity_label)
	line.add_child(_price_label(category, slug))
	words.add_child(line)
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


## "$3.00" (the local price in the Android app), "Free", "Owned", "In use" or "Back Oct 15" (back on
## sale), to the right of the rarity.
func _price_label(category: String, slug: String) -> Control:
	var text := ""
	var color := AppTheme.INK
	if category == "ui_theme" and slug == AppTheme.theme_id:
		text = "In use"
		color = AppTheme.readable_text(AppTheme.MINT.darkened(0.25))
	elif Loadout.owns(category, slug):
		text = "Owned"
		color = AppTheme.readable_text(AppTheme.MINT.darkened(0.25))
	elif not Loadout.available(category, slug):
		text = "Back %s" % Loadout.returns_text(category, slug)
		color = AppTheme.MUTED
	else:
		var cents := Store.item_cents(category, slug)
		text = Store.price_text(cents) if cents > 0 else "Free"
	var label := AppTheme.label(text, "", 15, color)
	label.add_theme_font_override("font", AppTheme.heading_font())
	return label


## The main button: Buy (the price), Owned (opens My Board), Returns on a date, or Log in to buy.
## Outside the Android app a paid item's button shows its price and that it's sold in the app.
func _action(category: String, slug: String, height: float) -> Button:
	var b: Button
	if category == "ui_theme" and Loadout.owns(category, slug):
		# Interface themes are used from here: the whole interface changes at once.
		var worn := slug == AppTheme.theme_id and not ui.is_trying_ui_theme()
		b = AppTheme.button("In use" if worn else "Use", "Ghost", _use_theme.bind(slug), height)
		b.disabled = worn
	elif Loadout.owns(category, slug):
		# Owned: a quiet button, so a page of things you have doesn't shout. Kills and clips are worn
		# several at once, so one already in the mix says so.
		var verb := "Owned" if category == "taunt" else ("Place it" if category in ["topper", "decor"] else "Wear it")
		if Loadout.POOLS.has(category) and Loadout.is_worn(category, slug):
			verb = "In your mix"
		b = AppTheme.button(verb, "Ghost", _use_on_board.bind(category, slug), height)
		b.disabled = category == "taunt"
	elif not Loadout.available(category, slug):
		b = AppTheme.button("Returns %s" % Loadout.returns_text(category, slug), "Ghost", Callable(), height)
		b.disabled = true
	elif Store.item_cents(category, slug) <= 0:
		b = AppTheme.button("Get it free", "Primary", _buy.bind(category, slug), height)  # An admin made it free.
		b.disabled = _buying
	elif Store.native() and not ApiManager.is_logged_in():
		b = AppTheme.button("Log in to buy", "Secondary", func() -> void: ui.require_login("shop"), height)
	else:
		var words := Store.buy_label("Buy", Store.item_price_text(category, slug))
		if height < 50.0 and not Store.native():
			words = "Android app"  # A card's button: its price is right above it.
		elif ProfileUi.narrow and height < 50.0:
			words = "Buy"  # A narrow card's button is short (its price is above).
		b = AppTheme.button(words, "Primary" if Store.native() else "Secondary", _buy.bind(category, slug), height)
		b.disabled = _buying
		b.add_theme_font_size_override("font_size", 17)
		return b
	b.add_theme_font_size_override("font_size", 17)
	return b


## Calls `action` on a tap (press and release without dragging), so swiping through a scrolling
## page never opens anything.
func _on_tap(control: Control, action: Callable) -> void:
	TouchScroll.on_tap(control, action)


func _buy(category: String, slug: String) -> void:
	if _buying:
		return
	_buying = true
	_refresh()
	var res: Dictionary = await Store.buy_item(ui, category, slug)  # Says itself what went wrong.
	_buying = false
	var item := CosmeticCatalog.info(category, slug)
	if res.ok:
		var next := "Tap Use to switch to it." if category == "ui_theme" else "Wear it on My Board."
		ui.toast("Unlocked %s! %s" % [str(item.get("name", slug)), next], AppTheme.MINT)
	_refresh()
	_refresh_sheet()


## Owned: equip it and see it on My Board (taunts aren't equipped: all of them are in the match's
## Taunt menu).
func _use_on_board(category: String, slug: String) -> void:
	ui.close_dialog()
	var placed := category in ["topper", "decor"]  # Placed on the table, not worn.
	if Loadout.POOLS.has(category):
		Loadout.add_worn(category, slug)  # Kills and clips join the mix instead of replacing it.
	elif not placed:
		Loadout.equip(category, slug)
	ui.show_screen("my_board", {"category": category, "place": slug if placed else ""})


## Wears an owned interface theme: the shop comes back in it, on the Interface page.
func _use_theme(slug: String) -> void:
	ui.close_dialog()
	ui.apply_ui_theme(slug, true, {"category": "ui_theme"})
	Loadout.equip("ui_theme", slug)


## Puts an interface theme on for a look; the bar along the bottom keeps it or goes back.
func _try_theme(slug: String) -> void:
	ui.close_dialog()
	ui.try_ui_theme(slug, {"category": "ui_theme"})


func _rarity_color(rarity: String) -> Color:
	return {"common": AppTheme.MUTED, "rare": AppTheme.BLUE, "epic": AppTheme.PURPLE, "legendary": AppTheme.PINK}.get(rarity, AppTheme.MUTED)


# --- Detail sheet --------------------------------------------------------------------------------

func _open_sheet(category: String, slug: String) -> void:
	_sheet_key = "%s/%s" % [category, slug]
	var item := CosmeticCatalog.info(category, slug)
	var card := AppTheme.card()
	var top := AppTheme.hbox(8)
	var name_label := AppTheme.label(str(item.get("name", slug.capitalize())), "HeadingLabel", 24 if _short else 30)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	var close := AppTheme.button("Close", "Ghost", _close_sheet, 40 if _short else 44)
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(close)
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
	var words: Array[Control] = []
	if item.has("desc"):
		words.append(ProfileUi.wrap(str(item["desc"]), 16 if _short else 18))
	for blurb: Dictionary in CosmeticCatalog.CATEGORIES:
		if blurb["key"] == category:
			words.append(ProfileUi.note(blurb["blurb"], 14 if _short else 15))
	var buttons: Array[Button] = []
	var main := _action(category, slug, 48 if _short else 56)
	main.add_theme_font_size_override("font_size", 19 if _short else 21)
	buttons.append(main)
	if category == "ui_theme":  # Tried on the whole interface, not on the board.
		if slug != AppTheme.theme_id:
			buttons.append(AppTheme.button("Try it", "Accent", _try_theme.bind(slug), 44 if _short else 50))
	elif category != "taunt":  # Taunts aren't worn; their picture plays the throw.
		buttons.append(AppTheme.button("Try on My Board", "Accent", _try_on_board.bind(category, slug), 44 if _short else 50))
	var more := AppTheme.button("More from %s" % Collections.name_of(tag), "Ghost", func() -> void:
		_close_sheet()
		_open_theme(tag), 40 if _short else 46)
	buttons.append(more)
	for b: Button in buttons.slice(1):
		b.add_theme_font_size_override("font_size", 16 if b == more else 17)
	var width := 560.0
	if _short:
		# A landscape phone: the picture on the left; on the right the name and Close, then the words
		# and buttons (scrolling if they must), the whole sheet within the screen's height.
		var style := AppTheme.get_theme().get_stylebox("panel", card.theme_type_variation).duplicate() as StyleBoxFlat
		if style:  # Slim padding (read from the theme: the card isn't on screen yet).
			style.set_content_margin_all(14)
			card.add_theme_stylebox_override("panel", style)
		width = minf(_frame.size.x - 32.0, 880.0)
		var columns := AppTheme.hbox(16)
		card.add_child(columns)
		var left := AppTheme.vbox(10)
		left.custom_minimum_size.x = roundf(width * 0.44)
		left.add_child(ThumbView.new(category, slug, roundf(width * 0.22), item.get("swatch", [])))
		left.add_child(badges)
		columns.add_child(left)
		var side := AppTheme.vbox(10)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_child(top)
		var right := AppTheme.vbox(10)
		for w: Control in words:
			right.add_child(w)
		for b: Button in buttons:
			right.add_child(b)
		side.add_child(AppTheme.dialog_body(right))
		columns.add_child(side)
	else:
		# The name and Close on top, the buttons at the bottom, the picture and words between them
		# (scrolling when the screen is too short for all of it).
		var box := AppTheme.vbox(12)
		card.add_child(box)
		box.add_child(top)
		var middle := AppTheme.vbox(12)
		middle.add_child(ThumbView.new(category, slug, roundf(clampf(_frame.size.y * 0.3, 120.0, 230.0)), item.get("swatch", [])))
		middle.add_child(badges)
		for w: Control in words:
			middle.add_child(w)
		box.add_child(AppTheme.dialog_body(middle))
		for b: Button in buttons:
			box.add_child(b)
	var shade := ColorRect.new()  # Catches taps beside the sheet (the overlay already dims).
	shade.color = Color(0, 0, 0, 0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_on_tap(shade, _close_sheet)
	ProfileUi.overlay(ui, card, width, shade)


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
