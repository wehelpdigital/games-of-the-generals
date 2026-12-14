class_name RatePrompt
extends PanelContainer
## The card that asks for a Google Play rating (RateApp decides when): a star, a line about why a
## rating helps, then Rate on Google Play, Not now and Don't ask again. Android's back button and the
## X are Not now.
##
##     RatePrompt.open(ui)

var ui: UIRoot


static func open(root: UIRoot) -> void:
	var card := RatePrompt.new()
	card.ui = root
	ProfileUi.overlay(root, card, 460.0)


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var short := AppTheme.short_screen(self)
	AppTheme.set_card_padding(self, short or UiScale.narrow(self))
	var box := AppTheme.vbox(10 if short else 14)
	add_child(box)
	var head := AppTheme.hbox(10)
	var star := TileIcon.new("star", Vector2(34, 34) if short else Vector2(40, 40))
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(star)
	var title := ProfileUi.heading("Rate Salpakan Tactics!", 24 if short else 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(ProfileUi.close_x(_later, 40 if short else 44))
	box.add_child(head)
	box.add_child(ProfileUi.wrap("Thanks for playing! If you have a minute, a rating on Google Play helps other "
		+ "players find the game, and tells us what to make better.", 16 if short else 17, AppTheme.MUTED))
	var rate := AppTheme.button("Rate on Google Play", "Primary", func() -> void:
		ui.close_dialog()
		RateApp.answer(ui, true), 50 if short else 56)
	rate.name = "RateButton"
	box.add_child(rate)
	var row := AppTheme.hbox(10)
	var later := AppTheme.button("Not now", "Ghost", _later, 44 if short else 48)
	later.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(later)
	var never := AppTheme.button("Don't ask again", "Ghost", func() -> void:
		ui.close_dialog()
		RateApp.answer(ui, false, true), 44 if short else 48)
	never.name = "NeverButton"
	never.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	never.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(never)
	box.add_child(row)


func _later() -> void:
	ui.close_dialog()
