extends SmokeTestBase
## Battle Clips (ClipStyles, ClipDirector, ClashCutIn): the catalogue is complete, every style plays
## to the end in about 2.2 s and can be skipped, the winner's style is the one that plays (ties stay
## classic), the Clips OFF setting still silences live clips, and the shop/My Board hooks exist.
##   godot --headless --path . res://tests/ClipTest.tscn

const SPEED := 3.0  # Clips run at triple speed here; lengths are measured in clip time.
const MAX_LENGTH := 2.3


func _ready() -> void:
	await boot()
	var ui: UIRoot = main.get_node("UI")
	var game: Game3D = main.get_node("Game3D")
	var cut_in: ClashCutIn = ui._cut_in

	# Catalogue.
	var styles := CosmeticCatalog.items("clip")
	check(styles.size() >= 31, "Battle Clips category lists %d styles (30+ plus the classic)" % styles.size())
	check(CosmeticCatalog.label("clip") == "Battle Clips", "category is labelled Battle Clips")
	check(Loadout.DEFAULTS.get("clip") == ClipStyles.CLASSIC and styles.has(ClipStyles.CLASSIC), "the classic clip is the free default")
	var methods := {}
	for m: Dictionary in (ClipDirector as Script).get_script_method_list():
		methods[m["name"]] = true
	var problems: Array[String] = []
	var seasonal := 0
	for slug: String in styles:
		var item: Dictionary = styles[slug]
		for key: String in ["name", "rarity", "desc", "swatch"]:
			if not item.has(key):
				problems.append("%s has no %s" % [slug, key])
		var act := ClipStyles.act_of(slug)
		if slug != ClipStyles.CLASSIC and not methods.has("act_" + act):
			problems.append("%s: no ClipDirector.act_%s" % [slug, act])
		if not SoundIndex.SFX.has(ClipStyles.sound_of(slug)):
			problems.append("%s: sound %s is missing" % [slug, ClipStyles.sound_of(slug)])
		if ClipStyles.charge_of(slug) != "" and not SoundIndex.SFX.has(ClipStyles.charge_of(slug)):
			problems.append("%s: charge sound %s is missing" % [slug, ClipStyles.charge_of(slug)])
		if item.has("season"):
			seasonal += 1
			if not Seasons.OCCASIONS.has(str(item["season"])):
				problems.append("%s: unknown season %s" % [slug, item["season"]])
		if item.has("collection") and not Collections.exists(str(item["collection"])):
			problems.append("%s: unknown collection %s" % [slug, item["collection"]])
	check(problems.is_empty(), "every style has its fields, act, sound and tags%s" % ("" if problems.is_empty() else ": " + "; ".join(problems)))
	check(seasonal >= 6, "%d holiday clips" % seasonal)
	var anime := styles.keys().filter(func(slug: String) -> bool: return CosmeticCatalog.collection_of("clip", slug) == "anime_power")
	check(anime.size() >= 10 and Collections.exists("anime_power") and not FeaturedBoards.of_theme("anime_power").is_empty(),
		"the Anime Power set: %d clips, its own theme shelf and Featured Board" % anime.size())
	var props_missing: Array[String] = []
	for prop: String in _props_used():
		if not ClipProps.has(prop) or ClipProps.texture(prop, 64) == null:
			props_missing.append(prop)
	check(props_missing.is_empty(), "every prop the acts use draws (%s)" % ", ".join(props_missing))

	# The winner's style plays; ties stay classic.
	var saved_resolver := ClashCutIn.style_resolver
	ClashCutIn.style_resolver = func(side: String) -> String: return "clip_bazooka" if side == Ranks.WHITE else "clip_pie_splat"
	var white := {"side": Ranks.WHITE, "rank": "COL"}
	var black := {"side": Ranks.BLACK, "rank": "MAJ"}
	check(cut_in._style_for({"attacker": white, "defender": black}, "attacker") == "clip_bazooka", "attacker wins: the attacker's clip")
	check(cut_in._style_for({"attacker": white, "defender": black}, "defender") == "clip_pie_splat", "defender wins: the defender's clip")
	check(cut_in._style_for({"attacker": black, "defender": white}, "defender") == "clip_bazooka", "white defends and wins: white's clip")
	check(cut_in._style_for({"attacker": white, "defender": black}, "both") == ClipStyles.CLASSIC, "a tie stays classic")
	check(cut_in._style_for({"attacker": white, "defender": black, "style": "clip_ufo_abduction"}, "attacker") == "clip_ufo_abduction", "an explicit style wins (shop preview)")
	ClashCutIn.style_resolver = func(_side: String) -> String: return "clip_made_up"
	check(cut_in._style_for({"attacker": white, "defender": black}, "attacker") == ClipStyles.CLASSIC, "an unknown style falls back to classic")
	ClashCutIn.style_resolver = saved_resolver
	check(ClashCutIn.style_resolver.is_valid(), "the game screen provides the resolver")
	game.set_showcase({})  # As in a match: your own loadout, not the title-screen showcase.
	game._opponent_loadout = {"clip": "clip_kraken_drag"}
	check(game.clip_for_side(Ranks.opponent(game.board.my_side)) == "clip_kraken_drag", "the opponent's clip comes from their loadout")
	check(game.clip_for_side(game.board.my_side) == Loadout.get_item("clip"), "your clip comes from your loadout")
	game._opponent_loadout = {}
	check(game.clip_for_side(Ranks.opponent(game.board.my_side)) == ClipStyles.CLASSIC, "an opponent without a clip plays classic")

	# Every style plays to the end, in time, with its act on stage.
	Engine.time_scale = SPEED
	var slow: Array[String] = []
	var empty: Array[String] = []
	var stuck: Array[String] = []
	for slug: String in CosmeticCatalog.slugs("clip"):
		var outcome := "defender" if slug.length() % 2 == 0 else "attacker"  # Both directions get played.
		ui.play_clash({"attacker": {"side": Ranks.WHITE, "rank": "COL"}, "defender": {"side": Ranks.BLACK, "rank": ""},
			"outcome": outcome, "viewer": Ranks.WHITE, "reveal": false, "style": slug})
		# Clip time as the tweens see it: the frame deltas while it still shows, each capped at a
		# 30 fps frame, so a hitch on the test machine (a file loading) can't fail it.
		var length := 0.0
		var checked := false
		while cut_in.visible and length < 4.0:
			await get_tree().process_frame
			if not cut_in.visible:
				break
			length += minf(get_process_delta_time(), SPEED / 30.0)
			if not checked and length > 0.62 + 0.55:
				checked = true
				if slug != ClipStyles.CLASSIC and cut_in.stage.get_child_count() <= 4:
					empty.append(slug)
		if cut_in.visible:
			stuck.append(slug)
			cut_in._stop()
		if OS.is_stdout_verbose():
			print("  %s %.2fs" % [slug, length])
		if length > MAX_LENGTH and slug != ClipStyles.CLASSIC:  # The classic clip is unchanged (2.33 s).
			slow.append("%s %.2fs" % [slug, length])
	check(stuck.is_empty(), "every clip ends by itself%s" % ("" if stuck.is_empty() else ": " + ", ".join(stuck)))
	check(slow.is_empty(), "every clip lasts at most %.1f s%s" % [MAX_LENGTH, "" if slow.is_empty() else ": " + ", ".join(slow)])
	check(empty.is_empty(), "every styled clip puts its props on stage%s" % ("" if empty.is_empty() else ": " + ", ".join(empty)))

	# A tap skips: everything stops at once.
	ui.play_clash({"attacker": {"side": Ranks.WHITE, "rank": "COL"}, "defender": {"side": Ranks.BLACK, "rank": ""},
		"outcome": "attacker", "viewer": Ranks.WHITE, "reveal": false, "style": "clip_black_hole"})
	await _clip_wait(1.0)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	cut_in._on_gui_input(tap)
	check(not cut_in.visible and cut_in._tweens.is_empty() and cut_in._director == null, "a tap skips the clip and stops its act")
	await frames(2)
	check(cut_in.stage.get_child_count() == 0, "a skipped clip leaves nothing behind")

	# Clips OFF: live clashes don't play a clip at all.
	var hud: Screen = ui.screen("hud")
	var was: Variant = ui.setting("clash_clips", true)
	ui.set_setting("clash_clips", false)
	hud.visible = true
	hud._present_clash({"attacker": white, "defender": black, "outcome": "attacker"})
	await frames(2)
	check(not cut_in.visible, "Clips OFF: no clip for a live clash")
	ui.set_setting("clash_clips", true)
	hud._present_clash({"attacker": white, "defender": black, "outcome": "attacker"})
	await frames(2)
	check(cut_in.visible, "Clips ON: the clip plays")
	cut_in._stop()
	hud.visible = false
	ui.set_setting("clash_clips", was)

	# The shop and My Board demos.
	ClashCutIn.demo(ui, "clip_wizard_fireball")
	await frames(2)
	check(cut_in.visible and cut_in._director == null, "the demo opens the cut-in (the act starts after the face-off)")
	await _clip_wait(0.8)
	check(cut_in._director != null and cut_in._director.style == "clip_wizard_fireball", "the demo plays the chosen clip")
	cut_in._stop()
	check(ShopThumbs.is_clip("clip"), "shop cards play clip pictures")
	check(Audio.item_sound("clip", "clip_bazooka") == "kill_bazooka", "each clip names its own sound")
	Engine.time_scale = 1.0
	finish()


## Waits `seconds` of clip time (timers follow Engine.time_scale).
func _clip_wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Prop names used by ClipDirector's acts (prop("name", ...), shoot("name", ...), drop("name", ...)).
func _props_used() -> Array[String]:
	var source := FileAccess.get_file_as_string("res://ui/widgets/clips/ClipDirector.gd")
	var found: Array[String] = []
	var regex := RegEx.create_from_string("(?:prop|shoot|drop)\\(\"([a-z_]+)\"")
	for m in regex.search_all(source):
		if not found.has(m.get_string(1)):
			found.append(m.get_string(1))
	return found
