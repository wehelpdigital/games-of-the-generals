extends Screen
## Credits: who made the third-party pieces the game uses, with their licences. This is where
## attributions live (CC BY needs one), instead of small print scattered over other screens.

const SECTIONS := [
	["Game engine", [
		"Made with the Godot Engine (godotengine.org), MIT licence.",
		"Copyright (c) 2014-present Godot Engine contributors. Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.",
	]],
	["Icons", [
		"Some rank icons, flag emblems and powerup glyphs are by Lorc and Delapouite, from game-icons.net, "
			+ "licensed under Creative Commons Attribution 3.0 (CC BY 3.0). They were recoloured and outlined.",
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
		"Sound packs by Kenney (kenney.nl) and The Essential Retro Video Game Sound Effects Collection by "
			+ "Juhani Junkala (SubspaceAudio), and voice lines from U67 Voice Acting by Sadiquecat (freesound.org), "
			+ "all CC0. Other sounds were made for the game.",
	]],
	["Fonts", [
		"Lilita One and Fredoka, from Google Fonts under the SIL Open Font Licence 1.1.",
		"Roboto Medium (the Continue with Google button), from Google Fonts under the SIL Open Font Licence 1.1.",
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
var _body: VBoxContainer
var _back_to := ""


func _ready() -> void:
	_page = ProfileUi.page(self, "Credits", _back, 760)
	_body = _page["body"]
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
	_body.add_child(ProfileUi.wrap("Salpakan Tactics! is an original game. Thank you to the creators below "
		+ "for sharing their work.", 17, AppTheme.MUTED))
	for section: Array in SECTIONS:
		_body.add_child(ProfileUi.eyebrow(section[0], AppTheme.PINK))
		for line: String in section[1]:
			_body.add_child(ProfileUi.wrap(line, 16))
		if section[0] == "Music":
			_music_themes()
	_body.add_child(ProfileUi.eyebrow("Engine licence", AppTheme.PINK))
	var licence := ProfileUi.wrap(Engine.get_license_text(), 12, AppTheme.MUTED)
	_body.add_child(licence)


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
