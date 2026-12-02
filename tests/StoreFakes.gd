extends RefCounted
## Stand-ins for the Android plugins the port adds later, with the same methods and signals as their
## engine singletons: AdMob (Poing Studios' godot-admob-plugin: "PoingGodotAdMob" and
## "PoingGodotAdMobInterstitialAd", "PoingGodotAdMobAppOpenAd") and Google Play Billing ("GodotGooglePlayBilling"); and for
## GodotSteam ("Steam") in the Steam build. Answers come a frame later, like the real ones. Used by
## MonetizationTest, MonetizationShots and SteamTest:
##     Ads.test_singletons = {Ads.ADMOB: Fakes.FakeAdMob.new(), Ads.INTERSTITIAL: Fakes.FakeInterstitial.new()}
##     Store.test_billing = Fakes.FakeBilling.new()
##     SteamApp.test_steam = Fakes.FakeSteam.new()


## AdMob's two engine singletons (Poing Studios' plugin): same methods and signals.
class FakeAdMob:
	extends RefCounted
	signal on_initialization_complete(status: Dictionary)
	var initialized := 0
	var request_configuration: Dictionary = {}

	func initialize() -> void:
		initialized += 1
		on_initialization_complete.emit.call_deferred({})

	func set_request_configuration(config: Dictionary, _test_device_ids: Array) -> void:
		request_configuration = config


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


## The opening ad's singleton ("PoingGodotAdMobAppOpenAd"): like the interstitial, its own signals.
class FakeAppOpen:
	extends RefCounted
	signal on_app_open_ad_loaded(uid: int)
	signal on_app_open_ad_failed_to_load(uid: int, error: Dictionary)
	signal on_app_open_ad_dismissed_full_screen_content(uid: int)
	signal on_app_open_ad_failed_to_show_full_screen_content(uid: int, error: Dictionary)
	signal on_app_open_ad_showed_full_screen_content(uid: int)
	var next_uid := 0
	var loads: Array = []  # [unit, uid]
	var shows: Array = []
	var destroyed: Array = []
	var fill := true

	func create() -> int:
		next_uid += 1
		return next_uid

	func load(unit: String, _request: Dictionary, _keywords: Array, uid: int) -> void:
		loads.append([unit, uid])
		if fill:
			on_app_open_ad_loaded.emit.call_deferred(uid)
		else:
			on_app_open_ad_failed_to_load.emit.call_deferred(uid, {"code": 3, "message": "No fill."})

	func show(uid: int) -> void:
		shows.append(uid)
		on_app_open_ad_showed_full_screen_content.emit.call_deferred(uid)

	func destroy(uid: int) -> void:
		destroyed.append(uid)

	func close() -> void:
		on_app_open_ad_dismissed_full_screen_content.emit(shows.back())


## Google's consent singletons (the User Messaging Platform, in Poing Studios' plugin):
## "PoingGodotAdMobConsentInformation" and "PoingGodotAdMobUserMessagingPlatform".
class FakeConsentInfo:
	extends RefCounted
	signal on_consent_info_updated_success
	signal on_consent_info_updated_failure(error: Dictionary)
	var status := 1  # NOT_REQUIRED (0 unknown, 2 required, 3 obtained)
	var form_available := false
	var privacy_required := 0  # 2: the player must be able to change their choice.
	var fail := false  # Google can't be reached.
	var updates := 0

	func update(_params: Dictionary) -> void:
		updates += 1
		if fail:
			on_consent_info_updated_failure.emit.call_deferred({"error_code": 2, "message": "Offline."})
		else:
			on_consent_info_updated_success.emit.call_deferred()

	func get_consent_status() -> int:
		return status

	func get_is_consent_form_available() -> bool:
		return form_available

	func get_privacy_options_requirement_status() -> int:
		return privacy_required

	func reset() -> void:
		status = 0


class FakeUmp:
	extends RefCounted
	signal on_consent_form_load_success_listener(uid: int)
	signal on_consent_form_load_failure_listener(error: Dictionary)
	signal on_consent_form_dismissed(uid: int, error: Dictionary)
	signal on_privacy_options_form_dismissed_listener(error: Dictionary)
	var info: FakeConsentInfo
	var shown := 0
	var privacy_shown := 0

	func load_consent_form() -> void:
		on_consent_form_load_success_listener.emit.call_deferred(5)

	func show(uid: int) -> void:
		shown += 1
		info.status = 3  # The player answered: OBTAINED.
		on_consent_form_dismissed.emit.call_deferred(uid, {})

	func show_privacy_options_form() -> void:
		privacy_shown += 1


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

	var initialized := false
	var refuse := false  # Google Play answers BILLING_UNAVAILABLE.

	## Like the real plugin: without initPlugin() there is no billing client and nothing connects.
	func initPlugin() -> void:
		initialized = true

	func startConnection() -> void:
		if not initialized:
			connect_error.emit.call_deferred(3, "initPlugin() was never called")
		elif refuse:
			connect_error.emit.call_deferred(3, "Billing service unavailable on device.")
		else:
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


## GodotSteam's engine singleton ("Steam", 4.11 or newer): same methods and signals. The ticket comes
## a frame later, like Steam's callback; approve() is the player answering in Steam's overlay.
class FakeSteam:
	extends RefCounted
	signal get_ticket_for_web_api(auth_ticket: int, result: int, ticket_size: int, ticket_buffer: PackedByteArray)
	signal microtransaction_auth_response(app_id: int, order_id: int, authorized: bool)
	var init_status := 0  # STEAM_API_INIT_RESULT_OK; 2 is "Steam isn't running".
	var inits: Array = []  # [app_id, embed_callbacks]
	var identities: Array = []
	var cancelled: Array = []
	var next_handle := 0
	var ticket_result := 1  # k_EResultOK
	var deck := false  # Running on a Steam Deck.
	var keyboards: Array = []  # [mode, x, y, width, height] for each on-screen keyboard shown.

	func steamInitEx(app_id: int, embed_callbacks: bool) -> Dictionary:
		inits.append([app_id, embed_callbacks])
		return {"status": init_status, "verbal": "" if init_status == 0 else "Steam is not running."}

	func getPersonaName() -> String:
		return "José Rizal"

	func getAuthTicketForWebApi(identity: String) -> int:
		identities.append(identity)
		next_handle += 1
		var bytes := PackedByteArray([0xDE, 0xAD, 0xBE, 0xEF, next_handle, 0, 0])  # Two bytes past the ticket's size.
		get_ticket_for_web_api.emit.call_deferred(next_handle, ticket_result, 5, bytes)
		return next_handle

	func cancelAuthTicket(handle: int) -> void:
		cancelled.append(handle)

	func isSteamRunningOnSteamDeck() -> bool:
		return deck

	func showFloatingGamepadTextInput(mode: int, x: int, y: int, width: int, height: int) -> bool:
		keyboards.append([mode, x, y, width, height])
		return true

	func approve(order_id: String, authorized := true) -> void:
		microtransaction_auth_response.emit(480, int(order_id), authorized)
