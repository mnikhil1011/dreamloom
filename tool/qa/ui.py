#!/usr/bin/env python3
"""Find a UI element in a uiautomator dump by (part of) its text or
content-desc and print the centre of its bounds as "x y". Exit 1 if absent.
Usage: ui.py dump.xml "label" [--all]"""
import re
import sys
import xml.etree.ElementTree as ET

path, needle = sys.argv[1], sys.argv[2].lower()
show_all = '--all' in sys.argv
# --exact: the whole label, not a part of it ("Leave", not "Leave Dreamloom?").
exact = '--exact' in sys.argv
# --right: tap near the right edge (the button of a merged list row).
right = '--right' in sys.argv
root = ET.parse(path).getroot()
found = False
for node in root.iter('node'):
    if '--edit' in sys.argv:  # the first text box
        if 'EditText' in (node.get('class') or ''):
            x1, y1, x2, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
            print((x1 + x2) // 2, (y1 + y2) // 2)
            found = True
            break
        continue
    label = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    if show_all:
        if label.strip():
            print(repr(label.strip()), node.get('bounds'), node.get('clickable'))
        continue
    if (label.strip().lower() == needle) if exact else (needle in label.lower()):
        m = re.findall(r'\d+', node.get('bounds'))
        x1, y1, x2, y2 = map(int, m)
        print(x2 - 100 if right else (x1 + x2) // 2, (y1 + y2) // 2)
        found = True
        break
sys.exit(0 if found or show_all else 1)
