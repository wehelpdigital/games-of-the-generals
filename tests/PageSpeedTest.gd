extends SmokeTestBase
## What keeps the slow pages quick, without breaking them. The catalogue's lookups are worked out once
## and stay right; ChunkedBuild fills a list a little at a time, and stops or waits as it should. The
## Powerups binder only makes cards near the view, keeps its full length, and a card made late is the same
## as one made early. My Board keeps its list when nothing changed and rebuilds it when something did,
## and a scrolled list rebuilds whole, so it doesn't jump. The Shop likewise.
##   godot --headless --path . --audio-driver Dummy res://tests/PageSpeedTest.tscn

var ui: UIRoot


func _ready() -> void:
	await boot()
	ui = main.get_node("UI")
	_catalogue()
	await _chunked()
	await _binder()
	await _my_board()
	await _shop()
	ChunkedBuild.all_at_once = true
	finish()


func _catalogue() -> void:
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category: String = entry["key"]
		var all := CosmeticCatalog.items(category)
		var sorted: Array = all.keys()
		sorted.sort_custom(func(a: String, b: String) -> bool:
			var ra: int = CosmeticCatalog.RARITY_ORDER.get(str(all[a].get("rarity", "common")), 0)
			var rb: int = CosmeticCatalog.RARITY_ORDER.get(str(all[b].get("rarity", "common")), 0)
			return ra < rb if ra != rb else str(all[a].get("name", a)) < str(all[b].get("name", b)))
		if CosmeticCatalog.slugs(category) != sorted:
			check(false, "%s: slugs are in display order" % category)
	check(true, "every category's slugs come in display order, rarity then name")
	var slugs := CosmeticCatalog.slugs("chip")
	var first: String = slugs[0]
	var count := slugs.size()
	slugs.reverse()
	slugs.clear()
	var again := CosmeticCatalog.slugs("chip")
	check(again.size() == count and again[0] == first, "a caller changing its list can't change the catalogue's")

	var seasons := {}
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category: String = entry["key"]
		for slug: String in CosmeticCatalog.slugs(category):
			var season := str(CosmeticCatalog.info(category, slug).get("season", ""))
			if season != "":
				if not seasons.has(season):
					seasons[season] = []
				seasons[season].append([category, slug])
	check(not seasons.is_empty(), "(there are holiday items: %d holidays)" % seasons.size())
	var same := true
	for season: String in seasons:
		same = same and CosmeticCatalog.of_season(season) == seasons[season]
	check(same, "each holiday's items match a full scan, in the same order")
	check(CosmeticCatalog.of_season("no_such_holiday").is_empty(), "and an unknown holiday has none")


func _chunked() -> void:
	ChunkedBuild.all_at_once = false
	var box := VBoxContainer.new()
	add_child(box)
	var items := range(40)
	var slow := func(_item: int) -> Control:
		OS.delay_usec(2000)
		return Control.new()
	ChunkedBuild.fill(box, items, slow, 6)
	check(box.get_child_count() == 6, "the first rows are there at once")
	await frames(1)
	var after_one := box.get_child_count()
	check(after_one > 6 and after_one < 40, "a frame adds a share, not all of it (%d)" % after_one)
	box.visible = false
	await frames(2)
	var hidden_count := box.get_child_count()
	await frames(3)
	check(box.get_child_count() == hidden_count, "on a hidden page it waits")
	box.visible = true
	await wait_until(func() -> bool: return box.get_child_count() == 40, 4.0)
	check(box.get_child_count() == 40, "and finishes when it's back, every item once")

	var stopped := VBoxContainer.new()
	add_child(stopped)
	var made := [0]
	var counted := func(_item: int) -> Control:
		made[0] += 1
		OS.delay_usec(2000)
		return Control.new()
	ChunkedBuild.fill(stopped, items, counted, 3)
	stopped.queue_free()
	await frames(4)
	check(made[0] == 3, "a list that's gone stops, with no errors")

	var one := VBoxContainer.new()
	add_child(one)
	var quick := func(_item: int) -> Control: return Control.new()
	ChunkedBuild.fill(one, items, quick, 3)
	await frames(1)
	check(one.get_child_count() > 3, "even with time left it keeps going")
	ChunkedBuild.all_at_once = true
	var whole := VBoxContainer.new()
	add_child(whole)
	ChunkedBuild.fill(whole, items, quick, 3)
	check(whole.get_child_count() == 40, "headless runs build all of it at once")
	box.queue_free()
	one.queue_free()
	whole.queue_free()


func _binder() -> void:
	var total := PowerupLibrary.ids().size()
	var screen: Screen = ui.screen("powerups")
	check((screen.get("_cards") as Dictionary).is_empty(), "the binder makes no cards at boot (it has %d)" % total)
	ui.show_screen("powerups", {"back": "title"})
	await frames(4)
	var cards: Dictionary = screen.get("_cards")
	var cells: Dictionary = screen.get("_cells")
	check(cells.size() == total, "every card has its cell")
	check(cards.size() > 0 and cards.size() < total / 2, "only those near the view are made (%d of %d)" % [cards.size(), total])
	var grid: GridContainer = screen.get("_grid")
	var scroll: ScrollContainer = screen.get("_page")["scroll"]
	await frames(2)
	var cell: Control = cells.values()[0]
	var rows := ceili(float(total) / grid.columns)
	check(grid.size.y >= rows * cell.custom_minimum_size.y, "the page keeps its full length (%d rows)" % rows)
	check(cell.custom_minimum_size.y > 0.0 and (cells[cards.keys()[0]] as Control).size.y <= cell.custom_minimum_size.y + 1.0,
		"a made card fits the size its cell kept for it")

	# Made late, the same as made early.
	var powerups := GameSession.powerups
	var late := ""
	for id: String in PowerupLibrary.ids():
		if not cards.has(id) and not powerups.owns(id):
			late = id
			break
	check(late != "", "(a locked card that isn't made yet: %s)" % late)
	if late != "":
		var card: PowerupCard = screen.call("card_of", late)
		check(card.locked and card.custom_minimum_size.x == (cards.values()[0] as PowerupCard).custom_minimum_size.x, "a card made late is locked and sized like the rest")
		var under := _words(screen.get("_footers")[late])
		check(under.contains(ProfileUi.grouped(PowerupLibrary.price(late))), "with its price under it (%s)" % under.strip_edges())

	# Scrolling to the end makes the cards there, and hides those far above.
	var made_first: String = grid.get_child(0).get_meta("id")
	var last: String = grid.get_child(total - 1).get_meta("id")
	check(not cards.has(last), "(the last card isn't made yet)")
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await frames(3)
	check(cards.has(last), "scrolling to the end makes the last card")
	check(cards.has(made_first) and not (cards[made_first] as Control).visible, "cards far above rest hidden")
	scroll.scroll_vertical = int(grid.position.y)  # The grid starts below the hand and the filters.
	await frames(3)
	check((cards[made_first] as Control).visible, "and show again on the way back")

	# Wherever the list is scrolled to, the cards actually in view are made and showing.
	var view_height := scroll.size.y
	var checked := 0
	for fraction: float in [0.15, 0.3, 0.5, 0.7, 0.9]:
		scroll.scroll_vertical = int(float(scroll.get_v_scroll_bar().max_value) * fraction)
		await frames(3)
		var in_view := 0
		var missing := 0
		for cell_node: Node in grid.get_children():
			var row := cell_node as Control
			var top := row.get_global_rect().position.y - scroll.get_global_rect().position.y
			if top + row.size.y > 0.0 and top < view_height:
				in_view += 1
				var id: String = row.get_meta("id")
				if not cards.has(id) or not (cards[id] as Control).visible:
					missing += 1
		checked += in_view
		check(in_view > 0 and missing == 0, "scrolled %d%% down: all %d cards in view are there (%d missing)" % [int(fraction * 100), in_view, missing])
	check(checked > 0, "(looked at %d cards in view)" % checked)
	var showing := cards.values().filter(func(card: PowerupCard) -> bool: return card.visible).size()
	check(showing < cards.size(), "and those away from the view rest hidden (%d showing of %d made)" % [showing, cards.size()])
	scroll.scroll_vertical = 0
	await frames(2)

	var selected: Array = screen.get("_selected")
	check(not selected.is_empty(), "(there's a hand)")
	var in_hand: String = selected[0]
	var held: PowerupCard = screen.call("card_of", in_hand)
	check(held.selected, "a card in your hand is marked, whenever it's made")

	# Filters and search show the right cards, and make them.
	var search: LineEdit = screen.get("_search")
	var name_part := PowerupLibrary.display_name(last).to_lower().split(" ")[0]
	search.text = name_part
	screen.call("_refresh")
	await frames(3)
	var shown := cells.values().filter(func(c: Control) -> bool: return c.visible)
	check(shown.size() < total and (cells[last] as Control).visible, "search filters the cells (%d for \"%s\")" % [shown.size(), name_part])
	check(cards.has(last) and (cards[last] as Control).visible, "and a match far down the list is there at once")
	search.text = ""
	screen.call("_refresh")
	screen.call("_cycle_sort")
	await frames(3)
	check(grid.get_child(0).get_child_count() > 0, "sorting makes the cards that come to the top")
	ui.show_screen("title")
	await frames(2)
	check(not screen.is_processing(), "and on a closed page nothing keeps working")


func _my_board() -> void:
	if not ApiManager.is_logged_in():
		ApiManager.token = "test-token"
		ApiManager.user = {"id": 1, "username": "Tester"}
	ui.show_screen("my_board", {"category": "chip"})
	await frames(3)
	var screen: Screen = ui.screen("my_board")
	var items: Control = screen.get("_items")
	var shown := items.get_child(0)
	check(is_instance_valid(shown), "(the locker has its list)")
	ui.show_screen("title")
	await frames(2)
	ui.show_screen("my_board", {"category": "chip"})
	await frames(2)
	check(items.get_child(0) == shown, "coming back with nothing changed keeps the list that's built")
	ui.show_screen("my_board", {"category": "board"})
	await frames(2)
	check(items.get_child(0) != shown, "another tab builds its own")
	var board_list := items.get_child(0)
	var worn: String = Loadout.items.get("board", "")
	Loadout.items["board"] = "__another_board__"
	ui.show_screen("title")
	await frames(2)
	ui.show_screen("my_board", {"category": "board"})
	await frames(2)
	check(not is_instance_valid(board_list) or items.get_child(0) != board_list, "wearing something else rebuilds it")
	Loadout.items["board"] = worn
	screen.set("_listed", [])
	ui.show_screen("title")
	await frames(2)

	# Scrolled: a rebuild comes back whole. At the top: a screenful first.
	var scroll: ScrollContainer = screen.get("_items_scroll")
	ui.show_screen("my_board", {"category": "chip"})
	await frames(2)
	ChunkedBuild.all_at_once = false
	var owned: Array = screen.call("_owned", "chip")
	check(int(screen.call("_first_tiles", owned.size())) == screen.FIRST_TILES, "at the top a rebuild starts with a screenful")
	scroll.scroll_vertical = 40
	if scroll.scroll_vertical > 0:
		check(int(screen.call("_first_tiles", owned.size())) == owned.size(), "scrolled, it comes back whole, so it doesn't jump")
	else:
		check(int(screen.call("_first_tiles", owned.size())) == screen.FIRST_TILES, "(too short to scroll here)")
	scroll.scroll_vertical = 0
	ChunkedBuild.all_at_once = true
	ui.show_screen("title")
	await frames(2)


func _shop() -> void:
	ui.show_screen("shop", {"category": "chip"})
	await frames(3)
	var screen: Screen = ui.screen("shop")
	if ui.current_name != "shop":
		check(false, "(the shop opens)")
		return
	var content: Control = screen.get("_content")
	ChunkedBuild.all_at_once = false
	screen.call("_switch", "chip")
	await frames(1)
	var columns: int = screen.get("_columns")
	var total := (screen.call("_shown_slugs", "chip") as Array).size()
	var grid := _grid_in(content)
	check(grid != null and grid.get_child_count() < total, "a long category starts with its first rows (%d of %d)" % [grid.get_child_count() if grid else 0, total])
	check(await wait_until(func() -> bool: return is_instance_valid(grid) and grid.get_child_count() == total, 15.0), "and fills in by itself")

	# The server's answer while scrolled: the page stays as long as it was.
	var page_scroll: ScrollContainer = screen.get("_scroll")
	await frames(2)
	page_scroll.scroll_vertical = 200
	await frames(1)
	var at := page_scroll.scroll_vertical
	check(at > 0, "(scrolled down)")
	screen.call("_on_shop_updated")
	var rebuilt := _grid_in(content)
	check(rebuilt != null and rebuilt != grid and rebuilt.get_child_count() == total, "the server's answer on a scrolled page rebuilds it whole")
	await frames(2)
	check(page_scroll.scroll_vertical == at, "so the scroll doesn't jump (%d)" % page_scroll.scroll_vertical)
	check(columns > 0, "(%d columns)" % columns)
	page_scroll.scroll_vertical = 0
	await frames(1)
	screen.call("_switch", str(screen.get("_category")))
	var fresh := _grid_in(content)
	check(fresh != null and fresh.get_child_count() < total, "at the top a rebuild starts with the first rows again")
	ChunkedBuild.all_at_once = true
	await frames(2)
	ui.show_screen("title")
	await frames(2)


func _grid_in(content: Control) -> GridContainer:
	for child: Node in content.get_children():
		if child is GridContainer and not child.is_queued_for_deletion():
			return child
	return null


func _words(node: Node) -> String:
	var out := ""
	for child: Node in node.find_children("*", "", true, false):
		if child is Label or child is Button:
			out += str(child.get("text")) + " "
		elif child is RichTextLabel:
			out += (child as RichTextLabel).get_parsed_text() + " "
	return out
