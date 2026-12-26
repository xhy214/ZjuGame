extends Node
class_name SfxManager

const MIX_RATE: int = 24000
const DT: float = 1.0 / float(MIX_RATE)
const BGM_RATE: int = 16000
const BGM_DT: float = 1.0 / float(BGM_RATE)
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _idx: int = 0
var _bgm_player: AudioStreamPlayer = null
var _bgm_key: String = ""
var _bgm_urgent: bool = false
var _bgm_apply_pending: bool = false
var bgm_muted: bool = false
var _last_play_ms: Dictionary = {}


func setup() -> void:
	# --- Firearms, Melee & Hit Feedback ---
	_streams["pistol_shot"] = _make_pistol_shot()
	_streams["rifle_shot"] = _make_rifle_shot()
	_streams["shotgun_blast"] = _make_shotgun_blast()
	_streams["reload"] = _make_reload_out()
	_streams["reload_done"] = _make_reload_in()
	_streams["bat_swing"] = _make_bat_swing()
	_streams["bat_hit"] = _make_aluminum_bat_ping()
	_streams["hit_tick"] = _make_hit_tick()
	_streams["headshot_ding"] = _make_headshot_ding()

	# --- Player Movement, Voice & Tactile UI ---
	_streams["step_run"] = _make_footstep()
	_streams["jump_pop"] = _make_jump_pop()
	_streams["land_thud"] = _make_land_thud()
	_streams["player_oof"] = _make_player_oof_voice()
	_streams["npc_hello"] = _make_npc_hello_voice()
	_streams["slot_tick"] = _make_slot_tick()

	# --- Fortification, Traps & Demolition ---
	_streams["block_place"] = _make_block_place()
	_streams["block_remove"] = _make_block_remove()
	_streams["block_hit"] = _make_block_hit()
	_streams["block_break"] = _make_block_break()
	_streams["zap_shock"] = _make_electric_zap()
	_streams["c4_boom"] = _make_c4_explosion()

	# --- ZJU Campus Life & Phase Transitions ---
	_streams["checkout_scan"] = _make_campus_card_beep()
	_streams["forge_clang"] = _make_anvil_forge()
	_streams["eat_food"] = _make_eat_meal()
	_streams["drink_americano"] = _make_iced_americano()
	_streams["sleep_chime"] = _make_sleep_lullaby()
	_streams["dawn_bell"] = _make_dawn_belltower()
	_streams["night_siren"] = _make_night_siren()
	_streams["coin"] = _make_coin_clink()

	# --- All 8 ZJU Iconic Monster Voices ("配音") ---
	_streams["senior_ddl"] = _make_senior_ddl_voice()
	_streams["goose_honk"] = _make_goose_honk()
	_streams["ebike_horn"] = _make_ebike_horn()
	_streams["cc98_chirp"] = _make_cc98_voice()
	_streams["error_502"] = _make_error_502_chord()
	_streams["course_buzz"] = _make_course_roulette_buzz()
	_streams["run_whistle"] = _make_pe_whistle()
	_streams["boar_grunt"] = _make_boar_grunt()

	for _i in range(24):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bgm_player)


func play(key: String, vol_db: float = -4.0, pitch: float = 1.0, min_gap_ms: int = 0) -> void:
	if not _streams.has(key) or _pool.is_empty():
		return
	if min_gap_ms > 0:
		var now := Time.get_ticks_msec()
		if now - int(_last_play_ms.get(key, -99999)) < min_gap_ms:
			return
		_last_play_ms[key] = now
	var p := _pool[_idx]
	_idx = (_idx + 1) % _pool.size()
	p.stream = _streams[key]
	p.volume_db = vol_db
	p.pitch_scale = clampf(pitch, 0.5, 2.4)
	p.play()


func _ensure_bgm_stream(mode: String) -> void:
	if _streams.has(mode):
		return
	if mode == "bgm_day":
		_streams["bgm_day"] = _make_day_campus_groove()
	elif mode == "bgm_night":
		_streams["bgm_night"] = _make_night_action_bgm()


func set_bgm_mode(mode: String, urgent: bool = false) -> void:
	if _bgm_player == null:
		return
	_bgm_urgent = urgent
	if bgm_muted or mode == "":
		if _bgm_player.playing:
			_bgm_player.stop()
		_bgm_key = mode
		return
	if not _streams.has(mode):
		# Defer first-time BGM synthesis until after the current frame draws so Home Menu / Night transition renders instantly!
		_bgm_key = mode
		if not _bgm_apply_pending:
			_bgm_apply_pending = true
			call_deferred("_apply_deferred_bgm")
		return
	_play_or_update_bgm(mode, urgent)


func _apply_deferred_bgm() -> void:
	_bgm_apply_pending = false
	if bgm_muted or _bgm_key == "" or _bgm_player == null:
		return
	_ensure_bgm_stream(_bgm_key)
	_play_or_update_bgm(_bgm_key, _bgm_urgent)
	# Pre-warm the companion track silently during idle Menu/Day time so switching Day <-> Night takes 0 ms!
	var other := "bgm_night" if _bgm_key == "bgm_day" else "bgm_day"
	if not _streams.has(other) and is_inside_tree():
		get_tree().create_timer(0.35).timeout.connect(func():
			if is_instance_valid(self):
				_ensure_bgm_stream(other)
		)


func _play_or_update_bgm(mode: String, urgent: bool) -> void:
	if not _streams.has(mode):
		return
	var target_db := -11.5 if mode == "bgm_night" else -13.5
	var target_pitch := (1.045 if urgent else 1.0) if mode == "bgm_night" else 1.0
	if _bgm_player.stream != _streams[mode] or not _bgm_player.playing:
		_bgm_key = mode
		_bgm_player.stream = _streams[mode]
		_bgm_player.volume_db = target_db
		_bgm_player.pitch_scale = target_pitch
		_bgm_player.play()
	else:
		_bgm_key = mode
		_bgm_player.volume_db = target_db
		_bgm_player.pitch_scale = target_pitch


func toggle_bgm_mute() -> bool:
	bgm_muted = not bgm_muted
	if bgm_muted and _bgm_player != null:
		_bgm_player.stop()
	elif not bgm_muted and _bgm_key != "":
		set_bgm_mode(_bgm_key, false)
	return bgm_muted


# ---------------------------------------------------------------------------
# DSP Helpers: Soft Saturation, SVF Formant Filter, Stamp Mixer & WAV Packer
# ---------------------------------------------------------------------------
static func _pack_wav(buf: PackedFloat32Array, gain: float = 0.92, looped: bool = false, rate: int = MIX_RATE) -> AudioStreamWAV:
	var n := buf.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	var fade_in := 0 if looped else mini(40, n / 4)
	var fade_out := 0 if looped else mini(110, n / 3)
	for i in n:
		var s := tanh(buf[i] * gain) * 0.92
		if not looped:
			if i < fade_in:
				s *= float(i) / float(maxi(1, fade_in))
			elif i > n - fade_out:
				s *= float(n - i) / float(maxi(1, fade_out))
		data.encode_s16(i * 2, clampi(int(s * 32767.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	wav.data = data
	return wav


static func _svf_coeff(fc: float) -> float:
	return 2.0 * sin(PI * clampf(fc, 25.0, float(MIX_RATE) * 0.41) / float(MIX_RATE))


static func _add_slapback(buf: PackedFloat32Array, delay_sec: float, feedback: float) -> void:
	var d := int(delay_sec * float(MIX_RATE))
	if d <= 0 or d >= buf.size():
		return
	for i in range(d, buf.size()):
		buf[i] += buf[i - d] * feedback


static func _stamp_loop(dst: PackedFloat32Array, src: PackedFloat32Array, start_idx: int, gain: float) -> void:
	var total := dst.size()
	var sn := src.size()
	for i in sn:
		var idx := (start_idx + i) % total
		dst[idx] += src[i] * gain


# ---------------------------------------------------------------------------
# 1. Dynamic Seamless-Loop BGM Synthesizer (Fast Sample-Stamped Sequencer!)
# ---------------------------------------------------------------------------
func _render_drum_kick(dur: float, f_top: float, f_sub: float) -> PackedFloat32Array:
	var n := int(dur * BGM_RATE)
	var b := PackedFloat32Array()
	b.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) * BGM_DT
		ph += TAU * (f_sub + (f_top - f_sub) * exp(-t * 42.0)) * BGM_DT
		var click := sin(TAU * 1600.0 * t) * exp(-t * 140.0) * 0.35
		b[i] = (tanh(sin(ph) * 1.6) + click) * exp(-t * 16.0)
	return b


func _render_drum_snare(dur: float, tone_f: float, snappy: float) -> PackedFloat32Array:
	var n := int(dur * BGM_RATE)
	var b := PackedFloat32Array()
	b.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var lp := 0.0
	var bp := 0.0
	var f := 2.0 * sin(PI * 2200.0 / float(BGM_RATE))
	for i in n:
		var t := float(i) * BGM_DT
		var w := rng.randf_range(-1.0, 1.0)
		bp += f * (w - lp - 0.5 * bp)
		lp += f * bp
		var body := sin(TAU * tone_f * t) * exp(-t * 38.0) * 0.55
		b[i] = body + bp * exp(-t * 26.0) * snappy
	return b


func _render_hihat(dur: float, decay: float) -> PackedFloat32Array:
	var n := int(dur * BGM_RATE)
	var b := PackedFloat32Array()
	b.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var prev := 0.0
	for i in n:
		var t := float(i) * BGM_DT
		var w := rng.randf_range(-1.0, 1.0)
		var hp := w - prev
		prev = w * 0.72
		b[i] = hp * exp(-t * decay) * 0.55
	return b


func _render_synth_note(freq: float, dur: float, bright: float, brassy: bool) -> PackedFloat32Array:
	var n := int(dur * BGM_RATE)
	var b := PackedFloat32Array()
	b.resize(n)
	var ph := 0.0
	var ph2 := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) * BGM_DT
		var u := t / dur
		ph += TAU * freq * BGM_DT
		ph2 += TAU * (freq * 1.005) * BGM_DT
		var raw: float
		if brassy:
			var saw1 := fposmod(ph / TAU, 1.0) * 2.0 - 1.0
			var saw2 := fposmod(ph2 / TAU, 1.0) * 2.0 - 1.0
			raw = (saw1 + saw2) * 0.42 + (0.35 if sin(ph * 0.5) >= 0.0 else -0.35)
		else:
			raw = sin(ph) * 0.65 + sin(ph * 2.0) * 0.24 * exp(-t * 8.0) + sin(ph * 3.0) * 0.12 * exp(-t * 15.0)
		var fc := clampf(freq * (1.8 + bright * exp(-t * 7.5)), 40.0, float(BGM_RATE) * 0.40)
		lp += (2.0 * sin(PI * fc / float(BGM_RATE))) * (raw - lp)
		var env := smoothstep(0.0, 0.008, t) * exp(-t * (3.2 if brassy else 5.2)) * (1.0 - smoothstep(0.86, 1.0, u))
		b[i] = lp * env
	return b


func _make_day_campus_groove() -> AudioStreamWAV:
	var step_sec := 60.0 / 116.0 / 4.0
	var step_samples := int(round(step_sec * BGM_RATE))
	var total := step_samples * 128
	var buf := PackedFloat32Array()
	buf.resize(total)

	var kick := _render_drum_kick(0.16, 145.0, 48.0)
	var rim := _render_drum_snare(0.11, 260.0, 0.65)
	var hat_c := _render_hihat(0.045, 75.0)
	var hat_o := _render_hihat(0.12, 24.0)

	# Chord progression across 8 bars (2 bars each or 1 bar harmonic rhythm): Cmaj7 - Am7 - Fmaj7 - G6
	var chords := [
		[261.63, 329.63, 392.00, 493.88], # Cmaj7
		[220.00, 261.63, 329.63, 392.00], # Am7
		[174.61, 261.63, 349.23, 440.00], # Fmaj7
		[196.00, 246.94, 329.63, 392.00]  # G6
	]
	var bass_roots := [130.81, 110.00, 87.31, 98.00]
	var note_cache: Dictionary = {}
	var get_n := func(f: float, d: float, br: float, saw: bool) -> PackedFloat32Array:
		var k := "%.1f_%.2f_%d" % [f, d, 1 if saw else 0]
		if not note_cache.has(k):
			note_cache[k] = _render_synth_note(f, d, br, saw)
		return note_cache[k]

	# Catchy bouncy campus marimba/bell melody (Bars 1..8)
	var melody := {
		0: 523.25, 3: 659.25, 6: 783.99, 10: 659.25, 12: 587.33,
		16: 523.25, 19: 440.00, 22: 523.25, 26: 659.25,
		32: 440.00, 35: 523.25, 38: 698.46, 42: 659.25, 44: 523.25,
		48: 587.33, 51: 659.25, 54: 783.99, 58: 880.00, 60: 783.99,
		64: 1046.50, 67: 987.77, 70: 783.99, 74: 659.25, 76: 783.99,
		80: 880.00, 83: 783.99, 86: 659.25, 90: 523.25,
		96: 698.46, 99: 783.99, 102: 880.00, 106: 659.25,
		112: 587.33, 115: 659.25, 118: 783.99, 122: 587.33
	}

	for step in 128:
		var pos := step * step_samples
		var bar := (step / 16) % 4
		var s16 := step % 16

		# Bouncy syncopated drum groove
		if s16 in [0, 7, 10]:
			_stamp_loop(buf, kick, pos, 0.52)
		if s16 in [4, 12]:
			_stamp_loop(buf, rim, pos, 0.42)
		if s16 % 2 == 0:
			_stamp_loop(buf, hat_o if s16 == 14 else hat_c, pos, 0.24 if s16 % 4 == 0 else 0.16)

		# Syncopated walking funk bass
		var bf: float = float(bass_roots[bar])
		if s16 in [0, 3, 6, 10, 14]:
			var mult := 1.5 if s16 == 14 else (2.0 if s16 == 6 else 1.0)
			_stamp_loop(buf, get_n.call(bf * mult, step_sec * 2.4, 2.2, true), pos, 0.34)

		# Warm electric-piano offbeat chord stabs
		if s16 in [0, 6, 12]:
			var ch: Array = chords[bar]
			var g := 0.16 if s16 == 0 else 0.12
			for cf in ch:
				_stamp_loop(buf, get_n.call(float(cf), step_sec * 3.5, 1.8, false), pos, g)

		# Bright campus marimba melody
		if melody.has(step):
			_stamp_loop(buf, get_n.call(float(melody[step]), step_sec * 3.0, 3.2, false), pos, 0.28)

	return _pack_wav(buf, 0.85, true, BGM_RATE)


func _make_night_action_bgm() -> AudioStreamWAV:
	var step_sec := 60.0 / 138.0 / 4.0
	var step_samples := int(round(step_sec * BGM_RATE))
	var total := step_samples * 128
	var buf := PackedFloat32Array()
	buf.resize(total)

	var kick := _render_drum_kick(0.17, 175.0, 44.0)
	var snare := _render_drum_snare(0.14, 205.0, 0.92)
	var hat_c := _render_hihat(0.04, 85.0)
	var hat_o := _render_hihat(0.11, 28.0)

	# Heroic minor progression: Am - F - Dm - E7 (repeats twice across 8 bars with octave melody climax in Bars 5..8!)
	var bass_roots := [110.00, 87.31, 73.42, 82.41]
	var arp_chords := [
		[220.00, 261.63, 329.63, 440.00], # Am
		[174.61, 220.00, 261.63, 349.23], # F
		[146.83, 220.00, 293.66, 349.23], # Dm
		[164.81, 246.94, 329.63, 415.30]  # E7
	]
	var note_cache: Dictionary = {}
	var get_n := func(f: float, d: float, br: float, saw: bool) -> PackedFloat32Array:
		var k := "%.1f_%.2f_%d" % [f, d, 1 if saw else 0]
		if not note_cache.has(k):
			note_cache[k] = _render_synth_note(f, d, br, saw)
		return note_cache[k]

	var lead := {
		0: 440.00, 3: 523.25, 6: 659.25, 10: 587.33, 12: 523.25, 14: 493.88,
		16: 523.25, 20: 440.00, 22: 349.23, 26: 440.00, 28: 523.25,
		32: 587.33, 35: 659.25, 38: 698.46, 42: 659.25, 44: 587.33,
		48: 659.25, 52: 493.88, 54: 523.25, 58: 659.25, 60: 830.61,
		# Climax variation in Bars 5..8!
		64: 880.00, 67: 783.99, 70: 659.25, 74: 587.33, 76: 659.25,
		80: 698.46, 83: 659.25, 86: 523.25, 90: 440.00, 92: 523.25,
		96: 587.33, 99: 698.46, 102: 880.00, 106: 783.99, 108: 698.46,
		112: 659.25, 115: 830.61, 118: 987.77, 122: 830.61, 124: 659.25
	}

	for step in 128:
		var pos := step * step_samples
		var bar := (step / 16) % 4
		var s16 := step % 16

		# Driving four-on-the-floor + syncopated action kick & snare
		if s16 in [0, 4, 8, 12, 14]:
			_stamp_loop(buf, kick, pos, 0.62 if s16 % 4 == 0 else 0.42)
		if s16 in [4, 12] or (step >= 124 and s16 % 2 == 0):
			_stamp_loop(buf, snare, pos, 0.54)
		_stamp_loop(buf, hat_o if s16 % 4 == 2 else hat_c, pos, 0.25 if s16 % 4 == 2 else 0.14)

		# Driving 16th-note octaver synthwave bass (sidechain-ducked on beats 0,4,8,12!)
		var bf: float = float(bass_roots[bar])
		var oct := 2.0 if (s16 % 2 == 1) else 1.0
		var duck := 0.22 if (s16 % 4 == 0) else 0.40
		_stamp_loop(buf, get_n.call(bf * oct, step_sec * 1.35, 3.4, true), pos, duck)

		# Fast background pulse arpeggio
		if s16 % 2 == 0:
			var arp_f: float = float(arp_chords[bar][(s16 / 2) % 4])
			_stamp_loop(buf, get_n.call(arp_f, step_sec * 1.6, 2.5, false), pos, 0.13)

		# Heroic synth lead riff
		if lead.has(step):
			_stamp_loop(buf, get_n.call(float(lead[step]), step_sec * 3.1, 4.2, true), pos, 0.28)

	return _pack_wav(buf, 0.88, true, BGM_RATE)


# ---------------------------------------------------------------------------
# 2. Weapons, Melee & Combat Feedback
# ---------------------------------------------------------------------------
func _make_pistol_shot() -> AudioStreamWAV:
	var n := int(0.19 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var ph := 0.0
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		var f_body := 70.0 + 210.0 * exp(-t * 58.0)
		ph += TAU * f_body * DT
		var body := sin(ph) * exp(-t * 28.0) * 0.95
		var white := rng.randf_range(-1.0, 1.0)
		var f := _svf_coeff(2350.0 * exp(-t * 14.0) + 420.0)
		bp += f * (white - lp - 0.55 * bp)
		lp += f * bp
		var crack := bp * exp(-t * 36.0) * 1.15
		var clink := 0.0
		if t > 0.030 and t < 0.068:
			var tc := t - 0.030
			clink = (sin(TAU * 3150.0 * tc) + 0.6 * sin(TAU * 4780.0 * tc)) * exp(-tc * 95.0) * 0.28
		buf[i] = body + crack + clink
	_add_slapback(buf, 0.048, 0.20)
	return _pack_wav(buf, 0.95)


func _make_rifle_shot() -> AudioStreamWAV:
	var n := int(0.15 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5562
	var ph := 0.0
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		var f_body := 54.0 + 165.0 * exp(-t * 68.0)
		ph += TAU * f_body * DT
		var body := tanh(sin(ph) * 1.7) * exp(-t * 34.0) * 0.92
		var white := rng.randf_range(-1.0, 1.0)
		var f := _svf_coeff(1650.0 * exp(-t * 16.0) + 340.0)
		bp += f * (white - lp - 0.48 * bp)
		lp += f * bp
		var bark := (bp * 1.1 + lp * 0.45) * exp(-t * 38.0)
		var bolt := 0.0
		if t > 0.022 and t < 0.052:
			var tb := t - 0.022
			bolt = (sin(TAU * 2680.0 * tb) + 0.7 * sin(TAU * 4120.0 * tb)) * exp(-tb * 115.0) * 0.30
		buf[i] = body + bark + bolt
	_add_slapback(buf, 0.036, 0.16)
	return _pack_wav(buf, 0.92)


func _make_shotgun_blast() -> AudioStreamWAV:
	var n := int(0.42 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12007
	var ph := 0.0
	var lp := 0.0
	var bp := 0.0
	var r_lp := 0.0
	var r_bp := 0.0
	for i in n:
		var t := float(i) * DT
		var f_sub := 34.0 + 98.0 * exp(-t * 28.0)
		ph += TAU * f_sub * DT
		var boom := tanh(sin(ph) * 2.1) * exp(-t * 12.5) * 1.10
		var white := rng.randf_range(-1.0, 1.0)
		var f := _svf_coeff(1350.0 * exp(-t * 10.0) + 210.0)
		bp += f * (white - lp - 0.62 * bp)
		lp += f * bp
		var blast := (lp * 0.8 + bp * 0.95) * exp(-t * 15.0)
		var pump := 0.0
		for pt: float in [0.21, 0.285]:
			if t >= pt and t < pt + 0.055:
				var tp: float = t - pt
				var fc := 2100.0 if pt < 0.25 else 2850.0
				var fp := _svf_coeff(fc)
				r_bp += fp * (white - r_lp - 0.35 * r_bp)
				r_lp += fp * r_bp
				var metal := sin(TAU * (fc * 0.82) * tp) * exp(-tp * 90.0) * 0.25
				pump += (r_bp * exp(-tp * 65.0) * 0.55) + metal
		buf[i] = boom + blast + pump
	_add_slapback(buf, 0.058, 0.22)
	return _pack_wav(buf, 0.98)


func _make_reload_out() -> AudioStreamWAV:
	var n := int(0.18 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		var click := (sin(TAU * 2240.0 * t) + 0.6 * sin(TAU * 3510.0 * t)) * exp(-t * 130.0) * 0.65
		var slide := 0.0
		if t > 0.025:
			var ts := t - 0.025
			var f := _svf_coeff(1200.0 + ts * 4500.0)
			bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.5 * bp)
			lp += f * bp
			slide = bp * sin(clampf(ts / 0.14, 0.0, 1.0) * PI) * 0.38
		buf[i] = click + slide
	return _pack_wav(buf, 0.88)


func _make_reload_in() -> AudioStreamWAV:
	var n := int(0.22 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4402
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		var seat := (sin(TAU * (180.0 * exp(-t * 35.0) + 90.0) * t) * 0.7 + sin(TAU * 1850.0 * t) * 0.4) * exp(-t * 65.0)
		var bolt := 0.0
		if t >= 0.095:
			var tb := t - 0.095
			var f := _svf_coeff(3100.0)
			bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.3 * bp)
			lp += f * bp
			bolt = (bp * 0.55 + sin(TAU * 2760.0 * tb) * 0.45 + sin(TAU * 4280.0 * tb) * 0.30) * exp(-tb * 75.0)
		buf[i] = seat + bolt
	return _pack_wav(buf, 0.90)


func _make_bat_swing() -> AudioStreamWAV:
	var n := int(0.18 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3101
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		var u := t / 0.18
		var env := sin(u * PI) * pow(1.0 - u, 0.45)
		var f := _svf_coeff(210.0 + sin(u * PI) * 540.0)
		bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.38 * bp)
		lp += f * bp
		buf[i] = bp * env * 1.15
	return _pack_wav(buf, 0.85)


func _make_aluminum_bat_ping() -> AudioStreamWAV:
	var n := int(0.30 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3109
	var ph_thud := 0.0
	for i in n:
		var t := float(i) * DT
		ph_thud += TAU * (85.0 + 190.0 * exp(-t * 55.0)) * DT
		var thwack := (sin(ph_thud) * 0.85 + rng.randf_range(-1.0, 1.0) * exp(-t * 95.0) * 0.5) * exp(-t * 35.0)
		var ping := (
			sin(TAU * 1215.0 * t) * exp(-t * 14.0) * 0.52
			+ sin(TAU * 2248.0 * t) * exp(-t * 18.0) * 0.36
			+ sin(TAU * 3510.0 * t) * exp(-t * 26.0) * 0.20
		)
		buf[i] = thwack + ping
	return _pack_wav(buf, 0.92)


func _make_hit_tick() -> AudioStreamWAV:
	var n := int(0.048 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) * DT
		ph += TAU * (140.0 + 360.0 * exp(-t * 110.0)) * DT
		buf[i] = (sin(ph) * 0.75 + sin(TAU * 1950.0 * t) * exp(-t * 140.0) * 0.55) * exp(-t * 68.0)
	return _pack_wav(buf, 0.78)


func _make_headshot_ding() -> AudioStreamWAV:
	var n := int(0.20 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) * DT
		var click := sin(TAU * 920.0 * t) * exp(-t * 110.0) * 0.45
		var bell := (
			sin(TAU * 2420.0 * t) * exp(-t * 19.0) * 0.58
			+ sin(TAU * 3645.0 * t) * exp(-t * 25.0) * 0.34
			+ sin(TAU * 5120.0 * t) * exp(-t * 36.0) * 0.18
		)
		buf[i] = click + bell
	return _pack_wav(buf, 0.88)


# ---------------------------------------------------------------------------
# 3. Player Movement, Human Vocalizations & Tactile UI
# ---------------------------------------------------------------------------
func _make_footstep() -> AudioStreamWAV:
	# Bouncy sneaker step tap on campus turf/paving
	var n := int(0.075 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		var f := _svf_coeff(620.0 * exp(-t * 22.0) + 180.0)
		bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.55 * bp)
		lp += f * bp
		var heel := sin(TAU * (125.0 * exp(-t * 45.0) + 55.0) * t) * exp(-t * 58.0) * 0.65
		buf[i] = heel + bp * exp(-t * 42.0) * 0.72
	return _pack_wav(buf, 0.72)


func _make_jump_pop() -> AudioStreamWAV:
	# Energetic upward sneaker spring-off whoosh
	var n := int(0.12 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) * DT
		var u := t / 0.12
		ph += TAU * (145.0 + 290.0 * pow(u, 0.7)) * DT
		buf[i] = sin(ph) * sin(u * PI) * 0.68
	return _pack_wav(buf, 0.76)


func _make_land_thud() -> AudioStreamWAV:
	var n := int(0.09 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2029
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) * DT
		ph += TAU * (52.0 + 95.0 * exp(-t * 60.0)) * DT
		lp += 0.25 * (rng.randf_range(-1.0, 1.0) - lp)
		buf[i] = (sin(ph) * 0.8 + lp * 0.45) * exp(-t * 40.0)
	return _pack_wav(buf, 0.78)


func _make_player_oof_voice() -> AudioStreamWAV:
	# Stylized student vocal grunt ("唔呃！") via 2-formant vocal tract synthesis + impact thump
	var n := int(0.19 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	var lp1 := 0.0; var bp1 := 0.0
	var lp2 := 0.0; var bp2 := 0.0
	for i in n:
		var t := float(i) * DT
		var u := t / 0.19
		var f0 := 178.0 - 46.0 * u
		ph += TAU * f0 * DT
		var glottal := (fposmod(ph / TAU, 1.0) * 2.0 - 1.0) * 0.75 + sin(ph) * 0.35
		# "Uh" vowel formants: F1 ~ 460 Hz, F2 ~ 1120 Hz
		var c1 := _svf_coeff(460.0)
		bp1 += c1 * (glottal - lp1 - 0.24 * bp1); lp1 += c1 * bp1
		var c2 := _svf_coeff(1120.0)
		bp2 += c2 * (glottal - lp2 - 0.22 * bp2); lp2 += c2 * bp2
		var env := smoothstep(0.0, 0.015, t) * (1.0 - smoothstep(0.11, 0.19, t))
		var thump := sin(TAU * 90.0 * t) * exp(-t * 55.0) * 0.55
		buf[i] = (bp1 * 0.85 + bp2 * 0.50) * env + thump
	return _pack_wav(buf, 0.88)


func _make_npc_hello_voice() -> AudioStreamWAV:
	# Cheerful Animal-Crossing-style two-syllable NPC greeting voice ("欢迎♪" vowel formants!)
	var n := int(0.24 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	var lp1 := 0.0; var bp1 := 0.0
	var lp2 := 0.0; var bp2 := 0.0
	for i in n:
		var t := float(i) * DT
		var syl1 := t < 0.095
		var syl2 := t >= 0.115
		if not syl1 and not syl2:
			buf[i] = 0.0
			continue
		var f0 := 285.0 if syl1 else (345.0 + (t - 0.115) * 220.0)
		ph += TAU * f0 * DT
		var glottal := (fposmod(ph / TAU, 1.0) * 2.0 - 1.0) * 0.65 + sin(ph) * 0.4
		# Syllable 1 "a" (720/1240 Hz) -> Syllable 2 "i" (360/2150 Hz)
		var c1 := _svf_coeff(720.0 if syl1 else 380.0)
		bp1 += c1 * (glottal - lp1 - 0.25 * bp1); lp1 += c1 * bp1
		var c2 := _svf_coeff(1240.0 if syl1 else 2100.0)
		bp2 += c2 * (glottal - lp2 - 0.25 * bp2); lp2 += c2 * bp2
		var env := sin((t / 0.095 if syl1 else (t - 0.115) / 0.125) * PI)
		buf[i] = (bp1 * 0.72 + bp2 * 0.55) * env * 0.85
	return _pack_wav(buf, 0.84)


func _make_slot_tick() -> AudioStreamWAV:
	var n := int(0.028 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) * DT
		buf[i] = (sin(TAU * 1680.0 * t) * 0.55 + sin(TAU * 2950.0 * t) * 0.35) * exp(-t * 145.0)
	return _pack_wav(buf, 0.65)


# ---------------------------------------------------------------------------
# 4. Building, Traps & Demolition
# ---------------------------------------------------------------------------
func _make_block_place() -> AudioStreamWAV:
	var n := int(0.13 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6101
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) * DT
		ph += TAU * (62.0 + 115.0 * exp(-t * 55.0)) * DT
		lp += 0.22 * (rng.randf_range(-1.0, 1.0) - lp)
		var thud := (sin(ph) * 0.85 + lp * 0.60) * exp(-t * 36.0)
		var tap := 0.0
		if t > 0.020:
			var tt := t - 0.020
			tap = (sin(TAU * 680.0 * tt) * 0.35 + lp * 0.45) * exp(-tt * 75.0)
		buf[i] = thud + tap
	return _pack_wav(buf, 0.88)


func _make_block_remove() -> AudioStreamWAV:
	var n := int(0.11 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) * DT
		ph += TAU * (165.0 + t * 2100.0) * DT
		buf[i] = (sin(ph) * 0.72 + sin(TAU * 1320.0 * t) * exp(-t * 95.0) * 0.35) * exp(-t * 32.0)
	return _pack_wav(buf, 0.82)


func _make_block_hit() -> AudioStreamWAV:
	var n := int(0.10 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6105
	var ph := 0.0
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		ph += TAU * (75.0 + 130.0 * exp(-t * 60.0)) * DT
		var f := _svf_coeff(980.0)
		bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.45 * bp)
		lp += f * bp
		buf[i] = (sin(ph) * 0.70 + bp * 0.85) * exp(-t * 42.0)
	return _pack_wav(buf, 0.84)


func _make_block_break() -> AudioStreamWAV:
	var n := int(0.32 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6199
	var hits := [0.0, 0.048, 0.105, 0.172]
	var freqs := [155.0, 128.0, 182.0, 108.0]
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		var f := _svf_coeff(1150.0 * exp(-t * 3.5) + 320.0)
		bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.5 * bp)
		lp += f * bp
		var s := bp * exp(-t * 8.5) * 0.42
		for k in hits.size():
			var dt_h: float = t - float(hits[k])
			if dt_h >= 0.0 and dt_h < 0.12:
				var fh: float = float(freqs[k])
				s += (sin(TAU * fh * dt_h) * 0.65 + bp * 0.75) * exp(-dt_h * 38.0) * (1.0 - float(k) * 0.15)
		buf[i] = s
	return _pack_wav(buf, 0.92)


func _make_electric_zap() -> AudioStreamWAV:
	var n := int(0.17 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7788
	var ph := 0.0
	var bp := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) * DT
		var gate := 1.0 if sin(TAU * 46.0 * t) > -0.25 else 0.25
		ph += TAU * (180.0 + 90.0 * sin(TAU * 120.0 * t)) * DT
		var saw := (fposmod(ph / TAU, 1.0) * 2.0 - 1.0) * 0.45
		var f := _svf_coeff(2600.0 + 950.0 * sin(TAU * 73.0 * t))
		bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.25 * bp)
		lp += f * bp
		buf[i] = (saw + bp * 0.85) * gate * exp(-t * 11.5)
	return _pack_wav(buf, 0.82)


func _make_c4_explosion() -> AudioStreamWAV:
	var n := int(0.76 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40404
	var ph := 0.0
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		if t < 0.085:
			var on_beep := (t < 0.034) or (t >= 0.046 and t < 0.080)
			buf[i] = (sin(TAU * 2950.0 * t) * 0.62) if on_beep else 0.0
			continue
		var tb := t - 0.085
		ph += TAU * (24.0 + 86.0 * exp(-tb * 14.0)) * DT
		var rumble := tanh(sin(ph) * 2.4) * exp(-tb * 4.8) * 1.15
		var f := _svf_coeff(2400.0 * exp(-tb * 9.0) + 145.0)
		bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.55 * bp)
		lp += f * bp
		buf[i] = rumble + (lp * 1.05 + bp * 0.85) * exp(-tb * 6.2)
	_add_slapback(buf, 0.075, 0.26)
	return _pack_wav(buf, 0.98)


# ---------------------------------------------------------------------------
# 5. ZJU Campus Life & Phase Transitions
# ---------------------------------------------------------------------------
func _make_campus_card_beep() -> AudioStreamWAV:
	var n := int(0.24 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) * DT
		var s := 0.0
		if t < 0.078:
			var env := 1.0 - smoothstep(0.055, 0.078, t)
			s += (sin(TAU * 2480.0 * t) * 0.72 + sin(TAU * 4960.0 * t) * 0.14) * env
		if t >= 0.090:
			var tc := t - 0.090
			var f := 1318.5 if tc < 0.055 else 1760.0
			var tl := tc if tc < 0.055 else (tc - 0.055)
			s += (sin(TAU * f * tc) * 0.52 + sin(TAU * f * 2.0 * tc) * 0.16) * exp(-tl * 22.0)
		buf[i] = s
	return _pack_wav(buf, 0.86)


func _make_anvil_forge() -> AudioStreamWAV:
	var n := int(0.46 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8812
	var lp := 0.0
	var bp := 0.0
	for i in n:
		var t := float(i) * DT
		var strike := (
			sin(TAU * 880.0 * t) * exp(-t * 9.5) * 0.55
			+ sin(TAU * 1408.0 * t) * exp(-t * 12.0) * 0.42
			+ sin(TAU * 2340.0 * t) * exp(-t * 17.0) * 0.28
			+ sin(TAU * 3690.0 * t) * exp(-t * 28.0) * 0.16
			+ sin(TAU * 145.0 * t) * exp(-t * 45.0) * 0.55
		)
		var hiss := 0.0
		if t >= 0.12:
			var th := t - 0.12
			var f := _svf_coeff(3200.0 * exp(-th * 3.0) + 900.0)
			bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.6 * bp)
			lp += f * bp
			hiss = bp * sin(clampf(th / 0.34, 0.0, 1.0) * PI) * 0.34
		buf[i] = strike + hiss
	return _pack_wav(buf, 0.92)


func _make_eat_meal() -> AudioStreamWAV:
	var n := int(0.38 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5170
	var lp := 0.0
	var bp := 0.0
	var bites := [0.0, 0.085, 0.165]
	var notes := [523.25, 659.25, 783.99]
	for i in n:
		var t := float(i) * DT
		var f := _svf_coeff(1450.0)
		bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.45 * bp)
		lp += f * bp
		var s := 0.0
		for b: float in bites:
			var tb: float = t - b
			if tb >= 0.0 and tb < 0.065:
				s += (bp * 0.85 + sin(TAU * 220.0 * tb) * 0.35) * exp(-tb * 52.0)
		if t >= 0.16:
			var tc := t - 0.16
			var ni := mini(2, int(tc / 0.068))
			var tn := tc - float(ni) * 0.068
			var fn: float = float(notes[ni])
			s += (sin(TAU * fn * tc) * 0.48 + sin(TAU * fn * 2.0 * tc) * 0.16) * exp(-tn * 16.0)
		buf[i] = s
	return _pack_wav(buf, 0.88)


func _make_iced_americano() -> AudioStreamWAV:
	var n := int(0.36 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var clinks := [0.0, 0.058, 0.118]
	var c_freqs := [2820.0, 3410.0, 3080.0]
	var notes := [587.33, 739.99, 880.0, 1174.66]
	for i in n:
		var t := float(i) * DT
		var s := 0.0
		for k in clinks.size():
			var tk: float = t - float(clinks[k])
			if tk >= 0.0 and tk < 0.07:
				var fc: float = float(c_freqs[k])
				s += (sin(TAU * fc * tk) * 0.50 + sin(TAU * fc * 1.47 * tk) * 0.32) * exp(-tk * 68.0)
		if t >= 0.13:
			var tc := t - 0.13
			var ni := mini(3, int(tc / 0.052))
			var tn := tc - float(ni) * 0.052
			var fn: float = float(notes[ni])
			s += (sin(TAU * fn * tc) * 0.44 + sin(TAU * fn * 2.0 * tc) * 0.15) * exp(-tn * 18.0)
		buf[i] = s
	return _pack_wav(buf, 0.88)


func _make_sleep_lullaby() -> AudioStreamWAV:
	var notes := [392.00, 493.88, 587.33, 739.99, 783.99]
	var n := int(0.56 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) * DT
		var s := 0.0
		for k in notes.size():
			var onset := float(k) * 0.082
			if t >= onset:
				var tn := t - onset
				var fn: float = float(notes[k])
				s += (sin(TAU * fn * tn) * 0.38 + sin(TAU * fn * 2.0 * tn) * 0.12 + sin(TAU * fn * 3.0 * tn) * 0.04) * exp(-tn * 7.5)
		buf[i] = s
	return _pack_wav(buf, 0.88)


func _make_dawn_belltower() -> AudioStreamWAV:
	var notes := [523.25, 659.25, 783.99, 1046.50]
	var onsets := [0.0, 0.11, 0.22, 0.34]
	var n := int(0.85 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) * DT
		var s := 0.0
		for k in notes.size():
			var onset: float = float(onsets[k])
			if t >= onset:
				var tn := t - onset
				var fn: float = float(notes[k])
				var decay := 4.2 if k == 3 else 7.2
				s += (
					sin(TAU * fn * tn) * 0.42
					+ sin(TAU * fn * 2.0 * tn) * 0.18
					+ sin(TAU * fn * 2.99 * tn) * 0.09 * exp(-tn * 11.0)
				) * exp(-tn * decay)
		buf[i] = s
	return _pack_wav(buf, 0.90)


func _make_night_siren() -> AudioStreamWAV:
	var n := int(1.02 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph1 := 0.0
	var ph2 := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) * DT
		var u := t / 1.02
		var sweep := sin(pow(u, 0.78) * PI)
		var f1 := 205.0 + 215.0 * sweep
		var f2 := f1 * 1.498
		ph1 += TAU * f1 * DT
		ph2 += TAU * f2 * DT
		var raw := (
			(fposmod(ph1 / TAU, 1.0) * 2.0 - 1.0) * 0.55
			+ sin(ph1) * 0.45
			+ (fposmod(ph2 / TAU, 1.0) * 2.0 - 1.0) * 0.28
		)
		lp += _svf_coeff(950.0 + 850.0 * sweep) * (raw - lp)
		var env := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.76, 1.0, u))
		buf[i] = lp * env * 0.78
	_add_slapback(buf, 0.085, 0.24)
	return _pack_wav(buf, 0.86)


func _make_coin_clink() -> AudioStreamWAV:
	var n := int(0.18 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) * DT
		var c1 := (sin(TAU * 1975.5 * t) * 0.48 + sin(TAU * 3951.0 * t) * 0.18) * exp(-t * 28.0)
		var c2 := 0.0
		if t >= 0.052:
			var t2 := t - 0.052
			c2 = (sin(TAU * 2637.0 * t2) * 0.52 + sin(TAU * 5274.0 * t2) * 0.18) * exp(-t2 * 22.0)
		buf[i] = c1 + c2
	return _pack_wav(buf, 0.82)


# ---------------------------------------------------------------------------
# 6. All 8 ZJU Iconic Monster Voices ("配音")
# ---------------------------------------------------------------------------
func _make_senior_ddl_voice() -> AudioStreamWAV:
	# 赶DDL学长: Frantic mechanical keyboard burst ("哒哒哒哒！") + exhausted vocal sigh ("呃啊…")
	var n := int(0.42 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var taps := [0.0, 0.036, 0.068, 0.104, 0.136]
	var ph := 0.0
	var lp1 := 0.0; var bp1 := 0.0
	var lp2 := 0.0; var bp2 := 0.0
	for i in n:
		var t := float(i) * DT
		var s := 0.0
		for kt: float in taps:
			var dt_k := t - kt
			if dt_k >= 0.0 and dt_k < 0.026:
				s += (sin(TAU * 2450.0 * dt_k) * 0.55 + sin(TAU * 3920.0 * dt_k) * 0.38) * exp(-dt_k * 135.0)
		if t >= 0.165:
			var tv := t - 0.165
			var uv := tv / 0.255
			var f0 := 162.0 - 44.0 * uv + 5.0 * sin(TAU * 18.0 * tv)
			ph += TAU * f0 * DT
			var glottal := (fposmod(ph / TAU, 1.0) * 2.0 - 1.0) * 0.72 + sin(ph) * 0.32
			var c1 := _svf_coeff(560.0 + 120.0 * uv)
			bp1 += c1 * (glottal - lp1 - 0.24 * bp1); lp1 += c1 * bp1
			var c2 := _svf_coeff(1420.0 - 260.0 * uv)
			bp2 += c2 * (glottal - lp2 - 0.24 * bp2); lp2 += c2 * bp2
			s += (bp1 * 0.78 + bp2 * 0.52) * sin(clampf(uv, 0.0, 1.0) * PI) * 0.9
		buf[i] = s
	return _pack_wav(buf, 0.86)


func _make_goose_honk() -> AudioStreamWAV:
	# 启真湖大鹅: Sassy rhythmic triple-honk ("嘎！嘎-嘎——！")
	var n := int(0.44 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph := 0.0
	var lp1 := 0.0; var bp1 := 0.0
	var lp2 := 0.0; var bp2 := 0.0
	for i in n:
		var t := float(i) * DT
		var amp := 0.0
		var pitch := 360.0
		if t < 0.095:
			var u := t / 0.095
			amp = sin(u * PI)
			pitch = 385.0 - 45.0 * u
		elif t >= 0.125 and t < 0.215:
			var u := (t - 0.125) / 0.090
			amp = sin(u * PI)
			pitch = 410.0 - 50.0 * u
		elif t >= 0.240:
			var u := (t - 0.240) / 0.200
			amp = sin(clampf(u, 0.0, 1.0) * PI) * (1.0 - u * 0.2)
			pitch = 435.0 - 110.0 * u + 14.0 * sin(TAU * 28.0 * t)
		ph += TAU * pitch * DT
		var glottal := (fposmod(ph / TAU, 1.0) * 2.0 - 1.0) * 0.7 + (1.0 if sin(ph) > 0.2 else -0.6) * 0.4
		var f1 := _svf_coeff(780.0)
		bp1 += f1 * (glottal - lp1 - 0.26 * bp1); lp1 += f1 * bp1
		var f2 := _svf_coeff(1580.0)
		bp2 += f2 * (glottal - lp2 - 0.22 * bp2); lp2 += f2 * bp2
		buf[i] = (bp1 * 0.75 + bp2 * 0.68) * amp
	return _pack_wav(buf, 0.88)


func _make_ebike_horn() -> AudioStreamWAV:
	# 紫金港狂飙小电驴: Electric hub-motor rev whine + impatient triple piezo horn ("滴滴！嘀——！")
	var n := int(0.32 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph_m := 0.0
	for i in n:
		var t := float(i) * DT
		ph_m += TAU * (280.0 + t * 620.0) * DT
		var motor := sin(ph_m) * sin((t / 0.32) * PI) * 0.18
		var on_horn := (t < 0.062) or (t >= 0.092 and t < 0.154) or (t >= 0.184 and t < 0.295)
		var horn := 0.0
		if on_horn:
			var tone := sin(TAU * 2140.0 * t) * 0.52 + sin(TAU * 2675.0 * t) * 0.44 + sin(TAU * 4280.0 * t) * 0.16
			horn = tanh(tone * 1.4) * 0.80
		buf[i] = motor + horn
	return _pack_wav(buf, 0.85)


func _make_cc98_voice() -> AudioStreamWAV:
	# CC98: Retro arcade mecha-BBS hot-topic notification chirp ("哔哩-叮咚！")
	var notes := [987.77, 1318.51, 1567.98, 1975.53]
	var n := int(0.28 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) * DT
		var ni := mini(3, int(t / 0.062))
		var tl := t - float(ni) * 0.062
		var fn: float = float(notes[ni])
		var sq := 0.45 if sin(TAU * fn * tl) >= 0.0 else -0.45
		buf[i] = (sq + sin(TAU * fn * 2.0 * tl) * 0.25) * exp(-tl * 20.0)
	return _pack_wav(buf, 0.80)


func _make_error_502_chord() -> AudioStreamWAV:
	# 502: Glitching server overload buzz + descending "噔-噔-噔↘" crash chord
	var notes := [370.0, 311.13, 207.65]
	var n := int(0.33 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) * DT
		var ni := mini(2, int(t / 0.105))
		var tl := t - float(ni) * 0.105
		var f_base: float = float(notes[ni])
		var fm := sin(TAU * f_base * 2.0 * tl) * exp(-tl * 22.0) * 1.7
		buf[i] = (sin(TAU * f_base * tl + fm) * 0.56 + sin(TAU * (f_base * 1.5) * tl) * 0.28) * exp(-tl * 13.0)
	return _pack_wav(buf, 0.84)


func _make_course_roulette_buzz() -> AudioStreamWAV:
	# 选课系统: Rapid lottery spin ticks ("嗒嗒嗒嗒") -> "哐！" rejected buzzer!
	var n := int(0.36 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ticks := [0.0, 0.038, 0.078, 0.122]
	var t_freqs := [1150.0, 1320.0, 1480.0, 1660.0]
	for i in n:
		var t := float(i) * DT
		var s := 0.0
		for k in ticks.size():
			var dt_t := t - float(ticks[k])
			if dt_t >= 0.0 and dt_t < 0.032:
				s += sin(TAU * float(t_freqs[k]) * dt_t) * exp(-dt_t * 95.0) * 0.65
		if t >= 0.175:
			var tb := t - 0.175
			var saw1 := fposmod(138.59 * tb, 1.0) * 2.0 - 1.0
			var saw2 := fposmod(146.83 * tb, 1.0) * 2.0 - 1.0 # Dissonant minor-2nd "落选" buzzer!
			s += (saw1 + saw2) * 0.36 * exp(-tb * 9.5)
		buf[i] = s
	return _pack_wav(buf, 0.84)


func _make_pe_whistle() -> AudioStreamWAV:
	# 十二分钟跑: Energetic PE teacher double stadium pea-whistle ("哔！哔——！")
	var n := int(0.34 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1200
	var ph := 0.0
	var bp := 0.0; var lp := 0.0
	for i in n:
		var t := float(i) * DT
		var active := (t < 0.085) or (t >= 0.118)
		if not active:
			buf[i] = 0.0
			continue
		var pea := 0.60 + 0.40 * sin(TAU * 40.0 * t)
		var freq := 2880.0 + 55.0 * sin(TAU * 40.0 * t)
		ph += TAU * freq * DT
		var f := _svf_coeff(2900.0)
		bp += f * (rng.randf_range(-1.0, 1.0) - lp - 0.2 * bp); lp += f * bp
		var tail := 1.0 - smoothstep(0.28, 0.34, t)
		buf[i] = (sin(ph) * 0.68 + sin(ph * 2.0) * 0.15 + bp * 0.26) * pea * tail * 0.80
	return _pack_wav(buf, 0.80)


func _make_boar_grunt() -> AudioStreamWAV:
	# 老和山野猪: Ferocious double snort + charging roar ("哼哧——嗷！")
	var n := int(0.36 * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8048
	var ph := 0.0
	var lp := 0.0; var bp := 0.0
	for i in n:
		var t := float(i) * DT
		var amp := 0.0
		var f0 := 85.0
		if t < 0.11:
			var u := t / 0.11
			amp = sin(u * PI)
			f0 = 98.0 - 24.0 * u
		elif t >= 0.135:
			var u := (t - 0.135) / 0.225
			amp = sin(clampf(u, 0.0, 1.0) * PI)
			f0 = 126.0 - 52.0 * u
		ph += TAU * f0 * DT
		var growl := (fposmod(ph / TAU, 1.0) * 2.0 - 1.0) * 0.68 + rng.randf_range(-1.0, 1.0) * 0.42
		var f := _svf_coeff(360.0 + 210.0 * amp)
		bp += f * (growl - lp - 0.42 * bp); lp += f * bp
		buf[i] = (lp * 0.85 + bp * 0.78) * amp * 1.18
	return _pack_wav(buf, 0.88)
