extends RefCounted

## v1.3 megapass — expanded variety; combat_profile API compatible.

const BIOME_LEN := 20
const MILESTONE_EVERY := 100
const MODIFIER_EVERY := 5
const BOSS_EVERY := 10
const RAID_EVERY := 50  # "Warlord" bosses (matches balance.json warlord_every)

const CHAPTER_BANNERS := [
	"The First Gate Opens", "Echoes of the Ancients", "Crown of Shattered Realms", "Where Stars Forget Their Names",
	"The Endless March", "Blood of the World-Tree", "Thrones Beneath the Void", "Ash and Oath Eternal",
	"Song of the Last Horizon", "Realmheart Awakening", "Pilgrims of the Deep", "The Unbroken Spiral",
	"Gates of Amber", "The Silent Concord", "When Mirrors Bleed", "Root and Ruin",
	"Clock of Many Ends", "Petals Over Iron", "Salt of Kings", "Night Without Shore",
	"The Hive Remembers", "Copper Prayers", "Fog That Walks", "Jade Steps Ascending",
	"Library of Drowned Names", "Stormsea Oath", "Cinder Rail Prophecy", "Hollow Court Decree",
	"Starfall Bargain", "Silverpine Lament", "Vault of Living Amber", "Docks Under Moon",
	"Cliffs That Sing", "Ashen Grove Vigil", "Prism Lake Reflection", "Garden of Null Bloom",
	"Bog of Ticking Hours", "Dunes of Scarlet", "Marsh of Glass Spines", "Forest of Neon Sap",
	"Peak of Coral Bone", "Sky of Graves", "Canopy of Ice", "Forge of Fae Fire",
	"Keep of Plague Choirs", "Void Between Seraphs", "Citadel of Sand", "Spiral Without Floor",
	"Catacombs of Tide", "Meadows of Lost Wisps", "Cathedral of Thorns", "Desert of Living Runes",
	"Depths of Soulfire", "Scar of Dreamers", "Bazaar of Chaos Coins", "Bastion of Perfect Order",
	"Threshold of Myth", "Arena Under Eclipse", "Approach of Dawnspire", "Markets at Duskfall",
	"Halls of Winterthrone", "Fields of Summerblaze", "Barrow of Autumn", "Glade of Springwell",
	"Depths of Cobalt", "Gallery of Scarlet", "Labyrinth of Ivory", "Throne of Onyx",
	"Sanctum of Pearl", "Colosseum of Bronze", "Pools of Mercury", "City of Quartz Light",
	"Caves of Lichen Song", "District of Smokeveil", "Pass of Razorwind", "Pastures of Gentle Giants",
	"Circus of Cruel Games", "Metro of Forgotten Hours", "Amphitheater of Ancients", "Nursery of Newborn Stars",
	"Realms of Broken Bridges", "Sewers of Gilded Lies", "Path of Humble Heroes", "Roost of Proud Wyrms",
	"The Tenth Horizon", "Spiral of Returning", "March of Quiet Crowns", "Oath of Ashen Stars",
	"Song Without Listener", "Awakening Twice Told", "Pilgrims Beyond Maps", "Gate That Remembers You",
	"Echoes Made Flesh", "Crown Without Head", "Stars With Borrowed Names", "March That Never Ends",
	"Tree That Bleeds Gold", "Void That Wears Thrones", "Eternal Ash Renewal", "Horizon That Answers Back",
	"Heart That Opens Realms", "Deep That Walks Upward", "Spiral That Completes Itself",
]

## The biome list lives in WorldData (25 hand-made biomes with rosters, bosses, rules
## and lore). get_biome() returns that record (id, name, bg = backdrop art id, accent, ...).
const WorldData = preload("res://scripts/data/WorldData.gd")

const ARCHETYPES := [
	{"id": "swarm", "name": "Swarm", "hp_mult": 0.55, "gold_mult": 1.15, "regen": 0.0, "armor": 0.0, "reflect": 0.0, "enrage": 0.0, "desc": "Fragile but numerous"},
	{"id": "tank", "name": "Tank", "hp_mult": 2.2, "gold_mult": 1.1, "regen": 0.0, "armor": 0.25, "reflect": 0.0, "enrage": 0.0, "desc": "High HP + armor"},
	{"id": "glass", "name": "Glass Cannon", "hp_mult": 0.7, "gold_mult": 1.3, "regen": 0.0, "armor": 0.0, "reflect": 0.0, "enrage": 0.35, "desc": "Low HP, enrages quickly"},
	{"id": "regen", "name": "Regenerator", "hp_mult": 1.3, "gold_mult": 1.2, "regen": 0.04, "armor": 0.0, "reflect": 0.0, "enrage": 0.0, "desc": "Heals over time"},
	{"id": "shielded", "name": "Shielded", "hp_mult": 1.4, "gold_mult": 1.25, "regen": 0.0, "armor": 0.45, "reflect": 0.0, "enrage": 0.0, "desc": "Heavy damage reduction"},
	{"id": "reflector", "name": "Reflector", "hp_mult": 1.1, "gold_mult": 1.35, "regen": 0.0, "armor": 0.1, "reflect": 0.08, "enrage": 0.0, "desc": "Thorny hide"},
	{"id": "berserker", "name": "Berserker", "hp_mult": 1.5, "gold_mult": 1.4, "regen": 0.0, "armor": 0.0, "reflect": 0.0, "enrage": 0.55, "desc": "Enrages at half HP"},
	{"id": "standard", "name": "Standard", "hp_mult": 1.0, "gold_mult": 1.0, "regen": 0.0, "armor": 0.0, "reflect": 0.0, "enrage": 0.0, "desc": "Balanced foe"},
	{"id": "vampire", "name": "Bloodletter", "hp_mult": 1.25, "gold_mult": 1.3, "regen": 0.025, "armor": 0.05, "reflect": 0.04, "enrage": 0.2, "desc": "Leeches life"},
	{"id": "phase", "name": "Phase Walker", "hp_mult": 0.9, "gold_mult": 1.45, "regen": 0.0, "armor": 0.35, "reflect": 0.0, "enrage": 0.15, "desc": "High armor slip"},
	{"id": "colossus", "name": "Colossus", "hp_mult": 3.0, "gold_mult": 1.5, "regen": 0.01, "armor": 0.15, "reflect": 0.0, "enrage": 0.1, "desc": "Massive HP wall"},
	{"id": "trickster", "name": "Trickster", "hp_mult": 0.85, "gold_mult": 1.6, "regen": 0.0, "armor": 0.0, "reflect": 0.15, "enrage": 0.4, "desc": "Thorns + enrage"},
	{"id": "juggernaut", "name": "Juggernaut", "hp_mult": 2.6, "gold_mult": 1.2, "regen": 0.0, "armor": 0.35, "reflect": 0.0, "enrage": 0.2, "desc": "Armored freight train"},
	{"id": "assassin", "name": "Assassin", "hp_mult": 0.65, "gold_mult": 1.5, "regen": 0.0, "armor": 0.05, "reflect": 0.1, "enrage": 0.45, "desc": "Fragile but thorny"},
	{"id": "hydra", "name": "Hydra", "hp_mult": 1.8, "gold_mult": 1.35, "regen": 0.05, "armor": 0.1, "reflect": 0.0, "enrage": 0.15, "desc": "Multi-regen menace"},
	{"id": "mimic", "name": "Mimic", "hp_mult": 1.15, "gold_mult": 1.7, "regen": 0.0, "armor": 0.2, "reflect": 0.12, "enrage": 0.25, "desc": "Juicy gold, tricky"},
	{"id": "sentinel", "name": "Sentinel", "hp_mult": 1.6, "gold_mult": 1.15, "regen": 0.0, "armor": 0.5, "reflect": 0.0, "enrage": 0.0, "desc": "Near-pure soak"},
	{"id": "frenzy", "name": "Frenzy", "hp_mult": 1.2, "gold_mult": 1.45, "regen": 0.0, "armor": 0.0, "reflect": 0.0, "enrage": 0.75, "desc": "Hard enrage clock"},
	{"id": "parasite", "name": "Parasite", "hp_mult": 1.0, "gold_mult": 1.4, "regen": 0.035, "armor": 0.0, "reflect": 0.1, "enrage": 0.1, "desc": "Regen + thorns"},
	{"id": "golem", "name": "Golem", "hp_mult": 2.4, "gold_mult": 1.25, "regen": 0.0, "armor": 0.4, "reflect": 0.0, "enrage": 0.05, "desc": "Stonewall"},
	{"id": "specter", "name": "Specter", "hp_mult": 0.8, "gold_mult": 1.55, "regen": 0.0, "armor": 0.3, "reflect": 0.05, "enrage": 0.3, "desc": "Phase armor hybrid"},
	{"id": "overlord", "name": "Overlord", "hp_mult": 2.0, "gold_mult": 1.6, "regen": 0.02, "armor": 0.2, "reflect": 0.05, "enrage": 0.35, "desc": "Raid-tier hybrid"},
	{"id": "wisp", "name": "Wisp Swarm", "hp_mult": 0.5, "gold_mult": 1.25, "regen": 0.02, "armor": 0.0, "reflect": 0.0, "enrage": 0.0, "desc": "Ultra-fragile pack"},
	{"id": "ironclad", "name": "Ironclad", "hp_mult": 1.9, "gold_mult": 1.2, "regen": 0.0, "armor": 0.55, "reflect": 0.0, "enrage": 0.1, "desc": "Max armor band"},
]

const MODIFIERS := [
	{"id": "none", "name": "", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.0, "speed": 1.0, "enrage": 0.0, "hp_mult": 1.0},
	{"id": "armor", "name": "+Armor", "armor": 0.3, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.0, "speed": 1.0, "enrage": 0.0, "hp_mult": 1.1},
	{"id": "reflect", "name": "Reflecting", "armor": 0.0, "reflect": 0.12, "regen": 0.0, "gold_rush": 1.0, "speed": 1.0, "enrage": 0.0, "hp_mult": 1.0},
	{"id": "enrage", "name": "Enrage Timer", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.0, "speed": 1.0, "enrage": 0.7, "hp_mult": 1.2},
	{"id": "gold_rush", "name": "Gold Rush", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 2.5, "speed": 1.0, "enrage": 0.0, "hp_mult": 1.0},
	{"id": "double_speed", "name": "Double Speed", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.15, "speed": 2.0, "enrage": 0.0, "hp_mult": 0.9},
	{"id": "regen_field", "name": "Regen Field", "armor": 0.0, "reflect": 0.0, "regen": 0.06, "gold_rush": 1.2, "speed": 1.0, "enrage": 0.0, "hp_mult": 1.15},
	{"id": "fortified", "name": "Fortified", "armor": 0.2, "reflect": 0.0, "regen": 0.02, "gold_rush": 1.3, "speed": 0.85, "enrage": 0.0, "hp_mult": 1.5},
	{"id": "glass_storm", "name": "Glass Storm", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.8, "speed": 1.5, "enrage": 0.5, "hp_mult": 0.75},
	{"id": "blood_moon", "name": "Blood Moon", "armor": 0.1, "reflect": 0.06, "regen": 0.03, "gold_rush": 1.4, "speed": 1.1, "enrage": 0.3, "hp_mult": 1.25},
	{"id": "time_warp", "name": "Time Warp", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.25, "speed": 0.6, "enrage": 0.0, "hp_mult": 1.35},
	{"id": "mana_shield", "name": "Mana Shield", "armor": 0.4, "reflect": 0.05, "regen": 0.0, "gold_rush": 1.15, "speed": 1.0, "enrage": 0.0, "hp_mult": 1.1},
	{"id": "overgrowth", "name": "Overgrowth", "armor": 0.05, "reflect": 0.0, "regen": 0.08, "gold_rush": 1.35, "speed": 0.9, "enrage": 0.0, "hp_mult": 1.4},
	{"id": "void_tax", "name": "Void Thorns", "armor": 0.15, "reflect": 0.18, "regen": 0.0, "gold_rush": 2.0, "speed": 1.0, "enrage": 0.25, "hp_mult": 1.05},
	{"id": "stormfront", "name": "Stormfront", "armor": 0.05, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.5, "speed": 1.75, "enrage": 0.2, "hp_mult": 1.05},
	{"id": "iron_wall", "name": "Iron Wall", "armor": 0.35, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.2, "speed": 0.8, "enrage": 0.0, "hp_mult": 1.6},
	{"id": "lucky_loot", "name": "Lucky Loot", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 3.0, "speed": 1.0, "enrage": 0.0, "hp_mult": 1.1},
	{"id": "slow_burn", "name": "Slow Burn", "armor": 0.1, "reflect": 0.0, "regen": 0.04, "gold_rush": 1.3, "speed": 0.7, "enrage": 0.15, "hp_mult": 1.45},
	{"id": "mirror_field", "name": "Mirror Field", "armor": 0.0, "reflect": 0.22, "regen": 0.0, "gold_rush": 1.6, "speed": 1.0, "enrage": 0.1, "hp_mult": 1.0},
	{"id": "haste_curse", "name": "Haste Curse", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.4, "speed": 2.2, "enrage": 0.4, "hp_mult": 0.85},
	{"id": "plague_mist", "name": "Plague Mist", "armor": 0.05, "reflect": 0.04, "regen": 0.07, "gold_rush": 1.35, "speed": 0.95, "enrage": 0.0, "hp_mult": 1.3},
	{"id": "starfall", "name": "Starfall", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.9, "speed": 1.2, "enrage": 0.35, "hp_mult": 1.15},
	{"id": "earthquake", "name": "Earthquake", "armor": 0.25, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.25, "speed": 0.9, "enrage": 0.2, "hp_mult": 1.55},
	{"id": "silence", "name": "Silence Zone", "armor": 0.2, "reflect": 0.08, "regen": 0.0, "gold_rush": 1.1, "speed": 1.0, "enrage": 0.0, "hp_mult": 1.2},
	{"id": "berserk_aura", "name": "Berserk Aura", "armor": 0.0, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.7, "speed": 1.3, "enrage": 0.85, "hp_mult": 1.25},
	{"id": "crystalize", "name": "Crystalize", "armor": 0.45, "reflect": 0.0, "regen": 0.0, "gold_rush": 1.2, "speed": 0.75, "enrage": 0.0, "hp_mult": 1.35},
	{"id": "soul_harvest", "name": "Soul Harvest", "armor": 0.1, "reflect": 0.1, "regen": 0.02, "gold_rush": 2.2, "speed": 1.05, "enrage": 0.3, "hp_mult": 1.1},
	{"id": "nightmare", "name": "Nightmare", "armor": 0.2, "reflect": 0.12, "regen": 0.03, "gold_rush": 1.8, "speed": 1.15, "enrage": 0.5, "hp_mult": 1.4},
]


static func _idiv(a: int, b: int) -> int:
	return floori(float(a) / float(b))

static func biome_index(stage: int) -> int:
	return WorldData.biome_index(stage)

static func get_biome(stage: int) -> Dictionary:
	return WorldData.biome(stage)

static func milestone_world_index(stage: int) -> int:
	return _idiv(maxi(stage, 1) - 1, MILESTONE_EVERY)

static func get_chapter_banner(stage: int) -> String:
	var idx: int = milestone_world_index(stage)
	return CHAPTER_BANNERS[idx % CHAPTER_BANNERS.size()]

static func get_milestone_title(stage: int) -> String:
	var biome: Dictionary = get_biome(stage)
	var tier: int = WorldData.realm_tier(stage)
	if tier > 1:
		return "Realm %d · %s" % [tier, biome.name]
	return "Chapter %d · %s" % [WorldData.biome_index(stage) + 1, biome.name]

static func _archetype_by_id(id: String) -> Dictionary:
	for a in ARCHETYPES:
		if a.id == id:
			return a
	return ARCHETYPES[0]

static func _modifier_by_id(id: String) -> Dictionary:
	for m in MODIFIERS:
		if m.id == id:
			return m
	return MODIFIERS[0]

static func archetype_for_stage(stage: int) -> Dictionary:
	var band: int = _idiv(stage - 1, 7)
	var late_bias: int = mini(_idiv(stage, 200), ARCHETYPES.size() - 1)
	var idx: int = (band + late_bias) % ARCHETYPES.size()
	if is_raid(stage):
		return _archetype_by_id("colossus")
	if is_boss(stage):
		return _archetype_by_id("shielded") if _idiv(stage, BOSS_EVERY) % 2 == 0 else _archetype_by_id("tank")
	return ARCHETYPES[idx]

static func modifier_for_stage(stage: int) -> Dictionary:
	if stage % MODIFIER_EVERY != 0 or is_boss(stage):
		return _modifier_by_id("none")
	var idx: int = 1 + (_idiv(stage, MODIFIER_EVERY) % (MODIFIERS.size() - 1))
	return MODIFIERS[idx]

static func is_boss(stage: int) -> bool:
	return stage > 0 and stage % BOSS_EVERY == 0

static func is_raid(stage: int) -> bool:
	return stage > 0 and stage % RAID_EVERY == 0

## Names come from WorldData: the biome roster species for normal foes, the biome
## lieutenant / boss / Warlord record for boss stages.
static func enemy_display_name(stage: int) -> String:
	if is_boss(stage):
		return WorldData.boss_display_name(WorldData.boss_for(stage, RAID_EVERY))
	return normal_enemy_name(stage)

## Name for a regular foe on this stage (used when farming a boss stage).
static func normal_enemy_name(stage: int, wave: int = 0) -> String:
	return WorldData.monster_name(WorldData.monster_for(stage, wave), stage + wave)

## Variety is kept, but difficulty is normalised so no random stage becomes a wall.
## Effective toughness (hp / (1 - armor)) is clamped to 0.75-1.35x for normal stages and
## gold scales with difficulty (harder foes pay more). Reflect became "Thorns" (reduces
## tap damage only; it never takes gold away).
const NORMAL_DIFF_MIN := 0.75
const NORMAL_DIFF_MAX := 1.35
const BOSS_DIFF_MIN := 0.9
const BOSS_DIFF_MAX := 1.2

static func combat_profile(stage: int) -> Dictionary:
	var arch: Dictionary = archetype_for_stage(stage)
	var mod: Dictionary = modifier_for_stage(stage)
	var boss: bool = is_boss(stage)
	var rule: Dictionary = WorldData.rule(stage)
	var armor: float = clampf(float(arch.armor) + float(mod.armor) + float(rule.get("armor", 0.0)), 0.0, 0.45 if boss else 0.35)
	var hp_mult: float = float(arch.hp_mult) * float(mod.hp_mult) * float(rule.get("hp", 1.0))
	var diff: float = hp_mult / (1.0 - armor)
	var lo: float = BOSS_DIFF_MIN if boss else NORMAL_DIFF_MIN
	var hi: float = BOSS_DIFF_MAX if boss else NORMAL_DIFF_MAX
	var clamped: float = clampf(diff, lo, hi)
	hp_mult *= clamped / maxf(diff, 0.001)
	var gold_mult: float = clampf(0.85 + 0.35 * clamped, 1.0 if boss else 0.9, 1.35) * clampf(float(mod.gold_rush), 1.0, 1.5)
	gold_mult *= float(rule.get("gold", 1.0))
	var regen: float = minf(float(arch.regen) + float(mod.regen) + float(rule.get("regen", 0.0)), 0.02)
	var thorns: float = clampf((float(arch.reflect) + float(mod.reflect)) * 2.0 + float(rule.get("thorns", 0.0)), 0.0, 0.3)
	var enrage: float = clampf(maxf(float(arch.enrage), float(mod.enrage)), 0.0, 1.0)
	var traits: PackedStringArray = []
	if armor >= 0.05:
		traits.append("Armor %d%%" % roundi(armor * 100.0))
	if regen > 0.0:
		traits.append("Regen")
	if thorns > 0.0:
		traits.append("Thorns -%d%%" % roundi(thorns * 100.0))
	if enrage >= 0.3 and boss:
		traits.append("Enrages")
	if float(mod.gold_rush) > 1.0:
		traits.append("Gold Rush")
	return {
		"hp_mult": hp_mult,
		"gold_mult": gold_mult,
		"regen": regen,
		"armor": armor,
		"thorns": thorns,
		"enrage": enrage,
		"archetype": arch,
		"modifier": mod,
		"biome": get_biome(stage),
		"is_boss": boss,
		"is_raid": is_raid(stage),
		"rule": rule,
		"rule_id": WorldData.rule_id(stage),
		"enemy_name": enemy_display_name(stage),
		"archetype_name": str(arch.name),
		"traits": ", ".join(traits),
		"milestone_title": get_milestone_title(stage),
		"chapter_banner": get_chapter_banner(stage),
	}
