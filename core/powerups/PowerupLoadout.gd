class_name PowerupLoadout
extends Node
## The powerups the player owns and the 5 they bring into Select-mode matches. Everyone owns the
## free starter set (PowerupLibrary.STARTER); the rest are bought with credits, never money (buy(),
## POST /api/powerups/{id}/buy). Synced with GET/PUT /api/powerups/loadout when logged in (the server
## decides what's owned and refuses hands with unowned cards), and kept in user://powerups.cfg so
## offline practice works too. Guests own the starter set; their offline practice deals from every
## card (deal_pool()), a taste of the rest. Lives on GameSession as `GameSession.powerups`.

signal changed

const SAVE_FILE := "user://powerups.cfg"

var slots: Array[String] = PowerupLibrary.DEFAULT_LOADOUT.duplicate()
var _owned: Dictionary = {}  # Bought or kept (beyond the starter set): id -> true, from the server.
var _fetching := false
var _fetch_again := false


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_FILE) == OK:
		var saved := PowerupLibrary.sanitize(cfg.get_value("powerups", "slots", []))
		if not saved.is_empty():
			slots = saved
		if ApiManager.is_logged_in() and int(cfg.get_value("powerups", "user_id", -1)) == int(ApiManager.user.get("id", -2)):
			_take_owned(cfg.get_value("powerups", "owned", []))  # Until the server answers (offline).
	ApiManager.auth_changed.connect(_on_auth_changed)
	fetch()


## The player owns this card: the starter set, or bought (logged in).
func owns(id: String) -> bool:
	return PowerupLibrary.has(id) and (PowerupLibrary.STARTER.has(id) or _owned.has(id))


## Kept for older callers: owned.
func is_unlocked(id: String) -> bool:
	return owns(id)


## How many a Select hand holds.
func hand_size() -> int:
	return PowerupLibrary.MAX_SLOTS


## Every card the player owns, in library order: what Select picks from and Random deals from.
func unlocked_ids() -> Array[String]:
	var list: Array[String] = []
	for id: String in PowerupLibrary.ids():
		if owns(id):
			list.append(id)
	return list


## What Random mode deals from offline: the cards they own, or every card for guests.
func deal_pool() -> Array[String]:
	return unlocked_ids() if ApiManager.is_logged_in() else PowerupLibrary.ids()


func owned_count() -> int:
	return unlocked_ids().size()


## What a match brings: the chosen slots they own, topped up from the defaults and then what they own.
func active_slots() -> Array[String]:
	var list: Array[String] = []
	for id: String in slots + PowerupLibrary.DEFAULT_LOADOUT + unlocked_ids():
		if list.size() >= PowerupLibrary.MAX_SLOTS:
			break
		if owns(id) and not list.has(id):
			list.append(id)
	return list


## Coroutine: buys a card with credits (logged in). Resolves to the request result; on success the
## card is owned at once and `changed` fires.
func buy(id: String) -> Dictionary:
	if not ApiManager.is_logged_in():
		return {"ok": false, "status": 401, "data": {}, "error": Lang.t("Log in to buy powerups.")}
	var res: Dictionary = await ApiManager.buy_powerup(id)
	if res.ok:
		_take_owned(res.data.get("owned", []))
		_owned[id] = true
		_save_local()
		changed.emit()
	return res


## Coroutine: when logged in, loads the saved loadout and the owned cards from the account.
func fetch() -> void:
	if _fetching:
		_fetch_again = true  # The login changed mid-flight: fetch again afterwards.
		return
	_fetching = true
	var loadout := {}
	if ApiManager.is_logged_in():
		loadout = await ApiManager.request(HTTPClient.METHOD_GET, "/api/powerups/loadout")
	if loadout.get("ok", false):
		if loadout["data"].get("owned") is Array:
			_take_owned(loadout["data"]["owned"])
		if loadout["data"].get("slots") is Array:
			var remote := PowerupLibrary.sanitize(loadout["data"]["slots"])
			if not remote.is_empty():
				slots = remote
		_save_local()
	_fetching = false
	changed.emit()
	if _fetch_again:
		_fetch_again = false
		fetch()


## Coroutine: picks a new loadout. Returns "" when saved, otherwise what's wrong.
func save(new_slots: Array) -> String:
	var clean := PowerupLibrary.sanitize(new_slots)
	if clean.size() != hand_size():
		return Lang.t("Pick exactly %d powerups.") % hand_size()
	for id: String in clean:
		if not owns(id):
			return Lang.t("You don't own %s yet. Buy it with credits first.") % PowerupLibrary.display_name(id)
	slots = clean
	_save_local()
	changed.emit()
	if ApiManager.is_logged_in():
		var res := await ApiManager.request(HTTPClient.METHOD_PUT, "/api/powerups/loadout", {"slots": clean})
		if not res.ok and res.status != 404 and res.status != 0:
			return res.error
	return ""


## Tests and the server's word: exactly these cards are owned beyond the starter set.
func set_owned(ids: Array) -> void:
	_take_owned(ids)
	changed.emit()


func _take_owned(ids: Variant) -> void:
	_owned.clear()
	if ids is Array:
		for id: Variant in ids:
			if id is String and PowerupLibrary.has(id) and not PowerupLibrary.STARTER.has(id):
				_owned[id] = true


func _save_local() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("powerups", "slots", Array(slots))
	if ApiManager.is_logged_in():
		cfg.set_value("powerups", "user_id", int(ApiManager.user.get("id", -1)))
		cfg.set_value("powerups", "owned", _owned.keys())
	cfg.save(SAVE_FILE)


func _on_auth_changed(_logged_in: bool) -> void:
	_owned.clear()
	changed.emit()
	fetch()
