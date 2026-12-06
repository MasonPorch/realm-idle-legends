extends RefCounted
## 7-day login calendar. Missing a day never resets progress; each claim moves to the next
## reward. A claim needs a local day index greater than the last claimed one, so rolling
## the device clock back can never grant a second claim.

const CALENDAR := [
	{"gems": 20, "tickets": 0, "essence": 0},
	{"gems": 0, "tickets": 1, "essence": 0},
	{"gems": 30, "tickets": 0, "essence": 0},
	{"gems": 0, "tickets": 0, "essence": 30},
	{"gems": 40, "tickets": 0, "essence": 0},
	{"gems": 0, "tickets": 2, "essence": 0},
	{"gems": 100, "tickets": 0, "essence": 20},
]

static func reward_for(claim_number: int) -> Dictionary:
	return CALENDAR[posmod(claim_number, CALENDAR.size())]

## Weekly Realm Blessing: a small, always-on bonus that rotates by calendar week.
const BLESSINGS := [
	{"id": "gold", "name": "Blessing of Plenty", "desc": "+25% gold from kills", "gold": 1.25},
	{"id": "offline", "name": "Blessing of Rest", "desc": "+50% offline gold", "offline": 1.5},
	{"id": "boss", "name": "Blessing of Valor", "desc": "+50% boss gold", "boss_gold": 1.5},
	{"id": "essence", "name": "Blessing of the Forge", "desc": "+50% Essence from salvage and dungeons", "essence": 1.5},
]

static func blessing_for_day(day_index: int) -> Dictionary:
	# Day 0 of the Unix epoch was a Thursday; +3 aligns weeks to start on Monday.
	var week: int = floori(float(day_index + 3) / 7.0)
	return BLESSINGS[posmod(week, BLESSINGS.size())]
