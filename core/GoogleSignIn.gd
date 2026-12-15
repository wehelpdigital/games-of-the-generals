class_name GoogleSignIn
extends RefCounted
## Continue with Google. In the browser the button sends the page to the server's
## /auth/google/redirect (Google's account picker). Google sends the player back to /play/ with
## #google_code=<one-time code> (or #google_error=<reason>) in the address; on start Main hands it
## to finish(), which clears it from the address bar, trades the code for a login
## (ApiManager.google_exchange, kept like any other login) and goes home, offering a new account
## its own commander name (CommanderNameDialog).
##
## The Android app does the same in the phone's browser (Google refuses sign-ins inside an app's own
## web view). start() keeps a random verifier in user:// and opens the redirect with its S256
## challenge; the server's last page opens the app with the link APP_LINK?google_code=<one-time code>
## (the intent filter comes from addons/android_return_link). Main hands it to finish() on start, or
## when the app comes back to the front, and the code only works with the verifier, so another app
## that catches the link gets nothing (RFC 8252).
##
## The button shows only in the browser and the Android app, once the server has Google set up
## (ServerConfig "google_login", and "google_app_login" for the app). Other native builds may sign
## in through their own SDK and ApiManager.google_id_token() later.
##
## The button follows Google's sign-in branding guidelines (light theme): white, a 1 px #747775
## outline, the standard-colour "G" (cropped from Google's sign-in assets bundle,
## assets/brand/google/google_g.png) and "Continue with Google" in Google Sans Medium #1F1F1F, with
## Google's padding scaled to the button's height.

## Tests pretend to run in a browser: with `test_web` on, take_result() reads `test_fragment` (the
## address's #...) and start() only records the page it would open in `last_navigation`.
static var test_web := false
static var test_fragment := ""
static var last_navigation := ""
## Tests pretend to be the Android app: with `test_app` on, `test_link` is the link on Android's
## intent, and it stays there like the real one does.
static var test_app := false
static var test_link := ""

## Only a link name, not the package name (that became com.dragonscalegames.salpakan): the server's
## GoogleSignIn::APP_LINK and addons/android_return_link use the same one.
const APP_LINK := "com.salpakan.tactics://google"
const PENDING_FILE := "user://google_sign_in.cfg"
const PENDING_SECONDS := 1800  ## How long the app waits for its browser to come back.
const LOGO := preload("res://assets/brand/google/google_g.png")
const FONT := preload("res://assets/fonts/GoogleSans-Medium-SignIn.ttf")
const LOGO_SHARE := 80.0 / 88.0  ## The G's share of the logo image (it has a little white margin).
const FILL := Color("#ffffff")
const STROKE := Color("#747775")
const TEXT := Color("#1f1f1f")
const LABEL := "Continue with Google"

## Why a sign-in came back without a code (the server's #google_error=<reason>).
const ERRORS := {
	"cancelled": "Google sign-in was cancelled.",
	"state": "That Google sign-in took too long. Please try again.",
	"token": "Google couldn't confirm that sign-in. Please try again.",
	"google": "Google couldn't confirm that sign-in. Please try again.",
	"unverified": "Your Google account's email address isn't verified yet.",
	"conflict": "That email address is already linked to a different Google account.",
	"unreachable": "Can't reach Google right now. Please try again.",
}


static func in_browser() -> bool:
	return OS.has_feature("web") or test_web


static func in_app() -> bool:
	return OS.has_feature("android") or test_app


## Show "Continue with Google"? In the browser and the Android app, once the server says it's set up.
static func available() -> bool:
	if in_app():
		return bool(ServerConfig.get_value("google_app_login", false))
	return in_browser() and bool(ServerConfig.get_value("google_login", false))


static func redirect_url() -> String:
	return ApiManager.base_url + "/auth/google/redirect"


## Leaves the game for Google's account picker (the page comes back to /play/ afterwards, the phone's
## browser back to the app).
static func start() -> void:
	if in_app():
		var verifier := _base64url(Crypto.new().generate_random_bytes(32))
		_save_pending(verifier)
		last_navigation = "%s?challenge=%s" % [redirect_url(), challenge_for(verifier)]
		if OS.has_feature("android"):
			OS.shell_open(last_navigation)
		return
	last_navigation = redirect_url()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.assign(%s)" % JSON.stringify(last_navigation), true)


## {code} or {error} from an address fragment ("#google_code=abc"), else {}.
static func parse_fragment(fragment: String) -> Dictionary:
	var found := {}
	for pair in fragment.trim_prefix("#").split("&", false):
		var key := pair.get_slice("=", 0)
		if key in ["google_code", "google_error"] and pair.contains("="):
			var value := pair.get_slice("=", 1).uri_decode()
			if value != "":
				found[key.trim_prefix("google_")] = value
	return found


## {code} or {error} from the link the phone's browser opened the app with, else {}.
static func parse_link(link: String) -> Dictionary:
	return parse_fragment(link.get_slice("?", 1)) if link.begins_with(APP_LINK + "?") else {}


## The S256 code challenge of a verifier (RFC 7636): what the server sees until the code is traded.
static func challenge_for(verifier: String) -> String:
	return _base64url(verifier.sha256_buffer())


static func _base64url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


## The sign-in under way, from before Android may have closed the game behind the browser. The link
## on the intent now is an older sign-in's, which stays there until a new one replaces it.
static func _save_pending(verifier: String) -> void:
	var pending := ConfigFile.new()
	pending.set_value("google", "verifier", verifier)
	pending.set_value("google", "started", Time.get_unix_time_from_system())
	pending.set_value("google", "old_link", _launch_link())
	pending.save(PENDING_FILE)


## The link that opened the app, or brought it back to the front: Android keeps it on the activity's
## intent.
static func _launch_link() -> String:
	if test_app:
		return test_link
	if not Engine.has_singleton("AndroidRuntime"):
		return ""
	var activity: Variant = Engine.get_singleton("AndroidRuntime").call("getActivity")
	var intent: Variant = activity.getIntent() if activity != null else null
	var link: Variant = intent.getDataString() if intent != null else null
	return link if link is String else ""


## The app's Google result: {code, verifier}, {error}, or {} until the browser has brought the app
## back. Once only, as the sign-in under way ends here.
static func _take_app_result() -> Dictionary:
	var pending := ConfigFile.new()
	if pending.load(PENDING_FILE) != OK:
		return {}
	if Time.get_unix_time_from_system() - float(pending.get_value("google", "started", 0.0)) > PENDING_SECONDS:
		DirAccess.remove_absolute(PENDING_FILE)
		return {}
	var link := _launch_link()
	if link == str(pending.get_value("google", "old_link", "")):
		return {}
	var result := parse_link(link)
	if result.is_empty():
		return {}
	DirAccess.remove_absolute(PENDING_FILE)
	if result.has("code"):
		result["verifier"] = str(pending.get_value("google", "verifier", ""))
	return result


## Reads this page's Google result ({code}, {error} or {}) and clears it from the address bar, so a
## reload or a shared link never replays it. In the Android app: _take_app_result().
static func take_result() -> Dictionary:
	if in_app():
		return _take_app_result()
	var fragment := ""
	if OS.has_feature("web"):
		var current: Variant = JavaScriptBridge.eval("window.location.hash", true)
		fragment = str(current) if current is String else ""
	elif test_web:
		fragment = test_fragment
		test_fragment = ""
	var result := parse_fragment(fragment)
	if not result.is_empty() and OS.has_feature("web"):
		JavaScriptBridge.eval("history.replaceState(null, '', window.location.pathname + window.location.search)", true)
	return result


static func error_message(reason: String) -> String:
	return ERRORS.get(reason, "Google sign-in didn't work. Please try again.")


## Finishes a sign-in Google just sent the player back from (`result` from take_result()):
## signed in, the dashboard (and the name dialog for a new account); otherwise the login screen
## with what went wrong.
static func finish(ui: UIRoot, result: Dictionary) -> void:
	if result.has("error"):
		_fail(ui, error_message(str(result["error"])))
		return
	if not result.has("code"):
		return
	ui.toast("Signing in with Google...")
	var res: Dictionary = await ApiManager.google_exchange(str(result["code"]), str(result.get("verifier", "")))
	if not res.ok:
		_fail(ui, str(res.error) if str(res.error) != "" else error_message("token"))
		return
	ui.home()
	ui.toast(Lang.t("Welcome, %s!") % ApiManager.user.get("username", "General"), AppTheme.MINT)
	if bool(res.data.get("new_account", false)):
		CommanderNameDialog.open(ui, str(ApiManager.user.get("username", "")))


static func _fail(ui: UIRoot, message: String) -> void:
	ui.show_screen("auth", {"next": "home", "mode": "login", "error": message})
	ui.toast(message, AppTheme.RED)


## The "Continue with Google" button, `height` tall (Google's 40 px button scaled up: the G, the
## text and the padding grow with it).
static func button(action: Callable, height := 52.0) -> Button:
	var k := height / 40.0
	var b := AppTheme.button("", "Ghost", action, height)
	b.name = "GoogleButton"
	b.tooltip_text = "Sign in or sign up with your Google account"
	var style := StyleBoxFlat.new()
	style.bg_color = FILL
	style.border_color = STROKE
	style.set_border_width_all(1)
	style.set_corner_radius_all(int(height / 2.0))  # Google's pill shape.
	style.anti_aliasing = true
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, style)
	# Pressed: a light state layer over the whole button, the G included, as Google's buttons do.
	b.button_down.connect(func() -> void: b.modulate = Color(0.9, 0.9, 0.9))
	b.button_up.connect(func() -> void: b.modulate = Color.WHITE)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(10.0 * k))
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12.0 * k
	row.offset_right = -12.0 * k
	var logo := TextureRect.new()
	logo.name = "GoogleLogo"
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.custom_minimum_size = Vector2.ONE * roundf(20.0 * k / LOGO_SHARE)
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(logo)
	var words := Label.new()
	words.text = LABEL
	words.add_theme_font_override("font", FONT)
	words.add_theme_font_size_override("font_size", roundi(14.0 * k))
	words.add_theme_color_override("font_color", TEXT)
	words.add_theme_constant_override("outline_size", 0)
	words.add_theme_constant_override("shadow_offset_x", 0)
	words.add_theme_constant_override("shadow_offset_y", 0)
	words.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	b.add_child(row)
	b.custom_minimum_size.x = row.get_combined_minimum_size().x + 24.0 * k
	return b


## A thin "or" line between the Google button and the email form.
static func or_divider() -> Control:
	var row := AppTheme.hbox(10)
	row.name = "OrDivider"
	for i in 2:
		var line := ColorRect.new()
		line.color = Color(AppTheme.MUTED, 0.45)
		line.custom_minimum_size.y = 2
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		if i == 0:
			row.add_child(AppTheme.label("or", "MutedLabel", 16))
	return row
