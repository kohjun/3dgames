extends Node

## Hybrid ElevenLabs Audio Manager + Procedural Synth Fallback.
## Automatically loads ElevenLabs BGM & SFX MP3 files from `res://assets/audio/*.mp3`
## directly from byte buffers (no Godot Editor `--import` required!).
## Falls back seamlessly to procedural spy-jazz / cartoon synth voices for any missing file.

const MIX_RATE: float = 22050.0
const AUDIO_DIR: String = "res://assets/audio/"

const CLIP_FILES := {
	"bgm_mart": "bgm_mart.mp3",
	"step": "sfx_step.mp3",
	"wobble": "sfx_wobble.mp3",
	"slip": "sfx_slip.mp3",
	"grab": "sfx_grab.mp3",
	"wrong": "sfx_wrong.mp3",
	"mustache": "sfx_mustache.mp3",
	"bluff": "sfx_bluff.mp3",
	"alert": "sfx_alert.mp3",
	"register": "sfx_register.mp3",
	"ping": "sfx_ping.mp3",
	"collapse": "sfx_collapse.mp3",
	"victory": "sfx_victory.mp3",
	"overlord": "sfx_overlord.mp3",
	"place": "sfx_place.mp3",
}

var muted: bool = false
var bgm_enabled: bool = true

var _mp3_clips: Dictionary = {} # key -> AudioStreamMP3
var _bgm_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0

# Procedural synth fallback + procedural sneaky bassline BGM fallback
var _synth_player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _voices: Array[Dictionary] = []
var _proc_bgm_active: bool = false
var _proc_bgm_timer: float = 0.0
var _proc_bgm_step: int = 0

const SNEAKY_BASS_NOTES := [
	130.81, 0.0, 155.56, 164.81, 196.00, 0.0, 185.00, 164.81,
	130.81, 0.0, 196.00, 185.00, 155.56, 146.83, 130.81, 98.00,
]
const SNEAKY_CHORD_NOTES := [
	0.0, 523.25, 0.0, 0.0, 0.0, 622.25, 0.0, 587.33,
	0.0, 523.25, 0.0, 0.0, 659.25, 0.0, 587.33, 0.0,
]


func _ready() -> void:
	_setup_players()
	reload_audio_assets()
	start_bgm()


func _setup_players() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -12.0
	add_child(_bgm_player)

	for _i in range(8):
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.5
		add_child(p)
		_sfx_pool.append(p)

	_synth_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.12
	_synth_player.stream = gen
	_synth_player.volume_db = -7.0
	add_child(_synth_player)
	_synth_player.play()
	_playback = _synth_player.get_stream_playback() as AudioStreamGeneratorPlayback


func reload_audio_assets() -> void:
	_mp3_clips.clear()
	for key in CLIP_FILES.keys():
		var path: String = AUDIO_DIR + str(CLIP_FILES[key])
		var stream := _load_mp3_buffer(path, key == "bgm_mart")
		if stream != null:
			_mp3_clips[key] = stream


func _load_mp3_buffer(res_path: String, should_loop: bool) -> AudioStreamMP3:
	if not FileAccess.file_exists(res_path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
	if bytes.size() < 256:
		return null
	# Reject accidental JSON error payloads
	if bytes[0] == 123: # '{'
		return null
	var mp3 := AudioStreamMP3.new()
	mp3.data = bytes
	mp3.loop = should_loop
	return mp3


func has_elevenlabs_audio() -> bool:
	return _mp3_clips.size() >= 4


func get_loaded_clip_count() -> int:
	return _mp3_clips.size()


func start_bgm() -> void:
	if muted or not bgm_enabled:
		_bgm_player.stop()
		_proc_bgm_active = false
		return

	if _mp3_clips.has("bgm_mart"):
		_proc_bgm_active = false
		if _bgm_player.stream != _mp3_clips["bgm_mart"] or not _bgm_player.playing:
			_bgm_player.stream = _mp3_clips["bgm_mart"]
			_bgm_player.play()
	else:
		_bgm_player.stop()
		_proc_bgm_active = true


func set_suspicion_tension(suspicion_pct: float) -> void:
	var t := clampf((suspicion_pct - 45.0) / 55.0, 0.0, 1.0)
	_bgm_player.pitch_scale = lerpf(1.0, 1.12, t)


func toggle_mute() -> bool:
	muted = not muted
	_bgm_player.volume_db = -80.0 if muted else -12.0
	_synth_player.volume_db = -80.0 if muted else -7.0
	for p in _sfx_pool:
		p.volume_db = -80.0 if muted else -4.5
	if muted:
		_bgm_player.stream_paused = true
	else:
		_bgm_player.stream_paused = false
		start_bgm()
	return muted


func _play_clip(key: String, vol_db: float = -4.5, pitch_min: float = 0.96, pitch_max: float = 1.04) -> bool:
	if muted:
		return true
	if not _mp3_clips.has(key):
		return false

	var p: AudioStreamPlayer = _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	p.stop()
	p.stream = _mp3_clips[key]
	p.volume_db = vol_db
	p.pitch_scale = randf_range(pitch_min, pitch_max)
	p.play()
	return true


func _process(delta: float) -> void:
	if _proc_bgm_active and not muted and bgm_enabled:
		_proc_bgm_timer -= delta
		if _proc_bgm_timer <= 0.0:
			_proc_bgm_timer = 0.24
			var bnote: float = SNEAKY_BASS_NOTES[_proc_bgm_step % SNEAKY_BASS_NOTES.size()]
			var cnote: float = SNEAKY_CHORD_NOTES[_proc_bgm_step % SNEAKY_CHORD_NOTES.size()]
			if bnote > 0.0:
				_add_voice(bnote, bnote * 0.98, 0.19, "triangle", 0.09)
			if cnote > 0.0:
				_add_voice(cnote, cnote, 0.09, "sine", 0.05)
			_proc_bgm_step = (_proc_bgm_step + 1) % SNEAKY_BASS_NOTES.size()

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
	if _voices.size() > 18:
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
	if _play_clip("step", -7.0, 0.90, 1.12):
		return
	var j := randf_range(0.88, 1.15)
	_add_voice(135.0 * j, 62.0 * j, 0.065, "triangle", 0.20)
	_add_voice(620.0 * j, 220.0, 0.035, "noise", 0.06)


func play_wobble() -> void:
	if _play_clip("wobble", -5.0, 0.94, 1.08):
		return
	_add_voice(260.0, 175.0, 0.14, "sine", 0.16)
	_add_voice(175.0, 310.0, 0.12, "sine", 0.12, 0.08)


func play_slip() -> void:
	if _play_clip("slip", -3.5, 0.95, 1.06):
		return
	_add_voice(520.0, 1180.0, 0.11, "sine", 0.22)
	_add_voice(1180.0, 180.0, 0.16, "triangle", 0.20, 0.09)


func play_grab() -> void:
	if _play_clip("grab", -4.0, 0.96, 1.06):
		return
	_add_voice(340.0, 680.0, 0.09, "triangle", 0.24)
	_add_voice(680.0, 920.0, 0.08, "sine", 0.18, 0.05)


func play_mustache_fix() -> void:
	if _play_clip("mustache", -4.0, 0.96, 1.06):
		return
	_add_voice(240.0, 520.0, 0.06, "noise", 0.16)
	_add_voice(480.0, 740.0, 0.08, "triangle", 0.20, 0.04)


func play_drop() -> void:
	if _play_clip("wrong", -4.5, 0.95, 1.05):
		return
	_add_voice(280.0, 110.0, 0.12, "square", 0.14)
	_add_voice(180.0, 80.0, 0.09, "noise", 0.10, 0.02)


func play_alien_bluff() -> void:
	if _play_clip("bluff", -3.0, 0.94, 1.08):
		return
	_add_voice(310.0, 520.0, 0.09, "triangle", 0.20, 0.0)
	_add_voice(520.0, 390.0, 0.09, "sine", 0.20, 0.09)
	_add_voice(410.0, 620.0, 0.11, "triangle", 0.18, 0.18)


func play_suspicion_alert() -> void:
	if _play_clip("alert", -3.5, 0.98, 1.04):
		return
	_add_voice(680.0, 980.0, 0.09, "square", 0.15, 0.0)
	_add_voice(980.0, 1240.0, 0.14, "square", 0.14, 0.09)


func play_register_ding() -> void:
	if _play_clip("register", -2.5, 1.0, 1.0):
		return
	_add_voice(1046.5, 1046.5, 0.09, "sine", 0.24, 0.0)
	_add_voice(1567.98, 1567.98, 0.26, "sine", 0.24, 0.08)


func play_ping() -> void:
	if _play_clip("ping", -4.5, 0.98, 1.03):
		return
	_add_voice(880.0, 880.0, 0.06, "sine", 0.18, 0.0)
	_add_voice(1318.5, 1318.5, 0.10, "sine", 0.18, 0.06)


func play_collapse() -> void:
	if _play_clip("collapse", -2.5, 0.96, 1.04):
		return
	_add_voice(420.0, 95.0, 0.32, "square", 0.18, 0.0)
	_add_voice(220.0, 60.0, 0.28, "noise", 0.16, 0.04)


func play_victory() -> void:
	if _play_clip("victory", -2.0, 1.0, 1.0):
		return
	var notes: Array = [523.25, 659.25, 783.99, 1046.5, 1318.51]
	for i in range(notes.size()):
		_add_voice(notes[i], notes[i], 0.22 if i == 4 else 0.10, "triangle", 0.22, i * 0.09)


func play_overlord_decree() -> void:
	if _play_clip("overlord", -2.5, 0.98, 1.02):
		return
	_add_voice(220.0, 330.0, 0.14, "square", 0.16, 0.0)
	_add_voice(330.0, 260.0, 0.14, "triangle", 0.18, 0.12)
	_add_voice(440.0, 587.33, 0.22, "triangle", 0.20, 0.24)


func play_place() -> void:
	if _play_clip("place", -3.5, 0.94, 1.06):
		return
	_add_voice(195.0, 92.0, 0.09, "triangle", 0.24, 0.0)
	_add_voice(440.0, 260.0, 0.05, "noise", 0.10, 0.02)

