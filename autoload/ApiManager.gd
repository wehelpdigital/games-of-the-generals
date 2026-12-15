extends Node
## REST client for the Laravel API (Sanctum bearer tokens) plus persistent login.
##
## Every call is a coroutine that resolves to a uniform result:
##     var res := await ApiManager.login("aguinaldo", "secret123")
##     if res.ok: print(res.data) else: print(res.status, res.error)
## The token is stored in user://auth.json (IndexedDB on web, app storage on Android/iOS). Tokens
## never expire: a login lasts until the player logs out. In the browser the server also keeps it in
## a login cookie, which restore_session() trades back when the browser cleared the game's storage.
## Override the server with a user arg (`godot -- --api-url=http://127.0.0.1:8000`) or the
## GOTG_API_URL environment variable.

signal auth_changed(logged_in: bool)
signal user_updated(user: Dictionary)
signal watched_request_done  ## A request TapLoader was counting has answered.

const DEFAULT_BASE_URL := "https://games-of-the-generals-web-production-6zraos.laravel.cloud"
const AUTH_FILE := "user://auth.json"
const REQUEST_TIMEOUT := 15.0

var base_url := DEFAULT_BASE_URL
## TapLoader stays up while the requests a tap started are out. It turns this on while a tap's action
## runs, so only that action's requests count, not whatever else is going on in the background.
var watch_requests := false
var watched_requests := 0
var token := ""
var user: Dictionary = {}

## Tests: func(method: int, path: String, body: Variant) -> Dictionary, a result as request()
## gives; every request goes to it instead of the server while set.
var mock: Callable


func _ready() -> void:
	var env_url := OS.get_environment("GOTG_API_URL")
	if env_url != "":
		base_url = env_url
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--api-url="):
			base_url = arg.trim_prefix("--api-url=")
	base_url = base_url.rstrip("/")
	_load_session()


func is_logged_in() -> bool:
	return token != ""


# --- Auth -------------------------------------------------------------------------------------

func register(username: String, email: String, password: String, password_confirmation: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/register", {
		"username": username,
		"email": email,
		"password": password,
		"password_confirmation": password_confirmation,
		"device_name": _device_name(),
	}, false)
	if res.ok:
		_set_session(res.data.get("token", ""), res.data.get("user", {}))
		Analytics.event("sign_up", {"method": "password"})
	return res


## `login` accepts an email address or a username.
func login(login_name: String, password: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/login", {
		"login": login_name,
		"password": password,
		"device_name": _device_name(),
	}, false)
	if res.ok:
		_set_session(res.data.get("token", ""), res.data.get("user", {}))
		Analytics.event("login", {"method": "password"})
	return res


## Continue with Google, in the browser: trades the one-time code the server put in the page's
## address (/play/#google_code=...) for a login, kept like any other (GoogleSignIn). data.new_account
## is true for an account Google just created.
func google_exchange(code: String, verifier := "") -> Dictionary:
	var body := {"code": code, "device_name": _device_name()}
	if verifier != "":
		body["verifier"] = verifier  # The Android app's proof that it started this sign-in.
	var res := await request(HTTPClient.METHOD_POST, "/api/auth/google/exchange", body, false)
	if res.ok:
		_set_session(res.data.get("token", ""), res.data.get("user", {}))
		Analytics.event("sign_up" if bool(res.data.get("new_account", false)) else "login", {"method": "google"})
	return res


## Continue with Google through a native SDK (iOS, Android Credential Manager; not built yet): signs
## in with the ID token Google's sign-in SDK returned. Same answer as google_exchange().
func google_id_token(id_token: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/auth/google/id-token", {
		"id_token": id_token,
		"device_name": _device_name(),
	}, false)
	if res.ok:
		_set_session(res.data.get("token", ""), res.data.get("user", {}))
	return res


## Continue with Steam (the Steam build, SteamApp): signs in with a Steam Web API ticket (hex). With
## `create` a Steam account no one linked yet gets a new account (data.new_account); without it that
## answers 404 {error: "not_linked"}.
func steam_sign_in(ticket: String, persona: String, create: bool) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/auth/steam", {
		"ticket": ticket,
		"persona": persona,
		"create": create,
		"device_name": _device_name(),
	}, false)
	if res.ok:
		_set_session(res.data.get("token", ""), res.data.get("user", {}))
		Analytics.event("sign_up" if bool(res.data.get("new_account", false)) else "login", {"method": "steam"})
	return res


## From now on this Steam account signs in to the account signed in (409 when it already signs in to
## another one).
func steam_link(ticket: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/auth/steam/link", {"ticket": ticket})
	if res.ok and res.data.get("user") is Dictionary:
		_update_user(res.data["user"])
	return res


## A new username, once, on an account Continue with Google or Steam created (403 for every other account).
func change_username(username: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_PATCH, "/api/user/username", {"username": username})
	if res.ok and res.data.get("user") is Dictionary:
		_update_user(res.data["user"])
	return res


func logout() -> void:
	if is_logged_in():
		await request(HTTPClient.METHOD_POST, "/api/logout")
	_clear_session()


## A new password (POST /api/user/password). `current` is the account's own; accounts made with
## Google or Steam (user.has_password false) set their first without one, and can then sign in with
## it on any device.
func change_password(current: String, new_password: String, confirm: String) -> Dictionary:
	var body := {"password": new_password, "password_confirmation": confirm}
	if current != "":
		body["current_password"] = current
	var res := await request(HTTPClient.METHOD_POST, "/api/user/password", body)
	if res.ok and res.data.get("user") is Dictionary:
		_update_user(res.data["user"])
	return res


## Deletes the signed-in account and everything in it, for good (DELETE /api/user). `confirm` is the
## username typed out; `password` is the account's own, which accounts made with Google or Steam
## don't have (user.delete_needs_password says which). Signs out here once it's gone.
func delete_account(confirm: String, password := "") -> Dictionary:
	var body := {"confirm": confirm}
	if password != "":
		body["password"] = password
	var res := await request(HTTPClient.METHOD_DELETE, "/api/user", body)
	if res.ok:
		_clear_session()
	return res


## Web: signs back in with the server's login cookie after the browser cleared the game's storage
## (Safari drops a site's storage after a week away). Resolves to whether it did; without a cookie it
## quietly does nothing.
func restore_session() -> bool:
	if is_logged_in():
		return false
	var res := await request(HTTPClient.METHOD_POST, "/api/auth/restore", null, false)
	if not res.ok or is_logged_in() or str(res.data.get("token", "")) == "":
		return false
	_set_session(str(res.data["token"]), res.data.get("user", {}))
	return true


func fetch_user() -> Dictionary:
	var res := await request(HTTPClient.METHOD_GET, "/api/user")
	if res.ok:
		_update_user(res.data.get("user", {}))
	return res


# --- Realtime ---------------------------------------------------------------------------------

func realtime_config() -> Dictionary:
	return await request(HTTPClient.METHOD_GET, "/api/realtime-config", null, false)


func broadcasting_auth(socket_id: String, channel_name: String) -> Dictionary:
	return await request(HTTPClient.METHOD_POST, "/api/broadcasting/auth", {
		"socket_id": socket_id,
		"channel_name": channel_name,
	})


# --- Leaderboard & shop -----------------------------------------------------------------------

## period: "global" or "monthly"; month: "YYYY-MM" (monthly only, empty = current month).
func leaderboard(period := "global", page := 1, per_page := 20, month := "") -> Dictionary:
	var query := "?period=%s&page=%d&per_page=%d" % [period, page, per_page]
	if month != "":
		query += "&month=" + month
	return await request(HTTPClient.METHOD_GET, "/api/leaderboard" + query, null, false)


func shop_items() -> Dictionary:
	return await request(HTTPClient.METHOD_GET, "/api/shop/items", null, false)


func inventory() -> Dictionary:
	return await request(HTTPClient.METHOD_GET, "/api/shop/inventory")


func purchase(slug: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/shop/purchase", {"slug": slug})
	if res.ok:
		_merge_user({"credits": res.data.get("credits"), "equipped": res.data.get("equipped")})
	return res


# --- Store (real money: Store.gd, docs/monetization.md in the web repo) ----------------------------

## Opens an order: {category, slug} for a cosmetic or {product: "remove_ads"}. data: {order_id,
## product_id, price_cents, ...}; 503 {error: "store_unavailable"} until the server can sell.
func store_order(body: Dictionary) -> Dictionary:
	return await request(HTTPClient.METHOD_POST, "/api/store/orders", body)


## The server checks a Google Play purchase for an order and grants it (200 with the new inventory,
## 202 while the payment is pending).
func store_verify(order_id: String, product_id: String, purchase_token: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/store/google/verify", {
		"order_id": order_id, "product_id": product_id, "purchase_token": purchase_token,
	})
	if res.ok:
		_merge_user({"ad_free": res.data.get("ad_free"), "credits": res.data.get("credits")})
	return res


## Purchases Google Play still holds: [{product_id, purchase_token}].
func store_restore(purchases: Array) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/store/google/restore", {"purchases": purchases})
	if res.ok:
		_merge_user({"ad_free": res.data.get("ad_free"), "credits": res.data.get("credits")})
	return res


## The player approved a Steam order: the server finalizes it with Steam and grants it (200 with the
## new inventory, 202 while Steam still waits for the approval, 409 when it was declined).
func store_steam_finalize(order_id: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/store/steam/finalize", {"order_id": order_id})
	if res.ok:
		_merge_user({"credits": res.data.get("credits")})
	return res


## Steam orders a closed game left open: finished, or given up.
func store_steam_restore() -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/store/steam/restore")
	if res.ok:
		_merge_user({"credits": res.data.get("credits")})
	return res


## Buys a powerup card with credits (never money). data: {id, owned, credits, price}.
func buy_powerup(id: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/powerups/%s/buy" % id.uri_encode())
	if res.ok:
		_merge_user({"credits": res.data.get("credits")})
	return res


## Stores the equipped cosmetics on the account so opponents see them (test mode: no ownership check).
func save_loadout(loadout: Dictionary) -> Dictionary:
	var res := await request(HTTPClient.METHOD_PUT, "/api/user/loadout", {"loadout": loadout})
	if res.ok and res.data.get("user") is Dictionary:
		_update_user(res.data["user"])
	return res


func equip(slug: String) -> Dictionary:
	var res := await request(HTTPClient.METHOD_POST, "/api/shop/equip", {"slug": slug})
	if res.ok:
		_merge_user({"equipped": res.data.get("equipped")})
	return res


# --- Matches (the server is the arbiter; these only submit intents) ---------------------------

## Resumes your open match, joins a waiting one, or creates a new one. data.match is a MatchView.
func find_match() -> Dictionary:
	return await request(HTTPClient.METHOD_POST, "/api/games")


## Open matches hosted by others ({data: [{id, host, created_at}]}) plus your own unfinished match
## (`your_match`, a MatchView or null).
func lobby() -> Dictionary:
	return await request(HTTPClient.METHOD_GET, "/api/lobby")


## Hosts a new lobby match. 409 with data.match_id when you're already in one.
func create_match() -> Dictionary:
	return await request(HTTPClient.METHOD_POST, "/api/games/create")


func join_match(match_id: int) -> Dictionary:
	return await request(HTTPClient.METHOD_POST, "/api/games/%d/join" % match_id)


func get_match(match_id: int) -> Dictionary:
	return await request(HTTPClient.METHOD_GET, "/api/games/%d" % match_id)


## placements: [{rank, x, y}] × 21, all inside your home rows.
func submit_setup(match_id: int, placements: Array) -> Dictionary:
	return await request(HTTPClient.METHOD_POST, "/api/games/%d/setup" % match_id, {"placements": placements})


func send_move(match_id: int, from: Vector2i, to: Vector2i) -> Dictionary:
	return await request(HTTPClient.METHOD_POST, "/api/games/%d/move" % match_id, {
		"from": {"x": from.x, "y": from.y},
		"to": {"x": to.x, "y": to.y},
	})


## Throws a cosmetic taunt at the opponent's side; broadcast as `Taunt` (not game state).
func taunt(match_id: int, slug: String) -> Dictionary:
	return await request(HTTPClient.METHOD_POST, "/api/games/%d/taunt" % match_id, {"taunt": slug})


func resign(match_id: int) -> Dictionary:
	return await request(HTTPClient.METHOD_POST, "/api/games/%d/resign" % match_id)


# --- Transport --------------------------------------------------------------------------------

## Sends one JSON request. Resolves to {ok, status, data, error}; `error` is a readable message
## (the first validation error when the server returns 422).
func request(method: int, path: String, body: Variant = null, authenticated := true) -> Dictionary:
	if mock.is_valid():
		return mock.call(method, path, body)
	var http := HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT
	# In the browser, fetch() already un-gzips responses; decompressing again fails the request.
	http.accept_gzip = not OS.has_feature("web")
	add_child(http)

	# The platform, for the server's usage history (App\Activity\ActivityLog).
	var headers := PackedStringArray(["Accept: application/json", "X-Client-Platform: " + Analytics.platform()])
	var payload := ""
	if body != null:
		headers.append("Content-Type: application/json")
		payload = JSON.stringify(body)
	if authenticated and token != "":
		headers.append("Authorization: Bearer " + token)

	var err := http.request(base_url + path, headers, method, payload)
	if err != OK:
		http.queue_free()
		return _result(false, 0, {}, Lang.t("Could not send request (error %d).") % err)

	var watched := watch_requests
	if watched:
		watched_requests += 1
	var response: Array = await http.request_completed
	if watched:
		watched_requests -= 1
		watch_requests = true  # What the tap does with this answer may ask for more.
		_watched_answer_done.call_deferred()
	http.queue_free()
	var result: int = response[0]
	var status: int = response[1]
	var raw: PackedByteArray = response[3]

	if result != HTTPRequest.RESULT_SUCCESS:
		return _result(false, 0, {}, "Can't reach the server. Check your connection.")

	var data: Dictionary = {}
	var text := raw.get_string_from_utf8()
	if text != "":
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary:
			data = parsed

	var ok := status >= 200 and status < 300
	if status == 401 and authenticated and token != "":
		_clear_session()
	return _result(ok, status, data, "" if ok else _error_message(status, data))


func _watched_answer_done() -> void:
	watch_requests = false
	watched_request_done.emit()


func _result(ok: bool, status: int, data: Dictionary, error: String) -> Dictionary:
	return {"ok": ok, "status": status, "data": data, "error": error}


func _error_message(status: int, data: Dictionary) -> String:
	var errors: Variant = data.get("errors")
	if errors is Dictionary and not errors.is_empty():
		var first: Variant = errors.values()[0]
		if first is Array and not first.is_empty():
			return str(first[0])
	var message := str(data.get("message", ""))
	if status == 429:
		return "Too many tries. Wait a minute, then try again."
	if status >= 500 and message in ["", "Server Error", "Service Unavailable", "Bad Gateway", "Gateway Timeout"]:
		return "The game's server is busy or being updated. Please try again in a moment."
	if message != "":
		return message
	return Lang.t("Something went wrong (error %d). Please try again.") % status


func _device_name() -> String:
	return Lang.t("Godot %s") % OS.get_name()


# --- Session persistence ----------------------------------------------------------------------

func _set_session(new_token: String, new_user: Dictionary) -> void:
	token = new_token
	user = new_user
	_save_session()
	auth_changed.emit(is_logged_in())
	user_updated.emit(user)


func _clear_session() -> void:
	var was_logged_in := is_logged_in()
	token = ""
	user = {}
	if FileAccess.file_exists(AUTH_FILE):
		DirAccess.remove_absolute(AUTH_FILE)
	if was_logged_in:
		auth_changed.emit(false)


func _update_user(new_user: Dictionary) -> void:
	user = new_user
	_save_session()
	user_updated.emit(user)


func _merge_user(fields: Dictionary) -> void:
	for key in fields:
		if fields[key] != null:
			user[key] = fields[key]
	_save_session()
	user_updated.emit(user)


func _save_session() -> void:
	var file := FileAccess.open(AUTH_FILE, FileAccess.WRITE)
	if file == null:
		push_warning("Could not write %s (error %d)" % [AUTH_FILE, FileAccess.get_open_error()])
		return
	file.store_string(JSON.stringify({"token": token, "user": user, "base_url": base_url}))


func _load_session() -> void:
	if not FileAccess.file_exists(AUTH_FILE):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(AUTH_FILE))
	if not parsed is Dictionary:
		return
	# A token is only valid for the server that issued it.
	if parsed.get("base_url", base_url) != base_url:
		return
	token = parsed.get("token", "")
	user = parsed.get("user", {})
