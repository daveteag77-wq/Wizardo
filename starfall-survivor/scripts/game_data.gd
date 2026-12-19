class_name GameData
extends RefCounted

const SAVE_PATH := "user://realm_survivor_save.cfg"
const MAX_CLASS_RANK := 5

const BIOMES := [
	{
		"index": 0,
		"name": "Whispering Woods",
		"boss_id": "boss_goblin",
		"boss_name": "Goblin King",
		"boss_hp": 420.0,
		"boss_speed": 98.0,
		"boss_damage": 22.0,
		"enemies": ["goblin", "skeleton"],
		"accent": Color("#48c768"),
	},
	{
		"index": 1,
		"name": "Sunless Crypt",
		"boss_id": "boss_reaper",
		"boss_name": "Bone Reaper",
		"boss_hp": 620.0,
		"boss_speed": 112.0,
		"boss_damage": 26.0,
		"enemies": ["skeleton", "wraith"],
		"accent": Color("#9f7aea"),
	},
	{
		"index": 2,
		"name": "Ember Keep",
		"boss_id": "boss_overlord",
		"boss_name": "Iron Overlord",
		"boss_hp": 860.0,
		"boss_speed": 94.0,
		"boss_damage": 30.0,
		"enemies": ["orc", "skeleton", "wraith"],
		"accent": Color("#f27d29"),
	},
	{
		"index": 3,
		"name": "Frostfang Glacier",
		"boss_id": "boss_wyrm",
		"boss_name": "Frost Wyrm",
		"boss_hp": 1040.0,
		"boss_speed": 126.0,
		"boss_damage": 32.0,
		"enemies": ["wolf", "skeleton", "wraith"],
		"accent": Color("#9ad7ff"),
	},
	{
		"index": 4,
		"name": "Drowned Abbey",
		"boss_id": "boss_leviathan",
		"boss_name": "Tide Leviathan",
		"boss_hp": 1280.0,
		"boss_speed": 78.0,
		"boss_damage": 36.0,
		"enemies": ["drowned", "wraith", "cultist"],
		"accent": Color("#2ec4b6"),
	},
	{
		"index": 5,
		"name": "Starfall Spire",
		"boss_id": "boss_lich",
		"boss_name": "Starfall Lich",
		"boss_hp": 1500.0,
		"boss_speed": 104.0,
		"boss_damage": 38.0,
		"enemies": ["cultist", "wraith", "skeleton"],
		"accent": Color("#d7b15a"),
	},
]

const CLASSES := [
	{
		"id": "elf",
		"name": "ELF",
		"title": "Elf Ranger",
		"weapon": "BOW",
		"perk": "Fast arrows & nimble speed",
		"ability_name": "Arrow Rain",
		"ability_desc": "10 piercing arrows in a ring",
		"ability_cd": 5.5,
		"color": Color("#48c768"),
		"accent": Color("#c8ff99"),
		"base_hp": 95.0,
		"base_speed": 286.0,
		"base_damage": 20.0,
		"base_fire_interval": 0.28,
		"base_projectiles": 1,
		"base_pierce": 0,
		"base_orbits": 0,
		"base_crit": 0.14,
		"base_magnet": 130.0,
		"projectile": "arrow",
		"projectile_speed": 880.0,
		"rank_bonus_text": "+12 HP, +4 DMG, +8 SPD",
		"rank3_perk": "+1 Starting Arrow",
		"rank5_perk": "+1 Piercing Arrow",
		"base_cost": 40,
	},
	{
		"id": "dwarf",
		"name": "DWARF",
		"title": "Dwarf Warden",
		"weapon": "AXE",
		"perk": "High HP & orbiting axe",
		"ability_name": "Whirlwind",
		"ability_desc": "Heavy 360 axe blast + knockback",
		"ability_cd": 6.0,
		"color": Color("#e05548"),
		"accent": Color("#ffc278"),
		"base_hp": 150.0,
		"base_speed": 236.0,
		"base_damage": 28.0,
		"base_fire_interval": 0.48,
		"base_projectiles": 1,
		"base_pierce": 1,
		"base_orbits": 1,
		"base_crit": 0.1,
		"base_magnet": 122.0,
		"projectile": "axe",
		"projectile_speed": 640.0,
		"rank_bonus_text": "+22 HP, +6 DMG, +6 SPD",
		"rank3_perk": "+1 Orbiting Axe",
		"rank5_perk": "+1 Heavy Axe Throw",
		"base_cost": 40,
	},
	{
		"id": "knight",
		"name": "KNIGHT",
		"title": "Human Knight",
		"weapon": "BLADE",
		"perk": "Balanced steel cleave",
		"ability_name": "Shield Charge",
		"ability_desc": "Invulnerable dash + slash wave",
		"ability_cd": 4.8,
		"color": Color("#4c82eb"),
		"accent": Color("#d8e8ff"),
		"base_hp": 128.0,
		"base_speed": 258.0,
		"base_damage": 24.0,
		"base_fire_interval": 0.36,
		"base_projectiles": 1,
		"base_pierce": 1,
		"base_orbits": 0,
		"base_crit": 0.12,
		"base_magnet": 126.0,
		"projectile": "slash",
		"projectile_speed": 730.0,
		"rank_bonus_text": "+16 HP, +5 DMG, +7 SPD",
		"rank3_perk": "+15% Crit Chance",
		"rank5_perk": "+1 Blade Wave",
		"base_cost": 40,
	},
	{
		"id": "mage",
		"name": "MAGE",
		"title": "Arcane Mage",
		"weapon": "STAFF",
		"perk": "Blazing firebolts & magic",
		"ability_name": "Meteor Nova",
		"ability_desc": "Massive arcane blast ring",
		"ability_cd": 6.5,
		"color": Color("#a864ff"),
		"accent": Color("#6ee7ff"),
		"base_hp": 90.0,
		"base_speed": 250.0,
		"base_damage": 29.0,
		"base_fire_interval": 0.42,
		"base_projectiles": 1,
		"base_pierce": 0,
		"base_orbits": 0,
		"base_crit": 0.16,
		"base_magnet": 145.0,
		"projectile": "firebolt",
		"projectile_speed": 760.0,
		"rank_bonus_text": "+10 HP, +6 DMG, +6 SPD",
		"rank3_perk": "+1 Firebolt",
		"rank5_perk": "+1 Firebolt & Pierce",
		"base_cost": 40,
	},
	{
		"id": "rogue",
		"name": "ROGUE",
		"title": "Shadow Rogue",
		"weapon": "DAGGER",
		"perk": "Twin daggers & high crits",
		"ability_name": "Shadow Step",
		"ability_desc": "Blink + 8 critting daggers",
		"ability_cd": 4.2,
		"color": Color("#d94c7a"),
		"accent": Color("#ffb3c9"),
		"base_hp": 88.0,
		"base_speed": 302.0,
		"base_damage": 15.0,
		"base_fire_interval": 0.24,
		"base_projectiles": 2,
		"base_pierce": 0,
		"base_orbits": 0,
		"base_crit": 0.30,
		"base_magnet": 136.0,
		"projectile": "dagger",
		"projectile_speed": 900.0,
		"rank_bonus_text": "+10 HP, +3 DMG, +9 SPD",
		"rank3_perk": "+15% Crit Chance",
		"rank5_perk": "+1 Dagger Volley",
		"base_cost": 50,
	},
	{
		"id": "paladin",
		"name": "PALADIN",
		"title": "Sun Paladin",
		"weapon": "HAMMER",
		"perk": "Holy hammer & self-heal",
		"ability_name": "Sacred Light",
		"ability_desc": "Heal 35 HP + golden nova",
		"ability_cd": 8.0,
		"color": Color("#f7c844"),
		"accent": Color("#fff3b0"),
		"base_hp": 142.0,
		"base_speed": 244.0,
		"base_damage": 26.0,
		"base_fire_interval": 0.45,
		"base_projectiles": 1,
		"base_pierce": 1,
		"base_orbits": 0,
		"base_crit": 0.12,
		"base_magnet": 128.0,
		"projectile": "hammer",
		"projectile_speed": 690.0,
		"rank_bonus_text": "+20 HP, +5 DMG, +6 SPD",
		"rank3_perk": "+1 Orbiting Hammer",
		"rank5_perk": "+1 Holy Hammer",
		"base_cost": 50,
	},
]

const UPGRADES := [
	{
		"id": "rapid_fire",
		"title": "Swift Hands",
		"desc": "+22% attack speed",
		"tag": "WEAPON",
		"rarity": "COMMON",
		"color": Color("#44d6ff"),
		"max_level": 6,
	},
	{
		"id": "multishot",
		"title": "Volley Shot",
		"desc": "+1 projectile per attack",
		"tag": "WEAPON",
		"rarity": "COMMON",
		"color": Color("#6fe885"),
		"max_level": 5,
	},
	{
		"id": "heavy_rounds",
		"title": "Forged Steel",
		"desc": "+30% damage & +1 pierce",
		"tag": "WEAPON",
		"rarity": "COMMON",
		"color": Color("#f7c844"),
		"max_level": 6,
	},
	{
		"id": "orbit_blades",
		"title": "Spinning Axes",
		"desc": "+1 orbiting battleaxe",
		"tag": "SKILL",
		"rarity": "COMMON",
		"color": Color("#e06858"),
		"max_level": 6,
	},
	{
		"id": "cd_reduction",
		"title": "Arcane Focus",
		"desc": "-16% ability cooldown",
		"tag": "MAGIC",
		"rarity": "COMMON",
		"color": Color("#c278ff"),
		"max_level": 5,
	},
	{
		"id": "magnet_field",
		"title": "Gold Charm",
		"desc": "+45% XP & gold pickup",
		"tag": "RELIC",
		"rarity": "COMMON",
		"color": Color("#4de8d8"),
		"max_level": 5,
	},
	{
		"id": "thrusters",
		"title": "Boots of Haste",
		"desc": "+12% move speed",
		"tag": "RELIC",
		"rarity": "COMMON",
		"color": Color("#9ce85d"),
		"max_level": 5,
	},
	{
		"id": "vitality",
		"title": "Iron Heart",
		"desc": "+25 max HP & heal 35",
		"tag": "ARMOR",
		"rarity": "COMMON",
		"color": Color("#f2666b"),
		"max_level": 6,
	},
]

const CHEST_LOOT := [
	{
		"id": "rare_volley",
		"title": "Hunter's Quiver",
		"desc": "+1 projectile & +15% speed",
		"tag": "RARE",
		"rarity": "RARE",
		"color": Color("#44d6ff"),
		"max_level": 5,
	},
	{
		"id": "rare_crit",
		"title": "Sharpened Fang",
		"desc": "+20% crit chance & +25% DMG",
		"tag": "RARE",
		"rarity": "RARE",
		"color": Color("#ff7a8a"),
		"max_level": 5,
	},
	{
		"id": "rare_aegis",
		"title": "Knight's Aegis",
		"desc": "+40 Max HP & heal 60 HP",
		"tag": "RARE",
		"rarity": "RARE",
		"color": Color("#6fe885"),
		"max_level": 5,
	},
	{
		"id": "epic_storm",
		"title": "Stormforged Relic",
		"desc": "+25% attack speed & +1 pierce",
		"tag": "EPIC",
		"rarity": "EPIC",
		"color": Color("#c278ff"),
		"max_level": 5,
	},
	{
		"id": "epic_axes",
		"title": "Dwarven Warband",
		"desc": "+2 orbiting axes & +20% DMG",
		"tag": "EPIC",
		"rarity": "EPIC",
		"color": Color("#f28f44"),
		"max_level": 5,
	},
	{
		"id": "legendary_crown",
		"title": "Crown of Kings",
		"desc": "+1 projectile, +45% DMG & FULL HEAL",
		"tag": "LEGENDARY",
		"rarity": "LEGENDARY",
		"color": Color("#f7c844"),
		"max_level": 3,
	},
]


static func get_biome_for_stage(stage: int) -> Dictionary:
	var idx := (maxi(1, stage) - 1) % BIOMES.size()
	return BIOMES[idx]


static func get_class_def(class_id: String) -> Dictionary:
	for c in CLASSES:
		if c["id"] == class_id:
			return c
	return CLASSES[0]


static func get_upgrade_cost(class_id: String, current_rank: int) -> int:
	if current_rank >= MAX_CLASS_RANK:
		return 0
	var def := get_class_def(class_id)
	var base := int(def["base_cost"])
	return base * current_rank + (current_rank - 1) * 20


static func get_class_stats(class_id: String, rank: int) -> Dictionary:
	var c := get_class_def(class_id)
	var r := clampi(rank, 1, MAX_CLASS_RANK)
	var extra := r - 1

	var hp := float(c["base_hp"])
	var dmg := float(c["base_damage"])
	var spd := float(c["base_speed"])
	var fire_interval := float(c["base_fire_interval"])
	var projectiles := int(c["base_projectiles"])
	var pierce := int(c["base_pierce"])
	var orbits := int(c["base_orbits"])
	var crit := float(c["base_crit"])
	var magnet := float(c["base_magnet"])
	var ability_cd := float(c["ability_cd"])

	match class_id:
		"elf":
			hp += extra * 12.0
			dmg += extra * 4.0
			spd += extra * 8.0
			fire_interval = maxf(0.18, fire_interval - extra * 0.015)
			if r >= 3:
				projectiles += 1
			if r >= 5:
				pierce += 1
		"dwarf":
			hp += extra * 22.0
			dmg += extra * 6.0
			spd += extra * 6.0
			if r >= 3:
				orbits += 1
			if r >= 5:
				projectiles += 1
		"knight":
			hp += extra * 16.0
			dmg += extra * 5.0
			spd += extra * 7.0
			if r >= 3:
				crit += 0.15
			if r >= 5:
				projectiles += 1
		"mage":
			hp += extra * 10.0
			dmg += extra * 6.0
			spd += extra * 6.0
			if r >= 3:
				projectiles += 1
			if r >= 5:
				projectiles += 1
				pierce += 1
		"rogue":
			hp += extra * 10.0
			dmg += extra * 3.0
			spd += extra * 9.0
			if r >= 3:
				crit += 0.15
			if r >= 5:
				projectiles += 1
		"paladin":
			hp += extra * 20.0
			dmg += extra * 5.0
			spd += extra * 6.0
			if r >= 3:
				orbits += 1
			if r >= 5:
				projectiles += 1

	return {
		"id": class_id,
		"rank": r,
		"hp": hp,
		"damage": dmg,
		"speed": spd,
		"fire_interval": fire_interval,
		"projectiles": projectiles,
		"pierce": pierce,
		"orbits": orbits,
		"crit": crit,
		"magnet": magnet,
		"ability_name": c["ability_name"],
		"ability_desc": c["ability_desc"],
		"ability_cd": ability_cd,
		"projectile": c["projectile"],
		"projectile_speed": float(c["projectile_speed"]),
		"color": c["color"],
	}


static func roll_upgrades(levels: Dictionary, count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for item in UPGRADES:
		var id: String = item["id"]
		if int(levels.get(id, 0)) < int(item["max_level"]):
			pool.append(item)
	pool.shuffle()
	var picks: Array[Dictionary] = []
	for i in range(mini(count, pool.size())):
		picks.append(pool[i])
	if picks.is_empty():
		picks.append({
			"id": "vitality",
			"title": "Healing Potion",
			"desc": "Restore 45 HP",
			"tag": "ARMOR",
			"rarity": "COMMON",
			"color": Color("#f2666b"),
			"max_level": 99,
		})
	return picks


static func roll_chest_loot(is_boss_chest: bool, count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for item in CHEST_LOOT:
		if is_boss_chest:
			if item["rarity"] == "EPIC" or item["rarity"] == "LEGENDARY":
				pool.append(item)
		else:
			pool.append(item)
	pool.shuffle()
	var picks: Array[Dictionary] = []
	for i in range(mini(count, pool.size())):
		picks.append(pool[i])
	if picks.size() < count:
		for item in CHEST_LOOT:
			if not picks.has(item) and picks.size() < count:
				picks.append(item)
	return picks


static func format_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	return "%02d:%02d" % [total / 60, total % 60]


static func default_ranks() -> Dictionary:
	var d := {}
	for c in CLASSES:
		d[c["id"]] = 1
	return d


static func load_records() -> Dictionary:
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	var ranks := default_ranks()
	if err != OK:
		return {
			"best_time": 0.0,
			"best_kills": 0,
			"best_level": 1,
			"best_stage": 1,
			"muted": false,
			"music_muted": false,
			"gold": 60,
			"selected_class": "elf",
			"class_ranks": ranks,
		}
	for c in CLASSES:
		var cid: String = c["id"]
		ranks[cid] = clampi(int(cfg.get_value("classes", cid, 1)), 1, MAX_CLASS_RANK)
	return {
		"best_time": float(cfg.get_value("records", "best_time", 0.0)),
		"best_kills": int(cfg.get_value("records", "best_kills", 0)),
		"best_level": int(cfg.get_value("records", "best_level", 1)),
		"best_stage": maxi(1, int(cfg.get_value("records", "best_stage", 1))),
		"muted": bool(cfg.get_value("settings", "muted", false)),
		"music_muted": bool(cfg.get_value("settings", "music_muted", false)),
		"gold": maxi(0, int(cfg.get_value("progress", "gold", 60))),
		"selected_class": str(cfg.get_value("progress", "selected_class", "elf")),
		"class_ranks": ranks,
	}


static func save_records(data: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_time", float(data.get("best_time", 0.0)))
	cfg.set_value("records", "best_kills", int(data.get("best_kills", 0)))
	cfg.set_value("records", "best_level", int(data.get("best_level", 1)))
	cfg.set_value("records", "best_stage", int(data.get("best_stage", 1)))
	cfg.set_value("settings", "muted", bool(data.get("muted", false)))
	cfg.set_value("settings", "music_muted", bool(data.get("music_muted", false)))
	cfg.set_value("progress", "gold", int(data.get("gold", 0)))
	cfg.set_value("progress", "selected_class", str(data.get("selected_class", "elf")))
	var ranks: Dictionary = data.get("class_ranks", default_ranks())
	for c in CLASSES:
		var cid: String = c["id"]
		cfg.set_value("classes", cid, int(ranks.get(cid, 1)))
	cfg.save(SAVE_PATH)
