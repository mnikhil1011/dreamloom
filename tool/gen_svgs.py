#!/usr/bin/env python3
"""Writes Dreamloom's hand-written SVG icons into assets/svg/.

Run from the repo root: python3 tool/gen_svgs.py
Every shape is drawn here by hand (no third-party art), so there is no
licence to track. Colours follow SPEC.md "Style guide".
"""
import os

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'svg')
INK = '#2B2560'      # outlines (soft navy, never black)
LIGHT = '#F4F1FF'    # text colour, used as icon fill
GOLD = '#F6C75A'
GLOW = '#FFE7A3'


def svg(body, size=96):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}" '
            f'width="{size}" height="{size}">{body}</svg>\n')


S = f'stroke="{INK}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"'

ICONS = {
    # Flying dreams: a feathered wing.
    'loom_flying': f'''
<path d="M14 62 C20 34 44 18 80 16 C74 26 70 30 62 34 C70 34 74 34 78 36 C70 44 62 48 52 50
C58 52 62 54 66 58 C52 66 34 70 14 62 Z" fill="{LIGHT}" {S}/>
<path d="M26 58 C38 50 50 42 62 34 M30 62 C40 58 46 54 52 50" fill="none" {S}/>''',
    # Sweet dreams: a cupcake with a cherry.
    'loom_sweet': f'''
<path d="M26 50 L32 82 L64 82 L70 50 Z" fill="#FFC9A8" {S}/>
<path d="M38 52 L40 80 M48 52 L48 80 M58 52 L56 80" fill="none" {S}/>
<path d="M20 50 C18 38 30 32 36 34 C38 24 58 22 62 32 C72 30 80 40 76 50 Z" fill="{LIGHT}" {S}/>
<circle cx="50" cy="20" r="7" fill="#FF6F91" {S}/>''',
    # Ocean dreams: two rolling waves.
    'loom_ocean': f'''
<path d="M10 52 C20 36 34 34 42 44 C36 44 32 50 38 56 C48 64 62 54 60 42 C70 46 80 46 86 40
L86 78 L10 78 Z" fill="{LIGHT}" {S}/>
<path d="M18 68 C26 62 34 62 42 68 C50 74 58 74 66 68 C72 64 78 64 84 66" fill="none" {S}/>''',
    # Old-friend dreams: two friends side by side.
    'loom_friends': f'''
<circle cx="34" cy="34" r="12" fill="{LIGHT}" {S}/>
<circle cx="62" cy="38" r="11" fill="#FFD8C2" {S}/>
<path d="M14 82 C14 62 24 52 34 52 C44 52 54 62 54 82 Z" fill="{LIGHT}" {S}/>
<path d="M44 82 C44 66 52 56 62 56 C72 56 82 66 82 82 Z" fill="#FFD8C2" {S}/>''',
    # Adventure dreams: a compass.
    'loom_adventure': f'''
<circle cx="48" cy="48" r="34" fill="{LIGHT}" {S}/>
<circle cx="48" cy="48" r="26" fill="none" stroke="{INK}" stroke-width="2" stroke-dasharray="4 6"/>
<path d="M48 22 L56 48 L48 74 L40 48 Z" fill="#FF8A80" {S}/>
<path d="M40 48 L48 74 L56 48 Z" fill="{LIGHT}" {S}/>
<circle cx="48" cy="48" r="4" fill="{INK}"/>''',
    # Music dreams: a pair of notes.
    'loom_music': f'''
<path d="M38 70 L38 24 L74 16 L74 62" fill="none" {S}/>
<path d="M38 24 L74 16 L74 28 L38 36 Z" fill="{INK}"/>
<ellipse cx="30" cy="72" rx="11" ry="9" fill="{LIGHT}" {S}/>
<ellipse cx="66" cy="64" rx="11" ry="9" fill="{LIGHT}" {S}/>''',
    # Space dreams: a ringed planet.
    'loom_space': f'''
<circle cx="48" cy="48" r="22" fill="{LIGHT}" {S}/>
<path d="M30 40 C40 44 56 44 66 40" fill="none" stroke="{INK}" stroke-width="2"/>
<ellipse cx="48" cy="52" rx="40" ry="11" fill="none" {S} transform="rotate(-16 48 52)"/>
<circle cx="80" cy="18" r="3" fill="{GOLD}"/><circle cx="16" cy="24" r="2" fill="{GOLD}"/>''',
    # Time-travel dreams: an hourglass.
    'loom_time': f'''
<path d="M24 12 L72 12 M24 84 L72 84" fill="none" {S}/>
<path d="M30 14 C30 34 44 40 48 48 C52 40 66 34 66 14 Z" fill="{LIGHT}" {S}/>
<path d="M30 82 C30 62 44 56 48 48 C52 56 66 62 66 82 Z" fill="{LIGHT}" {S}/>
<path d="M36 80 C38 70 44 66 48 64 C52 66 58 70 60 80 Z" fill="{GOLD}"/>
<path d="M40 24 L56 24 C54 30 50 32 48 34 C46 32 42 30 40 24 Z" fill="{GOLD}"/>''',
    # Dreamlight: a glowing orb with a soft halo.
    'cur_dreamlight': f'''
<defs><radialGradient id="g" cx="50%" cy="45%" r="50%">
<stop offset="0%" stop-color="#FFFFFF"/><stop offset="45%" stop-color="{GLOW}"/>
<stop offset="100%" stop-color="{GOLD}" stop-opacity="0"/></radialGradient></defs>
<circle cx="48" cy="48" r="44" fill="url(#g)"/>
<circle cx="48" cy="48" r="20" fill="{GLOW}" stroke="{GOLD}" stroke-width="4"/>
<path d="M40 42 C42 38 46 36 50 36" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>''',
    # Moonstone: a faceted crescent gem.
    'cur_moonstone': f'''
<path d="M48 8 L82 30 L82 66 L48 88 L14 66 L14 30 Z" fill="#B9C6FF" {S}/>
<path d="M14 30 L48 44 L82 30 M48 44 L48 88" fill="none" stroke="{INK}" stroke-width="2"/>
<path d="M56 22 C44 24 38 36 42 48 C46 58 56 62 64 60 C56 66 42 64 34 54 C26 42 34 24 56 22 Z" fill="{LIGHT}"/>''',
    # Star: the premium currency.
    'cur_star': f'''
<path d="M48 8 L59 34 L87 36 L65 54 L72 82 L48 67 L24 82 L31 54 L9 36 L37 34 Z"
fill="{GOLD}" {S}/>
<path d="M40 30 L44 22" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>''',
    # Nightmare: a wobbly shadow with sleepy-grumpy eyes.
    'nightmare': f'''
<path d="M16 72 C8 52 14 24 40 16 C62 10 86 24 84 50 C90 62 86 78 76 82 C72 74 66 74 62 82
C58 74 52 74 48 82 C44 74 38 74 34 82 C28 74 22 74 16 72 Z" fill="#3B2F6B" stroke="#8E7CC3" stroke-width="4"
stroke-linejoin="round"/>
<path d="M32 44 L44 48 M68 44 L56 48" stroke="#C9B8FF" stroke-width="4" stroke-linecap="round"/>
<circle cx="38" cy="54" r="5" fill="#FFE7A3"/><circle cx="62" cy="54" r="5" fill="#FFE7A3"/>
<path d="M40 68 C46 64 54 64 60 68" fill="none" stroke="#C9B8FF" stroke-width="3" stroke-linecap="round"/>''',
    # Helper template: the app swaps #CAPCOL for each loom's colour.
    'helper': f'''
<circle cx="48" cy="58" r="26" fill="#FFE3D1" {S}/>
<path d="M22 50 C22 22 54 8 78 20 C84 23 88 28 90 34 C80 30 74 32 72 40 L74 48 L22 50 Z" fill="#CAPCOL" {S}/>
<path d="M18 52 C30 44 64 44 78 50" fill="none" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round"/>
<circle cx="88" cy="38" r="7" fill="#FFFFFF" {S}/>
<path d="M36 60 C38 63 42 63 44 60 M54 60 C56 63 60 63 62 60" fill="none" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>
<circle cx="34" cy="68" r="4" fill="#FFB3B3" opacity="0.7"/><circle cx="64" cy="68" r="4" fill="#FFB3B3" opacity="0.7"/>
<path d="M46 72 C48 74 50 74 52 72" fill="none" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>
<text x="70" y="22" font-size="12" fill="{LIGHT}" font-family="sans-serif">z</text>''',
}

# Launcher icon foreground (108 dp safe zone: keep art in the middle 66).
LAUNCHER_FG = f'''
<defs><mask id="crescent"><rect width="108" height="108" fill="#fff"/>
<circle cx="68" cy="34" r="15" fill="#000"/></mask></defs>
<circle cx="60" cy="40" r="17" fill="{GOLD}" mask="url(#crescent)"/>
<rect x="34" y="52" width="40" height="34" rx="8" fill="{GLOW}" stroke="#F6C75A" stroke-width="4"/>
<path d="M54 54 L54 84 M36 69 L72 69" stroke="#C99A2E" stroke-width="4"/>
<circle cx="36" cy="34" r="2.5" fill="{GLOW}"/><circle cx="80" cy="56" r="2" fill="{GLOW}"/>'''

LAUNCHER_BG = '''
<defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#14123A"/><stop offset="1" stop-color="#2B2560"/></linearGradient></defs>
<rect width="108" height="108" fill="url(#bg)"/>'''


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, body in ICONS.items():
        with open(os.path.join(OUT, f'{name}.svg'), 'w') as f:
            f.write(svg(body.strip()))
    with open(os.path.join(OUT, 'launcher_foreground.svg'), 'w') as f:
        f.write(svg(LAUNCHER_FG.strip(), 108))
    with open(os.path.join(OUT, 'launcher_background.svg'), 'w') as f:
        f.write(svg(LAUNCHER_BG.strip(), 108))
    with open(os.path.join(OUT, 'launcher_full.svg'), 'w') as f:
        f.write(svg((LAUNCHER_BG + LAUNCHER_FG).strip(), 108))
    print('wrote', len(ICONS) + 3, 'SVGs to', os.path.normpath(OUT))


if __name__ == '__main__':
    main()
