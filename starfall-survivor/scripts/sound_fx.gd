class_name SoundFX
extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 10

var muted: bool = false
var music_muted: bool = false

var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _next_player: int = 0
var _streams: Dictionary = {}
var _xp_combo: int = 0
var _xp_combo_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	_music_player.volume_db = -14.0
	add_child(_music_player)

	_build_streams()
	_music_player.stream = _synth_medieval_bgm()
	if not music_muted:
		_music_player.play()


func _process(delta: float) -> void:
	if _xp_combo_timer > 0.0:
		_xp_combo_timer -= delta
		if _xp_combo_timer <= 0.0:
			_xp_combo = 0


func set_muted(value: bool) -> void:
	muted = value


func toggle_mute() -> bool:
	muted = not muted
	return muted


func set_music_muted(value: bool) -> void:
	music_muted = value
	if _music_player != null:
		if music_muted:
			_music_player.stop()
		elif not _music_player.playing:
			_music_player.play()


func toggle_music() -> bool:
	set_music_muted(not music_muted)
	return music_muted


func play_shoot() -> void:
	_play("shoot", -14.0, randf_range(0.92, 1.1))


func play_hit() -> void:
	_play("hit", -16.0, randf_range(0.9, 1.16))


func play_enemy_die(is_heavy: bool = false) -> void:
	if is_heavy:
		_play("die_heavy", -7.0, randf_range(0.85, 0.98))
	else:
		_play("die", -12.0, randf_range(0.9, 1.18))


func play_boss_die() -> void:
	_play("boss_die", -5.0, 1.0)


func play_xp() -> void:
	var pitch := 1.0 + minf(float(_xp_combo), 12.0) * 0.055
	_xp_combo += 1
	_xp_combo_timer = 0.45
	_play("xp", -13.0, pitch)


func play_level_up() -> void:
	_play("level_up", -6.0, 1.0)


func play_player_hit() -> void:
	_play("player_hit", -5.0, randf_range(0.92, 1.04))


func play_ability() -> void:
	_play("ability", -6.0, randf_range(0.96, 1.05))


func play_coin() -> void:
	_play("coin", -11.0, randf_range(0.96, 1.08))


func play_heal() -> void:
	_play("heal", -8.0, 1.0)


func play_chest() -> void:
	_play("chest", -5.0, 1.0)


func play_portal() -> void:
	_play("portal", -6.0, 1.0)


func play_upgrade() -> void:
	_play("upgrade", -6.0, 1.0)


func play_click() -> void:
	_play("click", -10.0, 1.05)


func play_game_over() -> void:
	_play("game_over", -6.0, 1.0)


func _play(key: String, volume_db: float, pitch_scale: float) -> void:
	if muted:
		return
	var stream: AudioStreamWAV = _streams.get(key)
	if stream == null:
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()


func _build_streams() -> void:
	_streams["shoot"] = _synth_sweep(0.06, 760.0, 260.0, 0.34, "square", 0.004)
	_streams["hit"] = _synth_sweep(0.04, 300.0, 120.0, 0.28, "triangle", 0.002)
	_streams["die"] = _synth_noise_pop(0.09, 260.0, 75.0, 0.42)
	_streams["die_heavy"] = _synth_noise_pop(0.22, 180.0, 42.0, 0.58)
	_streams["boss_die"] = _synth_arpeggio([293.66, 220.0, 174.61, 146.83, 110.0], 0.09, 0.52)
	_streams["xp"] = _synth_sweep(0.07, 580.0, 980.0, 0.3, "sine", 0.005)
	_streams["level_up"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.075, 0.42)
	_streams["player_hit"] = _synth_noise_pop(0.2, 150.0, 38.0, 0.65)
	_streams["ability"] = _synth_sweep(0.28, 420.0, 110.0, 0.48, "square", 0.008)
	_streams["coin"] = _synth_arpeggio([987.77, 1318.51], 0.055, 0.34)
	_streams["heal"] = _synth_arpeggio([523.25, 659.25, 783.99], 0.07, 0.34)
	_streams["chest"] = _synth_arpeggio([587.33, 739.99, 880.0, 1174.66], 0.085, 0.44)
	_streams["portal"] = _synth_sweep(0.45, 220.0, 880.0, 0.38, "triangle", 0.02)
	_streams["upgrade"] = _synth_arpeggio([440.0, 554.37, 659.25, 880.0], 0.075, 0.44)
	_streams["click"] = _synth_sweep(0.04, 540.0, 720.0, 0.28, "sine", 0.004)
	_streams["game_over"] = _synth_arpeggio([392.0, 329.63, 261.63, 196.0], 0.13, 0.44)


func _make_wav(samples: PackedByteArray, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size() / 2
	return wav


func _osc(wave: String, phase: float) -> float:
	var t := fposmod(phase, 1.0)
	match wave:
		"square":
			return 1.0 if t < 0.5 else -1.0
		"pulse":
			return 1.0 if t < 0.25 else -1.0
		"triangle":
			return 4.0 * t - 1.0 if t < 0.5 else 3.0 - 4.0 * t
		_:
			return sin(phase * TAU)


func _synth_sweep(duration: float, f0: float, f1: float, gain: float, wave: String, attack: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var u := clampf(t / duration, 0.0, 1.0)
		var freq := lerpf(f0, f1, u)
		phase += freq / float(SAMPLE_RATE)
		var env := (t / attack) if (t < attack and attack > 0.0) else pow(1.0 - u, 1.65)
		var s := clampf(_osc(wave, phase) * env * gain, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	return _make_wav(data)


func _synth_noise_pop(duration: float, f0: float, f1: float, gain: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	for i in range(count):
		var u := float(i) / float(maxi(count - 1, 1))
		phase += lerpf(f0, f1, u) / float(SAMPLE_RATE)
		var env := pow(1.0 - u, 2.0)
		var tone := sin(phase * TAU) * 0.55
		var noise := rng.randf_range(-1.0, 1.0) * 0.45 * (1.0 - u * 0.6)
		var s := clampf((tone + noise) * env * gain, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	return _make_wav(data)


func _synth_arpeggio(notes: Array, note_dur: float, gain: float) -> AudioStreamWAV:
	var total_dur := note_dur * float(notes.size())
	var count := int(total_dur * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var idx := mini(int(t / note_dur), notes.size() - 1)
		var local_u := fmod(t, note_dur) / note_dur
		phase += float(notes[idx]) / float(SAMPLE_RATE)
		var env := clampf(local_u / 0.08, 0.0, 1.0) * pow(1.0 - local_u, 1.35)
		var wave := sin(phase * TAU) * 0.72 + sin(phase * TAU * 2.0) * 0.28
		var s := clampf(wave * env * gain, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	return _make_wav(data)


func _synth_medieval_bgm() -> AudioStreamWAV:
	# Heroic 8-bar D-Dorian / minor medieval adventure loop (64 eighth-note steps @ 136 BPM)
	var step_dur := 60.0 / 136.0 * 0.5 # eighth note ~0.2206s
	var steps := 64
	var total_samples := int(float(steps) * step_dur * float(SAMPLE_RATE))
	var data := PackedByteArray()
	data.resize(total_samples * 2)

	# Note frequencies (0 = rest)
	var n := {
		"R": 0.0,
		"A2": 110.0, "Bb2": 116.54, "C3": 130.81, "D3": 146.83, "E3": 164.81, "F3": 174.61, "G3": 196.0, "A3": 220.0,
		"C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.0, "A4": 440.0, "Bb4": 466.16,
		"C5": 523.25, "D5": 587.33, "E5": 659.25, "F5": 698.46, "G5": 783.99,
	}

	# 8 bars x 8 eighth-notes = 64 steps (Dm -> C -> Bb -> A -> Dm -> F -> G -> A)
	var lead := [
		"D4", "R", "F4", "G4", "A4", "R", "G4", "F4",
		"E4", "R", "C4", "E4", "G4", "R", "F4", "E4",
		"F4", "R", "D4", "F4", "Bb4", "R", "A4", "G4",
		"A4", "R", "E4", "R", "A4", "G4", "F4", "E4",
		"D4", "A4", "D5", "R", "C5", "A4", "G4", "F4",
		"A4", "C5", "F5", "R", "E5", "C5", "A4", "R",
		"G4", "R", "Bb4", "A4", "G4", "F4", "E4", "D4",
		"E4", "R", "A4", "R", "A4", "R", "R", "R",
	]
	var bass := [
		"D3", "R", "D3", "R", "A2", "R", "D3", "R",
		"C3", "R", "C3", "R", "G3", "R", "C3", "R",
		"Bb2", "R", "Bb2", "R", "F3", "R", "Bb2", "R",
		"A2", "R", "E3", "R", "A2", "C3", "E3", "A2",
		"D3", "R", "A2", "R", "D3", "R", "F3", "R",
		"F3", "R", "C3", "R", "F3", "R", "A3", "R",
		"G3", "R", "D3", "R", "G3", "R", "Bb2", "R",
		"A2", "R", "E3", "R", "A2", "R", "E3", "R",
	]
	var arp_chords := [
		["D4", "F4", "A4"], ["C4", "E4", "G4"], ["Bb4", "D4", "F4"], ["A4", "C4", "E4"],
		["D4", "F4", "A4"], ["F4", "A4", "C5"], ["G4", "Bb4", "D5"], ["A4", "C5", "E5"],
	]

	var lead_phase := 0.0
	var bass_phase := 0.0
	var arp_phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	var samples_per_step := float(SAMPLE_RATE) * step_dur
	for i in range(total_samples):
		var step := mini(int(float(i) / samples_per_step), steps - 1)
		var local_u := fposmod(float(i), samples_per_step) / samples_per_step
		var bar := step / 8

		var lf := float(n.get(lead[step], 0.0))
		var bf := float(n.get(bass[step], 0.0))
		var chord: Array = arp_chords[bar]
		var af := float(n.get(chord[step % 3], 0.0))

		var mix := 0.0
		if lf > 0.0:
			lead_phase += lf / float(SAMPLE_RATE)
			var l_env := clampf(local_u / 0.06, 0.0, 1.0) * pow(1.0 - local_u, 0.55)
			mix += _osc("pulse", lead_phase) * l_env * 0.22

		if bf > 0.0:
			bass_phase += bf / float(SAMPLE_RATE)
			var b_env := clampf(local_u / 0.05, 0.0, 1.0) * pow(1.0 - local_u, 0.75)
			mix += _osc("triangle", bass_phase) * b_env * 0.34

		if af > 0.0:
			arp_phase += af / float(SAMPLE_RATE)
			var a_env := pow(1.0 - local_u, 1.8)
			mix += _osc("square", arp_phase) * a_env * 0.085

		# Crisp chiptune snare/hat tick on off-beats
		if step % 2 == 1 and local_u < 0.22:
			mix += rng.randf_range(-1.0, 1.0) * (1.0 - local_u / 0.22) * 0.09

		# Soft kick punch on downbeats
		if step % 4 == 0 and local_u < 0.18:
			var ku := local_u / 0.18
			mix += sin(ku * TAU * 2.5 * (1.0 - ku * 0.45)) * (1.0 - ku) * 0.2

		var s := clampf(mix, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))

	return _make_wav(data, true)
