extends RefCounted
## World: 25 biomes of 20 stages (a 500-stage Journey, then the Realm cycles with a
## tier number), each with its own Gothicvania backdrop, monster roster, lieutenant (stage 10 of
## the biome), unique boss (stage 20) with phase mechanics, biome rule and intro text. Every
## monster species has codex lore. Art ids are GothicArt.MONSTERS / GothicArt.BACKDROPS keys.

const BIOME_LEN := 20
const JOURNEY_STAGES := 700          # 35 biomes x 20; beyond this the Realm repeats at a higher tier

## Species: art id -> name parts, family, codex lore (shown after the first kill) and a deeper
## line unlocked at 100 kills. "variant" marks palette variants of another species' art.
const SPECIES := {
	"forest": {"name": "Wolf", "adj": ["White", "Pale", "Moon", "Howling", "Old"], "family": "Beast",
		"lore": "Snow-pelted wolves that hunt the Whispering Forest in packs of seven.",
		"deep": "They howl at the hero's lantern, not the moon. Nobody has asked them why."},
	"wolf_shadow": {"name": "Shadow Wolf", "adj": ["Dusk", "Grey", "Silent", "Ashen"], "family": "Beast", "variant": true,
		"lore": "A wolf that slept too long in the Duskmount shade and woke the colour of it.",
		"deep": "Shadow wolves leave no tracks, only cold spots in the snow."},
	"desert": {"name": "Hellhound", "adj": ["Ember", "Cinder", "Sun-mad", "Dune", "Smoke"], "family": "Beast",
		"lore": "Hounds of the Rocky Pass whose breath sets the dry grass burning.",
		"deep": "A hellhound's collar is never found. Their kennel-master is still out there."},
	"hound_frost": {"name": "Frost Hound", "adj": ["Rime", "Blue-flame", "Biting", "Glacier"], "family": "Beast", "variant": true,
		"lore": "Their fire burns blue and cold; frostbite and burns look the same on them.",
		"deep": "Shepherds of Duskmount hang bells on their doors to warn the frost hounds off."},
	"ice": {"name": "Specter", "adj": ["Frost", "Wailing", "Rime", "Lost", "Grave"], "family": "Spirit",
		"lore": "Restless spirits of Hollow Town who still walk their old night rounds.",
		"deep": "Each specter carries the last thing it was holding. Most of them carry keys."},
	"volcano": {"name": "Flameskull", "adj": ["Blazing", "Molten", "Searing", "Brimstone"], "family": "Undead",
		"lore": "Skulls of forge-workers, still burning with the fire they were tending.",
		"deep": "Douse one and it shrinks to a smouldering ember, sulking until the fire returns."},
	"skull_soul": {"name": "Soulfire Skull", "adj": ["Cyan", "Hollow", "Pale-fire", "Wisp"], "family": "Undead", "variant": true,
		"lore": "A flameskull that burns souls instead of coal; the flame is cold to the touch.",
		"deep": "Soulfire skulls drift toward grief. The Junk Wastes have plenty."},
	"castle": {"name": "Sorcerer", "adj": ["Hooded", "Grey", "Hexing", "Exiled", "Rune"], "family": "Arcane",
		"lore": "Keep-mages who swore the Gothic Keep would never fall, and kept the oath too well.",
		"deep": "Their fireballs are signed. The signature is always the same: 'Sorry.'"},
	"wizard_blood": {"name": "Blood Warlock", "adj": ["Crimson", "Vein", "Scarlet", "Red-handed"], "family": "Arcane", "variant": true,
		"lore": "Sorcerers who paid for their power in blood, and still owe interest.",
		"deep": "A blood warlock's spellbook is written in a hand that is not their own."},
	"void": {"name": "Demon", "adj": ["Winged", "Horned", "Abyssal", "Umbral", "Dread"], "family": "Demon",
		"lore": "Winged things from beyond the Void Expanse that feed on unfinished stories.",
		"deep": "Demons hate endings. Defeat one and it will insist the fight is not over."},
	"demon_ember": {"name": "Ember Fiend", "adj": ["Charred", "Smoking", "Cinder", "Kiln"], "family": "Demon", "variant": true,
		"lore": "Demons that fell into the Ember Caldera and liked it.",
		"deep": "Ember fiends are always warm. Travellers have been known to sit near one, briefly."},
	"swamp": {"name": "Bog Lurker", "adj": ["Mire", "Rotting", "Moss", "Fen", "Drowned"], "family": "Beast",
		"lore": "Mud given shape and appetite. The Mire of Echoes makes more every rain.",
		"deep": "A lurker repeats the last word it heard. In the Mire that is usually 'help'."},
	"thing_rot": {"name": "Rot Brute", "adj": ["Bloated", "Sour", "Mould", "Sunken"], "family": "Beast", "variant": true,
		"lore": "An old lurker gone sour, stronger and slower than the young ones.",
		"deep": "Rot brutes grow mushrooms on their backs. Some are quite good with butter."},
	"sky": {"name": "Angel", "adj": ["Radiant", "Gilded", "Storm", "Judging", "Exalted"], "family": "Celestial",
		"lore": "Watchers of the Storm Spire, sworn to test anyone who climbs it.",
		"deep": "Angels keep score. The hero's tally is long, and mostly marked 'pass'."},
	"angel_fallen": {"name": "Fallen Angel", "adj": ["Dusk", "Broken", "Grey-winged", "Shamed"], "family": "Celestial", "variant": true,
		"lore": "Angels who failed their own test and were left on the Shattered Cliffs.",
		"deep": "They still sing, but a half-step flat, and they know it."},
	"crystal": {"name": "Nightmare", "adj": ["Spectral", "Bluefire", "Phantom", "Night"], "family": "Spirit",
		"lore": "Steeds of bad dreams that gallop through the Church of Ash after midnight.",
		"deep": "A nightmare cannot cross a threshold unless it is invited. Someone keeps inviting them."},
	"nightmare_pale": {"name": "Pale Mare", "adj": ["Bone-white", "Silent", "Moonless"], "family": "Spirit", "variant": true,
		"lore": "The oldest nightmares fade to white, like a dream remembered at noon.",
		"deep": "Riders of pale mares are never seen, only the empty saddle."},
	"neon": {"name": "Lantern Ghost", "adj": ["Lantern", "Wandering", "Candle", "Drifting"], "family": "Spirit",
		"lore": "Ghosts with halos of trash-fire, guarding scrap that once mattered to them.",
		"deep": "Return a lantern ghost's lost trinket and it will simply fade, smiling."},
	"dungeon": {"name": "Skeleton", "adj": ["Rattling", "Crypt", "Restless", "Cracked"], "family": "Undead",
		"lore": "Bones that rise from the cemetery soil whenever someone walks too loudly.",
		"deep": "Skeletons count their own bones at night. The number is always one short."},
	"skeleton_gilded": {"name": "Gilded Skeleton", "adj": ["Golden", "Burnished", "Proud"], "family": "Undead", "variant": true,
		"lore": "A noble's skeleton, buried with so much gold the gold soaked in.",
		"deep": "Gilded bones still demand to be addressed as 'my lord'. They are ignored."},
	"skeleton_clothed": {"name": "Grave Soldier", "adj": ["Hooded", "Buried", "Old-guard", "Mouldering"], "family": "Undead",
		"lore": "Skeletons still wearing their burial clothes, rising in formation from the Sealed Gate.",
		"deep": "They were an honour guard once. They are still guarding something."},
	"ruins": {"name": "Hellcat", "adj": ["Feral", "Ash", "Sly", "Prowling"], "family": "Beast",
		"lore": "Cats of the burned town, nine lives each and every one of them spiteful.",
		"deep": "A hellcat will not attack someone who brings fish. It will take the fish, then attack."},
	"blood": {"name": "Hell Beast", "adj": ["Blood", "Raging", "Horned", "Savage"], "family": "Demon",
		"lore": "Living siege engines grown in the walls of the Living Abyss.",
		"deep": "The Abyss heals the wounds of its beasts. It does not heal their tempers."},
	"beast_frost": {"name": "Rime Behemoth", "adj": ["Frozen", "Glacial", "Blue-horned"], "family": "Demon", "variant": true,
		"lore": "A hell beast that wandered into the cold and grew a hide of ice.",
		"deep": "Rime behemoths breathe snow. It melts on the hero's armour and smells of sulphur."},
	"amber": {"name": "Ghoul", "adj": ["Burning", "Smouldering", "Charred", "Hungry"], "family": "Undead",
		"lore": "Ghouls set alight by the Ember Wood's endless autumn and never put out.",
		"deep": "Ghouls are not cruel, only hungry. That is worse."},
	"ghoul_rot": {"name": "Rot Ghoul", "adj": ["Sickly", "Green", "Festering"], "family": "Undead", "variant": true,
		"lore": "A ghoul that burned on swamp gas; the fire is green and smells of eggs.",
		"deep": "Rot ghouls glow faintly. Lantern Town uses them as street lights, carefully."},
	"ghoul_blue": {"name": "Wisp Ghoul", "adj": ["Blue-flame", "Cold", "Wailing"], "family": "Undead",
		"lore": "Ghouls burning with the blue fire of the Old Dark Dungeon's braziers.",
		"deep": "Their blue fire burns backwards: it makes the dungeon colder."},
	"spider": {"name": "Spider", "adj": ["Cave", "Long-legged", "Web", "Creeping"], "family": "Beast",
		"lore": "Spiders the size of dogs, spinning across every gap in the Deepdark Caverns.",
		"deep": "Their webs ring like harp strings when something walks in. They are always listening."},
	"spider_venom": {"name": "Venom Spider", "adj": ["Venom", "Acid", "Green-backed"], "family": "Beast", "variant": true,
		"lore": "Mire spiders whose bite turns the blood green for a week.",
		"deep": "Healers in the Mire keep venom spiders. A drop of venom cures warts. Mostly."},
	"ghost_pale": {"name": "Ghost", "adj": ["Pale", "Weeping", "Faded", "Hushed"], "family": "Spirit",
		"lore": "The plainest of the dead: just a sheet of mist and a grudge.",
		"deep": "Pale ghosts forget who they were, but never who wronged them."},
	"phantom": {"name": "Phantom", "adj": ["Veiled", "Shrieking", "Hollow-eyed", "Mist"], "family": "Spirit",
		"lore": "Hooded spirits of the Mistveil whose shriek can crack a shield.",
		"deep": "Under the hood there is only more hood, and two blue lights."},
	"wraith": {"name": "Wraith", "adj": ["Drowned", "Rose", "Tide", "Sorrow"], "family": "Spirit",
		"lore": "Sailors' widows who walked into the sea at the Drowned Shipyard and kept walking.",
		"deep": "Wraiths ask every stranger the same question: 'Did you see a ship?'"},
	"snake": {"name": "Serpent", "adj": ["Pit", "Spitting", "Jade", "Coiled"], "family": "Beast",
		"lore": "Spitting serpents that nest in warm stones and hate being stepped on.",
		"deep": "A serpent's spit is a warning. The second spit is not."},
	"lizard": {"name": "Grotto Lizard", "adj": ["Grotto", "Sticky-tongued", "Violet", "Rock"], "family": "Beast",
		"lore": "Cave lizards with tongues twice their length and no manners at all.",
		"deep": "They are fond of shiny things. Lost coins in a cave usually mean lizards."},
	"lizard_ember": {"name": "Ember Lizard", "adj": ["Lava", "Ember", "Glowing"], "family": "Beast", "variant": true,
		"lore": "Lizards that bathe in the Molten Gullet and come out glowing.",
		"deep": "An ember lizard's shed skin makes a fine fire-starter, if a little smug."},
	"bird": {"name": "Gloom Raptor", "adj": ["Cliff", "Pale", "Screeching", "Storm"], "family": "Beast",
		"lore": "Pale raptors that nest on the Shattered Cliffs and dive at anything that shines.",
		"deep": "They mate for life and fight for the rest of it."},
	"dragon": {"name": "Wyrm", "adj": ["Hoard", "Red", "Elder", "Gold-sick"], "family": "Dragon",
		"lore": "Red wyrms who sleep on the gold of a hundred dead kingdoms.",
		"deep": "A wyrm counts its hoard every morning. Steal a coin and it will notice by noon."},
	"dragon_abyss": {"name": "Abyssal Wyrm", "adj": ["Violet", "Void", "Starless"], "family": "Dragon", "variant": true,
		"lore": "A wyrm that flew into the Void and came back the colour of the space between stars.",
		"deep": "Abyssal wyrms hoard silence. Their lairs are the quietest places in the Realm."},
	"crimson_knight": {"name": "Crimson Duelist", "adj": ["Crimson", "Caped", "Proud", "Silver-haired"], "family": "Humanoid",
		"lore": "Rival hunters of the Fort of Illusion who think the hero is the illusion.",
		"deep": "Every crimson duelist bows before the fight. It is not mockery; it is habit."},
	"knight_ash": {"name": "Ashen Knight", "adj": ["Ashen", "Grey", "Oathless"], "family": "Humanoid", "variant": true,
		"lore": "A duelist who lost a fight to the Sealed Gate and was kept as its warden.",
		"deep": "Ashen knights remember every duel they ever lost. Defeat one and become a memory."},
	"wolf_blood": {"name": "Blood Wolf", "adj": ["Crimson", "Scarlet", "Feral", "Howling"], "family": "Beast", "variant": true,
		"lore": "Wolves of the Crimson Briar whose coats are stained with red thorn-sap.",
		"deep": "A blood wolf never licks its wounds. It waits for the briars to mend them."},
	"wolf_astral": {"name": "Star Wolf", "adj": ["Lunar", "Starlit", "Silver", "Celestial"], "family": "Beast", "variant": true,
		"lore": "Astral wolves that run across the night sky and come down only to hunt.",
		"deep": "When a star wolf howls, shooting stars fall in the direction it points."},
	"hound_void": {"name": "Void Hound", "adj": ["Abyssal", "Null", "Starless", "Rift"], "family": "Beast", "variant": true,
		"lore": "Hounds bred at the edge of the Obsidian Rift to track runaway souls.",
		"deep": "Their bark makes no sound at all; it takes the sound out of the room instead."},
	"specter_gold": {"name": "Gilded Specter", "adj": ["Golden", "Crowned", "Tithe", "Radiant"], "family": "Spirit", "variant": true,
		"lore": "Spirits of treasurers and tax-collectors who still audit the Astral Vault.",
		"deep": "Toss a coin on the floor and a gilded specter will stop fighting to count it."},
	"skull_void": {"name": "Nullflame Skull", "adj": ["Violet", "Darkfire", "Eclipse", "Rift"], "family": "Undead", "variant": true,
		"lore": "Flameskulls steeped in eclipse fire that burns away memory instead of bone.",
		"deep": "Stare into a nullflame skull too long and you forget why you drew your sword."},
	"wizard_astral": {"name": "Starweaver", "adj": ["Astral", "Cosmic", "Constellation", "Vigil"], "family": "Arcane", "variant": true,
		"lore": "Astrologer-mages who mapped the stars until the stars mapped them back.",
		"deep": "Their robes are woven from telescope glass and old prophecies."},
	"demon_frost": {"name": "Glacier Fiend", "adj": ["Hoarfrost", "Permafrost", "Cryo", "Rime"], "family": "Demon", "variant": true,
		"lore": "Winged fiends frozen inside the Frostfire Bastion for a thousand winters.",
		"deep": "Every wingbeat showers the arena in razor-sharp sleet."},
	"thing_crystal": {"name": "Prism Lurker", "adj": ["Crystalline", "Refracted", "Quartz", "Faceted"], "family": "Beast", "variant": true,
		"lore": "Bog lurkers that crawled through crystal caves until their mud turned to quartz.",
		"deep": "Hit a prism lurker with a lantern beam and it splits into seven angry rainbows."},
	"angel_solar": {"name": "Solar Seraph", "adj": ["Sunforged", "Blazing", "Aureole", "Noon"], "family": "Celestial", "variant": true,
		"lore": "Seraphim of the Solar Citadel who never close their six burning eyes.",
		"deep": "They consider shade a personal insult and burn it away on sight."},
	"nightmare_blood": {"name": "Bloodmare", "adj": ["Crimson", "Dreadhoof", "Slaughter", "War"], "family": "Spirit", "variant": true,
		"lore": "War-steeds from ancient battlefields that still charge at the sound of steel.",
		"deep": "Their iron shoes leave sparks on stone, mud, and water alike."},
	"ghost_emerald": {"name": "Jade Wisp", "adj": ["Emerald", "Verdant", "Alchemical", "Beryl"], "family": "Spirit", "variant": true,
		"lore": "Ghosts of alchemists who drank their own emerald elixir and floated away.",
		"deep": "They mutter formulas in their sleep. Half of them actually work."},
	"skeleton_void": {"name": "Abyssal Boneguard", "adj": ["Void-bleached", "Obsidian", "Rift", "Null"], "family": "Undead", "variant": true,
		"lore": "Skeletons whose marrow was replaced by pure void-glass in the deep rifts.",
		"deep": "Strike their ribs and they chime like a cathedral bell at midnight."},
	"cat_frost": {"name": "Snowlynx", "adj": ["Blizzard", "Ice-claw", "Silent", "Tundra"], "family": "Beast", "variant": true,
		"lore": "Frost-furred ruin cats that stalk the Starlit Peaks without breaking the crust.",
		"deep": "A snowlynx purrs like cracking river ice right before it pounces."},
	"beast_solar": {"name": "Sunhorn Behemoth", "adj": ["Solar", "Molten-horned", "Aureolin", "Titan"], "family": "Demon", "variant": true,
		"lore": "Colossal beasts harnessed to pull the sun-chariots of the old citadel.",
		"deep": "The chariots rusted away ages ago, so the behemoths pull mountains instead."},
	"ghoul_void": {"name": "Eclipse Ghoul", "adj": ["Shadow-fed", "Umbral", "Dusk", "Starving"], "family": "Undead", "variant": true,
		"lore": "Ghouls that feast on cast shadows during the Eternal Eclipse.",
		"deep": "If an eclipse ghoul eats your shadow, you feel slightly lighter for a week."},
	"spider_frost": {"name": "Rimeweaver", "adj": ["Icicle", "Frostweb", "Glaze", "Winter"], "family": "Beast", "variant": true,
		"lore": "Spiders that spin webs of frozen dew across the rafters of the Sunken Reliquary.",
		"deep": "Their silk never melts, even when held over a forge fire."},
	"phantom_gold": {"name": "Sovereign Shade", "adj": ["Gilded", "Imperial", "Regal", "Crowned"], "family": "Spirit", "variant": true,
		"lore": "Shades of deposed emperors who still issue decrees to empty halls.",
		"deep": "Nobody obeys their decrees, which only makes them shriek louder."},
	"wraith_void": {"name": "Singularity Wraith", "adj": ["Event-horizon", "Gravitic", "Null", "Bent"], "family": "Spirit", "variant": true,
		"lore": "Wraiths twisted around a tiny speck of collapsed star-matter.",
		"deep": "Arrows fired near them curve slightly toward their hearts."},
	"snake_flame": {"name": "Cinder Viper", "adj": ["Magma", "Ash-fang", "Kindled", "Brimstone"], "family": "Beast", "variant": true,
		"lore": "Vipers that coil inside cooling forge slag and spit liquid cinders.",
		"deep": "Blacksmiths prize their shed fangs for etching runes into steel."},
	"bird_solar": {"name": "Suncrest Hawk", "adj": ["Radiant", "Golden-winged", "Zenith", "Daybreak"], "family": "Beast", "variant": true,
		"lore": "Hawks that nest on the highest spires where the clouds never reach.",
		"deep": "A single suncrest feather stays warm through the coldest winter night."},
}

## Biome rules: small, readable twists. Numbers feed StageVariety.combat_profile (hp/armor stay
## inside the normal difficulty band) and GameState (tap/crit/burn/strike effects).
const RULES := {
	"none": {"name": "Calm Woods", "desc": "No twist. Learn the ropes."},
	"regen": {"name": "Bog Mending", "desc": "Foes regenerate 1% HP per second.", "regen": 0.01, "gold": 1.08},
	"hide": {"name": "Thick Hides", "desc": "Foes have +10% armor.", "armor": 0.10, "gold": 1.08},
	"thorns": {"name": "Thorned Foes", "desc": "Taps deal 10% less damage.", "thorns": 0.10, "gold": 1.06},
	"gold": {"name": "Golden Hoard", "desc": "+20% gold, but foes have +15% HP.", "hp": 1.15, "gold": 1.20},
	"fog": {"name": "Mistveil", "desc": "Crit chance -3%, but crits hit 50% harder.", "crit_add": -0.03, "crit_mult": 1.5},
	"holy": {"name": "Hallowed Ground", "desc": "Taps deal 20% more damage; heroes 5% less.", "tap": 1.20, "dps": 0.95},
	"burn": {"name": "Searing Heat", "desc": "Foes burn for 0.8% of max HP per second.", "burn": 0.008},
	"echo": {"name": "Echoing Dark", "desc": "Every 10th tap strikes five times.", "echo": 10},
	"storm": {"name": "Lightning Call", "desc": "Every 8 s lightning deals 2 s of hero DPS.", "strike_every": 8.0, "strike_secs": 2.0},
	"frenzy": {"name": "Frenzied", "desc": "Foes strike 25% faster; +10% gold.", "enemy_speed": 1.25, "gold": 1.10},
	"chill": {"name": "Bitter Cold", "desc": "Bosses' timers run 10% slower (more time).", "boss_time": 1.10},
	"tide": {"name": "Turning Tide", "desc": "Hero DPS swells and ebbs by 15% every 10 s.", "tide": 0.15},
	"void": {"name": "Void Tithe", "desc": "Foes have +8% armor and thorns; +25% gold.", "armor": 0.08, "thorns": 0.08, "gold": 1.25},
}

## Boss mechanics (see GameState "boss mechanics"):
##   weak  - a glowing weak point appears on the body; taps on it deal 3x.
##   shield- a ward worth 12% of max HP; hero attacks do half to it, taps 1.5x. Breaking it stuns.
##   slam  - a telegraphed heavy blow every 12 s; 5 taps in the 2.5 s wind-up interrupt it.
##   enrage- an enrage clock per phase; at zero the boss attacks 25% faster.
const MECHANICS := {
	"weak": {"name": "Weak Point", "hint": "Tap the glowing weak point for triple damage."},
	"shield": {"name": "Ward", "hint": "Break the ward with taps to stun the boss."},
	"slam": {"name": "Heavy Blow", "hint": "Tap fast during the wind-up to interrupt the blow."},
	"enrage": {"name": "Enrage Clock", "hint": "Win the phase before the clock runs out."},
}

## The Journey. bg = backdrop art id; roster = normal foes (cycled per wave); lt = lieutenant art
## (stage 10 boss); boss = biome boss (stage 20) with mechanics per phase (3 phases, entered at
## 100% / 66% / 33% HP); rule = RULES key.
const BIOMES := [
	{"id": "forest", "name": "Whispering Forest", "bg": "forest", "accent": Color(0.35, 0.75, 0.35), "rule": "none",
	 "roster": ["forest", "spider", "forest", "bird"], "lt": "forest", "lt_title": "Pack Alpha",
	 "boss": {"name": "Grimfang", "title": "the Pack Alpha", "art": "forest", "phases": [[], ["slam"], ["slam"]],
		"lore": "Grimfang has led the pack for nine winters. Every winter, one fewer wolf follows."},
	 "intro": "Snow under black pines, and something howling just out of the lantern's reach."},
	{"id": "mire", "name": "Mire of Echoes", "bg": "swamp", "accent": Color(0.45, 0.65, 0.35), "rule": "regen",
	 "roster": ["swamp", "spider_venom", "ice", "swamp"], "lt": "spider_venom", "lt_title": "Brood Mother",
	 "boss": {"name": "Old Fenna", "title": "the Drowned Matron", "art": "thing_rot", "phases": [["shield"], [], ["shield"]],
		"lore": "Fenna fell into the Mire a hundred years ago. The Mire has been apologising ever since."},
	 "intro": "The bog repeats your footsteps back to you, a little late."},
	{"id": "ember_wood", "name": "Ember Wood", "bg": "autumn", "accent": Color(0.95, 0.60, 0.25), "rule": "burn",
	 "roster": ["amber", "ghoul_rot", "forest", "amber"], "lt": "ghoul_rot", "lt_title": "Pyre Keeper",
	 "boss": {"name": "Kindle", "title": "Lord of Ash Leaves", "art": "amber", "phases": [["weak"], ["weak"], ["weak", "slam"]],
		"lore": "Kindle was the woodcutter who started the fire. He has been trying to put it out with himself."},
	 "intro": "An autumn that never ends, because the leaves are always on fire."},
	{"id": "rocky_pass", "name": "Rocky Pass", "bg": "desert", "accent": Color(0.95, 0.75, 0.25), "rule": "hide",
	 "roster": ["desert", "lizard", "snake", "desert"], "lt": "snake", "lt_title": "Pit Matriarch",
	 "boss": {"name": "Scorchmaw", "title": "the Hound Packmaster", "art": "desert", "phases": [["slam"], ["enrage"], ["slam", "enrage"]],
		"lore": "Scorchmaw's kennel burned down with him inside. He did not seem to mind."},
	 "intro": "Red stone, dry wind and the smell of singed fur."},
	{"id": "hollow_town", "name": "Hollow Town", "bg": "ice", "accent": Color(0.55, 0.85, 1.00), "rule": "chill",
	 "roster": ["ice", "ghost_pale", "neon", "ice"], "lt": "ghost_pale", "lt_title": "Night Watch",
	 "boss": {"name": "Ysra", "title": "the Frost Wraith", "art": "ice", "phases": [["weak"], ["shield"], ["weak", "shield"]],
		"lore": "Ysra froze the town to keep it exactly as it was on her wedding night."},
	 "intro": "Every window is lit, and every house is empty."},
	{"id": "cemetery", "name": "Silent Cemetery", "bg": "blood", "accent": Color(0.70, 0.80, 0.55), "rule": "none",
	 "roster": ["dungeon", "skeleton_clothed", "ghost_pale", "dungeon"], "lt": "skeleton_clothed", "lt_title": "Grave Sergeant",
	 "boss": {"name": "Sir Rattlebone", "title": "the Gilded Dead", "art": "skeleton_gilded", "phases": [["shield"], ["slam"], ["shield", "slam"]],
		"lore": "Sir Rattlebone was buried with his sword, his gold and his opinion of himself."},
	 "intro": "The graves are fresh. The dead in them are not."},
	{"id": "mistveil", "name": "Mistveil Wilds", "bg": "mist", "accent": Color(0.55, 0.80, 0.75), "rule": "fog",
	 "roster": ["phantom", "wraith", "wolf_shadow", "phantom"], "lt": "wolf_shadow", "lt_title": "Mist Stalker",
	 "boss": {"name": "Mourne", "title": "the Veiled", "art": "phantom", "phases": [["weak"], ["enrage"], ["weak", "enrage"]],
		"lore": "Mourne's veil hides a face that every traveller recognises as someone they lost."},
	 "intro": "The trees are old, the mist is older, and the shapes in it are watching."},
	{"id": "hellcat_ruins", "name": "Hellcat Ruins", "bg": "ruins", "accent": Color(0.95, 0.45, 0.30), "rule": "frenzy",
	 "roster": ["ruins", "castle", "snake", "ruins"], "lt": "castle", "lt_title": "Ruin Hexer",
	 "boss": {"name": "Bastra", "title": "Queen of the Ruins", "art": "ruins", "phases": [["slam"], ["weak"], ["slam", "weak"]],
		"lore": "Bastra has spent eight of her nine lives. She is very careful with the last one."},
	 "intro": "The town burned years ago. The cats stayed."},
	{"id": "duskmount", "name": "Duskmount", "bg": "dusk", "accent": Color(0.85, 0.55, 0.75), "rule": "chill",
	 "roster": ["wolf_shadow", "hound_frost", "bird", "wolf_shadow"], "lt": "hound_frost", "lt_title": "Rime Tracker",
	 "boss": {"name": "Fenrath", "title": "Elder of Wolves", "art": "wolf_shadow", "phases": [["enrage"], ["slam"], ["slam", "enrage"]],
		"lore": "Fenrath is the grandsire of every wolf in the Realm and is disappointed in most of them."},
	 "intro": "Two moons over the mountains, and the pines breathe frost."},
	{"id": "gothic_keep", "name": "Gothic Keep", "bg": "castle", "accent": Color(0.70, 0.65, 0.85), "rule": "hide",
	 "roster": ["castle", "wizard_blood", "skeleton_clothed", "castle"], "lt": "wizard_blood", "lt_title": "Blood Magister",
	 "boss": {"name": "Malchior", "title": "the Archsorcerer", "art": "wizard_blood", "phases": [["shield"], ["weak"], ["shield", "weak"]],
		"lore": "Malchior sealed the keep's gates from the inside and lost the key on purpose."},
	 "intro": "Banners still hang in the great hall, for a king nobody remembers."},
	{"id": "deepdark", "name": "Deepdark Caverns", "bg": "cavern", "accent": Color(0.60, 0.55, 0.80), "rule": "echo",
	 "roster": ["spider", "lizard", "spider_venom", "snake"], "lt": "spider", "lt_title": "Silk Hunter",
	 "boss": {"name": "Silkmaw", "title": "Queen of Webs", "art": "spider_venom", "phases": [["shield"], ["enrage"], ["shield", "enrage"]],
		"lore": "Silkmaw's web stretches through every cave in the Realm. She feels every step."},
	 "intro": "Your lantern finds webs, and the webs find you."},
	{"id": "molten_gullet", "name": "Molten Gullet", "bg": "lava", "accent": Color(1.00, 0.45, 0.20), "rule": "burn",
	 "roster": ["volcano", "lizard_ember", "skull_soul", "volcano"], "lt": "skull_soul", "lt_title": "Soul Kiln",
	 "boss": {"name": "Ignar", "title": "Skull of the Forge", "art": "volcano", "phases": [["weak"], ["enrage"], ["weak", "enrage"]],
		"lore": "Ignar was the master smith. His skull still glows at the exact heat for tempering steel."},
	 "intro": "The ground is a river and the river is fire."},
	{"id": "ember_caldera", "name": "Ember Caldera", "bg": "volcano", "accent": Color(1.00, 0.40, 0.15), "rule": "frenzy",
	 "roster": ["desert", "demon_ember", "volcano", "desert"], "lt": "demon_ember", "lt_title": "Kiln Fiend",
	 "boss": {"name": "Belloth", "title": "the Ember Fiend", "art": "demon_ember", "phases": [["slam"], ["shield"], ["slam", "shield"]],
		"lore": "Belloth fell from the Void into the caldera and declared himself its king. Nobody objected; it was hot."},
	 "intro": "Ash falls like snow, and the snow is warm."},
	{"id": "sealed_gate", "name": "Sealed Gate", "bg": "gate", "accent": Color(0.75, 0.70, 0.50), "rule": "hide",
	 "roster": ["skeleton_clothed", "skeleton_gilded", "ghoul_blue", "skeleton_clothed"], "lt": "skeleton_gilded", "lt_title": "Gate Herald",
	 "boss": {"name": "The Ashen Warden", "title": "Keeper of the Gate", "art": "knight_ash", "phases": [["shield"], ["slam"], ["shield", "slam", "weak"]],
		"lore": "The Warden lost a duel at this gate long ago, and the gate kept him."},
	 "intro": "A door of stone, shut for a thousand years. Something is knocking from the inside."},
	{"id": "old_dungeon", "name": "Old Dark Dungeon", "bg": "dungeon", "accent": Color(0.55, 0.65, 0.95), "rule": "regen",
	 "roster": ["dungeon", "ghoul_blue", "phantom", "dungeon"], "lt": "ghoul_blue", "lt_title": "Brazier Ghoul",
	 "boss": {"name": "Ossuar", "title": "Lord of the Crypt", "art": "dungeon", "phases": [["slam"], ["weak"], ["shield", "weak"]],
		"lore": "Ossuar built the dungeon, then the dungeon built him a throne of everyone he put there."},
	 "intro": "Blue braziers, cold chains and the drip of water that never reaches the floor."},
	{"id": "drowned_yard", "name": "Drowned Shipyard", "bg": "sunken", "accent": Color(0.40, 0.65, 0.90), "rule": "tide",
	 "roster": ["wraith", "ice", "snake", "wraith"], "lt": "wraith", "lt_title": "Tide Widow",
	 "boss": {"name": "Grumhollow", "title": "the Drowned King", "art": "swamp", "phases": [["shield"], ["enrage"], ["shield", "slam"]],
		"lore": "Grumhollow sank his own fleet so no one could leave his kingdom. It worked."},
	 "intro": "Ships lie on the sea floor like sleeping beasts, and some of them are."},
	{"id": "wyrm_hoard", "name": "Wyrm's Hoard", "bg": "hoard", "accent": Color(1.00, 0.80, 0.30), "rule": "gold",
	 "roster": ["lizard_ember", "snake", "skull_soul", "lizard"], "lt": "snake", "lt_title": "Hoard Serpent",
	 "boss": {"name": "Vyrnax", "title": "the Hoard Wyrm", "art": "dragon", "phases": [["slam"], ["weak", "slam"], ["weak", "enrage"]],
		"lore": "Vyrnax has slept on this gold for three hundred years. He is a light sleeper."},
	 "intro": "A cave of gold so deep the coins have their own weather."},
	{"id": "illusion_fort", "name": "Fort of Illusion", "bg": "fort", "accent": Color(0.85, 0.30, 0.35), "rule": "fog",
	 "roster": ["crimson_knight", "castle", "skeleton_clothed", "crimson_knight"], "lt": "crimson_knight", "lt_title": "Duel Master",
	 "boss": {"name": "Lord Carmine", "title": "the Crimson Knight", "art": "crimson_knight", "phases": [["weak"], ["shield"], ["weak", "shield", "slam"]],
		"lore": "Carmine believes he is the hero of this story. He fights like it, too."},
	 "intro": "The fort shimmers. Half its towers are real; nobody knows which half."},
	{"id": "church_ash", "name": "Church of Ash", "bg": "crystal", "accent": Color(0.75, 0.55, 0.95), "rule": "holy",
	 "roster": ["sky", "crystal", "ghoul_blue", "crystal"], "lt": "crystal", "lt_title": "Midnight Steed",
	 "boss": {"name": "Nyxa", "title": "Mother of Nightmares", "art": "nightmare_pale", "phases": [["enrage"], ["slam"], ["slam", "enrage", "weak"]],
		"lore": "Nyxa was the church's first bad dream. She has been breeding them in the bell tower."},
	 "intro": "Stained glass throws coloured light on pews where nothing living sits."},
	{"id": "storm_spire", "name": "Storm Spire", "bg": "sky", "accent": Color(0.60, 0.85, 1.00), "rule": "storm",
	 "roster": ["sky", "angel_fallen", "bird", "sky"], "lt": "angel_fallen", "lt_title": "Grey Herald",
	 "boss": {"name": "Auriel", "title": "Storm Herald", "art": "sky", "phases": [["shield"], ["weak"], ["shield", "weak", "enrage"]],
		"lore": "Auriel tests every climber with one question. Nobody has heard it over the thunder."},
	 "intro": "Above the clouds, the lightning is close enough to touch."},
	{"id": "shattered_cliffs", "name": "Shattered Cliffs", "bg": "cliffs", "accent": Color(0.55, 0.60, 0.95), "rule": "storm",
	 "roster": ["bird", "angel_fallen", "wraith", "bird"], "lt": "bird", "lt_title": "Cliff Sovereign",
	 "boss": {"name": "Seraphiel", "title": "the Fallen", "art": "angel_fallen", "phases": [["weak"], ["enrage"], ["weak", "enrage", "slam"]],
		"lore": "Seraphiel failed the Storm Spire's test and broke the cliffs when she landed."},
	 "intro": "Islands of rock hang over a violet sea, and the wind sings through the cracks."},
	{"id": "junk_wastes", "name": "Junk Wastes", "bg": "neon", "accent": Color(0.70, 0.90, 0.50), "rule": "thorns",
	 "roster": ["neon", "ghoul_rot", "skull_soul", "neon"], "lt": "skull_soul", "lt_title": "Scrap Saint",
	 "boss": {"name": "Mother Tallow", "title": "the Lantern Warden", "art": "neon", "phases": [["shield"], ["enrage"], ["shield", "enrage", "weak"]],
		"lore": "Mother Tallow keeps a lantern lit for every lost thing in the Wastes. It is very bright here."},
	 "intro": "Mountains of broken things, and ghosts sorting through them."},
	{"id": "lantern_town", "name": "Lantern Town", "bg": "amber", "accent": Color(1.00, 0.75, 0.40), "rule": "gold",
	 "roster": ["amber", "neon", "castle", "ghoul_rot"], "lt": "neon", "lt_title": "Lamplighter",
	 "boss": {"name": "Ashgrin", "title": "the Undying Ghoul", "art": "ghoul_rot", "phases": [["slam"], ["shield"], ["slam", "shield", "weak"]],
		"lore": "Ashgrin has been killed eleven times. The town holds a festival each time."},
	 "intro": "Warm windows, cobbled streets and a curfew nobody explains."},
	{"id": "living_abyss", "name": "Living Abyss", "bg": "flesh", "accent": Color(0.95, 0.30, 0.35), "rule": "regen",
	 "roster": ["blood", "beast_frost", "void", "blood"], "lt": "beast_frost", "lt_title": "Rimehorn",
	 "boss": {"name": "Skarnoth", "title": "the Behemoth", "art": "blood", "phases": [["shield"], ["slam", "enrage"], ["shield", "slam", "enrage"]],
		"lore": "Skarnoth is not in the Abyss. Skarnoth is the part of the Abyss that learned to walk."},
	 "intro": "The walls breathe. The floor has a pulse."},
	{"id": "void_expanse", "name": "Void Expanse", "bg": "void", "accent": Color(0.75, 0.30, 0.95), "rule": "void",
	 "roster": ["void", "demon_ember", "dragon_abyss", "void"], "lt": "dragon_abyss", "lt_title": "Starless Wyrm",
	 "boss": {"name": "Azrakel", "title": "Void Demon", "art": "void", "phases": [["weak", "shield"], ["slam", "enrage"], ["weak", "shield", "slam", "enrage"]],
		"lore": "Azrakel is the hunger at the end of every story. Beat him, and the story starts again."},
	 "intro": "The graveyard at the end of the world, under a sky with no stars left."},
	{"id": "crimson_briar", "name": "Crimson Briar", "bg": "autumn", "accent": Color(0.90, 0.25, 0.35), "rule": "thorns",
	 "roster": ["wolf_blood", "spider_venom", "nightmare_blood", "wolf_blood"], "lt": "nightmare_blood", "lt_title": "Briar Stallion",
	 "boss": {"name": "Thornqueen Vespera", "title": "Matron of Briars", "art": "wolf_blood", "phases": [["weak"], ["slam"], ["weak", "slam", "enrage"]],
		"lore": "Vespera planted a single blood-rose in the woods. Now the woods belong to the rose."},
	 "intro": "Red brambles arch overhead like cathedral ribs, dripping with sweet iron."},
	{"id": "frostfire_bastion", "name": "Frostfire Bastion", "bg": "ice", "accent": Color(0.45, 0.80, 1.00), "rule": "chill",
	 "roster": ["demon_frost", "hound_frost", "spider_frost", "demon_frost"], "lt": "spider_frost", "lt_title": "Rime Spinner",
	 "boss": {"name": "Cryovax", "title": "the Frostfire Archfiend", "art": "demon_frost", "phases": [["shield"], ["weak"], ["shield", "weak", "slam"]],
		"lore": "Cryovax burns with a fire so cold it freezes the forge-hammers mid-swing."},
	 "intro": "Blue flames dance atop battlements of black glacier ice."},
	{"id": "sunken_reliquary", "name": "Sunken Reliquary", "bg": "sunken", "accent": Color(0.30, 0.85, 0.75), "rule": "tide",
	 "roster": ["thing_crystal", "ghost_emerald", "wraith", "thing_crystal"], "lt": "ghost_emerald", "lt_title": "Relic Alchemist",
	 "boss": {"name": "Nereus", "title": "Keeper of Drowned Vows", "art": "thing_crystal", "phases": [["shield"], ["enrage"], ["shield", "slam", "enrage"]],
		"lore": "Nereus guards a vault of oaths thrown into the sea by sailors who survived the storm."},
	 "intro": "Vaulted marble halls beneath the tide, lit by emerald alchemy globes."},
	{"id": "astral_vault", "name": "Astral Vault", "bg": "crystal", "accent": Color(0.95, 0.80, 0.35), "rule": "gold",
	 "roster": ["specter_gold", "phantom_gold", "wizard_astral", "specter_gold"], "lt": "phantom_gold", "lt_title": "Imperial Auditor",
	 "boss": {"name": "Aurelius", "title": "the Gilded Sovereign", "art": "phantom_gold", "phases": [["weak"], ["shield", "slam"], ["weak", "shield", "slam"]],
		"lore": "Aurelius weighed his soul against his treasury and found the treasury heavier."},
	 "intro": "Columns of starlit quartz hold up a ceiling of spinning golden astrolabes."},
	{"id": "cinder_foundry", "name": "Cinder Foundry", "bg": "lava", "accent": Color(1.00, 0.50, 0.20), "rule": "burn",
	 "roster": ["snake_flame", "lizard_ember", "volcano", "snake_flame"], "lt": "snake_flame", "lt_title": "Slag Coil",
	 "boss": {"name": "Vulcanis", "title": "Serpent of the Crucible", "art": "snake_flame", "phases": [["slam"], ["weak", "enrage"], ["weak", "slam", "enrage"]],
		"lore": "Vulcanis coiled around the Realm's first anvil and hatched from its heat."},
	 "intro": "Great iron ladles pour rivers of white-hot slag across the stone."},
	{"id": "starlit_peaks", "name": "Starlit Peaks", "bg": "dusk", "accent": Color(0.65, 0.75, 1.00), "rule": "echo",
	 "roster": ["wolf_astral", "cat_frost", "bird_solar", "wolf_astral"], "lt": "cat_frost", "lt_title": "Peak Stalker",
	 "boss": {"name": "Celestia", "title": "the Star-Wolf Matriarch", "art": "wolf_astral", "phases": [["enrage"], ["weak", "slam"], ["weak", "slam", "enrage"]],
		"lore": "Celestia howls once at dusk, and every constellation shifts by a hair."},
	 "intro": "Snowfields so high the stars seem to roll along the mountain ridges."},
	{"id": "solar_citadel", "name": "Solar Citadel", "bg": "sky", "accent": Color(1.00, 0.85, 0.30), "rule": "holy",
	 "roster": ["angel_solar", "beast_solar", "bird_solar", "angel_solar"], "lt": "beast_solar", "lt_title": "Chariotbreaker",
	 "boss": {"name": "Solarius", "title": "Archon of the Zenith", "art": "angel_solar", "phases": [["shield"], ["weak", "slam"], ["shield", "weak", "slam", "enrage"]],
		"lore": "Solarius keeps the noon sun chained to the spire so night can never climb it."},
	 "intro": "Gold-leaf parapets blazing above a sea of thunderheads."},
	{"id": "obsidian_rift", "name": "Obsidian Rift", "bg": "cavern", "accent": Color(0.65, 0.40, 0.95), "rule": "hide",
	 "roster": ["hound_void", "skeleton_void", "skull_void", "hound_void"], "lt": "skeleton_void", "lt_title": "Rift Praetor",
	 "boss": {"name": "Vorath", "title": "Hound of the Event Horizon", "art": "hound_void", "phases": [["slam"], ["shield", "enrage"], ["shield", "slam", "enrage"]],
		"lore": "Vorath bit a hole in the floor of the cavern, and the sky fell through it."},
	 "intro": "Chasms of black volcanic glass reflecting a sky that isn't there."},
	{"id": "eclipse_sanctum", "name": "Eclipse Sanctum", "bg": "fort", "accent": Color(0.80, 0.35, 0.85), "rule": "fog",
	 "roster": ["ghoul_void", "wizard_astral", "skull_void", "ghoul_void"], "lt": "wizard_astral", "lt_title": "Eclipse Seer",
	 "boss": {"name": "Astrophel", "title": "the Starweaver Pontiff", "art": "wizard_astral", "phases": [["weak", "shield"], ["slam"], ["weak", "shield", "slam", "enrage"]],
		"lore": "Astrophel predicted the end of the world three times, and was annoyed each time it missed."},
	 "intro": "A black sun hangs motionless between the twin towers of the sanctum."},
	{"id": "eternal_crucible", "name": "Eternal Crucible", "bg": "void", "accent": Color(0.95, 0.45, 0.95), "rule": "void",
	 "roster": ["wraith_void", "dragon_abyss", "angel_solar", "wraith_void"], "lt": "wraith_void", "lt_title": "Singularity Choir",
	 "boss": {"name": "Eternus", "title": "Sovereign of the Crucible", "art": "wraith_void", "phases": [["weak", "shield"], ["slam", "enrage"], ["weak", "shield", "slam", "enrage"]],
		"lore": "Eternus is the final law at the 700th threshold. Beyond him, the Realm begins anew."},
	 "intro": "Where every road, ember, and star converges at the edge of eternity."},
]

## Warlords (balance.json warlord_every = 50): stages 50, 150, 250... meet a roaming Warlord;
## stages 100, 200... are the biome boss in Warlord form (all mechanics, Warlord HP).
const WARLORDS := [
	{"name": "Umbrath", "title": "the Abyssal Wyrm", "art": "dragon_abyss", "phases": [["slam"], ["weak", "enrage"], ["weak", "slam", "enrage"]],
	 "lore": "Umbrath swallowed a star once. It is still in there, and it is not happy."},
	{"name": "The Ashen King", "title": "Oathbreaker", "art": "knight_ash", "phases": [["shield"], ["weak", "slam"], ["shield", "weak", "slam"]],
	 "lore": "He broke every oath he swore. The last one was to stay dead."},
	{"name": "Rimehorn", "title": "the Glacier Behemoth", "art": "beast_frost", "phases": [["shield"], ["slam"], ["shield", "slam", "enrage"]],
	 "lore": "Rimehorn walked out of a glacier one spring, very angry about the thaw."},
	{"name": "The Pale Rider's Steed", "title": "Warlord", "art": "nightmare_pale", "phases": [["enrage"], ["weak"], ["weak", "enrage", "slam"]],
	 "lore": "Its rider fell off three centuries ago. The steed has not noticed."},
	{"name": "Infernus", "title": "Lord of Cinders", "art": "demon_ember", "phases": [["weak"], ["shield", "slam"], ["weak", "shield", "enrage"]],
	 "lore": "Infernus collects the last embers of every hearth that goes cold."},
	{"name": "Helios", "title": "the Sunhorn Titan", "art": "beast_solar", "phases": [["shield", "slam"], ["weak", "enrage"], ["shield", "weak", "slam", "enrage"]],
	 "lore": "Helios dragged a fallen sun out of the sea and wore its corona as a crown."},
	{"name": "Nocturne", "title": "the Eclipse Sovereign", "art": "nightmare_blood", "phases": [["weak", "enrage"], ["shield", "slam"], ["weak", "shield", "slam", "enrage"]],
	 "lore": "Wherever Nocturne gallops, noon turns to midnight for a league behind his hooves."},
]

## Elite affixes. Normal foes become elite at 1 in 10 spawns from stage 16 (never on the first
## wave of a stage). hp/armor stay inside a fair band; elites pay 2.2x gold.
const ELITE_FROM_STAGE := 16
const ELITE_EVERY := 10
const ELITE_GOLD := 2.2
const AFFIXES := {
	"armored": {"name": "Armored", "desc": "+25% armor", "hp": 1.25, "armor": 0.25, "tint": Color(0.75, 0.85, 1.0)},
	"regenerating": {"name": "Regenerating", "desc": "Heals 3% HP per second", "hp": 1.3, "regen": 0.03, "tint": Color(0.7, 1.0, 0.7)},
	"enraged": {"name": "Enraged", "desc": "Strikes twice as fast", "hp": 1.35, "speed": 2.0, "tint": Color(1.0, 0.6, 0.55)},
	"splitting": {"name": "Splitting", "desc": "Splits in two when slain", "hp": 1.0, "split": 0.4, "tint": Color(1.0, 0.9, 0.55)},
}
const AFFIX_ORDER := ["armored", "regenerating", "enraged", "splitting"]

static func _idiv(a: int, b: int) -> int:
	return floori(float(a) / float(b))

static func biome_index(stage: int) -> int:
	return _idiv(maxi(stage, 1) - 1, BIOME_LEN) % BIOMES.size()

static func biome(stage: int) -> Dictionary:
	return BIOMES[biome_index(stage)]

static func biome_by_id(id: String) -> Dictionary:
	for b in BIOMES:
		if str(b.id) == id:
			return b
	return {}

## Realm tier: 1 for the first 500 stages, 2 for the next 500, and so on.
static func realm_tier(stage: int) -> int:
	return 1 + _idiv(maxi(stage, 1) - 1, JOURNEY_STAGES)

static func stage_in_biome(stage: int) -> int:
	return (maxi(stage, 1) - 1) % BIOME_LEN + 1

static func is_biome_boss(stage: int) -> bool:
	return stage > 0 and stage % BIOME_LEN == 0

static func is_first_of_biome(stage: int) -> bool:
	return stage_in_biome(stage) == 1

static func rule(stage: int) -> Dictionary:
	var r: Dictionary = RULES.get(str(biome(stage).rule), RULES["none"])
	return r

static func rule_id(stage: int) -> String:
	return str(biome(stage).rule)

static func species(mid: String) -> Dictionary:
	return SPECIES.get(mid, SPECIES["dungeon"])

## Normal foe art for a stage + wave: the biome roster in order, shifted per stage so a stage
## shows two or three different species.
static func monster_for(stage: int, wave: int) -> String:
	var r: Array = biome(stage).roster
	return str(r[(stage + wave) % r.size()])

static func monster_name(mid: String, seed: int) -> String:
	var sp: Dictionary = species(mid)
	var adj: Array = sp.adj
	var nm: String = str(sp.name)
	var k: int = absi(seed * 3) % adj.size()
	# Never repeat a word the name already has ("Venom Venom Spider", "Night Nightmare")
	for t in adj.size():
		var a: String = str(adj[(k + t) % adj.size()])
		if not nm.to_lower().contains(a.to_lower()):
			return "%s %s" % [a, nm]
	return nm

## Boss record for a boss stage: {kind, name, title, art, phases, lore}.
## kind: "lieutenant" (stage 10 of a biome), "biome" (stage 20), "warlord" (50, 150, ...),
## "warlord_biome" (100, 200, ...: the biome boss with every mechanic in every phase).
static func boss_for(stage: int, warlord_every: int = 50) -> Dictionary:
	var b: Dictionary = biome(stage)
	var warlord: bool = warlord_every > 0 and stage % warlord_every == 0
	if is_biome_boss(stage):
		var bb: Dictionary = (b.boss as Dictionary).duplicate(true)
		bb["kind"] = "biome"
		if warlord:
			bb["kind"] = "warlord_biome"
			var all: Array = []
			for ph in bb.phases:
				for m in ph:
					if not all.has(m):
						all.append(m)
			bb["phases"] = [all.slice(0, 2), all, all]
		return bb
	if warlord:
		var w: Dictionary = (WARLORDS[_idiv(stage, warlord_every * 2) % WARLORDS.size()] as Dictionary).duplicate(true)
		w["kind"] = "warlord"
		return w
	var lt_art: String = str(b.lt)
	return {"kind": "lieutenant", "name": monster_name(lt_art, stage), "title": str(b.lt_title), "art": lt_art,
		"phases": [[], [MECHANICS.keys()[biome_index(stage) % 4]]],
		"lore": "A %s that rose above the rest of %s." % [str(species(lt_art).name).to_lower(), str(b.name)]}

static func boss_display_name(bd: Dictionary) -> String:
	if str(bd.get("kind", "")) == "lieutenant":
		return "%s, %s" % [str(bd.name), str(bd.title)]
	return "%s, %s" % [str(bd.name), str(bd.title)]

## Elite affix for a normal spawn ("" = not elite). Deterministic per stage/wave so tests and
## the sim agree; wave 0 is never elite.
static func elite_affix(stage: int, wave: int) -> String:
	if stage < ELITE_FROM_STAGE or wave <= 0:
		return ""
	var h: int = absi((stage * 7919 + wave * 104729) % 1000)
	if h % ELITE_EVERY != 3:
		return ""
	return str(AFFIX_ORDER[_idiv(h, ELITE_EVERY) % AFFIX_ORDER.size()])

## Every monster art id that appears in the Journey (codex order: biome by biome).
static func codex_order() -> Array:
	var out: Array = []
	for b in BIOMES:
		for m in b.roster:
			if not out.has(m):
				out.append(m)
		if not out.has(str(b.lt)):
			out.append(str(b.lt))
		if not out.has(str(b.boss.art)):
			out.append(str(b.boss.art))
	for w in WARLORDS:
		if not out.has(str(w.art)):
			out.append(str(w.art))
	return out

static func boss_count() -> int:
	return BIOMES.size() + WARLORDS.size()
