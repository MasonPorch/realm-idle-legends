extends RefCounted
## Tiered achievements. Each line tracks one lifetime/best stat; claiming a tier is a
## one-time reward (stored as the highest tier claimed), so nothing can be re-farmed.

const LINES := [
	{"id": "stage", "name": "Realm Explorer", "desc": "Reach stage %s", "stat": "best_stage", "tiers": [10, 25, 50, 100, 250, 500, 1000, 2000, 3500, 5000]},
	{"id": "recruit", "name": "Company of Heroes", "desc": "Recruit %s heroes in one run", "stat": "max_heroes_owned", "tiers": [2, 4, 7, 10, 14, 18, 24]},
	{"id": "hero_level", "name": "Veteran", "desc": "Raise a hero to level %s", "stat": "max_hero_level", "tiers": [10, 25, 50, 100, 200, 300, 500]},
	{"id": "kills", "name": "Monster Hunter", "desc": "Defeat %s enemies", "stat": "kills", "tiers": [50, 500, 5000, 25000, 100000, 500000, 2000000]},
	{"id": "bosses", "name": "Bossbreaker", "desc": "Defeat %s bosses", "stat": "bosses", "tiers": [1, 10, 50, 200, 1000, 5000]},
	{"id": "taps", "name": "Quick Fingers", "desc": "Tap %s times", "stat": "taps", "tiers": [100, 1000, 10000, 50000, 250000]},
	{"id": "ascend", "name": "Ascendant", "desc": "Ascend %s times", "stat": "ascensions", "tiers": [1, 3, 10, 25, 50, 100]},
	{"id": "rarest", "name": "Treasure Seeker", "desc": "Find a %s item", "stat": "rarest_found", "tiers": [2, 3, 4, 5], "tier_names": ["", "", "Rare", "Epic", "Legendary", "Mythic"]},
	{"id": "dungeons", "name": "Delver", "desc": "Clear %s dungeons", "stat": "dungeons_cleared", "tiers": [1, 10, 50, 200]},
	{"id": "missions", "name": "Dutiful", "desc": "Complete %s daily missions", "stat": "missions_completed", "tiers": [3, 15, 50, 150, 365]},
	{"id": "skills", "name": "Spellslinger", "desc": "Use active skills %s times", "stat": "skills_used", "tiers": [10, 100, 1000, 5000]},
	{"id": "forge", "name": "Forgemaster", "desc": "Upgrade gear %s times", "stat": "gear_upgrades", "tiers": [5, 50, 250, 1000]},
	# Lines for the Realm systems. They pay Essence (pay = "essence"), never gems or Skill Points,
	# so the existing gem economy is unchanged.
	{"id": "codex", "name": "Loremaster", "desc": "Find %s species", "stat": "codex_found", "tiers": [5, 10, 20, 30, 40], "pay": "essence"},
	{"id": "biomes", "name": "Wayfarer", "desc": "Discover %s biomes", "stat": "biomes_seen", "tiers": [3, 8, 15, 25], "pay": "essence"},
	{"id": "elites", "name": "Elite Hunter", "desc": "Defeat %s elites", "stat": "elite_kills", "tiers": [10, 100, 1000, 10000], "pay": "essence"},
	{"id": "weak", "name": "Pinpoint", "desc": "Strike %s weak points", "stat": "weak_hits", "tiers": [25, 250, 2500], "pay": "essence"},
	{"id": "wards", "name": "Wardbreaker", "desc": "Break %s wards", "stat": "shield_breaks", "tiers": [5, 50, 500], "pay": "essence"},
	{"id": "interrupts", "name": "Unbowed", "desc": "Interrupt %s heavy blows", "stat": "interrupts", "tiers": [5, 50, 500], "pay": "essence"},
	{"id": "promotions", "name": "Legion Captain", "desc": "Earn %s promotion tiers", "stat": "promo_tiers", "tiers": [1, 5, 15, 40, 80], "pay": "essence"},
	{"id": "souls", "name": "Soulbinder", "desc": "Gather %s Soulstones", "stat": "souls_total", "tiers": [10, 100, 500, 2000], "pay": "essence"},
	{"id": "loot", "name": "Trophy Hall", "desc": "Find %s named boss loot", "stat": "boss_loot", "tiers": [1, 5, 12, 25], "pay": "essence"},
	{"id": "reforge", "name": "Reforger", "desc": "Reforge %s times", "stat": "reforges", "tiers": [1, 10, 50], "pay": "essence"},
	{"id": "tower", "name": "Spire Walker", "desc": "Reach Tower floor %s", "stat": "tower_best", "tiers": [5, 25, 50, 100, 250], "pay": "essence"},
	{"id": "rush", "name": "Rush Survivor", "desc": "Clear the Boss Rush %s times", "stat": "rush_clears", "tiers": [1, 10, 50], "pay": "essence"},
	{"id": "expeditions", "name": "Pathfinder", "desc": "Finish %s expeditions", "stat": "exp_done", "tiers": [1, 10, 50, 200], "pay": "essence"},
	{"id": "depth", "name": "Abyssal Delver", "desc": "Clear dungeon depth %s", "stat": "depth_best", "tiers": [2, 5, 10], "pay": "essence"},
	{"id": "combos", "name": "Combo Artist", "desc": "Trigger %s skill combos", "stat": "combos", "tiers": [1, 25, 250], "pay": "essence"},
	{"id": "transcend", "name": "Transcendent", "desc": "Transcend %s times", "stat": "transcends", "tiers": [1, 3, 10], "pay": "essence"},
	{"id": "relics", "name": "Relic Keeper", "desc": "Find %s relics", "stat": "relics_found", "tiers": [1, 5, 10, 20], "pay": "essence"},
	{"id": "festival", "name": "Festival Goer", "desc": "Earn %s weekly event titles", "stat": "event_titles", "tiers": [1, 3, 6], "pay": "essence"},
]

static func title_id(line_id: String) -> String:
	return "title_ach_" + line_id

## Reward per tier index (gems; every 3rd tier also gives a Skill Point).
const TIER_GEMS := [10, 20, 30, 50, 75, 100, 150, 200, 300, 400]

static func get_line(id: String) -> Dictionary:
	for l in LINES:
		if l.id == id:
			return l
	return {}

static func reward_for(tier_index: int, line: Dictionary = {}) -> Dictionary:
	if str(line.get("pay", "")) == "essence":
		return {"gems": 0, "skill_points": 0, "essence": 30 * (tier_index + 1)}
	var gems: int = TIER_GEMS[clampi(tier_index, 0, TIER_GEMS.size() - 1)]
	var sp: int = 1 if (tier_index % 3) == 2 else 0
	return {"gems": gems, "skill_points": sp}

static func tier_label(line: Dictionary, tier_index: int) -> String:
	var tiers: Array = line.tiers
	var v: int = int(tiers[clampi(tier_index, 0, tiers.size() - 1)])
	if line.has("tier_names"):
		return str(line.desc) % str(line.tier_names[v])
	return str(line.desc) % _fmt(v)

static func _fmt(v: int) -> String:
	if v >= 1000000:
		return "%s M" % str(snappedf(float(v) / 1000000.0, 0.1)).trim_suffix(".0")
	if v >= 10000:
		return "%d K" % floori(float(v) / 1000.0)
	return str(v)
