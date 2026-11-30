class_name Share
extends RefCounted
## Sharing the game to social apps: Facebook, X, Messenger, WhatsApp, copy link, and the
## browser's own share sheet (Web Share API) when the device has one. Opening a share page counts
## toward rank tasks (Profile.record_share); the server trusts the player on that. The link shows
## the share card (CARD here; the website's og:image, see web/shell.src.html) wherever it's posted.
##
##     await Share.share_to(ui, "whatsapp")   # The share dialog and the dashboard's Invite card.
##     await Share.share_to(ui, "x", Callable(), url, Share.invite_message())   # A link to your table.

const URL := "https://games-of-the-generals-web-production-6zraos.laravel.cloud/"
## The picture a shared link shows (tools/brand/make_social_card.py), at half size.
const CARD := preload("res://assets/brand/social_card.jpg")
const WEB_SHARE_SECONDS := 180.0  ## The device's share sheet: how long to wait for an answer.

const PLATFORMS := [
	{"key": "facebook", "label": "Facebook", "color": Color("1877f2")},
	{"key": "messenger", "label": "Messenger", "color": Color("a033ff")},
	{"key": "x", "label": "X", "color": Color("15141a")},
	{"key": "whatsapp", "label": "WhatsApp", "color": Color("25d366")},
	{"key": "copy_link", "label": "Copy link", "color": Color("ffcf3f")},
]

static var _js_done: JavaScriptObject  # Kept alive while the browser share sheet is open.


## The brag line for the player's current rank.
static func message(profile: Dictionary) -> String:
	var tier := PlayerRanks.clamp_tier(profile.get("rank_tier", 0))
	if tier == 0:
		return "I'm playing Salpakan Tactics! - 3D Salpakan online, free in your browser. Think you can beat me?"
	return "I just ranked up to %s in Salpakan Tactics! Think you can beat me?" % PlayerRanks.name_of(tier)


static func url_for(platform: String, text: String, link := URL) -> String:
	match platform:
		"facebook":
			return "https://www.facebook.com/sharer/sharer.php?u=%s&quote=%s" % [link.uri_encode(), text.uri_encode()]
		"messenger":
			if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
				return "fb-messenger://share/?link=%s" % link.uri_encode()
			return "https://www.facebook.com/sharer/sharer.php?u=%s" % link.uri_encode()
		"x":
			return "https://twitter.com/intent/tweet?text=%s&url=%s" % [text.uri_encode(), link.uri_encode()]
		"whatsapp":
			return "https://wa.me/?text=%s" % (text + " " + link).uri_encode()
	return link


## The line that goes with a link to your table (QuickInviteSheet).
static func invite_message() -> String:
	return "Come play Salpakan Tactics! with me. Tap the link to sit down at my table:"


## Opens the share page (or copies the link). Returns false if nothing could be opened.
static func send(platform: String, text: String, link := URL) -> bool:
	if platform == "copy_link":
		DisplayServer.clipboard_set(text + " " + link)
		return true
	return OS.shell_open(url_for(platform, text, link)) == OK


static func can_web_share() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("!!(navigator.share)", true))


## The device's own share sheet (phones, some desktop browsers). `on_done(shared: bool)`.
static func web_share(text: String, on_done: Callable, link := URL) -> void:
	if not can_web_share():
		on_done.call(false)
		return
	_js_done = JavaScriptBridge.create_callback(func(args: Array) -> void:
		on_done.call(args.size() > 0 and bool(args[0])))
	var window := JavaScriptBridge.get_interface("window")
	window.__gotgShareDone = _js_done
	JavaScriptBridge.eval("""
		navigator.share({title: 'Salpakan Tactics!', text: %s, url: %s})
			.then(function () { window.__gotgShareDone(true); })
			.catch(function () { window.__gotgShareDone(false); });
	""" % [JSON.stringify(text), JSON.stringify(link)], true)


## Coroutine: shares the brag line and the link to `platform` (a PLATFORMS key, or "other" for the
## device's own share sheet), says so for Copy link, and once it went out counts it for the level
## tasks and the day's reward, XP and credits for the first share of the day (a toast says how much). `sent` runs as soon as it went out (the share
## dialog closes then). Resolves to whether it went out. `link` and `text` share something else (an
## invite to your table) instead of the game and the brag line.
static func share_to(ui: UIRoot, platform: String, sent := Callable(), link := URL, text := "") -> bool:
	if text == "":
		text = message(Profile.data)
	var shared := true
	if platform == "other":
		shared = await _await_web_share(text, link)
	else:
		shared = send(platform, text, link)
		if platform == "copy_link" and ui:
			ui.toast("Link copied! Paste it anywhere." if link == URL else "Invite link copied! Paste it to a friend.", AppTheme.MINT)
	if not shared:
		return false
	if sent.is_valid():
		sent.call()
	Analytics.event("share", {"method": platform})
	if not ApiManager.is_logged_in():
		return true
	var res: Dictionary = await Profile.record_share(platform)
	if res.ok and ui:
		var xp := int(res.data.get("xp_awarded", 0))
		var credits := int(res.data.get("credits_awarded", 0))
		var paid: Array[String] = []
		if xp > 0:
			paid.append("+%d XP" % xp)
		if credits > 0:
			paid.append("%s +%s" % [EconomyUi.COIN, ProfileUi.grouped(credits)])
		ui.toast(("%s for sharing!" % "  ".join(paid)) if not paid.is_empty() else "Thanks for sharing!", AppTheme.MINT if not paid.is_empty() else AppTheme.INK)
		if credits > 0:
			Sfx.play(ui, "coins")
	return true


static func _await_web_share(text: String, link := URL) -> bool:
	var result := [false, false]  # [finished, shared]
	web_share(text, func(ok: bool) -> void:
		result[0] = true
		result[1] = ok, link)
	var tree := Engine.get_main_loop() as SceneTree
	var deadline := Time.get_ticks_msec() + int(WEB_SHARE_SECONDS * 1000.0)
	while not result[0] and Time.get_ticks_msec() < deadline:
		await tree.process_frame
	return bool(result[1])
