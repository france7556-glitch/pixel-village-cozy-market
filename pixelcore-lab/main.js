// @ts-check
// Pixel Village: Cozy Market [2D] — 5 Stardew-Inspired Art Style Mockups (?style=1..5)
// Built on pixelcore's WebGL2 deferred 2D lighting engine.
import {
  createApp, setFrame, withUrlEnv, mergeEnv, bakeScene, Z,
  registerPalette, hexToLinear, keyLight,
  createUiTheme, uiText, actorBoxFrom, actorBoxes,
} from './engine/pixelcore.js';
import { STYLES, buildStylePalette } from './styles.js';
import { paintVillageWorld, makeStardewVillager } from './village-painter.js';

const FRAME = { width: 480, height: 270 };
const W = FRAME.width, H = FRAME.height;
setFrame(W, H);

const params = new URLSearchParams(globalThis.location?.search ?? '');
const styleId = Math.min(5, Math.max(1, Number(params.get('style') || 1) | 0));
const S = STYLES[styleId];

// Register deliberate pixel-art palette (including warm lamp pools over ground/cobble)
const PAL_NAME = `stardew_m${S.id}`;
registerPalette(PAL_NAME, buildStylePalette(S));

// Build LightEnv from pixelcore's keyLight + style-specific atmosphere
const ENV = withUrlEnv(mergeEnv(
  keyLight(S.key),
  {
    palette: PAL_NAME,
    sky: { top: [0.05, 0.06, 0.1], bottom: [0.08, 0.1, 0.14], gain: 1 },
    ...S.envPatch,
  },
));

// Practical Point Lights (Lanterns, Lit Windows, Fairy Lights) for M3 Golden Hour & M4 Night Market!
/** @type {Array<{ name: string, x: number, y: number, radius: number, intensity: number, color: number[], kind: 'point', soft?: boolean }>} */
const LIGHTS = [];
if (S.litLanterns) {
  const lc = hexToLinear(S.lampHex);
  const lanternCoords = [[244, 82], [356, 82], [244, 146], [356, 146]];
  lanternCoords.forEach(([x, y], i) => {
    LIGHTS.push({ name: `lantern${i + 1}`, x, y, radius: S.lampRadius, intensity: S.lampIntensity, color: lc, kind: 'point' });
  });
}
if (S.litWindows) {
  const wc = hexToLinear(S.lampHex);
  LIGHTS.push({ name: 'winL', x: 66, y: 78, radius: 52, intensity: 0.72, color: wc, kind: 'point', soft: true });
  LIGHTS.push({ name: 'winR', x: 112, y: 78, radius: 52, intensity: 0.72, color: wc, kind: 'point', soft: true });
}
if (S.fairyLights) {
  const fc = hexToLinear(0xffe08a);
  LIGHTS.push({ name: 'stallL', x: 264, y: 66, radius: 56, intensity: 0.95, color: fc, kind: 'point', soft: true });
  LIGHTS.push({ name: 'stallR', x: 336, y: 66, radius: 56, intensity: 0.95, color: fc, kind: 'point', soft: true });
}

// 3 Adorable Chibi Stardew Villagers walking around the plaza & market
const KEY_VEC = /** @type {[number, number]} */ ([-0.5, -0.85]);
const villagers = [
  { rig: makeStardewVillager(S, { H: 24, altCloth: false, strawHat: true, key: KEY_VEC }), x: 222, y: 146, yaw: 0.35, legs: 'walk', stride: 0.25, name: 'farmer' },
  { rig: makeStardewVillager(S, { H: 23, altCloth: true, strawHat: false, key: KEY_VEC }), x: 268, y: 108, yaw: -0.4, legs: 'stand', stride: 0, name: 'merchant' },
  { rig: makeStardewVillager(S, { H: 22, altCloth: false, strawHat: false, key: KEY_VEC }), x: 344, y: 142, yaw: -0.8, legs: 'walk', stride: 0.65, name: 'visitor' },
];

const uiTheme = createUiTheme({ text: 0xfff8e6, ink: S.outline });
const FLOOR_BAND = [Z.SURFACE - 0.04, Z.SURFACE + 0.04];

/** @param {any} app */
const scene = (app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({
      seed: 100 + S.id,
      view: [W, H],
      size: [W, H],
      layers: [{ name: 'world', z: Z.SURFACE, parallax: 1 }],
      stages: [{
        name: `stardew_m${S.id}`,
        paint(ctx) {
          paintVillageWorld(ctx.layers.world, W, H, S);
        },
      }],
    });
    app.renderer.setEnvironment(ENV);
    app.renderer.preloadPalette(PAL_NAME);
    app.setLayers(baked);
  },
  /** @param {any} r */
  render(r) {
    for (const l of LIGHTS) r.addLight(l);
    r.fx.style({ on: FLOOR_BAND });
    for (const v of villagers) {
      v.rig.pose.yaw = v.yaw;
      v.rig.pose.legs = v.legs;
      v.rig.pose.stride = v.stride;
      v.rig.build();
      v.rig.draw(r, v.x, v.y);
      actorBoxFrom(v.name, v.rig.fig, v.x, v.y, r.time);
    }
    r.fx.style({ on: null });
  },
  /** @param {any} ui */
  drawUi(ui) {
    // Crisp Kairosoft-style top-left wooden pixel badge
    ui.rect(6, 6, 256, 16, S.outline);
    ui.rect(7, 7, 254, 14, S.ramps.wood[1]);
    ui.rect(8, 8, 252, 12, S.ramps.wood[2]);
    ui.rect(8, 8, 252, 1, S.ramps.wood[4]);
    uiText(ui, S.badge, 13, 11, uiTheme);
  },
  time() {},
  inspect: () => ({ style: S.id, name: S.name, lights: LIGHTS.length, villagers: villagers.length }),
  boxes: () => actorBoxes(),
});

const app = await createApp({
  canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')),
  width: W,
  height: H,
  seed: 100 + S.id,
  scenes: { main: scene },
  initial: 'main',
});
const px = /** @type {any} */ (globalThis).__px;
if (px) px.lights = () => LIGHTS;
app.start();
