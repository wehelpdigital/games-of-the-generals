extends "res://tests/EconomyShots.gd"
## The home on a landscape phone: the top bar holds the name (off the photo's ring), the XP bar in
## the room after it, and the shortcuts and the cards as icons (inviting friends, Boot Camp; levels,
## awards and missions are in the profile, the photo's badge counting missions' rewards waiting),
## each card opening a copy of itself in a dialog with an X; the season's offer with a square film
## of its collection beside its badge, above play on the left, filling the column to the bottom;
## the Shop Spotlight level with them on the right, its button whole; red badges whole past
## their icons' corners. Play buttons tuck their line under the title as far as their letters allow.
## No server needed:
##   godot --headless --path . --audio-driver Dummy res://tests/PhoneHomeTest.tscn -- --device=phone_landscape --size=844x390

const CARDS := ["Invite", "Boot Camp"]


func _ready() -> void:
	Social.auto_connect = false
	await boot()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var wh := arg.trim_prefix("--size=").split("x")
			get_window().size = Vector2i(int(wh[0]), int(wh[1]))
			await frames(5)
	if not UiScale.is_phone():
		check(false, "run with -- --device=phone_landscape --size=844x390 (UiScale is %s)" % UiScale.kind)
		finish()
		return
	var ui: UIRoot = main.get_node("UI")
	ApiManager.base_url = "http://127.0.0.1:9"
	_fake_pictures()
	_profile = _fake_profile()
	Profile.mock = _mock
	Profile.tiers = _fake_tiers()
	Economy.mock = _economy
	_missions = _fake_missions()
	ServerConfig.values["dashboard_theme"] = "classic"
	ServerConfig.values["maintenance_message"] = ""
	ServerConfig.values["season"] = {"slug": "christmas", "name": "Christmas", "ends_at": _iso_in_days(9)}
	ApiManager.token = "fake-token"
	ApiManager.user = {"id": ME, "username": "KapitanTikbalang", "credits": 4850}
	Profile._set_data(_profile.duplicate(true), true)
	Social.global_messages.clear()
	for i in 6:
		Social.global_messages.append({"id": 700 + i, "kind": "text", "created_at": "",
			"user": {"id": 20 + i, "username": NAMES[i], "rank_tier": i}, "body": "GG everyone!"})

	ui.show_screen("dashboard")
	await frames(4)
	ui.close_dialog()  # The daily calendar opens by itself.
	await Economy.refresh_missions()
	await frames(4)
	var home: Screen = ui.screen("dashboard")
	var view := get_viewport().get_visible_rect()

	# The top bar: the name off the photo, the XP bar after it.
	var header := home.get("_header") as Control
	var xp := home.get("_xp_bar") as Control
	var names := home.get("_names") as Control
	var photo := home.get("_avatar_button") as Control
	check(names.get_global_rect().position.x - photo.get_global_rect().end.x >= 8.0, "the name keeps clear of the photo (%d px)" % (names.get_global_rect().position.x - photo.get_global_rect().end.x))
	check(xp.is_visible_in_tree() and xp.get_global_rect().position.x > names.get_global_rect().end.x and xp.size.x >= 64.0,
		"the XP bar fills the room after the name (%d px)" % xp.size.x)

	# The top bar: the shortcuts, then the cards, as icons.
	var menu := home.get("_menu") as HBoxContainer
	check(menu.is_visible_in_tree() and header.is_ancestor_of(menu), "the shortcut icons are in the top bar")
	var icons := {}
	for icon: Node in menu.get_children():
		icons[(icon as Control).tooltip_text] = icon
	for name_text: String in ["My Board", "Shop", "Powerups", "Rankings", "Friends", "Guild"] + CARDS:
		check(icons.has(name_text), "the top bar has %s" % name_text)
	for name_text: String in ["Next Level", "Awards", "Missions"]:
		check(not icons.has(name_text), "%s is in the profile, not the top bar" % name_text)
	check((icons["Shop"] as Control).size.y >= 46.0, "the icons are big enough to hit (%d px)" % (icons["Shop"] as Control).size.y)
	check(not icons.has("Season"), "the season's offer is on the home, not an icon")
	check(header.get_global_rect().end.x <= view.end.x + 1.0, "the top bar fits the screen (ends at %d of %d)" % [header.get_global_rect().end.x, view.size.x])
	for part: String in ["_guild_button", "_share_button"]:
		check(not (home.get(part) as Control).is_visible_in_tree(), "%s makes way for its icon" % part.trim_prefix("_").replace("_", " "))
	var badge := home.get("_missions_badge") as UnreadBadge
	check(badge != null and badge.count == _claimable() and (home.get("_avatar_button") as Control).is_ancestor_of(badge),
		"the photo's badge counts missions' rewards waiting (%d)" % _claimable())

	# Red badges stand out past their icons' corners: nothing around them cuts them off.
	(home.get("_reward_badge") as UnreadBadge).set_count(1)
	(home.get("_bell_badge") as UnreadBadge).set_count(3)
	if home.get("_friends_badge"):
		(home.get("_friends_badge") as UnreadBadge).set_count(2)
	await frames(2)
	for node: Node in home.find_children("*", "UnreadBadge", true, false):
		var b := node as UnreadBadge
		if not b.is_visible_in_tree():
			continue
		var clipper := _clipping(b)
		check(clipper == null, "the badge on %s isn't cut off%s" % [b.get_parent().tooltip_text,
			"" if clipper == null else " (by %s)" % clipper.get_path()])
	for card: String in ["_tiles_card", "_main_box"]:
		check(not (home.get(card) as Control).is_visible_in_tree(), "%s is icons instead" % card.trim_prefix("_").replace("_", " "))

	# The season's offer above play on the left, the chat level with it.
	var play := home.get("_play_card") as Control
	var season := home.get("_season_card") as Control
	check(season.is_visible_in_tree() and season.get_global_rect().end.y <= play.get_global_rect().position.y,
		"the season's offer is above play")
	check(season.get_global_rect().position.y >= header.get_global_rect().end.y, "under the top bar")
	var reel := season.get("_reel") as SeasonReel
	check(reel.is_visible_in_tree() and reel.size.y >= home.get("PEEK_MIN") and absf(reel.size.x - reel.size.y) <= 1.0,
		"with a film of its collection, a square (%dx%d)" % [reel.size.x, reel.size.y])
	var offer_badge := season.get("_badge") as Control
	check(reel.get_global_rect().position.x > offer_badge.get_global_rect().end.x and reel.get_global_rect().position.x - offer_badge.get_global_rect().end.x <= 24.0,
		"beside the offer's badge")
	var first := str((reel.get("_caption") as Label).text)
	await get_tree().create_timer(SeasonReel.HOLD + 0.5).timeout
	check(str((reel.get("_caption") as Label).text) != first and first != "", "which moves on to the next item (%s, then %s)" % [first, (reel.get("_caption") as Label).text])
	var column := (home.get("_left_list") as Control).get_parent() as Control
	check(absf(play.get_global_rect().end.y - column.get_global_rect().end.y) <= 8.0,
		"play reaches the column's bottom: no gap (%d of %d)" % [play.get_global_rect().end.y, column.get_global_rect().end.y])
	# The Shop Spotlight (the global chat is off for now) level with them on the right.
	var spotlight := _find(home, "ShopSpotlightPanel")
	check(spotlight != null and absf(spotlight.get_global_rect().position.y - season.get_global_rect().position.y) <= 1.0,
		"the Shop Spotlight starts level with it (%d, %d)" % [spotlight.get_global_rect().position.y if spotlight else -1, season.get_global_rect().position.y])
	if spotlight:
		var screen_rect := get_viewport().get_visible_rect()
		var stage := spotlight.get("_stage") as Control
		var go := spotlight.get("_go") as Control
		check(absf(spotlight.get_global_rect().end.y - column.get_global_rect().end.y) <= 8.0,
			"and reaches the column's bottom (%d of %d)" % [spotlight.get_global_rect().end.y, column.get_global_rect().end.y])
		check(stage.size.y >= ShopSpotlightPanel.STAGE_MIN, "its picture has room (%dx%d)" % [stage.size.x, stage.size.y])
		check(go.is_visible_in_tree() and screen_rect.encloses(go.get_global_rect()) and spotlight.get_global_rect().encloses(go.get_global_rect()),
			"its button is whole on the screen")

	# Play buttons: the line under the title tucks up where no tail is over it.
	for button: Control in play.find_children("*", "Button", true, false):
		var labels := button.find_children("*", "Label", true, false)
		if labels.size() == 2 and (labels[0] as Label).text == "Ranked Match":
			var gap := (labels[1] as Label).get_global_rect().position.y - (labels[0] as Label).get_global_rect().end.y
			check(gap < 0.0, "Ranked Match's line tucks under its title (%d px)" % gap)

	# Each card opens a copy of itself in a dialog, and Close closes it. (The bar's icons are made
	# again when the server's settings come in, ServerConfig.changed: look them up afresh.)
	icons.clear()
	for icon: Node in menu.get_children():
		if not icon.is_queued_for_deletion():
			icons[(icon as Control).tooltip_text] = icon
	var scripts := {"Invite": "SharePanel", "Boot Camp": "BootCampCard"}
	for card: String in CARDS:
		(icons[card] as Button).pressed.emit()
		await frames(3)
		var overlay := ui.get("_overlay") as Control
		var shown := _find(overlay, scripts[card])
		check(shown != null and shown.is_visible_in_tree(), "%s opens in a dialog" % card)
		var close := _x_in(overlay)
		check(close != null and shown.get_global_rect().has_point(close.get_global_rect().get_center()), "with an X in its own top row")
		if close:
			close.pressed.emit()
		await frames(3)
		check(overlay.get_child_count() == 0 or overlay.get_children().all(func(c: Node) -> bool: return c.is_queued_for_deletion()), "which closes it")

	# A phone browser's toolbar coming in takes about 50 px off the screen: the home settles. (At
	# 667x375 the offer's film turned off and on every frame until the game crashed.)
	var offer := season as SeasonOfferCard
	var window := get_window().size
	get_window().size = window - Vector2i(0, 50)
	await frames(6)
	var flips := 0
	var had := offer.has_film()
	for i in 30:
		await frames(1)
		if offer.has_film() != had:
			flips += 1
			had = not had
	check(flips == 0, "a browser toolbar takes 50 px (%dx%d): the home settles (the film changed %d times)" % [window.x, window.y - 50, flips])
	get_window().size = window
	await frames(6)
	ApiManager.token = ""
	ApiManager.user = {}
	ServerConfig.values["season"] = null
	finish()


func _claimable() -> int:
	var count := 0
	for period: String in ["daily", "weekly"]:
		for m: Dictionary in (Economy.missions.get(period, {}) as Dictionary).get("missions", []):
			if m.get("completed", false) and not m.get("claimed", false):
				count += 1
	return count


## The first clipping ancestor that cuts into the control's rect, or null.
func _clipping(c: Control) -> Control:
	var rect := c.get_global_rect()
	var node := c.get_parent()
	while node is Control:
		var parent := node as Control
		if parent.clip_contents and not parent.get_global_rect().grow(0.5).encloses(rect):
			return parent
		node = node.get_parent()
	return null


func _find(root: Node, script_name: String) -> Control:
	for node: Node in root.find_children("*", "", true, false):
		var script := node.get_script() as Script
		if script and script.resource_path.get_file().get_basename() == script_name:
			return node
	return null


func _x_in(root: Node) -> Button:
	for node: Node in root.find_children("*", "Button", true, false):
		if node.get_meta("back_button", false) and (node as Button).is_visible_in_tree():
			return node
	return null


func _button(root: Node, text: String) -> Button:
	for node: Node in root.find_children("*", "Button", true, false):
		if (node as Button).text == text:
			return node
	return null
