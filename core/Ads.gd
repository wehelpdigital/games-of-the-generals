class_name Ads
extends RefCounted
## Ads for free players in the Android app (never on Steam, whose rules forbid them, nor in the browser
## or other desktop builds): one interstitial after the end of each game, shown once
## the game-over card is up (after the victory finale). Never after a cancelled match, never in
## Boot Camp, at most one per game, and never for players who bought No Ads (`ad_free` on the
## account; Store.buy_remove_ads) or when the admin turned ads off (ServerConfig "ads").
##
## Talks to the AdMob plugin's engine singletons when they're there (addons/admob_android: Poing
## Studios' Android libraries, v5.1.0: "PoingGodotAdMob" initialize(), set_request_configuration();
## "PoingGodotAdMobInterstitialAd" create() -> uid, load(unit, request, keywords, uid), show(uid),
## destroy(uid) and its on_interstitial_ad_* signals; the consent singletons below). Without them
## (web, desktop, the editor) every call is a no-op.
##
## Consent (Google's User Messaging Platform, required for players in the EEA, the UK and
## Switzerland): at start the app asks Google whether this player must be asked (consent()); if so
## it shows Google's form once, and no ad loads until consent is settled (OBTAINED or NOT_REQUIRED).
## Where the rules give players a way to change their choice, Settings shows "Ad privacy choices"
## (privacy_options_required(), show_privacy_options()). Requests ask for teen-rated ads at most
## (the game is for 13+).
##
## The ad unit comes from the server (admin setting admob_interstitial_android); empty means Google's
## official test unit, so a build never shows real ads by accident.
##
##     Ads.prepare()                                  # a match is starting: load one ahead
##     Ads.after_game(GameSession.games_finished)     # the game-over card is up: show it

const ADMOB := "PoingGodotAdMob"
const INTERSTITIAL := "PoingGodotAdMobInterstitialAd"
const CONSENT_INFO := "PoingGodotAdMobConsentInformation"
const UMP := "PoingGodotAdMobUserMessagingPlatform"
## ConsentInformation's statuses (UMP): asking isn't needed, must ask, or asked.
const CONSENT_UNKNOWN := 0
const CONSENT_NOT_REQUIRED := 1
const CONSENT_REQUIRED := 2
const CONSENT_OBTAINED := 3
const PRIVACY_OPTIONS_REQUIRED := 2
const CONSENT_SECONDS := 12.0  ## Waiting longer for Google's answer gives up until the next try.
const MAX_CONTENT_RATING := "T"  ## Teen: the most an ad may be rated (the game is for 13+).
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
static var _consent := "unknown"  # unknown | asking | done (ads may load) | failed (try again later)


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


## Starts the SDK and loads an interstitial ahead of time, when ads would show (once consent is
## settled: consent() runs first when it hasn't).
static func prepare() -> void:
	if not active():
		return
	if _consent in ["unknown", "failed"]:
		consent()  # Settles at once where there is nothing to ask; else loads the ad itself after.
	if _consent != "done":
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
	_consent = "unknown"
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
		# Deferred: the SDK answers on Android's threads; the game handles it on its own.
		inter.connect("on_interstitial_ad_loaded", _on_loaded, CONNECT_DEFERRED)
		inter.connect("on_interstitial_ad_failed_to_load", _on_failed_to_load, CONNECT_DEFERRED)
		inter.connect("on_interstitial_ad_dismissed_full_screen_content", _on_closed, CONNECT_DEFERRED)
		inter.connect("on_interstitial_ad_failed_to_show_full_screen_content", _on_failed_to_show, CONNECT_DEFERRED)
	if admob != _admob:
		_admob = admob
		_initialized = false
	if not _initialized:
		_initialized = true
		if _admob.has_method("set_request_configuration"):
			_admob.call("set_request_configuration", {"max_ad_content_rating": MAX_CONTENT_RATING,
				"tag_for_child_directed_treatment": 0, "tag_for_under_age_of_consent": 0}, [])
		_admob.call("initialize")


# --- Consent (Google's User Messaging Platform) ------------------------------------------------

## Coroutine: asks Google whether this player must give consent for ads and, if so, shows its form
## (once; the answer is remembered on the phone). Ads load only once this is settled. Runs at start
## (UIRoot, after the first screen) and again before an ad when an earlier try failed.
static func consent() -> void:
	if _consent in ["asking", "done"] or not active():
		return
	var info := _singleton(CONSENT_INFO)
	var ump := _singleton(UMP)
	if info == null or ump == null:
		_consent = "done"  # An older plugin without the form: nothing to ask.
		return
	_consent = "asking"
	var update_relay := _relay(info, ["on_consent_info_updated_success", "on_consent_info_updated_failure"])  # Held while waited on.
	var updated := Store.wait_for(update_relay.fired, CONSENT_SECONDS)
	info.call("update", {"tag_for_under_age_of_consent": false, "consent_debug_settings": null})
	await updated.result()
	if int(info.call("get_consent_status")) == CONSENT_REQUIRED and bool(info.call("get_is_consent_form_available")):
		var load_relay := _relay(ump, ["on_consent_form_load_success_listener", "on_consent_form_load_failure_listener"])
		var loaded := Store.wait_for(load_relay.fired, CONSENT_SECONDS)
		ump.call("load_consent_form")
		var form: Variant = await loaded.result()
		if form is int:  # The form's uid: show it, and wait for the player's answer.
			var answer_relay := _relay(ump, ["on_consent_form_dismissed"])
			var answered := Store.wait_for(answer_relay.fired, 600.0)
			ump.call("show", form)
			await answered.result()
	var status := int(info.call("get_consent_status"))
	_consent = "done" if status in [CONSENT_NOT_REQUIRED, CONSENT_OBTAINED] else "failed"
	if _consent == "done":
		prepare()


## Where the rules say players may change their choice (EEA, UK...): Settings offers it.
static func privacy_options_required() -> bool:
	var info := _singleton(CONSENT_INFO) if available() else null
	return info != null and int(info.call("get_privacy_options_requirement_status")) == PRIVACY_OPTIONS_REQUIRED


## Google's form for changing the ad consent choice (Settings → Ad privacy choices).
static func show_privacy_options() -> void:
	var ump := _singleton(UMP) if available() else null
	if ump != null:
		ump.call("show_privacy_options_form")


## One signal (`fired`) standing for the first of several of `plugin`'s (it passes that one's first
## argument on); the others are let go then. Keep the relay while waiting: connections don't.
static func _relay(plugin: Object, signal_names: Array) -> ConsentRelay:
	var relay := ConsentRelay.new()
	relay.plugin = plugin
	relay.names = signal_names
	for name: String in signal_names:
		plugin.connect(name, relay.pass_on, CONNECT_DEFERRED)
	return relay


class ConsentRelay:
	extends RefCounted
	signal fired(value: Variant)
	var plugin: Object
	var names: Array = []

	func pass_on(value: Variant = null, _extra: Variant = null) -> void:
		for name: String in names:
			if is_instance_valid(plugin) and plugin.is_connected(name, pass_on):
				plugin.disconnect(name, pass_on)
		fired.emit(value)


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
