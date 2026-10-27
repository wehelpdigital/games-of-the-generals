extends SmokeTestBase
## The hometown picker (LocationPicker) with Profile.mock answering: the Philippines still goes region,
## province, town; the United States goes state, then town (biggest first), a search past the listed
## towns asks the server, "My town isn't listed" saves a typed town under the state; a country without
## regions goes straight to its towns.
##   godot --headless --path . --audio-driver Dummy res://tests/LocationPickerTest.tscn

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

	# The Philippines, unchanged.
	var picker := await _open(ui)
	check(_prompt(picker) == "Pick your region", "the Philippines first: its regions")
	await _tap(picker, "Ilocos Region (Region I)")
	check(_prompt(picker) == "Pick your province", "then its provinces")
	await _tap(picker, "Pangasinan")
	await _tap(picker, "Alcala")
	(picker.get("_save") as Button).pressed.emit()
	await frames(3)
	check(saved.back() == {"country": "PH", "region": "R01", "province": "P0155", "city": "C015501"}, "a Philippine town saves as before (%s)" % [saved.back()])

	# The United States: state, then town.
	picker = await _open(ui)
	await _back_to(picker, "country")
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
	await _back_to(picker, "region")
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
	await _back_to(picker, "country")
	await _tap(picker, "Monaco")
	check(_prompt(picker) == "Pick your city or town" and _asked_for("level=city&parent=MC"), "a country without regions lists its towns")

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
			return [{"code": "PH", "name": "Philippines"}, {"code": "MC", "name": "Monaco"}, {"code": "US", "name": "United States"}]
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
