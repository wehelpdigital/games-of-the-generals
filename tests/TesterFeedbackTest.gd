extends SmokeTestBase
## What the closed test's testers asked for (December 2026), offline:
## - password fields have an eye that shows and hides the password (AppTheme.field);
## - the privacy policy and the terms open in the game (LegalScreen, from GET /api/legal/<page>),
##   with bold words and links, kept for reading offline, and a way to the web page;
## - Settings has Share the game (the game's page on the studio website, a ready-made line) and,
##   in the Android app, Rate the game (the Play Store page);
## - after the third win the home screen asks for a Google Play rating, once, then six wins later
##   at most twice more; Don't ask again stops it; never over another dialog (RateApp, RatePrompt);
## - How to Play's FAQ answers the account questions and ends in Help & support.
##   godot --headless --path . --audio-driver Dummy res://tests/TesterFeedbackTest.tscn

const LEGAL := {
	"page": "privacy", "title": "Privacy policy", "updated": "Last updated 15 December 2026",
	"url": "https://studio.example/privacy",
	"blocks": [
		{"type": "p", "depth": 0, "runs": [{"text": "This policy covers our games."}]},
		{"type": "h2", "depth": 0, "runs": [{"text": "What we collect"}]},
		{"type": "li", "depth": 1, "runs": [{"text": "Your account:", "bold": true}, {"text": " your username."}]},
		{"type": "li", "depth": 2, "runs": [{"text": "your email address;"}]},
		{"type": "p", "depth": 0, "runs": [{"text": "See the "}, {"text": "terms", "link": "https://studio.example/terms"}, {"text": "."}]},
	],
}
const RATE_KEYS := ["rate_wins", "rate_next", "rate_asks", "rate_done"]

var _requests: Array = []
var _offline := false
var _saved := {}


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	await boot()
	var ui: UIRoot = main.get_node("UI")
	var settings: ConfigFile = ui.get("_settings")
	for key: String in RATE_KEYS:
		_saved[key] = settings.get_value("ui", key) if settings.has_section_key("ui", key) else null
		if settings.has_section_key("ui", key):
			settings.erase_section_key("ui", key)
	for page: String in ["privacy", "terms"]:
		DirAccess.remove_absolute(LegalScreenCache.path(page))
	ApiManager.mock = _mock
	await frames(3)

	await _password_eye(ui)
	await _legal(ui)
	await _settings(ui)
	await _rating(ui)
	await _faq(ui)

	ApiManager.mock = Callable()
	RateApp.test_android = false
	for key: String in RATE_KEYS:
		if _saved[key] == null:
			if settings.has_section_key("ui", key):
				settings.erase_section_key("ui", key)
		else:
			settings.set_value("ui", key, _saved[key])
	settings.save(UIRoot.SETTINGS_FILE)
	for page: String in ["privacy", "terms"]:
		DirAccess.remove_absolute(LegalScreenCache.path(page))
	finish()


func _mock(method: int, path: String, _body: Variant) -> Dictionary:
	_requests.append(path)
	if method == HTTPClient.METHOD_GET and path == "/api/legal/privacy" and not _offline:
		return {"ok": true, "status": 200, "data": LEGAL.duplicate(true), "error": ""}
	return {"ok": false, "status": 0, "data": {}, "error": "Can't reach the server (mock)."}


func _password_eye(ui: UIRoot) -> void:
	var field := AppTheme.field("Password", true)
	ui.add_child(field)
	await frames(1)
	var eye := field.get_node_or_null("Reveal") as Button
	check(eye != null and field.secret and field.right_icon != null, "a password field has an eye at its right end, and the text keeps clear of it")
	if eye:
		eye.button_pressed = true
		check(not field.secret, "the eye shows the password")
		eye.button_pressed = false
		check(field.secret, "and hides it again")
		eye.button_pressed = true
		AppTheme.hide_secret(field)
		check(field.secret and not eye.button_pressed, "a form that's reopened hides it again")
	check(AppTheme.field("Name").get_node_or_null("Reveal") == null, "other fields have no eye")
	field.queue_free()
	ui.show_screen("auth", {"mode": "register"})
	await frames(2)
	var eyes := ui.screen("auth").find_children("Reveal", "Button", true, false)
	check(eyes.size() == 2, "the sign-up form's two password fields both have one (%d)" % eyes.size())


func _legal(ui: UIRoot) -> void:
	ui.show_screen("settings", {"back": "title"})
	await frames(2)
	var privacy := _button(ui.screen("settings"), "Privacy policy")
	check(privacy != null, "Settings has Privacy policy")
	if privacy == null:
		return
	privacy.pressed.emit()
	await frames(3)
	check(ui.current_name == "legal", "it opens in the game, not the browser (%s)" % ui.current_name)
	var screen := ui.screen("legal")
	var texts := _texts(screen)
	check(texts.has("Privacy policy") and texts.has("Last updated 15 December 2026") and texts.has("What we collect"),
		"with its title, date and headings, from the server")
	var riches := screen.find_children("*", "RichTextLabel", true, false)
	var all_text := " ".join(riches.map(func(r: RichTextLabel) -> String: return r.get_parsed_text()))
	check(all_text.contains("Your account: your username.") and all_text.contains("your email address;"), "and its paragraphs and list items")
	check(texts.count("•") == 1 and texts.count("–") == 1, "list items have bullets, a sub-list's its own")
	check(_requests.has("/api/legal/privacy") and FileAccess.file_exists(LegalScreenCache.path("privacy")), "the page is kept for reading offline")
	check(_button(screen, "On the web") != null, "its title bar opens the web page too")

	_offline = true
	ui.show_screen("settings")
	await frames(2)
	_button(ui.screen("settings"), "Privacy policy").pressed.emit()
	await frames(3)
	check(_texts(ui.screen("legal")).has("What we collect"), "offline, the copy kept from last time shows")
	ui.show_screen("settings")
	await frames(2)
	_button(ui.screen("settings"), "Terms of use").pressed.emit()
	await frames(3)
	var terms := _texts(ui.screen("legal"))
	check(terms.has("Terms of use") and terms.any(func(t: String) -> bool: return t.begins_with("Couldn't load the terms of use")),
		"a page never read, offline, says so (%s)" % ", ".join(terms.slice(0, 3)))
	check(_button(ui.screen("legal"), "Try again") != null and _button(ui.screen("legal"), "Open on the web") != null,
		"with Try again and Open on the web")
	_offline = false
	ui.show_screen("settings")
	await frames(2)


func _settings(ui: UIRoot) -> void:
	var settings := ui.screen("settings")
	check(_button(settings, "Share the game") != null, "Settings has Share the game")
	check(_button(settings, "Rate the game") == null, "and no Rate the game outside the Android app")
	_button(settings, "Share the game").pressed.emit()
	await frames(3)
	var sheets := ui.find_children("*", "ShareSheet", true, false)
	check(sheets.size() == 1, "Share the game opens the share dialog")
	if sheets.size() == 1:
		var sheet_texts := _texts(sheets[0])
		check(sheet_texts.has("Share the game") and sheet_texts.has(Share.game_message()), "with a line about the game ready to send")
		check(sheet_texts.has("DRAGONSCALEGAMES.DIGITAL"), "and a link to the game's page on the studio website")
	check(Share.game_page().ends_with("/games/salpakan-tactics") and Share.game_page().begins_with("https://"), "the game's page: %s" % Share.game_page())
	check(not Share.can_device_share() and not Share.android_share("hi", Share.game_page()), "Android's share sheet only in the Android app")
	var uri := Share.android_share_uri("Try it; 100% fun #1?", "https://x.test/a?b=c&d=e")
	var text_extra := uri.get_slice("S.android.intent.extra.TEXT=", 1).get_slice(";end", 0)
	check(uri.begins_with("intent:#Intent;action=android.intent.action.SEND;type=text/plain;") and uri.ends_with(";end"), "Android's share intent: ACTION_SEND of plain text (%s)" % uri)
	check(text_extra.uri_decode() == "Try it; 100% fun #1? https://x.test/a?b=c&d=e" and not (";" in text_extra or "#" in text_extra or " " in text_extra),
		"the text is percent-encoded, so ; # and spaces can't break the intent")
	ui.close_dialog()
	await frames(2)


func _rating(ui: UIRoot) -> void:
	RateApp.test_android = true
	ui.close_dialog()
	ui.show_screen("settings")
	await frames(2)
	# Settings was built before: rebuild it the way an Android start does.
	var fresh: Screen = load("res://ui/screens/SettingsScreen.gd").new()
	fresh.ui = ui
	add_child(fresh)
	await frames(1)
	check(_button(fresh, "Rate the game") != null, "the Android app's Settings has Rate the game")
	fresh.queue_free()

	ui.show_screen("title")
	await frames(2)
	for i in 2:
		RateApp.note_win(ui)
	check(not RateApp.due(ui), "two wins: no rating card yet")
	RateApp.note_win(ui)
	check(RateApp.due(ui), "the third win: it's due")
	ui.show_screen("settings")
	await frames(1)
	ui.show_screen("title")
	await get_tree().create_timer(RateApp.ASK_DELAY_SECONDS + 0.3).timeout
	var cards := ui.find_children("*", "RatePrompt", true, false)
	check(cards.size() == 1, "back home, the card asks for a rating")
	if cards.size() == 1:
		var card_texts := _texts(cards[0])
		check(card_texts.has("Rate on Google Play") and card_texts.has("Not now") and card_texts.has("Don't ask again"),
			"Rate on Google Play, Not now or Don't ask again")
		check(not card_texts.any(func(t: String) -> bool: return t.contains("?") and t.to_lower().contains("like")),
			"it asks no question about liking the game first (Google's rule)")
		_button(cards[0], "Not now").pressed.emit()
		await frames(2)
	check(not RateApp.due(ui) and int(ui.setting("rate_next", 0)) == 9, "Not now: it asks again six wins later")

	for i in 6:
		RateApp.note_win(ui)
	ui.confirm("Something else?", "OK", func() -> void: pass)
	ui.show_screen("title")
	await frames(1)
	ui.confirm("Something else?", "OK", func() -> void: pass)
	await get_tree().create_timer(RateApp.ASK_DELAY_SECONDS + 0.3).timeout
	check(ui.find_children("*", "RatePrompt", true, false).is_empty() and RateApp.due(ui), "never over another dialog: it waits for the next time home opens")
	ui.close_dialog()
	await frames(2)
	ui.show_screen("settings")
	await frames(1)
	ui.show_screen("title")
	await get_tree().create_timer(RateApp.ASK_DELAY_SECONDS + 0.3).timeout
	cards = ui.find_children("*", "RatePrompt", true, false)
	check(cards.size() == 1, "and asks then")
	if cards.size() == 1:
		_button(cards[0], "Rate on Google Play").pressed.emit()
		await frames(2)
	check(RateApp.last_opened == RateApp.MARKET_URL, "Rate opens the game's Play Store page (%s)" % RateApp.last_opened)
	for i in 20:
		RateApp.note_win(ui)
	check(not RateApp.due(ui), "and after a rating it never asks again")

	ui.set_setting("rate_done", false)
	ui.set_setting("rate_next", 0)
	ui.show_screen("settings")
	await frames(1)
	ui.show_screen("title")
	await get_tree().create_timer(RateApp.ASK_DELAY_SECONDS + 0.3).timeout
	cards = ui.find_children("*", "RatePrompt", true, false)
	if cards.size() == 1:
		_button(cards[0], "Don't ask again").pressed.emit()
		await frames(2)
	check(cards.size() == 1 and bool(ui.setting("rate_done", false)) and not RateApp.due(ui), "Don't ask again stops it")
	RateApp.test_android = false
	check(not RateApp.available(), "no rating card outside the Android app")


func _faq(ui: UIRoot) -> void:
	ui.show_screen("how_to_play", {"back": "title"})
	await frames(3)
	var texts := _texts(ui.screen("how_to_play"))
	for question: String in ["Does it work offline?", "What can I buy?", "How do I report or block a player?", "I forgot my password.", "How do I delete my account?"]:
		check(texts.has(question), "How to Play's FAQ: %s" % question)
	check(_button(ui.screen("how_to_play"), "Still stuck? Help & support") != null, "and it ends in Help & support")


func _texts(node: Node) -> Array:
	var out: Array = []
	for l: Label in node.find_children("*", "Label", true, false):
		out.append(l.text)
	for b: Button in node.find_children("*", "Button", true, false):
		out.append(b.text)
	return out


func _button(node: Node, text: String) -> Button:
	for b: Button in node.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null


class LegalScreenCache:
	static func path(page: String) -> String:
		return "user://legal_%s.json" % page
