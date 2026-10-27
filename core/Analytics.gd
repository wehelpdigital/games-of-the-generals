class_name Analytics
extends RefCounted
## The tracking codes DS AXIS sets (GET /api/config "analytics"; docs/axis.md in the web repo) and
## the game's events. The browser build loads the tags itself once the server says which (gtag.js for
## Google Analytics 4 and Google Ads, Google Tag Manager, the Meta Pixel, the TikTok Pixel) and sends
## its events straight to them. The Android, Steam and other builds send theirs to the server
## (POST /api/analytics/events), which passes them on to GA4 and Meta. Nothing loads and nothing goes
## out while analytics is switched off.
##
##     Analytics.start()                                              # Main, once
##     Analytics.event("match_end", {"mode": "ranked", "result": "win"})
##
## Events: app_open, sign_up / login {method}, match_end {mode, result, minutes}, purchase {value,
## currency, item_name, item_category, transaction_id}, share {method}.

const CLIENT_FILE := "user://analytics.cfg"
const FLUSH_SECONDS := 8.0  ## App builds batch their events this long before sending them.
const MAX_BATCH := 20
## Events that go to the server at once (app builds), without waiting for the batch.
const URGENT := ["sign_up", "purchase"]
## Meta's standard events for ours (the rest are custom events).
const META := {"sign_up": "CompleteRegistration", "purchase": "Purchase", "login": "Login"}
const ID_RULES := {
	"meta_pixel_id": "^\\d{5,20}$",
	"ga4_measurement_id": "^G-[A-Z0-9]{4,20}$",
	"gtm_container_id": "^GTM-[A-Z0-9]{4,12}$",
	"tiktok_pixel_id": "^[A-Z0-9]{8,32}$",
	"google_ads_id": "^AW-\\d{6,15}$",
	"google_ads_label": "^[A-Za-z0-9_-]{1,40}$",
}

## Tests: every event that went out ([name, params]), and pretend to be the browser.
static var sent: Array = []
static var test_web := false

static var _started := false
static var _opened := false
static var _web_loaded := false
static var _queue: Array = []
static var _flush_waiting := false
static var _client_id := ""


static func settings() -> Dictionary:
	var value: Variant = ServerConfig.get_value("analytics", {})
	return value if value is Dictionary else {}


static func enabled() -> bool:
	return bool(settings().get("enabled", false))


static func in_browser() -> bool:
	return OS.has_feature("web") or test_web


## The platform the server records (X-Client-Platform): web, android, ios, windows, linux or mac.
static func platform() -> String:
	if OS.has_feature("web"):
		return "web"
	match OS.get_name():
		"Android":
			return "android"
		"iOS":
			return "ios"
		"Windows":
			return "windows"
		"macOS":
			return "mac"
		"Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD":
			return "linux"
	return "unknown"


## An id from the server, if it looks like one (they go into the page's scripts).
static func id(field: String) -> String:
	var value := str(settings().get(field, ""))
	var rule := RegEx.create_from_string(ID_RULES[field])
	return value if rule.search(value) != null else ""


## Once, at start: loads the tags (browser) and says the app opened, now or when the server's settings
## arrive.
static func start() -> void:
	if _started:
		return
	_started = true
	ServerConfig.changed.connect(_apply)
	_apply()


static func _apply() -> void:
	if not enabled():
		return
	if in_browser() and not _web_loaded:
		_web_loaded = true
		_load_web_tags()
	if not _opened:
		_opened = true
		event("app_open", {"platform": platform()})


static func event(name: String, params := {}) -> void:
	if not enabled():
		return
	sent.append([name, params])
	if in_browser():
		_web_event(name, params)
		return
	_queue.append({"name": name, "params": params})
	if name in URGENT or _queue.size() >= MAX_BATCH:
		_flush()
	elif not _flush_waiting:
		_flush_waiting = true
		var tree := Engine.get_main_loop() as SceneTree
		tree.create_timer(FLUSH_SECONDS).timeout.connect(_flush)


## A finished game against the AI: for the usage history (the server never sees practice games) and
## as an event.
static func practice_finished(won: bool, minutes: int) -> void:
	event("match_end", {"mode": "practice", "result": "win" if won else "loss", "minutes": minutes})
	if ApiManager.is_logged_in() and not ApiManager.mock.is_valid():
		ApiManager.request(HTTPClient.METHOD_POST, "/api/activity/practice", {"won": won, "minutes": clampi(minutes, 0, 240)})


static func purchase(category: String, slug: String, cents: int, order_id: String) -> void:
	var info := CosmeticCatalog.info(category, slug)
	event("purchase", {"value": cents / 100.0, "currency": "USD", "item_name": str(info.get("name", slug)),
		"item_category": category, "transaction_id": order_id})


static func reset_for_tests() -> void:
	sent.clear()
	test_web = false
	_queue.clear()
	_opened = false
	_web_loaded = false


# --- App builds: through the server -----------------------------------------------------------------

static func _flush() -> void:
	_flush_waiting = false
	if _queue.is_empty():
		return
	var batch := _queue.slice(0, MAX_BATCH)
	_queue = _queue.slice(MAX_BATCH)
	if ApiManager.mock.is_valid():
		return  # Tests: nothing leaves the machine.
	ApiManager.request(HTTPClient.METHOD_POST, "/api/analytics/events", {"client_id": client_id(), "events": batch}, ApiManager.is_logged_in())


## This install's anonymous id (kept in user://), as Google Analytics wants one per device.
static func client_id() -> String:
	if _client_id != "":
		return _client_id
	var cfg := ConfigFile.new()
	cfg.load(CLIENT_FILE)
	_client_id = str(cfg.get_value("analytics", "client_id", ""))
	if _client_id == "":
		var crypto := Crypto.new()
		_client_id = crypto.generate_random_bytes(16).hex_encode()
		cfg.set_value("analytics", "client_id", _client_id)
		cfg.save(CLIENT_FILE)
	return _client_id


# --- The browser: the tags themselves ---------------------------------------------------------------

static func _load_web_tags() -> void:
	var ga4 := id("ga4_measurement_id")
	var ads := id("google_ads_id")
	var gtm := id("gtm_container_id")
	var meta := id("meta_pixel_id")
	var tiktok := id("tiktok_pixel_id")
	var js := ""
	if ga4 != "" or ads != "":
		js += """
			(function (id) {
				var s = document.createElement('script'); s.async = true;
				s.src = 'https://www.googletagmanager.com/gtag/js?id=' + id; document.head.appendChild(s);
			})(%s);
			window.dataLayer = window.dataLayer || [];
			window.gtag = function () { dataLayer.push(arguments); };
			gtag('js', new Date());
		""" % JSON.stringify(ga4 if ga4 != "" else ads)
		for tag: String in [ga4, ads]:
			if tag != "":
				js += "gtag('config', %s);\n" % JSON.stringify(tag)
	if gtm != "":
		js += """
			(function (w, d, s, l, i) { w[l] = w[l] || []; w[l].push({'gtm.start': new Date().getTime(), event: 'gtm.js'});
				var f = d.getElementsByTagName(s)[0], j = d.createElement(s); j.async = true;
				j.src = 'https://www.googletagmanager.com/gtm.js?id=' + i; f.parentNode.insertBefore(j, f);
			})(window, document, 'script', 'dataLayer', %s);
		""" % JSON.stringify(gtm)
	if meta != "":
		js += """
			!function (f, b, e, v, n, t, s) { if (f.fbq) return; n = f.fbq = function () { n.callMethod ? n.callMethod.apply(n, arguments) : n.queue.push(arguments); };
				if (!f._fbq) f._fbq = n; n.push = n; n.loaded = !0; n.version = '2.0'; n.queue = []; t = b.createElement(e); t.async = !0;
				t.src = v; s = b.getElementsByTagName(e)[0]; s.parentNode.insertBefore(t, s);
			}(window, document, 'script', 'https://connect.facebook.net/en_US/fbevents.js');
			fbq('init', %s); fbq('track', 'PageView');
		""" % JSON.stringify(meta)
	if tiktok != "":
		js += """
			!function (w, d, t) { w.TiktokAnalyticsObject = t; var ttq = w[t] = w[t] || []; ttq.methods = ['page', 'track', 'identify', 'instances', 'debug', 'on', 'off', 'once', 'ready', 'alias', 'group', 'enableCookie', 'disableCookie'];
				ttq.setAndDefer = function (t, e) { t[e] = function () { t.push([e].concat(Array.prototype.slice.call(arguments, 0))); }; };
				for (var i = 0; i < ttq.methods.length; i++) ttq.setAndDefer(ttq, ttq.methods[i]);
				ttq.load = function (e, n) { var i = 'https://analytics.tiktok.com/i18n/pixel/events.js'; ttq._i = ttq._i || {}; ttq._i[e] = []; ttq._i[e]._u = i;
					ttq._t = ttq._t || {}; ttq._t[e] = +new Date(); ttq._o = ttq._o || {}; ttq._o[e] = n || {};
					var o = document.createElement('script'); o.type = 'text/javascript'; o.async = !0; o.src = i + '?sdkid=' + e + '&lib=' + t;
					var a = document.getElementsByTagName('script')[0]; a.parentNode.insertBefore(o, a); };
			}(window, document, 'ttq');
			ttq.load(%s); ttq.page();
		""" % JSON.stringify(tiktok)
	if js != "" and OS.has_feature("web"):
		JavaScriptBridge.eval(js, true)


static func _web_event(name: String, params: Dictionary) -> void:
	if not OS.has_feature("web"):
		return
	var data := JSON.stringify(params)
	var meta_name: String = META.get(name, "")
	var js := "(function (n, p) {"
	js += "if (window.gtag) { gtag('event', n, p); }"
	js += "else if (window.dataLayer) { window.dataLayer.push(Object.assign({event: n}, p)); }"
	js += "if (window.fbq) { %s }" % ("fbq('track', %s, p);" % JSON.stringify(meta_name) if meta_name != "" else "fbq('trackCustom', n, p);")
	js += "if (window.ttq) { ttq.track(n, p); }"
	var ads := id("google_ads_id")
	var label := id("google_ads_label")
	if name == "sign_up" and ads != "" and label != "":
		js += "if (window.gtag) { gtag('event', 'conversion', {send_to: %s}); }" % JSON.stringify(ads + "/" + label)
	js += "})(%s, %s);" % [JSON.stringify(name), data]
	JavaScriptBridge.eval(js, true)
