class_name BracketPicker
extends VBoxContainer
## "Who to face" for Quick Match: any level (fastest), players near your level, or one band of
## levels (Enlisted, Junior Officers, Senior Officers, Generals). Bands wholly below your own level
## aren't offered. The choice is remembered (ui setting SETTING). Goes in GameOptions.ask's
## "extra" slot; the server keeps the same rules (App\Social\LevelBrackets).
##
##     var who := BracketPicker.new(ui)
##     GameOptions.ask(ui, {"title": "Quick Match", "extra": who}, func(mode: String) -> void:
##         Social.quick_match(mode, BracketPicker.saved(ui)))

const SETTING := "quick_bracket"
const ANY := "any"
const NEAR_LEVELS := 2
## key, title, lowest tier, highest tier (-1 for any / near), a short line about who it takes.
const OPTIONS := [
	["any", "Any level", -1, -1, "Anyone online. The fastest match."],
	["near", "Near my level", -1, -1, "Players within 2 levels of you, either way."],
	["enlisted", "Enlisted", 0, 1, "Private and Sergeant."],
	["junior", "Junior Officers", 2, 4, "Second Lieutenant to Captain."],
	["senior", "Senior Officers", 5, 7, "Major to Colonel."],
	["generals", "Generals", 8, 12, "Brigadier General and up."],
]

var ui: UIRoot
var _choice := ANY
var _buttons: Dictionary = {}
var _range: HBoxContainer
var _about: Label


func _init(root: UIRoot = null) -> void:
	ui = root
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_choice = saved(ui)
	if not allowed(_choice, Profile.tier()):
		_choice = ANY
	add_child(ProfileUi.eyebrow("Who to face", AppTheme.BLUE))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	add_child(flow)
	for option: Array in OPTIONS:
		if not allowed(option[0], Profile.tier()):
			continue
		var b := ProfileUi.small_button(option[1], "Ghost", _pick.bind(option[0]), 40)
		b.tooltip_text = option[4]
		_buttons[option[0]] = b
		flow.add_child(b)
	var line := AppTheme.hbox(8)
	_range = AppTheme.hbox(4)
	_range.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_range)
	_about = ProfileUi.wrap("", 15, AppTheme.MUTED)
	_about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_about)
	add_child(line)
	_paint()


## The chosen bracket key ("any", "near", "enlisted", "junior", "senior" or "generals").
func bracket() -> String:
	return _choice


## The bracket last chosen on this device ("any" when none).
static func saved(root: UIRoot) -> String:
	return str(root.setting(SETTING, ANY)) if root else ANY


static func title_of(key: String) -> String:
	for option: Array in OPTIONS:
		if option[0] == key:
			return option[1]
	return "Any level"


## A band wholly below your own level isn't offered (no farming newer players).
static func allowed(key: String, tier: int) -> bool:
	for option: Array in OPTIONS:
		if option[0] == key:
			return int(option[3]) < 0 or int(option[3]) >= tier
	return false


## The lowest and highest level a bracket takes for a player at `tier` ([-1, -1] for any).
static func span(key: String, tier: int) -> Array:
	if key == "near":
		return [maxi(0, tier - NEAR_LEVELS), mini(PlayerRanks.MAX_TIER, tier + NEAR_LEVELS)]
	for option: Array in OPTIONS:
		if option[0] == key:
			return [int(option[2]), int(option[3])]
	return [-1, -1]


func _pick(key: String) -> void:
	_choice = key
	if ui:
		ui.set_setting(SETTING, key)
	_paint()


func _paint() -> void:
	for key: String in _buttons:
		(_buttons[key] as Button).theme_type_variation = "AccentButton" if key == _choice else "GhostButton"
	ProfileUi.clear(_range)
	var levels := span(_choice, Profile.tier())
	if int(levels[0]) >= 0:
		_range.add_child(RankInsignia.new(int(levels[0]), 26))
		if int(levels[1]) != int(levels[0]):
			_range.add_child(AppTheme.label("to", "MutedLabel", 14))
			_range.add_child(RankInsignia.new(int(levels[1]), 26))
	_range.visible = _range.get_child_count() > 0
	for option: Array in OPTIONS:
		if option[0] == _choice:
			var wait := "" if _choice == ANY else Lang.t(" Can take longer; you can widen it while you wait.")
			_about.text = Lang.t(str(option[4])) + wait
