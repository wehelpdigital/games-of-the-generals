extends Node
## Bakes the shop's item pictures into res://assets/shop_thumbs/<category>/<slug>.webp (read by
## ShopThumbs): a 2:1 still for every item, and for animated categories a strip of 8 frames. Each
## item is staged on the real board (Game3D in its own world) with a camera that suits it, rendered
## at two to three times the size and scaled down, so the pictures stay crisp on big and high-DPI
## screens. Re-run after adding or changing items, then publish them to the website
## (tools/publish_thumbs.py) and re-import:
##   godot --path . --rendering-driver opengl3 --resolution 480x240 res://tests/ThumbnailBaker.tscn -- --bake [--only=<category>] [--slug=<slug>[,<slug>...]] [--prefix=<slug prefix>] [--quality=<0..1>] [--seasonal] [--missing]
## `--slug` takes several slugs and `--prefix` a whole family (e.g. topper_country_), so a big batch is
## one run; `--quality` overrides the stills' WebP quality (simple pictures like flags stay small);
## `--contrast=<1.2>` makes the pictures punchier (contrast and saturation) for effects that read faint.
## `--featured` bakes the Featured Boards' whole-board pictures instead (featured/<slug>.webp).
##   godot --headless --path . --import

const OUT := "res://assets/shop_thumbs"
const STILL := Vector2i(512, 256)
const FRAME := Vector2i(320, 160)
const RENDER := Vector2i(1024, 512)
const FEATURED := Vector2i(960, 480)  ## Featured Boards: a bigger picture of the whole board.
const FEATURED_RENDER := Vector2i(1920, 960)
const CLIP_RENDER := Vector2i(640, 320)  ## Battle Clips: a smaller canvas so the badges fill it.
const STILL_QUALITY := 0.86
const CLIP_QUALITY := 0.8

var _view: SubViewport
var _game: Game3D
var _camera: Camera3D
var _only := ""
var _slug := ""
var _slugs: Array = []  # --slug=a,b,c
var _prefix := ""  # --prefix: every slug that starts with it.
var _quality := -1.0  # --quality: the stills' WebP quality instead of STILL_QUALITY.
var _contrast := 1.0  # --contrast: contrast and saturation boost for the saved pictures.
## Finales whose effects are small: their pictures come in closer.
const CLOSE_FINALES := ["finale_fizz", "finale_gift_pop", "finale_wave", "finale_take_a_bow", "finale_zombie_shuffle", "finale_vanish"]
var _count := 0
var _seasonal := false  # --seasonal: only the holiday collections' items.
var _missing := false  # --missing: only items without a picture yet.
var _featured := false  # --featured: the Featured Boards' pictures.
var _clip_layer: CanvasLayer  # Battle Clips: the VS cut-in drawn over the board.


func _ready() -> void:
	var bake := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--bake":
			bake = true
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--slug="):
			_slug = arg.trim_prefix("--slug=")
			_slugs = Array(_slug.split(","))
		elif arg.begins_with("--prefix="):
			_prefix = arg.trim_prefix("--prefix=")
		elif arg.begins_with("--quality="):
			_quality = float(arg.trim_prefix("--quality="))
		elif arg.begins_with("--contrast="):
			_contrast = float(arg.trim_prefix("--contrast="))
		elif arg == "--seasonal":
			_seasonal = true
		elif arg == "--missing":
			_missing = true
		elif arg == "--featured":
			_featured = true
	if not bake:
		print("Pass --bake to (re)write the shop thumbnails.")
		get_tree().quit()
		return
	_view = SubViewport.new()
	_view.size = RENDER
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_game = load("res://scenes/game/Game3D.tscn").instantiate()
	_view.add_child(_game)
	await get_tree().process_frame
	_game.rig.set_process(false)  # The baker places the camera itself.
	_camera = _game.rig.camera
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	AmbienceFX.reduced = false
	if _featured:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s/featured" % OUT))
		for slug: String in FeaturedBoards.all():
			if _slugs.is_empty() or slug in _slugs:
				await _bake_featured(slug)
		print("baked %d pictures" % _count)
		get_tree().quit()
		return
	for entry: Dictionary in CosmeticCatalog.CATEGORIES:
		var category: String = entry["key"]
		if _only != "" and category != _only:
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s/%s" % [OUT, category]))
		for slug: String in CosmeticCatalog.slugs(category):
			if not _slugs.is_empty() and not slug in _slugs:
				continue
			if _prefix != "" and not slug.begins_with(_prefix):
				continue
			if _seasonal and str(CosmeticCatalog.info(category, slug).get("season", "")) == "":
				continue
			if _missing and FileAccess.file_exists("%s/%s/%s.webp" % [OUT, category, slug]):
				continue
			await _bake(category, slug)
	print("baked %d pictures" % _count)
	get_tree().quit()


func _bake(category: String, slug: String) -> void:
	if category == "ui_theme":
		await _bake_ui_theme(slug)
		return
	var look := Loadout.complete({})
	var one := [{"id": "a", "side": Ranks.WHITE, "x": 4, "y": 2, "rank": "G5"}]
	var pieces: Array = one
	match category:
		"topper":
			look["toppers"] = {"slots": [_topper_slot(slug)]}
			pieces = []
		"decor":
			look["decors"] = {"items": [{"slug": slug, "zone": "L", "u": 0.75, "v": 0.5}]}  # Out from the board, so its rim stays out of the picture.
			pieces = []
		"taunt":
			pieces = _crowd()
		"icons":
			pieces = _row()
		"board", "territory", "glow", "arena":
			pieces = _row()
		"kill":
			pieces = [{"id": "hero", "side": Ranks.WHITE, "x": 3, "y": 4, "rank": "G5"},
				{"id": "foe", "side": Ranks.BLACK, "x": 4, "y": 4, "rank": null}]
		"ambience", "clip":
			pieces = _row()
		"finale", "entrance":
			pieces = _army()
	_view.size = CLIP_RENDER if category == "clip" else RENDER
	if look.has(category):
		look[category] = slug
	if Loadout.POOLS.has(category):
		look[Loadout.POOLS[category]] = [slug]  # Kills and clips play from the worn mix: just this one.
	_game.set_showcase(CosmeticCatalog.dress_with_pair(look, category, slug), Loadout.complete({}))
	_game.board.set_mode(Board3D.Mode.SPECTATE, Ranks.WHITE, false)
	_game.board.sync_pieces(pieces)
	_frame_camera(category, slug)
	await _wait(0.6 if category in ["arena", "ambience"] else 0.35)
	if category == "ambience":
		# Flocks cross the sky every few seconds: start this one mid-crossing.
		var fx: Node = _game.board.get("_ambience_nodes").get(Ranks.WHITE)
		if fx != null and fx.get("_flock_time") != null:
			fx.set("_flock_start", float(fx.get("_time")) - float(fx.get("_flock_time")) * 0.35)
		if fx != null and slug in ["ambience_army_march", "ambience_parade", "ambience_villagers",
				"ambience_jeepney_traffic", "ambience_penguin_parade", "ambience_ant_trail", "ambience_dragon_dance", "ambience_higantes", "ambience_turkey_stroll",
				"ambience_gondola_glide", "ambience_toy_railway", "ambience_sheep_stroll", "ambience_camel_caravan", "ambience_lemur_leap", "ambience_gelada_troop", "ambience_guinea_fowl", "ambience_meerkat_watch", "ambience_danfo_dash", "ambience_zebra_trot", "ambience_market_donkeys", "ambience_sea_turtles", "ambience_kiwi_trot", "ambience_kangaroo_hop", "ambience_moose_wander", "ambience_hayride", "ambience_colectivos", "ambience_llama_trek"]:
			fx.set("_time", 7.0)  # Walkers: well along the rim instead of just popping in.
	if not ShopThumbs.is_clip(category):
		_save(_grab(STILL), category, slug)
		return
	# Clips: start the demo, then grab frames at set moments. Frame ShopThumbs.POSTER (the card's
	# still) always lands on the peak: the explosion, the splat, the prop at full size.
	var times: Array[float] = []
	for i in ShopThumbs.FRAMES:
		times.append(i * (0.3 if category == "ambience" else 0.12))
	match category:
		"move":
			# One sideways step in the style, caught from lift-off to landing (the peak on the poster).
			_game.board.apply_move_result({"piece_id": "a", "from": {"x": 4, "y": 2}, "to": {"x": 5, "y": 2}, "clash": null})
			var span := MoveStyles.duration(slug, 1.0, false) if slug != MoveStyles.DEFAULT else MoveStyles.budget(1.0, false)
			for i in ShopThumbs.FRAMES:
				times[i] = 0.03 + i * span / float(ShopThumbs.FRAMES - 1) * 0.92
		"trail":
			_game.board.apply_move_result({"piece_id": "a", "from": {"x": 4, "y": 2}, "to": {"x": 5, "y": 2}, "clash": null})
			_game.board.apply_move_result({"piece_id": "a", "from": {"x": 5, "y": 2}, "to": {"x": 4, "y": 2}, "clash": null})
			for i in ShopThumbs.FRAMES:
				times[i] = 0.08 + i * 0.11
		"kill":
			_game.board.apply_move_result({"piece_id": "hero", "from": {"x": 3, "y": 4}, "to": {"x": 4, "y": 4},
				"clash": {"defender_id": "foe", "outcome": "attacker", "eliminated": ["foe"]}})
			times = _kill_times(slug)
		"taunt":
			for child in _game.board.get_children():
				if child is TauntFX:
					child.free()  # The last item's taunt is still lingering: clear it out of this picture.
			TauntFX.throw(_game.board, Ranks.BLACK, slug, 7)
			# Close in on wherever this throw lands.
			for child in _game.board.get_children():
				if child is TauntFX and not child.is_queued_for_deletion():
					var land: Vector3 = child.target_local
					_aim(land + Vector3(0.0, 3.4, 2.1), land + Vector3(0.0, 0.2, -0.1), 27.0)
			times = [0.45, 0.72, 0.92, 1.12, 1.28, 1.48, 1.72, 2.02]
		"clip":
			times = _start_clip(slug)
		"finale":
			FinaleFX.play(_game.board, Ranks.WHITE, slug)
			times = [0.15, 0.45, 0.75, 1.0, 1.25, 1.55, 1.85, 2.2]
		"entrance":
			EntranceStyles.play(_game.board, _game.board.pieces.values(), slug)
			times = [0.05, 0.25, 0.45, 0.65, 0.85, 1.05, 1.25, 1.5]
	var frames: Array[Image] = []
	var began := Time.get_ticks_msec() / 1000.0
	for i in ShopThumbs.FRAMES:
		var wait := times[i] - (Time.get_ticks_msec() / 1000.0 - began)
		await _wait(maxf(wait, 0.0))
		frames.append(await _grab_async(FRAME))
	if category == "ambience":
		# Ambience never peaks on cue: turn the loop so its busiest frame becomes the card still.
		var busiest := _busiest(frames)
		var poster: int = ShopThumbs.POSTER.get(category, 0)
		var turned: Array[Image] = []
		for i in frames.size():
			turned.append(frames[(i + busiest - poster + frames.size()) % frames.size()])
		frames = turned
	var strip := Image.create_empty(FRAME.x * ShopThumbs.FRAMES, FRAME.y, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		strip.blit_rect(frames[i], Rect2i(Vector2i.ZERO, FRAME), Vector2i(i * FRAME.x, 0))
	_save(strip, category, slug)
	if _clip_layer:
		_clip_layer.queue_free()
		_clip_layer = null
	while _game.board.is_animating():
		await get_tree().process_frame
	var finale := _game.board.get_node_or_null("Finale") as FinaleFX
	if finale != null:
		finale.skip()
		await _wait(1.7)
	await _wait(0.4)


## Battle Clips: the VS cut-in itself over the board, playing `slug` (your Colonel beats a hidden
## piece). Returns when to grab each frame: the face-off, the act, the hit on frame
## ShopThumbs.POSTER["clip"], then the X. The act starts 0.62 s in and lands its blow 0.5 s later.
func _start_clip(slug: String) -> Array[float]:
	_clip_layer = CanvasLayer.new()
	_view.add_child(_clip_layer)
	var cut_in := ClashCutIn.new()
	_clip_layer.add_child(cut_in)
	cut_in.play({"attacker": {"side": Ranks.WHITE, "rank": "COL"}, "defender": {"side": Ranks.BLACK, "rank": ""},
		"outcome": "attacker", "viewer": Ranks.WHITE, "reveal": false, "style": slug})
	if slug == ClipStyles.CLASSIC:
		return [0.45, 0.7, 0.82, 0.86, 0.92, 1.05, 1.25, 1.6]
	return [0.5, 0.82, 0.96, 1.06, 1.16, 1.3, 1.5, 1.75]


## An interface theme: a little mock screen in it (UiThemePreview), drawn at twice the still's size
## and scaled down like the 3D pictures.
func _bake_ui_theme(slug: String) -> void:
	var view := SubViewport.new()
	view.size = STILL * 2
	view.size_2d_override = STILL
	view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var preview := UiThemePreview.new(slug)
	preview.size = Vector2(STILL)
	view.add_child(preview)
	for i in 3:
		await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(STILL.x, STILL.y, Image.INTERPOLATE_LANCZOS)
	_save(image, "ui_theme", slug)
	view.queue_free()


## A Featured Board: the whole look on your side with a full army, seen from behind your half so
## the arena, toppers and ambience all show.
func _bake_featured(slug: String) -> void:
	_view.size = FEATURED_RENDER
	_game.set_showcase(FeaturedBoards.look(slug), Loadout.complete({}))
	_game.board.set_mode(Board3D.Mode.SPECTATE, Ranks.WHITE, false)
	var army: Array = []
	var ranks := ["G5", "G4", "COL", "MAJ", "CPT", "1LT", "2LT", "SGT", "PVT", "SPY", "FLG"]
	for y in range(0, 3):
		for x in Ranks.COLS:
			if (x + y) % 4 != 1:
				army.append({"id": "f%d_%d" % [x, y], "side": Ranks.WHITE, "x": x, "y": y, "rank": ranks[(x * 3 + y) % ranks.size()]})
	_game.board.sync_pieces(army)
	_aim(Vector3(0.0, 6.9, 12.8), Vector3(0.0, 0.3, -0.4), 46.0)
	await _wait(1.6)
	var fx: Node = _game.board.get("_ambience_nodes").get(Ranks.WHITE)
	if fx != null and fx.get("_flock_time") != null:
		fx.set("_flock_start", float(fx.get("_time")) - float(fx.get("_flock_time")) * 0.4)
	await _wait(0.3)
	_save(_grab(FEATURED), "featured", slug)


## The frame that differs most from the clip's average look: the one with the most going on
## (a firework mid-burst, the flock overhead, the column of soldiers in view).
func _busiest(frames: Array[Image]) -> int:
	var step := 4
	var mean := {}
	for f in frames:
		for y in range(0, FRAME.y, step):
			for x in range(0, FRAME.x, step):
				var key := y * FRAME.x + x
				mean[key] = mean.get(key, Color(0, 0, 0, 0)) + f.get_pixel(x, y) / float(frames.size())
	var best := 0
	var best_score := -1.0
	for i in frames.size():
		var score := 0.0
		for y in range(0, FRAME.y, step):
			for x in range(0, FRAME.x, step):
				var a: Color = frames[i].get_pixel(x, y)
				var m: Color = mean[y * FRAME.x + x]
				score += absf(a.r - m.r) + absf(a.g - m.g) + absf(a.b - m.b)
		if score > best_score:
			best_score = score
			best = i
	return best


## When to grab each kill frame: the build-up, then the peak on frame ShopThumbs.POSTER["kill"]
## (just after impact), then the aftermath. The clash starts once the attacker's lunge lands.
func _kill_times(slug: String) -> Array[float]:
	var clash := 0.33
	var impact: float = KillFX.ACTIONS.get(slug, {}).get("impact", 0.0)
	var times: Array[float] = []
	if impact > 0.0:
		times.append_array([clash + impact * 0.2, clash + impact * 0.5, clash + impact * 0.8])
	else:
		times.append_array([clash - 0.25, clash - 0.12, clash + 0.0])
	var peak := clash + impact + 0.1
	times.append(peak)
	for after: float in [0.16, 0.32, 0.52, 0.8]:
		times.append(peak + after)
	return times


func _row() -> Array:
	return [
		{"id": "a", "side": Ranks.WHITE, "x": 3, "y": 2, "rank": "G5"},
		{"id": "b", "side": Ranks.WHITE, "x": 4, "y": 2, "rank": "SPY"},
		{"id": "c", "side": Ranks.WHITE, "x": 5, "y": 2, "rank": "FLG"},
		{"id": "d", "side": Ranks.WHITE, "x": 2, "y": 1, "rank": "PVT"},
		{"id": "e", "side": Ranks.WHITE, "x": 6, "y": 1, "rank": "COL"},
	]


## A small army on the white half's two front rows, for victory finales.
func _army() -> Array:
	var list: Array = []
	var ranks := ["G5", "COL", "SPY", "MAJ", "CPT", "1LT", "SGT", "PVT", "FLG"]
	for y in range(1, 3):
		for x in Ranks.COLS:
			if (x + y) % 2 == 0:
				list.append({"id": "w%d_%d" % [x, y], "side": Ranks.WHITE, "x": x, "y": y, "rank": ranks[(x + y) % ranks.size()]})
	return list


## Every tile of the white half but the middle one (4, 2), so a thrown taunt lands in view.
func _crowd() -> Array:
	var list: Array = []
	var ranks := ["PVT", "SGT", "2LT", "1LT", "CPT", "MAJ", "LTC", "COL", "G1"]
	for y in range(0, 4):
		for x in Ranks.COLS:
			if Vector2i(x, y) != Vector2i(4, 2):
				list.append({"id": "c%d_%d" % [x, y], "side": Ranks.WHITE, "x": x, "y": y, "rank": ranks[(x + y) % ranks.size()]})
	return list


func _topper_slot(slug: String) -> Dictionary:
	var slot := {"kind": ToppersLibrary.kind_of(slug), "slug": slug}
	if slot["kind"] == "flag":
		slot["flag"] = FlagFactory.DEFAULT_DESIGN.duplicate()
		if slug == "topper_flag_world":
			slot["flag"]["country"] = "br"  # Not the Philippines, so it doesn't look like the Philippine Flag.
	return slot


## Camera per category, looking at the white half (the player's side in the shop).
func _frame_camera(category: String, slug := "") -> void:
	if category == "ambience":
		if slug in ["ambience_villagers", "ambience_army_march", "ambience_parade",
				"ambience_jeepney_traffic", "ambience_penguin_parade", "ambience_ant_trail", "ambience_dragon_dance", "ambience_higantes", "ambience_turkey_stroll",
				"ambience_gondola_glide", "ambience_toy_railway", "ambience_sheep_stroll", "ambience_camel_caravan", "ambience_lemur_leap", "ambience_gelada_troop", "ambience_guinea_fowl", "ambience_meerkat_watch", "ambience_danfo_dash", "ambience_zebra_trot", "ambience_market_donkeys", "ambience_sea_turtles", "ambience_kiwi_trot", "ambience_kangaroo_hop", "ambience_moose_wander", "ambience_hayride", "ambience_colectivos", "ambience_llama_trek"]:
			_aim(Vector3(-2.3, 1.9, 4.6), Vector3(-4.74, 0.3, 1.6), 40.0)  # The left rim, where they march.
		elif slug in ["ambience_birds", "ambience_bats", "ambience_butterflies", "ambience_paper_planes",
				"ambience_balloons", "ambience_ufo", "ambience_clouds", "ambience_meteors", "ambience_aurora", "ambience_fireworks",
				"ambience_broadside", "ambience_searchlights", "ambience_choppers", "ambience_starfighters", "ambience_laser_horizon", "ambience_raven_watch", "ambience_dragon_flyover",
				"ambience_constellations", "ambience_planets", "ambience_airship", "ambience_witch_flyby", "ambience_saranggola", "ambience_love_doves",
				"ambience_rainbow_bridge", "ambience_holo_billboards", "ambience_parol_lights"]:
			_aim(Vector3(0.0, 2.2, 7.4), Vector3(0.0, 2.3, 1.0), 56.0)  # The sky over your half.
		else:
			_aim(Vector3(0.0, 3.0, 6.2), Vector3(0.0, 1.0, 1.6), 50.0)  # Weather over your pieces.
		return
	match category:
		"chip", "aura":
			if category == "aura" and AuraFX.reach(slug) > 0.9:
				_aim(Vector3(0.0, 1.6, 3.6), Vector3(0.0, 0.62, 1.5), 34.0)  # Tall auras: room for what floats over the piece.
			else:
				_aim(Vector3(0.0, 1.3, 3.6), Vector3(0.0, 0.33, 1.5), 32.0)
		"shape":
			_aim(Vector3(0.0, 1.25, 3.4), Vector3(0.0, 0.3, 1.5), 26.0)
		"icons":
			_aim(Vector3(0.0, 1.6, 4.3), Vector3(0.0, 0.32, 1.6), 30.0)
		"board":
			_aim(Vector3(5.6, 3.4, 7.4), Vector3(1.6, -0.2, 2.0), 36.0)
		"territory":
			_aim(Vector3(0.0, 5.2, 7.0), Vector3(0.0, 0.0, 2.0), 36.0)
		"glow":
			_aim(Vector3(3.2, 1.9, 7.0), Vector3(2.2, 0.1, 3.9), 36.0)
		"arena":
			_aim(Vector3(0.0, 6.5, 15.5), Vector3(0.0, 0.6, -1.5), 46.0)
		"trail":
			_aim(Vector3(0.5, 2.0, 4.3), Vector3(0.5, 0.3, 1.5), 30.0)
		"finale":
			if slug in CLOSE_FINALES:
				_aim(Vector3(0.0, 2.9, 5.2), Vector3(0.0, 0.8, 2.0), 34.0)  # Closer: small effects fill the picture.
			else:
				_aim(Vector3(0.0, 4.6, 6.6), Vector3(0.0, 0.9, 1.3), 44.0)  # The white half from above and behind, with sky over it.
		"entrance":
			_aim(Vector3(0.0, 3.4, 5.6), Vector3(0.0, 0.7, 1.6), 44.0)  # The army's two rows and the air above them.
		"move":
			# Close in on the step, stepping back for the styles that leap high.
			var peak := MoveStyles.peak(slug)
			_aim(Vector3(0.5, 1.1 + peak * 0.9, 3.4 + peak * 1.5), Vector3(0.5, 0.3 + peak * 0.75, 1.5), 34.0)
		"kill":
			# The clash: the winner lunges from x -1 toward the loser at the origin of row 4 (z -0.5).
			_aim(Vector3(-0.3, 1.9, 1.85), Vector3(-0.3, 0.68, -0.5), 38.0)
		"taunt":
			# Where the throw lands: the empty middle tile of the white half.
			_aim(Vector3(0.0, 3.7, 3.5), Vector3(0.0, 0.25, 1.4), 34.0)
		"topper":
			if ToppersLibrary.kind_of(slug) == "flag":
				_aim(Vector3(-4.2, 1.3, 5.75), Vector3(-5.9, 0.98, 3.0), 30.0)  # Flags: the pole and the whole cloth.
			else:
				_aim(Vector3(-4.5, 1.15, 4.9), Vector3(-5.62, 0.5, 3.0), 30.0)
		"ambience":
			_aim(Vector3(0.0, 4.2, 7.4), Vector3(0.0, 0.9, 1.7), 52.0)
		"decor":
			_aim_at_decor()
		_:
			_aim(Vector3(0.0, 4.0, 7.0), Vector3(0.0, 0.0, 1.5), 40.0)


## Table decors: the one decor, wherever this arena let it stand, filling the picture from the
## player's side and a little above.
func _aim_at_decor() -> void:
	var decors := _game.board.decors_of(Ranks.WHITE)
	if decors == null or decors.item_count() == 0:
		_aim(Vector3(-5.0, 2.2, 7.0), Vector3(-8.0, 0.3, 4.0), 34.0)
		return
	var box := AABB()
	var first := true
	var holder: Node3D = (decors.get("_nodes") as Array)[0]  # Not get_child(0): the last item's may still be freeing.
	for mesh in holder.find_children("*", "MeshInstance3D", true, false):
		var part: AABB = (mesh as MeshInstance3D).global_transform * (mesh as MeshInstance3D).get_aabb()
		box = part if first else box.merge(part)
		first = false
	var fov := 30.0
	var half_v := tan(deg_to_rad(fov * 0.5))
	var reach := maxf(box.size.y * 0.5 * 1.3 / half_v, maxf(box.size.x, box.size.z) * 0.5 * 1.25 / (half_v * 2.0))
	var dir := Vector3(0.35, 0.5, 1.0).normalized()
	_aim(box.get_center() + dir * (reach + maxf(box.size.x, box.size.z) * 0.5), box.get_center(), fov)


func _aim(from: Vector3, at: Vector3, fov: float) -> void:
	_camera.fov = fov
	_camera.global_position = from
	_camera.look_at(at, Vector3.UP)
	_camera.h_offset = 0.0
	_camera.v_offset = 0.0


func _grab(size: Vector2i) -> Image:
	var image := _view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	return image


func _grab_async(size: Vector2i) -> Image:
	await RenderingServer.frame_post_draw
	return _grab(size)


func _save(image: Image, category: String, slug: String) -> void:
	var file := ShopThumbs.path(category, slug)
	image.convert(Image.FORMAT_RGB8)  # Opaque: no alpha plane in the file.
	if _contrast != 1.0:
		image.adjust_bcs(1.0, _contrast, _contrast)
	image.save_webp(ProjectSettings.globalize_path(file), true, CLIP_QUALITY if ShopThumbs.is_clip(category) else (_quality if _quality > 0.0 else STILL_QUALITY))
	# Kept as-is in the export (decoded by ShopThumbs), not imported as a texture.
	var import := FileAccess.open(ProjectSettings.globalize_path(file + ".import"), FileAccess.WRITE)
	import.store_string("[remap]\n\nimporter=\"keep\"\n")
	import.close()
	_count += 1
	print("baked ", file)


func _wait(seconds: float) -> void:
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
