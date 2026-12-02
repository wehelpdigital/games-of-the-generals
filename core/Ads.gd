class_name Ads
extends RefCounted
## Ads for free players in the Android app (never on Steam, whose rules forbid them, nor in the browser
## or other desktop builds): one interstitial after the end of each game, shown once
## the game-over card is up (after the victory finale). Never after a cancelled match, never in
## Boot Camp, at most one per game, and never for players who bought No Ads (`ad_free` on the
## account; Store.buy_remove_ads) or when the admin turned ads off (ServerConfig "ads").
##
## And the opening ad: an AdMob "app open" ad (the kind Google allows when an app opens; a normal
## interstitial there breaks AdMob's rules) when the player opens the app or comes back to it after
## a minute away, on the home screen (UIRoot: app_launched, app_paused, app_resumed). Never on the very
## first launch, never within 10 minutes of another ad, never in Boot Camp or during a purchase, at
## most once every few hours (ServerConfig "ads" app_open_hours, 4). On a fresh start it shows only if
## it's ready within APP_OPEN_COLD_SECONDS of the first screen and the player hasn't touched anything
## yet (end_cold_start); otherwise it waits for their next return. user://ads.cfg remembers the
## launches and the last one shown.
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
##     Ads.app_launched() / Ads.app_paused() / Ads.app_resumed()  # the opening ad

const ADMOB := "PoingGodotAdMob"
const INTERSTITIAL := "PoingGodotAdMobInterstitialAd"
const APP_OPEN := "PoingGodotAdMobAppOpenAd"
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
const TEST_APP_OPEN_ANDROID := "ca-app-pub-3940256099942544/9257395921"  ## Google's test opening ads.
const APP_OPEN_HOURS := 4  ## The fewest hours between two opening ads, unless the server says otherwise.
const APP_OPEN_COLD_SECONDS := 6.0  ## A fresh start shows the opening ad only if it's ready this soon.
const APP_OPEN_AWAY_SECONDS := 60  ## Coming back to the app counts after this long away.
const APP_OPEN_AFTER_AD_SECONDS := 600  ## Never an opening ad this soon after another ad.
const APP_OPEN_STALE_SECONDS := 4 * 3600  ## Google: a loaded opening ad goes stale after 4 hours.
const REQUEST_AGENT := "Godot-PoingStudios-Salpakan"
const INIT_FALLBACK_SECONDS := 8.0  ## Loads start this long after initialize() if the SDK never says it's ready.
const LOAD_STUCK_MSEC := 90000  ## A load with no answer this long is given up, so the next one can start.

## Tests: pretend to be the Android app, with these objects as the plugin's singletons.
static var test_android := false
static var test_singletons: Dictionary = {}

static var shown_count := 0  ## Ads shown since start (tests read it).
static var last_skip := ""  ## Why the last after_game() showed nothing.
static var showing := false
static var app_open_shown := 0  ## Opening ads shown since start (tests read it).
static var app_open_skip := ""  ## Why the last chance for an opening ad showed nothing.
static var app_open_showing := false
static var on_home := false  ## The home screen is up (UIRoot keeps it): the only place the opening ad shows.
static var state_file := "user://ads.cfg"  ## Launches and the last opening ad (tests use their own).
static var test_now := 0  ## Tests: the clock (unix seconds) when not 0.

static var _admob: Object = null
static var _inter: Object = null
static var _uid := -1
static var _initialized := false
static var _sdk_ready := false  # The SDK said it finished starting (on_initialization_complete).
static var _init_gen := 0  # Tests: a fallback timer from an earlier reset does nothing.
static var _loading_since := 0
## What the ads did last, in words (Settings → About shows it, for support).
static var status := "not started"
## Why Google's consent check failed, if it did (the ads load anyway; shown in Settings).
static var consent_problem := ""
static var _loading := false
static var _loaded := false
static var _last_game := -1
static var _muted_before := false
static var _consent := "unknown"  # unknown | asking | done (ads may load) | failed (try again later)
static var _open: Object = null
static var _open_uid := -1
static var _open_loading := false
static var _open_loaded_at := 0  # When the opening ad finished loading (unix); 0: none ready.
static var _cold_until := 0  # Ticks (ms) until which a fresh start may still show the opening ad.
static var _paused_at := 0  # When the app went to the background (unix); 0: not counted.
static var _last_ad_at := 0  # When the last ad closed (unix).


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
	if not _sdk_ready:
		return  # Loads start once the SDK is ready (_on_initialized): the SDK refuses loads before.
	prepare_app_open()
	if _loading and Time.get_ticks_msec() - _loading_since > LOAD_STUCK_MSEC:
		_loading = false  # That load never answered: try again.
	if _loaded or _loading:
		return
	_loading = true
	_loading_since = Time.get_ticks_msec()
	_uid = int(_inter.call("create"))
	# Keywords as PackedStringArray: the plugin's Java method takes a String[].
	_inter.call("load", unit_id(), {"mediation_extras": {}, "extras": {}, "google_request_agent": REQUEST_AGENT}, PackedStringArray(), _uid)
	status = "loading an ad"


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
	status = "showed an ad after a game"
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
	app_open_shown = 0
	app_open_skip = ""
	app_open_showing = false
	on_home = false
	test_now = 0
	_open = null
	_open_uid = -1
	_open_loading = false
	_open_loaded_at = 0
	_cold_until = 0
	_paused_at = 0
	_last_ad_at = 0
	test_android = false
	test_singletons = {}
	shown_count = 0
	last_skip = ""
	showing = false
	_admob = null
	_inter = null
	_uid = -1
	_initialized = false
	_sdk_ready = false
	_init_gen += 1
	_loading_since = 0
	status = "not started"
	consent_problem = ""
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
		_sdk_ready = false
		admob.connect("on_initialization_complete", _on_initialized, CONNECT_DEFERRED)
	if not _initialized:
		_initialized = true
		# Always: the plugin's methods live in Java, where has_method() can't see them.
		_admob.call("set_request_configuration", {"max_ad_content_rating": MAX_CONTENT_RATING,
			"tag_for_child_directed_treatment": 0, "tag_for_under_age_of_consent": 0}, PackedStringArray())
		_admob.call("initialize")
		status = "starting"
		var tree := Engine.get_main_loop() as SceneTree
		if tree:  # In case the SDK never says it's ready: go ahead after a while anyway.
			tree.create_timer(INIT_FALLBACK_SECONDS).timeout.connect(_on_init_fallback.bind(_init_gen))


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
	var answer: Variant = await updated.result()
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
	var consent_status := int(info.call("get_consent_status"))
	consent_problem = ""
	if consent_status in [CONSENT_NOT_REQUIRED, CONSENT_OBTAINED]:
		_consent = "done"
	elif consent_status == CONSENT_UNKNOWN:
		# Google's check failed (no answer, or an error such as no consent message set up in AdMob:
		# "Publisher misconfiguration", seen on 2026-12-03). The ads still load, and Google decides
		# what it may show without an answer; the next launch asks again.
		_consent = "done"
		consent_problem = _error_text(answer) if answer is Dictionary else "no answer"
	else:
		_consent = "failed"  # The player must be asked and hasn't agreed: no ads.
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


## The SDK finished starting: the ads load now.
static func _on_initialized(_status: Variant = null) -> void:
	if _sdk_ready:
		return
	_sdk_ready = true
	status = "ready"
	prepare()


static func _on_init_fallback(gen: int) -> void:
	if gen == _init_gen and not _sdk_ready:
		_on_initialized()


static func _on_loaded(uid: int) -> void:
	if uid == _uid:
		_loading = false
		_loaded = true
		status = "an ad is ready"


static func _on_failed_to_load(uid: int, error: Dictionary) -> void:
	if uid == _uid:
		status = "no ad (%s)" % _error_text(error)
		_loading = false
		_loaded = false
		_inter.call("destroy", uid)
		_uid = -1


static func _on_failed_to_show(uid: int, _error: Dictionary) -> void:
	_on_closed(uid)


## An ad error as "code N: message" (the SDK's error Dictionary).
static func _error_text(error: Variant) -> String:
	if not (error is Dictionary):
		return "no details"
	var e := error as Dictionary
	# Ad errors carry "code", consent errors "error_code" (the plugin's converters).
	return "code %s: %s" % [str(e.get("code", e.get("error_code", "?"))), str(e.get("message", "")).trim_suffix(".")]


## For Settings → About: what the ads did last, or why they don't run.
static func status_text() -> String:
	if not is_android():
		return "off (not the Android app)"
	if not available():
		return "the ads plugin is missing"
	if ad_free():
		return "off (No Ads)"
	if not enabled():
		return "switched off"
	if _consent != "done":
		return "waiting for the consent check (%s)" % _consent
	if consent_problem != "":
		return "%s (consent check failed: %s)" % [status, consent_problem]
	return status


## Closed (or couldn't show): sound back on, and the next one loads.
static func _on_closed(uid: int) -> void:
	if uid != _uid:
		return
	showing = false
	_last_ad_at = _now()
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


# --- The opening ad (AdMob app open) ----------------------------------------------------------

static func _now() -> int:
	return test_now if test_now > 0 else int(Time.get_unix_time_from_system())


static func _ads_info() -> Dictionary:
	var info: Variant = ServerConfig.get_value("ads", {})
	return info if info is Dictionary else {}


static func app_open_enabled() -> bool:
	return bool(_ads_info().get("app_open_enabled", true))


static func app_open_unit() -> String:
	var unit := str(_ads_info().get("android_app_open", ""))
	return unit if unit != "" else TEST_APP_OPEN_ANDROID


static func app_open_hours() -> int:
	return maxi(1, int(_ads_info().get("app_open_hours", APP_OPEN_HOURS)))


static func _state() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(state_file)
	return cfg


static func _launches() -> int:
	return int(_state().get_value("app_open", "launches", 0))


## Seconds until the hours since the last opening ad have passed (0: allowed now).
static func _app_open_wait() -> int:
	var last := int(_state().get_value("app_open", "last_shown", 0))
	return maxi(0, last + app_open_hours() * 3600 - _now())


## The first screen is up: counts the launch and opens the moment in which a fresh start may show the
## opening ad.
static func app_launched() -> void:
	if not is_android():
		return
	var cfg := _state()
	cfg.set_value("app_open", "launches", int(cfg.get_value("app_open", "launches", 0)) + 1)
	cfg.save(state_file)
	_cold_until = Time.get_ticks_msec() + int(APP_OPEN_COLD_SECONDS * 1000.0)


## The player touched the screen or went to another one: this start no longer shows the opening ad
## (it waits for their next return).
static func end_cold_start() -> void:
	_cold_until = 0


static func _in_cold_start() -> bool:
	return _cold_until > 0 and Time.get_ticks_msec() < _cold_until


## Android paused the app (the player left it). An ad or a purchase on top doesn't count as leaving.
static func app_paused() -> void:
	_paused_at = 0 if (showing or app_open_showing or Store.busy()) else _now()


## Android resumed the app: the opening ad, when the player was away long enough (and is on the home
## screen). Returns whether one showed.
static func app_resumed() -> bool:
	var away := _now() - _paused_at if _paused_at > 0 else 0
	_paused_at = 0
	if away < APP_OPEN_AWAY_SECONDS:
		app_open_skip = "short_away"
		return false
	return show_app_open()


## Loads an opening ad ahead of time, when one could show before it goes stale.
static func prepare_app_open() -> void:
	if not active() or not app_open_enabled() or _consent != "done" or not _sdk_ready:
		return
	var plugin := _singleton(APP_OPEN)
	if plugin == null:
		return
	if plugin != _open:
		_open = plugin
		_open_uid = -1
		_open_loading = false
		_open_loaded_at = 0
		plugin.connect("on_app_open_ad_loaded", _on_open_loaded, CONNECT_DEFERRED)
		plugin.connect("on_app_open_ad_failed_to_load", _on_open_failed_to_load, CONNECT_DEFERRED)
		plugin.connect("on_app_open_ad_dismissed_full_screen_content", _on_open_closed, CONNECT_DEFERRED)
		plugin.connect("on_app_open_ad_failed_to_show_full_screen_content", _on_open_failed_to_show, CONNECT_DEFERRED)
	if _open_loading or app_open_showing:
		return
	if _open_loaded_at > 0:
		if _now() - _open_loaded_at < APP_OPEN_STALE_SECONDS:
			return
		_open.call("destroy", _open_uid)  # Stale: a fresh one.
		_open_loaded_at = 0
		_open_uid = -1
	if _launches() <= 1 or _app_open_wait() >= APP_OPEN_STALE_SECONDS:
		return  # The first launch never shows one, and one loaded now would go stale before it could.
	_open_loading = true
	_open_uid = int(_open.call("create"))
	_open.call("load", app_open_unit(), {"mediation_extras": {}, "extras": {}, "google_request_agent": REQUEST_AGENT}, PackedStringArray(), _open_uid)


## Shows the opening ad if the rules allow it now. Returns whether one showed; `app_open_skip` says
## why not.
static func show_app_open() -> bool:
	app_open_skip = _app_open_skip_reason()
	if app_open_skip != "":
		if app_open_skip in ["not_loaded", "stale"]:
			prepare_app_open()
		return false
	end_cold_start()
	app_open_showing = true
	_open_loaded_at = 0
	app_open_shown += 1
	var cfg := _state()
	cfg.set_value("app_open", "last_shown", _now())
	cfg.save(state_file)
	_mute(true)
	_open.call("show", _open_uid)
	return true


static func _app_open_skip_reason() -> String:
	if not is_android():
		return "not_android"
	if not available() or _singleton(APP_OPEN) == null:
		return "no_plugin"
	if ad_free():
		return "ad_free"
	if not enabled() or not app_open_enabled():
		return "disabled"
	if GameSession.tutorial != null:
		return "tutorial"
	if showing or app_open_showing:
		return "showing"
	if not on_home:
		return "not_home"
	if Store.busy():
		return "buying"
	if _launches() <= 1:
		return "first_launch"
	if _app_open_wait() > 0:
		return "too_soon"
	if _last_ad_at > 0 and _now() - _last_ad_at < APP_OPEN_AFTER_AD_SECONDS:
		return "after_ad"
	if _open_loaded_at == 0 or _open == null:
		return "not_loaded"
	if _now() - _open_loaded_at >= APP_OPEN_STALE_SECONDS:
		return "stale"
	return ""


static func _on_open_loaded(uid: int) -> void:
	if uid != _open_uid:
		return
	_open_loading = false
	_open_loaded_at = _now()
	if _in_cold_start():
		show_app_open()


static func _on_open_failed_to_load(uid: int, _error: Dictionary) -> void:
	if uid != _open_uid:
		return
	_open_loading = false
	_open_loaded_at = 0
	_open.call("destroy", uid)
	_open_uid = -1


static func _on_open_failed_to_show(uid: int, _error: Dictionary) -> void:
	_on_open_closed(uid)


## The opening ad closed (or couldn't show): sound back on.
static func _on_open_closed(uid: int) -> void:
	if uid != _open_uid:
		return
	app_open_showing = false
	_last_ad_at = _now()
	_mute(false)
	_open.call("destroy", uid)
	_open_uid = -1
