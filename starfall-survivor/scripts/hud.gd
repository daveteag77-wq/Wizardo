class_name HUD
extends Control

signal play_pressed
signal pause_pressed
signal resume_pressed
signal restart_pressed
signal classes_pressed
signal mute_pressed
signal music_pressed
signal attack_changed(held: bool)
signal ability_pressed
signal class_selected(class_id: String)
signal class_upgrade_pressed(class_id: String)
signal upgrade_chosen(upgrade_id: String)
signal host_coop_pressed(server_url: String, player_name: String)
signal join_coop_pressed(server_url: String, room_code: String, player_name: String)
signal leave_coop_pressed

const COL_BG := Color("#15111f")
const COL_PANEL := Color("#1d1729")
const COL_PANEL_ALT := Color("#261e36")
const COL_BORDER := Color("#6e5b46")
const COL_GOLD := Color("#f7c844")
const COL_TEXT := Color("#fff8e7")
const COL_MUTED := Color("#b8ad99")

var _safe_margin: MarginContainer
var _play_hud: Control
var _hp_bar: ProgressBar
var _hp_label: Label
var _xp_bar: ProgressBar
var _level_label: Label
var _stage_label: Label
var _gold_label: Label
var _kills_label: Label
var _players_label: Label
var _mute_btn: Button
var _music_btn: Button
var _minimap: Minimap
var _boss_box: Control
var _boss_name_label: Label
var _boss_bar: ProgressBar
var _banner_label: Label
var _banner_timer: float = 0.0
var _portal_hint: Label

# Right-side mobile action buttons
var _action_pad: Control
var _atk_btn: Button
var _skill_btn: Button
var _skill_cd_label: Label

# Title / 6-Class Select + Multiplayer Lobby (Landscape 2-column)
var _title_overlay: Control
var _title_gold_label: Label
var _title_best_label: Label
var _class_buttons: Dictionary = {}
var _class_rank_labels: Dictionary = {}
var _detail_portrait: TextureRect
var _detail_name: Label
var _detail_perk: Label
var _detail_stats: Label
var _detail_next: Label
var _upgrade_btn: Button
var _bgm_title_btn: Button

# Co-op lobby controls
var _name_input: LineEdit
var _server_input: LineEdit
var _room_input: LineEdit
var _net_status_label: Label
var _host_btn: Button
var _join_btn: Button
var _leave_btn: Button

# Level-up / Chest Loot overlay (Landscape 3-card row)
var _level_overlay: Control
var _level_title: Label
var _level_sub: Label
var _cards_box: HBoxContainer

# Pause & Game Over
var _pause_overlay: Control
var _pause_mute_btn: Button
var _pause_music_btn: Button
var _gameover_overlay: Control
var _go_time_val: Label
var _go_stage_val: Label
var _go_kills_val: Label
var _go_gold_val: Label
var _go_new_best: Label

var _muted: bool = false
var _music_muted: bool = false
var _selected_class: String = "elf"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_label.visible = false
		else:
			_banner_label.modulate.a = clampf(_banner_timer / 0.6, 0.0, 1.0)


func _build_ui() -> void:
	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_margin)

	_build_play_hud()
	_build_title_overlay()
	_build_level_up_overlay()
	_build_pause_overlay()
	_build_gameover_overlay()


func _apply_safe_area() -> void:
	var pad_left := 18
	var pad_right := 18
	var pad_top := 14
	var pad_bottom := 14

	if OS.has_feature("mobile"):
		var win_size := DisplayServer.window_get_size()
		var safe := DisplayServer.get_display_safe_area()
		var vp_size := get_viewport_rect().size
		if win_size.x > 0 and win_size.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var sx := vp_size.x / float(win_size.x)
			var sy := vp_size.y / float(win_size.y)
			pad_top = maxi(pad_top, int(safe.position.y * sy) + 8)
			pad_left = maxi(pad_left, int(safe.position.x * sx) + 14)
			pad_right = maxi(pad_right, int((win_size.x - (safe.position.x + safe.size.x)) * sx) + 14)
			pad_bottom = maxi(pad_bottom, int((win_size.y - (safe.position.y + safe.size.y)) * sy) + 12)

	_safe_margin.add_theme_constant_override("margin_left", pad_left)
	_safe_margin.add_theme_constant_override("margin_right", pad_right)
	_safe_margin.add_theme_constant_override("margin_top", pad_top)
	_safe_margin.add_theme_constant_override("margin_bottom", pad_bottom)


func _build_play_hud() -> void:
	_play_hud = Control.new()
	_play_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(_play_hud)

	# Top bar
	var top_stack := VBoxContainer.new()
	top_stack.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stack.add_theme_constant_override("separation", 6)
	_play_hud.add_child(top_stack)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 8)
	top_stack.add_child(top_row)

	var lvl_pill := _make_pill(Color(0.08, 0.06, 0.13, 0.9), Color("#44d6ff"))
	lvl_pill.custom_minimum_size = Vector2(82, 42)
	_level_label = _make_label("LV 1", 18, Color("#9ef0ff"))
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_pill.add_child(_level_label)
	top_row.add_child(lvl_pill)

	var stage_pill := _make_pill(Color(0.08, 0.06, 0.13, 0.9), COL_BORDER)
	stage_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_pill.custom_minimum_size = Vector2(0, 42)
	_stage_label = _make_label("LEVEL 1 • WHISPERING WOODS", 18, COL_TEXT)
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_pill.add_child(_stage_label)
	top_row.add_child(stage_pill)

	var gold_pill := _make_pill(Color(0.08, 0.06, 0.13, 0.9), COL_GOLD)
	gold_pill.custom_minimum_size = Vector2(96, 42)
	var gold_row := HBoxContainer.new()
	gold_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gold_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gold_row.add_theme_constant_override("separation", 5)
	gold_pill.add_child(gold_row)
	gold_row.add_child(_make_pixel_rect(PixelArt.get_sprite("coin"), Vector2(18, 18)))
	_gold_label = _make_label("0", 18, COL_GOLD)
	gold_row.add_child(_gold_label)
	top_row.add_child(gold_pill)

	var kills_pill := _make_pill(Color(0.08, 0.06, 0.13, 0.9), Color("#d93b44"))
	kills_pill.custom_minimum_size = Vector2(78, 42)
	_kills_label = _make_label("0", 18, Color("#ff9aa0"))
	_kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kills_pill.add_child(_kills_label)
	top_row.add_child(kills_pill)

	var players_pill := _make_pill(Color(0.08, 0.06, 0.13, 0.9), Color("#4ef28a"))
	players_pill.custom_minimum_size = Vector2(78, 42)
	_players_label = _make_label("1P", 18, Color("#4ef28a"))
	_players_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	players_pill.add_child(_players_label)
	top_row.add_child(players_pill)

	_music_btn = _make_icon_button("BGM", 58, 42)
	_music_btn.pressed.connect(func() -> void: music_pressed.emit())
	top_row.add_child(_music_btn)

	_mute_btn = _make_icon_button("SFX", 54, 42)
	_mute_btn.pressed.connect(func() -> void: mute_pressed.emit())
	top_row.add_child(_mute_btn)

	var pause_btn := _make_icon_button("II", 48, 42)
	pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	top_row.add_child(pause_btn)

	# Row 2: HP/XP bars left, Boss bar center, Minimap right
	var row2 := HBoxContainer.new()
	row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_theme_constant_override("separation", 16)
	top_stack.add_child(row2)

	var bars_col := VBoxContainer.new()
	bars_col.custom_minimum_size = Vector2(310, 0)
	bars_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars_col.add_theme_constant_override("separation", 6)
	row2.add_child(bars_col)

	var hp_holder := Control.new()
	hp_holder.custom_minimum_size = Vector2(0, 26)
	hp_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars_col.add_child(hp_holder)

	_hp_bar = ProgressBar.new()
	_hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bar.add_theme_stylebox_override("background", _make_box(Color("#1b0f18"), Color("#6e3038"), 2, 3))
	_hp_bar.add_theme_stylebox_override("fill", _make_box(Color("#d93b44"), Color.TRANSPARENT, 0, 2))
	hp_holder.add_child(_hp_bar)

	_hp_label = _make_label("100 / 100", 14, COL_TEXT)
	_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_holder.add_child(_hp_label)

	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 12)
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_bar.add_theme_stylebox_override("background", _make_box(Color("#121a28"), Color("#2c5a78"), 2, 2))
	_xp_bar.add_theme_stylebox_override("fill", _make_box(Color("#44d6ff"), Color.TRANSPARENT, 0, 1))
	bars_col.add_child(_xp_bar)

	_portal_hint = _make_label("★ PORTAL OPEN IN BOSS ROOM ★", 16, Color("#44d6ff"))
	_portal_hint.visible = false
	bars_col.add_child(_portal_hint)

	# Center Boss Bar spacer
	var center_col := VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_child(center_col)

	_boss_box = VBoxContainer.new()
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_theme_constant_override("separation", 4)
	center_col.add_child(_boss_box)

	_boss_name_label = _make_label("BOSS: GOBLIN KING", 17, Color("#ff767d"))
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name_label)

	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(0, 20)
	_boss_bar.show_percentage = false
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_theme_stylebox_override("background", _make_box(Color("#1e0a12"), COL_GOLD, 2, 3))
	_boss_bar.add_theme_stylebox_override("fill", _make_box(Color("#ff4757"), Color.TRANSPARENT, 0, 2))
	_boss_box.add_child(_boss_bar)

	# Top-right Minimap
	_minimap = Minimap.new()
	row2.add_child(_minimap)

	# Stage banner
	_banner_label = _make_label("LEVEL 1\nWHISPERING WOODS", 34, COL_GOLD)
	_banner_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_banner_label.offset_top = -140
	_banner_label.offset_bottom = -40
	_banner_label.offset_left = -300
	_banner_label.offset_right = 300
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.visible = false
	_play_hud.add_child(_banner_label)

	# Bottom-left tiny keybind hint
	var key_hint := _make_label("Drag Left: Move  •  WASD  •  SPACE: Shoot  •  E: Skill", 14, Color(1, 0.97, 0.9, 0.65))
	key_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	key_hint.offset_top = -28
	key_hint.offset_right = 520
	_play_hud.add_child(key_hint)

	# Bottom-right iPad thumb action buttons
	_action_pad = Control.new()
	_action_pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_action_pad.offset_left = -280
	_action_pad.offset_top = -210
	_action_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_hud.add_child(_action_pad)

	_skill_btn = Button.new()
	_skill_btn.text = "SKILL"
	_skill_btn.position = Vector2(18, 56)
	_skill_btn.size = Vector2(110, 110)
	_skill_btn.focus_mode = Control.FOCUS_NONE
	_skill_btn.add_theme_font_size_override("font_size", 19)
	_skill_btn.add_theme_color_override("font_color", COL_TEXT)
	_skill_btn.add_theme_stylebox_override("normal", _make_box(Color(0.36, 0.2, 0.56, 0.88), COL_GOLD, 3, 55))
	_skill_btn.add_theme_stylebox_override("hover", _make_box(Color(0.45, 0.26, 0.68, 0.94), COL_TEXT, 3, 55))
	_skill_btn.add_theme_stylebox_override("pressed", _make_box(Color(0.55, 0.34, 0.78, 0.98), COL_TEXT, 4, 55))
	_skill_btn.add_theme_stylebox_override("disabled", _make_box(Color(0.14, 0.12, 0.2, 0.78), Color("#5c5266"), 2, 55))
	_skill_btn.pressed.connect(func() -> void: ability_pressed.emit())
	_action_pad.add_child(_skill_btn)

	_skill_cd_label = _make_label("[E] READY", 13, COL_GOLD)
	_skill_cd_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_skill_cd_label.offset_top = -24
	_skill_cd_label.offset_bottom = -6
	_skill_cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_btn.add_child(_skill_cd_label)

	_atk_btn = Button.new()
	_atk_btn.text = "ATK\n[SPACE]"
	_atk_btn.position = Vector2(142, 46)
	_atk_btn.size = Vector2(130, 130)
	_atk_btn.focus_mode = Control.FOCUS_NONE
	_atk_btn.add_theme_font_size_override("font_size", 20)
	_atk_btn.add_theme_color_override("font_color", COL_TEXT)
	_atk_btn.add_theme_stylebox_override("normal", _make_box(Color(0.76, 0.22, 0.26, 0.88), COL_GOLD, 3, 65))
	_atk_btn.add_theme_stylebox_override("hover", _make_box(Color(0.86, 0.28, 0.32, 0.94), COL_TEXT, 3, 65))
	_atk_btn.add_theme_stylebox_override("pressed", _make_box(Color(0.95, 0.38, 0.36, 0.98), COL_TEXT, 4, 65))
	_atk_btn.button_down.connect(func() -> void: attack_changed.emit(true))
	_atk_btn.button_up.connect(func() -> void: attack_changed.emit(false))
	_action_pad.add_child(_atk_btn)


func _build_title_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title_overlay)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.06, 0.05, 0.1, 0.66)
	_title_overlay.add_child(dimmer)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 22)
	_title_overlay.add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	margin.add_child(root_v)

	# Header bar
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root_v.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)
	title_box.add_child(_make_label("8-BIT CO-OP MEDIEVAL CRAWLER", 14, COL_GOLD))
	title_box.add_child(_make_label("REALM SURVIVOR", 40, COL_TEXT))

	var gold_pill := _make_pill(COL_PANEL, COL_GOLD)
	gold_pill.custom_minimum_size = Vector2(180, 48)
	var gold_row := HBoxContainer.new()
	gold_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gold_row.add_theme_constant_override("separation", 8)
	gold_pill.add_child(gold_row)
	gold_row.add_child(_make_pixel_rect(PixelArt.get_sprite("coin"), Vector2(22, 22)))
	_title_gold_label = _make_label("60 GOLD", 20, COL_GOLD)
	gold_row.add_child(_title_gold_label)
	header.add_child(gold_pill)

	_bgm_title_btn = _make_icon_button("BGM ON", 98, 48)
	_bgm_title_btn.pressed.connect(func() -> void: music_pressed.emit())
	header.add_child(_bgm_title_btn)

	# Main 2-column landscape body
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root_v.add_child(cols)

	# LEFT COLUMN: 6-Hero Selection Grid (2x3)
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.15
	left_col.add_theme_constant_override("separation", 10)
	cols.add_child(left_col)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	left_col.add_child(grid)

	for c in GameData.CLASSES:
		var cid: String = c["id"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 108)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void: class_selected.emit(cid))

		var card_pad := MarginContainer.new()
		card_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_pad.add_theme_constant_override("margin_left", 12)
		card_pad.add_theme_constant_override("margin_right", 12)
		card_pad.add_theme_constant_override("margin_top", 8)
		card_pad.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(card_pad)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		card_pad.add_child(row)

		row.add_child(_make_pixel_rect(PixelArt.get_sprite("%s_0" % cid), Vector2(62, 62)))

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 3)
		row.add_child(vb)

		vb.add_child(_make_label(str(c["name"]), 22, COL_TEXT))
		var rank_lbl := _make_label("R1 • %s" % str(c["weapon"]), 14, c["accent"])
		vb.add_child(rank_lbl)
		vb.add_child(_make_label(str(c["ability_name"]), 14, COL_MUTED))

		_class_buttons[cid] = btn
		_class_rank_labels[cid] = rank_lbl
		grid.add_child(btn)

	# RIGHT COLUMN: Hero Detail/Upgrade + Co-op Multiplayer + Start
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.0
	right_col.add_theme_constant_override("separation", 10)
	cols.add_child(right_col)

	# Hero Detail & Upgrade card
	var detail_panel := PanelContainer.new()
	detail_panel.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_BORDER, 3, 4))
	right_col.add_child(detail_panel)

	var dpad := MarginContainer.new()
	dpad.add_theme_constant_override("margin_left", 16)
	dpad.add_theme_constant_override("margin_right", 16)
	dpad.add_theme_constant_override("margin_top", 12)
	dpad.add_theme_constant_override("margin_bottom", 12)
	detail_panel.add_child(dpad)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 8)
	dpad.add_child(dvb)

	var dtop := HBoxContainer.new()
	dtop.add_theme_constant_override("separation", 12)
	dvb.add_child(dtop)

	_detail_portrait = _make_pixel_rect(PixelArt.get_sprite("elf_0"), Vector2(68, 68))
	dtop.add_child(_detail_portrait)

	var dinfo := VBoxContainer.new()
	dinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dinfo.alignment = BoxContainer.ALIGNMENT_CENTER
	dinfo.add_theme_constant_override("separation", 2)
	dtop.add_child(dinfo)

	_detail_name = _make_label("Elf Ranger (Rank 1)", 22, COL_TEXT)
	dinfo.add_child(_detail_name)
	_detail_perk = _make_label("Skill: Arrow Rain", 15, Color("#c8ff99"))
	dinfo.add_child(_detail_perk)
	_detail_stats = _make_label("HP 95 • DMG 20 • SPD 286", 15, Color("#9ef0ff"))
	dinfo.add_child(_detail_stats)

	_detail_next = _make_label("Next Rank: +12 HP, +4 DMG, +8 SPD", 14, COL_GOLD)
	dvb.add_child(_detail_next)

	_upgrade_btn = _make_primary_button("UPGRADE  (40 G)", COL_GOLD, Color("#1a1204"))
	_upgrade_btn.custom_minimum_size = Vector2(0, 48)
	_upgrade_btn.add_theme_font_size_override("font_size", 19)
	_upgrade_btn.pressed.connect(func() -> void: class_upgrade_pressed.emit(_selected_class))
	dvb.add_child(_upgrade_btn)

	# Multiplayer Co-op Card
	var net_panel := PanelContainer.new()
	net_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	net_panel.add_theme_stylebox_override("panel", _make_box(COL_PANEL, Color("#4ef28a"), 2, 4))
	right_col.add_child(net_panel)

	var npad := MarginContainer.new()
	npad.add_theme_constant_override("margin_left", 14)
	npad.add_theme_constant_override("margin_right", 14)
	npad.add_theme_constant_override("margin_top", 10)
	npad.add_theme_constant_override("margin_bottom", 10)
	net_panel.add_child(npad)

	var nvb := VBoxContainer.new()
	nvb.add_theme_constant_override("separation", 7)
	npad.add_child(nvb)

	var ntop := HBoxContainer.new()
	ntop.add_theme_constant_override("separation", 8)
	nvb.add_child(ntop)
	ntop.add_child(_make_label("CO-OP MULTIPLAYER", 15, Color("#4ef28a")))
	_net_status_label = _make_label("SOLO MODE", 14, COL_MUTED)
	_net_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ntop.add_child(_net_status_label)

	var row_name := HBoxContainer.new()
	row_name.add_theme_constant_override("separation", 8)
	nvb.add_child(row_name)
	_name_input = _make_input("Hero", "Your Name", 160)
	row_name.add_child(_name_input)
	_server_input = _make_input(NetManager.get_default_server_url(), "ws://host:8081", 0)
	_server_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_name.add_child(_server_input)

	var row_room := HBoxContainer.new()
	row_room.add_theme_constant_override("separation", 8)
	nvb.add_child(row_room)
	_room_input = _make_input("", "CODE", 105)
	_room_input.max_length = 4
	row_room.add_child(_room_input)

	_host_btn = _make_icon_button("HOST", 104, 42)
	_host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host_btn.pressed.connect(func() -> void: host_coop_pressed.emit(_server_input.text.strip_edges(), _name_input.text.strip_edges()))
	row_room.add_child(_host_btn)

	_join_btn = _make_icon_button("JOIN", 104, 42)
	_join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_join_btn.pressed.connect(func() -> void: join_coop_pressed.emit(_server_input.text.strip_edges(), _room_input.text.strip_edges().to_upper(), _name_input.text.strip_edges()))
	row_room.add_child(_join_btn)

	_leave_btn = _make_icon_button("LEAVE", 86, 42)
	_leave_btn.visible = false
	_leave_btn.pressed.connect(func() -> void: leave_coop_pressed.emit())
	row_room.add_child(_leave_btn)

	# Enter Realm button + Best line
	var play_btn := _make_primary_button("ENTER REALM", Color("#38a852"), COL_TEXT)
	play_btn.custom_minimum_size = Vector2(0, 62)
	play_btn.pressed.connect(func() -> void: play_pressed.emit())
	right_col.add_child(play_btn)

	_title_best_label = _make_label("BEST STAGE 1  •  00:00  •  0 SLAIN", 14, COL_MUTED)
	_title_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(_title_best_label)


func _build_level_up_overlay() -> void:
	_level_overlay = Control.new()
	_level_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_level_overlay.visible = false
	add_child(_level_overlay)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.05, 0.04, 0.09, 0.82)
	_level_overlay.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_level_overlay.add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(1040, 0)
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	_level_title = _make_label("LEVEL 2!", 42, COL_GOLD)
	_level_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_level_title)

	_level_sub = _make_label("Choose one blessing", 20, COL_MUTED)
	_level_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_level_sub)

	_cards_box = HBoxContainer.new()
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_box.add_theme_constant_override("separation", 18)
	box.add_child(_cards_box)


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.05, 0.04, 0.09, 0.78)
	_pause_overlay.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", _make_box(COL_PANEL, COL_GOLD, 3, 6))
	center.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	card.add_child(margin)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	margin.add_child(stack)

	var heading := _make_label("PAUSED", 38, COL_TEXT)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)

	var resume_btn := _make_primary_button("RESUME", Color("#38a852"), COL_TEXT)
	resume_btn.pressed.connect(func() -> void: resume_pressed.emit())
	stack.add_child(resume_btn)

	_pause_music_btn = _make_secondary_button("MUSIC: ON")
	_pause_music_btn.pressed.connect(func() -> void: music_pressed.emit())
	stack.add_child(_pause_music_btn)

	_pause_mute_btn = _make_secondary_button("SFX: ON")
	_pause_mute_btn.pressed.connect(func() -> void: mute_pressed.emit())
	stack.add_child(_pause_mute_btn)

	var restart_btn := _make_secondary_button("RESTART")
	restart_btn.pressed.connect(func() -> void: restart_pressed.emit())
	stack.add_child(restart_btn)

	var classes_btn := _make_secondary_button("HERO CLASSES")
	classes_btn.pressed.connect(func() -> void: classes_pressed.emit())
	stack.add_child(classes_btn)


func _build_gameover_overlay() -> void:
	_gameover_overlay = Control.new()
	_gameover_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.visible = false
	add_child(_gameover_overlay)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.08, 0.03, 0.05, 0.82)
	_gameover_overlay.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 0)
	card.add_theme_stylebox_override("panel", _make_box(COL_PANEL, Color("#d93b44"), 3, 6))
	center.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	card.add_child(margin)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	margin.add_child(stack)

	var heading := _make_label("YOU FELL", 42, Color("#ff767d"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)

	_go_new_best = _make_label("NEW RECORD!", 20, COL_GOLD)
	_go_new_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_new_best.visible = false
	stack.add_child(_go_new_best)

	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 10)
	stack.add_child(grid)

	_go_stage_val = _add_stat_tile(grid, "STAGE", "1", Color("#c278ff"))
	_go_time_val = _add_stat_tile(grid, "SURVIVED", "00:00", Color("#44d6ff"))
	_go_kills_val = _add_stat_tile(grid, "SLAIN", "0", Color("#ff8a8f"))
	_go_gold_val = _add_stat_tile(grid, "GOLD", "+0 G", COL_GOLD)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	stack.add_child(btn_row)

	var retry_btn := _make_primary_button("PLAY AGAIN", Color("#38a852"), COL_TEXT)
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_btn.pressed.connect(func() -> void: restart_pressed.emit())
	btn_row.add_child(retry_btn)

	var upgrade_btn := _make_primary_button("UPGRADE HEROES", COL_GOLD, Color("#1a1204"))
	upgrade_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade_btn.pressed.connect(func() -> void: classes_pressed.emit())
	btn_row.add_child(upgrade_btn)


func _add_stat_tile(parent: BoxContainer, label_text: String, value_text: String, val_color: Color) -> Label:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_box(COL_BG, COL_BORDER, 2, 4))
	parent.add_child(panel)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	pad.add_child(vb)

	var k := _make_label(label_text, 13, COL_MUTED)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(k)

	var v := _make_label(value_text, 26, val_color)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(v)
	return v


func set_muted(muted: bool) -> void:
	_muted = muted
	_mute_btn.text = "OFF" if _muted else "SFX"
	_pause_mute_btn.text = "SFX: OFF" if _muted else "SFX: ON"


func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	_music_btn.text = "OFF" if _music_muted else "BGM"
	_pause_music_btn.text = "MUSIC: OFF" if _music_muted else "MUSIC: ON"
	_bgm_title_btn.text = "BGM OFF" if _music_muted else "BGM ON"


func set_net_status(text: String, connected: bool, room_code: String = "") -> void:
	_net_status_label.text = text
	_net_status_label.add_theme_color_override("font_color", Color("#4ef28a") if connected else COL_MUTED)
	_leave_btn.visible = connected
	_host_btn.visible = not connected
	_join_btn.visible = not connected
	if room_code != "":
		_room_input.text = room_code


func show_stage_banner(stage_num: int, biome_name: String) -> void:
	_banner_label.text = "LEVEL %d\n%s" % [stage_num, biome_name.to_upper()]
	_banner_label.visible = true
	_banner_label.modulate.a = 1.0
	_banner_timer = 2.6


func refresh_class_select(gold: int, selected_class: String, class_ranks: Dictionary, best_stage: int, best_time: float, best_kills: int) -> void:
	_selected_class = selected_class
	_title_gold_label.text = "%d GOLD" % gold
	_title_best_label.text = "BEST STAGE %d  •  %s  •  %d SLAIN" % [best_stage, GameData.format_time(best_time), best_kills]

	for c in GameData.CLASSES:
		var cid: String = c["id"]
		var rank := int(class_ranks.get(cid, 1))
		var is_sel := cid == selected_class
		var accent: Color = c["color"]
		var btn: Button = _class_buttons[cid]
		btn.add_theme_stylebox_override("normal", _make_box(COL_PANEL_ALT if is_sel else COL_PANEL, COL_GOLD if is_sel else COL_BORDER, 4 if is_sel else 2, 4))
		btn.add_theme_stylebox_override("hover", _make_box(COL_PANEL_ALT, accent, 3, 4))
		btn.add_theme_stylebox_override("pressed", _make_box(COL_PANEL_ALT, COL_GOLD, 4, 4))

		var rlbl: Label = _class_rank_labels[cid]
		var rtxt := "MAX" if rank >= GameData.MAX_CLASS_RANK else "R%d" % rank
		rlbl.text = "%s • %s" % [rtxt, str(c["weapon"])]

	var def := GameData.get_class_def(selected_class)
	var cur_rank := int(class_ranks.get(selected_class, 1))
	var stats := GameData.get_class_stats(selected_class, cur_rank)

	_detail_portrait.texture = PixelArt.get_sprite("%s_0" % selected_class)
	_detail_name.text = "%s (Rank %d)" % [str(def["title"]), cur_rank]
	_detail_perk.text = "Skill [E]: %s — %s" % [str(def["ability_name"]), str(def["ability_desc"])]
	_detail_stats.text = "HP %d • DMG %d • SPD %d" % [int(stats["hp"]), int(stats["damage"]), int(stats["speed"])]

	if cur_rank >= GameData.MAX_CLASS_RANK:
		_detail_next.text = "★ MAX RANK ACHIEVED ★"
		_upgrade_btn.text = "MAXED OUT"
		_upgrade_btn.disabled = true
	else:
		var cost := GameData.get_upgrade_cost(selected_class, cur_rank)
		var next_rank := cur_rank + 1
		var bonus := str(def["rank_bonus_text"])
		if next_rank == 3:
			bonus += " + " + str(def["rank3_perk"])
		elif next_rank == 5:
			bonus += " + " + str(def["rank5_perk"])
		_detail_next.text = "Rank %d: %s" % [next_rank, bonus]
		_upgrade_btn.text = "UPGRADE  (%d G)" % cost
		_upgrade_btn.disabled = gold < cost


func show_title() -> void:
	_play_hud.visible = false
	_title_overlay.visible = true
	_level_overlay.visible = false
	_pause_overlay.visible = false
	_gameover_overlay.visible = false


func show_playing() -> void:
	_play_hud.visible = true
	_title_overlay.visible = false
	_level_overlay.visible = false
	_pause_overlay.visible = false
	_gameover_overlay.visible = false


func show_pause() -> void:
	_pause_overlay.visible = true


func hide_pause() -> void:
	_pause_overlay.visible = false


func update_stats(stats: Dictionary, minimap_data: Dictionary, player_count: int = 1) -> void:
	var hp_val := float(stats["hp"])
	var max_hp_val := maxf(1.0, float(stats["max_hp"]))
	_hp_bar.max_value = max_hp_val
	_hp_bar.value = hp_val
	_hp_label.text = "%d / %d" % [int(ceil(hp_val)), int(round(max_hp_val))]

	_xp_bar.max_value = maxf(1.0, float(stats["xp_to_next"]))
	_xp_bar.value = float(stats["xp"])

	_level_label.text = "LV %d" % int(stats["level"])
	_stage_label.text = "LEVEL %d • %s" % [int(stats.get("stage", 1)), str(stats.get("biome_name", "WOODS")).to_upper()]
	_gold_label.text = "%d" % int(stats.get("run_gold", 0))
	_kills_label.text = "%d" % int(stats["kills"])
	_players_label.text = "%dP" % maxi(1, player_count)

	var cd_left := float(stats.get("ability_cd_left", 0.0))
	if cd_left > 0.05:
		_skill_btn.disabled = true
		_skill_btn.text = "%.1fs" % cd_left
		_skill_cd_label.text = "CHARGING"
	else:
		_skill_btn.disabled = false
		_skill_btn.text = "SKILL"
		_skill_cd_label.text = "[E] READY"

	var show_boss := bool(stats.get("boss_alive", false)) and bool(stats.get("boss_engaged", false))
	_boss_box.visible = show_boss
	if show_boss:
		_boss_name_label.text = "BOSS: %s" % str(stats.get("boss_name", "BOSS")).to_upper()
		_boss_bar.max_value = maxf(1.0, float(stats.get("boss_max_hp", 1.0)))
		_boss_bar.value = float(stats.get("boss_hp", 0.0))

	_portal_hint.visible = bool(stats.get("portal_active", false))
	_minimap.set_data(minimap_data)


func show_loot_modal(title_text: String, subtitle_text: String, title_color: Color, choices: Array, current_levels: Dictionary, is_chest: bool) -> void:
	_level_title.text = title_text
	_level_title.add_theme_color_override("font_color", title_color)
	_level_sub.text = subtitle_text

	for child in _cards_box.get_children():
		child.queue_free()

	for item in choices:
		var id: String = item["id"]
		var color: Color = item["color"]
		var cur_lvl := int(current_levels.get(id, 0))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(310, 230)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_stylebox_override("normal", _make_box(COL_PANEL, color, 3, 4))
		btn.add_theme_stylebox_override("hover", _make_box(COL_PANEL_ALT, COL_GOLD, 3, 4))
		btn.add_theme_stylebox_override("pressed", _make_box(COL_PANEL_ALT, COL_TEXT, 4, 4))
		btn.pressed.connect(func() -> void:
			_level_overlay.visible = false
			upgrade_chosen.emit(id)
		)

		var pad := MarginContainer.new()
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 18)
		pad.add_theme_constant_override("margin_right", 18)
		pad.add_theme_constant_override("margin_top", 18)
		pad.add_theme_constant_override("margin_bottom", 18)
		btn.add_child(pad)

		var info := VBoxContainer.new()
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_theme_constant_override("separation", 10)
		pad.add_child(info)

		var tag := _make_label(str(item["tag"]), 16, color)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_child(tag)

		var ttl := _make_label(str(item["title"]), 25, COL_TEXT)
		ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ttl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(ttl)

		var dsc := _make_label(str(item["desc"]), 18, COL_MUTED)
		dsc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dsc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(dsc)

		var badge_txt := str(item.get("rarity", "LOOT")) if is_chest else ("LV %d → %d" % [cur_lvl, cur_lvl + 1])
		var lvl_badge := _make_label(badge_txt, 17, color)
		lvl_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_child(lvl_badge)

		_cards_box.add_child(btn)

	_level_overlay.visible = true


func show_game_over(stats: Dictionary, is_new_best: bool) -> void:
	_go_stage_val.text = "%d" % int(stats.get("stage", 1))
	_go_time_val.text = GameData.format_time(float(stats["elapsed"]))
	_go_kills_val.text = "%d" % int(stats["kills"])
	_go_gold_val.text = "+%d G" % int(stats.get("run_gold", 0))
	_go_new_best.visible = is_new_best
	_level_overlay.visible = false
	_pause_overlay.visible = false
	_gameover_overlay.visible = true


func _make_input(default_text: String, placeholder: String, min_w: int) -> LineEdit:
	var le := LineEdit.new()
	le.text = default_text
	le.placeholder_text = placeholder
	le.custom_minimum_size = Vector2(min_w, 40)
	le.add_theme_font_size_override("font_size", 15)
	le.add_theme_color_override("font_color", COL_TEXT)
	le.add_theme_stylebox_override("normal", _make_box(COL_BG, COL_BORDER, 2, 3))
	le.add_theme_stylebox_override("focus", _make_box(COL_BG, COL_GOLD, 2, 3))
	return le


func _make_pixel_rect(tex: Texture2D, sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = sz
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _make_box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb


func _make_pill(bg: Color, border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _make_box(bg, border, 2, 4))
	return p


func _make_icon_button(label_text: String, w: int, h: int) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(w, h)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_stylebox_override("normal", _make_box(COL_PANEL, COL_BORDER, 2, 4))
	btn.add_theme_stylebox_override("hover", _make_box(COL_PANEL_ALT, COL_GOLD, 2, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(COL_PANEL_ALT, COL_TEXT, 2, 4))
	return btn


func _make_primary_button(label_text: String, accent: Color, fg: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 62)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 24)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.72, 0.65, 0.6))
	btn.add_theme_stylebox_override("normal", _make_box(accent, Color(1, 1, 1, 0.45), 3, 4))
	btn.add_theme_stylebox_override("hover", _make_box(accent.lightened(0.1), COL_TEXT, 3, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(accent.darkened(0.15), COL_TEXT, 3, 4))
	btn.add_theme_stylebox_override("disabled", _make_box(Color("#2d2638"), Color("#4d4352"), 2, 4))
	return btn


func _make_secondary_button(label_text: String) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 54)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_stylebox_override("normal", _make_box(COL_PANEL_ALT, COL_BORDER, 2, 4))
	btn.add_theme_stylebox_override("hover", _make_box(COL_PANEL_ALT.lightened(0.1), COL_GOLD, 2, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(COL_PANEL, COL_TEXT, 2, 4))
	return btn
