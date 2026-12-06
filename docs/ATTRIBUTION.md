# Realm Idle Legends: credits and licenses

Everything shipped in the game is CC0 / public domain, free for commercial use, or original work
made for this project, except the two Pascal Belisle music loops, which are free to use **with credit**
(credited in-game and below). The in-game **Settings > Credits & licenses** page summarises this file.
License copies ship next to each pack (`assets/fonts/PixelOperator_LICENSE.txt`,
`assets/audio/LICENSE_kenney_*.txt`, `addons/GodotGooglePlayBilling/LICENSE`). License and credit texts for the ansimuz art, Pascal Belisle's music, the 16-bit Gilded Bitmap Font and the original CC0 assets are in `docs/licenses/`. Full per-pack details,
source URLs and the author's license text are in `docs/ART_CREDITS.md`.

Keep this file, `docs/ART_CREDITS.md`, the license files and the in-game credits page in every build.

## Art

### Combat sprites and arena backdrops (Luis Zuno, ansimuz)
- Hero, monsters, death puffs and the parallax arena backdrops are pixel art by Luis Zuno (ansimuz), from OpenGameArt and itch.io: the Gothicvania Cemetery, Church, Swamp and Town packs, the Gothicvania and Sideview Fantasy Patreon collections, Rocky Pass, Junk Wasteland, Caverns, Parallax Forest, Parallax Mountain, Living Tissue, Fort of Illusion, Magic Cliffs and Phantasy Battle Dungeon Door.
- License: CC0 / public domain, or the author's free license for personal and commercial use with modification ("Credit no required but appreciated"). The per-pack table is in `docs/ART_CREDITS.md`.
- Built from the original pack files at their true pixel size by `tools/build_gothic_art.py`. Palette variants and some biomes are recoloured versions of the same art.

### Title wordmark
- Glyphs from the "16-bit Gilded Bitmap Font" by artisticdude (CC0, https://opengameart.org/content/16-bit-gilded-bitmap-font), recoloured by `tools/gen_pixel_ui_art.py`.

### Original art made for this game
- Title crest, boss crown, kill coin, Power Strike slash, hit spark and title vignette (`assets/sprites/realm/ui/`, drawn by `tools/gen_pixel_ui_art.py`).
- Hero portraits (`assets/sprites/realm/portraits/`, drawn by `tools/gen_hero_portraits.py`).
- Title scrim (`assets/sprites/themes/title_scrim.png`).
- All icons are drawn in code by `scripts/ui/Icon.gd`; panels, buttons, bars and tabs are pixel plates drawn by `scripts/ui/PixelStyle.gd` and `scripts/ui/Chrome.gd`. No third-party UI textures ship.
- The app and launcher icons (`assets/icons/`), the store icon and the feature graphic, composed from the crest, crown, wordmark and Gothicvania art above by `tools/make_store_art.py`.

### Interface font: Pixel Operator
- Pixel Operator, Pixel Operator Bold and Pixel Operator 8 by Jayvee Enaguas (HarvettFox96), version 2018.10.04-1.
- License: **CC0 1.0** (public domain dedication; the licence string is embedded in each TTF). Copy: `assets/fonts/PixelOperator_LICENSE.txt`, notes in `assets/fonts/README.txt`.
- Download: https://www.dafont.com/pixel-operator.font. Source: https://notabug.org/HarvettFox96/ttf-pixeloperator
- Used unmodified.

## Audio
See `assets/audio/MANIFEST.txt` for the per-file map.

### Music: Pascal Belisle (credit required)
- `music_gothic_town.ogg` (title) and `music_gothic_cemetery.ogg` (combat) are Pascal Belisle's loops from ansimuz's Gothicvania Town and Cemetery packs (https://opengameart.org/content/gothicvania-town, https://opengameart.org/content/gothicvania-cemetery-pack). His license text: "You are free to use the music in your projects as long as you give appropriate credit." Credit: Music by Pascal Belisle, https://soundcloud.com/pascalbelisle.

### Luis Zuno (ansimuz): GothicVania Cemetery sounds
- `sfx_kill.ogg` and `sfx_slash.ogg` (bfxr effects from the pack). Public domain.

### Kenney: Interface Sounds 1.0
- Author: Kenney (kenney.nl). License: CC0 1.0 (`assets/audio/LICENSE_kenney_interface.txt`).
- Used for: tap, upgrade, claim, UI click, defeat, level-up, error, open, close, toggle, tab, summon and the boss-shield clink (`sfx_shield.ogg`, glass_002).

### Kenney: RPG Audio 1.0
- Author: Kenney (kenney.nl). License: CC0 1.0 (`assets/audio/LICENSE_kenney_rpg.txt`).
- Used for: hit, crit, coin, equip, hurt and salvage.

### Procedural music and effects (original, CC0)
- `music_deep_halls.ogg` (dungeon loop), `sfx_boss_horn.ogg`, `sfx_ascend.ogg`, `sfx_meteor.ogg`, `sfx_drop.ogg`, `sfx_enrage.ogg`, `sfx_streak.ogg` and `sfx_stinger.ogg` are synthesised by `tools/gen_audio.py` (deterministic seed). Original work, dedicated to the public domain.

## Code
- Godot Engine 4.5.1: MIT license (godotengine.org/license).
- GodotGooglePlayBilling 3.3.0 (`addons/GodotGooglePlayBilling/`): MIT license, Godot Engine contributors. See `LICENSE` and `VENDORED.txt` there.
- Poing Studios Godot AdMob plugin (optional, not included; installed by the publisher if rewarded ads are turned on): MIT license.

## Previously used (no longer shipped, credited for the record)
- ansimuz's Tiny RPG Forest (public domain) and Phantasy Mobs Pack 2 (free for commercial use).
- Kenney UI border and button textures (CC0) and the "Whispers in the Fog" loop.
