extends Node

@onready var arena: Arena = $Arena
@onready var joystick: TouchJoystick = $UILayer/VirtualJoystick
@onready var hud: HUD = $UILayer/HUD
@onready var sound_fx: SoundFX = $SoundFX
@onready var net_manager: NetManager = $NetManager

var best_time: float = 0.0
var best_kills: int = 0
var best_level: int = 1
var best_stage: int = 1
var gold: int = 60
var selected_class: String = "elf"
var class_ranks: Dictionary = {}


func _ready() -> void:
	randomize()
	var records := GameData.load_records()
	best_time = float(records["best_time"])
	best_kills = int(records["best_kills"])
	best_level = int(records["best_level"])
	best_stage = int(records["best_stage"])
	gold = int(records["gold"])
	selected_class = str(records["selected_class"])
	class_ranks = records["class_ranks"]
	var muted := bool(records["muted"])
	var music_muted := bool(records["music_muted"])

	sound_fx.set_muted(muted)
	sound_fx.set_music_muted(music_muted)
	hud.set_muted(muted)
	hud.set_music_muted(music_muted)

	arena.sound_fx = sound_fx
	arena.joystick = joystick
	arena.net_manager = net_manager

	arena.hud_updated.connect(_on_hud_updated)
	arena.level_up_ready.connect(_on_level_up_ready)
	arena.chest_loot_ready.connect(_on_chest_loot_ready)
	arena.stage_changed.connect(_on_stage_changed)
	arena.game_over.connect(_on_game_over)

	hud.play_pressed.connect(_on_start_run)
	hud.restart_pressed.connect(_on_start_run)
	hud.pause_pressed.connect(_on_pause_pressed)
	hud.resume_pressed.connect(_on_resume_pressed)
	hud.classes_pressed.connect(_on_open_classes)
	hud.mute_pressed.connect(_on_mute_pressed)
	hud.music_pressed.connect(_on_music_pressed)
	hud.attack_changed.connect(_on_attack_changed)
	hud.ability_pressed.connect(_on_ability_pressed)
	hud.class_selected.connect(_on_class_selected)
	hud.class_upgrade_pressed.connect(_on_class_upgrade_pressed)
	hud.upgrade_chosen.connect(_on_upgrade_chosen)
	hud.host_coop_pressed.connect(_on_host_coop)
	hud.join_coop_pressed.connect(_on_join_coop)
	hud.leave_coop_pressed.connect(_on_leave_coop)

	net_manager.status_changed.connect(_on_net_status_changed)
	net_manager.message_received.connect(_on_net_message)

	_show_class_select()


func _save_all() -> void:
	GameData.save_records({
		"best_time": best_time,
		"best_kills": best_kills,
		"best_level": best_level,
		"best_stage": best_stage,
		"muted": sound_fx.muted,
		"music_muted": sound_fx.music_muted,
		"gold": gold,
		"selected_class": selected_class,
		"class_ranks": class_ranks,
	})


func _show_class_select() -> void:
	arena.reset_to_title()
	arena.preview_class(selected_class, int(class_ranks.get(selected_class, 1)))
	hud.refresh_class_select(gold, selected_class, class_ranks, best_stage, best_time, best_kills)
	hud.show_title()


func _on_open_classes() -> void:
	sound_fx.play_click()
	_show_class_select()


func _on_class_selected(class_id: String) -> void:
	selected_class = class_id
	sound_fx.play_click()
	arena.preview_class(selected_class, int(class_ranks.get(selected_class, 1)))
	hud.refresh_class_select(gold, selected_class, class_ranks, best_stage, best_time, best_kills)
	_save_all()


func _on_class_upgrade_pressed(class_id: String) -> void:
	var cur_rank := int(class_ranks.get(class_id, 1))
	if cur_rank >= GameData.MAX_CLASS_RANK:
		return
	var cost := GameData.get_upgrade_cost(class_id, cur_rank)
	if gold < cost:
		return
	gold -= cost
	class_ranks[class_id] = cur_rank + 1
	sound_fx.play_upgrade()
	arena.preview_class(class_id, cur_rank + 1)
	hud.refresh_class_select(gold, selected_class, class_ranks, best_stage, best_time, best_kills)
	_save_all()


func _on_host_coop(server_url: String, p_name: String) -> void:
	sound_fx.play_click()
	net_manager.host_room(server_url, p_name)


func _on_join_coop(server_url: String, room_code: String, p_name: String) -> void:
	sound_fx.play_click()
	net_manager.join_room(server_url, room_code, p_name)


func _on_leave_coop() -> void:
	sound_fx.play_click()
	net_manager.disconnect_net()


func _on_net_status_changed(text: String, connected: bool, room_code: String) -> void:
	hud.set_net_status(text, connected, room_code)


func _on_net_message(msg: Dictionary) -> void:
	var t := str(msg.get("type", ""))
	match t:
		"start_run":
			if arena.mode != Arena.Mode.PLAYING:
				var rank := int(class_ranks.get(selected_class, 1))
				hud.show_playing()
				arena.start_run(selected_class, rank)
		"shoot":
			arena.apply_remote_shoot(msg)
		"ability":
			arena.apply_remote_ability(msg)
		"boss_hp":
			arena.apply_remote_boss_hp(float(msg.get("hp", 0.0)))
		"chest_open":
			arena.apply_remote_chest_open(int(msg.get("index", -1)))
		"next_stage":
			arena.sync_stage_from_host(int(msg.get("stage", 1)))


func _on_start_run() -> void:
	sound_fx.play_click()
	var rank := int(class_ranks.get(selected_class, 1))
	hud.show_playing()
	arena.start_run(selected_class, rank)
	if net_manager.connected:
		net_manager.send_msg({"type": "start_run", "stage": 1})


func _on_pause_pressed() -> void:
	sound_fx.play_click()
	arena.set_paused(true)
	hud.show_pause()


func _on_resume_pressed() -> void:
	sound_fx.play_click()
	hud.hide_pause()
	arena.set_paused(false)


func _on_mute_pressed() -> void:
	var muted := sound_fx.toggle_mute()
	hud.set_muted(muted)
	if not muted:
		sound_fx.play_click()
	_save_all()


func _on_music_pressed() -> void:
	var mm := sound_fx.toggle_music()
	hud.set_music_muted(mm)
	sound_fx.play_click()
	_save_all()


func _on_attack_changed(held: bool) -> void:
	arena.set_attack_held(held)


func _on_ability_pressed() -> void:
	arena.trigger_ability()


func _on_hud_updated(stats: Dictionary) -> void:
	hud.update_stats(stats, arena.get_minimap_data(), net_manager.get_player_count())


func _on_stage_changed(stage_num: int, biome_name: String) -> void:
	hud.show_stage_banner(stage_num, biome_name)


func _on_level_up_ready(new_level: int, choices: Array) -> void:
	hud.show_loot_modal("LEVEL %d!" % new_level, "Choose one blessing", Color("#f7c844"), choices, arena.upgrades, false)


func _on_chest_loot_ready(is_boss: bool, choices: Array) -> void:
	var title := "BOSS CHEST!" if is_boss else "TREASURE CHEST!"
	var sub := "Claim an Epic or Legendary relic" if is_boss else "Claim a rare treasure"
	var col := Color("#ff767d") if is_boss else Color("#f7c844")
	hud.show_loot_modal(title, sub, col, choices, arena.upgrades, true)


func _on_upgrade_chosen(upgrade_id: String) -> void:
	sound_fx.play_click()
	arena.apply_upgrade(upgrade_id)


func _on_game_over(stats: Dictionary) -> void:
	var run_time := float(stats["elapsed"])
	var run_kills := int(stats["kills"])
	var run_level := int(stats["level"])
	var run_stage := int(stats.get("stage", 1))
	var earned_gold := int(stats.get("run_gold", 0))
	var is_new_best := run_stage > best_stage or run_time > best_time

	gold += earned_gold
	if run_stage > best_stage:
		best_stage = run_stage
	if run_time > best_time:
		best_time = run_time
	if run_kills > best_kills:
		best_kills = run_kills
	if run_level > best_level:
		best_level = run_level

	_save_all()
	hud.show_game_over(stats, is_new_best)
