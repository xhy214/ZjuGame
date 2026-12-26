extends Node
class_name SfxManager

const MIX_RATE: int = 22050
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _idx: int = 0


func setup() -> void:
	_streams["bat_swing"] = _synth(0.13, 320.0, 110.0, 0.55, 0.40)
	_streams["pistol_shot"] = _synth(0.12, 680.0, 120.0, 0.68, 0.48)
	_streams["shotgun_blast"] = _synth(0.24, 290.0, 58.0, 0.85, 0.58)
	_streams["rifle_shot"] = _synth(0.10, 760.0, 145.0, 0.65, 0.44)
	_streams["reload"] = _synth(0.11, 950.0, 1280.0, 0.20, 0.35)
	_streams["block_place"] = _synth(0.08, 280.0, 190.0, 0.38, 0.44)
	_streams["block_hit"] = _synth(0.07, 210.0, 120.0, 0.52, 0.36)
	_streams["block_break"] = _synth(0.18, 240.0, 75.0, 0.78, 0.48)
	_streams["eat_food"] = _synth_chime([523.25, 659.25, 783.99], 0.22)
	_streams["checkout_scan"] = _synth_chime([880.0, 1174.66], 0.16)
	_streams["sleep_chime"] = _synth_chime([392.0, 493.88, 587.33, 783.99], 0.38)
	_streams["c4_boom"] = _synth(0.36, 150.0, 36.0, 0.88, 0.62)
	_streams["night_siren"] = _synth(0.45, 440.0, 620.0, 0.10, 0.36)
	_streams["coin"] = _synth(0.09, 1046.5, 1396.9, 0.04, 0.32)
	_streams["goose_honk"] = _synth(0.16, 520.0, 430.0, 0.30, 0.36)
	_streams["ebike_horn"] = _synth_chime([987.77, 987.77], 0.15)

	for _i in range(16):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


func play(key: String, vol_db: float = -4.0, pitch: float = 1.0) -> void:
	if not _streams.has(key) or _pool.is_empty():
		return
	var p := _pool[_idx]
	_idx = (_idx + 1) % _pool.size()
	p.stream = _streams[key]
	p.volume_db = vol_db
	p.pitch_scale = clampf(pitch, 0.5, 2.2)
	p.play()


func _synth(dur: float, f0: float, f1: float, noise_mix: float, amp: float) -> AudioStreamWAV:
	var count := int(dur * float(MIX_RATE))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f0 * 17.0 + f1 * 11.0)

	for i in range(count):
		var t := float(i) / float(maxi(1, count - 1))
		var env := pow(1.0 - t, 1.55)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(MIX_RATE)
		var wave := sin(phase) * 0.72 + sin(phase * 2.0) * 0.28
		var n := rng.randf_range(-1.0, 1.0)
		var s := (wave * (1.0 - noise_mix) + n * noise_mix) * env * amp
		data.encode_s16(i * 2, clampi(int(s * 32767.0), -32768, 32767))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = data
	return wav


func _synth_chime(notes: Array, dur: float) -> AudioStreamWAV:
	var count := int(dur * float(MIX_RATE))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count - 1))
		var ni := mini(notes.size() - 1, int(t * float(notes.size())))
		var freq: float = float(notes[ni])
		phase += TAU * freq / float(MIX_RATE)
		var env := 1.0 - t * 0.65
		var s := (sin(phase) * 0.75 + sin(phase * 2.0) * 0.25) * env * 0.36
		data.encode_s16(i * 2, clampi(int(s * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = data
	return wav
