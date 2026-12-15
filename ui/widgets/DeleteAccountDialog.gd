class_name DeleteAccountDialog
extends PanelContainer
## "Delete your account?" (Settings → Delete account): what goes, the username to type out and,
## for accounts made with a password, the password; Delete for good calls ApiManager.delete_account,
## which signs out, and the game goes home. The website's /delete-account does the same.
##
##     DeleteAccountDialog.open(ui)

var ui: UIRoot
var name_field: LineEdit
var password_field: LineEdit
var delete_button: Button
var cancel_button: Button
var error_label: Label


static func open(root: UIRoot) -> DeleteAccountDialog:
	var dialog := DeleteAccountDialog.new()
	dialog.ui = root
	ProfileUi.overlay(root, dialog, 520.0)
	return dialog


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var short := AppTheme.short_screen(self)
	AppTheme.set_card_padding(self, short or UiScale.narrow(self))
	var box := AppTheme.vbox(8 if short else 12)
	add_child(box)

	var title := ProfileUi.heading("Delete your account?", 24 if short else 28)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var username := str(ApiManager.user.get("username", ""))
	box.add_child(ProfileUi.wrap("Everything goes, for good: your rank, credits, items and powerups (bought ones too), friends, guild, messages and matches. It can't be undone.", 15 if short else 17, AppTheme.MUTED))

	box.add_child(ProfileUi.wrap(Lang.t("Type your username, %s, to confirm:") % username, 16 if short else 17))
	name_field = AppTheme.field("Your username")
	name_field.custom_minimum_size.y = 46 if short else 52
	name_field.text_changed.connect(func(_text: String) -> void: _show_error(""))
	box.add_child(name_field)

	if bool(ApiManager.user.get("delete_needs_password", true)):
		password_field = AppTheme.field("Your password", true)
		password_field.custom_minimum_size.y = 46 if short else 52
		password_field.text_changed.connect(func(_text: String) -> void: _show_error(""))
		password_field.text_submitted.connect(func(_text: String) -> void: _delete())
		box.add_child(password_field)
	else:
		name_field.text_submitted.connect(func(_text: String) -> void: _delete())

	error_label = AppTheme.label("", "", 16, AppTheme.RED)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.visible = false
	box.add_child(error_label)

	var row := AppTheme.hbox(10)
	cancel_button = AppTheme.button("Cancel", "Ghost", func() -> void: ui.close_dialog(), 46 if short else 52)
	delete_button = AppTheme.button("Delete for good", "Danger", _delete, 46 if short else 52)
	for b: Button in [cancel_button, delete_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	box.add_child(row)


func _delete() -> void:
	if delete_button.disabled:
		return
	var typed := name_field.text.strip_edges()
	if typed.to_lower() != str(ApiManager.user.get("username", "")).to_lower():
		_show_error("Type your username exactly as it is.")
		return
	var password := password_field.text if password_field else ""
	if password_field and password == "":
		_show_error("Type your password too.")
		return
	delete_button.disabled = true
	cancel_button.disabled = true
	var res: Dictionary = await ApiManager.delete_account(typed, password)
	if not is_instance_valid(delete_button):
		return
	delete_button.disabled = false
	cancel_button.disabled = false
	if not res.ok:
		_show_error(str(res.error) if str(res.error) != "" else "Couldn't delete the account. Please try again.")
		return
	ui.close_dialog()
	ui.home()
	ui.toast("Your account was deleted. Thanks for playing.", AppTheme.INK)


func _show_error(text: String) -> void:
	error_label.text = text
	error_label.visible = text != ""
