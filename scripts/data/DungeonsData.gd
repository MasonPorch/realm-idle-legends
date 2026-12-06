extends RefCounted
## Daily dungeon: 8 rooms (room 8 is the guardian). One free run per local day, extra runs
## cost a Ticket. Rewards: Essence, gems and a guaranteed Rare-or-better item on a full clear.

const ROOM_COUNT := 8

const DUNGEONS := [
	{"id": "crypt", "name": "Shadow Crypt", "theme": "dungeon", "desc": "Restless skeletons guard old treasure."},
	{"id": "forge", "name": "Molten Forge", "theme": "volcano", "desc": "Burning skulls hoard forge Essence."},
	{"id": "spire", "name": "Storm Spire", "theme": "sky", "desc": "Fallen angels keep the storm-wracked tower."},
	{"id": "halls", "name": "Hexing Halls", "theme": "castle", "desc": "Exiled sorcerers hoard their stolen grimoires."},
	{"id": "vault", "name": "Rime Vault", "theme": "ice", "desc": "Frost wraiths drift through a frozen treasury."},
	{"id": "abyss", "name": "Abyss Gate", "theme": "void", "desc": "Demons stand guard where the floor gives out."},
]

static func dungeon_for_day(day_index: int) -> Dictionary:
	return DUNGEONS[posmod(day_index, DUNGEONS.size())]

static func room_hp_mult(room: int) -> float:
	var m: float = 1.0 + float(room - 1) * 0.18
	if room >= ROOM_COUNT:
		m *= 3.0
	return m
