extends Screen
## Title: logo, the four ways to play, and the account chip. The 3D board orbits behind it. How to
## Play is always one tap away. Nothing else (owner, 2026-12-08): no "Free with an account" card
## and no Boot Camp invitation before logging in.

var _account: HBoxContainer
var _logo: GameLogo
var _column: VBoxContainer
var _second: Button  # "Shop" for players, "Sign up free" for guests.
var _ranks: Button
var _frame: Control  # Everything but the backdrop; scaled up on phones (ProfileUi.fit).
var _top_gap: Control
var _body: HBoxContainer  # [_brand, _column]; the brand column is only used on landscape phones.
var _brand: VBoxContainer  # Landscape phones: logo and tags beside the buttons instead of above.


func _ready() -> void:
	var glow := AppTheme.backdrop_glow(0.85)
	add_child(glow)
	SafeArea.bleed(glow)
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	var column := AppTheme.vbox(14)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column = column

	_top_gap = _gap(0)  # Portrait phones: room for the account chip above the logo.
	column.add_child(_top_gap)
	_logo = GameLogo.new(240.0)
	_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_logo)

	column.add_child(_gap(10))
	column.add_child(AppTheme.button("Play vs AI", "Primary", func() -> void: ui.show_screen("ai_setup"), 64))
	column.add_child(AppTheme.button("Play Online", "Secondary", func() -> void: ui.require_login("lobby"), 64))
	var row := AppTheme.hbox(12)
	var ranks := AppTheme.button("Rankings", "Accent", func() -> void: ui.show_screen("leaderboard"))
	_ranks = ranks
	_second = AppTheme.button("Shop", "Success", _on_second)
	ranks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_second.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ranks)
	row.add_child(_second)
	column.add_child(row)
	column.add_child(AppTheme.button("How to play", "Ghost", func() -> void: ui.show_screen("how_to_play", {"back": "title"}), 50))
	if not (OS.has_feature("web") or OS.has_feature("mobile")):
		column.add_child(AppTheme.button("Quit", "Ghost", func() -> void: get_tree().quit(), 48))
	_brand = AppTheme.vbox(14)
	_brand.alignment = BoxContainer.ALIGNMENT_CENTER
	_brand.visible = false
	_body = AppTheme.hbox(36)
	_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(_brand)
	_body.add_child(column)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.add_child(_scrolling_center(_body))

	_account = AppTheme.hbox(10)
	_account.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_account.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_frame.add_child(_account)

	ApiManager.auth_changed.connect(func(_logged_in: bool) -> void: _refresh_account())
	ApiManager.user_updated.connect(func(_user: Dictionary) -> void: _refresh_account())
	_refresh_account()
	get_viewport().size_changed.connect(_refresh_account)  # Rebuilds the account chip, then lays out.
	_layout()
	_notify_web_loader()


func open(_args: Dictionary) -> void:
	_logo.intro()
	_refresh_account()


## Phones get the whole title scaled up (portrait). The logo takes about a third of the height
## and never more than the column width.
func _layout() -> void:
	var portrait := ProfileUi.fit(_frame, SafeArea.size(self))
	var view := _frame.size
	var short := not portrait and view.y < 560.0  # Landscape phones: logo beside the buttons.
	var brand_home: Control = _brand if short else _column
	if _logo.get_parent() != brand_home:
		_logo.reparent(brand_home, false)
		if not short:
			_column.move_child(_logo, 1)  # After the top gap.
	_brand.visible = short
	_top_gap.custom_minimum_size.y = 56.0 if portrait else 0.0
	# Landscape phones: the account chip moves under the logo so it can't sit on top of the buttons.
	var account_home: Control = _brand if short else _frame
	if _account.get_parent() != account_home:
		_account.reparent(account_home, false)
		if not short:
			_account.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
			_account.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_account.alignment = BoxContainer.ALIGNMENT_CENTER if short else BoxContainer.ALIGNMENT_BEGIN
	var height := clampf(view.y * 0.38, 120.0, 300.0)
	height = minf(height, minf(view.x - 32.0, 420.0) * GameLogo.VIEW.y / GameLogo.VIEW.x)
	_column.custom_minimum_size.x = minf(420.0, (view.x - 80.0) * 0.5 if short else view.x - 32.0)
	_body.add_theme_constant_override("separation", 20 if short and view.x < 700.0 else 36)
	if short:
		height = clampf(view.y * 0.52, 120.0, 260.0)
		# Whatever width the buttons leave (small phones): the logo is never wider than that.
		var room := view.x - 16.0 - _body.get_theme_constant("separation") - _column.get_combined_minimum_size().x
		height = minf(height, maxf(room, 96.0) * GameLogo.VIEW.y / GameLogo.VIEW.x)
	elif not portrait:
		# The logo takes what the buttons leave, so the column fits the screen without scrolling.
		var others := _column.get_combined_minimum_size().y - _logo.get_combined_minimum_size().y
		height = clampf(view.y - others - 32.0, 120.0, height)
	_logo.set_height(height)


## Like AppTheme.centered, but the title sizes its own content (one or two columns).
func _scrolling_center(child: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	center.add_child(child)
	return scroll


## Tells the web loader (web/shell.html) that the game is on screen, so it fades into the canvas.
func _notify_web_loader() -> void:
	if not OS.has_feature("web"):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if ui.game and not ui.game.warmed:
		await ui.game.warmed_up  # The scene's shaders compile behind the loader (Game3D._warm_up).
	await get_tree().create_timer(0.15).timeout
	JavaScriptBridge.eval("window.salpakanBooted && window.salpakanBooted()", true)
	if visible:
		_logo.intro()  # The first intro played behind the loader.


func _refresh_account() -> void:
	for child in _account.get_children():
		child.queue_free()
	var guest := not ApiManager.is_logged_in()
	_second.text = "Sign up free" if guest else "Shop"
	_layout()
	for b: Button in [_ranks, _second]:
		AppTheme.fit_button(b)  # Long languages step down instead of widening the row.
	_account.add_child(ui.gear_button("title") if ui else Control.new())
	if not guest:
		var user := ApiManager.user
		_account.add_child(AppTheme.pill(str(user.get("username", "General")), AppTheme.PURPLE.darkened(0.15)))  # 4.5:1 with white.
		var view := SafeArea.size(self) if is_inside_tree() else Vector2(1280, 720)
		if view.x >= 700.0 and view.y >= 560.0:  # Phones keep just the name, gear and log-out.
			_account.add_child(AppTheme.pill(Lang.t("ELO %s") % AppTheme.num(user.get("elo", 1200)), AppTheme.BLUE.darkened(0.2)))  # 4.5:1 with white.
			_account.add_child(EconomyUi.coin_pill(int(user.get("credits", 0))))
		_account.add_child(AppTheme.button("Log out", "Ghost", _logout, 44))
	else:
		_account.add_child(AppTheme.button("Log in", "Ghost", func() -> void: ui.show_screen("auth", {"next": "title"}), 44))


func _on_second() -> void:
	if ApiManager.is_logged_in():
		ui.show_screen("shop")
	else:
		_sign_up()


func _sign_up() -> void:
	ui.show_screen("auth", {"next": "home", "mode": "register"})


func _logout() -> void:
	await ApiManager.logout()
	ui.toast("Logged out. See you soon!")


func _gap(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
