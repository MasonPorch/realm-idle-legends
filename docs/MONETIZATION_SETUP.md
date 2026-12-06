# Monetization setup

**Design:** fair, optional and non-interrupting.
- Rewarded ads are opt-in only. There are no interstitials and no banners.
- There is a one-time Supporter Pack and a one-time Starter Pack.
- There are three gem packs.
- Nothing sold is raw power: no marks, DPS or gold multipliers, and no Skill Points.
- The economy impact is quantified in `docs/ECONOMY.md` section 4.

**Everything is configured in one file:** `scripts/data/MonetizationConfig.gd`.

## 1. Current state (as shipped in this repo)
| Piece | State |
|---|---|
| `ADS_LIVE` | `false`. Release builds show rewarded buttons as unavailable. Supporter owners still get rewards instantly. |
| Ad unit IDs | Google test IDs only (`ca-app-pub-3940256099942544/5224354917`). The live IDs are empty. |
| AdMob plugin | **Not vendored.** It must be installed from the Godot Asset Store (instructions below). The code detects it at runtime via `Engine.has_singleton("PoingGodotAdMob")` and loads its scripts by path, so the project builds and runs without it. |
| Billing plugin | **Vendored:** `addons/GodotGooglePlayBilling/` v3.3.0 (MIT), enabled in `project.godot`. Its AAR is injected only into Gradle builds, i.e. the "Android Store (AAB)" preset. |
| Licensing key | `PLAY_LICENSE_PUBLIC_KEY_B64 = ""`. While it is empty, release builds show the store as "not available" and grant nothing. |
| Debug builds | Editor and debug exports use a clearly labelled "Test store (debug build only)" simulator and simulated ads (`OS.is_debug_build()`). Release builds never do. |

## 2. Products: create these in Play Console
Create them under **Monetize > Products > In-app products**. The IDs must match exactly.

| Product ID | Type in Play | Suggested price | Grants |
|---|---|---|---|
| `supporter_pack` | One-time, non-consumable (the game acknowledges it) | USD 4.99 | Supporter entitlement (rewarded-ad rewards without watching), 500 gems, Gilded frame and Gilded tint cosmetics |
| `starter_pack` | One-time, non-consumable | USD 1.99 | 300 gems, 5 tickets, 150 Essence, 1 Epic item |
| `gems_small` | Consumable (the game consumes it after granting) | USD 0.99 | 250 gems |
| `gems_medium` | Consumable | USD 4.99 | 1,400 gems |
| `gems_large` | Consumable | USD 9.99 | 3,000 gems |

- The UI always shows Google's localized `formatted_price`. The suggested prices above are only for the console.
- Titles and descriptions for the listing are in `MonetizationConfig.PRODUCTS` (`title`, `desc`).
- Restore: non-consumables are restored automatically at startup and via the Shop or Settings **Restore purchases** button (`query_purchases`).

## 3. Enable real purchases
1. **Licensing key.** Copy the Base64 RSA public key from Play Console > (app) > **Monetize setup > Licensing** into `PLAY_LICENSE_PUBLIC_KEY_B64`. Every purchase signature is verified on-device (SHA1withRSA) against this key before anything is granted.
2. **Android build template.** In Godot, use **Project > Install Android Build Template** once per checkout (it creates `android/build/`, with `android/.build_version` = `4.5.1.stable`).
3. **Export with the "Android Store (AAB)" preset.** It uses `gradle_build/use_gradle_build=true` and `export_format=1` (AAB), so the billing AAR is included. The original "Android" preset (APK, no Gradle) still works for quick sideload tests, but it has no billing, so the store shows "not available" there.
4. **Upload to a testing track** (internal or closed) and add license testers (Play Console > Settings > License testing). Then buy each product with a tester account and check that:
   - Gems arrive exactly once.
   - Killing the app mid-purchase and relaunching still delivers the item: purchases are re-queried on connect.
   - The Supporter Pack survives reinstall via Restore.
   - Pending payments (the "slow test card") are not granted until they complete.

Security notes:
- Purchase tokens are remembered in the save (bounded list) so replays never double-grant.
- The signed JSON must contain the same token.
- Consumables are consumed only after the grant; non-consumables are acknowledged. If the app dies in between, the unconsumed purchase is re-delivered and the token check prevents a duplicate.
- Server-side verification would be stronger against rooted-device tampering. There is no backend, so on-device signature verification is the practical ceiling. Revenue at risk is small because nothing sold grants competitive power.

## 4. Enable rewarded ads (optional)
1. **AdMob:** create the app and one **Rewarded** ad unit (AdMob > Apps > Add app > Ad units > Rewarded).
2. **Install the plugin:** in Godot, open **AssetLib** or the Asset Store, search "AdMob" by **Poing Studios** (v5.x, requires Godot 4.5+), install it, and enable it in **Project Settings > Plugins**. Then use **Project > Tools > AdMob Manager > Android > Download & Install** to fetch the native Android library into `res://addons/admob/android/bin/`.
3. **Set the App ID:** in **Project Settings > General > AdMob > General > Android**, check **Enabled** and paste the AdMob **App ID** (the value with `~`) into **App Id**. That is `admob/general/android/app_id`, and the plugin writes it into the AndroidManifest.
4. **Fill in `MonetizationConfig.gd`:**
   - Set `ADMOB_APP_ID_LIVE` (App ID, `~`).
   - Set `ADMOB_REWARDED_LIVE` (ad unit ID, `/`).
   - Set `ADS_LIVE := true`.
5. **Consent:** in AdMob > Privacy & messaging, create a **GDPR** message (and a US state message if needed). The game runs the UMP consent flow before initializing ads and shows **Settings > Ad privacy choices** where required.
6. **Export** with the "Android Store (AAB)" preset (Gradle is required by the plugin).
7. **Test:** before setting `ADS_LIVE=true`, test on a device with the plugin installed. With `ADS_LIVE=false` and the plugin present, release builds use Google's test unit (TEST mode), so real ads are never clicked during testing.

Ad placements, all opt-in with daily caps (`resources/balance.json` > `ads`):
- **Gold boost:** 2x kill gold for 30 minutes, stacking to 2 h, 6 per day.
- **Double offline gold:** only when you were away for at least 5 minutes, once per return.
- **Gems:** 15 gems, 3 per day.
- **Supporter Pack owners:** the same rewards instantly, without an ad, with the same caps.

## 5. Store listing / policy checklist
- **Data safety:** see `docs/PLAY_DATA_SAFETY.md`. Answers change when ads go live (the advertising ID and device identifiers are collected by the AdMob SDK).
- **Ads declaration:** "Contains ads" = **Yes** once `ADS_LIVE=true`; **No** before that.
- **In-app purchases:** Yes.
- **Target audience:** 13+ (the game is not directed at children; AdMob child-directed settings are not used).
- **Privacy policy URL:** host `docs/privacy-host/index.html` (see `docs/PRIVACY_HOSTING.md`).
