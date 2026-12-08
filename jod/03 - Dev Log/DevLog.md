---
title: DevLog - Pixel Village Cozy Market [2D]
aliases:
  - DevLog
  - Development Log
tags:
  - pixel-village
  - devlog
  - timeline
updated: 2026-12-09
status: active
---

# 🗓️ Development Log (DevLog)

> บันทึกไทม์ไลน์การทำงานจริงทุกก้าวของโปรเจกต์ [[00 - Home|Pixel Village: Cozy Market [2D]]] — อัปเดตจากใหม่สุดอยู่บนสุด (Reverse Chronological)

---

## 2026-12-09 (Part 6) — Phase 1 เสร็จสมบูรณ์ & ผ่าน Live Playtest (0 Errors, 60–239 FPS)

- **เป้าหมายที่ส่งมอบครบ 100% (11 โมดูล Luau `--!strict` — 6 ไฟล์ใหม่ + 5 ไฟล์อัปเดต):**
  1. **Data & Bilingual (`src/shared/Data/`):**
     - `ItemRegistry.luau`: Immutable `uint16` Registry ครบ **พืช 10 ชนิด** (3 Speed Tiers: 25วิ–3ชม., Multi-Harvest สตรอว์เบอร์รี/มะเขือเทศ/เบอร์รีโบราณ), **ปลา 7 ชนิด** (โบนัสกลางคืน/ฝน), **Mutation Flags** (`Golden` 2.2x / `Giant` 2.5x / `Rainbow` 4.0x), และราคาอัปเกรด (`PlotTier2 = 500 G`, `HouseLv2 = 1,200 G`)
     - `Localization.luau`: เพิ่มคีย์แปล **TH / EN** กว่า 184 บรรทัดครอบคลุมทุกพืช ปลา ร้านค้า เครื่องมือ และมินิเกม
  2. **Authoritative Server Services (`src/server/Services/` + `Main.server.luau`):**
     - `DataService.luau`: ProfileStore-pattern session locking (`DataStoreService:UpdateAsync`), `SchemaVersion = 1`, `Reconcile()`, Plot-Local sparse coordinates (`tostring(localY * 16 + localX)`), per-player atomic mutex, Auto-save 90วิ + `BindToClose`, และ In-Memory Fallback อัตโนมัติเมื่อ Studio ปิด API Services; เริ่มเกมด้วย 30s Hook (`50 G`, `5× Turnip Seeds`, และ 3 หัวไชเท้าสุกพร้อมเก็บ)
     - `FarmService.luau`: Zero-Tick Timestamp growth (รดน้ำ/ฝนตกเร่งโต **+35%**), Plot Tier 1 (`10×10`) → Tier 2 (`16×14`), `TillTile`/`PlantSeed`/`WaterTile`/`HarvestTile`, สุ่มกลายพันธุ์, Multi-Harvest regrow, และ **Neighbor Watering** (Cap 10/วัน + `+1 ★ Star Stamp`)
     - `ShopService.luau`: 4 Outdoor Booths — **General Store** (ซื้อ 1×/5× + ขาย + Daily Hot Item `+40%`), **Roadside Stall** (ขายด่วนหน้าบ้าน), **Carpenter** (ขยายแปลง Tier 2 / อัปบ้าน Lv.2), **Town Board** (3 Daily Orders รับ Gold + `★`)
     - `FishingService.luau`: ตรวจระยะริมแม่น้ำ/ท่าตกปลา, สุ่มปลา 7 ชนิดตามเวลาและฝน, Anti-cheat session & min reel time `1.2s`
     - `WorldTimeService.luau`: เพิ่ม `getIsRaining()` และ `getClockHours()`
  3. **2D Renderer & Kairosoft Pixel UI (`src/client/`):**
     - `Renderer2D.luau`: เรนเดอร์ดินขุด/ดินรดน้ำสีเข้มตาม `FarmPlotSync` + พืช 4 ระยะ (`Seed → Sprout → Bud → Ready`) + ประกาย `✦`
     - `Phase1UI.luau` + `Main.client.luau`: **6-Slot Kairosoft Pixel Hotbar** (`1`–`6`/`B`), **Tabbed Modals** (General Store / Roadside / Carpenter / Town Board / Bag), และ **Stardew-Style 2D Fishing Bar Minigame** (Mouse / Space / Touch Hold)
- **Live Playtest Verification บน Cloud Place `ฟาร์มพิกเซล` (`98744625985874`):**
  - **บั๊กที่จับได้และแก้ทันที 2 จุด:** (1) `ItemRegistry.luau` เปลี่ยน `CropTier = 1 | 2 | 3` → `number` (Luau ไม่รองรับ numeric literal union), (2) `Phase1UI.luau` เปลี่ยน `EngineConfig.ZLayers.HUD` → `EngineConfig.ZLayers.Hud`
  - **ผลทดสอบรอบสุดท้าย:** **0 Console Errors**, **60–239 FPS**, Hotbar ไม่ทับซ้อน HUD/ActionDock, เก็บหัวไชเท้า + ขุด/ปลูก/รดน้ำเร่งโต +35% โตสุกก่อนช่องไม่รดน้ำจริง, และมินิเกมตกปลาริมแม่น้ำฝั่งตะวันออกจับ `ปลาซิวใส (20 G)!` สำเร็จจริง!
- **สถานะ:** ซิงค์เข้า Roblox Studio + Push ขึ้น Private GitHub Repo (`origin/main`) + อัปเดต [[00 - Home]] เรียบร้อย — พร้อมลุย **Phase 2** ต่อ!

---

## 2026-12-09 (Part 5) — ขึ้น GitHub Private Repository สำหรับทำงานร่วมกับเพื่อน

- สร้าง **Private Repository** บน GitHub: `https://github.com/france7556-glitch/pixel-village-cozy-market` (Branch `main`, เจ้าของบัญชี `france7556-glitch`)
- ตั้งค่า `.gitignore` สำหรับการทำงานเป็นทีม (ตัด `pixelcore-0.2.0/` ที่ซ้ำซ้อนและ `jod/.obsidian/workspace.json` กัน Merge Conflict เวลาเปิด Obsidian พร้อมกัน แต่เก็บโน้ตใน `jod/`, โค้ด `src/`, `pixelcore-lab/`, และ `.agents/skills/pixelcore/` ครบทุกไฟล์)
- เพิ่มคู่มือการทำงานร่วมกัน (Clone, Obsidian Vault, Git Branch Workflow, Pixelcore Render Command, Roblox Cloud Asset IDs) ใน `README.md`

---

## 2026-12-09 (Part 4) — ยกเครื่องงานภาพทั้งแมพเป็น M1 Classic Stardew Morning (Pixelcore → Roblox Cloud `rbxassetid://`)

- **ล็อกการตัดสินใจ:** ผู้ใช้เลือก **แบบ 1 (`M1 — Classic Stardew Morning`)** บันทึกเป็น [[ADR-004 M1 Classic Stardew Art Style & Pixelcore Atlas Pipeline]]
- **Bake แมพ `80×64` (`1280×1024 px`) จริงจาก `pixelcore` WebGL2 (`bake-overworld-m1.js`):**
  - ตรงพิกัด `OverworldSpring.luau` 100% ทุก Tile — ทั้งบ้าน 8 หลัง (หลังคากระเบื้องดินเผา จั่วหน้าบ้าน ปล่องไฟควันลอย กระถางดอกไม้), แผงตลาด 16 ซุ้ม, General Store & Carpenter Booths, น้ำพุ 3 ชั้นกลางจัตุรัส, ป้ายราคา, กังหันน้ำริมแม่น้ำ, สะพานไม้, ท่าตกปลา, ถ้ำเหมืองปิดผนึก, ซุ้มฤดูกาล, โคมไฟ 18 เสา, รั้วเชื่อมต่อ และต้นไม้ Multi-Lobe
- **อัปโหลดขึ้น Roblox Asset Server ผ่าน MCP `upload_image` สำเร็จทั้ง 4 ไฟล์:**
  - `world_m1_west.png` (`1024×1024`) → `rbxassetid://118561475550914`
  - `world_m1_east.png` (`256×1024`) → `rbxassetid://139304438311743`
  - `turnip_m1.png` (`24×24`, Alpha) → `rbxassetid://136926935699994`
  - `lantern_glow_m1.png` (`64×64`, Alpha) → `rbxassetid://90456802456627`
- **อัปเดตโค้ดและซิงค์ลง Cloud Place `ฟาร์มพิกเซล` (`98744625985874`):**
  - `src/shared/Config/Palette8Bit.luau` (ปรับพาเลตสีให้ตรง M1 Classic Stardew Morning)
  - `src/client/Engine2D/SpriteFactory.luau` (เพิ่ม **Path 0** โหลด `WorldAtlasWest`/`East`, `TurnipAsset`, `LanternGlowAsset` ด้วย `Enum.ResamplerMode.Pixelated` + อัปเกรด Paper-Doll `16×24` ให้มีไฮไลต์ผม แก้มชมพู ผ้ากันเปื้อน เข็มขัดหัวทอง ขอบ `#2B190F` พร้อมคงระบบ Roblox Avatar Auto-Color Sync)
- **Live Playtest Verification (PASS):**
  - **0 Console Errors**, **20/20 Chunks (`2D-Img`) คมกริบไร้ตะเข็บ** ทั้งหน้าแปลงผู้เล่น จัตุรัสกลางเมือง และแม่น้ำฝั่งตะวันออก, **60–223 FPS**, ไม่ง้อ `EditableImage` บน Cloud Place อีกต่อไป!

---

## 2026-12-09 (Part 3) — ติดตั้ง Pixelcore v0.2.0, ผ่าน Selftest 100% & เรนเดอร์ Asset Pack ชิ้นแรก + 5 Mockups ใหม่ (M1–M5)

- **ติดตั้ง Skill ถาวร:** คัดลอก `pixelcore` v0.2.0 เข้า `d:\Robloxmap\.agents\skills\pixelcore\` เรียบร้อย (Antigravity มองเห็นอัตโนมัติใน workspace)
- **ผ่าน `selftest.mjs` 100% (0 failed):** Node `v24.22.0` + Chrome (`C:\Program Files\Google\Chrome\Application\chrome.exe`) + Hardware WebGL2 (`AMD Radeon RX 9070 XT`)
  - *หมายเหตุสำคัญ (Windows AMD):* ANGLE D3D11 ติด shader link error บน pass `composite` — เมื่อส่งแฟล็ก **`--gpu gl`** ผ่าน `shot.mjs --strict` ฉลุยด้วย **0 Console Errors, 0 GL Errors** ใน ~1.3–6.6 วินาที
- **สร้างโรงงานผลิต Asset (`d:\Robloxmap\pixelcore-lab\`):**
  - `styles.js` + `village-painter.js` + `main.js` + `assets.js` ใช้ WebGL2 Deferred 2D Lighting (`paintSurface`, `formPlane`, `formRound`, `formRidged`, `OCC_CAST`/`OCC_COVER`, `bakeOcclusion`, `keyLight`, `addLight`, `bloom`, `createBiped`)
- **เรนเดอร์และผ่าน Visual QA Loop 2 รอบ:**
  1. **Asset Pack Sample #1 (`pixelcore_asset_pack_v1.png`):** Chibi Farmer 4 ทิศ + Walk Cycle 4 เฟรม + Cottage `88×64`, Market Stalls, Oak/Sakura Trees, Unlit/Lit Lanterns, 6 Crops + Sparkles และ 6 Terrain Tiles พร้อมทำ Roblox Sprite Sheet Atlas
  2. **5 New Stardew Mockups (`M1–M5`):** Classic Stardew Morning (`M1`), Ghibli Sakura Storybook (`M2`), Golden Hour Autumn Lanterns (`M3`), Starlight Night Market (`M4`), Kairosoft × GBA Toy-Box Daylight (`M5`) + 5-up Comparison Sheet
  - *การแก้ใน Visual QA Pass 2:* ลบวงขอบดำรอบทรงพุ่มต้นไม้เปลี่ยนเป็น Multi-Lobe Shaded Canopy, ปรับพื้นหญ้า/ดินให้ Calm 70% ตามกฎ `pixelcore` (ลบลายแตกรบกวนสายตา), แก้ Z-order ดอกไม้ในกระถางกลางจัตุรัส/น้ำในน้ำพุ และลดความยาวเงาตกกระทบในการ์ด Asset Sheet
- **สถานะ:** รอผู้ใช้เลือกสไตล์ **M1 – M5** (หรือผสม เช่น กลางวัน M1 + กลางคืน M4) เพื่อบันทึกเป็น `ADR-004` แล้ว Export Sprite Sheet Atlas ยกเครื่องลง Roblox Studio

---

## 2026-12-09 (Part 2) — ออกแบบ Mockup ยกเครื่องงานภาพ 5 สไตล์แนว Stardew Valley (รอเลือกเพื่อล็อกเป็น ADR-004)

- ผู้ใช้ต้องการยกเครื่องสไตล์งานศิลป์ (Art Style Overhaul) ทั้งเกมให้สวยขึ้นแบบสไตล์ **Stardew Valley** และขอดู Mockup ตัวอย่าง **5 แบบ**
- ออกแบบทิศทางศิลป์ 5 สไตล์ให้เปรียบเทียบและเลือก (หรือผสมข้ามสไตล์):
  - **Style A:** Classic Stardew Valley Warm Pastoral (16-bit SNES อบอุ่น ดินสีทอง หลังคาดินเผา) — เรนเดอร์ภาพ Concept ความละเอียดสูงแล้ว
  - **Style B:** Ghibli & Minish Cap Pastel Storybook (พาสเทล ซากุระ น้ำเทอร์ควอยซ์)
  - **Style C:** Golden Hour & Cozy Lanterns (แสงเย็นฤดูใบไม้ร่วง โคมไฟอุ่นสาดแสงลงลานหิน) — เรนเดอร์ภาพ Concept ความละเอียดสูงแล้ว
  - **Style D:** Modern Indie Hi-Bit (Fields of Mistria / Eastward ไล่เฉด 5 ระดับ แสงเงาละเอียด)
  - **Style E:** Retro GBA Harvest Moon × Kairosoft Daylight (Toy-Box สดใส รั้วขาว ชัดสุดบนมือถือ)
- สร้าง **Interactive 5-Style Pixel Studio (`art_style_mockups.html`)** ให้ดูครบทั้ง 5 สไตล์แบบ Side-by-Side พร้อมสลับ Morning / Noon / Evening / Night / Rain แบบขยับจริง และสร้างหน้าแกลเลอรีเปรียบเทียบ (`art_overhaul_mockups.md`)
- **สถานะ:** รอผู้ใช้เลือกสไตล์ที่ชอบ (หรือผสม) เพื่อบันทึกเป็น `ADR-004` แล้วเริ่มยกเครื่อง `Palette8Bit`, `SpriteFactory`, `Renderer2D` และ Sprite Sheet Atlas จริงลง Roblox Studio

---

## 2026-12-09 — อัปเกรด Kairosoft Pocket-Harvest Pixel UI (Visual QA Loop 4 รอบ) & Cloud Place Sync (`98744625985874`)

### 1. Visual QA Loop 4 รอบ — พลิกโฉม HUD เป็น Kairosoft Pocket-Harvest Pixel UI
- ปรับโฉม UI ทั้งระบบจากกรอบมนสมัยใหม่เป็น **Kairosoft Pocket-Harvest Style** ผ่านการตรวจภาพจริง (Visual QA Loop) 4 รอบจนลงตัว (บันทึกมาตรฐานใน [[ADR-003 Kairosoft-Style Pixel UI & Cloud EditableImage Auto-Fallback]]):
  - **กรอบพิกเซลแท้:** มุมเหลี่ยม `0px`, ขอบน้ำตาลเข้ม `#3A200C`, Inner Bevel พิกเซล
  - **Top Bar เต็มจอ (`Y=0`):** แถบไม้-ครีมพร้อมรอยตัดเฉียงพิกเซล `//`, 4 จุดบอกช่วงเวลา, เหรียญทองชิดตัวเลขขอบหนา
  - **Sub-Bar ทรัพยากร 4 ช่อง:** `Crops` / `Harvest` / `StarStamps` / `Players`
  - **Bottom Action Dock:** แถบปุ่มคำสั่งด้านล่าง + ป้ายแปลงขอบคม + World Prompt แบบกล่องคำพูดขาว-ฟ้ามีหาง + ประกายดาว 4 แฉก `✦` บนผักพร้อมเก็บ
- เพิ่มชุด **12 ไอคอน UI พิกเซล `16×16`** (`flag`, `coin`, `flower`, `turnip`, `star`, `villager`, `home`, `camera`, `sun`, `rain`, `sparkle`, `globe`) สร้างด้วย **Pure Pixel-Grid Frames** ไม่ง้อ `EditableImage` (คมกริบ 100% ทุก Place)

### 2. แก้ปัญหา Cloud Place `EditableImage` Checkerboard ด้วย Auto-Fallback Probe
- เมื่อผู้ใช้เซฟ Place ขึ้น Roblox Cloud (`placeId: 98744625985874`) พบว่าค่าเริ่มต้นปิด `Allow Mesh / Image APIs` ทำให้ `EditableImage` แสดงลายหมากรุกชมพู-ฟ้าตอน GPU render
- เพิ่ม **1×1 `RenderStepped` + `LogService` Probe** ใน `SpriteFactory.luau` ให้ Auto-Fallback เป็น Frame ที่สะอาดทันที และสลับกลับเป็น `2D-Img` (20/20 Chunks) อัตโนมัติทันทีที่เปิด `Game Settings -> Security -> Allow Mesh / Image APIs`

### 3. ไฟล์ที่แก้ไข & ซิงค์ลง Cloud Place (`98744625985874`)
- `src/client/Engine2D/SpriteFactory.luau`
- `src/client/UI/HudController.luau`
- `src/client/Engine2D/Renderer2D.luau`
- `src/client/Main.client.luau`
- ซิงค์โค้ดทั้งหมดตรงกันทั้ง `d:\Robloxmap\src\` และ Cloud Place **`98744625985874`** เรียบร้อยแล้ว

### ก้าวต่อไป (Next Steps — Phase 1: Core Cozy Farm, Fishing & ProfileStore Save)
- [ ] เปิด `Game Settings -> Security -> Allow Mesh / Image APIs` บน Cloud Place `98744625985874` (หากต้องการโหมด `2D-Img` เต็มรูปแบบ)
- [ ] เริ่ม **Phase 1:** สร้าง `DataService` (`ProfileStore` + Plot-Local Sparse Serialization)
- [ ] สร้าง `FarmService` (ปลูก/รดน้ำ/เก็บเกี่ยวพืช 10–12 ชนิด, 3 Speed Tiers, Zero-Tick, Mutations)
- [ ] สร้างระบบ Outdoor Counter Booths (ซื้อเมล็ด/ขายผลผลิตพื้นฐาน) และมินิเกมตกปลา 6–8 ชนิดริมแม่น้ำ

---

## 2026-12-08 — Kickoff, Swarm Debate 3 รอบ, อนุมัติ Phase 0 & ตั้งค่า Obsidian Second Brain

### 1. เริ่มวางแผนและถกเถียงแบบ Swarm 3 รอบ (4 Specialists)
- เปิดโปรเจกต์ **Pixel Village: Cozy Market [2D]** เกม Roblox แนว Cozy 8-bit Town / Tycoon แบบ Top-Down 2D แท้
- ทีมผู้เชี่ยวชาญ 4 สาย (`gameplay`, `world`, `tech`, `growth`) ดำเนินการถกเถียงครบ **3 รอบ** จนได้มติ **4/4 Sign-Off** ในประเด็นหลักทั้งหมด **D1–D6**:
  - ล็อก **Pure `ScreenGui` 2D + `LDtk` + Mobile Zoom `180–192px` + Avatar Auto-Color/HeadShot**
  - ตัด Hard Stamina เปลี่ยนเป็น **Well-Fed Buff + 3 Food Sinks + 60/40 Semi-Auto**
  - ล็อก **Hybrid Sightline Spawn** (หน้าแปลงตัวเองใกล้ Town Square + ปุ่ม `Home` ฟรี)
  - ตรวจแก้ Geometry Math: ล็อก Overworld **`80×64` (20 Chunks)** + 8 แปลง 4 คู่แฝด Exterior สูงสุด **`16×14` (35% ของแมพ)** แล้วย้าย Tier 3 (`24×20`) ไปเป็น Private Backyard ใน Update 2
  - ล็อก **Dual-Layer Market** (Roadside NPC + 8 Town Square Stalls `80–180%`, Tax `5%`), ตัด Global Auction House, เลื่อน Direct Trade ไป Update 2
  - หั่น MVP Scope คุม 6–8 สัปดาห์ พร้อมดึง **Neighbor Watering + 8-bit Photo Mode** เข้า MVP
- บันทึกเหตุผลฉบับเต็มไว้ที่ [[ADR-001 Core Design Consensus (D1-D6)]] และ [[Dropped & Deferred Log]]

### 2. ผู้ใช้อนุมัติแผนแม่บท & เริ่มต้น Phase 0 (2D Engine Tech Spike)
- ผู้ใช้อนุมัติเริ่มสร้าง **Phase 0** พร้อมเคาะแนวทางปฏิบัติ ([[ADR-002 Language, Workflow & Second Brain]]):
  - **ภาษา:** รองรับ **ไทย + อังกฤษ (`TH/EN`)** ตั้งแต่วันแรก
  - **งานภาพ Phase 0:** ใช้ **Procedural 8-bit Placeholder Assets** (`EditableImage` + Frame Fallback) เพื่อให้ Engine วิ่งทดสอบได้ทันที
  - **Workflow:** **Hybrid Local `d:\Robloxmap\src\` + Roblox Studio MCP (`Place1`)** พร้อม `default.project.json`
- เริ่มรันงาน Phase 0 แบบขนาน 3 สาย:
  - `world`: สร้าง `Palette8Bit.luau`, `OverworldSpring.luau` (`80×64`), `Localization.luau` (`TH/EN`)
  - `tech`: สร้าง `EngineConfig`, `GridMath`, `NetProtocol` (`buffer` 20Hz), Server Services และ Pure ScreenGui 2D Client Engine + Unified Controls + HUD
  - `scribe`: วางโครงสร้าง Obsidian Second Brain (`d:\Robloxmap\jod\`) และตั้งกฎถาวรสำหรับ AI Agent

### 3. ตั้งค่า Obsidian Second Brain (`d:\Robloxmap\jod\`) เสร็จสมบูรณ์
- สร้าง Vault ครบ 5 หมวด (`00 - Home`, `01 - Master Plan`, `02 - Decisions & Debates`, `03 - Dev Log`, `04 - Cancelled & Deferred`, `05 - Ideas & Backlog`) พร้อม Frontmatter และ `[[Wikilinks]]` เชื่อมโยงทุกหน้า
- สร้างไฟล์กฎถาวร `AGENTS.md` และ `.agents/rules/obsidian-jod.md` (`trigger: always_on`) เพื่อให้ Agent ทุกตัวในอนาคตอ่านและอัปเดต `jod/` เสมอ

### 4. สร้างโค้ด Phase 0 ครบ 17 โมดูล & ผ่าน Verifier Code Review (`growth`)
- `world` ส่งมอบ 3 โมดูล (`Palette8Bit.luau`, `OverworldSpring.luau`, `Localization.luau`) และ `tech` ส่งมอบ 14 โมดูล (`EngineConfig`, `GridMath`, `NetProtocol`, Server Services 4 ไฟล์, Client Engine2D/Controllers/UI 7 ไฟล์ + `default.project.json`) — ทั้งหมดเขียนแบบ `--!strict` Luau
- ผ่านการตรวจจาก Verifier (`growth`) และแก้บั๊ก 4 จุดก่อนซิงค์:
  1. บวก `GuiService:GetGuiInset()` ใน `InputController` ทุก Mouse/Touch event ให้ตรงกับ `IgnoreGuiInset = true`
  2. เว้นระยะ `topOffsetY` ใน `HudController` พ้น Roblox Topbar + ซ่อน `hintPill` บนมือถือกันทับ `devBar`/Joystick
  3. ปิด Initial Spawn Desync Race ด้วย `hasServerSpawn` gate + `ClientReady` handshake
  4. ปรับปุ่ม Action มือถือให้จับ `InputObject` แบบ Multi-Touch + แสดงเจ้าของป้ายแปลงจริงและ Prompt ประตูหลังบ้าน Tier 3

### 5. ✅ Phase 0 Studio Sync & Live Playtest Verified (`Place1`)
- ซิงค์โค้ดทั้ง 17 โมดูลจาก `d:\Robloxmap\src\` เข้า **Roblox Studio (`Place1`)** ผ่าน MCP สำเร็จ พร้อมตั้ง `Players.CharacterAutoLoads = false`
- รัน **Live Playtest ผ่านด้วย 0 Console Errors** และแก้บั๊กจริงที่พบตอนรันสดอีก **3 จุด** (ซิงค์ตรงกันทั้ง `d:\Robloxmap\src\` และ `Place1`):
  1. **Roblox Enum API Fix:** แก้จาก `Enum.ResampleMode.Pixelated` → **`Enum.ResamplerMode.Pixelated`**
  2. **EditableImage Quota Fix (2-Atlas Packing):** รวม 20 Terrain Chunks ลง **2 Shared `EditableImage` Atlases** (`1024×1024` ฝั่ง West + `256×1024` ฝั่ง East) เพื่อไม่เกินโควต้า `EditableImage` ของ Roblox → แสดงผลครบ **20/20 Chunks เป็น Pixel Art คมกริบ 100% (0 Fallbacks)**, เฟรมเรตนิ่ง **60 FPS** ตอนโฟกัส, ใช้เพียง **~30–78 visible sprites**
  3. **Palette Key Fix:** แก้คีย์สี `C.StonePlaza` → `C.StoneLight` บน `LanternTile` และ `PriceBoard`
- **ผลการตรวจภาพจริง (Visual Verification):**
  - **ตอนเช้าแดดใส:** Spawn หน้า Plot 2, Turnip โตพร้อมเก็บ 3 ต้น, Roadside Stall หน้าบ้าน, ป้ายชื่อแปลง + Roblox Avatar HeadShot, Shared Garden Gate และมองเห็น Town Square ตรงตาม D3
  - **ตอนกลางคืน + ฝนตก:** Stepped pixel-art warm lantern glow (`#FFD97D`) + Pixel rain + UI ภาษาไทย/อังกฤษสลับใช้งานได้ครบ

### ก้าวต่อไป (Next Steps — Phase 1: Core Cozy Farm, Fishing & ProfileStore Save)
- [ ] เริ่ม **Phase 1:** สร้าง `DataService` (`ProfileStore` + Plot-Local Sparse Serialization)
- [ ] สร้าง `FarmService` (ปลูก/รดน้ำ/เก็บเกี่ยวพืช 10–12 ชนิด, 3 Speed Tiers, Zero-Tick, Mutations)
- [ ] สร้างระบบ Outdoor Counter Booths (ซื้อเมล็ด/ขายผลผลิตพื้นฐาน) และมินิเกมตกปลา 6–8 ชนิดริมแม่น้ำ
- [ ] ทดสอบ Device Emulator มือถือ (iPhone SE / Android จอเล็ก) ควบคู่กับ Phase 1 Gameplay Loop

---

## 📋 เทมเพลตสำหรับบันทึกครั้งถัดไป

```markdown
## YYYY-MM-DD — หัวข้อสรุปสั้นๆ

### สิ่งที่ทำเสร็จ (Completed)
- ...

### การตัดสินใจ / การเปลี่ยนแปลง (Decisions & Changes)
- อัปเดต [[ADR-xxx]] หรือ [[Dropped & Deferred Log]] (ถ้ามี)

### ปัญหาที่พบ & วิธีแก้ (Issues & Fixes)
- ...

### ก้าวต่อไป (Next Steps)
- [ ] ...
```

---

## 🔗 เอกสารที่เกี่ยวข้อง
- [[00 - Home]]
- [[ADR-001 Core Design Consensus (D1-D6)]]
- [[ADR-002 Language, Workflow & Second Brain]]
- [[ADR-003 Kairosoft-Style Pixel UI & Cloud EditableImage Auto-Fallback]]
- [[03 - Technical Architecture]]
