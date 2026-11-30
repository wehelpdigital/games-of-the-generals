class_name SwitchIcon
extends Texture2D
## A switch's picture for CheckButton (AppTheme sets one per state): a track with a knob, drawn
## with the theme's boxes so it is crisp at any scale and takes the theme's corners and outlines.
## On: the track in the theme's "yes" colour, the knob at the far end. Off: a grey track, the knob
## at the near end. Godot's own switch is drawn for dark editors (on is a white pill), and it
## vanished on the light cards.

const SIZE := Vector2(56, 32)  ## UI px: about 36 x 21 on a landscape phone, easy to read as on or off.
const INSET := 4.0  ## Between the knob and the track's edge.

var _track: StyleBox
var _knob: StyleBox
var _knob_at_end := true


static func make(track: StyleBox, knob: StyleBox, knob_at_end: bool) -> SwitchIcon:
	var icon := SwitchIcon.new()
	icon._track = track
	icon._knob = knob
	icon._knob_at_end = knob_at_end
	return icon


func _get_width() -> int:
	return int(SIZE.x)


func _get_height() -> int:
	return int(SIZE.y)


func _has_alpha() -> bool:
	return true


func _is_pixel_opaque(_x: int, _y: int) -> bool:
	return true


func _draw(to_canvas_item: RID, pos: Vector2, _modulate: Color, _transpose: bool) -> void:
	_paint(to_canvas_item, Rect2(pos, SIZE))


func _draw_rect(to_canvas_item: RID, rect: Rect2, _tile: bool, _modulate: Color, _transpose: bool) -> void:
	_paint(to_canvas_item, rect)


func _draw_rect_region(to_canvas_item: RID, rect: Rect2, _src_rect: Rect2, _modulate: Color, _transpose: bool, _clip_uv: bool) -> void:
	_paint(to_canvas_item, rect)


func _paint(canvas_item: RID, rect: Rect2) -> void:
	if _track == null or _knob == null:
		return
	_track.draw(canvas_item, rect)
	var side := rect.size.y - INSET * 2.0
	var x := rect.end.x - INSET - side if _knob_at_end else rect.position.x + INSET
	_knob.draw(canvas_item, Rect2(x, rect.position.y + INSET, side, side))
