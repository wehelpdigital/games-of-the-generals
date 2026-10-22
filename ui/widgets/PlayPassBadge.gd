class_name PlayPassBadge
extends HBoxContainer
## Today's free online battles where online play starts: the BattleBattery with words beside it,
## kept in sync with ApiManager.play_pass. Hidden for guests, when the server sends no play pass,
## and when this kind of match is free (or the limit is off) for a player without the pass.
##
## Styles:
##   "button"  on a play button's face, white words with an ink outline: "5 left", "Last one!",
##             "0 left" over the recharge countdown, "Unlimited" for the Commander Pass.
##   "card"    a row for the Lobby and Ranked screens: "5 of 7 free battles left today", when they
##             recharge, and a "Go unlimited" button (PlayPass.buy) for players without the pass.
##
## A battery that comes into view after a battle was used (back home after a match) drains it then,
## so the player sees it go.
##
##     PlayPassBadge.attach(ranked_button, PlayPass.RANKED)
##     box.add_child(PlayPassBadge.new(PlayPass.QUICK, "card"))

var kind := PlayPass.QUICK
var style := "button"
var compact := false  ## Card style on short screens: a slimmer row without the button.
var battery: BattleBattery

var _title: Label
var _sub: Label
var _upgrade: Button
var _row: HBoxContainer
var _panel: PanelContainer
var _pending := true  # A change waiting for the badge to be on screen.
var _shown := false  # The battery has shown a real count.
var _tick := 0.0


func _init(match_kind := PlayPass.QUICK, badge_style := "button", battery_size := Vector2.ZERO) -> void:
	kind = match_kind
	style = badge_style
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6 if style == "button" else 12)
	if battery_size == Vector2.ZERO:
		battery_size = Vector2(46, 23) if style == "button" else Vector2(68, 34)
	battery = BattleBattery.new(battery_size)
	battery.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if style == "card":
		_build_card()
	else:
		_build_button_face()


## Puts a badge on a ProfileUi.play_button's face, right of its title. Returns the badge.
static func attach(button: Button, match_kind: String) -> PlayPassBadge:
	var badge := PlayPassBadge.new(match_kind, "button", Vector2(46, 23) if button.custom_minimum_size.y >= 60.0 else Vector2(40, 20))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for child: Node in button.get_children():
		if child is HBoxContainer:
			child.add_child(badge)
			return badge
	button.add_child(badge)
	return badge


func _build_button_face() -> void:
	add_child(battery)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = _face_label(15)
	_title.add_theme_font_override("font", AppTheme.heading_font())
	words.add_child(_title)
	_sub = _face_label(12)
	words.add_child(_sub)
	add_child(words)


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
	_row = AppTheme.hbox(12)
	_panel.add_child(_row)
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
	_title.add_theme_font_size_override("font_size", 16 if on else 19)
	_sub.add_theme_font_size_override("font_size", 13 if on else 15)
	_row.add_theme_constant_override("separation", 8 if on else 12)
	_paint()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _pending and is_visible_in_tree():
		_sync.call_deferred()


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
		_title.text = "Unlimited" if unlimited else ("Last one!" if left == 1 else "%d left" % left)
		_sub.text = ("back in " + countdown) if (not unlimited and left <= 0) else ""
		_sub.visible = _sub.text != ""
		tooltip_text = _tooltip(left, total, unlimited, countdown)
		set_process(_sub.visible)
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


## A short card at the top of the screen when a match uses a battle (or gives one back), with the
## battery draining (or filling) from `before` to `after`.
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
		var head := AppTheme.label("Free battle used" if after < before else "Battle given back", "", 18)
		head.add_theme_font_override("font", AppTheme.heading_font())
		words.add_child(head)
		var line := "Last free battle today!" if after == 1 else ("%d left today" % after if after > 0 else "No free battles left today")
		words.add_child(AppTheme.label(line, "MutedLabel", 15))
		row.add_child(words)

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 70)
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
