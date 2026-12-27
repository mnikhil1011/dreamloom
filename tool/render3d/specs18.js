// 1.8 sprite set: what the keepers carry (goods.js).
const SPRITES = ['moon', 'dream', 'letter', 'light', 'jar', 'star', 'essence'].map((k) => ({
  name: `goods_${k}`, dir: 'props', group: 'prop', parts: [{ proc: 'goods', k }], target: [0, 0.4, 0], canvas: [600, 600], ppu: 160, shadowCatcher: false }));
const V = (name, part, target, canvas) => SPRITES.push({ name, dir: 'venues', group: 'district', parts: [part], target, canvas });
for (let t = 1; t <= 3; t++) for (const [n, show] of [['closed', -1], ['show0', 0], ['show1', 1], ['show2', 2]]) V(`theater_${t}_${n}`, { proc: 'theater', tier: t, show }, [0, 1.0 + t * 0.1, 0], [900, 860]);
V('venue_plot', { proc: 'venuePlot' }, [0, 0.5, 0], [720, 560]);
['puppet', 'nightmare', 'opera'].forEach((n, k) => SPRITES.push({ name: `show_${n}`, dir: 'props', group: 'prop', parts: [{ proc: 'showIcon', k }], target: [0, 0.5, 0], canvas: [600, 600], ppu: 160, shadowCatcher: false }));
// Dream Street, round B: three looks each, waiting and ready (or playing).
for (let t = 1; t <= 3; t++) V(`clock_${t}_on`, { proc: 'clock', tier: t }, [0, 1.35 + t * 0.28, 0], [860, 1100]);
for (const b of ['fountain', 'bandstand', 'bakery']) for (let t = 1; t <= 3; t++) for (const [n, on] of [['idle', 0], ['on', 1]]) if (on || b !== 'bandstand') V(`${b}_${t}_${n}`, { proc: b, tier: t, on }, [0, 1.05 + t * 0.12, 0], [960, 960]);
V('street_plot', { proc: 'streetPlot' }, [0, 0.5, 0], [720, 560]);
['bun', 'wish', 'lullaby', 'clock', 'frog'].forEach((k) => SPRITES.push({ name: `street_${k}`, dir: 'props', group: 'prop', parts: [{ proc: 'streetIcon', k }], target: [0, 0.42, 0], canvas: [600, 600], ppu: 160, shadowCatcher: false }));
for (const k of ['drop', 'gold']) for (const f of [0, 1]) SPRITES.push({ name: `${k}_star_${f}`, dir: 'props', group: 'prop', parts: [{ proc: 'streetIcon', k, f }], target: [0, 0.42, 0], canvas: [600, 600], ppu: 160, shadowCatcher: false });
// Dream Street, round C (street2.js).
for (let t = 1; t <= 3; t++) {
  for (const b of ['menagerie', 'inn', 'pier', 'mender']) for (const [n, on] of [['idle', 0], ['on', 1]]) V(`${b}_${t}_${n}`, { proc: b, tier: t, on }, [0, 1.05 + t * 0.14, 0], [1040, 1000]);
  for (const b of ['teahouse', 'museum']) V(`${b}_${t}_on`, { proc: b, tier: t }, [0, 1.05 + t * 0.16, 0], [1040, 1040]);
  for (const [n, show] of [['closed', -1], ['show0', 0], ['show1', 1], ['show2', 2]]) V(`fairground_${t}_${n}`, { proc: 'fairground', tier: t, show }, [0, 1.2 + t * 0.12, 0], [1120, 1100]);
}
['tea', 'giggle', 'gift', 'shard', 'keepsake', 'carousel', 'wheel', 'coaster'].forEach((k) => SPRITES.push({ name: `street_${k}`, dir: 'props', group: 'prop', parts: [{ proc: 'streetIcon2', k }], target: [0, 0.42, 0], canvas: [600, 600], ppu: 160, shadowCatcher: false }));
module.exports = { SPRITES };
