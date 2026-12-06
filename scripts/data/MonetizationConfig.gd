extends RefCounted
## SINGLE SOURCE OF TRUTH for store products and ad units.
## Mirror these product IDs exactly in Play Console > Monetize > Products > In-app products.
## See docs/MONETIZATION_SETUP.md for the Play Console checklist.

## Keep false until real AdMob IDs are set below AND the AdMob plugin is installed.
## While false, release builds never show ads (rewarded buttons show "unavailable" and
## Supporter Pack owners still get the rewards instantly).
const ADS_LIVE := false

## Google's official TEST IDs (safe to ship in test builds, never earn revenue).
const ADMOB_APP_ID_TEST := "ca-app-pub-3940256099942544~3347511713"
const ADMOB_REWARDED_TEST := "ca-app-pub-3940256099942544/5224354917"
## Replace with real IDs from AdMob (Apps > Realm Idle Legends > Ad units) before ADS_LIVE=true.
const ADMOB_APP_ID_LIVE := ""
const ADMOB_REWARDED_LIVE := ""

## Base64 RSA public key from Play Console > Monetize setup > Licensing.
## Used to verify purchase signatures on-device. Release builds refuse to grant any paid
## item while this is empty (the purchase stays unacknowledged and Google refunds it).
const PLAY_LICENSE_PUBLIC_KEY_B64 := ""

const PRODUCT_SUPPORTER := "supporter_pack"
const PRODUCT_STARTER := "starter_pack"
const PRODUCT_GEMS_S := "gems_small"
const PRODUCT_GEMS_M := "gems_medium"
const PRODUCT_GEMS_L := "gems_large"

## kind: "non_consumable" (acknowledge, restorable) or "consumable" (consume after grant).
## suggested_price is ONLY documentation for the Play Console; the UI always shows the
## localized price returned by Google Play.
const PRODUCTS := {
	"supporter_pack": {"kind": "non_consumable", "title": "Supporter Pack", "suggested_price": "USD 4.99",
		"desc": "Skip every optional ad (rewards granted instantly), 500 gems, the Gilded arena frame and a supporter badge. Thank you!",
		"grant": {"gems": 500, "entitlement": "supporter", "cosmetics": ["frame_gilded", "tint_gold"]}},
	"starter_pack": {"kind": "non_consumable", "title": "Starter Pack", "suggested_price": "USD 1.99",
		"desc": "One-time bundle: 300 gems, 5 dungeon tickets, 150 Essence and a guaranteed Epic item.",
		"grant": {"gems": 300, "tickets": 5, "essence": 150, "item_rarity": "epic"}},
	"gems_small": {"kind": "consumable", "title": "Pouch of Gems", "suggested_price": "USD 0.99",
		"desc": "250 gems.", "grant": {"gems": 250}},
	"gems_medium": {"kind": "consumable", "title": "Chest of Gems", "suggested_price": "USD 4.99",
		"desc": "1,400 gems (12% bonus).", "grant": {"gems": 1400}},
	"gems_large": {"kind": "consumable", "title": "Hoard of Gems", "suggested_price": "USD 9.99",
		"desc": "3,000 gems (20% bonus).", "grant": {"gems": 3000}},
}

const SHOP_ORDER := ["supporter_pack", "starter_pack", "gems_small", "gems_medium", "gems_large"]

static func product_ids() -> PackedStringArray:
	return PackedStringArray(PRODUCTS.keys())

static func is_consumable(pid: String) -> bool:
	return str(PRODUCTS.get(pid, {}).get("kind", "")) == "consumable"

static func rewarded_unit_id() -> String:
	if ADS_LIVE and ADMOB_REWARDED_LIVE != "":
		return ADMOB_REWARDED_LIVE
	return ADMOB_REWARDED_TEST
