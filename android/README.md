# Android folder

Godot creates `android/build/` here when you run **Project > Install Android Build Template** (needed for the
"Android Store (AAB)" preset, which uses a Gradle build). The folder is generated; do not commit it and do not
hand-edit it unless you are adding native plugins.

Already set in the project:
- Portrait orientation (`project.godot` > `window/handheld/orientation = 1`), viewport 720×1280
- Permissions: `INTERNET`, `ACCESS_NETWORK_STATE`, `VIBRATE`
- Package: `com.realm.idlelegends` (change `package/unique_name` in both Android presets to use your own)
- App name: Realm Idle Legends
- Launcher icons: `assets/icons/icon_192.png`, `adaptive_fg_432.png`, `adaptive_bg_432.png`
