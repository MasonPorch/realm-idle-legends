# Play Store publish checklist: Realm Idle Legends 4.1.0

## Already configured in this project
- [x] `project.godot`: version **4.1.0**, portrait 720×1280, `quit_on_go_back=false` (the back button is handled in-game)
- [x] Export presets: **Android** (APK, no Gradle; quick sideload tests) and **Android Store (AAB)** (Gradle + AAB; required for billing and AdMob). Both use versionCode **41000**, versionName **4.1.0**, package `com.realm.idlelegends`, the VIBRATE permission and the launcher icons in `assets/icons/`.
- [x] Export excludes `docs/`, `tools/`, `tests/`, `scripts/tools/` and the Stress, Smoke and Phase2 scenes
- [x] In-game Privacy Policy is the **first entry in Settings**, plain text, packaged from `resources/PRIVACY_POLICY.txt`; publisher name and contact email come from `scripts/data/PublisherConfig.gd`
- [x] Atomic, checksummed saves with 3 rotating backups; saved on pause and quit; old save formats migrate
- [x] Billing plugin vendored; signature verification in place; the store shows "not available" until the licensing key is set
- [x] `ADS_LIVE=false`, Google test IDs only
- [x] No debug or cheat UI in release builds (the store and ad simulators need `OS.is_debug_build()`)

## Publisher steps before the first upload
1. [ ] Set `PUBLISHER_NAME` and `CONTACT_EMAIL` in `scripts/data/PublisherConfig.gd`.
2. [ ] Create your own **upload keystore** and set it in the Android Store (AAB) preset (Godot stores the passwords in `.godot/export_credentials.cfg`; never commit it).
3. [ ] Play Console: create the 5 in-app products (`docs/MONETIZATION_SETUP.md` section 2) and paste the **licensing key** into `MonetizationConfig.PLAY_LICENSE_PUBLIC_KEY_B64`.
4. [ ] Host the privacy policy (`docs/privacy-host/index.html`, with your name and email filled in) at a permanent HTTPS URL and paste it into Play Console. Use the same contact email on the listing.
5. [ ] Content rating questionnaire (include "in-app purchases with random items"), target audience 13+, Data safety (`docs/PLAY_DATA_SAFETY.md`), store graphics (`docs/store_assets/`).
6. [ ] AdMob (optional, whenever ready): App ID, Rewarded unit ID, install the Poing plugin, then set `ADS_LIVE=true` (`docs/MONETIZATION_SETUP.md` section 4). Update Data safety **before** that release.
7. [ ] Upload the AAB to internal or closed testing, run the device smoke test below, then promote.

## Device smoke test before upload
- [ ] Fresh install: title screen, then the Fight tab; tap the monster (a TAP hint shows on first launch); music plays
- [ ] Recruit Ember Knight: the Heroes tab appears after 3 kills; tabs unlock progressively
- [ ] Notched phone: the header is not under the camera cutout; the tab bar clears the gesture bar
- [ ] Settings: Privacy Policy first and shows your name and email; Master, Music and SFX sliders work and persist; haptics toggle; reduced motion stops the shake; text size applies
- [ ] Back button: closes the modal, returns to Fight, then asks to confirm quit
- [ ] Kill the app mid-session and relaunch: progress is intact, and the offline modal appears after 1+ minute away
- [ ] Shop: prices come from Google Play (on a test track), or "not available" on sideloaded APKs; buying with a license tester delivers once
- [ ] Rewarded ads (if enabled): the reward arrives only after the ad is watched

## No secrets
Do not commit keystores, `export_credentials.cfg`, or real ad and licensing keys to any public repository.
