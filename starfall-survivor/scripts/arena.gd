class_name Arena
extends Node2D

signal hud_updated(stats: Dictionary)
signal level_up_ready(new_level: int, choices: Array)
signal chest_loot_ready(is_boss: bool, choices: Array)
signal stage_changed(stage_num: int, biome_name: String)
signal game_over(stats: Dictionary)

enum Mode { TITLE, PLAYING, PAUSED, LEVEL_UP, GAME_OVER }

const MAP_W := 34
const MAP_H := 34
const TILE_SIZE := 64.0
const SPRITE_SCALE := 3.4

const ENEMY_TYPES := {
	"goblin": {
		"sprite": "goblin",
		"scale": 3.0,
		"radius": 18.0,
		"hp": 22.0,
		"speed": 114.0,
		"damage": 10.0,
		"xp": 1,
		"gold_chance": 0.32,
		"gold_val": 4,
		"color": Color("#7be05e"),
	},
	"skeleton": {
		"sprite": "skeleton",
		"scale": 3.2,
		"radius": 18.0,
		"hp": 34.0,
		"speed": 144.0,
		"damage": 13.0,
		"xp": 2,
		"gold_chance": 0.4,
		"gold_val": 6,
		"color": Color("#fff8e7"),
	},
	"orc": {
		"sprite": "orc",
		"scale": 4.2,
		"radius": 28.0,
		"hp": 110.0,
		"speed": 74.0,
		"damage": 22.0,
		"xp": 5,
		"gold_chance": 0.9,
		"gold_val": 12,
		"color": Color("#e06848"),
	},
	"wraith": {
		"sprite": "wraith",
		"scale": 3.4,
		"radius": 20.0,
		"hp": 54.0,
		"speed": 158.0,
		"damage": 16.0,
		"xp": 3,
		"gold_chance": 0.55,
		"gold_val": 8,
		"color": Color("#a864ff"),
	},
}

var sound_fx: SoundFX = null
var joystick: TouchJoystick = null
var net_manager: NetManager = null

var _net_state_timer: float = 0.0

var mode: Mode = Mode.TITLE

# Level / Map state
var stage: int = 1
var biome_idx: int = 0
var biome_name: String = "Whispering Woods"
var map_grid: PackedByteArray = PackedByteArray() # 0=wall, 1=floor
var explored: PackedByteArray = PackedByteArray() # 0=hidden, 1=seen
var rooms: Array[Rect2i] = []
var boss_room_center: Vector2 = Vector2.ZERO
var boss_alive: bool = false
var boss_name: String = ""
var boss_hp: float = 0.0
var boss_max_hp: float = 1.0
var boss_engaged: bool = false
var portal_active: bool = false
var portal_pos: Vector2 = Vector2.ZERO
var stage_banner_timer: float = 0.0

# Active class state
var current_class_id: String = "elf"
var current_class_rank: int = 1
var projectile_sprite: String = "arrow"
var player_accent: Color = Color("#48c768")
var ability_name: String = "Arrow Rain"
var ability_cd_max: float = 5.5
var ability_cd_left: float = 0.0

# Manual input state
var attack_held: bool = false

# Player state
var player_pos: Vector2 = Vector2.ZERO
var player_vel: Vector2 = Vector2.ZERO
var dash_vel: Vector2 = Vector2.ZERO
var dash_timer: float = 0.0
var facing_left: bool = false
var aim_angle: float = 0.0
var hp: float = 100.0
var max_hp: float = 100.0
var invuln_timer: float = 0.0
var player_hit_flash: float = 0.0
var move_speed: float = 260.0
var player_radius: float = 18.0
var magnet_radius: float = 130.0
var crit_chance: float = 0.14
var walk_anim: float = 0.0

# Progression
var elapsed: float = 0.0
var level: int = 1
var xp: int = 0
var xp_to_next: int = 6
var kills: int = 0
var run_gold: int = 0
var upgrades: Dictionary = {}

# Weapon stats
var fire_cooldown: float = 0.0
var fire_interval: float = 0.34
var projectile_damage: float = 20.0
var projectile_count: int = 1
var projectile_pierce: int = 0
var projectile_speed: float = 800.0
var attack_range: float = 540.0
var orbit_angle: float = 0.0
var orbit_count: int = 0

# Juice / spawns
var screen_shake: float = 0.0
var hud_emit_timer: float = 0.0
var title_drift_time: float = 0.0
var next_entity_id: int = 1
var ambient_spawn_timer: float = 7.0
var stage_clear_cooldown: float = 0.0

# Entities
var enemies: Array[Dictionary] = []
var bullets: Array[Dictionary] = []
var enemy_bullets: Array[Dictionary] = []
var chests: Array[Dictionary] = []
var gems: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var hearts: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var float_texts: Array[Dictionary] = []
var novas: Array[Dictionary] = []

var _font: Font = null


func _ready() -> void:
	_font = ThemeDB.fallback_font
	map_grid.resize(MAP_W * MAP_H)
	explored.resize(MAP_W * MAP_H)
	reset_to_title()


func reset_to_title() -> void:
	mode = Mode.TITLE
	_clear_entities()
	attack_held = false
	biome_idx = 0
	title_drift_time = 0.0
	if joystick != null:
		joystick.enabled = false
	queue_redraw()


func preview_class(class_id: String, rank: int) -> void:
	current_class_id = class_id
	current_class_rank = rank
	var stats := GameData.get_class_stats(class_id, rank)
	player_accent = stats["color"]
	projectile_sprite = str(stats["projectile"])
	queue_redraw()


func start_run(class_id: String, class_rank: int) -> void:
	mode = Mode.PLAYING
	current_class_id = class_id
	current_class_rank = class_rank

	var cstats := GameData.get_class_stats(class_id, class_rank)
	player_accent = cstats["color"]
	projectile_sprite = str(cstats["projectile"])
	ability_name = str(cstats["ability_name"])
	ability_cd_max = float(cstats["ability_cd"])
	ability_cd_left = 0.0

	hp = float(cstats["hp"])
	max_hp = hp
	invuln_timer = 0.0
	player_hit_flash = 0.0
	move_speed = float(cstats["speed"])
	magnet_radius = float(cstats["magnet"])
	crit_chance = float(cstats["crit"])
	dash_timer = 0.0
	dash_vel = Vector2.ZERO
	attack_held = false

	elapsed = 0.0
	level = 1
	xp = 0
	xp_to_next = 6
	kills = 0
	run_gold = 0
	stage = 1
	upgrades.clear()

	fire_cooldown = 0.0
	fire_interval = float(cstats["fire_interval"])
	projectile_damage = float(cstats["damage"])
	projectile_count = int(cstats["projectiles"])
	projectile_pierce = int(cstats["pierce"])
	projectile_speed = float(cstats["projectile_speed"])
	orbit_angle = 0.0
	orbit_count = int(cstats["orbits"])

	_generate_stage(stage)

	if joystick != null:
		joystick.reset()
		joystick.enabled = true

	_emit_hud()
	queue_redraw()


func _generate_stage(stage_num: int) -> void:
	_clear_entities()
	stage = stage_num
	var biome := GameData.get_biome_for_stage(stage_num)
	biome_idx = int(biome["index"])
	biome_name = str(biome["name"])
	boss_name = str(biome["boss_name"])
	portal_active = false
	boss_engaged = false
	boss_alive = false
	stage_clear_cooldown = 0.0
	ambient_spawn_timer = 8.0
	stage_banner_timer = 2.6

	map_grid.fill(0)
	explored.fill(0)
	rooms.clear()

	# Hand-tuned connected multi-room layout so every level is fun & guaranteed solvable
	# Room 0: Spawn Room (bottom-left)
	var r_spawn := Rect2i(3, 23, 7, 7)
	# Room 1..4: Exploration / Combat / Chest rooms
	var r_west := Rect2i(3, 12, 7, 7)
	var r_mid := Rect2i(13, 15, 8, 8)
	var r_south := Rect2i(14, 25, 8, 6)
	var r_north := Rect2i(13, 3, 8, 7)
	# Room 5: Boss Arena (top-right, largest chamber!)
	var r_boss := Rect2i(23, 3, 8, 9)
	# Room 6: East Treasure Alcove
	var r_east := Rect2i(24, 17, 7, 7)

	var layout := [r_spawn, r_west, r_mid, r_south, r_north, r_boss, r_east]
	for r in layout:
		rooms.append(r)
		_carve_room(r)

	# Connect rooms with generous 3-tile wide corridors (plus loops for exploration!)
	_carve_corridor(_room_center(r_spawn), _room_center(r_west))
	_carve_corridor(_room_center(r_spawn), _room_center(r_south))
	_carve_corridor(_room_center(r_west), _room_center(r_mid))
	_carve_corridor(_room_center(r_south), _room_center(r_mid))
	_carve_corridor(_room_center(r_mid), _room_center(r_north))
	_carve_corridor(_room_center(r_mid), _room_center(r_east))
	_carve_corridor(_room_center(r_north), _room_center(r_boss))
	_carve_corridor(_room_center(r_east), _room_center(r_boss))

	# Place player safely in spawn room
	player_pos = _tile_to_world(_room_center(r_spawn))
	player_vel = Vector2.ZERO
	_reveal_around(player_pos, 5)

	# Place starter goblin/enemy scouts just outside spawn so action starts quick
	var enemy_pool: Array = biome["enemies"]
	var combat_rooms := [r_west, r_mid, r_south, r_north, r_east]
	var scale_mult := 1.0 + float(stage_num - 1) * 0.28

	for idx in range(combat_rooms.size()):
		var rm: Rect2i = combat_rooms[idx]
		var rc := _tile_to_world(_room_center(rm))
		var count := 4 + mini(stage_num, 4)
		for i in range(count):
			var etype: String = str(enemy_pool[randi() % enemy_pool.size()])
			var offset := Vector2(randf_range(-110.0, 110.0), randf_range(-95.0, 95.0))
			_spawn_enemy_at(etype, rc + offset, scale_mult)

	# Place Treasure Chests in 3 exploration rooms!
	var chest_rooms := [r_west, r_south, r_east]
	for crm in chest_rooms:
		var cp := _tile_to_world(_room_center(crm))
		chests.append({
			"pos": cp,
			"opened": false,
			"is_boss": false,
		})

	# Place Stage Boss in Boss Arena!
	boss_room_center = _tile_to_world(_room_center(r_boss))
	var b_hp := float(biome["boss_hp"]) * (1.0 + float(stage_num - 1) * 0.42)
	var b_dmg := float(biome["boss_damage"]) * (1.0 + float(stage_num - 1) * 0.16)
	boss_max_hp = b_hp
	boss_hp = b_hp
	boss_alive = true
	enemies.append({
		"id": next_entity_id,
		"type": "boss",
		"boss_id": str(biome["boss_id"]),
		"sprite": str(biome["boss_id"]),
		"scale": 5.4,
		"pos": boss_room_center,
		"vel": Vector2.ZERO,
		"radius": 38.0,
		"hp": b_hp,
		"max_hp": b_hp,
		"speed": float(biome["boss_speed"]),
		"damage": b_dmg,
		"xp": 18,
		"gold_chance": 1.0,
		"gold_val": 40 + stage_num * 15,
		"color": biome["accent"],
		"flash": 0.0,
		"phase": 0.0,
		"orbit_cd": 0.0,
		"ai_timer": 2.4,
	})
	next_entity_id += 1

	stage_changed.emit(stage, biome_name)


func _carve_room(r: Rect2i) -> void:
	for y in range(r.position.y, r.position.y + r.size.y):
		for x in range(r.position.x, r.position.x + r.size.x):
			if x > 0 and x < MAP_W - 1 and y > 0 and y < MAP_H - 1:
				map_grid[y * MAP_W + x] = 1


func _carve_corridor(a: Vector2i, b: Vector2i) -> void:
	var x := a.x
	var y := a.y
	while x != b.x:
		for dy in range(-1, 2):
			if y + dy > 0 and y + dy < MAP_H - 1:
				map_grid[(y + dy) * MAP_W + x] = 1
		x += 1 if b.x > x else -1
	while y != b.y:
		for dx in range(-1, 2):
			if x + dx > 0 and x + dx < MAP_W - 1:
				map_grid[y * MAP_W + (x + dx)] = 1
		y += 1 if b.y > y else -1


func _room_center(r: Rect2i) -> Vector2i:
	return Vector2i(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2)


func _tile_to_world(t: Vector2i) -> Vector2:
	return Vector2((float(t.x) + 0.5) * TILE_SIZE, (float(t.y) + 0.5) * TILE_SIZE)


func _world_to_tile(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / TILE_SIZE)), int(floor(p.y / TILE_SIZE)))


func _is_floor_tile(tx: int, ty: int) -> bool:
	if tx < 0 or ty < 0 or tx >= MAP_W or ty >= MAP_H:
		return false
	return map_grid[ty * MAP_W + tx] == 1


func _move_with_walls(pos: Vector2, delta_move: Vector2, radius: float) -> Vector2:
	var next_x := Vector2(pos.x + delta_move.x, pos.y)
	if not _collides_wall(next_x, radius):
		pos.x = next_x.x
	var next_y := Vector2(pos.x, pos.y + delta_move.y)
	if not _collides_wall(next_y, radius):
		pos.y = next_y.y
	return pos


func _collides_wall(p: Vector2, r: float) -> bool:
	var pts := [
		Vector2(p.x - r, p.y - r),
		Vector2(p.x + r, p.y - r),
		Vector2(p.x - r, p.y + r),
		Vector2(p.x + r, p.y + r),
	]
	for pt in pts:
		var t := _world_to_tile(pt)
		if not _is_floor_tile(t.x, t.y):
			return true
	return false


func _reveal_around(world_pos: Vector2, tile_radius: int) -> void:
	var c := _world_to_tile(world_pos)
	for dy in range(-tile_radius, tile_radius + 1):
		for dx in range(-tile_radius, tile_radius + 1):
			var tx := c.x + dx
			var ty := c.y + dy
			if tx >= 0 and ty >= 0 and tx < MAP_W and ty < MAP_H:
				explored[ty * MAP_W + tx] = 1


func set_paused(paused: bool) -> void:
	if paused and mode == Mode.PLAYING:
		mode = Mode.PAUSED
		attack_held = false
		if joystick != null:
			joystick.enabled = false
	elif not paused and mode == Mode.PAUSED:
		mode = Mode.PLAYING
		if joystick != null:
			joystick.enabled = true


func set_attack_held(held: bool) -> void:
	attack_held = held


func trigger_ability() -> void:
	if mode != Mode.PLAYING or ability_cd_left > 0.0:
		return
	ability_cd_left = ability_cd_max
	screen_shake = maxf(screen_shake, 7.0)
	if sound_fx != null:
		sound_fx.play_ability()
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(30)
	if net_manager != null and net_manager.connected:
		net_manager.send_msg({"type": "ability", "x": player_pos.x, "y": player_pos.y, "class_id": current_class_id})

	var dir := Vector2.from_angle(aim_angle)
	match current_class_id:
		"elf":
			# Arrow Rain: 10 piercing arrows in a circle
			for i in range(10):
				var a := aim_angle + TAU * float(i) / 10.0
				_spawn_bullet(player_pos, a, projectile_damage * 1.4, 2, "arrow", 820.0)
			_spawn_burst(player_pos, Color("#6fe885"), 16, 200.0)
		"dwarf":
			# Whirlwind: giant crimson shockwave + strong knockback
			novas.append({
				"pos": player_pos, "radius": 24.0, "max_radius": 230.0,
				"damage": projectile_damage * 2.8, "hit_ids": {}, "alpha": 1.0,
				"color": Color("#e05548"),
			})
			_spawn_burst(player_pos, Color("#ffc278"), 18, 220.0)
		"knight":
			# Shield Charge: invulnerable dash + 3 steel slash waves
			invuln_timer = maxf(invuln_timer, 0.55)
			dash_vel = dir * 760.0
			dash_timer = 0.22
			for off in [-0.24, 0.0, 0.24]:
				_spawn_bullet(player_pos, aim_angle + off, projectile_damage * 1.7, 2, "slash", 780.0)
			_spawn_burst(player_pos, Color("#9ec8ff"), 14, 180.0)
		"mage":
			# Meteor Nova: huge arcane blast ring
			novas.append({
				"pos": player_pos, "radius": 28.0, "max_radius": 295.0,
				"damage": projectile_damage * 3.1, "hit_ids": {}, "alpha": 1.0,
				"color": Color("#c278ff"),
			})
			_spawn_burst(player_pos, Color("#44d6ff"), 22, 240.0)
		"rogue":
			# Shadow Step: quick blink + 8 critting daggers
			invuln_timer = maxf(invuln_timer, 0.45)
			dash_vel = dir * 820.0
			dash_timer = 0.16
			for i in range(8):
				var a := aim_angle + TAU * float(i) / 8.0
				_spawn_bullet(player_pos, a, projectile_damage * 1.9, 1, "dagger", 900.0)
			_spawn_burst(player_pos, Color("#d94c7a"), 18, 210.0)
		"paladin":
			# Sacred Light: heal 35 HP + golden holy nova
			hp = minf(max_hp, hp + 35.0)
			_spawn_float_text(player_pos + Vector2(0, -34), "+35 HP", Color("#6fe885"))
			if sound_fx != null:
				sound_fx.play_heal()
			novas.append({
				"pos": player_pos, "radius": 26.0, "max_radius": 250.0,
				"damage": projectile_damage * 2.4, "hit_ids": {}, "alpha": 1.0,
				"color": Color("#f7c844"),
			})
			_spawn_burst(player_pos, Color("#ffe999"), 20, 210.0)

	_emit_hud()


func apply_upgrade(upgrade_id: String) -> void:
	var new_lvl := int(upgrades.get(upgrade_id, 0)) + 1
	upgrades[upgrade_id] = new_lvl

	match upgrade_id:
		"rapid_fire":
			fire_interval = maxf(0.11, fire_interval * 0.78)
		"multishot":
			projectile_count += 1
		"heavy_rounds":
			projectile_damage *= 1.30
			projectile_pierce += 1
		"orbit_blades":
			orbit_count += 1
		"cd_reduction":
			ability_cd_max = maxf(1.8, ability_cd_max * 0.84)
			ability_cd_left = minf(ability_cd_left, ability_cd_max)
		"magnet_field":
			magnet_radius *= 1.45
		"thrusters":
			move_speed *= 1.12
		"vitality":
			max_hp += 25.0
			hp = minf(max_hp, hp + 35.0)
		# Rare / Epic / Legendary Chest Loot!
		"rare_volley":
			projectile_count += 1
			move_speed *= 1.15
		"rare_crit":
			crit_chance = minf(0.85, crit_chance + 0.2)
			projectile_damage *= 1.25
		"rare_aegis":
			max_hp += 40.0
			hp = minf(max_hp, hp + 60.0)
		"epic_storm":
			fire_interval = maxf(0.1, fire_interval * 0.75)
			projectile_pierce += 1
		"epic_axes":
			orbit_count += 2
			projectile_damage *= 1.2
		"legendary_crown":
			projectile_count += 1
			projectile_damage *= 1.45
			hp = max_hp

	_spawn_burst(player_pos, Color("#f7c844"), 14, 175.0)
	if mode == Mode.LEVEL_UP:
		mode = Mode.PLAYING
		attack_held = false
		if joystick != null:
			joystick.reset()
			joystick.enabled = true
	_emit_hud()


func get_stats() -> Dictionary:
	return {
		"class_id": current_class_id,
		"class_rank": current_class_rank,
		"stage": stage,
		"biome_name": biome_name,
		"hp": hp,
		"max_hp": max_hp,
		"xp": xp,
		"xp_to_next": xp_to_next,
		"level": level,
		"elapsed": elapsed,
		"kills": kills,
		"run_gold": run_gold,
		"ability_name": ability_name,
		"ability_cd_left": ability_cd_left,
		"ability_cd_max": ability_cd_max,
		"boss_alive": boss_alive,
		"boss_engaged": boss_engaged,
		"boss_name": boss_name,
		"boss_hp": boss_hp,
		"boss_max_hp": boss_max_hp,
		"portal_active": portal_active,
		"upgrades": upgrades,
	}


func get_minimap_data() -> Dictionary:
	var chest_tiles: Array[Vector2i] = []
	for ch in chests:
		if not bool(ch["opened"]):
			chest_tiles.append(_world_to_tile(ch["pos"]))
	var boss_tile := Vector2i(-1, -1)
	if boss_alive:
		for e in enemies:
			if e["type"] == "boss":
				boss_tile = _world_to_tile(e["pos"])
				break
	var portal_tile := Vector2i(-1, -1)
	if portal_active:
		portal_tile = _world_to_tile(portal_pos)
	if net_manager != null:
		for pid: int in net_manager.peers.keys():
			var p: Dictionary = net_manager.peers[pid]
			if p.has("pos"):
				_reveal_around(p["pos"], 2)

	var ally_tiles: Array[Vector2i] = []
	if net_manager != null:
		for pid: int in net_manager.peers.keys():
			var p: Dictionary = net_manager.peers[pid]
			if p.has("pos"):
				ally_tiles.append(_world_to_tile(p["pos"]))
	return {
		"w": MAP_W,
		"h": MAP_H,
		"grid": map_grid,
		"explored": explored,
		"player": _world_to_tile(player_pos),
		"chests": chest_tiles,
		"boss": boss_tile,
		"portal": portal_tile,
		"allies": ally_tiles,
	}


func _clear_entities() -> void:
	enemies.clear()
	bullets.clear()
	enemy_bullets.clear()
	chests.clear()
	gems.clear()
	coins.clear()
	hearts.clear()
	particles.clear()
	float_texts.clear()
	novas.clear()


func _process(delta: float) -> void:
	if mode == Mode.TITLE:
		title_drift_time += delta
		walk_anim += delta * 4.5
		facing_left = cos(title_drift_time * 0.28) < 0.0
		queue_redraw()
		return

	if mode != Mode.PLAYING:
		return

	var dt := minf(delta, 0.05)
	elapsed += dt

	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - dt)
	if player_hit_flash > 0.0:
		player_hit_flash = maxf(0.0, player_hit_flash - dt * 5.0)
	if screen_shake > 0.0:
		screen_shake = maxf(0.0, screen_shake - dt * 36.0)
	if ability_cd_left > 0.0:
		ability_cd_left = maxf(0.0, ability_cd_left - dt)
	if stage_banner_timer > 0.0:
		stage_banner_timer = maxf(0.0, stage_banner_timer - dt)
	if stage_clear_cooldown > 0.0:
		stage_clear_cooldown = maxf(0.0, stage_clear_cooldown - dt)

	_update_player(dt)
	_update_manual_inputs(dt)
	_update_ambient_spawns(dt)
	_update_weapons(dt)
	_update_bullets(dt)
	_update_enemy_bullets(dt)
	_update_novas(dt)
	_update_enemies(dt)
	_update_chests_and_portal()
	_update_pickups(dt)
	_update_particles(dt)
	_update_float_texts(dt)

	hud_emit_timer -= dt
	if hud_emit_timer <= 0.0:
		hud_emit_timer = 0.06
		_emit_hud()

	# Broadcast local player state at ~15 Hz when in co-op
	if net_manager != null and net_manager.connected:
		_net_state_timer -= dt
		if _net_state_timer <= 0.0:
			_net_state_timer = 0.066
			net_manager.send_msg({
				"type": "state",
				"name": net_manager.player_name,
				"x": player_pos.x,
				"y": player_pos.y,
				"class_id": current_class_id,
				"hp": hp,
				"max_hp": max_hp,
				"flip": facing_left,
				"walk": walk_anim,
			})

	queue_redraw()


func _get_input_vector() -> Vector2:
	var vec := Vector2.ZERO
	if joystick != null and joystick.output.length_squared() > 0.001:
		vec = joystick.output
	else:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			vec.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			vec.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			vec.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			vec.y += 1.0
		if vec.length_squared() > 1.0:
			vec = vec.normalized()
	return vec


func _update_manual_inputs(dt: float) -> void:
	# Desktop keybinds for manual Shoot & Ability
	var key_shoot := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_Z)
	var key_skill := Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_K) or Input.is_key_pressed(KEY_X) or Input.is_key_pressed(KEY_SHIFT)
	if key_skill and ability_cd_left <= 0.0:
		trigger_ability()

	if fire_cooldown > 0.0:
		fire_cooldown -= dt

	if (attack_held or key_shoot) and fire_cooldown <= 0.0:
		fire_cooldown = fire_interval
		_fire_volley(aim_angle)


func _update_player(dt: float) -> void:
	var inp := _get_input_vector()
	if dash_timer > 0.0:
		dash_timer -= dt
		player_pos = _move_with_walls(player_pos, dash_vel * dt, player_radius)
		_spawn_burst(player_pos, player_accent, 1, 55.0)
	else:
		var desired_vel := inp * move_speed
		player_vel = player_vel.lerp(desired_vel, clampf(dt * 14.0, 0.0, 1.0))
		player_pos = _move_with_walls(player_pos, player_vel * dt, player_radius)

	if inp.length_squared() > 0.04:
		aim_angle = inp.angle()
		walk_anim += dt * 8.5
		if absf(inp.x) > 0.1:
			facing_left = inp.x < 0.0
	else:
		walk_anim += dt * 2.2
		# Gentle aim assist toward closest visible enemy only when standing still
		var nearest := _find_nearest_enemy(460.0)
		if not nearest.is_empty():
			aim_angle = (Vector2(nearest["pos"]) - player_pos).angle()
			if absf(Vector2(nearest["pos"]).x - player_pos.x) > 12.0:
				facing_left = Vector2(nearest["pos"]).x < player_pos.x

	_reveal_around(player_pos, 4)


func _find_nearest_enemy(max_dist: float) -> Dictionary:
	var best_d2 := max_dist * max_dist
	var best: Dictionary = {}
	for e in enemies:
		var d2 := player_pos.distance_squared_to(e["pos"])
		if d2 < best_d2:
			best_d2 = d2
			best = e
	return best


func _update_ambient_spawns(dt: float) -> void:
	if enemies.size() >= 48:
		return
	ambient_spawn_timer -= dt
	if ambient_spawn_timer > 0.0:
		return
	ambient_spawn_timer = maxf(4.5, 9.0 - float(stage) * 0.7)
	var biome := GameData.get_biome_for_stage(stage)
	var pool: Array = biome["enemies"]
	var etype: String = str(pool[randi() % pool.size()])
	var scale_mult := 1.0 + float(stage - 1) * 0.28
	for attempt in range(8):
		var ang := randf() * TAU
		var dist := randf_range(400.0, 560.0)
		var cand := player_pos + Vector2.from_angle(ang) * dist
		var t := _world_to_tile(cand)
		if _is_floor_tile(t.x, t.y):
			_spawn_enemy_at(etype, cand, scale_mult)
			break


func _spawn_enemy_at(type_key: String, world_pos: Vector2, scale_mult: float) -> void:
	var cfg: Dictionary = ENEMY_TYPES[type_key]
	var e_hp := float(cfg["hp"]) * scale_mult
	enemies.append({
		"id": next_entity_id,
		"type": type_key,
		"sprite": cfg["sprite"],
		"scale": float(cfg["scale"]),
		"pos": world_pos,
		"vel": Vector2.ZERO,
		"radius": float(cfg["radius"]),
		"hp": e_hp,
		"max_hp": e_hp,
		"speed": float(cfg["speed"]) * (1.0 + minf(float(stage - 1) * 0.08, 0.35)),
		"damage": float(cfg["damage"]) * (1.0 + float(stage - 1) * 0.14),
		"xp": int(cfg["xp"]),
		"gold_chance": float(cfg["gold_chance"]),
		"gold_val": int(cfg["gold_val"]),
		"color": cfg["color"],
		"flash": 0.0,
		"phase": randf() * TAU,
		"orbit_cd": 0.0,
	})
	next_entity_id += 1


func _update_weapons(dt: float) -> void:
	# Orbiting Battleaxes / Hammers
	if orbit_count > 0:
		orbit_angle += dt * (3.1 + float(orbit_count) * 0.22)
		var orbit_radius := 98.0
		var blade_radius := 18.0
		var blade_dmg := 18.0 + float(orbit_count) * 6.0 + float(current_class_rank - 1) * 3.0
		for i in range(orbit_count):
			var a := orbit_angle + TAU * float(i) / float(orbit_count)
			var orb_pos := player_pos + Vector2.from_angle(a) * orbit_radius
			for e in enemies:
				if float(e["orbit_cd"]) > 0.0:
					continue
				var r := blade_radius + float(e["radius"])
				if orb_pos.distance_squared_to(e["pos"]) <= r * r:
					e["orbit_cd"] = 0.28
					_damage_enemy(e, blade_dmg, (Vector2(e["pos"]) - player_pos).normalized() * 140.0)


func _fire_volley(base_angle: float) -> void:
	var spread_step := 0.15
	var start_offset := -spread_step * float(projectile_count - 1) * 0.5
	var muzzle := player_pos + Vector2.from_angle(base_angle) * 20.0
	for i in range(projectile_count):
		var a := base_angle + start_offset + spread_step * float(i)
		_spawn_bullet(muzzle, a, projectile_damage, projectile_pierce, projectile_sprite, projectile_speed)
	_spawn_burst(muzzle, player_accent, 2, 85.0)
	if sound_fx != null:
		sound_fx.play_shoot()
	if net_manager != null and net_manager.connected:
		net_manager.send_msg({
			"type": "shoot", "x": muzzle.x, "y": muzzle.y, "angle": base_angle,
			"count": projectile_count, "dmg": projectile_damage, "pierce": projectile_pierce,
			"sprite": projectile_sprite, "spd": projectile_speed,
		})


func apply_remote_shoot(msg: Dictionary) -> void:
	if mode != Mode.PLAYING:
		return
	var pos := Vector2(float(msg.get("x", 0.0)), float(msg.get("y", 0.0)))
	var base_a := float(msg.get("angle", 0.0))
	var cnt := int(msg.get("count", 1))
	var dmg := float(msg.get("dmg", 18.0))
	var pierce := int(msg.get("pierce", 0))
	var spr := str(msg.get("sprite", "arrow"))
	var spd := float(msg.get("spd", 750.0))
	var step := 0.15
	var off0 := -step * float(cnt - 1) * 0.5
	for i in range(cnt):
		_spawn_bullet(pos, base_a + off0 + step * float(i), dmg, pierce, spr, spd)


func apply_remote_ability(msg: Dictionary) -> void:
	if mode != Mode.PLAYING:
		return
	var pos := Vector2(float(msg.get("x", 0.0)), float(msg.get("y", 0.0)))
	var cid := str(msg.get("class_id", "elf"))
	var col := Color("#4ef28a")
	if cid == "mage":
		col = Color("#c278ff")
	elif cid == "dwarf":
		col = Color("#e05548")
	elif cid == "paladin":
		col = Color("#f7c844")
	_spawn_burst(pos, col, 16, 200.0)


func apply_remote_boss_hp(new_hp: float) -> void:
	if not boss_alive:
		return
	boss_hp = minf(boss_hp, new_hp)
	boss_engaged = true
	for e in enemies:
		if e["type"] == "boss":
			e["hp"] = boss_hp
			if boss_hp <= 0.0:
				_kill_enemy(e)
			break


func apply_remote_chest_open(idx: int) -> void:
	if idx >= 0 and idx < chests.size() and not bool(chests[idx]["opened"]):
		chests[idx]["opened"] = true
		_spawn_burst(chests[idx]["pos"], Color("#f7c844"), 14, 175.0)
		var bonus := 20 + stage * 8
		run_gold += bonus
		_spawn_float_text(Vector2(chests[idx]["pos"]) + Vector2(0, -24), "+%dG!" % bonus, Color("#f7c844"))


func sync_stage_from_host(stage_num: int) -> void:
	if stage_num != stage:
		hp = minf(max_hp, hp + max_hp * 0.35)
		_generate_stage(stage_num)
		_emit_hud()


func _spawn_bullet(pos: Vector2, angle: float, dmg: float, pierce: int, spr: String, spd: float) -> void:
	var is_crit := randf() < crit_chance
	bullets.append({
		"pos": pos,
		"vel": Vector2.from_angle(angle) * spd,
		"angle": angle,
		"spin": 0.0,
		"sprite": spr,
		"radius": 11.0 if spr == "slash" or spr == "axe" or spr == "hammer" else 8.5,
		"damage": dmg * (1.8 if is_crit else 1.0),
		"is_crit": is_crit,
		"pierce": pierce,
		"life": 1.05,
		"hit_ids": {},
	})


func _update_bullets(dt: float) -> void:
	var i := bullets.size() - 1
	while i >= 0:
		var b := bullets[i]
		var next_pos := Vector2(b["pos"]) + Vector2(b["vel"]) * dt
		b["pos"] = next_pos
		b["life"] = float(b["life"]) - dt
		if b["sprite"] == "axe" or b["sprite"] == "hammer":
			b["spin"] = float(b["spin"]) + dt * 16.0

		var t := _world_to_tile(next_pos)
		var remove := float(b["life"]) <= 0.0 or not _is_floor_tile(t.x, t.y)

		if not remove:
			var br: float = float(b["radius"])
			var hit_ids: Dictionary = b["hit_ids"]
			for j in range(enemies.size() - 1, -1, -1):
				var e := enemies[j]
				var eid: int = int(e["id"])
				if hit_ids.has(eid):
					continue
				var r := br + float(e["radius"])
				if next_pos.distance_squared_to(e["pos"]) <= r * r:
					hit_ids[eid] = true
					var knock := Vector2(b["vel"]).normalized() * 120.0
					_damage_enemy(e, float(b["damage"]), knock, bool(b["is_crit"]))
					if int(b["pierce"]) <= 0:
						remove = true
						break
					b["pierce"] = int(b["pierce"]) - 1
		else:
			if not _is_floor_tile(t.x, t.y):
				_spawn_burst(next_pos, Color("#b8ad99"), 3, 70.0)

		if remove:
			bullets.remove_at(i)
		i -= 1


func _update_enemy_bullets(dt: float) -> void:
	var i := enemy_bullets.size() - 1
	while i >= 0:
		var eb := enemy_bullets[i]
		var next_pos := Vector2(eb["pos"]) + Vector2(eb["vel"]) * dt
		eb["pos"] = next_pos
		eb["life"] = float(eb["life"]) - dt
		eb["spin"] = float(eb["spin"]) + dt * 10.0
		var t := _world_to_tile(next_pos)
		var remove := float(eb["life"]) <= 0.0 or not _is_floor_tile(t.x, t.y)
		if not remove and next_pos.distance_to(player_pos) <= player_radius + 10.0:
			_hurt_player(float(eb["damage"]), Vector2(eb["vel"]).normalized())
			remove = true
		if remove:
			enemy_bullets.remove_at(i)
		i -= 1


func _update_novas(dt: float) -> void:
	var i := novas.size() - 1
	while i >= 0:
		var n := novas[i]
		n["pos"] = player_pos
		var max_r: float = float(n["max_radius"])
		n["radius"] = float(n["radius"]) + max_r * dt * 2.5
		n["alpha"] = clampf(1.0 - float(n["radius"]) / max_r, 0.0, 1.0)
		var nr: float = float(n["radius"])
		var hit_ids: Dictionary = n["hit_ids"]
		for j in range(enemies.size() - 1, -1, -1):
			var e := enemies[j]
			var eid: int = int(e["id"])
			if hit_ids.has(eid):
				continue
			if player_pos.distance_to(e["pos"]) <= nr + float(e["radius"]):
				hit_ids[eid] = true
				var dir := (Vector2(e["pos"]) - player_pos).normalized()
				_damage_enemy(e, float(n["damage"]), dir * 260.0)
		if float(n["radius"]) >= max_r:
			novas.remove_at(i)
		i -= 1


func _damage_enemy(e: Dictionary, amount: float, knockback: Vector2, is_crit: bool = false) -> void:
	if float(e["hp"]) <= 0.0:
		return
	e["hp"] = float(e["hp"]) - amount
	e["flash"] = 1.0
	var kb_resist := 0.15 if e["type"] == "boss" else (0.3 if e["type"] == "orc" else 1.0)
	e["vel"] = Vector2(e["vel"]) + knockback * kb_resist

	if e["type"] == "boss":
		boss_hp = maxf(0.0, float(e["hp"]))
		boss_engaged = true
		if net_manager != null and net_manager.connected:
			net_manager.send_msg({"type": "boss_hp", "hp": boss_hp})

	var fcol := Color("#f7c844") if is_crit else Color("#fff8e7")
	var txt := "%d!" % int(round(amount)) if is_crit else str(int(round(amount)))
	_spawn_float_text(Vector2(e["pos"]) + Vector2(randf_range(-10.0, 10.0), -float(e["radius"]) - 8.0), txt, fcol)

	if float(e["hp"]) <= 0.0:
		_kill_enemy(e)
	elif sound_fx != null:
		sound_fx.play_hit()


func _kill_enemy(e: Dictionary) -> void:
	var idx := enemies.find(e)
	if idx != -1:
		enemies.remove_at(idx)
	kills += 1
	var is_boss: bool = e["type"] == "boss"
	var is_heavy: bool = e["type"] == "orc" or is_boss

	_spawn_burst(e["pos"], e["color"], 28 if is_boss else (14 if is_heavy else 8), 250.0 if is_boss else 155.0)
	_spawn_gem(e["pos"], int(e["xp"]))

	if randf() < float(e["gold_chance"]):
		var drops := 5 if is_boss else (2 if is_heavy else 1)
		for d in range(drops):
			_spawn_coin(e["pos"], int(e["gold_val"]) / maxi(1, drops))

	if not is_boss and randf() < 0.08:
		hearts.append({"pos": e["pos"], "phase": randf() * TAU})

	if is_boss:
		boss_alive = false
		boss_hp = 0.0
		screen_shake = maxf(screen_shake, 14.0)
		if sound_fx != null:
			sound_fx.play_boss_die()
		# Drop guaranteed EPIC/LEGENDARY Boss Loot Chest + open Exit Portal!
		chests.append({"pos": e["pos"], "opened": false, "is_boss": true})
		portal_pos = boss_room_center
		if portal_pos.distance_to(e["pos"]) < 65.0:
			portal_pos += Vector2(88, 0)
			var pt := _world_to_tile(portal_pos)
			if not _is_floor_tile(pt.x, pt.y):
				portal_pos = boss_room_center
		portal_active = true
		_spawn_float_text(e["pos"] + Vector2(0, -30), "PORTAL OPEN!", Color("#44d6ff"))
	else:
		if is_heavy:
			screen_shake = maxf(screen_shake, 6.5)
		if sound_fx != null:
			sound_fx.play_enemy_die(is_heavy)


func _update_enemies(dt: float) -> void:
	var count := enemies.size()
	for i in range(count - 1, -1, -1):
		if i >= enemies.size():
			continue
		var e := enemies[i]
		if float(e["flash"]) > 0.0:
			e["flash"] = maxf(0.0, float(e["flash"]) - dt * 7.5)
		if float(e["orbit_cd"]) > 0.0:
			e["orbit_cd"] = maxf(0.0, float(e["orbit_cd"]) - dt)

		var pos: Vector2 = e["pos"]
		var to_player := player_pos - pos
		var dist := to_player.length()

		# Enemies stay in their rooms until player gets within aggro range
		var aggro_range := 660.0 if e["type"] == "boss" else 520.0
		if e["type"] == "boss" and dist < 560.0:
			boss_engaged = true
		if dist > aggro_range and not (e["type"] == "boss" and boss_engaged):
			continue

		var dir := to_player / maxf(dist, 0.001)
		if e["type"] == "skeleton" or e["type"] == "wraith":
			var phase := float(e["phase"]) + elapsed * 4.2
			var perp := Vector2(-dir.y, dir.x)
			dir = (dir + perp * sin(phase) * 0.42).normalized()

		# Boss Special Attacks!
		if e["type"] == "boss":
			e["ai_timer"] = float(e["ai_timer"]) - dt
			if float(e["ai_timer"]) <= 0.0:
				var bid := str(e["boss_id"])
				if bid == "boss_reaper":
					e["ai_timer"] = 2.6
					var base_a := to_player.angle()
					for off in [-0.28, 0.0, 0.28]:
						enemy_bullets.append({
							"pos": pos, "vel": Vector2.from_angle(base_a + off) * 320.0,
							"damage": float(e["damage"]) * 0.75, "life": 2.2, "spin": 0.0,
						})
				elif bid == "boss_goblin":
					e["ai_timer"] = 4.2
					e["vel"] = dir * 320.0
					if enemies.size() < 40:
						_spawn_enemy_at("goblin", pos + Vector2(randf_range(-50, 50), randf_range(-50, 50)), 1.0)
				else: # Iron Overlord
					e["ai_timer"] = 3.2
					e["vel"] = dir * 280.0
					for k in range(6):
						var a := TAU * float(k) / 6.0
						enemy_bullets.append({
							"pos": pos, "vel": Vector2.from_angle(a) * 260.0,
							"damage": float(e["damage"]) * 0.7, "life": 1.8, "spin": 0.0,
						})

		var move_vel := dir * float(e["speed"])
		var vel: Vector2 = Vector2(e["vel"]).lerp(move_vel, clampf(dt * 7.0, 0.0, 1.0))

		var next_pos := _move_with_walls(pos, vel * dt, float(e["radius"]) * 0.75)
		e["pos"] = next_pos
		e["vel"] = vel

		var hit_r := player_radius + float(e["radius"]) - 4.0
		if next_pos.distance_squared_to(player_pos) <= hit_r * hit_r:
			_hurt_player(float(e["damage"]), (player_pos - next_pos).normalized())


func _update_chests_and_portal() -> void:
	for idx in range(chests.size()):
		var ch: Dictionary = chests[idx]
		if bool(ch["opened"]):
			continue
		if player_pos.distance_to(ch["pos"]) <= 54.0:
			ch["opened"] = true
			if net_manager != null and net_manager.connected:
				net_manager.send_msg({"type": "chest_open", "index": idx})
			var is_boss_chest := bool(ch["is_boss"])
			var bonus_gold := (45 + stage * 20) if is_boss_chest else (20 + stage * 8)
			run_gold += bonus_gold
			_spawn_burst(ch["pos"], Color("#f7c844"), 20 if is_boss_chest else 14, 190.0)
			_spawn_float_text(Vector2(ch["pos"]) + Vector2(0, -24), "+%dG!" % bonus_gold, Color("#f7c844"))
			if sound_fx != null:
				sound_fx.play_chest()
			mode = Mode.LEVEL_UP
			attack_held = false
			if joystick != null:
				joystick.enabled = false
			_emit_hud()
			var picks := GameData.roll_chest_loot(is_boss_chest, 3)
			chest_loot_ready.emit(is_boss_chest, picks)
			return

	if portal_active and stage_clear_cooldown <= 0.0 and player_pos.distance_to(portal_pos) <= 50.0:
		if sound_fx != null:
			sound_fx.play_portal()
		hp = minf(max_hp, hp + max_hp * 0.35)
		_generate_stage(stage + 1)
		if net_manager != null and net_manager.connected:
			net_manager.send_msg({"type": "next_stage", "stage": stage})
		_emit_hud()


func _hurt_player(amount: float, push_dir: Vector2) -> void:
	if invuln_timer > 0.0 or mode != Mode.PLAYING:
		return
	hp = maxf(0.0, hp - amount)
	invuln_timer = 0.65
	player_hit_flash = 1.0
	screen_shake = maxf(screen_shake, 11.0)
	player_vel += push_dir * 220.0
	_spawn_burst(player_pos, Color("#d93b44"), 12, 185.0)
	if sound_fx != null:
		sound_fx.play_player_hit()
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(45)

	if hp <= 0.0:
		run_gold += int(elapsed * 0.5) + (stage - 1) * 20
		mode = Mode.GAME_OVER
		attack_held = false
		if joystick != null:
			joystick.enabled = false
		if sound_fx != null:
			sound_fx.play_game_over()
		_emit_hud()
		game_over.emit(get_stats())
	else:
		_emit_hud()


func _spawn_gem(pos: Vector2, value: int) -> void:
	var spr := "gem_purple" if value >= 6 else ("gem_gold" if value >= 2 else "gem_cyan")
	gems.append({
		"pos": pos + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)),
		"value": value,
		"sprite": spr,
		"magnetized": false,
		"speed": 90.0,
		"phase": randf() * TAU,
	})


func _spawn_coin(pos: Vector2, value: int) -> void:
	coins.append({
		"pos": pos + Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0)),
		"value": maxi(1, value),
		"magnetized": false,
		"speed": 90.0,
		"phase": randf() * TAU,
	})


func _update_pickups(dt: float) -> void:
	var leveled := false
	var i := gems.size() - 1
	while i >= 0:
		var g := gems[i]
		var gpos: Vector2 = g["pos"]
		if gpos.distance_to(player_pos) <= magnet_radius:
			g["magnetized"] = true
		if bool(g["magnetized"]):
			g["speed"] = minf(620.0, float(g["speed"]) + dt * 980.0)
			gpos += (player_pos - gpos).normalized() * float(g["speed"]) * dt
			g["pos"] = gpos
		if gpos.distance_to(player_pos) <= player_radius + 14.0:
			xp += int(g["value"])
			gems.remove_at(i)
			if sound_fx != null:
				sound_fx.play_xp()
			if xp >= xp_to_next:
				leveled = true
		i -= 1

	var j := coins.size() - 1
	while j >= 0:
		var c := coins[j]
		var cpos: Vector2 = c["pos"]
		if cpos.distance_to(player_pos) <= magnet_radius * 1.1:
			c["magnetized"] = true
		if bool(c["magnetized"]):
			c["speed"] = minf(640.0, float(c["speed"]) + dt * 1020.0)
			cpos += (player_pos - cpos).normalized() * float(c["speed"]) * dt
			c["pos"] = cpos
		if cpos.distance_to(player_pos) <= player_radius + 14.0:
			var val := int(c["value"])
			run_gold += val
			_spawn_float_text(cpos + Vector2(0, -10), "+%dG" % val, Color("#f7c844"))
			coins.remove_at(j)
			if sound_fx != null:
				sound_fx.play_coin()
		j -= 1

	var k := hearts.size() - 1
	while k >= 0:
		var h := hearts[k]
		if Vector2(h["pos"]).distance_to(player_pos) <= player_radius + 20.0:
			var heal := roundf(max_hp * 0.25)
			hp = minf(max_hp, hp + heal)
			_spawn_float_text(player_pos + Vector2(0, -28), "+%d HP" % int(heal), Color("#6fe885"))
			if sound_fx != null:
				sound_fx.play_heal()
			hearts.remove_at(k)
		k -= 1

	if leveled and mode == Mode.PLAYING:
		_trigger_level_up()


func _trigger_level_up() -> void:
	xp -= xp_to_next
	level += 1
	xp_to_next = int(round(float(xp_to_next) * 1.32)) + 3
	mode = Mode.LEVEL_UP
	attack_held = false
	if joystick != null:
		joystick.enabled = false
	if sound_fx != null:
		sound_fx.play_level_up()
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(25)
	_emit_hud()
	var choices := GameData.roll_upgrades(upgrades, 3)
	level_up_ready.emit(level, choices)


func _spawn_burst(pos: Vector2, color: Color, count: int, max_speed: float) -> void:
	if particles.size() > 160:
		return
	for i in range(count):
		var a := randf() * TAU
		var sp := randf_range(max_speed * 0.25, max_speed)
		var life := randf_range(0.18, 0.42)
		particles.append({
			"pos": pos, "vel": Vector2.from_angle(a) * sp, "color": color,
			"size": float(randi_range(4, 9)), "life": life, "max_life": life,
		})


func _update_particles(dt: float) -> void:
	var i := particles.size() - 1
	while i >= 0:
		var p := particles[i]
		p["pos"] = Vector2(p["pos"]) + Vector2(p["vel"]) * dt
		p["vel"] = Vector2(p["vel"]) * maxf(0.0, 1.0 - dt * 5.0)
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			particles.remove_at(i)
		i -= 1


func _spawn_float_text(pos: Vector2, text: String, color: Color) -> void:
	if float_texts.size() > 28:
		float_texts.pop_front()
	float_texts.append({
		"pos": pos, "text": text, "color": color, "life": 0.55, "max_life": 0.55,
	})


func _update_float_texts(dt: float) -> void:
	var i := float_texts.size() - 1
	while i >= 0:
		var ft := float_texts[i]
		ft["pos"] = Vector2(ft["pos"]) + Vector2(0.0, -48.0 * dt)
		ft["life"] = float(ft["life"]) - dt
		if float(ft["life"]) <= 0.0:
			float_texts.remove_at(i)
		i -= 1


func _emit_hud() -> void:
	hud_updated.emit(get_stats())


func _tile_variant(tx: int, ty: int) -> int:
	var h := absi((tx * 73856093) ^ (ty * 19349663)) % 100
	if h < 62:
		return 0
	elif h < 84:
		return 1
	return 2


func _draw() -> void:
	var vp := get_viewport_rect().size
	var shake_off := Vector2.ZERO
	if screen_shake > 0.1:
		shake_off = Vector2(randf_range(-screen_shake, screen_shake), randf_range(-screen_shake, screen_shake))
	var center := vp * 0.5 + shake_off

	if mode == Mode.TITLE:
		# Cozy animated meadow background behind Hero Select
		var drift := Vector2(sin(title_drift_time * 0.25) * 40.0, -title_drift_time * 22.0)
		var min_tx := int(floor((drift.x - vp.x * 0.5) / TILE_SIZE)) - 1
		var max_tx := int(floor((drift.x + vp.x * 0.5) / TILE_SIZE)) + 1
		var min_ty := int(floor((drift.y - vp.y * 0.5) / TILE_SIZE)) - 1
		var max_ty := int(floor((drift.y + vp.y * 0.5) / TILE_SIZE)) + 1
		var cam := vp * 0.5 - drift
		for ty in range(min_ty, max_ty + 1):
			for tx in range(min_tx, max_tx + 1):
				var tile := PixelArt.get_biome_tile(0, "floor", _tile_variant(tx, ty))
				draw_texture_rect(tile, Rect2(Vector2(tx * TILE_SIZE, ty * TILE_SIZE) + cam, Vector2(TILE_SIZE, TILE_SIZE)), false)
		return

	var cam_offset := center - player_pos

	# Visible dungeon/biome tilemap
	draw_rect(Rect2(Vector2.ZERO, vp), Color("#140f1c"))
	var min_tx := maxi(0, int(floor((player_pos.x - vp.x * 0.5) / TILE_SIZE)) - 1)
	var max_tx := mini(MAP_W - 1, int(floor((player_pos.x + vp.x * 0.5) / TILE_SIZE)) + 1)
	var min_ty := maxi(0, int(floor((player_pos.y - vp.y * 0.5) / TILE_SIZE)) - 1)
	var max_ty := mini(MAP_H - 1, int(floor((player_pos.y + vp.y * 0.5) / TILE_SIZE)) + 1)
	for ty in range(min_ty, max_ty + 1):
		for tx in range(min_tx, max_tx + 1):
			var is_fl := map_grid[ty * MAP_W + tx] == 1
			var v := _tile_variant(tx, ty)
			var tile := PixelArt.get_biome_tile(biome_idx, "floor" if is_fl else "wall", v if is_fl else (v % 2))
			draw_texture_rect(tile, Rect2(Vector2(tx * TILE_SIZE, ty * TILE_SIZE) + cam_offset, Vector2(TILE_SIZE, TILE_SIZE)), false)

	var bob_t := Time.get_ticks_msec() * 0.006
	var anim_frame := int(Time.get_ticks_msec() / 220) % 2

	# Exit Portal (once Boss is defeated)
	if portal_active:
		var pp := portal_pos + cam_offset
		var ptex := PixelArt.get_sprite("portal_%d" % anim_frame)
		var psz := ptex.get_size() * 4.5
		draw_circle(pp, 46.0 + sin(bob_t) * 6.0, Color(0.26, 0.84, 1.0, 0.22))
		draw_texture_rect(ptex, Rect2(pp - psz * 0.5, psz), false)

	# Treasure Chests
	for ch in chests:
		var cp := Vector2(ch["pos"]) + cam_offset
		var opened := bool(ch["opened"])
		var is_boss_ch := bool(ch["is_boss"])
		var spr := "chest_open" if opened else ("chest_boss" if is_boss_ch else "chest_closed")
		var ctex := PixelArt.get_sprite(spr)
		var csz := ctex.get_size() * (4.0 if is_boss_ch else 3.4)
		if not opened:
			draw_circle(cp, 28.0 + sin(bob_t * 1.1) * 3.0, Color(0.97, 0.78, 0.27, 0.16 if not is_boss_ch else 0.28))
		draw_rect(Rect2(cp + Vector2(-20, 14), Vector2(40, 8)), Color(0.05, 0.05, 0.08, 0.45))
		draw_texture_rect(ctex, Rect2(cp - csz * 0.5, csz), false)

	# Ability / Nova Rings
	for n in novas:
		var a: float = float(n["alpha"])
		var r: float = float(n["radius"])
		var ring_col: Color = n.get("color", Color("#f7c844"))
		draw_circle(center, r, Color(ring_col.r, ring_col.g, ring_col.b, a * 0.14))
		draw_arc(center, r, 0.0, TAU, 32, Color(ring_col.r, ring_col.g, ring_col.b, a * 0.9), 7.0 * a + 2.0, false)

	# Pickups: XP Gems, Gold Coins, Hearts
	for g in gems:
		var gp: Vector2 = g["pos"] + cam_offset
		var bob := roundf(sin(bob_t + float(g["phase"])) * 2.5)
		var gtex := PixelArt.get_sprite(str(g["sprite"]))
		var gs := gtex.get_size() * 2.6
		draw_texture_rect(gtex, Rect2(gp - gs * 0.5 + Vector2(0, bob), gs), false)
	for c in coins:
		var cp: Vector2 = c["pos"] + cam_offset
		var bob := roundf(sin(bob_t * 1.2 + float(c["phase"])) * 2.5)
		var ctex := PixelArt.get_sprite("coin")
		var cs := ctex.get_size() * 2.6
		draw_texture_rect(ctex, Rect2(cp - cs * 0.5 + Vector2(0, bob), cs), false)
	for h in hearts:
		var hp_pos: Vector2 = h["pos"] + cam_offset
		var bob := roundf(sin(bob_t + float(h["phase"])) * 2.5)
		var htex := PixelArt.get_sprite("heart")
		var hs := htex.get_size() * 3.0
		draw_texture_rect(htex, Rect2(hp_pos - hs * 0.5 + Vector2(0, bob), hs), false)

	# Enemies & Stage Boss
	for e in enemies:
		var ep: Vector2 = e["pos"] + cam_offset
		if ep.x < -100.0 or ep.x > vp.x + 100.0 or ep.y < -100.0 or ep.y > vp.y + 100.0:
			continue
		var er: float = float(e["radius"])
		var fl: float = float(e["flash"])
		var tex := PixelArt.get_sprite("%s_%d" % [str(e["sprite"]), anim_frame])
		var draw_size := tex.get_size() * float(e["scale"])
		var flip_x := player_pos.x < float(Vector2(e["pos"]).x)
		var w := draw_size.x
		var rect_pos := ep - Vector2(w, draw_size.y) * 0.5
		if flip_x:
			rect_pos.x += w
			draw_size.x = -w
		draw_rect(Rect2(ep + Vector2(-er * 0.78, er * 0.65), Vector2(er * 1.56, 8.0)), Color(0.05, 0.05, 0.08, 0.46))
		if e["type"] == "boss":
			draw_arc(ep + Vector2(0, er * 0.6), er * 1.15, 0.0, TAU, 24, Color(1.0, 0.3, 0.3, 0.38), 3.0, false)
		var mod := Color.WHITE.lerp(Color(3.0, 2.2, 2.2), fl)
		draw_texture_rect(tex, Rect2(rect_pos, draw_size), false, mod)

		var e_hp: float = float(e["hp"])
		var e_max: float = float(e["max_hp"])
		if e["type"] != "boss" and e_hp < e_max:
			var bw := er * 1.9
			draw_rect(Rect2(ep.x - bw * 0.5 - 1, ep.y - er - 15.0, bw + 2, 7.0), Color("#140f1c"))
			draw_rect(Rect2(ep.x - bw * 0.5, ep.y - er - 14.0, bw * clampf(e_hp / e_max, 0.0, 1.0), 5.0), Color("#d93b44"))

	# Orbiting Axes
	if orbit_count > 0:
		var orbit_radius := 98.0
		var axe_tex := PixelArt.get_sprite("axe")
		var axe_size := axe_tex.get_size() * 3.4
		for i in range(orbit_count):
			var a := orbit_angle + TAU * float(i) / float(orbit_count)
			var op := center + Vector2.from_angle(a) * orbit_radius
			draw_set_transform(op, a * 2.5, Vector2.ONE)
			draw_texture_rect(axe_tex, Rect2(-axe_size * 0.5, axe_size), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Player projectiles
	for b in bullets:
		var bp: Vector2 = b["pos"] + cam_offset
		var btex := PixelArt.get_sprite(str(b["sprite"]))
		var bsize := btex.get_size() * 3.2
		var rot := float(b["spin"]) if (b["sprite"] == "axe" or b["sprite"] == "hammer") else float(b["angle"])
		draw_set_transform(bp, rot, Vector2.ONE)
		draw_texture_rect(btex, Rect2(-bsize * 0.5, bsize), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Boss enemy bone projectiles
	for eb in enemy_bullets:
		var ebp: Vector2 = eb["pos"] + cam_offset
		var btex := PixelArt.get_sprite("bone")
		var bsize := btex.get_size() * 3.4
		draw_set_transform(ebp, float(eb["spin"]), Vector2.ONE)
		draw_texture_rect(btex, Rect2(-bsize * 0.5, bsize), false, Color("#ff96a8"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Aim chevron indicator (shows exact manual fire direction!)
	var aim_pos := center + Vector2.from_angle(aim_angle) * 44.0
	draw_circle(aim_pos, 5.0, Color(player_accent.r, player_accent.g, player_accent.b, 0.8))

	# Remote Co-op Teammates!
	if net_manager != null:
		for pid: int in net_manager.peers.keys():
			var mate: Dictionary = net_manager.peers[pid]
			if not mate.has("pos"):
				continue
			var mp: Vector2 = Vector2(mate["pos"]) + cam_offset
			if mp.x < -80.0 or mp.x > vp.x + 80.0 or mp.y < -80.0 or mp.y > vp.y + 80.0:
				continue
			var m_cid := str(mate.get("class_id", "elf"))
			var m_flip := bool(mate.get("facing_left", false))
			var m_frame := int(float(mate.get("walk", 0.0))) % 2
			var m_tex := PixelArt.get_sprite("%s_%d" % [m_cid, m_frame])
			var m_size := m_tex.get_size() * SPRITE_SCALE
			var m_draw := Vector2(-m_size.x if m_flip else m_size.x, m_size.y)
			var m_rect := mp - m_size * 0.5 + Vector2(m_size.x if m_flip else 0.0, -4.0)
			draw_rect(Rect2(mp + Vector2(-18, 19), Vector2(36, 8)), Color(0.05, 0.05, 0.08, 0.45))
			draw_arc(mp + Vector2(0, 14), 24.0, 0.0, TAU, 24, Color(0.3, 0.95, 0.55, 0.5), 2.0, false)
			draw_texture_rect(m_tex, Rect2(m_rect, m_draw), false)
			# Teammate HP bar & name tag
			var m_hp := clampf(float(mate.get("hp", 100.0)) / maxf(1.0, float(mate.get("max_hp", 100.0))), 0.0, 1.0)
			draw_rect(Rect2(mp.x - 22.0, mp.y - 40.0, 44.0, 6.0), Color("#140f1c"))
			draw_rect(Rect2(mp.x - 21.0, mp.y - 39.0, 42.0 * m_hp, 4.0), Color("#4ef28a"))
			if _font != null:
				draw_string(_font, mp + Vector2(-42.0, -46.0), str(mate.get("name", "Ally")), HORIZONTAL_ALIGNMENT_CENTER, 84.0, 14, Color("#4ef28a"))

	# Player Hero Sprite
	var blink_hide := invuln_timer > 0.0 and int(invuln_timer * 18.0) % 2 == 0
	if not blink_hide:
		var p_frame := int(walk_anim) % 2
		var p_tex := PixelArt.get_sprite("%s_%d" % [current_class_id, p_frame])
		var p_size := p_tex.get_size() * SPRITE_SCALE
		var p_draw_size := Vector2(-p_size.x if facing_left else p_size.x, p_size.y)
		var p_pos := center - p_size * 0.5 + Vector2(p_size.x if facing_left else 0.0, -4.0)
		draw_rect(Rect2(center + Vector2(-18, 19), Vector2(36, 8)), Color(0.05, 0.05, 0.08, 0.48))
		draw_arc(center + Vector2(0, 14), 24.0, 0.0, TAU, 24, Color(player_accent.r, player_accent.g, player_accent.b, 0.35), 2.0, false)
		var p_mod := Color.WHITE.lerp(Color(2.8, 1.0, 1.0), player_hit_flash)
		draw_texture_rect(p_tex, Rect2(p_pos, p_draw_size), false, p_mod)

	# Pixel particles
	for p in particles:
		var life_u := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var pc: Color = p["color"]
		var sz := maxf(2.0, roundf(float(p["size"]) * life_u))
		draw_rect(Rect2(Vector2(p["pos"]) + cam_offset - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Color(pc.r, pc.g, pc.b, life_u))

	# Floating damage / gold / loot text
	if _font != null:
		for ft in float_texts:
			var fu := clampf(float(ft["life"]) / float(ft["max_life"]), 0.0, 1.0)
			var fc: Color = ft["color"]
			var fpos := Vector2(ft["pos"]) + cam_offset
			draw_string(_font, fpos + Vector2(-28.0, 2.0), str(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, 60.0, 18, Color(0.08, 0.06, 0.11, fu))
			draw_string(_font, fpos + Vector2(-30.0, 0.0), str(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, 60.0, 18, Color(fc.r, fc.g, fc.b, fu))
