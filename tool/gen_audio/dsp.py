"""Small synthesis and effects toolkit for Dreamloom's audio.

Everything that ends up in a loop is processed *circularly*: notes that
ring past the end are folded back onto the start, and filters, chorus and
reverb work on the loop as a ring (FFT-domain processing). A loop rendered
this way has no seam at all: its last sample flows into its first exactly as
any two neighbouring samples do. This is the "render with a tail and fold the
tail into the start" method, done sample-exactly.
"""
import numpy as np
from scipy.signal import lfilter

SR = 44100


def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def pan_gains(pan):
    """Constant-power pan, -1 = left, +1 = right."""
    th = (pan + 1.0) * np.pi / 4.0
    return np.cos(th), np.sin(th)


def to_stereo(x, pan=0.0):
    gl, gr = pan_gains(pan)
    return np.stack([x * gl, x * gr], axis=1)


def place(buf, sig, start):
    """Adds sig into buf at sample `start`, wrapping round the loop end."""
    L = len(buf)
    pos = int(round(start)) % L
    off = 0
    n = len(sig)
    while off < n:
        chunk = min(n - off, L - pos)
        buf[pos:pos + chunk] += sig[off:off + chunk]
        off += chunk
        pos = 0


def place_linear(buf, sig, start):
    """Adds sig into buf without wrapping (for one-shot effects)."""
    s = int(round(start))
    e = min(len(buf), s + len(sig))
    if e > s:
        buf[s:e] += sig[:e - s]


# --- Envelopes ---------------------------------------------------------------

def smooth_ramp(n):
    """0 -> 1 with a raised-cosine shape over n samples."""
    if n <= 0:
        return np.ones(0)
    return 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, n))


def asr_env(total, attack, release_at, release):
    """Attack-sustain-release, all in samples. Smooth (cosine) edges."""
    env = np.ones(total)
    a = min(attack, total)
    env[:a] = smooth_ramp(a)
    r0 = min(release_at, total)
    r = min(release, total - r0)
    if r > 0:
        env[r0:r0 + r] *= 1.0 - smooth_ramp(r)
    env[r0 + r:] = 0.0
    return env


# --- Circular filters (zero phase, FFT domain) -------------------------------

def fft_filter(x, gain_fn):
    X = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    g = gain_fn(f)
    if x.ndim > 1:
        g = g[:, None]
    return np.fft.irfft(X * g, n=len(x), axis=0)


def lp(fc, order=2):
    return lambda f: 1.0 / np.sqrt(1.0 + (f / fc) ** (2 * order))


def hp(fc, order=2):
    return lambda f: 1.0 / np.sqrt(1.0 + (fc / np.maximum(f, 1e-3)) ** (2 * order))


def bp(lo, hi, order=2):
    a, b = lp(hi, order), hp(lo, order)
    return lambda f: a(f) * b(f)


def peak(fc, q, gain_db):
    """Gentle bell EQ (magnitude only)."""
    g = 10 ** (gain_db / 20.0) - 1.0
    return lambda f: 1.0 + g / (1.0 + ((f - fc) / (fc / q)) ** 2)


def chain(*fns):
    def g(f):
        out = np.ones_like(f)
        for fn in fns:
            out = out * fn(f)
        return out
    return g


def periodic_noise(n, rng, gain_fn=None, channels=1):
    """Noise that loops perfectly (shaped in the FFT domain)."""
    shape = (n,) if channels == 1 else (n, channels)
    x = rng.standard_normal(shape)
    if gain_fn is not None:
        x = fft_filter(x, gain_fn)
    return x / (np.std(x) + 1e-12)


def pink(f):
    return 1.0 / np.sqrt(np.maximum(f, 20.0) / 20.0)


def periodic_lfo(n, cycles, rng, count=4, smooth=1.0):
    """A slow, irregular-looking LFO in 0..1 that still loops exactly:
    a sum of sinusoids with whole numbers of cycles per loop."""
    t = np.arange(n) / n
    out = np.zeros(n)
    for k in range(1, count + 1):
        c = max(1, int(round(cycles * k ** 0.7 + rng.integers(0, 2))))
        out += np.sin(2 * np.pi * c * t + rng.uniform(0, 2 * np.pi)) / k ** smooth
    out -= out.min()
    return out / (out.max() + 1e-12)


# --- Effects -----------------------------------------------------------------

def make_ir(rng, rt60=2.6, length=3.2, predelay=0.025, damp=3500.0, width=1.0):
    """Synthetic stereo hall: decaying noise whose highs die away faster,
    with a few early reflections. Unit energy per channel."""
    n = int(length * SR)
    t = np.arange(n) / SR
    ir = np.zeros((n, 2))
    for c in range(2):
        noise = rng.standard_normal(n)
        dark = np.fft.irfft(np.fft.rfft(noise) * lp(damp, 1)(np.fft.rfftfreq(n, 1 / SR)), n=n)
        bright = noise * np.exp(-6.9 * t / (rt60 * 0.35))
        tail = dark * np.exp(-6.9 * t / rt60) * 1.6 + bright * 0.5
        tail *= smooth_ramp(n)[::-1] ** 0.1  # fade the very end to zero
        tail[: int(0.012 * SR)] *= smooth_ramp(int(0.012 * SR))
        for _ in range(6):  # early reflections
            d = int(rng.uniform(0.006, 0.045) * SR)
            tail[d] += rng.uniform(-1.5, 1.5)
        pd = int(predelay * SR) + c * int(0.004 * SR * width)
        ir[pd:, c] = tail[: n - pd]
    ir /= np.sqrt((ir ** 2).sum(axis=0, keepdims=True))
    return ir


def reverb_circular(x, ir, wet):
    """Circular convolution with a stereo IR. x is (L,) or (L, 2)."""
    L = len(x)
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    pad = np.zeros((L, 2))
    m = min(L, len(ir))
    pad[:m] = ir[:m]
    Y = np.fft.rfft(x, axis=0) * np.fft.rfft(pad, axis=0)
    w = np.fft.irfft(Y, n=L, axis=0)
    return x * (1 - wet) + w * wet


def reverb_linear(x, ir, wet):
    """Ordinary (non-looping) convolution for one-shot effects; the output
    gets the reverb tail appended."""
    from scipy.signal import fftconvolve
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    n = len(x) + len(ir) - 1
    out = np.zeros((n, 2))
    out[: len(x)] = x * (1 - wet)
    for c in range(2):
        out[:, c] += fftconvolve(x[:, c], ir[:, c]) * wet
    return out


def chorus_circular(x, depth_ms=3.0, base_ms=12.0, cycles=(17, 23), mix=0.5):
    """Stereo chorus with LFOs that complete whole cycles per loop."""
    L = len(x)
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    idx = np.arange(L)
    out = np.empty_like(x)
    for c in range(2):
        lfo = np.sin(2 * np.pi * cycles[c] * idx / L + c * np.pi / 2)
        d = (base_ms + depth_ms * lfo) * SR / 1000.0
        pos = idx - d
        i0 = np.floor(pos).astype(np.int64)
        fr = pos - i0
        a = x[i0 % L, c]
        b = x[(i0 + 1) % L, c]
        out[:, c] = x[:, c] * (1 - mix) + (a * (1 - fr) + b * fr) * mix
    return out


def echo_circular(x, delay_samples, feedback=0.35, repeats=3, pan_flip=True, damp=4000.0):
    L = len(x)
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    out = x.copy()
    tap = x
    for r in range(1, repeats + 1):
        tap = fft_filter(np.roll(tap, delay_samples, axis=0), lp(damp, 1)) * feedback
        out += tap[:, ::-1] if (pan_flip and r % 2) else tap
    return out


def saturate(x, drive=1.5):
    """Soft tanh saturation that keeps small signals at unity gain."""
    return np.tanh(drive * x) / drive


# --- Instruments (each returns a mono note) -----------------------------------

def music_box(f, vel, rng):
    """Comb-tine model: fundamental plus the stiff-bar overtones (6.27x,
    17.55x), a faint octave, a slightly detuned twin tine (slow beating) and
    a tiny pluck tick."""
    tau = 1.1 * (880.0 / f) ** 0.35
    dur = min(4.0, tau * 4.5)
    n = int(dur * SR)
    t = np.arange(n) / SR
    ph = rng.uniform(0, 2 * np.pi, 6)
    s = np.sin(2 * np.pi * f * t + ph[0]) * np.exp(-t / tau)
    s += 0.35 * np.sin(2 * np.pi * (f + 0.9) * t + ph[1]) * np.exp(-t / (tau * 0.8))
    s += 0.10 * np.sin(2 * np.pi * 2.0 * f * t + ph[2]) * np.exp(-t / (tau * 0.4))
    for ratio, amp, td in ((6.27, 0.22, 0.12), (17.55, 0.05, 0.035)):
        if f * ratio < 17000:
            s += amp * vel * np.sin(2 * np.pi * f * ratio * t + ph[3]) * np.exp(-t / (tau * td))
    tick = rng.standard_normal(n) * np.exp(-t / 0.0015) * 0.06
    s = (s + tick) * smooth_ramp(n)[::-1] ** 0.5
    s[: int(0.0015 * SR)] *= smooth_ramp(int(0.0015 * SR))
    return s * vel


def celesta(f, vel, rng):
    """FM bell with a fast-closing index: bright strike, pure ring."""
    dur = 2.6
    n = int(dur * SR)
    t = np.arange(n) / SR
    index = 1.8 * vel * np.exp(-t / 0.07) + 0.15
    s = np.sin(2 * np.pi * f * t + index * np.sin(2 * np.pi * 4.0 * f * t))
    s *= np.exp(-t / 0.9)
    s += 0.12 * np.sin(2 * np.pi * 2.0 * f * t) * np.exp(-t / 0.35)
    s[: int(0.002 * SR)] *= smooth_ramp(int(0.002 * SR))
    s *= smooth_ramp(n)[::-1] ** 0.5
    return s * vel


def harp(f, vel, rng, t60=None):
    """Karplus-Strong plucked string with fractional-delay tuning, a soft
    noise excitation and a warm body filter."""
    if t60 is None:
        t60 = float(np.clip(5.5 * (110.0 / f) ** 0.4, 1.6, 5.5))
    dur = min(5.0, t60 * 0.9)
    n = int(dur * SR)
    D = SR / f
    N = int(np.floor(D - 0.5))
    fr = D - 0.5 - N
    g = 0.001 ** (1.0 / (f * t60))
    burst = rng.standard_normal(N + 2)
    # Softer pluck = darker excitation.
    k = int(np.clip(6 - 4 * vel, 1, 6))
    burst = np.convolve(burst, np.ones(k) / k, mode='same')
    x = np.zeros(n)
    x[: len(burst)] = burst
    a = np.zeros(N + 3)
    a[0] = 1.0
    a[N] -= g * (1 - fr) * 0.5
    a[N + 1] -= g * 0.5
    a[N + 2] -= g * fr * 0.5
    y = lfilter([1.0], a, x)
    y = lfilter([0.25], [1.0, -0.75], y)  # body warmth (one-pole low-pass)
    y += 0.5 * np.sin(2 * np.pi * f * np.arange(n) / SR) * np.exp(-np.arange(n) / SR / (t60 / 6.9)) * np.std(y[:N * 4] + 1e-9)
    y *= smooth_ramp(n)[::-1] ** 0.3
    return y / (np.max(np.abs(y)) + 1e-9) * vel


def soft_bass(f, vel, length_s):
    """Round sine bass with a little 2nd/3rd harmonic and a felt attack."""
    rel = 0.6
    n = int((length_s + rel) * SR)
    t = np.arange(n) / SR
    s = np.sin(2 * np.pi * f * t) + 0.28 * np.sin(4 * np.pi * f * t) + 0.08 * np.sin(6 * np.pi * f * t)
    env = asr_env(n, int(0.04 * SR), int(length_s * SR), int(rel * SR)) * np.exp(-t / 3.0)
    return s * env * vel


def pad_voice(f, length_s, rng, attack=1.4, release=2.6, detune_cents=7.0, bright=6.0):
    """Band-limited saw built from harmonics, three detuned copies spread in
    stereo, with a slow cosine attack and release."""
    n = int((length_s + release) * SR)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    kmax = int(max(3, min(16, 5000.0 / f)))
    for det, pan in ((-detune_cents, -0.7), (0.0, 0.0), (detune_cents, 0.7)):
        ff = f * 2 ** (det / 1200.0)
        vib = 1.0 + 0.0015 * np.sin(2 * np.pi * rng.uniform(4.0, 5.5) * t + rng.uniform(0, 6.28))
        phase = 2 * np.pi * ff * np.cumsum(vib) / SR
        v = np.zeros(n)
        for k in range(1, kmax + 1):
            v += np.sin(k * phase + rng.uniform(0, 2 * np.pi)) / k * np.exp(-k / bright)
        out += to_stereo(v, pan)
    env = asr_env(n, int(attack * SR), int(length_s * SR), int(release * SR))
    return out * env[:, None] / 3.0


def tube_chime(f, vel, rng, tau=3.0):
    """Wind-chime tube: free-free bar partials with a detuned twin."""
    dur = tau * 3.0
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for ratio, amp, td in ((1.0, 1.0, 1.0), (2.756, 0.55, 0.5), (5.404, 0.28, 0.22), (8.933, 0.12, 0.1)):
        if f * ratio > 18000:
            continue
        ph = rng.uniform(0, 2 * np.pi)
        e = np.exp(-t / (tau * td))
        s += amp * e * (np.sin(2 * np.pi * f * ratio * t + ph) + 0.6 * np.sin(2 * np.pi * (f * ratio + 0.6) * t))
    s[: int(0.001 * SR)] *= smooth_ramp(int(0.001 * SR))
    s *= smooth_ramp(n)[::-1] ** 0.5
    return s * vel / 1.6


def noise_burst(rng, n, attack_s, decay_s, band):
    t = np.arange(n) / SR
    x = rng.standard_normal(n)
    x = np.fft.irfft(np.fft.rfft(x) * band(np.fft.rfftfreq(n, 1 / SR)), n=n)
    x /= np.std(x) + 1e-12
    env = np.exp(-t / decay_s)
    a = int(attack_s * SR)
    env[:a] *= smooth_ramp(a)
    return x * env
