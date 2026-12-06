extends RefCounted
## Modes: the Tower, Boss Rush, weekly events, companion expeditions and dungeon depths.
## Pure data + formulas; GameState runs the fights. Nothing here can be bought: every reward
## comes from play, and event rewards are Soulstones or cosmetics only.

const WorldData = preload("res://scripts/data/WorldData.gd")

# ---------------------------------------------------------------- Tower
## Floor f fights a guardian at the strength of stage f * STAGE_PER_FLOOR (boss HP, x HP_MULT),
## in biome (f - 1) % 25, whose rule becomes the floor's modifier. Every 5th floor the guardian
## is that biome's boss with its phases. Floors open as the Journey advances (one per 10 best
## stages), so the Tower never outruns the story. First clears pay out once; no farming.
const STAGE_PER_FLOOR := 10
const HP_MULT := 1.6
const BOSS_EVERY := 5
const MAX_FLOOR := 700

static func tower_stage(f: int) -> int:
	return maxi(1, f) * STAGE_PER_FLOOR

static func tower_biome(f: int) -> Dictionary:
	return WorldData.BIOMES[posmod(maxi(1, f) - 1, WorldData.BIOMES.size())]

static func tower_rule_id(f: int) -> String:
	return str(tower_biome(f).rule)

static func tower_open(best_stage: int) -> int:
	return clampi(floori(float(best_stage) / float(STAGE_PER_FLOOR)), 1, MAX_FLOOR)

static func tower_is_boss_floor(f: int) -> bool:
	return f % BOSS_EVERY == 0

static func tower_reward(f: int) -> Dictionary:
	var r: Dictionary = {"essence": 10 + f * 2, "souls": 0, "gems": 0}
	if f % 10 == 0:
		r.souls = 1
	if f % 25 == 0:
		r.gems = 10
	return r

# ---------------------------------------------------------------- Boss Rush
## Replay biome bosses you have beaten, back to back, scaled to your current run. One free
## run a day. Each boss beaten pays a Soulstone; a full clear pays one more.
const RUSH_LEN := 5
const RUSH_MIN_BOSSES := 3
const RUSH_HP := [0.45, 0.6, 0.75, 0.9, 1.1]
const RUSH_CLEAR_BONUS := 1
const RUSH_RUNS_PER_DAY := 1

## The day's line-up: RUSH_LEN boss biome indices drawn from the beaten ones (repeats allowed
## when fewer than RUSH_LEN are beaten), deterministic per day so a retry meets the same bosses.
static func rush_lineup(beaten: Array, day: int) -> Array:
	var out: Array = []
	if beaten.size() < RUSH_MIN_BOSSES:
		return out
	var pool: Array = beaten.duplicate()
	pool.sort()
	var h: int = absi(day * 2654435761) % 1000003
	for i in RUSH_LEN:
		out.append(pool[(h + i * 7) % pool.size()])
		h = (h * 31 + 17) % 1000003
	return out

## Boss stage the rush is scaled to: the last boss stage at or below the current run's best.
static func rush_stage(run_best: int) -> int:
	return maxi(10, floori(float(run_best) / 10.0) * 10)

# ---------------------------------------------------------------- weekly events
## One event per week (week index from the local day). Its modifier applies inside the Tower
## and Boss Rush only. Event points: Tower floor cleared +1, Rush boss beaten +1, dungeon full
## clear +2. Milestones pay Soulstones and the event's own title (cosmetic).
const EVENTS := [
	{"id": "blood_moon", "name": "Blood Moon", "desc": "Foes strike 20% faster.", "mod": {"enemy_speed": 1.2}, "title": "title_blood_moon"},
	{"id": "frostfall", "name": "Frostfall", "desc": "Foes have +20% HP; boss timers run 15% longer.", "mod": {"hp": 1.2, "boss_time": 1.15}, "title": "title_frostfall"},
	{"id": "storm_vigil", "name": "Storm Vigil", "desc": "Lightning strikes every 6 s for 2 s of hero DPS.", "mod": {"strike_every": 6.0, "strike_secs": 2.0}, "title": "title_storm_vigil"},
	{"id": "hallow_night", "name": "Hallow Night", "desc": "Taps deal 30% more; heroes deal 10% less.", "mod": {"tap": 1.3, "dps": 0.9}, "title": "title_hallow_night"},
	{"id": "ashen_tithe", "name": "Ashen Tithe", "desc": "Foes burn 0.5% HP per second but have +10% armor.", "mod": {"burn": 0.005, "armor": 0.10}, "title": "title_ashen_tithe"},
	{"id": "echo_moon", "name": "Echo Moon", "desc": "Every 8th tap strikes five times.", "mod": {"echo": 8}, "title": "title_echo_moon"},
]
const EVENT_MILESTONES := [
	{"pts": 5, "souls": 1}, {"pts": 15, "souls": 2}, {"pts": 30, "title": true}, {"pts": 50, "souls": 3},
]

static func week_of(day: int) -> int:
	return floori(float(day) / 7.0)

static func event_for_week(week: int) -> Dictionary:
	return EVENTS[posmod(week, EVENTS.size())]

static func event_by_id(id: String) -> Dictionary:
	for e in EVENTS:
		if e.id == id:
			return e
	return {}

## A floor/rush modifier merged with the event's: multipliers multiply, additive keys add,
## timers take the event value.
static func merge_rule(base: Dictionary, ev_mod: Dictionary) -> Dictionary:
	var out: Dictionary = base.duplicate()
	for k in ev_mod.keys():
		var v: Variant = ev_mod[k]
		if k in ["hp", "dps", "tap", "enemy_speed", "boss_time", "gold", "crit_mult"]:
			out[k] = float(out.get(k, 1.0)) * float(v)
		elif k in ["armor", "thorns", "burn", "regen", "crit_add"]:
			out[k] = float(out.get(k, 0.0)) + float(v)
		else:
			out[k] = v
	return out

# ---------------------------------------------------------------- expeditions
## Send companions (owned heroes) on a route. They keep fighting with you: an expedition sends
## their banner and retinue, so nothing is lost by sending them. Rewards scale with the route
## and the promotion tiers of the heroes sent. Soulstones only come from the long routes.
const EXPEDITION_SLOTS := 3
const ROUTES := [
	{"id": "patrol", "name": "Woodland Patrol", "hours": 1, "heroes": 1, "essence": 15, "souls": 0, "biome": 0},
	{"id": "salvage", "name": "Mire Salvage", "hours": 2, "heroes": 1, "essence": 28, "souls": 0, "biome": 1},
	{"id": "caravan", "name": "Pass Caravan", "hours": 4, "heroes": 2, "essence": 50, "souls": 0, "biome": 3},
	{"id": "crypt_dive", "name": "Crypt Dive", "hours": 8, "heroes": 2, "essence": 90, "souls": 0, "biome": 5},
	{"id": "pilgrimage", "name": "Night Pilgrimage", "hours": 12, "heroes": 3, "essence": 130, "souls": 1, "biome": 8},
	{"id": "abyss_watch", "name": "Abyss Watch", "hours": 12, "heroes": 3, "essence": 160, "souls": 1, "biome": 14},
	{"id": "astral_survey", "name": "Astral Vault Survey", "hours": 12, "heroes": 3, "essence": 210, "souls": 1, "biome": 25},
	{"id": "crucible_vigil", "name": "Crucible Vigil", "hours": 16, "heroes": 3, "essence": 280, "souls": 2, "biome": 30},
]

static func route_by_id(id: String) -> Dictionary:
	for r in ROUTES:
		if r.id == id:
			return r
	return {}

static func route_open(r: Dictionary, best_stage: int) -> bool:
	return best_stage > int(r.biome) * WorldData.BIOME_LEN

## Rewards for a finished route. tier_sum: the sent heroes' promotion tiers added up.
## Essence grows with run depth (like the dungeon); a Gold-tier (3+) hero brings one more
## Soulstone home from a Soulstone route.
static func route_reward(r: Dictionary, run_best: int, tier_sum: int, max_tier: int) -> Dictionary:
	var ess: int = int(round(float(r.essence) * (1.0 + float(run_best) / 100.0) * (1.0 + 0.1 * float(tier_sum))))
	var souls: int = int(r.souls)
	if souls > 0 and max_tier >= 3:
		souls += 1
	return {"essence": ess, "souls": souls}

# ---------------------------------------------------------------- dungeon depths
## Clearing the daily dungeon at depth d opens depth d + 1. Deeper: tougher rooms, more
## Essence and gems, a biome-rule twist from depth 3, and Epic+ guardian loot from depth 5.
const MAX_DEPTH := 10
const DEPTH_RULES := ["none", "none", "hide", "regen", "frenzy", "thorns", "void", "storm", "tide", "frenzy"]

static func depth_hp(d: int) -> float:
	return pow(1.5, float(clampi(d, 1, MAX_DEPTH) - 1))

static func depth_reward_mult(d: int) -> float:
	return 1.0 + 0.35 * float(clampi(d, 1, MAX_DEPTH) - 1)

static func depth_gems(d: int) -> int:
	return 3 * (clampi(d, 1, MAX_DEPTH) - 1)

static func depth_rule_id(d: int) -> String:
	return str(DEPTH_RULES[clampi(d, 1, MAX_DEPTH) - 1])

static func depth_min_rarity(d: int) -> String:
	return "epic" if d >= 5 else "rare"
