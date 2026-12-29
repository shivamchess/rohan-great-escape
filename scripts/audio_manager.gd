extends Node

## Procedural cute cartoon SFX synthesizer using AudioStreamWAV (no external audio files needed).

const SAMPLE_RATE := 22050
var _cache: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var muted: bool = false


func _ready() -> void:
	for _i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_build_sounds()


func play_sfx(sfx_name: String, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	if muted:
		return
	if not _cache.has(sfx_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _cache[sfx_name]
			p.volume_db = volume_db
			p.pitch_scale = pitch_scale
			p.play()
			return
	_players[0].stream = _cache[sfx_name]
	_players[0].volume_db = volume_db
	_players[0].pitch_scale = pitch_scale
	_players[0].play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _tone(dur: float, f0: float, f1: float = -1.0, wave: String = "sine", decay: float = 4.0, amp: float = 0.45) -> PackedFloat32Array:
	var n := int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	if f1 < 0.0:
		f1 = f0
	for i in range(n):
		var t := float(i) / float(max(1, n))
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := exp(-t * decay)
		var s := 0.0
		match wave:
			"square":
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			"tri":
				s = (2.0 / PI) * asin(sin(phase))
			"noise":
				s = randf_range(-1.0, 1.0)
			_:
				s = sin(phase)
		out[i] = s * env * amp
	return out


func _concat(parts: Array) -> PackedFloat32Array:
	var total := 0
	for p in parts:
		total += p.size()
	var out := PackedFloat32Array()
	out.resize(total)
	var idx := 0
	for p in parts:
		for v in p:
			out[idx] = v
			idx += 1
	return out


func _build_sounds() -> void:
	_cache["ui_pop"] = _make_wav(_tone(0.08, 460, 740, "sine", 7.0, 0.3))
	_cache["step"] = _make_wav(_tone(0.06, 120, 70, "noise", 12.0, 0.14))
	_cache["pickup"] = _make_wav(_concat([_tone(0.07, 520, 620, "tri", 4.0, 0.32), _tone(0.11, 780, 980, "sine", 5.0, 0.35)]))
	_cache["key_jingle"] = _make_wav(_concat([_tone(0.05, 1900, 2100, "sine", 8.0, 0.25), _tone(0.07, 2400, 2200, "sine", 9.0, 0.22)]))
	_cache["unlock"] = _make_wav(_concat([_tone(0.06, 260, 320, "square", 8.0, 0.22), _tone(0.14, 520, 780, "tri", 5.0, 0.32)]))
	_cache["drawer"] = _make_wav(_tone(0.18, 220, 140, "tri", 3.5, 0.22))
	_cache["bark"] = _make_wav(_concat([_tone(0.10, 340, 220, "square", 5.0, 0.26), _tone(0.05, 0, 0, "sine", 1.0, 0.0), _tone(0.11, 410, 240, "square", 5.5, 0.28)]))
	_cache["munch"] = _make_wav(_concat([_tone(0.07, 420, 160, "noise", 10.0, 0.30), _tone(0.05, 0, 0, "sine", 1.0, 0.0), _tone(0.07, 460, 180, "noise", 10.0, 0.28)]))
	_cache["squeak"] = _make_wav(_concat([_tone(0.08, 1200, 1950, "sine", 4.0, 0.30), _tone(0.08, 1800, 1100, "sine", 4.0, 0.28)]))
	_cache["ball_bounce"] = _make_wav(_tone(0.11, 240, 95, "sine", 6.5, 0.38))
	_cache["cooker"] = _make_wav(_concat([_tone(0.32, 1650, 2150, "sine", 1.5, 0.26), _tone(0.28, 2150, 1900, "noise", 2.0, 0.16)]))
	_cache["shower"] = _make_wav(_tone(0.45, 900, 900, "noise", 1.0, 0.16))
	_cache["tv"] = _make_wav(_concat([_tone(0.09, 523, 523, "tri", 3.0, 0.22), _tone(0.09, 659, 659, "tri", 3.0, 0.22), _tone(0.12, 784, 784, "tri", 3.0, 0.25)]))
	_cache["alarm"] = _make_wav(_concat([_tone(0.08, 1300, 1300, "square", 3.0, 0.22), _tone(0.05, 880, 880, "square", 3.0, 0.18), _tone(0.08, 1300, 1300, "square", 3.0, 0.22), _tone(0.05, 880, 880, "square", 3.0, 0.18)]))
	_cache["whistle"] = _make_wav(_concat([_tone(0.14, 980, 1520, "sine", 2.5, 0.28), _tone(0.14, 1520, 1080, "sine", 3.0, 0.24)]))
	_cache["chappal_throw"] = _make_wav(_tone(0.22, 620, 210, "noise", 3.0, 0.30))
	_cache["chappal_bonk"] = _make_wav(_concat([_tone(0.07, 190, 55, "square", 8.0, 0.45), _tone(0.16, 480, 220, "sine", 4.5, 0.32)]))
	_cache["boing"] = _make_wav(_tone(0.42, 180, 540, "sine", 2.2, 0.38))
	_cache["door_bang"] = _make_wav(_concat([_tone(0.09, 130, 55, "square", 9.0, 0.34), _tone(0.08, 0, 0, "sine", 1.0, 0.0), _tone(0.09, 120, 50, "square", 9.0, 0.34)]))
	_cache["gasp"] = _make_wav(_tone(0.16, 390, 760, "tri", 3.5, 0.30))
	_cache["win"] = _make_wav(_concat([
		_tone(0.10, 523, 523, "tri", 2.5, 0.32),
		_tone(0.10, 659, 659, "tri", 2.5, 0.32),
		_tone(0.10, 784, 784, "tri", 2.5, 0.32),
		_tone(0.32, 1046, 1080, "sine", 2.0, 0.38),
	]))
