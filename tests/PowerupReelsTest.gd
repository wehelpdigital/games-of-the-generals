extends SmokeTestBase
## Free mode (not logged in): Play vs AI's powerup choice is just On or Off (no card grid, no
## Select / Random), and a practice game with powerups on reveals the dealt hand with five
## slot-machine reels (PowerupReels) as it starts: they land on the dealt cards, a tap lands them
## at once, the next tap closes them. Logged-in players keep the full picker. Runs headless:
##   godot --headless --path . res://tests/PowerupReelsTest.tscn

var ui: UIRoot


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"
	Social.auto_connect = false
	await boot()
	ui = main.get_node("UI")
	ApiManager.token = ""

	# A guest's choice: On or Off only.
	ui.show_screen("ai_setup")
	await frames(3)
	GameOptions.ask(ui, {"title": "Play vs Rookie"}, func(_mode: String) -> void: pass)
	await frames(5)
	var options := _find(ui, "GameOptions")
	var toggles: Dictionary = options.get("_toggles") if options else {}
	check(toggles.has("on") and toggles.has("off"), "guests choose powerups On or Off")
	check(not toggles.has("select") and not toggles.has("random"), "guests get no Select / Random choice")
	check(options != null and options.call("mode") == PowerupLibrary.MODE_RANDOM and options.get("_grid") == null,
		"powerups on for a guest: 5 at random, no card grid")
	options.call("_set_on", false)
	options.call("_set_on", true)
	check(options.call("mode") == PowerupLibrary.MODE_RANDOM, "Off then On again is still random")
	ui.close_dialog()

	# The reveal as the game starts.
	GameSession.start_practice(SalpakanAI.Difficulty.EASY, PowerupLibrary.MODE_SELECT)
	await frames(8)
	var reels := _find(ui, "PowerupReels") as PowerupReels
	check(GameSession.powerup_mode() == PowerupLibrary.MODE_RANDOM, "a guest's practice game deals 5 at random")
	check(reels != null, "the dealt hand is revealed with the reels as the game starts")
	if reels:
		var dealt: Array = (GameSession._arbiter as LocalArbiter).loadouts[GameSession.my_side()]
		check(Array(reels.hand) == dealt and dealt.size() == PowerupLibrary.MAX_SLOTS, "the reels show the dealt hand (%s)" % ", ".join(dealt))
		var finals: Array = reels.get("_finals")
		check(finals.size() == dealt.size() and finals.all(func(c: PowerupCard) -> bool: return dealt.has(c.id)),
			"each reel ends on a dealt card")
		await get_tree().create_timer(PowerupReels.SPIN + PowerupReels.STAGGER * 5 + 0.6).timeout
		check(bool(reels.get("_done")), "the reels stop by themselves, one after another")
		var strips: Array = reels.get("_strips")
		var end := -(PowerupReels.FACES - 1) * float(reels.get("_step"))
		check(strips.all(func(s: Control) -> bool: return is_equal_approx(s.position.y, end)), "every reel rests on its card")
		reels.call("_on_button")
		await frames(3)
		check(_find(ui, "PowerupReels") == null, "Let's go! closes them")
	GameSession.leave()

	# A tap while they spin lands them all at once.
	GameSession.start_practice(SalpakanAI.Difficulty.EASY, PowerupLibrary.MODE_RANDOM)
	await frames(8)
	reels = _find(ui, "PowerupReels") as PowerupReels
	if reels:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		reels.call("_gui_input", tap)
		await frames(2)
		check(bool(reels.get("_done")), "a tap lands every reel at once")
		reels.call("_gui_input", tap)
		await frames(3)
		check(_find(ui, "PowerupReels") == null, "the next tap closes them")
	GameSession.leave()

	# Logged in: the full picker, and no reveal for picked hands.
	ApiManager.token = "reels-test"
	GameOptions.ask(ui, {"title": "Play vs General"}, func(_mode: String) -> void: pass)
	await frames(5)
	options = _find(ui, "GameOptions")
	toggles = options.get("_toggles") if options else {}
	check(toggles.has("select") and toggles.has("random"), "logged-in players keep Select and Random")
	ui.close_dialog()
	GameSession.start_practice(SalpakanAI.Difficulty.HARD, PowerupLibrary.MODE_SELECT)
	await frames(8)
	check(_find(ui, "PowerupReels") == null, "a hand you picked yourself isn't revealed")
	GameSession.leave()
	ApiManager.token = ""
	finish()


func _find(root: Node, cls: String) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == cls and not node.is_queued_for_deletion():
			return node
	return null
