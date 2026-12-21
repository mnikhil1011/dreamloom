#!/usr/bin/env python3
"""Synthesises Dreamloom's sound effects into assets/audio/*.ogg.

Run from the repo root: python3 tool/gen_sounds.py (needs ffmpeg).
The sounds are generated from sine waves here, so they are original and
need no licence. Each file stays well under the 50 KB budget.
"""
import math
import os
import struct
import subprocess
import tempfile
import wave

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')


def note(freq, start, length, volume=0.5, decay=6.0, harmonics=(1.0, 0.35, 0.12)):
    """A soft bell: a few harmonics with an exponential decay."""
    samples = []
    for i in range(int(length * RATE)):
        t = i / RATE
        env = math.exp(-decay * t) * min(1.0, t * 200)  # 5 ms attack
        v = sum(a * math.sin(2 * math.pi * freq * (k + 1) * t)
                for k, a in enumerate(harmonics))
        samples.append(v * env * volume)
    return start, samples


def mix(notes, total):
    buf = [0.0] * int(total * RATE)
    for start, samples in notes:
        offset = int(start * RATE)
        for i, s in enumerate(samples):
            if offset + i < len(buf):
                buf[offset + i] += s
    peak = max(1e-9, max(abs(x) for x in buf))
    scale = 0.8 / peak if peak > 0.8 else 1.0
    return [x * scale for x in buf]


SOUNDS = {
    # Light pluck.
    'tap': lambda: mix([note(880, 0, 0.15, 0.4, decay=25)], 0.15),
    # Soft little bell when a spin pays out (quiet: it repeats a lot).
    'collect': lambda: mix([note(1175, 0, 0.22, 0.22, 16, harmonics=(1.0, 0.2)),
                            note(1568, 0.04, 0.2, 0.16, 18, harmonics=(1.0, 0.15))], 0.24),
    # Two quick rising notes.
    'buy': lambda: mix([note(660, 0, 0.2, 0.4, 14), note(990, 0.06, 0.25, 0.35, 12)], 0.3),
    # Little arpeggio.
    'milestone': lambda: mix([note(f, i * 0.07, 0.4, 0.35, 8)
                              for i, f in enumerate([523, 659, 784, 1047])], 0.6),
    # Warm low-high pair.
    'helper': lambda: mix([note(392, 0, 0.4, 0.4, 7), note(587, 0.12, 0.45, 0.35, 7)], 0.6),
    # Slow sunrise chord.
    'dawn': lambda: mix([note(f, i * 0.15, 1.2, 0.3, 2.5)
                         for i, f in enumerate([262, 330, 392, 523, 659])], 1.4),
    # Sparkly chime.
    'purchase': lambda: mix([note(f, i * 0.05, 0.5, 0.3, 6)
                             for i, f in enumerate([1047, 1319, 1568, 2093])], 0.7),
}


def write_wav(path, samples):
    with wave.open(path, 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(s * 32767)) for s in samples))


def main():
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name, make in SOUNDS.items():
            wav = os.path.join(tmp, f'{name}.wav')
            write_wav(wav, make())
            ogg = os.path.join(OUT, f'{name}.ogg')
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav,
                            '-c:a', 'libvorbis', '-q:a', '3', ogg], check=True)
            size = os.path.getsize(ogg)
            assert size < 50_000, f'{name} is {size} bytes'
            print(f'{name}.ogg {size} bytes')


if __name__ == '__main__':
    main()
