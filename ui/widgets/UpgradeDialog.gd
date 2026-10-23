class_name UpgradeDialog
extends PanelContainer
## "Out of battle energy": shown when a player without the Commander Pass has used today's free
## online battles and taps Ranked or Quick Match (or the server refused one, 402 daily_limit).
## The empty battery pulses; the free battles' recharge counts down; the Commander Pass pitch
## (unlimited Ranked and Quick Matches) has the Upgrade button (PlayPass.buy); and the ways to
## keep playing for free: Play vs AI and rooms with friends. Short landscape screens get two
## columns.
##
##     UpgradeDialog.open(ui, PlayPass.RANKED)

var ui: UIRoot
var kind := PlayPass.QUICK
var battery: BattleBattery
var upgrade_button: Button
var close_button: Button

var _countdown: Label
var _tick := 0.0


static func open(root: UIRoot, match_kind := PlayPass.QUICK) -> UpgradeDialog:
	var dialog := UpgradeDialog.new()
	dialog.ui = root
	dialog.kind = match_kind
	var view := root.get_viewport().get_visible_rect().size
	var side := view.x > view.y and view.y < 560.0
	ProfileUi.overlay(root, dialog, 860.0 if side else 500.0)
	return dialog


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var view := get_viewport().get_visible_rect().size
	var side := view.x > view.y and view.y < 560.0  # Landscape phones: two columns.
	var narrow := UiScale.narrow(self)
	AppTheme.set_card_padding(self, narrow or side)
	var pp := PlayPass.state()
	var total := PlayPass.limit(pp)

	var columns := BoxContainer.new()
	columns.vertical = not side
	columns.add_theme_constant_override("separation", 16 if side else 12)
	add_child(columns)
	var left_col := AppTheme.vbox(8 if side else 10)
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(left_col)
	var right_col := AppTheme.vbox(6 if side else 12)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.4 if side else 1.0  # The pitch's headline keeps to one line.
	columns.add_child(right_col)

	# The empty battery, pulsing red.
	battery = BattleBattery.new(Vector2(128, 62) if side or narrow else Vector2(150, 72))
	battery.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	battery.set_state(0, total, false, false)
	var stage := CenterContainer.new()
	stage.custom_minimum_size.y = 76.0 if side or narrow else 92.0
	stage.add_child(battery)
	left_col.add_child(stage)

	var title := AppTheme.label("Out of battle energy!", "HeadingLabel", 26 if side or narrow else 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_col.add_child(title)
	_countdown = AppTheme.label("", "", 18 if side else 19)
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_col.add_child(_countdown)
	var note := AppTheme.label("Ranked and Quick Matches use one battle each.", "MutedLabel", 15)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_col.add_child(note)

	right_col.add_child(AppTheme.dialog_body(_pitch(side)))  # Scrolls if a short screen must.
	upgrade_button = ProfileUi.colored_button("Upgrade", AppTheme.GOLD, Color.WHITE, func() -> void: PlayPass.buy(ui), 46 if side else 58)
	upgrade_button.add_theme_font_size_override("font_size", 22 if side else 24)
	upgrade_button.tooltip_text = "Get the Commander Pass: unlimited Ranked and Quick Matches."
	right_col.add_child(upgrade_button)

	var free_head := ProfileUi.eyebrow("Free anytime")
	free_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_col.add_child(free_head)
	var free_row := AppTheme.hbox(10)  # Side by side everywhere (phones: smaller words).
	var ai := ProfileUi.colored_button("Play vs AI", AppTheme.MINT if AppTheme.theme_id == UiThemes.DEFAULT else AppTheme.SUCCESS, Color.WHITE,
		func() -> void: ui.show_screen("ai_setup"), 42 if side else 48)
	var rooms_target := "rooms" if ui.has_screen("rooms") else "friends"
	var rooms := ProfileUi.colored_button("Rooms with friends", AppTheme.PURPLE if AppTheme.theme_id == UiThemes.DEFAULT else AppTheme.PRIMARY, Color.WHITE,
		func() -> void: ui.show_screen(rooms_target, {"back": "dashboard"}), 42 if side else 48)
	for b: Button in [ai, rooms]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16 if narrow else (17 if side else 19))
		ProfileUi.slim_sides(b, 8 if narrow else 10)
		free_row.add_child(b)
	right_col.add_child(free_row)
	close_button = AppTheme.button("Close", "Ghost", ui.close_dialog, 42 if side else 48)
	right_col.add_child(close_button)
	_paint()


## The Commander Pass pitch: the glowing battery and what it gives.
func _pitch(side: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := ProfileUi.box(Color("fff4cf"), 18, 3, AppTheme.GOLD.darkened(0.35))
	style.set_content_margin_all(10 if side else 12)
	panel.add_theme_stylebox_override("panel", style)
	var row := AppTheme.hbox(12)
	panel.add_child(row)
	var glow := BattleBattery.new(Vector2(64, 32) if side else Vector2(76, 38))
	glow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var limit := maxi(1, PlayPass.limit())
	glow.set_state(limit, limit, true, false)
	row.add_child(glow)
	var words := AppTheme.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := AppTheme.label(str(PlayPass.state().get("product", PlayPass.PRODUCT)).to_upper(), "", 14, AppTheme.BRONZE.darkened(0.25))
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	words.add_child(name_label)
	var line := AppTheme.label("Unlimited Ranked and Quick Matches", "", 19 if side else 20, Color("1d1736"))
	line.add_theme_font_override("font", AppTheme.heading_font())
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(line)
	var more := AppTheme.label("No battery to watch: play online as much as you like, every day.", "", 14 if side else 15, Color("5c5470"))
	more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(more)
	row.add_child(words)
	return panel


func _paint() -> void:
	var pp := PlayPass.state()
	var seconds := PlayPass.seconds_to_reset(pp)
	var total := PlayPass.limit(pp)
	if PlayPass.left(pp) > 0 or PlayPass.unlimited(pp):
		_countdown.text = "Your free battles are back. Go get 'em!"
		battery.set_state(PlayPass.left(pp), total, PlayPass.unlimited(pp))
		return
	if seconds > 0:
		_countdown.text = "Your %s recharge in %s." % [PlayPass.battles(total, true), PlayPass.countdown(seconds)]
	else:
		_countdown.text = "Your %s recharge at midnight." % PlayPass.battles(total, true)


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		_paint()
