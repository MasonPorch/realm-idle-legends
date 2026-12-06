# Realm Idle Legends

An idle fantasy RPG for Android that I built in Godot 4. You tap to fight, your heroes keep attacking on their own, and you push through biomes, bosses and prestige layers. Portrait mode, pixel art, plays offline.

![Combat](docs/store_assets/screenshots/01_fight_effects.png)

## Features

- Tap combat with crits, auto-attacking heroes and a 4-slot skill loadout with combos
- 35 biomes, each with its own backdrop, rule, monster roster and multi-phase boss
- 44 heroes with promotions, talents and bonds
- Gear with 8 slots, 6 rarities, sets, reforging and boss loot
- Two prestige layers (Ascension and Transcendence) plus relics
- Tower, Boss Rush, daily dungeons, weekly events and hero expeditions
- Offline earnings, daily missions, a login calendar and achievements
- Save system with atomic writes, checksums, rotating backups and migration from older save formats
- Optional account and cloud save through Supabase and/or Firebase, with a guest mode
- Google Play Billing for a few optional purchases (no pay-for-power)

## Tech

- Godot 4.5.1, GDScript
- Android export with Gradle (Godot Google Play Billing plugin)
- Supabase and Firebase REST APIs for accounts and cloud saves

## Running it

1. Install [Godot 4.5.1](https://godotengine.org/download/archive/4.5.1-stable/) (standard build, not .NET).
2. Clone this repo and import `project.godot` in Godot.
3. Press F5.

Cloud saves are optional. To turn them on, copy `scripts/data/cloud_keys.example.gd` to `scripts/data/cloud_keys.gd` and fill in your own keys. That file is gitignored. Without it the game saves locally.

Android export, signing and Play setup are covered in [docs/ANDROID_RELEASE.md](docs/ANDROID_RELEASE.md).

## Project layout

```
scenes/            main scene
scripts/autoload/  game state, saves, audio, auth, ads, billing
scripts/data/      game data and config (heroes, gear, worlds, balance)
scripts/ui/        UI and the fight arena
resources/         balance and event JSON
assets/            sprites, audio, fonts
docs/              credits, economy notes, store listing, release notes
```

## Screenshots

| | |
|---|---|
| ![Skills](docs/store_assets/screenshots/02_skills_loadout.png) | ![Boss](docs/store_assets/screenshots/03_boss_ward.png) |
| ![Heroes](docs/store_assets/screenshots/04_heroes_portraits.png) | ![Gear](docs/store_assets/screenshots/05_gear_sets.png) |

## Credits

Pixel art by Luis Zuno ([@ansimuz](https://ansimuz.itch.io/)), sound effects by Kenney, and the Pixel Operator font. These are CC0 or free to redistribute. Full credits are in [docs/ART_CREDITS.md](docs/ART_CREDITS.md) and [docs/licenses](docs/licenses).

The two music loops by Pascal Belisle (`music_gothic_town.ogg` and `music_gothic_cemetery.ogg`) are not included in this repo. Their license allows use in a game with credit but doesn't say the files can be redistributed, so I left them out. The game runs fine without them (it just skips that music). You can get them from the [Gothicvania Town](https://opengameart.org/content/gothicvania-town) and [Gothicvania Cemetery](https://opengameart.org/content/gothicvania-cemetery-pack) packs and drop them in `assets/audio/`.
