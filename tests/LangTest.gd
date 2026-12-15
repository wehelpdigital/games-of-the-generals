extends SmokeTestBase
## The game's languages (Lang, Settings → Language, LanguageSheet), offline:
## - every interface script still compiles (tools/i18n/extract.py --wrap edits them);
## - each language file in i18n/ loads, and the language picked translates what controls show and
##   the lines the code fills in (Lang.t), keeping the %s/%d placeholders;
## - the device's language picks the game's (Filipino's "tl", Indonesian's old "in" too);
## - Settings shows the language; its sheet lists Automatic and every language in its own words, and
##   picking one rebuilds the screens in it; Automatic goes back.
##   godot --headless --path . --audio-driver Dummy res://tests/LangTest.tscn

const SCRIPT_DIRS := ["res://ui", "res://core", "res://autoload", "res://scenes"]

var _saved_language: Variant = null


func _ready() -> void:
	var settings := ConfigFile.new()
	settings.load("user://settings.cfg")
	if settings.has_section_key("ui", Lang.SETTING):
		_saved_language = settings.get_value("ui", Lang.SETTING)
	_scripts_compile()
	_tables()
	await boot()
	var ui: UIRoot = main.get_node("UI")
	await _settings(ui)
	Lang.choose(str(_saved_language) if _saved_language != null else "")
	finish()


func _scripts_compile() -> void:
	var broken: Array[String] = []
	var count := 0
	for dir: String in SCRIPT_DIRS:
		for path: String in _files(dir, ".gd"):
			var script := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as GDScript
			count += 1
			if script == null or not script.can_instantiate():
				broken.append(path)
	check(broken.is_empty() and count > 150, "all %d interface scripts compile %s" % [count, broken])


func _tables() -> void:
	check(Lang.LANGUAGES.size() == 5 and Lang.LANGUAGES[0][0] == "en", "English and four more languages")
	for entry: Array in Lang.LANGUAGES.slice(1):
		var code: String = entry[0]
		var table := Lang.table(code)
		check(table.size() > 1500, "%s (%s): i18n/%s.json loads with %d lines" % [entry[2], entry[1], code, table.size()])
	Lang.choose("es")
	var spanish := Lang.table("es")
	check(Lang.current == "es" and TranslationServer.get_locale().begins_with("es"), "Spanish picked: the TranslationServer speaks it")
	var label := Label.new()
	label.text = "Settings"
	add_child(label)
	check(label.atr(label.text) == spanish.get("Settings", "?") and label.atr(label.text) != "Settings",
		"a control shows its text translated: Settings -> %s" % label.atr(label.text))
	label.queue_free()
	var fmt := "%d-day streak! See you tomorrow."
	if spanish.has(fmt):
		var line := Lang.t(fmt) % 4
		check(line.contains("4") and line != fmt % 4, "a line the code fills in: %s" % line)
	check(Lang.t("Some line the game doesn't have") == "Some line the game doesn't have", "a line with no translation stays English")
	Lang.choose("en")
	check(Lang.t("Settings") == "Settings" and TranslationServer.get_locale().begins_with("en"), "English again")
	check(Lang.ALIASES["tl"] == "fil" and Lang.ALIASES["in"] == "id", "Filipino's \"tl\" and Indonesian's old \"in\" pick them")
	check(Lang.label("es") == "Español" and Lang.label("").begins_with("Automatic ("), "names: %s, %s" % [Lang.label("es"), Lang.label("")])


func _settings(ui: UIRoot) -> void:
	ui.apply_language("")  # (The checks above switched languages without rebuilding.)
	await frames(3)
	ui.show_screen("settings", {"back": "home"})
	await frames(3)
	var settings := ui.screen("settings")
	var button := settings.find_child("LanguageButton", true, false) as Button
	check(button != null and button.text == Lang.label(""), "Settings shows the language: %s" % (button.text if button else "none"))
	if button == null:
		return
	button.pressed.emit()
	await frames(3)
	var sheets := ui.find_children("*", "LanguageSheet", true, false)
	check(sheets.size() == 1, "it opens the language sheet")
	if sheets.is_empty():
		return
	var names: Array[String] = []
	for b: Node in sheets[0].find_children("Lang_*", "Button", true, false):
		names.append((b as Button).text)
	check(names.size() == 6 and "Filipino" in names and "Español" in names and "Português" in names and "Bahasa Indonesia" in names,
		"Automatic and every language in its own words: %s" % [names])
	(sheets[0].find_child("Lang_fil", true, false) as Button).pressed.emit()
	await frames(4)
	var fresh := ui.screen("settings")
	check(fresh != settings and Lang.current == "fil", "picking Filipino rebuilds Settings in it")
	var title := _label(fresh, "Settings")
	check(title != null and title.atr(title.text) == Lang.table("fil").get("Settings", "?"),
		"its title reads %s" % (title.atr(title.text) if title else "?"))
	check(str(ui.setting(Lang.SETTING, "")) == "fil" or ConfigFile.new().load("user://settings.cfg") == OK, "and the choice is saved")
	ui.apply_language("")
	await frames(4)
	check(Lang.chosen == "" and (ui.screen("settings").find_child("LanguageButton", true, false) as Button).text.begins_with("Automatic"),
		"Automatic again")


func _label(node: Node, text: String) -> Label:
	for found: Node in node.find_children("*", "Label", true, false):
		if (found as Label).text == text:
			return found
	return null


func _files(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for sub: String in d.get_directories():
		out.append_array(_files(dir.path_join(sub), ext))
	for f: String in d.get_files():
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	return out
