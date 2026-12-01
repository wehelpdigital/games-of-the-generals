extends SmokeTestBase
## The hometown picker (LocationPicker) with Profile.mock answering: a player without a hometown
## starts at the countries (every one, the Philippines first); the Philippines goes region, province,
## town; the United States goes state, then town (biggest first), a search past the listed towns asks
## the server, "My town isn't listed" saves a typed town under the state; a country without regions
## goes straight to its towns; a player with a hometown starts inside its country, with a Change
## country button.
##   godot --headless --path . --audio-driver Dummy res://tests/LocationPickerTest.tscn

const EXTRA_COUNTRIES := 250  ## Made-up countries after the real ones: a list as long as the world's.

var asked: Array = []  # The /api/locations queries.
var saved: Array = []  # The bodies saved.
var _profile_backup: Dictionary


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"
	await boot()
	var ui: UIRoot = main.get_node("UI")
	_profile_backup = Profile.data.duplicate(true)
	Profile.data = {}
	Profile.mock = _mock

	# No hometown yet: every country, the Philippines first.
	var picker := await _open(ui)
	var countries := _labels(picker)
	check(_prompt(picker) == "Where are you from?" and countries.size() == 3 + EXTRA_COUNTRIES and countries[0] == "Philippines",
		"a new player picks their country first: all %d, the Philippines on top (%s...)" % [countries.size(), ", ".join(countries.slice(0, 3))])
	check(not picker.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return (l as Label).text.begins_with("Keep typing")),
		"every country shows, none only a search away")
	await _tap(picker, "Philippines")
	check(_prompt(picker) == "Pick your region", "the Philippines: its regions")
	await _tap(picker, "Ilocos Region (Region I)")
	check(_prompt(picker) == "Pick your province", "then its provinces")
	await _tap(picker, "Pangasinan")
	await _tap(picker, "Alcala")
	(picker.get("_save") as Button).pressed.emit()
	await frames(3)
	check(saved.back() == {"country": "PH", "region": "R01", "province": "P0155", "city": "C015501"}, "a Philippine town saves as before (%s)" % [saved.back()])

	# The United States: state, then town.
	picker = await _open(ui)
	await _tap(picker, "United States")
	check(_prompt(picker) == "Pick your state or region" and _asked_for("level=region&parent=US"), "abroad: the country's states or regions")
	check((picker.get("_not_listed") as Button).visible, "with a way to type a town that isn't listed")
	await _tap(picker, "California")
	check(_prompt(picker) == "Pick your city or town" and _asked_for("level=city&parent=US-CA"), "then the state's towns")
	check(_labels(picker).slice(0, 2) == ["Los Angeles", "San Diego"], "biggest first")
	(picker.get("_search") as LineEdit).text = "malibu"
	(picker.get("_search") as LineEdit).text_changed.emit("malibu")
	await get_tree().create_timer(0.6).timeout
	check(_asked_for("level=city&parent=US-CA&q=malibu"), "a search past the listed towns asks the server")
	await _tap(picker, "Malibu")
	(picker.get("_save") as Button).pressed.emit()
	await frames(3)
	check(saved.back() == {"country": "US", "region": "US-CA", "province": null, "city": "G5370164"}, "a listed town saves with its state (%s)" % [saved.back()])

	picker = await _open(ui)
	await _tap(picker, "United States")
	await _tap(picker, "California")
	(picker.get("_not_listed") as Button).pressed.emit()
	await frames(2)
	check(_prompt(picker) == "Type your city or town" and (picker.get("_city_field") as LineEdit).visible, "a town that isn't listed is typed")
	(picker.get("_city_field") as LineEdit).text = "Smallville"
	(picker.get("_city_field") as LineEdit).text_changed.emit("Smallville")
	(picker.get("_save") as Button).pressed.emit()
	await frames(3)
	check(saved.back() == {"country": "US", "region": "US-CA", "province": null, "city": "Smallville"}, "under the picked state (%s)" % [saved.back()])

	# A country without regions in the data: straight to its towns.
	picker = await _open(ui)
	await _tap(picker, "Monaco")
	check(_prompt(picker) == "Pick your city or town" and _asked_for("level=city&parent=MC"), "a country without regions lists its towns")

	# A player with a hometown: inside its country, which Change country (or its chip) changes.
	Profile.data = {"country": {"code": "PH", "name": "Philippines"}, "region": {"code": "R01", "name": "Ilocos Region (Region I)"},
		"province": {"code": "P0155", "name": "Pangasinan"}, "city": {"code": "C015501", "name": "Alcala"}}
	picker = await _open(ui)
	var chips := (picker.get("_crumbs") as Node).find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
	check(_prompt(picker) == "Pick your region" and chips == ["Philippines"], "a player with a hometown starts in its country (%s, %s)" % [_prompt(picker), chips])
	var change := picker.get("_change_country") as Button
	check(change.visible, "with a Change country button")
	change.pressed.emit()
	await frames(3)
	check(_prompt(picker) == "Where are you from?" and _labels(picker).size() == 3 + EXTRA_COUNTRIES and not change.visible,
		"which goes back to every country")
	ui.close_dialog()

	# The rankings: a hometown abroad has no province, so no Province tab; a Philippine one keeps it.
	Profile.data = {"country": {"code": "US", "name": "United States"}, "region": {"code": "US-CA", "name": "California"},
		"city": {"code": "G5370164", "name": "Malibu"}}
	ui.show_screen("leaderboard", {"tab": "province"})
	await frames(3)
	var board := ui.screen("leaderboard")
	var tabs: Dictionary = board.get("_tabs")
	check(not (tabs["province"] as Control).visible and board.get("_tab") != "province", "the rankings have no Province tab for a hometown abroad")
	Profile.data = {"country": {"code": "PH", "name": "Philippines"}, "province": {"code": "P0155", "name": "Pangasinan"},
		"city": {"code": "C015501", "name": "Alcala"}}
	ui.show_screen("leaderboard", {"tab": "province"})
	await frames(3)
	check((tabs["province"] as Control).visible and board.get("_tab") == "province", "and keep it for a Philippine one")
	ui.show_screen("title")
	await frames(2)
	Profile.data = {}

	ui.close_dialog()
	Profile.mock = Callable()
	Profile.data = _profile_backup
	finish()


func _mock(method: int, path: String, body: Variant) -> Dictionary:
	if path.begins_with("/api/locations"):
		var query := path.get_slice("?", 1)
		asked.append(query)
		return _ok({"data": _places(query)})
	if path == "/api/profile" and method == HTTPClient.METHOD_PUT:
		saved.append(body)
		var country := {"code": str((body as Dictionary)["country"]), "name": "Somewhere"}
		return _ok({"profile": {"country": country}})
	return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}


func _places(query: String) -> Array:
	match query:
		"level=country":
			var countries := [{"code": "PH", "name": "Philippines"}, {"code": "MC", "name": "Monaco"}, {"code": "US", "name": "United States"}]
			for i in EXTRA_COUNTRIES:
				countries.append({"code": "X%03d" % i, "name": "Zland %d" % i})
			return countries
		"level=region&parent=PH":
			return [{"code": "R01", "name": "Ilocos Region (Region I)"}]
		"level=province&parent=R01":
			return [{"code": "P0155", "name": "Pangasinan"}]
		"level=city&parent=P0155":
			return [{"code": "C015501", "name": "Alcala"}]
		"level=region&parent=US":
			return [{"code": "US-CA", "name": "California"}, {"code": "US-TX", "name": "Texas"}]
		"level=city&parent=US-CA":
			var towns := [{"code": "G5368361", "name": "Los Angeles"}, {"code": "G5391811", "name": "San Diego"}]
			for i in 398:  # A full list: the rest of the state's towns are a search away.
				towns.append({"code": "G9%06d" % i, "name": "Town %d" % i})
			return towns
		"level=city&parent=US-CA&q=malibu":
			return [{"code": "G5370164", "name": "Malibu", "parent": {"code": "US-CA", "name": "California"}}]
		"level=region&parent=MC":
			return []
		"level=city&parent=MC":
			return [{"code": "G2993458", "name": "Monaco"}]
	return []


func _ok(data: Dictionary) -> Dictionary:
	return {"ok": true, "status": 200, "data": data, "error": ""}


func _open(ui: UIRoot) -> LocationPicker:
	ui.close_dialog()
	await frames(2)
	LocationPicker.open(ui)
	await frames(4)
	for node: Node in ui.find_children("*", "PanelContainer", true, false):
		if node is LocationPicker and not node.is_queued_for_deletion():
			return node
	return null


func _prompt(picker: LocationPicker) -> String:
	return (picker.get("_prompt") as Label).text


func _labels(picker: LocationPicker) -> Array:
	return (picker.get("_list") as Node).find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)


func _tap(picker: LocationPicker, label: String) -> void:
	await frames(2)
	for b: Node in (picker.get("_list") as Node).find_children("*", "Button", true, false):
		if (b as Button).text == label:
			(b as Button).pressed.emit()
			await frames(3)
			return
	check(false, "\"%s\" is in the list (%s)" % [label, ", ".join(_labels(picker).slice(0, 8))])


func _back_to(picker: LocationPicker, level: String) -> void:
	picker.call("_back_to", level)
	await frames(3)


func _asked_for(query: String) -> bool:
	return asked.has(query)
