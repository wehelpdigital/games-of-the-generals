class_name PlayPass
extends RefCounted
## The Commander Pass and the daily free online battles, client side. The server decides
## (App\Social\PlayPass, docs/social.md in the web repo); this reads the `play_pass` it sends:
##
##     {product, subscribed, until, unlimited, enabled, limit, used, left, resets_at, counted}
##
## ApiManager keeps it in ApiManager.play_pass from every response that carries it (login,
## /api/user, quick match, the ranked queue, the lobby, join, leave), from the PlayPassUpdate
## notice (Social) and at the daily reset. Players without the pass get `limit` (7) Ranked and
## Quick Matches a day; rooms with friends, invites, rematches and Play vs AI stay free. The
## Ranked and Quick Match buttons call gate() first, so an empty battery opens the upgrade dialog
## instead of a request the server would refuse (402 {error: "daily_limit"}, see handle()).
##
## Buying: pricing and store products come later. buy() runs `store_handler` when a store
## integration sets one, and opens the "coming soon" sheet until then.

const RANKED := "ranked"
const QUICK := "quick"
const PRODUCT := "Commander Pass"
const LIMIT_ERROR := "daily_limit"

## The pass's product id in each storefront (storefront()). Placeholders until pricing is set:
## create the products with these ids, or change them here.
const STORE_PRODUCTS := {
	"web": "commander_pass",
	"google_play": "commander_pass",
	"app_store": "commander_pass",
	"steam": "commander_pass",
}

## A store integration (web checkout, Google Play Billing, StoreKit, Steamworks) sets this to
## func(product_id: String, ui: UIRoot) -> void. It runs the purchase, has the server verify the
## receipt and set the pass (users.pass_until), then calls ApiManager.refresh_play_pass(). While
## it is unset, buy() shows the "coming soon" sheet.
static var store_handler := Callable()

## The free-battle count a battery last showed (-1: none yet), so a screen that opens after a match
## still animates the battle it used.
static var shown_left := -1


static func state() -> Dictionary:
	return ApiManager.play_pass


## Whether there is a battery to show at all: logged in, and the server sent a play pass.
static func active(pp := state()) -> bool:
	return ApiManager.is_logged_in() and not pp.is_empty() and pp.has("left")


static func subscribed(pp := state()) -> bool:
	return bool(pp.get("subscribed", false))


static func unlimited(pp := state()) -> bool:
	return bool(pp.get("unlimited", false))


static func limit(pp := state()) -> int:
	return maxi(0, int(pp.get("limit", 7)))


static func left(pp := state()) -> int:
	return maxi(0, int(pp.get("left", 0)))


## Does a match of this kind ("ranked", "quick") use a free battle?
static func counts(kind: String, pp := state()) -> bool:
	var counted: Variant = pp.get("counted", [RANKED, QUICK])
	return counted is Array and (counted as Array).has(kind)


## Whether a battery belongs beside this kind of play: pass holders always see theirs glowing;
## everyone else when the kind counts and the limit is on.
static func shows_for(kind: String, pp := state()) -> bool:
	if not active(pp):
		return false
	if subscribed(pp):
		return true
	return bool(pp.get("enabled", true)) and counts(kind, pp)


## True when starting a match of this kind would be refused for want of a free battle.
static func out_of_battles(kind: String, pp := state()) -> bool:
	return active(pp) and counts(kind, pp) and not unlimited(pp) and left(pp) <= 0


## Seconds until today's free battles come back (0 when unknown or past).
static func seconds_to_reset(pp := state()) -> int:
	var at := GameSession.parse_time(pp.get("resets_at"))
	if at <= 0.0:
		return 0
	return maxi(0, int(ceilf(at - Time.get_unix_time_from_system())))


## "5h 12m", "12m", "45s".
static func countdown(seconds: int) -> String:
	seconds = maxi(0, seconds)
	var hours := seconds / 3600
	var minutes := (seconds % 3600) / 60
	if hours > 0:
		return "%dh %dm" % [hours, minutes]
	if minutes > 0:
		return "%dm" % minutes
	return "%ds" % seconds


## "5 free battles", "1 free battle" ("5 free online battles" with `online`).
static func battles(count: int, online := false) -> String:
	return "%d free %sbattle%s" % [count, "online " if online else "", "" if count == 1 else "s"]


## Is this API result the server's "out of free battles" refusal?
static func is_daily_limit(res: Dictionary) -> bool:
	var data: Variant = res.get("data")
	return int(res.get("status", 0)) == 402 and data is Dictionary and str((data as Dictionary).get("error", "")) == LIMIT_ERROR


## Before a Ranked or Quick Match starts: false (and the upgrade dialog opens) when the battery is
## empty, true otherwise.
static func gate(ui: UIRoot, kind: String) -> bool:
	if not out_of_battles(kind):
		return true
	UpgradeDialog.open(ui, kind)
	return false


## After a request: when the server refused for want of free battles, take its play pass, open the
## upgrade dialog and return true (the caller stops there).
static func handle(ui: UIRoot, res: Dictionary, kind := QUICK) -> bool:
	if not is_daily_limit(res):
		return false
	if res.data.get("play_pass") is Dictionary:
		ApiManager.apply_play_pass(res.data["play_pass"])
	if ui:
		UpgradeDialog.open(ui, kind)
	return true


## Which store sells the pass on this build.
static func storefront() -> String:
	if OS.has_feature("web"):
		return "web"
	if OS.has_feature("android"):
		return "google_play"
	if OS.has_feature("ios"):
		return "app_store"
	return "steam" if OS.has_feature("pc") else "web"


## The Upgrade button: the store's purchase flow once one is wired, the "coming soon" sheet now.
static func buy(ui: UIRoot) -> void:
	if store_handler.is_valid():
		store_handler.call(str(STORE_PRODUCTS.get(storefront(), "commander_pass")), ui)
		return
	CommanderPassSheet.open(ui)
