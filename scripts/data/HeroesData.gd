extends RefCounted
## Curated roster of 36 hand-named heroes across 7 roles (the last 12 unlock late).
## Costs, DPS and unlock stages come from Balance.gd / resources/balance.json.

const Balance = preload("res://scripts/data/Balance.gd")

const ROLES := ["Tank", "Ranger", "Support", "Assassin", "Healer", "Mage", "Summoner"]

const HEROES := [
	{"id": "ember_knight", "name": "Ember Knight", "role": "Tank", "color": Color(0.90, 0.35, 0.20), "desc": "A frontline warrior in ember-forged steel."},
	{"id": "frost_archer", "name": "Frost Archer", "role": "Ranger", "color": Color(0.30, 0.70, 1.00), "desc": "Arrows tipped with glacier ice."},
	{"id": "verdant_mystic", "name": "Verdant Mystic", "role": "Support", "color": Color(0.35, 0.85, 0.45), "desc": "Grows thorned vines around every foe."},
	{"id": "shadow_blade", "name": "Shadow Blade", "role": "Assassin", "color": Color(0.55, 0.40, 0.85), "desc": "Strikes from the dark, never seen twice."},
	{"id": "solar_priest", "name": "Solar Priest", "role": "Healer", "color": Color(1.00, 0.82, 0.35), "desc": "Sunfire that mends friends and burns foes."},
	{"id": "storm_caller", "name": "Storm Caller", "role": "Mage", "color": Color(0.45, 0.75, 0.95), "desc": "Calls lightning down from a clear sky."},
	{"id": "bone_summoner", "name": "Bone Summoner", "role": "Summoner", "color": Color(0.85, 0.85, 0.75), "desc": "Raises a rattling army of old bones."},
	{"id": "iron_warden", "name": "Iron Warden", "role": "Tank", "color": Color(0.65, 0.68, 0.72), "desc": "An unbreakable shield wall of one."},
	{"id": "dune_stalker", "name": "Dune Stalker", "role": "Ranger", "color": Color(0.90, 0.70, 0.40), "desc": "Hunts across the burning sands."},
	{"id": "tide_oracle", "name": "Tide Oracle", "role": "Support", "color": Color(0.25, 0.65, 0.80), "desc": "Reads the currents of every battle."},
	{"id": "ashen_duelist", "name": "Ashen Duelist", "role": "Assassin", "color": Color(0.75, 0.45, 0.40), "desc": "A blade dance that leaves only ash."},
	{"id": "moon_cleric", "name": "Moon Cleric", "role": "Healer", "color": Color(0.75, 0.80, 1.00), "desc": "Silver light that turns wounds to scars."},
	{"id": "rune_weaver", "name": "Rune Weaver", "role": "Mage", "color": Color(0.95, 0.50, 0.85), "desc": "Writes spells in the air with a fingertip."},
	{"id": "grove_shepherd", "name": "Grove Shepherd", "role": "Summoner", "color": Color(0.45, 0.70, 0.30), "desc": "Leads a herd of walking oaks."},
	{"id": "obsidian_guard", "name": "Obsidian Guard", "role": "Tank", "color": Color(0.40, 0.30, 0.45), "desc": "Volcanic armor that drinks the heat of battle."},
	{"id": "sky_huntress", "name": "Sky Huntress", "role": "Ranger", "color": Color(0.60, 0.85, 1.00), "desc": "Fires from the back of a storm hawk."},
	{"id": "star_bard", "name": "Star Bard", "role": "Support", "color": Color(1.00, 0.65, 0.40), "desc": "Songs that make heroes hit harder."},
	{"id": "night_reaper", "name": "Night Reaper", "role": "Assassin", "color": Color(0.35, 0.30, 0.55), "desc": "Harvests the realm's worst monsters."},
	{"id": "dawn_saint", "name": "Dawn Saint", "role": "Healer", "color": Color(1.00, 0.92, 0.60), "desc": "Every sunrise is a second chance."},
	{"id": "void_arcanist", "name": "Void Arcanist", "role": "Mage", "color": Color(0.55, 0.30, 0.90), "desc": "Tears small holes in the sky, carefully."},
	{"id": "wyrm_caller", "name": "Wyrm Caller", "role": "Summoner", "color": Color(0.85, 0.35, 0.30), "desc": "Speaks the old tongue of dragons."},
	{"id": "titan_bulwark", "name": "Titan Bulwark", "role": "Tank", "color": Color(0.80, 0.65, 0.45), "desc": "A giant who chose to guard, not conquer."},
	{"id": "phoenix_archer", "name": "Phoenix Archer", "role": "Ranger", "color": Color(1.00, 0.45, 0.20), "desc": "Arrows that burst into rebirth fire."},
	{"id": "eternal_sage", "name": "Eternal Sage", "role": "Support", "color": Color(0.85, 0.80, 0.95), "desc": "Has seen every age of the realm."},
	# Late roster (the role cycle continues: hero k has role ROLES[k % 7]).
	{"id": "crimson_fang", "name": "Crimson Fang", "role": "Assassin", "color": Color(0.85, 0.15, 0.20), "desc": "A duelist who never sheathes a clean blade."},
	{"id": "ash_chaplain", "name": "Ash Chaplain", "role": "Healer", "color": Color(0.70, 0.65, 0.60), "desc": "Blesses the dead so they stay that way."},
	{"id": "mire_witch", "name": "Mire Witch", "role": "Mage", "color": Color(0.45, 0.60, 0.30), "desc": "Brews storms in a cracked cauldron."},
	{"id": "raven_caller", "name": "Raven Caller", "role": "Summoner", "color": Color(0.30, 0.30, 0.40), "desc": "A cloud of ravens answers her whistle."},
	{"id": "grave_warden", "name": "Grave Warden", "role": "Tank", "color": Color(0.50, 0.55, 0.45), "desc": "Keeps the cemetery gate shut from both sides."},
	{"id": "hexbolt_ranger", "name": "Hexbolt Ranger", "role": "Ranger", "color": Color(0.60, 0.35, 0.85), "desc": "Crossbow bolts carved with curses."},
	{"id": "lantern_keeper", "name": "Lantern Keeper", "role": "Support", "color": Color(1.00, 0.75, 0.35), "desc": "Her lantern shows the way, and the weak spots."},
	{"id": "veil_stalker", "name": "Veil Stalker", "role": "Assassin", "color": Color(0.55, 0.75, 0.80), "desc": "Walks through the Mistveil without a sound."},
	{"id": "plague_doctor", "name": "Plague Doctor", "role": "Healer", "color": Color(0.35, 0.40, 0.30), "desc": "The beak mask hides a gentle smile."},
	{"id": "starfall_magus", "name": "Starfall Magus", "role": "Mage", "color": Color(0.70, 0.75, 1.00), "desc": "Pulls small stars down, then apologises to them."},
	{"id": "abyss_binder", "name": "Abyss Binder", "role": "Summoner", "color": Color(0.45, 0.20, 0.55), "desc": "Holds a demon on a very short chain."},
	{"id": "cinder_paladin", "name": "Cinder Paladin", "role": "Tank", "color": Color(1.00, 0.50, 0.25), "desc": "An oath that burns hotter than the Caldera."},
	{"id": "orion_starbow", "name": "Orion Starbow", "role": "Ranger", "color": Color(0.55, 0.78, 1.00), "desc": "Strings his bow with a single thread of starlight and aims by the Astrolabe."},
	{"id": "cantor_seraphina", "name": "Cantor Seraphina", "role": "Support", "color": Color(0.96, 0.84, 0.42), "desc": "Her high note can hold a falling archway in place until the masons arrive."},
	{"id": "noctis_veilblade", "name": "Noctis Veilblade", "role": "Assassin", "color": Color(0.76, 0.38, 0.92), "desc": "Strikes between two heartbeats and leaves an obsidian feather behind."},
	{"id": "sister_thalassa", "name": "Sister Thalassa", "role": "Healer", "color": Color(0.32, 0.88, 0.76), "desc": "Carries vials of sunken cathedral water that remember how to close any wound."},
	{"id": "archmage_zephyrus", "name": "Archmage Zephyrus", "role": "Mage", "color": Color(0.42, 0.72, 0.98), "desc": "Bottled three hurricanes in his youth and opens one whenever a boss gets loud."},
	{"id": "malakor_binder", "name": "Malakor the Binder", "role": "Summoner", "color": Color(0.68, 0.42, 0.96), "desc": "Whistles into the Obsidian Rift and something polite with six jaws climbs out."},
	{"id": "bastion_valerius", "name": "Bastion Valerius", "role": "Tank", "color": Color(0.95, 0.76, 0.30), "desc": "Polished his shield until it reflected the sun well enough to blind a dragon."},
	{"id": "artemis_moonshot", "name": "Artemis Moonshot", "role": "Ranger", "color": Color(0.82, 0.90, 1.00), "desc": "Loosed an arrow from the Starlit Peaks that flew around the Realm and hit from behind."},
]

static func count() -> int:
	return HEROES.size()

static func index_of(id: String) -> int:
	for i in HEROES.size():
		if HEROES[i].id == id:
			return i
	return -1

static func unlock_stage(i: int) -> int:
	return Balance.hero_unlock_stage(i)
