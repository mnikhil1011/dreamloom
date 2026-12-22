"""The Dreamloom lullaby, written as data.

"Moonthread Lullaby", an original composition made for Dreamloom.
F major, 4/4, 70 bpm, 16 bars (64 beats = 54.857 s). The loop is exact:
64 beats * 37800 samples per beat = 2,419,200 samples at 44.1 kHz.

Edit the tables below and run `python3 tool/gen_audio/gen_audio.py` to
re-render. Times are in beats from the start of the loop (bar 1 beat 1 = 0).
Anything that rings past the end of beat 64 is folded back onto the start,
so a note may hang over the loop point freely.
"""

TEMPO_BPM = 70
BEATS_PER_BAR = 4
BARS = 16
LOOP_BEATS = BARS * BEATS_PER_BAR  # 64

# MIDI note numbers by name, so the tables below read like a lead sheet.
_PC = {'C': 0, 'Db': 1, 'D': 2, 'Eb': 3, 'E': 4, 'F': 5, 'Gb': 6, 'G': 7,
       'Ab': 8, 'A': 9, 'Bb': 10, 'B': 11}


def n(name):
    """'A5' -> 81, 'Bb3' -> 58."""
    return 12 * (int(name[-1]) + 1) + _PC[name[:-1]]


# --- Harmony: one chord per bar --------------------------------------------
# (symbol, bass note, pad voicing). The pad voicings stay in one octave band
# and move by step so the drone layer feels like one breathing sound.
CHORDS = [
    ('Fmaj7',   'F2',  ['F3', 'A3', 'C4', 'E4']),
    ('Am7',     'A2',  ['E3', 'A3', 'C4', 'E4']),
    ('Bbmaj7',  'Bb2', ['F3', 'A3', 'Bb3', 'D4']),
    ('Fmaj7/A', 'A2',  ['F3', 'A3', 'C4', 'E4']),
    ('Gm7',     'G2',  ['F3', 'G3', 'Bb3', 'D4']),
    ('Bbm6',    'Bb2', ['F3', 'G3', 'Bb3', 'Db4']),   # borrowed minor: the whimsical turn
    ('Fmaj7',   'F2',  ['E3', 'A3', 'C4', 'E4']),
    ('C9sus4',  'C2',  ['F3', 'G3', 'Bb3', 'D4']),
    ('Dm9',     'D2',  ['F3', 'A3', 'C4', 'E4']),
    ('Am7',     'A2',  ['E3', 'G3', 'C4', 'E4']),
    ('Bbmaj7',  'Bb2', ['F3', 'A3', 'Bb3', 'D4']),
    ('Fmaj9',   'F2',  ['G3', 'A3', 'C4', 'E4']),
    ('Gm9',     'G2',  ['F3', 'A3', 'Bb3', 'D4']),
    ('Bbm6',    'Bb2', ['F3', 'G3', 'Bb3', 'Db4']),
    ('Gm7',     'G2',  ['F3', 'G3', 'Bb3', 'D4']),
    ('C7sus4',  'C2',  ['F3', 'G3', 'Bb3', 'C4']),
]

# Low drone under the pad: (start beat, length in beats, notes). Restruck
# every 8 bars with long overlaps so it never seems to start or stop.
DRONE = [
    (0, 36, ['F2', 'C3']),
    (32, 36, ['F2', 'C3']),
]

# --- Melody (music box): (bar, beat in bar, note, length in beats, velocity)
# Grace notes are short, quiet notes just before the beat.
MELODY = [
    (1, 0, 'C6', 1, .9), (1, 1, 'A5', 1, .7), (1, 2, 'F5', 2, .75),
    (2, 0, 'E5', 1, .7), (2, 1, 'G5', 1, .7), (2, 2, 'A5', 2, .8),
    (3, 0, 'Bb5', 1.5, .85), (3, 1.5, 'A5', .5, .6), (3, 2, 'G5', 1, .7), (3, 3, 'F5', 1, .65),
    (4, 0, 'A5', 3, .8), (4, 3, 'C6', 1, .65),
    (5, 0, 'D6', 1.5, .9), (5, 1.5, 'C6', .5, .6), (5, 2, 'Bb5', 1, .7), (5, 3, 'G5', 1, .65),
    (6, 0, 'Db6', 2, .85), (6, 2, 'C6', 1, .7), (6, 3, 'Bb5', 1, .65),
    (7, 0, 'A5', 1, .75), (7, 1, 'C6', 1, .75), (7, 1.88, 'E6', .12, .35), (7, 2, 'F6', 2, .9),
    (8, 0, 'D6', 1, .75), (8, 1, 'C6', 1, .7), (8, 2, 'G5', 2, .7),
    (9, 0, 'F6', 1.5, .95), (9, 1.5, 'E6', .5, .65), (9, 2, 'D6', 1, .75), (9, 3, 'A5', 1, .7),
    (10, 0, 'C6', 1.5, .8), (10, 1.5, 'A5', .5, .6), (10, 2, 'E5', 2, .7),
    (11, 0, 'D6', 1, .8), (11, 1, 'C6', 1, .7), (11, 2, 'Bb5', 1, .7), (11, 3, 'A5', 1, .65),
    (12, 0, 'G5', 1, .7), (12, 1, 'A5', 1, .7), (12, 2, 'C6', 2, .8),
    (13, 0, 'Bb5', 1.5, .85), (13, 1.5, 'A5', .5, .6), (13, 2, 'G5', 1, .7), (13, 3, 'D6', 1, .8),
    (14, 0, 'Db6', 1.5, .85), (14, 1.5, 'C6', .5, .6), (14, 2, 'Bb5', 1, .7), (14, 3, 'Ab5', 1, .7),
    (15, 0, 'G5', 2, .75), (15, 2, 'F5', 1, .65), (15, 3, 'G5', 1, .7),
    (16, 0, 'F5', 1, .65), (16, 1, 'G5', 1, .65), (16, 2, 'Bb5', 1, .7),
]

# --- Harp: arpeggio indices into the chord's tones, ascending from the bass
# an octave up. One entry per eighth note. Bars 8 and 16 get a rising run.
HARP_PATTERN = [0, 2, 4, 5, 6, 5, 4, 2]
HARP_RUN = [0, 1, 2, 3, 4, 5, 6, 7]
HARP_RUN_BARS = {8, 16}
HARP_VELOCITY = [.85, .55, .6, .5, .7, .5, .55, .45]  # gentle lilt in the bar

# --- Celesta countermelody: (bar, beat in bar, note, velocity). It answers
# the melody where the music box holds a long note.
CELESTA = [
    (1, 2.5, 'A6', .6), (1, 3, 'C7', .55),
    (2, 2.5, 'G6', .55), (2, 3, 'E6', .5),
    (4, 1, 'F6', .5), (4, 1.5, 'A6', .55), (4, 2, 'C7', .6),
    (6, 3.5, 'F6', .45),
    (7, 2.5, 'A6', .55), (7, 3, 'C7', .55), (7, 3.5, 'E7', .5),
    (8, 2.5, 'D7', .55), (8, 3, 'C7', .5),
    (10, 2.5, 'C7', .55), (10, 3, 'A6', .5), (10, 3.5, 'G6', .45),
    (12, 2.5, 'E7', .55), (12, 3, 'C7', .5),
    (14, 3.5, 'F6', .45),
    (15, 2.5, 'Bb6', .5), (15, 3, 'D7', .55), (15, 3.5, 'F7', .5),
    (16, 3, 'G6', .5), (16, 3.5, 'Bb6', .5),
]

# Shimmer percussion: a soft shaker on eighths (velocity per eighth) and a
# small triangle "ting" at the start of each 4-bar phrase.
SHAKER_VELOCITY = [.35, .18, .28, .2, .32, .18, .28, .22]
TRIANGLE_BARS = [1, 5, 9, 13]
