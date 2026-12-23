// 1.6 sprite set: the islands (islands.js). Kept in its own list so
// `render.js sprites` can render it alone: node render.js sprites @16
const s = (name, proc, o = {}, spec = {}) => ({ name, dir: 'islands', group: 'islands', parts: [{ proc, ...o }], target: [0, 0.8, 0], canvas: [900, 1000], shadowCatcher: false, ...spec });
const SPRITES = [
  s('cove_wreck', 'cove', {}, { ppu: 200, canvas: [1000, 900] }), s('cove_pier', 'cove', { pier: true }, { ppu: 200, target: [0, 1.0, 0], canvas: [1000, 1100] }),
  s('dream_boat', 'dreamBoat', { r: 20 }, { target: [0, 1.2, 0], canvas: [900, 1200] }),
  s('dream_boat_wreck', 'dreamBoat', { r: 20, wreck: true }),
  s('drift_station', 'driftStation', {}, { target: [0, 1.5, 0], canvas: [1200, 1500] }),
  s('nautilus_bell_1', 'nautilusBell', { level: 1 }), s('nautilus_bell_2', 'nautilusBell', { level: 2 }), s('nautilus_bell_3', 'nautilusBell', { level: 3 }),
  s('mossback', 'mossback', { r: 45 }), s('mossback_nod', 'mossback', { r: 45, nod: true }),
  s('bottle_note', 'bottleNote', { r: 30 }, { canvas: [600, 600], target: [0, 0.3, 0] }),
  s('flying_fish', 'flyingFish', { r: 30 }, { canvas: [600, 600], target: [0, 0.3, 0] }),
  s('map_town', 'islandTown', {}, { ppu: 100 }), s('map_sleepsea', 'islandSleepsea', {}, { ppu: 100 }),
  s('map_stargarden', 'islandStargarden', {}, { ppu: 100 }), s('map_dunes', 'islandDunes', {}, { ppu: 100 }),
];
module.exports = { SPRITES };
