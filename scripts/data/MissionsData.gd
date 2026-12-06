extends RefCounted
## Daily missions: 3 per local day, chosen deterministically from the day index so every
## player sees the same fair set. Missions never require spending gems, money or watching ads.

const POOL := [
	{"id": "kills", "text": "Defeat %d enemies", "stat": "kills", "target": 150, "feature": ""},
	{"id": "taps", "text": "Tap %d times", "stat": "taps", "target": 300, "feature": ""},
	{"id": "stages", "text": "Clear %d stages", "stat": "stages", "target": 20, "feature": ""},
	{"id": "hero_levels", "text": "Buy %d hero levels", "stat": "hero_levels", "target": 40, "feature": "heroes"},
	{"id": "bosses", "text": "Defeat %d bosses", "stat": "bosses", "target": 3, "feature": ""},
	{"id": "skills", "text": "Use active skills %d times", "stat": "skills_used", "target": 12, "feature": "skills"},
	{"id": "dungeon", "text": "Clear %d dungeon", "stat": "dungeons_cleared", "target": 1, "feature": "dungeon"},
	{"id": "salvage", "text": "Salvage %d items", "stat": "items_salvaged", "target": 2, "feature": "gear"},
	{"id": "upgrade", "text": "Upgrade gear %d times", "stat": "gear_upgrades", "target": 3, "feature": "gear"},
	# Missions for the Realm systems (unlocks at stage 10)
	{"id": "elites", "text": "Defeat %d elite foes", "stat": "elite_kills", "target": 8, "feature": "realm"},
	{"id": "tower", "text": "Climb %d Tower floor", "stat": "tower_floors", "target": 1, "feature": "realm"},
	{"id": "rush", "text": "Beat %d Boss Rush bosses", "stat": "rush_bosses", "target": 2, "feature": "rush"},
	{"id": "expedition", "text": "Finish %d expedition", "stat": "expeditions", "target": 1, "feature": "realm"},
]

const MISSION_GEMS := 15
const BONUS_GEMS := 40
const BONUS_TICKETS := 1
const BONUS_ESSENCE := 25

static func get_def(id: String) -> Dictionary:
	for m in POOL:
		if m.id == id:
			return m
	return {}

static func pick_for_day(day_index: int, unlocked: Array) -> Array:
	## Returns 3 mission ids for this day, filtered to unlocked features.
	var avail: Array = []
	for m in POOL:
		if str(m.feature) == "" or unlocked.has(str(m.feature)):
			avail.append(m.id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ril_missions_%d" % day_index)
	var out: Array = []
	while out.size() < 3 and avail.size() > 0:
		var i: int = rng.randi() % avail.size()
		out.append(avail[i])
		avail.remove_at(i)
	return out
