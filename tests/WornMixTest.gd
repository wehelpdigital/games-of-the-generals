extends SmokeTestBase
## Kills and battle clips worn several at once: adding to and taking out of the mix (one always
## stays, the free default makes way for the first pick, equipping one alone replaces the mix), the
## mix in the saved loadout and in opponents' loadouts, and each clash picking one of them, the same
## for the same clash on every screen and spread over the mix across clashes.
##   godot --headless --path . res://tests/WornMixTest.tscn


func _ready() -> void:
	await boot()
	var saved := Loadout.items.duplicate(true)
	ServerConfig.values["shop_test_mode"] = true  # Everything owned.
	_mix()
	_complete()
	_picks()
	Loadout.items = saved
	finish()


func _mix() -> void:
	var kills: Array = CosmeticCatalog.slugs("kill").filter(func(s: String) -> bool: return s != Loadout.DEFAULTS["kill"])
	Loadout.equip("kill", Loadout.DEFAULTS["kill"])
	Loadout.add_worn("kill", kills[0])
	check(Loadout.worn("kill") == [kills[0]], "the first pick replaces the free default")
	Loadout.add_worn("kill", kills[1])
	Loadout.toggle_worn("kill", kills[2])
	check(Loadout.worn("kill") == [kills[0], kills[1], kills[2]], "more picks join the mix")
	check(Loadout.get_item("kill") == kills[0] and Loadout.items["kills"].size() == 3, "the single slot keeps the first, the list holds them all")
	Loadout.toggle_worn("kill", kills[0])
	check(Loadout.worn("kill") == [kills[1], kills[2]] and Loadout.get_item("kill") == kills[1], "tapping a worn one takes it off")
	Loadout.toggle_worn("kill", kills[1])
	Loadout.toggle_worn("kill", kills[2])
	check(Loadout.worn("kill") == [kills[2]], "the last one stays on")
	for i in 20:
		Loadout.add_worn("kill", kills[3 + i])
	check(Loadout.worn("kill").size() == Loadout.MAX_POOL, "at most %d in a mix" % Loadout.MAX_POOL)
	Loadout.equip("kill", kills[5])
	check(Loadout.worn("kill") == [kills[5]], "equipping one on its own replaces the mix")
	Loadout.add_worn("clip", "clip_classic")
	check(Loadout.worn("clip").size() >= 1 and Loadout.is_worn("clip", "clip_classic"), "clips mix the same way")


func _complete() -> void:
	var look := Loadout.complete({"kill": "kill_kraken", "kills": ["kill_kraken", "kill_glitch_out", "nope", "kill_kraken"]})
	check(look["kills"] == ["kill_kraken", "kill_glitch_out"], "an opponent's mix is cleaned (unknown and repeated ones dropped)")
	var old := Loadout.complete({"kill": "kill_kraken"})
	check(old["kills"] == ["kill_kraken"] and old["clips"] == [old["clip"]], "an older loadout (one kill, one clip) is a mix of one")


func _picks() -> void:
	var pool := ["kill_kraken", "kill_glitch_out", "kill_ninja_slash", "kill_wave_crash"]
	var seen := {}
	for i in 40:
		board.clash_key = "77|w_%d|(1, 2)|(1, 3)|b_%d" % [i, i]
		var a := board.pick_for_clash(pool, Ranks.WHITE)
		check(a == board.pick_for_clash(pool, Ranks.WHITE), "clash %d picks the same kill every time it's asked" % i) if i < 2 else null
		seen[a] = true
	check(seen.size() == pool.size(), "over 40 clashes every kill in the mix plays (%d of %d)" % [seen.size(), pool.size()])
	board.set_kill_pool(Ranks.WHITE, ["kill_kraken"])
	check(board.pick_for_clash(board.kill_pools[Ranks.WHITE], Ranks.WHITE) == "kill_kraken", "a mix of one always plays that one")
