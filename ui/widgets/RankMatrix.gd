class_name RankMatrix
extends Control
## "Who beats who" chart: every piece down the side (the attacker) against every piece across the
## top (the defender), each square coloured by the clash result from the attacker's side: a win,
## a loss, or both leaving the board. Hover or tap a square to pick it (`picked` fires); the row
## and column light up. Drawn in one pass, so it stays cheap on phones.

signal picked(attacker: String, defender: String)

const WIN := Color("27c98f")
const LOSE := Color("ff5a5f")
const BOTH := Color("b9c2d6")

var cell := 30.0  ## Square size; the header row and column are the same size.
var _ranks: Array[String] = []
var _hover := Vector2i(-1, -1)
var _chosen := Vector2i(-1, -1)


func _init(cell_size := 30.0) -> void:
	for rank: String in Ranks.INFO:
		_ranks.append(rank)
	set_cell(cell_size)
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_cell(cell_size: float) -> void:
	cell = cell_size
	custom_minimum_size = Vector2.ONE * cell * (_ranks.size() + 1)
	queue_redraw()


## Picks a square by rank codes (e.g. to show an example when the page opens).
func choose(attacker: String, defender: String) -> void:
	_chosen = Vector2i(_ranks.find(defender), _ranks.find(attacker))
	queue_redraw()
	picked.emit(attacker, defender)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var at := _square_at(event.position)
		if at != _hover:
			_hover = at
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at := _square_at(event.position)
		if at.x >= 0 and at.y >= 0:
			choose(_ranks[at.y], _ranks[at.x])
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover != Vector2i(-1, -1):
		_hover = Vector2i(-1, -1)
		queue_redraw()


## (column, row) of the result square under `pos`, or (-1, -1) over the headers or outside.
func _square_at(pos: Vector2) -> Vector2i:
	var col := int(floor(pos.x / cell)) - 1
	var row := int(floor(pos.y / cell)) - 1
	if col < 0 or row < 0 or col >= _ranks.size() or row >= _ranks.size():
		return Vector2i(-1, -1)
	return Vector2i(col, row)


func _draw() -> void:
	var n := _ranks.size()
	var gap := maxf(1.0, cell * 0.06)
	var focus := _hover if _hover.x >= 0 else _chosen
	# Row and column of the focused square, softly lit behind everything.
	if focus.x >= 0:
		var glow := Color(AppTheme.YELLOW, 0.35)
		draw_rect(Rect2(0, (focus.y + 1) * cell, cell * (n + 1), cell), glow)
		draw_rect(Rect2((focus.x + 1) * cell, 0, cell, cell * (n + 1)), glow)
	for i in n:
		var icon := PieceIcons.icon_texture(_ranks[i])
		var pad := cell * 0.08
		draw_texture_rect(icon, Rect2((i + 1) * cell + pad, pad, cell - pad * 2.0, cell - pad * 2.0), false)
		draw_texture_rect(icon, Rect2(pad, (i + 1) * cell + pad, cell - pad * 2.0, cell - pad * 2.0), false)
	for row in n:
		for col in n:
			var outcome := Ranks.resolve_clash(_ranks[row], _ranks[col])
			var color := WIN if outcome == "attacker" else (LOSE if outcome == "defender" else BOTH)
			var rect := Rect2((col + 1) * cell + gap * 0.5, (row + 1) * cell + gap * 0.5, cell - gap, cell - gap)
			draw_rect(rect, color)
			if Vector2i(col, row) == focus:
				draw_rect(rect.grow(gap * 0.5), AppTheme.INK, false, maxf(2.0, cell * 0.08))
	# The corner: "attacks" down, "defends" across.
	var font := AppTheme.heading_font()
	var size := int(clampf(cell * 0.28, 8.0, 13.0))
	draw_string(font, Vector2(2, cell * 0.42), "ATK", HORIZONTAL_ALIGNMENT_LEFT, -1, size, AppTheme.MUTED)
	draw_string(font, Vector2(cell * 0.32, cell * 0.9), "DEF", HORIZONTAL_ALIGNMENT_LEFT, -1, size, AppTheme.MUTED)
