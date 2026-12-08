---
title: ADR-003 Kairosoft-Style Pixel UI & Cloud EditableImage Auto-Fallback
aliases:
  - ADR-003
  - Kairosoft Pixel UI
  - Cloud EditableImage Fallback
tags:
  - pixel-village
  - adr
  - decision
  - ui
  - pixel-art
  - editable-image
  - cloud-place
updated: 2026-12-09
status: accepted-active
---

# 🎨 ADR-003: Kairosoft-Style Pixel UI & Cloud `EditableImage` Auto-Fallback

- **วันที่ตัดสินใจ:** 2026-12-09
- **สถานะ:** `Accepted & Active` (ผ่าน Visual QA Loop 4 รอบ และซิงค์ลง Cloud Place `placeId: 98744625985874` เรียบร้อยแล้ว)
- **บริบท:** หลังจบ Phase 0 Tech Spike ด้วย UI กรอบมนทั่วไป และเมื่อผู้ใช้เซฟ Place ขึ้น Roblox Cloud (`98744625985874`) พบ 2 ประเด็นสำคัญ: (1) UI เดิมยังดูทันสมัยเกินไป ไม่กลมกลืนกับโลก 8-bit Cozy และ (2) Cloud Place ปิดสิทธิ์ `Allow Mesh / Image APIs` เป็นค่าเริ่มต้นทำให้ `EditableImage` แสดงลายหมากรุกชมพู-ฟ้าตอน GPU Render

---

## 1. มาตรฐาน UI ใหม่: Kairosoft Pocket-Harvest Pixel UI

เปลี่ยนแนวทาง UI ทั้งเกมจากกรอบมนสมัยใหม่เป็น **Kairosoft Pocket-Harvest Pixel UI** เพื่อให้ทุกพิกเซลบนหน้าจอมีเอกลักษณ์ Retro Cozy ครบเครื่อง:

| องค์ประกอบ | สเปกมาตรฐานที่ล็อกไว้ |
|---|---|
| **กรอบ & มุม (Frame Geometry)** | มุมเหลี่ยมคม **`0px`** (ไม่มี `UICorner`), ขอบนอกสีน้ำตาลเข้ม **`#3A200C`**, เพิ่ม **Inner Bevel** พิกเซลให้มิติแบบเกม Handheld/SNES |
| **แถบ HUD บน (Top Bar)** | แถบไม้-ครีมเต็มความกว้างจอที่ **`Y = 0`**, รอยตัดเฉียงพิกเซล **`//`** แบ่งโซน, **4 จุดบอกช่วงเวลา** (เช้า/เที่ยง/เย็น/ค่ำ), ไอคอนเหรียญทองวางชิดตัวเลขขอบหนา |
| **Sub-Bar ทรัพยากร (4 ช่อง)** | แสดงสถานะสำคัญ 4 ช่องใต้ Top Bar: **`Crops` / `Harvest` / `StarStamps` / `Players`** |
| **Action Dock ด้านล่าง** | แถบปุ่มพิกเซลด้านล่างรวมคำสั่งหลัก (`Home`, `Photo Mode`, `Skip Time`, `Rain`, `TH/EN`) |
| **World UI & Juice** | ป้ายหน้าแปลงขอบคม, **World Prompt แบบกล่องคำพูดขาว-ฟ้ามีหาง (Speech Bubble)**, และ **ประกายดาว 4 แฉก `✦`** เหนือผักที่โตพร้อมเก็บ |

---

## 2. 12 ไอคอน UI พิกเซล (`16×16`) แบบ Pure Pixel-Grid Frames

- **มติ:** สร้างชุดไอคอน UI 12 ชิ้นขนาด `16×16` ใน `SpriteFactory.luau` ด้วย **Pure Pixel-Grid `Frame`s** โดย**ไม่พึ่ง `EditableImage` หรือ Asset ID ภายนอก**:
  - `flag`, `coin`, `flower`, `turnip`, `star`, `villager`, `home`, `camera`, `sun`, `rain`, `sparkle`, `globe`
- **เหตุผล:**
  - คมกริบ 100% บนทุกความละเอียดและทุก Place (ทั้ง Local Draft และ Cloud Place ที่ยังไม่เปิด API)
  - ไม่มีวันติดลายหมากรุกหรือรอโหลด Asset จากเซิร์ฟเวอร์ตอนเปิดเกม

---

## 3. Cloud Place `EditableImage` Guardrail & Auto-Fallback Probe

### ปัญหาที่พบจริงบน Cloud Place (`placeId: 98744625985874`)
- เมื่อเซฟ Place ขึ้น Roblox Cloud ค่าเริ่มต้นของ `Game Settings -> Security -> Allow Mesh / Image APIs` จะเป็น **Off**
- การเรียก `AssetService:CreateEditableImage` อาจไม่ throw Lua error ในทันที แต่จะเรนเดอร์เป็น **ลายหมากรุกชมพู-ฟ้า (Missing/Blocked Texture Checkerboard)** บน GPU

### แนวทางแก้ไขที่ล็อกเป็นมาตรฐาน (`SpriteFactory.luau`)
1. **Runtime Probe:** สร้าง 1×1 `EditableImage` probe แล้วตรวจจับผ่าน **`RenderStepped` + `LogService`** ตอนเริ่มต้น
2. **Instant Clean Fallback:** หากตรวจพบว่า Cloud Place ปิด API อยู่ ให้สลับไปใช้ **Frame-based Pixel Tileset ที่สะอาดและคมชัดทันที** (ไม่มีลายหมากรุกชมพู-ฟ้าหลุดให้ผู้เล่นเห็น)
3. **Zero-Code Auto-Recovery:** ทันทีที่ผู้ใช้เปิด **`Game Settings -> Security -> Allow Mesh / Image APIs`** บน Cloud Place ระบบจะผ่าน Probe และสลับกลับไปรันโหมด **`2D-Img` (20/20 Chunks ผ่าน 2 Shared Atlases)** อัตโนมัติ

---

## 4. ไฟล์โค้ดที่เกี่ยวข้อง
- `src/client/Engine2D/SpriteFactory.luau` (12 Pure Pixel-Grid Icons + `1×1 RenderStepped/LogService` Probe & Auto-Fallback)
- `src/client/UI/HudController.luau` (Kairosoft Top Bar, `//` Pixel Slash, 4-Dot Day/Night, 4-Slot Resource Sub-Bar, Bottom Action Dock)
- `src/client/Engine2D/Renderer2D.luau` (ป้ายแปลงขอบคม, Speech Bubble World Prompt, ประกายดาว `✦` บนผัก)
- `src/client/Main.client.luau` (เชื่อมต่อ State ทรัพยากร & World Prompt เข้ากับ HUD ใหม่)

---

## 🔗 เอกสารที่เกี่ยวข้อง
- [[00 - Home]]
- [[ADR-001 Core Design Consensus (D1-D6)]]
- [[ADR-002 Language, Workflow & Second Brain]]
- [[02 - World Map & 8-bit Art]]
- [[03 - Technical Architecture]]
- [[DevLog]]
