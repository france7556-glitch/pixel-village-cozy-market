---
title: ADR-004 M1 Classic Stardew Art Style & Pixelcore Sprite Atlas Pipeline
aliases:
  - ADR-004
  - Art Style Overhaul
  - Pixelcore Pipeline
tags:
  - pixel-village
  - adr
  - art-style
  - pixelcore
  - stardew
  - decision
updated: 2026-12-09
status: accepted
---

# 🎨 ADR-004: M1 Classic Stardew Morning Art Style & Pixelcore Sprite Atlas Pipeline

> **สถานะ:** `Accepted` (ผู้ใช้เลือก **แบบ 1 — M1 Classic Stardew Morning** เมื่อ 2026-12-09)
> **เชื่อมโยง:** [[00 - Home]] · [[02 - World Map & 8-bit Art]] · [[ADR-001 Core Design Consensus (D1-D6)]] · [[ADR-003 Kairosoft-Style Pixel UI & Cloud EditableImage Auto-Fallback]]

---

## 1. บริบท (Context)

หลังผ่าน Phase 0 และอัปเกรด UI เป็น Kairosoft Pocket-Harvest Style ([[ADR-003 Kairosoft-Style Pixel UI & Cloud EditableImage Auto-Fallback]]) ผู้ใช้ต้องการ **ยกเครื่องงานภาพของเกมทั้งแมพ** ให้สวยขึ้นระดับเกม Cozy 16-bit แท้แนว **Stardew Valley** และติดตั้งสกิล **`pixelcore` v0.2.0** (`d:\Robloxmap\.agents\skills\pixelcore\`) เป็นโรงงานผลิตงานภาพ WebGL2 Deferred 2D Lighting ภายในโปรเจกต์

หลังจากเรนเดอร์ตัวอย่าง **5 สไตล์ใหม่ (M1–M5)** และ **Asset Pack Sample #1** ด้วย `pixelcore` ผู้ใช้เลือก **M1 — Classic Stardew Morning** เพื่อนำไปลงเกมจริง

---

## 2. มติที่ตัดสินใจ (Decision)

### 2.1 ล็อกสไตล์ศิลป์หลัก: **M1 — Classic Stardew Morning**
- **โทนสี & บรรยากาศ:**
  - **หญ้าทุ่งเลี้ยงสัตว์ (Calm Meadow 70%):** เขียวอุ่นสบายตา (`#3B6326` → `#73AB4A` → `#B5DF7D`) พร้อมกอหญ้าและดอกไม้ป่าเล็กๆ (ไม่ใช้ลายพื้นรบกวนสายตา)
  - **ทางดิน & ลานตลาด:** ทางดินสีทองอุ่น (`#845C36` → `#D4A96C`) ขอบอินทรีย์ เชื่อมเข้าลานหินปูถนน (`#5A554C` → `#C3BDB0`)
  - **บ้าน & อาคาร:** หลังคากระเบื้องดินเผา (`#662719` → `#C35739` → `#F0A67C`) มีจั่วหน้าบ้าน ปล่องไฟหิน + ควันลอย ผนังไม้กระดานอบอุ่น ฐานหิน และถังไม้ข้างระเบียง
  - **ต้นไม้ & ธรรมชาติ:** ทรงพุ่มโอ๊ค/สนแบบ Multi-Lobe ไล่เฉดแสงเงา 3D (`formRound` + `clumps`) ตัดขอบสีน้ำตาลเข้มอุ่น `#2B190F` (ไม่มีเส้นดำทึบ `#000000`)
  - **น้ำ & สะพาน:** ลำธารสีฟ้าใส (`#1F597C` → `#4EA3CC` → `#B4E6F7`) สะท้อนแสง มีใบบัวและก้อนหิน พร้อมสะพานไม้กระดานและท่าตกปลา
  - **เข้าคู่กับ Day/Night เดิม:** โทนกลางวันอุ่นของ M1 รองรับการซ้อน Tint ช่วงเย็น (`Evening`), กลางคืน (`Night` + โคมไฟ `#FFD97D`), ฝนตก และรองรับการสลับ Atlas 4 ฤดูใน Update 1–3 ได้ดีที่สุด

### 2.2 สถาปัตยกรรม Asset Pipeline: **Pixelcore Bake → Roblox Cloud PNG Atlas (`rbxassetid://`)**
- ใช้ `d:\Robloxmap\pixelcore-lab\` เรนเดอร์งานภาพด้วย **`pixelcore` WebGL2 (`--gpu gl` บน Windows AMD)** ออกเป็นไฟล์ PNG คมกริบระดับ `1 art pixel = 1 pixel`:
  1. **`world_m1_west.png` (`1024×1024 px`)** — แมพ OverworldSpring ฝั่งตะวันตก 16 Chunks (`cx = 1..4, cy = 1..4`) ตรงพิกัด `OverworldSpring.luau` เป๊ะทุก Tile (`16×16 px/tile`)
  2. **`world_m1_east.png` (`256×1024 px`)** — แมพ OverworldSpring ฝั่งตะวันออก 4 Chunks (`cx = 5, cy = 1..4`)
  3. **`sprites_m1_entities.png` (`512×256 px`, Transparent Alpha PNG)** — ตัวละคร Chibi Farmer 4 ทิศ × 3 เฟรมเดิน + ผัก Turnip/พืช + โคมไฟ/ประกาย
- อัปโหลดขึ้น Roblox Asset Server ผ่าน MCP `upload_image` → ใช้ `rbxassetid://` ตรงใน `SpriteFactory.luau` ด้วย `ImageLabel` + `Enum.ResamplerMode.Pixelated` + `ImageRectOffset`/`ImageRectSize`

---

## 3. ผลลัพธ์และข้อดี (Consequences)

- **แก้ปัญหา Cloud Place `EditableImage` ถาวร 100%:** ใช้ `rbxassetid://` จริง จึงคมกริบทุกเครื่อง ทุกเซิร์ฟเวอร์ และบน Cloud Place `98744625985874` โดยไม่ต้องพึ่งการเปิด `Allow Mesh / Image APIs` (คงระบบ Fallback เดิมไว้เป็นสำรองเท่านั้น)
- **ตรงตามงบ Atlas ของ [[02 - World Map & 8-bit Art]]:** ใช้เพียง **3 Atlases** (ต่ำกว่าเพดาน 4–6 Atlases, ทุกไฟล์ ≤ `1024×1024 px`)
- **Zero Drift กับ Collision:** แผนที่ที่ Bake จาก `pixelcore` อ่านสเปกจาก `OverworldSpring.luau` โดยตรง 100% ทุกบ้าน รั้ว ถนน สะพาน ร้านค้า และแปลงปลูกจึงตรงกับ Collision และ Interactables เป๊ะทุกพิกเซล
