class_name Share
extends RefCounted
## Sharing the game to social apps: Facebook, X, Messenger, WhatsApp, copy link, and the
## device's own share sheet: the browser's (Web Share API) where it has one, and Android's. Opening a share page counts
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


## The game's page on the studio website (ServerConfig website_url): the trailer, Play in the browser
## and the app's store link. Settings → Share the game sends this one.
const GAME_PAGE_PATH := "/games/salpak-generals"
const WEBSITE := "https://dragonscalegames.digital"


## The brag line for the player's current rank.
static func message(profile: Dictionary) -> String:
	var tier := PlayerRanks.clamp_tier(profile.get("rank_tier", 0))
	if tier == 0:
		return "I'm playing Salpak Generals! It's the classic board game of hidden ranks, in 3D. Think you can beat me?"
	return Lang.t("I just ranked up to %s in Salpak Generals! Think you can beat me?") % PlayerRanks.name_of(tier)


## Settings → Share the game: the line that goes with the game's page.
static func game_message() -> String:
	return "Try Salpak Generals! It's the classic board game of hidden ranks, in 3D. Play friends online or the AI, on Android or in your browser:"


## The game's page on the studio website.
static func game_page() -> String:
	var site: Variant = ServerConfig.get_value("website_url", null)
	var base := str(site).rstrip("/") if site is String and str(site).begins_with("https://") else WEBSITE
	return base + GAME_PAGE_PATH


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
	return "Come play Salpak Generals! with me. Tap the link to sit down at my table:"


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


## The device has its own share sheet ("More apps..."): the browser's (Web Share API) or Android's.
static func can_device_share() -> bool:
	return can_web_share() or (OS.has_feature("android") and Engine.has_singleton("AndroidRuntime"))


## Android's own share sheet (every app that takes text): an ACTION_SEND intent in a chooser, made
## through JavaClassWrapper. The intent is written as an intent: URI (android_share_uri) and read by
## Intent.parseUri, so no call has to pick between Java overloads (Intent.putExtra has a dozen).
## Returns false if it couldn't be opened. Android doesn't say whether the player then shared it.
static func android_share(text: String, link: String) -> bool:
	if not (OS.has_feature("android") and Engine.has_singleton("AndroidRuntime")):
		return false
	var activity: Variant = Engine.get_singleton("AndroidRuntime").call("getActivity")
	var intents: Variant = JavaClassWrapper.wrap("android.content.Intent")
	if activity == null or intents == null:
		return false
	var intent: Variant = intents.call("parseUri", android_share_uri(text, link), 0)
	if intent == null:
		return false
	var chooser: Variant = intents.call("createChooser", intent, "Share Salpak Generals!")
	if chooser == null:
		return false
	activity.call("startActivity", chooser)
	return true


## ACTION_SEND of plain text, as Android's intent: URI ("S." extras are strings, %-encoded).
static func android_share_uri(text: String, link: String) -> String:
	var body := (text + " " + link).strip_edges()
	return "intent:#Intent;action=android.intent.action.SEND;type=text/plain;S.android.intent.extra.SUBJECT=%s;S.android.intent.extra.TEXT=%s;end" % [
		"Salpak Generals!".uri_encode(), body.uri_encode()]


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
		navigator.share({title: 'Salpak Generals!', text: %s, url: %s})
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
	if platform == "other" and OS.has_feature("android"):
		shared = android_share(text, link)
	elif platform == "other":
		shared = await _await_web_share(text, link)
	else:
		shared = send(platform, text, link)
		if platform == "copy_link" and ui:
			ui.toast("Link copied! Paste it anywhere." if link in [URL, game_page()] else "Invite link copied! Paste it to a friend.", AppTheme.MINT)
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
			paid.append(Lang.t("+%d XP") % xp)
		if credits > 0:
			paid.append("%s +%s" % [EconomyUi.COIN, ProfileUi.grouped(credits)])
		ui.toast((Lang.t("%s for sharing!") % "  ".join(paid)) if not paid.is_empty() else Lang.t("Thanks for sharing!"), AppTheme.MINT if not paid.is_empty() else AppTheme.INK)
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
