# Blender models by script

The three art directions for 1.9 (docs/concepts/look_1.9.jpg), all our own work.

    python3.13 -m venv bl && bl/bin/pip install bpy pillow
    bl/bin/python tool/blender/go.py lanterns well,theater 1000 110

`kit.py` holds the shapes, materials, ground, light and camera; `toybox.py`,
`lanterns.py` and `storybook.py` are the looks. Pictures land beside the
scripts (not in git).
