extends Node

## Zero-asset procedural cartoon SFX generator using Godot 4 AudioStreamGenerator.

const MIX_RATE: float = 22050.0

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _voices: Array[Dictionary] = []
var muted: bool = false


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.12
	_player.stream = gen
	_player.volume_db = -6.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func toggle_mute() -> bool:
	muted = not muted
	_player.volume_db = -80.0 if muted else -6.0
	return muted


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames_available := _playback.get_frames_available()
	if frames_available <= 0:
		return

	for _i in range(frames_available):
		var sample: float = 0.0
		var v_idx := _voices.size() - 1
		while v_idx >= 0:
			var v: Dictionary = _voices[v_idx]
			if v["delay"] > 0.0:
				v["delay"] -= 1.0 / MIX_RATE
				v_idx -= 1
				continue

			var t: float = v["t"]
			var dur: float = v["dur"]
			if t >= dur:
				_voices.remove_at(v_idx)
				v_idx -= 1
				continue

			var p: float = t / dur
			var freq: float = lerpf(v["f0"], v["f1"], p)
			v["phase"] = fmod(v["phase"] + freq / MIX_RATE, 1.0)
			var ph: float = v["phase"]
			var raw: float = 0.0
			match v["wave"]:
				"sine":
					raw = sin(ph * TAU)
				"square":
					raw = 1.0 if ph < 0.5 else -1.0
				"triangle":
					raw = 1.0 - 4.0 * absf(ph - 0.5)
				"noise":
					raw = randf_range(-1.0, 1.0)
				_:
					raw = sin(ph * TAU)

			var env: float = minf(1.0, t / 0.008) * (1.0 - p)
			sample += raw * env * v["amp"]
			v["t"] = t + 1.0 / MIX_RATE
			v_idx -= 1

		sample = clampf(sample, -0.85, 0.85)
		_playback.push_frame(Vector2(sample, sample))


func _add_voice(f0: float, f1: float, dur: float, wave: String = "triangle", amp: float = 0.22, delay: float = 0.0) -> void:
	if muted:
		return
	if _voices.size() > 16:
		_voices.pop_front()
	_voices.append({
		"f0": f0,
		"f1": f1,
		"dur": maxf(0.02, dur),
		"wave": wave,
		"amp": amp,
		"delay": delay,
		"t": 0.0,
		"phase": 0.0,
	})


func play_step() -> void:
	var j := randf_range(0.88, 1.15)
	_add_voice(135.0 * j, 62.0 * j, 0.065, "triangle", 0.20)
	_add_voice(620.0 * j, 220.0, 0.035, "noise", 0.06)


func play_wobble() -> void:
	_add_voice(260.0, 175.0, 0.14, "sine", 0.16)
	_add_voice(175.0, 310.0, 0.12, "sine", 0.12, 0.08)


func play_grab() -> void:
	_add_voice(340.0, 680.0, 0.09, "triangle", 0.24)
	_add_voice(680.0, 920.0, 0.08, "sine", 0.18, 0.05)


func play_drop() -> void:
	_add_voice(280.0, 110.0, 0.12, "square", 0.14)
	_add_voice(180.0, 80.0, 0.09, "noise", 0.10, 0.02)


func play_alien_bluff() -> void:
	# Goofy alien warble trying to sound human
	_add_voice(310.0, 520.0, 0.09, "triangle", 0.20, 0.0)
	_add_voice(520.0, 390.0, 0.09, "sine", 0.20, 0.09)
	_add_voice(410.0, 620.0, 0.11, "triangle", 0.18, 0.18)


func play_suspicion_alert() -> void:
	_add_voice(680.0, 980.0, 0.09, "square", 0.15, 0.0)
	_add_voice(980.0, 1240.0, 0.14, "square", 0.14, 0.09)


func play_register_ding() -> void:
	_add_voice(1046.5, 1046.5, 0.09, "sine", 0.24, 0.0)
	_add_voice(1567.98, 1567.98, 0.26, "sine", 0.24, 0.08)


func play_ping() -> void:
	_add_voice(880.0, 880.0, 0.06, "sine", 0.18, 0.0)
	_add_voice(1318.5, 1318.5, 0.10, "sine", 0.18, 0.06)


func play_collapse() -> void:
	_add_voice(420.0, 95.0, 0.32, "square", 0.18, 0.0)
	_add_voice(220.0, 60.0, 0.28, "noise", 0.16, 0.04)


func play_victory() -> void:
	var notes := [523.25, 659.25, 783.99, 1046.5, 1318.51]
	for i in range(notes.size()):
		_add_voice(notes[i], notes[i], 0.22 if i == 4 else 0.10, "triangle", 0.22, i * 0.09)
