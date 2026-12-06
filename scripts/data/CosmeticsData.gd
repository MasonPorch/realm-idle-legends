extends RefCounted
## Purely visual unlocks. No stats, ever.

const ITEMS := [
	{"id": "tint_default", "kind": "tint", "name": "Classic", "color": Color(1, 1, 1), "cost": 0},
	{"id": "tint_frost", "kind": "tint", "name": "Frostbound", "color": Color(0.70, 0.88, 1.25), "cost": 250},
	{"id": "tint_ember", "kind": "tint", "name": "Emberheart", "color": Color(1.30, 0.80, 0.60), "cost": 250},
	{"id": "tint_shadow", "kind": "tint", "name": "Shadowveil", "color": Color(0.75, 0.65, 1.05), "cost": 400},
	{"id": "tint_gold", "kind": "tint", "name": "Gilded (Supporter)", "color": Color(1.35, 1.15, 0.55), "cost": -1},
	{"id": "frame_default", "kind": "frame", "name": "Bronze Frame", "color": Color(0.86, 0.68, 0.28), "cost": 0},
	{"id": "frame_jade", "kind": "frame", "name": "Jade Frame", "color": Color(0.35, 0.85, 0.60), "cost": 300},
	{"id": "frame_crimson", "kind": "frame", "name": "Crimson Frame", "color": Color(0.90, 0.28, 0.32), "cost": 300},
	{"id": "frame_gilded", "kind": "frame", "name": "Gilded Frame (Supporter)", "color": Color(1.0, 0.86, 0.35), "cost": -1},
	{"id": "tint_ascendant", "kind": "tint", "name": "Ascendant Glow", "color": Color(1.15, 1.05, 1.35), "cost": -2, "ascensions": 1},
	{"id": "frame_ascendant", "kind": "frame", "name": "Ascendant Frame", "color": Color(0.75, 0.55, 1.0), "cost": -2, "ascensions": 1},
	{"id": "tint_veteran", "kind": "tint", "name": "Veteran Steel", "color": Color(0.85, 0.95, 1.15), "cost": -2, "ascensions": 5},
	{"id": "frame_veteran", "kind": "frame", "name": "Veteran Frame", "color": Color(0.55, 0.75, 0.95), "cost": -2, "ascensions": 5},
	{"id": "tint_mythwalker", "kind": "tint", "name": "Mythwalker", "color": Color(1.25, 0.95, 0.55), "cost": -2, "ascensions": 10},
	{"id": "frame_mythwalker", "kind": "frame", "name": "Mythwalker Frame", "color": Color(1.0, 0.78, 0.25), "cost": -2, "ascensions": 10},
	{"id": "tint_eternum", "kind": "tint", "name": "Eternum Rose", "color": Color(1.35, 0.70, 0.95), "cost": -2, "ascensions": 25},
	{"id": "frame_eternum", "kind": "frame", "name": "Eternum Frame", "color": Color(0.95, 0.35, 0.70), "cost": -2, "ascensions": 25},
	{"id": "title_default", "kind": "title", "name": "Adventurer", "color": Color(0.8, 0.8, 0.85), "cost": 0},
	{"id": "title_silent_blade", "kind": "title", "name": "Silent Blade", "color": Color(0.75, 0.85, 1.0), "cost": -3},
	{"id": "title_tidewalker", "kind": "title", "name": "Tidewalker", "color": Color(0.45, 0.75, 0.95), "cost": -3},
	{"id": "title_glass", "kind": "title", "name": "Glass Cannon", "color": Color(1.0, 0.55, 0.75), "cost": -3},
	{"id": "title_finger", "kind": "title", "name": "Finger of Fate", "color": Color(1.0, 0.85, 0.45), "cost": -3},
	{"id": "title_ascetic", "kind": "title", "name": "Ascetic", "color": Color(0.85, 0.85, 0.75), "cost": -3},
	{"id": "title_raider", "kind": "title", "name": "Raider", "color": Color(0.95, 0.55, 0.35), "cost": -3},
	{"id": "title_bulwark", "kind": "title", "name": "Bulwark", "color": Color(0.55, 0.75, 0.55), "cost": -3},
	{"id": "title_fortune", "kind": "title", "name": "Fortune's Friend", "color": Color(1.0, 0.82, 0.35), "cost": -3},
	{"id": "title_lattice", "kind": "title", "name": "Lattice Legend", "color": Color(0.85, 0.55, 1.0), "cost": -3},
	# Weekly event titles (cost -4: earned at 30 event points in that event's week)
	{"id": "title_blood_moon", "kind": "title", "name": "Blood Moon Survivor", "color": Color(0.95, 0.30, 0.30), "cost": -4},
	{"id": "title_frostfall", "kind": "title", "name": "Frostfall Warden", "color": Color(0.65, 0.85, 1.0), "cost": -4},
	{"id": "title_storm_vigil", "kind": "title", "name": "Stormcaller", "color": Color(0.75, 0.80, 1.0), "cost": -4},
	{"id": "title_hallow_night", "kind": "title", "name": "Hallowed", "color": Color(1.0, 0.75, 0.40), "cost": -4},
	{"id": "title_ashen_tithe", "kind": "title", "name": "Ashbound", "color": Color(0.80, 0.60, 0.50), "cost": -4},
	{"id": "title_echo_moon", "kind": "title", "name": "Echo of the Moon", "color": Color(0.80, 0.70, 1.0), "cost": -4},
	# Mode titles
	{"id": "title_tower_25", "kind": "title", "name": "Tower Climber", "color": Color(0.85, 0.80, 0.60), "cost": -4},
	{"id": "title_tower_100", "kind": "title", "name": "Spire Breaker", "color": Color(1.0, 0.85, 0.45), "cost": -4},
	{"id": "title_rush", "kind": "title", "name": "Rushbreaker", "color": Color(0.95, 0.45, 0.35), "cost": -4},
	{"id": "title_abyss", "kind": "title", "name": "Deep Delver", "color": Color(0.55, 0.65, 0.95), "cost": -4},
	# Achievement titles (cost -5: every tier of that achievement line)
	{"id": "title_ach_stage", "kind": "title", "name": "Realmwalker", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_recruit", "kind": "title", "name": "Captain of Many", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_hero_level", "kind": "title", "name": "Old Guard", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_kills", "kind": "title", "name": "Monster Bane", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_bosses", "kind": "title", "name": "Bossbreaker", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_taps", "kind": "title", "name": "Quickhand", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_ascend", "kind": "title", "name": "Ascendant", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_rarest", "kind": "title", "name": "Mythfinder", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_dungeons", "kind": "title", "name": "Delver", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_missions", "kind": "title", "name": "Dutiful", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_skills", "kind": "title", "name": "Spellslinger", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_forge", "kind": "title", "name": "Forgemaster", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_codex", "kind": "title", "name": "Loremaster", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_biomes", "kind": "title", "name": "Wayfarer", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_elites", "kind": "title", "name": "Elite Hunter", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_weak", "kind": "title", "name": "Pinpoint", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_wards", "kind": "title", "name": "Wardbreaker", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_interrupts", "kind": "title", "name": "Unbowed", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_promotions", "kind": "title", "name": "Legion Captain", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_souls", "kind": "title", "name": "Soulbinder", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_loot", "kind": "title", "name": "Trophy Keeper", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_reforge", "kind": "title", "name": "Reforger", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_tower", "kind": "title", "name": "Spire Walker", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_rush", "kind": "title", "name": "Rush Survivor", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_expeditions", "kind": "title", "name": "Pathfinder", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_depth", "kind": "title", "name": "Abyssal", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_combos", "kind": "title", "name": "Combo Artist", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_transcend", "kind": "title", "name": "Transcendent", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_relics", "kind": "title", "name": "Relic Keeper", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_ach_festival", "kind": "title", "name": "Festival Goer", "color": Color(0.95, 0.85, 0.55), "cost": -5},
	{"id": "title_transcendent", "kind": "title", "name": "the Transcended", "color": Color(0.85, 0.75, 1.0), "cost": -5},
	# Hero palette skins: recolour the hero's cloak and cloth (skin and hair keep their colours).
	# hue = hue rotation for the cloth band, sat / val = saturation / brightness multipliers.
	{"id": "skin_default", "kind": "skin", "name": "Nightshade (classic)", "color": Color(0.38, 0.16, 0.55), "cost": 0, "hue": 0.0, "sat": 1.0, "val": 1.0},
	{"id": "skin_crimson", "kind": "skin", "name": "Crimson Order", "color": Color(0.70, 0.12, 0.16), "cost": 300, "hue": 0.28, "sat": 1.0, "val": 1.05},
	{"id": "skin_verdant", "kind": "skin", "name": "Verdant Warden", "color": Color(0.22, 0.55, 0.25), "cost": 300, "hue": -0.39, "sat": 0.85, "val": 1.05},
	{"id": "skin_frost", "kind": "skin", "name": "Frost Sentinel", "color": Color(0.35, 0.65, 0.90), "cost": 350, "hue": -0.17, "sat": 0.8, "val": 1.25},
	{"id": "skin_gilded", "kind": "skin", "name": "Gilded Paladin", "color": Color(0.90, 0.70, 0.25), "cost": 450, "hue": 0.40, "sat": 0.9, "val": 1.35},
	{"id": "skin_bone", "kind": "skin", "name": "Bone Wraith", "color": Color(0.80, 0.78, 0.72), "cost": 400, "hue": 0.0, "sat": 0.12, "val": 1.45},
	{"id": "skin_abyssal", "kind": "skin", "name": "Abyssal", "color": Color(0.16, 0.10, 0.28), "cost": 350, "hue": -0.04, "sat": 1.1, "val": 0.6},
	{"id": "skin_ashen", "kind": "skin", "name": "Ashen Knight", "color": Color(0.45, 0.45, 0.48), "cost": -2, "ascensions": 15, "hue": 0.0, "sat": 0.0, "val": 1.1},
	{"id": "skin_starlit", "kind": "skin", "name": "Starlit (Transcended)", "color": Color(0.30, 0.80, 0.80), "cost": -6, "transcends": 1, "hue": -0.25, "sat": 0.9, "val": 1.3},
	# Tap effects: the burst on every tap. c1 -> c2 colour ramp, grav = pixels/s^2 (negative rises).
	{"id": "tap_default", "kind": "tap", "name": "Ember Sparks (classic)", "color": Color(1.0, 0.92, 0.6), "c2": Color(1.0, 0.55, 0.2), "cost": 0, "grav": 500.0, "vel": 240.0, "amount": 10},
	{"id": "tap_frost", "kind": "tap", "name": "Frost Motes", "color": Color(0.80, 0.92, 1.0), "c2": Color(0.40, 0.60, 1.0), "cost": 150, "grav": 120.0, "vel": 150.0, "amount": 12},
	{"id": "tap_blood", "kind": "tap", "name": "Blood Rain", "color": Color(0.95, 0.20, 0.22), "c2": Color(0.40, 0.02, 0.06), "cost": 150, "grav": 950.0, "vel": 260.0, "amount": 12},
	{"id": "tap_void", "kind": "tap", "name": "Void Wisps", "color": Color(0.78, 0.55, 1.0), "c2": Color(0.25, 0.10, 0.50), "cost": 200, "grav": -220.0, "vel": 140.0, "amount": 10},
	{"id": "tap_holy", "kind": "tap", "name": "Holy Light", "color": Color(1.0, 1.0, 0.88), "c2": Color(1.0, 0.80, 0.30), "cost": 200, "grav": -60.0, "vel": 200.0, "amount": 14},
	{"id": "tap_soul", "kind": "tap", "name": "Soulfire", "color": Color(0.45, 1.0, 0.72), "c2": Color(0.10, 0.50, 0.40), "cost": 250, "grav": -350.0, "vel": 160.0, "amount": 10},
	{"id": "tap_coin", "kind": "tap", "name": "Coin Burst", "color": Color(1.0, 0.86, 0.32), "c2": Color(0.80, 0.50, 0.10), "cost": 250, "grav": 750.0, "vel": 300.0, "amount": 9},
	{"id": "tap_relic", "kind": "tap", "name": "Relic Glimmer", "color": Color(0.90, 0.75, 1.0), "c2": Color(1.0, 0.85, 0.45), "cost": -2, "ascensions": 20, "grav": -120.0, "vel": 180.0, "amount": 12},
	# Backdrop themes: a colour grade over every biome backdrop. mod = layer colour, sky = sky
	# colour mixed in by amt.
	{"id": "theme_default", "kind": "theme", "name": "Biome Colors (classic)", "color": Color(0.55, 0.50, 0.45), "cost": 0, "mod": Color(1, 1, 1), "sky": Color(0, 0, 0), "amt": 0.0},
	{"id": "theme_moonlit", "kind": "theme", "name": "Moonlit", "color": Color(0.45, 0.55, 0.85), "cost": 300, "mod": Color(0.72, 0.80, 1.05), "sky": Color(0.07, 0.09, 0.22), "amt": 0.55},
	{"id": "theme_blood", "kind": "theme", "name": "Blood Moon", "color": Color(0.75, 0.20, 0.22), "cost": 350, "mod": Color(1.05, 0.66, 0.64), "sky": Color(0.26, 0.04, 0.06), "amt": 0.6},
	{"id": "theme_dusk", "kind": "theme", "name": "Ember Dusk", "color": Color(0.90, 0.55, 0.30), "cost": 300, "mod": Color(1.10, 0.86, 0.66), "sky": Color(0.30, 0.13, 0.06), "amt": 0.5},
	{"id": "theme_spectral", "kind": "theme", "name": "Spectral", "color": Color(0.30, 0.75, 0.65), "cost": 350, "mod": Color(0.70, 1.0, 0.90), "sky": Color(0.04, 0.17, 0.15), "amt": 0.55},
	{"id": "theme_ashen", "kind": "theme", "name": "Ashfall", "color": Color(0.55, 0.55, 0.58), "cost": 300, "mod": Color(0.82, 0.80, 0.80), "sky": Color(0.14, 0.13, 0.14), "amt": 0.65},
	{"id": "theme_aurora", "kind": "theme", "name": "Aurora (Transcended)", "color": Color(0.30, 0.85, 0.85), "cost": -6, "transcends": 2, "mod": Color(0.78, 1.0, 1.08), "sky": Color(0.04, 0.20, 0.24), "amt": 0.6},
]


static func get_item(id: String) -> Dictionary:
	for c in ITEMS:
		if c.id == id:
			return c
	return {}

static func prestige_unlocks() -> Array:
	var out: Array = []
	for c in ITEMS:
		if int(c.get("ascensions", 0)) > 0 or int(c.get("transcends", 0)) > 0:
			out.append(c)
	return out

## Every kind the player picks one of, with its free default.
const KINDS := ["tint", "frame", "title", "skin", "tap", "theme"]
static func default_for(kind: String) -> String:
	return "%s_default" % kind

static func kind_label(kind: String) -> String:
	return {"tint": "Hero color", "frame": "Arena frame", "title": "Title", "skin": "Hero palette", "tap": "Tap effect", "theme": "Backdrop theme"}.get(kind, "Cosmetic")

static func of_kind(kind: String) -> Array:
	var out: Array = []
	for c in ITEMS:
		if c.kind == kind:
			out.append(c)
	return out
