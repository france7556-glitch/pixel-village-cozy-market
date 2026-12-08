---
title: Pixel Village - Cozy Market [2D] Home
aliases:
  - Home
  - Dashboard
  - MOC
tags:
  - pixel-village
  - dashboard
  - moc
  - phase-0-done
  - phase-1-done
  - phase-2-next
updated: 2026-12-09
status: active
---

# 🏡 Pixel Village: Cozy Market [2D] — Dashboard

> **แนวคิดหลัก:** เกม Roblox แนว **Cozy 8-bit Town / Tycoon แบบ Top-Down 2D แท้** (Pure `ScreenGui` + `Enum.ResamplerMode.Pixelated`) สไตล์ Stardew Valley ผสมหมู่บ้านออนไลน์ 8 ผู้เล่น/เซิร์ฟเวอร์ — *"Hands-on Craft, Automated Logistics"*

> [!success] สถานะโปรเจกต์ปัจจุบัน (Current Status)
> - **Phase 1 (Core Cozy Farm, Fishing, Outdoor Shops & Save):** ✅ **Completed & Live Playtest Verified** — ครบ 11 โมดูล Luau (`ItemRegistry` พืช 10 + ปลา 7 + กลายพันธุ์, `DataService` ProfileStore-pattern, `FarmService` Zero-Tick + รดน้ำเร่งโต +35% + ช่วยเพื่อนรดน้ำ, `ShopService` 4 บูธ + Hot Item +40%, `FishingService` + Stardew 2D Fishing Bar Minigame, `Phase1UI` Kairosoft 6-Slot Hotbar & Modals) ผ่าน Live Playtest ด้วย **0 Console Errors, 60–239 FPS** บน Cloud Place `ฟาร์มพิกเซล` (`98744625985874`)!
> - **เฟสถัดไป (Next Up):** `Phase 2 — Dual-Layer Market (P2P Stalls), Processing Machines, Pixel Helpers & Home Decor`
> - **งานภาพ & UI ล่าสุด:** **M1 Classic Stardew Morning** ([[ADR-004 M1 Classic Stardew Art Style & Pixelcore Atlas Pipeline]]) คู่กับ **Kairosoft Pocket-Harvest Pixel UI** ([[ADR-003 Kairosoft-Style Pixel UI & Cloud EditableImage Auto-Fallback]])
> - **ภาษาที่รองรับ:** 🇹🇭 ภาษาไทย + 🇬🇧 ภาษาอังกฤษ (`TH / EN` สลับเรียลไทม์บน HUD + Hotbar + Modals ใช้งานจริงแล้ว)
> - **Uploaded Roblox Atlases (`rbxassetid://`):** `world_m1_west` (`118561475550914`), `world_m1_east` (`139304438311743`), `turnip_m1` (`136926935699994`), `lantern_glow_m1` (`90456802456627`) — ไม่ง้อ `EditableImage` บน Cloud Place อีกต่อไป!
> - **Workflow:** Hybrid (`Accepted & Active`) — โค้ดต้นฉบับ **23 โมดูล Luau (`--!strict`)** ใน `d:\Robloxmap\src\` ซิงค์ตรงเข้า Roblox Studio Cloud Place (`98744625985874`) ผ่าน MCP
> - **GitHub Repository (Private Team Repo):** `https://github.com/france7556-glitch/pixel-village-cozy-market` (Branch `main`, ตั้งค่า Private สำหรับทำงานร่วมกับเพื่อน — พร้อม `.gitignore` แยก `jod/.obsidian/workspace.json` กันชนกัน)
> - **อัปเดตล่าสุด:** ดูบันทึกการทดสอบและบั๊กที่แก้ใน [[DevLog]]

---

## 🗺️ สารบัญคลังความรู้ (Map of Content)

### 01 — แผนแม่บท (Master Plan)
| เอกสาร | สาระสำคัญ | สถานะ |
|---|---|---|
| [[01 - Game Systems & Economy]] | Core Loop 30 วิ–ระยะยาว, 3 Crop Tiers, Well-Fed Buff, 60/40 Semi-Auto, Dual-Layer Market, Co-op & Economy | `approved` |
| [[02 - World Map & 8-bit Art]] | Overworld `80×64` (20 Chunks), 4 คู่แฝด + Shared Gate, Outdoor Booths, 4 Future Hooks, 8-bit Palette & Audio | `approved` |
| [[03 - Technical Architecture]] | Pure ScreenGui 2D Engine, Pooling/Culling, Mobile Zoom, Buffer 20Hz, Zero-Tick, ProfileStore & Controls | `approved` |
| [[04 - Growth, Monetization & Roadmap]] | Discovery/KPIs, Viral Loops, Fair Monetization (Zero P2W), Update 1–3 & LiveOps, 4 Execution Phases | `approved` |

### 02 — บันทึกการตัดสินใจ (Decisions & Debates)
- ⚖️ [[ADR-001 Core Design Consensus (D1-D6)]] — ข้อสรุปจากการถกเถียง Swarm 3 รอบ (4/4 Sign-Off) ทั้ง 6 ประเด็นหลัก
- 🧭 [[ADR-002 Language, Workflow & Second Brain]] — มติเรื่องภาษา TH/EN, Procedural Assets, Hybrid Local + Studio MCP และการใช้ `jod/` เป็น Second Brain
- 🎨 [[ADR-003 Kairosoft-Style Pixel UI & Cloud EditableImage Auto-Fallback]] — มาตรฐาน Kairosoft Pocket-Harvest Pixel UI, 12 Pure Pixel-Grid Icons (`16×16`) และระบบ Cloud `EditableImage` Auto-Fallback Probe
- 🌾 [[ADR-004 M1 Classic Stardew Art Style & Pixelcore Atlas Pipeline]] — ล็อกสไตล์ **M1 Classic Stardew Morning** + Pipeline Bake จาก `pixelcore` WebGL2 เป็น `rbxassetid://` PNG Atlas ลง Roblox Cloud

### 03 — บันทึกความคืบหน้า (Dev Log)
- 🗓️ [[DevLog]] — ไทม์ไลน์การทำงานจริงทุกวัน ตั้งแต่วางแผน ถกเถียง อนุมัติ และลงมือสร้าง Phase 0

### 04 — สิ่งที่ยกเลิกและเลื่อนเฟส (Cancelled & Deferred)
- 🚫 [[Dropped & Deferred Log]] — รายการฟีเจอร์ที่ **ตัดทิ้งถาวร** (Hard Stamina, Global Auction House, 3D Camera ฯลฯ) และที่ **เลื่อนไป Update 1–3** พร้อมเหตุผล

### 05 — คลังไอเดีย & Backlog
- 💡 [[Future Ideas]] — ไอเดียต่อยอด, LiveOps Festivals, ของแต่งบ้าน, เควส NPC และกล่องรับไอเดียใหม่

---

## ✅ เป้าหมาย Phase 0: 2D Engine Tech Spike (Completed — 2026-12-08)

- [x] ถกเถียงออกแบบครบ 3 รอบและสรุป Master Plan (4/4 Sign-Off) — [[ADR-001 Core Design Consensus (D1-D6)]]
- [x] ตั้งค่า Obsidian Second Brain (`jod/`) และกฎถาวรสำหรับ AI Agent (`AGENTS.md`, `.agents/rules/obsidian-jod.md`) — [[ADR-002 Language, Workflow & Second Brain]]
- [x] สร้างข้อมูลสี 8-bit (`Palette8Bit`), แมพ `80×64` (`OverworldSpring`) และระบบแปลภาษา `TH/EN` (`Localization`)
- [x] สร้าง Pure ScreenGui 2D Engine, Procedural Placeholder Sprites (2 Shared `EditableImage` Atlases), Y-Sort, Culling, Day/Night + Rain, HUD และ Unified 3-Platform Controls
- [x] สร้าง Server Authoritative Movement (`buffer` 20Hz), Friend-Proximity Plot Assignment และ Auto-Color Sync
- [x] ผ่าน Verifier Code Review + ซิงค์เข้า Roblox Studio (`Place1`) + ผ่าน **Live Playtest Gate (0 Console Errors, 20/20 Chunks คมกริบ, 60 FPS, Day/Night/Rain + TH/EN)**
- [x] อัปเกรด **Kairosoft Pocket-Harvest Pixel UI** (Visual QA Loop 4 รอบ), 12 Pure Pixel-Grid Icons และ Cloud `EditableImage` Auto-Fallback Probe ซิงค์ลง Cloud Place `98744625985874` — [[ADR-003 Kairosoft-Style Pixel UI & Cloud EditableImage Auto-Fallback]]
- [x] ติดตั้ง **`pixelcore` v0.2.0** และยกเครื่องงานภาพทั้งแมพเป็น **M1 Classic Stardew Morning** (Bake `world_m1_west`/`east` + `turnip_m1` + `lantern_glow_m1` อัปโหลด `rbxassetid://` + อัปเกรด Paper-Doll M1 + ผ่าน Live Playtest 0 Errors) — [[ADR-004 M1 Classic Stardew Art Style & Pixelcore Atlas Pipeline]]

## ✅ เป้าหมาย Phase 1: Core Cozy Farm, Fishing & ProfileStore Save (Completed — 2026-12-09)

- [x] ระบบ `DataService` รูปแบบ **ProfileStore** (Session Locking `UpdateAsync` + Plot-Local Sparse Serialization Schema v1 + `Reconcile()` + Auto-save 90วิ + `BindToClose` + Graceful In-Memory Fallback ใน Studio)
- [x] ระบบปลูก/รดน้ำ/เก็บเกี่ยวพืช 10 ชนิด (`ItemRegistry` + `FarmService`: 3 Speed Tiers 25วิ–3ชม. + Zero-Tick Timestamp + รดน้ำ/ฝนตกเร่งโต `+35%` + Golden/Giant/Rainbow Mutations + Multi-Harvest + ช่วยรดน้ำแปลงเพื่อนรับ `★ Star Stamp`)
- [x] ระบบ **Plot-Local Grid** (`10×10 → 16×14`) และ Outdoor Counter Booths (`ShopService`: General Store + Daily Hot Item `+40%` / Roadside Stall / Carpenter Upgrades / Town Board 3 Daily Orders)
- [x] มินิเกมตกปลา 7 ชนิดที่แม่น้ำฝั่งตะวันออก (`FishingService` + Stardew-Style 2D Fishing Bar Minigame + 6-Slot Kairosoft Hotbar & Modals ใน `Phase1UI`) — ผ่าน Live Playtest **0 Console Errors, 60–239 FPS**

## 🎯 เป้าหมายถัดไป — Phase 2: Dual-Layer Market, Processing Machines, Pixel Helpers & Home Decor

- [ ] **P2P Market Stalls** (8 แผงตลาดใน Town Square — ตั้งราคา `80–180%`, Market Tax `5%`, Offline Cap `6h`, ระบบซื้อ-ขายระหว่างผู้เล่นจริง)
- [ ] **Processing Machines** (เครื่องแปรรูปผลผลิต เช่น Jam Maker, Cheese Press, Drying Rack + Well-Fed Buff จากอาหาร)
- [ ] **Pixel Helpers (60/40 Semi-Auto)** — จ้างผู้ช่วยรดน้ำ/เก็บเกี่ยวอัตโนมัติ (จำกัด ≤ 50 Animated Entities/แปลง)
- [ ] **Home Interior & Cozy Decor** + **Pixel Almanac UI** ครบทุกหมวดพืช/ปลา/กลายพันธุ์

---

## ⚡ Quick Links & Key Numbers

| หมวด | ค่ามาตรฐานที่ล็อกไว้ | อ้างอิง |
|---|---|---|
| **ขนาดแมพ MVP** | `80×64 Tiles` (`5×4 = 20 Chunks`, Chunk ละ `256×256 px`) | [[02 - World Map & 8-bit Art]] |
| **ผู้เล่น & แปลง** | 8 คน/เซิร์ฟเวอร์ (4 คู่แฝด), Exterior สูงสุด `16×14` (35% ของแมพ) | [[ADR-001 Core Design Consensus (D1-D6)]] |
| **ขนาด Tile / Sprite** | Tile `16×16 px` / Paper-Doll `16×24 px` / Atlas ≤ `1024×1024 px` | [[02 - World Map & 8-bit Art]] |
| **Virtual Zoom** | PC/Console `270 px` / Mobile `180–192 px` (Tile ~38–44pt) | [[03 - Technical Architecture]] |
| **งบ Entity & Network** | ≤ 50 Animated Entities/แปลง, Movement `buffer` ~10B @ 15–20 Hz | [[03 - Technical Architecture]] |
| **เศรษฐกิจ MVP** | Gold `50–15,000 G`, P2P Price Band `80–180%`, Tax `5%`, Offline Cap `6h` | [[01 - Game Systems & Economy]] |
| **KPI Soft Launch** | CTR ≥ 2.5–3.5%, D1 ≥ 20–25%, D7 ≥ 7–10%, Avg Session ≥ 15–22m | [[04 - Growth, Monetization & Roadmap]] |

---

## 📜 กฎการใช้งาน Second Brain (`jod/`)

> [!important] กฎเหล็กสำหรับทั้งคนและ AI Agent ทุกตัว
> 1. **อ่านก่อนลงมือทำเสมอ:** ก่อนวางแผนหรือเขียนโค้ดใหม่ ต้องอ่าน [[00 - Home]] และโน้ตที่เกี่ยวข้องก่อนทุกครั้ง เพื่อไม่ให้ขัดกับมติเดิมหรือทำซ้ำสิ่งที่ถูกตัดทิ้งไปแล้ว
> 2. **จดทุกการตัดสินใจ:** ทุกครั้งที่มีการเปลี่ยนดีไซน์ เลือกเทคโนโลยี หรือตั้งกฎใหม่ ต้องบันทึกใน `02 - Decisions & Debates/` (เพิ่ม ADR ใหม่หรืออัปเดต)
> 3. **อัปเดตความคืบหน้า:** เมื่องานเสร็จแต่ละก้าว ให้บันทึกใน [[DevLog]] และอัปเดตสถานะใน [[00 - Home]]
> 4. **จดสิ่งที่ตัด/เลื่อนเสมอ:** หากยกเลิกหรือเลื่อนฟีเจอร์ใดๆ ต้องลงบันทึกใน [[Dropped & Deferred Log]] พร้อมเหตุผลทันที
> 5. **รักษาโครงสร้าง Vault:** ใช้ Frontmatter (`tags`, `updated`, `status`) และเชื่อมโยงด้วย `[[Wikilinks]]` ทุกครั้ง และ**ห้ามลบโฟลเดอร์ `.obsidian/`**
