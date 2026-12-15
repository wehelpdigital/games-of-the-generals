extends Screen
## Log in or create an account. Afterwards it continues to `args.next` (default: title).
## In the browser, once the server has it set up, "Continue with Google" sits above the form with an
## "or" line (GoogleSignIn); in the Steam build "Continue with Steam" does (SteamApp). `args.error`
## opens it with a message (a Google sign-in that failed). `args.invite` (Social.link_preview) says
## who invited this player: a friend's link brought them here, and logging in takes them to the table.
## Short landscape screens (phones) get slimmer rows, so logging in fits without scrolling.

var _card: PanelContainer
var _box: VBoxContainer
var _mode := "login"
var _next := "title"
var _tabs: Array[Button] = []
var _google: VBoxContainer  # The Google and Steam buttons and the "or" line under them.
var _google_button: Button
var _steam_button: Button
var _username: LineEdit
var _email: LineEdit
var _password: LineEdit
var _confirm: LineEdit
var _error: Label
var _submit: Button
var _forgot: Button  # Log in: "Forgot your password?", which opens the website's reset page.
var _help: Button  # Help & support (SupportSheet), for players who can't log in: answered by email.
var _back: Button
var _compact := false
var _invite: PanelContainer  # "<friend> invited you to a game!" over the form.
var _invite_line: Label
var _invite_hint: Label


func _ready() -> void:
	_card = AppTheme.card()
	_box = AppTheme.vbox(12)
	_card.add_child(_box)
	_build_invite()

	var tabs := AppTheme.hbox(8)
	for mode: String in ["login", "register"]:
		var tab := AppTheme.button("Log in" if mode == "login" else "Sign up", "Ghost", func() -> void: _set_mode(mode), 48)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tabs.append(tab)
		tabs.add_child(tab)
	_box.add_child(tabs)

	_google = AppTheme.vbox(12)
	_google.add_child(GoogleSignIn.or_divider())
	_box.add_child(_google)

	_username = AppTheme.field("Username or email")
	_email = AppTheme.field("Email")
	_password = AppTheme.field("Password (8+ characters)", true)
	_confirm = AppTheme.field("Confirm password", true)
	for f: LineEdit in [_username, _email, _password, _confirm]:
		f.text_submitted.connect(func(_t: String) -> void: _submit_form())
		_box.add_child(f)

	_error = AppTheme.label("", "", 17, AppTheme.RED)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_error)
	_submit = AppTheme.button("Log in", "Primary", _submit_form, 60)
	_box.add_child(_submit)
	_forgot = AppTheme.button("Forgot your password?", "Ghost", func() -> void: OS.shell_open(ApiManager.base_url + "/forgot-password"), 44)
	_forgot.add_theme_font_size_override("font_size", 16)
	_box.add_child(_forgot)
	_help = AppTheme.button("Help & support", "Ghost", func() -> void: SupportSheet.open(ui), 44)
	_help.add_theme_font_size_override("font_size", 16)
	_box.add_child(_help)
	_back = AppTheme.button("Back", "Ghost", func() -> void: ui.home(), 48)
	_box.add_child(_back)
	add_child(AppTheme.centered(_card, 440))
	_fit()
	_set_mode("login")
	ServerConfig.changed.connect(_refresh_google)  # The server's google_login can arrive after this is built.
	get_viewport().size_changed.connect(_fit)


func open(args: Dictionary) -> void:
	_next = args.get("next", "home")
	if args.has("mode"):
		_set_mode(str(args["mode"]))  # "login" or "register" (e.g. from "Sign up free").
	_fit()
	_refresh_google()
	_show_error(str(args.get("error", "")))
	_show_invite(args.get("invite", {}))
	_password.text = ""
	_confirm.text = ""
	AppTheme.hide_secret(_password)
	AppTheme.hide_secret(_confirm)
	AppTheme.pop_in(_card)


## Slimmer rows and padding on short landscape screens; the Google button is rebuilt to match.
func _fit() -> void:
	var compact := AppTheme.short_screen(self)
	if compact == _compact and _google_button != null:
		return
	_compact = compact
	_box.add_theme_constant_override("separation", 8 if compact else 12)
	_google.add_theme_constant_override("separation", 8 if compact else 12)
	AppTheme.set_card_padding(_card, compact)
	for tab in _tabs:
		tab.custom_minimum_size.y = 42 if compact else 48
	for f: LineEdit in [_username, _email, _password, _confirm]:
		f.custom_minimum_size.y = 44 if compact else 52
	_submit.custom_minimum_size.y = 50 if compact else 60
	_back.custom_minimum_size.y = 42 if compact else 48
	_invite_hint.visible = not compact  # Phones in landscape: just who invited them.
	if _google_button != null:
		_google_button.queue_free()
		_steam_button.queue_free()
	_google_button = GoogleSignIn.button(_continue_with_google, 44 if compact else 52)
	_steam_button = SteamApp.button(_continue_with_steam, 44 if compact else 52)
	_google.add_child(_google_button)
	_google.move_child(_google_button, 0)
	_google.add_child(_steam_button)
	_google.move_child(_steam_button, 1)
	_refresh_google()


func _build_invite() -> void:
	_invite = AppTheme.card("Row")
	_invite.visible = false
	var row := AppTheme.hbox(10)
	var glyph := TileIcon.new("users", Vector2(34, 34))
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)
	var words := AppTheme.vbox(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_invite_line = AppTheme.label("", "", 19, AppTheme.INK)
	_invite_line.add_theme_font_override("font", AppTheme.heading_font())
	_invite_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_invite_line)
	_invite_hint = ProfileUi.wrap("Sign up free, or log in, and you'll sit down at their table.", 15, AppTheme.MUTED)
	words.add_child(_invite_hint)
	row.add_child(words)
	_invite.add_child(row)
	_box.add_child(_invite)


func _show_invite(invite: Variant) -> void:
	var host: Variant = (invite as Dictionary).get("host") if invite is Dictionary else null
	_invite.visible = host is Dictionary
	if host is Dictionary:
		_invite_line.text = Lang.t("%s invited you to a game!") % str((host as Dictionary).get("username", Lang.t("A friend")))


func _refresh_google() -> void:
	var google := GoogleSignIn.available()
	var steam := SteamApp.available()
	_google.visible = google or steam
	if _google_button != null:
		_google_button.visible = google
		_google_button.disabled = false
		_steam_button.visible = steam
		_steam_button.disabled = false


func _continue_with_google() -> void:
	var b := _google_button
	b.disabled = true  # The page is leaving for Google (back again in a moment if it doesn't).
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if is_instance_valid(b):
			b.disabled = false)
	_show_error("")
	if GoogleSignIn.in_app():
		ui.toast("Sign in with Google in your browser, then come back here.")
	GoogleSignIn.start()


func _continue_with_steam() -> void:
	_steam_button.disabled = true
	_show_error("")
	var res: Dictionary = await SteamApp.continue_with_steam(ui)
	if is_instance_valid(_steam_button):
		_steam_button.disabled = false
	if not res.ok:
		_show_error(str(res.error) if str(res.error) != "steam_ticket" else "Steam couldn't confirm who you are. Is Steam running?")


func _set_mode(mode: String) -> void:
	_mode = mode
	var register := mode == "register"
	_username.placeholder_text = "Username (3–20 letters, numbers, - or _)" if register else "Username or email"
	_email.visible = register
	_confirm.visible = register
	_submit.text = "Create account" if register else "Log in"
	_forgot.visible = not register
	_show_error("")
	for i in _tabs.size():
		_tabs[i].theme_type_variation = ("AccentButton" if (i == 0) == (mode == "login") else "GhostButton")


func _submit_form() -> void:
	if _submit.disabled:
		return
	var name_text := _username.text.strip_edges()
	if name_text == "" or _password.text == "":
		_show_error("Fill in your username and password.")
		return
	if _mode == "register" and _password.text != _confirm.text:
		_show_error("The passwords don't match.")
		return
	_submit.disabled = true
	_show_error("")
	var res: Dictionary
	if _mode == "register":
		res = await ApiManager.register(name_text, _email.text.strip_edges(), _password.text, _confirm.text)
	else:
		res = await ApiManager.login(name_text, _password.text)
	_submit.disabled = false
	if not res.ok:
		_show_error(res.error)
		return
	ui.toast(Lang.t("Welcome, %s!") % ApiManager.user.get("username", "General"), AppTheme.MINT)
	if _next in ["home", "title"]:
		ui.home()  # Logged in now: the dashboard.
	else:
		ui.show_screen(_next)


func _show_error(text: String) -> void:
	_error.text = text
	_error.visible = text != ""
