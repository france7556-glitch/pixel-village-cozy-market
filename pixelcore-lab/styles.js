// @ts-check
// 5 Distinct Stardew-Inspired Art Style Presets for Pixel Village: Cozy Market [2D]
// Powered by pixelcore's WebGL2 deferred 2D lighting + palette snap.
import { rampFrom, hexToLinear, keyLight, buildPalette, mixRamps, litRamp, paletteBudget } from './engine/pixelcore.js';

/**
 * @typedef {Object} StylePreset
 * @property {number} id
 * @property {string} code
 * @property {string} name
 * @property {string} badge
 * @property {string} treeKind         'oak' | 'sakura' | 'autumn' | 'night' | 'gba'
 * @property {string} fenceKind        'timber' | 'picket'
 * @property {string} roofPattern      'scales' | 'tiles' | 'boards'
 * @property {string} wallPattern      'boards' | 'courses' | 'panels'
 * @property {string} plazaKind        'cobble' | 'fountain' | 'checker'
 * @property {boolean} litWindows
 * @property {boolean} litLanterns
 * @property {boolean} fairyLights
 * @property {boolean} petals
 * @property {boolean} fireflies
 * @property {boolean} sparkles
 * @property {boolean} bridgeStone
 * @property {boolean} mailbox
 * @property {number} outline
 * @property {Record<string, number[]>} ramps
 * @property {number} lampHex
 * @property {number} lampIntensity
 * @property {number} lampRadius
 * @property {any} key
 * @property {any} envPatch
 */

/** @param {StylePreset} S */
export function buildStylePalette(S) {
  const r = S.ramps;
  const baseRamps = [
    r.grass, r.dirt, r.cobble, r.water, r.wood, r.roof, r.wall,
    r.foliage, r.foliage2, r.fence, r.soil, r.crop1, r.crop2, r.crop3,
    r.awning1, r.awning2, r.lamp, r.skin, r.cloth1, r.cloth2,
  ];
  const extras = [];
  if (S.litLanterns || S.litWindows) {
    const lc = hexToLinear(S.lampHex).map((c) => c * S.lampIntensity * 2.2);
    const fill = S.envPatch.ambient?.near ?? [0.16, 0.16, 0.2];
    const litClamp = S.envPatch.litClamp ?? 0.85;
    extras.push(...mixRamps([r.cobble.slice(1, 5), r.grass.slice(1, 5), r.wood.slice(1, 5), r.dirt.slice(1, 5)],
      [lc.map((c) => c * 0.55), lc], { fill, steps: 4, litClamp }));
  }
  const spec = { ramps: [...baseRamps, ...extras], colors: [S.outline, 0xfff8e0, 0xffffff] };
  const budget = paletteBudget(spec);
  if (budget.count > 256) {
    // Fallback without extra ramps if somehow over 256
    return buildPalette({ ramps: baseRamps, colors: [S.outline, 0xfff8e0, 0xffffff] });
  }
  return buildPalette(spec);
}

/** @type {Record<number, StylePreset>} */
export const STYLES = {
  // ── M1: Classic Stardew Valley Warm Pastoral ────────────────────────────────
  1: {
    id: 1,
    code: 'M1',
    name: 'Classic Stardew Morning',
    badge: 'M1 STARDEW MORNING | DAY 1  9:00 AM | 500G',
    treeKind: 'oak',
    fenceKind: 'timber',
    roofPattern: 'scales',
    wallPattern: 'boards',
    plazaKind: 'cobble',
    litWindows: false,
    litLanterns: false,
    fairyLights: false,
    petals: false,
    fireflies: false,
    sparkles: true,
    bridgeStone: false,
    mailbox: false,
    outline: 0x2b190f,
    lampHex: 0xffd27d,
    lampIntensity: 0.0,
    lampRadius: 48,
    key: { azimuth: 138, elevation: 44, color: hexToLinear(0xfff1d0), intensity: 1.25, face: 0.72, wrap: 0.68, caster: 24 },
    envPatch: {
      ambient: { near: [0.24, 0.25, 0.22], far: [0.30, 0.31, 0.28], form: 0.45 },
      gi: { intensity: 0.8, sky: [0.16, 0.19, 0.15], emissiveGain: 1.4 },
      litClamp: 1.05,
      emissiveGain: 0.6,
      bloom: { enabled: true, threshold: 0.96, intensity: 1.0, halo: 0, radius: 6 },
      grade: { exposure: 1.04, contrast: 1.04, saturation: 1.05, dither: 0.02 },
      lights: { dither: 0.015 },
    },
    ramps: {
      grass:    rampFrom([0x3b6326, 0x568937, 0x73ab4a, 0x93c862, 0xb5df7d], 6),
      dirt:     rampFrom([0x845c36, 0xb1834e, 0xd4a96c, 0xe8c68b, 0xf5deb0], 6),
      cobble:   rampFrom([0x5a554c, 0x7e786c, 0xa29c8e, 0xc3bdb0, 0xded9cc], 6),
      water:    rampFrom([0x1f597c, 0x337fa6, 0x4ea3cc, 0x79c4e4, 0xb4e6f7], 6),
      wood:     rampFrom([0x472815, 0x6f4022, 0x995e36, 0xbc8151, 0xd9a878], 6),
      roof:     rampFrom([0x662719, 0x983d27, 0xc35739, 0xde7a54, 0xf0a67c], 6),
      wall:     rampFrom([0x6e4a2b, 0x9c6e44, 0xc69868, 0xe1bc8f, 0xf2d9b4], 6),
      foliage:  rampFrom([0x24461d, 0x3b6c2c, 0x56913d, 0x77b452, 0x9cd16f], 6),
      foliage2: rampFrom([0x1b3b24, 0x2a5735, 0x3e7748, 0x599660, 0x7db87e], 5),
      fence:    rampFrom([0x472a16, 0x744726, 0xa26b3f, 0xc79263], 5),
      soil:     rampFrom([0x3c2214, 0x5b361f, 0x7c4e2e, 0x9b6842], 5),
      crop1:    rampFrom([0x99798e, 0xc9b0c2, 0xeedce8, 0xffffff], 4), // turnip bulb
      crop2:    rampFrom([0x9e3e12, 0xd9631d, 0xf58a2e, 0xffb85c], 4), // carrot
      crop3:    rampFrom([0x9c6d1b, 0xcfa030, 0xebc64e, 0xfae382], 4), // golden wheat
      awning1:  rampFrom([0x7a2323, 0xb53935, 0xd9584e, 0xf5e8d6], 5), // red/cream
      awning2:  rampFrom([0x1b5959, 0x2e827f, 0x4ca9a1, 0xebf5f0], 5), // teal/cream
      lamp:     rampFrom([0x2c2a30, 0x56545e, 0xffd573, 0xfff4c2], 4),
      skin:     rampFrom([0x6e402c, 0xb87e5c, 0xe3b18a, 0xf7d7b8], 4),
      cloth1:   rampFrom([0x5a251c, 0x9c402c, 0xd16545, 0xeb9671], 4),
      cloth2:   rampFrom([0x1e334a, 0x35587c, 0x5682ad, 0x8bb2d4], 4),
    },
  },

  // ── M2: Ghibli & Minish Cap Pastel Storybook ────────────────────────────────
  2: {
    id: 2,
    code: 'M2',
    name: 'Ghibli Sakura Storybook',
    badge: 'M2 SAKURA STORYBOOK | SPRING DAY 5 | 500G',
    treeKind: 'sakura',
    fenceKind: 'picket',
    roofPattern: 'tiles',
    wallPattern: 'panels',
    plazaKind: 'fountain',
    litWindows: false,
    litLanterns: false,
    fairyLights: false,
    petals: true,
    fireflies: false,
    sparkles: true,
    bridgeStone: true,
    mailbox: false,
    outline: 0x3b2c44,
    lampHex: 0xffe4a8,
    lampIntensity: 0.0,
    lampRadius: 48,
    key: { azimuth: 124, elevation: 50, color: hexToLinear(0xfff6e5), intensity: 1.22, face: 0.78, wrap: 0.74, caster: 20 },
    envPatch: {
      ambient: { near: [0.27, 0.27, 0.30], far: [0.33, 0.34, 0.38], form: 0.40 },
      gi: { intensity: 0.85, sky: [0.19, 0.22, 0.24], emissiveGain: 1.3 },
      litClamp: 1.08,
      emissiveGain: 0.55,
      bloom: { enabled: true, threshold: 0.96, intensity: 1.1, halo: 0, radius: 7 },
      grade: { exposure: 1.05, contrast: 1.01, saturation: 1.04, dither: 0.02 },
      lights: { dither: 0.015 },
    },
    ramps: {
      grass:    rampFrom([0x4c8256, 0x69a86b, 0x89c97e, 0xabdf98, 0xcff0b8], 6),
      dirt:     rampFrom([0x9e8368, 0xc7ad8e, 0xe3cfb2, 0xf2e4cc, 0xfaf2e2], 6),
      cobble:   rampFrom([0x7b7585, 0xa19bad, 0xc4bfcf, 0xdfdce6, 0xf2f0f7], 6),
      water:    rampFrom([0x247c8a, 0x3da7b3, 0x5fd0d4, 0x90e6e5, 0xc8f7f5], 6),
      wood:     rampFrom([0x5e4234, 0x8a654e, 0xb58d70, 0xd4b294, 0xebd3ba], 6),
      roof:     rampFrom([0x365b80, 0x5180ad, 0x71a4d1, 0x9bc4e6, 0xc7e0f5], 6), // sky-blue bakery roof
      wall:     rampFrom([0x968576, 0xc4b5a3, 0xe4d9c8, 0xf4ede0, 0xfdfaf2], 6), // cream plaster
      foliage:  rampFrom([0x9c4868, 0xc96b8c, 0xeb92b0, 0xf9bad0, 0xffdde8], 6), // sakura blossom!
      foliage2: rampFrom([0x3e7552, 0x59996a, 0x79bc84, 0x9fd9a2, 0xc5edc4], 5), // lush spring shrub
      fence:    rampFrom([0x8b808e, 0xbab1bd, 0xe2dce4, 0xf9f6fa], 5),           // soft cream picket
      soil:     rampFrom([0x5a3d34, 0x7d574b, 0xa17665, 0xc29988], 5),
      crop1:    rampFrom([0xa82848, 0xdb4465, 0xf56d89, 0xffa6b8], 4), // strawberry
      crop2:    rampFrom([0x664499, 0x8d67c4, 0xb38fe6, 0xd8c2fa], 4), // lavender
      crop3:    rampFrom([0x99798e, 0xc9b0c2, 0xeddde8, 0xffffff], 4), // pastel turnip
      awning1:  rampFrom([0x458f7c, 0x6ec2aa, 0x9be0ca, 0xf7f5eb], 5), // mint/cream
      awning2:  rampFrom([0xb85e54, 0xe08575, 0xf7ae99, 0xfff2e8], 5), // peach/cream
      lamp:     rampFrom([0x494458, 0x7b758c, 0xffe49c, 0xfff7d6], 4),
      skin:     rampFrom([0x7c4f40, 0xc28f78, 0xebc0a8, 0xfce0ce], 4),
      cloth1:   rampFrom([0x4a6b99, 0x7099cc, 0x9cc0eb, 0xcce0fa], 4),
      cloth2:   rampFrom([0x9c4b68, 0xcc7290, 0xeb9db7, 0xfcc8da], 4),
    },
  },

  // ── M3: Golden Hour Autumn & Cozy Lanterns ──────────────────────────────────
  3: {
    id: 3,
    code: 'M3',
    name: 'Golden Hour Lanterns',
    badge: 'M3 GOLDEN LANTERNS | AUTUMN 5:30 PM | 500G',
    treeKind: 'autumn',
    fenceKind: 'timber',
    roofPattern: 'scales',
    wallPattern: 'boards',
    plazaKind: 'fountain',
    litWindows: true,
    litLanterns: true,
    fairyLights: true,
    petals: false,
    fireflies: true,
    sparkles: false,
    bridgeStone: true,
    mailbox: false,
    outline: 0x2a1820,
    lampHex: 0xffbe66,
    lampIntensity: 1.45,
    lampRadius: 68,
    key: { azimuth: 156, elevation: 24, color: hexToLinear(0xffbe75), intensity: 1.15, face: 0.62, wrap: 0.65, caster: 30 },
    envPatch: {
      ambient: { near: [0.16, 0.13, 0.19], far: [0.21, 0.17, 0.24], form: 0.45 },
      gi: { intensity: 0.95, sky: [0.11, 0.08, 0.13], emissiveGain: 2.2 },
      litClamp: 0.88,
      emissiveGain: 0.85,
      bloom: { enabled: true, threshold: 0.85, intensity: 1.6, halo: 0.04, radius: 9, land: 0.85 },
      grade: { exposure: 1.05, contrast: 1.06, saturation: 1.06, dither: 0.02 },
      lights: { k: 2.8, dither: 0.015, shadow: 10 },
    },
    ramps: {
      grass:    rampFrom([0x5c4224, 0x85602d, 0xad803c, 0xcfa355, 0xe8c476], 6), // autumn ochre grass
      dirt:     rampFrom([0x593a24, 0x825735, 0xa8764c, 0xc9996d, 0xe3bc94], 6),
      cobble:   rampFrom([0x463d48, 0x675c69, 0x8a7e8a, 0xaba0ab, 0xcac2cb], 6), // plum-warm stone
      water:    rampFrom([0x2e3c5c, 0x485c82, 0x6f7ea3, 0xa89b9e, 0xe6c39a], 6), // sunset reflection
      wood:     rampFrom([0x3c2116, 0x613621, 0x8a4f30, 0xb0704a, 0xd1966d], 6),
      roof:     rampFrom([0x4e2618, 0x7a3d24, 0xa35632, 0xc77448, 0xe39b6b], 6),
      wall:     rampFrom([0x5e3e27, 0x8a5e3c, 0xb58357, 0xd6a97a, 0xedcba0], 6),
      foliage:  rampFrom([0x6b2816, 0xa3431e, 0xd46726, 0xef9537, 0xfcc75b], 6), // autumn amber maple
      foliage2: rampFrom([0x4a4d1e, 0x6e7329, 0x949939, 0xb8bc52, 0xd9dc75], 5), // olive-gold tree
      fence:    rampFrom([0x3e2416, 0x663e24, 0x8f5d38, 0xb58257], 5),
      soil:     rampFrom([0x331d14, 0x523121, 0x734832, 0x946448], 5),
      crop1:    rampFrom([0x8c300f, 0xc94e16, 0xf27622, 0xffaa44], 4), // pumpkin!
      crop2:    rampFrom([0x8a6d7e, 0xbaa0b0, 0xe3cfd9, 0xfff5f8], 4), // turnip
      crop3:    rampFrom([0x8c5f18, 0xc48e29, 0xe8ba46, 0xfae07d], 4), // harvest wheat
      awning1:  rampFrom([0x6e1f23, 0xa63335, 0xcc4e49, 0xf0dec8], 5), // autumn red/cream
      awning2:  rampFrom([0x5c3e18, 0x946624, 0xc99238, 0xf5e6c4], 5), // harvest gold/cream
      lamp:     rampFrom([0x241e28, 0x4b4252, 0xffc65c, 0xfff4bd], 4),
      skin:     rampFrom([0x693b2a, 0xad7252, 0xdba37b, 0xf5cca8], 4),
      cloth1:   rampFrom([0x6b1f22, 0xa83635, 0xd65c51, 0xf29580], 4),
      cloth2:   rampFrom([0x23424a, 0x396870, 0x579299, 0x8cc2c4], 4),
    },
  },

  // ── M4: Starlight Night Market (Deferred 2D Night Lighting Showcase) ────────
  4: {
    id: 4,
    code: 'M4',
    name: 'Starlight Night Market',
    badge: 'M4 NIGHT MARKET | 9:45 PM LANTERN FEST | 500G',
    treeKind: 'night',
    fenceKind: 'timber',
    roofPattern: 'tiles',
    wallPattern: 'courses',
    plazaKind: 'fountain',
    litWindows: true,
    litLanterns: true,
    fairyLights: true,
    petals: false,
    fireflies: true,
    sparkles: false,
    bridgeStone: true,
    mailbox: false,
    outline: 0x0e1022,
    lampHex: 0xffc46b,
    lampIntensity: 1.75,
    lampRadius: 76,
    key: { azimuth: 55, elevation: 32, color: hexToLinear(0x88a8ff), intensity: 0.72, face: 0.65, wrap: 0.70, caster: 24 },
    envPatch: {
      ambient: { near: [0.09, 0.11, 0.20], far: [0.12, 0.15, 0.25], form: 0.48 },
      gi: { intensity: 1.05, sky: [0.06, 0.08, 0.15], emissiveGain: 2.6 },
      litClamp: 0.85,
      emissiveGain: 0.95,
      bloom: { enabled: true, threshold: 0.80, intensity: 1.9, halo: 0.05, radius: 10, land: 0.88 },
      grade: { exposure: 1.06, contrast: 1.06, saturation: 1.08, dither: 0.02 },
      lights: { k: 3.1, dither: 0.015, shadow: 10 },
    },
    ramps: {
      grass:    rampFrom([0x1c383a, 0x2c5754, 0x427a71, 0x629e8e, 0x8cc4ad], 6),
      dirt:     rampFrom([0x3d3544, 0x5d5266, 0x82758a, 0xa89bb0, 0xcbc2d4], 6),
      cobble:   rampFrom([0x2d324a, 0x485070, 0x697499, 0x8f9cc2, 0xb8c5e3], 6),
      water:    rampFrom([0x122247, 0x1e3c73, 0x3360a3, 0x5c90cf, 0x99c6f2], 6),
      wood:     rampFrom([0x33222b, 0x573b44, 0x805a61, 0xa87e82, 0xcea9a8], 6),
      roof:     rampFrom([0x243154, 0x3b5080, 0x5975ad, 0x7fa0d6, 0xadc8f2], 6),
      wall:     rampFrom([0x4d4a5e, 0x75728a, 0xa09db5, 0xc7c5d9, 0xe8e7f2], 6),
      foliage:  rampFrom([0x152f38, 0x224d57, 0x347078, 0x4f9699, 0x78bfc0], 6),
      foliage2: rampFrom([0x24264d, 0x3c4178, 0x5a63a3, 0x808bc9, 0xadb8eb], 5),
      fence:    rampFrom([0x332533, 0x594254, 0x826578, 0xad8fa1], 5),
      soil:     rampFrom([0x241a29, 0x3d2e42, 0x5c4761, 0x7d6582], 5),
      crop1:    rampFrom([0x8c3a22, 0xcc5e33, 0xf28c4b, 0xffc078], 4), // glowing pumpkin
      crop2:    rampFrom([0x44858c, 0x6bb8bd, 0x9de6e6, 0xd4ffff], 4), // moonberry
      crop3:    rampFrom([0x8f7636, 0xc7a952, 0xedd477, 0xfff0a8], 4), // starlight wheat
      awning1:  rampFrom([0x661f38, 0xa33657, 0xd65a7b, 0xf5e0e6], 5), // berry festival stall
      awning2:  rampFrom([0x234c6b, 0x3a769e, 0x5ba3cc, 0xe3f2fa], 5), // night-sky stall
      lamp:     rampFrom([0x1e2133, 0x454a66, 0xffcc66, 0xfff8cc], 4),
      skin:     rampFrom([0x63403d, 0xa6746c, 0xd4a498, 0xf2cfc4], 4),
      cloth1:   rampFrom([0x6e243c, 0xad3e5c, 0xdb6782, 0xf7a1b3], 4),
      cloth2:   rampFrom([0x244a5c, 0x3b768c, 0x5ca4ba, 0x8fd1e0], 4),
    },
  },

  // ── M5: Kairosoft × GBA Harvest Moon Bright Toy-Box Daylight ────────────────
  5: {
    id: 5,
    code: 'M5',
    name: 'Kairosoft x GBA Toy-Box',
    badge: 'M5 KAIROSOFT TOY-BOX | 10Y 9M | 838,278G',
    treeKind: 'gba',
    fenceKind: 'picket',
    roofPattern: 'tiles',
    wallPattern: 'boards',
    plazaKind: 'checker',
    litWindows: false,
    litLanterns: false,
    fairyLights: false,
    petals: false,
    fireflies: false,
    sparkles: true,
    bridgeStone: false,
    mailbox: true,
    outline: 0x26170a,
    lampHex: 0xffe484,
    lampIntensity: 0.0,
    lampRadius: 48,
    key: { azimuth: 112, elevation: 60, color: hexToLinear(0xfffbe8), intensity: 1.32, face: 0.80, wrap: 0.65, caster: 18 },
    envPatch: {
      ambient: { near: [0.27, 0.28, 0.24], far: [0.33, 0.34, 0.30], form: 0.38 },
      gi: { intensity: 0.78, sky: [0.18, 0.21, 0.18], emissiveGain: 1.2 },
      litClamp: 1.10,
      emissiveGain: 0.65,
      bloom: { enabled: true, threshold: 0.98, intensity: 0.9, halo: 0, radius: 5 },
      grade: { exposure: 1.05, contrast: 1.05, saturation: 1.10, dither: 0.015 },
      lights: { dither: 0.01 },
    },
    ramps: {
      grass:    rampFrom([0x408a24, 0x5cb330, 0x7cd642, 0xa0eb5e, 0xc8fa84], 6), // sunny lime meadow
      dirt:     rampFrom([0xa67e46, 0xcfa463, 0xedc682, 0xf7dc9e, 0xfef0c4], 6), // bright sandy path
      cobble:   rampFrom([0x7a766d, 0xa39f95, 0xc9c5ba, 0xe3e0d8, 0xf7f5f0], 6), // bright neat plaza
      water:    rampFrom([0x1c75b8, 0x3399de, 0x52bcf5, 0x87d8ff, 0xc4eeff], 6), // bright GBA sky stream
      wood:     rampFrom([0x5c3416, 0x8c5222, 0xba7534, 0xd99c57, 0xf2c685], 6),
      roof:     rampFrom([0x821e18, 0xbd2f26, 0xe34b3d, 0xf57864, 0xffae99], 6), // vivid red barn roof
      wall:     rampFrom([0x998870, 0xc7b9a1, 0xe8decb, 0xf7f2e6, 0xffffff], 6), // crisp cream walls
      foliage:  rampFrom([0x266e22, 0x3d992e, 0x5cc23e, 0x84e05a, 0xb2f582], 6), // fluffy GBA lollipop trees
      foliage2: rampFrom([0x9c4e14, 0xd4741c, 0xf29a2e, 0xffc24d, 0xffe485], 5), // warm orange accent bush
      fence:    rampFrom([0x9c988e, 0xc9c6be, 0xebe9e4, 0xffffff], 5),           // crisp white Kairosoft fence!
      soil:     rampFrom([0x4a2c16, 0x704523, 0x966134, 0xb8814d], 5),
      crop1:    rampFrom([0x2d7830, 0x4ca848, 0x74d164, 0xa6ed8e], 4), // plump green cabbage
      crop2:    rampFrom([0xb84612, 0xeb6b1c, 0xff932e, 0xffc25c], 4), // vivid orange carrot
      crop3:    rampFrom([0xb88014, 0xe8b224, 0xffd740, 0xfff080], 4), // shiny golden wheat
      awning1:  rampFrom([0x961e1c, 0xd6332d, 0xf25549, 0xffffff], 5), // red/white Kairosoft stall
      awning2:  rampFrom([0x1c5999, 0x2f82cf, 0x52adf2, 0xffffff], 5), // blue/white stall
      lamp:     rampFrom([0x3b3840, 0x6e6a75, 0xffe169, 0xffffc4], 4),
      skin:     rampFrom([0x7a4730, 0xc48660, 0xedb78e, 0xffdfc2], 4),
      cloth1:   rampFrom([0x1c4a9c, 0x2f70cf, 0x529bf2, 0x8cc6ff], 4), // blue ribbon / tunic
      cloth2:   rampFrom([0x9c2424, 0xd63b36, 0xf26357, 0xff9e91], 4),
    },
  },
};
