extends Node
## Google Play Billing (GodotGooglePlayBilling v3.x, vendored in addons/GodotGooglePlayBilling).
##
## Rules this file enforces:
##  - Prices shown are ONLY the localized prices returned by Google Play. No hard-coded prices.
##  - Paid items are granted only for PURCHASED (not pending) purchases whose signature
##    verifies against the Play licensing key (MonetizationConfig.PLAY_LICENSE_PUBLIC_KEY_B64).
##  - Release builds without that key, or without the plugin, show the store as unavailable
##    and can never grant anything.
##  - Grants are idempotent (GameState.grant_purchase remembers tokens + entitlements).
##  - Consumables are consumed after granting; non-consumables are acknowledged, and restored
##    from query_purchases on reinstall / new device.
##  - A store SIMULATOR exists only in debug builds without the plugin (editor / desktop QA).

const MonetizationConfig = preload("res://scripts/data/MonetizationConfig.gd")
const BILLING_SCRIPT := "res://addons/GodotGooglePlayBilling/BillingClient.gd"
const SINGLETON := "GodotGooglePlayBilling"
const IOS_SINGLETON := "InAppStore"
const IOS_SWIFT_SINGLETON := "StoreKitBridge"

signal store_changed
signal purchase_result(product_id: String, success: bool, message: String)

enum Mode { UNAVAILABLE, SIMULATED, PLAY, IOS }
const RC_OK := 0
const RC_USER_CANCELED := 1
const RC_ITEM_ALREADY_OWNED := 7
const STATE_PURCHASED := 1
const STATE_PENDING := 2

var mode: int = Mode.UNAVAILABLE
var connected: bool = false
var prices: Dictionary = {}        # product_id -> formatted localized price
var status_text: String = ""
var release_override: int = -1     # tests: 1 = behave like a release build, 0 = debug
var key_override: String = ""      # tests: licensing key to verify against
var _billing: Node = null
var _ios_store: Object = null
var _pending_ids: Dictionary = {}

func _ready() -> void:
	mode = _detect_mode()
	match mode:
		Mode.IOS:
			_start_ios_store()
		Mode.PLAY:
			_start_billing()
			set_process(false)
		Mode.SIMULATED:
			status_text = "Test store (debug build only)"
			for pid in MonetizationConfig.SHOP_ORDER:
				prices[pid] = str(MonetizationConfig.PRODUCTS[pid].suggested_price) + " (test)"
			set_process(false)
		_:
			status_text = _unavailable_reason()
			set_process(false)

func _process(_delta: float) -> void:
	if mode == Mode.IOS and _ios_store != null and _ios_store.has_method("get_pending_event_count"):
		while int(_ios_store.call("get_pending_event_count")) > 0:
			var ev: Variant = _ios_store.call("pop_pending_event")
			if ev is Dictionary:
				handle_ios_event(ev)

func is_release() -> bool:
	if release_override >= 0:
		return release_override == 1
	return not OS.is_debug_build()

func _license_key() -> String:
	return key_override if key_override != "" else MonetizationConfig.PLAY_LICENSE_PUBLIC_KEY_B64

static func ios_plugin_present() -> bool:
	return Engine.has_singleton(IOS_SWIFT_SINGLETON) or Engine.has_singleton(IOS_SINGLETON)

static func plugin_present() -> bool:
	return Engine.has_singleton(SINGLETON) and ResourceLoader.exists(BILLING_SCRIPT)

func _detect_mode() -> int:
	if ios_plugin_present():
		return Mode.IOS
	if plugin_present():
		if is_release() and _license_key() == "":
			return Mode.UNAVAILABLE
		return Mode.PLAY
	if not is_release():
		return Mode.SIMULATED
	return Mode.UNAVAILABLE

func _unavailable_reason() -> String:
	if not plugin_present():
		return "Store unavailable on this device."
	return "Store is not configured yet."

func set_mode_for_tests(m: int, release: int = -1) -> void:
	release_override = release
	mode = m
	if m == Mode.SIMULATED:
		for pid in MonetizationConfig.SHOP_ORDER:
			prices[pid] = str(MonetizationConfig.PRODUCTS[pid].suggested_price) + " (test)"

## True when a product can be bought right now (price known, not owned).
func can_buy(pid: String) -> bool:
	if mode == Mode.UNAVAILABLE or not prices.has(pid):
		return false
	if (mode == Mode.PLAY or mode == Mode.IOS) and not connected:
		return false
	if not MonetizationConfig.is_consumable(pid) and GameState.owns_product(pid):
		return false
	return not _pending_ids.has(pid)

func price_label(pid: String) -> String:
	if not MonetizationConfig.is_consumable(pid) and GameState.owns_product(pid):
		return "Owned"
	if _pending_ids.has(pid):
		return "Pending…"
	if mode == Mode.UNAVAILABLE:
		return "Unavailable"
	return str(prices.get(pid, "Loading…"))

func store_available() -> bool:
	return mode != Mode.UNAVAILABLE

# ------------------------------------------------------------------ purchase entry point
func purchase(pid: String) -> void:
	if not MonetizationConfig.PRODUCTS.has(pid):
		return
	if not can_buy(pid):
		purchase_result.emit(pid, false, price_label(pid) if price_label(pid) == "Owned" else "Store unavailable right now.")
		return
	_count("iap_start_" + pid)
	if mode == Mode.SIMULATED:
		if is_release():
			purchase_result.emit(pid, false, "Store unavailable.")
			return
		# Debug only: behave like an instantly approved, verified purchase.
		var token: String = "sim-%s-%d" % [pid, Time.get_ticks_usec()]
		_deliver(pid, token)
		return
	if mode == Mode.IOS and _ios_store != null:
		_pending_ids[pid] = true
		var r_ios: Variant = _ios_store.call("purchase", {"product_id": pid})
		if r_ios is int and int(r_ios) != OK:
			_pending_ids.erase(pid)
			purchase_result.emit(pid, false, "App Store purchase could not start.")
		return
	var r: Variant = _billing.call("purchase", pid)
	if r is Dictionary and int(r.get("response_code", RC_OK)) != RC_OK:
		purchase_result.emit(pid, false, "Purchase could not start (code %d)." % int(r.get("response_code", -1)))

func restore_purchases() -> void:
	if mode == Mode.IOS and connected and _ios_store != null:
		_ios_store.call("restore_purchases")
		status_text = "Restoring App Store purchases…"
		store_changed.emit()
	elif mode == Mode.PLAY and connected:
		_billing.call("query_purchases", 0)
		status_text = "Checking your purchases…"
		store_changed.emit()
	elif mode == Mode.SIMULATED:
		purchase_result.emit("", true, "Test store: nothing to restore.")
	else:
		purchase_result.emit("", false, status_text)

# ------------------------------------------------------------------ Apple StoreKit (InAppStore / Swift StoreKitBridge)
func _start_ios_store() -> void:
	if Engine.has_singleton(IOS_SWIFT_SINGLETON):
		_ios_store = Engine.get_singleton(IOS_SWIFT_SINGLETON)
	elif Engine.has_singleton(IOS_SINGLETON):
		_ios_store = Engine.get_singleton(IOS_SINGLETON)
	if _ios_store == null:
		mode = Mode.UNAVAILABLE
		status_text = _unavailable_reason()
		set_process(false)
		return
	if _ios_store.has_method("set_auto_finish_transaction"):
		_ios_store.call("set_auto_finish_transaction", false)
	connected = true
	status_text = "Connecting to App Store…"
	set_process(true)
	if _ios_store.has_method("request_product_info"):
		_ios_store.call("request_product_info", {"product_ids": MonetizationConfig.product_ids()})
	store_changed.emit()

func handle_ios_event(ev: Dictionary) -> bool:
	var ev_type: String = str(ev.get("type", ""))
	var res: String = str(ev.get("result", ""))
	if ev_type == "product_info":
		if res == "ok":
			var ids: Variant = ev.get("ids", [])
			var loc_prices: Variant = ev.get("localized_prices", [])
			if (ids is Array or ids is PackedStringArray) and (loc_prices is Array or loc_prices is PackedStringArray):
				var n: int = mini(ids.size(), loc_prices.size())
				for i in range(n):
					var pid: String = str(ids[i])
					var pr: String = str(loc_prices[i])
					if MonetizationConfig.PRODUCTS.has(pid) and pr != "":
						prices[pid] = pr
			status_text = ""
			store_changed.emit()
			return true
		status_text = "Could not load App Store prices."
		store_changed.emit()
		return false
	if ev_type == "purchase" or ev_type == "restore":
		var pid: String = str(ev.get("product_id", ""))
		_pending_ids.erase(pid)
		if res == "ok" or res == "restored":
			if not MonetizationConfig.PRODUCTS.has(pid):
				return false
			var tx_id: String = str(ev.get("transaction_id", "ios_%s_%d" % [pid, Time.get_ticks_usec()]))
			var delivered: bool = _deliver(pid, tx_id) or GameState.processed_tokens.has(tx_id) or GameState.owns_product(pid)
			if _ios_store != null and _ios_store.has_method("finish_transaction"):
				_ios_store.call("finish_transaction", pid)
			if status_text.begins_with("Restoring"):
				status_text = ""
			store_changed.emit()
			return delivered
		elif res == "pending":
			if pid != "":
				_pending_ids[pid] = true
			purchase_result.emit(pid, false, "Payment pending approval. Your item arrives as soon as it completes.")
			return false
		else:
			if status_text.begins_with("Restoring"):
				status_text = ""
			if res != "completed":
				purchase_result.emit(pid, false, "App Store purchase cancelled or failed.")
			return false
	return false

# ------------------------------------------------------------------ Play billing
func _start_billing() -> void:
	var script: Script = load(BILLING_SCRIPT)
	if script == null:
		mode = Mode.UNAVAILABLE
		status_text = _unavailable_reason()
		return
	_billing = script.new()
	_billing.name = "BillingClient"
	add_child(_billing)
	_billing.connect("connected", _on_connected)
	_billing.connect("disconnected", _on_disconnected)
	_billing.connect("connect_error", _on_connect_error)
	_billing.connect("query_product_details_response", _on_product_details)
	_billing.connect("query_purchases_response", _on_purchases_response)
	_billing.connect("on_purchase_updated", _on_purchases_response)
	_billing.connect("consume_purchase_response", func(_r: Dictionary) -> void: pass)
	_billing.connect("acknowledge_purchase_response", func(_r: Dictionary) -> void: pass)
	status_text = "Connecting to Google Play…"
	_billing.call("start_connection")

func _on_connected() -> void:
	connected = true
	status_text = ""
	_billing.call("query_product_details", MonetizationConfig.product_ids(), 0)
	_billing.call("query_purchases", 0)
	store_changed.emit()

func _on_disconnected() -> void:
	connected = false
	status_text = "Reconnecting to Google Play…"
	store_changed.emit()
	get_tree().create_timer(10.0).timeout.connect(func() -> void:
		if not connected and _billing != null:
			_billing.call("start_connection"))

func _on_connect_error(code: int, _msg: String) -> void:
	connected = false
	status_text = "Google Play is unavailable (code %d)." % code
	_count("error_billing_connect")
	store_changed.emit()

func _on_product_details(resp: Dictionary) -> void:
	if int(resp.get("response_code", -1)) != RC_OK:
		status_text = "Could not load prices."
		store_changed.emit()
		return
	for pd in resp.get("product_details", []):
		if not (pd is Dictionary):
			continue
		var pid: String = str(pd.get("product_id", ""))
		var offers: Variant = pd.get("one_time_purchase_offer_details_list", [])
		var price: String = ""
		if offers is Array and not offers.is_empty() and offers[0] is Dictionary:
			price = str(offers[0].get("formatted_price", ""))
		elif pd.get("one_time_purchase_offer_details") is Dictionary:
			price = str(pd.one_time_purchase_offer_details.get("formatted_price", ""))
		if MonetizationConfig.PRODUCTS.has(pid) and price != "":
			prices[pid] = price
	store_changed.emit()

func _on_purchases_response(resp: Dictionary) -> void:
	var code: int = int(resp.get("response_code", -1))
	if code == RC_USER_CANCELED:
		purchase_result.emit("", false, "Purchase cancelled.")
		return
	if code == RC_ITEM_ALREADY_OWNED:
		restore_purchases()
		return
	if code != RC_OK:
		purchase_result.emit("", false, "Purchase failed (code %d)." % code)
		return
	if status_text.begins_with("Checking"):
		status_text = ""
	for p in resp.get("purchases", []):
		if p is Dictionary:
			handle_purchase(p)
	store_changed.emit()

## Public for tests. Returns true when the purchase was (or already had been) delivered.
func handle_purchase(p: Dictionary) -> bool:
	var token: String = str(p.get("purchase_token", ""))
	var ids: Array = []
	var raw_ids: Variant = p.get("product_ids", [])
	if raw_ids is Array or raw_ids is PackedStringArray:
		for x in raw_ids:
			ids.append(str(x))
	if token == "" or ids.is_empty():
		return false
	var state: int = int(p.get("purchase_state", 0))
	if state == STATE_PENDING:
		for pid in ids:
			_pending_ids[pid] = true
		purchase_result.emit(str(ids[0]), false, "Payment pending. Your item arrives as soon as it completes.")
		return false
	if state != STATE_PURCHASED:
		return false
	if not purchase_verified(str(p.get("original_json", "")), str(p.get("signature", ""))):
		# Never grant. Left unacknowledged, Google refunds it automatically after 3 days.
		_count("error_iap_unverified")
		purchase_result.emit(str(ids[0]), false, "Purchase could not be verified.")
		return false
	# The signed JSON must describe this exact purchase.
	var signed: Variant = JSON.parse_string(str(p.get("original_json", "")))
	if signed is Dictionary and signed.has("purchaseToken") and str(signed.purchaseToken) != token:
		_count("error_iap_mismatch")
		return false
	var delivered: bool = false
	for pid in ids:
		_pending_ids.erase(pid)
		if not MonetizationConfig.PRODUCTS.has(pid):
			continue
		delivered = _deliver(pid, token) or GameState.processed_tokens.has(token) or GameState.owns_product(pid)
		if mode == Mode.PLAY and _billing != null:
			if MonetizationConfig.is_consumable(pid):
				_billing.call("consume_purchase", token)
			elif not bool(p.get("is_acknowledged", false)):
				_billing.call("acknowledge_purchase", token)
	return delivered

func _deliver(pid: String, token: String) -> bool:
	var ok: bool = GameState.grant_purchase(pid, token)
	if ok:
		_count("iap_done_" + pid)
		purchase_result.emit(pid, true, "%s delivered. Thank you!" % str(MonetizationConfig.PRODUCTS[pid].title))
	store_changed.emit()
	return ok

# ------------------------------------------------------------------ verification
func purchase_verified(original_json: String, signature_b64: String) -> bool:
	var key_b64: String = _license_key()
	if key_b64 == "":
		# No key: only debug builds may proceed (license-tester purchases during development).
		return not is_release()
	return verify_signature(original_json, signature_b64, key_b64)

static func verify_signature(original_json: String, signature_b64: String, key_b64: String) -> bool:
	## Google Play signs INAPP_PURCHASE_DATA with SHA1withRSA using the app's licensing key.
	if original_json == "" or signature_b64 == "" or key_b64 == "":
		return false
	var key := CryptoKey.new()
	if key.load_from_string(pem_from_base64(key_b64), true) != OK:
		return false
	var sig: PackedByteArray = Marshalls.base64_to_raw(signature_b64)
	if sig.is_empty():
		return false
	var crypto := Crypto.new()
	return crypto.verify(HashingContext.HASH_SHA1, original_json.sha1_buffer(), sig, key)

static func pem_from_base64(key_b64: String) -> String:
	var clean: String = key_b64.strip_edges().replace("\n", "").replace(" ", "")
	var lines: PackedStringArray = []
	var i: int = 0
	while i < clean.length():
		lines.append(clean.substr(i, 64))
		i += 64
	return "-----BEGIN PUBLIC KEY-----\n" + "\n".join(lines) + "\n-----END PUBLIC KEY-----\n"

func _count(key: String) -> void:
	var an: Node = get_node_or_null("/root/Analytics")
	if an != null:
		an.count(key)
