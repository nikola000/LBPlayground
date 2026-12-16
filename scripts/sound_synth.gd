extends RefCounted
## Lightweight procedural 16-bit PCM AudioStreamWAV synthesizer for LBTanks SFX.

const SAMPLE_RATE: int = 22050


static func build_all() -> Dictionary:
	return {
		"shoot": _make_cannon(0.24, 165.0, 46.0, 0.78),
		"power_shoot": _make_cannon(0.32, 130.0, 34.0, 0.95),
		"impact": _make_impact(0.18),
		"hit": _make_hit_confirm(0.12),
		"boom": _make_explosion(0.62),
		"buff": _make_chime(true),
		"nerf": _make_chime(false),
		"ui_click": _make_click()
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
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = exp(-t * 36.0)
		var tone: float = (sin(TAU * 1040.0 * t) * 0.5 + sin(TAU * 1560.0 * t) * 0.45) * env
		out[i] = clampf(tone * 0.55, -0.9, 0.9)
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
