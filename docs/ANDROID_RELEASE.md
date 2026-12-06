# Realm Idle Legends: Android release notes

Portrait tap-and-idle fantasy RPG for Android, built with **Godot 4.5.1**. Version 4.1.0, versionCode 41000.


## 1. Tools to install
1. **Godot 4.5.1** (standard build, not .NET): https://godotengine.org/download/archive/4.5.1-stable/
2. **Android export templates 4.5.1**: in Godot, Editor > Manage Export Templates > Download and Install.
3. **OpenJDK 17**.
4. **Android SDK** (Android Studio, or the command-line tools), with:
   `sdkmanager "platform-tools" "build-tools;35.0.1" "platforms;android-35" "platforms;android-36" "cmdline-tools;latest" "cmake;3.10.2.4988404" "ndk;28.1.13356709"`
5. In Godot: Editor > Editor Settings > Export > Android: set **Java SDK Path** (the JDK 17 folder) and **Android SDK Path**.

## 2. Open the project and install the build template
1. Open `project.godot` in Godot 4.5.1 and let it import (first open takes a minute).
2. Project > **Install Android Build Template**. This creates `android/build/` (generated; do not commit it).
3. Press Play once to check the game runs.

## 3. Publisher details (one config file)
Open `scripts/data/PublisherConfig.gd` and set:
```gdscript
const PUBLISHER_NAME := "Your Studio Name"
const CONTACT_EMAIL := "support@yourdomain.com"
```
These fill the in-game privacy policy (Settings > Privacy Policy) and add a "Published by" line to the credits. If they are left empty the policy points players to the developer details on the Play listing, so nothing broken or placeholder-looking is ever shown to players.

## 3b. Cloud Save & Account Login Setup (Supabase + Firebase + Google Sign-In)

Realm Idle Legends includes a built-in **Account & Cloud Save** page (accessible from the Title screen
and Settings) supporting:
- **In-Game Account** (Register / Sign In with Email or Username + Password)
- **Google Sign-In** (Google Play Games / Google OAuth ID token)
- **Play as Guest** (instant offline play; can be linked to an account at any time without losing progress)
- **Transfer Code Backup** (`RIL1:...` compressed + SHA-256 verified save code)
- **Android Google Auto-Backup** (`user_data_backup/allow=true` in `export_presets.cfg`)

### Supabase and Firebase keys
Keys go in `scripts/data/cloud_keys.gd`, which is gitignored. Copy `scripts/data/cloud_keys.example.gd` to that name and fill in Supabase, Firebase, or both:
```gdscript
const KEYS := {
	"supabase_url": "https://YOUR_PROJECT.supabase.co",
	"supabase_anon_key": "YOUR_SUPABASE_ANON_KEY",
	"firebase_api_key": "YOUR_FIREBASE_WEB_API_KEY",
	"firebase_project_id": "your-firebase-project-id",
	"google_web_client_id": "YOUR_CLIENT_ID.apps.googleusercontent.com",
}
```
- When **both** Supabase and Firebase keys are configured, `AuthService` (`scripts/autoload/AuthService.gd`)
  deterministically shards accounts 50/50 across both backends (giving you **100,000 combined free
  Monthly Active Users** and **1.5 GB of cloud save storage**—over **300,000 player saves** on the
  $0 free tiers) and automatically fails over to the secondary backend if one is unreachable.
- When left empty, the Account page runs 100% natively on-device with Android Google Auto-Backup
  and Transfer Codes, so the game works out of the box with zero server setup.

### Supabase SQL Setup (run once in Supabase SQL Editor)
```sql
create table if not exists public.player_saves (
  user_id uuid primary key references auth.users(id) on delete cascade,
  game_id text not null default 'realm_idle_legends',
  save_json jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.player_saves enable row level security;
create policy "Players manage own save" on public.player_saves
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
```

### Firebase Setup (Authentication + Firestore Rules)
1. In Firebase Console > **Authentication > Sign-in method**, enable **Email/Password** and **Google**.
2. In **Firestore Database > Rules**, publish:
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /realm_idle_saves/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## 4. Package name
The package is `com.realm.idlelegends`. You may change it before the **first** upload (Play never allows a change afterwards):
- Project > Export > select **Android Store (AAB)** and **Android** > Options > Package > Unique Name.
- Update the `App ID` line in `resources/PRIVACY_POLICY.txt` and in your hosted privacy page.

## 5. Your upload keystore
Create your own key (keep the file and passwords private and backed up; never commit them):
```
keytool -genkeypair -v -keystore realm-upload.keystore -alias realm-upload -keyalg RSA -keysize 2048 -validity 10000
```
In Project > Export > **Android Store (AAB)** > Options > Keystore, set **Release** (the file), **Release User** (the alias) and **Release Password**. Godot saves the passwords in `.godot/export_credentials.cfg`, outside the exported game. Enroll the app in **Play App Signing** when you create it in Play Console (the default); Google then holds the app signing key and your keystore is only the upload key.

## 6. Build the AAB
- Editor: Project > Export > **Android Store (AAB)** > Export Project, untick "Export With Debug", save as `builds/RealmIdleLegends.aab`.
- Command line: `godot --headless --path . --export-release "Android Store (AAB)" builds/RealmIdleLegends.aab`
- Before every new upload, raise **Version > Code** (versionCode, currently 41000) and **Version > Name** in the preset, and `config/version` in Project Settings.
- Target API: the AAB preset sets **Target SDK 36**, which Google Play requires for new apps and updates since 31 August 2026 (install `platforms;android-36` as in step 1). If Play Console still reports an older target, open `android/build/config.gradle` and set `compileSdk` and `targetSdk` to 36, then export again.
- The plain **Android** preset (APK, no Gradle) is only for quick sideload tests; it has no Play Billing, so the shop shows "not available".

## 7. Play Billing (in-app products)
Create these in Play Console > Monetize > Products > **In-app products**. The ids must match exactly (`scripts/data/MonetizationConfig.gd`).

| Product id | Type | Suggested price | Grants |
|---|---|---|---|
| `supporter_pack` | One-time, non-consumable | USD 4.99 | Rewarded-ad rewards without watching, 500 gems, Gilded frame and Gilded tint |
| `starter_pack` | One-time, non-consumable | USD 1.99 | 300 gems, 5 dungeon tickets, 150 Essence, 1 Epic item |
| `gems_small` | Consumable | USD 0.99 | 250 gems |
| `gems_medium` | Consumable | USD 4.99 | 1,400 gems |
| `gems_large` | Consumable | USD 9.99 | 3,000 gems |

Then copy the **Base64 licensing key** (Play Console > Monetize > Monetization setup > Licensing) into `PLAY_LICENSE_PUBLIC_KEY_B64` in `scripts/data/MonetizationConfig.gd`. Every purchase signature is verified on the device against it; while it is empty, release builds sell nothing. The shop always shows Google's localized prices. Test with license testers on an internal or closed track (`docs/MONETIZATION_SETUP.md` section 3 has the checklist).

## 8. Privacy policy
Play requires a public HTTPS privacy policy URL. The page is ready at `docs/privacy-host/index.html`: replace `[PUBLISHER NAME]` and `[CONTACT EMAIL]`, host it (GitHub Pages, Netlify, Cloudflare Pages or your site) and paste the URL into Play Console > App content > Privacy policy. Use the same email as on the listing and in `PublisherConfig.gd`. Data safety answers are in `docs/PLAY_DATA_SAFETY.md` (no data collected while ads are off).

The policy text (the in-game copy is `resources/PRIVACY_POLICY.txt`, which fills the two placeholders from `PublisherConfig.gd` automatically):

```
Realm Idle Legends - Privacy Policy
Version 3.0 - effective September 24, 2026
Publisher: [PUBLISHER NAME]
App ID: com.realm.idlelegends

The short version
- Your progress is saved only on this device. There are no accounts and no logins.
- The game itself does not send your personal data anywhere.
- Optional features that use Google services (rewarded ads and in-app purchases) are handled by Google under Google's own privacy policy. You never have to use them to play.
- We do not sell personal information.

1. What is stored on your device
The game keeps a save file and a settings file in the app's private storage. They contain your game progress (stages, currencies, heroes, gear, skills, goals), your settings (volume, haptics, screen shake, reduced motion, text size, number format) and the timestamps needed for offline earnings and daily rewards. A few rotating backup copies are kept so a damaged save can be recovered. These files never leave your device unless your Android device backup is turned on, in which case Android may include them in your own Google device backup.

2. Local play statistics
The game can keep simple, anonymous counters on your device, such as how many sessions you have played, the highest stage reached and which features you have opened. They help you (and us, only if you choose to share them with us) understand how the game is played. They are never transmitted by the game. You can view them, clear them, or turn them off at any time in Settings > Privacy & data (On-device play stats, View stats, Clear stats).

3. Rewarded ads (optional)
If rewarded ads are enabled in your version of the game, they are provided by Google AdMob. An ad plays only when you tap a button offering a reward, such as a gold boost or double offline earnings. There are no banner ads and no ads that interrupt play. When ads are enabled, Google may collect device information such as the advertising ID, IP address, device model and ad interactions to serve and measure ads and prevent fraud. Where required (for example in the EEA and UK) the game asks for your consent through Google's consent form before any ad is requested, and you can change your choice later in Settings > Ad privacy choices. You can reset or delete your advertising ID in your Android settings. Google's policy: https://policies.google.com/privacy

4. In-app purchases (optional)
Purchases are processed by Google Play. We never see or store your payment details. When you buy something, Google Play gives the game a purchase record (the product and a purchase token). The game checks that record's signature on your device, delivers the item and stores the token in your save so the same purchase is never delivered twice. Purchases can be restored from Settings > Restore purchases or the Shop.

5. What we do not collect
No name, email address, phone number, contacts, photos, location, microphone or camera data. No friends lists, chat or multiplayer profiles.

6. Children
The game is not directed at children under 13, and we do not knowingly collect personal information from children.

7. Deleting your data
Settings > Reset all progress permanently erases your save on this device. Uninstalling the game removes all of its local files. Because we hold no copy of your data, there is nothing else to delete on our side. Data processed by Google for ads or purchases can be managed at https://myaccount.google.com

8. Security
Saves are written atomically and checked for corruption. No data is sent over the network by the game itself.

9. Changes
If this policy changes, the new version will ship with a game update and be shown here with a new effective date.

10. Contact
Questions or requests: email [CONTACT EMAIL].
```

## 9. Rewarded ads (optional, off by default)
The game ships with ads off (`ADS_LIVE := false`): no ad SDK is included, and ad-reward buttons are hidden. To turn rewarded ads on:
1. In AdMob, create the app and one **Rewarded** ad unit.
2. In Godot, install the **Poing Studios AdMob** plugin (v5.x, Godot 4.5+) from the Asset Library, enable it in Project Settings > Plugins, then run Project > Tools > AdMob Manager > Android > Download & Install.
3. Project Settings > General > AdMob > General > Android: tick Enabled and paste the AdMob **App ID** (with `~`).
4. In `scripts/data/MonetizationConfig.gd` set `ADMOB_APP_ID_LIVE`, `ADMOB_REWARDED_LIVE` (with `/`) and `ADS_LIVE := true`.
5. In AdMob > Privacy & messaging, create a GDPR message (the game runs Google's consent flow before any ad and shows Settings > Ad privacy choices where required).
6. Update Play Console **before** that release: Contains ads = Yes, and the Data safety answers in section B of `docs/PLAY_DATA_SAFETY.md`.
Placements are opt-in only with daily caps (gold boost, double offline gold, small gem reward). There are no banners or interstitials. Full steps: `docs/MONETIZATION_SETUP.md` section 4.

## 10. Store listing
Paste the text from `docs/PLAY_STORE_LISTING.md` into Main store listing, and upload `docs/store_assets/icon_512.png`, `docs/store_assets/feature_graphic_1024x500.png` and the 8 screenshots in `docs/store_assets/screenshots/`. The same file has the content rating questionnaire answers (declare "in-app purchases with random items": gem summons, odds shown in-game), the Data safety answers and the other App content declarations. Target audience 13+. `docs/PUBLISH_CHECKLIST.md` has the full pre-launch and device smoke-test checklist.

## 11. Credits and licenses (must stay)
The art, font, music and sound credits are required or expected by their licenses. Keep `docs/ART_CREDITS.md`, `licenses/`, `docs/ATTRIBUTION.md`, `docs/ART_CREDITS.md`, `docs/licenses/`, the license files in `assets/` and `addons/`, and the in-game **Settings > Credits & licenses** page in every build. Pascal Belisle's music in particular is licensed on condition of credit.
