# Realm Idle Legends: art and music credits

The hero, the monsters, the death puffs and the combat backdrops are pixel art by Luis Zuno (@ansimuz): the Gothicvania series and related packs. OpenGameArt lists the Gothicvania packs below as **CC0**; the remaining packs ship under the author's free commercial license (quoted in "Additional packs" below). Each zip also contains the author's license, which allows commercial use and modification; that text is copied here unchanged.

Two music loops by Pascal Belisle from the Cemetery and Town packs are used with credit (credit required, see "Music and title art" below), plus the Cemetery pack's bfxr kill and attack sounds. The title crest, boss crown, coin, Power Strike slash and hit spark are original pixel art made for this game (`tools/gen_pixel_ui_art.py`). The title wordmark uses the 16-bit Gilded Bitmap Font (CC0), recoloured. Hero portraits are original (`tools/gen_hero_portraits.py`). The title scrim (`assets/sprites/themes/title_scrim.png`) is an original gradient made for this game.

How the art is prepared: `tools/build_gothic_art.py` rebuilds every fighter and backdrop from the raw pack files (writes `assets/sprites/gv/` and `scripts/data/GothicArt.gd`). Frames keep their true art-pixel size (aligned bottom-centre, cropped to the union of their opaque pixels, and mirrored where a monster faced away from the hero). Backdrops are the packs' separate parallax layers plus a floor strip cut from each pack's tileset or preview image, drawn at the same whole-number scale as the fighters and scrolled slowly. Some biomes reuse a pack with a colour grade (for example volcano = Rocky Pass layers warmed, void = Cemetery layers cooled to violet). Each monster is drawn at its own whole-number scale so it stands about as tall as the hero (`FightArena.monster_scale`). Interface text uses Pixel Operator (CC0, see `docs/ATTRIBUTION.md`).

## What is on screen (core packs)

| In game | Source files (frames used) |
| --- | --- |
| Hero | GothicVania Cemetery `PNG/Sprites/hero/`: idle 4, attack 5, hurt 1 |
| Forest monster (wolf) | Patreon `wolf-runing-cycle` sheet: 4-frame run cycle (the pack has no idle) |
| Desert monster (hell hound) | Patreon `Hell-Hound-Files`: idle 6, jump 6 (used as attack) |
| Ice monster (ghost) | Gothicvania Swamp `Sprites/Ghost/`: 4 |
| Volcano monster (fire skull) | Patreon `Fire-Skull-Files`: fire skull 8, no-fire 4 (used as hurt) |
| Castle monster (wizard) | GothicVania Church `SPRITES/wizard/`: idle 5, fire 10 (attack) |
| Void monster (demon) | Patreon `demon-Files`: idle 6, attack-no-breath 8 |
| Swamp monster (thing) | Gothicvania Swamp `Sprites/Thing/`: 4 |
| Sky monster (angel) | GothicVania Church `SPRITES/angel/`: idle 8, attack 3 |
| Crystal monster (nightmare) | Patreon `Nightmare-Files`: idle 4, galloping 4 (attack) |
| Neon monster (ghost with halo) | GothicVania Cemetery `PNG/Sprites/ghost-halo/`: 4 |
| Dungeon monster (skeleton) | GothicVania Cemetery `skeleton/` 8 + `skeleton-rise/` 6 (spawn) |
| Ruins monster (hell cat) | GothicVania Cemetery `hell-gato/`: 4 |
| Blood monster (hell beast) | Patreon `Hell-Beast-Files/PNG/with-stroke/`: idle 6, breath 4 (attack). Also on the title screen. |
| Amber monster (burning ghoul) | GothicVania Church `SPRITES/burning-ghoul/`: 8 |
| Death burst / boss death | Gothicvania Swamp `Enemy-Death/Explosion` 6 / GothicVania Church `fx/enemy-death` 9 |
| Forest, swamp (and title) | Gothicvania Swamp `Evironment/`: background, mid-layer-01/02, trees, tileset floor |
| Desert, volcano | Rocky Pass `PNG/`: back, middle, near, tileset floor (volcano graded) |
| Ice | Patreon `night-town-background-files`: sky, clouds, mountains, forest, town + preview floor |
| Castle | Patreon `Gothic-Castle-Files`: background + preview floor |
| Void, blood | GothicVania Cemetery `PNG/Environment/`: background, mountains, graveyard + tileset floor (void graded) |
| Ruins | Patreon `Gothic-Horror-Files` clouds + town, Cemetery floor |
| Sky | Patreon `Gothic-Horror-Files` clouds (two speeds), Church tileset floor |
| Crystal | GothicVania Church `ENVIRONMENT/backgrounds.png` + tileset floor |
| Neon | Junk Wastelands `layers/`: back, middle, near + tileset floor |
| Dungeon | Patreon `Old-dark-Castle-tileset-Files`: interior background + preview floor |
| Amber | GothicVania Town `PNG/environment/layers/`: background, middleground + preview floor |

## Earlier sources (credited for the record)


| In game | Source file |
| --- | --- |
| Hero idle and attack | GothicVania Cemetery `PNG/Sprites/hero/` |
| Forest monster (wolf) | Patreon collection `wolf-runing-cycle/sprites/wolf-runing-cycle.png` |
| Desert monster (hell hound) | Patreon collection `Hell-Hound-Files/PNG/hell-hound-idle.png` |
| Ice monster (ghost) | Gothicvania Swamp `Sprites/Ghost/Flying/` |
| Volcano monster (fire skull) | Patreon collection `Fire-Skull-Files/PNG/fire-skull.png` |
| Castle monster (wizard) | GothicVania Church `SPRITES/wizard/` |
| Void monster (demon) | Patreon collection `demon-Files/PNG/demon-idle.png` |
| Swamp monster | Gothicvania Swamp `Sprites/Thing/` |
| Sky monster (angel) | GothicVania Church `SPRITES/angel/` |
| Crystal monster (nightmare) | Patreon collection `Nightmare-Files/PNG/nightmare-idle.png` |
| Neon monster (ghost) | GothicVania Cemetery `PNG/Sprites/ghost/` |
| Dungeon monster (skeleton) | GothicVania Cemetery `PNG/Sprites/skeleton-rise/` |
| Ruins monster (hell cat) | GothicVania Cemetery `PNG/Sprites/hell-gato/` |
| Blood monster (hell beast) | Patreon collection `Hell-Beast-Files/PNG/with-stroke/hell-beast-idle.png` |
| Amber monster (burning ghoul) | GothicVania Church `SPRITES/burning-ghoul/` |
| Death puff | Gothicvania Swamp `Sprites/Enemy-Death/Explosion/` |
| Forest and swamp backdrops | Gothicvania Swamp `Evironment/` |
| Desert and volcano backdrops | Rocky Pass `PNG/back.png`, `middle.png`, `near.png` |
| Ice backdrop | Patreon collection `night-town-background-files/layers/` |
| Castle backdrop | Patreon collection `Gothic-Horror-Files/PNG/layers/town.png` |
| Void and blood backdrops | GothicVania Cemetery `PNG/Environment/background.png`, `mountains.png`, `graveyard.png` |
| Sky backdrop | Patreon collection `Gothic-Horror-Files/PNG/layers/clouds.png` |
| Crystal backdrop | GothicVania Church `ENVIRONMENT/backgrounds.png` |
| Neon backdrop | Junk Wastelands `layers/` |
| Dungeon backdrop | Patreon collection `Old-dark-Castle-tileset-Files/PNG/old-dark-castle-interior-background.png` |
| Ruins backdrop | GothicVania Cemetery `PNG/Environment/` (mountains, graveyard, tree) |
| Amber backdrop | GothicVania Town `PNG/environment/layers/background.png`, `middleground.png` |

## 1. Gothicvania Patreon's Collection

- Page: https://opengameart.org/content/gothicvania-patreons-collection
- File: https://opengameart.org/sites/default/files/%20gothicvania%20patreon%20collection.zip
- OpenGameArt license: CC0

License text from `public-license.txt` in the zip:

```
Artwork created by Luis Zuno @ansimuz

This is an old collection (2016-17) of Pixel Art Assets from my patreon page https://www.patreon.com/ansimuz

License for Everyone.

Public domain and free to use on whatever you want, personal or commercial. Credit is not required but appreciated.

Feeling Grateful?
You can support my work at https://www.patreon.com/ansimuz

Get more Free Assetslike these at: http://www.pixelgameart.org
```

## 2. GothicVania Cemetery Pack

- Page: https://opengameart.org/content/gothicvania-cemetery-pack
- File: https://opengameart.org/sites/default/files/gothicvania-cemetery-files_1.zip
- OpenGameArt license: CC0

License text from `public-license.txt` in the zip:

```
Artwork created by Luis Zuno @ansimuz

License for Everyone.

Public domain and free to use on whatever you want, personal or commercial. Credit is not required but appreciated.

Feeling Grateful?
You can support my work at https://www.patreon.com/ansimuz

Get more Free Assetslike these at: http://www.pixelgameart.org

Music by Pascal Belisle

www.patreon.com/thetoadz
www.soundcloud.com/thetoadz

Music License
You are free to use the music in your projects as long as you give appropriate credit.
```

The cemetery loop ships as `assets/audio/music_gothic_cemetery.ogg` (combat music), and `kill.ogg` / `attack.ogg` ship as `sfx_kill.ogg` / `sfx_slash.ogg`.

## 3. GothicVania Church Pack

- Page: https://opengameart.org/content/gothicvania-church-pack
- File: https://opengameart.org/sites/default/files/gothicvania%20church%20files.zip
- OpenGameArt license: CC0

License text from `public-license.txt` in the zip:

```
Artwork created by Luis Zuno @ansimuz

License for Everyone.

Public domain and free to use on whatever you want, personal or commercial. Credit is not required but appreciated.

Feeling Grateful?
You can support my work at https://www.patreon.com/ansimuz

Get more Free Assetslike these at: http://www.pixelgameart.org

Additional credits
Demo Music by Pascal Belisle

pacethemusician@hotmail.com
https://soundcloud.com/pascalbelisle
```

The church music was not shipped.

## 4. Gothicvania Swamp

- Page: https://opengameart.org/content/gotthicvania-swamp
- File: https://opengameart.org/sites/default/files/gothicvania_swamp_files.zip
- OpenGameArt license: CC0

License text from `public-license.txt` in the zip:

```
Artwork created by Luis Zuno @ansimuz

License for Everyone.

Public domain and free to use on whatever you want, personal or commercial. Credit is not required but appreciated.

Feeling Grateful?
You can support my work at https://www.patreon.com/ansimuz

Get more Free Assetslike these at: http://www.pixelgameart.org

Music by Pascal Belisle

www.patreon.com/thetoadz
www.soundcloud.com/thetoadz

Music License
You are free to use the music in your projects as long as you give appropriate credit.
```

The swamp music was not shipped.

## 5. Gothicvania Town

- Page: https://opengameart.org/content/gothicvania-town
- File: https://opengameart.org/sites/default/files/gothicvania-town-files.zip
- OpenGameArt license: CC0

License text from `public-license.txt` in the zip:

```
Artwork created by Luis Zuno @ansimuz

License for Everyone.

Public domain and free to use on whatever you want, personal or commercial. Credit is not required but appreciated.

Feeling Grateful?
You can support my work at https://www.patreon.com/ansimuz
Get more Free Assetslike these at: http://www.pixelgameart.org

Music by Pascal Belisle

www.patreon.com/thetoadz
www.soundcloud.com/thetoadz

Music License
You are free to use the music in your projects as long as you give appropriate credit.
```

The town loop ships as `assets/audio/music_gothic_town.ogg` (title music).

## 6. Gothicvania Rocky Pass Environment

- Page: https://opengameart.org/content/gothicvania-rocky-pass-environment
- File: https://opengameart.org/sites/default/files/rocky_pass_files.zip
- OpenGameArt license: CC0

License text from `public-license.txt` in the zip:

```
Artwork created by Luis Zuno (@ansimuz)

LICENSE:
You may use these assets in personal or commercial projects. You can modify these assets to suit your needs. You can re-distribute the file.
Credit no required but appreciated it.

Links

Twitter @ansimuz
Support my work at Patreon https://www.patreon.com/ansimuz
Buy my stuff https://ansimuz.itch.io/
Get more Free Assetslike these at: http://www.ansimuz.com
```

## 7. Gothicvania Junk Wasteland Environment

- Page: https://opengameart.org/content/gothicvania-junk-wasteland-environment
- File: https://opengameart.org/sites/default/files/junk_wastelands_files.zip
- OpenGameArt license: CC0

License text from `public-license.txt` in the zip:

```
Artwork created by Luis Zuno (@ansimuz)

LICENSE:
You may use these assets in personal or commercial projects. You can modify these assets to suit your needs. You can re-distribute the file.
Credit no required but appreciated it.

Links

Twitter @ansimuz
Support my work at Patreon https://www.patreon.com/ansimuz
Buy my stuff https://ansimuz.itch.io/
Get more Free Assetslike these at: http://www.ansimuz.com
```


## Music and title art

### Music: Pascal Belisle (in the Gothicvania Cemetery and Town packs)
- `music_gothic_cemetery.ogg` <- GothicVania Cemetery `demo/assets/sounds/sci_fi_platformer04_main_loop.ogg` (113.9 s loop). Plays in combat.
- `music_gothic_town.ogg` <- GothicVania Town `Music/rpg_village02__loop.ogg` (107.2 s loop). Plays on the title screen.
- Pages: https://opengameart.org/content/gothicvania-cemetery-pack and https://opengameart.org/content/gothicvania-town (OpenGameArt license field: CC0).
- The readme inside the packs says: "Music by Pascal Belisle ... You are free to use the music in your projects as long as you give appropriate credit." We treat the music as **credit required** and credit him in-game (Settings > Credits & licenses), here, and in `docs/ATTRIBUTION.md`.

### Sound effects: Luis Zuno (ansimuz), GothicVania Cemetery
- `sfx_kill.ogg` <- `demo/assets/sounds/kill.ogg` (enemy defeated), `sfx_slash.ogg` <- `demo/assets/sounds/attack.ogg` (Power Strike). Made with bfxr; pack license is public domain.

### Title wordmark: 16-bit Gilded Bitmap Font by artisticdude
- Page: https://opengameart.org/content/16-bit-gilded-bitmap-font (file https://opengameart.org/sites/default/files/Font_0.bmp). License: CC0.
- `tools/gen_pixel_ui_art.py` cuts the glyphs for "REALM IDLE" and "LEGENDS", recolours them to ivory and gold ramps, and adds a 1 px outline and drop shadow. Output: `assets/sprites/realm/ui/logo_realm.png`, `logo_legends.png`. The font file itself is not shipped.

### Hand-built pixel art (original, made for this game)
- `crest.png` (50x44 crimson shield, sword and crossed spears), `crown.png` (17x14 boss crown), `coin.png`, `slash.png`, `spark.png` and `title_vignette.png` in `assets/sprites/realm/ui/`, drawn pixel by pixel in `tools/gen_pixel_ui_art.py` in the Gothicvania palette range. Shown with nearest filtering at whole-number scales.

## Additional packs (all by Luis Zuno, @ansimuz)

Each zip's own licence file was checked. "CC0" = public domain dedication; "free" = the
author's public-license.txt: "You may use these assets in personal or commercial projects. You can
modify these assets to suit your needs. You can re-distribute the file. Credit no required but
appreciated it."

| Pack (OpenGameArt / itch) | Licence | Used for |
| --- | --- | --- |
| Sideview Fantasy Patreon Collection | CC0 (OpenGameArt page) | Monsters: Grotto snake (idle/shoot/hurt), Grotto lizard (idle/tongue/hurt), enemy ghost (wraith), flying creature (raptor), Grotto boss dragon (idle/breath). Backdrops: mist forest, lava, treasure hoard, ships graveyard |
| Caverns | CC0 | Deepdark Caverns backdrop |
| Parallax Forest | CC0 | Ember Wood backdrop (autumn floor graded) |
| Parallax Mountain | CC0 | Duskmount backdrop |
| Living Tissue Platform | CC0 | Living Abyss floor |
| Living Tissue Background | free (public-license.txt) | Living Abyss backdrop (recoloured) |
| Fort of Illusion | free (public-license.txt) | Illusion Fort backdrop |
| Magic Cliffs Environment | free (public-license.txt) | Shattered Cliffs backdrop (dusk grade) |
| Phantasy Battle Background: Dungeon Door | free (public-license.txt) | Sealed Gate backdrop |
| Gothicvania Patreon collection | CC0 | Also: Gothic Hero sprite as the Crimson Duelist, Ghost-Files as the Phantom |
| Gothicvania Cemetery / Swamp / Church | CC0 | Also: clothed skeleton + rise, plain ghost, swamp spider, blue burning ghoul (v2) |

Palette variants (counted as variants, not new art): shadow wolf, frost hound, soulfire skull,
blood warlock, fallen angel, gilded skeleton, pale mare, rime behemoth, ember fiend, venom spider,
rot brute, ember lizard, rot ghoul, abyssal wyrm, ashen knight (hue/saturation shifts in
tools/build_gothic_art.py). The Mire backdrop is the Swamp pack with an olive grade.
