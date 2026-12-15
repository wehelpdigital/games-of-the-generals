class_name SteamApp
extends RefCounted
## The Steam build. GodotSteam (the GDExtension, MIT, 4.11 or newer; added at Steam-port time like the
## Android plugins, see docs/steam.md) talks to the Steam client; this talks to GodotSteam's engine
## singleton ("Steam") by name, so the game builds and runs without it. Everywhere else running() is
## false and nothing here does anything.
##
##   - Continue with Steam: a Web API ticket (getAuthTicketForWebApi with IDENTITY) that the server
##     has Steam check (POST /api/auth/steam). sign_in_quietly() at start signs in the account linked
##     to this Steam account, or links Steam to the account already signed in; it never creates one
##     (the "Continue with Steam" button on the login screen does).
##   - Purchases (Store.gd): the server opens a Steam order, Steam asks the player to approve it in
##     its overlay, and authorization() is their answer (microtransaction_auth_response).
##
## Steam has no ads (Valve's rules): Ads.gd only shows them in the Android app, and No Ads isn't sold.

const SINGLETON := "Steam"
const IDENTITY := "salpakan"  ## Must match the server's config/store.php steam.identity.
## The app id Valve assigns. 0 lets Steam's launch (or steam_appid.txt beside the game while
## developing) say it.
const APP_ID := 0
const TICKET_SECONDS := 15.0
const INIT_OK := 0  ## STEAM_API_INIT_RESULT_OK
const RESULT_OK := 1  ## Steam's k_EResultOK

## Tests: stands in for GodotSteam's singleton (same method and signal names).
static var test_steam: Object = null

static var _steam: Object = null
static var _started := false
static var _ok := false
static var _bridge: Bridge = null
static var _answers := {}  # Steam order id (as text) -> whether the player approved it.
static var _ticket_handle := 0


## Relays GodotSteam's signals as one Dictionary each (statics can't have signals of their own).
class Bridge:
	extends RefCounted
	signal ticket(answer: Variant)
	signal authorization(answer: Variant)


## GodotSteam's singleton, or null (every build without it).
static func steam() -> Object:
	var found: Object = test_steam if test_steam != null else (Engine.get_singleton(SINGLETON) if Engine.has_singleton(SINGLETON) else null)
	if found != _steam:
		_steam = found
		_started = false
		_ok = false
		_bridge = null
		_answers.clear()
		_ticket_handle = 0
	return _steam


## True in the Steam build with Steam running: sign-in and purchases go through Steam.
static func running() -> bool:
	var found := steam()
	if found == null:
		return false
	if not _started:
		_started = true
		_ok = _start(found)
	return _ok


## The server can sign players in with Steam (GET /api/config "steam_login").
static func available() -> bool:
	return running() and bool(ServerConfig.get_value("steam_login", false))


## A Steam Deck: Steam sets SteamDeck=1 for games it starts there, and says so when it's running.
static func on_steam_deck() -> bool:
	if OS.get_environment("SteamDeck") == "1":
		return true
	return running() and bool(steam().call("isSteamRunningOnSteamDeck"))


## Steam's on-screen keyboard beside a text field (`field` in window pixels), for players with only a
## controller: on a Steam Deck, or in Big Picture. What they type arrives as key presses. Returns
## whether Steam showed it (never outside the Steam build).
static func show_keyboard(field: Rect2, multiline := false) -> bool:
	if not running() or not on_steam_deck():
		return false
	var mode := 1 if multiline else 0  # EFloatingGamepadTextInputMode: single line, multiple lines.
	return bool(steam().call("showFloatingGamepadTextInput", mode, int(field.position.x), int(field.position.y),
		int(field.size.x), int(field.size.y)))


static func persona() -> String:
	return str(steam().call("getPersonaName")) if running() else ""


static func reset_for_tests() -> void:
	test_steam = null
	_steam = null
	_started = false
	_ok = false
	_bridge = null
	_answers.clear()
	_ticket_handle = 0


static func _start(found: Object) -> bool:
	# embed_callbacks: GodotSteam runs Steam's callbacks itself, every frame.
	var init: Variant = found.call("steamInitEx", APP_ID, true)
	if not (init is Dictionary and int((init as Dictionary).get("status", -1)) == INIT_OK):
		push_warning("Steam didn't start: %s" % str((init as Dictionary).get("verbal", init) if init is Dictionary else init))
		return false
	_bridge = Bridge.new()
	var bridge := _bridge
	found.connect("get_ticket_for_web_api", func(handle: int, result: int, size: int, buffer: Variant) -> void:
		bridge.ticket.emit({"handle": handle, "result": result, "size": size, "buffer": buffer}))
	found.connect("microtransaction_auth_response", func(_app_id: int, order_id: int, authorized: bool) -> void:
		_answers[str(order_id)] = authorized
		bridge.authorization.emit({"order_id": str(order_id), "authorized": authorized}))
	return true


## Coroutine: a fresh Web API ticket for the server, as hex ("" when Steam couldn't make one). The
## one before it is cancelled: the server has checked it by now.
static func web_ticket() -> String:
	if not running():
		return ""
	if _ticket_handle != 0:
		steam().call("cancelAuthTicket", _ticket_handle)
		_ticket_handle = 0
	var wait := Store.wait_for(_bridge.ticket, TICKET_SECONDS)
	_ticket_handle = int(steam().call("getAuthTicketForWebApi", IDENTITY))
	var answer: Variant = await wait.result()
	if not answer is Dictionary or int((answer as Dictionary).get("result", 0)) != RESULT_OK:
		return ""
	var buffer: Variant = answer["buffer"]
	var bytes: PackedByteArray = buffer if buffer is PackedByteArray else PackedByteArray(buffer if buffer is Array else [])
	var size := int(answer.get("size", bytes.size()))
	return bytes.slice(0, size if size > 0 else bytes.size()).hex_encode()


## Coroutine: whether the player approved this Steam order in the overlay (true or false), or null
## when they didn't answer within `seconds`.
static func authorization(order_id: String, seconds: float) -> Variant:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not _answers.has(order_id):
		var left := (deadline - Time.get_ticks_msec()) / 1000.0
		if left <= 0.0 or _bridge == null:
			return null
		await Store.wait_for(_bridge.authorization, left).result()
	return _answers[order_id]


# --- Signing in ----------------------------------------------------------------------------------

## At start in the Steam build: signs in the account linked to this Steam account when no one is
## signed in (and goes home if the title is still up), or links Steam to the account that is. Quiet:
## nothing shows when it can't, and it never creates an account.
static func sign_in_quietly(ui: UIRoot) -> void:
	if not available():
		return
	if ApiManager.is_logged_in():
		if not bool(ApiManager.user.get("steam_linked", false)):
			var link_ticket := await web_ticket()
			if link_ticket != "":
				await ApiManager.steam_link(link_ticket)  # 409 when another account has it: left as it is.
		return
	var ticket := await web_ticket()
	if ticket == "" or ApiManager.is_logged_in():
		return
	var res: Dictionary = await ApiManager.steam_sign_in(ticket, persona(), false)
	if res.ok and ui != null and ui.current_name in ["title", "auth"]:
		ui.home()
		ui.toast(Lang.t("Welcome back, %s!") % ApiManager.user.get("username", "General"), AppTheme.MINT)


## The login screen's "Continue with Steam": signs in this Steam account's player, making the account
## the first time (and offering it its own commander name).
static func continue_with_steam(ui: UIRoot) -> Dictionary:
	ui.toast("Signing in with Steam...")
	var ticket := await web_ticket()
	if ticket == "":
		ui.toast("Steam couldn't confirm who you are. Is Steam running?", AppTheme.RED)
		return {"ok": false, "status": 0, "data": {}, "error": "steam_ticket"}
	var res: Dictionary = await ApiManager.steam_sign_in(ticket, persona(), true)
	if not res.ok:
		ui.toast(str(res.error) if str(res.error) != "" else "Steam sign-in didn't work. Please try again.", AppTheme.RED)
		return res
	ui.home()
	ui.toast(Lang.t("Welcome, %s!") % ApiManager.user.get("username", "General"), AppTheme.MINT)
	if bool(res.data.get("new_account", false)):
		CommanderNameDialog.open(ui, str(ApiManager.user.get("username", "")), "Steam")
	return res


## The "Continue with Steam" button, `height` tall: Steam's dark blue-grey with white words.
static func button(action: Callable, height := 52.0) -> Button:
	var b := AppTheme.button("Continue with Steam", "Ghost", action, height)
	b.name = "SteamButton"
	b.tooltip_text = "Sign in or sign up with your Steam account"
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#2a475e") if state in ["hover", "hover_pressed"] else Color("#171a21")
		style.set_corner_radius_all(int(height / 2.0))
		style.anti_aliasing = true
		b.add_theme_stylebox_override(state, style)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(color, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
	b.add_theme_constant_override("outline_size", 0)
	return b
