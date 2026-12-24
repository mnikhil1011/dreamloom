// 1.8 sprite set: what the keepers carry (goods.js).
const SPRITES = ['moon', 'dream', 'letter', 'light', 'jar', 'star', 'essence'].map((k) => ({
  name: `goods_${k}`, dir: 'props', group: 'prop', parts: [{ proc: 'goods', k }], target: [0, 0.4, 0], canvas: [600, 600], ppu: 160, shadowCatcher: false }));
const V = (name, part, target, canvas) => SPRITES.push({ name, dir: 'venues', group: 'district', parts: [part], target, canvas });
for (let t = 1; t <= 3; t++) for (const [n, show] of [['closed', -1], ['show0', 0], ['show1', 1], ['show2', 2]]) V(`theater_${t}_${n}`, { proc: 'theater', tier: t, show }, [0, 1.0 + t * 0.1, 0], [900, 860]);
V('venue_plot', { proc: 'venuePlot' }, [0, 0.5, 0], [720, 560]);
['puppet', 'nightmare', 'opera'].forEach((n, k) => SPRITES.push({ name: `show_${n}`, dir: 'props', group: 'prop', parts: [{ proc: 'showIcon', k }], target: [0, 0.5, 0], canvas: [600, 600], ppu: 160, shadowCatcher: false }));
module.exports = { SPRITES };
