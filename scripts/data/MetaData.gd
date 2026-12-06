extends RefCounted
## Meta: Transcendence (the second prestige tier), relics and weekly quests.
## Everything is earned in play; nothing here can be bought.

# ---------------------------------------------------------------- Transcendence
## After TRANSCEND_ASCENSIONS ascensions (since the last Transcendence) and a best stage of
## TRANSCEND_STAGE, you may Transcend: an Ascension that also gives up TRANSCEND_GIVE of your Marks
## (the Mark Path you bought stays). The Marks you give up become Sigils (1 at 100K, +1 per x100). Sigils are permanent: each adds +20% Marks from every Ascension and +3% hero DPS, so the
## halved Marks come back within about one Ascension and every later run is stronger.
const TRANSCEND_ASCENSIONS := 10
const TRANSCEND_STAGE := 1000
const TRANSCEND_GIVE := 0.5
const SIGIL_MARKS := 0.2
const SIGIL_DPS := 0.03

static func sigils_for(marks: float) -> int:
	if marks < 1.0e5:
		return 0
	return maxi(0, floori((log(marks) / log(10.0) - 5.0) / 2.0) + 1)

# ---------------------------------------------------------------- relics
## 20 relics. Found on Tower floors 10, 20, 30... (first clears), Boss Rush full clears and depth 3+
## dungeon clears (25%). A duplicate raises the relic a level (max 5). fx are per level.
const RELIC_MAX := 5
const RELIC_TOWER_EVERY := 10
const RELIC_DEPTH_CHANCE := 0.25
const RELICS := [
	{"id": "ember_heart", "name": "Ember Heart", "fx": {"dps": 0.03}, "lore": "Still warm. It always will be."},
	{"id": "wolf_tooth", "name": "Grimfang's Milk Tooth", "fx": {"tap": 0.04}, "lore": "He was small once."},
	{"id": "mire_pearl", "name": "Mire Pearl", "fx": {"gold": 0.04}, "lore": "The bog gives back what it is given. Eventually."},
	{"id": "lantern_wick", "name": "Endless Wick", "fx": {"offline": 0.05}, "lore": "Burns while you sleep."},
	{"id": "rime_shard", "name": "Rime Shard", "fx": {"btime": 0.02}, "lore": "Time moves slower near it."},
	{"id": "seraph_quill", "name": "Seraph Quill", "fx": {"crit": 0.004}, "lore": "Writes only true things."},
	{"id": "crown_shard", "name": "Shard of a Crown", "fx": {"boss": 0.04}, "lore": "Kings break. Crowns break slower."},
	{"id": "hunters_mark", "name": "Hunter's Mark", "fx": {"elite": 0.05}, "lore": "Chalk on a tree, older than the tree."},
	{"id": "grave_salt", "name": "Grave Salt", "fx": {"exec": 0.04}, "lore": "Keeps the dead where they fell."},
	{"id": "ward_nail", "name": "Ward-Breaker Nail", "fx": {"ward": 0.05}, "lore": "Bent from a hundred shields."},
	{"id": "eye_of_mourne", "name": "Eye of Mourne", "fx": {"weak": 0.1}, "lore": "It sees the crack before you do."},
	{"id": "iron_vow", "name": "Iron Vow", "fx": {"tough": 0.01}, "lore": "Spoken once, kept forever."},
	{"id": "black_needle", "name": "Black Needle", "fx": {"pierce": 0.01}, "lore": "Finds the gap in any armor."},
	{"id": "hourglass_sand", "name": "Hourglass Sand", "fx": {"cdr": 0.01}, "lore": "A little runs back up when no one looks."},
	{"id": "soul_lantern", "name": "Soul Lantern", "fx": {"soul": 0.01}, "lore": "Something inside it waves."},
	{"id": "forge_coal", "name": "Forge Coal", "fx": {"ess": 0.04}, "lore": "Melts gear into its best self."},
	{"id": "abyss_coin", "name": "Abyss Coin", "fx": {"gold": 0.03, "dps": 0.01}, "lore": "Both sides are tails."},
	{"id": "storm_bell", "name": "Storm Bell", "fx": {"tap": 0.02, "crit": 0.002}, "lore": "Rings a moment before the lightning."},
	{"id": "moon_locket", "name": "Moon Locket", "fx": {"dps": 0.02, "boss": 0.02}, "lore": "A face inside, too worn to know."},
	{"id": "first_banner", "name": "The First Banner", "fx": {"dps": 0.02, "tap": 0.02}, "lore": "Carried by every hero who came before you."},
	{"id": "briar_rose", "name": "Compassionate Briar", "fx": {"dps": 0.04}, "lore": "Pricks only those who swing first."},
	{"id": "frostfire_lantern", "name": "Frostfire Lantern", "fx": {"tap": 0.05}, "lore": "A blue flame that leaves frost on the glass and warmth on the fingers."},
	{"id": "sunken_astrolabe", "name": "Drowned Astrolabe", "fx": {"gold": 0.05}, "lore": "Points toward whichever ship sank with the heaviest chest."},
	{"id": "auditor_scales", "name": "Scales of Aurelius", "fx": {"ess": 0.05}, "lore": "Tipped slightly in the player's favour since the third dynasty."},
	{"id": "crucible_tongs", "name": "Tongs of Vulcanis", "fx": {"pierce": 0.015}, "lore": "Can pick up a red-hot horseshoe or a stubborn recruit with equal ease."},
	{"id": "starwolf_fang", "name": "Fang of Celestia", "fx": {"crit": 0.005}, "lore": "Carved from a shooting star that landed in a snowbank."},
	{"id": "solar_sundial", "name": "Pocket Sundial", "fx": {"offline": 0.06}, "lore": "Tells the right time even inside a pocket at midnight."},
	{"id": "obsidian_prism", "name": "Rift-Glass Prism", "fx": {"boss": 0.05}, "lore": "Shows every boss's weak point as a tiny violet star."},
	{"id": "eclipse_chalice", "name": "Chalice of the Black Sun", "fx": {"soul": 0.02}, "lore": "Always full to the brim, yet nothing ever spills."},
	{"id": "crown_of_eternus", "name": "Diadem of the 700th Gate", "fx": {"dps": 0.03, "boss": 0.03}, "lore": "Forged for whoever walks all thirty-five realms and asks for a thirty-sixth."},
]

static func relic(id: String) -> Dictionary:
	for r in RELICS:
		if r.id == id:
			return r
	return {}

# ---------------------------------------------------------------- weekly quests
## 4 quests a week, drawn per week from the pool. Progress = the lifetime counter's growth since
## the week began (so nothing double counts). Each pays Essence and a Soulstone; all four pay a
## bonus of 2 Soulstones and a dungeon ticket.
const WEEKLY_COUNT := 4
const WEEKLY_ESSENCE := 60
const WEEKLY_SOULS := 1
const WEEKLY_BONUS_SOULS := 2
const WEEKLY_POOL := [
	{"id": "w_bosses", "text": "Defeat %d bosses", "stat": "bosses", "target": 40},
	{"id": "w_stages", "text": "Clear %d stages", "stat": "stages", "target": 250},
	{"id": "w_elites", "text": "Defeat %d elites", "stat": "elite_kills", "target": 60},
	{"id": "w_weak", "text": "Strike %d weak points", "stat": "weak_hits", "target": 80},
	{"id": "w_dungeons", "text": "Clear %d dungeons", "stat": "dungeons_cleared", "target": 4},
	{"id": "w_tower", "text": "Climb %d Tower floors", "stat": "tower_floors", "target": 5},
	{"id": "w_rush", "text": "Beat %d Boss Rush bosses", "stat": "rush_bosses", "target": 10},
	{"id": "w_exped", "text": "Finish %d expeditions", "stat": "exp_done", "target": 6},
	{"id": "w_skills", "text": "Use active skills %d times", "stat": "skills_used", "target": 120},
	{"id": "w_upgrades", "text": "Upgrade gear %d times", "stat": "gear_upgrades", "target": 15},
]

static func weekly_def(id: String) -> Dictionary:
	for q in WEEKLY_POOL:
		if q.id == id:
			return q
	return {}

static func weekly_for(week: int) -> Array:
	var avail: Array = []
	for q in WEEKLY_POOL:
		avail.append(str(q.id))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ril_weekly_q_%d" % week)
	var out: Array = []
	while out.size() < WEEKLY_COUNT and avail.size() > 0:
		var i: int = rng.randi() % avail.size()
		out.append(avail[i])
		avail.remove_at(i)
	return out

# ---------------------------------------------------------------- Astral Constellations (infinite Soulstone mastery)
const CONSTELLATIONS := [
	{"id": "ursa_ferox", "name": "The Iron Greatbear", "fx": {"dps": 0.05}, "base_cost": 4, "step_cost": 2, "desc": "+5% Hero DPS per rank"},
	{"id": "lyra_aurea", "name": "The Golden Lyre", "fx": {"gold": 0.05}, "base_cost": 4, "step_cost": 2, "desc": "+5% Gold per rank"},
	{"id": "sagitta_stellaris", "name": "The Star-Arrow", "fx": {"tap": 0.06}, "base_cost": 4, "step_cost": 2, "desc": "+6% Tap damage per rank"},
	{"id": "draco_abyssi", "name": "The Rift Wyrm", "fx": {"boss": 0.05}, "base_cost": 5, "step_cost": 2, "desc": "+5% Boss damage per rank"},
	{"id": "horologium", "name": "The Celestial Pendulum", "fx": {"offline": 0.06}, "base_cost": 4, "step_cost": 2, "desc": "+6% Offline gold per rank"},
	{"id": "corona_aeterna", "name": "The Sovereign Crown", "fx": {"ess": 0.05}, "base_cost": 5, "step_cost": 3, "desc": "+5% Essence gained per rank"},
]

static func constellation(id: String) -> Dictionary:
	for c in CONSTELLATIONS:
		if c.id == id:
			return c
	return {}
