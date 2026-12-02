extends Node
## Server-wide settings the admin controls (GET /api/config): dashboard theme, shop test mode,
## turn length, maintenance notice, the running season and whether Continue with Google (and Steam) is on. Fetched at start-up and whenever the
## login changes; DEFAULTS apply until then (and offline).

signal changed

## This build's number: raise it with export_presets.cfg's Android version/code at every store
## release. Installed apps older than the server's min_client_build ask the player to update.
const CLIENT_BUILD := 1

const DEFAULTS := {
	"dashboard_theme": "classic",
	"shop_test_mode": true,
	"turn_seconds": 45,
	"maintenance_message": "",
	"min_client_build": 0,  # Older installed apps ask the player to update (needs_update).
	"support_email": null,  # Settings → Contact support (the server's LEGAL_CONTACT_EMAIL).
	"season": null,
	"google_login": false,  # Continue with Google is set up on the server (GoogleSignIn).
	"google_app_login": false,  # And the server can bring the Android app back from the browser.
	"steam_login": false,  # Continue with Steam is set up on the server (SteamApp).
	"analytics": {"enabled": false},  # The tracking codes DS AXIS set (Analytics).
	"store": {"google_play": false, "steam": false, "web": false},  # Which stores can sell now (Store).
	"ads": {"enabled": true, "android_interstitial": "", "app_open_enabled": true, "android_app_open": "", "app_open_hours": 4},  # Ads on Android (Ads).
}

var values: Dictionary = DEFAULTS.duplicate()
var loaded := false


func _ready() -> void:
	ApiManager.auth_changed.connect(func(_logged_in: bool) -> void: refresh())
	refresh()


func get_value(key: String, default: Variant = null) -> Variant:
	return values.get(key, DEFAULTS.get(key, default))


## True when this installed app (Android, Steam, desktop) is older than the server allows. The web
## game always loads the newest build.
func needs_update() -> bool:
	return not OS.has_feature("web") and CLIENT_BUILD < int(get_value("min_client_build", 0))


func refresh() -> void:
	var res: Dictionary = await ApiManager.request(HTTPClient.METHOD_GET, "/api/config", null, false)
	if not res.ok:
		return
	values = DEFAULTS.duplicate()
	values.merge(res.data, true)
	loaded = true
	changed.emit()
