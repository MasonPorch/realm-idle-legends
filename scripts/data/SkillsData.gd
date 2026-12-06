extends RefCounted
## Skills: 8 actives (any 4 in the fight-screen loadout) + passives. Skill Points come from new best-stage
## milestones (every 10 stages, one time only) and achievements.

const SKILLS := [
	{"id": "power_strike", "name": "Power Strike", "kind": "active", "desc": "Instantly deals %s seconds of hero DPS.", "max_level": 15, "base_cost": 1,
	 "cooldown": 10.0, "effect": "burst", "power": 6.0, "per_level": 0.25, "unlock_stage": 1},
	{"id": "gold_rush", "name": "Gold Rush", "kind": "active", "desc": "Kills give %s more gold for 15 seconds.", "max_level": 10, "base_cost": 1,
	 "cooldown": 45.0, "effect": "gold_buff", "power": 1.0, "per_level": 0.15, "duration": 15.0, "unlock_stage": 12},
	{"id": "berserk", "name": "Berserk", "kind": "active", "desc": "Hero DPS %s higher for 12 seconds.", "max_level": 10, "base_cost": 1,
	 "cooldown": 40.0, "effect": "dps_buff", "power": 1.0, "per_level": 0.15, "duration": 12.0, "unlock_stage": 25},
	{"id": "meteor", "name": "Meteor", "kind": "active", "desc": "Deals %s seconds of hero DPS and ignores armor.", "max_level": 10, "base_cost": 2,
	 "cooldown": 60.0, "effect": "burst", "power": 20.0, "per_level": 0.25, "unlock_stage": 45, "ignore_armor": true},
	{"id": "sharp_edge", "name": "Sharp Edge", "kind": "passive", "desc": "+4% hero DPS per level.", "max_level": 20, "base_cost": 1,
	 "effect": "passive_dps", "power": 0.04, "unlock_stage": 5},
	{"id": "treasure_sense", "name": "Treasure Sense", "kind": "passive", "desc": "+4% gold per level.", "max_level": 20, "base_cost": 1,
	 "effect": "passive_gold", "power": 0.04, "unlock_stage": 8},
	{"id": "vital_focus", "name": "Vital Focus", "kind": "passive", "desc": "+8% tap damage per level.", "max_level": 15, "base_cost": 1,
	 "effect": "passive_tap", "power": 0.08, "unlock_stage": 15},
	{"id": "keen_eye", "name": "Keen Eye", "kind": "passive", "desc": "+1% tap crit chance per level.", "max_level": 10, "base_cost": 1,
	 "effect": "passive_crit", "power": 0.01, "unlock_stage": 20},
	{"id": "iron_will", "name": "Iron Will", "kind": "passive", "desc": "+2% Toughness per level (longer boss fights).", "max_level": 10, "base_cost": 1,
	 "effect": "passive_toughness", "power": 0.02, "unlock_stage": 30},
	# Actives (equip any 4 in the loadout) and passives.
	{"id": "shield_breaker", "name": "Ward Breaker", "kind": "active", "desc": "Smashes wards for %s seconds of hero DPS (triple vs wards); staggers a boss without one.", "max_level": 10, "base_cost": 1,
	 "cooldown": 30.0, "effect": "breaker", "power": 4.0, "per_level": 0.25, "unlock_stage": 35},
	{"id": "time_freeze", "name": "Time Freeze", "kind": "active", "desc": "The foe cannot attack for %s seconds.", "max_level": 10, "base_cost": 2,
	 "cooldown": 50.0, "effect": "freeze", "power": 4.0, "per_level": 0.08, "unlock_stage": 70},
	{"id": "chain_lightning", "name": "Chain Lightning", "kind": "active", "desc": "Deals %s seconds of hero DPS, double against elites.", "max_level": 10, "base_cost": 1,
	 "cooldown": 25.0, "effect": "chain", "power": 5.0, "per_level": 0.25, "unlock_stage": 90},
	{"id": "gilded_touch", "name": "Gilded Touch", "kind": "active", "desc": "Your next 10 taps hit %s times as hard.", "max_level": 10, "base_cost": 2,
	 "cooldown": 40.0, "effect": "empower", "power": 4.0, "per_level": 0.15, "unlock_stage": 120},
	{"id": "weak_eye", "name": "Weak Eye", "kind": "passive", "desc": "+0.2x weak-point damage per level.", "max_level": 10, "base_cost": 1,
	 "effect": "passive_weak", "power": 0.2, "unlock_stage": 40},
	{"id": "ward_splitter", "name": "Ward Splitter", "kind": "passive", "desc": "+10% damage to boss wards per level.", "max_level": 10, "base_cost": 1,
	 "effect": "passive_ward", "power": 0.1, "unlock_stage": 50},
	{"id": "elite_bane", "name": "Elite Bane", "kind": "passive", "desc": "+5% damage to elite foes per level.", "max_level": 10, "base_cost": 1,
	 "effect": "passive_elite", "power": 0.05, "unlock_stage": 55},
	{"id": "swift_hands", "name": "Swift Hands", "kind": "passive", "desc": "-3% skill cooldowns per level.", "max_level": 10, "base_cost": 2,
	 "effect": "passive_cdr", "power": 0.03, "unlock_stage": 80},
	{"id": "hoarder", "name": "Hoarder", "kind": "passive", "desc": "+5% offline gold per level.", "max_level": 10, "base_cost": 1,
	 "effect": "passive_offline", "power": 0.05, "unlock_stage": 100},
	{"id": "executioner", "name": "Executioner", "kind": "passive", "desc": "+4% damage to foes under 30% HP per level.", "max_level": 10, "base_cost": 1,
	 "effect": "passive_exec", "power": 0.04, "unlock_stage": 150},
	{"id": "legend_lore", "name": "Legend Lore", "kind": "passive", "desc": "+5% Legend Marks from Ascension per level.", "max_level": 10, "base_cost": 2,
	 "effect": "passive_marks", "power": 0.05, "unlock_stage": 60},
]

const ACTIVE_IDS := ["power_strike", "gold_rush", "berserk", "meteor", "shield_breaker", "time_freeze", "chain_lightning", "gilded_touch"]
const LOADOUT_SIZE := 4
const DEFAULT_LOADOUT := ["power_strike", "gold_rush", "berserk", "meteor"]
const ICONS := {"power_strike": "sword", "gold_rush": "coin", "berserk": "bolt", "meteor": "star",
	"shield_breaker": "shield", "time_freeze": "hourglass", "chain_lightning": "up", "gilded_touch": "crown"}

## Combos: cast the two skills within COMBO_WINDOW seconds (either order).
const COMBO_WINDOW := 6.0
const MIDAS_KILLS := 10.0
const MIDAS_MULT := 1.5
const COMBOS := [
	{"id": "cataclysm", "name": "Cataclysm", "a": "berserk", "b": "meteor", "desc": "An extra half-Meteor strike."},
	{"id": "shatter", "name": "Shatter", "a": "power_strike", "b": "shield_breaker", "desc": "The boss is staggered 2 s longer and takes 3 s of DPS."},
	{"id": "midas", "name": "Midas", "a": "gold_rush", "b": "gilded_touch", "desc": "A burst of 10 kills' gold now, and Gold Rush pays 50% more (it starts if it had ended)."},
	{"id": "static_field", "name": "Static Field", "a": "chain_lightning", "b": "time_freeze", "desc": "The freeze lasts 3 s longer and lightning strikes again."},
]

static func combo_for(a: String, b: String) -> Dictionary:
	for c in COMBOS:
		if (c.a == a and c.b == b) or (c.a == b and c.b == a):
			return c
	return {}

static func get_skill(sid: String) -> Dictionary:
	for s in SKILLS:
		if s.id == sid:
			return s
	return {}

static func upgrade_cost(sid: String, current_level: int) -> int:
	var s: Dictionary = get_skill(sid)
	if s.is_empty():
		return 9999
	return int(s.base_cost) + floori(float(current_level) / 2.0)

static func active_power(sid: String, level: int) -> float:
	var s: Dictionary = get_skill(sid)
	if s.is_empty() or level <= 0:
		return 0.0
	return float(s.power) * (1.0 + float(s.get("per_level", 0.0)) * float(level - 1))

static func describe(sid: String, level: int) -> String:
	var s: Dictionary = get_skill(sid)
	if s.is_empty():
		return ""
	var lv: int = maxi(level, 1)
	match str(s.effect):
		"burst", "breaker", "freeze", "chain":
			return str(s.desc) % ("%.1f" % active_power(sid, lv))
		"empower":
			return str(s.desc) % ("%.1f" % active_power(sid, lv))
		"gold_buff", "dps_buff":
			return str(s.desc) % ("+%d%%" % roundi(active_power(sid, lv) * 100.0))
		_:
			return str(s.desc)
