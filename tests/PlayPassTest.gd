extends SmokeTestBase
## The Commander Pass and the daily free online battles, offline (no server): the PlayPass
## helpers, ApiManager keeping the play pass (user payloads, PlayPassUpdate, logout, the reset
## timer), the battery's colours and drain, the badges' words, the home's Ranked and Quick Match
## buttons (badges, and the upgrade dialog instead of the screen when the battery is empty), the
## upgrade dialog and the "coming soon" sheet, the Lobby and Ranked screens, and the toast.
##   godot --headless --path . res://tests/PlayPassTest.tscn

const ME := {"id": 42, "username": "kapitan", "rank_tier": 5, "xp": 1840, "credits": 2500, "elo": 1288}


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: requests fail fast.
	Social.auto_connect = false
	await boot()
	var ui: UIRoot = main.get_node("UI")
	_helpers()
	_state()
	await _battery()
	await _badges()
	await _home(ui)
	await _dialogs(ui)
	await _lobby_and_ranked(ui)
	await _realtime_and_toast()
	_logout()
	finish()


## A play pass as the server sends it: `left` of 7 free battles, resetting in 4h 12m.
static func pass_with(left: int, subscribed := false, enabled := true) -> Dictionary:
	var resets := Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) + 4 * 3600 + 12 * 60 + 30) + "Z"
	return {"product": "Commander Pass", "subscribed": subscribed, "until": "2026-12-01T00:00:00Z" if subscribed else null,
		"unlimited": subscribed or not enabled, "enabled": enabled, "limit": 7, "used": 7 - left,
		"left": 7 if subscribed or not enabled else left, "resets_at": resets, "counted": ["ranked", "quick"]}


func _login() -> void:
	ApiManager.token = "offline-test"
	ApiManager.user = ME.duplicate()
	Profile._set_data(ME.duplicate(), true)


func _helpers() -> void:
	check(PlayPass.countdown(5 * 3600 + 12 * 60 + 9) == "5h 12m" and PlayPass.countdown(12 * 60) == "12m" and PlayPass.countdown(45) == "45s",
		"countdowns read 5h 12m, 12m, 45s")
	check(PlayPass.battles(1) == "1 free battle" and PlayPass.battles(7, true) == "7 free online battles", "battle counts read naturally")
	check(PlayPass.is_daily_limit({"status": 402, "data": {"error": "daily_limit"}}), "a 402 daily_limit is the out-of-battles refusal")
	check(not PlayPass.is_daily_limit({"status": 409, "data": {"message": "busy"}}), "a 409 isn't")
	check(PlayPass.STORE_PRODUCTS.has(PlayPass.storefront()), "this build has a storefront for the pass (%s)" % PlayPass.storefront())


func _state() -> void:
	check(not PlayPass.active(), "logged out: no battery")
	_login()
	var heard: Array = []
	ApiManager.play_pass_changed.connect(func(pp: Dictionary) -> void: heard.append(pp), CONNECT_ONE_SHOT)
	ApiManager._update_user(ME.merged({"play_pass": pass_with(5)}))
	check(heard.size() == 1 and PlayPass.left() == 5 and PlayPass.limit() == 7, "a user payload's play pass reaches the batteries")
	check(ApiManager.user.get("play_pass") is Dictionary, "and is kept with the user")
	var timer: Timer = ApiManager.get("_pass_timer")
	check(timer != null and not timer.is_stopped() and timer.time_left > 4 * 3600 and timer.time_left < 4 * 3600 + 15 * 60,
		"a timer fetches the pass again when the battles recharge (%d s)" % (int(timer.time_left) if timer else -1))
	ApiManager._update_user(ME.duplicate())
	check(PlayPass.left() == 5 and ApiManager.user.get("play_pass") is Dictionary, "payloads without one keep the last")
	check(PlayPass.shows_for(PlayPass.RANKED) and PlayPass.shows_for(PlayPass.QUICK) and not PlayPass.shows_for("room"),
		"Ranked and Quick Match show the battery; rooms are free")
	check(not PlayPass.out_of_battles(PlayPass.RANKED), "5 left: Ranked may start")
	ApiManager.apply_play_pass(pass_with(0))
	check(PlayPass.out_of_battles(PlayPass.RANKED) and PlayPass.out_of_battles(PlayPass.QUICK) and not PlayPass.out_of_battles("room"),
		"0 left: Ranked and Quick Match are out, rooms aren't")
	check(PlayPass.seconds_to_reset() > 4 * 3600, "the recharge is hours away")
	ApiManager.apply_play_pass(pass_with(0, true))
	check(not PlayPass.out_of_battles(PlayPass.RANKED) and PlayPass.shows_for(PlayPass.RANKED) and PlayPass.unlimited(),
		"the Commander Pass: unlimited, and the battery still shows (glowing)")
	ApiManager.apply_play_pass(pass_with(0, false, false))
	check(not PlayPass.shows_for(PlayPass.RANKED) and not PlayPass.out_of_battles(PlayPass.QUICK), "limit off: no battery, nothing blocked")


func _battery() -> void:
	var battery := BattleBattery.new(Vector2(60, 30))
	add_child(battery)
	battery.set_state(7, 7, false, false)
	check(battery.level_color() == BattleBattery.GREEN and not battery.is_processing(), "7 of 7: green, and still (no frames needed)")
	battery.set_state(4, 7)
	check(battery.is_animating() and battery.level_color() == BattleBattery.GREEN, "7 to 4: three segments drain, still green")
	await get_tree().create_timer(1.4).timeout
	check(not battery.is_animating() and battery.charge == 4, "the drain finishes")
	battery.set_state(3, 7, false, false)
	check(battery.level_color() == BattleBattery.YELLOW, "3 left: yellow")
	battery.set_state(1, 7, false, false)
	check(battery.level_color() == BattleBattery.RED and battery.is_processing(), "the last one: red, and it blinks")
	battery.set_state(0, 7)
	check(battery.level_color() == BattleBattery.RED and battery.is_processing(), "empty: the red outline pulses")
	await get_tree().create_timer(1.0).timeout
	battery.set_state(7, 7)
	check(battery.is_animating(), "the daily recharge fills the segments back in")
	battery.set_state(7, 7, true)
	check(battery.level_color() == BattleBattery.GOLD and battery.is_processing(), "the pass: gold and shining")
	var tiny := BattleBattery.new(Vector2(24, 12))
	add_child(tiny)
	tiny.set_state(30, 30, false, false)
	await frames(2)
	check(tiny.charge == 30, "lots of battles on a tiny battery draw as a level bar")
	battery.queue_free()
	tiny.queue_free()


func _badges() -> void:
	ApiManager.apply_play_pass(pass_with(5))
	PlayPass.shown_left = 5
	var holder := VBoxContainer.new()
	add_child(holder)
	var face := PlayPassBadge.new(PlayPass.RANKED, "button")
	var card := PlayPassBadge.new(PlayPass.QUICK, "card")
	holder.add_child(face)
	holder.add_child(card)
	await frames(2)
	check(face.visible and _title(face) == "5 left", "on a button: 5 left (%s)" % _title(face))
	check(_title(card) == "5 of 7 free battles left today" and (card.get("_upgrade") as Button).visible, "on a card: 5 of 7 left, and Go unlimited")
	ApiManager.apply_play_pass(pass_with(1))
	await frames(1)
	check(_title(face) == "Last one!" and _title(card) == "Last free battle today!", "1 left: last one")
	ApiManager.apply_play_pass(pass_with(0))
	await frames(1)
	check(_title(face).begins_with("4h 12m") and face.battery.charge == 0, "empty: the button counts down to the recharge (%s)" % _title(face))
	check(_title(card) == "Out of battle energy" and (card.get("_sub") as Label).text.begins_with("Your 7 free battles recharge in 4h"),
		"the card says when they recharge")
	ApiManager.apply_play_pass(pass_with(0, true))
	await frames(1)
	check(_title(face) == "Unlimited" and not (card.get("_upgrade") as Button).visible and _title(card).contains("unlimited"),
		"the pass: Unlimited, no upgrade button")

	# Off screen, a used battle waits to drain until the badge shows.
	ApiManager.apply_play_pass(pass_with(5))
	await frames(2)
	holder.visible = false
	ApiManager.apply_play_pass(pass_with(4))
	await frames(1)
	check(face.battery.charge == 5, "hidden, the battery still shows what the player saw")
	holder.visible = true
	await frames(2)
	check(face.battery.charge == 4 and face.battery.is_animating(), "shown again, it drains the used battle")
	# A badge built after a match starts from what the player last saw.
	await frames(2)
	PlayPass.shown_left = 5
	var late := PlayPassBadge.new(PlayPass.QUICK, "button")
	holder.add_child(late)
	await frames(2)
	check(late.battery.is_animating() and late.battery.charge == 4, "a new battery drains from the last count seen")
	await frames(2)
	check(PlayPass.shown_left == 4, "and remembers the new count")
	holder.queue_free()


func _home(ui: UIRoot) -> void:
	ServerConfig.values["season"] = null
	ApiManager.apply_play_pass(pass_with(5))
	PlayPass.shown_left = 5
	ui.show_screen("dashboard")
	await frames(6)
	var home := ui.screen("dashboard")
	var badges := _badges_in(home)
	check(badges.size() == 2, "the home's Ranked and Quick Match buttons wear a battery (%d)" % badges.size())
	for badge: PlayPassBadge in badges:
		check(badge.is_visible_in_tree() and _title(badge) == "5 left", "%s: 5 left" % badge.kind)
		check(badge.get_parent() is HBoxContainer and badge.get_parent().get_parent() is Button, "%s: on the button's face" % badge.kind)
	home.call("_open_ranked")
	await frames(2)
	check(ui.current_name == "ranked" and _dialog(ui, "UpgradeDialog") == null, "with battles left, Ranked opens the ranked screen")
	ui.show_screen("dashboard")
	await frames(3)
	ApiManager.apply_play_pass(pass_with(0))
	await frames(2)
	check(_badges_in(home)[0].battery.charge == 0 and _title(_badges_in(home)[0]).begins_with("4h"), "the home shows the empty battery and the recharge")
	home.call("_open_ranked")
	await frames(3)
	check(ui.current_name == "dashboard" and _dialog(ui, "UpgradeDialog") != null, "empty, Ranked opens the upgrade dialog instead")
	ui.close_dialog()
	await frames(2)
	home.call("_open_quick")
	await frames(3)
	check(ui.current_name == "dashboard" and _dialog(ui, "UpgradeDialog") != null, "and so does Quick Match")
	ui.close_dialog()
	ApiManager.apply_play_pass(pass_with(0, true))
	await frames(2)
	check(_badges_in(home).all(func(b: PlayPassBadge) -> bool: return _title(b) == "Unlimited"), "pass holders see Unlimited")
	home.call("_open_quick")
	await frames(3)
	check(ui.current_name == "lobby", "and play on")
	ui.show_screen("dashboard")
	await frames(2)


func _dialogs(ui: UIRoot) -> void:
	ApiManager.apply_play_pass(pass_with(0))
	var res := {"ok": false, "status": 402, "error": "Out of battle energy!",
		"data": {"error": "daily_limit", "message": "Out of battle energy!", "play_pass": pass_with(0)}}
	ApiManager.apply_play_pass(pass_with(2))
	check(PlayPass.handle(ui, res, PlayPass.QUICK), "a 402 daily_limit is handled")
	await frames(3)
	check(PlayPass.left() == 0, "taking the server's play pass")
	var dialog := _dialog(ui, "UpgradeDialog") as UpgradeDialog
	check(dialog != null, "and opening the upgrade dialog")
	if dialog == null:
		return
	var texts := _texts(dialog)
	check(texts.has("Out of battle energy!"), "it says: Out of battle energy!")
	check(texts.any(func(t: String) -> bool: return t.begins_with("Your 7 free online battles recharge in 4h")), "with the recharge countdown")
	check(texts.has("Unlimited Ranked and Quick Matches"), "it pitches the Commander Pass")
	check(dialog.battery.charge == 0 and dialog.battery.is_processing(), "its empty battery pulses")
	var buttons := dialog.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	check(buttons.has("Upgrade") and buttons.has("Play vs AI") and buttons.has("Rooms with friends") and buttons.has("Close"),
		"Upgrade, the free ways to play and Close (%s)" % ", ".join(buttons))
	check(not PlayPass.handle(ui, {"ok": false, "status": 409, "data": {"message": "busy"}}), "other refusals aren't handled here")
	dialog.upgrade_button.pressed.emit()
	await frames(3)
	var sheet := _dialog(ui, "CommanderPassSheet") as CommanderPassSheet
	check(sheet != null and _texts(sheet).has("Coming soon!"), "Upgrade opens the Commander Pass sheet: coming soon")
	var bought: Array = []
	PlayPass.store_handler = func(product: String, _ui: UIRoot) -> void: bought.append(product)
	PlayPass.buy(ui)
	check(bought == [PlayPass.STORE_PRODUCTS[PlayPass.storefront()]], "a store integration takes over the Upgrade button")
	PlayPass.store_handler = Callable()
	ui.close_dialog()
	UpgradeDialog.open(ui, PlayPass.QUICK)
	await frames(3)
	var ai_button := _button(_dialog(ui, "UpgradeDialog"), "Play vs AI")
	ai_button.pressed.emit()
	await frames(3)
	check(ui.current_name == "ai_setup" and _dialog(ui, "UpgradeDialog") == null, "Play vs AI is a tap away")
	ApiManager.apply_play_pass(pass_with(0, true))
	CommanderPassSheet.open(ui)
	await frames(3)
	check(_texts(_dialog(ui, "CommanderPassSheet")).has("You're a Commander!"), "pass holders read when theirs runs until")
	ui.close_dialog()


func _lobby_and_ranked(ui: UIRoot) -> void:
	ApiManager.apply_play_pass(pass_with(4))
	ui.show_screen("lobby")
	await frames(4)
	var lobby := ui.screen("lobby")
	var badge := lobby.get("_pass") as PlayPassBadge
	check(badge != null and badge.is_visible_in_tree() and _title(badge) == "4 of 7 free battles left today", "the lobby shows the battery")
	ApiManager.apply_play_pass(pass_with(0))
	await frames(1)
	lobby.call("_quick_match")
	await frames(3)
	check(_dialog(ui, "UpgradeDialog") != null, "an empty Quick Match in the lobby opens the upgrade dialog")
	ui.close_dialog()
	lobby.call("_create_match")
	await frames(3)
	check(_dialog(ui, "UpgradeDialog") != null, "so does hosting a lobby game")
	ui.close_dialog()
	await frames(2)

	ApiManager.apply_play_pass(pass_with(3))
	ui.show_screen("ranked")
	await frames(4)
	var ranked := ui.screen("ranked")
	var ranked_badge := ranked.get("_pass") as PlayPassBadge
	check(ranked_badge != null and ranked_badge.is_visible_in_tree() and _title(ranked_badge) == "3 of 7 free battles left today", "the ranked screen shows it")
	ApiManager.apply_play_pass(pass_with(0))
	ranked.call("_start_search")
	await frames(3)
	check(_dialog(ui, "UpgradeDialog") != null and _dialog(ui, "GameOptions") == null, "an empty Find Ranked Match opens the upgrade dialog")
	ui.close_dialog()
	ranked.call("_set_searching", true)
	ranked.call("_out_of_battles", {"ok": false, "status": 402, "data": {"error": "daily_limit", "play_pass": pass_with(0)}})
	await frames(3)
	check(not bool(ranked.get("_searching")) and _dialog(ui, "UpgradeDialog") != null, "running out while queued stops the search and explains")
	ui.close_dialog()
	ui.show_screen("dashboard")
	await frames(2)


func _realtime_and_toast() -> void:
	ApiManager.apply_play_pass(pass_with(5))
	Social._sync_user_channel()
	Social._on_event("private-user.%d" % int(ME["id"]), "PlayPassUpdate", {"type": "charged", "match_id": 9, "play_pass": pass_with(4)})
	check(PlayPass.left() == 4, "a PlayPassUpdate notice updates the battery")
	var layer: CanvasLayer = Social.get("_toast_layer")
	GameSession.kind = GameSession.Kind.ONLINE  # As if the match had just opened.
	ApiManager.apply_play_pass(pass_with(3))
	await get_tree().create_timer(0.9).timeout
	var toast: Node = null
	for child in layer.get_children():
		if child is PlayPassBadge.Toast:
			toast = child
	check(toast != null and _texts(toast).has("Free battle used") and _texts(toast).has("3 left today"), "in a match, a toast shows the battle used")
	GameSession.kind = GameSession.Kind.NONE
	await get_tree().create_timer(3.6).timeout
	check(not is_instance_valid(toast) or toast.is_queued_for_deletion(), "and goes away")


func _logout() -> void:
	ApiManager._clear_session()
	check(ApiManager.play_pass.is_empty() and not PlayPass.active(), "logging out forgets the play pass")


func _title(badge: PlayPassBadge) -> String:
	return (badge.get("_title") as Label).text


func _badges_in(node: Node) -> Array:
	return node.find_children("*", "HBoxContainer", true, false).filter(func(n: Node) -> bool: return n is PlayPassBadge)


func _dialog(ui: UIRoot, cls: String) -> Node:
	for node: Node in ui.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == cls and not node.is_queued_for_deletion():
			return node
	return null


func _texts(node: Node) -> Array:
	if node == null:
		return []
	return node.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _button(node: Node, text: String) -> Button:
	for b: Button in node.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null
