extends Screen
## Credits: who made the third-party pieces the game uses, with their licences. This is where
## attributions live (CC BY needs one), instead of small print scattered over other screens.

const SECTIONS := [
	["Game engine", [
		"Made with the Godot Engine (godotengine.org), MIT licence.",
		"Copyright (c) 2014-present Godot Engine contributors. Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.",
	]],
	["Icons", [
		"Some rank icons, flag emblems and powerup glyphs are by Lorc, Delapouite, Skoll, DarkZaitzev, Faithtoken, "
			+ "Quoting, Caro Asercion, Sbed and SeregaCthtuf, from game-icons.net, licensed under Creative Commons "
			+ "Attribution 3.0 (CC BY 3.0). They were recoloured and outlined.",
	]],
	["Emoji", [
		"Emoji graphics by Twemoji, copyright Twitter, Inc and other contributors, licensed under "
			+ "Creative Commons Attribution 4.0 (CC BY 4.0).",
		"Colour emoji font: a subset of Twemoji Mozilla by Mozilla (github.com/mozilla/twemoji-colr), "
			+ "Twemoji art under CC BY 4.0, font build under the Apache License 2.0.",
	]],
	["GIFs", [
		"GIFs in chat are searched and served by GIPHY (giphy.com). Powered by GIPHY.",
	]],
	["Flags", [
		"Country flags from flag-icons by Panayiotis Lipiridis and contributors (github.com/lipis/flag-icons), "
			+ "MIT licence.",
	]],
	["Music", [
		"Music box tracks by Aureolus_Omicron, Happy Clappy Loop by OwlishMedia, Short Loops by hernandack, "
			+ "game music loops by qubodup and Happy Adventure by TinyWorlds, from OpenGameArt.org (CC0).",
	]],
	["Sound effects", [
		"Sound packs by Kenney (kenney.nl), its Voiceover Pack and Voiceover Pack: Fighter among them, and The "
			+ "Essential Retro Video Game Sound Effects Collection by Juhani Junkala (SubspaceAudio), and voice lines "
			+ "from U67 Voice Acting by Sadiquecat (freesound.org), all CC0. Other sounds were made for the game.",
	]],
	["Fonts", [
		"Lilita One and Fredoka, from Google Fonts under the SIL Open Font Licence 1.1.",
		"Google Sans Medium (the Continue with Google button, cut down to its letters by Google Fonts), "
			+ "copyright 2025 The Google Sans Project Authors, under the SIL Open Font Licence 1.1.",
		"Interface theme fonts: Abril Fatface, Agbalumo, Alfa Slab One, Almendra, Amarante, Architects Daughter, "
			+ "Bagel Fat One, Bangers, Barlow, Berkshire Swash, Bevan, Bitter, Black Ops One, Bodoni Moda, Bowlby One SC, "
			+ "Bungee, Caprasimo, Chonburi, Cinzel, Comfortaa, Corben, Creepster, Exo 2, Fraunces, Galindo, Gloock, Gochi "
			+ "Hand, Grandstander, Grenze, Gugi, Kaushan Script, Kavoon, Limelight, Lora, Ma Shan Zheng, Manrope, Marhey, "
			+ "Oleo Script, Orbitron, Original Surfer, Pacifico, Patua One, Phudu, Pixelify Sans, Rammetto One, Reggae One, "
			+ "Righteous, Ruslan Display, Sansita Swashed, Share Tech Mono, Shrikhand, Sniglet, Spicy Rice, Uncial Antiqua, "
			+ "Yatra One and Yeseva One, from Google Fonts under the SIL Open Font Licence 1.1.",
	]],
	["Trademarks", [
		"Google and the Google \"G\" logo are trademarks of Google LLC, shown on the Continue with Google "
			+ "button as Google's sign-in branding guidelines allow.",
	]],
	["Data", [
		"Philippine regions, provinces and towns from the PSA's Philippine Standard Geographic Code, "
			+ "via the ph-locations package (MIT licence).",
		"Regions, cities and towns of every other country from GeoNames (geonames.org), licensed under "
			+ "Creative Commons Attribution 4.0 (CC BY 4.0).",
	]],
]

var _page: Dictionary
var _licences: Label  # The licence texts' heading, once Licences has laid them out.
var _body: VBoxContainer
var _back_to := ""


func _ready() -> void:
	_page = ProfileUi.page(self, "Credits", _back, 760)
	_body = _page["body"]
	ProfileUi.page_action(_page, ProfileUi.small_button("Licences", "Ghost", _show_licences, 44))
	get_viewport().size_changed.connect(_layout)
	_render()


func open(args: Dictionary) -> void:
	_back_to = str(args.get("back", ""))
	_layout()
	AppTheme.pop_in(_page["card"])


func _layout() -> void:
	ProfileUi.fit_page(_page, SafeArea.size(self))


func _back() -> void:
	if _back_to != "" and ui.has_screen(_back_to):
		ui.show_screen(_back_to)
	else:
		ui.home()


func _render() -> void:
	_body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # Attributions and licences stay as written.
	_body.add_child(ProfileUi.wrap("Salpak Generals! is an original game. Thank you to the creators below "
		+ "for sharing their work.", 17, AppTheme.MUTED))
	for section: Array in SECTIONS:
		_body.add_child(ProfileUi.eyebrow(section[0], AppTheme.PINK))
		for line: String in section[1]:
			_body.add_child(ProfileUi.wrap(line, 16))
		if section[0] == "Music":
			_music_themes()
		elif section[0] == "Sound effects":
			_body.add_child(ProfileUi.wrap("The animal, toy, kitchen, cartoon and battle recordings in the sound and voice packs "
				+ "(Settings > Sound) are from freesound.org, all CC0, by %s." % _listed(SoundIndex.FREESOUND_AUTHORS), 16))
	_body.add_child(ProfileUi.eyebrow("Engine licence", AppTheme.PINK))
	var licence := ProfileUi.wrap(Engine.get_license_text(), 12, AppTheme.MUTED)
	_body.add_child(licence)
	_third_party()


## The engine's third-party parts (Engine.get_copyright_info): FreeType's acknowledgement, every
## part with its copyright holders and licences; the title bar's Licences adds the full licence texts
## (Engine.get_license_info, about 80 KB, so they are only laid out on request).
func _third_party() -> void:
	_body.add_child(ProfileUi.eyebrow("Third-party notices", AppTheme.PINK))
	_body.add_child(ProfileUi.wrap("Portions of this software are copyright © The FreeType Project (www.freetype.org). "
		+ "All rights reserved.", 15))
	var lines := PackedStringArray()
	for component: Dictionary in Engine.get_copyright_info():
		var holders := PackedStringArray()
		var licences := PackedStringArray()
		for part: Dictionary in component["parts"]:
			for holder: String in part["copyright"]:
				if not holders.has(holder):
					holders.append(holder)
			if not licences.has(str(part["license"])):
				licences.append(str(part["license"]))
		var who := (" © " + "; ".join(holders)) if not holders.is_empty() else ""
		lines.append("%s:%s (%s)" % [component["name"], who, ", ".join(licences)])
	_body.add_child(ProfileUi.wrap("\n".join(lines), 12, AppTheme.MUTED))


## The title bar's Licences: the full licence texts at the end (laid out the first time), scrolled to.
func _show_licences() -> void:
	if not is_instance_valid(_licences):
		_licences = ProfileUi.eyebrow("Licence texts", AppTheme.PINK)
		_body.add_child(_licences)
		var texts: Dictionary = Engine.get_license_info()
		for licence_name: String in texts:
			_body.add_child(ProfileUi.eyebrow(licence_name, AppTheme.MUTED))
			_body.add_child(ProfileUi.wrap(str(texts[licence_name]), 11, AppTheme.MUTED))
	await get_tree().process_frame
	await get_tree().process_frame  # Laid out.
	if is_instance_valid(_licences):
		(_page["scroll"] as ScrollContainer).ensure_control_visible(_licences)


## "a, b and c".
static func _listed(names: Array) -> String:
	return names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + str(names.back())


## The music themes' tracks (Settings > Music), each theme on its own line with the credit its
## licence asks for.
func _music_themes() -> void:
	_body.add_child(ProfileUi.eyebrow("Music themes", AppTheme.PINK))
	for theme: Dictionary in MusicThemes.credits():
		var lines := AppTheme.vbox(4)
		var name_label := AppTheme.label(str(theme["theme"]), "", 16, AppTheme.INK)
		name_label.add_theme_font_override("font", AppTheme.heading_font())
		lines.add_child(name_label)
		for line: String in theme["lines"]:
			lines.add_child(ProfileUi.wrap(line, 15))
		_body.add_child(lines)
	_body.add_child(ProfileUi.wrap("The theme tracks are looped sections of the originals with their loudness "
		+ "evened out.", 15, AppTheme.MUTED))
