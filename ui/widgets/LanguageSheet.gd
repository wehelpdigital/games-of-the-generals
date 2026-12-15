class_name LanguageSheet
extends PanelContainer
## Settings → Language: Automatic (the device's language) or one of Lang.LANGUAGES, each written in
## its own language, two to a row. Picking one switches the game at once (UIRoot.apply_language).
##
##     LanguageSheet.open(ui)

var ui: UIRoot


static func open(root: UIRoot) -> void:
	var sheet := LanguageSheet.new()
	sheet.ui = root
	ProfileUi.overlay(root, sheet, 560.0)


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var short := AppTheme.short_screen(self)
	AppTheme.set_card_padding(self, short or UiScale.narrow(self))
	var box := AppTheme.vbox(10 if short else 14)
	add_child(box)
	var head := AppTheme.hbox(10)
	var title := ProfileUi.heading("Language", 24 if short else 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(ProfileUi.close_x(ui.close_dialog, 40 if short else 44))
	box.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	var codes: Array[String] = [""]
	for entry: Array in Lang.LANGUAGES:
		codes.append(entry[0])
	for code: String in codes:
		var picked := code == Lang.chosen
		var b := AppTheme.button(Lang.label(code), "Primary" if picked else "Ghost", _pick.bind(code), 46 if short else 50)
		b.name = "Lang_" + (code if code != "" else "auto")
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # Each language in its own words.
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	box.add_child(ProfileUi.wrap("Player names, chat and the names of ranks, cards and shop items stay as they are.",
		15 if short else 16, AppTheme.MUTED))


func _pick(code: String) -> void:
	ui.close_dialog()
	if code != Lang.chosen:
		ui.apply_language(code)
