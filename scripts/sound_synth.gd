extends RefCounted
## Lightweight procedural 16-bit PCM AudioStreamWAV synthesizer for LBTanks SFX.

const SAMPLE_RATE: int = 22050


static func _load_wav_asset(res_path: String, fallback: AudioStream) -> AudioStream:
	if ResourceLoader.exists(res_path):
		var stream: Resource = ResourceLoader.load(res_path)
		if stream is AudioStream:
			return stream as AudioStream
	return fallback


static func build_all() -> Dictionary:
	var shoot_fb: AudioStreamWAV = _make_cannon(0.24, 165.0, 46.0, 0.78)
	var impact_fb: AudioStreamWAV = _make_impact(0.18)
	return {
		"shoot": _load_wav_asset("res://assets/audio/shoot.wav", shoot_fb),
		"shoot_2": _load_wav_asset("res://assets/audio/shoot_2.wav", shoot_fb),
		"shoot_heavy": _make_cannon(0.34, 118.0, 30.0, 0.96),
		"shoot_sniper": _make_sniper_crack(0.24),
		"shoot_light": _make_cannon(0.15, 240.0, 78.0, 0.72),
		"power_shoot": _load_wav_asset("res://assets/audio/power_shoot.wav", _make_cannon(0.32, 130.0, 34.0, 0.95)),
		"impact": _load_wav_asset("res://assets/audio/impact.wav", impact_fb),
		"impact_2": _load_wav_asset("res://assets/audio/impact_2.wav", impact_fb),
		"hit": _load_wav_asset("res://assets/audio/hit.wav", _make_hit_confirm(0.12)),
		"hit_shield": _make_shield_hit(),
		"hit_crit": _make_crit_hit(),
		"rear_warn": _make_rear_warn(),
		"kill_confirm": _make_kill_confirm(),
		"boom": _load_wav_asset("res://assets/audio/boom.wav", _make_explosion(0.62)),
		"buff": _make_chime(true),
		"nerf": _make_chime(false),
		"ui_click": _make_click(),
		"streak": _make_streak_fanfare(),
		"dash": _make_dash_whoosh(),
		"ability_ready": _make_ability_ready(),
		"ricochet": _make_ricochet_ping(),
		"team_ping": _make_team_ping(),
		"engine": _make_engine_loop()
	}


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32767, 32767)
		data[i * 2] = v & 0xff
		data[i * 2 + 1] = (v >> 8) & 0xff
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


static func _noise(seed_i: int) -> float:
	var n: int = (seed_i * 1103515245 + 12345) & 0x7fffffff
	return (float(n & 0xffff) / 32767.5) - 1.0


static func _make_cannon(dur: float, f0: float, f1: float, gain: float) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		var freq: float = lerpf(f0, f1, pow(u, 0.45))
		phase += TAU * freq / float(SAMPLE_RATE)
		var thump: float = sin(phase) * exp(-t * 14.0)
		var raw_n: float = _noise(i + 17)
		lp = lp * 0.72 + raw_n * 0.28
		var blast: float = lp * exp(-t * 20.0) * 0.85
		var click: float = sin(TAU * 920.0 * t) * exp(-t * 95.0) * 0.25
		out[i] = clampf((thump * 0.85 + blast + click) * gain, -0.98, 0.98)
	return _to_wav(out)


static func _make_impact(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var raw_n: float = _noise(i + 911)
		lp = lp * 0.62 + raw_n * 0.38
		var thud: float = sin(TAU * (120.0 - t * 240.0) * t) * exp(-t * 24.0) * 0.55
		var grit: float = lp * exp(-t * 26.0) * 0.65
		var metallic: float = sin(TAU * 640.0 * t) * exp(-t * 48.0) * 0.18
		out[i] = clampf(thud + grit + metallic, -0.95, 0.95)
	return _to_wav(out)


static func _make_hit_confirm(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var raw_n: float = _noise(i + 517)
		lp = lp * 0.78 + raw_n * 0.22
		var tick: float = raw_n * exp(-t * 135.0) * 0.65
		var thump: float = lp * exp(-t * 42.0) * 0.95
		out[i] = clampf((tick + thump) * 0.8, -0.9, 0.9)
	return _to_wav(out)


static func _make_explosion(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		var freq: float = lerpf(88.0, 22.0, pow(u, 0.55))
		phase += TAU * freq / float(SAMPLE_RATE)
		var sub: float = sin(phase) * exp(-t * 4.8) * 0.85
		var raw_n: float = _noise(i + 4099)
		lp1 = lp1 * 0.86 + raw_n * 0.14
		lp2 = lp2 * 0.45 + raw_n * 0.55
		var roar: float = lp1 * exp(-t * 4.2) * 1.15
		var crack: float = lp2 * exp(-t * 16.0) * 0.65
		out[i] = clampf(tanh((sub + roar + crack) * 1.15) * 0.92, -0.98, 0.98)
	return _to_wav(out)


static func _make_chime(positive: bool) -> AudioStreamWAV:
	var dur: float = 0.28 if positive else 0.26
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: PackedFloat32Array = PackedFloat32Array([523.25, 659.25, 783.99]) if positive else PackedFloat32Array([340.0, 220.0])
	var step_t: float = dur / float(notes.size())
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var idx: int = mini(notes.size() - 1, int(t / step_t))
		var lt: float = t - float(idx) * step_t
		var freq: float = notes[idx]
		var env: float = minf(1.0, lt * 90.0) * exp(-lt * 14.0)
		var s: float = sin(TAU * freq * t) * 0.7 + sin(TAU * freq * 2.0 * t) * 0.22
		if not positive:
			s = clampf(s * 1.6, -0.7, 0.7)
		out[i] = clampf(s * env * 0.52, -0.9, 0.9)
	return _to_wav(out)


static func _make_click() -> AudioStreamWAV:
	var dur: float = 0.035
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		out[i] = sin(TAU * 1280.0 * t) * exp(-t * 130.0) * 0.32
	return _to_wav(out)


static func _make_streak_fanfare() -> AudioStreamWAV:
	var dur: float = 0.42
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: PackedFloat32Array = PackedFloat32Array([523.25, 659.25, 783.99, 1046.5])
	var step_t: float = 0.085
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var idx: int = mini(notes.size() - 1, int(t / step_t))
		var lt: float = t - float(idx) * step_t
		var freq: float = notes[idx]
		var env: float = minf(1.0, lt * 100.0) * exp(-lt * (7.0 if idx == notes.size() - 1 else 14.0))
		var s: float = sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 1.5 * t) * 0.25 + sin(TAU * freq * 2.0 * t) * 0.15
		out[i] = clampf(s * env * 0.62, -0.95, 0.95)
	return _to_wav(out)


static func _make_dash_whoosh() -> AudioStreamWAV:
	var dur: float = 0.28
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = t / dur
		var freq: float = lerpf(140.0, 420.0, u)
		phase += TAU * freq / float(SAMPLE_RATE)
		var raw_n: float = _noise(i + 701)
		lp = lp * 0.68 + raw_n * 0.32
		var env: float = sin(PI * u) * exp(-t * 2.2)
		out[i] = clampf((sin(phase) * 0.45 + lp * 0.85) * env * 0.72, -0.95, 0.95)
	return _to_wav(out)


static func _make_engine_loop() -> AudioStreamWAV:
	var rate: int = 11025
	var dur: float = 0.25
	var n: int = int(dur * rate)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(rate)
		# Integer cycle frequencies (12, 24, 36 cycles per 0.25s) for seamless loop.
		var base: float = sin(TAU * 48.0 * t) * 0.48 + sin(TAU * 96.0 * t) * 0.28 + sin(TAU * 144.0 * t) * 0.12
		var chug: float = 0.84 + 0.16 * sin(TAU * 12.0 * t)
		var raw_n: float = _noise(i + 303)
		lp = lp * 0.88 + raw_n * 0.12
		out[i] = clampf((base * chug + lp * 0.20) * 0.55, -0.9, 0.9)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(round(out[i] * 32767.0)), -32767, 32767)
		data[i * 2] = v & 0xff
		data[i * 2 + 1] = (v >> 8) & 0xff
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


static func _make_sniper_crack(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var raw_n: float = _noise(i + 233)
		lp = lp * 0.35 + raw_n * 0.65
		var crack: float = lp * exp(-t * 36.0) * 0.95
		var ping: float = sin(TAU * lerpf(1650.0, 320.0, minf(1.0, t * 7.5)) * t) * exp(-t * 28.0) * 0.45
		var body: float = sin(TAU * 115.0 * t) * exp(-t * 16.0) * 0.55
		out[i] = clampf((crack + ping + body) * 0.88, -0.96, 0.96)
	return _to_wav(out)


static func _make_kill_confirm() -> AudioStreamWAV:
	var dur: float = 0.28
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var punch: float = sin(TAU * lerpf(150.0, 58.0, minf(1.0, t * 14.0)) * t) * exp(-t * 28.0) * 0.42
		var note1: float = (sin(TAU * 784.0 * t) * 0.55 + sin(TAU * 1568.0 * t) * 0.18) * exp(-t * 28.0)
		var lt2: float = maxf(0.0, t - 0.060)
		var note2: float = (sin(TAU * 1174.66 * lt2) * 0.65 + sin(TAU * 1568.0 * lt2) * 0.30 + sin(TAU * 2349.32 * lt2) * 0.16) * exp(-lt2 * 16.0) if t >= 0.060 else 0.0
		out[i] = clampf((punch + note1 + note2) * 0.85, -0.95, 0.95)
	return _to_wav(out)


static func _make_shield_hit() -> AudioStreamWAV:
	var dur: float = 0.16
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = lerpf(1420.0, 2260.0, minf(1.0, t * 8.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		var zing: float = (sin(phase) * 0.62 + sin(phase * 1.48) * 0.38) * exp(-t * 24.0)
		var buzz: float = _noise(i + 811) * exp(-t * 58.0) * 0.32
		out[i] = clampf((zing + buzz) * 0.82, -0.92, 0.92)
	return _to_wav(out)


static func _make_crit_hit() -> AudioStreamWAV:
	var dur: float = 0.18
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var snap: float = _noise(i + 619) * exp(-t * 110.0) * 0.45
		var t1: float = sin(TAU * 987.77 * t) * exp(-t * 30.0) * 0.58
		var lt: float = maxf(0.0, t - 0.042)
		var t2: float = (sin(TAU * 1479.98 * lt) * 0.68 + sin(TAU * 2217.46 * lt) * 0.22) * exp(-lt * 22.0) if t >= 0.042 else 0.0
		out[i] = clampf((snap + t1 + t2) * 0.84, -0.92, 0.92)
	return _to_wav(out)


static func _make_rear_warn() -> AudioStreamWAV:
	var dur: float = 0.20
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p1: float = sin(TAU * 320.0 * t) * exp(-t * 26.0) * 0.62
		var lt: float = maxf(0.0, t - 0.082)
		var p2: float = (sin(TAU * 245.0 * lt) * 0.72 + sin(TAU * 490.0 * lt) * 0.22) * exp(-lt * 20.0) if t >= 0.082 else 0.0
		out[i] = clampf((p1 + p2) * 0.78, -0.90, 0.90)
	return _to_wav(out)


static func _make_ability_ready() -> AudioStreamWAV:
	var dur: float = 0.16
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var a: float = sin(TAU * 880.0 * t) * exp(-t * 36.0) * 0.45
		var lt: float = maxf(0.0, t - 0.045)
		var b: float = sin(TAU * 1318.5 * lt) * exp(-lt * 26.0) * 0.50 if t >= 0.045 else 0.0
		out[i] = clampf((a + b) * 0.70, -0.85, 0.85)
	return _to_wav(out)


static func _make_ricochet_ping() -> AudioStreamWAV:
	var dur: float = 0.18
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = lerpf(2400.0, 920.0, minf(1.0, t * 6.5))
		phase += TAU * freq / float(SAMPLE_RATE)
		var s: float = (sin(phase) * 0.65 + sin(phase * 1.97) * 0.35) * exp(-t * 24.0)
		out[i] = clampf(s * 0.75, -0.9, 0.9)
	return _to_wav(out)


static func _make_team_ping() -> AudioStreamWAV:
	var dur: float = 0.24
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var p1: float = (sin(TAU * 1174.66 * t) * 0.62 + sin(TAU * 2349.32 * t) * 0.18) * exp(-t * 28.0)
		var lt: float = maxf(0.0, t - 0.075)
		var p2: float = (sin(TAU * 1567.98 * lt) * 0.68 + sin(TAU * 3135.96 * lt) * 0.16) * exp(-lt * 18.0) if t >= 0.075 else 0.0
		out[i] = clampf((p1 + p2) * 0.78, -0.90, 0.90)
	return _to_wav(out)
