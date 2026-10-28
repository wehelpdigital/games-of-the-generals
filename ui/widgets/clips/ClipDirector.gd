class_name ClipDirector
extends RefCounted
## Plays one Battle Clip style (ClipStyles) inside a ClashCutIn: the winner's badge does its thing
## to the loser's badge. Each style is an act_<name>() built from the shared pieces below (props,
## projectiles, beams, bursts, comic words, reactions), timed so the blow lands around HIT and the
## loser's reaction is over by LENGTH. Every tween goes through the cut-in, so a tap skips cleanly.
##
## A reaction that changes or removes the loser's badge marks it (meta "home"): the cut-in then
## stamps its X where the badge stood instead of on the badge.

const HIT := 0.5  ## Seconds into the act when most blows land.
const LENGTH := 1.0  ## The act's length; the cut-in then shows the X, WINS! and the caption.

var ci: ClashCutIn
var stage: Control
var winner: Control  # Fighter boxes (tag, badge, name).
var loser: Control
var win_badge: TextureRect
var lose_badge: TextureRect
var w := Vector2.ZERO  # Winner badge centre (stage space).
var l := Vector2.ZERO  # Loser badge centre (stage space).
var dir := 1.0  # +1 when the loser stands to the right of the winner.
var badge := 196.0  # Badge size for this clip.
var k := 1.0  # badge / 196: scale for everything drawn.
var view := Vector2.ZERO
var style := ""
var _dpr := 1.0  # Screen pixels per UI pixel, so props are rasterised crisp.


func _init(cut_in: ClashCutIn, style_slug: String, winner_box: Control, loser_box: Control) -> void:
	ci = cut_in
	stage = cut_in.stage
	style = style_slug
	winner = winner_box
	loser = loser_box
	win_badge = winner.get_node("Badge")
	lose_badge = loser.get_node("Badge")
	badge = cut_in.BADGE
	k = badge / ClashCutIn.BADGE_MAX
	view = cut_in.get_viewport_rect().size
	w = _local(win_badge.get_global_rect().get_center())
	l = _local(lose_badge.get_global_rect().get_center())
	dir = 1.0 if l.x >= w.x else -1.0
	_dpr = maxf(1.0, cut_in.get_viewport().get_final_transform().get_scale().x)


func run() -> void:
	var act := ClipStyles.act_of(style)
	var sound := ClipStyles.sound_of(style)
	var audio := ci.get_node_or_null("/root/Audio")
	if style == ClipStyles.CLASSIC and audio and audio.has_method("event_sound"):
		sound = str(audio.call("event_sound", "hit"))  # The free clip's hit follows the player's sound pack.
	at(maxf(0.0, HIT - ClipStyles.lead_of(style)), _play_sound.bind(sound))
	if ClipStyles.charge_of(style) != "":
		_play_sound(ClipStyles.charge_of(style), -4.0)
	if act != "" and has_method("act_" + act):
		call("act_" + act)
	else:
		act_classic_fallback()


# --- Firepower ----------------------------------------------------------------------------------

func act_bazooka() -> void:
	var gun := prop("bazooka", 150, w + Vector2(dir * badge * 0.34, badge * 0.12))
	pop(gun, 0.0)
	recoil(gun, 0.3)
	shoot("rocket", gun.position + Vector2(dir * 70 * k, -6 * k), l, 86, 0.3, 0.2, 0.0, "puff")
	boom(l, HIT)
	say("KA-BOOM!", l + Vector2(0, -badge * 0.62), AppTheme.YELLOW, HIT)
	react_fly(HIT + 0.02, Vector2(dir * view.x * 0.6, -badge * 1.1), 1.5)


func act_cannon_barrage() -> void:
	var cannon := prop("cannon", 150, w + Vector2(dir * badge * 0.3, badge * 0.2))
	pop(cannon, 0.0)
	for i in 3:
		var t := 0.14 + i * 0.13
		recoil(cannon, t)
		shoot("cannonball", cannon.position + Vector2(dir * 72 * k, -12 * k), l + Vector2(randf_range(-30, 30), randf_range(-30, 20)) * k, 54, t, 0.28, 90.0)
		burst(cannon.position + Vector2(dir * 80 * k, -10 * k), "puff", [Color(1, 1, 1, 0.8)], 6, Vector2(60, 140), -60.0, 0.5, Vector2(0.6, 1.1), t)
		impact_small(l + Vector2(randf_range(-26, 26), randf_range(-26, 26)) * k, t + 0.28)
	boom(l, 0.72)
	say("BOOM BOOM!", l + Vector2(0, -badge * 0.62), AppTheme.YELLOW, 0.72)
	react_knock(0.74)


func act_airstrike() -> void:
	var jet := prop("jet", 170, Vector2(-140.0 if dir > 0 else view.x + 140.0, w.y - badge * 0.95))
	var t := tw()
	t.tween_property(jet, "position:x", view.x + 160.0 if dir > 0 else -160.0, 0.6)
	drop("bomb", l, 84, 0.18, 0.32, l.y - (w.y - badge * 0.95))
	whistle(l + Vector2(0, -badge * 0.8), 0.2)
	boom(l, HIT)
	say("BOOM!", l + Vector2(0, -badge * 0.6), AppTheme.YELLOW, HIT)
	react_fly(HIT + 0.02, Vector2(dir * 60, -view.y * 0.9), 1.0)


func act_orbital_laser() -> void:
	var sat := prop("satellite", 110, Vector2(l.x, -60))
	tw().tween_property(sat, "position:y", 60.0 * k + 40.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	crosshair(l, 0.1, 0.35)
	beam(Vector2(l.x, sat_y()), l + Vector2(0, badge * 0.4), Color("9fe3ff"), 46.0, 0.4, 0.4)
	boom(l, HIT, [Color("9fe3ff"), Color("3d8bff"), Color.WHITE])
	say("ZZZAP!", l + Vector2(dir * badge * 0.4, -badge * 0.65), Color("9fe3ff"), HIT)
	react_burn(HIT + 0.05)


func act_missile_lock() -> void:
	crosshair(l, 0.0, 0.42)
	say("LOCKED!", l + Vector2(0, -badge * 0.7), AppTheme.RED, 0.12, 0.7)
	var start := w + Vector2(dir * badge * 0.3, badge * 0.3)
	var missile := prop("rocket", 80, start)
	missile.modulate.a = 0.0
	var t := tw()
	t.tween_interval(0.16)
	t.tween_property(missile, "modulate:a", 1.0, 0.05)
	t.tween_method(_arc_step.bind(missile, start, l, -badge * 0.9, true), 0.0, 1.0, 0.32)
	t.tween_callback(missile.queue_free)
	puffs_along(missile, 0.16, 0.32)
	boom(l, HIT)
	react_fly(HIT + 0.02, Vector2(dir * view.x * 0.55, -badge * 0.5), 2.0)


func act_grenade_toss() -> void:
	var start := w + Vector2(dir * badge * 0.3, -badge * 0.2)
	var g := prop("grenade", 60, start)
	var t := tw()
	t.tween_method(_arc_step.bind(g, start, l + Vector2(-dir * badge * 0.1, badge * 0.38), -badge * 0.9, false), 0.0, 1.0, 0.3)
	tw().tween_property(g, "rotation", TAU * 2.0 * dir, 0.32)
	burst(l + Vector2(0, badge * 0.3), "sparkle", [AppTheme.YELLOW, Color("ff7a12")], 8, Vector2(60, 160), 0.0, 0.3, Vector2(0.3, 0.6), 0.3)
	at(HIT, g.queue_free)
	boom(l, HIT)
	say("BOOM!", l + Vector2(0, -badge * 0.62), AppTheme.YELLOW, HIT)
	react_fly(HIT + 0.02, Vector2(dir * badge * 0.8, -view.y), 1.0)


# --- Magic --------------------------------------------------------------------------------------

func act_wizard_fireball() -> void:
	var hat := prop("wizard_hat", 110, w + Vector2(0, -badge * 0.62))
	pop(hat, 0.0)
	var wand := prop("wand", 90, w + Vector2(dir * badge * 0.48, -badge * 0.12))
	pop(wand, 0.05)
	tw().tween_property(wand, "rotation", deg_to_rad(-30.0 * dir), 0.18).set_delay(0.08)
	burst(wand.position + Vector2(dir * 30, -30) * k, "sparkle", [AppTheme.YELLOW, AppTheme.PURPLE], 12, Vector2(60, 200), 0.0, 0.4, Vector2(0.25, 0.5), 0.2)
	shoot("fireball", wand.position + Vector2(dir * 40 * k, -30 * k), l, 110, 0.26, 0.24, -40.0, "flame")
	boom(l, HIT, [Color("ff7a12"), AppTheme.YELLOW, AppTheme.RED])
	say("FWOOSH!", l + Vector2(0, -badge * 0.62), Color("ff7a12"), HIT)
	react_burn(HIT + 0.02)


func act_lightning_spell() -> void:
	var cloud := prop("cloud", 170, l + Vector2(0, -badge * 1.15))
	cloud.modulate.a = 0.0
	tw().tween_property(cloud, "modulate:a", 1.0, 0.15)
	burst(cloud.position + Vector2(0, 30) * k, "dot", [Color("9fe3ff")], 14, Vector2(40, 90), 900.0, 0.5, Vector2(0.15, 0.3), 0.12)
	for i in 3:
		bolt(Vector2(l.x + randf_range(-12, 12) * k, cloud.position.y + 30 * k), l + Vector2(0, -badge * 0.05), 0.38 + i * 0.07)
	flash_at(HIT, 0.9, Color(1, 1, 0.8))
	burst(l, "bolt", [AppTheme.YELLOW, Color.WHITE], 16, Vector2(200, 520), 300.0, 0.5, Vector2(0.35, 0.7), HIT)
	shake_at(HIT, 1.2)
	say("CRACK!", l + Vector2(dir * badge * 0.45, -badge * 0.45), AppTheme.YELLOW, HIT)
	react_burn(HIT + 0.02, Color(0.35, 0.35, 0.45))
	at(0.95, cloud.queue_free)


func act_ice_spell() -> void:
	var wand := prop("wand", 90, w + Vector2(dir * badge * 0.48, -badge * 0.1))
	pop(wand, 0.0)
	beam(wand.position + Vector2(dir * 38, -30) * k, l, Color("9fe3ff"), 22.0, 0.22, 0.28)
	burst(l, "snowflake", [Color("9fe3ff"), Color.WHITE], 16, Vector2(80, 260), 120.0, 0.6, Vector2(0.3, 0.6), HIT - 0.05)
	react_freeze(HIT - 0.02)
	say("FREEZE!", l + Vector2(0, -badge * 0.65), Color("9fe3ff"), HIT)


func act_earth_shaman() -> void:
	var stomp := tw()
	stomp.tween_property(winner, "position:y", winner.position.y - 40 * k, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	stomp.tween_property(winner, "position:y", winner.position.y, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	shake_at(0.2, 0.7)
	burst(w + Vector2(0, badge * 0.55), "puff", [Color("d9a35c")], 10, Vector2(80, 200), -80.0, 0.5, Vector2(0.5, 0.9), 0.2)
	crack_line(w + Vector2(dir * badge * 0.3, badge * 0.6), l + Vector2(0, badge * 0.6), 0.22, 0.25)
	pit(l + Vector2(0, badge * 0.62), 0.42)
	react_sink(HIT, badge * 1.6)
	burst(l + Vector2(0, badge * 0.6), "puff", [Color("8a5a2b"), Color("d9a35c")], 18, Vector2(100, 300), 300.0, 0.6, Vector2(0.4, 0.8), HIT + 0.05)
	say("RUMBLE!", l + Vector2(0, -badge * 0.62), Color("d9a35c"), HIT)


func act_black_hole() -> void:
	var mid := l + Vector2(dir * badge * 0.15, 0)
	var hole := prop("vortex", 150, mid)
	hole.scale = Vector2.ZERO
	var t := tw()
	t.tween_property(hole, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var spin := tw()
	spin.tween_property(hole, "rotation", -TAU * 3.0, 1.0)
	burst(mid, "dot", [AppTheme.PURPLE, Color.WHITE], 24, Vector2(-400, -200), 0.0, 0.6, Vector2(0.2, 0.4), 0.15)
	react_spiral(0.3, mid)
	at(0.85, _shrink_away.bind(hole))
	say("SHLOOOP!", mid + Vector2(0, -badge * 0.75), AppTheme.PURPLE, HIT)


func act_shrink_ray() -> void:
	var gun := prop("raygun", 120, w + Vector2(dir * badge * 0.4, badge * 0.05))
	pop(gun, 0.0)
	beam(gun.position + Vector2(dir * 56 * k, -6 * k), l, AppTheme.MINT, 18.0, 0.24, 0.3, true)
	burst(l, "sparkle", [AppTheme.MINT, AppTheme.PINK], 14, Vector2(80, 240), 0.0, 0.5, Vector2(0.25, 0.5), HIT)
	react_shrink(HIT)
	say("ZWEEP!", l + Vector2(0, -badge * 0.62), AppTheme.MINT, HIT)


func act_hypnosis() -> void:
	var disc := prop("hypno", 120, w + Vector2(dir * badge * 0.55, -badge * 0.05))
	pop(disc, 0.0)
	tw().tween_property(disc, "rotation", TAU * 3.0, 0.9)
	ripples(disc.position, l, 0.15, AppTheme.PURPLE)
	react_dizzy(0.42)
	say("Zzz...", l + Vector2(dir * badge * 0.45, -badge * 0.6), AppTheme.PURPLE, 0.55)


# --- Martial ------------------------------------------------------------------------------------

func act_ninja_slash() -> void:
	var band := prop("headband", 110, w + Vector2(0, -badge * 0.42))
	pop(band, 0.0)
	var start := winner.position
	var past := start + Vector2((l.x - w.x) + dir * badge * 0.4, 0)
	var t := tw()
	t.tween_interval(0.18)
	t.tween_property(winner, "position", past, 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.28)
	t.tween_property(winner, "position", start, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	at(0.2, _streak.bind(w, l + Vector2(dir * badge * 0.5, 0), Color.WHITE))
	slash_mark(l, 0.3, 30.0)
	say("SHING!", l + Vector2(0, -badge * 0.65), Color.WHITE, 0.3)
	react_split(HIT)


func act_sumo_shove() -> void:
	var t := tw()
	for i in 2:
		t.tween_property(winner, "position:y", winner.position.y - 26 * k, 0.07)
		t.tween_property(winner, "position:y", winner.position.y, 0.06)
		t.tween_callback(_dust.bind(w + Vector2(0, badge * 0.55)))
	t.tween_property(winner, "position:x", winner.position.x + (l.x - w.x) - dir * badge * 0.6, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_property(winner, "position:x", winner.position.x, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shake_at(HIT, 0.9)
	say("SHOVE!", l + Vector2(0, -badge * 0.62), Color("c46a2f"), HIT)
	react_fly(HIT, Vector2(dir * view.x * 0.7, -badge * 0.2), 0.5)


func act_boxing_ko() -> void:
	var glove := prop("glove", 120, w + Vector2(dir * badge * 0.42, 0))
	pop(glove, 0.0)
	var t := tw()
	t.tween_property(glove, "position:x", glove.position.x - dir * 30 * k, 0.16)
	t.tween_property(glove, "position:x", l.x - dir * badge * 0.4, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.3)
	t.tween_property(glove, "position:x", glove.position.x, 0.2)
	impact_star(l + Vector2(-dir * badge * 0.3, 0), HIT - 0.12)
	say("K.O.!", l + Vector2(0, -badge * 0.62), AppTheme.RED, HIT - 0.1)
	react_fly(HIT - 0.1, Vector2(dir * view.x * 0.6, -badge * 0.6), 1.2)


func act_samurai_duel() -> void:
	var sword := prop("katana", 130, w + Vector2(dir * badge * 0.32, -badge * 0.1))
	pop(sword, 0.0)
	var start := winner.position
	var past := start + Vector2((l.x - w.x) + dir * badge * 0.35, 0)
	var t := tw()
	t.tween_interval(0.12)
	t.tween_property(winner, "position", past, 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.45)
	t.tween_property(winner, "position", start, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw().tween_property(sword, "position:x", sword.position.x + (l.x - w.x) + dir * badge * 0.35, 0.08).set_delay(0.12)
	at(0.14, _streak.bind(w, l + Vector2(dir * badge * 0.45, 0), Color("e9eef7")))
	burst(l, "petal", [Color("ffb7c5"), Color.WHITE], 10, Vector2(40, 140), 60.0, 0.9, Vector2(0.3, 0.5), 0.3)
	slash_mark(l, HIT + 0.05, -32.0)
	say("...", l + Vector2(0, -badge * 0.62), Color.WHITE, 0.3)
	react_split(HIT + 0.08)


func act_kung_fu_kick() -> void:
	var band := prop("headband", 110, w + Vector2(0, -badge * 0.42))
	pop(band, 0.0)
	var start := winner.position
	var t := tw()
	t.tween_property(winner, "position", start + Vector2(0, -badge * 0.5), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(win_badge, "rotation", deg_to_rad(-25.0 * dir), 0.16)
	t.tween_property(winner, "position", start + Vector2((l.x - w.x) - dir * badge * 0.7, -badge * 0.1), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.25)
	t.tween_property(winner, "position", start, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(win_badge, "rotation", 0.0, 0.25)
	impact_star(l + Vector2(-dir * badge * 0.3, -badge * 0.1), HIT - 0.12)
	say("HI-YAH!", l + Vector2(0, -badge * 0.62), AppTheme.RED, HIT - 0.12)
	react_fly(HIT - 0.1, Vector2(dir * view.x * 0.6, -badge * 0.9), 1.4)


# --- Creatures ----------------------------------------------------------------------------------

func act_kraken_drag() -> void:
	var water := ellipse(l + Vector2(0, badge * 0.55), Vector2(badge * 0.75, badge * 0.2), Color("2a63d8"), 0.05)
	water.scale = Vector2.ZERO
	tw().tween_property(water, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var foam := ellipse(l + Vector2(0, badge * 0.55), Vector2(badge * 0.62, badge * 0.13), Color("9fe3ff"), 0.08)
	foam.scale = Vector2.ZERO
	tw().tween_property(foam, "scale", Vector2.ONE, 0.25).set_delay(0.05)
	for i in 3:
		var side := float(i - 1)
		tentacle(l + Vector2(side * badge * 0.32, badge * 0.55), l + Vector2(-side * badge * 0.2, -badge * 0.25), 0.15 + i * 0.05, 0.6)
	react_sink(HIT + 0.05, badge * 1.2)
	burst(l + Vector2(0, badge * 0.5), "bubble", [Color("9fe3ff"), Color.WHITE], 18, Vector2(100, 320), 500.0, 0.7, Vector2(0.3, 0.6), HIT + 0.2)
	say("SPLOOSH!", l + Vector2(0, -badge * 0.65), Color("9fe3ff"), HIT + 0.2)
	at(0.95, _shrink_away.bind(water))
	at(0.95, _shrink_away.bind(foam))


func act_dragon_breath() -> void:
	var head := prop("dragon_head", 130, w + Vector2(dir * badge * 0.38, -badge * 0.42))
	pop(head, 0.0)
	var t := tw()
	t.tween_property(head, "rotation", deg_to_rad(18.0 * dir), 0.18).set_delay(0.05)
	var flames := CPUParticles2D.new()
	flames.texture = FxTextures.texture("flame")
	flames.amount = 40
	flames.lifetime = 0.45
	flames.emitting = false
	flames.direction = Vector2(dir, 0.35)
	flames.spread = 12.0
	flames.gravity = Vector2.ZERO
	flames.initial_velocity_min = 700.0 * k
	flames.initial_velocity_max = 900.0 * k
	flames.scale_amount_min = 0.5 * k
	flames.scale_amount_max = 1.2 * k
	flames.color_ramp = FxTextures.gradient([AppTheme.YELLOW, Color("ff7a12"), Color(0.9, 0.2, 0.1)])
	flames.position = head.position + Vector2(dir * 56 * k, 10 * k)
	stage.add_child(flames)
	at(0.25, _set_emitting.bind(flames, true))
	at(0.75, _set_emitting.bind(flames, false))
	say("ROOOAR!", w + Vector2(dir * badge * 0.2, -badge * 0.95), AppTheme.MINT, 0.1, 0.8)
	react_burn(HIT)
	burst(l, "flame", [AppTheme.YELLOW, Color("ff7a12")], 14, Vector2(80, 240), -200.0, 0.6, Vector2(0.4, 0.8), HIT + 0.05)


func act_shark_bite() -> void:
	var water := ellipse(l + Vector2(0, badge * 0.55), Vector2(badge * 0.8, badge * 0.2), Color("2a63d8"), 0.0)
	var fin := polygon([Vector2(-26, 0), Vector2(0, -50), Vector2(18, 0)], Color("6c8ba8"), l + Vector2(-dir * view.x * 0.35, badge * 0.5))
	var t := tw()
	t.tween_property(fin, "position:x", l.x, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(fin, "modulate:a", 0.0, 0.05)
	var jaws := prop("shark_jaws", 190, l + Vector2(0, badge * 0.9))
	jaws.modulate.a = 0.0
	var j := tw()
	j.tween_interval(0.36)
	j.tween_property(jaws, "modulate:a", 1.0, 0.02)
	j.tween_property(jaws, "position:y", l.y + badge * 0.05, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	j.tween_property(jaws, "scale:y", 0.6, 0.08)
	j.tween_interval(0.12)
	j.tween_property(jaws, "position:y", l.y + badge * 1.2, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	burst(l + Vector2(0, badge * 0.5), "bubble", [Color("9fe3ff"), Color.WHITE], 20, Vector2(150, 380), 600.0, 0.7, Vector2(0.3, 0.6), HIT)
	react_sink(HIT + 0.04, badge * 1.3)
	say("CHOMP!", l + Vector2(0, -badge * 0.65), AppTheme.BLUE, HIT)
	at(0.95, _shrink_away.bind(water))


func act_dino_stomp() -> void:
	var shadow := ellipse(l + Vector2(0, badge * 0.55), Vector2(badge * 0.2, badge * 0.06), Color(0, 0, 0, 0.35), 0.0)
	tw().tween_property(shadow, "scale", Vector2(3.2, 3.2), 0.4)
	drop("dino_foot", l + Vector2(0, -badge * 0.1), 200, 0.15, 0.3, view.y * 0.7)
	shake_at(HIT - 0.04, 1.4)
	burst(l + Vector2(0, badge * 0.5), "puff", [Color("d9a35c"), Color.WHITE], 20, Vector2(160, 380), -100.0, 0.6, Vector2(0.5, 1.0), HIT - 0.04)
	say("STOMP!", l + Vector2(0, -badge * 0.7), AppTheme.MINT, HIT - 0.04)
	react_squash(HIT - 0.04)


# --- Silly --------------------------------------------------------------------------------------

func act_giant_anvil() -> void:
	var shadow := ellipse(l + Vector2(0, badge * 0.55), Vector2(badge * 0.15, badge * 0.05), Color(0, 0, 0, 0.35), 0.0)
	tw().tween_property(shadow, "scale", Vector2(3.0, 3.0), 0.42)
	whistle(l + Vector2(0, -badge * 0.9), 0.05)
	drop("anvil", l + Vector2(0, -badge * 0.05), 170, 0.12, 0.34, view.y * 0.8)
	shake_at(HIT - 0.02, 1.1)
	burst(l + Vector2(0, badge * 0.45), "star", [AppTheme.YELLOW, Color.WHITE], 12, Vector2(140, 320), 200.0, 0.6, Vector2(0.3, 0.6), HIT - 0.02)
	say("CLANG!", l + Vector2(0, -badge * 0.72), AppTheme.SILVER, HIT - 0.02)
	react_squash(HIT - 0.02)


func act_banana_slip() -> void:
	var start := w + Vector2(dir * badge * 0.2, badge * 0.3)
	var peel := prop("banana", 70, start)
	var t := tw()
	t.tween_method(_arc_step.bind(peel, start, l + Vector2(-dir * badge * 0.2, badge * 0.5), -badge * 0.6, false), 0.0, 1.0, 0.28)
	tw().tween_property(peel, "rotation", TAU * dir, 0.28)
	var slip := tw()
	slip.tween_interval(0.34)
	slip.tween_property(lose_badge, "rotation", deg_to_rad(-80.0 * dir), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	slip.parallel().tween_property(loser, "position:y", loser.position.y - badge * 0.3, 0.14)
	slip.tween_property(loser, "position:y", loser.position.y + badge * 0.2, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	slip.parallel().tween_property(lose_badge, "rotation", deg_to_rad(-100.0 * dir), 0.16)
	_mark_acted()
	burst(l + Vector2(0, badge * 0.5), "star", [AppTheme.YELLOW], 8, Vector2(80, 200), 0.0, 0.5, Vector2(0.3, 0.5), HIT + 0.1)
	say("WHOOPS!", l + Vector2(0, -badge * 0.62), AppTheme.YELLOW, 0.36)


func act_pie_splat() -> void:
	var start := w + Vector2(dir * badge * 0.3, -badge * 0.15)
	shoot("pie", start, l + Vector2(0, -badge * 0.05), 110, 0.15, 0.3, -90.0)
	burst(l, "dot", [Color("fff8ec"), Color("ffe3b8")], 26, Vector2(160, 420), 700.0, 0.6, Vector2(0.4, 0.9), HIT - 0.05)
	at(HIT - 0.05, _cream.bind())
	say("SPLAT!", l + Vector2(0, -badge * 0.65), Color("fff8ec"), HIT - 0.05)
	_mark_acted()


func act_rubber_chicken() -> void:
	var chicken := prop("rubber_chicken", 120, w + Vector2(dir * badge * 0.4, -badge * 0.2))
	pop(chicken, 0.0)
	var t := tw()
	t.tween_property(chicken, "rotation", deg_to_rad(-60.0 * dir), 0.18)
	t.tween_property(chicken, "position", l + Vector2(-dir * badge * 0.32, -badge * 0.25), 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(chicken, "rotation", deg_to_rad(70.0 * dir), 0.12)
	t.tween_interval(0.25)
	t.tween_property(chicken, "modulate:a", 0.0, 0.15)
	burst(l + Vector2(0, -badge * 0.2), "petal", [Color("fff8ec"), AppTheme.YELLOW], 14, Vector2(80, 220), 150.0, 0.8, Vector2(0.3, 0.5), HIT - 0.15)
	say("BWAAAK!", l + Vector2(0, -badge * 0.68), AppTheme.YELLOW, HIT - 0.15)
	react_dizzy(HIT - 0.12)


func act_hammer_bonk() -> void:
	var hammer := prop("mallet", 150, l + Vector2(-dir * badge * 0.05, -badge * 0.75))
	hammer.rotation = deg_to_rad(-70.0 * dir)
	hammer.modulate.a = 0.0
	var t := tw()
	t.tween_property(hammer, "modulate:a", 1.0, 0.08)
	t.tween_property(hammer, "rotation", deg_to_rad(-100.0 * dir), 0.2)
	t.tween_property(hammer, "rotation", deg_to_rad(15.0 * dir), 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.3)
	t.tween_property(hammer, "modulate:a", 0.0, 0.15)
	impact_star(l + Vector2(0, -badge * 0.3), HIT - 0.05)
	say("BONK!", l + Vector2(dir * badge * 0.4, -badge * 0.6), Color("c46a2f"), HIT - 0.05)
	react_squash(HIT - 0.03)


# --- Sci-fi -------------------------------------------------------------------------------------

func act_ufo_abduction() -> void:
	var ufo := prop("ufo", 170, Vector2(l.x, -80))
	var t := tw()
	t.tween_property(ufo, "position:y", l.y - badge * 1.05, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.5)
	t.tween_property(ufo, "position:y", -120.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var cone := polygon([Vector2(-30, 0), Vector2(30, 0), Vector2(110, badge * 1.25 / k), Vector2(-110, badge * 1.25 / k)],
		Color(0.6, 1.0, 0.75, 0.0), Vector2(l.x, l.y - badge * 0.95))
	var c := tw()
	c.tween_interval(0.28)
	c.tween_property(cone, "color:a", 0.45, 0.08)
	c.tween_interval(0.42)
	c.tween_property(cone, "color:a", 0.0, 0.1)
	burst(l, "sparkle", [AppTheme.MINT, Color.WHITE], 16, Vector2(-160, -60), -300.0, 0.6, Vector2(0.25, 0.5), 0.32)
	react_rise(0.36, ufo)
	say("BZZZT!", l + Vector2(dir * badge * 0.55, -badge * 0.3), AppTheme.MINT, 0.4)


func act_mech_punch() -> void:
	var fist := prop("mech_fist", 130, w + Vector2(dir * badge * 0.45, badge * 0.05))
	pop(fist, 0.0)
	var flame := CPUParticles2D.new()
	flame.texture = FxTextures.texture("flame")
	flame.amount = 24
	flame.lifetime = 0.25
	flame.emitting = false
	flame.direction = Vector2(-dir, 0)
	flame.spread = 15.0
	flame.gravity = Vector2.ZERO
	flame.initial_velocity_min = 260.0 * k
	flame.initial_velocity_max = 380.0 * k
	flame.scale_amount_min = 0.35 * k
	flame.scale_amount_max = 0.7 * k
	flame.color_ramp = FxTextures.gradient([AppTheme.YELLOW, Color("ff7a12")])
	flame.position = Vector2(-dir * 60 * k, 0)
	fist.add_child(flame)
	at(0.18, _set_emitting.bind(flame, true))
	var t := tw()
	t.tween_interval(0.2)
	t.tween_property(fist, "position:x", l.x - dir * badge * 0.38, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_callback(_set_emitting.bind(flame, false))
	t.tween_interval(0.25)
	t.tween_property(fist, "modulate:a", 0.0, 0.15)
	impact_star(l + Vector2(-dir * badge * 0.3, 0), HIT - 0.08)
	say("KA-CHUNK!", l + Vector2(0, -badge * 0.65), Color("ff7a12"), HIT - 0.08)
	react_fly(HIT - 0.06, Vector2(dir * view.x * 0.65, -badge * 0.3), 1.0)


# --- Collections --------------------------------------------------------------------------------

func act_wave_wipeout() -> void:
	var wave := prop("wave", 240, Vector2(w.x - dir * badge * 0.4, l.y + badge * 0.1))
	wave.modulate.a = 0.0
	var t := tw()
	t.tween_property(wave, "modulate:a", 1.0, 0.1)
	t.parallel().tween_property(wave, "scale", Vector2.ONE * 1.25, 0.4)
	t.parallel().tween_property(wave, "position:x", l.x + dir * badge * 0.2, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(wave, "position:x", l.x + dir * view.x * 0.5, 0.4)
	t.parallel().tween_property(wave, "modulate:a", 0.0, 0.4)
	burst(l, "dot", [Color("fff8ec"), Color("9fe3ff")], 24, Vector2(160, 420), 600.0, 0.7, Vector2(0.3, 0.6), HIT - 0.02)
	say("WHOOOSH!", l + Vector2(0, -badge * 0.7), Color("2a63d8"), HIT - 0.02)
	react_fly(HIT, Vector2(dir * view.x * 0.55, -badge * 0.15), 0.6)


func act_lasso_yank() -> void:
	var rope := line([w, w], Color("d9a35c"), 8.0 * k)
	var loop := prop("lasso", 110, w + Vector2(dir * badge * 0.4, -badge * 0.5))
	pop(loop, 0.0)
	tw().tween_property(loop, "rotation", TAU * 2.0 * dir, 0.3)
	var t := tw()
	t.tween_interval(0.3)
	t.tween_property(loop, "position", l + Vector2(0, -badge * 0.1), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(loop, "scale", Vector2(1.3, 0.8), 0.08)
	t.tween_interval(0.08)
	t.tween_property(loop, "position", Vector2(w.x - dir * view.x * 0.6, w.y), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw().tween_method(_rope_step.bind(rope, loop), 0.0, 1.0, 1.0)
	say("YEE-HAW!", w + Vector2(0, -badge * 0.85), AppTheme.YELLOW, 0.3)
	react_fly(HIT + 0.06, Vector2(-dir * view.x * 0.9, 0), 0.3)


func act_glitch_out() -> void:
	var t := tw()
	for i in 6:
		t.tween_property(lose_badge, "position:x", randf_range(-14, 14) * k, 0.03)
		t.tween_property(lose_badge, "modulate", Color(randf_range(0.4, 1.0), randf_range(0.4, 1.0), randf_range(0.6, 1.0)), 0.02)
	for i in 4:
		bar(l + Vector2(0, randf_range(-0.4, 0.4) * badge), Vector2(badge * randf_range(0.8, 1.4), 10 * k),
			[Color("ff2fb9"), Color("12d8f0")][i % 2], 0.08 + i * 0.07)
	react_pixelate(HIT - 0.05, [Color("ff2fb9"), Color("12d8f0"), Color.WHITE])
	say("ERR0R!", l + Vector2(0, -badge * 0.65), Color("12d8f0"), HIT - 0.05)


func act_game_over() -> void:
	var start := w + Vector2(dir * badge * 0.35, 0)
	var shot := bar(start, Vector2(26, 26) * k, AppTheme.YELLOW, 0.1)
	var t := tw()
	t.tween_interval(0.1)
	t.tween_property(shot, "position:x", l.x - 13 * k, 0.3)
	t.tween_callback(shot.queue_free)
	react_pixelate(HIT - 0.05, [AppTheme.YELLOW, AppTheme.BLUE, AppTheme.RED, Color.WHITE])
	say("GAME OVER", l + Vector2(0, -badge * 0.65), AppTheme.YELLOW, HIT)


func act_thunder_hammer() -> void:
	var hammer := prop("war_hammer", 140, w + Vector2(dir * badge * 0.2, -badge * 0.75))
	pop(hammer, 0.0)
	var t := tw()
	t.tween_property(hammer, "rotation", deg_to_rad(-40.0 * dir), 0.15)
	t.tween_property(hammer, "position", l + Vector2(0, -badge * 0.7), 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(hammer, "rotation", deg_to_rad(20.0 * dir), 0.16)
	t.tween_interval(0.35)
	t.tween_property(hammer, "modulate:a", 0.0, 0.15)
	bolt(Vector2(l.x, -10), l, HIT - 0.06)
	bolt(Vector2(l.x + 30 * k, -10), l, HIT - 0.02)
	flash_at(HIT - 0.04, 0.8, Color(0.8, 0.9, 1.0))
	shake_at(HIT - 0.04, 1.2)
	say("THOOM!", l + Vector2(0, -badge * 0.7), AppTheme.BLUE, HIT - 0.04)
	react_burn(HIT, Color(0.4, 0.45, 0.6))


# --- Holidays -----------------------------------------------------------------------------------

func act_pumpkin_smash() -> void:
	drop("pumpkin", l + Vector2(0, -badge * 0.1), 150, 0.12, 0.32, view.y * 0.7)
	burst(l, "dot", [Color("ff7a12"), Color("ffcf3f")], 24, Vector2(160, 420), 700.0, 0.6, Vector2(0.4, 0.8), HIT - 0.04)
	burst(l, "bat", [AppTheme.INK], 8, Vector2(200, 400), -300.0, 0.9, Vector2(0.4, 0.7), HIT)
	say("BOO!", l + Vector2(0, -badge * 0.7), Color("ff7a12"), HIT)
	react_squash(HIT - 0.04)


func act_gift_surprise() -> void:
	var start := w + Vector2(dir * badge * 0.3, -badge * 0.2)
	var box := prop("gift_box", 100, start)
	var t := tw()
	t.tween_method(_arc_step.bind(box, start, l + Vector2(0, badge * 0.3), -badge * 0.7, false), 0.0, 1.0, 0.3)
	t.tween_property(box, "scale", Vector2(1.2, 0.85), 0.06)
	t.tween_property(box, "scale", Vector2(0.01, 0.01), 0.06)
	burst(l + Vector2(0, badge * 0.2), "gift", [AppTheme.RED, AppTheme.YELLOW, AppTheme.MINT], 10, Vector2(200, 420), 500.0, 0.8, Vector2(0.4, 0.7), HIT - 0.02)
	burst(l, "star", [AppTheme.YELLOW, Color.WHITE], 18, Vector2(200, 500), 300.0, 0.6, Vector2(0.25, 0.5), HIT - 0.02)
	say("SURPRISE!", l + Vector2(0, -badge * 0.7), AppTheme.RED, HIT)
	react_fly(HIT, Vector2(dir * 40, -view.y), 2.0)


func act_firework_finale() -> void:
	var start := w + Vector2(dir * badge * 0.3, badge * 0.2)
	var rocket := prop("firework", 80, start)
	var t := tw()
	t.tween_method(_arc_step.bind(rocket, start, l + Vector2(0, -badge * 0.4), -badge * 1.4, true), 0.0, 1.0, 0.36)
	t.tween_callback(rocket.queue_free)
	puffs_along(rocket, 0.0, 0.36)
	for i in 3:
		var p := l + Vector2(randf_range(-0.6, 0.6), randf_range(-0.7, 0.1)) * badge
		burst(p, "sparkle", [[AppTheme.PINK, AppTheme.YELLOW, AppTheme.BLUE][i], Color.WHITE], 22, Vector2(200, 380), 120.0, 0.8, Vector2(0.25, 0.5), HIT - 0.12 + i * 0.12)
	flash_at(HIT - 0.12, 0.5, Color(1, 0.9, 0.7))
	say("HAPPY NEW YEAR!", l + Vector2(0, -badge * 0.75), AppTheme.YELLOW, HIT)
	react_burn(HIT, Color(0.5, 0.45, 0.6))


func act_cupid_arrow() -> void:
	shoot("cupid_arrow", w + Vector2(dir * badge * 0.4, -badge * 0.1), l, 120, 0.12, 0.26, -30.0)
	burst(l, "heart", [AppTheme.PINK, Color("ff9ec4")], 22, Vector2(140, 360), -200.0, 1.0, Vector2(0.4, 0.8), HIT - 0.1)
	say("SMITTEN!", l + Vector2(0, -badge * 0.7), AppTheme.PINK, HIT - 0.1)
	react_hearts(HIT - 0.1)


func act_lion_dance() -> void:
	var head := prop("lion_head", 150, w + Vector2(dir * badge * 0.25, -badge * 0.15))
	pop(head, 0.0)
	var t := tw()
	for i in 2:
		t.tween_property(head, "position:y", head.position.y - 26 * k, 0.08)
		t.tween_property(head, "position:y", head.position.y, 0.08)
	t.tween_property(head, "position", l + Vector2(-dir * badge * 0.3, -badge * 0.1), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.3)
	t.tween_property(head, "modulate:a", 0.0, 0.15)
	burst(l, "coin", [AppTheme.GOLD, AppTheme.YELLOW], 20, Vector2(180, 420), 700.0, 0.8, Vector2(0.35, 0.6), HIT)
	say("GONG!", l + Vector2(0, -badge * 0.7), AppTheme.GOLD, HIT)
	react_fly(HIT + 0.02, Vector2(dir * view.x * 0.6, -badge * 0.5), 1.0)


func act_hay_bale_roll() -> void:
	var start := Vector2(w.x - dir * badge * 0.2, l.y + badge * 0.2)
	var bale := prop("hay_bale", 140, start)
	var t := tw()
	t.tween_property(bale, "position:x", l.x - dir * badge * 0.1, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(bale, "rotation", TAU * 1.5 * dir, 0.42)
	t.tween_property(bale, "position:x", l.x + dir * view.x * 0.5, 0.5)
	t.parallel().tween_property(bale, "rotation", TAU * 3.0 * dir, 0.5)
	burst(l + Vector2(0, badge * 0.4), "leaf", [Color("e8c15a"), Color("c79a2e")], 18, Vector2(100, 280), 300.0, 0.8, Vector2(0.3, 0.6), HIT - 0.06)
	say("THUMP!", l + Vector2(0, -badge * 0.7), Color("c79a2e"), HIT - 0.06)
	react_squash(HIT - 0.06)


func act_beach_ball_bonk() -> void:
	var start := w + Vector2(dir * badge * 0.35, -badge * 0.2)
	var ball := prop("beach_ball", 100, start)
	var t := tw()
	t.tween_method(_arc_step.bind(ball, start, l + Vector2(0, -badge * 0.35), -badge * 0.8, false), 0.0, 1.0, 0.32)
	t.tween_method(_arc_step.bind(ball, l + Vector2(0, -badge * 0.35), l + Vector2(dir * view.x * 0.45, badge * 0.4), -badge * 0.7, false), 0.0, 1.0, 0.45)
	tw().tween_property(ball, "rotation", TAU * 2.0 * dir, 0.8)
	impact_star(l + Vector2(0, -badge * 0.35), HIT - 0.15)
	say("BONK!", l + Vector2(dir * badge * 0.4, -badge * 0.65), AppTheme.BLUE, HIT - 0.15)
	react_dizzy(HIT - 0.12)


func act_palayok_smash() -> void:
	var pot := prop("palayok", 120, l + Vector2(0, -badge * 0.95))
	pot.modulate.a = 0.0
	var t := tw()
	t.tween_property(pot, "modulate:a", 1.0, 0.1)
	t.tween_property(pot, "rotation", deg_to_rad(12.0), 0.08)
	t.tween_property(pot, "rotation", deg_to_rad(-12.0), 0.08)
	t.tween_property(pot, "position:y", l.y - badge * 0.2, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(pot.queue_free)
	burst(l + Vector2(0, -badge * 0.2), "shard", [Color("c46a2f"), Color("a85a26")], 12, Vector2(160, 360), 600.0, 0.6, Vector2(0.4, 0.7), HIT - 0.04)
	burst(l + Vector2(0, -badge * 0.2), "dot", [AppTheme.PINK, AppTheme.MINT, AppTheme.BLUE, AppTheme.YELLOW], 30, Vector2(160, 420), 700.0, 0.8, Vector2(0.3, 0.6), HIT - 0.04)
	say("PALAYOK!", l + Vector2(0, -badge * 0.75), AppTheme.PINK, HIT)
	react_dizzy(HIT)

# --- Anime Power --------------------------------------------------------------------------------
# Generic power moves from the genre with looks of our own: power up, then cut loose. Each has a
# charge-up, a big moment (focus lines, flash, shake) and a comic word.

func act_overdrive_beam() -> void:
	var heat := [AppTheme.RED, Color("ff9f1c")]
	var hand := w + Vector2(dir * badge * 0.62, badge * 0.05)
	aura(0.0, 0.8, [AppTheme.YELLOW, Color("ff7a12"), AppTheme.RED])
	vibrate(win_badge, 0.0, 0.4)
	rumble(0.04, 0.36)
	var ball := charge(hand, heat, 0.0, 0.4, 0.8)
	say("FULL POWER!", w + Vector2(0, -badge * 0.9), Color("ff7a12"), 0.06, 0.3)
	var far := Vector2(view.x + 80.0 if dir > 0 else -80.0, hand.y)
	mega_beam(hand, far, heat, 0.42, 0.4)
	flash_at(0.42, 0.9, Color(1, 0.95, 0.85))
	shake_at(0.44, 1.4)
	focus_lines(l, 0.44, 0.32)
	say("BLAST OFF!", l + Vector2(0, -badge * 0.72), AppTheme.RED, 0.46)
	react_fly(0.45, Vector2(dir * view.x * 0.85, -badge * 0.2), 2.0)
	at(0.86, _shrink_away.bind(ball))


func act_solar_orb() -> void:
	var sun := [Color("ff7a12"), Color("fff3b0")]
	var above := Vector2(w.x + dir * badge * 0.25, maxf(badge * 0.62, w.y - badge * 1.3))
	aura(0.0, 0.5, [AppTheme.YELLOW, Color("ff7a12")])
	var lift := tw()
	lift.tween_property(win_badge, "rotation", deg_to_rad(-8.0 * dir), 0.2)
	lift.tween_interval(0.25)
	lift.tween_property(win_badge, "rotation", deg_to_rad(10.0 * dir), 0.08)
	lift.tween_property(win_badge, "rotation", 0.0, 0.25)
	var ball := charge(above, sun, 0.0, 0.44, 1.5)
	rumble(0.08, 0.34)
	say("GATHER UP!", above + Vector2(-dir * badge * 1.15, 0), Color("ff7a12"), 0.1, 0.3)
	var t := tw()
	t.tween_interval(0.45)
	t.tween_property(ball, "position", l, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(ball, "scale", Vector2.ONE * 2.6, 0.14)
	t.parallel().tween_property(ball, "modulate:a", 0.0, 0.3)
	boom(l, 0.56, [Color("ff7a12"), AppTheme.YELLOW, AppTheme.RED])
	focus_lines(l, 0.56, 0.28)
	say("SOLAR SLAM!", l + Vector2(0, -badge * 0.72), Color("ff7a12"), 0.58)
	react_burn(0.57)


func act_tempest_orb() -> void:
	var storm := [AppTheme.PURPLE, Color("b8fff0")]
	var palm := w + Vector2(dir * badge * 0.58, badge * 0.05)
	var ball := charge(palm, storm, 0.0, 0.34, 0.62)
	swirl(ball, Color("b8fff0"), 0.95)
	burst(palm, "streak", [Color("b8fff0"), Color.WHITE], 10, Vector2(-1, -1), 0.0, 0.3, Vector2(0.3, 0.6), 0.05)
	var start := winner.position
	var t := tw()
	t.tween_interval(0.36)
	t.tween_property(winner, "position:x", start.x + (l.x - w.x) - dir * badge * 0.98, 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.28)
	t.tween_property(winner, "position:x", start.x, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ghost_trail(0.36, 0.1)
	var b := tw()
	b.tween_interval(0.36)
	b.tween_property(ball, "position", l + Vector2(-dir * badge * 0.28, 0), 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	b.tween_property(ball, "scale", Vector2.ONE * 1.2, 0.16)
	b.tween_property(ball, "scale", Vector2.ONE * 2.4, 0.08)
	b.parallel().tween_property(ball, "modulate:a", 0.0, 0.12)
	for i in 3:
		impact_small(l + Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)) * badge, 0.47 + i * 0.05)
	shake_at(0.47, 0.7)
	focus_lines(l, 0.47, 0.34)
	say("WHIRRR!", l + Vector2(0, -badge * 0.72), AppTheme.PURPLE, 0.48)
	flash_at(0.62, 0.7, Color(0.9, 0.85, 1.0))
	shake_at(0.62, 1.2)
	react_fly(0.62, Vector2(dir * view.x * 0.7, -badge * 0.6), 3.0)


func act_blaze_uppercut() -> void:
	var fire := [AppTheme.YELLOW, Color("ff7a12"), AppTheme.RED]
	aura(0.0, 0.62, fire)
	say("BURN!", w + Vector2(0, -badge * 0.88), AppTheme.RED, 0.04, 0.3)
	var start := winner.position
	var low := start + Vector2((l.x - w.x) - dir * badge * 0.6, badge * 0.34)
	var high := low + Vector2(dir * badge * 0.15, -badge * 1.05)
	var t := tw()
	t.tween_interval(0.22)
	t.tween_property(winner, "position", low, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(win_badge, "rotation", deg_to_rad(-15.0 * dir), 0.13)
	t.tween_property(winner, "position", high, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(win_badge, "rotation", deg_to_rad(22.0 * dir), 0.14)
	t.tween_interval(0.12)
	t.tween_property(winner, "position", start, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(win_badge, "rotation", 0.0, 0.22)
	ghost_trail(0.22, 0.27, Color(1.0, 0.6, 0.3, 0.55))
	flame_arc(l + Vector2(-dir * badge * 0.25, 0), 0.35, 0.16)
	impact_star(l + Vector2(-dir * badge * 0.2, badge * 0.15), 0.42)
	focus_lines(l, 0.42, 0.24)
	say("UPPERCUT!", l + Vector2(dir * badge * 0.25, -badge * 0.78), Color("ff7a12"), 0.44)
	react_fly(0.42, Vector2(dir * badge * 0.4, -view.y * 0.95), 2.5)


func act_shadow_swarm() -> void:
	var shade := Color(0.3, 0.24, 0.48)
	burst(w, "puff", [Color(0.88, 0.88, 0.96), Color(0.62, 0.62, 0.72)], 12, Vector2(60, 220), -60.0, 0.5, Vector2(0.8, 1.4), 0.02)
	say("SPLIT!", w + Vector2(0, -badge * 0.9), AppTheme.PURPLE, 0.04, 0.3)
	var spots := [Vector2(-0.9, -0.75), Vector2(0.1, -1.05), Vector2(1.0, -0.65), Vector2(-1.0, 0.6), Vector2(0.15, 0.9), Vector2(1.05, 0.55)]
	for i in spots.size():
		var home := w + (spots[i] as Vector2) * badge * Vector2(0.62, 0.48)
		home.x = clampf(home.x, badge * 0.3, view.x - badge * 0.3)
		var copy := afterimage(home, Color(shade, 0.0))
		copy.scale *= 0.6
		var appear := 0.08 + i * 0.035
		var leap := 0.3 + i * 0.03
		var pile := l + Vector2(randf_range(-0.34, 0.34), randf_range(-0.4, 0.18)) * badge
		burst(home, "puff", [Color(0.88, 0.88, 0.96)], 5, Vector2(30, 90), -40.0, 0.4, Vector2(0.5, 0.8), appear)
		var t := tw()
		t.tween_interval(appear)
		t.tween_property(copy, "modulate:a", 0.96, 0.04)
		t.tween_interval(leap - appear - 0.04)
		t.tween_property(copy, "position", pile, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(copy, "rotation", randf_range(-0.7, 0.7), 0.12)
		t.tween_interval(0.8 - leap - 0.12)
		t.tween_callback(_poof.bind(copy))
	burst(l, "puff", [Color(0.95, 0.95, 1.0), Color(0.75, 0.75, 0.82)], 20, Vector2(100, 300), -40.0, 0.7, Vector2(1.0, 1.8), 0.44)
	for i in 3:
		burst(l + Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.3)) * badge, "star", [AppTheme.YELLOW, Color.WHITE], 6, Vector2(120, 260), 200.0, 0.4, Vector2(0.3, 0.5), 0.44 + i * 0.07)
		shake_at(0.44 + i * 0.07, 0.6)
	say("POW!", l + Vector2(-dir * badge * 0.5, -badge * 0.55), AppTheme.RED, 0.45, 0.35)
	say("BAM!", l + Vector2(dir * badge * 0.5, -badge * 0.35), AppTheme.BLUE, 0.53, 0.3)
	focus_lines(l, 0.44, 0.3)
	react_squash(0.5)


func act_cyclone_kick() -> void:
	var start := winner.position
	var t := tw()
	t.tween_property(winner, "position", start + Vector2(0, -badge * 0.25), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(winner, "position", start + Vector2((l.x - w.x) - dir * badge * 0.72, -badge * 0.2), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.24)
	t.tween_property(winner, "position", start, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw().tween_property(win_badge, "rotation", TAU * 4.0 * dir, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	whirl(0.06, 0.6)
	ghost_trail(0.14, 0.22, Color(0.75, 0.9, 1.0, 0.5))
	for i in 3:
		impact_star(l + Vector2(-dir * badge * 0.3, (0.2 - i * 0.2) * badge), 0.38 + i * 0.07)
	burst(l, "streak", [Color.WHITE, Color("9fe3ff")], 14, Vector2(200, 480), 0.0, 0.4, Vector2(0.4, 0.8), 0.4)
	focus_lines(l, 0.38, 0.3)
	say("WHIRLWIND!", l + Vector2(0, -badge * 0.75), AppTheme.BLUE, 0.4)
	react_fly(0.52, Vector2(dir * view.x * 0.65, -badge * 0.5), 3.0)


func act_energy_disc() -> void:
	var over := w + Vector2(0, -badge * 0.82)
	over.y = maxf(over.y, badge * 0.4)
	var disc := saw_disc(over, Color("ff4f8b"))
	disc.scale = Vector2.ZERO
	var t := tw()
	t.tween_property(disc, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.09)
	t.tween_method(_arc_step.bind(disc, over, l, -badge * 0.25, false), 0.0, 1.0, 0.12)
	t.tween_property(disc, "position", l + Vector2(dir * view.x * 0.7, -badge * 0.2), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	say("HUMMM...", over + Vector2(-dir * badge * 0.95, 0), Color("ff4f8b"), 0.06, 0.28)
	burst(over, "sparkle", [Color("ff4f8b"), Color.WHITE], 12, Vector2(-1, -1), 0.0, 0.3, Vector2(0.25, 0.45), 0.0)
	slash_mark(l, 0.45, 0.0)
	burst(l, "sparkle", [Color("ff4f8b"), Color.WHITE], 16, Vector2(160, 380), 0.0, 0.4, Vector2(0.3, 0.6), 0.45)
	focus_lines(l, 0.45, 0.24)
	say("SLICE!", l + Vector2(0, -badge * 0.72), Color("ff4f8b"), 0.46)
	react_split(0.47)


func act_storm_strike() -> void:
	var hand := w + Vector2(dir * badge * 0.55, badge * 0.1)
	var spark := charge(hand, [AppTheme.PURPLE, Color("fff3b0")], 0.0, 0.34, 0.45)
	for i in 6:
		bolt(hand + Vector2.from_angle(randf() * TAU) * badge * 0.45, hand, 0.04 + i * 0.05, Color(AppTheme.PURPLE, 0.75))
	say("CRACKLE!", w + Vector2(0, -badge * 0.9), AppTheme.PURPLE, 0.06, 0.3)
	vibrate(win_badge, 0.0, 0.34)
	var start := winner.position
	var t := tw()
	t.tween_interval(0.36)
	t.tween_property(winner, "position:x", start.x + (l.x - w.x) + dir * badge * 0.45, 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.34)
	t.tween_property(winner, "position:x", start.x, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var s := tw()
	s.tween_interval(0.36)
	s.tween_property(spark, "position", l + Vector2(dir * badge * 0.5, 0), 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	s.tween_property(spark, "modulate:a", 0.0, 0.15)
	ghost_trail(0.36, 0.08, Color(0.8, 0.7, 1.0, 0.55))
	at(0.38, _streak.bind(w, l + Vector2(dir * badge * 0.5, 0), AppTheme.PURPLE))
	for i in 3:
		bolt(Vector2(l.x + randf_range(-0.4, 0.4) * badge, l.y - badge * 0.7), l, 0.44 + i * 0.05, Color(AppTheme.PURPLE, 0.75))
	flash_at(0.44, 0.8, Color(0.92, 0.88, 1.0))
	shake_at(0.44, 1.1)
	focus_lines(l, 0.44, 0.26)
	say("ZZRAK!", l + Vector2(0, -badge * 0.72), AppTheme.PURPLE, 0.45)
	react_burn(0.45, Color(0.45, 0.4, 0.62))


func act_inferno_spiral() -> void:
	var fire := [AppTheme.YELLOW, Color("ff7a12"), AppTheme.RED]
	aura(0.0, 0.72, fire)
	vibrate(win_badge, 0.0, 0.18)
	var start := winner.position
	var t := tw()
	t.tween_interval(0.18)
	t.tween_property(winner, "position", start + Vector2((l.x - w.x) - dir * badge * 0.3, badge * 0.3), 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_property(winner, "position", start + Vector2((l.x - w.x) - dir * badge * 0.1, -badge * 1.15), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.08)
	t.tween_property(winner, "position", start, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw().tween_property(win_badge, "rotation", TAU * 2.0 * dir, 0.3).set_delay(0.3)
	fire_spiral(l, 0.3, 0.32)
	for i in 3:
		impact_star(l + Vector2(randf_range(-0.2, 0.2) * badge, (0.25 - i * 0.35) * badge), 0.34 + i * 0.08)
	focus_lines(l, 0.34, 0.34)
	say("INFERNO!", l + Vector2(dir * badge * 0.6, -badge * 0.45), Color("ff7a12"), 0.4)
	react_fly(0.42, Vector2(dir * badge * 0.2, -view.y), 3.0)


func act_rapid_barrage() -> void:
	var start := winner.position
	var close := start + Vector2((l.x - w.x) - dir * badge * 0.88, 0)
	var t := tw()
	t.tween_property(winner, "position", close, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	for i in 8:
		t.tween_property(winner, "position:x", close.x + dir * badge * 0.16, 0.022)
		t.tween_property(winner, "position:x", close.x, 0.022)
	t.tween_property(winner, "position:x", close.x + dir * badge * 0.3, 0.04).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.2)
	t.tween_property(winner, "position", start, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 14:
		var spot := l + Vector2(-dir * badge * randf_range(0.1, 0.42), randf_range(-0.38, 0.38) * badge)
		at(0.15 + i * 0.024, _jab.bind(spot))
	for i in 6:
		at(0.16 + i * 0.05, _play_sound.bind("clash_hit", -8.0, randf_range(0.9, 1.3)))
	say("RAPID!", w + Vector2(0, -badge * 0.9), AppTheme.RED, 0.15, 0.3)
	impact_star(l + Vector2(-dir * badge * 0.25, 0), 0.5)
	focus_lines(l, 0.5, 0.26)
	say("x100!", l + Vector2(0, -badge * 0.72), AppTheme.RED, 0.5)
	react_fly(0.52, Vector2(dir * view.x * 0.7, -badge * 0.4), 2.0)


func act_power_up_aura() -> void:
	var fire := [Color.WHITE, AppTheme.YELLOW, Color("ff7a12")]
	aura(0.0, 0.75, fire)
	var glow := tw()
	glow.tween_property(win_badge, "modulate", Color(1.35, 1.22, 0.85), 0.25)
	glow.tween_interval(0.5)
	glow.tween_property(win_badge, "modulate", Color.WHITE, 0.2)
	for i in 3:
		ring(w, 0.05 + i * 0.12, Color("ff7a12"))
	rumble(0.0, 0.36)
	vibrate(win_badge, 0.0, 0.36)
	say("POWER UP!", w + Vector2(0, -badge * 0.92), Color("ff7a12"), 0.08, 0.3)
	burst(w, "sparkle", [AppTheme.YELLOW, Color.WHITE], 16, Vector2(80, 220), -300.0, 0.5, Vector2(0.25, 0.5), 0.1)
	var start := winner.position
	var t := tw()
	t.tween_interval(0.4)
	t.tween_property(winner, "position:x", start.x + (l.x - w.x) - dir * badge * 0.62, 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_interval(0.24)
	t.tween_property(winner, "position:x", start.x, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ghost_trail(0.4, 0.08, Color(1.0, 0.85, 0.45, 0.6))
	impact_star(l + Vector2(-dir * badge * 0.3, 0), 0.48)
	focus_lines(l, 0.48, 0.28, Color(1.0, 0.96, 0.8))
	say("MAX POWER!", l + Vector2(0, -badge * 0.74), Color("ff7a12"), 0.5)
	react_fly(0.49, Vector2(dir * view.x * 0.7, -badge * 0.8), 2.0)


# --- Anime Power: shared pieces -------------------------------------------------------------------

## A soft round glow, white with alpha (tinted by modulate).
static var _soft_texture: Texture2D


static func _soft() -> Texture2D:
	if _soft_texture == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.width = 128
		tex.height = 128
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		_soft_texture = tex
	return _soft_texture


## A glowing energy orb with an ink edge; scale 1 is about a badge wide. `colors` = [body, heart].
func orb(pos: Vector2, colors: Array) -> Node2D:
	var holder := Node2D.new()
	holder.position = pos
	stage.add_child(holder)
	var halo := Sprite2D.new()
	halo.texture = _soft()
	halo.modulate = Color(colors[0], 0.7)
	halo.scale = Vector2.ONE * badge * 1.7 / 128.0
	holder.add_child(halo)
	holder.add_child(_disc(badge * 0.53, AppTheme.INK))
	holder.add_child(_disc(badge * 0.47, colors[0]))
	var heart := Sprite2D.new()
	heart.texture = _soft()
	heart.modulate = colors[colors.size() - 1]
	heart.scale = Vector2.ONE * badge * 0.85 / 128.0
	holder.add_child(heart)
	var core := Sprite2D.new()
	core.texture = _soft()
	core.scale = Vector2.ONE * badge * 0.45 / 128.0
	holder.add_child(core)
	var shimmer := tw().set_loops(7)
	shimmer.tween_property(heart, "scale", heart.scale * 1.15, 0.07)
	shimmer.tween_property(heart, "scale", heart.scale, 0.07)
	return holder


## Power gathering at `pos`: sparks pulled in, rings closing in and an orb swelling to `size`.
func charge(pos: Vector2, colors: Array, start: float, length: float, size: float) -> Node2D:
	var o := orb(pos, colors)
	o.scale = Vector2.ZERO
	var t := tw()
	t.tween_interval(start)
	t.tween_property(o, "scale", Vector2.ONE * size, length).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	gather(pos, colors, start, length)
	for i in 3:
		ring_in(pos, start + i * length / 3.0, colors[0], length / 3.0 + 0.06)
	return o


## Sparks drawn in toward `pos` from all around.
func gather(pos: Vector2, colors: Array, start: float, length: float) -> void:
	var p := CPUParticles2D.new()
	p.texture = FxTextures.texture("sparkle")
	p.emitting = false
	p.amount = 30
	var life := maxf(0.15, length * 0.6)
	p.lifetime = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = badge * 0.95
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	var pull := 2.0 * badge * 0.95 / (life * life)  # Arrives at the centre as it fades.
	p.radial_accel_min = -pull
	p.radial_accel_max = -pull * 0.9
	p.scale_amount_min = 0.25 * k
	p.scale_amount_max = 0.55 * k
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(colors[0], 0.0), colors[0], Color.WHITE])
	p.color_ramp = ramp
	p.position = pos
	stage.add_child(p)
	at(start, _set_emitting.bind(p, true))
	at(start + maxf(0.05, length - life * 0.9), _set_emitting.bind(p, false))


## A ring closing in on `pos` (power being drawn in).
func ring_in(pos: Vector2, start: float, color: Color, length: float) -> void:
	var r := Sprite2D.new()
	r.texture = FxTextures.texture("glow_ring")
	r.modulate = Color(color, 0.0)
	r.position = pos
	r.scale = Vector2.ONE * 5.0 * k
	stage.add_child(r)
	var t := tw()
	t.tween_interval(start)
	t.tween_property(r, "modulate:a", 0.9, 0.04)
	t.tween_property(r, "scale", Vector2.ONE * 0.4 * k, length).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(r, "modulate:a", 0.0, length).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_callback(r.queue_free)


## A huge beam: an ink edge, a hot body, a white core and sparks streaming along it.
func mega_beam(from: Vector2, to: Vector2, colors: Array, start: float, hold: float) -> void:
	var lines: Array[Line2D] = [
		line([from, from], Color(colors[1], 0.5), 132.0 * k),
		line([from, from], AppTheme.INK, 88.0 * k),
		line([from, from], colors[0], 74.0 * k),
		line([from, from], Color("fff3b0"), 46.0 * k),
		line([from, from], Color.WHITE, 26.0 * k),
	]
	for l2 in lines:
		l2.visible = false
		var t := tw()
		t.tween_interval(start)
		t.tween_callback(l2.set_visible.bind(true))
		t.tween_method(_grow_line.bind(l2, from, to), 0.0, 1.0, 0.1)
		t.tween_interval(hold)
		t.tween_property(l2, "width", 0.0, 0.14)
	var pulse := tw()
	pulse.tween_interval(start + 0.1)
	for i in 4:
		pulse.tween_property(lines[2], "width", 84.0 * k, 0.05)
		pulse.tween_property(lines[2], "width", 70.0 * k, 0.05)
	var sparks := CPUParticles2D.new()
	sparks.texture = FxTextures.texture("sparkle")
	sparks.emitting = false
	sparks.amount = 40
	sparks.lifetime = 0.35
	sparks.direction = (to - from).normalized()
	sparks.spread = 8.0
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = 1200.0 * k
	sparks.initial_velocity_max = 1800.0 * k
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 30.0 * k
	sparks.scale_amount_min = 0.3 * k
	sparks.scale_amount_max = 0.6 * k
	sparks.color_ramp = FxTextures.gradient([Color.WHITE, colors[1]])
	sparks.position = from
	stage.add_child(sparks)
	at(start + 0.04, _set_emitting.bind(sparks, true))
	at(start + hold, _set_emitting.bind(sparks, false))


## Manga focus lines rushing in on `pos` for the big moment.
func focus_lines(pos: Vector2, start: float, hold: float, color := Color.WHITE) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.visible = false
	stage.add_child(holder)
	var reach := view.length()
	for i in 36:
		var a := TAU * i / 36.0 + randf_range(-0.05, 0.05)
		var inner := badge * randf_range(0.78, 1.15)
		var half := randf_range(0.01, 0.026)
		var wedge := Polygon2D.new()
		wedge.polygon = PackedVector2Array([Vector2.from_angle(a - half) * reach, Vector2.from_angle(a + half) * reach, Vector2.from_angle(a) * inner])
		wedge.color = Color(color, 0.85)
		holder.add_child(wedge)
	at(start, holder.set_visible.bind(true))
	var t := tw()
	t.tween_interval(start + hold)
	t.tween_property(holder, "modulate:a", 0.0, 0.12)


## Flames of power rising off the winner's badge, with a glow behind it.
func aura(start: float, length: float, colors: Array) -> void:
	var middle := win_badge.size * 0.5
	var glow := Sprite2D.new()
	glow.texture = _soft()
	glow.modulate = Color(colors[colors.size() - 1], 0.0)
	glow.scale = Vector2.ONE * badge * 1.7 / 128.0
	glow.position = middle
	glow.show_behind_parent = true
	win_badge.add_child(glow)
	var p := CPUParticles2D.new()
	p.texture = FxTextures.texture("flame")
	p.emitting = false
	p.amount = 36
	p.lifetime = 0.45
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = badge * 0.44
	p.direction = Vector2.UP
	p.spread = 15.0
	p.gravity = Vector2(0, -520.0 * k)
	p.initial_velocity_min = 60.0 * k
	p.initial_velocity_max = 150.0 * k
	p.scale_amount_min = 0.45 * k
	p.scale_amount_max = 0.95 * k
	p.color_ramp = FxTextures.gradient(colors)
	p.position = middle
	p.show_behind_parent = true
	win_badge.add_child(p)
	var t := tw()
	t.tween_interval(start)
	t.tween_callback(_set_emitting.bind(p, true))
	t.tween_property(glow, "modulate:a", 0.85, 0.12)
	t.tween_interval(length)
	t.tween_callback(_set_emitting.bind(p, false))
	t.tween_property(glow, "modulate:a", 0.0, 0.2)


## A node trembling with power.
func vibrate(node: Control, start: float, length: float) -> void:
	var home := node.position
	var t := tw()
	t.tween_interval(start)
	for i in int(length / 0.04):
		t.tween_property(node, "position", home + Vector2(randf_range(-4, 4), randf_range(-3, 3)) * k, 0.04)
	t.tween_property(node, "position", home, 0.03)


## A low rumble: small shakes in a row.
func rumble(start: float, length: float) -> void:
	for i in int(length / 0.09):
		shake_at(start + i * 0.09, 0.25)


## A copy of the winner's badge (shadow copies, afterimages).
func afterimage(pos: Vector2, tint: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = win_badge.texture
	var size := maxf(1.0, maxf(win_badge.texture.get_width(), win_badge.texture.get_height()))
	s.scale = Vector2.ONE * badge / size
	s.modulate = tint
	s.position = pos
	stage.add_child(s)
	return s


## Fading copies left behind by the winner's badge as it dashes.
func ghost_trail(start: float, length: float, tint := Color(1, 1, 1, 0.5)) -> void:
	var count := maxi(2, int(length / 0.025))
	for i in count:
		at(start + i * length / count, _afterimage_now.bind(tint))


## Spinning arms of light on an orb.
func swirl(holder: Node2D, color: Color, length: float) -> void:
	var spin := Node2D.new()
	holder.add_child(spin)
	for arm in 3:
		var pts := PackedVector2Array()
		for i in 14:
			var u := i / 13.0
			pts.append(Vector2.from_angle(arm * TAU / 3.0 + u * 4.2) * badge * 0.5 * u)
		var l2 := Line2D.new()
		l2.points = pts
		l2.width = 7.0 * k
		l2.default_color = color
		l2.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l2.end_cap_mode = Line2D.LINE_CAP_ROUND
		spin.add_child(l2)
	tw().tween_property(spin, "rotation", -TAU * 6.0 * dir, length)


## Wind arcs whirling around the winner's badge (they spin with it).
func whirl(start: float, length: float) -> void:
	var holder := Node2D.new()
	holder.position = win_badge.size * 0.5
	holder.visible = false
	win_badge.add_child(holder)
	for arm in 3:
		var pts := PackedVector2Array()
		for i in 10:
			pts.append(Vector2.from_angle(arm * TAU / 3.0 + i * 0.16) * badge * (0.62 + i * 0.012))
		for layer: Array in [[AppTheme.INK, 11.0], [Color("9fe3ff"), 6.0]]:
			var l2 := Line2D.new()
			l2.points = pts
			l2.width = float(layer[1]) * k
			l2.default_color = layer[0]
			l2.begin_cap_mode = Line2D.LINE_CAP_ROUND
			l2.end_cap_mode = Line2D.LINE_CAP_ROUND
			holder.add_child(l2)
	at(start, holder.set_visible.bind(true))
	var t := tw()
	t.tween_interval(start + length)
	t.tween_property(holder, "modulate:a", 0.0, 0.12)


## A spinning saw of energy with an ink edge.
func saw_disc(pos: Vector2, color: Color) -> Node2D:
	var holder := Node2D.new()
	holder.position = pos
	stage.add_child(holder)
	var spin := Node2D.new()
	holder.add_child(spin)
	for layer: Array in [[AppTheme.INK, 64.0, 50.0], [color, 56.0, 43.0], [Color("ffd1e3"), 30.0, 26.0], [Color.WHITE, 16.0, 14.0]]:
		var p := Polygon2D.new()
		var pts := PackedVector2Array()
		for pt: Vector2 in _star_points(float(layer[1]), float(layer[2]), 14):
			pts.append(pt * k)
		p.polygon = pts
		p.color = layer[0]
		spin.add_child(p)
	tw().tween_property(spin, "rotation", TAU * 10.0 * dir, 1.0)
	return holder


## A crescent of fire swept upward through `pos` (uppercuts).
func flame_arc(pos: Vector2, start: float, length: float) -> void:
	var p := _fire_emitter(48)
	stage.add_child(p)
	_arc_point(0.0, p, pos)
	at(start, _set_emitting.bind(p, true))
	tw().tween_method(_arc_point.bind(p, pos), 0.0, 1.0, length).set_delay(start)
	at(start + length, _set_emitting.bind(p, false))


## A spiral of fire rising through `pos`.
func fire_spiral(pos: Vector2, start: float, length: float) -> void:
	var p := _fire_emitter(70)
	stage.add_child(p)
	_spiral_point(0.0, p, pos)
	at(start, _set_emitting.bind(p, true))
	tw().tween_method(_spiral_point.bind(p, pos), 0.0, 1.0, length).set_delay(start)
	at(start + length, _set_emitting.bind(p, false))
	burst(pos + Vector2(0, badge * 0.4), "flame", [AppTheme.YELLOW, Color("ff7a12"), AppTheme.RED], 18, Vector2(200, 420), -600.0, 0.5, Vector2(0.5, 1.0), start)


func _fire_emitter(amount: int) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _soft()
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.4
	p.local_coords = false
	p.spread = 180.0
	p.gravity = Vector2(0, -380.0 * k)
	p.initial_velocity_min = 10.0 * k
	p.initial_velocity_max = 60.0 * k
	p.scale_amount_min = 0.35 * k
	p.scale_amount_max = 0.7 * k
	p.color_ramp = FxTextures.gradient([Color.WHITE, AppTheme.YELLOW, Color("ff7a12"), AppTheme.RED])
	return p


func _arc_point(u: float, node: Node2D, center: Vector2) -> void:
	if is_instance_valid(node):
		var a := lerpf(PI * 0.55, -PI * 0.45, u)
		node.position = center + Vector2(cos(a) * badge * 0.5 * dir, sin(a) * badge * 0.7)


func _spiral_point(u: float, node: Node2D, center: Vector2) -> void:
	if is_instance_valid(node):
		var a := u * TAU * 2.5
		node.position = center + Vector2(sin(a) * badge * 0.5, lerpf(badge * 0.5, -badge * 1.3, u))


func _afterimage_now(tint: Color) -> void:
	if not is_instance_valid(win_badge):
		return
	# The badge's centre through its transform: the rect ignores the spin of a turning badge.
	var s := afterimage(_local(win_badge.get_global_transform() * (win_badge.size * 0.5)), tint)
	s.rotation = win_badge.rotation
	stage.move_child(s, 0)  # Behind the fighters.
	var t := tw()
	t.tween_property(s, "modulate:a", 0.0, 0.18)
	t.tween_callback(s.queue_free)


## One jab of a rapid barrage: a quick copy of the winner's badge and a pop.
func _jab(spot: Vector2) -> void:
	var s := afterimage(spot - Vector2(dir * badge * 0.15, 0), Color(1, 1, 1, 0.7))
	s.scale *= 0.5
	var t := tw()
	t.tween_property(s, "position", spot, 0.05)
	t.tween_property(s, "modulate:a", 0.0, 0.08)
	t.tween_callback(s.queue_free)
	burst(spot, "star", [AppTheme.YELLOW, Color.WHITE], 4, Vector2(100, 220), 0.0, 0.25, Vector2(0.25, 0.4), 0.0)
	ci.shake(0.25)


func _poof(node: Node2D) -> void:
	if is_instance_valid(node):
		burst(node.position, "puff", [Color(0.9, 0.9, 0.98), Color(0.7, 0.7, 0.8)], 6, Vector2(40, 120), -60.0, 0.4, Vector2(0.6, 1.0), 0.0)
		node.queue_free()


func _disc(radius: float, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 40:
		pts.append(Vector2.from_angle(TAU * i / 40.0) * radius)
	p.polygon = pts
	p.color = color
	return p


## A style whose act is missing: a plain hit, so the clip still ends properly.
# --- Content wave 3 -------------------------------------------------------------------------------
# Each act has its own prop and its own way to take the loser down, in the same badge-vs-badge
# staging as the rest.

func act_tsinelas() -> void:
	var start := w + Vector2(dir * badge * 0.32, -badge * 0.1)
	var hit := l + Vector2(-dir * badge * 0.12, -badge * 0.12)
	var slipper := prop("tsinelas", 104, start)
	slipper.modulate.a = 0.0
	var t := tw()
	t.tween_interval(0.12)
	t.tween_property(slipper, "modulate:a", 1.0, 0.03)
	t.tween_method(_arc_step.bind(slipper, start, hit, -badge * 0.4, false), 0.0, 1.0, 0.28)
	t.tween_method(_arc_step.bind(slipper, hit, hit + Vector2(-dir * badge * 0.7, -badge * 0.55), -badge * 0.3, false), 0.0, 1.0, 0.32)
	t.parallel().tween_property(slipper, "modulate:a", 0.0, 0.32)
	tw().tween_property(slipper, "rotation", TAU * 3.0 * dir, 0.78).set_delay(0.12)
	impact_star(hit, 0.43)
	say("PAK!", l + Vector2(0, -badge * 0.66), AppTheme.YELLOW, 0.43)
	react_dizzy(0.45)


func act_jeepney_rush() -> void:
	var lane := w.y + badge * 0.2
	var start := Vector2(w.x - dir * badge * 1.5, lane)
	var before := Vector2(w.x - dir * badge * 0.72, lane)
	var land := Vector2(l.x - dir * badge * 0.62, lane)
	var jeep := prop("jeepney", 150, start)
	var t := tw()
	t.tween_property(jeep, "position", before, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_method(_arc_step.bind(jeep, before, land, -badge * 1.35, false), 0.0, 1.0, 0.3)
	t.tween_property(jeep, "position", Vector2(l.x + dir * view.x * 0.7, lane), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var tilt := tw()
	tilt.tween_interval(0.16)
	tilt.tween_property(jeep, "rotation", deg_to_rad(-16.0 * dir), 0.1)
	tilt.tween_property(jeep, "rotation", deg_to_rad(12.0 * dir), 0.16)
	tilt.tween_property(jeep, "rotation", 0.0, 0.08)
	puffs_along(jeep, 0.0, 0.88)
	say("BEEP BEEP!", w + Vector2(0, -badge * 0.82), AppTheme.YELLOW, 0.02, 0.32)
	impact_star(l + Vector2(-dir * badge * 0.32, badge * 0.12), 0.46)
	say("PARA!", l + Vector2(0, -badge * 0.66), AppTheme.RED, 0.47)
	react_fly(0.47, Vector2(dir * view.x * 0.7, -badge * 0.75), 1.5)


func act_tinikling() -> void:
	var gap := badge * 0.64
	for side: float in [-1.0, 1.0]:
		var pole := prop("bamboo", 250, l + Vector2(0, side * gap))
		pop(pole, 0.0)
		var t := tw()
		t.tween_interval(0.14)
		t.tween_property(pole, "position:y", l.y + side * (gap + 20.0 * k), 0.05)
		t.tween_property(pole, "position:y", l.y + side * gap, 0.06)
		t.tween_interval(0.13)
		t.tween_property(pole, "position:y", l.y + side * gap * 1.12, 0.06)
		t.tween_property(pole, "position:y", l.y + side * badge * 0.08, 0.07).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		t.tween_interval(0.24)
		t.tween_property(pole, "position:y", l.y + side * gap, 0.14)
		t.tween_property(pole, "modulate:a", 0.0, 0.12)
		for beat: float in [0.0, 0.25]:
			burst(l + Vector2(randf_range(-0.4, 0.4) * badge, side * gap), "puff", [Color("e8dcc8"), Color("d8c8a8")], 5, Vector2(30, 90), -40.0, 0.4, Vector2(0.4, 0.7), beat + 0.02)
	say("tap", l + Vector2(-dir * badge * 0.75, -badge * 0.55), Color.WHITE, 0.0, 0.14)
	say("tap", l + Vector2(dir * badge * 0.75, -badge * 0.55), Color.WHITE, 0.25, 0.14)
	burst(l, "note", [AppTheme.PINK, AppTheme.YELLOW, AppTheme.MINT, AppTheme.BLUE], 12, Vector2(80, 220), -150.0, 0.9, Vector2(0.35, 0.6), HIT)
	shake_at(HIT, 0.8)
	say("CLAP!", l + Vector2(0, -badge * 1.0), AppTheme.YELLOW, HIT)
	react_squash(HIT)


func act_bowling() -> void:
	var floor_y := l.y + badge * 0.32
	var spots := [Vector2(0.4, -0.02), Vector2(0.6, -0.16), Vector2(0.6, 0.12), Vector2(0.8, -0.26), Vector2(0.8, 0.0), Vector2(0.8, 0.24)]
	for i in spots.size():
		var spot: Vector2 = l + Vector2(dir * spots[i].x * badge, spots[i].y * badge + badge * 0.06)
		spot.x = clampf(spot.x, badge * 0.2, view.x - badge * 0.2)
		var pin := prop("bowling_pin", 74, spot)
		pop(pin, 0.03 + i * 0.03)
		var fly := tw()
		fly.tween_interval(HIT + 0.01 + i * 0.02)
		fly.tween_property(pin, "position", spot + Vector2(dir * randf_range(0.5, 1.3), -randf_range(0.6, 1.4)) * badge, 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(pin, "rotation", randf_range(4.0, 9.0) * dir, 0.42)
		fly.parallel().tween_property(pin, "modulate:a", 0.0, 0.42)
	var start := Vector2(w.x - dir * badge * 0.15, floor_y)
	var ball := prop("bowling_ball", 82, start)
	ball.modulate.a = 0.0
	var t := tw()
	t.tween_interval(0.06)
	t.tween_property(ball, "modulate:a", 1.0, 0.03)
	t.tween_property(ball, "position:x", l.x - dir * badge * 0.22, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(ball, "position:x", l.x + dir * view.x * 0.65, 0.42)
	tw().tween_property(ball, "rotation", TAU * 4.0 * dir, 0.9).set_delay(0.06)
	impact_star(l + Vector2(-dir * badge * 0.25, badge * 0.2), HIT - 0.02)
	say("STRIKE!", l + Vector2(0, -badge * 0.7), AppTheme.YELLOW, HIT)
	react_fly(HIT, Vector2(dir * view.x * 0.5, -badge * 1.0), 2.0)


func act_snap_trap() -> void:
	var low := l + Vector2(0, badge * 0.62)
	var high := l + Vector2(0, -badge * 0.62)
	var jaws: Array[Node2D] = []
	for i in 2:
		var jaw := prop("trap_jaw", 230, Vector2(l.x, view.y + badge))
		if i == 1:
			jaw.scale.y = -1.0
		jaws.append(jaw)
	burst(low, "puff", [Color("8a6a4a"), Color("d8c8a8")], 12, Vector2(80, 220), 200.0, 0.5, Vector2(0.6, 1.0), 0.04)
	# Up out of the ground, jaws wide, wobbling... then SNAP.
	var open := [low + Vector2(0, badge * 0.2), high + Vector2(0, -badge * 0.2)]
	var shut := [l + Vector2(0, badge * 0.3), l + Vector2(0, -badge * 0.3)]
	for i in 2:
		var jaw := jaws[i]
		var t := tw()
		t.tween_property(jaw, "position", open[i], 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(jaw, "rotation", deg_to_rad(5.0 if i == 0 else -5.0), 0.1)
		t.tween_property(jaw, "rotation", deg_to_rad(-5.0 if i == 0 else 5.0), 0.1)
		t.tween_property(jaw, "rotation", 0.0, 0.03)
		t.tween_property(jaw, "position", shut[i], 0.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		t.tween_interval(0.12)
		for c in 2:
			t.tween_property(jaw, "position:y", (shut[i] as Vector2).y + (8.0 if i == 0 else -8.0) * k, 0.06)
			t.tween_property(jaw, "position:y", (shut[i] as Vector2).y, 0.06)
		t.tween_property(jaw, "position:y", view.y + badge, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	shake_at(HIT, 1.0)
	burst(l, "leaf", [Color("8ad06a"), Color("5fc84a"), Color("3f9a3a")], 12, Vector2(120, 300), 300.0, 0.7, Vector2(0.3, 0.6), HIT)
	say("CHOMP!", l + Vector2(dir * badge * 0.55, -badge * 0.95), AppTheme.MINT, HIT)
	react_sink(HIT + 0.02, badge * 1.4)


func act_volcano() -> void:
	var home := Vector2(l.x, l.y + badge * 0.62)
	var cone := prop("volcano", 250, Vector2(l.x, view.y + badge))
	var t := tw()
	t.tween_property(cone, "position:y", home.y, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6:
		t.tween_property(cone, "position:x", home.x + (7.0 if i % 2 == 0 else -7.0) * k, 0.04)
	t.tween_property(cone, "position:x", home.x, 0.03)
	t.tween_property(cone, "scale", Vector2(1.12, 0.9), 0.05)
	t.tween_property(cone, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.2)
	t.tween_property(cone, "position:y", view.y + badge, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	rumble(0.2, 0.26)
	var crater := l + Vector2(0, badge * 0.1)
	fireball(crater, HIT - 0.02, [AppTheme.YELLOW, Color("ff7a12"), AppTheme.RED])
	burst(crater, "flame", [AppTheme.YELLOW, Color("ff7a12"), AppTheme.RED], 22, Vector2(300, 700), 300.0, 0.7, Vector2(0.4, 0.9), HIT - 0.02)
	burst(crater, "dot", [Color("ffb020"), Color("ff4a1a"), Color("8a2a1a")], 24, Vector2(250, 650), 1200.0, 0.9, Vector2(0.25, 0.5), HIT)
	burst(crater, "puff", [Color(0.5, 0.48, 0.5), Color(0.35, 0.33, 0.36)], 10, Vector2(60, 180), -260.0, 1.0, Vector2(0.9, 1.5), HIT + 0.08)
	flash_at(HIT, 0.7, Color(1.0, 0.85, 0.6))
	shake_at(HIT, 1.3)
	say("ERUPT!", l + Vector2(dir * badge * 0.6, -badge * 0.75), Color("ff7a12"), HIT)
	react_fly(HIT, Vector2(dir * badge * 0.3, -view.y * 1.05), 2.5)


func act_laser_drone() -> void:
	var hover := Vector2(l.x, maxf(l.y - badge * 1.0, badge * 0.32))
	var drone := prop("laser_drone", 130, Vector2(l.x, -90.0))
	var t := tw()
	t.tween_property(drone, "position:y", hover.y, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.62)
	t.tween_property(drone, "position:y", -120.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var eye := hover + Vector2(0, 16.0 * k)
	for wave in 3:
		for b in 5:
			var foot := l + Vector2(lerpf(-0.55, 0.55, b / 4.0) * (1.0 - wave * 0.22) * badge, badge * 0.5)
			beam(eye, foot, AppTheme.RED, 5.0, 0.12 + wave * 0.07, 0.03)
	var cut := line([Vector2(-badge * 0.8, 0), Vector2(badge * 0.8, 0)], Color("c8fbff"), 9.0 * k)
	var glow := line([Vector2(-badge * 0.8, 0), Vector2(badge * 0.8, 0)], Color(1.0, 0.3, 0.85, 0.6), 22.0 * k)
	for bar_line: Line2D in [glow, cut]:
		bar_line.position = Vector2(l.x, l.y - badge * 0.6)
		bar_line.modulate.a = 0.0
		var s := tw()
		s.tween_interval(0.36)
		s.tween_property(bar_line, "modulate:a", 1.0, 0.02)
		s.tween_property(bar_line, "position:y", l.y + badge * 0.5, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		s.tween_property(bar_line, "modulate:a", 0.0, 0.12)
	burst(l, "sparkle", [Color("2ef6ff"), Color("ff2bd6"), Color.WHITE], 16, Vector2(160, 380), 200.0, 0.5, Vector2(0.3, 0.6), HIT)
	flash_at(HIT, 0.5, Color(0.8, 1.0, 1.0))
	say("SLICED!", l + Vector2(dir * badge * 0.55, -badge * 0.5), Color("2ef6ff"), HIT)
	react_split(HIT)


func act_tesla_coil() -> void:
	var coil := prop("tesla_coil", 150, w + Vector2(dir * badge * 0.55, -badge * 0.22))
	pop(coil, 0.0)
	var top := coil.position + Vector2(0, -42.0 * k)
	for i in 3:
		burst(top, "sparkle", [Color("9cf6ff"), Color.WHITE, AppTheme.PURPLE], 8, Vector2(60, 180), 0.0, 0.3, Vector2(0.2, 0.4), 0.06 + i * 0.12)
	for i in 4:
		bolt(top, l + Vector2(randf_range(-0.25, 0.25), randf_range(-0.25, 0.2)) * badge, 0.2 + i * 0.1, Color(0.6, 0.85, 1.0, 0.7))
	flash_at(HIT, 0.7, Color(0.85, 0.95, 1.0))
	shake_at(HIT, 1.0)
	say("KRZZT!", l + Vector2(0, -badge * 0.7), Color("9cf6ff"), HIT)
	react_burn(HIT, Color(0.4, 0.42, 0.56))


func act_dynamite() -> void:
	var plunger := prop("plunger", 104, w + Vector2(dir * badge * 0.2, badge * 0.42))
	pop(plunger, 0.0)
	var push := tw()
	push.tween_interval(0.12)
	push.tween_property(plunger, "scale", Vector2(1.12, 0.82), 0.06)
	push.tween_property(plunger, "scale", Vector2.ONE, 0.12)
	var sticks := prop("dynamite", 86, l + Vector2(-dir * badge * 0.5, badge * 0.38))
	pop(sticks, 0.04)
	var from := plunger.position + Vector2(dir * 44.0 * k, 26.0 * k)
	var to := sticks.position + Vector2(0, 34.0 * k)
	var fuse := line([from, to], Color("3a2a1a"), 6.0 * k)
	var spark := polygon(_star_points(16.0, 7.0, 6), AppTheme.YELLOW, from)
	spark.visible = false
	var run := func(u: float) -> void:
		var at_point := from.lerp(to, u)
		spark.position = at_point
		spark.rotation = u * 20.0
		fuse.points = PackedVector2Array([at_point, to])
	var t := tw()
	t.tween_interval(0.16)
	t.tween_callback(spark.show)
	t.tween_method(run, 0.0, 1.0, 0.32)
	t.tween_callback(spark.hide)
	t.tween_callback(fuse.hide)
	t.tween_callback(sticks.hide)
	for i in 6:
		burst(from.lerp(to, i / 5.0), "sparkle", [AppTheme.YELLOW, Color("ff7a12")], 5, Vector2(60, 160), 300.0, 0.3, Vector2(0.2, 0.35), 0.16 + i * 0.064)
	say("PSSST...", Vector2(from.lerp(to, 0.5).x, to.y + badge * 0.0) + Vector2(0, -badge * 0.3), Color("f2ece2"), 0.16, 0.25)
	boom(l + Vector2(-dir * badge * 0.3, badge * 0.25), HIT)
	say("KABOOM!", l + Vector2(0, -badge * 0.7), AppTheme.YELLOW, HIT)
	react_fly(HIT, Vector2(dir * badge * 0.6, -view.y), 2.5)


func act_stone_gaze() -> void:
	var shield := prop("bronze_shield", 130, w + Vector2(dir * badge * 0.5, -badge * 0.15))
	pop(shield, 0.0)
	burst(shield.position + Vector2(-dir * 12.0, -10.0) * k, "sparkle", [Color.WHITE, AppTheme.YELLOW], 10, Vector2(40, 140), 0.0, 0.35, Vector2(0.3, 0.6), 0.14)
	beam(shield.position, l, Color(1.0, 0.95, 0.72), 30.0, 0.18, 0.18)
	var grey := tw()
	grey.tween_interval(0.24)
	grey.tween_property(lose_badge, "modulate", Color(0.6, 0.58, 0.55), 0.18)
	crack_line(l + Vector2(-0.34, -0.3) * badge, l + Vector2(0.3, 0.32) * badge, 0.32, 0.1)
	crack_line(l + Vector2(0.3, -0.36) * badge, l + Vector2(-0.24, 0.3) * badge, 0.38, 0.1)
	_mark_acted()
	var crumble := tw()
	crumble.tween_interval(HIT)
	crumble.tween_property(loser, "modulate:a", 0.0, 0.06)
	burst(l, "square", [Color("bdb8ae"), Color("a39e94"), Color("6a665e")], 34, Vector2(120, 380), 1100.0, 0.8, Vector2(0.3, 0.6), HIT)
	burst(l + Vector2(0, badge * 0.3), "puff", [Color(0.85, 0.82, 0.76), Color(0.7, 0.68, 0.64)], 12, Vector2(60, 200), -80.0, 0.7, Vector2(0.8, 1.4), HIT + 0.04)
	shake_at(HIT, 0.9)
	say("CRUMBLE!", l + Vector2(0, -badge * 0.7), Color("e8e4dc"), HIT)


func act_bakunawa() -> void:
	var water_y := l.y + badge * 0.6
	var water := ellipse(Vector2(l.x + dir * badge * 0.4, water_y), Vector2(badge * 1.05, badge * 0.22), Color("2a63d8"), 0.0)
	water.scale = Vector2.ZERO
	tw().tween_property(water, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var outline := Line2D.new()
	var body := Line2D.new()
	var taper := Curve.new()
	taper.add_point(Vector2(0, 1))
	taper.add_point(Vector2(1, 0.35))
	for l2: Line2D in [outline, body]:
		l2.width = (60.0 if l2 == outline else 48.0) * k
		l2.default_color = AppTheme.INK if l2 == outline else Color("3d6bb8")
		l2.width_curve = taper
		l2.joint_mode = Line2D.LINE_JOINT_ROUND
		l2.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l2.end_cap_mode = Line2D.LINE_CAP_ROUND
		stage.add_child(l2)
	var belly := Line2D.new()
	belly.width = 14.0 * k
	belly.default_color = Color("8fd0ff")
	belly.width_curve = taper
	belly.joint_mode = Line2D.LINE_JOINT_ROUND
	stage.add_child(belly)
	var head := prop("serpent_head", 175, Vector2(-500, -500))
	head.visible = false
	tw().tween_method(_serpent_step.bind(head, body, outline, belly, water_y), 0.0, 0.85, 0.85)
	burst(Vector2(l.x + dir * badge * 0.9, water_y), "dot", [Color.WHITE, Color("9fe3ff")], 18, Vector2(160, 380), 900.0, 0.6, Vector2(0.3, 0.6), 0.03)
	burst(Vector2(l.x, water_y), "dot", [Color.WHITE, Color("9fe3ff")], 24, Vector2(200, 460), 900.0, 0.7, Vector2(0.3, 0.7), HIT + 0.04)
	shake_at(HIT, 1.0)
	say("GULP!", l + Vector2(-dir * badge * 0.55, -badge * 0.6), Color("8fd0ff"), HIT)
	react_sink(HIT + 0.02, badge * 1.3)
	at(0.95, _shrink_away.bind(water))


## The sea serpent at clip time `u`: its head arcs up out of the water behind the loser and dives
## onto it; the body follows the head's path.
func _serpent_step(u: float, head: Node2D, body: Line2D, outline: Line2D, belly: Line2D, water_y: float) -> void:
	var lead := -0.3 + u * 6.6
	var pts := PackedVector2Array()
	for i in 16:
		var a := lead - 0.1 - i * 0.1
		if a < 0.0 or a > PI:
			continue
		pts.append(_serpent_at(a, water_y))
	body.points = pts
	outline.points = pts
	belly.points = pts
	head.visible = lead >= -0.05 and lead <= PI + 0.1
	if head.visible:
		var p := _serpent_at(lead, water_y)
		var ahead := _serpent_at(lead + 0.05, water_y)
		head.position = p
		var heading := (ahead - p).angle()
		head.rotation = heading if dir > 0.0 else heading - PI


func _serpent_at(a: float, water_y: float) -> Vector2:
	return Vector2(l.x + dir * badge * (0.42 + 0.52 * cos(a)), water_y - badge * 1.45 * sin(a))


func act_rainbow_beam() -> void:
	var span := absf(l.x - w.x)
	var size := span / 0.72
	var base_y := l.y + badge * 0.32
	var bow := prop("rainbow", size, Vector2((w.x + l.x) * 0.5, base_y - size * 0.4))
	stage.move_child(bow, mini(winner.get_index(), loser.get_index()))  # Arches behind both badges.
	bow.scale = Vector2(1.0, 0.0)
	var t := tw()
	t.tween_property(bow, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.62)
	t.tween_property(bow, "modulate:a", 0.0, 0.2)
	var star := polygon(_star_points(24.0, 11.0, 5), AppTheme.YELLOW, w)
	var core := Polygon2D.new()
	var inner := PackedVector2Array()
	for pt: Vector2 in _star_points(14.0, 6.0, 5):
		inner.append(pt * k)
	core.polygon = inner
	core.color = Color.WHITE
	star.add_child(core)
	star.visible = false
	var center := Vector2((w.x + l.x) * 0.5, base_y)
	var radius := size * 0.345
	var glide := func(v: float) -> void:
		var a := lerpf(PI, 0.0, v) if dir > 0.0 else lerpf(0.0, PI, v)
		star.position = center + Vector2(cos(a) * radius, -sin(a) * radius * 1.0)
		star.rotation = v * 8.0
	var s := tw()
	s.tween_interval(0.16)
	s.tween_callback(star.show)
	s.tween_method(glide, 0.0, 1.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	s.tween_callback(star.hide)
	burst(l, "star", [AppTheme.PINK, AppTheme.YELLOW, AppTheme.MINT, AppTheme.BLUE, AppTheme.PURPLE], 26, Vector2(160, 420), 200.0, 0.8, Vector2(0.3, 0.6), HIT)
	burst(l, "sparkle", [Color.WHITE, AppTheme.YELLOW], 12, Vector2(80, 240), 0.0, 0.5, Vector2(0.3, 0.5), HIT)
	say("TWINKLE!", l + Vector2(0, -badge * 0.72), AppTheme.PINK, HIT)
	react_spiral(HIT, l + Vector2(0, -badge * 0.1))


func act_speaker_blast() -> void:
	var spk := prop("speaker", 150, w + Vector2(dir * badge * 0.62, badge * 0.04))
	pop(spk, 0.0)
	var t := tw()
	t.tween_interval(0.1)
	for i in 3:
		t.tween_property(spk, "scale", Vector2.ONE * 1.16, 0.04)
		t.tween_property(spk, "scale", Vector2.ONE, 0.09)
	ripples(spk.position, l, 0.1, AppTheme.PINK)
	ripples(spk.position, l, 0.15, AppTheme.BLUE)
	burst(spk.position, "note", [AppTheme.PINK, AppTheme.BLUE, AppTheme.YELLOW], 10, Vector2(80, 200), -200.0, 0.8, Vector2(0.3, 0.5), 0.12)
	ring(l, HIT, AppTheme.PINK)
	flash_at(HIT, 0.5, Color(1.0, 0.85, 0.95))
	shake_at(HIT, 1.2)
	say("BASS DROP!", l + Vector2(0, -badge * 0.72), AppTheme.PINK, HIT)
	react_fly(HIT, Vector2(dir * view.x * 0.7, -badge * 0.4), 1.5)


func act_gold_rush() -> void:
	for i in 3:
		burst(Vector2(l.x + (i - 1) * badge * 0.3, -30.0), "coin", [AppTheme.GOLD, AppTheme.YELLOW, Color("fff1b0")], 14, Vector2(0, 80), 1500.0, 0.75, Vector2(0.35, 0.6), 0.04 + i * 0.1)
	var pile := prop("coin_pile", 240, Vector2(l.x, view.y + badge))
	var t := tw()
	t.tween_interval(0.14)
	t.tween_property(pile, "position:y", l.y + badge * 0.42, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.3)
	t.tween_property(pile, "modulate:a", 0.0, 0.2)
	burst(l + Vector2(0, -badge * 0.1), "sparkle", [Color.WHITE, AppTheme.YELLOW], 18, Vector2(80, 260), 0.0, 0.6, Vector2(0.3, 0.6), HIT)
	burst(l, "coin", [AppTheme.GOLD, AppTheme.YELLOW], 12, Vector2(200, 420), 900.0, 0.7, Vector2(0.35, 0.55), HIT)
	ring(l, HIT, AppTheme.GOLD)
	say("JACKPOT!", l + Vector2(0, -badge * 0.75), AppTheme.YELLOW, HIT)
	react_sink(HIT - 0.02, badge * 0.9)


func act_cotton_candy() -> void:
	var cloud := prop("cotton_cloud", 220, l + Vector2(0, badge * 0.42))
	pop(cloud, 0.04)
	var t := tw()
	t.tween_interval(0.24)
	t.tween_property(cloud, "scale", Vector2(1.12, 0.92), 0.08)
	t.tween_property(cloud, "scale", Vector2.ONE, 0.08)
	t.tween_property(cloud, "position:y", l.y - badge * 0.5, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(cloud.hide)
	say("FLOOF!", l + Vector2(dir * badge * 0.6, -badge * 0.5), AppTheme.PINK, 0.38)
	react_rise(0.42, cloud)
	burst(l + Vector2(0, -badge * 0.5), "square", [AppTheme.PINK, Color("8fd8ff"), AppTheme.YELLOW, AppTheme.MINT], 30, Vector2(160, 420), 600.0, 0.8, Vector2(0.25, 0.45), 0.95)
	say("POP!", l + Vector2(0, -badge * 0.95), AppTheme.PINK, 0.95, 0.2)


func act_fan_gust() -> void:
	var fan := prop("paper_fan", 140, w + Vector2(dir * badge * 0.42, -badge * 0.3))
	pop(fan, 0.0)
	var t := tw()
	t.tween_interval(0.06)
	for i in 2:
		t.tween_property(fan, "rotation", deg_to_rad(-28.0 * dir), 0.08)
		t.tween_property(fan, "rotation", deg_to_rad(18.0 * dir), 0.08)
	t.tween_property(fan, "rotation", 0.0, 0.08)
	var mouth := fan.position + Vector2(dir * badge * 0.25, badge * 0.1)
	for i in 4:
		at(0.2 + i * 0.05, _streak.bind(mouth + Vector2(0, (i - 1.5) * 18.0 * k), l + Vector2(dir * badge * 0.6, (i - 1.5) * 26.0 * k), Color.WHITE))
	var petals := CPUParticles2D.new()
	petals.texture = FxTextures.texture("petal")
	petals.amount = 26
	petals.lifetime = 0.5
	petals.emitting = false
	petals.direction = Vector2(dir, 0.1)
	petals.spread = 18.0
	petals.gravity = Vector2(0, 120.0 * k)
	petals.initial_velocity_min = 700.0 * k
	petals.initial_velocity_max = 950.0 * k
	petals.angular_velocity_min = -400.0
	petals.angular_velocity_max = 400.0
	petals.scale_amount_min = 0.35 * k
	petals.scale_amount_max = 0.6 * k
	petals.color_ramp = FxTextures.gradient([Color("ffe3ee"), Color("ffb3d1"), Color("ff8fb8")])
	petals.position = mouth
	stage.add_child(petals)
	at(0.16, _set_emitting.bind(petals, true))
	at(0.52, _set_emitting.bind(petals, false))
	say("WHOOSH!", l + Vector2(0, -badge * 0.7), Color("ff8fb8"), HIT)
	react_fly(HIT, Vector2(dir * view.x * 0.7, -badge * 0.7), 2.0)


func act_whirlpool() -> void:
	var center := l + Vector2(0, badge * 0.52)
	var pool := prop("whirlpool", 280, center)
	pool.scale = Vector2.ZERO
	var t := tw()
	t.tween_property(pool, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.6)
	t.tween_property(pool, "scale", Vector2.ZERO, 0.18)
	for i in 5:
		var foam := line(_circle_points(badge * 0.62, 28), Color(1, 1, 1, 0.8), 4.0 * k)
		foam.position = center
		foam.scale = Vector2(1.0, 0.45)
		foam.modulate.a = 0.0
		var f := tw()
		f.tween_interval(0.12 + i * 0.12)
		f.tween_property(foam, "modulate:a", 1.0, 0.03)
		f.tween_property(foam, "scale", Vector2(0.08, 0.04), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		f.tween_property(foam, "modulate:a", 0.0, 0.04)
	var spin := tw()
	spin.tween_interval(0.25)
	spin.tween_property(lose_badge, "rotation", TAU * 2.0 * dir, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	burst(center, "bubble", [Color.WHITE, Color("9fe3ff")], 16, Vector2(80, 220), -300.0, 0.8, Vector2(0.3, 0.6), HIT + 0.15)
	say("GLUG GLUG!", l + Vector2(0, -badge * 0.72), Color("8fd0ff"), HIT)
	react_sink(HIT, badge * 1.4)


func act_magnifier() -> void:
	var lens := Vector2(l.x - dir * badge * 0.15, l.y - badge * 0.95)
	lens.y = maxf(lens.y, badge * 0.35)
	var glass := prop("magnifier", 150, Vector2(lens.x, -100.0))
	var t := tw()
	t.tween_property(glass, "position:y", lens.y, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.55)
	t.tween_property(glass, "position:y", -120.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var glass_center := lens + Vector2(-dir * 15.0 * k, -15.0 * k)
	var spot := l + Vector2(0, -badge * 0.1)
	var cone := polygon([Vector2(-34, 0), Vector2(34, 0), Vector2(0, 1)], Color(1.0, 0.92, 0.5, 0.0), glass_center)
	var reach := (spot - glass_center).length() / k
	cone.polygon = PackedVector2Array([Vector2(-34, 0) * k, Vector2(34, 0) * k, Vector2(0, reach) * k])
	cone.rotation = (spot - glass_center).angle() - PI / 2.0
	var c := tw()
	c.tween_interval(0.22)
	c.tween_property(cone, "color:a", 0.45, 0.06)
	c.tween_interval(0.26)
	c.tween_property(cone, "color:a", 0.0, 0.12)
	var hot := ellipse(spot, Vector2(14.0, 10.0) * k, Color(1.0, 0.95, 0.6), 0.24)
	tw().tween_property(hot, "scale", Vector2.ONE * 0.4, 0.26).set_delay(0.24)
	at(0.6, hot.queue_free)
	burst(spot, "puff", [Color(0.55, 0.52, 0.56), Color(0.4, 0.38, 0.42)], 10, Vector2(40, 120), -300.0, 0.8, Vector2(0.4, 0.8), 0.3)
	fireball(spot, HIT, [AppTheme.YELLOW, Color("ff7a12"), AppTheme.RED])
	say("SIZZLE!", l + Vector2(dir * badge * 0.55, -badge * 0.5), Color("ff7a12"), HIT)
	react_burn(HIT)


func act_coffin_snap() -> void:
	var spot := l + Vector2(dir * badge * 0.12, -badge * 0.06)
	var coffin := prop("coffin", 240, Vector2(spot.x, view.y + badge))
	stage.move_child(coffin, loser.get_index())
	var lid := prop("coffin_lid", 240, Vector2(spot.x, view.y + badge))
	stage.move_child(lid, loser.get_index())
	var hinge := dir * 240.0 * k * 0.3
	(lid.get_child(0) as Sprite2D).position = Vector2(-hinge, 0)
	var rise := tw()
	rise.tween_property(coffin, "position:y", spot.y, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.parallel().tween_property(lid, "position", Vector2(spot.x + hinge, spot.y), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_interval(0.72)
	rise.tween_property(coffin, "position:y", view.y + badge * 1.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	rise.parallel().tween_property(lid, "position:y", view.y + badge * 1.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var t := tw()
	t.tween_interval(0.22)
	for i in 2:
		t.tween_property(lid, "rotation", deg_to_rad(4.0 * dir), 0.04)
		t.tween_property(lid, "rotation", 0.0, 0.04)
	t.tween_property(lid, "scale:x", 0.12, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.3)
	t.tween_property(lid, "scale:x", 1.0, 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	burst(spot, "bat", [AppTheme.INK, Color("4a3a6a")], 8, Vector2(200, 400), -200.0, 0.8, Vector2(0.35, 0.6), 0.4)
	burst(spot, "puff", [Color(0.55, 0.4, 0.85, 0.7), Color(0.3, 0.22, 0.5, 0.5)], 10, Vector2(40, 140), -100.0, 0.8, Vector2(0.8, 1.3), 0.4)
	say("CREAK...", l + Vector2(-dir * badge * 0.6, -badge * 0.7), Color("c9b8ff"), 0.2, 0.25)
	react_spiral(HIT - 0.04, spot)
	shake_at(0.76, 1.0)
	say("SLAM!", l + Vector2(0, -badge * 0.75), Color("c9b8ff"), 0.76, 0.3)


func act_jack_in_box() -> void:
	var spot := l + Vector2(dir * badge * 0.66, badge * 0.25)
	spot.x = clampf(spot.x, badge * 0.35, view.x - badge * 0.35)
	var jack := prop("jack", 140, spot)
	var sprite := jack.get_child(0) as Sprite2D
	sprite.position = Vector2(0, -60.0 * k)
	jack.position = spot + Vector2(0, -14.0 * k)
	jack.scale = Vector2(1.0, 0.0)
	jack.visible = false
	var box := prop("jack_box", 112, spot)
	pop(box, 0.0)
	var wind := tw()
	wind.tween_interval(0.1)
	for i in 3:
		wind.tween_property(box, "rotation", deg_to_rad(5.0), 0.04)
		wind.tween_property(box, "rotation", deg_to_rad(-5.0), 0.04)
	wind.tween_property(box, "rotation", 0.0, 0.04)
	var t := tw()
	t.tween_interval(0.38)
	t.tween_callback(jack.show)
	t.tween_property(jack, "scale", Vector2.ONE * 1.15, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(jack, "rotation", deg_to_rad(-62.0 * dir), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(jack, "rotation", deg_to_rad(18.0 * dir), 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_property(jack, "rotation", 0.0, 0.15)
	t.tween_property(jack, "scale", Vector2(1.0, 0.0), 0.1)
	say("BOING!", spot + Vector2(dir * badge * 0.1, -badge * 0.9), AppTheme.BLUE, 0.4, 0.2)
	impact_star(l + Vector2(0, -badge * 0.35), HIT)
	say("BONK!", l + Vector2(-dir * badge * 0.6, -badge * 0.62), AppTheme.YELLOW, HIT)
	react_squash(HIT)


func act_witch_hex() -> void:
	var hat := prop("witch_hat", 120, w + Vector2(0, -badge * 0.62))
	pop(hat, 0.0)
	shoot("spell_orb", hat.position + Vector2(dir * 34.0, 12.0) * k, l, 78, 0.16, 0.3, -70.0, "sparkle")
	_mark_acted()
	var vanish := tw()
	vanish.tween_interval(HIT)
	vanish.tween_property(loser, "modulate:a", 0.0, 0.06)
	burst(l, "puff", [Color(0.5, 1.0, 0.36, 0.85), Color(0.25, 0.75, 0.2, 0.6)], 16, Vector2(80, 260), -100.0, 0.7, Vector2(0.8, 1.4), HIT)
	burst(l, "star", [AppTheme.PURPLE, AppTheme.MINT, Color.WHITE], 14, Vector2(160, 360), 100.0, 0.6, Vector2(0.25, 0.5), HIT)
	var frog := prop("frog", 118, l + Vector2(0, badge * 0.18))
	frog.scale = Vector2.ZERO
	var t := tw()
	t.tween_interval(HIT + 0.04)
	t.tween_property(frog, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.1)
	t.tween_property(frog, "scale", Vector2(1.18, 0.86), 0.06)
	t.tween_property(frog, "scale", Vector2.ONE, 0.08)
	var from := frog.position
	for i in 2:
		var a := from + Vector2(dir * badge * 0.45 * i, 0)
		var b := from + Vector2(dir * badge * 0.45 * (i + 1), 0)
		t.tween_method(_arc_step.bind(frog, a, b, -badge * 0.5, false), 0.0, 1.0, 0.16)
	t.tween_property(frog, "modulate:a", 0.0, 0.12)
	say("RIBBIT!", l + Vector2(0, -badge * 0.68), AppTheme.MINT, HIT + 0.2)


func act_lump_of_coal() -> void:
	var shadow := ellipse(l + Vector2(0, badge * 0.55), Vector2(badge * 0.15, badge * 0.05), Color(0, 0, 0, 0.35), 0.0)
	tw().tween_property(shadow, "scale", Vector2(3.0, 3.0), 0.42)
	drop("coal", l + Vector2(0, -badge * 0.08), 150, 0.12, 0.33, view.y * 0.8)
	burst(l + Vector2(0, badge * 0.2), "puff", [Color(0.3, 0.29, 0.33), Color(0.18, 0.17, 0.2)], 16, Vector2(100, 300), -60.0, 0.7, Vector2(0.8, 1.4), 0.45)
	burst(l, "dot", [Color("2a2830"), Color("4a4850")], 18, Vector2(160, 400), 900.0, 0.6, Vector2(0.25, 0.45), 0.45)
	shake_at(0.45, 1.0)
	say("NAUGHTY!", l + Vector2(0, -badge * 0.75), AppTheme.RED, 0.45)
	react_squash(0.45)
	at(0.95, _shrink_away.bind(shadow))


func act_party_horn() -> void:
	var mouth := w + Vector2(dir * badge * 0.42, -badge * 0.05)
	var horn := prop("party_horn", 100, mouth)
	var sprite := horn.get_child(0) as Sprite2D
	sprite.position = Vector2(dir * 40.0 * k, 0)
	var reach := maxf(absf(l.x - mouth.x) - badge * 0.32, badge * 0.3) / (90.0 * k)
	horn.scale = Vector2(0.15, 1.0)
	horn.modulate.a = 0.0
	var t := tw()
	t.tween_property(horn, "modulate:a", 1.0, 0.06)
	t.tween_interval(0.28)
	t.tween_property(horn, "scale", Vector2(reach, 1.0), 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.26)
	t.tween_property(horn, "scale", Vector2(0.15, 1.0), 0.12)
	t.tween_property(horn, "modulate:a", 0.0, 0.08)
	say("TOOOT!", l + Vector2(0, -badge * 0.72), AppTheme.PINK, HIT)
	burst(l + Vector2(-dir * badge * 0.3, 0), "square", [AppTheme.PINK, AppTheme.YELLOW, AppTheme.BLUE, AppTheme.MINT], 30, Vector2(200, 480), 700.0, 0.8, Vector2(0.25, 0.45), HIT)
	react_fly(HIT, Vector2(dir * view.x * 0.7, -badge * 0.5), 1.5)


func act_heartbreaker() -> void:
	var spot := l + Vector2(0, -badge * 0.1)
	var halves: Array[Node2D] = []
	for name: String in ["heart_left", "heart_right"]:
		var half := prop(name, 190, spot + Vector2(0, -badge * 0.9))
		half.modulate.a = 0.0
		halves.append(half)
	for i in 2:
		var half := halves[i]
		var side := -1.0 if i == 0 else 1.0
		var t := tw()
		t.tween_property(half, "modulate:a", 1.0, 0.06)
		t.parallel().tween_property(half, "position", spot, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for b in 2:
			t.tween_property(half, "scale", Vector2.ONE * 1.12, 0.05)
			t.tween_property(half, "scale", Vector2.ONE, 0.08)
		t.tween_interval(HIT - 0.18 - 0.26)
		t.tween_property(half, "position", spot + Vector2(side * badge * 0.4, badge * 0.5), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(half, "rotation", side * 0.7, 0.36)
		t.parallel().tween_property(half, "modulate:a", 0.0, 0.36)
	burst(spot, "heart", [AppTheme.PINK, Color("ff9ec4"), Color.WHITE], 16, Vector2(120, 320), 200.0, 0.8, Vector2(0.3, 0.6), HIT)
	shake_at(HIT, 0.8)
	say("HEARTBREAK!", l + Vector2(0, -badge * 0.8), AppTheme.PINK, HIT)
	react_split(HIT + 0.02)


func act_water_blaster() -> void:
	var gun := prop("water_blaster", 130, w + Vector2(dir * badge * 0.5, -badge * 0.06))
	pop(gun, 0.0)
	var stream := CPUParticles2D.new()
	stream.texture = FxSprites.texture("drop")
	stream.amount = 40
	stream.lifetime = 0.35
	stream.emitting = false
	stream.direction = Vector2(dir, 0.08)
	stream.spread = 3.0
	stream.gravity = Vector2(0, 260.0 * k)
	stream.initial_velocity_min = 950.0 * k
	stream.initial_velocity_max = 1050.0 * k
	stream.angle_min = -90.0 * dir
	stream.angle_max = -90.0 * dir
	stream.scale_amount_min = 0.12 * k
	stream.scale_amount_max = 0.18 * k
	stream.color_ramp = FxTextures.gradient([Color("dff3ff"), Color("6fd0ff"), Color("2f9ff0")], false)
	stream.position = gun.position + Vector2(dir * 62.0 * k, -8.0 * k)
	stage.add_child(stream)
	at(0.12, _set_emitting.bind(stream, true))
	at(0.55, _set_emitting.bind(stream, false))
	burst(l + Vector2(-dir * badge * 0.3, 0), "dot", [Color.WHITE, Color("bfe8ff"), Color("2f9ff0")], 24, Vector2(160, 420), 900.0, 0.6, Vector2(0.25, 0.5), HIT - 0.1)
	say("SPLOOSH!", l + Vector2(0, -badge * 0.72), Color("6fd0ff"), HIT)
	react_fly(HIT, Vector2(dir * view.x * 0.65, -badge * 0.35), 1.2)


func act_turkey_peck() -> void:
	var spot := l + Vector2(-dir * badge * 0.68, badge * 0.16)
	var turkey := prop("turkey", 150, spot)
	var sprite := turkey.get_child(0) as Sprite2D
	sprite.position = Vector2(0, -40.0 * k)
	turkey.position = spot + Vector2(0, 40.0 * k)
	var full := turkey.scale
	turkey.scale = Vector2.ZERO
	var t := tw()
	t.tween_property(turkey, "scale", full, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 3:
		var big := i == 2
		t.tween_property(turkey, "rotation", deg_to_rad((-14.0 if big else -8.0) * dir), 0.04)
		t.tween_property(turkey, "rotation", deg_to_rad((32.0 if big else 22.0) * dir), 0.04).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		t.tween_property(turkey, "rotation", 0.0, 0.04)
	t.tween_interval(0.3)
	t.tween_property(turkey, "modulate:a", 0.0, 0.15)
	say("GOBBLE!", spot + Vector2(0, -badge * 0.95), Color("ff8a1f"), 0.12, 0.25)
	impact_star(l + Vector2(-dir * badge * 0.32, -badge * 0.05), HIT)
	burst(l + Vector2(-dir * badge * 0.3, 0), "leaf", [Color("c8341c"), Color("ff8a1f"), Color("ffcf3f")], 10, Vector2(80, 220), 300.0, 0.8, Vector2(0.3, 0.5), HIT)
	say("PECK!", l + Vector2(dir * badge * 0.3, -badge * 0.72), AppTheme.YELLOW, HIT)
	react_fly(HIT, Vector2(dir * view.x * 0.6, -badge * 0.8), 1.5)


func act_classic_fallback() -> void:
	impact_star(l, HIT)
	react_knock(HIT)


# --- Building blocks ----------------------------------------------------------------------------

func tw() -> Tween:
	return ci.clip_tween()


## Runs `callable` `seconds` into the act (skipped clips never run it).
func at(seconds: float, callable: Callable) -> void:
	var t := tw()
	if seconds > 0.0:
		t.tween_interval(seconds)
	t.tween_callback(callable)


## A prop, mirrored to face the loser, centred on `pos`. The returned holder has scale 1 (the
## sprite inside is rasterised at screen resolution), so acts can tween scale freely.
func prop(name: String, size: float, pos: Vector2) -> Node2D:
	var px := maxi(8, int(round(size * k * _dpr)))
	var holder := Node2D.new()
	holder.position = pos
	var s := Sprite2D.new()
	s.texture = ClipProps.texture(name, px)
	s.scale = Vector2.ONE * (size * k / px)
	s.flip_h = dir < 0.0
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(s)
	stage.add_child(holder)
	return holder


func pop(node: Node2D, delay: float) -> void:
	var full := node.scale
	node.scale = Vector2.ZERO
	var t := tw()
	if delay > 0.0:
		t.tween_interval(delay)
	t.tween_property(node, "scale", full, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func recoil(node: Node2D, at_time: float) -> void:
	var t := tw()
	t.tween_interval(at_time)
	t.tween_property(node, "position:x", node.position.x - dir * 18 * k, 0.05)
	t.tween_property(node, "position:x", node.position.x, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Launches a prop from `from` to `to` (an arc when `arc` is set; negative arcs go up).
func shoot(name: String, from: Vector2, to: Vector2, size: float, start: float, travel: float, arc := 0.0, trail := "") -> void:
	var p := prop(name, size, from)
	p.modulate.a = 0.0
	var t := tw()
	if start > 0.0:
		t.tween_interval(start)
	t.tween_property(p, "modulate:a", 1.0, 0.03)
	t.tween_method(_arc_step.bind(p, from, to, arc * k, true), 0.0, 1.0, travel)
	t.tween_callback(p.queue_free)
	if trail != "":
		puffs_along(p, start, travel, trail)


## Something falling from above onto `onto` (its bottom lands on the loser).
func drop(name: String, onto: Vector2, size: float, start: float, fall: float, height: float) -> void:
	var p := prop(name, size, onto + Vector2(0, -height))
	p.modulate.a = 0.0
	var t := tw()
	t.tween_interval(start)
	t.tween_property(p, "modulate:a", 1.0, 0.02)
	t.tween_property(p, "position:y", onto.y, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(p, "scale", Vector2(p.scale.x * 1.15, p.scale.y * 0.85), 0.05)
	t.tween_property(p, "scale", p.scale, 0.1)
	t.tween_interval(0.25)
	t.tween_property(p, "modulate:a", 0.0, 0.15)


## A straight or wavy beam from `from` to `to`, growing in, holding, then fading.
func beam(from: Vector2, to: Vector2, color: Color, width: float, start: float, hold: float, wavy := false) -> void:
	var outer := line([from, from], color, width * k)
	var inner := line([from, from], Color.WHITE, width * 0.4 * k)
	outer.modulate.a = 0.0
	inner.modulate.a = 0.0
	var t := tw()
	t.tween_interval(start)
	t.tween_property(outer, "modulate:a", 1.0, 0.03)
	t.parallel().tween_property(inner, "modulate:a", 1.0, 0.03)
	t.tween_method(_beam_step.bind(outer, inner, from, to, wavy), 0.0, 1.0, 0.1)
	t.tween_interval(hold)
	t.tween_property(outer, "modulate:a", 0.0, 0.12)
	t.parallel().tween_property(inner, "modulate:a", 0.0, 0.12)


## A jagged lightning bolt that flickers twice.
func bolt(from: Vector2, to: Vector2, start: float, glow_color := Color(1, 1, 0.6, 0.6)) -> void:
	var points: Array[Vector2] = []
	var steps := 7
	var normal := (to - from).orthogonal().normalized()
	for i in steps + 1:
		var p := from.lerp(to, float(i) / steps)
		if i != 0 and i != steps:
			p += normal * randf_range(-34, 34) * k
		points.append(p)
	var edge := line(points, Color(AppTheme.INK, 0.8), 13.0 * k)
	var glow := line(points, glow_color, 18.0 * k)
	var core := line(points, Color.WHITE, 6.0 * k)
	for l2: Line2D in [edge, glow, core]:
		l2.visible = false
		var t := tw()
		t.tween_interval(start)
		t.tween_callback(l2.set_visible.bind(true))
		t.tween_interval(0.05)
		t.tween_callback(l2.set_visible.bind(false))
		t.tween_interval(0.04)
		t.tween_callback(l2.set_visible.bind(true))
		t.tween_interval(0.12)
		t.tween_callback(l2.queue_free)


## A one-shot particle burst at `pos`.
func burst(pos: Vector2, shape: String, colors: Array, amount: int, speed: Vector2, gravity: float, life: float,
		size: Vector2, start: float) -> void:
	var p := CPUParticles2D.new()
	p.texture = FxTextures.texture(shape)
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = life
	p.spread = 180.0
	p.direction = Vector2(0, -1)
	p.gravity = Vector2(0, gravity * k)
	p.initial_velocity_min = absf(speed.x) * k
	p.initial_velocity_max = absf(speed.y) * k
	if speed.x < 0.0:  # Negative speeds pull inward (black hole): start out on a ring.
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
		p.emission_sphere_radius = badge * 0.8
		p.radial_accel_min = -900.0 * k
		p.radial_accel_max = -1300.0 * k
		p.initial_velocity_min = 0.0
		p.initial_velocity_max = 40.0
	p.angular_velocity_min = -240.0
	p.angular_velocity_max = 240.0
	p.scale_amount_min = size.x * k
	p.scale_amount_max = size.y * k
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	var palette := Gradient.new()
	palette.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / colors.size())
		cols.append(colors[i])
	palette.offsets = offsets
	palette.colors = cols
	p.color_initial_ramp = palette
	p.position = pos
	stage.add_child(p)
	at(start, p.restart)


## Smoke puffs (or flames) following a moving prop.
func puffs_along(node: Node2D, start: float, travel: float, shape := "puff") -> void:
	var trail := CPUParticles2D.new()
	trail.texture = FxTextures.texture("dot" if shape == "flame" else shape)  # Upright flames read as carets in a trail.
	trail.amount = 16
	trail.lifetime = 0.4
	trail.emitting = false
	trail.local_coords = false
	trail.gravity = Vector2(0, -40)
	trail.initial_velocity_min = 10.0
	trail.initial_velocity_max = 40.0
	trail.spread = 180.0
	trail.scale_amount_min = (0.35 if shape == "puff" else 0.5) * k
	trail.scale_amount_max = (0.7 if shape == "puff" else 0.9) * k
	trail.color_ramp = FxTextures.gradient([Color(1, 1, 1, 0.8), Color(0.8, 0.8, 0.85, 0.0)] if shape == "puff" else [AppTheme.YELLOW, Color("ff7a12")])
	node.add_child(trail)
	at(start, _set_emitting.bind(trail, true))
	at(start + travel, _set_emitting.bind(trail, false))


## The standard explosion: flash, shake, a fiery burst, smoke and a shock ring.
func boom(pos: Vector2, start: float, colors: Array = []) -> void:
	var fire: Array = colors if not colors.is_empty() else [AppTheme.YELLOW, Color("ff7a12"), AppTheme.RED]
	flash_at(start, 0.85)
	shake_at(start, 1.0)
	fireball(pos, start, fire)
	burst(pos, "puff", fire, 22, Vector2(180, 460), -60.0, 0.5, Vector2(0.9, 1.7), start)
	burst(pos, "sparkle", [AppTheme.YELLOW, Color.WHITE], 14, Vector2(300, 620), 400.0, 0.5, Vector2(0.3, 0.6), start)
	burst(pos, "puff", [Color(0.85, 0.85, 0.9), Color(0.6, 0.6, 0.65)], 12, Vector2(80, 220), -120.0, 0.9, Vector2(0.9, 1.5), start + 0.08)
	ring(pos, start, fire[0])


## A round fiery blast that swells and fades (the heart of every explosion).
func fireball(pos: Vector2, start: float, colors: Array) -> void:
	var glow := Sprite2D.new()
	glow.texture = FxTextures.texture("puff")
	glow.position = pos
	glow.modulate = Color(colors[0], 0.0)
	glow.scale = Vector2.ONE * 0.6 * k
	stage.add_child(glow)
	var core := Sprite2D.new()
	core.texture = FxTextures.texture("puff")
	core.position = pos
	core.modulate = Color(Color.WHITE, 0.0)
	core.scale = Vector2.ONE * 0.3 * k
	stage.add_child(core)
	var t := tw()
	t.tween_interval(start)
	t.tween_property(glow, "modulate:a", 1.0, 0.02)
	t.parallel().tween_property(core, "modulate:a", 1.0, 0.02)
	t.tween_property(glow, "scale", Vector2.ONE * 4.6 * k, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(core, "scale", Vector2.ONE * 2.4 * k, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(glow, "modulate", Color(colors[colors.size() - 1], 0.0), 0.3)
	t.parallel().tween_property(core, "modulate:a", 0.0, 0.15)


func impact_small(pos: Vector2, start: float) -> void:
	burst(pos, "puff", [AppTheme.YELLOW, Color("ff7a12")], 10, Vector2(120, 300), 0.0, 0.35, Vector2(0.5, 1.0), start)
	shake_at(start, 0.4)


## A cartoon impact star (for punches and bonks).
func impact_star(pos: Vector2, start: float) -> void:
	var star := polygon(_star_points(80.0, 42.0, 8), AppTheme.INK, pos)
	var face := Polygon2D.new()
	var inner := PackedVector2Array()
	for pt: Vector2 in _star_points(68.0, 33.0, 8):
		inner.append(pt * k)
	face.polygon = inner
	face.color = Color.WHITE
	var core := Polygon2D.new()
	core.polygon = inner
	core.color = AppTheme.YELLOW
	core.scale = Vector2.ONE * 0.86
	star.add_child(face)
	star.add_child(core)
	star.scale = Vector2.ZERO
	var t := tw()
	t.tween_interval(start)
	t.tween_property(star, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.12)
	t.tween_property(star, "modulate:a", 0.0, 0.15)
	flash_at(start, 0.6)
	shake_at(start, 0.9)
	burst(pos, "star", [AppTheme.YELLOW, Color.WHITE], 12, Vector2(160, 380), 200.0, 0.5, Vector2(0.25, 0.5), start)


## An expanding shock ring.
func ring(pos: Vector2, start: float, color: Color) -> void:
	var r := Sprite2D.new()
	r.texture = FxTextures.texture("glow_ring")
	r.modulate = Color(color, 0.0)
	r.position = pos
	r.scale = Vector2.ONE * 0.5 * k
	stage.add_child(r)
	var t := tw()
	t.tween_interval(start)
	t.tween_property(r, "modulate:a", 0.9, 0.02)
	t.tween_property(r, "scale", Vector2.ONE * 6.0 * k, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(r, "modulate:a", 0.0, 0.35)


## A comic word ("KA-BOOM!") popping in with a wobble.
func say(text: String, pos: Vector2, color: Color, start: float, hold := 0.55) -> void:
	var size := int(round((40.0 if text.length() < 9 else 30.0) * k))
	var word := AppTheme.label(text, "TitleLabel", maxi(14, size))
	word.add_theme_color_override("font_color", color)
	word.add_theme_constant_override("outline_size", maxi(4, int(10 * k)))
	stage.add_child(word)
	word.reset_size()
	word.position = pos - word.size * 0.5
	word.position.x = clampf(word.position.x, 8.0, view.x - word.size.x - 8.0)
	word.position.y = clampf(word.position.y, 6.0, view.y - word.size.y - 6.0)
	word.pivot_offset = word.size * 0.5
	word.rotation = deg_to_rad(randf_range(-8.0, 8.0))
	word.scale = Vector2.ZERO
	var t := tw()
	t.tween_interval(start)
	t.tween_property(word, "scale", Vector2.ONE * 1.15, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(word, "scale", Vector2.ONE, 0.08)
	t.tween_interval(hold)
	t.tween_property(word, "modulate:a", 0.0, 0.15)


func flash_at(start: float, strength: float, color := Color.WHITE) -> void:
	at(start, ci.flash.bind(strength, color))


func shake_at(start: float, strength: float) -> void:
	at(start, ci.shake.bind(strength))


func crosshair(pos: Vector2, start: float, hold: float) -> void:
	var size := badge * 0.9
	var circle := line(_circle_points(size * 0.42, 28), AppTheme.RED, 6.0 * k)
	var cross := line([Vector2(-size * 0.55, 0), Vector2(size * 0.55, 0)], AppTheme.RED, 5.0 * k)
	var cross2 := line([Vector2(0, -size * 0.55), Vector2(0, size * 0.55)], AppTheme.RED, 5.0 * k)
	for node: Line2D in [circle, cross, cross2]:
		node.position = pos
		node.modulate.a = 0.0
		node.scale = Vector2.ONE * 1.6
		var t := tw()
		t.tween_interval(start)
		t.tween_property(node, "modulate:a", 1.0, 0.06)
		t.parallel().tween_property(node, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(hold)
		t.tween_property(node, "modulate:a", 0.0, 0.1)


func whistle(pos: Vector2, start: float) -> void:
	say("whistle~", pos, Color.WHITE, start, 0.25)


func crack_line(from: Vector2, to: Vector2, start: float, grow: float) -> void:
	var points: Array[Vector2] = []
	for i in 9:
		var p := from.lerp(to, i / 8.0)
		if i > 0 and i < 8:
			p.y += randf_range(-10, 10) * k
		points.append(p)
	var crack := line([from, from], AppTheme.INK, 7.0 * k)
	tw().tween_method(_crack_step.bind(crack, points), 0.0, 1.0, grow).set_delay(start)
	at(0.95, _shrink_away.bind(crack))


## A dark pit opening under the loser.
func pit(pos: Vector2, start: float) -> void:
	var hole := ellipse(pos, Vector2(badge * 0.62, badge * 0.16), Color(0.12, 0.08, 0.06), 0.0)
	hole.scale = Vector2.ZERO
	var t := tw()
	t.tween_interval(start)
	t.tween_property(hole, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.42)
	t.tween_property(hole, "scale", Vector2.ZERO, 0.12)


## A tentacle rising from `base` and curling toward `tip`, wiggling.
func tentacle(base: Vector2, tip: Vector2, start: float, stay: float) -> void:
	var body := Line2D.new()
	body.width = 30.0 * k
	body.default_color = Color("8b5cf6")
	var taper := Curve.new()
	taper.add_point(Vector2(0, 1))
	taper.add_point(Vector2(1, 0.15))
	body.width_curve = taper
	body.joint_mode = Line2D.LINE_JOINT_ROUND
	body.end_cap_mode = Line2D.LINE_CAP_ROUND
	body.begin_cap_mode = Line2D.LINE_CAP_ROUND
	var outline := Line2D.new()
	outline.width = 38.0 * k
	outline.default_color = AppTheme.INK
	outline.width_curve = taper
	outline.joint_mode = Line2D.LINE_JOINT_ROUND
	outline.end_cap_mode = Line2D.LINE_CAP_ROUND
	stage.add_child(outline)
	stage.add_child(body)
	var t := tw()
	t.tween_interval(start)
	t.tween_method(_tentacle_step.bind(body, outline, base, tip), 0.0, 1.0, 0.25)
	t.tween_method(_tentacle_wrap.bind(body, outline, base, tip), 0.0, 1.0, stay)
	t.tween_property(body, "modulate:a", 0.0, 0.1)
	t.parallel().tween_property(outline, "modulate:a", 0.0, 0.1)


func ripples(from: Vector2, to: Vector2, start: float, color: Color) -> void:
	for i in 4:
		var r := line(_circle_points(18.0 * k, 18), color, 5.0 * k)
		r.position = from
		r.modulate.a = 0.0
		var t := tw()
		t.tween_interval(start + i * 0.1)
		t.tween_property(r, "modulate:a", 1.0, 0.03)
		t.tween_property(r, "position", to, 0.3)
		t.parallel().tween_property(r, "scale", Vector2.ONE * 3.0, 0.3)
		t.parallel().tween_property(r, "modulate:a", 0.0, 0.3)


func slash_mark(pos: Vector2, start: float, angle_deg: float) -> void:
	var half := badge * 0.75
	var dirv := Vector2.from_angle(deg_to_rad(angle_deg))
	var mark := line([pos - dirv * half, pos - dirv * half], Color.WHITE, 10.0 * k)
	var t := tw()
	t.tween_interval(start)
	t.tween_method(_grow_line.bind(mark, pos - dirv * half, pos + dirv * half), 0.0, 1.0, 0.08)
	t.tween_interval(0.15)
	t.tween_property(mark, "modulate:a", 0.0, 0.15)
	flash_at(start, 0.5)


## A coloured bar (glitch lines, pixel shots).
func bar(pos: Vector2, size: Vector2, color: Color, start: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.size = size
	r.position = pos - size * 0.5
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.visible = false
	stage.add_child(r)
	at(start, r.set_visible.bind(true))
	at(start + 0.12, _hide_if_glitch.bind(r, size.x > size.y * 4.0))
	return r


func line(points: Array, color: Color, width: float) -> Line2D:
	var l2 := Line2D.new()
	l2.points = PackedVector2Array(points)
	l2.default_color = color
	l2.width = width
	l2.joint_mode = Line2D.LINE_JOINT_ROUND
	l2.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l2.end_cap_mode = Line2D.LINE_CAP_ROUND
	stage.add_child(l2)
	return l2


func polygon(points: Array, color: Color, pos: Vector2) -> Polygon2D:
	var p := Polygon2D.new()
	var scaled := PackedVector2Array()
	for pt: Vector2 in points:
		scaled.append(pt * k)
	p.polygon = scaled
	p.color = color
	p.position = pos
	stage.add_child(p)
	return p


func ellipse(pos: Vector2, radii: Vector2, color: Color, start: float) -> Polygon2D:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(Vector2(cos(a) * radii.x, sin(a) * radii.y))
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = color
	p.position = pos
	p.visible = start <= 0.0
	stage.add_child(p)
	if start > 0.0:
		at(start, p.set_visible.bind(true))
	return p


# --- Reactions (what happens to the loser) ------------------------------------------------------

func react_knock(start: float) -> void:
	var t := tw()
	t.tween_interval(start)
	t.tween_property(loser, "position:x", loser.position.x + dir * 30 * k, 0.06)
	t.tween_property(loser, "position:x", loser.position.x, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Blown away along `vec`, spinning `turns` times.
func react_fly(start: float, vec: Vector2, turns: float) -> void:
	_mark_acted()
	var t := tw()
	t.tween_interval(start)
	t.tween_property(loser, "position", loser.position + vec, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(lose_badge, "rotation", TAU * turns * dir, 0.45)
	t.parallel().tween_property(loser, "modulate:a", 0.0, 0.3).set_delay(0.18)


func react_burn(start: float, tint := Color(0.42, 0.28, 0.22)) -> void:
	_mark_acted()
	var t := tw()
	t.tween_interval(start)
	t.tween_property(lose_badge, "modulate", tint, 0.08)
	t.parallel().tween_property(lose_badge, "rotation", deg_to_rad(12.0 * dir), 0.12)
	burst(l + Vector2(0, -badge * 0.2), "puff", [Color(0.3, 0.3, 0.32), Color(0.5, 0.5, 0.52)], 10, Vector2(40, 120), -260.0, 0.9, Vector2(0.5, 1.0), start + 0.05)


func react_freeze(start: float) -> void:
	_mark_acted()
	var ice := prop("ice_block", 205, l)
	ice.modulate.a = 0.0
	var t := tw()
	t.tween_interval(start)
	t.tween_property(lose_badge, "modulate", Color(0.6, 0.85, 1.0), 0.06)
	t.parallel().tween_property(ice, "modulate:a", 1.0, 0.06)
	t.tween_interval(0.28)
	t.tween_callback(ice.queue_free)
	t.tween_property(loser, "modulate:a", 0.0, 0.05)
	burst(l, "shard", [Color("9fe3ff"), Color.WHITE], 26, Vector2(220, 520), 900.0, 0.7, Vector2(0.4, 0.8), start + 0.34)
	shake_at(start + 0.34, 0.7)
	say("SHATTER!", l + Vector2(dir * badge * 0.3, badge * 0.3), Color.WHITE, start + 0.34, 0.3)


## Dropped down out of view (into the ground or under the water).
func react_sink(start: float, depth: float) -> void:
	_mark_acted()
	var t := tw()
	t.tween_interval(start)
	t.tween_property(loser, "position:y", loser.position.y - 18 * k, 0.06)
	t.tween_property(loser, "position:y", loser.position.y + depth, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(loser, "modulate:a", 0.0, 0.28)
	t.parallel().tween_property(lose_badge, "rotation", deg_to_rad(20.0 * dir), 0.3)


## Lifted up into a saucer.
func react_rise(start: float, carrier: Node2D) -> void:
	_mark_acted()
	var t := tw()
	t.tween_interval(start)
	t.tween_property(loser, "position:y", loser.position.y - badge * 0.9, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(loser, "scale", Vector2.ONE * 0.3, 0.38)
	t.parallel().tween_property(lose_badge, "rotation", TAU * dir, 0.38)
	t.tween_property(loser, "modulate:a", 0.0, 0.08)
	loser.pivot_offset = loser.size * 0.5
	if carrier:
		carrier.z_index = 1


## Spun into a point and gone.
func react_spiral(start: float, into: Vector2) -> void:
	_mark_acted()
	loser.pivot_offset = loser.size * 0.5
	var target := loser.position + (into - l)
	var t := tw()
	t.tween_interval(start)
	t.tween_property(loser, "position", target, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(loser, "scale", Vector2.ONE * 0.05, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(loser, "rotation", -TAU * 2.5, 0.5)
	t.tween_property(loser, "modulate:a", 0.0, 0.05)


func react_squash(start: float) -> void:
	_mark_acted()
	lose_badge.pivot_offset = Vector2(lose_badge.size.x * 0.5, lose_badge.size.y)
	var t := tw()
	t.tween_interval(start)
	t.tween_property(lose_badge, "scale", Vector2(1.45, 0.22), 0.06)
	t.tween_property(lose_badge, "modulate", Color(1, 0.6, 0.6), 0.1)


func react_split(start: float) -> void:
	_mark_acted()
	at(start, _split_now)


func react_shrink(start: float) -> void:
	_mark_acted()
	var t := tw()
	t.tween_interval(start)
	t.tween_property(lose_badge, "scale", Vector2.ONE * 0.32, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(lose_badge, "position:y", lose_badge.position.y + badge * 0.3, 0.12)
	say("eep!", l + Vector2(dir * badge * 0.25, badge * 0.15), AppTheme.MINT, start + 0.2, 0.3)


func react_dizzy(start: float) -> void:
	_mark_acted()
	var t := tw()
	t.tween_interval(start)
	for i in 3:
		t.tween_property(lose_badge, "rotation", deg_to_rad(14.0), 0.08)
		t.tween_property(lose_badge, "rotation", deg_to_rad(-14.0), 0.08)
	t.tween_property(lose_badge, "rotation", deg_to_rad(80.0 * dir), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in 3:
		var star := polygon(_star_points(16.0, 7.0, 5), AppTheme.YELLOW, l + Vector2(0, -badge * 0.55))
		star.visible = false
		at(start, star.set_visible.bind(true))
		tw().tween_method(_orbit.bind(star, l + Vector2(0, -badge * 0.55), i * TAU / 3.0), 0.0, 1.0, 0.7).set_delay(start)
		at(start + 0.7, star.queue_free)


func react_pixelate(start: float, colors: Array) -> void:
	_mark_acted()
	burst(l, "square", colors, 40, Vector2(120, 420), 500.0, 0.7, Vector2(0.25, 0.5), start)
	var t := tw()
	t.tween_interval(start)
	t.tween_property(loser, "modulate:a", 0.0, 0.08)
	shake_at(start, 0.6)


func react_hearts(start: float) -> void:
	_mark_acted()
	var t := tw()
	t.tween_interval(start)
	t.tween_property(lose_badge, "modulate", Color(1.0, 0.7, 0.85), 0.1)
	for i in 3:
		t.tween_property(lose_badge, "scale", Vector2.ONE * 1.12, 0.08)
		t.tween_property(lose_badge, "scale", Vector2.ONE, 0.08)


# --- Steps and helpers --------------------------------------------------------------------------

func sat_y() -> float:
	return 60.0 * k + 40.0


func _mark_acted() -> void:
	loser.set_meta("home", l - Vector2(badge, badge) * 0.5)


func _local(global: Vector2) -> Vector2:
	return stage.get_global_transform().affine_inverse() * global


func _play_sound(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var audio := ci.get_node_or_null("/root/Audio")
	if audio and audio.has_method("play"):
		audio.call("play", sound, volume_db, pitch)


func _set_emitting(p: CPUParticles2D, on: bool) -> void:
	if is_instance_valid(p):
		p.emitting = on


func _shrink_away(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var t := tw()
	t.tween_property(node, "scale", Vector2.ZERO, 0.12)
	t.tween_callback(node.queue_free)


func _arc_step(u: float, node: Node2D, from: Vector2, to: Vector2, arc: float, face: bool) -> void:
	if not is_instance_valid(node):
		return
	var p := from.lerp(to, u) + Vector2(0, arc * 4.0 * u * (1.0 - u))
	if face:
		var ahead := from.lerp(to, minf(1.0, u + 0.02)) + Vector2(0, arc * 4.0 * minf(1.0, u + 0.02) * (1.0 - minf(1.0, u + 0.02)))
		var heading := (ahead - p).angle()
		node.rotation = heading if dir > 0.0 else heading - PI
	node.position = p


func _beam_step(u: float, outer: Line2D, inner: Line2D, from: Vector2, to: Vector2, wavy: bool) -> void:
	var end := from.lerp(to, u)
	var pts := PackedVector2Array()
	var steps := 10 if wavy else 1
	for i in steps + 1:
		var p := from.lerp(end, float(i) / steps)
		if wavy and i > 0 and i < steps:
			p.y += sin(i * 1.8) * 10.0 * k
		pts.append(p)
	outer.points = pts
	inner.points = pts


func _crack_step(u: float, crack: Line2D, points: Array[Vector2]) -> void:
	var count := maxi(2, int(ceil(u * points.size())))
	crack.points = PackedVector2Array(points.slice(0, count))


func _grow_line(u: float, l2: Line2D, from: Vector2, to: Vector2) -> void:
	l2.points = PackedVector2Array([from, from.lerp(to, u)])


func _tentacle_points(base: Vector2, tip: Vector2, reach: float, wobble: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var end := base.lerp(tip, reach)
	for i in 12:
		var u := i / 11.0
		var p := base.lerp(end, u)
		p.x += sin(u * PI * 1.5 + wobble) * 26.0 * k * u
		pts.append(p)
	return pts


func _tentacle_step(u: float, body: Line2D, outline: Line2D, base: Vector2, tip: Vector2) -> void:
	var pts := _tentacle_points(base, tip, u, 0.0)
	body.points = pts
	outline.points = pts


func _tentacle_wrap(u: float, body: Line2D, outline: Line2D, base: Vector2, tip: Vector2) -> void:
	# Wraps, then drags down with the loser.
	var sink := Vector2(0, badge * 1.2 * clampf((u - 0.35) / 0.65, 0.0, 1.0))
	var pts := _tentacle_points(base, tip + sink, 1.0, u * 6.0)
	body.points = pts
	outline.points = pts


func _rope_step(_u: float, rope: Line2D, loop: Node2D) -> void:
	if is_instance_valid(rope) and is_instance_valid(loop):
		rope.points = PackedVector2Array([w + Vector2(dir * badge * 0.3, 0), loop.position])


func _orbit(u: float, node: Node2D, center: Vector2, phase: float) -> void:
	if is_instance_valid(node):
		var a := phase + u * TAU * 2.0
		node.position = center + Vector2(cos(a) * badge * 0.35, sin(a) * badge * 0.12)


func _streak(from: Vector2, to: Vector2, color: Color) -> void:
	var s := line([from, to], color, 16.0 * k)
	s.modulate.a = 0.85
	var t := tw()
	t.tween_property(s, "modulate:a", 0.0, 0.25)
	t.tween_callback(s.queue_free)


func _dust(pos: Vector2) -> void:
	burst(pos, "puff", [Color("d9a35c"), Color.WHITE], 6, Vector2(60, 160), -40.0, 0.5, Vector2(0.4, 0.8), 0.0)


func _cream() -> void:
	var splat := polygon(_star_points(70.0, 46.0, 9), Color("fff8ec"), l + Vector2(0, -badge * 0.05))
	splat.scale = Vector2.ZERO
	var t := tw()
	t.tween_property(splat, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(splat, "position:y", splat.position.y + badge * 0.1, 0.4)


func _hide_if_glitch(r: ColorRect, glitch: bool) -> void:
	if glitch and is_instance_valid(r):
		r.visible = false


func _split_now() -> void:
	if not is_instance_valid(lose_badge):
		return
	var size := lose_badge.size
	var top_left := _local(lose_badge.get_global_rect().position)
	lose_badge.modulate.a = 0.0
	for half in 2:
		var clip := Control.new()
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.size = Vector2(size.x * 0.5, size.y)
		clip.position = top_left + Vector2(half * size.x * 0.5, 0)
		clip.pivot_offset = Vector2(size.x * 0.5 * (1 - half), size.y)
		var image := TextureRect.new()
		image.texture = lose_badge.texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.size = size
		image.position = Vector2(-half * size.x * 0.5, 0)
		clip.add_child(image)
		stage.add_child(clip)
		var side := -1.0 if half == 0 else 1.0
		var t := tw()
		t.tween_property(clip, "position", clip.position + Vector2(side * 40 * k, badge * 0.5), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(clip, "rotation", side * 0.45, 0.4)
		t.parallel().tween_property(clip, "modulate:a", 0.0, 0.35).set_delay(0.1)
	loser.modulate.a = 0.0


func _circle_points(radius: float, steps: int) -> Array:
	var pts := []
	for i in steps + 1:
		pts.append(Vector2.from_angle(TAU * i / steps) * radius)
	return pts


func _star_points(outer: float, inner: float, points: int) -> Array:
	var pts := []
	for i in points * 2:
		var r := outer if i % 2 == 0 else inner
		pts.append(Vector2.from_angle(-PI / 2.0 + TAU * i / (points * 2)) * r)
	return pts
