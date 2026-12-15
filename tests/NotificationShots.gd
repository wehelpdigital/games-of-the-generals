extends SmokeTestBase
## The bell, with fake notifications, at any screen size: the home's top bar with its unread
## badge, the notifications sheet (a pinned announcement, Today and Earlier), an announcement
## opened to its whole text, after Mark all read, and a new announcement's toast. Needs a real
## renderer:
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/NotificationShots.tscn -- --out=<dir> [--audit]
## Phones: --resolution 390x844 -- --device=phone_portrait; also 844x390, 820x1180, 1920x1080.

const ME := {"id": 42, "username": "kapitan", "rank_tier": 5, "xp": 1840, "credits": 2500, "elo": 1288}
const FRIEND := {"id": 7, "username": "maria_clara", "rank_tier": 9, "avatar_url": null}

var _out := "user://notifications"
var _prefix := ""
var _audit := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--audit":
			_audit = true
	DirAccess.make_dir_recursive_absolute(_out)
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: requests fail fast.
	Social.auto_connect = false
	await boot()
	var window := DisplayServer.window_get_size()
	_prefix = "%dx%d_" % [window.x, window.y]
	var ui: UIRoot = main.get_node("UI")
	ApiManager.token = "offline-shots"
	ApiManager.user = ME.duplicate()
	Profile._set_data(ME.duplicate(), true)
	ServerConfig.values["season"] = null

	_fill()
	ui.show_screen("dashboard")
	await _shot("01_home_bell", 1.2)
	var home: Screen = ui.screen("dashboard")
	var bell: Button = home.get("_bell_button")
	check(bell != null and bell.visible, "the home's top bar has the bell")
	if bell:
		check((home.get("_bell_badge") as UnreadBadge).visible, "the bell shows the unread count")

	Social.open_notices()
	await _shot("02_sheet", 1.0)
	var sheet := _find(ui, "NoticeSheet") as NoticeSheet
	check(sheet != null, "the bell opens the notifications sheet")
	if sheet == null:
		finish()
		return
	var list: VBoxContainer = sheet.get("_list")
	check(list.get_child(0) is PanelContainer, "the announcement is pinned at the top")
	var labels := list.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(labels.has(Lang.t("Today").to_upper()) and labels.has(Lang.t("Earlier").to_upper()), "notifications are grouped Today / Earlier")

	sheet.call("_act", Social.notices[0])  # The announcement: opens to its whole text.
	await _shot("03_announcement_open", 0.6)
	check(Social.notices_unread == 3, "opening an entry marks it read")

	Social.mark_notices_read([], true)
	await _shot("04_all_read", 0.6)
	check(Social.notices_unread == 0, "Mark all read clears the count")
	ui.close_dialog()
	await frames(3)  # The sheet leaves the tree.

	Social._on_announcement({"id": "a:9", "kind": "announcement", "title": "Double XP weekend!",
		"body": "Every online win pays double XP until Sunday night.", "icon": "megaphone", "pinned": true,
		"action": {"type": "screen", "screen": "ranked"}, "read": false, "at": _iso(0)})
	await _shot("05_announcement_toast", 0.8)
	check(Social.notices_unread == 1, "a live announcement counts as unread")
	check(Social.toasts.has_offer("notice:a:9"), "a live announcement toasts while the sheet is closed")
	finish()


## Fake bell entries: an announcement, today's DMs, request and invite, and older ones.
func _fill() -> void:
	Social.notices = [
		{"id": "a:1", "kind": "announcement", "title": "Halloween & Undas is here!", "pinned": true,
			"body": "Pumpkins, tombstones and friendly ghosts in the shop until November 3. Spooky Night, the new interface theme, is on sale too. Happy haunting, Generals!",
			"icon": "megaphone", "action": {"type": "announcement"}, "read": false, "at": _iso(3600 * 26)},
		{"id": "n1", "kind": "dm", "title": "maria_clara", "body": "Rematch tonight? I have a new trick 😈", "icon": "chat",
			"user": FRIEND, "count": 3, "action": {"type": "dm", "user_id": 7}, "read": false, "at": _iso(120)},
		{"id": "n2", "kind": "invite", "title": "Match invite", "body": "jose.r invited you to a match.", "icon": "swords",
			"user": {"id": 8, "username": "jose.r", "rank_tier": 2}, "read": false, "at": _iso(600),
			"action": {"type": "invite", "invite_id": 5, "expires_at": _iso(-300)}},
		{"id": "n3", "kind": "friend_request", "title": "Friend request", "body": "Lakan wants to be your friend.", "icon": "users",
			"user": {"id": 9, "username": "Lakan", "rank_tier": 0}, "read": false, "at": _iso(1800),
			"action": {"type": "friends", "tab": "requests", "request_id": 3}},
		{"id": "n4", "kind": "level_up", "title": "Level up!", "body": "You're now a Major. See what the next level needs.",
			"icon": "ranks", "action": {"type": "screen", "screen": "ranks"}, "read": true, "at": _iso(3600 * 30)},
		{"id": "n5", "kind": "achievement", "title": "Award unlocked: Field Officer", "body": "Reach the Major level +600 credits.",
			"icon": "crown", "action": {"type": "screen", "screen": "achievements"}, "read": true, "at": _iso(3600 * 30)},
	]
	Social.notices_unread = 4
	Social.notices_next_page = 2
	Social.notifications_changed.emit()


## An ISO time `seconds` ago (negative: in the future).
static func _iso(seconds: int) -> String:
	return Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) - seconds) + "Z"


func _find(root: Node, cls: String) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == cls:
			return node
	return null


func _shot(file: String, wait := 0.6) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [_out, _prefix, file])
	if _audit:
		LayoutAudit.report(get_tree().root, _prefix + file)
	print("saved ", _prefix, file)
