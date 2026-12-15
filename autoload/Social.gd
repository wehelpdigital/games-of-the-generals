extends Node
## Social module: custom rooms, ranked matchmaking, global and match chat, voice chat,
## shoutouts, friends, invites (to a friend or by link), rematches, blocks and reports. Registers
## its screens and widgets with ScreenRegistry / HudRegistry / DashboardRegistry, keeps the public
## `global` channel and the player's `private-user.{id}` channel subscribed, and routes their
## realtime events:
##
##     global              ChatMessage {message}, Shoutout {id, user, message, theme, duration}
##     private-user.{id}   RankedMatched {match_id}, MatchFollow {match_id, status},
##                         FriendUpdate {type, user, request_id?},
##                         InviteUpdate {type, invite, user?}, RematchUpdate {type, rematch, user?},
##                         DirectMessage {message, user, echo?}, DirectMessageRead {user_id}
##     private-game.{id}   ChatMessage {message}, VoiceSignal {match_id, from_side, type, data}
##
## The shoutout marquee and the invite/rematch toasts live on their own canvas layers here, so
## they show over every screen. Chat lines from players you blocked are dropped here.
## One player on several devices sees the same game on all of them (follow_current).

signal global_message(message: Dictionary)
signal match_message(match_id: int, message: Dictionary)
signal ranked_matched(match_id: int)
signal live_changed(live: bool)
signal friends_changed  ## Friend list or requests changed; `friends` is fresh after load_friends().
signal blocks_changed
signal invite_update(type: String, invite: Dictionary)  ## For the host: accepted, declined, cancelled.
signal rematch_update(type: String, rematch: Dictionary)  ## requested, declined, cancelled, started.
signal direct_message(message: Dictionary, user: Dictionary)  ## A DM to or from you (live, or just sent).
signal dms_changed  ## Unread direct-message counts changed (dm_unread).
signal notifications_changed  ## The bell's list or unread count changed (notices, notices_unread).

const GLOBAL_CHANNEL := "global"
## The global chat on the home. Off for now (owner, 2026-12-01): a quiet room shows how few players
## are on. The Shop Spotlight takes its place; true brings the chat back.
const GLOBAL_CHAT_ON_HOME := false
const GLOBAL_KEEP := 100
const MAX_CHAT_LENGTH := 300
const MAX_SHOUTOUT_LENGTH := 120
const SHOUTOUT_LAYER := 60
const RECENT_SHOUTOUTS := 3  # Shown to late joiners at start-up.
const TOAST_LAYER := 65
const INVITE_POLL_SECONDS := 15.0  # Without realtime, pending invites are polled this often.
const WIDEN_AFTER_SECONDS := 30.0  # A bracketed quick match offers to widen after this long.
const DM_POLL_SECONDS := 20.0  # Without realtime, unread direct messages are polled this often.
const NOTICE_POLL_SECONDS := 25.0  # Without realtime, the bell is polled this often.
const FOLLOW_POLL_SECONDS := 20.0  # Without realtime, the game on your other devices is checked this often.
const FOLLOW_FOCUS_SECONDS := 5.0  # Coming back to the app checks it, at most this often.
const FOLLOW_EVENT_DELAY := 1.2  # MatchFollow waits this long, so the device that started the game opens it itself.
const LINK_KEY := "salpakan_room_link"  # Web: where the browser keeps a shared link until it's used.
const LINK_KEEP_SECONDS := 7200.0  # A kept link older than this is dropped.
## What a shared link that no longer works says (Social.link_preview's status).
const LINK_GONE := {
	"used": "Someone already took that seat. Ask your friend for a new link!",
	"expired": "That invite link has expired. Ask your friend for a new one!",
	"closed": "That game isn't open any more. Ask your friend for a new link!",
	"invalid": "That invite link doesn't work. Ask your friend for a new one!",
}
const REPORT_REASONS := [
	["cheating", "Cheating"], ["harassment", "Harassment or bullying"],
	["inappropriate_name", "Inappropriate name"], ["inappropriate_photo", "Inappropriate photo"],
	["copyright", "Copyright (someone else's work)"], ["other", "Something else"],
]

var global_messages: Array[Dictionary] = []
var global_loaded := false
var voice: VoiceChat
var marquee: ShoutoutMarquee
var toasts: InviteToast
## Last GET /api/friends: {friends: [Friend], incoming: [Request], outgoing: [Request], recent: [Player]}.
var friends: Dictionary = {}
## Players you blocked (user id -> PlayerCard): their chat lines are hidden and they can't reach you.
var blocked: Dictionary = {}
## The last invite this player sent and is waiting on ({} when none).
var sent_invite: Dictionary = {}
## Off in headless runs (tests, servers) so nothing dials out at boot.
var auto_connect := DisplayServer.get_name() != "headless"

var _user_channel := ""
var _connecting := false
var _seen_invites: Dictionary = {}  # invite id -> true, so realtime and polling show each once
var _pending_link: Dictionary = {}  # {room, code} from a shared link, used once logged in
var _following := false  # follow_current() is asking the server.
var _follow_poll := FOLLOW_POLL_SECONDS
var _follow_checked := -1000.0  # When the app last came to the front and checked (seconds).
var _offered_follow := 0  # The game a practice match was asked about leaving for (asked once).
var _invite_poll := INVITE_POLL_SECONDS
## The quick match you're waiting in: {id, bracket, since (msec), offered}.
var _quick: Dictionary = {}
## Unread direct messages by sender id, and the DM thread that's open (its messages are read).
var dm_unread: Dictionary = {}
var _dm_seen := {}  # Ids of the direct messages already shown (_emit_dm).
var open_dm_user := 0
var _dm_poll := DM_POLL_SECONDS
var _gifs_enabled: Variant = null  # Asked once: does the server have a GIPHY key?
## The bell: notifications and running announcements, newest first (see docs/social.md "Notice").
var notices: Array[Dictionary] = []
var notices_unread := 0
var notices_next_page := 0  # 0: no more pages.
var notice_sheet_open := false  # While the sheet is up, new announcements don't toast.
var _notice_poll := NOTICE_POLL_SECONDS


func _ready() -> void:
	ScreenRegistry.register("rooms", preload("res://ui/screens/RoomsScreen.gd"))
	ScreenRegistry.register("ranked", preload("res://ui/screens/RankedScreen.gd"))
	ScreenRegistry.register("shoutout", preload("res://ui/screens/ShoutoutScreen.gd"))
	ScreenRegistry.register("friends", preload("res://ui/screens/FriendsScreen.gd"))
	HudRegistry.register(preload("res://ui/hud/VoiceWidget.gd"), "top_left")
	HudRegistry.register(preload("res://ui/hud/RoomShareWidget.gd"), "top_center")
	HudRegistry.register(preload("res://ui/hud/MatchChat.gd"), "bottom_left")
	if GLOBAL_CHAT_ON_HOME:
		DashboardRegistry.register(preload("res://ui/widgets/GlobalChatPanel.gd"), "side")
	else:
		DashboardRegistry.register(preload("res://ui/dashboard/ShopSpotlightPanel.gd"), "side")  # The shop's window instead.
	DashboardRegistry.register(preload("res://ui/dashboard/SharePanel.gd"), "main", 30)  # Invite friends.

	voice = VoiceChat.new()
	voice.name = "VoiceChat"
	add_child(voice)
	var layer := CanvasLayer.new()
	layer.name = "Shoutouts"
	layer.layer = SHOUTOUT_LAYER
	add_child(layer)
	marquee = ShoutoutMarquee.new()
	layer.add_child(marquee)
	SafeArea.fit_layer(layer, marquee)  # Clear of camera cutouts, like the rest of the UI.
	var toast_layer := CanvasLayer.new()
	toast_layer.name = "SocialToasts"
	toast_layer.layer = TOAST_LAYER
	add_child(toast_layer)
	toasts = InviteToast.new()
	toast_layer.add_child(toasts)
	SafeArea.fit_layer(toast_layer, toasts)

	ReverbManager.event_received.connect(_on_event)
	ReverbManager.subscribed.connect(_on_subscribed)
	ReverbManager.disconnected.connect(func() -> void: live_changed.emit(false))
	ApiManager.auth_changed.connect(_on_auth_changed)
	if auto_connect:
		_start.call_deferred()


func _start() -> void:
	await get_tree().create_timer(1.0).timeout
	fetch_recent_shoutouts()
	connect_realtime()
	_read_link()
	if ApiManager.is_logged_in():
		load_blocks()
		load_dm_threads()
		load_notifications()
		follow_current()  # Unless a shared link is about to seat this player somewhere.
		_use_link()
	elif not _pending_link.is_empty():
		_invite_to_sign_up()


func _process(delta: float) -> void:
	if not ApiManager.is_logged_in() or not auto_connect:
		return
	_check_widen()
	# Announcements that start on a schedule aren't pushed live: the bell checks now and then.
	_notice_poll -= delta
	if _notice_poll <= 0.0:
		var live := _user_channel != "" and ReverbManager.is_subscribed(_user_channel)
		_notice_poll = NOTICE_POLL_SECONDS * (6.0 if live else 1.0)
		load_notifications()
	if _user_channel != "" and ReverbManager.is_subscribed(_user_channel):
		return  # Invites (and games started on your other devices) arrive in realtime.
	_follow_poll -= delta
	if _follow_poll <= 0.0:
		_follow_poll = FOLLOW_POLL_SECONDS
		if not (GameSession.kind == GameSession.Kind.ONLINE and GameSession.status() in ["waiting", "setup", "active"]):
			follow_current()
	_invite_poll -= delta
	if _invite_poll <= 0.0:
		_invite_poll = INVITE_POLL_SECONDS
		poll_invites()
	_dm_poll -= delta
	if _dm_poll <= 0.0:
		_dm_poll = DM_POLL_SECONDS
		load_dm_threads()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and auto_connect and ApiManager.is_logged_in():
		var now := Time.get_ticks_msec() / 1000.0
		if now - _follow_checked >= FOLLOW_FOCUS_SECONDS:
			_follow_checked = now
			follow_current()


func _on_subscribed(channel: String) -> void:
	if channel == GLOBAL_CHANNEL:
		live_changed.emit(true)


func is_live() -> bool:
	return ReverbManager.is_subscribed(GLOBAL_CHANNEL)


## Joins the realtime server (if configured) and the global + personal channels.
func connect_realtime() -> void:
	if _connecting:
		return
	_connecting = true
	var ok: bool = await GameSession.ensure_realtime()
	_connecting = false
	if not ok:
		return
	ReverbManager.subscribe(GLOBAL_CHANNEL)
	_sync_user_channel()


func _on_auth_changed(_logged_in: bool) -> void:
	_sync_user_channel()
	friends = {}
	blocked = {}
	sent_invite = {}
	dm_unread = {}
	open_dm_user = 0
	dms_changed.emit()
	notices = []
	notices_unread = 0
	notices_next_page = 0
	notifications_changed.emit()
	if ApiManager.is_logged_in():
		load_blocks()
		load_dm_threads()
		load_notifications()
		follow_current.call_deferred()  # Before _use_link runs, so a shared link wins.
		_use_link.call_deferred()
		if auto_connect:
			connect_realtime()


func _sync_user_channel() -> void:
	var wanted := ""
	if ApiManager.is_logged_in() and int(ApiManager.user.get("id", 0)) > 0:
		wanted = "private-user.%d" % int(ApiManager.user.get("id", 0))
	if wanted == _user_channel:
		return
	if _user_channel != "":
		ReverbManager.unsubscribe(_user_channel)
	_user_channel = wanted
	if wanted != "":
		ReverbManager.subscribe(wanted)


## Laravel names events by class unless they define broadcastAs(); accept both forms.
static func event_name(event: String) -> String:
	return event.get_slice("\\", event.get_slice_count("\\") - 1).trim_prefix(".")


func _on_event(channel: String, event: String, data: Dictionary) -> void:
	var short := event_name(event)
	if channel == GLOBAL_CHANNEL:
		match short:
			"ChatMessage":
				_add_global(_payload(data, "message"))
			"Shoutout":
				marquee.enqueue(_payload(data, "shoutout"))
			"AnnouncementPosted":
				_on_announcement(_payload(data, "announcement"))
	elif channel == _user_channel and channel != "":
		match short:
			"RankedMatched":
				ranked_matched.emit(int(data.get("match_id", 0)))
			"MatchFollow":
				_follow_soon(int(data.get("match_id", 0)))
			"FriendUpdate":
				_on_friend_update(data)
			"InviteUpdate":
				_on_invite_update(data)
			"RematchUpdate":
				_on_rematch_update(data)
			"DirectMessage":
				_on_direct_message(data)
			"DirectMessageRead":
				dm_unread.erase(int(data.get("user_id", 0)))
				dms_changed.emit()
			"NotificationCreated":
				_on_notification(_payload(data, "notification"), data.get("unread"))
			"NotificationsRead":
				_on_notifications_read(data)
	elif channel.begins_with("private-game."):
		var id := int(channel.get_slice(".", 1))
		match short:
			"ChatMessage":
				var message := _payload(data, "message")
				if not is_blocked_message(message):
					match_message.emit(id, message)
			"VoiceSignal":
				voice.handle_signal(id, data)


func _payload(data: Dictionary, key: String) -> Dictionary:
	return data[key] if data.get(key) is Dictionary else data


# --- Chat -------------------------------------------------------------------------------------

func load_global() -> Dictionary:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/chat/global?limit=50", null, ApiManager.is_logged_in())
	if res.ok:
		global_messages.clear()
		for message: Variant in res.data.get("data", []):
			if message is Dictionary and not is_blocked_message(message):
				global_messages.append(message)
		global_loaded = true
	return res


func send_global(text: String) -> Dictionary:
	var body := clean(text, MAX_CHAT_LENGTH)
	if body == "":
		return {"ok": false, "status": 0, "data": {}, "error": ""}
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_POST, "/api/chat/global", chat_body(body))
	if res.ok:
		_add_global(_payload(res.data, "message"))
	return friendly(res)


func load_match_chat(match_id: int) -> Array:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/games/%d/chat?limit=50" % match_id)
	if not res.ok or not res.data.get("data") is Array:
		return []
	return (res.data["data"] as Array).filter(func(m: Variant) -> bool: return m is Dictionary and not is_blocked_message(m))


func send_match(match_id: int, text: String) -> Dictionary:
	var body := clean(text, MAX_CHAT_LENGTH)
	if body == "":
		return {"ok": false, "status": 0, "data": {}, "error": ""}
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_POST, "/api/games/%d/chat" % match_id, chat_body(body))
	if res.ok:
		match_message.emit(match_id, _payload(res.data, "message"))
	return friendly(res)


func _add_global(message: Dictionary) -> void:
	if message.is_empty() or is_blocked_message(message):
		return
	var id: Variant = message.get("id")
	if id != null:
		for old in global_messages:
			if str(old.get("id")) == str(id):
				return
	global_messages.append(message)
	if global_messages.size() > GLOBAL_KEEP:
		global_messages.pop_front()
	global_message.emit(message)


## Trims, folds newlines and caps the length (the server masks profanity).
static func clean(text: String, max_length: int) -> String:
	var body := text.replace("\r", " ").replace("\n", " ").replace("\t", " ").strip_edges()
	while body.contains("  "):
		body = body.replace("  ", " ")
	return body.left(max_length)


static func kind_of(body: String) -> String:
	return "emoji" if EmojiPicker.is_only_emoji(body) else "text"


## POST body for a chat line. Emoji-only lines go as kind "emoji" (the server wants only emoji
## characters there, so the spaces go).
static func chat_body(body: String) -> Dictionary:
	var kind := kind_of(body)
	return {"body": body.replace(" ", "") if kind == "emoji" else body, "kind": kind}


## The server's message for one invalid field (422 `errors.<field>`), else its main message.
static func field_error(res: Dictionary, field: String) -> String:
	var errors: Variant = res.data.get("errors")
	if errors is Dictionary and errors.get(field) is Array and not errors[field].is_empty():
		return str(errors[field][0])
	return str(res.data.get("message", res.get("error", "")))


## Friendlier wording for the errors players hit in chat and social flows.
static func friendly(res: Dictionary) -> Dictionary:
	if res.ok:
		return res
	match int(res.status):
		429:
			res.error = "Whoa, slow down a little!"
		403:
			if res.data.get("banned", false):
				res.error = Lang.t("Your account is banned%s.") % ((": " + str(res.data.get("reason"))) if res.data.get("reason") else "")
		401:
			res.error = "Log in first."
	return res


## Whether GIFs are on (the server has a GIPHY key); asked once.
func gifs_enabled() -> bool:
	if _gifs_enabled == null:
		var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/gifs/status", null, false)
		_gifs_enabled = res.ok and bool(res.data.get("enabled", false))
	return bool(_gifs_enabled)


func search_gifs(query: String, offset := 0) -> Dictionary:
	return friendly(await ApiManager.request(HTTPClient.METHOD_GET, "/api/gifs/search?q=%s&offset=%d" % [query.uri_encode(), offset]))


func trending_gifs(offset := 0) -> Dictionary:
	return friendly(await ApiManager.request(HTTPClient.METHOD_GET, "/api/gifs/trending?offset=%d" % offset))


## {kind: "gif", gif: {id, url, width, height, title}} for a chat or DM POST.
static func gif_body(gif: Dictionary) -> Dictionary:
	return {"kind": "gif", "gif": {"id": str(gif.get("id", "")), "url": str(gif.get("url", "")),
		"width": int(gif.get("width", 100)), "height": int(gif.get("height", 100)), "title": str(gif.get("title", ""))}}


func send_global_gif(gif: Dictionary) -> Dictionary:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_POST, "/api/chat/global", gif_body(gif))
	if res.ok:
		_add_global(_payload(res.data, "message"))
	return friendly(res)


func send_match_gif(match_id: int, gif: Dictionary) -> Dictionary:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_POST, "/api/games/%d/chat" % match_id, gif_body(gif))
	if res.ok:
		match_message.emit(match_id, _payload(res.data, "message"))
	return friendly(res)


# --- Direct messages --------------------------------------------------------------------------

## Conversations ({data: [{user, last, unread}], unread}); refreshes dm_unread.
func load_dm_threads() -> Dictionary:
	if not ApiManager.is_logged_in():
		return {"ok": false, "status": 401, "data": {}, "error": ""}
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/dms")
	if res.ok:
		var counts := {}
		for thread: Variant in res.data.get("data", []):
			if thread is Dictionary and int(thread.get("unread", 0)) > 0:
				var user: Dictionary = thread.get("user") if thread.get("user") is Dictionary else {}
				if int(user.get("id", 0)) != open_dm_user:
					counts[int(user.get("id", 0))] = int(thread["unread"])
		if counts != dm_unread:
			dm_unread = counts
			dms_changed.emit()
	return res


## A conversation's messages, oldest first ({user, data}); `before_id` pages back.
func dm_history(user_id: int, before_id := 0) -> Dictionary:
	var path := "/api/dms/%d?limit=50" % user_id + ("&before_id=%d" % before_id if before_id > 0 else "")
	return friendly(await ApiManager.request(HTTPClient.METHOD_GET, path))


func send_dm(user_id: int, text: String) -> Dictionary:
	var body := clean(text, MAX_CHAT_LENGTH)
	if body == "":
		return {"ok": false, "status": 0, "data": {}, "error": ""}
	return _sent_dm(await ApiManager.request(HTTPClient.METHOD_POST, "/api/dms/%d" % user_id, chat_body(body)))


func send_dm_gif(user_id: int, gif: Dictionary) -> Dictionary:
	return _sent_dm(await ApiManager.request(HTTPClient.METHOD_POST, "/api/dms/%d" % user_id, gif_body(gif)))


func _sent_dm(res: Dictionary) -> Dictionary:
	if res.ok:
		_emit_dm(_payload(res.data, "message"), ApiManager.user)
	return friendly(res)


## Each direct message reaches the sheet once: the reply to sending it and its echo to your devices
## (which reaches this one too), or a realtime event and the poll, carry the same message id.
func _emit_dm(message: Dictionary, user: Dictionary) -> bool:
	var id := int(message.get("id", 0))
	if id != 0:
		if _dm_seen.has(id):
			return false
		_dm_seen[id] = true
		if _dm_seen.size() > 300:
			_dm_seen.erase(_dm_seen.keys()[0])
	direct_message.emit(message, user)
	return true


## Marks a friend's messages read (when their thread opens).
func mark_dm_read(user_id: int) -> void:
	if dm_unread.has(user_id):
		dm_unread.erase(user_id)
		dms_changed.emit()
	await ApiManager.request(HTTPClient.METHOD_POST, "/api/dms/%d/read" % user_id)


func dm_unread_total() -> int:
	var total := 0
	for count: Variant in dm_unread.values():
		total += int(count)
	return total


func _on_direct_message(data: Dictionary) -> void:
	var message := _payload(data, "message")
	var user: Dictionary = data.get("user") if data.get("user") is Dictionary else {}
	if message.is_empty() or data.get("echo", false):
		if not message.is_empty():
			_emit_dm(message, user)  # Sent from another of your devices (or this one: then it's already shown).
		return
	var from := int(message.get("from", 0))
	if is_blocked(from) or not _emit_dm(message, user):
		return  # Blocked, or already here.
	if from == open_dm_user:
		mark_dm_read(from)
		return
	dm_unread[from] = int(dm_unread.get(from, 0)) + 1
	dms_changed.emit()
	var preview := "sent a GIF" if str(message.get("kind", "")) == "gif" else "\"%s\"" % str(message.get("body", "")).left(60)
	toasts.show_offer({
		"key": "dm:%d" % from, "user": user, "seconds": 12,
		"title": "%s: %s" % [str(user.get("username", "A friend")), preview],
		"accept_text": "Reply", "decline_text": "Later", "accept": _open_dm.bind(user),
	})


func _open_dm(user: Dictionary) -> void:
	var ui := _ui()
	if ui:
		DmSheet.open(ui, user)


# --- Notifications (the bell) -------------------------------------------------------------------

## Loads a page of the bell (1 replaces the list, later pages add to it) and the unread count.
func load_notifications(page := 1) -> Dictionary:
	if not ApiManager.is_logged_in():
		return {"ok": false, "error": "", "data": {}}
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/notifications?page=%d" % page)
	if not res.ok:
		return res
	var items: Array[Dictionary] = []
	for item: Variant in res.data.get("data", []):
		if item is Dictionary and not is_blocked(int((item.get("user") if item.get("user") is Dictionary else {}).get("id", 0))):
			items.append(item)
	if page <= 1:
		notices = items
	else:
		for item: Dictionary in items:
			if not notices.any(func(n: Dictionary) -> bool: return str(n.get("id", "")) == str(item.get("id", ""))):
				notices.append(item)
	notices_unread = int(res.data.get("unread", notices_unread))
	notices_next_page = int(res.data.get("next_page")) if res.data.get("next_page") != null else 0
	notifications_changed.emit()
	return res


## Marks entries read (by id), or all of them. Updates the list at once, then the server.
func mark_notices_read(ids: Array, all := false) -> void:
	var newly := 0
	for item: Dictionary in notices:
		if (all or ids.has(item.get("id"))) and not bool(item.get("read", false)):
			item["read"] = true
			newly += 1
	if newly == 0 and not all:
		return
	notices_unread = 0 if all else maxi(0, notices_unread - newly)
	notifications_changed.emit()
	var body := {"all": true} if all else {"ids": ids}
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_POST, "/api/notifications/read", body)
	if res.ok and res.data.get("unread") != null:
		notices_unread = int(res.data["unread"])
		notifications_changed.emit()


func _on_notification(item: Dictionary, unread: Variant) -> void:
	if item.is_empty() or is_blocked(int((item.get("user") if item.get("user") is Dictionary else {}).get("id", 0))):
		return
	_upsert_notice(item)
	notices_unread = int(unread) if unread != null else notices_unread + 1
	if str(item.get("kind", "")) == "support":
		_on_support_answer(item)
	notifications_changed.emit()


## The team answered a support request: the Settings button counts it, and a toast offers to read it
## (the support sheet, when open, shows it by itself).
func _on_support_answer(item: Dictionary) -> void:
	Support.on_answer()
	if Support.sheet_open:
		return
	var action: Dictionary = item.get("action") if item.get("action") is Dictionary else {}
	var ticket_id := int(action.get("ticket_id", 0))
	toasts.show_offer({
		"key": "support:%d:%s" % [ticket_id, str(item.get("at", ""))], "icon": "chat", "seconds": 14,
		"title": str(item.get("title", "Support answered")), "accept_text": "Read", "decline_text": "Later",
		"accept": func() -> void:
			mark_notices_read([item.get("id")])
			var ui := _ui()
			if ui:
				SupportSheet.open(ui, ticket_id),
	})


func _on_notifications_read(data: Dictionary) -> void:
	if data.get("unread") != null:
		notices_unread = int(data["unread"])
	if notices_unread == 0:
		for item: Dictionary in notices:
			item["read"] = true
	notifications_changed.emit()
	if notice_sheet_open and notices_unread > 0:
		load_notifications()  # Read on another device: refresh the read marks.


## A new announcement from the admin panel, live on the global channel.
func _on_announcement(item: Dictionary) -> void:
	if item.is_empty() or not ApiManager.is_logged_in():
		return
	var known := notices.any(func(n: Dictionary) -> bool: return str(n.get("id", "")) == str(item.get("id", "")))
	_upsert_notice(item)
	if not known:
		notices_unread += 1
	notifications_changed.emit()
	if not notice_sheet_open:
		toasts.show_offer({
			"key": "notice:%s" % str(item.get("id", "")), "icon": "megaphone", "seconds": 14,
			"title": str(item.get("title", "News")), "accept_text": "Read", "decline_text": "Later",
			"accept": open_notices,
		})


## Puts an entry at the top of the bell (replacing an older copy, e.g. a rolled DM thread).
func _upsert_notice(item: Dictionary) -> void:
	var id := str(item.get("id", ""))
	notices = notices.filter(func(n: Dictionary) -> bool: return str(n.get("id", "")) != id)
	notices.push_front(item)


func open_notices() -> void:
	var ui := _ui()
	if ui:
		NoticeSheet.open(ui)


# --- Rooms & ranked ---------------------------------------------------------------------------

func list_rooms() -> Dictionary:
	return await ApiManager.request(HTTPClient.METHOD_GET, "/api/rooms")


## Hosts a room and opens it (GameSession switches to the in-match HUD).
func create_room(room_name: String, password: String, mode := PowerupLibrary.MODE_SELECT) -> Dictionary:
	var body := {"name": room_name.strip_edges(), "powerup_mode": mode}
	if password != "":
		body["password"] = password
	var request := func() -> Dictionary: return await ApiManager.request(HTTPClient.METHOD_POST, "/api/rooms", body)
	return friendly(await GameSession._online_request(request))


func join_room(id: int, password: String) -> Dictionary:
	var body := {"password": password} if password != "" else {}
	var request := func() -> Dictionary: return await ApiManager.request(HTTPClient.METHOD_POST, "/api/rooms/%d/join" % id, body)
	return friendly(await GameSession._online_request(request))


## Quick match: joins the oldest waiting game whose host and you accept each other (same powerup
## rules, compatible level brackets), else hosts one that waits with your bracket. Brackets:
## "any", "near", "enlisted", "junior", "senior", "generals" (see BracketPicker).
func quick_match(mode := PowerupLibrary.MODE_SELECT, bracket := BracketPicker.ANY) -> Dictionary:
	var body := {"powerup_mode": mode, "bracket": bracket}
	var request := func() -> Dictionary: return await ApiManager.request(HTTPClient.METHOD_POST, "/api/games", body)
	var res := friendly(await GameSession._online_request(request))
	if res.ok:
		_track_quick(res, bracket)
	return res


## A waiting quick match takes a wider bracket (by default anyone). The server moves you into
## another waiting player's game when that now fits.
func widen_search(bracket := BracketPicker.ANY) -> Dictionary:
	var id := int(_quick.get("id", 0))
	if id <= 0:
		return {"ok": false, "status": 0, "data": {}, "error": "You're not waiting for a quick match."}
	var request := func() -> Dictionary: return await ApiManager.request(HTTPClient.METHOD_POST, "/api/games/%d/bracket" % id, {"bracket": bracket})
	var res := friendly(await GameSession._online_request(request))
	if res.ok:
		_track_quick(res, bracket)
	return res


func _track_quick(res: Dictionary, bracket: String) -> void:
	var view: Dictionary = res.data.get("match") if res.data.get("match") is Dictionary else {}
	_quick = {"id": int(view.get("id", 0)), "bracket": str(res.data.get("bracket", bracket)),
		"since": Time.get_ticks_msec(), "offered": false}
	toasts.dismiss("widen")


## After a while in a bracketed quick match with nobody joining, offer to widen the search (the
## player decides; nothing widens by itself).
func _check_widen() -> void:
	if _quick.is_empty():
		return
	var view := GameSession.match_view
	if int(view.get("id", 0)) != int(_quick["id"]) or str(view.get("status", "")) != "waiting":
		toasts.dismiss("widen")
		if int(view.get("id", 0)) != int(_quick["id"]) or str(view.get("status", "")) not in ["", "waiting"]:
			_quick = {}  # Matched, or left: nothing to widen.
		return
	if bool(_quick["offered"]) or str(_quick["bracket"]) == BracketPicker.ANY:
		return
	if Time.get_ticks_msec() - int(_quick["since"]) < WIDEN_AFTER_SECONDS * 1000.0:
		return
	_quick["offered"] = true
	toasts.show_offer({
		"key": "widen", "user": ApiManager.user, "seconds": 60,
		"title": Lang.t("Find a match faster? Widen the search from %s to any level.") % BracketPicker.title_of(str(_quick["bracket"])),
		"accept_text": "Widen", "decline_text": "Keep waiting", "accept": _widen_from_toast,
	})


func _widen_from_toast() -> void:
	var res := await widen_search(BracketPicker.ANY)
	if not res.ok and _ui():
		_ui().toast(res.error, AppTheme.RED)


## Joins the ranked queue with the chosen powerup rules (you're only paired with the same).
func queue_ranked(mode := PowerupLibrary.MODE_SELECT) -> Dictionary:
	return friendly(await ApiManager.request(HTTPClient.METHOD_POST, "/api/ranked/queue", {"powerup_mode": mode}))


func ranked_status() -> Dictionary:
	return await ApiManager.request(HTTPClient.METHOD_GET, "/api/ranked/queue")


func cancel_ranked() -> Dictionary:
	return await ApiManager.request(HTTPClient.METHOD_DELETE, "/api/ranked/queue")


## Loads a match view the server already returned (e.g. "matched" from the ranked queue).
func adopt_match(res: Dictionary) -> Dictionary:
	var request := func() -> Dictionary: return res
	return await GameSession._online_request(request)


# --- Shoutouts --------------------------------------------------------------------------------

func fetch_recent_shoutouts() -> void:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/shoutouts/recent", null, false)
	if not res.ok or not res.data.get("data") is Array:
		return
	var recent: Array = res.data["data"]
	for shoutout: Variant in recent.slice(maxi(0, recent.size() - RECENT_SHOUTOUTS)):
		if shoutout is Dictionary:
			marquee.enqueue(shoutout)


## Shoutout themes with prices: {data: [{slug, name, price, rarity}]}; falls back to the built-in
## list (free) when the server has none.
func shoutout_themes() -> Array:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/shoutouts/themes", null, ApiManager.is_logged_in())
	if res.ok and res.data.get("data") is Array and not res.data["data"].is_empty():
		return res.data["data"]
	var fallback: Array = []
	for slug: String in ShoutoutMarquee.THEMES:
		fallback.append({"slug": slug, "name": ShoutoutMarquee.THEMES[slug]["name"], "price": 0, "rarity": "common"})
	return fallback


func send_shoutout(message: String, theme: String) -> Dictionary:
	var body := clean(message, MAX_SHOUTOUT_LENGTH)
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_POST, "/api/shoutouts", {"message": body, "theme": theme})
	if res.ok:
		if res.data.get("credits") != null:
			ApiManager._merge_user({"credits": res.data["credits"]})
		if not is_live():
			marquee.enqueue(_payload(res.data, "shoutout"))  # No realtime echo coming; show it here.
	elif int(res.status) == 409:
		res.error = str(res.data.get("message", "Not enough credits."))
	elif int(res.status) == 429:
		res.error = "One shoutout every 30 seconds, General."
		return res
	return friendly(res)


# --- Friends ------------------------------------------------------------------------------------

## GET /api/friends into `friends` (emits friends_changed).
func load_friends() -> Dictionary:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/friends")
	if res.ok:
		friends = res.data
		friends_changed.emit()
	return friendly(res)


## Players whose name contains `query` (2+ characters), each with a `relation`.
func search_players(query: String) -> Dictionary:
	return friendly(await ApiManager.request(HTTPClient.METHOD_GET, "/api/players/search?q=" + query.strip_edges().uri_encode()))


## How you relate to a player: none, friend, outgoing, incoming, blocked, blocked_you or self
## ("" when it can't be fetched).
func relation_to(user_id: int) -> String:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/players/%d/relation" % user_id)
	return str(res.data.get("relation", "none")) if res.ok else ""


func add_friend(user_id: int) -> Dictionary:
	return await _friend_call(HTTPClient.METHOD_POST, "/api/friends/requests", {"user_id": user_id})


func answer_request(request_id: int, accept: bool) -> Dictionary:
	return await _friend_call(HTTPClient.METHOD_POST, "/api/friends/requests/%d/%s" % [request_id, "accept" if accept else "decline"])


func cancel_request(request_id: int) -> Dictionary:
	return await _friend_call(HTTPClient.METHOD_DELETE, "/api/friends/requests/%d" % request_id)


func remove_friend(user_id: int) -> Dictionary:
	return await _friend_call(HTTPClient.METHOD_DELETE, "/api/friends/%d" % user_id)


## The open request between you and a player in one direction ("incoming" or "outgoing"), or {}.
func request_with(user_id: int, direction: String) -> Dictionary:
	for request: Variant in friends.get(direction, []):
		if request is Dictionary and int((request.get("user", {}) as Dictionary).get("id", 0)) == user_id:
			return request
	return {}


func _friend_call(method: int, path: String, body: Variant = null) -> Dictionary:
	var res := friendly(await ApiManager.request(method, path, body))
	if res.ok:
		load_friends()
	return res


func _on_friend_update(data: Dictionary) -> void:
	var user: Dictionary = data.get("user") if data.get("user") is Dictionary else {}
	var who := str(user.get("username", Lang.t("Someone")))
	match str(data.get("type", "")):
		"request":
			var request_id := int(data.get("request_id", 0))
			if not is_blocked(int(user.get("id", 0))):
				toasts.show_offer({
					"key": "friend:%d" % request_id,
					"user": user,
					"title": Lang.t("%s wants to be friends!") % who,
					"accept_text": "Accept",
					"decline_text": "Later",
					"accept": func() -> void: answer_request(request_id, true),
				})
		"accepted":
			var ui := _ui()
			if ui:
				ui.toast(Lang.t("%s is now your friend!") % who, AppTheme.MINT)
	load_friends()


# --- Invites ------------------------------------------------------------------------------------

## Invite a friend to play: into the room you're hosting (still waiting), or a new private room
## you're taken into (the HUD shows it waiting for them). `mode` sets a new room's powerup rules.
func invite_friend(user: Dictionary, mode := PowerupLibrary.MODE_SELECT) -> Dictionary:
	var body := {"user_id": int(user.get("id", 0)), "powerup_mode": mode}
	var res: Dictionary
	if GameSession.kind == GameSession.Kind.ONLINE and GameSession.status() == "waiting":
		res = friendly(await ApiManager.request(HTTPClient.METHOD_POST, "/api/invites", body))
	else:
		var request := func() -> Dictionary: return await ApiManager.request(HTTPClient.METHOD_POST, "/api/invites", body)
		res = friendly(await GameSession._online_request(request))
	if res.ok and res.data.get("invite") is Dictionary:
		sent_invite = (res.data["invite"] as Dictionary).duplicate()
		sent_invite["to"] = user
		invite_update.emit("sent", sent_invite)
	return res


## Say yes to an invite: you're seated in the room (the HUD takes over).
func accept_invite(invite: Dictionary) -> Dictionary:
	var request := func() -> Dictionary: return await ApiManager.request(HTTPClient.METHOD_POST, "/api/invites/%d/accept" % int(invite.get("id", 0)))
	return friendly(await GameSession._online_request(request))


func decline_invite(invite: Dictionary) -> void:
	await ApiManager.request(HTTPClient.METHOD_POST, "/api/invites/%d/decline" % int(invite.get("id", 0)))


func cancel_sent_invite() -> void:
	if sent_invite.is_empty():
		return
	var id := int(sent_invite.get("id", 0))
	sent_invite = {}
	invite_update.emit("cancelled", {"id": id})
	await ApiManager.request(HTTPClient.METHOD_DELETE, "/api/invites/%d" % id)


## Pending invites (used when realtime is down; each one shows once).
func poll_invites() -> void:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/invites")
	if res.ok and res.data.get("data") is Array:
		for invite: Variant in res.data["data"]:
			if invite is Dictionary:
				_show_invite(invite)


func _on_invite_update(data: Dictionary) -> void:
	var invite: Dictionary = data.get("invite") if data.get("invite") is Dictionary else {}
	var type := str(data.get("type", ""))
	var id := int(invite.get("id", 0))
	if type == "invite":
		_show_invite(invite)
		return
	if type == "cancelled":
		toasts.dismiss("invite:%d" % id)
		return
	# For the host: the friend answered.
	if int(sent_invite.get("id", -1)) == id:
		sent_invite = {}
	var user: Dictionary = data.get("user") if data.get("user") is Dictionary else {}
	var who := str(user.get("username", Lang.t("Your friend")))
	var ui := _ui()
	if ui:
		match type:
			"accepted":
				ui.toast(Lang.t("%s is in! Set up your army.") % who, AppTheme.MINT)
			"declined":
				ui.toast(Lang.t("%s can't play right now.") % who, AppTheme.BLUE)
	invite_update.emit(type, invite)


func _show_invite(invite: Dictionary) -> void:
	var id := int(invite.get("id", 0))
	if id <= 0 or _seen_invites.has(id):
		return
	_seen_invites[id] = true
	var from: Dictionary = invite.get("from") if invite.get("from") is Dictionary else {}
	if is_blocked(int(from.get("id", 0))):
		return
	toasts.show_offer({
		"key": "invite:%d" % id,
		"user": from,
		"title": Lang.t("%s invites you to play!") % str(from.get("username", Lang.t("A friend"))),
		"mode": str(invite.get("powerup_mode", "")),
		"expires_at": str(invite.get("expires_at", "")),
		"accept_text": "Play",
		"decline_text": "Not now",
		"accept": func() -> void: _accept_from_toast(invite),
		"decline": func() -> void: decline_invite(invite),
	})


func _accept_from_toast(invite: Dictionary) -> void:
	var res: Dictionary = await accept_invite(invite)
	var ui := _ui()
	if ui:
		if res.ok:
			ui.close_dialog()
		else:
			ui.toast(str(res.error) if str(res.error) != "" else "That invite is no longer open.", AppTheme.RED)


# --- The same game on every device --------------------------------------------------------------

## Every device a player is signed in on shows the same game. When they host or sit down in a match
## on another device (MatchFollow on the user channel), or this device signs in or comes back to the
## front, the game the server has for them (GET /api/games/current) opens here too, moves and chat
## arriving live like on the first device. The game already showing stays; a practice game in
## progress asks first (once per game).
func follow_current(hint_id := 0) -> void:
	if _following or GameSession._busy or not ApiManager.is_logged_in() or not _pending_link.is_empty():
		return
	if hint_id > 0 and GameSession.kind == GameSession.Kind.ONLINE and GameSession.match_id() == hint_id:
		return
	_following = true
	var view := await _current_match()
	if view.is_empty() and hint_id > 0:
		await get_tree().create_timer(1.5).timeout  # The other device's game may still be saving.
		view = await _current_match()
	_following = false
	var id := int(view.get("id", 0))
	if id <= 0 or GameSession._busy or (GameSession.kind == GameSession.Kind.ONLINE and GameSession.match_id() == id):
		return
	var ui := _ui()
	if GameSession.kind == GameSession.Kind.PRACTICE and GameSession.status() in ["setup", "active"]:
		if ui and id != _offered_follow:
			_offered_follow = id
			ui.confirm("Your online game on your other device is on. Open it here?", "Open it", _show_followed.bind(view), false)
		return
	_show_followed(view)


## MatchFollow reaches the device that started the game too: give its own request (Quick Match,
## Ranked, a room) a moment to open the game first, so it isn't opened twice.
func _follow_soon(hint_id: int) -> void:
	await get_tree().create_timer(FOLLOW_EVENT_DELAY).timeout
	follow_current(hint_id)


func _show_followed(view: Dictionary) -> void:
	var res: Dictionary = await adopt_match({"ok": true, "status": 200, "data": {"match": view}, "error": ""})
	var ui := _ui()
	if res.ok and ui:
		ui.toast("Your game from your other device.", AppTheme.BLUE)


## The player's unfinished online game ({} when there's none, or the server can't be reached).
func _current_match() -> Dictionary:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/games/current")
	var view: Variant = res.data.get("match") if res.ok else null
	return view if view is Dictionary else {}


# --- Room links ---------------------------------------------------------------------------------

## Quick invite: opens your table (the room you're hosting, or a new private one with `mode`) with a
## link to it, in one go. Like hosting, success switches to the HUD; res has `url` and
## data.expires_at, like room_link.
func quick_invite(mode := PowerupLibrary.MODE_SELECT) -> Dictionary:
	var request := func() -> Dictionary: return await ApiManager.request(HTTPClient.METHOD_POST, "/api/rooms/quick-invite", {"powerup_mode": mode})
	var res := friendly(await GameSession._online_request(request))
	if res.ok:
		res["url"] = link_url(int(res.data.get("room_id", 0)), str(res.data.get("code", "")), str(res.data.get("url", "")))
	return res


## Before logging in: who sent a link and whether it still works ({status: open | used | expired |
## closed | invalid, host: PlayerCard, ...}), or {} when the server can't be reached.
func link_preview(room_id: int, code: String) -> Dictionary:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/rooms/%d/invite?code=%s" % [room_id, code.uri_encode()], null, false)
	if res.ok and res.data is Dictionary:
		return res.data
	return {"status": "invalid"} if int(res.status) == 404 else {}


## A shareable link to your waiting room: {ok, url, data: {code, expires_at}}. Whoever opens it is
## seated straight in (one use, 30 minutes); the room's password never goes in it.
func room_link(room_id: int) -> Dictionary:
	var res := friendly(await ApiManager.request(HTTPClient.METHOD_POST, "/api/rooms/%d/link" % room_id))
	if res.ok:
		res["url"] = link_url(room_id, str(res.data.get("code", "")), str(res.data.get("url", "")))
	return res


## This page's address with the room and code (the server's URL off the web).
static func link_url(room_id: int, code: String, fallback := "") -> String:
	var base := ""
	if OS.has_feature("web"):
		var here: Variant = JavaScriptBridge.eval("window.location.origin + window.location.pathname", true)
		base = str(here) if here is String else ""
	if base == "":
		if fallback != "":
			return fallback
		base = ApiManager.base_url + "/"
	return "%s?room=%d&code=%s" % [base, room_id, code.uri_encode()]


func join_with_code(room_id: int, code: String) -> Dictionary:
	var request := func() -> Dictionary: return await ApiManager.request(HTTPClient.METHOD_POST, "/api/rooms/%d/join" % room_id, {"code": code})
	return friendly(await GameSession._online_request(request))


## Opens a shared room link once logged in (also used by tests and other entry points).
func open_link(room_id: int, code: String) -> void:
	_pending_link = {"room": room_id, "code": code}
	if ApiManager.is_logged_in():
		_use_link()


## {room, code} from "?room=<id>&code=<code>", or {}.
static func parse_link(query: String) -> Dictionary:
	var room := 0
	var code := ""
	for pair in query.trim_prefix("?").split("&", false):
		var key := pair.get_slice("=", 0)
		var value := pair.get_slice("=", 1).uri_decode() if pair.contains("=") else ""
		if key == "room":
			room = int(value)
		elif key == "code":
			code = value
	return {"room": room, "code": code} if room > 0 and code != "" else {}


## Reads a shared link from the page address (web), then clears it from the address bar. The
## browser keeps it (LINK_KEY) until it's used, so signing up, Continue with Google's round trip or
## coming back later still ends at the friend's table.
func _read_link() -> void:
	if not OS.has_feature("web"):
		return
	var query: Variant = JavaScriptBridge.eval("window.location.search", true)
	var link := parse_link(str(query) if query is String else "")
	if not link.is_empty():
		JavaScriptBridge.eval("history.replaceState(null, '', window.location.pathname + window.location.hash)", true)
		_keep_link(link)
	else:
		link = _kept_link()
	if not link.is_empty():
		_pending_link = link


## A link opened before logging in: who's inviting, over Sign up (Log in is a tab away); the link
## is used as soon as they're in. A link that no longer works says so instead.
func _invite_to_sign_up() -> void:
	var link := _pending_link
	var preview := await link_preview(int(link["room"]), str(link["code"]))
	var ui := _ui()
	if ui == null or ApiManager.is_logged_in() or _pending_link != link:
		return
	var status := str(preview.get("status", "open"))  # Offline: try it once they're in.
	if status != "open":
		_forget_link()
		ui.toast(LINK_GONE.get(status, LINK_GONE["invalid"]), AppTheme.RED)
		return
	ui.show_screen("auth", {"mode": "register", "next": "home", "invite": preview})


func _use_link() -> void:
	if _pending_link.is_empty() or not ApiManager.is_logged_in():
		return
	var link := _pending_link
	_forget_link()
	var res: Dictionary = await join_with_code(int(link["room"]), str(link["code"]))
	var ui := _ui()
	if ui and not res.ok:
		var why := field_error(res, "code")
		ui.toast(why if why != "" else str(res.error), AppTheme.RED)


func _keep_link(link: Dictionary) -> void:
	var saved := JSON.stringify({"room": link["room"], "code": link["code"], "at": Time.get_unix_time_from_system()})
	JavaScriptBridge.eval("try { localStorage.setItem(%s, %s); } catch (e) {}" % [JSON.stringify(LINK_KEY), JSON.stringify(saved)], true)


## The link the browser kept, while it's recent ({} otherwise).
func _kept_link() -> Dictionary:
	var saved: Variant = JavaScriptBridge.eval("(function () { try { return localStorage.getItem(%s) || ''; } catch (e) { return ''; } })()" % JSON.stringify(LINK_KEY), true)
	var data: Variant = JSON.parse_string(str(saved)) if saved is String and saved != "" else null
	if not data is Dictionary or Time.get_unix_time_from_system() - float(data.get("at", 0.0)) > LINK_KEEP_SECONDS:
		return {}
	return parse_link("room=%d&code=%s" % [int(data.get("room", 0)), str(data.get("code", "")).uri_encode()])


func _forget_link() -> void:
	_pending_link = {}
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.removeItem(%s); } catch (e) {}" % JSON.stringify(LINK_KEY), true)


# --- Rematch ------------------------------------------------------------------------------------

## Offer a rematch after an online game, or accept the opponent's offer. When it starts, the new
## match (colours swapped, same powerup rules) is loaded. data.status: waiting | started.
func request_rematch(match_id: int) -> Dictionary:
	var res := friendly(await ApiManager.request(HTTPClient.METHOD_POST, "/api/games/%d/rematch" % match_id))
	if res.ok and str(res.data.get("status", "")) == "started" and res.data.get("match") is Dictionary:
		toasts.dismiss("rematch:%d" % match_id)
		var loaded: Dictionary = await adopt_match(res)
		if not loaded.ok:
			return friendly(loaded)
		var ui := _ui()
		if ui:
			ui.close_dialog()
	return res


## Withdraw your offer, or decline theirs.
func withdraw_rematch(match_id: int) -> void:
	toasts.dismiss("rematch:%d" % match_id)
	await ApiManager.request(HTTPClient.METHOD_DELETE, "/api/games/%d/rematch" % match_id)


## data.status: none | waiting | offered | started | declined | cancelled | expired.
func rematch_status(match_id: int) -> Dictionary:
	return await ApiManager.request(HTTPClient.METHOD_GET, "/api/games/%d/rematch" % match_id)


## Loads a started rematch if you're still looking at the old game (or nothing else).
func open_rematch(rematch: Dictionary) -> void:
	var new_id := int(rematch.get("new_match_id", 0))
	var old_id := int(rematch.get("match_id", 0))
	if new_id <= 0 or GameSession.match_id() == new_id:
		return
	if GameSession.has_match() and GameSession.match_id() != old_id:
		return  # Busy with another game.
	var res: Dictionary = await GameSession.open_match(new_id)
	var ui := _ui()
	if ui and res.ok:
		ui.close_dialog()


func _on_rematch_update(data: Dictionary) -> void:
	var rematch: Dictionary = data.get("rematch") if data.get("rematch") is Dictionary else {}
	var type := str(data.get("type", ""))
	var old_id := int(rematch.get("match_id", 0))
	var user: Dictionary = data.get("user") if data.get("user") is Dictionary else {}
	var on_card := GameSession.match_id() == old_id and GameSession.status() == "finished"
	match type:
		"requested":
			if not on_card and not is_blocked(int(user.get("id", 0))):
				toasts.show_offer({
					"key": "rematch:%d" % old_id,
					"user": user,
					"title": Lang.t("%s wants a rematch!") % str(user.get("username", Lang.t("Your opponent"))),
					"expires_at": str(rematch.get("expires_at", "")),
					"accept_text": "Rematch",
					"decline_text": "No thanks",
					"accept": func() -> void: request_rematch(old_id),
					"decline": func() -> void: withdraw_rematch(old_id),
				})
		"started":
			toasts.dismiss("rematch:%d" % old_id)
			open_rematch(rematch)
		_:
			toasts.dismiss("rematch:%d" % old_id)
	rematch_update.emit(type, rematch)


# --- Blocks and reports -------------------------------------------------------------------------

func load_blocks() -> void:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/blocks")
	if res.ok and res.data.get("data") is Array:
		blocked = {}
		for card: Variant in res.data["data"]:
			if card is Dictionary:
				blocked[int(card.get("id", 0))] = card
		blocks_changed.emit()


## Block a player: no requests, invites or rematches between you, and their chat lines vanish.
func block_player(user: Dictionary) -> Dictionary:
	var res := friendly(await ApiManager.request(HTTPClient.METHOD_POST, "/api/blocks", {"user_id": int(user.get("id", 0))}))
	if res.ok:
		blocked[int(user.get("id", 0))] = user
		var kept: Array[Dictionary] = []
		for message in global_messages:
			if not is_blocked_message(message):
				kept.append(message)
		global_messages = kept
		blocks_changed.emit()
		load_friends()
	return res


func unblock_player(user_id: int) -> Dictionary:
	var res := friendly(await ApiManager.request(HTTPClient.METHOD_DELETE, "/api/blocks/%d" % user_id))
	if res.ok:
		blocked.erase(user_id)
		blocks_changed.emit()
	return res


## `reason`: one of REPORT_REASONS' keys.
func report_player(user_id: int, reason: String, note := "", match_id := 0) -> Dictionary:
	var body := {"user_id": user_id, "reason": reason}
	if note.strip_edges() != "":
		body["note"] = note.strip_edges().left(500)
	if match_id > 0:
		body["match_id"] = match_id
	var res := friendly(await ApiManager.request(HTTPClient.METHOD_POST, "/api/reports", body))
	if not res.ok and int(res.status) in [409, 429]:
		res.error = str(res.data.get("message", res.error))
	return res


func is_blocked(user_id: int) -> bool:
	return blocked.has(user_id)


## Whether a chat line comes from a player you blocked.
func is_blocked_message(message: Dictionary) -> bool:
	var user: Variant = message.get("user")
	return user is Dictionary and blocked.has(int((user as Dictionary).get("id", 0)))


## The UI root, for toasts and screens from here (null in tests without the main scene).
func _ui() -> UIRoot:
	return get_tree().root.find_child("UI", true, false) as UIRoot
