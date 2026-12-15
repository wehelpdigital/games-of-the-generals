class_name Lang
extends RefCounted
## The game's languages. The English text in the code is the key: res://i18n/<code>.json maps each
## English line to its translation (tools/i18n/extract.py lists the lines, tools/i18n/check.py checks
## the files). Godot translates every Label, Button and the like by itself when its text is a key, so
## most of the interface needs nothing more; a line made with % (a number or name in it) asks for its
## translation first: `Lang.t("%d wins") % wins`. Names stay as they are: players', the ranks', the
## powerup cards', the shop items' and the game modes' own names like Boot Camp.
##
## Settings → Language picks one, or Automatic (the default): the phone's or browser's language when
## the game has it, else English. Saved as "language" in user://settings.cfg ("" = Automatic).
## `-- --lang=<code>` on the command line overrides it (tests and screenshots).

const SETTING := "language"
const FOLDER := "res://i18n/"
## [code, the language's own name, its name in English]. English is the code's own text.
const LANGUAGES := [
	["en", "English", "English"],
	["fil", "Filipino", "Filipino"],
	["es", "Español", "Spanish"],
	["pt", "Português", "Portuguese"],
	["id", "Bahasa Indonesia", "Indonesian"],
]
## Older or other codes the system may report for the same languages.
const ALIASES := {"tl": "fil", "in": "id"}

static var chosen := ""  ## The saved choice: "" (Automatic) or a code from LANGUAGES.
static var current := "en"  ## The language showing.
static var _loaded := {}  ## Code -> its Translation, once added to the TranslationServer.


## Reads the choice (or --lang) and switches the TranslationServer to it. UIRoot calls this before it
## builds any screen.
static func setup() -> void:
	var settings := ConfigFile.new()
	settings.load("user://settings.cfg")
	chosen = str(settings.get_value("ui", SETTING, ""))
	if not is_known(chosen):
		chosen = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			chosen = arg.trim_prefix("--lang=")
	_apply()


## Saves `code` ("" = Automatic) and switches to it. UIRoot.apply_language rebuilds the screens, so
## lines made in code change too.
static func choose(code: String) -> void:
	chosen = code if is_known(code) else ""
	var settings := ConfigFile.new()
	settings.load("user://settings.cfg")
	settings.set_value("ui", SETTING, chosen)
	settings.save("user://settings.cfg")
	_apply()


## The translation of one English line in the language showing (the line itself if it has none).
static func t(text: String) -> String:
	return TranslationServer.translate(text) if current != "en" else text


## The device's language, if the game has it ("" if not).
static func device_language() -> String:
	var code := OS.get_locale_language().to_lower()
	code = ALIASES.get(code, code)
	return code if is_known(code) else ""


static func is_known(code: String) -> bool:
	for entry: Array in LANGUAGES:
		if entry[0] == code:
			return true
	return false


## "Español", or for Automatic: "Automatic (Español)".
static func label(code: String) -> String:
	if code == "":
		return t("Automatic (%s)") % own_name(_resolved(""))
	return own_name(code)


static func own_name(code: String) -> String:
	for entry: Array in LANGUAGES:
		if entry[0] == code:
			return entry[1]
	return code


## The English lines of res://i18n/<code>.json and their translations ({} for English or no file).
## "zz" (only with --lang=zz) is a made-up language a third longer than English, for checking that
## screens still fit before the real translations come (it needs i18n/source.json, not exported).
static func table(code: String) -> Dictionary:
	if code == "zz":
		return _longer()
	if code == "en" or not ResourceLoader.exists(FOLDER + code + ".json"):
		return {}
	var res: Variant = load(FOLDER + code + ".json")
	var data: Variant = (res as JSON).data if res is JSON else null
	return data if data is Dictionary else {}


static func _longer() -> Dictionary:
	var file := FileAccess.open(FOLDER + "source.json", FileAccess.READ)
	var data: Variant = JSON.parse_string(file.get_as_text()) if file else null
	var out := {}
	if not data is Dictionary:
		return out
	var word := RegEx.create_from_string("(?<![%\\[{\\\\])\\b([A-Za-z]{3,})\\b")
	for line: Variant in (data as Dictionary).get("lines", []):
		var english := str((line as Dictionary).get("text", ""))
		var longer := english
		for m: RegExMatch in word.search_all(english):  # Every third letter doubled: about a third longer.
			var w := m.get_string(1)
			var grown := ""
			for i in w.length():
				grown += w[i] + (w[i] if i % 3 == 1 else "")
			longer = longer.replace(w, grown)
		out[english] = longer
	return out


static func _resolved(code: String) -> String:
	if code != "":
		return code
	var device := device_language()
	return device if device != "" else "en"


static func _apply() -> void:
	current = _resolved(chosen)
	if current != "en" and not _loaded.has(current):
		var translation := Translation.new()
		translation.locale = current
		var lines := table(current)
		for english: String in lines:
			var text := str(lines[english])
			if text != "":
				translation.add_message(english, text)
		TranslationServer.add_translation(translation)
		_loaded[current] = translation
	TranslationServer.set_locale(current)
