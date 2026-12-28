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
    # Music dreams: a pair of notes, light so that they show on dark.
    'loom_music': f'''
<path d="M38 70 L38 28 M74 62 L74 20" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>
<path d="M36 22 L76 13 L76 27 L36 36 Z" fill="{LIGHT}" {S}/>
<path d="M38 70 L38 30 M74 62 L74 22" stroke="{LIGHT}" stroke-width="5" stroke-linecap="round"/>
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
    # The gem, a whole picture of its own size.
    'cur_star': '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
  <path d="M20 8h24l14 16-26 34L6 24z" fill="#9B4DE8" stroke="#5B2A9E" stroke-width="3" stroke-linejoin="round"/>
  <path d="M20 8h24l-6 16H26z" fill="#F3C6FF"/>
  <path d="M20 8L6 24h20z" fill="#D88BFF"/>
  <path d="M44 8l14 16H38z" fill="#C06BFF"/>
  <path d="M26 24h12l-6 34z" fill="#C982FF"/>
  <path d="M6 24h20l6 34z" fill="#B061F5"/>
  <path d="M23 12l-7 8" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round"/>
</svg>
''',
    # Deepglow: a drop of light from the Sleepsea (flat colours only).
    'cur_deepglow': f'''
<path d="M48 6 C60 26 78 42 78 60 C78 78 64 90 48 90 C32 90 18 78 18 60 C18 42 36 26 48 6 Z" fill="#3FD8CC" {S}/>
<path d="M48 34 C55 46 64 54 64 64 C64 74 57 80 48 80 C39 80 32 74 32 64 C32 54 41 46 48 34 Z" fill="#C9FFF6"/>
<path d="M29 58 C30 52 33 47 36 43" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>''',
    # Pearl: in its open shell.
    'cur_pearl': f'''
<path d="M8 46 C14 20 34 8 48 8 C62 8 82 20 88 46 Z" fill="#F2A9C8" {S}/>
<path d="M30 42 L26 18 M48 42 L48 10 M66 42 L70 18" fill="none" stroke="{INK}" stroke-width="2"/>
<path d="M8 58 C14 80 32 88 48 88 C64 88 82 80 88 58 Z" fill="#FFD9E6" {S}/>
<circle cx="48" cy="54" r="21" fill="#FFF8EC" {S}/>
<path d="M38 50 C39 45 43 42 48 41" fill="none" stroke="#C9B8FF" stroke-width="4" stroke-linecap="round"/>''',
    # Stardust: a small pile of pink glitter with a sparkle over it.
    'cur_stardust': f'''
<path d="M8 82 C18 62 34 58 48 48 C62 58 78 62 88 82 C76 90 20 90 8 82 Z" fill="#F2A7D8" {S}/>
<circle cx="32" cy="74" r="5" fill="#FFF0FA"/><circle cx="50" cy="66" r="5" fill="#FFF0FA"/>
<circle cx="66" cy="76" r="5" fill="#FFF0FA"/><circle cx="48" cy="80" r="3" fill="#C9A8FF"/>
<path d="M48 4 C50 18 56 22 68 24 C56 26 50 30 48 44 C46 30 40 26 28 24 C40 22 46 18 48 4 Z" fill="#FFF0FA" {S}/>''',
    # Starfruit: a round fruit, cut open to its star.
    'cur_starfruit': f'''
<circle cx="48" cy="54" r="34" fill="#FF8A4A" {S}/>
<circle cx="48" cy="54" r="24" fill="#FFD9A0"/>
<path d="M48 34 L54 47 L68 48 L57 57 L61 71 L48 63 L35 71 L39 57 L28 48 L42 47 Z" fill="#FF8A4A"/>
<path d="M48 20 C46 8 56 2 74 4 C72 18 60 24 48 20 Z" fill="#7FCF94" {S}/>''',
    # Star seeds: a seed with a light in it.
    'cur_star_seeds': f'''
<path d="M48 14 C68 26 76 44 72 62 C68 80 58 88 48 88 C38 88 28 80 24 62 C20 44 28 26 48 14 Z" fill="#B98A5A" {S}/>
<path d="M48 40 L53 52 L66 53 L56 61 L59 74 L48 67 L37 74 L40 61 L30 53 L43 52 Z" fill="#FFE08A"/>
<path d="M48 16 C50 6 60 2 72 6 C68 16 58 20 48 16 Z" fill="#7FCF94" {S}/>''',
    # Glimmer sand: a gold coin with a dune on it.
    'cur_glimmer': f'''
<circle cx="48" cy="48" r="40" fill="#E9B44C" {S}/>
<circle cx="48" cy="48" r="30" fill="#FFE3A0"/>
<path d="M19 56 C28 42 38 40 48 52 C56 42 66 42 77 56 C74 68 62 78 48 78 C34 78 22 68 19 56 Z" fill="#E09A3A"/>
<path d="M48 20 L52 30 L62 32 L52 35 L48 46 L44 35 L34 32 L44 30 Z" fill="#FFF8E0"/>''',
    # Sleep sand: a tied sack with a moon.
    'cur_sleep_sand': f'''
<path d="M34 28 C20 38 10 56 14 72 C18 88 78 88 82 72 C86 56 76 38 62 28 Z" fill="#9B86E0" {S}/>
<path d="M30 10 C38 16 42 8 48 12 C54 8 58 16 66 10 L62 28 L34 28 Z" fill="#D8C8FF" {S}/>
<path d="M32 28 L64 28" fill="none" stroke="#F2C35A" stroke-width="7" stroke-linecap="round"/>
<path d="M54 44 C42 44 34 52 34 62 C34 72 44 78 54 76 C46 72 43 67 43 60 C43 53 47 47 54 44 Z" fill="#FFF0B8"/>''',
    # Banked time: an hourglass.
    'cur_time': f'''
<path d="M24 14 L72 14 L72 24 C72 38 56 42 54 48 C56 54 72 58 72 72 L72 82 L24 82 L24 72 C24 58 40 54 42 48 C40 42 24 38 24 24 Z" fill="#BFE6FA" {S}/>
<path d="M34 30 L62 30 C58 38 50 40 48 46 C46 40 38 38 34 30 Z" fill="#FFCF6A"/>
<path d="M30 78 C32 66 44 64 48 56 C52 64 64 66 66 78 Z" fill="#FFCF6A"/>
<path d="M18 12 L78 12 M18 84 L78 84" fill="none" stroke="#8A5AA0" stroke-width="11" stroke-linecap="round"/>''',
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

    # ------------------------------------------------ Harbour City looms
    # Gull-flight dreams: a gull gliding over a wave.
    'loom_harbour_gull': f'''
<path d="M10 40 C22 30 34 30 46 42 C58 28 74 26 86 34 C74 36 64 42 56 52 L46 48 L38 54 C30 44 20 40 10 40 Z" fill="{LIGHT}" {S}/>
<path d="M46 42 L50 50" fill="none" {S}/>
<path d="M12 76 C22 68 32 68 42 76 C52 84 62 84 72 76 C78 72 82 72 86 74" fill="none" {S}/>''',
    # Warm-chowder dreams: a steaming bowl.
    'loom_harbour_chowder': f'''
<path d="M36 34 C30 26 42 22 36 12 M50 34 C44 26 56 22 50 12 M64 34 C58 26 70 22 64 12" fill="none" {S}/>
<path d="M12 46 L84 46 C84 68 68 82 48 82 C28 82 12 68 12 46 Z" fill="#FFD1A8" {S}/>
<path d="M22 56 C34 62 62 62 74 56" fill="none" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>''',
    # Lighthouse dreams: a striped tower with a beam.
    'loom_harbour_lighthouse': f'''
<path d="M8 20 L38 30 L38 38 L8 46 Z M88 20 L58 30 L58 38 L88 46 Z" fill="{GLOW}" opacity="0.8"/>
<path d="M36 26 L60 26 L60 40 L36 40 Z" fill="{GLOW}" {S}/>
<path d="M32 26 L48 12 L64 26 Z" fill="#FF8A80" {S}/>
<path d="M38 40 L58 40 L64 86 L32 86 Z" fill="{LIGHT}" {S}/>
<path d="M36 56 L60 56 L61 68 L35 68 Z" fill="#FF8A80"/>''',
    # Mermaid dreams: a curling tail fin.
    'loom_harbour_mermaid': f'''
<path d="M44 12 C62 20 66 40 58 56 C54 64 52 70 54 76 C44 70 40 60 42 50 C44 38 40 24 44 12 Z" fill="#8FF0D0" {S}/>
<path d="M54 76 C42 74 28 78 20 88 C34 86 46 86 54 80 C60 86 72 88 84 86 C76 78 64 74 54 76 Z" fill="#8FF0D0" {S}/>
<path d="M48 26 C52 28 54 32 54 36 M46 40 C50 42 52 46 52 50" fill="none" stroke="{INK}" stroke-width="2"/>''',
    # Treasure-map dreams: a folded map with an X.
    'loom_harbour_treasure': f'''
<path d="M12 22 L36 14 L60 22 L84 14 L84 76 L60 84 L36 76 L12 84 Z" fill="#F3D9A4" {S}/>
<path d="M36 14 L36 76 M60 22 L60 84" fill="none" stroke="{INK}" stroke-width="2"/>
<path d="M20 64 C28 52 40 60 48 48" fill="none" stroke="{INK}" stroke-width="3" stroke-dasharray="4 5"/>
<path d="M58 34 L72 48 M72 34 L58 48" fill="none" stroke="#FF6F6F" stroke-width="5" stroke-linecap="round"/>''',
    # Night-ferry dreams: a little ferry under a crescent.
    'loom_harbour_ferry': f'''
<path d="M72 12 C62 14 58 26 64 34 C56 34 50 26 52 18 C56 12 64 10 72 12 Z" fill="{GOLD}"/>
<path d="M34 38 L62 38 L62 54 L34 54 Z" fill="{LIGHT}" {S}/>
<path d="M40 44 L44 44 M52 44 L56 44" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>
<path d="M12 54 L84 54 L74 72 L22 72 Z" fill="#B0B8FF" {S}/>
<path d="M10 82 C20 76 30 76 40 82 C50 88 60 88 70 82 C76 78 82 78 86 80" fill="none" {S}/>''',
    # Teacup-storm dreams: a teacup under a tiny raincloud.
    'loom_harbour_storm': f'''
<path d="M26 30 C22 20 34 14 40 18 C44 8 62 8 64 18 C74 16 80 26 74 32 Z" fill="#C6A8FF" {S}/>
<path d="M50 32 L44 42 L52 42 L46 52" fill="none" stroke="{GOLD}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>
<path d="M18 56 L70 56 C70 74 60 84 44 84 C28 84 18 74 18 56 Z" fill="{LIGHT}" {S}/>
<path d="M70 62 C82 60 84 74 70 74" fill="none" {S}/>''',
    # Faraway-port dreams: an anchor.
    # Light lines in a dark outline, so that it shows on dark.
    'loom_harbour_port': ''.join(f'''
<path d="M48 26 L48 82 M34 38 L62 38 M16 58 C18 74 32 84 48 84 C64 84 78 74 80 58 M9 64 L16 54 L24 62 M87 64 L80 54 L72 62" fill="none" stroke="{c}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'''
        for c, w in ((INK, 12), (LIGHT, 5))) + f'''
<circle cx="48" cy="18" r="8" fill="{LIGHT}" {S}/>''',
    # ----------------------------------------------- Floating Isles looms
    # Cloud-hopping dreams: a puffy cloud with a hop arc.
    'loom_isles_cloud': f'''
<path d="M18 70 C6 70 6 52 20 52 C20 38 38 34 44 44 C50 30 74 32 74 50 C88 50 90 70 76 70 Z" fill="{LIGHT}" {S}/>
<path d="M22 30 C30 14 46 14 54 26" fill="none" stroke="{GOLD}" stroke-width="3" stroke-dasharray="3 5" stroke-linecap="round"/>
<circle cx="58" cy="28" r="4" fill="{GOLD}"/>''',
    # Kite dreams: a diamond kite with a ribbon tail.
    'loom_isles_kite': f'''
<path d="M54 8 L80 34 L54 64 L28 34 Z" fill="#FFB3A8" {S}/>
<path d="M54 8 L54 64 M28 34 L80 34" fill="none" stroke="{INK}" stroke-width="2"/>
<path d="M54 64 C46 70 52 76 42 80 C34 84 38 90 26 90" fill="none" {S}/>
<path d="M44 78 L38 72 M34 86 L30 80" fill="none" stroke="{GOLD}" stroke-width="4" stroke-linecap="round"/>''',
    # Sky-whale dreams: a whale swimming through the air.
    'loom_isles_whale': f'''
<path d="M12 54 C12 34 34 26 54 32 C68 36 76 46 80 52 C84 46 88 40 92 40 C90 50 90 60 92 68 C86 66 82 62 80 58 C74 70 56 78 38 76 C22 74 12 66 12 54 Z" fill="#8EC5FF" {S}/>
<path d="M18 60 C30 66 48 66 62 60" fill="none" stroke="{LIGHT}" stroke-width="4" stroke-linecap="round"/>
<circle cx="28" cy="48" r="3" fill="{INK}"/>
<path d="M36 26 C34 18 40 14 38 8 M44 26 C46 20 50 18 50 12" fill="none" stroke="{LIGHT}" stroke-width="3" stroke-linecap="round"/>''',
    # Upside-down garden dreams: flowers hanging from a floating rock.
    'loom_isles_garden': f'''
<path d="M10 18 L86 18 L72 36 L24 36 Z" fill="#C9B79C" {S}/>
<path d="M34 36 L34 58 M62 36 L62 66" fill="none" {S}/>
<circle cx="34" cy="64" r="8" fill="#FFB3D9" {S}/><circle cx="34" cy="64" r="3" fill="{GOLD}"/>
<circle cx="62" cy="72" r="9" fill="#B8F0A0" {S}/><circle cx="62" cy="72" r="3" fill="{GOLD}"/>
<path d="M24 10 C28 4 34 4 38 10" fill="none" stroke="#B8F0A0" stroke-width="4" stroke-linecap="round"/>''',
    # Comet-riding dreams: a comet with a long tail.
    'loom_isles_comet': f'''
<path d="M8 86 C30 70 46 54 56 42 L66 52 C52 62 34 74 8 86 Z" fill="{GLOW}" opacity="0.9"/>
<path d="M14 66 C30 56 42 48 52 40" fill="none" stroke="{GOLD}" stroke-width="3" stroke-linecap="round"/>
<circle cx="66" cy="34" r="18" fill="{GOLD}" {S}/>
<path d="M60 28 C62 24 66 22 70 22" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>''',
    # Aurora dreams: three ribbons of light.
    'loom_isles_aurora': f'''
<path d="M8 40 C24 20 40 52 56 32 C66 20 78 24 88 30" fill="none" stroke="#39D3A6" stroke-width="9" stroke-linecap="round"/>
<path d="M8 58 C24 38 40 70 56 50 C66 38 78 42 88 48" fill="none" stroke="#6A7CFF" stroke-width="9" stroke-linecap="round"/>
<path d="M8 76 C24 56 40 88 56 68 C66 56 78 60 88 66" fill="none" stroke="#C86BFA" stroke-width="9" stroke-linecap="round"/>''',
    # Gentle-giant dreams: a big friendly face peeking over a hill.
    'loom_isles_giant': f'''
<path d="M14 66 C14 34 30 16 48 16 C66 16 82 34 82 66 Z" fill="#D9B8FF" {S}/>
<path d="M34 44 C36 48 40 48 42 44 M54 44 C56 48 60 48 62 44" fill="none" {S}/>
<path d="M40 56 C44 60 52 60 56 56" fill="none" {S}/>
<path d="M6 82 C20 64 40 64 52 74 C64 64 80 66 90 82 Z" fill="#B8F0A0" {S}/>''',
    # Moon-picnic dreams: a basket on a crescent moon.
    'loom_isles_picnic': f'''
<path d="M70 14 C44 14 26 36 30 60 C34 80 56 90 74 84 C52 82 40 64 44 44 C48 28 58 18 70 14 Z" fill="#FFF4C8" {S}/>
<path d="M46 50 L80 50 L76 74 L50 74 Z" fill="#E8B07A" {S}/>
<path d="M50 50 C50 36 76 36 76 50" fill="none" {S}/>
<path d="M48 62 L78 62" stroke="{INK}" stroke-width="2"/>''',
    # --------------------------------------------- Lantern Festival looms
    # Paper lanterns: a round paper lantern.
    'event_lantern_paper': f'''
<path d="M48 6 L48 16" fill="none" {S}/>
<path d="M36 16 L60 16 L60 22 L36 22 Z" fill="{INK}"/>
<ellipse cx="48" cy="50" rx="30" ry="28" fill="#FFC27A" {S}/>
<path d="M48 22 C36 34 36 66 48 78 C60 66 60 34 48 22 M26 40 L70 40 M24 60 L72 60" fill="none" stroke="{INK}" stroke-width="2"/>
<path d="M36 78 L60 78 L60 84 L36 84 Z" fill="{INK}"/>
<path d="M44 84 L44 92 M52 84 L52 92" stroke="#FF6F6F" stroke-width="3" stroke-linecap="round"/>''',
    # River lanterns: a lantern floating on water.
    'event_lantern_river': f'''
<path d="M34 30 L62 30 L66 64 L30 64 Z" fill="#8FD8FF" {S}/>
<path d="M40 40 C44 46 52 46 56 40" fill="none" stroke="{GLOW}" stroke-width="5" stroke-linecap="round"/>
<path d="M26 64 L70 64 L64 72 L32 72 Z" fill="#E8B07A" {S}/>
<path d="M8 80 C18 74 28 74 38 80 C48 86 58 86 68 80 C76 76 82 76 88 78" fill="none" {S}/>
<circle cx="48" cy="20" r="5" fill="{GLOW}"/>''',
    # Sky lanterns: a tall lantern rising with a flame.
    'event_lantern_sky': f'''
<path d="M30 14 L66 14 L60 70 L36 70 Z" fill="#FF9FB0" {S}/>
<path d="M38 30 L58 30 M40 48 L56 48" fill="none" stroke="{INK}" stroke-width="2"/>
<path d="M48 64 C42 72 44 80 48 84 C52 80 54 72 48 64 Z" fill="{GOLD}" {S}/>
<circle cx="18" cy="30" r="3" fill="{GLOW}"/><circle cx="80" cy="44" r="3" fill="{GLOW}"/>''',
    # Moon lanterns: a glowing moon-shaped lantern.
    'event_lantern_moon': f'''
<path d="M48 4 L48 14" fill="none" {S}/>
<circle cx="48" cy="50" r="36" fill="{GLOW}" opacity="0.35"/>
<circle cx="48" cy="50" r="28" fill="#FFF1A8" {S}/>
<path d="M58 30 C46 32 38 44 42 56 C46 66 56 70 64 68 C54 76 38 72 32 60 C26 46 38 30 58 30 Z" fill="{GOLD}"/>
<path d="M40 82 L56 82" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>''',
    # ------------------------------------------------- Star Shower looms
    # Sparks: one plump falling star with a trail.
    'event_star_spark': f'''
<path d="M12 14 L36 38 M26 8 L44 30 M8 30 L30 46" fill="none" stroke="{GLOW}" stroke-width="4" stroke-linecap="round"/>
<path d="M58 30 L66 48 L86 50 L71 63 L76 83 L58 72 L40 83 L45 63 L30 50 L50 48 Z" fill="#FFE7A3" {S}/>''',
    # Star jars: a corked jar of small stars.
    'event_star_jar': f'''
<path d="M36 10 L60 10 L60 22 L36 22 Z" fill="#E8B07A" {S}/>
<path d="M30 22 L66 22 C78 34 80 46 80 58 C80 78 70 88 48 88 C26 88 16 78 16 58 C16 46 18 34 30 22 Z" fill="#9FD8FF" {S}/>
<path d="M38 44 L41 51 L48 52 L43 57 L44 64 L38 60 L32 64 L33 57 L28 52 L35 51 Z" fill="{GLOW}"/>
<path d="M60 56 L63 63 L70 64 L65 69 L66 76 L60 72 L54 76 L55 69 L50 64 L57 63 Z" fill="{GOLD}"/>''',
    # Tame comets: a round comet with a swept tail.
    'event_star_comet': f'''
<path d="M10 16 C30 18 48 30 58 42 L42 60 C34 46 22 30 10 16 Z" fill="#C9A6FF" {S}/>
<path d="M30 10 C46 16 58 26 66 38" fill="none" stroke="{GLOW}" stroke-width="4" stroke-linecap="round"/>
<circle cx="60" cy="60" r="24" fill="#FFF1A8" {S}/>
<circle cx="53" cy="58" r="3" fill="{INK}"/><circle cx="68" cy="58" r="3" fill="{INK}"/>
<path d="M55 67 C58 71 63 71 66 67" fill="none" {S}/>''',
    # Constellations: stars joined into a crown.
    'event_star_crown': f'''
<path d="M14 70 L24 32 L40 56 L50 20 L60 56 L76 32 L84 70" fill="none" stroke="#FFB4D2" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"/>
<circle cx="14" cy="70" r="7" fill="{GLOW}" {S}/><circle cx="24" cy="32" r="7" fill="{GOLD}" {S}/>
<circle cx="50" cy="20" r="9" fill="{GLOW}" {S}/><circle cx="76" cy="32" r="7" fill="{GOLD}" {S}/>
<circle cx="84" cy="70" r="7" fill="{GLOW}" {S}/>
<path d="M22 84 L78 84" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>''',
    # Pearl Regatta (1.6): shell boats, a pearl buoy, a swan boat, a cup.
    'event_sea_shell': f'''
<path d="M10 58 C10 28 28 12 48 12 C68 12 86 28 86 58 L48 70 Z" fill="#FFB4C8" {S}/>
<path d="M48 14 L48 68 M30 20 L42 66 M66 20 L54 66" fill="none" stroke="{INK}" stroke-width="2.5"/>
<path d="M12 66 L84 66 C80 80 68 86 48 86 C28 86 16 80 12 66 Z" fill="#5FC2D8" {S}/>''',
    'event_sea_buoy': f'''
<path d="M30 60 L38 24 L58 24 L66 60 Z" fill="#FF8F9E" {S}/>
<path d="M35 40 L61 40" stroke="{GLOW}" stroke-width="8"/>
<circle cx="48" cy="16" r="10" fill="#F4F0FF" {S}/>
<path d="M14 60 L82 60 C80 78 66 86 48 86 C30 86 16 78 14 60 Z" fill="#3FA9C9" {S}/>''',
    'event_sea_swan': f'''
<path d="M26 60 C14 40 18 14 38 14 C52 14 54 30 42 34 C36 38 38 48 44 54 L82 40 C88 62 76 84 50 84 C32 84 26 74 26 60 Z" fill="#F4F0FF" {S}/>
<path d="M50 24 L62 28 L50 32 Z" fill="{GOLD}" {S}/>
<circle cx="40" cy="22" r="3" fill="{INK}"/>
<path d="M50 62 C60 64 70 60 76 52" fill="none" {S}/>''',
    'event_sea_cup': f'''
<path d="M26 14 L70 14 C70 42 62 56 48 56 C34 56 26 42 26 14 Z" fill="{GOLD}" {S}/>
<path d="M26 20 C8 18 10 42 32 42 M70 20 C88 18 86 42 64 42" fill="none" {S}/>
<path d="M44 56 L52 56 L54 72 L42 72 Z" fill="#E8A83C" {S}/>
<path d="M28 72 L68 72 L72 86 L24 86 Z" fill="#3FA9C9" {S}/>
<circle cx="48" cy="32" r="9" fill="#F4F0FF" {S}/>''',
    # Caravan Fair (1.6): sugared dates, music boxes, carpets, the big wheel.
    'event_fair_dates': f'''
<path d="M14 44 L82 44 L72 84 L24 84 Z" fill="#B98AE8" {S}/>
<circle cx="32" cy="34" r="13" fill="#C77B4A" {S}/><circle cx="62" cy="34" r="13" fill="#C77B4A" {S}/>
<circle cx="47" cy="24" r="13" fill="#E09A5F" {S}/>
<path d="M40 20 L46 16 M56 30 L62 26" stroke="{GLOW}" stroke-width="4" stroke-linecap="round"/>''',
    'event_fair_box': f'''
<path d="M14 44 L82 44 L82 84 L14 84 Z" fill="#7A4AB0" {S}/>
<path d="M14 44 L24 18 L92 18 L82 44 Z" fill="#B98AE8" {S}/>
<path d="M38 74 L38 54 L56 50 L56 70" fill="none" stroke="{GLOW}" stroke-width="5"/>
<circle cx="34" cy="74" r="6" fill="{GOLD}"/><circle cx="52" cy="70" r="6" fill="{GOLD}"/>''',
    'event_fair_carpet': f'''
<path d="M6 54 C20 40 34 66 48 54 C62 42 76 68 90 52 L84 74 C70 88 60 62 46 74 C32 86 22 62 12 76 Z" fill="#FF8F9E" {S}/>
<path d="M18 58 C30 52 38 68 50 62 C62 54 70 72 82 62" fill="none" stroke="{GOLD}" stroke-width="4"/>
<path d="M44 14 L48 24 L58 25 L50 32 L53 42 L44 36 L35 42 L38 32 L30 25 L40 24 Z" fill="{GLOW}" {S}/>''',
    'event_fair_wheel': f'''
<path d="M48 48 L30 88 M48 48 L66 88" stroke="#B98AE8" stroke-width="6" stroke-linecap="round"/>
<circle cx="48" cy="42" r="30" fill="none" stroke="{GOLD}" stroke-width="6"/>
<path d="M48 12 L48 72 M18 42 L78 42 M27 21 L69 63 M69 21 L27 63" stroke="{GLOW}" stroke-width="2.5"/>
<circle cx="48" cy="12" r="8" fill="#FF8F9E" {S}/><circle cx="78" cy="42" r="8" fill="#5FC2D8" {S}/>
<circle cx="48" cy="72" r="8" fill="#B98AE8" {S}/><circle cx="18" cy="42" r="8" fill="{GLOW}" {S}/>
<circle cx="48" cy="42" r="6" fill="{GLOW}" {S}/>''',
    # Dream Theater Night (1.9): a sock puppet, a shadow play, a violin, a mask.
    'event_theater_puppet': f'''
<path d="M34 88 L34 50 C18 46 14 20 36 14 C52 8 84 18 86 36 C86 44 78 46 66 44 C80 48 84 58 72 60 C66 62 62 60 62 60 L62 88 Z" fill="#FFC27A" {S}/>
<path d="M52 44 L68 44" fill="none" {S}/>
<circle cx="42" cy="28" r="6" fill="{GLOW}" {S}/><circle cx="58" cy="26" r="6" fill="{GLOW}" {S}/>
<path d="M34 72 L62 72 M34 80 L62 80" stroke="#FF6F6F" stroke-width="4"/>
<path d="M26 14 L34 4 L40 14" fill="#B98AE8" {S}/>''',
    'event_theater_shadow': f'''
<path d="M12 14 L84 14 L84 70 L12 70 Z" fill="{GLOW}" {S}/>
<path d="M26 64 C24 50 30 44 36 42 L30 28 L42 36 L54 28 L50 42 C60 46 62 56 60 64 Z" fill="#5A3A8C"/>
<circle cx="70" cy="28" r="7" fill="{GOLD}"/>
<path d="M12 70 L4 86 M84 70 L92 86 M48 70 L48 86" fill="none" {S}/>''',
    'event_theater_violin': f'''
<path d="M20 58 C12 68 14 82 26 86 C38 90 44 82 48 76 C52 70 60 70 64 62 C70 50 58 38 46 44 C40 48 38 50 34 50 C28 50 24 52 20 58 Z" fill="#E09A5F" {S}/>
<path d="M36 68 L82 16" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>
<path d="M78 10 L90 20" stroke="{GOLD}" stroke-width="7" stroke-linecap="round"/>
<path d="M30 58 L36 64 M44 74 L50 78" fill="none" {S}/>
<path d="M56 88 L90 48" stroke="{GLOW}" stroke-width="4" stroke-linecap="round"/>''',
    'event_theater_mask': f'''
<path d="M10 22 C32 32 64 32 86 22 C90 58 72 86 48 88 C24 86 6 58 10 22 Z" fill="{GOLD}" {S}/>
<path d="M24 46 C30 38 38 40 42 48 M54 48 C58 40 66 38 72 46" fill="none" {S}/>
<path d="M28 60 C38 76 58 76 68 60 C58 64 38 64 28 60 Z" fill="#FF6F6F" {S}/>
<circle cx="24" cy="14" r="7" fill="#FF9FB0" {S}/><circle cx="72" cy="14" r="7" fill="#FF9FB0" {S}/>
<circle cx="48" cy="18" r="8" fill="#FF6F6F" {S}/>''',
    # ------------------------------------------------------------ extras
    # Dream shard: a glowing crystal shard (Moon Tree currency).
    'cur_shard': f'''
<path d="M48 6 L70 34 L58 90 L38 90 L26 34 Z" fill="#B8E8FF" {S}/>
<path d="M26 34 L48 46 L70 34 M48 46 L48 90" fill="none" stroke="{INK}" stroke-width="2"/>
<path d="M40 22 L46 14" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/>
<circle cx="80" cy="16" r="3" fill="{GLOW}"/><circle cx="14" cy="60" r="2.5" fill="{GLOW}"/>''',
    # Dream jar: a glass jar holding stars.
    'dream_jar': '''
<path d="M30 10 L66 10 L66 20 L30 20 Z" fill="#E8B07A" stroke="#2B2560" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>
<path d="M32 20 C18 28 16 40 16 56 C16 76 28 88 48 88 C68 88 80 76 80 56 C80 40 78 28 64 20 Z" fill="#F4F1FF" fill-opacity="0.35" stroke="#2B2560" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>
<path d="M31 50 h14 l6 8 -13 15 -13 -15 z" fill="#B85CFF"/><path d="M31 50 h14 l-3 8 h-8 z" fill="#F0C8FF"/><path d="M56 58 h9 l4 6 -8.500 10 -8.500 -10 z" fill="#7FC8FF"/><path d="M56 58 h9 l-2 6 h-5 z" fill="#E0F4FF"/><circle cx="58" cy="42" r="3" fill="#FFE7A3"/><circle cx="30" cy="74" r="2.5" fill="#FFE7A3"/>''',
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
            f.write(body if body.startswith('<svg') else svg(body.strip()))
    with open(os.path.join(OUT, 'launcher_foreground.svg'), 'w') as f:
        f.write(svg(LAUNCHER_FG.strip(), 108))
    with open(os.path.join(OUT, 'launcher_background.svg'), 'w') as f:
        f.write(svg(LAUNCHER_BG.strip(), 108))
    with open(os.path.join(OUT, 'launcher_full.svg'), 'w') as f:
        f.write(svg((LAUNCHER_BG + LAUNCHER_FG).strip(), 108))
    print('wrote', len(ICONS) + 3, 'SVGs to', os.path.normpath(OUT))


if __name__ == '__main__':
    main()
