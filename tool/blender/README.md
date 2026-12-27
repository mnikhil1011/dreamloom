# Blender models by script

The three art directions for 1.9 (docs/concepts/look_1.9.jpg), all our own work.

    python3.13 -m venv bl && bl/bin/pip install bpy pillow
    bl/bin/python tool/blender/go.py lanterns well,theater 1000 110

`kit.py` holds the shapes, materials, ground, light and camera; `toybox.py`,
`lanterns.py` and `storybook.py` are the looks. Pictures land beside the
scripts (not in git).

## The paper lantern town (1.9)

    bl/bin/python tool/blender/build.py REGEX          # full quality, into the game
    bl/bin/python tool/blender/build.py REGEX draft    # quick, into the game
    bl/bin/python tool/blender/build.py REGEX FOLDER   # quick pictures only

`build.py` runs everything through one light and one glow (`sprite.py`):
its own Moon Well, looms and Dream Post in seven looks, the rest of the
first island (`square.py`, `ground.py`), and the places people visit
(`places.py`), the landmarks (`landmarks.py`), the late buildings (`late.py`)
and the other districts (`districts.py`). `paper.py` is the shared kit. `THREADS=1` lets several run
at once. `test/screenshots/town_look_test.dart` shoots the whole town at
five ages with `CAPTURE_SCREENSHOTS=1`.
