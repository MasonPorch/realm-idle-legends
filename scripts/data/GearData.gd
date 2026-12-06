extends RefCounted
## Gear: every slot has one clear main stat (percent based, so gear stays relevant
## at any stage). Rare+ items roll one bonus stat. Upgrades cost Essence.
## Parameters come from resources/balance.json ("gear").

const Balance = preload("res://scripts/data/Balance.gd")

const SLOTS := ["weapon", "armor", "helmet", "boots", "ring", "amulet", "gloves", "cloak"]
const RARITY_ORDER := ["common", "uncommon", "rare", "epic", "legendary", "mythic"]
const RARITY_COLORS := {
	"common": Color(0.72, 0.72, 0.72), "uncommon": Color(0.35, 0.85, 0.45), "rare": Color(0.35, 0.60, 1.0),
	"epic": Color(0.72, 0.38, 0.98), "legendary": Color(1.0, 0.72, 0.18), "mythic": Color(1.0, 0.30, 0.55),
}
const STAT_LABELS := {
	"dps_pct": "Hero DPS", "toughness": "Toughness", "tap_pct": "Tap damage", "crit_chance": "Crit chance",
	"gold_pct": "Gold", "offline_pct": "Offline gold",
}
const BONUS_KEYS := ["dps_pct", "gold_pct", "offline_pct", "tap_pct"]
const BONUS_BASE := {"dps_pct": 0.04, "gold_pct": 0.04, "offline_pct": 0.06, "tap_pct": 0.05}
const SLOT_LABELS := {"weapon": "Weapon", "armor": "Armor", "helmet": "Helmet", "boots": "Boots", "ring": "Ring", "amulet": "Amulet", "gloves": "Gloves", "cloak": "Cloak"}

const GEAR_NAMES := {
	"weapon": [
		"Rusty Blade", "Spear of the Steel", "Ironborn Pike", "Hunter-forged Reaver",
		"Rune Scythe", "Katana of the Frost", "Stormborn Saber", "Shadow-forged Edge",
		"Dragon Sword", "Dagger of the Void", "Solarborn Glaive", "Thunder-forged Greatsword",
		"Realm Waraxe", "Bow of the Astral", "Bloodborn Cleaver", "Chrono-forged Axe",
		"Celestial Fang", "Maul of the Abyss", "Worldborn Rapier", "Mythic-forged Lance",
		"Ember Blade", "Spear of the Moonlit", "Boneborn Pike", "Prism-forged Reaver",
		"Jade Scythe", "Katana of the Crystal", "Thornborn Saber", "Phoenix-forged Edge",
		"Starfall Sword", "Dagger of the Neon", "Coralborn Glaive", "Obsidian-forged Greatsword",
		"Gilded Waraxe", "Bow of the Hollow", "Scarletborn Cleaver", "Azure-forged Axe",
		"Copper Fang", "Maul of the Silver", "Goldenborn Rapier", "Ancient-forged Lance",
		"Feral Blade", "Spear of the Silent", "Rivenborn Pike", "Umbral-forged Reaver",
		"Radiant Scythe", "Katana of the Cursed", "Blessedborn Saber", "Living-forged Edge",
		"Broken Sword", "Dagger of the Endless", "Primeborn Glaive", "Omega-forged Greatsword",
		"Alpha Waraxe", "Bow of the Nova", "Echoborn Cleaver", "Null-forged Axe",
		"True Fang", "Maul of the Rusty", "Steelborn Rapier", "Iron-forged Lance",
		"Hunter Blade", "Spear of the Rune", "Frostborn Pike", "Storm-forged Reaver",
		"Shadow Scythe", "Katana of the Dragon", "Voidborn Saber", "Solar-forged Edge",
		"Thunder Sword", "Dagger of the Realm", "Astralborn Glaive", "Blood-forged Greatsword",
		"Chrono Waraxe", "Bow of the Celestial", "Abyssborn Cleaver", "World-forged Axe",
		"Mythic Fang", "Maul of the Ember", "Moonlitborn Rapier", "Bone-forged Lance",
		"Prism Blade", "Spear of the Jade", "Crystalborn Pike", "Thorn-forged Reaver",
		"Phoenix Scythe", "Katana of the Starfall", "Neonborn Saber", "Coral-forged Edge",
		"Obsidian Sword", "Dagger of the Gilded", "Hollowborn Glaive", "Scarlet-forged Greatsword",
		"Azure Waraxe", "Bow of the Copper", "Silverborn Cleaver", "Golden-forged Axe",
		"Ancient Fang", "Maul of the Feral", "Silentborn Rapier", "Riven-forged Lance",
	],
	"armor": [
		"Rusty Vest", "Hauberk of the Steel", "Ironborn Plate", "Hunter-forged Carapace",
		"Rune Mantle", "Lattice of the Frost", "Stormborn Vestments", "Shadow-forged Jerkin",
		"Dragon Guard", "Harness of the Void", "Solarborn Breastplate", "Thunder-forged Plating",
		"Realm Armor", "Scale of the Astral", "Bloodborn Mail", "Chrono-forged Cuirass",
		"Celestial Aegis", "Shell of the Abyss", "Worldborn Coat", "Mythic-forged Barrier",
		"Ember Vest", "Hauberk of the Moonlit", "Boneborn Plate", "Prism-forged Carapace",
		"Jade Mantle", "Lattice of the Crystal", "Thornborn Vestments", "Phoenix-forged Jerkin",
		"Starfall Guard", "Harness of the Neon", "Coralborn Breastplate", "Obsidian-forged Plating",
		"Gilded Armor", "Scale of the Hollow", "Scarletborn Mail", "Azure-forged Cuirass",
		"Copper Aegis", "Shell of the Silver", "Goldenborn Coat", "Ancient-forged Barrier",
		"Feral Vest", "Hauberk of the Silent", "Rivenborn Plate", "Umbral-forged Carapace",
		"Radiant Mantle", "Lattice of the Cursed", "Blessedborn Vestments", "Living-forged Jerkin",
		"Broken Guard", "Harness of the Endless", "Primeborn Breastplate", "Omega-forged Plating",
		"Alpha Armor", "Scale of the Nova", "Echoborn Mail", "Null-forged Cuirass",
		"True Aegis", "Shell of the Rusty", "Steelborn Coat", "Iron-forged Barrier",
		"Hunter Vest", "Hauberk of the Rune", "Frostborn Plate", "Storm-forged Carapace",
		"Shadow Mantle", "Lattice of the Dragon", "Voidborn Vestments", "Solar-forged Jerkin",
		"Thunder Guard", "Harness of the Realm", "Astralborn Breastplate", "Blood-forged Plating",
		"Chrono Armor", "Scale of the Celestial", "Abyssborn Mail", "World-forged Cuirass",
		"Mythic Aegis", "Shell of the Ember", "Moonlitborn Coat", "Bone-forged Barrier",
		"Prism Vest", "Hauberk of the Jade", "Crystalborn Plate", "Thorn-forged Carapace",
		"Phoenix Mantle", "Lattice of the Starfall", "Neonborn Vestments", "Coral-forged Jerkin",
		"Obsidian Guard", "Harness of the Gilded", "Hollowborn Breastplate", "Scarlet-forged Plating",
		"Azure Armor", "Scale of the Copper", "Silverborn Mail", "Golden-forged Cuirass",
		"Ancient Aegis", "Shell of the Feral", "Silentborn Coat", "Riven-forged Barrier",
	],
	"helmet": [
		"Rusty Cap", "Hood of the Steel", "Ironborn Crest", "Hunter-forged Halo",
		"Rune Guard", "Cowl of the Frost", "Stormborn Barbute", "Shadow-forged Helm",
		"Dragon Crown", "Mask of the Void", "Solarborn Visage", "Thunder-forged Crownlet",
		"Realm Tiara", "Salade of the Astral", "Bloodborn Visor", "Chrono-forged Circlet",
		"Celestial Diadem", "Godmask of the Abyss", "Worldborn Band", "Mythic-forged Casque",
		"Ember Cap", "Hood of the Moonlit", "Boneborn Crest", "Prism-forged Halo",
		"Jade Guard", "Cowl of the Crystal", "Thornborn Barbute", "Phoenix-forged Helm",
		"Starfall Crown", "Mask of the Neon", "Coralborn Visage", "Obsidian-forged Crownlet",
		"Gilded Tiara", "Salade of the Hollow", "Scarletborn Visor", "Azure-forged Circlet",
		"Copper Diadem", "Godmask of the Silver", "Goldenborn Band", "Ancient-forged Casque",
		"Feral Cap", "Hood of the Silent", "Rivenborn Crest", "Umbral-forged Halo",
		"Radiant Guard", "Cowl of the Cursed", "Blessedborn Barbute", "Living-forged Helm",
		"Broken Crown", "Mask of the Endless", "Primeborn Visage", "Omega-forged Crownlet",
		"Alpha Tiara", "Salade of the Nova", "Echoborn Visor", "Null-forged Circlet",
		"True Diadem", "Godmask of the Rusty", "Steelborn Band", "Iron-forged Casque",
		"Hunter Cap", "Hood of the Rune", "Frostborn Crest", "Storm-forged Halo",
		"Shadow Guard", "Cowl of the Dragon", "Voidborn Barbute", "Solar-forged Helm",
		"Thunder Crown", "Mask of the Realm", "Astralborn Visage", "Blood-forged Crownlet",
		"Chrono Tiara", "Salade of the Celestial", "Abyssborn Visor", "World-forged Circlet",
		"Mythic Diadem", "Godmask of the Ember", "Moonlitborn Band", "Bone-forged Casque",
		"Prism Cap", "Hood of the Jade", "Crystalborn Crest", "Thorn-forged Halo",
		"Phoenix Guard", "Cowl of the Starfall", "Neonborn Barbute", "Coral-forged Helm",
		"Obsidian Crown", "Mask of the Gilded", "Hollowborn Visage", "Scarlet-forged Crownlet",
		"Azure Tiara", "Salade of the Copper", "Silverborn Visor", "Golden-forged Circlet",
		"Ancient Diadem", "Godmask of the Feral", "Silentborn Band", "Riven-forged Casque",
	],
	"boots": [
		"Rusty Boots", "Shoes of the Steel", "Ironborn Walkers", "Hunter-forged Talons",
		"Rune Skates", "Runners of the Frost", "Stormborn Spurs", "Shadow-forged Treads",
		"Dragon Striders", "Slippers of the Void", "Solarborn Stompers", "Thunder-forged Pathfinders",
		"Realm Clogs", "Hooves of the Astral", "Bloodborn Greaves", "Chrono-forged Steps",
		"Celestial Sandals", "Sabatons of the Abyss", "Worldborn Marchers", "Mythic-forged Waders",
		"Ember Boots", "Shoes of the Moonlit", "Boneborn Walkers", "Prism-forged Talons",
		"Jade Skates", "Runners of the Crystal", "Thornborn Spurs", "Phoenix-forged Treads",
		"Starfall Striders", "Slippers of the Neon", "Coralborn Stompers", "Obsidian-forged Pathfinders",
		"Gilded Clogs", "Hooves of the Hollow", "Scarletborn Greaves", "Azure-forged Steps",
		"Copper Sandals", "Sabatons of the Silver", "Goldenborn Marchers", "Ancient-forged Waders",
		"Feral Boots", "Shoes of the Silent", "Rivenborn Walkers", "Umbral-forged Talons",
		"Radiant Skates", "Runners of the Cursed", "Blessedborn Spurs", "Living-forged Treads",
		"Broken Striders", "Slippers of the Endless", "Primeborn Stompers", "Omega-forged Pathfinders",
		"Alpha Clogs", "Hooves of the Nova", "Echoborn Greaves", "Null-forged Steps",
		"True Sandals", "Sabatons of the Rusty", "Steelborn Marchers", "Iron-forged Waders",
		"Hunter Boots", "Shoes of the Rune", "Frostborn Walkers", "Storm-forged Talons",
		"Shadow Skates", "Runners of the Dragon", "Voidborn Spurs", "Solar-forged Treads",
		"Thunder Striders", "Slippers of the Realm", "Astralborn Stompers", "Blood-forged Pathfinders",
		"Chrono Clogs", "Hooves of the Celestial", "Abyssborn Greaves", "World-forged Steps",
		"Mythic Sandals", "Sabatons of the Ember", "Moonlitborn Marchers", "Bone-forged Waders",
		"Prism Boots", "Shoes of the Jade", "Crystalborn Walkers", "Thorn-forged Talons",
		"Phoenix Skates", "Runners of the Starfall", "Neonborn Spurs", "Coral-forged Treads",
		"Obsidian Striders", "Slippers of the Gilded", "Hollowborn Stompers", "Scarlet-forged Pathfinders",
		"Azure Clogs", "Hooves of the Copper", "Silverborn Greaves", "Golden-forged Steps",
		"Ancient Sandals", "Sabatons of the Feral", "Silentborn Marchers", "Riven-forged Waders",
	],
	"ring": [
		"Rusty Band", "Signet of the Steel", "Ironborn Charm", "Hunter-forged Core",
		"Rune Glyph", "Jewel of the Frost", "Stormborn Annulus", "Shadow-forged Ring",
		"Dragon Seal", "Eye of the Void", "Solarborn Coil", "Thunder-forged Mark",
		"Realm Bezel", "Circle of the Astral", "Bloodborn Loop", "Chrono-forged Circuit",
		"Celestial Ember", "Hoop of the Abyss", "Worldborn Token", "Mythic-forged Orbit",
		"Ember Band", "Signet of the Moonlit", "Boneborn Charm", "Prism-forged Core",
		"Jade Glyph", "Jewel of the Crystal", "Thornborn Annulus", "Phoenix-forged Ring",
		"Starfall Seal", "Eye of the Neon", "Coralborn Coil", "Obsidian-forged Mark",
		"Gilded Bezel", "Circle of the Hollow", "Scarletborn Loop", "Azure-forged Circuit",
		"Copper Ember", "Hoop of the Silver", "Goldenborn Token", "Ancient-forged Orbit",
		"Feral Band", "Signet of the Silent", "Rivenborn Charm", "Umbral-forged Core",
		"Radiant Glyph", "Jewel of the Cursed", "Blessedborn Annulus", "Living-forged Ring",
		"Broken Seal", "Eye of the Endless", "Primeborn Coil", "Omega-forged Mark",
		"Alpha Bezel", "Circle of the Nova", "Echoborn Loop", "Null-forged Circuit",
		"True Ember", "Hoop of the Rusty", "Steelborn Token", "Iron-forged Orbit",
		"Hunter Band", "Signet of the Rune", "Frostborn Charm", "Storm-forged Core",
		"Shadow Glyph", "Jewel of the Dragon", "Voidborn Annulus", "Solar-forged Ring",
		"Thunder Seal", "Eye of the Realm", "Astralborn Coil", "Blood-forged Mark",
		"Chrono Bezel", "Circle of the Celestial", "Abyssborn Loop", "World-forged Circuit",
		"Mythic Ember", "Hoop of the Ember", "Moonlitborn Token", "Bone-forged Orbit",
		"Prism Band", "Signet of the Jade", "Crystalborn Charm", "Thorn-forged Core",
		"Phoenix Glyph", "Jewel of the Starfall", "Neonborn Annulus", "Coral-forged Ring",
		"Obsidian Seal", "Eye of the Gilded", "Hollowborn Coil", "Scarlet-forged Mark",
		"Azure Bezel", "Circle of the Copper", "Silverborn Loop", "Golden-forged Circuit",
		"Ancient Ember", "Hoop of the Feral", "Silentborn Token", "Riven-forged Orbit",
	],
	"amulet": [
		"Rusty Charm", "Locket of the Steel", "Ironborn Heart", "Hunter-forged Tear",
		"Rune Idol", "Focus of the Frost", "Stormborn Orb", "Shadow-forged Totem",
		"Dragon Relic", "Talisman of the Void", "Solarborn Reliquary", "Thunder-forged Feather",
		"Realm Rose", "Sigil of the Astral", "Bloodborn Pendant", "Chrono-forged Amulet",
		"Celestial Star", "Nexus of the Abyss", "Worldborn Eye", "Mythic-forged Medallion",
		"Ember Charm", "Locket of the Moonlit", "Boneborn Heart", "Prism-forged Tear",
		"Jade Idol", "Focus of the Crystal", "Thornborn Orb", "Phoenix-forged Totem",
		"Starfall Relic", "Talisman of the Neon", "Coralborn Reliquary", "Obsidian-forged Feather",
		"Gilded Rose", "Sigil of the Hollow", "Scarletborn Pendant", "Azure-forged Amulet",
		"Copper Star", "Nexus of the Silver", "Goldenborn Eye", "Ancient-forged Medallion",
		"Feral Charm", "Locket of the Silent", "Rivenborn Heart", "Umbral-forged Tear",
		"Radiant Idol", "Focus of the Cursed", "Blessedborn Orb", "Living-forged Totem",
		"Broken Relic", "Talisman of the Endless", "Primeborn Reliquary", "Omega-forged Feather",
		"Alpha Rose", "Sigil of the Nova", "Echoborn Pendant", "Null-forged Amulet",
		"True Star", "Nexus of the Rusty", "Steelborn Eye", "Iron-forged Medallion",
		"Hunter Charm", "Locket of the Rune", "Frostborn Heart", "Storm-forged Tear",
		"Shadow Idol", "Focus of the Dragon", "Voidborn Orb", "Solar-forged Totem",
		"Thunder Relic", "Talisman of the Realm", "Astralborn Reliquary", "Blood-forged Feather",
		"Chrono Rose", "Sigil of the Celestial", "Abyssborn Pendant", "World-forged Amulet",
		"Mythic Star", "Nexus of the Ember", "Moonlitborn Eye", "Bone-forged Medallion",
		"Prism Charm", "Locket of the Jade", "Crystalborn Heart", "Thorn-forged Tear",
		"Phoenix Idol", "Focus of the Starfall", "Neonborn Orb", "Coral-forged Totem",
		"Obsidian Relic", "Talisman of the Gilded", "Hollowborn Reliquary", "Scarlet-forged Feather",
		"Azure Rose", "Sigil of the Copper", "Silverborn Pendant", "Golden-forged Amulet",
		"Ancient Star", "Nexus of the Feral", "Silentborn Eye", "Riven-forged Medallion",
	],
	"gloves": ["Frayed Wraps", "Leather Mitts", "Patched Gloves", "Hide Grips", "Studded Gloves", "Iron Knuckles", "Hunter's Grips", "Riveted Gauntlets", "Rune Gauntlets", "Frostbound Grips", "Stormcall Fists", "Shadow Clutch", "Dragonhide Gauntlets", "Void Grasp", "Solar Knuckles", "Bloodbound Fists", "Celestial Grips", "Abyssal Talons", "Worldgrip Gauntlets", "Mythic Fists", "Starforged Grasp", "Eclipse Gauntlets", "Titan Knuckles", "Godhand Grips"],
	"cloak": ["Moth-eaten Cloak", "Wool Cape", "Traveler's Shawl", "Rag Mantle", "Hooded Cape", "Ranger's Cloak", "Ashen Shroud", "Grey Mantle", "Rune Cloak", "Frostweave Cape", "Stormcloak", "Shadow Shroud", "Dragonwing Cape", "Void Mantle", "Sunweave Cloak", "Bloodveil", "Celestial Mantle", "Abyssal Shroud", "Worldcloak", "Mythic Mantle", "Starfall Cape", "Eclipse Shroud", "Titan Mantle", "Godveil"],
}


static func gcfg() -> Dictionary:
	return Balance.sec("gear")

static func rarity_color(r: String) -> Color:
	return RARITY_COLORS.get(r, RARITY_COLORS.common)

static func rarity_index(r: String) -> int:
	return maxi(RARITY_ORDER.find(r), 0)

static func rarity_mult(r: String) -> float:
	return float(gcfg().get("rarity_mult", {}).get(r, 1.0))

static func max_level(r: String) -> int:
	return int(gcfg().get("rarity_max_level", {}).get(r, 10))

static func slot_stat(slot: String) -> String:
	return str(gcfg().get("slot_stat", {}).get(slot, "dps_pct"))

static func roll_rarity(rng: RandomNumberGenerator, min_rarity: String = "common") -> String:
	var chances: Dictionary = gcfg().get("rarity_chance", {})
	var min_i: int = rarity_index(min_rarity)
	var total: float = 0.0
	for i in range(min_i, RARITY_ORDER.size()):
		total += float(chances.get(RARITY_ORDER[i], 0.0))
	var r: float = rng.randf() * total
	var acc: float = 0.0
	for i in range(min_i, RARITY_ORDER.size()):
		acc += float(chances.get(RARITY_ORDER[i], 0.0))
		if r <= acc:
			return RARITY_ORDER[i]
	return RARITY_ORDER[min_i]

static func odds_text() -> String:
	var chances: Dictionary = gcfg().get("rarity_chance", {})
	var parts: PackedStringArray = []
	for r in RARITY_ORDER:
		parts.append("%s %s%%" % [r.capitalize(), _pct_str(float(chances.get(r, 0.0)) * 100.0)])
	return " · ".join(parts)

static func _pct_str(v: float) -> String:
	if v >= 10.0:
		return "%d" % roundi(v)
	if v >= 1.0:
		return "%.1f" % v
	return "%.2f" % v

static func make_item(rng: RandomNumberGenerator, slot: String = "", rarity: String = "", min_rarity: String = "common") -> Dictionary:
	if slot == "" or not SLOTS.has(slot):
		slot = SLOTS[rng.randi() % SLOTS.size()]
	if rarity == "" or not RARITY_ORDER.has(rarity):
		rarity = roll_rarity(rng, min_rarity)
	var names: Array = GEAR_NAMES.get(slot, ["Relic"])
	var ri: int = rarity_index(rarity)
	var band: int = maxi(floori(float(names.size()) / 6.0), 1)
	var name_idx: int = clampi(ri * band + rng.randi() % band, 0, names.size() - 1)
	var item: Dictionary = {
		"uid": "%d_%d" % [Time.get_ticks_usec(), rng.randi() % 1000000],
		"slot": slot,
		"rarity": rarity,
		"level": 1,
		"name": str(names[name_idx]),
		"bonus_key": "",
		"bonus_roll": 0.0,
	}
	if ri >= 2:
		var key: String = BONUS_KEYS[rng.randi() % BONUS_KEYS.size()]
		if key == slot_stat(slot):
			key = BONUS_KEYS[(BONUS_KEYS.find(key) + 1) % BONUS_KEYS.size()]
		item["bonus_key"] = key
		item["bonus_roll"] = snappedf(rng.randf_range(0.8, 1.2), 0.01)
	return item

static func main_value(item: Dictionary) -> float:
	var stat: String = slot_stat(str(item.get("slot", "weapon")))
	var base: float = float(gcfg().get("stat_base", {}).get(stat, 0.05))
	var lvl: int = int(item.get("level", 1))
	return base * rarity_mult(str(item.get("rarity", "common"))) * (1.0 + float(gcfg().get("level_step", 0.12)) * float(lvl - 1))

static func bonus_value(item: Dictionary) -> float:
	var key: String = str(item.get("bonus_key", ""))
	if key == "":
		return 0.0
	var lvl: int = int(item.get("level", 1))
	return float(BONUS_BASE.get(key, 0.03)) * sqrt(rarity_mult(str(item.get("rarity", "common")))) * float(item.get("bonus_roll", 1.0)) * (1.0 + 0.06 * float(lvl - 1))

static func stat_total(equipped: Dictionary, key: String) -> float:
	var total: float = 0.0
	for slot in SLOTS:
		var it: Variant = equipped.get(slot)
		if it is Dictionary:
			if slot_stat(slot) == key:
				total += main_value(it)
			if str(it.get("bonus_key", "")) == key:
				total += bonus_value(it)
	return total

static func score(item: Dictionary) -> float:
	## Comparable "power" for sorting/auto-equip within a slot.
	return main_value(item) + bonus_value(item) * 0.5 + fx_score(item) + (0.05 if str(item.get("set", "")) != "" else 0.0)

static func upgrade_cost(item: Dictionary) -> int:
	var g: Dictionary = gcfg()
	var lvl: int = int(item.get("level", 1))
	return int(ceil(float(g.get("essence_cost_base", 4.0)) * sqrt(rarity_mult(str(item.get("rarity", "common")))) * pow(float(g.get("essence_cost_growth", 1.16)), float(lvl - 1))))

static func can_upgrade(item: Dictionary) -> bool:
	return int(item.get("level", 1)) < max_level(str(item.get("rarity", "common")))

static func salvage_value(item: Dictionary) -> int:
	var lvl: int = int(item.get("level", 1))
	var spent: int = 0
	for l in range(1, lvl):
		spent += int(ceil(float(gcfg().get("essence_cost_base", 4.0)) * sqrt(rarity_mult(str(item.get("rarity", "common")))) * pow(float(gcfg().get("essence_cost_growth", 1.16)), float(l - 1))))
	# Base salvage + 60% of essence invested (upgrades are never fully wasted).
	return int(ceil(float(gcfg().get("salvage_base", 3.0)) * rarity_mult(str(item.get("rarity", "common"))))) + int(floor(float(spent) * 0.6))

static func format_stat(key: String, v: float) -> String:
	return "+%s%% %s" % [_pct_str(v * 100.0), STAT_LABELS.get(key, key)]

static func main_text(item: Dictionary) -> String:
	return format_stat(slot_stat(str(item.get("slot", "weapon"))), main_value(item))

static func bonus_text(item: Dictionary) -> String:
	var key: String = str(item.get("bonus_key", ""))
	if key == "":
		return ""
	return format_stat(key, bonus_value(item))

static func sanitize(v: Variant) -> Dictionary:
	## Validate/convert a loaded item (3.0 or 2.x format). Returns {} if unusable.
	if not (v is Dictionary):
		return {}
	var d: Dictionary = v
	var slot: String = str(d.get("slot", ""))
	if not SLOTS.has(slot):
		return {}
	var rarity: String = str(d.get("rarity", "common"))
	if not RARITY_ORDER.has(rarity):
		rarity = "common"
	var out: Dictionary = {
		"uid": str(d.get("uid", "%d_%d" % [Time.get_ticks_usec(), randi() % 1000000])),
		"slot": slot,
		"rarity": rarity,
		"level": clampi(int(d.get("level", 1)), 1, max_level(rarity)),
		"name": str(d.get("name", "Relic")).substr(0, 40),
		"bonus_key": "",
		"bonus_roll": 1.0,
	}
	# Set / named ids must exist and match the slot; reforge count clamped.
	var sid: String = str(d.get("set", ""))
	if sid != "" and not set_def(sid).is_empty() and (set_def(sid).pieces as Dictionary).has(slot):
		out["set"] = sid
	var nid: String = str(d.get("named", ""))
	var nd: Dictionary = named_def(nid) if nid != "" else {}
	if nd.is_empty() and nid != "":
		nd = loot_def(nid)
	if not nd.is_empty() and str(nd.slot) == slot and not out.has("set"):
		out["named"] = nid
	if d.has("reforges"):
		out["reforges"] = clampi(int(d.get("reforges", 0)) if (typeof(d.get("reforges")) == TYPE_INT or typeof(d.get("reforges")) == TYPE_FLOAT) else 0, 0, 999)
	var bk: String = str(d.get("bonus_key", ""))
	if BONUS_KEYS.has(bk) and rarity_index(rarity) >= 2:
		out["bonus_key"] = bk
		out["bonus_roll"] = clampf(float(d.get("bonus_roll", 1.0)), 0.8, 1.2)
	elif not d.has("bonus_key") and rarity_index(rarity) >= 2:
		# 2.x item: keep its strongest legacy affix as the bonus stat.
		var best_k: String = ""
		var best_v: float = 0.0
		for k in ["dps_pct", "gold_pct", "offline_pct"]:
			if float(d.get(k, 0.0)) > best_v:
				best_v = float(d.get(k, 0.0))
				best_k = k
		if best_k != "" and best_k != slot_stat(slot):
			out["bonus_key"] = best_k
			out["bonus_roll"] = 1.0
	return out

# ======================================================================= Gear depth
## Sets, named legendaries and named boss loot. Their effects use the same keys as
## LegionData (summed by fx_total() and added to GameState.legion()), plus three gear-only keys:
##   btime +x boss timer   ess +x Essence from salvage and dungeons   soul +x repeat-boss Soulstone chance
## Everything here drops from play (bosses, dungeons, summons). Nothing can be bought for money.

const FX_LABELS := {
	"dps": "Hero DPS", "tap": "Tap damage", "crit": "Crit chance", "boss": "Boss damage", "elite": "Elite damage",
	"exec": "Damage to foes under 30% HP", "ward": "Damage to wards", "weak": "Weak-point multiplier", "gold": "Gold",
	"tough": "Toughness", "pierce": "Foe armor ignored", "offline": "Offline gold", "cdr": "Skill cooldowns",
	"btime": "Boss timer", "ess": "Essence gained", "soul": "Repeat-boss Soulstone chance",
}
const FX_KEYS := ["dps", "tap", "crit", "boss", "elite", "exec", "ward", "weak", "gold", "tough", "pierce", "offline", "cdr", "btime", "ess", "soul"]

## Six item sets, one per biome group. Pieces drop from that group's lieutenants and bosses.
const SETS := [
	{"id": "wildwood", "name": "Wildwood Regalia", "biomes": [0, 3], "color": Color(0.45, 0.80, 0.40),
	 "pieces": {"helmet": "Wildwood Antler Crown", "gloves": "Wildwood Bark Grips", "boots": "Wildwood Moss Treads", "cloak": "Wildwood Leaf Mantle"},
	 "two": {"dps": 0.08}, "four": {"tap": 0.20, "crit": 0.01}},
	{"id": "gravewatch", "name": "Gravewatch Vestments", "biomes": [4, 7], "color": Color(0.70, 0.72, 0.85),
	 "pieces": {"armor": "Gravewatch Shroudplate", "helmet": "Gravewatch Hood", "ring": "Gravewatch Bone Ring", "cloak": "Gravewatch Pall"},
	 "two": {"tough": 0.03}, "four": {"boss": 0.15}},
	{"id": "nightkeep", "name": "Nightkeep Arms", "biomes": [8, 11], "color": Color(0.55, 0.45, 0.95),
	 "pieces": {"weapon": "Nightkeep Halberd", "gloves": "Nightkeep Gauntlets", "amulet": "Nightkeep Moonstone", "boots": "Nightkeep Sabatons"},
	 "two": {"ward": 0.25}, "four": {"weak": 0.5}},
	{"id": "cinderforge", "name": "Cinderforge Plate", "biomes": [12, 15], "color": Color(1.0, 0.50, 0.25),
	 "pieces": {"armor": "Cinderforge Cuirass", "helmet": "Cinderforge Greathelm", "gloves": "Cinderforge Fists", "weapon": "Cinderforge Maul"},
	 "two": {"pierce": 0.05}, "four": {"dps": 0.20}},
	{"id": "wyrmgold", "name": "Wyrmgold Trappings", "biomes": [16, 19], "color": Color(1.0, 0.80, 0.25),
	 "pieces": {"ring": "Wyrmgold Signet", "amulet": "Wyrmgold Torc", "cloak": "Wyrmgold Hoardcape", "boots": "Wyrmgold Striders"},
	 "two": {"gold": 0.10}, "four": {"offline": 0.20, "ess": 0.25}},
	{"id": "voidborne", "name": "Voidborne Raiment", "biomes": [20, 24], "color": Color(0.80, 0.35, 0.90),
	 "pieces": {"weapon": "Voidborne Reaver", "armor": "Voidborne Carapace", "ring": "Voidborne Eye", "cloak": "Voidborne Veil"},
	 "two": {"exec": 0.20}, "four": {"boss": 0.20, "btime": 0.10}},
	{"id": "astral", "name": "Astral Regalia", "biomes": [25, 29], "color": Color(0.55, 0.78, 1.00),
	 "pieces": {"weapon": "Astral Starbow", "helmet": "Astral Astrolabe Crown", "ring": "Astral Zenith Loop", "cloak": "Astral Nebula Mantle"},
	 "two": {"dps": 0.20}, "four": {"boss": 0.22, "crit": 0.02}},
	{"id": "eternal", "name": "Sovereign of Eternity", "biomes": [30, 34], "color": Color(0.95, 0.78, 0.32),
	 "pieces": {"armor": "Sovereign Sunplate", "gloves": "Sovereign Zenith Grips", "amulet": "Sovereign Horizon Torc", "boots": "Sovereign Crucible Greaves"},
	 "two": {"boss": 0.25}, "four": {"dps": 0.25, "soul": 0.15}},
]
const SET_DROP_CHANCE := 0.30      # a lieutenant / biome-boss gear drop is a set piece this often

## Twelve named legendaries. A Legendary or Mythic roll (any source) becomes the named item for
## its slot 35% of the time. Each has one unique effect.
const NAMED := [
	{"id": "dawnbreaker", "name": "Dawnbreaker", "slot": "weapon", "fx": {"boss": 0.25}, "lore": "Forged at first light; bosses remember it."},
	{"id": "whisperthorn", "name": "Whisperthorn", "slot": "weapon", "fx": {"weak": 1.0}, "lore": "It finds the seam in any hide."},
	{"id": "aegis_morrow", "name": "Aegis of Morrow", "slot": "armor", "fx": {"tough": 0.05, "btime": 0.10}, "lore": "Holds today so you can fight tomorrow."},
	{"id": "crown_ashes", "name": "Crown of Ashes", "slot": "helmet", "fx": {"cdr": 0.08}, "lore": "Thoughts come quicker under its weight."},
	{"id": "stridewind", "name": "Stridewind Greaves", "slot": "boots", "fx": {"tap": 0.30}, "lore": "Every step a strike."},
	{"id": "ouroboros", "name": "Ouroboros Loop", "slot": "ring", "fx": {"crit": 0.03}, "lore": "The serpent bites, and bites again."},
	{"id": "hunters_signet", "name": "Hunter's Signet", "slot": "ring", "fx": {"elite": 0.40}, "lore": "Marked prey never runs far."},
	{"id": "misers_locket", "name": "Miser's Locket", "slot": "amulet", "fx": {"gold": 0.25}, "lore": "It weighs more every time you open it."},
	{"id": "soulcatcher", "name": "Soulcatcher", "slot": "amulet", "fx": {"soul": 0.15}, "lore": "A cage of silver for things that should have moved on."},
	{"id": "wardrender", "name": "Wardrender Grips", "slot": "gloves", "fx": {"ward": 0.60}, "lore": "Wards crack like eggshell in these hands."},
	{"id": "headsman", "name": "Headsman's Cuffs", "slot": "gloves", "fx": {"exec": 0.40}, "lore": "They only tighten at the end."},
	{"id": "pilgrim_shroud", "name": "Pilgrim's Shroud", "slot": "cloak", "fx": {"offline": 0.30, "ess": 0.15}, "lore": "Worn on long roads; the road pays back."},
	{"id": "starlight_longbow", "name": "Bow of the Seven Stars", "slot": "weapon", "fx": {"dps": 0.28, "crit": 0.02}, "lore": "Strung with the silver thread Orion used to chart the northern sky."},
	{"id": "reliquary_censer", "name": "Emerald Reliquary Censer", "slot": "amulet", "fx": {"gold": 0.30, "ess": 0.20}, "lore": "Burns dry sea-salt that smells faintly of old cathedrals."},
	{"id": "zenith_greatshield", "name": "Bulwark of the Unsetting Sun", "slot": "armor", "fx": {"tough": 0.06, "boss": 0.20}, "lore": "Polished by Bastion Valerius until not even a shadow could stand in front of it."},
	{"id": "band_of_eternus", "name": "Ouroboros Signet", "slot": "ring", "fx": {"soul": 0.18, "dps": 0.15}, "lore": "The snake on the band has swallowed its tail so many times it looks pleased."},
]
const NAMED_CHANCE := 0.35

## Named boss loot: every biome boss (stage 20 of each biome) drops its own item. The first kill
## always drops it; later kills have a 6% chance (a spare salvages for plenty of Essence).
const BOSS_LOOT := [
	{"id": "grimfang_fang", "biome": "forest", "name": "Grimfang's Fang", "slot": "weapon", "rarity": "rare", "fx": {"boss": 0.08}},
	{"id": "fenna_lantern", "biome": "mire", "name": "Fenna's Drowned Lantern", "slot": "amulet", "rarity": "rare", "fx": {"offline": 0.10}},
	{"id": "kindle_wraps", "biome": "ember_wood", "name": "Kindle's Cinder Wraps", "slot": "gloves", "rarity": "rare", "fx": {"weak": 0.30}},
	{"id": "scorchmaw_hide", "biome": "rocky_pass", "name": "Scorchmaw Hide", "slot": "armor", "rarity": "rare", "fx": {"tough": 0.02, "btime": 0.04}},
	{"id": "ysra_veil", "biome": "hollow_town", "name": "Ysra's Rime Veil", "slot": "cloak", "rarity": "rare", "fx": {"cdr": 0.04}},
	{"id": "rattlebone_helm", "biome": "cemetery", "name": "Rattlebone's Gilded Helm", "slot": "helmet", "rarity": "epic", "fx": {"ward": 0.30}},
	{"id": "mourne_ring", "biome": "mistveil", "name": "Mourne's Veilring", "slot": "ring", "rarity": "epic", "fx": {"crit": 0.015}},
	{"id": "bastra_striders", "biome": "hellcat_ruins", "name": "Bastra's Ruin-Striders", "slot": "boots", "rarity": "epic", "fx": {"tap": 0.15}},
	{"id": "fenrath_pelt", "biome": "duskmount", "name": "Fenrath's Elder Pelt", "slot": "cloak", "rarity": "epic", "fx": {"elite": 0.20}},
	{"id": "malchior_glove", "biome": "gothic_keep", "name": "Malchior's Spellglove", "slot": "gloves", "rarity": "epic", "fx": {"pierce": 0.05}},
	{"id": "silkmaw_ring", "biome": "deepdark", "name": "Silkmaw Spinneret", "slot": "ring", "rarity": "legendary", "fx": {"exec": 0.20}},
	{"id": "ignar_hammer", "biome": "molten_gullet", "name": "Ignar's Forge Hammer", "slot": "weapon", "rarity": "legendary", "fx": {"dps": 0.12}},
	{"id": "belloth_heart", "biome": "ember_caldera", "name": "Belloth's Ember Heart", "slot": "amulet", "rarity": "legendary", "fx": {"boss": 0.12}},
	{"id": "warden_plate", "biome": "sealed_gate", "name": "Warden's Gate Plate", "slot": "armor", "rarity": "legendary", "fx": {"tough": 0.03, "ward": 0.30}},
	{"id": "ossuar_crown", "biome": "old_dungeon", "name": "Ossuar's Bone Crown", "slot": "helmet", "rarity": "legendary", "fx": {"soul": 0.08}},
	{"id": "grumhollow_boots", "biome": "drowned_yard", "name": "Grumhollow's Anchor Boots", "slot": "boots", "rarity": "legendary", "fx": {"btime": 0.08}},
	{"id": "vyrnax_scale", "biome": "wyrm_hoard", "name": "Vyrnax Hoardscale", "slot": "armor", "rarity": "legendary", "fx": {"gold": 0.15, "ess": 0.15}},
	{"id": "carmine_blade", "biome": "illusion_fort", "name": "Carmine's Crimson Blade", "slot": "weapon", "rarity": "legendary", "fx": {"crit": 0.02, "boss": 0.10}},
	{"id": "nyxa_shroud", "biome": "church_ash", "name": "Nyxa's Dreamshroud", "slot": "cloak", "rarity": "mythic", "fx": {"weak": 0.60}},
	{"id": "auriel_gauntlets", "biome": "storm_spire", "name": "Auriel's Storm Gauntlets", "slot": "gloves", "rarity": "mythic", "fx": {"cdr": 0.06, "tap": 0.15}},
	{"id": "seraphiel_halo", "biome": "shattered_cliffs", "name": "Seraphiel's Fallen Halo", "slot": "helmet", "rarity": "mythic", "fx": {"dps": 0.15}},
	{"id": "tallow_ring", "biome": "junk_wastes", "name": "Tallow's Lantern Ring", "slot": "ring", "rarity": "mythic", "fx": {"offline": 0.20, "gold": 0.10}},
	{"id": "ashgrin_wraps", "biome": "lantern_town", "name": "Ashgrin's Undying Wraps", "slot": "boots", "rarity": "mythic", "fx": {"tough": 0.04, "exec": 0.20}},
	{"id": "skarnoth_maul", "biome": "living_abyss", "name": "Skarnoth's Behemoth Maul", "slot": "weapon", "rarity": "mythic", "fx": {"boss": 0.20, "pierce": 0.05}},
	{"id": "azrakel_sigil", "biome": "void_expanse", "name": "Azrakel's Void Sigil", "slot": "amulet", "rarity": "mythic", "fx": {"dps": 0.12, "boss": 0.12, "elite": 0.12}},
	{"id": "vespera_thorn", "biome": "crimson_briar", "name": "Briarqueen's Thorn", "slot": "weapon", "rarity": "mythic", "fx": {"crit": 0.025, "exec": 0.25}},
	{"id": "cryovax_aegis", "biome": "frostfire_bastion", "name": "Frostfire Aegis", "slot": "armor", "rarity": "mythic", "fx": {"tough": 0.04, "btime": 0.10}},
	{"id": "nereus_vial", "biome": "sunken_reliquary", "name": "Vial of Drowned Vows", "slot": "amulet", "rarity": "mythic", "fx": {"gold": 0.22, "offline": 0.20}},
	{"id": "aurelius_signet", "biome": "astral_vault", "name": "Signet of the Auditor", "slot": "ring", "rarity": "mythic", "fx": {"gold": 0.25, "ess": 0.20}},
	{"id": "vulcanis_fang", "biome": "cinder_foundry", "name": "Crucible Fang", "slot": "weapon", "rarity": "mythic", "fx": {"tap": 0.35, "pierce": 0.06}},
	{"id": "celestia_pelt", "biome": "starlit_peaks", "name": "Pelt of the Star-Wolf", "slot": "cloak", "rarity": "mythic", "fx": {"dps": 0.20, "crit": 0.02}},
	{"id": "solarius_halo", "biome": "solar_citadel", "name": "Zenith Halo", "slot": "helmet", "rarity": "mythic", "fx": {"boss": 0.25, "ward": 0.35}},
	{"id": "vorath_collar", "biome": "obsidian_rift", "name": "Collar of the Horizon", "slot": "gloves", "rarity": "mythic", "fx": {"elite": 0.30, "weak": 0.50}},
	{"id": "astrophel_ring", "biome": "eclipse_sanctum", "name": "Astrolabe of the Pontiff", "slot": "boots", "rarity": "mythic", "fx": {"cdr": 0.08, "dps": 0.15}},
	{"id": "eternus_crown", "biome": "eternal_crucible", "name": "Crown of the 700th Threshold", "slot": "helmet", "rarity": "mythic", "fx": {"dps": 0.22, "boss": 0.22, "soul": 0.12}},
]
const BOSS_LOOT_REPEAT := 0.06

const REFORGE_BASE := 20.0

static func set_def(id: String) -> Dictionary:
	for s in SETS:
		if str(s.id) == id:
			return s
	return {}

static func set_for_biome(biome_index: int) -> Dictionary:
	var bi: int = posmod(biome_index, 35)
	for s in SETS:
		if bi >= int(s.biomes[0]) and bi <= int(s.biomes[1]):
			return s
	return {}

static func named_def(id: String) -> Dictionary:
	for n in NAMED:
		if str(n.id) == id:
			return n
	return {}

static func loot_def(id: String) -> Dictionary:
	for l in BOSS_LOOT:
		if str(l.id) == id:
			return l
	return {}

static func loot_for_biome(biome_id: String) -> Dictionary:
	for l in BOSS_LOOT:
		if str(l.biome) == biome_id:
			return l
	return {}

## The fixed unique effect of an item (named legendary or boss loot), scaled +2% per level.
static func item_fx(item: Dictionary) -> Dictionary:
	var base: Dictionary = {}
	var nid: String = str(item.get("named", ""))
	if nid != "":
		base = named_def(nid).get("fx", {})
		if base.is_empty():
			base = loot_def(nid).get("fx", {})
	if base.is_empty():
		return {}
	var k: float = 1.0 + 0.02 * float(int(item.get("level", 1)) - 1)
	var out: Dictionary = {}
	for key in base.keys():
		out[key] = float(base[key]) * k
	return out

static func set_counts(equipped: Dictionary) -> Dictionary:
	var c: Dictionary = {}
	for slot in SLOTS:
		var it: Variant = equipped.get(slot)
		if it is Dictionary and str(it.get("set", "")) != "":
			c[str(it.set)] = int(c.get(str(it.set), 0)) + 1
	return c

## Sum of every gear effect for one key: unique item effects plus active set bonuses.
static func fx_total(equipped: Dictionary, key: String) -> float:
	var t: float = 0.0
	for slot in SLOTS:
		var it: Variant = equipped.get(slot)
		if it is Dictionary and str(it.get("named", "")) != "":
			t += float(item_fx(it).get(key, 0.0))
	var counts: Dictionary = set_counts(equipped)
	for sid in counts.keys():
		var sd: Dictionary = set_def(str(sid))
		if sd.is_empty():
			continue
		if int(counts[sid]) >= 2:
			t += float((sd.two as Dictionary).get(key, 0.0))
		if int(counts[sid]) >= 4:
			t += float((sd.four as Dictionary).get(key, 0.0))
	return t

static func fx_text(fx: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in FX_KEYS:
		if fx.has(key):
			var v: float = float(fx[key])
			if key == "weak":
				parts.append("+%.1fx %s" % [v, FX_LABELS[key]])
			elif key == "cdr":
				parts.append("-%s%% %s" % [_pct_str(v * 100.0), FX_LABELS[key]])
			else:
				parts.append("+%s%% %s" % [_pct_str(v * 100.0), FX_LABELS[key]])
	return ", ".join(parts)

static func set_bonus_text(sd: Dictionary) -> String:
	return "2 pieces: %s\n4 pieces: %s" % [fx_text(sd.two), fx_text(sd.four)]

## A set piece for the given set (random slot of its four), rarity rolled with a floor.
static func make_set_piece(rng: RandomNumberGenerator, set_id: String, min_rarity: String = "uncommon") -> Dictionary:
	var sd: Dictionary = set_def(set_id)
	if sd.is_empty():
		return make_item(rng, "", "", min_rarity)
	var slots: Array = (sd.pieces as Dictionary).keys()
	var slot: String = str(slots[rng.randi() % slots.size()])
	var item: Dictionary = make_item(rng, slot, "", min_rarity)
	item["name"] = str(sd.pieces[slot])
	item["set"] = set_id
	return item

static func make_named(rng: RandomNumberGenerator, named_id: String, rarity: String = "") -> Dictionary:
	var nd: Dictionary = named_def(named_id)
	var ld: Dictionary = loot_def(named_id)
	var d: Dictionary = nd if not nd.is_empty() else ld
	if d.is_empty():
		return {}
	if rarity == "":
		rarity = str(d.get("rarity", "legendary"))
	var item: Dictionary = make_item(rng, str(d.slot), rarity)
	item["name"] = str(d.name)
	item["named"] = named_id
	return item

## Legendary/Mythic rolls sometimes become a named legendary of their slot.
static func maybe_named(rng: RandomNumberGenerator, item: Dictionary) -> Dictionary:
	if rarity_index(str(item.get("rarity", "common"))) < rarity_index("legendary") or str(item.get("named", "")) != "" or str(item.get("set", "")) != "":
		return item
	var pool: Array = []
	for n in NAMED:
		if str(n.slot) == str(item.slot):
			pool.append(n)
	if pool.is_empty() or rng.randf() >= NAMED_CHANCE:
		return item
	var pick: Dictionary = pool[rng.randi() % pool.size()]
	item["name"] = str(pick.name)
	item["named"] = str(pick.id)
	return item

static func reforge_cost(item: Dictionary) -> int:
	var n: int = mini(int(item.get("reforges", 0)), 10)
	return int(ceil(REFORGE_BASE * sqrt(rarity_mult(str(item.get("rarity", "common")))) * (1.0 + 0.5 * float(n))))

static func can_reforge(item: Dictionary) -> bool:
	return rarity_index(str(item.get("rarity", "common"))) >= 2

## Rerolls the bonus stat (always a different stat when one is possible) and its roll.
static func reforge(item: Dictionary, rng: RandomNumberGenerator) -> void:
	var old: String = str(item.get("bonus_key", ""))
	var keys: Array = []
	for k in BONUS_KEYS:
		if k != slot_stat(str(item.slot)) and k != old:
			keys.append(k)
	item["bonus_key"] = str(keys[rng.randi() % keys.size()])
	item["bonus_roll"] = snappedf(rng.randf_range(0.8, 1.2), 0.01)
	item["reforges"] = int(item.get("reforges", 0)) + 1

static func is_special(item: Dictionary) -> bool:
	return str(item.get("named", "")) != "" or str(item.get("set", "")) != ""

static func tag_text(item: Dictionary) -> String:
	var nid: String = str(item.get("named", ""))
	if nid != "":
		if not loot_def(nid).is_empty():
			return "Boss loot: " + fx_text(item_fx(item))
		return "Unique: " + fx_text(item_fx(item))
	var sid: String = str(item.get("set", ""))
	if sid != "":
		return "Set: " + str(set_def(sid).get("name", sid))
	return ""

static func fx_score(item: Dictionary) -> float:
	var t: float = 0.0
	for v in item_fx(item).values():
		t += float(v)
	return t * 0.5
