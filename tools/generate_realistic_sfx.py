"""Generate realistic 44.1 kHz 16-bit mono PCM tank SFX WAVs for LBTanks.

Uses multi-band biquad filtering, asymmetric shockwave transients, dynamic
low-pass air-absorption sweeps, stochastic debris micro-impulses, and discrete
urban slapback + diffuse outdoor reflections (Labudovo Brdo concrete blocks).
Zero musical sine tones / zero metallophone artifacts.
"""

from pathlib import Path
import math
import wave
import numpy as np

SR = 44100


def biquad_filter(x: np.ndarray, mode: str, fc: float, q: float = 0.707) -> np.ndarray:
    """Direct Form II Transposed biquad filter (lowpass, highpass, bandpass)."""
    fc = max(15.0, min(fc, SR * 0.46))
    w0 = 2.0 * math.pi * fc / SR
    cw = math.cos(w0)
    sw = math.sin(w0)
    alpha = sw / (2.0 * max(0.05, q))

    if mode == "lowpass":
        b0 = (1.0 - cw) * 0.5
        b1 = 1.0 - cw
        b2 = (1.0 - cw) * 0.5
        a0 = 1.0 + alpha
        a1 = -2.0 * cw
        a2 = 1.0 - alpha
    elif mode == "highpass":
        b0 = (1.0 + cw) * 0.5
        b1 = -(1.0 + cw)
        b2 = (1.0 + cw) * 0.5
        a0 = 1.0 + alpha
        a1 = -2.0 * cw
        a2 = 1.0 - alpha
    elif mode == "bandpass":
        b0 = alpha
        b1 = 0.0
        b2 = -alpha
        a0 = 1.0 + alpha
        a1 = -2.0 * cw
        a2 = 1.0 - alpha
    else:
        raise ValueError(f"Unknown filter mode: {mode}")

    b0 /= a0
    b1 /= a0
    b2 /= a0
    a1 /= a0
    a2 /= a0

    # FFT-based exact IIR frequency response (fast and clean for finite SFX clips)
    n = len(x)
    nfft = 1 << (n * 2 - 1).bit_length()
    freqs = np.fft.rfftfreq(nfft, d=1.0 / SR)
    z_inv = np.exp(-1j * 2.0 * math.pi * freqs / SR)
    z_inv2 = z_inv * z_inv
    H = (b0 + b1 * z_inv + b2 * z_inv2) / (1.0 + a1 * z_inv + a2 * z_inv2)
    X = np.fft.rfft(x, n=nfft)
    y = np.fft.irfft(X * H, n=nfft)[:n]
    return y.astype(np.float64)


def dynamic_lowpass_sweep(x: np.ndarray, f_start: float, f_end: float, decay_rate: float) -> np.ndarray:
    """Time-varying one-pole low-pass sweep simulating shockwave air absorption."""
    n = len(x)
    t = np.arange(n, dtype=np.float64) / SR
    fc = f_end + (f_start - f_end) * np.exp(-t * decay_rate)
    alpha = 1.0 - np.exp(-2.0 * math.pi * fc / SR)
    y = np.empty(n, dtype=np.float64)
    acc = 0.0
    for i in range(n):
        acc += alpha[i] * (x[i] - acc)
        y[i] = acc
    return y


def add_urban_echo(dry: np.ndarray, rng: np.random.Generator, tail_gain: float = 0.36, long_tail: bool = False) -> np.ndarray:
    """Add discrete concrete-building slapback reflections + diffuse outdoor tail."""
    out = dry.copy()
    n = len(out)

    # Discrete reflections off surrounding soliters (40m..140m round-trip delays)
    taps = [
        (0.052, 0.24, 2400.0),
        (0.098, 0.19, 1700.0),
        (0.165, 0.14, 1200.0),
        (0.255, 0.10, 850.0),
        (0.370, 0.07, 620.0),
    ]
    if long_tail:
        taps.extend([
            (0.510, 0.055, 480.0),
            (0.680, 0.038, 380.0),
        ])

    for delay_s, gain, lp_hz in taps:
        jitter = rng.uniform(-0.004, 0.004)
        d = int(max(1, (delay_s + jitter) * SR))
        if d >= n:
            continue
        ref = biquad_filter(dry, "lowpass", lp_hz, q=0.65)
        ref = biquad_filter(ref, "highpass", 45.0, q=0.7)
        out[d:] += ref[: n - d] * (gain * tail_gain / 0.36)

    # Diffuse outdoor rumble tail (convolved with exponentially decaying noise IR)
    ir_len = int((0.65 if long_tail else 0.45) * SR)
    ir_t = np.arange(ir_len, dtype=np.float64) / SR
    ir = rng.standard_normal(ir_len) * np.exp(-ir_t * (4.2 if long_tail else 6.0))
    ir[: int(0.035 * SR)] *= np.linspace(0.0, 1.0, int(0.035 * SR))
    ir = biquad_filter(ir, "lowpass", 720.0, q=0.6)
    ir = biquad_filter(ir, "highpass", 55.0, q=0.7)
    ir /= max(1e-9, np.sqrt(np.sum(ir * ir)))

    nfft = 1 << (n + ir_len - 1).bit_length()
    wet = np.fft.irfft(np.fft.rfft(dry, nfft) * np.fft.rfft(ir, nfft), nfft)[:n]
    out += wet * (tail_gain * 0.72)
    return out


def soft_limit(x: np.ndarray, drive: float = 1.45, ceiling: float = 0.84) -> np.ndarray:
    """Warm analog-style saturation, click-free fade-in/out, and clean peak headroom."""
    # Remove any DC offset
    x = x - np.mean(x)
    y = np.tanh(x * drive) / math.tanh(drive)
    peak = float(np.max(np.abs(y)))
    if peak > 1e-9:
        y = y * (ceiling / peak)
    # Click-free 2 ms attack ramp and 28 ms release fade-out
    fade_in = min(len(y), int(0.002 * SR))
    if fade_in > 0:
        y[:fade_in] *= np.linspace(0.0, 1.0, fade_in)
    fade_n = min(len(y), int(0.028 * SR))
    if fade_n > 0:
        y[-fade_n:] *= np.linspace(1.0, 0.0, fade_n) ** 1.5
    return y


def save_wav(path: Path, samples: np.ndarray) -> None:
    pcm = np.clip(np.round(samples * 32767.0), -32767, 32767).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def make_tank_cannon(seed: int, powered: bool = False) -> np.ndarray:
    """Realistic 105mm/120mm tank cannon shot with muzzle crack, sub punch, roar & urban echo."""
    rng = np.random.default_rng(seed)
    dur = 1.25 if powered else 1.05
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR

    # 1. Supersonic muzzle crack (0..22 ms): asymmetric shockwave + sharp high-mid transient
    n_crack = rng.standard_normal(n)
    crack_bp = biquad_filter(n_crack, "bandpass", 3400.0 if not powered else 2900.0, q=0.55)
    crack_hi = biquad_filter(n_crack, "highpass", 4800.0, q=0.7)
    crack_env = (1.0 - np.exp(-t * 2800.0)) * np.exp(-t * 95.0)
    # Shockwave N-wave pressure spike (non-tonal, <6 ms)
    n_wave = np.where(t < 0.0045, (1.0 - 2.0 * (t / 0.0045)) * np.exp(-t * 260.0), 0.0)
    crack = np.tanh((crack_bp * 1.45 + crack_hi * 0.75) * crack_env * 2.6 + n_wave * 1.1) * 0.95

    # 2. Concussive sub-bass chest thump (25..100 Hz) — heavily damped noise-modulated pressure wave
    sub_noise = biquad_filter(rng.standard_normal(n), "lowpass", 110.0 if not powered else 95.0, q=0.9)
    sub_noise = biquad_filter(sub_noise, "highpass", 28.0, q=0.7)
    # Rapidly falling non-musical pressure pulse (75 Hz -> 26 Hz in 90 ms)
    f_inst = (26.0 if powered else 32.0) + (52.0 if powered else 62.0) * np.exp(-t * 32.0)
    phase = np.cumsum(2.0 * math.pi * f_inst / SR)
    pulse = np.sin(phase) * (1.0 - np.exp(-t * 1400.0)) * np.exp(-t * (11.5 if powered else 15.0))
    sub = np.tanh((pulse * 0.95 + sub_noise * 2.8 * np.exp(-t * 9.5)) * 2.0) * (1.18 if powered else 1.02)

    # 3. Propellant blast roar (dynamic low-pass sweep from 5.5 kHz down to 260 Hz)
    roar_raw = rng.standard_normal(n)
    roar_swept = dynamic_lowpass_sweep(roar_raw, 5600.0 if not powered else 4800.0, 240.0, 12.0 if not powered else 9.0)
    roar_swept = biquad_filter(roar_swept, "highpass", 65.0, q=0.7)
    roar_env = (1.0 - np.exp(-t * 900.0)) * np.exp(-t * (7.2 if not powered else 5.6))
    roar = roar_swept * roar_env * (1.55 if powered else 1.35)

    # 4. Mid-body punch (180..750 Hz) for phone speaker audibility (phones roll off <90 Hz)
    mid_raw = biquad_filter(rng.standard_normal(n), "bandpass", 360.0 if not powered else 300.0, q=0.65)
    mid_env = (1.0 - np.exp(-t * 1500.0)) * np.exp(-t * (16.0 if not powered else 12.5))
    mid_punch = np.tanh(mid_raw * mid_env * 3.4) * 0.78

    # 5. Subtle damped mechanical breech recoil clunk at ~65 ms (broadband, zero ring)
    breech = np.zeros(n, dtype=np.float64)
    b_start = int(0.062 * SR)
    b_len = int(0.075 * SR)
    if b_start + b_len < n:
        bt = np.arange(b_len, dtype=np.float64) / SR
        bn = biquad_filter(rng.standard_normal(b_len), "bandpass", 1450.0, q=1.4)
        breech[b_start : b_start + b_len] = bn * np.exp(-bt * 65.0) * 0.16

    dry = crack + sub + roar + mid_punch + breech
    wet = add_urban_echo(dry, rng, tail_gain=0.40 if powered else 0.34, long_tail=powered)
    return soft_limit(wet, drive=1.55 if powered else 1.40, ceiling=0.84)


def make_armor_impact(seed: int) -> np.ndarray:
    """Realistic shell impact on concrete/armor: kinetic crunch + heavy thud + debris scatter."""
    rng = np.random.default_rng(seed)
    dur = 0.62
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR

    # 1. Sharp kinetic shatter/crunch (0..30 ms)
    crunch_raw = biquad_filter(rng.standard_normal(n), "bandpass", 2100.0, q=0.5)
    crunch_hi = biquad_filter(rng.standard_normal(n), "highpass", 3200.0, q=0.7)
    crunch_env = (1.0 - np.exp(-t * 2600.0)) * np.exp(-t * 58.0)
    crunch = np.tanh((crunch_raw * 1.5 + crunch_hi * 0.8) * crunch_env * 2.5) * 0.88

    # 2. Heavy non-tonal impact thud (45..220 Hz)
    thud_n = biquad_filter(rng.standard_normal(n), "lowpass", 190.0, q=0.8)
    thud_n = biquad_filter(thud_n, "highpass", 38.0, q=0.7)
    f_inst = 38.0 + 78.0 * np.exp(-t * 48.0)
    phase = np.cumsum(2.0 * math.pi * f_inst / SR)
    thud_p = np.sin(phase) * (1.0 - np.exp(-t * 1800.0)) * np.exp(-t * 24.0)
    thud = np.tanh((thud_p * 0.72 + thud_n * 3.1 * np.exp(-t * 17.0)) * 1.9) * 0.95

    # 3. Subtle low-mid concrete/dirt rumble scatter (softened to avoid speaker crackle)
    debris = np.zeros(n, dtype=np.float64)
    for _ in range(8):
        d_s = rng.uniform(0.025, 0.24)
        d_idx = int(d_s * SR)
        d_len = int(rng.uniform(0.022, 0.055) * SR)
        if d_idx + d_len >= n:
            continue
        dt = np.arange(d_len, dtype=np.float64) / SR
        fc = rng.uniform(380.0, 1450.0)
        grain = biquad_filter(rng.standard_normal(d_len), "bandpass", fc, q=0.8)
        env = (1.0 - np.exp(-dt * 450.0)) * np.exp(-dt * rng.uniform(45.0, 85.0))
        amp = rng.uniform(0.04, 0.11) * math.exp(-d_s * 5.5)
        debris[d_idx : d_idx + d_len] += grain * env * amp

    # 4. Mid-band dirt/masonry blast body
    body = dynamic_lowpass_sweep(rng.standard_normal(n), 2800.0, 260.0, 18.0)
    body = biquad_filter(body, "highpass", 90.0, q=0.7)
    body *= (1.0 - np.exp(-t * 1400.0)) * np.exp(-t * 14.5) * 1.1

    dry = crunch + thud + body + debris
    wet = add_urban_echo(dry, rng, tail_gain=0.22, long_tail=False)
    return soft_limit(wet, drive=1.45, ceiling=0.82)


def make_hit_confirm(seed: int) -> np.ndarray:
    """Tactical armor-penetration hit confirm: crisp dry steel-punch + muffled thump.
    Zero sine bells, zero metallophone tone!
    """
    rng = np.random.default_rng(seed)
    dur = 0.14
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR

    # 1. Crisp dry transient tick (2.2..5.0 kHz noise burst, 12 ms)
    tick_n = biquad_filter(rng.standard_normal(n), "bandpass", 3300.0, q=0.9)
    tick = tick_n * (1.0 - np.exp(-t * 3600.0)) * np.exp(-t * 145.0) * 1.45

    # 2. Damped steel armor thump (110..320 Hz noise-heavy punch, 45 ms)
    armor_n = biquad_filter(rng.standard_normal(n), "bandpass", 210.0, q=0.8)
    armor_env = (1.0 - np.exp(-t * 2200.0)) * np.exp(-t * 44.0)
    armor = armor_n * armor_env * 2.1

    # 3. Subtle secondary armor crunch at +18 ms (penetrating inner plate)
    sec = np.zeros(n, dtype=np.float64)
    s0 = int(0.018 * SR)
    s_len = n - s0
    st = np.arange(s_len, dtype=np.float64) / SR
    sec_n = biquad_filter(rng.standard_normal(s_len), "bandpass", 1650.0, q=1.1)
    sec[s0:] = sec_n * (1.0 - np.exp(-st * 2400.0)) * np.exp(-st * 78.0) * 0.9

    mix = tick + armor + sec
    return soft_limit(mix, drive=1.35, ceiling=0.76)


def make_explosion(seed: int) -> np.ndarray:
    """Heavy tank destruction explosion: HE crack + ammo-rack fireball + debris + urban echo."""
    rng = np.random.default_rng(seed)
    dur = 1.50
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR

    # 1. Primary HE detonation crack (t=0)
    crack_n = biquad_filter(rng.standard_normal(n), "bandpass", 2400.0, q=0.5)
    crack = np.tanh(crack_n * (1.0 - np.exp(-t * 2200.0)) * np.exp(-t * 38.0) * 2.8) * 0.92

    # 2. Deep seismic sub-bass shockwave (24..85 Hz)
    sub_n = biquad_filter(rng.standard_normal(n), "lowpass", 88.0, q=0.85)
    sub_n = biquad_filter(sub_n, "highpass", 24.0, q=0.7)
    f_inst = 22.0 + 48.0 * np.exp(-t * 14.0)
    phase = np.cumsum(2.0 * math.pi * f_inst / SR)
    sub_p = np.sin(phase) * (1.0 - np.exp(-t * 900.0)) * np.exp(-t * 4.8)
    sub = np.tanh((sub_p * 0.9 + sub_n * 3.4 * np.exp(-t * 3.6)) * 2.2) * 1.15

    # 3. Secondary ammo-rack / fireball whoosh (t=0.045 s)
    fb = np.zeros(n, dtype=np.float64)
    fb0 = int(0.045 * SR)
    fb_len = n - fb0
    fbt = np.arange(fb_len, dtype=np.float64) / SR
    fb_raw = dynamic_lowpass_sweep(rng.standard_normal(fb_len), 3400.0, 180.0, 4.5)
    fb_raw = biquad_filter(fb_raw, "highpass", 55.0, q=0.7)
    # Fireball turbulence modulation (crackling flame roar)
    turb = 0.72 + 0.28 * biquad_filter(rng.standard_normal(fb_len), "lowpass", 24.0, q=0.7) * 2.5
    fb[fb0:] = fb_raw * turb * (1.0 - np.exp(-fbt * 35.0)) * np.exp(-fbt * 3.2) * 1.45

    # 4. Heavy metal/concrete debris rumble (softened attack, no speaker crackle)
    debris = np.zeros(n, dtype=np.float64)
    for _ in range(12):
        d_s = rng.uniform(0.09, 0.78)
        d_idx = int(d_s * SR)
        d_len = int(rng.uniform(0.028, 0.065) * SR)
        if d_idx + d_len >= n:
            continue
        dt = np.arange(d_len, dtype=np.float64) / SR
        fc = rng.uniform(340.0, 1400.0)
        grain = biquad_filter(rng.standard_normal(d_len), "bandpass", fc, q=0.8)
        env = (1.0 - np.exp(-dt * 400.0)) * np.exp(-dt * rng.uniform(38.0, 75.0))
        amp = rng.uniform(0.04, 0.11) * math.exp(-d_s * 2.4)
        debris[d_idx : d_idx + d_len] += grain * env * amp

    dry = crack + sub + fb + debris
    wet = add_urban_echo(dry, rng, tail_gain=0.42, long_tail=True)
    return soft_limit(wet, drive=1.60, ceiling=0.85)


def main() -> None:
    out_dir = Path(__file__).resolve().parents[1] / "assets" / "audio"
    out_dir.mkdir(parents=True, exist_ok=True)

    specs = [
        ("shoot.wav", make_tank_cannon(101, powered=False)),
        ("shoot_2.wav", make_tank_cannon(202, powered=False)),
        ("power_shoot.wav", make_tank_cannon(303, powered=True)),
        ("impact.wav", make_armor_impact(404)),
        ("impact_2.wav", make_armor_impact(505)),
        ("hit.wav", make_hit_confirm(606)),
        ("boom.wav", make_explosion(707)),
    ]

    for fname, samples in specs:
        p = out_dir / fname
        save_wav(p, samples)
        rms = float(np.sqrt(np.mean(samples * samples)))
        peak = float(np.max(np.abs(samples)))
        print(f"Wrote {fname:16s}  dur={len(samples)/SR:.2f}s  bytes={p.stat().st_size:7d}  rms={rms:.3f}  peak={peak:.3f}")


if __name__ == "__main__":
    main()
