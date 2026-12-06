# Store assets

| File | Use |
|------|-----|
| `icon_512.png` | Play Console app icon, 512×512 PNG |
| `feature_graphic_1024x500.png` | Play feature graphic, 1024×500 |
| `screenshots/*.png` | 8 phone screenshots, 1080×1920, with caption bands |

All of it is built from the game's own art by `tools/make_store_art.py` (pass a folder of 1080×1920 captures from `tests/ShotsV40.tscn`, `tests/ShotsV4X.tscn` or `tests/Screens.tscn`). The same script writes the Android launcher icons in `assets/icons/`.
