class_name ViewResetButton
extends RefCounted
## A square "centre the view" button for screens with a board camera you can move (the match HUD,
## My Board): a target icon on a plain face, lit up while the view is away from its standard shot.
##
##     var centre := ViewResetButton.make(func() -> void: ui.game.rig.reset_view())
##     ViewResetButton.set_lit(centre, ui.game.rig.is_moved())


static func make(action: Callable, side := 48.0) -> Button:
	var b := ProfileUi.colored_button("", AppTheme.PAPER, AppTheme.INK, action, side)
	b.custom_minimum_size.x = side
	b.tooltip_text = "Center the view"
	var icon := TileIcon.new("center", Vector2.ONE * side * 0.5)
	ProfileUi.on_face(b, icon, 8, 8, 0.0)
	b.add_child(icon)
	b.set_meta("lit", false)
	return b


## Lit (yellow) while the player has zoomed, panned, tilted or turned the board.
static func set_lit(b: Button, lit: bool) -> void:
	if bool(b.get_meta("lit", false)) == lit:
		return
	b.set_meta("lit", lit)
	ProfileUi.paint_button(b, AppTheme.YELLOW if lit else AppTheme.PAPER)
	if lit:
		AppTheme.pop_in(b)


static func is_lit(b: Button) -> bool:
	return bool(b.get_meta("lit", false))
