extends RefCounted
## Realm Idle Legends balance formulas.
## Parameters live in res://resources/balance.json (shared with tools/economy_sim.py).
## Every formula here must match tools/economy_sim.py exactly; tests/balance_golden.json
## (written by the simulator) is checked by the Godot test suite.

const BALANCE_PATH := "res://resources/balance.json"

static var _cfg: Dictionary = {}
static var _heroes_cache: Array = []

static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var f: FileAccess = FileAccess.open(BALANCE_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				_cfg = parsed
		if _cfg.is_empty():
			push_error("Balance: could not load %s" % BALANCE_PATH)
			_cfg = {"kills_per_stage": 6, "boss_every": 10, "warlord_every": 50}
	return _cfg

static func sec(name: String) -> Dictionary:
	var v: Variant = cfg().get(name, {})
	return v if v is Dictionary else {}

static func num(section: String, key: String, fallback: float = 0.0) -> float:
	return float(sec(section).get(key, fallback))

static func kills_per_stage() -> int:
	return int(cfg().get("kills_per_stage", 6))

static func is_boss(s: int) -> bool:
	return s > 0 and s % int(cfg().get("boss_every", 10)) == 0

static func warlord_every() -> int:
	return int(cfg().get("warlord_every", 50))

static func is_warlord(s: int) -> bool:
	return s > 0 and s % int(cfg().get("warlord_every", 50)) == 0

# ------------------------------------------------------------------ enemy HP
static func ln_hp(s: int) -> float:
	var e: Dictionary = sec("enemy")
	var x: float = float(maxi(s, 1) - 1)
	var v: float = log(float(e.get("hp_base", 18.0)))
	for seg in e.get("hp_segments", []):
		var a: float = float(seg[0])
		var b: float = float(seg[1])
		var g: float = float(seg[2])
		if x <= a:
			break
		v += (minf(x, b) - a) * log(g)
	return minf(v, float(e.get("max_ln_hp", 690.0)))

## Largest value any combat or economy number may reach; keeps deep
## endgame math finite instead of overflowing to inf.
const NUM_CAP := 1.0e300

static func base_hp(s: int) -> float:
	return minf(exp(ln_hp(s)), NUM_CAP)

static func enemy_hp(s: int) -> float:
	var h: float = base_hp(s)
	if is_warlord(s):
		h *= num("enemy", "warlord_hp_mult", 11.0)
	elif is_boss(s):
		h *= num("enemy", "boss_hp_mult", 7.0)
	return minf(h, NUM_CAP)

# ------------------------------------------------------------------ gold
static func gold_ratio(s: int) -> float:
	var g: Dictionary = sec("gold")
	return maxf(float(g.get("ratio_floor", 0.08)), float(g.get("per_kill_ratio", 0.1)) - float(g.get("ratio_decay_per_stage", 0.0)) * float(s - 1))

static func kill_gold(s: int) -> float:
	var g: Dictionary = sec("gold")
	var v: float = base_hp(s) * gold_ratio(s)
	var until: float = float(g.get("early_bonus_until", 0))
	if float(s) < until:
		v *= 1.0 + float(g.get("early_bonus_max", 0.0)) * (until - float(s)) / until
	if is_warlord(s):
		v *= float(g.get("warlord_gold_mult", 9.0))
	elif is_boss(s):
		v *= float(g.get("boss_gold_mult", 5.0))
	return minf(v, NUM_CAP)

# ------------------------------------------------------------------ heroes
static func hero_table() -> Array:
	## [[unlock_stage, base_cost, base_dps], ...] derived once from balance.json.
	if not _heroes_cache.is_empty():
		return _heroes_cache
	var h: Dictionary = sec("heroes")
	var out: Array = []
	var stages: Array = h.get("roster_unlock_stages", [1])
	for k in stages.size():
		var u: int = int(stages[k])
		if k == 0:
			out.append([u, float(h.get("first_hero_cost", 10.0)), float(h.get("first_hero_dps", 2.0))])
		else:
			var cost: float = base_hp(u) * gold_ratio(u) * float(h.get("unlock_cost_kills", 18.0))
			var dps: float = base_hp(u) / float(h.get("base_dps_hp_seconds", 30.0))
			cost = maxf(cost, float(out[k - 1][1]) * float(h.get("min_cost_step", 5.0)))
			dps = maxf(dps, float(out[k - 1][2]) * float(h.get("min_dps_step", 2.5)))
			out.append([u, cost, dps])
	_heroes_cache = out
	return out

static func hero_count() -> int:
	return hero_table().size()

static func hero_unlock_stage(k: int) -> int:
	return int(hero_table()[k][0])

static func hero_level_cost(k: int, level: int) -> float:
	## Gold to go from `level` to `level + 1` (level 0 = recruit).
	return float(hero_table()[k][1]) * pow(num("heroes", "level_cost_growth", 1.075), float(level))

static func hero_bulk_cost(k: int, level: int, count: int) -> float:
	var g: float = num("heroes", "level_cost_growth", 1.075)
	if count <= 0:
		return 0.0
	return hero_level_cost(k, level) * (pow(g, float(count)) - 1.0) / (g - 1.0)

static func hero_max_affordable(k: int, level: int, gold: float, cap: int = 1000) -> int:
	var g: float = num("heroes", "level_cost_growth", 1.075)
	var c0: float = hero_level_cost(k, level)
	if gold < c0:
		return 0
	var n: int = int(floor(log(gold * (g - 1.0) / c0 + 1.0) / log(g)))
	n = clampi(n, 0, cap)
	while n > 0 and hero_bulk_cost(k, level, n) > gold:
		n -= 1
	return n

static func milestone_count(level: int) -> int:
	return floori(float(level) / num("heroes", "milestone_every", 25))

static func hero_dps(k: int, level: int) -> float:
	if level <= 0:
		return 0.0
	var h: Dictionary = sec("heroes")
	var every: int = int(h.get("milestone_every", 25))
	var n: int = floori(float(level) / float(every))
	var n_early: int = mini(n, floori(float(h.get("milestone_late_from", 100)) / float(every)))
	return float(hero_table()[k][2]) * float(level) * pow(float(h.get("milestone_mult", 2.0)), float(n_early)) * pow(float(h.get("milestone_mult_late", 3.0)), float(n - n_early))

static func next_milestone_level(level: int) -> int:
	var every: int = int(num("heroes", "milestone_every", 25))
	return (floori(float(level) / float(every)) + 1) * every

static func milestone_mult_at(level: int) -> float:
	## Multiplier gained when reaching the milestone at `level`.
	if level >= int(num("heroes", "milestone_late_from", 100)) + int(num("heroes", "milestone_every", 25)):
		return num("heroes", "milestone_mult_late", 3.0)
	return num("heroes", "milestone_mult", 2.0)

# ------------------------------------------------------------------ ascension
static func marks_for(best: int) -> float:
	var a: Dictionary = sec("ascension")
	if best < int(a.get("min_stage", 60)):
		return 0.0
	return floor(float(a.get("mark_coef", 0.3)) * exp(ln_hp(best) * float(a.get("mark_exp", 0.15))))

static func ascend_min_stage() -> int:
	return int(num("ascension", "min_stage", 60))

static func mark_bonus() -> float:
	return num("ascension", "mark_bonus", 0.1)

# ------------------------------------------------------------------ offline
static func offline_gold(rate_per_s: float, seconds: float, mult: float = 1.0) -> float:
	var o: Dictionary = sec("offline")
	var secs: float = minf(seconds, float(o.get("cap_hours", 8.0)) * 3600.0)
	if secs < float(o.get("min_seconds", 60)):
		return 0.0
	return rate_per_s * secs * float(o.get("efficiency", 0.4)) * mult

static func offline_cap_seconds() -> float:
	return num("offline", "cap_hours", 8.0) * 3600.0

# ------------------------------------------------------------------ misc
static func skill_points_between(old_best: int, new_best: int) -> int:
	var every: int = int(num("skill_points", "every_best_stages", 10))
	if new_best <= old_best:
		return 0
	return floori(float(new_best) / float(every)) - floori(float(old_best) / float(every))
