extends RefCounted
## Data-driven retention content. JSON under res://resources/retention/.
## Systems consume this; new challenges/lore/modifiers can ship without rewriting code.

const DIR := "res://resources/retention/"

static var _cache: Dictionary = {}

static func _load_json(name: String) -> Dictionary:
	if _cache.has(name):
		return _cache[name]
	var path: String = DIR + name + ".json"
	var out: Dictionary = {}
	if FileAccess.file_exists(path):
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				out = parsed
	_cache[name] = out
	return out

static func mark_nodes() -> Array:
	return _load_json("mark_path").get("nodes", [])

static func mark_node(id: String) -> Dictionary:
	for n in mark_nodes():
		if str(n.get("id", "")) == id:
			return n
	return {}

static func mastery_challenges() -> Array:
	return _load_json("mastery").get("challenges", [])

static func mastery_challenge(id: String) -> Dictionary:
	for c in mastery_challenges():
		if str(c.get("id", "")) == id:
			return c
	return {}

static func lore_scraps() -> Array:
	return _load_json("lore").get("scraps", [])

static func lore_scrap(id: String) -> Dictionary:
	for s in lore_scraps():
		if str(s.get("id", "")) == id:
			return s
	return {}

static func rare_events() -> Array:
	return _load_json("events").get("events", [])

static func daily_modifiers() -> Array:
	return _load_json("daily_modifiers").get("modifiers", [])

static func daily_modifier_for_day(day_index: int) -> Dictionary:
	var mods: Array = daily_modifiers()
	if mods.is_empty():
		return {}
	return mods[posmod(day_index, mods.size())]

static func synergies() -> Array:
	return _load_json("synergies").get("synergies", [])

static func synergy(id: String) -> Dictionary:
	for s in synergies():
		if str(s.get("id", "")) == id:
			return s
	return {}

## Title cosmetics granted by mastery / synergies (purely visual; cost -3 = retention grant).
const TITLE_ITEMS := [
	{"id": "title_silent_blade", "kind": "title", "name": "Silent Blade", "color": Color(0.75, 0.85, 1.0), "cost": -3},
	{"id": "title_tidewalker", "kind": "title", "name": "Tidewalker", "color": Color(0.45, 0.75, 0.95), "cost": -3},
	{"id": "title_glass", "kind": "title", "name": "Glass Cannon", "color": Color(1.0, 0.55, 0.75), "cost": -3},
	{"id": "title_finger", "kind": "title", "name": "Finger of Fate", "color": Color(1.0, 0.85, 0.45), "cost": -3},
	{"id": "title_ascetic", "kind": "title", "name": "Ascetic", "color": Color(0.85, 0.85, 0.75), "cost": -3},
	{"id": "title_raider", "kind": "title", "name": "Raider", "color": Color(0.95, 0.55, 0.35), "cost": -3},
	{"id": "title_bulwark", "kind": "title", "name": "Bulwark", "color": Color(0.55, 0.75, 0.55), "cost": -3},
	{"id": "title_fortune", "kind": "title", "name": "Fortune's Friend", "color": Color(1.0, 0.82, 0.35), "cost": -3},
	{"id": "title_lattice", "kind": "title", "name": "Lattice Legend", "color": Color(0.85, 0.55, 1.0), "cost": -3},
	{"id": "title_default", "kind": "title", "name": "Adventurer", "color": Color(0.8, 0.8, 0.85), "cost": 0},
]
