#!/usr/bin/env python3
"""A late 1.4.1 town (the test fixture), dated two hours before 14 Jan 2027
12:00 UTC, with a full Moon Tree and shards: every 1.5 content item shows."""
import json, re, sys
d = json.load(open('test/fixtures/saves/save_v3_1_4_1.json'))
now = 1799928000000  # 2027-01-14 12:00 UTC
d['lastSeenMs'] = now - 2 * 3600 * 1000
d['shards'] = 50000
d['skills'] = re.findall(r"SkillNode\(\s*id: '(\w+)'", open('lib/config/moon_tree.dart').read())
# The simulator that made the save has no lessons: a player at 83 Dawns has.
d['seenLessons'] = re.findall(r"LessonDef\('(\w+)'", open('lib/config/stations.dart').read())
d['settings'].pop('notifyAsked', None)
json.dump(d, open(sys.argv[1], 'w'))
print(len(d['skills']), 'skills,', len(d['seenLessons']), 'lessons')
