class_name ThemeTrialBar
extends PanelContainer
## The bar along the bottom while an interface theme is tried on (UIRoot.try_ui_theme): which
## theme it is, Go back, and Keep it, or Buy when the player doesn't own it yet. It stays over
## every screen until one is chosen.

const MAX_WIDTH := 480.0

var _ui: UIRoot
var _id := ""
var _buying := false
var _main: Button


func _init(ui_root: UIRoot, theme_id: String) -> void:
	_ui = ui_root
	_id = theme_id
	var style := AppTheme.get_theme().get_stylebox("panel", "CardPanel").duplicate() as StyleBoxFlat
	style.set_content_margin_all(14)
	add_theme_stylebox_override("panel", style)
	var box := AppTheme.vbox(10)
	add_child(box)
	var title := AppTheme.label("Trying on: %s" % UiThemes.display_name(theme_id), "", 20)
	title.add_theme_font_override("font", AppTheme.heading_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var row := AppTheme.hbox(10)
	var back := AppTheme.button("Go back", "Ghost", func() -> void: _ui.end_ui_theme_trial(false), 48)
	back.add_theme_font_size_override("font_size", roundi(18 * AppTheme.display_scale()))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(back)
	_main = AppTheme.button("", "Success", _on_main, 48)
	_main.add_theme_font_size_override("font_size", roundi(18 * AppTheme.display_scale()))
	_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_main)
	box.add_child(row)
	_refresh()


func _ready() -> void:
	Loadout.shop_updated.connect(_refresh)
	get_viewport().size_changed.connect(_place)
	_place()
	AppTheme.pop_in(self)


## Bottom centre, at most MAX_WIDTH wide (all but a margin on phones), as tall as its content.
func _place() -> void:
	var width := minf(MAX_WIDTH, get_viewport_rect().size.x - 24.0)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -width / 2.0
	offset_right = width / 2.0
	offset_top = -16.0
	offset_bottom = -16.0
	grow_vertical = Control.GROW_DIRECTION_BEGIN  # Grows up from the bottom margin to fit.


func _refresh() -> void:
	if Loadout.owns("ui_theme", _id):
		_main.theme_type_variation = "SuccessButton"
		EconomyUi.coin_button_text(_main, "Keep it")
	elif not ApiManager.is_logged_in():
		_main.theme_type_variation = "SecondaryButton"
		EconomyUi.coin_button_text(_main, "Log in to buy")
	else:
		_main.theme_type_variation = "PrimaryButton"  # Before the words: the coin text takes its look.
		EconomyUi.coin_button_text(_main, "Buy  ·  %s %s" % [EconomyUi.COIN, AppTheme.num(Loadout.price("ui_theme", _id))])
	_main.disabled = _buying


func _on_main() -> void:
	if Loadout.owns("ui_theme", _id):
		_ui.end_ui_theme_trial(true)
	elif not ApiManager.is_logged_in():
		_ui.require_login("shop")
	elif not _buying:
		_buying = true
		_refresh()
		var res: Dictionary = await Loadout.buy("ui_theme", _id)
		_buying = false
		if not is_inside_tree():
			return
		if res.ok:
			_ui.toast("Unlocked %s!" % UiThemes.display_name(_id), AppTheme.MINT)
			_ui.end_ui_theme_trial(true)
		else:
			_ui.toast(str(res.get("error", "")) if str(res.get("error", "")) != "" else "Not enough credits.", AppTheme.RED)
			_refresh()
