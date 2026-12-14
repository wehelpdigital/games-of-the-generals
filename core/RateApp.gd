class_name RateApp
extends RefCounted
## Rating the game on Google Play, in the Android app. Settings → About → "Rate the game" opens its
## Play Store page. And after the player's third win, back on the home screen, a small card asks
## (RatePrompt): Rate it, Not now (it asks again six wins later, three times at most) or Don't ask
## again. Never in Boot Camp, mid-match, over another dialog or over an ad. Google's rules: nothing
## is given for a rating, and the card asks no question about whether they like the game first.
## The counts live in user://settings.cfg (UIRoot.setting).
##
##     RateApp.note_win(ui)    # GameHUD: the player won a game
##     RateApp.maybe_ask(ui)   # UIRoot: a home screen opened

const PACKAGE := "com.dragonscalegames.salpakan"
const STORE_URL := "https://play.google.com/store/apps/details?id=" + PACKAGE
const MARKET_URL := "market://details?id=" + PACKAGE  ## Opens the Play Store app itself.
const FIRST_ASK_WINS := 3
const ASK_AGAIN_WINS := 6
const MAX_ASKS := 3
const ASK_DELAY_SECONDS := 1.2  ## After the home screen opens, so it doesn't pop up mid-transition.
const KEY_WINS := "rate_wins"
const KEY_NEXT := "rate_next"  ## The win count at which the card asks next.
const KEY_ASKS := "rate_asks"
const KEY_DONE := "rate_done"  ## Rated, or asked not to be asked again.

## Tests: pretend to be the Android app (open_store() then only records the address).
static var test_android := false
static var last_opened := ""
static var _asking := false


static func available() -> bool:
	return OS.has_feature("android") or test_android


## The game's Play Store page: in the Play Store app, else in the browser.
static func open_store() -> void:
	last_opened = MARKET_URL
	if not OS.has_feature("android"):
		return
	if OS.shell_open(MARKET_URL) != OK:
		last_opened = STORE_URL
		OS.shell_open(STORE_URL)


## The player won a game (not a Boot Camp one).
static func note_win(ui: UIRoot) -> void:
	if not available() or ui == null or GameSession.tutorial != null:
		return
	ui.set_setting(KEY_WINS, int(ui.setting(KEY_WINS, 0)) + 1)


## Whether the card should ask now.
static func due(ui: UIRoot) -> bool:
	if not available() or ui == null or bool(ui.setting(KEY_DONE, false)):
		return false
	return int(ui.setting(KEY_WINS, 0)) >= int(ui.setting(KEY_NEXT, FIRST_ASK_WINS))


## Coroutine: a home screen just opened; asks if it's time and nothing else is in the way.
static func maybe_ask(ui: UIRoot) -> void:
	if _asking or not due(ui):
		return
	_asking = true
	await ui.get_tree().create_timer(ASK_DELAY_SECONDS).timeout
	_asking = false
	if not is_instance_valid(ui) or not due(ui) or not (ui.current_name in UIRoot.HOME_SCREENS):
		return
	if ui.dialog_open() or Ads.showing or Ads.app_open_showing or GameSession.has_match():
		return  # The next time home opens.
	var asks := int(ui.setting(KEY_ASKS, 0)) + 1
	ui.set_setting(KEY_ASKS, asks)
	ui.set_setting(KEY_NEXT, int(ui.setting(KEY_WINS, 0)) + ASK_AGAIN_WINS)
	if asks >= MAX_ASKS:
		ui.set_setting(KEY_DONE, true)
	RatePrompt.open(ui)


## The card's answer: rate (the Play Store page), or never ask again. "Not now" changes nothing.
static func answer(ui: UIRoot, rate: bool, never := false) -> void:
	if rate or never:
		ui.set_setting(KEY_DONE, true)
	if rate:
		open_store()
