extends "res://tests/EconomyShots.gd"
## Renders for the store listings (store_kits/, tools/store/README.md): the game's own screens with
## fake players and no server, at the sizes the stores ask for. tools/store/compose.py turns them
## into the store art. Every run is offline: pass --api-url=http://127.0.0.1:9 so nothing loads this
## PC's login or reaches the live game. Real renderer, one set per run:
##   godot --path . --rendering-driver opengl3 --resolution 1920x1080 res://tests/StoreShots.tscn -- --api-url=http://127.0.0.1:9 --out=<dir> --set=desktop
##   ... --resolution 2330x1075 ... -- ... --set=phone --css=932x430      (phone layout, 2.5x pixels)
##   ... --resolution 1856x1392 ... -- ... --set=tablet --css=1376x1032   (tablet layout)
##   ... --resolution 1280x720 ... -- ... --set=looks --size=3840x2160    (3D board only, any size)
## --only=<name>[,<name>...] renders a subset. Nothing is saved to this PC's settings or loadout that
## the run doesn't put back.

const W := Ranks.WHITE
const B := Ranks.BLACK
## Players in the fake leaderboards and chat (made-up names).
const STORE_NAMES := ["MayumiPH", "Kidlat23", "TalaNgUmaga", "Bagwis", "SalpakQueen", "Kalabaw_Kid", "LakanDiwa",
	"AgilaNgNorte", "ApoyAtTubig", "BantayBuhangin", "Mangyan_Mage", "PusoNgAlcala", "Sinigang_Supreme",
	"TaongBundok", "SpyNiJuan", "bayani_09", "Alon_Dagat", "Sampaguita88", "BahayKubo", "Tarsier_Tactics"]
const HAND := ["spy_card", "freeze", "fortify", "smoke_screen", "counterspell"]

var _set := "desktop"
var _layout := "desktop"  # desktop | phone | tablet: the interface the shots show.
var _css := Vector2.ZERO  # The device size in CSS pixels (phone and tablet layouts).
var _size := Vector2i(3840, 2160)  # --set=looks: the render size.
var _ui: UIRoot


func _ready() -> void:
	_out = "user://store_shots"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--set="):
			_set = arg.trim_prefix("--set=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--css="):
			var v := arg.trim_prefix("--css=").split("x")
			_css = Vector2(float(v[0]), float(v[1]))
		elif arg.begins_with("--size="):
			var s := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(s[0]), int(s[1]))
	DirAccess.make_dir_recursive_absolute(_out)
	if ApiManager.base_url.rstrip("/") == ApiManager.DEFAULT_BASE_URL.rstrip("/"):
		print("REFUSED: run with -- --api-url=http://127.0.0.1:9 (the shots never use a server).")
		get_tree().quit(1)
		return
	# In memory only: the store shots don't depend on this PC's settings.
	Graphics.choice = "high"  # Players pick High in Settings on phones too.
	Graphics._loaded = true
	UiScale._text_size = "normal"
	Social.auto_connect = false
	Store.auto_restore = false
	seed(11)
	if _set == "looks":
		await _looks()
		finish()
		return
	if _set in ["phone", "tablet"]:
		_layout = _set
	ApiManager.mock = _api
	await boot()
	_ui = main.get_node("UI")
	_prefix = ""
	_sign_in()
	if _layout != "desktop":
		# UIRoot sizes the interface for the window whenever it changes; here the layout is the
		# device's instead, so its handler makes way for _force_layout.
		for connection: Dictionary in get_tree().root.size_changed.get_connections():
			var callback: Callable = connection["callable"]
			if callback.get_object() == _ui:
				get_tree().root.size_changed.disconnect(callback)
		get_tree().root.size_changed.connect(_force_layout)
		_force_layout()
	match _set:
		"probe":
			await _probe()
		_:
			await _store_set()
	ApiManager.token = ""
	ApiManager.user = {}
	print("\n%d screenshots in %s" % [_shots, ProjectSettings.globalize_path(_out)])
	finish()


# --- The fake account and server ----------------------------------------------------------------

func _sign_in() -> void:
	ApiManager.token = "store-shots"  # Never saved: the session file is only written on a real login.
	ApiManager.user = {"id": ME, "username": "KapitanTikbalang", "credits": 4850}
	_fake_pictures()
	_profile = _fake_profile()
	_profile["title"] = "Shadow Assassin"
	Profile.mock = _mock
	Profile._set_data(_profile.duplicate(true), true)
	Profile.tiers = _fake_tiers()
	Economy.mock = _economy
	_daily = _fake_daily(true)  # Claimed already: no calendar popping up over the shots.
	_missions = _fake_missions()
	ServerConfig.values["dashboard_theme"] = "classic"
	ServerConfig.values["dashboard_palette"] = null
	ServerConfig.values["season"] = null  # Store art stays evergreen: no holiday offers.
	ServerConfig.values["maintenance_message"] = ""
	Social.global_messages.clear()
	var lines := ["Who's up for a ranked match? ⚔️", "GG! That Spy ambush was wild 😂", "Rematch tonight? 🔥",
		"Just made Major! 🎖️", "Anyone from Cebu? Let's play!", "My Flag ran all the way home 🏁",
		"New board looks so good ✨", "Boot Camp helped a lot, thanks!"]
	for i in lines.size():
		Social.global_messages.append({"id": 600 + i, "kind": "text", "created_at": "",
			"user": {"id": 30 + i, "username": STORE_NAMES[(i * 3) % STORE_NAMES.size()], "rank_tier": (i * 2 + 3) % 12},
			"body": lines[i]})


## Every other request answers at once (nothing goes over the network).
func _api(method: int, path: String, body: Variant) -> Dictionary:
	var res := _mock(method, path, body)
	if res.ok:
		return res
	res = _economy(method, path, body)
	if res.ok:
		return res
	return {"ok": false, "status": 503, "data": {}, "error": "Offline (store shots)."}


func _fake_player(i: int, xp: int, wins: int) -> Dictionary:
	var entry: Dictionary = super(i, xp, wins)
	entry["username"] = STORE_NAMES[i % STORE_NAMES.size()]
	return entry


# --- Layouts --------------------------------------------------------------------------------------

## Phone and tablet layouts at more pixels than the device has: the window is the device's CSS size
## times a scale, and the interface is sized as UiScale would on that device (its kind and factor),
## so the layout is the device's and only the pixel count grows.
func _force_layout() -> void:
	if _css == Vector2.ZERO:
		return
	var fit := minf(_css.x / UiScale.BASE.x, _css.y / UiScale.BASE.y)
	var target := UiScale.TABLET_CSS_PER_UI
	if _layout == "phone":
		target = UiScale.phone_css_per_ui(_css)
	var factor := clampf(target / maxf(fit, 0.01), 1.0, UiScale.MAX_FACTOR)
	if UiScale.kind == _layout and is_equal_approx(get_tree().root.content_scale_factor, factor):
		return
	UiScale.kind = _layout
	UiScale.factor = factor
	get_tree().root.content_scale_factor = factor
	UiScale.signals().changed.emit()
	SafeArea.apply(get_tree())
	_ui.apply_ui_theme(AppTheme.theme_id, false)  # Rebuilds the screens for the new size.


func _probe() -> void:
	print("window ", get_window().size, " content scale ", get_tree().root.content_scale_factor, " kind ", UiScale.kind)
	_ui.show_screen("dashboard")
	await _snap("probe_dashboard", 1.5)


# --- The shots --------------------------------------------------------------------------------------

## Which Featured Board each shot wears: [yours, your opponent's] ("" is the default look), so the
## set shows a few of the looks the shop sells.
const SHOT_LOOKS := {
	"dashboard": ["fb_fantasy_kingdom", ""],
	"leaderboard": ["fb_fantasy_kingdom", ""],
	"my_board": ["fb_lava_fire", ""],
	"bootcamp": ["", ""],
	"invite": ["fb_treasure_seas", ""],
	"battle": ["fb_fantasy_kingdom", "fb_royal_gold"],
	"battle_tilt": ["fb_cyber_neon", "fb_lava_fire"],
	"powerups": ["fb_ocean_water", "fb_treasure_seas"],
	"controller": ["fb_space_opera", "fb_ice_snow"],
	"clash": ["fb_fantasy_kingdom", "fb_royal_gold"],
	"victory": ["fb_new_year", "fb_fantasy_kingdom"],
}
const CLEAR_SKY := ["battle", "clash", "powerups", "controller"]


func _store_set() -> void:
	_own_looks()
	if _wanted("dashboard"):
		_look_for("dashboard")
		_ui.show_screen("dashboard")
		await frames(3)
		_ui.close_dialog()
		_go_live()
		await frames(5)
		_spotlight_theme()
		await _snap("dashboard", 2.0)
	if _wanted("leaderboard"):
		_look_for("leaderboard")
		_ui.show_screen("leaderboard", {"tab": "near"})
		_spotlight_theme()  # The home shows behind the rankings.
		await _snap("leaderboard", 1.2)
	if _wanted("my_board"):
		await _my_board()
	if _wanted("bootcamp"):
		await _bootcamp()
	if _wanted("invite"):
		await _invite()
	if _wanted_any(["battle", "battle_tilt", "powerups", "clash", "victory", "controller"]):
		await _battle()


## My Board wearing a whole Featured Board, the locker on its chips.
func _my_board() -> void:
	_look_for("my_board")
	_ui.show_screen("my_board")
	await frames(4)
	var screen: Screen = _ui.screen("my_board")
	screen.call("_switch", "chip")
	await _snap("my_board", 2.2)
	_ui.home()
	await frames(3)


func _bootcamp() -> void:
	_look_for("bootcamp")
	GameSession.start_lesson("ranks")
	await _settle()
	GameSession.tutorial.next_pressed()
	await _settle()
	await _snap("bootcamp", 1.0)
	GameSession.leave()
	_ui.home()
	await frames(3)


## Your table is open and waiting: the invite link widget under the turn banner.
func _invite() -> void:
	_look_for("invite")
	GameSession.kind = GameSession.Kind.ONLINE
	GameSession.match_view = {"id": 88, "status": "waiting", "your_side": "white", "turn": "white", "room_name": "Private game",
		"players": {"white": {"id": ME, "username": "KapitanTikbalang", "rank_tier": 5, "xp": 1820, "elo": 1342}}, "pieces": []}
	GameSession.match_loaded.emit(GameSession.match_view)  # The board and the HUD take the table.
	await frames(3)
	var hud: Screen = _ui.screen("hud")
	var share := _find_script(hud, "res://ui/hud/RoomShareWidget.gd")
	if share:
		share.call("_refresh")
	hud.call("_refresh")
	GameSession._announce_status()  # The waiting room's own line, not the last match's.
	await _snap("invite", 1.6)
	GameSession.kind = GameSession.Kind.NONE
	GameSession.match_view = {}
	_ui.back_to_menu()
	await frames(5)


## A practice game against the General AI, staged mid-battle: pieces advanced and fallen on both
## sides, a hand of powerups; then a powerup aimed, the controller pointer, a clash and a win. The AI
## is held still while the shots are staged.
func _battle() -> void:
	_look_for("battle")
	GameSession._next_ai_loadout = Loadout.complete(FeaturedBoards.look(SHOT_LOOKS["battle"][1]))
	GameSession.start_practice(SalpakanAI.Difficulty.HARD, PowerupLibrary.MODE_SELECT)
	await frames(6)
	_ui.close_dialog()
	seed(21)
	GameSession.submit_setup(_formation())
	await wait_until(func() -> bool: return GameSession.status() == "active" and not board.is_animating(), 12.0)
	await get_tree().create_timer(1.5).timeout
	var arbiter: LocalArbiter = GameSession._arbiter
	GameSession._ai_arbiter = arbiter  # Holds the AI still.
	arbiter.turn_deadline = arbiter.now() + 900.0
	arbiter.loadouts[W] = HAND.duplicate()
	_midgame(arbiter)
	_reload()
	await wait_until(func() -> bool: return not board.is_animating(), 6.0)
	if _wanted("battle"):
		_clock(31.0)
		await _snap("battle", 2.0)
	if _wanted("battle_tilt"):
		_look_for("battle_tilt")
		var rig := _ui.game.rig
		rig.set("_target_yaw", 14.0)
		rig.set("_target_pitch", -36.0)
		rig.set("_target_distance", 11.0)
		rig.set("_target_pan", Vector2(0.0, 0.6))
		_clock(27.0)
		await _snap("battle_tilt", 2.6)
		rig.reset_view()
		await get_tree().create_timer(1.0).timeout
	var bar := _bar(_ui)
	if _wanted("powerups") and bar:
		_look_for("powerups")
		_clock(36.0)
		var card: PowerupCard = bar._cards["fortify"]
		bar._raise(card)
		await _snap("powerups_card", 1.6)
		bar._lower()
		bar._activate("freeze")
		await _snap("powerups", 0.8)
		_ui.game.rules_fx().cancel_targeting()
		await frames(5)
	if _wanted("clash"):
		_look_for("clash")
		await _clash(arbiter)
	if _wanted("controller"):
		_look_for("controller")
		_clock(33.0)
		await _controller()
	if _wanted("victory"):
		_look_for("victory")
		await get_tree().create_timer(1.0).timeout
		await _victory()
	GameSession._ai_arbiter = null
	GameSession.leave()
	_ui.home()
	await frames(5)


## The formation the shots deploy: the Flag at the back, generals and the spies up front.
func _formation() -> Array:
	var spots := {
		"FLG": Vector2i(4, 0), "SPY": [Vector2i(3, 2), Vector2i(6, 2)], "G5": Vector2i(4, 2), "G4": Vector2i(2, 2),
		"G3": Vector2i(7, 1), "G2": Vector2i(1, 1), "G1": Vector2i(5, 1), "COL": Vector2i(5, 2), "LTC": Vector2i(0, 2),
		"MAJ": Vector2i(8, 2), "CPT": Vector2i(1, 2), "1LT": Vector2i(2, 1), "2LT": Vector2i(6, 1), "SGT": Vector2i(7, 2),
		"PVT": [Vector2i(0, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(8, 1), Vector2i(3, 0), Vector2i(5, 0)],
	}
	var out: Array = []
	for rank: String in spots:
		var cells: Array = spots[rank] if spots[rank] is Array else [spots[rank]]
		for cell: Vector2i in cells:
			out.append({"rank": rank, "x": cell.x, "y": cell.y})
	return out


## Mid-game: both armies have pushed into the middle rows and lost a few pieces.
func _midgame(arbiter: LocalArbiter) -> void:
	var moves := {W: [[Vector2i(4, 2), Vector2i(4, 4)], [Vector2i(3, 2), Vector2i(3, 3)], [Vector2i(6, 2), Vector2i(6, 3)],
		[Vector2i(2, 2), Vector2i(2, 3)], [Vector2i(7, 2), Vector2i(7, 4)], [Vector2i(1, 2), Vector2i(1, 3)]],
		B: [[Vector2i(4, 5), Vector2i(5, 4)], [Vector2i(2, 5), Vector2i(2, 4)], [Vector2i(6, 5), Vector2i(6, 4)],
		[Vector2i(0, 5), Vector2i(0, 4)], [Vector2i(8, 5), Vector2i(8, 3)]]}
	var fallen := {W: [Vector2i(0, 2), Vector2i(8, 2), Vector2i(3, 1)], B: [Vector2i(1, 5), Vector2i(3, 5), Vector2i(7, 5), Vector2i(5, 6)]}
	for side: String in fallen:
		for cell: Vector2i in fallen[side]:
			var piece := arbiter.piece_at(cell)
			if not piece.is_empty() and piece["side"] == side and piece["rank"] != "FLG":
				arbiter.pieces.erase(piece["id"])
				arbiter._eliminated.append(piece.duplicate())
	for side: String in moves:
		for pair: Array in moves[side]:
			var piece := arbiter.piece_at(pair[0])
			if not piece.is_empty() and piece["side"] == side and arbiter.piece_at(pair[1]).is_empty():
				arbiter._place(piece, pair[1])
	arbiter.move_number = 23


## Your Spy (beside their piece in the middle) attacks: the clash clip, then the board's kill effect.
func _clash(arbiter: LocalArbiter) -> void:
	var spy := arbiter.piece_at(Vector2i(3, 3))
	var target_cell := Vector2i(3, 4)
	var foe := arbiter.piece_at(target_cell)
	if spy.is_empty() or spy["rank"] != "SPY":
		print("clash: no spy at 3,3")
		return
	if foe.is_empty():
		# Bring one of theirs down to meet it: their General, or any piece made one.
		for p: Dictionary in arbiter.pieces.values():
			if p["side"] == B and p["rank"] != "FLG" and (foe.is_empty() or p["rank"] == "G5"):
				foe = p
		if foe.is_empty():
			return
		arbiter._place(foe, target_cell)
	foe["rank"] = "G5"
	_reload()
	await wait_until(func() -> bool: return not board.is_animating(), 6.0)
	_clock(29.0)
	await get_tree().create_timer(0.8).timeout
	arbiter.loadouts[B] = []  # The AI answers with a move only (no powerup notice over the shot).
	GameSession._ai_arbiter = null  # Lets the move through (the AI then takes its turn).
	GameSession.request_move(spy["id"], Vector2i(3, 3), target_cell)
	var start := Time.get_ticks_msec()
	for at: float in [0.35, 0.55, 0.8, 1.1, 1.5, 1.9, 2.4, 2.9, 3.4, 4.0]:
		var wait := at - (Time.get_ticks_msec() - start) / 1000.0
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
		await _snap("clash_%02d" % int(at * 10), 0.0)
	await wait_until(func() -> bool: return GameSession.is_my_turn() and not board.is_animating(), 10.0)
	await get_tree().create_timer(1.0).timeout
	GameSession._ai_arbiter = arbiter


## The controller pointer over the board, with its one-line hint.
func _controller() -> void:
	var cursor: GamepadCursor = null
	for node: Node in main.get_children():
		if node is GamepadCursor:
			cursor = node
	if cursor == null:
		return
	cursor.call("_activate")
	# A picks up the General in the middle; the pointer heads for a square it can move to.
	cursor.call("_move_to", get_viewport().get_final_transform() * screen_of(Vector2i(4, 4), 0.4))
	await frames(4)
	cursor.call("_click", true)
	await frames(3)
	cursor.call("_click", false)
	await frames(4)
	cursor.call("_move_to", get_viewport().get_final_transform() * screen_of(Vector2i(4, 5)))
	await _snap("controller", 1.2)
	cursor.call("_deactivate")
	await frames(3)


## A win: the victory finale, then the game-over card with the rewards.
func _victory() -> void:
	_finish_win()
	await _snap("victory_finale", 1.2)
	await _snap("victory", 2.4)
	_ui.close_dialog()


## Ends the practice game as a win the way the arbiter does (the enemy Flag taken): the view turns
## "finished", so the HUD shows the result line, the ranks are revealed, and the victory finale
## and the rewards card follow.
func _finish_win() -> void:
	var arbiter: LocalArbiter = GameSession._arbiter
	arbiter.winner = GameSession.my_side()
	arbiter.end_reason = "flag_captured"
	GameSession._practice_load("finished", GameSession.version + 1)


# --- The board alone (key art, collages) -----------------------------------------------------------

## [file, my look, rival look, yaw, pitch, distance, pan x, pan y, armies ("full" | "battle"),
##  screen shift x, screen shift y]. The key art (key_*) is one scene framed for each shape: render
## key_wide and key_right at 16:9, key_tall at 2:3 and key_hero at 3840x1240 (--only and --size).
const LOOK_SHOTS := [
	["key_wide", "fb_fantasy_kingdom", "fb_fantasy_kingdom", -22.0, -20.0, 10.5, 0.0, 0.9, "battle", 0.0, 0.12],
	["key_right", "fb_fantasy_kingdom", "fb_fantasy_kingdom", -22.0, -20.0, 10.5, 0.0, 0.9, "battle", 0.2, 0.06],
	["key_tall", "fb_fantasy_kingdom", "fb_fantasy_kingdom", -14.0, -26.0, 16.0, 0.0, 0.9, "battle", 0.0, 0.16],
	["key_hero", "fb_fantasy_kingdom", "fb_fantasy_kingdom", -6.0, -15.0, 8.6, 0.0, 1.0, "battle", 0.0, 0.0],
]
const LOOK_GALLERY := ["fb_fiesta", "fb_summer", "fb_cyber_neon", "fb_fantasy_kingdom", "fb_ocean_water", "fb_lava_fire",
	"fb_philippine_myths", "fb_kalayaan", "fb_cute_candy", "fb_space_opera", "fb_treasure_seas", "fb_ice_snow"]


func _looks() -> void:
	var vp := SubViewport.new()
	vp.size = _size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var game: Game3D = load("res://scenes/game/Game3D.tscn").instantiate()
	vp.add_child(game)
	await frames(4)
	vp.msaa_3d = Viewport.MSAA_4X  # A still for key art: smoother edges than the game's 2x.
	var rig := game.rig
	rig.attract = false
	var specs: Array = []
	for spec: Array in LOOK_SHOTS:
		specs.append(spec)
	for slug: String in LOOK_GALLERY:
		specs.append(["look_" + slug.trim_prefix("fb_"), slug, slug, -20.0, -34.0, 15.0, 0.0, 0.3, "full"])
	for spec: Array in specs:
		if not _wanted(spec[0]):
			continue
		var mine := Loadout.complete(FeaturedBoards.look(spec[1]))
		var rival := Loadout.complete(FeaturedBoards.look(spec[2]))
		if str(spec[0]).begins_with("key_"):
			mine["ambience"] = "none"  # Nothing flying half in, half out of the key art.
			rival["ambience"] = "none"
		game.set_showcase(mine, rival)
		game.board.sync_pieces(_armies(spec[8]))
		rig.set("_target_yaw", spec[3])
		rig.set("_target_pitch", spec[4])
		rig.set("_target_distance", spec[5])
		rig.set("_target_pan", Vector2(spec[6], spec[7]))
		rig.screen_shift = Vector2(spec[9], spec[10]) if spec.size() > 10 else Vector2.ZERO
		await get_tree().create_timer(3.2).timeout
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s.png" % [_out, spec[0]])
		_shots += 1
		print("saved ", spec[0])
	vp.queue_free()


## Both armies: "full" at their start lines, "battle" with the front lines met in the middle.
func _armies(kind: String) -> Array:
	seed(5)
	var pieces: Array = []
	var taken := {}
	for side: String in [W, B]:
		var formation := Ranks.random_formation(side)
		for i in formation.size():
			var f: Dictionary = formation[i]
			var cell := Vector2i(f["x"], f["y"])
			if kind == "battle":  # Every other piece of each front line steps into the middle.
				if side == W and cell.y == 2 and cell.x % 2 == 0:
					cell.y = 3
				elif side == B and cell.y == 5 and cell.x % 2 == 1:
					cell.y = 4
			if taken.has(cell):
				continue
			taken[cell] = true
			pieces.append({"id": "%s_%d" % [side, i], "side": side, "x": cell.x, "y": cell.y,
				"rank": f["rank"] if side == W else null})
	return pieces


# --- Helpers ----------------------------------------------------------------------------------------

## Dresses both sides for a shot (SHOT_LOOKS), in memory: the saved loadout is left alone.
func _look_for(shot: String) -> void:
	var pair: Array = SHOT_LOOKS.get(shot, ["", ""])
	var mine := Loadout.complete(FeaturedBoards.look(pair[0]) if FeaturedBoards.exists(pair[0]) else {})
	for key: String in mine:
		if key != "ui_theme":
			Loadout.items[key] = mine[key]
	if shot in CLEAR_SKY:
		Loadout.items["ambience"] = "none"  # Nothing flying across the board in the shot.
	if GameSession.has_match() and FeaturedBoards.exists(pair[1]):
		_ui.game.set("_opponent_loadout", Loadout.complete(FeaturedBoards.look(pair[1])))
	_ui.game.refresh_cosmetics()


## The account owns every piece of the Featured Boards in the shots (the locker shows them).
func _own_looks() -> void:
	var owned: Dictionary = Loadout.get("_owned")
	var slugs: Array = LOOK_GALLERY.duplicate()
	for pair: Array in SHOT_LOOKS.values():
		slugs.append_array(pair)
	for slug: String in slugs:
		if FeaturedBoards.exists(slug):
			for item: Array in FeaturedBoards.items(slug):
				owned["%s/%s" % [item[0], item[1]]] = true


## The turn clock as a player sees it mid-turn (the arbiter's own clock is held far off).
func _clock(seconds: float) -> void:
	GameSession.deadline = GameSession.now_unix() + seconds
	GameSession._turn_total = 45.0
	GameSession.timer_changed.emit()


## The global chat shows LIVE, as it does when connected.
## The home's Shop Spotlight on a theme, held still: store screenshots show no prices (the other
## spotlights show one) and no "Free". Always Buhay Pinoy, not the theme of the day: the same
## picture whatever day the shots are taken.
func _spotlight_theme() -> void:
	for node: Node in _ui.find_children("*", "PanelContainer", true, false):
		if node is ShopSpotlightPanel and (node as Control).is_visible_in_tree():
			var panel := node as ShopSpotlightPanel
			for i in panel.spots.size():
				if str(panel.spots[i].get("key", "")).begins_with("theme/"):
					panel.spots[i] = panel.call("_theme_spot", "pinoy_life")
					panel.index = -1  # So the picture is made again.
					panel.call("_show", i)
					break
			(panel.get("_timer") as Timer).stop()


func _go_live() -> void:
	var subscribed: Variant = ReverbManager.get("_subscribed")
	if subscribed is Dictionary:
		(subscribed as Dictionary)[Social.GLOBAL_CHANNEL] = true
	elif subscribed is Array:
		(subscribed as Array).append(Social.GLOBAL_CHANNEL)
	Social.live_changed.emit(true)


func _wanted_any(names: Array) -> bool:
	return names.any(func(n: String) -> bool: return _wanted(n))


func _find_script(root: Node, path: String) -> Node:
	for node in root.find_children("*", "", true, false):
		if node.get_script() and node.get_script().resource_path == path:
			return node
	return null


func _bar(ui: UIRoot) -> Node:
	for node in ui.screen("hud").find_children("*", "VBoxContainer", true, false):
		if node.has_method("_activate"):
			return node
	return null


func _reload() -> void:
	GameSession._practice_load("active", GameSession.version)


func _settle() -> void:
	await frames(2)
	await wait_until(func() -> bool:
		var run := GameSession.tutorial
		if run == null:
			return true
		var ready_turn := GameSession.status() == "setup" or GameSession.is_my_turn()
		return not run.waiting and ready_turn and not board.is_animating(), 12.0)
	await frames(2)


func _snap(file: String, wait := 0.6) -> void:
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, file])
	_shots += 1
	print("saved %s (%s, ui %.2f, %s)" % [file, UiScale.kind, get_tree().root.content_scale_factor, get_viewport().get_visible_rect().size])
