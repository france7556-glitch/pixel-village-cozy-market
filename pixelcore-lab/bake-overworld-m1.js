// @ts-check
// Pixel Village: Cozy Market [2D] — Exact 80x64 OverworldSpring M1 Classic Stardew Morning Atlas Baker
// Renders the full 1280x1024 Overworld through pixelcore's WebGL2 deferred 2D lighting engine
// in two seamless halves matching SpriteFactory's exact 2-atlas layout:
//   ?part=west -> 1024x1024 (chunks cx=1..4, cy=1..4, tiles tx=1..64, ty=1..64)
//   ?part=east ->  256x1024 (chunks cx=5,    cy=1..4, tiles tx=65..80, ty=1..64)
import {
  createApp, setFrame, withUrlEnv, mergeEnv, bakeScene, Z, OCC_CAST, OCC_COVER,
  registerPalette, keyLight, hash2,
  shapeRect, shapePoly, shapeEllipse, shapeEdge,
  formFlat, formPlane, formRound, formBevel, formRidged,
  patternOf, paintSurface, bakeOcclusion,
} from './engine/pixelcore.js';
import { STYLES, buildStylePalette } from './styles.js';
import { outlineRect, paintFountain, paintLantern } from './village-painter.js';

const params = new URLSearchParams(globalThis.location?.search ?? '');
const PART = params.get('part') === 'east' ? 'east' : 'west';
const VIEW_W = PART === 'east' ? 256 : 1024;
const VIEW_H = 1024;
const CAM_X = PART === 'east' ? 1024 : 0;

const MAP_W = 80, MAP_H = 64, TS = 16;
const WORLD_W = MAP_W * TS; // 1280
const WORLD_H = MAP_H * TS; // 1024

// Keep pixelcore scale calibrated for crisp 16x16 Stardew tiles
setFrame(480, 270);

const S = STYLES[1]; // M1 Classic Stardew Morning (Locked by ADR-004!)
const r = S.ramps;
const PAL_NAME = 'overworld_m1_stardew';
registerPalette(PAL_NAME, buildStylePalette(S));

// Warm sunlit morning key light (calibrated so 16x16 tile architecture has crisp relief & short cozy shadows)
const ENV = withUrlEnv(mergeEnv(
  keyLight({ azimuth: 136, elevation: 48, color: S.key.color, intensity: 1.24, face: 0.76, wrap: 0.68, caster: 14 }),
  {
    palette: PAL_NAME,
    sky: { top: [0.08, 0.12, 0.18], bottom: [0.12, 0.18, 0.24], gain: 1 },
    ambient: { near: [0.25, 0.26, 0.23], far: [0.30, 0.31, 0.28], form: 0.44 },
    gi: { intensity: 0.78, sky: [0.16, 0.19, 0.15], emissiveGain: 1.2 },
    litClamp: 1.06,
    emissiveGain: 0.55,
    bloom: { enabled: true, threshold: 0.98, intensity: 0.85, halo: 0, radius: 5 },
    grade: { exposure: 1.04, contrast: 1.04, saturation: 1.06, dither: 0.015 },
    lights: { dither: 0.01 },
  },
));

// ── Exact OverworldSpring.luau Tile IDs & Grid Reconstruction ─────────────────
const T = {
  Grass: 1, GrassFlower: 2, GrassTall: 3, DirtPath: 4, StonePlaza: 5, CobbleRoad: 6,
  WaterShallow: 7, WaterDeep: 8, WoodBridge: 9, Sand: 10, TilledSoil: 11, FenceWood: 12,
  Hedge: 13, TreePine: 14, CliffRock: 15, HouseWall: 16, HouseRoof: 17, HouseDoor: 18,
  StallCounter: 19, ShopBooth: 20, Fountain: 21, PriceBoard: 22, LanternTile: 23,
  Watermill: 24, BrokenBridge: 25, CaveSealed: 26, SeasonalArch: 27, PierWood: 28,
  GardenGate: 29, SignPost: 30,
};

function makePlot(id, facingRoad, ox, oy, gateRight) {
  const w = 16, h = 14;
  const bounds = { minX: ox, minY: oy, maxX: ox + w - 1, maxY: oy + h - 1 };
  const starterBounds = facingRoad === 'South'
    ? { minX: ox + 3, minY: oy + 4, maxX: ox + 12, maxY: oy + 13 }
    : { minX: ox + 3, minY: oy, maxX: ox + 12, maxY: oy + 9 };
  const houseVisualBounds = facingRoad === 'South'
    ? { minX: ox + 4, minY: oy + 5, maxX: ox + 7, maxY: oy + 8 }
    : { minX: ox + 4, minY: oy + 3, maxX: ox + 7, maxY: oy + 6 };
  const spawnTile = facingRoad === 'South' ? { x: ox + 6, y: oy + 10 } : { x: ox + 6, y: oy + 8 };
  const starterCropTiles = facingRoad === 'South'
    ? [{ x: ox + 9, y: oy + 10 }, { x: ox + 10, y: oy + 10 }, { x: ox + 11, y: oy + 10 }]
    : [{ x: ox + 10, y: oy + 7 }, { x: ox + 11, y: oy + 7 }, { x: ox + 12, y: oy + 7 }];
  const stallTile = facingRoad === 'South' ? { x: ox + 10, y: oy + 12 } : { x: ox + 10, y: oy + 2 };
  const signTile = facingRoad === 'South' ? { x: ox + 5, y: oy + 13 } : { x: ox + 6, y: oy };
  const roadEntranceTiles = facingRoad === 'South'
    ? [{ x: ox + 7, y: oy + 13 }, { x: ox + 8, y: oy + 13 }]
    : [{ x: ox + 8, y: oy }, { x: ox + 9, y: oy }];
  const backyardHookTile = facingRoad === 'South' ? { x: ox + 7, y: oy } : { x: ox + 7, y: oy + 13 };
  const gateX = gateRight ? ox + w - 1 : ox;
  const sharedGateTiles = [{ x: gateX, y: oy + 6 }, { x: gateX, y: oy + 7 }];
  return {
    id, facingRoad, originX: ox, originY: oy, bounds, starterBounds, houseVisualBounds,
    spawnTile, starterCropTiles, stallTile, signTile, roadEntranceTiles, sharedGateTiles, backyardHookTile,
  };
}

const PLOTS = [
  makePlot(1, 'South', 3, 13, true),
  makePlot(2, 'South', 19, 13, false),
  makePlot(3, 'North', 3, 43, true),
  makePlot(4, 'North', 19, 43, false),
  makePlot(5, 'South', 41, 13, true),
  makePlot(6, 'South', 57, 13, false),
  makePlot(7, 'North', 41, 43, true),
  makePlot(8, 'North', 57, 43, false),
];

const MARKET_STALLS = [
  { id: 1, x: 29, y: 32 }, { id: 2, x: 33, y: 32 }, { id: 3, x: 43, y: 32 }, { id: 4, x: 47, y: 32 },
  { id: 5, x: 29, y: 38 }, { id: 6, x: 33, y: 38 }, { id: 7, x: 43, y: 38 }, { id: 8, x: 47, y: 38 },
];

const LANTERNS = [
  { x: 26, y: 30 }, { x: 51, y: 30 }, { x: 26, y: 39 }, { x: 51, y: 39 },
  { x: 35, y: 34 }, { x: 41, y: 34 },
  { x: 18, y: 27 }, { x: 18, y: 42 }, { x: 57, y: 27 }, { x: 57, y: 42 },
  { x: 35, y: 11 }, { x: 40, y: 11 }, { x: 35, y: 57 }, { x: 40, y: 57 },
  { x: 36, y: 61 }, { x: 40, y: 61 }, { x: 70, y: 33 }, { x: 69, y: 38 },
];

function buildOverworldGrid() {
  const grid = new Uint8Array(MAP_W * MAP_H);
  const setTile = (tx, ty, id) => {
    if (tx < 1 || tx > MAP_W || ty < 1 || ty > MAP_H) return;
    grid[(ty - 1) * MAP_W + (tx - 1)] = id;
  };
  const fillRect = (x1, y1, x2, y2, id) => {
    for (let y = y1; y <= y2; y++) for (let x = x1; x <= x2; x++) setTile(x, y, id);
  };

  for (let y = 1; y <= MAP_H; y++) {
    for (let x = 1; x <= MAP_W; x++) {
      const h = (x * 73 + y * 151 + x * y * 13) % 97;
      setTile(x, y, h < 5 ? T.GrassFlower : h < 14 ? T.GrassTall : T.Grass);
    }
  }
  fillRect(1, 1, MAP_W, 2, T.TreePine);
  fillRect(1, 1, 2, MAP_H - 6, T.TreePine);

  for (let y = 3; y <= 9; y++) {
    for (let x = 14; x <= 72; x++) {
      const inSpine = x >= 35 && x <= 40;
      const inArchClear = x >= 62 && x <= 70 && y >= 4;
      const inMineClear = x >= 34 && x <= 42 && y >= 4;
      if (!inSpine && !inArchClear && !inMineClear) {
        if (((x * 37 + y * 61) % 19) < 5 && y <= 8) setTile(x, y, T.TreePine);
      }
    }
  }

  fillRect(3, 3, 7, 10, T.WaterShallow);
  fillRect(3, 3, 5, 9, T.WaterDeep);
  setTile(6, 6, T.BrokenBridge); setTile(7, 6, T.BrokenBridge); setTile(8, 6, T.SignPost);
  fillRect(9, 6, 14, 7, T.DirtPath); fillRect(12, 7, 13, 12, T.DirtPath);

  fillRect(34, 2, 42, 4, T.CliffRock);
  setTile(37, 4, T.CaveSealed); setTile(38, 4, T.CaveSealed); setTile(39, 4, T.CaveSealed);
  fillRect(36, 5, 39, 12, T.DirtPath);

  fillRect(63, 3, 69, 4, T.Hedge);
  setTile(65, 4, T.SeasonalArch); setTile(66, 4, T.SeasonalArch); setTile(67, 4, T.SeasonalArch);
  fillRect(65, 5, 67, 12, T.DirtPath);

  fillRect(8, 11, 68, 12, T.DirtPath);

  for (let y = 1; y <= 60; y++) {
    let rc = 76;
    if (y >= 28 && y <= 41) rc = 75;
    else if (y >= 54) rc = 73;
    fillRect(rc - 2, y, rc + 3, y, T.WaterShallow);
    fillRect(rc - 1, y, rc + 2, y, T.WaterDeep);
  }
  fillRect(79, 1, 80, 64, T.WaterDeep);
  fillRect(74, 30, 76, 32, T.Watermill);
  fillRect(72, 34, 78, 35, T.WoodBridge);
  fillRect(70, 36, 72, 38, T.PierWood);
  setTile(73, 36, T.WaterShallow); setTile(73, 37, T.WaterShallow); setTile(73, 38, T.WaterShallow);

  fillRect(1, 58, 72, 60, T.Sand);
  fillRect(1, 61, 80, 62, T.WaterShallow);
  fillRect(1, 63, 80, 64, T.WaterDeep);
  fillRect(36, 57, 40, 62, T.PierWood);
  setTile(38, 62, T.SignPost);

  fillRect(35, 11, 40, 58, T.CobbleRoad);
  fillRect(3, 27, 72, 28, T.DirtPath);
  fillRect(3, 41, 72, 42, T.DirtPath);
  fillRect(54, 34, 71, 35, T.DirtPath);
  fillRect(6, 34, 23, 35, T.DirtPath);

  fillRect(24, 29, 53, 40, T.StonePlaza);
  for (let x = 24; x <= 53; x++) { setTile(x, 29, T.CobbleRoad); setTile(x, 40, T.CobbleRoad); }
  fillRect(35, 29, 40, 29, T.StonePlaza);
  fillRect(35, 40, 40, 40, T.StonePlaza);
  fillRect(37, 34, 39, 36, T.Fountain);
  fillRect(37, 30, 39, 30, T.PriceBoard);
  fillRect(24, 33, 25, 36, T.ShopBooth);
  fillRect(52, 33, 53, 36, T.ShopBooth);
  for (const st of MARKET_STALLS) { setTile(st.x, st.y, T.StallCounter); setTile(st.x + 1, st.y, T.StallCounter); }

  for (const p of PLOTS) {
    const b = p.bounds, sb = p.starterBounds;
    fillRect(b.minX, b.minY, b.maxX, b.maxY, T.Grass);
    for (let x = b.minX; x <= b.maxX; x++) { setTile(x, b.minY, T.FenceWood); setTile(x, b.maxY, T.FenceWood); }
    for (let y = b.minY; y <= b.maxY; y++) { setTile(b.minX, y, T.FenceWood); setTile(b.maxX, y, T.FenceWood); }
    for (let y = b.minY + 1; y <= b.maxY - 1; y++) {
      for (let x = b.minX + 1; x <= b.maxX - 1; x++) {
        if (x < sb.minX || x > sb.maxX || y < sb.minY || y > sb.maxY) {
          setTile(x, y, ((x + y) % 3 === 0) ? T.GrassFlower : T.GrassTall);
        }
      }
    }
    for (const ent of p.roadEntranceTiles) setTile(ent.x, ent.y, T.DirtPath);
    for (const g of p.sharedGateTiles) setTile(g.x, g.y, T.GardenGate);
    setTile(p.backyardHookTile.x, p.backyardHookTile.y, T.SignPost);
    if (p.facingRoad === 'South') {
      fillRect(p.spawnTile.x, p.spawnTile.y, p.spawnTile.x + 2, b.maxY, T.DirtPath);
    } else {
      fillRect(p.originX + 8, b.minY, p.originX + 9, p.spawnTile.y, T.DirtPath);
      fillRect(p.spawnTile.x, p.spawnTile.y, p.originX + 9, p.spawnTile.y, T.DirtPath);
    }
    const hv = p.houseVisualBounds;
    fillRect(hv.minX, hv.minY, hv.maxX, hv.minY + 1, T.HouseRoof);
    fillRect(hv.minX, hv.minY + 2, hv.maxX, hv.maxY, T.HouseWall);
    setTile(hv.minX + 1, hv.maxY, T.HouseDoor); setTile(hv.minX + 2, hv.maxY, T.HouseDoor);
    for (const ct of p.starterCropTiles) setTile(ct.x, ct.y, T.TilledSoil);
    setTile(p.stallTile.x, p.stallTile.y, T.StallCounter);
    setTile(p.stallTile.x + 1, p.stallTile.y, T.StallCounter);
    setTile(p.signTile.x, p.signTile.y, T.SignPost);
  }
  for (const l of LANTERNS) setTile(l.x, l.y, T.LanternTile);
  return grid;
}

const GRID = buildOverworldGrid();
const tileAt = (tx, ty) => (tx < 1 || tx > MAP_W || ty < 1 || ty > MAP_H) ? T.TreePine : GRID[(ty - 1) * MAP_W + (tx - 1)];

// ── Specialized M1 Stardew Architecture Painters (Exact OverworldSpring Footprints!) ──

/** Paint a 64x64 (4x4 tile) Stardew M1 Cottage exact over plot.houseVisualBounds */
function paintPlotCottage64(pb, ox, oy, plotId) {
  const zBase = Z.SURFACE - 0.08;
  const w = 64, hRoof = 32, hWall = 30;
  const wx = ox + 3, wy = oy + hRoof, ww = w - 6;

  // Ground drop shadow
  pb.brush({ z: zBase + 0.05, occ: 0, emis: 0 });
  pb.rect(wx - 2, oy + 61, ww + 4, 4, S.outline);

  // Stone foundation
  paintSurface(pb, shapeRect(wx, wy + hWall - 6, ww, 6),
    formBevel(shapeRect(wx, wy + hWall - 6, ww, 6), { width: 1, profile: 'bevel', tilt: 0.45 }),
    { ramp: r.cobble, body: 2, pattern: patternOf('courses', { cell: [8, 5], seed: 10 + plotId }), occ: OCC_CAST, seed: 10 + plotId },
    { z: zBase + 0.015 });

  // Warm wood-plank front wall
  paintSurface(pb, shapeRect(wx, wy, ww, hWall - 6), formFlat({ origin: [wx, wy] }),
    { ramp: r.wall, body: 2, pattern: patternOf('boards', { cell: [14, 5], seed: 20 + plotId }), occ: OCC_CAST, wear: 0.14, seed: 20 + plotId },
    { z: zBase + 0.012 });

  // Corner timber beams
  for (const px of [wx, wx + ww - 3]) {
    paintSurface(pb, shapeRect(px, wy, 3, hWall),
      formRound({ of: 'cylinder', box: [px, wy, 3, hWall], bands: 3 }),
      { ramp: r.wood, body: 2, occ: OCC_CAST }, { z: zBase + 0.009 });
  }

  // Center front door (aligns with HouseDoor tiles minX+1..minX+2!)
  const dx = ox + 24;
  paintSurface(pb, shapeRect(dx, wy + 8, 16, 20),
    formBevel(shapeRect(dx, wy + 8, 16, 20), { width: 2, profile: 'groove', tilt: 0.45 }),
    { ramp: r.wood, body: 2, pattern: patternOf('boards', { cell: [4, 20], seed: 30 + plotId }), occ: 0 },
    { z: zBase + 0.007 });
  outlineRect(pb, dx - 1, wy + 7, 18, 22, S.outline, zBase + 0.005);
  pb.brush({ z: zBase + 0.004, occ: 0, emis: 0 });
  pb.rect(dx + 12, wy + 17, 2, 2, r.crop3[3]); // doorknob
  // Wooden front porch step
  pb.rect(dx - 2, oy + 60, 20, 4, r.wood[3]);
  outlineRect(pb, dx - 3, oy + 59, 22, 5, S.outline, zBase + 0.006);

  // Two mullioned windows + flowerboxes
  for (const wix of [wx + 5, wx + ww - 17]) {
    const wiy = wy + 7;
    outlineRect(pb, wix - 1, wiy - 1, 14, 12, S.outline, zBase + 0.006);
    pb.brush({ z: zBase + 0.005, occ: 0, emis: 0 });
    pb.rect(wix, wiy, 12, 10, r.wood[1]);
    pb.brush({ z: zBase + 0.004, occ: 0, emis: 0, mat: { gloss: 0.6, receive: 0.85 } });
    pb.rect(wix + 2, wiy + 2, 8, 6, r.water[2]);
    pb.rect(wix + 3, wiy + 2, 3, 2, r.water[4]);
    pb.brush({ z: zBase + 0.003, occ: 0, emis: 0 });
    pb.rect(wix + 5, wiy + 1, 2, 8, r.wood[1]);
    pb.rect(wix + 1, wiy + 4, 10, 1, r.wood[1]);
    // Flowerbox
    pb.rect(wix - 1, wiy + 10, 14, 3, r.wood[2]);
    pb.rect(wix, wiy + 9, 12, 2, r.foliage[2]);
    pb.rect(wix + 2, wiy + 8, 2, 2, r.crop1[3]);
    pb.rect(wix + 6, wiy + 8, 2, 2, r.crop3[3]);
    pb.rect(wix + 9, wiy + 8, 2, 2, r.crop2[2]);
  }

  // Pitched Terracotta Shingle Roof (formPlane + formRidged + OCC_COVER!)
  const roofPoly = shapePoly([[ox + 7, oy], [ox + w - 7, oy], [ox + w, oy + hRoof], [ox, oy + hRoof]]);
  const roofForm = formRidged(formPlane({ origin: [ox, oy], pitch: 44, depth: 6 }), { along: 'v', period: 6, profile: 'step', depth: 2, tilt: 0.4 });
  paintSurface(pb, roofPoly, roofForm,
    { ramp: r.roof, body: 2, pattern: patternOf('scales', { cell: [8, 6], seed: 40 + plotId }), occ: OCC_COVER, wear: 0.20, seed: 40 + plotId },
    { z: zBase, origin: [ox, oy] });

  // Center Gable Dormer over door
  const gx = ox + 32;
  paintSurface(pb, shapePoly([[gx, oy + 8], [gx + 12, oy + hRoof], [gx - 12, oy + hRoof]]),
    formPlane({ origin: [gx - 12, oy + 8], pitch: 18 }),
    { ramp: r.wall, body: 3, pattern: patternOf('boards', { cell: [8, 4], seed: 50 + plotId }), occ: OCC_CAST },
    { z: zBase - 0.005 });
  paintSurface(pb, shapePoly([[gx, oy + 5], [gx + 1, oy + 9], [gx - 13, oy + hRoof + 1], [gx - 15, oy + hRoof - 1]]),
    formPlane({ pitch: 34, yaw: 28 }), { ramp: r.roof, body: 3, occ: OCC_COVER }, { z: zBase - 0.007 });
  paintSurface(pb, shapePoly([[gx, oy + 5], [gx + 15, oy + hRoof - 1], [gx + 13, oy + hRoof + 1], [gx - 1, oy + 9]]),
    formPlane({ pitch: 34, yaw: -28 }), { ramp: r.roof, body: 1, occ: OCC_COVER }, { z: zBase - 0.007 });
  pb.brush({ z: zBase - 0.009, occ: 0, emis: 0 });
  pb.rect(gx - 3, oy + 19, 6, 6, S.outline);
  pb.rect(gx - 2, oy + 20, 4, 4, r.water[2]);

  // Ridge cap & crisp outlines
  pb.brush({ z: zBase - 0.01, occ: 0, emis: 0, nx: 0, ny: -0.6 });
  pb.rect(ox + 7, oy - 1, w - 14, 3, r.roof[4]);
  pb.rect(ox + 7, oy - 2, w - 14, 1, S.outline);
  pb.rect(ox, oy + hRoof, w, 2, S.outline);
  outlineRect(pb, wx - 1, wy + 1, ww + 2, hWall - 1, S.outline, zBase + 0.011);

  // Stone Chimney + smoke puffs
  const chx = ox + w - 18, chy = oy - 6;
  paintSurface(pb, shapeRect(chx, chy, 9, 14),
    formBevel(shapeRect(chx, chy, 9, 14), { width: 1, profile: 'bevel', tilt: 0.45 }),
    { ramp: r.cobble, body: 2, pattern: patternOf('courses', { cell: [5, 4], seed: 60 + plotId }), occ: OCC_CAST },
    { z: zBase - 0.012 });
  outlineRect(pb, chx - 1, chy - 1, 11, 16, S.outline, zBase - 0.013);
  pb.brush({ z: zBase - 0.014, occ: 0, emis: 0, mat: { unlit: true } });
  pb.ellipse(chx + 5, chy - 4, 3, 2, 0xeae6de);
  pb.ellipse(chx + 8, chy - 8, 4, 2, 0xf5f2ec);
}

/** Paint a 32x24 Stardew Market Stall exact over a 2x1 StallCounter (tx..tx+1, ty) */
function paintStall32(pb, ox, oy, alt) {
  const zBase = Z.SURFACE - 0.06;
  const awnRamp = alt ? r.awning2 : r.awning1;
  const w = 32, topY = oy - 10;

  // Ground shadow
  pb.brush({ z: zBase + 0.04, occ: 0, emis: 0 });
  pb.rect(ox + 1, oy + 14, w - 2, 3, S.outline);

  // Wooden counter body
  paintSurface(pb, shapeRect(ox + 1, oy + 4, w - 2, 11), formFlat({ origin: [ox + 1, oy + 4] }),
    { ramp: r.wood, body: 2, pattern: patternOf('boards', { cell: [10, 4], seed: 71 }), occ: OCC_CAST },
    { z: zBase + 0.008 });
  outlineRect(pb, ox, oy + 3, w, 13, S.outline, zBase + 0.006);

  // Produce baskets on counter
  pb.brush({ z: zBase + 0.004, occ: 0, emis: 0 });
  pb.rect(ox + 3, oy + 1, 7, 4, r.crop1[2]); pb.rect(ox + 4, oy + 1, 3, 2, r.crop1[3]);
  pb.rect(ox + 12, oy + 1, 7, 4, r.crop2[2]); pb.rect(ox + 13, oy + 1, 3, 2, r.crop2[3]);
  pb.rect(ox + 21, oy + 1, 7, 4, r.crop3[2]); pb.rect(ox + 22, oy + 1, 3, 2, r.crop3[3]);

  // Striped fabric awning (5 stripes, OCC_COVER shadow!)
  const sw = 6;
  for (let i = 0; i < 5; i++) {
    const sx = ox + 1 + i * sw;
    const cw = i === 4 ? (ox + w - 1 - sx) : sw;
    const body = i % 2 === 1 ? awnRamp.length - 1 : 2;
    paintSurface(pb, shapeRect(sx, topY, cw, 11), formPlane({ origin: [sx, topY], pitch: 45, depth: 3 }),
      { ramp: awnRamp, body, occ: OCC_COVER }, { z: zBase - 0.002 });
    pb.brush({ z: zBase - 0.003, occ: 0, emis: 0 });
    pb.rect(sx, topY + 11, cw, 2, awnRamp[Math.max(0, body - 1)]);
  }
  outlineRect(pb, ox, topY - 1, w, 14, S.outline, zBase - 0.004);
}

/** Paint a 32x64 Open-Air Shop Booth (General Store West / Carpenter East) */
function paintShopBooth32x64(pb, ox, oy, isCarpenter) {
  const zBase = Z.SURFACE - 0.07;
  const awnRamp = isCarpenter ? r.awning1 : r.awning2;
  const w = 32, h = 64;
  // Counter base
  paintSurface(pb, shapeRect(ox + 2, oy + 6, w - 4, h - 10),
    formBevel(shapeRect(ox + 2, oy + 6, w - 4, h - 10), { width: 2, profile: 'bevel' }),
    { ramp: r.wood, body: 2, pattern: patternOf('boards', { cell: [10, 6], seed: 82 }), occ: OCC_CAST },
    { z: zBase + 0.01 });
  outlineRect(pb, ox + 1, oy + 5, w - 2, h - 8, S.outline, zBase + 0.008);

  // Striped roof canopy spanning top & center
  for (let i = 0; i < 8; i++) {
    const sy = oy + 2 + i * 7;
    const body = i % 2 === 1 ? awnRamp.length - 1 : 2;
    paintSurface(pb, shapeRect(ox, sy, w, 7),
      formPlane({ origin: [ox, sy], pitch: 28, yaw: isCarpenter ? 24 : -24 }),
      { ramp: awnRamp, body, occ: OCC_COVER }, { z: zBase - 0.003 });
  }
  outlineRect(pb, ox - 1, oy + 1, w + 2, 58, S.outline, zBase - 0.005);

  // Stacked produce / lumber crates on counter edge
  const edgeX = isCarpenter ? ox - 2 : ox + w - 8;
  for (let i = 0; i < 3; i++) {
    const cy = oy + 12 + i * 16;
    pb.brush({ z: zBase - 0.006, occ: OCC_CAST, emis: 0 });
    pb.rect(edgeX, cy, 10, 10, r.wood[3]);
    outlineRect(pb, edgeX, cy, 10, 10, S.outline, zBase - 0.007);
    pb.rect(edgeX + 2, cy + 2, 6, 6, isCarpenter ? r.wood[1] : (i === 0 ? r.crop1[2] : i === 1 ? r.crop2[2] : r.crop3[2]));
  }
}

/** Paint a lush multi-lobe Stardew Tree centered on a 16x16 TreePine tile (with organic canopy!) */
function paintStardewTreeTile(pb, ox, oy, tx, ty) {
  const seed = tx * 73 + ty * 137;
  const cx = ox + 8, baseY = oy + 14;
  const zBase = Z.SURFACE - 0.09 - (ty * 0.0005);
  const leafRamp = ((tx + ty) % 3 === 0) ? r.foliage2 : r.foliage;

  // Ground shadow
  pb.brush({ z: Z.SURFACE - 0.005, occ: 0, emis: 0 });
  pb.ellipse(cx, baseY + 1, 7, 3, S.outline);

  // Trunk
  pb.brush({ z: zBase + 0.015, occ: OCC_CAST, emis: 0 });
  pb.rect(cx - 2, baseY - 6, 5, 7, r.wood[1]);
  pb.rect(cx - 1, baseY - 6, 2, 6, r.wood[2]);
  outlineRect(pb, cx - 3, baseY - 6, 7, 7, S.outline, zBase + 0.014);

  // Deep shaded under-canopy + 3 lush sculpted domes
  const cy = baseY - 12;
  const lobes = [
    { dx: -4, dy: 3, rx: 6, ry: 5, body: 1, dz: 0.005 },
    { dx: 4, dy: 3, rx: 6, ry: 5, body: 1, dz: 0.005 },
    { dx: 0, dy: 0, rx: 9, ry: 8, body: 2, dz: 0.001 },
    { dx: -2, dy: -4, rx: 6, ry: 5, body: 3, dz: -0.002 },
    { dx: 3, dy: -3, rx: 5, ry: 4, body: 3, dz: -0.002 },
  ];
  for (let i = 0; i < lobes.length; i++) {
    const L = lobes[i];
    const lx = cx + L.dx, ly = cy + L.dy;
    const sh = shapeEdge(shapeEllipse(lx, ly, L.rx, L.ry), { amount: 1, seed: seed + i * 7 });
    const fm = formRound({ of: 'dome', box: [lx - L.rx, ly - L.ry, L.rx * 2, L.ry * 2], bands: 3, tilt: [0.7, -0.45] });
    paintSurface(pb, sh, fm, {
      ramp: leafRamp, body: L.body, pattern: patternOf('clumps', { cell: [5, 4], seed: seed + i * 11 }),
      occ: OCC_CAST, wear: 0.15, seed: seed + i * 11,
    }, { z: zBase + L.dz, origin: [lx - L.rx, ly - L.ry] });
  }
}

/** Paint the ENTIRE 1280x1024 OverworldSpring M1 Stardew World! */
function paintFullOverworld(pb) {
  const zG = Z.SURFACE;

  // ── PASS 1: Calm Meadow Base (70% calm per pixelcore Law 5!) ────────────────
  paintSurface(pb, shapeRect(0, 0, WORLD_W, WORLD_H), formFlat({ origin: [0, 0] }), {
    ramp: r.grass, body: 2, pattern: null, occ: 0, wear: { amount: 0.12, step: 1, run: 6, cluster: 4 }, seed: 101,
  }, { z: zG });

  // Soft organic meadow grass blotches across the whole map
  pb.brush({ z: zG - 0.001, occ: 0, emis: 0 });
  for (let i = 0; i < 220; i++) {
    const px = 8 + Math.floor(hash2(i, 31) * (WORLD_W - 16));
    const py = 8 + Math.floor(hash2(43, i) * (WORLD_H - 16));
    pb.ellipse(px, py, 10 + (i % 8), 6 + (i % 5), i % 2 === 0 ? r.grass[3] : r.grass[1]);
  }

  // ── PASS 2: Per-Tile Ground Surfaces (Dirt, Cobble, Plaza, Water, Sand, Soil, Bridges) ──
  for (let ty = 1; ty <= MAP_H; ty++) {
    for (let tx = 1; tx <= MAP_W; tx++) {
      const id = tileAt(tx, ty);
      const ox = (tx - 1) * TS, oy = (ty - 1) * TS;
      const h = (tx * 31 + ty * 17) % 13;

      if (id === T.Grass) {
        if (h % 4 === 0) {
          pb.brush({ z: zG - 0.002, occ: 0, emis: 0 });
          pb.rect(ox + 4, oy + 7, 1, 2, r.grass[1]);
          pb.rect(ox + 6, oy + 6, 1, 3, r.grass[3]);
          pb.rect(ox + 8, oy + 7, 1, 2, r.grass[1]);
        }
      } else if (id === T.GrassFlower) {
        pb.brush({ z: zG - 0.002, occ: 0, emis: 0 });
        const fc = h % 3 === 0 ? r.crop1[3] : (h % 3 === 1 ? r.crop3[3] : r.crop2[3]);
        pb.rect(ox + 4, oy + 5, 3, 3, fc); pb.rect(ox + 5, oy + 6, 1, 1, 0xffffff);
        pb.rect(ox + 10, oy + 10, 2, 2, r.crop3[3]); pb.rect(ox + 10, oy + 12, 2, 1, r.foliage[2]);
      } else if (id === T.GrassTall) {
        pb.brush({ z: zG - 0.002, occ: 0, emis: 0 });
        pb.rect(ox + 3, oy + 5, 2, 6, r.grass[0]); pb.rect(ox + 4, oy + 4, 2, 5, r.grass[3]);
        pb.rect(ox + 9, oy + 7, 2, 5, r.grass[0]); pb.rect(ox + 10, oy + 6, 2, 5, r.grass[3]);
      } else if (id === T.DirtPath || id === T.GardenGate) {
        // Warm ochre dirt path with subtle darker edge where bordering grass
        paintSurface(pb, shapeRect(ox, oy, TS, TS), formFlat({ origin: [ox, oy] }), {
          ramp: r.dirt, body: 2, pattern: null, occ: 0, wear: { amount: 0.14, step: 1, run: 3, cluster: 2 }, seed: tx * 19 + ty,
        }, { z: zG - 0.004 });
        pb.brush({ z: zG - 0.005, occ: 0, emis: 0 });
        if (tileAt(tx, ty - 1) <= 3) pb.rect(ox, oy, TS, 2, r.dirt[1]);
        if (tileAt(tx, ty + 1) <= 3) pb.rect(ox, oy + TS - 2, TS, 2, r.dirt[1]);
        if (tileAt(tx - 1, ty) <= 3) pb.rect(ox, oy, 2, TS, r.dirt[1]);
        if (tileAt(tx + 1, ty) <= 3) pb.rect(ox + TS - 2, oy, 2, TS, r.dirt[1]);
        if (id === T.GardenGate) {
          // Cozy open garden gate arch posts
          pb.brush({ z: zG - 0.03, occ: OCC_CAST, emis: 0 });
          pb.rect(ox + 1, oy + 1, 3, 14, r.wood[1]); pb.rect(ox + 2, oy + 1, 1, 13, r.wood[3]);
          pb.rect(ox + 12, oy + 1, 3, 14, r.wood[1]); pb.rect(ox + 13, oy + 1, 1, 13, r.wood[3]);
          pb.rect(ox + 4, oy + 6, 8, 3, r.wood[3]);
        }
      } else if (id === T.StonePlaza || id === T.CobbleRoad) {
        const isPlaza = id === T.StonePlaza;
        paintSurface(pb, shapeRect(ox, oy, TS, TS), formFlat({ origin: [ox, oy] }), {
          ramp: r.cobble, body: isPlaza ? 3 : 2,
          pattern: patternOf(isPlaza ? 'tiles' : 'courses', { cell: isPlaza ? [8, 8] : [8, 6], seed: 213 }),
          occ: 0, wear: 0.16, seed: tx * 13 + ty,
        }, { z: zG - 0.006 });
      } else if (id === T.Sand) {
        paintSurface(pb, shapeRect(ox, oy, TS, TS), formFlat({ origin: [ox, oy] }), {
          ramp: r.dirt, body: 3, pattern: null, occ: 0, wear: 0.12, seed: tx * 17 + ty,
        }, { z: zG - 0.005 });
      } else if (id === T.WaterShallow || id === T.WaterDeep) {
        const isShallow = id === T.WaterShallow;
        paintSurface(pb, shapeRect(ox, oy, TS, TS), formFlat({ origin: [ox, oy] }), {
          ramp: r.water, body: isShallow ? 2 : 1,
          pattern: patternOf('streaks', { cell: [16, 4], seed: 223 }),
          occ: 0, light: { gloss: 0.65, receive: 0.92 }, seed: tx * 11 + ty,
        }, { z: zG - 0.008 });
        // Shoreline foam & lily pads on shallow water
        pb.brush({ z: zG - 0.009, occ: 0, emis: 0 });
        if (isShallow && tileAt(tx - 1, ty) !== T.WaterShallow && tileAt(tx - 1, ty) !== T.WaterDeep) {
          pb.rect(ox, oy, 2, TS, r.dirt[1]); pb.rect(ox + 2, oy, 1, TS, r.water[4]);
        }
        if (isShallow && tileAt(tx, ty - 1) === T.Sand) {
          pb.rect(ox, oy, TS, 2, r.water[4]);
        }
        if (isShallow && h === 3) {
          pb.ellipse(ox + 8, oy + 8, 4, 3, r.foliage[2]); pb.rect(ox + 9, oy + 8, 2, 1, r.water[2]);
        }
      } else if (id === T.WoodBridge || id === T.PierWood) {
        paintSurface(pb, shapeRect(ox, oy, TS, TS), formFlat({ origin: [ox, oy] }), {
          ramp: r.wood, body: 3, pattern: patternOf('boards', { cell: [5, 16], seed: 91 }), occ: 0, seed: 91,
        }, { z: zG - 0.015 });
        pb.brush({ z: zG - 0.018, occ: 0, emis: 0 });
        if (tileAt(tx, ty - 1) !== id) pb.rect(ox, oy, TS, 2, S.outline);
        if (tileAt(tx, ty + 1) !== id) pb.rect(ox, oy + TS - 2, TS, 2, S.outline);
      } else if (id === T.TilledSoil) {
        // Furrowed dark Stardew tilled soil (formRidged!)
        const sh = shapeRect(ox + 1, oy + 1, TS - 2, TS - 2);
        const fm = formRidged(formFlat({ origin: [ox + 1, oy + 1] }), { along: 'v', period: 4, profile: 'round', depth: 2, tilt: 0.4 });
        paintSurface(pb, sh, fm, { ramp: r.soil, body: 2, pattern: null, occ: 0, wear: 0.15, seed: tx * 23 + ty }, { z: zG - 0.01 });
        outlineRect(pb, ox + 1, oy + 1, TS - 2, TS - 2, S.outline, zG - 0.011);
      } else if (id === T.FenceWood) {
        // Connected wooden farm fence posts & rails
        const hasL = tileAt(tx - 1, ty) === T.FenceWood || tileAt(tx - 1, ty) === T.GardenGate;
        const hasR = tileAt(tx + 1, ty) === T.FenceWood || tileAt(tx + 1, ty) === T.GardenGate;
        const hasU = tileAt(tx, ty - 1) === T.FenceWood || tileAt(tx, ty - 1) === T.GardenGate;
        const hasD = tileAt(tx, ty + 1) === T.FenceWood || tileAt(tx, ty + 1) === T.GardenGate;
        pb.brush({ z: zG - 0.025, occ: OCC_CAST, emis: 0 });
        if (hasL || hasR) {
          pb.rect(ox, oy + 5, TS, 3, r.fence[2]); pb.rect(ox, oy + 10, TS, 2, r.fence[1]);
          pb.rect(ox, oy + 4, TS, 1, S.outline);
        }
        if (hasU || hasD) {
          pb.rect(ox + 6, oy, 4, TS, r.fence[2]); pb.rect(ox + 5, oy, 1, TS, S.outline); pb.rect(ox + 10, oy, 1, TS, S.outline);
        }
        pb.rect(ox + 5, oy + 2, 6, 12, S.outline);
        pb.rect(ox + 6, oy + 3, 4, 10, r.fence[2]);
        pb.rect(ox + 6, oy + 3, 4, 2, r.fence[4]);
      } else if (id === T.Hedge) {
        const sh = shapeEdge(shapeRect(ox + 1, oy + 2, 14, 12), { amount: 1, seed: tx * 7 + ty });
        const fm = formRound({ of: 'dome', box: [ox + 1, oy + 2, 14, 12], bands: 3 });
        paintSurface(pb, sh, fm, { ramp: r.foliage, body: 2, pattern: patternOf('clumps', { cell: [5, 5], seed: tx + ty }), occ: OCC_CAST }, { z: zG - 0.03 });
        pb.brush({ z: zG - 0.035, occ: 0, emis: 0 });
        pb.rect(ox + 4, oy + 5, 2, 2, r.crop1[3]); pb.rect(ox + 10, oy + 7, 2, 2, r.crop3[3]);
      } else if (id === T.CliffRock) {
        paintSurface(pb, shapeRect(ox, oy, TS, TS),
          formBevel(shapeRect(ox, oy, TS, TS), { width: 2, profile: 'bevel', tilt: 0.55 }),
          { ramp: r.cobble, body: 1, pattern: patternOf('courses', { cell: [10, 8], seed: 301 }), occ: OCC_CAST }, { z: zG - 0.05 });
      } else if (id === T.CaveSealed) {
        paintSurface(pb, shapeRect(ox, oy, TS, TS), formFlat({ origin: [ox, oy] }), { ramp: r.cobble, body: 0, occ: OCC_CAST }, { z: zG - 0.05 });
        pb.brush({ z: zG - 0.055, occ: 0, emis: 0 });
        pb.rect(ox + 1, oy + 3, 14, 12, S.outline);
        pb.rect(ox + 2, oy + 6, 12, 3, r.wood[2]); pb.rect(ox + 2, oy + 11, 12, 3, r.wood[1]);
      } else if (id === T.SeasonalArch) {
        paintSurface(pb, shapeRect(ox, oy, TS, TS), formFlat({ origin: [ox, oy] }), { ramp: r.dirt, body: 2, occ: 0 }, { z: zG - 0.004 });
        pb.brush({ z: zG - 0.05, occ: OCC_CAST, emis: 0 });
        pb.rect(ox, oy + 2, TS, 5, r.wood[2]); pb.rect(ox + 2, oy + 1, 12, 4, r.foliage[3]);
        pb.rect(ox + 3, oy + 2, 3, 2, 0xf7b2c4); pb.rect(ox + 10, oy + 2, 3, 2, 0xf7b2c4);
      } else if (id === T.BrokenBridge) {
        paintSurface(pb, shapeRect(ox, oy, TS, TS), formFlat({ origin: [ox, oy] }), { ramp: r.water, body: 2, occ: 0 }, { z: zG - 0.008 });
        pb.brush({ z: zG - 0.02, occ: 0, emis: 0 });
        pb.rect(ox, oy + 2, 11, 4, r.wood[1]); pb.rect(ox + 2, oy + 9, 9, 4, r.wood[2]);
      } else if (id === T.SignPost) {
        paintSurface(pb, shapeRect(ox, oy, TS, TS), formFlat({ origin: [ox, oy] }), { ramp: r.grass, body: 2, occ: 0 }, { z: zG - 0.001 });
        pb.brush({ z: zG - 0.03, occ: OCC_CAST, emis: 0 });
        pb.rect(ox + 7, oy + 9, 2, 6, r.wood[1]);
        pb.rect(ox + 2, oy + 2, 12, 8, S.outline);
        pb.rect(ox + 3, oy + 3, 10, 6, r.wall[3]);
        pb.rect(ox + 4, oy + 5, 8, 1, r.wood[1]); pb.rect(ox + 4, oy + 7, 6, 1, r.wood[1]);
      }
    }
  }

  // ── PASS 3: Multi-Tile Stardew Hero Landmarks & Architecture ────────────────

  // 3A. 8 Player Plot Lv.1 Cottages (4x4 = 64x64 px exact over houseVisualBounds!)
  for (const p of PLOTS) {
    const hv = p.houseVisualBounds;
    paintPlotCottage64(pb, (hv.minX - 1) * TS, (hv.minY - 1) * TS, p.id);
    // Plot Roadside Starter Stall (2x1 = 32x16 footprint)
    paintStall32(pb, (p.stallTile.x - 1) * TS, (p.stallTile.y - 1) * TS, p.id % 2 === 0);
  }

  // 3B. Town Square 3x3 Tiered Stone Fountain (tiles 37..39, 34..36 -> center 38,35)
  paintFountain(pb, (38 - 0.5) * TS, (35 - 0.5) * TS, S, Z.SURFACE - 0.06);

  // 3C. Town Square Daily Price Board (tiles 37..39, 30 -> 48x16)
  {
    const bx = 36 * TS, by = 29 * TS - 6;
    pb.brush({ z: Z.SURFACE - 0.05, occ: OCC_CAST, emis: 0 });
    pb.rect(bx + 6, by + 15, 4, 7, r.wood[1]); pb.rect(bx + 38, by + 15, 4, 7, r.wood[1]);
    paintSurface(pb, shapeRect(bx + 2, by, 44, 16), formBevel(shapeRect(bx + 2, by, 44, 16), { width: 2, profile: 'bevel' }),
      { ramp: r.wood, body: 2, occ: OCC_CAST }, { z: Z.SURFACE - 0.055 });
    outlineRect(pb, bx + 1, by - 1, 46, 18, S.outline, Z.SURFACE - 0.056);
    pb.brush({ z: Z.SURFACE - 0.058, occ: 0, emis: 0 });
    pb.rect(bx + 6, by + 3, 10, 10, r.wall[4]); pb.rect(bx + 19, by + 4, 10, 9, r.crop3[3]); pb.rect(bx + 32, by + 3, 9, 10, r.wall[4]);
  }

  // 3D. Two Open-Air Shop Booths (General Store West 24..25,33..36 & Carpenter East 52..53,33..36)
  paintShopBooth32x64(pb, 23 * TS, 32 * TS, false);
  paintShopBooth32x64(pb, 51 * TS, 32 * TS, true);

  // 3E. 8 Town Square Market Stalls
  for (const st of MARKET_STALLS) {
    paintStall32(pb, (st.x - 1) * TS, (st.y - 1) * TS, st.id % 2 === 0);
  }

  // 3F. Riverside Watermill (tiles 74..76, 30..32 -> 48x48)
  {
    const mx = 73 * TS, my = 29 * TS;
    paintSurface(pb, shapeRect(mx + 6, my + 12, 34, 32), formBevel(shapeRect(mx + 6, my + 12, 34, 32), { width: 2, profile: 'bevel' }),
      { ramp: r.cobble, body: 2, pattern: patternOf('courses', { cell: [8, 5], seed: 501 }), occ: OCC_CAST }, { z: Z.SURFACE - 0.06 });
    paintSurface(pb, shapePoly([[mx + 10, my], [mx + 36, my], [mx + 42, my + 16], [mx + 4, my + 16]]),
      formPlane({ origin: [mx + 4, my], pitch: 44 }), { ramp: r.roof, body: 2, pattern: patternOf('scales', { cell: [8, 6], seed: 502 }), occ: OCC_COVER },
      { z: Z.SURFACE - 0.07 });
    // Wooden Waterwheel on the right edge spinning in the river!
    pb.brush({ z: Z.SURFACE - 0.065, occ: OCC_CAST, emis: 0 });
    pb.ellipse(mx + 42, my + 28, 6, 12, S.outline);
    pb.ellipse(mx + 42, my + 28, 4, 10, r.wood[2]);
    for (let py = my + 19; py <= my + 37; py += 4) pb.rect(mx + 39, py, 7, 2, r.wood[4]);
  }

  // 3G. All 18 Wrought-Iron Street Lanterns (Daytime M1 look — glows via Renderer2D/Atmosphere at night!)
  for (const l of LANTERNS) {
    paintLantern(pb, (l.x - 1) * TS + 8, (l.y - 1) * TS + 14, S, Z.SURFACE - 0.075);
  }

  // 3H. All Whispering Woods & Border Trees (painted top-to-bottom for natural canopy overlap!)
  for (let ty = 1; ty <= MAP_H; ty++) {
    for (let tx = 1; tx <= MAP_W; tx++) {
      if (tileAt(tx, ty) === T.TreePine) {
        paintStardewTreeTile(pb, (tx - 1) * TS, (ty - 1) * TS, tx, ty);
      }
    }
  }

  // ── PASS 4: Real pixelcore Contact & Crevice Occlusion Bake! ────────────────
  bakeOcclusion(pb, { reach: 3, gap: 4, contact: 0.85, crevice: 0.55, levels: 2 });
}

/** @param {any} app */
const scene = (app) => ({
  camera: { x: CAM_X, y: 0 },
  enter() {
    const baked = bakeScene({
      seed: 101,
      view: [VIEW_W, VIEW_H],
      size: [WORLD_W, WORLD_H],
      layers: [{ name: 'world', z: Z.SURFACE, parallax: 1 }],
      stages: [{
        name: `overworld_m1_${PART}`,
        paint(ctx) {
          paintFullOverworld(ctx.layers.world);
        },
      }],
    });
    app.renderer.setEnvironment(ENV);
    app.renderer.preloadPalette(PAL_NAME);
    app.setLayers(baked);
  },
  render() {},
  time() {},
  inspect: () => ({ part: PART, view: [VIEW_W, VIEW_H], world: [WORLD_W, WORLD_H] }),
  boxes: () => [],
});

const app = await createApp({
  canvas: /** @type {HTMLCanvasElement} */ (document.getElementById('view')),
  width: VIEW_W,
  height: VIEW_H,
  seed: 101,
  scenes: { main: scene },
  initial: 'main',
});
app.start();
