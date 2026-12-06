extends RefCounted
## "Legion": hero promotion tiers, role bonuses, per-role talent trees and hero bonds.
## Promotions and talents are permanent (they survive Ascension) and cost Soulstones, which only
## come from play (boss first clears and repeat boss kills). Nothing here can be bought.
##
## Effect keys (summed, then applied by GameState.legion()):
##   dps   +x hero DPS          tap   +x tap damage       crit  +x crit chance (0.01 = 1%)
##   boss  +x damage to bosses  elite +x damage to elites exec  +x damage to foes under 30% HP
##   ward  +x damage to wards   weak  +x weak-point mult  gold  +x gold
##   tough +x toughness         pierce x of foe armor ignored by hero attacks
##   offline +x offline gold    cdr   x skill cooldown reduction

const TIERS := ["Recruit", "Bronze", "Silver", "Gold", "Mythic", "Legend"]
const TIER_LEVEL := [0, 25, 100, 200, 350, 500]     # hero level needed to reach tier t
const TIER_COST := [0, 3, 10, 25, 60, 150]          # Soulstones to reach tier t
const TIER_DPS := 1.25                              # each tier: that hero's DPS x1.25 (x3.05 at Legend)
const TIER_COLORS := [Color(0.6, 0.6, 0.6), Color(0.8, 0.5, 0.3), Color(0.8, 0.85, 0.9), Color(1.0, 0.8, 0.3), Color(0.75, 0.45, 1.0), Color(1.0, 0.45, 0.35)]

## Role bonus per promotion tier of every hero of that role (stacks across heroes).
const ROLE_BONUS := {
	"Tank": {"tough": 0.006, "desc": "+0.6% toughness per tier"},
	"Ranger": {"crit": 0.002, "desc": "+0.2% crit chance per tier"},
	"Support": {"dps": 0.02, "desc": "+2% party DPS per tier"},
	"Assassin": {"boss": 0.03, "desc": "+3% boss damage per tier"},
	"Healer": {"offline": 0.03, "desc": "+3% offline gold per tier"},
	"Mage": {"pierce": 0.01, "desc": "Ignore 1% of foe armor per tier"},
	"Summoner": {"tap": 0.04, "desc": "+4% tap damage per tier"},
}

## Talent rows unlock at tiers 1, 3 and 5; each row offers two choices. Free to change.
const TALENT_ROW_TIER := [1, 3, 5]
const TALENTS := {
	"Tank": [[{"name": "Bulwark", "fx": {"tough": 0.02}}, {"name": "Shieldbreaker", "fx": {"ward": 0.15}}],
		[{"name": "Iron Hide", "fx": {"tough": 0.03}}, {"name": "Grim Resolve", "fx": {"boss": 0.06}}],
		[{"name": "Unbroken", "fx": {"tough": 0.05}}, {"name": "Wall of Ash", "fx": {"ward": 0.3}}]],
	"Ranger": [[{"name": "Eagle Eye", "fx": {"crit": 0.01}}, {"name": "Volley", "fx": {"dps": 0.05}}],
		[{"name": "Weak Spotter", "fx": {"weak": 0.3}}, {"name": "Hunter's Mark", "fx": {"elite": 0.15}}],
		[{"name": "Deadeye", "fx": {"crit": 0.02}}, {"name": "Rain of Arrows", "fx": {"dps": 0.12}}]],
	"Support": [[{"name": "Battle Hymn", "fx": {"dps": 0.05}}, {"name": "Coin Song", "fx": {"gold": 0.05}}],
		[{"name": "Quickened", "fx": {"cdr": 0.04}}, {"name": "Rallying Cry", "fx": {"dps": 0.08}}],
		[{"name": "Anthem", "fx": {"dps": 0.15}}, {"name": "Golden Chorus", "fx": {"gold": 0.12}}]],
	"Assassin": [[{"name": "Backstab", "fx": {"boss": 0.06}}, {"name": "Cutthroat", "fx": {"exec": 0.15}}],
		[{"name": "Elite Hunter", "fx": {"elite": 0.2}}, {"name": "Vital Strike", "fx": {"weak": 0.4}}],
		[{"name": "Kingslayer", "fx": {"boss": 0.15}}, {"name": "Reaper", "fx": {"exec": 0.35}}]],
	"Healer": [[{"name": "Camp Fire", "fx": {"offline": 0.06}}, {"name": "Second Wind", "fx": {"tough": 0.02}}],
		[{"name": "Tithe", "fx": {"gold": 0.06}}, {"name": "Prayer", "fx": {"cdr": 0.04}}],
		[{"name": "Sanctuary", "fx": {"offline": 0.15}}, {"name": "Martyr", "fx": {"tough": 0.05}}]],
	"Mage": [[{"name": "Arcane Edge", "fx": {"pierce": 0.03}}, {"name": "Spark", "fx": {"tap": 0.08}}],
		[{"name": "Unravel", "fx": {"ward": 0.25}}, {"name": "Focus", "fx": {"cdr": 0.05}}],
		[{"name": "Annihilate", "fx": {"pierce": 0.08}}, {"name": "Overload", "fx": {"dps": 0.12}}]],
	"Summoner": [[{"name": "Bone Hands", "fx": {"tap": 0.1}}, {"name": "Grave Gold", "fx": {"gold": 0.05}}],
		[{"name": "Swarm", "fx": {"elite": 0.15}}, {"name": "Phantom Taps", "fx": {"tap": 0.15}}],
		[{"name": "Legion of Bone", "fx": {"tap": 0.3}}, {"name": "Death Toll", "fx": {"exec": 0.3}}]],
}

## Bonds: active while every listed hero is recruited and at least Bronze.
const BONDS := [
	{"id": "fire_ice", "name": "Fire and Ice", "heroes": ["ember_knight", "frost_archer"], "fx": {"dps": 0.06}, "desc": "+6% DPS"},
	{"id": "dawn_dusk", "name": "Dawn and Dusk", "heroes": ["solar_priest", "moon_cleric"], "fx": {"offline": 0.1}, "desc": "+10% offline gold"},
	{"id": "shadows", "name": "Shadow Pact", "heroes": ["shadow_blade", "night_reaper"], "fx": {"boss": 0.08}, "desc": "+8% boss damage"},
	{"id": "storm_rune", "name": "Storm Runes", "heroes": ["storm_caller", "rune_weaver"], "fx": {"pierce": 0.04}, "desc": "Ignore 4% armor"},
	{"id": "old_bones", "name": "Old Bones", "heroes": ["bone_summoner", "grove_shepherd"], "fx": {"tap": 0.1}, "desc": "+10% tap damage"},
	{"id": "shield_wall", "name": "Shield Wall", "heroes": ["iron_warden", "obsidian_guard", "titan_bulwark"], "fx": {"tough": 0.04}, "desc": "+4% toughness"},
	{"id": "sky_hunt", "name": "Sky Hunt", "heroes": ["sky_huntress", "phoenix_archer", "dune_stalker"], "fx": {"crit": 0.015}, "desc": "+1.5% crit chance"},
	{"id": "choir", "name": "Choir of Stars", "heroes": ["star_bard", "tide_oracle", "eternal_sage"], "fx": {"dps": 0.1}, "desc": "+10% DPS"},
	{"id": "wyrmfire", "name": "Wyrmfire", "heroes": ["wyrm_caller", "phoenix_archer"], "fx": {"elite": 0.15}, "desc": "+15% elite damage"},
	{"id": "lanterns", "name": "Lantern Watch", "heroes": ["lantern_keeper", "grave_warden"], "fx": {"ward": 0.2}, "desc": "+20% ward damage"},
	{"id": "plague", "name": "Plague Year", "heroes": ["plague_doctor", "mire_witch"], "fx": {"exec": 0.2}, "desc": "+20% damage to foes under 30%"},
	{"id": "abyss", "name": "Abyss Gazers", "heroes": ["abyss_binder", "void_arcanist", "starfall_magus"], "fx": {"dps": 0.12}, "desc": "+12% DPS"},
	{"id": "astral_choir", "name": "Astral Choir", "heroes": ["orion_starbow", "cantor_seraphina", "artemis_moonshot"], "fx": {"dps": 0.14}, "desc": "+14% DPS"},
	{"id": "eclipse_covenant", "name": "Eclipse Covenant", "heroes": ["noctis_veilblade", "malakor_binder", "abyss_binder"], "fx": {"boss": 0.14}, "desc": "+14% boss damage"},
	{"id": "tempest_reliquary", "name": "Tempest Reliquary", "heroes": ["sister_thalassa", "archmage_zephyrus"], "fx": {"gold": 0.12}, "desc": "+12% gold"},
	{"id": "zenith_bulwark", "name": "Zenith Bulwark", "heroes": ["bastion_valerius", "cinder_paladin", "solar_priest"], "fx": {"tough": 0.05}, "desc": "+5% toughness"},
]

## Soulstones per boss kind on a first clear; repeat boss kills have a 20% chance of 1.
const SOUL_FIRST := {"lieutenant": 1, "biome": 3, "warlord": 5, "warlord_biome": 6}
const SOUL_REPEAT_CHANCE := 0.2

static func tier_name(t: int) -> String:
	return str(TIERS[clampi(t, 0, TIERS.size() - 1)])

static func talent(role: String, row: int, choice: int) -> Dictionary:
	var rows: Array = TALENTS.get(role, [])
	if row < 0 or row >= rows.size() or choice < 0 or choice > 1:
		return {}
	return rows[row][choice]

static func talent_count() -> int:
	var n: int = 0
	for r in TALENTS.values():
		for row in r:
			n += (row as Array).size()
	return n

static func describe_fx(fx: Dictionary) -> String:
	var parts: PackedStringArray = []
	const LABELS := {"dps": "DPS", "tap": "tap damage", "crit": "crit chance", "boss": "boss damage", "elite": "elite damage",
		"exec": "damage to foes under 30%", "ward": "ward damage", "weak": "weak-point multiplier", "gold": "gold",
		"tough": "toughness", "pierce": "armor ignored", "offline": "offline gold", "cdr": "skill cooldowns"}
	for k in fx.keys():
		var v: float = float(fx[k])
		if k == "weak":
			parts.append("+%.1fx weak-point damage" % v)
		elif k == "cdr":
			parts.append("-%d%% skill cooldowns" % roundi(v * 100.0))
		elif k == "crit":
			parts.append("+%s%% crit chance" % str(snappedf(v * 100.0, 0.1)))
		else:
			parts.append("+%d%% %s" % [roundi(v * 100.0), str(LABELS.get(k, k))])
	return ", ".join(parts)
