extends "res://tests/StoreShots.gd"
## The store trailer's gameplay, played by a script at a fixed 30 fps (every run gives the same
## frames). tools/store/make_trailer.py records it and turns it into the trailer and the App Store
## previews: it cuts the take at the markers this prints ("MARK <name> <frame>"), lays the captions
## over it, adds the title and end cards and the game's own CC0 music. Offline like StoreShots (fake
## players, no server). The game's music is muted in the take (the trailer has one music track); the
## sounds of the moves, clashes and menus are kept.
## Movie Maker records the sound (and a small preview: it keeps the project's 1152x648 whatever the
## window), and --frames saves every frame at the window's full size as <dir>/f<frame>.jpg:
##   godot --path . --rendering-driver opengl3 --fixed-fps 30 --write-movie <dir>/take.avi res://tests/TrailerScene.tscn -- --api-url=http://127.0.0.1:9 --window=1920x1080 --frames=<dir>/frames
## Phone and tablet layouts (App Store previews) take --set=phone --css=932x430 (or tablet) like
## StoreShots, with a matching --window (the take's frames are the window's size).

const FIREBALL := "clip_wizard_fireball"  ## The Battle Clip the second clash plays.

var _frames_dir := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--window="):
			# Movie Maker starts at the project's window size; the take's frames follow the window.
			var w := arg.trim_prefix("--window=").split("x")
			get_window().size = Vector2i(int(w[0]), int(w[1]))
		elif arg.begins_with("--frames="):
			_frames_dir = arg.trim_prefix("--frames=")
		elif arg.begins_with("--set="):
			_set = arg.trim_prefix("--set=")
		elif arg.begins_with("--css="):
			var v := arg.trim_prefix("--css=").split("x")
			_css = Vector2(float(v[0]), float(v[1]))
	if ApiManager.base_url.rstrip("/") == ApiManager.DEFAULT_BASE_URL.rstrip("/"):
		print("REFUSED: run with -- --api-url=http://127.0.0.1:9 (the trailer never uses a server).")
		get_tree().quit(1)
		return
	if _frames_dir != "":
		DirAccess.make_dir_recursive_absolute(_frames_dir)
		RenderingServer.frame_post_draw.connect(_capture)
	Graphics.choice = "high"
	Graphics._loaded = true
	UiScale._text_size = "normal"
	Social.auto_connect = false
	Store.auto_restore = false
	seed(11)
	if _set in ["phone", "tablet"]:
		_layout = _set
	ApiManager.mock = _api
	await boot()
	_ui = main.get_node("UI")
	_sign_in()
	if _layout != "desktop":
		for connection: Dictionary in get_tree().root.size_changed.get_connections():
			var callback: Callable = connection["callable"]
			if callback.get_object() == _ui:
				get_tree().root.size_changed.disconnect(callback)
		get_tree().root.size_changed.connect(_force_layout)
		_force_layout()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	_own_looks()
	(Loadout.get("_owned") as Dictionary)["clip/" + FIREBALL] = true
	await _flyover()
	await _match()
	await _looks_reel()
	await _online()
	await _invite_reel()
	await _win()
	_mark("end")
	await frames(2)
	get_tree().quit()


## Saves the frame just drawn, at the window's size, named by its frame number (as the markers).
func _capture() -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_jpg("%s/f%08d.jpg" % [_frames_dir, Engine.get_frames_drawn()], 0.95)


## The frame Movie Maker is writing now (the take's frame number, from the first frame of the run).
func _mark(name: String) -> void:
	print("MARK %s %d" % [name, Engine.get_frames_drawn()])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Eases the camera's targets to a new view over `seconds` (the rig follows them smoothly).
func _glide(rig: CameraRig, to: Dictionary, seconds: float) -> void:
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for key: String in to:
		t.tween_property(rig, key, to[key], seconds)


# --- Segments ---------------------------------------------------------------------------------------

## The board alone in its castle arena, both armies set: the camera sweeps down to the front line.
func _flyover() -> void:
	_ui.show_screen("dashboard")
	await frames(2)
	_ui.close_dialog()
	_ui.visible = false
	var game := _ui.game
	var look := Loadout.complete(FeaturedBoards.look("fb_fantasy_kingdom"))
	game.set_showcase(look, look)
	game.board.sync_pieces(_armies("battle"))
	var rig := game.rig
	rig.attract = false
	rig.set("_target_yaw", -48.0)
	rig.set("_target_pitch", -52.0)
	rig.set("_target_distance", 19.0)
	rig.set("_target_pan", Vector2(0.0, 0.0))
	await _wait(1.2)  # Settles there before the take starts.
	_mark("flyover")
	_glide(rig, {"_target_yaw": -20.0, "_target_pitch": -19.0, "_target_distance": 10.0, "_target_pan": Vector2(0.0, 0.9)}, 5.5)
	await _wait(6.0)
	game.set_showcase({})
	_ui.visible = true


## A game against the General AI from the middle of the battle: a Spy ambush, the AI's answer, a
## Freeze card, and a General's charge with a Battle Clip.
func _match() -> void:
	_look_for("battle")
	Loadout.items["ambience"] = "none"
	GameSession._next_ai_loadout = Loadout.complete(FeaturedBoards.look("fb_royal_gold"))
	GameSession.start_practice(SalpakanAI.Difficulty.HARD, PowerupLibrary.MODE_SELECT)
	await frames(6)
	_ui.close_dialog()
	seed(21)
	GameSession.submit_setup(_formation())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board.is_animating(), 15.0)
	var arbiter: LocalArbiter = GameSession._arbiter
	arbiter.turn_deadline = arbiter.now() + 900.0
	arbiter.loadouts[W] = HAND.duplicate()
	arbiter.loadouts[B] = []  # The AI answers with moves only.
	_midgame(arbiter)
	var foe := _enemy_at(arbiter, Vector2i(3, 4), "G5")
	var low := _enemy_at(arbiter, Vector2i(2, 4), "SGT")
	_reload()
	await wait_until(func() -> bool: return not board.is_animating(), 8.0)
	_clock(38.0)
	await _wait(0.5)
	_mark("match")
	await _wait(2.2)  # Room for the caption before the action.
	# The Spy takes out their General.
	GameSession.request_move(arbiter.piece_at(Vector2i(3, 3))["id"], Vector2i(3, 3), Vector2i(3, 4))
	_mark("clash")
	await _wait(3.4)
	await wait_until(func() -> bool: return GameSession.is_my_turn() and not board.is_animating(), 10.0)
	_clock(34.0)
	await _wait(0.6)
	# A Freeze card on one of theirs.
	_mark("powerup")
	await _wait(1.9)
	var bar := _bar(_ui)
	if bar:
		bar._raise(bar._cards["freeze"])
		await _wait(1.3)
		bar._lower()
		bar._activate("freeze")
		await _wait(0.9)
		var fx := _ui.game.rules_fx()
		if not fx._valid.is_empty():
			fx._pick(fx._valid[min(3, fx._valid.size() - 1)])
		await _wait(2.0)
	# Their Sergeant meets your General, and the General's Battle Clip plays.
	await wait_until(func() -> bool: return GameSession.is_my_turn() and not board.is_animating(), 10.0)
	Loadout.items["clip"] = FIREBALL
	Loadout.items["clips"] = [FIREBALL]
	_ui.game.refresh_cosmetics()
	var general := arbiter.piece_at(Vector2i(2, 3))
	if not low.is_empty() and not general.is_empty() and arbiter.piece_at(Vector2i(2, 4)).get("id", "") == low["id"]:
		_clock(29.0)
		await _wait(0.4)
		_mark("clash2")
		GameSession.request_move(general["id"], Vector2i(2, 3), Vector2i(2, 4))
		await _wait(3.6)
	await wait_until(func() -> bool: return not board.is_animating(), 10.0)
	_mark("match_end")
	GameSession.leave()
	_ui.home()
	await frames(3)


## The enemy piece standing on `cell`, made the given rank (one is moved there if the square is empty).
func _enemy_at(arbiter: LocalArbiter, cell: Vector2i, rank: String) -> Dictionary:
	var piece := arbiter.piece_at(cell)
	if piece.is_empty() or piece["side"] != B:
		for p: Dictionary in arbiter.pieces.values():
			if p["side"] == B and p["rank"] != "FLG" and p["y"] >= 5:
				piece = p
				break
		if piece.is_empty():
			return {}
		arbiter._place(piece, cell)
	piece["rank"] = rank
	return piece


## My Board, trying on one look after another.
func _looks_reel() -> void:
	_look_for("my_board")
	_ui.show_screen("my_board")
	await frames(4)
	var screen: Screen = _ui.screen("my_board")
	screen.call("_switch", "chip")
	await _wait(1.0)
	_mark("looks")
	for slug: String in ["fb_lava_fire", "fb_cyber_neon", "fb_ocean_water", "fb_cute_candy", "fb_fantasy_kingdom"]:
		var look := Loadout.complete(FeaturedBoards.look(slug))
		for key: String in look:
			if key != "ui_theme":
				Loadout.items[key] = look[key]
		_ui.game.refresh_cosmetics()
		await _wait(1.25)
	_ui.home()
	await frames(3)


## Home: Ranked, Quick Match, Rooms and the chat, with a message arriving.
func _online() -> void:
	_look_for("dashboard")
	_ui.show_screen("dashboard")
	await frames(3)
	_ui.close_dialog()
	_go_live()
	await _wait(0.6)
	_mark("online")
	await _wait(1.6)
	var message := {"id": 700, "kind": "text", "created_at": "", "body": "Ranked match, anyone? ⚔️",
		"user": {"id": 77, "username": "TalaNgUmaga", "rank_tier": 7}}
	Social.call("_add_global", message)  # As if it came in over the realtime connection.
	await _wait(2.4)


## Your table, waiting for a friend with the invite link up.
func _invite_reel() -> void:
	_look_for("invite")
	GameSession.kind = GameSession.Kind.ONLINE
	GameSession.match_view = {"id": 88, "status": "waiting", "your_side": "white", "turn": "white", "room_name": "Private game",
		"players": {"white": {"id": ME, "username": "KapitanTikbalang", "rank_tier": 5, "xp": 1820, "elo": 1342}}, "pieces": []}
	GameSession.match_loaded.emit(GameSession.match_view)
	await frames(3)
	var hud: Screen = _ui.screen("hud")
	var share := _find_script(hud, "res://ui/hud/RoomShareWidget.gd")
	if share:
		share.call("_refresh")
	hud.call("_refresh")
	await _wait(0.8)
	_mark("invite")
	await _wait(3.2)
	GameSession.kind = GameSession.Kind.NONE
	GameSession.match_view = {}
	_ui.back_to_menu()
	await frames(5)


## A win: the victory finale, then the rewards card.
func _win() -> void:
	_look_for("victory")
	GameSession.start_practice(SalpakanAI.Difficulty.HARD, PowerupLibrary.MODE_SELECT)
	await frames(6)
	_ui.close_dialog()
	GameSession.submit_setup(_formation())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board.is_animating(), 15.0)
	GameSession._ai_arbiter = GameSession._arbiter
	await _wait(0.5)
	_mark("victory")
	GameSession._emit_finished({"winner": GameSession.my_side(), "end_reason": "flag_captured", "pieces": [], "clashes": []})
	await _wait(8.0)
	GameSession._ai_arbiter = null
