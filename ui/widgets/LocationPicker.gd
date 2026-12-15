class_name LocationPicker
extends PanelContainer
## Hometown wizard for the local leaderboards: country (every country, the Philippines first), then
## region, province and city/municipality from /api/locations, each with a search box. Other
## countries go country, region (state, province...) and city or town; a region with more towns
## than the list holds is searched on the server, and "My town isn't listed" lets the player type
## it. A player without a hometown starts at the countries; one with a hometown starts inside its
## country (Change country, or the country's chip, goes back). Saving calls Profile.set_location.
##
##     LocationPicker.open(ui, func() -> void: refresh())

const COUNTRIES := [
	["PH", "Philippines"], ["US", "United States"], ["CA", "Canada"], ["AE", "United Arab Emirates"],
	["SA", "Saudi Arabia"], ["QA", "Qatar"], ["KW", "Kuwait"], ["OM", "Oman"], ["BH", "Bahrain"],
	["SG", "Singapore"], ["MY", "Malaysia"], ["HK", "Hong Kong"], ["JP", "Japan"], ["KR", "South Korea"],
	["TW", "Taiwan"], ["CN", "China"], ["ID", "Indonesia"], ["TH", "Thailand"], ["VN", "Vietnam"],
	["IN", "India"], ["AU", "Australia"], ["NZ", "New Zealand"], ["GB", "United Kingdom"], ["IE", "Ireland"],
	["DE", "Germany"], ["IT", "Italy"], ["ES", "Spain"], ["FR", "France"], ["NL", "Netherlands"],
	["NO", "Norway"], ["SE", "Sweden"], ["CH", "Switzerland"], ["IL", "Israel"], ["BR", "Brazil"], ["MX", "Mexico"],
]
const PROMPTS := {
	"country": "Where are you from?",
	"region": "Pick your region",
	"province": "Pick your province",
	"city": "Pick your city or municipality",
	"abroad": "Type your city or town",
}
const PROMPTS_ABROAD := {"region": "Pick your state or region", "city": "Pick your city or town"}
const LIST_LIMIT := 150
const COUNTRY_LIMIT := 300  ## The countries all show (about 250), so none is only a search away.
const SERVER_LIST := 400  ## The most towns the server lists for a region abroad (the rest: search).

var ui: UIRoot
var on_saved := Callable()

var _step := "country"
var _picked := {}  # level -> {code, name}
var _options: Array = []
var _crumbs: HFlowContainer
var _prompt: Label
var _search: LineEdit
var _list: VBoxContainer
var _city_field: LineEdit
var _error: Label
var _save: Button
var _request := 0
var _not_listed: Button  # Abroad: type a town that isn't listed.
var _change_country: Button  # Back to every country (the country's chip does it too).
var _search_ticket := 0


static func open(root: UIRoot, saved := Callable()) -> void:
	var picker := LocationPicker.new()
	picker.ui = root
	picker.on_saved = saved
	ProfileUi.overlay(root, picker, 860.0 if AppTheme.short_screen(root) else 520.0)


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	# Landscape phones: the heading, steps and search on the left, the places and buttons on the
	# right, so the list keeps its height. Elsewhere one column. The list scrolls on its own
	# (AppTheme.dialog_body), so Cancel and Save always show.
	var short := AppTheme.short_screen(self)
	AppTheme.set_card_padding(self, short or UiScale.narrow(self))
	var columns := BoxContainer.new()
	columns.vertical = not short
	columns.add_theme_constant_override("separation", 18 if short else 10)
	add_child(columns)
	var box := AppTheme.vbox(8 if short else 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(box)
	var head := AppTheme.hbox(10)
	head.add_child(TileIcon.new("pin", Vector2(32, 32) if short else Vector2(38, 38)))
	head.add_child(ProfileUi.heading("Your hometown", 24 if short else 30))
	box.add_child(head)
	box.add_child(ProfileUi.wrap("Climb the local rankings: top of your town, your province and beyond.", 15 if short else 16, AppTheme.MUTED))
	_crumbs = HFlowContainer.new()
	_crumbs.add_theme_constant_override("h_separation", 6)
	_crumbs.add_theme_constant_override("v_separation", 6)
	box.add_child(_crumbs)
	_prompt = AppTheme.label("", "", 18 if short else 20)
	_prompt.add_theme_font_override("font", AppTheme.heading_font())
	box.add_child(_prompt)
	_search = AppTheme.field("Search...")
	_search.text_changed.connect(func(_text: String) -> void:
		_render_list()
		_search_server())
	box.add_child(_search)
	_not_listed = AppTheme.button("My town isn't listed", "Ghost", func() -> void: _go("abroad"), 42)
	_not_listed.add_theme_font_size_override("font_size", 16)
	box.add_child(_not_listed)
	_change_country = AppTheme.button("Change country", "Ghost", _back_to.bind("country"), 42)
	_change_country.add_theme_font_size_override("font_size", 16)
	box.add_child(_change_country)
	_city_field = AppTheme.field("City or town")
	_city_field.text_changed.connect(func(_text: String) -> void: _update_save())
	box.add_child(_city_field)

	var side := AppTheme.vbox(10)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(side)
	_list = AppTheme.vbox(6)
	side.add_child(AppTheme.dialog_body(_list, 230.0, INF if short else 300.0))

	_error = AppTheme.label("", "", 16, AppTheme.RED)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.visible = false
	side.add_child(_error)
	var footer := AppTheme.hbox(10)
	var cancel := AppTheme.button("Cancel", "Ghost", func() -> void: ui.close_dialog(), 50)
	_save = AppTheme.button("Save", "Success", _on_save, 50)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(cancel)
	footer.add_child(_save)
	side.add_child(footer)

	# Start from the current hometown when there is one; a new player picks their country first.
	var country := Profile.place("country")
	if not Profile.has_location() or country.is_empty():
		_go("country")
		return
	_picked["country"] = country
	if _abroad():
		var region := Profile.place("region")
		var city := Profile.place("city")
		if not region.is_empty():
			_picked["region"] = region
		if str(city.get("code", "")).begins_with("G"):  # A listed town: pick from its region again.
			_picked["city"] = city
			_go("city")
		elif not city.is_empty():
			_city_field.text = str(city.get("name", ""))
			_go("abroad")
		else:
			_go("region")
	else:
		_go("region")


func _abroad() -> bool:
	return str(_picked.get("country", {}).get("code", "PH")) != "PH"


func _go(step: String) -> void:
	_step = step
	_error.visible = false
	_search.text = ""
	_prompt.text = PROMPTS_ABROAD.get(step, PROMPTS[step]) if _abroad() else PROMPTS[step]
	_search.visible = step != "abroad"
	_city_field.visible = step == "abroad"
	_not_listed.visible = _abroad() and step in ["region", "city"]
	_change_country.visible = step != "country"
	_render_crumbs()
	_options = []
	_update_save()
	if step == "abroad":
		ProfileUi.clear(_list)
		var where := str(_picked["region"]["name"]) if _picked.has("region") else str(_picked["country"]["name"])
		_list.add_child(ProfileUi.note(Lang.t("Type your town in %s. Players who type the same town share its board.") % where))
		return
	ProfileUi.clear(_list)
	_list.add_child(ProfileUi.note("Loading..."))
	_request += 1
	var ticket := _request
	var parent := ""
	match step:
		"region":
			parent = str(_picked["country"]["code"])
		"province":
			parent = str(_picked["region"]["code"])
		"city":
			if _picked.has("province"):
				parent = str(_picked["province"]["code"])
			elif _picked.has("region"):
				parent = str(_picked["region"]["code"])
			else:
				parent = str(_picked["country"]["code"])  # A country without regions: its towns.
	var options := await Profile.locations(step, parent)
	if ticket != _request or not is_inside_tree():
		return
	if options.is_empty() and step == "country":
		for entry: Array in COUNTRIES:  # Offline, or an older server without the country list.
			options.append({"code": entry[0], "name": entry[1]})
	if options.is_empty() and step == "province":
		# Metro Manila has no provinces: its cities sit right under the region.
		_go("city")
		return
	if options.is_empty() and step == "region" and _abroad():
		_go("city")  # No regions listed here: straight to the towns.
		return
	if options.is_empty() and step == "city" and _abroad():
		_go("abroad")  # No towns listed: type it.
		return
	_options = options
	if options.is_empty():
		ProfileUi.clear(_list)
		_list.add_child(ProfileUi.note("Couldn't load places. Check your connection and try again."))
		return
	_render_list()


func _render_crumbs() -> void:
	ProfileUi.clear(_crumbs)
	for level: String in ["country", "region", "province", "city"]:
		if not _picked.has(level):
			continue
		var chip := ProfileUi.small_button(str(_picked[level]["name"]), "Secondary" if level == _step else "Ghost",
			_back_to.bind(level), 38)
		_crumbs.add_child(chip)


func _back_to(level: String) -> void:
	# Re-pick this level: keep it highlighted, forget everything below it.
	var order := ["country", "region", "province", "city"]
	for i in range(order.find(level) + 1, order.size()):
		_picked.erase(order[i])
	_go(level)


func _render_list() -> void:
	ProfileUi.clear(_list)
	var query := _search.text.strip_edges().to_lower()
	var shown := 0
	for option: Variant in _options:
		if not option is Dictionary:
			continue
		var label := str(option.get("name", ""))
		if query != "" and not label.to_lower().contains(query):
			continue
		var b := AppTheme.button(label, "Ghost", _pick.bind(option), 46)
		b.add_theme_font_size_override("font_size", 18)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # "Cordillera Administrative Re…"
		b.tooltip_text = label
		var chosen: Dictionary = _picked.get(_step, {})
		if chosen.get("code") == option.get("code"):
			b.theme_type_variation = "AccentButton"
		_list.add_child(b)
		shown += 1
		if shown >= (COUNTRY_LIMIT if _step == "country" else LIST_LIMIT):
			_list.add_child(ProfileUi.note("Keep typing to narrow the list...", 15))
			break
	if shown == 0:
		_list.add_child(ProfileUi.note(Lang.t("No match for \"%s\".") % _search.text))


func _pick(option: Dictionary) -> void:
	_picked[_step] = {"code": option.get("code"), "name": option.get("name")}
	match _step:
		"country":
			for level: String in ["region", "province", "city"]:
				_picked.erase(level)
			_go("region")
		"region":
			_picked.erase("province")
			_picked.erase("city")
			_go("city" if _abroad() else "province")
		"province":
			_picked.erase("city")
			_go("city")
		"city":
			_render_crumbs()
			_render_list()
			_update_save()


## Abroad, a region can have more towns than the list holds: a search past the list asks the server.
func _search_server() -> void:
	var query := _search.text.strip_edges()
	if _step != "city" or not _abroad() or query.length() < 2 or _options.size() < SERVER_LIST:
		return
	_search_ticket += 1
	var ticket := _search_ticket
	await get_tree().create_timer(0.35).timeout  # Typing: wait for a pause.
	if ticket != _search_ticket or not is_inside_tree():
		return
	var parent := str(_picked["region"]["code"]) if _picked.has("region") else str(_picked["country"]["code"])
	var found := await Profile.locations("city", parent, query)
	if ticket != _search_ticket or not is_inside_tree() or _step != "city":
		return
	var known := {}
	for option: Variant in _options:
		known[str((option as Dictionary).get("code", ""))] = true
	for option: Variant in found:
		if option is Dictionary and not known.has(str(option.get("code", ""))):
			_options.append({"code": option.get("code"), "name": option.get("name")})
	_render_list()


func _update_save() -> void:
	if _step == "abroad":
		_save.disabled = _city_field.text.strip_edges().length() < 2
	else:
		_save.disabled = not _picked.has("city")


func _on_save() -> void:
	var body := {"country": str(_picked["country"]["code"])}
	if _step == "abroad":
		body.merge({"region": _picked["region"]["code"] if _picked.has("region") else null, "province": null, "city": _city_field.text.strip_edges()})
	elif _abroad():
		body.merge({"region": _picked["region"]["code"] if _picked.has("region") else null, "province": null, "city": _picked["city"]["code"]})
	else:
		body["region"] = _picked["region"]["code"]
		body["province"] = _picked["province"]["code"] if _picked.has("province") else null
		body["city"] = _picked["city"]["code"]
	_save.disabled = true
	var res := await Profile.set_location(body)
	if not is_inside_tree():
		return
	if not res.ok:
		_error.text = res.error
		_error.visible = true
		_save.disabled = false
		return
	ui.close_dialog()
	ui.toast("Hometown saved! You're on the local boards now.", AppTheme.MINT)
	if on_saved.is_valid():
		on_saved.call()
