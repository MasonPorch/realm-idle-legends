extends Node
## Realm Idle Legends game state and rules.
## Formulas: scripts/data/Balance.gd (+ resources/balance.json). Persistence: SaveManager.gd.
## Time rules (exploit-proof): daily systems key off a local day index that must strictly
## increase before anything resets; offline time uses a max-seen high-water mark, so rolling
## the device clock back grants nothing and rolling it forward is capped and self-cancelling.

const Balance = preload("res://scripts/data/Balance.gd")
const HeroesData = preload("res://scripts/data/HeroesData.gd")
const GearData = preload("res://scripts/data/GearData.gd")
const SkillsData = preload("res://scripts/data/SkillsData.gd")
const AchievementsData = preload("res://scripts/data/AchievementsData.gd")
const MissionsData = preload("res://scripts/data/MissionsData.gd")
const DailyData = preload("res://scripts/data/DailyData.gd")
const DungeonsData = preload("res://scripts/data/DungeonsData.gd")
const StageVariety = preload("res://scripts/data/StageVariety.gd")
const ThemeArtNames = preload("res://scripts/data/ThemeArt.gd")
const CosmeticsData = preload("res://scripts/data/CosmeticsData.gd")
const WeeklyData = preload("res://scripts/data/WeeklyData.gd")
const MonetizationConfig = preload("res://scripts/data/MonetizationConfig.gd")
const RetentionData = preload("res://scripts/data/RetentionData.gd")
const WorldData = preload("res://scripts/data/WorldData.gd")
const LegionData = preload("res://scripts/data/LegionData.gd")
const ModesData = preload("res://scripts/data/ModesData.gd")
const MetaData = preload("res://scripts/data/MetaData.gd")

signal state_changed
signal tick
signal toast(msg: String)
signal damage_dealt(amount: float, is_tap: bool, is_crit: bool)
signal enemy_defeated(gold: float, was_boss: bool)
signal stage_cleared(stage: int)
signal boss_failed(stage: int)
signal boss_started(stage: int)
signal player_hurt(amount: float)
signal hero_upgraded(index: int, level: int, milestone: bool)
signal skill_used(skill_id: String, amount: float)
signal gear_dropped(item: Dictionary, source: String)
signal ascended(marks_gained: float)
signal offline_ready(seconds: float, gold: float)
signal feature_unlocked(feature: String)
signal mission_completed(index: int)
signal achievement_ready(line_id: String)
signal dungeon_room_cleared(room: int)
signal dungeon_finished(success: bool, rewards: Dictionary)
signal best_stage_reached(stage: int, skill_points: int)
signal reward_granted(summary: String)
signal enemy_enraged(stage: int)
signal kill_streak(count: int)
signal weekly_best(challenge_id: String, score: int)
signal comeback_ready(gems: int)
signal lore_unlocked(scrap_id: String)
signal synergy_discovered(synergy_id: String)
signal rare_event(event_id: String)
signal mastery_cleared(challenge_id: String)
signal mark_node_bought(node_id: String)
signal unlock_ceremony(feature: String)
## World signals
signal boss_phase_changed(phase: int, mechanics: Array)
signal boss_mechanic(event: String)          # weak_hit, shield_up, shield_break, slam_wind, slam_hit, slam_interrupt, enrage_clock, enrage
signal biome_entered(biome_id: String)
signal codex_new(monster_id: String)
signal hero_promoted(index: int, tier: int)
signal skill_combo(combo_id: String)
signal soulstones_gained(amount: int)
signal trial_floor_cleared(kind: String, floor: int, reward: Dictionary)
signal trial_finished(kind: String, summary: Dictionary)
signal expedition_done(route_id: String, reward: Dictionary)
signal event_milestone(event_id: String, pts: int)
signal transcended(sigils: int)
signal relic_found(relic_id: String, level: int)

const SAVE_SCHEMA := 6
const PLAYER_MAX_HP := 100.0
const HERO_ATTACK_INTERVAL := 0.5
const NORMAL_HIT_INTERVAL := 1.6
const NORMAL_HIT_PCT := 2.5
const NORMAL_REGEN_PCT := 4.0
const BOSS_HIT_INTERVAL := 1.25
## The boss holds its attacks for this long after it appears (FightArena.INTRO_LEN banner),
## and the boss timer does not run during it.
const BOSS_INTRO_SECONDS := 1.9
var boss_grace: float = 0.0
const MAX_TAPS_PER_SEC := 20
const INVENTORY_CAP := 60
const GOLD_MAX := 1.0e300   # far beyond reachable play; guards float overflow
const SUMMON_PITY := 10
const FEATURES := ["heroes", "skills", "goals", "gear", "shop", "dungeon", "ascend", "realm"]
const FTUE_DONE := 7

# ---------------------------------------------------------------- persistent state
var gold: float = 0.0
var gems: int = 50
var tickets: int = 1
var essence: int = 0
var marks: float = 0.0
var ascensions: int = 0
var stage: int = 1
var wave: int = 0
var run_best: int = 1
var best_stage: int = 1
var farming: bool = false
var hero_levels: Array = []
var skill_points: int = 1
var skill_levels: Dictionary = {}
var equipped: Dictionary = {}
var inventory: Array = []
var summons_since_epic: int = 0
var stats: Dictionary = {}
var achievements: Dictionary = {}      # line_id -> number of tiers claimed
var missions: Dictionary = {}
var daily: Dictionary = {"last_day": -1, "claims": 0}
var dungeon_state: Dictionary = {"day": -1, "runs_used": 0}
var ads_state: Dictionary = {"day": -1, "boost": 0, "gems": 0}
var boost_seconds: float = 0.0
var entitlements: Dictionary = {}      # "supporter": true, "starter_pack": true
var processed_tokens: Array = []
var cosmetics: Dictionary = {"owned": ["tint_default", "frame_default", "title_default", "skin_default", "tap_default", "theme_default"], "tint": "tint_default", "frame": "frame_default", "title": "title_default", "skin": "skin_default", "tap": "tap_default", "theme": "theme_default"}
var features: Dictionary = {}
var ftue_step: int = 0
var created_unix: int = 0
var last_active_unix: int = 0
var max_seen_unix: int = 0
var play_seconds: float = 0.0
var migration_notice: String = ""
var weekly: Dictionary = {}          # week, id, progress, best, claimed_gems
var comeback: Dictionary = {"last_day": -1}  # last day index a comeback bonus was claimed
var pending_comeback_gems: int = 0
var mark_path: Array = []                 # purchased Legend Mark Path node ids
var mastery: Dictionary = {"active": "", "bests": {}, "cleared": []}
var lore_owned: Array = []
var synergies_found: Array = []
var daily_mod: Dictionary = {"day": -1, "id": "", "active": false}
var title_id: String = "title_default"
var pending_unlocks: Array = []           # feature ids waiting for ceremony CTA
var last_away_seconds: float = 0.0        # for Welcome Back card
## Systems that persist: codex (kills per species, bosses beaten, biomes seen).
var v4: Dictionary = {}

# ---------------------------------------------------------------- runtime state
var enemy_hp: float = 1.0
var enemy_max_hp: float = 1.0
var enemy_name: String = ""
var enemy_traits: String = ""
var enemy_archetype: String = ""
## Combat: art id of the foe on screen, elite affix, boss record + live mechanic state.
var enemy_art: String = "forest"
var enemy_elite: String = ""
var enemy_split: bool = false               # this foe is the half of a splitting elite
var boss_def: Dictionary = {}
var boss_phase: int = 0
var mech: Dictionary = {}
var _split_pending: bool = false
var _strike_t: float = 0.0
var _echo_n: int = 0
var _tide_t: float = 0.0
var _legion_cache: Dictionary = {}
var _skill_used_at: Dictionary = {}   # Combo window (play_seconds of each skill's last cast)
var empower_taps: int = 0
var empower_mult: float = 1.0
var profile: Dictionary = {}
var player_hp: float = PLAYER_MAX_HP
var player_max_hp: float = PLAYER_MAX_HP
var in_boss: bool = false
var enraged: bool = false
var dungeon_active: bool = false
var dungeon_room: int = 0
# Modes. A trial (Tower climb or Boss Rush) runs inside the dungeon framework
# (dungeon_active = true) with trial_kind set; mode_rule is the active modifier set.
var trial_kind: String = ""
var trial_floor: int = 0
var mode_rule: Dictionary = {}
var dungeon_depth: int = 1
var _trial_sum: Dictionary = {}
var _rush_line: Array = []
var skill_cds: Dictionary = {}
var buff_gold_t: float = 0.0
var buff_gold_mult: float = 1.0
var _midas_on: bool = false   # Midas boost already in this Gold Rush
var buff_dps_t: float = 0.0
var buff_dps_mult: float = 1.0
var pending_offline: Dictionary = {}
var paused: bool = false
var time_override_unix: int = -1       # tests only
var rng := RandomNumberGenerator.new()

var _hero_timer: float = 0.0
var _enemy_timer: float = 0.0
var _tick_timer: float = 0.0
var _day_timer: float = 0.0
var _respawn_t: float = 0.0
var _tap_window_t: float = 0.0
var _taps_in_window: int = 0
var _dps_cache: float = -1.0
var _cached_day: int = -99999
var _blessing: Dictionary = {}
var _booted: bool = false
var kill_streak_count: int = 0
var _kill_streak_t: float = 0.0
var _boss_hit_telegraph: float = 0.0   # seconds until next boss hit (for UI pulse)
var _combat_dirty: bool = false

func _ready() -> void:
	rng.randomize()
	reset_all(false)
	call_deferred("_boot")

func _boot() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.load_game()
	_booted = true
	check_day()
	compute_offline()
	check_unlocks()
	state_changed.emit()

# ================================================================= time helpers
func now_unix() -> int:
	if time_override_unix >= 0:
		return time_override_unix
	return int(Time.get_unix_time_from_system())

func day_index_for(unix: int) -> int:
	var bias_min: int = 0
	if time_override_unix < 0:
		bias_min = int(Time.get_time_zone_from_system().get("bias", 0))
	return floori(float(unix + bias_min * 60) / 86400.0)

func day_index() -> int:
	return day_index_for(now_unix())

func check_day() -> void:
	## Lazily roll daily systems forward. A smaller day index (clock rolled back) never resets.
	var d: int = day_index()
	if d == _cached_day:
		return
	_cached_day = d
	_blessing = DailyData.blessing_for_day(d)
	if d > int(missions.get("day", -1)):
		_new_missions(d)
	if d > int(dungeon_state.get("day", -1)):
		dungeon_state = {"day": d, "runs_used": 0}
	if d > int(ads_state.get("day", -1)):
		ads_state = {"day": d, "boost": 0, "gems": 0}
	_ensure_weekly(d)
	_dps_cache = -1.0

func blessing() -> Dictionary:
	if _blessing.is_empty():
		_blessing = DailyData.blessing_for_day(day_index())
	return _blessing

# ================================================================= reset / defaults
func reset_all(emit: bool = true) -> void:
	_legion_cache = {}
	_skill_used_at = {}
	empower_taps = 0
	gold = 0.0
	gems = 50
	tickets = 1
	essence = 0
	marks = 0.0
	ascensions = 0
	stage = 1
	wave = 0
	run_best = 1
	best_stage = 1
	farming = false
	hero_levels = []
	for i in HeroesData.count():
		hero_levels.append(0)
	hero_levels[0] = 1
	skill_points = int(Balance.num("skill_points", "start", 1))
	skill_levels = {"power_strike": 1}
	equipped = {}
	for s in GearData.SLOTS:
		equipped[s] = null
	inventory = []
	summons_since_epic = 0
	stats = _default_stats()
	v4 = _default_v4()
	mech = {}
	boss_def = {}
	enemy_elite = ""
	_split_pending = false
	achievements = {}
	missions = {}
	daily = {"last_day": -1, "claims": 0}
	dungeon_state = {"day": -1, "runs_used": 0}
	ads_state = {"day": -1, "boost": 0, "gems": 0}
	boost_seconds = 0.0
	entitlements = {}
	processed_tokens = []
	cosmetics = {"owned": ["tint_default", "frame_default", "title_default", "skin_default", "tap_default", "theme_default"], "tint": "tint_default", "frame": "frame_default", "title": "title_default", "skin": "skin_default", "tap": "tap_default", "theme": "theme_default"}
	features = {}
	ftue_step = 0
	created_unix = now_unix()
	last_active_unix = now_unix()
	max_seen_unix = now_unix()
	play_seconds = 0.0
	migration_notice = ""
	pending_offline = {}
	weekly = {}
	comeback = {"last_day": -1}
	pending_comeback_gems = 0
	mark_path = []
	mastery = {"active": "", "bests": {}, "cleared": []}
	lore_owned = []
	synergies_found = []
	daily_mod = {"day": -1, "id": "", "active": false}
	title_id = "title_default"
	pending_unlocks = []
	last_away_seconds = 0.0
	kill_streak_count = 0
	_kill_streak_t = 0.0
	skill_cds = {}
	buff_gold_t = 0.0
	buff_dps_t = 0.0
	dungeon_active = false
	dungeon_room = 0
	trial_kind = ""
	trial_floor = 0
	mode_rule = {}
	dungeon_depth = 1
	_trial_sum = {}
	_rush_line = []
	_cached_day = -99999
	_dps_cache = -1.0
	check_day()
	_spawn_enemy()
	if emit:
		state_changed.emit()

func _default_v4() -> Dictionary:
	return {"codex": {}, "boss_kills": {}, "lt_kills": {}, "biomes_seen": [], "elite_kills": 0, "weak_hits": 0, "shield_breaks": 0, "interrupts": 0,
		"souls": 0, "souls_total": 0, "promo": {}, "talents": {}, "loadout": SkillsData.DEFAULT_LOADOUT.duplicate(), "combos": 0,
		"boss_loot": [], "reforges": 0,
		"tower_best": 0, "rush": {"day": -1, "runs": 0, "best": 0, "clears": 0}, "event": {"week": -1, "id": "", "pts": 0, "claimed": []},
		"expeditions": [], "exp_done": 0, "depth_best": 0,
		"sigils": 0, "transcends": 0, "asc_since": 0, "relics": {}, "stars": {}, "wq": {"week": -1, "ids": [], "base": {}, "claimed": [], "bonus": false}}

## Save validation for the 4.x block: unknown keys dropped, counts clamped, ids must be strings.
func _sanitize_v4(raw: Variant) -> Dictionary:
	var out: Dictionary = _default_v4()
	if not raw is Dictionary:
		return out
	for k in ["codex", "boss_kills"]:
		var src: Variant = raw.get(k, {})
		if src is Dictionary:
			for key in src.keys():
				if typeof(key) == TYPE_STRING and str(key).length() <= 64 and (k != "codex" or WorldData.SPECIES.has(str(key))):
					out[k][str(key)] = _inum(src[key], 0, 1000000000, 0)
	# Lieutenants per biome; older saves kept them in boss_kills under stage-dependent names,
	# so those entries move here (matched by the biome's lieutenant species).
	var lks: Variant = raw.get("lt_kills", {})
	if lks is Dictionary:
		for key in lks.keys():
			if typeof(key) == TYPE_STRING and not WorldData.biome_by_id(str(key)).is_empty():
				out.lt_kills[str(key)] = _inum(lks[key], 0, 1000000000, 0)
	var named: Dictionary = {}
	for b in WorldData.BIOMES:
		named[str((b.boss as Dictionary).name)] = true
	for w in WorldData.WARLORDS:
		named[str(w.name)] = true
	for key in (out.boss_kills as Dictionary).keys():
		if named.has(key):
			continue
		var n: int = int(out.boss_kills[key])
		out.boss_kills.erase(key)
		for b in WorldData.BIOMES:
			if str(key).ends_with(" " + str(WorldData.species(str(b.lt)).name)):
				out.lt_kills[str(b.id)] = int(out.lt_kills.get(str(b.id), 0)) + n
				break
	var bs: Variant = raw.get("biomes_seen", [])
	if bs is Array:
		for x in bs:
			if typeof(x) == TYPE_STRING and not WorldData.biome_by_id(str(x)).is_empty() and not out.biomes_seen.has(str(x)):
				out.biomes_seen.append(str(x))
	var bl: Variant = raw.get("boss_loot", [])
	if bl is Array:
		for x in bl:
			if typeof(x) == TYPE_STRING and not GearData.loot_def(str(x)).is_empty() and not out.boss_loot.has(str(x)):
				out.boss_loot.append(str(x))
	for k in ["elite_kills", "weak_hits", "shield_breaks", "interrupts", "souls", "souls_total", "combos", "reforges"]:
		out[k] = _inum(raw.get(k, 0), 0, 1000000000, 0)
	# Legion: promotion tiers and talent picks keyed by hero index.
	var pr: Variant = raw.get("promo", {})
	if pr is Dictionary:
		for key in pr.keys():
			var hi: int = int(str(key)) if str(key).is_valid_int() else -1
			if hi >= 0 and hi < HeroesData.count():
				var t: int = _inum(pr[key], 0, LegionData.TIERS.size() - 1, 0)
				if t > 0:
					out.promo[str(hi)] = t
	var tl: Variant = raw.get("talents", {})
	if tl is Dictionary:
		for key in tl.keys():
			var hi2: int = int(str(key)) if str(key).is_valid_int() else -1
			if hi2 >= 0 and hi2 < HeroesData.count() and tl[key] is Array:
				var picks: Array = [-1, -1, -1]
				for r in mini((tl[key] as Array).size(), 3):
					picks[r] = _inum(tl[key][r], -1, 1, -1)
				out.talents[str(hi2)] = picks
	var lo: Variant = raw.get("loadout", null)
	if lo is Array:
		var clean: Array = []
		for x in lo:
			if typeof(x) == TYPE_STRING and SkillsData.ACTIVE_IDS.has(str(x)) and not clean.has(str(x)) and clean.size() < SkillsData.LOADOUT_SIZE:
				clean.append(str(x))
		if not clean.is_empty():
			out.loadout = clean
	_sanitize_modes(raw, out)
	_sanitize_meta(raw, out)
	return out

## Meta save block: Sigils, Transcendence counts, relic levels, weekly quests.
func _sanitize_meta(raw: Dictionary, out: Dictionary) -> void:
	for k in ["sigils", "transcends", "asc_since"]:
		out[k] = _inum(raw.get(k, 0), 0, 1000000, 0)
	var rl: Variant = raw.get("relics", {})
	if rl is Dictionary:
		for key in rl.keys():
			if typeof(key) == TYPE_STRING and not MetaData.relic(str(key)).is_empty():
				var lv: int = _inum(rl[key], 0, MetaData.RELIC_MAX, 0)
				if lv > 0:
					out.relics[str(key)] = lv
	var st_dict: Variant = raw.get("stars", {})
	if st_dict is Dictionary:
		for key in st_dict.keys():
			if typeof(key) == TYPE_STRING and not MetaData.constellation(str(key)).is_empty():
				var slv: int = _inum(st_dict[key], 0, 1000000, 0)
				if slv > 0:
					out.stars[str(key)] = slv
	var wq: Variant = raw.get("wq", {})
	if wq is Dictionary:
		var ids: Array = []
		var idv: Variant = wq.get("ids", [])
		if idv is Array:
			for x in idv:
				if typeof(x) == TYPE_STRING and not MetaData.weekly_def(str(x)).is_empty() and not ids.has(str(x)) and ids.size() < MetaData.WEEKLY_COUNT:
					ids.append(str(x))
		var base: Dictionary = {}
		var bv: Variant = wq.get("base", {})
		if bv is Dictionary:
			for key in bv.keys():
				if typeof(key) == TYPE_STRING and str(key).length() <= 32:
					base[str(key)] = float(_inum(bv[key], 0, 2000000000, 0))
		var cl: Array = []
		var cv: Variant = wq.get("claimed", [])
		if cv is Array:
			for x in cv:
				var xi: int = _inum(x, -1, 100000, -1)
				if xi >= 0 and xi < ids.size() and not cl.has(xi):
					cl.append(xi)
		out.wq = {"week": _inum(wq.get("week", -1), -1, 100000000, -1), "ids": ids, "base": base, "claimed": cl,
			"bonus": bool(wq.get("bonus", false)) if typeof(wq.get("bonus", false)) == TYPE_BOOL else false}

## Modes save block: Tower record, Boss Rush day, weekly event, expeditions, depths.
func _sanitize_modes(raw: Dictionary, out: Dictionary) -> void:
	out.tower_best = _inum(raw.get("tower_best", 0), 0, ModesData.MAX_FLOOR, 0)
	out.exp_done = _inum(raw.get("exp_done", 0), 0, 1000000000, 0)
	out.depth_best = _inum(raw.get("depth_best", 0), 0, ModesData.MAX_DEPTH, 0)
	var ru: Variant = raw.get("rush", {})
	if ru is Dictionary:
		out.rush = {"day": _inum(ru.get("day", -1), -1, 100000000, -1), "runs": _inum(ru.get("runs", 0), 0, 99, 0),
			"best": _inum(ru.get("best", 0), 0, ModesData.RUSH_LEN, 0), "clears": _inum(ru.get("clears", 0), 0, 1000000000, 0)}
	var ev: Variant = raw.get("event", {})
	if ev is Dictionary:
		var eid: String = str(ev.get("id", "")) if typeof(ev.get("id", "")) == TYPE_STRING else ""
		if ModesData.event_by_id(eid).is_empty():
			eid = ""
		var cl: Array = []
		var clv: Variant = ev.get("claimed", [])
		if clv is Array:
			for x in clv:
				var xi: int = _inum(x, -1, 100000, -1)
				if xi >= 0 and xi < ModesData.EVENT_MILESTONES.size() and not cl.has(xi):
					cl.append(xi)
		out.event = {"week": _inum(ev.get("week", -1), -1, 100000000, -1), "id": eid, "pts": _inum(ev.get("pts", 0), 0, 100000, 0), "claimed": cl}
	var ex: Variant = raw.get("expeditions", [])
	if ex is Array:
		var used: Dictionary = {}
		for e in ex:
			if not e is Dictionary or (out.expeditions as Array).size() >= ModesData.EXPEDITION_SLOTS:
				continue
			var r: Dictionary = ModesData.route_by_id(str(e.get("route", "")))
			if r.is_empty() or not e.get("heroes", null) is Array:
				continue
			var hs: Array = []
			for h in e.heroes:
				var hi: int = _inum(h, -1, 100000, -1)
				if hi >= 0 and hi < HeroesData.count() and not used.has(hi) and not hs.has(hi):
					hs.append(hi)
			if hs.size() != int(r.heroes):
				continue
			for hi in hs:
				used[hi] = true
			(out.expeditions as Array).append({"route": str(r.id), "heroes": hs, "start": _inum(e.get("start", 0), 0, 4000000000, 0)})

func _default_stats() -> Dictionary:
	return {"kills": 0, "bosses": 0, "taps": 0, "crits": 0, "hero_levels": 0, "max_hero_level": 1, "max_heroes_owned": 1,
		"summons": 0, "dungeons_cleared": 0, "items_salvaged": 0, "gear_upgrades": 0, "skills_used": 0,
		"missions_completed": 0, "rarest_found": -1, "lifetime_gold": 0.0, "stages": 0, "ascensions": 0,
		"boss_fails": 0, "ads_watched": 0, "daily_claims": 0, "tower_floors": 0, "rush_bosses": 0}

# ================================================================= main loop
func _process(delta: float) -> void:
	if paused or not _booted:
		return
	var dt: float = minf(delta, 0.25)
	play_seconds += dt
	_update_timers(dt)
	_combat(dt)
	_tick_timer += dt
	if _tick_timer >= 0.2:
		_tick_timer = 0.0
		tick.emit()
	_day_timer += dt
	if _day_timer >= 5.0:
		_day_timer = 0.0
		_touch_time()
		check_day()
		if _combat_dirty and (in_boss or dungeon_active):
			_combat_dirty = false
			_autosave()

func _touch_time() -> void:
	var n: int = now_unix()
	if n >= max_seen_unix:
		max_seen_unix = n
		last_active_unix = n

func _update_timers(dt: float) -> void:
	for sid in skill_cds.keys():
		skill_cds[sid] = maxf(0.0, float(skill_cds[sid]) - dt)
	if buff_gold_t > 0.0:
		buff_gold_t = maxf(0.0, buff_gold_t - dt)
	if buff_dps_t > 0.0:
		buff_dps_t = maxf(0.0, buff_dps_t - dt)
		if buff_dps_t <= 0.0:
			_dps_cache = -1.0
	if boost_seconds > 0.0:
		boost_seconds = maxf(0.0, boost_seconds - dt)
	if _tap_window_t > 0.0:
		_tap_window_t -= dt
	else:
		_tap_window_t = 1.0
		_taps_in_window = 0
	if _kill_streak_t > 0.0:
		_kill_streak_t -= dt
		if _kill_streak_t <= 0.0:
			kill_streak_count = 0

func _combat(dt: float) -> void:
	if _respawn_t > 0.0:
		_respawn_t -= dt
		if _respawn_t <= 0.0:
			_spawn_enemy()
		return
	if boss_grace > 0.0:
		# Entrance banner: a clean stand-off. The boss neither attacks nor takes damage,
		# the hero holds, and the timer stands still, so the 1.9 s banner changes nothing about
		# the fight itself (economy_sim only adds it to the wall-clock time of a boss attempt).
		boss_grace = maxf(0.0, boss_grace - dt)
		_boss_hit_telegraph = 0.0
		return
	_world_tick(dt)
	if _respawn_t > 0.0:
		return
	# Hero auto-attacks
	_hero_timer += dt
	while _hero_timer >= HERO_ATTACK_INTERVAL and _respawn_t <= 0.0:
		_hero_timer -= HERO_ATTACK_INTERVAL
		var dmg: float = get_dps() * HERO_ATTACK_INTERVAL * (1.0 - armor_after_pierce(float(profile.get("armor", 0.0))))
		if dmg > 0.0:
			_apply_damage(dmg, false, false)
	if _respawn_t > 0.0:
		return
	# Regen
	var regen: float = float(profile.get("regen", 0.0))
	if regen > 0.0:
		enemy_hp = minf(enemy_max_hp, enemy_hp + enemy_max_hp * regen * dt)
	# Enemy fights back
	var boss_like: bool = in_boss or dungeon_active
	if not enraged and boss_like and float(profile.get("enrage", 0.0)) >= 0.3 and enemy_hp < enemy_max_hp * 0.5:
		enraged = true
		_combat_dirty = true
		enemy_enraged.emit(stage)
	if float(mech.get("stun_t", 0.0)) > 0.0:
		_boss_hit_telegraph = 0.0
		return   # A stunned boss (ward broken / blow interrupted) does not attack
	_enemy_timer += dt
	var interval: float = BOSS_HIT_INTERVAL if boss_like else NORMAL_HIT_INTERVAL
	interval /= float(active_rule().get("enemy_speed", 1.0))
	if enemy_elite == "enraged":
		interval /= float(WorldData.AFFIXES.enraged.speed)
	var rx_c: Dictionary = retention_effects()
	if bool(rx_c.get("swift_foes", false)):
		interval *= 0.67
	if enraged:
		interval *= 0.8
	if boss_like:
		_boss_hit_telegraph = maxf(0.0, interval - _enemy_timer)
	else:
		_boss_hit_telegraph = 0.0
	if _enemy_timer >= interval:
		_enemy_timer = 0.0
		_boss_hit_telegraph = interval
		var hit: float
		if boss_like:
			hit = PLAYER_MAX_HP * BOSS_HIT_INTERVAL / boss_window_seconds()
			_combat_dirty = true
		else:
			hit = PLAYER_MAX_HP * NORMAL_HIT_PCT / 100.0
		if bool(retention_effects().get("glass_cannon", false)):
			hit *= 2.0
		player_hp -= hit
		player_hurt.emit(hit)
		if player_hp <= 0.0:
			player_hp = 0.0
			_on_player_defeated()
			return
	if not boss_like:
		player_hp = minf(PLAYER_MAX_HP, player_hp + PLAYER_MAX_HP * NORMAL_REGEN_PCT / 100.0 * dt)

func boss_window_seconds() -> float:
	var base: float = Balance.num("combat", "boss_window_seconds", 30.0)
	if dungeon_active:
		base = 60.0 if trial_kind == "" else (base if trial_kind == "tower" else base * 1.5)
	base *= float(active_rule().get("boss_time", 1.0))
	var rx: Dictionary = retention_effects()
	base *= 1.0 + float(rx.get("boss_tempo", 0.0))
	base *= 1.0 + minf(legion("btime"), 0.5)
	var hp_bonus: float = float(rx.get("boss_hp_pct", 0.0))
	# boss_hp_pct stretches the window slightly (more effective HP time)
	base *= 1.0 + hp_bonus * 0.5
	return base / (1.0 - get_toughness())

func boss_time_left() -> float:
	## Seconds until the hero falls at the current boss hit rate.
	var interval: float = BOSS_HIT_INTERVAL * (0.8 if enraged else 1.0)
	var hit: float = PLAYER_MAX_HP * BOSS_HIT_INTERVAL / boss_window_seconds()
	return player_hp / hit * interval

# ================================================================= enemies
## Visual theme of today's dungeon (crypt skeletons, forge fire skulls, spire angels).
func dungeon_theme() -> String:
	if trial_kind == "tower":
		return str(ModesData.tower_biome(trial_floor).get("bg", "dungeon"))
	if trial_kind == "rush" and trial_floor >= 1 and trial_floor <= _rush_line.size():
		return str(WorldData.BIOMES[int(_rush_line[trial_floor - 1])].get("bg", "dungeon"))
	return str(DungeonsData.dungeon_for_day(day_index()).get("theme", "dungeon"))

func _spawn_enemy() -> void:
	_respawn_t = 0.0
	enraged = false
	_enemy_timer = 0.0
	if dungeon_active and trial_kind != "":
		_spawn_trial()
	elif dungeon_active:
		var ds: int = maxi(1, run_best)
		profile = StageVariety.combat_profile(ds)
		profile["armor"] = minf(float(profile.armor), 0.3)
		enemy_max_hp = Balance.base_hp(ds) * Balance.num("dungeon", "hp_mult", 3.0) * DungeonsData.room_hp_mult(dungeon_room) * ModesData.depth_hp(dungeon_depth)
		_apply_mode_rule_to_profile()
		var dd: Dictionary = DungeonsData.dungeon_for_day(day_index())
		var dtheme: String = str(dd.get("theme", "dungeon"))
		enemy_art = dtheme
		enemy_elite = ""
		boss_def = {}
		mech = {}
		enemy_name = "%s · Room %d/%d" % [ThemeArtNames.monster_name(dtheme, dungeon_room + day_index(), "normal"), dungeon_room, DungeonsData.ROOM_COUNT]
		if dungeon_room >= DungeonsData.ROOM_COUNT:
			enemy_name = ThemeArtNames.monster_name(dtheme, day_index(), "boss")
		in_boss = false
		boss_grace = 0.0
	else:
		profile = StageVariety.combat_profile(stage)
		in_boss = Balance.is_boss(stage) and not farming
		var s_hp: int = stage
		enemy_max_hp = Balance.enemy_hp(s_hp) * float(profile.hp_mult) if in_boss else Balance.base_hp(s_hp) * float(profile.hp_mult)
		enemy_name = str(profile.enemy_name)
		enemy_elite = ""
		enemy_split = false
		boss_def = {}
		mech = {}
		boss_phase = 0
		if in_boss:
			boss_def = WorldData.boss_for(stage, Balance.warlord_every())
			enemy_art = str(boss_def.get("art", "dungeon"))
			if enemy_name.length() > 24:
				enemy_name = str(boss_def.get("name", enemy_name))   # Long titles stay on the banner
		elif _split_pending:
			# Splitting elite: its second half, same species, 40% HP, no wave credit.
			_split_pending = false
			enemy_split = true
			enemy_max_hp *= float(WorldData.AFFIXES.splitting.split)
			enemy_name = "Split " + StageVariety.normal_enemy_name(stage, wave)
		else:
			enemy_art = WorldData.monster_for(stage, wave)
			enemy_name = StageVariety.normal_enemy_name(stage, wave)
			enemy_elite = "" if farming and Balance.is_boss(stage) else WorldData.elite_affix(stage, wave)
			if enemy_elite != "":
				var af: Dictionary = WorldData.AFFIXES[enemy_elite]
				profile = profile.duplicate()
				enemy_max_hp *= float(af.get("hp", 1.0))
				profile["armor"] = minf(float(profile.armor) + float(af.get("armor", 0.0)), 0.5)
				profile["regen"] = maxf(float(profile.regen), float(af.get("regen", 0.0)))
				profile["gold_mult"] = float(profile.gold_mult) * WorldData.ELITE_GOLD
				profile["traits"] = (str(af.name) + " (" + str(af.desc) + ")") + (", " + str(profile.traits) if str(profile.traits) != "" else "")
				enemy_name = "%s %s" % [str(af.name), enemy_name]
		boss_grace = BOSS_INTRO_SECONDS if in_boss else 0.0
		if in_boss:
			player_hp = PLAYER_MAX_HP
			_enter_phase(0)
			boss_started.emit(stage)
	enemy_traits = str(profile.get("traits", ""))
	enemy_archetype = str(profile.get("archetype_name", ""))
	enemy_hp = enemy_max_hp

func _apply_damage(dmg: float, is_tap: bool, crit: bool) -> void:
	if _respawn_t > 0.0 or enemy_hp <= 0.0:
		return
	if boss_grace > 0.0:
		return   # Invulnerable during the entrance banner
	dmg *= foe_damage_mult()   # Legion / passives: boss, elite, execute
	if float(mech.get("shield", 0.0)) > 0.0:
		# Ward: hero attacks do half to it, taps 1.5x; breaking it stuns the boss.
		var sd: float = dmg * (1.5 if is_tap else 0.5) * (1.0 + legion("ward") + skill_passive("passive_ward"))
		mech.shield = maxf(0.0, float(mech.shield) - sd)
		damage_dealt.emit(dmg, is_tap, crit)
		if float(mech.shield) <= 0.0:
			mech.stun_t = 2.5
			v4.shield_breaks = int(v4.get("shield_breaks", 0)) + 1
			boss_mechanic.emit("shield_break")
		return
	enemy_hp -= dmg
	if in_boss or dungeon_active:
		_combat_dirty = true
	damage_dealt.emit(dmg, is_tap, crit)
	if enemy_hp <= 0.0:
		enemy_hp = 0.0
		_on_enemy_dead()
	elif boss_mech_on() and not boss_def.is_empty():
		var ph: int = _phase_for_hp()
		if ph > boss_phase:
			_enter_phase(ph)

func _on_enemy_dead() -> void:
	_respawn_t = Balance.num("combat", "respawn_seconds", 0.35)
	_hero_timer = 0.0
	stats.kills = int(stats.kills) + 1
	_mission_bump("kills", 1)
	_bump_weekly("kills", 1)
	kill_streak_count += 1
	_kill_streak_t = 2.4
	if kill_streak_count in [5, 10, 25, 50] or (kill_streak_count > 0 and kill_streak_count % 100 == 0):
		kill_streak.emit(kill_streak_count)
	_codex_kill()
	if dungeon_active and trial_kind != "":
		_trial_won()
		return
	if dungeon_active:
		_dungeon_room_done()
		return
	var was_boss: bool = in_boss
	if enemy_elite == "splitting":
		_split_pending = true
	var g: float = Balance.kill_gold(stage) * float(profile.get("gold_mult", 1.0)) * get_gold_mult()
	if was_boss:
		g *= float(blessing().get("boss_gold", 1.0))
	add_gold(g)
	enemy_defeated.emit(g, was_boss)
	if was_boss:
		_on_boss_killed()
		return
	if _split_pending:
		check_unlocks()
		return
	enemy_split = false
	wave += 1
	if wave >= Balance.kills_per_stage():
		wave = 0
		if farming:
			stage_cleared.emit(stage)
		else:
			_advance_stage()
	check_unlocks()

func _on_boss_killed() -> void:
	stats.bosses = int(stats.bosses) + 1
	_mission_bump("bosses", 1)
	_bump_weekly("bosses", 1)
	var cleared: int = stage
	var first_clear: bool = cleared >= best_stage
	if first_clear:
		var gem_gain: int = int(Balance.num("gems", "warlord_first_clear", 25)) if Balance.is_warlord(cleared) else int(Balance.num("gems", "first_boss_clear", 5))
		gems += gem_gain
		var min_r: String = "rare" if Balance.is_warlord(cleared) else "common"
		_drop_boss_gear(min_r)
	elif rng.randf() < Balance.num("gear", "boss_drop_repeat", 0.25):
		_drop_boss_gear("common")
	_drop_boss_loot()
	# Soulstones for the Legion: first clears by boss kind, repeat kills 20% for one.
	if first_clear:
		_grant_souls(int(LegionData.SOUL_FIRST.get(str(boss_def.get("kind", "lieutenant")), 1)))
	elif rng.randf() < LegionData.SOUL_REPEAT_CHANCE + minf(legion("soul"), 0.5):
		_grant_souls(1)
	player_hp = PLAYER_MAX_HP
	in_boss = false
	wave = 0
	_mastery_on_boss_cleared(stage)
	_advance_stage()
	check_unlocks()
	check_lore_unlocks()
	_roll_rare_event()

func _advance_stage() -> void:
	var cleared: int = stage
	stage += 1
	stats.stages = int(stats.stages) + 1
	_mission_bump("stages", 1)
	_bump_weekly("stages", 1)
	stage_cleared.emit(cleared)
	if WorldData.is_first_of_biome(stage):
		_note_biome()
	if cleared % 3 == 0:
		_roll_rare_event()
	check_lore_unlocks()
	if stage > run_best:
		run_best = stage
	if stage > best_stage:
		var sp: int = Balance.skill_points_between(best_stage, stage)
		best_stage = stage
		if sp > 0:
			skill_points += sp
		best_stage_reached.emit(stage, sp)
		var an: Node = get_node_or_null("/root/Analytics")
		if an != null:
			an.record_max("best_stage", best_stage)
		_check_achievements_ready()
	_autosave()

func _on_player_defeated() -> void:
	if dungeon_active and trial_kind != "":
		_finish_trial(false)
		return
	if dungeon_active:
		_finish_dungeon(false)
		return
	stats.boss_fails = int(stats.boss_fails) + 1
	var failed: int = stage
	farming = true
	stage = maxi(1, stage - 1)
	wave = 0
	player_hp = PLAYER_MAX_HP
	in_boss = false
	_respawn_t = 0.6
	enemy_hp = 0.0
	boss_failed.emit(failed)
	_analytics("boss_fail")
	state_changed.emit()

func challenge_boss() -> bool:
	if not farming or dungeon_active:
		return false
	farming = false
	stage += 1
	# Keep run/best coherent (mirrors _advance_stage). Farming after a boss fail is normally
	# stage == run_best - 1; also covers the stage-1 edge case (stage > run_best).
	if stage > run_best:
		run_best = stage
	if stage > best_stage:
		var sp: int = Balance.skill_points_between(best_stage, stage)
		best_stage = stage
		if sp > 0:
			skill_points += sp
		best_stage_reached.emit(stage, sp)
	wave = 0
	player_hp = PLAYER_MAX_HP
	_spawn_enemy()
	state_changed.emit()
	return true

func boss_ready_estimate() -> float:
	## Predicted seconds to kill the next boss / window. < 0.8 = "you're ready".
	var s: int = stage + 1 if farming else stage
	var hp: float = Balance.enemy_hp(s) * float(StageVariety.combat_profile(s).hp_mult)
	var eff: float = get_dps() * 1.12 + get_tap_damage_avg() * 2.0
	return (hp / maxf(eff, 1e-9)) / boss_window_seconds()

# ================================================================= World: bosses, rules, codex
const SLAM_TAPS := 5
const SLAM_EVERY := 12.0
const SLAM_WIND := 2.5
const SLAM_HIT := 1.5           # an uninterrupted heavy blow = 1.5 normal boss hits
const ENRAGE_CLOCK := 20.0
const SHIELD_PCT := 0.12
const WEAK_ON := 4.0
const WEAK_OFF := 1.5

func _phase_count() -> int:
	return maxi(1, (boss_def.get("phases", [[]]) as Array).size())

func _phase_for_hp() -> int:
	var n: int = _phase_count()
	var frac: float = enemy_hp / maxf(enemy_max_hp, 1e-9)
	return clampi(int(floor((1.0 - frac) * float(n))), 0, n - 1)

func phase_mechanics(ph: int = -1) -> Array:
	var phases: Array = boss_def.get("phases", [[]])
	var i: int = boss_phase if ph < 0 else ph
	if phases.is_empty():
		return []
	return phases[clampi(i, 0, phases.size() - 1)]

func _enter_phase(ph: int) -> void:
	boss_phase = ph
	var ms: Array = phase_mechanics(ph)
	var keep_stun: float = float(mech.get("stun_t", 0.0))
	mech = {"stun_t": keep_stun}
	if ms.has("shield"):
		mech.shield_max = enemy_max_hp * SHIELD_PCT
		mech.shield = mech.shield_max
		boss_mechanic.emit("shield_up")
	if ms.has("weak"):
		mech.weak_t = WEAK_ON
		mech.weak_on = true
		mech.weak_i = 0
	if ms.has("slam"):
		mech.slam_t = SLAM_EVERY * 0.5
		mech.slam_wind = 0.0
		mech.slam_taps = 0
	if ms.has("enrage"):
		mech.enrage_t = ENRAGE_CLOCK
		boss_mechanic.emit("enrage_clock")
	if ph > 0:
		boss_phase_changed.emit(ph, ms)

func weak_point_active() -> bool:
	return boss_mech_on() and bool(mech.get("weak_on", false)) and boss_grace <= 0.0

## Weak point spot on the body, 0..1 in the idle body box (cycles through four spots).
func weak_point_uv() -> Vector2:
	const SPOTS := [Vector2(0.5, 0.3), Vector2(0.3, 0.55), Vector2(0.7, 0.5), Vector2(0.5, 0.7)]
	return SPOTS[int(mech.get("weak_i", 0)) % SPOTS.size()]

func shield_frac() -> float:
	var mx: float = float(mech.get("shield_max", 0.0))
	return clampf(float(mech.get("shield", 0.0)) / mx, 0.0, 1.0) if mx > 0.0 else 0.0

func slam_windup() -> float:
	return float(mech.get("slam_wind", 0.0))

func enrage_clock() -> float:
	return float(mech.get("enrage_t", -1.0)) if mech.has("enrage_t") else -1.0

## The modifier set in force: the stage's biome rule on the Journey, the floor / event /
## depth modifiers inside a trial or dungeon (empty for a plain daily dungeon).
func active_rule() -> Dictionary:
	if dungeon_active:
		return mode_rule
	return WorldData.rule(stage)

func boss_mech_on() -> bool:
	return in_boss or (trial_kind != "" and not boss_def.is_empty())

func world_dps_mult() -> float:
	var r: Dictionary = active_rule()
	var m: float = float(r.get("dps", 1.0))
	var tide: float = float(r.get("tide", 0.0))
	if tide > 0.0:
		m *= 1.0 + tide * sin(_tide_t * TAU / 10.0)
	return m

## Per-frame world effects: biome burn / lightning, boss mechanic clocks.
func _world_tick(dt: float) -> void:
	_tide_t += dt
	if true:
		var r: Dictionary = active_rule()
		var burn: float = float(r.get("burn", 0.0))
		if burn > 0.0 and enemy_hp > 0.0 and float(mech.get("shield", 0.0)) <= 0.0:
			enemy_hp -= enemy_max_hp * burn * dt
			if enemy_hp <= 0.0:
				enemy_hp = 0.0
				_on_enemy_dead()
				return
		var every: float = float(r.get("strike_every", 0.0))
		if every > 0.0:
			_strike_t += dt
			if _strike_t >= every:
				_strike_t = 0.0
				_apply_damage(get_dps() * float(r.get("strike_secs", 2.0)) * (1.0 - float(profile.get("armor", 0.0))), false, false)
				if _respawn_t > 0.0:
					return
	if not boss_mech_on() or mech.is_empty():
		return
	if float(mech.get("stun_t", 0.0)) > 0.0:
		mech.stun_t = maxf(0.0, float(mech.stun_t) - dt)
	if mech.has("weak_t"):
		mech.weak_t = float(mech.weak_t) - dt
		if float(mech.weak_t) <= 0.0:
			mech.weak_on = not bool(mech.weak_on)
			mech.weak_t = WEAK_ON if bool(mech.weak_on) else WEAK_OFF
			if bool(mech.weak_on):
				mech.weak_i = int(mech.get("weak_i", 0)) + 1
	if mech.has("slam_t") and float(mech.get("stun_t", 0.0)) <= 0.0:
		if float(mech.slam_wind) > 0.0:
			mech.slam_wind = float(mech.slam_wind) - dt
			if float(mech.slam_wind) <= 0.0:
				mech.slam_wind = 0.0
				var hit: float = PLAYER_MAX_HP * BOSS_HIT_INTERVAL / boss_window_seconds() * SLAM_HIT
				player_hp -= hit
				player_hurt.emit(hit)
				boss_mechanic.emit("slam_hit")
				if player_hp <= 0.0:
					player_hp = 0.0
					_on_player_defeated()
					return
		else:
			mech.slam_t = float(mech.slam_t) - dt
			if float(mech.slam_t) <= 0.0:
				mech.slam_t = SLAM_EVERY
				mech.slam_wind = SLAM_WIND
				mech.slam_taps = 0
				boss_mechanic.emit("slam_wind")
	if mech.has("enrage_t") and not enraged:
		mech.enrage_t = float(mech.enrage_t) - dt
		if float(mech.enrage_t) <= 0.0:
			mech.enrage_t = 0.0
			enraged = true
			enemy_enraged.emit(stage)
			boss_mechanic.emit("enrage")

func _codex_kill() -> void:
	if not v4.has("codex"):
		v4 = _default_v4()
	var c: Dictionary = v4.codex
	var first: bool = not c.has(enemy_art)
	c[enemy_art] = int(c.get(enemy_art, 0)) + 1
	if enemy_elite != "":
		v4.elite_kills = int(v4.get("elite_kills", 0)) + 1
		_mission_bump("elite_kills", 1)
	if in_boss and not boss_def.is_empty():
		if str(boss_def.get("kind", "")) == "lieutenant":
			# Lieutenants are counted per biome (their names change with the stage, so keying
			# them by name filled "Bosses beaten" with dozens of entries).
			var lk: Dictionary = v4.lt_kills
			var bid: String = str(WorldData.biome(stage).id)
			lk[bid] = int(lk.get(bid, 0)) + 1
		else:
			var bk: Dictionary = v4.boss_kills
			var key: String = str(boss_def.get("name", ""))
			bk[key] = int(bk.get(key, 0)) + 1
	if first:
		codex_new.emit(enemy_art)

func codex_kills(mid: String) -> int:
	return int((v4.get("codex", {}) as Dictionary).get(mid, 0))

func codex_found() -> int:
	var n: int = 0
	for m in WorldData.codex_order():
		if codex_kills(str(m)) > 0:
			n += 1
	return n

## Distinct biome bosses + Warlords beaten, and biomes whose lieutenant has fallen.
func bosses_beaten() -> int:
	return (v4.get("boss_kills", {}) as Dictionary).size()

func lieutenants_beaten() -> int:
	return (v4.get("lt_kills", {}) as Dictionary).size()

func lieutenant_kills(biome_id: String) -> int:
	return int((v4.get("lt_kills", {}) as Dictionary).get(biome_id, 0))

func boss_kills(boss_name: String) -> int:
	return int((v4.get("boss_kills", {}) as Dictionary).get(boss_name, 0))

func biome_seen(id: String) -> bool:
	return (v4.get("biomes_seen", []) as Array).has(id)

func _note_biome() -> void:
	var b: Dictionary = WorldData.biome(stage)
	var seen: Array = v4.get("biomes_seen", [])
	if not seen.has(str(b.id)):
		seen.append(str(b.id))
		v4["biomes_seen"] = seen
		biome_entered.emit(str(b.id))

# ================================================================= damage & multipliers
func mark_dirty() -> void:
	_dps_cache = -1.0

func roles_owned() -> int:
	var seen: Dictionary = {}
	for i in hero_levels.size():
		if int(hero_levels[i]) > 0:
			seen[HeroesData.HEROES[i].role] = true
	return seen.size()

func heroes_owned() -> int:
	var n: int = 0
	for l in hero_levels:
		if int(l) > 0:
			n += 1
	return n

func base_dps() -> float:
	var total: float = 0.0
	for i in hero_levels.size():
		total += Balance.hero_dps(i, int(hero_levels[i])) * promo_mult(i)
	return total

# ================================================================= Legion
func hero_tier(i: int) -> int:
	return int((v4.get("promo", {}) as Dictionary).get(str(i), 0))

func promo_mult(i: int) -> float:
	var t: int = hero_tier(i)
	return pow(LegionData.TIER_DPS, float(t)) if t > 0 else 1.0

func soulstones() -> int:
	return int(v4.get("souls", 0))

func promote_check(i: int) -> String:
	## "" when the hero can be promoted now, else the reason.
	if i < 0 or i >= hero_levels.size() or int(hero_levels[i]) <= 0:
		return "Recruit first"
	var t: int = hero_tier(i) + 1
	if t >= LegionData.TIERS.size():
		return "Legend"
	if int(hero_levels[i]) < int(LegionData.TIER_LEVEL[t]):
		return "Needs Lv %d" % int(LegionData.TIER_LEVEL[t])
	if soulstones() < int(LegionData.TIER_COST[t]):
		return "Needs %d Soulstones" % int(LegionData.TIER_COST[t])
	return ""

func promote_hero(i: int) -> bool:
	if promote_check(i) != "":
		return false
	var t: int = hero_tier(i) + 1
	v4.souls = soulstones() - int(LegionData.TIER_COST[t])
	v4.promo[str(i)] = t
	_legion_cache = {}
	_dps_cache = -1.0
	hero_promoted.emit(i, t)
	state_changed.emit()
	return true

func talent_picks(i: int) -> Array:
	return (v4.get("talents", {}) as Dictionary).get(str(i), [-1, -1, -1])

func set_talent(i: int, row: int, choice: int) -> bool:
	## Free to change at any time; a row opens at tiers 1 / 3 / 5.
	if row < 0 or row > 2 or choice < -1 or choice > 1 or hero_tier(i) < int(LegionData.TALENT_ROW_TIER[row]):
		return false
	var picks: Array = talent_picks(i).duplicate()
	picks[row] = choice
	v4.talents[str(i)] = picks
	_legion_cache = {}
	_dps_cache = -1.0
	state_changed.emit()
	return true

func bond_active(b: Dictionary) -> bool:
	for hid in b.heroes:
		var hi: int = HeroesData.index_of(str(hid))
		if hi < 0 or hi >= hero_levels.size() or int(hero_levels[hi]) <= 0 or hero_tier(hi) < 1:
			return false
	return true

## Summed Legion effect for one key (role bonuses x tier, talents, active bonds).
func legion(key: String) -> float:
	var owned: int = heroes_owned()
	if _legion_cache.is_empty() or int(_legion_cache.get("_owned", -1)) != owned:
		_legion_cache = {}
		var acc: Dictionary = {}
		for i in hero_levels.size():
			var t: int = hero_tier(i)
			if t <= 0 or int(hero_levels[i]) <= 0:
				continue
			var role: String = str(HeroesData.HEROES[i].role)
			var rb: Dictionary = LegionData.ROLE_BONUS.get(role, {})
			for k in rb.keys():
				if k != "desc":
					acc[k] = float(acc.get(k, 0.0)) + float(rb[k]) * float(t)
			var picks: Array = talent_picks(i)
			for r in 3:
				if int(picks[r]) >= 0 and t >= int(LegionData.TALENT_ROW_TIER[r]):
					var fx: Dictionary = LegionData.talent(role, r, int(picks[r])).get("fx", {})
					for k2 in fx.keys():
						acc[k2] = float(acc.get(k2, 0.0)) + float(fx[k2])
		for b in LegionData.BONDS:
			if bond_active(b):
				for k3 in b.fx.keys():
					acc[k3] = float(acc.get(k3, 0.0)) + float(b.fx[k3])
		acc["_owned"] = owned
		_legion_cache = acc
	return float(_legion_cache.get(key, 0.0)) + GearData.fx_total(equipped, key) + relic_fx(key) + constellation_fx(key)

## Armor that hero attacks still feel after Legion pierce.
func armor_after_pierce(armor: float) -> float:
	return armor * (1.0 - clampf(legion("pierce"), 0.0, 0.6))

## Situational damage multiplier for the current foe (boss / elite / execute).
func foe_damage_mult() -> float:
	var m: float = 1.0
	if in_boss:
		m *= 1.0 + legion("boss")
	if enemy_elite != "":
		m *= 1.0 + legion("elite") + skill_passive("passive_elite")
	if enemy_max_hp > 0.0 and enemy_hp < enemy_max_hp * 0.3:
		m *= 1.0 + legion("exec") + skill_passive("passive_exec")
	return m

func weak_mult() -> float:
	return 3.0 + legion("weak") + skill_passive("passive_weak")

func loadout() -> Array:
	return v4.get("loadout", SkillsData.DEFAULT_LOADOUT)

## Put an active in a loadout slot (swaps if it is already elsewhere in the loadout).
func set_loadout_slot(slot: int, sid: String) -> bool:
	if slot < 0 or slot >= SkillsData.LOADOUT_SIZE or not SkillsData.ACTIVE_IDS.has(sid):
		return false
	var lo: Array = loadout().duplicate()
	while lo.size() < SkillsData.LOADOUT_SIZE:
		for a in SkillsData.ACTIVE_IDS:
			if not lo.has(a):
				lo.append(a)
				break
	var old: int = lo.find(sid)
	if old >= 0:
		lo[old] = lo[slot]
	lo[slot] = sid
	v4.loadout = lo
	state_changed.emit()
	return true

func _grant_souls(n: int) -> void:
	if n <= 0:
		return
	v4.souls = soulstones() + n
	v4.souls_total = int(v4.get("souls_total", 0)) + n
	soulstones_gained.emit(n)

func dps_multiplier() -> float:
	var m: float = 1.0 + marks * Balance.mark_bonus()
	m *= 1.0 + float(roles_owned()) * Balance.num("heroes", "role_synergy_per_role", 0.05)
	m *= 1.0 + skill_passive("passive_dps")
	m *= 1.0 + GearData.stat_total(equipped, "dps_pct")
	m *= 1.0 + legion("dps")
	m *= 1.0 + MetaData.SIGIL_DPS * float(sigils())
	return m

func get_dps() -> float:
	if _dps_cache < 0.0:
		_dps_cache = base_dps() * dps_multiplier()
	var d: float = _dps_cache
	if buff_dps_t > 0.0:
		d *= buff_dps_mult
	var rx: Dictionary = retention_effects()
	if bool(rx.get("tap_only", false)):
		return 0.0
	d *= 1.0 + float(rx.get("dps_pct", 0.0))
	return _capped(d * world_dps_mult())

func get_gold_mult(include_temporary: bool = true) -> float:
	var m: float = 1.0 + skill_passive("passive_gold")
	m *= 1.0 + GearData.stat_total(equipped, "gold_pct")
	m *= float(blessing().get("gold", 1.0))
	m *= 1.0 + legion("gold")
	var rx: Dictionary = retention_effects()
	if bool(rx.get("gold_ascetic", false)):
		return 0.0
	m *= 1.0 + float(rx.get("gold_pct", 0.0))
	if include_temporary:
		if boost_seconds > 0.0:
			m *= Balance.num("ads", "boost_mult", 2.0)
		if buff_gold_t > 0.0:
			m *= buff_gold_mult
	return m

func get_crit_chance() -> float:
	var rx: Dictionary = retention_effects()
	var rule_add: float = float(active_rule().get("crit_add", 0.0))
	return clampf(Balance.num("combat", "base_crit_chance", 0.05) + skill_passive("passive_crit") + GearData.stat_total(equipped, "crit_chance") + float(rx.get("crit_chance", 0.0)) + rule_add + legion("crit"), 0.0, 0.5)

## Crit multiplier including the biome rule (Mistveil: crits hit 50% harder).
func get_crit_mult() -> float:
	var m: float = Balance.num("combat", "crit_mult", 3.0)
	m *= float(active_rule().get("crit_mult", 1.0))
	return m

func get_toughness() -> float:
	var rx: Dictionary = retention_effects()
	return clampf(GearData.stat_total(equipped, "toughness") + skill_passive("passive_toughness") + float(rx.get("toughness", 0.0)) + legion("tough"), 0.0, Balance.num("combat", "toughness_cap", 0.6))

func get_tap_damage() -> float:
	var rx: Dictionary = retention_effects()
	var dps_for_tap: float = _dps_cache if _dps_cache >= 0.0 else base_dps() * dps_multiplier()
	if buff_dps_t > 0.0:
		dps_for_tap *= buff_dps_mult
	dps_for_tap *= 1.0 + float(rx.get("dps_pct", 0.0))
	var base: float = maxf(Balance.num("combat", "tap_min_damage", 2.0), dps_for_tap * Balance.num("combat", "tap_dps_fraction", 0.3))
	base *= 1.0 + GearData.stat_total(equipped, "tap_pct") + skill_passive("passive_tap") + float(rx.get("tap_pct", 0.0)) + legion("tap")
	base *= 1.0 - float(profile.get("thorns", 0.0))
	base *= 1.0 - armor_after_pierce(float(profile.get("armor", 0.0))) * 0.5
	base *= float(active_rule().get("tap", 1.0))
	return _capped(base)

## Clamp a combat number into a finite, non-negative range.
func _capped(v: float) -> float:
	if is_nan(v):
		return 0.0
	return clampf(v, 0.0, Balance.NUM_CAP)

func get_tap_damage_avg() -> float:
	return get_tap_damage() * (1.0 + get_crit_chance() * (get_crit_mult() - 1.0))

## weak: the tap landed on the boss's glowing weak point (FightArena.is_weak_hit decides).
func tap(weak: bool = false) -> bool:
	if paused or _respawn_t > 0.0 or player_hp <= 0.0 or boss_grace > 0.0:
		return false
	if _taps_in_window >= MAX_TAPS_PER_SEC:
		return false
	_taps_in_window += 1
	var crit: bool = rng.randf() < get_crit_chance()
	var dmg: float = _capped(get_tap_damage() * (get_crit_mult() if crit else 1.0))
	if empower_taps > 0:
		empower_taps -= 1
		dmg *= empower_mult
	if weak and weak_point_active():
		dmg *= weak_mult()
		v4.weak_hits = int(v4.get("weak_hits", 0)) + 1
		boss_mechanic.emit("weak_hit")
	if float(mech.get("slam_wind", 0.0)) > 0.0:
		mech.slam_taps = int(mech.get("slam_taps", 0)) + 1
		if int(mech.slam_taps) >= SLAM_TAPS:
			mech.slam_wind = 0.0
			mech.stun_t = 1.5
			v4.interrupts = int(v4.get("interrupts", 0)) + 1
			boss_mechanic.emit("slam_interrupt")
	var echo_every: int = int(active_rule().get("echo", 0))
	if echo_every > 0:
		_echo_n += 1
		if _echo_n >= echo_every:
			_echo_n = 0
			dmg *= 5.0
	stats.taps = int(stats.taps) + 1
	_bump_weekly("taps", 1)
	if crit:
		stats.crits = int(stats.crits) + 1
		_bump_weekly("crits", 1)
	_mission_bump("taps", 1)
	if ftue_step == 0 and int(stats.taps) >= 5:
		advance_ftue(1)
	_apply_damage(dmg, true, crit)
	return true

func add_gold(amount: float) -> void:
	if amount <= 0.0 or is_nan(amount) or is_inf(amount):
		return
	gold = minf(gold + amount, GOLD_MAX)
	stats.lifetime_gold = minf(float(stats.lifetime_gold) + amount, GOLD_MAX)

# ================================================================= heroes
func hero_unlocked(i: int) -> bool:
	return run_best >= Balance.hero_unlock_stage(i)

func hero_buy_count(i: int, mode: int) -> int:
	var lvl: int = int(hero_levels[i])
	if mode == 0:
		return maxi(1, Balance.hero_max_affordable(i, lvl, gold))
	return mode

func hero_cost(i: int, count: int) -> float:
	return Balance.hero_bulk_cost(i, int(hero_levels[i]), count)

func hero_buy(i: int, mode: int = 1) -> int:
	if i < 0 or i >= hero_levels.size():
		return 0
	if not hero_unlocked(i):
		toast.emit("Reach stage %d to recruit %s" % [Balance.hero_unlock_stage(i), HeroesData.HEROES[i].name])
		return 0
	var count: int = hero_buy_count(i, mode)
	var cost: float = hero_cost(i, count)
	if gold < cost:
		return 0
	var before: int = int(hero_levels[i])
	gold -= cost
	hero_levels[i] = before + count
	var after: int = before + count
	var milestone: bool = Balance.milestone_count(after) > Balance.milestone_count(before)
	stats.hero_levels = int(stats.hero_levels) + count
	stats.max_hero_level = maxi(int(stats.max_hero_level), after)
	stats.max_heroes_owned = maxi(int(stats.max_heroes_owned), heroes_owned())
	_mission_bump("hero_levels", count)
	_dps_cache = -1.0
	if ftue_step == 2:
		advance_ftue(3)
	hero_upgraded.emit(i, after, milestone)
	check_unlocks()
	_check_achievements_ready()
	state_changed.emit()
	return count

func best_hero_purchase() -> int:
	## Hero index with the best DPS gain per gold for a single level (for the quick-buy hint).
	var best_i: int = -1
	var best_r: float = -1.0
	var mult: float = dps_multiplier()
	for i in hero_levels.size():
		if not hero_unlocked(i):
			continue
		var l: int = int(hero_levels[i])
		var gain: float = (Balance.hero_dps(i, l + 1) - Balance.hero_dps(i, l)) * mult
		var r: float = gain / Balance.hero_level_cost(i, l)
		if r > best_r:
			best_r = r
			best_i = i
	return best_i

# ================================================================= skills
func skill_level(sid: String) -> int:
	return int(skill_levels.get(sid, 0))

func skill_passive(effect: String) -> float:
	var total: float = 0.0
	for s in SkillsData.SKILLS:
		if str(s.effect) == effect:
			total += float(s.power) * float(skill_level(str(s.id)))
	return total

func skill_unlocked(sid: String) -> bool:
	var s: Dictionary = SkillsData.get_skill(sid)
	return not s.is_empty() and best_stage >= int(s.unlock_stage)

func upgrade_skill(sid: String) -> bool:
	var s: Dictionary = SkillsData.get_skill(sid)
	if s.is_empty() or not skill_unlocked(sid):
		return false
	var lvl: int = skill_level(sid)
	if lvl >= int(s.max_level):
		return false
	var cost: int = SkillsData.upgrade_cost(sid, lvl)
	if skill_points < cost:
		return false
	skill_points -= cost
	skill_levels[sid] = lvl + 1
	_dps_cache = -1.0
	state_changed.emit()
	return true

func skill_cooldown(sid: String) -> float:
	return float(skill_cds.get(sid, 0.0))

func can_use_skill(sid: String) -> bool:
	var s: Dictionary = SkillsData.get_skill(sid)
	return not s.is_empty() and str(s.kind) == "active" and skill_level(sid) > 0 and skill_cooldown(sid) <= 0.0 and not paused and boss_grace <= 0.0

func use_skill(sid: String) -> bool:
	if not can_use_skill(sid):
		return false
	var rx: Dictionary = retention_effects()
	if bool(rx.get("no_skills", false)):
		toast.emit("Mastery: skills are sealed")
		return false
	var s: Dictionary = SkillsData.get_skill(sid)
	var lvl: int = skill_level(sid)
	var power: float = SkillsData.active_power(sid, lvl) * (1.0 + float(rx.get("skill_power_pct", 0.0)))
	skill_cds[sid] = float(s.cooldown) * (1.0 - float(rx.get("cdr_pct", 0.0))) * (1.0 - minf(0.4, legion("cdr") + skill_passive("passive_cdr")))
	stats.skills_used = int(stats.skills_used) + 1
	_mission_bump("skills_used", 1)
	var amount: float = 0.0
	match str(s.effect):
		"burst":
			var armor: float = 0.0 if bool(s.get("ignore_armor", false)) else float(profile.get("armor", 0.0))
			amount = get_dps() * power * (1.0 - armor)
			amount = maxf(amount, get_tap_damage() * power)
			skill_used.emit(sid, amount)
			_apply_damage(amount, true, false)
		"gold_buff":
			buff_gold_mult = 1.0 + power
			buff_gold_t = float(s.get("duration", 15.0))
			_midas_on = false
			skill_used.emit(sid, 0.0)
		"dps_buff":
			buff_dps_mult = 1.0 + power
			buff_dps_t = float(s.get("duration", 12.0))
			skill_used.emit(sid, 0.0)
		"breaker":
			# Wards take triple (hero hits do half to a ward, so 6x in); no ward = a stagger.
			var shielded: bool = float(mech.get("shield", 0.0)) > 0.0
			amount = get_dps() * power
			skill_used.emit(sid, amount * (3.0 if shielded else 1.0))
			if shielded:
				_apply_damage(amount * 6.0, false, false)
			else:
				_apply_damage(amount, true, false)
				if in_boss and not mech.is_empty():
					mech.stun_t = maxf(float(mech.get("stun_t", 0.0)), 1.5)
		"freeze":
			_freeze(power)
			skill_used.emit(sid, 0.0)
		"chain":
			amount = get_dps() * power * (2.0 if enemy_elite != "" else 1.0) * (1.0 - armor_after_pierce(float(profile.get("armor", 0.0))))
			skill_used.emit(sid, amount)
			_apply_damage(amount, true, false)
		"empower":
			empower_taps = 10
			empower_mult = power
			skill_used.emit(sid, 0.0)
	_check_combo(sid)
	_skill_used_at[sid] = play_seconds
	if ftue_step == 4:
		advance_ftue(5)
	state_changed.emit()
	return true

## The foe holds its attacks for `secs` (bosses: a stun; normal foes: the swing timer waits).
func _freeze(secs: float) -> void:
	if in_boss and not mech.is_empty():
		mech.stun_t = maxf(float(mech.get("stun_t", 0.0)), secs)
	elif in_boss:
		mech = {"stun_t": secs}
	else:
		_enemy_timer = -secs

func _check_combo(sid: String) -> void:
	for other in _skill_used_at.keys():
		if other == sid or play_seconds - float(_skill_used_at[other]) > SkillsData.COMBO_WINDOW:
			continue
		var c: Dictionary = SkillsData.combo_for(sid, str(other))
		if c.is_empty():
			continue
		_skill_used_at.erase(other)
		v4.combos = int(v4.get("combos", 0)) + 1
		match str(c.id):
			"cataclysm":
				_apply_damage(get_dps() * SkillsData.active_power("meteor", maxi(1, skill_level("meteor"))) * 0.5, true, false)
			"shatter":
				_apply_damage(get_dps() * 3.0, true, false)
				if in_boss:
					_freeze(float(mech.get("stun_t", 0.0)) + 2.0)
			"midas":
				# Midas pays on its own (a gold burst) and never depends on Gold Rush still running:
				# an ended Gold Rush restarts at its level, then it pays 50% more. The boost is applied once
				# per Gold Rush (a second Midas refreshes it instead of compounding).
				var gr: Dictionary = SkillsData.get_skill("gold_rush")
				if buff_gold_t <= 0.0:
					buff_gold_mult = 1.0 + SkillsData.active_power("gold_rush", maxi(1, skill_level("gold_rush")))
					buff_gold_t = float(gr.get("duration", 15.0))
					_midas_on = false
				if not _midas_on:
					buff_gold_mult *= SkillsData.MIDAS_MULT
					_midas_on = true
				buff_gold_t = maxf(buff_gold_t, float(gr.get("duration", 15.0)) * 0.5)
				add_gold(Balance.kill_gold(stage) * float(profile.get("gold_mult", 1.0)) * get_gold_mult() * SkillsData.MIDAS_KILLS)
			"static_field":
				_freeze(3.0 + (float(mech.get("stun_t", 0.0)) if in_boss else -_enemy_timer))
				_apply_damage(get_dps() * SkillsData.active_power("chain_lightning", maxi(1, skill_level("chain_lightning"))), true, false)
		skill_combo.emit(str(c.id))
		toast.emit("Combo: %s! %s" % [str(c.name), str(c.desc)])
		return

# ================================================================= gear
func _drop_gear(source: String, min_rarity: String) -> Dictionary:
	var item: Dictionary = GearData.maybe_named(rng, GearData.make_item(rng, "", "", min_rarity))
	add_item(item, source)
	return item

## Lieutenant and biome-boss drops are a piece of the biome group's set 30% of the time.
func _drop_boss_gear(min_rarity: String) -> Dictionary:
	var kind: String = str(boss_def.get("kind", ""))
	if (kind == "lieutenant" or kind == "biome" or kind == "warlord_biome") and rng.randf() < GearData.SET_DROP_CHANCE:
		var sd: Dictionary = GearData.set_for_biome(WorldData.biome_index(stage))
		if not sd.is_empty():
			var item: Dictionary = GearData.make_set_piece(rng, str(sd.id), "rare" if GearData.rarity_index(min_rarity) >= 2 else "uncommon")
			add_item(item, "boss")
			return item
	return _drop_gear("boss", min_rarity)

## Every biome boss drops its own named item: always on the first kill, 6% after.
func _drop_boss_loot() -> Dictionary:
	var kind: String = str(boss_def.get("kind", ""))
	if kind != "biome" and kind != "warlord_biome":
		return {}
	var ld: Dictionary = GearData.loot_for_biome(str(WorldData.biome(stage).id))
	if ld.is_empty():
		return {}
	var found: Array = v4.get("boss_loot", [])
	var first: bool = not found.has(str(ld.id))
	if not first and rng.randf() >= GearData.BOSS_LOOT_REPEAT:
		return {}
	var item: Dictionary = GearData.make_named(rng, str(ld.id))
	if first:
		found.append(str(ld.id))
		v4.boss_loot = found
		toast.emit("Boss loot: %s!" % str(ld.name))
	add_item(item, "boss_loot")
	return item

func boss_loot_found() -> int:
	return (v4.get("boss_loot", []) as Array).size()

func reforge_gear(slot: String) -> bool:
	var it: Variant = equipped.get(slot)
	if not (it is Dictionary) or not GearData.can_reforge(it):
		return false
	var cost: int = GearData.reforge_cost(it)
	if essence < cost:
		return false
	essence -= cost
	GearData.reforge(it, rng)
	v4.reforges = int(v4.get("reforges", 0)) + 1
	_dps_cache = -1.0
	state_changed.emit()
	return true

func essence_mult() -> float:
	return 1.0 + minf(legion("ess"), 1.0)

func add_item(item: Dictionary, source: String) -> void:
	var ri: int = GearData.rarity_index(str(item.rarity))
	stats.rarest_found = maxi(int(stats.rarest_found), ri)
	var slot: String = str(item.slot)
	if equipped.get(slot) == null:
		equipped[slot] = item
		_dps_cache = -1.0
	else:
		inventory.append(item)
		while inventory.size() > INVENTORY_CAP:
			var worst: int = _worst_inventory_index()
			var gain: int = GearData.salvage_value(inventory[worst])
			essence += gain
			inventory.remove_at(worst)
			toast.emit("Bag full: salvaged an item for %d Essence" % gain)
	gear_dropped.emit(item, source)
	_check_achievements_ready()
	check_unlocks()
	state_changed.emit()

func _worst_inventory_index() -> int:
	var wi: int = 0
	var ws: float = INF
	for i in inventory.size():
		var sc: float = GearData.score(inventory[i]) + float(GearData.rarity_index(str(inventory[i].rarity))) * 10.0 + (5.0 if GearData.is_special(inventory[i]) else 0.0)
		if sc < ws:
			ws = sc
			wi = i
	return wi

func equip(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var item: Dictionary = inventory[index]
	var slot: String = str(item.slot)
	inventory.remove_at(index)
	if equipped.get(slot) != null:
		inventory.append(equipped[slot])
	equipped[slot] = item
	_dps_cache = -1.0
	discover_synergies()
	if ftue_step == 6:
		advance_ftue(FTUE_DONE)
	state_changed.emit()
	return true

func unequip(slot: String) -> bool:
	if equipped.get(slot) == null or inventory.size() >= INVENTORY_CAP:
		return false
	inventory.append(equipped[slot])
	equipped[slot] = null
	_dps_cache = -1.0
	state_changed.emit()
	return true

func upgrade_gear(slot: String) -> bool:
	var it: Variant = equipped.get(slot)
	if not (it is Dictionary):
		return false
	var item: Dictionary = it
	if not GearData.can_upgrade(item):
		return false
	var cost: int = GearData.upgrade_cost(item)
	if essence < cost:
		return false
	essence -= cost
	item.level = int(item.level) + 1
	stats.gear_upgrades = int(stats.gear_upgrades) + 1
	_mission_bump("gear_upgrades", 1)
	_bump_weekly("gear_upgrades", 1)
	_dps_cache = -1.0
	_check_achievements_ready()
	state_changed.emit()
	return true

func salvage(index: int) -> int:
	if index < 0 or index >= inventory.size():
		return 0
	var gain: int = int(round(float(GearData.salvage_value(inventory[index])) * float(blessing().get("essence", 1.0)) * essence_mult()))
	essence += gain
	inventory.remove_at(index)
	stats.items_salvaged = int(stats.items_salvaged) + 1
	_mission_bump("items_salvaged", 1)
	state_changed.emit()
	return gain

func salvage_below(rarity: String) -> int:
	## Salvage every unequipped item strictly below `rarity`. Returns Essence gained.
	var limit: int = GearData.rarity_index(rarity)
	var total: int = 0
	var i: int = inventory.size() - 1
	while i >= 0:
		if GearData.rarity_index(str(inventory[i].rarity)) < limit:
			total += int(round(float(GearData.salvage_value(inventory[i])) * float(blessing().get("essence", 1.0)) * essence_mult()))
			inventory.remove_at(i)
			stats.items_salvaged = int(stats.items_salvaged) + 1
			_mission_bump("items_salvaged", 1)
		i -= 1
	essence += total
	state_changed.emit()
	return total

func is_upgrade(item: Dictionary) -> bool:
	var cur: Variant = equipped.get(str(item.slot))
	return not (cur is Dictionary) or GearData.score(item) > GearData.score(cur)

func summon() -> Dictionary:
	var cost: int = int(Balance.num("summon", "gem_cost", 100))
	if gems < cost:
		return {}
	gems -= cost
	summons_since_epic += 1
	var min_r: String = "common"
	if summons_since_epic >= SUMMON_PITY:
		min_r = "epic"
	var item: Dictionary = GearData.maybe_named(rng, GearData.make_item(rng, "", "", min_r))
	if GearData.rarity_index(str(item.rarity)) >= GearData.rarity_index("epic"):
		summons_since_epic = 0
	stats.summons = int(stats.summons) + 1
	add_item(item, "summon")
	_autosave()
	return item

# ================================================================= ascension
func can_ascend() -> bool:
	return run_best >= Balance.ascend_min_stage() and not dungeon_active

func ascend_preview() -> float:
	return floor(Balance.marks_for(run_best) * (1.0 + skill_passive("passive_marks")) * (1.0 + MetaData.SIGIL_MARKS * float(sigils())))

# ================================================================= Transcendence
func sigils() -> int:
	return int(v4.get("sigils", 0))

func can_transcend() -> bool:
	return can_ascend() and int(v4.get("asc_since", 0)) >= MetaData.TRANSCEND_ASCENSIONS and best_stage >= MetaData.TRANSCEND_STAGE and transcend_preview() > 0

## Sigils gained if you Transcend now: from the Marks you hold after this run's ascension.
func transcend_preview() -> int:
	return MetaData.sigils_for((marks + ascend_preview()) * MetaData.TRANSCEND_GIVE)

func transcend() -> bool:
	if not can_transcend():
		return false
	if not ascend():
		return false
	var give: float = floor(marks * MetaData.TRANSCEND_GIVE)
	var g: int = MetaData.sigils_for(give)
	v4.sigils = sigils() + g
	v4.transcends = int(v4.get("transcends", 0)) + 1
	v4.asc_since = 0
	marks -= give
	_dps_cache = -1.0
	_grant_title("title_transcendent")
	_grant_prestige_cosmetics()   # Transcended skins / themes
	transcended.emit(g)
	_check_achievements_ready()
	state_changed.emit()
	_autosave()
	return true

# ================================================================= Relics
func relic_level(id: String) -> int:
	return int((v4.get("relics", {}) as Dictionary).get(id, 0))

func relic_fx(key: String) -> float:
	var t: float = 0.0
	var rl: Dictionary = v4.get("relics", {})
	for id in rl.keys():
		var fx: Dictionary = MetaData.relic(str(id)).get("fx", {})
		t += float(fx.get(key, 0.0)) * float(rl[id])
	return t

## A relic roll: a random relic, or a level on one you have. Maxed relics are skipped.
func _roll_relic() -> String:
	var pool: Array = []
	for r in MetaData.RELICS:
		if relic_level(str(r.id)) < MetaData.RELIC_MAX:
			pool.append(str(r.id))
	if pool.is_empty():
		return ""
	var id: String = str(pool[rng.randi() % pool.size()])
	var rl: Dictionary = v4.get("relics", {})
	rl[id] = relic_level(id) + 1
	v4["relics"] = rl
	_legion_cache = {}
	_dps_cache = -1.0
	relic_found.emit(id, int(rl[id]))
	return id


# ================================================================= Astral Constellations
func constellation_rank(id: String) -> int:
	return int((v4.get("stars", {}) as Dictionary).get(id, 0))

func constellation_cost(id: String) -> int:
	var c: Dictionary = MetaData.constellation(id)
	if c.is_empty():
		return 999999
	return int(c.get("base_cost", 4)) + constellation_rank(id) * int(c.get("step_cost", 2))

func constellation_fx(key: String) -> float:
	var t: float = 0.0
	var st_dict: Dictionary = v4.get("stars", {})
	for id in st_dict.keys():
		var fx: Dictionary = MetaData.constellation(str(id)).get("fx", {})
		t += float(fx.get(key, 0.0)) * float(st_dict[id])
	return t

func upgrade_constellation(id: String) -> bool:
	var c: Dictionary = MetaData.constellation(id)
	if c.is_empty():
		return false
	var cost: int = constellation_cost(id)
	if soulstones() < cost:
		return false
	v4.souls = soulstones() - cost
	var st_dict: Dictionary = v4.get("stars", {})
	st_dict[id] = constellation_rank(id) + 1
	v4["stars"] = st_dict
	_legion_cache = {}
	_dps_cache = -1.0
	state_changed.emit()
	_autosave()
	return true

# ================================================================= Weekly quests
func _ensure_wq() -> Dictionary:
	var wk: int = ModesData.week_of(day_index())
	var wq: Dictionary = v4.get("wq", {})
	if int(wq.get("week", -1)) != wk:
		var ids: Array = MetaData.weekly_for(wk)
		var base: Dictionary = {}
		for id in ids:
			var st: String = str(MetaData.weekly_def(str(id)).stat)
			base[st] = stat_value(st)
		wq = {"week": wk, "ids": ids, "base": base, "claimed": [], "bonus": false}
		v4["wq"] = wq
	return wq

func wq_info(i: int) -> Dictionary:
	var wq: Dictionary = _ensure_wq()
	var ids: Array = wq.ids
	if i < 0 or i >= ids.size():
		return {}
	var d: Dictionary = MetaData.weekly_def(str(ids[i]))
	var prog: int = int(stat_value(str(d.stat)) - float((wq.base as Dictionary).get(str(d.stat), 0.0)))
	prog = clampi(prog, 0, int(d.target))
	return {"id": str(d.id), "text": str(d.text) % int(d.target), "progress": prog, "target": int(d.target), "done": prog >= int(d.target), "claimed": (wq.claimed as Array).has(i)}

func claim_wq(i: int) -> bool:
	var info: Dictionary = wq_info(i)
	if info.is_empty() or not bool(info.done) or bool(info.claimed):
		return false
	(v4.wq.claimed as Array).append(i)
	essence += int(round(float(MetaData.WEEKLY_ESSENCE) * (1.0 + float(best_stage) / 200.0)))
	_grant_souls(MetaData.WEEKLY_SOULS)
	state_changed.emit()
	_autosave()
	return true

func wq_bonus_ready() -> bool:
	var wq: Dictionary = _ensure_wq()
	return not bool(wq.get("bonus", false)) and (wq.claimed as Array).size() >= (wq.ids as Array).size() and not (wq.ids as Array).is_empty()

func claim_wq_bonus() -> bool:
	if not wq_bonus_ready():
		return false
	v4.wq.bonus = true
	_grant_souls(MetaData.WEEKLY_BONUS_SOULS)
	tickets += 1
	state_changed.emit()
	_autosave()
	return true

func ascend() -> bool:
	if not can_ascend():
		return false
	var rx: Dictionary = retention_effects()
	var gain: float = ascend_preview() * (1.0 + float(rx.get("marks_pct", 0.0)))
	marks += gain
	ascensions += 1
	v4.asc_since = int(v4.get("asc_since", 0)) + 1
	stats.ascensions = ascensions
	skill_points += int(rx.get("ascend_sp", 0))
	gold = 0.0
	stage = 1
	wave = 0
	run_best = 1
	farming = false
	for i in hero_levels.size():
		hero_levels[i] = 0
	hero_levels[0] = 1
	buff_dps_t = 0.0
	buff_gold_t = 0.0
	skill_cds = {}
	player_hp = PLAYER_MAX_HP
	_dps_cache = -1.0
	_spawn_enemy()
	ascended.emit(gain)
	_analytics("ascend")
	_grant_prestige_cosmetics()
	_check_achievements_ready()
	state_changed.emit()
	_autosave()
	return true

# ================================================================= dungeon
func dungeon_runs_left() -> int:
	check_day()
	return maxi(0, int(Balance.num("dungeon", "free_runs_per_day", 1)) - int(dungeon_state.get("runs_used", 0)))

func can_enter_dungeon() -> bool:
	return feature("dungeon") and not dungeon_active and not in_boss and (dungeon_runs_left() > 0 or tickets > 0)

func dungeon_depth_open() -> int:
	return mini(ModesData.MAX_DEPTH, int(v4.get("depth_best", 0)) + 1)

func _depth_rule(d: int) -> Dictionary:
	var rid: String = ModesData.depth_rule_id(d)
	return {} if rid == "none" else (WorldData.RULES.get(rid, {}) as Dictionary).duplicate()

## Profile tweaks from mode_rule (hp, armor, regen, thorns); the other keys act live via active_rule().
func _apply_mode_rule_to_profile() -> void:
	if mode_rule.is_empty():
		return
	profile = profile.duplicate()
	enemy_max_hp *= float(mode_rule.get("hp", 1.0))
	profile["armor"] = minf(float(profile.get("armor", 0.0)) + float(mode_rule.get("armor", 0.0)), 0.45)
	profile["regen"] = minf(maxf(float(profile.get("regen", 0.0)), float(mode_rule.get("regen", 0.0))), 0.02)
	profile["thorns"] = clampf(float(profile.get("thorns", 0.0)) + float(mode_rule.get("thorns", 0.0)), 0.0, 0.3)
	var tr: PackedStringArray = []
	if str(profile.get("traits", "")) != "":
		tr.append(str(profile.traits))
	if mode_rule.has("name"):
		tr.append(str(mode_rule.name))
	profile["traits"] = ", ".join(tr)

func enter_dungeon(depth: int = 1) -> bool:
	if not can_enter_dungeon():
		return false
	if depth < 1 or depth > dungeon_depth_open():
		return false
	if dungeon_runs_left() > 0:
		dungeon_state.runs_used = int(dungeon_state.get("runs_used", 0)) + 1
	else:
		tickets -= 1
	dungeon_active = true
	dungeon_room = 1
	dungeon_depth = depth
	trial_kind = ""
	mode_rule = _depth_rule(depth)
	player_hp = PLAYER_MAX_HP
	_spawn_enemy()
	state_changed.emit()
	return true

func _dungeon_room_done() -> void:
	dungeon_room_cleared.emit(dungeon_room)
	if dungeon_room >= DungeonsData.ROOM_COUNT:
		_finish_dungeon(true)
		return
	dungeon_room += 1

func _dungeon_rewards(rooms_cleared: int, success: bool) -> Dictionary:
	var base: float = Balance.num("dungeon", "essence_base", 20.0) * (1.0 + float(run_best) / 50.0) * float(blessing().get("essence", 1.0)) * essence_mult()
	base *= ModesData.depth_reward_mult(dungeon_depth)
	var ess: int = int(round(base * float(rooms_cleared) / float(DungeonsData.ROOM_COUNT)))
	var out: Dictionary = {"essence": ess, "gems": 0, "item": {}, "depth": dungeon_depth}
	if success:
		out.gems = int(Balance.num("dungeon", "gem_reward", 15)) + ModesData.depth_gems(dungeon_depth)
		out.gold = Balance.kill_gold(maxi(1, run_best)) * Balance.num("dungeon", "gold_mult", 4.0) * get_gold_mult(false)
	return out

func _finish_dungeon(success: bool) -> void:
	var cleared: int = DungeonsData.ROOM_COUNT if success else dungeon_room - 1
	var r: Dictionary = _dungeon_rewards(cleared, success)
	essence += int(r.essence)
	gems += int(r.gems)
	if success:
		add_gold(float(r.get("gold", 0.0)))
		stats.dungeons_cleared = int(stats.dungeons_cleared) + 1
		_mission_bump("dungeons_cleared", 1)
		_bump_weekly("dungeons_cleared", 1)
		if dungeon_depth > int(v4.get("depth_best", 0)):
			v4.depth_best = dungeon_depth
			r["new_depth"] = dungeon_open_msg()
		if dungeon_depth >= ModesData.MAX_DEPTH:
			_grant_title("title_abyss")
		if dungeon_depth >= 3 and rng.randf() < MetaData.RELIC_DEPTH_CHANCE:
			r["relic"] = _roll_relic()
		_event_points(2)
	var depth_was: int = dungeon_depth
	dungeon_active = false
	dungeon_room = 0
	dungeon_depth = 1
	mode_rule = {}
	player_hp = PLAYER_MAX_HP
	_respawn_t = 0.5
	enemy_hp = 0.0
	if success:
		r.item = _drop_gear("dungeon", ModesData.depth_min_rarity(depth_was))
	dungeon_finished.emit(success, r)
	_check_achievements_ready()
	state_changed.emit()
	_autosave()

func dungeon_open_msg() -> String:
	var d: int = dungeon_depth_open()
	return "Depth %d is open." % d if d > dungeon_depth else ""

# ================================================================= Tower & Boss Rush
func tower_best() -> int:
	return int(v4.get("tower_best", 0))

func tower_open() -> int:
	return ModesData.tower_open(best_stage)

func can_enter_tower() -> bool:
	return feature("realm") and not dungeon_active and not in_boss and tower_best() < tower_open()

func _event_mod() -> Dictionary:
	return (current_event().get("mod", {}) as Dictionary)

func _trial_begin(kind: String, first: int) -> void:
	dungeon_active = true
	dungeon_room = 1
	trial_kind = kind
	trial_floor = first
	_trial_sum = {"kind": kind, "start": first, "floors": 0, "essence": 0, "souls": 0, "gems": 0, "won": 0}
	player_hp = PLAYER_MAX_HP
	_spawn_enemy()
	state_changed.emit()

## Starts a Tower climb at the next unbeaten floor. The climb goes on floor after floor
## (HP refills between floors) until a loss, the open-floor cap, or Leave.
func enter_tower() -> bool:
	if not can_enter_tower():
		return false
	_trial_begin("tower", tower_best() + 1)
	return true

func rush_beaten() -> Array:
	var out: Array = []
	var bk: Dictionary = v4.get("boss_kills", {})
	for i in WorldData.BIOMES.size():
		if int(bk.get(str((WorldData.BIOMES[i].boss as Dictionary).name), 0)) > 0:
			out.append(i)
	return out

func rush_runs_left() -> int:
	var ru: Dictionary = v4.get("rush", {})
	var allowed: int = ModesData.RUSH_RUNS_PER_DAY
	if int(ru.get("day", -1)) != day_index():
		return allowed
	return maxi(0, allowed - int(ru.get("runs", 0)))

func rush_lineup() -> Array:
	return ModesData.rush_lineup(rush_beaten(), day_index())

func can_enter_rush() -> bool:
	return feature("realm") and not dungeon_active and not in_boss and rush_runs_left() > 0 and rush_beaten().size() >= ModesData.RUSH_MIN_BOSSES

func enter_rush() -> bool:
	if not can_enter_rush():
		return false
	var ru: Dictionary = v4.get("rush", {})
	if int(ru.get("day", -1)) != day_index():
		ru = {"day": day_index(), "runs": 0, "best": int(ru.get("best", 0)), "clears": int(ru.get("clears", 0))}
	ru.runs = int(ru.runs) + 1
	v4["rush"] = ru
	_rush_line = rush_lineup()
	_trial_begin("rush", 1)
	return true

func _spawn_trial() -> void:
	in_boss = false
	boss_grace = 0.0
	enemy_elite = ""
	enemy_split = false
	boss_def = {}
	mech = {}
	boss_phase = 0
	var ev: Dictionary = _event_mod()
	if trial_kind == "tower":
		var f: int = trial_floor
		var b: Dictionary = ModesData.tower_biome(f)
		var bi: int = WorldData.BIOMES.find(b)
		profile = StageVariety.combat_profile(bi * WorldData.BIOME_LEN + WorldData.BIOME_LEN).duplicate()
		mode_rule = ModesData.merge_rule(WorldData.RULES.get(str(b.rule), {}), ev)
		var s: int = ModesData.tower_stage(f)
		enemy_max_hp = Balance.base_hp(s) * Balance.num("enemy", "boss_hp_mult", 7.0) * float(profile.hp_mult) * ModesData.HP_MULT * float(ev.get("hp", 1.0))
		if ModesData.tower_is_boss_floor(f):
			boss_def = (b.boss as Dictionary).duplicate(true)
			boss_def["kind"] = "tower"
			enemy_art = str(boss_def.art)
			enemy_name = "%s · Floor %d" % [str(boss_def.name), f]
		else:
			enemy_art = str(b.lt)
			enemy_name = "%s · Floor %d" % [WorldData.monster_name(str(b.lt), f), f]
	else:
		var i: int = clampi(trial_floor - 1, 0, ModesData.RUSH_LEN - 1)
		var bi2: int = int(_rush_line[i]) if i < _rush_line.size() else 0
		var b2: Dictionary = WorldData.BIOMES[bi2]
		profile = StageVariety.combat_profile(bi2 * WorldData.BIOME_LEN + WorldData.BIOME_LEN).duplicate()
		mode_rule = ModesData.merge_rule({}, ev)
		boss_def = (b2.boss as Dictionary).duplicate(true)
		boss_def["kind"] = "rush"
		enemy_art = str(boss_def.art)
		enemy_name = "%s · Rush %d/%d" % [str(boss_def.name), trial_floor, ModesData.RUSH_LEN]
		var rs: int = ModesData.rush_stage(run_best)
		enemy_max_hp = Balance.base_hp(rs) * Balance.num("enemy", "boss_hp_mult", 7.0) * float(profile.hp_mult) * float(ModesData.RUSH_HP[i]) * float(ev.get("hp", 1.0))
	# The floor's biome rule is already inside the profile (it comes from that biome's boss
	# stage); the event's armor / regen / thorns are added on top. HP was scaled above.
	profile["armor"] = minf(float(profile.get("armor", 0.0)) + float(ev.get("armor", 0.0)), 0.45)
	profile["regen"] = minf(maxf(float(profile.get("regen", 0.0)), float(ev.get("regen", 0.0))), 0.02)
	profile["thorns"] = clampf(float(profile.get("thorns", 0.0)) + float(ev.get("thorns", 0.0)), 0.0, 0.3)
	var tr: PackedStringArray = []
	if str(profile.get("traits", "")) != "":
		tr.append(str(profile.traits))
	if trial_kind == "tower" and str(mode_rule.get("name", "Calm Woods")) != "Calm Woods":
		tr.append(str(mode_rule.name))
	if not ev.is_empty():
		tr.append(str(current_event().get("name", "")))
	profile["traits"] = ", ".join(tr)
	if not boss_def.is_empty():
		_enter_phase(0)

func _trial_won() -> void:
	_respawn_t = Balance.num("combat", "respawn_seconds", 0.35)
	var f: int = trial_floor
	var r: Dictionary = {}
	if trial_kind == "tower":
		r = ModesData.tower_reward(f)
		r.essence = int(round(float(r.essence) * essence_mult()))
		essence += int(r.essence)
		gems += int(r.gems)
		if int(r.souls) > 0:
			_grant_souls(int(r.souls))
		if f > tower_best() and f % MetaData.RELIC_TOWER_EVERY == 0:
			r["relic"] = _roll_relic()
		v4.tower_best = maxi(tower_best(), f)
		stats.tower_floors = int(stats.get("tower_floors", 0)) + 1
		_mission_bump("tower_floors", 1)
		if f >= 25:
			_grant_title("title_tower_25")
		if f >= 100:
			_grant_title("title_tower_100")
	else:
		r = {"essence": 0, "souls": 1, "gems": 0}
		_grant_souls(1)
		stats.rush_bosses = int(stats.get("rush_bosses", 0)) + 1
		_mission_bump("rush_bosses", 1)
		var ru: Dictionary = v4.get("rush", {})
		ru["best"] = maxi(int(ru.get("best", 0)), f)
		v4["rush"] = ru
	_event_points(1)
	_trial_sum.floors = int(_trial_sum.floors) + 1
	for k in ["essence", "souls", "gems"]:
		_trial_sum[k] = int(_trial_sum[k]) + int(r.get(k, 0))
	trial_floor_cleared.emit(trial_kind, f, r)
	var next_ok: bool = (f + 1 <= tower_open() and f + 1 <= ModesData.MAX_FLOOR) if trial_kind == "tower" else f < ModesData.RUSH_LEN
	if not next_ok:
		_finish_trial(true)
		return
	trial_floor = f + 1
	if trial_kind == "tower":
		player_hp = PLAYER_MAX_HP
	else:
		player_hp = minf(PLAYER_MAX_HP, player_hp + PLAYER_MAX_HP * 0.5)
	_autosave()

func _finish_trial(full: bool) -> void:
	var kind: String = trial_kind
	if kind == "rush" and full:
		_grant_souls(ModesData.RUSH_CLEAR_BONUS)
		_trial_sum.souls = int(_trial_sum.get("souls", 0)) + ModesData.RUSH_CLEAR_BONUS
		var ru: Dictionary = v4.get("rush", {})
		ru["clears"] = int(ru.get("clears", 0)) + 1
		v4["rush"] = ru
		_grant_title("title_rush")
		_trial_sum["relic"] = _roll_relic()
	_trial_sum["full"] = full
	var summary: Dictionary = _trial_sum.duplicate()
	trial_kind = ""
	trial_floor = 0
	mode_rule = {}
	_rush_line = []
	boss_def = {}
	mech = {}
	dungeon_active = false
	dungeon_room = 0
	player_hp = PLAYER_MAX_HP
	_respawn_t = 0.5
	enemy_hp = 0.0
	trial_finished.emit(kind, summary)
	_check_achievements_ready()
	state_changed.emit()
	_autosave()

func trial_label() -> String:
	if trial_kind == "tower":
		return "Tower floor %d" % trial_floor
	if trial_kind == "rush":
		return "Boss Rush %d/%d" % [trial_floor, ModesData.RUSH_LEN]
	if dungeon_active:
		return "Depth %d · Room %d/%d" % [dungeon_depth, dungeon_room, DungeonsData.ROOM_COUNT] if dungeon_depth > 1 else "Room %d/%d" % [dungeon_room, DungeonsData.ROOM_COUNT]
	return ""

## The arena shows a boss body/bar for bosses, dungeon guardians, Tower guardians and Rush bosses.
func boss_look() -> bool:
	return in_boss or trial_kind != "" or (dungeon_active and dungeon_room >= DungeonsData.ROOM_COUNT)

func _grant_title(id: String) -> void:
	if CosmeticsData.get_item(id).is_empty() or cosmetics.owned.has(id):
		return
	cosmetics.owned.append(id)
	reward_granted.emit("Title earned: %s" % str(CosmeticsData.get_item(id).name))

# ================================================================= Weekly events
func current_event() -> Dictionary:
	return ModesData.event_for_week(ModesData.week_of(day_index()))

func _ensure_event() -> Dictionary:
	var wk: int = ModesData.week_of(day_index())
	var ev: Dictionary = v4.get("event", {})
	if int(ev.get("week", -1)) != wk:
		ev = {"week": wk, "id": str(current_event().id), "pts": 0, "claimed": []}
		v4["event"] = ev
	return ev

func event_points() -> int:
	return int(_ensure_event().get("pts", 0))

func _event_points(n: int) -> void:
	var ev: Dictionary = _ensure_event()
	var before: int = int(ev.pts)
	ev.pts = mini(100000, before + n)
	for m in ModesData.EVENT_MILESTONES:
		if before < int(m.pts) and int(ev.pts) >= int(m.pts):
			event_milestone.emit(str(ev.id), int(m.pts))

func event_milestone_ready(i: int) -> bool:
	var ev: Dictionary = _ensure_event()
	return i >= 0 and i < ModesData.EVENT_MILESTONES.size() and int(ev.pts) >= int(ModesData.EVENT_MILESTONES[i].pts) and not (ev.claimed as Array).has(i)

func claim_event_milestone(i: int) -> bool:
	if not event_milestone_ready(i):
		return false
	var ev: Dictionary = _ensure_event()
	var m: Dictionary = ModesData.EVENT_MILESTONES[i]
	(ev.claimed as Array).append(i)
	if int(m.get("souls", 0)) > 0:
		_grant_souls(int(m.souls))
	if bool(m.get("title", false)):
		_grant_title(str(current_event().title))
	state_changed.emit()
	_autosave()
	return true

func event_claimable() -> int:
	var n: int = 0
	for i in ModesData.EVENT_MILESTONES.size():
		if event_milestone_ready(i):
			n += 1
	return n

# ================================================================= Expeditions
func expeditions() -> Array:
	return v4.get("expeditions", [])

func heroes_on_expedition() -> Array:
	var out: Array = []
	for e in expeditions():
		out.append_array(e.heroes)
	return out

## Owned heroes not already out, strongest promotion tier first (ties: highest index).
func expedition_candidates() -> Array:
	var away: Array = heroes_on_expedition()
	var out: Array = []
	for i in HeroesData.count():
		if i < hero_levels.size() and int(hero_levels[i]) > 0 and not away.has(i):
			out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool: return hero_tier(a) > hero_tier(b) if hero_tier(a) != hero_tier(b) else a > b)
	return out

func can_send_expedition(route_id: String) -> bool:
	var r: Dictionary = ModesData.route_by_id(route_id)
	if r.is_empty() or not feature("realm") or expeditions().size() >= ModesData.EXPEDITION_SLOTS:
		return false
	for e in expeditions():
		if str(e.route) == route_id:
			return false
	return ModesData.route_open(r, best_stage) and expedition_candidates().size() >= int(r.heroes)

func send_expedition(route_id: String) -> bool:
	if not can_send_expedition(route_id):
		return false
	var r: Dictionary = ModesData.route_by_id(route_id)
	var hs: Array = expedition_candidates().slice(0, int(r.heroes))
	var ex: Array = expeditions()
	ex.append({"route": route_id, "heroes": hs, "start": now_unix()})
	v4["expeditions"] = ex
	state_changed.emit()
	_autosave()
	return true

func expedition_left(e: Dictionary) -> int:
	var r: Dictionary = ModesData.route_by_id(str(e.route))
	var now: int = now_unix()
	if now < int(e.start):
		e.start = now   # clock moved back: the trip restarts rather than finishing early
	return maxi(0, int(e.start) + int(r.hours) * 3600 - now)

func expedition_reward(e: Dictionary) -> Dictionary:
	var r: Dictionary = ModesData.route_by_id(str(e.route))
	var ts: int = 0
	var mx: int = 0
	for h in e.heroes:
		ts += hero_tier(int(h))
		mx = maxi(mx, hero_tier(int(h)))
	var rw: Dictionary = ModesData.route_reward(r, maxi(run_best, best_stage), ts, mx)
	rw.essence = int(round(float(rw.essence) * essence_mult()))
	return rw

func claim_expedition(i: int) -> Dictionary:
	var ex: Array = expeditions()
	if i < 0 or i >= ex.size() or expedition_left(ex[i]) > 0:
		return {}
	var e: Dictionary = ex[i]
	var rw: Dictionary = expedition_reward(e)
	essence += int(rw.essence)
	if int(rw.souls) > 0:
		_grant_souls(int(rw.souls))
	ex.remove_at(i)
	v4["expeditions"] = ex
	v4.exp_done = int(v4.get("exp_done", 0)) + 1
	_mission_bump("expeditions", 1)
	expedition_done.emit(str(e.route), rw)
	state_changed.emit()
	_autosave()
	return rw

func expeditions_ready() -> int:
	var n: int = 0
	for e in expeditions():
		if expedition_left(e) <= 0:
			n += 1
	return n

func abandon_dungeon() -> void:
	if dungeon_active and trial_kind != "":
		_finish_trial(false)
	elif dungeon_active:
		_finish_dungeon(false)

# ================================================================= offline
func farm_stage() -> int:
	if farming:
		return stage
	return maxi(1, stage - 1) if Balance.is_boss(stage) else stage

func offline_rate() -> float:
	## Gold/sec used for offline earnings: idle DPS only, capped kill speed, no temporary buffs.
	var fs: int = farm_stage()
	var kt: float = Balance.base_hp(fs) / maxf(get_dps(), 1e-9) + Balance.num("combat", "respawn_seconds", 0.35)
	kt = maxf(kt, Balance.num("offline", "kill_time_floor", 3.0))
	return Balance.kill_gold(fs) * get_gold_mult(false) / kt

func offline_mult() -> float:
	var rx: Dictionary = retention_effects()
	return float(blessing().get("offline", 1.0)) * (1.0 + GearData.stat_total(equipped, "offline_pct")) * (1.0 + float(rx.get("offline_pct", 0.0))) * (1.0 + legion("offline") + skill_passive("passive_offline"))

func compute_offline() -> void:
	var n: int = now_unix()
	if n < max_seen_unix - 5:
		# Clock moved backwards: grant nothing, keep the high-water mark.
		_analytics("clock_rollback")
		last_active_unix = max_seen_unix
		return
	var elapsed: int = n - maxi(last_active_unix, 0)
	last_away_seconds = float(elapsed)
	max_seen_unix = maxi(max_seen_unix, n)
	last_active_unix = n
	if elapsed < int(Balance.num("offline", "min_seconds", 60)) or last_active_unix <= 0:
		return
	var secs: float = minf(float(elapsed), Balance.offline_cap_seconds())
	var g: float = Balance.offline_gold(offline_rate(), secs, offline_mult())
	if g <= 0.0:
		return
	var prev: float = float(pending_offline.get("gold", 0.0))
	var prev_s: float = float(pending_offline.get("seconds", 0.0))
	# An unclaimed earlier absence shares the cap, so two absences never pay double.
	var room: float = maxf(0.0, Balance.offline_cap_seconds() - prev_s)
	if secs > room:
		g *= room / maxf(secs, 1.0)
	if not is_finite(g):
		g = 0.0
	pending_offline = {"seconds": minf(secs + prev_s, Balance.offline_cap_seconds()), "gold": g + prev, "raw_elapsed": elapsed}
	offline_ready.emit(float(pending_offline.seconds), float(pending_offline.gold))
	# Comeback gems: long absence only, once per calendar day, high-water gated (not gold — avoids offline overlap).
	const COMEBACK_MIN := 18 * 3600
	const COMEBACK_GEMS := 25
	if elapsed >= COMEBACK_MIN:
		var today: int = day_index()
		if today > int(comeback.get("last_day", -1)) and pending_comeback_gems <= 0:
			pending_comeback_gems = COMEBACK_GEMS
			comeback_ready.emit(COMEBACK_GEMS)

func claim_offline(mult: float = 1.0) -> float:
	if pending_offline.is_empty():
		return 0.0
	var g: float = float(pending_offline.get("gold", 0.0)) * clampf(mult, 1.0, Balance.num("ads", "offline_multiplier", 2.0))
	pending_offline = {}
	add_gold(g)
	state_changed.emit()
	_autosave()
	return g

func time_warp() -> float:
	var cost: int = int(Balance.num("gems", "time_warp_cost", 60))
	if gems < cost:
		return 0.0
	gems -= cost
	var g: float = Balance.offline_gold(offline_rate(), Balance.num("gems", "time_warp_hours", 2.0) * 3600.0, offline_mult())
	add_gold(g)
	state_changed.emit()
	_autosave()
	return g

# ================================================================= ads & purchases
func is_supporter() -> bool:
	return bool(entitlements.get("supporter", false))

func ad_uses_left(kind: String) -> int:
	check_day()
	match kind:
		"boost":
			return maxi(0, int(Balance.num("ads", "boost_daily_cap", 6)) - int(ads_state.get("boost", 0)))
		"gems":
			return maxi(0, int(Balance.num("ads", "gem_ad_daily_cap", 3)) - int(ads_state.get("gems", 0)))
		"offline_x2":
			return 1 if (not pending_offline.is_empty() and float(pending_offline.get("seconds", 0.0)) >= Balance.num("ads", "offline_ad_min_seconds", 300)) else 0
	return 0

func boost_can_add() -> bool:
	return ad_uses_left("boost") > 0 and boost_seconds + Balance.num("ads", "boost_minutes", 30) * 60.0 <= Balance.num("ads", "boost_max_minutes", 120) * 60.0 + 1.0

func grant_ad_reward(kind: String) -> bool:
	## Called by AdService ONLY after the ad network reports the reward was earned (or for
	## Supporter Pack owners). Daily caps apply to everyone.
	if ad_uses_left(kind) <= 0:
		return false
	match kind:
		"boost":
			if not boost_can_add():
				return false
			boost_seconds += Balance.num("ads", "boost_minutes", 30) * 60.0
			ads_state.boost = int(ads_state.get("boost", 0)) + 1
			reward_granted.emit("2x gold boost: +%d min" % int(Balance.num("ads", "boost_minutes", 30)))
		"gems":
			var n: int = int(Balance.num("ads", "gem_ad_reward", 15))
			gems += n
			ads_state.gems = int(ads_state.get("gems", 0)) + 1
			reward_granted.emit("+%d gems" % n)
		"offline_x2":
			var g: float = claim_offline(Balance.num("ads", "offline_multiplier", 2.0))
			reward_granted.emit("+%s gold (doubled)" % format_num(g))
		_:
			return false
	stats.ads_watched = int(stats.ads_watched) + 1
	state_changed.emit()
	_autosave()
	return true

func owns_product(pid: String) -> bool:
	return bool(entitlements.get(pid, false))

func grant_purchase(pid: String, token: String) -> bool:
	## Called by IAPService only after a VERIFIED purchase. Idempotent per token and per
	## non-consumable product so a replayed callback can never double-grant.
	var p: Dictionary = MonetizationConfig.PRODUCTS.get(pid, {})
	if p.is_empty() or token.strip_edges() == "":
		return false
	if processed_tokens.has(token):
		return false
	var consumable: bool = MonetizationConfig.is_consumable(pid)
	if not consumable and owns_product(pid):
		_remember_token(token)
		return false
	var g: Dictionary = p.get("grant", {})
	gems += int(g.get("gems", 0))
	tickets += int(g.get("tickets", 0))
	essence += int(g.get("essence", 0))
	if g.has("entitlement"):
		entitlements[str(g.entitlement)] = true
	for c in g.get("cosmetics", []):
		if not cosmetics.owned.has(c):
			cosmetics.owned.append(c)
	if not consumable:
		entitlements[pid] = true
	if token != "":
		_remember_token(token)
	if g.has("item_rarity"):
		add_item(GearData.make_item(rng, "weapon", str(g.item_rarity)), "purchase")
	reward_granted.emit("%s delivered. Thank you!" % str(p.title))
	state_changed.emit()
	_autosave()
	return true

func restore_entitlement(pid: String, token: String) -> void:
	## Non-consumables found via query_purchases (reinstall / new device).
	if MonetizationConfig.is_consumable(pid) or owns_product(pid):
		return
	grant_purchase(pid, token)

func _remember_token(token: String) -> void:
	if processed_tokens.has(token):
		return
	processed_tokens.append(token)
	while processed_tokens.size() > 500:   # bounded; old consumable tokens are already consumed on Play
		processed_tokens.remove_at(0)
	while processed_tokens.size() > 200:
		processed_tokens.pop_front()

func buy_cosmetic(id: String) -> bool:
	var c: Dictionary = CosmeticsData.get_item(id)
	if c.is_empty() or int(c.cost) < 0 or cosmetics.owned.has(id):
		return false
	if gems < int(c.cost):
		return false
	gems -= int(c.cost)
	cosmetics.owned.append(id)
	select_cosmetic(id)
	return true

func select_cosmetic(id: String) -> bool:
	var c: Dictionary = CosmeticsData.get_item(id)
	if c.is_empty() or not cosmetics.owned.has(id):
		return false
	cosmetics[str(c.kind)] = id
	if str(c.kind) == "title":
		title_id = id
	state_changed.emit()
	return true

# ================================================================= daily login
func can_claim_daily() -> bool:
	return day_index() > int(daily.get("last_day", -1))

func daily_next_reward() -> Dictionary:
	return DailyData.reward_for(int(daily.get("claims", 0)))

func claim_daily() -> Dictionary:
	if not can_claim_daily():
		return {}
	var r: Dictionary = daily_next_reward()
	daily.last_day = day_index()
	daily.claims = int(daily.get("claims", 0)) + 1
	gems += int(r.gems)
	tickets += int(r.tickets)
	essence += int(r.essence)
	stats.daily_claims = int(stats.daily_claims) + 1
	state_changed.emit()
	_autosave()
	return r

# ================================================================= missions
func unlocked_features() -> Array:
	var out: Array = []
	for f in FEATURES:
		if feature(f):
			out.append(f)
	if feature("realm") and rush_beaten().size() >= ModesData.RUSH_MIN_BOSSES:
		out.append("rush")   # Rush missions only once the Rush is open
	return out

func _new_missions(d: int) -> void:
	var ids: Array = MissionsData.pick_for_day(d, unlocked_features())
	missions = {"day": d, "ids": ids, "progress": [0, 0, 0], "claimed": [false, false, false], "bonus": false}

func _mission_bump(stat: String, amount: int) -> void:
	if missions.is_empty():
		return
	var ids: Array = missions.get("ids", [])
	var prog: Array = missions.get("progress", [])
	for i in ids.size():
		var def: Dictionary = MissionsData.get_def(str(ids[i]))
		if def.is_empty() or str(def.stat) != stat or i >= prog.size():
			continue
		var before: int = int(prog[i])
		if before >= int(def.target):
			continue
		prog[i] = mini(int(def.target), before + amount)
		if int(prog[i]) >= int(def.target):
			mission_completed.emit(i)

func mission_info(i: int) -> Dictionary:
	var ids: Array = missions.get("ids", [])
	if i < 0 or i >= ids.size():
		return {}
	var def: Dictionary = MissionsData.get_def(str(ids[i]))
	var prog: int = int(missions.progress[i])
	return {"id": ids[i], "text": str(def.text) % int(def.target), "progress": prog, "target": int(def.target),
		"done": prog >= int(def.target), "claimed": bool(missions.claimed[i])}

func claim_mission(i: int) -> bool:
	var info: Dictionary = mission_info(i)
	if info.is_empty() or not bool(info.done) or bool(info.claimed):
		return false
	missions.claimed[i] = true
	gems += MissionsData.MISSION_GEMS
	stats.missions_completed = int(stats.missions_completed) + 1
	_check_achievements_ready()
	state_changed.emit()
	_autosave()
	return true

func mission_bonus_ready() -> bool:
	if missions.is_empty() or bool(missions.get("bonus", false)):
		return false
	for c in missions.get("claimed", []):
		if not bool(c):
			return false
	return true

func claim_mission_bonus() -> bool:
	if not mission_bonus_ready():
		return false
	missions.bonus = true
	gems += MissionsData.BONUS_GEMS
	tickets += MissionsData.BONUS_TICKETS
	essence += MissionsData.BONUS_ESSENCE
	state_changed.emit()
	_autosave()
	return true

# ================================================================= achievements
func stat_value(key: String) -> float:
	match key:
		"best_stage":
			return float(best_stage)
		"ascensions":
			return float(ascensions)
		"codex_found":
			return float(codex_found())
		"biomes_seen":
			return float((v4.get("biomes_seen", []) as Array).size())
		"promo_tiers":
			var t: int = 0
			for k in (v4.get("promo", {}) as Dictionary).keys():
				t += int(v4.promo[k])
			return float(t)
		"boss_loot":
			return float(boss_loot_found())
		"tower_best":
			return float(tower_best())
		"rush_clears":
			return float((v4.get("rush", {}) as Dictionary).get("clears", 0))
		"relics_found":
			return float((v4.get("relics", {}) as Dictionary).size())
		"event_titles":
			var n: int = 0
			for e in ModesData.EVENTS:
				if cosmetics.owned.has(str(e.title)):
					n += 1
			return float(n)
		"elite_kills", "weak_hits", "shield_breaks", "interrupts", "souls_total", "reforges", "exp_done", "depth_best", "combos", "transcends":
			return float(v4.get(key, 0))
	return float(stats.get(key, 0))

func achievement_status(line_id: String) -> Dictionary:
	var line: Dictionary = AchievementsData.get_line(line_id)
	if line.is_empty():
		return {}
	var claimed: int = int(achievements.get(line_id, 0))
	var tiers: Array = line.tiers
	var cur: float = stat_value(str(line.stat))
	if claimed >= tiers.size():
		return {"line": line, "claimed": claimed, "complete": true, "claimable": false, "progress": cur, "target": float(tiers[tiers.size() - 1]), "tier_index": tiers.size() - 1}
	var target: float = float(tiers[claimed])
	return {"line": line, "claimed": claimed, "complete": false, "claimable": cur >= target, "progress": cur, "target": target,
		"tier_index": claimed, "reward": AchievementsData.reward_for(claimed, line)}

func claim_achievement(line_id: String) -> bool:
	var st: Dictionary = achievement_status(line_id)
	if st.is_empty() or not bool(st.claimable):
		return false
	var r: Dictionary = st.reward
	achievements[line_id] = int(st.claimed) + 1
	gems += int(r.gems)
	skill_points += int(r.skill_points)
	essence += int(r.get("essence", 0))
	if int(achievements[line_id]) >= (st.line.tiers as Array).size():
		_grant_title(AchievementsData.title_id(line_id))
	state_changed.emit()
	_autosave()
	return true

func claimable_achievements() -> int:
	var n: int = 0
	for l in AchievementsData.LINES:
		if bool(achievement_status(str(l.id)).get("claimable", false)):
			n += 1
	return n

func _check_achievements_ready() -> void:
	for l in AchievementsData.LINES:
		var st: Dictionary = achievement_status(str(l.id))
		if bool(st.get("claimable", false)):
			achievement_ready.emit(str(l.id))

func goals_attention() -> int:
	## Count of claimable things in the Goals tab (badge).
	var n: int = claimable_achievements()
	for i in 3:
		var m: Dictionary = mission_info(i)
		if not m.is_empty() and bool(m.done) and not bool(m.claimed):
			n += 1
	if mission_bonus_ready():
		n += 1
	if can_claim_daily():
		n += 1
	var wi: Dictionary = weekly_info()
	if int(wi.get("reward_gems", 0)) > int(wi.get("claimed_gems", 0)):
		n += 1
	return n

# ================================================================= features & onboarding
func feature(name: String) -> bool:
	return bool(features.get(name, false))

func check_unlocks() -> void:
	var want: Dictionary = {
		"heroes": int(stats.kills) >= 3 or gold >= Balance.hero_level_cost(0, int(hero_levels[0])),
		"skills": best_stage >= 5,
		"goals": best_stage >= 8,
		"gear": best_stage >= 11 or not inventory.is_empty() or _any_equipped(),
		"shop": best_stage >= 15,
		"dungeon": best_stage >= 20,
		"ascend": best_stage >= 40,
		"realm": best_stage >= 10,
	}
	for f in FEATURES:
		if bool(want[f]) and not feature(f):
			features[f] = true
			feature_unlocked.emit(f)
			queue_unlock_ceremony(f)
			_analytics("unlock_" + f)
			if f == "heroes" and ftue_step <= 1:
				advance_ftue(2)
			if f == "skills" and ftue_step == 3:
				advance_ftue(4)
			if f == "gear" and ftue_step == 5:
				advance_ftue(6)

func _any_equipped() -> bool:
	for s in GearData.SLOTS:
		if equipped.get(s) != null:
			return true
	return false

func advance_ftue(to_step: int) -> void:
	if to_step > ftue_step:
		ftue_step = to_step
		_analytics("ftue_%d" % to_step)
		state_changed.emit()

func ftue_hint() -> Dictionary:
	## Current teaching step for the goal strip: {text, target}.
	match ftue_step:
		0:
			return {"text": "Tap the monster to attack!", "target": "arena"}
		1:
			return {"text": "Your hero fights on its own too. Defeat %d foes to clear a stage." % Balance.kills_per_stage(), "target": "arena"}
		2:
			return {"text": "Spend gold: level up Ember Knight in Heroes.", "target": "tab_heroes"}
		3:
			return {"text": "Reach stage 5 to unlock skills.", "target": ""}
		4:
			return {"text": "Use Power Strike for a big hit!", "target": "skill_power_strike"}
		5:
			return {"text": "A boss waits at stage 10. Beat it before your HP runs out!", "target": ""}
		6:
			return {"text": "You found gear! Equip it in the Gear tab.", "target": "tab_gear"}
	return {}

func next_goal() -> Dictionary:
	## Always-visible short-term goal once onboarding is done.
	if farming:
		var est: float = boss_ready_estimate()
		if est < 0.8:
			return {"text": "You're strong enough. Challenge the boss!", "progress": 1.0}
		return {"text": "Level up heroes, then challenge the boss again.", "progress": clampf(0.8 / maxf(est, 0.01), 0.0, 1.0)}
	var unlock_preview: Dictionary = next_unlock_preview()
	if not unlock_preview.is_empty() and float(unlock_preview.get("progress", 1.0)) < 1.0:
		# Prefer the nearest feature unlock when it's close (within ~5 stages).
		var need: int = int(unlock_preview.get("stage", 0))
		if need - best_stage <= 5:
			return {"text": str(unlock_preview.get("text", "")), "progress": float(unlock_preview.get("progress", 0.0))}
	for i in hero_levels.size():
		if int(hero_levels[i]) == 0:
			var u: int = Balance.hero_unlock_stage(i)
			if run_best < u:
				return {"text": "Reach stage %d to recruit %s" % [u, HeroesData.HEROES[i].name], "progress": float(run_best) / float(u)}
			break
	if run_best < Balance.ascend_min_stage() and best_stage >= 40:
		return {"text": "Reach stage %d to Ascend for Legend Marks" % Balance.ascend_min_stage(), "progress": float(run_best) / float(Balance.ascend_min_stage())}
	var next_boss: int = (floori(float(stage) / 10.0) + 1) * 10
	if Balance.is_boss(stage):
		next_boss = stage
	return {"text": "Next boss: stage %d" % next_boss, "progress": 1.0 - float(next_boss - stage) / 10.0}

func next_unlock_preview() -> Dictionary:
	## Card data for the next locked feature (or empty when everything is unlocked).
	var gates := [
		{"feature": "heroes", "stage": 3, "label": "Heroes tab", "blurb": "Recruit and level a roster of 24 heroes."},
		{"feature": "skills", "stage": 5, "label": "Skills", "blurb": "Active bursts and permanent passives."},
		{"feature": "goals", "stage": 8, "label": "Goals", "blurb": "Daily missions, calendar, and weekly challenges."},
		{"feature": "gear", "stage": 11, "label": "Gear", "blurb": "Equip drops and upgrade with Essence."},
		{"feature": "shop", "stage": 15, "label": "Shop", "blurb": "Summons, cosmetics, and optional packs."},
		{"feature": "dungeon", "stage": 20, "label": "Daily Dungeon", "blurb": "A rotating challenge with Essence and gear."},
		{"feature": "ascend", "stage": 40, "label": "Ascension", "blurb": "Reset for permanent Legend Marks."},
	]
	for g in gates:
		if not feature(str(g.feature)):
			var st: int = int(g.stage)
			return {
				"feature": str(g.feature),
				"stage": st,
				"label": str(g.label),
				"blurb": str(g.blurb),
				"text": "Unlock %s at stage %d" % [str(g.label), st],
				"progress": clampf(float(best_stage) / float(st), 0.0, 1.0),
			}
	return {}


# ================================================================= retention
func goal_hierarchy() -> Dictionary:
	## CURRENT / NEXT REWARD / MAJOR — always on the Fight HUD.
	var ftue: Dictionary = ftue_hint()
	if not ftue.is_empty():
		return {
			"current": {"text": str(ftue.text), "progress": 0.0, "target": str(ftue.get("target", ""))},
			"next_reward": {"text": "Finish the tutorial to unlock your Journey", "progress": float(ftue_step) / float(FTUE_DONE)},
			"major": {"text": "Ascend at stage %d" % Balance.ascend_min_stage(), "progress": 0.0},
			"micro": micro_goal(),
		}
	var cur: Dictionary = next_goal()
	cur["target"] = "boss" if farming else str(cur.get("target", ""))
	return {
		"current": cur,
		"next_reward": _next_reward_goal(),
		"major": _major_goal(),
		"micro": micro_goal(),
	}

func micro_goal() -> Dictionary:
	## Explicit "one more" after kills / upgrades.
	if farming:
		var est: float = boss_ready_estimate()
		if est < 0.8:
			return {"text": "Challenge the boss now", "progress": 1.0}
		return {"text": "Grow stronger — then rematch", "progress": clampf(0.8 / maxf(est, 0.01), 0.0, 1.0)}
	if in_boss:
		var pct: float = 1.0 - clampf(enemy_hp / maxf(enemy_max_hp, 1.0), 0.0, 1.0)
		return {"text": "Finish the boss (%.0f%%)" % (pct * 100.0), "progress": pct}
	var need: int = Balance.kills_per_stage()
	var left: int = need - wave
	if left > 0:
		var clearing_to_boss: bool = (wave + 1 >= need and Balance.is_boss(stage + 1)) or Balance.is_boss(stage)
		return {"text": ("%d more to boss" if clearing_to_boss else "%d more to clear stage") % left, "progress": float(wave) / float(need)}
	var bi: int = best_hero_purchase()
	if bi >= 0:
		var cost: float = hero_cost(bi, 1)
		if cost > 0.0:
			return {"text": "Gold until next %s level" % str(HeroesData.HEROES[bi].name), "progress": clampf(gold / cost, 0.0, 1.0)}
	if skill_points > 0 and feature("skills"):
		return {"text": "Spend a Skill Point", "progress": 1.0}
	if can_ascend():
		return {"text": "Ascend for Legend Marks", "progress": 1.0}
	var asc_at: int = Balance.ascend_min_stage()
	if run_best < asc_at:
		return {"text": "Ascension in %d stages" % (asc_at - run_best), "progress": float(run_best) / float(asc_at)}
	return {"text": "Push your best stage", "progress": 0.5}

func _next_reward_goal() -> Dictionary:
	if can_claim_daily():
		return {"text": "Daily reward ready", "progress": 1.0}
	for i in 3:
		var m: Dictionary = mission_info(i)
		if not m.is_empty() and bool(m.get("done", false)) and not bool(m.get("claimed", false)):
			return {"text": "Mission ready: %s" % str(m.get("text", "")), "progress": 1.0}
	if mission_bonus_ready():
		return {"text": "Daily mission bonus ready", "progress": 1.0}
	var wi: Dictionary = weekly_info()
	if int(wi.get("reward_gems", 0)) > int(wi.get("claimed_gems", 0)):
		return {"text": "Weekly PB reward ready (+%d gems)" % (int(wi.reward_gems) - int(wi.claimed_gems)), "progress": 1.0}
	for line in AchievementsData.LINES:
		var st: Dictionary = achievement_status(str(line.id))
		if bool(st.get("claimable", false)):
			return {"text": "Achievement ready: %s" % str(line.name), "progress": 1.0}
	var up: Dictionary = next_unlock_preview()
	if not up.is_empty():
		return {"text": str(up.get("text", "")), "progress": float(up.get("progress", 0.0))}
	var next_boss: int = (floori(float(stage) / 10.0) + 1) * 10
	if Balance.is_boss(stage):
		next_boss = stage
	return {"text": "Boss clear gems at stage %d" % next_boss, "progress": clampf(1.0 - float(next_boss - stage) / 10.0, 0.0, 1.0)}

func _major_goal() -> Dictionary:
	var asc_at: int = Balance.ascend_min_stage()
	if not feature("ascend"):
		return {"text": "Unlock Ascension (stage 40)", "progress": clampf(float(best_stage) / 40.0, 0.0, 1.0)}
	if run_best < asc_at:
		return {"text": "First Ascension at stage %d" % asc_at, "progress": float(run_best) / float(asc_at)}
	if can_ascend():
		return {"text": "Ascend now — claim %s Marks" % format_num(ascend_preview()), "progress": 1.0}
	var next_need: int = 0
	for c in CosmeticsData.prestige_unlocks():
		var need: int = int(c.get("ascensions", 0))
		if ascensions < need and not cosmetics.owned.has(str(c.id)) and (next_need == 0 or need < next_need):
			next_need = need
	if next_need > 0:
		return {"text": "Ascension cosmetic at %d Ascensions" % next_need, "progress": float(ascensions) / float(next_need)}
	var wi: Dictionary = weekly_info()
	if int(wi.get("progress", 0)) > 0:
		return {"text": "Weekly: %s — beat your best (%d)" % [str(wi.get("name", "")), int(wi.get("best", 0))], "progress": clampf(float(wi.progress) / float(maxi(int(wi.best), 1)), 0.0, 1.0)}
	return {"text": "Carve a deeper Legend Mark Path", "progress": clampf(float(mark_path.size()) / 12.0, 0.0, 1.0)}

func build_identity() -> Dictionary:
	## Burst / Gold Rush / Iron / Crit Tap from skills + gear + roles + Mark Path.
	var scores := {"Burst": 0.0, "Gold Rush": 0.0, "Iron": 0.0, "Crit Tap": 0.0}
	scores["Burst"] += float(skill_level("power_strike")) * 1.2 + float(skill_level("meteor")) * 1.5 + float(skill_level("berserk")) * 1.0
	scores["Gold Rush"] += float(skill_level("gold_rush")) * 1.4 + float(skill_level("treasure_sense")) * 1.2
	scores["Iron"] += float(skill_level("iron_will")) * 1.5 + float(skill_level("berserk")) * 0.2
	scores["Crit Tap"] += float(skill_level("keen_eye")) * 1.5 + float(skill_level("vital_focus")) * 1.2 + float(skill_level("power_strike")) * 0.3
	scores["Burst"] += GearData.stat_total(equipped, "dps_pct") * 20.0
	scores["Gold Rush"] += GearData.stat_total(equipped, "gold_pct") * 25.0
	scores["Iron"] += GearData.stat_total(equipped, "toughness") * 40.0
	scores["Crit Tap"] += GearData.stat_total(equipped, "crit_chance") * 50.0 + GearData.stat_total(equipped, "tap_pct") * 20.0
	var roles := {}
	for i in hero_levels.size():
		if int(hero_levels[i]) > 0:
			roles[str(HeroesData.HEROES[i].role)] = true
	if roles.has("Assassin") or roles.has("Mage"):
		scores["Burst"] += 2.0
	if roles.has("Support") or roles.has("Summoner"):
		scores["Gold Rush"] += 1.5
	if roles.has("Tank") or roles.has("Healer"):
		scores["Iron"] += 2.0
	if roles.has("Ranger"):
		scores["Crit Tap"] += 1.5
	for nid in mark_path:
		var br: String = str(RetentionData.mark_node(str(nid)).get("branch", ""))
		if br == "Burst":
			scores["Burst"] += 2.0
		elif br == "Fortune":
			scores["Gold Rush"] += 2.0
		elif br == "Bulwark":
			scores["Iron"] += 2.0
		elif br == "Flow":
			scores["Crit Tap"] += 1.0
			scores["Burst"] += 1.0
	var best_name := "Adventurer"
	var best_v := -1.0
	for k in scores.keys():
		if float(scores[k]) > best_v:
			best_v = float(scores[k])
			best_name = str(k)
	var blurbs := {
		"Burst": "Big hits and skill spikes.",
		"Gold Rush": "Stack gold, buy faster, push sooner.",
		"Iron": "Outlast bosses with Toughness.",
		"Crit Tap": "Tap crits carry the fight.",
		"Adventurer": "A balanced legend in the making.",
	}
	return {"id": best_name.to_lower().replace(" ", "_"), "name": best_name, "blurb": str(blurbs.get(best_name, "")), "scores": scores}

func retention_effects() -> Dictionary:
	## Soft bonuses from Mark Path + optional daily mod + discovered synergies + active mastery.
	var e := {
		"tap_pct": 0.0, "crit_chance": 0.0, "skill_power_pct": 0.0, "gold_pct": 0.0,
		"offline_pct": 0.0, "essence_pct": 0.0, "toughness": 0.0, "boss_hp_pct": 0.0,
		"boss_tempo": 0.0, "cdr_pct": 0.0, "marks_pct": 0.0, "dps_pct": 0.0,
		"ascend_sp": 0, "no_skills": false, "swift_foes": false, "glass_cannon": false,
		"tap_only": false, "gold_ascetic": false,
	}
	for nid in mark_path:
		var fx: Dictionary = RetentionData.mark_node(str(nid)).get("effects", {})
		for k in fx.keys():
			if k == "ascend_sp":
				e.ascend_sp = int(e.ascend_sp) + int(fx[k])
			elif e.has(k):
				e[k] = float(e[k]) + float(fx[k])
	_ensure_daily_mod()
	if bool(daily_mod.get("active", false)):
		var fx2: Dictionary = RetentionData.daily_modifier_for_day(int(daily_mod.get("day", 0))).get("effects", {})
		for k in fx2.keys():
			if e.has(k):
				e[k] = float(e[k]) + float(fx2[k])
	for sid in synergies_found:
		var s: Dictionary = RetentionData.synergy(str(sid))
		if not _synergy_active(s):
			continue
		var fx3: Dictionary = s.get("effects", {})
		for k in fx3.keys():
			if e.has(k):
				e[k] = float(e[k]) + float(fx3[k])
	var mid: String = str(mastery.get("active", ""))
	if mid != "":
		match str(RetentionData.mastery_challenge(mid).get("modifier", "")):
			"no_skills":
				e.no_skills = true
			"swift_foes":
				e.swift_foes = true
			"glass_cannon":
				e.glass_cannon = true
				e.tap_pct = float(e.tap_pct) + 0.40
				e.dps_pct = float(e.dps_pct) + 0.40
			"tap_only":
				e.tap_only = true
			"gold_ascetic":
				e.gold_ascetic = true
	return e

func _synergy_active(s: Dictionary) -> bool:
	if s.is_empty():
		return false
	if s.has("need_count"):
		var nc: Dictionary = s.need_count
		var want: String = str(nc.get("rarity", "legendary"))
		var need_n: int = int(nc.get("count", 3))
		var have := 0
		for slot in GearData.SLOTS:
			var it = equipped.get(slot)
			if it is Dictionary and GearData.rarity_index(str(it.rarity)) >= GearData.rarity_index(want):
				have += 1
		return have >= need_n
	var need: Dictionary = s.get("need", {})
	for slot in need.keys():
		var it = equipped.get(str(slot))
		if not (it is Dictionary):
			return false
		if GearData.rarity_index(str(it.rarity)) < GearData.rarity_index(str(need[slot])):
			return false
	return true

func can_buy_mark_node(id: String) -> bool:
	var n: Dictionary = RetentionData.mark_node(id)
	if n.is_empty() or mark_path.has(id):
		return false
	for req in n.get("requires", []):
		if not mark_path.has(str(req)):
			return false
	return marks >= float(n.get("cost", 9999))

func buy_mark_node(id: String) -> bool:
	## Spends Marks (opportunity cost vs raw DPS) for a specialized node.
	if not can_buy_mark_node(id):
		return false
	var n: Dictionary = RetentionData.mark_node(id)
	marks = maxf(0.0, marks - float(n.get("cost", 0)))
	mark_path.append(id)
	_dps_cache = -1.0
	mark_node_bought.emit(id)
	toast.emit("Mark Path: %s" % str(n.get("name", id)))
	state_changed.emit()
	_autosave()
	return true

func _ensure_daily_mod() -> void:
	var d: int = day_index()
	if int(daily_mod.get("day", -1)) == d and str(daily_mod.get("id", "")) != "":
		return
	var m: Dictionary = RetentionData.daily_modifier_for_day(d)
	var keep_active: bool = int(daily_mod.get("day", -1)) == d and bool(daily_mod.get("active", false))
	daily_mod = {"day": d, "id": str(m.get("id", "")), "active": keep_active}

func daily_modifier_info() -> Dictionary:
	_ensure_daily_mod()
	var m: Dictionary = RetentionData.daily_modifier_for_day(int(daily_mod.get("day", day_index())))
	return {"id": str(m.get("id", "")), "name": str(m.get("name", "")), "desc": str(m.get("desc", "")), "active": bool(daily_mod.get("active", false))}

func set_daily_modifier_active(on: bool) -> void:
	_ensure_daily_mod()
	daily_mod.active = on
	_dps_cache = -1.0
	state_changed.emit()

func start_mastery(id: String) -> bool:
	var ch: Dictionary = RetentionData.mastery_challenge(id)
	if ch.is_empty():
		return false
	if best_stage < int(ch.get("min_stage", 1)):
		toast.emit("Reach stage %d first" % int(ch.min_stage))
		return false
	if in_boss or dungeon_active:
		toast.emit("Finish the current fight first")
		return false
	mastery.active = id
	farming = false
	if not Balance.is_boss(stage):
		wave = Balance.kills_per_stage() - 1
	_dps_cache = -1.0
	toast.emit("Mastery: %s" % str(ch.get("name", id)))
	state_changed.emit()
	return true

func clear_mastery() -> void:
	if str(mastery.get("active", "")) == "":
		return
	mastery.active = ""
	_dps_cache = -1.0
	state_changed.emit()

func _mastery_on_boss_cleared(cleared_stage: int) -> void:
	var mid: String = str(mastery.get("active", ""))
	if mid == "":
		return
	var ch: Dictionary = RetentionData.mastery_challenge(mid)
	if ch.is_empty():
		mastery.active = ""
		return
	if not (mastery.bests is Dictionary):
		mastery.bests = {}
	if cleared_stage > int(mastery.bests.get(mid, 0)):
		mastery.bests[mid] = cleared_stage
	var first: bool = not (mastery.cleared is Array and mastery.cleared.has(mid))
	if first:
		if not (mastery.cleared is Array):
			mastery.cleared = []
		mastery.cleared.append(mid)
		gems += int(ch.get("gem_reward", 10))
		var tid: String = str(ch.get("title", ""))
		if tid != "" and not cosmetics.owned.has(tid):
			cosmetics.owned.append(tid)
			title_id = tid
			cosmetics.title = tid
		mastery_cleared.emit(mid)
		reward_granted.emit("Mastery cleared: %s" % str(ch.get("name", mid)))
	mastery.active = ""
	_dps_cache = -1.0

func welcome_back_card() -> Dictionary:
	## Calm single card. Integrates comeback gems — no popup bombardment.
	var away: float = last_away_seconds
	if away < 3600.0 and pending_comeback_gems <= 0:
		return {}
	var band := "hour"
	if away >= 30.0 * 86400.0:
		band = "month"
	elif away >= 7.0 * 86400.0:
		band = "week"
	elif away >= 86400.0:
		band = "day"
	var g: Dictionary = goal_hierarchy()
	var lines: PackedStringArray = []
	lines.append("You were away %s." % format_duration(away))
	lines.append("You were pushing: %s" % str(g.current.get("text", "the realm")))
	lines.append("Next up: %s" % str(g.next_reward.get("text", "")))
	if pending_comeback_gems > 0:
		lines.append("Comeback gift: +%d gems (once per day after 18h away)." % pending_comeback_gems)
	var dm: Dictionary = daily_modifier_info()
	if str(dm.get("name", "")) != "":
		lines.append("Today's optional fight vibe: %s." % str(dm.name))
	return {"band": band, "lines": lines, "comeback_gems": pending_comeback_gems, "goal": g}

func check_lore_unlocks() -> void:
	for s in RetentionData.lore_scraps():
		var sid: String = str(s.get("id", ""))
		if sid == "" or lore_owned.has(sid):
			continue
		var u: Dictionary = s.get("unlock", {})
		var ok := true
		if u.has("best_stage") and best_stage < int(u.best_stage):
			ok = false
		if u.has("ascensions") and ascensions < int(u.ascensions):
			ok = false
		if u.has("dungeons_cleared") and int(stats.get("dungeons_cleared", 0)) < int(u.dungeons_cleared):
			ok = false
		if u.has("synergies") and synergies_found.size() < int(u.synergies):
			ok = false
		if ok:
			lore_owned.append(sid)
			lore_unlocked.emit(sid)
			toast.emit("Lore: %s" % str(s.get("title", sid)))

func _roll_rare_event() -> void:
	if dungeon_active or in_boss:
		return
	for ev in RetentionData.rare_events():
		if best_stage < int(ev.get("min_stage", 1)):
			continue
		if rng.randf() > float(ev.get("chance", 0.0)):
			continue
		var rew: Dictionary = ev.get("reward", {})
		if int(rew.get("gems", 0)) > 0:
			gems += int(rew.gems)
		if int(rew.get("essence", 0)) > 0:
			essence += int(round(float(rew.essence) * (1.0 + float(retention_effects().essence_pct))))
		if float(rew.get("gold_mult", 0.0)) > 0.0:
			add_gold(Balance.kill_gold(stage) * float(rew.gold_mult) * get_gold_mult())
		if bool(rew.get("lore", false)):
			check_lore_unlocks()
		rare_event.emit(str(ev.get("id", "")))
		reward_granted.emit("%s — %s" % [str(ev.get("name", "")), str(ev.get("text", ""))])
		break

func discover_synergies() -> void:
	for s in RetentionData.synergies():
		var sid: String = str(s.get("id", ""))
		if sid == "" or synergies_found.has(sid):
			continue
		if not _synergy_active(s):
			continue
		synergies_found.append(sid)
		var tid: String = str(s.get("title", ""))
		if tid != "" and not cosmetics.owned.has(tid):
			cosmetics.owned.append(tid)
		synergy_discovered.emit(sid)
		toast.emit("Synergy discovered: %s" % str(s.get("name", sid)))
		check_lore_unlocks()

func journey_tiers() -> Dictionary:
	## Short / Medium / Long goals for the Journey screen.
	var short: Array = [micro_goal()]
	var wi: Dictionary = weekly_info()
	for i in 3:
		var m: Dictionary = mission_info(i)
		if not m.is_empty() and not bool(m.get("claimed", false)):
			short.append({"text": str(m.text), "progress": float(m.progress) / maxf(float(m.target), 1.0)})
	var medium: Array = [_next_reward_goal()]
	if str(wi.get("name", "")) != "":
		medium.append({"text": "Weekly %s: %d (best %d)" % [wi.name, int(wi.progress), int(wi.best)], "progress": clampf(float(wi.progress) / float(maxi(int(wi.best), 1)), 0.05, 1.0)})
	var dm: Dictionary = daily_modifier_info()
	if str(dm.get("name", "")) != "":
		medium.append({"text": "Daily vibe%s: %s" % [" (on)" if bool(dm.active) else "", str(dm.name)], "progress": 1.0 if bool(dm.active) else 0.0})
	var long: Array = [_major_goal()]
	long.append({"text": "Mark Path nodes %d/12" % mark_path.size(), "progress": float(mark_path.size()) / 12.0})
	var lore_n: int = RetentionData.lore_scraps().size()
	long.append({"text": "Lore scraps %d/%d" % [lore_owned.size(), lore_n], "progress": float(lore_owned.size()) / maxf(float(lore_n), 1.0)})
	var mast_n: int = RetentionData.mastery_challenges().size()
	var mast_c: int = mastery.cleared.size() if mastery.cleared is Array else 0
	long.append({"text": "Masteries cleared %d/%d" % [mast_c, mast_n], "progress": float(mast_c) / maxf(float(mast_n), 1.0)})
	return {"short": short, "medium": medium, "long": long}

func queue_unlock_ceremony(feature_id: String) -> void:
	if not pending_unlocks.has(feature_id):
		pending_unlocks.append(feature_id)
	unlock_ceremony.emit(feature_id)


# ================================================================= formatting
const SHORT_SUFFIXES := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]

func format_num(n: float) -> String:
	if is_nan(n) or is_inf(n):
		return "MAX" if (is_inf(n) and n > 0.0) else "0"
	var neg: bool = n < 0.0
	var a: float = absf(n)
	var s: String
	if a < 1000.0:
		s = str(int(floor(a))) if a >= 100.0 or a == floor(a) else ("%.1f" % a).trim_suffix(".0")
	else:
		var sci: bool = false
		var st: Node = get_node_or_null("/root/Settings")
		if st != null and str(st.get_value("number_format")) == "scientific":
			sci = true
		var e3: int = floori(log(a) / log(1000.0) + 1e-9)
		if sci:
			var e: int = floori(log(a) / log(10.0) + 1e-9)
			s = "%.2fe%d" % [a / pow(10.0, e), e]
		else:
			var mant: float = a / pow(1000.0, e3)
			if mant >= 999.95:
				mant /= 1000.0
				e3 += 1
			var suf: String
			if e3 < SHORT_SUFFIXES.size():
				suf = SHORT_SUFFIXES[e3]
			else:
				var k: int = e3 - SHORT_SUFFIXES.size()
				suf = char(97 + floori(float(k) / 26.0) % 26) + char(97 + k % 26)
			s = ("%.2f" % mant if mant < 10.0 else ("%.1f" % mant if mant < 100.0 else "%d" % int(mant))) + suf
	return ("-" + s) if neg else s

func format_duration(secs: float) -> String:
	var t: int = maxi(0, int(secs))
	var h: int = floori(float(t) / 3600.0)
	var m: int = floori(float(t % 3600) / 60.0)
	var s: int = t % 60
	if h > 0:
		return "%dh %02dm" % [h, m]
	if m > 0:
		return "%dm %02ds" % [m, s]
	return "%ds" % s

# ================================================================= weekly challenge
func _ensure_weekly(d: int = -1) -> void:
	if d < 0:
		d = day_index()
	var week: int = WeeklyData.week_index(d)
	var prev: Dictionary = weekly.duplicate(true)
	if int(weekly.get("week", -1)) == week and str(weekly.get("id", "")) != "":
		return
	var ch: Dictionary = WeeklyData.challenge_for_week(week)
	weekly = {"week": week, "id": str(ch.get("id", "")), "progress": 0, "claimed": false, "claimed_gems": 0}
	for k in prev.keys():
		if str(k).begins_with("pb_"):
			weekly[str(k)] = _inum(prev[k], 0, 2000000000, 0)

func weekly_info() -> Dictionary:
	_ensure_weekly()
	var ch: Dictionary = {}
	for c in WeeklyData.CHALLENGES:
		if str(c.id) == str(weekly.get("id", "")):
			ch = c
			break
	if ch.is_empty():
		ch = WeeklyData.challenge_for_day(day_index())
	var progress: int = int(weekly.get("progress", 0))
	var key: String = "pb_" + str(ch.get("id", ""))
	var pb: int = maxi(int(weekly.get(key, 0)), progress)
	return {
		"id": str(ch.get("id", "")),
		"name": str(ch.get("name", "Weekly")),
		"desc": str(ch.get("desc", "")),
		"unit": str(ch.get("unit", "")),
		"progress": progress,
		"best": pb,
		"week": int(weekly.get("week", 0)),
		"claimed": bool(weekly.get("claimed", false)),
		"reward_gems": weekly_reward_gems(progress),
		"claimed_gems": int(weekly.get("claimed_gems", 0)),
	}

func weekly_reward_gems(score: int) -> int:
	## Soft personal-best rewards — gems only, never power.
	if score <= 0:
		return 0
	return mini(80, 10 + int(sqrt(float(score)) * 2.0))

func _bump_weekly(stat: String, amount: int) -> void:
	if amount <= 0:
		return
	_ensure_weekly()
	var ch: Dictionary = {}
	for c in WeeklyData.CHALLENGES:
		if str(c.id) == str(weekly.get("id", "")):
			ch = c
			break
	if ch.is_empty() or str(ch.get("stat", "")) != stat:
		return
	var before: int = int(weekly.get("progress", 0))
	var after: int = before + amount
	weekly["progress"] = after
	var key: String = "pb_" + str(ch.id)
	var pb: int = int(weekly.get(key, 0))
	if after > pb:
		weekly[key] = after
		weekly_best.emit(str(ch.id), after)
	if after > before and bool(weekly.get("claimed", false)) and weekly_reward_gems(after) > int(weekly.get("claimed_gems", 0)):
		weekly["claimed"] = false

func claim_weekly_reward() -> int:
	var info: Dictionary = weekly_info()
	var gems_n: int = int(info.get("reward_gems", 0))
	var already: int = int(weekly.get("claimed_gems", 0))
	var gain: int = maxi(0, gems_n - already)
	if gain <= 0:
		weekly["claimed"] = true
		return 0
	gems += gain
	weekly["claimed"] = true
	weekly["claimed_gems"] = gems_n
	state_changed.emit()
	_autosave()
	return gain

# ================================================================= comeback
func claim_comeback() -> int:
	if pending_comeback_gems <= 0:
		return 0
	var n: int = pending_comeback_gems
	pending_comeback_gems = 0
	comeback["last_day"] = day_index()
	gems += n
	reward_granted.emit("Welcome back: +%d gems" % n)
	state_changed.emit()
	_autosave()
	return n

# ================================================================= prestige cosmetics
func _grant_prestige_cosmetics() -> void:
	var granted: PackedStringArray = []
	for c in CosmeticsData.prestige_unlocks():
		if c.has("ascensions") and ascensions < int(c.ascensions):
			continue
		if c.has("transcends") and int(v4.get("transcends", 0)) < int(c.transcends):
			continue
		var cid: String = str(c.id)
		if cosmetics.owned.has(cid):
			continue
		cosmetics.owned.append(cid)
		granted.append(str(c.name))
	if not granted.is_empty():
		toast.emit("Cosmetic unlocked: %s" % ", ".join(granted))

# ================================================================= combat snapshot (mid-boss / dungeon persistence)
func _combat_snap_dict() -> Dictionary:
	if trial_kind != "":
		return {}   # Trials pay per floor/boss as they go; a reload simply ends the run
	if not in_boss and not dungeon_active:
		return {}
	if enemy_hp <= 0.0 or _respawn_t > 0.0:
		return {}
	return {
		"kind": "dungeon" if dungeon_active else "boss",
		"stage": stage,
		"dungeon_room": dungeon_room if dungeon_active else 0,
		"depth": dungeon_depth if dungeon_active else 1,
		"enemy_hp": enemy_hp,
		"enemy_max_hp": enemy_max_hp,
		"player_hp": player_hp,
		"enraged": enraged,
		"enemy_timer": _enemy_timer,
		"skill_cds": skill_cds.duplicate(),
		"buff_gold_t": buff_gold_t,
		"buff_gold_mult": buff_gold_mult,
		"buff_dps_t": buff_dps_t,
		"buff_dps_mult": buff_dps_mult,
	}

func _restore_combat_snap(snap: Dictionary) -> bool:
	if snap.is_empty():
		return false
	var kind: String = str(snap.get("kind", ""))
	if kind == "boss":
		if farming or dungeon_active or not Balance.is_boss(stage) or int(snap.get("stage", -1)) != stage:
			return false
		in_boss = true
	elif kind == "dungeon":
		if not dungeon_active or int(snap.get("dungeon_room", -1)) != dungeon_room:
			return false
	else:
		return false
	enemy_max_hp = _fnum(snap.get("enemy_max_hp"), 1.0, 1.0e300, enemy_max_hp)
	enemy_hp = _fnum(snap.get("enemy_hp"), 0.0, enemy_max_hp, enemy_max_hp)
	if enemy_hp <= 0.0:
		return false
	player_hp = _fnum(snap.get("player_hp"), 1.0, PLAYER_MAX_HP, PLAYER_MAX_HP)
	enraged = bool(snap.get("enraged", false)) if typeof(snap.get("enraged")) == TYPE_BOOL else false
	_enemy_timer = _fnum(snap.get("enemy_timer"), 0.0, 10.0, 0.0)
	var cds: Variant = snap.get("skill_cds", {})
	if cds is Dictionary:
		skill_cds = {}
		for sid in cds.keys():
			if not SkillsData.get_skill(str(sid)).is_empty():
				skill_cds[str(sid)] = _fnum(cds[sid], 0.0, 600.0, 0.0)
	buff_gold_t = _fnum(snap.get("buff_gold_t"), 0.0, 120.0, 0.0)
	buff_gold_mult = _fnum(snap.get("buff_gold_mult"), 1.0, 10.0, 1.0)
	buff_dps_t = _fnum(snap.get("buff_dps_t"), 0.0, 120.0, 0.0)
	buff_dps_mult = _fnum(snap.get("buff_dps_mult"), 1.0, 10.0, 1.0)
	if buff_dps_t > 0.0:
		_dps_cache = -1.0
	_combat_dirty = false
	return true

func boss_hit_telegraph() -> float:
	return _boss_hit_telegraph

# ================================================================= persistence
func to_dict() -> Dictionary:
	_touch_time()
	return {
		"save_version": SAVE_SCHEMA,
		"app_version": ProjectSettings.get_setting("application/config/version", "3.0.0"),
		"gold": gold, "gems": gems, "tickets": tickets, "essence": essence,
		"marks": marks, "ascensions": ascensions,
		"stage": stage, "wave": wave, "run_best": run_best, "best_stage": best_stage, "farming": farming,
		"hero_levels": hero_levels.duplicate(),
		"skill_points": skill_points, "skill_levels": skill_levels.duplicate(),
		"equipped": equipped.duplicate(true), "inventory": inventory.duplicate(true),
		"summons_since_epic": summons_since_epic,
		"stats": stats.duplicate(), "achievements": achievements.duplicate(),
		"missions": missions.duplicate(true), "daily": daily.duplicate(),
		"dungeon_state": dungeon_state.duplicate(), "ads_state": ads_state.duplicate(),
		"boost_seconds": boost_seconds,
		"entitlements": entitlements.duplicate(), "processed_tokens": processed_tokens.duplicate(),
		"cosmetics": cosmetics.duplicate(true), "features": features.duplicate(), "ftue_step": ftue_step,
		"created_unix": created_unix, "last_active_unix": last_active_unix, "max_seen_unix": max_seen_unix,
		"play_seconds": play_seconds,
		"pending_offline": {"seconds": float(pending_offline.get("seconds", 0.0)), "gold": float(pending_offline.get("gold", 0.0))} if not pending_offline.is_empty() else {},
		"weekly": weekly.duplicate(true),
		"comeback": {"last_day": int(comeback.get("last_day", -1))},
		"pending_comeback_gems": pending_comeback_gems,
		"mark_path": mark_path.duplicate(),
		"mastery": mastery.duplicate(true),
		"lore_owned": lore_owned.duplicate(),
		"synergies_found": synergies_found.duplicate(),
		"daily_mod": daily_mod.duplicate(true),
		"title_id": title_id,
		"pending_unlocks": pending_unlocks.duplicate(),
		"combat_snap": _combat_snap_dict(),
		"v4": v4.duplicate(true),
	}

static func _fnum(v: Variant, lo: float, hi: float, fallback: float) -> float:
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		return fallback
	var f: float = float(v)
	if is_nan(f) or is_inf(f):
		return fallback
	return clampf(f, lo, hi)

static func _inum(v: Variant, lo: int, hi: int, fallback: int) -> int:
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		return fallback
	var f: float = float(v)
	if is_nan(f) or is_inf(f):
		return fallback
	return clampi(int(f), lo, hi)

func from_dict(d: Dictionary) -> void:
	## Load a v4 save with validation and clamping of every field.
	reset_all(false)
	const BIG := 1.0e300
	gold = _fnum(d.get("gold"), 0.0, BIG, 0.0)
	gems = _inum(d.get("gems"), 0, 100000000, 50)
	tickets = _inum(d.get("tickets"), 0, 100000, 1)
	essence = _inum(d.get("essence"), 0, 1000000000, 0)
	marks = floor(_fnum(d.get("marks"), 0.0, BIG, 0.0))
	ascensions = _inum(d.get("ascensions"), 0, 1000000, 0)
	best_stage = _inum(d.get("best_stage"), 1, 10000000, 1)
	run_best = _inum(d.get("run_best"), 1, best_stage, 1)
	stage = _inum(d.get("stage"), 1, run_best, 1)
	wave = _inum(d.get("wave"), 0, Balance.kills_per_stage() - 1, 0)
	farming = bool(d.get("farming", false)) if typeof(d.get("farming")) == TYPE_BOOL else false
	var hl: Variant = d.get("hero_levels", [])
	if hl is Array:
		for i in mini(hl.size(), hero_levels.size()):
			hero_levels[i] = _inum(hl[i], 0, 100000, 0)
	hero_levels[0] = maxi(1, int(hero_levels[0]))
	skill_points = _inum(d.get("skill_points"), 0, 100000, 1)
	var sl: Variant = d.get("skill_levels", {})
	skill_levels = {}
	if sl is Dictionary:
		for sid in sl.keys():
			var sd: Dictionary = SkillsData.get_skill(str(sid))
			if not sd.is_empty():
				skill_levels[str(sid)] = _inum(sl[sid], 0, int(sd.max_level), 0)
	if skill_level("power_strike") <= 0:
		skill_levels["power_strike"] = 1
	var eq: Variant = d.get("equipped", {})
	if eq is Dictionary:
		for s in GearData.SLOTS:
			var it: Dictionary = GearData.sanitize(eq.get(s))
			equipped[s] = null if it.is_empty() or str(it.slot) != s else it
	var inv: Variant = d.get("inventory", [])
	if inv is Array:
		for v in inv:
			var it2: Dictionary = GearData.sanitize(v)
			if not it2.is_empty() and inventory.size() < INVENTORY_CAP:
				inventory.append(it2)
	summons_since_epic = _inum(d.get("summons_since_epic"), 0, SUMMON_PITY, 0)
	var st: Variant = d.get("stats", {})
	if st is Dictionary:
		for k in stats.keys():
			if st.has(k):
				stats[k] = _fnum(st[k], 0.0, BIG, 0.0) if k == "lifetime_gold" else _inum(st[k], -1, 2000000000, int(stats[k]))
	var ach: Variant = d.get("achievements", {})
	if ach is Dictionary:
		for l in AchievementsData.LINES:
			if ach.has(l.id):
				achievements[l.id] = _inum(ach[l.id], 0, l.tiers.size(), 0)
	var ms: Variant = d.get("missions", {})
	if ms is Dictionary and ms.get("ids") is Array and ms.get("progress") is Array and ms.get("claimed") is Array \
			and ms.ids.size() == 3 and ms.progress.size() == 3 and ms.claimed.size() == 3:
		var ok: bool = true
		for mid in ms.ids:
			if MissionsData.get_def(str(mid)).is_empty():
				ok = false
		if ok:
			missions = {"day": _inum(ms.get("day"), -1, 10000000, -1), "ids": ms.ids.duplicate(),
				"progress": [], "claimed": [], "bonus": bool(ms.get("bonus", false))}
			for i in 3:
				var def: Dictionary = MissionsData.get_def(str(ms.ids[i]))
				missions.progress.append(_inum(ms.progress[i], 0, int(def.target), 0))
				missions.claimed.append(bool(ms.claimed[i]) if typeof(ms.claimed[i]) == TYPE_BOOL else false)
	var dl: Variant = d.get("daily", {})
	if dl is Dictionary:
		daily = {"last_day": _inum(dl.get("last_day"), -1, 10000000, -1), "claims": _inum(dl.get("claims"), 0, 10000000, 0)}
	var dst: Variant = d.get("dungeon_state", {})
	if dst is Dictionary:
		dungeon_state = {"day": _inum(dst.get("day"), -1, 10000000, -1), "runs_used": _inum(dst.get("runs_used"), 0, 100, 0)}
	var ad: Variant = d.get("ads_state", {})
	if ad is Dictionary:
		ads_state = {"day": _inum(ad.get("day"), -1, 10000000, -1), "boost": _inum(ad.get("boost"), 0, 100, 0), "gems": _inum(ad.get("gems"), 0, 100, 0)}
	boost_seconds = _fnum(d.get("boost_seconds"), 0.0, Balance.num("ads", "boost_max_minutes", 120) * 60.0, 0.0)
	var ent: Variant = d.get("entitlements", {})
	if ent is Dictionary:
		for k in ent.keys():
			if typeof(ent[k]) == TYPE_BOOL and (k == "supporter" or MonetizationConfig.PRODUCTS.has(k)):
				entitlements[str(k)] = ent[k]
	var tok: Variant = d.get("processed_tokens", [])
	if tok is Array:
		for t in tok:
			if typeof(t) == TYPE_STRING and processed_tokens.size() < 200:
				processed_tokens.append(t)
	var cs: Variant = d.get("cosmetics", {})
	if cs is Dictionary:
		# Every kind keeps its free default (older saves had no skin / tap / theme, and
		# some older saves dropped title_default from the owned list).
		var owned: Array = []
		for kind in CosmeticsData.KINDS:
			owned.append(CosmeticsData.default_for(kind))
		if cs.get("owned") is Array:
			for c in cs.owned:
				if typeof(c) == TYPE_STRING and not CosmeticsData.get_item(str(c)).is_empty() and not owned.has(str(c)):
					owned.append(str(c))
		cosmetics = {"owned": owned}
		for kind in CosmeticsData.KINDS:
			cosmetics[kind] = CosmeticsData.default_for(kind)
			var sel: String = str(cs.get(kind, ""))
			if owned.has(sel) and str(CosmeticsData.get_item(sel).get("kind", "")) == kind:
				cosmetics[kind] = sel
	var ft: Variant = d.get("features", {})
	if ft is Dictionary:
		for f in FEATURES:
			if typeof(ft.get(f)) == TYPE_BOOL:
				features[f] = ft[f]
	ftue_step = _inum(d.get("ftue_step"), 0, FTUE_DONE, 0)
	created_unix = _inum(d.get("created_unix"), 0, 4102444800, now_unix())
	last_active_unix = _inum(d.get("last_active_unix"), 0, 4102444800, now_unix())
	max_seen_unix = maxi(_inum(d.get("max_seen_unix"), 0, 4102444800, 0), last_active_unix)
	play_seconds = _fnum(d.get("play_seconds"), 0.0, 1.0e10, 0.0)
	var po: Variant = d.get("pending_offline", {})
	if po is Dictionary and not po.is_empty():
		var pg: float = _fnum(po.get("gold"), 0.0, BIG, 0.0)
		if pg > 0.0:
			pending_offline = {"seconds": _fnum(po.get("seconds"), 0.0, Balance.offline_cap_seconds(), 0.0), "gold": pg}
	var wk: Variant = d.get("weekly", {})
	if wk is Dictionary:
		weekly = {}
		for k in wk.keys():
			if str(k).begins_with("pb_") or str(k) in ["week", "id", "progress", "claimed", "claimed_gems"]:
				if str(k) == "id":
					weekly[str(k)] = str(wk[k])
				elif str(k) == "claimed":
					weekly[str(k)] = bool(wk[k]) if typeof(wk[k]) == TYPE_BOOL else false
				else:
					weekly[str(k)] = _inum(wk[k], -1 if str(k) == "week" else 0, 2000000000, 0)
	var cb: Variant = d.get("comeback", {})
	if cb is Dictionary:
		comeback = {"last_day": _inum(cb.get("last_day"), -1, 10000000, -1)}
	pending_comeback_gems = _inum(d.get("pending_comeback_gems"), 0, 500, 0)
	var mp: Variant = d.get("mark_path", [])
	mark_path = []
	if mp is Array:
		for nid in mp:
			if typeof(nid) == TYPE_STRING and not RetentionData.mark_node(str(nid)).is_empty():
				mark_path.append(str(nid))
	var mst: Variant = d.get("mastery", {})
	if mst is Dictionary:
		mastery = {"active": str(mst.get("active", "")), "bests": {}, "cleared": []}
		if mst.get("bests") is Dictionary:
			for k in mst.bests.keys():
				mastery.bests[str(k)] = _inum(mst.bests[k], 0, 10000000, 0)
		if mst.get("cleared") is Array:
			for c in mst.cleared:
				if typeof(c) == TYPE_STRING:
					mastery.cleared.append(str(c))
	var lo: Variant = d.get("lore_owned", [])
	lore_owned = []
	if lo is Array:
		for x in lo:
			if typeof(x) == TYPE_STRING:
				lore_owned.append(str(x))
	var sf: Variant = d.get("synergies_found", [])
	synergies_found = []
	if sf is Array:
		for x in sf:
			if typeof(x) == TYPE_STRING:
				synergies_found.append(str(x))
	var dm: Variant = d.get("daily_mod", {})
	if dm is Dictionary:
		daily_mod = {"day": _inum(dm.get("day"), -1, 10000000, -1), "id": str(dm.get("id", "")), "active": bool(dm.get("active", false)) if typeof(dm.get("active")) == TYPE_BOOL else false}
	title_id = str(d.get("title_id", "title_default"))
	if not cosmetics.owned.has(title_id):
		title_id = "title_default"
	cosmetics.title = title_id
	var pu: Variant = d.get("pending_unlocks", [])
	pending_unlocks = []
	if pu is Array:
		for x in pu:
			if typeof(x) == TYPE_STRING:
				pending_unlocks.append(str(x))
	v4 = _sanitize_v4(d.get("v4", {}))
	_legion_cache = {}
	_cached_day = -99999
	_dps_cache = -1.0
	check_day()
	var snap: Variant = d.get("combat_snap", {})
	var want_dungeon: bool = snap is Dictionary and str(snap.get("kind", "")) == "dungeon"
	trial_kind = ""
	trial_floor = 0
	mode_rule = {}
	dungeon_depth = 1
	if want_dungeon:
		dungeon_active = true
		dungeon_room = _inum(snap.get("dungeon_room"), 1, DungeonsData.ROOM_COUNT, 1)
		dungeon_depth = _inum(snap.get("depth", 1), 1, mini(ModesData.MAX_DEPTH, int(v4.get("depth_best", 0)) + 1), 1)
		mode_rule = _depth_rule(dungeon_depth)
	_spawn_enemy()
	if snap is Dictionary and not snap.is_empty():
		if not _restore_combat_snap(snap):
			if want_dungeon:
				# Invalid dungeon snap: leave the dungeon rather than soft-lock mid-run.
				dungeon_active = false
				dungeon_room = 0
				_spawn_enemy()
	_grant_prestige_cosmetics()

func migrate_legacy(d: Dictionary) -> void:
	## 2.x (save_version 1-3) -> 3.0. Progress converts into an Ascension: the old stage
	## becomes best stage, Legend Marks are granted for it, and the run restarts at stage 1.
	reset_all(false)
	var old_stage: int = _inum(d.get("stage"), 1, 1000000, 1)
	var old_pmult: float = _fnum(d.get("prestige_mult"), 1.0, 1.0e6, 1.0)
	gems = _inum(d.get("gems"), 0, 100000000, 50)
	tickets = _inum(d.get("tickets"), 0, 100000, 1)
	essence = _inum(d.get("upgrade_mats"), 0, 1000000000, 0)
	best_stage = old_stage
	ascensions = _inum(d.get("prestige_count"), 0, 1000000, 0)
	marks = maxf(Balance.marks_for(old_stage), round((old_pmult - 1.0) * 10.0))
	var sp_spent: int = _inum(d.get("skill_points_spent"), 0, 100000, 0)
	skill_points = mini(200, _inum(d.get("skill_points"), 0, 100000, 0) + sp_spent) + Balance.skill_points_between(1, old_stage)
	skill_points = mini(skill_points, 400)
	var eq: Variant = d.get("equipped", {})
	if eq is Dictionary:
		for s in GearData.SLOTS:
			var it: Dictionary = GearData.sanitize(eq.get(s))
			if not it.is_empty():
				it.level = 1
				equipped[s] = it
	var inv: Variant = d.get("inventory", [])
	if inv is Array:
		for v in inv:
			var it2: Dictionary = GearData.sanitize(v)
			if not it2.is_empty() and inventory.size() < INVENTORY_CAP:
				it2.level = 1
				inventory.append(it2)
	stats.taps = _inum(d.get("tap_count"), 0, 2000000000, 0)
	stats.kills = _inum(d.get("lifetime_stages"), 0, 2000000000, 0)
	stats.summons = _inum(d.get("summon_count"), 0, 2000000000, 0)
	stats.lifetime_gold = _fnum(d.get("lifetime_coins"), 0.0, 1.0e300, 0.0)
	stats.ascensions = ascensions
	stats.dungeons_cleared = _inum(d.get("dungeon_cleared_total"), 0, 1000000, 0)
	stats.items_salvaged = _inum(d.get("salvaged_count"), 0, 1000000, 0)
	for eqi in equipped.values():
		if eqi is Dictionary:
			stats.rarest_found = maxi(int(stats.rarest_found), GearData.rarity_index(str(eqi.rarity)))
	for ii in inventory:
		stats.rarest_found = maxi(int(stats.rarest_found), GearData.rarity_index(str(ii.rarity)))
	if bool(d.get("remove_ads", false)):
		# 2.x had no real store; nothing was ever sold, so there is nothing to carry over.
		pass
	ftue_step = FTUE_DONE if old_stage >= 10 else 0
	_cached_day = -99999
	check_day()
	check_unlocks()
	for f in FEATURES:
		if best_stage >= 5 and f == "heroes":
			features[f] = true
	var last: int = _inum(d.get("last_save_unix"), 0, 4102444800, 0)
	if last > 0:
		last_active_unix = last
		max_seen_unix = maxi(last, now_unix())
	var st: Node = get_node_or_null("/root/Settings")
	if st != null:
		st.migrate_from_legacy(d)
	if old_stage > 1 or gems != 50:
		migration_notice = "Welcome to Realm Idle Legends 3.0!\nYour legend carries on: stage %d became your best stage and earned %s Legend Marks (+%s DPS). Gems, tickets and gear were kept, and all Skill Points were refunded." % [old_stage, format_num(marks), format_num(marks * Balance.mark_bonus() * 100.0) + "%"]
	_grant_prestige_cosmetics()
	_spawn_enemy()

func _autosave() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.request_save()

func _analytics(key: String) -> void:
	var an: Node = get_node_or_null("/root/Analytics")
	if an != null:
		an.count(key)
