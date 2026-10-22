class_name CommanderPassSheet
extends PanelContainer
## The Commander Pass: what it gives and, until pricing and store purchases are ready, "coming
## soon". Opened by the Upgrade and "Go unlimited" buttons through PlayPass.buy(), which runs the
## store's purchase flow instead once PlayPass.store_handler is set. Pass holders see when theirs
## runs until.
##
##     CommanderPassSheet.open(ui)

var ui: UIRoot
var ok_button: Button


static func open(root: UIRoot) -> CommanderPassSheet:
	var sheet := CommanderPassSheet.new()
	sheet.ui = root
	var view := root.get_viewport().get_visible_rect().size
	var side := view.x > view.y and view.y < 560.0
	ProfileUi.overlay(root, sheet, 820.0 if side else 480.0)
	return sheet


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var view := get_viewport().get_visible_rect().size
	var side := view.x > view.y and view.y < 560.0
	AppTheme.set_card_padding(self, UiScale.narrow(self) or side)
	var pp := PlayPass.state()
	var subscribed := PlayPass.subscribed(pp)
	var total := maxi(1, PlayPass.limit(pp))

	var columns := BoxContainer.new()
	columns.vertical = not side
	columns.add_theme_constant_override("separation", 18 if side else 12)
	add_child(columns)
	var head := AppTheme.vbox(8)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(head)
	var body := AppTheme.vbox(10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(body)

	var battery := BattleBattery.new(Vector2(140, 68) if side else Vector2(168, 82))
	battery.set_state(total, total, true, false)
	var stage := CenterContainer.new()
	stage.custom_minimum_size.y = 92.0 if side else 110.0
	stage.add_child(battery)
	head.add_child(stage)
	var product := AppTheme.label(str(pp.get("product", PlayPass.PRODUCT)).to_upper(), "", 15, AppTheme.BRONZE.darkened(0.2))
	product.add_theme_font_override("font", AppTheme.heading_font())
	product.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(product)
	var title := AppTheme.label("You're a Commander!" if subscribed else "Coming soon!", "HeadingLabel", 28 if side else 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(title)

	for perk: String in ["Unlimited Ranked Matches", "Unlimited Quick Matches and lobby games",
			"Play vs AI, rooms and rematches with friends stay free for everyone"]:
		body.add_child(_perk(perk, side))
	var note_text := "Pricing is on its way. Until then, your %d free online battles recharge every day at midnight." % total
	if subscribed:
		var until := str(pp.get("until", "")) if pp.get("until") != null else ""
		note_text = ("Your pass runs until %s. Battle on!" % PlayPassBadge._date(until)) if until != "" else "Your pass is active. Battle on!"
	var note := AppTheme.label(note_text, "MutedLabel", 16)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(note)
	ok_button = ProfileUi.colored_button("Got it", AppTheme.GOLD, Color.WHITE, ui.close_dialog, 50 if side else 56)
	ok_button.add_theme_font_size_override("font_size", 22)
	body.add_child(ok_button)


func _perk(text: String, side: bool) -> Control:
	var row := AppTheme.hbox(10)
	var tick := TileIcon.new("check", Vector2(26, 26) if side else Vector2(28, 28))
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tick)
	var words := AppTheme.label(text, "", 17 if side else 18)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	return row
