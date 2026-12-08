---
title: ADR-002 Language, Workflow & Second Brain
aliases:
  - ADR-002
  - Workflow & Second Brain
tags:
  - pixel-village
  - adr
  - decision
  - workflow
  - localization
  - obsidian
  - editable-image
updated: 2026-12-08
status: accepted-active
---

# 🧭 ADR-002: Language, Asset Pipeline, Workflow & Second Brain

- **วันที่ตัดสินใจ:** 2026-12-08
- **สถานะ:** `Accepted & Active` (อนุมัติโดยผู้ใช้และทดสอบใช้งานจริงครบวงจรกับ Roblox Studio `Place1` แล้วใน Phase 0)
- **บริบท:** หลังสรุป Master Plan ([[ADR-001 Core Design Consensus (D1-D6)]]) มี 3 คำถามเปิดก่อนลงมือสร้าง Phase 0 พร้อมความต้องการให้โปรเจกต์มีคลังความจำระยะยาวใน Obsidian (`d:\Robloxmap\jod\`) ที่ AI Agent ทุกตัวในอนาคตต้องใช้อย่างเคร่งครัด

---

## 1. ภาษาในเกม (Bilingual `TH + EN` ตั้งแต่วันแรก)
- **มติ:** รองรับทั้ง **ภาษาไทย (`TH`) และภาษาอังกฤษ (`EN`)** ตั้งแต่ Phase 0 โดยสร้างโมดูล `src/shared/Data/Localization.luau` พร้อม Helper `Localization.t(lang, key, params)` และปุ่มสลับภาษา `TH / EN` แบบเรียลไทม์บน HUD
- **เหตุผล:**
  - ตลาดเกม Cozy 2D บน Roblox ทั่วโลกใหญ่มาก (ภาษาอังกฤษจำเป็นต่อ Discovery & Global KPIs)
  - ทีมพัฒนาและฐานผู้เล่นไทยใช้งานภาษาไทยได้เต็มที่ และต้องคุม **Font Rule** (Pixel Font สำหรับ EN/ตัวเลข + Bitmap/Sans คมๆ สำหรับ TH กันสระซ้อน — ดู [[02 - World Map & 8-bit Art]]) ตั้งแต่วันแรกเพื่อไม่ให้ต้องมารื้อ UI ทีหลัง

---

## 2. งานภาพใน Phase 0 (Procedural 8-bit Placeholder Assets First)
- **มติ:** เริ่ม Phase 0 ด้วย **Procedural 8-bit Placeholder Textures** ที่สร้างในโค้ดทันที (ใช้ `AssetService:CreateEditableImage` สร้าง Pre-baked `16×16` Terrain Chunks + `16×24` Paper-Doll Sprites พร้อม `pcall` fallback เป็น Pixel-styled `Frame`) โดยโครงสร้างรองรับการเสียบ `LDtk` Export และ Sprite Sheet Atlas จริง (`rbxassetid://`) ได้ทันทีเมื่อเริ่มผลิต Art
- **เหตุผล:** ไม่ต้องติดคอขวดรอวาดและอัปโหลด Sprite Sheet ก่อน จึงทดสอบ **Phase 0 Gate (60 FPS, Pixel Crispness, Mobile Zoom, 8-Player Buffer Sync)** ได้ทันทีในสัปดาห์แรก
- **บทเรียนเทคนิคที่ล็อกเป็นมาตรฐานหลัง Live Playtest (`Place1`, 2026-12-08):**
  1. **ต้องใช้ `Enum.ResamplerMode.Pixelated`** *(มีตัว `r` — ไม่ใช่ `Enum.ResampleMode`)* บนทุก `ImageLabel` / `ImageButton` ของ 2D Engine
  2. **2-Atlas `EditableImage` Packing:** Roblox มีโควต้าจำนวน `EditableImage` ที่สร้างพร้อมกันได้ จึง**ห้ามสร้างแยก 20 `EditableImage` สำหรับ 20 Chunks** — ให้รวมลง **2 Shared Atlases** (`1024×1024` สำหรับฝั่ง West 16 Chunks + `256×1024` สำหรับฝั่ง East 4 Chunks) แล้วตัดแสดงด้วย `ImageRectOffset`/`ImageRectSize` ผลลัพธ์คือ **20/20 Chunks เป็น Pixel Art คมกริบ 100% (0 Fallbacks)** และวิ่ง **60 FPS**

---

## 3. Workflow การพัฒนา (Hybrid Local `src/` + Roblox Studio MCP) — `Accepted & Active`
- **มติ:** ใช้ **Hybrid Workflow** โดย:
  1. **Source of Truth อยู่ที่ไฟล์โลคอล `d:\Robloxmap\src\`** (เขียนด้วย Luau `--!strict`, มี `default.project.json` รองรับ Rojo มาตรฐาน, ง่ายต่อ Git version control, การทำ Unit Test และการแบ่งงานหลาย Agent โดยไม่ชนกัน)
  2. **ซิงค์เข้า Roblox Studio (`Place1`) ผ่าน Roblox Studio MCP** เมื่อโค้ดแต่ละรอบพร้อมและผ่านการตรวจ เพื่อให้ผู้ใช้กด Play / ทดสอบบน Device Emulator ได้ทันที (และทุกครั้งที่แก้บั๊กตอน Live Playtest ต้องอัปเดตให้ตรงกันทั้ง `src/` และ `Place1`)
- **สถานะการใช้งานจริง:** ยืนยันแล้วใน Phase 0 — ซิงค์ 17 โมดูล Luau เข้า `Place1` และรัน Playtest ผ่าน 0 Console Errors สำเร็จ (ดูรายละเอียดใน [[DevLog]])
- **กฎแบ่งเขตงาน Phase 0:**
  - `world`: `src/shared/Config/Palette8Bit.luau`, `src/shared/Maps/OverworldSpring.luau`, `src/shared/Data/Localization.luau`
  - `tech`: `src/shared/Config/EngineConfig.luau`, `src/shared/Util/GridMath.luau`, `src/shared/Net/NetProtocol.luau`, `src/server/**`, `src/client/**`, `default.project.json`
  - `scribe`: `d:\Robloxmap\jod\**`, `d:\Robloxmap\AGENTS.md`, `d:\Robloxmap\.agents\rules\obsidian-jod.md`

---

## 4. กฎการใช้ Obsidian Second Brain (`d:\Robloxmap\jod\`)
- **มติ:** กำหนดให้ `d:\Robloxmap\jod\` เป็น **Single Source of Truth ด้านความรู้ แผน การตัดสินใจ และประวัติโปรเจกต์** (คงโฟลเดอร์ `.obsidian/` ไว้ครบถ้วน)
- **การบังคับใช้ถาวรกับ AI Agent ทุกตัวในอนาคต:**
  - สร้างไฟล์กฎระดับ Workspace 2 จุด:
    1. `d:\Robloxmap\AGENTS.md` (Workspace Root Rule)
    2. `d:\Robloxmap\.agents\rules\obsidian-jod.md` (ใส่ Frontmatter `trigger: always_on`)
  - **ข้อบังคับหลัก:**
    - อ่าน `jod/00 - Home.md` และโน้ตที่เกี่ยวข้องก่อนเริ่มงานหรือวางแผนทุกครั้ง
    - อัปเดตโน้ตที่เกี่ยวข้อง (`02 - Decisions & Debates/`, `03 - Dev Log/DevLog.md`, `04 - Cancelled & Deferred/Dropped & Deferred Log.md`, `00 - Home.md`) ทุกครั้งที่มีการคุย ตัดสินใจ วางแผน ทำเสร็จ หรือยกเลิก/เลื่อนฟีเจอร์

---

## 🔗 เอกสารที่เกี่ยวข้อง
- [[00 - Home]]
- [[ADR-001 Core Design Consensus (D1-D6)]]
- [[03 - Technical Architecture]]
- [[DevLog]]
