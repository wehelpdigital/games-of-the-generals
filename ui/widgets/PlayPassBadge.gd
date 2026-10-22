class_name PlayPassBadge
extends HBoxContainer
## Today's free online battles where online play starts: the BattleBattery with words beside it,
## kept in sync with ApiManager.play_pass. Hidden for guests, when the server sends no play pass,
## and when this kind of match is free (or the limit is off) for a player without the pass.
##
## Styles:
##   "button"  on a play button's face: the battery over a word or two in white with an ink
##             outline: "5 left", "Last one!", the recharge countdown ("4h 12m") when empty,
##             "Unlimited" for the Commander Pass. Narrow, so the button keeps its title; on a
##             narrower button (two side by side on a landscape phone) it moves to a small pill on
##             the button's top-right corner instead.
##   "card"    a row for the Lobby and Ranked screens: "5 of 7 free battles left today", when they
##             recharge, and a "Go unlimited" button (PlayPass.buy) for players without the pass,
##             under the words on narrow screens.
##
## A battery that comes into view after a battle was used (back home after a match) drains it then,
## so the player sees it go.
##
##     PlayPassBadge.attach(ranked_button, PlayPass.RANKED)
##     box.add_child(PlayPassBadge.new(PlayPass.QUICK, "card"))

const CORNER_BELOW := 250.0  ## Buttons narrower than this wear the badge as a corner pill.
const STACK_BELOW := 440.0  ## Cards narrower than this put Go unlimited under the words.

var kind := PlayPass.QUICK
var style := "button"
var compact := false  ## Card style on short screens: a slimmer row without the button.
var battery: BattleBattery

var _title: Label
var _sub: Label
var _upgrade: Button
var _row: HBoxContainer
var _panel: PanelContainer
var _col: VBoxContainer  # Card: the row, and Go unlimited under it on narrow screens.
var _stack: VBoxContainer  # Button: the battery over its words.
var _host: Button  # The play button wearing the badge.
var _inline: Node  # Where the badge sits on the button's face.
var _corner := false
var _stacked := false
var _pill := StyleBoxFlat.new()
var _pending := true  # A change waiting for the badge to be on screen.
var _shown := false  # The battery has shown a real count.
var _tick := 0.0


func _init(match_kind := PlayPass.QUICK, badge_style := "button", battery_size := Vector2.ZERO) -> void:
	kind = match_kind
	style = badge_style
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6 if style == "button" else 12)
	if battery_size == Vector2.ZERO:
		battery_size = Vector2(40, 20) if style == "button" else Vector2(68, 34)
	battery = BattleBattery.new(battery_size)
	battery.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if style == "card":
		_build_card()
	else:
		_build_button_face()


## Puts a badge on a ProfileUi.play_button's face, right of its title. Returns the badge.
static func attach(button: Button, match_kind: String) -> PlayPassBadge:
	var height := button.custom_minimum_size.y
	var battery_size := Vector2(44, 22) if height >= 70.0 else (Vector2(40, 20) if height >= 56.0 else Vector2(34, 17))
	var badge := PlayPassBadge.new(match_kind, "button", battery_size)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge._host = button
	var face: Node = button
	for child: Node in button.get_children():
		if child is HBoxContainer:
			face = child
			break
	badge._inline = face
	face.add_child(badge)
	button.resized.connect(badge._fit_host)
	return badge


## Inline on the face, or a pill on the corner when the button is too narrow to share.
func _fit_host() -> void:
	if _host == null or _host.size.x <= 0.0:
		return
	var corner := _host.size.x < CORNER_BELOW
	if corner != _corner:
		_set_corner.call_deferred()


## Decides from the button's size once layout has settled (it passes through narrow sizes while
## the dashboard is built).
func _set_corner() -> void:
	if _host == null or _host.size.x <= 0.0:
		return
	var on := _host.size.x < CORNER_BELOW
	if on == _corner:
		return
	_corner = on
	if on:
		for part: Control in [battery, _title]:
			_stack.remove_child(part)
			add_child(part)
		_stack.visible = false
		reparent(_host, false)
		z_index = 2  # Over the button's neighbours, like an unread badge.
		add_theme_constant_override("separation", 4)
		battery.custom_minimum_size = Vector2(28, 14)
		_title.add_theme_color_override("font_color", AppTheme.INK)
		_title.add_theme_constant_override("outline_size", 0)
		_title.add_theme_font_size_override("font_size", 13)
		_paint()
		_place_pill()
	else:
		for part: Control in [battery, _title]:
			remove_child(part)
			_stack.add_child(part)
		_stack.move_child(battery, 0)
		_stack.visible = true
		z_index = 0
		reparent(_inline, false)
		add_theme_constant_override("separation", 6)
		var height := _host.custom_minimum_size.y
		battery.custom_minimum_size = Vector2(44, 22) if height >= 70.0 else (Vector2(40, 20) if height >= 56.0 else Vector2(34, 17))
		_title.add_theme_color_override("font_color", Color.WHITE)
		_title.add_theme_constant_override("outline_size", 5)
		_title.add_theme_font_size_override("font_size", 14 if battery.custom_minimum_size.y >= 20.0 else 13)
		set_anchors_preset(Control.PRESET_TOP_LEFT)
		_paint()
	queue_redraw()


## The corner pill sits over the button's top-right corner, mostly above the face so the title
## stays clear.
func _place_pill() -> void:
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var width := get_combined_minimum_size().x
	offset_right = -10.0  # The pill's ends stick out 7 px: it stays over the button.
	offset_left = offset_right - width
	offset_top = -15.0
	offset_bottom = offset_top + 20.0


func _draw() -> void:
	if not _corner:
		return
	_pill.bg_color = AppTheme.PAPER
	_pill.border_color = AppTheme.INK
	_pill.set_border_width_all(2)
	_pill.set_corner_radius_all(11)
	_pill.anti_aliasing = true
	draw_style_box(_pill, Rect2(Vector2(-7, 0), size + Vector2(14, 0)))


func _build_button_face() -> void:
	var stack := VBoxContainer.new()  # The battery over its words: narrow, so the title keeps its room.
	_stack = stack
	stack.add_theme_constant_override("separation", 0)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battery.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(battery)
	_title = _face_label(14 if battery.custom_minimum_size.y >= 20.0 else 13)
	_title.add_theme_font_override("font", AppTheme.heading_font())
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stack.add_child(_title)
	_sub = _face_label(12)  # Unused on buttons; kept so both styles paint the same way.
	_sub.visible = false
	stack.add_child(_sub)
	add_child(stack)


func _face_label(font_size: int) -> Label:
	var l := AppTheme.label("", "", font_size, Color.WHITE)
	l.add_theme_color_override("font_outline_color", AppTheme.INK)
	l.add_theme_constant_override("outline_size", 5 if font_size >= 14 else 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_card() -> void:
	_panel = AppTheme.card("Row")
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_panel)
	_col = AppTheme.vbox(8)
	_panel.add_child(_col)
	_row = AppTheme.hbox(12)
	_col.add_child(_row)
	_row.add_child(battery)
	var words := AppTheme.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	_title = AppTheme.label("", "", 19)
	_title.add_theme_font_override("font", AppTheme.heading_font())
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_title)
	_sub = AppTheme.label("", "MutedLabel", 15)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_sub)
	_row.add_child(words)
	_upgrade = ProfileUi.colored_button("Go unlimited", AppTheme.GOLD, Color.WHITE, func() -> void: PlayPass.buy(UIRoot.current), 44)
	_upgrade.add_theme_font_size_override("font_size", 17)
	ProfileUi.slim_sides(_upgrade, 12)
	_upgrade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_upgrade.tooltip_text = "The Commander Pass: unlimited Ranked and Quick Matches."
	_row.add_child(_upgrade)


func _ready() -> void:
	ApiManager.play_pass_changed.connect(func(_pass: Dictionary) -> void: _sync())
	_sync(false)


## Card style on short screens: a smaller battery and no button.
func set_compact(on: bool) -> void:
	compact = on
	if style != "card":
		return
	battery.custom_minimum_size = Vector2(52, 26) if on else Vector2(68, 34)
	_title.add_theme_font_size_override("font_size", 17 if on else 19)
	_sub.add_theme_font_size_override("font_size", 14 if on else 15)
	_row.add_theme_constant_override("separation", 8 if on else 12)
	_paint()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _pending and is_visible_in_tree():
		_sync.call_deferred()
	elif what == NOTIFICATION_RESIZED and style == "card" and size.x > 0.0:
		var stacked := size.x < STACK_BELOW
		if stacked != _stacked:
			_stack_card.call_deferred(stacked)


## Narrow cards: Go unlimited goes under the words, full width, so they don't squeeze.
func _stack_card(stacked: bool) -> void:
	if stacked == _stacked:
		return
	_stacked = stacked
	_upgrade.reparent(_col if stacked else _row, false)


## Matches the battery to the play pass. Off screen it waits, so the change plays when it shows.
func _sync(animate := true) -> void:
	var pp := ApiManager.play_pass
	visible = PlayPass.shows_for(kind, pp)
	if not visible:
		_pending = true
		return
	if not is_visible_in_tree() and is_inside_tree():
		_pending = true
		_paint()
		return
	var left := PlayPass.left(pp)
	var total := PlayPass.limit(pp)
	var unlimited := PlayPass.unlimited(pp)
	if not _shown:
		# A new badge starts from what the player last saw, so a battle used meanwhile drains here.
		var start := PlayPass.shown_left if PlayPass.shown_left >= 0 and not unlimited else left
		battery.set_state(start, total, unlimited and start == left, false)
		_shown = true
		animate = true
	elif _pending:
		animate = true  # It changed while off screen: play it now.
	battery.set_state(left, total, unlimited, animate)
	_pending = false
	if not unlimited:
		_remember.call_deferred(left)  # After every badge built this frame has seen the old count.
	_paint()


func _remember(left: int) -> void:
	PlayPass.shown_left = left


func _paint() -> void:
	var pp := ApiManager.play_pass
	var left := PlayPass.left(pp)
	var total := PlayPass.limit(pp)
	var unlimited := PlayPass.unlimited(pp)
	var subscribed := PlayPass.subscribed(pp)
	var countdown := PlayPass.countdown(PlayPass.seconds_to_reset(pp))
	if style == "button":
		var empty := not unlimited and left <= 0
		_title.text = "Unlimited" if unlimited else (countdown if empty else ("Last one!" if left == 1 else "%d left" % left))
		if _corner:  # The pill: the battery and a number (or the recharge); the pass's bolt says enough.
			_title.text = "" if unlimited else (countdown if empty else str(left))
			_title.visible = _title.text != ""
			_place_pill.call_deferred()
		else:
			_title.visible = true  # "Unlimited" is the widest word: a size smaller keeps the title's room.
			_title.add_theme_font_size_override("font_size", 12 if unlimited else (14 if battery.custom_minimum_size.y >= 20.0 else 13))
		tooltip_text = _tooltip(left, total, unlimited, countdown)
		set_process(empty)
		return
	if subscribed:
		_title.text = "%s: unlimited battles" % str(pp.get("product", PlayPass.PRODUCT))
		var until := str(pp.get("until", "")) if pp.get("until") != null else ""
		_sub.text = "Ranked and Quick Matches never run out." + ((" Active until %s." % _date(until)) if until != "" else "")
	elif unlimited:
		_title.text = "Unlimited battles today"
		_sub.text = "Ranked and Quick Matches are free for everyone right now."
	elif left <= 0:
		_title.text = "Out of battle energy"
		_sub.text = "Your %s recharge in %s." % [PlayPass.battles(total), countdown]
	elif left == 1:
		_title.text = "Last free battle today!"
		_sub.text = "Recharges in %s." % countdown
	else:
		_title.text = "%d of %d free battles left today" % [left, total]
		_sub.text = ("Ranked and Quick Matches use one each." if left >= total else "Recharges in %s." % countdown)
	if compact:
		_sub.text = _sub.text.replace("Ranked and Quick Matches use one each.", "One per Ranked or Quick Match.")
	_title.add_theme_color_override("font_color", AppTheme.RED.darkened(0.15) if (not unlimited and left <= 0) else AppTheme.INK)
	_upgrade.visible = not subscribed and not unlimited and not compact
	set_process(not unlimited and left < total)


func _tooltip(left: int, total: int, unlimited: bool, countdown: String) -> String:
	if unlimited:
		return "Commander Pass: unlimited Ranked and Quick Matches."
	if left <= 0:
		return "Out of free online battles: your %s recharge in %s." % [PlayPass.battles(total), countdown]
	return "%s of %d free online battles left today (Ranked and Quick Matches)." % [left, total]


## "Nov 22" from an ISO date.
static func _date(iso: String) -> String:
	var unix := GameSession.parse_time(iso)
	if unix <= 0.0:
		return iso.left(10)
	var d := Time.get_datetime_dict_from_unix_time(int(unix))
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%s %d, %d" % [months[int(d["month"]) - 1], int(d["day"]), int(d["year"])]


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	_paint()  # The recharge countdown.


## A short card at the top of the screen when a match uses a battle (or gives one back, or the
## day's battles recharge), with the battery draining (or filling) from `before` to `after`.
class Toast:
	extends PanelContainer

	var _battery: BattleBattery
	var _after := 0
	var _total := 7

	func _init(before: int, after: int, total: int) -> void:
		_after = after
		_total = total
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := ProfileUi.box(AppTheme.PAPER, 18, 3)
		style.set_content_margin_all(10)
		style.content_margin_left = 14
		style.content_margin_right = 16
		style.shadow_color = Color(AppTheme.INK, 0.25)
		style.shadow_size = 6
		style.shadow_offset = Vector2(0, 3)
		add_theme_stylebox_override("panel", style)
		var row := AppTheme.hbox(10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		_battery = BattleBattery.new(Vector2(52, 26))
		_battery.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_battery.set_state(before, total, false, false)
		row.add_child(_battery)
		var words := AppTheme.vbox(0)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var heading := "Free battle used" if after < before else ("Battle given back" if after - before == 1 else "Battles recharged!")
		var head := AppTheme.label(heading, "", 18, AppTheme.INK)
		head.add_theme_font_override("font", AppTheme.heading_font())
		words.add_child(head)
		var line := "Last free battle today!" if after == 1 else ("%d left today" % after if after > 0 else "No free battles left today")
		words.add_child(AppTheme.label(line, "", 15, AppTheme.MUTED))
		row.add_child(words)

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 116)  # Under the HUD's top bar.
		grow_horizontal = Control.GROW_DIRECTION_BOTH
		modulate.a = 0.0
		var t := create_tween()
		t.tween_property(self, "modulate:a", 1.0, 0.2)
		t.tween_callback(func() -> void: _battery.set_state(_after, _total))
		t.tween_interval(2.8)
		t.tween_property(self, "modulate:a", 0.0, 0.35)
		t.tween_callback(queue_free)


## Shows the Toast on `layer` (a CanvasLayer or full-screen Control).
static func toast(layer: Node, before: int, after: int, total: int) -> Control:
	for old: Node in layer.get_children():
		if old is Toast:
			old.queue_free()
	var card := Toast.new(before, after, total)
	layer.add_child(card)
	return card
