// @ts-check
// Pixel Village: Cozy Market [2D] — First Pixelcore Asset Pack Showcase (640x360)
// Demonstrates Roblox-ready Sprite Assets generated on pixelcore's WebGL2 deferred engine:
//   Top Row:    Chibi Farmer Character Turnaround (Front, 3/4, Side, Back) + 4-Frame Walk Cycle
//   Bottom Row: Isolated Modular World Props (Cottage, Market Stall, Oak Tree, Street Lantern, Crops & Terrain Tiles)
import {
  createApp, setFrame, withUrlEnv, bakeScene, Z, rampFrom, buildPalette, registerPalette,
  turnaroundView, sheetEnv, actorBoxFrom, actorBoxes,
  createUiTheme, uiText, shapeRect, formFlat, patternOf, paintSurface, bakeOcclusion,
} from './engine/pixelcore.js';
import { STYLES } from './styles.js';
import {
  paintCottage, paintMarketStall, paintTree, paintLantern, paintCrop,
  paintSparkle, outlineRect, makeStardewVillager,
} from './village-painter.js';

const FRAME = { width: 640, height: 360 };
const W = FRAME.width, H = FRAME.height;
setFrame(W, H);

const S = STYLES[1]; // Classic Stardew Morning palette for our first Roblox Asset Pack sample!
const KEY = /** @type {[number, number]} */ ([-0.52, -0.85]);

const PAPER = rampFrom([0x2d2620, 0x5c5145, 0x8f8272, 0xc4b7a3, 0xe8dfd0, 0xf7f1e6], 8);
const r = S.ramps;
registerPalette('assetsheet', buildPalette({
  ramps: [
    PAPER, r.grass, r.dirt, r.cobble, r.water, r.wood, r.roof, r.wall,
    r.foliage, r.foliage2, r.fence, r.soil, r.crop1, r.crop2, r.crop3,
    r.awning1, r.awning2, r.lamp, r.skin, r.cloth1, r.cloth2,
  ],
  colors: [S.outline, 0xfff8e0, 0xffffff],
}));
const ENV = withUrlEnv({
  palette: 'assetsheet',
  ...sheetEnv({ key: KEY }),
  sun: { ...sheetEnv({ key: KEY }).sun, shadowLength: 10, maxDist: 10, cast: { casterDist: 8, casterThrow: 0.4, floor: 0.65 } },
});

// Top Row: 8 Chibi Farmer cells (4 turnaround views + 4 walk frames)
const FIG_H = 56;
const RIGS = Array.from({ length: 8 }, () => makeStardewVillager(S, { H: FIG_H, altCloth: false, strawHat: true, key: KEY }));
const V = { yaw: 0, label: '' };
const TOP_LABELS = [];
for (let i = 0; i < 8; i++) {
  const lbl = i < 4 ? turnaroundView(i, 4, V).label.toUpperCase() : `WALK ${i - 3}`;
  TOP_LABELS.push({
    x: 44 + i * 76,
    y: 120,
    label: lbl,
    name: `farmer:${lbl.toLowerCase().replace(/[^a-z0-9]+/g, '-')}`,
  });
}

const themeDark = createUiTheme({ text: S.outline, ink: PAPER[7] });
const themeLight = createUiTheme({ text: 0xfff8e6, ink: S.outline });
const FLOOR_BAND = [Z.SURFACE - 0.02, Z.SURFACE + 0.04];

/** @param {any} pb @param {number} x @param {number} y @param {number} w @param {number} h */
function drawCard(pb, x, y, w, h) {
  pb.brush({ z: Z.WALL, occ: 0, emis: 0 });
  pb.rect(x, y, w, h, PAPER[6]);
  outlineRect(pb, x, y, w, h, PAPER[2], Z.WALL - 0.002);
  // Subtle floor strip at bottom of card
  pb.brush({ z: Z.SURFACE, occ: 0, emis: 0 });
  pb.rect(x + 1, y + h - 22, w - 2, 21, PAPER[5]);
}

/** @param {any} app */
const scene = (app) => ({
  camera: { x: 0, y: 0 },
  enter() {
    const baked = bakeScene({
      seed: 42,
      view: [W, H],
      size: [W, H],
      layers: [{ name: 'sheet', z: Z.SURFACE, parallax: 1 }],
      stages: [{
        name: 'asset_pack_v1',
        paint(ctx) {
          const pb = ctx.layers.sheet;
          // Warm parchment inspection sheet background
          pb.brush({ z: Z.WALL + 0.02, occ: 0, emis: 0 });
          pb.rect(0, 0, W, H, PAPER[4]);

          // Header banner bar
          pb.brush({ z: Z.WALL - 0.01, occ: 0, emis: 0 });
          pb.rect(0, 0, W, 24, r.wood[1]);
          pb.rect(0, 23, W, 2, S.outline);

          // Top row backdrop card (8 Chibi Farmer cells)
          pb.brush({ z: Z.WALL, occ: 0, emis: 0 });
          pb.rect(10, 32, W - 20, 108, PAPER[6]);
          outlineRect(pb, 10, 32, W - 20, 108, PAPER[2], Z.WALL - 0.002);
          // Floor strip for character contact shadows
          pb.brush({ z: Z.SURFACE, occ: 0, emis: 0 });
          pb.rect(11, 114, W - 22, 25, PAPER[5]);
          for (let i = 1; i < 8; i++) {
            pb.brush({ z: Z.WALL - 0.001, occ: 0, emis: 0 });
            pb.rect(8 + i * 76, 36, 1, 100, PAPER[3]);
          }

          // Bottom row: 5 Modular Prop & Tile Inspection Cards!
          // Card 1: Stardew Cottage (128x194)
          drawCard(pb, 10, 152, 134, 198);
          paintCottage(pb, 33, 214, S, { z: Z.SURFACE - 0.08 });

          // Card 2: Market Stalls (130x198)
          drawCard(pb, 152, 152, 130, 198);
          paintMarketStall(pb, 191, 184, S, { alt: false, z: Z.SURFACE - 0.06 });
          paintMarketStall(pb, 191, 260, S, { alt: true, z: Z.SURFACE - 0.06 });

          // Card 3: Trees & Lanterns (120x198)
          drawCard(pb, 290, 152, 120, 198);
          paintTree(pb, 330, 246, S, { seed: 501, alt: false, scale: 0.95, z: Z.SURFACE - 0.09 });
          paintTree(pb, 376, 266, STYLES[2], { seed: 502, alt: false, scale: 0.78, z: Z.SURFACE - 0.09 });
          paintLantern(pb, 322, 324, { ...S, litLanterns: false }, Z.SURFACE - 0.07);
          paintLantern(pb, 368, 324, { ...S, litLanterns: true }, Z.SURFACE - 0.07);

          // Card 4: Crops & Sparkles (108x198)
          drawCard(pb, 418, 152, 108, 198);
          // Mini tilled beds for each crop
          const cropDefs = [
            { x: 446, y: 204, kind: 1, style: S },
            { x: 496, y: 204, kind: 2, style: S },
            { x: 446, y: 256, kind: 3, style: S },
            { x: 496, y: 256, kind: 1, style: STYLES[3] }, // Autumn Pumpkin
            { x: 446, y: 306, kind: 1, style: STYLES[2] }, // Strawberry
            { x: 496, y: 306, kind: 1, style: STYLES[5] }, // Cabbage
          ];
          for (const c of cropDefs) {
            pb.brush({ z: Z.SURFACE - 0.005, occ: 0, emis: 0 });
            pb.rect(c.x - 12, c.y - 8, 24, 18, r.soil[2]);
            outlineRect(pb, c.x - 13, c.y - 9, 26, 20, S.outline, Z.SURFACE - 0.006);
            paintCrop(pb, c.x, c.y, c.kind, c.style, Z.SURFACE - 0.03);
            paintSparkle(pb, c.x + 8, c.y - 8, Z.SURFACE - 0.04);
          }

          // Card 5: 16x16 / 32x32 Terrain Tile Swatches (96x198)
          drawCard(pb, 534, 152, 96, 198);
          const tiles = [
            { x: 544, y: 184, ramp: r.grass, pat: null, cell: [10, 8] },
            { x: 586, y: 184, ramp: r.dirt, pat: null, cell: [10, 8] },
            { x: 544, y: 228, ramp: r.cobble, pat: 'courses', cell: [9, 6] },
            { x: 586, y: 228, ramp: r.water, pat: 'streaks', cell: [14, 3] },
            { x: 544, y: 272, ramp: r.roof, pat: 'scales', cell: [8, 6] },
            { x: 586, y: 272, ramp: r.wood, pat: 'boards', cell: [12, 5] },
          ];
          for (let ti = 0; ti < tiles.length; ti++) {
            const t = tiles[ti];
            paintSurface(pb, shapeRect(t.x, t.y, 34, 34), formFlat({ origin: [t.x, t.y] }), {
              ramp: t.ramp, body: 2, pattern: t.pat ? patternOf(t.pat, { cell: t.cell, seed: 600 + ti }) : null, occ: 0, wear: 0.16, seed: 600 + ti,
            }, { z: Z.SURFACE - 0.02 });
            outlineRect(pb, t.x - 1, t.y - 1, 36, 36, S.outline, Z.SURFACE - 0.022);
          }
          // Cute grass blades + wildflower on the Grass swatch
          pb.brush({ z: Z.SURFACE - 0.024, occ: 0, emis: 0 });
          pb.rect(551, 193, 1, 3, r.grass[1]); pb.rect(553, 192, 1, 4, r.grass[3]);
          pb.rect(565, 206, 2, 2, r.crop3[3]); pb.rect(565, 208, 2, 1, r.foliage[2]);
          pb.rect(556, 202, 2, 2, r.crop1[3]); pb.rect(556, 204, 2, 1, r.foliage[2]);

          bakeOcclusion(pb, { reach: 2, gap: 4, contact: 0.75, crevice: 0.5, levels: 2 });
        },
      }],
    });
    app.renderer.setEnvironment(ENV);
    app.renderer.preloadPalette('assetsheet');
    app.setLayers(baked);
  },
  /** @param {any} r */
  render(r) {
    r.fx.style({ on: FLOOR_BAND });
    for (let i = 0; i < 8; i++) {
      const R = RIGS[i], p = R.pose, cell = TOP_LABELS[i];
      if (i < 4) {
        p.yaw = turnaroundView(i, 4, V).yaw;
        p.legs = 'stand';
        p.stride = 0;
      } else {
        p.yaw = NaN;
        p.turn = 1;
        p.legs = 'walk';
        p.stride = (i - 4) / 4;
      }
      R.build();
      R.draw(r, cell.x, cell.y);
      actorBoxFrom(cell.name, R.fig, cell.x, cell.y, r.time);
    }
    r.fx.style({ on: null });
  },
  /** @param {any} ui */
  drawUi(ui) {
    uiText(ui, 'PIXEL VILLAGE: COZY MARKET [2D] — PIXELCORE ASSET PACK SAMPLE #1 (ROBLOX ATLAS READY)', 14, 9, themeLight);
    for (const c of TOP_LABELS) {
      uiText(ui, c.label, c.x - 18, 38, themeDark);
    }
    uiText(ui, 'COTTAGE (88x64)', 24, 160, themeDark);
    uiText(ui, 'MARKET STALLS', 176, 160, themeDark);
    uiText(ui, 'TREES & LANTERN', 302, 160, themeDark);
    uiText(ui, 'CROPS + SPARKLE', 426, 160, themeDark);
    uiText(ui, 'TERRAIN TILES', 544, 160, themeDark);
    uiText(ui, 'GRASS  DIRT', 546, 316, themeDark);
    uiText(ui, 'COBBLE WATER', 544, 328, themeDark);
    uiText(ui, 'ROOF   WOOD', 546, 340, themeDark);
  },
  time() {},
  inspect: () => ({ sheet: 'asset_pack_v1', rigs: RIGS.length }),
  boxes: () => actorBoxes(),
});

const app = await createApp({
  canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')),
  width: W,
  height: H,
  seed: 42,
  scenes: { main: scene },
  initial: 'main',
});
app.start();
