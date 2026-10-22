class_name AiLooks
extends RefCounted
## The practice AI's look: a whole themed set (a Featured Board) dressed up further, so playing the
## AI shows off the shop. It wears the set's pieces and effects; its entrance, finale, battle clip
## and move style come from the same theme where there are some (rarer ones for tougher AIs); its
## toppers are the set's own plus more from the theme along its rims; and it sets table decors from
## the theme beside its half. During a holiday it often wears that holiday's set. Its arena and board
## show when the player is still on the default ones (Game3D.refresh_cosmetics).
##
##     var look := AiLooks.pick(SalpakanAI.Difficulty.HARD)
##     AiLooks.set_name_of(look)   # "Galactic Frontier"

const TOPPERS := Vector2i(5, 7)  ## How many toppers it sets out (at least, at most).
const DECORS := Vector2i(4, 6)  ## How many table decors.
const EXTRAS := ["entrance", "finale", "clip", "move"]  ## Picked from the set's theme when it has some.
const HOLIDAY_CHANCE := 0.6  ## How often the AI wears the running holiday's set, when there is one.


## A complete loadout for the AI at `level` (SalpakanAI.Difficulty), with "look_name" set to the
## set's name. `rng` makes it repeatable (tests).
static func pick(level := 1, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var set_slug := _pick_set(rng)
	var theme := FeaturedBoards.theme_of(set_slug)
	var look := FeaturedBoards.look(set_slug)
	for category: String in EXTRAS:
		if category == "move" and FeaturedBoards.info(set_slug).has("move"):
			continue  # The set chose its own.
		var choice := _themed(category, theme, level, rng)
		if choice != "":
			look[category] = choice
	for category: String in Loadout.POOLS:  # A few kills and clips, so its knockouts vary.
		look[Loadout.POOLS[category]] = _mix(category, str(look.get(category, Loadout.DEFAULTS[category])), theme, rng)
	look["toppers"] = _toppers(look["toppers"]["slots"], theme, rng)
	look["decors"] = _decors(theme, rng)
	look["look_name"] = FeaturedBoards.name_of(set_slug)
	look["look_set"] = set_slug
	return look


## The set an AI look was built from, by name ("" if none).
static func set_name_of(look: Dictionary) -> String:
	return str(look.get("look_name", ""))


## A Featured Board: the running holiday's set most of the time while one is on, else any all-year set.
static func _pick_set(rng: RandomNumberGenerator) -> String:
	var holiday := _running_holiday()
	var all_year: Array = []
	var festive: Array = []
	for slug: String in FeaturedBoards.all():
		var season := FeaturedBoards.season_of(slug)
		if season == "":
			all_year.append(slug)
		elif season == holiday:
			festive.append(slug)
	if not festive.is_empty() and rng.randf() < HOLIDAY_CHANCE:
		return festive[rng.randi_range(0, festive.size() - 1)]
	return all_year[rng.randi_range(0, all_year.size() - 1)]


## The occasion the server says is running (its season), else one whose dates cover today.
static func _running_holiday() -> String:
	var season: Variant = ServerConfig.get_value("season")
	if season is Dictionary and str(season.get("slug", "")) != "":
		return str(season["slug"])
	for slug: String in Seasons.OCCASIONS:
		if Seasons.is_live(slug):
			return slug
	return ""


## An item of `category` from `theme` (rarer ones first for tougher AIs), or "" when it has none.
static func _themed(category: String, theme: String, level: int, rng: RandomNumberGenerator) -> String:
	var all := CosmeticCatalog.items(category)
	var themed: Array = all.keys().filter(func(slug: String) -> bool:
		return _theme_of(all[slug]) == theme and str(all[slug].get("season", "")) in ["", theme])
	if themed.is_empty():
		return ""
	if level >= 2:  # The General shows off: its theme's rarest.
		var best := 0
		for slug: String in themed:
			best = maxi(best, CosmeticCatalog.RARITY_ORDER.get(str(all[slug].get("rarity", "common")), 0))
		themed = themed.filter(func(slug: String) -> bool:
			return CosmeticCatalog.RARITY_ORDER.get(str(all[slug].get("rarity", "common")), 0) == best)
	return themed[rng.randi_range(0, themed.size() - 1)]


## `first` and up to two more of `category` from the theme (then any), for the AI to mix.
static func _mix(category: String, first: String, theme: String, rng: RandomNumberGenerator) -> Array:
	var all := CosmeticCatalog.items(category)
	var themed: Array = all.keys().filter(func(slug: String) -> bool:
		return slug != first and _theme_of(all[slug]) == theme and str(all[slug].get("season", "")) in ["", theme])
	_shuffle(themed, rng)
	var mix: Array = [first]
	mix.append_array(themed.slice(0, rng.randi_range(1, 2)))
	if mix.size() == 1:  # A theme without more: one other all-year one.
		var others: Array = all.keys().filter(func(slug: String) -> bool: return slug != first and str(all[slug].get("season", "")) == "")
		if not others.is_empty():
			mix.append(others[rng.randi_range(0, others.size() - 1)])
	return mix


static func _theme_of(item: Dictionary) -> String:
	return str(item.get("collection", item.get("season", "")))


## The set's toppers first, then more toys from its theme (and then any) up to a handful, each
## sanitized onto its own free place along the rims.
static func _toppers(own: Array, theme: String, rng: RandomNumberGenerator) -> Dictionary:
	var slugs: Array = own.map(func(slot: Dictionary) -> String: return str(slot["slug"]))
	var styles := ToppersLibrary.styles()
	var objects: Array = ToppersLibrary.object_slugs().filter(func(slug: String) -> bool:
		return not slugs.has(slug) and str(styles.get(slug, {}).get("season", "")) in ["", theme])
	var themed: Array = objects.filter(func(slug: String) -> bool: return _theme_of(styles.get(slug, {})) == theme)
	var others: Array = objects.filter(func(slug: String) -> bool: return not themed.has(slug))
	var want := rng.randi_range(TOPPERS.x, TOPPERS.y)
	for pool: Array in [themed, others]:
		_shuffle(pool, rng)
		while slugs.size() < want and not pool.is_empty():
			slugs.append(pool.pop_back())
	var slots: Array = slugs.map(func(slug: String) -> Dictionary: return {"kind": ToppersLibrary.kind_of(slug), "slug": slug})
	return ToppersLibrary.sanitize({"slots": slots})


## Table decors from the theme (then any all-year ones), each in the first free place.
static func _decors(theme: String, rng: RandomNumberGenerator) -> Dictionary:
	var all := DecorLibrary.STYLES
	var themed: Array = all.keys().filter(func(slug: String) -> bool: return _theme_of(all[slug]) == theme)
	var others: Array = all.keys().filter(func(slug: String) -> bool:
		return not themed.has(slug) and str(all[slug].get("season", "")) == "")
	var want := rng.randi_range(DECORS.x, mini(DECORS.y, DecorLibrary.MAX_ITEMS))
	var items: Array = []
	for pool: Array in [themed, others]:
		_shuffle(pool, rng)
		while items.size() < want and not pool.is_empty():
			var slug: String = pool.pop_back()
			var at := DecorLibrary.free_place(slug, items, [])
			if not at.is_empty():
				items.append({"slug": slug, "zone": at[0], "u": at[1], "v": at[2]})
	return {"items": items}


static func _shuffle(pool: Array, rng: RandomNumberGenerator) -> void:
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
