extends SmokeTestBase
## The tracking codes DS AXIS sets (Analytics): nothing goes out while they're off; on, the app says it
## opened (once), sign-ups, logins, practice games, purchases and shares become events, ids that don't
## look like ids are never put in the page, and the platform the server records is this one's.
##   godot --headless --path . --audio-driver Dummy res://tests/AnalyticsTest.tscn


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"
	ApiManager.mock = func(_method: int, _path: String, _body: Variant) -> Dictionary:
		return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}
	ServerConfig.values["analytics"] = {"enabled": false}
	await boot()
	Analytics.reset_for_tests()

	Analytics.event("share", {"method": "x"})
	check(Analytics.sent.is_empty(), "switched off, nothing goes out")

	ServerConfig.values["analytics"] = {"enabled": true, "ga4_measurement_id": "G-ABC123DEF4", "meta_pixel_id": "1234567890",
		"gtm_container_id": "GTM-<script>", "google_ads_id": "AW-123456789", "google_ads_label": "x y"}
	ServerConfig.changed.emit()
	ServerConfig.changed.emit()
	var opens := Analytics.sent.filter(func(e: Array) -> bool: return e[0] == "app_open")
	check(opens.size() == 1 and opens[0][1].get("platform") == Analytics.platform(), "switched on, the app says it opened, once")
	check(Analytics.id("ga4_measurement_id") == "G-ABC123DEF4" and Analytics.id("meta_pixel_id") == "1234567890", "real ids are used")
	check(Analytics.id("gtm_container_id") == "" and Analytics.id("google_ads_label") == "", "ids that don't look like ids never reach the page")
	check(Analytics.platform() in ["windows", "linux", "mac", "android", "ios", "web"], "the platform is one the server knows (%s)" % Analytics.platform())

	Analytics.practice_finished(true, 7)
	var practice: Array = Analytics.sent.back()
	check(practice[0] == "match_end" and practice[1] == {"mode": "practice", "result": "win", "minutes": 7}, "a practice game is an event")
	Analytics.purchase("arena", "lava_pit", 500, "order-1")
	var bought: Array = Analytics.sent.back()
	check(bought[0] == "purchase" and is_equal_approx(float(bought[1]["value"]), 5.0) and bought[1]["currency"] == "USD" and bought[1]["transaction_id"] == "order-1",
		"a purchase is an event with its value")
	check(Analytics.client_id().length() == 32 and Analytics.client_id() == Analytics.client_id(), "the app has one anonymous id")

	ServerConfig.values["analytics"] = {"enabled": false}
	Analytics.reset_for_tests()
	ApiManager.mock = Callable()
	finish()
