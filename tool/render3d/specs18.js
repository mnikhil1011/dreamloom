// 1.8 sprite set: what the keepers carry (goods.js).
const SPRITES = ['moon', 'dream', 'letter', 'light', 'jar', 'star', 'essence'].map((k) => ({
  name: `goods_${k}`, dir: 'props', group: 'prop', parts: [{ proc: 'goods', k }], target: [0, 0.4, 0], canvas: [600, 600], ppu: 160, shadowCatcher: false }));
module.exports = { SPRITES };
