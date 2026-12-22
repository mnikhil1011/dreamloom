#!/usr/bin/env python3
"""Objective "listening" checks for the generated audio.

Decodes every OGG in assets/audio/{music,ambience,sfx} with ffmpeg (as the
game will hear it) and checks:
  * exact length (stems must be sample-identical in length, so they stay in sync);
  * peak, RMS and integrated loudness (LUFS, ITU-R BS.1770 via pyloudnorm);
  * loop seams: the jump from the last sample to the first, compared with the
    file's own sample-to-sample changes, plus a high-frequency burst test in a
    window straddling the seam, compared with the loudest onset in the file
    (a click shows up as a broadband spike above every real note);
  * the full four-stem mix: loudness and peak (no clipping);
  * a spectrogram PNG per file in docs/audio/spectrograms/.
Writes docs/audio/analysis.md and exits non-zero if a check fails.
"""
import glob
import os
import subprocess
import sys

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
import pyloudnorm as pyln  # noqa: E402

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
DOCS = os.path.join(ROOT, 'docs', 'audio')
SPEC = os.path.join(DOCS, 'spectrograms')
LOOP_SAMPLES = 2419200
METER = pyln.Meter(SR)


def decode(path):
    ch = int(subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'a:0', '-show_entries',
                             'stream=channels', '-of', 'csv=p=0', path],
                            capture_output=True, text=True, check=True).stdout.strip())
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 'f32le', '-'],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64).reshape(-1, ch)


def db(v):
    return 20 * np.log10(max(v, 1e-12))


def lufs(x):
    if x.shape[1] == 1:
        x = np.repeat(x, 2, axis=1) * 0.7071
    return METER.integrated_loudness(x)


def seam_stats(x):
    """Returns (seam jump / 99.9th pct of |diff|, HF energy at seam / median HF energy)."""
    d = np.abs(np.diff(x, axis=0)).max(axis=1)
    ref = np.percentile(d, 99.9)
    jump = np.abs(x[0] - x[-1]).max()
    # High-pass by second difference, energy in 256-sample windows.
    ring = np.concatenate([x[-4096:], x[:4096]]).mean(axis=1)
    hf_seam = np.sum(np.diff(ring[4096 - 128:4096 + 128], 2) ** 2)
    mono = x.mean(axis=1)
    hf = np.diff(mono, 2)
    w = 256
    k = len(hf) // w
    win = (hf[:k * w].reshape(k, w) ** 2).sum(axis=1)
    # A note can start right on the loop point (bar 1, beat 1), so the seam
    # window is compared with the loudest onsets inside the file: a click
    # would be louder in the highs than any real onset.
    return jump / (ref + 1e-12), hf_seam / (np.median(win) + 1e-12), win.max() / (np.median(win) + 1e-12)


def spectrogram(x, name, title):
    os.makedirs(SPEC, exist_ok=True)
    mono = x.mean(axis=1)
    fig, ax = plt.subplots(figsize=(8, 2.8), dpi=80)
    ax.specgram(mono, NFFT=2048, Fs=SR, noverlap=1024, cmap='magma', vmin=-130, vmax=-20)
    ax.set_ylim(0, 12000)
    ax.set_xlabel('time (s)')
    ax.set_ylabel('Hz')
    ax.set_title(title, fontsize=10)
    fig.tight_layout()
    out = os.path.join(SPEC, name + '.png')
    fig.savefig(out)
    plt.close(fig)
    try:  # a 64-colour palette keeps the PNGs small for the docs site
        from PIL import Image
        Image.open(out).convert('RGB').quantize(64).save(out, optimize=True)
    except ImportError:
        pass


def main():
    rows = []
    failures = []
    stems = {}
    for group in ('music', 'ambience', 'sfx'):
        for path in sorted(glob.glob(os.path.join(ROOT, 'assets', 'audio', group, '*.ogg'))):
            name = os.path.splitext(os.path.basename(path))[0]
            x = decode(path)
            pk = db(np.abs(x).max())
            rms = db(np.sqrt((x ** 2).mean()))
            loud = lufs(x)
            row = dict(group=group, name=name, kb=os.path.getsize(path) / 1024, sec=len(x) / SR,
                       samples=len(x), ch=x.shape[1], peak=pk, rms=rms, lufs=loud)
            if pk > -1.0:
                failures.append(f'{name}: peak {pk:.1f} dBFS above -1 dBFS')
            if group != 'sfx':
                jr, hf, hf99 = seam_stats(x)
                row.update(jump=jr, hf=hf, hf99=hf99)
                if jr > 1.0:
                    failures.append(f'{name}: seam jump {jr:.2f}x the 99.9th percentile step')
                if hf > max(hf99, 3.0):
                    failures.append(f'{name}: HF burst at seam {hf:.1f}x median (loudest inside {hf99:.1f}x)')
            if group == 'music':
                stems[name] = x
                if len(x) != LOOP_SAMPLES:
                    failures.append(f'{name}: {len(x)} samples, expected {LOOP_SAMPLES}')
            spectrogram(x, name, f'{group}/{name}.ogg  ({len(x) / SR:.2f} s, {loud:.1f} LUFS)')
            rows.append(row)

    lengths = {len(v) for v in stems.values()}
    mix = sum(stems.values())
    mix_lufs, mix_peak = lufs(mix), db(np.abs(mix).max())
    spectrogram(mix, 'lullaby_full_mix', f'all four stems summed  ({mix_lufs:.1f} LUFS)')
    mix_jr, mix_hf, mix_hf99 = seam_stats(mix)
    if len(lengths) != 1:
        failures.append(f'stem lengths differ: {sorted(lengths)}')
    if mix_peak > -1.0:
        failures.append(f'full mix peak {mix_peak:.1f} dBFS')
    cumulative = []
    acc = 0
    for name in sorted(stems):
        acc = acc + stems[name]
        cumulative.append((name, lufs(acc), db(np.abs(acc).max())))

    music_amb_kb = sum(r['kb'] for r in rows if r['group'] != 'sfx')
    if music_amb_kb > 4096:
        failures.append(f'music + ambience is {music_amb_kb:.0f} KB, over 4 MB')

    lines = ['# Audio analysis', '',
             'Generated by `python3 tool/gen_audio/check_audio.py` from the decoded OGG files.', '',
             '| file | size | length | samples | ch | peak dBFS | RMS dBFS | LUFS | seam jump | seam HF | max HF inside |',
             '|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|']
    for r in rows:
        seam = (f"{r['jump']:.2f}x", f"{r['hf']:.1f}x", f"{r['hf99']:.1f}x") if 'jump' in r else ('-', '-', '-')
        lines.append(f"| {r['group']}/{r['name']}.ogg | {r['kb']:.0f} KB | {r['sec']:.3f} s | {r['samples']} | "
                     f"{r['ch']} | {r['peak']:.1f} | {r['rms']:.1f} | {r['lufs']:.1f} | {seam[0]} | {seam[1]} | {seam[2]} |")
    lines += ['', f'Music + ambience total: **{music_amb_kb:.0f} KB**.', '',
              '## Lullaby mix', '',
              f'- Stem lengths: {sorted(lengths)} samples (all equal: {len(lengths) == 1}).',
              f'- Full mix: **{mix_lufs:.1f} LUFS**, peak **{mix_peak:.1f} dBFS**, '
              f'seam jump {mix_jr:.2f}x, seam HF {mix_hf:.1f}x (loudest onset inside {mix_hf99:.1f}x).', '',
              '| layers playing | LUFS | peak dBFS |', '|---|---:|---:|']
    for name, lu, pk in cumulative:
        lines.append(f'| up to {name} | {lu:.1f} | {pk:.1f} |')
    lines += ['', '## How to read the seam columns', '',
              '- **seam jump**: |last sample - first sample| divided by the 99.9th percentile of the '
              "file's own sample-to-sample steps. Below 1.0 means the wrap is smaller than an ordinary "
              'step inside the file, so there is no discontinuity.',
              '- **seam HF**: high-frequency energy (second difference) in a 256-sample window across the '
              'seam, divided by the median of all such windows in the file, next to the same figure for the '
              'loudest window inside the file. The lullaby starts a music-box note and a harp pluck right on '
              'bar 1, beat 1, and crickets can chirp across the seam, so the seam can be high; it passes when it '
              'is no louder than the strongest real onset inside the file. A click would stand out above all of them.', '',
              '## Result', '']
    lines += [f'- FAIL: {f}' for f in failures] or ['All checks passed.']
    os.makedirs(DOCS, exist_ok=True)
    with open(os.path.join(DOCS, 'analysis.md'), 'w') as fh:
        fh.write('\n'.join(lines) + '\n')
    print('\n'.join(lines))
    sys.exit(1 if failures else 0)


if __name__ == '__main__':
    main()
