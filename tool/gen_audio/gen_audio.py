#!/usr/bin/env python3
"""Renders Dreamloom's music stems, night ambience and extra sound effects.

Run from the repo root:

    pip install numpy scipy soundfile pyloudnorm matplotlib
    python3 tool/gen_audio/gen_audio.py            # render everything
    python3 tool/gen_audio/gen_audio.py music      # or: ambience / sfx
    python3 tool/gen_audio/check_audio.py          # analysis + spectrograms

Needs ffmpeg with libvorbis on PATH. Every sound is synthesised here from
oscillators and noise, so all of it is original. Output is deterministic
(fixed random seeds), so re-running gives the same files.
"""
import os
import subprocess
import sys
import tempfile

import numpy as np
import pyloudnorm as pyln
import soundfile as sf

sys.path.insert(0, os.path.dirname(__file__))
import composition as C  # noqa: E402
from dsp import (SR, bp, celesta, chain, chorus_circular, echo_circular,  # noqa: E402
                 fft_filter, harp, hp, lp, make_ir, mtof, music_box, noise_burst,
                 pad_voice, peak, periodic_lfo, periodic_noise, pink, place,
                 place_linear, reverb_circular, reverb_linear, saturate, smooth_ramp,
                 soft_bass, to_stereo, tube_chime)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
MUSIC_DIR = os.path.join(ROOT, 'assets', 'audio', 'music')
AMB_DIR = os.path.join(ROOT, 'assets', 'audio', 'ambience')
SFX_DIR = os.path.join(ROOT, 'assets', 'audio', 'sfx')

BEAT = SR * 60 // C.TEMPO_BPM            # 37800 samples, exact at 70 bpm
assert SR * 60 % C.TEMPO_BPM == 0
LOOP = BEAT * C.LOOP_BEATS               # 2,419,200 samples = 54.857 s

# Loudness plan (LUFS integrated) for each stem on its own. The four are then
# scaled together so the full mix lands on MIX_TARGET.
STEM_TARGETS = {
    'lullaby_1_pad': -20.0,
    'lullaby_2_musicbox': -19.5,
    'lullaby_3_harp': -21.0,
    'lullaby_4_sparkle': -23.5,
}
MIX_TARGET = -16.0
AMB_TARGETS = {
    'night_crickets': -24.0,
    'night_wind': -25.0,
    'wind_chimes': -26.0,
    'harbour_water': -24.0,
    'deep_sea': -25.0,
    'star_meadow': -26.0,
    'desert_wind': -25.0,
}

METER = pyln.Meter(SR)


def lufs(x):
    return METER.integrated_loudness(x if x.ndim > 1 else np.stack([x, x], 1) * 0.7071)


def write_ogg(path, x, quality):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak_ = np.max(np.abs(x))
    assert peak_ < 0.999, f'{path} would clip ({peak_:.3f})'
    with tempfile.NamedTemporaryFile(suffix='.wav', delete=False) as tmp:
        sf.write(tmp.name, x.astype(np.float32), SR, subtype='FLOAT')
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', tmp.name, '-c:a', 'libvorbis',
                        '-q:a', str(quality), '-map_metadata', '-1', path], check=True)
    os.unlink(tmp.name)
    print(f'  wrote {os.path.relpath(path, ROOT)}  {len(x) / SR:6.2f} s  '
          f'{os.path.getsize(path) / 1024:6.1f} KB  peak {20 * np.log10(peak_):5.1f} dBFS')


def beat_pos(bar, beat):
    return ((bar - 1) * C.BEATS_PER_BAR + beat) * BEAT


def human(rng, ms):
    return rng.normal(0, ms / 1000.0 * SR)


# ============================================================================
# Music
# ============================================================================

def render_pad(rng, ir):
    out = np.zeros((LOOP, 2))
    bar_s = C.BEATS_PER_BAR * BEAT / SR
    for i, (_, _, voicing) in enumerate(C.CHORDS):
        start = i * C.BEATS_PER_BAR * BEAT
        for j, name in enumerate(voicing):
            v = pad_voice(mtof(C.n(name)), bar_s + 0.35, rng, attack=1.1, release=2.4)
            place(out, v * (0.9 - 0.08 * j), start - int(0.25 * SR))  # breathe in early
    for start, length, notes in C.DRONE:
        for name in notes:
            v = pad_voice(mtof(C.n(name)), length * BEAT / SR, rng, attack=6.0,
                          release=8.0, detune_cents=4.0, bright=3.0)
            place(out, v * 0.8, start * BEAT)
    # Slow swell: 4 breaths per loop (whole cycles, so the loop stays exact).
    swell = 0.85 + 0.15 * np.sin(2 * np.pi * 4 * np.arange(LOOP) / LOOP)
    out *= swell[:, None]
    out = chorus_circular(out, depth_ms=2.5, base_ms=14.0, cycles=(19, 27), mix=0.45)
    out = fft_filter(out, chain(lp(1900, 2), hp(45, 2), peak(250, 1.2, -2.0)))
    out = reverb_circular(out / np.max(np.abs(out)), ir, wet=0.38)
    return saturate(out, 1.2)


def render_musicbox(rng, ir):
    mono = np.zeros(LOOP)
    for bar, beat, name, _, vel in C.MELODY:
        v = vel * (1 + rng.normal(0, 0.06))
        place(mono, music_box(mtof(C.n(name)), v, rng), beat_pos(bar, beat) + human(rng, 7))
    out = to_stereo(mono, -0.15)
    out = echo_circular(out, int(BEAT * 0.75), feedback=0.28, repeats=3, damp=3000.0)
    out = fft_filter(out, chain(lp(6500, 2), hp(250, 2), peak(3200, 1.5, -2.5)))
    out = reverb_circular(out / np.max(np.abs(out)), ir, wet=0.33)
    return saturate(out, 1.4)


def harp_tones(bass, voicing):
    """Chord tones ascending from the bass an octave up, over two octaves."""
    root = C.n(bass) + 12
    pcs = sorted({C.n(bass) % 12} | {C.n(v) % 12 for v in voicing})
    tones = []
    m = root
    while len(tones) < 9:
        if m % 12 in pcs:
            tones.append(m)
        m += 1
    return tones


def render_harp(rng, ir):
    harp_buf = np.zeros(LOOP)
    bass_buf = np.zeros(LOOP)
    bar_s = C.BEATS_PER_BAR * BEAT / SR
    for i, (_, bass, voicing) in enumerate(C.CHORDS):
        bar = i + 1
        tones = harp_tones(bass, voicing)
        pattern = C.HARP_RUN if bar in C.HARP_RUN_BARS else C.HARP_PATTERN
        for k, idx in enumerate(pattern):
            vel = C.HARP_VELOCITY[k] * (1 + rng.normal(0, 0.08))
            # A touch of swing on the off-beats keeps it from ticking.
            pos = beat_pos(bar, k * 0.5 + (0.03 if k % 2 else 0.0)) + human(rng, 9)
            place(harp_buf, harp(mtof(tones[idx]), vel, rng), pos)
        place(bass_buf, soft_bass(mtof(C.n(bass)), 0.8, bar_s * 0.95), beat_pos(bar, 0) + human(rng, 5))
    harp_st = to_stereo(fft_filter(harp_buf, chain(lp(4200, 2), hp(90, 2))), 0.25)
    harp_st = harp_st / np.max(np.abs(harp_st))
    bass_st = to_stereo(fft_filter(bass_buf, chain(lp(900, 2), hp(38, 2))), 0.0)
    bass_st = bass_st / np.max(np.abs(bass_st))
    out = harp_st * 0.8 + bass_st * 0.55
    out = reverb_circular(out, ir, wet=0.25)
    return saturate(out / np.max(np.abs(out)), 1.3)


def render_sparkle(rng, ir):
    cel = np.zeros((LOOP, 2))
    for i, (bar, beat, name, vel) in enumerate(C.CELESTA):
        v = vel * (1 + rng.normal(0, 0.07))
        note = celesta(mtof(C.n(name)), v, rng)
        place(cel, to_stereo(note, 0.45 if i % 2 else -0.45), beat_pos(bar, beat) + human(rng, 6))
    cel = fft_filter(cel, chain(lp(9000, 2), hp(400, 2)))
    cel /= np.max(np.abs(cel))

    perc = np.zeros((LOOP, 2))
    for bar in range(1, C.BARS + 1):
        for k, vel in enumerate(C.SHAKER_VELOCITY):
            v = vel * (1 + rng.normal(0, 0.12))
            n = int(0.09 * SR)
            burst = noise_burst(rng, n, 0.006, 0.028, bp(5000, 13000))
            pan = 0.35 * np.sin(2 * np.pi * (bar * 8 + k) / 32.0)
            place(perc, to_stereo(burst * v, pan), beat_pos(bar, k * 0.5 + (0.04 if k % 2 else 0)) + human(rng, 6))
    for bar in C.TRIANGLE_BARS:
        n = int(2.5 * SR)
        t = np.arange(n) / SR
        ting = sum(a * np.sin(2 * np.pi * 2650 * r * t) * np.exp(-t / d)
                   for r, a, d in ((1.0, 1.0, 0.9), (2.41, 0.5, 0.5), (3.89, 0.3, 0.3)))
        ting[:40] *= smooth_ramp(40)
        place(perc, to_stereo(ting * 0.25, 0.3), beat_pos(bar, 0) + human(rng, 4))
    perc /= np.max(np.abs(perc))
    out = cel * 0.85 + perc * 0.35
    out = reverb_circular(out, ir, wet=0.42)
    return saturate(out / np.max(np.abs(out)), 1.3)


def render_music():
    print('Music: "Moonthread Lullaby" (F major, 70 bpm, 16 bars, '
          f'{LOOP} samples = {LOOP / SR:.3f} s)')
    ir = make_ir(np.random.default_rng(7), rt60=2.8, length=3.4, damp=3200.0)
    stems = {
        'lullaby_1_pad': render_pad(np.random.default_rng(101), ir),
        'lullaby_2_musicbox': render_musicbox(np.random.default_rng(202), ir),
        'lullaby_3_harp': render_harp(np.random.default_rng(303), ir),
        'lullaby_4_sparkle': render_sparkle(np.random.default_rng(404), ir),
    }
    for k in stems:
        stems[k] = stems[k] * 10 ** ((STEM_TARGETS[k] - lufs(stems[k])) / 20)
    mix = sum(stems.values())
    g = 10 ** ((MIX_TARGET - lufs(mix)) / 20)
    pk = np.max(np.abs(mix * g))
    if pk > 0.89:  # keep the summed mix below -1 dBFS
        g *= 0.89 / pk
    for k, x in stems.items():
        assert len(x) == LOOP
        write_ogg(os.path.join(MUSIC_DIR, k + '.ogg'), x * g, quality=2)
    m = mix * g
    print(f'  full mix: {lufs(m):.1f} LUFS, peak {20 * np.log10(np.max(np.abs(m))):.1f} dBFS')


# ============================================================================
# Ambience
# ============================================================================

def amb_len(seconds):
    return int(seconds * SR)


def render_crickets():
    rng = np.random.default_rng(11)
    L = amb_len(32.0)
    out = np.zeros((L, 2))
    # (carrier Hz, pan, chirp period s, pulses per chirp, level, distance wet)
    crickets = [(4450, -0.55, 0.92, 3, 1.0), (4870, 0.5, 1.13, 4, 0.8),
                (4100, 0.1, 0.71, 2, 0.55), (5250, -0.2, 1.37, 3, 0.4)]
    for f0, pan, period, pulses, level in crickets:
        t0 = rng.uniform(0, period)
        resting = False
        while t0 < L / SR:
            # Crickets pause now and then, so the pattern doesn't sound mechanical.
            if rng.random() < 0.06:
                resting = not resting
            if not resting:
                pulse_len = int(0.016 * SR)
                gap = int(rng.uniform(0.028, 0.034) * SR)
                n = pulses * (pulse_len + gap)
                t = np.arange(n) / SR
                f = f0 * (1 + rng.normal(0, 0.004))
                carrier = np.sin(2 * np.pi * f * t + 0.6 * np.sin(2 * np.pi * f * 2 * t))
                env = np.zeros(n)
                for p in range(pulses):
                    s = p * (pulse_len + gap)
                    env[s:s + pulse_len] = np.sin(np.linspace(0, np.pi, pulse_len)) ** 2
                chirp = carrier * env * level * (1 + rng.normal(0, 0.1))
                place(out, to_stereo(chirp, pan), t0 * SR)
            t0 += period * (1 + rng.normal(0, 0.05))
    # A distant chorus of many quiet crickets, and the night air itself.
    far = np.zeros(L)
    for _ in range(400):
        n = int(0.012 * SR)
        t = np.arange(n) / SR
        f = rng.uniform(3600, 6200)
        place(far, np.sin(2 * np.pi * f * t) * np.sin(np.linspace(0, np.pi, n)) ** 2 * rng.uniform(0.02, 0.08),
              rng.integers(0, L))
    out += to_stereo(far, 0.0)
    air = periodic_noise(L, rng, chain(pink, lp(1200, 1), hp(60, 1)), channels=2) * 0.012
    out += air * (0.7 + 0.3 * periodic_lfo(L, 2, rng))[:, None]
    ir = make_ir(np.random.default_rng(12), rt60=1.2, length=1.5, damp=6000.0, predelay=0.01)
    out = reverb_circular(out, ir, wet=0.3)
    return fft_filter(out, lp(9000, 2))


def render_wind():
    rng = np.random.default_rng(21)
    L = amb_len(36.0)
    base = periodic_noise(L, rng, chain(pink, lp(900, 2), hp(70, 2)), channels=2)
    gust = periodic_lfo(L, 3, rng, count=5, smooth=1.2)
    out = base * (0.25 + 0.75 * gust ** 1.5)[:, None]
    # Soft whistles: narrow noise bands, each swelling on its own slow cycle.
    for fc, lvl in ((420, 0.35), (560, 0.3), (740, 0.22), (980, 0.14)):
        band = periodic_noise(L, rng, bp(fc * 0.93, fc * 1.07, 4), channels=2)
        env = periodic_lfo(L, 2, rng, count=3) ** 2.5 * gust
        out += band * env[:, None] * lvl
    out = fft_filter(out, chain(lp(2500, 2), hp(50, 2)))
    return out / np.max(np.abs(out))


def render_chimes():
    rng = np.random.default_rng(31)
    L = amb_len(40.0)
    out = np.zeros((L, 2))
    notes = ['F6', 'G6', 'A6', 'C7', 'D7', 'F7']  # F major pentatonic: fits the lullaby
    cluster_times = [1.0, 7.5, 13.0, 21.5, 27.0, 34.0]
    for ct in cluster_times:
        t = ct + rng.uniform(-0.8, 0.8)
        for _ in range(rng.integers(2, 7)):
            f = mtof(C.n(notes[rng.integers(0, len(notes))])) * (1 + rng.normal(0, 0.002))
            v = rng.uniform(0.25, 0.85)
            place(out, to_stereo(tube_chime(f, v, rng, tau=rng.uniform(2.0, 3.2)), rng.uniform(-0.6, 0.6)), t * SR)
            t += rng.uniform(0.09, 0.5)
    ir = make_ir(np.random.default_rng(32), rt60=1.8, length=2.2, damp=5000.0)
    out = reverb_circular(out, ir, wet=0.3)
    out = fft_filter(out, chain(lp(10000, 2), hp(300, 2)))
    return out / np.max(np.abs(out))


def render_harbour():
    rng = np.random.default_rng(41)
    L = amb_len(30.0)
    wash = periodic_noise(L, rng, chain(pink, lp(500, 2), hp(40, 2)), channels=2)
    swell = periodic_lfo(L, 5, rng, count=3, smooth=1.5)
    out = wash * (0.35 + 0.65 * swell)[:, None] * 0.5
    # Five waves per loop, each a lap against the quay a moment after the swell.
    for w in range(5):
        t = (w * 6.0 + rng.uniform(-0.6, 0.6)) * SR
        for b in range(rng.integers(3, 6)):
            n = int(rng.uniform(0.25, 0.6) * SR)
            lo = rng.uniform(250, 500)
            burst = noise_burst(rng, n, rng.uniform(0.03, 0.08), rng.uniform(0.08, 0.2), bp(lo, lo * 5, 2))
            place(out, to_stereo(burst * rng.uniform(0.15, 0.35), rng.uniform(-0.5, 0.5)),
                  t + rng.uniform(0.4, 1.4) * SR)
        # A soft "clop" of water under the boards.
        n = int(0.15 * SR)
        tt = np.arange(n) / SR
        clop = np.sin(2 * np.pi * (180 + 300 * np.exp(-tt / 0.02)) * tt) * np.exp(-tt / 0.04)
        place(out, to_stereo(clop * 0.12, rng.uniform(-0.3, 0.3)), t + rng.uniform(0.5, 1.2) * SR)
    ir = make_ir(np.random.default_rng(42), rt60=1.0, length=1.3, damp=4000.0)
    out = reverb_circular(out, ir, wet=0.2)
    out = fft_filter(out, chain(lp(4500, 2), hp(40, 2)))
    return out / np.max(np.abs(out))


def render_deep_sea():
    """The Sleepsea: a low rumble, slow currents, bubbles, a far whale."""
    rng = np.random.default_rng(51)
    L = amb_len(32.0)
    low = periodic_noise(L, rng, chain(pink, lp(180, 2), hp(35, 2)), channels=2)
    out = low * (0.5 + 0.5 * periodic_lfo(L, 3, rng, count=3, smooth=1.5))[:, None] * 0.8
    mid = periodic_noise(L, rng, bp(260, 620, 2), channels=2)
    out += mid * (periodic_lfo(L, 4, rng, count=4) ** 2)[:, None] * 0.3
    for _ in range(11):                       # strings of bubbles
        t, pan = rng.uniform(0, 31), rng.uniform(-0.7, 0.7)
        f = rng.uniform(320, 700)
        for _ in range(rng.integers(3, 10)):
            n = int(rng.uniform(0.05, 0.11) * SR)
            tt = np.arange(n) / SR
            f1 = f * rng.uniform(0.85, 1.3)
            blip = np.sin(2 * np.pi * (f1 * tt + f1 * 3.2 * tt * tt)) * np.sin(np.linspace(0, np.pi, n)) ** 1.5
            place(out, to_stereo(blip * rng.uniform(0.05, 0.16), pan), t * SR)
            t += rng.uniform(0.05, 0.22)
    for t, f0, f1, dur in ((6.0, 174.6, 130.8, 3.2), (21.0, 146.8, 196.0, 2.8)):   # F3-C3, D3-G3
        n = int(dur * SR)
        tt = np.linspace(0, 1, n)
        f = f0 * (f1 / f0) ** (tt ** 1.4) * (1 + 0.006 * np.sin(2 * np.pi * 4.5 * tt * dur))
        ph = 2 * np.pi * np.cumsum(f) / SR
        song = (np.sin(ph) + 0.3 * np.sin(2 * ph)) * np.sin(np.pi * tt) ** 1.5
        place(out, to_stereo(song * 0.16, rng.uniform(-0.4, 0.4)), t * SR)
    ir = make_ir(np.random.default_rng(52), rt60=3.0, length=3.5, damp=1800.0)
    out = reverb_circular(out, ir, wet=0.45)
    out = fft_filter(out, chain(lp(2600, 2), hp(32, 2)))
    return out / np.max(np.abs(out))


def render_star_meadow():
    """The Stargarden: thin high air, a glassy shimmer, stars that twinkle."""
    rng = np.random.default_rng(61)
    L = amb_len(36.0)
    air = periodic_noise(L, rng, chain(pink, bp(500, 3200, 1)), channels=2)
    out = air * (0.4 + 0.6 * periodic_lfo(L, 3, rng, count=4, smooth=1.4))[:, None] * 0.16
    t = np.arange(L) / SR
    for name, pan in (('F5', -0.5), ('C6', 0.4), ('G5', 0.1), ('A5', -0.2)):
        # A whole number of cycles in the loop, so the seam is silent.
        f = round(mtof(C.n(name)) * L / SR) * SR / L
        out += to_stereo(np.sin(2 * np.pi * f * t) * periodic_lfo(L, 2, rng, count=3) ** 2 * 0.035, pan)
    notes = ['F6', 'A6', 'C7', 'D7', 'G7', 'A7']
    for _ in range(26):
        f = mtof(C.n(notes[rng.integers(0, len(notes))]))
        place(out, to_stereo(celesta(f, rng.uniform(0.1, 0.35), rng) * 0.4, rng.uniform(-0.8, 0.8)),
              rng.uniform(0, 36) * SR)
    ir = make_ir(np.random.default_rng(62), rt60=3.4, length=3.8, damp=6500.0)
    out = reverb_circular(out, ir, wet=0.5)
    out = fft_filter(out, chain(lp(9000, 2), hp(220, 2)))
    return out / np.max(np.abs(out))


def render_desert_wind():
    """The Hourglass Dunes: warm wind over sand, camel bells far away."""
    rng = np.random.default_rng(71)
    L = amb_len(34.0)
    base = periodic_noise(L, rng, chain(pink, lp(600, 2), hp(80, 2)), channels=2)
    gust = periodic_lfo(L, 3, rng, count=4, smooth=1.4)
    out = base * (0.3 + 0.7 * gust ** 1.6)[:, None]
    hiss = periodic_noise(L, rng, bp(2600, 6500, 2), channels=2)
    out += hiss * (gust ** 3)[:, None] * 0.13       # grains running down a slope
    for t0, pan in ((4.0, -0.6), (15.5, 0.5), (26.0, -0.2)):
        t = t0
        for k in range(rng.integers(4, 8)):
            f = mtof(C.n(('C6', 'F6')[k % 2])) * (1 + rng.normal(0, 0.003))
            place(out, to_stereo(tube_chime(f, 0.3, rng, tau=0.5) * 0.11, pan), t * SR)
            t += 0.62 + rng.normal(0, 0.03)
    ir = make_ir(np.random.default_rng(72), rt60=1.6, length=2.0, damp=4000.0)
    out = reverb_circular(out, ir, wet=0.25)
    out = fft_filter(out, chain(lp(7000, 2), hp(60, 2)))
    return out / np.max(np.abs(out))


def render_ambience():
    print('Ambience')
    for name, fn in (('night_crickets', render_crickets), ('night_wind', render_wind),
                     ('wind_chimes', render_chimes), ('harbour_water', render_harbour),
                     ('deep_sea', render_deep_sea), ('star_meadow', render_star_meadow),
                     ('desert_wind', render_desert_wind)):
        x = fn()
        x = x * 10 ** ((AMB_TARGETS[name] - lufs(x)) / 20)
        write_ogg(os.path.join(AMB_DIR, name + '.ogg'), x, quality=1)


# ============================================================================
# Sound effects (mono one-shots, levels close to the existing assets/audio set)
# ============================================================================

def sweep_noise(rng, n, f_from, f_to, bands=10, width=0.35):
    """Noise whose centre frequency glides from f_from to f_to (band bank)."""
    t = np.linspace(0, 1, n)
    out = np.zeros(n)
    centres = np.geomspace(min(f_from, f_to), max(f_from, f_to), bands)
    traj = np.log(f_from) + (np.log(f_to) - np.log(f_from)) * t
    for fc in centres:
        band = rng.standard_normal(n)
        band = np.fft.irfft(np.fft.rfft(band) * bp(fc * (1 - width), fc * (1 + width), 2)(np.fft.rfftfreq(n, 1 / SR)), n=n)
        band /= np.std(band) + 1e-12
        out += band * np.exp(-((traj - np.log(fc)) / 0.25) ** 2)
    return out


def sfx_well_splash(rng):
    n = int(0.9 * SR)
    x = np.zeros(n)
    t = np.arange(int(0.25 * SR)) / SR
    for when, f0, amp in ((0.0, 260, 1.0), (0.17, 620, 0.35), (0.31, 820, 0.25)):
        f = f0 * (1 + 2.2 * (1 - np.exp(-t / 0.05)))  # bubble: pitch rises
        blob = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.06) * amp
        blob[:60] *= smooth_ramp(60)
        place_linear(x, blob, when * SR)
    place_linear(x, noise_burst(rng, int(0.35 * SR), 0.004, 0.07, bp(900, 6000)) * 0.25, 0.005 * SR)
    st = to_stereo(x)
    echo = np.zeros_like(st)
    d = int(0.085 * SR)
    echo[d:] = fft_filter(st, lp(2500))[:-d] * 0.35  # stone-well echo
    return (st + echo)[:, 0]


def sfx_post_send(rng):
    n = int(0.55 * SR)
    t = np.arange(n) / SR
    env = np.sin(np.pi * np.clip(t / 0.42, 0, 1)) ** 1.5
    x = sweep_noise(rng, n, 350, 3500) * env * 0.25
    m = int(0.5 * SR)
    tt = np.arange(m) / SR
    ting = (np.sin(2 * np.pi * 1760 * tt) + 0.3 * np.sin(2 * np.pi * 3520 * tt)) * np.exp(-tt / 0.12) * 0.35
    ting[:60] *= smooth_ramp(60)
    out = np.zeros(int(0.85 * SR))
    place_linear(out, x, 0)
    place_linear(out, ting, 0.36 * SR)
    return out


def sfx_machine_clunk(rng):
    out = np.zeros(int(0.75 * SR))
    t = np.arange(int(0.3 * SR)) / SR
    thump = np.sin(2 * np.pi * np.cumsum(55 + 90 * np.exp(-t / 0.03)) / SR) * np.exp(-t / 0.08)
    place_linear(out, thump, 0)
    t = np.arange(int(0.45 * SR)) / SR
    clank = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d)
                for f, a, d in ((410, 0.5, 0.18), (1130, 0.35, 0.1), (1870, 0.2, 0.06), (2650, 0.12, 0.04)))
    clank += noise_burst(rng, len(t), 0.001, 0.012, bp(800, 5000)) * 0.4
    place_linear(out, clank * 0.6, 0.018 * SR)
    for i, when in enumerate((0.26, 0.33, 0.40)):  # ratchet as the belt moves on
        tick = noise_burst(rng, int(0.03 * SR), 0.0005, 0.006, bp(1500, 6000)) * (0.25 - i * 0.05)
        place_linear(out, tick, when * SR)
    return fft_filter(out, lp(5500, 2))


def sfx_parade_chime(rng):
    out = np.zeros(int(1.7 * SR))
    for i, name in enumerate(['F6', 'A6', 'C7', 'F7']):
        place_linear(out, celesta(mtof(C.n(name)), 0.7 + 0.08 * i, rng) * 0.5, i * 0.09 * SR)
    place_linear(out, celesta(mtof(C.n('A7')), 0.5, rng) * 0.3, 0.36 * SR)
    for k in range(8):
        burst = noise_burst(rng, int(0.06 * SR), 0.004, 0.02, bp(5000, 12000))
        place_linear(out, burst * 0.08 * (1 - k / 10), k * 0.055 * SR)
    return out


def sfx_mist_puff(rng):
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    x = sweep_noise(rng, n, 2600, 500, bands=8, width=0.5)
    env = (1 - np.exp(-t / 0.03)) * np.exp(-t / 0.22)
    out = x * env * 0.3
    for when, f in ((0.08, 2349), (0.16, 2794), (0.25, 3136)):  # faint sparkles
        m = int(0.35 * SR)
        tt = np.arange(m) / SR
        s = np.sin(2 * np.pi * f * tt) * np.exp(-tt / 0.1) * 0.06
        s[:40] *= smooth_ramp(40)
        place_linear(out, s, when * SR)
    return out


def sfx_telescope_ting(rng):
    out = np.zeros(int(1.6 * SR))
    for when, name, v in ((0.0, 'C7', 0.8), (0.11, 'G7', 0.55)):
        place_linear(out, tube_chime(mtof(C.n(name)), v, rng, tau=0.45), when * SR)
    return out


def sfx_sonar_ping(rng):
    # A round, watery ping that slides down a little and rings away.
    n = int(1.5 * SR)
    t = np.arange(n) / SR
    f = 880 * (1 - 0.06 * (1 - np.exp(-t / 0.25)))
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = (np.sin(phase) + 0.25 * np.sin(2 * phase)) * np.exp(-t / 0.28)
    x[:200] *= smooth_ramp(200)
    out = x * 0.5
    place_linear(out, x[: int(1.0 * SR)] * 0.16, 0.34 * SR)  # its echo
    return out


def sfx_bubbles(rng):
    out = np.zeros(int(1.1 * SR))
    for k in range(14):
        m = int(0.09 * SR)
        t = np.arange(m) / SR
        f0 = 380 + 700 * rng.random()
        phase = 2 * np.pi * (f0 * t + f0 * 5 * t * t)
        s = np.sin(phase) * np.exp(-t / 0.025)
        s[:60] *= smooth_ramp(60)
        place_linear(out, s * (0.25 + 0.3 * rng.random()), (0.055 * k + 0.03 * rng.random()) * SR)
    return out


def sfx_star_pluck(rng):
    # Three quick rising plucks with a glassy ring.
    out = np.zeros(int(1.0 * SR))
    for k, f in enumerate((784, 1175, 1568)):
        m = int(0.6 * SR)
        t = np.arange(m) / SR
        s = (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2.76 * f * t) * np.exp(-t / 0.05)) * np.exp(-t / 0.16)
        s[:80] *= smooth_ramp(80)
        place_linear(out, s * (0.5 - 0.08 * k), 0.06 * k * SR)
    return out


def sfx_whale_song(rng):
    # A slow, kind call: up, a wobble, and down again.
    n = int(2.2 * SR)
    t = np.arange(n) / SR
    f = 196 + 90 * np.sin(np.pi * t / 2.2) ** 2 + 4 * np.sin(2 * np.pi * 5 * t)
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.12 * np.sin(3 * phase)
    return x * np.sin(np.pi * t / 2.2) ** 1.2 * 0.5


def sfx_caravan_bells(rng):
    # Little brass bells swinging in step with a slow walk.
    out = np.zeros(int(1.5 * SR))
    for k in range(6):
        m = int(0.5 * SR)
        t = np.arange(m) / SR
        f = (1320, 1100, 1480)[k % 3] * (1 + 0.004 * rng.random())
        s = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * 2.41 * f * t) * np.exp(-t / 0.06)) * np.exp(-t / 0.11)
        s[:60] *= smooth_ramp(60)
        place_linear(out, s * (0.42 - 0.04 * k), (0.17 * k + 0.02 * (k % 2)) * SR)
    return out


def sfx_sand_flip(rng):
    # Sand rushing over, and a low bell as the glass comes to rest.
    n = int(1.9 * SR)
    t = np.arange(n) / SR
    out = sweep_noise(rng, n, 5200, 1800) * np.sin(np.pi * np.clip(t / 1.5, 0, 1)) ** 1.4 * 0.55
    m = int(0.9 * SR)
    u = np.arange(m) / SR
    bell = sum(a * np.sin(2 * np.pi * f * u) * np.exp(-u / d) for f, a, d in ((392, 0.6, 0.4), (784, 0.3, 0.25), (1176, 0.15, 0.15)))
    bell[:120] *= smooth_ramp(120)
    place_linear(out, bell * 0.6, 0.98 * SR)
    return out


def sfx_claim(rng):
    # A handful of little coins falling into a purse, going up.
    out = np.zeros(int(0.95 * SR))
    for k, name in enumerate(('C6', 'E6', 'G6', 'C7', 'E7')):
        m = int(0.4 * SR)
        t = np.arange(m) / SR
        f = mtof(C.n(name)) * (1 + 0.003 * rng.random())
        s = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2.76 * f * t) * np.exp(-t / 0.03)) * np.exp(-t / 0.09)
        s[:40] *= smooth_ramp(40)
        place_linear(out, s * (0.5 - 0.04 * k), (0.062 * k + 0.012 * rng.random()) * SR)
    return out


def sfx_chest_open(rng):
    # A wooden lid, then a warm chord with sparkles over it.
    out = np.zeros(int(1.9 * SR))
    m = int(0.16 * SR)
    t = np.arange(m) / SR
    knock = np.sin(2 * np.pi * (150 * t - 160 * t * t)) * np.exp(-t / 0.035)
    knock[:40] *= smooth_ramp(40)
    place_linear(out, knock * 0.8, 0)
    place_linear(out, knock * 0.5, 0.12 * SR)
    for k, name in enumerate(('F4', 'A4', 'C5', 'F5')):
        place_linear(out, harp(mtof(C.n(name)), 0.6, rng), (0.2 + 0.035 * k) * SR)
    for k, name in enumerate(('A5', 'C6', 'F6', 'A6', 'C7')):
        place_linear(out, celesta(mtof(C.n(name)), 0.32, rng), (0.42 + 0.075 * k) * SR)
    return out


def sfx_lantern(rng):
    # A match-like breath that catches, and a soft glow after it.
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    out = sweep_noise(rng, n, 900, 3600) * np.clip(t / 0.09, 0, 1) * np.exp(-t / 0.14) * 0.7
    for f, a in ((349.2, 0.32), (523.3, 0.24), (698.5, 0.14)):
        out += a * np.sin(2 * np.pi * f * t) * np.clip((t - 0.08) / 0.12, 0, 1) * np.exp(-np.clip(t - 0.2, 0, None) / 0.2)
    return out


def sfx_page(rng):
    # A page or a drawer: short, dry and quiet.
    n = int(0.16 * SR)
    t = np.arange(n) / SR
    return sweep_noise(rng, n, 1500, 4200) * np.sin(np.pi * np.clip(t / 0.13, 0, 1)) ** 2 * 0.4


def sfx_skill(rng):
    # A keeper rolls up their sleeves: a quick run up the scale.
    out = np.zeros(int(1.1 * SR))
    for k, name in enumerate(('C5', 'D5', 'F5', 'G5', 'A5', 'C6')):
        place_linear(out, harp(mtof(C.n(name)), 0.55, rng), 0.05 * k * SR)
    place_linear(out, celesta(mtof(C.n('F6')), 0.5, rng), 0.32 * SR)
    return out


def sfx_knock(rng):
    # Three soft knocks on a wooden door, and a little bell after.
    out = np.zeros(int(1.1 * SR))
    for k, at in enumerate((0.0, 0.17, 0.34)):
        n = int(0.14 * SR)
        t = np.arange(n) / SR
        body = np.sin(2 * np.pi * (185 + 6 * k) * t) * np.exp(-t * 42)
        body += 0.5 * np.sin(2 * np.pi * 410 * t) * np.exp(-t * 70)
        body += 0.12 * rng.standard_normal(n) * np.exp(-t * 260)
        place_linear(out, body * (0.8 + 0.1 * k), at * SR)
    place_linear(out, celesta(mtof(C.n('C6')), 0.35, rng), 0.5 * SR)
    return out


SFX = {
    'well_splash': sfx_well_splash,
    'post_send': sfx_post_send,
    'machine_clunk': sfx_machine_clunk,
    'parade_chime': sfx_parade_chime,
    'mist_puff': sfx_mist_puff,
    'telescope_ting': sfx_telescope_ting,
    'sonar_ping': sfx_sonar_ping,
    'bubbles': sfx_bubbles,
    'star_pluck': sfx_star_pluck,
    'whale_song': sfx_whale_song,
    'caravan_bells': sfx_caravan_bells,
    'sand_flip': sfx_sand_flip,
    'claim': sfx_claim,
    'chest_open': sfx_chest_open,
    'lantern': sfx_lantern,
    'page': sfx_page,
    'skill': sfx_skill,
    'knock': sfx_knock,
}


def render_sfx():
    print('Sound effects')
    ir = make_ir(np.random.default_rng(51), rt60=0.7, length=0.9, damp=5000.0)
    only = os.environ.get('ONLY')  # a comma list renders just those
    for i, (name, fn) in enumerate(SFX.items()):
        if only and name not in only.split(','):
            continue
        x = fn(np.random.default_rng(600 + i))
        x = reverb_linear(x, ir, wet=0.15).mean(axis=1)
        x = x / np.max(np.abs(x)) * 10 ** (-4.0 / 20)  # peak -4 dBFS like the existing set
        cut = len(x) - np.argmax(np.abs(x[::-1]) > 10 ** (-70 / 20))
        x = x[:cut]
        fade = min(len(x), int(0.05 * SR))
        x[-fade:] *= smooth_ramp(fade)[::-1]
        write_ogg(os.path.join(SFX_DIR, name + '.ogg'), x, quality=3)


if __name__ == '__main__':
    what = set(sys.argv[1:]) or {'music', 'ambience', 'sfx'}
    if 'music' in what:
        render_music()
    if 'ambience' in what:
        render_ambience()
    if 'sfx' in what:
        render_sfx()
