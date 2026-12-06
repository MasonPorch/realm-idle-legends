extends Node
## Optional rewarded ads only. No banners, no interstitials, nothing that interrupts play.
##
## Runtime modes (decided once at startup, see _detect_mode):
##   LIVE      AdMob plugin present, MonetizationConfig.ADS_LIVE = true and real unit IDs set.
##   TEST      AdMob plugin present but not live: Google's official test ad unit (no revenue).
##   SIMULATED Debug builds without the plugin (editor / desktop QA): a short fake "ad".
##             Never available in release builds.
##   OFF       Anything else (e.g. release build without the plugin): ad buttons show
##             "Ads unavailable" and grant nothing.
## Supporter Pack owners skip the ad and receive the reward instantly (same daily caps).
##
## Plugin: Poing Studios "Godot AdMob" v4/v5 (Godot 4.x). The scripts are loaded by path so
## this file compiles and runs when the addon is not installed. Drop-in steps are in
## docs/MONETIZATION_SETUP.md.

const MonetizationConfig = preload("res://scripts/data/MonetizationConfig.gd")

signal reward_result(kind: String, success: bool, message: String)
signal state_changed_ads

enum Mode { OFF, SIMULATED, TEST, LIVE }

const ADMOB_ROOT := "res://addons/admob/gdscript/src/"
const SCRIPT_PATHS := {
	"MobileAds": ADMOB_ROOT + "api/MobileAds.gd",
	"RewardedAdLoader": ADMOB_ROOT + "api/RewardedAdLoader.gd",
	"RewardedAdLoadCallback": ADMOB_ROOT + "api/listeners/RewardedAdLoadCallback.gd",
	"OnUserEarnedRewardListener": ADMOB_ROOT + "api/listeners/OnUserEarnedRewardListener.gd",
	"AdRequest": ADMOB_ROOT + "api/core/AdRequest.gd",
	"UserMessagingPlatform": ADMOB_ROOT + "ump/api/UserMessagingPlatform.gd",
	"ConsentRequestParameters": ADMOB_ROOT + "ump/core/ConsentRequestParameters.gd",
}
const SIM_SECONDS := 1.2
const RETRY_SECONDS := 30.0

var mode: int = Mode.OFF
var force_mode: int = -1               # tests only
var release_override: int = -1         # tests: 1 = behave like a release build, 0 = debug
var busy: bool = false
var _scripts: Dictionary = {}
var _ad: Variant = null                # loaded RewardedAd instance
var _loading: bool = false
var _pending_kind: String = ""
var _earned: bool = false
var _retry_t: float = -1.0
var _initialized: bool = false

func _ready() -> void:
	mode = _detect_mode()
	set_process(false)
	if mode == Mode.LIVE or mode == Mode.TEST:
		_start_plugin()

static func plugin_present() -> bool:
	return Engine.has_singleton("PoingGodotAdMob") and Engine.has_singleton("PoingGodotAdMobRewardedAd") \
		and ResourceLoader.exists(SCRIPT_PATHS["MobileAds"])

func _detect_mode() -> int:
	if force_mode >= 0:
		return force_mode
	if plugin_present():
		if MonetizationConfig.ADS_LIVE and MonetizationConfig.ADMOB_REWARDED_LIVE != "":
			return Mode.LIVE
		return Mode.TEST
	if not is_release():
		return Mode.SIMULATED
	return Mode.OFF

func is_release() -> bool:
	if release_override >= 0:
		return release_override == 1
	return not OS.is_debug_build()

func set_mode_for_tests(m: int) -> void:
	force_mode = m
	mode = m
	busy = false

# ------------------------------------------------------------------ public API
## Can the player get this reward right now (by ad or by Supporter perk)?
func can_offer(kind: String) -> bool:
	if GameState.ad_uses_left(kind) <= 0:
		return false
	if kind == "boost" and not GameState.boost_can_add():
		return false
	return GameState.is_supporter() or mode != Mode.OFF

## Whether ad-reward buttons should be on screen at all (hidden when no ad plugin is present).
func ads_visible() -> bool:
	return GameState.is_supporter() or mode != Mode.OFF

func button_label(kind: String, base: String) -> String:
	if GameState.is_supporter():
		return base + " (Supporter: instant)"
	if mode == Mode.OFF:
		return "Ads unavailable"
	return "Ad: " + base

func request_reward(kind: String) -> void:
	if busy:
		return
	if GameState.ad_uses_left(kind) <= 0:
		reward_result.emit(kind, false, "Daily limit reached. Come back tomorrow!")
		return
	if GameState.is_supporter():
		_grant(kind)
		return
	match mode:
		Mode.OFF:
			reward_result.emit(kind, false, "Ads are not available on this device.")
		Mode.SIMULATED:
			if not OS.is_debug_build() and force_mode < 0:
				reward_result.emit(kind, false, "Ads are not available on this device.")
				return
			busy = true
			get_tree().create_timer(SIM_SECONDS).timeout.connect(func() -> void:
				busy = false
				_grant(kind))
		_:
			_show_admob(kind)

func _grant(kind: String) -> void:
	var ok: bool = GameState.grant_ad_reward(kind)
	if ok:
		var an: Node = get_node_or_null("/root/Analytics")
		if an != null:
			an.count("ad_reward_" + kind)
	reward_result.emit(kind, ok, "" if ok else "Reward not available right now.")

# ------------------------------------------------------------------ AdMob (Poing plugin)
func _script(key: String) -> Variant:
	if not _scripts.has(key):
		_scripts[key] = load(SCRIPT_PATHS[key]) if ResourceLoader.exists(SCRIPT_PATHS[key]) else null
	return _scripts[key]

func _start_plugin() -> void:
	# Consent first (Google UMP). If UMP isn't available we still initialise; AdMob then
	# serves non-personalised ads in regions where consent is required.
	var ump: Variant = _script("UserMessagingPlatform")
	var params_script: Variant = _script("ConsentRequestParameters")
	if ump != null and params_script != null and Engine.has_singleton("PoingGodotAdMobUserMessagingPlatform"):
		var params: Variant = params_script.new()
		ump.consent_information.update(params, _on_consent_updated, func(_err: Variant) -> void: _init_ads())
	else:
		_init_ads()

func _on_consent_updated() -> void:
	var ump: Variant = _script("UserMessagingPlatform")
	if ump.consent_information.get_is_consent_form_available() and int(ump.consent_information.get_consent_status()) == 2:   # ConsentStatus.REQUIRED
		ump.load_consent_form(func(form: Variant) -> void:
			form.show(func(_e: Variant) -> void: _init_ads()),
			func(_e: Variant) -> void: _init_ads())
	else:
		_init_ads()

## Settings > Privacy: re-open the consent form where the regulation requires it.
func privacy_options_available() -> bool:
	var ump: Variant = _script("UserMessagingPlatform") if (mode == Mode.LIVE or mode == Mode.TEST) else null
	return ump != null and Engine.has_singleton("PoingGodotAdMobUserMessagingPlatform") \
		and int(ump.consent_information.get_privacy_options_requirement_status()) == 2   # PrivacyOptionsRequirementStatus.REQUIRED (UNKNOWN=0, NOT_REQUIRED=1)

func show_privacy_options() -> void:
	if privacy_options_available():
		_script("UserMessagingPlatform").show_privacy_options_form()

func _init_ads() -> void:
	if _initialized:
		return
	_initialized = true
	var mobile_ads: Variant = _script("MobileAds")
	if mobile_ads == null:
		mode = Mode.OFF
		state_changed_ads.emit()
		return
	mobile_ads.initialize()
	_load_ad()

func _load_ad() -> void:
	if _loading or _ad != null:
		return
	var loader_s: Variant = _script("RewardedAdLoader")
	var cb_s: Variant = _script("RewardedAdLoadCallback")
	var req_s: Variant = _script("AdRequest")
	if loader_s == null or cb_s == null or req_s == null:
		return
	_loading = true
	var cb: Variant = cb_s.new()
	cb.on_ad_loaded = func(ad: Variant) -> void:
		_loading = false
		_ad = ad
		state_changed_ads.emit()
	cb.on_ad_failed_to_load = func(_err: Variant) -> void:
		_loading = false
		_retry_t = RETRY_SECONDS
		set_process(true)
	loader_s.new().load(MonetizationConfig.rewarded_unit_id(), req_s.new(), cb)

func _process(delta: float) -> void:
	if _retry_t > 0.0:
		_retry_t -= delta
		if _retry_t <= 0.0:
			set_process(false)
			_load_ad()

func _show_admob(kind: String) -> void:
	if _ad == null:
		_load_ad()
		reward_result.emit(kind, false, "No ad ready yet. Try again in a moment.")
		return
	busy = true
	_pending_kind = kind
	_earned = false
	var ad: Variant = _ad
	_ad = null
	ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = func() -> void:
		# The earned-reward callback can arrive just after dismissal; give it a moment.
		get_tree().create_timer(0.3).timeout.connect(_on_ad_closed.bind(ad))
	ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = func(_e: Variant) -> void:
		_earned = false
		_on_ad_closed(ad)
	var listener: Variant = _script("OnUserEarnedRewardListener").new()
	listener.on_user_earned_reward = func(_item: Variant) -> void:
		_earned = true
	ad.show(listener)

func _on_ad_closed(ad: Variant) -> void:
	busy = false
	ad.destroy()
	var kind: String = _pending_kind
	_pending_kind = ""
	if _earned:
		_grant(kind)
	else:
		reward_result.emit(kind, false, "Ad closed early. No reward this time.")
	_earned = false
	_load_ad()
