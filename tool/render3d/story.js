// Luma's intro story: four full-screen frames rendered as 3D scenes and
// composited with a sky (render.js story). Mood = lights + emissive scale.
const M = 'kaykit_medieval/';
const { STYLE, fixedRoof } = require('./sprites.js');

function town(o = {}) {
  const parts = [
    { proc: 'groundDisc', R: 4.2, seg: 60, color: 0x2e5a55, alt: 0x3f7466, seed: 5,
      patches: [{ p: [0, 0], r: 1.5, color: 0x5f5884, k: 1 }, { p: [-2.2, 1.6], r: 0.9, color: 0x3f7a62 }], paths: [[[0, 0], [2.6, 2.6], 0.3, 0x5f5884], [[0, 0], [-3.2, 2.0], 0.26, 0x5f5884]] },
    { proc: 'moonWell', level: 2, s: 0.85 },
    { proc: 'loomWorkshop', tier: 3, p: [-2.0, 0, -0.9], r: 25, cloth: 0x8fc9ff },
    { proc: 'loomWorkshop', tier: 2, p: [0.3, 0, -2.4], r: 0, cloth: 0xffa8d2 },
    { proc: 'loomWorkshop', tier: 1, p: [2.3, 0, -0.6], r: -35, cloth: 0xa8e6a1 },
    { proc: 'dreamPost', p: [-2.6, 0, 1.6], r: 60, s: 0.85 },
    { proc: 'lampPost', p: [1.1, 0, 1.0] }, { proc: 'lampPost', p: [-1.2, 0, 0.9], kind: 'double' },
    { proc: 'flowerPatch', p: [1.9, 0.02, 2.2], R: 0.5, n: 22 }, { proc: 'flowerPatch', p: [-0.8, 0.02, 2.6], R: 0.45, n: 18, seed: 9 },
    { m: M + 'tree_single_B', p: [-3.4, 0, -2.0], s: 1.1 }, { m: M + 'trees_B_medium', p: [-1.3, 0, -3.5] }, { m: M + 'tree_single_A', p: [2.0, 0, -2.9] },
    { m: M + 'tree_single_B', p: [3.4, 0, -1.6], s: 0.9 }, { m: M + 'tree_single_A', p: [3.2, 0, 1.4] },
    { proc: 'lumaPerch', p: [1.9, 0, 0.9], s: 0.9 },
  ];
  return parts.concat(o.extra || []);
}
const base = { canvas: [1080, 1350], noCrop: true, ppu: 168, target: [0, 0.45, 0.2], ao: false, autoLights: false, shadowExtent: 5, grad: 1, palette: fixedRoof('village', 0x6c5cb8) };
const perchTop = [1.9, 1.08 * 0.9 + 0.08, 0.9];
const lights = [{ p: [1.1, 1.3, 1.0], color: 0xffb060, i: 4, d: 2.6 }, { p: [-1.2, 1.3, 0.9], color: 0xffb060, i: 4, d: 2.6 }, { p: [0, 0.6, 0], color: 0x9fd0ff, i: 3, d: 2.6 }];

const FRAMES = [
  { name: 'story_1_dim_town', mood: 'night_dim', caption: 'The looms of Dreamloom had gone quiet...',
    spec: { ...base, parts: town({ extra: [{ proc: 'luma', pose: 'sleep', p: [perchTop[0], perchTop[1] - 0.12, perchTop[2]], s: 0.7, r: 45 }] }), emissiveK: 0.12, windowGlow: 0.25, glow: false, hemi: 0.75, moon: 1.1, back: 0.8, lights: [] } },
  { name: 'story_2_luma_wakes', mood: 'night_dim', caption: '...until a little lantern-moth woke up.',
    spec: { ...base, ppu: 520, target: [perchTop[0], perchTop[1] + 0.25, perchTop[2]], parts: town({ extra: [{ proc: 'luma', pose: 'talk', t: 0.15, p: [perchTop[0], perchTop[1] - 0.3, perchTop[2]], s: 0.9, r: 45 }] }), emissiveK: 0.35, windowGlow: 0.4, hemi: 0.9, moon: 1.3, back: 1.0,
      ptLights: [{ p: [perchTop[0] + 0.3, perchTop[1] + 0.3, perchTop[2] + 0.6], color: 0xffb860, i: 3, d: 2.5 }] } },
  { name: 'story_3_looms_glow', mood: 'night', caption: 'One by one, the looms began to glow.',
    spec: { ...base, parts: town({ extra: [{ proc: 'luma', pose: 'happy', p: [1.0, 1.0, 1.9], s: 0.8, r: 45 }] }), windowGlow: 3.4, emissiveK: 1.3, lights } },
  { name: 'story_4_dawn', mood: 'dawn', caption: 'And by dawn, the whole town was dreaming again.',
    spec: { ...base, parts: town({ extra: [{ proc: 'luma', pose: 'happy', p: [0.2, 1.0, 2.2], s: 0.8, r: 45 },
      { proc: 'person', palette: 'pink', pose: 'cheer', p: [0.7, 0, 1.6], s: 0.72, r: 30 }, { proc: 'person', palette: 'mint', pose: 'cheer', p: [-0.4, 0, 1.8], s: 0.72, r: 60 },
      { proc: 'person', role: 'wellkeeper', lvl: 5, pose: 'idle', p: [0.9, 0, 0.5], s: 0.72, r: 20 }, { proc: 'person', palette: 'blue', pose: 'cheer', p: [-1.1, 0, 1.6], s: 0.72, r: 40 }] }),
      hemi: 1.7, hemiColor: 0xffd2e0, hemiGround: 0x6a4a6a, moon: 2.4, moonColor: 0xffd0a0, back: 1.8, backColor: 0xffb090, windowGlow: 1.2, emissiveK: 0.6, lights: [] } },
];
module.exports = { FRAMES };
