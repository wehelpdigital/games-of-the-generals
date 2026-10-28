extends SmokeTestBase
## World Cultures (WorldCultures): every country is a shop theme on the World Cultures shelf with
## all its parts: an interface theme in Settings' World group (its fonts shipped with their OFL
## licence and source, and small), an arena that WorldArenas builds, a board, territory, chips,
## toppers, decors, an ambience, a taunt and a finale of its own (10 to 16 items, every one complete
## in the catalogue and priced), and a Featured Board that wears the country's look. Its toys build,
## its patterns draw, and no item name or description uses a word on the family's banned list.
##   godot --headless --path . res://tests/WorldCulturesTest.tscn

const MAX_FONT_BYTES := 160 * 1024
## Words no World Cultures item may use: brands, a landmark's name, the old game's name.
const BANNED := ["game of the generals", "petronas", "christ the redeemer", "kremlin", "taj mahal", "borobudur", "fuji",
	"fifa", "cbf", "nike", "adidas", "hassan ii", "kilimanjaro", "table mountain", "lalibela", "burj", "mosque", "minaret",
	"kente", "ndebele", "maasai", "zulu", "himba", "tuareg", "springbok"]


func _ready() -> void:
	var game: Game3D = load("res://scenes/game/Game3D.tscn").instantiate()
	add_child(game)
	await frames(5)
	check(Collections.WORLD == WorldCultures.ORDER and WorldCultures.ORDER.size() == WorldCultures.COUNTRIES.size(),
		"the World Cultures shelf lists every country (%d)" % WorldCultures.ORDER.size())
	var world_group: Array = []
	for group: Dictionary in UiThemes.GROUPS:
		if group["key"] == "world":
			world_group = group["themes"]
	check(world_group == WorldCultures.ui_themes(), "Settings' World group holds the countries' interface themes, in shelf order")
	for country: String in WorldCultures.ORDER:
		_check_country(country)
	_check_unique_names()
	await _check_builds(game)
	for pattern: String in WorldPatterns.all():
		var tex := LookPatterns.texture(pattern, Color("f0e8d8"), [Color("d8402e"), Color("2f6bd8"), Color("e8b43a"), Color("27a86a"), Color("8a4ad6")])
		check(tex != null and tex.get_width() > 0, "pattern %s draws" % pattern)
	finish()


## Every World Cultures item has a name no other item in the shop uses (two "Koi Pond"s or a chip set
## and a theme that share a name read as one thing on the shelf).
func _check_unique_names() -> void:
	var owners := {}
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category: String = entry["key"]
		for slug: String in CosmeticCatalog.slugs(category):
			var name := str(CosmeticCatalog.info(category, slug).get("name", ""))
			if name != "":
				owners[name] = owners.get(name, []) + ["%s/%s" % [category, slug]]
	var clashes: Array = []
	for country: String in WorldCultures.ORDER:
		for pair: Array in Collections.items(country):
			var name := str(CosmeticCatalog.info(pair[0], pair[1]).get("name", ""))
			if (owners.get(name, []) as Array).size() > 1:
				clashes.append("%s %s" % [name, owners[name]])
	check(clashes.is_empty(), "every World Cultures item has a name of its own %s" % [clashes])


func _check_country(country: String) -> void:
	var info: Dictionary = WorldCultures.COUNTRIES[country]
	check(Collections.LIST.has(country) and Collections.name_of(country) != "" and Collections.blurb_of(country) != "",
		"%s: a shop theme with a name and blurb (%s)" % [country, Collections.name_of(country)])
	check(country in Collections.listed(), "%s: on the shelf (it has items)" % country)
	var mine := Collections.items(country)
	var by_category := {}
	for pair: Array in mine:
		by_category[pair[0]] = by_category.get(pair[0], 0) + 1
	var missing := WorldCultures.REQUIRED.filter(func(c: String) -> bool: return not by_category.has(c))
	check(missing.is_empty(), "%s: an item in every required category %s" % [country, missing])
	check(mine.size() >= 10 and mine.size() <= 16, "%s: %d items (10 to 16)" % [country, mine.size()])
	var broken: Array = []
	for pair: Array in mine:
		var item := CosmeticCatalog.info(pair[0], pair[1])
		var text := ("%s %s" % [item.get("name", ""), item.get("desc", "")]).to_lower()
		if str(item.get("name", "")) == "" or str(item.get("desc", "")) == "" or not (item.get("swatch") is Array):
			broken.append("%s/%s incomplete" % pair)
		if not str(item.get("rarity", "")) in CosmeticCatalog.RARITY_ORDER:
			broken.append("%s/%s rarity" % pair)
		var cents := CosmeticCatalog.price_cents(pair[0], pair[1])
		if cents < CosmeticCatalog.MIN_CENTS or cents > CosmeticCatalog.MAX_CENTS:
			broken.append("%s/%s price %d" % [pair[0], pair[1], cents])
		for word: String in BANNED:
			if text.contains(word):
				broken.append("%s/%s says %s" % [pair[0], pair[1], word])
	check(broken.is_empty(), "%s: every item is complete, priced $1-$5 and uses no banned word %s" % [country, broken])
	# The interface theme and its fonts.
	var theme_id := str(info["ui_theme"])
	check(UiThemes.has(theme_id) and CosmeticCatalog.collection_of("ui_theme", theme_id) == country,
		"%s: interface theme %s is in the collection" % [country, theme_id])
	var fonts: Dictionary = UiThemes.get_spec(theme_id).get("fonts", {})
	var own_font := false
	for role: String in fonts:
		var path := str(fonts[role]["path"])
		if not path.begins_with(UiThemes.FONTS):
			continue
		var folder := path.get_base_dir()
		var size := FileAccess.get_file_as_bytes(path).size()
		check(FileAccess.file_exists(folder + "/OFL.txt") and FileAccess.file_exists(folder + "/SOURCE.txt") and size > 0,
			"%s: %s font %s ships its licence and source (%d KB)" % [country, role, path.get_file(), size / 1024])
		if role == "display":  # The country's own face: kept small for the web download.
			own_font = true
			check(size <= MAX_FONT_BYTES, "%s: its display font is small (%d KB)" % [country, size / 1024])
	check(own_font, "%s: the theme has its own display font" % country)
	# The arena and the Featured Board.
	var arena := str(info["arena"])
	check(ArenaLibrary.ARENAS.has(arena) and WorldArenas.has(arena) and CosmeticCatalog.collection_of("arena", arena) == country,
		"%s: arena %s is built by WorldArenas" % [country, arena])
	var featured := str(info["featured"])
	check(FeaturedBoards.exists(featured) and FeaturedBoards.theme_of(featured) == country, "%s: Featured Board %s" % [country, featured])
	var look := FeaturedBoards.look(featured)
	var unknown: Array = []
	for category: String in look:
		if category == "toppers":
			for slot: Dictionary in (look[category] as Dictionary).get("slots", []):
				if not ToppersLibrary.exists(str(slot["slug"])):
					unknown.append(slot["slug"])
		elif CosmeticCatalog.info(category, str(look[category])).is_empty() and str(look[category]) != Loadout.DEFAULTS.get(category, ""):
			unknown.append("%s/%s" % [category, look[category]])
	check(unknown.is_empty(), "%s: the Featured Board wears only real items %s" % [country, unknown])
	var own := FeaturedBoards.items(featured).filter(func(pair: Array) -> bool: return CosmeticCatalog.collection_of(pair[0], pair[1]) == country)
	check(own.size() >= 6, "%s: the Featured Board wears %d of the country's own items" % [country, own.size()])


## Every country's toppers and decors build; its arena builds props and keeps clear of the board.
func _check_builds(game: Game3D) -> void:
	var arena: Arena3D = game.get_node("Arena3D")
	for country: String in WorldCultures.ORDER:
		for pair: Array in Collections.items(country):
			if pair[0] == "topper":
				# A recipe that WorldProps cannot find falls back to the stock cactus, which still builds.
				check(WorldProps.has_topper(pair[1]), "%s: topper %s has its own recipe" % [country, pair[1]])
				var node := ToppersLibrary.create(pair[1])
				check(node != null and node.find_children("*", "MeshInstance3D", true, false).size() > 0, "%s: topper %s builds" % [country, pair[1]])
				node.free()
			elif pair[0] == "decor":
				check(WorldProps.has_decor(pair[1]), "%s: decor %s has its own recipe" % [country, pair[1]])
				var node := DecorLibrary.create(pair[1])
				check(node != null and node.find_children("*", "MeshInstance3D", true, false).size() > 0, "%s: decor %s builds" % [country, pair[1]])
				node.free()
		var slug := str(WorldCultures.COUNTRIES[country]["arena"])
		arena.set_arena(slug)
		await frames(1)
		var meshes := arena.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return not m.mesh is PlaneMesh)
		check(meshes.size() >= 2, "%s: arena %s builds its world (%d meshes)" % [country, slug, meshes.size()])
	arena.set_arena("classic")
