extends RefCounted
## Stand-ins for the Android plugins the port adds later, with the same methods and signals as their
## engine singletons: AdMob (Poing Studios' godot-admob-plugin: "PoingGodotAdMob" and
## "PoingGodotAdMobInterstitialAd") and Google Play Billing ("GodotGooglePlayBilling"). Answers come
## a frame later, like the real ones. Used by MonetizationTest and MonetizationShots:
##     Ads.test_singletons = {Ads.ADMOB: Fakes.FakeAdMob.new(), Ads.INTERSTITIAL: Fakes.FakeInterstitial.new()}
##     Store.test_billing = Fakes.FakeBilling.new()


## AdMob's two engine singletons (Poing Studios' plugin): same methods and signals.
class FakeAdMob:
	extends RefCounted
	signal on_initialization_complete(status: Dictionary)
	var initialized := 0

	func initialize() -> void:
		initialized += 1


class FakeInterstitial:
	extends RefCounted
	signal on_interstitial_ad_loaded(uid: int)
	signal on_interstitial_ad_failed_to_load(uid: int, error: Dictionary)
	signal on_interstitial_ad_dismissed_full_screen_content(uid: int)
	signal on_interstitial_ad_failed_to_show_full_screen_content(uid: int, error: Dictionary)
	signal on_interstitial_ad_showed_full_screen_content(uid: int)
	var next_uid := 0
	var loads: Array = []  # [unit, uid]
	var shows: Array = []
	var destroyed: Array = []
	var fill := true  # Whether loading finds an ad.

	func create() -> int:
		next_uid += 1
		return next_uid

	func load(unit: String, _request: Dictionary, _keywords: Array, uid: int) -> void:
		loads.append([unit, uid])
		if fill:
			on_interstitial_ad_loaded.emit.call_deferred(uid)
		else:
			on_interstitial_ad_failed_to_load.emit.call_deferred(uid, {"code": 3, "message": "No fill."})

	func show(uid: int) -> void:
		shows.append(uid)
		on_interstitial_ad_showed_full_screen_content.emit.call_deferred(uid)

	func destroy(uid: int) -> void:
		destroyed.append(uid)

	func close() -> void:
		on_interstitial_ad_dismissed_full_screen_content.emit(shows.back())


## Google Play Billing's engine singleton (GodotGooglePlayBilling): same methods and signals.
class FakeBilling:
	extends RefCounted
	signal connected
	signal disconnected
	signal connect_error(code: int, message: String)
	signal query_product_details_response(response: Dictionary)
	signal query_purchases_response(response: Dictionary)
	signal on_purchase_updated(response: Dictionary)
	signal consume_purchase_response(response: Dictionary)
	signal acknowledge_purchase_response(response: Dictionary)
	var account_id := ""
	var profile_id := ""
	var launched: Array = []
	var consumed: Array = []
	var acknowledged: Array = []
	var outcome := "buy"  # buy, cancel or pending
	var held: Array = []  # What queryPurchases finds.
	var token_count := 0

	func initPlugin() -> void:
		pass

	func startConnection() -> void:
		connected.emit.call_deferred()

	func queryProductDetails(products: PackedStringArray, _type: String) -> void:
		var details: Array = []
		for id: String in products:
			var cents: int = 100 if id == "remove_ads" else int(id.trim_prefix("item_tier_")) * 100
			details.append({"product_id": id, "one_time_purchase_offer_details_list": [{"formatted_price": "₱%d.00" % (cents * 56 / 100), "price_currency_code": "PHP"}]})
		query_product_details_response.emit.call_deferred({"response_code": 0, "debug_message": "", "product_details": details})

	func setObfuscatedAccountId(id: String) -> void:
		account_id = id

	func setObfuscatedProfileId(id: String) -> void:
		profile_id = id

	func purchase(product: String, _option: String, _offer: String, _personalized: bool) -> Dictionary:
		launched.append(product)
		token_count += 1
		var update := {"response_code": 1, "debug_message": "", "purchases": []}
		if outcome != "cancel":
			update = {"response_code": 0, "debug_message": "", "purchases": [{"product_ids": PackedStringArray([product]),
				"purchase_state": 2 if outcome == "pending" else 1, "purchase_token": "tok-%d" % token_count, "is_acknowledged": false}]}
		on_purchase_updated.emit.call_deferred(update)
		return {"response_code": 0, "debug_message": ""}

	func consumePurchase(token: String) -> void:
		consumed.append(token)

	func acknowledgePurchase(token: String) -> void:
		acknowledged.append(token)

	func queryPurchases(_type: String, _subs: bool) -> void:
		query_purchases_response.emit.call_deferred({"response_code": 0, "debug_message": "", "purchases": held})
