class_name PasswordDialog
extends PanelContainer
## Settings → Change password, or Set a password on an account made with Google or Steam (so it can
## sign in with its username or email and this password on any device): the current password (when
## the account has one), the new one twice, then ApiManager.change_password.
##
##     PasswordDialog.open(ui)

var ui: UIRoot
var current_field: LineEdit
var new_field: LineEdit
var confirm_field: LineEdit
var save_button: Button
var cancel_button: Button
var error_label: Label


static func open(root: UIRoot) -> PasswordDialog:
	var dialog := PasswordDialog.new()
	dialog.ui = root
	ProfileUi.overlay(root, dialog, 520.0)
	return dialog


static func has_password() -> bool:
	return bool(ApiManager.user.get("has_password", true))


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var short := AppTheme.short_screen(self)
	AppTheme.set_card_padding(self, short or UiScale.narrow(self))
	var box := AppTheme.vbox(8 if short else 12)
	add_child(box)
	var title := ProfileUi.heading("Change your password" if has_password() else "Set a password", 24 if short else 28)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	if not has_password():
		box.add_child(ProfileUi.wrap("Then sign in with your username or email and this password on any device: phone, computer or Steam.", 15 if short else 17, AppTheme.MUTED))
	var fields: Array[LineEdit] = []
	if has_password():
		current_field = AppTheme.field("Current password", true)
		fields.append(current_field)
	new_field = AppTheme.field("New password (8+ characters)", true)
	confirm_field = AppTheme.field("New password again", true)
	fields.append_array([new_field, confirm_field])
	for f: LineEdit in fields:
		f.custom_minimum_size.y = 46 if short else 52
		f.text_changed.connect(func(_text: String) -> void: _show_error(""))
		f.text_submitted.connect(func(_text: String) -> void: _save())
		box.add_child(f)

	error_label = AppTheme.label("", "", 16, AppTheme.RED)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.visible = false
	box.add_child(error_label)

	var row := AppTheme.hbox(10)
	cancel_button = AppTheme.button("Cancel", "Ghost", func() -> void: ui.close_dialog(), 46 if short else 52)
	save_button = AppTheme.button("Save", "Primary", _save, 46 if short else 52)
	for b: Button in [cancel_button, save_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	box.add_child(row)


func _save() -> void:
	if save_button.disabled:
		return
	if current_field and current_field.text == "":
		_show_error("Type your current password.")
		return
	if new_field.text.length() < 8:
		_show_error("Use 8 characters or more.")
		return
	if new_field.text != confirm_field.text:
		_show_error("The new passwords don't match.")
		return
	save_button.disabled = true
	cancel_button.disabled = true
	var res: Dictionary = await ApiManager.change_password(current_field.text if current_field else "", new_field.text, confirm_field.text)
	if not is_instance_valid(save_button):
		return
	save_button.disabled = false
	cancel_button.disabled = false
	if not res.ok:
		_show_error(str(res.error) if str(res.error) != "" else "Couldn't save it. Please try again.")
		return
	ui.close_dialog()
	ui.toast("Password saved.", AppTheme.MINT)


func _show_error(text: String) -> void:
	error_label.text = text
	error_label.visible = text != ""
