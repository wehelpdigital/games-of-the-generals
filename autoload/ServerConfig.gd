extends Node
## Server-wide settings the admin controls (GET /api/config): dashboard theme, shop test mode,
## turn length, maintenance notice, the running season and whether Continue with Google (and Steam) is on. Fetched at start-up and whenever the
## login changes; DEFAULTS apply until then (and offline).

signal changed

const DEFAULTS := {
	"dashboard_theme": "classic",
	"shop_test_mode": true,
	"turn_seconds": 45,
	"maintenance_message": "",
	"season": null,
	"google_login": false,  # Continue with Google is set up on the server (GoogleSignIn).
	"steam_login": false,  # Continue with Steam is set up on the server (SteamApp).
	"analytics": {"enabled": false},  # The tracking codes DS AXIS set (Analytics).
	"store": {"google_play": false, "steam": false, "web": false},  # Which stores can sell now (Store).
	"ads": {"enabled": true, "android_interstitial": ""},  # Ads after games on Android (Ads).
}

var values: Dictionary = DEFAULTS.duplicate()
var loaded := false


func _ready() -> void:
	ApiManager.auth_changed.connect(func(_logged_in: bool) -> void: refresh())
	refresh()


func get_value(key: String, default: Variant = null) -> Variant:
	return values.get(key, DEFAULTS.get(key, default))


func refresh() -> void:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/config", null, false)
	if not res.ok:
		return
	values = DEFAULTS.duplicate()
	values.merge(res.data, true)
	loaded = true
	changed.emit()
