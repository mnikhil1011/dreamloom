# Dreamloom music and night ambience

All audio here is synthesised in code (see `assets/audio/LICENSES.md`).
Format: OGG Vorbis, 44.1 kHz, the same as the existing effects that
`GameAudio` (audioplayers) plays from `assets/audio/`.

Objective checks (levels, loop seams, sync) are in
[`analysis.md`](analysis.md); one spectrogram per file is in
[`spectrograms/`](spectrograms/).

## Files

### Music: "Moonthread Lullaby" (`assets/audio/music/`)

F major, 4/4, 70 bpm, 16 bars = 64 beats = **54.857 s = exactly 2,419,200
samples** per stem. All four stems have the same length, tempo and key, and
they are meant to play together, in sync, from the same start.

| file | layer | what it is | size | stem LUFS |
|---|---|---|---:|---:|
| `lullaby_1_pad.ogg` | 1 | warm detuned pad, one chord per bar, over a soft F/C drone; chorus, slow "breathing" swell | 366 KB | -21.0 |
| `lullaby_2_musicbox.ogg` | 2 | the music-box melody, with a dotted-eighth echo | 413 KB | -20.4 |
| `lullaby_3_harp.ogg` | 3 | plucked harp arpeggio in eighths (rising runs in bars 8 and 16) and a round, soft bass note per bar | 499 KB | -22.0 |
| `lullaby_4_sparkle.ogg` | 4 | celesta countermelody answering the melody, a soft shaker on eighths and a triangle "ting" every 4 bars | 559 KB | -24.5 |

Chords: Fmaj7 | Am7 | Bbmaj7 | F/A | Gm7 | **Bbm6** | Fmaj7 | C9sus4 |
Dm9 | Am7 | Bbmaj7 | Fmaj9 | Gm9 | **Bbm6** | Gm7 | C7sus4 (back to bar 1).
The borrowed Bbm6 (with its Db) is the small whimsical turn.

Loudness with layers added (all at volume 1.0):

| playing | LUFS | peak |
|---|---:|---:|
| layer 1 | -21.0 | -10.0 dBFS |
| layers 1-2 | -17.7 | -6.1 dBFS |
| layers 1-3 | -16.3 | -4.2 dBFS |
| layers 1-4 (full mix) | **-16.0** | -4.0 dBFS |

The stems are balanced to be summed at equal volume: the full mix is
-16 LUFS with 4 dB of headroom, so no clipping at any layer count.

### Ambience (`assets/audio/ambience/`)

Lengths differ on purpose, so when several play at once the combined
pattern only repeats after a long time.

| file | length | what it is | size | LUFS |
|---|---:|---|---:|---:|
| `night_crickets.ogg` | 32.0 s | four crickets at different pitches and places, who pause now and then, a quiet far-off chorus and soft night air | 304 KB | -24.2 |
| `night_wind.ogg` | 36.0 s | gentle pink-noise wind with slow gusts and faint whistles | 290 KB | -25.1 |
| `wind_chimes.ogg` | 40.0 s | six occasional clusters of 2-6 tube chimes in F major pentatonic (in key with the lullaby), silent in between | 194 KB | -26.1 |
| `harbour_water.ogg` | 30.0 s | optional, for Harbour City: low water wash, five slow swells with small laps and clops against the quay | 244 KB | -24.1 |
| `deep_sea.ogg` | 32.0 s | the Sleepsea: low rumble, slow currents, strings of bubbles, a far whale | 223 KB | -25.0 |
| `star_meadow.ogg` | 36.0 s | the Stargarden: thin high air, glassy tones, stars that twinkle in F major pentatonic | 343 KB | -26.0 |
| `desert_wind.ogg` | 34.0 s | the Hourglass Dunes: warm wind, running sand, camel bells far away | 311 KB | -25.0 |

Music + ambience total: about 3.7 MB (budget 4 MB).

### Sound effects (`assets/audio/sfx/`, optional)

Mono one-shots, peak -4 dBFS like the existing effects, 8-17 KB each.

| file | length | use |
|---|---:|---|
| `well_splash.ogg` | 0.86 s | a bucket "bloop" with two droplets and a stone-well echo |
| `post_send.ogg` | 1.07 s | a rising paper whoosh ending in a small bell ting |
| `machine_clunk.ogg` | 0.80 s | Loomworks/factory or conveyor: a soft thump, a metal clank and three ratchet ticks |
| `parade_chime.ogg` | 2.11 s | a rising celesta arpeggio with a shaker roll |
| `mist_puff.ogg` | 1.16 s | a soft falling breath of air with faint sparkles (mystery plot clearing) |
| `telescope_ting.ogg` | 1.45 s | Stargazing Hill: two high chime tubes, a fifth apart |
| `sonar_ping.ogg` | 1.61 s | the Nautilus Bell's ping, with one echo |
| `bubbles.ogg` | 1.37 s | the Bell going down |
| `star_pluck.ogg` | 1.01 s | a ripe star comes off its stem |
| `whale_song.ogg` | 2.51 s | Ondo sets off |
| `caravan_bells.ogg` | 1.50 s | a caravan sets off |
| `sand_flip.ogg` | 1.90 s | the Great Hourglass turns over |
| `claim.ogg` | 0.93 s | a reward taken: little coins, going up |
| `chest_open.ogg` | 2.36 s | the daily and weekly chest |
| `lantern.ogg` | 1.09 s | a lantern catches light |
| `page.ogg` | 0.67 s | a sheet slides open |
| `skill.ogg` | 1.55 s | a keeper's skill |

Note: `pubspec.yaml` lists `assets/audio/`, which does **not** include
subfolders. Add `assets/audio/music/`, `assets/audio/ambience/` and
`assets/audio/sfx/` to the asset list when wiring these in.

## Suggested layer thresholds

| layer | stem | starts when |
|---|---|---|
| 1 | pad / drone | from the first night |
| 2 | music box melody | the Loomworks is built |
| 3 | harp + bass | the Market is built |
| 4 | celesta sparkle | Stargazing Hill is built |

The layer count only ever goes up within a save; on load, start with the
layers already earned (no fade on load, or a short 1 s one).

## Suggested volumes (audioplayers volume, 0..1)

| what | volume |
|---|---:|
| each music stem | 0.55 (all the same; the mix was balanced at equal volume) |
| night_crickets | 0.5 |
| night_wind | 0.4 |
| wind_chimes | 0.45 |
| harbour_water (Harbour City only) | 0.5 |
| new sfx | 0.6 (same as `GameAudio.play`) |

With these, music sits around -21 LUFS and the ambience a few dB under
it, which leaves room for the tap effects. Duck the music to about 60 % for
a second or two under the dawn jingle if it feels crowded.

## Integration notes

**Looping and sync.** Each file loops seamlessly on its own
(`ReleaseMode.loop`). To keep the four stems in sync, create four
`AudioPlayer`s, `setSource` all four first, then call `resume()` on all of
them in the same frame, **including locked layers at volume 0**: never start a
stem late, just raise its volume. Separate Android MediaPlayers can drift by
a few tens of ms over many loops; if that becomes audible, resync once in a
while, for example every few loops when stem 1's position is near 0, read its
position and `seek` any stem that is more than 30 ms off. Because every stem
has exactly the same length, the same position is the same musical moment in
all four.

**Layer fade-in.** When a threshold is reached, ramp that stem's volume from
0 to its target over about 4-6 s (a timer stepping `setVolume` every 100 ms
is enough). Starting the fade on a bar line (positions that are multiples of
3.4286 s) sounds most musical, but it isn't needed: the stem is already
playing in time.

**Music and sound toggles.** Two separate settings:
- *Music* controls the four lullaby players. Off: pause them (keep position,
  so turning it back on resumes in sync) or fade to 0 over 1 s, then pause.
- *Sound* controls the existing `AudioService` effects, the new sfx and the
  ambience loops (ambience is "sound", not "music").
Pause all loops when the app goes to the background
(`AppLifecycleState.paused`) and resume them together. Use the same
`mixWithOthers` / `respectSilence` audio context that `GameAudio` already
sets, so the music never interrupts the player's own audio.

**Ambience.** Start crickets and wind together at night start; chimes can
run all the time (they are mostly silence). Play `harbour_water` only while
the camera is over Harbour City, fading in and out over about 2 s. The
ambience files do not need to be in sync with anything.

## Regenerating

```sh
pip install numpy scipy soundfile pyloudnorm matplotlib pillow
python3 tool/gen_audio/gen_audio.py            # everything (about 40 s)
python3 tool/gen_audio/gen_audio.py music      # or: ambience / sfx
python3 tool/gen_audio/check_audio.py          # writes analysis.md + spectrograms, exits 1 on a failed check
```

Needs `ffmpeg` with libvorbis. Output is deterministic (fixed random seeds).

- `tool/gen_audio/composition.py`: the score as data (tempo, chords, drone,
  melody, harp pattern, celesta line, percussion). Edit notes here.
- `tool/gen_audio/dsp.py`: instruments (music box, celesta, Karplus-Strong
  harp, soft bass, detuned saw pad, chime tube) and effects (circular FFT
  filters, chorus, echo, synthetic-impulse-response reverb, tanh saturation).
- `tool/gen_audio/gen_audio.py`: arrangement, mixing, loudness targets
  (`STEM_TARGETS`, `MIX_TARGET`, `AMB_TARGETS`) and encoding (Vorbis q2 for
  music, q1 for ambience, q3 for sfx).
- `tool/gen_audio/check_audio.py`: the checks described in `analysis.md`.

**How the loops stay clean.** Everything is rendered onto a ring buffer of
exactly the loop length: a note or reverb tail that runs past the end is
folded back onto the start, and filters, chorus LFOs (whole cycles per loop)
and the convolution reverb work circularly in the FFT domain. The last
sample therefore leads into the first exactly like any two neighbouring
samples, with no crossfade needed. The tempo was chosen so a beat is a whole
number of samples (37,800), so the loop is sample-exact.
