// @ts-check
// Shared Pixelcore Stardew-Inspired Village & Prop Painter
// Uses real pixelcore primitives: paintSurface, shape*, form*, patternOf, OCC_CAST, OCC_COVER, bakeOcclusion, createBiped.
import {
  Z, OCC_CAST, OCC_COVER,
  shapeRect, shapePoly, shapeEllipse, shapeEdge, shapeOp,
  formFlat, formPlane, formRound, formRelief, formBevel, formRidged,
  patternOf, paintSurface, bakeOcclusion, createBiped, hash2, valueNoise,
} from './engine/pixelcore.js';

/** Crisp 1px pixel-art dark outline helper for painted silhouettes (Stardew / GBA style) */
export function outlineRect(pb, x, y, w, h, color, z) {
  pb.brush({ z, occ: 0, emis: 0, nx: 0, ny: 0 });
  pb.rect(x, y, w, 1, color);
  pb.rect(x, y + h - 1, w, 1, color);
  pb.rect(x, y, 1, h, color);
  pb.rect(x + w - 1, y, 1, h, color);
}

/** Paint a 4-point twinkling pixel sparkle star ✦ */
export function paintSparkle(pb, cx, cy, z, coreHex = 0xfff8c8, armHex = 0xffd54a) {
  pb.brush({ z, occ: 0, emis: 120, nx: 0, ny: 0, mat: { unlit: true } });
  pb.rect(cx - 2, cy, 5, 1, armHex);
  pb.rect(cx, cy - 2, 1, 5, armHex);
  pb.rect(cx - 1, cy, 3, 1, coreHex);
  pb.rect(cx, cy - 1, 1, 3, coreHex);
}

/**
 * Paint a modular Stardew Cottage (3/4 top-down) with pitched shingled roof (formPlane + formRidged),
 * plank/plaster walls, stone base, brick chimney + smoke, door, windows (glowing if litWindows), flowerboxes & barrels.
 * @param {any} pb @param {number} x @param {number} y @param {import('./styles.js').StylePreset} S @param {{ z?: number, scale?: number }} [opts]
 */
export function paintCottage(pb, x, y, S, opts = {}) {
  const zBase = opts.z ?? (Z.SURFACE - 0.08);
  const r = S.ramps;
  const w = 88, hRoof = 34, hWall = 30;
  const rx = x, ry = y;
  const wx = x + 6, wy = y + hRoof - 2, ww = w - 12;

  // Ground soft contact under house
  pb.brush({ z: zBase + 0.06, occ: 0, emis: 0 });
  pb.rect(wx - 2, wy + hWall - 1, ww + 4, 4, S.outline);

  // Stone foundation strip
  paintSurface(pb,
    shapeRect(wx, wy + hWall - 6, ww, 6),
    formBevel(shapeRect(wx, wy + hWall - 6, ww, 6), { width: 2, profile: 'bevel', tilt: 0.45 }),
    { ramp: r.cobble, body: 2, pattern: patternOf('courses', { cell: [9, 5], seed: 11 }), occ: OCC_CAST, wear: 0.25, seed: 11 },
    { z: zBase + 0.015, origin: [wx, wy + hWall - 6] });

  // Main front wall (plank or plaster panels)
  paintSurface(pb,
    shapeRect(wx, wy, ww, hWall - 6),
    formFlat({ origin: [wx, wy] }),
    { ramp: r.wall, body: 2, pattern: patternOf(S.wallPattern, { cell: S.wallPattern === 'boards' ? [16, 5] : [14, 10], seed: 13 }), occ: OCC_CAST, wear: 0.18, seed: 13 },
    { z: zBase + 0.012, origin: [wx, wy] });

  // Corner timber posts
  for (const px of [wx, wx + ww - 4]) {
    paintSurface(pb,
      shapeRect(px, wy, 4, hWall),
      formRound({ of: 'cylinder', box: [px, wy, 4, hWall], bands: 3, tilt: [0.55, -0.35] }),
      { ramp: r.wood, body: 2, occ: OCC_CAST, seed: 17 },
      { z: zBase + 0.009 });
  }

  // Porch deck + wooden steps
  const dx = wx + Math.floor(ww / 2) - 8;
  paintSurface(pb,
    shapeRect(dx - 6, wy + hWall - 5, 28, 7),
    formPlane({ origin: [dx - 6, wy + hWall - 5], pitch: 52 }),
    { ramp: r.wood, body: 3, pattern: patternOf('boards', { cell: [14, 3], seed: 21 }), occ: 0, seed: 21 },
    { z: zBase + 0.014 });

  // Front wooden door with arched header trim
  paintSurface(pb,
    shapeRect(dx, wy + 7, 16, 18),
    formBevel(shapeRect(dx, wy + 7, 16, 18), { width: 2, profile: 'groove', tilt: 0.5 }),
    { ramp: r.wood, body: 2, pattern: patternOf('boards', { cell: [4, 18], seed: 23 }), occ: 0, seed: 23 },
    { z: zBase + 0.008 });
  outlineRect(pb, dx - 1, wy + 6, 18, 20, S.outline, zBase + 0.006);
  // Brass doorknob
  pb.brush({ z: zBase + 0.005, occ: 0, emis: 0 });
  pb.rect(dx + 12, wy + 15, 2, 2, r.crop3[3]);

  // Windows (left & right of door) + flower windowboxes!
  const winXs = [wx + 7, wx + ww - 21];
  for (const wix of winXs) {
    const wiy = wy + 6;
    outlineRect(pb, wix - 1, wiy - 1, 16, 13, S.outline, zBase + 0.007);
    pb.brush({ z: zBase + 0.006, occ: 0, emis: 0 });
    pb.rect(wix, wiy, 14, 11, r.wood[1]);
    if (S.litWindows) {
      // Glowing warm interior window (emissive 115)
      pb.brush({ z: zBase + 0.005, occ: 0, emis: 118, nx: 0, ny: 0 });
      pb.rect(wix + 2, wiy + 2, 10, 7, r.lamp[2]);
      pb.rect(wix + 3, wiy + 3, 8, 5, r.lamp[3]);
    } else {
      // Daylight reflective sky glass
      pb.brush({ z: zBase + 0.005, occ: 0, emis: 0, nx: 0, ny: -0.2, mat: { gloss: 0.65, receive: 0.85 } });
      pb.rect(wix + 2, wiy + 2, 10, 7, r.water[2]);
      pb.rect(wix + 3, wiy + 3, 3, 2, r.water[4]);
    }
    // Window mullion cross
    pb.brush({ z: zBase + 0.004, occ: 0, emis: 0 });
    pb.rect(wix + 6, wiy + 1, 2, 9, r.wood[1]);
    pb.rect(wix + 1, wiy + 5, 12, 1, r.wood[1]);
    // Windowbox planter with colorful pixel flowers
    pb.brush({ z: zBase + 0.004, occ: 0, emis: 0 });
    pb.rect(wix - 1, wiy + 11, 16, 3, r.wood[2]);
    pb.rect(wix, wiy + 10, 14, 2, r.foliage2[2]);
    pb.rect(wix + 2, wiy + 9, 2, 2, r.crop1[3]);
    pb.rect(wix + 6, wiy + 9, 2, 2, r.crop3[3]);
    pb.rect(wix + 10, wiy + 9, 2, 2, r.crop2[2]);
  }

  // Pitched Main Shingle Roof (formPlane tilted toward sun + formRidged courses + OCC_COVER shadow!)
  const roofPoly = shapePoly([
    [rx + 10, ry],
    [rx + w - 10, ry],
    [rx + w, ry + hRoof],
    [rx, ry + hRoof],
  ]);
  const roofPlane = formPlane({ origin: [rx, ry], pitch: 44, yaw: 0, depth: 8 });
  const roofForm = formRidged(roofPlane, { along: 'v', period: 6, profile: 'step', depth: 2, tilt: 0.4 });
  paintSurface(pb,
    roofPoly,
    roofForm,
    { ramp: r.roof, body: 2, pattern: patternOf(S.roofPattern, { cell: [9, 6], seed: 31 }), occ: OCC_COVER, wear: 0.22, seed: 31 },
    { z: zBase, origin: [rx, ry] });

  // Center Gable Dormer triangle over the door (classic Stardew look!)
  const gx = dx + 8;
  const gablePoly = shapePoly([
    [gx, ry + 7],
    [gx + 16, ry + hRoof + 1],
    [gx - 16, ry + hRoof + 1],
  ]);
  paintSurface(pb,
    gablePoly,
    formPlane({ origin: [gx - 16, ry + 7], pitch: 18 }),
    { ramp: r.wall, body: 3, pattern: patternOf('boards', { cell: [10, 4], seed: 37 }), occ: OCC_CAST, seed: 37 },
    { z: zBase - 0.005 });
  // Gable roof eaves trim (left & right slopes)
  const gableLeft = shapePoly([[gx, ry + 4], [gx + 1, ry + 8], [gx - 17, ry + hRoof + 2], [gx - 19, ry + hRoof - 1]]);
  const gableRight = shapePoly([[gx, ry + 4], [gx + 19, ry + hRoof - 1], [gx + 17, ry + hRoof + 2], [gx - 1, ry + 8]]);
  paintSurface(pb, gableLeft, formPlane({ pitch: 35, yaw: 28 }), { ramp: r.roof, body: 3, occ: OCC_COVER }, { z: zBase - 0.008 });
  paintSurface(pb, gableRight, formPlane({ pitch: 35, yaw: -28 }), { ramp: r.roof, body: 1, occ: OCC_COVER }, { z: zBase - 0.008 });
  // Attic mini window inside gable
  pb.brush({ z: zBase - 0.009, occ: 0, emis: S.litWindows ? 105 : 0 });
  pb.rect(gx - 3, ry + 18, 6, 6, S.outline);
  pb.rect(gx - 2, ry + 19, 4, 4, S.litWindows ? r.lamp[2] : r.water[2]);

  // Roof ridge cap beam + outline
  pb.brush({ z: zBase - 0.01, occ: 0, emis: 0, nx: 0, ny: -0.6 });
  pb.rect(rx + 10, ry - 1, w - 20, 3, r.roof[4]);
  pb.rect(rx + 10, ry - 2, w - 20, 1, S.outline);
  pb.rect(rx, ry + hRoof, w, 2, S.outline);
  outlineRect(pb, wx - 1, wy + 1, ww + 2, hWall - 1, S.outline, zBase + 0.011);

  // Stone Chimney + wispy pixel smoke puffs
  const chx = rx + w - 24, chy = ry - 8;
  paintSurface(pb,
    shapeRect(chx, chy, 11, 16),
    formBevel(shapeRect(chx, chy, 11, 16), { width: 2, profile: 'bevel', tilt: 0.45 }),
    { ramp: r.cobble, body: 2, pattern: patternOf('courses', { cell: [6, 4], seed: 41 }), occ: OCC_CAST, seed: 41 },
    { z: zBase - 0.012 });
  outlineRect(pb, chx - 1, chy - 1, 13, 18, S.outline, zBase - 0.013);
  pb.brush({ z: zBase - 0.014, occ: 0, emis: 0 });
  pb.rect(chx - 1, chy, 13, 3, r.cobble[4]);
  // Cozy smoke puffs drifting up-right
  pb.brush({ z: zBase - 0.015, occ: 0, emis: 0, mat: { unlit: true } });
  pb.ellipse(chx + 6, chy - 4, 4, 3, 0xe8e4dc);
  pb.ellipse(chx + 10, chy - 9, 5, 3, 0xf2eee8);
  pb.ellipse(chx + 14, chy - 14, 3, 2, 0xd8d4cc);

  // Cozy Wooden Barrel beside the cottage porch
  const bx = wx - 8, by = wy + hWall - 13;
  paintSurface(pb,
    shapeEllipse(bx + 5, by + 6, 5, 7),
    formRound({ of: 'cylinder', box: [bx, by, 10, 14], bands: 3, tilt: [0.65, -0.4] }),
    { ramp: r.wood, body: 2, pattern: patternOf('boards', { cell: [3, 14], seed: 43 }), occ: OCC_CAST, seed: 43 },
    { z: zBase + 0.005 });
  pb.brush({ z: zBase + 0.004, occ: 0, emis: 0 });
  pb.rect(bx + 1, by + 4, 8, 1, S.outline);
  pb.rect(bx + 1, by + 9, 8, 1, S.outline);

  // Red Mailbox (for M5 Kairosoft / GBA!)
  if (S.mailbox) {
    const mx = wx + ww + 4, my = wy + hWall - 11;
    pb.brush({ z: zBase + 0.004, occ: OCC_CAST, emis: 0 });
    pb.rect(mx + 2, my + 4, 2, 8, r.wood[2]);
    pb.rect(mx, my, 7, 5, r.roof[2]);
    pb.rect(mx + 1, my + 1, 5, 2, r.roof[3]);
    outlineRect(pb, mx - 1, my - 1, 9, 7, S.outline, zBase + 0.003);
  }
}

/**
 * Paint a Striped Awning Market Stall (Stardew / Kairosoft outdoor market booth)
 * @param {any} pb @param {number} x @param {number} y @param {import('./styles.js').StylePreset} S
 * @param {{ alt?: boolean, z?: number }} [opts]
 */
export function paintMarketStall(pb, x, y, S, opts = {}) {
  const zBase = opts.z ?? (Z.SURFACE - 0.06);
  const r = S.ramps;
  const awnRamp = opts.alt ? r.awning2 : r.awning1;
  const w = 52, h = 42;

  // Ground shadow base
  pb.brush({ z: zBase + 0.04, occ: 0, emis: 0 });
  pb.rect(x + 1, y + h - 2, w - 2, 3, S.outline);

  // Wooden booth posts (left & right)
  for (const px of [x + 3, x + w - 7]) {
    paintSurface(pb,
      shapeRect(px, y + 14, 4, h - 15),
      formRound({ of: 'cylinder', box: [px, y + 14, 4, h - 15], bands: 3 }),
      { ramp: r.wood, body: 2, occ: OCC_CAST },
      { z: zBase + 0.01 });
  }

  // Wooden counter front + counter top
  paintSurface(pb,
    shapeRect(x + 2, y + 27, w - 4, 13),
    formFlat({ origin: [x + 2, y + 27] }),
    { ramp: r.wood, body: 2, pattern: patternOf('boards', { cell: [14, 4], seed: 51 }), occ: OCC_CAST, seed: 51 },
    { z: zBase + 0.008 });
  paintSurface(pb,
    shapeRect(x + 1, y + 24, w - 2, 4),
    formPlane({ origin: [x + 1, y + 24], pitch: 55 }),
    { ramp: r.wood, body: 3, occ: 0 },
    { z: zBase + 0.006 });
  outlineRect(pb, x + 1, y + 24, w - 2, 16, S.outline, zBase + 0.005);

  // Produce display baskets on counter (apples, carrots, bread, flowers)
  const items = [
    { ox: 6, col: r.crop1[2], hi: r.crop1[3] },
    { ox: 18, col: r.crop2[2], hi: r.crop2[3] },
    { ox: 30, col: r.crop3[2], hi: r.crop3[3] },
    { ox: 40, col: r.foliage[3], hi: r.crop1[3] },
  ];
  for (const it of items) {
    pb.brush({ z: zBase + 0.004, occ: 0, emis: 0 });
    pb.rect(x + it.ox, y + 20, 9, 5, r.wood[1]);
    pb.rect(x + it.ox + 1, y + 19, 7, 4, it.col);
    pb.rect(x + it.ox + 2, y + 19, 3, 2, it.hi);
  }

  // Striped Pitched Fabric Awning (formPlane + OCC_COVER shadow!)
  const stripeCount = 7;
  const sw = Math.floor(w / stripeCount);
  for (let i = 0; i < stripeCount; i++) {
    const sx = x + i * sw;
    const cw = i === stripeCount - 1 ? (x + w - sx) : sw;
    const isLight = i % 2 === 1;
    const body = isLight ? awnRamp.length - 1 : 2;
    paintSurface(pb,
      shapeRect(sx, y, cw, 16),
      formPlane({ origin: [sx, y], pitch: 46, depth: 4 }),
      { ramp: awnRamp, body, occ: OCC_COVER, wear: 0.08, seed: 55 + i },
      { z: zBase - 0.002 });
    // Scalloped hanging valance tooth
    pb.brush({ z: zBase - 0.003, occ: 0, emis: 0, nx: 0, ny: 0.3 });
    pb.rect(sx, y + 16, cw, 3, awnRamp[Math.max(0, body - 1)]);
    pb.rect(sx + 1, y + 19, Math.max(1, cw - 2), 1, S.outline);
  }
  outlineRect(pb, x - 1, y - 1, w + 2, 18, S.outline, zBase - 0.004);

  // Warm glowing fairy lights strung under the awning (for M3 & M4!)
  if (S.fairyLights) {
    for (let fx = x + 5; fx <= x + w - 6; fx += 7) {
      const sag = Math.round(Math.sin(((fx - x) / w) * Math.PI) * 2);
      pb.brush({ z: zBase - 0.005, occ: 0, emis: 125, nx: 0, ny: 0 });
      pb.rect(fx, y + 18 + sag, 2, 2, r.lamp[3]);
    }
  }
}

/**
 * Paint a lush layered Stardew Tree (Oak, Sakura, Autumn Maple, Moonlit Pine, or Round GBA)
 * Uses formRound dome + formRelief clumps + OCC_CAST so pixelcore computes real 3D foliage lighting!
 * @param {any} pb @param {number} cx @param {number} baseY @param {import('./styles.js').StylePreset} S
 * @param {{ seed?: number, alt?: boolean, z?: number, scale?: number }} [opts]
 */
export function paintTree(pb, cx, baseY, S, opts = {}) {
  const seed = opts.seed ?? 101;
  const zBase = opts.z ?? (Z.SURFACE - 0.10);
  const sc = opts.scale ?? 1;
  const r = S.ramps;
  const leafRamp = opts.alt ? r.foliage2 : r.foliage;

  // Ground root shadow ellipse
  pb.brush({ z: zBase + 0.08, occ: 0, emis: 0 });
  pb.ellipse(cx, baseY + 1, Math.round(13 * sc), Math.round(5 * sc), S.outline);

  // Trunk (cylinder normal + bark grain)
  const tw = Math.max(6, Math.round(9 * sc)), th = Math.round(18 * sc);
  const tx = Math.round(cx - tw / 2), ty = baseY - th;
  paintSurface(pb,
    shapeRect(tx, ty, tw, th),
    formRound({ of: 'cylinder', box: [tx, ty, tw, th], bands: 3, tilt: [0.65, -0.45] }),
    { ramp: r.wood, body: 2, pattern: patternOf('grain', { cell: [4, 12], seed }), occ: OCC_CAST, seed },
    { z: zBase + 0.02 });
  // Flared roots
  pb.brush({ z: zBase + 0.019, occ: 0, emis: 0 });
  pb.rect(tx - 2, baseY - 3, tw + 4, 3, r.wood[1]);
  outlineRect(pb, tx - 1, ty, tw + 2, th, S.outline, zBase + 0.018);

  // Canopy lobes (lush organic Stardew foliage — NO black ring halo!)
  const cy = baseY - Math.round(26 * sc);

  // Deep shaded under-canopy volume (gives lush 3D Stardew tree depth without thick black halo)
  const underLobes = [
    { ox: -10, oy: 7, rx: 11, ry: 8 },
    { ox: 10, oy: 7, rx: 11, ry: 8 },
    { ox: 0, oy: 9, rx: 14, ry: 8 },
  ];
  for (let i = 0; i < underLobes.length; i++) {
    const U = underLobes[i];
    const ux = Math.round(cx + U.ox * sc), uy = Math.round(cy + U.oy * sc);
    const urx = Math.round(U.rx * sc), ury = Math.round(U.ry * sc);
    const sh = shapeEdge(shapeEllipse(ux, uy, urx, ury), { amount: 2, seed: seed + 40 + i });
    const fm = formRound({ of: 'dome', box: [ux - urx, uy - ury, urx * 2, ury * 2], bands: 3, tilt: [0.4, -0.5] });
    paintSurface(pb, sh, fm, {
      ramp: leafRamp, body: 1, pattern: patternOf('clumps', { cell: [6, 5], seed: seed + 40 + i }),
      occ: OCC_CAST, wear: 0.15, seed: seed + 40 + i,
    }, { z: zBase + 0.008, origin: [ux - urx, uy - ury] });
  }

  // Main overlapping sculpted foliage domes (formRound dome + leafy clumps!)
  const lobes = [
    { ox: -9, oy: 2, rx: 12, ry: 10, body: 2, dz: 0.003 },
    { ox: 9, oy: 2, rx: 12, ry: 10, body: 2, dz: 0.003 },
    { ox: 0, oy: -2, rx: 17, ry: 14, body: 3, dz: 0.000 },
    { ox: -6, oy: -7, rx: 10, ry: 8, body: 3, dz: -0.003 },
    { ox: 6, oy: -6, rx: 10, ry: 8, body: 3, dz: -0.003 },
    { ox: 0, oy: -10, rx: 9, ry: 6, body: 4, dz: -0.005 },
  ];
  for (let i = 0; i < lobes.length; i++) {
    const L = lobes[i];
    const lx = Math.round(cx + L.ox * sc), ly = Math.round(cy + L.oy * sc);
    const lrx = Math.round(L.rx * sc), lry = Math.round(L.ry * sc);
    const sh = shapeEdge(shapeEllipse(lx, ly, lrx, lry), { amount: 2, seed: seed + i * 7 });
    const fm = formRound({ of: 'dome', box: [lx - lrx, ly - lry, lrx * 2, lry * 2], bands: 4, tilt: [0.75, -0.45] });
    paintSurface(pb, sh, fm, {
      ramp: leafRamp,
      body: L.body,
      pattern: patternOf('clumps', { cell: [6, 5], seed: seed + i * 13 }),
      occ: OCC_CAST,
      wear: 0.20,
      seed: seed + i * 13,
    }, { z: zBase + L.dz, origin: [lx - lrx, ly - lry] });
  }

  // Fallen sakura petals or autumn leaves beneath the tree!
  if (S.petals || S.treeKind === 'autumn') {
    pb.brush({ z: Z.SURFACE - 0.008, occ: 0, emis: 0 });
    for (let k = 0; k < 10; k++) {
      const px = cx + Math.round((hash2(k, seed) - 0.5) * 40);
      const py = baseY + 2 + Math.round((hash2(seed, k + 3) - 0.3) * 14);
      pb.rect(px, py, 2, 1, leafRamp[leafRamp.length - 2]);
    }
  }
}

/**
 * Paint a Tiered Cobblestone Plaza Fountain (used in M2, M3, M4)
 */
export function paintFountain(pb, cx, cy, S, zBase = Z.SURFACE - 0.05) {
  const r = S.ramps;
  // Crisp outer stone rim (tight 1px base shadow, no thick ring!)
  pb.brush({ z: zBase + 0.016, occ: 0, emis: 0 });
  pb.ellipse(cx, cy + 2, 22, 14, S.outline);
  paintSurface(pb,
    shapeEllipse(cx, cy, 21, 13),
    formRound({ of: 'dome', box: [cx - 21, cy - 13, 42, 26], bands: 3, tilt: [0.55, -0.3] }),
    { ramp: r.cobble, body: 3, pattern: patternOf('courses', { cell: [8, 5], seed: 71 }), occ: OCC_CAST, seed: 71 },
    { z: zBase + 0.01 });

  // Crystal Water basin (painted NEARER than stone rim relief so water always shows crisply!)
  paintSurface(pb,
    shapeEllipse(cx, cy - 1, 16, 9),
    formFlat({ origin: [cx - 16, cy - 10] }),
    { ramp: r.water, body: 2, pattern: patternOf('streaks', { cell: [14, 3], seed: 73 }), occ: 0, light: { gloss: 0.55, receive: 0.82 }, seed: 73 },
    { z: zBase - 0.004 });

  // Center stone pedestal + upper bowl
  paintSurface(pb,
    shapeRect(cx - 4, cy - 12, 8, 12),
    formRound({ of: 'cylinder', box: [cx - 4, cy - 12, 8, 12], bands: 3 }),
    { ramp: r.cobble, body: 3, occ: OCC_CAST },
    { z: zBase - 0.008 });
  paintSurface(pb,
    shapeEllipse(cx, cy - 12, 9, 5),
    formRound({ of: 'dome', box: [cx - 9, cy - 17, 18, 10], bands: 3 }),
    { ramp: r.cobble, body: 4, occ: OCC_CAST },
    { z: zBase - 0.011 });

  // Sparkling water spray arcs + basin ripples
  pb.brush({ z: zBase - 0.015, occ: 0, emis: S.litLanterns ? 40 : 0 });
  pb.rect(cx - 1, cy - 22, 2, 9, 0xf2f8ff);
  pb.rect(cx - 4, cy - 19, 2, 3, 0xd8f0ff);
  pb.rect(cx + 3, cy - 19, 2, 3, 0xd8f0ff);
  pb.rect(cx - 6, cy - 15, 2, 4, r.water[4]);
  pb.rect(cx + 5, cy - 15, 2, 4, r.water[4]);
  pb.rect(cx - 10, cy + 1, 6, 1, r.water[4]);
  pb.rect(cx + 5, cy + 2, 5, 1, r.water[4]);
}

/**
 * Paint a Wrought-Iron Street Lantern (emissive glowing head when S.litLanterns is true!)
 */
export function paintLantern(pb, cx, baseY, S, zBase = Z.SURFACE - 0.07) {
  const r = S.ramps;
  // Base plinth
  pb.brush({ z: zBase + 0.01, occ: OCC_CAST, emis: 0 });
  pb.rect(cx - 3, baseY - 3, 6, 4, S.outline);
  pb.rect(cx - 2, baseY - 2, 4, 2, r.lamp[1]);
  // Pole
  pb.rect(cx - 1, baseY - 24, 2, 22, S.outline);
  pb.rect(cx, baseY - 24, 1, 22, r.lamp[1]);
  // Lantern cap
  pb.rect(cx - 4, baseY - 31, 8, 2, S.outline);
  pb.rect(cx - 3, baseY - 32, 6, 1, r.lamp[1]);
  // Lantern glass body
  pb.brush({ z: zBase - 0.002, occ: 0, emis: S.litLanterns ? 128 : 0, nx: 0, ny: 0 });
  pb.rect(cx - 3, baseY - 29, 6, 6, S.outline);
  pb.rect(cx - 2, baseY - 28, 4, 4, S.litLanterns ? r.lamp[3] : r.water[4]);
}

/**
 * Paint a single Stardew Crop sprite (turnip / carrot / pumpkin / wheat)
 */
export function paintCrop(pb, cx, cy, kind, S, zBase = Z.SURFACE - 0.03) {
  const r = S.ramps;
  if (kind === 1) {
    // Turnip / Strawberry / Pumpkin / Cabbage
    pb.brush({ z: zBase, occ: 0, emis: 0 });
    pb.ellipse(cx, cy + 1, 5, 4, S.outline);
    pb.ellipse(cx, cy + 1, 4, 3, r.crop1[1]);
    pb.ellipse(cx - 1, cy, 3, 2, r.crop1[2]);
    pb.rect(cx - 2, cy - 1, 2, 1, r.crop1[3]);
    // Leafy green crown
    pb.rect(cx - 2, cy - 5, 5, 3, r.foliage[2]);
    pb.rect(cx - 1, cy - 6, 3, 2, r.foliage[3]);
  } else if (kind === 2) {
    // Carrot / Lavender / Moonberry
    pb.brush({ z: zBase, occ: 0, emis: 0 });
    pb.rect(cx - 3, cy - 1, 6, 6, S.outline);
    pb.rect(cx - 2, cy, 4, 4, r.crop2[2]);
    pb.rect(cx - 1, cy, 2, 2, r.crop2[3]);
    pb.rect(cx - 3, cy - 5, 6, 4, r.foliage[2]);
    pb.rect(cx - 2, cy - 6, 4, 2, r.foliage[3]);
  } else {
    // Tall Golden Wheat sheaf
    pb.brush({ z: zBase, occ: 0, emis: 0 });
    for (const ox of [-3, 0, 3]) {
      pb.rect(cx + ox, cy - 5, 2, 10, r.crop3[1]);
      pb.rect(cx + ox, cy - 6, 2, 5, r.crop3[2]);
      pb.rect(cx + ox, cy - 6, 1, 2, r.crop3[3]);
    }
  }
}

/**
 * Paint a Fenced Farm Plot with furrowed soil (formRidged), plump crops, and optional harvest sparkles ✦
 */
export function paintFarmPlot(pb, x, y, w, h, S, zBase = Z.SURFACE - 0.02) {
  const r = S.ramps;
  // Tilled furrowed soil bed (formRidged horizontal furrows!)
  const soilShape = shapeRect(x + 6, y + 6, w - 12, h - 12);
  const soilForm = formRidged(formFlat({ origin: [x + 6, y + 6] }), { along: 'v', period: 5, profile: 'round', depth: 2, tilt: 0.4 });
  paintSurface(pb, soilShape, soilForm, {
    ramp: r.soil, body: 2, pattern: patternOf('clumps', { cell: [6, 5], seed: 83 }), occ: 0, wear: 0.2, seed: 83,
  }, { z: zBase + 0.015 });
  outlineRect(pb, x + 5, y + 5, w - 10, h - 10, S.outline, zBase + 0.014);

  // Fence perimeter (gap in top-right for garden gate!)
  const isPicket = S.fenceKind === 'picket';
  const drawPost = (px, py) => {
    pb.brush({ z: zBase - 0.01, occ: OCC_CAST, emis: 0 });
    pb.rect(px - 1, py - 1, 5, 10, S.outline);
    pb.rect(px, py, 3, 8, r.fence[isPicket ? 3 : 2]);
    pb.rect(px, py, 3, 2, r.fence[r.fence.length - 1]);
  };
  const drawRail = (rx0, ry0, rw) => {
    pb.brush({ z: zBase - 0.008, occ: 0, emis: 0 });
    pb.rect(rx0, ry0 + 2, rw, 2, r.fence[2]);
    pb.rect(rx0, ry0 + 5, rw, 2, r.fence[1]);
  };
  // Top fence with gate gap
  drawRail(x, y, w - 34);
  for (let px = x; px <= x + w - 36; px += 10) drawPost(px, y);
  drawPost(x + w - 4, y);
  // Bottom fence
  drawRail(x, y + h - 8, w);
  for (let px = x; px <= x + w - 4; px += 10) drawPost(px, y + h - 8);
  // Left & Right fences
  for (let py = y + 8; py < y + h - 8; py += 10) {
    drawPost(x, py);
    drawPost(x + w - 4, py);
  }

  // 3 Columns of Crops (Turnip/Pumpkin, Carrot/Lavender, Golden Wheat)
  const cols = 7, rows = 3;
  const gx0 = x + 16, gy0 = y + 16;
  const stepX = Math.floor((w - 30) / cols), stepY = Math.floor((h - 26) / rows);
  for (let row = 0; row < rows; row++) {
    for (let col = 0; col < cols; col++) {
      const kind = col < 2 ? 1 : col < 4 ? 2 : 3;
      const cx = gx0 + col * stepX + 4;
      const cy = gy0 + row * stepY + 4;
      paintCrop(pb, cx, cy, kind, S, zBase - 0.004);
      if (S.sparkles && ((row + col) % 3 === 0)) {
        paintSparkle(pb, cx + 5, cy - 6, zBase - 0.015);
      }
    }
  }
}

/**
 * Paint a Cozy Wooden or Stone Bridge across the creek
 */
export function paintBridge(pb, x, y, w, h, S, zBase = Z.SURFACE - 0.025) {
  const r = S.ramps;
  const ramp = S.bridgeStone ? r.cobble : r.wood;
  const pat = S.bridgeStone ? 'courses' : 'boards';
  paintSurface(pb,
    shapeRect(x, y, w, h),
    formBevel(shapeRect(x, y, w, h), { width: 2, profile: 'bevel', tilt: 0.45 }),
    { ramp, body: 3, pattern: patternOf(pat, { cell: [6, 12], seed: 91 }), occ: 0, seed: 91 },
    { z: zBase });
  outlineRect(pb, x - 1, y - 1, w + 2, h + 2, S.outline, zBase - 0.002);
  // Bridge side railings
  for (const ry of [y - 2, y + h - 3]) {
    pb.brush({ z: zBase - 0.005, occ: OCC_CAST, emis: 0 });
    pb.rect(x, ry, w, 3, ramp[2]);
    pb.rect(x, ry - 1, w, 1, S.outline);
    for (let px = x + 2; px < x + w; px += 12) {
      pb.rect(px, ry - 3, 3, 6, ramp[3]);
      outlineRect(pb, px - 1, ry - 4, 5, 8, S.outline, zBase - 0.006);
    }
  }
}

/**
 * Create a Cute Chibi Stardew Villager using pixelcore's createBiped (with optional straw hat!)
 * @param {import('./styles.js').StylePreset} S @param {{ H?: number, altCloth?: boolean, strawHat?: boolean, key?: [number, number] }} [opts]
 */
export function makeStardewVillager(S, opts = {}) {
  const r = S.ramps;
  const H = opts.H ?? 24;
  const hatRamp = r.crop3;
  return createBiped({
    H,
    head: 0.37,
    build: 1.05,
    skin: r.skin,
    top: opts.altCloth ? r.cloth2 : r.cloth1,
    legs: r.wood,
    shoes: r.fence,
    hair: r.wood,
    over: opts.altCloth ? r.awning1 : r.awning2,
    outline: S.outline,
    belt: true,
    face: H >= 34,
    light: opts.key ?? [-0.5, -0.85],
    z: Z.ACTOR,
    parts: opts.strawHat ? { hat: { ramp: hatRamp, layer: 'head' } } : undefined,
    add: opts.strawHat ? (fig, J, layer) => {
      if (layer !== 'head' || !J.head) return;
      const hx = Math.round(J.head.x), hy = Math.round(J.head.y - Math.max(3, Math.round(H * 0.14)));
      const bw = Math.max(10, Math.round(H * 0.42)), bh = Math.max(3, Math.round(H * 0.11));
      // Wide straw farmer hat brim + dome crown
      fig.ellipse('hat', hx, hy + 1, bw * 0.5, bh * 0.55);
      fig.ellipse('hat', hx, hy - Math.max(2, Math.round(H * 0.06)), bw * 0.30, bh * 0.85);
    } : undefined,
  });
}

/**
 * Paint the full 480×270 Stardew Village & Market scene onto the play layer PixelBuf
 * @param {any} pb @param {number} W @param {number} H @param {import('./styles.js').StylePreset} S
 */
export function paintVillageWorld(pb, W, H, S) {
  const r = S.ramps;
  const zG = Z.SURFACE;

  // 1. Calm Lush Meadow Grass Ground (70% calm per pixelcore Law 5 — soft subtle meadow tones, no noisy stone cracks!)
  paintSurface(pb,
    shapeRect(0, 0, W, H),
    formFlat({ origin: [0, 0] }),
    { ramp: r.grass, body: 2, pattern: null, occ: 0, wear: { amount: 0.14, step: 1, run: 6, cluster: 4 }, seed: 101 },
    { z: zG });
  // Gentle organic meadow grass patches + crisp Stardew grass blades & tiny wildflowers
  pb.brush({ z: zG - 0.001, occ: 0, emis: 0 });
  for (let i = 0; i < 36; i++) {
    const px = 6 + Math.floor(hash2(i, 31) * (W - 12));
    const py = 10 + Math.floor(hash2(43, i) * (H - 20));
    pb.ellipse(px, py, 9 + (i % 6), 5 + (i % 4), i % 2 === 0 ? r.grass[3] : r.grass[1]);
  }
  pb.brush({ z: zG - 0.002, occ: 0, emis: 0 });
  for (let i = 0; i < 85; i++) {
    const fx = 8 + Math.floor(hash2(i, 7) * (W - 16));
    const fy = 12 + Math.floor(hash2(19, i) * (H - 24));
    if (i % 3 !== 0) {
      // Crisp 3-blade Stardew grass tuft
      pb.rect(fx, fy, 1, 2, r.grass[1]);
      pb.rect(fx + 2, fy - 1, 1, 3, r.grass[3]);
      pb.rect(fx + 4, fy, 1, 2, r.grass[1]);
    } else {
      // Tiny colorful wildflower
      const fCol = i % 2 === 0 ? r.crop1[3] : r.crop3[3];
      pb.rect(fx, fy, 2, 2, fCol);
      pb.rect(fx, fy + 2, 2, 1, r.foliage[2]);
    }
  }

  // 2. Winding Sunlit Ochre Dirt Road (calm sandy path with warm pebble flecks & grassy edge!)
  const mainRoadH = shapeEdge(shapeRect(120, 126, 250, 26), { amount: 2, seed: 201 });
  const mainRoadV = shapeEdge(shapeRect(204, 14, 28, 250), { amount: 2, seed: 202 });
  const housePath = shapeEdge(shapeRect(74, 108, 60, 26), { amount: 2, seed: 203 });
  const roadShape = shapeOp(mainRoadH, shapeOp(mainRoadV, housePath, 'or'), 'or');
  // Subtle dirt border edge
  const roadBorder = shapeEdge(shapeOp(shapeRect(119, 125, 252, 28), shapeOp(shapeRect(203, 13, 30, 252), shapeRect(73, 107, 62, 28), 'or'), 'or'), { amount: 2, seed: 201 });
  paintSurface(pb, roadBorder, formFlat({ origin: [0, 0] }), {
    ramp: r.dirt, body: 1, pattern: null, occ: 0, seed: 204,
  }, { z: zG - 0.003 });
  paintSurface(pb, roadShape, formFlat({ origin: [0, 0] }), {
    ramp: r.dirt, body: 2, pattern: null, occ: 0, wear: { amount: 0.16, step: 1, run: 4, cluster: 3 }, seed: 205,
  }, { z: zG - 0.004 });

  // 3. Village Market Plaza (Cobblestone / Fountain / Kairosoft Checker)
  const px0 = 236, py0 = 64, pw = 132, ph = 114;
  const plazaShape = shapeEdge(shapeRect(px0, py0, pw, ph), { amount: 1, seed: 211 });
  const plazaPat = S.plazaKind === 'checker'
    ? patternOf('tiles', { cell: [12, 12], seed: 213 })
    : patternOf('courses', { cell: [10, 7], seed: 213 });
  paintSurface(pb, plazaShape, formBevel(plazaShape, { width: 2, profile: 'bevel', tilt: 0.3 }), {
    ramp: r.cobble, body: 2, pattern: plazaPat, occ: 0, wear: 0.18, seed: 213,
  }, { z: zG - 0.006 });

  // 4. Sparkling Curved Brook on the East side (with mossy stone banks, gloss & reeds!)
  const creekPts = [];
  for (let y = -4; y <= H + 4; y += 12) {
    const cx = 414 + Math.round(Math.sin(y * 0.028) * 18);
    creekPts.push([cx - 24, y]);
  }
  for (let y = H + 4; y >= -4; y -= 12) {
    const cx = 414 + Math.round(Math.sin(y * 0.028) * 18);
    creekPts.push([cx + 24, y]);
  }
  const creekBankPts = creekPts.map(([x, y], idx) => [idx < creekPts.length / 2 ? x - 4 : x + 4, y]);
  // Stone/earth river bank
  paintSurface(pb, shapePoly(creekBankPts), formFlat({ origin: [380, 0] }), {
    ramp: r.dirt, body: 1, pattern: patternOf('courses', { cell: [8, 6], seed: 221 }), occ: 0, seed: 221,
  }, { z: zG - 0.007 });
  // Glossy water surface
  paintSurface(pb, shapePoly(creekPts), formFlat({ origin: [380, 0] }), {
    ramp: r.water, body: 2, pattern: patternOf('streaks', { cell: [18, 4], seed: 223 }), occ: 0,
    light: { gloss: 0.65, receive: 0.92 }, seed: 223,
  }, { z: zG - 0.009 });
  // Water sparkles, lily pads, river rocks & cattail reeds
  pb.brush({ z: zG - 0.011, occ: 0, emis: 0 });
  for (let wy = 24; wy < H - 16; wy += 26) {
    if (wy > 120 && wy < 164) continue; // skip under bridge
    const cx = 414 + Math.round(Math.sin(wy * 0.028) * 18);
    pb.rect(cx - 8, wy, 9, 1, r.water[4]);
    pb.rect(cx + 3, wy + 7, 7, 1, r.water[4]);
    // Lily pad
    pb.ellipse(cx - 6, wy + 12, 4, 3, r.foliage[2]);
    pb.rect(cx - 5, wy + 12, 2, 1, r.water[2]);
    // River pebble
    pb.ellipse(cx + 15, wy + 4, 4, 3, r.cobble[2]);
  }

  // 5. Bridge over the Creek
  paintBridge(pb, 376, 128, 66, 28, S);

  // 6. Hero Cottage (Northwest)
  paintCottage(pb, 46, 36, S);

  // 7. Fenced Farm Plot (Southwest)
  paintFarmPlot(pb, 26, 152, 166, 98, S);

  // 8. Market Stalls (2 colorful stalls around the plaza!)
  paintMarketStall(pb, 238, 44, S, { alt: false });
  paintMarketStall(pb, 310, 44, S, { alt: true });

  // 9. Plaza Centerpiece: Tiered Stone Fountain (M2/M3/M4) or Cozy Flower Planter & Bench (M1/M5)
  if (S.plazaKind === 'fountain') {
    paintFountain(pb, 302, 128, S);
  } else {
    // Cozy stone flowerbed planter with colorful blooming flowers (painted at z - 0.06 so flowers beat bevel relief!)
    paintSurface(pb, shapeRect(286, 114, 32, 20), formBevel(shapeRect(286, 114, 32, 20), { width: 2, profile: 'bevel' }), {
      ramp: r.cobble, body: 3, occ: OCC_CAST,
    }, { z: Z.SURFACE - 0.04 });
    outlineRect(pb, 285, 113, 34, 22, S.outline, Z.SURFACE - 0.042);
    pb.brush({ z: Z.SURFACE - 0.06, occ: 0, emis: 0 });
    pb.rect(289, 117, 26, 14, r.soil[1]);
    pb.rect(290, 118, 24, 12, r.foliage[2]);
    // Blooming pixel tulips & marigolds
    for (const [fx, fy, col] of [[292, 119, r.crop1[3]], [298, 121, r.crop3[3]], [304, 119, r.crop2[2]], [309, 122, r.crop1[3]], [294, 125, r.crop2[3]], [302, 126, r.crop3[3]]]) {
      pb.rect(fx, fy, 3, 3, col);
      pb.rect(fx + 1, fy + 1, 1, 1, 0xffffff);
    }
  }

  // 10. Wrought-Iron Street Lanterns (4 framing the plaza!)
  paintLantern(pb, 244, 110, S);
  paintLantern(pb, 356, 110, S);
  paintLantern(pb, 244, 174, S);
  paintLantern(pb, 356, 174, S);

  // 11. Layered Stardew Trees framing the village (Oak / Sakura / Autumn / Night / GBA)
  paintTree(pb, 22, 76, S, { seed: 301, alt: true, scale: 0.92 });
  paintTree(pb, 168, 86, S, { seed: 302, alt: false, scale: 1.05 });
  paintTree(pb, 24, 134, S, { seed: 303, alt: false, scale: 0.88 });
  paintTree(pb, 224, 232, S, { seed: 304, alt: false, scale: 1.02 });
  paintTree(pb, 344, 244, S, { seed: 305, alt: true, scale: 0.96 });
  paintTree(pb, 464, 86, S, { seed: 306, alt: false, scale: 0.95 });
  paintTree(pb, 464, 226, S, { seed: 307, alt: true, scale: 1.0 });

  // 12. Floating Fireflies (for M3 Golden Hour & M4 Night Market!)
  if (S.fireflies) {
    pb.brush({ z: Z.SURFACE - 0.14, occ: 0, emis: 128, mat: { unlit: true } });
    const ff = [[268, 112], [334, 146], [190, 124], [396, 98], [422, 186], [128, 172], [292, 168], [368, 72]];
    for (const [fx, fy] of ff) {
      pb.rect(fx, fy, 2, 2, r.lamp[3]);
    }
  }

  // 13. Real pixelcore Contact & Crevice Occlusion Bake!
  bakeOcclusion(pb, { reach: 3, gap: 4, contact: 0.85, crevice: 0.55, levels: 2 });
}
