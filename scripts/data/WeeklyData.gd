extends RefCounted
## Weekly personal-best challenges. No leaderboards, no multiplayer.
## Week index = floor(day_index / 7). Challenge rotates by week % CHALLENGES.size().

const CHALLENGES := [
	{"id": "boss_slayer", "name": "Boss Slayer", "desc": "Defeat bosses this week.", "stat": "bosses", "unit": "bosses"},
	{"id": "stage_pusher", "name": "Stage Pusher", "desc": "Advance stages this week.", "stat": "stages", "unit": "stages"},
	{"id": "tap_master", "name": "Tap Master", "desc": "Land taps this week.", "stat": "taps", "unit": "taps"},
	{"id": "crit_hunter", "name": "Crit Hunter", "desc": "Land critical taps this week.", "stat": "crits", "unit": "crits"},
	{"id": "dungeon_runner", "name": "Dungeon Runner", "desc": "Clear Daily Dungeons this week.", "stat": "dungeons_cleared", "unit": "clears"},
	{"id": "gold_rush_week", "name": "Coin Cascade", "desc": "Defeat enemies this week.", "stat": "kills", "unit": "kills"},
	{"id": "gear_smith", "name": "Gear Smith", "desc": "Upgrade gear this week.", "stat": "gear_upgrades", "unit": "upgrades"},
]

static func week_index(day_index: int) -> int:
	return floori(float(day_index) / 7.0)

static func challenge_for_week(week: int) -> Dictionary:
	if CHALLENGES.is_empty():
		return {}
	return CHALLENGES[posmod(week, CHALLENGES.size())]

static func challenge_for_day(day_index: int) -> Dictionary:
	return challenge_for_week(week_index(day_index))
