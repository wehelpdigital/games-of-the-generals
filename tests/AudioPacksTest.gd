extends SmokeTestBase
## The free sound effect packs, voice packs and Surprise me (SoundPacks, MusicThemes): every pack
## covers every match moment and every voice pack every reaction, with files that load; Surprise me
## draws the same way under the same seed and never repeats the last pick; choices are saved and read
## back (and absent means Surprise me); a pack is used in a practice match (the same one all match, a
## new draw for the next); Settings offers Surprise me first, picks, previews, and stops a preview on
## the way out. Nothing here is sold: no shop or catalogue entries.
##   godot --headless --path . res://tests/AudioPacksTest.tscn

const KEYS := ["music_theme", SoundPacks.SFX_SETTING, SoundPacks.VOICE_SETTING]

var _saved := {}  # This machine's choices, put back at the end.


func _ready() -> void:
	await boot()
	var ui: UIRoot = main.get_node("UI")
	var cfg: ConfigFile = ui.get("_settings")
	for key: String in KEYS:
		_saved[key] = cfg.get_value("ui", key) if cfg.has_section_key("ui", key) else null

	_packs()
	_voices()
	_not_sold()
	_draws()
	_music_draws()
	_saved_choices(ui)
	await _in_match(ui)
	await _settings(ui)

	for key: String in KEYS:  # Leave this machine's choices as they were.
		_restore(ui, key)
	Audio.set_music_theme(MusicThemes.saved())
	Audio.set_sound_pack(SoundPacks.saved_sfx())
	Audio.set_voice_pack(SoundPacks.saved_voice())
	finish()


func _packs() -> void:
	var ids := SoundPacks.sfx_ids()
	check(ids[0] == "classic" and ids.size() >= 9, "Classic and at least eight more sound packs (%d)" % ids.size())
	var missing: Array[String] = []
	var silent: Array[String] = []
	var variants := 0
	var files := 0
	for id in ids:
		var pack := SoundPacks.sfx_pack(id)
		if str(pack.get("name", "")) == "" or str(pack.get("blurb", "")) == "" or not TileIcon.GLYPHS.has(pack.get("icon", "")):
			missing.append(id + " (name, blurb or icon)")
		check_set((pack["events"] as Dictionary).keys(), SoundPacks.EVENTS, "%s's events" % id, missing)
		for event: String in SoundPacks.EVENTS:
			var sounds := SoundPacks.sounds(id, event)
			if sounds.is_empty() and not (id == "classic" and event == "select"):
				silent.append("%s/%s" % [id, event])
			variants += maxi(0, sounds.size() - 1)
			for sound: String in sounds:
				files += 1
				if not _loads(sound):
					missing.append(sound)
	check(missing.is_empty(), "every pack covers every moment with sounds that load (%d files)%s" % [files, _list(missing)])
	check(silent.is_empty(), "only Classic is silent when a piece is picked up%s" % _list(silent))
	check(variants >= 20, "with several sounds for some moments (%d alternatives)" % variants)
	check(SoundPacks.sounds("classic", "move") == ["piece_move"] and SoundPacks.sounds("classic", "clash_win") == ["kill_classic"]
		and SoundPacks.sounds("classic", "victory") == ["victory"], "Classic plays the game's own sounds")


func _voices() -> void:
	var ids := SoundPacks.voice_ids()
	check(ids[0] == "general" and ids.size() >= 9, "The General and at least eight more voice packs (%d)" % ids.size())
	var missing: Array[String] = []
	var thin: Array[String] = []
	var lines := 0
	for id in ids:
		var pack := SoundPacks.voice_pack(id)
		if str(pack.get("name", "")) == "" or not TileIcon.GLYPHS.has(pack.get("icon", "")):
			missing.append(id + " (name or icon)")
		check_set((pack["lines"] as Dictionary).keys(), SoundPacks.VOICE_KINDS, "%s's reactions" % id, missing)
		var total := 0
		for kind: String in SoundPacks.VOICE_KINDS:
			var said := SoundPacks.lines(id, kind)
			if said.is_empty():
				missing.append("%s/%s" % [id, kind])
			total += said.size()
			for line: String in said:
				lines += 1
				if not _loads(line):
					missing.append(line)
		if total < 9:
			thin.append("%s (%d)" % [id, total])
	check(missing.is_empty(), "every voice pack has every reaction, with lines that load (%d lines)%s" % [lines, _list(missing)])
	check(thin.is_empty(), "each has several lines to pick from%s" % _list(thin))


## Free for everyone: the shop's catalogue has no music, sound pack or voice category (Loadout only
## equips catalogue categories), and the interface themes are still sold there.
func _not_sold() -> void:
	var keys: Array = CosmeticCatalog.CATEGORIES.map(func(entry: Dictionary) -> String: return str(entry["key"]))
	var sold := keys.filter(func(key: String) -> bool:
		return key.contains("sound") or key.contains("voice") or key.contains("music") or key.contains("pack"))
	check(sold.is_empty(), "no music, sound pack or voice pack is sold (shop categories: %d)%s" % [keys.size(), _list(sold)])
	check(keys.has("ui_theme"), "interface themes are still in the shop")


func _draws() -> void:
	var ids := SoundPacks.sfx_ids()
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 20261028
	b.seed = 20261028
	var first: Array[String] = []
	var second: Array[String] = []
	var last := "classic"
	var repeats := 0
	var seen := {}
	for i in 60:
		var pick := SoundPacks.draw(SoundPacks.SURPRISE, ids, last, a)
		repeats += 1 if pick == last else 0
		seen[pick] = true
		first.append(pick)
		second.append(SoundPacks.draw(SoundPacks.SURPRISE, ids, last, b))
		last = pick
	check(first == second, "Surprise me draws the same packs under the same seed")
	check(repeats == 0, "never the pack it drew last")
	check(seen.size() == ids.size(), "and gets round to all %d of them in 60 matches (%d)" % [ids.size(), seen.size()])
	check(SoundPacks.draw("farm", ids, "farm", a) == "farm", "a pack picked in Settings is always the one")
	var voices := {}
	for i in 60:
		voices[SoundPacks.draw(SoundPacks.SURPRISE, SoundPacks.voice_ids(), "", a)] = true
	check(voices.size() == SoundPacks.voice_ids().size(), "voices too (%d)" % voices.size())


func _music_draws() -> void:
	check(MusicThemes.DEFAULT == MusicThemes.SURPRISE and MusicThemes.ids().size() >= 15,
		"music: Surprise me by default, from %d themes" % MusicThemes.ids().size())
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 7
	b.seed = 7
	var classic: Array = ["match_a", "match_b", "match_c"]
	var themes := {}
	var same := true
	var repeats := 0
	var last := ""
	for i in 80:
		var track := MusicThemes.surprise_track("match", classic, last, {}, a)
		same = same and track == MusicThemes.surprise_track("match", classic, last, {}, b)
		repeats += 1 if track == last else 0
		themes[MusicThemes.theme_of(track) if not classic.has(track) else "classic"] = true
		last = track
	check(same and repeats == 0, "music draws are the same under the same seed and never repeat the last track")
	check(themes.size() >= 12, "and come from many themes, Classic included (%d)" % themes.size())
	var calm := MusicThemes.surprise_track("shop", ["shop"], "", {}, a)
	check(calm == "shop" or MusicThemes.tracks(MusicThemes.theme_of(calm)).front() == calm, "menus and the shop get a calm track (%s)" % calm)
	var skip := {}
	for theme: String in MusicThemes.ids():
		for track in MusicThemes.tracks(theme):
			skip[track] = true
	check(MusicThemes.surprise_track("lobby", ["lobby"], "", skip, a) == "lobby", "offline (every download failed), Classic's own")
	check(MusicThemes.surprise_track("menu_spooky", ["menu"], "", {}, a) == "", "a Classic track asked for by name stays Classic")


func _saved_choices(ui: UIRoot) -> void:
	for key: String in KEYS:
		_erase(ui, key)
	check(MusicThemes.saved() == MusicThemes.SURPRISE and SoundPacks.saved_sfx() == SoundPacks.SURPRISE
		and SoundPacks.saved_voice() == SoundPacks.SURPRISE, "a player who never picked gets Surprise me for all three")
	ui.set_setting("music_theme", "classic")
	ui.set_setting(SoundPacks.SFX_SETTING, "farm")
	ui.set_setting(SoundPacks.VOICE_SETTING, "duck")
	check(MusicThemes.saved() == "classic" and SoundPacks.saved_sfx() == "farm" and SoundPacks.saved_voice() == "duck",
		"picks are saved and read back (Classic picked on purpose stays Classic)")
	ui.set_setting(SoundPacks.SFX_SETTING, "no_such_pack")
	check(SoundPacks.saved_sfx() == SoundPacks.SURPRISE, "a pack that no longer exists falls back to Surprise me")


## A practice match: the drawn pack plays its own moments all match; the next match draws again.
func _in_match(ui: UIRoot) -> void:
	_erase(ui, SoundPacks.SFX_SETTING)
	_erase(ui, SoundPacks.VOICE_SETTING)
	Audio.set_sound_pack(SoundPacks.SURPRISE)
	Audio.set_voice_pack(SoundPacks.SURPRISE)
	GameSession.start_practice()
	await frames(5)
	ui.close_dialog()
	await frames(2)
	var pack := Audio.sound_pack_in_play()
	var voice := Audio.voice_pack_in_play()
	check(SoundPacks.sfx_ids().has(pack) and SoundPacks.voice_ids().has(voice), "Surprise me drew %s and %s for this match" % [pack, voice])
	await wait_until(func() -> bool: return board._can_interact(), 5.0)
	var placements := board.get_setup_placements()
	Audio._last_variant.erase("select")
	await tap_move(Vector2i(placements[0]["x"], placements[0]["y"]), Vector2i(placements[1]["x"], placements[1]["y"]))
	await frames(2)
	var picked := str(Audio._last_variant.get("select", ""))
	check(SoundPacks.sounds(pack, "select").has(picked) or (pack == "classic" and picked == ""),
		"picking up a piece plays the pack's own sound (%s)" % picked)
	var heard := {}
	for i in 12:
		heard[Audio.event_sound("move")] = true
	check(heard.keys().all(func(s: String) -> bool: return SoundPacks.sounds(pack, "move").has(s)), "moves stay in that pack all match")
	board.kill_effects[board.my_side] = "classic"
	board.preview_kill(board.my_side)
	await frames(3)
	check(SoundPacks.sounds(pack, "clash_win").has(str(Audio._last_variant.get("clash_win", ""))), "the Comic Burst plays the pack's win")
	board.kill_effects[board.my_side] = "kill_bazooka"
	check(Audio.item_sound("kill", "kill_bazooka") == "kill_bazooka", "a kill effect from the shop keeps its own sound")
	GameSession.resign()
	await wait_until(func() -> bool: return GameSession.status() == "finished", 3.0)
	await frames(5)
	GameSession.start_practice()
	await frames(5)
	ui.close_dialog()
	await frames(2)
	check(Audio.sound_pack_in_play() != pack, "the next match draws another pack (%s)" % Audio.sound_pack_in_play())
	GameSession.resign()
	await wait_until(func() -> bool: return GameSession.status() == "finished", 3.0)
	Audio.set_sound_pack("knights")
	check(Audio.sound_pack_in_play() == "knights" and SoundPacks.sounds("knights", "turn").has(Audio.event_sound("turn")),
		"a picked pack plays at once")


func _settings(ui: UIRoot) -> void:
	for key: String in KEYS:
		_erase(ui, key)
	Audio.set_music_theme(MusicThemes.saved())
	Audio.set_sound_pack(SoundPacks.saved_sfx())
	Audio.set_voice_pack(SoundPacks.saved_voice())
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(4)
	var settings := ui.screen("settings")
	var pickers: Dictionary = settings.get("_pickers")
	check(pickers.keys() == ["music", "sfx", "voice"], "Settings has the music, sound effects and voices pickers")
	var counts := []
	for key: String in pickers:
		var tiles: Dictionary = pickers[key]["tiles"]
		counts.append(tiles.size())
		check(tiles.keys()[0] == "surprise" and (tiles["surprise"]["check"] as Control).modulate.a > 0.9,
			"%s starts with Surprise me, picked" % key)
		check(not pickers[key]["room"].visible, "%s's tiles stay folded until asked" % key)
	check(counts == [MusicThemes.ids().size() + 1, SoundPacks.sfx_ids().size() + 1, SoundPacks.voice_ids().size() + 1],
		"a tile per option (%s)" % ", ".join(counts.map(func(c: int) -> String: return str(c))))
	var priced: Array = []
	for key: String in pickers:
		for label: Label in (pickers[key]["grid"] as Node).find_children("*", "Label", true, false):
			if label.text.contains("shop") or label.text.contains(EconomyUi.COIN) or label.text.contains("$"):
				priced.append(label.text)
	check(priced.is_empty(), "no tile is locked or priced%s" % _list(priced))

	settings.call("_open_picker", "sfx")
	check(pickers["sfx"]["room"].visible, "Change opens the sound packs")
	_pick(pickers, "sfx", "cartoon")
	check(ui.setting(SoundPacks.SFX_SETTING, "") == "cartoon" and Audio.sound_pack() == "cartoon", "tapping Cartoon saves it and puts it on")
	check((pickers["sfx"]["tiles"]["cartoon"]["check"] as Control).modulate.a > 0.9
		and (pickers["sfx"]["tiles"]["surprise"]["check"] as Control).modulate.a < 0.1, "and ticks it")
	check((pickers["sfx"]["name"] as Label).text == "Cartoon", "the summary row says Cartoon")
	check(Audio.pack_previewing("sfx") == "cartoon", "a picked pack plays its preview")
	(pickers["sfx"]["tiles"]["toys"]["play"] as Button).pressed.emit()
	check(Audio.pack_previewing("sfx") == "toys" and Audio.sound_pack() == "cartoon", "the preview button previews Toy Box without picking it")
	check(await wait_until(func() -> bool: return Audio.pack_previewing("sfx") == "", 8.0), "a preview ends by itself")
	_pick(pickers, "voice", "duck")
	check(ui.setting(SoundPacks.VOICE_SETTING, "") == "duck" and Audio.voice_pack_in_play() == "duck", "picking the Duck voice saves it")
	(pickers["voice"]["tiles"]["robot"]["play"] as Button).pressed.emit()
	check(Audio.pack_previewing("voice") == "robot", "the Robot voice previews")
	ui.show_screen("dashboard")
	await frames(2)
	check(Audio.pack_previewing("voice") == "" and Audio._pack_preview_players.is_empty(), "leaving Settings stops a pack preview")
	ui.show_screen("settings", {"back": "dashboard"})
	await frames(2)
	(pickers["music"]["tiles"]["surprise"]["play"] as Button).pressed.emit()
	check(Audio.previewing() == MusicThemes.SURPRISE and Audio.preview_track() != "", "Surprise me previews a random theme (%s)" % Audio.preview_track())
	ui.show_screen("dashboard")
	await frames(2)
	check(Audio.previewing() == "", "leaving Settings stops the music preview")
	_pick(pickers, "music", "classic")
	check(MusicThemes.saved() == "classic" and Audio.music_theme() == "classic", "picking Classic music keeps it")
	_pick(pickers, "music", "surprise")
	check(MusicThemes.saved() == MusicThemes.SURPRISE, "and Surprise me can be picked again")
	Audio.music("menu")
	var first := Audio.music_track()
	Audio.music("shop")
	var second := Audio.music_track()
	Audio.music("shop")
	check(first != "" and second != first and Audio.music_track() == second,
		"Surprise me changes the track when the music role changes, and only then (%s, %s)" % [first, second])


func _pick(pickers: Dictionary, key: String, id: String) -> void:
	((pickers[key]["tiles"][id]["panel"] as Node).get_child(0) as Button).pressed.emit()


func check_set(have: Array, want: Array, what: String, missing: Array[String]) -> void:
	for item: String in want:
		if not have.has(item):
			missing.append("%s: %s" % [what, item])


func _loads(sound: String) -> bool:
	if not SoundIndex.SFX.has(sound):
		return false
	var path: String = SoundIndex.SFX[sound]
	var stream: AudioStream = load(path) if ResourceLoader.exists(path) else null
	return stream != null and stream.get_length() > 0.0


func _list(items: Array) -> String:
	return "" if items.is_empty() else ": %s" % ", ".join(items.slice(0, 12))


func _erase(ui: UIRoot, key: String) -> void:
	var cfg: ConfigFile = ui.get("_settings")
	if cfg.has_section_key("ui", key):
		cfg.erase_section_key("ui", key)
		cfg.save(UIRoot.SETTINGS_FILE)


func _restore(ui: UIRoot, key: String) -> void:
	if _saved[key] == null:
		_erase(ui, key)
	else:
		ui.set_setting(key, _saved[key])
