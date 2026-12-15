class_name UIRoot
extends CanvasLayer
## Owns every UI screen and the transitions between them, plus toasts and confirm dialogs.
## Flow: title → (Play vs AI → difficulty) | (Play Online → login → lobby) | leaderboard | shop.
## Whenever GameSession loads a match the in-game HUD takes over; leaving returns to the title.
## Everything is laid out inside the display's safe area (SafeArea: notches, camera cutouts, rounded
## corners), and Android's back button closes the top dialog, goes back a screen, or asks to quit.

signal screen_changed(screen_name: String)  ## After a screen opens (e.g. Audio picks the music).
signal ui_theme_changed(theme_id: String)  ## After apply_ui_theme() restyles the interface.

const SCREENS := {
	"title": preload("res://ui/screens/TitleScreen.gd"),
	"ai_setup": preload("res://ui/screens/AiSetupScreen.gd"),
	"auth": preload("res://ui/screens/AuthScreen.gd"),
	"lobby": preload("res://ui/screens/LobbyScreen.gd"),
	"leaderboard": preload("res://ui/screens/LeaderboardScreen.gd"),
	"shop": preload("res://ui/screens/ShopScreen.gd"),
	"my_board": preload("res://ui/screens/MyBoardScreen.gd"),
	"settings": preload("res://ui/screens/SettingsScreen.gd"),
	"hud": preload("res://ui/screens/GameHUD.gd"),
}

const SETTINGS_FILE := "user://settings.cfg"
## Android's back button presses a dialog's button with one of these labels (the first found, in
## this order), so it does what that dialog does when dismissed; without one the dialog just closes.
const DIALOG_BACK_LABELS := ["Back", "Close", "Cancel", "Not now", "No thanks", "Done"]
## Screens that are home: back there asks before quitting.
const HOME_SCREENS := ["title", "dashboard"]

static var current: UIRoot  ## The running UI root, for widgets built by static helpers.

var game: Game3D
var current_name := ""
## The full screen a page dialog (ProfileUi.page: Powerups, Friends, Settings...) was opened over:
## it stays in view under the page's shade, and closing the page goes back to it as it was.
var under_name := ""

var tap_loader: TapLoader  ## Shows a tapped button is being worked on, before its action runs.
var _root: Control
var _screens: Dictionary = {}
var _overlay: Control
var _toast_box: VBoxContainer
var _cut_in: ClashCutIn
var _settings := ConfigFile.new()
var _args := {}  # Screen name -> the args it was last opened with.
var _stale := {}  # Screens built before the interface theme changed; rebuilt when next shown.
var _trial_from := ""  # While trying an interface theme on: the one to go back to.
var _trial_bar: Control
var _still: TextureRect  # The screen as it was, standing in for the board while a dialog covers it.
var _thaw_queued := false
var _game_was_visible := true  # The board's visibility before a still hid it (the shop hides it too).
var _offered_update := false  # The update prompt shows once a session (_offer_update).
var _offered_web_update := false  # The web game's "new version" prompt (_offer_web_update), once.
var _booted := false  # A first screen opened: the app's update pack (AppUpdater) is a good one.


func _ready() -> void:
	current = self
	Lang.setup()  # Before any screen is built: their text shows in the player's language.
	tap_loader = TapLoader.new(self)
	get_tree().node_added.connect(_on_node_added)  # Before the screens: their tooltips get fitted too.
	UiScale.apply(get_tree())  # Before building screens, so they lay out at the final UI size.
	SafeArea.apply(get_tree())
	get_tree().root.size_changed.connect(func() -> void:
		UiScale.apply(get_tree())
		SafeArea.apply(get_tree()))
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SafeArea.fit_layer(self, _root)  # The whole UI lives in the safe area.
	SafeArea.signals().changed.connect(_on_safe_area_changed)
	_root.theme = AppTheme.get_theme()
	get_tree().root.theme = _root.theme  # Popups such as tooltips live in their own window.
	add_child(_root)
	for screen_name: String in _screen_scripts():
		_make_screen(screen_name)

	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.z_index = 10  # Dialogs cover a screen's raised bits too (unread badges draw at z 2).
	_root.add_child(_overlay)
	_root.add_child(tap_loader)
	_overlay.child_entered_tree.connect(tap_loader.arrived.unbind(1))
	screen_changed.connect(tap_loader.arrived.unbind(1))
	_toast_box = AppTheme.vbox(8)
	_toast_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 96)
	_toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast_box.alignment = BoxContainer.ALIGNMENT_END
	_toast_box.z_index = 12  # Over pages (5) and dialogs (10): a toast says what just happened.
	_root.add_child(_toast_box)
	_cut_in = ClashCutIn.new()
	_cut_in.z_index = 12
	_root.add_child(_cut_in)  # Last, so battle clips draw over dialogs too.
	SafeArea.bleed(_cut_in)  # Full screen, like the board it plays over.
	if OS.has_feature("mobile"):  # The cutout changes sides when the phone turns over: keep looking.
		var poll := Timer.new()
		poll.wait_time = SafeArea.POLL_SECONDS
		poll.autostart = true
		poll.timeout.connect(func() -> void: SafeArea.apply(get_tree()))
		add_child(poll)
	set_process(OS.has_feature("mobile") and not OS.has_feature("web"))  # follow_keyboard()

	_settings.load(SETTINGS_FILE)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), bool(setting("sound_off", false)))
	GameSession.match_loaded.connect(_on_match_loaded)
	Loadout.changed.connect(_on_loadout_changed)
	if WebTextInput.wanted():
		add_child(WebTextInput.new())  # Reliable phone keyboards for text fields in the browser.
	ServerConfig.changed.connect(_offer_update)
	if OS.has_feature("web"):  # A tab left open: the page finds newer builds (checkForUpdate).
		var watch := Timer.new()
		watch.wait_time = 20.0
		watch.autostart = true
		watch.timeout.connect(_offer_web_update)
		add_child(watch)
		screen_changed.connect(func(_name: String) -> void: _offer_web_update())


## An installed app older than the server allows (ServerConfig.needs_update) asks to be updated, once
## a session: on Android it opens the game's Play Store page; Steam updates the game itself.
func _offer_update() -> void:
	if not ServerConfig.needs_update() or _offered_update:
		return
	_offered_update = true
	var steam := SteamApp.running()
	var message := Lang.t("A new version of Salpak Generals! is out. %s to keep playing online.") % (Lang.t("Restart Steam to update the game") if steam else Lang.t("Update the app"))
	confirm(message, "OK" if steam else "Update", func() -> void:
		if not steam:
			OS.shell_open("https://play.google.com/store/apps/details?id=com.dragonscalegames.salpakan"), false)


## The web game, in a tab left open: the page (web/shell.src.html, checkForUpdate) found a newer
## build. Between matches (never in one), a prompt loads it: the newest version, its files fresh.
func _offer_web_update() -> void:
	if _offered_web_update or current_name == "hud" or not OS.has_feature("web"):
		return
	var url := str(JavaScriptBridge.eval("window.salpakanUpdate || ''", true))
	if url == "" or url == "null":
		return
	_offered_web_update = true
	confirm("A new version of Salpak Generals! is ready. It loads in a few seconds.", "Update", func() -> void:
		JavaScriptBridge.eval("location.replace(window.salpakanUpdate)", true), false, false)  # Required: no Cancel.


func show_screen(screen_name: String, args := {}) -> void:
	close_dialog()
	_drop_still()  # Now, not deferred: the screens below decide whether the board shows.
	if _stale.has(screen_name) and not (screen_name == "hud" and GameSession.has_match()) and screen_name != under_name:
		_rebuild_screen(screen_name)
	var page := (_screens[screen_name] as Screen).has_meta("modal_page")
	var back_under := screen_name == under_name and current_name != screen_name
	if current_name != "" and _screens.has(current_name) and current_name != screen_name:
		var old: Screen = _screens[current_name]
		if page and not old.has_meta("modal_page"):
			under_name = current_name  # A page over a full screen: that one stays as it is, in view.
		else:
			old.close()
			old.visible = false
			if not page and under_name != "" and under_name != screen_name:  # Off to another full screen.
				var base: Screen = _screens[under_name]
				base.close()
				base.visible = false
	if not page:
		under_name = ""
	current_name = screen_name
	Ads.on_home = current_name in HOME_SCREENS  # The opening ad shows only there.
	_args[screen_name] = args
	if screen_name in HOME_SCREENS and RateApp.due(self):
		RateApp.maybe_ask(self)  # Android: a Google Play rating after a few wins (RatePrompt), in a moment.
	if back_under:  # Closing a page: the screen under it never left.
		screen_changed.emit(screen_name)
		return
	var screen: Screen = _screens[screen_name]
	if page:  # Over every other screen.
		var top := 0
		for other: Screen in _screens.values():
			top = maxi(top, other.get_index())
		_root.move_child(screen, top)
	screen.visible = true
	screen.open(args)
	screen_changed.emit(screen_name)
	if not _booted:
		_booted = true
		AppUpdater.booted()
		if Ads.is_android():  # Google's consent question, if this player must be asked, before any ad.
			Ads.app_launched()  # The opening ad may show while nothing has been touched yet.
			get_tree().create_timer(2.0).timeout.connect(Ads.consent)


func screen(screen_name: String) -> Screen:
	return _screens[screen_name]


func has_screen(screen_name: String) -> bool:
	return _screens.has(screen_name)


## The player's home: the dashboard when logged in (once that screen exists), else the title.
func home() -> void:
	show_screen("dashboard" if ApiManager.is_logged_in() and has_screen("dashboard") else "title")


## Leave whatever is going on and return home with the orbiting board.
func back_to_menu() -> void:
	GameSession.leave()
	game.show_attract()
	home()


## Screens that need an account send the player through login first.
func require_login(next: String) -> void:
	if ApiManager.is_logged_in():
		show_screen(next)
	else:
		show_screen("auth", {"next": next})


## A round gear button that opens Settings (and comes back to `back` afterwards).
func gear_button(back: String, height := 44.0) -> Button:
	var b := AppTheme.button("", "Ghost", func() -> void: show_screen("settings", {"back": back}), height)
	b.custom_minimum_size.x = height + 8.0
	b.tooltip_text = "Settings"
	var gear := TileIcon.new("gear", Vector2(26, 26))
	gear.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gear.offset_left = 10
	gear.offset_right = -10
	gear.offset_top = 7
	gear.offset_bottom = -11  # Above the button's thicker bottom lip.
	b.add_child(gear)
	return b


## Coroutine: plays a battle clip (see ClashCutIn.play) and returns when it ends or is skipped.
func play_clash(data: Dictionary) -> void:
	await _cut_in.play(data)


## Player preferences stored in user://settings.cfg.
func setting(key: String, default: Variant) -> Variant:
	return _settings.get_value("ui", key, default)


func set_setting(key: String, value: Variant) -> void:
	_settings.set_value("ui", key, value)
	_settings.save(SETTINGS_FILE)


## A short message that floats in and fades. EconomyUi.COIN in the text shows the coin there.
func toast(text: String, color := AppTheme.INK) -> void:
	if text == "":
		return
	var chip := AppTheme.pill(text, color, Color.WHITE, 20)
	# Long toasts wrap inside the screen (phones) instead of running off its edges.
	var words := chip.get_child(0) as Label
	var room := SafeArea.size(self).x - 56.0
	var natural := EconomyUi.coin_text_width(Lang.t(text), 20 + AppTheme.text_boost_for(20), words.get_theme_font("font"))  # As drawn (translated; phones boost text).
	if natural > room:
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = room
	if text.contains(EconomyUi.COIN):  # Credits: the coin in the words.
		chip.remove_child(words)
		chip.add_child(EconomyUi.coin_text_like(words, text))
		words.free()
	_toast_box.add_child(chip)
	AppTheme.pop_in(chip)
	var t := chip.create_tween()
	t.tween_interval(2.6)
	t.tween_property(chip, "modulate:a", 0.0, 0.3)
	t.tween_callback(chip.queue_free)


## Every control as it's added: tooltips get fitted to the screen before they can show (Godot draws
## them on one line, so long ones ran off a phone), and on touch screens sideways scroll bars are hidden.
func _on_node_added(node: Node) -> void:
	if node is Control and not node.mouse_entered.is_connected(_fit_tooltip):
		node.mouse_entered.connect(_fit_tooltip.bind(node))
	if node is BaseButton:
		tap_loader.watch(node)
	if node is ScrollContainer and (DisplayServer.is_touchscreen_available() or UiScale.kind != "desktop"):
		_hide_scrollbars.call_deferred(node)  # Deferred: after its builder set the modes.


## Touch screens scroll by dragging the content (with a glide). The up-and-down bar stays, in the
## theme's colours (AppTheme), to show a window scrolls and how far; sideways rows (chips, tabs)
## hide theirs.
func _hide_scrollbars(node: Variant) -> void:
	if not is_instance_valid(node):
		return  # Freed before this deferred call (untyped: a typed argument errors on a freed object).
	var scroll := node as ScrollContainer
	if scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER


func _fit_tooltip(control: Control) -> void:
	var text := control.tooltip_text
	if text.length() < 30 or not is_instance_valid(control):
		return
	var width := SafeArea.size(self).x
	var max_chars := clampi(int((minf(width, 900.0) - 48.0) / 8.5), 22, 64)
	var lines: Array[String] = []
	for paragraph: String in text.split("\n"):
		var line := ""
		for word: String in paragraph.split(" "):
			if line != "" and line.length() + 1 + word.length() > max_chars:
				lines.append(line)
				line = word
			else:
				line = word if line == "" else line + " " + word
		lines.append(line)
	var fitted := "\n".join(lines)
	if fitted != text:
		control.tooltip_text = fitted


## Modal card with a message and Yes/No. `on_yes` runs when confirmed. EconomyUi.COIN in the
## message shows the coin there.
## `cancellable` false: no Cancel, the one way on is `yes_label` (a required update).
func confirm(message: String, yes_label: String, on_yes: Callable, danger := true, cancellable := true) -> void:
	close_dialog()
	var shade := ColorRect.new()
	shade.color = Color(AppTheme.INK, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(shade)
	_shade_holder(shade)
	_freeze_board(shade)
	var card := AppTheme.card()
	var box := AppTheme.vbox(18)
	card.add_child(box)
	var text := AppTheme.label(message, "", 24)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(EconomyUi.coin_text_like(text, message) if message.contains(EconomyUi.COIN) else text)
	var row := AppTheme.hbox(12)
	var no := AppTheme.button("Cancel", "Ghost", close_dialog)
	var yes := AppTheme.button(yes_label, "Danger" if danger else "Primary", _confirmed.bind(on_yes))
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if cancellable:
		row.add_child(no)
	else:
		no.free()
	row.add_child(yes)
	box.add_child(row)
	shade.get_child(0).add_child(AppTheme.centered(card, 440))
	AppTheme.pop_in(card)


## The web game's Start screen (StartGate): over the screens, under dialogs and toasts, so a login or
## checkout coming back still shows. Its tap is the one the browser needs before any sound plays.
## The menus stay hidden behind it (just the board and the Start screen) and fade in after the tap.
func show_start_gate() -> StartGate:
	var gate := StartGate.new()
	_root.add_child(gate)
	_root.move_child(gate, _overlay.get_index())
	for screen: Screen in _screens.values():
		screen.modulate.a = 0.0
	gate.started.connect(func() -> void:
		for screen: Screen in _screens.values():
			create_tween().tween_property(screen, "modulate:a", 1.0, 0.35))
	return gate


## Any modal or overlay card (confirm, game over) lives on the overlay layer. A dimmed one stills the
## board behind it (_freeze_board) unless `content` has the meta "live_board" (it needs the 3D drawn).
func show_overlay(content: Control, dim := true) -> void:
	close_dialog()
	var shade := ColorRect.new()
	shade.color = Color(AppTheme.INK, 0.45 if dim else 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(shade)
	_shade_holder(shade).add_child(content)
	if dim and not content.get_meta("live_board", false):
		_freeze_board(shade)
	else:  # The board shows (and moves) behind this one: no still.
		_thaw_queued = true
		_thaw()


## A dialog's dimming covers the whole display (SafeArea.bleed); its content goes in the holder this
## puts inside it, which keeps to the safe area.
func _shade_holder(shade: ColorRect) -> Control:
	SafeArea.bleed(shade)
	var holder := Control.new()
	holder.name = "Safe"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(holder)
	SafeArea.inset(holder)
	return holder


func _confirmed(on_yes: Callable) -> void:
	close_dialog()
	on_yes.call()


## A dialog (confirm, sheet, game-over card) is up.
func dialog_open() -> bool:
	return _overlay.get_children().any(func(c: Node) -> bool: return not c.is_queued_for_deletion())


func close_dialog() -> void:
	for child in _overlay.get_children():
		child.queue_free()
	if _still != null and not _thaw_queued:
		_thaw_queued = true
		_thaw.call_deferred()  # Deferred: a dialog that replaces this one keeps the still.


## While a dimmed dialog is up the 3D board is hidden and a still of the screen as it was stands
## in for it, under the dialog's shade: on phones the GPU then only draws the dialog, so dragging
## its lists stays smooth. The still is taken on the frame before `shade` first shows (it waits a
## frame hidden), and a dialog that replaces another keeps the still it had.
func _freeze_board(shade: Control) -> void:
	_thaw_queued = false
	shade.set_meta("stills_board", true)
	if _still != null or game == null or DisplayServer.get_name() == "headless":
		return  # Headless draws no frames to wait for (or to take a still of).
	shade.visible = false
	tap_loader.drop()  # Not in the still.
	await RenderingServer.frame_post_draw
	if not is_instance_valid(shade) or shade.is_queued_for_deletion():
		return
	shade.visible = true
	if _still != null:
		return
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	_still = TextureRect.new()
	_still.name = "BoardStill"
	_still.texture = ImageTexture.create_from_image(image)
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.stretch_mode = TextureRect.STRETCH_SCALE
	_still.set_anchors_preset(Control.PRESET_FULL_RECT)
	_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_still)  # Just under the dialogs, over the screens; toasts stay on top.
	_root.move_child(_still, _overlay.get_index())
	SafeArea.bleed(_still)  # The whole screen, where the board was.
	_game_was_visible = game.visible
	game.visible = false  # Hidden, not Viewport.disable_3d: that frees and rebuilds the 3D buffers.


func _thaw() -> void:
	if not _thaw_queued:
		return
	_thaw_queued = false
	if _overlay.get_children().any(func(child: Node) -> bool:
			return not child.is_queued_for_deletion() and child.get_meta("stills_board", false)):
		return  # Another dialog that stills the board is up.
	_drop_still()


## The board comes back as it was before the still. Going to another screen does this at once
## (an item sheet's Try on My Board): a deferred thaw after My Board showed the board hid it again.
func _drop_still() -> void:
	if game != null and _still != null:
		game.visible = _game_was_visible
	if _still != null:
		_still.queue_free()
		_still = null


func _process(_delta: float) -> void:
	follow_keyboard(DisplayServer.virtual_keyboard_get_height())


## Android and iOS: the on-screen keyboard covers the bottom of the game (the window keeps its size).
## While it's up, the interface slides up just enough for the text field being typed in to show
## above it (login, chat, search), and back down when it closes. `keyboard`: its height in window
## pixels (DisplayServer.virtual_keyboard_get_height(); tests pass their own).
func follow_keyboard(keyboard: int) -> void:
	var want := 0.0
	var field := get_viewport().gui_get_focus_owner()
	if keyboard > 0 and (field is LineEdit or field is TextEdit) and field.is_visible_in_tree():
		var window := Vector2(get_window().size)
		var k := get_viewport().get_visible_rect().size.y / maxf(window.y, 1.0)  # UI px per window px.
		var keyboard_top := (window.y - keyboard) * k
		var rect := field.get_global_rect()  # In this layer's coordinates, which the pan doesn't change.
		var bottom := rect.end.y + SafeArea.insets.y + 12.0  # Where it shows unpanned, and a gap.
		want = clampf(bottom - keyboard_top, 0.0, maxf(rect.position.y + SafeArea.insets.y - 8.0, 0.0))
	SafeArea.set_pan(roundf(want))  # Follows the keyboard as it slides in and out.


## The safe area moved (a phone turned over, or the system reported its cutout late): screens lay
## out again as they do when the window changes size.
func _on_safe_area_changed() -> void:
	get_tree().root.size_changed.emit()


# --- Back button ------------------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		Ads.app_paused()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		Ads.app_resumed()  # The opening ad, for a player back on the home screen after a while.


## The first touch, click or key ends the moment in which a fresh start may show the opening ad.
func _input(event: InputEvent) -> void:
	if event.is_pressed():
		Ads.end_cold_start()


## Esc on a keyboard does what Android's back does (desktop, Steam and the browser): closes the top
## dialog, goes back a screen, opens the match's menu; a text field that's being typed in keeps it.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		go_back()


## Android's back button or gesture (project setting application/config/quit_on_go_back is off, so
## the app doesn't just close): skips a battle clip; else closes the top dialog, through its own
## Back, Close or Cancel button when it has one; else goes back a screen (Screen.go_back(): the
## screen's Back button, or what it does instead, like the match's Menu); else, at home, asks
## before quitting (not in the browser). Esc does the same. Returns what it did, for tests.
func go_back() -> String:
	if _cut_in.visible:
		_cut_in.skip()
		return "skip_clip"
	var dialog := top_dialog()
	if dialog:
		var button := back_button_in(dialog, DIALOG_BACK_LABELS)
		if button:
			button.pressed.emit()
			return "dialog_button:" + button.text
		close_dialog()
		return "close_dialog"
	var was := current_name
	var open: Screen = _screens.get(was)
	if open and open.visible and open.go_back():
		return "screen:" + was
	if current_name in HOME_SCREENS or open == null:
		if OS.has_feature("web"):
			return "home"  # A browser tab isn't quit from inside: stopping the engine would freeze it.
		confirm("Leave Salpak Generals?", "Quit", func() -> void: get_tree().quit())
		return "ask_quit"
	home()
	return "home"


## The dialog on top (the last one on the overlay that isn't closing), or null.
func top_dialog() -> Control:
	for i in range(_overlay.get_child_count() - 1, -1, -1):
		var child := _overlay.get_child(i) as Control
		if child and not child.is_queued_for_deletion() and child.visible:
			return child
	return null


## The first visible, enabled button under `node` whose text is one of `labels` (in the order of
## `labels`), or null.
static func back_button_in(node: Node, labels: Array) -> Button:
	var buttons: Array[Button] = []
	for found: Node in node.find_children("*", "Button", true, false):
		var b := found as Button
		if b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion():
			buttons.append(b)
	for label: String in labels:
		for b in buttons:
			if b.text.strip_edges() == label or b.get_meta("back_button", false) and label == "Back":
				return b
	return null


func _on_match_loaded(_view: Dictionary) -> void:
	if current_name != "hud":
		if _stale.has("hud"):
			_rebuild_screen("hud")  # A new match: the HUD can start over in the new theme.
		show_screen("hud")


# --- Interface themes ---------------------------------------------------------------------------

## Switches the interface theme (UiThemes) and saves it on this device. The shared Theme restyles
## every control at once; the open screen is rebuilt and reopened in place (same args, or
## `reopen`, and scroll position) so colours its script picked also change, and every other screen
## is rebuilt the next time it opens. The match HUD waits for the next match. Players choose themes
## through Loadout's "ui_theme" slot (owned ones only), which calls this.
func apply_ui_theme(theme_id: String, save := true, reopen: Variant = null) -> void:
	if save:
		set_setting("ui_theme", theme_id)
		_close_trial()  # Choosing a theme ends trying one on.
	AppTheme.apply_theme(theme_id)
	for screen_name: String in _screens:
		_stale[screen_name] = true
	if current_name != "" and not (current_name == "hud" and GameSession.has_match()):
		close_dialog()
		var old: Screen = _screens[current_name]
		var scrolls := _scroll_positions(old)
		old.close()
		_rebuild_screen(current_name)
		var fresh: Screen = _screens[current_name]
		fresh.visible = true
		if reopen is Dictionary:
			_args[current_name] = reopen
		fresh.open(_args.get(current_name, {}))
		_restore_scroll.call_deferred(fresh, scrolls)
	if _trial_bar != null:
		_root.move_child(_trial_bar, _overlay.get_index())  # Still above the rebuilt screen.
	ui_theme_changed.emit(AppTheme.theme_id)


## Settings → Language: switches the language ("" = Automatic, the device's) and rebuilds the screens
## the way a new interface theme does, so lines the code put together change too.
func apply_language(code: String) -> void:
	Lang.choose(code)
	apply_ui_theme(AppTheme.theme_id, false)


## The shop's Try it: puts a theme on without keeping it. A bar (ThemeTrialBar) offers to keep it,
## buying it first when needed, or to go back; restarting the game goes back too.
func try_ui_theme(theme_id: String, reopen := {}) -> void:
	if _trial_from == "":
		_trial_from = AppTheme.theme_id
	if theme_id == _trial_from:
		end_ui_theme_trial(false)
		return
	apply_ui_theme(theme_id, false, reopen)
	if _trial_bar != null:
		_trial_bar.queue_free()
	_trial_bar = ThemeTrialBar.new(self, theme_id)
	_root.add_child(_trial_bar)
	_root.move_child(_trial_bar, _overlay.get_index())  # Over the screens, under dialogs and toasts.


## Ends a try-on: `keep` wears the theme (it must be owned by then), otherwise the one from before
## comes back.
func end_ui_theme_trial(keep: bool) -> void:
	if _trial_from == "":
		return
	var back := _trial_from
	_close_trial()
	if keep and Loadout.owns("ui_theme", AppTheme.theme_id):
		Loadout.equip("ui_theme", AppTheme.theme_id)
		set_setting("ui_theme", AppTheme.theme_id)
	else:
		apply_ui_theme(back, false)


func is_trying_ui_theme() -> bool:
	return _trial_from != ""


func _close_trial() -> void:
	_trial_from = ""
	if _trial_bar != null:
		_trial_bar.queue_free()
		_trial_bar = null


## The worn interface theme changed (picked in Settings or the shop, adopted from the account at
## login, or reset because it isn't owned).
func _on_loadout_changed(category: String, slug: String) -> void:
	if category != "ui_theme":
		return
	if slug != AppTheme.theme_id:
		_wear_ui_theme.call_deferred(slug)
	elif not is_trying_ui_theme():
		set_setting("ui_theme", slug)


func _wear_ui_theme(slug: String) -> void:
	if slug != AppTheme.theme_id:  # The caller may have applied it already (the shop's Use).
		apply_ui_theme(slug)


func _screen_scripts() -> Dictionary:
	var all_screens: Dictionary = SCREENS.duplicate()
	all_screens.merge(ScreenRegistry.screens)  # Screens contributed by feature modules.
	return all_screens


func _make_screen(screen_name: String) -> Screen:
	var screen: Screen = _screen_scripts()[screen_name].new()
	screen.name = screen_name.capitalize().replace(" ", "")
	screen.ui = self
	screen.visible = false
	_root.add_child(screen)
	_screens[screen_name] = screen
	return screen


## Replaces a screen with a fresh copy in the same place in the stack (screens sit under the
## overlay, toasts and battle clips).
func _rebuild_screen(screen_name: String) -> void:
	_stale.erase(screen_name)
	var old: Screen = _screens[screen_name]
	var index := old.get_index()
	old.name = String(old.name) + "Old"
	old.visible = false
	old.queue_free()  # Not free(): this may run inside one of its own buttons' signals.
	_root.move_child(_make_screen(screen_name), index)


func _scroll_positions(screen: Screen) -> Array:
	var positions := []
	for scroll: Node in screen.find_children("*", "ScrollContainer", true, false):
		positions.append(Vector2i((scroll as ScrollContainer).scroll_horizontal, (scroll as ScrollContainer).scroll_vertical))
	return positions


func _restore_scroll(screen: Screen, positions: Array) -> void:
	for i in 2:
		await get_tree().process_frame  # Let the rebuilt page lay out first.
	if not is_instance_valid(screen):
		return
	var scrolls := screen.find_children("*", "ScrollContainer", true, false)
	for i in mini(scrolls.size(), positions.size()):
		(scrolls[i] as ScrollContainer).scroll_horizontal = positions[i].x
		(scrolls[i] as ScrollContainer).scroll_vertical = positions[i].y
