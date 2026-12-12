extends Node

# Procedural Synthwave SFX & Music Loop Generator (zero external audio files needed!)

const MIX_RATE := 22050
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _player_idx: int = 0

func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -14.0
	add_child(_music_player)

	_build_sounds()
	if GameState.music_enabled:
		start_music()

func start_music() -> void:
	if not _streams.has("music"):
		return
	if not _music_player.playing:
		_music_player.stream = _streams["music"]
		_music_player.play()

func stop_music() -> void:
	_music_player.stop()

func toggle_music() -> bool:
	GameState.music_enabled = not GameState.music_enabled
	if GameState.music_enabled:
		start_music()
	else:
		stop_music()
	return GameState.music_enabled

func play(sound_name: String, pitch_scale: float = 1.0, volume_offset: float = 0.0) -> void:
	if not _streams.has(sound_name):
		return
	var p := _players[_player_idx]
	_player_idx = (_player_idx + 1) % _players.size()
	p.stream = _streams[sound_name]
	p.pitch_scale = pitch_scale
	p.volume_db = -6.0 + volume_offset
	p.play()

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	wav.data = data
	return wav

func _build_sounds() -> void:
	_streams["jump"] = _synth_sweep(240.0, 620.0, 0.13, "square", 0.35)
	_streams["double_jump"] = _synth_sweep(420.0, 1080.0, 0.16, "triangle", 0.42)
	_streams["dash"] = _synth_dash()
	_streams["boost"] = _synth_arpeggio([330.0, 440.0, 659.25, 880.0], 0.055, "saw", 0.36)
	_streams["orb"] = _synth_arpeggio([587.33, 880.0], 0.045, "triangle", 0.38)
	_streams["smash"] = _synth_smash()
	_streams["hurt"] = _synth_sweep(280.0, 75.0, 0.24, "saw", 0.45)
	_streams["land"] = _synth_sweep(130.0, 55.0, 0.06, "triangle", 0.25)
	_streams["win"] = _synth_arpeggio([440.0, 554.37, 659.25, 880.0, 1108.73], 0.09, "square", 0.38)
	_streams["music"] = _synth_retrowave_loop()

func _osc(phase: float, kind: String) -> float:
	var f := fposmod(phase, 1.0)
	if kind == "square":
		return 1.0 if f < 0.5 else -1.0
	elif kind == "saw":
		return 2.0 * f - 1.0
	elif kind == "triangle":
		return 4.0 * absf(f - 0.5) - 1.0
	return sin(phase * TAU)

func _synth_sweep(f0: float, f1: float, dur: float, kind: String, amp: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(f0, f1, t)
		phase += freq / float(MIX_RATE)
		var env := (1.0 - t) * (1.0 - t)
		buf[i] = _osc(phase, kind) * env * amp
	return _make_wav(buf)

func _synth_arpeggio(freqs: Array, step_dur: float, kind: String, amp: float) -> AudioStreamWAV:
	var step_n := int(step_dur * MIX_RATE)
	var n := step_n * freqs.size()
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var idx := mini(i / step_n, freqs.size() - 1)
		var local_t := float(i % step_n) / float(step_n)
		phase += float(freqs[idx]) / float(MIX_RATE)
		var env := (1.0 - local_t * 0.6) * (1.0 - float(i) / float(n) * 0.5)
		buf[i] = _osc(phase, kind) * env * amp
	return _make_wav(buf)

func _synth_dash() -> AudioStreamWAV:
	var dur := 0.19
	var n := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(n):
		var t := float(i) / float(n)
		phase += lerpf(210.0, 90.0, t) / float(MIX_RATE)
		var noise := rng.randf_range(-1.0, 1.0)
		var env := pow(1.0 - t, 1.5)
		buf[i] = (noise * 0.35 + _osc(phase, "saw") * 0.45) * env * 0.45
	return _make_wav(buf)

func _synth_smash() -> AudioStreamWAV:
	var dur := 0.22
	var n := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	for i in range(n):
		var t := float(i) / float(n)
		phase += lerpf(160.0, 48.0, t) / float(MIX_RATE)
		var env := pow(1.0 - t, 1.8)
		buf[i] = (_osc(phase, "square") * 0.55 + rng.randf_range(-0.5, 0.5)) * env * 0.5
	return _make_wav(buf)

func _synth_retrowave_loop() -> AudioStreamWAV:
	# 128 BPM driving 16th-note synthwave bass + sparkly arp (2 bars = 3.75 sec)
	var bpm := 128.0
	var step_dur := 60.0 / bpm / 4.0 # 16th note
	var steps := 32
	var step_n := int(step_dur * MIX_RATE)
	var total_n := step_n * steps
	var buf := PackedFloat32Array()
	buf.resize(total_n)

	# Bass progression: A1 -> F1 -> C2 -> G1 (8 steps each)
	var bass_notes := [55.0, 55.0, 55.0, 55.0, 55.0, 55.0, 55.0, 55.0,
		43.65, 43.65, 43.65, 43.65, 43.65, 43.65, 43.65, 43.65,
		65.41, 65.41, 65.41, 65.41, 65.41, 65.41, 65.41, 65.41,
		49.00, 49.00, 49.00, 49.00, 49.00, 49.00, 49.00, 49.00]
	var arp_notes := [
		220.0, 329.63, 440.0, 329.63, 220.0, 329.63, 440.0, 523.25,
		174.61, 261.63, 349.23, 261.63, 174.61, 261.63, 349.23, 440.0,
		261.63, 329.63, 392.00, 523.25, 261.63, 329.63, 392.00, 523.25,
		196.00, 293.66, 392.00, 293.66, 196.00, 293.66, 392.00, 493.88
	]

	var b_phase := 0.0
	var a_phase := 0.0
	for s in range(steps):
		var bf: float = bass_notes[s]
		var af: float = arp_notes[s]
		var is_kick := (s % 4 == 0)
		for j in range(step_n):
			var idx := s * step_n + j
			var t := float(j) / float(step_n)
			b_phase += bf / float(MIX_RATE)
			a_phase += af / float(MIX_RATE)
			var b_env := pow(1.0 - t, 1.4)
			var a_env := pow(1.0 - t, 2.2)
			var bass := _osc(b_phase, "saw") * 0.24 * b_env
			var arp := _osc(a_phase, "triangle") * 0.14 * a_env
			var kick := 0.0
			if is_kick and t < 0.55:
				var kt := t / 0.55
				kick = sin(lerpf(115.0, 36.0, kt) * kt * 0.35 * TAU) * (1.0 - kt) * 0.32
			buf[idx] = clampf(bass + arp + kick, -0.95, 0.95)
	return _make_wav(buf, true)
