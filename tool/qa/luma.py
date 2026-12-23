#!/usr/bin/env python3
"""Prints Luma's speech bubble text from a uiautomator dump (the longest
label in the bottom third of the screen, not a tab), or nothing.
Usage: luma.py dump.xml"""
import re
import sys
import xml.etree.ElementTree as ET

root = ET.parse(sys.argv[1]).getroot()
nodes = list(root.iter('node'))
bottom = max((int(re.findall(r'\d+', n.get('bounds'))[3]) for n in nodes), default=0)
best = ''
for n in nodes:
    label = (n.get('content-desc') or n.get('text') or '').strip()
    y1 = int(re.findall(r'\d+', n.get('bounds'))[1])
    if y1 < bottom * 0.6 or 'Tab ' in label or 'Double tap' in label:
        continue
    if len(label) > len(best):
        best = label
print(best.replace('\n', ' / ')[:100])
