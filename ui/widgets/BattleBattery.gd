class_name BattleBattery
extends Control
## Today's free online battles as a toon battery (drawn, no texture): an ink-outlined cell with one
## segment per free battle and a drop shadow, like the coin. Full it is green, low it turns yellow,
## on the last battle red, and that last segment blinks. Empty, the outline glows red. The
## Commander Pass shows it full in gold, glowing, with a lightning bolt and a shine running across.
## Losing a battle drains its segment (a white flash, then it shrinks away with a few sparks and a
## little shake); getting battles back fills the segments in one by one.
##
##     var battery := BattleBattery.new(Vector2(52, 26))
##     battery.set_state(4, 7)              # drains from what it showed before
##     battery.set_state(7, 7, true)        # the Commander Pass

const GREEN := Color("27c98f")
const GREEN_LIGHT := Color("7ff0c0")
const YELLOW := Color("ffcf3f")
const YELLOW_LIGHT := Color("fff0a8")
const RED := Color("ff5a5f")
const RED_LIGHT := Color("ffb3b5")
const GOLD := Color("ffb703")
const GOLD_LIGHT := Color("fff3c4")
const CELL := Color("2b2446")  ## The empty inside of the battery.
const MAX_SEGMENTS := 12  ## More battles than this draw as one level bar.
const DRAIN_SECONDS := 0.75
const FILL_SECONDS := 0.4
const STAGGER := 0.16

var limit := 7
var charge := 7  ## Segments lit (after any running animation).
var unlimited := false

var _t := 0.0
var _anims: Array[Dictionary] = []  # {index, kind: "drain"|"fill", delay, t}
var _shake := 0.0
var _ink := AppTheme.INK
var _box := StyleBoxFlat.new()  # Reused for every rounded shape (it draws on the spot).


func _init(battery_size := Vector2(52, 26)) -> void:
	custom_minimum_size = battery_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Shows `left` of `total` battles (or the pass). Animates the change from what it showed, unless
## `animate` is false.
func set_state(left: int, total: int, is_unlimited := false, animate := true) -> void:
	total = maxi(total, 0)
	left = clampi(left, 0, maxi(total, 1)) if total > 0 else 0
	var before := charge
	var was_unlimited := unlimited
	limit = total
	unlimited = is_unlimited
	if unlimited:
		left = total
	charge = left
	if not animate or was_unlimited != unlimited or not is_inside_tree():
		_anims.clear()
	elif left < before:
		_anims = _anims.filter(func(a: Dictionary) -> bool: return a["kind"] == "drain")
		var order := 0
		for index in range(before - 1, left - 1, -1):  # The top segment goes first.
			_anims.append({"index": index, "kind": "drain", "delay": order * STAGGER, "t": 0.0})
			order += 1
		_shake = 1.0
	elif left > before:
		_anims = _anims.filter(func(a: Dictionary) -> bool: return a["kind"] == "fill")
		var order := 0
		for index in range(before, left):
			_anims.append({"index": index, "kind": "fill", "delay": order * STAGGER * 0.6, "t": 0.0})
			order += 1
	_update_processing()
	queue_redraw()


## True while a drain or fill is still playing.
func is_animating() -> bool:
	return not _anims.is_empty() or _shake > 0.01


## The colour the lit segments wear right now: gold for the pass, else by how full it is.
func level_color() -> Color:
	if unlimited:
		return GOLD
	if limit <= 0 or charge <= 0:
		return RED
	var ratio := float(charge) / float(limit)
	if charge == 1 or ratio <= 0.2:
		return RED
	return YELLOW if ratio <= 0.5 else GREEN


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_ink = AppTheme.INK
		queue_redraw()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		_update_processing()


func _update_processing() -> void:
	# Pulses (pass, last battle, empty) and animations need frames; a steady battery doesn't.
	var lively := unlimited or charge <= 1 or is_animating()
	set_process(lively and is_visible_in_tree())


func _process(delta: float) -> void:
	_t += delta
	for a: Dictionary in _anims:
		if a["delay"] > 0.0:
			a["delay"] = maxf(0.0, a["delay"] - delta)
		else:
			a["t"] += delta / (DRAIN_SECONDS if a["kind"] == "drain" else FILL_SECONDS)
	_anims = _anims.filter(func(a: Dictionary) -> bool: return a["t"] < 1.0)
	_shake = maxf(0.0, _shake - delta * 2.2)
	if not (unlimited or charge <= 1 or is_animating()):
		set_process(false)
	queue_redraw()


func _draw() -> void:
	# The drawing box keeps a 2:1 battery whatever the control's shape.
	var h := minf(size.y, size.x / 2.05)
	var w := h * 2.05
	var origin := (size - Vector2(w, h)) / 2.0
	if _shake > 0.0:
		origin.x += sin(_t * 55.0) * _shake * h * 0.07
	var line := maxf(1.6, h * 0.11)
	var nub_w := h * 0.2
	var body := Rect2(origin, Vector2(w - nub_w, h * 0.92))
	var drop := h * 0.08
	var radius := h * 0.26
	var empty := not unlimited and charge <= 0
	var outline := _ink
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	if empty:
		outline = _ink.lerp(RED, 0.55 + 0.45 * pulse)

	# Glow behind: gold for the pass, red when empty or on the last battle.
	if unlimited:
		for i in 3:
			var grow := h * (0.1 + 0.11 * i) * (0.85 + 0.15 * pulse)
			_round_rect(body.grow(grow), radius + grow, Color(GOLD, 0.2 - 0.055 * i))
	elif empty or charge == 1:
		for i in 2:
			var grow := h * (0.08 + 0.1 * i)
			_round_rect(body.grow(grow), radius + grow, Color(RED, (0.16 - 0.06 * i) * (0.4 + 0.6 * pulse)))

	# The terminal nub, then the cell with its shadow.
	var nub := Rect2(Vector2(body.end.x - line * 0.5, body.position.y + body.size.y * 0.3), Vector2(nub_w + line * 0.5, body.size.y * 0.4))
	_round_rect(Rect2(nub.position + Vector2(0, drop), nub.size), nub.size.y * 0.3, _ink)
	_round_rect(Rect2(body.position + Vector2(0, drop), body.size), radius, _ink)
	_round_rect(nub, nub.size.y * 0.3, outline)
	var nub_fill := GOLD if unlimited else (level_color() if charge >= limit and limit > 0 else CELL.lightened(0.15))
	_round_rect(nub.grow_individual(-line * 0.5, -line, -line, -line), nub.size.y * 0.15, nub_fill)
	_round_rect(body, radius, outline)
	var inner := body.grow(-line)
	_round_rect(inner, maxf(1.0, radius - line), CELL)

	# Segments.
	var pad := maxf(1.2, h * 0.08)
	var area := inner.grow(-pad)
	var count := clampi(limit, 1, MAX_SEGMENTS) if limit > 0 else 1
	var gap := maxf(1.0, h * 0.055)
	var seg_w := (area.size.x - gap * (count - 1)) / count
	var bar := limit > MAX_SEGMENTS or seg_w < 2.2 or unlimited  # The pass: one gold charge under the bolt.
	var lit := level_color()
	var lit_light := _light(lit)
	if bar:
		var ratio := 1.0 if unlimited else (float(charge) / float(maxi(limit, 1)))
		if ratio > 0.0:
			var fill := Rect2(area.position, Vector2(area.size.x * ratio, area.size.y))
			_segment(fill, lit, lit_light, 1.0)
		for i in range(1, count):  # Faint ticks keep it reading as a battery of battles.
			if unlimited:
				break
			var x := area.position.x + area.size.x * i / count
			draw_line(Vector2(x, area.position.y + 1), Vector2(x, area.end.y - 1), Color(CELL, 0.55), maxf(1.0, gap * 0.8))
	else:
		for i in count:
			var rect := Rect2(Vector2(area.position.x + i * (seg_w + gap), area.position.y), Vector2(seg_w, area.size.y))
			var anim := _anim_for(i)
			if anim.is_empty():
				if i < charge:
					var alpha := 1.0
					if not unlimited and charge == 1:
						alpha = 0.45 + 0.55 * (0.5 + 0.5 * sin(_t * 7.0))  # The last battle blinks.
					_segment(rect, lit, lit_light, alpha)
				else:
					_slot(rect, empty)
			elif anim["kind"] == "drain":
				_draining(rect, float(anim["t"]), float(anim["delay"]) > 0.0, lit)
			else:
				_filling(rect, float(anim["t"]), float(anim["delay"]) > 0.0, lit, lit_light)

	# Gloss along the top of the cell.
	var gloss := Rect2(inner.position + Vector2(inner.size.x * 0.06, inner.size.y * 0.08), Vector2(inner.size.x * 0.88, maxf(1.0, inner.size.y * 0.16)))
	_round_rect(gloss, gloss.size.y * 0.5, Color(1, 1, 1, 0.22))

	if unlimited:
		_shine(area)
		_bolt(body)


func _anim_for(index: int) -> Dictionary:
	for a: Dictionary in _anims:
		if int(a["index"]) == index:
			return a
	return {}


func _segment(rect: Rect2, color: Color, light: Color, alpha: float) -> void:
	var r := minf(rect.size.x, rect.size.y) * 0.3
	_round_rect(rect, r, Color(color, alpha))
	var top := Rect2(rect.position + Vector2(rect.size.x * 0.15, rect.size.y * 0.1), Vector2(rect.size.x * 0.7, rect.size.y * 0.28))
	_round_rect(top, top.size.y * 0.5, Color(light, 0.75 * alpha))


## A spent battle: a dim slot (dotted red when the battery is empty).
func _slot(rect: Rect2, empty: bool) -> void:
	var r := minf(rect.size.x, rect.size.y) * 0.3
	_round_rect(rect, r, Color(1, 1, 1, 0.07))
	if empty:
		_round_rect(Rect2(rect.position + Vector2(0, rect.size.y * 0.7), Vector2(rect.size.x, rect.size.y * 0.3)), r * 0.5, Color(RED, 0.35))


## Flash white, then shrink to nothing with sparks flying up.
func _draining(rect: Rect2, t: float, waiting: bool, color: Color) -> void:
	if waiting:
		_segment(rect, color, _light(color), 1.0)
		return
	if t < 0.25:
		var flash := t / 0.25
		_segment(rect, color.lerp(Color.WHITE, flash), Color.WHITE, 1.0)
		return
	var k := (t - 0.25) / 0.75
	var shrink := 1.0 - ease(k, 0.6)
	var height := rect.size.y * shrink
	var shrunk := Rect2(Vector2(rect.position.x, rect.end.y - height), Vector2(rect.size.x, height))
	if height > 0.5:
		_segment(shrunk, Color.WHITE.lerp(color, k), Color.WHITE, 1.0 - k * 0.6)
	_slot(rect, false)
	var center := rect.get_center()
	var h := rect.size.y
	for i in 3:
		var angle := -PI / 2.0 + (i - 1) * 0.65
		var at := center + Vector2.from_angle(angle) * h * (0.3 + 1.1 * k)
		var spark := maxf(1.0, h * 0.16 * (1.0 - k))
		draw_circle(at, spark + 0.8, Color(_ink, 1.0 - k), true, -1.0, true)
		draw_circle(at, spark, Color(YELLOW_LIGHT, 1.0 - k), true, -1.0, true)


## Pop in with a little overshoot.
func _filling(rect: Rect2, t: float, waiting: bool, color: Color, light: Color) -> void:
	_slot(rect, false)
	if waiting:
		return
	var u := t - 1.0
	var s := 1.0 + 2.70158 * u * u * u + 1.70158 * u * u  # Ease out with a little overshoot.
	var grown := Rect2(rect.get_center() - rect.size * s / 2.0, rect.size * s)
	_segment(grown, color.lerp(Color.WHITE, 1.0 - t), light, 1.0)


## A bright band sweeping across the pass's full battery.
func _shine(area: Rect2) -> void:
	var cycle := fmod(_t * 0.55, 1.6)
	if cycle > 1.0:
		return
	var x := area.position.x - area.size.y + (area.size.x + area.size.y * 2.0) * cycle
	var band := PackedVector2Array([
		Vector2(x, area.end.y), Vector2(x + area.size.y * 0.5, area.position.y),
		Vector2(x + area.size.y * 0.9, area.position.y), Vector2(x + area.size.y * 0.4, area.end.y)])
	var box := PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	for poly: PackedVector2Array in Geometry2D.intersect_polygons(band, box):
		draw_colored_polygon(poly, Color(1, 1, 1, 0.45))


## The pass's lightning bolt, centred on the cell.
func _bolt(body: Rect2) -> void:
	var points := [Vector2(0.58, 0.02), Vector2(0.16, 0.56), Vector2(0.46, 0.56), Vector2(0.36, 0.98),
		Vector2(0.86, 0.4), Vector2(0.56, 0.4), Vector2(0.7, 0.02)]
	var side := body.size.y * 1.02
	var offset := body.get_center() - Vector2(side, side) / 2.0
	var bolt := PackedVector2Array()
	for p: Vector2 in points:
		bolt.append(offset + p * side)
	var thick := maxf(1.5, side * 0.09)
	var shadow := PackedVector2Array()
	for p: Vector2 in bolt:
		shadow.append(p + Vector2(0, side * 0.05))
	draw_colored_polygon(shadow, _ink)
	draw_colored_polygon(bolt, Color.WHITE)
	draw_polyline(bolt + PackedVector2Array([bolt[0]]), _ink, thick, true)
	var inner := PackedVector2Array()
	var center := Vector2.ZERO
	for p: Vector2 in bolt:
		center += p
	center /= bolt.size()
	for p: Vector2 in bolt:
		inner.append(center + (p - center) * 0.55)
	draw_colored_polygon(inner, GOLD_LIGHT)


func _light(color: Color) -> Color:
	if color == GREEN:
		return GREEN_LIGHT
	if color == YELLOW:
		return YELLOW_LIGHT
	if color == RED:
		return RED_LIGHT
	return GOLD_LIGHT


func _round_rect(rect: Rect2, radius: float, color: Color) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	_box.bg_color = color
	_box.set_corner_radius_all(int(clampf(radius, 0.0, minf(rect.size.x, rect.size.y) / 2.0)))
	_box.anti_aliasing_size = 0.8
	_box.corner_detail = 6
	draw_style_box(_box, rect)
