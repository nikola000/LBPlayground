extends RefCounted
## Procedural looping music synthesizer & crossfade manager for Sprint 04 P8.
## 3 seamless loops (menu, match, intense) on a dedicated "Music" audio bus.
## Zero APK bloat (synthesized at runtime on client only).

const BUS_NAME: String = "Music"
const DEFAULT_VOLUME: float = 0.40
const CROSSFADE_SECONDS: float = 1.2
const SAMPLE_RATE: int = 16000


static func ensure_bus() -> int:
	var idx: int = AudioServer.get_bus_index(BUS_NAME)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, BUS_NAME)
		AudioServer.set_bus_send(idx, "Master")
	return idx


static func apply_volume(music_vol: float, sound_on: bool = true) -> void:
	var idx: int = ensure_bus()
	var v: float = clampf(music_vol, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, (not sound_on) or v <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, v)))


static func pick_track(connected: bool, in_lobby: bool, active: bool, finished: bool, time_left_s: float, sudden_death: bool, time_limit_on: bool = true) -> String:
	if not connected or in_lobby or finished or not active:
		return "menu"
	if sudden_death:
		return "intense"
	if time_limit_on and time_left_s > 0.0 and time_left_s <= 30.0:
		return "intense"
	return "match"


static func init(host: Node) -> void:
	if host.is_dedicated or DisplayServer.get_name() == "headless":
		return
	ensure_bus()
	apply_volume(host.music_volume, host.sound_enabled)
	host.music_tracks = build_tracks()
	host.music_players.clear()
	for i in range(2):
		var ap := AudioStreamPlayer.new()
		ap.name = "MusicPlayer%d" % i
		ap.bus = BUS_NAME
		ap.volume_db = -60.0
		host.add_child(ap)
		host.music_players.append(ap)
	host.music_active_slot = 0
	host.music_current_track = ""
	host.music_fade_t = 1.0
	_switch_to(host, "menu", true)


static func shutdown(host: Node) -> void:
	for ap in host.music_players:
		if is_instance_valid(ap):
			ap.stop()
			ap.stream = null
	host.music_players.clear()
	host.music_tracks.clear()
	host.music_current_track = ""


static func _switch_to(host: Node, track_name: String, instant: bool = false) -> void:
	if host.music_players.size() < 2 or not host.music_tracks.has(track_name):
		return
	if host.music_current_track == track_name:
		return
	host.music_current_track = track_name
	var next_slot: int = 1 - host.music_active_slot
	var next_ap: AudioStreamPlayer = host.music_players[next_slot]
	var prev_ap: AudioStreamPlayer = host.music_players[host.music_active_slot]
	next_ap.stream = host.music_tracks[track_name]
	next_ap.volume_db = 0.0 if instant else -48.0
	next_ap.play()
	if instant:
		prev_ap.stop()
		prev_ap.volume_db = -60.0
		host.music_fade_t = 1.0
	else:
		host.music_fade_t = 0.0
	host.music_active_slot = next_slot


static func step(host: Node, delta: float) -> void:
	if host.music_players.size() < 2 or host.music_tracks.is_empty():
		return
	var r: Dictionary = host.current_result
	var in_lobby: bool = bool(r.get("lobby", false)) or not host.in_room
	var active: bool = bool(r.get("active", false))
	var finished: bool = bool(r.get("finished", false))
	var t_left: float = float(r.get("time", 0.0))
	var sd: bool = bool(r.get("sd", false)) and active and t_left <= 0.0
	var time_limit_on: bool = true
	if r.has("wrule"):
		time_limit_on = int(r.get("wrule", 0)) != 2
	var want: String = pick_track(host.connected, in_lobby, active, finished, t_left, sd, time_limit_on)
	if want != host.music_current_track:
		_switch_to(host, want, false)
	if host.music_fade_t < 1.0:
		host.music_fade_t = minf(1.0, host.music_fade_t + delta / CROSSFADE_SECONDS)
		var active_ap: AudioStreamPlayer = host.music_players[host.music_active_slot]
		var prev_ap: AudioStreamPlayer = host.music_players[1 - host.music_active_slot]
		var fade_in: float = maxf(0.0001, host.music_fade_t)
		var fade_out: float = maxf(0.0001, 1.0 - host.music_fade_t)
		active_ap.volume_db = linear_to_db(fade_in)
		prev_ap.volume_db = linear_to_db(fade_out)
		if host.music_fade_t >= 1.0 and prev_ap.playing:
			prev_ap.stop()


# ----------------------------- PROCEDURAL LOOP SYNTH ------------------------------

static func build_tracks() -> Dictionary:
	return {
		"menu": _build_menu_loop(),
		"match": _build_match_loop(),
		"intense": _build_intense_loop(),
	}


static func _noise(seed_i: int) -> float:
	var n: int = (seed_i * 1103515245 + 12345) & 0x7fffffff
	return (float(n & 0xffff) / 32767.5) - 1.0


static func _to_loop_wav(samples: PackedFloat32Array, rate: int = SAMPLE_RATE) -> AudioStreamWAV:
	var n: int = samples.size()
	# Apply tiny 12 ms linear wrap crossfade so loop seam is strictly click-free.
	var fade: int = mini(int(rate * 0.012), n / 8)
	for i in range(fade):
		var u: float = float(i) / float(fade)
		samples[i] = lerpf(samples[n - fade + i], samples[i], u)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32767, 32767)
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


static func _build_menu_loop() -> AudioStreamWAV:
	# Chill tactical hangar theme — A minor / 88 BPM, 4 bars (~10.91 s).
	var bpm: float = 88.0
	var beat_s: float = 60.0 / bpm
	var dur: float = beat_s * 16.0
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	# Chords per bar (4 beats each): Am, F, C, Em
	var roots: Array = [110.0, 87.31, 130.81, 82.41]
	var chords: Array = [
		[220.0, 261.63, 329.63],
		[174.61, 220.0, 261.63],
		[261.63, 329.63, 392.0],
		[164.81, 246.94, 329.63],
	]
	var arp: Array = [
		[440.0, 523.25, 659.25, 523.25],
		[349.23, 440.0, 523.25, 440.0],
		[523.25, 659.25, 783.99, 659.25],
		[329.63, 493.88, 659.25, 493.88],
	]
	var lp_arp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var bar: int = mini(3, int(t / (beat_s * 4.0)))
		var bar_t: float = t - float(bar) * beat_s * 4.0
		var beat_in_bar: int = mini(3, int(bar_t / beat_s))
		var bt: float = bar_t - float(beat_in_bar) * beat_s
		var root_f: float = float(roots[bar])
		var pad: float = 0.0
		var ch: Array = chords[bar]
		for f in ch:
			pad += sin(TAU * float(f) * t) * 0.14
		var pad_env: float = 0.72 + 0.28 * sin(TAU * (bar_t / (beat_s * 4.0)))
		var bass: float = (sin(TAU * root_f * t) * 0.55 + sin(TAU * root_f * 0.5 * t) * 0.25) * exp(-bt * 1.4) * 0.34
		var af: float = float(arp[bar][beat_in_bar])
		var arp_raw: float = (sin(TAU * af * t) + 0.35 * sin(TAU * af * 2.0 * t)) * exp(-bt * 4.2)
		lp_arp = lp_arp * 0.78 + arp_raw * 0.22
		out[i] = clampf((pad * pad_env + bass + lp_arp * 0.24) * 0.62, -0.92, 0.92)
	return _to_loop_wav(out)


static func _build_match_loop() -> AudioStreamWAV:
	# Driving tactical combat loop — D minor / 124 BPM, 4 bars (~7.74 s).
	var bpm: float = 124.0
	var beat_s: float = 60.0 / bpm
	var half_s: float = beat_s * 0.5
	var dur: float = beat_s * 16.0
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var bass_roots: Array = [73.42, 73.42, 58.27, 65.41] # D2, D2, Bb1, C2
	var lead_notes: Array = [
		[293.66, 0.0, 349.23, 329.63, 293.66, 0.0, 261.63, 0.0],
		[293.66, 0.0, 349.23, 440.0, 392.0, 0.0, 349.23, 0.0],
		[233.08, 0.0, 293.66, 349.23, 329.63, 0.0, 293.66, 0.0],
		[261.63, 0.0, 329.63, 392.0, 349.23, 0.0, 261.63, 0.0],
	]
	var lp_hat: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var bar: int = mini(3, int(t / (beat_s * 4.0)))
		var bar_t: float = t - float(bar) * beat_s * 4.0
		var step_i: int = mini(7, int(bar_t / half_s))
		var st: float = bar_t - float(step_i) * half_s
		var bt: float = fmod(bar_t, beat_s)
		# Kick on every beat
		var kick_f: float = lerpf(118.0, 46.0, minf(1.0, bt * 9.0))
		var kick: float = sin(TAU * kick_f * bt) * exp(-bt * 16.0) * 0.42
		# Crisp offbeat hat tick
		var noise_v: float = _noise(i + 109)
		lp_hat = lp_hat * 0.40 + noise_v * 0.60
		var hat: float = (noise_v - lp_hat) * exp(-st * 48.0) * (0.24 if step_i % 2 == 1 else 0.08)
		# Driving 8th-note bass
		var br: float = float(bass_roots[bar]) * (2.0 if step_i % 2 == 1 else 1.0)
		var bass_raw: float = tanh(sin(TAU * br * t) * 1.9) * exp(-st * 6.5)
		var bass: float = bass_raw * 0.34
		# Subtle tactical lead motif
		var lf: float = float(lead_notes[bar][step_i])
		var lead: float = 0.0
		if lf > 0.0:
			lead = (sin(TAU * lf * t) * 0.65 + sin(TAU * lf * 1.5 * t) * 0.20) * exp(-st * 5.2) * 0.16
		out[i] = clampf((kick + hat + bass + lead) * 0.68, -0.94, 0.94)
	return _to_loop_wav(out)


static func _build_intense_loop() -> AudioStreamWAV:
	# Urgent final-30s / Sudden Death loop — D minor / 146 BPM, 4 bars (~6.58 s).
	var bpm: float = 146.0
	var beat_s: float = 60.0 / bpm
	var half_s: float = beat_s * 0.5
	var dur: float = beat_s * 16.0
	var n: int = int(dur * SAMPLE_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var bass_roots: Array = [73.42, 87.31, 65.41, 82.41] # D2, F2, C2, E2
	var arp: Array = [293.66, 349.23, 440.0, 587.33, 523.25, 440.0, 349.23, 440.0]
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var bar: int = mini(3, int(t / (beat_s * 4.0)))
		var bar_t: float = t - float(bar) * beat_s * 4.0
		var step_i: int = mini(7, int(bar_t / half_s))
		var st: float = bar_t - float(step_i) * half_s
		var bt: float = fmod(bar_t, beat_s)
		var beat_i: int = mini(3, int(bar_t / beat_s))
		# Punchy kick + snare accent on beats 1 and 3
		var kick_f: float = lerpf(135.0, 48.0, minf(1.0, bt * 11.0))
		var kick: float = sin(TAU * kick_f * bt) * exp(-bt * 18.0) * 0.46
		var snare: float = 0.0
		if beat_i == 1 or beat_i == 3:
			snare = _noise(i + 503) * exp(-bt * 24.0) * 0.24
		# Pulsing octave bass
		var br: float = float(bass_roots[bar]) * (2.0 if step_i % 2 == 1 else 1.0)
		var bass: float = tanh(sin(TAU * br * t) * 2.4) * exp(-st * 7.5) * 0.36
		# Urgent arpeggio
		var af: float = float(arp[step_i])
		var arp_v: float = tanh(sin(TAU * af * t) * 1.4) * exp(-st * 7.8) * 0.17
		out[i] = clampf((kick + snare + bass + arp_v) * 0.72, -0.95, 0.95)
	return _to_loop_wav(out)
