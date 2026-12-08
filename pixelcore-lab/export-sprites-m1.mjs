// @ts-check
// Generates crisp true-alpha PNG sprites for Roblox upload (Turnip M1 + Stepped Pixel Lantern Glow)
// using pixelcore's built-in PNG encoder (zero external dependencies).
import { encodePNG } from '../.agents/skills/pixelcore/scripts/lib/png.mjs';
import fs from 'node:fs';
import path from 'node:path';

const writePng = (file, img) => fs.writeFileSync(file, encodePNG(img));

const outDir = path.resolve('shots');
fs.mkdirSync(outDir, { recursive: true });

/** Helper to draw filled rect on RGBA Uint8Array */
function fillRect(buf, w, h, x0, y0, rw, rh, r, g, b, a = 255) {
  for (let y = y0; y < y0 + rh; y++) {
    for (let x = x0; x < x0 + rw; x++) {
      if (x < 0 || y < 0 || x >= w || y >= h) continue;
      const i = (y * w + x) * 4;
      buf[i] = r; buf[i + 1] = g; buf[i + 2] = b; buf[i + 3] = a;
    }
  }
}

function hex(v) { return [(v >> 16) & 255, (v >> 8) & 255, v & 255]; }

// 1. Plump M1 Stardew Turnip (24x24, true transparent alpha!)
{
  const W = 24, H = 24;
  const rgba = new Uint8Array(W * H * 4);
  const put = (x, y, c, a = 255) => { const [r, g, b] = hex(c); fillRect(rgba, W, H, x, y, 1, 1, r, g, b, a); };
  const rect = (x, y, rw, rh, c, a = 255) => { const [r, g, b] = hex(c); fillRect(rgba, W, H, x, y, rw, rh, r, g, b, a); };

  const OUT = 0x2b190f;
  const L_DARK = 0x24461d, L_MID = 0x56913d, L_HI = 0x9cd16f;
  const B_SH = 0x99798e, B_MID = 0xc9b0c2, B_HI = 0xeedce8, B_PURE = 0xffffff;

  // Ground shadow ellipse (soft translucent dark brown)
  fillRect(rgba, W, H, 6, 20, 12, 2, 43, 25, 15, 110);
  fillRect(rgba, W, H, 8, 21, 8, 1, 43, 25, 15, 130);

  // Leafy Stardew crown
  rect(10, 2, 4, 2, OUT);
  rect(7, 4, 10, 4, OUT);
  rect(8, 5, 8, 3, L_DARK);
  rect(9, 4, 6, 3, L_MID);
  rect(10, 3, 4, 2, L_HI);
  put(8, 5, L_HI); put(15, 5, L_MID);
  rect(11, 7, 2, 2, L_MID);

  // Plump Turnip bulb outline
  rect(7, 9, 10, 1, OUT);
  rect(5, 10, 14, 2, OUT);
  rect(4, 12, 16, 5, OUT);
  rect(5, 17, 14, 2, OUT);
  rect(7, 19, 10, 1, OUT);
  rect(10, 20, 4, 1, OUT); // root tip

  // Bulb shaded lavender-white gradient
  rect(7, 10, 10, 9, B_SH);
  rect(6, 11, 12, 7, B_MID);
  rect(5, 12, 14, 5, B_MID);
  rect(6, 11, 10, 6, B_HI);
  rect(7, 10, 8, 3, B_HI);
  // Crisp highlight crescent
  rect(7, 11, 4, 2, B_PURE);
  rect(6, 13, 2, 2, B_PURE);
  // Root tail highlight
  rect(11, 19, 2, 1, B_MID);
  // Purple-pink collar band under leaves (authentic Stardew turnip!)
  rect(8, 10, 8, 2, 0xc77da8);
  rect(9, 10, 5, 1, 0xe8a8cb);

  writePng(path.join(outDir, 'turnip_m1.png'), { width: W, height: H, data: rgba });
}

// 2. Stepped Pixel-Art Warm Lantern Glow (64x64, true transparent alpha!)
{
  const S = 64, half = S / 2;
  const rgba = new Uint8Array(S * S * 4);
  for (let y = 0; y < S; y++) {
    for (let x = 0; x < S; x++) {
      const dx = (x + 0.5 - half) / half;
      const dy = (y + 0.5 - half) / half;
      const d = Math.hypot(dx, dy);
      if (d < 1.0) {
        let r = 255, g = 212, b = 118, a = 0;
        if (d < 0.22) { r = 255; g = 246; b = 198; a = 158; }
        else if (d < 0.48) { a = 104; }
        else if (d < 0.74) { a = 54; }
        else { a = 22; }
        const i = (y * S + x) * 4;
        rgba[i] = r; rgba[i + 1] = g; rgba[i + 2] = b; rgba[i + 3] = a;
      }
    }
  }
  writePng(path.join(outDir, 'lantern_glow_m1.png'), { width: S, height: S, data: rgba });
}

console.log('Generated shots/turnip_m1.png (24x24) and shots/lantern_glow_m1.png (64x64) with true transparent alpha!');
