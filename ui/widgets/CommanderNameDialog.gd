class_name CommanderNameDialog
extends PanelContainer
## "Choose your commander name": offered once, right after Continue with Google (or Steam) made a new
## account with a name taken from the Google (or Steam) profile. Pre-filled with that name; Save
## renames the account (ApiManager.change_username, allowed once on such accounts), "Keep this one"
## closes. Landscape phones get a slimmer heading and padding so the card stays clear of the
## keyboard's half.
##
##     CommanderNameDialog.open(ui, str(ApiManager.user.username))
##     CommanderNameDialog.open(ui, str(ApiManager.user.username), "Steam")

const NAME_RULE := "^[A-Za-z0-9_-]{3,20}$"

var ui: UIRoot
var field: LineEdit
var save_button: Button
var keep_button: Button
var error_label: Label

var _start_name := ""
var _source := "Google"  # Whose profile the name came from.


static func open(root: UIRoot, current_name: String, source := "Google") -> CommanderNameDialog:
	var dialog := CommanderNameDialog.new()
	dialog.ui = root
	dialog._start_name = current_name
	dialog._source = source
	ProfileUi.overlay(root, dialog, 520.0 if AppTheme.short_screen(root) else 500.0)
	return dialog


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var short := AppTheme.short_screen(self)
	AppTheme.set_card_padding(self, short or UiScale.narrow(self))
	var box := AppTheme.vbox(8 if short else 12)
	add_child(box)

	var head := AppTheme.hbox(10)
	var icon := TileIcon.new("shield", Vector2(34, 34) if short else Vector2(40, 40))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(icon)
	var title := ProfileUi.heading("Choose your commander name", 24 if short else 28)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	box.add_child(head)

	var note := ProfileUi.wrap(Lang.t("Other players see this name. We made it from your %s name: keep it, or pick your own now (3–20 letters, numbers, - or _).") % _source, 15 if short else 17, AppTheme.MUTED)
	box.add_child(note)

	field = AppTheme.field("Commander name")
	field.text = _start_name
	field.max_length = 20
	field.custom_minimum_size.y = 46 if short else 52
	field.text_submitted.connect(func(_text: String) -> void: _save())
	field.text_changed.connect(func(_text: String) -> void: _show_error(""))
	box.add_child(field)

	error_label = AppTheme.label("", "", 16, AppTheme.RED)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.visible = false
	box.add_child(error_label)

	var row := AppTheme.hbox(10)
	keep_button = AppTheme.button("Keep this one", "Ghost", _keep, 46 if short else 52)
	save_button = AppTheme.button("Save", "Primary", _save, 46 if short else 52)
	for b: Button in [keep_button, save_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	box.add_child(row)


func _keep() -> void:
	ui.close_dialog()


func _save() -> void:
	if save_button.disabled:
		return
	var wanted := field.text.strip_edges()
	if wanted == _start_name:
		_keep()  # Nothing changed: keep the name (and the one free change).
		return
	if not RegEx.create_from_string(NAME_RULE).search(wanted):
		_show_error("Use 3–20 letters, numbers, - or _ (no spaces).")
		return
	save_button.disabled = true
	keep_button.disabled = true
	var res: Dictionary = await ApiManager.change_username(wanted)
	if not is_instance_valid(save_button):
		return
	save_button.disabled = false
	keep_button.disabled = false
	if not res.ok:
		_show_error(str(res.error))
		return
	ui.close_dialog()
	ui.toast(Lang.t("You're %s now. Good luck, Commander!") % ApiManager.user.get("username", wanted), AppTheme.MINT)


func _show_error(text: String) -> void:
	error_label.text = text
	error_label.visible = text != ""
