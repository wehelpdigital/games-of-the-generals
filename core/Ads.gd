class_name Ads
extends RefCounted
## Ads for free players in the Android app (never on Steam, whose rules forbid them, nor in the browser
## or other desktop builds): one interstitial after the end of each game, shown once
## the game-over card is up (after the victory finale). Never after a cancelled match, never in
## Boot Camp, at most one per game, and never for players who bought No Ads (`ad_free` on the
## account; Store.buy_remove_ads) or when the admin turned ads off (ServerConfig "ads").
##
## Talks to the AdMob plugin's engine singletons when they're there (Poing Studios' godot-admob-plugin
## for Godot 4, added at Android-port time: "PoingGodotAdMob" initialize(); "PoingGodotAdMobInterstitialAd"
## create() -> uid, load(unit, request, keywords, uid), show(uid), destroy(uid) and its
## on_interstitial_ad_* signals, which the plugin's InterstitialAd.gd wraps). Without them (web,
## desktop, the editor) every call is a no-op.
##
## The ad unit comes from the server (admin setting admob_interstitial_android); empty means Google's
## official test unit, so a build never shows real ads by accident.
##
##     Ads.prepare()                                  # a match is starting: load one ahead
##     Ads.after_game(GameSession.games_finished)     # the game-over card is up: show it

const ADMOB := "PoingGodotAdMob"
const INTERSTITIAL := "PoingGodotAdMobInterstitialAd"
const TEST_INTERSTITIAL_ANDROID := "ca-app-pub-3940256099942544/1033173712"  ## Google's test ads.
const REQUEST_AGENT := "Godot-PoingStudios-Salpakan"

## Tests: pretend to be the Android app, with these objects as the plugin's singletons.
static var test_android := false
static var test_singletons: Dictionary = {}

static var shown_count := 0  ## Ads shown since start (tests read it).
static var last_skip := ""  ## Why the last after_game() showed nothing.
static var showing := false

static var _admob: Object = null
static var _inter: Object = null
static var _uid := -1
static var _initialized := false
static var _loading := false
static var _loaded := false
static var _last_game := -1
static var _muted_before := false


static func is_android() -> bool:
	return OS.has_feature("android") or test_android


static func _singleton(name: String) -> Object:
	if test_singletons.has(name):
		return test_singletons[name]
	return Engine.get_singleton(name) if Engine.has_singleton(name) else null


## The plugin is there to show ads (the Android app).
static func available() -> bool:
	return is_android() and _singleton(ADMOB) != null and _singleton(INTERSTITIAL) != null


## Bought No Ads (or an admin granted it).
static func ad_free() -> bool:
	return bool(ApiManager.user.get("ad_free", false))


static func enabled() -> bool:
	var info: Variant = ServerConfig.get_value("ads", {})
	return not (info is Dictionary) or bool((info as Dictionary).get("enabled", true))


## Ads would show for this player in this build.
static func active() -> bool:
	return available() and enabled() and not ad_free()


static func unit_id() -> String:
	var info: Variant = ServerConfig.get_value("ads", {})
	var unit := str((info as Dictionary).get("android_interstitial", "")) if info is Dictionary else ""
	return unit if unit != "" else TEST_INTERSTITIAL_ANDROID


## Starts the SDK and loads an interstitial ahead of time, when ads would show.
static func prepare() -> void:
	if not active():
		return
	_hook()
	if _loaded or _loading:
		return
	_loading = true
	_uid = int(_inter.call("create"))
	_inter.call("load", unit_id(), {"mediation_extras": {}, "extras": {}, "google_request_agent": REQUEST_AGENT}, [], _uid)


## The game-over card is up: shows the ad, once per finished game (`game` is its number,
## GameSession.games_finished). Returns whether one showed; `last_skip` says why not.
static func after_game(game: int) -> bool:
	last_skip = _skip_reason(game)
	if last_skip != "":
		if last_skip == "not_loaded":
			prepare()
		return false
	_last_game = game
	_loaded = false
	showing = true
	shown_count += 1
	_mute(true)
	_inter.call("show", _uid)
	return true


static func _skip_reason(game: int) -> String:
	if game == _last_game:
		return "already_shown"
	if GameSession.tutorial != null:
		return "tutorial"
	if GameSession.status() == "cancelled":
		return "cancelled"
	if not is_android():
		return "not_android"
	if not available():
		return "no_plugin"
	if ad_free():
		return "ad_free"
	if not enabled():
		return "disabled"
	if showing:
		return "showing"
	if not _loaded:
		return "not_loaded"
	return ""


## The remove-ads line on the game-over card and in Settings: for free players where ads show and
## No Ads can be bought.
static func offer_remove_ads() -> bool:
	return available() and not ad_free() and Store.native()


static func reset_for_tests() -> void:
	test_android = false
	test_singletons = {}
	shown_count = 0
	last_skip = ""
	showing = false
	_admob = null
	_inter = null
	_uid = -1
	_initialized = false
	_loading = false
	_loaded = false
	_last_game = -1


static func _hook() -> void:
	var admob := _singleton(ADMOB)
	var inter := _singleton(INTERSTITIAL)
	if inter != _inter:
		_inter = inter
		_loaded = false
		_loading = false
		inter.connect("on_interstitial_ad_loaded", _on_loaded)
		inter.connect("on_interstitial_ad_failed_to_load", _on_failed_to_load)
		inter.connect("on_interstitial_ad_dismissed_full_screen_content", _on_closed)
		inter.connect("on_interstitial_ad_failed_to_show_full_screen_content", _on_failed_to_show)
	if admob != _admob:
		_admob = admob
		_initialized = false
	if not _initialized:
		_initialized = true
		_admob.call("initialize")


static func _on_loaded(uid: int) -> void:
	if uid == _uid:
		_loading = false
		_loaded = true


static func _on_failed_to_load(uid: int, _error: Dictionary) -> void:
	if uid == _uid:
		_loading = false
		_loaded = false
		_inter.call("destroy", uid)
		_uid = -1


static func _on_failed_to_show(uid: int, _error: Dictionary) -> void:
	_on_closed(uid)


## Closed (or couldn't show): sound back on, and the next one loads.
static func _on_closed(uid: int) -> void:
	if uid != _uid:
		return
	showing = false
	_mute(false)
	_inter.call("destroy", uid)
	_uid = -1
	prepare()


## The game's sound stays quiet while an ad plays.
static func _mute(on: bool) -> void:
	if on:
		_muted_before = AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0, true)
	else:
		AudioServer.set_bus_mute(0, _muted_before)
